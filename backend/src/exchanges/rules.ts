import type { Queryable } from '../db/database.js';
import type { MemberRow } from '../members/member.js';

/** Nombre de personnes avec qui un membre peut échanger en même temps. */
export const maxOpenExchanges = 2;
export const extensionDays = 15;

/**
 * L'échange mène directement aux fiançailles. `families` (rencontre des
 * familles) reste dans la base pour les anciens échanges, qui la sautent.
 */
export type Stage = 'exchange' | 'families' | 'engaged';

/** Étape qui suit, ou `undefined` au bout du parcours. */
export const nextStage = (stage: Stage): Stage | undefined =>
  stage === 'engaged' ? undefined : 'engaged';

/**
 * Verrouille les membres, toujours dans le même ordre : deux réponses
 * simultanées ne peuvent ni se bloquer, ni dépasser la limite d'échanges.
 * `no key` laisse les autres créer des lignes qui citent ces membres.
 */
export async function lockMembers(tx: Queryable, ids: string[]): Promise<Map<string, MemberRow>> {
  const rows = await tx.many<MemberRow>(
    'select * from app.members where id = any($1::uuid[]) order by id for no key update',
    [ids],
  );
  return new Map(rows.map((row) => [row.id, row]));
}

export async function countOpen(db: Queryable, memberId: string): Promise<number> {
  const row = await db.one<{ count: number }>(
    `select count(*)::int as count from app.exchanges
     where $1 in (woman_id, man_id) and closed_at is null`,
    [memberId],
  );
  return row!.count;
}

/** Échange ouvert entre deux membres. */
export async function openPair(db: Queryable, a: string, b: string): Promise<string | undefined> {
  const row = await db.one<{ id: string }>(
    `select id from app.exchanges
     where (woman_id, man_id) in (($1, $2), ($2, $1)) and closed_at is null`,
    [a, b],
  );
  return row?.id;
}
