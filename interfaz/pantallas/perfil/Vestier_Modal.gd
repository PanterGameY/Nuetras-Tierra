extends Control

signal vestier_cerrado(guardado: bool)

const RUTA_MODELO := "res://modelos3d/personajes/Jugador/personaje_humano_modular.glb"
const SCRIPT_SELECTOR := preload("res://modelos3d/personajes/Jugador/SelectorCabello.gd")
const FONT_TITULO := preload("res://recursos/fonts/Moderniz.otf")
const FONT_CUERPO := preload("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf")

@onready var root_vbox: VBoxContainer = $MainMargin/RootVBox
@onready var btn_cerrar: Button = $MainMargin/RootVBox/TopBar/BtnCerrar
@onready var btn_guardar: Button = $MainMargin/RootVBox/ContentHBox/DeckPanel/DeckMargin/DeckVBox/FooterRow/BtnGuardar
@onready var btn_vista_completa: Button = $MainMargin/RootVBox/ContentHBox/StageCol/StageControls/BtnVistaCompleta
@onready var pose_row: HBoxContainer = $MainMargin/RootVBox/ContentHBox/StageCol/StageControls/PoseRow
@onready var tabs_row: VBoxContainer = $MainMargin/RootVBox/ContentHBox/CategoriesPanel/CategoriesMargin/CategoriesScroll/CategoriesCol
@onready var color_cabello_box: VBoxContainer = $MainMargin/RootVBox/ContentHBox/DeckPanel/DeckMargin/DeckVBox/ColorCabelloBox
@onready var label_color: Label = $MainMargin/RootVBox/ContentHBox/DeckPanel/DeckMargin/DeckVBox/ColorCabelloBox/LabelColor
@onready var color_swatches_row: HBoxContainer = $MainMargin/RootVBox/ContentHBox/DeckPanel/DeckMargin/DeckVBox/ColorCabelloBox/ColorSwatchesRow
@onready var grid_opciones: GridContainer = $MainMargin/RootVBox/ContentHBox/DeckPanel/DeckMargin/DeckVBox/ScrollOpciones/GridOpciones
@onready var label_resumen: Label = $MainMargin/RootVBox/TopBar/ResumenPill/LabelResumen
@onready var preview_container: SubViewportContainer = $MainMargin/RootVBox/ContentHBox/StageCol/PreviewFrame/SubViewportContainer
@onready var sub_viewport: SubViewport = $MainMargin/RootVBox/ContentHBox/StageCol/PreviewFrame/SubViewportContainer/SubViewport

var _modelo_preview: Node3D = null
var _pivote_preview: Node3D = null
var _camara_3d: Camera3D = null
var _cam_tween: Tween = null
var _anim_actual: String = "Idle"

var _apariencia_borrador: Dictionary = {
	"cabello": 12,
	"color_cabello": "#C8CCD2",
	"rostro": 0,
	"tono_piel": "#FFFFFF",
	"camisa": "Camisa_Urbana",
	"chaqueta": "ninguna",
	"espalda": "ninguna",
	"cabeza": "ninguna",
	"pantalon": "Pantalon_Jean",
	"zapatos": "Zapatilla",
	"boxers": true,
}

const COLORES_CABELLO := [
	["Negro", "#1A1B1E"],
	["Castaño Oscuro", "#3B261A"],
	["Castaño", "#6A452C"],
	["Rubio Oscuro", "#A57C46"],
	["Rubio", "#D8B268"],
	["Pelirrojo", "#9E3E26"],
	["Gris Plata", "#C8CCD2"],
	["Blanco", "#F0F2F5"],
	["Azul Urbano", "#2B5A8C"],
	["Carmesí", "#9E2828"],
]

const TONOS_PIEL := [
	["Natural", "#FFFFFF"],
	["Claro", "#FFE6D8"],
	["Cálido", "#F2C9B0"],
	["Trigueño", "#DBA686"],
	["Dorado", "#C48A64"],
	["Canela", "#A66E4E"],
	["Moreno", "#805036"],
	["Oscuro", "#5A3624"],
]

const NOMBRES_ROSTROS := [
	"Clásico",
	"Ojos Verdes",
	"Ojos Azules",
	"Ojos Ámbar",
	"Rasgos Orientales",
]

const PREVIEWS_ROSTROS := [
	preload("res://modelos3d/personajes/Jugador/Face_Preview_0.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Preview_1.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Preview_2.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Preview_3.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Preview_4.png"),
]

