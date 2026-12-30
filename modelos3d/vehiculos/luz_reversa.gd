# luz_reversa.gd - Sistema de luz de reversa con glow mask + lightmask en suelo (0 luces 3D reales)
# Reutiliza las texturas de Nano Banana y los shaders aditivos existentes.
@tool
extends Node3D

const SHADER_GLOW_PATH := "res://shaders/vehiculos/luz_brillo_direccional.gdshader"
const SHADER_SUELO_PATH := "res://shaders/vehiculos/luz_proyector_suelo.gdshader"
const TEX_GLOW_MASK := "res://modelos3d/vehiculos/texturas_luces/turn_signal_glow_mask.jpg"
const TEX_SUELO_MASK := "res://modelos3d/vehiculos/texturas_luces/headlight_lightmask_suelo.jpg"

@export_group("Configuración Luz de Reversa")
@export var color_reversa: Color = Color(0.94, 0.97, 1.0, 1.0)
@export var color_nucleo: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var intensidad_glow: float = 1.65
@export var tamano_glow: float = 0.40
@export var usar_proyector_suelo: bool = true
@export var usar_glow_billboard: bool = true
@export var ancho_suelo: float = 5.4
@export var largo_suelo: float = 6.2
@export var intensidad_suelo: float = 0.44
@export var offset_suelo_atras: float = 2.6
@export var conductor_presente: bool = false

@export_group("Marcadores / Nodos")
@export var marcadores_reversa: Array[NodePath] = []
@export var mallas_emision: Array[NodePath] = []
@export var energia_emision: float = 4.2
@export var nodos_extra: Array[NodePath] = []

var _glows: Array[MeshInstance3D] = []
var _materiales_emision: Array[StandardMaterial3D] = []
var _mesh_suelo: MeshInstance3D = null
var _encendida: bool = false
var _forzar_estado: int = -1 # -1 = auto, 0 = off, 1 = on


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_crear_visuales()
	_preparar_mallas_emision()
	_aplicar(false, true)


func _preparar_mallas_emision() -> void:
	_materiales_emision.clear()
	for path in mallas_emision:
		if path.is_empty():
			continue
		var mi := get_node_or_null(path) as MeshInstance3D
		if not is_instance_valid(mi) and get_parent() and get_parent().get_parent():
			var base_name := str(path).get_file()
			if not base_name.is_empty():
				mi = get_parent().get_parent().find_child(base_name, true, false) as MeshInstance3D
		if not is_instance_valid(mi) or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var base_mat := mi.get_active_material(0)
		var mat_em := (base_mat.duplicate() as StandardMaterial3D) if base_mat is StandardMaterial3D else StandardMaterial3D.new()
		mat_em.emission_enabled = true
		mat_em.emission = color_reversa
		if mat_em.albedo_texture != null:
			mat_em.emission_texture = mat_em.albedo_texture
			mat_em.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		mat_em.emission_energy_multiplier = 0.0
		mi.set_surface_override_material(0, mat_em)
		_materiales_emision.append(mat_em)


