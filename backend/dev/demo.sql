-- Membres fictifs, pour le développement et la recette uniquement.
-- Aucun ne correspond à une vraie personne. Rejouable sans doublon.
insert into auth.users (id, aud, role)
select id::uuid, 'authenticated', 'authenticated' from (values
  ('00000000-0000-4000-8000-000000000001'), ('00000000-0000-4000-8000-000000000002'),
  ('00000000-0000-4000-8000-000000000003'), ('00000000-0000-4000-8000-000000000004'),
  ('00000000-0000-4000-8000-000000000005'), ('00000000-0000-4000-8000-000000000006')
) as d (id)
on conflict (id) do nothing;

insert into app.members (id, first_name, birth_year, gender, marital_status, marriage_delay,
  occupation, quote, practice, children, open_to_polygamy, family_informed, blur_photo,
  identity_verified_at, is_demo)
values
  ('00000000-0000-4000-8000-000000000001', 'Ibrahima', extract(year from now()) - 32, 'man', 'never', 'within_year',
   'Ingénieur à Rufisque', 'Je cherche une épouse avec qui bâtir un foyer calme. J’aime la mer et les grandes tablées.',
   'five_prayers', 0, false, true, false, now(), true),
  ('00000000-0000-4000-8000-000000000002', 'Cheikh', extract(year from now()) - 35, 'man', 'never', 'within_year',
   'Enseignant à Thiès', 'J’enseigne l’histoire. Je voudrais une maison pleine de livres et de rires.',
   'five_prayers', 0, false, true, true, now(), true),
  ('00000000-0000-4000-8000-000000000003', 'Omar', extract(year from now()) - 30, 'man', 'never', 'asap',
   'Commerçant à Lyon', 'Ma famille compte beaucoup. Je cherche une personne franche et patiente.',
   'five_prayers', 0, false, true, false, now(), true),
  ('00000000-0000-4000-8000-000000000004', 'Awa', extract(year from now()) - 28, 'woman', 'never', 'within_year',
   'Infirmière à Dakar', 'Je cherche un époux doux et franc. J’aimerais rester près de ma mère.',
   'five_prayers', 0, false, true, false, now(), true),
  ('00000000-0000-4000-8000-000000000005', 'Khady', extract(year from now()) - 31, 'woman', 'never', 'within_year',
   'Comptable à Thiès', 'J’aime cuisiner pour beaucoup de monde et apprendre chaque jour.',
   'five_prayers', 0, false, true, true, now(), true),
  ('00000000-0000-4000-8000-000000000006', 'Mariama', extract(year from now()) - 29, 'woman', 'never', 'asap',
   'Couturière à Lyon', 'Je veux un foyer où l’on se parle. La confiance d’abord.',
   'five_prayers', 0, false, true, false, now(), true)
on conflict (id) do nothing;
