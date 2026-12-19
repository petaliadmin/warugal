import { HttpStatus, Injectable } from '@nestjs/common';
import { AuthGateway } from '../auth/auth.gateway.js';
import { ApiError } from '../common/errors.js';
import { Database } from '../db/database.js';
import type { SaveMemberBody, SettingsBody } from './members.controller.js';
import type { MemberRow } from './member.js';

@Injectable()
export class MembersService {
  constructor(
    private readonly db: Database,
    private readonly auth: AuthGateway,
  ) {}

  /** Profil du membre connecté ; erreur claire s'il n'a pas fini l'inscription. */
  async require(id: string): Promise<MemberRow> {
    const row = await this.db.one<MemberRow>('select * from app.members where id = $1', [id]);
    if (!row) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
    return row;
  }

  /** Crée ou met à jour le profil. Le genre ne change plus une fois choisi. */
  async save(id: string, body: SaveMemberBody): Promise<MemberRow> {
    const row = await this.db.one<MemberRow>(
      `insert into app.members (id, first_name, birth_year, gender, marital_status, marriage_delay,
         language, occupation, quote, practice, children, open_to_polygamy, family_informed, blur_photo)
       values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, coalesce($14, false))
       on conflict (id) do update set
         first_name = excluded.first_name, birth_year = excluded.birth_year,
         marital_status = excluded.marital_status, marriage_delay = excluded.marriage_delay,
         language = excluded.language,
         occupation = coalesce(excluded.occupation, app.members.occupation),
         quote = coalesce(excluded.quote, app.members.quote),
         practice = coalesce(excluded.practice, app.members.practice),
         children = coalesce(excluded.children, app.members.children),
         open_to_polygamy = coalesce(excluded.open_to_polygamy, app.members.open_to_polygamy),
         family_informed = coalesce(excluded.family_informed, app.members.family_informed),
         blur_photo = coalesce($14, app.members.blur_photo),
         updated_at = now()
       returning *`,
      [
        id, body.firstName, new Date().getUTCFullYear() - body.age, body.gender,
        body.maritalStatus, body.marriageDelay, body.language,
        body.occupation ?? null, body.quote ?? null, body.practice ?? null, body.children ?? null,
        body.openToPolygamy ?? null, body.familyInformed ?? null, body.blurPhoto ?? null,
      ],
    );
    return row!;
  }

  async updateSettings(id: string, body: SettingsBody): Promise<MemberRow> {
    const row = await this.db.one<MemberRow>(
      `update app.members set
         blur_photo = coalesce($2, blur_photo),
         discreet_alerts = coalesce($3, discreet_alerts),
         hide_presence = coalesce($4, hide_presence),
         paused = coalesce($5, paused),
         language = coalesce($6, language),
         updated_at = now()
       where id = $1 returning *`,
      [id, body.blurPhoto, body.discreetAlerts, body.hidePresence, body.pause, body.language],
    );
    if (!row) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
    return row;
  }

  async updateSeeking(id: string, minAge: number | null, maxAge: number | null): Promise<MemberRow> {
    if (minAge !== null && maxAge !== null && minAge > maxAge) {
      throw new ApiError(HttpStatus.BAD_REQUEST, 'invalid_request');
    }
    const row = await this.db.one<MemberRow>(
      `update app.members set seek_age_min = $2, seek_age_max = $3, updated_at = now()
       where id = $1 returning *`,
      [id, minAge, maxAge],
    );
    if (!row) throw new ApiError(HttpStatus.CONFLICT, 'profile_required');
    return row;
  }

  /** Efface le compte et, par cascade, tout ce qui s'y rattache. */
  async delete(id: string): Promise<void> {
    await this.auth.deleteUser(id);
  }
}
