extends Control

# ═══════════════════════════════════════════════════════════════════════
# LobbyMultijugadorModerno.gd — Sala de Espera Multijugador LAN/Online
# ═══════════════════════════════════════════════════════════════════════

const FONT = preload("res://recursos/fonts/Moderniz.otf")
const MAIN_MENU_SCENE = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const MAIN_MENU_FALLBACK = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const GAME_SCENE = "res://mundo/principal/PrincipalMultijugador.tscn"
const EDITOR_MAPAS_SCENE = "res://mundo/cargador_mapas/CargadorMapas.tscn"
const HUB_MAPAS_SCENE = "res://mundo/editor_mapas/HubEditorMapas.tscn"
const RepositorioComunidad = preload("res://mundo/editor_mapas/RepositorioMapasComunidad.gd")
const MAX_JUGADORES: int = 10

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

	badge_ip.text = "EN LÍNEA"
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
	if network and network.has_method("precargar_recursos_sala_24_7"):
		network.call_deferred("precargar_recursos_sala_24_7")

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
	_estilizar_boton_unirse_codigo()
	_aplicar_estilo_boton(btn_iniciar, C_ONLINE, 26, true)
	_aplicar_estilo_boton(btn_salir, C_CRIMSON, 22, false)
	_estilizar_y_mover_boton_volver()

	_asignar_icono_y_texto(btn_iniciar, "res://recursos/botones/ico_iniciar_convoy.svg", "JUGAR", 46, C_ONLINE, "Jugar ahora")
	_asignar_icono_y_texto(btn_salir, "res://recursos/botones/ico_salir_sala.svg", "SALIR", 42, C_CRIMSON, "Salir de la Sala")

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

func _estilizar_y_mover_boton_volver() -> void:
	if not is_instance_valid(btn_volver):
		return
	var header_node := btn_volver.get_parent()
	if is_instance_valid(header_node):
		if is_instance_valid(badge_ip) and badge_ip.get_parent() == header_node:
			header_node.move_child(badge_ip, 0)
		header_node.move_child(btn_volver, header_node.get_child_count() - 1)
	btn_volver.custom_minimum_size = Vector2(168, 62)
	btn_volver.add_theme_font_override("font", FONT)
	btn_volver.add_theme_font_size_override("font_size", 22)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.78, 0.28, 0.26, 0.22)
	sb_n.set_border_width_all(2)
	sb_n.border_color = Color(0.78, 0.28, 0.26, 0.85)
	sb_n.set_corner_radius_all(12)
	sb_n.shadow_color = Color(0.78, 0.28, 0.26, 0.22)
	sb_n.shadow_size = 6
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.78, 0.28, 0.26, 0.95)
	sb_h.border_color = Color(1.0, 0.60, 0.58, 1.0)
	sb_h.shadow_size = 10
	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.62, 0.20, 0.18, 1.0)
	btn_volver.add_theme_color_override("font_color", Color(1.0, 0.72, 0.70))
	btn_volver.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn_volver.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	btn_volver.add_theme_stylebox_override("normal", sb_n)
	btn_volver.add_theme_stylebox_override("hover", sb_h)
	btn_volver.add_theme_stylebox_override("pressed", sb_p)

func _estilizar_boton_unirse_codigo() -> void:
	if not is_instance_valid(btn_unirse_ip):
		return
	btn_unirse_ip.text = "UNIRSE POR CÓDIGO"
	btn_unirse_ip.custom_minimum_size = Vector2(0, 96)
	btn_unirse_ip.add_theme_font_override("font", FONT)
	btn_unirse_ip.add_theme_font_size_override("font_size", 22)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.13, 0.11, 0.08, 0.94)
	sb_n.set_border_width_all(2)
	sb_n.border_width_left = 4
	sb_n.border_color = C_AMBER
	sb_n.set_corner_radius_all(14)
	sb_n.shadow_color = Color(0.88, 0.68, 0.28, 0.25)
	sb_n.shadow_size = 8
	sb_n.content_margin_left = 18
	sb_n.content_margin_right = 18
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_h.border_color = Color(1.0, 0.88, 0.56, 1.0)
	sb_h.shadow_size = 12
	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.76, 0.56, 0.20, 1.0)
	btn_unirse_ip.add_theme_color_override("font_color", Color(0.99, 0.86, 0.52))
	btn_unirse_ip.add_theme_color_override("font_hover_color", Color(0.08, 0.06, 0.03))
	btn_unirse_ip.add_theme_color_override("font_pressed_color", Color(0.08, 0.06, 0.03))
	btn_unirse_ip.add_theme_stylebox_override("normal", sb_n)
	btn_unirse_ip.add_theme_stylebox_override("hover", sb_h)
	btn_unirse_ip.add_theme_stylebox_override("pressed", sb_p)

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

