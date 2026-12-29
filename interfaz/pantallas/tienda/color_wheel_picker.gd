extends Control
class_name ColorWheelPicker

signal color_changed(color: Color)

# ═══════════════════════════════════════════════════════════════════════
# ColorWheelPicker — Selector de color personalizado y ultra-responsivo
# - Renderizado matemático por Shader (sin texturas externas).
# - Cursor interactivo que se expande al tocar.
# - Burbuja flotante de vista previa que sigue el dedo.
# ═══════════════════════════════════════════════════════════════════════

@onready var cursor_dot: Panel = $CursorDot
@onready var bubble_preview: Panel = $BubblePreview

var is_touching: bool = false
var current_hue: float = 0.0
var current_saturation: float = 0.0
var current_value: float = 1.0 # Brillo (0.0 = Negro puro, 1.0 = Máximo brillo)
var _barra_valor: Control = null

func _ready() -> void:
	if bubble_preview:
		bubble_preview.visible = false
	
	# Colocar cursor en el centro al inicio
	if cursor_dot:
		cursor_dot.position = (size / 2.0) - (cursor_dot.size / 2.0)
		cursor_dot.pivot_offset = cursor_dot.size / 2.0

	call_deferred("_crear_barra_negro_y_brillo")


func _crear_barra_negro_y_brillo() -> void:
	if is_instance_valid(_barra_valor):
		return
	var barra := _BarraValorTactil.new()
	barra.name = "BarraEscalaValor"
	barra.picker_ref = self
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.custom_minimum_size = Vector2(0, 38)
	_barra_valor = barra

	var padre := get_parent()
	if padre is VBoxContainer:
		padre.add_child(barra)
		padre.move_child(barra, get_index() + 1)
	else:
		barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		barra.offset_top = 14
		barra.offset_bottom = 52
		add_child(barra)
	barra.actualizar_visual()


class _BarraValorTactil extends Control:
	var picker_ref: ColorWheelPicker = null
	var _arrastrando: bool = false
	var _burbuja: Panel = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		# Burbuja flotante de vista previa (mismo estilo que la rueda)
		_burbuja = Panel.new()
		_burbuja.name = "BurbujaValor"
		_burbuja.size = Vector2(54, 54)
		_burbuja.visible = false
		_burbuja.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_burbuja.z_index = 20
		var sb_b := StyleBoxFlat.new()
		sb_b.bg_color = Color.WHITE
		for side in ["left", "top", "right", "bottom"]:
			sb_b.set("border_width_" + side, 2)
		sb_b.border_color = Color(0.88, 0.90, 0.94, 0.90)
		sb_b.set_corner_radius_all(27)
		sb_b.shadow_color = Color(0, 0, 0, 0.55)
		sb_b.shadow_size = 6
		_burbuja.add_theme_stylebox_override("panel", sb_b)
		add_child(_burbuja)

	func actualizar_visual() -> void:
		queue_redraw()
		if is_instance_valid(_burbuja) and picker_ref:
			var sb := _burbuja.get_theme_stylebox("panel") as StyleBoxFlat
			if sb:
				sb.bg_color = picker_ref.get_selected_color()

	func _gui_input(event: InputEvent) -> void:
		var is_click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
		var is_touch: bool = event is InputEventScreenTouch
		var is_drag: bool = event is InputEventMouseMotion or event is InputEventScreenDrag
		if is_click or is_touch:
			accept_event()
			if event.pressed:
				_arrastrando = true
				if is_instance_valid(_burbuja):
					_burbuja.visible = true
				_procesar_x(event.position.x)
			else:
				_arrastrando = false
				if is_instance_valid(_burbuja):
					_burbuja.visible = false
				if picker_ref:
					picker_ref.emit_signal("color_changed", picker_ref.get_selected_color())
		elif is_drag and _arrastrando:
			accept_event()
			_procesar_x(event.position.x)

	func _procesar_x(x_local: float) -> void:
		if picker_ref == null or size.x <= 1.0:
			return
		var pad := 14.0
		var ancho_util := maxf(size.x - pad * 2.0, 1.0)
		var v := clampf((x_local - pad) / ancho_util, 0.0, 1.0)
		picker_ref.current_value = v
		if is_instance_valid(_burbuja):
			var hx := clampf(x_local, pad, size.x - pad)
			_burbuja.position = Vector2(hx - _burbuja.size.x * 0.5, -_burbuja.size.y - 12.0)
		actualizar_visual()
		picker_ref.emit_signal("color_changed", picker_ref.get_selected_color())

	func _draw() -> void:
		if size.x <= 2.0 or size.y <= 2.0:
			return
		var pad := 14.0
		var bar_h := 20.0
		var bar_y := (size.y - bar_h) * 0.5
		var bar_w := maxf(size.x - pad * 2.0, 1.0)

		var col_max := Color.WHITE
		var v_act := 1.0
		if picker_ref:
			col_max = Color.from_hsv(picker_ref.current_hue, picker_ref.current_saturation, 1.0)
			v_act = clampf(picker_ref.current_value, 0.0, 1.0)

		# Fondo borde metálico fino Automotive Glassmorphism
		var rect_outer := Rect2(pad - 1.5, bar_y - 1.5, bar_w + 3.0, bar_h + 3.0)
		draw_rect(rect_outer, Color(0.78, 0.81, 0.85, 0.32), false, 1.5)

		# Gradiente continuo y suave sin bandas (1 sola llamada GPU): Negro puro (#000000) -> Tono completo actual
		var pts := PackedVector2Array([
			Vector2(pad, bar_y),
			Vector2(pad + bar_w, bar_y),
			Vector2(pad + bar_w, bar_y + bar_h),
			Vector2(pad, bar_y + bar_h),
		])
		var cols := PackedColorArray([
			Color.BLACK,
			col_max,
			col_max,
			Color.BLACK,
		])
		draw_polygon(pts, cols)

		# Indicador táctil circular sobre la barra
		var hx := pad + v_act * bar_w
		var hy := size.y * 0.5
		var col_sel := Color.BLACK.lerp(col_max, v_act)
		draw_circle(Vector2(hx, hy), 13.0, Color(0.0, 0.0, 0.0, 0.55))
		draw_circle(Vector2(hx, hy), 11.5, col_sel)
		draw_arc(Vector2(hx, hy), 11.5, 0.0, TAU, 24, Color(0.95, 0.96, 0.98, 0.95), 2.2, true)

