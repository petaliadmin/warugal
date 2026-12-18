import { Inject, Injectable, Logger } from '@nestjs/common';
import { Database } from '../db/database.js';
import type { PushMessage, PushResult } from './fcm.js';

/** Envoie une notification à un téléphone. Absent : les notifications sont coupées. */
export interface PushSender {
  send(deviceToken: string, message: PushMessage): Promise<PushResult>;
}

export const PUSH_SENDER = Symbol('PUSH_SENDER');

interface Recipient {
  token: string;
  language: 'fr' | 'en';
  discreet: boolean;
}

type Event =
  | { type: 'message'; exchangeId: string; from: string }
  | { type: 'interest' }
  | { type: 'match'; exchangeId: string; from: string }
  | { type: 'identity'; approved: boolean };

/**
 * Prévient un membre sur son téléphone.
 *
 * Le contenu d'un message n'est jamais envoyé : seulement qu'il en existe un.
 * En mode discret (par défaut), ni prénom ni sujet n'apparaissent, car un
 * téléphone est souvent prêté ou regardé par d'autres.
 */
@Injectable()
export class Notifier {
  private readonly logger = new Logger(Notifier.name);

  constructor(
    private readonly db: Database,
    @Inject(PUSH_SENDER) private readonly sender: PushSender | null,
  ) {}

  newMessage(to: string, from: string, exchangeId: string): Promise<void> {
    return this.notify(to, from, { type: 'message', exchangeId, from });
  }

  interest(to: string): Promise<void> {
    return this.notify(to, undefined, { type: 'interest' });
  }

  match(to: string, from: string, exchangeId: string): Promise<void> {
    return this.notify(to, from, { type: 'match', exchangeId, from });
  }

  identity(to: string, approved: boolean): Promise<void> {
    return this.notify(to, undefined, { type: 'identity', approved });
  }

  /** Ne lève jamais : une notification perdue ne doit pas faire échouer l'action. */
  private async notify(to: string, from: string | undefined, event: Event): Promise<void> {
    if (!this.sender) return;
    try {
      const rows = await this.db.many<Recipient & { from_name: string | null }>(
        `select d.token, m.language, m.discreet_alerts as discreet,
           (select first_name from app.members where id = $2) as from_name
         from app.devices d join app.members m on m.id = d.member_id
         where d.member_id = $1 and not m.paused`,
        [to, from ?? null],
      );
      await Promise.all(rows.map((row) => this.deliver(row, event, row.from_name ?? '')));
    } catch (error) {
      this.logger.warn(`Notification non envoyée : ${error instanceof Error ? error.message : error}`);
    }
  }

  private async deliver(to: Recipient, event: Event, name: string): Promise<void> {
    try {
      const result = await this.sender!.send(to.token, compose(event, to, name));
      if (result === 'unregistered') {
        await this.db.many('delete from app.devices where token = $1', [to.token]);
      }
    } catch (error) {
      this.logger.warn(`FCM : ${error instanceof Error ? error.message : error}`);
    }
  }
}

const texts = {
  fr: {
    discreet: 'Vous avez du nouveau sur Warugal.',
    message: (name: string) => `${name} vous a écrit.`,
    interest: 'Une personne s’intéresse à votre profil.',
    match: (name: string) => `Vous et ${name} pouvez maintenant échanger.`,
    approved: 'Votre identité est vérifiée.',
    rejected: 'Votre vérification d’identité est à refaire.',
  },
  en: {
    discreet: 'You have something new on Warugal.',
    message: (name: string) => `${name} sent you a message.`,
    interest: 'Someone is interested in your profile.',
    match: (name: string) => `You and ${name} can now talk.`,
    approved: 'Your identity is verified.',
    rejected: 'Your identity check needs to be done again.',
  },
};

export function compose(event: Event, to: Pick<Recipient, 'language' | 'discreet'>, name: string): PushMessage {
  const t = texts[to.language];
  const data: Record<string, string> = { type: event.type };
  if ('exchangeId' in event) data.exchangeId = event.exchangeId;
  const body = event.type === 'identity'
    ? event.approved ? t.approved : t.rejected
    : to.discreet
    ? t.discreet
    : event.type === 'message'
      ? t.message(name)
      : event.type === 'match'
        ? t.match(name)
        : t.interest;
  return { title: 'Warugal', body, data };
}
