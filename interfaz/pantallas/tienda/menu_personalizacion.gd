extends Control
class_name MenuPersonalizacion

# ═══════════════════════════════════════════════════════════════════════
# MenuPersonalizacion — Controla la UI de la personalización avanzada
# ═══════════════════════════════════════════════════════════════════════

var taller_ref: Node = null
var customizer_ref: CustomizerComponent = null

@onready var tab_container: TabContainer = $PanelFondo/TabContainer

# Vista previa y Color Picker personalizado
@onready var color_preview: ColorRect = $PanelFondo/TabContainer/Pintura/VBoxPintura/ColorPreview
@onready var color_picker: ColorWheelPicker = $PanelFondo/TabContainer/Pintura/VBoxPintura/ColorPicker

# Botón y panel para colapsar la configuración de material
@onready var btn_configurar: Button = $PanelFondo/TabContainer/Pintura/VBoxPintura/BtnConfigurar
@onready var card_sliders: PanelContainer = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders

# Deslizadores de Material Principal
@onready var slider_metallic: HSlider = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/SliderMetallic
@onready var slider_roughness: HSlider = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/SliderRoughness
@onready var slider_specular: HSlider = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/SliderSpecular

@onready var lbl_metallic: Label = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/LabelMetallic
@onready var lbl_roughness: Label = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/LabelRoughness
@onready var lbl_specular: Label = $PanelFondo/TabContainer/Pintura/VBoxPintura/CardSliders/VBoxSliders/LabelSpecular

# Botones de las pestañas personalizadas
@onready var btn_tab_pintura: Button = $PanelFondo/CustomTabBar/BtnTabPintura
@onready var btn_tab_skins: Button = $PanelFondo/CustomTabBar/BtnTabSkins
@onready var btn_tab_rines: Button = $PanelFondo/CustomTabBar/BtnTabRines

# Nuevos botones creados dinámicamente
var btn_tab_accesorios: Button
var btn_tab_placas: Button

@onready var container_skins: GridContainer = $PanelFondo/TabContainer/Skins/GridSkins
@onready var container_rines: GridContainer = $PanelFondo/TabContainer/Rines/GridRines

@onready var btn_guardar: Button = $PanelFondo/HBoxContainer/BtnGuardar
@onready var btn_cancelar: Button = $PanelFondo/HBoxContainer/BtnCancelar

# Nuevos ScrollContainers creados dinámicamente
var scroll_accesorios: ScrollContainer
var scroll_placas: ScrollContainer

# Nuevos controles para la personalización basada en objetos
var scroll_objetos: VBoxContainer = null
var vbox_objetos: VBoxContainer = null
var btn_volver_objetos: Button = null
var mesh_seleccionado_actual: MeshInstance3D = null
var materiales_mesh_seleccionado: Array = []
var index_material_seleccionado: int = -1
var container_materiales_objeto: VBoxContainer = null

# Nuevos sliders de control manual de cámara
var slider_cam_zoom: HSlider = null
var slider_cam_rot: HSlider = null
var slider_cam_alt: HSlider = null
var is_dragging_cam_slider: bool = false

# Nuevos controles para el menú de categorías principal
var container_menu_categorias: VBoxContainer = null
var _destino_color_picker: String = "carroceria" # "carroceria" | "rines" | "caucho_llanta" | "texto_llanta"
var _bar_destino_color: HBoxContainer = null
var _lbl_destino_color: Label = null
var _panel_texto_llanta: PanelContainer = null
var btn_volver_menu_principal: Button = null

# Pintura selector de canales
var btn_canal_primario: Button
var btn_canal_secundario: Button
var canal_pintura_secundario: bool = false

# Controles de Accesorios (Vidrios / Neón)
var glass_opacity_slider: HSlider
var neon_toggle_btn: Button
var neon_intensity_slider: HSlider
var selected_glass_color: Color = Color.BLACK
var selected_neon_color: Color = Color.BLUE

# Controles de Rines
var r_metallic_slider: HSlider
var r_roughness_slider: HSlider
var _lbl_rim_metallic: Label
var _lbl_rim_roughness: Label
var _slider_rim_offset: HSlider
var _slider_rim_camber: HSlider
var _lbl_rim_offset: Label
var _lbl_rim_camber: Label
var _rines_model_btns: Dictionary = {}
var _rines_color_btns: Array = []
var _rines_finish_btns: Array = []

# Controles de Placas
var plate_text_input: LineEdit
var plate_city_input: LineEdit
var plate_type_btn: Button

# Presets de skins (Vinilos)
const SKINS_PRESET := [
	{"nombre": "Original", "path": ""},
	{"nombre": "Colombia Tricolor", "path": "res://recursos/texturas/skins/colombia_skin.png"},
	{"nombre": "Líneas Deportivas", "path": "res://recursos/texturas/skins/lineas_skin.png"}
]

# Presets de rines
const RINES_PRESET := ["original", "colombiano_cromado", "deportivo_aluminio"]

# Guardar estado original para cancelar
var color_original: Color
var color_seleccionado: Color = Color.WHITE

var color_sec_original: Color
var metallic_sec_original: float
var roughness_sec_original: float
var specular_sec_original: float

var glass_color_original: Color
var glass_opacity_original: float

var rims_color_original: Color
var rims_metallic_original: float
var rims_roughness_original: float
var rines_original: String

var neon_enabled_original: bool
var neon_color_original: Color
var neon_intensity_original: float

var plate_text_original: String
var plate_city_original: String
var plate_is_public_original: bool

var skin_original: String
var metallic_original: float
var roughness_original: float
var specular_original: float
var bomper_original: String = "original"
var bomper_trasero_original: String = "original"
var exosto_original: String = "original"
var parrilla_original: String = "original"
var tanque_original: String = "original"
var escalera_original: String = "original"
var filtro_aire_original: String = "original"

# Sistema Universal de Puntos 3D, Enfoque y Selector por Pieza (en panel derecho)
var _hotspots_3d: Array = []
var _hotspot_tex: ImageTexture = null
var _panel_selector_pieza: PanelContainer = null
var _lbl_titulo_selector_pieza: Label = null
var _grid_numeros_pieza: GridContainer = null
var _btn_color_pieza: Button = null
var _editando_pieza_universal: bool = false
var _en_modo_interior: bool = false
var _btn_volver_interior: Button = null
var _pieza_titulo_actual: String = ""
var _pieza_opciones_actual: Array = []
var _pieza_id_seleccionado: String = ""
var _pieza_aplicar_cb: Callable = Callable()
var _pieza_resolver_mesh_cb: Callable = Callable()
var btn_cromado: Button = null

# Estilos de pestañas
var style_active: StyleBoxFlat
var style_inactive: StyleBoxFlat = StyleBoxFlat.new()

var _grabber_textura: ImageTexture = null
var _snapshot_original: Dictionary = {}


func _ready() -> void:
	# Permitir que los clics en zonas vacías pasen a la zona de cámara orbital (hermana detrás en CanvasLayer)
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Crear textura de grabber circular premium
	_grabber_textura = _crear_textura_grabber(18, Color(0.12, 0.12, 0.16), Color(0.95, 0.8, 0.0))

	# Ajustar tamaños de letras de elementos nativos en la escena .tscn para que sean legibles
	# Glassmorphism para el panel de fondo principal (Automotive Cockpit)
	var main_panel = get_node_or_null("PanelFondo")
	if main_panel:
		var sb_main = StyleBoxFlat.new()
		sb_main.bg_color = Color(0.06, 0.07, 0.08, 0.92)
		for side in ["left", "top", "right", "bottom"]:
			sb_main.set("border_width_" + side, 1)
		sb_main.border_color = Color(0.78, 0.81, 0.85, 0.22)
		for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb_main.set("corner_radius_" + corner, 16)
		sb_main.shadow_color = Color(0, 0, 0, 0.55)
		sb_main.shadow_size = 20
		main_panel.add_theme_stylebox_override("panel", sb_main)

	# Ajustar tamaños de letras y sombreado premium del título
	if has_node("PanelFondo/Titulo"):
		var title = $PanelFondo/Titulo
		title.add_theme_font_size_override("font_size", 40)
		title.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		title.add_theme_constant_override("shadow_offset_x", 2)
		title.add_theme_constant_override("shadow_offset_y", 2)
	
	if lbl_metallic:
		lbl_metallic.add_theme_font_size_override("font_size", 22)
	if lbl_roughness:
		lbl_roughness.add_theme_font_size_override("font_size", 22)
	if lbl_specular:
		lbl_specular.add_theme_font_size_override("font_size", 22)
		
	if btn_configurar:
		btn_configurar.add_theme_font_size_override("font_size", 22)

	if btn_guardar:
		btn_guardar.pressed.connect(_on_guardar_pressed)
		btn_guardar.add_theme_font_size_override("font_size", 28)
		
		var sb_g = StyleBoxFlat.new()
		sb_g.bg_color = Color(0.88, 0.68, 0.28, 0.92)
		for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb_g.set("corner_radius_" + side, 12)
		sb_g.shadow_color = Color(0.88, 0.68, 0.28, 0.25)
		sb_g.shadow_size = 6
		
		var sb_g_h = sb_g.duplicate() as StyleBoxFlat
		sb_g_h.bg_color = Color(0.95, 0.76, 0.35, 1.0)
		sb_g_h.shadow_size = 10
		
		btn_guardar.add_theme_stylebox_override("normal", sb_g)
		btn_guardar.add_theme_stylebox_override("hover", sb_g_h)
		btn_guardar.add_theme_stylebox_override("pressed", sb_g)
		
	if btn_cancelar:
		btn_cancelar.pressed.connect(_on_cancelar_pressed)
		btn_cancelar.add_theme_font_size_override("font_size", 28)
		
		var sb_c = StyleBoxFlat.new()
		sb_c.bg_color = Color(0.08, 0.09, 0.11, 0.82)
		for side in ["left", "top", "right", "bottom"]:
			sb_c.set("border_width_" + side, 1)
		sb_c.border_color = Color(0.78, 0.28, 0.26, 0.95)
		for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb_c.set("corner_radius_" + side, 12)
			
		var sb_c_h = sb_c.duplicate() as StyleBoxFlat
		sb_c_h.bg_color = Color(0.18, 0.12, 0.15, 0.9)
		sb_c_h.border_color = Color(1.0, 0.3, 0.3, 1.0)
		
		btn_cancelar.add_theme_stylebox_override("normal", sb_c)
		btn_cancelar.add_theme_stylebox_override("hover", sb_c_h)
		
	if btn_tab_pintura:
		style_active = StyleBoxFlat.new()
		style_active.bg_color = Color(0.95, 0.8, 0.0, 0.12)
		style_active.border_width_bottom = 4
		style_active.border_color = Color(0.95, 0.8, 0.0, 1.0)
		for corner in ["top_left", "top_right"]:
			style_active.set("corner_radius_" + corner, 10)
		btn_tab_pintura.pressed.connect(func(): _cambiar_tab(0))
	if btn_tab_skins:
		btn_tab_skins.pressed.connect(func(): _cambiar_tab(1))
	if btn_tab_rines:
		btn_tab_rines.pressed.connect(func(): _cambiar_tab(2))
		
	if btn_configurar:
		btn_configurar.pressed.connect(_on_configurar_pressed)
		
	style_inactive.bg_color = Color(0, 0, 0, 0)
	style_inactive.border_width_bottom = 0
	call_deferred("_estilizar_todos_scrollbars")


func _estilizar_todos_scrollbars() -> void:
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.05, 0.06, 0.08, 0.78)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.16)
	sb_track.set_border_width_all(1)
	sb_track.set_corner_radius_all(12)
	sb_track.content_margin_left = 10
	sb_track.content_margin_right = 10

	var sb_grabber := StyleBoxFlat.new()
	sb_grabber.bg_color = Color(0.78, 0.81, 0.85, 0.36)
	sb_grabber.border_color = Color(0.78, 0.81, 0.85, 0.45)
	sb_grabber.set_border_width_all(1)
	sb_grabber.set_corner_radius_all(12)

	var sb_grabber_active := StyleBoxFlat.new()
	sb_grabber_active.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_grabber_active.border_color = Color(1.0, 0.86, 0.45, 0.95)
	sb_grabber_active.set_border_width_all(1)
	sb_grabber_active.set_corner_radius_all(12)

	for sc in find_children("*", "ScrollContainer", true, false):
		var scroll := sc as ScrollContainer
		if not scroll:
			continue
		scroll.follow_focus = true
		scroll.scroll_deadzone = 10
		var vbar := scroll.get_v_scroll_bar()
		if vbar:
			vbar.custom_minimum_size = Vector2(24, 0)
			vbar.add_theme_stylebox_override("scroll", sb_track)
			vbar.add_theme_stylebox_override("grabber", sb_grabber)
			vbar.add_theme_stylebox_override("grabber_highlight", sb_grabber_active)
			vbar.add_theme_stylebox_override("grabber_pressed", sb_grabber_active)

func configurar_taller(taller: Node, customizer: CustomizerComponent) -> void:
	taller_ref = taller
	customizer_ref = customizer
	call_deferred("_estilizar_todos_scrollbars")
	if customizer and customizer.has_method("crear_snapshot"):
		_snapshot_original = customizer.crear_snapshot()
	
	# Respaldar originales para restaurar en caso de Cancelar
	color_original = customizer.color_actual
	color_seleccionado = customizer.color_actual
	metallic_original = customizer.metallic_actual
	roughness_original = customizer.roughness_actual
	specular_original = customizer.specular_actual
	skin_original = customizer.skin_actual_path
	
	color_sec_original = customizer.color_sec_actual
	metallic_sec_original = customizer.metallic_sec_actual
	roughness_sec_original = customizer.roughness_sec_actual
	specular_sec_original = customizer.specular_sec_actual
	
	glass_color_original = customizer.glass_color_actual
	glass_opacity_original = customizer.glass_opacity_actual
	
	rims_color_original = customizer.rims_color_actual
	rims_metallic_original = customizer.rims_metallic_actual
	rims_roughness_original = customizer.rims_roughness_actual
	rines_original = customizer.modelo_rines
	
	neon_enabled_original = customizer.neon_enabled_actual
	neon_color_original = customizer.neon_color_actual
	neon_intensity_original = customizer.neon_intensity_actual
	
	plate_text_original = customizer.plate_text_actual
	plate_city_original = customizer.plate_city_actual
	plate_is_public_original = customizer.plate_is_public_actual
	
	# Configurar Color Picker personalizado
	if color_picker:
		color_picker.set_color_hsv(color_original.h, color_original.s, color_original.v)
		if not color_picker.color_changed.is_connected(_on_color_changed):
			color_picker.color_changed.connect(_on_color_changed)
	
	if slider_metallic:
		slider_metallic.value = customizer.metallic_actual
		if not slider_metallic.value_changed.is_connected(_on_material_changed):
			slider_metallic.value_changed.connect(_on_material_changed)
		_estilizar_slider(slider_metallic, _grabber_textura)
	if slider_roughness:
		slider_roughness.value = customizer.roughness_actual
		if not slider_roughness.value_changed.is_connected(_on_material_changed):
			slider_roughness.value_changed.connect(_on_material_changed)
		_estilizar_slider(slider_roughness, _grabber_textura)
	if slider_specular:
		slider_specular.value = customizer.specular_actual
		if not slider_specular.value_changed.is_connected(_on_material_changed):
			slider_specular.value_changed.connect(_on_material_changed)
		_estilizar_slider(slider_specular, _grabber_textura)

		
	# Construir e inicializar todos los componentes extendidos dinámicamente
	_crear_pestanas_nuevas()
	_inicializar_nueva_ui_objetos()
	_generar_opciones()
	_update_labels()
	
	# Cargar los valores iniciales del customizer en los controles de la UI
	_cargar_valores_iniciales_en_ui()
	
	# Inicializar menú principal de categorías
	_inicializar_menu_categorias()
	_inicializar_hotspot_bomper()

	# Conectar señal de selección de malla para actualizar la UI
	if customizer_ref and customizer_ref.has_signal("mesh_selected"):
		var cb := Callable(self, "_on_mesh_selected")
		if not customizer_ref.is_connected("mesh_selected", cb):
			customizer_ref.connect("mesh_selected", cb)

func _crear_pestanas_nuevas() -> void:
	if not tab_container:
		return

	if is_instance_valid(btn_tab_accesorios):
		if is_instance_valid(scroll_accesorios):
			for c in scroll_accesorios.get_children():
				c.queue_free()
			_construir_ui_accesorios()
		if is_instance_valid(scroll_placas):
			for c in scroll_placas.get_children():
				c.queue_free()
			_construir_ui_placas()
		return
		
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font = load(font_path) if ResourceLoader.exists(font_path) else null
	
	# Redimensionar botones de pestañas existentes para móviles
	var tab_buttons = [btn_tab_pintura, btn_tab_skins, btn_tab_rines]
	for btn in tab_buttons:
		if btn:
			btn.custom_minimum_size = Vector2(165, 55)
			btn.add_theme_font_size_override("font_size", 20)
			
	# Agregar botón pestaña: Accesorios / Detalles
	btn_tab_accesorios = Button.new()
	btn_tab_accesorios.name = "BtnTabAccesorios"
	btn_tab_accesorios.text = "DETALLES"
	btn_tab_accesorios.focus_mode = Control.FOCUS_NONE
	btn_tab_accesorios.custom_minimum_size = Vector2(165, 55)
	if font: btn_tab_accesorios.add_theme_font_override("font", font)
	btn_tab_accesorios.add_theme_font_size_override("font_size", 20)
	$PanelFondo/CustomTabBar.add_child(btn_tab_accesorios)
	btn_tab_accesorios.pressed.connect(func(): _cambiar_tab(3))
	
	# Agregar botón pestaña: Placas
	btn_tab_placas = Button.new()
	btn_tab_placas.name = "BtnTabPlacas"
	btn_tab_placas.text = "PLACAS"
	btn_tab_placas.focus_mode = Control.FOCUS_NONE
	btn_tab_placas.custom_minimum_size = Vector2(165, 55)
	if font: btn_tab_placas.add_theme_font_override("font", font)
	btn_tab_placas.add_theme_font_size_override("font_size", 20)
	$PanelFondo/CustomTabBar.add_child(btn_tab_placas)
	btn_tab_placas.pressed.connect(func(): _cambiar_tab(4))
	
	# Crear contenedor pestaña 3 (Accesorios)
	scroll_accesorios = ScrollContainer.new()
	scroll_accesorios.name = "Accesorios"
	tab_container.add_child(scroll_accesorios)
	_construir_ui_accesorios()
	
	# Crear contenedor pestaña 4 (Placas)
	scroll_placas = ScrollContainer.new()
	scroll_placas.name = "Placas"
	tab_container.add_child(scroll_placas)
	_construir_ui_placas()

var slot_color_seleccionado: int = 0
var container_subcanales: HFlowContainer = null
var _grupos_pintura_actual: Array = []
var _grupo_pintura_seleccionado: int = 0
var container_canales: HFlowContainer = null
var _grid_partes_pintura: GridContainer = null
var _barra_editor_pintura: HBoxContainer = null
var _lbl_parte_actual: Label = null
var _en_editor_pintura: bool = false

func _crear_selector_canales_pintura() -> void:
	var vbox_pintura = $PanelFondo/TabContainer/Pintura/VBoxPintura
	container_canales = HFlowContainer.new()
	container_canales.name = "CanalPinturaHBox"
	container_canales.visible = false
	vbox_pintura.add_child(container_canales)

func _refrescar_canales_color_dinamicos() -> void:
	pass

func _seleccionar_slot_color(index: int) -> void:
	slot_color_seleccionado = index
	if not customizer_ref or index >= customizer_ref.materiales_detectados.size():
		return
		
	var sb_active = StyleBoxFlat.new()
	sb_active.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_active.set_corner_radius_all(8)
		
	var sb_inactive = StyleBoxFlat.new()
	sb_inactive.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	sb_inactive.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb_inactive.set_border_width_all(1)
	sb_inactive.set_corner_radius_all(8)
		
	if container_subcanales and _grupo_pintura_seleccionado < _grupos_pintura_actual.size():
		var slots: Array = _grupos_pintura_actual[_grupo_pintura_seleccionado].get("slots", [])
		for i in range(mini(container_subcanales.get_child_count(), slots.size())):
			var btn = container_subcanales.get_child(i) as Button
			if not btn: continue
			if int(slots[i]) == index:
				btn.add_theme_stylebox_override("normal", sb_active)
				btn.add_theme_stylebox_override("hover", sb_active)
				btn.add_theme_color_override("font_color", Color(0.05, 0.06, 0.08))
			else:
				btn.add_theme_stylebox_override("normal", sb_inactive)
				btn.add_theme_stylebox_override("hover", sb_inactive)
				btn.add_theme_color_override("font_color", Color(0.85, 0.87, 0.90))
			
	var mat = customizer_ref.materiales_detectados[index]
	var col = Color.WHITE
	var met = 0.0
	var rough = 0.5
	var spec = 0.5
	
	if customizer_ref and customizer_ref.has_method("_leer_color_material"):
		var info: Dictionary = customizer_ref._leer_color_material(mat)
		if not info.is_empty():
			col = info["color"]
			met = info["metallic"]
			rough = info["roughness"]
			spec = info["specular"]
	elif mat is StandardMaterial3D:
		col = mat.albedo_color
		met = mat.metallic
		rough = mat.roughness
		spec = mat.metallic_specular
	elif mat is ShaderMaterial:
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color"]:
			var c = mat.get_shader_parameter(param)
			if c != null:
				col = c
				break
		var m = mat.get_shader_parameter("metallic")
		if m != null: met = m
		var r = mat.get_shader_parameter("roughness")
		if r != null: rough = r
		
	color_seleccionado = col
	if color_picker:
		color_picker.set_color_hsv(col.h, col.s, col.v)
	if slider_metallic: slider_metallic.value = met
	if slider_roughness: slider_roughness.value = rough
	if slider_specular: slider_specular.value = spec
	
	_update_labels()

func _crear_tarjeta_seccion(titulo: String, parent_node: Node) -> VBoxContainer:
	var card = PanelContainer.new()
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.09, 0.09, 0.13, 0.9)
	card_style.border_width_left = 3
	card_style.border_width_top = 3
	card_style.border_width_right = 3
	card_style.border_width_bottom = 3
	card_style.border_color = Color(0.18, 0.18, 0.24, 0.8)
	for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		card_style.set("corner_radius_" + corner, 16)
	card_style.content_margin_left = 20
	card_style.content_margin_right = 20
	card_style.content_margin_top = 20
	card_style.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", card_style)
	parent_node.add_child(card)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	card.add_child(vbox)
	
	var lbl = Label.new()
	lbl.text = titulo.to_upper()
	var font_path := "res://recursos/fonts/Moderniz.otf"
	if ResourceLoader.exists(font_path):
		lbl.add_theme_font_override("font", load(font_path))
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.8, 0.0))
	vbox.add_child(lbl)
	
	return vbox

