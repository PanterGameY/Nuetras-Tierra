# ═══════════════════════════════════════════════════════════════════════════════
# AutoIluminacionVehiculo.gd
# Sistema universal de sombras falsas e iluminación para TODOS los vehículos.
# - Agrega automáticamente IluminacionFalsaVehiculo (C++) si el vehículo no lo tiene.
# - Genera una sombra de contacto analítica en el suelo basada en el AABB real.
# - Coloca discos de oclusión bajo cada llanta/rueda detectada.
# - Respeta automáticamente SettingsManager.current_sombras (0 = apagadas).
# - Respeta vehículos que ya tengan sombra horneada (ej. T800 con SombraContactoSuelo).
# ═══════════════════════════════════════════════════════════════════════════════
extends Node

const SHADER_VEHICULO_PBR := "res://shaders/vehiculos/vehiculo_pbr_horneado.gdshader"
const SHADER_SOMBRA_UNIVERSAL := "res://shaders/vehiculos/sombra_suelo_universal.gdshader"
const SHADER_SOMBRA_LLANTA := "res://shaders/vehiculos/sombra_llanta_universal.gdshader"

var _shader_vehiculo_pbr: Shader
var _mat_sombra_chasis: ShaderMaterial
var _mat_sombra_llanta: ShaderMaterial
var _ultimo_estado_sombras := -1
var _vehiculos_procesados: Dictionary = {}
var _cache_materiales: Dictionary = {}

func _ready() -> void:
	if ResourceLoader.exists(SHADER_VEHICULO_PBR):
		_shader_vehiculo_pbr = load(SHADER_VEHICULO_PBR)
	if ResourceLoader.exists(SHADER_SOMBRA_UNIVERSAL):
		_mat_sombra_chasis = ShaderMaterial.new()
		_mat_sombra_chasis.shader = load(SHADER_SOMBRA_UNIVERSAL)
	if ResourceLoader.exists(SHADER_SOMBRA_LLANTA):
		_mat_sombra_llanta = ShaderMaterial.new()
		_mat_sombra_llanta.shader = load(SHADER_SOMBRA_LLANTA)

	get_tree().node_added.connect(_on_node_added)
	call_deferred("_escanear_vehiculos_existentes")

func _process(_delta: float) -> void:
	var sombras_on := _sombras_activas()
	var estado := 1 if sombras_on else 0
	if estado != _ultimo_estado_sombras:
		_ultimo_estado_sombras = estado
		_actualizar_visibilidad_todas(sombras_on)

func _sombras_activas() -> bool:
	var sm = get_node_or_null("/root/SettingsManager")
	if sm and "current_sombras" in sm:
		return int(sm.current_sombras) > 0
	return true

func _escanear_vehiculos_existentes() -> void:
	for n in get_tree().get_nodes_in_group("Vehiculo"):
		if n is Node3D:
			aplicar_a_vehiculo(n)

func _on_node_added(node: Node) -> void:
	if node is Node3D and node.is_in_group("Vehiculo"):
		call_deferred("aplicar_a_vehiculo", node)

