const {
  Client,
  GatewayIntentBits,
  Partials,
  EmbedBuilder,
  ActionRowBuilder,
  StringSelectMenuBuilder,
  ButtonBuilder,
  ButtonStyle,
  ChannelType,
  PermissionFlagsBits,
  ModalBuilder,
  TextInputBuilder,
  TextInputStyle,
} = require("discord.js");
const { execFile } = require("child_process");

const TICKET_PANEL_CHANNEL_ID = process.env.DISCORD_PANEL_CHANNEL_ID || "1393794120710885376";
const TICKET_CATEGORY_ID = process.env.DISCORD_SUPPORT_CATEGORY_ID || "1480385700216967168";
const TICKET_LOGS_CHANNEL_ID = process.env.DISCORD_LOGS_CHANNEL_ID || "1524183790442778655";
const MEDIA_CHANNEL_IDS = new Set(["1391998992333799459", "1475959386806550660"]); // multimedia + clips
const CHANGELOG_CHANNEL_IDS = new Set(["1475957590902181919", "1475957788021882890"]); // changelogs-updates + actualizaciones
const BUGS_CHANNEL_ID = "1487649117797879999"; // bugs
const STATUS_CHANNEL_ID = "1475954263049109635"; // status
const GAME_VERSION = process.env.NT_GAME_VERSION || "v0.0.11";
const SUGGESTION_CHANNEL_IDS = new Set(
  (process.env.DISCORD_SUGGESTION_CHANNELS || "1474516682809671801,1574623778946814063,1534002888282476544")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean)
);
const SUPABASE_REST_URL = "https://hndlwmvezampajbmpqae.supabase.co/rest/v1/web_colecciones";
const SUPABASE_PUB_KEY = "sb_publishable_Cw95N8YDQNhc4zDGTE__Yg_C_Xj0IP4";