const ICONOS_CATEGORIAS := {
	"cabello": preload("res://interfaz/pantallas/perfil/ico_cat_cabello.svg"),
	"rostro": preload("res://interfaz/pantallas/perfil/ico_cat_rostro.svg"),
	"camisa": preload("res://interfaz/pantallas/perfil/ico_cat_camisa.svg"),
	"chaqueta": preload("res://interfaz/pantallas/perfil/ico_cat_chaqueta.svg"),
	"espalda": preload("res://interfaz/pantallas/perfil/ico_cat_chaqueta.svg"),
	"cabeza": preload("res://interfaz/pantallas/perfil/ico_cat_cabeza.svg"),
	"cuello": preload("res://interfaz/pantallas/perfil/ico_cat_cuello.svg"),
	"pantalon": preload("res://interfaz/pantallas/perfil/ico_cat_pantalon.svg"),
	"zapatos": preload("res://interfaz/pantallas/perfil/ico_cat_zapatos.svg"),
	"boxers": preload("res://interfaz/pantallas/perfil/ico_cat_interior.svg"),
}
var _categoria_actual: String = "cabello"
var _arrastrando: bool = false
var _ultimo_x: float = 0.0
var _botones_tabs: Dictionary = {}
var _botones_poses: Dictionary = {}

const NOMBRES_PRENDAS := {
	"Camisa_Urbana": "Camisa Urbana",
	"Camiseta_Clasica": "Camiseta Clásica (Modular)",
	"Chaqueta_Chaleco_Mensajero": "Chaleco Mensajero",
	"Chaqueta_Maleta_Pantera": "Maleta Pantera (Pase Élite)",
	"Sombrero_Clasico": "Sombrero Clásico",
	"Pantalon_Jean": "Jean Clásico",
	"Jean_Clasico": "Jean Clásico (Modular)",
	"Pantalon_Pantera": "Pantalón Pantera (Pase Élite)",
	"Zapatilla": "Zapatillas Retro",
	"Zapatilla_NT": "Zapatillas NT (Pase Élite)",
}

const PREVIEWS_PRENDAS := {
	"Camiseta_Clasica": preload("res://modelos3d/personajes/Jugador/accesorios/previews/preview_camiseta_clasica.png"),
	"Jean_Clasico": preload("res://modelos3d/personajes/Jugador/accesorios/previews/preview_jean_clasico.png"),
	"Sombrero_Clasico": preload("res://modelos3d/personajes/Jugador/accesorios/previews/preview_sombrero_clasico.png"),
	"Zapatilla_NT": preload("res://modelos3d/personajes/Jugador/accesorios/previews/preview_zapatilla_nt.png"),
}

const ENCUADRES_CAMARA := {
	"full":     {"pos": Vector3(0.0, 1.05, 2.75), "look": Vector3(0.0, 0.92, 0.0)},
	"cabello":  {"pos": Vector3(0.0, 1.56, 1.05), "look": Vector3(0.0, 1.55, 0.0)},
	"rostro":   {"pos": Vector3(0.0, 1.56, 0.85), "look": Vector3(0.0, 1.55, 0.0)},
	"camisa":   {"pos": Vector3(0.0, 1.24, 1.50), "look": Vector3(0.0, 1.18, 0.0)},
	"chaqueta": {"pos": Vector3(0.0, 1.24, 1.50), "look": Vector3(0.0, 1.18, 0.0)},
	"espalda":  {"pos": Vector3(0.0, 1.24, -1.65), "look": Vector3(0.0, 1.18, 0.0)},
	"cabeza":   {"pos": Vector3(0.0, 1.66, 1.12), "look": Vector3(0.0, 1.63, 0.0)},
	"cuello":   {"pos": Vector3(0.0, 1.44, 0.95), "look": Vector3(0.0, 1.40, 0.0)},
	"pantalon": {"pos": Vector3(0.0, 0.65, 1.75), "look": Vector3(0.0, 0.56, 0.0)},
	"zapatos":  {"pos": Vector3(0.0, 0.28, 1.15), "look": Vector3(0.0, 0.12, 0.0)},
	"boxers":   {"pos": Vector3(0.0, 0.90, 1.35), "look": Vector3(0.0, 0.85, 0.0)},
}

