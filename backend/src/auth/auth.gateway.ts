export interface Tokens {
  accessToken: string;
  refreshToken: string;
  /** Fin de validité du jeton d'accès, en secondes Unix. */
  expiresAt: number;
}

/** Identité d'un membre : envoi du code, jetons, suppression. */
export abstract class AuthGateway {
  abstract sendCode(phone: string): Promise<void>;
  abstract verifyCode(phone: string, code: string): Promise<{ userId: string; tokens: Tokens }>;
  abstract refresh(refreshToken: string): Promise<Tokens>;
  /** Identifiant du membre, ou `undefined` si le jeton n'est pas valable. */
  abstract userIdOf(accessToken: string): Promise<string | undefined>;
  abstract deleteUser(userId: string): Promise<void>;

  /** Envoie un code au nouveau numéro du membre connecté. */
  abstract requestPhoneChange(accessToken: string, userId: string, phone: string): Promise<void>;

  /** Confirme le nouveau numéro ; renvoie de nouveaux jetons. */
  abstract confirmPhoneChange(
    accessToken: string, userId: string, phone: string, code: string,
  ): Promise<Tokens>;
}
