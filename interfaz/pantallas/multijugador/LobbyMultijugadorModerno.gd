extends Control

# ═══════════════════════════════════════════════════════════════════════
# LobbyMultijugadorModerno.gd — Sala de Espera Multijugador LAN/Online
# ═══════════════════════════════════════════════════════════════════════

const FONT = preload("res://recursos/fonts/Moderniz.otf")
const MAIN_MENU_SCENE = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const MAIN_MENU_FALLBACK = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const GAME_SCENE = "res://mundo/principal/PrincipalMultijugador.tscn"
const EDITOR_MAPAS_SCENE = "res://mundo/editor_mapas/EditorMapas.tscn"
const HUB_MAPAS_SCENE = "res://mundo/editor_mapas/HubEditorMapas.tscn"
const RepositorioComunidad = preload("res://mundo/editor_mapas/RepositorioMapasComunidad.gd")
const MAX_JUGADORES: int = 6

## Links directos (Discord / Imgur / PNG / JPG / WEBP) para el fondo de cada espacio (1..6).
## También se lee automáticamente `DatosUsuario.tarjeta_url` si existe para el jugador local.
const TARJETAS_FONDO_SLOTS: Dictionary = {
	1: "",
	2: "",
	3: "",
	4: "",
	5: "",
	6: ""
}

const C_BG_PANEL := Color(0.06, 0.07, 0.08, 0.95)
const C_BG_CARD := Color(0.09, 0.10, 0.12, 0.90)
const C_BG_CARD_SELF := Color(0.13, 0.11, 0.08, 0.94)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_BORDER_SUBTLE := Color(0.78, 0.81, 0.85, 0.12)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_ONLINE := Color(0.28, 0.88, 0.54, 1.0)
const C_TEXT_MAIN := Color(0.92, 0.94, 0.96, 1.0)
const C_TEXT_MUTED := Color(0.56, 0.60, 0.66, 0.92)

@onready var network = get_node_or_null("/root/Network")
@onready var players_manager = get_node_or_null("/root/PlayersManager")

@onready var lbl_titulo: Label = $Margin/MainCard/VBox/Header/VBoxTitle/Titulo
@onready var lbl_subtitulo: Label = $Margin/MainCard/VBox/Header/VBoxTitle/Subtitulo
@onready var badge_ip: Label = $Margin/MainCard/VBox/Header/BadgeIP
@onready var lbl_status: Label = $Margin/MainCard/VBox/StatusBanner/LabelStatus

@onready var panel_salas: PanelContainer = $Margin/MainCard/VBox/Body/PanelSalas
@onready var lista_salas: VBoxContainer = $Margin/MainCard/VBox/Body/PanelSalas/Scroll/ListaSalas

@onready var panel_jugadores: PanelContainer = $Margin/MainCard/VBox/Body/PanelJugadores
@onready var lista_jugadores: VBoxContainer = $Margin/MainCard/VBox/Body/PanelJugadores/Scroll/ListaJugadores

@onready var btn_volver: Button = $Margin/MainCard/VBox/Header/BtnVolver
@onready var btn_crear_sala: Button = $Margin/MainCard/VBox/Body/Sidebar/BtnCrearSala
@onready var btn_unirse_ip: Button = $Margin/MainCard/VBox/Body/Sidebar/BtnUnirseIP
@onready var btn_iniciar: Button = $Margin/MainCard/VBox/Body/Sidebar/BtnIniciarJuego
@onready var btn_salir: Button = $Margin/MainCard/VBox/Body/Sidebar/BtnSalirSala

# Modales
@onready var modal_crear: ColorRect = $ModalCrear
@onready var input_nombre_sala: LineEdit = $ModalCrear/Center/Panel/VBox/InputNombreSala
@onready var option_cupos: OptionButton = $ModalCrear/Center/Panel/VBox/OptionCupos
@onready var btn_confirmar_crear: Button = $ModalCrear/Center/Panel/VBox/HBoxBtns/BtnConfirmarCrear
@onready var btn_cancelar_crear: Button = $ModalCrear/Center/Panel/VBox/HBoxBtns/BtnCancelarCrear

@onready var modal_unirse: ColorRect = $ModalUnirse
@onready var input_ip: LineEdit = $ModalUnirse/Center/Panel/VBox/InputIP
@onready var input_puerto: LineEdit = $ModalUnirse/Center/Panel/VBox/InputPuerto
@onready var btn_confirmar_unirse: Button = $ModalUnirse/Center/Panel/VBox/HBoxBtns/BtnConfirmarUnirse
@onready var btn_cancelar_unirse: Button = $ModalUnirse/Center/Panel/VBox/HBoxBtns/BtnCancelarUnirse

var _salas_cache: Array = []
var _mapa_ruta: String = ""
var _mapa_nombre: String = ""
var _repo_comunidad: Node = null
var _modal_comprar_mapa: CanvasLayer = null
var _material_circular: ShaderMaterial = null
var _tarjeta_cache: Dictionary = {} # url -> Texture2D
var _tarjetas_descargando: Dictionary = {} # url -> Array[TextureRect]

