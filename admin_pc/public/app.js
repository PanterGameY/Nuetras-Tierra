const SECTION_LABELS = {
  dashboard: "Estudio 3D",
  anuncios: "Anuncios",
  tickets: "Centro de Tickets",
  comunidad: "Comunidad",
  jugadores: "Jugadores Web",
  webadmin: "Web y Tickets",
  medios: "Galería y Videos",
  staff: "Staff y Permisos",
  ajustes: "Ajustes",
};

const VIEW_META = {
  dashboard: ["ESTUDIO 3D • OFICINA VIRTUAL", "Visualiza en tiempo real a todo el equipo trabajando en sus puestos."],
  anuncios: ["ANUNCIOS", "Publica avisos oficiales dentro del juego."],
  tickets: ["CENTRO DE TICKETS UNIFICADO", "Juego, Discord y Web en una sola bandeja de soporte."],
  comunidad: ["COMUNIDAD", "Jugadores en línea, chat global y moderación."],
  jugadores: ["JUGADORES WEB Y BETA TESTERS", "Gestiona conductores, saldos, rangos, beta testers y redenciones."],
  webadmin: ["WEB Y TICKETS", "Atiende tickets web, equipo visible y modo mantenimiento de panterstudio.lat."],
  medios: ["GALERÍA Y VIDEOS", "Publica y administra imágenes y videos oficiales en la web."],
  staff: ["STAFF Y PERMISOS", "Crea usuarios de staff por correo y define qué puede ver cada rol."],
  ajustes: ["AJUSTES", "Conexión al servidor, Discord y respaldo."],
};

let state = {
  user: null,
  store: null,
  live: null,
  studioStaff: [],
  studio3d: null,
  selectedTicketId: null,
  syncTimer: null,
};

