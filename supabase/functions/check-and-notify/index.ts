import { createClient } from 'npm:@supabase/supabase-js@2';
import webpush from 'npm:web-push@3';

const SB_URL = Deno.env.get('SUPABASE_URL')!;
const SB_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const CRON_SECRET = Deno.env.get('CRON_SECRET')!;
// This cron job has no caller JWT to derive a user from, and notifications are still a
// single-owner feature (not fanned out per invited account) — scope every query to the
// owner's auth.users id instead.
const OWNER_USER_ID = Deno.env.get('OWNER_USER_ID')!;

webpush.setVapidDetails(
  Deno.env.get('VAPID_SUBJECT')!,
  Deno.env.get('VAPID_PUBLIC_KEY')!,
  Deno.env.get('VAPID_PRIVATE_KEY')!,
);

function todayHelsinkiIso(): string {
  return new Date().toLocaleDateString('sv-SE', { timeZone: 'Europe/Helsinki' });
}
function yesterdayHelsinkiIso(): string {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toLocaleDateString('sv-SE', { timeZone: 'Europe/Helsinki' });
}

// Returns null (instead of coercing to false) when the underlying query fails, so callers can
// skip sending a notification instead of treating "we couldn't tell" as "definitely didn't happen".
async function hasActivityOn(sb: ReturnType<typeof createClient>, dateIso: string): Promise<boolean | null> {
  const [{ count: c1, error: e1 }, { count: c2, error: e2 }] = await Promise.all([
    sb.from('activity_data').select('id', { count: 'exact', head: true }).eq('user_id', OWNER_USER_ID).eq('activity_date', dateIso),
    sb.from('workout_sets').select('id', { count: 'exact', head: true }).eq('user_id', OWNER_USER_ID).eq('workout_date', dateIso),
  ]);
  if (e1) console.error('activity_data count query failed:', e1.message);
  if (e2) console.error('workout_sets count query failed:', e2.message);
  if (e1 || e2) return null;
  return (c1 || 0) > 0 || (c2 || 0) > 0;
}

async function hasSleepScoreOn(sb: ReturnType<typeof createClient>, dateIso: string): Promise<boolean | null> {
  const { count, error } = await sb
    .from('sleep_data')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', OWNER_USER_ID)
    .eq('sleep_date', dateIso)
    .not('sleep_score', 'is', null);
  if (error) { console.error('sleep_data count query failed:', error.message); return null; }
  return (count || 0) > 0;
}

function mondayOfThisWeekHelsinkiIso(): string {
  const todayIso = todayHelsinkiIso();
  const today = new Date(`${todayIso}T00:00:00Z`);
  const dow = today.getUTCDay();
  const diff = dow === 0 ? -6 : 1 - dow;
  today.setUTCDate(today.getUTCDate() + diff);
  return today.toISOString().slice(0, 10);
}

async function weeklyRecapStats(
  sb: ReturnType<typeof createClient>,
): Promise<{ activeDays: number; tonnage: number; avgSteps: number | null }> {
  const from = mondayOfThisWeekHelsinkiIso();
  const to = todayHelsinkiIso();

  const [
    { data: activityRows, error: actErr },
    { data: setsRows, error: setsErr },
    { data: stepsRows, error: stepsErr },
  ] = await Promise.all([
    sb.from('activity_data').select('activity_date').eq('user_id', OWNER_USER_ID).gte('activity_date', from).lte('activity_date', to),
    sb.from('workout_sets').select('workout_date,weight_kg,reps').eq('user_id', OWNER_USER_ID).gte('workout_date', from).lte('workout_date', to),
    sb.from('step_data').select('steps').eq('user_id', OWNER_USER_ID).gte('step_date', from).lte('step_date', to),
  ]);
  if (actErr) console.error('activity_data query failed:', actErr.message);
  if (setsErr) console.error('workout_sets query failed:', setsErr.message);
  if (stepsErr) console.error('step_data query failed:', stepsErr.message);

  const activeDaySet = new Set<string>();
  (activityRows || []).forEach((r: any) => activeDaySet.add(r.activity_date));
  (setsRows || []).forEach((r: any) => activeDaySet.add(r.workout_date));

  const tonnage = (setsRows || [])
    .filter((r: any) => r.weight_kg != null && r.reps != null)
    .reduce((s: number, r: any) => s + r.weight_kg * r.reps, 0);

  const stepsVals = (stepsRows || []).map((r: any) => r.steps).filter((v: any) => v != null) as number[];
  const avgSteps = stepsVals.length
    ? Math.round(stepsVals.reduce((s: number, v: number) => s + v, 0) / stepsVals.length)
    : null;

  return { activeDays: activeDaySet.size, tonnage, avgSteps };
}

