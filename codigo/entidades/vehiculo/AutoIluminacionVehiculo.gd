# ═══════════════════════════════════════════════════════════════════════════════
# AutoIluminacionVehiculo.gd
# Sistema Universal de Sombras Falsas Dinámicas e Iluminación "Ultra Falsa"
# para TODOS los vehículos y trailers (~0 FPS extra, sin ShadowMaps/SSR/GI).
#
# - Conserva y potencia sombras 360° horneadas (SombraContactoSuelo) cuando el
#   vehículo las tiene (o las descubre automáticamente en textures/*_ground_shadow_a/b.png).
# - Para vehículos sin horneado, proyecta una sombra automotriz multicapa de 3 zonas.
# - Alinea sombras de chasis y discos de llanta al plano real del suelo (raycast 20 Hz).
# - Calcula paleta atmosférica dinámica (cielo, horizonte, suelo, sol, tinte sombra)
#   y pesos direccionales 3-ejes para el shader PBR ultra-falso en TODOS los vehículos.
# - Respeta automáticamente SettingsManager.current_sombras (0 = apagadas).
# ═══════════════════════════════════════════════════════════════════════════════
extends Node

const SHADER_VEHICULO_PBR := "res://shaders/vehiculos/vehiculo_pbr_horneado.gdshader"
const SHADER_SOMBRA_UNIVERSAL := "res://shaders/vehiculos/sombra_suelo_universal.gdshader"
const SHADER_SOMBRA_HORNEADA := "res://shaders/vehiculos/sombra_suelo_horneada.gdshader"
const SHADER_SOMBRA_LLANTA := "res://shaders/vehiculos/sombra_llanta_universal.gdshader"
const SCRIPT_ILUM_FALSA := "res://codigo/entidades/vehiculo/IluminacionFalsaVehiculo.gd"

const INTERVALO_ACTUALIZACION_SOMBRAS := 0.06 # ~16 Hz
const INTERVALO_ACTUALIZACION_INSTANCIAS := 0.20 # 5 Hz (solo si gira o cambia altura)
const INTERVALO_BUSCAR_LUZ := 1.0 # 1 Hz (paleta atmosférica global)
const OFFSET_SUELO_CHASIS := 0.022
const OFFSET_SUELO_LLANTA := 0.026
const DISTANCIA_MAX_RAYCAST := 4.5

# Vectores base para el horneado direccional de 3 canales (R, G, B) en espacio local
const BAKE_DIR_R := Vector3(0.0, 0.55, -0.835)      # Frente / Norte local
const BAKE_DIR_G := Vector3(0.723, 0.55, 0.418)     # Derecha-Atrás (+120°)
const BAKE_DIR_B := Vector3(-0.723, 0.55, 0.418)    # Izquierda-Atrás (+240°)

var _shader_vehiculo_pbr: Shader
var _shader_sombra_horneada: Shader
var _mat_sombra_chasis: ShaderMaterial
var _mat_sombra_llanta: ShaderMaterial
var _script_ilum_falsa: Script
var _ultimo_estado_sombras := -1
var _vehiculos_procesados: Dictionary = {}
var _vehiculos_sombras: Array[Dictionary] = []
var _cache_materiales: Dictionary = {}
var _luz_dominante: DirectionalLight3D = null
var _timer_luz: float = 1.0
var _timer_sombras: float = 0.0
var _timer_instancias: float = 0.20
var _paleta_pendiente: bool = true

