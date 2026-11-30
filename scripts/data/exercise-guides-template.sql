-- Exercise guide template (table: exercise_guides, migration 20261201_exercise_guides.sql).
-- Run in the SQL editor: https://supabase.com/dashboard/project/yznuzwbbyasgqeqllxic/sql/new
--
-- • exercise_name must be the EXACT program/history name (capitalisation, ä/ö, brackets),
--   e.g. 'Pec Deck (rintalaite)'. One guide serves every session that uses the name.
-- • Text is plain text. Lines starting with "- " are shown as bullet points; other lines as
--   paragraphs. Use null (or leave the column out of the update) for a section you don't need —
--   empty sections are hidden in the app.
-- • elbow_note ("Kyynärpäävinkki") only where relevant (pulling and curling movements).
-- • video_search is an English search phrase; the app turns it into a YouTube search link.
-- • Inside the texts, write an apostrophe as two: '' (e.g. 'don''t').
-- • Running it again for the same name UPDATES that guide (updated_at refreshes automatically).

-- ── 1. Insert or update one or more guides ──────────────────────────────────────
insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note, video_search) values
(
  'EXACT EXERCISE NAME',
  E'- Setup point 1\n- Setup point 2',
  E'- Execution point 1\n- Execution point 2',
  E'- Mistake 1\n- Mistake 2',
  null,                                   -- or E'- Elbow tip'
  'english search phrase for youtube'
)
-- , ( 'ANOTHER EXACT NAME', E'…', E'…', E'…', null, '…' )
on conflict (exercise_name) do update set
  setup        = excluded.setup,
  execution    = excluded.execution,
  mistakes     = excluded.mistakes,
  elbow_note   = excluded.elbow_note,
  video_search = excluded.video_search;

-- ── 2. Check: guides whose name matches no program exercise and no logged history ──
--    (a typo here means the (i) button never appears). Should return no rows.
select g.exercise_name as unknown_name
from exercise_guides g
where not exists (select 1 from program_session_exercises p where p.exercise_name = g.exercise_name)
  and not exists (select 1 from workout_sets w where w.exercise_name = g.exercise_name);

-- ── 3. Check: current program exercises without a guide (to-do list) ──
select distinct p.exercise_name as no_guide_yet
from program_session_exercises p
where not exists (select 1 from exercise_guides g where g.exercise_name = p.exercise_name)
order by 1;

-- Remove a guide (the (i) button disappears):
-- delete from exercise_guides where exercise_name = 'EXACT EXERCISE NAME';
