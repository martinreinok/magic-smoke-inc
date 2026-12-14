// EpochPro leaderboard API (Cloudflare Worker + D1).
// Stores only what a player who shares stats sends: a random save id, company name, net worth, game day and version.
// No accounts, no cookies, no IP addresses (only a salted daily hash to stop one network from flooding new entries).
//
// Bindings (Worker > Settings): D1 database as DB, and a secret SALT (any long random text).
//
//   GET  /top?id=<save id>   -> { top:[{name,nw,day,me}], me:{name,nw,day,rank}|null, total }
//   POST /submit  {id,key,name,nw,day,ver}  -> { ok:true } or { error:"..." }
//   POST /delete  {id,key}                  -> removes that save's entry (sent when the player turns stats off)

const TOP_N = 500;               // entries shown in the game
const MIN_GAP_MS = 60_000;        // one update per save per minute
const MAX_DAYS_PER_SEC = 0.67;    // 16x speed = 16 game hours per real second
const NEW_PER_NET_PER_DAY = 20;   // new leaderboard entries one network may create per day
const BLOCK = ['fuck', 'shit', 'cunt', 'nigg', 'fagg', 'hitler', 'nazi', 'whore', 'slut', 'porn', 'http', 'www.', '.com'];

const cap = day => 250_000 + 2_000 * day * day; // most net worth that is plausible on a given day (very generous)

const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
  'access-control-allow-headers': 'content-type',
  'access-control-max-age': '86400',
};
const json = (o, status = 200) => new Response(JSON.stringify(o), {
  status, headers: { ...CORS, 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' },
});

const sha = async t => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(t)))]
  .map(b => b.toString(16).padStart(2, '0')).join('');