async function syncSuggestionToForum(msg, botUserId) {
  try {
    if (!msg || !SUGGESTION_CHANNEL_IDS.has(msg.channelId)) return false;
    if (botUserId && msg.author && msg.author.id === botUserId) return false;

    const embed = Array.isArray(msg.embeds) && msg.embeds.length ? msg.embeds[0] : null;
    const rawContent = String(msg.content || "").trim();
    const embedTitle = embed && embed.title ? String(embed.title).trim() : "";
    const embedDesc = embed && embed.description ? String(embed.description).trim() : "";
    const bodyText = rawContent || embedDesc;

    const images = [];
    if (msg.attachments && typeof msg.attachments.values === "function") {
      for (const att of msg.attachments.values()) {
        const u = String(att.url || "").trim();
        const ct = String(att.contentType || "").toLowerCase();
        if (u && (ct.startsWith("image/") || /\.(png|jpe?g|webp|gif)(\?|$)/i.test(u))) {
          images.push(u);
        }
      }
    }
    if (embed && embed.image && embed.image.url) images.push(String(embed.image.url));
    if (embed && embed.thumbnail && embed.thumbnail.url && !images.length) {
      const tu = String(embed.thumbnail.url);
      if (!/cdn\.discordapp\.com\/avatars\//i.test(tu)) images.push(tu);
    }

    if (!bodyText && !images.length && !embedTitle) return false;
    // Ignorar mensajes fijados automáticos, plantillas y respuestas muy cortas sin imagen
    if (/stickied message|plantilla sugerencias|#\s*plantilla/i.test(bodyText + " " + embedTitle)) return false;
    if (!images.length && bodyText.replace(/<@!?\d+>/g, "").trim().length < 12) return false;

    const firstLine = (embedTitle || bodyText.split(/\r?\n/)[0] || "Sugerencia de la comunidad")
      .replace(/\s+/g, " ")
      .trim();
    const titulo = firstLine.length > 90 ? firstLine.slice(0, 87) + "..." : firstLine;

    let cuerpo = bodyText || titulo;
    if (embed && Array.isArray(embed.fields) && embed.fields.length) {
      const extra = embed.fields
        .filter((f) => f && f.name && f.value)
        .map((f) => `**${f.name}**: ${f.value}`)
        .join("\n");
      if (extra) cuerpo += "\n\n" + extra;
    }
    const uniqueImages = [...new Set(images)];
    if (uniqueImages.length) {
      cuerpo += "\n\n" + uniqueImages.map((u) => `[img]${u}[/img]`).join("\n");
    }

    const isCargas = msg.channelId === "1534002888282476544";
    const seccion = isCargas ? "nuestra-tierra" : "sugerencias";
    const prefijo = isCargas ? "MAPA" : "IDEA";

    let autorNombre = msg.member?.displayName || msg.author?.globalName || msg.author?.username || "Jugador Discord";
    let autorAvatar = msg.author && typeof msg.author.displayAvatarURL === "function"
      ? msg.author.displayAvatarURL({ size: 256 })
      : "";
    if (msg.author && msg.author.bot && embed && embed.author && embed.author.name) {
      autorNombre = String(embed.author.name).trim() || autorNombre;
      if (embed.author.iconURL) autorAvatar = String(embed.author.iconURL);
    }

    const nowIso = new Date(msg.createdTimestamp || Date.now()).toISOString();
    const topicId = `t_dc_${msg.id}`;
    const payload = {
      coleccion: "foro_temas",
      id: topicId,
      datos: {
        id: topicId,
        titulo,
        cuerpo,
        imagenes: uniqueImages,
        fijado: false,
        cerrado: false,
        vistas: 1,
        prefijo,
        seccion,
        origen: "discord",
        discordMessageId: msg.id,
        discordChannelId: msg.channelId,
        autorRol: "usuario",
        autorUid: `discord_${msg.author?.id || "bot"}`,
        autorNombre,
        autorAvatar,
        creadoEn: nowIso,
        actualizadoEn: nowIso,
        etiquetas: ["discord", isCargas ? "cargas" : "sugerencia"],
        reacciones: 0,
        respuestas: 0,
        autorMensajes: 1,
        ultimaRespuestaEn: nowIso,
        ultimaRespuestaAutor: autorNombre,
      },
    };

    const res = await fetch(SUPABASE_REST_URL, {
      method: "POST",
      headers: {
        apikey: SUPABASE_PUB_KEY,
        Authorization: `Bearer ${SUPABASE_PUB_KEY}`,
        "Content-Type": "application/json",
        Prefer: "resolution=merge-duplicates,return=minimal",
      },
      body: JSON.stringify(payload),
    });
    if (res.ok) {
      console.log(`[ForoSync] Sugerencia sincronizada: ${topicId} (${titulo}) · imgs=${uniqueImages.length}`);
      if (typeof msg.react === "function") {
        msg.react("👍").catch(() => null);
        msg.react("👎").catch(() => null);
      }
      return true;
    }
    return false;
  } catch (err) {
    console.warn("[ForoSync] Error sincronizando sugerencia:", err.message);
    return false;
  }
}

async function upsertSupabaseCol(coleccion, id, datos) {
  const res = await fetch(SUPABASE_REST_URL, {
    method: "POST",
    headers: {
      apikey: SUPABASE_PUB_KEY,
      Authorization: `Bearer ${SUPABASE_PUB_KEY}`,
      "Content-Type": "application/json",
      Prefer: "resolution=merge-duplicates,return=minimal",
    },
    body: JSON.stringify({ coleccion, id, datos }),
  });
  return res.ok;
}

function extractImagesFromMessage(msg) {
  const images = [];
  if (msg.attachments && typeof msg.attachments.values === "function") {
    for (const att of msg.attachments.values()) {
      const u = String(att.url || "").trim();
      const ct = String(att.contentType || "").toLowerCase();
      if (u && (ct.startsWith("image/") || /\.(png|jpe?g|webp|gif)(\?|$)/i.test(u))) {
        images.push(u);
      }
    }
  }
  const embed = Array.isArray(msg.embeds) && msg.embeds.length ? msg.embeds[0] : null;
  if (embed && embed.image && embed.image.url) images.push(String(embed.image.url));
  return [...new Set(images)];
}

function extractYouTubeUrl(text) {
  const m = String(text || "").match(/https?:\/\/(?:www\.)?(?:youtube\.com\/(?:watch\?[^\s]+|shorts\/[^\s]+|live\/[^\s]+)|youtu\.be\/[^\s]+)/i);
  return m ? m[0] : "";
}

async function syncMediaToWeb(msg, botUserId) {
  try {
    if (!msg || !MEDIA_CHANNEL_IDS.has(msg.channelId)) return false;
    if (botUserId && msg.author?.id === botUserId) return false;
    const raw = String(msg.content || "").trim();
    const author = msg.member?.displayName || msg.author?.globalName || msg.author?.username || "Comunidad";
    const ts = msg.createdTimestamp || Date.now();
    const imgs = extractImagesFromMessage(msg);
    const yt = extractYouTubeUrl(raw);
    let synced = false;

    if (imgs.length) {
      const title = raw.replace(/https?:\/\/\S+/g, "").split(/\r?\n/)[0].trim().slice(0, 80) || "Captura de la comunidad";
      for (let i = 0; i < imgs.length; i++) {
        const id = `dc_${msg.id}_${i}`;
        const ok = await upsertSupabaseCol("gallery_images", id, {
          id,
          url: imgs[i],
          titulo: title,
          categoria: msg.channelId === "1475959386806550660" ? "clips" : "comunidad",
          autor: author,
          createdAt: ts,
          origen: "discord",
        });
        if (ok) synced = true;
      }
    }
    if (yt) {
      const title = raw.replace(/https?:\/\/\S+/g, "").split(/\r?\n/)[0].trim().slice(0, 80) || "Video de la comunidad";
      const id = `dc_vid_${msg.id}`;
      const ok = await upsertSupabaseCol("videos", id, {
        id,
        url: yt,
        titulo: title,
        autor: author,
        createdAt: ts,
        origen: "discord",
      });
      if (ok) synced = true;
    }
    if (synced) {
      console.log(`[MediaSync] Multimedia sincronizada: ${msg.id} (imgs=${imgs.length}, yt=${Boolean(yt)})`);
      if (typeof msg.react === "function") msg.react("📸").catch(() => null);
    }
    return synced;
  } catch (err) {
    console.warn("[MediaSync] Error:", err.message);
    return false;
  }
}

async function syncChangelogToWeb(msg, botUserId) {
  try {
    if (!msg || !CHANGELOG_CHANNEL_IDS.has(msg.channelId)) return false;
    if (botUserId && msg.author?.id === botUserId) return false;
    const embed = Array.isArray(msg.embeds) && msg.embeds.length ? msg.embeds[0] : null;
    const body = String(msg.content || embed?.description || "").trim();
    if (body.length < 15) return false;
    const imgs = extractImagesFromMessage(msg);
    const firstLine = (embed?.title || body.split(/\r?\n/)[0] || "Actualización").replace(/[*_#`>]/g, "").trim();
    const title = firstLine.slice(0, 110);
    const vMatch = (title + " " + body).match(/\bv?\d+\.\d+(?:\.\d+)?\b/i);
    const version = vMatch ? (vMatch[0].startsWith("v") || vMatch[0].startsWith("V") ? vMatch[0] : "v" + vMatch[0]) : GAME_VERSION;
    const nowIso = new Date(msg.createdTimestamp || Date.now()).toISOString();
    const ts = msg.createdTimestamp || Date.now();
    const author = msg.member?.displayName || msg.author?.globalName || msg.author?.username || "Panter Studio";

    const updId = `dc_upd_${msg.id}`;
    await upsertSupabaseCol("actualizaciones_studio", updId, {
      id: updId,
      title,
      summary: body.replace(/[*_#`>]/g, "").replace(/\s+/g, " ").trim().slice(0, 200),
      body,
      version,
      category: "Actualización",
      image_url: imgs[0] || "",
      author,
      created_at: ts,
      created_iso: nowIso,
      origen: "discord",
    });

    const foroId = `t_dc_upd_${msg.id}`;
    const foroBody = body + (imgs.length ? "\n\n" + imgs.map((u) => `[img]${u}[/img]`).join("\n") : "");
    await upsertSupabaseCol("foro_temas", foroId, {
      id: foroId,
      titulo: title,
      cuerpo: foroBody,
      imagenes: imgs,
      fijado: false,
      cerrado: false,
      vistas: 1,
      prefijo: "ANUNCIO",
      seccion: "anuncios",
      origen: "discord",
      autorRol: "founder_ceo",
      autorUid: `discord_${msg.author?.id || "bot"}`,
      autorNombre: author,
      autorAvatar: msg.author?.displayAvatarURL?.({ size: 256 }) || "",
      creadoEn: nowIso,
      actualizadoEn: nowIso,
      etiquetas: ["actualizacion", version],
      reacciones: 0,
      respuestas: 0,
      autorMensajes: 1,
      ultimaRespuestaEn: nowIso,
      ultimaRespuestaAutor: author,
    });
    console.log(`[ChangelogSync] Publicado en Actualizaciones + Foro: ${updId} (${version})`);
    if (typeof msg.react === "function") msg.react("🚀").catch(() => null);
    return true;
  } catch (err) {
    console.warn("[ChangelogSync] Error:", err.message);
    return false;
  }
}

async function syncSuggestionVotes(reaction) {
  try {
    const msg = reaction.message.partial ? await reaction.message.fetch() : reaction.message;
    if (!msg || !SUGGESTION_CHANNEL_IDS.has(msg.channelId)) return;
    const up = msg.reactions.cache.get("👍")?.count || 0;
    const down = msg.reactions.cache.get("👎")?.count || 0;
    const net = Math.max(0, (up - (up > 0 ? 1 : 0)) - (down - (down > 0 ? 1 : 0)));
    const topicId = `t_dc_${msg.id}`;
    const getRes = await fetch(`${SUPABASE_REST_URL}?coleccion=eq.foro_temas&id=eq.${encodeURIComponent(topicId)}&select=datos`, {
      headers: { apikey: SUPABASE_PUB_KEY, Authorization: `Bearer ${SUPABASE_PUB_KEY}` },
    });
    if (!getRes.ok) return;
    const rows = await getRes.json();
    if (!Array.isArray(rows) || !rows.length) return;
    const datos = Object.assign({}, rows[0].datos || {}, { reacciones: net, votosUp: Math.max(0, up - 1), votosDown: Math.max(0, down - 1) });
    await upsertSupabaseCol("foro_temas", topicId, datos);
  } catch (_) {}
}
const GUILD_ID = process.env.DISCORD_GUILD_ID || "1391998991108935772";

const CATEGORIES = {
  soporte: { label: "Soporte General", emoji: "🛠️", desc: "Dudas, cuenta o ayuda técnica" },
  bug: { label: "Reportar Bug", emoji: "🐞", desc: "Errores en el juego, mapa o vehículos" },
  reporte: { label: "Reportar Jugador", emoji: "⚠️", desc: "Infracciones, anti-rol o trampas" },
  compras: { label: "Compras y Donaciones", emoji: "💎", desc: "Monedas, esmeraldas o Pase Élite" },
  apelacion: { label: "Apelación", emoji: "⚖️", desc: "Revisión de sanciones" },
};

function resolveSupportPersona(category) {
  const c = String(category || "").toLowerCase();
  if (c.includes("bug") || c.includes("desarrollo") || c.includes("reporte") || c.includes("update")) {
    return { name: "Equipo Técnico • Nuestra Tierra", color: 0x38bdf8, avatar: "https://panterstudio.lat/recursos/iconos/maletin.png" };
  }
  if (c.includes("compra") || c.includes("donac")) {
    return { name: "Departamento de Compras • Nuestra Tierra", color: 0x24e07a, avatar: "https://panterstudio.lat/recursos/iconos/esmeralda.png" };
  }
  if (c.includes("apela") || c.includes("sanci") || c.includes("jugador") || c.includes("moder")) {
    return { name: "Equipo de Moderación • Nuestra Tierra", color: 0xc74742, avatar: "https://panterstudio.lat/recursos/iconos/sirena.png" };
  }
  if (c.includes("admin") || c.includes("fundador") || c.includes("ceo")) {
    return { name: "Administración Central • Nuestra Tierra", color: 0xa78bfa, avatar: "https://panterstudio.lat/recursos/iconos/trofeo.png" };
  }
  return { name: "Equipo de Soporte • Nuestra Tierra", color: 0xe0ad47, avatar: "https://panterstudio.lat/recursos/iconos/bot.png" };
}

function createDiscordTicketBot({ token, store, saveStore, addLog, onBugReport }) {
  if (!token) return null;
  if (!Array.isArray(store.discord_tickets)) store.discord_tickets = [];

  const client = new Client({
    intents: [
      GatewayIntentBits.Guilds,
      GatewayIntentBits.GuildMessages,
      GatewayIntentBits.MessageContent,
      GatewayIntentBits.GuildMessageReactions,
    ],
    partials: [Partials.Message, Partials.Channel, Partials.Reaction],
  });

  function findTicketByChannel(channelId) {
    return store.discord_tickets.find((t) => t.channel_id === channelId);
  }

  async function publishPanel(channelId = TICKET_PANEL_CHANNEL_ID) {
    const ch = await client.channels.fetch(channelId);
    if (!ch) throw new Error("Canal de panel no encontrado.");
    const embed = new EmbedBuilder()
      .setTitle("🎫 Centro de Soporte — Nuestra Tierra 2.0")
      .setDescription(
        "¿Necesitas ayuda del equipo de **Panter Studio**?\n" +
        "Selecciona una categoría en el menú inferior para abrir un ticket privado directamente con nuestro centro de soporte."
      )
      .addFields(
        { name: "⏱️ Atención Directa", value: "Tu caso llega en tiempo real al panel del staff.", inline: true },
        { name: "🔒 Privacidad", value: "Solo tú y el equipo autorizado verán este canal.", inline: true }
      )
      .setColor(0xe0ad47)
      .setFooter({ text: "Panter Studio • Sistema Oficial de Tickets" })
      .setTimestamp();

    const menu = new StringSelectMenuBuilder()
      .setCustomId("nt_ticket_open_select")
      .setPlaceholder("Selecciona el motivo de tu ticket...")
      .addOptions(
        Object.entries(CATEGORIES).map(([id, cfg]) => ({
          label: cfg.label,
          value: id,
          description: cfg.desc,
          emoji: cfg.emoji,
        }))
      );

    await ch.send({
      embeds: [embed],
      components: [new ActionRowBuilder().addComponents(menu)],
    });
    return true;
  }

  client.on("interactionCreate", async (interaction) => {
    try {
      if (interaction.isStringSelectMenu() && interaction.customId === "nt_ticket_open_select") {
        const catId = interaction.values[0];
        const cat = CATEGORIES[catId] || CATEGORIES.soporte;
        const modal = new ModalBuilder()
          .setCustomId(`nt_ticket_modal:${catId}`)
          .setTitle(`${cat.emoji} ${cat.label}`.slice(0, 45));

        modal.addComponents(
          new ActionRowBuilder().addComponents(
            new TextInputBuilder()
              .setCustomId("subject")
              .setLabel("Asunto breve")
              .setStyle(TextInputStyle.Short)
              .setMaxLength(90)
              .setRequired(true)
          ),
          new ActionRowBuilder().addComponents(
            new TextInputBuilder()
              .setCustomId("detail")
              .setLabel("Describe tu problema o reporte")
              .setStyle(TextInputStyle.Paragraph)
              .setMaxLength(1000)
              .setRequired(true)
          )
        );
        return await interaction.showModal(modal);
      }

      if (interaction.isModalSubmit() && interaction.customId.startsWith("nt_ticket_modal:")) {
        await interaction.deferReply({ ephemeral: true });
        const catId = interaction.customId.split(":")[1] || "soporte";
        const cat = CATEGORIES[catId] || CATEGORIES.soporte;
        const subject = interaction.fields.getTextInputValue("subject").trim();
        const detail = interaction.fields.getTextInputValue("detail").trim();
        const code = "DS-" + Math.floor(1000 + Math.random() * 9000);
        const cleanUser = interaction.user.username.toLowerCase().replace(/[^a-z0-9]/g, "").slice(0, 12) || "user";

        const channel = await interaction.guild.channels.create({
          name: `ticket-${cleanUser}-${code.slice(-4)}`,
          type: ChannelType.GuildText,
          parent: TICKET_CATEGORY_ID,
          permissionOverwrites: [
            { id: interaction.guild.roles.everyone.id, deny: [PermissionFlagsBits.ViewChannel] },
            {
              id: interaction.user.id,
              allow: [PermissionFlagsBits.ViewChannel, PermissionFlagsBits.SendMessages, PermissionFlagsBits.ReadMessageHistory, PermissionFlagsBits.AttachFiles],
            },
            {
              id: client.user.id,
              allow: [PermissionFlagsBits.ViewChannel, PermissionFlagsBits.SendMessages, PermissionFlagsBits.ManageChannels, PermissionFlagsBits.ReadMessageHistory],
            },
          ],
        });

        const ticket = {
          id: code,
          source: "discord",
          category: cat.label,
          subject,
          player_name: interaction.member?.displayName || interaction.user.username,
          discord_user_id: interaction.user.id,
          channel_id: channel.id,
          status: "abierto",
          assigned_to: "",
          created_at: Date.now(),
          updated_at: Date.now(),
          messages: [
            {
              author: interaction.member?.displayName || interaction.user.username,
              role: "usuario",
              text: `[${subject}] ${detail}`,
              ts: Date.now(),
            },
          ],
        };
        store.discord_tickets.unshift(ticket);
        addLog("discord-ticket", code, `Abierto por ${ticket.player_name} (${cat.label})`, "Discord");
        saveStore();

        const welcome = new EmbedBuilder()
          .setTitle(`${cat.emoji} Ticket ${code} — ${cat.label}`)
          .setDescription(`**Asunto:** ${subject}\n\n${detail}`)
          .addFields(
            { name: "Usuario", value: `<@${interaction.user.id}>`, inline: true },
            { name: "Estado", value: "🟢 Abierto", inline: true }
          )
          .setColor(0xe0ad47)
          .setFooter({ text: "Sincronizado con el Centro de Soporte Nuestra Tierra" })
          .setTimestamp();

        const row = new ActionRowBuilder().addComponents(
          new ButtonBuilder().setCustomId(`nt_t_claim:${code}`).setLabel("Reclamar").setStyle(ButtonStyle.Secondary),
          new ButtonBuilder().setCustomId(`nt_t_close:${code}`).setLabel("Cerrar Ticket").setStyle(ButtonStyle.Danger)
        );

        await channel.send({ content: `<@${interaction.user.id}>`, embeds: [welcome], components: [row] });
        return await interaction.editReply({ content: `✅ Ticket **${code}** creado: <#${channel.id}>` });
      }

      if (interaction.isButton() && interaction.customId.startsWith("nt_t_claim:")) {
        if (!interaction.memberPermissions?.has(PermissionFlagsBits.ManageMessages)) {
          return interaction.reply({ content: "Solo el staff puede reclamar tickets.", ephemeral: true });
        }
        const t = findTicketByChannel(interaction.channelId);
        const persona = resolveSupportPersona(t?.category);
        if (t) {
          t.assigned_to = interaction.member?.displayName || interaction.user.username;
          t.status = "en_proceso";
          t.updated_at = Date.now();
          saveStore();
        }
        return interaction.reply({ content: `🛡️ Caso tomado por **${persona.name}**.` });
      }

      if (interaction.isButton() && interaction.customId.startsWith("nt_t_close:")) {
        await interaction.reply({ content: "🔒 Cerrando ticket y guardando registro en logs..." });
        await closeTicket(interaction.channelId, interaction.member?.displayName || interaction.user.username);
      }
    } catch (err) {
      console.error("[DiscordTickets] Interaction error:", err.message);
      if (interaction.isRepliable() && !interaction.replied && !interaction.deferred) {
        interaction.reply({ content: "❌ Error procesando la solicitud.", ephemeral: true }).catch(() => null);
      }
    }
  });

  client.on("messageCreate", (msg) => {
    // #3 / Foro: Sugerencias + votos 👍/👎
    if (SUGGESTION_CHANNEL_IDS.has(msg.channelId)) {
      syncSuggestionToForum(msg, client.user?.id).catch(() => null);
      return;
    }
    // #1: Galería y Videos automáticos desde Discord
    if (MEDIA_CHANNEL_IDS.has(msg.channelId)) {
      syncMediaToWeb(msg, client.user?.id).catch(() => null);
      return;
    }
    // #2: Changelogs y Actualizaciones -> actualizaciones.html + Foro
    if (CHANGELOG_CHANNEL_IDS.has(msg.channelId)) {
      syncChangelogToWeb(msg, client.user?.id).catch(() => null);
      return;
    }
    // #4: Bugs -> Push en tiempo real a Panel Admin 2.0
    if (msg.channelId === BUGS_CHANNEL_ID && !msg.author?.bot && typeof onBugReport === "function") {
      const author = msg.member?.displayName || msg.author?.username || "Jugador";
      const summary = String(msg.content || "Reporte con adjunto").slice(0, 140);
      onBugReport({
        title: `Reporte de bug · ${author}`,
        body: summary,
        image: "icons/ps_notif_reporte.png",
        tag: `nt-bug-${msg.id}`,
        actions: [{ action: "view_ticket", title: "Revisar" }],
        data: { tab: "tickets" },
      });
      return;
    }
    if (msg.author.bot) return;
    const t = findTicketByChannel(msg.channelId);
    if (!t) return;
    t.messages.push({
      author: msg.member?.displayName || msg.author.username,
      role: "usuario",
      text: msg.content || "[Adjunto]",
      ts: Date.now(),
    });
    t.updated_at = Date.now();
    saveStore();
  });

  // #3: Sincronización de votos (reacciones 👍 / 👎) al Foro
  client.on("messageReactionAdd", (reaction) => {
    syncSuggestionVotes(reaction).catch(() => null);
  });
  client.on("messageReactionRemove", (reaction) => {
    syncSuggestionVotes(reaction).catch(() => null);
  });

  // #5: Estado del servidor en vivo en #ꜱᴛᴀᴛᴜꜱ (diseño rico, sin puerto)
  function updateLiveStatusEmbed() {
    execFile("systemctl", ["show", "nt-dedicated.service", "-p", "ActiveState,ActiveEnterTimestamp", "--value"], async (err, stdout) => {
      const lines = String(stdout || "").trim().split(/\r?\n/);
      const activeState = (lines[0] || "").trim();
      const enteredRaw = (lines[1] || "").trim();
      const online = !err && activeState === "active";
      const enteredMs = enteredRaw ? Date.parse(enteredRaw) : NaN;
      let uptimeStr = "Activo ahora";
      if (online && !Number.isNaN(enteredMs)) {
        const secs = Math.max(0, Math.floor((Date.now() - enteredMs) / 1000));
        const d = Math.floor(secs / 86400);
        const h = Math.floor((secs % 86400) / 3600);
        const m = Math.floor((secs % 3600) / 60);
        uptimeStr = d > 0 ? `${d}d ${h}h ${m}m` : (h > 0 ? `${h}h ${m}m` : `${m}m`);
      }
      const nowUnix = Math.floor(Date.now() / 1000);
      try {
        const ch = await client.channels.fetch(STATUS_CHANNEL_ID);
        if (!ch || !ch.send) return;
        const embed = new EmbedBuilder()
          .setAuthor({
            name: "PANTER STUDIO • NUESTRA TIERRA 2.0",
            iconURL: "https://panterstudio.lat/recursos/PSGD.png",
            url: "https://panterstudio.lat",
          })
          .setTitle(online ? "🟢  SERVIDOR OFICIAL EN LÍNEA" : "🔴  SERVIDOR EN MANTENIMIENTO")
          .setDescription(
            online
              ? "El servidor dedicado **Nuestra Tierra Job Simulator** está encendido y disponible para toda la comunidad.\n\n*Conduce en convoy, prueba tus mapas `.ntmap` y disfruta del tráfico IA en tiempo real.*"
              : "Estamos realizando ajustes y mejoras en el servidor oficial.\nVolveremos en línea muy pronto."
          )
          .addFields(
            { name: "📡 Estado", value: online ? "`ONLINE 24/7`" : "`OFFLINE`", inline: true },
            { name: "🏷️ Versión", value: `\`${GAME_VERSION}\``, inline: true },
            { name: "⏱️ Tiempo activo", value: online ? `\`${uptimeStr}\`` : "`—`", inline: true },
            { name: "🌐 Web Oficial", value: "`Operativa`", inline: true },
            { name: "🎫 Soporte en Vivo", value: "`Activo`", inline: true },
            { name: "🔄 Actualizado", value: `<t:${nowUnix}:R>`, inline: true }
          )
          .setThumbnail("https://panterstudio.lat/recursos/PSGD.png")
          .setImage("https://panterstudio.lat/recursos/imagenes/dron/dron_pueblo_trafico.jpg")
          .setColor(online ? 0x0ea5e9 : 0xef4444)
          .setFooter({ text: "Panter Studio • Monitor en vivo" })
          .setTimestamp();

        const row = new ActionRowBuilder().addComponents(
          new ButtonBuilder().setLabel("Web Oficial").setEmoji("🌐").setStyle(ButtonStyle.Link).setURL("https://panterstudio.lat"),
          new ButtonBuilder().setLabel("Foro e Ideas").setEmoji("💡").setStyle(ButtonStyle.Link).setURL("https://panterstudio.lat/pages/foro.html"),
          new ButtonBuilder().setLabel("Actualizaciones").setEmoji("🚀").setStyle(ButtonStyle.Link).setURL("https://panterstudio.lat/pages/actualizaciones.html"),
          new ButtonBuilder().setLabel("Soporte").setEmoji("🎫").setStyle(ButtonStyle.Link).setURL("https://panterstudio.lat/pages/soporte.html")
        );

        if (store.status_message_id) {
          try {
            const oldMsg = await ch.messages.fetch(store.status_message_id);
            await oldMsg.edit({ embeds: [embed], components: [row] });
            return;
          } catch (_) {}
        }
        const sent = await ch.send({ embeds: [embed], components: [row] });
        store.status_message_id = sent.id;
        saveStore();
      } catch (_) {}
    });
  }

  // Backfill único al iniciar el bot
  client.once("ready", async () => {
    for (const chId of SUGGESTION_CHANNEL_IDS) {
      try {
        const ch = await client.channels.fetch(chId);
        if (!ch || !ch.messages) continue;
        const recent = await ch.messages.fetch({ limit: 8 });
        for (const m of recent.values()) {
          await syncSuggestionToForum(m, client.user?.id);
        }
      } catch (_) {}
    }
    for (const chId of CHANGELOG_CHANNEL_IDS) {
      try {
        const ch = await client.channels.fetch(chId);
        if (!ch || !ch.messages) continue;
        const recent = await ch.messages.fetch({ limit: 5 });
        for (const m of recent.values()) {
          await syncChangelogToWeb(m, client.user?.id);
        }
      } catch (_) {}
    }
    for (const chId of MEDIA_CHANNEL_IDS) {
      try {
        const ch = await client.channels.fetch(chId);
        if (!ch || !ch.messages) continue;
        const recent = await ch.messages.fetch({ limit: 6 });
        for (const m of recent.values()) {
          await syncMediaToWeb(m, client.user?.id);
        }
      } catch (_) {}
    }
    updateLiveStatusEmbed();
    setInterval(updateLiveStatusEmbed, 3 * 60 * 1000);
  });

  async function sendCleanReply(ch, persona, text) {
    try {
      const isThread = typeof ch.isThread === "function" && ch.isThread();
      const targetChannel = isThread ? (ch.parent || await client.channels.fetch(ch.parentId)) : ch;
      if (targetChannel && typeof targetChannel.fetchWebhooks === "function") {
        const hooks = await targetChannel.fetchWebhooks();
        let hook = hooks.find((h) => h.name === "NT Soporte" && h.token);
        if (!hook) {
          hook = await targetChannel.createWebhook({ name: "NT Soporte" });
        }
        await hook.send({
          content: text,
          username: persona.name,
          avatarURL: persona.avatar,
          ...(isThread ? { threadId: ch.id } : {}),
        });
        return;
      }
    } catch (_) {}
    await ch.send({ content: `**[${persona.name}]** ${text}` });
  }

  async function replyToTicket(channelId, _staffName, _rankName, text, categoryHint = "") {
    const ch = await client.channels.fetch(channelId);
    if (!ch) throw new Error("Canal no encontrado en Discord.");
    const t = findTicketByChannel(channelId);
    const persona = resolveSupportPersona(categoryHint || t?.category);
    await sendCleanReply(ch, persona, text);

    if (t) {
      t.messages.push({ author: persona.name, role: "staff", text, ts: Date.now() });
      if (t.status === "abierto") t.status = "en_proceso";
      t.updated_at = Date.now();
      saveStore();
    }
  }

  async function closeTicket(channelId, closedBy) {
    const t = findTicketByChannel(channelId);
    const persona = resolveSupportPersona(t?.category);
    if (t) {
      t.status = "cerrado";
      t.updated_at = Date.now();
      saveStore();
    }
    try {
      const logCh = await client.channels.fetch(TICKET_LOGS_CHANNEL_ID);
      if (logCh && t) {
        const logEmbed = new EmbedBuilder()
          .setTitle(`📋 Ticket Cerrado: ${t.id}`)
          .addFields(
            { name: "Usuario", value: String(t.player_name || "—"), inline: true },
            { name: "Categoría", value: String(t.category || "—"), inline: true },
            { name: "Atendido por", value: persona.name, inline: true },
            { name: "Mensajes", value: String(t.messages?.length || 0), inline: true }
          )
          .setColor(0xc74742)
          .setTimestamp();
        await logCh.send({ embeds: [logEmbed] });
      }
    } catch (_) {}

    try {
      const ch = await client.channels.fetch(channelId);
      if (ch) {
        setTimeout(() => ch.delete(`Ticket cerrado (${closedBy || "Soporte"})`).catch(() => null), 4000);
      }
    } catch (_) {}
  }

  client.login(token).then(() => {
    console.log(`[DiscordTickets] Bot conectado como ${client.user?.tag} (guild ${GUILD_ID})`);
  }).catch((err) => {
    console.error("[DiscordTickets] Error login:", err.message);
  });

  return { client, publishPanel, replyToTicket, closeTicket };
}

module.exports = { createDiscordTicketBot, resolveSupportPersona };