func _ready() -> void:
	_cargar_apariencia_inicial()
	_configurar_preview_3d()
	_configurar_tabs()
	_configurar_colores_cabello()
	_configurar_poses()
	_conectar_botones()
	_refrescar_lista_opciones()
	_actualizar_resumen()
	_enfocar_camara("full", false)
	_animar_entrada()

func _process(delta: float) -> void:
	if _pivote_preview and not _arrastrando:
		_pivote_preview.rotation_degrees.y += delta * 6.0

func _cargar_apariencia_inicial() -> void:
	if has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		if "apariencia_jugador" in du and du.apariencia_jugador is Dictionary:
			_apariencia_borrador = du.apariencia_jugador.duplicate(true)

func _configurar_preview_3d() -> void:
	if not sub_viewport:
		return
	sub_viewport.own_world_3d = true
	sub_viewport.msaa_3d = Viewport.MSAA_2X

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.07, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.86, 1.0)
	env.ambient_light_energy = 0.95
	env_node.environment = env
	sub_viewport.add_child(env_node)

	_camara_3d = Camera3D.new()
	_camara_3d.fov = 38.0
	sub_viewport.add_child(_camara_3d)

	_pivote_preview = Node3D.new()
	_pivote_preview.rotation_degrees.y = 18.0
	sub_viewport.add_child(_pivote_preview)

	# Plataforma giratoria estilo showroom automotriz
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.62
	base_mesh.bottom_radius = 0.68
	base_mesh.height = 0.05
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.07, 0.08, 0.11, 1.0)
	base_mat.metallic = 0.7
	base_mat.roughness = 0.25
	var base_node := MeshInstance3D.new()
	base_node.mesh = base_mesh
	base_node.material_override = base_mat
	base_node.position = Vector3(0.0, -0.025, 0.0)
	_pivote_preview.add_child(base_node)

	var aro_mesh := TorusMesh.new()
	aro_mesh.inner_radius = 0.60
	aro_mesh.outer_radius = 0.625
	var aro_mat := StandardMaterial3D.new()
	aro_mat.albedo_color = Color(0.88, 0.68, 0.28, 1.0)
	aro_mat.emission_enabled = true
	aro_mat.emission = Color(0.88, 0.68, 0.28, 1.0)
	aro_mat.emission_energy_multiplier = 1.8
	var aro_node := MeshInstance3D.new()
	aro_node.mesh = aro_mesh
	aro_node.material_override = aro_mat
	aro_node.position = Vector3(0.0, 0.002, 0.0)
	_pivote_preview.add_child(aro_node)

	if ResourceLoader.exists(RUTA_MODELO):
		var packed := load(RUTA_MODELO) as PackedScene
		if packed:
			_modelo_preview = packed.instantiate() as Node3D
			if _modelo_preview:
				_modelo_preview.set_script(SCRIPT_SELECTOR)
				_modelo_preview.rotation_degrees.y = 180.0
				_pivote_preview.add_child(_modelo_preview)
				if _modelo_preview.has_method("aplicar_apariencia"):
					_modelo_preview.call("aplicar_apariencia", _apariencia_borrador)
				_reproducir_anim_preview(_anim_actual)

func _enfocar_camara(clave: String, animar: bool = true) -> void:
	if not _camara_3d or not ENCUADRES_CAMARA.has(clave):
		return
	var cfg: Dictionary = ENCUADRES_CAMARA[clave]
	var destino_pos: Vector3 = cfg["pos"]
	var destino_look: Vector3 = cfg["look"]
	var t_final := Transform3D(Basis.IDENTITY, destino_pos).looking_at(destino_look, Vector3.UP)
	if not animar:
		_camara_3d.transform = t_final
		return
	if _cam_tween and _cam_tween.is_running():
		_cam_tween.kill()
	_cam_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(_camara_3d, "transform", t_final, 0.45)

func _reproducir_anim_preview(anim_name: String) -> void:
	_anim_actual = anim_name
	_actualizar_estilos_poses()
	if not _modelo_preview:
		return
	var ap := _modelo_preview.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(anim_name):
		var anim := ap.get_animation(anim_name)
		if anim:
			anim.loop_mode = Animation.LOOP_LINEAR
		ap.play(anim_name, 0.2)