function esc(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

function fmtTime(ts) {
  if (!ts) return "—";
  return new Date(ts).toLocaleString("es-CO", {
    day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit",
  });
}

function toast(msg, kind = "info") {
  const c = document.getElementById("toast-container");
  const el = document.createElement("div");
  el.className = `toast ${kind}`;
  el.textContent = msg;
  c.appendChild(el);
  setTimeout(() => el.remove(), 3500);
}

async function api(url, options = {}) {
  const res = await fetch(url, {
    credentials: "same-origin",
    headers: { "Content-Type": "application/json" },
    ...options,
    body: options.body ? JSON.stringify(options.body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && !url.startsWith("/api/auth/")) {
    showAuthScreen(false);
    throw new Error(data.error || "Sesión expirada.");
  }
  if (!res.ok) throw new Error(data.error || `Error HTTP ${res.status}`);
  return data;
}

function hasPerm(perm) {
  return Boolean(state.user && Array.isArray(state.user.permissions) && state.user.permissions.includes(perm));
}

function getRank(id) {
  return (state.store?.ranks || []).find((r) => r.id === id) || { name: id, color: "#e0ad47", permissions: [] };
}

function openModal(title, html) {
  document.getElementById("modal-title").textContent = title;
  document.getElementById("modal-body").innerHTML = html;
  document.getElementById("modal-backdrop").classList.remove("hidden");
}

function closeModal() {
  document.getElementById("modal-backdrop").classList.add("hidden");
}

function showAuthScreen(needsSetup, ownerEmail = "pantergamey@gmail.com") {
  if (state.syncTimer) {
    clearInterval(state.syncTimer);
    state.syncTimer = null;
  }
  document.getElementById("app-shell").classList.add("hidden");
  document.getElementById("auth-screen").classList.remove("hidden");

  const setupForm = document.getElementById("form-owner-setup");
  const loginForm = document.getElementById("form-login");
  document.getElementById("setup-error").classList.add("hidden");
  document.getElementById("login-error").classList.add("hidden");

  if (needsSetup) {
    document.getElementById("auth-subtitle").textContent = "Configuración inicial de seguridad";
    document.getElementById("setup-owner-email").textContent = ownerEmail;
    document.getElementById("setup-email").value = ownerEmail;
    setupForm.classList.remove("hidden");
    loginForm.classList.add("hidden");
  } else {
    document.getElementById("auth-subtitle").textContent = "Acceso seguro por correo electrónico";
    setupForm.classList.add("hidden");
    loginForm.classList.remove("hidden");
  }
}

function switchView(view) {
  if (!hasPerm(view)) view = "dashboard";
  document.querySelectorAll(".nav-item").forEach((b) => {
    b.classList.toggle("active", b.dataset.view === view);
  });
  document.querySelectorAll(".view").forEach((v) => {
    v.classList.toggle("active", v.id === `view-${view}`);
  });
  const meta = VIEW_META[view] || VIEW_META.dashboard;
  document.getElementById("page-title").textContent = meta[0];
  document.getElementById("page-subtitle").textContent = meta[1];
  if (view === "dashboard" && state.studio3d) {
    setTimeout(() => state.studio3d.resize(), 40);
  }
  if (["jugadores", "webadmin", "medios"].includes(view) && window.loadWebAdminData) {
    window.loadWebAdminData();
  }
  if (view === "tickets" && window.loadUnifiedTickets) {
    window.loadUnifiedTickets();
  }
  if (state.user) {
    api("/api/studio/ping", { method: "POST", body: { view } })
      .then((res) => {
        if (res.studio_staff) {
          state.studioStaff = res.studio_staff;
          renderDashboard();
        }
      })
      .catch(() => {});
  }
}

function applyRoleNav() {
  document.querySelectorAll(".nav-item[data-perm]").forEach((btn) => {
    btn.classList.toggle("hidden", !hasPerm(btn.dataset.perm));
  });
}

function renderAll() {
  if (!state.store || !state.user) return;
  const s = state.store;
  const u = state.user;
  const rk = u.rank || getRank(u.rank_id);

  applyRoleNav();

  document.getElementById("sidebar-user-name").textContent = u.name;
  document.getElementById("sidebar-user-rank").textContent = rk.name.toUpperCase();
  document.getElementById("sidebar-user-rank").style.color = rk.color || "#e0ad47";
  document.getElementById("operator-dot").style.background = rk.color || "#e0ad47";
  document.getElementById("sidebar-user-email").textContent = u.email;

  document.getElementById("badge-announcements").textContent = s.announcements.filter((a) => a.active).length;
  document.getElementById("badge-tickets").textContent = s.tickets.filter((t) => t.status === "abierto" || t.status === "en_proceso").length;

  const dot = document.getElementById("server-status-dot");
  const txt = document.getElementById("server-status-text");
  if (state.live?.admin_connected) {
    dot.className = "status-dot online";
    txt.textContent = "Servidor conectado";
  } else if (state.live?.online) {
    dot.className = "status-dot warn";
    txt.textContent = "Servidor sin clave admin";
  } else {
    dot.className = "status-dot offline";
    txt.textContent = "Modo local (offline)";
  }

  renderDashboard();
  if (hasPerm("anuncios")) renderAnnouncements();
  if (hasPerm("tickets")) renderTickets();
  if (hasPerm("comunidad")) renderCommunity();
  if (hasPerm("staff")) renderStaff();
  if (hasPerm("ajustes")) renderSettings();
}

function renderDashboard() {
  const s = state.store;
  const liveData = state.live?.live;
  const onlineCount = liveData ? liveData.online_count : (state.live?.health?.online_players || 0);
  const roomsCount = liveData ? liveData.rooms.length : 0;
  const openTickets = hasPerm("tickets")
    ? s.tickets.filter((t) => t.status === "abierto" || t.status === "en_proceso").length
    : 0;
  const activeAnn = hasPerm("anuncios") ? s.announcements.filter((a) => a.active).length : 0;

  const staffList = state.studioStaff || [];
  const activeStaff = staffList.filter((m) => m.online).length;

  document.getElementById("kpi-online").textContent = onlineCount;
  document.getElementById("kpi-rooms").textContent = roomsCount;
  document.getElementById("kpi-tickets").textContent = hasPerm("tickets") ? openTickets : "—";
  document.getElementById("kpi-announcements").textContent = hasPerm("anuncios") ? activeAnn : "—";
  document.getElementById("kpi-staff-active").textContent = `${activeStaff}/${staffList.length}`;

  if (!state.studio3d && window.Studio3D) {
    const canvas = document.getElementById("studio3d-canvas");
    if (canvas) {
      state.studio3d = new window.Studio3D(canvas, showStudioInspector);
    }
  }
  if (state.studio3d) {
    state.studio3d.setData(staffList, {
      online: onlineCount,
      rooms: roomsCount,
      tickets: hasPerm("tickets") ? openTickets : 0,
      announcements: activeAnn,
    });
  }
}

function showStudioInspector(member) {
  const box = document.getElementById("studio-inspector");
  if (!member) {
    box.classList.add("hidden");
    return;
  }
  box.classList.remove("hidden");
  document.getElementById("insp-name").textContent = member.name;
  const st = document.getElementById("insp-status");
  st.textContent = member.online ? "En línea" : "Desconectado";
  st.className = `chip ${member.online ? "green" : ""}`;
  document.getElementById("insp-role").textContent = `Rol: ${member.rank_name}`;
  document.getElementById("insp-activity").textContent = member.online
    ? `Trabajando en: ${SECTION_LABELS[member.current_view] || member.current_view}`
    : `Último acceso: ${fmtTime(member.last_seen_at)}`;
  document.getElementById("insp-go-tickets").classList.toggle("hidden", !hasPerm("tickets"));
}

function renderAnnouncements() {
  const list = state.store.announcements;
  document.getElementById("ann-list-count").textContent = list.length;
  const el = document.getElementById("announcements-list");
  if (!list.length) {
    el.innerHTML = `<div class="list-item"><div class="item-sub">No hay anuncios publicados todavía.</div></div>`;
    return;
  }
  el.innerHTML = list.map((a) => `
    <div class="list-item">
      <div class="item-top">
        <span class="item-title">${esc(a.title)}</span>
        <span class="chip ${a.sent_to_server ? "green" : ""}">${a.sent_to_server ? "En vivo" : "Local"}</span>
      </div>
      <div class="item-sub">${esc(a.message)}</div>
      <div class="item-top">
        <span class="item-sub">${esc(a.kind)} · ${esc(a.priority)} · ${fmtTime(a.created_at)}</span>
        <div class="item-actions">
          <button class="btn btn-glass btn-sm" onclick="toggleAnn('${esc(a.id)}', ${!a.active})">${a.active ? "Pausar" : "Activar"}</button>
          <button class="btn btn-crimson btn-sm" onclick="deleteAnn('${esc(a.id)}')">Eliminar</button>
        </div>
      </div>
    </div>
  `).join("");
}

function getTicketProfile(t) {
  const nombre = t.nombre || t.player_name || "Conductor";
  const usuario = t.usuario || t.player_username || nombre;
  const correo = t.correo || t.player_email || "";
  const rawIcon = t.icono || t.player_avatar || "";
  const iconoUrl = /^https?:\/\//i.test(rawIcon) ? rawIcon : "";
  const initials = String(nombre).trim().slice(0, 2).toUpperCase() || "NT";
  return { nombre, usuario, correo, iconoUrl, initials };
}

function renderAvatarChip(p, size = 28) {
  if (p.iconoUrl) {
    return `<img src="${esc(p.iconoUrl)}" alt="${esc(p.nombre)}" style="width:${size}px;height:${size}px;border-radius:50%;object-fit:cover;border:1px solid rgba(224,173,71,0.55);flex-shrink:0;" onerror="this.style.display='none'">`;
  }
  return `<span style="width:${size}px;height:${size}px;border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-size:${Math.max(10, Math.round(size * 0.4))}px;font-weight:700;background:rgba(224,173,71,0.18);color:#e0ad47;border:1px solid rgba(224,173,71,0.45);flex-shrink:0;">${esc(p.initials)}</span>`;
}

function renderTickets() {
  if (!document.getElementById("tickets-list")) return;
  const s = state.store;
  const statusFilter = document.getElementById("ticket-filter-status").value;
  const q = document.getElementById("ticket-search").value.trim().toLowerCase();
  const filtered = s.tickets.filter((t) => {
    if (statusFilter !== "todos" && t.status !== statusFilter) return false;
    const p = getTicketProfile(t);
    if (q && !(`${t.id} ${p.nombre} ${p.usuario} ${p.correo} ${t.category}`).toLowerCase().includes(q)) return false;
    return true;
  });

  document.getElementById("tickets-list").innerHTML = filtered.length
    ? filtered.map((t) => {
        const p = getTicketProfile(t);
        return `
      <div class="list-item clickable ${t.id === state.selectedTicketId ? "selected" : ""}" onclick="selectTicket('${esc(t.id)}')">
        <div class="item-top" style="gap:8px;align-items:center;">
          <div style="display:flex;align-items:center;gap:8px;min-width:0;">
            ${renderAvatarChip(p, 26)}
            <span class="item-title" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${esc(t.id)} · ${esc(p.nombre)}</span>
          </div>
          <span class="chip ${t.status === "abierto" ? "amber" : t.status === "cerrado" ? "crimson" : "green"}">${esc(t.status.replace("_", " "))}</span>
        </div>
        <div class="item-sub">@${esc(p.usuario)}${p.correo ? ` · ${esc(p.correo)}` : ""}</div>
        <div class="item-sub">${esc(t.category)} · ${fmtTime(t.updated_at)}</div>
      </div>`;
      }).join("")
    : `<div class="list-item"><div class="item-sub">Sin tickets para mostrar.</div></div>`;

  const active = s.tickets.find((t) => t.id === state.selectedTicketId);
  document.getElementById("ticket-empty").classList.toggle("hidden", Boolean(active));
  document.getElementById("ticket-active-view").classList.toggle("hidden", !active);
  if (!active) return;

  const ap = getTicketProfile(active);
  document.getElementById("detail-ticket-id").textContent = active.id;
  document.getElementById("detail-ticket-priority").textContent = active.priority;
  document.getElementById("detail-ticket-meta").innerHTML = `<span style="display:inline-flex;align-items:center;gap:8px;vertical-align:middle;">${renderAvatarChip(ap, 24)} <strong>${esc(ap.nombre)}</strong> <span>@${esc(ap.usuario)}</span>${ap.correo ? ` · <span>${esc(ap.correo)}</span>` : ""} · <span>${esc(active.category)}</span></span>`;
  document.getElementById("detail-ticket-status").value = active.status;
  const msgs = document.getElementById("detail-ticket-messages");
  msgs.innerHTML = (active.messages || []).map((m) => `
    <div class="bubble ${m.sender === "staff" ? "staff" : "player"}">
      <div class="bubble-head">${esc(m.author)} ${m.rank ? `· ${esc(m.rank)}` : ""} · ${fmtTime(m.ts)}</div>
      <div>${esc(m.text)}</div>
    </div>
  `).join("");
  msgs.scrollTop = msgs.scrollHeight;

  document.getElementById("quick-replies-bar").innerHTML = (s.quick_replies || [])
    .map((qr, i) => `<button type="button" class="btn btn-glass btn-sm" onclick="useQuickReply(${i})">${esc(qr.label)}</button>`)
    .join("");
}

function renderCommunity() {
  const liveData = state.live?.live;
  const players = liveData?.online_players || [];
  document.getElementById("online-count-chip").textContent = players.length;
  document.getElementById("online-players-list").innerHTML = players.length
    ? players.map((p) => `
      <div class="list-item">
        <div class="item-top"><span class="item-title">${esc(p.name)}</span><span class="chip green">${esc(p.status || "En línea")}</span></div>
        <div class="item-sub">ID: ${esc(p.id)} · Nv. ${p.level || 0}</div>
      </div>
    `).join("")
    : `<div class="list-item"><div class="item-sub">No hay jugadores en línea conectados al servidor.</div></div>`;

  const profiles = liveData?.recent_profiles || [];
  document.getElementById("profiles-count-chip").textContent = profiles.length;
  document.getElementById("recent-profiles-list").innerHTML = profiles.length
    ? profiles.map((pr) => `
      <div class="list-item">
        <div class="item-top"><span class="item-title">${esc(pr.nombre || "Conductor")}</span><span class="chip">Nv. ${pr.nivel || 0}</span></div>
        <div class="item-sub">Discord: ${esc(pr.discord_usuario || "—")} · Última actividad: ${fmtTime(pr.actualizado_en)}</div>
      </div>
    `).join("")
    : `<div class="list-item"><div class="item-sub">Sin perfiles recientes desde Supabase.</div></div>`;

  const hist = liveData?.global_chat_history || [];
  document.getElementById("global-chat-feed").innerHTML = hist.length
    ? hist.map((m) => `
      <div class="list-item">
        <div class="item-top"><span class="item-title ${m.is_staff ? "amber-text" : ""}">${esc(m.from_name)}</span><span class="item-sub">${fmtTime(m.ts)}</span></div>
        <div class="item-sub">${esc(m.text)}</div>
      </div>
    `).join("")
    : `<div class="list-item"><div class="item-sub">Sin mensajes recientes.</div></div>`;

  const rooms = liveData?.rooms || [];
  document.getElementById("community-rooms-list").innerHTML = rooms.length
    ? rooms.map((r) => `
      <div class="list-item">
        <div class="item-top">
          <span class="item-title">${esc(r.name)} <span class="chip amber">${esc(r.code)}</span></span>
          <button class="btn btn-crimson btn-sm" onclick="closeRoom('${esc(r.code)}')">Cerrar</button>
        </div>
        <div class="item-sub">Host: ${esc(r.host_name)} · ${r.players}/${r.max_players} jugadores</div>
      </div>
    `).join("")
    : `<div class="list-item"><div class="item-sub">No hay salas activas.</div></div>`;
}

function renderStaff() {
  const s = state.store;
  const isOwner = Boolean(state.user.is_owner);

  document.getElementById("staff-list").innerHTML = s.staff.map((m) => {
    const rk = getRank(m.rank_id);
    const canManage = !m.is_owner && (isOwner || m.rank_id !== "administrador");
    return `
      <div class="list-item">
        <div class="item-top">
          <span class="item-title">${esc(m.name)} <span class="chip" style="border-color:${esc(rk.color)};color:${esc(rk.color)}">${esc(rk.name)}</span></span>
          <span class="chip ${m.status === "activo" ? "green" : "crimson"}">${esc(m.status)}</span>
        </div>
        <div class="item-sub">${esc(m.email)} · Último acceso: ${fmtTime(m.last_login_at)}</div>
        ${canManage ? `
          <div class="item-top" style="margin-top:4px;">
            <select class="input input-sm" style="max-width:160px;" onchange="changeRole('${esc(m.id)}', this.value)">
              ${isOwner ? `<option value="administrador" ${m.rank_id === "administrador" ? "selected" : ""}>Administrador</option>` : ""}
              <option value="moderador" ${m.rank_id === "moderador" ? "selected" : ""}>Moderador</option>
              <option value="ayudante" ${m.rank_id === "ayudante" ? "selected" : ""}>Ayudante</option>
            </select>
            <div class="item-actions">
              <button class="btn btn-glass btn-sm" onclick="resetStaffPw('${esc(m.id)}', '${esc(m.email)}')">Clave</button>
              <button class="btn btn-glass btn-sm" onclick="toggleStaff('${esc(m.id)}', '${m.status === "activo" ? "inactivo" : "activo"}')">${m.status === "activo" ? "Suspender" : "Activar"}</button>
              <button class="btn btn-crimson btn-sm" onclick="deleteStaff('${esc(m.id)}')">Eliminar</button>
            </div>
          </div>
        ` : `<div class="item-sub">${m.is_owner ? "Cuenta principal protegida." : "Solo el Fundador puede gestionar este rango."}</div>`}
      </div>
    `;
  }).join("");

  document.getElementById("ranks-lock-chip").textContent = isOwner ? "Editable" : "Solo lectura";
  const editableSections = ["dashboard", "anuncios", "tickets", "comunidad", "staff"];
  document.getElementById("ranks-list").innerHTML = s.ranks.map((rk) => `
    <div class="list-item">
      <div class="item-top">
        <span class="item-title" style="color:${esc(rk.color)}">${esc(rk.name)}</span>
        <span class="chip">Nivel ${rk.level}</span>
      </div>
      <div class="item-sub">${esc(rk.description)}</div>
      <div class="perm-grid">
        ${(rk.id === "fundador" ? Object.keys(SECTION_LABELS) : editableSections).map((sec) => {
          const on = rk.permissions.includes(sec);
          const locked = !isOwner || rk.id === "fundador" || sec === "dashboard";
          return `<button type="button" class="perm-toggle ${on ? "on" : ""}" ${locked ? "disabled" : `onclick="toggleRankPerm('${esc(rk.id)}','${sec}')"`}>${on ? "✓ " : ""}${esc(SECTION_LABELS[sec])}</button>`;
        }).join("")}
      </div>
    </div>
  `).join("");
}

function renderSettings() {
  document.getElementById("set-server-url").value = state.store.settings.server_url || "";
  document.getElementById("set-admin-key").value = state.store.settings.admin_api_key || "";
  document.getElementById("set-discord-ann").value = state.store.settings.discord_announcements_webhook || "";
  document.getElementById("set-discord-support").value = state.store.settings.discord_support_webhook || "";
  document.getElementById("set-discord-logs").value = state.store.settings.discord_logs_webhook || "";
}

// ── Notificaciones web en vivo para nuevos tickets y respuestas de jugadores ──
const _notifState = {
  initialized: false,
  knownIds: new Set(),
  knownMsgCounts: new Map(),
  enabled: localStorage.getItem("panteradmin_notif_enabled") === "1",
  soundEnabled: localStorage.getItem("panteradmin_notif_sound") !== "0",
};

function updateNotifButton() {
  const btn = document.getElementById("btn-toggle-notif");
  if (btn) {
    const supported = typeof window !== "undefined" && "Notification" in window;
    if (!supported) {
      btn.textContent = "🔔 Solo en app";
    } else {
      const granted = Notification.permission === "granted" && _notifState.enabled;
      btn.textContent = granted ? "🔔 Alertas ON" : "🔔 Activar alertas";
      btn.classList.toggle("btn-amber", granted);
    }
  }
  const sBtn = document.getElementById("btn-toggle-notif-sound");
  if (sBtn) {
    sBtn.textContent = _notifState.soundEnabled ? "🔊 Sonido ON" : "🔇 Sonido OFF";
    sBtn.classList.toggle("btn-amber", _notifState.soundEnabled);
  }
}

function playTicketChime() {
  if (!_notifState.soundEnabled) return;
  try {
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
    const now = ctx.currentTime;
    [587.33, 880].forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = "sine";
      osc.frequency.setValueAtTime(freq, now + idx * 0.11);
      gain.gain.setValueAtTime(0.001, now + idx * 0.11);
      gain.gain.exponentialRampToValueAtTime(0.14, now + idx * 0.11 + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.001, now + idx * 0.11 + 0.28);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now + idx * 0.11);
      osc.stop(now + idx * 0.11 + 0.3);
    });
  } catch {}
}

