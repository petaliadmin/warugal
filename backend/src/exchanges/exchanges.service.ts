import { HttpStatus, Inject, Injectable } from '@nestjs/common';
import { ApiError } from '../common/errors.js';
import { CONFIG, type Config } from '../config.js';
import { Database, type Queryable } from '../db/database.js';
import { maxVoiceBytes, isM4a, voiceMime } from '../media/media.service.js';
import { type MemberRow, toProfile } from '../members/member.js';
import { Notifier } from '../push/notifier.js';
import { extensionDays, lockMembers, nextStage, type Stage } from './rules.js';

interface ExchangeRow {
  id: string;
  woman_id: string;
  man_id: string;
  stage: Stage;
  ends_at: Date;
  extended: boolean;
  closed_at: Date | null;
}

interface MessageRow {
  id: number;
  client_id: string;
  sender_id: string;
  body: string | null;
  created_at: Date | string;
  voice_id: string | null;
  voice_seconds: number | null;
}

/** Colonnes d'un message, avec la durée de son vocal. */
const messageColumns = `m.id, m.client_id, m.sender_id, m.body, m.created_at, m.voice_id,
  v.seconds as voice_seconds`;
const messageSource = 'app.messages m left join app.media v on v.id = m.voice_id';

interface ViewRow extends ExchangeRow {
  started_at: Date;
  partner: MemberRow & { identity_verified_at: string | null };
  their_photo: 'requested' | 'shown' | 'hidden' | null;
  my_photo: 'requested' | 'shown' | 'hidden' | null;
  consents: { member_id: string; stage: Stage }[] | null;
  messages: MessageRow[] | null;
  last_read: number;
}

const dayMs = 86_400_000;
const recent = 30;

@Injectable()
export class ExchangesService {
  constructor(
    private readonly db: Database,
    @Inject(CONFIG) private readonly config: Config,
    private readonly notifier: Notifier,
  ) {}

  /**
   * Échanges en cours, avec leurs derniers messages : un seul appel suffit à
   * remplir l'écran sur un réseau faible. Un échange clos par l'autre reste
   * visible sept jours, pour que son message d'adieu soit lu.
   */
  async list(memberId: string, only?: string) {
    const rows = await this.db.many<ViewRow>(
      `select e.*, to_jsonb(p) as partner, theirs.state as their_photo, mine.state as my_photo,
         coalesce(r.last_message_id, 0)::int as last_read,
         (select jsonb_agg(jsonb_build_object('member_id', c.member_id, 'stage', c.stage))
            from app.stage_consents c where c.exchange_id = e.id) as consents,
         (select jsonb_agg(to_jsonb(l) order by l.id) from (
            select ${messageColumns} from ${messageSource}
            where m.exchange_id = e.id order by m.id desc limit ${recent}) l) as messages
       from app.exchanges e
       join app.members p on p.id = case when e.woman_id = $1 then e.man_id else e.woman_id end
       left join app.photo_grants theirs on theirs.owner_id = p.id and theirs.viewer_id = $1
       left join app.photo_grants mine on mine.owner_id = $1 and mine.viewer_id = p.id
       left join app.reads r on r.exchange_id = e.id and r.member_id = $1
       where $1 in (e.woman_id, e.man_id) and ($2::uuid is null or e.id = $2)
         and (e.closed_at is null
              or (e.closed_by is distinct from $1 and e.closed_at > now() - interval '7 days'
                  and not exists (select from app.reports x
                                  where x.reporter_id = $1 and x.reported_id = p.id)))
       order by coalesce((select max(created_at) from app.messages where exchange_id = e.id),
                         e.started_at) desc`,
      [memberId, only ?? null],
    );
    return rows.map((row) => this.view(memberId, row));
  }

  async get(memberId: string, id: string) {
    const [exchange] = await this.list(memberId, id);
    if (!exchange) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    return exchange;
  }

  private view(memberId: string, row: ViewRow) {
    const messages = row.messages ?? [];
    const upcoming = nextStage(row.stage);
    const agreed = new Set(
      (row.consents ?? []).filter((c) => c.stage === upcoming).map((c) => c.member_id),
    );
    const blurred = row.partner.blur_photo;
    return {
      id: row.id,
      partner: toProfile(row.partner, row.their_photo === 'shown'),
      // Un ancien échange à la rencontre des familles est encore un échange.
      stage: row.stage === 'families' ? 'exchange' : row.stage,
      daysLeft: Math.max(0, Math.ceil((row.ends_at.getTime() - Date.now()) / dayMs)),
      extended: row.extended,
      closed: row.closed_at !== null,
      iAgreed: agreed.has(memberId),
      partnerAgreed: agreed.has(row.partner.id),
      // Un refus n'est pas annoncé : la demande reste simplement en attente.
      photoRequested: blurred && (row.their_photo === 'requested' || row.their_photo === 'hidden'),
      partnerAsksPhoto: row.my_photo === 'requested',
      myPhotoShown: row.my_photo === 'shown',
      unread: messages.some((m) => m.id > row.last_read && m.sender_id !== memberId),
      startedAt: row.started_at,
      messages: messages.map((m) => toMessage(memberId, m)),
    };
  }