func _asignar_icono_y_texto(btn: Button, ruta_svg: String, texto: String, max_px: int, acento: Color, tip: String) -> void:
	if not is_instance_valid(btn):
		return
	btn.text = texto
	btn.tooltip_text = tip
	btn.custom_minimum_size = Vector2(0, 96)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(acento.r * 0.16, acento.g * 0.16, acento.b * 0.16, 0.90)
	norm.set_border_width_all(2)
	norm.border_color = Color(acento.r, acento.g, acento.b, 0.72)
	norm.set_corner_radius_all(14)
	norm.shadow_color = Color(acento.r, acento.g, acento.b, 0.24)
	norm.shadow_size = 10
	norm.shadow_offset = Vector2(0, 4)
	norm.content_margin_left = 26
	norm.content_margin_right = 22

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(acento.r * 0.28, acento.g * 0.28, acento.b * 0.28, 0.96)
	hov.border_color = acento
	hov.shadow_color = Color(acento.r, acento.g, acento.b, 0.42)
	hov.shadow_size = 14

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(acento.r * 0.38, acento.g * 0.38, acento.b * 0.38, 1.0)
	prs.border_color = Color.WHITE

	var dis := norm.duplicate() as StyleBoxFlat
	dis.bg_color = Color(acento.r * 0.08, acento.g * 0.08, acento.b * 0.08, 0.72)
	dis.border_color = Color(acento.r, acento.g, acento.b, 0.28)
	dis.shadow_size = 0

	btn.add_theme_color_override("font_color", C_TEXT_MAIN if acento.g > 0.7 else Color(1.0, 0.72, 0.70))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", C_TEXT_MUTED)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_stylebox_override("disabled", dis)

	if ResourceLoader.exists(ruta_svg):
		var tex := load(ruta_svg) as Texture2D
		if tex:
			btn.icon = tex
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_constant_override("icon_max_width", max_px)
			btn.add_theme_constant_override("h_separation", 14)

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

func _obtener_subtitulo_base() -> String:
	if _mapa_nombre != "":
		return "MAPA SELECCIONADO: " + _mapa_nombre.to_upper()
	return "UNETE A UNA SALA ACTIVA • CREA SALAS DESDE EL CENTRO DE MAPAS"

func _mostrar_seccion_espera() -> void:
	panel_salas.visible = false
	panel_jugadores.visible = true
	btn_crear_sala.visible = false
	btn_unirse_ip.visible = false
	btn_iniciar.visible = true
	btn_iniciar.disabled = false
	btn_iniciar.text = "JUGAR"
	btn_salir.visible = true
	btn_salir.text = "SALIR"
	_actualizar_ui_jugadores(network.nombres_jugadores if network else {})

func _mostrar_seccion_salas() -> void:
	_cerrar_modal_comprar_mapa()
	panel_salas.visible = true
	panel_jugadores.visible = false
	btn_iniciar.visible = false
	btn_iniciar.disabled = false
	btn_salir.visible = false
	# Solo se permite crear sala cuando se entra desde un mapa en el Centro de Mapas
	btn_crear_sala.visible = (_mapa_ruta != "" or _mapa_nombre != "")
	btn_unirse_ip.visible = true
	lbl_titulo.text = "CONVOY ONLINE"
	lbl_subtitulo.text = _obtener_subtitulo_base()

func _on_sala_creada_exito(info: Dictionary) -> void:
	var code := String(info.get("room_code", ""))
	var nombre := String(info.get("room_name", "SALA DE CONVOY"))
	var max_p := int(info.get("max_players", MAX_JUGADORES))
	lbl_titulo.text = "SALA DE ESPERA"
	lbl_subtitulo.text = "SALA: %s%s" % [nombre.to_upper(), ("  •  CÓDIGO: " + code) if code != "" else ""]
	lbl_status.text = "SALA ACTIVA • CÓDIGO: %s • CUPO: %d" % [code, max_p]
	lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))

	_mostrar_seccion_espera()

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