func _ready() -> void:
	_mapa_ruta = str(Engine.get_meta("nt_mp_mapa_ruta", ""))
	_mapa_nombre = str(Engine.get_meta("nt_mp_mapa_nombre", ""))
	var auto_crear := bool(Engine.get_meta("nt_mp_auto_crear_sala", false))
	Engine.set_meta("nt_mp_auto_crear_sala", false)
	if _mapa_nombre != "" and is_instance_valid(lbl_subtitulo):
		lbl_subtitulo.text = "MAPA SELECCIONADO: " + _mapa_nombre.to_upper()
	elif is_instance_valid(lbl_subtitulo):
		lbl_subtitulo.text = "UNETE A UNA SALA ACTIVA • CREA SALAS DESDE EL CENTRO DE MAPAS"
	option_cupos.clear()
	option_cupos.add_item("2 CONDUCTORES", 2)
	option_cupos.add_item("3 CONDUCTORES", 3)
	option_cupos.add_item("4 CONDUCTORES", 4)
	option_cupos.add_item("5 CONDUCTORES", 5)
	option_cupos.add_item("6 CONDUCTORES (MÁX)", 6)
	option_cupos.selected = 4

	var mi_ip = network.get_ip_address() if network else "127.0.0.1"
	badge_ip.text = "EN LÍNEA • " + mi_ip
	lbl_status.text = "CONECTANDO AL SERVIDOR DE CONVOY..."
	btn_unirse_ip.text = "UNIRSE POR CÓDIGO"
	input_puerto.visible = false

	_estilizar_controles()

	btn_volver.pressed.connect(_on_volver_pressed)
	btn_crear_sala.pressed.connect(_on_crear_sala_abrir)
	btn_unirse_ip.pressed.connect(_on_unirse_ip_abrir)
	btn_iniciar.pressed.connect(_on_iniciar_partida_pressed)
	btn_salir.pressed.connect(_on_salir_sala_pressed)

	btn_confirmar_crear.pressed.connect(_on_crear_sala_confirmar)
	btn_cancelar_crear.pressed.connect(func(): modal_crear.visible = false)

	btn_confirmar_unirse.pressed.connect(_on_unirse_ip_confirmar)
	btn_cancelar_unirse.pressed.connect(func(): modal_unirse.visible = false)

	panel_salas.visible = true
	panel_jugadores.visible = false
	btn_iniciar.visible = false
	btn_salir.visible = false
	# Solo se permite crear sala cuando se entra desde un mapa en el Centro de Mapas
	btn_crear_sala.visible = (_mapa_ruta != "" or _mapa_nombre != "")

	if network:
		if not network.salas_lan_actualizadas.is_connected(_on_salas_actualizadas):
			network.salas_lan_actualizadas.connect(_on_salas_actualizadas)
		if not network.lista_jugadores_actualizada.is_connected(_on_jugadores_actualizados):
			network.lista_jugadores_actualizada.connect(_on_jugadores_actualizados)
		if not network.sala_creada_exito.is_connected(_on_sala_creada_exito):
			network.sala_creada_exito.connect(_on_sala_creada_exito)
		if not network.conectado_a_sala.is_connected(_on_conectado_exito):
			network.conectado_a_sala.connect(_on_conectado_exito)
		if not network.error_red.is_connected(_on_error_red):
			network.error_red.connect(_on_error_red)
		if network.has_signal("estado_senalizacion_cambiado") and not network.estado_senalizacion_cambiado.is_connected(_on_estado_senalizacion):
			network.estado_senalizacion_cambiado.connect(_on_estado_senalizacion)
		if auto_crear and (_mapa_nombre != "" or _mapa_ruta != ""):
			var datos = get_node_or_null("/root/DatosUsuario")
			var usr := String(datos.nombre_usuario).to_upper() if datos and "nombre_usuario" in datos else "CONDUCTOR"
			var nombre_sala := (_mapa_nombre.to_upper() + " • " + usr) if _mapa_nombre != "" else ("CONVOY DE " + usr)
			lbl_status.text = "CREANDO SALA AUTOMÁTICAMENTE PARA '%s'..." % _mapa_nombre.to_upper()
			lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
			network.conectar_senalizacion()
			network.crear_sala_webrtc(nombre_sala, MAX_JUGADORES, _mapa_nombre, _mapa_ruta)
		else:
			network.iniciar_escucha_lan()

	_renderizar_salas()
	_animar_entrada_lobby()

func _animar_entrada_lobby() -> void:
	var card := get_node_or_null("Margin/MainCard") as Control
	if not card:
		return
	card.modulate.a = 0.0
	card.scale = Vector2(0.94, 0.94)
	card.pivot_offset = card.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _exit_tree() -> void:
	if network and network.has_method("detener_escucha_lan"):
		network.detener_escucha_lan()

