export const genders = ['woman', 'man'] as const;
export const maritalStatuses = ['never', 'divorced', 'widowed', 'married'] as const;
export const marriageDelays = ['asap', 'within_year', 'one_or_two_years'] as const;
export const practices = ['five_prayers', 'most_prayers', 'learning'] as const;

export type Gender = (typeof genders)[number];
export const minAge = 18;

/** Ligne de `app.members`. */
export interface MemberRow {
  id: string;
  first_name: string;
  birth_year: number;
  gender: Gender;
  marital_status: (typeof maritalStatuses)[number];
  marriage_delay: (typeof marriageDelays)[number];
  language: 'fr' | 'en';
  occupation: string | null;
  quote: string | null;
  practice: (typeof practices)[number] | null;
  children: number | null;
  open_to_polygamy: boolean | null;
  family_informed: boolean | null;
  blur_photo: boolean;
  discreet_alerts: boolean;
  hide_presence: boolean;
  paused: boolean;
  suspended_at: Date | null;
  suspension_note: string | null;
  seek_age_min: number | null;
  seek_age_max: number | null;
  identity_verified_at: Date | null;
  is_demo: boolean;
  photo_id: string | null;
  voice_id: string | null;
  voice_seconds: number | null;
}

/** Ce qu'un membre voit d'un autre. Jamais le numéro ni les réglages. */
export function toProfile(row: MemberRow, photoShown = false) {
  return {
    id: row.id,
    firstName: row.first_name,
    age: new Date().getUTCFullYear() - row.birth_year,
    gender: row.gender,
    maritalStatus: row.marital_status,
    marriageDelay: row.marriage_delay,
    occupation: row.occupation,
    quote: row.quote,
    practice: row.practice,
    children: row.children,
    openToPolygamy: row.open_to_polygamy,
    familyInformed: row.family_informed,
    identityVerified: row.identity_verified_at !== null,
    /** Lue par `GET /media/{photoId}` ; nulle tant qu'aucune photo n'est envoyée. */
    photoId: row.photo_id,
    /** Présentation vocale, lue par `GET /media/{id}`. */
    voice: row.voice_id ? { id: row.voice_id, seconds: row.voice_seconds } : null,
    photoBlurred: row.blur_photo,
    photoShown: !row.blur_photo || photoShown,
  };
}

/** Ce qu'un membre voit de lui-même. */
export function toSelf(row: MemberRow) {
  const { photoBlurred: _, photoShown: __, ...profile } = toProfile(row, true);
  return {
    ...profile,
    language: row.language,
    settings: {
      blurPhoto: row.blur_photo,
      discreetAlerts: row.discreet_alerts,
      hidePresence: row.hide_presence,
      pause: row.paused,
    },
    /** Âges recherchés ; nuls : pas de limite. */
    seeking: { minAge: row.seek_age_min, maxAge: row.seek_age_max },
    /** Compte suspendu par l'équipe, avec la raison donnée au membre. */
    suspended: row.suspended_at ? { note: row.suspension_note } : null,
  };
}