func aplicar_a_vehiculo(vehiculo: Node3D) -> void:
	if not is_instance_valid(vehiculo):
		return
	var id := vehiculo.get_instance_id()
	if _vehiculos_procesados.has(id):
		return
	_vehiculos_procesados[id] = true

	# 1. Convertir StandardMaterial3D opacos al shader PBR universal (AO bajos + GI + Fresnel)
	if _shader_vehiculo_pbr != null:
		_convertir_materiales_vehiculo(vehiculo)

	# 2. Asegurar nodo C++ IluminacionFalsaVehiculo (si existe en este motor)
	var ilum: Node = vehiculo.get_node_or_null("IluminacionFalsaVehiculo")
	if ilum == null and ClassDB.class_exists("IluminacionFalsaVehiculo"):
		ilum = ClassDB.instantiate("IluminacionFalsaVehiculo")
		if ilum:
			ilum.name = "IluminacionFalsaVehiculo"
			vehiculo.add_child(ilum)

	# 2b. Si este vehículo NO tiene textura horneada propia, asegurar que ningún
	#     ShaderMaterial compartido (ej. Carroceria.tres) muestre el horneado de otro vehículo (ej. T800).
	var tiene_bake_propio: bool = (ilum != null and ilum.get("baked_shadow_texture") != null)
	if not tiene_bake_propio:
		_desactivar_bake_en_materiales_compartidos(vehiculo)

	# 2. Si el vehículo NO tiene ya una sombra horneada (ej. SombraContactoSuelo),
	#    crear sombra analítica universal + discos de contacto bajo cada rueda.
	var sombra_horneada := vehiculo.get_node_or_null("SombraContactoSuelo")
	var sombras_on := _sombras_activas()
	if sombra_horneada != null:
		sombra_horneada.visible = sombras_on
	elif _mat_sombra_chasis != null and vehiculo.get_node_or_null("SombraContactoUniversal") == null:
		var aabb_info := _calcular_aabb_local(vehiculo)
		if aabb_info.has_aabb:
			var aabb: AABB = aabb_info.aabb
			var centro_x := aabb.position.x + aabb.size.x * 0.5
			var centro_z := aabb.position.z + aabb.size.z * 0.5
			var base_y := aabb.position.y + 0.035

			var mesh_sombra := MeshInstance3D.new()
			mesh_sombra.name = "SombraContactoUniversal"
			var plano := PlaneMesh.new()
			plano.size = Vector2(max(aabb.size.x * 1.48, 1.4), max(aabb.size.z * 1.38, 1.8))
			mesh_sombra.mesh = plano
			mesh_sombra.material_override = _mat_sombra_chasis
			mesh_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh_sombra.position = Vector3(centro_x, base_y, centro_z)
			mesh_sombra.visible = sombras_on
			vehiculo.add_child(mesh_sombra)

			if _mat_sombra_llanta != null:
				_crear_sombras_llantas(vehiculo, base_y + 0.005, sombras_on)

	if ilum != null and ilum.has_method("refresh_materials"):
		ilum.call_deferred("refresh_materials")

func _desactivar_bake_en_materiales_compartidos(vehiculo: Node3D) -> void:
	var pila: Array[Node] = [vehiculo]
	while not pila.is_empty():
		var actual: Node = pila.pop_back()
		if actual is MeshInstance3D:
			var mi := actual as MeshInstance3D
			if mi.material_override is ShaderMaterial:
				var sm := mi.material_override as ShaderMaterial
				if sm.get_shader_parameter("activar_raytrace_falso") == true:
					var dup := sm.duplicate() as ShaderMaterial
					dup.set_shader_parameter("activar_raytrace_falso", false)
					mi.material_override = dup
			elif mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var mat := mi.get_surface_override_material(s)
					if mat == null:
						mat = mi.mesh.surface_get_material(s)
					if mat is ShaderMaterial:
						var sm_s := mat as ShaderMaterial
						if sm_s.get_shader_parameter("activar_raytrace_falso") == true:
							var dup_s := sm_s.duplicate() as ShaderMaterial
							dup_s.set_shader_parameter("activar_raytrace_falso", false)
							mi.set_surface_override_material(s, dup_s)
		for hijo in actual.get_children():
			pila.append(hijo)

func _convertir_materiales_vehiculo(vehiculo: Node3D) -> void:
	var pila: Array[Node] = [vehiculo]
	while not pila.is_empty():
		var actual: Node = pila.pop_back()
		if actual is MeshInstance3D:
			var mi := actual as MeshInstance3D
			var n: String = mi.name.to_lower()
			var es_excluido := (
				n.contains("sombra") or n.contains("vidrio") or n.contains("cristal")
				or n.contains("parabrisas") or n.contains("ventana") or n.contains("glass")
				or n.contains("luz_cono") or n.contains("espejo") or n.contains("retrovisor")
			)
			if not es_excluido and mi.mesh != null:
				if mi.material_override is StandardMaterial3D:
					var conv := _obtener_shader_mat_desde_std(mi.material_override as StandardMaterial3D)
					if conv != null:
						mi.material_override = conv
				else:
					var surf_count := mi.mesh.get_surface_count()
					for s in range(surf_count):
						var mat := mi.get_surface_override_material(s)
						if mat == null:
							mat = mi.mesh.surface_get_material(s)
						if mat is StandardMaterial3D:
							var conv_s := _obtener_shader_mat_desde_std(mat as StandardMaterial3D)
							if conv_s != null:
								mi.set_surface_override_material(s, conv_s)
		for hijo in actual.get_children():
			pila.append(hijo)

