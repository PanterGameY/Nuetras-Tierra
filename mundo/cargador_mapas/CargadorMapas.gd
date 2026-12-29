class_name CargadorMapas
extends Node3D

## CargadorMapas.gd — Carga un mapa .ntmap y arranca directamente el juego.
## No incluye UI del editor, cámara del editor ni el sol estático del editor.

const RUTA_MAPA_DEFECTO := "res://mundo/editor_mapas/mapas_defecto/ciudad_prueba_grande.ntmap"
const ESCENA_HUB_MAPAS := "res://mundo/editor_mapas/HubEditorMapas.tscn"

@onready var controlador_terreno: ControladorTerreno = $ControladorTerreno
@onready var controlador_carreteras: ControladorCarreteras = $ControladorCarreteras
@onready var controlador_objetos: ControladorObjetos = $ControladorObjetos
@onready var controlador_spawn: ControladorSpawn = $ControladorSpawn
@onready var modo_prueba: ModoPrueba = $ModoPrueba

var controlador_equipamiento: ControladorEquipamientoVias = null

const ControladorAgua = preload("res://mundo/editor_mapas/ControladorAgua.gd")
const ControladorMuros = preload("res://mundo/editor_mapas/ControladorMuros.gd")
const ControladorEstacionamientos = preload("res://mundo/editor_mapas/ControladorEstacionamientos.gd")
const ControladorConcreto = preload("res://mundo/editor_mapas/ControladorConcreto.gd")
const ControladorGasolineras = preload("res://mundo/editor_mapas/ControladorGasolineras.gd")
const ControladorZonificacion = preload("res://mundo/editor_mapas/ControladorZonificacion.gd")
const PantallaCargaMapaScript = preload("res://mundo/cargador_mapas/PantallaCargaMapa.gd")

var controlador_agua: ControladorAgua = null
var controlador_muros: ControladorMuros = null
var controlador_estacionamientos: ControladorEstacionamientos = null
var controlador_concreto: ControladorConcreto = null
var controlador_gasolineras: ControladorGasolineras = null
var controlador_zonificacion: ControladorZonificacion = null

var controlador_sol_luna: ControladorSolLuna = null
var world_env_editor: WorldEnvironment = null
var _env_prueba: Environment = null
var _sky_mat_editor: ProceduralSkyMaterial = null

var _en_modo_multijugador: bool = false
var _distancia_renderizado: float = 600.0
var _ruta_mapa_actual: String = ""
var _nombre_mapa_actual: String = ""
var _cargando: bool = false
var _pantalla_carga: CanvasLayer = null

func _ready() -> void:
	_en_modo_multijugador = bool(Engine.get_meta("nt_mp_modo_activo", false)) and multiplayer != null and multiplayer.has_multiplayer_peer()

	controlador_equipamiento = ControladorEquipamientoVias.new()
	controlador_equipamiento.name = "ControladorEquipamientoVias"
	add_child(controlador_equipamiento)

	if controlador_carreteras:
		if controlador_terreno:
			controlador_carreteras.controlador_terreno = controlador_terreno
		controlador_carreteras.equipamiento_controller = controlador_equipamiento
		controlador_equipamiento.road_container = controlador_carreteras.road_container
		controlador_equipamiento.controlador_carreteras = controlador_carreteras

	_configurar_entorno_iluminacion()

	controlador_agua = ControladorAgua.new()
	controlador_agua.name = "ControladorAgua"
	controlador_agua.controlador_terreno = controlador_terreno
	add_child(controlador_agua)

	controlador_muros = ControladorMuros.new()
	controlador_muros.name = "ControladorMuros"
	controlador_muros.controlador_terreno = controlador_terreno
	add_child(controlador_muros)

	controlador_estacionamientos = ControladorEstacionamientos.new()
	controlador_estacionamientos.name = "ControladorEstacionamientos"
	controlador_estacionamientos.controlador_terreno = controlador_terreno
	controlador_estacionamientos.controlador_carreteras = controlador_carreteras
	add_child(controlador_estacionamientos)

	controlador_concreto = ControladorConcreto.new()
	controlador_concreto.name = "ControladorConcreto"
	controlador_concreto.controlador_terreno = controlador_terreno
	add_child(controlador_concreto)

	controlador_gasolineras = ControladorGasolineras.new()
	controlador_gasolineras.name = "ControladorGasolineras"
	controlador_gasolineras.controlador_terreno = controlador_terreno
	controlador_gasolineras.controlador_carreteras = controlador_carreteras
	add_child(controlador_gasolineras)

	if controlador_objetos:
		controlador_objetos.controlador_terreno = controlador_terreno
		controlador_objetos.controlador_carreteras = controlador_carreteras

	controlador_zonificacion = ControladorZonificacion.new()
	controlador_zonificacion.name = "ControladorZonificacion"
	controlador_zonificacion.controlador_terreno = controlador_terreno
	controlador_zonificacion.controlador_carreteras = controlador_carreteras
	controlador_zonificacion.controlador_objetos = controlador_objetos
	add_child(controlador_zonificacion)

	if is_instance_valid(modo_prueba):
		if _en_modo_multijugador:
			# En online no debe existir ModoPrueba con en_prueba=false, porque las zonas
			# interactivas (ZonaAlquilerTrailer / ZonaCargaInteractiva) lo interpretan
			# como modo editor y desactivan su lógica de juego.
			remove_child(modo_prueba)
			modo_prueba.queue_free()
			modo_prueba = null
		else:
			modo_prueba.permitir_volver_al_editor = false
			if not modo_prueba.prueba_finalizada.is_connected(_on_prueba_finalizada):
				modo_prueba.prueba_finalizada.connect(_on_prueba_finalizada)

	call_deferred("_cargar_y_arrancar")

