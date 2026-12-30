# luces_cono_faro.gd - Sistema Realista de Faros con Cono Volumétrico + Lightmask en Suelo
# Cero sombras dinámicas y cero OmniLight3D de resplandor; 100% compatible con GL Compatibility.
# Reemplaza las 10 luces 3D reales del frente por:
#   - 2 conos volumétricos con shader Fresnel + máscara de rayos (Nano Banana)
#   - 1 proyector de lightmask en el asfalto alineado dinámicamente al suelo (Nano Banana)
#   - Halos ópticos billboard aditivos en faros principales y cocullos
@tool
extends Node3D

const SHADER_CONO_PATH := "res://shaders/vehiculos/luz_cono_faro.gdshader"
const SHADER_SUELO_PATH := "res://shaders/vehiculos/luz_proyector_suelo.gdshader"
const SHADER_HALO_PATH := "res://shaders/vehiculos/luz_halo_faro.gdshader"

const TEX_LIGHTMASK_SUELO_DEFAULT := "res://modelos3d/vehiculos/texturas_luces/headlight_lightmask_suelo.jpg"
const TEX_RAYOS_CONO_DEFAULT := "res://modelos3d/vehiculos/texturas_luces/headlight_shafts_mask.jpg"

const INTERVALO_RAYCAST_SUELO := 0.06 # ~16 Hz solo cuando las luces están encendidas
const OFFSET_SUELO := 0.032

@export_group("Configuración Faros (Cono + Lightmask)")
@export var crear_luces_automaticas: bool = true
@export var color_luz: Color = Color(0.96, 0.98, 1.0, 1.0)
@export var color_nucleo: Color = Color(1.0, 0.99, 0.94, 1.0)
@export var color_cocullos: Color = Color(1.0, 0.72, 0.20, 1.0)

@export var textura_lightmask_suelo: Texture2D
@export var textura_rayos_cono: Texture2D

@export_group("Geometría y Alcance")
@export var alcance_bajas: float = 16.0
@export var alcance_altas: float = 28.0
@export var radio_origen_cono: float = 0.14
@export var radio_final_bajas: float = 2.65
@export var radio_final_altas: float = 3.8
@export var pitch_bajas_deg: float = -4.5
@export var pitch_altas_deg: float = -1.2

@export var largo_suelo_bajas: float = 24.0
@export var ancho_suelo_bajas: float = 11.5
@export var largo_suelo_altas: float = 38.0
@export var ancho_suelo_altas: float = 15.0

@export_group("Intensidades")
@export var intensidad_cono_bajas: float = 1.05
@export var intensidad_cono_altas: float = 1.45
@export var intensidad_suelo_bajas: float = 0.48
@export var intensidad_suelo_altas: float = 0.72
@export var intensidad_halo_bajas: float = 0.95
@export var intensidad_halo_altas: float = 1.35
@export var intensidad_cocullos: float = 0.85
@export var usar_halos_billboard: bool = true

@export_group("Control")
@export var tecla_activacion: Key = KEY_Z
@export var conductor_presente: bool = false
@export_enum("Apagadas:0", "Luces Bajas:1", "Luces Altas:2") var modo_luces: int = 0

@export_group("Luz Real Optimizada (1 sola SpotLight3D central)")
@export var usar_spot_relleno_opcional: bool = true
@export var energia_spot_relleno_bajas: float = 11.0
@export var energia_spot_relleno_altas: float = 20.0
@export var rango_spot_bajas: float = 22.0
@export var rango_spot_altas: float = 34.0
@export var angulo_spot_bajas: float = 42.0
@export var angulo_spot_altas: float = 34.0

@export_group("Selección de Nodos (Inspector)")
@export var luces_principales: Array[NodePath] = []
@export var luces_cocullos: Array[NodePath] = []
@export var mallas_emision: Array[NodePath] = []
@export var forzar_opaco_emision: bool = false

var _mat_cono: ShaderMaterial
var _mat_suelo: ShaderMaterial
var _mat_halo_faro: ShaderMaterial
var _mat_halo_cocullo: ShaderMaterial

var _pivotes_cono: Array[Node3D] = []
var _meshes_cono: Array[MeshInstance3D] = []
var _halos_faro: Array[MeshInstance3D] = []
var _halos_cocullo: Array[MeshInstance3D] = []
var _mesh_suelo: MeshInstance3D = null
var _spot_relleno: SpotLight3D = null
var _materiales_emision: Array[StandardMaterial3D] = []