func _crear_visuales() -> void:
	for g in _glows:
		if is_instance_valid(g):
			g.queue_free()
	_glows.clear()
	if is_instance_valid(_mesh_suelo):
		_mesh_suelo.queue_free()
		_mesh_suelo = null

	var mat_glow: ShaderMaterial = null
	if ResourceLoader.exists(SHADER_GLOW_PATH):
		mat_glow = ShaderMaterial.new()
		mat_glow.shader = load(SHADER_GLOW_PATH) as Shader
		mat_glow.render_priority = 5
		mat_glow.set_shader_parameter("color_luz", color_reversa)
		mat_glow.set_shader_parameter("color_nucleo", color_nucleo)
		mat_glow.set_shader_parameter("intensidad", intensidad_glow)
		mat_glow.set_shader_parameter("contraste", 1.15)
		mat_glow.set_shader_parameter("modo_billboard", true)
		mat_glow.set_shader_parameter("direccional_frente", false)
		if ResourceLoader.exists(TEX_GLOW_MASK):
			mat_glow.set_shader_parameter("usar_textura_mask", true)
			mat_glow.set_shader_parameter("textura_mask", load(TEX_GLOW_MASK) as Texture2D)

	var quad := QuadMesh.new()
	quad.size = Vector2(tamano_glow, tamano_glow)

	var markers: Array[Node3D] = []
	for path in marcadores_reversa:
		if not path.is_empty():
			var n := get_node_or_null(path) as Node3D
			if is_instance_valid(n):
				markers.append(n)
	if markers.is_empty():
		for ch in get_children():
			if ch is Marker3D or ch is Node3D:
				markers.append(ch as Node3D)

	for m in markers:
		if usar_glow_billboard and mat_glow != null:
			var mi := MeshInstance3D.new()
			mi.name = "luz_cono_reversa_" + m.name
			mi.mesh = quad
			mi.material_override = mat_glow
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			m.add_child(mi)
			_glows.append(mi)

	# Pequeño lightmask aditivo en el suelo detrás del vehículo (0 luces 3D)
	if usar_proyector_suelo and ResourceLoader.exists(SHADER_SUELO_PATH) and not markers.is_empty():
		var mat_suelo := ShaderMaterial.new()
		mat_suelo.shader = load(SHADER_SUELO_PATH) as Shader
		mat_suelo.render_priority = 3
		mat_suelo.set_shader_parameter("color_baja", color_reversa)
		mat_suelo.set_shader_parameter("color_nucleo", color_nucleo)
		mat_suelo.set_shader_parameter("intensidad", intensidad_suelo)
		mat_suelo.set_shader_parameter("contraste", 1.05)
		mat_suelo.set_shader_parameter("radio_suavizado", 0.018)
		if ResourceLoader.exists(TEX_SUELO_MASK):
			mat_suelo.set_shader_parameter("usar_textura_lightmask", true)
			mat_suelo.set_shader_parameter("textura_lightmask", load(TEX_SUELO_MASK) as Texture2D)

		var suma_z := 0.0
		var suma_x := 0.0
		for m in markers:
			suma_x += m.position.x
			suma_z += m.position.z
		var cx := suma_x / float(markers.size())
		var cz := suma_z / float(markers.size())

		var plano := PlaneMesh.new()
		plano.size = Vector2(ancho_suelo, largo_suelo)
		_mesh_suelo = MeshInstance3D.new()
		_mesh_suelo.name = "luz_cono_reversa_suelo"
		_mesh_suelo.mesh = plano
		_mesh_suelo.material_override = mat_suelo
		_mesh_suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Rotar 180° en Y para proyectar hacia atrás (+Z local)
		_mesh_suelo.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_mesh_suelo.position = Vector3(cx, 0.032, cz + offset_suelo_atras)
		_mesh_suelo.visible = false
		add_child(_mesh_suelo)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var reversa_on := false
	if _forzar_estado == 1:
		reversa_on = true
	elif _forzar_estado == 0:
		reversa_on = false
	elif conductor_presente:
		var iv := get_node_or_null("/root/InputVehiculo")
		if is_instance_valid(iv):
			if iv.has_method("esta_en_reversa"):
				reversa_on = bool(iv.call("esta_en_reversa"))
			elif "marcha_actual" in iv:
				reversa_on = int(iv.get("marcha_actual")) == 1

	_aplicar(reversa_on, false)


func _aplicar(encendido: bool, forzar: bool) -> void:
	if not forzar and _encendida == encendido:
		return
	_encendida = encendido

	for g in _glows:
		if is_instance_valid(g):
			g.visible = encendido
	if is_instance_valid(_mesh_suelo):
		_mesh_suelo.visible = encendido
		if encendido:
			_mesh_suelo.set_instance_shader_parameter("inst_intensidad", 1.0)
			_mesh_suelo.set_instance_shader_parameter("inst_altura_factor", 1.0)
			_mesh_suelo.set_instance_shader_parameter("inst_corte_t", 1.0)

	for path in nodos_extra:
		var n := get_node_or_null(path) as Node3D
		if is_instance_valid(n):
			n.visible = encendido

	var em_energy := energia_emision if encendido else 0.0
	for mat_em in _materiales_emision:
		if is_instance_valid(mat_em):
			mat_em.emission = color_reversa
			mat_em.emission_energy_multiplier = em_energy


func set_conductor_presente(presente: bool) -> void:
	conductor_presente = presente
	if not presente:
		_forzar_estado = -1
		_aplicar(false, true)


func forzar_encendido() -> void:
	_forzar_estado = 1
	_aplicar(true, true)


func forzar_apagado() -> void:
	_forzar_estado = 0
	_aplicar(false, true)


func modo_automatico() -> void:
	_forzar_estado = -1
