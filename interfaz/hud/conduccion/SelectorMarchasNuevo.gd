extends Control

# ═══════════════════════════════════════════════════════════════════════
# SelectorMarchasNuevo.gd — Selector de Transmisión Automotriz Sobrio (D / N / R)
# Cero dependencias estáticas de compilación (resolución vía /root/InputVehiculo)
# ═══════════════════════════════════════════════════════════════════════

signal marcha_cambiada(marcha: String)

const MARCHA_REVERSA: int = 1
const MARCHA_NEUTRO: int = 2
const MARCHA_DRIVE: int = 3

var marcha_actual: String = "N"
var _iv_cache: Node = null

@onready var btn_d: Button = get_node_or_null("BtnDelante") as Button
@onready var btn_n: Button = get_node_or_null("BtnNeutro") as Button
@onready var btn_r: Button = get_node_or_null("BtnReversa") as Button

var _style_normal: StyleBoxFlat
var _style_d_activo: StyleBoxFlat
var _style_n_activo: StyleBoxFlat
var _style_r_activo: StyleBoxFlat

func _get_iv() -> Node:
	if is_instance_valid(_iv_cache):
		return _iv_cache
	if is_inside_tree():
		_iv_cache = get_node_or_null("/root/InputVehiculo")
	return _iv_cache

func _ready() -> void:
	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color(0.08, 0.09, 0.11, 0.38)
	_style_normal.border_width_left = 1
	_style_normal.border_width_top = 1
	_style_normal.border_width_right = 1
	_style_normal.border_width_bottom = 1
	_style_normal.border_color = Color(1.0, 1.0, 1.0, 0.10)
	_style_normal.corner_radius_top_left = 14
	_style_normal.corner_radius_top_right = 14
	_style_normal.corner_radius_bottom_left = 14
	_style_normal.corner_radius_bottom_right = 14

	_style_d_activo = _style_normal.duplicate()
	_style_d_activo.bg_color = Color(0.18, 0.15, 0.09, 0.88)
	_style_d_activo.border_width_left = 2
	_style_d_activo.border_width_top = 1
	_style_d_activo.border_width_right = 2
	_style_d_activo.border_width_bottom = 2
	_style_d_activo.border_color = Color(0.88, 0.70, 0.32, 0.94)
	_style_d_activo.corner_radius_top_left = 26
	_style_d_activo.corner_radius_top_right = 14
	_style_d_activo.corner_radius_bottom_left = 26
	_style_d_activo.corner_radius_bottom_right = 14
	_style_d_activo.shadow_color = Color(0.88, 0.68, 0.28, 0.25)
	_style_d_activo.shadow_size = 6

	_style_n_activo = _style_d_activo.duplicate()
	_style_n_activo.bg_color = Color(0.14, 0.17, 0.21, 0.88)
	_style_n_activo.border_color = Color(0.82, 0.86, 0.92, 0.88)
	_style_n_activo.shadow_color = Color(0.0, 0.0, 0.0, 0.30)

	_style_r_activo = _style_d_activo.duplicate()
	_style_r_activo.bg_color = Color(0.24, 0.10, 0.10, 0.90)
	_style_r_activo.border_color = Color(0.84, 0.32, 0.30, 0.94)
	_style_r_activo.shadow_color = Color(0.82, 0.28, 0.26, 0.25)

	if btn_d and not btn_d.pressed.is_connected(_on_marcha_seleccionada):
		btn_d.pressed.connect(_on_marcha_seleccionada.bind("D"))
	if btn_n and not btn_n.pressed.is_connected(_on_marcha_seleccionada):
		btn_n.pressed.connect(_on_marcha_seleccionada.bind("N"))
	if btn_r and not btn_r.pressed.is_connected(_on_marcha_seleccionada):
		btn_r.pressed.connect(_on_marcha_seleccionada.bind("R"))

	_actualizar_visuales()

func _process(_delta: float) -> void:
	var iv = _get_iv()
	if is_instance_valid(iv) and "marcha" in iv and iv.marcha != marcha_actual:
		set_marcha_visual(str(iv.marcha))

func _on_marcha_seleccionada(id: String) -> void:
	marcha_actual = id
	var iv = _get_iv()
	if is_instance_valid(iv):
		match id:
			"D":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", MARCHA_DRIVE)
				if iv.has_method("set_fmano"):
					iv.call("set_fmano", false)
			"N":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", MARCHA_NEUTRO)
			"R":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", MARCHA_REVERSA)
				if iv.has_method("set_fmano"):
					iv.call("set_fmano", false)
	_actualizar_visuales()
	marcha_cambiada.emit(marcha_actual)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(30)

func _aplicar_ancho_boton(btn: Button, activo: bool) -> void:
	if not btn:
		return
	var target_left := -102.0 if activo else -76.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(btn, "offset_left", target_left, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "offset_right", -10.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _actualizar_visuales() -> void:
	if material is ShaderMaterial:
		var target_y := 0.5
		match marcha_actual:
			"D": target_y = 0.0
			"N": target_y = 0.5
			"R": target_y = 1.0
		var mat := material as ShaderMaterial
		var cur_y := float(mat.get_shader_parameter("pos_activo_y"))
		var tw_m := create_tween()
		tw_m.tween_method(func(v: float): mat.set_shader_parameter("pos_activo_y", v), cur_y, target_y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if btn_d:
		var act_d := (marcha_actual == "D")
		var st_d = _style_d_activo if act_d else _style_normal
		btn_d.add_theme_stylebox_override("normal", st_d)
		btn_d.add_theme_stylebox_override("hover", st_d)
		btn_d.add_theme_stylebox_override("pressed", _style_d_activo)
		btn_d.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42, 1.0) if act_d else Color(0.55, 0.58, 0.64, 0.75))
		_aplicar_ancho_boton(btn_d, act_d)
	if btn_n:
		var act_n := (marcha_actual == "N")
		var st_n = _style_n_activo if act_n else _style_normal
		btn_n.add_theme_stylebox_override("normal", st_n)
		btn_n.add_theme_stylebox_override("hover", st_n)
		btn_n.add_theme_stylebox_override("pressed", _style_n_activo)
		btn_n.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 1.0) if act_n else Color(0.55, 0.58, 0.64, 0.75))
		_aplicar_ancho_boton(btn_n, act_n)
	if btn_r:
		var act_r := (marcha_actual == "R")
		var st_r = _style_r_activo if act_r else _style_normal
		btn_r.add_theme_stylebox_override("normal", st_r)
		btn_r.add_theme_stylebox_override("hover", st_r)
		btn_r.add_theme_stylebox_override("pressed", _style_r_activo)
		btn_r.add_theme_color_override("font_color", Color(0.95, 0.45, 0.42, 1.0) if act_r else Color(0.55, 0.58, 0.64, 0.75))
		_aplicar_ancho_boton(btn_r, act_r)

func set_marcha_visual(marcha: String) -> void:
	if marcha in ["R", "N", "D"]:
		marcha_actual = marcha
	else:
		marcha_actual = "N"
	_actualizar_visuales()
