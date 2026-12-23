(function () {
  let webData = null;

  async function loadWebAdminData() {
    try {
      webData = await api("/api/web/overview");
      renderPlayers();
      renderBetaAndRedeems();
      renderWebTickets();
      renderWebStaff();
      renderWebConfig();
      renderMedia();
    } catch (err) {
      toast(err.message || "Error cargando datos web", "error");
    }
  }

  function renderPlayers() {
    const list = document.getElementById("web-players-list");
    if (!list || !webData) return;
    const q = (document.getElementById("web-player-search")?.value || "").trim().toLowerCase();
    const rows = (webData.perfiles || []).filter((p) => {
      if (!q) return true;
      return `${p.nombre || ""} ${p.correo || ""} ${p.discord_usuario || ""} ${p.id || ""}`.toLowerCase().includes(q);
    }).slice(0, 60);

    if (!rows.length) {
      list.innerHTML = '<div class="empty-state">Sin jugadores que coincidan.</div>';
      return;
    }
    list.innerHTML = rows.map((p) => {
      const vehCount = p.vehiculos_comprados && typeof p.vehiculos_comprados === "object" ? Object.keys(p.vehiculos_comprados).length : 0;
      const mapCount = Array.isArray(p.mapas_comprados) ? p.mapas_comprados.length : 0;
      return `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(p.nombre || "Sin nombre")} ${p.pase_elite_activo ? '<span class="chip amber">Élite</span>' : ""}</strong>
          <span class="muted-text">${esc(p.correo || p.discord_usuario || p.id)} • Rol: <b>${esc(p.role || "usuario")}</b> • Nv.${Number(p.nivel || 0)} • 🪙 ${Number(p.monedas || 0)} • 💎 ${Number(p.esmeraldas || 0)} • 🚛 ${vehCount} • 🗺 ${mapCount}</span>
        </div>
        <div class="list-item-actions">
          <button class="btn btn-amber btn-sm" data-edit-player="${esc(p.id)}">Inventario / Editar</button>
          <button class="btn btn-crimson btn-sm" data-del-player="${esc(p.id)}">×</button>
        </div>
      </div>
    `;
    }).join("");

    list.querySelectorAll("[data-edit-player]").forEach((btn) => {
      btn.addEventListener("click", () => openEditPlayer(btn.dataset.editPlayer));
    });
    list.querySelectorAll("[data-del-player]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        if (!confirm("¿Eliminar este perfil web?")) return;
        await api(`/api/web/player/${encodeURIComponent(btn.dataset.delPlayer)}`, { method: "DELETE" });
        toast("Perfil eliminado", "success");
        loadWebAdminData();
      });
    });
  }

  function openEditPlayer(id) {
    const p = (webData?.perfiles || []).find((x) => String(x.id) === String(id));
    if (!p) return;

    const vehicles = { ...(p.vehiculos_comprados && typeof p.vehiculos_comprados === "object" ? p.vehiculos_comprados : {}) };
    const maps = Array.isArray(p.mapas_comprados) ? [...p.mapas_comprados] : [];
    const licenses = { ...(p.licencias && typeof p.licencias === "object" ? p.licencias : {}) };
    const webExtra = { ...(p.web_data && typeof p.web_data === "object" ? p.web_data : {}) };
    if (!Array.isArray(webExtra.items)) webExtra.items = [];

    const licenseKeys = [
      ["automovil", "Automóvil"],
      ["camion", "Camión"],
      ["carga_delicada", "Carga Delicada"],
      ["carga_sobredimensionada", "Sobredimensionada"],
      ["c1", "C1"],
      ["c2", "C2"],
      ["c3", "C3"],
    ];

    openModal(`Jugador e Inventario: ${p.nombre || p.id}`, `
      <form id="form-edit-web-player" class="stack-form" style="max-height:75vh;overflow-y:auto;padding-right:4px;">
        <div class="form-row">
          <div class="field" style="flex:1;"><label>Nombre</label><input class="input" id="ep-nombre" value="${esc(p.nombre || "")}" /></div>
          <div class="field" style="flex:1;"><label>Rol</label><input class="input" id="ep-role" value="${esc(p.role || "usuario")}" /></div>
        </div>

        <div class="form-row">
          <div class="field" style="flex:1;">
            <label>Monedas (🪙)</label>
            <input type="number" class="input" id="ep-monedas" value="${Number(p.monedas || 0)}" />
            <div style="display:flex;gap:4px;margin-top:4px;flex-wrap:wrap;">
              <button type="button" class="btn btn-glass btn-sm" data-add-coin="10000">+10k</button>
              <button type="button" class="btn btn-glass btn-sm" data-add-coin="50000">+50k</button>
              <button type="button" class="btn btn-crimson btn-sm" data-add-coin="-10000">-10k</button>
            </div>
          </div>
          <div class="field" style="flex:1;">
            <label>Esmeraldas (💎)</label>
            <input type="number" class="input" id="ep-esmeraldas" value="${Number(p.esmeraldas || 0)}" />
            <div style="display:flex;gap:4px;margin-top:4px;flex-wrap:wrap;">
              <button type="button" class="btn btn-glass btn-sm" data-add-gem="10">+10</button>
              <button type="button" class="btn btn-glass btn-sm" data-add-gem="50">+50</button>
              <button type="button" class="btn btn-crimson btn-sm" data-add-gem="-10">-10</button>
            </div>
          </div>
        </div>

        <div class="form-row">
          <div class="field" style="flex:1;"><label>Nivel</label><input type="number" class="input" id="ep-nivel" value="${Number(p.nivel || 0)}" /></div>
          <div class="field" style="flex:1;"><label>Experiencia</label><input type="number" class="input" id="ep-exp" value="${Number(p.experiencia || 0)}" /></div>
          <div class="field" style="flex:1;"><label>Beta Tester</label>
            <select class="input" id="ep-beta">
              <option value="" ${!p.beta_tester_status ? "selected" : ""}>Ninguno</option>
              <option value="pendiente" ${p.beta_tester_status === "pendiente" ? "selected" : ""}>Pendiente</option>
              <option value="aprobado" ${p.beta_tester_status === "aprobado" ? "selected" : ""}>Aprobado</option>
              <option value="rechazado" ${p.beta_tester_status === "rechazado" ? "selected" : ""}>Rechazado</option>
            </select>
          </div>
        </div>

        <label style="display:flex;align-items:center;gap:8px;cursor:pointer;">
          <input type="checkbox" id="ep-elite" ${p.pase_elite_activo ? "checked" : ""} />
          <span>Pase Élite Activo</span>
        </label>

        <div class="field">
          <label>Licencias</label>
          <div style="display:flex;flex-wrap:wrap;gap:10px;">
            ${licenseKeys.map(([k, lbl]) => `
              <label style="display:flex;align-items:center;gap:5px;font-size:0.85rem;">
                <input type="checkbox" data-ep-lic="${k}" ${licenses[k] ? "checked" : ""} /> ${lbl}
              </label>
            `).join("")}
          </div>
        </div>

        <div class="field">
          <label>Vehículos Comprados</label>
          <div id="ep-veh-tags" style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:6px;"></div>
          <div style="display:flex;gap:6px;">
            <input class="input" id="ep-veh-new" placeholder="ID de vehículo (ej. kenworth_t800)" />
            <button type="button" class="btn btn-glass btn-sm" id="ep-veh-add">+ Agregar</button>
          </div>
        </div>

        <div class="field">
          <label>Mapas Comprados</label>
          <div id="ep-map-tags" style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:6px;"></div>
          <div style="display:flex;gap:6px;">
            <input class="input" id="ep-map-new" placeholder="ID de mapa (ej. medellin)" />
            <button type="button" class="btn btn-glass btn-sm" id="ep-map-add">+ Agregar</button>
          </div>
        </div>

        <div class="field">
          <label>Items / Accesorios (web_data.items)</label>
          <div id="ep-item-tags" style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:6px;"></div>
          <div style="display:flex;gap:6px;">
            <input class="input" id="ep-item-new" placeholder="ID de item (ej. Chaqueta_Maleta_Pantera)" />
            <button type="button" class="btn btn-glass btn-sm" id="ep-item-add">+ Agregar</button>
          </div>
        </div>

        <button type="submit" class="btn btn-amber">Guardar Todo el Perfil</button>
      </form>
    `);

    function renderTags() {
      const vehEl = document.getElementById("ep-veh-tags");
      const mapEl = document.getElementById("ep-map-tags");
      const itemEl = document.getElementById("ep-item-tags");
      vehEl.innerHTML = Object.keys(vehicles).length
        ? Object.keys(vehicles).map((v) => `<span class="chip">${esc(v)} <button type="button" data-rm-veh="${esc(v)}" style="background:none;border:0;color:#fff;cursor:pointer;margin-left:4px;">×</button></span>`).join("")
        : '<span class="muted-text">Sin vehículos</span>';
      mapEl.innerHTML = maps.length
        ? maps.map((m, i) => `<span class="chip">${esc(m)} <button type="button" data-rm-map="${i}" style="background:none;border:0;color:#fff;cursor:pointer;margin-left:4px;">×</button></span>`).join("")
        : '<span class="muted-text">Sin mapas</span>';
      itemEl.innerHTML = webExtra.items.length
        ? webExtra.items.map((it, i) => `<span class="chip amber">${esc(typeof it === "string" ? it : (it.id || it.nombre || JSON.stringify(it)))} <button type="button" data-rm-item="${i}" style="background:none;border:0;color:#fff;cursor:pointer;margin-left:4px;">×</button></span>`).join("")
        : '<span class="muted-text">Sin items extra</span>';

      vehEl.querySelectorAll("[data-rm-veh]").forEach((b) => b.addEventListener("click", () => { delete vehicles[b.dataset.rmVeh]; renderTags(); }));
      mapEl.querySelectorAll("[data-rm-map]").forEach((b) => b.addEventListener("click", () => { maps.splice(Number(b.dataset.rmMap), 1); renderTags(); }));
      itemEl.querySelectorAll("[data-rm-item]").forEach((b) => b.addEventListener("click", () => { webExtra.items.splice(Number(b.dataset.rmItem), 1); renderTags(); }));
    }
    renderTags();

    document.querySelectorAll("[data-add-coin]").forEach((b) => b.addEventListener("click", () => {
      const inp = document.getElementById("ep-monedas");
      inp.value = Math.max(0, Number(inp.value || 0) + Number(b.dataset.addCoin));
    }));
    document.querySelectorAll("[data-add-gem]").forEach((b) => b.addEventListener("click", () => {
      const inp = document.getElementById("ep-esmeraldas");
      inp.value = Math.max(0, Number(inp.value || 0) + Number(b.dataset.addGem));
    }));
    document.getElementById("ep-veh-add").addEventListener("click", () => {
      const val = document.getElementById("ep-veh-new").value.trim();
      if (!val) return;
      vehicles[val] = true;
      document.getElementById("ep-veh-new").value = "";
      renderTags();
    });
    document.getElementById("ep-map-add").addEventListener("click", () => {
      const val = document.getElementById("ep-map-new").value.trim();
      if (!val || maps.includes(val)) return;
      maps.push(val);
      document.getElementById("ep-map-new").value = "";
      renderTags();
    });
    document.getElementById("ep-item-add").addEventListener("click", () => {
      const val = document.getElementById("ep-item-new").value.trim();
      if (!val) return;
      webExtra.items.push(val);
      document.getElementById("ep-item-new").value = "";
      renderTags();
    });

    document.getElementById("form-edit-web-player").addEventListener("submit", async (e) => {
      e.preventDefault();
      document.querySelectorAll("[data-ep-lic]").forEach((chk) => {
        licenses[chk.dataset.epLic] = chk.checked;
      });
      await api(`/api/web/player/${encodeURIComponent(p.id)}`, {
        method: "PUT",
        body: {
          nombre: document.getElementById("ep-nombre").value,
          monedas: Number(document.getElementById("ep-monedas").value || 0),
          esmeraldas: Number(document.getElementById("ep-esmeraldas").value || 0),
          nivel: Number(document.getElementById("ep-nivel").value || 0),
          experiencia: Number(document.getElementById("ep-exp").value || 0),
          pase_elite_activo: document.getElementById("ep-elite").checked,
          role: document.getElementById("ep-role").value,
          beta_tester_status: document.getElementById("ep-beta").value,
          vehiculos_comprados: vehicles,
          mapas_comprados: maps,
          licencias: licenses,
          web_data: webExtra,
        },
      });
      closeModal();
      toast("Jugador e inventario actualizados", "success");
      loadWebAdminData();
    });
  }

  function renderBetaAndRedeems() {
    const betaEl = document.getElementById("web-beta-list");
    const redEl = document.getElementById("web-redeems-list");
    if (!betaEl || !redEl || !webData) return;

    const betas = (webData.perfiles || []).filter((p) => p.beta_tester_status);
    document.getElementById("web-beta-count").textContent = betas.length;
    betaEl.innerHTML = betas.length ? betas.slice(0, 20).map((b) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(b.nombre || b.correo || b.id)}</strong>
          <span class="muted-text">Estado: <b>${esc(b.beta_tester_status)}</b></span>
        </div>
        <div class="list-item-actions">
          <button class="btn btn-amber btn-sm" data-beta-ok="${esc(b.id)}">Aprobar</button>
          <button class="btn btn-crimson btn-sm" data-beta-no="${esc(b.id)}">Rechazar</button>
        </div>
      </div>
    `).join("") : '<div class="empty-state">Sin solicitudes de Beta Tester.</div>';

    betaEl.querySelectorAll("[data-beta-ok]").forEach((b) => b.addEventListener("click", async () => {
      await api(`/api/web/player/${encodeURIComponent(b.dataset.betaOk)}`, { method: "PUT", body: { beta_tester_status: "aprobado" } });
      toast("Beta Tester aprobado", "success");
      loadWebAdminData();
    }));
    betaEl.querySelectorAll("[data-beta-no]").forEach((b) => b.addEventListener("click", async () => {
      await api(`/api/web/player/${encodeURIComponent(b.dataset.betaNo)}`, { method: "PUT", body: { beta_tester_status: "rechazado" } });
      toast("Beta Tester rechazado", "info");
      loadWebAdminData();
    }));

    const redeems = (webData.redenciones || []).slice(0, 15);
    redEl.innerHTML = redeems.length ? redeems.map((r) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(r.codigo || r.id)}</strong>
          <span class="muted-text">${esc(r.usuario || r.uid || "")} • ${fmtTime(r._creado_en || r.fecha)}</span>
        </div>
      </div>
    `).join("") : '<div class="empty-state">Sin redenciones registradas.</div>';
  }

  function renderWebTickets() {
    const el = document.getElementById("web-tickets-list");
    if (!el || !webData) return;
    const tickets = webData.tickets || [];
    document.getElementById("web-tickets-count").textContent = tickets.length;
    el.innerHTML = tickets.length ? tickets.slice(0, 40).map((t) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(t.asunto || t.titulo || "Ticket")} <span class="chip">${esc(t.estado || "abierto")}</span></strong>
          <span class="muted-text">${esc(t.usuarioNombre || t.correo || t.usuarioId || "")} • ${esc((t.mensaje || t.descripcion || "").slice(0, 90))}</span>
        </div>
        <div class="list-item-actions">
          <button class="btn btn-glass btn-sm" data-web-ticket="${esc(t.id)}">Responder</button>
          <button class="btn btn-crimson btn-sm" data-del-wt="${esc(t.id)}">×</button>
        </div>
      </div>
    `).join("") : '<div class="empty-state">No hay tickets web.</div>';

    el.querySelectorAll("[data-web-ticket]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const t = tickets.find((x) => x.id === btn.dataset.webTicket);
        if (!t) return;
        openModal(`Ticket Web: ${t.asunto || t.id}`, `
          <p class="muted-text" style="margin-bottom:10px;">${esc(t.mensaje || t.descripcion || "")}</p>
          <form id="form-reply-wt" class="stack-form">
            <div class="field"><label>Estado</label>
              <select class="input" id="wt-estado">
                <option value="abierto" ${t.estado === "abierto" ? "selected" : ""}>Abierto</option>
                <option value="en_proceso" ${t.estado === "en_proceso" ? "selected" : ""}>En proceso</option>
                <option value="resuelto" ${t.estado === "resuelto" ? "selected" : ""}>Resuelto</option>
                <option value="cerrado" ${t.estado === "cerrado" ? "selected" : ""}>Cerrado</option>
              </select>
            </div>
            <div class="field"><label>Respuesta del Staff</label>
              <textarea class="input" id="wt-resp" rows="4">${esc(t.respuestaStaff || "")}</textarea>
            </div>
            <button type="submit" class="btn btn-amber">Guardar Respuesta</button>
          </form>
        `);
        document.getElementById("form-reply-wt").addEventListener("submit", async (e) => {
          e.preventDefault();
          await api(`/api/web/ticket/${encodeURIComponent(t.id)}`, {
            method: "PUT",
            body: {
              estado: document.getElementById("wt-estado").value,
              respuestaStaff: document.getElementById("wt-resp").value,
            },
          });
          closeModal();
          toast("Ticket web actualizado", "success");
          loadWebAdminData();
        });
      });
    });

    el.querySelectorAll("[data-del-wt]").forEach((btn) => {
      btn.addEventListener("click", async () => {
        if (!confirm("¿Eliminar ticket web?")) return;
        await api(`/api/web/ticket/${encodeURIComponent(btn.dataset.delWt)}`, { method: "DELETE" });
        toast("Ticket eliminado", "success");
        loadWebAdminData();
      });
    });
  }

  function renderWebStaff() {
    const el = document.getElementById("web-staff-list");
    if (!el || !webData) return;
    const equipo = webData.equipo || [];
    el.innerHTML = equipo.length ? equipo.map((m) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(m.nombre || m.uid || m.id)}</strong>
          <span class="muted-text">Rol: <b>${esc(m.role || "usuario")}</b> ${m.cargo ? `• ${esc(m.cargo)}` : ""}</span>
        </div>
        <div class="list-item-actions">
          <button class="btn btn-crimson btn-sm" data-del-ws="${esc(m.id)}">×</button>
        </div>
      </div>
    `).join("") : '<div class="empty-state">Sin miembros en equipo web.</div>';

    el.querySelectorAll("[data-del-ws]").forEach((btn) => btn.addEventListener("click", async () => {
      if (!confirm("¿Quitar miembro del equipo web?")) return;
      await api(`/api/web/staff/${encodeURIComponent(btn.dataset.delWs)}`, { method: "DELETE" });
      toast("Miembro eliminado", "success");
      loadWebAdminData();
    }));
  }

  function renderWebConfig() {
    if (!webData?.config) return;
    const vis = webData.config.siteVisibility || {};
    const site = webData.config.site || {};
    const maint = document.getElementById("web-cfg-maintenance");
    const msg = document.getElementById("web-cfg-maint-msg");
    const notice = document.getElementById("web-cfg-site-notice");
    if (maint) maint.checked = Boolean(vis.globalMaintenance);
    if (msg) msg.value = vis.maintenanceMessage || "";
    if (notice) notice.value = site.notice || site.bannerText || "";
  }

  function renderMedia() {
    const gList = document.getElementById("web-gallery-list");
    const vList = document.getElementById("web-videos-list");
    if (!gList || !vList || !webData) return;
    const gallery = webData.gallery || [];
    const videos = webData.videos || [];
    document.getElementById("web-gallery-count").textContent = gallery.length;
    document.getElementById("web-videos-count").textContent = videos.length;

    gList.innerHTML = gallery.length ? gallery.map((g) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(g.title || g.id)}</strong>
          <span class="muted-text">${esc(g.category || "General")} • ${esc(g.url || "")}</span>
        </div>
        <button class="btn btn-crimson btn-sm" data-del-media="gallery_images:${esc(g.id)}">×</button>
      </div>
    `).join("") : '<div class="empty-state">Sin imágenes publicadas.</div>';

    vList.innerHTML = videos.length ? videos.map((v) => `
      <div class="list-item">
        <div class="list-item-main">
          <strong>${esc(v.title || v.id)}</strong>
          <span class="muted-text">${esc(v.channel || "")} ${v.duration ? `• ${esc(v.duration)}` : ""}</span>
        </div>
        <button class="btn btn-crimson btn-sm" data-del-media="videos:${esc(v.id)}">×</button>
      </div>
    `).join("") : '<div class="empty-state">Sin videos publicados.</div>';

    document.querySelectorAll("[data-del-media]").forEach((btn) => btn.addEventListener("click", async () => {
      const [col, id] = btn.dataset.delMedia.split(":");
      if (!confirm("¿Eliminar este elemento?")) return;
      await api(`/api/web/media/${col}/${encodeURIComponent(id)}`, { method: "DELETE" });
      toast("Elemento eliminado", "success");
      loadWebAdminData();
    }));
  }

  document.addEventListener("DOMContentLoaded", () => {
    document.getElementById("btn-web-refresh-players")?.addEventListener("click", loadWebAdminData);
    document.getElementById("web-player-search")?.addEventListener("input", renderPlayers);

    document.getElementById("btn-web-add-staff")?.addEventListener("click", () => {
      openModal("Asignar Rol Web (equipo)", `
        <form id="form-web-add-staff" class="stack-form">
          <div class="field"><label>UID del usuario</label><input class="input" id="ws-uid" required /></div>
          <div class="field"><label>Nombre</label><input class="input" id="ws-name" required /></div>
          <div class="field"><label>Rol</label>
            <select class="input" id="ws-role">
              <option value="founder_ceo">Fundador / CEO</option>
              <option value="administrador">Administrador</option>
              <option value="soporte">Soporte</option>
              <option value="programador">Programador</option>
              <option value="modelador">Modelador</option>
              <option value="moderador">Moderador</option>
              <option value="creador_contenido">Creador de Contenido</option>
              <option value="vip">VIP</option>
            </select>
          </div>
          <div class="field"><label>Cargo visible</label><input class="input" id="ws-cargo" placeholder="Ej. Administrador General" /></div>
          <button type="submit" class="btn btn-amber">Guardar</button>
        </form>
      `);
      document.getElementById("form-web-add-staff").addEventListener("submit", async (e) => {
        e.preventDefault();
        const uid = document.getElementById("ws-uid").value.trim();
        await api(`/api/web/staff/${encodeURIComponent(uid)}`, {
          method: "PUT",
          body: {
            nombre: document.getElementById("ws-name").value,
            role: document.getElementById("ws-role").value,
            cargo: document.getElementById("ws-cargo").value,
            visible: true,
          },
        });
        closeModal();
        toast("Rol web guardado", "success");
        loadWebAdminData();
      });
    });

    document.getElementById("form-web-visibility")?.addEventListener("submit", async (e) => {
      e.preventDefault();
      await api("/api/web/config/siteVisibility", {
        method: "PUT",
        body: {
          globalMaintenance: document.getElementById("web-cfg-maintenance").checked,
          maintenanceMessage: document.getElementById("web-cfg-maint-msg").value,
        },
      });
      await api("/api/web/config/site", {
        method: "PUT",
        body: { notice: document.getElementById("web-cfg-site-notice").value },
      });
      toast("Configuración web guardada", "success");
      loadWebAdminData();
    });

    document.getElementById("form-web-gallery")?.addEventListener("submit", async (e) => {
      e.preventDefault();
      await api("/api/web/media", {
        method: "POST",
        body: {
          collection: "gallery_images",
          url: document.getElementById("web-gal-url").value,
          title: document.getElementById("web-gal-title").value,
          category: document.getElementById("web-gal-cat").value,
          description: document.getElementById("web-gal-desc").value,
        },
      });
      e.target.reset();
      toast("Imagen publicada", "success");
      loadWebAdminData();
    });

    document.getElementById("form-web-video")?.addEventListener("submit", async (e) => {
      e.preventDefault();
      await api("/api/web/media", {
        method: "POST",
        body: {
          collection: "videos",
          url: document.getElementById("web-vid-url").value,
          title: document.getElementById("web-vid-title").value,
          channel: document.getElementById("web-vid-channel").value,
          duration: document.getElementById("web-vid-duration").value,
        },
      });
      e.target.reset();
      toast("Video publicado", "success");
      loadWebAdminData();
    });
  });

  let utTickets = [];
  let utSourceFilter = "todos";
  let utSelectedUid = null;

  async function loadUnifiedTickets() {
    try {
      const res = await api("/api/tickets/unified");
      utTickets = res.tickets || [];
      const openCount = utTickets.filter((t) => t.status !== "cerrado" && t.status !== "resuelto").length;
      const badge = document.getElementById("badge-tickets");
      if (badge) badge.textContent = openCount;
      renderUnifiedTickets();
      if (utSelectedUid) {
        const current = utTickets.find((t) => t.uid === utSelectedUid);
        if (current) openUnifiedTicket(current);
      }
    } catch (err) {
      toast(err.message || "Error cargando Centro de Tickets", "error");
    }
  }

  function renderUnifiedTickets() {
    const el = document.getElementById("ut-list");
    if (!el) return;
    const statusF = document.getElementById("ut-filter-status")?.value || "todos";
    const q = (document.getElementById("ut-search")?.value || "").trim().toLowerCase();

    const filtered = utTickets.filter((t) => {
      if (utSourceFilter !== "todos" && t.source !== utSourceFilter) return false;
      if (statusF !== "todos" && t.status !== statusF) return false;
      if (q && !`${t.id} ${t.subject} ${t.player_name} ${t.category}`.toLowerCase().includes(q)) return false;
      return true;
    });

    const iconMap = { juego: "🎮", discord: "💬", web: "🌐", reportes: "⭕" };
    el.innerHTML = filtered.length ? filtered.map((t) => `
      <div class="list-item ${t.uid === utSelectedUid ? "active" : ""}" style="cursor:pointer;" data-ut-uid="${esc(t.uid)}">
        <div class="list-item-main">
          <strong>${iconMap[t.source] || "🎫"} ${esc(t.subject || t.id)}</strong>
          <span class="muted-text">${esc(t.player_name)} • <span class="chip">${esc(t.status)}</span> • ${fmtTime(t.updated_at)}</span>
        </div>
      </div>
    `).join("") : '<div class="empty-state">No hay tickets en esta vista.</div>';

    el.querySelectorAll("[data-ut-uid]").forEach((row) => {
      row.addEventListener("click", () => {
        const found = utTickets.find((x) => x.uid === row.dataset.utUid);
        if (found) openUnifiedTicket(found);
      });
    });
  }

  async function openUnifiedTicket(t) {
    utSelectedUid = t.uid;
    document.getElementById("ut-empty")?.classList.add("hidden");
    document.getElementById("ut-active")?.classList.remove("hidden");
    document.getElementById("ut-detail-id").textContent = t.id;
    document.getElementById("ut-detail-source").textContent = t.sourceLabel;
    document.getElementById("ut-detail-status").textContent = t.status;
    document.getElementById("ut-detail-meta").textContent = `${t.player_name} • ${t.category} • ${fmtTime(t.updated_at)}`;

    const box = document.getElementById("ut-messages");
    let msgs = t.messages;
    if (msgs === null && t.channel_id) {
      box.innerHTML = '<div class="empty-state">Cargando mensajes de Discord...</div>';
      try {
        const r = await api(`/api/discord/channel/${encodeURIComponent(t.channel_id)}/messages`);
        msgs = (r.messages || []).map((m) => ({
          author: m.author?.global_name || m.author?.username || "Usuario",
          role: m.author?.bot ? "staff" : "usuario",
          text: m.content || m.embeds?.map((e) => [e.title, e.description].filter(Boolean).join(" — ")).join("\n") || "[Adjunto]",
          ts: m.timestamp,
        }));
      } catch (e) {
        msgs = [{ author: "Sistema", role: "staff", text: e.message, ts: Date.now() }];
      }
    }

    box.innerHTML = (msgs && msgs.length) ? msgs.map((m) => `
      <div class="msg-bubble ${m.role === "staff" ? "staff" : "user"}">
        <div class="msg-head"><strong>${esc(m.author || "Usuario")}</strong><span>${fmtTime(m.ts)}</span></div>
        <div class="msg-body" style="white-space:pre-wrap;">${esc(m.text || "")}</div>
      </div>
    `).join("") : '<div class="empty-state">Sin mensajes todavía.</div>';
    box.scrollTop = box.scrollHeight;
    renderUnifiedTickets();
  }

  document.addEventListener("DOMContentLoaded", () => {
    document.querySelectorAll("[data-ut-src]").forEach((btn) => {
      btn.addEventListener("click", () => {
        utSourceFilter = btn.dataset.utSrc;
        document.querySelectorAll("[data-ut-src]").forEach((b) => {
          b.className = b.dataset.utSrc === utSourceFilter ? "btn btn-amber btn-sm" : "btn btn-glass btn-sm";
        });
        renderUnifiedTickets();
      });
    });
    document.getElementById("ut-filter-status")?.addEventListener("change", renderUnifiedTickets);
    document.getElementById("ut-search")?.addEventListener("input", renderUnifiedTickets);

    document.getElementById("btn-publish-discord-panel")?.addEventListener("click", async () => {
      if (!confirm("¿Publicar el panel interactivo de tickets en #tickets de Discord?")) return;
      await api("/api/discord/publish-panel", { method: "POST" });
      toast("Panel de tickets publicado en Discord (#tickets)", "success");
    });

    document.getElementById("form-ut-reply")?.addEventListener("submit", async (e) => {
      e.preventDefault();
      if (!utSelectedUid) return;
      const inp = document.getElementById("ut-reply-input");
      const msg = inp.value.trim();
      if (!msg) return;
      await api("/api/tickets/unified/reply", {
        method: "POST",
        body: { uid: utSelectedUid, message: msg },
      });
      inp.value = "";
      toast("Respuesta enviada", "success");
      loadUnifiedTickets();
    });

    document.getElementById("btn-ut-close")?.addEventListener("click", async () => {
      if (!utSelectedUid || !confirm("¿Cerrar este ticket?")) return;
      await api("/api/tickets/unified/close", {
        method: "POST",
        body: { uid: utSelectedUid },
      });
      toast("Ticket cerrado", "success");
      utSelectedUid = null;
      document.getElementById("ut-active")?.classList.add("hidden");
      document.getElementById("ut-empty")?.classList.remove("hidden");
      loadUnifiedTickets();
    });
  });

  window.loadWebAdminData = loadWebAdminData;
  window.loadUnifiedTickets = loadUnifiedTickets;
})();
