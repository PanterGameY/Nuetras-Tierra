const http = require("http");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");
const os = require("os");
const { execFile } = require("child_process");
const { createDiscordTicketBot, resolveSupportPersona } = require("./discord-tickets-bot");

// --- Web Push (VAPID) para notificaciones reales en segundo plano ---
let webpush = null;
try { webpush = require("web-push"); } catch (_) {}
const VAPID_PATH = path.join(__dirname, "data", "vapid.json");
const PUSH_SUBS_PATH = path.join(__dirname, "data", "push_subs.json");
let vapidKeys = null;
let pushSubs = [];
function initWebPush() {
  if (!webpush) return;
  try {
    fs.mkdirSync(path.dirname(VAPID_PATH), { recursive: true });
    if (fs.existsSync(VAPID_PATH)) {
      vapidKeys = JSON.parse(fs.readFileSync(VAPID_PATH, "utf8"));
    } else {
      vapidKeys = webpush.generateVAPIDKeys();
      fs.writeFileSync(VAPID_PATH, JSON.stringify(vapidKeys, null, 2), "utf8");
    }
    webpush.setVapidDetails("mailto:pantergamey@gmail.com", vapidKeys.publicKey, vapidKeys.privateKey);
    if (fs.existsSync(PUSH_SUBS_PATH)) {
      pushSubs = JSON.parse(fs.readFileSync(PUSH_SUBS_PATH, "utf8"));
      if (!Array.isArray(pushSubs)) pushSubs = [];
    }
    console.log(`[WebPush] VAPID activo (${pushSubs.length} suscripciones).`);
  } catch (e) {
    console.warn("[WebPush] Error inicializando VAPID:", e.message);
  }
}
function savePushSubs() {
  try {
    fs.mkdirSync(path.dirname(PUSH_SUBS_PATH), { recursive: true });
    fs.writeFileSync(PUSH_SUBS_PATH, JSON.stringify(pushSubs, null, 2), "utf8");
  } catch (_) {}
}
async function broadcastWebPush(payload) {
  if (!webpush || !vapidKeys || !pushSubs.length) return { sent: 0, removed: 0 };
  const body = JSON.stringify(payload || {});
  const keep = [];
  let sent = 0;
  let removed = 0;
  for (const sub of pushSubs) {
    try {
      await webpush.sendNotification(sub, body);
      keep.push(sub);
      sent++;
    } catch (err) {
      const code = Number(err?.statusCode || 0);
      if (code === 404 || code === 410) {
        removed++;
      } else {
        keep.push(sub);
      }
    }
  }
  if (removed > 0) {
    pushSubs = keep;
    savePushSubs();
  }
  return { sent, removed };
}
initWebPush();

const PORT = Number(process.env.ADMIN_PORT || 4177);
const HOST = "127.0.0.1";
const PUBLIC_DIR = path.join(__dirname, "public");
const DATA_DIR = path.join(__dirname, "data");
const STORE_PATH = path.join(DATA_DIR, "store.json");
const MODERNIZ_FONT_PATH = path.join(__dirname, "..", "recursos", "fonts", "Moderniz.otf");

const OWNER_EMAIL = "pantergamey@gmail.com";
const SESSION_COOKIE = "nt_admin_session";
const SESSION_TTL_MS = 12 * 60 * 60 * 1000;
const LOGIN_WINDOW_MS = 60 * 1000;
const MAX_LOGIN_FAILS = 5;

const ALL_SECTIONS = [
  "dashboard",
  "anuncios",
  "tickets",
  "tickets_juego",
  "tickets_discord",
  "tickets_web",
  "tickets_reportes",
  "comunidad",
  "jugadores",
  "liveops",
  "infra",
  "webadmin",
  "medios",
  "staff",
  "ajustes",
];

const DISCORD_OAUTH_CLIENT_ID = process.env.DISCORD_OAUTH_CLIENT_ID || "1572694035087364136";
const DISCORD_OAUTH_CLIENT_SECRET = process.env.DISCORD_OAUTH_CLIENT_SECRET || "";
const DISCORD_OAUTH_REDIRECT_URI = process.env.DISCORD_OAUTH_REDIRECT_URI || "https://panterstudio.lat/_nt_ctrl_9f4a8c2e1b7d/api/auth/discord/callback";
const pendingDiscordLogins = new Map();

const DISCORD_BOT_TOKEN = process.env.DISCORD_BOT_TOKEN || "";
const DISCORD_GUILD_ID = process.env.DISCORD_GUILD_ID || "1391998991108935772";
const DISCORD_TICKET_CATEGORIES = new Set(["1480385700216967168", "1487700686819823747"]);
const DISCORD_REPORTS_FORUM_ID = "1574622210516197408";
const DISCORD_BUGS_CHANNEL_ID = "1487649117797879999";

async function discordApi(apiPath, options = {}) {
  if (!DISCORD_BOT_TOKEN) throw new Error("DISCORD_BOT_TOKEN no configurado en el servidor.");
  const res = await fetch(`https://discord.com/api/v10${apiPath}`, {
    method: options.method || "GET",
    headers: {
      Authorization: `Bot ${DISCORD_BOT_TOKEN}`,
      "Content-Type": "application/json",
      "User-Agent": "DiscordBot (https://panterstudio.lat, 1.0)",
      ...(options.headers || {}),
    },
    body: options.body !== undefined ? JSON.stringify(options.body) : undefined,
  });
  const text = await res.text();
  if (!res.ok) throw new Error(text || `Discord HTTP ${res.status}`);
  return text ? JSON.parse(text) : null;
}

async function supabaseReq(pathAndQuery, options = {}) {
  const url = `${SUPABASE_URL}/rest/v1${pathAndQuery}`;
  const headers = {
    apikey: SUPABASE_KEY,
    Authorization: `Bearer ${SUPABASE_KEY}`,
    "Content-Type": "application/json",
    ...(options.headers || {}),
  };
  const res = await fetch(url, {
    method: options.method || "GET",
    headers,
    body: options.body !== undefined ? JSON.stringify(options.body) : undefined,
  });
  const text = await res.text();
  if (!res.ok) throw new Error(text || `Supabase HTTP ${res.status}`);
  return text ? JSON.parse(text) : null;
}

async function getWebCollection(coleccion) {
  const rows = await supabaseReq(`/web_colecciones?coleccion=eq.${encodeURIComponent(coleccion)}&select=id,datos,creado_en,actualizado_en`);
  return Array.isArray(rows) ? rows.map((r) => ({ ...(r.datos || {}), id: r.id, _creado_en: r.creado_en, _actualizado_en: r.actualizado_en })) : [];
}

async function upsertWebDoc(coleccion, id, datos) {
  const now = new Date().toISOString();
  const existing = await supabaseReq(`/web_colecciones?coleccion=eq.${encodeURIComponent(coleccion)}&id=eq.${encodeURIComponent(id)}&select=datos`);
  const merged = { ...(existing?.[0]?.datos || {}), ...datos, id };
  await supabaseReq("/web_colecciones?on_conflict=coleccion,id", {
    method: "POST",
    headers: { Prefer: "resolution=merge-duplicates,return=representation" },
    body: { coleccion, id: String(id), datos: merged, actualizado_en: now },
  });
  return merged;
}

async function deleteWebDoc(coleccion, id) {
  await supabaseReq(`/web_colecciones?coleccion=eq.${encodeURIComponent(coleccion)}&id=eq.${encodeURIComponent(id)}`, {
    method: "DELETE",
  });
}

const DEFAULT_RANKS = [
  {
    id: "fundador",
    name: "Fundador",
    level: 100,
    color: "#e0ad47",
    description: "Control total del panel, seguridad, ajustes y equipo de staff.",
    permissions: ["dashboard", "anuncios", "tickets", "comunidad", "staff", "ajustes"],
  },
  {
    id: "administrador",
    name: "Administrador",
    level: 80,
    color: "#38bdf8",
    description: "Publica anuncios, atiende tickets, modera y gestiona moderadores y ayudantes.",
    permissions: ["dashboard", "anuncios", "tickets", "comunidad", "jugadores", "liveops", "webadmin", "medios", "staff"],
  },
  {
    id: "moderador",
    name: "Moderador",
    level: 50,
    color: "#24e07a",
    description: "Atiende tickets, supervisa el chat global y registra sanciones.",
    permissions: ["dashboard", "tickets", "comunidad"],
  },
  {
    id: "ayudante",
    name: "Ayudante",
    level: 25,
    color: "#a78bfa",
    description: "Atención directa de tickets de soporte para la comunidad.",
    permissions: ["dashboard", "tickets"],
  },
];

// ── Seguridad de contraseñas y sesiones ─────────────────────────────────────
const sessions = new Map(); // token -> { userId, expiresAt }
const loginAttempts = new Map(); // email -> { count, resetAt }
const staffPresence = new Map(); // userId -> { last_seen_at, current_view }
const STAFF_ONLINE_TTL_MS = 45 * 1000;

function touchStaffPresence(userId, view) {
  const prev = staffPresence.get(userId) || {};
  staffPresence.set(userId, {
    last_seen_at: Date.now(),
    current_view: view ? String(view).slice(0, 32) : (prev.current_view || "dashboard"),
  });
}

function getStudioStaffList() {
  const now = Date.now();
  return store.staff.map((u) => {
    const pres = staffPresence.get(u.id);
    const isOnline = Boolean(pres && (now - pres.last_seen_at) <= STAFF_ONLINE_TTL_MS && u.status === "activo");
    const rk = getRank(u.rank_id);
    return {
      id: u.id,
      name: u.name,
      rank_id: u.rank_id,
      rank_name: rk.name,
      rank_color: rk.color,
      status: u.status,
      online: isOnline,
      current_view: isOnline ? pres.current_view : "offline",
      last_seen_at: pres ? pres.last_seen_at : (u.last_login_at || null),
    };
  });
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString("hex");
  const hash = crypto.scryptSync(String(password), salt, 64).toString("hex");
  return `${salt}:${hash}`;
}

function verifyPassword(password, storedHash) {
  if (!storedHash || !storedHash.includes(":")) return false;
  const [salt, keyHex] = storedHash.split(":");
  if (!salt || !keyHex) return false;
  const derived = crypto.scryptSync(String(password), salt, 64);
  const stored = Buffer.from(keyHex, "hex");
  if (derived.length !== stored.length) return false;
  return crypto.timingSafeEqual(derived, stored);
}

function normalizeEmail(email) {
  return String(email || "").trim().toLowerCase();
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function parseCookies(req) {
  const raw = String(req.headers.cookie || "");
  const out = {};
  for (const part of raw.split(";")) {
    const idx = part.indexOf("=");
    if (idx === -1) continue;
    const k = part.slice(0, idx).trim();
    const v = part.slice(idx + 1).trim();
    out[k] = decodeURIComponent(v);
  }
  return out;
}

function setSessionCookie(res, token, maxAgeSec = SESSION_TTL_MS / 1000) {
  res.setHeader(
    "Set-Cookie",
    `${SESSION_COOKIE}=${encodeURIComponent(token)}; HttpOnly; SameSite=Strict; Path=/; Max-Age=${Math.floor(maxAgeSec)}`
  );
}

function clearSessionCookie(res) {
  res.setHeader(
    "Set-Cookie",
    `${SESSION_COOKIE}=; HttpOnly; SameSite=Strict; Path=/; Max-Age=0`
  );
}

function createSession(userId) {
  const token = crypto.randomBytes(32).toString("hex");
  sessions.set(token, { userId, expiresAt: Date.now() + SESSION_TTL_MS });
  return token;
}

function getAuthUser(req) {
  const cookies = parseCookies(req);
  const token = cookies[SESSION_COOKIE];
  if (!token) return null;
  const sess = sessions.get(token);
  if (!sess) return null;
  if (Date.now() > sess.expiresAt) {
    sessions.delete(token);
    return null;
  }
  const user = store.staff.find((u) => u.id === sess.userId && u.status === "activo");
  if (!user) {
    sessions.delete(token);
    return null;
  }
  return { user, token };
}

function checkRateLimit(email) {
  const now = Date.now();
  const entry = loginAttempts.get(email);
  if (!entry || now > entry.resetAt) return { blocked: false };
  if (entry.count >= MAX_LOGIN_FAILS) {
    return { blocked: true, retrySec: Math.ceil((entry.resetAt - now) / 1000) };
  }
  return { blocked: false };
}

function recordLoginFail(email) {
  const now = Date.now();
  const entry = loginAttempts.get(email);
  if (!entry || now > entry.resetAt) {
    loginAttempts.set(email, { count: 1, resetAt: now + LOGIN_WINDOW_MS });
  } else {
    entry.count += 1;
  }
}

function clearLoginFails(email) {
  loginAttempts.delete(email);
}

function sanitizeUser(u) {
  return {
    id: u.id,
    name: u.name,
    email: u.email,
    discord: u.discord || "",
    rank_id: u.rank_id,
    status: u.status,
    notes: u.notes || "",
    is_owner: normalizeEmail(u.email) === OWNER_EMAIL,
    has_password: Boolean(u.password_hash),
    added_at: u.added_at,
    last_login_at: u.last_login_at || null,
  };
}

function getRank(rankId) {
  return store.ranks.find((r) => r.id === rankId) || store.ranks[store.ranks.length - 1];
}

function userPermissions(user) {
  if (normalizeEmail(user.email) === OWNER_EMAIL || user.rank_id === "fundador") {
    return [...ALL_SECTIONS];
  }
  const rank = getRank(user.rank_id);
  return Array.isArray(rank?.permissions) ? rank.permissions : ["dashboard"];
}

function hasPerm(user, section) {
  return userPermissions(user).includes(section);
}

// ── Almacenamiento JSON ─────────────────────────────────────────────────────
function createDefaultStore() {
  const now = Date.now();
  return {
    settings: {
      server_url: "https://nuestra-tierra-signaling.onrender.com",
      admin_api_key: "",
      discord_announcements_webhook: "",
      discord_support_webhook: "",
      discord_logs_webhook: "",
      maintenance_mode: false,
      maintenance_message: "Estamos realizando mejoras en la carretera. Volvemos pronto.",
      welcome_message: "¡Bienvenido a Nuestra Tierra 2.0! Respeta a los demás conductores.",
      auto_sync_seconds: 10,
    },
    ranks: DEFAULT_RANKS,
    staff: [
      {
        id: "staff-owner",
        name: "Fundador NT",
        email: OWNER_EMAIL,
        password_hash: "", // Se configura en el primer acceso seguro
        discord: "",
        rank_id: "fundador",
        status: "activo",
        notes: "Propietario principal del panel.",
        added_at: now,
        last_login_at: null,
      },
    ],
    announcements: [
      {
        id: "ann-seed-1",
        title: "Convoy de Fin de Semana",
        message: "Este sábado a las 8:00 PM salimos en convoy desde la terminal principal. ¡Prepárate!",
        kind: "evento",
        priority: "importante",
        duration_sec: 15,
        author: "Fundador NT",
        active: true,
        sent_to_server: false,
        created_at: now - 3600000 * 2,
      },
    ],
    tickets: [
      {
        id: "NT-1042",
        player_name: "Camionero_CO",
        category: "VEHICULOS Y GARAJE",
        priority: "ALTA",
        status: "abierto",
        assigned_to: "",
        source: "local",
        created_at: now - 1800000,
        updated_at: now - 900000,
        messages: [
          {
            id: "m-1",
            sender: "player",
            author: "Camionero_CO",
            text: "Hola, cuando desengancho el tráiler en la ruta norte a veces desaparece al reconectar.",
            ts: now - 1800000,
          },
        ],
      },
    ],
    mod_logs: [
      {
        id: "log-1",
        action: "sistema",
        target: "Panel PC",
        detail: "Panel iniciado con acceso seguro por correo electrónico.",
        author: "Sistema",
        ts: now,
      },
    ],
    quick_replies: [
      {
        label: "Saludo",
        text: "¡Hola! Gracias por escribir a Soporte de Nuestra Tierra 2.0. Ya estamos revisando tu caso.",
      },
      {
        label: "Pedir datos",
        text: "¿Podrías indicarnos la hora exacta, el nombre de la sala y si tienes alguna captura?",
      },
      {
        label: "Resuelto",
        text: "Tu caso fue verificado y resuelto. Si necesitas más ayuda puedes abrir otro ticket.",
      },
    ],
  };
}

function migrateStore(parsed) {
  const def = createDefaultStore();
  const merged = {
    ...def,
    ...parsed,
    settings: { ...def.settings, ...(parsed.settings || {}) },
    ranks: DEFAULT_RANKS.map((dr) => {
      const existing = Array.isArray(parsed.ranks) ? parsed.ranks.find((r) => r.id === dr.id) : null;
      if (!existing) return dr;
      return {
        ...dr,
        permissions: dr.id === "fundador"
          ? [...ALL_SECTIONS]
          : Array.isArray(existing.permissions)
            ? existing.permissions.filter((p) => ALL_SECTIONS.includes(p))
            : dr.permissions,
      };
    }),
  };

  if (!Array.isArray(merged.staff)) merged.staff = [];
  let owner = merged.staff.find((u) => normalizeEmail(u.email) === OWNER_EMAIL);
  if (!owner) {
    owner = {
      id: "staff-owner",
      name: "Fundador NT",
      email: OWNER_EMAIL,
      password_hash: "",
      discord: "",
      rank_id: "fundador",
      status: "activo",
      notes: "Propietario principal del panel.",
      added_at: Date.now(),
      last_login_at: null,
    };
    merged.staff.unshift(owner);
  } else {
    owner.email = OWNER_EMAIL;
    owner.rank_id = "fundador";
    owner.status = "activo";
  }

  // Asegurar que todo staff tenga un rank válido en el esquema simplificado
  const validRanks = new Set(merged.ranks.map((r) => r.id));
  for (const m of merged.staff) {
    if (!validRanks.has(m.rank_id)) {
      m.rank_id = m.rank_id === "soporte" ? "ayudante" : "moderador";
    }
    if (!m.email) {
      m.email = `${String(m.id || "staff").toLowerCase()}@pendiente.local`;
    }
    if (m.password_hash === undefined) m.password_hash = "";
  }
  return merged;
}

function ensureStore() {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
  if (!fs.existsSync(STORE_PATH)) {
    const initial = createDefaultStore();
    fs.writeFileSync(STORE_PATH, JSON.stringify(initial, null, 2), "utf8");
    return initial;
  }
  try {
    const parsed = JSON.parse(fs.readFileSync(STORE_PATH, "utf8"));
    const migrated = migrateStore(parsed);
    fs.writeFileSync(STORE_PATH, JSON.stringify(migrated, null, 2), "utf8");
    return migrated;
  } catch {
    const fallback = createDefaultStore();
    fs.writeFileSync(STORE_PATH, JSON.stringify(fallback, null, 2), "utf8");
    return fallback;
  }
}

let store = ensureStore();

function saveStore() {
  fs.writeFileSync(STORE_PATH, JSON.stringify(store, null, 2), "utf8");
}

function addLog(action, target, detail, author) {
  store.mod_logs.unshift({
    id: `log-${Date.now()}-${crypto.randomBytes(2).toString("hex")}`,
    action,
    target,
    detail,
    author: author || "Sistema",
    ts: Date.now(),
  });
  if (store.mod_logs.length > 250) store.mod_logs.length = 250;
}

function normalizeServerUrl(raw) {
  let u = String(raw || "").trim().replace(/\/+$/, "");
  if (u.startsWith("wss://")) u = "https://" + u.slice(6);
  if (u.startsWith("ws://")) u = "http://" + u.slice(5);
  return u;
}

const SUPABASE_URL = (process.env.SUPABASE_URL || "https://hndlwmvezampajbmpqae.supabase.co").replace(/\/+$/, "");
const SUPABASE_KEY = process.env.SUPABASE_SERVICE_KEY || process.env.SUPABASE_KEY || "sb_publishable_Cw95N8YDQNhc4zDGTE__Yg_C_Xj0IP4";

async function fetchSupabaseRecentProfiles() {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 4500);
  try {
    const url = `${SUPABASE_URL}/rest/v1/perfiles?select=id,nombre,nivel,discord_usuario,proveedor,avatar_url,actualizado_en&order=actualizado_en.desc&limit=200`;
    const res = await fetch(url, {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: `Bearer ${SUPABASE_KEY}`,
      },
      signal: controller.signal,
    });
    if (!res.ok) return { ok: false, profiles: [] };
    const rows = await res.json();
    return { ok: true, profiles: Array.isArray(rows) ? rows : [] };
  } catch {
    return { ok: false, profiles: [] };
  } finally {
    clearTimeout(timeout);
  }
}