func _construir_ui_accesorios() -> void:
	var container = VBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_theme_constant_override("separation", 25)
	scroll_accesorios.add_child(container)
	
	# --- TARJETA DE VIDRIOS / POLARIZADO ---
	var tint_vbox = _crear_tarjeta_seccion("Polarizado de Vidrios", container)
	
	var colors_label = Label.new()
	colors_label.text = "Color del Polarizado:"
	colors_label.add_theme_font_size_override("font_size", 16)
	tint_vbox.add_child(colors_label)
	
	var colors_hbox = HBoxContainer.new()
	colors_hbox.add_theme_constant_override("h_separation", 10)
	tint_vbox.add_child(colors_hbox)
	
	var glass_presets = [
		{"name": "Negro", "color": Color.BLACK},
		{"name": "Azul", "color": Color(0.0, 0.2, 0.6)},
		{"name": "Verde", "color": Color(0.0, 0.4, 0.1)},
		{"name": "Plata", "color": Color(0.85, 0.85, 0.9)},
		{"name": "Bronce", "color": Color(0.6, 0.4, 0.25)}
	]
	
	for preset in glass_presets:
		var btn = Button.new()
		btn.text = preset["name"]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(110, 50)
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(func():
			selected_glass_color = preset["color"]
			_aplicar_vidrios_ui()
		)
		colors_hbox.add_child(btn)
		
	var op_label = Label.new()
	op_label.text = "Opacidad (Polarizado):"
	op_label.add_theme_font_size_override("font_size", 22)
	tint_vbox.add_child(op_label)
	
	glass_opacity_slider = HSlider.new()
	glass_opacity_slider.min_value = 0.0
	glass_opacity_slider.max_value = 0.95
	glass_opacity_slider.step = 0.05
	glass_opacity_slider.value = 0.0
	glass_opacity_slider.focus_mode = Control.FOCUS_NONE
	glass_opacity_slider.value_changed.connect(func(v): _aplicar_vidrios_ui())
	_estilizar_slider(glass_opacity_slider, _grabber_textura)
	tint_vbox.add_child(glass_opacity_slider)

	
	# --- TARJETA DE NEÓN UNDERGLOW ---
	var neon_vbox = _crear_tarjeta_seccion("Neon Bajo el Chasis", container)
	
	neon_toggle_btn = Button.new()
	neon_toggle_btn.text = "NEON: APAGADO"
	neon_toggle_btn.focus_mode = Control.FOCUS_NONE
	neon_toggle_btn.custom_minimum_size = Vector2(280, 55)
	neon_toggle_btn.add_theme_font_size_override("font_size", 22)
	neon_toggle_btn.pressed.connect(func():
		_toggle_neon_ui()
	)
	neon_vbox.add_child(neon_toggle_btn)
	
	var neon_colors_label = Label.new()
	neon_colors_label.text = "Color de Luz Neon:"
	neon_colors_label.add_theme_font_size_override("font_size", 22)
	neon_vbox.add_child(neon_colors_label)

	
	var neon_colors_hbox = HBoxContainer.new()
	neon_colors_hbox.add_theme_constant_override("h_separation", 10)
	neon_vbox.add_child(neon_colors_hbox)
	
	var neon_presets = [
		{"name": "Azul", "color": Color.BLUE},
		{"name": "Rojo", "color": Color.RED},
		{"name": "Verde", "color": Color.GREEN},
		{"name": "Morado", "color": Color.PURPLE},
		{"name": "Amarillo", "color": Color.YELLOW},
		{"name": "Cian", "color": Color.CYAN}
	]
	
	for preset in neon_presets:
		var btn = Button.new()
		btn.text = preset["name"]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(110, 50)
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(func():
			selected_neon_color = preset["color"]
			_aplicar_neon_ui()
		)
		neon_colors_hbox.add_child(btn)
		
	var int_label = Label.new()
	int_label.text = "Intensidad de Brillo:"
	int_label.add_theme_font_size_override("font_size", 22)
	neon_vbox.add_child(int_label)
	
	neon_intensity_slider = HSlider.new()
	neon_intensity_slider.min_value = 0.2
	neon_intensity_slider.max_value = 2.0
	neon_intensity_slider.step = 0.1
	neon_intensity_slider.value = 1.0
	neon_intensity_slider.focus_mode = Control.FOCUS_NONE
	neon_intensity_slider.value_changed.connect(func(_v): _aplicar_neon_ui())
	_estilizar_slider(neon_intensity_slider, _grabber_textura)
	neon_vbox.add_child(neon_intensity_slider)


func _aplicar_vidrios_ui() -> void:
	if customizer_ref and glass_opacity_slider:
		customizer_ref.aplicar_vidrios(selected_glass_color, glass_opacity_slider.value)

func _aplicar_neon_ui() -> void:
	if customizer_ref and neon_toggle_btn and neon_intensity_slider:
		var is_enabled = neon_toggle_btn.text.contains("ENCENDIDO")
		customizer_ref.aplicar_neon(is_enabled, selected_neon_color, neon_intensity_slider.value)

func _toggle_neon_ui() -> void:
	if neon_toggle_btn:
		var was_enabled = neon_toggle_btn.text.contains("ENCENDIDO")
		if was_enabled:
			neon_toggle_btn.text = "NEON: APAGADO"
			neon_toggle_btn.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
			neon_toggle_btn.remove_theme_stylebox_override("normal")
		else:
			neon_toggle_btn.text = "NEON: ENCENDIDO"
			neon_toggle_btn.add_theme_color_override("font_color", Color(0, 0, 0))
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.95, 0.8, 0.0, 1.0)
			for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
				sb.set("corner_radius_" + corner, 8)
			neon_toggle_btn.add_theme_stylebox_override("normal", sb)
		_aplicar_neon_ui()


func _construir_ui_placas() -> void:
	var container = VBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_theme_constant_override("separation", 25)
	scroll_placas.add_child(container)
	
	var placa_vbox = _crear_tarjeta_seccion("Personalizar Placas", container)
	
	var num_lbl = Label.new()
	num_lbl.text = "Texto de Placa (Ej. ABC 123):"
	num_lbl.add_theme_font_size_override("font_size", 22)
	placa_vbox.add_child(num_lbl)
	
	plate_text_input = LineEdit.new()
	plate_text_input.placeholder_text = "ABC 123"
	plate_text_input.max_length = 7
	plate_text_input.focus_mode = Control.FOCUS_CLICK
	plate_text_input.custom_minimum_size = Vector2(250, 55)
	plate_text_input.add_theme_font_size_override("font_size", 24)
	plate_text_input.text_changed.connect(func(new_text):
		plate_text_input.text = new_text.to_upper()
		plate_text_input.caret_column = plate_text_input.text.length()
		_aplicar_placa_ui()
	)
	placa_vbox.add_child(plate_text_input)
	
	var city_lbl = Label.new()
	city_lbl.text = "Municipio / Ciudad:"
	city_lbl.add_theme_font_size_override("font_size", 22)
	placa_vbox.add_child(city_lbl)
	
	plate_city_input = LineEdit.new()
	plate_city_input.placeholder_text = "BOGOTA"
	plate_city_input.max_length = 15
	plate_city_input.focus_mode = Control.FOCUS_CLICK
	plate_city_input.custom_minimum_size = Vector2(250, 55)
	plate_city_input.add_theme_font_size_override("font_size", 24)
	plate_city_input.text_changed.connect(func(new_text):
		plate_city_input.text = new_text.to_upper()
		plate_city_input.caret_column = plate_city_input.text.length()
		_aplicar_placa_ui()
	)
	placa_vbox.add_child(plate_city_input)

	
	var type_lbl = Label.new()
	type_lbl.text = "Tipo de Placa (Colombia):"
	type_lbl.add_theme_font_size_override("font_size", 22)
	placa_vbox.add_child(type_lbl)
	
	plate_type_btn = Button.new()
	plate_type_btn.text = "SERVICIO: PARTICULAR (AMARILLA)"
	plate_type_btn.focus_mode = Control.FOCUS_NONE
	plate_type_btn.custom_minimum_size = Vector2(280, 55)
	plate_type_btn.add_theme_font_size_override("font_size", 22)

	
	# Estilo inicial particular
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.988, 0.82, 0.086, 1.0)
	for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb.set("corner_radius_" + corner, 8)
	plate_type_btn.add_theme_stylebox_override("normal", sb)
	plate_type_btn.add_theme_color_override("font_color", Color(0, 0, 0))
	
	plate_type_btn.pressed.connect(func():
		_toggle_tipo_placa_ui()
	)
	placa_vbox.add_child(plate_type_btn)

func _toggle_tipo_placa_ui() -> void:
	if plate_type_btn:
		var is_public = plate_type_btn.text.contains("PUBLICO")
		var sb = StyleBoxFlat.new()
		for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb.set("corner_radius_" + corner, 8)
			
		if is_public:
			plate_type_btn.text = "SERVICIO: PARTICULAR (AMARILLA)"
			sb.bg_color = Color(0.988, 0.82, 0.086, 1.0) # Amarillo
		else:
			plate_type_btn.text = "SERVICIO: PUBLICO (BLANCA)"
			sb.bg_color = Color(0.96, 0.96, 0.96, 1.0) # Blanco
			
		plate_type_btn.add_theme_stylebox_override("normal", sb)
		_aplicar_placa_ui()


func _aplicar_placa_ui() -> void:
	if customizer_ref and plate_text_input and plate_city_input and plate_type_btn:
		var is_public = plate_type_btn.text.contains("PUBLICO")
		var text = plate_text_input.text
		if text.strip_edges() == "":
			text = "ABC 123"
		var city = plate_city_input.text
		if city.strip_edges() == "":
			city = "BOGOTA"
		customizer_ref.aplicar_placa(text, city, is_public)


func _cambiar_tab(index: int) -> void:
	if taller_ref and taller_ref.has_method("set_iluminacion_vinilos"):
		taller_ref.call("set_iluminacion_vinilos", index == 1)
	if index != 1 and customizer_ref and customizer_ref.has_method("ocultar_gizmo_vinilo"):
		customizer_ref.call("ocultar_gizmo_vinilo")
	if index != 0:
		_on_volver_objetos_pressed()

	if is_node_ready():
		_reproducir_sonido_seleccion()

	if tab_container:
		tab_container.current_tab = index
		
	var tabs = [btn_tab_pintura, btn_tab_skins, btn_tab_rines, btn_tab_accesorios, btn_tab_placas]
	for i in range(tabs.size()):
		var btn = tabs[i]
		if btn and style_active and style_inactive:
			if i == index:
				btn.add_theme_stylebox_override("normal", style_active)
				btn.add_theme_stylebox_override("hover", style_active)
				btn.add_theme_stylebox_override("pressed", style_active)
				btn.add_theme_color_override("font_color", Color(0.95, 0.8, 0.0))
			else:
				btn.add_theme_stylebox_override("normal", style_inactive)
				btn.add_theme_stylebox_override("hover", style_inactive)
				btn.add_theme_stylebox_override("pressed", style_inactive)
				btn.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))

func _on_color_changed(color: Color) -> void:
	if _destino_color_picker == "rines":
		if customizer_ref and customizer_ref.has_method("aplicar_color_rines"):
			var met_r: float = float(customizer_ref.rims_metallic_actual) if "rims_metallic_actual" in customizer_ref else 0.80
			var rgh_r: float = float(customizer_ref.rims_roughness_actual) if "rims_roughness_actual" in customizer_ref else 0.20
			customizer_ref.aplicar_color_rines(color, met_r, rgh_r)
		return
	elif _destino_color_picker == "caucho_llanta":
		var sn_c: Node = _obtener_setup_llantas_activo()
		if sn_c and sn_c.has_method("set_color_caucho_llanta"):
			sn_c.call("set_color_caucho_llanta", color)
		return
	elif _destino_color_picker == "texto_llanta":
		var sn_t: Node = _obtener_setup_llantas_activo()
		if sn_t:
			if sn_t.has_method("set_texto_visible_llanta"):
				sn_t.call("set_texto_visible_llanta", true)
			if sn_t.has_method("set_color_texto_llanta"):
				sn_t.call("set_color_texto_llanta", color)
		return
	color_seleccionado = color
	_aplicar_cambios()


func _obtener_setup_llantas_activo() -> Node:
	if customizer_ref and is_instance_valid(customizer_ref.get_parent()):
		var veh := customizer_ref.get_parent()
		var pn_scr := preload("res://codigo/entidades/vehiculo/PersonalizadorNeumaticos.gd")
		return pn_scr.obtener_o_crear(veh)
	return null


func _abrir_color_picker_para(destino: String, titulo: String, color_inicial: Color) -> void:
	_destino_color_picker = destino
	if _panel_texto_llanta:
		_panel_texto_llanta.visible = false
	if tab_container:
		tab_container.visible = true
		_cambiar_tab(0) # Pestaña Pintura donde vive el ColorWheelPicker reutilizado
	if card_sliders:
		card_sliders.visible = false
	if color_picker:
		color_picker.visible = true
		color_picker.set_color_hsv(color_inicial.h, color_inicial.s, color_inicial.v)
	_mostrar_barra_retorno_color(destino != "carroceria", titulo)


func _mostrar_barra_retorno_color(visible_bar: bool, titulo: String = "") -> void:
	if not visible_bar:
		if is_instance_valid(_bar_destino_color):
			_bar_destino_color.visible = false
		return
	if not is_instance_valid(_bar_destino_color) and color_picker:
		var vbox_p := color_picker.get_parent()
		if vbox_p:
			_bar_destino_color = HBoxContainer.new()
			_bar_destino_color.name = "BarDestinoColor"
			_bar_destino_color.add_theme_constant_override("separation", 10)
			_lbl_destino_color = Label.new()
			_lbl_destino_color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_lbl_destino_color.add_theme_font_size_override("font_size", 20)
			_lbl_destino_color.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
			_bar_destino_color.add_child(_lbl_destino_color)
			var btn_vol := Button.new()
			btn_vol.text = "← VOLVER A RUEDAS"
			btn_vol.focus_mode = Control.FOCUS_NONE
			btn_vol.custom_minimum_size = Vector2(190, 44)
			btn_vol.add_theme_font_size_override("font_size", 16)
			_estilizar_boton_glass_rin(btn_vol, true)
			btn_vol.pressed.connect(func():
				_destino_color_picker = "carroceria"
				_bar_destino_color.visible = false
				if tab_container:
					_cambiar_tab(2) # Volver a Rines/Ruedas
			)
			_bar_destino_color.add_child(btn_vol)
			vbox_p.add_child(_bar_destino_color)
			vbox_p.move_child(_bar_destino_color, 0)
	if is_instance_valid(_lbl_destino_color):
		_lbl_destino_color.text = titulo
	if is_instance_valid(_bar_destino_color):
		_bar_destino_color.visible = true


func _abrir_panel_texto_llanta() -> void:
	if not is_instance_valid(_panel_texto_llanta):
		var pf := get_node_or_null("PanelFondo") as Control
		if pf == null:
			return
		var panel := PanelContainer.new()
		panel.name = "PanelTextoLlantaIndependiente"
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.offset_left = 18
		panel.offset_right = -18
		panel.offset_top = 82
		panel.offset_bottom = -18
		var sb_p := StyleBoxFlat.new()
		sb_p.bg_color = Color(0.06, 0.07, 0.08, 0.96)
		for side in ["left", "top", "right", "bottom"]:
			sb_p.set("border_width_" + side, 1)
		sb_p.border_color = Color(0.78, 0.81, 0.85, 0.24)
		sb_p.set_corner_radius_all(12)
		sb_p.content_margin_left = 24
		sb_p.content_margin_right = 24
		sb_p.content_margin_top = 22
		sb_p.content_margin_bottom = 22
		panel.add_theme_stylebox_override("panel", sb_p)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 18)
		panel.add_child(vb)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 12)
		vb.add_child(hdr)

		var lbl_t := Label.new()
		lbl_t.text = "TEXTO DEL NEUMÁTICO"
		lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_t.add_theme_font_size_override("font_size", 26)
		lbl_t.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
		hdr.add_child(lbl_t)

		var btn_cerrar := Button.new()
		btn_cerrar.text = "← VOLVER"
		btn_cerrar.focus_mode = Control.FOCUS_NONE
		btn_cerrar.custom_minimum_size = Vector2(140, 48)
		btn_cerrar.add_theme_font_size_override("font_size", 18)
		_estilizar_boton_glass_rin(btn_cerrar, false)
		btn_cerrar.pressed.connect(func():
			panel.visible = false
			var ctb := get_node_or_null("PanelFondo/CustomTabBar") as Control
			if ctb:
				ctb.visible = true
			if tab_container:
				tab_container.visible = true
				_cambiar_tab(2)
		)
		hdr.add_child(btn_cerrar)

		var lbl_desc := Label.new()
		lbl_desc.text = "Escribe el texto que aparecerá moldeado en el flanco de las 6 ruedas (máx. 18 caracteres)."
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 18)
		lbl_desc.add_theme_color_override("font_color", Color(0.82, 0.85, 0.89, 0.82))
		vb.add_child(lbl_desc)

		# Campo de texto grande y cómodo para móvil
		var input_big := LineEdit.new()
		input_big.name = "InputTextoLlantaBig"
		input_big.placeholder_text = "NUESTRA TIERRA"
		input_big.text = "NUESTRA TIERRA"
		input_big.max_length = 18
		input_big.alignment = HORIZONTAL_ALIGNMENT_CENTER
		input_big.custom_minimum_size = Vector2(0, 74)
		input_big.add_theme_font_size_override("font_size", 28)
		if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
			input_big.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
		var sb_in := StyleBoxFlat.new()
		sb_in.bg_color = Color(0.09, 0.10, 0.12, 0.94)
		for side in ["left", "top", "right", "bottom"]:
			sb_in.set("border_width_" + side, 2)
		sb_in.border_color = Color(0.88, 0.68, 0.28, 0.65)
		sb_in.set_corner_radius_all(10)
		input_big.add_theme_stylebox_override("normal", sb_in)
		input_big.add_theme_stylebox_override("focus", sb_in)
		vb.add_child(input_big)

		var btn_aplicar := Button.new()
		btn_aplicar.text = "APLICAR TEXTO"
		btn_aplicar.focus_mode = Control.FOCUS_NONE
		btn_aplicar.custom_minimum_size = Vector2(0, 62)
		btn_aplicar.add_theme_font_size_override("font_size", 22)
		_estilizar_boton_glass_rin(btn_aplicar, true)
		btn_aplicar.pressed.connect(func():
			var sn: Node = _obtener_setup_llantas_activo()
			if sn and sn.has_method("set_texto_llanta"):
				sn.call("set_texto_llanta", input_big.text)
		)
		vb.add_child(btn_aplicar)

		var btn_color_txt := Button.new()
		btn_color_txt.text = "COLOR DEL TEXTO"
		btn_color_txt.focus_mode = Control.FOCUS_NONE
		btn_color_txt.custom_minimum_size = Vector2(0, 62)
		btn_color_txt.add_theme_font_size_override("font_size", 20)
		_estilizar_boton_glass_rin(btn_color_txt, false)
		btn_color_txt.pressed.connect(func():
			var ctb := get_node_or_null("PanelFondo/CustomTabBar") as Control
			if ctb:
				ctb.visible = true
			var sn: Node = _obtener_setup_llantas_activo()
			var col_ini := Color(0.175, 0.185, 0.200, 1.0)
			if sn and sn.has_method("obtener_config_llanta"):
				col_ini = sn.call("obtener_config_llanta").get("color_texto", col_ini)
			_abrir_color_picker_para("texto_llanta", "COLOR DEL TEXTO DEL NEUMÁTICO", col_ini)
		)
		vb.add_child(btn_color_txt)

		var btn_quitar := Button.new()
		btn_quitar.text = "QUITAR TEXTO"
		btn_quitar.focus_mode = Control.FOCUS_NONE
		btn_quitar.custom_minimum_size = Vector2(0, 58)
		btn_quitar.add_theme_font_size_override("font_size", 20)
		var sb_q := StyleBoxFlat.new()
		sb_q.bg_color = Color(0.20, 0.08, 0.08, 0.90)
		for side in ["left", "top", "right", "bottom"]:
			sb_q.set("border_width_" + side, 1)
		sb_q.border_color = Color(0.78, 0.28, 0.26, 0.95)
		sb_q.set_corner_radius_all(10)
		btn_quitar.add_theme_stylebox_override("normal", sb_q)
		btn_quitar.add_theme_stylebox_override("hover", sb_q)
		btn_quitar.add_theme_stylebox_override("pressed", sb_q)
		btn_quitar.pressed.connect(func():
			var sn: Node = _obtener_setup_llantas_activo()
			if sn and sn.has_method("set_texto_visible_llanta"):
				sn.call("set_texto_visible_llanta", false)
		)
		vb.add_child(btn_quitar)

		pf.add_child(panel)
		_panel_texto_llanta = panel

	if tab_container:
		tab_container.visible = false
	var ctb_open := get_node_or_null("PanelFondo/CustomTabBar") as Control
	if ctb_open:
		ctb_open.visible = false
	_panel_texto_llanta.visible = true

func _on_material_changed(_val = null) -> void:
	_aplicar_cambios()
	_actualizar_estilo_btn_cromado()

func _on_configurar_pressed() -> void:
	if card_sliders and color_picker and btn_configurar:
		card_sliders.visible = !card_sliders.visible
		color_picker.visible = !card_sliders.visible
		
		if card_sliders.visible:
			btn_configurar.text = "VOLVER AL COLOR"
			btn_configurar.add_theme_color_override("font_color", Color(0, 0, 0, 1))
			var sb = btn_configurar.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			sb.bg_color = Color(0.95, 0.8, 0.0, 1.0)
			btn_configurar.add_theme_stylebox_override("normal", sb)
		else:
			btn_configurar.text = "CONFIGURAR MATERIAL"
			btn_configurar.add_theme_color_override("font_color", Color(0.95, 0.8, 0.0, 1.0))
			btn_configurar.remove_theme_stylebox_override("normal")

func _aplicar_cambios() -> void:
	var met = slider_metallic.value if slider_metallic else 0.0
	var rough = slider_roughness.value if slider_roughness else 0.5
	var spec = slider_specular.value if slider_specular else 0.5

	if customizer_ref:
		if is_instance_valid(mesh_seleccionado_actual) and index_material_seleccionado != -1:
			var entry = materiales_mesh_seleccionado[index_material_seleccionado]
			var idx = entry["surface_idx"]
			
			var mat_actualizada = customizer_ref.aplicar_color_a_mesh_material(mesh_seleccionado_actual, idx, color_seleccionado, met, rough, spec)
			if mat_actualizada:
				entry["material"] = mat_actualizada
			
			var flow_m := container_materiales_objeto.get_node_or_null("FlowNumsMateriales")
			var cont_m: Control = flow_m if flow_m else container_materiales_objeto
			if index_material_seleccionado >= 0 and index_material_seleccionado < cont_m.get_child_count():
				var card = cont_m.get_child(index_material_seleccionado) as PanelContainer
				if card:
					var swatch_border = card.find_child("SwatchBorder", true, false) as PanelContainer
					if swatch_border:
						var sb = swatch_border.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
						if sb:
							sb.bg_color = color_seleccionado
							swatch_border.add_theme_stylebox_override("panel", sb)
		elif customizer_ref.materiales_detectados.size() > 0:
			customizer_ref.aplicar_color_slot(slot_color_seleccionado, color_seleccionado, met, rough, spec)
			
	_update_labels()

func _update_labels() -> void:
	var met = slider_metallic.value if slider_metallic else 0.0
	var rough = slider_roughness.value if slider_roughness else 0.5
	var spec = slider_specular.value if slider_specular else 0.5

	if color_preview:
		color_preview.color = color_seleccionado

	if lbl_metallic:
		lbl_metallic.text = "METALIZADO (CROMO): %d%%" % int(met * 100)
	if lbl_roughness:
		lbl_roughness.text = "RUGOSIDAD (MATE): %d%%" % int(rough * 100)
	if lbl_specular:
		lbl_specular.text = "REFLEJO (ESPECULAR): %d%%" % int(spec * 100)