func _configurar_entorno_iluminacion() -> void:
	world_env_editor = find_child("WorldEnvironment", true, false) as WorldEnvironment
	if not world_env_editor:
		world_env_editor = WorldEnvironment.new()
		world_env_editor.name = "WorldEnvironment"
		add_child(world_env_editor)

	# Cielo ligero de respaldo (se usa si el usuario elige calidad de cielo 0)
	_sky_mat_editor = ProceduralSkyMaterial.new()
	_sky_mat_editor.sky_top_color = Color(0.20, 0.44, 0.76, 1.0)
	_sky_mat_editor.sky_horizon_color = Color(0.62, 0.76, 0.88, 1.0)
	_sky_mat_editor.ground_bottom_color = Color(0.16, 0.18, 0.20, 1.0)
	_sky_mat_editor.ground_horizon_color = Color(0.55, 0.62, 0.68, 1.0)
	_sky_mat_editor.sun_curve = 0.08

	# Entorno completo con cielo_sky.gdshader (modo juego)
	var env_p := Environment.new()
	env_p.background_mode = Environment.BG_SKY

	var sky_mat := ShaderMaterial.new()
	var sky_shader = load("res://shaders/cielo_sky.gdshader")
	if sky_shader:
		sky_mat.shader = sky_shader
		sky_mat.set_shader_parameter("sky_day", Color(0.25, 0.45, 0.70, 1))
		sky_mat.set_shader_parameter("horizon_day", Color(0.68, 0.77, 0.85, 1))
		sky_mat.set_shader_parameter("sky_sunset", Color(0.18, 0.22, 0.42, 1))
		sky_mat.set_shader_parameter("horizon_sunset", Color(0.92, 0.52, 0.22, 1))
		sky_mat.set_shader_parameter("sky_night", Color(0.03, 0.04, 0.08, 1))
		sky_mat.set_shader_parameter("horizon_night", Color(0.06, 0.08, 0.14, 1))
		sky_mat.set_shader_parameter("day_night_mix", 0.8)
		sky_mat.set_shader_parameter("use_directional_light", true)
		sky_mat.set_shader_parameter("horizon_exponent", 2.8)
		sky_mat.set_shader_parameter("sunset_amount_exponent", 0.4)
		sky_mat.set_shader_parameter("night_amount_exponent", 4.0)

		if ResourceLoader.exists("res://recursos/cielo/nubes/clouds_03.tres"):
			sky_mat.set_shader_parameter("cloud_tex_01", load("res://recursos/cielo/nubes/clouds_03.tres"))
		if ResourceLoader.exists("res://recursos/cielo/nubes/clouds_02.tres"):
			sky_mat.set_shader_parameter("cloud_tex_02", load("res://recursos/cielo/nubes/clouds_02.tres"))
		sky_mat.set_shader_parameter("cloud_color", Color(0.96, 0.97, 0.98, 1))
		sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.52, 0.58, 0.68, 1))
		sky_mat.set_shader_parameter("cloud_tiling", Vector2(1, 1))
		sky_mat.set_shader_parameter("wind_speed", Vector2(0.35, 0.18))
		sky_mat.set_shader_parameter("cloud_coverage", 0.35)
		sky_mat.set_shader_parameter("cloud_feather", 0.22)
		sky_mat.set_shader_parameter("cloud_depth", 3.0)
		sky_mat.set_shader_parameter("cloud_occlude_exponent", 1.5)
		if ResourceLoader.exists("res://recursos/cielo/nubes/clouds_07.tres"):
			sky_mat.set_shader_parameter("night_noise_01", load("res://recursos/cielo/nubes/clouds_07.tres"))
		if ResourceLoader.exists("res://recursos/cielo/nubes/clouds_05.tres"):
			sky_mat.set_shader_parameter("night_noise_02", load("res://recursos/cielo/nubes/clouds_05.tres"))
		sky_mat.set_shader_parameter("sun_scale", 0.045)
		sky_mat.set_shader_parameter("sun_strength", 3.5)
		sky_mat.set_shader_parameter("sun_color", Color(1, 0.97, 0.88, 1))
		sky_mat.set_shader_parameter("moon_scale", 0.035)
		sky_mat.set_shader_parameter("moon_strength", 4.0)
		sky_mat.set_shader_parameter("moon_color", Color(0.65, 0.75, 0.95, 1))

	var sky_res := Sky.new()
	sky_res.sky_material = sky_mat
	sky_res.radiance_size = Sky.RADIANCE_SIZE_64
	sky_res.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env_p.sky = sky_res
	env_p.set_meta("sky_shader_mat", sky_mat)
	env_p.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_p.ambient_light_sky_contribution = 0.82
	env_p.ambient_light_energy = 0.55
	env_p.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env_p.tonemap_mode = Environment.TONE_MAPPER_AGX
	env_p.tonemap_exposure = 1.16
	env_p.tonemap_white = 1.0
	env_p.glow_enabled = true
	env_p.glow_intensity = 0.14
	env_p.glow_bloom = 0.06
	env_p.glow_hdr_threshold = 1.15
	env_p.adjustment_enabled = true
	env_p.adjustment_contrast = 1.06
	env_p.adjustment_saturation = 0.95
	env_p.adjustment_brightness = 1.04
	env_p.fog_enabled = true
	env_p.fog_mode = Environment.FOG_MODE_DEPTH
	env_p.fog_light_color = Color(0.76, 0.83, 0.90, 1)
	env_p.fog_depth_begin = 210.0
	env_p.fog_depth_end = 560.0
	env_p.fog_aerial_perspective = 0.55
	env_p.fog_sky_affect = 0.0
	_env_prueba = env_p

	world_env_editor.environment = _env_prueba

	controlador_sol_luna = find_child("ControladorSolLuna", true, false) as ControladorSolLuna
	if not controlador_sol_luna:
		controlador_sol_luna = ControladorSolLuna.new()
		controlador_sol_luna.name = "ControladorSolLuna"

		var sun := DirectionalLight3D.new()
		sun.name = "SunLight"
		sun.shadow_enabled = false
		sun.shadow_bias = 0.03
		sun.shadow_normal_bias = 1.6
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 150.0
		controlador_sol_luna.add_child(sun)
		controlador_sol_luna.luz_sol = sun

		var moon := DirectionalLight3D.new()
		moon.name = "MoonLight"
		moon.light_color = Color(0.65, 0.78, 1.0)
		moon.shadow_enabled = false
		moon.shadow_bias = 0.03
		moon.directional_shadow_max_distance = 80.0
		controlador_sol_luna.add_child(moon)
		controlador_sol_luna.luz_luna = moon

		controlador_sol_luna.world_environment = world_env_editor
		controlador_sol_luna.azimut_sol = 41.0
		controlador_sol_luna.energia_maxima_sol = 1.34
		controlador_sol_luna.energia_maxima_luna = 0.34
		controlador_sol_luna.hora_actual = 11.5
		add_child(controlador_sol_luna)