func _gui_input(event: InputEvent) -> void:
	var is_click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var is_touch = event is InputEventScreenTouch
	var is_drag = event is InputEventMouseMotion or event is InputEventScreenDrag

	if is_click or is_touch:
		accept_event()
		var pressed = event.pressed if (is_click or is_touch) else false
		if pressed:
			is_touching = true
			_expand_cursor(true)
			if bubble_preview:
				bubble_preview.visible = true
			_procesar_toque(event.position)
		else:
			is_touching = false
			_expand_cursor(false)
			if bubble_preview:
				bubble_preview.visible = false
			# Emitir color final al soltar
			emit_signal("color_changed", get_selected_color())
			
	elif is_drag and is_touching:
		accept_event()
		_procesar_toque(event.position)

func _procesar_toque(pos: Vector2) -> void:
	var center = size / 2.0
	var offset = pos - center
	var max_radius = size.x / 2.0
	
	# Calcular ángulo y distancia
	var dist = offset.length()
	var angle = atan2(offset.y, offset.x)
	if angle < 0:
		angle += TAU
		
	# Clampar distancia al radio del círculo
	if dist > max_radius:
		dist = max_radius
		
	# Actualizar valores HSV (respetar brillo elegido; solo subir si estaba en negro absoluto)
	current_hue = angle / TAU
	current_saturation = dist / max_radius
	if current_value <= 0.02:
		current_value = 1.0
	if is_instance_valid(_barra_valor) and _barra_valor.has_method("actualizar_visual"):
		_barra_valor.call("actualizar_visual")
	
	# Actualizar posición del cursor
	var cursor_pos = center + Vector2(cos(angle), sin(angle)) * dist
	if cursor_dot:
		cursor_dot.position = cursor_pos - (cursor_dot.size / 2.0)
		
	# Actualizar burbuja flotante
	if bubble_preview:
		# Posicionar burbuja arriba del dedo
		bubble_preview.position = pos - Vector2(bubble_preview.size.x / 2.0, bubble_preview.size.y + 35)
		
		# Cambiar color de la burbuja en tiempo real
		var col = get_selected_color()
		var sb = bubble_preview.get_theme_stylebox("panel")
		if sb:
			var nuevo_sb = sb.duplicate() as StyleBoxFlat
			nuevo_sb.bg_color = col
			bubble_preview.add_theme_stylebox_override("panel", nuevo_sb)
			
	# Emitir cambio de color en tiempo real
	emit_signal("color_changed", get_selected_color())

func _expand_cursor(expand: bool) -> void:
	if not cursor_dot:
		return
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	var target_scale = Vector2(1.8, 1.8) if expand else Vector2(1.0, 1.0)
	tween.tween_property(cursor_dot, "scale", target_scale, 0.15)

func set_color_hsv(h: float, s: float, v: float) -> void:
	current_hue = h
	current_saturation = s
	current_value = v
	if is_instance_valid(_barra_valor) and _barra_valor.has_method("actualizar_visual"):
		_barra_valor.call("actualizar_visual")
	
	# Actualizar posición física del cursor según HSV
	var center = size / 2.0
	var max_radius = size.x / 2.0
	var angle = h * TAU
	var dist = s * max_radius
	var cursor_pos = center + Vector2(cos(angle), sin(angle)) * dist
	
	if cursor_dot:
		cursor_dot.position = cursor_pos - (cursor_dot.size / 2.0)

func get_selected_color() -> Color:
	return Color.from_hsv(current_hue, current_saturation, current_value)