var _energia_actual: float = 0.0
var _energia_cocullo_actual: float = 0.0
var _factor_altas: float = 0.0 # 0.0 = bajas, 1.0 = altas
var _timer_raycast: float = INTERVALO_RAYCAST_SUELO
var _exclude_rids: Array[RID] = []
var _vehiculo_raiz: Node3D = null
var _centro_origen_local: Vector3 = Vector3(0.0, 0.94, -4.88)
var _ultimo_visible: bool = true
var _ultimo_estado_suelo_ok: bool = true
var _corte_suelo_actual: float = 1.0
var _corte_cono_actual: float = 1.0
var _modo_remoto: int = -1 # -1 = local/normal, 0..2 = forzado por red multijugador


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_vehiculo_raiz = _encontrar_vehiculo_raiz()
	if is_instance_valid(_vehiculo_raiz):
		_recolectar_rids(_vehiculo_raiz, _exclude_rids)
	_cargar_texturas_default()
	_preparar_materiales()
	if crear_luces_automaticas:
		_crear_geometria_luces()
	_preparar_mallas_emision()
	_aplicar_estado_visual(0.0, 0.0, 0.0, true)


func _encontrar_vehiculo_raiz() -> Node3D:
	var p: Node = get_parent()
	while is_instance_valid(p):
		if p is RigidBody3D or p is VehicleBody3D:
			return p as Node3D
		p = p.get_parent()
	return get_parent() as Node3D


func _recolectar_rids(nodo: Node, salida: Array[RID]) -> void:
	if nodo is CollisionObject3D:
		salida.append((nodo as CollisionObject3D).get_rid())
	for h in nodo.get_children():
		_recolectar_rids(h, salida)


func _cargar_texturas_default() -> void:
	if textura_lightmask_suelo == null and ResourceLoader.exists(TEX_LIGHTMASK_SUELO_DEFAULT):
		textura_lightmask_suelo = load(TEX_LIGHTMASK_SUELO_DEFAULT) as Texture2D
	if textura_rayos_cono == null and ResourceLoader.exists(TEX_RAYOS_CONO_DEFAULT):
		textura_rayos_cono = load(TEX_RAYOS_CONO_DEFAULT) as Texture2D


func _preparar_materiales() -> void:
	if ResourceLoader.exists(SHADER_CONO_PATH):
		_mat_cono = ShaderMaterial.new()
		_mat_cono.shader = load(SHADER_CONO_PATH) as Shader
		_mat_cono.render_priority = 4
		_mat_cono.set_shader_parameter("color_luz", color_luz)
		_mat_cono.set_shader_parameter("color_nucleo", color_nucleo)
		if textura_rayos_cono != null:
			_mat_cono.set_shader_parameter("usar_textura_rayos", true)
			_mat_cono.set_shader_parameter("textura_rayos", textura_rayos_cono)

	if ResourceLoader.exists(SHADER_SUELO_PATH):
		_mat_suelo = ShaderMaterial.new()
		_mat_suelo.shader = load(SHADER_SUELO_PATH) as Shader
		_mat_suelo.render_priority = 3
		_mat_suelo.set_shader_parameter("color_baja", color_luz)
		_mat_suelo.set_shader_parameter("color_nucleo", color_nucleo)
		_mat_suelo.set_shader_parameter("intensidad", 1.0)
		if textura_lightmask_suelo != null:
			_mat_suelo.set_shader_parameter("usar_textura_lightmask", true)
			_mat_suelo.set_shader_parameter("textura_lightmask", textura_lightmask_suelo)
		else:
			_mat_suelo.set_shader_parameter("usar_textura_lightmask", false)

	if ResourceLoader.exists(SHADER_HALO_PATH):
		_mat_halo_faro = ShaderMaterial.new()
		_mat_halo_faro.shader = load(SHADER_HALO_PATH) as Shader
		_mat_halo_faro.render_priority = 5
		_mat_halo_faro.set_shader_parameter("color_luz", color_luz)
		_mat_halo_faro.set_shader_parameter("intensidad", 1.0)

		_mat_halo_cocullo = ShaderMaterial.new()
		_mat_halo_cocullo.shader = load(SHADER_HALO_PATH) as Shader
		_mat_halo_cocullo.render_priority = 5
		_mat_halo_cocullo.set_shader_parameter("color_luz", color_cocullos)
		_mat_halo_cocullo.set_shader_parameter("tamano_nucleo", 0.14)
		_mat_halo_cocullo.set_shader_parameter("tamano_halo", 0.42)
		_mat_halo_cocullo.set_shader_parameter("intensidad", 1.0)