function pickValidAvatarUrl(...candidates) {
  for (const raw of candidates) {
    const u = String(raw || "").trim();
    if (u.startsWith("http://") || u.startsWith("https://")) return u;
  }
  return "";
}

function normalizeLookupKey(val) {
  return String(val || "").trim().toLowerCase().replace(/^@+/, "");
}

function extractDiscordIdFromAuthUser(au) {
  if (!au) return "";
  const meta = au.user_metadata || {};
  const prov = String(au.app_metadata?.provider || "").toLowerCase();
  if (prov === "discord" && meta.provider_id) return String(meta.provider_id).trim();
  const ident = Array.isArray(au.identities)
    ? au.identities.find((i) => String(i?.provider || "").toLowerCase() === "discord")
    : null;
  if (ident?.id) return String(ident.id).trim();
  if (meta.provider_id && /^\d{15,22}$/.test(String(meta.provider_id))) return String(meta.provider_id).trim();
  const sub = String(meta.sub || "").trim();
  if (/^\d{15,22}$/.test(sub)) return sub;
  return "";
}

let _avatarDirCache = { ts: 0, entries: [] };
async function fetchAvatarDirectory(force = false) {
  if (!force && Date.now() - _avatarDirCache.ts < 60_000 && _avatarDirCache.entries.length) {
    return _avatarDirCache.entries;
  }
  try {
    const [perfilesRes, conductoresRes, authRes] = await Promise.all([
      supabaseReq("/perfiles?select=id,nombre,discord_usuario,avatar_url&limit=1000").catch(() => []),
      getWebCollection("conductores").catch(() => []),
      fetch(`${SUPABASE_URL}/auth/v1/admin/users?per_page=1000`, {
        headers: { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` },
      }).then((r) => (r.ok ? r.json() : { users: [] })).catch(() => ({ users: [] })),
    ]);

    const entries = [];
    for (const p of Array.isArray(perfilesRes) ? perfilesRes : []) {
      const av = pickValidAvatarUrl(p?.avatar_url);
      if (!av) continue;
      entries.push({
        avatar_url: av,
        id: normalizeLookupKey(p?.id),
        discord_id: "",
        discord: normalizeLookupKey(p?.discord_usuario),
        email: "",
        name: normalizeLookupKey(p?.nombre),
      });
    }
    for (const c of Array.isArray(conductoresRes) ? conductoresRes : []) {
      const av = pickValidAvatarUrl(c?.avatar_url, c?.photoURL, c?.avatarUrl, c?.discordAvatarUrl, c?.avatarImg);
      if (!av) continue;
      const cid = String(c?.id || c?.uid || "");
      const did = String(c?.discordId || c?.betaTesterDiscordId || (cid.startsWith("discord_") ? cid.slice(8) : "")).trim();
      entries.push({
        avatar_url: av,
        id: normalizeLookupKey(cid),
        discord_id: normalizeLookupKey(did),
        discord: normalizeLookupKey(c?.discordUsername || c?.betaTesterDiscordUsername || c?.username),
        email: normalizeLookupKey(c?.email || c?.betaTesterEmail),
        name: normalizeLookupKey(c?.displayName || c?.nombre_usuario || c?.discordDisplayName || c?.betaTesterDiscordGlobalName),
      });
    }
    for (const au of Array.isArray(authRes?.users) ? authRes.users : []) {
      const meta = au?.user_metadata || {};
      const av = pickValidAvatarUrl(meta.avatar_url, meta.picture);
      if (!av) continue;
      entries.push({
        avatar_url: av,
        id: normalizeLookupKey(au?.id),
        discord_id: normalizeLookupKey(extractDiscordIdFromAuthUser(au)),
        discord: normalizeLookupKey(meta.user_name || meta.preferred_username),
        email: normalizeLookupKey(au?.email),
        name: normalizeLookupKey(meta.full_name || meta.name || meta.global_name),
      });
    }
    _avatarDirCache = { ts: Date.now(), entries };
    return entries;
  } catch {
    return _avatarDirCache.entries || [];
  }
}

function resolveAvatarFromProfiles(profileList, { id = "", discordId = "", discord = "", email = "", name = "", existing = "" } = {}) {
  const ex = pickValidAvatarUrl(existing);
  if (ex) return ex;
  if (!Array.isArray(profileList) || !profileList.length) return "";
  const pid = normalizeLookupKey(id);
  const pdid = normalizeLookupKey(discordId);
  const pdiscord = normalizeLookupKey(discord);
  const pemail = normalizeLookupKey(email);
  const pname = normalizeLookupKey(name);
  const generic = new Set(["conductor", "usuario discord", "usuario web", "discord reporte", "usuario", ""]);

  // 1) Coincidencia exacta por ID, discord_id o correo
  let match = profileList.find((pr) => {
    const av = pickValidAvatarUrl(pr?.avatar_url);
    if (!av) return false;
    if (pid && normalizeLookupKey(pr?.id) === pid) return true;
    if (pdid && normalizeLookupKey(pr?.discord_id) === pdid) return true;
    if (pemail && normalizeLookupKey(pr?.email) === pemail) return true;
    return false;
  });
  if (match) return pickValidAvatarUrl(match.avatar_url);

  // 2) Coincidencia exacta por usuario Discord o nombre no genérico
  match = profileList.find((pr) => {
    const av = pickValidAvatarUrl(pr?.avatar_url);
    if (!av) return false;
    const prDiscord = normalizeLookupKey(pr?.discord || pr?.discord_usuario);
    const prName = normalizeLookupKey(pr?.name || pr?.nombre);
    if (pdiscord && !generic.has(pdiscord) && (prDiscord === pdiscord || prName === pdiscord)) return true;
    if (pname && !generic.has(pname) && (prName === pname || prDiscord === pname)) return true;
    return false;
  });
  if (match) return pickValidAvatarUrl(match.avatar_url);

  // 3) Fallback para nombres de canal Discord tipo "ticket-usuario" / "soporte-usuario"
  if (pname && !generic.has(pname) && pname.includes("-")) {
    const cleanSuffix = pname.replace(/^(ticket|soporte|asistente|reporte|ayuda|compra|pago|bug)-+/i, "").trim();
    if (cleanSuffix.length >= 3) {
      match = profileList.find((pr) => {
        const av = pickValidAvatarUrl(pr?.avatar_url);
        if (!av) return false;
        const prDiscord = normalizeLookupKey(pr?.discord || pr?.discord_usuario);
        const prName = normalizeLookupKey(pr?.name || pr?.nombre);
        return (prDiscord && prDiscord === cleanSuffix) || (prName && prName === cleanSuffix);
      });
      if (match) return pickValidAvatarUrl(match.avatar_url);
    }
  }
  return "";
}

async function remoteRequest(pathname, options = {}) {
  const base = normalizeServerUrl(store.settings.server_url);
  if (!base) return { ok: false, offline: true, error: "URL de servidor no configurada." };
  const headers = { "Content-Type": "application/json", ...(options.headers || {}) };
  if (store.settings.admin_api_key) headers["X-Admin-Key"] = store.settings.admin_api_key;
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), options.timeoutMs || 4000);
  try {
    const res = await fetch(`${base}${pathname}`, {
      method: options.method || "GET",
      headers,
      body: options.body ? JSON.stringify(options.body) : undefined,
      signal: controller.signal,
    });
    const text = await res.text();
    let json = null;
    try { json = JSON.parse(text); } catch { json = { raw: text }; }
    return { ok: res.ok, status: res.status, data: json, url: base };
  } catch (err) {
    return {
      ok: false,
      offline: true,
      url: base,
      error: err && err.name === "AbortError" ? "Tiempo de espera agotado." : (err.message || "Sin conexión"),
    };
  } finally {
    clearTimeout(timeout);
  }
}

function sendJson(res, status, payload) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(payload));
}

function readBody(req, maxBytes = 262144) {
  return new Promise((resolve, reject) => {
    let body = "";
    req.on("data", (chunk) => {
      body += chunk;
      if (body.length > maxBytes) {
        req.destroy();
        reject(new Error("Payload demasiado grande"));
      }
    });
    req.on("end", () => {
      try { resolve(JSON.parse(body || "{}")); } catch { reject(new Error("JSON inválido")); }
    });
    req.on("error", reject);
  });
}

const MIME_TYPES = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".otf": "font/otf",
};

function serveFile(res, filePath) {
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    res.writeHead(404);
    res.end("Not found");
    return;
  }
  const ext = path.extname(filePath).toLowerCase();
  res.writeHead(200, { "Content-Type": MIME_TYPES[ext] || "application/octet-stream" });
  fs.createReadStream(filePath).pipe(res);
}

const server = http.createServer(async (req, res) => {
  const reqUrl = new URL(req.url || "/", `http://${HOST}:${PORT}`);
  const pathname = reqUrl.pathname;

  try {
    if (pathname === "/fonts/Moderniz.otf") {
      return fs.existsSync(MODERNIZ_FONT_PATH) ? serveFile(res, MODERNIZ_FONT_PATH) : (res.writeHead(404), res.end());
    }

    // ── Autenticación pública ─────────────────────────────────────────────
    if (pathname === "/api/auth/state" && req.method === "GET") {
      const owner = store.staff.find((u) => normalizeEmail(u.email) === OWNER_EMAIL);
      const auth = getAuthUser(req);
      return sendJson(res, 200, {
        ok: true,
        needs_owner_setup: !owner || !owner.password_hash,
        owner_email: OWNER_EMAIL,
        authenticated: Boolean(auth),
        user: auth ? { ...sanitizeUser(auth.user), permissions: userPermissions(auth.user), rank: getRank(auth.user.rank_id) } : null,
      });
    }

    if (pathname === "/api/auth/setup-owner" && req.method === "POST") {
      const owner = store.staff.find((u) => normalizeEmail(u.email) === OWNER_EMAIL);
      if (owner && owner.password_hash) {
        return sendJson(res, 403, { ok: false, error: "La cuenta del fundador ya tiene contraseña configurada." });
      }
      const data = await readBody(req);
      const email = normalizeEmail(data.email);
      const password = String(data.password || "");
      const name = String(data.name || "Fundador NT").trim().slice(0, 40);
      if (email !== OWNER_EMAIL) {
        return sendJson(res, 403, { ok: false, error: `Solo ${OWNER_EMAIL} puede completar la configuración inicial.` });
      }
      if (password.length < 8) {
        return sendJson(res, 400, { ok: false, error: "La contraseña debe tener al menos 8 caracteres." });
      }
      owner.name = name || "Fundador NT";
      owner.password_hash = hashPassword(password);
      owner.last_login_at = Date.now();
      addLog("seguridad", owner.email, "Contraseña inicial del Fundador configurada.", owner.name);
      saveStore();
      const token = createSession(owner.id);
      setSessionCookie(res, token);
      return sendJson(res, 200, {
        ok: true,
        user: { ...sanitizeUser(owner), permissions: userPermissions(owner), rank: getRank(owner.rank_id) },
      });
    }

    if (pathname === "/api/auth/login" && req.method === "POST") {
      const data = await readBody(req);
      const email = normalizeEmail(data.email);
      const password = String(data.password || "");
      if (!email || !password) {
        return sendJson(res, 400, { ok: false, error: "Ingresa tu correo y contraseña." });
      }
      const rl = checkRateLimit(email);
      if (rl.blocked) {
        return sendJson(res, 429, { ok: false, error: `Demasiados intentos. Espera ${rl.retrySec}s.` });
      }
      const user = store.staff.find((u) => normalizeEmail(u.email) === email);
      if (!user || !user.password_hash || !verifyPassword(password, user.password_hash)) {
        recordLoginFail(email);
        return sendJson(res, 401, { ok: false, error: "Correo o contraseña incorrectos." });
      }
      if (user.status !== "activo") {
        return sendJson(res, 403, { ok: false, error: "Esta cuenta de staff está suspendida." });
      }
      clearLoginFails(email);
      user.last_login_at = Date.now();
      addLog("acceso", user.email, `Inició sesión (${getRank(user.rank_id).name}).`, user.name);
      saveStore();
      const token = createSession(user.id);
      setSessionCookie(res, token);
      return sendJson(res, 200, {
        ok: true,
        user: { ...sanitizeUser(user), permissions: userPermissions(user), rank: getRank(user.rank_id) },
      });
    }

    if (pathname === "/api/auth/discord/init" && req.method === "POST") {
      if (!DISCORD_OAUTH_CLIENT_SECRET) {
        return sendJson(res, 500, { ok: false, error: "DISCORD_OAUTH_CLIENT_SECRET no configurado en el servidor." });
      }
      const state = crypto.randomBytes(16).toString("hex");
      pendingDiscordLogins.set(state, { created_at: Date.now(), done: false });
      const authorizeUrl =
        `https://discord.com/oauth2/authorize?client_id=${encodeURIComponent(DISCORD_OAUTH_CLIENT_ID)}` +
        `&response_type=code&redirect_uri=${encodeURIComponent(DISCORD_OAUTH_REDIRECT_URI)}` +
        `&scope=identify%20email&state=${encodeURIComponent(state)}`;
      return sendJson(res, 200, { ok: true, state, authorize_url: authorizeUrl });
    }

    if (pathname === "/api/auth/discord/callback" && req.method === "GET") {
      const code = reqUrl.searchParams.get("code") || "";
      const state = reqUrl.searchParams.get("state") || "";
      const entry = pendingDiscordLogins.get(state);
      const htmlPage = (title, msg, ok) => {
        res.writeHead(ok ? 200 : 403, { "Content-Type": "text/html; charset=utf-8" });
        return res.end(`<!doctype html><html lang="es"><body style="background:#0e1014;color:#f1f5f9;font-family:sans-serif;display:flex;align-items:center;justify-content:center;height:100vh;margin:0;"><div style="background:#161920;border:1px solid ${ok ? "#e0ad47" : "#c74742"};padding:28px;border-radius:14px;max-width:420px;text-align:center;"><h2 style="color:${ok ? "#e0ad47" : "#c74742"};margin-top:0;">${title}</h2><p>${msg}</p></div></body></html>`);
      };
      if (!code || !entry) return htmlPage("Sesión inválida", "El enlace expiró o es inválido. Vuelve a intentarlo desde la app.", false);
      try {
        const tokenRes = await fetch("https://discord.com/api/oauth2/token", {
          method: "POST",
          headers: { "Content-Type": "application/x-www-form-urlencoded" },
          body: new URLSearchParams({
            client_id: DISCORD_OAUTH_CLIENT_ID,
            client_secret: DISCORD_OAUTH_CLIENT_SECRET,
            grant_type: "authorization_code",
            code,
            redirect_uri: DISCORD_OAUTH_REDIRECT_URI,
          }).toString(),
        }).then((r) => r.json());
        if (!tokenRes.access_token) throw new Error("No se obtuvo access_token de Discord.");
        const dUser = await fetch("https://discord.com/api/users/@me", {
          headers: { Authorization: `Bearer ${tokenRes.access_token}` },
        }).then((r) => r.json());
        const dEmail = normalizeEmail(dUser.email);
        const dUsername = String(dUser.username || "").trim().toLowerCase();
        const staffUser = store.staff.find(
          (u) => (dEmail && normalizeEmail(u.email) === dEmail) || (dUsername && String(u.discord || "").trim().toLowerCase() === dUsername)
        );
        if (!staffUser) {
          entry.done = true;
          entry.error = `El correo ${dEmail || dUsername} no está autorizado por el Fundador.`;
          return htmlPage("Acceso Denegado", entry.error, false);
        }
        if (staffUser.status !== "activo") {
          entry.done = true;
          entry.error = "Tu cuenta de staff está suspendida.";
          return htmlPage("Cuenta Suspendida", entry.error, false);
        }
        staffUser.last_login_at = Date.now();
        if (!staffUser.discord && dUser.username) staffUser.discord = dUser.username;
        addLog("acceso", staffUser.email, `Inició sesión con Discord (${getRank(staffUser.rank_id).name}).`, staffUser.name);
        saveStore();
        const token = createSession(staffUser.id);
        entry.done = true;
        entry.token = token;
        entry.user = { ...sanitizeUser(staffUser), permissions: userPermissions(staffUser), rank: getRank(staffUser.rank_id) };
        return htmlPage("✅ Sesión Iniciada", `Bienvenido <b>${staffUser.name}</b>. Ya puedes volver a la aplicación Nuestra Tierra Admin.`, true);
      } catch (err) {
        entry.done = true;
        entry.error = err.message || "Error autenticando con Discord.";
        return htmlPage("Error de Discord", entry.error, false);
      }
    }

    const discordPollMatch = pathname.match(/^\/api\/auth\/discord\/poll\/([^/]+)$/);
    if (discordPollMatch && req.method === "GET") {
      const state = decodeURIComponent(discordPollMatch[1]);
      const entry = pendingDiscordLogins.get(state);
      if (!entry) return sendJson(res, 404, { ok: false, error: "Solicitud expirada." });
      if (!entry.done) return sendJson(res, 200, { ok: true, pending: true });
      pendingDiscordLogins.delete(state);
      if (entry.error) return sendJson(res, 403, { ok: false, error: entry.error });
      setSessionCookie(res, entry.token);
      return sendJson(res, 200, { ok: true, pending: false, user: entry.user });
    }

    if (pathname === "/api/auth/logout" && req.method === "POST") {
      const auth = getAuthUser(req);
      if (auth) sessions.delete(auth.token);
      clearSessionCookie(res);
      return sendJson(res, 200, { ok: true });
    }

    // ── Middleware de autenticación para el resto de /api/* ───────────────
    if (pathname.startsWith("/api/")) {
      const auth = getAuthUser(req);
      if (!auth) {
        return sendJson(res, 401, { ok: false, error: "Debes iniciar sesión para continuar." });
      }
      const me = auth.user;
      const isOwner = normalizeEmail(me.email) === OWNER_EMAIL;

      const requirePerm = (perm) => {
        if (!hasPerm(me, perm)) {
          sendJson(res, 403, { ok: false, error: `No tienes permiso para acceder a: ${perm}.` });
          return false;
        }
        return true;
      };

      // Cambiar mi propia contraseña
      if (pathname === "/api/auth/change-password" && req.method === "POST") {
        const data = await readBody(req);
        const currentPw = String(data.current_password || "");
        const newPw = String(data.new_password || "");
        if (!verifyPassword(currentPw, me.password_hash)) {
          return sendJson(res, 400, { ok: false, error: "La contraseña actual no coincide." });
        }
        if (newPw.length < 8) {
          return sendJson(res, 400, { ok: false, error: "La nueva contraseña debe tener al menos 8 caracteres." });
        }
        me.password_hash = hashPassword(newPw);
        addLog("seguridad", me.email, "Actualizó su contraseña.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // Ping de actividad en el Estudio 3D
      if (pathname === "/api/studio/ping" && req.method === "POST") {
        const data = await readBody(req);
        touchStaffPresence(me.id, data.view || "dashboard");
        return sendJson(res, 200, { ok: true, studio_staff: getStudioStaffList() });
      }

      // Bootstrap filtrado según permisos del rol
      if (pathname === "/api/bootstrap" && req.method === "GET") {
        touchStaffPresence(me.id);
        const perms = userPermissions(me);
        return sendJson(res, 200, {
          ok: true,
          user: { ...sanitizeUser(me), permissions: perms, rank: getRank(me.rank_id) },
          studio_staff: getStudioStaffList(),
          store: {
            settings: perms.includes("ajustes")
              ? store.settings
              : { server_url: store.settings.server_url, maintenance_mode: store.settings.maintenance_mode },
            ranks: store.ranks,
            staff: perms.includes("staff") || perms.includes("tickets")
              ? store.staff.map(sanitizeUser)
              : [],
            announcements: perms.includes("anuncios") ? store.announcements : [],
            tickets: perms.includes("tickets") ? store.tickets : [],
            mod_logs: perms.includes("dashboard") ? store.mod_logs.slice(0, 60) : [],
            quick_replies: store.quick_replies,
          },
        });
      }

      // Estado en vivo
      if (pathname === "/api/live" && req.method === "GET") {
        touchStaffPresence(me.id);
        const health = await remoteRequest("/health");
        const adminStatus = await remoteRequest("/admin/status");
        const publicOnline = adminStatus.ok ? null : await remoteRequest("/online");
        const supaProfiles = hasPerm(me, "comunidad") ? await fetchSupabaseRecentProfiles() : { ok: false, profiles: [] };
        const avatarDir = hasPerm(me, "comunidad") ? await fetchAvatarDirectory() : [];
        let syncedTickets = 0;

        if (hasPerm(me, "tickets")) {
          const remoteTickets = await remoteRequest("/admin/tickets");
          if (remoteTickets.ok && remoteTickets.data && Array.isArray(remoteTickets.data.tickets)) {
            for (const rt of remoteTickets.data.tickets) {
              const existing = store.tickets.find((t) => t.id === rt.id);
              if (!existing) {
                store.tickets.unshift({ ...rt, source: "servidor", assigned_to: "" });
                syncedTickets++;
              } else {
                existing.status = rt.status || existing.status;
                existing.updated_at = Math.max(existing.updated_at || 0, rt.updated_at || 0);
                if (rt.player_name) existing.player_name = rt.player_name;
                if (rt.player_username) existing.player_username = rt.player_username;
                if (rt.player_email) existing.player_email = rt.player_email;
                if (rt.player_avatar) existing.player_avatar = rt.player_avatar;
                if (rt.player_public_id) existing.player_public_id = rt.player_public_id;
                if (rt.nombre) existing.nombre = rt.nombre;
                if (rt.usuario) existing.usuario = rt.usuario;
                if (rt.correo) existing.correo = rt.correo;
                if (rt.icono) existing.icono = rt.icono;
                if (Array.isArray(rt.messages) && rt.messages.length > (existing.messages || []).length) {
                  existing.messages = rt.messages;
                }
              }
            }
            if (syncedTickets > 0) saveStore();
          }
        }

        const liveData = adminStatus.ok ? adminStatus.data : null;
        const fallbackPlayers =
          !liveData && publicOnline && publicOnline.ok && Array.isArray(publicOnline.data?.players)
            ? publicOnline.data.players
            : [];
        const rawOnlinePlayers = liveData ? (liveData.online_players || []) : fallbackPlayers;
        const onlinePlayers = rawOnlinePlayers.map((p) => {
          const av = resolveAvatarFromProfiles(avatarDir, {
            id: p?.id,
            discordId: p?.discord_id,
            discord: p?.discord,
            email: p?.email,
            name: p?.name,
            existing: p?.avatar_url,
          });
          return av && av !== p?.avatar_url ? { ...p, avatar_url: av } : p;
        });

        return sendJson(res, 200, {
          ok: true,
          server_url: normalizeServerUrl(store.settings.server_url),
          health: health.ok ? health.data : null,
          online: Boolean(health.ok || (publicOnline && publicOnline.ok)),
          admin_connected: Boolean(adminStatus.ok),
          admin_error: adminStatus.ok ? null : (adminStatus.data?.error || adminStatus.error || "No disponible"),
          live: {
            online_players: hasPerm(me, "comunidad") ? onlinePlayers : [],
            online_count: onlinePlayers.length,
            recent_profiles: supaProfiles.profiles,
            supabase_ok: supaProfiles.ok,
            rooms: liveData ? (liveData.rooms || []) : [],
            collab_rooms: liveData ? (liveData.collab_rooms || []) : [],
            chat_clients: liveData ? (liveData.chat_clients || 0) : 0,
            global_chat_history: liveData && hasPerm(me, "comunidad") ? (liveData.global_chat_history || []) : [],
            studio_staff: getStudioStaffList(),
          },
          synced_tickets: syncedTickets,
        });
      }

      // ── Ajustes (solo Fundador / permiso ajustes) ──────────────────────
      if (pathname === "/api/settings" && req.method === "PUT") {
        if (!requirePerm("ajustes")) return;
        const data = await readBody(req);
        store.settings = {
          ...store.settings,
          server_url: normalizeServerUrl(data.server_url ?? store.settings.server_url),
          admin_api_key: String(data.admin_api_key ?? store.settings.admin_api_key).trim(),
          discord_announcements_webhook: String(data.discord_announcements_webhook ?? store.settings.discord_announcements_webhook).trim(),
          discord_support_webhook: String(data.discord_support_webhook ?? store.settings.discord_support_webhook).trim(),
          discord_logs_webhook: String(data.discord_logs_webhook ?? store.settings.discord_logs_webhook).trim(),
          maintenance_mode: Boolean(data.maintenance_mode ?? store.settings.maintenance_mode),
          maintenance_message: String(data.maintenance_message ?? store.settings.maintenance_message).trim().slice(0, 240),
          welcome_message: String(data.welcome_message ?? store.settings.welcome_message).trim().slice(0, 240),
          auto_sync_seconds: Math.max(4, Math.min(120, Number(data.auto_sync_seconds ?? store.settings.auto_sync_seconds))),
        };
        addLog("ajustes", "Configuración", `Ajustes y Discord actualizados.`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, settings: store.settings });
      }

      if (pathname === "/api/discord/test" && req.method === "POST") {
        if (!requirePerm("ajustes")) return;
        const data = await readBody(req);
        const target = String(data.target || "announcements");
        const webhookMap = {
          announcements: store.settings.discord_announcements_webhook,
          support: store.settings.discord_support_webhook,
          logs: store.settings.discord_logs_webhook,
        };
        const webhook = String(webhookMap[target] || "").trim();
        const payload = {
          embeds: [{
            title: "Prueba de Conexión — Nuestra Tierra 2.0",
            description: `Conexión verificada desde el Panel Admin PC por **${me.name}**.`,
            color: 0xe0ad47,
            footer: { text: `Canal: ${target}` },
            timestamp: new Date().toISOString(),
          }],
        };
        if (webhook) {
          try {
            const r = await fetch(webhook, {
              method: "POST",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify(payload),
            });
            if (r.ok) {
              addLog("discord", target, "Prueba de webhook exitosa.", me.name);
              saveStore();
              return sendJson(res, 200, { ok: true, via: "webhook_local" });
            }
            return sendJson(res, 400, { ok: false, error: `Discord respondió HTTP ${r.status}. Verifica la URL del webhook.` });
          } catch (err) {
            return sendJson(res, 400, { ok: false, error: err.message || "Error al conectar con Discord." });
          }
        }
        const remoteRes = await remoteRequest("/admin/discord/test", { method: "POST", body: { target } });
        if (remoteRes.ok) {
          return sendJson(res, 200, { ok: true, via: "servidor" });
        }
        return sendJson(res, 400, {
          ok: false,
          error: remoteRes.data?.error || "Configura el webhook de Discord aquí o en las variables de entorno del servidor.",
        });
      }

      // ── Anuncios ────────────────────────────────────────────────────────
      if (pathname === "/api/announcements" && req.method === "POST") {
        if (!requirePerm("anuncios")) return;
        const data = await readBody(req);
        const title = String(data.title || "Anuncio Oficial").trim().slice(0, 80);
        const message = String(data.message || "").trim().slice(0, 400);
        if (!message) return sendJson(res, 400, { ok: false, error: "Escribe el mensaje del anuncio." });
        const entry = {
          id: `ann-${Date.now()}-${crypto.randomBytes(2).toString("hex")}`,
          title,
          message,
          kind: String(data.kind || "banner"),
          priority: String(data.priority || "normal"),
          duration_sec: Math.max(3, Math.min(300, Number(data.duration_sec || 15))),
          author: me.name,
          active: data.active !== false,
          sent_to_server: false,
          discord_sent: false,
          created_at: Date.now(),
        };
        if (data.push_live !== false && entry.active) {
          const pushRes = await remoteRequest("/admin/announcements", { method: "POST", body: entry });
          entry.sent_to_server = Boolean(pushRes.ok);
          entry.discord_sent = Boolean(pushRes.data?.announcement?.discord_sent);
          if (pushRes.ok && pushRes.data?.announcement?.id) entry.remote_id = pushRes.data.announcement.id;

          if (!entry.discord_sent && store.settings.discord_announcements_webhook) {
            try {
              const dr = await fetch(store.settings.discord_announcements_webhook, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                  embeds: [{
                    title: entry.title,
                    description: entry.message,
                    color: entry.priority === "urgente" ? 0xc74742 : entry.priority === "importante" ? 0xe0ad47 : 0x38bdf8,
                    fields: [
                      { name: "Tipo", value: entry.kind, inline: true },
                      { name: "Prioridad", value: entry.priority, inline: true },
                      { name: "Por", value: entry.author, inline: true },
                    ],
                    footer: { text: "Nuestra Tierra 2.0 • Anuncio Oficial" },
                    timestamp: new Date(entry.created_at).toISOString(),
                  }],
                }),
              });
              entry.discord_sent = dr.ok;
            } catch {}
          }
        }
        store.announcements.unshift(entry);
        addLog("anuncio", title, `${entry.sent_to_server ? "Juego: OK" : "Juego: local"} · ${entry.discord_sent ? "Discord: OK" : "Discord: sin envío"}`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, announcement: entry });
      }

      const annMatch = pathname.match(/^\/api\/announcements\/([^/]+)$/);
      if (annMatch && req.method === "PATCH") {
        if (!requirePerm("anuncios")) return;
        const item = store.announcements.find((a) => a.id === decodeURIComponent(annMatch[1]));
        if (!item) return sendJson(res, 404, { ok: false, error: "Anuncio no encontrado." });
        const data = await readBody(req);
        if (data.active !== undefined) item.active = Boolean(data.active);
        saveStore();
        return sendJson(res, 200, { ok: true, announcement: item });
      }
      if (annMatch && req.method === "DELETE") {
        if (!requirePerm("anuncios")) return;
        const id = decodeURIComponent(annMatch[1]);
        const idx = store.announcements.findIndex((a) => a.id === id);
        if (idx === -1) return sendJson(res, 404, { ok: false, error: "Anuncio no encontrado." });
        const [removed] = store.announcements.splice(idx, 1);
        if (removed.remote_id) {
          await remoteRequest(`/admin/announcements/${encodeURIComponent(removed.remote_id)}`, { method: "DELETE" });
        }
        addLog("anuncio", removed.title, "Anuncio eliminado.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // ── Tickets ─────────────────────────────────────────────────────────
      if (pathname === "/api/tickets" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const data = await readBody(req);
        const playerName = String(data.player_name || "Conductor").trim().slice(0, 36);
        const message = String(data.message || "").trim().slice(0, 1000);
        if (!message) return sendJson(res, 400, { ok: false, error: "El mensaje inicial es obligatorio." });
        const ticket = {
          id: "NT-" + Math.floor(1000 + Math.random() * 9000),
          player_name: playerName,
          category: String(data.category || "ASISTENCIA GENERAL"),
          priority: String(data.priority || "NORMAL").toUpperCase(),
          status: "abierto",
          assigned_to: me.name,
          source: "local",
          created_at: Date.now(),
          updated_at: Date.now(),
          messages: [{ id: `msg-${Date.now()}`, sender: "player", author: playerName, text: message, ts: Date.now() }],
        };
        store.tickets.unshift(ticket);
        addLog("ticket", ticket.id, `Ticket creado para ${playerName}.`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, ticket });
      }

      const ticketReplyMatch = pathname.match(/^\/api\/tickets\/([^/]+)\/reply$/);
      if (ticketReplyMatch && ticketReplyMatch[1] !== "unified" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const id = decodeURIComponent(ticketReplyMatch[1]);
        const ticket = store.tickets.find((t) => t.id === id);
        if (!ticket) return sendJson(res, 404, { ok: false, error: "Ticket no encontrado." });
        const data = await readBody(req);
        const text = String(data.message || "").trim().slice(0, 1000);
        if (!text) return sendJson(res, 400, { ok: false, error: "Escribe una respuesta." });
        const rank = getRank(me.rank_id);
        ticket.messages.push({ id: `msg-${Date.now()}`, sender: "staff", author: me.name, rank: rank.name, text, ts: Date.now() });
        ticket.updated_at = Date.now();
        if (ticket.status === "abierto") ticket.status = "en_proceso";
        if (!ticket.assigned_to) ticket.assigned_to = me.name;
        let pushed = false;
        if (ticket.source === "servidor") {
          const pushRes = await remoteRequest(`/admin/tickets/${encodeURIComponent(id)}/reply`, {
            method: "POST",
            body: { staff_name: `${me.name} [${rank.name}]`, message: text },
          });
          pushed = Boolean(pushRes.ok);
        }
        addLog("ticket", id, `Respuesta enviada.`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, ticket, pushed });
      }

      const ticketPatchMatch = pathname.match(/^\/api\/tickets\/([^/]+)$/);
      if (ticketPatchMatch && req.method === "PATCH") {
        if (!requirePerm("tickets")) return;
        const id = decodeURIComponent(ticketPatchMatch[1]);
        const ticket = store.tickets.find((t) => t.id === id);
        if (!ticket) return sendJson(res, 404, { ok: false, error: "Ticket no encontrado." });
        const data = await readBody(req);
        if (data.status) ticket.status = String(data.status);
        if (data.assigned_to !== undefined) ticket.assigned_to = String(data.assigned_to);
        ticket.updated_at = Date.now();
        if (ticket.status === "cerrado" && ticket.source === "servidor") {
          await remoteRequest(`/admin/tickets/${encodeURIComponent(id)}/close`, { method: "POST", body: { by: me.name } });
        }
        addLog("ticket", id, `Estado actualizado a ${ticket.status}.`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, ticket });
      }

      // ── Staff y Rangos (usuarios con correo y contraseña) ───────────────
      if (pathname === "/api/staff" && req.method === "POST") {
        if (!requirePerm("staff")) return;
        const data = await readBody(req);
        const name = String(data.name || "").trim().slice(0, 40);
        const email = normalizeEmail(data.email);
        const password = String(data.password || "");
        const rankId = String(data.rank_id || "ayudante");

        if (!name || !isValidEmail(email)) {
          return sendJson(res, 400, { ok: false, error: "Ingresa un nombre y un correo electrónico válido." });
        }
        const finalPw = password.length >= 8 ? password : crypto.randomBytes(16).toString("hex");
        if (!["administrador", "moderador", "ayudante"].includes(rankId)) {
          return sendJson(res, 400, { ok: false, error: "Rol inválido. Usa administrador, moderador o ayudante." });
        }
        if (!isOwner && rankId === "administrador") {
          return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede crear usuarios Administrador." });
        }
        if (store.staff.some((u) => normalizeEmail(u.email) === email)) {
          return sendJson(res, 409, { ok: false, error: "Ya existe un usuario de staff con ese correo." });
        }

        const member = {
          id: `staff-${Date.now()}-${crypto.randomBytes(2).toString("hex")}`,
          name,
          email,
          password_hash: hashPassword(finalPw),
          discord: String(data.discord || "").trim().slice(0, 40),
          rank_id: rankId,
          status: "activo",
          notes: String(data.notes || "").trim().slice(0, 180),
          added_at: Date.now(),
          last_login_at: null,
        };
        store.staff.push(member);
        addLog("staff", email, `Creado usuario ${name} (${getRank(rankId).name}).`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, member: sanitizeUser(member) });
      }

      const staffMatch = pathname.match(/^\/api\/staff\/([^/]+)$/);
      if (staffMatch && req.method === "PATCH") {
        if (!requirePerm("staff")) return;
        const id = decodeURIComponent(staffMatch[1]);
        const target = store.staff.find((u) => u.id === id);
        if (!target) return sendJson(res, 404, { ok: false, error: "Usuario no encontrado." });
        const targetIsOwner = normalizeEmail(target.email) === OWNER_EMAIL;
        if (targetIsOwner && !isOwner) {
          return sendJson(res, 403, { ok: false, error: "No puedes modificar la cuenta del Fundador." });
        }
        if (!isOwner && target.rank_id === "administrador") {
          return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede modificar a un Administrador." });
        }
        const data = await readBody(req);
        if (data.name !== undefined) target.name = String(data.name).trim().slice(0, 40);
        if (data.discord !== undefined) target.discord = String(data.discord).trim().slice(0, 40);
        if (data.notes !== undefined) target.notes = String(data.notes).trim().slice(0, 180);
        if (data.rank_id !== undefined && !targetIsOwner) {
          if (!["administrador", "moderador", "ayudante"].includes(data.rank_id)) {
            return sendJson(res, 400, { ok: false, error: "Rol inválido." });
          }
          if (!isOwner && data.rank_id === "administrador") {
            return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede asignar el rol Administrador." });
          }
          target.rank_id = data.rank_id;
        }
        if (data.status !== undefined && !targetIsOwner) {
          target.status = data.status === "activo" ? "activo" : "inactivo";
          if (target.status !== "activo") {
            for (const [tk, s] of sessions.entries()) {
              if (s.userId === target.id) sessions.delete(tk);
            }
          }
        }
        if (data.new_password) {
          if (String(data.new_password).length < 8) {
            return sendJson(res, 400, { ok: false, error: "La nueva contraseña debe tener al menos 8 caracteres." });
          }
          target.password_hash = hashPassword(data.new_password);
          for (const [tk, s] of sessions.entries()) {
            if (s.userId === target.id && tk !== auth.token) sessions.delete(tk);
          }
        }
        addLog("staff", target.email, `Usuario actualizado (${getRank(target.rank_id).name}, ${target.status}).`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, member: sanitizeUser(target) });
      }

      if (staffMatch && req.method === "DELETE") {
        if (!requirePerm("staff")) return;
        const id = decodeURIComponent(staffMatch[1]);
        const idx = store.staff.findIndex((u) => u.id === id);
        if (idx === -1) return sendJson(res, 404, { ok: false, error: "Usuario no encontrado." });
        const target = store.staff[idx];
        if (normalizeEmail(target.email) === OWNER_EMAIL) {
          return sendJson(res, 403, { ok: false, error: "La cuenta del Fundador no se puede eliminar." });
        }
        if (!isOwner && target.rank_id === "administrador") {
          return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede eliminar a un Administrador." });
        }
        store.staff.splice(idx, 1);
        for (const [tk, s] of sessions.entries()) {
          if (s.userId === target.id) sessions.delete(tk);
        }
        addLog("staff", target.email, "Usuario de staff eliminado.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // Permisos de rango (solo Fundador)
      const rankMatch = pathname.match(/^\/api\/ranks\/([^/]+)$/);
      if (rankMatch && req.method === "PATCH") {
        if (!isOwner) return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede cambiar permisos de rangos." });
        const id = decodeURIComponent(rankMatch[1]);
        if (id === "fundador") return sendJson(res, 400, { ok: false, error: "El rango Fundador siempre tiene todos los permisos." });
        const rank = store.ranks.find((r) => r.id === id);
        if (!rank) return sendJson(res, 404, { ok: false, error: "Rango no encontrado." });
        const data = await readBody(req);
        if (Array.isArray(data.permissions)) {
          const clean = new Set(data.permissions.filter((p) => ALL_SECTIONS.includes(p) && p !== "ajustes"));
          clean.add("dashboard");
          rank.permissions = Array.from(clean);
        }
        addLog("permisos", rank.name, `Secciones actualizadas: ${rank.permissions.join(", ")}.`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, rank });
      }

      // ── Comunidad & Moderación ──────────────────────────────────────────
      if (pathname === "/api/chat/broadcast" && req.method === "POST") {
        if (!requirePerm("comunidad")) return;
        const data = await readBody(req);
        const text = String(data.text || "").trim().slice(0, 180);
        if (!text) return sendJson(res, 400, { ok: false, error: "Escribe un mensaje." });
        const rank = getRank(me.rank_id);
        const result = await remoteRequest("/admin/chat/broadcast", {
          method: "POST",
          body: { staff_name: `${me.name} [${rank.name}]`, text },
        });
        addLog("chat", "Chat Global", `"${text}" (${result.ok ? "enviado" : "sin conexión"})`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, pushed: Boolean(result.ok) });
      }

      const roomCloseMatch = pathname.match(/^\/api\/rooms\/([^/]+)\/close$/);
      if (roomCloseMatch && req.method === "POST") {
        if (!requirePerm("comunidad")) return;
        const code = decodeURIComponent(roomCloseMatch[1]).toUpperCase();
        const result = await remoteRequest(`/admin/rooms/${encodeURIComponent(code)}/close`, { method: "POST" });
        addLog("sala", code, result.ok ? "Sala cerrada." : "No se pudo cerrar la sala.", me.name);
        saveStore();
        return sendJson(res, result.ok ? 200 : 400, { ok: Boolean(result.ok), error: result.ok ? null : (result.data?.error || result.error) });
      }

      if (pathname === "/api/logs" && req.method === "POST") {
        if (!requirePerm("comunidad")) return;
        const data = await readBody(req);
        addLog(String(data.action || "advertencia"), String(data.target || "Jugador").slice(0, 40), String(data.detail || "").slice(0, 240), me.name);
        saveStore();
        return sendJson(res, 201, { ok: true });
      }

      // Respaldo (solo Fundador)
      if (pathname === "/api/backup/export" && req.method === "GET") {
        if (!isOwner) return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede exportar respaldos." });
        res.writeHead(200, {
          "Content-Type": "application/json; charset=utf-8",
          "Content-Disposition": 'attachment; filename="nuestra-tierra-admin-backup.json"',
        });
        return res.end(JSON.stringify(store, null, 2));
      }

      // ── Administración Web & Supabase (Jugadores, Web, Medios) ───────────
      if (pathname === "/api/web/overview" && req.method === "GET") {
        if (!hasPerm(me, "jugadores") && !hasPerm(me, "webadmin") && !hasPerm(me, "medios")) {
          return sendJson(res, 403, { ok: false, error: "Sin permisos para administración web." });
        }
        const [authData, perfilesRaw, conductoresRaw, equipo, tickets, redenciones, settings, adminDocs, gallery, videos] = await Promise.all([
          fetch(`${SUPABASE_URL}/auth/v1/admin/users?per_page=500`, {
            headers: { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` },
          }).then((r) => (r.ok ? r.json() : { users: [] })).catch(() => ({ users: [] })),
          supabaseReq("/perfiles?select=*&order=actualizado_en.desc&limit=500").catch((err) => {
            console.warn("[admin_pc] Error consultando /perfiles:", err?.message || err);
            return [];
          }),
          getWebCollection("conductores").catch(() => []),
          getWebCollection("equipo").catch(() => []),
          getWebCollection("soporte_tickets").catch(() => []),
          getWebCollection("redenciones").catch(() => []),
          getWebCollection("settings").catch(() => []),
          getWebCollection("admin").catch(() => []),
          getWebCollection("gallery_images").catch(() => []),
          getWebCollection("videos").catch(() => []),
        ]);
        const perfilesById = new Map();
        const keyToCanonicalId = new Map();
        const registerKeys = (canonicalId, rec) => {
          keyToCanonicalId.set(`id:${normalizeLookupKey(canonicalId)}`, canonicalId);
          const did = normalizeLookupKey(rec.discord_id);
          if (did) keyToCanonicalId.set(`did:${did}`, canonicalId);
          const em = normalizeLookupKey(rec.correo || rec.email);
          if (em) keyToCanonicalId.set(`em:${em}`, canonicalId);
          const du = normalizeLookupKey(rec.discord_usuario);
          if (du && du !== "conductor" && du !== "usuario") keyToCanonicalId.set(`du:${du}`, canonicalId);
        };
        const findCanonicalId = (rec, fallbackId) => {
          const checks = [
            fallbackId ? `id:${normalizeLookupKey(fallbackId)}` : "",
            rec.discord_id ? `did:${normalizeLookupKey(rec.discord_id)}` : "",
            (rec.correo || rec.email) ? `em:${normalizeLookupKey(rec.correo || rec.email)}` : "",
            rec.discord_usuario && normalizeLookupKey(rec.discord_usuario) !== "conductor"
              ? `du:${normalizeLookupKey(rec.discord_usuario)}`
              : "",
          ];
          for (const k of checks) {
            if (k && keyToCanonicalId.has(k)) return keyToCanonicalId.get(k);
          }
          return null;
        };

        const toMs = (v) => {
          if (!v) return 0;
          if (typeof v === "number") return Number.isFinite(v) ? (v > 1e12 ? v : v * 1000) : 0;
          const n = Number(v);
          if (Number.isFinite(n) && n > 1e9) return n > 1e12 ? n : n * 1000;
          const parsed = Date.parse(String(v));
          return Number.isFinite(parsed) ? parsed : 0;
        };
        const latestIso = (...vals) => {
          let best = 0;
          for (const v of vals) {
            const ms = toMs(v);
            if (ms > best) best = ms;
          }
          return best ? new Date(best).toISOString() : "";
        };

        // 1) Base principal: perfiles del juego (UUID de Supabase)
        for (const p of Array.isArray(perfilesRaw) ? perfilesRaw : []) {
          if (!p || !p.id) continue;
          const pid = String(p.id);
          const rec = {
            ...p,
            id: pid,
            _in_perfiles: true,
            avatar_url: pickValidAvatarUrl(p.avatar_url),
            ultima_conexion: latestIso(p.actualizado_en, p.ultimo_acceso, p.ultima_conexion),
          };
          perfilesById.set(pid, rec);
          registerKeys(pid, rec);
        }

        // 2) Enriquecer con auth.users (garantiza correo, discord_id y avatar_url 100%)
        for (const au of authData?.users || []) {
          const uid = String(au.id);
          const meta = au.user_metadata || {};
          const auAvatar = pickValidAvatarUrl(meta.avatar_url, meta.picture);
          const auDiscordId = extractDiscordIdFromAuthUser(au);
          const auDiscordUser = meta.user_name || meta.preferred_username || "";
          const auEmail = au.email || "";
          const existing = perfilesById.get(uid);
          if (!existing) {
            const rec = {
              id: uid,
              nombre: meta.full_name || meta.name || meta.user_name || (auEmail ? auEmail.split("@")[0] : "Usuario"),
              correo: auEmail,
              discord_usuario: auDiscordUser,
              discord_id: auDiscordId,
              avatar_url: auAvatar,
              proveedor: au.app_metadata?.provider || "email",
              monedas: 0,
              esmeraldas: 0,
              nivel: 0,
              experiencia: 0,
              role: "usuario",
              pase_elite_activo: false,
              vehiculos_comprados: {},
              mapas_comprados: [],
              licencias: {},
              web_data: {},
              creado_en: au.created_at,
              ultima_conexion: latestIso(au.last_sign_in_at, au.updated_at, au.created_at),
            };
            perfilesById.set(uid, rec);
            registerKeys(uid, rec);
          } else {
            if (!existing.correo && auEmail) existing.correo = auEmail;
            if (!existing.discord_id && auDiscordId) existing.discord_id = auDiscordId;
            if (!existing.discord_usuario && auDiscordUser) existing.discord_usuario = auDiscordUser;
            if (!pickValidAvatarUrl(existing.avatar_url) && auAvatar) existing.avatar_url = auAvatar;
            existing.ultima_conexion = latestIso(existing.ultima_conexion, au.last_sign_in_at, au.updated_at);
            registerKeys(uid, existing);
          }
        }

        // 3) Fusionar conductores web/legacy sin duplicar jugadores existentes
        for (const c of Array.isArray(conductoresRaw) ? conductoresRaw : []) {
          const cid = String(c.id || c.uid || "");
          if (!cid) continue;
          const mapped = {
            id: cid,
            _in_conductores: true,
            nombre: c.displayName || c.nombre_usuario || c.username || c.discordUsername || cid,
            correo: c.email || c.betaTesterEmail || "",
            discord_usuario: c.discordUsername || c.betaTesterDiscordUsername || c.username || "",
            discord_id: c.discordId || c.betaTesterDiscordId || (cid.startsWith("discord_") ? cid.slice(8) : ""),
            avatar_url: pickValidAvatarUrl(c.avatar_url, c.photoURL, c.avatarUrl, c.discordAvatarUrl, c.avatarImg),
            proveedor: c.betaTesterProveedor || "discord",
            monedas: Number(c.coins ?? c.monedas ?? 0),
            esmeraldas: Number(c.emeralds ?? c.esmeraldas ?? 0),
            nivel: Number(c.level ?? c.nivel ?? 0),
            experiencia: Number(c.xp ?? c.experiencia ?? 0),
            role: c.role || "usuario",
            beta_tester_status: c.betaTesterStatus || "",
            beta_tester_request: Boolean(c.betaTesterRequest || c.betaTesterStatus),
            beta_tester_device: c.betaTesterDevice || "",
            beta_tester_ram: c.betaTesterRAM || "",
            beta_tester_why: c.betaTesterWhy || "",
            beta_tester_ts: c.betaTesterTimestamp || c.updatedAt || "",
            pase_elite_activo: Boolean(c.pase_elite_activo),
            vehiculos_comprados: c.vehiculos_comprados || c.vehicles || {},
            mapas_comprados: c.mapas_comprados || c.maps || [],
            licencias: c.licencias || c.licenses || {},
            web_data: c.web_data || { items: c.items || [] },
            creado_en: c.createdAt || c._creado_en || c.updatedAt,
            ultima_conexion: latestIso(c.lastLoginAt, c.updatedAt, c._actualizado_en, c.createdAt),
          };

          const existingKey = findCanonicalId(mapped, cid);
          if (existingKey && perfilesById.has(existingKey)) {
            const ex = perfilesById.get(existingKey);
            ex._in_conductores = true;
            if (!ex.correo && mapped.correo) ex.correo = mapped.correo;
            if (!ex.discord_id && mapped.discord_id) ex.discord_id = mapped.discord_id;
            if (!ex.discord_usuario && mapped.discord_usuario) ex.discord_usuario = mapped.discord_usuario;
            if (!pickValidAvatarUrl(ex.avatar_url) && mapped.avatar_url) ex.avatar_url = mapped.avatar_url;
            ex.ultima_conexion = latestIso(ex.ultima_conexion, mapped.ultima_conexion);
            if (!ex.beta_tester_status && mapped.beta_tester_status) ex.beta_tester_status = mapped.beta_tester_status;
            if (!ex.beta_tester_request && mapped.beta_tester_request) ex.beta_tester_request = mapped.beta_tester_request;
            if (!ex.beta_tester_device && mapped.beta_tester_device) ex.beta_tester_device = mapped.beta_tester_device;
            if (!ex.beta_tester_ram && mapped.beta_tester_ram) ex.beta_tester_ram = mapped.beta_tester_ram;
            if (!ex.beta_tester_why && mapped.beta_tester_why) ex.beta_tester_why = mapped.beta_tester_why;
            if (!ex.beta_tester_ts && mapped.beta_tester_ts) ex.beta_tester_ts = mapped.beta_tester_ts;
            if ((!ex.role || ex.role === "usuario") && mapped.role && mapped.role !== "usuario") ex.role = mapped.role;
            if (!ex.pase_elite_activo && mapped.pase_elite_activo) ex.pase_elite_activo = true;
            registerKeys(existingKey, ex);
          } else {
            perfilesById.set(cid, mapped);
            registerKeys(cid, mapped);
          }
        }
        const perfiles = Array.from(perfilesById.values());
        const siteCfg = settings.find((s) => s.id === "site") || {};
        const donCfg = settings.find((s) => s.id === "donations") || {};
        const visCfg = adminDocs.find((a) => a.id === "siteVisibility") || {};
        return sendJson(res, 200, {
          ok: true,
          perfiles: Array.isArray(perfiles) ? perfiles : [],
          equipo,
          tickets,
          redenciones,
          config: { site: siteCfg, donations: donCfg, siteVisibility: visCfg },
          gallery,
          videos,
        });
      }

      const webPlayerMatch = pathname.match(/^\/api\/web\/player\/([^/]+)$/);
      if (webPlayerMatch && (req.method === "PUT" || req.method === "DELETE")) {
        if (!requirePerm("jugadores")) return;
        const pid = decodeURIComponent(webPlayerMatch[1]);
        if (req.method === "DELETE") {
          await supabaseReq(`/perfiles?id=eq.${encodeURIComponent(pid)}`, { method: "DELETE" });
          addLog("web-jugador", pid, "Perfil web eliminado.", me.name);
          saveStore();
          return sendJson(res, 200, { ok: true });
        }
        const data = await readBody(req);
        const patch = {};
        if (data.monedas !== undefined) patch.monedas = Number(data.monedas) || 0;
        if (data.esmeraldas !== undefined) patch.esmeraldas = Number(data.esmeraldas) || 0;
        if (data.nivel !== undefined) patch.nivel = Number(data.nivel) || 0;
        if (data.experiencia !== undefined) patch.experiencia = Number(data.experiencia) || 0;
        if (data.pase_elite_activo !== undefined) patch.pase_elite_activo = Boolean(data.pase_elite_activo);
        if (data.vehiculos_comprados !== undefined && typeof data.vehiculos_comprados === "object") patch.vehiculos_comprados = data.vehiculos_comprados;
        if (data.vehiculos_personalizados !== undefined && typeof data.vehiculos_personalizados === "object") patch.vehiculos_personalizados = data.vehiculos_personalizados;
        if (Array.isArray(data.mapas_comprados)) patch.mapas_comprados = data.mapas_comprados;
        if (data.licencias !== undefined && typeof data.licencias === "object") patch.licencias = data.licencias;
        if (data.web_data !== undefined && typeof data.web_data === "object") patch.web_data = data.web_data;
        if (data.role !== undefined) patch.role = String(data.role);
        if (data.beta_tester_status !== undefined) patch.beta_tester_status = String(data.beta_tester_status);
        if (data.nombre !== undefined) patch.nombre = String(data.nombre).slice(0, 80);
        const isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(pid);
        if (isUuid) {
          await supabaseReq("/perfiles?on_conflict=id", {
            method: "POST",
            headers: { Prefer: "resolution=merge-duplicates,return=representation" },
            body: { id: pid, ...patch, actualizado_en: new Date().toISOString() },
          });
        }
        await upsertWebDoc("conductores", pid, {
          ...(patch.nombre !== undefined ? { displayName: patch.nombre, nombre_usuario: patch.nombre } : {}),
          ...(patch.monedas !== undefined ? { coins: patch.monedas, monedas: patch.monedas } : {}),
          ...(patch.esmeraldas !== undefined ? { emeralds: patch.esmeraldas, esmeraldas: patch.esmeraldas } : {}),
          ...(patch.nivel !== undefined ? { level: patch.nivel, nivel: patch.nivel } : {}),
          ...(patch.experiencia !== undefined ? { xp: patch.experiencia, experiencia: patch.experiencia } : {}),
          ...(patch.role !== undefined ? { role: patch.role } : {}),
          ...(patch.beta_tester_status !== undefined ? { betaTesterStatus: patch.beta_tester_status } : {}),
          ...(patch.pase_elite_activo !== undefined ? { pase_elite_activo: patch.pase_elite_activo } : {}),
          ...(patch.vehiculos_comprados !== undefined ? { vehiculos_comprados: patch.vehiculos_comprados } : {}),
          ...(patch.mapas_comprados !== undefined ? { mapas_comprados: patch.mapas_comprados } : {}),
          ...(patch.licencias !== undefined ? { licencias: patch.licencias } : {}),
          ...(patch.web_data !== undefined ? { web_data: patch.web_data } : {}),
          updatedAt: new Date().toISOString(),
        });
        addLog("web-jugador", pid, `Perfil actualizado (${Object.keys(patch).join(", ")})`, me.name);
        if (!Array.isArray(store.economy_audit)) store.economy_audit = [];
        store.economy_audit.unshift({
          id: "ECO-" + Date.now(),
          player_id: pid,
          player_name: patch.nombre || pid,
          monedas: patch.monedas,
          esmeraldas: patch.esmeraldas,
          staff: me.name,
          ts: Date.now(),
        });
        if (store.economy_audit.length > 200) store.economy_audit.length = 200;
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      const betaDecisionMatch = pathname.match(/^\/api\/betatesters\/([^/]+)\/decision$/);
      if (betaDecisionMatch && req.method === "POST") {
        if (!requirePerm("jugadores")) return;
        const pid = decodeURIComponent(betaDecisionMatch[1]);
        const data = await readBody(req);
        const decision = String(data.decision || "").toLowerCase();
        if (!["aprobado", "rechazado", "pendiente"].includes(decision)) {
          return sendJson(res, 400, { ok: false, error: "Decisión inválida." });
        }

        const condRows = await getWebCollection("conductores").catch(() => []);
        const cond = condRows.find((c) => String(c.id || c.uid) === pid) || {};
        const discordId = String(data.discord_id || cond.betaTesterDiscordId || cond.discordId || (pid.startsWith("discord_") ? pid.slice(8) : "")).trim();

        await upsertWebDoc("conductores", pid, {
          betaTesterStatus: decision,
          betaTesterRequest: true,
          betaTesterReviewedAt: new Date().toISOString(),
          betaTesterReviewedBy: me.name,
          updatedAt: new Date().toISOString(),
        });

        const isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(pid);
        if (isUuid) {
          await supabaseReq("/perfiles?on_conflict=id", {
            method: "POST",
            headers: { Prefer: "resolution=merge-duplicates,return=representation" },
            body: { id: pid, beta_tester_status: decision, actualizado_en: new Date().toISOString() },
          }).catch(() => null);
        }

        let discordRoleAssigned = false;
        let discordError = null;
        const BETA_ROLE_ID = "1574616375337418863";
        if (decision === "aprobado" && discordId && DISCORD_BOT_TOKEN) {
          try {
            await discordApi(`/guilds/${DISCORD_GUILD_ID}/members/${encodeURIComponent(discordId)}/roles/${BETA_ROLE_ID}`, {
              method: "PUT",
            });
            discordRoleAssigned = true;
          } catch (err) {
            discordError = err.message;
          }
        }

        addLog("beta-tester", pid, `Estado: ${decision}${discordRoleAssigned ? " + Rol Discord asignado" : ""}`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, decision, discord_role_assigned: discordRoleAssigned, discord_error: discordError });
      }

      const webStaffMatch = pathname.match(/^\/api\/web\/staff\/([^/]+)$/);
      if (webStaffMatch && (req.method === "PUT" || req.method === "DELETE")) {
        if (!requirePerm("webadmin")) return;
        const uid = decodeURIComponent(webStaffMatch[1]);
        if (req.method === "DELETE") {
          await deleteWebDoc("equipo", uid);
          addLog("web-staff", uid, "Miembro eliminado de equipo web.", me.name);
          saveStore();
          return sendJson(res, 200, { ok: true });
        }
        const data = await readBody(req);
        const saved = await upsertWebDoc("equipo", uid, {
          uid,
          nombre: String(data.nombre || "").trim().slice(0, 80),
          role: String(data.role || "usuario"),
          cargo: String(data.cargo || "").trim().slice(0, 80),
          discord: String(data.discord || "").trim().slice(0, 80),
          visible: data.visible !== false,
          actualizado_en: new Date().toISOString(),
        });
        addLog("web-staff", uid, `Rol web actualizado a ${saved.role}`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, member: saved });
      }

      const webTicketMatch = pathname.match(/^\/api\/web\/ticket\/([^/]+)$/);
      if (webTicketMatch && (req.method === "PUT" || req.method === "DELETE")) {
        if (!requirePerm("webadmin")) return;
        const tid = decodeURIComponent(webTicketMatch[1]);
        if (req.method === "DELETE") {
          await deleteWebDoc("soporte_tickets", tid);
          addLog("web-ticket", tid, "Ticket web eliminado.", me.name);
          saveStore();
          return sendJson(res, 200, { ok: true });
        }
        const data = await readBody(req);
        const patch = { actualizado_en: new Date().toISOString() };
        if (data.estado !== undefined) patch.estado = String(data.estado);
        if (data.asignadoA !== undefined) patch.asignadoA = String(data.asignadoA);
        if (data.respuestaStaff !== undefined) {
          patch.respuestaStaff = String(data.respuestaStaff).slice(0, 2000);
          patch.respondidoPor = me.name;
          patch.respondidoEn = new Date().toISOString();
        }
        const saved = await upsertWebDoc("soporte_tickets", tid, patch);
        addLog("web-ticket", tid, `Ticket web actualizado (${patch.estado || "respuesta"})`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, ticket: saved });
      }

      const webCfgMatch = pathname.match(/^\/api\/web\/config\/(site|donations|siteVisibility)$/);
      if (webCfgMatch && req.method === "PUT") {
        if (!requirePerm("webadmin")) return;
        const key = webCfgMatch[1];
        const data = await readBody(req);
        const col = key === "siteVisibility" ? "admin" : "settings";
        const saved = await upsertWebDoc(col, key, { ...data, actualizado_en: new Date().toISOString(), actualizado_por: me.name });
        addLog("web-config", key, "Configuración web actualizada.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, config: saved });
      }

      if (pathname === "/api/web/media" && req.method === "POST") {
        if (!requirePerm("medios")) return;
        const data = await readBody(req);
        const col = data.collection === "videos" ? "videos" : "gallery_images";
        const id = crypto.randomUUID().replace(/-/g, "").slice(0, 16);
        const record = col === "videos"
          ? {
              url: String(data.url || "").trim(),
              title: String(data.title || "").trim().slice(0, 120),
              channel: String(data.channel || "").trim().slice(0, 80),
              duration: String(data.duration || "").trim().slice(0, 20),
              createdAt: new Date().toISOString(),
              createdBy: me.name,
            }
          : {
              url: String(data.url || "").trim(),
              title: String(data.title || "").trim().slice(0, 90),
              category: String(data.category || "General").trim().slice(0, 40),
              description: String(data.description || "").trim().slice(0, 400),
              createdAt: new Date().toISOString(),
              createdBy: me.name,
            };
        if (!record.url || !record.title) return sendJson(res, 400, { ok: false, error: "URL y título son obligatorios." });
        const saved = await upsertWebDoc(col, id, record);
        addLog("web-media", col, `Publicado: ${record.title}`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, item: saved });
      }

      const webMediaDel = pathname.match(/^\/api\/web\/media\/(gallery_images|videos)\/([^/]+)$/);
      if (webMediaDel && req.method === "DELETE") {
        if (!requirePerm("medios")) return;
        const [, col, id] = webMediaDel;
        await deleteWebDoc(col, decodeURIComponent(id));
        addLog("web-media", col, `Eliminado item ${id}`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // ── Discord Soporte Unificado (Tickets y Reportes) ───────────────────
      if (pathname === "/api/discord/support" && req.method === "GET") {
        if (!requirePerm("discordsoporte")) return;
        const [channels, threadsData, bugs] = await Promise.all([
          discordApi(`/guilds/${DISCORD_GUILD_ID}/channels`),
          discordApi(`/guilds/${DISCORD_GUILD_ID}/threads/active`).catch(() => ({ threads: [] })),
          discordApi(`/channels/${DISCORD_BUGS_CHANNEL_ID}/messages?limit=25`).catch(() => []),
        ]);
        const ticketChannels = (Array.isArray(channels) ? channels : [])
          .filter((c) => c.type === 0 && DISCORD_TICKET_CATEGORIES.has(c.parent_id))
          .map((c) => ({
            id: c.id,
            name: c.name,
            parent_id: c.parent_id,
            source: c.parent_id === "1487700686819823747" ? "Soporte In-Game" : "Asistente Virtual",
            kind: "channel",
          }));
        const reportThreads = (threadsData?.threads || [])
          .filter((t) => t.parent_id === DISCORD_REPORTS_FORUM_ID || DISCORD_TICKET_CATEGORIES.has(t.parent_id))
          .map((t) => ({
            id: t.id,
            name: t.name,
            parent_id: t.parent_id,
            source: t.parent_id === DISCORD_REPORTS_FORUM_ID ? "Reportes Update" : "Hilo Soporte",
            kind: "thread",
            archived: Boolean(t.thread_metadata?.archived),
          }));
        return sendJson(res, 200, {
          ok: true,
          ticketChannels,
          reportThreads,
          bugMessages: Array.isArray(bugs) ? bugs : [],
        });
      }

      const discordMsgMatch = pathname.match(/^\/api\/discord\/channel\/([^/]+)\/messages$/);
      if (discordMsgMatch && req.method === "GET") {
        if (!requirePerm("discordsoporte")) return;
        const cid = decodeURIComponent(discordMsgMatch[1]);
        const msgs = await discordApi(`/channels/${encodeURIComponent(cid)}/messages?limit=40`);
        return sendJson(res, 200, { ok: true, messages: (Array.isArray(msgs) ? msgs : []).reverse() });
      }

      const discordReplyMatch = pathname.match(/^\/api\/discord\/channel\/([^/]+)\/reply$/);
      if (discordReplyMatch && req.method === "POST") {
        if (!requirePerm("discordsoporte")) return;
        const cid = decodeURIComponent(discordReplyMatch[1]);
        const data = await readBody(req);
        const text = String(data.message || "").trim().slice(0, 1900);
        if (!text) return sendJson(res, 400, { ok: false, error: "Escribe una respuesta." });
        const rank = getRank(me.rank_id);
        await discordApi(`/channels/${encodeURIComponent(cid)}/messages`, {
          method: "POST",
          body: {
            embeds: [{
              title: `Respuesta de Soporte — ${me.name}`,
              description: text,
              color: 0xe0ad47,
              footer: { text: `Panter Studio • ${rank.name}` },
              timestamp: new Date().toISOString(),
            }],
          },
        });
        addLog("discord-soporte", cid, `Respuesta enviada (${text.slice(0, 60)})`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      const discordCloseMatch = pathname.match(/^\/api\/discord\/channel\/([^/]+)\/close$/);
      if (discordCloseMatch && req.method === "POST") {
        if (!requirePerm("discordsoporte")) return;
        const cid = decodeURIComponent(discordCloseMatch[1]);
        const data = await readBody(req);
        await discordApi(`/channels/${encodeURIComponent(cid)}/messages`, {
          method: "POST",
          body: {
            embeds: [{
              title: "Caso Cerrado desde Centro de Soporte",
              description: `Cerrado por **${me.name}**. Si necesitas más ayuda, abre un nuevo ticket.`,
              color: 0xc74742,
              timestamp: new Date().toISOString(),
            }],
          },
        }).catch(() => null);
        if (data.kind === "thread") {
          await discordApi(`/channels/${encodeURIComponent(cid)}`, {
            method: "PATCH",
            body: { archived: true, locked: true },
          });
        }
        addLog("discord-soporte", cid, "Ticket/hilo cerrado.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // ── Centro de Tickets Unificado (Juego + Discord + Reportes + Web) ────
      if (pathname === "/api/discord/publish-panel" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        if (!discordTicketBot) return sendJson(res, 400, { ok: false, error: "Bot de Discord no iniciado." });
        await discordTicketBot.publishPanel();
        addLog("discord-soporte", "panel", "Panel interactivo publicado en #tickets.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      if (pathname === "/api/tickets/unified" && req.method === "GET") {
        if (!requirePerm("tickets")) return;
        const [remoteTicketsRes, webTickets, channels, threadsData, ticketProfiles] = await Promise.all([
          remoteRequest("/admin/tickets").catch(() => ({ ok: false })),
          getWebCollection("soporte_tickets").catch(() => []),
          DISCORD_BOT_TOKEN ? discordApi(`/guilds/${DISCORD_GUILD_ID}/channels`).catch(() => []) : [],
          DISCORD_BOT_TOKEN ? discordApi(`/guilds/${DISCORD_GUILD_ID}/threads/active`).catch(() => ({ threads: [] })) : { threads: [] },
          fetchAvatarDirectory().catch(() => []),
        ]);

        if (remoteTicketsRes.ok && remoteTicketsRes.data && Array.isArray(remoteTicketsRes.data.tickets)) {
          let synced = false;
          for (const rt of remoteTicketsRes.data.tickets) {
            const existing = (store.tickets || []).find((t) => t.id === rt.id);
            if (!existing) {
              store.tickets.unshift({ ...rt, source: "servidor", assigned_to: "" });
              synced = true;
            } else {
              existing.status = rt.status || existing.status;
              existing.updated_at = Math.max(existing.updated_at || 0, rt.updated_at || 0);
              if (Array.isArray(rt.messages) && rt.messages.length > (existing.messages || []).length) {
                existing.messages = rt.messages;
              }
            }
          }
          if (synced) saveStore();
        }

        const unified = [];
        const trackedChannels = new Set();

        for (const t of store.tickets || []) {
          const tEmail = t.player_email || t.correo || t.email || "";
          const tUser = t.player_username || t.usuario || t.discord_username || t.player_name || "Conductor";
          const tIcon = t.player_avatar || t.icono || t.avatar_url || "";
          unified.push({
            uid: `game:${t.id}`,
            id: t.id,
            source: "juego",
            sourceLabel: "Juego",
            category: t.category || "Soporte",
            subject: t.category || "Soporte In-Game",
            player_name: t.player_name || t.nombre || "Conductor",
            player_username: tUser,
            player_email: tEmail,
            avatar_url: resolveAvatarFromProfiles(ticketProfiles, {
              id: t.player_id || t.user_id,
              discordId: t.discord_id,
              discord: t.discord || t.discord_username,
              email: tEmail,
              name: t.player_name || t.nombre,
              existing: tIcon,
            }),
            status: t.status || "abierto",
            assigned_to: t.assigned_to || "",
            updated_at: Number(t.updated_at || t.created_at || Date.now()),
            messages: t.messages || [],
          });
        }

        for (const dt of store.discord_tickets || []) {
          if (dt.channel_id) trackedChannels.add(dt.channel_id);
          unified.push({
            uid: `discord:${dt.channel_id || dt.id}`,
            id: dt.id,
            channel_id: dt.channel_id,
            kind: "channel",
            source: "discord",
            sourceLabel: "Discord",
            category: dt.category || "Discord",
            subject: dt.subject || dt.category || "Ticket Discord",
            player_name: dt.player_name || "Usuario Discord",
            avatar_url: resolveAvatarFromProfiles(ticketProfiles, {
              id: dt.user_id,
              discordId: dt.discord_id,
              discord: dt.discord || dt.player_name,
              email: dt.email,
              name: dt.player_name,
              existing: dt.avatar_url,
            }),
            status: dt.status || "abierto",
            assigned_to: dt.assigned_to || "",
            updated_at: Number(dt.updated_at || dt.created_at || Date.now()),
            messages: dt.messages || [],
          });
        }

        for (const c of Array.isArray(channels) ? channels : []) {
          if (c.type === 0 && DISCORD_TICKET_CATEGORIES.has(c.parent_id) && !trackedChannels.has(c.id)) {
            unified.push({
              uid: `discord:${c.id}`,
              id: c.id,
              channel_id: c.id,
              kind: "channel",
              source: "discord",
              sourceLabel: "Discord",
              category: c.parent_id === "1487700686819823747" ? "Soporte In-Game" : "Asistente Virtual",
              subject: `#${c.name}`,
              player_name: c.name,
              avatar_url: resolveAvatarFromProfiles(ticketProfiles, {
                discord: c.name,
                name: c.name,
              }),
              status: "abierto",
              updated_at: Date.now() - 1000,
              messages: null,
            });
          }
        }

        for (const th of threadsData?.threads || []) {
          if (th.parent_id === DISCORD_REPORTS_FORUM_ID && !th.thread_metadata?.archived) {
            const stInfo = (store.report_states && store.report_states[th.id]) || {};
            unified.push({
              uid: `report:${th.id}`,
              id: th.id,
              channel_id: th.id,
              kind: "thread",
              source: "reportes",
              sourceLabel: "Reporte",
              category: "Reportes Update",
              subject: th.name,
              player_name: "Discord Reporte",
              status: stInfo.status || "en_espera",
              auto_delete_at: stInfo.auto_delete_at || null,
              updated_at: stInfo.updated_at || (th.thread_metadata?.archive_timestamp ? Date.parse(th.thread_metadata.archive_timestamp) : Date.now() - 2000),
              messages: null,
            });
          }
        }

        for (const wt of Array.isArray(webTickets) ? webTickets : []) {
          const msgs = [];
          if (wt.mensaje || wt.descripcion) {
            msgs.push({ author: wt.usuarioNombre || wt.correo || "Usuario Web", role: "usuario", text: wt.mensaje || wt.descripcion, ts: wt._creado_en });
          }
          if (wt.respuestaStaff) {
            msgs.push({ author: wt.respondidoPor || "Staff", role: "staff", text: wt.respuestaStaff, ts: wt.respondidoEn || wt.actualizado_en });
          }
          unified.push({
            uid: `web:${wt.id}`,
            id: wt.id,
            source: "web",
            sourceLabel: "Web",
            category: wt.categoria || "Web",
            subject: wt.asunto || wt.titulo || "Ticket Web",
            player_name: wt.usuarioNombre || wt.correo || wt.usuarioId || "Usuario Web",
            avatar_url: resolveAvatarFromProfiles(ticketProfiles, {
              id: wt.usuarioId,
              email: wt.correo || wt.email,
              name: wt.usuarioNombre,
              existing: wt.avatar_url || wt.usuarioAvatar,
            }),
            status: wt.estado || "abierto",
            assigned_to: wt.asignadoA || "",
            updated_at: Date.parse(wt.actualizado_en || wt._actualizado_en || wt._creado_en || "") || Date.now(),
            messages: msgs,
          });
        }

        const perms = userPermissions(me);
        const canSource = (src) => {
          if (isOwner || me.rank_id === "fundador") return true;
          const map = { juego: "tickets_juego", discord: "tickets_discord", web: "tickets_web", reportes: "tickets_reportes" };
          const key = map[src];
          const hasAnyGranular = ["tickets_juego", "tickets_discord", "tickets_web", "tickets_reportes"].some((k) => perms.includes(k));
          return hasAnyGranular ? perms.includes(key) : true;
        };
        const visible = unified.filter((t) => canSource(t.source));
        visible.sort((a, b) => (b.updated_at || 0) - (a.updated_at || 0));
        return sendJson(res, 200, { ok: true, tickets: visible });
      }

      if (pathname === "/api/tickets/unified/reply" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const data = await readBody(req);
        const uid = String(data.uid || "");
        const text = String(data.message || "").trim().slice(0, 1900);
        if (!text) return sendJson(res, 400, { ok: false, error: "Escribe una respuesta." });
        const rank = getRank(me.rank_id);
        const [kind, rawId] = uid.split(":");

        if (kind === "game") {
          let t = store.tickets.find((x) => x.id === rawId);
          if (!t) {
            const remoteTicketsRes = await remoteRequest("/admin/tickets").catch(() => ({ ok: false }));
            if (remoteTicketsRes.ok && Array.isArray(remoteTicketsRes.data?.tickets)) {
              for (const rt of remoteTicketsRes.data.tickets) {
                if (!store.tickets.some((x) => x.id === rt.id)) {
                  store.tickets.unshift({ ...rt, source: "servidor", assigned_to: "" });
                }
              }
              t = store.tickets.find((x) => x.id === rawId);
            }
          }
          if (!t) return sendJson(res, 404, { ok: false, error: `Ticket de juego (${rawId}) no encontrado.` });
          const persona = resolveSupportPersona(t.category);
          t.messages = t.messages || [];
          t.messages.push({ author: persona.name, role: "staff", text, ts: Date.now() });
          if (t.status === "abierto") t.status = "en_proceso";
          t.updated_at = Date.now();
          await remoteRequest(`/admin/tickets/${encodeURIComponent(rawId)}/reply`, {
            method: "POST",
            body: { author: persona.name, role: "Soporte Oficial", message: text },
          });
          saveStore();
          return sendJson(res, 200, { ok: true, persona });
        }

        if (kind === "discord" || kind === "report") {
          const catHint = kind === "report" ? "Reportes Update" : "";
          const persona = resolveSupportPersona(catHint);
          if (discordTicketBot) {
            await discordTicketBot.replyToTicket(rawId, persona.name, "Soporte Oficial", text, catHint);
          } else {
            await discordApi(`/channels/${encodeURIComponent(rawId)}/messages`, {
              method: "POST",
              body: { content: `**[${persona.name}]** ${text}` },
            });
          }
          return sendJson(res, 200, { ok: true, persona });
        }

        if (kind === "web") {
          const persona = resolveSupportPersona("Soporte Web");
          await upsertWebDoc("soporte_tickets", rawId, {
            estado: "en_proceso",
            respuestaStaff: text,
            respondidoPor: persona.name,
            respondidoEn: new Date().toISOString(),
            actualizado_en: new Date().toISOString(),
          });
          return sendJson(res, 200, { ok: true, persona });
        }

        return sendJson(res, 400, { ok: false, error: "Origen de ticket inválido." });
      }

      if (pathname === "/api/tickets/unified/claim" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const data = await readBody(req);
        const uid = String(data.uid || "");
        const [kind, rawId] = uid.split(":");
        const rank = getRank(me.rank_id);

        if (kind === "game") {
          const t = (store.tickets || []).find((x) => x.id === rawId);
          if (!t) return sendJson(res, 404, { ok: false, error: "Ticket no encontrado." });
          t.assigned_to = me.name;
          if (t.status === "abierto") t.status = "en_proceso";
          t.updated_at = Date.now();
          t.messages = t.messages || [];
          t.messages.push({ author: "Sistema", role: "staff", text: `Ticket tomado por ${me.name} [${rank.name}].`, ts: Date.now() });
          saveStore();
          return sendJson(res, 200, { ok: true });
        }
        if (kind === "discord" || kind === "report") {
          const dt = (store.discord_tickets || []).find((x) => x.channel_id === rawId || x.id === rawId);
          const persona = resolveSupportPersona(dt?.category || (kind === "report" ? "Reportes Update" : ""));
          if (dt) {
            dt.assigned_to = me.name;
            if (dt.status === "abierto") dt.status = "en_proceso";
            dt.updated_at = Date.now();
            saveStore();
          }
          if (DISCORD_BOT_TOKEN) {
            await discordApi(`/channels/${encodeURIComponent(rawId)}/messages`, {
              method: "POST",
              body: { embeds: [{ title: "🛡️ Caso en Atención", description: `Este caso está siendo atendido por **${persona.name}**.`, color: persona.color, timestamp: new Date().toISOString() }] },
            }).catch(() => null);
          }
          return sendJson(res, 200, { ok: true });
        }
        if (kind === "web") {
          await upsertWebDoc("soporte_tickets", rawId, { asignadoA: me.name, estado: "en_proceso", actualizado_en: new Date().toISOString() });
          return sendJson(res, 200, { ok: true });
        }
        return sendJson(res, 400, { ok: false, error: "Origen inválido." });
      }

      if (pathname === "/api/tickets/unified/escalate" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const data = await readBody(req);
        const uid = String(data.uid || "");
        const newCat = String(data.category || "").trim().slice(0, 60);
        const newAssignee = String(data.assigned_to || "").trim().slice(0, 60);
        const note = String(data.note || "").trim().slice(0, 300);
        const [kind, rawId] = uid.split(":");
        const summary = `Ticket transferido${newCat ? ` al área: **${newCat}**` : ""}${note ? `\nMotivo: ${note}` : ""}`;

        if (kind === "game") {
          const t = (store.tickets || []).find((x) => x.id === rawId);
          if (!t) return sendJson(res, 404, { ok: false, error: "Ticket no encontrado." });
          if (newCat) t.category = newCat;
          if (newAssignee) t.assigned_to = newAssignee;
          t.status = "en_proceso";
          t.updated_at = Date.now();
          t.messages = t.messages || [];
          t.messages.push({ author: "Sistema", role: "staff", text: summary, ts: Date.now() });
          saveStore();
          return sendJson(res, 200, { ok: true });
        }
        if (kind === "discord" || kind === "report") {
          const dt = (store.discord_tickets || []).find((x) => x.channel_id === rawId || x.id === rawId);
          if (dt) {
            if (newCat) dt.category = newCat;
            if (newAssignee) dt.assigned_to = newAssignee;
            dt.status = "en_proceso";
            dt.updated_at = Date.now();
            dt.messages = dt.messages || [];
            dt.messages.push({ author: "Sistema", role: "staff", text: summary, ts: Date.now() });
            saveStore();
          }
          const persona = resolveSupportPersona(newCat || dt?.category);
          if (DISCORD_BOT_TOKEN) {
            await discordApi(`/channels/${encodeURIComponent(rawId)}/messages`, {
              method: "POST",
              body: { embeds: [{ title: `⬆️ Transferido a ${persona.name}`, description: summary, color: persona.color, timestamp: new Date().toISOString() }] },
            }).catch(() => null);
          }
          return sendJson(res, 200, { ok: true });
        }
        if (kind === "web") {
          await upsertWebDoc("soporte_tickets", rawId, {
            ...(newCat ? { categoria: newCat } : {}),
            ...(newAssignee ? { asignadoA: newAssignee } : {}),
            estado: "en_proceso",
            actualizado_en: new Date().toISOString(),
          });
          return sendJson(res, 200, { ok: true });
        }
        return sendJson(res, 400, { ok: false, error: "Origen inválido." });
      }

      if (pathname === "/api/tickets/unified/close" && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const data = await readBody(req);
        const uid = String(data.uid || "");
        const [kind, rawId] = uid.split(":");

        if (kind === "game") {
          const t = store.tickets.find((x) => x.id === rawId);
          if (t) { t.status = "cerrado"; t.updated_at = Date.now(); saveStore(); }
          await remoteRequest(`/admin/tickets/${encodeURIComponent(rawId)}/close`, { method: "POST", body: { by: me.name } });
          return sendJson(res, 200, { ok: true });
        }

        if (kind === "discord" || kind === "report") {
          if (discordTicketBot && kind === "discord") {
            await discordTicketBot.closeTicket(rawId, me.name);
          } else {
            await discordApi(`/channels/${encodeURIComponent(rawId)}`, { method: "PATCH", body: { archived: true, locked: true } });
          }
          return sendJson(res, 200, { ok: true });
        }

        if (kind === "web") {
          await upsertWebDoc("soporte_tickets", rawId, { estado: "cerrado", actualizado_en: new Date().toISOString() });
          return sendJson(res, 200, { ok: true });
        }

        return sendJson(res, 400, { ok: false, error: "Origen inválido." });
      }

      const unifiedDelMatch = pathname.match(/^\/api\/tickets\/unified\/([^/]+)$/);
      if (unifiedDelMatch && req.method === "DELETE") {
        if (!requirePerm("tickets")) return;
        const uid = decodeURIComponent(unifiedDelMatch[1]);
        const [kind, rawId] = uid.split(":");
        if (kind === "game") {
          store.tickets = (store.tickets || []).filter((t) => t.id !== rawId);
          saveStore();
        } else if (kind === "discord") {
          store.discord_tickets = (store.discord_tickets || []).filter((t) => t.channel_id !== rawId && t.id !== rawId);
          saveStore();
        } else if (kind === "web") {
          await deleteWebDoc("soporte_tickets", rawId);
        } else if (kind === "report" && DISCORD_BOT_TOKEN) {
          await discordApi(`/channels/${encodeURIComponent(rawId)}`, { method: "DELETE" }).catch(() => null);
          if (store.report_states) delete store.report_states[rawId];
          saveStore();
        }
        addLog("tickets", uid, "Ticket eliminado manualmente.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      // ── Moderación en vivo y Baneos ─────────────────────────────────────
      if (pathname === "/api/moderation/bans" && req.method === "GET") {
        if (!requirePerm("comunidad")) return;
        const r = await remoteRequest("/admin/bans");
        return sendJson(res, r.ok ? 200 : 500, r.ok ? { ok: true, bans: r.data?.bans || [] } : { ok: false, error: r.error || "Error consultando baneos" });
      }

      if (pathname === "/api/moderation/action" && req.method === "POST") {
        if (!requirePerm("comunidad")) return;
        const data = await readBody(req);
        const r = await remoteRequest("/admin/moderation/action", {
          method: "POST",
          body: {
            player_id: data.player_id,
            player_name: data.player_name,
            type: data.type,
            message: data.message,
            duration_hours: data.duration_hours,
            by: me.name,
          },
        });
        addLog("moderacion", String(data.player_name || data.player_id), `${data.type}: ${data.message || ""}`, me.name);
        saveStore();
        if (r.ok) {
          const isBan = String(data.type || "").toLowerCase() === "ban";
          broadcastWebPush({
            title: isBan
              ? `Usuario baneado · ${data.player_name || data.player_id}`
              : `Sanción (${String(data.type || "").toUpperCase()}) · ${data.player_name || data.player_id}`,
            body: `Motivo: ${data.message || "Aviso del Staff"} · Por ${me.name}`,
            image: isBan ? "icons/ps_notif_baneo.png" : "icons/ps_notif_alerta.png",
            tag: `nt-${isBan ? "baneo" : "sancion"}-${data.player_id || Date.now()}`,
            actions: [{ action: "view_bans", title: "Ver baneos" }],
            data: { tab: "bans" },
          }).catch(() => {});
        }
        return sendJson(res, r.ok ? 200 : 400, r.data || { ok: r.ok });
      }

      // --- Web Push VAPID endpoints ---
      if (pathname === "/api/push/vapid-public-key" && req.method === "GET") {
        return sendJson(res, 200, {
          ok: true,
          enabled: Boolean(webpush && vapidKeys?.publicKey),
          publicKey: vapidKeys?.publicKey || "",
          subscribers: pushSubs.length,
        });
      }
      if (pathname === "/api/push/subscribe" && req.method === "POST") {
        const data = await readBody(req);
        const sub = data && data.subscription;
        if (!sub || !sub.endpoint) return sendJson(res, 400, { ok: false, error: "Suscripción inválida." });
        const idx = pushSubs.findIndex((s) => s && s.endpoint === sub.endpoint);
        if (idx >= 0) pushSubs[idx] = sub;
        else pushSubs.push(sub);
        savePushSubs();
        return sendJson(res, 200, { ok: true, subscribers: pushSubs.length });
      }
      if (pathname === "/api/push/unsubscribe" && req.method === "POST") {
        const data = await readBody(req);
        const ep = String(data?.endpoint || "");
        pushSubs = pushSubs.filter((s) => s && s.endpoint !== ep);
        savePushSubs();
        return sendJson(res, 200, { ok: true, subscribers: pushSubs.length });
      }
      if (pathname === "/api/push/test" && req.method === "POST") {
        const data = await readBody(req);
        const kind = String(data?.kind || "alerta").toLowerCase();
        const map = {
          ticket: { title: "Nuevo ticket · Soporte", body: "Prueba real de Web Push en segundo plano.", image: "icons/ps_notif_ticket.png", tag: "nt-test-ticket", actions: [{ action: "view_ticket", title: "Ver ticket" }], data: { tab: "tickets" } },
          reporte: { title: "Reporte de usuario", body: "Prueba real de Web Push de reporte.", image: "icons/ps_notif_reporte.png", tag: "nt-test-reporte", actions: [{ action: "view_ticket", title: "Revisar" }], data: { tab: "tickets" } },
          baneo: { title: "Usuario baneado", body: "Prueba real de Web Push de baneo.", image: "icons/ps_notif_baneo.png", tag: "nt-test-baneo", actions: [{ action: "view_bans", title: "Ver baneos" }], data: { tab: "bans" } },
          respuesta: { title: "Nueva respuesta", body: "Prueba real de Web Push de respuesta.", image: "icons/ps_notif_respuesta.png", tag: "nt-test-respuesta", actions: [{ action: "view_ticket", title: "Responder" }], data: { tab: "tickets" } },
          alerta: { title: "Alerta · Panel Admin PS", body: "Web Push activo: te llegarán incluso con Chrome cerrado.", image: "icons/ps_notif_alerta.png", tag: "nt-test-alerta", data: { tab: "tickets" } },
        };
        const out = await broadcastWebPush(map[kind] || map.alerta);
        return sendJson(res, 200, { ok: true, ...out, subscribers: pushSubs.length });
      }

      const modBanMatch = pathname.match(/^\/api\/moderation\/bans\/([^/]+)$/);
      if (modBanMatch && (req.method === "PATCH" || req.method === "DELETE")) {
        if (!requirePerm("comunidad")) return;
        const bid = decodeURIComponent(modBanMatch[1]);
        const data = req.method === "PATCH" ? await readBody(req) : null;
        const r = await remoteRequest(`/admin/bans/${encodeURIComponent(bid)}`, {
          method: req.method,
          ...(data ? { body: data } : {}),
        });
        addLog("moderacion", bid, req.method === "DELETE" ? "Desbaneado" : `Baneo actualizado (${data?.duration_hours ?? "Permanente"}h)`, me.name);
        saveStore();
        return sendJson(res, r.ok ? 200 : 400, r.data || { ok: r.ok });
      }

      // ── LiveOps, Economía, Remote Config, Omnicanal, VPS y Seguridad ───
      if (pathname === "/api/economy/audit" && req.method === "GET") {
        if (!requirePerm("jugadores")) return;
        return sendJson(res, 200, { ok: true, logs: (store.economy_audit || []).slice(0, 100) });
      }

      if (pathname === "/api/ai/assist" && req.method === "POST") {
        const data = await readBody(req);
        const mode = String(data.mode || "general").trim();
        const input = String(data.input || "").trim();
        const ctx = (data.context && typeof data.context === "object") ? data.context : {};
        const stripDrive = (txt) => String(txt || "").replace(/https?:\/\/(?:drive|docs)\.google\.com[^\s)]*/gi, "").replace(/\n{3,}/g, "\n\n").trim();

        const apiKey = process.env.GEMINI_API_KEY || process.env.GOOGLE_API_KEY || "";
        if (!apiKey) {
          return sendJson(res, 503, { ok: false, error: "GEMINI_API_KEY no configurada en el servidor." });
        }

        const baseProject = "Nuestra Tierra Job Simulator (Panter Studio Game Dev): simulador de trabajos desarrollado en Colombia por colombianos para Android y PC, con oficios inspirados en trabajos latinoamericanos y un Editor de Mapas 3D (.ntmap) para crear el mapa que desees. NUNCA incluyas enlaces de Google Drive (drive.google.com / docs.google.com).";
        let prompt = "";
        let wantJson = false;

        if (mode === "ticket_reply") {
          const msgs = Array.isArray(ctx.messages)
            ? ctx.messages.slice(-8).map((m) => `${m.author || "Usuario"}: ${m.text || m.body || ""}`).join("\n")
            : "";
          prompt = `Eres el equipo oficial de soporte de ${baseProject}
Redacta una respuesta oficial en español (sin mencionar nombres propios del staff; habla como "Equipo de Soporte") para este ticket.
Asunto: ${ctx.subject || "Soporte"} | Categoría: ${ctx.category || "General"} | Jugador: ${ctx.player || "Jugador"}
Historial reciente:
${msgs || "(sin historial)"}
Borrador/indicación del staff: ${input || "Responder de forma amable, clara y útil."}
Devuelve SOLO el texto de la respuesta listo para enviar (claro, empático y conciso).`;
        } else if (mode === "ticket_summary") {
          const msgs = Array.isArray(ctx.messages)
            ? ctx.messages.slice(-15).map((m) => `${m.author || "Usuario"}: ${m.text || m.body || ""}`).join("\n")
            : "";
          prompt = `Resume este ticket de soporte de Nuestra Tierra en máximo 4 viñetas breves en español: qué reporta el jugador, qué se ha respondido y cuál es el siguiente paso recomendado.\nAsunto: ${ctx.subject || ""}\nMensajes:\n${msgs}`;
        } else if (mode === "notification") {
          wantJson = true;
          prompt = `Eres el comunicador oficial de ${baseProject}
Convierte esta idea en una notificación global grande para la web y el juego en español, usando formato Discord (**negrita**) y viñetas claras.
Idea: ${input || "Nuevo evento o actualización en Nuestra Tierra"}
Responde SOLO en JSON válido: {"badge":"ACTUALIZACIÓN|EVENTO|MANTENIMIENTO|ANUNCIO","title":"título corto atractivo","message":"mensaje bien acomodado con **negrita** y máximo 4 líneas"}`;
        } else if (mode === "moderation_reason") {
          prompt = `Convierte esta nota de moderación de Nuestra Tierra en un mensaje formal, claro y respetuoso que verá el jugador en pantalla (${ctx.type || "warn"}).\nNota del moderador: ${input || "Incumplimiento de normas de la comunidad"}\nResponde SOLO con el mensaje final (1-2 frases).`;
        } else {
          prompt = `${baseProject}\nAyuda al staff con esta solicitud en español:\n${input}`;
        }

        try {
          const gRes = await fetch("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent", {
            method: "POST",
            headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
            body: JSON.stringify({
              contents: [{ parts: [{ text: stripDrive(prompt) }] }],
              generationConfig: wantJson
                ? { responseMimeType: "application/json", temperature: 0.6 }
                : { temperature: 0.55 },
            }),
          });
          if (!gRes.ok) {
            return sendJson(res, 502, { ok: false, error: `Gemini respondió HTTP ${gRes.status}` });
          }
          const gJson = await gRes.json();
          const rawText = gJson?.candidates?.[0]?.content?.parts?.[0]?.text || "";
          if (wantJson) {
            const parsed = JSON.parse(rawText);
            return sendJson(res, 200, {
              ok: true,
              data: {
                badge: String(parsed.badge || "ANUNCIO").toUpperCase(),
                title: stripDrive(parsed.title || "").slice(0, 120),
                message: stripDrive(parsed.message || "").slice(0, 1200),
              },
            });
          }
          return sendJson(res, 200, { ok: true, text: stripDrive(rawText) });
        } catch (err) {
          return sendJson(res, 500, { ok: false, error: err.message || "Error consultando IA." });
        }
      }

      if (pathname === "/api/updates" && req.method === "GET") {
        if (!requirePerm("liveops")) return;
        const list = await getWebCollection("actualizaciones_studio").catch(() => []);
        list.sort((a, b) => Number(b.created_at || 0) - Number(a.created_at || 0));
        return sendJson(res, 200, { ok: true, updates: list });
      }
      if (pathname === "/api/updates/ai-draft" && req.method === "POST") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const notes = String(data.notes || "").trim();
        const version = String(data.version || "v2.0").trim().slice(0, 32);
        const category = String(data.category || "Actualización").trim().slice(0, 32);
        if (!notes) return sendJson(res, 400, { ok: false, error: "Escribe al menos unas notas o puntos clave para la IA." });

        const cleanNotes = notes.replace(/https?:\/\/(?:drive|docs)\.google\.com[^\s)]*/gi, "").trim();
        const stripDrive = (txt) => String(txt || "").replace(/https?:\/\/(?:drive|docs)\.google\.com[^\s)]*/gi, "").replace(/\n{3,}/g, "\n\n").trim();

        const apiKey = process.env.GEMINI_API_KEY || process.env.GOOGLE_API_KEY || "";
        if (apiKey) {
          try {
            const prompt = `Eres el redactor oficial de Panter Studio Game Dev para el sitio web https://panterstudio.lat.
CONTEXTO REAL DEL PROYECTO (Úsalo cuando corresponda, sin inventar fechas ni funciones falsas):
- Juego: Nuestra Tierra Job Simulator (Nuestra Tierra 2.0), un simulador de trabajos desarrollado en Colombia por colombianos, para Android y PC (motor Godot).
- Identidad y Trabajos: Todos los trabajos y oficios están inspirados en trabajos reales latinoamericanos (como transporte de carga pesada, buses intermunicipales, mensajería/repartos, maniobras en muelles y más).
- Editor de Mapas 3D (.ntmap): Permite a cualquier jugador crear el mapa que desee desde cero (carreteras curvas, puentes con pilares, glorietas/rotondas procedurales, escultura de terreno, biomas, props locales, tráfico IA y edición colaborativa) y jugarlo o compartirlo en salas multijugador.
- Progreso y Comunidad: Licencias C1, C2 y C3, misiones diarias, salas multijugador en tiempo real, ranking de jugadores y web oficial https://panterstudio.lat (Novedades, Galería, Foro, Soporte, Beta Testers).

REGLAS ESTRICTAS DE REDACCIÓN Y DISEÑO:
1. NUNCA incluyas enlaces de Google Drive (drive.google.com, docs.google.com) ni pidas descargar desde Drive. Si las notas mencionan un enlace de Drive, omítelo por completo.
2. Deja el texto muy bien acomodado, limpio y fácil de leer: usa encabezados cortos (## o ###), viñetas (•), negritas estilo Discord (**texto**) en palabras clave, y separa cada bloque con una línea en blanco para que se vea profesional en la web.
3. Español natural, tono profesional de estudio de videojuegos (cercano pero serio).

Versión: ${version} | Categoría: ${category}
Notas del equipo:
${cleanNotes}

Responde SOLO en JSON válido con esta estructura exacta:
{"title":"título atractivo corto sin enlaces","summary":"resumen ejecutivo de 1-2 frases","body":"cuerpo completo bien estructurado con ##, •, **negrita** y saltos de línea limpios"}`;
            const gRes = await fetch("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent", {
              method: "POST",
              headers: {
                "Content-Type": "application/json",
                "x-goog-api-key": apiKey,
              },
              body: JSON.stringify({
                contents: [{ parts: [{ text: prompt }] }],
                generationConfig: { responseMimeType: "application/json", temperature: 0.6 },
              }),
            });
            if (gRes.ok) {
              const gJson = await gRes.json();
              const txt = gJson?.candidates?.[0]?.content?.parts?.[0]?.text || "";
              const parsed = JSON.parse(txt);
              if (parsed?.title && parsed?.body) {
                return sendJson(res, 200, {
                  ok: true,
                  ai_provider: "gemini",
                  draft: {
                    title: stripDrive(parsed.title).slice(0, 120),
                    summary: stripDrive(parsed.summary || "").slice(0, 260),
                    body: stripDrive(parsed.body).slice(0, 4000),
                    version,
                    category,
                  },
                });
              }
            }
          } catch (_) {}
        }

        // Fallback editorial estructurado en servidor (si Gemini no responde)
        const lines = cleanNotes.split(/\r?\n/).map((l) => l.replace(/^[-*•]\s*/, "").trim()).filter(Boolean);
        const first = lines[0] || "Novedades de Desarrollo";
        const cleanTitle = first.length > 64 ? first.slice(0, 61) + "..." : first;
        const bullets = lines.map((l) => `• **${l.split(":")[0]}**${l.includes(":") ? ":" + l.slice(l.indexOf(":") + 1) : ""}`).join("\n");
        const body = `## 🚀 ${category} ${version} — Nuestra Tierra Job Simulator\n\n¡Hola, comunidad! Compartimos las novedades más recientes del desarrollo:\n\n### ✨ Cambios y Mejoras Destacadas\n${bullets}\n\n> 🛠️ Seguimos optimizando la experiencia en **Android y PC** junto a nuestros Beta Testers en **panterstudio.lat**.`;
        return sendJson(res, 200, {
          ok: true,
          ai_provider: "studio-formatter",
          draft: {
            title: `${cleanTitle} (${version})`,
            summary: lines.slice(0, 2).join(" · ").slice(0, 220),
            body: stripDrive(body),
            version,
            category,
          },
        });
      }
      if (pathname === "/api/updates" && req.method === "POST") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const id = "UPD-" + Date.now();
        const title = String(data.title || "").trim().slice(0, 140);
        const body = String(data.body || "").trim().slice(0, 5000);
        if (!title || !body) return sendJson(res, 400, { ok: false, error: "Título y contenido son obligatorios." });
        const item = {
          id,
          title,
          summary: String(data.summary || "").trim().slice(0, 280),
          body,
          version: String(data.version || "v2.0").trim().slice(0, 32),
          category: String(data.category || "Actualización").trim().slice(0, 32),
          image_url: String(data.image_url || "").trim().slice(0, 500),
          author: me.name || "Panter Studio",
          created_at: Date.now(),
          created_iso: new Date().toISOString(),
        };
        await upsertWebDoc("actualizaciones_studio", id, item);
        addLog("updates", id, `Actualización publicada: ${item.title}`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, update: item });
      }
      const updDelMatch = pathname.match(/^\/api\/updates\/([^/]+)$/);
      if (updDelMatch && req.method === "DELETE") {
        if (!requirePerm("liveops")) return;
        const id = decodeURIComponent(updDelMatch[1]);
        await deleteWebDoc("actualizaciones_studio", id).catch(() => {});
        return sendJson(res, 200, { ok: true });
      }

      if (pathname === "/api/notifications" && req.method === "GET") {
        if (!requirePerm("liveops")) return;
        const list = await getWebCollection("notificaciones_globales").catch(() => []);
        list.sort((a, b) => Number(b.created_at || 0) - Number(a.created_at || 0));
        return sendJson(res, 200, { ok: true, notifications: list });
      }
      if (pathname === "/api/notifications" && req.method === "POST") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const id = "NOTIF-" + Date.now();
        const item = {
          id,
          title: String(data.title || "").trim().slice(0, 120),
          message: String(data.message || "").trim().slice(0, 1200),
          image_url: String(data.image_url || "").trim().slice(0, 500),
          badge: String(data.badge || "AVISO").trim().slice(0, 30),
          play_sound: data.play_sound !== false,
          show_on_web: data.show_on_web !== false,
          show_on_game: data.show_on_game !== false,
          active: data.active !== false,
          created_at: Date.now(),
          created_by: me.name,
        };
        if (!item.title || !item.message) return sendJson(res, 400, { ok: false, error: "Título y mensaje requeridos." });
        await upsertWebDoc("notificaciones_globales", id, item);
        await remoteRequest("/admin/notifications", { method: "POST", body: item });
        addLog("notificaciones", item.title, "Notificación publicada", me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, notification: item });
      }
      const notifMatch = pathname.match(/^\/api\/notifications\/([^/]+)$/);
      if (notifMatch && (req.method === "PATCH" || req.method === "DELETE")) {
        if (!requirePerm("liveops")) return;
        const nid = decodeURIComponent(notifMatch[1]);
        if (req.method === "DELETE") {
          await deleteWebDoc("notificaciones_globales", nid);
          await remoteRequest(`/admin/notifications/${encodeURIComponent(nid)}`, { method: "DELETE" });
          return sendJson(res, 200, { ok: true });
        }
        const data = await readBody(req);
        const updated = await upsertWebDoc("notificaciones_globales", nid, { active: Boolean(data.active) });
        await remoteRequest("/admin/notifications", { method: "POST", body: updated });
        return sendJson(res, 200, { ok: true, notification: updated });
      }

      if (pathname === "/api/codes" && req.method === "GET") {
        if (!requirePerm("liveops")) return;
        const codes = await getWebCollection("codigos_promo").catch(() => []);
        return sendJson(res, 200, { ok: true, codes });
      }
      if (pathname === "/api/codes" && req.method === "POST") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const code = String(data.code || "").trim().toUpperCase().replace(/[^A-Z0-9_-]/g, "").slice(0, 24);
        if (!code) return sendJson(res, 400, { ok: false, error: "Código inválido." });
        const saved = await upsertWebDoc("codigos_promo", code, {
          codigo: code,
          monedas: Number(data.monedas || 0),
          esmeraldas: Number(data.esmeraldas || 0),
          max_usos: Number(data.max_usos || 100),
          usos_actuales: 0,
          activo: true,
          expira_en: data.expira_en || null,
          creado_por: me.name,
          creado_en: new Date().toISOString(),
        });
        addLog("liveops", code, `Código creado (${saved.monedas} monedas, ${saved.esmeraldas} esmeraldas)`, me.name);
        saveStore();
        return sendJson(res, 201, { ok: true, code: saved });
      }
      const codeDelMatch = pathname.match(/^\/api\/codes\/([^/]+)$/);
      if (codeDelMatch && req.method === "DELETE") {
        if (!requirePerm("liveops")) return;
        const code = decodeURIComponent(codeDelMatch[1]).toUpperCase();
        await deleteWebDoc("codigos_promo", code);
        addLog("liveops", code, "Código eliminado.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      if (pathname === "/api/game/config" && req.method === "GET") {
        if (!requirePerm("liveops")) return;
        const r = await remoteRequest("/admin/config");
        return sendJson(res, r.ok ? 200 : 500, r.data || { ok: false, error: r.error });
      }
      if (pathname === "/api/game/config" && req.method === "PUT") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const r = await remoteRequest("/admin/config", { method: "PUT", body: data });
        if (r.ok && r.data?.config) {
          await upsertWebDoc("settings", "game", { ...r.data.config, actualizado_en: new Date().toISOString() }).catch(() => null);
        }
        addLog("remote-config", "juego", "Configuración remota actualizada.", me.name);
        saveStore();
        return sendJson(res, r.ok ? 200 : 400, r.data || { ok: false, error: r.error });
      }

      if (pathname === "/api/publish/omnichannel" && req.method === "POST") {
        if (!requirePerm("liveops")) return;
        const data = await readBody(req);
        const title = String(data.title || "").trim().slice(0, 120);
        const message = String(data.message || "").trim().slice(0, 1800);
        const version = String(data.version || "").trim().slice(0, 32);
        if (!title || !message) return sendJson(res, 400, { ok: false, error: "Título y mensaje requeridos." });
        const results = { game: false, web: false, discord: false };

        if (data.send_game !== false) {
          const gr = await remoteRequest("/admin/announcements", {
            method: "POST",
            body: { title, message, priority: "importante", kind: "actualizacion", author: "Panter Studio", active: true },
          });
          results.game = Boolean(gr.ok);
        }
        if (data.send_web !== false) {
          const wid = "upd-" + Date.now();
          await upsertWebDoc("actualizaciones", wid, {
            titulo: title,
            descripcion: message,
            version,
            fecha: new Date().toISOString(),
            autor: "Panter Studio",
          }).then(() => { results.web = true; }).catch(() => null);
        }
        if (data.send_discord !== false && DISCORD_BOT_TOKEN) {
          const chId = String(data.discord_channel_id || "1475957590902181919");
          await discordApi(`/channels/${encodeURIComponent(chId)}/messages`, {
            method: "POST",
            body: {
              embeds: [{
                title: version ? `${title} (${version})` : title,
                description: message,
                color: 0xe0ad47,
                footer: { text: "Panter Studio • Actualización Oficial" },
                timestamp: new Date().toISOString(),
              }],
            },
          }).then(() => { results.discord = true; }).catch(() => null);
        }
        addLog("omnichannel", title, `Juego:${results.game} Web:${results.web} Discord:${results.discord}`, me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, results });
      }

      if (pathname === "/api/anticheat" && req.method === "GET") {
        if (!requirePerm("infra")) return;
        const r = await remoteRequest("/admin/anticheat");
        return sendJson(res, r.ok ? 200 : 500, r.data || { ok: false, alerts: [] });
      }

      if (pathname === "/api/chat/history" && req.method === "GET") {
        if (!requirePerm("comunidad")) return;
        const r = await remoteRequest("/admin/chat");
        return sendJson(res, r.ok ? 200 : 500, r.data || { ok: false, messages: [] });
      }

      const roomMsgApi = pathname.match(/^\/api\/rooms\/([^/]+)\/message$/);
      if (roomMsgApi && req.method === "POST") {
        if (!requirePerm("comunidad")) return;
        const code = decodeURIComponent(roomMsgApi[1]).toUpperCase();
        const data = await readBody(req);
        const r = await remoteRequest(`/admin/rooms/${encodeURIComponent(code)}/message`, { method: "POST", body: { message: data.message } });
        return sendJson(res, r.ok ? 200 : 400, r.data || { ok: r.ok });
      }

      if (pathname === "/api/vps/metrics" && req.method === "GET") {
        if (!requirePerm("infra")) return;
        const runCmd = (cmd, args) => new Promise((resolve) => {
          execFile(cmd, args, { timeout: 3000 }, (err, stdout) => resolve(err ? "" : String(stdout || "").trim()));
        });
        const [sDed, sSig, sAdm, sWeb, diskLine] = await Promise.all([
          runCmd("systemctl", ["is-active", "nt-dedicated"]),
          runCmd("systemctl", ["is-active", "nt-signaling"]),
          runCmd("systemctl", ["is-active", "nt-admin"]),
          runCmd("systemctl", ["is-active", "panterstudio-web"]),
          runCmd("df", ["-h", "/"]),
        ]);
        const totalMem = os.totalmem();
        const freeMem = os.freemem();
        return sendJson(res, 200, {
          ok: true,
          uptime_sec: Math.round(os.uptime()),
          cpu_cores: os.cpus().length || 1,
          load_avg: os.loadavg(),
          mem_total_mb: Math.round(totalMem / 1048576),
          mem_used_mb: Math.round((totalMem - freeMem) / 1048576),
          disk_summary: diskLine.split("\n")[1] || "",
          services: {
            "nt-dedicated": sDed || "unknown",
            "nt-signaling": sSig || "unknown",
            "nt-admin": sAdm || "unknown",
            "panterstudio-web": sWeb || "unknown",
          },
        });
      }

      if (pathname === "/api/vps/restart" && req.method === "POST") {
        if (!isOwner && me.rank_id !== "fundador") return sendJson(res, 403, { ok: false, error: "Solo el Fundador puede reiniciar servicios." });
        const data = await readBody(req);
        const svc = String(data.service || "");
        if (!["nt-dedicated", "nt-signaling"].includes(svc)) {
          return sendJson(res, 400, { ok: false, error: "Servicio no permitido." });
        }
        execFile("systemctl", ["restart", svc], { timeout: 8000 }, () => {});
        addLog("vps", svc, "Reinicio solicitado desde el panel.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true, message: `Reiniciando ${svc}...` });
      }

      if (pathname === "/api/sessions" && req.method === "GET") {
        if (!isOwner && me.rank_id !== "fundador") return sendJson(res, 403, { ok: false, error: "Solo el Fundador." });
        const list = [];
        for (const [tok, sess] of sessions.entries()) {
          const u = store.staff.find((x) => x.id === sess.userId);
          list.push({
            prefix: tok.slice(0, 10),
            user_name: u?.name || sess.userId,
            email: u?.email || "",
            expires_at: sess.expiresAt,
          });
        }
        return sendJson(res, 200, { ok: true, sessions: list });
      }

      const sessDelMatch = pathname.match(/^\/api\/sessions\/([^/]+)$/);
      if (sessDelMatch && req.method === "DELETE") {
        if (!isOwner && me.rank_id !== "fundador") return sendJson(res, 403, { ok: false, error: "Solo el Fundador." });
        const prefix = decodeURIComponent(sessDelMatch[1]);
        for (const tok of Array.from(sessions.keys())) {
          if (tok.startsWith(prefix)) sessions.delete(tok);
        }
        addLog("seguridad", prefix, "Sesión revocada manualmente.", me.name);
        saveStore();
        return sendJson(res, 200, { ok: true });
      }

      if (pathname === "/api/backup/full" && req.method === "GET") {
        if (!isOwner && me.rank_id !== "fundador") return sendJson(res, 403, { ok: false, error: "Solo el Fundador." });
        const [conductores, perfiles, bansRes, cfgRes] = await Promise.all([
          getWebCollection("conductores").catch(() => []),
          supabaseReq("/perfiles?select=*&limit=1000").catch(() => []),
          remoteRequest("/admin/bans").catch(() => ({ data: { bans: [] } })),
          remoteRequest("/admin/config").catch(() => ({ data: { config: {} } })),
        ]);
        const payload = {
          exported_at: new Date().toISOString(),
          store,
          bans: bansRes.data?.bans || [],
          remote_config: cfgRes.data?.config || {},
          conductores,
          perfiles,
        };
        res.writeHead(200, {
          "Content-Type": "application/json; charset=utf-8",
          "Content-Disposition": 'attachment; filename="nuestra-tierra-full-backup.json"',
        });
        return res.end(JSON.stringify(payload, null, 2));
      }

      const reportStatusMatch = pathname.match(/^\/api\/reports\/([^/]+)\/status$/);
      if (reportStatusMatch && req.method === "POST") {
        if (!requirePerm("tickets")) return;
        const threadId = decodeURIComponent(reportStatusMatch[1]);
        const data = await readBody(req);
        const status = String(data.status || "en_espera");
        const allowed = new Set(["en_espera", "en_proceso", "reparado", "finalizado"]);
        if (!allowed.has(status)) return sendJson(res, 400, { ok: false, error: "Estado de reporte inválido." });

        if (!store.report_states || typeof store.report_states !== "object") store.report_states = {};
        const autoDeleteAt = (status === "reparado" || status === "finalizado")
          ? Date.now() + 24 * 60 * 60 * 1000
          : null;

        store.report_states[threadId] = {
          status,
          updated_at: Date.now(),
          updated_by: me.name,
          auto_delete_at: autoDeleteAt,
        };
        addLog("reporte-update", threadId, `Estado cambiado a ${status}${autoDeleteAt ? " (auto-borrado en 24h)" : ""}`, me.name);
        saveStore();

        const labels = {
          en_espera: { title: "🟡 Reporte En Espera", color: 0xe0ad47, desc: "Este reporte está en cola de revisión por el equipo." },
          en_proceso: { title: "🔵 Reporte En Proceso", color: 0x38bdf8, desc: "El equipo está trabajando actualmente en este reporte." },
          reparado: { title: "🟢 Reporte Reparado", color: 0x24e07a, desc: "El problema fue reparado. Este hilo se eliminará automáticamente en 24 horas." },
          finalizado: { title: "✅ Reporte Finalizado", color: 0x24e07a, desc: "Este reporte ha sido finalizado. El hilo se eliminará automáticamente en 24 horas." },
        };
        const info = labels[status];
        if (DISCORD_BOT_TOKEN) {
          await discordApi(`/channels/${encodeURIComponent(threadId)}/messages`, {
            method: "POST",
            body: {
              embeds: [{
                title: info.title,
                description: info.desc,
                color: info.color,
                footer: { text: "Equipo Técnico • Nuestra Tierra 2.0" },
                timestamp: new Date().toISOString(),
              }],
            },
          }).catch(() => null);
        }
        return sendJson(res, 200, { ok: true, state: store.report_states[threadId] });
      }

      return sendJson(res, 404, { ok: false, error: "Ruta no encontrada." });
    }

    // ── Archivos estáticos ────────────────────────────────────────────────
    const safePath = pathname === "/" ? "/index.html" : pathname;
    const resolved = path.join(PUBLIC_DIR, path.normalize(safePath).replace(/^(\.\.(\/|\\|$))+/, ""));
    if (!resolved.startsWith(PUBLIC_DIR)) {
      res.writeHead(403);
      return res.end("Forbidden");
    }
    return serveFile(res, resolved);
  } catch (err) {
    return sendJson(res, 500, { ok: false, error: err && err.message ? err.message : "Error interno" });
  }
});

