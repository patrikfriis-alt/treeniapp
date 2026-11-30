// Unit test for the exercise guides ("ohjepankki"), extracted from index.html (no build step).
// Run: node scripts/test-exercise-guides.mjs
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import vm from 'node:vm';

const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const grab = (re, name) => { const m = html.match(re); assert.ok(m, `${name} not found in index.html`); return m[0]; };
const fn = n => grab(new RegExp(`\\r?\\n(?:async )?function ${n}\\([\\s\\S]*?\\r?\\n\\}\\r?\\n`), n);
const src = [
  grab(/const EXERCISE_GUIDES_KEY = '[^']+';/, 'EXERCISE_GUIDES_KEY'),
  grab(/const GUIDE_SECTIONS = \[[\s\S]*?\];/, 'GUIDE_SECTIONS'),
  'let exerciseGuides = new Map(); let exerciseGuidesSignature = "";',
  ...['escapeHtml', 'guidesSignature', 'guideHasContent', 'guideTextHtml', 'guideSheetHtml', 'setExerciseGuides',
      'loadCachedExerciseGuides', 'refreshExerciseGuides', 'guideButtonHtml', 'guideSlotHtml', 'updateGuideSlots'].map(fn),
].join('\n');

function makeCtx({ stored = {}, response } = {}) {
  const store = { ...stored };
  const slots = [];
  const ctx = {
    console: { warn: () => {}, error: () => {}, log: console.log },
    localStorage: {
      getItem: k => (k in store ? store[k] : null),
      setItem: (k, v) => { store[k] = String(v); },
    },
    document: { querySelectorAll: () => slots },
    sb: { from: t => { assert.equal(t, 'exercise_guides'); return { select: async () => response }; } },
  };
  vm.createContext(ctx);
  vm.runInContext(src + `
    this.api = { guidesSignature, guideHasContent, guideTextHtml, guideSheetHtml, setExerciseGuides,
      loadCachedExerciseGuides, refreshExerciseGuides, guideButtonHtml, guideSlotHtml,
      guides: () => exerciseGuides, sig: () => exerciseGuidesSignature };`, ctx);
  return { api: ctx.api, store, slots };
}

const pec = {
  exercise_name: 'Pec Deck (rintalaite)',
  setup: '- Istuin niin, että kahvat ovat rinnan korkeudella\n- Selkä tukea vasten',
  execution: 'Tuo kahvat yhteen hallitusti.\n- Pidä tauko\n- Laske hitaasti',
  mistakes: '- Liian iso paino <script>alert(1)</script>',
  elbow_note: null,
  updated_at: '2026-12-01T10:00:00+00:00',
};
const alatalja = { exercise_name: 'Alatalja vivullinen', setup: '- Rinta tukea vasten', execution: null, mistakes: '',
  elbow_note: '- Kyynärpäät lähellä kylkiä', updated_at: '2026-12-01T11:00:00+00:00' };
const empty = { exercise_name: 'Tyhjä', setup: '  ', execution: null, mistakes: '', elbow_note: null, updated_at: '2026-12-01T09:00:00+00:00' };

// ── Text → HTML: bullets, paragraphs, escaping, blank lines ──
let { api } = makeCtx();
assert.equal(api.guideTextHtml('- a\n- b'), '<ul><li>a</li><li>b</li></ul>');
assert.equal(api.guideTextHtml('Kappale\n\n- a\nToinen'), '<p>Kappale</p><ul><li>a</li></ul><p>Toinen</p>');
assert.equal(api.guideTextHtml('-ei luettelo'), '<p>-ei luettelo</p>');           // "- " needs the space
assert.equal(api.guideTextHtml(null), '');
assert.equal(api.guideTextHtml('   \n  '), '');
assert.ok(!api.guideTextHtml(pec.mistakes).includes('<script>'));
assert.ok(api.guideTextHtml(pec.mistakes).includes('&lt;script&gt;'));
assert.equal(api.guideTextHtml('a\r\n- b'), '<p>a</p><ul><li>b</li></ul>');       // CRLF from the editor

// ── Sheet: only non-empty sections, Kyynärpäävinkki heading, no links ──
let sheet = api.guideSheetHtml(pec.exercise_name, pec);
assert.ok(sheet.includes('Asento ja säädöt') && sheet.includes('Suoritus') && sheet.includes('Yleiset virheet'));
assert.ok(!sheet.includes('Kyynärpäävinkki'));                                       // elbow_note null → hidden
assert.ok(!sheet.includes('<a ') && !/youtube|video/i.test(sheet));                   // no video link
// A stray video_search value in old data is ignored
assert.equal(api.guideSheetHtml(pec.exercise_name, { ...pec, video_search: 'x' }), sheet);
sheet = api.guideSheetHtml(alatalja.exercise_name, alatalja);
assert.ok(sheet.includes('Kyynärpäävinkki') && sheet.includes('Asento ja säädöt'));
assert.ok(!sheet.includes('Suoritus') && !sheet.includes('Yleiset virheet'));
// Only a video phrase, no text sections → no guide, no button
assert.equal(api.guideHasContent({ exercise_name: 'X', video_search: 'x' }), false);

