import { randomBytes } from 'node:crypto';
import { HttpStatus, Logger } from '@nestjs/common';
import { jwtVerify, SignJWT } from 'jose';
import { ApiError } from '../common/errors.js';
import type { Database } from '../db/database.js';
import { AuthGateway, type Tokens } from './auth.gateway.js';

/**
 * Connexion de développement, sans SMS ni Supabase : le code est toujours
 * 123456. Refusée en production par `readConfig`.
 */
export class LocalAuthGateway extends AuthGateway {
  static readonly code = '123456';
  private static readonly lifetime = 3600;
  private readonly key = randomBytes(32);
  private readonly logger = new Logger(LocalAuthGateway.name);

  constructor(private readonly db: Database) {
    super();
    this.logger.warn('Connexion locale active : aucun SMS ne part.');
  }

  async sendCode(): Promise<void> {}

  async verifyCode(phone: string, code: string) {
    if (code !== LocalAuthGateway.code) {
      throw new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'invalid_code');
    }
    const user = await this.db.one<{ id: string }>(
      `insert into auth.users (id, aud, role, phone)
       values (gen_random_uuid(), 'authenticated', 'authenticated', $1)
       on conflict (phone) do update set phone = excluded.phone returning id`,
      [phone],
    );
    return { userId: user!.id, tokens: await this.issue(user!.id) };
  }

  async refresh(refreshToken: string): Promise<Tokens> {
    const id = await this.read(refreshToken, 'refresh');
    if (!id) throw new ApiError(HttpStatus.UNAUTHORIZED, 'unauthorized');
    return this.issue(id);
  }

  userIdOf(accessToken: string): Promise<string | undefined> {
    return this.read(accessToken, 'authenticated');
  }

  /** Numéros en attente de confirmation, par membre. */
  private readonly pending = new Map<string, string>();

  async requestPhoneChange(_token: string, userId: string, phone: string): Promise<void> {
    const taken = await this.db.one('select 1 from auth.users where phone = $1 and id <> $2', [phone, userId]);
    if (taken) throw new ApiError(HttpStatus.CONFLICT, 'phone_taken');
    this.pending.set(userId, phone);
  }

  async confirmPhoneChange(_token: string, userId: string, phone: string, code: string): Promise<Tokens> {
    if (this.pending.get(userId) !== phone || code !== LocalAuthGateway.code) {
      throw new ApiError(HttpStatus.UNPROCESSABLE_ENTITY, 'invalid_code');
    }
    this.pending.delete(userId);
    await this.db.many('update auth.users set phone = $2 where id = $1', [userId, phone]);
    return this.issue(userId);
  }

  async deleteUser(userId: string): Promise<void> {
    await this.db.many('delete from auth.users where id = $1', [userId]);
  }

  private async issue(id: string): Promise<Tokens> {
    const expiresAt = Math.floor(Date.now() / 1000) + LocalAuthGateway.lifetime;
    const sign = (audience: string, exp: number) =>
      new SignJWT({}).setProtectedHeader({ alg: 'HS256' }).setSubject(id)
        .setAudience(audience).setExpirationTime(exp).setJti(randomBytes(8).toString('hex')).sign(this.key);
    return {
      accessToken: await sign('authenticated', expiresAt),
      refreshToken: await sign('refresh', expiresAt + 30 * 86_400),
      expiresAt,
    };
  }

  private async read(token: string, audience: string): Promise<string | undefined> {
    try {
      return (await jwtVerify(token, this.key, { audience, algorithms: ['HS256'] })).payload.sub;
    } catch {
      return undefined;
    }
  }
}