const discordTicketBot = DISCORD_BOT_TOKEN
  ? createDiscordTicketBot({
      token: DISCORD_BOT_TOKEN,
      store,
      saveStore,
      addLog,
      onBugReport: (payload) => broadcastWebPush(payload).catch(() => null),
    })
  : null;

setInterval(async () => {
  const now = Date.now();
  const threeDaysMs = 3 * 24 * 60 * 60 * 1000;
  let changed = false;

  if (Array.isArray(store.tickets)) {
    const before = store.tickets.length;
    store.tickets = store.tickets.filter((t) => !(t.status === "cerrado" && (now - Number(t.updated_at || t.created_at || 0)) >= threeDaysMs));
    if (store.tickets.length !== before) changed = true;
  }
  if (Array.isArray(store.discord_tickets)) {
    const before = store.discord_tickets.length;
    store.discord_tickets = store.discord_tickets.filter((t) => !(t.status === "cerrado" && (now - Number(t.updated_at || t.created_at || 0)) >= threeDaysMs));
    if (store.discord_tickets.length !== before) changed = true;
  }

  if (DISCORD_BOT_TOKEN && store.report_states) {
    for (const [tid, st] of Object.entries(store.report_states)) {
      if (st && st.auto_delete_at && st.auto_delete_at <= now) {
        try {
          await discordApi(`/channels/${encodeURIComponent(tid)}`, { method: "DELETE" });
          addLog("reporte-cleanup", tid, `Reporte (${st.status}) eliminado automáticamente tras 24h.`, "Sistema");
          delete store.report_states[tid];
          changed = true;
        } catch (_) {}
      }
    }
  }
  if (changed) saveStore();
}, 10 * 60 * 1000);

