-- UNE-94 sub-project 3: tighten RLS from `using (true)` (anon key, no real access control)
-- to `user_id = auth.uid()` for `authenticated` only, now that every personal table carries a
-- user_id column (20261231000001/000002) and the client signs in via Supabase Auth (PR #23/#24).
--
-- Shared reference tables — fineli_foods, food_cache, model_calibration, exercise_guides — are
-- untouched here on purpose; they hold the same data for every account and stay readable by
-- anon+authenticated exactly as before.
--
-- coach_api_calls, food_photo_calls and food_macro_estimate_calls are untouched too: they already
-- have RLS enabled with zero policies (service_role only), because the client never talks to them
-- directly — only the coach-chat/food-photo/food-macro-estimate Edge Functions do, and service_role
-- bypasses RLS entirely. Nothing to tighten there.
--
-- Policy names are dropped dynamically (not by hardcoded `drop policy if exists <name>`) because
-- this repo's migration history has already drifted from the live database at least twice
-- (20260811_push_subscriptions_scope_down.sql / 20260911_push_subscriptions_restore_policies.sql,
-- and 20260805_fix_food_diary_insert_policies.sql) — and 5 of these tables (activity_data,
-- body_metrics, sleep_data, workout_sessions, workout_sets) predate this repo's migrations
-- directory entirely, so their exact live policy names were never recorded here at all. Enumerating
-- pg_policies and dropping whatever is actually there sidesteps both problems.
--
-- This SQL drops anon's `using (true)` access the moment it runs; no client or Edge Function
-- change is needed first (see PR description), so there is no hand-off ordering constraint here.
--
-- RLS is enabled (idempotent) on every table in the same loop below, not just assumed on: the
-- 5 pre-migrations-directory tables above never had an `enable row level security` statement
-- recorded anywhere in this repo, so whether it was ever turned on for them could not be verified
-- by reading the migration history alone.

do $$
declare
  personal_table text;
  existing_policy record;
begin
  foreach personal_table in array array[
    'custom_foods', 'food_log_entries', 'program_sessions', 'program_session_exercises',
    'day_session_overrides', 'step_data', 'water_log', 'meal_templates', 'meal_template_items',
    'activity_data', 'body_metrics', 'sleep_data', 'workout_sessions', 'workout_sets',
    'coach_messages', 'push_subscriptions', 'exercises', 'fasting_sessions', 'deload_weeks',
    'app_settings', 'activity_goals', 'coach_notes', 'nutrition_goals', 'user_profile'
  ]
  loop
    execute format('alter table %I enable row level security', personal_table);

    for existing_policy in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = personal_table
    loop
      execute format('drop policy %I on %I', existing_policy.policyname, personal_table);
    end loop;
  end loop;
end $$;

-- custom_foods, food_log_entries: select/insert/update/delete (unchanged action set)
create policy custom_foods_select on custom_foods for select to authenticated using (user_id = auth.uid());
create policy custom_foods_insert on custom_foods for insert to authenticated with check (user_id = auth.uid());
create policy custom_foods_update on custom_foods for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy custom_foods_delete on custom_foods for delete to authenticated using (user_id = auth.uid());

create policy food_log_entries_select on food_log_entries for select to authenticated using (user_id = auth.uid());
create policy food_log_entries_insert on food_log_entries for insert to authenticated with check (user_id = auth.uid());
create policy food_log_entries_update on food_log_entries for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy food_log_entries_delete on food_log_entries for delete to authenticated using (user_id = auth.uid());

-- program_sessions, program_session_exercises, day_session_overrides, exercises: `for all` (unchanged)
create policy program_sessions_all on program_sessions for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy program_session_exercises_all on program_session_exercises for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy day_session_overrides_all on day_session_overrides for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy exercises_all on exercises for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- step_data: select/insert/update (no delete, unchanged)
create policy step_data_select on step_data for select to authenticated using (user_id = auth.uid());
create policy step_data_insert on step_data for insert to authenticated with check (user_id = auth.uid());
create policy step_data_update on step_data for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- water_log: select/insert/delete (no update, unchanged)
create policy water_log_select on water_log for select to authenticated using (user_id = auth.uid());
create policy water_log_insert on water_log for insert to authenticated with check (user_id = auth.uid());
create policy water_log_delete on water_log for delete to authenticated using (user_id = auth.uid());

-- meal_templates: select/insert/delete (no update, unchanged)
create policy meal_templates_select on meal_templates for select to authenticated using (user_id = auth.uid());
create policy meal_templates_insert on meal_templates for insert to authenticated with check (user_id = auth.uid());
create policy meal_templates_delete on meal_templates for delete to authenticated using (user_id = auth.uid());

-- meal_template_items: select/insert (no update/delete, unchanged — items are removed via the
-- template's on-delete-cascade FK, not a direct client delete)
create policy meal_template_items_select on meal_template_items for select to authenticated using (user_id = auth.uid());
create policy meal_template_items_insert on meal_template_items for insert to authenticated with check (user_id = auth.uid());

-- activity_data, workout_sets: select/insert/update/delete
create policy activity_data_select on activity_data for select to authenticated using (user_id = auth.uid());
create policy activity_data_insert on activity_data for insert to authenticated with check (user_id = auth.uid());
create policy activity_data_update on activity_data for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy activity_data_delete on activity_data for delete to authenticated using (user_id = auth.uid());

create policy workout_sets_select on workout_sets for select to authenticated using (user_id = auth.uid());
create policy workout_sets_insert on workout_sets for insert to authenticated with check (user_id = auth.uid());
create policy workout_sets_update on workout_sets for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy workout_sets_delete on workout_sets for delete to authenticated using (user_id = auth.uid());

-- body_metrics, sleep_data, workout_sessions: select/insert/update (no delete, client only upserts)
create policy body_metrics_select on body_metrics for select to authenticated using (user_id = auth.uid());
create policy body_metrics_insert on body_metrics for insert to authenticated with check (user_id = auth.uid());
create policy body_metrics_update on body_metrics for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy sleep_data_select on sleep_data for select to authenticated using (user_id = auth.uid());
create policy sleep_data_insert on sleep_data for insert to authenticated with check (user_id = auth.uid());
create policy sleep_data_update on sleep_data for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy workout_sessions_select on workout_sessions for select to authenticated using (user_id = auth.uid());
create policy workout_sessions_insert on workout_sessions for insert to authenticated with check (user_id = auth.uid());
create policy workout_sessions_update on workout_sessions for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- coach_messages: select/insert (no update/delete, unchanged)
create policy coach_messages_select on coach_messages for select to authenticated using (user_id = auth.uid());
create policy coach_messages_insert on coach_messages for insert to authenticated with check (user_id = auth.uid());

-- push_subscriptions: select/insert/update (no delete — intentional, see 20260911 migration)
create policy push_subscriptions_select on push_subscriptions for select to authenticated using (user_id = auth.uid());
create policy push_subscriptions_insert on push_subscriptions for insert to authenticated with check (user_id = auth.uid());
create policy push_subscriptions_update on push_subscriptions for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- fasting_sessions: select/insert/update/delete
create policy fasting_sessions_select on fasting_sessions for select to authenticated using (user_id = auth.uid());
create policy fasting_sessions_insert on fasting_sessions for insert to authenticated with check (user_id = auth.uid());
create policy fasting_sessions_update on fasting_sessions for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy fasting_sessions_delete on fasting_sessions for delete to authenticated using (user_id = auth.uid());

-- deload_weeks: select/insert (no update/delete, unchanged — client only upserts new rows)
create policy deload_weeks_select on deload_weeks for select to authenticated using (user_id = auth.uid());
create policy deload_weeks_insert on deload_weeks for insert to authenticated with check (user_id = auth.uid());

-- app_settings, activity_goals, nutrition_goals, user_profile: per-user singleton rows,
-- select/insert/update (same action set as before the 20261231000002 singleton-to-per-user move)
create policy app_settings_select on app_settings for select to authenticated using (user_id = auth.uid());
create policy app_settings_insert on app_settings for insert to authenticated with check (user_id = auth.uid());
create policy app_settings_update on app_settings for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy activity_goals_select on activity_goals for select to authenticated using (user_id = auth.uid());
create policy activity_goals_insert on activity_goals for insert to authenticated with check (user_id = auth.uid());
create policy activity_goals_update on activity_goals for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy nutrition_goals_select on nutrition_goals for select to authenticated using (user_id = auth.uid());
create policy nutrition_goals_insert on nutrition_goals for insert to authenticated with check (user_id = auth.uid());
create policy nutrition_goals_update on nutrition_goals for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy user_profile_select on user_profile for select to authenticated using (user_id = auth.uid());
create policy user_profile_insert on user_profile for insert to authenticated with check (user_id = auth.uid());
create policy user_profile_update on user_profile for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- coach_notes: select/update only (unchanged — coach-chat's service role upserts the row for a
-- brand-new account on its first message; the client never inserts one itself)
create policy coach_notes_select on coach_notes for select to authenticated using (user_id = auth.uid());
create policy coach_notes_update on coach_notes for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Fail loudly instead of leaving a silently-open table if `enable row level security` above
-- didn't stick for some reason (e.g. insufficient privilege on one of the 5 pre-existing tables).
do $$
declare
  personal_table text;
  rls_on boolean;
begin
  foreach personal_table in array array[
    'custom_foods', 'food_log_entries', 'program_sessions', 'program_session_exercises',
    'day_session_overrides', 'step_data', 'water_log', 'meal_templates', 'meal_template_items',
    'activity_data', 'body_metrics', 'sleep_data', 'workout_sessions', 'workout_sets',
    'coach_messages', 'push_subscriptions', 'exercises', 'fasting_sessions', 'deload_weeks',
    'app_settings', 'activity_goals', 'coach_notes', 'nutrition_goals', 'user_profile'
  ]
  loop
    select relrowsecurity into rls_on
    from pg_class
    where relnamespace = 'public'::regnamespace and relname = personal_table;

    if not rls_on then
      raise exception 'RLS is not enabled on %, aborting migration', personal_table;
    end if;
  end loop;
end $$;