function notifyTicket(title, body, ticketId, iconUrl) {
  playTicketChime();
  toast(`${title} — ${body}`, "info");
  if (typeof window !== "undefined" && "Notification" in window && Notification.permission === "granted" && _notifState.enabled) {
    try {
      const n = new Notification(title, {
        body,
        icon: iconUrl || undefined,
        tag: `ticket-${ticketId}`,
      });
      n.onclick = () => {
        window.focus();
        state.selectedTicketId = ticketId;
        switchView("tickets");
        renderTickets();
        n.close();
      };
    } catch {}
  }
}

function checkNewTicketNotifications(tickets) {
  if (!Array.isArray(tickets)) return;
  if (!_notifState.initialized) {
    for (const t of tickets) {
      _notifState.knownIds.add(t.id);
      _notifState.knownMsgCounts.set(t.id, (t.messages || []).filter((m) => m.sender === "player").length);
    }
    _notifState.initialized = true;
    return;
  }
  for (const t of tickets) {
    const p = getTicketProfile(t);
    const playerMsgs = (t.messages || []).filter((m) => m.sender === "player");
    const prevCount = _notifState.knownMsgCounts.get(t.id) || 0;
    if (!_notifState.knownIds.has(t.id)) {
      _notifState.knownIds.add(t.id);
      _notifState.knownMsgCounts.set(t.id, playerMsgs.length);
      const preview = playerMsgs.length ? playerMsgs[playerMsgs.length - 1].text : t.category;
      notifyTicket(`Nuevo ticket · ${t.id}`, `${p.nombre} (@${p.usuario}): ${String(preview).slice(0, 90)}`, t.id, p.iconoUrl);
    } else if (playerMsgs.length > prevCount) {
      _notifState.knownMsgCounts.set(t.id, playerMsgs.length);
      const last = playerMsgs[playerMsgs.length - 1];
      notifyTicket(`Mensaje en ${t.id}`, `${p.nombre} (@${p.usuario}): ${String(last.text || "").slice(0, 90)}`, t.id, p.iconoUrl);
    }
  }
}