func _generar_opciones() -> void:
	# 1. Editor de Vinilos Vectoriales (estilo Car Parking Multiplayer)
	if container_skins:
		_construir_editor_vinilos()

	# 2. Generar botones de rines/llantas y pintar rines (UI Glassmorphic cómoda)
	if container_rines:
		var rines_scroll = container_rines.get_parent()
		var rines_vbox = VBoxContainer.new()
		rines_vbox.name = "RinesVBox"
		rines_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rines_vbox.add_theme_constant_override("separation", 20)

		rines_scroll.remove_child(container_rines)
		rines_scroll.add_child(rines_vbox)

		# Tarjeta 1: Diseño de Rin
		var modelo_vbox = _crear_tarjeta_seccion("Diseño de Rin", rines_vbox)
		container_rines.columns = 3
		container_rines.add_theme_constant_override("h_separation", 12)
		container_rines.add_theme_constant_override("v_separation", 12)
		modelo_vbox.add_child(container_rines)

		for c in container_rines.get_children():
			c.queue_free()
		_rines_model_btns.clear()

		var rin_labels := {
			"original": "Original",
			"colombiano_cromado": "Colombiano\nCromado",
			"deportivo_aluminio": "Deportivo\nAluminio"
		}
		for rin in RINES_PRESET:
			var btn = Button.new()
			btn.text = rin_labels.get(rin, rin.replace("_", " ").capitalize())
			btn.focus_mode = Control.FOCUS_NONE
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 64)
			btn.add_theme_font_size_override("font_size", 18)
			btn.pressed.connect(func():
				if customizer_ref:
					customizer_ref.aplicar_rines(rin)
				_actualizar_estilo_botones_rin(rin)
			)
			container_rines.add_child(btn)
			_rines_model_btns[rin] = btn

		# Tarjeta 2: Color y Acabado de Rines
		var rims_paint_vbox = _crear_tarjeta_seccion("Color y Acabado de Rines", rines_vbox)

		var color_label = Label.new()
		color_label.text = "Color del Rin:"
		color_label.add_theme_font_size_override("font_size", 20)
		color_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
		rims_paint_vbox.add_child(color_label)

		var colors_grid = GridContainer.new()
		colors_grid.columns = 2
		colors_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colors_grid.add_theme_constant_override("h_separation", 12)
		colors_grid.add_theme_constant_override("v_separation", 10)
		rims_paint_vbox.add_child(colors_grid)

		var rims_presets = [
			{"name": "Cromo", "color": Color(0.95, 0.96, 0.98)},
			{"name": "Plata", "color": Color(0.75, 0.78, 0.82)},
			{"name": "Gunmetal", "color": Color(0.28, 0.30, 0.34)},
			{"name": "Negro", "color": Color(0.08, 0.08, 0.10)},
			{"name": "Oro", "color": Color(0.90, 0.70, 0.25)},
			{"name": "Bronce", "color": Color(0.62, 0.45, 0.26)},
			{"name": "Cobre", "color": Color(0.78, 0.42, 0.24)},
			{"name": "Rojo Racing", "color": Color(0.85, 0.12, 0.15)},
			{"name": "Azul Anodizado", "color": Color(0.14, 0.42, 0.88)},
			{"name": "Blanco", "color": Color(0.94, 0.94, 0.94)}
		]

		_rines_color_btns.clear()
		for preset in rims_presets:
			var btn = Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 52)
			btn.clip_contents = true

			var hbox = HBoxContainer.new()
			hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hbox.add_theme_constant_override("separation", 12)
			hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(hbox)

			var margin_left = Control.new()
			margin_left.custom_minimum_size = Vector2(4, 0)
			margin_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hbox.add_child(margin_left)

			var swatch = Panel.new()
			swatch.custom_minimum_size = Vector2(28, 28)
			swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb_sw = StyleBoxFlat.new()
			sb_sw.bg_color = preset["color"]
			sb_sw.border_width_left = 1
			sb_sw.border_width_top = 1
			sb_sw.border_width_right = 1
			sb_sw.border_width_bottom = 1
			sb_sw.border_color = Color(1, 1, 1, 0.45)
			for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
				sb_sw.set("corner_radius_" + corner, 6)
			swatch.add_theme_stylebox_override("panel", sb_sw)
			hbox.add_child(swatch)

			var lbl = Label.new()
			lbl.text = preset["name"]
			lbl.add_theme_font_size_override("font_size", 18)
			lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
			lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hbox.add_child(lbl)

			var col_val: Color = preset["color"]
			btn.pressed.connect(func():
				_aplicar_color_rines_ui(col_val, r_metallic_slider.value, r_roughness_slider.value)
				_actualizar_estilo_color_rines(col_val)
			)
			colors_grid.add_child(btn)
			_rines_color_btns.append({"btn": btn, "color": col_val})

		var finish_label = Label.new()
		finish_label.text = "Acabado Rápido:"
		finish_label.add_theme_font_size_override("font_size", 20)
		finish_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
		rims_paint_vbox.add_child(finish_label)

		var finish_hbox = HBoxContainer.new()
		finish_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		finish_hbox.add_theme_constant_override("h_separation", 10)
		rims_paint_vbox.add_child(finish_hbox)

		var finish_presets = [
			{"name": "Espejo", "met": 1.0, "rough": 0.05},
			{"name": "Aluminio", "met": 0.85, "rough": 0.25},
			{"name": "Satinado", "met": 0.60, "rough": 0.45},
			{"name": "Mate", "met": 0.15, "rough": 0.85}
		]
		_rines_finish_btns.clear()
		for fp in finish_presets:
			var fbtn = Button.new()
			fbtn.text = fp["name"]
			fbtn.focus_mode = Control.FOCUS_NONE
			fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fbtn.custom_minimum_size = Vector2(0, 46)
			fbtn.add_theme_font_size_override("font_size", 17)
			var met_v: float = fp["met"]
			var rough_v: float = fp["rough"]
			fbtn.pressed.connect(func():
				r_metallic_slider.value = met_v
				r_roughness_slider.value = rough_v
			)
			finish_hbox.add_child(fbtn)
			_rines_finish_btns.append({"btn": fbtn, "met": met_v, "rough": rough_v})

		_lbl_rim_metallic = Label.new()
		_lbl_rim_metallic.text = "METALIZADO: 80%"
		_lbl_rim_metallic.add_theme_font_size_override("font_size", 20)
		rims_paint_vbox.add_child(_lbl_rim_metallic)

		r_metallic_slider = HSlider.new()
		r_metallic_slider.min_value = 0.0
		r_metallic_slider.max_value = 1.0
		r_metallic_slider.step = 0.05
		r_metallic_slider.value = 0.8
		r_metallic_slider.custom_minimum_size = Vector2(0, 40)
		r_metallic_slider.focus_mode = Control.FOCUS_NONE
		r_metallic_slider.value_changed.connect(func(v):
			_lbl_rim_metallic.text = "METALIZADO: %d%%" % int(round(v * 100.0))
			if customizer_ref:
				_aplicar_color_rines_ui(customizer_ref.rims_color_actual, v, r_roughness_slider.value)
			_actualizar_estilo_acabado_rines(v, r_roughness_slider.value)
		)
		_estilizar_slider(r_metallic_slider, _grabber_textura)
		rims_paint_vbox.add_child(r_metallic_slider)

		_lbl_rim_roughness = Label.new()
		_lbl_rim_roughness.text = "RUGOSIDAD (BRILLO / MATE): 20%"
		_lbl_rim_roughness.add_theme_font_size_override("font_size", 20)
		rims_paint_vbox.add_child(_lbl_rim_roughness)

		r_roughness_slider = HSlider.new()
		r_roughness_slider.min_value = 0.0
		r_roughness_slider.max_value = 1.0
		r_roughness_slider.step = 0.05
		r_roughness_slider.value = 0.2
		r_roughness_slider.custom_minimum_size = Vector2(0, 40)
		r_roughness_slider.focus_mode = Control.FOCUS_NONE
		r_roughness_slider.value_changed.connect(func(v):
			_lbl_rim_roughness.text = "RUGOSIDAD (BRILLO / MATE): %d%%" % int(round(v * 100.0))
			if customizer_ref:
				_aplicar_color_rines_ui(customizer_ref.rims_color_actual, r_metallic_slider.value, v)
			_actualizar_estilo_acabado_rines(r_metallic_slider.value, v)
		)
		_estilizar_slider(r_roughness_slider, _grabber_textura)
		rims_paint_vbox.add_child(r_roughness_slider)

		# Tarjeta 3: Ajustes Físicos (Offset & Camber)
		var stance_vbox = _crear_tarjeta_seccion("Alineación y Stance", rines_vbox)

		_lbl_rim_offset = Label.new()
		_lbl_rim_offset.text = "ANCHO DE VÍA (OFFSET): 0 cm"
		_lbl_rim_offset.add_theme_font_size_override("font_size", 20)
		stance_vbox.add_child(_lbl_rim_offset)

		_slider_rim_offset = HSlider.new()
		_slider_rim_offset.min_value = 0.0
		_slider_rim_offset.max_value = 0.20
		_slider_rim_offset.step = 0.01
		_slider_rim_offset.custom_minimum_size = Vector2(0, 40)
		_slider_rim_offset.value = customizer_ref.wheel_offset_actual if customizer_ref else 0.0
		_slider_rim_offset.focus_mode = Control.FOCUS_NONE
		_estilizar_slider(_slider_rim_offset, _grabber_textura)
		stance_vbox.add_child(_slider_rim_offset)

		_lbl_rim_offset.text = "ANCHO DE VÍA (OFFSET): %d cm" % int(round(_slider_rim_offset.value * 100.0))
		_slider_rim_offset.value_changed.connect(func(v):
			if customizer_ref:
				customizer_ref.aplicar_offset_ruedas(v)
			_lbl_rim_offset.text = "ANCHO DE VÍA (OFFSET): %d cm" % int(round(v * 100.0))
		)

		_lbl_rim_camber = Label.new()
		_lbl_rim_camber.text = "CAÍDA DE RUEDA (CAMBER): 0.0°"
		_lbl_rim_camber.add_theme_font_size_override("font_size", 20)
		stance_vbox.add_child(_lbl_rim_camber)

		_slider_rim_camber = HSlider.new()
		_slider_rim_camber.min_value = -15.0
		_slider_rim_camber.max_value = 0.0
		_slider_rim_camber.step = 0.5
		_slider_rim_camber.custom_minimum_size = Vector2(0, 40)
		_slider_rim_camber.value = customizer_ref.wheel_camber_actual if customizer_ref else 0.0
		_slider_rim_camber.focus_mode = Control.FOCUS_NONE
		_estilizar_slider(_slider_rim_camber, _grabber_textura)
		stance_vbox.add_child(_slider_rim_camber)

		_lbl_rim_camber.text = "CAÍDA DE RUEDA (CAMBER): %.1f°" % _slider_rim_camber.value
		_slider_rim_camber.value_changed.connect(func(v):
			if customizer_ref:
				customizer_ref.aplicar_camber_ruedas(v)
			_lbl_rim_camber.text = "CAÍDA DE RUEDA (CAMBER): %.1f°" % v
		)

		var btn_reset_stance = Button.new()
		btn_reset_stance.text = "RESTABLECER ALINEACIÓN (0 cm / 0°)"
		btn_reset_stance.focus_mode = Control.FOCUS_NONE
		btn_reset_stance.custom_minimum_size = Vector2(0, 48)
		btn_reset_stance.add_theme_font_size_override("font_size", 17)
		_estilizar_boton_glass_rin(btn_reset_stance, false)
		btn_reset_stance.pressed.connect(func():
			_slider_rim_offset.value = 0.0
			_slider_rim_camber.value = 0.0
		)
		stance_vbox.add_child(btn_reset_stance)

		# ── Botón independiente: COLOR RINES (reutiliza ColorWheelPicker de Pintura) ──
		var card_color_rin := _crear_tarjeta_seccion("Color de Rines", rines_vbox)
		var btn_color_rines := Button.new()
		btn_color_rines.text = "PERSONALIZAR COLOR DE RINES"
		btn_color_rines.focus_mode = Control.FOCUS_NONE
		btn_color_rines.custom_minimum_size = Vector2(0, 56)
		btn_color_rines.add_theme_font_size_override("font_size", 19)
		_estilizar_boton_glass_rin(btn_color_rines, true)
		btn_color_rines.pressed.connect(func():
			var col_r: Color = customizer_ref.rims_color_actual if customizer_ref else Color(0.95, 0.96, 0.98)
			_abrir_color_picker_para("rines", "COLOR DE RINES", col_r)
		)
		card_color_rin.add_child(btn_color_rines)

		# ── Sección independiente: NEUMÁTICOS (Tono neumático + Texto en sub-panel amplio) ──
		var card_neumaticos := _crear_tarjeta_seccion("Neumáticos", rines_vbox)
		var btn_tono_neumatico := Button.new()
		btn_tono_neumatico.text = "TONO DEL NEUMÁTICO"
		btn_tono_neumatico.focus_mode = Control.FOCUS_NONE
		btn_tono_neumatico.custom_minimum_size = Vector2(0, 56)
		btn_tono_neumatico.add_theme_font_size_override("font_size", 19)
		_estilizar_boton_glass_rin(btn_tono_neumatico, false)
		btn_tono_neumatico.pressed.connect(func():
			var sn: Node = _obtener_setup_llantas_activo()
			var col_c := Color(0.110, 0.118, 0.130, 1.0)
			if sn and sn.has_method("obtener_config_llanta"):
				col_c = sn.call("obtener_config_llanta").get("color_caucho", col_c)
			_abrir_color_picker_para("caucho_llanta", "TONO DEL NEUMÁTICO", col_c)
		)
		card_neumaticos.add_child(btn_tono_neumatico)

		var btn_texto_neumatico := Button.new()
		btn_texto_neumatico.text = "TEXTO DEL NEUMÁTICO"
		btn_texto_neumatico.focus_mode = Control.FOCUS_NONE
		btn_texto_neumatico.custom_minimum_size = Vector2(0, 56)
		btn_texto_neumatico.add_theme_font_size_override("font_size", 19)
		_estilizar_boton_glass_rin(btn_texto_neumatico, true)
		btn_texto_neumatico.pressed.connect(func():
			_abrir_panel_texto_llanta()
		)
		card_neumaticos.add_child(btn_texto_neumatico)

		_actualizar_estilo_botones_rin(customizer_ref.modelo_rines if customizer_ref else "original")
		_actualizar_estilo_color_rines(customizer_ref.rims_color_actual if customizer_ref else Color(0.95, 0.96, 0.98))
		_actualizar_estilo_acabado_rines(r_metallic_slider.value, r_roughness_slider.value)


func _estilizar_boton_glass_rin(btn: Button, activo: bool) -> void:
	if not btn:
		return
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.12, 0.08, 0.92) if activo else Color(0.08, 0.09, 0.11, 0.78)
	for side in ["left", "top", "right", "bottom"]:
		sb.set("border_width_" + side, 2 if activo else 1)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.95) if activo else Color(0.78, 0.81, 0.85, 0.22)
	for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb.set("corner_radius_" + corner, 10)
	sb.shadow_size = 4
	sb.shadow_color = Color(0.88, 0.68, 0.28, 0.2) if activo else Color(0, 0, 0, 0.35)
	var sb_h = sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.16, 0.15, 0.12, 0.94) if activo else Color(0.12, 0.14, 0.17, 0.9)
	sb_h.border_color = Color(0.88, 0.68, 0.28, 0.95)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb)

func _actualizar_estilo_botones_rin(rin_activo: String) -> void:
	for k in _rines_model_btns:
		_estilizar_boton_glass_rin(_rines_model_btns[k], k == rin_activo)

func _actualizar_estilo_color_rines(col: Color) -> void:
	for item in _rines_color_btns:
		var c: Color = item["color"]
		var es_igual := absf(c.r - col.r) < 0.04 and absf(c.g - col.g) < 0.04 and absf(c.b - col.b) < 0.04
		_estilizar_boton_glass_rin(item["btn"], es_igual)

func _actualizar_estilo_acabado_rines(met: float, rough: float) -> void:
	for item in _rines_finish_btns:
		var es_igual := absf(item["met"] - met) < 0.06 and absf(item["rough"] - rough) < 0.06
		_estilizar_boton_glass_rin(item["btn"], es_igual)


func _aplicar_color_rines_ui(color: Color, met: float, rough: float) -> void:
	if customizer_ref:
		customizer_ref.aplicar_color_rines(color, met, rough)

func _on_mesh_selected(slot_idx: int) -> void:
	if not customizer_ref or slot_idx < 0 or slot_idx >= customizer_ref.materiales_detectados.size():
		return
	var mat = customizer_ref.materiales_detectados[slot_idx]
	var lista = customizer_ref.meshes_materiales_mapeo.get(mat, [])
	if lista.size() > 0:
		var mesh = lista[0].get("mesh")
		if is_instance_valid(mesh):
			if container_menu_categorias and container_menu_categorias.visible:
				_abrir_categoria(0, "enfocar_carroceria")
			_on_objeto_seleccionado(mesh)

func _cargar_valores_iniciales_en_ui() -> void:
	if not customizer_ref:
		return
		
	# Cargar polarizado
	if glass_opacity_slider:
		glass_opacity_slider.value = customizer_ref.glass_opacity_actual
	selected_glass_color = customizer_ref.glass_color_actual
	
	# Cargar neón
	selected_neon_color = customizer_ref.neon_color_actual
	if neon_intensity_slider:
		neon_intensity_slider.value = customizer_ref.neon_intensity_actual
	if neon_toggle_btn:
		if customizer_ref.neon_enabled_actual:
			neon_toggle_btn.text = "NEON: ENCENDIDO"
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.95, 0.8, 0.0, 1.0)
			for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
				sb.set("corner_radius_" + corner, 8)
			neon_toggle_btn.add_theme_stylebox_override("normal", sb)
			neon_toggle_btn.add_theme_color_override("font_color", Color(0, 0, 0))
		else:
			neon_toggle_btn.text = "NEON: APAGADO"
			neon_toggle_btn.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
			neon_toggle_btn.remove_theme_stylebox_override("normal")

			
	# Cargar placa
	if plate_text_input:
		plate_text_input.text = customizer_ref.plate_text_actual
	if plate_city_input:
		plate_city_input.text = customizer_ref.plate_city_actual
	if plate_type_btn:
		var sb = StyleBoxFlat.new()
		for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb.set("corner_radius_" + corner, 8)
		if customizer_ref.plate_is_public_actual:
			plate_type_btn.text = "SERVICIO: PUBLICO (BLANCA)"
			sb.bg_color = Color(0.96, 0.96, 0.96, 1.0)
		else:
			plate_type_btn.text = "SERVICIO: PARTICULAR (AMARILLA)"
			sb.bg_color = Color(0.988, 0.82, 0.086, 1.0)
		plate_type_btn.add_theme_stylebox_override("normal", sb)

		
	# Cargar rines
	if r_metallic_slider:
		r_metallic_slider.set_value_no_signal(customizer_ref.rims_metallic_actual)
	if r_roughness_slider:
		r_roughness_slider.set_value_no_signal(customizer_ref.rims_roughness_actual)
	if _lbl_rim_metallic:
		_lbl_rim_metallic.text = "METALIZADO: %d%%" % int(round(customizer_ref.rims_metallic_actual * 100.0))
	if _lbl_rim_roughness:
		_lbl_rim_roughness.text = "RUGOSIDAD (BRILLO / MATE): %d%%" % int(round(customizer_ref.rims_roughness_actual * 100.0))
	if _slider_rim_offset:
		_slider_rim_offset.set_value_no_signal(customizer_ref.wheel_offset_actual)
	if _lbl_rim_offset:
		_lbl_rim_offset.text = "ANCHO DE VÍA (OFFSET): %d cm" % int(round(customizer_ref.wheel_offset_actual * 100.0))
	if _slider_rim_camber:
		_slider_rim_camber.set_value_no_signal(customizer_ref.wheel_camber_actual)
	if _lbl_rim_camber:
		_lbl_rim_camber.text = "CAÍDA DE RUEDA (CAMBER): %.1f°" % customizer_ref.wheel_camber_actual
	_actualizar_estilo_botones_rin(customizer_ref.modelo_rines)
	_actualizar_estilo_color_rines(customizer_ref.rims_color_actual)
	_actualizar_estilo_acabado_rines(customizer_ref.rims_metallic_actual, customizer_ref.rims_roughness_actual)

func _on_guardar_pressed() -> void:
	if customizer_ref:
		customizer_ref.desactivar_xray()
		customizer_ref.guardar_personalizacion()
		if customizer_ref.has_method("crear_snapshot"):
			_snapshot_original = customizer_ref.crear_snapshot()
		if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
			var mm = get_node_or_null("/root/MultiplayerManager")
			if mm and mm.has_method("sincronizar_personalizacion_vehiculo"):
				mm.sincronizar_personalizacion_vehiculo.rpc(
					multiplayer.get_unique_id(),
					customizer_ref.color_actual.to_html(false),
					customizer_ref.metallic_actual,
					customizer_ref.roughness_actual,
					customizer_ref.neon_enabled_actual,
					customizer_ref.neon_color_actual.to_html(false),
					customizer_ref.neon_intensity_actual
				)
	_editando_pieza_universal = false
	if is_instance_valid(_panel_selector_pieza):
		_panel_selector_pieza.visible = false
	_ocultar_hotspots_3d()
	_salir_ui()

func _on_cancelar_pressed() -> void:
	if customizer_ref:
		customizer_ref.desactivar_xray()
		if not _snapshot_original.is_empty() and customizer_ref.has_method("restaurar_snapshot"):
			customizer_ref.restaurar_snapshot(_snapshot_original)
		else:
			customizer_ref.aplicar_pintura(color_original, metallic_original, roughness_original, specular_original)
			customizer_ref.aplicar_pintura_secundaria(color_sec_original, metallic_sec_original, roughness_sec_original, specular_sec_original)
			customizer_ref.aplicar_vidrios(glass_color_original, glass_opacity_original)
			customizer_ref.aplicar_color_rines(rims_color_original, rims_metallic_original, rims_roughness_original)
			customizer_ref.aplicar_rines(rines_original)
			customizer_ref.aplicar_neon(neon_enabled_original, neon_color_original, neon_intensity_original)
			customizer_ref.aplicar_placa(plate_text_original, plate_city_original, plate_is_public_original)
			if skin_original != "":
				customizer_ref.aplicar_skin(skin_original)
			if customizer_ref.has_method("aplicar_bomper_delantero"):
				customizer_ref.aplicar_bomper_delantero(bomper_original)
			if customizer_ref.has_method("aplicar_bomper_trasero"):
				customizer_ref.aplicar_bomper_trasero(bomper_trasero_original)
			if customizer_ref.has_method("aplicar_exosto"):
				customizer_ref.aplicar_exosto(exosto_original)
			if customizer_ref.has_method("aplicar_parrilla_delantera"):
				customizer_ref.aplicar_parrilla_delantera(parrilla_original)
			if customizer_ref.has_method("aplicar_tanque"):
				customizer_ref.aplicar_tanque(tanque_original)
			if customizer_ref.has_method("aplicar_escalera"):
				customizer_ref.aplicar_escalera(escalera_original)
			if customizer_ref.has_method("aplicar_filtro_aire"):
				customizer_ref.aplicar_filtro_aire(filtro_aire_original)
	_editando_pieza_universal = false
	if is_instance_valid(_panel_selector_pieza):
		_panel_selector_pieza.visible = false
	_ocultar_hotspots_3d()
	_salir_ui()

func _salir_ui() -> void:
	if taller_ref:
		taller_ref.cerrar_taller()
		return
	if get_tree():
		get_tree().change_scene_to_file("res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn")
	queue_free()

func _crear_textura_grabber(radio: int, color_centro: Color, color_borde: Color) -> ImageTexture:
	var img_size = radio * 2
	var img = Image.create(img_size, img_size, false, Image.FORMAT_RGBA8)
	var centro = Vector2(radio, radio)
	for x in range(img_size):
		for y in range(img_size):
			var dist = centro.distance_to(Vector2(x, y))
			if dist <= radio:
				var alpha = 1.0
				if dist > radio - 1.0:
					alpha = radio - dist
				
				if dist > radio - 3.0:
					img.set_pixel(x, y, Color(color_borde, alpha))
				elif dist > radio - 5.0:
					img.set_pixel(x, y, Color(0.1, 0.1, 0.15, alpha))
				elif dist < 3.0:
					img.set_pixel(x, y, Color(color_borde, alpha))
				else:
					img.set_pixel(x, y, Color(color_centro, alpha))
	return ImageTexture.create_from_image(img)

