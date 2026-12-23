extends Control

# ==============================================================================
# PERFIL_MENU.GD - Glassmorphism Cockpit UI Driver Profile
# Sistema de Gestión de Conductor y Credenciales "Nuestra Tierra"
# ==============================================================================

signal nombre_usuario_cambiado(nuevo_nombre: String)
signal avatar_cambiada(nueva_ruta: String)

# Top Bar / Controles Principales
@onready var btn_home: Button = $MainMargin/MainVBox/TopBar/BtnHome
@onready var btn_cerrar_sesion: Button = $MainMargin/MainVBox/TopBar/BtnCerrarSesion
@onready var barra_divisas: BarraDivisas = $MainMargin/MainVBox/TopBar/EconomyPill

# Columna Izquierda: Ficha de Conductor
@onready var label_id_conductor: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HeaderIDRow/LabelIDConductor
@onready var avatar_rect: TextureRect = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/AvatarMarco/Avatar
@onready var labelnombre: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/labelnombre
@onready var label_rango: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/LabelRango
@onready var btn_avatar: Button = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/HBoxBotonesAccion/BtnAvatar
@onready var btn_nick: Button = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/HBoxBotonesAccion/BtnNick
@onready var btn_vestier: Button = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/HBoxBotonesAccion/BtnVestier
@onready var label_nivel: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/VBoxProgreso/HBoxXpInfo/LabelNivel
@onready var label_xp: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/VBoxProgreso/HBoxXpInfo/LabelXp
@onready var progress_bar: ProgressBar = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/VBoxProgreso/ProgressBar
@onready var valor_dinero: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas/CardSaldo/VBox/ValorDinero
@onready var valor_esmeraldas: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas/CardEsmeraldas/VBox/ValorEsmeraldas
@onready var valor_vehiculos: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas/CardVehiculos/VBox/ValorVehiculos
@onready var valor_misiones: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas/CardMisiones/VBox/ValorMisiones

# Licencias
@onready var card_lic_b1: PanelContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias/GridLicencias/CardLicB1
@onready var card_lic_c1: PanelContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias/GridLicencias/CardLicC1
@onready var card_lic_c2: PanelContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias/GridLicencias/CardLicC2
@onready var card_lic_c3: PanelContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias/GridLicencias/CardLicC3

# Logros
@onready var btn_reclamar1: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros/GridLogros/CardLogro1/VBox/BtnReclamar1
@onready var btn_reclamar2: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros/GridLogros/CardLogro2/VBox/BtnReclamar2
@onready var btn_reclamar3: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros/GridLogros/CardLogro3/VBox/BtnReclamar3
@onready var btn_reclamar4: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros/GridLogros/CardLogro4/VBox/BtnReclamar4

# Audio player para feedback de acciones
var sfx_player: AudioStreamPlayer = null

# Rutas persistentes
const RUTA_DEFAULT_AVATAR := "res://interfaz/pantallas/menu_principal/imagenes/default_avatar.svg"
const RUTA_FALLBACK_ICON := "res://icon.svg"
const CONFIG_LOGROS_PATH := "user://logros_reclamados.cfg"
const ARCHIVO_COMPRAS_TIENDA := "user://tienda_compras.cfg"

const CATALOGO_TARJETAS_PERFIL: Array[Dictionary] = [
	{
		"id": "tarjeta_alpha",
		"nombre": "Tarjeta Alpha",
		"sub": "Edición Alpha",
		"ruta": "res://recursos/tarjetas/Tarjeta_Aplha.jpg"
	},
	{
		"id": "tarjeta_gracias",
		"nombre": "Tarjeta Gracias",
		"sub": "Premio Especial",
		"ruta": "res://recursos/tarjetas/Tarjeta_Gracias.jpg"
	},
	{
		"id": "tarjeta_pantera",
		"nombre": "Tarjeta Pantera",
		"sub": "Pase Élite Pantera",
		"ruta": "res://recursos/tarjetas/Tarjeta_Pantera.jpg"
	}
]

var btn_tarjetas: Button = null
var _panel_tarjetas_grande: PanelContainer = null
var _tex_tarjeta_grande: TextureRect = null
var _lbl_tarjeta_activa: Label = null
var _modelo_jugador_preview: Node3D = null
var _pivote_jugador_preview: Node3D = null
var _arrastrando_preview: bool = false
var _ultimo_x_preview: float = 0.0

# Cache de logros reclamados
var logros_reclamados: Dictionary = {}

func _ready() -> void:
	_inicializar_audio()
	_cargar_logros_guardados()
	_crear_boton_tarjetas()
	_conectar_senales()
	_aplicar_estilos_dinamicos()
	_actualizar_ui_completa()
	_animacion_entrada()

func _inicializar_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	add_child(sfx_player)
	
	if ResourceLoader.exists("res://recursos/efectos/money.mp3"):
		sfx_player.stream = load("res://recursos/efectos/money.mp3")

func _play_sfx(stream_path: String = "") -> void:
	if not sfx_player:
		return
	if stream_path != "" and ResourceLoader.exists(stream_path):
		sfx_player.stream = load(stream_path)
	if sfx_player.stream:
		sfx_player.play()

func _conectar_senales() -> void:
	if btn_home and not btn_home.pressed.is_connected(_on_btn_home_pressed):
		btn_home.pressed.connect(_on_btn_home_pressed)
		
	if btn_cerrar_sesion and not btn_cerrar_sesion.pressed.is_connected(_on_btn_cerrar_sesion_pressed):
		btn_cerrar_sesion.pressed.connect(_on_btn_cerrar_sesion_pressed)
		
	if btn_avatar and not btn_avatar.pressed.is_connected(_on_btn_avatar_pressed):
		btn_avatar.pressed.connect(_on_btn_avatar_pressed)
		
	if btn_nick and not btn_nick.pressed.is_connected(_on_btn_nick_pressed):
		btn_nick.pressed.connect(_on_btn_nick_pressed)
	if btn_vestier and not btn_vestier.pressed.is_connected(_on_btn_vestier_pressed):
		btn_vestier.pressed.connect(_on_btn_vestier_pressed)
	if btn_tarjetas and not btn_tarjetas.pressed.is_connected(_on_btn_tarjetas_pressed):
		btn_tarjetas.pressed.connect(_on_btn_tarjetas_pressed)

	# Conexión de botones de reclamo de logros
	if btn_reclamar1 and not btn_reclamar1.pressed.is_connected(func(): _reclamar_logro("primer_viaje", 5000, 150, btn_reclamar1)):
		btn_reclamar1.pressed.connect(func(): _reclamar_logro("primer_viaje", 5000, 150, btn_reclamar1))
	if btn_reclamar2 and not btn_reclamar2.pressed.is_connected(func(): _reclamar_logro("patron_asfalto", 25000, 500, btn_reclamar2)):
		btn_reclamar2.pressed.connect(func(): _reclamar_logro("patron_asfalto", 25000, 500, btn_reclamar2))
	if btn_reclamar3 and not btn_reclamar3.pressed.is_connected(func(): _reclamar_logro("rey_carretera", 100000, 2000, btn_reclamar3)):
		btn_reclamar3.pressed.connect(func(): _reclamar_logro("rey_carretera", 100000, 2000, btn_reclamar3))
	if btn_reclamar4 and not btn_reclamar4.pressed.is_connected(func(): _reclamar_logro("dueno_flota", 50000, 1000, btn_reclamar4)):
		btn_reclamar4.pressed.connect(func(): _reclamar_logro("dueno_flota", 50000, 1000, btn_reclamar4))

	# Conectar con cambios en DatosUsuario si existen señales
	if DatosUsuario.has_signal("perfil_actualizado"):
		if not DatosUsuario.perfil_actualizado.is_connected(_actualizar_ui_completa):
			DatosUsuario.perfil_actualizado.connect(_actualizar_ui_completa)
	if DatosUsuario.has_signal("dinero_cambiado"):
		if not DatosUsuario.dinero_cambiado.is_connected(func(_m): _actualizar_ui_completa()):
			DatosUsuario.dinero_cambiado.connect(func(_m): _actualizar_ui_completa())

