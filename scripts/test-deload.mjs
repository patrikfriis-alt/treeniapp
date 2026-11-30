// Unit test for deload-week handling, extracted from index.html (no build step in this repo).
// Run: node scripts/test-deload.mjs   (also under other time zones, e.g. TZ=America/New_York)
// Data: real workout_sets rows from weeks 47 (normal, peak) and 48 (deload, 2026-11-23) of 2026.
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import vm from 'node:vm';

const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const grab = (re, name) => { const m = html.match(re); assert.ok(m, `${name} not found in index.html`); return m[0]; };
const fn = n => grab(new RegExp(`\\r?\\nfunction ${n}\\([\\s\\S]*?\\r?\\n\\}\\r?\\n`), n);
const src = [
  grab(/const MESOCYCLE_WEEKS = \d+;/, 'MESOCYCLE_WEEKS'),
  grab(/const COLLAPSIBLE_STATUSES = \[[^\]]*\];/, 'COLLAPSIBLE_STATUSES'),
  ...['weeksBetweenMondays', 'getMesocycleWeek', 'mondayOfIso', 'isDeloadDateIn', 'deloadWeight',
      'latestNormalSessionByExercise', 'numOrNull', 'setStatus'].map(fn),
].join('\n');
const ctx = {}; vm.createContext(ctx);
vm.runInContext(src + `
this.mondayOf = mondayOfIso; this.isDeloadIn = isDeloadDateIn; this.half = deloadWeight;
this.latest = latestNormalSessionByExercise; this.status = setStatus; this.collapsible = COLLAPSIBLE_STATUSES;`, ctx);
const { mondayOf, isDeloadIn, half, latest, status, collapsible } = ctx;

// ── Rows (newest first, like loadPrevSession's query) ──
const S = (date, st, ex, kgs, reps) => kgs.map((kg, i) => ({ workout_date: date, session_type: st, exercise_name: ex, set_number: i + 1, weight_kg: kg, reps }));
const rows = [
  ...S('2026-11-29', 't4', 'Pohjenostot laitteessa', [15, 15, 15, 15], 15),
  ...S('2026-11-29', 't4', 'Alatalja vivullinen', [41, 41, 41, 41], 10),
  ...S('2026-11-28', 't3', 'Pec Deck (rintalaite)', [32, 32, 32], 12),
  ...S('2026-11-24', 't2', 'Pohjenostot laitteessa', [30, 30, 30, 30], 15),
  ...S('2026-11-24', 't2', 'Alatalja vivullinen', [41, 41, 41], 10),
  ...S('2026-11-23', 't1', 'Pec Deck (rintalaite)', [30, 30, 30], 12),
  ...S('2026-11-23', 't1', 'Rintapunnerruslaite', [32, 32, 32, 32], 10),
  ...S('2026-11-20', 't4', 'Pohjenostot laitteessa', [55, 55, 55, 55], 15),
  ...S('2026-11-20', 't4', 'Alatalja vivullinen', [82, 82, 79, 79], 10),
  ...S('2026-11-19', 't3', 'Pec Deck (rintalaite)', [59, 59, 59], 12),
  ...S('2026-11-18', 't2', 'Pohjenostot laitteessa', [55, 55, 55, 55], 15),
  ...S('2026-11-18', 't2', 'Alatalja vivullinen', [82, 82, 79], 10),
  ...S('2026-11-16', 't1', 'Pec Deck (rintalaite)', [59, 59, 59], 12),
  ...S('2026-11-16', 't1', 'Rintapunnerruslaite', [64, 64, 64, 61.5], 10),
];
const before = date => rows.filter(r => r.workout_date < date); // loadPrevSession: .lt('workout_date', viewDate)

// ── Settings as they were / are / will be ──
const duringDeload = { mesocycle_start_monday: '2026-10-19', deload_week_monday: '2026-11-23' }; // week 48
const today        = { mesocycle_start_monday: '2026-11-30', deload_week_monday: '2026-11-23' }; // 30.11, start rolled
const nextCycle    = { mesocycle_start_monday: '2026-11-30', deload_week_monday: '2027-01-04' }; // after the next deload
const table = new Set(['2026-11-23']);   // deload_weeks after the migration
const none  = new Set();                 // migration not run yet

