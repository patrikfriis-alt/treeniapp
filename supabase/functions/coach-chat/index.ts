import { createClient } from 'npm:@supabase/supabase-js@2';
import { buildDataContext } from './context.ts';

const SB_URL = Deno.env.get('SUPABASE_URL')!;
const SB_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const COACH_SECRET = Deno.env.get('COACH_SECRET')!;
const CRON_SECRET = Deno.env.get('CRON_SECRET')!;
// Owner's auth.users id — used for the cron-triggered weekly summary, which has no caller
// JWT to derive a user from (same reasoning as check-and-notify's OWNER_USER_ID).
const OWNER_USER_ID = Deno.env.get('OWNER_USER_ID')!;
const ANTHROPIC_API_KEY = Deno.env.get('ANTHROPIC_API_KEY')!;
const DAILY_MESSAGE_LIMIT = 100;

// Falls back to OWNER_USER_ID when there's no valid session JWT — sub-project 4 (401
// rejection) isn't part of this gate yet, so an unauthenticated caller is treated as the
// owner instead of refused.
async function callerUserIdFromRequest(
  sb: ReturnType<typeof createClient>,
  req: Request,
): Promise<string> {
  const authHeader = req.headers.get('authorization') || '';
  const jwt = authHeader.replace(/^Bearer\s+/i, '');
  if (jwt) {
    const { data, error } = await sb.auth.getUser(jwt);
    if (!error && data.user) return data.user.id;
  }
  console.warn('no valid session JWT, falling back to OWNER_USER_ID');
  return OWNER_USER_ID;
}

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-coach-secret',
};

const COACH_SYSTEM_PROMPT = `Olet Valkku-sovelluksen henkilökohtainen valmentaja. Käyttäjä harjoittelee salilla ja kestävyysurheilua, seuraa unta, painoa ja ruokailua.

Säännöt:
- Anna ehdotuksia ja havaintoja, älä koskaan väitä tehneesi muutoksia dataan tai sovellukseen — et voi kirjoittaa mitään, vain lukea ja keskustella.
- Perusta vastauksesi annettuun dataan. Jos dataa ei ole tarpeeksi jonkin kysymyksen vastaamiseen, sano niin suoraan äläkä arvaa.
- Viittaa konkreettisiin lukuihin kun mahdollista.
- Ole ytimekäs — muutama virke riittää useimpiin vastauksiin, ellei käyttäjä pyydä pidempää analyysiä.
- Vastaa suomeksi.`;

const NOTES_SYSTEM_PROMPT = `Sinun tehtäväsi on ylläpitää lyhyttä muistiinpanoa käyttäjästä havaintojen perusteella. Tässä ovat nykyiset muistiinpanot ja äskeinen keskusteluvaihto. Päivitä muistiinpanot jos jotain uutta ja pysyvästi hyödyllistä ilmeni (esim. toistuvia tapoja, mieltymyksiä, poikkeamia) — älä toista dataa jonka valmentaja jo näkee joka viestillä (esim. tarkkoja lukuja), keskity havaintoihin jotka eivät muuten näkyisi. Jos mikään ei ole muuttunut, palauta muistiinpanot muuttumattomina. Pidä muistiinpanot lyhyinä (muutama virke). Vastaa PELKÄSTÄÄN päivitetyillä muistiinpanoilla, ei muuta tekstiä.`;

const WEEKLY_SUMMARY_SYSTEM_PROMPT = `Olet Valkku-sovelluksen henkilökohtainen valmentaja. Kirjoita lyhyt, ystävällinen viikkokooste käyttäjälle annetun datan perusteella — kuin lähettäisit viestin asiakkaallesi viikon päätteeksi.

Säännöt:
- Nosta esiin 2-4 huomionarvoisinta asiaa viikolta (edistyminen, huolestuttavat trendit, saavutukset) — älä listaa kaikkea dataa mekaanisesti.
- Ole kannustava mutta rehellinen; jos jokin trendi on huolestuttava (esim. unen puute, ylikuormitus), mainitse se suoraan.
- Pituus: 3-6 virkettä.
- Älä käytä otsikoita tai luettelomerkkejä, kirjoita juoksevaa tekstiä kuin viesti.
- Vastaa suomeksi.`;

// A failed send can leave two consecutive same-role rows in coach_messages (e.g. the user's
// message is inserted before the API call, which then fails and is retried). The Anthropic API
// rejects non-alternating roles, so merge adjacent same-role turns before sending — this also
// heals any conversation that was already left in that state by a past failure.
function collapseConsecutiveRoles(
  history: { role: string; content: string }[],
): { role: string; content: string }[] {
  const merged: { role: string; content: string }[] = [];
  for (const m of history) {
    const last = merged[merged.length - 1];
    if (last && last.role === m.role) {
      last.content += '\n\n' + m.content;
    } else {
      merged.push({ role: m.role, content: m.content });
    }
  }
  return merged;
}

