extends Control
class_name GaleriaAppUI

# ══════════════════════════════════════════════════════════════════════════════
# GaleriaAppUI.gd — Galería Aérea de Fotos y Videos para la Tableta
# Visor a pantalla completa de la tableta con controles flotantes ocultables
# ══════════════════════════════════════════════════════════════════════════════

signal volver_pressed()

const C_BG_DARK    := Color(0.055, 0.065, 0.080, 0.98)
const C_CARD       := Color(0.085, 0.095, 0.118, 0.94)
const C_ELEVATED   := Color(0.120, 0.138, 0.170, 0.96)
const C_BORDER     := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER      := Color(0.88, 0.68, 0.28, 0.96)
const C_CRIMSON    := Color(0.78, 0.28, 0.26, 0.96)
const C_GREEN      := Color(0.14, 0.85, 0.45, 0.96)
const C_TEXT       := Color(0.93, 0.95, 0.97, 0.98)
const C_TEXT_MUTED := Color(0.58, 0.62, 0.68, 0.90)

const ICO_APP        := "res://recursos/iconos app/app_galeria.svg"
const ICO_PLAY       := "res://recursos/iconos app/dron/ico_play.svg"
const ICO_DESCARGAR  := "res://recursos/iconos app/dron/ico_descargar.svg"
const ICO_ELIMINAR   := "res://recursos/iconos app/dron/ico_eliminar.svg"
const ICO_ACTUALIZAR := "res://recursos/iconos app/dron/ico_actualizar.svg"
const ICO_SALIR      := "res://recursos/iconos app/dron/ico_salir.svg"
const ICO_FOTO       := "res://recursos/iconos app/dron/ico_foto.svg"
const ICO_VELOCIDAD  := "res://recursos/iconos app/dron/ico_velocidad.svg"

var _font: FontFile = null
var _galeria_filtro: String = "todo"
var _btn_filt_todo: Button = null
var _btn_filt_videos: Button = null
var _btn_filt_fotos: Button = null
var _galeria_grid: GridContainer = null

var _toast_panel: PanelContainer = null
var _toast_lbl: Label = null
var _btn_abrir_carpeta: Button = null
var _ultima_carpeta_exportada: String = ""

# Visor de Fotos Pantalla Completa
var _photo_overlay: Panel = null
var _photo_tex: TextureRect = null
var _photo_ui_wrap: Control = null
var _photo_info_lbl: Label = null
var _photo_list_cache: Array[Dictionary] = []
var _photo_idx: int = 0

# Reproductor de Video Pantalla Completa
var _player_overlay: Panel = null
var _player_tex: TextureRect = null
var _player_info_lbl: Label = null
var _player_slider: HSlider = null
var _player_play_btn: Button = null
var _player_video_info: Dictionary = {}
var _player_frames: Array[String] = []
var _player_idx: int = 0
var _player_playing: bool = false
var _player_accum: float = 0.0
var _player_speed: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load("res://recursos/fonts/Moderniz.otf") as FontFile
	_construir_ui()

func _construir_ui() -> void:
	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _st_panel(C_BG_DARK, 16, C_BORDER, 0))
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 18)
	bg.add_child(m)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	m.add_child(root)

	# ── Header con Filtros Integrados ──
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(54, 54)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = load(ICO_APP) as Texture2D
	header.add_child(ico)

	var title := Label.new()
	title.text = "GALERIA"
	if _font: title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", C_TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_btn_filt_todo = _crear_boton_compacto("TODO", C_AMBER, func(): _set_galeria_filtro("todo"), 17, Vector2(140, 54))
	header.add_child(_btn_filt_todo)

	_btn_filt_videos = _crear_boton_compacto("VIDEO", C_ELEVATED, func(): _set_galeria_filtro("videos"), 17, Vector2(150, 54), ICO_PLAY, 26)
	header.add_child(_btn_filt_videos)

	_btn_filt_fotos = _crear_boton_compacto("FOTO", C_ELEVATED, func(): _set_galeria_filtro("fotos"), 17, Vector2(150, 54), ICO_FOTO, 28)
	header.add_child(_btn_filt_fotos)

	var btn_ref := _crear_boton_compacto("", C_ELEVATED, func(): actualizar_galeria(), 18, Vector2(58, 54), ICO_ACTUALIZAR, 30)
	header.add_child(btn_ref)

	# ── Grilla de Capturas ──
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_galeria_grid = GridContainer.new()
	_galeria_grid.columns = 3
	_galeria_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_galeria_grid.add_theme_constant_override("h_separation", 16)
	_galeria_grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(_galeria_grid)

	_construir_toast(root)

	# Overlays a PANTALLA COMPLETA de la tableta (directamente hijos de GaleriaAppUI)
	_construir_visor_foto_overlay(self)
	_construir_reproductor_overlay(self)

	actualizar_galeria()

