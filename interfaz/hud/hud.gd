extends CanvasLayer

var jugador: Node = null

# Referencia al ciclo dia/noche del mundo (fuente unica de la hora del juego)
var _sol_luna: Node = null
var _buscar_sol_luna_cd: float = 0.0
var _ultimo_minuto: int = -1

@onready var panel_estado: PanelContainer = find_child("PanelEstado", true, false)
@onready var label_hora: Label = find_child("LabelHora", true, false)
@onready var label_fase: Label = find_child("LabelFase", true, false)
@onready var barra_salud: ProgressBar = find_child("BarraSalud", true, false)
@onready var label_salud: Label = find_child("LabelSaludNum", true, false)
@onready var barra_energia: ProgressBar = find_child("BarraEnergia", true, false)
@onready var label_energia: Label = find_child("LabelEnergiaNum", true, false)


func _ready() -> void:
	layer = 80
	_crear_boton_chat_hud()
	await get_tree().process_frame
	_conectar_jugador()


func _crear_boton_chat_hud() -> void:
	var btn := Button.new()
	btn.name = "BtnChatPie"
	btn.text = ""
	btn.tooltip_text = "Chat Global y Privado"
	btn.custom_minimum_size = Vector2(54, 54)
	btn.offset_left = 370.0
	btn.offset_top = 18.0
	btn.offset_right = 424.0
	btn.offset_bottom = 72.0
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.065, 0.078, 0.72)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.34)
	sb.shadow_size = 8
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.14, 0.12, 0.08, 0.90)
	sb_h.border_color = Color(1.0, 0.80, 0.40, 0.95)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_color_override("icon_normal_color", Color(0.88, 0.68, 0.28, 0.95))
	var ms := get_node_or_null("/root/MenuSystem")
	if ms and ms.has_method("crear_icono_chat"):
		btn.icon = ms.crear_icono_chat(28)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 28)
	btn.pressed.connect(func() -> void:
		var m := get_node_or_null("/root/MenuSystem")
		if m and m.has_method("abrir_chat"):
			m.abrir_chat()
	)
	add_child(btn)


func _conectar_jugador() -> void:
	jugador = get_tree().get_first_node_in_group("jugador")


func _process(delta: float) -> void:
	# El reloj se refresca siempre, aunque el panel este oculto al conducir
	_actualizar_reloj(delta)

	if not jugador or not is_instance_valid(jugador):
		_conectar_jugador()

	# Ocultar automaticamente al conducir para dejar despejado el GPS Waze y velocimetro
	if jugador and is_instance_valid(jugador):
		var conduciendo: bool = false
		if "_conduciendo" in jugador:
			conduciendo = jugador._conduciendo
		elif "conduciendo" in jugador:
			conduciendo = jugador.conduciendo

		if conduciendo:
			if visible:
				visible = false
			return
		if not visible:
			visible = true

	# Actualizar Salud y Energia
	if jugador and is_instance_valid(jugador):
		var salud_val: float = float(jugador.get("salud")) if "salud" in jugador else 100.0
		var energia_val: float = float(jugador.get("energia")) if "energia" in jugador else 100.0
		if barra_salud:
			barra_salud.value = salud_val
		if label_salud:
			label_salud.text = str(int(salud_val)) + "%"
		if barra_energia:
			barra_energia.value = energia_val
		if label_energia:
			label_energia.text = str(int(energia_val)) + "%"


# ── Reloj del juego ──────────────────────────────────────────────────────────
func _actualizar_reloj(delta: float) -> void:
	if not label_hora:
		return

	if not is_instance_valid(_sol_luna):
		_sol_luna = null
		_buscar_sol_luna_cd -= delta
		if _buscar_sol_luna_cd > 0.0:
			return
		_buscar_sol_luna_cd = 1.0
		var raiz := get_tree().current_scene
		if raiz:
			_sol_luna = _buscar_controlador_sol_luna(raiz)
		if not _sol_luna:
			return

	var horas: float = 12.0
	if "hora_actual" in _sol_luna:
		horas = float(_sol_luna.hora_actual)

	var total_minutos: int = int(floor(fposmod(horas, 24.0) * 60.0))
	if total_minutos == _ultimo_minuto:
		return
	_ultimo_minuto = total_minutos

	var h: int = int(total_minutos / 60.0)
	var m: int = total_minutos % 60
	label_hora.text = "%02d:%02d" % [h, m]
	if label_fase:
		label_fase.text = _fase_del_dia(horas)


func _buscar_controlador_sol_luna(nodo: Node) -> Node:
	if nodo is ControladorSolLuna:
		return nodo
	for hijo in nodo.get_children():
		var encontrado := _buscar_controlador_sol_luna(hijo)
		if encontrado:
			return encontrado
	return null


func _fase_del_dia(horas: float) -> String:
	var h: float = fposmod(horas, 24.0)
	if h >= 5.0 and h < 7.0:
		return "AMANECER"
	if h >= 7.0 and h < 17.0:
		return "DIA"
	if h >= 17.0 and h < 19.0:
		return "ATARDECER"
	return "NOCHE"