func _limpiar_geometria() -> void:
	for p in _pivotes_cono:
		if is_instance_valid(p):
			p.queue_free()
	for h in _halos_faro:
		if is_instance_valid(h):
			h.queue_free()
	for hc in _halos_cocullo:
		if is_instance_valid(hc):
			hc.queue_free()
	if is_instance_valid(_mesh_suelo):
		_mesh_suelo.queue_free()
	if is_instance_valid(_spot_relleno):
		_spot_relleno.queue_free()

	_pivotes_cono.clear()
	_meshes_cono.clear()
	_halos_faro.clear()
	_halos_cocullo.clear()
	_mesh_suelo = null
	_spot_relleno = null


func _resolver_markers(paths: Array[NodePath]) -> Array[Marker3D]:
	var resultado: Array[Marker3D] = []
	for path in paths:
		if not path.is_empty():
			var node := get_node_or_null(path) as Marker3D
			if is_instance_valid(node) and not resultado.has(node):
				resultado.append(node)
	return resultado


func _crear_geometria_luces() -> void:
	_limpiar_geometria()

	var main_markers := _resolver_markers(luces_principales)
	var cocullo_markers := _resolver_markers(luces_cocullos)

	if main_markers.is_empty() and cocullo_markers.is_empty():
		for child in find_children("*", "Marker3D", true, false):
			var m := child as Marker3D
			if m.name.to_lower().contains("cocullo"):
				cocullo_markers.append(m)
			else:
				main_markers.append(m)

	# 1. Calcular centro promedio entre los faros principales para el lightmask en suelo
	if not main_markers.is_empty():
		var suma := Vector3.ZERO
		for m in main_markers:
			suma += m.position
		_centro_origen_local = suma / float(main_markers.size())

	# 2. Crear cono volumétrico unitario compartido + halo óptico en cada faro principal
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = radio_origen_cono
	cyl_mesh.bottom_radius = 1.0 # Se escala dinámicamente en X/Z según bajas/altas
	cyl_mesh.height = 1.0        # Se escala dinámicamente en Y según alcance
	cyl_mesh.radial_segments = 24
	cyl_mesh.rings = 1
	cyl_mesh.cap_top = false
	cyl_mesh.cap_bottom = false

	var quad_halo := QuadMesh.new()
	quad_halo.size = Vector2(0.58, 0.58)

	for m in main_markers:
		var pivote := Node3D.new()
		pivote.name = "luz_cono_pivote_" + m.name
		pivote.position = Vector3(0.0, 0.0, -0.05)
		pivote.rotation.x = deg_to_rad(pitch_bajas_deg)
		m.add_child(pivote)

		if _mat_cono != null:
			var mi_cono := MeshInstance3D.new()
			mi_cono.name = "luz_cono_" + m.name
			mi_cono.mesh = cyl_mesh
			mi_cono.material_override = _mat_cono
			mi_cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# R_x(+90): +Y (top_radius pequeño) queda en el faro (+Z local), -Y (bottom_radius ancho) apunta hacia adelante (-Z)
			mi_cono.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			mi_cono.position = Vector3(0.0, 0.0, -alcance_bajas * 0.5)
			mi_cono.scale = Vector3(radio_final_bajas, alcance_bajas, radio_final_bajas * 0.72)
			mi_cono.visible = false
			pivote.add_child(mi_cono)
			_meshes_cono.append(mi_cono)

		if usar_halos_billboard and _mat_halo_faro != null:
			var halo := MeshInstance3D.new()
			halo.name = "luz_cono_halo_" + m.name
			halo.mesh = quad_halo
			halo.material_override = _mat_halo_faro
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo.position = Vector3(0.0, 0.0, -0.06)
			halo.visible = false
			m.add_child(halo)
			_halos_faro.append(halo)

		_pivotes_cono.append(pivote)

	# 3. Halos ópticos ámbar para cocullos (0 OmniLight3D, 0 SpotLight3D)
	var quad_cocullo := QuadMesh.new()
	quad_cocullo.size = Vector2(0.32, 0.32)
	for m in cocullo_markers:
		if usar_halos_billboard and _mat_halo_cocullo != null:
			var halo_c := MeshInstance3D.new()
			halo_c.name = "luz_cono_cocullo_" + m.name
			halo_c.mesh = quad_cocullo
			halo_c.material_override = _mat_halo_cocullo
			halo_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo_c.position = Vector3(0.0, 0.0, -0.05)
			halo_c.visible = false
			m.add_child(halo_c)
			_halos_cocullo.append(halo_c)

	# 4. Plano de proyección de lightmask sobre el asfalto (Nano Banana)
	if _mat_suelo != null:
		var plano := PlaneMesh.new()
		plano.size = Vector2(1.0, 1.0)
		_mesh_suelo = MeshInstance3D.new()
		_mesh_suelo.name = "luz_cono_proyector_suelo"
		_mesh_suelo.mesh = plano
		_mesh_suelo.material_override = _mat_suelo
		_mesh_suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_suelo.top_level = true
		_mesh_suelo.visible = false
		add_child(_mesh_suelo)

	# 5. Única SpotLight3D central ultra optimizada (sin sombras, sin especular, distance fade)
	if usar_spot_relleno_opcional:
		_spot_relleno = SpotLight3D.new()
		_spot_relleno.name = "SpotRellenoOpcional"
		_spot_relleno.light_color = color_luz
		_spot_relleno.light_energy = 0.0
		_spot_relleno.light_specular = 0.0
		_spot_relleno.light_volumetric_fog_energy = 0.0
		_spot_relleno.spot_range = rango_spot_bajas
		_spot_relleno.spot_angle = angulo_spot_bajas
		_spot_relleno.spot_angle_attenuation = 1.35
		_spot_relleno.spot_attenuation = 1.25
		_spot_relleno.shadow_enabled = false
		_spot_relleno.distance_fade_enabled = true
		_spot_relleno.distance_fade_begin = 35.0
		_spot_relleno.distance_fade_length = 15.0
		_spot_relleno.position = _centro_origen_local + Vector3(0.0, 0.12, -0.08)
		_spot_relleno.rotation.x = deg_to_rad(-2.5)
		_spot_relleno.visible = false
		add_child(_spot_relleno)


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
		if forzar_opaco_emision:
			mat_em.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			mat_em.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat_em.albedo_color = Color(0.95, 0.97, 1.0, 1.0)
		mat_em.emission_enabled = true
		mat_em.emission = color_luz
		mat_em.emission_energy_multiplier = 0.0
		mi.set_surface_override_material(0, mat_em)
		_materiales_emision.append(mat_em)