func _set_galeria_filtro(filtro: String) -> void:
	_galeria_filtro = filtro
	_aplicar_estilo(_btn_filt_todo, filtro == "todo", C_AMBER)
	_aplicar_estilo(_btn_filt_videos, filtro == "videos", C_AMBER)
	_aplicar_estilo(_btn_filt_fotos, filtro == "fotos", C_AMBER)
	actualizar_galeria()

func actualizar_galeria() -> void:
	if not is_instance_valid(_galeria_grid):
		return
	for c in _galeria_grid.get_children():
		c.queue_free()

	var videos := DronGrabadorVideo.listar_videos()
	var fotos := DronGrabadorVideo.listar_fotos()
	_photo_list_cache = fotos

	if is_instance_valid(_btn_filt_todo):
		_btn_filt_todo.text = "TODO (%d)" % (videos.size() + fotos.size())
	if is_instance_valid(_btn_filt_videos):
		_btn_filt_videos.text = "VIDEO (%d)" % videos.size()
	if is_instance_valid(_btn_filt_fotos):
		_btn_filt_fotos.text = "FOTO (%d)" % fotos.size()

	var mostrar_videos := (_galeria_filtro == "todo" or _galeria_filtro == "videos")
	var mostrar_fotos := (_galeria_filtro == "todo" or _galeria_filtro == "fotos")
	var hay_items := (mostrar_videos and not videos.is_empty()) or (mostrar_fotos and not fotos.is_empty())

	if not hay_items:
		var empty := Label.new()
		empty.text = "Sin fotos ni videos guardados.\nUsa la app DRON para capturar."
		empty.add_theme_font_size_override("font_size", 22)
		empty.add_theme_color_override("font_color", C_TEXT_MUTED)
		_galeria_grid.add_child(empty)
		return

	if mostrar_fotos:
		for i in range(fotos.size()):
			_galeria_grid.add_child(_crear_tarjeta_foto(fotos[i], i))
	if mostrar_videos:
		for v in videos:
			_galeria_grid.add_child(_crear_tarjeta_video(v))

func _crear_preview_grande(img_path: String, badge_texto: String, badge_col: Color, on_click: Callable) -> Control:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(0, 175)
	wrap.add_theme_stylebox_override("panel", _st_panel(Color(0.03, 0.04, 0.05, 1.0), 12, C_BORDER, 2))

	var tex := TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gpath := ProjectSettings.globalize_path(img_path)
	if FileAccess.file_exists(gpath):
		var img := Image.load_from_file(gpath)
		if img and not img.is_empty():
			tex.texture = ImageTexture.create_from_image(img)
	wrap.add_child(tex)

	var click_btn := Button.new()
	click_btn.flat = true
	click_btn.focus_mode = Control.FOCUS_NONE
	click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_btn.pressed.connect(on_click)
	wrap.add_child(click_btn)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.anchor_left = 0.03; badge.anchor_top = 0.06
	badge.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.88), 6, badge_col, 5))
	var b_lbl := Label.new()
	b_lbl.text = badge_texto
	if _font: b_lbl.add_theme_font_override("font", _font)
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", badge_col)
	badge.add_child(b_lbl)
	wrap.add_child(badge)

	return wrap

func _crear_tarjeta_video(v: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _st_panel(C_CARD, 14, C_BORDER, 10))

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	card.add_child(root_v)

	root_v.add_child(_crear_preview_grande(
		str(v.get("thumb", "")),
		"%ss" % str(v.get("duration_sec", 0)),
		C_AMBER,
		func(): _abrir_reproductor(v)
	))

	var btns_h := HBoxContainer.new()
	btns_h.add_theme_constant_override("separation", 8)
	root_v.add_child(btns_h)

	var b_play := _crear_boton_compacto("", C_AMBER, func(): _abrir_reproductor(v), 18, Vector2(64, 52), ICO_PLAY, 28)
	b_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_h.add_child(b_play)

	var b_dl := _crear_boton_compacto("", C_GREEN, func(): _descargar_video(v), 18, Vector2(64, 52), ICO_DESCARGAR, 28)
	b_dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_h.add_child(b_dl)

	var b_del := _crear_boton_compacto("", C_CRIMSON, func():
		DronGrabadorVideo.eliminar_video(str(v.get("id", "")))
		actualizar_galeria()
		_mostrar_toast("Video eliminado")
	, 18, Vector2(56, 52), ICO_ELIMINAR, 28)
	btns_h.add_child(b_del)

	return card