func _estilizar_slider(slider: HSlider, grabber_tex: ImageTexture) -> void:
	if not slider:
		return
	slider.add_theme_icon_override("grabber", grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", grabber_tex)
	
	var sb_track = StyleBoxFlat.new()
	sb_track.bg_color = Color(0.1, 0.1, 0.14, 0.95)
	sb_track.border_width_left = 1
	sb_track.border_width_top = 1
	sb_track.border_width_right = 1
	sb_track.border_width_bottom = 1
	sb_track.border_color = Color(0.2, 0.2, 0.28, 0.8)
	for corner in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb_track.set("corner_radius_" + corner, 6)
	sb_track.expand_margin_top = 6
	sb_track.expand_margin_bottom = 6
	
	var sb_area = StyleBoxFlat.new()
	sb_area.bg_color = Color(0.95, 0.8, 0.0, 1.0)
	sb_area.set("corner_radius_top_left", 6)
	sb_area.set("corner_radius_bottom_left", 6)
	sb_area.expand_margin_top = 6
	sb_area.expand_margin_bottom = 6
	
	slider.add_theme_stylebox_override("slider", sb_track)
	slider.add_theme_stylebox_override("grabber_area", sb_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", sb_area)
	
	var parent = slider.get_parent()
	var scroll: ScrollContainer = null
	while parent:
		if parent is ScrollContainer:
			scroll = parent
			break
		parent = parent.get_parent()
		
	if scroll:
		var original_v_mode = scroll.vertical_scroll_mode
		var original_h_mode = scroll.horizontal_scroll_mode
		
		# Conectar usando Callable/anónimas directamente
		slider.drag_started.connect(func():
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		)
		slider.drag_ended.connect(func(_changed):
			scroll.vertical_scroll_mode = original_v_mode
			scroll.horizontal_scroll_mode = original_h_mode
		)

# ═══════════════════════════════════════════════════════════════════════
# Métodos para la Nueva Interfaz Basada en Objetos y X-Ray
# ═══════════════════════════════════════════════════════════════════════

func _inicializar_nueva_ui_objetos() -> void:
	if is_instance_valid(scroll_objetos):
		_refrescar_lista_objetos()
		_mostrar_view_a()
		return

	var vbox_pintura = $PanelFondo/TabContainer/Pintura/VBoxPintura
	
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font = load(font_path) if ResourceLoader.exists(font_path) else null
	
	# 1. Crear el botón "VOLVER"
	btn_volver_objetos = Button.new()
	btn_volver_objetos.text = "VOLVER"
	btn_volver_objetos.focus_mode = Control.FOCUS_NONE
	btn_volver_objetos.custom_minimum_size = Vector2(250, 60)
	if font: btn_volver_objetos.add_theme_font_override("font", font)
	btn_volver_objetos.add_theme_font_size_override("font_size", 30)
	btn_volver_objetos.visible = false
	
	var sb_v = StyleBoxFlat.new()
	sb_v.bg_color = Color(0.18, 0.18, 0.24, 0.85)
	sb_v.border_width_left = 3
	sb_v.border_width_top = 3
	sb_v.border_width_right = 3
	sb_v.border_width_bottom = 3
	sb_v.border_color = Color(0.95, 0.8, 0.0, 1.0)
	for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb_v.set("corner_radius_" + side, 14)
	btn_volver_objetos.add_theme_stylebox_override("normal", sb_v)
	btn_volver_objetos.add_theme_stylebox_override("hover", sb_v)
	btn_volver_objetos.pressed.connect(_on_volver_objetos_pressed)
	
	vbox_pintura.add_child(btn_volver_objetos)
	vbox_pintura.move_child(btn_volver_objetos, 0)
	
	# 2. Contenedor directo para la lista de objetos (View A) usando todo el alto del ScrollContainer Pintura
	scroll_objetos = VBoxContainer.new()
	scroll_objetos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_objetos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_objetos.add_theme_constant_override("separation", 12)
	
	vbox_objetos = VBoxContainer.new()
	vbox_objetos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_objetos.add_theme_constant_override("separation", 12)
	scroll_objetos.add_child(vbox_objetos)
	
	vbox_pintura.add_child(scroll_objetos)
	
	# 3. Contenedor para los materiales del objeto seleccionado (View B)
	container_materiales_objeto = VBoxContainer.new()
	container_materiales_objeto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_materiales_objeto.add_theme_constant_override("separation", 15)
	container_materiales_objeto.visible = false
	vbox_pintura.add_child(container_materiales_objeto)

	# 4. Botón rápido de acabado CROMADO dentro de Pintura/Color
	if not is_instance_valid(btn_cromado):
		btn_cromado = Button.new()
		btn_cromado.name = "BtnCromado"
		btn_cromado.text = "CROMADO"
		btn_cromado.focus_mode = Control.FOCUS_NONE
		btn_cromado.custom_minimum_size = Vector2(0, 66)
		btn_cromado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if font: btn_cromado.add_theme_font_override("font", font)
		btn_cromado.add_theme_font_size_override("font_size", 24)
		btn_cromado.visible = false
		btn_cromado.pressed.connect(_on_cromado_pressed)
		vbox_pintura.add_child(btn_cromado)
		if is_instance_valid(btn_configurar):
			vbox_pintura.move_child(btn_cromado, btn_configurar.get_index())
		_actualizar_estilo_btn_cromado()

	if not is_instance_valid(_fila_copiar_pegar):
		_fila_copiar_pegar = HBoxContainer.new()
		_fila_copiar_pegar.name = "FilaCopiarPegarColor"
		_fila_copiar_pegar.add_theme_constant_override("separation", 12)
		_fila_copiar_pegar.visible = false
		vbox_pintura.add_child(_fila_copiar_pegar)
		if is_instance_valid(btn_cromado):
			vbox_pintura.move_child(_fila_copiar_pegar, btn_cromado.get_index())

		_btn_copiar_color = Button.new()
		_btn_copiar_color.text = "COPIAR COLOR"
		_btn_copiar_color.focus_mode = Control.FOCUS_NONE
		_btn_copiar_color.custom_minimum_size = Vector2(0, 52)
		_btn_copiar_color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if font: _btn_copiar_color.add_theme_font_override("font", font)
		_btn_copiar_color.add_theme_font_size_override("font_size", 18)
		var sb_cp := StyleBoxFlat.new()
		sb_cp.bg_color = Color(0.08, 0.09, 0.11, 0.88)
		sb_cp.border_color = Color(0.78, 0.81, 0.85, 0.35)
		sb_cp.set_border_width_all(1)
		sb_cp.set_corner_radius_all(10)
		var sb_cp_h := sb_cp.duplicate() as StyleBoxFlat
		sb_cp_h.border_color = Color(0.88, 0.68, 0.28, 0.95)
		_btn_copiar_color.add_theme_stylebox_override("normal", sb_cp)
		_btn_copiar_color.add_theme_stylebox_override("hover", sb_cp_h)
		_btn_copiar_color.add_theme_stylebox_override("pressed", sb_cp_h)
		_btn_copiar_color.pressed.connect(_on_copiar_color_pressed)
		_fila_copiar_pegar.add_child(_btn_copiar_color)

		_btn_pegar_color = Button.new()
		_btn_pegar_color.text = "PEGAR COLOR"
		_btn_pegar_color.focus_mode = Control.FOCUS_NONE
		_btn_pegar_color.custom_minimum_size = Vector2(0, 52)
		_btn_pegar_color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if font: _btn_pegar_color.add_theme_font_override("font", font)
		_btn_pegar_color.add_theme_font_size_override("font_size", 18)
		_btn_pegar_color.pressed.connect(_on_pegar_color_pressed)
		_fila_copiar_pegar.add_child(_btn_pegar_color)
		_actualizar_estilo_pegar_color()
	
	_refrescar_lista_objetos()
	_mostrar_view_a()

func _formatear_nombre_pieza(raw_name: String) -> String:
	var n := raw_name.strip_edges().to_lower()
	n = n.replace("_ok", "").replace(" ok", "").replace("accesorio_", "").replace("accesorios ", "")
	# Nombres limpios para piezas de la Ken T800 Grua (ASCII sin tildes para Moderniz.otf)
	if n.begins_with("grua_"):
		if "carroceria_trasera" in n: return "CARROCERIA TRASERA GRUA"
		if "torre_estructura" in n: return "ESTRUCTURA TORRE GRUA"
		if "torreta_luces" in n: return "BARRA DE LUCES"
		if "cromados" in n: return "CROMADOS GRUA"
		if "pluma_etapa1" in n: return "PLUMA PRINCIPAL"
		if "pluma_etapa2" in n: return "PLUMA INTERMEDIA"
		if "pluma_etapa3" in n: return "PLUMA PUNTA"
		if "ganchos" in n: return "GANCHOS Y PASTECAS"
		if "underlift" in n: return "UNDERLIFT TRASERO"
		if "estabilizadores" in n: return "ESTABILIZADORES"
		if "pluma_collar" in n: return "COLLAR DE PLUMA"
		if "cabeza_" in n: return "CABEZAL DE POLEAS"
		if "polea_" in n: return "POLEA SUPERIOR"
		if "pasteca_" in n: return "PASTECA DE GANCHO"
		if "gancho_" in n: return "GANCHO FORJADO"
		if "winche_" in n: return "WINCHE"
		if "underlift_torre" in n: return "TORRE UNDERLIFT"
		if "underlift_pluma" in n: return "BRAZO UNDERLIFT"
		if "underlift_stinger" in n: return "EXTENSION UNDERLIFT"
		if "underlift_barra" in n: return "BARRA UNDERLIFT"
		if "horquilla_" in n: return "HORQUILLA REMOLQUE"
		if "estab_" in n: return "ESTABILIZADOR"
		if "gabinete" in n or "caja" in n: return "CAJA HERRAMIENTAS"
		if "plataforma" in n or "deck" in n or "piso" in n: return "PLATAFORMA GRUA"
		if "arco" in n or "torre" in n or "cabecera" in n: return "ESTRUCTURA GRUA"
		if "barra_luz" in n or "baliza" in n or "torreta" in n: return "BARRA DE LUCES"
		if "defensa" in n or "bumper" in n: return "DEFENSA GRUA"
		if "cuerpo" in n or "lateral" in n or "panel" in n or "costado" in n: return "CARROCERIA GRUA"
		return "PIEZA GRUA"
	# Nombres crudos de Blender / exportaciones genericas
	if n.begins_with("sin nombre") or n.begins_with("cube.") or n.begins_with("plane.") or n.begins_with("cylinder.") or n.begins_with("object_"):
		return "DETALLE EXTERIOR"
	var lado := ""
	if "_izq" in n or "izq" in n or "_fl" in n or "_rl" in n or "left" in n or n.ends_with("_l") or n.ends_with("_i"):
		lado = " (IZQ)"
	elif "_der" in n or "der" in n or "_fr" in n or "_rr" in n or "right" in n or n.ends_with("_r") or n.ends_with("_d"):
		if "parachoquesd" in raw_name.to_lower():
			return "PARACHOQUES DELANTERO"
		lado = " (DER)"
	if "boot" in n or "baul" in n or "maletero" in n or "tailgate" in n:
		return "PUERTA BAUL"
	if "bonnet" in n or "capo" in n or "hood" in n:
		return "CAPO"
	if "bump_front" in n or "bumper_front" in n or "parachoques_del" in n:
		return "PARACHOQUES DELANTERO"
	if "bump_rear" in n or "bumper_rear" in n or "parachoques_tras" in n:
		return "PARACHOQUES TRASERO"
	if "parachoques" in n or "bumper" in n or "defensa" in n:
		return "PARACHOQUES" + lado
	if "carroceria" in n or "cabina" in n or "chassis" in n or "chasis" in n or "body" in n:
		return "CARROCERIA PRINCIPAL"
	if "door" in n or "puerta" in n:
		var pos_p := " DELANTERA" if "delantera" in n else (" TRASERA" if "trasera" in n else "")
		return "PUERTA" + pos_p + lado
	if "fender" in n or "guardafango" in n or "salpicadera" in n:
		return "GUARDAFANGO" + lado
	if "grille" in n or "parrilla" in n or "persiana" in n:
		return "PARRILLA FRONTAL"
	if "mirror" in n or "espejo" in n or "retrovisor" in n:
		return "ESPEJOS" + lado
	if "exhaust" in n or "escape" in n or "mofle" in n:
		return "ESCAPES / MOFLE"
	if "spoiler" in n or "aleron" in n:
		return "ALERON"
	if "roof" in n or "techo" in n:
		return "TECHO"
	if "light" in n or "faro" in n or "luz" in n or "luces" in n:
		return "LUCES / FAROS"
	if "glass" in n or "vidrio" in n or "windshield" in n or "parabrisas" in n or "ventana" in n:
		return "VIDRIOS"
	if "filtro" in n or "airfilter" in n or "air_filter" in n:
		return "FILTRO DE AIRE" + lado
	if "estrib" in n or "step" in n or "escalera" in n:
		return "ESTRIBOS" + lado
	if "visera" in n or "visor" in n:
		return "VISERA"
	if "antena" in n:
		return "ANTENA"
	if "tanque" in n or "tank" in n:
		return "TANQUES" + lado
	if "pendejos" in n:
		return "ACCESORIOS EXTRAS"
	return n.replace("_", " ").to_upper().replace("Á", "A").replace("É", "E").replace("Í", "I").replace("Ó", "O").replace("Ú", "U")

func _clasificar_pieza(nombre_formateado: String) -> int:
	if "CARROCERIA" in nombre_formateado or "CAPO" in nombre_formateado or "PUERTA" in nombre_formateado or "TECHO" in nombre_formateado or "COMPUERTA" in nombre_formateado:
		return 0
	if "PARACHOQUES" in nombre_formateado or "PARRILLA" in nombre_formateado or "GUARDAFANGO" in nombre_formateado or "ESPEJOS" in nombre_formateado or "VIDRIOS" in nombre_formateado or "VISERA" in nombre_formateado or "ESTRIBOS" in nombre_formateado:
		return 1
	if "GRUA" in nombre_formateado or "PLUMA" in nombre_formateado or "UNDERLIFT" in nombre_formateado or "GANCHO" in nombre_formateado or "PASTECA" in nombre_formateado or "POLEA" in nombre_formateado or "WINCHE" in nombre_formateado or "ESTABILIZADOR" in nombre_formateado or "HORQUILLA" in nombre_formateado:
		return 2
	return 3

var _fila_copiar_pegar: HBoxContainer = null
var _btn_copiar_color: Button = null
var _btn_pegar_color: Button = null
var _color_copiado: Color = Color.WHITE
var _metallic_copiado: float = 0.0
var _roughness_copiado: float = 0.5
var _specular_copiado: float = 0.5
var _tiene_color_copiado: bool = false

func _abrir_pintura_general_completa() -> void:
	if not customizer_ref:
		return
	_reproducir_sonido_seleccion()
	customizer_ref.desactivar_xray()
	mesh_seleccionado_actual = null
	index_material_seleccionado = -1
	slot_color_seleccionado = 0
	if scroll_objetos: scroll_objetos.visible = false
	if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
	if container_materiales_objeto: container_materiales_objeto.visible = false
	if btn_volver_objetos: btn_volver_objetos.visible = true
	var col: Color = customizer_ref.color_actual
	color_seleccionado = col
	if color_picker:
		color_picker.set_color_hsv(col.h, col.s, max(col.v, 0.9))
		color_picker.visible = true
	if color_preview:
		color_preview.color = col
		color_preview.visible = true
	if is_instance_valid(btn_cromado):
		btn_cromado.visible = true
	if is_instance_valid(_fila_copiar_pegar):
		_fila_copiar_pegar.visible = true
		_actualizar_estilo_pegar_color()
	if btn_configurar:
		btn_configurar.visible = true
	if card_sliders:
		card_sliders.visible = false
	if slider_metallic: slider_metallic.value = customizer_ref.metallic_actual
	if slider_roughness: slider_roughness.value = customizer_ref.roughness_actual
	if slider_specular: slider_specular.value = customizer_ref.specular_actual
	_actualizar_estilo_btn_cromado()
	_update_labels()

func _abrir_pintura_grua_trasera() -> void:
	if not customizer_ref or not customizer_ref.has_method("get_grua_atlas_slot_idx"):
		return
	var slot_g: int = int(customizer_ref.call("get_grua_atlas_slot_idx"))
	if slot_g < 0:
		return
	_reproducir_sonido_seleccion()
	customizer_ref.desactivar_xray()
	mesh_seleccionado_actual = null
	index_material_seleccionado = -1
	slot_color_seleccionado = slot_g
	if scroll_objetos: scroll_objetos.visible = false
	if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
	if container_materiales_objeto: container_materiales_objeto.visible = false
	if btn_volver_objetos: btn_volver_objetos.visible = true
	var col: Color = customizer_ref.grua_color_actual if "grua_color_actual" in customizer_ref else customizer_ref.color_actual
	color_seleccionado = col
	if color_picker:
		color_picker.set_color_hsv(col.h, col.s, max(col.v, 0.9))
		color_picker.visible = true
	if color_preview:
		color_preview.color = col
		color_preview.visible = true
	if is_instance_valid(btn_cromado):
		btn_cromado.visible = true
	if is_instance_valid(_fila_copiar_pegar):
		_fila_copiar_pegar.visible = true
		_actualizar_estilo_pegar_color()
	if btn_configurar:
		btn_configurar.visible = true
	if card_sliders:
		card_sliders.visible = false
	if slider_metallic and "grua_metallic_actual" in customizer_ref: slider_metallic.value = customizer_ref.grua_metallic_actual
	if slider_roughness and "grua_roughness_actual" in customizer_ref: slider_roughness.value = customizer_ref.grua_roughness_actual
	if slider_specular and "grua_specular_actual" in customizer_ref: slider_specular.value = customizer_ref.grua_specular_actual
	_actualizar_estilo_btn_cromado()
	_update_labels()

func _refrescar_lista_objetos() -> void:
	if not vbox_objetos or not customizer_ref:
		return
		
	for child in vbox_objetos.get_children():
		vbox_objetos.remove_child(child)
		child.queue_free()
		
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font = load(font_path) if ResourceLoader.exists(font_path) else null
	
	if customizer_ref.meshes_detectados.size() == 0:
		customizer_ref.detectar_meshes_personalizables()

	# Botón destacado para pintar toda la carrocería en un toque
	var btn_todo := Button.new()
	btn_todo.text = "PINTAR TODA LA CARROCERIA"
	btn_todo.focus_mode = Control.FOCUS_NONE
	btn_todo.custom_minimum_size = Vector2(0, 76)
	btn_todo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font: btn_todo.add_theme_font_override("font", font)
	btn_todo.add_theme_font_size_override("font_size", 26)
	var sb_todo := StyleBoxFlat.new()
	sb_todo.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb_todo.set("corner_radius_" + side, 12)
	var sb_todo_h := sb_todo.duplicate() as StyleBoxFlat
	sb_todo_h.bg_color = Color(0.95, 0.76, 0.35, 1.0)
	btn_todo.add_theme_stylebox_override("normal", sb_todo)
	btn_todo.add_theme_stylebox_override("hover", sb_todo_h)
	btn_todo.add_theme_stylebox_override("pressed", sb_todo)
	btn_todo.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	btn_todo.pressed.connect(_abrir_pintura_general_completa)
	vbox_objetos.add_child(btn_todo)

	# Controles dedicados para pintar la grúa trasera independiente o sincronizada con la cabina
	if customizer_ref.has_method("tiene_grua_atlas") and bool(customizer_ref.call("tiene_grua_atlas")):
		var fila_grua := HBoxContainer.new()
		fila_grua.add_theme_constant_override("separation", 10)
		vbox_objetos.add_child(fila_grua)

		var btn_grua := Button.new()
		btn_grua.text = "GRUA TRASERA (INDEP.)"
		btn_grua.focus_mode = Control.FOCUS_NONE
		btn_grua.custom_minimum_size = Vector2(0, 64)
		btn_grua.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if font: btn_grua.add_theme_font_override("font", font)
		btn_grua.add_theme_font_size_override("font_size", 20)
		var sb_g := StyleBoxFlat.new()
		sb_g.bg_color = Color(0.09, 0.10, 0.12, 0.92)
		sb_g.set_border_width_all(1)
		sb_g.border_color = Color(0.88, 0.68, 0.28, 0.85)
		sb_g.set_corner_radius_all(10)
		btn_grua.add_theme_stylebox_override("normal", sb_g)
		btn_grua.add_theme_stylebox_override("hover", sb_g)
		btn_grua.add_theme_stylebox_override("pressed", sb_g)
		btn_grua.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 0.98))
		btn_grua.pressed.connect(_abrir_pintura_grua_trasera)
		fila_grua.add_child(btn_grua)

		var es_indep: bool = bool(customizer_ref.get("grua_color_independiente"))
		if es_indep:
			var btn_sync := Button.new()
			btn_sync.text = "UNIR CABINA"
			btn_sync.focus_mode = Control.FOCUS_NONE
			btn_sync.custom_minimum_size = Vector2(180, 64)
			if font: btn_sync.add_theme_font_override("font", font)
			btn_sync.add_theme_font_size_override("font_size", 18)
			var sb_s := StyleBoxFlat.new()
			sb_s.bg_color = Color(0.14, 0.16, 0.20, 0.92)
			sb_s.set_border_width_all(1)
			sb_s.border_color = Color(0.78, 0.81, 0.85, 0.30)
			sb_s.set_corner_radius_all(10)
			btn_sync.add_theme_stylebox_override("normal", sb_s)
			btn_sync.add_theme_stylebox_override("hover", sb_s)
			btn_sync.add_theme_stylebox_override("pressed", sb_s)
			btn_sync.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
			btn_sync.pressed.connect(func():
				customizer_ref.call("set_grua_color_independiente", false)
				_refrescar_lista_objetos()
			)
			fila_grua.add_child(btn_sync)

	var grupos: Array = [[], [], [], []]
	for mesh in customizer_ref.meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		var label_limpio := _formatear_nombre_pieza(mesh.name)
		var cat_idx := _clasificar_pieza(label_limpio)
		grupos[cat_idx].append({"mesh": mesh, "label": label_limpio})

	var titulos := ["CARROCERIA Y CABINA", "EXTERIOR Y PARACHOQUES", "SISTEMA DE GRUA", "ACCESORIOS Y DETALLES"]
	for g_idx in range(4):
		var items: Array = grupos[g_idx]
		if items.is_empty():
			continue
		items.sort_custom(func(a, b): return a["label"] < b["label"])

		var hdr := Label.new()
		hdr.text = titulos[g_idx]
		if font: hdr.add_theme_font_override("font", font)
		hdr.add_theme_font_size_override("font_size", 18)
		hdr.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.9))
		vbox_objetos.add_child(hdr)

		for item in items:
			var mesh: MeshInstance3D = item["mesh"]
			var btn = Button.new()
			btn.text = item["label"]
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(0, 68)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if font: btn.add_theme_font_override("font", font)
			btn.add_theme_font_size_override("font_size", 24)
			
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.09, 0.10, 0.12, 0.90)
			sb.border_width_left = 3
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(0.78, 0.81, 0.85, 0.22)
			for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
				sb.set("corner_radius_" + side, 12)
			sb.content_margin_left = 20
			sb.shadow_size = 4
			sb.shadow_color = Color(0, 0, 0, 0.35)
			
			var sb_h = sb.duplicate()
			sb_h.bg_color = Color(0.13, 0.15, 0.18, 0.95)
			sb_h.border_color = Color(0.88, 0.68, 0.28, 0.92)
			
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb_h)
			btn.add_theme_stylebox_override("pressed", sb)
			
			btn.pressed.connect(func(): _on_objeto_seleccionado(mesh))
			vbox_objetos.add_child(btn)