func _on_conectado_exito(info: Dictionary) -> void:
	var es_dedicada: bool = bool(network.is_dedicated_vps) if network else bool(info.get("dedicated", false))
	var nombre_sala := String(info.get("room_name", network.current_room_name if network else "SALA DE CONVOY"))
	var m_name: String = String(network.current_map_name) if network else ""
	var m_path: String = String(network.current_map_path) if network else ""
	lbl_titulo.text = "SALA DE ESPERA"
	lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))
	if es_dedicada:
		lbl_status.text = "CONECTADO A LA SALA OFICIAL 24/7 • LISTO PARA JUGAR"
		lbl_subtitulo.text = "SALA OFICIAL 24/7" + (("  •  MAPA: " + m_name.to_upper()) if m_name != "" else "")
	else:
		lbl_status.text = "¡CONECTADO! ESPERANDO A QUE EL HOST INICIE LA RUTA..."
		lbl_subtitulo.text = "SALA: " + nombre_sala.to_upper() + (("  •  MAPA: " + m_name.to_upper()) if (m_name != "" and m_name.to_lower() != "principal") else "")

	_mostrar_seccion_espera()

	if m_name != "" and m_name.to_lower() != "principal":
		var ruta_local: String = String(network._resolver_ruta_mapa_local(m_path, m_name)) if network else ""
		if ruta_local == "":
			_intentar_preparar_o_mostrar_compra(m_name)

func _intentar_preparar_o_mostrar_compra(nombre_mapa: String) -> void:
	if not is_instance_valid(_repo_comunidad):
		_repo_comunidad = RepositorioComunidad.new()
		add_child(_repo_comunidad)
	lbl_status.text = "VERIFICANDO MAPA EN LA NUBE..."
	_repo_comunidad.buscar_mapa_por_nombre_async(nombre_mapa, func(item: Dictionary):
		if not is_inside_tree():
			return
		var id_mapa := str(item.get("id_mapa", ""))
		if not id_mapa.is_empty() and _repo_comunidad.mapa_ya_comprado(id_mapa):
			lbl_status.text = "DESCARGANDO MAPA DE LA SALA..."
			_repo_comunidad.descargar_y_preparar_async(item, func(res: Dictionary):
				if not is_inside_tree():
					return
				if res.get("exito", false):
					lbl_status.text = "¡MAPA LISTO! ESPERANDO AL HOST..."
					lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))
				else:
					_mostrar_modal_comprar_mapa(nombre_mapa)
			)
		else:
			_mostrar_modal_comprar_mapa(nombre_mapa)
	)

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
	_mostrar_seccion_salas()
	_renderizar_salas()
	lbl_status.text = msg
	lbl_status.add_theme_color_override("font_color", Color(0.95, 0.25, 0.25))

func _on_salas_actualizadas(salas: Array) -> void:
	_salas_cache = salas
	_renderizar_salas()

func _renderizar_salas() -> void:
	for c in lista_salas.get_children():
		c.queue_free()

	var salas_mostrar: Array = []
	var tiene_oficial := false
	var total_en_linea := 0
	for s in _salas_cache:
		if bool(s.get("dedicated", false)) or String(s.get("code", "")) == "OFICIAL":
			tiene_oficial = true
		total_en_linea += int(s.get("players", 0))
		salas_mostrar.append(s)
	if not tiene_oficial:
		salas_mostrar.push_front({
			"code": "OFICIAL",
			"name": "SALA OFICIAL 24/7 · CONVOY",
			"host_name": "SERVIDOR DEDICADO",
			"players": 0,
			"max_players": 10,
			"started": true,
			"dedicated": true,
			"host": network.vps_ip if network else "85.239.244.153",
			"port": 10567,
			"map_name": "Ciudad Prueba Grande",
			"map_path": "res://mundo/editor_mapas/mapas_defecto/ciudad_prueba_grande.ntmap"
		})

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	lista_salas.add_child(header_row)

	var header := Label.new()
	header.text = "SALAS DE CONVOY DISPONIBLES"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_font_override("font", FONT)
	header.add_theme_font_size_override("font_size", 26)
	header.add_theme_color_override("font_color", C_AMBER)
	header_row.add_child(header)

	var resumen_lbl := _crear_chip_sala(
		"%d SALAS  ·  %d CONDUCTORES" % [salas_mostrar.size(), total_en_linea],
		Color(0.11, 0.13, 0.16, 0.92),
		C_BORDER_FROST,
		C_TEXT_MAIN,
		18
	)
	header_row.add_child(resumen_lbl)

	var idx := 0
	for s in salas_mostrar:
		_crear_tarjeta_sala(s, idx)
		idx += 1