func _crear_tarjeta_foto(f: Dictionary, idx: int = 0) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _st_panel(C_CARD, 14, C_BORDER, 10))

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	card.add_child(root_v)

	var res_str := "%dx%d" % [int(f.get("width", 0)), int(f.get("height", 0))] if int(f.get("width", 0)) > 0 else "FOTO"
	root_v.add_child(_crear_preview_grande(
		str(f.get("path", "")),
		res_str,
		C_GREEN,
		func(): _abrir_visor_foto(idx)
	))

	var btns_h := HBoxContainer.new()
	btns_h.add_theme_constant_override("separation", 8)
	root_v.add_child(btns_h)

	var b_view := _crear_boton_compacto("", C_AMBER, func(): _abrir_visor_foto(idx), 18, Vector2(64, 52), ICO_FOTO, 30)
	b_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_h.add_child(b_view)

	var b_dl := _crear_boton_compacto("", C_GREEN, func(): _descargar_foto(f), 18, Vector2(64, 52), ICO_DESCARGAR, 28)
	b_dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_h.add_child(b_dl)

	var b_del := _crear_boton_compacto("", C_CRIMSON, func():
		DronGrabadorVideo.eliminar_foto(str(f.get("id", "")))
		actualizar_galeria()
		_mostrar_toast("Foto eliminada")
	, 18, Vector2(56, 52), ICO_ELIMINAR, 28)
	btns_h.add_child(b_del)

	return card

# ══════════════════════════════════════════════════════════════════════════════
# VISOR DE FOTOS A PANTALLA COMPLETA DE LA TABLETA
# ══════════════════════════════════════════════════════════════════════════════

func _construir_visor_foto_overlay(parent: Control) -> void:
	_photo_overlay = Panel.new()
	_photo_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_overlay.add_theme_stylebox_override("panel", _st_panel(Color(0.02, 0.025, 0.035, 1.0), 14, C_BORDER, 0))
	_photo_overlay.visible = false
	parent.add_child(_photo_overlay)

	# Imagen ocupando el 100% de la pantalla de la tableta
	_photo_tex = TextureRect.new()
	_photo_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_tex.mouse_filter = Control.MOUSE_FILTER_STOP
	_photo_tex.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if is_instance_valid(_photo_ui_wrap):
				_photo_ui_wrap.visible = not _photo_ui_wrap.visible
		elif ev is InputEventScreenTouch and ev.pressed:
			if is_instance_valid(_photo_ui_wrap):
				_photo_ui_wrap.visible = not _photo_ui_wrap.visible
	)
	_photo_overlay.add_child(_photo_tex)

	# Controles flotantes semitransparentes (se ocultan al tocar la foto)
	_photo_ui_wrap = Control.new()
	_photo_ui_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_ui_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_overlay.add_child(_photo_ui_wrap)

	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.02; top_bar.anchor_right = 0.98
	top_bar.anchor_top = 0.02; top_bar.anchor_bottom = 0.02
	top_bar.offset_bottom = 62.0
	top_bar.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.78), 12, C_BORDER, 8))
	_photo_ui_wrap.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_bar.add_child(top_h)
	_photo_info_lbl = Label.new()
	_photo_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font: _photo_info_lbl.add_theme_font_override("font", _font)
	_photo_info_lbl.add_theme_font_size_override("font_size", 19)
	_photo_info_lbl.add_theme_color_override("font_color", C_AMBER)
	_photo_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_h.add_child(_photo_info_lbl)

	var b_close := _crear_boton_compacto("✕", C_CRIMSON, func(): _photo_overlay.visible = false, 20, Vector2(54, 46))
	top_h.add_child(b_close)

	var bot_bar := PanelContainer.new()
	bot_bar.anchor_left = 0.5; bot_bar.anchor_right = 0.5
	bot_bar.anchor_top = 1.0; bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = -220.0; bot_bar.offset_right = 220.0
	bot_bar.offset_top = -76.0; bot_bar.offset_bottom = -12.0
	bot_bar.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.80), 14, C_BORDER, 8))
	_photo_ui_wrap.add_child(bot_bar)

	var ctrl_h := HBoxContainer.new()
	ctrl_h.add_theme_constant_override("separation", 12)
	ctrl_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.add_child(ctrl_h)

	var b_prev := _crear_boton_compacto("◀", C_ELEVATED, func():
		if not _photo_list_cache.is_empty():
			_photo_idx = (_photo_idx - 1 + _photo_list_cache.size()) % _photo_list_cache.size()
			_mostrar_foto_en_visor(_photo_idx)
	, 22, Vector2(72, 48))
	ctrl_h.add_child(b_prev)

	var b_dl := _crear_boton_compacto(".PNG", C_GREEN, func():
		if _photo_idx >= 0 and _photo_idx < _photo_list_cache.size():
			_descargar_foto(_photo_list_cache[_photo_idx])
	, 18, Vector2(130, 48), ICO_DESCARGAR, 26)
	ctrl_h.add_child(b_dl)

	var b_del := _crear_boton_compacto("", C_CRIMSON, func():
		if _photo_idx >= 0 and _photo_idx < _photo_list_cache.size():
			DronGrabadorVideo.eliminar_foto(str(_photo_list_cache[_photo_idx].get("id", "")))
			_photo_overlay.visible = false
			actualizar_galeria()
			_mostrar_toast("Foto eliminada")
	, 18, Vector2(58, 48), ICO_ELIMINAR, 26)
	ctrl_h.add_child(b_del)

	var b_next := _crear_boton_compacto("▶", C_ELEVATED, func():
		if not _photo_list_cache.is_empty():
			_photo_idx = (_photo_idx + 1) % _photo_list_cache.size()
			_mostrar_foto_en_visor(_photo_idx)
	, 22, Vector2(72, 48))
	ctrl_h.add_child(b_next)

