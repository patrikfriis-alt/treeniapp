-- Program v5 (new 6-week mesocycle from Monday 2026-11-30).
-- Agreed 2026-11-19, updated with the 2026-11-25 decisions (2026-11-30): t1 gets Kaapelivipunostot
-- sivuille, t2/t3/t4 get Landmine-kierto. Every session t1–t4 ends up with 8 rows and 25 sets.
-- Run in the TreeniApp SQL editor: https://supabase.com/dashboard/project/yznuzwbbyasgqeqllxic/sql/new
--
--   STEP 1  Run the PRE-CHECK query alone (select it, "Run selected"). Every row must say ok = true
--           (29 rows). If not: stop.
--   STEP 2  Run the APPLY block (begin … commit). One transaction: if any guard fails, it raises
--           an error and NOTHING is changed.
--   STEP 3  Run the VERIFY queries.
--
-- Replaced exercises: the old row is deleted and a new row (new id) is inserted at the same
-- position, so locally cached set data of past weeks (keyed by row id) can never attach to a
-- different exercise. Rows that keep their exercise are updated in place.
-- workout_sets, program_sessions and app_settings are NOT touched.
-- The only other write: new names are added to the program editor's exercise picker (exercises).


-- ════════════════════════════════════════════════════════════════════════════
-- STEP 1 — PRE-CHECK (read-only)
-- ════════════════════════════════════════════════════════════════════════════
with expected(id, session, exercise_name, target_sets, target_display, sort_order) as (values
  (54, 't1', 'Pystypunnerruslaite',                     3, '3×10', 3),
  (55, 't1', 'Ojentajapunnerrus taljassa (kapea ote)',  3, '3×12', 4),
  (56, 't1', 'Jalkaprässi',                             3, '3×10', 5),
  (58, 't2', 'Prone row',                               4, '4×10', 1),
  (60, 't2', 'Scott-penkki',                            3, '3×10', 3),
  (63, 't2', 'Pohjenostot laitteessa',                  4, '4×15', 6),
  (67, 't3', 'Vipunostot käsipainoilla sivulle',        3, '3×12', 3),
  (68, 't3', 'Kaapeli ojentajat pään yli',              3, '3×12', 4),
  (69, 't3', 'Hack-kyykky (hack squat -laite)',         3, '3×10', 5),
  (74, 't4', 'Hauiskääntö Hammer käsipainoilla',        3, '3×12', 4),
  (76, 't4', 'Pohjenostot laitteessa',                  4, '4×15', 6),
  (86, 't5', 'Pohjenostot laitteessa (lisätreeni)',     4, '4×15', 9)
)
select 'row ' || e.id || ' ' || e.exercise_name as check,
       (p.id is not null and p.program_session_id = e.session and p.exercise_name = e.exercise_name
        and p.target_sets = e.target_sets and p.target_display = e.target_display
        and p.sort_order = e.sort_order) as ok
from expected e left join program_session_exercises p on p.id = e.id
union all
select 'rows in ' || s.id || ' = ' || s.n, coalesce(c.cnt, 0) = s.n
from (values ('t1', 6), ('t2', 7), ('t3', 6), ('t4', 7), ('t5', 10)) s(id, n)
left join (select program_session_id, count(*) cnt from program_session_exercises group by 1) c
  on c.program_session_id = s.id
union all
select 'new name not yet in program: ' || n, not exists (select 1 from program_session_exercises where exercise_name = n)
from unnest(array['Smith-pystypunnerrus', 'Rintatuettu käsipainosoutu', 'Kaapeli-reverse fly (yksikätinen)',
                  'Takakyykky', 'Suorin jaloin maastaveto (SJMV)', 'Smith-pohjenousu korokkeella',
                  'Landmine-kierto']) n
union all
select 'shared name already in t5: ' || n, exists (select 1 from program_session_exercises where program_session_id = 't5' and exercise_name = n)
from unnest(array['Ojentajapunnerrus taljassa köydellä', 'Hauiskääntö käsipainoilla kaltevalla penkillä']) n
union all
select 'shared name already in t3: Kaapelivipunostot sivuille',
       exists (select 1 from program_session_exercises where program_session_id = 't3' and exercise_name = 'Kaapelivipunostot sivuille')
union all
select 'exercises: unique constraint on name', exists (
  select 1 from pg_index i
  join pg_attribute a on a.attrelid = i.indrelid and a.attnum = i.indkey[0]
  where i.indrelid = 'public.exercises'::regclass and i.indisunique and i.indnkeyatts = 1 and a.attname = 'name')
