# ═══════════════════════════════════════════════════════════════════════════════
# AutoEntornoRealista.gd
# Mejora atmosférica universal ultra-ligera (~0 FPS):
# - Sombras direccionales falsas bajo árboles, postes y mobiliario urbano
#   sincronizadas con la posición real del sol/luna.
# - Niebla exponencial suave / perspectiva aérea sincronizada con la altura del sol.
# - Color grading fílmico cinematográfico dinámico (día, atardecer dorado, noche)
#   detrás del HUD.
# ═══════════════════════════════════════════════════════════════════════════════
extends Node

const SHADER_SOMBRA_ENTORNO := "res://shaders/sombra_entorno_universal.gdshader"
const SHADER_POST_CINE := "res://shaders/ui/post_cine_ligero.gdshader"
const TEX_CIELO_PANORAMA := "res://recursos/cielo/cielo_dia_panorama_nb.png"

var _mat_sombra_entorno: ShaderMaterial
var _mat_post_cine: ShaderMaterial
var _sky_mat_panorama: PanoramaSkyMaterial
var _canvas_post: CanvasLayer
var _ultimo_estado_sombras := -1
var _procesados: Dictionary = {}
var _sombras_creadas: Array[Node3D] = []
var _timer_clima := 0.0
var _cache_scene_id: int = 0
var _cache_env: WorldEnvironment = null
var _cache_sun: DirectionalLight3D = null

func _ready() -> void:
	if ResourceLoader.exists(SHADER_SOMBRA_ENTORNO):
		_mat_sombra_entorno = ShaderMaterial.new()
		_mat_sombra_entorno.shader = load(SHADER_SOMBRA_ENTORNO)
	if ResourceLoader.exists(TEX_CIELO_PANORAMA):
		_sky_mat_panorama = PanoramaSkyMaterial.new()
		_sky_mat_panorama.panorama = load(TEX_CIELO_PANORAMA)

	_crear_post_cine_ligero()
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_escanear_escena_actual")

func _crear_post_cine_ligero() -> void:
	if not ResourceLoader.exists(SHADER_POST_CINE):
		return
	_canvas_post = CanvasLayer.new()
	_canvas_post.name = "PostCineLigero"
	_canvas_post.layer = 0
	var rect := ColorRect.new()
	rect.name = "FiltroColor"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat_post_cine = ShaderMaterial.new()
	_mat_post_cine.shader = load(SHADER_POST_CINE)
	rect.material = _mat_post_cine
	_canvas_post.add_child(rect)
	add_child(_canvas_post)

func _process(delta: float) -> void:
	var sombras_on := _sombras_activas()
	var estado := 1 if sombras_on else 0
	if estado != _ultimo_estado_sombras:
		_ultimo_estado_sombras = estado
		_actualizar_visibilidad(sombras_on)

	_timer_clima += delta
	if _timer_clima >= 1.2:
		_timer_clima = 0.0
		_sincronizar_entorno_con_sol()

func _sombras_activas() -> bool:
	# 0 = Apagadas, 1 = Bajas (solo sombras falsas), 2+ = Medias/Altas (solo sombras reales)
	var sm = get_node_or_null("/root/SettingsManager")
	if sm and "current_sombras" in sm:
		return int(sm.current_sombras) == 1
	return true

func _escanear_escena_actual() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	_recorrer_nodo(root)
	_sincronizar_entorno_con_sol()

