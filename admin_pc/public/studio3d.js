/**
 * Studio3D v2 — Oficina Virtual 3D Avanzada para Nuestra Tierra 2.0
 * Cámara orbital real (right-handed, sin inversión), culling de caras,
 * iluminación direccional y mobiliario 3D detallado.
 */
class Studio3D {
  constructor(canvas, onSelectMember) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    this.onSelectMember = onSelectMember || (() => {});

    // Cámara orbital estándar (target -> camPos)
    this.cam = {
      yaw: 0.48,
      pitch: 0.46,
      dist: 14.5,
      tx: 0,
      ty: 0.85,
      tz: -0.4,
      targetYaw: 0.48,
      targetPitch: 0.46,
      targetDist: 14.5,
      targetTx: 0,
      targetTy: 0.85,
      targetTz: -0.4,
    };

    this.dragMode = null; // "orbit" | "pan"
    this.dragMoved = false;
    this.lastMouse = { x: 0, y: 0 };
    this.mousePos = { x: -9999, y: -9999 };
    this.selectedId = null;
    this.hoveredId = null;

    this.staff = [];
    this.kpis = { online: 0, rooms: 0, tickets: 0, announcements: 0 };
    this.hitBoxes = [];
    this.rafId = null;
    this.startTime = performance.now();

    // Vector de luz direccional normalizado
    const lx = 0.45, ly = 0.82, lz = 0.35;
    const lm = Math.hypot(lx, ly, lz);
    this.lightDir = { x: lx / lm, y: ly / lm, z: lz / lm };