union all
select 'workout_sets now: ' || count(*) || ' rows, ' || min(workout_date) || ' .. ' || max(workout_date) || '  (write this down)', true
from workout_sets;


-- ════════════════════════════════════════════════════════════════════════════
-- STEP 2 — APPLY
-- ════════════════════════════════════════════════════════════════════════════
begin;

do $$
declare
  n int;
  sets_before bigint; first_before date; last_before date;
  sets_after  bigint; first_after  date; last_after  date;
begin
  select count(*), min(workout_date), max(workout_date) into sets_before, first_before, last_before from workout_sets;

  -- Guard: session sizes unchanged since the pre-check
  select count(*) into n from program_session_exercises where program_session_id = 't1'; if n <> 6  then raise exception 't1: expected 6 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't2'; if n <> 7  then raise exception 't2: expected 7 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't3'; if n <> 6  then raise exception 't3: expected 6 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't4'; if n <> 7  then raise exception 't4: expected 7 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't5'; if n <> 10 then raise exception 't5: expected 10 rows, got %', n; end if;

  -- ── Replaced exercises: delete the old row (exact match on id + every column), insert the new one ──
  -- t1: Pystypunnerruslaite → Smith-pystypunnerrus 3×10
  delete from program_session_exercises where id = 54 and program_session_id = 't1' and exercise_name = 'Pystypunnerruslaite' and target_sets = 3 and target_display = '3×10' and sort_order = 3;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 54 (Pystypunnerruslaite): expected 1, got %', n; end if;
  -- t2: Prone row → Rintatuettu käsipainosoutu 4×10
  delete from program_session_exercises where id = 58 and program_session_id = 't2' and exercise_name = 'Prone row' and target_sets = 4 and target_display = '4×10' and sort_order = 1;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 58 (Prone row): expected 1, got %', n; end if;
  -- t2: Scott-penkki → Hauiskääntö käsipainoilla kaltevalla penkillä 3×12 (shares t5 history)
  delete from program_session_exercises where id = 60 and program_session_id = 't2' and exercise_name = 'Scott-penkki' and target_sets = 3 and target_display = '3×10' and sort_order = 3;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 60 (Scott-penkki): expected 1, got %', n; end if;
  -- t2: Pohjenostot laitteessa → Smith-pohjenousu korokkeella 4×12
  delete from program_session_exercises where id = 63 and program_session_id = 't2' and exercise_name = 'Pohjenostot laitteessa' and target_sets = 4 and target_display = '4×15' and sort_order = 6;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 63 (t2 Pohjenostot laitteessa): expected 1, got %', n; end if;
  -- t3: Hack-kyykky (hack squat -laite) → Takakyykky 3×10
  delete from program_session_exercises where id = 69 and program_session_id = 't3' and exercise_name = 'Hack-kyykky (hack squat -laite)' and target_sets = 3 and target_display = '3×10' and sort_order = 5;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 69 (Hack-kyykky): expected 1, got %', n; end if;
  -- t4: Hauiskääntö Hammer käsipainoilla → Suorin jaloin maastaveto (SJMV) 3×10
  delete from program_session_exercises where id = 74 and program_session_id = 't4' and exercise_name = 'Hauiskääntö Hammer käsipainoilla' and target_sets = 3 and target_display = '3×12' and sort_order = 4;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 74 (Hauiskääntö Hammer): expected 1, got %', n; end if;
  -- t5: Pohjenostot laitteessa (lisätreeni) → Smith-pohjenousu korokkeella 4×12
  delete from program_session_exercises where id = 86 and program_session_id = 't5' and exercise_name = 'Pohjenostot laitteessa (lisätreeni)' and target_sets = 4 and target_display = '4×15' and sort_order = 9;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 86 (Pohjenostot lisätreeni): expected 1, got %', n; end if;

  -- ── Kept exercises: position / target changes in place ──
  -- t1: kapea ote 4 → 5 (room for Kaapelivipunostot sivuille), Jalkaprässi 5 → 7 (stays last)
  update program_session_exercises set sort_order = 5 where id = 55 and program_session_id = 't1' and exercise_name = 'Ojentajapunnerrus taljassa (kapea ote)' and sort_order = 4;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 55 (kapea ote): expected 1, got %', n; end if;
  update program_session_exercises set sort_order = 7 where id = 56 and program_session_id = 't1' and exercise_name = 'Jalkaprässi' and sort_order = 5;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 56 (Jalkaprässi): expected 1, got %', n; end if;
  -- t3: make room for Kaapeli-reverse fly at position 3
  update program_session_exercises set sort_order = 4 where id = 67 and program_session_id = 't3' and exercise_name = 'Vipunostot käsipainoilla sivulle' and sort_order = 3;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 67 (Vipunostot käsipainoilla): expected 1, got %', n; end if;
  update program_session_exercises set sort_order = 5 where id = 68 and program_session_id = 't3' and exercise_name = 'Kaapeli ojentajat pään yli' and sort_order = 4;
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 68 (Kaapeli ojentajat): expected 1, got %', n; end if;
  -- t4: seated calf machine keeps its name and history, target 4×15 → 4×12
  update program_session_exercises set target_display = '4×12' where id = 76 and program_session_id = 't4' and exercise_name = 'Pohjenostot laitteessa' and target_sets = 4 and target_display = '4×15';
  get diagnostics n = row_count; if n <> 1 then raise exception 'row 76 (t4 Pohjenostot laitteessa): expected 1, got %', n; end if;

  -- ── New rows ──
  insert into program_session_exercises (program_session_id, exercise_name, target_sets, target_display, sort_order) values
    ('t1', 'Smith-pystypunnerrus',                          3, '3×10', 3),
    ('t1', 'Kaapelivipunostot sivuille',                    3, '3×12', 4),  -- same name as t3: shared history
    ('t1', 'Ojentajapunnerrus taljassa köydellä',           3, '3×12', 6),  -- same name as t5: shared history
    ('t2', 'Rintatuettu käsipainosoutu',                    4, '4×10', 1),
    ('t2', 'Hauiskääntö käsipainoilla kaltevalla penkillä', 3, '3×12', 3),
    ('t2', 'Smith-pohjenousu korokkeella',                  4, '4×12', 6),
    ('t2', 'Landmine-kierto',                               1, '1×15', 7),
    ('t3', 'Kaapeli-reverse fly (yksikätinen)',             3, '3×12', 3),
    ('t3', 'Takakyykky',                                    3, '3×10', 6),
    ('t3', 'Landmine-kierto',                               2, '2×15', 7),
    ('t4', 'Suorin jaloin maastaveto (SJMV)',               3, '3×10', 4),
    ('t4', 'Landmine-kierto',                               1, '1×15', 7),
    ('t5', 'Smith-pohjenousu korokkeella',                  4, '4×12', 9);

  -- ── Final shape: row counts and weekly set totals ──
  select count(*) into n from program_session_exercises where program_session_id = 't1'; if n <> 8  then raise exception 't1 after: expected 8 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't2'; if n <> 8  then raise exception 't2 after: expected 8 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't3'; if n <> 8  then raise exception 't3 after: expected 8 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't4'; if n <> 8  then raise exception 't4 after: expected 8 rows, got %', n; end if;
  select count(*) into n from program_session_exercises where program_session_id = 't5'; if n <> 10 then raise exception 't5 after: expected 10 rows, got %', n; end if;
  select sum(target_sets) into n from program_session_exercises where program_session_id = 't1'; if n <> 25 then raise exception 't1 sets: expected 25, got %', n; end if;
  select sum(target_sets) into n from program_session_exercises where program_session_id = 't2'; if n <> 25 then raise exception 't2 sets: expected 25, got %', n; end if;
  select sum(target_sets) into n from program_session_exercises where program_session_id = 't3'; if n <> 25 then raise exception 't3 sets: expected 25, got %', n; end if;
  select sum(target_sets) into n from program_session_exercises where program_session_id = 't4'; if n <> 25 then raise exception 't4 sets: expected 25, got %', n; end if;
  -- no duplicate positions inside a session, positions 0..n-1 without gaps
  select count(*) into n from (select program_session_id, sort_order from program_session_exercises
    where program_session_id in ('t1','t2','t3','t4','t5') group by 1, 2 having count(*) > 1) d;
  if n <> 0 then raise exception 'duplicate sort_order in % place(s)', n; end if;
  select count(*) into n from (select program_session_id from program_session_exercises
    where program_session_id in ('t1','t2','t3','t4','t5') group by 1 having max(sort_order) <> count(*) - 1) g;
  if n <> 0 then raise exception 'gap in sort_order in % session(s)', n; end if;

  -- workout_sets must be untouched
  select count(*), min(workout_date), max(workout_date) into sets_after, first_after, last_after from workout_sets;
  if sets_after <> sets_before or first_after <> first_before or last_after <> last_before then
    raise exception 'workout_sets changed: % % % -> % % %', sets_before, first_before, last_before, sets_after, first_after, last_after;
  end if;
