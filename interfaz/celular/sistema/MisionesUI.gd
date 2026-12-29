extends Control

signal volver_pressed()

const C_BG_GLASS_DARK := Color(0.06, 0.07, 0.08, 0.95)
const C_SURFACE_CARD  := Color(0.09, 0.10, 0.12, 0.92)
const C_BORDER_FROST  := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER         := Color(0.88, 0.68, 0.28, 0.95)
const C_TEXT_PRIMARY  := Color(0.88, 0.90, 0.93, 0.95)
const C_TEXT_MUTED    := Color(0.58, 0.62, 0.68, 0.88)
const C_GREEN_OK      := Color(0.24, 0.85, 0.48, 0.95)

var _font: FontFile = null
var _font_body: FontFile = null
var _list_vbox: VBoxContainer = null

func _ready() -> void:
	_font = load("res://recursos/fonts/Moderniz.otf") as FontFile
	if ResourceLoader.exists("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf"):
		_font_body = load("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf") as FontFile

	var bg_panel = Panel.new()
	bg_panel.name = "BGPanel"
	bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = C_BG_GLASS_DARK
	bg_style.set_border_width_all(1)
	bg_style.border_color = C_BORDER_FROST
	bg_style.set_corner_radius_all(16)
	bg_panel.add_theme_stylebox_override("panel", bg_style)
	add_child(bg_panel)

	var root = VBoxContainer.new()
	root.name = "RootVBox"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(root)

	var header_margin = MarginContainer.new()
	header_margin.custom_minimum_size = Vector2(0, 70)
	header_margin.add_theme_constant_override("margin_left", 20)
	header_margin.add_theme_constant_override("margin_right", 20)
	header_margin.add_theme_constant_override("margin_top", 15)
	root.add_child(header_margin)

	var header_hbox = HBoxContainer.new()
	header_margin.add_child(header_hbox)

	var back_btn = Button.new()
	back_btn.text = "< VOLVER"
	back_btn.custom_minimum_size = Vector2(180, 62)
	back_btn.focus_mode = Control.FOCUS_NONE
	if _font:
		back_btn.add_theme_font_override("font", _font)
	back_btn.add_theme_font_size_override("font_size", 24)
	back_btn.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	var sb_back := StyleBoxFlat.new()
	sb_back.bg_color = Color(0.08, 0.09, 0.11, 0.82)
	sb_back.set_border_width_all(1)
	sb_back.border_color = C_BORDER_FROST
	sb_back.set_corner_radius_all(10)
	back_btn.add_theme_stylebox_override("normal", sb_back)
	back_btn.pressed.connect(func(): emit_signal("volver_pressed"))
	header_hbox.add_child(back_btn)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(spacer)

	var title_lbl = Label.new()
	title_lbl.text = "MISIONES Y LICENCIAS"
	if _font:
		title_lbl.add_theme_font_override("font", _font)
	title_lbl.add_theme_font_size_override("font_size", 36)
	title_lbl.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	header_hbox.add_child(title_lbl)

	var spacer2 = Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(spacer2)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var scroll_margin = MarginContainer.new()
	scroll_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_left", 20)
	scroll_margin.add_theme_constant_override("margin_right", 20)
	scroll_margin.add_theme_constant_override("margin_bottom", 20)
	root.add_child(scroll_margin)
	scroll_margin.add_child(scroll)

	var list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 15)
	scroll.add_child(list_vbox)
	_list_vbox = list_vbox

	_populate_missions(list_vbox)

func actualizar_lista() -> void:
	if _list_vbox:
		_populate_missions(_list_vbox)