func _crear_chip_sala(texto: String, bg: Color, borde: Color, color_texto: Color, font_size: int = 18, usar_punto_parpadeante: bool = false) -> PanelContainer:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(1)
	sb.border_color = borde
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	pill.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)

	if usar_punto_parpadeante:
		var dot := Label.new()
		dot.text = "●"
		dot.add_theme_font_size_override("font_size", font_size)
		dot.add_theme_color_override("font_color", color_texto)
		dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(dot)
		var tw_dot := dot.create_tween().set_loops()
		tw_dot.tween_property(dot, "modulate:a", 0.22, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_dot.tween_property(dot, "modulate:a", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color_texto)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	return pill

const BANNER_SALA_OFICIAL := "res://recursos/ui/sala_oficial_banner.png"
const BANNER_SALA_COMUNIDAD := "res://recursos/ui/sala_comunidad_banner.png"

func _crear_tarjeta_sala(s: Dictionary, indice: int = 0) -> void:
	var code := String(s.get("code", ""))
	var m_name_raw := String(s.get("map_name", "Principal"))
	var m_path := String(s.get("map_path", ""))
	var players := int(s.get("players", 0))
	var max_p := maxi(1, int(s.get("max_players", 10)))
	var es_dedicada := bool(s.get("dedicated", false))
	var en_curso := bool(s.get("started", false))
	var llena := players >= max_p
	var host_ip := String(s.get("host", network.vps_ip if network else "85.239.244.153"))
	var host_port := int(s.get("port", 10567))
	var ocupacion := clampf(float(players) / float(max_p), 0.0, 1.0)
	var color_acento := C_CRIMSON if llena else (C_AMBER if es_dedicada else C_ONLINE)

	# Contenedor principal grande con imagen panorámica recortada
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 260 if es_dedicada else 210)
	panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.96)
	style.set_border_width_all(2 if es_dedicada else 1)
	style.border_color = Color(color_acento.r, color_acento.g, color_acento.b, 0.85 if es_dedicada else 0.48)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 12 if es_dedicada else 6
	style.shadow_offset = Vector2(0, 4)

	var style_hover := style.duplicate() as StyleBoxFlat
	style_hover.border_width_left = 3
	style_hover.border_width_right = 3
	style_hover.border_width_top = 3
	style_hover.border_width_bottom = 3
	style_hover.border_color = Color(color_acento.r, color_acento.g, color_acento.b, 1.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_entered.connect(func():
		panel.add_theme_stylebox_override("panel", style_hover)
	)
	panel.mouse_exited.connect(func():
		panel.add_theme_stylebox_override("panel", style)
	)

	# Imagen de fondo panorámica (sin texto, con degradado oscuro integrado)
	var ruta_banner := BANNER_SALA_OFICIAL if es_dedicada else BANNER_SALA_COMUNIDAD
	var tex := _cargar_textura_banner(ruta_banner)
	if tex:
		var bg_rect := TextureRect.new()
		bg_rect.texture = tex
		bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(bg_rect)

	# Contenido interior con márgenes amplios
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	margin.add_child(hbox)

	# Columna izquierda: Badges superiores + Título grande (sin descripción inferior)
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 14)

	var badges_row := HBoxContainer.new()
	badges_row.add_theme_constant_override("separation", 14)
	if es_dedicada:
		badges_row.add_child(_crear_chip_sala("OFICIAL · 24/7", Color(0.24, 0.17, 0.05, 0.94), C_AMBER, C_AMBER, 20))
	else:
		badges_row.add_child(_crear_chip_sala("SALA P2P", Color(0.08, 0.10, 0.14, 0.92), C_BORDER_FROST, C_TEXT_MAIN, 20))

	if llena:
		badges_row.add_child(_crear_chip_sala("LLENA", Color(0.26, 0.08, 0.08, 0.94), C_CRIMSON, Color(1.0, 0.62, 0.60), 20))
	elif en_curso:
		badges_row.add_child(_crear_chip_sala("EN LÍNEA", Color(0.05, 0.22, 0.12, 0.94), C_ONLINE, C_ONLINE, 20, true))
	else:
		badges_row.add_child(_crear_chip_sala("ESPERANDO", Color(0.10, 0.12, 0.16, 0.92), C_BORDER_FROST, C_TEXT_MUTED, 20))
	vbox.add_child(badges_row)

	var name_lbl := Label.new()
	name_lbl.text = String(s.get("name", "SALA DE CONVOY")).to_upper()
	name_lbl.add_theme_font_override("font", FONT)
	name_lbl.add_theme_font_size_override("font_size", 38 if es_dedicada else 30)
	name_lbl.add_theme_color_override("font_color", Color(0.99, 0.95, 0.84) if es_dedicada else C_TEXT_MAIN)
	name_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	name_lbl.add_theme_constant_override("shadow_offset_x", 0)
	name_lbl.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(name_lbl)
	hbox.add_child(vbox)

	# Bloque derecho: Panel de capacidad + botón grande
	var cap_card := PanelContainer.new()
	cap_card.custom_minimum_size = Vector2(180, 100)
	cap_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_cap := StyleBoxFlat.new()
	sb_cap.bg_color = Color(0.06, 0.07, 0.09, 0.84)
	sb_cap.set_border_width_all(1)
	sb_cap.border_color = C_BORDER_FROST
	sb_cap.set_corner_radius_all(12)
	sb_cap.content_margin_left = 18
	sb_cap.content_margin_right = 18
	sb_cap.content_margin_top = 12
	sb_cap.content_margin_bottom = 12
	cap_card.add_theme_stylebox_override("panel", sb_cap)

	var cap_vb := VBoxContainer.new()
	cap_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_vb.add_theme_constant_override("separation", 8)

	var cap_lbl := Label.new()
	cap_lbl.text = "%d / %d" % [players, max_p]
	cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap_lbl.add_theme_font_override("font", FONT)
	cap_lbl.add_theme_font_size_override("font_size", 28)
	cap_lbl.add_theme_color_override("font_color", C_CRIMSON if llena else C_TEXT_MAIN)
	cap_vb.add_child(cap_lbl)

	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = max_p
	bar.value = players
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.02, 0.03, 0.05, 0.95)
	sb_bg.set_corner_radius_all(5)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = C_CRIMSON if llena else (C_AMBER if ocupacion >= 0.7 else C_ONLINE)
	sb_fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", sb_bg)
	bar.add_theme_stylebox_override("fill", sb_fill)
	cap_vb.add_child(bar)
	cap_card.add_child(cap_vb)
	hbox.add_child(cap_card)

	var btn := Button.new()
	btn.text = "LLENA" if llena else ("ENTRAR" if es_dedicada else "UNIRSE")
	btn.disabled = llena
	btn.custom_minimum_size = Vector2(236, 92)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 28)
	var sb_btn := StyleBoxFlat.new()
	sb_btn.bg_color = Color(0.88, 0.68, 0.28, 0.95) if not llena else Color(0.14, 0.16, 0.19, 0.85)
	sb_btn.set_border_width_all(2)
	sb_btn.border_color = Color(1.0, 0.88, 0.56, 0.95) if not llena else C_BORDER_FROST
	sb_btn.set_corner_radius_all(14)
	sb_btn.shadow_color = Color(0.88, 0.68, 0.28, 0.35) if not llena else Color(0, 0, 0, 0.3)
	sb_btn.shadow_size = 10
	var sb_btn_hover := sb_btn.duplicate() as StyleBoxFlat
	sb_btn_hover.bg_color = Color(0.96, 0.78, 0.36, 1.0)
	sb_btn_hover.shadow_size = 14
	var sb_btn_press := sb_btn.duplicate() as StyleBoxFlat
	sb_btn_press.bg_color = Color(0.76, 0.56, 0.20, 1.0)
	btn.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03) if not llena else C_TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", Color(0.04, 0.03, 0.01))
	btn.add_theme_color_override("font_pressed_color", Color(0.04, 0.03, 0.01))
	btn.add_theme_stylebox_override("normal", sb_btn)
	btn.add_theme_stylebox_override("hover", sb_btn_hover)
	btn.add_theme_stylebox_override("pressed", sb_btn_press)
	btn.add_theme_stylebox_override("disabled", sb_btn)
	btn.pressed.connect(func():
		if network:
			btn.disabled = true
			btn.text = "CONECTANDO..."
			if es_dedicada:
				lbl_status.text = "CONECTANDO AL SERVIDOR OFICIAL 24/7..."
				lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
				network.unirse_servidor_dedicado_enet(host_ip, host_port, m_name_raw, m_path)
			else:
				lbl_status.text = "CONECTANDO A LA SALA %s..." % code
				lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
				network.unirse_sala_webrtc(code)
	)
	hbox.add_child(btn)

	lista_salas.add_child(panel)

	# Entrada animada suave escalonada (Glassmorphism)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(minf(float(indice) * 0.06, 0.25))
	tw.tween_property(panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _cargar_textura_banner(ruta: String) -> Texture2D:
	if _tarjeta_cache.has(ruta):
		return _tarjeta_cache[ruta]
	if ResourceLoader.exists(ruta):
		var tex := load(ruta) as Texture2D
		if tex:
			_tarjeta_cache[ruta] = tex
			return tex
	var abs_path := ProjectSettings.globalize_path(ruta)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			var tex_img := ImageTexture.create_from_image(img)
			_tarjeta_cache[ruta] = tex_img
			return tex_img
	return null

func _on_jugadores_actualizados(nombres: Dictionary) -> void:
	# Fallback para el servidor 24/7: si llega la lista de conectados y aún estamos en la lista de salas, abrir la Sala de Espera.
	if network and network.is_dedicated_vps and network.current_room_code != "" and not panel_jugadores.visible:
		var m_name := String(network.current_map_name)
		lbl_titulo.text = "SALA DE ESPERA"
		lbl_status.text = "CONECTADO A LA SALA OFICIAL 24/7 • LISTO PARA JUGAR"
		lbl_status.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5))
		lbl_subtitulo.text = "SALA OFICIAL 24/7" + (("  •  MAPA: " + m_name.to_upper()) if m_name != "" else "")
		_mostrar_seccion_espera()
		return
	_actualizar_ui_jugadores(nombres)