func _on_objeto_seleccionado(mesh: MeshInstance3D) -> void:
	if not is_instance_valid(mesh) or not customizer_ref:
		return
		
	_reproducir_sonido_seleccion()
	mesh_seleccionado_actual = mesh
		
	customizer_ref.activar_xray_para_mesh(mesh)
	_enfocar_camara_en_mesh(mesh)
	_mostrar_view_b()
	_refrescar_materiales_objeto()


func _enfocar_camara_en_mesh(mesh: MeshInstance3D) -> void:
	if not is_instance_valid(mesh) or not taller_ref or not taller_ref.has_method("enfocar_nodo"):
		return
	var centro_mundo: Vector3 = mesh.global_position
	var dist: float = 2.6
	if mesh.mesh:
		var aabb: AABB = mesh.global_transform * mesh.mesh.get_aabb()
		centro_mundo = aabb.get_center()
		dist = clampf(aabb.size.length() * 1.05, 1.15, 3.2)
	var yaw: float = -45.0
	var vehiculo: Node3D = customizer_ref.get_parent() as Node3D if customizer_ref else null
	if is_instance_valid(vehiculo):
		var rel: Vector3 = centro_mundo - vehiculo.global_position
		if absf(rel.z) >= absf(rel.x) and absf(rel.z) > 0.35:
			yaw = 20.0 if rel.z > 0.0 else 160.0
		elif absf(rel.x) > 0.35:
			yaw = 85.0 if rel.x > 0.0 else -85.0
	var offset: Vector3 = centro_mundo - mesh.global_position
	taller_ref.call("enfocar_nodo", mesh, dist, yaw, -14.0, offset)

func _on_volver_objetos_pressed() -> void:
	if customizer_ref:
		customizer_ref.desactivar_xray()
	if taller_ref and taller_ref.has_method("enfocar_carroceria"):
		taller_ref.call("enfocar_carroceria")
		
	mesh_seleccionado_actual = null
	index_material_seleccionado = -1
	_editando_pieza_universal = false
	
	_mostrar_view_a()

func _mostrar_view_a() -> void:
	if btn_volver_objetos: btn_volver_objetos.visible = false
	if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
	if container_materiales_objeto: container_materiales_objeto.visible = false
	if color_picker: color_picker.visible = false
	if color_preview: color_preview.visible = false
	if is_instance_valid(btn_cromado): btn_cromado.visible = false
	if is_instance_valid(_fila_copiar_pegar): _fila_copiar_pegar.visible = false
	if btn_configurar: btn_configurar.visible = false
	if card_sliders: card_sliders.visible = false
	if scroll_objetos: scroll_objetos.visible = true

func _mostrar_view_b() -> void:
	if scroll_objetos: scroll_objetos.visible = false
	if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
	if btn_volver_objetos: btn_volver_objetos.visible = true
	if container_materiales_objeto: container_materiales_objeto.visible = true
	if color_picker: color_picker.visible = true
	if color_preview: color_preview.visible = true
	if is_instance_valid(btn_cromado): btn_cromado.visible = true
	if is_instance_valid(_fila_copiar_pegar):
		_fila_copiar_pegar.visible = true
		_actualizar_estilo_pegar_color()
	if btn_configurar: btn_configurar.visible = true
	if card_sliders: card_sliders.visible = false


func _on_copiar_color_pressed() -> void:
	_reproducir_sonido_seleccion()
	_color_copiado = color_seleccionado
	_metallic_copiado = slider_metallic.value if slider_metallic else 0.0
	_roughness_copiado = slider_roughness.value if slider_roughness else 0.5
	_specular_copiado = slider_specular.value if slider_specular else 0.5
	_tiene_color_copiado = true
	if is_instance_valid(_btn_copiar_color):
		_btn_copiar_color.text = "COPIADO"
		get_tree().create_timer(1.1).timeout.connect(func():
			if is_instance_valid(_btn_copiar_color):
				_btn_copiar_color.text = "COPIAR COLOR"
		)
	_actualizar_estilo_pegar_color()


func _on_pegar_color_pressed() -> void:
	if not _tiene_color_copiado:
		return
	_reproducir_sonido_seleccion()
	color_seleccionado = _color_copiado
	if color_picker:
		color_picker.set_color_hsv(_color_copiado.h, _color_copiado.s, _color_copiado.v)
	if color_preview:
		color_preview.color = _color_copiado
	if slider_metallic: slider_metallic.value = _metallic_copiado
	if slider_roughness: slider_roughness.value = _roughness_copiado
	if slider_specular: slider_specular.value = _specular_copiado
	_aplicar_cambios()


func _actualizar_estilo_pegar_color() -> void:
	if not is_instance_valid(_btn_pegar_color):
		return
	_btn_pegar_color.disabled = not _tiene_color_copiado
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 0.88) if _tiene_color_copiado else Color(0.06, 0.07, 0.08, 0.55)
	sb.border_color = _color_copiado if _tiene_color_copiado else Color(0.5, 0.5, 0.55, 0.25)
	sb.set_border_width_all(2 if _tiene_color_copiado else 1)
	sb.set_corner_radius_all(10)
	_btn_pegar_color.add_theme_stylebox_override("normal", sb)
	_btn_pegar_color.add_theme_stylebox_override("hover", sb)
	_btn_pegar_color.add_theme_stylebox_override("disabled", sb)
	_btn_pegar_color.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98) if _tiene_color_copiado else Color(0.5, 0.52, 0.56))


# ==============================================================================
# EDITOR DE VINILOS VECTORIALES (CAR PARKING STYLE)
# ==============================================================================
var _vinilos_vbox: VBoxContainer = null
var _vinilo_zona_actual: String = "LEFT"
var _vinilo_capa_sel: int = -1
var _vinilo_grid_formas: GridContainer = null
var _vinilo_flow_capas: HFlowContainer = null
var _vinilo_panel_controles: VBoxContainer = null
var _vinilo_btns_zona: Dictionary = {}
var _vinilo_txt_box: HBoxContainer = null
var _vinilo_txt_edit: LineEdit = null
var _vinilo_modo_gizmo: String = "MOVER"
var _vinilo_btns_modo: Dictionary = {}
var _vinilo_actualizando_ui: bool = false
var _vinilo_modo_espejo: bool = false
var _vinilo_btn_espejo: Button = null
var _vinilo_tray_formas: PanelContainer = null


func _construir_editor_vinilos() -> void:
	var skins_scroll := container_skins.get_parent() as ScrollContainer
	if not skins_scroll:
		return
	if is_instance_valid(_vinilos_vbox):
		_refrescar_capas_vinilos_ui()
		return

	container_skins.visible = false
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font: Font = load(font_path) if ResourceLoader.exists(font_path) else null

	_vinilos_vbox = VBoxContainer.new()
	_vinilos_vbox.name = "VinilosEditorVBox"
	_vinilos_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vinilos_vbox.add_theme_constant_override("separation", 14)
	skins_scroll.add_child(_vinilos_vbox)

	# 1. Selector de zona
	var card_zona := _crear_tarjeta_seccion("ZONA DEL VEHICULO", _vinilos_vbox)
	var flow_z := HFlowContainer.new()
	flow_z.alignment = FlowContainer.ALIGNMENT_CENTER
	flow_z.add_theme_constant_override("h_separation", 8)
	flow_z.add_theme_constant_override("v_separation", 8)
	card_zona.add_child(flow_z)

	var zonas := [
		{"id": "LEFT", "lbl": "LADO IZQ"},
		{"id": "RIGHT", "lbl": "LADO DER"},
		{"id": "TOP", "lbl": "TECHO / CAPO"},
		{"id": "FRONT", "lbl": "FRENTE"},
		{"id": "REAR", "lbl": "ATRAS"},
	]
	_vinilo_btns_zona.clear()
	for z in zonas:
		var bz := Button.new()
		bz.text = str(z["lbl"])
		bz.focus_mode = Control.FOCUS_NONE
		bz.custom_minimum_size = Vector2(155, 56)
		if font: bz.add_theme_font_override("font", font)
		bz.add_theme_font_size_override("font_size", 20)
		var zid := str(z["id"])
		bz.pressed.connect(func(): _seleccionar_zona_vinilo(zid))
		flow_z.add_child(bz)
		_vinilo_btns_zona[zid] = bz

	# 2. Capas y agregar vector
	var card_capas := _crear_tarjeta_seccion("CAPAS VECTORIALES", _vinilos_vbox)
	var row_acc := HBoxContainer.new()
	row_acc.add_theme_constant_override("separation", 8)
	card_capas.add_child(row_acc)

	var btn_add := _crear_btn_vinilo("+ AGREGAR", font, Color(0.88, 0.68, 0.28, 0.92), Color(0.06, 0.07, 0.08))
	btn_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_add.pressed.connect(func():
		if is_instance_valid(_vinilo_tray_formas):
			_vinilo_tray_formas.visible = not _vinilo_tray_formas.visible
	)
	row_acc.add_child(btn_add)

	var btn_dup := _crear_btn_vinilo("DUPLICAR", font, Color(0.08, 0.09, 0.11, 0.78), Color(0.92, 0.94, 0.96))
	btn_dup.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and customizer_ref.has_method("duplicar_capa_vinilo"):
			_vinilo_capa_sel = customizer_ref.call("duplicar_capa_vinilo", _vinilo_capa_sel)
			_refrescar_capas_vinilos_ui()
	)
	row_acc.add_child(btn_dup)

	var btn_del := _crear_btn_vinilo("BORRAR", font, Color(0.78, 0.28, 0.26, 0.92), Color(0.95, 0.96, 0.98))
	btn_del.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and customizer_ref.has_method("eliminar_capa_vinilo"):
			customizer_ref.call("eliminar_capa_vinilo", _vinilo_capa_sel)
			_vinilo_capa_sel = mini(_vinilo_capa_sel, customizer_ref.vinyl_layers.size() - 1)
			_refrescar_capas_vinilos_ui()
	)
	row_acc.add_child(btn_del)

	var row_esp := HBoxContainer.new()
	row_esp.add_theme_constant_override("separation", 10)
	card_capas.add_child(row_esp)

	_vinilo_btn_espejo = _crear_btn_vinilo("MODO ESPEJO: OFF", font, Color(0.08, 0.09, 0.11, 0.78), Color(0.92, 0.94, 0.96))
	_vinilo_btn_espejo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vinilo_btn_espejo.pressed.connect(func():
		_vinilo_modo_espejo = not _vinilo_modo_espejo
		if customizer_ref and customizer_ref.has_method("set_modo_espejo_vinilo"):
			customizer_ref.call("set_modo_espejo_vinilo", _vinilo_modo_espejo)
		_actualizar_estilo_btn_espejo()
	)
	row_esp.add_child(_vinilo_btn_espejo)
	_actualizar_estilo_btn_espejo()

	var btn_dup_esp := _crear_btn_vinilo("DUPLICAR ESPEJO", font, Color(0.08, 0.09, 0.11, 0.78), Color(0.92, 0.94, 0.96))
	btn_dup_esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_dup_esp.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and customizer_ref.has_method("duplicar_espejo_capa_vinilo"):
			_vinilo_capa_sel = customizer_ref.call("duplicar_espejo_capa_vinilo", _vinilo_capa_sel)
			_refrescar_capas_vinilos_ui()
	)
	row_esp.add_child(btn_dup_esp)

	# Bandeja glassmorfica para previews vectoriales (sin texto)
	_vinilo_tray_formas = PanelContainer.new()
	_vinilo_tray_formas.visible = false
	var sb_tray := StyleBoxFlat.new()
	sb_tray.bg_color = Color(0.05, 0.06, 0.08, 0.90)
	sb_tray.border_color = Color(0.78, 0.81, 0.85, 0.20)
	sb_tray.set_border_width_all(1)
	sb_tray.set_corner_radius_all(12)
	sb_tray.set_content_margin_all(12)
	_vinilo_tray_formas.add_theme_stylebox_override("panel", sb_tray)
	card_capas.add_child(_vinilo_tray_formas)

	_vinilo_grid_formas = GridContainer.new()
	_vinilo_grid_formas.columns = 4
	_vinilo_grid_formas.add_theme_constant_override("h_separation", 10)
	_vinilo_grid_formas.add_theme_constant_override("v_separation", 10)
	_vinilo_tray_formas.add_child(_vinilo_grid_formas)

	var atlas_prev_tex: Texture2D = null
	if customizer_ref and customizer_ref.has_method("obtener_atlas_vinilos_preview"):
		atlas_prev_tex = customizer_ref.call("obtener_atlas_vinilos_preview")

	var script_ren := load("res://codigo/sistemas/taller/vinyl_atlas_renderer.gd")
	var shapes_list: Array = script_ren.SHAPES if script_ren else []
	for sh in shapes_list:
		var bs := _crear_btn_vinilo("", font, Color(0.09, 0.10, 0.12, 0.90), Color(0.95, 0.96, 0.98))
		bs.custom_minimum_size = Vector2(82, 82)
		bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bs.tooltip_text = str(sh["label"])
		var cell_idx := int(sh.get("cell", 0))
		if atlas_prev_tex:
			var at := AtlasTexture.new()
			at.atlas = atlas_prev_tex
			at.region = Rect2((cell_idx % 4) * 256.0, (cell_idx / 4) * 256.0, 256.0, 256.0)
			var icon_rect := TextureRect.new()
			icon_rect.texture = at
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.modulate = Color(0.95, 0.96, 0.98, 0.96)
			icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon_rect.offset_left = 12
			icon_rect.offset_top = 12
			icon_rect.offset_right = -12
			icon_rect.offset_bottom = -12
			bs.add_child(icon_rect)
		var sh_id := str(sh["id"])
		bs.pressed.connect(func():
			if customizer_ref and customizer_ref.has_method("agregar_capa_vinilo"):
				_vinilo_capa_sel = customizer_ref.call("agregar_capa_vinilo", sh_id, _vinilo_zona_actual, Color(0.88, 0.68, 0.28, 1.0), "01")
				_vinilo_tray_formas.visible = false
				_refrescar_capas_vinilos_ui()
		)
		_vinilo_grid_formas.add_child(bs)

	_vinilo_flow_capas = HFlowContainer.new()
	_vinilo_flow_capas.alignment = FlowContainer.ALIGNMENT_CENTER
	_vinilo_flow_capas.add_theme_constant_override("h_separation", 8)
	_vinilo_flow_capas.add_theme_constant_override("v_separation", 8)
	card_capas.add_child(_vinilo_flow_capas)

	var row_ord := HBoxContainer.new()
	row_ord.add_theme_constant_override("separation", 8)
	card_capas.add_child(row_ord)
	var btn_up := _crear_btn_vinilo("SUBIR CAPA", font, Color(0.08, 0.09, 0.11, 0.88), Color(0.92, 0.94, 0.96))
	btn_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_up.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and customizer_ref.has_method("mover_orden_capa_vinilo"):
			_vinilo_capa_sel = customizer_ref.call("mover_orden_capa_vinilo", _vinilo_capa_sel, 1)
			_refrescar_capas_vinilos_ui()
	)
	row_ord.add_child(btn_up)
	var btn_dn := _crear_btn_vinilo("BAJAR CAPA", font, Color(0.08, 0.09, 0.11, 0.88), Color(0.92, 0.94, 0.96))
	btn_dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_dn.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and customizer_ref.has_method("mover_orden_capa_vinilo"):
			_vinilo_capa_sel = customizer_ref.call("mover_orden_capa_vinilo", _vinilo_capa_sel, -1)
			_refrescar_capas_vinilos_ui()
	)
	row_ord.add_child(btn_dn)

	# 3. Controles de transformacion y color de la capa seleccionada
	_vinilo_panel_controles = _crear_tarjeta_seccion("AJUSTE DE CAPA", _vinilos_vbox)
	_vinilo_panel_controles.visible = false

	_vinilo_txt_box = HBoxContainer.new()
	_vinilo_txt_box.visible = false
	_vinilo_panel_controles.add_child(_vinilo_txt_box)
	_vinilo_txt_edit = LineEdit.new()
	_vinilo_txt_edit.placeholder_text = "NUMERO O TEXTO (EJ: 01)"
	_vinilo_txt_edit.max_length = 8
	_vinilo_txt_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vinilo_txt_edit.custom_minimum_size = Vector2(0, 52)
	if font: _vinilo_txt_edit.add_theme_font_override("font", font)
	_vinilo_txt_edit.add_theme_font_size_override("font_size", 22)
	var sb_edit := StyleBoxFlat.new()
	sb_edit.bg_color = Color(0.06, 0.07, 0.09, 0.92)
	sb_edit.border_color = Color(0.88, 0.68, 0.28, 0.45)
	sb_edit.set_border_width_all(1)
	sb_edit.set_corner_radius_all(10)
	sb_edit.set_content_margin_all(10)
	_vinilo_txt_edit.add_theme_stylebox_override("normal", sb_edit)
	_vinilo_txt_edit.add_theme_stylebox_override("focus", sb_edit)
	_vinilo_txt_edit.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	_vinilo_txt_edit.text_changed.connect(func(nt: String):
		if not _vinilo_actualizando_ui and customizer_ref and _vinilo_capa_sel >= 0:
			customizer_ref.call("actualizar_capa_vinilo", _vinilo_capa_sel, {"text": nt.to_upper()})
	)
	_vinilo_txt_box.add_child(_vinilo_txt_edit)

	# Colores rapidos
	var flow_col := HFlowContainer.new()
	flow_col.alignment = FlowContainer.ALIGNMENT_CENTER
	flow_col.add_theme_constant_override("h_separation", 8)
	flow_col.add_theme_constant_override("v_separation", 8)
	_vinilo_panel_controles.add_child(flow_col)
	var paleta := [
		Color(0.96, 0.97, 0.98), Color(0.06, 0.07, 0.08),
		Color(0.85, 0.16, 0.16), Color(0.88, 0.68, 0.28),
		Color(0.16, 0.45, 0.92), Color(0.18, 0.78, 0.42),
		Color(0.12, 0.82, 0.88), Color(0.75, 0.25, 0.88),
	]
	for pc in paleta:
		var bc := Button.new()
		bc.custom_minimum_size = Vector2(56, 52)
		bc.focus_mode = Control.FOCUS_NONE
		var sbc := StyleBoxFlat.new()
		sbc.bg_color = pc
		sbc.border_color = Color(0.9, 0.92, 0.95, 0.6)
		sbc.set_border_width_all(2)
		sbc.set_corner_radius_all(8)
		bc.add_theme_stylebox_override("normal", sbc)
		bc.add_theme_stylebox_override("hover", sbc)
		var col_cap: Color = pc
		bc.pressed.connect(func():
			if customizer_ref and _vinilo_capa_sel >= 0:
				customizer_ref.call("actualizar_capa_vinilo", _vinilo_capa_sel, {"color": col_cap.to_html(false)})
				_refrescar_capas_vinilos_ui()
		)
		flow_col.add_child(bc)

	var btn_color_cop := _crear_btn_vinilo("PEGAR COLOR", font, Color(0.08, 0.09, 0.11, 0.88), Color(0.88, 0.68, 0.28))
	btn_color_cop.pressed.connect(func():
		if _tiene_color_copiado and customizer_ref and _vinilo_capa_sel >= 0:
			customizer_ref.call("actualizar_capa_vinilo", _vinilo_capa_sel, {"color": _color_copiado.to_html(false)})
			_refrescar_capas_vinilos_ui()
	)
	flow_col.add_child(btn_color_cop)

	var lbl_gizmo := Label.new()
	lbl_gizmo.text = "MODO DEL GIZMO 3D"
	if font: lbl_gizmo.add_theme_font_override("font", font)
	lbl_gizmo.add_theme_font_size_override("font_size", 18)
	lbl_gizmo.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	_vinilo_panel_controles.add_child(lbl_gizmo)

	var row_modos := HBoxContainer.new()
	row_modos.add_theme_constant_override("separation", 10)
	_vinilo_panel_controles.add_child(row_modos)
	_vinilo_btns_modo.clear()
	for md in ["MOVER", "ROTAR", "ESCALAR"]:
		var bm := _crear_btn_vinilo(md, font, Color(0.08, 0.09, 0.11, 0.88), Color(0.92, 0.94, 0.96))
		bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var md_cap: String = str(md)
		bm.pressed.connect(func(): _seleccionar_modo_gizmo_vinilo(md_cap))
		row_modos.add_child(bm)
		_vinilo_btns_modo[md] = bm
	_seleccionar_modo_gizmo_vinilo(_vinilo_modo_gizmo)

	var btn_flip := _crear_btn_vinilo("VOLTEAR", font, Color(0.08, 0.09, 0.11, 0.88), Color(0.92, 0.94, 0.96))
	btn_flip.pressed.connect(func():
		if customizer_ref and _vinilo_capa_sel >= 0 and _vinilo_capa_sel < customizer_ref.vinyl_layers.size():
			var cur := bool(customizer_ref.vinyl_layers[_vinilo_capa_sel].get("flip_h", false))
			customizer_ref.call("actualizar_capa_vinilo", _vinilo_capa_sel, {"flip_h": not cur})
	)
	_vinilo_panel_controles.add_child(btn_flip)

	_seleccionar_zona_vinilo("LEFT")
	_refrescar_capas_vinilos_ui()


func _aplicar_estilo_glass_btn_vinilo(b: Button, bg: Color, border: Color, fg: Color, radius: int = 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.shadow_size = 5
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_offset = Vector2(0, 2)
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.border_color = Color(0.88, 0.68, 0.28, 0.85)
	var sb_press := sb.duplicate() as StyleBoxFlat
	sb_press.bg_color = bg.lightened(0.08)
	sb_press.border_color = Color(0.88, 0.68, 0.28, 0.98)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_press)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)


func _actualizar_estilo_btn_espejo() -> void:
	if not is_instance_valid(_vinilo_btn_espejo):
		return
	_vinilo_btn_espejo.text = "MODO ESPEJO: ON" if _vinilo_modo_espejo else "MODO ESPEJO: OFF"
	_aplicar_estilo_glass_btn_vinilo(
		_vinilo_btn_espejo,
		Color(0.88, 0.68, 0.28, 0.92) if _vinilo_modo_espejo else Color(0.08, 0.09, 0.11, 0.78),
		Color(0.88, 0.68, 0.28, 0.98) if _vinilo_modo_espejo else Color(0.78, 0.81, 0.85, 0.24),
		Color(0.05, 0.06, 0.08) if _vinilo_modo_espejo else Color(0.92, 0.94, 0.96)
	)


func _seleccionar_modo_gizmo_vinilo(modo: String) -> void:
	_vinilo_modo_gizmo = modo
	if customizer_ref and customizer_ref.has_method("set_modo_gizmo_vinilo"):
		customizer_ref.call("set_modo_gizmo_vinilo", modo)
	for k in _vinilo_btns_modo.keys():
		var b := _vinilo_btns_modo[k] as Button
		if not b: continue
		var activo: bool = (str(k) == modo)
		_aplicar_estilo_glass_btn_vinilo(
			b,
			Color(0.88, 0.68, 0.28, 0.92) if activo else Color(0.08, 0.09, 0.11, 0.78),
			Color(0.88, 0.68, 0.28, 0.96) if activo else Color(0.78, 0.81, 0.85, 0.22),
			Color(0.05, 0.06, 0.08) if activo else Color(0.90, 0.92, 0.95)
		)


func _crear_btn_vinilo(txt: String, font: Font, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(130, 58)
	if font: b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 22)
	_aplicar_estilo_glass_btn_vinilo(b, bg, Color(0.78, 0.81, 0.85, 0.24), fg)
	return b


