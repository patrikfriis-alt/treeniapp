// Unit tests for v1.49.0 gym-page fixes, extracted from index.html (no build step):
//   1. emptying a set deletes it from workout_sets (syncSet + multi-column eq in attemptWrite)
//   2. rest timer counts down from a fixed end time (survives a locked phone)
// Run: node scripts/test-sali-fixes.mjs
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import vm from 'node:vm';

const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const grab = (re, name) => { const m = html.match(re); assert.ok(m, `${name} not found in index.html`); return m[0]; };
const fn = n => grab(new RegExp(`\\r?\\n(?:async )?function ${n}\\([\\s\\S]*?\\r?\\n\\}\\r?\\n`), n);

// ── 1a. attemptWrite: single eq (old callers, queued entries) and an array of eqs ──
function makeSb() {
  const calls = [];
  const sb = {
    from(table) {
      const c = { table, ops: [] }; calls.push(c);
      const b = {
        insert(p) { c.ops.push(['insert', p]); return b; },
        upsert(p, o) { c.ops.push(['upsert', p, o]); return b; },
        update(p) { c.ops.push(['update', p]); return b; },
        delete() { c.ops.push(['delete']); return b; },
        eq(col, v) { c.ops.push(['eq', col, v]); return b; },
        then(res) { res({ error: null }); },
      };
      return b;
    },
  };
  return { sb, calls };
}
{
  const { sb, calls } = makeSb();
  const ctx = { sb, console }; vm.createContext(ctx);
  vm.runInContext(fn('attemptWrite') + '\nthis.attemptWrite = attemptWrite;', ctx);

  let r = await ctx.attemptWrite({ table: 'water_log', op: 'delete', eq: { column: 'id', value: 7 } });
  assert.equal(r.error, null);
  assert.deepEqual(calls[0].ops, [['delete'], ['eq', 'id', 7]]);

  r = await ctx.attemptWrite({ table: 'coach_notes', op: 'update', payload: { notes: '' }, eq: { column: 'id', value: 1 } });
  assert.deepEqual(calls[1].ops, [['update', { notes: '' }], ['eq', 'id', 1]]);

  r = await ctx.attemptWrite({ table: 'workout_sets', op: 'delete', eq: [
    { column: 'workout_date', value: '2026-12-14' }, { column: 'exercise_name', value: 'Pec Deck (rintalaite)' }, { column: 'set_number', value: 2 }] });
  assert.equal(r.error, null);
  assert.deepEqual(calls[2].ops, [['delete'], ['eq', 'workout_date', '2026-12-14'], ['eq', 'exercise_name', 'Pec Deck (rintalaite)'], ['eq', 'set_number', 2]]);

  // A delete/update without a filter is refused (would hit every row) and never reaches the client
  const before = calls.length;
  r = await ctx.attemptWrite({ table: 'workout_sets', op: 'delete' });
  assert.ok(r.error && /needs eq/.test(r.error.message));
  r = await ctx.attemptWrite({ table: 'workout_sets', op: 'delete', eq: [] });
  assert.ok(r.error);
  assert.ok(calls.slice(before).every(c => !c.ops.some(o => o[0] === 'eq')));
  assert.ok(calls.slice(before).every(c => c.ops.length === 1));   // only delete(), never awaited/executed

  r = await ctx.attemptWrite({ table: 'x', op: 'upsert', payload: { a: 1 }, opts: { onConflict: 'a' } });
  assert.deepEqual(calls.at(-1).ops, [['upsert', { a: 1 }, { onConflict: 'a' }]]);
}

// ── 1b. syncSet: a filled set upserts, an emptied set deletes the same key ──
{
  const writes = [];
  const sets = {};
  const ctx = {
    console: { error: () => {}, log: console.log },
    daySession: () => ({ ex: [{ _id: 3, n: 'Pec Deck (rintalaite)' }] }),
    getED: () => ({ sets: sets.v }),
    wStart: () => ({ date: new Date(2026, 11, 14) }),           // Monday 14.12.2026
    numOrNull: v => (Number.isFinite(v) ? v : null),
    sbWrite: async w => { writes.push(w); return { error: null }; },
  };
  vm.createContext(ctx);
  vm.runInContext([fn('localIso'), fn('syncSet')].join('\n') + '\nthis.syncSet = syncSet;', ctx);

  sets.v = [{ kg: '66', reps: '12' }, { kg: '64', reps: '12' }];
  await ctx.syncSet(0, 2, 't3', 3, 1);                          // Wednesday, set 2
  assert.equal(writes[0].op, 'upsert');
  assert.deepEqual({ ...writes[0].payload }, { workout_date: '2026-12-16', exercise_name: 'Pec Deck (rintalaite)', set_number: 2, weight_kg: 64, reps: 12, session_type: 't3' });

  sets.v = [{ kg: '66', reps: '12' }, { kg: '', reps: '' }];
  await ctx.syncSet(0, 2, 't3', 3, 1);
  const del = writes[1];
  assert.equal(del.op, 'delete');
  assert.equal(del.table, 'workout_sets');
  assert.deepEqual(Array.from(del.eq, c => [c.column, c.value]),
    [['workout_date', '2026-12-16'], ['exercise_name', 'Pec Deck (rintalaite)'], ['set_number', 2]]);
  // payload lets reconcileSessionWithServer see a queued offline delete as pending
  assert.deepEqual({ ...del.payload }, { workout_date: '2026-12-16', exercise_name: 'Pec Deck (rintalaite)', set_number: 2, session_type: 't3' });

  // Missing set object (never touched) → also a delete, same key
  sets.v = [];
  await ctx.syncSet(0, 0, 't1', 3, 0);
  assert.equal(writes[2].op, 'delete');
  assert.equal(writes[2].eq[0].value, '2026-12-14');

  // Only one field cleared → still an upsert with null in that field (unchanged behaviour)
  sets.v = [{ kg: '', reps: '10' }];
  await ctx.syncSet(0, 0, 't1', 3, 0);
  assert.equal(writes[3].op, 'upsert');
  assert.equal(writes[3].payload.weight_kg, null);
  assert.equal(writes[3].payload.reps, 10);
}

