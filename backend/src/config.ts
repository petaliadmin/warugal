import { parseServiceAccount, type ServiceAccount } from './push/fcm.js';

/** Réglages lus une seule fois au démarrage. Une valeur absente arrête l'API. */
export interface Config {
  port: number;
  production: boolean;
  databaseUrl: string;
  databaseCa: string | undefined;
  authMode: 'supabase' | 'local';
  supabaseUrl: string;
  supabasePublishableKey: string;
  /** Pays où un SMS peut partir. Vide : tous. Limite la fraude aux SMS. */
  smsCountries: ReadonlySet<string>;
  /** Exige une identité vérifiée pour envoyer un intérêt ou être proposé. */
  requireIdentity: boolean;
  /** Les membres fictifs répondent oui tout de suite. */
  demoPartners: boolean;
  corsOrigins: string[];
  trustProxy: number;
  /** Compte de service Firebase. Absent : pas de notifications. */
  fcmServiceAccount: ServiceAccount | undefined;
  /** Mot de passe de la page de modération. Absent : la page n'existe pas. */
  adminPassword: string | undefined;
}

export const CONFIG = Symbol('CONFIG');

type Env = Record<string, string | undefined>;

export function readConfig(env: Env = process.env): Config {
  const production = env.NODE_ENV === 'production';
  const need = (name: string): string => {
    const value = env[name]?.trim();
    if (!value) throw new Error(`Variable manquante : ${name}`);
    return value;
  };
  const flag = (name: string, fallback: boolean): boolean => {
    const value = env[name]?.trim();
    if (!value) return fallback;
    if (value !== 'true' && value !== 'false') {
      throw new Error(`${name} doit valoir true ou false`);
    }
    return value === 'true';
  };
  const list = (name: string): string[] =>
    (env[name] ?? '').split(',').map((v) => v.trim()).filter(Boolean);

  const authMode = env.AUTH_MODE?.trim() || 'supabase';
  if (authMode !== 'supabase' && authMode !== 'local') {
    throw new Error('AUTH_MODE doit valoir supabase ou local');
  }
  // Les profils de démonstration (is_demo) acceptent tout : utile en phase de
  // test, même en production. À couper avant l'ouverture au public.
  const demoPartners = flag('DEMO_PARTNERS', false);
  if (production && authMode === 'local') {
    throw new Error('AUTH_MODE=local est interdit en production');
  }
  const remote = authMode === 'supabase';
  return {
    port: Number(env.PORT ?? 3000),
    production,
    databaseUrl: need('DATABASE_URL'),
    databaseCa: env.DATABASE_CA?.replaceAll('\\n', '\n').trim() || undefined,
    authMode,
    supabaseUrl: remote ? need('SUPABASE_URL').replace(/\/$/, '') : '',
    supabasePublishableKey: remote ? need('SUPABASE_PUBLISHABLE_KEY') : '',
    smsCountries: new Set(list('SMS_COUNTRIES').map((c) => c.toUpperCase())),
    requireIdentity: flag('REQUIRE_IDENTITY', true),
    demoPartners,
    corsOrigins: list('CORS_ORIGINS'),
    trustProxy: Number(env.TRUST_PROXY ?? 0),
    fcmServiceAccount: env.FCM_SERVICE_ACCOUNT?.trim()
      ? parseServiceAccount(env.FCM_SERVICE_ACCOUNT)
      : undefined,
    adminPassword: adminPassword(env.ADMIN_PASSWORD),
  };
}

/** Assez long pour résister aux essais : la page montre des pièces d'identité. */
function adminPassword(value: string | undefined): string | undefined {
  const password = value?.trim();
  if (!password) return undefined;
  if (password.length < 16) throw new Error('ADMIN_PASSWORD doit faire au moins 16 caractères');
  return password;
}