func _estilizar_controles() -> void:
	_aplicar_estilo_boton(btn_crear_sala, C_AMBER, 22, true)
	_aplicar_estilo_boton(btn_unirse_ip, C_AMBER, 22, false)
	_aplicar_estilo_boton(btn_iniciar, C_ONLINE, 24, true)
	_aplicar_estilo_boton(btn_salir, C_CRIMSON, 22, false)
	_aplicar_estilo_boton(btn_volver, C_CRIMSON, 18, false)

	_asignar_icono_solo(btn_iniciar, "res://recursos/botones/ico_iniciar_convoy.svg", 54, C_ONLINE, "Iniciar Partida (Host)")
	_asignar_icono_solo(btn_salir, "res://recursos/botones/ico_salir_sala.svg", 50, C_CRIMSON, "Salir de la Sala")

	_aplicar_estilo_boton(btn_confirmar_crear, C_AMBER, 22, true)
	_aplicar_estilo_boton(btn_cancelar_crear, C_CRIMSON, 22, false)
	_aplicar_estilo_boton(btn_confirmar_unirse, C_AMBER, 22, true)
	_aplicar_estilo_boton(btn_cancelar_unirse, C_CRIMSON, 22, false)

	var banner := get_node_or_null("Margin/MainCard/VBox/StatusBanner") as PanelContainer
	if banner:
		var sb_banner := StyleBoxFlat.new()
		sb_banner.bg_color = C_BG_CARD
		sb_banner.set_border_width_all(1)
		sb_banner.border_color = C_BORDER_SUBTLE
		sb_banner.set_corner_radius_all(10)
		sb_banner.content_margin_left = 18.0
		sb_banner.content_margin_right = 18.0
		sb_banner.content_margin_top = 10.0
		sb_banner.content_margin_bottom = 10.0
		banner.add_theme_stylebox_override("panel", sb_banner)

	var input_style := StyleBoxFlat.new()
	input_style.bg_color = Color(0.05, 0.06, 0.07, 0.95)
	input_style.set_border_width_all(1)
	input_style.border_color = C_BORDER_FROST
	input_style.set_corner_radius_all(10)
	input_style.content_margin_left = 18
	input_style.content_margin_right = 18
	input_style.content_margin_top = 10
	input_style.content_margin_bottom = 10

	var input_focus := input_style.duplicate() as StyleBoxFlat
	input_focus.border_color = C_AMBER

	for inp in [input_nombre_sala, option_cupos, input_ip, input_puerto]:
		inp.add_theme_font_override("font", FONT)
		inp.add_theme_font_size_override("font_size", 20)
		inp.add_theme_color_override("font_color", C_TEXT_MAIN)
		inp.add_theme_stylebox_override("normal", input_style)
		inp.add_theme_stylebox_override("focus", input_focus)

	_estilizar_scrollbars()

func _estilizar_scrollbars() -> void:
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.85)
	sb_track.set_border_width_all(1)
	sb_track.border_color = C_BORDER_SUBTLE
	sb_track.set_corner_radius_all(8)
	sb_track.content_margin_left = 3
	sb_track.content_margin_right = 3

	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.88, 0.68, 0.28, 0.55)
	sb_grab.set_border_width_all(1)
	sb_grab.border_color = Color(0.88, 0.68, 0.28, 0.85)
	sb_grab.set_corner_radius_all(8)

	var sb_grab_hov := sb_grab.duplicate() as StyleBoxFlat
	sb_grab_hov.bg_color = Color(0.88, 0.68, 0.28, 0.88)

	var sb_grab_prs := sb_grab.duplicate() as StyleBoxFlat
	sb_grab_prs.bg_color = Color(1.0, 0.78, 0.35, 1.0)

	for sc_path in ["Margin/MainCard/VBox/Body/PanelSalas/Scroll", "Margin/MainCard/VBox/Body/PanelJugadores/Scroll"]:
		var sc := get_node_or_null(sc_path) as ScrollContainer
		if sc:
			var vb := sc.get_v_scroll_bar()
			if vb:
				vb.custom_minimum_size = Vector2(16, 0)
				vb.add_theme_stylebox_override("scroll", sb_track)
				vb.add_theme_stylebox_override("grabber", sb_grab)
				vb.add_theme_stylebox_override("grabber_highlight", sb_grab_hov)
				vb.add_theme_stylebox_override("grabber_pressed", sb_grab_prs)

func _aplicar_estilo_boton(btn: Button, color: Color, font_size: int, destacado: bool = false) -> void:
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", font_size)

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(color.r * 0.22, color.g * 0.22, color.b * 0.22, 0.92) if destacado else Color(0.08, 0.09, 0.11, 0.78)
	norm.set_border_width_all(1)
	norm.border_color = color if destacado else C_BORDER_FROST
	norm.set_corner_radius_all(10)
	norm.shadow_color = Color(0, 0, 0, 0.42)
	norm.shadow_size = 5
	norm.shadow_offset = Vector2(0, 2)
	norm.content_margin_left = 20
	norm.content_margin_right = 20

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(color.r * 0.34, color.g * 0.34, color.b * 0.34, 0.96)
	hov.border_color = color

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(color.r * 0.44, color.g * 0.44, color.b * 0.44, 0.98)
	prs.border_color = color

	btn.add_theme_color_override("font_color", color if not destacado else C_TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", C_TEXT_MAIN)
	btn.add_theme_color_override("font_pressed_color", C_TEXT_MAIN)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)

func _asignar_icono_solo(btn: Button, ruta_svg: String, max_px: int, acento: Color, tip: String) -> void:
	if not is_instance_valid(btn):
		return
	btn.text = ""
	btn.tooltip_text = tip
	btn.custom_minimum_size = Vector2(0, 96)

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(acento.r * 0.16, acento.g * 0.16, acento.b * 0.16, 0.90)
	norm.set_border_width_all(2)
	norm.border_color = Color(acento.r, acento.g, acento.b, 0.72)
	norm.set_corner_radius_all(14)
	norm.shadow_color = Color(acento.r, acento.g, acento.b, 0.24)
	norm.shadow_size = 10
	norm.shadow_offset = Vector2(0, 4)

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(acento.r * 0.28, acento.g * 0.28, acento.b * 0.28, 0.96)
	hov.border_color = acento
	hov.shadow_color = Color(acento.r, acento.g, acento.b, 0.42)
	hov.shadow_size = 14

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(acento.r * 0.38, acento.g * 0.38, acento.b * 0.38, 1.0)
	prs.border_color = Color.WHITE

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)

	if ResourceLoader.exists(ruta_svg):
		var tex := load(ruta_svg) as Texture2D
		if tex:
			btn.icon = tex
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.add_theme_constant_override("icon_max_width", max_px)