Deno.serve(async (req) => {
  try {
    if (req.headers.get('x-cron-secret') !== CRON_SECRET) {
      return new Response('Unauthorized', { status: 401 });
    }
    const type = new URL(req.url).searchParams.get('type');
    if (type !== 'streak' && type !== 'activity' && type !== 'weekly-recap' && type !== 'sleep-reminder') {
      return new Response('Bad Request', { status: 400 });
    }

    const sb = createClient(SB_URL, SB_SERVICE_KEY);

    const { data: settings, error: settingsError } = await sb.from('app_settings').select('push_enabled').eq('user_id', OWNER_USER_ID).maybeSingle();
    if (settingsError) console.error('app_settings query failed:', settingsError.message);
    if (!settings || !settings.push_enabled) return new Response('push disabled', { status: 200 });

    let title: string, body: string;
    if (type === 'weekly-recap') {
      const stats = await weeklyRecapStats(sb);
      if (stats.activeDays === 0) return new Response('no activity this week', { status: 200 });
      title = 'Valkku';
      const tonnageText = `${Math.round(stats.tonnage)} kg nostettu`;
      const stepsText = stats.avgSteps != null ? `, ka ${stats.avgSteps} askelta/pv` : '';
      body = `Viikko takana: ${stats.activeDays} treeniä, ${tonnageText}${stepsText} 💪`;
    } else if (type === 'sleep-reminder') {
      const todayLogged = await hasSleepScoreOn(sb, todayHelsinkiIso());
      if (todayLogged !== false) {
        return new Response(todayLogged === null ? 'sleep check failed, skipping' : 'sleep already logged today', { status: 200 });
      }
      title = 'Valkku';
      body = '😴 Muista kirjata unipisteet tältä yöltä';
    } else {
      const today = todayHelsinkiIso();
      const todayActive = await hasActivityOn(sb, today);
      if (todayActive !== false) {
        return new Response(todayActive === null ? 'activity check failed, skipping' : 'already active today', { status: 200 });
      }

      if (type === 'streak') {
        const yesterdayActive = await hasActivityOn(sb, yesterdayHelsinkiIso());
        if (yesterdayActive !== true) {
          return new Response(yesterdayActive === null ? 'activity check failed, skipping' : 'no streak to protect', { status: 200 });
        }
        title = 'Valkku';
        body = '🔥 Streakisi katkeamassa tänään — ehdit vielä!';
      } else {
        title = 'Valkku';
        body = 'Et ole vielä liikkunut tänään 💪';
      }
    }

    const { data: subs, error: subsError } = await sb.from('push_subscriptions').select('*').eq('user_id', OWNER_USER_ID);
    if (subsError) console.error('push_subscriptions query failed:', subsError.message);
    for (const sub of subs || []) {
      try {
        await webpush.sendNotification(
          { endpoint: sub.endpoint, keys: { p256dh: sub.p256dh, auth: sub.auth } },
          JSON.stringify({ title, body, type }),
        );
      } catch (err: any) {
        if (err.statusCode === 404 || err.statusCode === 410) {
          await sb.from('push_subscriptions').delete().eq('id', sub.id);
        } else {
          console.error('push send failed:', err.message);
        }
      }
    }
    return new Response('sent', { status: 200 });
  } catch (err) {
    console.error('check-and-notify unhandled error:', err instanceof Error ? err.message : String(err));
    return new Response('Internal Server Error', { status: 500 });
  }
});
