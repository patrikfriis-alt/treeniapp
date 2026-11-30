-- Exercise guides ("ohjepankki"): one row per exercise, linked by the EXACT program/history name.
-- The gym page shows an (i) button next to an exercise that has a guide; tapping it opens the
-- guide in a bottom sheet. Plain text; lines starting with "- " are shown as bullet points.
-- Read-only for the app (anon key): rows are added/edited in the SQL editor
-- (template: scripts/data/exercise-guides-template.sql). No rows are inserted here.

create table if not exists exercise_guides (
  exercise_name text primary key,          -- exact name, e.g. 'Pec Deck (rintalaite)'
  setup         text,                       -- Asento ja säädöt
  execution     text,                       -- Suoritus
  mistakes      text,                       -- Yleiset virheet
  elbow_note    text,                       -- Kyynärpäävinkki (pulling/curling movements only)
  video_search  text,                       -- English search phrase → YouTube search link
  updated_at    timestamptz not null default now()
);

alter table exercise_guides enable row level security;

-- Read only: no insert/update/delete policies, so the app's anon key cannot write.
create policy exercise_guides_select on exercise_guides
  for select to anon, authenticated using (true);

-- Keep updated_at current on edits too (the app's offline cache notices changes by it).
create or replace function exercise_guides_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger exercise_guides_touch before update on exercise_guides
  for each row execute function exercise_guides_touch();
