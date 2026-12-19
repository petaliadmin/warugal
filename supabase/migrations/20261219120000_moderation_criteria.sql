-- Sanctions de modération et critères de recherche.

alter table app.members
  -- Compte suspendu par l'équipe : plus proposé, plus rien à envoyer.
  add column suspended_at timestamptz,
  add column suspension_note text check (char_length(suspension_note) <= 300),
  -- Âges recherchés ; nuls : pas de limite.
  add column seek_age_min smallint check (seek_age_min between 18 and 99),
  add column seek_age_max smallint check (seek_age_max between 18 and 99),
  add constraint members_seek_ages check (seek_age_min is null or seek_age_max is null
                                          or seek_age_min <= seek_age_max);