// ── 2. Rest timer ──
{
  let now = 1_000_000;
  const els = {
    'rest-timer': { classList: new Set(['hidden']), }, 'rest-timer-count': { textContent: '' }, 'rest-timer-label': { textContent: 'Lepo' },
  };
  for (const e of Object.values(els)) if (e.classList) {
    const s = e.classList; e.classList = { add: (...c) => c.forEach(x => s.add(x)), remove: (...c) => c.forEach(x => s.delete(x)), has: c => s.has(c) };
  }
  let beeps = 0, intervalFn = null, cleared = 0;
  const listeners = {};
  const ctx = {
    Date: { now: () => now },
    Math,
    appSettings: { rest_timer_seconds: 90 },
    document: { getElementById: id => els[id] || null, addEventListener: (t, f) => { listeners[t] = f; }, hidden: false },
    setInterval: f => { intervalFn = f; return 1; },
    clearInterval: () => { cleared++; },
    setTimeout: () => 0,
    playRestDone: () => { beeps++; },
  };
  vm.createContext(ctx);
  vm.runInContext([
    'let _restInterval = null; let _restEndMs = 0; const REST_DURATION = 90;',
    fn('restSecondsLeft'),
    grab(/const REST_LATE_MS = \d+;/, 'REST_LATE_MS'),
    fn('startRestTimer'), fn('tickRestTimer'), fn('stopRestTimer'),
    grab(/document\.addEventListener\('visibilitychange', \(\) => \{ if \(!document\.hidden\) tickRestTimer\(\); \}\);/, 'visibilitychange'),
    'this.api = { restSecondsLeft, startRestTimer, tickRestTimer, running: () => !!_restInterval };',
  ].join('\n'), ctx);
  const { api } = ctx;

  assert.equal(api.restSecondsLeft(90_000, 0), 90);
  assert.equal(api.restSecondsLeft(90_000, 1), 90);          // 89.999 s → 90 (rounded up)
  assert.equal(api.restSecondsLeft(90_000, 1_000), 89);
  assert.equal(api.restSecondsLeft(90_000, 89_001), 1);
  assert.equal(api.restSecondsLeft(90_000, 90_000), 0);
  assert.equal(api.restSecondsLeft(90_000, 500_000), 0);     // never negative

  // Normal run: shows 90, counts by the clock, beeps at the end
  api.startRestTimer();
  assert.equal(els['rest-timer-count'].textContent, 90);
  assert.ok(!els['rest-timer'].classList.has('hidden'));
  now += 30_000; intervalFn();
  assert.equal(els['rest-timer-count'].textContent, 60);
  now += 60_000; intervalFn();
  assert.equal(els['rest-timer-count'].textContent, '✓');
  assert.equal(els['rest-timer-label'].textContent, 'Valmis!');
  assert.equal(beeps, 1);
  assert.equal(api.running(), false);

  // Phone locked: no ticks for 50 s (timers paused) → the first tick after unlock shows 40, not 89
  api.startRestTimer();
  now += 50_000; intervalFn();
  assert.equal(els['rest-timer-count'].textContent, 40);

  // Locked past the end: returning 2 minutes later → done, no late beep; the
  // visibilitychange handler updates it right away without waiting for a tick
  now += 120_000; listeners.visibilitychange();
  assert.equal(els['rest-timer-count'].textContent, '✓');
  assert.equal(beeps, 1);
  assert.equal(api.running(), false);

  // A tick after the timer has stopped does nothing
  els['rest-timer-count'].textContent = 'x'; api.tickRestTimer();
  assert.equal(els['rest-timer-count'].textContent, 'x');

  // Back just after the end (within 3 s) → still beeps
  api.startRestTimer();
  now += 92_000; intervalFn();
  assert.equal(beeps, 2);

  // Restarting mid-rest (next set logged) starts again from the full duration
  api.startRestTimer();
  now += 70_000; intervalFn();
  api.startRestTimer();
  assert.equal(els['rest-timer-count'].textContent, 90);
  now += 1_000; intervalFn();
  assert.equal(els['rest-timer-count'].textContent, 89);
}

console.log('sali fixes (set delete, rest timer): all cases pass');