// Background Web Push watcher for live game tickets (works even when Chrome is closed!)
let _pushTicketInit = false;
const _pushKnownTickets = new Set();
const _pushKnownCounts = new Map();
setInterval(async () => {
  if (!webpush || !vapidKeys || !pushSubs.length) return;
  try {
    const r = await remoteRequest("/admin/tickets");
    if (!r.ok) return;
    const list = Array.isArray(r.data?.tickets) ? r.data.tickets : [];
    if (!_pushTicketInit) {
      for (const t of list) {
        const id = String(t.id || t.ticket_id || "");
        if (!id) continue;
        _pushKnownTickets.add(id);
        _pushKnownCounts.set(id, Array.isArray(t.messages) ? t.messages.length : 0);
      }
      _pushTicketInit = true;
      return;
    }
    for (const t of list) {
      const id = String(t.id || t.ticket_id || "");
      if (!id) continue;
      const msgs = Array.isArray(t.messages) ? t.messages : [];
      const prev = _pushKnownCounts.get(id) || 0;
      const nombre = String(t.player_name || t.nombre || "Jugador");
      const usuario = String(t.player_username || t.usuario || nombre);
      const subject = String(t.subject || t.asunto || id);
      const isRep = subject.toLowerCase().includes("report") || String(t.category || "").toLowerCase().includes("report");
      if (!_pushKnownTickets.has(id)) {
        _pushKnownTickets.add(id);
        _pushKnownCounts.set(id, msgs.length);
        await broadcastWebPush({
          title: isRep ? `Reporte de usuario · ${subject}` : `Nuevo ticket · ${subject}`,
          body: `${nombre} (@${usuario}) · Juego`,
          image: isRep ? "icons/ps_notif_reporte.png" : "icons/ps_notif_ticket.png",
          tag: `nt-${isRep ? "reporte" : "ticket"}-${id}`,
          actions: [{ action: "view_ticket", title: "Ver ticket" }],
          data: { tab: "tickets", uid: `game:${id}` },
        });
      } else if (msgs.length > prev) {
        _pushKnownCounts.set(id, msgs.length);
        const last = msgs[msgs.length - 1];
        const sender = String(last?.sender || last?.role || "").toLowerCase();
        if (sender === "player" || sender === "user") {
          await broadcastWebPush({
            title: `Nueva respuesta · ${subject}`,
            body: `${nombre}: ${String(last?.text || "")}`.slice(0, 140),
            image: "icons/ps_notif_respuesta.png",
            tag: `nt-resp-${id}`,
            actions: [{ action: "view_ticket", title: "Responder" }],
            data: { tab: "tickets", uid: `game:${id}` },
          });
        }
      }
    }
  } catch (_) {}
}, 20 * 1000);

server.listen(PORT, HOST, () => {
  console.log(`[Nuestra Tierra Admin PC] Panel seguro activo en http://${HOST}:${PORT}`);
});