func _seleccionar_zona_vinilo(zid: String) -> void:
	_vinilo_zona_actual = zid
	for k in _vinilo_btns_zona.keys():
		var b := _vinilo_btns_zona[k] as Button
		if not b: continue
		var activo: bool = (str(k) == zid)
		_aplicar_estilo_glass_btn_vinilo(
			b,
			Color(0.88, 0.68, 0.28, 0.92) if activo else Color(0.08, 0.09, 0.11, 0.78),
			Color(0.88, 0.68, 0.28, 0.96) if activo else Color(0.78, 0.81, 0.85, 0.22),
			Color(0.05, 0.06, 0.08) if activo else Color(0.88, 0.90, 0.94)
		)

	if taller_ref:
		if zid == "LEFT" and taller_ref.has_method("enfocar_lateral"):
			taller_ref.call("enfocar_lateral")
			if "target_yaw" in taller_ref: taller_ref.target_yaw = 90.0
		elif zid == "RIGHT" and taller_ref.has_method("enfocar_lateral"):
			taller_ref.call("enfocar_lateral")
			if "target_yaw" in taller_ref: taller_ref.target_yaw = -90.0
		elif zid == "FRONT" and taller_ref.has_method("enfocar_frontal"):
			taller_ref.call("enfocar_frontal")
		elif zid == "REAR" and taller_ref.has_method("enfocar_trasera"):
			taller_ref.call("enfocar_trasera")
		elif zid == "TOP" and taller_ref.has_method("enfocar_carroceria"):
			taller_ref.call("enfocar_carroceria")
			if "target_pitch" in taller_ref: taller_ref.target_pitch = -42.0


func _refrescar_capas_vinilos_ui() -> void:
	if not is_instance_valid(_vinilo_flow_capas) or not customizer_ref:
		return
	for c in _vinilo_flow_capas.get_children():
		c.queue_free()
	var capas: Array = customizer_ref.vinyl_layers if "vinyl_layers" in customizer_ref else []
	if capas.is_empty():
		_vinilo_capa_sel = -1
		if is_instance_valid(_vinilo_panel_controles):
			_vinilo_panel_controles.visible = false
		if customizer_ref.has_method("ocultar_gizmo_vinilo"):
			customizer_ref.call("ocultar_gizmo_vinilo")
		return
	if _vinilo_capa_sel < 0 or _vinilo_capa_sel >= capas.size():
		_vinilo_capa_sel = capas.size() - 1
	if customizer_ref.has_method("mostrar_gizmo_vinilo"):
		customizer_ref.call("mostrar_gizmo_vinilo", _vinilo_capa_sel)

	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font: Font = load(font_path) if ResourceLoader.exists(font_path) else null
	for i in range(capas.size()):
		var capa: Dictionary = capas[i]
		var col := Color.html(str(capa.get("color", "e0ad47")))
		var b := Button.new()
		b.text = str(i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(68, 58)
		if font: b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 24)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.25) if i == _vinilo_capa_sel else Color(0.08, 0.09, 0.11, 0.88)
		sb.border_color = col
		sb.set_border_width_all(3 if i == _vinilo_capa_sel else 2)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		var idx_cap := i
		b.pressed.connect(func():
			_vinilo_capa_sel = idx_cap
			_seleccionar_zona_vinilo(str(capas[idx_cap].get("zone", "LEFT")))
			_refrescar_capas_vinilos_ui()
		)
		_vinilo_flow_capas.add_child(b)

	if is_instance_valid(_vinilo_panel_controles):
		_vinilo_panel_controles.visible = true
		var sel: Dictionary = capas[_vinilo_capa_sel]
		_vinilo_actualizando_ui = true
		if is_instance_valid(_vinilo_txt_box):
			var es_txt := str(sel.get("shape", "")) == "TEXTO"
			_vinilo_txt_box.visible = es_txt
			if es_txt and is_instance_valid(_vinilo_txt_edit):
				_vinilo_txt_edit.text = str(sel.get("text", "01"))
		_vinilo_actualizando_ui = false

func _refrescar_materiales_objeto() -> void:
	if not container_materiales_objeto or not is_instance_valid(mesh_seleccionado_actual) or not customizer_ref:
		return
		
	for child in container_materiales_objeto.get_children():
		container_materiales_objeto.remove_child(child)
		child.queue_free()
		
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font = load(font_path) if ResourceLoader.exists(font_path) else null
	
	materiales_mesh_seleccionado = customizer_ref.obtener_materiales_de_mesh(mesh_seleccionado_actual)

	var flow := HFlowContainer.new()
	flow.name = "FlowNumsMateriales"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	container_materiales_objeto.add_child(flow)

	for i in range(materiales_mesh_seleccionado.size()):
		var entry = materiales_mesh_seleccionado[i]
		var mat = entry["material"]
		var col = Color.WHITE
		if customizer_ref and customizer_ref.has_method("_leer_color_material"):
			var info: Dictionary = customizer_ref._leer_color_material(mat)
			if not info.is_empty():
				col = info["color"]
		elif mat is StandardMaterial3D:
			col = mat.albedo_color
		elif mat is ShaderMaterial:
			for param in ["albedo", "paint_color", "albedo_color", "base_color", "color"]:
				var c = mat.get_shader_parameter(param)
				if c != null:
					col = c
					break

		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(68, 58)

		var sb_r = StyleBoxFlat.new()
		sb_r.bg_color = Color(0.08, 0.09, 0.12, 0.88)
		sb_r.set_border_width_all(2)
		sb_r.border_color = Color(0.78, 0.81, 0.85, 0.25)
		sb_r.set_corner_radius_all(10)
		card.add_theme_stylebox_override("panel", sb_r)

		var vb_num = VBoxContainer.new()
		vb_num.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_num.add_theme_constant_override("separation", 4)
		vb_num.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(vb_num)

		var lbl = Label.new()
		lbl.text = str(i + 1)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if font: lbl.add_theme_font_override("font", font)
		lbl.add_theme_font_size_override("font_size", 24)
		vb_num.add_child(lbl)

		var swatch_border = PanelContainer.new()
		swatch_border.custom_minimum_size = Vector2(40, 8)
		swatch_border.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var sb_sw = StyleBoxFlat.new()
		sb_sw.bg_color = col
		sb_sw.set_corner_radius_all(4)
		swatch_border.add_theme_stylebox_override("panel", sb_sw)
		swatch_border.name = "SwatchBorder"
		vb_num.add_child(swatch_border)

		var invisible_btn = Button.new()
		invisible_btn.focus_mode = Control.FOCUS_NONE
		invisible_btn.flat = true
		invisible_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		invisible_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		card.add_child(invisible_btn)

		var index = i
		invisible_btn.pressed.connect(func(): _seleccionar_material_slot_objeto(index))
		flow.add_child(card)
		
	if materiales_mesh_seleccionado.size() > 0:
		_seleccionar_material_slot_objeto(0)

func _seleccionar_material_slot_objeto(index: int) -> void:
	index_material_seleccionado = index
	if index < 0 or index >= materiales_mesh_seleccionado.size():
		return
		
	_reproducir_sonido_seleccion()

	var flow := container_materiales_objeto.get_node_or_null("FlowNumsMateriales")
	var lista_cards: Array = flow.get_children() if flow else container_materiales_objeto.get_children()
	for i in range(lista_cards.size()):
		var card = lista_cards[i] as PanelContainer
		if not card: continue
		var sb = card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		if i == index:
			sb.bg_color = Color(0.88, 0.68, 0.28, 0.22)
			sb.set_border_width_all(2)
			sb.border_color = Color(0.88, 0.68, 0.28, 1.0)
		else:
			sb.bg_color = Color(0.08, 0.09, 0.12, 0.88)
			sb.set_border_width_all(2)
			sb.border_color = Color(0.78, 0.81, 0.85, 0.25)
		card.add_theme_stylebox_override("panel", sb)
		
	var entry = materiales_mesh_seleccionado[index]
	var mat = entry["material"]
	
	var col = Color.WHITE
	var met = 0.0
	var rough = 0.5
	var spec = 0.5
	
	if customizer_ref and customizer_ref.has_method("_leer_color_material"):
		var info: Dictionary = customizer_ref._leer_color_material(mat)
		if not info.is_empty():
			col = info["color"]
			met = info["metallic"]
			rough = info["roughness"]
			spec = info["specular"]
	elif mat is StandardMaterial3D:
		col = mat.albedo_color
		met = mat.metallic
		rough = mat.roughness
		spec = mat.metallic_specular
	elif mat is ShaderMaterial:
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color"]:
			var c = mat.get_shader_parameter(param)
			if c != null:
				col = c
				break
		var m = mat.get_shader_parameter("metallic")
		if m != null: met = m
		var r = mat.get_shader_parameter("roughness")
		if r != null: rough = r
		
	color_seleccionado = col
	if color_picker:
		color_picker.set_color_hsv(col.h, col.s, col.v)
		color_picker.visible = true
		
	if color_preview:
		color_preview.color = col
		color_preview.visible = true
		
	if is_instance_valid(btn_cromado):
		btn_cromado.visible = true
	if is_instance_valid(_fila_copiar_pegar):
		_fila_copiar_pegar.visible = true
		_actualizar_estilo_pegar_color()
	if btn_configurar:
		btn_configurar.visible = true
		
	if card_sliders:
		card_sliders.visible = false
	if btn_configurar:
		btn_configurar.text = "CONFIGURAR MATERIAL"
		btn_configurar.remove_theme_stylebox_override("normal")
		btn_configurar.add_theme_color_override("font_color", Color(0.95, 0.8, 0.0, 1.0))
		
	if slider_metallic: slider_metallic.value = met
	if slider_roughness: slider_roughness.value = rough
	if slider_specular: slider_specular.value = spec
	
	_actualizar_estilo_btn_cromado()
	_update_labels()

func _es_material_cromado_actual() -> bool:
	if customizer_ref and is_instance_valid(mesh_seleccionado_actual) and index_material_seleccionado >= 0 and index_material_seleccionado < materiales_mesh_seleccionado.size():
		var mat = materiales_mesh_seleccionado[index_material_seleccionado].get("material")
		if customizer_ref.has_method("es_material_cromado") and customizer_ref.es_material_cromado(mat):
			return true
	var met := slider_metallic.value if slider_metallic else 0.0
	var rough := slider_roughness.value if slider_roughness else 0.5
	return met >= 0.95 and rough <= 0.12

func _actualizar_estilo_btn_cromado() -> void:
	if not is_instance_valid(btn_cromado):
		return
	var activo := _es_material_cromado_actual()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.78, 0.84, 0.92, 0.25) if activo else Color(0.09, 0.10, 0.12, 0.90)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.95) if activo else Color(0.78, 0.81, 0.85, 0.35)
	sb.set_border_width_all(2 if activo else 1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.85, 0.90, 0.98, 0.22) if activo else Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.border_color = Color(0.95, 0.82, 0.45, 1.0)
	btn_cromado.add_theme_stylebox_override("normal", sb)
	btn_cromado.add_theme_stylebox_override("hover", sb_h)
	btn_cromado.add_theme_stylebox_override("pressed", sb)
	btn_cromado.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0) if activo else Color(0.86, 0.90, 0.95))
	btn_cromado.text = "CROMADO ACTIVO" if activo else "CROMADO"

func _on_cromado_pressed() -> void:
	_reproducir_sonido_seleccion()
	var ya_es_cromado := _es_material_cromado_actual()
	if customizer_ref and is_instance_valid(mesh_seleccionado_actual) and index_material_seleccionado >= 0 and index_material_seleccionado < materiales_mesh_seleccionado.size():
		var entry: Dictionary = materiales_mesh_seleccionado[index_material_seleccionado]
		var idx: int = int(entry.get("surface_idx", 0))
		if ya_es_cromado:
			var mat_std = customizer_ref.quitar_cromado_a_mesh_material(mesh_seleccionado_actual, idx, color_seleccionado, 0.25, 0.20, 0.50)
			if mat_std:
				entry["material"] = mat_std
			if slider_metallic: slider_metallic.value = 0.25
			if slider_roughness: slider_roughness.value = 0.20
			if slider_specular: slider_specular.value = 0.50
		else:
			var mat_cromo = customizer_ref.aplicar_cromado_a_mesh_material(mesh_seleccionado_actual, idx)
			if mat_cromo:
				entry["material"] = mat_cromo
			color_seleccionado = Color(0.92, 0.94, 0.97, 1.0)
			if color_picker:
				color_picker.set_color_hsv(color_seleccionado.h, color_seleccionado.s, color_seleccionado.v)
			if slider_metallic: slider_metallic.value = 1.0
			if slider_roughness: slider_roughness.value = 0.05
			if slider_specular: slider_specular.value = 0.95
		var flow_c := container_materiales_objeto.get_node_or_null("FlowNumsMateriales")
		var cont_c: Control = flow_c if flow_c else container_materiales_objeto
		if index_material_seleccionado >= 0 and index_material_seleccionado < cont_c.get_child_count():
			var card = cont_c.get_child(index_material_seleccionado) as PanelContainer
			if card:
				var swatch_border = card.find_child("SwatchBorder", true, false) as PanelContainer
				if swatch_border:
					var sb = swatch_border.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
					if sb:
						sb.bg_color = color_seleccionado
						swatch_border.add_theme_stylebox_override("panel", sb)
		_update_labels()
	else:
		if ya_es_cromado:
			if slider_metallic: slider_metallic.value = 0.25
			if slider_roughness: slider_roughness.value = 0.20
			if slider_specular: slider_specular.value = 0.50
		else:
			color_seleccionado = Color(0.92, 0.94, 0.97, 1.0)
			if color_picker:
				color_picker.set_color_hsv(color_seleccionado.h, color_seleccionado.s, color_seleccionado.v)
			if slider_metallic: slider_metallic.value = 1.0
			if slider_roughness: slider_roughness.value = 0.05
			if slider_specular: slider_specular.value = 0.95
		_aplicar_cambios()
	_actualizar_estilo_btn_cromado()

func _reproducir_sonido_seleccion() -> void:
	var path := "res://recursos/sonidos_vehiculo/efectos/seleccion1.mp3"
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream and is_inside_tree():
			var player = AudioStreamPlayer.new()
			player.stream = stream
			player.bus = &"Master"
			add_child(player)
			player.play()
			player.finished.connect(func(): player.queue_free())

func _process(_delta: float) -> void:
	_actualizar_posiciones_hotspots_3d()
	if taller_ref and is_instance_valid(taller_ref) and not is_dragging_cam_slider:
		if slider_cam_zoom:
			slider_cam_zoom.value = taller_ref.target_distance
		if slider_cam_rot:
			var y_angle = fmod(taller_ref.target_yaw + 180.0, 360.0)
			if y_angle < 0:
				y_angle += 360.0
			slider_cam_rot.value = y_angle - 180.0
		if slider_cam_alt and taller_ref.vehiculo_dentro:
			slider_cam_alt.value = taller_ref.target_pivot_pos.y

# ═══════════════════════════════════════════════════════════════════════
# Métodos del Menú Principal de Categorías
# ═══════════════════════════════════════════════════════════════════════

func _inicializar_menu_categorias() -> void:
	if is_instance_valid(container_menu_categorias):
		_ir_a_menu_principal()
		return

	var panel_fondo = get_node_or_null("PanelFondo")
	if not panel_fondo:
		return
		
	var font_path := "res://recursos/fonts/Moderniz.otf"
	var font = load(font_path) if ResourceLoader.exists(font_path) else null
	
	# 1. Botón "VOLVER" principal
	btn_volver_menu_principal = Button.new()
	btn_volver_menu_principal.text = "VOLVER"
	btn_volver_menu_principal.focus_mode = Control.FOCUS_NONE
	btn_volver_menu_principal.custom_minimum_size = Vector2(250, 60)
	if font: btn_volver_menu_principal.add_theme_font_override("font", font)
	btn_volver_menu_principal.add_theme_font_size_override("font_size", 30)
	btn_volver_menu_principal.visible = false
	
	var sb_v = StyleBoxFlat.new()
	sb_v.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	for s in ["left", "top", "right", "bottom"]:
		sb_v.set("border_width_" + s, 1)
	sb_v.border_color = Color(0.78, 0.81, 0.85, 0.25)
	for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
		sb_v.set("corner_radius_" + side, 12)
	sb_v.shadow_size = 4
	sb_v.shadow_color = Color(0, 0, 0, 0.4)
		
	var sb_v_h = sb_v.duplicate() as StyleBoxFlat
	sb_v_h.bg_color = Color(0.12, 0.14, 0.17, 0.92)
	sb_v_h.border_color = Color(0.88, 0.68, 0.28, 0.92)
	
	btn_volver_menu_principal.add_theme_stylebox_override("normal", sb_v)
	btn_volver_menu_principal.add_theme_stylebox_override("hover", sb_v_h)
	btn_volver_menu_principal.pressed.connect(_on_volver_menu_principal_pressed)
	
	panel_fondo.add_child(btn_volver_menu_principal)
	
	# Copiar posición y anclajes exactos del contenedor HBoxContainer de guardar/cancelar, pero centrado y con un ancho premium balanceado
	var hbox_btns = get_node_or_null("PanelFondo/HBoxContainer")
	if hbox_btns:
		btn_volver_menu_principal.anchor_left = 0.5
		btn_volver_menu_principal.anchor_right = 0.5
		btn_volver_menu_principal.anchor_top = 1.0
		btn_volver_menu_principal.anchor_bottom = 1.0
		btn_volver_menu_principal.offset_left = -175
		btn_volver_menu_principal.offset_right = 175
		btn_volver_menu_principal.offset_top = -110
		btn_volver_menu_principal.offset_bottom = -50
		btn_volver_menu_principal.grow_horizontal = Control.GROW_DIRECTION_BOTH
		btn_volver_menu_principal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	
	# 2. Contenedor de categorías
	container_menu_categorias = VBoxContainer.new()
	container_menu_categorias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_menu_categorias.add_theme_constant_override("separation", 20)
	
	panel_fondo.add_child(container_menu_categorias)
	container_menu_categorias.anchor_left = 0.05
	container_menu_categorias.anchor_right = 0.95
	container_menu_categorias.anchor_top = 0.18
	container_menu_categorias.anchor_bottom = 0.82
	container_menu_categorias.offset_left = 0
	container_menu_categorias.offset_right = 0
	container_menu_categorias.offset_top = 0
	container_menu_categorias.offset_bottom = 0
	container_menu_categorias.grow_horizontal = Control.GROW_DIRECTION_BOTH
	container_menu_categorias.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var categorias = [
		{"name": "🎨 PINTURA GENERAL", "tab": 0, "focus": "enfocar_carroceria"},
		{"name": "🎭 VINILOS DEPORTIVOS", "tab": 1, "focus": "enfocar_carroceria"},
		{"name": "🛞 RUEDAS Y ALINEACION", "tab": 2, "focus": "enfocar_rines"},
		{"name": "⚙️ DETALLES Y NEON", "tab": 3, "focus": "enfocar_neon"},
		{"name": "🏷️ PLACAS DE SERVICIO", "tab": 4, "focus": "enfocar_placas"},
		{"name": "INTERIOR", "tab": -1, "focus": "enfocar_interior"}
	]
	
	for cat in categorias:
		var btn = Button.new()
		var clean_name = cat["name"].to_upper().replace("Á", "A").replace("É", "E").replace("Í", "I").replace("Ó", "O").replace("Ú", "U")
		btn.text = clean_name
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 75)
		if font: btn.add_theme_font_override("font", font)
		btn.add_theme_font_size_override("font_size", 30)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.09, 0.11, 0.86)
		sb.border_width_left = 3
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.88, 0.68, 0.28, 0.72)
		for side in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			sb.set("corner_radius_" + side, 12)
		sb.content_margin_left = 25
		sb.shadow_size = 5
		sb.shadow_color = Color(0, 0, 0, 0.4)
		
		var sb_h = sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.13, 0.15, 0.18, 0.94)
		sb_h.border_color = Color(0.88, 0.68, 0.28, 1.0)
		sb_h.shadow_color = Color(0.88, 0.68, 0.28, 0.18)
		sb_h.shadow_size = 6
		
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("pressed", sb)
		
		btn.pressed.connect(func(): _abrir_categoria(cat["tab"], cat["focus"]))
		container_menu_categorias.add_child(btn)
		
	_ir_a_menu_principal()

func _ir_a_menu_principal() -> void:
	if customizer_ref and customizer_ref.has_method("ocultar_gizmo_vinilo"):
		customizer_ref.call("ocultar_gizmo_vinilo")
	if taller_ref and taller_ref.has_method("set_iluminacion_vinilos"):
		taller_ref.call("set_iluminacion_vinilos", false)
	if container_menu_categorias: container_menu_categorias.visible = true
	if tab_container: tab_container.visible = false
	_editando_pieza_universal = false
	if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
	
	var custom_tab_bar = get_node_or_null("PanelFondo/CustomTabBar")
	if custom_tab_bar: custom_tab_bar.visible = false
	
	if btn_volver_menu_principal: btn_volver_menu_principal.visible = false
	
	var hbox_btns = get_node_or_null("PanelFondo/HBoxContainer")
	if hbox_btns: hbox_btns.visible = true
	
	if customizer_ref:
		customizer_ref.desactivar_xray()
		
	mesh_seleccionado_actual = null
	index_material_seleccionado = -1

func _mostrar_btn_volver_interior(mostrar: bool) -> void:
	if not mostrar:
		if is_instance_valid(_btn_volver_interior):
			_btn_volver_interior.visible = false
		return
	if not is_instance_valid(_btn_volver_interior):
		var b := Button.new()
		b.name = "BtnVolverInteriorFlotante"
		b.text = "< VOLVER"
		b.custom_minimum_size = Vector2(180, 58)
		b.offset_left = 36.0
		b.offset_top = 32.0
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var font_p := "res://recursos/fonts/Moderniz.otf"
		if ResourceLoader.exists(font_p):
			b.add_theme_font_override("font", load(font_p))
		b.add_theme_font_size_override("font_size", 20)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.07, 0.09, 0.82)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.88, 0.68, 0.28, 0.78)
		sb.set_corner_radius_all(12)
		sb.shadow_size = 8
		sb.shadow_color = Color(0, 0, 0, 0.45)
		b.add_theme_stylebox_override("normal", sb)
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.14, 0.16, 0.20, 0.94)
		sb_h.border_color = Color(1.0, 0.82, 0.36, 1.0)
		b.add_theme_stylebox_override("hover", sb_h)
		b.pressed.connect(_on_volver_menu_principal_pressed)
		add_child(b)
		_btn_volver_interior = b
	_btn_volver_interior.visible = true

func _abrir_categoria(tab_idx: int, _focus_method: String) -> void:
	_reproducir_sonido_seleccion()
	if _focus_method == "enfocar_interior":
		_en_modo_interior = true
		var pf := get_node_or_null("PanelFondo") as Control
		if pf: pf.visible = false
		if container_menu_categorias: container_menu_categorias.visible = false
		if tab_container: tab_container.visible = false
		var custom_tab_bar = get_node_or_null("PanelFondo/CustomTabBar")
		if custom_tab_bar: custom_tab_bar.visible = false
		var hbox_btns_i = get_node_or_null("PanelFondo/HBoxContainer")
		if hbox_btns_i: hbox_btns_i.visible = false
		if btn_volver_menu_principal: btn_volver_menu_principal.visible = false
		_mostrar_btn_volver_interior(true)
		# Activar la camara interna real a pantalla completa
		if taller_ref and taller_ref.has_method("enfocar_interior"):
			taller_ref.call("enfocar_interior")
		return
	
	if container_menu_categorias: container_menu_categorias.visible = false
	
	if tab_container:
		tab_container.visible = true
		_cambiar_tab(tab_idx)
		
	var hbox_btns = get_node_or_null("PanelFondo/HBoxContainer")
	if hbox_btns: hbox_btns.visible = false
	
	if btn_volver_menu_principal: btn_volver_menu_principal.visible = true