// mondayOfIso
assert.equal(mondayOf('2026-11-23'), '2026-11-23');
assert.equal(mondayOf('2026-11-29'), '2026-11-23');   // Sunday → its Monday
assert.equal(mondayOf('2026-11-30'), '2026-11-30');
assert.equal(mondayOf('2027-01-03'), '2026-12-28');   // across the year boundary

// isDeloadDateIn: every source of truth
assert.equal(isDeloadIn('2026-11-28', none, duringDeload), true);   // cycle week 6 + deload_week_monday
assert.equal(isDeloadIn('2026-11-28', none, today), true);          // start rolled, deload_week_monday still knows
assert.equal(isDeloadIn('2026-11-28', none, nextCycle), false);     // without the table it would be forgotten …
assert.equal(isDeloadIn('2026-11-28', table, nextCycle), true);     // … the table remembers it
assert.equal(isDeloadIn('2026-11-20', table, today), false);        // week 47 is normal
assert.equal(isDeloadIn('2026-11-30', table, today), false);        // week 49 (new cycle week 1) is normal
assert.equal(isDeloadIn('2027-01-06', none, today), true);          // next cycle's week 6 (4.1.2027)
assert.equal(isDeloadIn('2026-12-02', none, { deload_week_monday: '2026-11-30' }), true); // marked by hand
assert.equal(isDeloadIn(null, table, today), false);

// deloadWeight: 50 %, 2.5 kg steps, at least 5 kg
assert.equal(half(59), 30);   // 29.5 → 30
assert.equal(half(82), 40);   // 41 → 40
assert.equal(half(55), 27.5);
assert.equal(half(64), 32.5); // 32 → 32.5
assert.equal(half(6), 5);

const prevFor = (date, settings, mondays = none) => latest(before(date), d => isDeloadIn(d, mondays, settings));
const kgs = sets => Array.from(sets, s => s.weight_kg); // Array.from: an array of this realm, not the vm's

// Case 1 — Pec Deck in t1 (23.11) and t3 (28.11) of the deload week: same base both times
let p = prevFor('2026-11-23', duringDeload);
assert.deepEqual(kgs(p['Pec Deck (rintalaite)']), [59, 59, 59]);        // t1: base = 19.11 (week 47)
p = prevFor('2026-11-28', duringDeload);
assert.deepEqual(kgs(p['Pec Deck (rintalaite)']), [59, 59, 59]);        // t3: still 19.11, NOT the 30 kg from 23.11
assert.equal(half(p['Pec Deck (rintalaite)'][0].weight_kg), 30);       // suggestion 30, not 15
// …and no false PR: 32 kg on 28.11 is below the base (59), and PRs are off in deload weeks anyway
assert.ok(!(32 > Math.max(...kgs(p['Pec Deck (rintalaite)']))));
assert.equal(isDeloadIn('2026-11-28', none, duringDeload), true);

// Case 2 — Alatalja vivullinen in t2 (24.11) and t4 (29.11)
assert.deepEqual(kgs(prevFor('2026-11-24', duringDeload)['Alatalja vivullinen']), [82, 82, 79, 79]); // 20.11 t4
assert.deepEqual(kgs(prevFor('2026-11-29', duringDeload)['Alatalja vivullinen']), [82, 82, 79, 79]); // still 20.11
assert.equal(half(82), 40);

// Case 2b — the one that really was halved twice: Pohjenostot laitteessa 55 → 30 → 15
p = prevFor('2026-11-29', duringDeload);
assert.equal(half(p['Pohjenostot laitteessa'][0].weight_kg), 27.5);   // was 15 before the fix

// Case 3 — no history: no previous session, so no comparison, pre-fill or PR
assert.equal(prevFor('2026-11-30', today, table)['Takakyykky'], undefined);