func _populate_missions(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()

	var coord_academia := Vector3(12.0, 0.0, 80.0)
	var coord_mensajero := Vector3(45.0, 0.0, 20.0)

	# Licencia C1 (Tutorial inicial disfrazado de examen de conducción — gratuito y sin penalización de intentos)
	var tiene_c1: bool = DatosUsuario.tiene_licencia("C1") if (DatosUsuario and DatosUsuario.has_method("tiene_licencia")) else false
	container.add_child(_create_mission_card(
		"Examen Licencia C1 — Camionetas y Livianos (Tutorial)",
		"Aprende los controles del vehículo en una prueba práctica guiada en la Academia Automovilística (encendido, luces, cambios, frenado y parqueo). Exenta de cobro e intentos ilimitados.",
		"Desbloquea Licencia C1 (Camionetas) + 100 EXP",
		tiene_c1,
		coord_academia
	))

	# Licencia C2 (Camión Rígido)
	var tiene_c2: bool = DatosUsuario.tiene_licencia("C2") if (DatosUsuario and DatosUsuario.has_method("tiene_licencia")) else false
	container.add_child(_create_mission_card(
		"Examen Licencia C2 — Camión Rígido",
		"Dirígete a la Academia Automovilística. Costo de prueba: $ 450.000 (tienes 3 intentos para aprobar; si repruebas se te devuelve el 50%: $ 225.000).",
		"Desbloquea Camiones Rígidos + 150 EXP",
		tiene_c2,
		coord_academia
	))

	# Licencia C3 (Tractomula)
	var tiene_c3: bool = DatosUsuario.tiene_licencia("C3") if (DatosUsuario and DatosUsuario.has_method("tiene_licencia")) else false
	container.add_child(_create_mission_card(
		"Examen Licencia C3 — Tractomula Pesada",
		"Prueba maestra de maniobra con tráiler en la Academia Automovilística. Costo de prueba: $ 1.100.000 (3 intentos; devolución del 50% si repruebas: $ 550.000).",
		"Desbloquea Tractomulas C3 + 300 EXP",
		tiene_c3,
		coord_academia
	))

	# Misión: Reparto Inicial
	var completada_rep: bool = DatosUsuario.mision_reparto_completada if DatosUsuario else false
	container.add_child(_create_mission_card(
		"Reparto Urbano Inicial",
		"Interactúa con el jefe de logística en la base de mensajería y completa tu primera ruta de entrega de paquetes.",
		"Pago $ 180.000 + Reputación",
		completada_rep,
		coord_mensajero
	))

func _create_mission_card(title: String, desc: String, reward: String, completed: bool, gps_target: Vector3) -> PanelContainer:
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style = StyleBoxFlat.new()
	style.bg_color = C_SURFACE_CARD
	style.set_border_width_all(1)
	style.border_color = C_GREEN_OK if completed else C_BORDER_FROST
	style.set_corner_radius_all(14)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title_hbox = HBoxContainer.new()
	title_hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(title_hbox)

	var title_lbl = Label.new()
	title_lbl.text = title
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font:
		title_lbl.add_theme_font_override("font", _font)
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", C_AMBER)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hbox.add_child(title_lbl)

	var badge = Label.new()
	var badge_style = StyleBoxFlat.new()
	badge_style.content_margin_left = 12
	badge_style.content_margin_right = 12
	badge_style.content_margin_top = 6
	badge_style.content_margin_bottom = 6
	badge_style.set_corner_radius_all(8)
	badge_style.set_border_width_all(1)

	if completed:
		badge.text = "APROBADA"
		badge.add_theme_color_override("font_color", C_GREEN_OK)
		badge_style.bg_color = Color(0.06, 0.18, 0.10, 0.90)
		badge_style.border_color = Color(0.24, 0.85, 0.48, 0.45)
	else:
		badge.text = "DISPONIBLE"
		badge.add_theme_color_override("font_color", C_AMBER)
		badge_style.bg_color = Color(0.18, 0.14, 0.06, 0.90)
		badge_style.border_color = Color(0.88, 0.68, 0.28, 0.45)

	badge.add_theme_stylebox_override("normal", badge_style)
	if _font:
		badge.add_theme_font_override("font", _font)
	badge.add_theme_font_size_override("font_size", 18)
	title_hbox.add_child(badge)

	var sep = HSeparator.new()
	sep.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(sep)

	var desc_lbl = Label.new()
	desc_lbl.text = desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_body:
		desc_lbl.add_theme_font_override("font", _font_body)
	desc_lbl.add_theme_font_size_override("font_size", 22)
	desc_lbl.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	vbox.add_child(desc_lbl)

	var reward_lbl = Label.new()
	reward_lbl.text = "BENEFICIO: " + reward
	if _font:
		reward_lbl.add_theme_font_override("font", _font)
	reward_lbl.add_theme_font_size_override("font_size", 20)
	reward_lbl.add_theme_color_override("font_color", C_GREEN_OK)
	vbox.add_child(reward_lbl)

	if not completed:
		var track_btn = Button.new()
		track_btn.text = "MARCAR RUTA EN GPS"
		track_btn.custom_minimum_size = Vector2(0, 64)
		track_btn.focus_mode = Control.FOCUS_NONE
		var t_style = StyleBoxFlat.new()
		t_style.bg_color = C_AMBER
		t_style.set_border_width_all(1)
		t_style.border_color = Color(1.0, 0.9, 0.6, 0.85)
		t_style.set_corner_radius_all(10)
		t_style.content_margin_top = 10
		t_style.content_margin_bottom = 10
		track_btn.add_theme_stylebox_override("normal", t_style)
		if _font:
			track_btn.add_theme_font_override("font", _font)
		track_btn.add_theme_font_size_override("font_size", 22)
		track_btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
		track_btn.pressed.connect(func():
			var target_pos = gps_target
			var nodes = get_tree().get_nodes_in_group("AcademiaSpawnPoint")
			if nodes.size() > 0 and title.contains("Licencia"):
				target_pos = nodes[0].global_position
			if CelularUI.instance:
				CelularUI.instance.notificar("Ruta establecida en GPS 📍", "info")
				var gps_line = CelularUI.instance.get("gps_line")
				if gps_line and gps_line.has_method("set_destination"):
					gps_line.call("set_destination", target_pos)
				CelularUI.instance.call("_switch_app", "waze")
		)
		vbox.add_child(track_btn)

	return card