func _aplicar_estilos_dinamicos() -> void:
	# Avatar circular arriba-izquierda (172x172) clickable para cambiar foto
	var avatar_marco := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/AvatarMarco") as PanelContainer
	if avatar_marco:
		avatar_marco.custom_minimum_size = Vector2(172, 172)
		avatar_marco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		avatar_marco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		avatar_marco.mouse_filter = Control.MOUSE_FILTER_STOP
		avatar_marco.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if not avatar_marco.gui_input.is_connected(_on_avatar_marco_gui_input):
			avatar_marco.gui_input.connect(_on_avatar_marco_gui_input)
		var sb_av := StyleBoxFlat.new()
		sb_av.bg_color = Color(0.07, 0.08, 0.10, 1.0)
		sb_av.set_border_width_all(3)
		sb_av.border_color = Color(0.88, 0.68, 0.28, 0.85)
		sb_av.set_corner_radius_all(86)
		avatar_marco.add_theme_stylebox_override("panel", sb_av)
		sb_av.set_border_width_all(3)
		sb_av.border_color = Color(0.88, 0.68, 0.28, 0.75)
		sb_av.set_corner_radius_all(95)
		sb_av.content_margin_left = 4
		sb_av.content_margin_right = 4
		sb_av.content_margin_top = 4
		sb_av.content_margin_bottom = 4
		avatar_marco.add_theme_stylebox_override("panel", sb_av)
	if avatar_rect:
		avatar_rect.custom_minimum_size = Vector2(182, 182)
	var vbox_datos := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal") as Control
	if vbox_datos:
		vbox_datos.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	if avatar_rect:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float alpha = 1.0 - smoothstep(0.48, 0.5, length(d));
	vec4 col = texture(TEXTURE, UV) * COLOR;
	col.a *= alpha;
	COLOR = col;
}"""
		var mat := ShaderMaterial.new()
		mat.shader = sh
		avatar_rect.material = mat

	# Hover feedback suave para botones táctiles
	var buttons = [btn_home, btn_cerrar_sesion, btn_nick, btn_avatar, btn_vestier]
	for btn in buttons:
		if btn:
			btn.mouse_entered.connect(func(): _tween_button_scale(btn, 1.05))
			btn.mouse_exited.connect(func(): _tween_button_scale(btn, 1.0))

	_reformar_ui_movil()


func _reformar_ui_movil() -> void:
	var font_cuerpo := load("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf") as Font

	# 1. TopBar más legible y táctil
	if btn_home:
		btn_home.custom_minimum_size = Vector2(185, 58)
		btn_home.add_theme_font_size_override("font_size", 18)
	if btn_cerrar_sesion:
		btn_cerrar_sesion.custom_minimum_size = Vector2(215, 58)
		btn_cerrar_sesion.add_theme_font_size_override("font_size", 17)
	var lbl_titulo := get_node_or_null("MainMargin/MainVBox/TopBar/HBoxTitulo/Titulo") as Label
	if lbl_titulo:
		lbl_titulo.add_theme_font_size_override("font_size", 30)
	var lbl_status := get_node_or_null("MainMargin/MainVBox/TopBar/HBoxTitulo/BadgeOnline/HBox/LabelStatus") as Label
	if lbl_status:
		lbl_status.add_theme_font_size_override("font_size", 14)
		if font_cuerpo:
			lbl_status.add_theme_font_override("font", font_cuerpo)

	# 2. Columna Izquierda a altura completa para subir icono/nombre y agrandar la preview
	var left_card := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard") as PanelContainer
	if left_card:
		left_card.custom_minimum_size = Vector2(560, 0)
		left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left_margin := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin") as MarginContainer
	if left_margin:
		left_margin.add_theme_constant_override("margin_top", 14)
		left_margin.add_theme_constant_override("margin_bottom", 14)
	var header_id_row := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HeaderIDRow") as Control
	if header_id_row:
		header_id_row.visible = false
	var lbl_lic_hdr := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HeaderIDRow/LabelLicHeader") as Label
	if lbl_lic_hdr:
		lbl_lic_hdr.add_theme_font_size_override("font_size", 16)
		if font_cuerpo:
			lbl_lic_hdr.add_theme_font_override("font", font_cuerpo)
	if label_id_conductor:
		label_id_conductor.add_theme_font_size_override("font_size", 18)
	if labelnombre:
		labelnombre.add_theme_font_size_override("font_size", 30)
	if label_rango:
		label_rango.add_theme_font_size_override("font_size", 18)
		if font_cuerpo:
			label_rango.add_theme_font_override("font", font_cuerpo)
	# Ocultar botón "FOTO" (se cambia tocando el avatar)
	if btn_avatar:
		btn_avatar.visible = false
	if btn_nick:
		var vbox_datos := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal") as VBoxContainer
		if vbox_datos and labelnombre and vbox_datos.get_node_or_null("HBoxNombreNick") == null:
			var hbox_nn := HBoxContainer.new()
			hbox_nn.name = "HBoxNombreNick"
			hbox_nn.add_theme_constant_override("separation", 12)
			var idx_nom := labelnombre.get_index()
			vbox_datos.add_child(hbox_nn)
			vbox_datos.move_child(hbox_nn, idx_nom)
			labelnombre.reparent(hbox_nn)
			labelnombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_nick.reparent(hbox_nn)
		btn_nick.text = ""
		btn_nick.tooltip_text = "Cambiar Nickname"
		btn_nick.custom_minimum_size = Vector2(120, 120)
		btn_nick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ruta_ico_nick := "res://interfaz/pantallas/perfil/ico_editar_nick.svg"
		var tex_nick: Texture2D = null
		if ResourceLoader.exists(ruta_ico_nick):
			tex_nick = load(ruta_ico_nick) as Texture2D
		elif FileAccess.file_exists(ruta_ico_nick):
			var img_svg := Image.new()
			if img_svg.load_svg_from_buffer(FileAccess.get_file_as_bytes(ruta_ico_nick), 3.0) == OK:
				tex_nick = ImageTexture.create_from_image(img_svg)
		if tex_nick:
			btn_nick.icon = tex_nick
			btn_nick.expand_icon = true
			btn_nick.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn_nick.add_theme_constant_override("icon_max_width", 76)
		var hbox_btns_old := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/HBoxBotonesAccion") as Control
		if hbox_btns_old:
			hbox_btns_old.visible = false
	if btn_tarjetas:
		btn_tarjetas.visible = false

	# Ocultar Certificaciones y Logros (RightCard) y colocar Columna Derecha con Tarjetas + Vestier + Nivel
	var right_card := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard") as Control
	if right_card:
		right_card.visible = false
	_crear_preview_jugador_izquierda()
	_crear_panel_tarjetas_grande()
	_actualizar_panel_tarjetas_grande()
	if label_nivel:
		label_nivel.add_theme_font_size_override("font_size", 20)
	if label_xp:
		label_xp.add_theme_font_size_override("font_size", 18)
		if font_cuerpo:
			label_xp.add_theme_font_override("font", font_cuerpo)
	if progress_bar:
		progress_bar.custom_minimum_size = Vector2(0, 18)

	var grid_met := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas") as GridContainer
	if grid_met:
		grid_met.add_theme_constant_override("h_separation", 14)
		grid_met.add_theme_constant_override("v_separation", 14)
		var card_saldo := grid_met.get_node_or_null("CardSaldo") as Control
		var card_esm := grid_met.get_node_or_null("CardEsmeraldas") as Control
		if card_saldo: card_saldo.visible = false
		if card_esm: card_esm.visible = false
		for card_m in grid_met.get_children():
			if card_m is Control:
				(card_m as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
				(card_m as Control).custom_minimum_size = Vector2(0, 115)
				for lbl in card_m.find_children("*", "Label", true, false):
					var l := lbl as Label
					if "Tit" in l.name or "Label" in l.name:
						l.add_theme_font_size_override("font_size", 16)
						l.add_theme_color_override("font_color", Color(0.72, 0.76, 0.82, 0.95))
						if font_cuerpo:
							l.add_theme_font_override("font", font_cuerpo)
					else:
						l.add_theme_font_size_override("font_size", 28)

	var hbox_perfil := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil") as Control
	if hbox_perfil:
		hbox_perfil.size_flags_vertical = Control.SIZE_FILL
	var vbox_left_pad := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft") as VBoxContainer
	if vbox_left_pad:
		vbox_left_pad.add_theme_constant_override("separation", 18)

	var vbox_left := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft") as Control
	if vbox_left:
		for child in vbox_left.get_children():
			if child.name.begins_with("Footer") or child.name.begins_with("PanelFooter"):
				for lbl in child.find_children("*", "Label", true, false):
					var lf := lbl as Label
					lf.add_theme_font_size_override("font_size", 16)
					lf.add_theme_color_override("font_color", Color(0.78, 0.82, 0.87, 0.92))
					if font_cuerpo:
						lf.add_theme_font_override("font", font_cuerpo)

	# 3. Columna Derecha (Licencias 2x2 y Logros expandidos)
	var vbox_right := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight") as VBoxContainer
	if vbox_right:
		vbox_right.add_theme_constant_override("separation", 16)
		for hdr_lbl in vbox_right.find_children("*", "Label", true, false):
			var hl := hdr_lbl as Label
			if hl.get_parent() and (hl.get_parent().name == "HeaderRight" or hl.get_parent().name == "SectionLicencias" or hl.get_parent().name == "SectionLogros" or hl.get_parent().name == "HBoxLogrosHdr"):
				if "CERTIFICACIONES" in hl.text:
					hl.add_theme_font_size_override("font_size", 26)
				else:
					hl.add_theme_font_size_override("font_size", 17)
					if font_cuerpo and not "CERTIFICACIONES" in hl.text:
						hl.add_theme_font_override("font", font_cuerpo)

	var sec_lic := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias") as Control
	var old_lic_box := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLicencias/GridLicencias")
	if sec_lic and old_lic_box:
		var grid_lic := old_lic_box as GridContainer
		if grid_lic == null:
			grid_lic = GridContainer.new()
			grid_lic.name = "GridLicencias2x2"
			grid_lic.columns = 2
			grid_lic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sec_lic.add_child(grid_lic)
			sec_lic.move_child(grid_lic, old_lic_box.get_index())
			for card_l in [card_lic_b1, card_lic_c1, card_lic_c2, card_lic_c3]:
				if card_l:
					card_l.reparent(grid_lic, false)
			old_lic_box.visible = false
		grid_lic.columns = 2
		grid_lic.add_theme_constant_override("h_separation", 14)
		grid_lic.add_theme_constant_override("v_separation", 14)
		for card_l in [card_lic_b1, card_lic_c1, card_lic_c2, card_lic_c3]:
			if card_l:
				card_l.custom_minimum_size = Vector2(0, 112)
				card_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				for lbl in card_l.find_children("*", "Label", true, false):
					var ll := lbl as Label
					if ll.text.length() <= 3:
						ll.add_theme_font_size_override("font_size", 26)
					elif "ACTIVA" in ll.text or "PENDIENTE" in ll.text:
						ll.add_theme_font_size_override("font_size", 16)
						if font_cuerpo:
							ll.add_theme_font_override("font", font_cuerpo)
					else:
						ll.add_theme_font_size_override("font_size", 19)
						ll.add_theme_color_override("font_color", Color(0.80, 0.84, 0.89, 0.95))
						if font_cuerpo:
							ll.add_theme_font_override("font", font_cuerpo)

	var sec_logros := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros") as Control
	if sec_logros:
		sec_logros.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll_logros := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros") as ScrollContainer
	if scroll_logros:
		scroll_logros.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid_logros := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxRight/SectionLogros/ScrollLogros/GridLogros") as GridContainer
	if grid_logros:
		grid_logros.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid_logros.add_theme_constant_override("h_separation", 14)
		grid_logros.add_theme_constant_override("v_separation", 14)
		for card_g in grid_logros.get_children():
			if card_g is PanelContainer:
				var cg := card_g as PanelContainer
				cg.custom_minimum_size = Vector2(0, 185)
				cg.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var ico := cg.find_child("Icono", true, false) as TextureRect
				if ico:
					ico.custom_minimum_size = Vector2(36, 36)
				var tit := cg.find_child("Titulo", true, false) as Label
				if tit:
					tit.add_theme_font_size_override("font_size", 22)
				var pre := cg.find_child("Premio", true, false) as Label
				if pre:
					pre.add_theme_font_size_override("font_size", 20)
				var dsc := cg.find_child("Desc", true, false) as Label
				if dsc:
					dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
					dsc.add_theme_font_size_override("font_size", 19)
					dsc.add_theme_color_override("font_color", Color(0.80, 0.84, 0.89, 0.95))
					if font_cuerpo:
						dsc.add_theme_font_override("font", font_cuerpo)
	for btn_r in [btn_reclamar1, btn_reclamar2, btn_reclamar3, btn_reclamar4]:
		if btn_r:
			btn_r.custom_minimum_size = Vector2(0, 56)
			btn_r.add_theme_font_size_override("font_size", 18)

func _tween_button_scale(btn: Control, target_scale: float) -> void:
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", Vector2.ONE * target_scale, 0.15)

func _animacion_entrada() -> void:
	var left_card := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard") as Control
	var right_card := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/RightCard") as Control
	var top_bar := get_node_or_null("MainMargin/MainVBox/TopBar") as Control

	if right_card:
		right_card.clip_contents = true
		right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_card.size_flags_stretch_ratio = 1.08

	if top_bar:
		top_bar.modulate.a = 0.0
		var tw_top = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_top.tween_property(top_bar, "modulate:a", 1.0, 0.28)

	for c in [left_card, right_card]:
		if c:
			c.pivot_offset = c.size * 0.5
			c.modulate.a = 0.0
			c.scale = Vector2(0.96, 0.96)
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "modulate:a", 1.0, 0.30)
			tw.tween_property(c, "scale", Vector2.ONE, 0.32)

# ==============================================================================
# ACTUALIZACIÓN DE DATOS DINÁMICOS
# ==============================================================================
func _actualizar_ui_completa() -> void:
	_cargar_avatar()
	_cargar_datos_usuario()
	_cargar_licencias()
	_actualizar_estado_logros()

func _cargar_datos_usuario() -> void:
	# 1. Nombre de Usuario
	var nombre = "CONDUCTOR"
	if DatosUsuario.has_method("obtener_nombre_usuario"):
		nombre = DatosUsuario.obtener_nombre_usuario()
	elif "nombre_usuario" in DatosUsuario and DatosUsuario.nombre_usuario != "":
		nombre = DatosUsuario.nombre_usuario
	
	if labelnombre:
		labelnombre.text = nombre.to_upper()
		
	# 2. ID Conductor
	if label_id_conductor:
		var id_str := ""
		if "id_usuario" in DatosUsuario and not str(DatosUsuario.id_usuario).strip_edges().is_empty():
			id_str = str(DatosUsuario.id_usuario).strip_edges().to_upper()
		else:
			id_str = "001"
		label_id_conductor.text = "ID #" + id_str

	# 3. Nivel, Escudo, Rango y Experiencia
	var nivel: int = int(DatosUsuario.nivel) if "nivel" in DatosUsuario else 0
	var xp: int = int(DatosUsuario.experiencia) if "experiencia" in DatosUsuario else 0
	var xp_requerida := maxi((nivel + 1) * 300, 1)
	var xp_clamped := clampi(xp, 0, xp_requerida)
	var pct := roundi((float(xp_clamped) / float(xp_requerida)) * 100.0)

	var rango := RangoConductor.obtener_rango(nivel)
	var color_rango: Color = rango["color"]

	if label_nivel:
		label_nivel.text = "NIVEL " + str(nivel)
		label_nivel.add_theme_color_override("font_color", color_rango.lightened(0.2))
	if label_xp:
		label_xp.text = "%s / %s XP (%d%%)" % [_formatear_numero(xp), _formatear_numero(xp_requerida), pct]
		label_xp.add_theme_color_override("font_color", color_rango.lightened(0.25))
	if progress_bar:
		progress_bar.custom_minimum_size.y = 14
		progress_bar.max_value = xp_requerida
		progress_bar.value = xp_clamped
		var sb_bg := StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.05, 0.06, 0.08, 0.95)
		sb_bg.set_border_width_all(1)
		sb_bg.border_color = Color(0.78, 0.81, 0.85, 0.22)
		sb_bg.set_corner_radius_all(7)
		progress_bar.add_theme_stylebox_override("background", sb_bg)
		var sb_fill := StyleBoxFlat.new()
		sb_fill.bg_color = color_rango
		sb_fill.set_corner_radius_all(7)
		sb_fill.shadow_color = Color(color_rango.r, color_rango.g, color_rango.b, 0.45)
		sb_fill.shadow_size = 8
		progress_bar.add_theme_stylebox_override("fill", sb_fill)

	# 4. Rango y Escudo de Conductor
	if label_rango:
		label_rango.text = str(rango["nombre"])
		label_rango.add_theme_color_override("font_color", color_rango)
	_actualizar_escudo_e_identidad(nivel, rango)

	# 5. Economía (Dinero y Esmeraldas)
	var dinero = 0
	var esmeraldas = 0
	if DatosUsuario.has_method("obtener_dinero"):
		dinero = DatosUsuario.obtener_dinero()
	elif "dinero" in DatosUsuario:
		dinero = DatosUsuario.dinero
		
	if DatosUsuario.has_method("obtener_esmeraldas"):
		esmeraldas = DatosUsuario.obtener_esmeraldas()
	elif "esmeraldas" in DatosUsuario:
		esmeraldas = DatosUsuario.esmeraldas
		
	var dinero_fmt = "$ " + _formatear_numero(dinero)
	var esmeraldas_fmt = _formatear_numero(esmeraldas) + " ESM"
	
	if barra_divisas:
		barra_divisas.set_valores(float(dinero), int(esmeraldas))
	if valor_dinero:
		valor_dinero.text = dinero_fmt
	if valor_esmeraldas:
		valor_esmeraldas.text = esmeraldas_fmt
		
	# 6. Flota real y Estado de Pase Élite
	var vehiculos_count := 0
	if "vehiculos_comprados" in DatosUsuario and DatosUsuario.vehiculos_comprados is Dictionary:
		vehiculos_count = DatosUsuario.vehiculos_comprados.size()
	elif "vehiculos_personalizados" in DatosUsuario and DatosUsuario.vehiculos_personalizados is Dictionary:
		vehiculos_count = DatosUsuario.vehiculos_personalizados.size()

	if valor_vehiculos:
		valor_vehiculos.text = str(vehiculos_count) + " UND"

	var card_misiones_tit := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/GridMetricas/CardMisiones/VBox/LabelTit") as Label
	if card_misiones_tit:
		card_misiones_tit.text = "PASE ELITE"
	if valor_misiones:
		var pase_ok: bool = DatosUsuario.tiene_pase_elite() if DatosUsuario.has_method("tiene_pase_elite") else bool(DatosUsuario.get("pase_elite_activo"))
		valor_misiones.text = "ACTIVO" if pase_ok else "INACTIVO"
		valor_misiones.add_theme_color_override("font_color", Color(0.28, 0.90, 0.54, 1.0) if pase_ok else Color(0.68, 0.72, 0.78, 0.85))


func _actualizar_escudo_e_identidad(nivel: int, rango: Dictionary) -> void:
	var vbox_datos := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal")
	if vbox_datos and label_rango:
		var fila_rango := vbox_datos.get_node_or_null("FilaRangoEscudo") as HBoxContainer
		if not fila_rango:
			fila_rango = HBoxContainer.new()
			fila_rango.name = "FilaRangoEscudo"
			fila_rango.add_theme_constant_override("separation", 8)
			var idx := label_rango.get_index()
			vbox_datos.add_child(fila_rango)
			vbox_datos.move_child(fila_rango, idx)
			var escudo := TextureRect.new()
			escudo.name = "EscudoRango"
			escudo.custom_minimum_size = Vector2(40, 40)
			escudo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			escudo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fila_rango.add_child(escudo)
			label_rango.reparent(fila_rango)
			label_rango.add_theme_font_size_override("font_size", 15)
		var esc_node := fila_rango.get_node_or_null("EscudoRango") as TextureRect
		if esc_node:
			esc_node.texture = RangoConductor.obtener_textura_escudo(nivel)
			esc_node.tooltip_text = str(rango["nombre"])

	var vbox_left := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft")
	if not vbox_left:
		return
	var panel_id := vbox_left.get_node_or_null("PanelIdentidadVinculada") as PanelContainer
	if not panel_id:
		panel_id = PanelContainer.new()
		panel_id.name = "PanelIdentidadVinculada"
		var sb_id := StyleBoxFlat.new()
		sb_id.bg_color = Color(0.05, 0.06, 0.08, 0.78)
		sb_id.set_border_width_all(1)
		sb_id.border_color = Color(0.78, 0.81, 0.85, 0.16)
		sb_id.set_corner_radius_all(10)
		sb_id.content_margin_left = 14
		sb_id.content_margin_right = 14
		sb_id.content_margin_top = 10
		sb_id.content_margin_bottom = 10
		panel_id.add_theme_stylebox_override("panel", sb_id)
		var lbl := Label.new()
		lbl.name = "LabelIdentidad"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
			lbl.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.88))
		panel_id.add_child(lbl)
		vbox_left.add_child(panel_id)

	var lbl_id := panel_id.get_node_or_null("LabelIdentidad") as Label
	if lbl_id:
		var correo := str(DatosUsuario.email_usuario).strip_edges() if "email_usuario" in DatosUsuario else ""
		var discord_u := str(DatosUsuario.discord_username).strip_edges() if "discord_username" in DatosUsuario else ""
		var prov := str(DatosUsuario.proveedor_auth).replace("supabase_", "").to_upper() if "proveedor_auth" in DatosUsuario else ""
		var partes: Array[String] = []
		if not prov.is_empty():
			partes.append("CUENTA: " + prov)
		if not correo.is_empty():
			partes.append("CORREO: " + correo)
		if not discord_u.is_empty():
			partes.append("DISCORD: " + discord_u)
		lbl_id.text = "  |  ".join(partes) if not partes.is_empty() else "MODO INVITADO (SIN VINCULAR)"

func _calcular_rango_conductor(lvl: int) -> String:
	if lvl < 5:
		return "CONDUCTOR NOVATO"
	elif lvl < 15:
		return "RUTERO EXPERIMENTADO"
	elif lvl < 30:
		return "AMO DE LA TROCHA"
	elif lvl < 50:
		return "LEYENDA DEL ASFALTO"
	else:
		return "PATRÓN NACIONAL"

func _formatear_numero(valor: int) -> String:
	var texto = str(abs(valor))
	var longitud = texto.length()
	var resultado = ""
	for i in range(longitud):
		if i > 0 and (longitud - i) % 3 == 0:
			resultado += "."
		resultado += texto[i]
	return ("-" if valor < 0 else "") + resultado

# ==============================================================================
# GESTIÓN DE AVATAR (COMPATIBLE CON ESCRITORIO Y ANDROID)
# ==============================================================================
func _cargar_avatar() -> void:
	if not avatar_rect:
		return

	if DatosUsuario and "avatar_texture" in DatosUsuario and DatosUsuario.avatar_texture is Texture2D:
		avatar_rect.texture = DatosUsuario.avatar_texture
		return
		
	var ruta_avatar = ""
	if DatosUsuario.has_method("obtener_avatar"):
		ruta_avatar = DatosUsuario.obtener_avatar()
	elif "avatar_personalizado" in DatosUsuario:
		ruta_avatar = DatosUsuario.avatar_personalizado
	elif "avatar_ruta" in DatosUsuario:
		ruta_avatar = DatosUsuario.avatar_ruta
		
	if ruta_avatar != "" and (FileAccess.file_exists(ruta_avatar) or ResourceLoader.exists(ruta_avatar)):
		if ruta_avatar.begins_with("res://") or ruta_avatar.begins_with("user://"):
			var tex = ResourceLoader.load(ruta_avatar)
			if tex is Texture2D:
				avatar_rect.texture = tex
				return
		else:
			var img = Image.new()
			var err = img.load(ruta_avatar)
			if err == OK:
				var tex = ImageTexture.create_from_image(img)
				avatar_rect.texture = tex
				return

	# Fallbacks oficiales
	if ResourceLoader.exists(RUTA_DEFAULT_AVATAR):
		avatar_rect.texture = load(RUTA_DEFAULT_AVATAR)
	elif ResourceLoader.exists(RUTA_FALLBACK_ICON):
		avatar_rect.texture = load(RUTA_FALLBACK_ICON)

func _on_btn_avatar_pressed() -> void:
	_play_sfx()
	if OS.get_name() == "Android":
		# Soporte de selección de imagen en Android nativo si existe el singleton
		if Engine.has_singleton("GodotFilePicker"):
			var picker = Engine.get_singleton("GodotFilePicker")
			picker.open_gallery()
			return
		elif Engine.has_singleton("FileManager"):
			var fm = Engine.get_singleton("FileManager")
			fm.abrir_selector_imagenes()
			return

	# Desktop / Editor FileDialog instanciado dinámicamente
	var dialog = FileDialog.new()
	dialog.name = "DynamicFileDialog"
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Formatos de Imagen"])
	dialog.file_selected.connect(func(path: String):
		_on_avatar_file_selected(path)
		dialog.queue_free()
	)
	dialog.canceled.connect(func():
		dialog.queue_free()
	)
	add_child(dialog)
	dialog.popup_centered_ratio(0.7)

func _on_avatar_file_selected(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
		
	var ext = path.get_extension().to_lower()
	if ext not in ["png", "jpg", "jpeg", "webp"]:
		return
		
	# Copiar a user:// para persistencia
	var dir_user = "user://perfil"
	DirAccess.make_dir_recursive_absolute(dir_user)
	var nueva_ruta = dir_user + "/avatar_custom." + ext
	
	var err = DirAccess.copy_absolute(path, nueva_ruta)
	if err == OK:
		_guardar_nuevo_avatar(nueva_ruta)
	else:
		_guardar_nuevo_avatar(path)

func _guardar_nuevo_avatar(ruta: String) -> void:
	if DatosUsuario.has_method("guardar_avatar"):
		DatosUsuario.guardar_avatar(ruta)
	elif "avatar_personalizado" in DatosUsuario:
		DatosUsuario.avatar_personalizado = ruta
		if DatosUsuario.has_method("guardar_datos"):
			DatosUsuario.guardar_datos()
	elif "avatar_ruta" in DatosUsuario:
		DatosUsuario.avatar_ruta = ruta
		if DatosUsuario.has_method("guardar_datos"):
			DatosUsuario.guardar_datos()
			
	avatar_cambiada.emit(ruta)
	_cargar_avatar()

# ==============================================================================
# EDICIÓN DE NICKNAME (MODAL GLASSMORPHIC COCKPIT)
# ==============================================================================
func _on_btn_nick_pressed() -> void:
	_play_sfx()
	_crear_modal_nick()

func _on_btn_vestier_pressed() -> void:
	_play_sfx("res://recursos/efectos/vestier_entrar.wav")
	var prev := get_node_or_null("ModalVestierLayer")
	if prev:
		prev.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "ModalVestierLayer"
	layer.layer = 100
	add_child(layer)
	var packed := load("res://interfaz/pantallas/perfil/Vestier_Modal.tscn") as PackedScene
	if packed:
		var modal := packed.instantiate()
		layer.add_child(modal)
		if modal.has_signal("vestier_cerrado"):
			modal.vestier_cerrado.connect(func(guardado: bool):
				if is_instance_valid(layer):
					layer.queue_free()
				if guardado:
					_refrescar_apariencia_preview_jugador()
			)


func _process(delta: float) -> void:
	if is_instance_valid(_pivote_jugador_preview) and not _arrastrando_preview:
		_pivote_jugador_preview.rotation_degrees.y += delta * 12.0


func _crear_preview_jugador_izquierda() -> void:
	var vbox_left := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft") as VBoxContainer
	var hbox_perfil := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil") as Control
	if not vbox_left or not hbox_perfil:
		return
	if vbox_left.get_node_or_null("PreviewJugadorFrame") != null:
		return

	# Ocultar métricas, separadores y footers para dejar solo HBoxPerfil y PreviewJugadorFrame
	for ch in vbox_left.get_children():
		if ch != hbox_perfil and ch.name != "PreviewJugadorFrame" and ch is Control:
			(ch as Control).visible = false

	var frame := PanelContainer.new()
	frame.name = "PreviewJugadorFrame"
	frame.custom_minimum_size = Vector2(0, 480)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.85)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.18)
	sb.set_corner_radius_all(14)
	frame.add_theme_stylebox_override("panel", sb)
	frame.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando_preview = ev.pressed
			_ultimo_x_preview = ev.position.x
		elif ev is InputEventMouseMotion and _arrastrando_preview and is_instance_valid(_pivote_jugador_preview):
			var dx: float = ev.position.x - _ultimo_x_preview
			_ultimo_x_preview = ev.position.x
			_pivote_jugador_preview.rotation_degrees.y += dx * 0.65
	)
	vbox_left.add_child(frame)
	vbox_left.move_child(frame, hbox_perfil.get_index() + 1)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(svc)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.positional_shadow_atlas_size = 0
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.88, 1.0)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	luz.light_energy = 1.15
	luz.shadow_enabled = false
	sv.add_child(luz)

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0.0, 0.96, 3.05)
	sv.add_child(cam)
	cam.look_at(Vector3(0.0, 0.90, 0.0), Vector3.UP)

	_pivote_jugador_preview = Node3D.new()
	_pivote_jugador_preview.rotation_degrees.y = 16.0
	sv.add_child(_pivote_jugador_preview)

	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.58
	base_mesh.bottom_radius = 0.64
	base_mesh.height = 0.04
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.07, 0.08, 0.11, 1.0)
	base_mat.metallic = 0.65
	base_mat.roughness = 0.3
	var base_node := MeshInstance3D.new()
	base_node.mesh = base_mesh
	base_node.material_override = base_mat
	base_node.position = Vector3(0.0, -0.02, 0.0)
	_pivote_jugador_preview.add_child(base_node)

	var ruta_modelo := "res://modelos3d/personajes/Jugador/personaje_humano_modular.glb"
	var ruta_selector := "res://modelos3d/personajes/Jugador/SelectorCabello.gd"
	if ResourceLoader.exists(ruta_modelo):
		var packed := load(ruta_modelo) as PackedScene
		if packed:
			_modelo_jugador_preview = packed.instantiate() as Node3D
			if _modelo_jugador_preview:
				if ResourceLoader.exists(ruta_selector):
					_modelo_jugador_preview.set_script(load(ruta_selector))
				_modelo_jugador_preview.rotation_degrees.y = 180.0
				_pivote_jugador_preview.add_child(_modelo_jugador_preview)
				_refrescar_apariencia_preview_jugador()
				var ap := _modelo_jugador_preview.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if ap:
					for anim_cand in ["Idle", "idle", "T-Pose"]:
						if ap.has_animation(anim_cand):
							ap.play(anim_cand)
							break


func _refrescar_apariencia_preview_jugador() -> void:
	if not is_instance_valid(_modelo_jugador_preview):
		return
	var du := get_node_or_null("/root/DatosUsuario")
	if du and "apariencia_jugador" in du and du.apariencia_jugador is Dictionary:
		if _modelo_jugador_preview.has_method("aplicar_apariencia"):
			_modelo_jugador_preview.call("aplicar_apariencia", du.apariencia_jugador.duplicate(true))


func _on_avatar_marco_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_on_btn_avatar_pressed()


func _crear_panel_tarjetas_grande() -> void:
	var cols := get_node_or_null("MainMargin/MainVBox/ColumnsHBox") as HBoxContainer
	if not cols:
		return
	if is_instance_valid(_panel_tarjetas_grande):
		return

	var right_col := VBoxContainer.new()
	right_col.name = "RightColAcciones"
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_col.add_theme_constant_override("separation", 20)
	cols.add_child(right_col)

	_panel_tarjetas_grande = PanelContainer.new()
	_panel_tarjetas_grande.name = "PanelTarjetasGrande"
	_panel_tarjetas_grande.custom_minimum_size = Vector2(680, 250)
	_panel_tarjetas_grande.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_tarjetas_grande.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_panel_tarjetas_grande.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_tarjetas_grande.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel_tarjetas_grande.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_btn_tarjetas_pressed()
	)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.96)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.65)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 12
	_panel_tarjetas_grande.add_theme_stylebox_override("panel", sb)
	right_col.add_child(_panel_tarjetas_grande)

	_tex_tarjeta_grande = TextureRect.new()
	_tex_tarjeta_grande.name = "FondoTarjetaActiva"
	_tex_tarjeta_grande.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex_tarjeta_grande.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_tarjeta_grande.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_tarjeta_grande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_tarjetas_grande.add_child(_tex_tarjeta_grande)

	var velo := ColorRect.new()
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.03, 0.04, 0.05, 0.25)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_tarjetas_grande.add_child(velo)

	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", 32)
	mc.add_theme_constant_override("margin_right", 32)
	mc.add_theme_constant_override("margin_top", 28)
	mc.add_theme_constant_override("margin_bottom", 28)
	_panel_tarjetas_grande.add_child(mc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_END
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	mc.add_child(vb)

	var font_tit := load("res://recursos/fonts/Moderniz.otf") as Font
	var lbl_t := Label.new()
	lbl_t.text = "TARJETAS"
	if font_tit: lbl_t.add_theme_font_override("font", font_tit)
	lbl_t.add_theme_font_size_override("font_size", 40)
	lbl_t.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
	lbl_t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl_t.add_theme_constant_override("shadow_offset_x", 2)
	lbl_t.add_theme_constant_override("shadow_offset_y", 2)
	vb.add_child(lbl_t)

	_lbl_tarjeta_activa = Label.new()
	_lbl_tarjeta_activa.text = "Toca para elegir tu tarjeta"
	if font_tit: _lbl_tarjeta_activa.add_theme_font_override("font", font_tit)
	_lbl_tarjeta_activa.add_theme_font_size_override("font_size", 16)
	_lbl_tarjeta_activa.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
	_lbl_tarjeta_activa.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_lbl_tarjeta_activa.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_tarjeta_activa.add_theme_constant_override("shadow_offset_y", 1)
	vb.add_child(_lbl_tarjeta_activa)

	# Botón Vestier debajo de Tarjetas, del mismo tamaño (680x185) y con icono grande
	if btn_vestier:
		btn_vestier.reparent(right_col)
		btn_vestier.custom_minimum_size = Vector2(680, 185)
		btn_vestier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_vestier.text = "VESTIER"
		btn_vestier.add_theme_font_size_override("font_size", 34)
		var ruta_ico_vestier := "res://interfaz/pantallas/perfil/ico_vestier.svg"
		if ResourceLoader.exists(ruta_ico_vestier):
			btn_vestier.icon = load(ruta_ico_vestier) as Texture2D
			btn_vestier.expand_icon = true
			btn_vestier.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn_vestier.add_theme_constant_override("icon_max_width", 76)
			btn_vestier.add_theme_constant_override("h_separation", 26)
		var sb_v := StyleBoxFlat.new()
		sb_v.bg_color = Color(0.11, 0.09, 0.06, 0.94)
		sb_v.set_border_width_all(2)
		sb_v.border_color = Color(0.88, 0.68, 0.28, 0.72)
		sb_v.set_corner_radius_all(18)
		sb_v.shadow_color = Color(0, 0, 0, 0.5)
		sb_v.shadow_size = 12
		sb_v.content_margin_left = 36
		sb_v.content_margin_right = 36
		var sb_v_hov := sb_v.duplicate() as StyleBoxFlat
		sb_v_hov.bg_color = Color(0.18, 0.14, 0.07, 0.96)
		sb_v_hov.border_color = Color(0.88, 0.68, 0.28, 0.95)
		btn_vestier.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
		btn_vestier.add_theme_color_override("font_hover_color", Color(0.98, 0.84, 0.45, 1.0))
		btn_vestier.add_theme_stylebox_override("normal", sb_v)
		btn_vestier.add_theme_stylebox_override("hover", sb_v_hov)
		btn_vestier.add_theme_stylebox_override("pressed", sb_v_hov)

	# Panel de Nivel y Experiencia debajo de Vestier, del mismo tamaño (680x185)
	var panel_xp := PanelContainer.new()
	panel_xp.name = "PanelNivelExperiencia"
	panel_xp.custom_minimum_size = Vector2(680, 185)
	panel_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb_xp := StyleBoxFlat.new()
	sb_xp.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb_xp.set_border_width_all(2)
	sb_xp.border_color = Color(0.78, 0.81, 0.85, 0.24)
	sb_xp.set_corner_radius_all(18)
	sb_xp.shadow_color = Color(0, 0, 0, 0.5)
	sb_xp.shadow_size = 12
	sb_xp.content_margin_left = 32
	sb_xp.content_margin_right = 32
	sb_xp.content_margin_top = 22
	sb_xp.content_margin_bottom = 22
	panel_xp.add_theme_stylebox_override("panel", sb_xp)
	right_col.add_child(panel_xp)
	# Colocar Nivel y Experiencia arriba de Tarjetas y Vestier
	right_col.move_child(panel_xp, 0)

	var vbox_xp := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/VBoxProgreso") as VBoxContainer
	if vbox_xp:
		vbox_xp.reparent(panel_xp)
		vbox_xp.visible = true
		vbox_xp.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_xp.add_theme_constant_override("separation", 14)
		if label_nivel:
			label_nivel.add_theme_font_size_override("font_size", 28)
		if label_xp:
			label_xp.add_theme_font_size_override("font_size", 20)
		if progress_bar:
			progress_bar.custom_minimum_size = Vector2(0, 24)


func _actualizar_panel_tarjetas_grande() -> void:
	if not is_instance_valid(_tex_tarjeta_grande):
		return
	var du := get_node_or_null("/root/DatosUsuario")
	var tid := str(du.tarjeta_id) if (du and "tarjeta_id" in du) else ""
	var turl := str(du.tarjeta_url) if (du and "tarjeta_url" in du) else ""
	if turl == "res://recursos/tarjetas/tarjeta_Alpha.jpg" or (turl.is_empty() and tid == "tarjeta_alpha"):
		turl = "res://recursos/tarjetas/Tarjeta_Aplha.jpg"
	if turl != "" and ResourceLoader.exists(turl):
		_tex_tarjeta_grande.texture = load(turl) as Texture2D
	else:
		_tex_tarjeta_grande.texture = null

	if is_instance_valid(_lbl_tarjeta_activa):
		var nom_activa := "Sin tarjeta equipada · Toca para seleccionar"
		for t in CATALOGO_TARJETAS_PERFIL:
			if str(t["id"]) == tid:
				nom_activa = "%s · Toca para cambiar" % str(t["nombre"]).to_upper()
				break
		_lbl_tarjeta_activa.text = nom_activa


func _crear_boton_tarjetas() -> void:
	var hbox_btns := get_node_or_null("MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxLeft/HBoxPerfil/VBoxDatosPpal/HBoxBotonesAccion") as HBoxContainer
	if not hbox_btns:
		return
	btn_tarjetas = hbox_btns.get_node_or_null("BtnTarjetas") as Button
	if btn_tarjetas:
		return
	btn_tarjetas = Button.new()
	btn_tarjetas.name = "BtnTarjetas"
	btn_tarjetas.text = "TARJETAS"
	btn_tarjetas.tooltip_text = "Elegir tarjeta de perfil adquirida"
	btn_tarjetas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var font_tit := load("res://recursos/fonts/Moderniz.otf") as Font
	if font_tit:
		btn_tarjetas.add_theme_font_override("font", font_tit)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 0.78)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.55)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4

	var sb_hov := sb.duplicate() as StyleBoxFlat
	sb_hov.bg_color = Color(0.18, 0.14, 0.07, 0.92)
	sb_hov.border_color = Color(0.88, 0.68, 0.28, 0.95)

	btn_tarjetas.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42, 1.0))
	btn_tarjetas.add_theme_color_override("font_hover_color", Color.WHITE)
	btn_tarjetas.add_theme_stylebox_override("normal", sb)
	btn_tarjetas.add_theme_stylebox_override("hover", sb_hov)
	btn_tarjetas.add_theme_stylebox_override("pressed", sb_hov)
	hbox_btns.add_child(btn_tarjetas)


func _on_btn_tarjetas_pressed() -> void:
	_play_sfx()
	_abrir_modal_tarjetas()


func _obtener_tarjetas_adquiridas() -> Array[Dictionary]:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_COMPRAS_TIENDA)
	var du := get_node_or_null("/root/DatosUsuario")
	var id_actual := str(du.tarjeta_id) if (du and "tarjeta_id" in du) else ""
	var url_actual := str(du.tarjeta_url) if (du and "tarjeta_url" in du) else ""
	var dias_pase := int(du.pase_elite_dias_reclamados) if (du and "pase_elite_dias_reclamados" in du) else 0
	var adquiridas: Array[Dictionary] = []
	for t in CATALOGO_TARJETAS_PERFIL:
		var tid := str(t["id"])
		var truta := str(t["ruta"])
		var val_compra = cfg.get_value("compras", tid, null)
		var tiene_reg := false
		if val_compra is bool:
			tiene_reg = val_compra
		elif val_compra is Dictionary:
			tiene_reg = not val_compra.is_empty()
		elif val_compra is int or val_compra is float:
			tiene_reg = float(val_compra) > 0.0
		var comprada: bool = tiene_reg or (id_actual == tid) or (url_actual == truta) or (tid == "tarjeta_pantera" and dias_pase >= 7)
		if comprada:
			adquiridas.append(t)
	return adquiridas


func _abrir_modal_tarjetas() -> void:
	var prev := get_node_or_null("ModalTarjetasLayer")
	if prev:
		prev.queue_free()

	var layer := CanvasLayer.new()
	layer.name = "ModalTarjetasLayer"
	layer.layer = 105
	add_child(layer)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.04, 0.80)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			layer.queue_free()
	)
	layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1080, 680)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb_panel := StyleBoxFlat.new()
	sb_panel.bg_color = Color(0.06, 0.07, 0.08, 0.96)
	sb_panel.set_border_width_all(1)
	sb_panel.border_color = Color(0.78, 0.81, 0.85, 0.24)
	sb_panel.set_corner_radius_all(16)
	sb_panel.shadow_color = Color(0, 0, 0, 0.65)
	sb_panel.shadow_size = 16
	sb_panel.content_margin_left = 28
	sb_panel.content_margin_right = 28
	sb_panel.content_margin_top = 24
	sb_panel.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb_panel)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 18)
	panel.add_child(root_vb)

	var font_tit := load("res://recursos/fonts/Moderniz.otf") as Font
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vb.add_child(header)

	var vb_tit := VBoxContainer.new()
	vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_tit.add_theme_constant_override("separation", 4)
	header.add_child(vb_tit)

	var lbl_eye := Label.new()
	lbl_eye.text = "COLECCIÓN DE CONDUCTOR"
	if font_tit: lbl_eye.add_theme_font_override("font", font_tit)
	lbl_eye.add_theme_font_size_override("font_size", 13)
	lbl_eye.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.92))
	vb_tit.add_child(lbl_eye)

	var lbl_tit := Label.new()
	lbl_tit.text = "MIS TARJETAS"
	if font_tit: lbl_tit.add_theme_font_override("font", font_tit)
	lbl_tit.add_theme_font_size_override("font_size", 34)
	lbl_tit.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 1.0))
	vb_tit.add_child(lbl_tit)

	var btn_quitar := Button.new()
	btn_quitar.text = "QUITAR TARJETA"
	btn_quitar.custom_minimum_size = Vector2(180, 48)
	if font_tit: btn_quitar.add_theme_font_override("font", font_tit)
	btn_quitar.add_theme_font_size_override("font_size", 13)
	var sb_q := StyleBoxFlat.new()
	sb_q.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	sb_q.set_border_width_all(1)
	sb_q.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb_q.set_corner_radius_all(10)
	btn_quitar.add_theme_stylebox_override("normal", sb_q)
	btn_quitar.add_theme_stylebox_override("hover", sb_q)
	btn_quitar.pressed.connect(func():
		var du_q := get_node_or_null("/root/DatosUsuario")
		if du_q:
			if "tarjeta_id" in du_q: du_q.tarjeta_id = ""
			if "tarjeta_url" in du_q: du_q.tarjeta_url = ""
			du_q.save_local()
		_play_sfx()
		_actualizar_panel_tarjetas_grande()
		_abrir_modal_tarjetas()
	)
	header.add_child(btn_quitar)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(140, 48)
	if font_tit: btn_cerrar.add_theme_font_override("font", font_tit)
	btn_cerrar.add_theme_font_size_override("font_size", 14)
	var sb_c := StyleBoxFlat.new()
	sb_c.bg_color = Color(0.18, 0.07, 0.07, 0.92)
	sb_c.set_border_width_all(1)
	sb_c.border_color = Color(0.78, 0.28, 0.26, 0.95)
	sb_c.set_corner_radius_all(10)
	btn_cerrar.add_theme_stylebox_override("normal", sb_c)
	btn_cerrar.add_theme_stylebox_override("hover", sb_c)
	btn_cerrar.add_theme_color_override("font_color", Color(0.96, 0.82, 0.82))
	btn_cerrar.pressed.connect(func(): layer.queue_free())
	header.add_child(btn_cerrar)

	var sep := HSeparator.new()
	root_vb.add_child(sep)

	var adquiridas := _obtener_tarjetas_adquiridas()
	if adquiridas.is_empty():
		var vb_empty := VBoxContainer.new()
		vb_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb_empty.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_empty.add_theme_constant_override("separation", 10)
		root_vb.add_child(vb_empty)

		var lbl_v1 := Label.new()
		lbl_v1.text = "AÚN NO TIENES TARJETAS ADQUIRIDAS"
		lbl_v1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if font_tit: lbl_v1.add_theme_font_override("font", font_tit)
		lbl_v1.add_theme_font_size_override("font_size", 22)
		lbl_v1.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		vb_empty.add_child(lbl_v1)

		var lbl_v2 := Label.new()
		lbl_v2.text = "Consíguelas en la Tienda (sección TARJETAS) o en la Ruleta de Premios."
		lbl_v2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_v2.add_theme_font_size_override("font_size", 16)
		lbl_v2.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72, 0.95))
		vb_empty.add_child(lbl_v2)
	else:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		root_vb.add_child(scroll)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 18)
		scroll.add_child(grid)

		var du := get_node_or_null("/root/DatosUsuario")
		var id_eq := str(du.tarjeta_id) if (du and "tarjeta_id" in du) else ""

		for t in adquiridas:
			var tid := str(t["id"])
			var truta := str(t["ruta"])
			var equipada := (id_eq == tid)

			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(0, 315)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sb_card := StyleBoxFlat.new()
			sb_card.bg_color = Color(0.09, 0.10, 0.12, 0.92)
			sb_card.set_border_width_all(2 if equipada else 1)
			sb_card.border_color = Color(0.88, 0.68, 0.28, 0.95) if equipada else Color(0.78, 0.81, 0.85, 0.22)
			sb_card.set_corner_radius_all(14)
			sb_card.content_margin_left = 14
			sb_card.content_margin_right = 14
			sb_card.content_margin_top = 14
			sb_card.content_margin_bottom = 14
			card.add_theme_stylebox_override("panel", sb_card)
			grid.add_child(card)

			var vb_c := VBoxContainer.new()
			vb_c.add_theme_constant_override("separation", 10)
			card.add_child(vb_c)

			var preview_box := PanelContainer.new()
			preview_box.custom_minimum_size = Vector2(0, 236)
			preview_box.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
			var sb_pv := StyleBoxFlat.new()
			sb_pv.bg_color = Color(0.05, 0.06, 0.08, 1.0)
			sb_pv.set_corner_radius_all(10)
			preview_box.add_theme_stylebox_override("panel", sb_pv)
			vb_c.add_child(preview_box)

			if ResourceLoader.exists(truta):
				var tr := TextureRect.new()
				tr.texture = load(truta) as Texture2D
				tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				preview_box.add_child(tr)

			var hb_foot := HBoxContainer.new()
			hb_foot.add_theme_constant_override("separation", 10)
			vb_c.add_child(hb_foot)

			var vb_info := VBoxContainer.new()
			vb_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_foot.add_child(vb_info)

			var lbl_n := Label.new()
			lbl_n.text = str(t["nombre"]).to_upper()
			if font_tit: lbl_n.add_theme_font_override("font", font_tit)
			lbl_n.add_theme_font_size_override("font_size", 16)
			lbl_n.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0) if equipada else Color(0.92, 0.94, 0.96, 1.0))
			vb_info.add_child(lbl_n)

			var lbl_s := Label.new()
			lbl_s.text = str(t["sub"])
			lbl_s.add_theme_font_size_override("font_size", 13)
			lbl_s.add_theme_color_override("font_color", Color(0.58, 0.62, 0.68, 0.95))
			vb_info.add_child(lbl_s)

			var btn_sel := Button.new()
			btn_sel.text = "EQUIPADA" if equipada else "SELECCIONAR"
			btn_sel.disabled = equipada
			btn_sel.custom_minimum_size = Vector2(150, 42)
			if font_tit: btn_sel.add_theme_font_override("font", font_tit)
			btn_sel.add_theme_font_size_override("font_size", 13)
			var sb_sel := StyleBoxFlat.new()
			sb_sel.bg_color = Color(0.18, 0.14, 0.07, 0.94) if not equipada else Color(0.10, 0.22, 0.14, 0.92)
			sb_sel.set_border_width_all(1)
			sb_sel.border_color = Color(0.88, 0.68, 0.28, 0.95) if not equipada else Color(0.28, 0.88, 0.54, 0.9)
			sb_sel.set_corner_radius_all(8)
			btn_sel.add_theme_stylebox_override("normal", sb_sel)
			btn_sel.add_theme_stylebox_override("hover", sb_sel)
			btn_sel.add_theme_stylebox_override("disabled", sb_sel)
			btn_sel.pressed.connect(func():
				var du_sel := get_node_or_null("/root/DatosUsuario")
				if du_sel:
					if "tarjeta_id" in du_sel: du_sel.tarjeta_id = tid
					if "tarjeta_url" in du_sel: du_sel.tarjeta_url = truta
					du_sel.save_local()
				_play_sfx()
				_actualizar_panel_tarjetas_grande()
				_abrir_modal_tarjetas()
			)
			hb_foot.add_child(btn_sel)

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(480, 280)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _crear_modal_nick() -> void:
	# Eliminar modal previo si existe
	var modal_prev = get_node_or_null("ModalNickLayer")
	if modal_prev:
		modal_prev.queue_free()

	var canvas_layer = CanvasLayer.new()
	canvas_layer.name = "ModalNickLayer"
	canvas_layer.layer = 105
	add_child(canvas_layer)

	var backdrop = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.04, 0.80)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			canvas_layer.queue_free()
	)
	canvas_layer.add_child(backdrop)

	var top_wrap = MarginContainer.new()
	top_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_wrap.add_theme_constant_override("margin_left", 160)
	top_wrap.add_theme_constant_override("margin_right", 160)
	top_wrap.add_theme_constant_override("margin_top", 38)
	canvas_layer.add_child(top_wrap)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 440)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.pivot_offset = Vector2(490, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.07, 0.08, 0.97)
	panel_sb.set_border_width_all(1)
	panel_sb.border_color = Color(0.78, 0.81, 0.85, 0.26)
	panel_sb.set_corner_radius_all(18)
	panel_sb.shadow_size = 20
	panel_sb.shadow_color = Color(0, 0, 0, 0.72)
	panel_sb.shadow_offset = Vector2(0, 10)
	panel_sb.content_margin_left = 44
	panel_sb.content_margin_right = 44
	panel_sb.content_margin_top = 34
	panel_sb.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", panel_sb)
	top_wrap.add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	var font_tit: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	var vb_hdr = VBoxContainer.new()
	vb_hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(vb_hdr)

	var title = Label.new()
	title.text = "EDITAR NOMBRE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	if font_tit: title.add_theme_font_override("font", font_tit)
	title.add_theme_font_size_override("font_size", 38)
	vb_hdr.add_child(title)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	var line_edit = LineEdit.new()
	line_edit.name = "LineEditNick"
	line_edit.custom_minimum_size = Vector2(0, 82)
	line_edit.placeholder_text = "Ingresa tu indicativo (mín. 3 letras)..."
	line_edit.max_length = 16
	line_edit.text = labelnombre.text if labelnombre else ""
	line_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_tit: line_edit.add_theme_font_override("font", font_tit)

	var edit_sb = StyleBoxFlat.new()
	edit_sb.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	edit_sb.set_border_width_all(1)
	edit_sb.border_color = Color(0.78, 0.81, 0.85, 0.25)
	edit_sb.set_corner_radius_all(14)
	edit_sb.content_margin_left = 24
	edit_sb.content_margin_right = 24

	var edit_focus = edit_sb.duplicate() as StyleBoxFlat
	edit_focus.set_border_width_all(2)
	edit_focus.border_color = Color(0.88, 0.68, 0.28, 0.95)

	line_edit.add_theme_stylebox_override("normal", edit_sb)
	line_edit.add_theme_stylebox_override("focus", edit_focus)
	line_edit.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
	line_edit.add_theme_font_size_override("font_size", 28)
	vbox.add_child(line_edit)

	var lbl_info = Label.new()
	lbl_info.text = "%d / 16 caracteres" % line_edit.text.length()
	lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_info.add_theme_color_override("font_color", Color(0.56, 0.60, 0.66, 0.92))
	lbl_info.add_theme_font_size_override("font_size", 15)
	vbox.add_child(lbl_info)
	line_edit.text_changed.connect(func(txt: String):
		var limpio := txt.strip_edges()
		if limpio.length() < 3:
			lbl_info.text = "Mínimo 3 caracteres (%d / 16)" % txt.length()
			lbl_info.add_theme_color_override("font_color", Color(0.88, 0.42, 0.38, 0.95))
		else:
			lbl_info.text = "%d / 16 caracteres" % txt.length()
			lbl_info.add_theme_color_override("font_color", Color(0.28, 0.88, 0.54, 0.95))
	)

	var btn_hbox = HBoxContainer.new()
	btn_hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(btn_hbox)

	var btn_cancelar = Button.new()
	btn_cancelar.text = "CANCELAR"
	btn_cancelar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cancelar.custom_minimum_size = Vector2(0, 72)
	btn_cancelar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font_tit: btn_cancelar.add_theme_font_override("font", font_tit)
	btn_cancelar.add_theme_font_size_override("font_size", 22)
	var sb_cancel = StyleBoxFlat.new()
	sb_cancel.bg_color = Color(0.18, 0.07, 0.07, 0.90)
	sb_cancel.set_border_width_all(1)
	sb_cancel.border_color = Color(0.78, 0.28, 0.26, 0.92)
	sb_cancel.set_corner_radius_all(14)
	var sb_cancel_hov = sb_cancel.duplicate() as StyleBoxFlat
	sb_cancel_hov.bg_color = Color(0.28, 0.10, 0.10, 0.96)
	btn_cancelar.add_theme_stylebox_override("normal", sb_cancel)
	btn_cancelar.add_theme_stylebox_override("hover", sb_cancel_hov)
	btn_cancelar.add_theme_stylebox_override("pressed", sb_cancel_hov)
	btn_cancelar.add_theme_color_override("font_color", Color(0.96, 0.84, 0.84, 1.0))
	btn_cancelar.pressed.connect(func(): canvas_layer.queue_free())
	btn_hbox.add_child(btn_cancelar)

	var btn_guardar = Button.new()
	btn_guardar.text = "GUARDAR CAMBIOS"
	btn_guardar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_guardar.custom_minimum_size = Vector2(0, 72)
	btn_guardar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font_tit: btn_guardar.add_theme_font_override("font", font_tit)
	btn_guardar.add_theme_font_size_override("font_size", 22)
	var sb_save = StyleBoxFlat.new()
	sb_save.bg_color = Color(0.20, 0.15, 0.07, 0.94)
	sb_save.set_border_width_all(2)
	sb_save.border_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_save.set_corner_radius_all(14)
	var sb_save_hov = sb_save.duplicate() as StyleBoxFlat
	sb_save_hov.bg_color = Color(0.30, 0.22, 0.09, 0.98)
	btn_guardar.add_theme_stylebox_override("normal", sb_save)
	btn_guardar.add_theme_stylebox_override("hover", sb_save_hov)
	btn_guardar.add_theme_stylebox_override("pressed", sb_save_hov)
	btn_guardar.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	btn_guardar.pressed.connect(func(): _confirmar_modal_nick(line_edit.text.strip_edges(), canvas_layer))
	btn_hbox.add_child(btn_guardar)

	# Animación modal
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw = create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	line_edit.grab_focus()
	line_edit.caret_column = line_edit.text.length()

func _confirmar_modal_nick(nuevo_nombre: String, modal_layer: CanvasLayer) -> void:
	if nuevo_nombre.length() < 3:
		return

	if DatosUsuario.has_method("set_nombre_usuario"):
		DatosUsuario.set_nombre_usuario(nuevo_nombre, true)
	elif "nombre_usuario" in DatosUsuario:
		DatosUsuario.nombre_usuario = nuevo_nombre
		if DatosUsuario.has_method("save_local"):
			DatosUsuario.save_local()
			
	nombre_usuario_cambiado.emit(nuevo_nombre)
	_play_sfx()
	modal_layer.queue_free()
	_actualizar_ui_completa()

# ==============================================================================
# GESTIÓN DE LICENCIAS
# ==============================================================================
func _cargar_licencias() -> void:
	# B1 siempre activa por defecto (Conductor de Vehículo Liviano)
	_actualizar_tarjeta_licencia(card_lic_b1, true, "B1")
	
	var c1_activo = DatosUsuario.get("licencia_c1") if "licencia_c1" in DatosUsuario else true
	_actualizar_tarjeta_licencia(card_lic_c1, c1_activo, "C1")
	
	var c2_activo = DatosUsuario.get("licencia_c2") if "licencia_c2" in DatosUsuario else false
	_actualizar_tarjeta_licencia(card_lic_c2, c2_activo, "C2")
	
	var c3_activo = DatosUsuario.get("licencia_c3") if "licencia_c3" in DatosUsuario else false
	_actualizar_tarjeta_licencia(card_lic_c3, c3_activo, "C3")

func _actualizar_tarjeta_licencia(card: PanelContainer, habilitada: bool, categoria: String) -> void:
	if not card:
		return
		
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(1)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	
	if habilitada:
		sb.bg_color = Color(0.10, 0.12, 0.14, 0.85)
		sb.border_color = Color(0.88, 0.68, 0.28, 0.6)
		card.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		sb.bg_color = Color(0.06, 0.07, 0.08, 0.6)
		sb.border_color = Color(0.35, 0.38, 0.42, 0.3)
		card.modulate = Color(0.65, 0.65, 0.65, 0.7)
		
	card.add_theme_stylebox_override("panel", sb)

# ==============================================================================
# SISTEMA INTERACTIVO DE LOGROS Y RECOMPENSAS
# ==============================================================================
func _cargar_logros_guardados() -> void:
	logros_reclamados.clear()
	var cfg = ConfigFile.new()
	var err = cfg.load(CONFIG_LOGROS_PATH)
	if err == OK:
		for clave in cfg.get_section_keys("logros"):
			logros_reclamados[clave] = cfg.get_value("logros", clave, false)

func _guardar_logros() -> void:
	var cfg = ConfigFile.new()
	for clave in logros_reclamados.keys():
		cfg.set_value("logros", clave, logros_reclamados[clave])
	cfg.save(CONFIG_LOGROS_PATH)

func _actualizar_estado_logros() -> void:
	_configurar_boton_logro(btn_reclamar1, "primer_viaje")
	_configurar_boton_logro(btn_reclamar2, "patron_asfalto")
	_configurar_boton_logro(btn_reclamar3, "rey_carretera")
	_configurar_boton_logro(btn_reclamar4, "dueno_flota")

func _configurar_boton_logro(btn: Button, id_logro: String) -> void:
	if not btn:
		return
	var reclamado = logros_reclamados.get(id_logro, false)
	if reclamado:
		btn.text = "RECLAMADO"
		btn.disabled = true
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.14, 0.16, 0.6)
		sb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("disabled", sb)
		btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.6, 0.7))
	else:
		btn.text = "RECLAMAR"
		btn.disabled = false
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.95)
		sb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))

func _reclamar_logro(id_logro: String, recompensa_dinero: int, recompensa_xp: int, btn: Button) -> void:
	if logros_reclamados.get(id_logro, false):
		return

	logros_reclamados[id_logro] = true
	_guardar_logros()
	
	# Premiar al usuario
	if DatosUsuario.has_method("agregar_dinero"):
		DatosUsuario.agregar_dinero(recompensa_dinero)
	elif "dinero" in DatosUsuario:
		DatosUsuario.dinero += recompensa_dinero
		
	if DatosUsuario.has_method("agregar_experiencia"):
		DatosUsuario.agregar_experiencia(recompensa_xp)
	elif "experiencia" in DatosUsuario:
		DatosUsuario.experiencia += recompensa_xp
		
	if DatosUsuario.has_method("guardar_datos"):
		DatosUsuario.guardar_datos()

	_play_sfx("res://recursos/efectos/money.mp3")
	_configurar_boton_logro(btn, id_logro)
	_actualizar_ui_completa()

# ==============================================================================
# NAVEGACIÓN Y SESIÓN
# ==============================================================================
func _on_btn_home_pressed() -> void:
	_play_sfx()
	var ruta_moderna = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
	if DatosUsuario and "escenas_precargadas" in DatosUsuario and DatosUsuario.escenas_precargadas.has(ruta_moderna):
		var ps: PackedScene = DatosUsuario.escenas_precargadas[ruta_moderna] as PackedScene
		if ps:
			get_tree().change_scene_to_packed(ps)
			return
	if DatosUsuario:
		DatosUsuario.cambiar_escena(ruta_moderna)
	elif ResourceLoader.exists(ruta_moderna):
		get_tree().change_scene_to_file(ruta_moderna)
	else:
		push_error("No se encontró MainMenuModerno.tscn")

func _on_btn_cerrar_sesion_pressed() -> void:
	_play_sfx()

	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("cerrar_sesion"):
		sb.cerrar_sesion()

	# Desconectar / cerrar sesión en Firebase o Auth si existe
	if Engine.has_singleton("Firebase"):
		var fb = Engine.get_singleton("Firebase")
		if fb.has_method("logout"):
			fb.logout()
	elif has_node("/root/Firebase"):
		var fb_node = get_node("/root/Firebase")
		if fb_node.has_node("Auth") and fb_node.get_node("Auth").has_method("logout"):
			fb_node.get_node("Auth").logout()

	if DatosUsuario.has_method("cerrar_sesion"):
		DatosUsuario.cerrar_sesion()

	var ruta_login = "res://interfaz/pantallas/login/Login.tscn"
	if ResourceLoader.exists(ruta_login):
		get_tree().change_scene_to_file(ruta_login)
	else:
		get_tree().change_scene_to_file("res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn")