func aplicar_calidad_cielo_prueba(cielo_calidad: int) -> void:
	if not _env_prueba:
		return
	var sky_res := _env_prueba.sky
	if sky_res:
		var shader_mat := _env_prueba.get_meta("sky_shader_mat", null) as ShaderMaterial
		if cielo_calidad <= 0 and _sky_mat_editor:
			sky_res.sky_material = _sky_mat_editor
			sky_res.radiance_size = Sky.RADIANCE_SIZE_64
			sky_res.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			_env_prueba.adjustment_enabled = false
			_env_prueba.fog_aerial_perspective = 0.0
		else:
			if shader_mat:
				sky_res.sky_material = shader_mat
			sky_res.radiance_size = Sky.RADIANCE_SIZE_64 if cielo_calidad == 1 else Sky.RADIANCE_SIZE_128
			sky_res.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			_env_prueba.adjustment_enabled = (cielo_calidad >= 2)
			_env_prueba.fog_aerial_perspective = 0.25 if cielo_calidad == 1 else 0.55

func aplicar_distancia_renderizado(dist: float) -> void:
	var d := clampf(dist, 250.0, 1500.0)
	_distancia_renderizado = d
	if _env_prueba:
		_env_prueba.fog_depth_begin = d * 0.35
		_env_prueba.fog_depth_end = d * 0.94
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.luz_sol.directional_shadow_max_distance = clampf(d * 0.25, 80.0, 220.0)
	if controlador_terreno and controlador_terreno.has_method("aplicar_distancia_renderizado"):
		controlador_terreno.call("aplicar_distancia_renderizado", d, null)
	if controlador_objetos and controlador_objetos.has_method("aplicar_distancia_visibilidad"):
		controlador_objetos.aplicar_distancia_visibilidad(d * 0.92)

func _obtener_ruta_mapa() -> String:
	var ruta := str(Engine.get_meta("nt_editor_mapa_ruta", "")).strip_edges()
	if not ruta.is_empty() and FileAccess.file_exists(ruta):
		return ruta
	var red := get_node_or_null("/root/Network")
	if red:
		var map_name := str(Engine.get_meta("nt_editor_mapa_nombre", ""))
		var map_path := str(red.get("current_map_path"))
		if map_name.is_empty():
			map_name = str(red.get("current_map_name"))
		if red.has_method("_resolver_ruta_mapa_local"):
			var resuelta := str(red.call("_resolver_ruta_mapa_local", map_path, map_name))
			if not resuelta.is_empty() and FileAccess.file_exists(resuelta):
				return resuelta
		if not map_path.is_empty() and FileAccess.file_exists(map_path):
			return map_path
	return ""

func _leer_texto_ntmap(ruta_archivo: String) -> String:
	if ruta_archivo.is_empty() or not FileAccess.file_exists(ruta_archivo):
		return ""
	var usa_cabecera := false
	var f_cab := FileAccess.open(ruta_archivo, FileAccess.READ)
	if f_cab:
		var cabecera := f_cab.get_buffer(4)
		f_cab.close()
		usa_cabecera = (cabecera == "GCPF".to_utf8_buffer()) or (cabecera == PackedByteArray([0x28, 0xB5, 0x2F, 0xFD]))
	if not usa_cabecera:
		var f_plain := FileAccess.open(ruta_archivo, FileAccess.READ)
		if f_plain:
			var txt_p := f_plain.get_as_text()
			f_plain.close()
			if txt_p.strip_edges().begins_with("{"):
				return txt_p
	for modo in [FileAccess.COMPRESSION_ZSTD, FileAccess.COMPRESSION_GZIP]:
		var f_comp := FileAccess.open_compressed(ruta_archivo, FileAccess.READ, modo)
		if f_comp:
			var txt_c := f_comp.get_as_text()
			f_comp.close()
			if txt_c.strip_edges().begins_with("{"):
				return txt_c
	var f_respaldo := FileAccess.open(ruta_archivo, FileAccess.READ)
	if f_respaldo:
		var txt_r := f_respaldo.get_as_text()
		f_respaldo.close()
		return txt_r
	return ""

func _reportar_carga(progreso: float, estado: String, detalle: String = "", paso_texto: String = "") -> void:
	if is_instance_valid(_pantalla_carga) and _pantalla_carga.has_method("actualizar_progreso"):
		_pantalla_carga.actualizar_progreso(progreso, estado, detalle, paso_texto)