func _abrir_visor_foto(idx: int) -> void:
	if _photo_list_cache.is_empty():
		return
	_photo_idx = clampi(idx, 0, _photo_list_cache.size() - 1)
	_mostrar_foto_en_visor(_photo_idx)
	if is_instance_valid(_photo_ui_wrap):
		_photo_ui_wrap.visible = true
	_photo_overlay.visible = true

func _mostrar_foto_en_visor(idx: int) -> void:
	if idx < 0 or idx >= _photo_list_cache.size():
		return
	var f := _photo_list_cache[idx]
	var p_path := ProjectSettings.globalize_path(str(f.get("path", "")))
	if FileAccess.file_exists(p_path):
		var img := Image.load_from_file(p_path)
		if img and not img.is_empty():
			_photo_tex.texture = ImageTexture.create_from_image(img)
	var res_str := "%dx%d" % [int(f.get("width", 0)), int(f.get("height", 0))]
	_photo_info_lbl.text = "%d/%d • %s" % [idx + 1, _photo_list_cache.size(), res_str]

# ══════════════════════════════════════════════════════════════════════════════
# REPRODUCTOR DE VIDEO A PANTALLA COMPLETA DE LA TABLETA
# ══════════════════════════════════════════════════════════════════════════════

func _construir_reproductor_overlay(parent: Control) -> void:
	_player_overlay = Panel.new()
	_player_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player_overlay.add_theme_stylebox_override("panel", _st_panel(Color(0.02, 0.025, 0.035, 1.0), 14, C_BORDER, 0))
	_player_overlay.visible = false
	parent.add_child(_player_overlay)

	_player_tex = TextureRect.new()
	_player_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_overlay.add_child(_player_tex)

	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.02; top_bar.anchor_right = 0.98
	top_bar.anchor_top = 0.02; top_bar.anchor_bottom = 0.02
	top_bar.offset_bottom = 60.0
	top_bar.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.78), 12, C_BORDER, 8))
	_player_overlay.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_bar.add_child(top_h)
	_player_info_lbl = Label.new()
	_player_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font: _player_info_lbl.add_theme_font_override("font", _font)
	_player_info_lbl.add_theme_font_size_override("font_size", 18)
	_player_info_lbl.add_theme_color_override("font_color", C_AMBER)
	_player_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_h.add_child(_player_info_lbl)

	var b_close := _crear_boton_compacto("✕", C_CRIMSON, func():
		_player_playing = false
		_player_overlay.visible = false
	, 20, Vector2(54, 46))
	top_h.add_child(b_close)

	var bot_bar := PanelContainer.new()
	bot_bar.anchor_left = 0.04; bot_bar.anchor_right = 0.96
	bot_bar.anchor_top = 1.0; bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -102.0; bot_bar.offset_bottom = -12.0
	bot_bar.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.82), 14, C_BORDER, 8))
	_player_overlay.add_child(bot_bar)

	var bot_v := VBoxContainer.new()
	bot_v.add_theme_constant_override("separation", 6)
	bot_bar.add_child(bot_v)

	_player_slider = HSlider.new()
	_player_slider.min_value = 0
	_player_slider.step = 1
	_player_slider.custom_minimum_size = Vector2(0, 24)
	_player_slider.value_changed.connect(func(val: float):
		if not _player_playing and int(val) < _player_frames.size():
			_player_idx = int(val)
			_mostrar_frame_reproductor(_player_idx)
	)
	bot_v.add_child(_player_slider)

	var ctrl_h := HBoxContainer.new()
	ctrl_h.add_theme_constant_override("separation", 12)
	ctrl_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_v.add_child(ctrl_h)

	_player_play_btn = _crear_boton_compacto("PAUSA", C_AMBER, func():
		_player_playing = not _player_playing
		_player_play_btn.text = "PAUSA" if _player_playing else "PLAY"
	, 17, Vector2(130, 44), ICO_PLAY, 24)
	ctrl_h.add_child(_player_play_btn)

	var b_spd := _crear_boton_compacto("1.0x", C_ELEVATED, Callable(), 17, Vector2(115, 44), ICO_VELOCIDAD, 24)
	b_spd.pressed.connect(func():
		if is_equal_approx(_player_speed, 1.0): _player_speed = 0.5
		elif is_equal_approx(_player_speed, 0.5): _player_speed = 2.0
		else: _player_speed = 1.0
		b_spd.text = "%.1fx" % _player_speed
	)
	ctrl_h.add_child(b_spd)

	var b_dl := _crear_boton_compacto(".AVI", C_GREEN, func(): _descargar_video(_player_video_info), 17, Vector2(120, 44), ICO_DESCARGAR, 24)
	ctrl_h.add_child(b_dl)

