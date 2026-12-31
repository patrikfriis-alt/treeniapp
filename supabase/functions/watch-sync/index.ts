import { createClient } from 'npm:@supabase/supabase-js@2';

const SB_URL = Deno.env.get('SUPABASE_URL')!;
const SB_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const WATCH_SYNC_SECRET = Deno.env.get('WATCH_SYNC_SECRET')!;
// The Apple Watch Shortcuts automations have no session to derive a caller from and only
// ever sync one, pre-known account — same reasoning as check-and-notify's OWNER_USER_ID.
const WATCH_SYNC_USER_ID = Deno.env.get('WATCH_SYNC_USER_ID')!;

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-watch-sync-secret',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return new Response('Method Not Allowed', { status: 405, headers: CORS_HEADERS });
  }
  if (req.headers.get('x-watch-sync-secret') !== WATCH_SYNC_SECRET) {
    return new Response('Unauthorized', { status: 401, headers: CORS_HEADERS });
  }

  const type = new URL(req.url).searchParams.get('type');
  if (type !== 'workout' && type !== 'activity' && type !== 'steps') {
    return new Response('Bad Request: type must be workout, activity or steps', { status: 400, headers: CORS_HEADERS });
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return new Response('Bad Request', { status: 400, headers: CORS_HEADERS });
  }

  const sb = createClient(SB_URL, SB_SERVICE_KEY);

  if (type === 'workout') {
    const { workout_date, user_id: _ignoredUserId, id: _ignoredId, ...patch } = body as { workout_date?: string };
    if (!workout_date) {
      return new Response('Bad Request: workout_date required', { status: 400, headers: CORS_HEADERS });
    }
    if (Object.keys(patch).length === 0) {
      return new Response('Bad Request: empty patch', { status: 400, headers: CORS_HEADERS });
    }
    const { error } = await sb
      .from('workout_sessions')
      .update(patch)
      .eq('workout_date', workout_date)
      .eq('user_id', WATCH_SYNC_USER_ID);
    if (error) {
      console.error('workout_sessions update failed:', error.message);
      return new Response('Update failed', { status: 500, headers: CORS_HEADERS });
    }
    return new Response('ok', { headers: CORS_HEADERS });
  }

  if (type === 'activity') {
    const { user_id: _ignoredUserId, id: _ignoredId, ...rest } = body;
    const { error } = await sb
      .from('activity_data')
      .upsert({ ...rest, user_id: WATCH_SYNC_USER_ID }, { onConflict: 'healthkit_uuid' });
    if (error) {
      console.error('activity_data upsert failed:', error.message);
      return new Response('Insert failed', { status: 500, headers: CORS_HEADERS });
    }
    return new Response('ok', { headers: CORS_HEADERS });
  }

  // type === 'steps'
  const { user_id: _ignoredUserId, id: _ignoredId, ...rest } = body;
  const { error } = await sb
    .from('step_data')
    .upsert({ ...rest, user_id: WATCH_SYNC_USER_ID }, { onConflict: 'user_id,step_date' });
  if (error) {
    console.error('step_data upsert failed:', error.message);
    return new Response('Insert failed', { status: 500, headers: CORS_HEADERS });
  }
  return new Response('ok', { headers: CORS_HEADERS });
});
