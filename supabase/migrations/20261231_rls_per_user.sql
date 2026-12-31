-- UNE-94 sub-project 3: replace `using (true)` with real per-user RLS
-- (`auth.uid() = user_id`) on every table that now carries a user_id column.
-- Requires both 20261231_user_id_straightforward_tables.sql and
-- 20261231_user_id_singleton_tables.sql to already be applied.
--
-- Shared tables are untouched: fineli_foods, food_cache, model_calibration (all three
-- predate this card, no user_id, stay `using (true)`) and exercise_guides (added
-- 2026-12-01, same kind of global read-only reference data as fineli_foods — not part
-- of the per-user-data-model spec's table list, and genuinely shared: one technique
-- guide per exercise name, not per account).
--
-- coach_api_calls, food_photo_calls and food_macro_estimate_calls keep zero policies —
-- they already have no anon/authenticated policy (RLS-enabled, policy-less tables deny
-- everyone but service_role), and only the coach-chat/food-photo/food-macro-estimate
-- Edge Functions ever touch them, via the service-role key which bypasses RLS entirely.
-- Nothing to tighten there.
--
-- This repo's RLS policies have drifted from their migration history before — twice,
-- undocumented dashboard edits left food_cache/custom_foods/food_log_entries and later
-- push_subscriptions with fewer policies than their migrations describe (see
-- 20260805_fix_food_diary_insert_policies.sql and
-- 20260911_push_subscriptions_restore_policies.sql). Rather than `drop policy if exists
-- <guessed-name>`, this migration drops *whatever* policies currently exist on each
-- table (by querying pg_policies, not by guessing names) before creating the new ones,
-- so it's correct regardless of any undocumented drift.

create or replace function _une94_drop_all_policies(target_table text) returns void
language plpgsql as $$
declare
  pol record;
begin
  for pol in select policyname from pg_policies where schemaname = 'public' and tablename = target_table loop
    execute format('drop policy %I on public.%I', pol.policyname, target_table);
  end loop;
end $$;

-- custom_foods
select _une94_drop_all_policies('custom_foods');
create policy custom_foods_select on custom_foods for select to authenticated using (auth.uid() = user_id);
create policy custom_foods_insert on custom_foods for insert to authenticated with check (auth.uid() = user_id);
create policy custom_foods_update on custom_foods for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy custom_foods_delete on custom_foods for delete to authenticated using (auth.uid() = user_id);

-- food_log_entries
select _une94_drop_all_policies('food_log_entries');
create policy food_log_entries_select on food_log_entries for select to authenticated using (auth.uid() = user_id);
create policy food_log_entries_insert on food_log_entries for insert to authenticated with check (auth.uid() = user_id);
create policy food_log_entries_update on food_log_entries for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy food_log_entries_delete on food_log_entries for delete to authenticated using (auth.uid() = user_id);

-- program_sessions (was a single for-all policy)
select _une94_drop_all_policies('program_sessions');
create policy program_sessions_select on program_sessions for select to authenticated using (auth.uid() = user_id);
create policy program_sessions_insert on program_sessions for insert to authenticated with check (auth.uid() = user_id);
create policy program_sessions_update on program_sessions for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy program_sessions_delete on program_sessions for delete to authenticated using (auth.uid() = user_id);

-- program_session_exercises (was a single for-all policy)
select _une94_drop_all_policies('program_session_exercises');
create policy program_session_exercises_select on program_session_exercises for select to authenticated using (auth.uid() = user_id);
create policy program_session_exercises_insert on program_session_exercises for insert to authenticated with check (auth.uid() = user_id);
create policy program_session_exercises_update on program_session_exercises for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy program_session_exercises_delete on program_session_exercises for delete to authenticated using (auth.uid() = user_id);

-- day_session_overrides (was a single for-all policy)
select _une94_drop_all_policies('day_session_overrides');
create policy day_session_overrides_select on day_session_overrides for select to authenticated using (auth.uid() = user_id);
create policy day_session_overrides_insert on day_session_overrides for insert to authenticated with check (auth.uid() = user_id);
create policy day_session_overrides_update on day_session_overrides for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy day_session_overrides_delete on day_session_overrides for delete to authenticated using (auth.uid() = user_id);

-- step_data (no delete policy previously — kept that way)
select _une94_drop_all_policies('step_data');
create policy step_data_select on step_data for select to authenticated using (auth.uid() = user_id);
create policy step_data_insert on step_data for insert to authenticated with check (auth.uid() = user_id);
create policy step_data_update on step_data for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- water_log (no update policy previously — kept that way)
select _une94_drop_all_policies('water_log');
create policy water_log_select on water_log for select to authenticated using (auth.uid() = user_id);
create policy water_log_insert on water_log for insert to authenticated with check (auth.uid() = user_id);
create policy water_log_delete on water_log for delete to authenticated using (auth.uid() = user_id);

-- meal_templates (no update policy previously — kept that way)
select _une94_drop_all_policies('meal_templates');
create policy meal_templates_select on meal_templates for select to authenticated using (auth.uid() = user_id);
create policy meal_templates_insert on meal_templates for insert to authenticated with check (auth.uid() = user_id);
create policy meal_templates_delete on meal_templates for delete to authenticated using (auth.uid() = user_id);

-- meal_template_items (select+insert only previously — kept that way)
select _une94_drop_all_policies('meal_template_items');
create policy meal_template_items_select on meal_template_items for select to authenticated using (auth.uid() = user_id);
create policy meal_template_items_insert on meal_template_items for insert to authenticated with check (auth.uid() = user_id);

