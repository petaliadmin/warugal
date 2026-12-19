import { HttpStatus, Inject, Injectable } from '@nestjs/common';
import { ApiError } from '../common/errors.js';
import { CONFIG, type Config } from '../config.js';
import { Database, type Queryable } from '../db/database.js';
import { countOpen, lockMembers, maxOpenExchanges, openPair } from '../exchanges/rules.js';
import { type MemberRow, toProfile } from '../members/member.js';
import { Notifier } from '../push/notifier.js';

export const perDay = 3;

@Injectable()
export class ProposalsService {
  constructor(
    private readonly db: Database,
    @Inject(CONFIG) private readonly config: Config,
    private readonly notifier: Notifier,
  ) {}

  /** Les profils du jour. La journée commence à minuit, heure de Dakar (UTC). */
  today(memberId: string) {
    return this.db.transaction(async (tx) => {
      const me = (await lockMembers(tx, [memberId])).get(memberId);
      if (!me) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
      await tx.many('update app.members set last_seen_at = now() where id = $1', [memberId]);
      // Un profil resté sans réponse pourra être proposé un autre jour.
      await tx.many(
        `delete from app.daily_proposals where member_id = $1 and decision is null
           and day < (now() at time zone 'utc')::date`,
        [memberId],
      );
      const { count } = (await tx.one<{ count: number }>(
        `select count(*)::int as count from app.daily_proposals
         where member_id = $1 and day = (now() at time zone 'utc')::date`,
        [memberId],
      ))!;
      if (count < perDay) await this.propose(tx, me, count);
      const rows = await tx.many<MemberRow & { decision: 'pass' | 'interest' | null; shown: boolean }>(
        `select m.*, p.decision, coalesce(g.state = 'shown', false) as shown
         from app.daily_proposals p
         join app.members m on m.id = p.profile_id
         left join app.photo_grants g on g.owner_id = m.id and g.viewer_id = p.member_id
         where p.member_id = $1 and p.day = (now() at time zone 'utc')::date
         order by p.position`,
        [memberId],
      );
      return {
        perDay,
        items: rows.map((row) => ({ decision: row.decision, profile: toProfile(row, row.shown) })),
      };
    });
  }

  /** Choisit des profils compatibles : d'abord ceux qui ont déjà dit oui. */
  private async propose(tx: Queryable, me: MemberRow, existing: number): Promise<void> {
    await tx.many(
      `insert into app.daily_proposals (member_id, day, position, profile_id)
       select $1, (now() at time zone 'utc')::date, $2::int + row_number() over (), c.id
       from (
         select m.id from app.members m
         where m.gender <> $3 and not m.paused and m.suspended_at is null
           and (m.identity_verified_at is not null or not $4)
           -- Les âges recherchés, des deux côtés.
           and ($9::int is null or extract(year from now())::int - m.birth_year >= $9)
           and ($10::int is null or extract(year from now())::int - m.birth_year <= $10)
           and (m.seek_age_min is null or extract(year from now())::int - $8::int >= m.seek_age_min)
           and (m.seek_age_max is null or extract(year from now())::int - $8::int <= m.seek_age_max)
           -- Un membre déjà marié n'est proposé qu'à qui accepte la polygamie.
           and not (m.marital_status = 'married' and $5::boolean is false)
           and not ($6 = 'married' and m.open_to_polygamy is false)
           and not exists (select from app.daily_proposals p
                           where p.member_id = $1 and p.profile_id = m.id)
           and not exists (select from app.exchanges e
                           where (e.woman_id, e.man_id) in (($1, m.id), (m.id, $1)))
           and not exists (select from app.reports r
                           where (r.reporter_id, r.reported_id) in (($1, m.id), (m.id, $1)))
         order by
           exists (select from app.interests i
                   where i.from_id = m.id and i.to_id = $1 and i.expires_at > now()
                     and i.declined_at is null) desc,
           (m.marriage_delay = $7) desc,
           abs(m.birth_year - $8::int),
           m.last_seen_at desc, m.id
         limit ${perDay} - $2::int
       ) c`,
      [me.id, existing, me.gender, this.config.requireIdentity, me.open_to_polygamy,
        me.marital_status, me.marriage_delay, me.birth_year, me.seek_age_min, me.seek_age_max],
    );
  }