func _on_estado_senalizacion(conectado: bool, mensaje: String) -> void:
	if network and network.current_room_code != "":
		return
	var msg_limpio := mensaje.replace("WebRTC P2P", "Convoy Online").replace("WEBRTC P2P", "CONVOY ONLINE").replace("WebRTC", "Online").replace("WEBRTC", "ONLINE")
	lbl_status.text = msg_limpio
	lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95) if conectado else Color(0.95, 0.55, 0.25))

func _on_crear_sala_abrir() -> void:
	var datos = get_node_or_null("/root/DatosUsuario")
	var usr = String(datos.nombre_usuario).to_upper() if datos and "nombre_usuario" in datos else "CONDUCTOR"
	input_nombre_sala.text = (_mapa_nombre.to_upper() + " • " + usr) if _mapa_nombre != "" else ("CONVOY DE " + usr)
	_mostrar_modal_suave(modal_crear)

func _on_crear_sala_confirmar() -> void:
	var max_p = option_cupos.get_item_id(option_cupos.selected)
	max_p = clampi(max_p if max_p > 0 else MAX_JUGADORES, 2, MAX_JUGADORES)
	var nombre = input_nombre_sala.text.strip_edges()
	modal_crear.visible = false

	lbl_status.text = "CREANDO SALA DE CONVOY..."
	lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	var datos = get_node_or_null("/root/DatosUsuario")
	if players_manager and datos and "nombre_usuario" in datos:
		players_manager.player_name = datos.nombre_usuario

	if network:
		network.crear_sala_webrtc(nombre, max_p, _mapa_nombre, _mapa_ruta)

func _on_sala_creada_exito(info: Dictionary) -> void:
	var code := String(info.get("room_code", ""))
	var nombre := String(info.get("room_name", "SALA DE CONVOY"))
	var max_p := int(info.get("max_players", MAX_JUGADORES))
	lbl_titulo.text = nombre.to_upper()
	lbl_status.text = "SALA ACTIVA • CÓDIGO: %s • CUPO: %d" % [code, max_p]
	lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))

	panel_salas.visible = false
	panel_jugadores.visible = true
	btn_iniciar.visible = true
	btn_iniciar.text = ""
	btn_salir.visible = true
	btn_salir.text = ""
	btn_crear_sala.visible = false
	btn_unirse_ip.visible = false

	_actualizar_ui_jugadores(network.nombres_jugadores if network else {})

func _on_unirse_ip_abrir() -> void:
	input_ip.text = ""
	input_ip.placeholder_text = "CÓDIGO DE SALA (EJ: A7K9P2)"
	_mostrar_modal_suave(modal_unirse)

func _on_unirse_ip_confirmar() -> void:
	var code = input_ip.text.strip_edges().to_upper()
	if code == "":
		lbl_status.text = "INGRESA EL CÓDIGO DE LA SALA"
		lbl_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.2))
		return

	modal_unirse.visible = false
	lbl_status.text = "CONECTANDO A LA SALA %s..." % code
	lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))

	if network:
		network.unirse_sala_webrtc(code)

func _mostrar_modal_suave(modal: Control) -> void:
	modal.visible = true
	modal.modulate.a = 0.0
	modal.scale = Vector2(0.92, 0.92)
	modal.pivot_offset = modal.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(modal, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_conectado_exito(_info: Dictionary) -> void:
	lbl_titulo.text = "EN SALA DE ESPERA"
	lbl_status.text = "¡CONECTADO! ESPERANDO A QUE EL HOST INICIE LA RUTA..."
	lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))

	panel_salas.visible = false
	panel_jugadores.visible = true
	btn_iniciar.visible = false
	btn_salir.visible = true
	btn_crear_sala.visible = false
	btn_unirse_ip.visible = false

	var m_name: String = String(network.current_map_name) if network else ""
	if m_name != "" and m_name.to_lower() != "principal":
		lbl_subtitulo.text = "MAPA DE LA SALA: " + m_name.to_upper()
		var ruta_local: String = String(network._resolver_ruta_mapa_local("", m_name)) if network else ""
		if ruta_local == "":
			_mostrar_modal_comprar_mapa(m_name)

func _cerrar_modal_comprar_mapa() -> void:
	if is_instance_valid(_modal_comprar_mapa):
		_modal_comprar_mapa.queue_free()
		_modal_comprar_mapa = null