const cleanName = t => String(t || '').normalize('NFC').replace(/\s+/g, ' ').trim();
const nameOk = t => /^[\p{L}\p{N}][\p{L}\p{N} &'.\-]{1,23}$/u.test(t) &&
  !BLOCK.some(w => t.toLowerCase().replace(/[^\p{L}\p{N}.]/gu, '').includes(w));

let topCache = null, topAt = 0; // per-isolate cache of the top list (60 s), keeps database reads low

async function getTop(env) {
  if (topCache && Date.now() - topAt < 60_000) return topCache;
  const rows = (await env.DB.prepare('SELECT id, name, nw, day FROM scores WHERE hidden = 0 ORDER BY nw DESC LIMIT ?').bind(TOP_N).all()).results || [];
  const total = (await env.DB.prepare("SELECT v AS n FROM meta WHERE k = 'count'").first())?.n || rows.length;
  topCache = { rows, total }; topAt = Date.now();
  return topCache;
}

async function top(url, env) {
  const id = url.searchParams.get('id') || '';
  const { rows, total } = await getTop(env);
  const out = rows.map(r => ({ name: r.name, nw: r.nw, day: r.day, me: r.id === id }));
  let me = null;
  const i = rows.findIndex(r => r.id === id);
  if (i >= 0) me = { name: rows[i].name, nw: rows[i].nw, day: rows[i].day, rank: i + 1 };
  else if (/^[0-9a-f]{16}$/.test(id)) {
    const r = await env.DB.prepare('SELECT name, nw, day, hidden FROM scores WHERE id = ?').bind(id).first();
    if (r && !r.hidden) {
      const above = (await env.DB.prepare('SELECT COUNT(*) AS n FROM scores WHERE hidden = 0 AND nw > ?').bind(r.nw).first())?.n || 0;
      me = { name: r.name, nw: r.nw, day: r.day, rank: above + 1 };
    }
  }
  return json({ top: out, me, total });
}

async function submit(req, env) {
  if ((req.headers.get('content-length') || 0) > 2000) return json({ error: 'size' }, 413);
  let b; try { b = JSON.parse(await req.text()); } catch { return json({ error: 'json' }, 400); }
  const id = String(b.id || ''), key = String(b.key || ''), name = cleanName(b.name);
  const nw = Math.round(Number(b.nw)), day = Math.floor(Number(b.day)), ver = String(b.ver || '').slice(0, 12);
  if (!/^[0-9a-f]{16}$/.test(id) || !/^[0-9a-f]{32}$/.test(key)) return json({ error: 'id' }, 400);
  if (!nameOk(name)) return json({ error: 'name' }, 400);
  if (!Number.isFinite(nw) || !Number.isFinite(day) || day < 1 || day > 100_000 || nw < -10_000_000) return json({ error: 'values' }, 400);
  if (nw > cap(day)) return json({ error: 'implausible' }, 422);

  const now = Date.now(), khash = await sha(key);
  const old = await env.DB.prepare('SELECT khash, day, updated, hidden FROM scores WHERE id = ?').bind(id).first();
  if (old) {
    if (old.khash !== khash) return json({ error: 'key' }, 403);
    if (now - old.updated < MIN_GAP_MS) return json({ error: 'slow' }, 429);
    const maxDays = (now - old.updated) / 1000 * MAX_DAYS_PER_SEC * 1.5 + 2;
    if (day - old.day > maxDays) return json({ error: 'implausible' }, 422);
    await env.DB.prepare('UPDATE scores SET name = ?, nw = ?, day = ?, ver = ?, updated = ? WHERE id = ?').bind(name, nw, day, ver, now, id).run();
  } else {
    const ip = req.headers.get('cf-connecting-ip') || 'none', dy = Math.floor(now / 86_400_000);
    const ih = (await sha((env.SALT || 'epochpro') + '|' + dy + '|' + ip)).slice(0, 24);
    const c = (await env.DB.prepare('SELECT c FROM newids WHERE ip = ? AND dy = ?').bind(ih, dy).first())?.c || 0;
    if (c >= NEW_PER_NET_PER_DAY) return json({ error: 'slow' }, 429);
    await env.DB.batch([
      env.DB.prepare('INSERT INTO newids (ip, dy, c) VALUES (?, ?, 1) ON CONFLICT (ip, dy) DO UPDATE SET c = c + 1').bind(ih, dy),
      env.DB.prepare('DELETE FROM newids WHERE dy < ?').bind(dy - 1),
      env.DB.prepare('INSERT INTO scores (id, khash, name, nw, day, ver, created, updated) VALUES (?, ?, ?, ?, ?, ?, ?, ?)').bind(id, khash, name, nw, day, ver, now, now),
      env.DB.prepare("UPDATE meta SET v = v + 1 WHERE k = 'count'"),
    ]);
  }
  topAt = 0; // this isolate shows the new value right away; others refresh within a minute
  return json({ ok: true });
}

async function remove(req, env) {
  let b; try { b = JSON.parse(await req.text()); } catch { return json({ error: 'json' }, 400); }
  const id = String(b.id || ''), key = String(b.key || '');
  if (!/^[0-9a-f]{16}$/.test(id) || !/^[0-9a-f]{32}$/.test(key)) return json({ error: 'id' }, 400);
  const r = await env.DB.prepare('DELETE FROM scores WHERE id = ? AND khash = ?').bind(id, await sha(key)).run();
  const n = r.meta?.changes || 0;
  if (n) await env.DB.prepare("UPDATE meta SET v = MAX(0, v - ?) WHERE k = 'count'").bind(n).run();
  topAt = 0;
  return json({ ok: true, deleted: n });
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
    try {
      if (url.pathname === '/top' && req.method === 'GET') return await top(url, env);
      if (url.pathname === '/submit' && req.method === 'POST') return await submit(req, env);
      if (url.pathname === '/delete' && req.method === 'POST') return await remove(req, env);
      if (url.pathname === '/') return json({ ok: true, service: 'EpochPro leaderboard' });
      return json({ error: 'not found' }, 404);
    } catch (e) {
      return json({ error: 'server' }, 500);
    }
  },
};