  /** Messages plus récents que [after], ou plus anciens que [before]. */
  async messages(memberId: string, id: string, after?: number, before?: number) {
    await this.find(this.db, memberId, id);
    const rows = await this.db.many<MessageRow>(
      `select * from (
         select ${messageColumns} from ${messageSource}
         where m.exchange_id = $1 and ($2::bigint is null or m.id > $2) and ($3::bigint is null or m.id < $3)
         order by case when $2::bigint is null then m.id end desc, m.id limit 100
       ) m order by id`,
      [id, after ?? null, before ?? null],
    );
    return rows.map((m) => toMessage(memberId, m));
  }

  send(memberId: string, id: string, clientId: string, text: string) {
    return this.deliver(memberId, id, clientId, async (tx) =>
      (await tx.one<{ id: number }>(
        `insert into app.messages (exchange_id, sender_id, client_id, body) values ($1, $2, $3, $4)
         returning id`,
        [id, memberId, clientId, text],
      ))!.id,
    );
  }

  /** Message vocal : le son et le message sont enregistrés ensemble, ou pas du tout. */
  sendVoice(memberId: string, id: string, clientId: string, audio: Buffer, seconds: number) {
    if (!isM4a(audio) || audio.length > maxVoiceBytes) {
      throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    }
    return this.deliver(memberId, id, clientId, async (tx) => {
      const media = await tx.one<{ id: string }>(
        `insert into app.media (owner_id, kind, mime, content, seconds)
         values ($1, 'voice', $2, $3, $4) returning id`,
        [memberId, voiceMime, audio, seconds],
      );
      return (await tx.one<{ id: number }>(
        `insert into app.messages (exchange_id, sender_id, client_id, voice_id) values ($1, $2, $3, $4)
         returning id`,
        [id, memberId, clientId, media!.id],
      ))!.id;
    });
  }

  /**
   * Enregistre un message une seule fois : un nouvel essai avec le même
   * [clientId], après une coupure, renvoie le message déjà reçu.
   */
  private async deliver(
    memberId: string, id: string, clientId: string, insert: (tx: Queryable) => Promise<number>,
  ) {
    const message = await this.db.transaction(async (tx) => {
      const exchange = await this.find(tx, memberId, id, 'for share');
      // Verrou sur ce couple : deux essais simultanés ne créent pas deux messages.
      await tx.many('select pg_advisory_xact_lock(hashtextextended($1, 0))', [`${memberId}:${clientId}`]);
      const known = await tx.one<MessageRow & { exchange_id: string }>(
        `select ${messageColumns}, m.exchange_id from ${messageSource}
         where m.sender_id = $1 and m.client_id = $2`,
        [memberId, clientId],
      );
      if (known) {
        if (known.exchange_id !== id) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_request');
        return { row: known, fresh: false, exchange };
      }
      this.assertOpen(exchange);
      const messageId = await insert(tx);
      const row = await tx.one<MessageRow>(
        `select ${messageColumns} from ${messageSource} where m.id = $1`,
        [messageId],
      );
      return { row: row!, fresh: true, exchange };
    });
    if (message.fresh) {
      await this.notifier.newMessage(partnerOf(message.exchange, memberId), memberId, id);
    }
    return toMessage(memberId, message.row);
  }

  async read(memberId: string, id: string, lastMessageId: number): Promise<void> {
    await this.find(this.db, memberId, id);
    // Borné au dernier message réel, sinon les suivants sembleraient déjà lus.
    await this.db.many(
      `insert into app.reads (exchange_id, member_id, last_message_id)
       select $1, $2, least($3::bigint, coalesce(max(id), 0)) from app.messages where exchange_id = $1
       on conflict (exchange_id, member_id)
       do update set last_message_id = greatest(app.reads.last_message_id, excluded.last_message_id)`,
      [id, memberId, lastMessageId],
    );
  }