func _recorrer_nodo(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		_evaluar_prop(nodo as MeshInstance3D)
	for hijo in nodo.get_children():
		_recorrer_nodo(hijo)

func _on_node_added(node: Node) -> void:
	if node is MeshInstance3D:
		var n: String = node.name.to_lower()
		if n.contains("arbol") or n.contains("tree") or n.contains("pino") or n.contains("palma") or n.contains("poste") or n.contains("farola") or n.contains("surtidor"):
			call_deferred("_evaluar_prop", node)

func _evaluar_prop(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi) or mi.mesh == null:
		return
	var id := mi.get_instance_id()
	if _procesados.has(id):
		return
	var n: String = mi.name.to_lower()
	if n.contains("sombra") or n.contains("tapa") or n.contains("placa") or n.contains("abrazadera") or n.contains("soporte") or n.contains("tornillo") or mi.get_node_or_null("SombraEntorno") != null:
		return

	var es_arbol := n.contains("arbol") or n.contains("tree") or n.contains("pino") or n.contains("palma")
	var es_poste := n.contains("poste") or n.contains("farola") or n.contains("surtidor")
	if not es_arbol and not es_poste:
		return
	# No poner sombra de entorno dentro de vehículos
	var p := mi.get_parent()
	while p != null:
		if p.is_in_group("Vehiculo") or p.is_in_group("vehiculo"):
			return
		p = p.get_parent()

	_procesados[id] = true
	if _mat_sombra_entorno == null:
		return

	var aabb: AABB = mi.mesh.get_aabb()
	var radio: float = max(aabb.size.x, aabb.size.z)
	if es_arbol:
		radio = clamp(radio * 1.15, 2.4, 10.5)
	else:
		radio = clamp(radio * 1.30, 1.1, 3.6)

	var disc := MeshInstance3D.new()
	disc.name = "SombraEntorno"
	var plano := PlaneMesh.new()
	plano.size = Vector2(radio, radio)
	disc.mesh = plano
	disc.material_override = _mat_sombra_entorno
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(aabb.position.x + aabb.size.x * 0.5, aabb.position.y + 0.04, aabb.position.z + aabb.size.z * 0.5)
	disc.visible = _sombras_activas()
	mi.add_child(disc)
	_sombras_creadas.append(disc)

func _actualizar_visibilidad(sombras_on: bool) -> void:
	for i in range(_sombras_creadas.size() - 1, -1, -1):
		var s := _sombras_creadas[i]
		if not is_instance_valid(s):
			_sombras_creadas.remove_at(i)
			continue
		s.visible = sombras_on

func _sincronizar_entorno_con_sol() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var sid := root.get_instance_id()
	if sid != _cache_scene_id or not is_instance_valid(_cache_env) or not is_instance_valid(_cache_sun):
		_cache_scene_id = sid
		_cache_env = _buscar_clase(root, "WorldEnvironment") as WorldEnvironment
		_cache_sun = _buscar_luz_dominante(root)
	var env_node := _cache_env
	var sun_node := _cache_sun

	var sun_dir := Vector3(0.25, 0.72, -0.65).normalized()
	var sol_energia := 1.0
	if sun_node != null:
		sun_dir = sun_node.global_transform.basis.z.normalized()
		sol_energia = clampf(sun_node.light_energy, 0.0, 2.0)

	var sun_y := clampf(sun_dir.y, -0.3, 1.0)
	var golden_t := smoothstep(-0.04, 0.14, sun_y) * (1.0 - smoothstep(0.18, 0.48, sun_y))
	var noche_t := 1.0 - smoothstep(-0.06, 0.12, sun_y)
	var sol_int := clampf((sol_energia * 0.85) * smoothstep(0.0, 0.28, sun_y), 0.12, 1.0) if sun_y > 0.0 else clampf(sol_energia * 0.4, 0.08, 0.25)

	# 1. Sincronizar shader compartido de sombras falsas de entorno (árboles/postes)
	if is_instance_valid(_mat_sombra_entorno):
		_mat_sombra_entorno.set_shader_parameter("sun_dir_xz", Vector2(sun_dir.x, sun_dir.z))
		_mat_sombra_entorno.set_shader_parameter("sun_elev", clampf(sun_y, 0.08, 1.0))
		_mat_sombra_entorno.set_shader_parameter("sol_intensidad", sol_int)
		var col_sh_dia := Color(0.022, 0.036, 0.064, 1.0)
		var col_sh_gold := Color(0.048, 0.036, 0.068, 1.0)
		var col_sh_noche := Color(0.018, 0.022, 0.038, 1.0)
		var col_sh := col_sh_dia.lerp(col_sh_gold, golden_t * 0.7).lerp(col_sh_noche, noche_t)
		_mat_sombra_entorno.set_shader_parameter("color_sombra", col_sh)

	# 2. Sincronizar post-proceso cinematográfico ligero con la hora del día
	if is_instance_valid(_mat_post_cine):
		_mat_post_cine.set_shader_parameter("factor_golden", golden_t)
		_mat_post_cine.set_shader_parameter("factor_noche", noche_t)

	if env_node == null or env_node.environment == null:
		return
	var env := env_node.environment

	# 3. Asegurar el cielo panorámico correcto en todos los mapas exteriores
	var scene_name := root.name.to_lower()
	var es_interior_o_menu := scene_name.contains("garaje") or scene_name.contains("bodega") or scene_name.contains("menu")
	if _sky_mat_panorama != null and not es_interior_o_menu and env.background_mode == Environment.BG_SKY:
		if env.sky == null:
			var sky_nuevo := Sky.new()
			sky_nuevo.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			sky_nuevo.sky_material = _sky_mat_panorama
			env.sky = sky_nuevo
		else:
			env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			if env.sky.sky_material != _sky_mat_panorama:
				env.sky.sky_material = _sky_mat_panorama
		env.glow_enabled = false

	# 4. Niebla exponencial / perspectiva aérea sincronizada con el sol
	# Sin niebla mientras se edita en el Editor de Mapas (solo activa en juego o ModoPrueba)
	var en_editor_mapas := scene_name.contains("editormapas")
	if en_editor_mapas:
		var mp := root.get_node_or_null("ModoPrueba")
		if not (mp and mp.get("en_prueba") == true):
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
			return
	if not env.fog_enabled:
		env.fog_enabled = true
		env.fog_density = 0.0014
		env.fog_aerial_perspective = 0.72
		env.fog_sun_scatter = 0.24
		env.fog_sky_affect = 0.10
	var col_dia := Color(0.68, 0.80, 0.92, 1.0)
	var col_atardecer := Color(0.88, 0.62, 0.42, 1.0)
	var col_noche := Color(0.08, 0.12, 0.22, 1.0)
	if sun_y >= 0.45:
		env.fog_light_color = col_dia
	elif sun_y >= 0.08:
		env.fog_light_color = col_atardecer.lerp(col_dia, (sun_y - 0.08) / 0.37)
	elif sun_y >= -0.10:
		env.fog_light_color = col_noche.lerp(col_atardecer, (sun_y + 0.10) / 0.18)
	else:
		env.fog_light_color = col_noche

func _buscar_luz_dominante(root: Node) -> DirectionalLight3D:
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
		for hijo in actual.get_children():
			pila.append(hijo)
	return mejor

func _buscar_clase(nodo: Node, nombre_clase: String) -> Node:
	if nodo.get_class() == nombre_clase:
		return nodo
	for hijo in nodo.get_children():
		var res := _buscar_clase(hijo, nombre_clase)
		if res != null:
			return res
	return null
