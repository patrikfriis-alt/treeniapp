-- Deload weeks, remembered permanently (one row per deload week's Monday).
-- app_settings.deload_week_monday only holds the latest one and is overwritten, so past deload
-- weeks were forgotten. The app skips these weeks when it looks for the "previous session"
-- (pre-fill, ▲●▼ comparison, PR, stuck-weight hint, plateau check). The app adds a row itself
-- when mesocycle week 6 starts or a week is marked light by hand.

create table if not exists deload_weeks (
  monday     date primary key,
  created_at timestamptz not null default now(),
  constraint deload_weeks_monday_is_monday check (extract(isodow from monday) = 1)
);

alter table deload_weeks enable row level security;

create policy deload_weeks_select on deload_weeks
  for select to anon, authenticated using (true);
create policy deload_weeks_insert on deload_weeks
  for insert to anon, authenticated with check (true);

-- Backfill: the only deload week so far (mesocycle week 6, approved 2026-11-30)
insert into deload_weeks (monday) values ('2026-11-23') on conflict (monday) do nothing;