async function enterApp() {
  document.getElementById("auth-screen").classList.add("hidden");
  document.getElementById("app-shell").classList.remove("hidden");
  const notifBtn = document.getElementById("btn-toggle-notif");
  if (notifBtn && !notifBtn.dataset.bound) {
    notifBtn.dataset.bound = "1";
    notifBtn.addEventListener("click", async () => {
      if (typeof window === "undefined" || !("Notification" in window)) {
        toast("Tu navegador no soporta notificaciones nativas.", "info");
        return;
      }
      if (Notification.permission === "granted") {
        _notifState.enabled = !_notifState.enabled;
        localStorage.setItem("panteradmin_notif_enabled", _notifState.enabled ? "1" : "0");
        updateNotifButton();
        toast(_notifState.enabled ? "Notificaciones de tickets activadas." : "Notificaciones silenciadas.", "info");
        return;
      }
      const perm = await Notification.requestPermission();
      _notifState.enabled = perm === "granted";
      localStorage.setItem("panteradmin_notif_enabled", _notifState.enabled ? "1" : "0");
      updateNotifButton();
      if (_notifState.enabled) {
        playTicketChime();
        toast("¡Notificaciones activadas! Te avisaremos al llegar un reporte.", "success");
      } else {
        toast("Permiso de notificaciones denegado en el navegador.", "error");
      }
    });
  }
  const soundBtn = document.getElementById("btn-toggle-notif-sound");
  if (soundBtn && !soundBtn.dataset.bound) {
    soundBtn.dataset.bound = "1";
    soundBtn.addEventListener("click", () => {
      _notifState.soundEnabled = !_notifState.soundEnabled;
      localStorage.setItem("panteradmin_notif_sound", _notifState.soundEnabled ? "1" : "0");
      updateNotifButton();
      if (_notifState.soundEnabled) playTicketChime();
    });
  }
  const testBtn = document.getElementById("btn-test-notif");
  if (testBtn && !testBtn.dataset.bound) {
    testBtn.dataset.bound = "1";
    testBtn.addEventListener("click", () => {
      notifyTicket("Prueba de alerta · PanterAdmin", "Así se verán los nuevos tickets del juego.", "TEST", "");
    });
  }
  updateNotifButton();
  await refreshBootstrap();
  switchView("dashboard");
  await syncLive(false);
  if (state.syncTimer) clearInterval(state.syncTimer);
  state.syncTimer = setInterval(() => syncLive(false), 10000);
}