func _configurar_poses() -> void:
	if not pose_row:
		return
	for c in pose_row.get_children():
		c.queue_free()
	for p in [["Idle", "IDLE"], ["Idle_2", "IDLE 2"], ["caminar", "CAMINAR"], ["corriendo2", "CORRER"]]:
		var btn := Button.new()
		btn.text = p[1]
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", FONT_TITULO)
		btn.add_theme_font_size_override("font_size", 13)
		var aname: String = p[0]
		btn.pressed.connect(func(): _reproducir_anim_preview(aname))
		pose_row.add_child(btn)
		_botones_poses[aname] = btn
	_actualizar_estilos_poses()

func _actualizar_estilos_poses() -> void:
	for k in _botones_poses.keys():
		var btn := _botones_poses[k] as Button
		var activo: bool = (k == _anim_actual)
		btn.add_theme_stylebox_override("normal", _crear_estilo_boton(activo))
		btn.add_theme_stylebox_override("hover", _crear_estilo_boton(activo, true))
		btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.09, 1.0) if activo else Color(0.85, 0.88, 0.92, 0.95))

func _configurar_tabs() -> void:
	if not tabs_row:
		return
	for child in tabs_row.get_children():
		child.queue_free()
	var categorias := [
		["cabeza", "CABEZA"],
		["cabello", "CABELLO"],
		["cuello", "CUELLO"],
		["camisa", "CAMISA"],
		["chaqueta", "CHAQUETA"],
		["pantalon", "PANTALÓN"],
		["zapatos", "PIES"],
	]
	for cat in categorias:
		var btn := Button.new()
		btn.text = str(cat[1])
		btn.icon = ICONOS_CATEGORIAS.get(cat[0], null)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 74)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", FONT_TITULO)
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_constant_override("icon_max_width", 34)
		btn.add_theme_constant_override("h_separation", 16)
		var key: String = cat[0]
		btn.pressed.connect(func():
			_categoria_actual = key
			_actualizar_estilos_tabs()
			_refrescar_lista_opciones()
			_enfocar_camara(key, true)
		)
		tabs_row.add_child(btn)
		_botones_tabs[key] = btn
	_actualizar_estilos_tabs()

func _configurar_colores_cabello() -> void:
	_configurar_swatches_color(_categoria_actual == "rostro")

func _configurar_swatches_color(es_piel: bool) -> void:
	if label_color:
		label_color.text = "TONO DE PIEL" if es_piel else "COLOR DE CABELLO"
	if not color_swatches_row:
		return
	for c in color_swatches_row.get_children():
		c.queue_free()
	var clave_dic := "tono_piel" if es_piel else "color_cabello"
	var defecto := "#FFFFFF" if es_piel else "#C8CCD2"
	var paleta := TONOS_PIEL if es_piel else COLORES_CABELLO
	var color_sel := str(_apariencia_borrador.get(clave_dic, defecto)).to_upper()
	for par in paleta:
		var hex: String = par[1].to_upper()
		var sw := Button.new()
		sw.tooltip_text = par[0]
		sw.custom_minimum_size = Vector2(44, 44)
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.from_string(hex, Color.WHITE)
		var es_sel := (hex == color_sel)
		sb.set_border_width_all(3 if es_sel else 1)
		sb.border_color = Color(0.88, 0.68, 0.28, 1.0) if es_sel else Color(0.78, 0.81, 0.85, 0.35)
		sb.set_corner_radius_all(10)
		sw.add_theme_stylebox_override("normal", sb)
		sw.add_theme_stylebox_override("hover", sb)
		sw.add_theme_stylebox_override("pressed", sb)
		sw.pressed.connect(func():
			_apariencia_borrador[clave_dic] = hex
			if _modelo_preview and _modelo_preview.has_method("aplicar_apariencia"):
				_modelo_preview.call("aplicar_apariencia", _apariencia_borrador)
			_configurar_swatches_color(es_piel)
		)
		color_swatches_row.add_child(sw)

func _actualizar_estilos_tabs() -> void:
	for key in _botones_tabs.keys():
		var btn := _botones_tabs[key] as Button
		var activo: bool = (key == _categoria_actual)
		btn.add_theme_stylebox_override("normal", _crear_estilo_boton(activo))
		btn.add_theme_stylebox_override("hover", _crear_estilo_boton(activo, true))
		btn.add_theme_stylebox_override("pressed", _crear_estilo_boton(true))
		btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.09, 1.0) if activo else Color(0.88, 0.90, 0.94, 0.95))