func _on_volver_menu_principal_pressed() -> void:
	_reproducir_sonido_seleccion()
	
	if _editando_pieza_universal:
		if is_instance_valid(mesh_seleccionado_actual):
			# Volver del editor de color al selector numérico de piezas
			_mostrar_vista_selector_pieza()
			return
		_editando_pieza_universal = false
		if _en_modo_interior:
			# Quedarse en la camara interna a pantalla completa viendo el punto 3D del volante
			if is_instance_valid(_panel_selector_pieza): _panel_selector_pieza.visible = false
			var pf_hide := get_node_or_null("PanelFondo") as Control
			if pf_hide: pf_hide.visible = false
			_mostrar_btn_volver_interior(true)
			if taller_ref and taller_ref.has_method("enfocar_interior"):
				taller_ref.call("enfocar_interior")
			return
		_ir_a_menu_principal()
		return

	if _en_modo_interior:
		_en_modo_interior = false
		_mostrar_btn_volver_interior(false)
		var pf_back := get_node_or_null("PanelFondo") as Control
		if pf_back: pf_back.visible = true
		if taller_ref and taller_ref.has_method("enfocar_carroceria"):
			taller_ref.call("enfocar_carroceria")
		_ir_a_menu_principal()
		return

	if tab_container and tab_container.current_tab == 0 and (is_instance_valid(mesh_seleccionado_actual) or (scroll_objetos and not scroll_objetos.visible)):
		_on_volver_objetos_pressed()
	else:
		_ir_a_menu_principal()

func _obtener_textura_hotspot_3d() -> ImageTexture:
	if is_instance_valid(_hotspot_tex):
		return _hotspot_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d <= 26.0 and d >= 18.0:
				img.set_pixel(x, y, Color(0.88, 0.68, 0.28, 0.95))
			elif d < 18.0:
				img.set_pixel(x, y, Color(0.06, 0.07, 0.08, 0.88))
	_hotspot_tex = ImageTexture.create_from_image(img)
	return _hotspot_tex

func _registrar_hotspot_3d(sprite_name: String, btn_name: String, punto_cb: Callable, press_cb: Callable, dir_local: Vector3 = Vector3(0, 0, -1)) -> void:
	for h in _hotspots_3d:
		if str(h.get("btn_name", "")) == btn_name:
			h["punto_cb"] = punto_cb
			h["press_cb"] = press_cb
			h["dir_local"] = dir_local
			var p_existing: Node3D = punto_cb.call() if punto_cb.is_valid() else null
			if is_instance_valid(p_existing) and not is_instance_valid(h.get("sprite")):
				var spr_ex := p_existing.get_node_or_null(sprite_name) as Sprite3D
				if is_instance_valid(spr_ex):
					spr_ex.no_depth_test = false
					h["sprite"] = spr_ex
			return

	var spr: Sprite3D = null
	var punto: Node3D = punto_cb.call() if punto_cb.is_valid() else null
	if is_instance_valid(punto):
		spr = punto.get_node_or_null(sprite_name) as Sprite3D
		if not is_instance_valid(spr):
			spr = Sprite3D.new()
			spr.name = sprite_name
			spr.texture = _obtener_textura_hotspot_3d()
			spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			spr.pixel_size = 0.0095
			spr.no_depth_test = false
			spr.render_priority = 2
			punto.add_child(spr)
		else:
			spr.no_depth_test = false
		spr.visible = visible

	var btn := get_node_or_null(btn_name) as Button
	if not is_instance_valid(btn):
		btn = Button.new()
		btn.name = btn_name
		btn.text = ""
		var es_volante_reg := (btn_name == "BtnPuntoVolante3D")
		var tam_btn := Vector2(132, 132) if es_volante_reg else Vector2(140, 140)
		btn.custom_minimum_size = tam_btn
		btn.size = tam_btn
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		if es_volante_reg:
			# Mostrar el circulo ambar directamente en el boton 2D proyectado para que
			# nunca quede oculto por geometria, escala o nodos padre con visible=false.
			btn.icon = _obtener_textura_hotspot_3d()
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
			btn.expand_icon = true
			var sb_v := StyleBoxEmpty.new()
			for st_name in ["normal", "hover", "pressed", "focus", "disabled"]:
				btn.add_theme_stylebox_override(st_name, sb_v)
		btn.pressed.connect(press_cb)
		add_child(btn)
		if not es_volante_reg:
			move_child(btn, 0)

	_hotspots_3d.append({
		"sprite_name": sprite_name,
		"btn_name": btn_name,
		"punto_cb": punto_cb,
		"press_cb": press_cb,
		"dir_local": dir_local,
		"sprite": spr,
		"btn": btn,
	})

func _ocultar_hotspots_3d() -> void:
	for h in _hotspots_3d:
		var spr_raw: Variant = h.get("sprite")
		var btn_raw: Variant = h.get("btn")
		if is_instance_valid(spr_raw):
			(spr_raw as Sprite3D).visible = false
		else:
			h["sprite"] = null
		if is_instance_valid(btn_raw):
			(btn_raw as Button).visible = false

func _inicializar_hotspot_bomper() -> void:
	if not customizer_ref:
		return
	if "bomper_delantero_id" in customizer_ref:
		bomper_original = str(customizer_ref.bomper_delantero_id)
	if "bomper_trasero_id" in customizer_ref:
		bomper_trasero_original = str(customizer_ref.bomper_trasero_id)
	if "exosto_id" in customizer_ref:
		exosto_original = str(customizer_ref.exosto_id)
	if "parrilla_delantera_id" in customizer_ref:
		parrilla_original = str(customizer_ref.parrilla_delantera_id)
	if "tanque_id" in customizer_ref:
		tanque_original = str(customizer_ref.tanque_id)
	if "escalera_id" in customizer_ref:
		escalera_original = str(customizer_ref.escalera_id)
	if "filtro_aire_id" in customizer_ref:
		filtro_aire_original = str(customizer_ref.filtro_aire_id)

	if customizer_ref.has_method("obtener_punto_bomper_delantero"):
		_registrar_hotspot_3d(
			"Punto3DBomperSprite",
			"BtnPuntoBomper3D",
			func(): return customizer_ref.obtener_punto_bomper_delantero() if customizer_ref else null,
			_on_punto_bomper_pressed,
			Vector3(0.0, 0.0, -1.0)
		)

	if customizer_ref.has_method("obtener_punto_bomper_trasero"):
		_registrar_hotspot_3d(
			"Punto3DBomperTraseroSprite",
			"BtnPuntoBomperTrasero3D",
			func(): return customizer_ref.obtener_punto_bomper_trasero() if customizer_ref else null,
			_on_punto_bomper_trasero_pressed,
			Vector3(0.0, 0.0, 1.0)
		)

	if customizer_ref.has_method("obtener_punto_exosto_izq"):
		_registrar_hotspot_3d(
			"Punto3DExostoIzqSprite",
			"BtnPuntoExostoIzq3D",
			func(): return customizer_ref.obtener_punto_exosto_izq() if customizer_ref else null,
			func(): _on_punto_exosto_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_exosto_der"):
		_registrar_hotspot_3d(
			"Punto3DExostoDerSprite",
			"BtnPuntoExostoDer3D",
			func(): return customizer_ref.obtener_punto_exosto_der() if customizer_ref else null,
			func(): _on_punto_exosto_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_parrilla_delantera"):
		_registrar_hotspot_3d(
			"Punto3DParrillaSprite",
			"BtnPuntoParrilla3D",
			func(): return customizer_ref.obtener_punto_parrilla_delantera() if customizer_ref else null,
			_on_punto_parrilla_pressed,
			Vector3(0.0, 0.0, -1.0)
		)

	if customizer_ref.has_method("obtener_punto_tanque_izq"):
		_registrar_hotspot_3d(
			"Punto3DTanqueIzqSprite",
			"BtnPuntoTanqueIzq3D",
			func(): return customizer_ref.obtener_punto_tanque_izq() if customizer_ref else null,
			func(): _on_punto_tanque_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_tanque_der"):
		_registrar_hotspot_3d(
			"Punto3DTanqueDerSprite",
			"BtnPuntoTanqueDer3D",
			func(): return customizer_ref.obtener_punto_tanque_der() if customizer_ref else null,
			func(): _on_punto_tanque_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_escalera_izq"):
		_registrar_hotspot_3d(
			"Punto3DEscaleraIzqSprite",
			"BtnPuntoEscaleraIzq3D",
			func(): return customizer_ref.obtener_punto_escalera_izq() if customizer_ref else null,
			func(): _on_punto_escalera_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_escalera_der"):
		_registrar_hotspot_3d(
			"Punto3DEscaleraDerSprite",
			"BtnPuntoEscaleraDer3D",
			func(): return customizer_ref.obtener_punto_escalera_der() if customizer_ref else null,
			func(): _on_punto_escalera_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_filtro_izq"):
		_registrar_hotspot_3d(
			"Punto3DFiltroIzqSprite",
			"BtnPuntoFiltroIzq3D",
			func(): return customizer_ref.obtener_punto_filtro_izq() if customizer_ref else null,
			func(): _on_punto_filtro_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_filtro_der"):
		_registrar_hotspot_3d(
			"Punto3DFiltroDerSprite",
			"BtnPuntoFiltroDer3D",
			func(): return customizer_ref.obtener_punto_filtro_der() if customizer_ref else null,
			func(): _on_punto_filtro_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	# Hotspot 3D de Interior (Volante) siempre disponible
	_registrar_hotspot_3d(
		"Punto3DVolanteSprite",
		"BtnPuntoVolante3D",
		_obtener_punto_volante_3d,
		_on_punto_volante_pressed,
		Vector3(0.0, 0.25, 1.0)
	)

	if customizer_ref.has_method("obtener_punto_parrilla_techo"):
		_registrar_hotspot_3d(
			"Punto3DTechoSprite",
			"BtnPuntoTecho3D",
			func(): return customizer_ref.obtener_punto_parrilla_techo() if customizer_ref else null,
			_on_punto_parrilla_techo_pressed,
			Vector3(0.0, 1.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_bodykit_izq"):
		_registrar_hotspot_3d(
			"Punto3DBodykitIzqSprite",
			"BtnPuntoBodykitIzq3D",
			func(): return customizer_ref.obtener_punto_bodykit_izq() if customizer_ref else null,
			func(): _on_punto_bodykit_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_bodykit_der"):
		_registrar_hotspot_3d(
			"Punto3DBodykitDerSprite",
			"BtnPuntoBodykitDer3D",
			func(): return customizer_ref.obtener_punto_bodykit_der() if customizer_ref else null,
			func(): _on_punto_bodykit_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_rejillas_izq"):
		_registrar_hotspot_3d(
			"Punto3DRejillasIzqSprite",
			"BtnPuntoRejillasIzq3D",
			func(): return customizer_ref.obtener_punto_rejillas_izq() if customizer_ref else null,
			func(): _on_punto_rejillas_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_rejillas_der"):
		_registrar_hotspot_3d(
			"Punto3DRejillasDerSprite",
			"BtnPuntoRejillasDer3D",
			func(): return customizer_ref.obtener_punto_rejillas_der() if customizer_ref else null,
			func(): _on_punto_rejillas_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_espejos_izq"):
		_registrar_hotspot_3d(
			"Punto3DEspejosIzqSprite",
			"BtnPuntoEspejosIzq3D",
			func(): return customizer_ref.obtener_punto_espejos_izq() if customizer_ref else null,
			func(): _on_punto_espejos_pressed(true),
			Vector3(-1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_espejos_der"):
		_registrar_hotspot_3d(
			"Punto3DEspejosDerSprite",
			"BtnPuntoEspejosDer3D",
			func(): return customizer_ref.obtener_punto_espejos_der() if customizer_ref else null,
			func(): _on_punto_espejos_pressed(false),
			Vector3(1.0, 0.0, 0.0)
		)

	if customizer_ref.has_method("obtener_punto_aleron_trasero"):
		_registrar_hotspot_3d(
			"Punto3DAleronSprite",
			"BtnPuntoAleron3D",
			func(): return customizer_ref.obtener_punto_aleron_trasero() if customizer_ref else null,
			_on_punto_aleron_pressed,
			Vector3(0.0, 0.35, 1.0).normalized()
		)

	if customizer_ref.has_method("obtener_punto_visera"):
		_registrar_hotspot_3d(
			"Punto3DViseraSprite",
			"BtnPuntoVisera3D",
			func(): return customizer_ref.obtener_punto_visera() if customizer_ref else null,
			_on_punto_visera_pressed,
			Vector3(0.0, 0.35, -1.0).normalized()
		)

	if customizer_ref.has_method("obtener_punto_snorkel"):
		_registrar_hotspot_3d(
			"Punto3DSnorkelSprite",
			"BtnPuntoSnorkel3D",
			func(): return customizer_ref.obtener_punto_snorkel() if customizer_ref else null,
			_on_punto_snorkel_pressed,
			Vector3(1.0, 0.0, -0.2).normalized()
		)

	_construir_selector_pieza_universal()

func _obtener_normal_mundo_hotspot(punto: Node3D, dir_local: Vector3) -> Vector3:
	if is_instance_valid(customizer_ref):
		var p_raw: Variant = customizer_ref.get_parent()
		if is_instance_valid(p_raw) and p_raw is Node3D:
			return ((p_raw as Node3D).global_transform.basis * dir_local).normalized()
	return (punto.global_transform.basis * dir_local).normalized()

func _actualizar_posiciones_hotspots_3d() -> void:
	var cam := get_viewport().get_camera_3d()
	for h in _hotspots_3d:
		var btn_raw: Variant = h.get("btn")
		var spr_raw: Variant = h.get("sprite")
		var btn: Button = btn_raw as Button if is_instance_valid(btn_raw) else null
		var spr: Sprite3D = spr_raw as Sprite3D if is_instance_valid(spr_raw) else null
		if not is_instance_valid(spr):
			h["sprite"] = null
		var punto_cb: Callable = h.get("punto_cb", Callable())
		var dir_local: Vector3 = h.get("dir_local", Vector3(0.0, 0.0, -1.0))
		if not is_instance_valid(btn):
			continue
		if not visible or not is_instance_valid(customizer_ref) or not punto_cb.is_valid():
			btn.visible = false
			if is_instance_valid(spr):
				spr.visible = false
			continue
		var punto_raw: Variant = punto_cb.call()
		var punto: Node3D = punto_raw as Node3D if is_instance_valid(punto_raw) else null
		if not is_instance_valid(punto):
			btn.visible = false
			if is_instance_valid(spr):
				spr.visible = false
			continue
		if not is_instance_valid(spr):
			var sname := str(h.get("sprite_name", ""))
			spr = punto.get_node_or_null(sname) as Sprite3D
			if not is_instance_valid(spr) and sname != "":
				spr = Sprite3D.new()
				spr.name = sname
				spr.texture = _obtener_textura_hotspot_3d()
				spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				spr.pixel_size = 0.0095
				spr.no_depth_test = false
				spr.render_priority = 2
				punto.add_child(spr)
			h["sprite"] = spr

		if not cam or cam.is_position_behind(punto.global_position):
			btn.visible = false
			if is_instance_valid(spr):
				spr.visible = false
			continue

		var es_volante_hs := (str(h.get("btn_name", "")) == "BtnPuntoVolante3D")
		if es_volante_hs:
			# El punto del volante SOLO se muestra dentro de la camara interior, sin ocultarse por angulo
			if not _en_modo_interior or _editando_pieza_universal:
				btn.visible = false
				if is_instance_valid(spr):
					spr.visible = false
				continue
			if is_instance_valid(spr):
				spr.visible = false
			var pos_vol := _obtener_centro_visual_nodo(punto)
			if cam.is_position_behind(pos_vol):
				btn.visible = false
				continue
			var p2d_v := cam.unproject_position(pos_vol)
			if not is_instance_valid(btn.icon):
				btn.icon = _obtener_textura_hotspot_3d()
				btn.expand_icon = true
			btn.visible = true
			btn.position = p2d_v - btn.size * 0.5
			var pulso := 0.90 + 0.10 * sin(Time.get_ticks_msec() * 0.005)
			btn.modulate = Color(1.0, 1.0, 1.0, pulso)
			continue

		if _en_modo_interior:
			# Ocultar puntos exteriores mientras se edita el interior
			btn.visible = false
			if is_instance_valid(spr):
				spr.visible = false
			continue

		var world_normal := _obtener_normal_mundo_hotspot(punto, dir_local)
		var dir_to_cam := (cam.global_position - punto.global_position).normalized()
		# Ocultar por completo si la cámara está del lado opuesto o demasiado rasante
		if world_normal.dot(dir_to_cam) <= 0.18:
			btn.visible = false
			if is_instance_valid(spr):
				spr.visible = false
			continue

		if is_instance_valid(spr):
			spr.global_position = punto.global_position + world_normal * 0.18
			spr.visible = true

		var p2d := cam.unproject_position(punto.global_position + world_normal * 0.12)
		btn.visible = true
		btn.position = p2d - btn.size * 0.5

# ═══════════════════════════════════════════════════════════════════════
# Sistema Universal de Puntos 3D, Enfoque y Selector por Pieza
# ═══════════════════════════════════════════════════════════════════════

func _enfocar_hotspot_camara(punto: Node3D, dir_local: Vector3 = Vector3(0.0, 0.0, -1.0), distance: float = 3.6, pitch: float = -8.0, offset_altura: float = 0.12) -> void:
	if not taller_ref or not is_instance_valid(taller_ref) or not is_instance_valid(punto):
		return
	if not taller_ref.has_method("enfocar_nodo"):
		return
	var world_normal := _obtener_normal_mundo_hotspot(punto, dir_local)
	var yaw_rad := atan2(world_normal.x, world_normal.z)
	var yaw := rad_to_deg(yaw_rad)
	# Desplazar el pivote hacia la derecha en espacio de cámara para encuadrar la pieza
	# ligeramente a la izquierda de la pantalla (zona visible libre del panel derecho)
	var cam_right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var offset := cam_right * (distance * 0.24) + Vector3(0.0, offset_altura, 0.0)
	taller_ref.enfocar_nodo(punto, distance, yaw, pitch, offset)

func _abrir_pieza_desde_hotspot(punto: Node3D, dir_local: Vector3, distance: float, pitch: float, offset_altura: float, titulo: String, opciones: Array, id_actual: String, aplicar_cb: Callable) -> void:
	_reproducir_sonido_seleccion()
	if not customizer_ref:
		return
	if is_instance_valid(punto):
		_enfocar_hotspot_camara(punto, dir_local, distance, pitch, offset_altura)
	abrir_selector_pieza_universal(
		titulo,
		opciones,
		id_actual,
		aplicar_cb,
		func(pid: String) -> MeshInstance3D:
			return _obtener_mesh_por_opciones(opciones, pid)
	)

func _obtener_centro_visual_nodo(nodo: Node3D) -> Vector3:
	if not is_instance_valid(nodo):
		return Vector3.ZERO
	# Priorizar el centro del MeshInstance3D visible (p. ej. Volante-Dragon o VolanteCustomGLB)
	for m in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if is_instance_valid(mi) and mi.visible and mi.mesh != null:
			var aabb_w := mi.global_transform * mi.get_aabb()
			return aabb_w.get_center()
	if nodo is MeshInstance3D:
		var mi_self := nodo as MeshInstance3D
		if mi_self.mesh != null:
			return (mi_self.global_transform * mi_self.get_aabb()).get_center()
	return nodo.global_position

func _buscar_nodo_volante_vehiculo() -> Node3D:
	if not customizer_ref:
		return null
	var root_v: Node = customizer_ref.vehiculo if ("vehiculo" in customizer_ref and customizer_ref.vehiculo is Node) else customizer_ref.get_parent()
	if not root_v:
		return null
	# 1. Priorizar nodos de volante VISIBLES en el arbol (evita devolver Volante_Pivot oculto en T800_A)
	var candidatos_visibles: Array[Node3D] = []
	var candidatos_todos: Array[Node3D] = []
	var pila: Array[Node] = [root_v]
	while not pila.is_empty():
		var act: Node = pila.pop_back()
		var nom := str(act.name).to_lower()
		if act is Node3D and ("volante" in nom or "steering" in nom or "timon" in nom):
			var n3 := act as Node3D
			candidatos_todos.append(n3)
			if n3.is_visible_in_tree():
				# Preferir el contenedor principal del volante (ej. VolanteDragon) sobre sub-meshes
				var padre := n3.get_parent()
				var pnom := str(padre.name).to_lower() if padre else ""
				if not ("volante" in pnom or "steering" in pnom or "timon" in pnom):
					return n3
				candidatos_visibles.append(n3)
		for h in act.get_children():
			pila.append(h)
	if not candidatos_visibles.is_empty():
		return candidatos_visibles[0]
	if not candidatos_todos.is_empty():
		return candidatos_todos[0]
	return null

func _obtener_punto_volante_3d() -> Node3D:
	var n := _buscar_nodo_volante_vehiculo()
	if n:
		return n
	if customizer_ref:
		var root_v: Node = customizer_ref.vehiculo if ("vehiculo" in customizer_ref and customizer_ref.vehiculo is Node3D) else customizer_ref.get_parent()
		if root_v is Node3D:
			var mk := root_v.get_node_or_null("MarkerPuntoVolante3D") as Marker3D
			if not mk:
				mk = Marker3D.new()
				mk.name = "MarkerPuntoVolante3D"
				mk.position = Vector3(-0.35, 1.55, -0.65)
				root_v.add_child(mk)
			return mk
	return null

func _obtener_aabb_local_volante(raiz: Node) -> AABB:
	var tiene := false
	var acc := AABB()
	var meshes: Array[MeshInstance3D] = []
	if raiz is MeshInstance3D:
		meshes.append(raiz as MeshInstance3D)
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		if m.name != "VolanteCustomGLB" and not m.is_queued_for_deletion():
			var mi := m as MeshInstance3D
			if mi.mesh != null and (mi.visible or raiz.name != "VolanteDragon"):
				meshes.append(mi)
	for mi in meshes:
		var aabb_m := mi.get_aabb()
		if mi != raiz:
			var t := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != raiz:
				if cur is Node3D:
					t = (cur as Node3D).transform * t
				cur = cur.get_parent()
			aabb_m = t * aabb_m
		if not tiene:
			acc = aabb_m
			tiene = true
		else:
			acc = acc.merge(aabb_m)
	return acc

func _alinear_volante_glb_a_original(inst3d: Node3D, aabb_orig: AABB) -> void:
	if not is_instance_valid(inst3d) or aabb_orig.size.length_squared() <= 0.00001:
		return
	var aabb_glb := _obtener_aabb_local_volante(inst3d)
	if aabb_glb.size.length_squared() <= 0.00001:
		return
	# Detectar eje fino (normal de la cara del volante) en el original y en el GLB
	var s_o := aabb_orig.size
	var s_g := aabb_glb.size
	var eje_fino_o := 0
	if s_o.y <= s_o.x and s_o.y <= s_o.z:
		eje_fino_o = 1
	elif s_o.z <= s_o.x and s_o.z <= s_o.y:
		eje_fino_o = 2
	var eje_fino_g := 0
	if s_g.y <= s_g.x and s_g.y <= s_g.z:
		eje_fino_g = 1
	elif s_g.z <= s_g.x and s_g.z <= s_g.y:
		eje_fino_g = 2

	# Los GLB ForeverSharp tienen su cara mirando a +Z.
	# En T800_A (VolanteDragon), la cara del volante original mira a +X y +Y es arriba.
	var rot_deg := Vector3.ZERO
	if eje_fino_g == 2 and eje_fino_o == 0:
		rot_deg = Vector3(0.0, 90.0, 0.0)
	elif eje_fino_g == 2 and eje_fino_o == 1:
		rot_deg = Vector3(-90.0, 0.0, 0.0)
	inst3d.rotation_degrees = rot_deg

	# Igualar el diametro real en el espacio local del nodo padre (compensa scale=0.55 de VolanteDragon)
	# Factor 0.78 para un tamano realista en cabina (~42 cm, sin tapar el tablero)
	var diam_o := maxf(maxf(s_o.x, s_o.y), s_o.z)
	var diam_g := maxf(maxf(s_g.x, s_g.y), s_g.z)
	var escala := clampf((diam_o / maxf(diam_g, 0.001)) * 0.78, 0.25, 3.2)
	inst3d.scale = Vector3.ONE * escala

	# Centrar exactamente en el mismo pivote/centro que el volante original
	var centro_o := aabb_orig.get_center()
	var centro_g_rot := inst3d.transform.basis * aabb_glb.get_center()
	inst3d.position = centro_o - centro_g_rot

func _aplicar_volante_estilo(volante_id: String) -> void:
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		du.volante_actual = volante_id
		if du.has_method("save_local"):
			du.save_local(true)
	if customizer_ref and customizer_ref.has_method("aplicar_volante"):
		customizer_ref.aplicar_volante(volante_id)
		if customizer_ref.has_method("guardar_personalizacion"):
			customizer_ref.guardar_personalizacion()
		return
	var nodo_v := _buscar_nodo_volante_vehiculo()
	if not nodo_v:
		return
	# Remover de inmediato cualquier volante custom previo (remove_child antes de queue_free
	# evita que Godot renombre el nuevo nodo a @Node3D@XXXX y los apile)
	var a_quitar: Array[Node] = []
	for h in nodo_v.get_children():
		if h.has_meta("es_volante_custom") or h.name == "VolanteCustomGLB" or str(h.name).begins_with("VolanteCustomGLB"):
			a_quitar.append(h)
	for q in a_quitar:
		nodo_v.remove_child(q)
		q.queue_free()
	# Guardar visibilidad original de los sub-meshes una sola vez (evita mostrar meshes ocultos como Volante antiguo en T800_A)
	if not nodo_v.has_meta("volante_orig_vis"):
		var mapa_vis := {}
		if nodo_v is MeshInstance3D:
			mapa_vis[nodo_v.get_instance_id()] = (nodo_v as MeshInstance3D).visible
		for h in nodo_v.get_children():
			if h is MeshInstance3D and h.name != "VolanteCustomGLB":
				mapa_vis[h.get_instance_id()] = (h as MeshInstance3D).visible
		nodo_v.set_meta("volante_orig_vis", mapa_vis)
	var orig_vis: Dictionary = nodo_v.get_meta("volante_orig_vis", {})
	if not nodo_v.has_meta("volante_aabb_orig"):
		nodo_v.set_meta("volante_aabb_orig", _obtener_aabb_local_volante(nodo_v))
	var aabb_orig: AABB = nodo_v.get_meta("volante_aabb_orig", AABB())

	if volante_id == "original":
		if nodo_v is MeshInstance3D:
			(nodo_v as MeshInstance3D).visible = bool(orig_vis.get(nodo_v.get_instance_id(), true))
		for h in nodo_v.get_children():
			if h is MeshInstance3D and h.name != "VolanteCustomGLB":
				h.visible = bool(orig_vis.get(h.get_instance_id(), true))
		return
	var ruta_glb := ""
	if volante_id == "madera_cromo":
		ruta_glb = "res://modelos3d/vehiculos/volantes/volante_madera_cromo.glb"
	elif volante_id == "volante_pantera":
		ruta_glb = "res://modelos3d/vehiculos/volantes/volante_pantera.glb"
	if ruta_glb.is_empty():
		return
	var inst: Node = null
	if ResourceLoader.exists(ruta_glb):
		var sc := load(ruta_glb) as PackedScene
		if sc:
			inst = sc.instantiate()
	if inst == null:
		var abs_p := ProjectSettings.globalize_path(ruta_glb)
		if FileAccess.file_exists(abs_p):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_p, st) == OK:
				inst = doc.generate_scene(st)
	if inst:
		inst.name = "VolanteCustomGLB"
		inst.set_meta("es_volante_custom", true)
		_aplicar_shader_cromo_volante(inst, volante_id)
		if nodo_v is MeshInstance3D:
			(nodo_v as MeshInstance3D).visible = false
		for h in nodo_v.get_children():
			if h is MeshInstance3D:
				h.visible = false
		nodo_v.add_child(inst)
		if inst is Node3D:
			_alinear_volante_glb_a_original(inst as Node3D, aabb_orig)

func _aplicar_shader_cromo_volante(raiz: Node, volante_id: String) -> void:
	var ruta_shader := "res://modelos3d/vehiculos/volantes/volante_atlas_cromo.gdshader"
	var ruta_env := "res://materiales/Vehiculos/reflejo_entorno_360.png"
	var ruta_atlas := "res://modelos3d/vehiculos/volantes/texturas/volante_pantera_atlas.png" if volante_id == "volante_pantera" else "res://modelos3d/vehiculos/volantes/texturas/volante_madera_cromo_atlas.png"
	if not ResourceLoader.exists(ruta_shader) or not ResourceLoader.exists(ruta_env):
		return
	var sm := ShaderMaterial.new()
	sm.shader = load(ruta_shader) as Shader
	sm.set_shader_parameter("env_map", load(ruta_env) as Texture2D)
	var tex_atlas: Texture2D = null
	if ResourceLoader.exists(ruta_atlas):
		tex_atlas = load(ruta_atlas) as Texture2D
	if tex_atlas == null:
		var abs_a := ProjectSettings.globalize_path(ruta_atlas)
		if FileAccess.file_exists(abs_a):
			var img_a := Image.load_from_file(abs_a)
			if img_a and not img_a.is_empty():
				tex_atlas = ImageTexture.create_from_image(img_a)
	if tex_atlas:
		sm.set_shader_parameter("atlas_tex", tex_atlas)
	var es_pantera := (volante_id == "volante_pantera")
	sm.set_shader_parameter("cromo_tint_pantera", 1.0 if es_pantera else 0.0)
	sm.set_shader_parameter("neon_emision", 2.2 if es_pantera else 0.0)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = sm
	if raiz is MeshInstance3D:
		(raiz as MeshInstance3D).material_override = sm

func _on_punto_volante_pressed() -> void:
	var du := get_node_or_null("/root/DatosUsuario")
	var opciones: Array = du.obtener_volantes_adquiridos() if (du and du.has_method("obtener_volantes_adquiridos")) else [{"id": "madera_cromo", "label": "Madera y Cromo"}]
	var actual: String = ""
	if customizer_ref and "volante_id" in customizer_ref:
		actual = str(customizer_ref.volante_id)
	if actual.is_empty() and du and "volante_actual" in du:
		actual = str(du.volante_actual)
	if actual.is_empty() or actual == "original":
		actual = "madera_cromo"
	var pt: Node3D = _obtener_punto_volante_3d()
	if pt == null:
		return
	# Mostrar PanelFondo con el selector de volantes adquiridos SIN salir de la camara interna
	var pf := get_node_or_null("PanelFondo") as Control
	if pf: pf.visible = true
	_mostrar_btn_volver_interior(false)
	_editando_pieza_universal = true
	_abrir_pieza_desde_hotspot(
		pt,
		Vector3(0.0, 0.25, 1.0), 1.35, -10.0, 0.08,
		"INTERIOR · VOLANTE", opciones, actual,
		func(vid: String): _aplicar_volante_estilo(vid)
	)

func _on_punto_bomper_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_bomper_delantero() if customizer_ref.has_method("obtener_opciones_bomper_delantero") else []
	var actual: String = str(customizer_ref.bomper_delantero_id) if "bomper_delantero_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_bomper_delantero(),
		Vector3(0.0, 0.0, -1.0), 3.6, -8.0, 0.12,
		"PARACHOQUES DELANTERO", opciones, actual,
		func(bid: String): if customizer_ref and customizer_ref.has_method("aplicar_bomper_delantero"): customizer_ref.aplicar_bomper_delantero(bid)
	)

func _on_punto_bomper_trasero_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_bomper_trasero() if customizer_ref.has_method("obtener_opciones_bomper_trasero") else []
	var actual: String = str(customizer_ref.bomper_trasero_id) if "bomper_trasero_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_bomper_trasero(),
		Vector3(0.0, 0.0, 1.0), 3.8, -8.0, 0.12,
		"PARACHOQUES TRASERO", opciones, actual,
		func(bid: String): if customizer_ref and customizer_ref.has_method("aplicar_bomper_trasero"): customizer_ref.aplicar_bomper_trasero(bid)
	)

func _on_punto_exosto_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_exosto_izq() if es_izquierdo else customizer_ref.obtener_punto_exosto_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, 0.25).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_exosto() if customizer_ref.has_method("obtener_opciones_exosto") else []
	var actual: String = str(customizer_ref.exosto_id) if "exosto_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 4.3, -6.0, 0.28,
		"EXOSTOS", opciones, actual,
		func(eid: String): if customizer_ref and customizer_ref.has_method("aplicar_exosto"): customizer_ref.aplicar_exosto(eid)
	)

func _on_punto_parrilla_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_parrilla_delantera() if customizer_ref.has_method("obtener_opciones_parrilla_delantera") else []
	var actual: String = str(customizer_ref.parrilla_delantera_id) if "parrilla_delantera_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_parrilla_delantera(),
		Vector3(0.0, 0.0, -1.0), 3.3, -4.0, 0.08,
		"PARRILLA DELANTERA", opciones, actual,
		func(pid: String): if customizer_ref and customizer_ref.has_method("aplicar_parrilla_delantera"): customizer_ref.aplicar_parrilla_delantera(pid)
	)

func _on_punto_tanque_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_tanque_izq() if es_izquierdo else customizer_ref.obtener_punto_tanque_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, -0.18).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_tanque() if customizer_ref.has_method("obtener_opciones_tanque") else []
	var actual: String = str(customizer_ref.tanque_id) if "tanque_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 3.8, -8.0, 0.14,
		"TANQUES DE COMBUSTIBLE", opciones, actual,
		func(tid: String): if customizer_ref and customizer_ref.has_method("aplicar_tanque"): customizer_ref.aplicar_tanque(tid)
	)

func _on_punto_escalera_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_escalera_izq() if es_izquierdo else customizer_ref.obtener_punto_escalera_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, -0.15).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_escalera() if customizer_ref.has_method("obtener_opciones_escalera") else []
	var actual: String = str(customizer_ref.escalera_id) if "escalera_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 3.3, -8.0, 0.08,
		"ESCALERAS", opciones, actual,
		func(eid: String): if customizer_ref and customizer_ref.has_method("aplicar_escalera"): customizer_ref.aplicar_escalera(eid)
	)

func _on_punto_filtro_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_filtro_izq() if es_izquierdo else customizer_ref.obtener_punto_filtro_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, -0.22).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_filtro_aire() if customizer_ref.has_method("obtener_opciones_filtro_aire") else []
	var actual: String = str(customizer_ref.filtro_aire_id) if "filtro_aire_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 3.2, -6.0, 0.06,
		"FILTROS DE AIRE", opciones, actual,
		func(fid: String): if customizer_ref and customizer_ref.has_method("aplicar_filtro_aire"): customizer_ref.aplicar_filtro_aire(fid)
	)

func _on_punto_parrilla_techo_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_parrilla_techo() if customizer_ref.has_method("obtener_opciones_parrilla_techo") else []
	var actual: String = str(customizer_ref.parrilla_techo_id) if "parrilla_techo_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_parrilla_techo(),
		Vector3(-0.7, 0.5, -0.6).normalized(), 4.2, -22.0, 0.15,
		"PARRILLAS DE TECHO", opciones, actual,
		func(pid: String): if customizer_ref and customizer_ref.has_method("aplicar_parrilla_techo"): customizer_ref.aplicar_parrilla_techo(pid)
	)

func _on_punto_bodykit_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_bodykit_izq() if es_izquierdo else customizer_ref.obtener_punto_bodykit_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, 0.1).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_bodykit_lateral() if customizer_ref.has_method("obtener_opciones_bodykit_lateral") else []
	var actual: String = str(customizer_ref.bodykit_lateral_id) if "bodykit_lateral_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 4.4, -10.0, 0.15,
		"BODYKIT LATERAL", opciones, actual,
		func(bid: String): if customizer_ref and customizer_ref.has_method("aplicar_bodykit_lateral"): customizer_ref.aplicar_bodykit_lateral(bid)
	)

func _on_punto_rejillas_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_rejillas_izq() if es_izquierdo else customizer_ref.obtener_punto_rejillas_der()
	var dir_focus := Vector3(-1.0 if es_izquierdo else 1.0, 0.0, 0.15).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_rejillas_laterales() if customizer_ref.has_method("obtener_opciones_rejillas_laterales") else []
	var actual: String = str(customizer_ref.rejillas_laterales_id) if "rejillas_laterales_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 3.6, -8.0, 0.1,
		"REJILLAS LATERALES", opciones, actual,
		func(rid: String): if customizer_ref and customizer_ref.has_method("aplicar_rejillas_laterales"): customizer_ref.aplicar_rejillas_laterales(rid)
	)

