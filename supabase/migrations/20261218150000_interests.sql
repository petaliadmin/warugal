-- Un intérêt reçu peut être décliné : il quitte la liste de la personne qui
-- l'a reçu et devient « sans suite » pour celle qui l'a envoyé.
alter table app.interests add column declined_at timestamptz;
