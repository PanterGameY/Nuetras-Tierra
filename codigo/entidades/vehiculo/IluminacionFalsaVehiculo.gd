# ═══════════════════════════════════════════════════════════════════════════════
# IluminacionFalsaVehiculo.gd
# Controlador ultra-ligero por vehículo del Sistema de Iluminación Avanzada Falsa.
# - Actualiza la paleta atmosférica (sol/cielo/horizonte/suelo) UNA sola vez en
#   los ShaderMaterials únicos (~1 Hz, ~8 materiales en vez de cientos de mallas).
# - Solo usa 2 instance uniforms ligeros (inst_bake_dir_weights e inst_veh_y_range)
#   y únicamente los reenvía cuando el vehículo gira o cambia de altura (> 0.08m).
# ═══════════════════════════════════════════════════════════════════════════════
extends Node
class_name IluminacionFalsaVehiculo

@export var baked_shadow_texture: Texture2D = null
@export_range(0.0, 1.0) var shadow_strength: float = 0.90
@export_range(0.0, 1.0) var ao_strength: float = 0.95
@export_range(0.0, 1.0) var gi_strength: float = 0.24

var _meshes_pbr: Array[MeshInstance3D] = []
var _materiales_unicos: Array[ShaderMaterial] = []
var _height_range: Vector2 = Vector2(0.0, 2.5)
var _inicializado: bool = false
var _ultimo_dir_weights: Vector3 = Vector3(-99.0, -99.0, -99.0)
var _ultimo_base_y: float = -99999.0
var _refresh_frame: int = -1


func _ready() -> void:
	call_deferred("refresh_materials")


func set_baked_shadow_texture(tex: Texture2D) -> void:
	baked_shadow_texture = tex
	call_deferred("refresh_materials")


func refresh_materials() -> void:
	var frame_now := Engine.get_process_frames()
	if _refresh_frame == frame_now and _inicializado:
		return
	_refresh_frame = frame_now
	var veh := get_parent() as Node3D
	if not is_instance_valid(veh):
		return

	_meshes_pbr.clear()
	_materiales_unicos.clear()
	var mats_vistos: Dictionary = {}

	var inv_root := veh.global_transform.affine_inverse()
	var min_y: float = 9999.0
	var max_y: float = -9999.0
	var tiene_y := false

	var pila: Array[Node] = [veh]
	while not pila.is_empty():
		var actual: Node = pila.pop_back()
		if actual is MeshInstance3D:
			var mi := actual as MeshInstance3D
			var n := mi.name.to_lower()
			if not n.contains("sombra") and mi.mesh != null:
				var rel: Transform3D = inv_root * mi.global_transform
				var ab: AABB = rel * mi.mesh.get_aabb()
				if ab.size.length_squared() > 0.0001:
					min_y = minf(min_y, ab.position.y)
					max_y = maxf(max_y, ab.position.y + ab.size.y)
					tiene_y = true

				if _recolectar_materiales_compatibles(mi, mats_vistos):
					_meshes_pbr.append(mi)
		for hijo in actual.get_children():
			pila.append(hijo)

	if tiene_y and (max_y - min_y) > 0.25:
		_height_range = Vector2(min_y, max_y)
	else:
		_height_range = Vector2(0.0, 2.5)

	if baked_shadow_texture != null:
		for sm in _materiales_unicos:
			sm.set_shader_parameter("bake_shadow_strength", shadow_strength)
			sm.set_shader_parameter("bake_ao_strength", ao_strength)
			sm.set_shader_parameter("bake_gi_strength", gi_strength)

	_ultimo_dir_weights = Vector3(-99.0, -99.0, -99.0)
	_ultimo_base_y = -99999.0
	_inicializado = true


func actualizar_paleta_atmosfera(
	sun_world: Vector3,
	sky_col: Color,
	horizon_col: Color,
	ground_col: Color,
	sun_col: Color,
	sol_intensidad: float
) -> void:
	if not _inicializado:
		refresh_materials()

	for i in range(_materiales_unicos.size() - 1, -1, -1):
		var sm := _materiales_unicos[i]
		if not is_instance_valid(sm):
			_materiales_unicos.remove_at(i)
			continue
		sm.set_shader_parameter("bake_sun_world", sun_world)
		sm.set_shader_parameter("bake_sky_color", sky_col)
		sm.set_shader_parameter("bake_horizon_color", horizon_col)
		sm.set_shader_parameter("bake_ground_color", ground_col)
		sm.set_shader_parameter("bake_sun_color", sun_col)
		sm.set_shader_parameter("bake_sol_intensidad", sol_intensidad)


func actualizar_instancias_ligero(dir_weights: Vector3) -> void:
	if not _inicializado:
		refresh_materials()

	var veh := get_parent() as Node3D
	if not is_instance_valid(veh):
		return

	var veh_base_y: float = veh.global_position.y + _height_range.x
	var veh_height: float = maxf(_height_range.y - _height_range.x, 0.5)
	var cambio_dir := dir_weights.distance_squared_to(_ultimo_dir_weights) > 0.0012
	var cambio_y := absf(veh_base_y - _ultimo_base_y) > 0.08
	if not cambio_dir and not cambio_y:
		return

	if cambio_dir:
		_ultimo_dir_weights = dir_weights
	if cambio_y:
		_ultimo_base_y = veh_base_y

	var y_range := Vector2(veh_base_y, veh_height)
	for i in range(_meshes_pbr.size() - 1, -1, -1):
		var mi := _meshes_pbr[i]
		if not is_instance_valid(mi):
			_meshes_pbr.remove_at(i)
			continue
		if cambio_dir:
			mi.set_instance_shader_parameter("inst_bake_dir_weights", dir_weights)
		if cambio_y:
			mi.set_instance_shader_parameter("inst_veh_y_range", y_range)


func _es_shader_compatible(shader: Shader) -> bool:
	if shader == null:
		return false
	var p := shader.resource_path
	return p.ends_with("vehiculo_pbr_horneado.gdshader") or p.ends_with("Carroceria.gdshader")


func _recolectar_materiales_compatibles(mi: MeshInstance3D, vistos: Dictionary) -> bool:
	var compatible := false
	if mi.material_override is ShaderMaterial:
		var sm := mi.material_override as ShaderMaterial
		if _es_shader_compatible(sm.shader):
			compatible = true
			var id := sm.get_instance_id()
			if not vistos.has(id):
				vistos[id] = true
				_materiales_unicos.append(sm)
	elif mi.mesh != null:
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			if mat is ShaderMaterial:
				var sm_s := mat as ShaderMaterial
				if _es_shader_compatible(sm_s.shader):
					compatible = true
					var id_s := sm_s.get_instance_id()
					if not vistos.has(id_s):
						vistos[id_s] = true
						_materiales_unicos.append(sm_s)
	return compatible