func esta_activo() -> bool:
	if conductor_presente:
		return true
	var p := get_parent()
	while p:
		if "activo" in p and p.activo:
			return true
		p = p.get_parent()
	return false


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not esta_activo():
		return
	var focus_owner = get_viewport().gui_get_focus_owner() if get_viewport() else null
	if focus_owner and (focus_owner is LineEdit or focus_owner is TextEdit):
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := event as InputEventKey
		if k.keycode == tecla_activacion or k.physical_keycode == tecla_activacion:
			alternar_luces()
			get_viewport().set_input_as_handled()


func alternar_luces() -> void:
	modo_luces = (modo_luces + 1) % 3


func encender_luces(modo: int) -> void:
	modo_luces = clampi(modo, 0, 2)


func set_conductor_presente(presente: bool) -> void:
	conductor_presente = presente
	if not conductor_presente and _modo_remoto < 0:
		modo_luces = 0
		_energia_actual = 0.0
		_energia_cocullo_actual = 0.0
		_factor_altas = 0.0
		_aplicar_estado_visual(0.0, 0.0, 0.0, true)


func aplicar_estado_red(modo: int) -> void:
	_modo_remoto = clampi(modo, 0, 2)
	modo_luces = _modo_remoto


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var obj_energia := 0.0
	var obj_cocullo := 0.0
	var obj_altas := 0.0

	if _modo_remoto >= 0 or esta_activo():
		if modo_luces == 1:
			obj_energia = 1.0
			obj_cocullo = 0.75
			obj_altas = 0.0
		elif modo_luces == 2:
			obj_energia = 1.0
			obj_cocullo = 1.0
			obj_altas = 1.0

	# Early-exit real: 0% CPU cuando las luces están apagadas y ya convergieron
	if (
		absf(_energia_actual - obj_energia) < 0.002
		and absf(_energia_cocullo_actual - obj_cocullo) < 0.002
		and absf(_factor_altas - obj_altas) < 0.002
	):
		if obj_energia <= 0.002:
			if _ultimo_visible:
				_aplicar_estado_visual(0.0, 0.0, 0.0, true)
			return
		# Si están encendidas, solo alinear el lightmask al suelo cada INTERVALO_RAYCAST_SUELO
		_timer_raycast += delta
		if _timer_raycast >= INTERVALO_RAYCAST_SUELO:
			_timer_raycast = 0.0
			_actualizar_transform_suelo(obj_altas)
		return

	_energia_actual = lerpf(_energia_actual, obj_energia, minf(delta * 14.0, 1.0))
	_energia_cocullo_actual = lerpf(_energia_cocullo_actual, obj_cocullo, minf(delta * 14.0, 1.0))
	_factor_altas = lerpf(_factor_altas, obj_altas, minf(delta * 8.0, 1.0))

	_aplicar_estado_visual(_energia_actual, _energia_cocullo_actual, _factor_altas, false)
	_timer_raycast += delta
	if _timer_raycast >= INTERVALO_RAYCAST_SUELO:
		_timer_raycast = 0.0
		_actualizar_transform_suelo(_factor_altas)