func _mostrar_modal_comprar_mapa(nombre_mapa: String) -> void:
	_cerrar_modal_comprar_mapa()
	if not is_instance_valid(_repo_comunidad):
		_repo_comunidad = RepositorioComunidad.new()
		add_child(_repo_comunidad)

	var capa := CanvasLayer.new()
	capa.layer = 130
	add_child(capa)
	_modal_comprar_mapa = capa

	var fondo := ColorRect.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.02, 0.03, 0.04, 0.82)
	capa.add_child(fondo)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_right = 14
	sb.corner_radius_bottom_left = 14
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 32)
	mc.add_theme_constant_override("margin_right", 32)
	mc.add_theme_constant_override("margin_top", 28)
	mc.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(mc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	mc.add_child(vb)

	var lbl_t := Label.new()
	lbl_t.text = "MAPA REQUERIDO"
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.add_theme_font_override("font", FONT)
	lbl_t.add_theme_font_size_override("font_size", 32)
	lbl_t.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
	vb.add_child(lbl_t)

	var lbl_msg := Label.new()
	lbl_msg.text = "Debes adquirir este mapa para poder jugar:\n" + nombre_mapa.to_upper()
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg.add_theme_font_size_override("font_size", 22)
	lbl_msg.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 0.95))
	vb.add_child(lbl_msg)

	var lbl_info_compra := Label.new()
	lbl_info_compra.text = ""
	lbl_info_compra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_info_compra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_info_compra.add_theme_font_size_override("font_size", 18)
	lbl_info_compra.add_theme_color_override("font_color", Color(0.95, 0.55, 0.25))
	vb.add_child(lbl_info_compra)

	var btn_comprar := Button.new()
	btn_comprar.text = "COMPRAR MAPA (%d ESMERALDAS)" % RepositorioComunidad.PRECIO_DESCARGA_ESMERALDAS
	btn_comprar.custom_minimum_size = Vector2(0, 60)
	_aplicar_estilo_boton(btn_comprar, Color(0.88, 0.68, 0.28), 22)
	btn_comprar.pressed.connect(func():
		btn_comprar.disabled = true
		btn_comprar.text = "BUSCANDO MAPA EN TIENDA..."
		lbl_info_compra.text = ""
		_repo_comunidad.buscar_mapa_por_nombre_async(nombre_mapa, func(item: Dictionary):
			if not is_instance_valid(btn_comprar):
				return
			if item.is_empty():
				btn_comprar.disabled = false
				btn_comprar.text = "COMPRAR MAPA (%d ESMERALDAS)" % RepositorioComunidad.PRECIO_DESCARGA_ESMERALDAS
				lbl_info_compra.text = "Este mapa es privado o aún no está publicado en Descubrir."
				return
			btn_comprar.text = "DESCARGANDO MAPA..."
			_repo_comunidad.descargar_y_preparar_async(item, func(res: Dictionary):
				if not is_instance_valid(btn_comprar):
					return
				if res.get("exito", false):
					lbl_status.text = "¡MAPA ADQUIRIDO! LISTO PARA JUGAR."
					lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))
					_cerrar_modal_comprar_mapa()
				else:
					btn_comprar.disabled = false
					btn_comprar.text = "COMPRAR MAPA (%d ESMERALDAS)" % RepositorioComunidad.PRECIO_DESCARGA_ESMERALDAS
					lbl_info_compra.text = str(res.get("mensaje", "No se pudo completar la compra."))
			)
		)
	)
	vb.add_child(btn_comprar)

	var btn_salir_modal := Button.new()
	btn_salir_modal.text = "SALIR DE LA SALA"
	btn_salir_modal.custom_minimum_size = Vector2(0, 52)
	_aplicar_estilo_boton(btn_salir_modal, Color(0.78, 0.28, 0.26), 20)
	btn_salir_modal.pressed.connect(func():
		_cerrar_modal_comprar_mapa()
		_on_salir_sala_pressed()
	)
	vb.add_child(btn_salir_modal)

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(360, 170)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_error_red(msg: String) -> void:
	lbl_status.text = msg
	lbl_status.add_theme_color_override("font_color", Color(0.95, 0.25, 0.25))
	panel_salas.visible = true
	panel_jugadores.visible = false
	btn_iniciar.visible = false
	btn_salir.visible = false
	# Solo se permite crear sala cuando se entra desde un mapa en el Centro de Mapas
	btn_crear_sala.visible = (_mapa_ruta != "" or _mapa_nombre != "")
	btn_unirse_ip.visible = true

func _on_salas_actualizadas(salas: Array) -> void:
	_salas_cache = salas
	_renderizar_salas()

func _renderizar_salas() -> void:
	for c in lista_salas.get_children():
		c.queue_free()

	var header = Label.new()
	header.text = "SALAS DE CONVOY DISPONIBLES"
	header.add_theme_font_override("font", FONT)
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	lista_salas.add_child(header)

	if _salas_cache.is_empty():
		var empty = Label.new()
		empty.text = "No hay salas públicas abiertas actualmente.\nPuedes crear una desde el Centro de Mapas o unirte por código."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
		lista_salas.add_child(empty)
		return

	for s in _salas_cache:
		_crear_tarjeta_sala(s)

func _crear_tarjeta_sala(s: Dictionary) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = C_BG_CARD
	style.set_border_width_all(1)
	style.border_color = C_BORDER_FROST
	style.set_corner_radius_all(12)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)

	var dot := Label.new()
	dot.text = "●"
	dot.add_theme_font_size_override("font_size", 16)
	dot.add_theme_color_override("font_color", C_ONLINE if int(s.get("players", 1)) < int(s.get("max_players", 5)) else C_CRIMSON)
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(dot)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)

	var name_lbl := Label.new()
	name_lbl.text = String(s.get("name", "SALA DE CONVOY")).to_upper()
	name_lbl.add_theme_font_override("font", FONT)
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", C_TEXT_MAIN)

	var info_lbl := Label.new()
	var code := String(s.get("code", ""))
	var host_name := String(s.get("host_name", "Anfitrión")).to_upper()
	var m_name := String(s.get("map_name", "Principal")).to_upper()
	var players := int(s.get("players", 1))
	var max_p := int(s.get("max_players", 5))
	info_lbl.text = "MAPA: %s  ·  HOST: %s  ·  CÓDIGO: %s  ·  %d/%d" % [m_name, host_name, code, players, max_p]
	info_lbl.add_theme_font_size_override("font_size", 15)
	info_lbl.add_theme_color_override("font_color", C_TEXT_MUTED)

	vbox.add_child(name_lbl)
	vbox.add_child(info_lbl)
	hbox.add_child(vbox)

	var btn := Button.new()
	btn.text = "UNIRSE" if players < max_p else "LLENA"
	btn.disabled = players >= max_p
	btn.custom_minimum_size = Vector2(150, 54)
	_aplicar_estilo_boton(btn, C_AMBER if players < max_p else C_TEXT_MUTED, 20, players < max_p)
	btn.pressed.connect(func():
		if network:
			lbl_status.text = "CONECTANDO A LA SALA %s..." % code
			network.unirse_sala_webrtc(code)
	)
	hbox.add_child(btn)
	panel.add_child(hbox)
	lista_salas.add_child(panel)