  /** Accepte l'étape suivante ; elle est franchie quand les deux ont accepté. */
  async agree(memberId: string, id: string, stage: Stage) {
    await this.db.transaction(async (tx) => {
      const exchange = await this.find(tx, memberId, id, 'for update');
      this.assertOpen(exchange);
      if (exchange.stage === stage) return;
      if (nextStage(exchange.stage) !== stage) {
        throw new ApiError(HttpStatus.CONFLICT, 'invalid_transition');
      }
      const members = await lockMembers(tx, [exchange.woman_id, exchange.man_id]);
      if (this.config.requireIdentity && [...members.values()].some((m) => !m.identity_verified_at)) {
        throw new ApiError(HttpStatus.FORBIDDEN, 'identity_required');
      }
      await tx.many(
        `insert into app.stage_consents (exchange_id, member_id, stage) values ($1, $2, $3)
         on conflict do nothing`,
        [id, memberId, stage],
      );
      const agreed = await tx.many<{ member_id: string }>(
        'select member_id from app.stage_consents where exchange_id = $1 and stage = $2',
        [id, stage],
      );
      const yes = new Set(agreed.map((c) => c.member_id));
      const both = [...members.values()].every(
        (m) => yes.has(m.id) || (this.config.demoPartners && m.is_demo),
      );
      if (both) await tx.many('update app.exchanges set stage = $2 where id = $1', [id, stage]);
    });
    return this.get(memberId, id);
  }

  async extend(memberId: string, id: string) {
    await this.db.transaction(async (tx) => {
      const exchange = await this.find(tx, memberId, id, 'for update');
      this.assertOpen(exchange);
      if (exchange.stage !== 'exchange') throw new ApiError(HttpStatus.CONFLICT, 'invalid_transition');
      if (exchange.extended) throw new ApiError(HttpStatus.CONFLICT, 'already_extended');
      await tx.many(
        `update app.exchanges set extended = true,
           ends_at = greatest(ends_at, now()) + make_interval(days => $2) where id = $1`,
        [id, extensionDays],
      );
    });
    return this.get(memberId, id);
  }

  /** Clôt l'échange seul, à tout moment, avec un mot pour l'autre. */
  close(memberId: string, id: string, farewell?: string): Promise<void> {
    return this.db.transaction(async (tx) => {
      const exchange = await this.find(tx, memberId, id, 'for update');
      if (exchange.closed_at) return;
      if (farewell) {
        await tx.many(
          `insert into app.messages (exchange_id, sender_id, client_id, body)
           values ($1, $2, gen_random_uuid(), $3)`,
          [id, memberId, farewell],
        );
      }
      await tx.many(
        'update app.exchanges set closed_at = now(), closed_by = $2, farewell = $3 where id = $1',
        [id, memberId, farewell ?? null],
      );
    });
  }

  /** Demande à voir une photo floutée. Redemander tôt n'a aucun effet. */
  async requestPhoto(memberId: string, id: string) {
    const exchange = await this.find(this.db, memberId, id);
    this.assertOpen(exchange);
    const owner = partnerOf(exchange, memberId);
    const demo = this.config.demoPartners;
    await this.db.many(
      `insert into app.photo_grants (owner_id, viewer_id, state)
       select m.id, $2, case when $3 and m.is_demo then 'shown' else 'requested' end::app.photo_state
       from app.members m where m.id = $1 and m.blur_photo
       on conflict (owner_id, viewer_id) do update set state = excluded.state, updated_at = now()
       where app.photo_grants.state = 'hidden' and app.photo_grants.updated_at < now() - interval '7 days'`,
      [owner, memberId, demo],
    );
    return this.get(memberId, id);
  }

  /** Montre ou cache sa propre photo floutée à cette seule personne. */
  async showMyPhoto(memberId: string, id: string, shown: boolean) {
    const exchange = await this.find(this.db, memberId, id);
    this.assertOpen(exchange);
    await this.db.many(
      `insert into app.photo_grants (owner_id, viewer_id, state) values ($1, $2, $3)
       on conflict (owner_id, viewer_id) do update set state = excluded.state, updated_at = now()`,
      [memberId, partnerOf(exchange, memberId), shown ? 'shown' : 'hidden'],
    );
    return this.get(memberId, id);
  }

  /** Un échange auquel le membre ne participe pas est introuvable pour lui. */
  private async find(db: Queryable, memberId: string, id: string, lock: '' | 'for update' | 'for share' = '') {
    const row = await db.one<ExchangeRow>(
      `select * from app.exchanges where id = $1 and $2 in (woman_id, man_id) ${lock}`,
      [id, memberId],
    );
    if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    return row;
  }

  private assertOpen(exchange: ExchangeRow): void {
    if (exchange.closed_at) throw new ApiError(HttpStatus.CONFLICT, 'exchange_closed');
  }
}

const partnerOf = (exchange: ExchangeRow, memberId: string): string =>
  exchange.woman_id === memberId ? exchange.man_id : exchange.woman_id;

const toMessage = (memberId: string, row: MessageRow) => ({
  id: row.id,
  clientId: row.client_id,
  fromMe: row.sender_id === memberId,
  text: row.body,
  voice: row.voice_id ? { id: row.voice_id, seconds: row.voice_seconds } : null,
  sentAt: new Date(row.created_at).toISOString(),
});
