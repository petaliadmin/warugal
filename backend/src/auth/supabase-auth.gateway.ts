import { HttpStatus, Logger } from '@nestjs/common';
import { type AuthError, createClient, type Session, type SupabaseClient } from '@supabase/supabase-js';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { ApiError } from '../common/errors.js';
import type { Config } from '../config.js';
import type { Database } from '../db/database.js';
import { AuthGateway, type Tokens } from './auth.gateway.js';

/** Supabase Auth : code par SMS, jetons signés par le projet. */
export class SupabaseAuthGateway extends AuthGateway {
  private readonly logger = new Logger(SupabaseAuthGateway.name);
  private readonly issuer: string;
  private readonly keys: ReturnType<typeof createRemoteJWKSet>;

  constructor(
    private readonly config: Config,
    private readonly db: Database,
  ) {
    super();
    this.issuer = `${config.supabaseUrl}/auth/v1`;
    this.keys = createRemoteJWKSet(new URL(`${this.issuer}/.well-known/jwks.json`));
  }

  /** Client sans session conservée : un client partagé mélangerait les membres. */
  private client(): SupabaseClient {
    return createClient(this.config.supabaseUrl, this.config.supabasePublishableKey, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
  }

  async sendCode(phone: string): Promise<void> {
    const { error } = await this.client().auth.signInWithOtp({ phone });
    if (error) throw this.translate(error, 'sms_unavailable');
  }

  async verifyCode(phone: string, code: string) {
    const { data, error } = await this.client().auth.verifyOtp({ phone, token: code, type: 'sms' });
    if (error) throw this.translate(error, 'invalid_code');
    if (!data.session || !data.user) {
      throw new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'invalid_code');
    }
    return { userId: data.user.id, tokens: toTokens(data.session) };
  }

  async refresh(refreshToken: string): Promise<Tokens> {
    const { data, error } = await this.client().auth.refreshSession({ refresh_token: refreshToken });
    if (error) throw this.translate(error, 'unauthorized');
    if (!data.session) throw new ApiError(HttpStatus.UNAUTHORIZED, 'unauthorized');
    return toTokens(data.session);
  }

  async userIdOf(accessToken: string): Promise<string | undefined> {
    try {
      const { payload } = await jwtVerify(accessToken, this.keys, {
        issuer: this.issuer,
        audience: 'authenticated',
        algorithms: ['ES256', 'RS256', 'EdDSA'],
      });
      return payload.sub;
    } catch (error) {
      // Clés injoignables : ce n'est pas la faute du membre.
      if (isUnreachable(error)) throw error;
      return undefined;
    }
  }

  async deleteUser(userId: string): Promise<void> {
    // Par la base, pour ne pas confier à l'API la clé secrète du projet.
    await this.db.many('delete from auth.users where id = $1', [userId]);
  }

  async requestPhoneChange(accessToken: string, _userId: string, phone: string): Promise<void> {
    const response = await this.call('PUT', '/user', accessToken, { phone });
    if (!response.ok) throw await this.refusal(response, 'sms_unavailable');
  }

  async confirmPhoneChange(accessToken: string, _userId: string, phone: string, code: string): Promise<Tokens> {
    const response = await this.call('POST', '/verify', accessToken, { type: 'phone_change', phone, token: code });
    if (!response.ok) throw await this.refusal(response, 'invalid_code');
    const session = (await response.json()) as Session;
    return toTokens(session);
  }

  /** Appel direct à Supabase Auth, avec le jeton du membre. */
  private call(method: string, path: string, accessToken: string, body: object) {
    return fetch(`${this.issuer}${path}`, {
      method,
      headers: {
        apikey: this.config.supabasePublishableKey,
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(10_000),
    });
  }

  private async refusal(response: Response, refused: 'sms_unavailable' | 'invalid_code'): Promise<ApiError> {
    const text = await response.text();
    if (response.status === 429) return new ApiError(HttpStatus.TOO_MANY_REQUESTS, 'too_many_requests');
    if (text.includes('phone_exists') || text.includes('already been registered')) {
      return new ApiError(HttpStatus.CONFLICT, 'phone_taken');
    }
    if (refused === 'invalid_code' && response.status < 500) {
      return new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'invalid_code');
    }
    this.logger.error(`Supabase Auth ${response.status} ${text.slice(0, 300)}`);
    return new ApiError(HttpStatus.SERVICE_UNAVAILABLE, 'sms_unavailable');
  }

  private translate(error: AuthError, refused: 'sms_unavailable' | 'invalid_code' | 'unauthorized') {
    const status = error.status ?? 0;
    if (status === 429) return new ApiError(HttpStatus.TOO_MANY_REQUESTS, 'too_many_requests');
    if (status === 0 || status >= 500 || refused === 'sms_unavailable') {
      this.logger.error(`Supabase Auth ${status} ${error.code ?? ''} ${error.message}`);
      return new ApiError(
        HttpStatus.SERVICE_UNAVAILABLE,
        refused === 'sms_unavailable' ? 'sms_unavailable' : 'internal',
      );
    }
    return refused === 'unauthorized'
      ? new ApiError(HttpStatus.UNAUTHORIZED, refused)
      : new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, refused);
  }
}

function isUnreachable(error: unknown): boolean {
  const code = (error as { code?: string }).code ?? '';
  return !code.startsWith('ERR_JW') && !code.startsWith('ERR_JOSE') || code === 'ERR_JWKS_TIMEOUT';
}

function toTokens(session: Session): Tokens {
  return {
    accessToken: session.access_token,
    refreshToken: session.refresh_token,
    expiresAt: session.expires_at ?? Math.floor(Date.now() / 1000) + session.expires_in,
  };
}