func _aplicar_estado_visual(energia: float, cocullo: float, altas_t: float, forzar: bool) -> void:
	var vis := energia > 0.01
	var coc_vis := cocullo > 0.01

	var alcance := lerpf(alcance_bajas, alcance_altas, altas_t)
	var radio_fin := lerpf(radio_final_bajas, radio_final_altas, altas_t)
	var pitch_rad := deg_to_rad(lerpf(pitch_bajas_deg, pitch_altas_deg, altas_t))
	var int_cono := lerpf(intensidad_cono_bajas, intensidad_cono_altas, altas_t) * energia
	var int_suelo := lerpf(intensidad_suelo_bajas, intensidad_suelo_altas, altas_t) * energia
	var int_halo := lerpf(intensidad_halo_bajas, intensidad_halo_altas, altas_t) * energia
	var int_coc := intensidad_cocullos * cocullo

	for piv in _pivotes_cono:
		if is_instance_valid(piv):
			piv.rotation.x = pitch_rad

	for mi in _meshes_cono:
		if is_instance_valid(mi):
			if mi.visible != vis:
				mi.visible = vis
			if vis:
				mi.position = Vector3(0.0, 0.0, -alcance * 0.5)
				mi.scale = Vector3(radio_fin, alcance, radio_fin * 0.68)
				mi.set_instance_shader_parameter("inst_intensidad", int_cono)

	for h in _halos_faro:
		if is_instance_valid(h):
			if h.visible != vis:
				h.visible = vis
			if vis:
				h.set_instance_shader_parameter("inst_intensidad", int_halo)

	for hc in _halos_cocullo:
		if is_instance_valid(hc):
			if hc.visible != coc_vis:
				hc.visible = coc_vis
			if coc_vis:
				hc.set_instance_shader_parameter("inst_intensidad", int_coc)

	if is_instance_valid(_mesh_suelo):
		if _mesh_suelo.visible != (vis and _ultimo_estado_suelo_ok):
			_mesh_suelo.visible = vis and _ultimo_estado_suelo_ok
		if vis:
			_mesh_suelo.set_instance_shader_parameter("inst_intensidad", int_suelo)

	if is_instance_valid(_spot_relleno):
		if _spot_relleno.visible != vis:
			_spot_relleno.visible = vis
		if vis:
			_spot_relleno.light_energy = lerpf(energia_spot_relleno_bajas, energia_spot_relleno_altas, altas_t) * energia
			_spot_relleno.spot_range = lerpf(rango_spot_bajas, rango_spot_altas, altas_t)
			_spot_relleno.spot_angle = lerpf(angulo_spot_bajas, angulo_spot_altas, altas_t)
			_spot_relleno.rotation.x = deg_to_rad(lerpf(-3.8, -1.2, altas_t))

	if forzar or vis != _ultimo_visible or vis:
		var em_energy := lerpf(4.8, 8.5, altas_t) * energia if vis else 0.0
		for mat_em in _materiales_emision:
			if is_instance_valid(mat_em):
				mat_em.emission = color_luz
				mat_em.emission_energy_multiplier = em_energy

	_ultimo_visible = vis


