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
  kind: 'photo' | 'voice' | 'identity';
  mime: string;
  content: Buffer;
  preview: Buffer | null;
  owner_id: string;
  current: boolean;
  intro: boolean;
  in_exchange: boolean;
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

  /** Remplace la présentation vocale du membre. */
  async setVoice(memberId: string, audio: Buffer, seconds: number): Promise<{ id: string; seconds: number }> {
    if (!isM4a(audio) || audio.length > maxVoiceBytes) {
      throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_media');
    }
    return this.db.transaction(async (tx) => {
      const member = await tx.one<{ voice_id: string | null }>(
        'select voice_id from app.members where id = $1 for update',
        [memberId],
      );
      if (!member) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
      const row = await tx.one<{ id: string }>(
        `insert into app.media (owner_id, kind, mime, content, seconds)
         values ($1, 'voice', $2, $3, $4) returning id`,
        [memberId, voiceMime, audio, seconds],
      );
      await tx.many(
        'update app.members set voice_id = $2, voice_seconds = $3, updated_at = now() where id = $1',
        [memberId, row!.id, seconds],
      );
      if (member.voice_id) await deleteMedia(tx, member.voice_id);
      return { id: row!.id, seconds };
    });
  }

  async removeVoice(memberId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const member = await tx.one<{ voice_id: string | null }>(
        'select voice_id from app.members where id = $1 for update',
        [memberId],
      );
      if (!member?.voice_id) return;
      await tx.many(
        'update app.members set voice_id = null, voice_seconds = null, updated_at = now() where id = $1',
        [memberId],
      );
      await deleteMedia(tx, member.voice_id);
    });
  }

  /**
   * Lit un fichier pour [viewerId], selon les règles de visibilité :
   * - une photo ou une présentation vocale n'est visible que de son
   *   propriétaire et des personnes qui lui sont liées (proposition, intérêt
   *   ou échange) ;
   * - la version nette d'une photo floutée exige l'accord de son propriétaire ;
   * - un vocal de message n'est lisible que par les deux personnes de l'échange ;
   * - une pièce d'identité n'est jamais servie ici, pas même à son propriétaire.
   * Sinon, le fichier est « introuvable », sans en dire plus.
   */
  async read(viewerId: string, id: string, variant: Variant): Promise<MediaFile> {
    const row = await this.db.one<AccessRow>(
      `select f.kind, f.mime, f.content, f.preview, f.owner_id,
         m.photo_id = f.id as current, m.voice_id = f.id as intro, m.blur_photo,
         exists (select from app.photo_grants g
                 where g.owner_id = f.owner_id and g.viewer_id = $2 and g.state = 'shown') as granted,
         exists (select from app.daily_proposals d
                 where d.member_id = $2 and d.profile_id = f.owner_id)
           or exists (select from app.interests i
                      where (i.from_id = f.owner_id and i.to_id = $2)
                         or (i.from_id = $2 and i.to_id = f.owner_id))
           or exists (select from app.exchanges e
                      where (e.woman_id, e.man_id) in ((f.owner_id, $2), ($2, f.owner_id)))
           as related,
         exists (select from app.messages x join app.exchanges e on e.id = x.exchange_id
                 where x.voice_id = f.id and $2 in (e.woman_id, e.man_id)) as in_exchange
       from app.media f join app.members m on m.id = f.owner_id
       where f.id = $1`,
      [id, viewerId],
    );
    if (!row || row.kind === 'identity') throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    const mine = row.owner_id === viewerId;
    if (row.kind === 'voice') {
      const allowed = row.in_exchange || (row.intro && (mine || row.related));
      if (!allowed) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
      return { mime: row.mime, bytes: row.content };
    }
    if (!mine && (!row.current || !row.related)) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    if (variant === 'preview') return { mime: 'image/webp', bytes: row.preview! };
    if (!mine && row.blur_photo && !row.granted) throw new ApiError(HttpStatus.FORBIDDEN, 'photo_hidden');
    return { mime: row.mime, bytes: row.content };
  }
}

const deleteMedia = (tx: Queryable, id: string) => tx.many('delete from app.media where id = $1', [id]);