func _cargar_y_arrancar() -> void:
	if _cargando:
		return
	_cargando = true
	var ruta := _obtener_ruta_mapa()
	if ruta.is_empty():
		ruta = RUTA_MAPA_DEFECTO
	_ruta_mapa_actual = ruta
	_nombre_mapa_actual = str(Engine.get_meta("nt_editor_mapa_nombre", ""))
	if _nombre_mapa_actual.is_empty():
		_nombre_mapa_actual = ruta.get_file().get_basename()

	if _en_modo_multijugador:
		_pantalla_carga = PantallaCargaMapaScript.obtener_activa(get_tree())
		if _pantalla_carga == null:
			_pantalla_carga = get_tree().root.get_node_or_null("PantallaCargaOnline") as CanvasLayer
	else:
		_pantalla_carga = PantallaCargaMapaScript.obtener_o_crear(get_tree(), _nombre_mapa_actual)

	var t_total_ini: int = Time.get_ticks_msec()
	_reportar_carga(0.20, "LEYENDO ARCHIVO DEL MAPA", _nombre_mapa_actual, "PASO 1 / 12")
	await get_tree().process_frame

	var t_datos_ini: int = Time.get_ticks_msec()
	var du_cache := get_node_or_null("/root/DatosUsuario")
	var datos_precargados: Dictionary = {}
	if du_cache and "mapa_coordenadas_cache" in du_cache and du_cache.mapa_coordenadas_cache.has(ruta):
		var entry = du_cache.mapa_coordenadas_cache[ruta]
		if entry is Dictionary:
			datos_precargados = entry

	if datos_precargados.is_empty():
		var red_cache := get_node_or_null("/root/Network")
		if red_cache and red_cache.has_method("obtener_ntmap_precargado"):
			datos_precargados = red_cache.call("obtener_ntmap_precargado", ruta)
			if not datos_precargados.is_empty() and du_cache and "mapa_coordenadas_cache" in du_cache:
				du_cache.mapa_coordenadas_cache[ruta] = datos_precargados

	if not datos_precargados.is_empty():
		print("[PERF CargadorMapas] ntmap_cache=%dms" % (Time.get_ticks_msec() - t_datos_ini))
		_reportar_carga(0.24, "COORDENADAS EN MEMORIA", "Construyendo mundo desde caché de ubicaciones...", "PASO 2 / 12")
		var datos_dict: Dictionary = datos_precargados.duplicate(false)
		await _aplicar_estado_mapa_progresivo(datos_dict, ruta)
		datos_dict.clear()
	else:
		var texto := _leer_texto_ntmap(ruta)
		if not texto.is_empty():
			_reportar_carga(0.24, "INTERPRETANDO DATOS DEL MAPA", "Analizando coordenadas .ntmap...", "PASO 2 / 12")
			await get_tree().process_frame
			var json := JSON.new()
			var parse_err := json.parse(texto)
			texto = "" # Liberar texto crudo lo antes posible para reducir picos de RAM
			if parse_err == OK and json.data is Dictionary:
				var datos_base: Dictionary = json.data
				if du_cache and "mapa_coordenadas_cache" in du_cache:
					du_cache.mapa_coordenadas_cache[ruta] = datos_base
				print("[PERF CargadorMapas] ntmap_parse=%dms" % (Time.get_ticks_msec() - t_datos_ini))
				var datos_dict: Dictionary = datos_base.duplicate(false)
				await _aplicar_estado_mapa_progresivo(datos_dict, ruta)
				datos_dict.clear()
			else:
				push_warning("[CargadorMapas] No se pudo interpretar el mapa: " + ruta)
		else:
			push_warning("[CargadorMapas] No se pudo leer el mapa: " + ruta)

	var t_mp_ini: int = Time.get_ticks_msec()
	_validar_spawn_antes_de_jugar()
	await _iniciar_juego_progresivo()
	print("[PERF CargadorMapas] modo_prueba=%dms | TOTAL=%dms" % [Time.get_ticks_msec() - t_mp_ini, Time.get_ticks_msec() - t_total_ini])

	await get_tree().process_frame

	_cargando = false
	print("[CargadorMapas] Carga finalizada (_cargando=false).")
	if is_instance_valid(_pantalla_carga):
		if _pantalla_carga.has_method("finalizar_y_ocultar"):
			_pantalla_carga.finalizar_y_ocultar()
		elif _pantalla_carga.has_method("marcar_mapa_listo"):
			_pantalla_carga.marcar_mapa_listo()
		_pantalla_carga = null