func _on_jugadores_actualizados(nombres: Dictionary) -> void:
	_actualizar_ui_jugadores(nombres)

func _actualizar_ui_jugadores(nombres: Dictionary) -> void:
	for c in lista_jugadores.get_children():
		c.queue_free()

	var cupo: int = int(network.max_players_actual) if network else MAX_JUGADORES
	cupo = clampi(cupo, 1, MAX_JUGADORES)

	var header := Label.new()
	header.text = "CONDUCTORES EN CONVOY (%d / %d)  ·  %d ESPACIOS DISPONIBLES" % [nombres.size(), cupo, maxi(cupo - nombres.size(), 0)]
	header.add_theme_font_override("font", FONT)
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", C_AMBER)
	lista_jugadores.add_child(header)

	var margin_lista := MarginContainer.new()
	margin_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_lista.add_theme_constant_override("margin_right", 14)
	lista_jugadores.add_child(margin_lista)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	margin_lista.add_child(grid)

	var mi_id := multiplayer.get_unique_id() if (is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer()) else 1
	var du := get_node_or_null("/root/DatosUsuario")
	var mi_avatar: Texture2D = null
	if du and "avatar_texture" in du and du.avatar_texture is Texture2D:
		mi_avatar = du.avatar_texture

	var pids := nombres.keys()
	pids.sort_custom(func(a, b):
		if int(a) == 1: return true
		if int(b) == 1: return false
		return int(a) < int(b)
	)

	for slot_idx in range(MAX_JUGADORES):
		if slot_idx < pids.size():
			var pid = pids[slot_idx]
			var es_yo := int(pid) == mi_id
			var es_host := int(pid) == 1
			var nom := String(nombres[pid]).strip_edges()
			if nom.is_empty():
				nom = "Conductor"
			var tex_avatar: Texture2D = mi_avatar if es_yo else null
			grid.add_child(_crear_tarjeta_slot_ocupado(slot_idx + 1, nom, es_yo, es_host, tex_avatar))
		else:
			var habilitado := slot_idx < cupo
			grid.add_child(_crear_tarjeta_slot_vacio(slot_idx + 1, habilitado))