    this._bindEvents();
    this.resize();
    this._loop();
  }

  setData(staffList, kpis) {
    this.staff = Array.isArray(staffList) ? staffList : [];
    if (kpis) this.kpis = kpis;
  }

  setSelected(id) {
    this.selectedId = id;
  }

  setPreset(name) {
    if (name === "overview") {
      this.cam.targetYaw = 0.48;
      this.cam.targetPitch = 0.46;
      this.cam.targetDist = 14.5;
      this.cam.targetTx = 0;
      this.cam.targetTy = 0.85;
      this.cam.targetTz = -0.4;
    } else if (name === "founder") {
      this.cam.targetYaw = 0.15;
      this.cam.targetPitch = 0.34;
      this.cam.targetDist = 6.8;
      this.cam.targetTx = 0;
      this.cam.targetTy = 1.05;
      this.cam.targetTz = -2.4;
    } else if (name === "team") {
      this.cam.targetYaw = -0.58;
      this.cam.targetPitch = 0.42;
      this.cam.targetDist = 10.8;
      this.cam.targetTx = 0;
      this.cam.targetTy = 0.8;
      this.cam.targetTz = 1.3;
    }
  }

  resize() {
    if (!this.canvas || !this.canvas.parentElement) return;
    const rect = this.canvas.parentElement.getBoundingClientRect();
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.w = Math.max(320, rect.width);
    this.h = Math.max(320, rect.height);
    this.canvas.width = Math.floor(this.w * dpr);
    this.canvas.height = Math.floor(this.h * dpr);
    this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  _bindEvents() {
    window.addEventListener("resize", () => this.resize());

    this.canvas.addEventListener("contextmenu", (e) => e.preventDefault());

    this.canvas.addEventListener("mousedown", (e) => {
      this.dragMoved = false;
      this.lastMouse = { x: e.clientX, y: e.clientY };
      this.dragMode = (e.button === 2 || e.shiftKey) ? "pan" : "orbit";
    });

    window.addEventListener("mousemove", (e) => {
      const rect = this.canvas.getBoundingClientRect();
      this.mousePos = { x: e.clientX - rect.left, y: e.clientY - rect.top };

      if (!this.dragMode) return;
      const dx = e.clientX - this.lastMouse.x;
      const dy = e.clientY - this.lastMouse.y;
      if (Math.abs(dx) > 3 || Math.abs(dy) > 3) this.dragMoved = true;
      this.lastMouse = { x: e.clientX, y: e.clientY };

      if (this.dragMode === "orbit") {
        // Arrastrar derecha -> orbita cámara a la izquierda (el mundo gira con el ratón)
        // Arrastrar abajo -> sube pitch para mirar desde arriba (sin invertir)
        this.cam.targetYaw -= dx * 0.0065;
        this.cam.targetPitch = Math.max(0.14, Math.min(1.22, this.cam.targetPitch + dy * 0.0055));
      } else if (this.dragMode === "pan") {
        const panSpeed = this.cam.dist * 0.0014;
        const cosY = Math.cos(this.cam.yaw);
        const sinY = Math.sin(this.cam.yaw);
        // Right vector en plano XZ es (cosY, -sinY)
        // Forward plano XZ es (-sinY, -cosY)
        this.cam.targetTx -= (dx * cosY - dy * sinY) * panSpeed;
        this.cam.targetTz -= (-dx * sinY - dy * cosY) * panSpeed;
        this.cam.targetTx = Math.max(-7, Math.min(7, this.cam.targetTx));
        this.cam.targetTz = Math.max(-7, Math.min(7, this.cam.targetTz));
      }
    });

    window.addEventListener("mouseup", () => {
      if (this.dragMode === "orbit" && !this.dragMoved) {
        this._handleClick(this.mousePos.x, this.mousePos.y);
      }
      this.dragMode = null;
    });

    this.canvas.addEventListener("wheel", (e) => {
      e.preventDefault();
      this.cam.targetDist = Math.max(4.8, Math.min(25, this.cam.targetDist + e.deltaY * 0.01));
    }, { passive: false });

    this.canvas.addEventListener("dblclick", () => this.setPreset("overview"));
  }

  _handleClick(mx, my) {
    let best = null;
    let bestDist = Infinity;
    for (const hb of this.hitBoxes) {
      const d = Math.hypot(mx - hb.x, my - hb.y);
      if (d <= hb.r && d < bestDist) {
        best = hb;
        bestDist = d;
      }
    }
    if (best) {
      this.selectedId = best.id;
      const member = this.staff.find((s) => s.id === best.id);
      if (member) this.onSelectMember(member);
    } else {
      this.selectedId = null;
      this.onSelectMember(null);
    }
  }

  _updateCameraBasis() {
    const c = this.cam;
    const cosP = Math.cos(c.pitch);
    const sinP = Math.sin(c.pitch);
    const cosY = Math.cos(c.yaw);
    const sinY = Math.sin(c.yaw);

    const pos = {
      x: c.tx + c.dist * cosP * sinY,
      y: c.ty + c.dist * sinP,
      z: c.tz + c.dist * cosP * cosY,
    };

    const fx = c.tx - pos.x;
    const fy = c.ty - pos.y;
    const fz = c.tz - pos.z;
    const fm = Math.hypot(fx, fy, fz) || 1;
    const forward = { x: fx / fm, y: fy / fm, z: fz / fm };

    // right = normalize(cross(forward, worldUp(0,1,0))) = (-forward.z, 0, forward.x)
    const rx = -forward.z;
    const rz = forward.x;
    const rm = Math.hypot(rx, rz) || 1;
    const right = { x: rx / rm, y: 0, z: rz / rm };

    // up = cross(right, forward)
    const up = {
      x: right.y * forward.z - right.z * forward.y,
      y: right.z * forward.x - right.x * forward.z,
      z: right.x * forward.y - right.y * forward.x,
    };

    this._basis = { pos, forward, right, up, fov: Math.min(this.w, this.h) * 0.95 };
  }

  _project(x, y, z) {
    const b = this._basis;
    const dx = x - b.pos.x;
    const dy = y - b.pos.y;
    const dz = z - b.pos.z;

    const vz = dx * b.forward.x + dy * b.forward.y + dz * b.forward.z;
    if (vz <= 0.25) return null;

    const vx = dx * b.right.x + dy * b.right.y + dz * b.right.z;
    const vy = dx * b.up.x + dy * b.up.y + dz * b.up.z;

    return {
      x: this.w * 0.5 + (vx * b.fov) / vz,
      y: this.h * 0.5 - (vy * b.fov) / vz,
      z: vz,
      scale: b.fov / vz,
    };
  }

  _shadeHex(hex, factor) {
    const clean = String(hex || "#8899aa").replace("#", "");
    const num = parseInt(clean.length === 3 ? clean.replace(/(.)/g, "$1$1") : clean, 16) || 0x8899aa;
    const r = Math.min(255, Math.max(0, Math.round(((num >> 16) & 255) * factor)));
    const g = Math.min(255, Math.max(0, Math.round(((num >> 8) & 255) * factor)));
    const b = Math.min(255, Math.max(0, Math.round((num & 255) * factor)));
    return `rgb(${r},${g},${b})`;
  }

  _pushBox(faces, cx, cy, cz, sx, sy, sz, colorHex, strokeHex = null, alpha = 1, emissive = 0) {
    const hx = sx * 0.5, hy = sy * 0.5, hz = sz * 0.5;
    const verts = [
      [cx - hx, cy - hy, cz - hz], // 0
      [cx + hx, cy - hy, cz - hz], // 1
      [cx + hx, cy + hy, cz - hz], // 2
      [cx - hx, cy + hy, cz - hz], // 3
      [cx - hx, cy - hy, cz + hz], // 4
      [cx + hx, cy - hy, cz + hz], // 5
      [cx + hx, cy + hy, cz + hz], // 6
      [cx - hx, cy + hy, cz + hz], // 7
    ];
    const p = verts.map((v) => this._project(v[0], v[1], v[2]));
    if (p.some((v) => !v)) return;

    const quads = [
      { idx: [3, 7, 6, 2], n: [0, 1, 0] },  // top
      { idx: [4, 5, 6, 7], n: [0, 0, 1] },  // front +Z
      { idx: [1, 0, 3, 2], n: [0, 0, -1] }, // back -Z
      { idx: [5, 1, 2, 6], n: [1, 0, 0] },  // right +X
      { idx: [0, 4, 7, 3], n: [-1, 0, 0] }, // left -X
    ];

    const camPos = this._basis.pos;
    for (const q of quads) {
      // Backface culling en 3D
      const v0 = verts[q.idx[0]];
      const v2 = verts[q.idx[2]];
      const fcx = (v0[0] + v2[0]) * 0.5;
      const fcy = (v0[1] + v2[1]) * 0.5;
      const fcz = (v0[2] + v2[2]) * 0.5;
      const toCam = (camPos.x - fcx) * q.n[0] + (camPos.y - fcy) * q.n[1] + (camPos.z - fcz) * q.n[2];
      if (toCam <= 0) continue;

      const dotL = Math.max(0, q.n[0] * this.lightDir.x + q.n[1] * this.lightDir.y + q.n[2] * this.lightDir.z);
      const shade = Math.min(1.28, 0.52 + dotL * 0.55 + emissive);

      const a = p[q.idx[0]], b = p[q.idx[1]], c = p[q.idx[2]], d = p[q.idx[3]];
      faces.push({
        z: (a.z + b.z + c.z + d.z) * 0.25,
        pts: [a, b, c, d],
        fill: this._shadeHex(colorHex, shade),
        stroke: strokeHex,
        alpha,
      });
    }
  }

  _pushShadowQuad(ctx, cx, cy, cz, sx, sz, alpha = 0.38) {
    const hx = sx * 0.5, hz = sz * 0.5;
    const pts = [
      this._project(cx - hx, cy, cz - hz),
      this._project(cx + hx, cy, cz - hz),
      this._project(cx + hx, cy, cz + hz),
      this._project(cx - hx, cy, cz + hz),
    ];
    if (pts.some((p) => !p)) return;
    ctx.save();
    ctx.fillStyle = `rgba(0,0,0,${alpha})`;
    ctx.beginPath();
    ctx.moveTo(pts[0].x, pts[0].y);
    for (let i = 1; i < 4; i++) ctx.lineTo(pts[i].x, pts[i].y);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  _layoutStations() {
    const owner = this.staff.filter((s) => s.rank_id === "fundador");
    const others = this.staff.filter((s) => s.rank_id !== "fundador");
    const layout = [];

    owner.forEach((m, i) => {
      layout.push({ member: m, x: i * 3.0, y: 0.16, z: -2.4, isExecutive: true });
    });

    const cols = 3;
    const spacingX = 3.4;
    const spacingZ = 2.8;
    others.forEach((m, idx) => {
      const row = Math.floor(idx / cols);
      const col = idx % cols;
      const itemsInRow = Math.min(cols, others.length - row * cols);
      const offsetX = -((itemsInRow - 1) * spacingX) * 0.5;
      layout.push({
        member: m,
        x: offsetX + col * spacingX,
        y: 0,
        z: 0.7 + row * spacingZ,
        isExecutive: false,
      });
    });
    return layout;
  }

  _drawFloorAndWalls(ctx) {
    // Suelo base del estudio
    const floorPts = [
      this._project(-7.4, 0, -6.2),
      this._project(7.4, 0, -6.2),
      this._project(7.4, 0, 6.2),
      this._project(-7.4, 0, 6.2),
    ];
    if (floorPts.every(Boolean)) {
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(floorPts[0].x, floorPts[0].y);
      for (let i = 1; i < 4; i++) ctx.lineTo(floorPts[i].x, floorPts[i].y);
      ctx.closePath();
      ctx.fillStyle = "rgba(13, 16, 21, 0.94)";
      ctx.fill();
      ctx.lineWidth = 2;
      ctx.strokeStyle = "rgba(224, 173, 71, 0.45)";
      ctx.stroke();
      ctx.restore();
    }

    // Rejilla arquitectónica
    ctx.save();
    ctx.lineWidth = 1;
    for (let x = -7; x <= 7; x++) {
      const a = this._project(x, 0.005, -6);
      const b = this._project(x, 0.005, 6);
      if (a && b) {
        ctx.strokeStyle = x === 0 ? "rgba(224,173,71,0.18)" : "rgba(199,207,217,0.06)";
        ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
      }
    }
    for (let z = -6; z <= 6; z++) {
      const a = this._project(-7, 0.005, z);
      const b = this._project(7, 0.005, z);
      if (a && b) {
        ctx.strokeStyle = z === 0 ? "rgba(224,173,71,0.18)" : "rgba(199,207,217,0.06)";
        ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
      }
    }

    // Muros de cristal traseros (semitransparentes)
    const wallQuads = [
      [[-7.4, 0, -6.2], [7.4, 0, -6.2], [7.4, 3.5, -6.2], [-7.4, 3.5, -6.2]],
      [[-7.4, 0, -6.2], [-7.4, 0, 6.2], [-7.4, 3.5, 6.2], [-7.4, 3.5, -6.2]],
    ];
    for (const wq of wallQuads) {
      const ps = wq.map((v) => this._project(v[0], v[1], v[2]));
      if (ps.every(Boolean)) {
        ctx.beginPath();
        ctx.moveTo(ps[0].x, ps[0].y);
        for (let i = 1; i < 4; i++) ctx.lineTo(ps[i].x, ps[i].y);
        ctx.closePath();
        ctx.fillStyle = "rgba(30, 41, 59, 0.14)";
        ctx.fill();
        ctx.strokeStyle = "rgba(199, 207, 217, 0.16)";
        ctx.stroke();
      }
    }
    ctx.restore();
  }

  _drawCommandScreen(ctx, t) {
    const tl = this._project(-4.1, 3.2, -5.85);
    const tr = this._project(4.1, 3.2, -5.85);
    const br = this._project(4.1, 1.05, -5.85);
    const bl = this._project(-4.1, 1.05, -5.85);
    if (!tl || !tr || !br || !bl) return;

    ctx.save();
    ctx.beginPath();
    ctx.moveTo(tl.x, tl.y);
    ctx.lineTo(tr.x, tr.y);
    ctx.lineTo(br.x, br.y);
    ctx.lineTo(bl.x, bl.y);
    ctx.closePath();
    ctx.fillStyle = "rgba(10, 14, 20, 0.94)";
    ctx.fill();
    ctx.lineWidth = 2;
    ctx.strokeStyle = "rgba(224, 173, 71, 0.78)";
    ctx.stroke();

    const center = this._project(0, 2.35, -5.82);
    const sub = this._project(0, 1.65, -5.82);
    if (center && sub) {
      const fs = Math.max(9, Math.min(18, center.scale * 0.21));
      ctx.textAlign = "center";
      ctx.fillStyle = "#e0ad47";
      ctx.font = `700 ${Math.round(fs)}px "Moderniz", sans-serif`;
      ctx.fillText("NUESTRA TIERRA 2.0 • ESTUDIO CENTRAL", center.x, center.y);

      const activeCount = this.staff.filter((s) => s.online).length;
      ctx.fillStyle = "#e4e9ef";
      ctx.font = `600 ${Math.round(fs * 0.78)}px "Segoe UI", sans-serif`;
      ctx.fillText(
        `Jugadores: ${this.kpis.online}   •   Salas: ${this.kpis.rooms}   •   Tickets: ${this.kpis.tickets}   •   Staff Activo: ${activeCount}/${this.staff.length}`,
        sub.x,
        sub.y
      );

      // Barras animadas de telemetría
      for (let i = 0; i < 12; i++) {
        const bx = -2.8 + i * 0.5;
        const bh = 0.14 + Math.abs(Math.sin(t * 2.2 + i * 0.7)) * 0.24;
        const b1 = this._project(bx, 1.15, -5.82);
        const b2 = this._project(bx + 0.22, 1.15 + bh, -5.82);
        if (b1 && b2) {
          ctx.fillStyle = i % 3 === 0 ? "rgba(224,173,71,0.55)" : "rgba(56,189,248,0.45)";
          ctx.fillRect(b1.x, b2.y, Math.max(2, b2.x - b1.x), Math.max(2, b1.y - b2.y));
        }
      }
    }
    ctx.restore();
  }

  _drawWorkstationDecor(faces, x, y, z, isExecutive, isOnline, accent, t) {
    const deskW = isExecutive ? 2.3 : 1.8;
    // Mesa de cristal + patas metálicas
    this._pushBox(faces, x, y + 0.74, z - 0.35, deskW, 0.07, 0.92, "#1f2733", accent, 0.96);
    this._pushBox(faces, x - deskW * 0.45, y + 0.37, z - 0.35, 0.08, 0.74, 0.78, "#11151b");
    this._pushBox(faces, x + deskW * 0.45, y + 0.37, z - 0.35, 0.08, 0.74, 0.78, "#11151b");

    // Teclado + alfombrilla
    this._pushBox(faces, x, y + 0.79, z - 0.12, 0.54, 0.02, 0.20, "#0f1318", isOnline ? accent : null);
    // Torre PC gamer con LED
    this._pushBox(faces, x + deskW * 0.36, y + 0.97, z - 0.48, 0.22, 0.38, 0.40, "#141922", isOnline ? accent : "#374151", 1, isOnline ? 0.15 : 0);
    // Taza de café
    this._pushBox(faces, x - deskW * 0.34, y + 0.83, z - 0.16, 0.09, 0.11, 0.09, "#d97706");

    // Monitor(es) + soporte
    if (isExecutive) {
      this._pushBox(faces, x - 0.38, y + 0.86, z - 0.55, 0.08, 0.18, 0.08, "#0f1318");
      this._pushBox(faces, x + 0.38, y + 0.86, z - 0.55, 0.08, 0.18, 0.08, "#0f1318");
      this._pushBox(faces, x - 0.38, y + 1.12, z - 0.55, 0.68, 0.42, 0.05, isOnline ? "#1d3557" : "#111418", accent, 1, isOnline ? 0.25 : 0);
      this._pushBox(faces, x + 0.38, y + 1.12, z - 0.55, 0.68, 0.42, 0.05, isOnline ? "#1d3557" : "#111418", accent, 1, isOnline ? 0.25 : 0);
    } else {
      this._pushBox(faces, x, y + 0.86, z - 0.55, 0.10, 0.18, 0.08, "#0f1318");
      this._pushBox(faces, x, y + 1.10, z - 0.55, 0.78, 0.42, 0.05, isOnline ? "#1e293b" : "#111418", accent, 1, isOnline ? 0.22 : 0);
    }
  }

  _renderFrame(now) {
    const t = (now - this.startTime) * 0.001;
    // Damping suave de cámara
    this.cam.yaw += (this.cam.targetYaw - this.cam.yaw) * 0.14;
    this.cam.pitch += (this.cam.targetPitch - this.cam.pitch) * 0.14;
    this.cam.dist += (this.cam.targetDist - this.cam.dist) * 0.14;
    this.cam.tx += (this.cam.targetTx - this.cam.tx) * 0.14;
    this.cam.ty += (this.cam.targetTy - this.cam.ty) * 0.14;
    this.cam.tz += (this.cam.targetTz - this.cam.tz) * 0.14;

    this._updateCameraBasis();

    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.w, this.h);

    const grad = ctx.createRadialGradient(this.w * 0.5, this.h * 0.45, 30, this.w * 0.5, this.h * 0.5, this.w * 0.75);
    grad.addColorStop(0, "rgba(25, 32, 42, 0.6)");
    grad.addColorStop(1, "rgba(6, 8, 10, 0.98)");
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, this.w, this.h);

    this._drawFloorAndWalls(ctx);
    this._drawCommandScreen(ctx, t);

    const faces = [];
    const stations = this._layoutStations();
    this.hitBoxes = [];
    const labels = [];

    // Sombras en el suelo
    this._pushShadowQuad(ctx, 0, 0.01, -2.4, 4.0, 2.6, 0.45);
    this._pushShadowQuad(ctx, -5.8, 0.01, -4.6, 1.3, 1.3, 0.4);
    this._pushShadowQuad(ctx, 5.5, 0.01, 2.4, 2.4, 2.4, 0.35);

    // Rack de servidores en la esquina izquierda con LEDs
    this._pushBox(faces, -5.8, 1.15, -4.6, 0.95, 2.3, 0.95, "#151921", "rgba(56,189,248,0.45)");
    const ledPulse = 0.25 + 0.2 * Math.sin(t * 5);
    this._pushBox(faces, -5.8, 1.75, -4.11, 0.7, 0.08, 0.04, "#24e07a", null, 1, ledPulse);
    this._pushBox(faces, -5.8, 1.45, -4.11, 0.7, 0.08, 0.04, "#e0ad47", null, 1, ledPulse);
    this._pushBox(faces, -5.8, 1.15, -4.11, 0.7, 0.08, 0.04, "#38bdf8", null, 1, ledPulse);

    // Mesa de juntas / lounge a la derecha
    this._pushBox(faces, 5.4, 0.72, 2.4, 1.7, 0.08, 1.7, "#1e2631", "rgba(224,173,71,0.38)");
    this._pushBox(faces, 5.4, 0.36, 2.4, 0.32, 0.72, 0.32, "#11151b");
    this._pushBox(faces, 4.3, 0.42, 2.4, 0.42, 0.08, 0.42, "#181d25");
    this._pushBox(faces, 6.5, 0.42, 2.4, 0.42, 0.08, 0.42, "#181d25");

    // Macetas decorativas de estudio
    this._pushBox(faces, -6.2, 0.32, 4.8, 0.55, 0.64, 0.55, "#1f242b");
    this._pushBox(faces, -6.2, 0.92, 4.8, 0.48, 0.65, 0.48, "#15803d", "rgba(36,224,122,0.3)");
    this._pushBox(faces, 6.2, 0.32, -4.8, 0.55, 0.64, 0.55, "#1f242b");
    this._pushBox(faces, 6.2, 0.92, -4.8, 0.48, 0.65, 0.48, "#15803d", "rgba(36,224,122,0.3)");

    // Pilares arquitectónicos
    this._pushBox(faces, -7.1, 1.75, -5.9, 0.4, 3.5, 0.4, "#1b2028", "rgba(224,173,71,0.35)");
    this._pushBox(faces, 7.1, 1.75, -5.9, 0.4, 3.5, 0.4, "#1b2028", "rgba(224,173,71,0.35)");

    // Tarima ejecutiva del Fundador
    this._pushBox(faces, 0, 0.08, -2.4, 3.8, 0.16, 2.4, "#1a2029", "rgba(224,173,71,0.55)");

    this.hoveredId = null;

    for (const st of stations) {
      const { member, x, y, z, isExecutive } = st;
      const roleColor = member.rank_color || "#e0ad47";
      const isOnline = Boolean(member.online);
      const isSelected = member.id === this.selectedId;
      const accent = isOnline ? roleColor : "#4b5563";
      const stroke = isSelected ? "#ffffff" : (isOnline ? roleColor : "rgba(199,207,217,0.22)");

      this._pushShadowQuad(ctx, x, y + 0.01, z, isExecutive ? 2.6 : 2.1, 1.9, 0.36);
      this._drawWorkstationDecor(faces, x, y, z, isExecutive, isOnline, stroke, t);

      // Silla ergonómica con base + respaldo + apoyabrazos
      this._pushBox(faces, x, y + 0.22, z + 0.45, 0.10, 0.40, 0.10, "#11151b");
      this._pushBox(faces, x, y + 0.44, z + 0.45, 0.56, 0.08, 0.50, "#181d25", stroke);
      this._pushBox(faces, x, y + 0.86, z + 0.68, 0.50, 0.78, 0.08, "#1b2028", stroke);
      this._pushBox(faces, x - 0.28, y + 0.58, z + 0.42, 0.06, 0.18, 0.34, "#11151b");
      this._pushBox(faces, x + 0.28, y + 0.58, z + 0.42, 0.06, 0.18, 0.34, "#11151b");

      // Avatar 3D sentado
      const bob = isOnline ? Math.sin(t * 3.4 + x) * 0.025 : 0;
      const typeL = isOnline ? Math.sin(t * 12 + x) * 0.04 : 0;
      const typeR = isOnline ? Math.cos(t * 12 + x) * 0.04 : 0;

      // Piernas
      this._pushBox(faces, x - 0.11, y + 0.24, z + 0.18, 0.14, 0.42, 0.16, "#1f2937");
      this._pushBox(faces, x + 0.11, y + 0.24, z + 0.18, 0.14, 0.42, 0.16, "#1f2937");
      // Torso
      this._pushBox(faces, x, y + 0.82 + bob, z + 0.34, 0.46, 0.54, 0.26, isOnline ? roleColor : "#374151", "rgba(255,255,255,0.22)", 1, isOnline ? 0.1 : 0);
      // Cabeza + pelo/auricular
      this._pushBox(faces, x, y + 1.26 + bob, z + 0.34, 0.29, 0.29, 0.29, isOnline ? "#eac9a6" : "#6b7280", "rgba(255,255,255,0.16)");
      this._pushBox(faces, x, y + 1.41 + bob, z + 0.35, 0.31, 0.08, 0.31, "#1f2937");
      // Brazos tecleando
      this._pushBox(faces, x - 0.29, y + 0.80 + typeL, z + 0.08, 0.12, 0.13, 0.40, isOnline ? roleColor : "#374151");
      this._pushBox(faces, x + 0.29, y + 0.80 + typeR, z + 0.08, 0.12, 0.13, 0.40, isOnline ? roleColor : "#374151");

      const headProj = this._project(x, y + 1.78, z + 0.25);
      const bodyProj = this._project(x, y + 0.94, z + 0.15);
      if (bodyProj) {
        const radius = Math.max(24, Math.min(58, bodyProj.scale * 0.55));
        this.hitBoxes.push({ id: member.id, x: bodyProj.x, y: bodyProj.y, r: radius });
        if (Math.hypot(this.mousePos.x - bodyProj.x, this.mousePos.y - bodyProj.y) <= radius) {
          this.hoveredId = member.id;
        }
      }
      if (headProj) {
        labels.push({ member, proj: headProj, isSelected });
      }
    }

    this.canvas.style.cursor = this.hoveredId ? "pointer" : (this.dragMode ? "grabbing" : "grab");

    faces.sort((a, b) => b.z - a.z);
    for (const f of faces) {
      ctx.save();
      ctx.globalAlpha = f.alpha;
      ctx.beginPath();
      ctx.moveTo(f.pts[0].x, f.pts[0].y);
      for (let i = 1; i < f.pts.length; i++) ctx.lineTo(f.pts[i].x, f.pts[i].y);
      ctx.closePath();
      ctx.fillStyle = f.fill;
      ctx.fill();
      if (f.stroke) {
        ctx.strokeStyle = f.stroke;
        ctx.lineWidth = 1.2;
        ctx.stroke();
      }
      ctx.restore();
    }

    labels.sort((a, b) => b.proj.z - a.proj.z);
    for (const lbl of labels) {
      const { member, proj, isSelected } = lbl;
      const name = member.name || "Staff";
      const sub = member.online
        ? `${member.rank_name} • ${this._viewLabel(member.current_view)}`
        : `${member.rank_name} • Offline`;

      ctx.save();
      ctx.font = "600 12px 'Segoe UI', sans-serif";
      const w1 = ctx.measureText(name).width;
      ctx.font = "500 10px 'Segoe UI', sans-serif";
      const w2 = ctx.measureText(sub).width;
      const boxW = Math.max(w1, w2) + 28;
      const boxH = 38;
      const bx = proj.x - boxW * 0.5;
      const by = proj.y - boxH;

      ctx.fillStyle = isSelected ? "rgba(224, 173, 71, 0.25)" : "rgba(10, 13, 18, 0.90)";
      ctx.strokeStyle = isSelected ? "#e0ad47" : (member.online ? (member.rank_color || "#e0ad47") : "rgba(199,207,217,0.28)");
      ctx.lineWidth = isSelected ? 1.8 : 1;
      ctx.beginPath();
      ctx.roundRect(bx, by, boxW, boxH, 8);
      ctx.fill();
      ctx.stroke();

      ctx.beginPath();
      ctx.arc(bx + 11, by + 13, 3.8, 0, Math.PI * 2);
      ctx.fillStyle = member.online ? "#24e07a" : "#64748b";
      ctx.fill();

      ctx.fillStyle = "#e4e9ef";
      ctx.font = "600 12px 'Segoe UI', sans-serif";
      ctx.fillText(name, bx + 20, by + 17);

      ctx.fillStyle = member.online ? (member.rank_color || "#e0ad47") : "#8a94a0";
      ctx.font = "500 10px 'Segoe UI', sans-serif";
      ctx.fillText(sub, bx + 11, by + 30);
      ctx.restore();
    }
  }

  _viewLabel(v) {
    const map = {
      dashboard: "Estudio 3D",
      anuncios: "En Anuncios",
      tickets: "En Tickets",
      comunidad: "En Comunidad",
      staff: "En Staff",
      ajustes: "En Ajustes",
    };
    return map[v] || "Trabajando";
  }

  _loop() {
    const tick = (now) => {
      this._renderFrame(now);
      this.rafId = requestAnimationFrame(tick);
    };
    this.rafId = requestAnimationFrame(tick);
  }
}
window.Studio3D = Studio3D;
