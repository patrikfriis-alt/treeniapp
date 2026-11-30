// Unit test for loadPrevSession's per-exercise queries (fetchRecentSetsPerExercise), extracted from
// index.html and run against a fake Supabase client. Run: node scripts/test-prev-session-queries.mjs
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import vm from 'node:vm';

const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const grab = (re, name) => { const m = html.match(re); assert.ok(m, `${name} not found in index.html`); return m[0]; };
const src = [
  grab(/const PREV_ROWS_PER_EXERCISE = \d+;/, 'PREV_ROWS_PER_EXERCISE'),
  grab(/\r?\nasync function fetchRecentSetsPerExercise\([\s\S]*?\r?\n\}\r?\n/, 'fetchRecentSetsPerExercise'),
  grab(/\r?\nfunction latestNormalSessionByExercise\([\s\S]*?\r?\n\}\r?\n/, 'latestNormalSessionByExercise'),
].join('\n');

// Fake workout_sets: a frequent exercise with 400 rows (100 sessions × 4 sets, every day back from
// 2026-11-27) and a rare one whose only session is old (2026-06-01).
const day = i => new Date(Date.UTC(2026, 10, 27 - i)).toISOString().slice(0, 10);
const table = [];
for (let i = 0; i < 100; i++) for (let s = 1; s <= 4; s++) table.push({ workout_date: day(i), exercise_name: 'Usein', set_number: s, weight_kg: 50 + (i % 3), reps: 10 });
for (let s = 1; s <= 3; s++) table.push({ workout_date: '2026-06-01', exercise_name: 'Harvoin', set_number: s, weight_kg: 20, reps: 12 });

// Minimal PostgREST-like query builder: records each query, applies eq/in/lt/order/limit.
function makeClient({ failFor } = {}) {
  const queries = [];
  const client = {
    from(t) {
      assert.equal(t, 'workout_sets');
      const q = { filters: [], orders: [], limit: Infinity };
      queries.push(q);
      const b = {
        select() { return b; },
        eq(c, v) { q.filters.push(r => r[c] === v); q.eq = v; return b; },
        in(c, vs) { q.filters.push(r => vs.includes(r[c])); return b; },
        lt(c, v) { q.filters.push(r => r[c] < v); q.lt = v; return b; },
        order(c, { ascending }) { q.orders.push([c, ascending]); return b; },
        limit(n) { q.limit = n; return b; },
        then(resolve) {
          if (failFor && q.eq === failFor) return resolve({ data: null, error: { message: 'boom' } });
          let rows = table.filter(r => q.filters.every(f => f(r)));
          rows.sort((a, b2) => { for (const [c, asc] of q.orders) { if (a[c] !== b2[c]) return (a[c] < b2[c] ? -1 : 1) * (asc ? 1 : -1); } return 0; });
          resolve({ data: rows.slice(0, q.limit), error: null });
        },
      };
      return b;
    },
  };
  return { client, queries };
}

const run = async (names, before, opts) => {
  const { client, queries } = makeClient(opts);
  const ctx = { sb: client }; vm.createContext(ctx);
  vm.runInContext(src + '\nthis.fetchRows = fetchRecentSetsPerExercise; this.latest = latestNormalSessionByExercise;', ctx);
  const res = await ctx.fetchRows(names, before);
  return { res, queries, latest: ctx.latest };
};

// 1. One query per distinct exercise, each with its own limit and the date bound
let { res, queries, latest } = await run(['Usein', 'Harvoin', 'Usein'], '2026-11-28');
assert.equal(queries.length, 2);
assert.deepEqual(queries.map(q => q.eq).sort(), ['Harvoin', 'Usein']);
assert.ok(queries.every(q => q.limit === 60 && q.lt === '2026-11-28'));
assert.equal(res.error, null);

// 2. The rarely done exercise is found even though the frequent one has 400 newer rows.
//    (The old single query — .in(names).limit(300) — returned only 'Usein' rows.)
const prev = latest(res.data, () => false);
assert.equal(prev['Harvoin'].length, 3);
assert.equal(prev['Harvoin'][0].workout_date, '2026-06-01');
assert.equal(prev['Usein'][0].workout_date, '2026-11-27');
assert.deepEqual(Array.from(prev['Usein'], r => r.set_number), [1, 2, 3, 4]);

// 3. Deload days skipped: with the latest 10 days marked as deload, prev comes from day 10
//    (still inside the 60-row window: 15 sessions × 4 sets)
const recentDeload = new Set(Array.from({ length: 10 }, (_, i) => day(i)));
assert.equal(latest(res.data, d => recentDeload.has(d))['Usein'][0].workout_date, day(10));

// 4. Date bound respected: nothing on or after the viewed day
({ res } = await run(['Usein'], '2026-11-20'));
assert.ok(res.data.every(r => r.workout_date < '2026-11-20'));
assert.equal(res.data[0].workout_date, '2026-11-19');

// 5. Any failed query → { data: null, error } (loadPrevSession logs it and keeps prevCache empty)
({ res } = await run(['Usein', 'Harvoin'], '2026-11-28', { failFor: 'Harvoin' }));
assert.equal(res.data, null);
assert.equal(res.error.message, 'boom');

// 6. No exercises → no queries, empty result
({ res, queries } = await run([], '2026-11-28'));
assert.equal(queries.length, 0);
assert.equal(res.data.length, 0);

console.log('prev-session queries: all cases pass');
