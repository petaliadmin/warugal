import { HttpStatus, Injectable } from '@nestjs/common';
import { ApiError } from '../common/errors.js';
import { Database, type Queryable } from '../db/database.js';
import { processPhoto, UnsupportedImage } from './images.js';

export type Variant = 'full' | 'preview';

export interface MediaFile {
  mime: string;
  bytes: Buffer;
}

/** Un vocal AAC dans un conteneur MP4 (.m4a), comme l'enregistre l'application. */
export const voiceMime = 'audio/mp4';
export const maxVoiceBytes = 1_572_864;

/** Le conteneur MP4 commence par une boîte « ftyp ». */
export const isM4a = (bytes: Buffer): boolean =>
  bytes.length > 12 && bytes.toString('latin1', 4, 8) === 'ftyp';

interface AccessRow {
  kind: 'photo' | 'voice';
  mime: string;
  content: Buffer;
  preview: Buffer | null;
  owner_id: string;
  current: boolean;
  blur_photo: boolean;
  granted: boolean;
  related: boolean;
}

@Injectable()
export class MediaService {
  constructor(private readonly db: Database) {}

  /** Remplace la photo du membre ; l'ancienne est effacée. */
  async setPhoto(memberId: string, upload: Buffer): Promise<string> {
    let photo;
    try {
      photo = await processPhoto(upload);
    } catch (error) {
      if (error instanceof UnsupportedImage) throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
      throw error;
    }
    return this.db.transaction(async (tx) => {
      const member = await tx.one<{ photo_id: string | null }>(
        'select photo_id from app.members where id = $1 for update',
        [memberId],
      );
      if (!member) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
      const row = await tx.one<{ id: string }>(
        `insert into app.media (owner_id, kind, mime, content, preview)
         values ($1, 'photo', 'image/webp', $2, $3) returning id`,
        [memberId, photo.content, photo.preview],
      );
      await tx.many('update app.members set photo_id = $2, updated_at = now() where id = $1', [
        memberId, row!.id,
      ]);
      if (member.photo_id) await deleteMedia(tx, member.photo_id);
      return row!.id;
    });
  }

  async removePhoto(memberId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const member = await tx.one<{ photo_id: string | null }>(
        'select photo_id from app.members where id = $1 for update',
        [memberId],
      );
      if (!member?.photo_id) return;
      await tx.many('update app.members set photo_id = null, updated_at = now() where id = $1', [memberId]);
      await deleteMedia(tx, member.photo_id);
    });
  }

  /**
   * Lit un fichier pour [viewerId], selon les règles de visibilité :
   * - une photo n'est visible que de son propriétaire et des personnes qui
   *   lui sont liées (proposition, intérêt ou échange) ;
   * - la version nette d'une photo floutée exige l'accord de son propriétaire ;
   * - un vocal n'est lisible que par les deux personnes de l'échange.
   * Sinon, le fichier est « introuvable », sans en dire plus.
   */
  async read(viewerId: string, id: string, variant: Variant): Promise<MediaFile> {
    const row = await this.db.one<AccessRow>(
      `select f.kind, f.mime, f.content, f.preview, f.owner_id,
         m.photo_id = f.id as current, m.blur_photo,
         exists (select from app.photo_grants g
                 where g.owner_id = f.owner_id and g.viewer_id = $2 and g.state = 'shown') as granted,
         case f.kind
           when 'photo' then
             exists (select from app.daily_proposals d
                     where d.member_id = $2 and d.profile_id = f.owner_id)
             or exists (select from app.interests i
                        where (i.from_id = f.owner_id and i.to_id = $2)
                           or (i.from_id = $2 and i.to_id = f.owner_id))
             or exists (select from app.exchanges e
                        where (e.woman_id, e.man_id) in ((f.owner_id, $2), ($2, f.owner_id)))
           else
             exists (select from app.messages x join app.exchanges e on e.id = x.exchange_id
                     where x.voice_id = f.id and $2 in (e.woman_id, e.man_id))
         end as related
       from app.media f join app.members m on m.id = f.owner_id
       where f.id = $1`,
      [id, viewerId],
    );
    if (!row) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    const mine = row.owner_id === viewerId;
    if (row.kind === 'voice') {
      if (!row.related) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      return { mime: row.mime, bytes: row.content };
    }
    if (!mine && (!row.current || !row.related)) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    if (variant === 'preview') return { mime: 'image/webp', bytes: row.preview! };
    if (!mine && row.blur_photo && !row.granted) throw new ApiError(HttpStatus.FORBIDDEN, 'photo_hidden');
    return { mime: row.mime, bytes: row.content };
  }
}

const deleteMedia = (tx: Queryable, id: string) => tx.many('delete from app.media where id = $1', [id]);
