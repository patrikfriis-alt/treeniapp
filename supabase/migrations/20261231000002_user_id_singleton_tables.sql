-- UNE-94 sub-project 2+5 (per-user data model, part B): convert the 5 singleton
-- (`id bigint primary key default 1 check (id = 1)`) tables into one-row-per-user tables.
-- user_id becomes the new primary key; the old id column is dropped entirely.
--
-- No `default auth.uid()` here (unlike the straightforward tables in the companion
-- migration) — these tables are written via upsert ("load row, if missing create it")
-- rather than plain insert, so the application always sets user_id explicitly, the same
-- way push_subscriptions already does. index.html's 5 call sites for these tables move
-- from `.eq('id', 1)` to `.eq('user_id', currentUserId)` in this same change (done in
-- the app code, not here) — splitting the schema change from the call-site update would
-- leave the app unable to find any row for these tables in between.
--
-- RLS stays `using (true)` here, same as the companion migration — tightening it to
-- `auth.uid() = user_id` is sub-project 3, a separate migration in a later PR.

alter table app_settings add column user_id uuid references auth.users(id) on delete cascade;
update app_settings set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table app_settings alter column user_id set not null;
alter table app_settings drop constraint app_settings_pkey;
alter table app_settings drop constraint app_settings_id_check;
alter table app_settings add primary key (user_id);
alter table app_settings drop column id;

alter table activity_goals add column user_id uuid references auth.users(id) on delete cascade;
update activity_goals set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table activity_goals alter column user_id set not null;
alter table activity_goals drop constraint activity_goals_pkey;
alter table activity_goals drop constraint activity_goals_id_check;
alter table activity_goals add primary key (user_id);
alter table activity_goals drop column id;

alter table coach_notes add column user_id uuid references auth.users(id) on delete cascade;
update coach_notes set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table coach_notes alter column user_id set not null;
alter table coach_notes drop constraint coach_notes_pkey;
alter table coach_notes drop constraint coach_notes_id_check;
alter table coach_notes add primary key (user_id);
alter table coach_notes drop column id;

alter table nutrition_goals add column user_id uuid references auth.users(id) on delete cascade;
update nutrition_goals set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table nutrition_goals alter column user_id set not null;
alter table nutrition_goals drop constraint nutrition_goals_pkey;
alter table nutrition_goals drop constraint nutrition_goals_id_check;
alter table nutrition_goals add primary key (user_id);
alter table nutrition_goals drop column id;

alter table user_profile add column user_id uuid references auth.users(id) on delete cascade;
update user_profile set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table user_profile alter column user_id set not null;
alter table user_profile drop constraint user_profile_pkey;
alter table user_profile drop constraint user_profile_id_check;
alter table user_profile add primary key (user_id);
alter table user_profile drop column id;