end $$;

-- Program editor's exercise picker: add the new names (existing names are skipped). Needs the
-- unique constraint on exercises.name (checked in STEP 1); without it this errors and the whole
-- transaction is rolled back.
insert into exercises (name)
select distinct exercise_name from program_session_exercises
on conflict (name) do nothing;

commit;


-- ════════════════════════════════════════════════════════════════════════════
-- STEP 3 — VERIFY (read-only)
-- ════════════════════════════════════════════════════════════════════════════
-- 3a. Final program. Expected (8 rows and 25 sets in each of t1–t4):
--   t1: Rintapunnerruslaite 4×10 · Smith-penkki tasainen 3×10 · Pec Deck (rintalaite) 3×12 · Smith-pystypunnerrus 3×10
--       · Kaapelivipunostot sivuille 3×12 · Ojentajapunnerrus taljassa (kapea ote) 3×12
--       · Ojentajapunnerrus taljassa köydellä 3×12 · Jalkaprässi 3×10
--   t2: Trap bar -maastaveto 4×10 · Rintatuettu käsipainosoutu 4×10 · Alatalja vivullinen 3×10
--       · Hauiskääntö käsipainoilla kaltevalla penkillä 3×12 · Reverse Pec Deck 3×12 · Reiden koukistuslaite 3×12
--       · Smith-pohjenousu korokkeella 4×12 · Landmine-kierto 1×15
--   t3: Smith-kalteva penkki 4×10 · Pec Deck (rintalaite) 3×12 · Kaapelivipunostot sivuille 4×12
--       · Kaapeli-reverse fly (yksikätinen) 3×12 · Vipunostot käsipainoilla sivulle 3×12 · Kaapeli ojentajat pään yli 3×12
--       · Takakyykky 3×10 · Landmine-kierto 2×15
--   t4: Ylätaljalaite leveä ote 4×10 · Alatalja vivullinen 4×10 · Yksikätinen soutulaite 3×10 · Hauiskääntö kaapelilla 3×12
--       · Suorin jaloin maastaveto (SJMV) 3×10 · Reiden ojennuslaite 3×12 · Pohjenostot laitteessa 4×12
--       · Landmine-kierto 1×15
--   t5: unchanged except the last row: Smith-pohjenousu korokkeella 4×12
select program_session_id as session, sort_order, id, exercise_name, target_sets, target_display
from program_session_exercises
where program_session_id in ('t1','t2','t3','t4','t5')
order by program_session_id, sort_order;