func _aplicar_estado_mapa_progresivo(datos: Dictionary, ruta_archivo: String) -> void:
	if datos.has("nombre") and not str(datos["nombre"]).strip_edges().is_empty():
		_nombre_mapa_actual = str(datos["nombre"])
		if is_instance_valid(_pantalla_carga) and _pantalla_carga.has_method("establecer_nombre_mapa"):
			_pantalla_carga.establecer_nombre_mapa(_nombre_mapa_actual)

	# 1. Terreno base y regiones
	var t_etapa: int = Time.get_ticks_msec()
	_reportar_carga(0.28, "CARGANDO TERRENO", "Leyendo regiones de elevación...", "PASO 3 / 12")
	var cargo_terreno := false
	if controlador_terreno:
		var dir_datos := str(datos.get("terreno_dir", "")).strip_edges()
		var dir_defecto := ruta_archivo.get_basename() + "_terreno"
		var dir_elegido := ""
		if not dir_datos.is_empty() and _terreno_tiene_regiones(dir_datos):
			dir_elegido = dir_datos
		elif not dir_defecto.is_empty() and _terreno_tiene_regiones(dir_defecto):
			dir_elegido = dir_defecto
		if not dir_elegido.is_empty():
			cargo_terreno = controlador_terreno.cargar_terreno(dir_elegido)
		elif controlador_terreno.has_method("_tiene_regiones_terreno") and controlador_terreno.call("_tiene_regiones_terreno", dir_defecto):
			cargo_terreno = controlador_terreno.cargar_terreno(dir_defecto)
		if datos.has("terreno_regiones") and datos["terreno_regiones"] is Array:
			controlador_terreno.asegurar_regiones_online(datos["terreno_regiones"])
			datos.erase("terreno_regiones")
	print("[PERF CargadorMapas] terreno=%dms" % (Time.get_ticks_msec() - t_etapa))
	await get_tree().process_frame

	# 2. Carreteras
	t_etapa = Time.get_ticks_msec()
	if datos.has("carreteras") and datos["carreteras"] is Array:
		var arr_carr: Array = datos["carreteras"]
		if not arr_carr.is_empty():
			_reportar_carga(0.35, "CONSTRUYENDO CARRETERAS", "Generando red vial...", "PASO 4 / 12")
			controlador_carreteras.deserializar_carreteras(arr_carr)
			await get_tree().process_frame
		datos.erase("carreteras")
	print("[PERF CargadorMapas] carreteras=%dms" % (Time.get_ticks_msec() - t_etapa))

	# 3. Equipamiento vial
	t_etapa = Time.get_ticks_msec()
	if datos.has("equipamiento_vias") and datos["equipamiento_vias"] is Array and controlador_equipamiento:
		var arr_eq: Array = datos["equipamiento_vias"]
		if not arr_eq.is_empty():
			_reportar_carga(0.41, "COLOCANDO SEÑALIZACIÓN", "Instalando postes y equipamiento (%d)..." % arr_eq.size(), "PASO 5 / 12")
			if controlador_equipamiento.has_method("deserializar_equipamiento_progresivo"):
				await controlador_equipamiento.deserializar_equipamiento_progresivo(
					arr_eq,
					75,
					func(actual: int, total: int):
						var frac := float(actual) / float(maxi(total, 1))
						_reportar_carga(0.41 + frac * 0.04, "COLOCANDO SEÑALIZACIÓN", "Instalando equipamiento %d / %d..." % [actual, total], "PASO 5 / 12")
				)
			else:
				controlador_equipamiento.deserializar_equipamiento(arr_eq)
		datos.erase("equipamiento_vias")
	print("[PERF CargadorMapas] equipamiento=%dms" % (Time.get_ticks_msec() - t_etapa))

	# 4. Muros y barreras
	t_etapa = Time.get_ticks_msec()
	if datos.has("muros") and datos["muros"] is Array and controlador_muros:
		var arr_m: Array = datos["muros"]
		if not arr_m.is_empty():
			_reportar_carga(0.45, "CONSTRUYENDO MUROS", "Aplicando estructuras (%d)..." % arr_m.size(), "PASO 6 / 12")
			controlador_muros.deserializar_muros(arr_m)
		datos.erase("muros")

	# 5. Estacionamientos, zonas de concreto y gasolineras
	if datos.has("estacionamientos") and datos["estacionamientos"] is Array and controlador_estacionamientos:
		var arr_est: Array = datos["estacionamientos"]
		if not arr_est.is_empty():
			_reportar_carga(0.49, "PREPARANDO PARQUEADEROS", "Cargando áreas de estacionamiento (%d)..." % arr_est.size(), "PASO 7 / 12")
			controlador_estacionamientos.deserializar_estacionamientos(arr_est)
		datos.erase("estacionamientos")

	if datos.has("zonas_concreto") and datos["zonas_concreto"] is Array and controlador_concreto:
		var arr_zc: Array = datos["zonas_concreto"]
		if not arr_zc.is_empty():
			controlador_concreto.deserializar_zonas(arr_zc)
		datos.erase("zonas_concreto")

	if datos.has("gasolineras") and datos["gasolineras"] is Array and controlador_gasolineras:
		var arr_gas: Array = datos["gasolineras"]
		if not arr_gas.is_empty():
			controlador_gasolineras.deserializar_gasolineras(arr_gas)
		datos.erase("gasolineras")

	if datos.has("zonas_cs2") and datos["zonas_cs2"] is Array and controlador_zonificacion:
		var arr_zcs: Array = datos["zonas_cs2"]
		if not arr_zcs.is_empty():
			_reportar_carga(0.54, "CARGANDO ZONIFICACIÓN", "Preparando lotes y zonas...", "PASO 8 / 12")
			controlador_zonificacion.deserializar_zonas(arr_zcs)
		datos.erase("zonas_cs2")
	print("[PERF CargadorMapas] muros_y_zonas=%dms" % (Time.get_ticks_msec() - t_etapa))

	# 6. Objetos 3D en 2 fases (Fase 1: cercanos al spawn <260m para entrar rápido; Fase 2: streaming en fondo)
	t_etapa = Time.get_ticks_msec()
	if datos.has("objetos") and datos["objetos"] is Array:
		var lista_obj: Array = datos["objetos"]
		if not lista_obj.is_empty():
			var centro_spawn := Vector3.ZERO
			if datos.has("spawn") and datos["spawn"] is Dictionary:
				var sp_d: Dictionary = datos["spawn"]
				var sp_pos = sp_d.get("posicion", sp_d.get("pos", null))
				if sp_pos is Array and sp_pos.size() >= 3:
					centro_spawn = Vector3(float(sp_pos[0]), float(sp_pos[1]), float(sp_pos[2]))
			_reportar_carga(0.56, "CARGANDO ZONA CERCANA", "Priorizando objetos cercanos al punto de inicio...", "PASO 9 / 12")
			await get_tree().process_frame
			if controlador_objetos.has_method("deserializar_objetos_2fases"):
				await controlador_objetos.deserializar_objetos_2fases(
					lista_obj,
					centro_spawn,
					260.0,
					func(actual: int, total: int):
						var frac := float(actual) / float(maxi(total, 1))
						_reportar_carga(
							0.56 + frac * 0.18,
							"CARGANDO ZONA CERCANA",
							"Instanciando entorno inmediato %d / %d..." % [actual, total],
							"PASO 9 / 12"
						)
				)
			elif controlador_objetos.has_method("deserializar_objetos_progresivo"):
				await controlador_objetos.deserializar_objetos_progresivo(
					lista_obj,
					func(actual: int, total: int):
						var frac := float(actual) / float(maxi(total, 1))
						_reportar_carga(
							0.56 + frac * 0.18,
							"CARGANDO OBJETOS DEL MAPA",
							"Instanciando %d / %d objetos..." % [actual, total],
							"PASO 9 / 12"
						),
					85,
					128
				)
			else:
				controlador_objetos.deserializar_objetos(lista_obj)
		datos.erase("objetos")
	print("[PERF CargadorMapas] objetos_fase1=%dms" % (Time.get_ticks_msec() - t_etapa))

	# 7. Vegetación MultiMesh por tipo de modelo
	t_etapa = Time.get_ticks_msec()
	if datos.has("vegetacion_multimesh") and datos["vegetacion_multimesh"] is Dictionary:
		var veg_dict: Dictionary = datos["vegetacion_multimesh"]
		if not veg_dict.is_empty():
			_reportar_carga(0.75, "SEMBRANDO VEGETACIÓN", "Preparando capas de follaje...", "PASO 10 / 12")
			if controlador_objetos.has_method("deserializar_vegetacion_multimesh_progresivo"):
				await controlador_objetos.deserializar_vegetacion_multimesh_progresivo(
					veg_dict,
					func(actual: int, total: int):
						var frac := float(actual) / float(maxi(total, 1))
						_reportar_carga(
							0.75 + frac * 0.08,
							"SEMBRANDO VEGETACIÓN",
							"Procesando capa %d / %d..." % [actual, total],
							"PASO 10 / 12"
						)
				)
			else:
				controlador_objetos.deserializar_vegetacion_multimesh(veg_dict)
		datos.erase("vegetacion_multimesh")
	print("[PERF CargadorMapas] vegetacion=%dms" % (Time.get_ticks_msec() - t_etapa))

	# 8. Agua, spawn, alturas de respaldo y hora del día
	_reportar_carga(0.84, "CONFIGURANDO ENTORNO", "Aplicando cuerpos de agua e iluminación...", "PASO 11 / 12")
	if datos.has("cuerpos_agua") and datos["cuerpos_agua"] is Array and controlador_agua:
		controlador_agua.deserializar_aguas(datos["cuerpos_agua"])
		datos.erase("cuerpos_agua")
	if datos.has("spawn") and datos["spawn"] is Dictionary and controlador_spawn:
		controlador_spawn.deserializar_spawn(datos["spawn"])
		datos.erase("spawn")
	if not cargo_terreno and datos.has("terreno_heights") and controlador_terreno and controlador_terreno.has_method("aplicar_alturas_online"):
		controlador_terreno.aplicar_alturas_online(datos["terreno_heights"])
		datos.erase("terreno_heights")
	if datos.has("hora_dia"):
		_aplicar_hora_dia(datos["hora_dia"])
		datos.erase("hora_dia")