// ── Which exercises get a button: exact name only, empty guides ignored ──
api.setExerciseGuides([pec, alatalja, empty]);
assert.ok(api.guideButtonHtml('Pec Deck (rintalaite)').includes('ex-guide-btn'));
assert.equal(api.guideButtonHtml('pec deck (rintalaite)'), '');                       // exact name, case matters
assert.equal(api.guideButtonHtml('Takakyykky'), '');                                  // no guide → no button
assert.equal(api.guideButtonHtml('Tyhjä'), '');                                       // only blank fields → no button
assert.ok(api.guideButtonHtml('Pec Deck (rintalaite)').includes('event.stopPropagation()'));
// Shared name (t1 and t3): the slot depends only on the name, so both sessions get the same guide
assert.equal(api.guideSlotHtml('Pec Deck (rintalaite)'), api.guideSlotHtml('Pec Deck (rintalaite)'));
assert.ok(api.guideSlotHtml('Hack-kyykky (hack squat -laite)').includes('data-ex="Hack-kyykky (hack squat -laite)"'));
assert.ok(api.guideSlotHtml('A "quoted" <name>').includes('data-ex="A &quot;quoted&quot; &lt;name&gt;"'));

// ── Signature: add, edit, delete are all detected ──
const s0 = api.guidesSignature([pec, alatalja]);
assert.notEqual(api.guidesSignature([pec, alatalja, { ...empty, updated_at: '2026-12-01T09:00:00+00:00' }]), s0); // add
assert.notEqual(api.guidesSignature([{ ...pec, updated_at: '2026-12-02T08:00:00+00:00' }, alatalja]), s0);        // edit
assert.notEqual(api.guidesSignature([alatalja]), s0);                                                              // delete
assert.equal(api.guidesSignature([]), '0|');

// ── Cache: valid cache loads; a broken cache is ignored without throwing ──
({ api } = makeCtx({ stored: { exerciseGuides_v1: JSON.stringify({ signature: 'x', rows: [pec] }) } }));
api.loadCachedExerciseGuides();
assert.ok(api.guides().has('Pec Deck (rintalaite)'));
({ api } = makeCtx({ stored: { exerciseGuides_v1: '{broken' } }));
api.loadCachedExerciseGuides();
assert.equal(api.guides().size, 0);

// ── Refresh: success saves to the cache; error (table missing / offline) keeps the cache ──
let ctx = makeCtx({ response: { data: [pec, alatalja], error: null } });
await ctx.api.refreshExerciseGuides();
assert.equal(ctx.api.guides().size, 2);
assert.equal(JSON.parse(ctx.store.exerciseGuides_v1).rows.length, 2);

ctx = makeCtx({ stored: { exerciseGuides_v1: JSON.stringify({ rows: [pec] }) },
  response: { data: null, error: { message: "Could not find the table 'public.exercise_guides'" } } });
ctx.api.loadCachedExerciseGuides();
await ctx.api.refreshExerciseGuides();
assert.ok(ctx.api.guides().has('Pec Deck (rintalaite)'));                             // cache kept
ctx = makeCtx({ response: { data: null, error: { message: 'Failed to fetch' } } });
await ctx.api.refreshExerciseGuides();
assert.equal(ctx.api.guides().size, 0);                                                // no cache, no table → no buttons

// Unchanged data → no rewrite of the cache (marker field survives)
const cachedJson = JSON.stringify({ signature: 'old', rows: [pec], marker: true });
ctx = makeCtx({ stored: { exerciseGuides_v1: cachedJson }, response: { data: [pec], error: null } });
ctx.api.loadCachedExerciseGuides();
await ctx.api.refreshExerciseGuides();
assert.equal(ctx.store.exerciseGuides_v1, cachedJson);
// Edited on the server → cache replaced
ctx = makeCtx({ stored: { exerciseGuides_v1: cachedJson }, response: { data: [{ ...pec, updated_at: '2026-12-03T00:00:00+00:00' }], error: null } });
ctx.api.loadCachedExerciseGuides();
await ctx.api.refreshExerciseGuides();
assert.notEqual(ctx.store.exerciseGuides_v1, cachedJson);

console.log('exercise guides: all cases pass');