func _ready() -> void:
	if ResourceLoader.exists(SHADER_VEHICULO_PBR):
		_shader_vehiculo_pbr = load(SHADER_VEHICULO_PBR)
	if ResourceLoader.exists(SHADER_SOMBRA_HORNEADA):
		_shader_sombra_horneada = load(SHADER_SOMBRA_HORNEADA)
	if ResourceLoader.exists(SCRIPT_ILUM_FALSA):
		_script_ilum_falsa = load(SCRIPT_ILUM_FALSA)
	if ResourceLoader.exists(SHADER_SOMBRA_UNIVERSAL):
		_mat_sombra_chasis = ShaderMaterial.new()
		_mat_sombra_chasis.shader = load(SHADER_SOMBRA_UNIVERSAL)
		_mat_sombra_chasis.render_priority = 1
	if ResourceLoader.exists(SHADER_SOMBRA_LLANTA):
		_mat_sombra_llanta = ShaderMaterial.new()
		_mat_sombra_llanta.shader = load(SHADER_SOMBRA_LLANTA)
		_mat_sombra_llanta.render_priority = 2

	get_tree().node_added.connect(_on_node_added)
	call_deferred("_escanear_vehiculos_existentes")

func _physics_process(delta: float) -> void:
	var sombras_on := _sombras_activas()
	var estado := 1 if sombras_on else 0
	if estado != _ultimo_estado_sombras:
		_ultimo_estado_sombras = estado
		_actualizar_visibilidad_todas(sombras_on)

	if _vehiculos_sombras.is_empty():
		return

	_timer_luz += delta
	if _timer_luz >= INTERVALO_BUSCAR_LUZ:
		_timer_luz = 0.0
		if not is_instance_valid(_luz_dominante) or not _luz_dominante.is_inside_tree():
			_luz_dominante = _buscar_luz_dominante()
		_paleta_pendiente = true

	_timer_instancias += delta
	var tocar_instancias := false
	if _timer_instancias >= INTERVALO_ACTUALIZACION_INSTANCIAS:
		_timer_instancias = 0.0
		tocar_instancias = true

	_timer_sombras += delta
	if _timer_sombras >= INTERVALO_ACTUALIZACION_SOMBRAS:
		_timer_sombras = 0.0
		_actualizar_sombras_e_iluminacion(sombras_on, _paleta_pendiente, tocar_instancias)
		_paleta_pendiente = false

func _sombras_activas() -> bool:
	# 0 = Apagadas, 1 = Bajas (solo sombras falsas), 2 = Medias / 3 = Altas (solo sombras reales)
	var sm = get_node_or_null("/root/SettingsManager")
	if sm and "current_sombras" in sm:
		return int(sm.current_sombras) == 1
	return true

func _es_vehiculo_principal(node: Node) -> bool:
	if node == null or node.is_in_group("trafico"):
		return false
	return (
		node.is_in_group("Vehiculo")
		or node.is_in_group("vehiculo")
		or node.is_in_group("vehiculo_jugador")
	)

func _es_vehiculo_o_trailer(node: Node) -> bool:
	if not (node is Node3D) or node.is_in_group("trafico"):
		return false
	if (
		_es_vehiculo_principal(node)
		or node.is_in_group("Trailer")
		or node.is_in_group("Remolque")
		or node.is_in_group("trailer")
		or node.is_in_group("trailers")
	):
		return true
	if node is RigidBody3D:
		var n: String = node.name.to_lower()
		if (
			n.contains("carpado") or n.contains("trailer") or n.contains("remolque")
			or n.contains("cisterna") or n.contains("plancha") or n.contains("volco")
			or n.contains("portacontenedor")
			or n.contains("t800") or n.contains("npr")
		):
			return true
		if node.get_node_or_null("SombraContactoSuelo") != null or node.get_node_or_null("IluminacionFalsaVehiculo") != null:
			return true
	return false