-- 3b. workout_sets unchanged: compare with the line you wrote down in STEP 1
select count(*) as rows, min(workout_date) as first, max(workout_date) as last from workout_sets;

-- 3c. History per program exercise. history_rows = 0 → the app shows no previous-session
--     comparison, no pre-fill and no PR badge for it. Expected 0 for: Smith-pystypunnerrus,
--     Rintatuettu käsipainosoutu, Kaapeli-reverse fly (yksikätinen), Takakyykky,
--     Suorin jaloin maastaveto (SJMV), Landmine-kierto (t2, t3 and t4).
--     Shared history (same exact name): Kaapelivipunostot sivuille (t1 + t3),
--     Ojentajapunnerrus taljassa köydellä (t1 + t5), Hauiskääntö käsipainoilla kaltevalla penkillä
--     (t2 + t5), Smith-pohjenousu korokkeella (t2 + t5; 8 old rows from Oct 2026 → pre-fills, agreed).
select p.program_session_id as session, p.exercise_name, count(w.id) as history_rows, max(w.workout_date) as last_logged
from program_session_exercises p
left join workout_sets w on w.exercise_name = p.exercise_name
where p.program_session_id in ('t1','t2','t3','t4','t5')
group by p.program_session_id, p.sort_order, p.exercise_name
order by p.program_session_id, p.sort_order;

-- 3d. Settings unchanged by this script (the app itself moves mesocycle_start_monday to 2026-11-30
--     on the first gym-page load this week; deload_week_monday stays 2026-11-23)
select mesocycle_start_monday, deload_week_monday from app_settings where id = 1;
