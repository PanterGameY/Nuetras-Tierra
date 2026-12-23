const {
  Client,
  GatewayIntentBits,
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

const TICKET_PANEL_CHANNEL_ID = process.env.DISCORD_PANEL_CHANNEL_ID || "1393794120710885376";
const TICKET_CATEGORY_ID = process.env.DISCORD_SUPPORT_CATEGORY_ID || "1480385700216967168";
const TICKET_LOGS_CHANNEL_ID = process.env.DISCORD_LOGS_CHANNEL_ID || "1524183790442778655";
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

function createDiscordTicketBot({ token, store, saveStore, addLog }) {
  if (!token) return null;
  if (!Array.isArray(store.discord_tickets)) store.discord_tickets = [];

  const client = new Client({
    intents: [
      GatewayIntentBits.Guilds,
      GatewayIntentBits.GuildMessages,
      GatewayIntentBits.MessageContent,
    ],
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