func _actualizar_transform_suelo(altas_t: float) -> void:
	if not is_instance_valid(_mesh_suelo) or not _mesh_suelo.is_inside_tree():
		return
	var largo := lerpf(largo_suelo_bajas, largo_suelo_altas, altas_t)
	var ancho := lerpf(ancho_suelo_bajas, ancho_suelo_altas, altas_t)

	var origen_w := to_global(_centro_origen_local)
	var fwd := -global_transform.basis.z.normalized()
	var centro_proy_w := origen_w + fwd * (largo * 0.37)

	var hit_pos := centro_proy_w
	var hit_normal := Vector3.UP
	var altura_factor := 1.0
	var ok := false

	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space != null:
		# Raycast bajo el punto medio delantero para alinear la proyección a pendientes
		var q_orig := centro_proy_w + Vector3.UP * 2.5
		var q_dest := centro_proy_w + Vector3.DOWN * 5.0
		var q := PhysicsRayQueryParameters3D.create(q_orig, q_dest)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		q.exclude = _exclude_rids
		var res := space.intersect_ray(q)
		if not res.is_empty():
			ok = true
			hit_pos = res["position"] as Vector3
			hit_normal = (res["normal"] as Vector3).normalized()
			var dist_y := absf((origen_w.y - 1.0) - hit_pos.y)
			altura_factor = clampf(1.0 - maxf(dist_y - 0.35, 0.0) / 3.0, 0.15, 1.0)

	if not ok:
		# Fallback geométrico al nivel de llantas del camión (y local = 0)
		hit_pos = to_global(Vector3(_centro_origen_local.x, 0.02, _centro_origen_local.z)) + fwd * (largo * 0.37)
		hit_normal = global_transform.basis.y.normalized()
		altura_factor = 0.85

	# Raycast frontal ligero para recortar suavemente cono y lightmask si hay un muro enfrente
	var corte_suelo_obj := 1.0
	var corte_cono_obj := 1.0
	var alcance_cono := lerpf(alcance_bajas, alcance_altas, altas_t)
	if space != null:
		var q_fwd := PhysicsRayQueryParameters3D.create(origen_w + fwd * 0.25, origen_w + fwd * maxf(largo, alcance_cono))
		q_fwd.collide_with_areas = false
		q_fwd.collide_with_bodies = true
		q_fwd.exclude = _exclude_rids
		var res_fwd := space.intersect_ray(q_fwd)
		if not res_fwd.is_empty():
			var d_hit := origen_w.distance_to(res_fwd["position"] as Vector3)
			# Compensar el desplazamiento del plano del suelo (-0.13*largo) para que el corte caiga justo en el muro
			var inicio_plano := -largo * 0.13
			corte_suelo_obj = clampf((d_hit - inicio_plano + 0.6) / maxf(largo, 1.0), 0.05, 1.0)
			corte_cono_obj = clampf((d_hit + 0.4) / maxf(alcance_cono, 1.0), 0.05, 1.0)

	_corte_suelo_actual = lerpf(_corte_suelo_actual, corte_suelo_obj, 0.45)
	_corte_cono_actual = lerpf(_corte_cono_actual, corte_cono_obj, 0.45)

	var right := fwd.cross(hit_normal)
	if right.length_squared() < 0.0001:
		right = global_transform.basis.x
	right = right.normalized()
	var fwd_plano := hit_normal.cross(right).normalized()
	var basis_suelo := Basis(right * ancho, hit_normal, -fwd_plano * largo)

	_mesh_suelo.global_transform = Transform3D(basis_suelo, hit_pos + hit_normal * OFFSET_SUELO)
	_mesh_suelo.set_instance_shader_parameter("inst_altura_factor", altura_factor)
	_mesh_suelo.set_instance_shader_parameter("inst_corte_t", _corte_suelo_actual)
	for mi in _meshes_cono:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("inst_corte_t", _corte_cono_actual)
	_ultimo_estado_suelo_ok = true