func _aplicar_estado_mapa_dict(datos: Dictionary, ruta_archivo: String) -> void:
	if datos.has("nombre") and not str(datos["nombre"]).strip_edges().is_empty():
		_nombre_mapa_actual = str(datos["nombre"])

	var cargo_terreno := false
	if controlador_terreno:
		var dir_datos := str(datos.get("terreno_dir", "")).strip_edges()
		var dir_defecto := ruta_archivo.get_basename() + "_terreno"
		var dir_elegido := ""
		if not dir_datos.is_empty() and _terreno_tiene_regiones(dir_datos):
			dir_elegido = dir_datos
		elif not dir_defecto.is_empty() and _terreno_tiene_regiones(dir_defecto):
			dir_elegido = dir_defecto
		if not dir_elegido.is_empty():
			cargo_terreno = controlador_terreno.cargar_terreno(dir_elegido)
		elif controlador_terreno.has_method("_tiene_regiones_terreno") and controlador_terreno.call("_tiene_regiones_terreno", dir_defecto):
			cargo_terreno = controlador_terreno.cargar_terreno(dir_defecto)
		if datos.has("terreno_regiones") and datos["terreno_regiones"] is Array:
			controlador_terreno.asegurar_regiones_online(datos["terreno_regiones"])

	if datos.has("carreteras") and datos["carreteras"] is Array:
		controlador_carreteras.deserializar_carreteras(datos["carreteras"])
	if datos.has("equipamiento_vias") and datos["equipamiento_vias"] is Array and controlador_equipamiento:
		controlador_equipamiento.deserializar_equipamiento(datos["equipamiento_vias"])
	if datos.has("muros") and datos["muros"] is Array and controlador_muros:
		controlador_muros.deserializar_muros(datos["muros"])
	if datos.has("estacionamientos") and datos["estacionamientos"] is Array and controlador_estacionamientos:
		controlador_estacionamientos.deserializar_estacionamientos(datos["estacionamientos"])
	if datos.has("zonas_concreto") and datos["zonas_concreto"] is Array and controlador_concreto:
		controlador_concreto.deserializar_zonas(datos["zonas_concreto"])
	if datos.has("gasolineras") and datos["gasolineras"] is Array and controlador_gasolineras:
		controlador_gasolineras.deserializar_gasolineras(datos["gasolineras"])
	if datos.has("zonas_cs2") and datos["zonas_cs2"] is Array and controlador_zonificacion:
		controlador_zonificacion.deserializar_zonas(datos["zonas_cs2"])
	if datos.has("objetos") and datos["objetos"] is Array:
		controlador_objetos.deserializar_objetos(datos["objetos"])
	if datos.has("vegetacion_multimesh") and datos["vegetacion_multimesh"] is Dictionary:
		controlador_objetos.deserializar_vegetacion_multimesh(datos["vegetacion_multimesh"])
	if datos.has("cuerpos_agua") and datos["cuerpos_agua"] is Array and controlador_agua:
		controlador_agua.deserializar_aguas(datos["cuerpos_agua"])
	if datos.has("spawn") and datos["spawn"] is Dictionary and controlador_spawn:
		controlador_spawn.deserializar_spawn(datos["spawn"])
	if not cargo_terreno and datos.has("terreno_heights") and controlador_terreno and controlador_terreno.has_method("aplicar_alturas_online"):
		controlador_terreno.aplicar_alturas_online(datos["terreno_heights"])
	if datos.has("hora_dia"):
		_aplicar_hora_dia(datos["hora_dia"])