  async pass(memberId: string, profileId: string): Promise<void> {
    await this.decide(this.db, memberId, profileId, 'pass');
  }

  /**
   * Envoie un intérêt. S'il est réciproque, l'échange s'ouvre aussitôt.
   * [via] `proposal` : la personne est un profil du jour ; `answer` : elle nous
   * a envoyé un intérêt, auquel on répond depuis la liste des intérêts reçus.
   */
  async interest(
    memberId: string, profileId: string, via: 'proposal' | 'answer' = 'proposal',
  ): Promise<{ status: 'sent' | 'matched'; exchangeId?: string }> {
    const { event, ...answer } = await this.recordInterest(memberId, profileId, via);
    // Après validation : une notification ne part jamais pour un changement annulé.
    if (event === 'interest') await this.notifier.interest(profileId);
    if (event === 'match') await this.notifier.match(profileId, memberId, answer.exchangeId!);
    return answer;
  }

  private recordInterest(memberId: string, profileId: string, via: 'proposal' | 'answer'): Promise<{
    status: 'sent' | 'matched'; exchangeId?: string; event?: 'interest' | 'match';
  }> {
    return this.db.transaction(async (tx) => {
      const members = await lockMembers(tx, [memberId, profileId]);
      const me = members.get(memberId);
      const other = members.get(profileId);
      if (!me) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
      if (!other) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');

      const open = await openPair(tx, memberId, profileId);
      if (open) return { status: 'matched', exchangeId: open };
      if (this.config.requireIdentity && !me.identity_verified_at) {
        throw new ApiError(HttpStatus.FORBIDDEN, 'identity_required');
      }
      if ((await countOpen(tx, memberId)) >= maxOpenExchanges) {
        throw new ApiError(HttpStatus.CONFLICT, 'too_many_exchanges');
      }
      if (via === 'proposal') {
        await this.decide(tx, memberId, profileId, 'interest');
      } else {
        if (!(await pending(tx, profileId, memberId))) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
        await answerProposal(tx, memberId, profileId, 'interest');
      }
      await tx.many(
        `insert into app.interests (from_id, to_id) values ($1, $2)
         on conflict (from_id, to_id) do update
           set created_at = now(), expires_at = excluded.expires_at, declined_at = null`,
        [memberId, profileId],
      );
      const back = await pending(tx, profileId, memberId);
      const agrees = back !== undefined || (this.config.demoPartners && other.is_demo);
      // L'autre parle déjà à deux personnes : l'intérêt attend qu'il se libère.
      if (!agrees || (await countOpen(tx, profileId)) >= maxOpenExchanges) {
        return { status: 'sent', event: 'interest' };
      }

      await tx.many(
        `delete from app.interests where (from_id, to_id) in (($1, $2), ($2, $1))`,
        [memberId, profileId],
      );
      const [woman, man] = me.gender === 'woman' ? [memberId, profileId] : [profileId, memberId];
      const exchange = await tx.one<{ id: string }>(
        'insert into app.exchanges (woman_id, man_id) values ($1, $2) returning id',
        [woman, man],
      );
      return { status: 'matched', exchangeId: exchange!.id, event: 'match' };
    });
  }

  /** Annule une réponse, tant que l'échange n'est pas ouvert. */
  undo(memberId: string, profileId: string): Promise<void> {
    return this.db.transaction(async (tx) => {
      await lockMembers(tx, [memberId, profileId]);
      if (await openPair(tx, memberId, profileId)) {
        throw new ApiError(HttpStatus.CONFLICT, 'already_matched');
      }
      const row = await tx.one(
        `update app.daily_proposals set decision = null, decided_at = null
         where member_id = $1 and profile_id = $2 returning 1`,
        [memberId, profileId],
      );
      if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      await tx.many('delete from app.interests where from_id = $1 and to_id = $2', [memberId, profileId]);
    });
  }