// Case 4 — first session of the new cycle, Mon 30.11 t1: compares with week 47, not the deload week
for (const [settings, mondays] of [[today, none], [today, table], [nextCycle, table]]) {
  p = prevFor('2026-11-30', settings, mondays);
  assert.deepEqual(kgs(p['Rintapunnerruslaite']), [64, 64, 64, 61.5]);  // 16.11, not 32 kg from 23.11
  assert.deepEqual(kgs(p['Pec Deck (rintalaite)']), [59, 59, 59]);      // 19.11 (t3), not 32 kg from 28.11
  assert.deepEqual(kgs(p['Alatalja vivullinen']), [82, 82, 79, 79]);
}

// Case 5 — never halved twice when deload sources overlap. Halving happens in one place per
// pre-fill (deloadWeight(prev)), and prev never comes from a deload week, whatever marked it.
const R = [ // a rarely varied exercise: 100 kg in normal weeks
  ...S('2027-01-06', 't1', 'X', [50], 10),   // cycle week 6 (start 30.11 → 4.1.2027) — already a deload session
  ...S('2026-12-30', 't1', 'X', [50], 10),   // week 5 marked light by hand (deload_week_monday 28.12)
  ...S('2026-12-23', 't1', 'X', [100], 10),  // week 4, normal
];
const prevX = (date, settings, mondays) =>
  latest(R.filter(r => r.workout_date < date), d => isDeloadIn(d, mondays, settings))['X'];
// 5a. Same week marked by hand AND cycle week 6 AND in the table → one boolean; base is the last
//     normal week (rows without the week-5 light session) → 100 → 50
const both = { mesocycle_start_monday: '2026-11-30', deload_week_monday: '2027-01-04' };
const R1 = R.filter(r => r.workout_date !== '2026-12-30');
assert.equal(isDeloadIn('2027-01-08', new Set(['2027-01-04']), both), true);
assert.equal(latest(R1.filter(r => r.workout_date < '2027-01-08'), d => isDeloadIn(d, new Set(['2027-01-04']), both))['X'][0].weight_kg, 100);
assert.equal(half(100), 50);
// 5b. Week 5 marked light by hand, then cycle week 6: week 6 skips BOTH light weeks → base is
//     week 4 (100 kg) → 50, not 25. (Table holds both Mondays, as rememberDeloadWeek stores them.)
const manualThenCycle = { mesocycle_start_monday: '2026-11-30', deload_week_monday: '2027-01-04' };
const bothWeeks = new Set(['2026-12-28', '2027-01-04']);
assert.equal(prevX('2027-01-08', manualThenCycle, bothWeeks)[0].workout_date, '2026-12-23');
assert.equal(half(prevX('2027-01-08', manualThenCycle, bothWeeks)[0].weight_kg), 50);
// 5c. Second occurrence in the same week (after the 6.1. deload session) → still 100 → 50
assert.equal(half(prevX('2027-01-09', manualThenCycle, bothWeeks)[0].weight_kg), 50);
// 5d. KNOWN LIMIT without the deload_weeks migration: deload_week_monday (28.12) is overwritten by
//     week 6 (4.1.), so the hand-marked week 5 is forgotten and its 50 kg would be halved to 25.
//     With the table (5b) this cannot happen — the migration must be run before marking weeks by hand.
assert.equal(prevX('2027-01-08', manualThenCycle, new Set())[0].weight_kg, 50);

// Neutral comparison in deload weeks: entered sets are 'logged' (no ▲●▼), still collapsible
const prevSet = { weight_kg: 59, reps: 12 };
assert.equal(status({ kg: '30', reps: '12' }, prevSet, true), 'logged');
assert.equal(status({ kg: '30', reps: '12' }, prevSet), 'worse');       // normal week: compared as before
assert.equal(status({ kg: '60', reps: '12' }, prevSet), 'better');
assert.equal(status({}, prevSet, true), 'undone');
assert.equal(status({ kg: '30', reps: '12', prefilled: true }, prevSet, true), 'prefilled');
assert.ok(collapsible.includes('logged'));

console.log(`deload: all cases pass (TZ=${process.env.TZ || 'system'})`);