async function refreshBootstrap() {
  const data = await api("/api/bootstrap");
  state.user = data.user;
  state.store = data.store;
  state.studioStaff = data.studio_staff || [];
  if (!state.selectedTicketId && state.store.tickets.length) {
    state.selectedTicketId = state.store.tickets[0].id;
  }
  checkNewTicketNotifications(state.store.tickets);
  renderAll();
}

async function syncLive(manual = false) {
  try {
    state.live = await api("/api/live");
    if (state.live?.live?.studio_staff) {
      state.studioStaff = state.live.live.studio_staff;
    }
    if (state.live.synced_tickets > 0) await refreshBootstrap();
    else renderAll();
    if (manual) toast(state.live.admin_connected ? "Sincronizado con el servidor." : "Sin conexión admin; modo local.", state.live.admin_connected ? "success" : "info");
  } catch (err) {
    if (manual) toast(err.message, "error");
  }
}

// ── Acciones globales ──
window.selectTicket = (id) => { state.selectedTicketId = id; renderTickets(); };
window.useQuickReply = (i) => {
  const qr = state.store.quick_replies[i];
  if (qr) document.getElementById("ticket-reply-input").value = qr.text;
};
window.toggleAnn = async (id, active) => {
  await api(`/api/announcements/${encodeURIComponent(id)}`, { method: "PATCH", body: { active } });
  await refreshBootstrap();
};
window.deleteAnn = async (id) => {
  await api(`/api/announcements/${encodeURIComponent(id)}`, { method: "DELETE" });
  await refreshBootstrap();
  toast("Anuncio eliminado.");
};
window.changeRole = async (id, rank_id) => {
  try {
    await api(`/api/staff/${encodeURIComponent(id)}`, { method: "PATCH", body: { rank_id } });
    await refreshBootstrap();
    toast("Rol actualizado.", "success");
  } catch (err) { toast(err.message, "error"); }
};
window.toggleStaff = async (id, status) => {
  try {
    await api(`/api/staff/${encodeURIComponent(id)}`, { method: "PATCH", body: { status } });
    await refreshBootstrap();
    toast(`Usuario ${status === "activo" ? "activado" : "suspendido"}.`);
  } catch (err) { toast(err.message, "error"); }
};
window.deleteStaff = async (id) => {
  try {
    await api(`/api/staff/${encodeURIComponent(id)}`, { method: "DELETE" });
    await refreshBootstrap();
    toast("Usuario eliminado.");
  } catch (err) { toast(err.message, "error"); }
};
window.resetStaffPw = (id, email) => {
  openModal("Cambiar Contraseña de Staff", `
    <form id="modal-reset-pw" class="stack-form">
      <div class="item-sub">Usuario: <strong>${esc(email)}</strong></div>
      <div class="field"><label>Nueva contraseña (mínimo 8 caracteres)</label><input type="password" class="input" id="mrp-pw" minlength="8" required /></div>
      <button class="btn btn-amber full" type="submit">Actualizar Contraseña</button>
    </form>
  `);
  document.getElementById("modal-reset-pw").addEventListener("submit", async (e) => {
    e.preventDefault();
    try {
      await api(`/api/staff/${encodeURIComponent(id)}`, { method: "PATCH", body: { new_password: document.getElementById("mrp-pw").value } });
      closeModal();
      toast("Contraseña actualizada.", "success");
    } catch (err) { toast(err.message, "error"); }
  });
};
window.toggleRankPerm = async (rankId, sec) => {
  const rk = state.store.ranks.find((r) => r.id === rankId);
  if (!rk) return;
  const next = rk.permissions.includes(sec) ? rk.permissions.filter((p) => p !== sec) : [...rk.permissions, sec];
  try {
    await api(`/api/ranks/${encodeURIComponent(rankId)}`, { method: "PATCH", body: { permissions: next } });
    await refreshBootstrap();
    toast(`Permisos de ${rk.name} actualizados.`, "success");
  } catch (err) { toast(err.message, "error"); }
};
window.closeRoom = async (code) => {
  try {
    await api(`/api/rooms/${encodeURIComponent(code)}/close`, { method: "POST" });
    toast(`Sala ${code} cerrada.`, "success");
    syncLive();
  } catch (err) { toast(err.message, "error"); }
};

