extends CanvasLayer
# FPScontador.gd
# Este script crea y gestiona un contador de FPS premium, compacto y no intrusivo en la esquina inferior izquierda.

# ==========================================
# CONFIGURACIÓN (Variables exportadas)
# ==========================================
@export_group("Apariencia")
@export var font_size: int = 14
@export var font_path: String = "res://recursos/fonts/Moderniz.otf"
@export var shadow_offset: Vector2 = Vector2(1, 1)
@export var shadow_outline_size: int = 1

@export_group("Colores")
@export var color_stable: Color = Color(0.2, 1.0, 0.4)    # Verde para FPS altos (>= 50)
@export var color_warning: Color = Color(1.0, 0.8, 0.2)   # Amarillo para FPS medios (30 - 49)
@export var color_danger: Color = Color(1.0, 0.2, 0.2)    # Rojo para FPS bajos (< 30)

@export_group("Diseño")
@export var margin_left: float = 16.0                      # Separación desde el borde izquierdo
@export var margin_bottom: float = 14.0                    # Separación desde el borde inferior
@export var bottom_offset: float = -14.0                   # Compatibilidad hacia atrás

# ==========================================

var fps_label: Label
var _frame_count: int = 0
var _last_sample_usec: int = 0
var _smoothed_fps: float = 0.0
var _current_fps: int = 0
var _last_color_tier: int = -1

const SAMPLE_INTERVAL_SEC: float = 0.25

func _ready() -> void:
	# Mantener activo incluso cuando el árbol está en pausa
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Ajustar la capa para asegurar que esté por encima de otros elementos de la interfaz
	layer = 128
	_last_sample_usec = Time.get_ticks_usec()
	
	# Crear un contenedor de control a pantalla completa que no intercepte clics ni toques
	var UI_container = Control.new()
	UI_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	UI_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI_container)
	
	# Contenedor de margen anclado a la esquina inferior izquierda
	var margin_container = MarginContainer.new()
	margin_container.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	margin_container.grow_horizontal = Control.GROW_DIRECTION_END
	margin_container.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_container.add_theme_constant_override("margin_left", int(margin_left))
	margin_container.add_theme_constant_override("margin_bottom", int(margin_bottom))
	UI_container.add_child(margin_container)
	
	# Crear un panel de fondo sutil y compacto (Glassmorphic style)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(76, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_container.add_child(panel)
	
	# Estilo del panel pequeño y no intrusivo
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.04, 0.04, 0.06, 0.6) # Fondo negro semi-transparente discreto
	style_box.corner_detail = 6
	style_box.set_corner_radius_all(6)
	style_box.content_margin_left = 7
	style_box.content_margin_right = 7
	style_box.content_margin_top = 2
	style_box.content_margin_bottom = 2
	style_box.shadow_color = Color(0, 0, 0, 0.25)
	style_box.shadow_size = 2
	panel.add_theme_stylebox_override("panel", style_box)
	
	# Crear la etiqueta para mostrar los FPS
	fps_label = Label.new()
	fps_label.text = "FPS: --"
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fps_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Cargar la fuente personalizada si existe
	if ResourceLoader.exists(font_path):
		var custom_font = load(font_path)
		fps_label.add_theme_font_override("font", custom_font)
	else:
		push_warning("No se encontró la fuente en la ruta: " + font_path)
	
	# Aplicar el tamaño compacto de la fuente
	fps_label.add_theme_font_size_override("font_size", font_size)
	
	# Sombra de texto para legibilidad premium
	fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	fps_label.add_theme_constant_override("shadow_offset_x", int(shadow_offset.x))
	fps_label.add_theme_constant_override("shadow_offset_y", int(shadow_offset.y))
	fps_label.add_theme_constant_override("shadow_outline_size", shadow_outline_size)
	
	panel.add_child(fps_label)

func _process(_delta: float) -> void:
	_frame_count += 1
	var now_usec := Time.get_ticks_usec()
	var elapsed_sec := float(now_usec - _last_sample_usec) / 1_000_000.0
	if elapsed_sec < SAMPLE_INTERVAL_SEC:
		return

	var frames := _frame_count
	_frame_count = 0
	_last_sample_usec = now_usec

	# Descartar saltos extremos (ej. al minimizar o pausar la app en el SO)
	if elapsed_sec <= 0.0 or elapsed_sec > 5.0:
		return

	var instant_fps := float(frames) / elapsed_sec
	if _smoothed_fps <= 0.0:
		_smoothed_fps = instant_fps
	else:
		_smoothed_fps = lerpf(_smoothed_fps, instant_fps, 0.4)

	_current_fps = maxi(0, roundi(_smoothed_fps))
	if fps_label:
		fps_label.text = "FPS: %d" % _current_fps
		var tier := 2 if _current_fps >= 50 else (1 if _current_fps >= 30 else 0)
		if tier != _last_color_tier:
			_last_color_tier = tier
			match tier:
				2:
					fps_label.add_theme_color_override("font_color", color_stable)
				1:
					fps_label.add_theme_color_override("font_color", color_warning)
				_:
					fps_label.add_theme_color_override("font_color", color_danger)

func get_fps_actual() -> int:
	return _current_fps
