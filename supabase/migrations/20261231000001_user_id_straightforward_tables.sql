-- UNE-94 sub-project 2+5 (per-user data model, part A): add user_id to every
-- straightforward (non-singleton) personal table and backfill existing rows to the
-- owner account (patrik.friis@gmail.com). RLS stays `using (true)` for anon/authenticated
-- in this migration on purpose — tightening to auth.uid() = user_id is sub-project 3, a
-- separate migration in a later PR, so this one can be applied and verified in isolation
-- first (no access-control behavior change here, pure schema + backfill).
--
-- `default auth.uid()` is permanent, not just a backfill convenience — it is Supabase's
-- built-in function that reads the signed-in caller's id straight from the JWT supabase-js
-- attaches to every request. That means none of this repo's plain `sb.from(...).insert(...)`
-- call sites need a code change: the column fills itself on every new row.
--
-- Exception: push_subscriptions. The client write there is an
-- upsert(..., {onConflict: 'endpoint'}), not a plain insert. `default auth.uid()` only
-- fires on the insert path — if the same device (endpoint) was previously subscribed
-- under a different account, the upsert would hit the update path and never touch
-- user_id, so notifications could end up addressed to the wrong person. index.html's
-- upsert call already sets `user_id: currentUserId` explicitly for this one table.

alter table custom_foods add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update custom_foods set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table custom_foods alter column user_id set not null;
create index custom_foods_user_id_idx on custom_foods (user_id);

alter table food_log_entries add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update food_log_entries set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table food_log_entries alter column user_id set not null;
create index food_log_entries_user_id_idx on food_log_entries (user_id);

alter table program_sessions add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update program_sessions set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table program_sessions alter column user_id set not null;
create index program_sessions_user_id_idx on program_sessions (user_id);

alter table program_session_exercises add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update program_session_exercises set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table program_session_exercises alter column user_id set not null;
create index program_session_exercises_user_id_idx on program_session_exercises (user_id);

alter table day_session_overrides add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update day_session_overrides set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table day_session_overrides alter column user_id set not null;
create index day_session_overrides_user_id_idx on day_session_overrides (user_id);

alter table step_data add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update step_data set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table step_data alter column user_id set not null;
create index step_data_user_id_idx on step_data (user_id);

-- step_date was globally unique (single-user assumption) — a second account could never log
-- steps for a date the owner already has. Per-user data needs per-user uniqueness instead.
alter table step_data drop constraint step_data_step_date_key;
alter table step_data add constraint step_data_user_id_step_date_key unique (user_id, step_date);

alter table water_log add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update water_log set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table water_log alter column user_id set not null;
create index water_log_user_id_idx on water_log (user_id);

alter table meal_templates add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update meal_templates set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table meal_templates alter column user_id set not null;
create index meal_templates_user_id_idx on meal_templates (user_id);

alter table meal_template_items add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update meal_template_items set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table meal_template_items alter column user_id set not null;
create index meal_template_items_user_id_idx on meal_template_items (user_id);

alter table activity_data add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update activity_data set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table activity_data alter column user_id set not null;
create index activity_data_user_id_idx on activity_data (user_id);

alter table body_metrics add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update body_metrics set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table body_metrics alter column user_id set not null;
create index body_metrics_user_id_idx on body_metrics (user_id);

alter table sleep_data add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update sleep_data set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table sleep_data alter column user_id set not null;
create index sleep_data_user_id_idx on sleep_data (user_id);

alter table workout_sessions add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update workout_sessions set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table workout_sessions alter column user_id set not null;
create index workout_sessions_user_id_idx on workout_sessions (user_id);

alter table workout_sets add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update workout_sets set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table workout_sets alter column user_id set not null;
create index workout_sets_user_id_idx on workout_sets (user_id);

alter table coach_messages add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update coach_messages set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table coach_messages alter column user_id set not null;
create index coach_messages_user_id_idx on coach_messages (user_id);

alter table push_subscriptions add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update push_subscriptions set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table push_subscriptions alter column user_id set not null;
create index push_subscriptions_user_id_idx on push_subscriptions (user_id);

alter table coach_api_calls add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update coach_api_calls set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table coach_api_calls alter column user_id set not null;
create index coach_api_calls_user_id_idx on coach_api_calls (user_id);

alter table food_photo_calls add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update food_photo_calls set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table food_photo_calls alter column user_id set not null;
create index food_photo_calls_user_id_idx on food_photo_calls (user_id);

alter table food_macro_estimate_calls add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update food_macro_estimate_calls set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table food_macro_estimate_calls alter column user_id set not null;
create index food_macro_estimate_calls_user_id_idx on food_macro_estimate_calls (user_id);

-- exercises: per-user from here on, but a *new* user starts with an empty list —
-- no seeding of the current default exercise library onto their account.
alter table exercises add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update exercises set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table exercises alter column user_id set not null;
create index exercises_user_id_idx on exercises (user_id);

-- name was globally unique — two accounts must each be able to have their own "Penkkipunnerrus"
-- without colliding.
alter table exercises drop constraint exercises_name_key;
alter table exercises add constraint exercises_user_id_name_key unique (user_id, name);

-- fasting_sessions and deload_weeks didn't exist yet when the 2026-08-26 per-user-data-model
-- spec enumerated 28 tables (added later, 2026-09-10 and 2026-11-30) — included here because
-- they hold exactly the same kind of personal data as the rest of this migration.
alter table fasting_sessions add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update fasting_sessions set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table fasting_sessions alter column user_id set not null;
create index fasting_sessions_user_id_idx on fasting_sessions (user_id);

-- Was "at most one active fast in the whole table" (partial unique index on a constant).
-- Per-user data means per-user exclusivity instead, or a second account could never start
-- a fast while the owner's is running.
drop index fasting_sessions_single_active_idx;
create unique index fasting_sessions_single_active_idx on fasting_sessions (user_id) where ended_at is null;

alter table deload_weeks add column user_id uuid references auth.users(id) on delete cascade default auth.uid();
update deload_weeks set user_id = (select id from auth.users where email = 'patrik.friis@gmail.com') where user_id is null;
alter table deload_weeks alter column user_id set not null;

-- Was "one deload week globally" (monday alone was the primary key). Two accounts
-- deloading the same calendar week is the expected common case (same mesocycle cadence),
-- so the key becomes (user_id, monday) instead of just monday.
alter table deload_weeks drop constraint deload_weeks_pkey;
alter table deload_weeks add primary key (user_id, monday);

-- program_sessions (text ids like 't1') and day_session_overrides (date as sole key) keep
-- their existing primary keys unchanged in this migration — same straightforward
-- add-column treatment as every other table above, per the approved per-user-data-model
-- spec. A second real account colliding on those keys is a known, accepted gap for now;
-- fixing it would mean redesigning program_session_exercises' foreign key too, which is
-- out of scope here.