-- activity_data, body_metrics, sleep_data, workout_sessions, workout_sets: created via the
-- Supabase Dashboard, not a migration, so their exact previous policy names are unknown —
-- that's exactly the case _une94_drop_all_policies exists for. The app does full CRUD on
-- all five (manual entry add/edit/delete, Apple Watch sync writes/updates), so all four ops
-- get a per-user policy.
select _une94_drop_all_policies('activity_data');
create policy activity_data_select on activity_data for select to authenticated using (auth.uid() = user_id);
create policy activity_data_insert on activity_data for insert to authenticated with check (auth.uid() = user_id);
create policy activity_data_update on activity_data for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy activity_data_delete on activity_data for delete to authenticated using (auth.uid() = user_id);

select _une94_drop_all_policies('body_metrics');
create policy body_metrics_select on body_metrics for select to authenticated using (auth.uid() = user_id);
create policy body_metrics_insert on body_metrics for insert to authenticated with check (auth.uid() = user_id);
create policy body_metrics_update on body_metrics for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy body_metrics_delete on body_metrics for delete to authenticated using (auth.uid() = user_id);

select _une94_drop_all_policies('sleep_data');
create policy sleep_data_select on sleep_data for select to authenticated using (auth.uid() = user_id);
create policy sleep_data_insert on sleep_data for insert to authenticated with check (auth.uid() = user_id);
create policy sleep_data_update on sleep_data for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy sleep_data_delete on sleep_data for delete to authenticated using (auth.uid() = user_id);

select _une94_drop_all_policies('workout_sessions');
create policy workout_sessions_select on workout_sessions for select to authenticated using (auth.uid() = user_id);
create policy workout_sessions_insert on workout_sessions for insert to authenticated with check (auth.uid() = user_id);
create policy workout_sessions_update on workout_sessions for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy workout_sessions_delete on workout_sessions for delete to authenticated using (auth.uid() = user_id);

select _une94_drop_all_policies('workout_sets');
create policy workout_sets_select on workout_sets for select to authenticated using (auth.uid() = user_id);
create policy workout_sets_insert on workout_sets for insert to authenticated with check (auth.uid() = user_id);
create policy workout_sets_update on workout_sets for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy workout_sets_delete on workout_sets for delete to authenticated using (auth.uid() = user_id);

-- coach_messages (select+insert only previously — kept that way; coach-chat Edge Function
-- writes/reads via its service-role key, which bypasses this entirely)
select _une94_drop_all_policies('coach_messages');
create policy coach_messages_select on coach_messages for select to authenticated using (auth.uid() = user_id);
create policy coach_messages_insert on coach_messages for insert to authenticated with check (auth.uid() = user_id);

-- push_subscriptions: DELETE is intentionally client-inaccessible (see
-- 20260911_push_subscriptions_restore_policies.sql) — only check-and-notify's service
-- role prunes expired subscriptions. Keep that; just tighten select/insert/update.
select _une94_drop_all_policies('push_subscriptions');
create policy push_subscriptions_select on push_subscriptions for select to authenticated using (auth.uid() = user_id);
create policy push_subscriptions_insert on push_subscriptions for insert to authenticated with check (auth.uid() = user_id);
create policy push_subscriptions_update on push_subscriptions for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- exercises (was a single for-all policy)
select _une94_drop_all_policies('exercises');
create policy exercises_select on exercises for select to authenticated using (auth.uid() = user_id);
create policy exercises_insert on exercises for insert to authenticated with check (auth.uid() = user_id);
create policy exercises_update on exercises for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy exercises_delete on exercises for delete to authenticated using (auth.uid() = user_id);

-- fasting_sessions
select _une94_drop_all_policies('fasting_sessions');
create policy fasting_sessions_select on fasting_sessions for select to authenticated using (auth.uid() = user_id);
create policy fasting_sessions_insert on fasting_sessions for insert to authenticated with check (auth.uid() = user_id);
create policy fasting_sessions_update on fasting_sessions for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy fasting_sessions_delete on fasting_sessions for delete to authenticated using (auth.uid() = user_id);

-- deload_weeks (select+insert only previously — kept that way)
select _une94_drop_all_policies('deload_weeks');
create policy deload_weeks_select on deload_weeks for select to authenticated using (auth.uid() = user_id);
create policy deload_weeks_insert on deload_weeks for insert to authenticated with check (auth.uid() = user_id);

-- user_profile
select _une94_drop_all_policies('user_profile');
create policy user_profile_select on user_profile for select to authenticated using (auth.uid() = user_id);
create policy user_profile_insert on user_profile for insert to authenticated with check (auth.uid() = user_id);
create policy user_profile_update on user_profile for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- app_settings
select _une94_drop_all_policies('app_settings');
create policy app_settings_select on app_settings for select to authenticated using (auth.uid() = user_id);
create policy app_settings_insert on app_settings for insert to authenticated with check (auth.uid() = user_id);
create policy app_settings_update on app_settings for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- activity_goals
select _une94_drop_all_policies('activity_goals');
create policy activity_goals_select on activity_goals for select to authenticated using (auth.uid() = user_id);
create policy activity_goals_insert on activity_goals for insert to authenticated with check (auth.uid() = user_id);
create policy activity_goals_update on activity_goals for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- nutrition_goals
select _une94_drop_all_policies('nutrition_goals');
create policy nutrition_goals_select on nutrition_goals for select to authenticated using (auth.uid() = user_id);
create policy nutrition_goals_insert on nutrition_goals for insert to authenticated with check (auth.uid() = user_id);
create policy nutrition_goals_update on nutrition_goals for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- coach_notes (no insert policy previously, kept that way — a new user's first row is
-- created by the coach-chat Edge Function's service-role upsert, not by the client)
select _une94_drop_all_policies('coach_notes');
create policy coach_notes_select on coach_notes for select to authenticated using (auth.uid() = user_id);
create policy coach_notes_update on coach_notes for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop function _une94_drop_all_policies(text);