  /**
   * Intérêts reçus (en attente d'une réponse) et envoyés (en attente, ou
   * restés sans suite). Une fois réciproques, ils deviennent un échange et
   * quittent ces listes.
   */
  async list(memberId: string) {
    const rows = await this.db.many<MemberRow & {
      direction: 'received' | 'sent'; sent_at: Date; expires: Date; declined: boolean; shown: boolean;
    }>(
      `select m.*, i.direction, i.created_at as sent_at, i.expires_at as expires,
         i.declined_at is not null as declined, coalesce(g.state = 'shown', false) as shown
       from (
         select from_id as other, 'received' as direction, created_at, expires_at, declined_at
         from app.interests
         where to_id = $1 and declined_at is null and expires_at > now()
         union all
         select to_id, 'sent', created_at, expires_at, declined_at
         from app.interests where from_id = $1
       ) i
       join app.members m on m.id = i.other
       left join app.photo_grants g on g.owner_id = m.id and g.viewer_id = $1
       where not m.paused and m.suspended_at is null
         and not exists (select from app.exchanges e
                         where (e.woman_id, e.man_id) in (($1, m.id), (m.id, $1)) and e.closed_at is null)
         and not exists (select from app.reports r
                         where (r.reporter_id, r.reported_id) in (($1, m.id), (m.id, $1)))
       order by i.created_at desc
       limit 100`,
      [memberId],
    );
    const item = (row: (typeof rows)[number]) => ({
      profile: toProfile(row, row.shown),
      sentAt: new Date(row.sent_at).toISOString(),
      expiresAt: new Date(row.expires).toISOString(),
      // Décliné ou expiré : on ne dit pas lequel, pour ménager chacun.
      status: row.declined || new Date(row.expires) <= new Date() ? 'closed' : 'pending',
    });
    return {
      received: rows.filter((r) => r.direction === 'received').map(item),
      sent: rows.filter((r) => r.direction === 'sent').map(item),
    };
  }

  /** Décline un intérêt reçu. L'autre le voit seulement « sans suite ». */
  async decline(memberId: string, fromId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const row = await tx.one(
        `update app.interests set declined_at = now()
         where from_id = $1 and to_id = $2 and declined_at is null returning 1`,
        [fromId, memberId],
      );
      if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      await answerProposal(tx, memberId, fromId, 'pass');
    });
  }

  /** Retire un intérêt envoyé, tant que l'échange n'est pas ouvert. */
  async withdraw(memberId: string, toId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const row = await tx.one(
        'delete from app.interests where from_id = $1 and to_id = $2 returning 1',
        [memberId, toId],
      );
      if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      await answerProposal(tx, memberId, toId, 'pass');
    });
  }

  /** On ne répond qu'à une personne qui nous a été proposée. */
  private async decide(db: Queryable, memberId: string, profileId: string, decision: 'pass' | 'interest') {
    const row = await db.one(
      `update app.daily_proposals set decision = $3, decided_at = now()
       where member_id = $1 and profile_id = $2 returning 1`,
      [memberId, profileId, decision],
    );
    if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
  }
}

/** Un intérêt de [from] vers [to], toujours valable. */
const pending = (db: Queryable, from: string, to: string) =>
  db.one(
    `select 1 from app.interests
     where from_id = $1 and to_id = $2 and expires_at > now() and declined_at is null`,
    [from, to],
  );

/** Note la réponse sur le profil du jour, s'il y en a un. */
const answerProposal = (db: Queryable, memberId: string, profileId: string, decision: 'pass' | 'interest') =>
  db.many(
    `update app.daily_proposals set decision = $3, decided_at = now()
     where member_id = $1 and profile_id = $2`,
    [memberId, profileId, decision],
  );