func _abrir_reproductor(v: Dictionary) -> void:
	_player_video_info = v
	_player_frames.clear()
	var frames_dir := str(v.get("folder", "")) + "/frames"
	var total := int(v.get("frame_count", 0))
	for i in range(1, total + 50):
		var fp := ProjectSettings.globalize_path(frames_dir + "/f_%05d.jpg" % i)
		if FileAccess.file_exists(fp):
			_player_frames.append(fp)
		elif i > total:
			break
	if _player_frames.is_empty():
		_mostrar_toast("Sin fotogramas")
		return
	_player_idx = 0
	_player_accum = 0.0
	_player_playing = true
	_player_slider.max_value = max(0, _player_frames.size() - 1)
	_player_slider.value = 0
	_player_play_btn.text = "PAUSA"
	_player_info_lbl.text = "%d FPS" % int(v.get("fps", 24))
	_mostrar_frame_reproductor(0)
	_player_overlay.visible = true

func _process(delta: float) -> void:
	if _player_playing and _player_overlay and _player_overlay.visible and not _player_frames.is_empty():
		var fps := maxi(1, int(_player_video_info.get("fps", 24)))
		var step := 1.0 / (float(fps) * _player_speed)
		_player_accum += delta
		if _player_accum >= step:
			_player_accum = fmod(_player_accum, step)
			_player_idx = (_player_idx + 1) % _player_frames.size()
			_player_slider.set_value_no_signal(_player_idx)
			_mostrar_frame_reproductor(_player_idx)

func _mostrar_frame_reproductor(idx: int) -> void:
	if idx < 0 or idx >= _player_frames.size():
		return
	var img := Image.load_from_file(_player_frames[idx])
	if img and not img.is_empty():
		_player_tex.texture = ImageTexture.create_from_image(img)

# ══════════════════════════════════════════════════════════════════════════════
# DESCARGAS Y HELPERS UI
# ══════════════════════════════════════════════════════════════════════════════