func _conectar_botones() -> void:
	if btn_cerrar:
		btn_cerrar.pressed.connect(func(): _cerrar(false))
	if btn_guardar:
		btn_guardar.pressed.connect(_on_guardar_pressed)
	if btn_vista_completa:
		btn_vista_completa.add_theme_stylebox_override("normal", _crear_estilo_boton(false))
		btn_vista_completa.add_theme_stylebox_override("hover", _crear_estilo_boton(false, true))
		btn_vista_completa.pressed.connect(func(): _enfocar_camara("full", true))
	if preview_container:
		preview_container.gui_input.connect(_on_preview_gui_input)

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_arrastrando = event.pressed
		_ultimo_x = event.position.x
	elif event is InputEventMouseMotion and _arrastrando and _pivote_preview:
		var dx: float = event.position.x - _ultimo_x
		_ultimo_x = event.position.x
		_pivote_preview.rotation_degrees.y += dx * 0.55
	elif event is InputEventScreenTouch:
		_arrastrando = event.pressed
		_ultimo_x = event.position.x
	elif event is InputEventScreenDrag and _pivote_preview:
		_pivote_preview.rotation_degrees.y += event.relative.x * 0.55

func _refrescar_lista_opciones() -> void:
	if color_cabello_box:
		var mostrar_swatches := (_categoria_actual == "cabello" or _categoria_actual == "rostro")
		color_cabello_box.visible = mostrar_swatches
		if mostrar_swatches:
			_configurar_swatches_color(_categoria_actual == "rostro")
	if not grid_opciones:
		return
	for c in grid_opciones.get_children():
		c.queue_free()

	var es_cabello := (_categoria_actual == "cabello")
	var es_rostro := (_categoria_actual == "rostro")
	grid_opciones.columns = 4 if es_cabello else 2

	var opciones := _obtener_opciones_categoria(_categoria_actual)
	for op in opciones:
		var val_str := str(op["value"])
		var preview_tex: Texture2D = PREVIEWS_PRENDAS.get(val_str, null)
		var tiene_preview := (preview_tex != null)
		var btn := Button.new()
		btn.text = "" if (es_rostro or tiene_preview) else str(op["label"])
		btn.tooltip_text = str(op["label"])
		btn.custom_minimum_size = Vector2(0, 78 if es_cabello else (240 if es_rostro else (210 if tiene_preview else 68)))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var slot_clave := str(op.get("slot", _categoria_actual))
		var seleccionado: bool = (_apariencia_borrador.get(slot_clave) == op["value"])
		if es_rostro:
			var r_idx := int(op["value"])
			if r_idx >= 0 and r_idx < PREVIEWS_ROSTROS.size():
				var tr := TextureRect.new()
				tr.texture = PREVIEWS_ROSTROS[r_idx]
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				tr.offset_left = 6
				tr.offset_top = 6
				tr.offset_right = -6
				tr.offset_bottom = -6
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(tr)
		elif tiene_preview:
			var vb := VBoxContainer.new()
			vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			vb.offset_left = 8
			vb.offset_top = 8
			vb.offset_right = -8
			vb.offset_bottom = -8
			vb.add_theme_constant_override("separation", 6)
			vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tr_p := TextureRect.new()
			tr_p.texture = preview_tex
			tr_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tr_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(tr_p)
			var lbl_p := Label.new()
			lbl_p.text = str(op["label"])
			lbl_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_p.add_theme_font_override("font", FONT_CUERPO)
			lbl_p.add_theme_font_size_override("font_size", 18)
			lbl_p.add_theme_color_override("font_color", Color(0.06, 0.07, 0.09, 1.0) if seleccionado else Color(0.92, 0.94, 0.97, 0.96))
			lbl_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(lbl_p)
			btn.add_child(vb)
		btn.add_theme_font_override("font", FONT_TITULO if es_cabello else FONT_CUERPO)
		btn.add_theme_font_size_override("font_size", 28 if es_cabello else 21)
		btn.add_theme_stylebox_override("normal", _crear_estilo_boton(seleccionado))
		btn.add_theme_stylebox_override("hover", _crear_estilo_boton(seleccionado, true))
		btn.add_theme_stylebox_override("pressed", _crear_estilo_boton(true))
		btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.09, 1.0) if seleccionado else Color(0.92, 0.94, 0.97, 0.96))
		btn.mouse_entered.connect(func():
			btn.pivot_offset = btn.size * 0.5
			create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(btn, "scale", Vector2(1.02, 1.02), 0.12)
		)
		btn.mouse_exited.connect(func():
			btn.pivot_offset = btn.size * 0.5
			create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(btn, "scale", Vector2.ONE, 0.12)
		)
		var val = op["value"]
		var slot_dest := str(op.get("slot", _categoria_actual))
		btn.pressed.connect(func():
			_apariencia_borrador[slot_dest] = val
			if _modelo_preview and _modelo_preview.has_method("aplicar_apariencia"):
				_modelo_preview.call("aplicar_apariencia", _apariencia_borrador)
			_actualizar_resumen()
			_refrescar_lista_opciones()
		)
		grid_opciones.add_child(btn)