func _obtener_material_circular() -> ShaderMaterial:
	if _material_circular == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float alpha = 1.0 - smoothstep(0.47, 0.5, length(d));
	vec4 col = texture(TEXTURE, UV) * COLOR;
	col.a *= alpha;
	COLOR = col;
}"""
		_material_circular = ShaderMaterial.new()
		_material_circular.shader = sh
	return _material_circular

func _crear_avatar_slot(nombre: String, es_yo: bool, avatar_tex: Texture2D) -> Control:
	var tam := 90.0
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(tam, tam)
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var marco := Panel.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb_marco := StyleBoxFlat.new()
	sb_marco.bg_color = Color(0.11, 0.13, 0.16, 0.96)
	sb_marco.set_border_width_all(2)
	sb_marco.border_color = C_AMBER if es_yo else Color(0.78, 0.81, 0.85, 0.45)
	sb_marco.set_corner_radius_all(int(tam * 0.5))
	marco.add_theme_stylebox_override("panel", sb_marco)
	wrap.add_child(marco)

	var inicial := nombre.substr(0, 1).to_upper()
	var lbl_ini := Label.new()
	lbl_ini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_ini.text = inicial
	lbl_ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_ini.add_theme_font_override("font", FONT)
	lbl_ini.add_theme_font_size_override("font_size", 34)
	lbl_ini.add_theme_color_override("font_color", C_AMBER if es_yo else C_TEXT_MAIN)
	wrap.add_child(lbl_ini)

	if avatar_tex != null:
		var rect := TextureRect.new()
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.offset_left = 3.0
		rect.offset_top = 3.0
		rect.offset_right = -3.0
		rect.offset_bottom = -3.0
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.material = _obtener_material_circular()
		rect.texture = avatar_tex
		lbl_ini.visible = false
		wrap.add_child(rect)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(20, 20)
	dot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dot.offset_left = -20.0
	dot.offset_top = -20.0
	dot.offset_right = 0.0
	dot.offset_bottom = 0.0
	var sb_dot := StyleBoxFlat.new()
	sb_dot.bg_color = C_ONLINE
	sb_dot.set_border_width_all(2)
	sb_dot.border_color = Color(0.06, 0.07, 0.08, 1.0)
	sb_dot.set_corner_radius_all(10)
	sb_dot.shadow_color = Color(C_ONLINE.r, C_ONLINE.g, C_ONLINE.b, 0.55)
	sb_dot.shadow_size = 5
	dot.add_theme_stylebox_override("panel", sb_dot)
	wrap.add_child(dot)

	return wrap

func _crear_tarjeta_slot_ocupado(num_slot: int, nombre: String, es_yo: bool, es_host: bool, avatar_tex: Texture2D) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 195)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.04, 0.96) if es_yo else C_BG_CARD
	sb.set_border_width_all(2 if es_yo else 1)
	sb.border_color = C_AMBER if es_yo else C_BORDER_FROST
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	card.add_theme_stylebox_override("panel", sb)

	var capa_base := Control.new()
	capa_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(capa_base)

	# Imagen de tarjeta cubriendo el 100% del fondo sin deformar la proporción 3:1
	var fondo_tex := TextureRect.new()
	fondo_tex.name = "ImagenTarjeta"
	fondo_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_base.add_child(fondo_tex)
	var url_tarjeta := _resolver_url_tarjeta_slot(num_slot, es_yo)
	if url_tarjeta != "":
		_cargar_imagen_tarjeta_url(url_tarjeta, fondo_tex)

	var velo := ColorRect.new()
	velo.name = "VeloLegibilidad"
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.04, 0.05, 0.07, 0.35)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_base.add_child(velo)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	margin.add_child(hbox)

	# Avatar grande a la izquierda
	hbox.add_child(_crear_avatar_slot(nombre, es_yo, avatar_tex))

	# Información y nombre grande a la derecha
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 5)
	hbox.add_child(vbox)

	var top_meta := HBoxContainer.new()
	top_meta.add_theme_constant_override("separation", 8)
	vbox.add_child(top_meta)

	var lbl_slot := Label.new()
	lbl_slot.text = "ESPACIO %02d" % num_slot
	lbl_slot.add_theme_font_override("font", FONT)
	lbl_slot.add_theme_font_size_override("font_size", 12)
	lbl_slot.add_theme_color_override("font_color", C_TEXT_MUTED)
	top_meta.add_child(lbl_slot)

	if es_host:
		var lbl_host := Label.new()
		lbl_host.text = "·  HOST"
		lbl_host.add_theme_font_override("font", FONT)
		lbl_host.add_theme_font_size_override("font_size", 12)
		lbl_host.add_theme_color_override("font_color", C_AMBER)
		top_meta.add_child(lbl_host)

	var lbl_nom := Label.new()
	lbl_nom.text = nombre.to_upper()
	lbl_nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_nom.add_theme_font_override("font", FONT)
	lbl_nom.add_theme_font_size_override("font_size", 26)
	lbl_nom.add_theme_color_override("font_color", C_AMBER if es_yo else C_TEXT_MAIN)
	vbox.add_child(lbl_nom)

	var lbl_sub := Label.new()
	lbl_sub.text = "● TÚ · LISTO" if es_yo else "● CONECTADO"
	lbl_sub.add_theme_font_override("font", FONT)
	lbl_sub.add_theme_font_size_override("font_size", 13)
	lbl_sub.add_theme_color_override("font_color", C_ONLINE)
	vbox.add_child(lbl_sub)

	return card

func _crear_tarjeta_slot_vacio(num_slot: int, habilitado: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 195)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.10, 0.65) if habilitado else Color(0.05, 0.06, 0.07, 0.45)
	sb.set_border_width_all(1)
	sb.border_color = C_BORDER_FROST if habilitado else C_BORDER_SUBTLE
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	card.add_theme_stylebox_override("panel", sb)

	var fondo_tex := TextureRect.new()
	fondo_tex.name = "ImagenTarjeta"
	fondo_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(fondo_tex)
	var url_tarjeta := _resolver_url_tarjeta_slot(num_slot, false)
	if url_tarjeta != "":
		_cargar_imagen_tarjeta_url(url_tarjeta, fondo_tex)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	margin.add_child(hbox)

	# Círculo grande vacío a la izquierda
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(90, 90)
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var circ := Panel.new()
	circ.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb_c := StyleBoxFlat.new()
	sb_c.bg_color = Color(0.09, 0.10, 0.12, 0.72)
	sb_c.set_border_width_all(1)
	sb_c.border_color = C_BORDER_FROST if habilitado else C_BORDER_SUBTLE
	sb_c.set_corner_radius_all(45)
	circ.add_theme_stylebox_override("panel", sb_c)
	wrap.add_child(circ)

	var lbl_plus := Label.new()
	lbl_plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_plus.text = "+" if habilitado else "×"
	lbl_plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_plus.add_theme_font_override("font", FONT)
	lbl_plus.add_theme_font_size_override("font_size", 32)
	lbl_plus.add_theme_color_override("font_color", C_AMBER if habilitado else C_TEXT_MUTED)
	wrap.add_child(lbl_plus)
	hbox.add_child(wrap)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 5)
	hbox.add_child(vbox)

	var lbl_slot := Label.new()
	lbl_slot.text = "ESPACIO %02d" % num_slot
	lbl_slot.add_theme_font_override("font", FONT)
	lbl_slot.add_theme_font_size_override("font_size", 12)
	lbl_slot.add_theme_color_override("font_color", C_TEXT_MUTED)
	vbox.add_child(lbl_slot)

	var lbl_estado := Label.new()
	lbl_estado.text = "DISPONIBLE" if habilitado else "CERRADO"
	lbl_estado.add_theme_font_override("font", FONT)
	lbl_estado.add_theme_font_size_override("font_size", 22)
	lbl_estado.add_theme_color_override("font_color", C_TEXT_MAIN if habilitado else C_TEXT_MUTED)
	vbox.add_child(lbl_estado)

	var lbl_hint := Label.new()
	lbl_hint.text = "Esperando conductor..." if habilitado else "Cupo no habilitado"
	lbl_hint.add_theme_font_size_override("font_size", 14)
	lbl_hint.add_theme_color_override("font_color", C_TEXT_MUTED)
	vbox.add_child(lbl_hint)

	return card

func _resolver_url_tarjeta_slot(num_slot: int, es_yo: bool) -> String:
	if es_yo:
		var du := get_node_or_null("/root/DatosUsuario")
		if du:
			var u := ""
			if "tarjeta_url" in du:
				u = str(du.get("tarjeta_url")).strip_edges()
			elif du.has_meta("tarjeta_url"):
				u = str(du.get_meta("tarjeta_url")).strip_edges()
			if u == "res://recursos/tarjetas/tarjeta_Alpha.jpg" or (u.is_empty() and "tarjeta_id" in du and str(du.get("tarjeta_id")) == "tarjeta_alpha"):
				u = "res://recursos/tarjetas/Tarjeta_Aplha.jpg"
			if u != "":
				return u
	return str(TARJETAS_FONDO_SLOTS.get(num_slot, "")).strip_edges()

func _normalizar_url_imagen(url_raw: String) -> String:
	var u := url_raw.strip_edges()
	if u.is_empty():
		return ""
	# Si alguien pega un enlace de página de Imgur (ej: https://imgur.com/abc1234), convertir a imagen directa
	if u.begins_with("https://imgur.com/") or u.begins_with("http://imgur.com/"):
		var id_img := u.get_file().get_basename()
		if not id_img.is_empty() and not u.contains("/a/") and not u.contains("/gallery/"):
			return "https://i.imgur.com/%s.png" % id_img
	return u

func _cargar_imagen_tarjeta_url(url_raw: String, rect: TextureRect) -> void:
	var url := _normalizar_url_imagen(url_raw)
	if url.is_empty() or not is_instance_valid(rect):
		return
	if not (url.begins_with("http://") or url.begins_with("https://")):
		if ResourceLoader.exists(url):
			rect.texture = load(url) as Texture2D
		return
	if _tarjeta_cache.has(url):
		rect.texture = _tarjeta_cache[url] as Texture2D
		return
	if _tarjetas_descargando.has(url):
		_tarjetas_descargando[url].append(rect)
		return

	_tarjetas_descargando[url] = [rect]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	var headers := PackedStringArray(["User-Agent: Mozilla/5.0"])
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		var espera: Array = _tarjetas_descargando.get(url, [])
		_tarjetas_descargando.erase(url)
		if status < 200 or status >= 300 or body.is_empty():
			return
		var img := _decodificar_imagen_buffer(body)
		if img == null or img.is_empty():
			return
		var tex := ImageTexture.create_from_image(img)
		_tarjeta_cache[url] = tex
		for target_rect in espera:
			if is_instance_valid(target_rect):
				target_rect.texture = tex
	)
	if http.request(url, headers) != OK:
		http.queue_free()
		_tarjetas_descargando.erase(url)

func _decodificar_imagen_buffer(body: PackedByteArray) -> Image:
	var img := Image.new()
	if img.load_png_from_buffer(body) == OK:
		return img
	if img.load_jpg_from_buffer(body) == OK:
		return img
	if img.load_webp_from_buffer(body) == OK:
		return img
	return null

func _on_iniciar_partida_pressed() -> void:
	var escena := EDITOR_MAPAS_SCENE if (_mapa_ruta != "" or _mapa_nombre != "") else GAME_SCENE
	if network and network.is_host:
		lbl_status.text = "CARGANDO MAPA MULTIJUGADOR..."
		network.iniciar_partida_multijugador(escena, _mapa_nombre, _mapa_ruta)
	else:
		get_tree().change_scene_to_file(escena)

func _on_salir_sala_pressed() -> void:
	_cerrar_modal_comprar_mapa()
	if network:
		network.cerrar_conexion()
		network.iniciar_escucha_lan()

	lbl_titulo.text = "CONVOY ONLINE"
	lbl_status.text = "BUSCANDO SALAS DE CONVOY DISPONIBLES..."
	panel_salas.visible = true
	panel_jugadores.visible = false
	btn_iniciar.visible = false
	btn_salir.visible = false
	# Solo se permite crear sala cuando se entra desde un mapa en el Centro de Mapas
	btn_crear_sala.visible = (_mapa_ruta != "" or _mapa_nombre != "")
	btn_unirse_ip.visible = true
	_renderizar_salas()

func _on_volver_pressed() -> void:
	if network:
		network.detener_escucha_lan()
		network.cerrar_conexion()
	var venia_de_mapa := (_mapa_ruta != "" or _mapa_nombre != "")
	Engine.set_meta("nt_mp_mapa_ruta", "")
	Engine.set_meta("nt_mp_mapa_nombre", "")
	if venia_de_mapa and ResourceLoader.exists(HUB_MAPAS_SCENE):
		get_tree().change_scene_to_file(HUB_MAPAS_SCENE)
		return
	var dest = MAIN_MENU_SCENE if ResourceLoader.exists(MAIN_MENU_SCENE) else MAIN_MENU_FALLBACK
	get_tree().change_scene_to_file(dest)
