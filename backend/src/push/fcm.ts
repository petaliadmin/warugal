import { importPKCS8, SignJWT } from 'jose';

/** Compte de service Firebase : le fichier JSON fourni par la console. */
export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

export interface PushMessage {
  title: string;
  body: string;
  /** Données lues par l'application : type d'évènement, échange concerné. */
  data: Record<string, string>;
}

export type PushResult = 'sent' | 'unregistered' | 'failed';

/** Accepte le JSON tel quel, ou encodé en base64 (plus sûr dans une variable). */
export function parseServiceAccount(raw: string): ServiceAccount {
  const text = raw.trim().startsWith('{') ? raw : Buffer.from(raw, 'base64').toString('utf8');
  const account = JSON.parse(text) as Partial<ServiceAccount>;
  if (!account.project_id || !account.client_email || !account.private_key) {
    throw new Error('FCM_SERVICE_ACCOUNT : project_id, client_email et private_key sont requis');
  }
  return account as ServiceAccount;
}

const scope = 'https://www.googleapis.com/auth/firebase.messaging';
const tokenUrl = 'https://oauth2.googleapis.com/token';

/** Envoi par l'API HTTP v1 de Firebase Cloud Messaging, sans SDK. */
export class FcmClient {
  constructor(
    private readonly account: ServiceAccount,
    private readonly fetcher: typeof fetch = fetch,
    private readonly timeoutMs = 4_000,
  ) {}

  private access?: { token: string; expiresAt: number };

  async send(deviceToken: string, message: PushMessage): Promise<PushResult> {
    const response = await this.fetcher(
      `https://fcm.googleapis.com/v1/projects/${this.account.project_id}/messages:send`,
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${await this.accessToken()}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: deviceToken,
            notification: { title: message.title, body: message.body },
            data: message.data,
            android: {
              priority: 'high',
              notification: { channel_id: 'warugal', tag: message.data.exchangeId ?? message.data.type },
            },
            apns: { payload: { aps: { sound: 'default' } } },
          },
        }),
        signal: AbortSignal.timeout(this.timeoutMs),
      },
    );
    if (response.ok) return 'sent';
    // Application désinstallée ou jeton périmé : il ne servira plus.
    if (response.status === 404) return 'unregistered';
    const text = await response.text();
    if (response.status === 400 && text.includes('registration token')) return 'unregistered';
    if (response.status === 401) this.access = undefined;
    throw new Error(`FCM ${response.status} : ${text.slice(0, 300)}`);
  }

  /** Jeton OAuth valable une heure, renouvelé cinq minutes avant la fin. */
  private async accessToken(): Promise<string> {
    if (this.access && this.access.expiresAt > Date.now() + 300_000) return this.access.token;
    const key = await importPKCS8(this.account.private_key, 'RS256');
    const now = Math.floor(Date.now() / 1000);
    const assertion = await new SignJWT({ scope })
      .setProtectedHeader({ alg: 'RS256', typ: 'JWT' })
      .setIssuer(this.account.client_email)
      .setAudience(tokenUrl)
      .setIssuedAt(now)
      .setExpirationTime(now + 3600)
      .sign(key);
    const response = await this.fetcher(tokenUrl, {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
      signal: AbortSignal.timeout(this.timeoutMs),
    });
    if (!response.ok) throw new Error(`OAuth Google ${response.status}`);
    const json = (await response.json()) as { access_token: string; expires_in: number };
    this.access = { token: json.access_token, expiresAt: Date.now() + json.expires_in * 1000 };
    return json.access_token;
  }
}