func _terreno_tiene_regiones(dir_terreno: String) -> bool:
	if dir_terreno.is_empty():
		return false
	if controlador_terreno and controlador_terreno.has_method("_tiene_regiones_terreno"):
		return bool(controlador_terreno.call("_tiene_regiones_terreno", dir_terreno))
	if not DirAccess.dir_exists_absolute(dir_terreno):
		return false
	var d := DirAccess.open(dir_terreno)
	if not d:
		return false
	for f in d.get_files():
		if f.ends_with(".res"):
			return true
	return false

func _aplicar_hora_dia(valor) -> void:
	if valor == null:
		return
	var numero := float(valor)
	var hora_solar := 11.0
	if numero >= 0.0 and numero <= 3.0 and is_equal_approx(numero, roundf(numero)):
		match int(roundf(numero)):
			0: hora_solar = 6.5
			1: hora_solar = 12.0
			2: hora_solar = 18.25
			3: hora_solar = 22.5
			_: hora_solar = 12.0
	else:
		hora_solar = clampf(numero, 0.0, 24.0)
	if controlador_sol_luna:
		controlador_sol_luna.hora_actual = hora_solar
	_actualizar_luces_nocturnas(hora_solar < 6.0 or hora_solar >= 19.5)

func _actualizar_luces_nocturnas(activar: bool) -> void:
	if not controlador_equipamiento:
		return
	var cola: Array[Node] = [controlador_equipamiento]
	while not cola.is_empty():
		var n = cola.pop_front()
		if n is Light3D:
			(n as Light3D).visible = activar
		for h in n.get_children():
			cola.append(h)

func _validar_spawn_antes_de_jugar() -> void:
	if not controlador_spawn or not controlador_terreno:
		return
	var pos_s: Vector3 = controlador_spawn.obtener_posicion()
	var h_t: float = controlador_terreno.obtener_altura(pos_s)
	if not is_nan(h_t) and not is_inf(h_t) and pos_s.y < h_t + 0.15:
		controlador_spawn.posicionar_spawn(Vector3(pos_s.x, h_t + 0.35, pos_s.z))

func _ocultar_ayudantes() -> void:
	if is_instance_valid(controlador_spawn):
		controlador_spawn.visible = false
	if is_instance_valid(controlador_carreteras):
		controlador_carreteras.deseleccionar_todo()
		controlador_carreteras.actualizar_cursor_via(Vector3.ZERO, false)
		controlador_carreteras.establecer_visibilidad_manejadores_curva(false)
		if controlador_carreteras.has_method("limpiar_preview_fija"):
			controlador_carreteras.limpiar_preview_fija()
	if is_instance_valid(controlador_gasolineras):
		controlador_gasolineras.establecer_manejadores_visibles(false)
		controlador_gasolineras.actualizar_cursor_gasolinera(Vector3.ZERO, false)
	if is_instance_valid(controlador_concreto):
		controlador_concreto.establecer_visibilidad_manejadores(false)
		controlador_concreto.actualizar_cursor_concreto(Vector3.ZERO, false)
	if is_instance_valid(controlador_estacionamientos):
		controlador_estacionamientos.establecer_visibilidad_manejadores(false)
		controlador_estacionamientos.actualizar_cursor_parqueo(Vector3.ZERO, false)
	if is_instance_valid(controlador_terreno):
		controlador_terreno.actualizar_cursor(Vector3.ZERO, false)
	if is_instance_valid(controlador_objetos):
		controlador_objetos.deseleccionar_objeto()
		controlador_objetos.limpiar_preview_pendiente()
		controlador_objetos.actualizar_cursor_objeto(Vector3.ZERO, false)
	if is_instance_valid(controlador_muros):
		controlador_muros.actualizar_cursor_muro(Vector3.ZERO, false)
	if is_instance_valid(controlador_agua):
		controlador_agua.actualizar_cursor_agua(Vector3.ZERO, false, "", 0.0)
	if is_instance_valid(controlador_equipamiento):
		if controlador_equipamiento.has_method("limpiar_seleccion_tramo"):
			controlador_equipamiento.limpiar_seleccion_tramo()
		if controlador_equipamiento.has_method("actualizar_cursor_reductor"):
			controlador_equipamiento.actualizar_cursor_reductor(Vector3.ZERO, false)
	if is_instance_valid(controlador_zonificacion):
		if controlador_zonificacion.has_method("mostrar_grilla_disponible"):
			controlador_zonificacion.mostrar_grilla_disponible(false)

func _proteger_vias_contra_oclusion() -> void:
	var contenedores: Array = []
	if controlador_carreteras and "road_container" in controlador_carreteras and is_instance_valid(controlador_carreteras.road_container):
		contenedores.append(controlador_carreteras.road_container)
	if is_instance_valid(controlador_concreto):
		contenedores.append(controlador_concreto)
	if is_instance_valid(controlador_estacionamientos):
		contenedores.append(controlador_estacionamientos)
	for root_c in contenedores:
		for m in (root_c as Node).find_children("*", "GeometryInstance3D", true, false):
			var gi := m as GeometryInstance3D
			if gi:
				gi.ignore_occlusion_culling = true