func _obtener_shader_mat_desde_std(std: StandardMaterial3D) -> ShaderMaterial:
	# No tocar materiales transparentes ni cristales
	if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or std.albedo_color.a < 0.98:
		return null
	var mat_id := std.get_instance_id()
	if _cache_materiales.has(mat_id):
		return _cache_materiales[mat_id] as ShaderMaterial

	var sm := ShaderMaterial.new()
	sm.shader = _shader_vehiculo_pbr
	sm.set_shader_parameter("albedo_color", std.albedo_color)
	if std.albedo_texture != null:
		sm.set_shader_parameter("usar_albedo_tex", true)
		sm.set_shader_parameter("albedo_tex", std.albedo_texture)
	else:
		sm.set_shader_parameter("usar_albedo_tex", false)
	sm.set_shader_parameter("metallic", std.metallic)
	sm.set_shader_parameter("roughness", max(std.roughness, 0.04))
	sm.set_shader_parameter("specular", std.metallic_specular)
	sm.set_shader_parameter("emission_enabled", std.emission_enabled)
	if std.emission_enabled:
		sm.set_shader_parameter("emission_color", std.emission)
		sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
	sm.set_shader_parameter("activar_raytrace_falso", false)
	sm.set_shader_parameter("activar_ao_universal", true)
	sm.set_shader_parameter("universal_bajos_ao", 0.68)
	sm.set_shader_parameter("universal_fresnel_strength", 0.36)
	sm.set_shader_parameter("bake_gi_strength", 0.20)
	_cache_materiales[mat_id] = sm
	return sm

func _crear_sombras_llantas(vehiculo: Node3D, base_y: float, visible_inicial: bool) -> void:
	var ruedas: Array[Node3D] = []
	_buscar_ruedas_recursivo(vehiculo, ruedas)
	var inv_root := vehiculo.global_transform.affine_inverse()
	for i in range(ruedas.size()):
		var r := ruedas[i]
		var pos_local := inv_root * r.global_position
		var disc := MeshInstance3D.new()
		disc.name = "SombraLlanta_%d" % i
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.88, 1.12)
		disc.mesh = plano
		disc.material_override = _mat_sombra_llanta
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.position = Vector3(pos_local.x, base_y, pos_local.z)
		disc.visible = visible_inicial
		vehiculo.add_child(disc)

func _buscar_ruedas_recursivo(nodo: Node, salida: Array[Node3D]) -> void:
	for hijo in nodo.get_children():
		if hijo is Node3D:
			var n := hijo.name.to_lower()
			if hijo is VehicleWheel3D or n.contains("llanta") or n.contains("wheel") or n.contains("rueda"):
				if not n.contains("sombra"):
					salida.append(hijo)
					continue
		_buscar_ruedas_recursivo(hijo, salida)

func _calcular_aabb_local(vehiculo: Node3D) -> Dictionary:
	var inv_root := vehiculo.global_transform.affine_inverse()
	var resultado := AABB()
	var has_aabb := false
	var pila: Array[Node] = [vehiculo]
	while not pila.is_empty():
		var actual: Node = pila.pop_back()
		if actual is MeshInstance3D and actual.visible and actual.mesh != null:
			var mi := actual as MeshInstance3D
			var n: String = mi.name
			if not n.contains("SombraContacto") and not n.contains("SombraLlanta"):
				var rel: Transform3D = inv_root * mi.global_transform
				var mi_aabb: AABB = rel * mi.mesh.get_aabb()
				if not has_aabb:
					resultado = mi_aabb
					has_aabb = true
				else:
					resultado = resultado.merge(mi_aabb)
		for hijo in actual.get_children():
			pila.append(hijo)
	return {"has_aabb": has_aabb, "aabb": resultado}

func _actualizar_visibilidad_todas(sombras_on: bool) -> void:
	for n in get_tree().get_nodes_in_group("Vehiculo"):
		if not (n is Node3D):
			continue
		for hijo in n.get_children():
			if hijo is Node3D and (hijo.name == "SombraContactoSuelo" or hijo.name == "SombraContactoUniversal" or hijo.name.begins_with("SombraLlanta_")):
				hijo.visible = sombras_on