func _descargar_video(v: Dictionary) -> void:
	_mostrar_toast("Exportando .AVI...")
	var res := DronGrabadorVideo.exportar_video_avi(v)
	if res.get("ok", false):
		_ultima_carpeta_exportada = str(res.get("dir", ""))
		if _btn_abrir_carpeta: _btn_abrir_carpeta.visible = OS.get_name() in ["Windows", "macOS", "Linux"]
		var destino := " en Galería" if res.get("gallery", false) else (" en Archivos" if OS.get_name() == "iOS" else "")
		_mostrar_toast("Guardado%s (%d KB)" % [destino, int(res.get("size_kb", 0))])
	else:
		_mostrar_toast("Error: " + str(res.get("error", "")))

func _descargar_foto(f: Dictionary) -> void:
	var res := DronGrabadorVideo.exportar_foto_a_dispositivo(f)
	if res.get("ok", false):
		_ultima_carpeta_exportada = str(res.get("dir", ""))
		if _btn_abrir_carpeta: _btn_abrir_carpeta.visible = OS.get_name() in ["Windows", "macOS", "Linux"]
		var destino := " en Galería" if res.get("gallery", false) else (" en Archivos" if OS.get_name() == "iOS" else "")
		_mostrar_toast("Guardado%s (%d KB)" % [destino, int(res.get("size_kb", 0))])
	else:
		_mostrar_toast("Error: " + str(res.get("error", "")))

func _construir_toast(parent: VBoxContainer) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _st_panel(C_ELEVATED, 12, C_AMBER, 10))
	_toast_panel.visible = false
	parent.add_child(_toast_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_toast_panel.add_child(hb)

	_toast_lbl = Label.new()
	_toast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.add_theme_font_size_override("font_size", 17)
	_toast_lbl.add_theme_color_override("font_color", C_TEXT)
	hb.add_child(_toast_lbl)

	_btn_abrir_carpeta = _crear_boton_compacto("CARPETA", C_AMBER, func():
		if not _ultima_carpeta_exportada.is_empty():
			OS.shell_open(_ultima_carpeta_exportada)
	, 16, Vector2(130, 44))
	_btn_abrir_carpeta.visible = false
	hb.add_child(_btn_abrir_carpeta)

func _mostrar_toast(msg: String) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_lbl):
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true

func _st_panel(bg: Color, rad: int, border: Color, pad: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_border_width_all(1)
	st.border_color = border
	st.set_corner_radius_all(rad)
	st.set_content_margin_all(pad)
	return st

func _crear_boton_compacto(texto: String, accent: Color, cb: Callable, f_size: int = 18, min_sz: Vector2 = Vector2(120, 52), icon_path: String = "", icon_w: int = 28) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = min_sz
	if not icon_path.is_empty():
		var tex := load(icon_path) as Texture2D
		if tex:
			b.icon = tex
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", icon_w)
			b.add_theme_constant_override("h_separation", 8)
			b.add_theme_color_override("icon_normal_color", C_TEXT)
			b.add_theme_color_override("icon_hover_color", C_AMBER)
			b.add_theme_color_override("icon_pressed_color", C_AMBER)
	if _font: b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", f_size)
	b.add_theme_color_override("font_color", C_TEXT)
	_aplicar_estilo(b, accent == C_AMBER, accent)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

func _aplicar_estilo(b: Button, activo: bool, custom_accent: Color = C_AMBER) -> void:
	var col := custom_accent if activo else C_ELEVATED
	var st := StyleBoxFlat.new()
	if activo:
		st.bg_color = Color(col.r * 0.36, col.g * 0.36, col.b * 0.36, 0.96)
		st.border_color = col
		st.set_border_width_all(2)
	elif custom_accent == C_CRIMSON or custom_accent == C_GREEN:
		st.bg_color = Color(custom_accent.r * 0.28, custom_accent.g * 0.28, custom_accent.b * 0.28, 0.92)
		st.border_color = custom_accent
		st.set_border_width_all(1)
	else:
		st.bg_color = Color(0.09, 0.10, 0.13, 0.90)
		st.border_color = C_BORDER
		st.set_border_width_all(1)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", st)
	var sth := st.duplicate() as StyleBoxFlat
	sth.bg_color = st.bg_color.lightened(0.14)
	b.add_theme_stylebox_override("hover", sth)
	b.add_theme_stylebox_override("pressed", sth)