func _restaurar_rendimiento_juego_prueba() -> void:
	_proteger_vias_contra_oclusion()
	var sm := get_node_or_null("/root/SettingsManager")
	if sm and sm.has_method("apply_all_settings"):
		sm.apply_all_settings()
		if sm.has_method("obtener_distancia_render_efectiva"):
			var dist_ef: float = sm.call("obtener_distancia_render_efectiva", _distancia_renderizado)
			if controlador_objetos and controlador_objetos.has_method("aplicar_distancia_visibilidad"):
				controlador_objetos.aplicar_distancia_visibilidad(dist_ef)
			if controlador_terreno and controlador_terreno.has_method("aplicar_calidad_terreno"):
				controlador_terreno.aplicar_calidad_terreno(int(sm.get("current_calidad")), int(sm.get("follaje_calidad")), dist_ef)
		aplicar_calidad_cielo_prueba(int(sm.get("current_cielo_calidad")))
		return
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_2X
	Engine.max_fps = 0

func _iniciar_juego() -> void:
	await _iniciar_juego_progresivo()

func _iniciar_juego_progresivo() -> void:
	_ocultar_ayudantes()

	if is_instance_valid(world_env_editor) and _env_prueba:
		world_env_editor.environment = _env_prueba
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.energia_maxima_sol = 1.45
		controlador_sol_luna.luz_sol.directional_shadow_max_distance = clampf(_distancia_renderizado * 0.30, 100.0, 220.0)

	var spawn_xf := Transform3D.IDENTITY
	var modo_sp := "vehiculo"
	if controlador_spawn:
		spawn_xf = controlador_spawn.obtener_transform_spawn()
		modo_sp = controlador_spawn.obtener_modo_nombre()

	if _en_modo_multijugador:
		if is_instance_valid(modo_prueba):
			remove_child(modo_prueba)
			modo_prueba.queue_free()
			modo_prueba = null
		if controlador_terreno and "terrain" in controlador_terreno and is_instance_valid(controlador_terreno.terrain):
			controlador_terreno.terrain.free_editor_textures = true
		_restaurar_rendimiento_juego_prueba()
		if controlador_objetos and controlador_objetos.has_method("aplicar_distancia_visibilidad"):
			controlador_objetos.aplicar_distancia_visibilidad(380.0)
		Engine.set_meta("nt_mp_spawn_pos", spawn_xf.origin)
		if get_viewport() and get_viewport().get_camera_3d() == null:
			var cam_tmp := Camera3D.new()
			cam_tmp.name = "CamaraEsperaMP"
			cam_tmp.position = spawn_xf.origin + Vector3(0.0, 6.0, 12.0)
			add_child(cam_tmp)
			cam_tmp.look_at(spawn_xf.origin + Vector3(0.0, 1.0, 0.0), Vector3.UP)
			cam_tmp.make_current()
		if get_node_or_null("MultiplayerManager") == null:
			var mp_script := load("res://codigo/nucleo/red/MultiplayerManager.gd")
			if mp_script:
				var mp_mgr := Node.new()
				mp_mgr.name = "MultiplayerManager"
				mp_mgr.set_script(mp_script)
				add_child(mp_mgr)
		return

	if Engine.has_meta("nt_jugar_directo"):
		Engine.set_meta("nt_jugar_directo", false)
	if Engine.has_meta("nt_mp_spawn_pos"):
		Engine.remove_meta("nt_mp_spawn_pos")
	if controlador_terreno and "terrain" in controlador_terreno and is_instance_valid(controlador_terreno.terrain):
		controlador_terreno.terrain.free_editor_textures = true
	if modo_prueba:
		if modo_prueba.has_method("configurar_persistencia_mapa"):
			var db_mapas := get_node_or_null("/root/BaseDatosMapas")
			if db_mapas and db_mapas.has_method("obtener_clave_mapa"):
				var clave_mapa: String = db_mapas.call("obtener_clave_mapa", _ruta_mapa_actual, _nombre_mapa_actual)
				modo_prueba.call("configurar_persistencia_mapa", clave_mapa, _ruta_mapa_actual, _nombre_mapa_actual)
		if modo_prueba.has_method("iniciar_prueba_progresiva"):
			await modo_prueba.iniciar_prueba_progresiva(
				self,
				spawn_xf,
				modo_sp,
				func(frac: float, msg: String):
					_reportar_carga(0.86 + frac * 0.12, "PREPARANDO PARTIDA", msg, "PASO 12 / 12")
			)
		else:
			modo_prueba.iniciar_prueba(self, spawn_xf, modo_sp)
	# Asegurar que el HUD nunca muestre "VOLVER AL EDITOR" en el cargador.
	for b in find_children("*", "Button", true, false):
		if b is Button and (b as Button).text.to_upper().contains("VOLVER AL EDITOR"):
			(b as Button).queue_free()
	_reportar_carga(0.99, "OPTIMIZANDO RENDIMIENTO", "Ajustando calidad gráfica y distancia...", "PASO 12 / 12")
	_restaurar_rendimiento_juego_prueba()

func _on_prueba_finalizada() -> void:
	call_deferred("_volver_al_hub")

func _volver_al_hub() -> void:
	if Engine.has_meta("nt_jugar_directo"):
		Engine.set_meta("nt_jugar_directo", false)
	if Engine.has_meta("nt_mp_spawn_pos"):
		Engine.remove_meta("nt_mp_spawn_pos")
	if is_inside_tree():
		get_tree().change_scene_to_file(ESCENA_HUB_MAPAS)