func _on_punto_espejos_pressed(es_izquierdo: bool = true) -> void:
	if not customizer_ref: return
	var punto: Node3D = customizer_ref.obtener_punto_espejos_izq() if es_izquierdo else customizer_ref.obtener_punto_espejos_der()
	var dir_focus := Vector3(-0.85 if es_izquierdo else 0.85, 0.0, -0.5).normalized()
	var opciones: Array = customizer_ref.obtener_opciones_espejos() if customizer_ref.has_method("obtener_opciones_espejos") else []
	var actual: String = str(customizer_ref.espejos_id) if "espejos_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		punto, dir_focus, 3.0, -6.0, 0.05,
		"ESPEJOS RETROVISORES", opciones, actual,
		func(eid: String): if customizer_ref and customizer_ref.has_method("aplicar_espejos"): customizer_ref.aplicar_espejos(eid)
	)

func _on_punto_aleron_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_aleron() if customizer_ref.has_method("obtener_opciones_aleron") else []
	var actual: String = str(customizer_ref.aleron_id) if "aleron_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_aleron_trasero(),
		Vector3(0.0, 0.25, 1.0).normalized(), 3.6, -14.0, 0.1,
		"ALERON TRASERO", opciones, actual,
		func(aid: String): if customizer_ref and customizer_ref.has_method("aplicar_aleron"): customizer_ref.aplicar_aleron(aid)
	)

func _on_punto_visera_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_visera() if customizer_ref.has_method("obtener_opciones_visera") else []
	var actual: String = str(customizer_ref.visera_id) if "visera_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_visera(),
		Vector3(0.0, 0.2, -1.0).normalized(), 3.5, -10.0, 0.08,
		"VISERA PARABRISAS", opciones, actual,
		func(vid: String): if customizer_ref and customizer_ref.has_method("aplicar_visera"): customizer_ref.aplicar_visera(vid)
	)

func _on_punto_snorkel_pressed() -> void:
	if not customizer_ref: return
	var opciones: Array = customizer_ref.obtener_opciones_snorkel() if customizer_ref.has_method("obtener_opciones_snorkel") else []
	var actual: String = str(customizer_ref.snorkel_id) if "snorkel_id" in customizer_ref else "original"
	_abrir_pieza_desde_hotspot(
		customizer_ref.obtener_punto_snorkel(),
		Vector3(0.85, 0.0, -0.5).normalized(), 3.2, -8.0, 0.08,
		"SNORKEL 4X4", opciones, actual,
		func(sid: String): if customizer_ref and customizer_ref.has_method("aplicar_snorkel"): customizer_ref.aplicar_snorkel(sid)
	)

func abrir_selector_pieza_universal(titulo: String, opciones: Array, id_actual: String, aplicar_cb: Callable, resolver_mesh_cb: Callable = Callable()) -> void:
	_pieza_titulo_actual = titulo
	_pieza_opciones_actual = opciones
	_pieza_id_seleccionado = id_actual
	_pieza_aplicar_cb = aplicar_cb
	_pieza_resolver_mesh_cb = resolver_mesh_cb
	_abrir_categoria(0, "")
	_construir_selector_pieza_universal()
	_mostrar_vista_selector_pieza()

func _construir_selector_pieza_universal() -> void:
	if is_instance_valid(_panel_selector_pieza):
		return

	var vbox_pintura := get_node_or_null("PanelFondo/TabContainer/Pintura/VBoxPintura") as VBoxContainer
	if not vbox_pintura:
		return

	_panel_selector_pieza = PanelContainer.new()
	_panel_selector_pieza.name = "PanelSelectorPiezaUniversal"
	_panel_selector_pieza.visible = false
	_panel_selector_pieza.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.88)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	_panel_selector_pieza.add_theme_stylebox_override("panel", sb)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	_panel_selector_pieza.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 24)
	margin.add_child(vbox)

	var font_p := load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	_lbl_titulo_selector_pieza = Label.new()
	_lbl_titulo_selector_pieza.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_p: _lbl_titulo_selector_pieza.add_theme_font_override("font", font_p)
	_lbl_titulo_selector_pieza.add_theme_font_size_override("font_size", 24)
	_lbl_titulo_selector_pieza.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	vbox.add_child(_lbl_titulo_selector_pieza)

	_grid_numeros_pieza = GridContainer.new()
	_grid_numeros_pieza.columns = 3
	_grid_numeros_pieza.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_numeros_pieza.add_theme_constant_override("h_separation", 18)
	_grid_numeros_pieza.add_theme_constant_override("v_separation", 18)
	vbox.add_child(_grid_numeros_pieza)

	_btn_color_pieza = Button.new()
	_btn_color_pieza.name = "BtnColorPieza"
	_btn_color_pieza.text = "COLOR"
	_btn_color_pieza.focus_mode = Control.FOCUS_NONE
	_btn_color_pieza.custom_minimum_size = Vector2(0, 84)
	_btn_color_pieza.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font_p: _btn_color_pieza.add_theme_font_override("font", font_p)
	_btn_color_pieza.add_theme_font_size_override("font_size", 28)

	var sb_col := StyleBoxFlat.new()
	sb_col.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_col.set_corner_radius_all(12)
	sb_col.shadow_color = Color(0.88, 0.68, 0.28, 0.28)
	sb_col.shadow_size = 8
	var sb_col_h := sb_col.duplicate() as StyleBoxFlat
	sb_col_h.bg_color = Color(0.95, 0.76, 0.35, 1.0)
	_btn_color_pieza.add_theme_stylebox_override("normal", sb_col)
	_btn_color_pieza.add_theme_stylebox_override("hover", sb_col_h)
	_btn_color_pieza.add_theme_stylebox_override("pressed", sb_col)
	_btn_color_pieza.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	_btn_color_pieza.pressed.connect(_on_btn_color_pieza_pressed)
	vbox.add_child(_btn_color_pieza)

	vbox_pintura.add_child(_panel_selector_pieza)
	if is_instance_valid(container_materiales_objeto):
		vbox_pintura.move_child(_panel_selector_pieza, container_materiales_objeto.get_index())
	else:
		vbox_pintura.move_child(_panel_selector_pieza, 0)

func _mostrar_vista_selector_pieza() -> void:
	_editando_pieza_universal = true
	mesh_seleccionado_actual = null
	index_material_seleccionado = -1
	if customizer_ref:
		customizer_ref.desactivar_xray()
	if btn_volver_objetos: btn_volver_objetos.visible = true
	if scroll_objetos: scroll_objetos.visible = false
	if container_materiales_objeto: container_materiales_objeto.visible = false
	if color_picker: color_picker.visible = false
	if color_preview: color_preview.visible = false
	if is_instance_valid(btn_cromado): btn_cromado.visible = false
	if btn_configurar: btn_configurar.visible = false
	if card_sliders: card_sliders.visible = false

	if is_instance_valid(_lbl_titulo_selector_pieza):
		_lbl_titulo_selector_pieza.text = _pieza_titulo_actual
	_refrescar_selector_pieza_universal()
	if is_instance_valid(_panel_selector_pieza):
		_panel_selector_pieza.visible = true
		_panel_selector_pieza.scale = Vector2(0.94, 0.94)
		_panel_selector_pieza.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_panel_selector_pieza, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_selector_pieza, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _refrescar_selector_pieza_universal() -> void:
	if not is_instance_valid(_grid_numeros_pieza):
		return
	for c in _grid_numeros_pieza.get_children():
		_grid_numeros_pieza.remove_child(c)
		c.queue_free()
	var font_p := load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	for i in range(_pieza_opciones_actual.size()):
		var opc: Dictionary = _pieza_opciones_actual[i]
		var oid := str(opc.get("id", ""))
		var activo := (oid == _pieza_id_seleccionado)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 118)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = str(i + 1)
		if font_p: btn.add_theme_font_override("font", font_p)
		btn.add_theme_font_size_override("font_size", 42)

		var sb_c := StyleBoxFlat.new()
		sb_c.bg_color = Color(0.88, 0.68, 0.28, 0.24) if activo else Color(0.08, 0.09, 0.11, 0.84)
		sb_c.border_color = Color(0.88, 0.68, 0.28, 0.98) if activo else Color(0.78, 0.81, 0.85, 0.24)
		sb_c.set_border_width_all(3 if activo else 1)
		sb_c.set_corner_radius_all(12)
		sb_c.shadow_color = Color(0.88, 0.68, 0.28, 0.20) if activo else Color(0, 0, 0, 0.35)
		sb_c.shadow_size = 6
		var sb_h := sb_c.duplicate() as StyleBoxFlat
		sb_h.border_color = Color(0.88, 0.68, 0.28, 0.98)
		btn.add_theme_stylebox_override("normal", sb_c)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("pressed", sb_c)
		btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62) if activo else Color(0.92, 0.94, 0.96))
		btn.pressed.connect(func():
			_reproducir_sonido_seleccion()
			_pieza_id_seleccionado = oid
			if _pieza_aplicar_cb.is_valid():
				_pieza_aplicar_cb.call(oid)
			_refrescar_selector_pieza_universal()
		)
		_grid_numeros_pieza.add_child(btn)

	if is_instance_valid(_btn_color_pieza):
		var tiene_mesh := false
		if _pieza_id_seleccionado != "" and _pieza_resolver_mesh_cb.is_valid():
			var m = _pieza_resolver_mesh_cb.call(_pieza_id_seleccionado)
			tiene_mesh = is_instance_valid(m)
		_btn_color_pieza.visible = tiene_mesh

func _on_btn_color_pieza_pressed() -> void:
	_reproducir_sonido_seleccion()
	if not customizer_ref or not _pieza_resolver_mesh_cb.is_valid():
		return
	var mesh = _pieza_resolver_mesh_cb.call(_pieza_id_seleccionado)
	if not is_instance_valid(mesh):
		return
	customizer_ref.desactivar_xray()
	mesh_seleccionado_actual = mesh
	_mostrar_view_b()
	_refrescar_materiales_objeto()

func _obtener_mesh_por_opciones(opciones: Array, opcion_id: String) -> MeshInstance3D:
	if not customizer_ref:
		return null
	var parent := customizer_ref.get_parent()
	if not parent:
		return null
	for opc in opciones:
		if str(opc.get("id", "")) == opcion_id:
			var nombres: Array = opc.get("nodos", [])
			for nom in nombres:
				var nodo := parent.find_child(str(nom), true, false)
				if nodo is MeshInstance3D and nodo.mesh != null:
					return nodo
				if nodo:
					for m in nodo.find_children("*", "MeshInstance3D", true, false):
						if m is MeshInstance3D and m.mesh != null:
							return m
	return null

func _obtener_mesh_bomper(bid: String) -> MeshInstance3D:
	if not customizer_ref or not customizer_ref.has_method("obtener_opciones_bomper_delantero"):
		return null
	return _obtener_mesh_por_opciones(customizer_ref.obtener_opciones_bomper_delantero(), bid)