func _actualizar_ui_jugadores(nombres: Dictionary) -> void:
	for c in lista_jugadores.get_children():
		c.queue_free()

	var cupo: int = int(network.max_players_actual) if network else MAX_JUGADORES
	cupo = clampi(cupo, 1, MAX_JUGADORES)

	var header := Label.new()
	header.text = "PERSONAS CONECTADAS (%d / %d)  ·  %d ESPACIOS DISPONIBLES" % [nombres.size(), cupo, maxi(cupo - nombres.size(), 0)]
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
	if not network:
		return
	# Cliente conectado al servidor dedicado 24/7: entra a la partida que ya está en curso.
	if bool(network.is_dedicated_vps) and not bool(network.is_host):
		var m_name_d := String(network.current_map_name)
		var m_path_d := String(network.current_map_path)
		var escena_d := EDITOR_MAPAS_SCENE if (m_path_d != "" or (m_name_d != "" and m_name_d.to_lower() != "principal")) else GAME_SCENE
		lbl_status.text = "ENTRANDO A LA PARTIDA 24/7..."
		lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		btn_iniciar.disabled = true
		network._cargar_escena_multijugador_local(escena_d, m_name_d, m_path_d)
		return

	var m_name := String(network.current_map_name)
	var m_path := String(network.current_map_path)
	if _mapa_nombre != "" or _mapa_ruta != "":
		m_name = _mapa_nombre
		m_path = _mapa_ruta
	var escena := EDITOR_MAPAS_SCENE if (m_path != "" or (m_name != "" and m_name.to_lower() != "principal")) else GAME_SCENE
	if network.is_host:
		lbl_status.text = "CARGANDO MAPA MULTIJUGADOR..."
		lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		btn_iniciar.disabled = true
		network.iniciar_partida_multijugador(escena, m_name, m_path)
	else:
		lbl_status.text = "SOLICITANDO INICIO DE PARTIDA AL ANFITRIÓN..."
		lbl_status.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		btn_iniciar.disabled = true
		network.solicitar_inicio_partida()
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_inside_tree() and is_instance_valid(btn_iniciar) and panel_jugadores.visible and not bool(network.partida_en_curso):
				btn_iniciar.disabled = false
		)

func _on_salir_sala_pressed() -> void:
	if network:
		network.cerrar_conexion()
		network.iniciar_escucha_lan()

	_mostrar_seccion_salas()
	lbl_status.text = "BUSCANDO SALAS DE CONVOY DISPONIBLES..."
	lbl_status.add_theme_color_override("font_color", Color(0.85, 0.9, 1, 1))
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