func _escanear_vehiculos_existentes() -> void:
	for grp in ["Vehiculo", "vehiculo", "vehiculo_jugador"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D:
				aplicar_a_vehiculo(n)
	var root := get_tree().current_scene
	if not is_instance_valid(root):
		root = get_tree().root
	if is_instance_valid(root):
		_escanear_trailers_recursivo(root)

func _escanear_trailers_recursivo(nodo: Node) -> void:
	if _es_vehiculo_o_trailer(nodo) and not _es_vehiculo_principal(nodo):
		aplicar_a_vehiculo(nodo as Node3D, true)
		return
	for h in nodo.get_children():
		_escanear_trailers_recursivo(h)

func _on_node_added(node: Node) -> void:
	# Filtrar rápido: solo diferir para RigidBody3D / VehicleBody3D (evita miles de call_deferred al cargar el mapa)
	if node is RigidBody3D or node is VehicleBody3D:
		call_deferred("_verificar_y_aplicar_diferido", node)

func _verificar_y_aplicar_diferido(node: Node) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	if _es_vehiculo_o_trailer(node):
		var solo_sombra := not _es_vehiculo_principal(node)
		aplicar_a_vehiculo(node as Node3D, solo_sombra)

func aplicar_a_vehiculo(vehiculo: Node3D, solo_sombra: bool = false) -> void:
	if not is_instance_valid(vehiculo) or vehiculo.is_in_group("trafico"):
		return
	var id := vehiculo.get_instance_id()
	if _vehiculos_procesados.has(id):
		return
	_vehiculos_procesados[id] = true

	# 1. Convertir StandardMaterial3D opacos al shader PBR ultra-falso (solo vehículos principales)
	if not solo_sombra and _shader_vehiculo_pbr != null:
		_convertir_materiales_vehiculo(vehiculo)

	# 2. Asegurar controlador IluminacionFalsaVehiculo (GDScript) en cada vehículo principal
	var ilum: Node = null
	if not solo_sombra:
		ilum = vehiculo.get_node_or_null("IluminacionFalsaVehiculo")
		if ilum == null and _script_ilum_falsa != null:
			ilum = Node.new()
			ilum.set_script(_script_ilum_falsa)
			ilum.name = "IluminacionFalsaVehiculo"
			vehiculo.add_child(ilum)

		var tiene_bake_propio: bool = (ilum != null and ilum.get("baked_shadow_texture") != null)
		if not tiene_bake_propio:
			_desactivar_bake_en_materiales_compartidos(vehiculo)

	var aabb_info := _calcular_aabb_local(vehiculo)
	var base_y: float = (aabb_info.aabb.position.y + OFFSET_SUELO_CHASIS) if aabb_info.has_aabb else 0.035
	var centro_local := Vector3.ZERO
	if aabb_info.has_aabb:
		var ab: AABB = aabb_info.aabb
		centro_local = Vector3(ab.position.x + ab.size.x * 0.5, base_y, ab.position.z + ab.size.z * 0.5)

	var sombras_on := _sombras_activas()
	var sombra_horneada := vehiculo.get_node_or_null("SombraContactoSuelo") as MeshInstance3D
	var mesh_sombra: MeshInstance3D = null
	var es_horneada := false
	var discos_llanta: Array[Dictionary] = []

	# 3. Priorizar sombra 360° horneada real si existe y tiene sus texturas válidas
	if is_instance_valid(sombra_horneada) and _tiene_sombra_horneada_valida(sombra_horneada):
		mesh_sombra = sombra_horneada
		es_horneada = true
		mesh_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh_sombra.visible = sombras_on
		# Usar el centro X/Z exacto del plano horneado para que coincida al milímetro con la malla
		centro_local = Vector3(mesh_sombra.position.x, base_y, mesh_sombra.position.z)
		var sm_h := _obtener_shader_material_mesh(mesh_sombra)
		if sm_h != null:
			sm_h.render_priority = 1
	else:
		# Intentar autodescubrir texturas horneadas (*_ground_shadow_a/b.png) junto a la escena del vehículo
		var auto_bake := _intentar_crear_sombra_horneada_auto(vehiculo, base_y, sombras_on)
		if auto_bake.get("mesh") != null:
			mesh_sombra = auto_bake["mesh"] as MeshInstance3D
			es_horneada = true
			centro_local = auto_bake["centro_local"] as Vector3
			if is_instance_valid(sombra_horneada):
				sombra_horneada.visible = false
		else:
			if is_instance_valid(sombra_horneada):
				sombra_horneada.visible = false
			if _mat_sombra_chasis != null:
				mesh_sombra = vehiculo.get_node_or_null("SombraContactoUniversal") as MeshInstance3D
				if mesh_sombra == null and aabb_info.has_aabb:
					var aabb: AABB = aabb_info.aabb
					mesh_sombra = MeshInstance3D.new()
					mesh_sombra.name = "SombraContactoUniversal"
					var plano := PlaneMesh.new()
					plano.size = Vector2(maxf(aabb.size.x * 2.30, 2.5), maxf(aabb.size.z * 1.95, 3.0))
					mesh_sombra.mesh = plano
					mesh_sombra.material_override = _mat_sombra_chasis
					mesh_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mesh_sombra.position = centro_local
					mesh_sombra.visible = sombras_on
					vehiculo.add_child(mesh_sombra)

	# 4. Discos de oclusión de contacto bajo cada rueda (refuerzan contacto incluso con sombra horneada)
	if _mat_sombra_llanta != null:
		discos_llanta = _crear_sombras_llantas(vehiculo, base_y + 0.008, sombras_on, es_horneada)

	var exclude_rids: Array[RID] = []
	_recolectar_rids_recursivo(vehiculo, exclude_rids)
	_vehiculos_sombras.append({
		"vehiculo": vehiculo,
		"ilum": ilum,
		"sombra": mesh_sombra,
		"es_horneada": es_horneada,
		"centro_local": centro_local,
		"base_y": base_y,
		"discos": discos_llanta,
		"exclude_rids": exclude_rids
	})

	if ilum != null and ilum.has_method("refresh_materials"):
		ilum.call_deferred("refresh_materials")
	_paleta_pendiente = true
	call_deferred("_actualizar_sombras_e_iluminacion", sombras_on, true, true)

func _tiene_sombra_horneada_valida(mi: MeshInstance3D) -> bool:
	var sm := _obtener_shader_material_mesh(mi)
	if sm == null or sm.shader == null:
		return false
	if not sm.shader.resource_path.ends_with("sombra_suelo_horneada.gdshader"):
		return false
	return sm.get_shader_parameter("ground_shadow_a") != null and sm.get_shader_parameter("ground_shadow_b") != null

func _obtener_shader_material_mesh(mi: MeshInstance3D) -> ShaderMaterial:
	if mi.material_override is ShaderMaterial:
		return mi.material_override as ShaderMaterial
	if mi.mesh != null and mi.mesh.get_surface_count() > 0:
		var ov := mi.get_surface_override_material(0)
		if ov is ShaderMaterial:
			return ov as ShaderMaterial
		var base := mi.mesh.surface_get_material(0)
		if base is ShaderMaterial:
			return base as ShaderMaterial
	return null

func _intentar_crear_sombra_horneada_auto(vehiculo: Node3D, base_y: float, sombras_on: bool) -> Dictionary:
	if _shader_sombra_horneada == null:
		return {}
	var scene_path := vehiculo.scene_file_path
	if scene_path.is_empty():
		return {}
	var base_dir := scene_path.get_base_dir()
	var base_name := scene_path.get_file().get_basename()
	var candidatos_a: Array[String] = [
		base_dir + "/textures/" + base_name + "_ground_shadow_a.png",
		base_dir + "/" + base_name + "_ground_shadow_a.png",
	]
	var ruta_a := ""
	var ruta_b := ""
	var ruta_meta := ""
	for ca in candidatos_a:
		var cb := ca.replace("_ground_shadow_a.png", "_ground_shadow_b.png")
		if ResourceLoader.exists(ca) and ResourceLoader.exists(cb):
			ruta_a = ca
			ruta_b = cb
			ruta_meta = ca.replace("_ground_shadow_a.png", "_ground_shadow_meta.json")
			break
	if ruta_a.is_empty():
		return {}

	var tex_a := load(ruta_a) as Texture2D
	var tex_b := load(ruta_b) as Texture2D
	if tex_a == null or tex_b == null:
		return {}

	var plane_size := Vector2(6.0, 9.0)
	var center_xz := Vector2.ZERO
	if FileAccess.file_exists(ruta_meta):
		var f := FileAccess.open(ruta_meta, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var sz = parsed.get("plane_size", [6.0, 9.0])
				var ctr = parsed.get("center_xz", [0.0, 0.0])
				if sz is Array and sz.size() >= 2:
					plane_size = Vector2(float(sz[0]), float(sz[1]))
				if ctr is Array and ctr.size() >= 2:
					center_xz = Vector2(float(ctr[0]), float(ctr[1]))

	var mi := MeshInstance3D.new()
	mi.name = "SombraContactoSueloAuto"
	var plano := PlaneMesh.new()
	plano.size = plane_size
	var sm := ShaderMaterial.new()
	sm.shader = _shader_sombra_horneada
	sm.render_priority = 1
	sm.set_shader_parameter("ground_shadow_a", tex_a)
	sm.set_shader_parameter("ground_shadow_b", tex_b)
	plano.material = sm
	mi.mesh = plano
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var centro := Vector3(center_xz.x, base_y, center_xz.y)
	mi.position = centro
	mi.visible = sombras_on
	vehiculo.add_child(mi)
	return {"mesh": mi, "centro_local": centro}

func _recolectar_rids_recursivo(nodo: Node, salida: Array[RID]) -> void:
	if nodo is CollisionObject3D:
		salida.append((nodo as CollisionObject3D).get_rid())
	for h in nodo.get_children():
		_recolectar_rids_recursivo(h, salida)

func _buscar_luz_dominante() -> DirectionalLight3D:
	var root := get_tree().current_scene
	if not is_instance_valid(root):
		root = get_tree().root
	var mejor: DirectionalLight3D = null
	var mejor_energia: float = -1.0
	var pila: Array[Node] = [root]
	while not pila.is_empty():
		var actual: Node = pila.pop_back()
		if actual is DirectionalLight3D:
			var dl := actual as DirectionalLight3D
			if dl.visible and dl.light_energy > mejor_energia:
				mejor_energia = dl.light_energy
				mejor = dl
		for h in actual.get_children():
			pila.append(h)
	return mejor

func _calcular_paleta_atmosferica(sun_world_dir: Vector3, energia_luz: float, color_luz: Color) -> Dictionary:
	var elev := clampf(sun_world_dir.y, -0.3, 1.0)
	var dia_t := smoothstep(0.02, 0.42, elev)
	var golden_t := smoothstep(-0.04, 0.14, elev) * (1.0 - smoothstep(0.18, 0.48, elev))

	# Paletas físicas estilizadas (noche -> atardecer/amanecer -> mediodía)
	var sky_noche := Vector3(0.07, 0.11, 0.22)
	var sky_golden := Vector3(0.46, 0.50, 0.72)
	var sky_dia := Vector3(0.48, 0.70, 0.98)
	var sky_col := sky_noche.lerp(sky_dia, dia_t).lerp(sky_golden, golden_t * 0.75)

	var hor_noche := Vector3(0.10, 0.14, 0.24)
	var hor_golden := Vector3(1.00, 0.62, 0.34)
	var hor_dia := Vector3(0.84, 0.90, 0.97)
	var hor_col := hor_noche.lerp(hor_dia, dia_t).lerp(hor_golden, golden_t * 0.90)

	var gnd_noche := Vector3(0.05, 0.06, 0.09)
	var gnd_golden := Vector3(0.28, 0.20, 0.14)
	var gnd_dia := Vector3(0.24, 0.22, 0.19)
	var gnd_col := gnd_noche.lerp(gnd_dia, dia_t).lerp(gnd_golden, golden_t * 0.65)

	var sun_col_vec := Vector3(color_luz.r, color_luz.g, color_luz.b)
	if golden_t > 0.1:
		sun_col_vec = sun_col_vec.lerp(Vector3(1.0, 0.72, 0.42), golden_t * 0.55)
	elif elev <= 0.02:
		sun_col_vec = Vector3(0.55, 0.68, 0.95) # Luz lunar fría

	# Tinte de sombra: azulado sutil de día, violáceo-pizarra al atardecer, muy oscuro de noche
	var sh_noche := Vector3(0.020, 0.025, 0.042)
	var sh_golden := Vector3(0.048, 0.036, 0.068)
	var sh_dia := Vector3(0.022, 0.036, 0.066)
	var shadow_tint := sh_noche.lerp(sh_dia, dia_t).lerp(sh_golden, golden_t * 0.70)

	var sol_intensidad := 0.10
	if elev > 0.0:
		sol_intensidad = clampf((energia_luz * 0.85) * smoothstep(0.0, 0.26, elev), 0.14, 1.0)
	else:
		sol_intensidad = clampf(energia_luz * 0.45, 0.08, 0.28)

	return {
		"sky": sky_col,
		"horizon": hor_col,
		"ground": gnd_col,
		"sun": sun_col_vec,
		"shadow_tint": shadow_tint,
		"sol_intensidad": sol_intensidad
	}

func _calcular_pesos_horneado_3dir(sun_local: Vector3) -> Vector3:
	var s := sun_local.normalized()
	var w_r := maxf(s.dot(BAKE_DIR_R.normalized()), 0.0)
	var w_g := maxf(s.dot(BAKE_DIR_G.normalized()), 0.0)
	var w_b := maxf(s.dot(BAKE_DIR_B.normalized()), 0.0)
	# Elevar ligeramente para dar contraste direccional claro
	w_r = pow(w_r, 1.35)
	w_g = pow(w_g, 1.35)
	w_b = pow(w_b, 1.35)
	var suma := w_r + w_g + w_b
	var pesos := Vector3(0.333, 0.333, 0.334)
	if suma > 0.001:
		pesos = Vector3(w_r / suma, w_g / suma, w_b / suma)
	# Al mediodía cenital, mezclar suavemente hacia distribución uniforme
	var cenit := smoothstep(0.75, 0.98, clampf(s.y, 0.0, 1.0))
	return pesos.lerp(Vector3(0.333, 0.333, 0.334), cenit * 0.65)

func _actualizar_sombras_e_iluminacion(sombras_on: bool, actualizar_paleta: bool = false, actualizar_inst: bool = false) -> void:
	var sun_world_dir := Vector3(0.25, 0.72, -0.65).normalized()
	var energia_luz := 1.0
	var color_luz := Color(1.0, 0.96, 0.88, 1.0)
	if is_instance_valid(_luz_dominante) and _luz_dominante.is_inside_tree():
		sun_world_dir = _luz_dominante.global_transform.basis.z.normalized()
		energia_luz = clampf(_luz_dominante.light_energy, 0.0, 2.0)
		color_luz = _luz_dominante.light_color

	var paleta := _calcular_paleta_atmosferica(sun_world_dir, energia_luz, color_luz)
	var sol_intensidad: float = paleta["sol_intensidad"]
	var sky_col_v: Vector3 = paleta["sky"]
	var hor_col_v: Vector3 = paleta["horizon"]
	var gnd_col_v: Vector3 = paleta["ground"]
	var sun_col_v: Vector3 = paleta["sun"]
	var shadow_tint: Vector3 = paleta["shadow_tint"]

	var sky_c := Color(sky_col_v.x, sky_col_v.y, sky_col_v.z, 1.0)
	var hor_c := Color(hor_col_v.x, hor_col_v.y, hor_col_v.z, 1.0)
	var gnd_c := Color(gnd_col_v.x, gnd_col_v.y, gnd_col_v.z, 1.0)
	var sun_c := Color(sun_col_v.x, sun_col_v.y, sun_col_v.z, 1.0)

	var i := _vehiculos_sombras.size() - 1
	while i >= 0:
		var entry: Dictionary = _vehiculos_sombras[i]
		var raw_veh = entry.get("vehiculo")
		if not is_instance_valid(raw_veh) or not (raw_veh is Node3D):
			_vehiculos_sombras.remove_at(i)
			i -= 1
			continue
		if not (raw_veh as Node3D).is_inside_tree():
			i -= 1
			continue
		var veh: Node3D = raw_veh

		if not veh.is_visible_in_tree():
			i -= 1
			continue

		# 1. Dirección de luz en espacio local del vehículo
		var sun_local := veh.global_transform.basis.inverse() * sun_world_dir
		if sun_local.y < 0.08:
			sun_local.y = 0.08
		sun_local = sun_local.normalized()

		# 2. Actualizar iluminación PBR ultra-falsa (paleta a 1 Hz en materiales, instancias a 5 Hz solo si cambió)
		var raw_ilum = entry.get("ilum")
		if is_instance_valid(raw_ilum) and raw_ilum is Node:
			var ilum: Node = raw_ilum
			if actualizar_paleta and ilum.has_method("actualizar_paleta_atmosfera"):
				ilum.actualizar_paleta_atmosfera(sun_world_dir, sky_c, hor_c, gnd_c, sun_c, sol_intensidad)
			if actualizar_inst and ilum.has_method("actualizar_instancias_ligero"):
				var dir_weights := _calcular_pesos_horneado_3dir(sun_local)
				ilum.actualizar_instancias_ligero(dir_weights)

		# 3. Actualizar sombras falsas solo si están activas
		var raw_sombra = entry.get("sombra")
		var sombra: MeshInstance3D = raw_sombra if (is_instance_valid(raw_sombra) and raw_sombra is MeshInstance3D) else null
		if sombras_on and is_instance_valid(sombra):
			var space := veh.get_world_3d().direct_space_state if veh.get_world_3d() else null
			var factor_altura := 1.0
			var hit_ok := false
			var hit_pos := Vector3.ZERO
			var hit_normal := Vector3.UP

			if space != null:
				var centro_w := veh.to_global(entry["centro_local"] as Vector3)
				var origen := centro_w + Vector3.UP * 1.15
				var destino := centro_w + Vector3.DOWN * DISTANCIA_MAX_RAYCAST
				var q := PhysicsRayQueryParameters3D.create(origen, destino)
				q.collide_with_areas = false
				q.collide_with_bodies = true
				q.collision_mask = 0xFFFFFFFF
				q.exclude = entry["exclude_rids"]
				var res := space.intersect_ray(q)
				if not res.is_empty():
					hit_ok = true
					hit_pos = res["position"] as Vector3
					hit_normal = (res["normal"] as Vector3).normalized()
					var dist_suelo := centro_w.y - hit_pos.y
					if dist_suelo > 0.14:
						factor_altura = clampf(1.0 - (dist_suelo - 0.14) / 2.2, 0.06, 1.0)
					else:
						factor_altura = 1.0

			if hit_ok:
				var fwd := -veh.global_transform.basis.z
				var right := fwd.cross(hit_normal)
				if right.length_squared() < 0.0001:
					right = veh.global_transform.basis.x
				right = right.normalized()
				var fwd_plano := hit_normal.cross(right).normalized()
				var basis_suelo := Basis(right, hit_normal, -fwd_plano)

				sombra.global_transform = Transform3D(basis_suelo, hit_pos + hit_normal * OFFSET_SUELO_CHASIS)

				var discos: Array = entry["discos"]
				var plano_suelo := Plane(hit_normal, hit_pos)
				for d_info in discos:
					var disc := d_info.get("nodo") as MeshInstance3D
					if not is_instance_valid(disc):
						continue
					var loc_xz: Vector3 = d_info.get("pos_local", Vector3.ZERO)
					var pw := veh.to_global(loc_xz)
					var proy := plano_suelo.project(pw)
					var dist_r := maxf(pw.y - proy.y, 0.0)
					var h_rueda := clampf(1.0 - maxf(dist_r - 0.15, 0.0) / 1.4, 0.08, 1.0)
					disc.global_transform = Transform3D(basis_suelo, proy + hit_normal * OFFSET_SUELO_LLANTA)
					disc.set_instance_shader_parameter("inst_bake_sun_local", sun_local)
					disc.set_instance_shader_parameter("inst_sol_intensidad", sol_intensidad)
					disc.set_instance_shader_parameter("inst_factor_altura", h_rueda * factor_altura)
			else:
				factor_altura = 0.04

			if bool(entry.get("es_horneada", false)):
				var sm_h := _obtener_shader_material_mesh(sombra)
				if sm_h != null:
					sm_h.set_shader_parameter("bake_sun_local", sun_local)
					sm_h.set_shader_parameter("sol_intensidad", sol_intensidad)
					sm_h.set_shader_parameter("factor_altura", factor_altura)
					sm_h.set_shader_parameter("color_sombra", Color(shadow_tint.x, shadow_tint.y, shadow_tint.z, 1.0))
			else:
				sombra.set_instance_shader_parameter("inst_bake_sun_local", sun_local)
				sombra.set_instance_shader_parameter("inst_sol_intensidad", sol_intensidad)
				sombra.set_instance_shader_parameter("inst_factor_altura", factor_altura)
				sombra.set_instance_shader_parameter("inst_color_sombra", shadow_tint)

		i -= 1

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
				or n.contains("luz") or n.contains("luces") or n.contains("faro")
				or n.contains("stop") or n.contains("dir_") or n.contains("direccional")
				or n.contains("reversa") or n.contains("cocullo")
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
	if std.normal_enabled and std.normal_texture != null:
		sm.set_shader_parameter("usar_normal_tex", true)
		sm.set_shader_parameter("normal_tex", std.normal_texture)
		sm.set_shader_parameter("normal_scale", clampf(std.normal_scale, 0.0, 2.5))
	else:
		sm.set_shader_parameter("usar_normal_tex", false)
	sm.set_shader_parameter("metallic", std.metallic)
	sm.set_shader_parameter("roughness", max(std.roughness, 0.04))
	sm.set_shader_parameter("specular", std.metallic_specular)
	sm.set_shader_parameter("emission_enabled", std.emission_enabled)
	if std.emission_enabled:
		sm.set_shader_parameter("emission_color", std.emission)
		sm.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
	sm.set_shader_parameter("activar_raytrace_falso", false)
	sm.set_shader_parameter("activar_ao_universal", true)
	sm.set_shader_parameter("universal_bajos_ao", 0.64)
	sm.set_shader_parameter("universal_fresnel_strength", 0.42)
	sm.set_shader_parameter("fake_ibl_strength", 0.46)
	sm.set_shader_parameter("fake_clearcoat_strength", 0.55)
	sm.set_shader_parameter("fake_rim_strength", 0.28)
	sm.set_shader_parameter("bake_gi_strength", 0.24)
	_cache_materiales[mat_id] = sm
	return sm

func _crear_sombras_llantas(vehiculo: Node3D, base_y: float, visible_inicial: bool, con_horneado: bool) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	var ruedas: Array[Node3D] = []
	_buscar_ruedas_recursivo(vehiculo, ruedas)
	var inv_root := vehiculo.global_transform.affine_inverse()
	for i in range(ruedas.size()):
		var r := ruedas[i]
		var pos_local := inv_root * r.global_position
		var disc := MeshInstance3D.new()
		disc.name = "SombraLlanta_%d" % i
		var plano := PlaneMesh.new()
		# Con sombra horneada, discos más ajustados solo para reforzar contacto directo de goma
		plano.size = Vector2(0.78, 1.08) if con_horneado else Vector2(0.96, 1.28)
		disc.mesh = plano
		disc.material_override = _mat_sombra_llanta
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var loc := Vector3(pos_local.x, base_y, pos_local.z)
		disc.position = loc
		disc.visible = visible_inicial
		vehiculo.add_child(disc)
		salida.append({"nodo": disc, "pos_local": loc})
	return salida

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
	for entry in _vehiculos_sombras:
		var sombra := entry.get("sombra") as MeshInstance3D
		if is_instance_valid(sombra):
			sombra.visible = sombras_on
		var discos: Array = entry.get("discos", [])
		for d_info in discos:
			var disc := d_info.get("nodo") as MeshInstance3D
			if is_instance_valid(disc):
				disc.visible = sombras_on
