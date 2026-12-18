import { HttpStatus, Injectable } from '@nestjs/common';
import { ApiError } from '../common/errors.js';
import { Database, type Queryable } from '../db/database.js';
import { processIdentityImage, UnsupportedImage } from '../media/images.js';
import { Notifier } from '../push/notifier.js';

export type IdentityState = 'none' | 'pending' | 'approved' | 'rejected';

/**
 * Vérification d'identité : une pièce et un selfie, regardés par une personne
 * de l'équipe. Les deux images sont effacées dès la décision prise.
 */
@Injectable()
export class IdentityService {
  constructor(
    private readonly db: Database,
    private readonly notifier: Notifier,
  ) {}

  async submit(memberId: string, document: Buffer, selfie: Buffer) {
    let images: [Buffer, Buffer];
    try {
      images = await Promise.all([processIdentityImage(document), processIdentityImage(selfie)]);
    } catch (error) {
      if (error instanceof UnsupportedImage) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
      throw error;
    }
    await this.db.transaction(async (tx) => {
      const member = await tx.one<{ identity_verified_at: Date | null }>(
        'select identity_verified_at from app.members where id = $1 for update',
        [memberId],
      );
      if (!member) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
      if (member.identity_verified_at) throw new ApiError(HttpStatus.CONFLICT, 'already_verified');
      // Une nouvelle demande remplace celle qui attendait encore.
      await this.dropPending(tx, memberId);
      const ids: string[] = [];
      for (const image of images) {
        const row = await tx.one<{ id: string }>(
          `insert into app.media (owner_id, kind, mime, content)
           values ($1, 'identity', 'image/webp', $2) returning id`,
          [memberId, image],
        );
        ids.push(row!.id);
      }
      await tx.many(
        'insert into app.identity_checks (member_id, document_id, selfie_id) values ($1, $2, $3)',
        [memberId, ids[0], ids[1]],
      );
    });
    return this.status(memberId);
  }

  /** Où en est la vérification, et pourquoi elle a été refusée. */
  async status(memberId: string): Promise<{ state: IdentityState; note: string | null }> {
    const row = await this.db.one<{ verified: boolean; state: IdentityState | null; note: string | null }>(
      `select m.identity_verified_at is not null as verified, c.state, c.note
       from app.members m
       left join lateral (select state, note from app.identity_checks
                          where member_id = m.id order by id desc limit 1) c on true
       where m.id = $1`,
      [memberId],
    );
    if (!row) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
    if (row.verified) return { state: 'approved', note: null };
    return { state: row.state === 'approved' ? 'pending' : (row.state ?? 'none'), note: row.note };
  }

  /** Décision de la modération. Les images sont effacées dans tous les cas. */
  async decide(checkId: number, approved: boolean, note?: string): Promise<void> {
    const memberId = await this.db.transaction(async (tx) => {
      const check = await tx.one<{ member_id: string; document_id: string | null; selfie_id: string | null }>(
        `update app.identity_checks set state = $2, decided_at = now(), note = $3
         where id = $1 and state = 'pending'
         returning member_id, document_id, selfie_id`,
        [checkId, approved ? 'approved' : 'rejected', approved ? null : note?.slice(0, 300) || null],
      );
      if (!check) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      if (approved) {
        await tx.many('update app.members set identity_verified_at = now() where id = $1', [check.member_id]);
      }
      await tx.many('delete from app.media where id = any($1::uuid[])', [
        [check.document_id, check.selfie_id].filter(Boolean),
      ]);
      return check.member_id;
    });
    await this.notifier.identity(memberId, approved);
  }

  private async dropPending(tx: Queryable, memberId: string) {
    const old = await tx.many<{ document_id: string | null; selfie_id: string | null }>(
      `delete from app.identity_checks where member_id = $1 and state = 'pending'
       returning document_id, selfie_id`,
      [memberId],
    );
    const ids = old.flatMap((o) => [o.document_id, o.selfie_id]).filter(Boolean);
    if (ids.length) await tx.many('delete from app.media where id = any($1::uuid[])', [ids]);
  }
}