async function callClaude(
  systemPrompt: string,
  messages: { role: string; content: string }[],
): Promise<string> {
  const res = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'x-api-key': ANTHROPIC_API_KEY,
      'anthropic-version': '2023-06-01',
      'content-type': 'application/json',
    },
    body: JSON.stringify({
      model: 'claude-sonnet-5',
      max_tokens: 1024,
      system: systemPrompt,
      messages,
    }),
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Claude API error ${res.status}: ${errText}`);
  }
  const data = await res.json();
  const textBlock = (data.content || []).find((b: any) => b.type === 'text');
  return textBlock?.text || '(ei vastausta)';
}

async function updateCoachNotes(
  sb: ReturnType<typeof createClient>,
  callerUserId: string,
  userMessage: string,
  assistantReply: string,
): Promise<void> {
  const { data: currentNotesRow, error: fetchErr } = await sb
    .from('coach_notes')
    .select('notes')
    .eq('user_id', callerUserId)
    .maybeSingle();
  if (fetchErr) {
    console.error('coach_notes fetch failed:', fetchErr.message);
    return;
  }
  const currentNotes = (currentNotesRow as any)?.notes || '(ei vielä muistiinpanoja)';

  const notesPrompt = `Nykyiset muistiinpanot:\n${currentNotes}\n\nÄskeinen keskusteluvaihto:\nKäyttäjä: ${userMessage}\nValmentaja: ${assistantReply}`;

  let updatedNotes: string;
  try {
    updatedNotes = await callClaude(NOTES_SYSTEM_PROMPT, [{ role: 'user', content: notesPrompt }]);
  } catch (err) {
    console.error('notes update Claude call failed:', err instanceof Error ? err.message : String(err));
    return;
  }

  // Ei omaa coach_api_calls-merkintää: tämä on osa samaa loogista viestiä kuin
  // pääkeskustelu, ei erillinen käyttäjän lähettämä viesti DAILY_MESSAGE_LIMITia varten.
  //
  // upsert, not update: coach_notes no longer gets a seed row per account (the old
  // single-row migration's `insert into coach_notes (id, notes) values (1, '')` doesn't
  // have a per-user equivalent), so a brand-new user's first notes update must create
  // the row rather than silently match zero rows.
  const { error: upsertErr } = await sb
    .from('coach_notes')
    .upsert(
      { user_id: callerUserId, notes: updatedNotes.trim().slice(0, 2000), updated_at: new Date().toISOString() },
      { onConflict: 'user_id' },
    );
  if (upsertErr) console.error('coach_notes upsert failed:', upsertErr.message);
}

async function handleWeeklySummary(req: Request): Promise<Response> {
  if (req.headers.get('x-cron-secret') !== CRON_SECRET) {
    return new Response('Unauthorized', { status: 401, headers: CORS_HEADERS });
  }

  const sb = createClient(SB_URL, SB_SERVICE_KEY);

  const todayStart = new Date();
  todayStart.setUTCHours(0, 0, 0, 0);
  const { count: todayCount, error: countError } = await sb
    .from('coach_api_calls')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', OWNER_USER_ID)
    .gte('created_at', todayStart.toISOString());
  if (countError) {
    console.error('daily count query failed:', countError.message);
    return new Response('Rate limit check failed', { status: 500, headers: CORS_HEADERS });
  }
  if ((todayCount || 0) >= DAILY_MESSAGE_LIMIT) {
    return new Response('Daily message limit reached', { status: 429, headers: CORS_HEADERS });
  }

  const { error: trackError } = await sb.from('coach_api_calls').insert({ user_id: OWNER_USER_ID });
  if (trackError) {
    console.error('failed to record api call:', trackError.message);
    return new Response('Rate limit check failed', { status: 500, headers: CORS_HEADERS });
  }

  let dataContext: string;
  try {
    dataContext = await buildDataContext(sb, OWNER_USER_ID);
  } catch (err) {
    console.error('buildDataContext failed:', err instanceof Error ? err.message : String(err));
    return new Response('Data fetch failed', { status: 502, headers: CORS_HEADERS });
  }
  const summaryPrompt = `${WEEKLY_SUMMARY_SYSTEM_PROMPT}\n\n---\n\nKäyttäjän data:\n${dataContext}`;

  let summary: string;
  try {
    summary = await callClaude(summaryPrompt, [{ role: 'user', content: 'Kirjoita tämän viikon kooste.' }]);
  } catch (err) {
    console.error('weekly summary Claude call failed:', err instanceof Error ? err.message : String(err));
    return new Response('AI request failed', { status: 502, headers: CORS_HEADERS });
  }

  const conversationId = crypto.randomUUID();
  const { error: insertError } = await sb.from('coach_messages').insert([
    { conversation_id: conversationId, role: 'user', content: 'Viikkokooste', user_id: OWNER_USER_ID },
    { conversation_id: conversationId, role: 'assistant', content: summary, user_id: OWNER_USER_ID },
  ]);
  if (insertError) {
    console.error('weekly summary insert failed:', insertError.message);
    return new Response('Failed to save summary', { status: 500, headers: CORS_HEADERS });
  }

  return new Response(JSON.stringify({ conversationId }), {
    headers: { ...CORS_HEADERS, 'content-type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }

  const url = new URL(req.url);
  if (url.searchParams.get('type') === 'weekly-summary') {
    return handleWeeklySummary(req);
  }

  if (req.method !== 'POST') {
    return new Response('Method Not Allowed', { status: 405, headers: CORS_HEADERS });
  }
  if (req.headers.get('x-coach-secret') !== COACH_SECRET) {
    return new Response('Unauthorized', { status: 401, headers: CORS_HEADERS });
  }

  let body: { conversation_id?: string };
  try {
    body = await req.json();
  } catch {
    return new Response('Bad Request', { status: 400, headers: CORS_HEADERS });
  }
  if (!body.conversation_id) {
    return new Response('Bad Request: conversation_id required', { status: 400, headers: CORS_HEADERS });
  }

  const sb = createClient(SB_URL, SB_SERVICE_KEY);

  const callerUserId = await callerUserIdFromRequest(sb, req);

  const todayStart = new Date();
  todayStart.setUTCHours(0, 0, 0, 0);
  const { count: todayCount, error: countError } = await sb
    .from('coach_api_calls')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', callerUserId)
    .gte('created_at', todayStart.toISOString());
  if (countError) {
    console.error('daily count query failed:', countError.message);
    return new Response('Rate limit check failed', { status: 500, headers: CORS_HEADERS });
  }
  if ((todayCount || 0) >= DAILY_MESSAGE_LIMIT) {
    return new Response('Daily message limit reached', { status: 429, headers: CORS_HEADERS });
  }

  const { error: trackError } = await sb.from('coach_api_calls').insert({ user_id: callerUserId });
  if (trackError) {
    console.error('failed to record api call:', trackError.message);
    return new Response('Rate limit check failed', { status: 500, headers: CORS_HEADERS });
  }

  const { data: history, error: historyError } = await sb
    .from('coach_messages')
    .select('role,content')
    .eq('conversation_id', body.conversation_id)
    .eq('user_id', callerUserId)
    .order('created_at', { ascending: true });
  if (historyError) console.error('history query failed:', historyError.message);
  if (!history || !history.length) {
    return new Response('Bad Request: no messages found for conversation', { status: 400, headers: CORS_HEADERS });
  }

  const messages = collapseConsecutiveRoles(history.map((m) => ({ role: m.role, content: m.content })));

  let dataContext: string;
  try {
    dataContext = await buildDataContext(sb, callerUserId);
  } catch (err) {
    console.error('buildDataContext failed:', err instanceof Error ? err.message : String(err));
    dataContext = '(datan haku epäonnistui, vastaa ilman sitä ja mainitse tämä käyttäjälle)';
  }
  const fullSystemPrompt = `${COACH_SYSTEM_PROMPT}\n\n---\n\nKäyttäjän data:\n${dataContext}`;

  let reply: string;
  try {
    reply = await callClaude(fullSystemPrompt, messages);
  } catch (err) {
    console.error('Claude call failed:', err instanceof Error ? err.message : String(err));
    return new Response('AI request failed', { status: 502, headers: CORS_HEADERS });
  }

  const lastUserMessage = messages[messages.length - 1]?.content || '';
  // Ei odoteta valmiiksi: muistiinpanojen päivitys ei saa hidastaa vastausta käyttäjälle.
  // @ts-ignore EdgeRuntime on Deno Deploy -globaali, ei osa Deno-tyyppejä.
  EdgeRuntime.waitUntil(updateCoachNotes(sb, callerUserId, lastUserMessage, reply));

  return new Response(JSON.stringify({ reply }), {
    headers: { ...CORS_HEADERS, 'content-type': 'application/json' },
  });
});