func _obtener_opciones_categoria(cat: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	match cat:
		"cabello":
			res.append({"label": "Ø", "value": -1})
			var count := 14
			if _modelo_preview and _modelo_preview.has_method("_obtener_nodos_prefijo"):
				var encontrados: Array = _modelo_preview.call("_obtener_nodos_prefijo", "Cabello_")
				if not encontrados.is_empty():
					count = encontrados.size()
			for i in range(count):
				res.append({"label": str(i + 1), "value": i})
		"rostro":
			for i in range(NOMBRES_ROSTROS.size()):
				res.append({"label": NOMBRES_ROSTROS[i], "value": i})
		"camisa":
			res.append({"label": "Sin Camisa", "value": "ninguna"})
			for nombre in _descubrir_nombres("Camisa_", ["Camisa_Urbana"]):
				res.append({"label": NOMBRES_PRENDAS.get(nombre, nombre.replace("_", " ")), "value": nombre})
			res.append({"label": NOMBRES_PRENDAS.get("Camiseta_Clasica", "Camiseta Clásica (Modular)"), "value": "Camiseta_Clasica"})
		"chaqueta":
			res.append({"label": "Sin Chaqueta", "value": "ninguna"})
			for nombre in _descubrir_nombres("Chaqueta_", ["Chaqueta_Chaleco_Mensajero"]):
				res.append({"label": NOMBRES_PRENDAS.get(nombre, nombre.replace("_", " ")), "value": nombre})
			var du := get_node_or_null("/root/DatosUsuario")
			var es_owner: bool = du != null and du.has_method("es_creador_principal") and du.es_creador_principal()
			var desbloqueado: bool = du != null and "accesorios_desbloqueados" in du and "Chaqueta_Maleta_Pantera" in du.accesorios_desbloqueados
			if es_owner or desbloqueado:
				res.append({"label": NOMBRES_PRENDAS.get("Chaqueta_Maleta_Pantera", "Maleta Pantera"), "value": "Chaqueta_Maleta_Pantera", "slot": "espalda"})
				res.append({"label": "Sin Mochila", "value": "ninguna", "slot": "espalda"})
		"cuello":
			res.append({"label": "Sin Accesorio de Cuello", "value": "ninguno"})
		"espalda":
			res.append({"label": "Sin Mochila", "value": "ninguna"})
			var du := get_node_or_null("/root/DatosUsuario")
			var es_owner: bool = du != null and du.has_method("es_creador_principal") and du.es_creador_principal()
			var desbloqueado: bool = du != null and "accesorios_desbloqueados" in du and "Chaqueta_Maleta_Pantera" in du.accesorios_desbloqueados
			if es_owner or desbloqueado:
				res.append({"label": NOMBRES_PRENDAS.get("Chaqueta_Maleta_Pantera", "Maleta Pantera"), "value": "Chaqueta_Maleta_Pantera"})
		"cabeza":
			res.append({"label": "Sin Sombrero", "value": "ninguna"})
			res.append({"label": NOMBRES_PRENDAS.get("Sombrero_Clasico", "Sombrero Clásico"), "value": "Sombrero_Clasico"})
		"pantalon":
			res.append({"label": "Sin Pantalón", "value": "ninguno"})
			for nombre in _descubrir_nombres("Pantalon_", ["Pantalon_Jean"]):
				res.append({"label": NOMBRES_PRENDAS.get(nombre, nombre.replace("_", " ")), "value": nombre})
			res.append({"label": NOMBRES_PRENDAS.get("Jean_Clasico", "Jean Clásico (Modular)"), "value": "Jean_Clasico"})
			var du_p := get_node_or_null("/root/DatosUsuario")
			var es_owner_p: bool = du_p != null and du_p.has_method("es_creador_principal") and du_p.es_creador_principal()
			var desb_p: bool = du_p != null and "accesorios_desbloqueados" in du_p and "Pantalon_Pantera" in du_p.accesorios_desbloqueados
			if es_owner_p or desb_p:
				res.append({"label": NOMBRES_PRENDAS.get("Pantalon_Pantera", "Pantalón Pantera"), "value": "Pantalon_Pantera"})
		"zapatos":
			res.append({"label": "Descalzo", "value": "ninguno"})
			res.append({"label": "Zapatillas Retro", "value": "Zapatilla"})
			var du_z := get_node_or_null("/root/DatosUsuario")
			var es_owner_z: bool = du_z != null and du_z.has_method("es_creador_principal") and du_z.es_creador_principal()
			var desb_z: bool = du_z != null and "accesorios_desbloqueados" in du_z and "Zapatilla_NT" in du_z.accesorios_desbloqueados
			if es_owner_z or desb_z:
				res.append({"label": NOMBRES_PRENDAS.get("Zapatilla_NT", "Zapatillas NT (Pase Élite)"), "value": "Zapatilla_NT"})
		"boxers":
			res.append({"label": "Bóxers Clásicos", "value": true})
			res.append({"label": "Sin Bóxers", "value": false})
	return res

func _descubrir_nombres(prefijo: String, respaldo: Array[String]) -> Array[String]:
	var salida: Array[String] = []
	if _modelo_preview and _modelo_preview.has_method("_obtener_nodos_prefijo"):
		var nodos: Array = _modelo_preview.call("_obtener_nodos_prefijo", prefijo)
		for n in nodos:
			if n is Node and not salida.has(n.name):
				salida.append(n.name)
	if salida.is_empty():
		return respaldo
	return salida

func _actualizar_resumen() -> void:
	if not label_resumen:
		return
	var cab: int = int(_apariencia_borrador.get("cabello", 12))
	var cab_txt: String = "Sin cabello" if cab < 0 else "Cabello %d" % (cab + 1)
	var ros_idx: int = clampi(int(_apariencia_borrador.get("rostro", 0)), 0, NOMBRES_ROSTROS.size() - 1)
	var ros_txt: String = NOMBRES_ROSTROS[ros_idx]
	var cam_txt: String = NOMBRES_PRENDAS.get(str(_apariencia_borrador.get("camisa", "ninguna")), "Sin camisa")
	var cha_val: String = str(_apariencia_borrador.get("chaqueta", "ninguna"))
	var cha_txt: String = "Sin chaqueta" if cha_val == "ninguna" else NOMBRES_PRENDAS.get(cha_val, cha_val.replace("_", " "))
	var pan_txt: String = NOMBRES_PRENDAS.get(str(_apariencia_borrador.get("pantalon", "ninguno")), "Sin pantalón")
	var zap_txt: String = "Descalzo" if str(_apariencia_borrador.get("zapatos", "ninguno")) == "ninguno" else "Zapatillas"
	label_resumen.text = "%s  •  %s  •  %s  •  %s  •  %s  •  %s" % [cab_txt, ros_txt, cam_txt, cha_txt, pan_txt, zap_txt]

func _crear_estilo_boton(activo: bool, hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if activo:
		sb.bg_color = Color(0.92, 0.73, 0.34, 0.96) if hover else Color(0.88, 0.68, 0.28, 0.92)
		sb.border_color = Color(1.0, 0.9, 0.65, 0.95)
	else:
		sb.bg_color = Color(0.13, 0.16, 0.21, 0.90) if hover else Color(0.08, 0.09, 0.11, 0.84)
		sb.border_color = Color(0.78, 0.81, 0.85, 0.38 if hover else 0.20)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _on_guardar_pressed() -> void:
	if has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		if du.has_method("actualizar_apariencia_jugador"):
			du.call("actualizar_apariencia_jugador", _apariencia_borrador, true)
	_cerrar(true)

func _animar_entrada() -> void:
	if root_vbox:
		root_vbox.pivot_offset = root_vbox.size * 0.5
		root_vbox.modulate.a = 0.0
		root_vbox.scale = Vector2(0.95, 0.95)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(root_vbox, "modulate:a", 1.0, 0.28)
		tw.tween_property(root_vbox, "scale", Vector2.ONE, 0.30)

func _cerrar(guardado: bool) -> void:
	vestier_cerrado.emit(guardado)
	if root_vbox:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(root_vbox, "modulate:a", 0.0, 0.18)
		tw.tween_property(root_vbox, "scale", Vector2(0.96, 0.96), 0.18)
		await tw.finished
	queue_free()