function bindEvents() {
  // Configuración inicial del Fundador
  document.getElementById("form-owner-setup").addEventListener("submit", async (e) => {
    e.preventDefault();
    const errEl = document.getElementById("setup-error");
    errEl.classList.add("hidden");
    const pw = document.getElementById("setup-password").value;
    const confirm = document.getElementById("setup-password-confirm").value;
    if (pw !== confirm) {
      errEl.textContent = "Las contraseñas no coinciden.";
      errEl.classList.remove("hidden");
      return;
    }
    try {
      await api("/api/auth/setup-owner", {
        method: "POST",
        body: {
          name: document.getElementById("setup-name").value,
          email: document.getElementById("setup-email").value,
          password: pw,
        },
      });
      await enterApp();
    } catch (err) {
      errEl.textContent = err.message;
      errEl.classList.remove("hidden");
    }
  });

  // Login normal
  document.getElementById("form-login").addEventListener("submit", async (e) => {
    e.preventDefault();
    const errEl = document.getElementById("login-error");
    errEl.classList.add("hidden");
    try {
      await api("/api/auth/login", {
        method: "POST",
        body: {
          email: document.getElementById("login-email").value,
          password: document.getElementById("login-password").value,
        },
      });
      e.target.reset();
      await enterApp();
    } catch (err) {
      errEl.textContent = err.message;
      errEl.classList.remove("hidden");
    }
  });

  document.getElementById("btn-logout").addEventListener("click", async () => {
    await api("/api/auth/logout", { method: "POST" }).catch(() => {});
    state.user = null;
    state.store = null;
    showAuthScreen(false);
  });

  document.getElementById("btn-change-my-pw").addEventListener("click", () => {
    openModal("Cambiar Mi Contraseña", `
      <form id="modal-my-pw" class="stack-form">
        <div class="field"><label>Contraseña actual</label><input type="password" class="input" id="mcp-old" required /></div>
        <div class="field"><label>Nueva contraseña (mínimo 8 caracteres)</label><input type="password" class="input" id="mcp-new" minlength="8" required /></div>
        <button class="btn btn-amber full" type="submit">Guardar Nueva Clave</button>
      </form>
    `);
    document.getElementById("modal-my-pw").addEventListener("submit", async (e) => {
      e.preventDefault();
      try {
        await api("/api/auth/change-password", {
          method: "POST",
          body: {
            current_password: document.getElementById("mcp-old").value,
            new_password: document.getElementById("mcp-new").value,
          },
        });
        closeModal();
        toast("Contraseña actualizada.", "success");
      } catch (err) { toast(err.message, "error"); }
    });
  });

  document.querySelectorAll(".nav-item").forEach((b) => {
    b.addEventListener("click", () => switchView(b.dataset.view));
  });
  document.querySelectorAll("[data-cam]").forEach((b) => {
    b.addEventListener("click", () => state.studio3d && state.studio3d.setPreset(b.dataset.cam));
  });
  document.getElementById("insp-close").addEventListener("click", () => {
    if (state.studio3d) state.studio3d.setSelected(null);
    showStudioInspector(null);
  });
  document.getElementById("insp-go-tickets").addEventListener("click", () => switchView("tickets"));
  document.getElementById("btn-sync-now").addEventListener("click", () => syncLive(true));
  document.getElementById("modal-close").addEventListener("click", closeModal);
  document.getElementById("modal-backdrop").addEventListener("click", (e) => {
    if (e.target.id === "modal-backdrop") closeModal();
  });

  document.getElementById("form-announcement").addEventListener("submit", async (e) => {
    e.preventDefault();
    try {
      const res = await api("/api/announcements", {
        method: "POST",
        body: {
          title: document.getElementById("ann-title").value,
          message: document.getElementById("ann-message").value,
          kind: document.getElementById("ann-kind").value,
          priority: document.getElementById("ann-priority").value,
          duration_sec: Number(document.getElementById("ann-duration").value || 15),
          push_live: document.getElementById("ann-push-live").checked,
        },
      });
      e.target.reset();
      await refreshBootstrap();
      toast(res.announcement.sent_to_server ? "Anuncio enviado en vivo." : "Anuncio guardado localmente.", "success");
    } catch (err) { toast(err.message, "error"); }
  });

  document.getElementById("ticket-filter-status")?.addEventListener("change", renderTickets);
  document.getElementById("ticket-search")?.addEventListener("input", renderTickets);
  document.getElementById("detail-ticket-status")?.addEventListener("change", async (e) => {
    if (!state.selectedTicketId) return;
    await api(`/api/tickets/${encodeURIComponent(state.selectedTicketId)}`, { method: "PATCH", body: { status: e.target.value } });
    await refreshBootstrap();
  });
  document.getElementById("btn-close-ticket")?.addEventListener("click", async () => {
    if (!state.selectedTicketId) return;
    await api(`/api/tickets/${encodeURIComponent(state.selectedTicketId)}`, { method: "PATCH", body: { status: "cerrado" } });
    await refreshBootstrap();
    toast("Ticket cerrado.");
  });
  document.getElementById("form-ticket-reply")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    if (!state.selectedTicketId) return;
    const inp = document.getElementById("ticket-reply-input");
    const res = await api(`/api/tickets/${encodeURIComponent(state.selectedTicketId)}/reply`, { method: "POST", body: { message: inp.value } });
    inp.value = "";
    await refreshBootstrap();
    toast(res.pushed ? "Respuesta enviada en vivo." : "Respuesta guardada.", "success");
  });
  document.getElementById("btn-new-ticket")?.addEventListener("click", () => {
    openModal("Nuevo Ticket", `
      <form id="modal-ticket-form" class="stack-form">
        <div class="field"><label>Jugador</label><input class="input" id="mt-player" required /></div>
        <div class="field"><label>Categoría</label><input class="input" id="mt-cat" value="ASISTENCIA GENERAL" required /></div>
        <div class="field"><label>Mensaje</label><textarea class="input textarea" id="mt-msg" required></textarea></div>
        <button class="btn btn-amber full" type="submit">Crear Ticket</button>
      </form>
    `);
    document.getElementById("modal-ticket-form").addEventListener("submit", async (e) => {
      e.preventDefault();
      const res = await api("/api/tickets", {
        method: "POST",
        body: {
          player_name: document.getElementById("mt-player").value,
          category: document.getElementById("mt-cat").value,
          message: document.getElementById("mt-msg").value,
        },
      });
      state.selectedTicketId = res.ticket.id;
      closeModal();
      await refreshBootstrap();
    });
  });

  // Crear usuario de staff
  document.getElementById("btn-add-staff").addEventListener("click", () => {
    const isOwner = Boolean(state.user.is_owner);
    openModal("Crear Usuario de Staff", `
      <form id="modal-staff-form" class="stack-form">
        <div class="field"><label>Nombre</label><input class="input" id="ms-name" required placeholder="Ej: Carlos M." /></div>
        <div class="field"><label>Correo electrónico</label><input type="email" class="input" id="ms-email" required placeholder="carlos@gmail.com" /></div>
        <div class="field"><label>Contraseña inicial (mínimo 8 caracteres)</label><input type="password" class="input" id="ms-pw" minlength="8" required /></div>
        <div class="field">
          <label>Rol y apartado de acceso</label>
          <select class="input" id="ms-rank">
            ${isOwner ? `<option value="administrador">Administrador (casi todo)</option>` : ""}
            <option value="moderador">Moderador (Tickets + Comunidad)</option>
            <option value="ayudante">Ayudante (Tickets)</option>
          </select>
        </div>
        <button class="btn btn-amber full" type="submit">Crear Usuario</button>
      </form>
    `);
    document.getElementById("modal-staff-form").addEventListener("submit", async (e) => {
      e.preventDefault();
      try {
        await api("/api/staff", {
          method: "POST",
          body: {
            name: document.getElementById("ms-name").value,
            email: document.getElementById("ms-email").value,
            password: document.getElementById("ms-pw").value,
            rank_id: document.getElementById("ms-rank").value,
          },
        });
        closeModal();
        await refreshBootstrap();
        toast("Usuario de staff creado.", "success");
      } catch (err) { toast(err.message, "error"); }
    });
  });

  document.getElementById("form-community-chat").addEventListener("submit", async (e) => {
    e.preventDefault();
    const inp = document.getElementById("community-chat-input");
    const res = await api("/api/chat/broadcast", { method: "POST", body: { text: inp.value } });
    inp.value = "";
    await refreshBootstrap();
    toast(res.pushed ? "Mensaje enviado al chat." : "Registrado localmente.", "success");
  });

  document.getElementById("form-mod-action").addEventListener("submit", async (e) => {
    e.preventDefault();
    await api("/api/logs", {
      method: "POST",
      body: {
        action: document.getElementById("mod-action-type").value,
        target: document.getElementById("mod-target").value,
        detail: document.getElementById("mod-detail").value,
      },
    });
    e.target.reset();
    await refreshBootstrap();
    toast("Sanción registrada.", "success");
  });

  document.querySelectorAll("[data-preset]").forEach((b) => {
    b.addEventListener("click", () => { document.getElementById("set-server-url").value = b.dataset.preset; });
  });
  document.getElementById("form-settings").addEventListener("submit", async (e) => {
    e.preventDefault();
    await api("/api/settings", {
      method: "PUT",
      body: {
        server_url: document.getElementById("set-server-url").value,
        admin_api_key: document.getElementById("set-admin-key").value,
      },
    });
    await refreshBootstrap();
    await syncLive(true);
  });

  document.getElementById("form-discord-settings").addEventListener("submit", async (e) => {
    e.preventDefault();
    try {
      await api("/api/settings", {
        method: "PUT",
        body: {
          discord_announcements_webhook: document.getElementById("set-discord-ann").value,
          discord_support_webhook: document.getElementById("set-discord-support").value,
          discord_logs_webhook: document.getElementById("set-discord-logs").value,
        },
      });
      await refreshBootstrap();
      toast("Webhooks de Discord guardados.", "success");
    } catch (err) { toast(err.message, "error"); }
  });

  document.getElementById("btn-test-discord").addEventListener("click", async () => {
    try {
      const res = await api("/api/discord/test", { method: "POST", body: { target: "announcements" } });
      toast(`Prueba enviada a Discord (${res.via}).`, "success");
    } catch (err) { toast(err.message, "error"); }
  });
}

(async function init() {
  bindEvents();
  const auth = await api("/api/auth/state");
  if (auth.authenticated) {
    await enterApp();
  } else {
    showAuthScreen(auth.needs_owner_setup, auth.owner_email);
  }
})();
