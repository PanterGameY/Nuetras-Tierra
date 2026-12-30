class_name EditorMapas
extends Node3D

## EditorMapas.gd — Controlador principal del Editor de Mapas estilo Cities: Skylines
## Integra Terreno 3D (Terrain3D), Carreteras (Road Generator), Edificios, Vegetación, Spawn y Modo Prueba.

@onready var camara_editor: CamaraEditor = $CamaraEditor
@onready var controlador_terreno: ControladorTerreno = $ControladorTerreno
@onready var controlador_carreteras: ControladorCarreteras = $ControladorCarreteras
@onready var controlador_objetos: ControladorObjetos = $ControladorObjetos
@onready var controlador_spawn: ControladorSpawn = $ControladorSpawn
@onready var modo_prueba: ModoPrueba = $ModoPrueba
@onready var ui_editor: UIEditorMapas = $UIEditorMapas

const ControladorAcerasScript := preload("res://mundo/editor_mapas/ControladorAceras.gd")
var controlador_equipamiento: ControladorEquipamientoVias = null
var controlador_aceras: Node3D = null

const ControladorAgua = preload("res://mundo/editor_mapas/ControladorAgua.gd")
const ControladorMuros = preload("res://mundo/editor_mapas/ControladorMuros.gd")
const ControladorEstacionamientos = preload("res://mundo/editor_mapas/ControladorEstacionamientos.gd")
const ControladorConcreto = preload("res://mundo/editor_mapas/ControladorConcreto.gd")
const ControladorGasolineras = preload("res://mundo/editor_mapas/ControladorGasolineras.gd")
const ControladorZonificacion = preload("res://mundo/editor_mapas/ControladorZonificacion.gd")
const UIEditorHelpers = preload("res://mundo/editor_mapas/ui/UIEditorHelpers.gd")
var controlador_agua: ControladorAgua = null
var controlador_muros: ControladorMuros = null
var controlador_estacionamientos: ControladorEstacionamientos = null
var controlador_concreto: ControladorConcreto = null
var controlador_gasolineras: ControladorGasolineras = null
var controlador_zonificacion: ControladorZonificacion = null
var colab_manager: EditorColabManager = null
var _undo_redo: UndoRedo = UndoRedo.new()
var hora_actual_editor: int = 1
var controlador_sol_luna: ControladorSolLuna = null
var world_env_editor: WorldEnvironment = null # 0: Amanecer, 1: Mediodia, 2: Atardecer, 3: Noche
var _env_editor: Environment = null
var _env_prueba: Environment = null
var _sky_mat_editor: ProceduralSkyMaterial = null

var _categoria_activa: String = "terreno"
var _subherramienta_activa: String = "elevar"
var _puntero_presionado: bool = false
var _modo_camara_movil: String = "seleccionar" # "seleccionar" por defecto al entrar; "" = Pincel/Herramienta
var _puntos_rio_temp: Array[Vector3] = []
var _pos_puntero_pantalla: Vector2 = Vector2.ZERO
var _pos_impacto_terreno: Vector3 = Vector3.ZERO
var _impacto_valido: bool = false
const ControladorTraficoScript = preload("res://mundo/editor_mapas/ControladorTrafico.gd")
var _arrastrando_punto_carretera: bool = false
var _punto_carretera_fue_arrastrado: bool = false
var _rotando_punto_carretera_lado: int = 0
var _snap_vias_arrastre: Dictionary = {}
var controlador_trafico: Node3D = null
var _arrastrando_rotonda: bool = false
var _rotonda_centro_arrastre: Vector3 = Vector3.ZERO
var _rotonda_radio_arrastre: float = 18.0
var _arrastrando_rotonda_sel: bool = false
var _offset_arrastre_rotonda_sel: Vector3 = Vector3.ZERO
var _rotonda_sel_snapshot_pendiente: bool = false
var _arrastrando_cruce_preview: bool = false
var _cruce_centro_arrastre: Vector3 = Vector3.ZERO
var _arrastrando_cruce_sel: bool = false
var _offset_arrastre_cruce_sel: Vector3 = Vector3.ZERO
var _cruce_sel_snapshot_pendiente: bool = false
var _ultima_pos_mejorar_via: Vector3 = Vector3(1e9, 1e9, 1e9)
var _toque_via_pendiente: bool = false
var _inicio_toque_via: Vector2 = Vector2.ZERO
var _camara_arrastrada_via: bool = false
var _arrastrando_esquina_parqueo: bool = false
var _esquina_parqueo_idx_est: int = -1
var _esquina_parqueo_idx_esq: int = -1
var _arrastrando_punto_concreto: bool = false
var _punto_concreto_idx_zona: int = -1
var _punto_concreto_idx_pto: int = -1
var _arrastrando_punto_gasolinera: bool = false
var _punto_gasolinera_idx_zona: int = -1
var _punto_gasolinera_idx_pto: int = -1
var _arrastrando_objeto: Node3D = null
var _objeto_fue_arrastrado: bool = false
var _eje_arrastre_objeto: Vector3 = Vector3.ZERO
var _pos_inicio_arrastre_eje: Vector3 = Vector3.ZERO
var _pos_terreno_inicio_arrastre: Vector3 = Vector3.ZERO
var _plano_arrastre_objeto: Plane = Plane(Vector3.UP, 0.0)
var _hit_inicio_arrastre: Vector3 = Vector3.ZERO
var _offset_arrastre_libre: Vector3 = Vector3.ZERO
var _modo_mover_objeto: bool = false
var _arrastrando_camara: bool = false
var _pos_toque_pantalla_anterior: Vector2 = Vector2.ZERO
var _en_modo_multijugador: bool = false
var _pintando_zona_roja: bool = false
var _snap_zona_roja_antes: Array = []

func _exit_tree() -> void:
	if is_instance_valid(_undo_redo):
		_undo_redo.free()
		_undo_redo = null
	# Evitar que el modo ligero del editor afecte al juego al salir
	OS.low_processor_usage_mode = false
	_aplicar_terreno_modo_ligero(false)
	var sm_exit := get_node_or_null("/root/SettingsManager")
	if sm_exit and sm_exit.has_method("apply_all_settings"):
		sm_exit.apply_all_settings()

func _aplicar_terreno_modo_ligero(activo: bool) -> void:
	if controlador_terreno and "terrain" in controlador_terreno and is_instance_valid(controlador_terreno.terrain):
		var mat_t = controlador_terreno.terrain.material
		if mat_t and mat_t.has_method("set_shader_param"):
			mat_t.call("set_shader_param", "modo_editor_ligero", activo)

func _ready() -> void:
	controlador_equipamiento = ControladorEquipamientoVias.new()
	controlador_equipamiento.name = "ControladorEquipamientoVias"
	add_child(controlador_equipamiento)

	controlador_aceras = ControladorAcerasScript.new()
	controlador_aceras.name = "ControladorAceras"
	add_child(controlador_aceras)

	if controlador_carreteras:
		if controlador_terreno:
			controlador_carreteras.controlador_terreno = controlador_terreno
		controlador_carreteras.equipamiento_controller = controlador_equipamiento
		controlador_equipamiento.road_container = controlador_carreteras.road_container
		controlador_equipamiento.controlador_carreteras = controlador_carreteras
		controlador_aceras.road_container = controlador_carreteras.road_container
		controlador_aceras.controlador_carreteras = controlador_carreteras
		controlador_aceras.controlador_equipamiento = controlador_equipamiento
	controlador_aceras.acera_estado_cambiado.connect(func(estado: Dictionary):
		if ui_editor and _categoria_activa == "vias" and _subherramienta_activa == "aceras":
			ui_editor.mostrar_panel_aceras(estado)
	)
	if ui_editor:
		if ui_editor.has_signal("acera_crear_solicitada"):
			ui_editor.acera_crear_solicitada.connect(func():
				if not controlador_aceras:
					return
				var era_cruce := bool(controlador_aceras.es_punto_cruce_seleccionado())
				if controlador_aceras.crear_acera_en_punto_actual():
					if era_cruce:
						_marcar_cambios_sin_guardar()
						ui_editor.mostrar_notificacion("✓ Aceras de cruce adaptadas y guardadas.")
					else:
						ui_editor.mostrar_notificacion("Arrastra las flechas 3D para ajustar largo y ancho. Pulsa LISTO al terminar.")
			)
		if ui_editor.has_signal("acera_listo_solicitada"):
			ui_editor.acera_listo_solicitada.connect(func():
				if controlador_aceras and controlador_aceras.finalizar_acera():
					_marcar_cambios_sin_guardar()
					ui_editor.mostrar_notificacion("✓ Acera guardada correctamente.")
			)
		if ui_editor.has_signal("acera_cancelar_solicitada"):
			ui_editor.acera_cancelar_solicitada.connect(func():
				if controlador_aceras:
					controlador_aceras.cancelar_edicion()
					ui_editor.mostrar_notificacion("Edicion de acera cancelada.")
			)
		if ui_editor.has_signal("acera_estilo_cambiado"):
			ui_editor.acera_estilo_cambiado.connect(func(idx: int):
				if controlador_aceras: controlador_aceras.configurar_estilo(idx)
			)
		if ui_editor.has_signal("acera_lado_cambiado"):
			ui_editor.acera_lado_cambiado.connect(func(es_izq: bool):
				if controlador_aceras: controlador_aceras.configurar_lado(es_izq)
			)
		if ui_editor.has_signal("acera_ancho_cambiado"):
			ui_editor.acera_ancho_cambiado.connect(func(a: float):
				if controlador_aceras: controlador_aceras.configurar_ancho(a)
			)
		if ui_editor.has_signal("acera_altura_cambiado"):
			ui_editor.acera_altura_cambiado.connect(func(h: float):
				if controlador_aceras: controlador_aceras.configurar_altura(h)
			)
	_conectar_senales_ui()
	_conectar_senales_prueba()
	_configurar_entorno_iluminacion()
	if GestorAnuncios and not GestorAnuncios.modo_simulado:
		GestorAnuncios.cargar_intersticial()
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
	controlador_estacionamientos.estacionamiento_seleccionado_cambiado.connect(func(hay_sel: bool, datos: Dictionary):
		if ui_editor:
			ui_editor.actualizar_estado_parqueo_ui(hay_sel, datos)
	)

	controlador_concreto = ControladorConcreto.new()
	controlador_concreto.name = "ControladorConcreto"
	controlador_concreto.controlador_terreno = controlador_terreno
	add_child(controlador_concreto)
	controlador_concreto.zona_seleccionada_cambiada.connect(func(hay_sel: bool, datos: Dictionary):
		if ui_editor:
			ui_editor.actualizar_estado_concreto_ui(hay_sel, datos)
	)

	controlador_gasolineras = ControladorGasolineras.new()
	controlador_gasolineras.name = "ControladorGasolineras"
	controlador_gasolineras.controlador_terreno = controlador_terreno
	controlador_gasolineras.controlador_carreteras = controlador_carreteras
	add_child(controlador_gasolineras)
	controlador_gasolineras.gasolinera_seleccionada_cambiada.connect(func(hay_sel: bool, datos: Dictionary):
		if ui_editor:
			ui_editor.actualizar_estado_gasolinera_ui(hay_sel, datos)
	)
	
	if controlador_objetos:
		controlador_objetos.controlador_terreno = controlador_terreno
		controlador_objetos.controlador_carreteras = controlador_carreteras

	controlador_zonificacion = ControladorZonificacion.new()
	controlador_zonificacion.name = "ControladorZonificacion"
	controlador_zonificacion.controlador_terreno = controlador_terreno
	controlador_zonificacion.controlador_carreteras = controlador_carreteras
	controlador_zonificacion.controlador_objetos = controlador_objetos
	add_child(controlador_zonificacion)

	controlador_trafico = ControladorTraficoScript.new()
	controlador_trafico.name = "ControladorTrafico"
	if controlador_carreteras:
		controlador_trafico.road_container = controlador_carreteras.road_container
		controlador_carreteras.carretera_actualizada.connect(func():
			if controlador_trafico and controlador_trafico.modo_trafico_activo:
				controlador_trafico.reconstruir_visualizacion_trafico()
		)
	controlador_trafico.nodo_trafico_seleccionado.connect(func(hay_sel: bool, info: Dictionary):
		if ui_editor:
			ui_editor.actualizar_estado_trafico_ui(hay_sel, info)
	)
	add_child(controlador_trafico)

	colab_manager = EditorColabManager.new()
	colab_manager.name = "EditorColabManager"
	colab_manager.configurar(self)
	add_child(colab_manager)
	if ui_editor and colab_manager:
		colab_manager.estado_colab_cambiado.connect(ui_editor.actualizar_estado_colab_ui)
	if controlador_terreno and controlador_terreno.has_signal("trazo_completado_con_undo"):
		controlador_terreno.trazo_completado_con_undo.connect(_on_terreno_trazo_completado)
	if controlador_terreno and controlador_terreno.has_signal("pintura_completada_con_undo"):
		controlador_terreno.pintura_completada_con_undo.connect(_on_terreno_pintura_completada)
	_iniciar_autoguardado()

	if camara_editor and controlador_terreno:
		controlador_terreno.configurar_camara(camara_editor.obtener_camara())
		if controlador_terreno.terrain and controlador_terreno.terrain.data and controlador_terreno.terrain.data.get_region_count() == 1:
			var locs_ini: Array = controlador_terreno.terrain.data.get_region_locations()
			if locs_ini.size() == 1:
				var c_ini := Vector2i(int(locs_ini[0].x), int(locs_ini[0].y))
				var r_sz: float = float(controlador_terreno.terrain.region_size) if "region_size" in controlador_terreno.terrain else 1024.0
				var centro_reg := Vector3((float(c_ini.x) + 0.5) * r_sz, 2.0, (float(c_ini.y) + 0.5) * r_sz)
				camara_editor.enfocar_punto(centro_reg)
				if controlador_spawn:
					controlador_spawn.posicionar_spawn(Vector3(centro_reg.x, 0.2, centro_reg.z))
	ui_editor.mostrar_notificacion("¡Bienvenido al Editor de Mapas Nuestra Tierra!")

func _configurar_entorno_iluminacion() -> void:
	# Eliminar SolEditor estático heredado de EditorMapas.tscn para que ControladorSolLuna controle la luz única
	var sol_legacy := find_child("SolEditor", true, false) as DirectionalLight3D
	if sol_legacy:
		sol_legacy.queue_free()

	# Configuración idéntica a Principal.tscn con ControladorSolLuna y Shader de Cielo
	world_env_editor = find_child("WorldEnvironment", true, false) as WorldEnvironment
	if not world_env_editor:
		world_env_editor = WorldEnvironment.new()
		world_env_editor.name = "WorldEnvironment"
		add_child(world_env_editor)

	# 1. Entorno ultrarrápido para el Editor de Mapas (máximos FPS, sin shader pesado de nubes)
	_sky_mat_editor = ProceduralSkyMaterial.new()
	_sky_mat_editor.sky_top_color = Color(0.20, 0.44, 0.76, 1.0)
	_sky_mat_editor.sky_horizon_color = Color(0.62, 0.76, 0.88, 1.0)
	_sky_mat_editor.ground_bottom_color = Color(0.16, 0.18, 0.20, 1.0)
	_sky_mat_editor.ground_horizon_color = Color(0.55, 0.62, 0.68, 1.0)
	_sky_mat_editor.sun_curve = 0.08

	var sky_editor := Sky.new()
	sky_editor.sky_material = _sky_mat_editor
	sky_editor.radiance_size = Sky.RADIANCE_SIZE_64
	sky_editor.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	_env_editor = Environment.new()
	_env_editor.background_mode = Environment.BG_SKY
	_env_editor.sky = sky_editor
	_env_editor.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_editor.ambient_light_color = Color(0.745, 0.813, 0.873, 1)
	_env_editor.ambient_light_energy = 0.35
	_env_editor.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env_editor.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env_editor.glow_enabled = false
	_env_editor.fog_enabled = false

	# 2. Entorno completo con cielo_sky.gdshader (solo se activa al probar el mapa)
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

	world_env_editor.environment = _env_editor
	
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
	_cargar_config_editor()
	call_deferred("_aplicar_config_rendimiento_editor")
	call_deferred("_cargar_mapa_inicial_hub")

# ── CONEXIÓN DE SEÑALES DE LA INTERFAZ ───────────────────────────────

var _senales_ui_conectadas: bool = false
var _senales_prueba_conectadas: bool = false
var _historial_vias_undo: Array = []
var _historial_vias_redo: Array = []
var _ruta_mapa_actual: String = "user://mapas/mapa_guardado.ntmap"
var _nombre_mapa_actual: String = "Mapa Guardado"
var _descripcion_mapa_actual: String = ""
var _portada_url_actual: String = ""
var _id_mapa_publicado: String = ""
var _categoria_publicada: String = ""
var _autor_uid_publicado: String = ""
var _fecha_publicado: int = 0

func _conectar_senales_ui() -> void:
	if _senales_ui_conectadas:
		return
	_senales_ui_conectadas = true
	ui_editor.categoria_cambiada.connect(_on_categoria_cambiada)
	ui_editor.subherramienta_seleccionada.connect(_on_subherramienta_seleccionada)
	ui_editor.radio_pincel_cambiado.connect(func(r): controlador_terreno.establecer_radio(r))
	ui_editor.fuerza_pincel_cambiada.connect(func(f): controlador_terreno.establecer_fuerza(f))
	if ui_editor.has_signal("perfil_pincel_cambiado"):
		ui_editor.perfil_pincel_cambiado.connect(func(p): controlador_terreno.establecer_perfil(p))
	if ui_editor.has_signal("altura_objetivo_terreno_cambiada"):
		ui_editor.altura_objetivo_terreno_cambiada.connect(func(h): controlador_terreno.establecer_altura_objetivo(h))
	if ui_editor.has_signal("material_pintura_cambiado"):
		ui_editor.material_pintura_cambiado.connect(func(mat_id): controlador_terreno.establecer_material_pintura(mat_id))
	if ui_editor.has_signal("follaje_pintura_cambiado"):
		ui_editor.follaje_pintura_cambiado.connect(func(fid): controlador_terreno.establecer_follaje_pintura(fid))
	if ui_editor.has_signal("densidad_follaje_cambiada"):
		ui_editor.densidad_follaje_cambiada.connect(func(d): controlador_terreno.establecer_densidad_follaje(d))
	if ui_editor.has_signal("escala_follaje_cambiada"):
		ui_editor.escala_follaje_cambiada.connect(func(e): controlador_terreno.establecer_escala_follaje(e))
	if ui_editor.has_signal("borrar_follaje_alternado"):
		ui_editor.borrar_follaje_alternado.connect(func(b): controlador_terreno.establecer_borrar_follaje(b))
	if ui_editor.has_signal("suavizado_borde_cambiado"):
		ui_editor.suavizado_borde_cambiado.connect(func(s): controlador_terreno.establecer_suavizado_borde(s))
	ui_editor.demolicion_alternada.connect(func(act):
		controlador_objetos.alternar_demolicion()
		controlador_objetos.actualizar_cursor_objeto(_pos_impacto_terreno, _impacto_valido and (_categoria_activa in ["ciudad", "vegetacion"]))
		ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, controlador_objetos.modo_demolicion)
	)
	ui_editor.rotar_objeto_solicitado.connect(_on_rotar_objeto_solicitado)
	ui_editor.snap_cuadricula_alternado.connect(func(act):
		controlador_objetos.snap_cuadricula_activo = act
	)
	ui_editor.accion_colocar_solicitada.connect(_ejecutar_accion_colocar)
	ui_editor.variacion_garaje_cambiada.connect(_on_variacion_garaje_cambiada)
	ui_editor.terminar_tramo_via_solicitado.connect(func():
		controlador_carreteras.finalizar_tramo_actual()
		ui_editor.mostrar_boton_conectar_via(false)
		ui_editor.mostrar_notificacion("Tramo de carretera finalizado.")
	)
	if ui_editor.has_signal("rotonda_salidas_cambiada"):
		ui_editor.rotonda_salidas_cambiada.connect(func(n_sal: int):
			controlador_carreteras.rotonda_salidas = clampi(n_sal, 3, 12)
			controlador_carreteras.invalidar_preview_rotonda()
			ui_editor.mostrar_notificacion("Rotonda procedural de %d salidas seleccionada." % controlador_carreteras.rotonda_salidas)
		)
	if ui_editor.has_signal("rotonda_config_cambiada"):
		ui_editor.rotonda_config_cambiada.connect(func(cfg: Dictionary):
			controlador_carreteras.rotonda_salidas = clampi(int(cfg.get("salidas", controlador_carreteras.rotonda_salidas)), 3, 12)
			controlador_carreteras.rotonda_carriles = clampi(int(cfg.get("carriles", controlador_carreteras.rotonda_carriles)), 1, 4)
			controlador_carreteras.rotonda_estilo_isla = str(cfg.get("estilo_isla", controlador_carreteras.rotonda_estilo_isla))
			controlador_carreteras.rotonda_islas_divisorias = bool(cfg.get("islas_divisorias", controlador_carreteras.rotonda_islas_divisorias))
			controlador_carreteras.rotonda_pasos_peatonales = bool(cfg.get("pasos_peatonales", controlador_carreteras.rotonda_pasos_peatonales))
			controlador_carreteras.rotonda_rotacion_grados = float(cfg.get("rotacion_grados", controlador_carreteras.rotonda_rotacion_grados))
			controlador_carreteras.invalidar_preview_rotonda()
		)
	if controlador_carreteras.has_signal("rotonda_seleccionada_cambiada"):
		controlador_carreteras.rotonda_seleccionada_cambiada.connect(func(isla: Node3D, cfg: Dictionary):
			ui_editor.mostrar_editor_rotonda_seleccionada(is_instance_valid(isla), cfg)
		)
	if ui_editor.has_signal("rotonda_seleccionada_editar"):
		ui_editor.rotonda_seleccionada_editar.connect(func(nuevo_cfg: Dictionary):
			_guardar_snapshot_vias()
			controlador_carreteras.actualizar_rotonda_seleccionada(nuevo_cfg)
		)
	if ui_editor.has_signal("rotonda_seleccionada_eliminar"):
		ui_editor.rotonda_seleccionada_eliminar.connect(func():
			_guardar_snapshot_vias()
			if controlador_carreteras.eliminar_rotonda_seleccionada():
				ui_editor.mostrar_notificacion("Rotonda eliminada.")
		)
	if ui_editor.has_signal("rotonda_seleccionada_cerrar"):
		ui_editor.rotonda_seleccionada_cerrar.connect(func():
			controlador_carreteras.deseleccionar_rotonda()
		)
	if controlador_carreteras.has_signal("cruce_procedural_seleccionado_cambiado"):
		controlador_carreteras.cruce_procedural_seleccionado_cambiado.connect(func(nodo: Node3D, cfg: Dictionary):
			ui_editor.mostrar_editor_cruce_procedural(is_instance_valid(nodo), cfg)
		)
	if ui_editor.has_signal("cruce_proc_editar"):
		ui_editor.cruce_proc_editar.connect(func(nuevo_cfg: Dictionary):
			_guardar_snapshot_vias()
			controlador_carreteras.actualizar_cruce_procedural_seleccionado(nuevo_cfg)
		)
	if ui_editor.has_signal("cruce_proc_eliminar"):
		ui_editor.cruce_proc_eliminar.connect(func():
			_guardar_snapshot_vias()
			if controlador_carreteras.eliminar_cruce_procedural_seleccionado():
				ui_editor.mostrar_notificacion("Cruce eliminado.")
		)
	if ui_editor.has_signal("cruce_proc_cerrar"):
		ui_editor.cruce_proc_cerrar.connect(func():
			controlador_carreteras.deseleccionar_cruce_procedural()
		)
	if ui_editor.has_signal("seguir_carretera_desde_punto_solicitado"):
		ui_editor.seguir_carretera_desde_punto_solicitado.connect(_on_seguir_carretera_desde_punto)
	if ui_editor.has_signal("confirmar_union_via_solicitado"):
		ui_editor.confirmar_union_via_solicitado.connect(func():
			if controlador_carreteras:
				_guardar_snapshot_vias()
				var res := controlador_carreteras.confirmar_union_pendiente()
				ui_editor.mostrar_boton_conectar_via(false)
				if res.get("exito", false):
					_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion(res.get("mensaje", ""))
		)
	if ui_editor.has_signal("seleccionar_tramo_desde_punto_solicitado"):
		ui_editor.seleccionar_tramo_desde_punto_solicitado.connect(_on_seleccionar_tramo_desde_punto)
	if ui_editor.has_signal("umbral_altura_puente_cambiado"):
		ui_editor.umbral_altura_puente_cambiado.connect(func(v: float):
			controlador_carreteras.umbral_altura_puente = v
		)
	ui_editor.conectar_vias_solicitado.connect(_on_conectar_vias_solicitado)
	ui_editor.deshacer_punto_via_solicitado.connect(_deshacer_accion)
	if not ui_editor.rehacer_solicitado.is_connected(_rehacer_accion):
		ui_editor.rehacer_solicitado.connect(_rehacer_accion)
	ui_editor.hora_dia_cambiada.connect(_cambiar_hora_dia)
	ui_editor.distancia_renderizado_cambiada.connect(_aplicar_distancia_renderizado)
	ui_editor.editor_config_cambiada.connect(_on_editor_config_cambiada)
	ui_editor.modo_dispersion_vegetacion_alternado.connect(func(act):
		controlador_objetos.alternar_modo_dispersion(act)
		ui_editor.mostrar_notificacion("Pincel de dispersión: " + ("ACTIVADO" if act else "DESACTIVADO"))
	)
	ui_editor.radio_dispersion_vegetacion_cambiado.connect(func(r):
		controlador_objetos.establecer_radio_dispersion(r)
	)
	ui_editor.densidad_dispersion_vegetacion_cambiada.connect(func(d):
		controlador_objetos.establecer_densidad_dispersion(d)
	)
	ui_editor.borrar_dispersion_vegetacion_solicitado.connect(func():
		if controlador_objetos and _es_zona_roja_arboleda_activa():
			var antes_zr: Array = controlador_objetos.serializar_zonas_rojas()
			var borradas_zr: int = controlador_objetos.borrar_zona_roja_en_radio(_pos_impacto_terreno, controlador_objetos.radio_pincel_dispersion)
			if borradas_zr > 0:
				_registrar_diff_categoria("Borrar zona roja de arboleda", "zonas_rojas_arboleda", antes_zr, controlador_objetos.serializar_zonas_rojas())
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
				ui_editor.mostrar_notificacion("Borradas %d marcas de zona roja." % borradas_zr)
			else:
				ui_editor.mostrar_notificacion("Acerca el cursor a una zona roja para borrarla.")
			return
		var antes_disp = _capturar_estado_categoria("vegetacion_multimesh")
		var borradas = controlador_objetos.borrar_vegetacion_en_radio(_pos_impacto_terreno, controlador_objetos.radio_pincel_dispersion)
		if borradas > 0:
			_registrar_diff_categoria("Borrar vegetación", "vegetacion_multimesh", antes_disp, _capturar_estado_categoria("vegetacion_multimesh"))
		ui_editor.mostrar_notificacion("Borrados %d árboles en radio." % borradas)
	)
	if ui_editor.has_signal("zona_roja_arboleda_alternada"):
		ui_editor.zona_roja_arboleda_alternada.connect(func(act: bool):
			if controlador_objetos:
				controlador_objetos.alternar_modo_zona_roja_arboleda(act)
			_actualizar_visibilidad_cursores()
			ui_editor.mostrar_notificacion("Zona Roja activa: toca o arrastra para marcar dónde aparecerá la arboleda." if act else "Zona Roja desactivada.")
		)
	if ui_editor.has_signal("pintar_zona_roja_arboleda_solicitado"):
		ui_editor.pintar_zona_roja_arboleda_solicitado.connect(_on_pintar_zona_roja_arboleda)
	if ui_editor.has_signal("limpiar_zona_roja_arboleda_solicitado"):
		ui_editor.limpiar_zona_roja_arboleda_solicitado.connect(_on_limpiar_zona_roja_arboleda)
	ui_editor.snap_cuadricula_alternado.connect(func(act):
		controlador_objetos.snap_cuadricula_activo = act
		ui_editor.mostrar_notificacion("Snap a cuadrícula: " + ("ACTIVADO" if act else "DESACTIVADO"))
	)
	ui_editor.nivelar_terreno_vias_solicitado.connect(func():
		controlador_carreteras.nivelar_terreno_bajo_carreteras()
		ui_editor.mostrar_notificacion("Terreno nivelado bajo carreteras.")
	)
	if ui_editor.has_signal("auto_nivelar_vias_alternado"):
		ui_editor.auto_nivelar_vias_alternado.connect(func(act):
			controlador_carreteras.auto_nivelar_al_trazar = act
		)
	if ui_editor.has_signal("preset_equipamiento_solicitado"):
		ui_editor.preset_equipamiento_solicitado.connect(func(pid):
			var res: Dictionary = controlador_equipamiento.aplicar_preset_via(pid)
			ui_editor.mostrar_notificacion(str(res.get("mensaje", "")))
		)
	if ui_editor.has_signal("tramo_cambiar_tipo_via_solicitado"):
		ui_editor.tramo_cambiar_tipo_via_solicitado.connect(func(nuevo_tipo: int):
			if controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				_guardar_snapshot_vias()
				controlador_carreteras.cambiar_tipo_via_segmentos(controlador_equipamiento.tramo_segmentos, nuevo_tipo)
				ui_editor.mostrar_panel_equipamiento_vias(controlador_equipamiento.obtener_datos_tramo_seleccionado())
				ui_editor.mostrar_notificacion("Tipo de vía actualizado en el tramo.")
		)
	if ui_editor.has_signal("superficie_via_seleccionada"):
		ui_editor.superficie_via_seleccionada.connect(func(sup: int):
			if controlador_carreteras:
				controlador_carreteras.superficie_via_actual = sup
				var nombres := {0: "Asfalto", 3: "Adoquín", 4: "Recebo", 6: "Arena", 7: "Cemento", 8: "Tierra", 9: "Cintas (Placa Huella)"}
				ui_editor.mostrar_notificacion("Superficie de vía: %s" % str(nombres.get(sup, "Personalizada")))
		)
	if ui_editor.has_signal("tramo_estilo_cambiado"):
		ui_editor.tramo_estilo_cambiado.connect(func(sup: int, dem: int):
			if controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				_guardar_snapshot_vias()
				controlador_carreteras.aplicar_estilo_segmentos(controlador_equipamiento.tramo_segmentos, sup, dem)
				ui_editor.mostrar_notificacion("Superficie / demarcación aplicada al tramo.")
		)
	if ui_editor.has_signal("via_modo_recto_cambiado"):
		ui_editor.via_modo_recto_cambiado.connect(func(recto: bool):
			if controlador_carreteras:
				controlador_carreteras.modo_trazo_recto = recto
				ui_editor.mostrar_notificacion("Modo de trazo: " + ("Carretera Recta" if recto else "Carretera Curva"))
		)
	if ui_editor.has_signal("via_separador_cambiado"):
		ui_editor.via_separador_cambiado.connect(func(tipo_sep: int):
			if controlador_carreteras:
				controlador_carreteras.separador_central_activo = tipo_sep
				if is_instance_valid(controlador_carreteras._ultimo_road_point):
					controlador_carreteras._ultimo_road_point.set_meta("separador_tipo", tipo_sep)
					controlador_carreteras._actualizar_segmentos_trocha()
				var nombres_sep := ["Sin separador", "Separador Verde", "Barrera New Jersey", "Sardinel Concreto"]
				ui_editor.mostrar_notificacion("Separador: " + nombres_sep[clampi(tipo_sep, 0, 3)])
		)
	if ui_editor.has_signal("tramo_separador_cambiado"):
		ui_editor.tramo_separador_cambiado.connect(func(tipo_sep: int):
			if controlador_carreteras and controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				_guardar_snapshot_vias()
				controlador_carreteras.aplicar_separador_segmentos(controlador_equipamiento.tramo_segmentos, tipo_sep)
				ui_editor.mostrar_notificacion("Separador central actualizado en el tramo.")
		)
	if ui_editor.has_signal("joystick_camara_movido"):
		ui_editor.joystick_camara_movido.connect(func(vec: Vector2):
			if camara_editor:
				camara_editor.establecer_joystick(vec)
		)
	if ui_editor.has_signal("reset_camara_solicitado"):
		ui_editor.reset_camara_solicitado.connect(func():
			if camara_editor:
				camara_editor.resetear_camara()
				ui_editor.mostrar_notificacion("⟲ Vista de cámara restablecida")
		)
	if ui_editor.has_signal("trafico_agregar_conexion_solicitado"):
		ui_editor.trafico_agregar_conexion_solicitado.connect(func():
			if controlador_trafico:
				var res_a: Dictionary = controlador_trafico.agregar_conexion_seleccionada()
				if bool(res_a.get("ok", false)):
					_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion(str(res_a.get("mensaje", "")))
		)
	if ui_editor.has_signal("trafico_quitar_conexion_solicitado"):
		ui_editor.trafico_quitar_conexion_solicitado.connect(func():
			if controlador_trafico:
				var res_q: Dictionary = controlador_trafico.quitar_conexion_seleccionada()
				if bool(res_q.get("ok", false)):
					_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion(str(res_q.get("mensaje", "")))
		)
	if ui_editor.has_signal("trafico_limpiar_nodo_solicitado"):
		ui_editor.trafico_limpiar_nodo_solicitado.connect(func():
			if controlador_trafico and controlador_trafico.limpiar_conexiones_nodo_activo():
				_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion("Salidas del nodo eliminadas.")
			else:
				ui_editor.mostrar_notificacion("Primero toca un cuadrado verde (entrada) en un cruce.")
		)
	if ui_editor.has_signal("trafico_restablecer_cruce_solicitado"):
		ui_editor.trafico_restablecer_cruce_solicitado.connect(func():
			if controlador_trafico and controlador_trafico.restablecer_conexiones_cruce_activo():
				_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion("✓ Conexiones del cruce restablecidas.")
			else:
				ui_editor.mostrar_notificacion("Primero toca un cuadrado verde (entrada) en un cruce.")
		)
	if ui_editor.has_signal("rotacion_tactil_camara"):
		ui_editor.rotacion_tactil_camara.connect(func(delta: Vector2):
			if camara_editor:
				camara_editor.rotar_orbita(-delta.x * 0.35)
				camara_editor.inclinar_pitch(-delta.y * 0.25)
		)
	if ui_editor.has_signal("tramo_flechas_cambiado"):
		ui_editor.tramo_flechas_cambiado.connect(func(tipo_flecha: int):
			if controlador_carreteras and controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				_guardar_snapshot_vias()
				controlador_carreteras.aplicar_flechas_segmentos(controlador_equipamiento.tramo_segmentos, tipo_flecha)
				ui_editor.mostrar_notificacion("Flechas direccionales actualizadas en el tramo.")
		)
	if ui_editor.has_signal("tramo_limpiar_equipamiento_solicitado"):
		ui_editor.tramo_limpiar_equipamiento_solicitado.connect(func():
			if controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				controlador_equipamiento.limpiar_equipamiento_segmentos(controlador_equipamiento.tramo_segmentos)
				ui_editor.mostrar_notificacion("Equipamiento del tramo limpiado.")
		)
	if ui_editor.has_signal("equipamiento_ojos_gato_solicitado"):
		ui_editor.equipamiento_ojos_gato_solicitado.connect(func(lado_idx: int):
			if controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
				var lado := clampi(lado_idx, 0, 2) as ControladorEquipamientoVias.LadoEquipamiento
				controlador_equipamiento.aplicar_ojos_de_gato(controlador_equipamiento.tramo_segmentos, lado)
				ui_editor.mostrar_notificacion("Tachas reflectivas (ojos de gato) aplicadas.")
		)
	if controlador_carreteras.has_signal("telemetria_trazo_extendida"):
		controlador_carreteras.telemetria_trazo_extendida.connect(func(activa, dist, pend, radio_m, alerta):
			if _categoria_activa == "vias":
				ui_editor.actualizar_telemetria_trazo_via(activa, dist, pend, radio_m, alerta)
		)
	elif controlador_carreteras.has_signal("telemetria_trazo_actualizada"):
		controlador_carreteras.telemetria_trazo_actualizada.connect(func(activa, dist, pend):
			if _categoria_activa == "vias":
				ui_editor.actualizar_telemetria_trazo_via(activa, dist, pend)
		)
	ui_editor.alternar_modo_spawn_solicitado.connect(func():
		var nuevo_m = controlador_spawn.alternar_modo()
		ui_editor.mostrar_notificacion("Modo de spawn cambiado a: " + nuevo_m.to_upper())
	)
	if ui_editor.has_signal("abrir_mapa_lotes_solicitado"):
		ui_editor.abrir_mapa_lotes_solicitado.connect(func():
			if controlador_terreno and controlador_carreteras:
				var datos_l := controlador_terreno.obtener_datos_mapa_lotes()
				var tramos_v := controlador_carreteras.obtener_tramos_para_minimapa()
				ui_editor.mostrar_modal_mapa_lotes(datos_l, tramos_v, true)
		)
	if ui_editor.has_signal("agregar_lote_coord_solicitado"):
		ui_editor.agregar_lote_coord_solicitado.connect(func(coord: Vector2i):
			if not controlador_terreno:
				return
			var res_l := controlador_terreno.intentar_agregar_lote_en_coord(coord)
			if bool(res_l.get("ok", false)):
				_marcar_cambios_sin_guardar()
				var datos_l := controlador_terreno.obtener_datos_mapa_lotes()
				var tramos_v: Array[Dictionary] = []
				if controlador_carreteras:
					tramos_v = controlador_carreteras.obtener_tramos_para_minimapa()
				ui_editor.mostrar_modal_mapa_lotes(datos_l, tramos_v, false)
				ui_editor.mostrar_notificacion("＋ Lote (%d, %d) añadido al mapa" % [coord.x, coord.y])
		)
	ui_editor.guardar_mapa_solicitado.connect(guardar_mapa)
	if ui_editor.has_signal("salir_editor_solicitado"):
		ui_editor.salir_editor_solicitado.connect(func():
			if _cambios_sin_guardar and not modo_prueba.en_prueba and not _en_modo_multijugador:
				guardar_mapa()
			get_tree().change_scene_to_file("res://mundo/editor_mapas/HubEditorMapas.tscn")
		)
	if ui_editor.has_signal("colab_online_solicitado"):
		ui_editor.colab_online_solicitado.connect(func():
			if colab_manager:
				colab_manager.abrir_modal_colab()
		)
	if ui_editor.has_signal("generar_mapa_ia_solicitado"):
		ui_editor.generar_mapa_ia_solicitado.connect(_on_generar_mapa_ia_solicitado)
	ui_editor.cargar_mapa_solicitado.connect(cargar_mapa)
	ui_editor.iniciar_prueba_solicitado.connect(_on_iniciar_prueba)
	
	# Señales de edición procedural de cruces
	ui_editor.cruce_radio_cambiado.connect(func(r):
		controlador_carreteras.modificar_radio_cruce(r)
	)
	ui_editor.cruce_rotacion_cambiada.connect(func(ang):
		controlador_carreteras.rotar_cruce_seleccionado(ang)
	)
	ui_editor.cruce_rotar_rapido_solicitado.connect(func(delta):
		controlador_carreteras.rotar_cruce_seleccionado_delta(delta)
		if controlador_carreteras.cruce_seleccionado:
			var d = controlador_carreteras.obtener_datos_cruce_seleccionado()
			var dr = controlador_carreteras.obtener_datos_ramales_cruce()
			ui_editor.actualizar_datos_panel_cruce(d)
			ui_editor.actualizar_seccion_ramales(dr)
	)
	ui_editor.cruce_ramal_seleccionado.connect(func(indice: int):
		controlador_carreteras.seleccionar_ramal_por_indice(indice)
		var dr = controlador_carreteras.obtener_datos_ramales_cruce()
		ui_editor.actualizar_seccion_ramales(dr)
		if controlador_carreteras.ramal_cruce_seleccionado:
			var tipo = controlador_carreteras._obtener_tipo_via_de_punto(controlador_carreteras.ramal_cruce_seleccionado)
			ui_editor._seleccionar_boton_tipo_via(tipo)
			ui_editor.mostrar_notificacion("Salida %d seleccionada." % (indice + 1))
		else:
			var tipo_gen = controlador_carreteras._obtener_tipo_via_de_puntos(controlador_carreteras.cruce_seleccionado.edge_points)
			ui_editor._seleccionar_boton_tipo_via(tipo_gen)
			ui_editor.mostrar_notificacion("Modificando todas las salidas.")
	)
	ui_editor.cruce_tipo_via_cambiado.connect(func(tipo):
		controlador_carreteras.cambiar_tipo_via_ramal_seleccionado_o_todos(tipo)
		if controlador_carreteras.cruce_seleccionado:
			var d = controlador_carreteras.obtener_datos_cruce_seleccionado()
			var dr = controlador_carreteras.obtener_datos_ramales_cruce()
			ui_editor.actualizar_datos_panel_cruce(d)
			ui_editor.actualizar_seccion_ramales(dr)
			var nom_tipo = "2 Vías" if tipo == 0 else ("4 Vías" if tipo == 1 else ("6 Vías" if tipo == 2 else "Trocha Rural"))
			if controlador_carreteras.ramal_cruce_seleccionado:
				ui_editor.mostrar_notificacion("Salida ajustada a %s" % nom_tipo)
			else:
				ui_editor.mostrar_notificacion("Todas las salidas ajustadas a %s" % nom_tipo)
	)
	ui_editor.cruce_num_brazos_cambiado.connect(func(num):
		controlador_carreteras.cambiar_configuracion_brazos_cruce(num)
		if controlador_carreteras.cruce_seleccionado:
			var d = controlador_carreteras.obtener_datos_cruce_seleccionado()
			var dr = controlador_carreteras.obtener_datos_ramales_cruce()
			ui_editor.actualizar_datos_panel_cruce(d)
			ui_editor.actualizar_seccion_ramales(dr)
	)
	ui_editor.cruce_aplanar_alternado.connect(func(activo):
		controlador_carreteras.cambiar_aplanar_cruce(activo)
	)
	ui_editor.cruce_eliminar_solicitado.connect(func():
		controlador_carreteras.eliminar_cruce_seleccionado()
		ui_editor.ocultar_panel_edicion_cruce()
		ui_editor.mostrar_notificacion("Cruce eliminado.")
	)
	ui_editor.cruce_edicion_cerrada.connect(func():
		controlador_carreteras.deseleccionar_cruce()
	)
	
	# Señales de edición de puntos de vía (Modificar Vías)
	ui_editor.punto_via_eliminado_solicitado.connect(func():
		var ok = controlador_carreteras.eliminar_punto_carretera_seleccionado()
		ui_editor.ocultar_panel_edicion_punto_via()
		if ok:
			ui_editor.mostrar_notificacion("Punto de vía eliminado.")
	)
	ui_editor.punto_via_tipo_cambiado.connect(func(tipo):
		controlador_carreteras.cambiar_tipo_via_punto_seleccionado(tipo)
		ui_editor.mostrar_notificacion("Tipo de vía actualizado.")
	)
	ui_editor.adaptar_terreno_tramo_solicitado.connect(func():
		var segs: Array = []
		if controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
			segs = controlador_equipamiento.tramo_segmentos
		elif controlador_carreteras.punto_carretera_seleccionado:
			segs = controlador_carreteras.obtener_segmentos_de_punto(controlador_carreteras.punto_carretera_seleccionado)
		if segs.is_empty():
			ui_editor.mostrar_notificacion("⚠️ Selecciona un punto o tramo de vía primero para adaptar el terreno.")
			return
		var ok = controlador_carreteras.adaptar_terreno_en_tramo(segs)
		if ok:
			ui_editor.mostrar_notificacion("¡Terreno adaptado y nivelado perfectamente bajo el tramo seleccionado!")
		else:
			ui_editor.mostrar_notificacion("El terreno ya se encuentra adaptado al rasante de la vía.")
	)
	ui_editor.punto_via_altura_cambiada.connect(func(alt):
		controlador_carreteras.establecer_altura_punto_seleccionado(alt)
		ui_editor.mostrar_notificacion("Altura rasante: %+.1fm (Pilares/Túnel automáticos)" % alt)
	)
	ui_editor.punto_via_peralte_cambiado.connect(func(grados):
		controlador_carreteras.fijar_peralte_punto_seleccionado(grados)
	)
	ui_editor.punto_via_edicion_cerrada.connect(func():
		controlador_carreteras.deseleccionar_punto_carretera()
	)
	controlador_carreteras.carretera_actualizada.connect(func():
		if controlador_equipamiento:
			controlador_equipamiento.actualizar_puentes_y_tuneles_automaticos()
	)
	
	# Señales de equipamiento vial (Aceras, Bermas, Barreras, etc.)
	ui_editor.equipamiento_tipo_cambiado.connect(func(tipo):
		controlador_equipamiento.tipo_equipamiento_actual = tipo as ControladorEquipamientoVias.TipoEquipamiento
	)
	if ui_editor.has_signal("equipamiento_tipo_senal_cambiado"):
		ui_editor.equipamiento_tipo_senal_cambiado.connect(func(ts: int):
			controlador_equipamiento.tipo_senal_actual = ts
		)
	ui_editor.equipamiento_lado_cambiado.connect(func(lado):
		controlador_equipamiento.lado_actual = lado as ControladorEquipamientoVias.LadoEquipamiento
	)
	ui_editor.equipamiento_ancho_cambiado.connect(func(ancho):
		controlador_equipamiento.ancho_actual = ancho
	)
	ui_editor.equipamiento_tipo_acera_cambiado.connect(func(tipo_acera):
		controlador_equipamiento.tipo_acera_actual = tipo_acera as ControladorEquipamientoVias.TipoAcera
	)
	ui_editor.equipamiento_modo_arboles_cambiado.connect(func(modo):
		controlador_equipamiento.modo_distribucion_arboles = modo as ControladorEquipamientoVias.ModoDistribucionArboles
	)
	ui_editor.equipamiento_arboles_seleccionados_cambiados.connect(func(arboles):
		controlador_equipamiento.arboles_seleccionados.clear()
		for a in arboles:
			controlador_equipamiento.arboles_seleccionados.append(str(a))
	)
	ui_editor.equipamiento_aplicar_solicitado.connect(func():
		var res = controlador_equipamiento.aplicar_equipamiento_actual()
		ui_editor.mostrar_notificacion(res.get("mensaje", "Equipamiento aplicado"))
		if res.get("exito", false):
			controlador_carreteras.nivelar_terreno_bajo_carreteras()
	)
	ui_editor.equipamiento_limpiar_solicitado.connect(func():
		var res = controlador_equipamiento.limpiar_equipamiento_tramo()
		ui_editor.mostrar_notificacion(res.get("mensaje", "Equipamiento removido"))
	)
	ui_editor.equipamiento_cancelar_solicitado.connect(func():
		controlador_equipamiento.limpiar_seleccion_tramo()
		ui_editor.mostrar_notificacion("Selección de tramo cancelada.")
	)
	if ui_editor.has_signal("quitar_reductor_solicitado"):
		ui_editor.quitar_reductor_solicitado.connect(func():
			if not controlador_equipamiento or not _impacto_valido:
				ui_editor.mostrar_notificacion("Apunta cerca de un policía acostado para quitarlo.")
				return
			_guardar_snapshot_vias()
			if controlador_equipamiento.eliminar_reductor_cercano(_pos_impacto_terreno, 8.0):
				_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion("✓ Policía acostado eliminado.")
			else:
				ui_editor.mostrar_notificacion("No hay ningún policía acostado cerca del cursor.")
		)
	controlador_equipamiento.tramo_seleccionado_cambiado.connect(func(_hay_tramo, datos):
		if _subherramienta_activa == "equipamiento_vias":
			ui_editor.mostrar_panel_equipamiento_vias(datos)
		else:
			ui_editor.actualizar_datos_panel_equipamiento(datos)
		var hay_snap = (controlador_carreteras.punto_snap_detectado != null)
		var origen_fijado = (controlador_carreteras._punto_origen_conexion != null)
		ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, false, hay_snap, origen_fijado)
	)
	
	# Señales de edición contextual de objetos (Casas, Edificios, Vegetación)
	ui_editor.objeto_rotacion_delta.connect(func(delta_ang):
		var nuevo_ang = controlador_objetos.rotar_objeto_seleccionado(delta_ang)
		ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
	)
	ui_editor.objeto_rotacion_fijada.connect(func(ang):
		controlador_objetos.establecer_rotacion_objeto_seleccionado(ang)
		ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
	)
	ui_editor.objeto_inclinacion_fijada.connect(func(ang):
		controlador_objetos.establecer_inclinacion_objeto_seleccionado(ang)
		ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
	)
	ui_editor.objeto_altura_delta.connect(func(delta_h):
		controlador_objetos.modificar_altura_objeto_seleccionado(delta_h)
		ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
		_marcar_cambios_sin_guardar()
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_categoria("objetos", "Ajustó altura de objeto")
	)
	ui_editor.objeto_altura_reset.connect(func():
		controlador_objetos.establecer_altura_offset_seleccionado(0.0)
		ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
		_marcar_cambios_sin_guardar()
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_categoria("objetos", "Restableció altura de objeto")
	)
	ui_editor.objeto_eliminar_solicitado.connect(func():
		var antes_el = _capturar_estado_categoria("objetos")
		controlador_objetos.eliminar_objeto_seleccionado()
		_registrar_diff_categoria("Eliminar objeto", "objetos", antes_el, _capturar_estado_categoria("objetos"))
		ui_editor.mostrar_notificacion("Objeto eliminado.")
	)
	ui_editor.objeto_reemplazar_solicitado.connect(func():
		var nuevo = controlador_objetos.reemplazar_objeto_seleccionado()
		if nuevo:
			ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
			var nombre = nuevo.get_meta("id_modelo", "objeto").capitalize()
			_marcar_cambios_sin_guardar()
			if colab_manager and colab_manager.sesion_activa:
				colab_manager.notificar_cambio_categoria("objetos", "Reemplazó objeto")
			ui_editor.mostrar_notificacion("Objeto reemplazado por: %s" % nombre)
	)
	ui_editor.objeto_mover_alternado.connect(func(activo):
		_modo_mover_objeto = activo
		if controlador_objetos:
			controlador_objetos.modo_mover_objeto_libre = activo
			controlador_objetos.establecer_visibilidad_gizmo_flechas(activo and is_instance_valid(controlador_objetos.objeto_seleccionado))
		if activo:
			ui_editor.mostrar_notificacion("Toca o arrastra sobre el terreno para mover el objeto.")
	)
	ui_editor.objeto_conectar_carretera_solicitado.connect(_conectar_objeto_a_carretera_cercana)
	ui_editor.objeto_edicion_cerrada.connect(func():
		if controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado):
			if str(controlador_objetos.objeto_seleccionado.get_meta("id_modelo", "")) == "fabrica_mensajeria":
				_adaptar_terreno_bajo_fabrica(controlador_objetos.objeto_seleccionado)
		controlador_objetos.deseleccionar_objeto()
		ui_editor.ocultar_panel_edicion_objeto()
		_modo_mover_objeto = false
	)
	ui_editor.disenador_casa_solicitado.connect(func(editar_sel: bool):
		_abrir_disenador_casa_modular(editar_sel)
	)
	
	# Navegación móvil de cámara
	ui_editor.camara_pan_solicitado.connect(func(dir): camara_editor.panear_direccion(dir))
	ui_editor.camara_zoom_solicitado.connect(func(f): camara_editor.zoom(f))
	ui_editor.camara_orbita_solicitada.connect(func(g): camara_editor.rotar_orbita(g))
	ui_editor.camara_cenital_solicitada.connect(func(): camara_editor.alternar_cenital())
	ui_editor.centrar_camara_seleccion_solicitado.connect(_on_centrar_camara_seleccion)
	ui_editor.listo_seleccion_solicitado.connect(_on_listo_seleccion)
	ui_editor.modo_camara_movil_cambiado.connect(func(modo: String):
		_modo_camara_movil = modo
		_puntero_presionado = false
		_arrastrando_camara = false
		if controlador_terreno:
			controlador_terreno.finalizar_trazo()
		if modo != "" and controlador_carreteras:
			_arrastrando_cruce_preview = false
			_arrastrando_rotonda = false
			controlador_carreteras.finalizar_preview_cruce()
			controlador_carreteras.finalizar_preview_rotonda()
		_actualizar_visibilidad_cursores()
		if modo == "":
			if controlador_carreteras and is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
				controlador_carreteras.deseleccionar_punto_carretera()
				ui_editor.ocultar_panel_edicion_punto_via()
			ui_editor.mostrar_notificacion("🖌️ Modo Pincel / Edición activo")
		elif modo == "seleccionar":
			ui_editor.mostrar_notificacion("🎯 Modo Seleccionar activo (toca cualquier objeto)")
		else:
			var nom_modo := "Mover cámara" if modo == "mover" else ("Rotar cámara" if modo == "orbitar" else "Zoom cámara")
			ui_editor.mostrar_notificacion("📷 %s activo (arrastra en pantalla)" % nom_modo)
	)

	# Señales de Muros Modulares
	ui_editor.muro_tipo_cambiado.connect(func(id_m):
		if controlador_muros:
			controlador_muros.establecer_tipo_muro(id_m)
			ui_editor.mostrar_notificacion("Muro activo: %s" % id_m.replace("_", " ").capitalize())
	)
	ui_editor.muro_escala_altura_cambiada.connect(func(esc):
		if controlador_muros:
			controlador_muros.establecer_escala_altura(esc)
	)
	ui_editor.muro_finalizar_tramo_solicitado.connect(func():
		if _categoria_activa == "parqueo" and controlador_estacionamientos:
			if controlador_estacionamientos.finalizar_edicion_actual():
				ui_editor.mostrar_notificacion("✓ Estacionamiento finalizado. Tócalo para ver opciones.")
		elif _categoria_activa == "concreto" and controlador_concreto:
			if controlador_concreto.finalizar_edicion_actual():
				ui_editor.mostrar_notificacion("✓ Concreto finalizado. Tócalo para editar puntos o acabado.")
		elif _categoria_activa == "gasolinera" and controlador_gasolineras:
			if controlador_gasolineras.finalizar_edicion_actual():
				ui_editor.mostrar_notificacion("✓ Gasolinera finalizada. Lista para usar o editar.")
		elif _categoria_activa == "agua" and controlador_agua:
			if controlador_agua.finalizar_tramo_rio():
				ui_editor.mostrar_notificacion("✓ Río finalizado")
		elif controlador_muros:
			controlador_muros.finalizar_tramo_actual()
			ui_editor.mostrar_notificacion("Tramo de muro finalizado")
	)
	ui_editor.muro_deshacer_solicitado.connect(func():
		if controlador_muros and controlador_muros.deshacer_ultimo_punto():
			ui_editor.mostrar_notificacion("Ultimo punto de muro deshecho")
	)
	ui_editor.muro_borrar_solicitado.connect(func():
		if controlador_muros and _impacto_valido:
			if controlador_muros.borrar_muro_en_posicion(_pos_impacto_terreno):
				ui_editor.mostrar_notificacion("Tramo de muro eliminado")
			else:
				ui_editor.mostrar_notificacion("Acerca el cursor al muro que deseas borrar")
	)

	# Señales de Estacionamientos Procedurales
	ui_editor.parqueo_tipo_cambiado.connect(func(tipo: int):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_tipo_seleccionado(tipo)
	)
	ui_editor.parqueo_color_lineas_cambiado.connect(func(color_idx: int):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_color_lineas_seleccionado(color_idx)
	)
	ui_editor.parqueo_iluminacion_cambiada.connect(func(activa: bool):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_iluminacion_seleccionado(activa)
	)
	ui_editor.parqueo_arbolado_cambiado.connect(func(activo: bool):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_arbolado_seleccionado(activo)
	)
	ui_editor.parqueo_finalizar_solicitado.connect(func():
		if controlador_estacionamientos and controlador_estacionamientos.finalizar_edicion_actual():
			ui_editor.mostrar_notificacion("✓ Estacionamiento finalizado. Tócalo para editar o unir con carretera.")
	)
	ui_editor.parqueo_editar_esquinas_solicitado.connect(func():
		if controlador_estacionamientos and controlador_estacionamientos.activar_edicion_esquinas_seleccionado():
			ui_editor.mostrar_notificacion("Modo edición de esquinas activado.")
	)
	ui_editor.parqueo_unir_carretera_solicitado.connect(func():
		if controlador_estacionamientos:
			var res_u := controlador_estacionamientos.unir_salida_con_carretera_mas_cercana()
			ui_editor.mostrar_notificacion(str(res_u.get("mensaje", "")))
	)
	ui_editor.parqueo_nivelar_solicitado.connect(func():
		if controlador_estacionamientos:
			if controlador_estacionamientos.nivelar_terreno_seleccionado():
				ui_editor.mostrar_notificacion("✓ Terreno nivelado bajo el estacionamiento")
			else:
				ui_editor.mostrar_notificacion("Selecciona primero un estacionamiento")
	)
	ui_editor.parqueo_eliminar_solicitado.connect(func():
		if controlador_estacionamientos:
			if controlador_estacionamientos.eliminar_seleccionado():
				ui_editor.mostrar_notificacion("Estacionamiento eliminado")
			else:
				ui_editor.mostrar_notificacion("Selecciona primero un estacionamiento")
	)
	ui_editor.parqueo_rotacion_cambiada.connect(func(ang: float):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_rotacion_seleccionado(ang)
	)
	ui_editor.parqueo_rotacion_delta_solicitada.connect(func(delta: float):
		if controlador_estacionamientos:
			var nuevo_ang := controlador_estacionamientos.rotar_seleccionado(delta)
			ui_editor.actualizar_rotacion_parqueo_ui(nuevo_ang)
			ui_editor.mostrar_notificacion("Parqueo rotado a %d°" % int(round(nuevo_ang)))
	)
	ui_editor.parqueo_adaptar_terreno_cambiado.connect(func(activo: bool):
		if controlador_estacionamientos:
			controlador_estacionamientos.establecer_adaptar_terreno(activo)
			ui_editor.mostrar_notificacion("✓ Terreno se adapta al parqueo" if activo else "✓ Parqueo se adapta al terreno")
	)
	ui_editor.concreto_acabado_cambiado.connect(func(acabado: int):
		if controlador_concreto:
			controlador_concreto.establecer_acabado_seleccionado(acabado)
	)
	ui_editor.concreto_altura_cambiada.connect(func(altura: float):
		if controlador_concreto:
			controlador_concreto.establecer_altura_losa_seleccionada(altura)
	)
	ui_editor.concreto_bordillo_cambiado.connect(func(activo: bool):
		if controlador_concreto:
			controlador_concreto.establecer_bordillo_seleccionado(activo)
	)
	ui_editor.concreto_adaptar_terreno_cambiado.connect(func(activo: bool):
		if controlador_concreto:
			controlador_concreto.establecer_adaptar_terreno(activo)
			ui_editor.mostrar_notificacion("✓ Terreno se adapta al concreto" if activo else "✓ Puntos de concreto adaptados al terreno")
	)
	ui_editor.concreto_agregar_punto_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.agregar_punto_en_borde_seleccionado():
			ui_editor.mostrar_notificacion("✓ Punto agregado al concreto")
	)
	ui_editor.concreto_subdividir_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.subdividir_bordes_seleccionado():
			ui_editor.mostrar_notificacion("✓ Puntos de edición duplicados")
	)
	ui_editor.concreto_eliminar_punto_solicitado.connect(func():
		if controlador_concreto:
			if controlador_concreto.eliminar_punto_seleccionado():
				ui_editor.mostrar_notificacion("Punto eliminado")
			else:
				ui_editor.mostrar_notificacion("Mínimo 3 puntos requeridos")
	)
	ui_editor.concreto_finalizar_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.finalizar_edicion_actual():
			ui_editor.mostrar_notificacion("✓ Suelo de concreto finalizado")
	)
	ui_editor.concreto_editar_puntos_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.activar_edicion_puntos_seleccionado():
			ui_editor.mostrar_notificacion("Modo edición de puntos activado")
	)
	ui_editor.concreto_nivelar_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.nivelar_terreno_seleccionado():
			ui_editor.mostrar_notificacion("✓ Terreno nivelado bajo el concreto")
		else:
			ui_editor.mostrar_notificacion("Selecciona primero una zona de concreto")
	)
	ui_editor.concreto_eliminar_solicitado.connect(func():
		if controlador_concreto and controlador_concreto.eliminar_seleccionado():
			ui_editor.mostrar_notificacion("Zona de concreto eliminada")
	)
	ui_editor.concreto_rotacion_delta_solicitada.connect(func(delta: float):
		if controlador_concreto:
			var ang_c := controlador_concreto.rotar_seleccionado(delta)
			ui_editor.mostrar_notificacion("Concreto rotado a %d°" % int(round(ang_c)))
	)
	ui_editor.gasolinera_bahias_cambiado.connect(func(cant: int):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_bahias_seleccionado(cant)
	)
	ui_editor.gasolinera_surtidores_cambiado.connect(func(cant: int):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_surtidores_seleccionado(cant)
	)
	ui_editor.gasolinera_tipo_techo_cambiado.connect(func(tipo: int):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_tipo_techo_seleccionado(tipo)
	)
	ui_editor.gasolinera_altura_techo_cambiada.connect(func(altura: float):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_altura_techo_seleccionado(altura)
	)
	ui_editor.gasolinera_colores_cambiados.connect(func(cp: Color, cs: Color, ce: Color):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_colores_seleccionado(cp, cs, ce)
	)
	ui_editor.gasolinera_adaptar_terreno_cambiado.connect(func(activo: bool):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_adaptar_terreno(activo)
	)
	ui_editor.gasolinera_agregar_punto_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.agregar_punto_en_borde_seleccionado():
			ui_editor.mostrar_notificacion("✓ Punto agregado a la base")
	)
	ui_editor.gasolinera_subdividir_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.subdividir_bordes_seleccionado():
			ui_editor.mostrar_notificacion("✓ Puntos de base duplicados")
	)
	ui_editor.gasolinera_eliminar_punto_solicitado.connect(func():
		if controlador_gasolineras:
			if controlador_gasolineras.eliminar_punto_seleccionado():
				ui_editor.mostrar_notificacion("Punto eliminado")
			else:
				ui_editor.mostrar_notificacion("Mínimo 4 puntos requeridos")
	)
	ui_editor.gasolinera_finalizar_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.finalizar_edicion_actual():
			ui_editor.mostrar_notificacion("✓ Gasolinera finalizada")
	)
	ui_editor.gasolinera_editar_puntos_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.activar_edicion_puntos_seleccionado():
			ui_editor.mostrar_notificacion("Modo edición de puntos activado")
	)
	ui_editor.gasolinera_nivelar_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.nivelar_terreno_seleccionado():
			ui_editor.mostrar_notificacion("✓ Terreno nivelado a la base de concreto")
	)
	ui_editor.gasolinera_adaptar_base_a_terreno_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.adaptar_base_a_terreno_seleccionado():
			ui_editor.mostrar_notificacion("✓ Base de concreto adaptada al terreno")
	)
	ui_editor.gasolinera_eliminar_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.eliminar_seleccionado():
			ui_editor.mostrar_notificacion("Gasolinera eliminada")
	)
	ui_editor.gasolinera_rotacion_delta_solicitada.connect(func(delta: float):
		if controlador_gasolineras:
			var ang_g := controlador_gasolineras.rotar_seleccionado(delta)
			ui_editor.mostrar_notificacion("Gasolinera rotada a %d°" % int(round(ang_g)))
	)
	ui_editor.gasolinera_tipo_letrero_cambiado.connect(func(tipo: int):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_tipo_letrero_seleccionado(tipo)
	)
	ui_editor.gasolinera_letrero_rotacion_delta_solicitada.connect(func(delta: float):
		if controlador_gasolineras:
			var ang_l := controlador_gasolineras.rotar_letrero_seleccionado(delta)
			ui_editor.mostrar_notificacion("Letrero rotado a %d°" % int(round(ang_l)))
	)
	ui_editor.gasolinera_lado_conexion_cambiado.connect(func(lado: int):
		if controlador_gasolineras:
			controlador_gasolineras.establecer_lado_conexion_seleccionado(lado)
	)
	ui_editor.gasolinera_conectar_carretera_solicitado.connect(func():
		if controlador_gasolineras:
			var res_g := controlador_gasolineras.conectar_a_carretera_seleccionada()
			ui_editor.mostrar_notificacion(str(res_g.get("mensaje", "")))
	)
	ui_editor.gasolinera_desconectar_carretera_solicitado.connect(func():
		if controlador_gasolineras and controlador_gasolineras.desconectar_carretera_seleccionada():
			ui_editor.mostrar_notificacion("Conexión a carretera eliminada")
	)
	ui_editor.agua_rio_limpiar_solicitado.connect(func():
		if controlador_agua:
			controlador_agua.limpiar_trazo_rio()
	)
	ui_editor.agua_rio_finalizar_solicitado.connect(func():
		if controlador_agua:
			if controlador_agua.finalizar_tramo_rio():
				ui_editor.mostrar_notificacion("✓ Tramo de río finalizado")
			else:
				ui_editor.mostrar_notificacion("Agrega al menos 2 puntos en el terreno para crear un río")
	)
	ui_editor.agua_nivel_delta_solicitado.connect(func(delta_y: float):
		if controlador_agua:
			if is_instance_valid(controlador_agua.cuerpo_seleccionado):
				var ny := controlador_agua.modificar_nivel_agua(delta_y)
				ui_editor.mostrar_notificacion("Nivel de agua: %.2f m" % ny)
			else:
				ui_editor.mostrar_notificacion("Toca primero un lago o río en el mapa para seleccionarlo")
	)
	ui_editor.agua_limpiar_todo_solicitado.connect(func():
		if controlador_agua:
			controlador_agua.limpiar_todo_agua()
			ui_editor.mostrar_notificacion("Toda el agua ha sido eliminada del mapa")
	)
	ui_editor.info_vista_cambiada.connect(func(modo: int):
		if controlador_terreno:
			controlador_terreno.establecer_info_vista(modo)
	)
	ui_editor.via_snap_angulo_cambiado.connect(func(act: bool):
		if controlador_carreteras:
			controlador_carreteras.snap_angulo_activo = act
	)
	ui_editor.via_elevacion_paso_solicitada.connect(func(delta_m: float):
		if controlador_carreteras:
			var ny := controlador_carreteras.cambiar_elevacion_paso(delta_m)
			controlador_carreteras.alternar_vista_alturas(absf(ny) > 0.5)
			if _categoria_activa == "vias" and (_impacto_valido or controlador_carreteras.preview_fija_activa):
				controlador_carreteras.actualizar_cursor_via(_pos_impacto_terreno, true)
			ui_editor.mostrar_notificacion("Elevación de vía: %+.1f m" % ny)
	)
	ui_editor.via_elevacion_reset_solicitada.connect(func():
		if controlador_carreteras:
			controlador_carreteras.resetear_elevacion()
			controlador_carreteras.alternar_vista_alturas(false)
			if _categoria_activa == "vias" and (_impacto_valido or controlador_carreteras.preview_fija_activa):
				controlador_carreteras.actualizar_cursor_via(_pos_impacto_terreno, true)
			ui_editor.mostrar_notificacion("Elevación de vía restablecida a 0.0 m (a ras de suelo)")
	)
	ui_editor.via_mejorar_alternado.connect(func(act: bool):
		if controlador_carreteras:
			controlador_carreteras.modo_mejorar_via = act
			ui_editor.mostrar_notificacion("Modo Mejorar Vía: toca un tramo para actualizarlo" if act else "Modo Mejorar Vía desactivado")
	)
	ui_editor.cruce_control_trafico_cambiado.connect(func(modo: String):
		if controlador_carreteras:
			controlador_carreteras.establecer_control_cruce_seleccionado(modo)
			ui_editor.mostrar_panel_edicion_cruce(controlador_carreteras.obtener_datos_cruce_seleccionado(), controlador_carreteras.obtener_datos_ramales_cruce())
			ui_editor.mostrar_notificacion("Control de cruce: " + modo.capitalize())
			_marcar_cambios_sin_guardar()
	)
	ui_editor.cruce_modo_edicion_cambiado.connect(func(modo: String):
		if controlador_carreteras:
			controlador_carreteras.establecer_modo_edicion_cruce(modo)
			var msg := str({"general": "Modo General de cruce", "conectores": "Conectores de Carril activos: toca una entrada y elige salidas", "prioridad": "Prioridad de Paso activa: toca una señal o ramal"}.get(modo, modo))
			ui_editor.mostrar_notificacion(msg)
	)
	ui_editor.cruce_conector_preset_solicitado.connect(func(preset: String):
		if controlador_carreteras:
			controlador_carreteras.aplicar_preset_conectores_cruce(preset)
			var msg := str({"mantener_carril": "Carriles bloqueados recto (sin giros cruzados)", "permitir_giros_u": "Retornos en U actualizados", "restablecer": "Conexiones restablecidas por defecto", "quitar_todas": "Conexiones removidas"}.get(preset, "Conexiones actualizadas"))
			ui_editor.mostrar_notificacion(msg)
			_marcar_cambios_sin_guardar()
	)
	ui_editor.cruce_prioridad_preset_solicitado.connect(func(preset: String):
		if controlador_carreteras:
			controlador_carreteras.aplicar_preset_prioridad_cruce(preset)
			ui_editor.mostrar_notificacion("Prioridad aplicada en el cruce.")
			_marcar_cambios_sin_guardar()
	)
	ui_editor.cruce_ramal_prioridad_ciclar_solicitado.connect(func(idx_ramal: int):
		if controlador_carreteras and is_instance_valid(controlador_carreteras.cruce_seleccionado):
			var edges := controlador_carreteras.cruce_seleccionado.edge_points
			if idx_ramal >= 0 and idx_ramal < edges.size() and is_instance_valid(edges[idx_ramal]):
				var nueva := controlador_carreteras.ciclar_prioridad_ramal(edges[idx_ramal])
				ui_editor.mostrar_notificacion("Prioridad del ramal: " + nueva.to_upper())
				_marcar_cambios_sin_guardar()
	)
	if ui_editor.has_signal("cruce_acceso_directo_solicitado"):
		ui_editor.cruce_acceso_directo_solicitado.connect(func(modo: String):
			if not controlador_carreteras:
				return
			controlador_carreteras.desactivar_modo_conexion()
			controlador_carreteras.finalizar_tramo_actual()
			ui_editor.actualizar_boton_modo_conectar(false)
			if not is_instance_valid(controlador_carreteras.cruce_seleccionado) and controlador_carreteras.road_container:
				var ref_pos := camara_editor.obtener_camara().global_position if camara_editor and camara_editor.obtener_camara() else Vector3.ZERO
				var inters := controlador_carreteras.road_container.get_intersections()
				var mejor: RoadIntersection = null
				var menor := INF
				for obj in inters:
					var inter := obj as RoadIntersection
					if is_instance_valid(inter):
						var d := inter.global_position.distance_squared_to(ref_pos)
						if d < menor:
							menor = d
							mejor = inter
				if mejor != null:
					controlador_carreteras.seleccionar_cruce(mejor)
			controlador_carreteras.establecer_modo_edicion_cruce(modo)
			if is_instance_valid(controlador_carreteras.cruce_seleccionado):
				ui_editor.mostrar_panel_edicion_cruce(
					controlador_carreteras.obtener_datos_cruce_seleccionado(),
					controlador_carreteras.obtener_datos_ramales_cruce()
				)
				var txt := "Modo Carriles activo: toca una entrada verde y sus salidas." if modo == "conectores" else "Modo Prioridad activo: toca una señal 3D o ramal."
				ui_editor.mostrar_notificacion(txt)
			else:
				ui_editor.mostrar_notificacion("No hay ningún cruce todavía. Coloca o une carreteras para crear un cruce.")
		)
	if controlador_carreteras.has_signal("herramientas_cruce_actualizadas"):
		controlador_carreteras.herramientas_cruce_actualizadas.connect(func(d: Dictionary):
			if is_instance_valid(controlador_carreteras.cruce_seleccionado):
				ui_editor.mostrar_panel_edicion_cruce(d, controlador_carreteras.obtener_datos_ramales_cruce())
		)
	if ui_editor.has_signal("cruce_mas_opcion_solicitada"):
		ui_editor.cruce_mas_opcion_solicitada.connect(func(id_op: String):
			if not controlador_carreteras or not controlador_equipamiento:
				return
			var segs := controlador_carreteras.obtener_segmentos_cruce_activo()
			if segs.is_empty():
				ui_editor.mostrar_notificacion("No hay tramos conectados en este cruce.")
				return
			match id_op:
				"cebra":
					var n_ceb := controlador_carreteras.aplicar_cebra_en_cruce(true)
					if n_ceb > 0:
						ui_editor.mostrar_notificacion("🚶 Cebra peatonal integrada en el cruce (%d)." % n_ceb)
					else:
						ui_editor.mostrar_notificacion("Selecciona un punto conectado directamente a un cruce.")
				"semaforos_3d":
					controlador_equipamiento.aplicar_semaforos(segs)
					ui_editor.mostrar_notificacion("🚦 Semáforos 3D colocados en el cruce.")
				"luminarias":
					controlador_equipamiento.aplicar_postes_luz(segs, ControladorEquipamientoVias.LadoEquipamiento.AMBOS, 25.0)
					ui_editor.mostrar_notificacion("💡 Luminarias colocadas en el cruce.")
				"aceras":
					controlador_equipamiento.aplicar_aceras(segs, ControladorEquipamientoVias.LadoEquipamiento.AMBOS, 1.8)
					controlador_carreteras.nivelar_terreno_bajo_carreteras()
					ui_editor.mostrar_notificacion("🛣 Aceras aplicadas en el cruce.")
				"limpiar":
					controlador_carreteras.aplicar_cebra_en_cruce(false)
					controlador_equipamiento.limpiar_equipamiento_segmentos(segs)
					ui_editor.mostrar_notificacion("🧹 Equipamiento limpiado en el cruce.")
			_marcar_cambios_sin_guardar()
		)
	ui_editor.snap_via_ciudad_alternado.connect(func(act: bool):
		if controlador_objetos:
			controlador_objetos.snap_carretera_activo = act
			ui_editor.mostrar_notificacion("Snap a borde de vía: " + ("ACTIVADO" if act else "DESACTIVADO"))
	)
	ui_editor.pipeta_solicitada.connect(_activar_pipeta_en_cursor)
	ui_editor.zona_tipo_cambiado.connect(func(tipo: int):
		if controlador_zonificacion:
			controlador_zonificacion.zona_activa = tipo
	)
	ui_editor.zona_desarrollar_solicitado.connect(func():
		if controlador_zonificacion:
			var n_creados := controlador_zonificacion.desarrollar_zonas()
			ui_editor.mostrar_notificacion("⚡ %d edificios desarrollados en las zonas" % n_creados)
	)
	ui_editor.zona_limpiar_solicitado.connect(func():
		if controlador_zonificacion:
			controlador_zonificacion.limpiar_todas()
			ui_editor.mostrar_notificacion("Zonificación limpiada")
	)
	ui_editor.zona_auto_construir_cambiado.connect(func(act: bool):
		if controlador_zonificacion:
			controlador_zonificacion.auto_construir_al_pintar = act
	)
	ui_editor.zona_radio_cambiado.connect(func(r: float):
		if controlador_zonificacion:
			controlador_zonificacion.radio_pincel = r
	)
	ui_editor.zona_filas_cambiado.connect(func(f: int):
		if controlador_zonificacion:
			controlador_zonificacion.filas_profundidad = f
			controlador_zonificacion.mostrar_grilla_disponible(_categoria_activa == "ciudad" and _subherramienta_activa == "zonificar")
	)
	ui_editor.auto_casas_radio_cambiado.connect(func(r: float):
		if controlador_objetos:
			controlador_objetos.radio_auto_casas = r
	)
	if not ui_editor.rehacer_solicitado.is_connected(_rehacer_accion):
		ui_editor.rehacer_solicitado.connect(_rehacer_accion)

func _on_listo_seleccion() -> void:
	_arrastrando_objeto = null
	_eje_arrastre_objeto = Vector3.ZERO
	_modo_mover_objeto = false
	if is_instance_valid(controlador_objetos.objeto_seleccionado):
		controlador_objetos.deseleccionar_objeto()
		ui_editor.ocultar_panel_edicion_objeto()
		ui_editor.mostrar_notificacion("✓ Edicion finalizada")
	elif is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
		controlador_carreteras.deseleccionar_punto_carretera()
		ui_editor.ocultar_panel_edicion_punto_via()
	elif is_instance_valid(controlador_carreteras.cruce_seleccionado):
		controlador_carreteras.deseleccionar_cruce()
		ui_editor.ocultar_panel_edicion_cruce()

func _on_centrar_camara_seleccion() -> void:
	if is_instance_valid(controlador_objetos.objeto_seleccionado):
		camara_editor.enfocar_punto(controlador_objetos.objeto_seleccionado.global_position, 28.0)
	elif is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
		camara_editor.enfocar_punto(controlador_carreteras.punto_carretera_seleccionado.global_position, 32.0)
	elif is_instance_valid(controlador_carreteras.cruce_seleccionado):
		camara_editor.enfocar_punto(controlador_carreteras.cruce_seleccionado.global_position, 42.0)
	elif _categoria_activa == "concreto" and controlador_concreto and controlador_concreto.indice_seleccionado >= 0:
		camara_editor.enfocar_punto(controlador_concreto.obtener_centro_seleccionado(), 34.0)
	elif _categoria_activa == "gasolinera" and controlador_gasolineras and controlador_gasolineras.indice_seleccionado >= 0:
		camara_editor.enfocar_punto(controlador_gasolineras.obtener_centro_seleccionado(), 40.0)
	elif _categoria_activa == "parqueo" and controlador_estacionamientos and controlador_estacionamientos.indice_seleccionado >= 0:
		camara_editor.enfocar_punto(controlador_estacionamientos.obtener_centro_seleccionado(), 38.0)

func _conectar_senales_prueba() -> void:
	if _senales_prueba_conectadas:
		return
	_senales_prueba_conectadas = true
	modo_prueba.prueba_finalizada.connect(_on_prueba_finalizada)

# ── CAMBIO DE CATEGORÍAS Y HERRAMIENTAS ──────────────────────────────

func _on_seguir_carretera_desde_punto() -> void:
	var rp: RoadPoint = controlador_carreteras.punto_carretera_seleccionado
	if not is_instance_valid(rp):
		return
	if not controlador_carreteras.continuar_trazo_desde_punto(rp):
		ui_editor.mostrar_notificacion("Este punto es intermedio (ya tiene 2 conexiones). Selecciona un extremo libre.")
		return
	var sub_via: String = "calle_2"
	match controlador_carreteras.tipo_via_actual:
		ControladorCarreteras.TipoVia.CALLE_1_CARRIL:
			sub_via = "calle_1"
		ControladorCarreteras.TipoVia.CALLE_3_VIAS:
			sub_via = "calle_3"
		ControladorCarreteras.TipoVia.AVENIDA_4_VIAS:
			sub_via = "avenida_4"
		ControladorCarreteras.TipoVia.AUTOPISTA_6_VIAS:
			sub_via = "autopista_6"
		ControladorCarreteras.TipoVia.TROCHA:
			sub_via = "trocha"
		_:
			sub_via = "calle_2"
	_subherramienta_activa = sub_via
	controlador_carreteras.subherramienta_via_actual = sub_via
	ui_editor.actualizar_subherramienta_externa("vias", sub_via)
	ui_editor.mostrar_boton_conectar_via(false)
	ui_editor.mostrar_notificacion("Toca otro punto de vía para previsualizar la unión, o terreno vacío para extender.")

func _on_seleccionar_tramo_desde_punto() -> void:
	var rp: RoadPoint = controlador_carreteras.punto_carretera_seleccionado
	if not is_instance_valid(rp):
		return
	controlador_carreteras.deseleccionar_punto_carretera()
	controlador_carreteras.desactivar_modo_conexion()
	controlador_carreteras.finalizar_tramo_actual()
	_categoria_activa = "vias"
	_subherramienta_activa = "equipamiento_vias"
	controlador_carreteras.subherramienta_via_actual = "equipamiento_vias"
	ui_editor.actualizar_boton_modo_conectar(false)
	ui_editor.ocultar_panel_edicion_punto_via()
	ui_editor.mostrar_panel_equipamiento_vias({"paso": 1, "inicio": rp.name})
	controlador_equipamiento.fijar_punto_inicio(rp)
	ui_editor.mostrar_notificacion("Punto A fijado. Ahora toca el Punto B en la carretera para seleccionar el tramo.")

func _on_conectar_vias_solicitado() -> void:
	_categoria_activa = "vias"
	if controlador_carreteras.modo_conectar_activo:
		# Si ya está activo, desactivarlo (toggle off)
		controlador_carreteras.desactivar_modo_conexion()
		_subherramienta_activa = "calle_2"
		controlador_carreteras.subherramienta_via_actual = "calle_2"
		ui_editor.actualizar_boton_modo_conectar(false)
		ui_editor.resaltar_tarjeta("calle_2")
		ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, false, false, false)
		ui_editor.mostrar_notificacion("Modo Conectar Vías desactivado.")
	else:
		# Activar modo conectar vías
		_subherramienta_activa = "conectar_vias"
		controlador_carreteras.subherramienta_via_actual = "conectar_vias"
		controlador_carreteras.activar_modo_conexion()
		ui_editor.actualizar_boton_modo_conectar(true)
		ui_editor.resaltar_tarjeta("conectar_vias")
		ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, false, false, false)
		ui_editor.mostrar_notificacion("Modo Conectar Vías: Toca el primer extremo de vía a unir (pulsa '✕ CANCELAR' para salir)")

func _on_categoria_cambiada(cat: String) -> void:
	_categoria_activa = cat
	if cat != "ciudad" and cat != "vegetacion":
		controlador_objetos.deseleccionar_objeto()
		controlador_objetos.limpiar_preview_pendiente()
		controlador_objetos.alternar_modo_zona_roja_arboleda(false)
		_pintando_zona_roja = false
		ui_editor.ocultar_panel_edicion_objeto()
		ui_editor.ocultar_panel_variaciones_garaje()
		_arrastrando_objeto = null
		_modo_mover_objeto = false
	if controlador_carreteras:
		if is_instance_valid(controlador_carreteras.rotonda_seleccionada):
			controlador_carreteras.deseleccionar_rotonda()
		if is_instance_valid(controlador_carreteras.cruce_procedural_seleccionado):
			controlador_carreteras.deseleccionar_cruce_procedural()
		if cat != "vias":
			controlador_carreteras.limpiar_preview_demolicion()
		var mostrar_puntos_vias := (_modo_camara_movil == "seleccionar") or (cat == "vias" and _subherramienta_activa in ["conectar_vias", "equipamiento_vias", "aceras", "demoler"])
		controlador_carreteras.establecer_visibilidad_manejadores_curva(mostrar_puntos_vias)
	if cat != "vias":
		controlador_carreteras.deseleccionar_todo()
		if controlador_carreteras.modo_conectar_activo:
			controlador_carreteras.desactivar_modo_conexion()
			ui_editor.actualizar_boton_modo_conectar(false)
		if controlador_carreteras.cruce_seleccionado:
			controlador_carreteras.deseleccionar_cruce()
			ui_editor.ocultar_panel_edicion_cruce()
		if controlador_carreteras.punto_carretera_seleccionado:
			controlador_carreteras.deseleccionar_punto_carretera()
			ui_editor.ocultar_panel_edicion_punto_via()
		if controlador_equipamiento:
			controlador_equipamiento.limpiar_seleccion_tramo()
			ui_editor.ocultar_panel_equipamiento_vias()
		if controlador_aceras and controlador_aceras.modo_activo:
			controlador_aceras.activar_modo_aceras(false)
			ui_editor.ocultar_panel_aceras()
	if cat != "terreno" and controlador_terreno:
		controlador_terreno.mostrar_lotes_disponibles(false)
	if cat != "muros" and controlador_muros:
		controlador_muros.finalizar_tramo_actual()
	if controlador_estacionamientos:
		controlador_estacionamientos.establecer_visibilidad_manejadores(cat == "parqueo")
	if controlador_concreto:
		controlador_concreto.establecer_visibilidad_manejadores(cat == "concreto")
	if controlador_trafico:
		controlador_trafico.establecer_modo_trafico_visible(cat == "trafico")
	if controlador_gasolineras:
		controlador_gasolineras.establecer_manejadores_visibles(cat == "gasolinera")
	_actualizar_visibilidad_cursores()
	ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, controlador_objetos.modo_demolicion)

func _on_subherramienta_seleccionada(id_herramienta: String) -> void:
	_subherramienta_activa = id_herramienta
	if controlador_carreteras and is_instance_valid(controlador_carreteras.rotonda_seleccionada):
		controlador_carreteras.deseleccionar_rotonda()
	if controlador_carreteras and is_instance_valid(controlador_carreteras.cruce_procedural_seleccionado):
		controlador_carreteras.deseleccionar_cruce_procedural()
	
	if (_categoria_activa != "vias" or id_herramienta != "demoler") and controlador_carreteras:
		controlador_carreteras.limpiar_preview_demolicion()
	if id_herramienta != "equipamiento_vias" and controlador_equipamiento and not controlador_equipamiento.tramo_segmentos.is_empty():
		controlador_equipamiento.limpiar_seleccion_tramo()
		ui_editor.ocultar_panel_equipamiento_vias()
	if id_herramienta != "aceras" and controlador_aceras and controlador_aceras.modo_activo:
		controlador_aceras.activar_modo_aceras(false)
		ui_editor.ocultar_panel_aceras()
	match _categoria_activa:
		"agua":
			if id_herramienta != "rio" and controlador_agua:
				controlador_agua.finalizar_tramo_rio()
		"ciudad":
			if id_herramienta == "demoler":
				controlador_objetos.modo_demolicion = true
				controlador_objetos.deseleccionar_objeto()
				controlador_objetos.limpiar_preview_pendiente()
			elif id_herramienta in ["res", "com", "inst", "hist", "ind", "zonas", "auto_casas", "zonificar"]:
				controlador_objetos.modo_demolicion = false
				if id_herramienta in ["auto_casas", "zonificar"]:
					controlador_objetos.limpiar_preview_pendiente()
			else:
				controlador_objetos.seleccionar_objeto(id_herramienta)
				if id_herramienta in ["garaje_camiones", "garaje_doble", "garaje_terminal", "garaje_moderno"]:
					ui_editor.mostrar_panel_variaciones_garaje(id_herramienta)
				else:
					ui_editor.ocultar_panel_variaciones_garaje()
		"terreno":
			if id_herramienta.begins_with("pintar_"):
				controlador_terreno.establecer_material_pintura(id_herramienta.trim_prefix("pintar_"))
			else:
				match id_herramienta:
					"elevar": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.ELEVAR)
					"bajar": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.BAJAR)
					"aplanar": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.APLANAR)
					"suavizar": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.SUAVIZAR)
					"pendiente": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.PENDIENTE)
					"pintar", "cesped": controlador_terreno.establecer_material_pintura("cesped_verde")
					"tierra": controlador_terreno.establecer_material_pintura("tierra_fertil")
					"roca": controlador_terreno.establecer_material_pintura("roca_gris")
					"follaje": controlador_terreno.establecer_follaje_pintura(ui_editor._follaje_pintura_activo if ui_editor else "follaje_cesped_fino")
					"lotes": controlador_terreno.establecer_modo(ControladorTerreno.ModoTerreno.LOTES)
			if controlador_terreno:
				controlador_terreno.mostrar_lotes_disponibles(id_herramienta == "lotes")
		"vias":
			controlador_carreteras.subherramienta_via_actual = id_herramienta
			match id_herramienta:
				"calle_2", "calle_2_vias":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.CALLE_2_VIAS
					ui_editor.actualizar_boton_modo_conectar(false)
				"avenida_4", "avenida_4_vias":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.AVENIDA_4_VIAS
					ui_editor.actualizar_boton_modo_conectar(false)
				"autopista_6", "autopista_6_vias":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.AUTOPISTA_6_VIAS
					ui_editor.actualizar_boton_modo_conectar(false)
				"trocha", "trocha_rural":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.TROCHA
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Trocha Rural seleccionada.")
				"calle_1":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.CALLE_1_CARRIL
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Calle 1 Carril seleccionada.")
				"calle_3":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.CALLE_3_VIAS
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Calle 3 Carriles seleccionada.")
				"nacional":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.CARRETERA_NACIONAL
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Carretera Nacional 2C seleccionada.")
				"doble_8":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.DOBLE_CALZADA_8C
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Autopista 8 Carriles seleccionada.")
				"adoquin":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.VIA_ADOQUINADA
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Vía Adoquinada seleccionada.")
				"recebo":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.VIA_RECEBO
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Vía Destapada / Recebo seleccionada.")
				"ciclovia":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.tipo_via_actual = ControladorCarreteras.TipoVia.CICLOVIA_PEATONAL
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Ciclovía / Sendero seleccionado.")
				"cruce_4":
					controlador_carreteras.desactivar_modo_conexion()
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Cruce 4 Vías seleccionado. Arrastra y pulsa COLOCAR.")
				"cruce_t":
					controlador_carreteras.desactivar_modo_conexion()
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Cruce en T seleccionado. Puedes rotarlo con '⟳ 45°'.")
				"conectar_vias":
					controlador_carreteras.activar_modo_conexion()
					ui_editor.actualizar_boton_modo_conectar(true)
					ui_editor.mostrar_notificacion("Modo Conectar Vías: Toca el primer extremo de vía a unir (o pulsa '✕ CANCELAR' para salir)")
				"modificar_vias":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.finalizar_tramo_actual()
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Modo Modificar Vías: Selecciona o arrastra cualquier punto para ajustar las carreteras.")
				"equipamiento_vias":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.finalizar_tramo_actual()
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_panel_equipamiento_vias({"paso": 0})
					ui_editor.mostrar_notificacion("Modo Aceras y Bermas: Toca el punto donde INICIA el tramo.")
				"aceras":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.finalizar_tramo_actual()
					controlador_carreteras.deseleccionar_punto_carretera()
					controlador_carreteras.deseleccionar_cruce()
					controlador_carreteras.actualizar_cursor_via(Vector3.ZERO, false)
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.ocultar_panel_edicion_punto_via()
					ui_editor.ocultar_panel_edicion_cruce()
					ui_editor.ocultar_panel_equipamiento_vias()
					if controlador_aceras:
						controlador_aceras.activar_modo_aceras(true)
						ui_editor.mostrar_panel_aceras(controlador_aceras.obtener_estado())
					ui_editor.mostrar_notificacion("Modo Aceras: Toca un punto amarillo de la via y pulsa 'CREAR ACERA'.")
				"reductor_velocidad":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.finalizar_tramo_actual()
					controlador_carreteras.actualizar_cursor_via(Vector3.ZERO, false)
					ui_editor.actualizar_boton_modo_conectar(false)
					ui_editor.mostrar_notificacion("Policía Acostado: toca sobre una carretera para instalarlo.")
				"demoler":
					controlador_carreteras.desactivar_modo_conexion()
					controlador_carreteras.finalizar_tramo_actual()
					controlador_carreteras.actualizar_cursor_via(Vector3.ZERO, false)
					ui_editor.actualizar_boton_modo_conectar(false)
		"ciudad":
			controlador_objetos.seleccionar_objeto(id_herramienta)
		"vegetacion":
			if id_herramienta == "follaje":
				controlador_objetos.modo_demolicion = false
				controlador_objetos.modo_pincel_dispersion = false
				controlador_objetos.alternar_modo_zona_roja_arboleda(false)
				_pintando_zona_roja = false
				controlador_objetos.deseleccionar_objeto()
				if controlador_terreno:
					controlador_terreno.establecer_follaje_pintura(ui_editor._follaje_pintura_activo if ui_editor else "follaje_cesped_fino")
			else:
				if id_herramienta != "arboleda_grupo":
					controlador_objetos.alternar_modo_zona_roja_arboleda(false)
					_pintando_zona_roja = false
				controlador_objetos.seleccionar_objeto(id_herramienta)
		"spawn":
			match id_herramienta:
				"spawn_vehiculo": controlador_spawn.establecer_modo("vehiculo")
				"spawn_peaton", "spawn_pie": controlador_spawn.establecer_modo("a_pie")
				
	var hay_snap = (controlador_carreteras.punto_snap_detectado != null)
	var origen_fijado = (controlador_carreteras._punto_origen_conexion != null)
	ui_editor.actualizar_estado_boton_colocar(_categoria_activa, _subherramienta_activa, controlador_objetos.modo_demolicion, hay_snap, origen_fijado)

func _on_rotar_objeto_solicitado() -> void:
	if _categoria_activa == "spawn":
		controlador_spawn.rotar_spawn(45.0)
		ui_editor.mostrar_notificacion("Spawn rotado 45°")
	elif _categoria_activa == "vias" and _subherramienta_activa in ["cruce_4", "cruce_t"]:
		var r = controlador_carreteras.rotar_cruce(45.0)
		ui_editor.mostrar_notificacion("Cruce rotado a %d°" % int(r))
	elif _categoria_activa == "parqueo" and controlador_estacionamientos:
		if controlador_estacionamientos.indice_seleccionado >= 0:
			var rp := controlador_estacionamientos.rotar_seleccionado(45.0)
			ui_editor.actualizar_rotacion_parqueo_ui(rp)
			ui_editor.mostrar_notificacion("Parqueo rotado a %d°" % int(round(rp)))
		else:
			var rc := controlador_estacionamientos.rotar_cursor(45.0)
			ui_editor.mostrar_notificacion("Orientación de parqueo: %d°" % int(round(rc)))
	elif _categoria_activa == "concreto" and controlador_concreto:
		if controlador_concreto.indice_seleccionado >= 0:
			var rc_z := controlador_concreto.rotar_seleccionado(45.0)
			ui_editor.mostrar_notificacion("Concreto rotado a %d°" % int(round(rc_z)))
		else:
			var rc_c := controlador_concreto.rotar_cursor(45.0)
			ui_editor.mostrar_notificacion("Orientación de concreto: %d°" % int(round(rc_c)))
	elif _categoria_activa == "gasolinera" and controlador_gasolineras:
		if controlador_gasolineras.indice_seleccionado >= 0:
			var rg_z := controlador_gasolineras.rotar_seleccionado(45.0)
			ui_editor.mostrar_notificacion("Gasolinera rotada a %d°" % int(round(rg_z)))
		else:
			var rg_c := controlador_gasolineras.rotar_cursor(45.0)
			ui_editor.mostrar_notificacion("Orientación de gasolinera: %d°" % int(round(rg_c)))
	else:
		controlador_objetos.rotar_objeto(45.0)
		ui_editor.mostrar_notificacion("Objeto rotado 45°")

func _es_herramienta_follaje() -> bool:
	return _categoria_activa == "vegetacion" and _subherramienta_activa == "follaje"

func _es_zona_roja_arboleda_activa() -> bool:
	return _categoria_activa == "vegetacion" and _subherramienta_activa == "arboleda_grupo" and controlador_objetos != null and controlador_objetos.modo_zona_roja_arboleda

func _marcar_una_zona_roja_con_undo(pos_mundo: Vector3) -> void:
	if not controlador_objetos:
		return
	var antes_zr: Array = controlador_objetos.serializar_zonas_rojas()
	if controlador_objetos.agregar_marca_zona_roja(pos_mundo):
		var despues_zr: Array = controlador_objetos.serializar_zonas_rojas()
		_registrar_diff_categoria("Marcar zona roja de arboleda", "zonas_rojas_arboleda", antes_zr, despues_zr)
		if ui_editor:
			ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())

func _on_pintar_zona_roja_arboleda() -> void:
	if not controlador_objetos:
		return
	if controlador_objetos.obtener_cantidad_zonas_rojas() <= 0:
		if ui_editor:
			ui_editor.mostrar_notificacion("Marca primero una zona roja en el terreno para pintar la arboleda.")
		return
	var antes_veg: Dictionary = controlador_objetos.serializar_vegetacion_multimesh()
	var antes_zr: Array = controlador_objetos.serializar_zonas_rojas()
	var cant := controlador_objetos.pintar_arboleda_en_zonas_rojas()
	if cant <= 0:
		if ui_editor:
			ui_editor.mostrar_notificacion("No se pudo pintar la arboleda en esa zona.")
		return
	var despues_veg: Dictionary = controlador_objetos.serializar_vegetacion_multimesh()
	var despues_zr: Array = controlador_objetos.serializar_zonas_rojas()
	if not _ignorar_registro_undo:
		_undo_redo.create_action("Pintar arboleda en zona roja")
		_undo_redo.add_do_method(func():
			controlador_objetos.deserializar_vegetacion_multimesh(despues_veg)
			controlador_objetos.deserializar_zonas_rojas(despues_zr)
			if ui_editor:
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		)
		_undo_redo.add_undo_method(func():
			controlador_objetos.deserializar_vegetacion_multimesh(antes_veg)
			controlador_objetos.deserializar_zonas_rojas(antes_zr)
			if ui_editor:
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		)
		_undo_redo.commit_action(false)
		_marcar_cambios_sin_guardar()
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_categoria("objetos", "Pintó arboleda en zona roja")
	if ui_editor:
		ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		ui_editor.mostrar_notificacion("✓ Arboleda pintada (%d grupos) en la zona roja." % cant)

func _on_limpiar_zona_roja_arboleda() -> void:
	if not controlador_objetos or controlador_objetos.obtener_cantidad_zonas_rojas() <= 0:
		return
	var antes_zr: Array = controlador_objetos.serializar_zonas_rojas()
	controlador_objetos.limpiar_zonas_rojas()
	_registrar_diff_categoria("Limpiar zona roja de arboleda", "zonas_rojas_arboleda", antes_zr, controlador_objetos.serializar_zonas_rojas())
	if ui_editor:
		ui_editor.actualizar_contador_zona_roja(0)
		ui_editor.mostrar_notificacion("Zona roja limpiada.")

func _actualizar_visibilidad_cursores() -> void:
	var modo_pincel: bool = (_modo_camara_movil == "")
	var en_follaje: bool = _es_herramienta_follaje()
	var en_terreno = modo_pincel and ((_categoria_activa == "terreno" and _subherramienta_activa != "lotes") or en_follaje)
	var en_vias = modo_pincel and (_categoria_activa == "vias") and not (_subherramienta_activa in ["demoler", "reductor_velocidad"])
	var en_objetos = modo_pincel and (_categoria_activa in ["ciudad", "vegetacion"]) and not en_follaje
	var en_spawn = modo_pincel and (_categoria_activa == "spawn")
	
	controlador_terreno.actualizar_cursor(_pos_impacto_terreno, _impacto_valido and en_terreno)
	controlador_carreteras.actualizar_cursor_via(_pos_impacto_terreno, _impacto_valido and en_vias)
	if controlador_equipamiento:
		var en_reductor: bool = modo_pincel and (_categoria_activa == "vias") and (_subherramienta_activa == "reductor_velocidad")
		controlador_equipamiento.actualizar_cursor_reductor(_pos_impacto_terreno, _impacto_valido and en_reductor)
	var mostrar_puntos_via: bool = (_modo_camara_movil == "seleccionar") or (_categoria_activa == "vias" and _subherramienta_activa in ["conectar_vias", "equipamiento_vias", "aceras", "demoler"])
	controlador_carreteras.establecer_visibilidad_manejadores_curva(mostrar_puntos_via)
	controlador_objetos.modo_auto_casas = modo_pincel and (_categoria_activa == "ciudad" and _subherramienta_activa == "auto_casas")
	controlador_objetos.actualizar_cursor_objeto(_pos_impacto_terreno, _impacto_valido and en_objetos)
	if controlador_zonificacion:
		controlador_zonificacion.mostrar_grilla_disponible(modo_pincel and _categoria_activa == "ciudad" and _subherramienta_activa == "zonificar")
	if controlador_muros:
		controlador_muros.actualizar_cursor_muro(_pos_impacto_terreno, _impacto_valido and modo_pincel and (_categoria_activa == "muros"))
	if controlador_estacionamientos:
		var editando_parqueo := _arrastrando_esquina_parqueo or controlador_estacionamientos.esta_editando_puntos()
		var mostrar_cursor_parqueo := _impacto_valido and modo_pincel and (_categoria_activa == "parqueo") and (_subherramienta_activa == "parqueo_crear") and (not editando_parqueo)
		var tipo_p_cur: int = ui_editor._parqueo_tipo_sel if ui_editor else 0
		controlador_estacionamientos.actualizar_cursor_parqueo(_pos_impacto_terreno, mostrar_cursor_parqueo, tipo_p_cur)
	if controlador_concreto:
		var editando_concreto := _arrastrando_punto_concreto or controlador_concreto.esta_editando_puntos()
		var mostrar_cursor_concreto := _impacto_valido and modo_pincel and (_categoria_activa == "concreto") and (_subherramienta_activa == "concreto_crear") and (not editando_concreto)
		controlador_concreto.actualizar_cursor_concreto(_pos_impacto_terreno, mostrar_cursor_concreto)
	if controlador_gasolineras:
		var editando_gas := _arrastrando_punto_gasolinera or controlador_gasolineras.esta_editando_puntos()
		var mostrar_cursor_gas := _impacto_valido and modo_pincel and (_categoria_activa == "gasolinera") and (_subherramienta_activa == "gasolinera_crear") and (not editando_gas)
		controlador_gasolineras.actualizar_cursor_gasolinera(_pos_impacto_terreno, mostrar_cursor_gas)
	if controlador_agua:
		var r_cur_agua: float = ui_editor._radio_lago if ui_editor else 24.0
		if _subherramienta_activa == "rio":
			r_cur_agua = ui_editor._ancho_rio if ui_editor else 8.0
		controlador_agua.actualizar_cursor_agua(_pos_impacto_terreno, _impacto_valido and modo_pincel and (_categoria_activa == "agua"), _subherramienta_activa, r_cur_agua)
	controlador_spawn.actualizar_cursor_spawn(_pos_impacto_terreno, _impacto_valido and en_spawn)

# ── PROCESAMIENTO DE ENTRADA Y RAYCASTING AL MUNDO 3D ────────────────

func _unhandled_input(event: InputEvent) -> void:
	if modo_prueba.en_prueba or _en_modo_multijugador:
		return
		
	var sm_pc := get_node_or_null("/root/SettingsManager")
	var en_modo_pc: bool = sm_pc != null and bool(sm_pc.get("modo_pc"))

	# En Modo PC, permitir órbita (clic der / Alt+izq), paneo (clic medio) y zoom (rueda) en CUALQUIER herramienta
	if en_modo_pc and (event is InputEventMouseButton or event is InputEventMouseMotion):
		var es_evento_cam_pc: bool = false
		if event is InputEventMouseButton:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				es_evento_cam_pc = not (ui_editor and ui_editor.esta_sobre_interfaz(event.position))
			elif event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
				es_evento_cam_pc = true
		elif event is InputEventMouseMotion:
			es_evento_cam_pc = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.is_key_pressed(KEY_ALT))
		if es_evento_cam_pc and camara_editor.manejar_evento_pantalla(event):
			_puntero_presionado = false
			_arrastrando_camara = false
			_toque_via_pendiente = false
			_camara_arrastrada_via = false
			if controlador_terreno:
				controlador_terreno.finalizar_trazo()
			get_viewport().set_input_as_handled()
			return

	# Manejar gestos táctiles multitouch de cámara (solo en modo Mover)
	if _modo_camara_movil == "mover" and camara_editor.manejar_evento_pantalla(event):
		_puntero_presionado = false
		_arrastrando_camara = false
		_toque_via_pendiente = false
		_camara_arrastrada_via = false
		if controlador_terreno:
			controlador_terreno.finalizar_trazo()
		return
		
	# Atajos de teclado en escritorio (Espacio / Enter para colocar, R para rotar, Ctrl+Z/Y, I, RePag/AvPag)
	if event is InputEventKey and event.pressed and not event.echo:
		var foco_txt := get_viewport().gui_get_focus_owner() if get_viewport() else null
		if foco_txt is LineEdit or foco_txt is TextEdit:
			return
		if en_modo_pc and event.keycode == KEY_F:
			if event.shift_pressed:
				camara_editor.resetear_camara()
				if ui_editor:
					ui_editor.mostrar_notificacion("Cámara restablecida")
			else:
				_on_centrar_camara_seleccion()
			get_viewport().set_input_as_handled()
			return
		if en_modo_pc and event.keycode == KEY_HOME:
			camara_editor.resetear_camara()
			if ui_editor:
				ui_editor.mostrar_notificacion("Cámara restablecida")
			get_viewport().set_input_as_handled()
			return
		if event.ctrl_pressed and event.keycode == KEY_Z:
			if event.shift_pressed:
				_rehacer_accion()
			else:
				_deshacer_accion()
			get_viewport().set_input_as_handled()
			return
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			_rehacer_accion()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_I:
			_activar_pipeta_en_cursor()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_PAGEUP and _categoria_activa == "vias" and controlador_carreteras:
			var ny_u := controlador_carreteras.cambiar_elevacion_paso(3.0)
			controlador_carreteras.alternar_vista_alturas(absf(ny_u) > 0.5)
			ui_editor.mostrar_notificacion("Elevación de vía: %+.1f m" % ny_u)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_PAGEDOWN and _categoria_activa == "vias" and controlador_carreteras:
			var ny_d := controlador_carreteras.cambiar_elevacion_paso(-3.0)
			controlador_carreteras.alternar_vista_alturas(absf(ny_d) > 0.5)
			ui_editor.mostrar_notificacion("Elevación de vía: %+.1f m" % ny_d)
			get_viewport().set_input_as_handled()
			return
		elif (event.keycode == KEY_SPACE and not (en_modo_pc and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))) or event.keycode == KEY_ENTER:
			_ejecutar_accion_colocar()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_R:
			_on_rotar_objeto_solicitado()
			get_viewport().set_input_as_handled()
			return
		
	# Interacción táctil y ratón: arrastre de elementos si se toca uno, o navegación fluida de cámara en espacio libre
	if event is InputEventScreenTouch:
		if en_modo_pc and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or Input.is_key_pressed(KEY_ALT)):
			return
		if not event.pressed:
			_finalizar_interaccion_puntero()
		elif not (ui_editor and ui_editor.esta_sobre_interfaz(event.position)):
			_puntero_presionado = true
			_pos_puntero_pantalla = event.position
			_pos_toque_pantalla_anterior = event.position
			_actualizar_raycast_terreno()
			# Prioridad máxima (PC y táctil): si toca la rotonda o cruce seleccionado, arrastrarlo; si toca fuera, deseleccionarlo
			if controlador_carreteras and is_instance_valid(controlador_carreteras.rotonda_seleccionada) and _impacto_valido:
				if controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.5) == controlador_carreteras.rotonda_seleccionada:
					_arrastrando_rotonda_sel = true
					_offset_arrastre_rotonda_sel = controlador_carreteras.rotonda_seleccionada.global_position - _pos_impacto_terreno
					_rotonda_sel_snapshot_pendiente = true
					get_viewport().set_input_as_handled()
					return
				else:
					controlador_carreteras.deseleccionar_rotonda()
			if controlador_carreteras and is_instance_valid(controlador_carreteras.cruce_procedural_seleccionado):
				var cam_cp := camara_editor.obtener_camara() if camara_editor else null
				var idx_prio_lbl: int = controlador_carreteras.buscar_label_prioridad_cruce_proc_en_pantalla(event.position, cam_cp)
				if idx_prio_lbl >= 0:
					_guardar_snapshot_vias()
					var nueva_prio := controlador_carreteras.ciclar_prioridad_ramal_cruce_proc(idx_prio_lbl)
					_marcar_cambios_sin_guardar()
					if ui_editor:
						var nom_p := {"ninguno": "VÍA LIBRE", "pare": "PARE", "ceda": "CEDA EL PASO", "semaforo": "SEMÁFORO"}
						ui_editor.mostrar_notificacion("Ramal %d → %s" % [idx_prio_lbl + 1, str(nom_p.get(nueva_prio, nueva_prio.to_upper()))])
					get_viewport().set_input_as_handled()
					return
				if _impacto_valido:
					if controlador_carreteras.buscar_cruce_procedural_cercano(_pos_impacto_terreno, 2.5) == controlador_carreteras.cruce_procedural_seleccionado:
						_arrastrando_cruce_sel = true
						_offset_arrastre_cruce_sel = controlador_carreteras.cruce_procedural_seleccionado.global_position - _pos_impacto_terreno
						_cruce_sel_snapshot_pendiente = true
						get_viewport().set_input_as_handled()
						return
					else:
						controlador_carreteras.deseleccionar_cruce_procedural()
			if _modo_camara_movil == "seleccionar":
				if (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _impacto_valido:
					controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
					get_viewport().set_input_as_handled()
					return
				if _categoria_activa == "trafico":
					_manejar_toque_en_modo_trafico()
				else:
					_seleccionar_cualquier_objeto_en_escena()
				get_viewport().set_input_as_handled()
				return
			elif _modo_camara_movil != "":
				_arrastrando_camara = true
				return
			var toco_elemento = _verificar_seleccion_en_click()
			if not toco_elemento and not _arrastrando_punto_carretera and not _arrastrando_objeto and not _arrastrando_esquina_parqueo:
				if (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _impacto_valido:
					controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
				# Solo permitir arrastrar cámara con 1 dedo si estamos en vías en espacio libre (salvo mejorar/rotonda)
				elif _categoria_activa == "vias":
					if is_instance_valid(controlador_carreteras.rotonda_seleccionada) and _impacto_valido and controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.0) == controlador_carreteras.rotonda_seleccionada:
						_arrastrando_rotonda_sel = true
						_offset_arrastre_rotonda_sel = controlador_carreteras.rotonda_seleccionada.global_position - _pos_impacto_terreno
						_rotonda_sel_snapshot_pendiente = true
					elif controlador_carreteras.modo_mejorar_via and _impacto_valido:
						if controlador_carreteras.mejorar_segmento_en_posicion(_pos_impacto_terreno, controlador_carreteras.tipo_via_actual):
							ui_editor.mostrar_notificacion("✓ Vía actualizada al tipo seleccionado")
						_ultima_pos_mejorar_via = _pos_impacto_terreno
					elif _subherramienta_activa == "rotonda" and _impacto_valido:
						_arrastrando_rotonda = true
						_rotonda_centro_arrastre = _pos_impacto_terreno
						controlador_carreteras.actualizar_preview_rotonda_radio(_rotonda_centro_arrastre, _rotonda_radio_arrastre, true)
					elif _subherramienta_activa in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"] and _impacto_valido:
						_arrastrando_cruce_preview = true
						_cruce_centro_arrastre = _pos_impacto_terreno
						controlador_carreteras.actualizar_preview_cruce(_cruce_centro_arrastre, _subherramienta_activa, true)
					elif _impacto_valido:
						_toque_via_pendiente = true
						_inicio_toque_via = event.position
						_camara_arrastrada_via = false
						controlador_carreteras.fijar_preview_en_posicion(_pos_impacto_terreno)
				elif _categoria_activa == "trafico" and _impacto_valido:
					_ejecutar_accion_colocar()
				elif _categoria_activa == "ciudad" and _impacto_valido and _subherramienta_activa != "zonificar":
					if controlador_objetos.modo_mover_objeto_libre and is_instance_valid(controlador_objetos.objeto_seleccionado):
						controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
					elif _subherramienta_activa == "auto_casas" or controlador_objetos.modo_demolicion:
						_ejecutar_accion_colocar()
					else:
						controlador_objetos.fijar_preview_pendiente(_pos_impacto_terreno)
				elif _categoria_activa == "terreno" and _subherramienta_activa == "lotes":
					_manejar_click_lote(event.position)
				elif _es_zona_roja_arboleda_activa() and _impacto_valido and not controlador_objetos.modo_demolicion:
					_pintando_zona_roja = true
					_snap_zona_roja_antes = controlador_objetos.serializar_zonas_rojas()
					if controlador_objetos.agregar_marca_zona_roja(_pos_impacto_terreno) and ui_editor:
						ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
				elif (_categoria_activa == "terreno" or _es_herramienta_follaje()) and _impacto_valido:
					controlador_terreno.comenzar_trazo(_pos_impacto_terreno)
			
	elif event is InputEventScreenDrag:
		if ui_editor and ui_editor.esta_sobre_interfaz(event.position):
			return
		_pos_puntero_pantalla = event.position
		if _modo_camara_movil != "" and _modo_camara_movil != "seleccionar" and _arrastrando_camara:
			var delta_cam: Vector2 = event.position - _pos_toque_pantalla_anterior
			_aplicar_gesto_camara_movil(delta_cam)
			_pos_toque_pantalla_anterior = event.position
			return
		_actualizar_raycast_terreno()
		if _arrastrando_objeto and is_instance_valid(_arrastrando_objeto):
			if event.position.distance_to(_pos_toque_pantalla_anterior) > 6.0 or _objeto_fue_arrastrado:
				_objeto_fue_arrastrado = true
				_aplicar_arrastre_objeto()
		elif _rotando_punto_carretera_lado != 0:
			var pos_rot_t := _pos_impacto_terreno
			var rp_rot_t := controlador_carreteras._obtener_rp_curvas_activo() if controlador_carreteras else null
			if camara_editor and is_instance_valid(rp_rot_t):
				var r_o := camara_editor.proyectar_rayo_origen(event.position)
				var r_d := camara_editor.proyectar_rayo_direccion(event.position).normalized()
				if absf(r_d.y) > 0.01:
					var t_pl := (rp_rot_t.global_position.y - r_o.y) / r_d.y
					if t_pl > 0.0:
						pos_rot_t = r_o + r_d * t_pl
			controlador_carreteras.rotar_punto_por_arrastre(_rotando_punto_carretera_lado, pos_rot_t, true)
		if controlador_aceras and controlador_aceras.esta_arrastrando_flecha():
			controlador_aceras.arrastrar_flecha(_pos_impacto_terreno)
		elif _arrastrando_punto_carretera and is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
			if event.position.distance_to(_pos_toque_pantalla_anterior) > 5.0 or _punto_carretera_fue_arrastrado:
				_punto_carretera_fue_arrastrado = true
				controlador_carreteras.mover_punto_carretera(controlador_carreteras.punto_carretera_seleccionado, _pos_impacto_terreno, true)
		elif _arrastrando_esquina_parqueo and controlador_estacionamientos and _impacto_valido:
			controlador_estacionamientos.mover_esquina(_esquina_parqueo_idx_est, _esquina_parqueo_idx_esq, _pos_impacto_terreno)
		elif _arrastrando_punto_concreto and controlador_concreto and _impacto_valido:
			controlador_concreto.mover_punto(_punto_concreto_idx_zona, _punto_concreto_idx_pto, _pos_impacto_terreno)
		elif _arrastrando_punto_gasolinera and controlador_gasolineras and _impacto_valido:
			controlador_gasolineras.mover_punto(_punto_gasolinera_idx_zona, _punto_gasolinera_idx_pto, _pos_impacto_terreno)
		elif (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _puntero_presionado and _impacto_valido:
			controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
		elif _arrastrando_rotonda_sel and _impacto_valido and controlador_carreteras:
			if _rotonda_sel_snapshot_pendiente:
				_guardar_snapshot_vias()
				_rotonda_sel_snapshot_pendiente = false
			controlador_carreteras.mover_rotonda_seleccionada(_pos_impacto_terreno + _offset_arrastre_rotonda_sel, false)
		elif _arrastrando_rotonda and _impacto_valido and controlador_carreteras:
			_rotonda_centro_arrastre = _pos_impacto_terreno
			controlador_carreteras.actualizar_preview_rotonda_radio(_rotonda_centro_arrastre, _rotonda_radio_arrastre, true)
		elif _arrastrando_cruce_sel and _impacto_valido and controlador_carreteras:
			if _cruce_sel_snapshot_pendiente:
				_guardar_snapshot_vias()
				_cruce_sel_snapshot_pendiente = false
			controlador_carreteras.mover_cruce_procedural_seleccionado(_pos_impacto_terreno + _offset_arrastre_cruce_sel)
		elif _arrastrando_cruce_preview and _impacto_valido and controlador_carreteras:
			_cruce_centro_arrastre = _pos_impacto_terreno
			controlador_carreteras.actualizar_preview_cruce(_cruce_centro_arrastre, _subherramienta_activa, true)
		elif _modo_camara_movil == "seleccionar":
			return
		elif _categoria_activa == "vias" and controlador_carreteras and controlador_carreteras.modo_mejorar_via and _puntero_presionado and _impacto_valido:
			if _pos_impacto_terreno.distance_squared_to(_ultima_pos_mejorar_via) > 4.0:
				_ultima_pos_mejorar_via = _pos_impacto_terreno
				controlador_carreteras.mejorar_segmento_en_posicion(_pos_impacto_terreno, controlador_carreteras.tipo_via_actual)
		elif (_categoria_activa == "terreno" or _es_herramienta_follaje()) and _puntero_presionado and _impacto_valido:
			controlador_terreno.aplicar_trazo(_pos_impacto_terreno, camara_editor.angulo_yaw)
		elif _categoria_activa == "ciudad" and _subherramienta_activa == "zonificar" and _puntero_presionado and _impacto_valido and controlador_zonificacion:
			controlador_zonificacion.pintar_en_posicion(_pos_impacto_terreno)
		elif _categoria_activa in ["ciudad", "vegetacion"] and controlador_objetos.modo_demolicion and _puntero_presionado and _impacto_valido:
			controlador_objetos.demoler_en_radio(_pos_impacto_terreno, 6.0)
		elif _pintando_zona_roja and _es_zona_roja_arboleda_activa() and _puntero_presionado and _impacto_valido:
			if controlador_objetos.agregar_marca_zona_roja(_pos_impacto_terreno) and ui_editor:
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		elif controlador_objetos and controlador_objetos.modo_mover_objeto_libre and is_instance_valid(controlador_objetos.objeto_seleccionado) and _puntero_presionado and _impacto_valido:
			controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
		elif _categoria_activa == "ciudad" and _puntero_presionado and _impacto_valido and not controlador_objetos.modo_demolicion and not (_subherramienta_activa in ["auto_casas", "zonificar"]) and not is_instance_valid(controlador_objetos.objeto_seleccionado):
			controlador_objetos.fijar_preview_pendiente(_pos_impacto_terreno)
		elif _arrastrando_camara:
			if _toque_via_pendiente and event.position.distance_squared_to(_inicio_toque_via) > 196.0:
				_camara_arrastrada_via = true
				_toque_via_pendiente = false
			var delta_drag = event.position - _pos_toque_pantalla_anterior
			camara_editor.panear_por_arrastre(delta_drag)
			_pos_toque_pantalla_anterior = event.position
		
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed:
				_finalizar_interaccion_puntero()
			elif not (ui_editor and ui_editor.esta_sobre_interfaz(event.position)):
				_puntero_presionado = true
				_pos_puntero_pantalla = event.position
				_pos_toque_pantalla_anterior = event.position
				_actualizar_raycast_terreno()
				# Prioridad máxima (PC y táctil): si toca la rotonda o cruce seleccionado, arrastrarlo; si toca fuera, deseleccionarlo
				if controlador_carreteras and is_instance_valid(controlador_carreteras.rotonda_seleccionada) and _impacto_valido:
					if controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.5) == controlador_carreteras.rotonda_seleccionada:
						_arrastrando_rotonda_sel = true
						_offset_arrastre_rotonda_sel = controlador_carreteras.rotonda_seleccionada.global_position - _pos_impacto_terreno
						_rotonda_sel_snapshot_pendiente = true
						get_viewport().set_input_as_handled()
						return
					else:
						controlador_carreteras.deseleccionar_rotonda()
				if controlador_carreteras and is_instance_valid(controlador_carreteras.cruce_procedural_seleccionado):
					var cam_cp_m := camara_editor.obtener_camara() if camara_editor else null
					var idx_prio_m: int = controlador_carreteras.buscar_label_prioridad_cruce_proc_en_pantalla(event.position, cam_cp_m)
					if idx_prio_m >= 0:
						_guardar_snapshot_vias()
						var nueva_prio_m := controlador_carreteras.ciclar_prioridad_ramal_cruce_proc(idx_prio_m)
						_marcar_cambios_sin_guardar()
						if ui_editor:
							var nom_pm := {"ninguno": "VÍA LIBRE", "pare": "PARE", "ceda": "CEDA EL PASO", "semaforo": "SEMÁFORO"}
							ui_editor.mostrar_notificacion("Ramal %d → %s" % [idx_prio_m + 1, str(nom_pm.get(nueva_prio_m, nueva_prio_m.to_upper()))])
						get_viewport().set_input_as_handled()
						return
					if _impacto_valido:
						if controlador_carreteras.buscar_cruce_procedural_cercano(_pos_impacto_terreno, 2.5) == controlador_carreteras.cruce_procedural_seleccionado:
							_arrastrando_cruce_sel = true
							_offset_arrastre_cruce_sel = controlador_carreteras.cruce_procedural_seleccionado.global_position - _pos_impacto_terreno
							_cruce_sel_snapshot_pendiente = true
							get_viewport().set_input_as_handled()
							return
						else:
							controlador_carreteras.deseleccionar_cruce_procedural()
				if _modo_camara_movil == "seleccionar":
					if (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _impacto_valido:
						controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
						get_viewport().set_input_as_handled()
						return
					if _categoria_activa == "trafico":
						_manejar_toque_en_modo_trafico()
					else:
						_seleccionar_cualquier_objeto_en_escena()
					get_viewport().set_input_as_handled()
					return
				elif _modo_camara_movil != "":
					_arrastrando_camara = true
					return
				var toco_elemento = _verificar_seleccion_en_click()
				if not toco_elemento and not _arrastrando_punto_carretera and not _arrastrando_objeto and not _arrastrando_esquina_parqueo:
					if (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _impacto_valido:
						controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
					# Solo permitir arrastrar cámara con clic izquierdo si estamos en vías en espacio libre (salvo mejorar/rotonda)
					elif _categoria_activa == "vias":
						if is_instance_valid(controlador_carreteras.rotonda_seleccionada) and _impacto_valido and controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.0) == controlador_carreteras.rotonda_seleccionada:
							_arrastrando_rotonda_sel = true
							_offset_arrastre_rotonda_sel = controlador_carreteras.rotonda_seleccionada.global_position - _pos_impacto_terreno
							_rotonda_sel_snapshot_pendiente = true
						elif controlador_carreteras.modo_mejorar_via and _impacto_valido:
							if controlador_carreteras.mejorar_segmento_en_posicion(_pos_impacto_terreno, controlador_carreteras.tipo_via_actual):
								ui_editor.mostrar_notificacion("✓ Vía actualizada al tipo seleccionado")
							_ultima_pos_mejorar_via = _pos_impacto_terreno
						elif _subherramienta_activa == "rotonda" and _impacto_valido:
							_arrastrando_rotonda = true
							_rotonda_centro_arrastre = _pos_impacto_terreno
							controlador_carreteras.actualizar_preview_rotonda_radio(_rotonda_centro_arrastre, _rotonda_radio_arrastre, true)
						elif _subherramienta_activa in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"] and _impacto_valido:
							_arrastrando_cruce_preview = true
							_cruce_centro_arrastre = _pos_impacto_terreno
							controlador_carreteras.actualizar_preview_cruce(_cruce_centro_arrastre, _subherramienta_activa, true)
						elif _impacto_valido:
							_toque_via_pendiente = true
							_inicio_toque_via = event.position
							_camara_arrastrada_via = false
							controlador_carreteras.fijar_preview_en_posicion(_pos_impacto_terreno)
					elif _categoria_activa == "ciudad" and _impacto_valido and _subherramienta_activa != "zonificar":
						if controlador_objetos.modo_mover_objeto_libre and is_instance_valid(controlador_objetos.objeto_seleccionado):
							controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
						elif _subherramienta_activa == "auto_casas" or controlador_objetos.modo_demolicion:
							_ejecutar_accion_colocar()
						else:
							controlador_objetos.fijar_preview_pendiente(_pos_impacto_terreno)
					elif _categoria_activa == "trafico" and _impacto_valido:
						_ejecutar_accion_colocar()
					elif _categoria_activa == "terreno" and _subherramienta_activa == "lotes":
						_manejar_click_lote(event.position)
					elif _es_zona_roja_arboleda_activa() and _impacto_valido and not controlador_objetos.modo_demolicion:
						_pintando_zona_roja = true
						_snap_zona_roja_antes = controlador_objetos.serializar_zonas_rojas()
						if controlador_objetos.agregar_marca_zona_roja(_pos_impacto_terreno) and ui_editor:
							ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
					elif (_categoria_activa == "terreno" or _es_herramienta_follaje()) and _impacto_valido:
						controlador_terreno.comenzar_trazo(_pos_impacto_terreno)
				
	elif event is InputEventMouseMotion:
		# Sistema híbrido PC/Móvil: solo interactuar o mover si el usuario tiene el puntero presionado (clic y arrastre)
		if not _puntero_presionado:
			return
		if ui_editor and ui_editor.esta_sobre_interfaz(event.position):
			return
		_pos_puntero_pantalla = event.position
		if _modo_camara_movil != "" and _modo_camara_movil != "seleccionar" and _arrastrando_camara:
			var delta_cam: Vector2 = event.position - _pos_toque_pantalla_anterior
			_aplicar_gesto_camara_movil(delta_cam)
			_pos_toque_pantalla_anterior = event.position
			return
		_actualizar_raycast_terreno()
		if _arrastrando_objeto and is_instance_valid(_arrastrando_objeto):
			if event.position.distance_to(_pos_toque_pantalla_anterior) > 6.0 or _objeto_fue_arrastrado:
				_objeto_fue_arrastrado = true
				_aplicar_arrastre_objeto()
		elif _rotando_punto_carretera_lado != 0:
			var pos_rot_t := _pos_impacto_terreno
			var rp_rot_t := controlador_carreteras._obtener_rp_curvas_activo() if controlador_carreteras else null
			if camara_editor and is_instance_valid(rp_rot_t):
				var r_o := camara_editor.proyectar_rayo_origen(event.position)
				var r_d := camara_editor.proyectar_rayo_direccion(event.position).normalized()
				if absf(r_d.y) > 0.01:
					var t_pl := (rp_rot_t.global_position.y - r_o.y) / r_d.y
					if t_pl > 0.0:
						pos_rot_t = r_o + r_d * t_pl
			controlador_carreteras.rotar_punto_por_arrastre(_rotando_punto_carretera_lado, pos_rot_t, true)
		if controlador_aceras and controlador_aceras.esta_arrastrando_flecha():
			controlador_aceras.arrastrar_flecha(_pos_impacto_terreno)
		elif _arrastrando_punto_carretera and is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
			if event.position.distance_to(_pos_toque_pantalla_anterior) > 5.0 or _punto_carretera_fue_arrastrado:
				_punto_carretera_fue_arrastrado = true
				controlador_carreteras.mover_punto_carretera(controlador_carreteras.punto_carretera_seleccionado, _pos_impacto_terreno, true)
		elif _arrastrando_esquina_parqueo and controlador_estacionamientos and _impacto_valido:
			controlador_estacionamientos.mover_esquina(_esquina_parqueo_idx_est, _esquina_parqueo_idx_esq, _pos_impacto_terreno)
		elif _arrastrando_punto_concreto and controlador_concreto and _impacto_valido:
			controlador_concreto.mover_punto(_punto_concreto_idx_zona, _punto_concreto_idx_pto, _pos_impacto_terreno)
		elif _arrastrando_punto_gasolinera and controlador_gasolineras and _impacto_valido:
			controlador_gasolineras.mover_punto(_punto_gasolinera_idx_zona, _punto_gasolinera_idx_pto, _pos_impacto_terreno)
		elif (_modo_mover_objeto or (controlador_objetos and controlador_objetos.modo_mover_objeto_libre)) and controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado) and _puntero_presionado and _impacto_valido:
			controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
		elif _arrastrando_rotonda_sel and _impacto_valido and controlador_carreteras:
			if _rotonda_sel_snapshot_pendiente:
				_guardar_snapshot_vias()
				_rotonda_sel_snapshot_pendiente = false
			controlador_carreteras.mover_rotonda_seleccionada(_pos_impacto_terreno + _offset_arrastre_rotonda_sel, false)
		elif _arrastrando_rotonda and _impacto_valido and controlador_carreteras:
			_rotonda_centro_arrastre = _pos_impacto_terreno
			controlador_carreteras.actualizar_preview_rotonda_radio(_rotonda_centro_arrastre, _rotonda_radio_arrastre, true)
		elif _arrastrando_cruce_sel and _impacto_valido and controlador_carreteras:
			if _cruce_sel_snapshot_pendiente:
				_guardar_snapshot_vias()
				_cruce_sel_snapshot_pendiente = false
			controlador_carreteras.mover_cruce_procedural_seleccionado(_pos_impacto_terreno + _offset_arrastre_cruce_sel)
		elif _arrastrando_cruce_preview and _impacto_valido and controlador_carreteras:
			_cruce_centro_arrastre = _pos_impacto_terreno
			controlador_carreteras.actualizar_preview_cruce(_cruce_centro_arrastre, _subherramienta_activa, true)
		elif _modo_camara_movil == "seleccionar":
			return
		elif _categoria_activa == "vias" and controlador_carreteras and controlador_carreteras.modo_mejorar_via and _impacto_valido:
			if _pos_impacto_terreno.distance_squared_to(_ultima_pos_mejorar_via) > 4.0:
				_ultima_pos_mejorar_via = _pos_impacto_terreno
				controlador_carreteras.mejorar_segmento_en_posicion(_pos_impacto_terreno, controlador_carreteras.tipo_via_actual)
		elif (_categoria_activa == "terreno" or _es_herramienta_follaje()) and _impacto_valido:
			controlador_terreno.aplicar_trazo(_pos_impacto_terreno, camara_editor.angulo_yaw)
		elif _categoria_activa == "ciudad" and _subherramienta_activa == "zonificar" and _impacto_valido and controlador_zonificacion:
			controlador_zonificacion.pintar_en_posicion(_pos_impacto_terreno)
		elif _categoria_activa in ["ciudad", "vegetacion"] and controlador_objetos.modo_demolicion and _impacto_valido:
			controlador_objetos.demoler_en_radio(_pos_impacto_terreno, 6.0)
		elif _pintando_zona_roja and _es_zona_roja_arboleda_activa() and _impacto_valido:
			if controlador_objetos.agregar_marca_zona_roja(_pos_impacto_terreno) and ui_editor:
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		elif controlador_objetos and controlador_objetos.modo_mover_objeto_libre and is_instance_valid(controlador_objetos.objeto_seleccionado) and _impacto_valido:
			controlador_objetos.mover_objeto(controlador_objetos.objeto_seleccionado, _pos_impacto_terreno)
		elif _categoria_activa == "ciudad" and _impacto_valido and not controlador_objetos.modo_demolicion and not (_subherramienta_activa in ["auto_casas", "zonificar"]) and not is_instance_valid(controlador_objetos.objeto_seleccionado):
			controlador_objetos.fijar_preview_pendiente(_pos_impacto_terreno)
		elif _arrastrando_camara:
			if _toque_via_pendiente and event.position.distance_squared_to(_inicio_toque_via) > 196.0:
				_camara_arrastrada_via = true
				_toque_via_pendiente = false
			var delta_drag = event.position - _pos_toque_pantalla_anterior
			camara_editor.panear_por_arrastre(delta_drag)
			_pos_toque_pantalla_anterior = event.position

func _manejar_click_lote(pos_pantalla: Vector2) -> void:
	if not camara_editor or not controlador_terreno:
		return
	var orig_l: Vector3 = camara_editor.proyectar_rayo_origen(pos_pantalla)
	var dir_l: Vector3 = camara_editor.proyectar_rayo_direccion(pos_pantalla)
	var hit_l = Plane(Vector3.UP, 0.0).intersects_ray(orig_l, dir_l)
	if hit_l != null:
		var res_l: Dictionary = controlador_terreno.intentar_agregar_lote_en(hit_l)
		if bool(res_l.get("ok", false)):
			_marcar_cambios_sin_guardar()
			var c_l: Vector2i = res_l.get("coord", Vector2i.ZERO)
			if ui_editor:
				ui_editor.mostrar_notificacion("＋ Lote de terreno añadido (%d, %d)" % [c_l.x, c_l.y])

func _aplicar_gesto_camara_movil(delta_drag: Vector2) -> void:
	if not camara_editor:
		return
	match _modo_camara_movil:
		"mover":
			camara_editor.panear_por_arrastre(delta_drag)
		"orbitar":
			camara_editor.rotar_orbita(delta_drag.x * 0.32)
			camara_editor.inclinar_pitch(-delta_drag.y * 0.25)
		"zoom":
			var factor: float = clampf(1.0 + delta_drag.y * 0.005, 0.85, 1.18)
			camara_editor.zoom(factor)

func _iniciar_arrastre_objeto(obj: Node3D, eje: Vector3) -> void:
	_arrastrando_objeto = obj
	_objeto_fue_arrastrado = false
	_eje_arrastre_objeto = eje
	_pos_inicio_arrastre_eje = obj.global_position
	_pos_terreno_inicio_arrastre = _pos_impacto_terreno
	if absf(eje.y) > 0.5 and camara_editor and camara_editor.obtener_camara():
		var cam_fwd: Vector3 = -camara_editor.obtener_camara().global_transform.basis.z
		var n_vert := Vector3(cam_fwd.x, 0.0, cam_fwd.z)
		if n_vert.length_squared() < 0.001:
			n_vert = Vector3.FORWARD
		_plano_arrastre_objeto = Plane(n_vert.normalized(), obj.global_position)
	else:
		_plano_arrastre_objeto = Plane(Vector3.UP, obj.global_position.y)
	var orig := camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var dir := camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla)
	var hit = _plano_arrastre_objeto.intersects_ray(orig, dir)
	if hit != null:
		_hit_inicio_arrastre = hit
		_offset_arrastre_libre = obj.global_position - hit
	else:
		_hit_inicio_arrastre = obj.global_position
		_offset_arrastre_libre = Vector3.ZERO

func _finalizar_interaccion_puntero() -> void:
	var estaba_editando := _puntero_presionado or _pintando_zona_roja or _arrastrando_objeto != null or _arrastrando_punto_carretera or _arrastrando_esquina_parqueo or _arrastrando_punto_concreto or _arrastrando_punto_gasolinera or _arrastrando_rotonda or _arrastrando_rotonda_sel or _arrastrando_cruce_preview or _arrastrando_cruce_sel
	_puntero_presionado = false
	_arrastrando_camara = false
	if _pintando_zona_roja:
		_pintando_zona_roja = false
		if controlador_objetos:
			var snap_despues: Array = controlador_objetos.serializar_zonas_rojas()
			_registrar_diff_categoria("Marcar zona roja de arboleda", "zonas_rojas_arboleda", _snap_zona_roja_antes, snap_despues)
			if ui_editor:
				ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		_snap_zona_roja_antes = []
	if _toque_via_pendiente:
		var ejecutar_tap := not _camara_arrastrada_via and _impacto_valido and _categoria_activa == "vias"
		_toque_via_pendiente = false
		_camara_arrastrada_via = false
		if ejecutar_tap and controlador_carreteras:
			if _subherramienta_activa in ["equipamiento_vias", "modificar_vias", "dividir", "demoler", "reductor_velocidad"] or controlador_objetos.modo_demolicion:
				if not (_subherramienta_activa in ["demoler", "reductor_velocidad"]):
					controlador_carreteras.actualizar_cursor_via(_pos_impacto_terreno, true)
				_ejecutar_accion_colocar()
			else:
				# Fijar o mover el punto de previsualización; se confirma con el botón "Colocar Punto de Vía"
				controlador_carreteras.fijar_preview_en_posicion(_pos_impacto_terreno)
				if ui_editor:
					ui_editor.mostrar_boton_conectar_via(false)
	if _arrastrando_rotonda_sel and controlador_carreteras:
		_arrastrando_rotonda_sel = false
		_rotonda_sel_snapshot_pendiente = false
		if _impacto_valido:
			controlador_carreteras.mover_rotonda_seleccionada(_pos_impacto_terreno + _offset_arrastre_rotonda_sel, true)
		else:
			controlador_carreteras.mover_rotonda_seleccionada(controlador_carreteras.rotonda_seleccionada.global_position, true)
		_marcar_cambios_sin_guardar()
	if _arrastrando_rotonda and controlador_carreteras:
		_arrastrando_rotonda = false
		# Mantener la vista previa fijada donde soltó el dedo/ratón; se confirma con '+ ROTONDA'
		controlador_carreteras.actualizar_preview_rotonda_radio(_rotonda_centro_arrastre, _rotonda_radio_arrastre, true)
		ui_editor.mostrar_notificacion("Rotonda lista. Pulsa '+ ROTONDA' para colocarla aquí.")
	if _arrastrando_cruce_sel and controlador_carreteras:
		_arrastrando_cruce_sel = false
		_cruce_sel_snapshot_pendiente = false
		if _impacto_valido:
			controlador_carreteras.mover_cruce_procedural_seleccionado(_pos_impacto_terreno + _offset_arrastre_cruce_sel)
		_marcar_cambios_sin_guardar()
	if _arrastrando_cruce_preview and controlador_carreteras:
		_arrastrando_cruce_preview = false
		# Mantener la vista previa fijada donde soltó el dedo/ratón; se confirma con '+ CRUCE'
		controlador_carreteras.actualizar_preview_cruce(_cruce_centro_arrastre, _subherramienta_activa, true)
		ui_editor.mostrar_notificacion("Cruce listo. Pulsa '+ CRUCE' para colocarlo aquí.")
	controlador_terreno.finalizar_trazo()
	if estaba_editando and _categoria_activa == "terreno" and controlador_carreteras and not controlador_carreteras._puntos_creados.is_empty():
		if controlador_equipamiento:
			controlador_equipamiento.actualizar_puentes_y_tuneles_automaticos()
		controlador_carreteras.sincronizar_huecos_colision_tuneles()
	if _categoria_activa == "ciudad" and _subherramienta_activa == "zonificar" and controlador_zonificacion:
		var n_auto_z := controlador_zonificacion.finalizar_pintura()
		if n_auto_z > 0:
			_marcar_cambios_sin_guardar()
			ui_editor.mostrar_notificacion("🏠 %d casas construidas en los cuadros pintados" % n_auto_z)
	if controlador_objetos and controlador_objetos.modo_mover_objeto_libre and _arrastrando_objeto:
		_marcar_cambios_sin_guardar()
	if _arrastrando_objeto:
		if _objeto_fue_arrastrado and is_instance_valid(_arrastrando_objeto):
			var obj_mov := _arrastrando_objeto
			var pos_ini := _pos_inicio_arrastre_eje
			_aplicar_arrastre_objeto()
			var pos_fin := obj_mov.global_position
			if pos_ini.distance_to(pos_fin) > 0.05:
				_marcar_cambios_sin_guardar()
				_undo_redo.create_action("Mover objeto")
				_undo_redo.add_do_method(func():
					if is_instance_valid(obj_mov):
						obj_mov.global_position = pos_fin
				)
				_undo_redo.add_undo_method(func():
					if is_instance_valid(obj_mov):
						obj_mov.global_position = pos_ini
				)
				_undo_redo.commit_action(false)
				if colab_manager and colab_manager.sesion_activa:
					colab_manager.notificar_cambio_categoria("objetos", "Movió objeto")
			ui_editor.actualizar_datos_panel_objeto(controlador_objetos.obtener_datos_objeto_seleccionado())
			ui_editor.mostrar_notificacion("✓ Objeto reposicionado")
		_arrastrando_objeto = null
		_objeto_fue_arrastrado = false
		_eje_arrastre_objeto = Vector3.ZERO
	if controlador_aceras and controlador_aceras.esta_arrastrando_flecha():
		controlador_aceras.terminar_arrastre_flecha()
	if _rotando_punto_carretera_lado != 0:
		controlador_carreteras.rotar_punto_por_arrastre(_rotando_punto_carretera_lado, _pos_impacto_terreno, false)
		_rotando_punto_carretera_lado = 0
		_confirmar_snapshot_vias_undo(_snap_vias_arrastre)
		_snap_vias_arrastre = {}
		_marcar_cambios_sin_guardar()
	if _arrastrando_punto_carretera:
		_arrastrando_punto_carretera = false
		if _punto_carretera_fue_arrastrado and is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
			controlador_carreteras.mover_punto_carretera(controlador_carreteras.punto_carretera_seleccionado, _pos_impacto_terreno, false)
			_confirmar_snapshot_vias_undo(_snap_vias_arrastre)
			_marcar_cambios_sin_guardar()
			ui_editor.actualizar_datos_panel_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
			ui_editor.mostrar_notificacion("✓ Carretera actualizada")
		_snap_vias_arrastre = {}
		_punto_carretera_fue_arrastrado = false
	if _arrastrando_esquina_parqueo:
		if controlador_estacionamientos and _esquina_parqueo_idx_est >= 0 and _esquina_parqueo_idx_esq != 4:
			controlador_estacionamientos.adaptar_terreno_estacionamiento(_esquina_parqueo_idx_est)
			_marcar_cambios_sin_guardar()
		_arrastrando_esquina_parqueo = false
		_esquina_parqueo_idx_est = -1
		_esquina_parqueo_idx_esq = -1
	if _arrastrando_punto_concreto:
		if controlador_concreto and _punto_concreto_idx_zona >= 0:
			controlador_concreto.adaptar_terreno_zona(_punto_concreto_idx_zona)
			_marcar_cambios_sin_guardar()
		_arrastrando_punto_concreto = false
		_punto_concreto_idx_zona = -1
		_punto_concreto_idx_pto = -1
	if _arrastrando_punto_gasolinera:
		if controlador_gasolineras and _punto_gasolinera_idx_zona >= 0 and not (_punto_gasolinera_idx_pto in [-2, -3]):
			controlador_gasolineras.adaptar_terreno_gasolinera(_punto_gasolinera_idx_zona)
			controlador_gasolineras.finalizar_arrastre_punto(_punto_gasolinera_idx_zona)
			_marcar_cambios_sin_guardar()
		_arrastrando_punto_gasolinera = false
		_punto_gasolinera_idx_zona = -1
		_punto_gasolinera_idx_pto = -1
	if estaba_editando and colab_manager and colab_manager.sesion_activa:
		var cat_sync := _categoria_activa
		match _categoria_activa:
			"ciudad", "vegetacion": cat_sync = "objetos"
			"parqueo": cat_sync = "estacionamientos"
			"concreto": cat_sync = "zonas_concreto"
			"gasolinera": cat_sync = "gasolineras"
			"agua": cat_sync = "cuerpos_agua"
		colab_manager.notificar_cambio_categoria(cat_sync, "Editó " + _categoria_activa)

func _aplicar_arrastre_objeto() -> void:
	if not is_instance_valid(_arrastrando_objeto):
		return
	var orig := camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var dir := camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla)
	var hit_actual = _plano_arrastre_objeto.intersects_ray(orig, dir)
	if hit_actual == null:
		return
	if _eje_arrastre_objeto != Vector3.ZERO:
		var pos_objetivo: Vector3 = _pos_inicio_arrastre_eje + (hit_actual - _hit_inicio_arrastre)
		controlador_objetos.mover_objeto_en_eje(_arrastrando_objeto, _pos_inicio_arrastre_eje, _eje_arrastre_objeto, pos_objetivo)
	else:
		controlador_objetos.mover_objeto(_arrastrando_objeto, hit_actual + _offset_arrastre_libre)

func _actualizar_raycast_terreno() -> void:
	var orig = camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var dir = camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla)
	var res = controlador_terreno.raycast_terreno(orig, dir)
	_impacto_valido = res["impacto"]
	if _impacto_valido:
		_pos_impacto_terreno = res["posicion"]
	_actualizar_visibilidad_cursores()
	if ui_editor:
		ui_editor.actualizar_posicion_cursor(_pos_impacto_terreno, _impacto_valido)
		if _categoria_activa == "vias":
			var hay_snap = (controlador_carreteras.punto_snap_detectado != null and controlador_carreteras.punto_snap_detectado != controlador_carreteras._ultimo_road_point)
			var origen_fijado = (controlador_carreteras._punto_origen_conexion != null)
			var cruce_cercano = null
			if controlador_carreteras._ultimo_road_point == null and not controlador_carreteras.modo_conectar_activo and not (_subherramienta_activa in ["cruce_4", "cruce_t"]):
				cruce_cercano = controlador_carreteras.buscar_cruce_cercano(_pos_impacto_terreno, 10.0)
			var pt_cercano = null
			if not controlador_carreteras.modo_conectar_activo and not (_subherramienta_activa in ["cruce_4", "cruce_t"]):
				pt_cercano = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 6.0)
			var tiene_pt_sel = (controlador_carreteras.punto_carretera_seleccionado != null)
			ui_editor.actualizar_estado_boton_colocar("vias", _subherramienta_activa, false, hay_snap, origen_fijado, cruce_cercano != null, pt_cercano != null, tiene_pt_sel)

func _buscar_punto_via_bajo_puntero() -> RoadPoint:
	if _impacto_valido:
		var rp_terreno = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 7.5)
		if rp_terreno != null:
			return rp_terreno
	if not controlador_carreteras.road_container or not is_instance_valid(controlador_carreteras.road_container):
		return null
	var orig: Vector3 = camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var dir: Vector3 = camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla).normalized()
	var mejor_rp: RoadPoint = null
	var mejor_dist: float = 4.0
	for rp in controlador_carreteras.road_container.get_roadpoints():
		if not (rp is RoadPoint) or not is_instance_valid(rp):
			continue
		var v: Vector3 = rp.global_position - orig
		var t: float = v.dot(dir)
		if t < 0.0:
			continue
		var proj: Vector3 = orig + dir * t
		var d: float = proj.distance_to(rp.global_position)
		if d < mejor_dist:
			mejor_dist = d
			mejor_rp = rp
	return mejor_rp

func _manejar_toque_en_modo_trafico() -> void:
	if not controlador_trafico or not camara_editor:
		return
	var ray_orig := camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var ray_dir := camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla).normalized()
	var res_tr: Dictionary = controlador_trafico.manejar_toque_trafico_rayo(ray_orig, ray_dir, _pos_impacto_terreno)
	if bool(res_tr.get("ok", false)):
		_marcar_cambios_sin_guardar()
	if res_tr.has("mensaje"):
		ui_editor.mostrar_notificacion(str(res_tr["mensaje"]))

func _procesar_accion_boton_objeto_3d() -> bool:
	if not controlador_objetos or not camara_editor:
		return false
	var accion := controlador_objetos.procesar_clic_botones_3d(_pos_puntero_pantalla, camara_editor.obtener_camara())
	if accion.is_empty():
		return false
	match accion:
		"aceptar":
			var pos_col := controlador_objetos.pos_preview_pendiente
			if controlador_objetos.preview_superpuesta or controlador_objetos.hay_superposicion_en_posicion(pos_col, controlador_objetos._preview_fantasma):
				ui_editor.mostrar_notificacion("⚠ No se puede colocar aquí: se superpone con otro elemento.")
				return true
			controlador_objetos.limpiar_preview_pendiente()
			var obj = controlador_objetos.colocar_objeto(pos_col)
			if obj:
				UIEditorHelpers.registrar_objeto_reciente(str(controlador_objetos.id_objeto_seleccionado))
				_registrar_objeto_colocado_undo(obj, "Colocar objeto")
				ui_editor.mostrar_notificacion("✓ Construcción colocada")
		"cancelar":
			controlador_objetos.limpiar_preview_pendiente()
			ui_editor.mostrar_notificacion("Colocación cancelada.")
		"reemplazar":
			if controlador_objetos.reemplazar_objeto_seleccionado_automatico():
				_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion("↻ Casa reemplazada automáticamente")
		"demoler":
			var antes_dem = _capturar_estado_categoria("objetos")
			if controlador_objetos.eliminar_objeto_seleccionado():
				_registrar_diff_categoria("Demoler construcción", "objetos", antes_dem, _capturar_estado_categoria("objetos"))
				ui_editor.mostrar_notificacion("🗑 Construcción demolida")
		"mover":
			controlador_objetos.modo_mover_objeto_libre = not controlador_objetos.modo_mover_objeto_libre
			controlador_objetos.establecer_visibilidad_gizmo_flechas(controlador_objetos.modo_mover_objeto_libre)
			if controlador_objetos.modo_mover_objeto_libre:
				ui_editor.mostrar_notificacion("✥ Mover activado: arrastra sobre el mapa o usa las flechas (pulsa Mover otra vez para fijar)")
			else:
				_marcar_cambios_sin_guardar()
				ui_editor.mostrar_notificacion("✓ Posición fijada")
	return true

func _seleccionar_cualquier_objeto_en_escena() -> bool:
	if _procesar_accion_boton_objeto_3d():
		return true
	if not camara_editor:
		return false
	var ray_orig := camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
	var ray_dir := camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla).normalized()
	var pos_ref: Vector3 = _pos_impacto_terreno if _impacto_valido else (ray_orig + ray_dir * 35.0)

	# 0. Gizmo del objeto o punto de vía ya seleccionado (solo si el modo mover está activo)
	if controlador_objetos and controlador_objetos.modo_mover_objeto_libre and is_instance_valid(controlador_objetos.objeto_seleccionado):
		var eje_flecha := controlador_objetos.detectar_flecha_gizmo_por_rayo(ray_orig, ray_dir)
		if eje_flecha != Vector3.ZERO:
			_iniciar_arrastre_objeto(controlador_objetos.objeto_seleccionado, eje_flecha)
			return true

	if controlador_carreteras:
		if _categoria_activa == "vias" and _subherramienta_activa == "demoler" and camara_editor:
			var res_btn_dem := controlador_carreteras.procesar_clic_boton_demoler_3d(_pos_puntero_pantalla, camara_editor.obtener_camara())
			if bool(res_btn_dem.get("consumido", false)):
				_guardar_snapshot_vias()
				var res_conf := controlador_carreteras.confirmar_demolicion_tramo()
				if bool(res_conf.get("ok", false)):
					_marcar_cambios_sin_guardar()
					ui_editor.mostrar_notificacion("🗑 " + str(res_conf.get("mensaje", "Tramo demolido.")))
				else:
					ui_editor.mostrar_notificacion(str(res_conf.get("mensaje", "No se pudo demoler el tramo.")))
				return true
		var res_tr := controlador_carreteras.procesar_clic_etiqueta_transicion_por_rayo(ray_orig, ray_dir)
		if bool(res_tr.get("consumido", false)):
			if not str(res_tr.get("mensaje", "")).is_empty():
				ui_editor.mostrar_notificacion(str(res_tr["mensaje"]))
			if bool(res_tr.get("cambio", false)):
				_marcar_cambios_sin_guardar()
			return true
		var lado_rot_sel := controlador_carreteras.detectar_manejador_rotacion_punto_por_rayo(ray_orig, ray_dir)
		if lado_rot_sel != 0:
			_snap_vias_arrastre = _capturar_snap_vias_dict()
			_rotando_punto_carretera_lado = lado_rot_sel
			return true

	# 1. Raycast físico 3D directo sobre cualquier colisionador de escena (edificios, talleres, casas, árboles, vías)
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space:
		var q := PhysicsRayQueryParameters3D.create(ray_orig, ray_orig + ray_dir * 900.0)
		var res := space.intersect_ray(q)
		if res and res.has("collider"):
			var hit_pos: Vector3 = res["position"]
			var cur: Node = res["collider"] as Node
			while is_instance_valid(cur) and cur != self:
				if controlador_objetos and cur in controlador_objetos._objetos_en_escena:
					if cur == controlador_objetos.objeto_seleccionado:
						if controlador_objetos.modo_mover_objeto_libre:
							_iniciar_arrastre_objeto(controlador_objetos.objeto_seleccionado, Vector3.ZERO)
						return true
					var datos_f = controlador_objetos.seleccionar_objeto_en_escena(cur as Node3D)
					ui_editor.mostrar_panel_edicion_objeto(datos_f)
					ui_editor.mostrar_notificacion("%s seleccionado (pulsa Listo al terminar)" % datos_f.get("nombre", "Objeto"))
					_arrastrando_objeto = null
					_eje_arrastre_objeto = Vector3.ZERO
					return true
				if controlador_carreteras and ("start_point" in cur and "end_point" in cur):
					var seg: Node = cur
					var sp: Node3D = seg.get("start_point") as Node3D
					var ep: Node3D = seg.get("end_point") as Node3D
					var rp_sel: Node3D = null
					if is_instance_valid(sp) and is_instance_valid(ep):
						rp_sel = sp if hit_pos.distance_to(sp.global_position) <= hit_pos.distance_to(ep.global_position) else ep
					elif is_instance_valid(sp):
						rp_sel = sp
					elif is_instance_valid(ep):
						rp_sel = ep
					if is_instance_valid(rp_sel):
						controlador_carreteras.seleccionar_punto_carretera(rp_sel)
						_arrastrando_punto_carretera = true
						_punto_carretera_fue_arrastrado = false
						ui_editor.mostrar_panel_edicion_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
						ui_editor.mostrar_notificacion("Punto de vía seleccionado.")
						return true
				cur = cur.get_parent()

	# 2. Objetos 3D por AABB / MultiMesh (árboles de bosque, props sin colisionador)
	if controlador_objetos:
		var obj_cercano = controlador_objetos.buscar_objeto_por_rayo(ray_orig, ray_dir, pos_ref, 7.5)
		if obj_cercano != null:
			if obj_cercano == controlador_objetos.objeto_seleccionado:
				if controlador_objetos.modo_mover_objeto_libre:
					_iniciar_arrastre_objeto(controlador_objetos.objeto_seleccionado, Vector3.ZERO)
				return true
			var datos = controlador_objetos.seleccionar_objeto_en_escena(obj_cercano)
			ui_editor.mostrar_panel_edicion_objeto(datos)
			ui_editor.mostrar_notificacion("%s seleccionado (pulsa Listo al terminar)" % datos.get("nombre", "Objeto"))
			_arrastrando_objeto = null
			_eje_arrastre_objeto = Vector3.ZERO
			return true

	# 3. Estacionamientos (esquinas y lotes)
	if controlador_estacionamientos:
		var res_esq := controlador_estacionamientos.buscar_esquina_por_rayo(ray_orig, ray_dir)
		if res_esq.get("encontrado", false):
			if _categoria_activa != "parqueo" and ui_editor:
				ui_editor.seleccionar_categoria("parqueo")
				ui_editor._seleccionar_subherramienta("parqueo_editar")
			_esquina_parqueo_idx_est = int(res_esq["idx_est"])
			_esquina_parqueo_idx_esq = int(res_esq["idx_esq"])
			_arrastrando_esquina_parqueo = true
			controlador_estacionamientos.seleccionar_esquina(_esquina_parqueo_idx_est, _esquina_parqueo_idx_esq)
			return true
		if _impacto_valido:
			var idx_p := controlador_estacionamientos.buscar_estacionamiento_por_posicion(_pos_impacto_terreno)
			if idx_p >= 0:
				if _categoria_activa != "parqueo" and ui_editor:
					ui_editor.seleccionar_categoria("parqueo")
					ui_editor._seleccionar_subherramienta("parqueo_editar")
				controlador_estacionamientos.seleccionar_estacionamiento(idx_p)
				ui_editor.mostrar_notificacion("Estacionamiento #%d seleccionado." % (idx_p + 1))
				return true

	# 4. Zonas de concreto
	if controlador_concreto:
		var res_pto := controlador_concreto.buscar_punto_por_rayo(ray_orig, ray_dir)
		if res_pto.get("encontrado", false):
			if _categoria_activa != "concreto" and ui_editor:
				ui_editor.seleccionar_categoria("concreto")
				ui_editor._seleccionar_subherramienta("concreto_editar")
			_punto_concreto_idx_zona = int(res_pto["idx_zona"])
			_punto_concreto_idx_pto = int(res_pto["idx_pto"])
			_arrastrando_punto_concreto = true
			controlador_concreto.seleccionar_punto(_punto_concreto_idx_zona, _punto_concreto_idx_pto)
			return true
		if _impacto_valido:
			var idx_z := controlador_concreto.buscar_zona_por_posicion(_pos_impacto_terreno)
			if idx_z >= 0:
				if _categoria_activa != "concreto" and ui_editor:
					ui_editor.seleccionar_categoria("concreto")
					ui_editor._seleccionar_subherramienta("concreto_editar")
				controlador_concreto.seleccionar_zona(idx_z)
				ui_editor.mostrar_notificacion("Zona de concreto #%d seleccionada." % (idx_z + 1))
				return true

	# 4a. Rotondas y cruces procedurales
	if controlador_carreteras and _impacto_valido:
		var rot_sel := controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.5)
		if rot_sel != null:
			if controlador_objetos:
				controlador_objetos.deseleccionar_objeto()
			controlador_carreteras.seleccionar_rotonda(rot_sel)
			ui_editor.mostrar_notificacion("Rotonda seleccionada. Arrástrala o edítala abajo.")
			return true
		var cp_sel := controlador_carreteras.buscar_cruce_procedural_cercano(_pos_impacto_terreno, 2.5)
		if cp_sel != null:
			if controlador_objetos:
				controlador_objetos.deseleccionar_objeto()
			controlador_carreteras.seleccionar_cruce_procedural(cp_sel)
			ui_editor.mostrar_notificacion("Cruce seleccionado. Edita Ramales, Control o Estilo abajo.")
			return true

	# 4b. Gasolineras procedurales
	if controlador_gasolineras:
		var res_ptg := controlador_gasolineras.buscar_punto_por_rayo(ray_orig, ray_dir)
		if res_ptg.get("encontrado", false):
			if _categoria_activa != "gasolinera" and ui_editor:
				ui_editor.seleccionar_categoria("gasolinera")
				ui_editor._seleccionar_subherramienta("gasolinera_editar")
			_punto_gasolinera_idx_zona = int(res_ptg["idx_zona"])
			_punto_gasolinera_idx_pto = int(res_ptg["idx_pto"])
			_arrastrando_punto_gasolinera = true
			controlador_gasolineras.seleccionar_punto(_punto_gasolinera_idx_zona, _punto_gasolinera_idx_pto)
			return true
		if _impacto_valido:
			var idx_g := controlador_gasolineras.buscar_gasolinera_por_posicion(_pos_impacto_terreno)
			if idx_g >= 0:
				if _categoria_activa != "gasolinera" and ui_editor:
					ui_editor.seleccionar_categoria("gasolinera")
					ui_editor._seleccionar_subherramienta("gasolinera_editar")
				controlador_gasolineras.seleccionar_gasolinera(idx_g)
				ui_editor.mostrar_notificacion("Gasolinera #%d seleccionada." % (idx_g + 1))
				return true

	# 5. Vías (herramienta activa de cruce, cruces, puntos de carretera y tramos)
	if _seleccionar_vias_en_posicion_actual():
		return true

	# Si tocó espacio vacío y había algo seleccionado, deseleccionar limpiamente
	if controlador_objetos and is_instance_valid(controlador_objetos.objeto_seleccionado):
		controlador_objetos.deseleccionar_objeto()
		ui_editor.ocultar_panel_edicion_objeto()
	if controlador_carreteras and is_instance_valid(controlador_carreteras.cruce_seleccionado):
		controlador_carreteras.deseleccionar_cruce()
		ui_editor.ocultar_panel_edicion_cruce()
	return false

func _manejar_herramienta_cruce_activa() -> bool:
	if not controlador_carreteras or not is_instance_valid(controlador_carreteras.cruce_seleccionado):
		return false
	var res_h := controlador_carreteras.procesar_clic_herramienta_cruce(_pos_impacto_terreno)
	if bool(res_h.get("consumido", false)):
		if not str(res_h.get("mensaje", "")).is_empty():
			ui_editor.mostrar_notificacion(str(res_h["mensaje"]))
		if bool(res_h.get("cambio", false)):
			_marcar_cambios_sin_guardar()
		return true
	if controlador_carreteras.modo_edicion_cruce != "general":
		var r_keep := maxf(controlador_carreteras._calcular_radio_cruce(controlador_carreteras.cruce_seleccionado) + 12.0, 26.0)
		if _pos_impacto_terreno.distance_to(controlador_carreteras.cruce_seleccionado.global_position) <= r_keep:
			return true
	return false

func _intentar_seleccionar_cruce_en_pos(solo_si_mas_cercano_que_punto: bool = true) -> bool:
	if not controlador_carreteras or not _impacto_valido:
		return false
	var inter_cercana := controlador_carreteras.buscar_cruce_cercano(_pos_impacto_terreno, 14.0)
	if inter_cercana == null:
		return false
	if solo_si_mas_cercano_que_punto:
		var dist_inter := Vector2(_pos_impacto_terreno.x - inter_cercana.global_position.x, _pos_impacto_terreno.z - inter_cercana.global_position.z).length()
		var r_cruce := maxf(controlador_carreteras._calcular_radio_cruce(inter_cercana), 10.0)
		var rp_cerc := controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 6.0)
		if rp_cerc != null and dist_inter > r_cruce * 0.92 and not (rp_cerc in inter_cercana.edge_points and inter_cercana != controlador_carreteras.cruce_seleccionado):
			return false
	controlador_carreteras.seleccionar_cruce(inter_cercana)
	var datos := controlador_carreteras.obtener_datos_cruce_seleccionado()
	var datos_ramales := controlador_carreteras.obtener_datos_ramales_cruce()
	ui_editor.mostrar_panel_edicion_cruce(datos, datos_ramales)
	ui_editor.mostrar_notificacion("Cruce seleccionado: usa 🔀 Carriles o ⚠ Prioridad.")
	return true

func _seleccionar_vias_en_posicion_actual() -> bool:
	if controlador_carreteras and _impacto_valido:
		if _manejar_herramienta_cruce_activa():
			return true
		if _intentar_seleccionar_cruce_en_pos(true):
			return true
		var rp_cercano = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 7.0)
		if rp_cercano != null:
			controlador_carreteras.seleccionar_punto_carretera(rp_cercano)
			_arrastrando_punto_carretera = true
			_punto_carretera_fue_arrastrado = false
			ui_editor.mostrar_panel_edicion_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
			ui_editor.mostrar_notificacion("Punto de vía seleccionado.")
			return true
		var seg_cercano = controlador_carreteras.buscar_segmento_por_posicion(_pos_impacto_terreno, 10.0)
		if seg_cercano != null:
			var rp_seg: RoadPoint = seg_cercano.start_point if is_instance_valid(seg_cercano.start_point) else seg_cercano.end_point
			if is_instance_valid(rp_seg):
				controlador_carreteras.seleccionar_punto_carretera(rp_seg)
				ui_editor.mostrar_panel_edicion_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
				ui_editor.mostrar_notificacion("Vía seleccionada.")
				return true
	return false

func _verificar_seleccion_en_click() -> bool:
	if _procesar_accion_boton_objeto_3d():
		return true
	if _categoria_activa == "vias" and _subherramienta_activa == "aceras" and controlador_aceras:
		if camara_editor:
			var r_o_ac := camara_editor.proyectar_rayo_origen(_pos_toque_pantalla_anterior)
			var r_d_ac := camara_editor.proyectar_rayo_direccion(_pos_toque_pantalla_anterior).normalized()
			var fid_ac: int = int(controlador_aceras.detectar_flecha_por_rayo(r_o_ac, r_d_ac, 2.8))
			if fid_ac != ControladorAcerasScript.FlechaActiva.NINGUNA:
				controlador_aceras.iniciar_arrastre_flecha(fid_ac, _pos_impacto_terreno)
				return true
		var rp_ac := controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 5.0) if _impacto_valido else _buscar_punto_via_bajo_puntero()
		if rp_ac != null:
			controlador_aceras.seleccionar_punto(rp_ac)
			return true
		return false
	if _categoria_activa == "vias" and _subherramienta_activa == "equipamiento_vias":
		if _impacto_valido:
			var seg_directo = controlador_carreteras.buscar_segmento_por_posicion(_pos_impacto_terreno, 10.0)
			if seg_directo != null and controlador_equipamiento.punto_inicio == null:
				controlador_equipamiento.seleccionar_segmentos_directo([seg_directo])
				ui_editor.mostrar_notificacion("✓ Tramo seleccionado. Pulsa 'Aplicar al Tramo' para colocar aceras o equipamiento.")
				return true
		var rp_equip = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 4.0) if _impacto_valido else _buscar_punto_via_bajo_puntero()
		if rp_equip != null:
			var res_equip = controlador_equipamiento.procesar_clic_punto(rp_equip)
			ui_editor.mostrar_notificacion(res_equip.get("mensaje", ""))
			return true
		if _impacto_valido:
			var seg_directo2 = controlador_carreteras.buscar_segmento_por_posicion(_pos_impacto_terreno, 14.0)
			if seg_directo2 != null:
				controlador_equipamiento.seleccionar_segmentos_directo([seg_directo2])
				ui_editor.mostrar_notificacion("✓ Tramo seleccionado. Pulsa 'Aplicar al Tramo' para colocar aceras o equipamiento.")
				return true
		return false

	if not _impacto_valido:
		return false

	if _categoria_activa == "parqueo" and controlador_estacionamientos and camara_editor:
		var cam_p: Camera3D = camara_editor.obtener_camara()
		if cam_p:
			var orig_p := cam_p.project_ray_origin(_pos_puntero_pantalla)
			var dir_p := cam_p.project_ray_normal(_pos_puntero_pantalla)
			var res_esq := controlador_estacionamientos.buscar_esquina_por_rayo(orig_p, dir_p)
			if res_esq.get("encontrado", false):
				_esquina_parqueo_idx_est = int(res_esq["idx_est"])
				_esquina_parqueo_idx_esq = int(res_esq["idx_esq"])
				_arrastrando_esquina_parqueo = true
				controlador_estacionamientos.seleccionar_esquina(_esquina_parqueo_idx_est, _esquina_parqueo_idx_esq)
				if _esquina_parqueo_idx_esq == 4:
					ui_editor.mostrar_notificacion("Entrada seleccionada. Arrastra a lo largo del frente para moverla.")
				else:
					ui_editor.mostrar_notificacion("Esquina #%d seleccionada. Arrastra para adaptar el parqueo." % (_esquina_parqueo_idx_esq + 1))
				return true
		var idx_p := controlador_estacionamientos.buscar_estacionamiento_por_posicion(_pos_impacto_terreno)
		if idx_p >= 0:
			controlador_estacionamientos.seleccionar_estacionamiento(idx_p)
			ui_editor.mostrar_notificacion("Estacionamiento #%d seleccionado." % (idx_p + 1))
			return true

	if _categoria_activa == "concreto" and controlador_concreto and camara_editor:
		var cam_c: Camera3D = camara_editor.obtener_camara()
		if cam_c:
			var orig_c := cam_c.project_ray_origin(_pos_puntero_pantalla)
			var dir_c := cam_c.project_ray_normal(_pos_puntero_pantalla)
			var res_pto := controlador_concreto.buscar_punto_por_rayo(orig_c, dir_c)
			if res_pto.get("encontrado", false):
				_punto_concreto_idx_zona = int(res_pto["idx_zona"])
				_punto_concreto_idx_pto = int(res_pto["idx_pto"])
				_arrastrando_punto_concreto = true
				controlador_concreto.seleccionar_punto(_punto_concreto_idx_zona, _punto_concreto_idx_pto)
				ui_editor.mostrar_notificacion("Punto #%d seleccionado. Arrastra para moldear el concreto." % (_punto_concreto_idx_pto + 1))
				return true
		var idx_z := controlador_concreto.buscar_zona_por_posicion(_pos_impacto_terreno)
		if idx_z >= 0:
			controlador_concreto.seleccionar_zona(idx_z)
			ui_editor.mostrar_notificacion("Zona de concreto #%d seleccionada." % (idx_z + 1))
			return true

	if _categoria_activa == "gasolinera" and controlador_gasolineras and camara_editor:
		var cam_g: Camera3D = camara_editor.obtener_camara()
		if cam_g:
			var orig_g := cam_g.project_ray_origin(_pos_puntero_pantalla)
			var dir_g := cam_g.project_ray_normal(_pos_puntero_pantalla)
			var res_ptg := controlador_gasolineras.buscar_punto_por_rayo(orig_g, dir_g)
			if res_ptg.get("encontrado", false):
				_punto_gasolinera_idx_zona = int(res_ptg["idx_zona"])
				_punto_gasolinera_idx_pto = int(res_ptg["idx_pto"])
				_arrastrando_punto_gasolinera = true
				controlador_gasolineras.seleccionar_punto(_punto_gasolinera_idx_zona, _punto_gasolinera_idx_pto)
				ui_editor.mostrar_notificacion("Punto #%d seleccionado. Arrastra para ajustar la base." % (_punto_gasolinera_idx_pto + 1))
				return true
		var idx_g := controlador_gasolineras.buscar_gasolinera_por_posicion(_pos_impacto_terreno)
		if idx_g >= 0:
			controlador_gasolineras.seleccionar_gasolinera(idx_g)
			ui_editor.mostrar_notificacion("Gasolinera #%d seleccionada." % (idx_g + 1))
			return true

	if _categoria_activa == "vias":
		if _subherramienta_activa == "demoler" and camara_editor:
			var res_btn_dem := controlador_carreteras.procesar_clic_boton_demoler_3d(_pos_puntero_pantalla, camara_editor.obtener_camara())
			if bool(res_btn_dem.get("consumido", false)):
				_guardar_snapshot_vias()
				var res_conf := controlador_carreteras.confirmar_demolicion_tramo()
				if bool(res_conf.get("ok", false)):
					_marcar_cambios_sin_guardar()
					ui_editor.mostrar_notificacion("🗑 " + str(res_conf.get("mensaje", "Tramo demolido.")))
				else:
					ui_editor.mostrar_notificacion(str(res_conf.get("mensaje", "No se pudo demoler el tramo.")))
				return true
		if controlador_carreteras.modo_conectar_activo or _subherramienta_activa in ["demoler", "reductor_velocidad"] or controlador_objetos.modo_demolicion:
			return false

		# 1. Si ya hay un cruce seleccionado, procesar herramientas de Conectores / Prioridad o clic en ramales
		if is_instance_valid(controlador_carreteras.cruce_seleccionado):
			if _manejar_herramienta_cruce_activa():
				return true
			if controlador_carreteras.modo_edicion_cruce == "general":
				var ramal_cercano = controlador_carreteras.buscar_ramal_cruce_cercano(_pos_impacto_terreno, 6.0)
				if ramal_cercano != null:
					controlador_carreteras.seleccionar_ramal_cruce(ramal_cercano)
					var dr = controlador_carreteras.obtener_datos_ramales_cruce()
					ui_editor.actualizar_seccion_ramales(dr)
					var tipo = controlador_carreteras._obtener_tipo_via_de_punto(ramal_cercano)
					ui_editor._seleccionar_boton_tipo_via(tipo)
					var etq = controlador_carreteras._obtener_etiqueta_cardinal(controlador_carreteras.cruce_seleccionado.global_position, ramal_cercano.global_position)
					ui_editor.mostrar_notificacion("Salida (%s) seleccionada para editar carriles." % etq)
					return true

		# 2. En modo Pincel, si hay un trazo activo y toca otro extremo libre, preparar unión:
		if not (_subherramienta_activa in ["cruce_4", "cruce_t", "conectar_vias", "equipamiento_vias"]):
			if is_instance_valid(controlador_carreteras._ultimo_road_point):
				var rp_cercano = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 6.0)
				if rp_cercano != null and rp_cercano != controlador_carreteras._ultimo_road_point:
					if controlador_carreteras.fijar_destino_union(rp_cercano):
						ui_editor.mostrar_boton_conectar_via(true)
						ui_editor.mostrar_notificacion("Vista previa lista. Pulsa 'Conectar' para unir los puntos.")
					else:
						ui_editor.mostrar_boton_conectar_via(false)
						ui_editor.mostrar_notificacion("Ese punto ya tiene 2 conexiones. Toca un extremo libre.")
					return true
				var info_sal_rot := controlador_carreteras.buscar_salida_rotonda_cercana(_pos_impacto_terreno, 8.5)
				if not info_sal_rot.is_empty():
					if controlador_carreteras.fijar_destino_union_rotonda(info_sal_rot):
						ui_editor.mostrar_boton_conectar_via(true)
						ui_editor.mostrar_notificacion("Salida #%d de rotonda lista. Pulsa 'Conectar' para unirla." % (int(info_sal_rot["idx"]) + 1))
						return true
				var info_ramal_cp := controlador_carreteras.buscar_ramal_cruce_proc_cercano(_pos_impacto_terreno, 11.0)
				if not info_ramal_cp.is_empty():
					if controlador_carreteras.fijar_destino_union_cruce(info_ramal_cp):
						ui_editor.mostrar_boton_conectar_via(true)
						ui_editor.mostrar_notificacion("Ramal #%d del cruce listo. Pulsa 'Conectar' para unirlo." % (int(info_ramal_cp["idx"]) + 1))
						return true
			elif is_instance_valid(controlador_carreteras.punto_destino_union) or not controlador_carreteras._salida_rotonda_destino_union.is_empty() or not controlador_carreteras._ramal_cruce_destino_union.is_empty():
				controlador_carreteras.punto_destino_union = null
				controlador_carreteras._salida_rotonda_destino_union = {}
				controlador_carreteras._ramal_cruce_destino_union = {}
				ui_editor.mostrar_boton_conectar_via(false)

		# 4. Respaldo: seleccionar cualquier cruce tocando fuera de punto o deseleccionar si tocó vacío
		if controlador_carreteras._ultimo_road_point == null and not (_subherramienta_activa in ["cruce_4", "cruce_t"]):
			if _intentar_seleccionar_cruce_en_pos(false):
				return true
			elif is_instance_valid(controlador_carreteras.cruce_seleccionado):
				# Clic en terreno vacío alejado: deseleccionar cruce actual
				controlador_carreteras.deseleccionar_cruce()
				ui_editor.ocultar_panel_edicion_cruce()

		# 4. Si tocó en terreno vacío alejado y había punto seleccionado (y no estamos en modificar_vias):
		if is_instance_valid(controlador_carreteras.punto_carretera_seleccionado) and _subherramienta_activa != "modificar_vias":
			controlador_carreteras.deseleccionar_punto_carretera()
			ui_editor.ocultar_panel_edicion_punto_via()

	elif _categoria_activa in ["ciudad", "vegetacion"]:
		if _es_zona_roja_arboleda_activa() and not is_instance_valid(controlador_objetos.objeto_seleccionado) and not controlador_objetos.modo_demolicion:
			return false
		var ray_orig := camara_editor.proyectar_rayo_origen(_pos_puntero_pantalla)
		var ray_dir := camara_editor.proyectar_rayo_direccion(_pos_puntero_pantalla)

		# Si ya hay un objeto seleccionado, bloquear cambio accidental hasta pulsar "Listo"
		if is_instance_valid(controlador_objetos.objeto_seleccionado):
			if controlador_objetos.modo_mover_objeto_libre:
				var eje_flecha := controlador_objetos.detectar_flecha_gizmo_por_rayo(ray_orig, ray_dir)
				if eje_flecha != Vector3.ZERO:
					_iniciar_arrastre_objeto(controlador_objetos.objeto_seleccionado, eje_flecha)
					return true

				var obj_mismo = controlador_objetos.buscar_objeto_por_rayo(ray_orig, ray_dir, _pos_impacto_terreno, 6.5)
				if obj_mismo == controlador_objetos.objeto_seleccionado or _modo_mover_objeto:
					_iniciar_arrastre_objeto(controlador_objetos.objeto_seleccionado, Vector3.ZERO)
					return true

			return false

		var obj_cercano = controlador_objetos.buscar_objeto_por_rayo(ray_orig, ray_dir, _pos_impacto_terreno, 6.5)
		if controlador_objetos.modo_demolicion:
			if obj_cercano != null:
				controlador_objetos.eliminar_objeto(obj_cercano)
				ui_editor.mostrar_notificacion("✓ Elemento demolido")
				return true
			elif controlador_objetos.demoler_en_radio(_pos_impacto_terreno, 6.0) > 0:
				ui_editor.mostrar_notificacion("✓ Elementos demolidos")
				return true
			return false
		if obj_cercano != null:
			# Primer clic: Seleccionar y mostrar caja delimitadora, flechas e inspector
			var datos = controlador_objetos.seleccionar_objeto_en_escena(obj_cercano)
			ui_editor.mostrar_panel_edicion_objeto(datos)
			ui_editor.mostrar_notificacion("%s seleccionado (pulsa Listo al terminar)" % datos.get("nombre", "Objeto"))
			_arrastrando_objeto = null # NO mover en el primer toque
			_eje_arrastre_objeto = Vector3.ZERO
			return true

	return false

func _ejecutar_accion_colocar() -> void:
	if not _impacto_valido:
		ui_editor.mostrar_notificacion("Toca o arrastra sobre el terreno para posicionar primero")
		return
	
	if _subherramienta_activa == "reductor_velocidad":
		_guardar_snapshot_vias()
		var ok = controlador_equipamiento.colocar_reductor_en_posicion_mundo(_pos_impacto_terreno)
		if ok:
			_marcar_cambios_sin_guardar()
			ui_editor.mostrar_notificacion("¡Policía acostado instalado sobre la vía!")
		else:
			ui_editor.mostrar_notificacion("⚠️ Toca sobre una carretera existente para instalar el policía acostado.")
		return
		
	match _categoria_activa:
		"agua":
			if controlador_agua:
				var r_lago: float = ui_editor._radio_lago if ui_editor else 24.0
				var p_lago: float = ui_editor._profundidad_lago if ui_editor else 3.5
				var w_rio: float = ui_editor._ancho_rio if ui_editor else 8.0
				match _subherramienta_activa:
					"lago", "lago_agua":
						var antes_ag = _capturar_estado_categoria("cuerpos_agua")
						var lago := controlador_agua.crear_lago(_pos_impacto_terreno, r_lago, p_lago, true, true)
						if lago:
							_registrar_diff_categoria("Crear lago", "cuerpos_agua", antes_ag, _capturar_estado_categoria("cuerpos_agua"))
							ui_editor.mostrar_notificacion("✓ Lago creado (Radio: %.0fm, Prof: %.1fm)" % [r_lago, p_lago])
					"cuenca":
						if controlador_agua.excavar_cuenca(_pos_impacto_terreno, r_lago, p_lago):
							_marcar_cambios_sin_guardar()
							ui_editor.mostrar_notificacion("✓ Cuenca excavada (Radio: %.0fm)" % r_lago)
						else:
							ui_editor.mostrar_notificacion("No se pudo excavar la cuenca en esta zona")
					"rio", "rio_agua":
						var antes_rio = _capturar_estado_categoria("cuerpos_agua")
						var n_pts := controlador_agua.agregar_punto_rio(_pos_impacto_terreno, w_rio)
						if n_pts >= 2:
							_registrar_diff_categoria("Editar río", "cuerpos_agua", antes_rio, _capturar_estado_categoria("cuerpos_agua"))
							ui_editor.mostrar_notificacion("✓ Tramo de río actualizado (%d puntos, ancho %.0fm)" % [n_pts, w_rio])
						else:
							ui_editor.mostrar_notificacion("Punto #1 del río fijado. Toca más puntos para trazarlo.")
					"nivel":
						var sel_a := controlador_agua.seleccionar_cuerpo_cercano(_pos_impacto_terreno)
						if sel_a:
							ui_editor.mostrar_notificacion("✓ %s seleccionado (Nivel: %.2fm). Usa los botones +/-." % [sel_a.name, sel_a.global_position.y])
						else:
							ui_editor.mostrar_notificacion("Toca sobre un lago o río para seleccionarlo")
					"limpiar":
						var antes_agb = _capturar_estado_categoria("cuerpos_agua")
						if controlador_agua.borrar_agua_en_posicion(_pos_impacto_terreno):
							_registrar_diff_categoria("Eliminar agua", "cuerpos_agua", antes_agb, _capturar_estado_categoria("cuerpos_agua"))
							ui_editor.mostrar_notificacion("✓ Cuerpo de agua eliminado")
						else:
							ui_editor.mostrar_notificacion("Toca sobre un lago o río para eliminarlo")
		"terreno":
			if _subherramienta_activa == "pendiente" and controlador_terreno:
				var res_p := controlador_terreno.clic_pendiente(_pos_impacto_terreno)
				if int(res_p.get("paso", 0)) == 1:
					ui_editor.mostrar_notificacion("📍 Punto A de rampa fijado (%.1fm). Toca el Punto B." % float(res_p.get("altura", 0.0)))
				elif bool(res_p.get("ok", false)):
					ui_editor.mostrar_notificacion("✓ Rampa nivelada (%.1fm → %.1fm)" % [float(res_p.get("h_a", 0.0)), float(res_p.get("h_b", 0.0))])
				else:
					ui_editor.mostrar_notificacion("Selecciona un punto B más lejano")
			else:
				controlador_terreno.comenzar_trazo(_pos_impacto_terreno)
				controlador_terreno.aplicar_trazo(_pos_impacto_terreno, camara_editor.angulo_yaw)
				controlador_terreno.finalizar_trazo()
				if controlador_carreteras and not controlador_carreteras._puntos_creados.is_empty():
					if controlador_equipamiento:
						controlador_equipamiento.actualizar_puentes_y_tuneles_automaticos()
					controlador_carreteras.sincronizar_huecos_colision_tuneles()
				ui_editor.mostrar_notificacion("Terreno modificado")
		"vegetacion":
			if _subherramienta_activa == "follaje" and controlador_terreno:
				controlador_terreno.comenzar_trazo(_pos_impacto_terreno)
				controlador_terreno.aplicar_trazo(_pos_impacto_terreno, camara_editor.angulo_yaw)
				controlador_terreno.finalizar_trazo()
				ui_editor.mostrar_notificacion("Follaje 3D aplicado")
			elif controlador_objetos.modo_demolicion:
				var antes_veg = _capturar_estado_categoria("objetos")
				if controlador_objetos.demoler_en_posicion(_pos_impacto_terreno):
					_registrar_diff_categoria("Demoler vegetación", "objetos", antes_veg, _capturar_estado_categoria("objetos"))
					ui_editor.mostrar_notificacion("Elemento demolido")
				else:
					ui_editor.mostrar_notificacion("No se encontró ningún elemento en ese punto")
			elif _es_zona_roja_arboleda_activa():
				if controlador_objetos.obtener_cantidad_zonas_rojas() > 0:
					_on_pintar_zona_roja_arboleda()
				else:
					_marcar_una_zona_roja_con_undo(_pos_impacto_terreno)
			elif controlador_objetos.modo_pincel_dispersion:
				var antes_disp = _capturar_estado_categoria("vegetacion_multimesh")
				var cant = controlador_objetos.dispersar_vegetacion(_pos_impacto_terreno)
				if cant > 0:
					_registrar_diff_categoria("Dispersar vegetación", "vegetacion_multimesh", antes_disp, _capturar_estado_categoria("vegetacion_multimesh"))
				ui_editor.mostrar_notificacion("Dispersados %d árboles con MultiMesh en el terreno." % cant)
			else:
				var pos_col := controlador_objetos.pos_preview_pendiente if controlador_objetos.preview_pendiente_activa else _pos_impacto_terreno
				if controlador_objetos.hay_superposicion_en_posicion(pos_col, controlador_objetos._preview_fantasma):
					ui_editor.mostrar_notificacion("⚠ No se puede colocar aquí: se superpone con otro elemento.")
					return
				controlador_objetos.limpiar_preview_pendiente()
				var obj = controlador_objetos.colocar_objeto(pos_col)
				if obj:
					_registrar_objeto_colocado_undo(obj, "Colocar vegetación")
					var nombre_item = controlador_objetos.id_objeto_seleccionado.replace("_", " ").capitalize()
					if str(controlador_objetos.id_objeto_seleccionado) == "fabrica_mensajeria":
						_adaptar_terreno_bajo_fabrica(obj)
					ui_editor.mostrar_notificacion("¡%s colocado exitosamente!" % nombre_item)
					if controlador_objetos.id_objeto_seleccionado in ["garaje_camiones", "garaje_doble", "garaje_terminal", "garaje_moderno"]:
						set_meta("ultimo_garaje_colocado", obj)
						ui_editor.mostrar_panel_variaciones_garaje(controlador_objetos.id_objeto_seleccionado)
		"muros":
			if controlador_muros:
				var antes_m = _capturar_estado_categoria("muros")
				controlador_muros.agregar_punto_muro(_pos_impacto_terreno)
				_registrar_diff_categoria("Editar muro", "muros", antes_m, _capturar_estado_categoria("muros"))
				ui_editor.mostrar_notificacion("Punto de muro colocado (toca el siguiente punto para extender)")
		"parqueo":
			if controlador_estacionamientos:
				if _subherramienta_activa == "parqueo_nivelar":
					if controlador_estacionamientos.nivelar_terreno_seleccionado():
						ui_editor.mostrar_notificacion("✓ Terreno nivelado bajo el estacionamiento")
					else:
						ui_editor.mostrar_notificacion("Selecciona primero una esquina de estacionamiento")
				elif _subherramienta_activa == "parqueo_borrar":
					var antes_pb = _capturar_estado_categoria("estacionamientos")
					if controlador_estacionamientos.borrar_estacionamiento_en_posicion(_pos_impacto_terreno):
						_registrar_diff_categoria("Borrar estacionamiento", "estacionamientos", antes_pb, _capturar_estado_categoria("estacionamientos"))
						ui_editor.mostrar_notificacion("Estacionamiento eliminado")
					else:
						ui_editor.mostrar_notificacion("Acerca el cursor al estacionamiento que deseas borrar")
				else:
					var antes_p = _capturar_estado_categoria("estacionamientos")
					var tipo_p: int = ui_editor._parqueo_tipo_sel if ui_editor else 0
					controlador_estacionamientos.crear_estacionamiento(_pos_impacto_terreno, tipo_p)
					_registrar_diff_categoria("Crear estacionamiento", "estacionamientos", antes_p, _capturar_estado_categoria("estacionamientos"))
					ui_editor.mostrar_notificacion("✓ Estacionamiento creado. Arrastra las 4 esferas amarillas para adaptarlo.")
		"concreto":
			if controlador_concreto:
				if _subherramienta_activa == "concreto_nivelar":
					if controlador_concreto.nivelar_terreno_seleccionado():
						ui_editor.mostrar_notificacion("✓ Terreno nivelado bajo el concreto")
					else:
						ui_editor.mostrar_notificacion("Selecciona primero una zona de concreto")
				elif _subherramienta_activa == "concreto_borrar":
					var antes_cb = _capturar_estado_categoria("zonas_concreto")
					if controlador_concreto.borrar_zona_en_posicion(_pos_impacto_terreno):
						_registrar_diff_categoria("Borrar concreto", "zonas_concreto", antes_cb, _capturar_estado_categoria("zonas_concreto"))
						ui_editor.mostrar_notificacion("Zona de concreto eliminada")
					else:
						ui_editor.mostrar_notificacion("Toca la zona de concreto que deseas borrar")
				else:
					var antes_c = _capturar_estado_categoria("zonas_concreto")
					var acab: int = ui_editor._concreto_acabado_sel if ui_editor else 0
					controlador_concreto.crear_zona_concreto(_pos_impacto_terreno, acab)
					_registrar_diff_categoria("Crear concreto", "zonas_concreto", antes_c, _capturar_estado_categoria("zonas_concreto"))
					ui_editor.mostrar_notificacion("✓ Concreto creado con 8 puntos editables. Arrástralos o agrega más puntos.")
		"gasolinera":
			if controlador_gasolineras:
				if _subherramienta_activa == "gasolinera_nivelar":
					if controlador_gasolineras.nivelar_terreno_seleccionado():
						ui_editor.mostrar_notificacion("✓ Terreno nivelado bajo la gasolinera")
					else:
						ui_editor.mostrar_notificacion("Selecciona primero una gasolinera")
				elif _subherramienta_activa == "gasolinera_borrar":
					var antes_gb = _capturar_estado_categoria("gasolineras")
					if controlador_gasolineras.borrar_gasolinera_en_posicion(_pos_impacto_terreno):
						_registrar_diff_categoria("Borrar gasolinera", "gasolineras", antes_gb, _capturar_estado_categoria("gasolineras"))
						ui_editor.mostrar_notificacion("Gasolinera eliminada")
					else:
						ui_editor.mostrar_notificacion("Toca la gasolinera que deseas borrar")
				else:
					var antes_g = _capturar_estado_categoria("gasolineras")
					var tipo_t: int = ui_editor._gasolinera_tipo_techo_sel if ui_editor else 0
					controlador_gasolineras.crear_gasolinera(_pos_impacto_terreno, tipo_t)
					_registrar_diff_categoria("Crear gasolinera", "gasolineras", antes_g, _capturar_estado_categoria("gasolineras"))
					ui_editor.mostrar_notificacion("✓ Gasolinera creada. Ajusta los puntos de la base, bahías, surtidores, techo y colores.")
		"ciudad":
			if _subherramienta_activa == "auto_casas":
				var sec_ac: String = ui_editor._auto_casas_seccion_ui if ui_editor else "01_Residencial"
				var rad_ac: float = ui_editor._auto_casas_radio_ui if ui_editor else 35.0
				var cant_ac: int = ui_editor._auto_casas_cantidad_ui if ui_editor else 8
				var modo_ac: String = ui_editor._auto_casas_modo_ui if ui_editor else "pincel"
				var lote: Array[Node3D] = []
				if modo_ac == "cuadra":
					var cols_c := clampi(int(round(rad_ac / 8.0)), 3, 8)
					lote = controlador_objetos.generar_cuadra_casas(_pos_impacto_terreno, sec_ac, cols_c, controlador_objetos.rotacion_actual_grados, true)
				else:
					lote = controlador_objetos.generar_casas_automaticas(_pos_impacto_terreno, sec_ac, rad_ac, cant_ac, modo_ac)
				if lote.size() > 0:
					_undo_redo.create_action("Generar casas automáticas")
					_undo_redo.add_do_method(func():
						for o in lote:
							if is_instance_valid(o):
								o.visible = true
					)
					_undo_redo.add_undo_method(func():
						for o in lote:
							if is_instance_valid(o):
								controlador_objetos._objetos_en_escena.erase(o)
								o.queue_free()
					)
					_undo_redo.commit_action(false)
					ui_editor.mostrar_notificacion("🏠 %d casas generadas automáticamente en la sección" % lote.size())
				else:
					ui_editor.mostrar_notificacion("No hay espacio libre suficiente (o acércate a una vía en modo Borde de Vía)")
			elif _subherramienta_activa == "zonificar" and controlador_zonificacion:
				if Input.is_key_pressed(KEY_SHIFT):
					var n_manz := controlador_zonificacion.rellenar_manzana_en_posicion(_pos_impacto_terreno)
					if n_manz > 0:
						_marcar_cambios_sin_guardar()
						ui_editor.mostrar_notificacion("⚡ Manzana rellenada (%d lotes/edificios)" % n_manz)
					else:
						ui_editor.mostrar_notificacion("Acerca el cursor a una vía para rellenar la manzana")
				else:
					var n_z := controlador_zonificacion.pintar_en_posicion(_pos_impacto_terreno)
					if n_z > 0:
						ui_editor.mostrar_notificacion("✓ %d celdas zonificadas junto a la vía" % n_z)
					else:
						ui_editor.mostrar_notificacion("Acerca el pincel a una carretera para pintar zonas")
			elif controlador_objetos.modo_demolicion:
				var antes_dem = _capturar_estado_categoria("objetos")
				var cant_d := controlador_objetos.demoler_en_radio(_pos_impacto_terreno, 6.0)
				if cant_d > 0:
					_registrar_diff_categoria("Demoler elementos", "objetos", antes_dem, _capturar_estado_categoria("objetos"))
					ui_editor.mostrar_notificacion("Elementos demolidos (%d)" % cant_d)
				else:
					ui_editor.mostrar_notificacion("No se encontró ningún elemento en ese punto")
			else:
				var pos_col := controlador_objetos.pos_preview_pendiente if controlador_objetos.preview_pendiente_activa else _pos_impacto_terreno
				if controlador_objetos.hay_superposicion_en_posicion(pos_col, controlador_objetos._preview_fantasma):
					ui_editor.mostrar_notificacion("⚠ No se puede colocar aquí: se superpone con otro elemento.")
					return
				controlador_objetos.limpiar_preview_pendiente()
				var obj = controlador_objetos.colocar_objeto(pos_col)
				if obj:
					UIEditorHelpers.registrar_objeto_reciente(str(controlador_objetos.id_objeto_seleccionado))
					_registrar_objeto_colocado_undo(obj, "Colocar objeto")
					var nombre_item = controlador_objetos.id_objeto_seleccionado.replace("_", " ").capitalize()
					if str(controlador_objetos.id_objeto_seleccionado) == "fabrica_mensajeria":
						_adaptar_terreno_bajo_fabrica(obj)
					ui_editor.mostrar_notificacion("¡%s colocado exitosamente!" % nombre_item)
					if controlador_objetos.id_objeto_seleccionado in ["garaje_camiones", "garaje_doble", "garaje_terminal", "garaje_moderno"]:
						set_meta("ultimo_garaje_colocado", obj)
						ui_editor.mostrar_panel_variaciones_garaje(controlador_objetos.id_objeto_seleccionado)
		"trafico":
			_manejar_toque_en_modo_trafico()
		"vias":
			if _subherramienta_activa == "demoler":
				var res_sel := controlador_carreteras.procesar_clic_demoler_tramo(_pos_impacto_terreno)
				var msg_sel := str(res_sel.get("mensaje", ""))
				if not msg_sel.is_empty():
					ui_editor.mostrar_notificacion(msg_sel)
				return
			if controlador_objetos.modo_demolicion:
				_guardar_snapshot_vias()
				var res_dem := controlador_carreteras.demoler_en_posicion(_pos_impacto_terreno, 10.0)
				if bool(res_dem.get("ok", false)):
					_marcar_cambios_sin_guardar()
					ui_editor.mostrar_notificacion("🗑 " + str(res_dem.get("mensaje", "Elemento demolido.")))
				else:
					ui_editor.mostrar_notificacion(str(res_dem.get("mensaje", "Toca sobre una vía o cruce.")))
				return
			if controlador_carreteras.modo_mejorar_via:
				_guardar_snapshot_vias()
				if controlador_carreteras.mejorar_segmento_en_posicion(_pos_impacto_terreno, controlador_carreteras.tipo_via_actual):
					ui_editor.mostrar_notificacion("✓ Vía actualizada al tipo seleccionado")
				else:
					ui_editor.mostrar_notificacion("Toca sobre un tramo de vía existente para mejorarlo")
				return
			if _subherramienta_activa == "equipamiento_vias":
				if not controlador_equipamiento.tramo_segmentos.is_empty():
					var res_eq = controlador_equipamiento.aplicar_equipamiento_actual()
					ui_editor.mostrar_notificacion(res_eq.get("mensaje", "Equipamiento aplicado al tramo"))
					if res_eq.get("exito", false):
						controlador_carreteras.nivelar_terreno_bajo_carreteras()
				else:
					var rp_col = _buscar_punto_via_bajo_puntero()
					if rp_col != null:
						var res_p = controlador_equipamiento.procesar_clic_punto(rp_col)
						ui_editor.mostrar_notificacion(res_p.get("mensaje", ""))
					else:
						ui_editor.mostrar_notificacion("Toca un punto de la vía para seleccionarlo como inicio/fin.")
				return
			elif is_instance_valid(controlador_carreteras.punto_carretera_seleccionado):
				controlador_carreteras.mover_punto_carretera(controlador_carreteras.punto_carretera_seleccionado, _pos_impacto_terreno, false)
				ui_editor.actualizar_datos_panel_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
				ui_editor.mostrar_notificacion("✓ Punto de vía movido a la nueva posición")
				return
			elif _subherramienta_activa == "modificar_vias":
				var pt_apuntado = controlador_carreteras.buscar_punto_carretera_cercano(_pos_impacto_terreno, 6.0)
				if pt_apuntado != null:
					controlador_carreteras.seleccionar_punto_carretera(pt_apuntado)
					ui_editor.mostrar_panel_edicion_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
					ui_editor.mostrar_notificacion("Punto seleccionado. Arrástralo o pulsa 'MOVER PUNTO AQUÍ'.")
				else:
					ui_editor.mostrar_notificacion("Toca sobre un punto de vía para modificarlo")
				return
			elif _subherramienta_activa == "rotonda":
				var pos_crear: Vector3 = _rotonda_centro_arrastre if controlador_carreteras._rotonda_preview_fija else _pos_impacto_terreno
				_guardar_snapshot_vias()
				controlador_carreteras.finalizar_preview_rotonda()
				var res_rot: Dictionary = controlador_carreteras.crear_rotonda(pos_crear, _rotonda_radio_arrastre)
				if res_rot.get("exito", false):
					if res_rot.has("isla") and is_instance_valid(res_rot["isla"]):
						controlador_carreteras.seleccionar_rotonda(res_rot["isla"])
					_marcar_cambios_sin_guardar()
					var cfg_r: Dictionary = res_rot.get("config", {})
					ui_editor.mostrar_notificacion("¡Rotonda (%d salidas, %d carriles) colocada! Arrástrala o edítala abajo." % [int(cfg_r.get("num_salidas", controlador_carreteras.rotonda_salidas)), int(cfg_r.get("carriles_anillo", controlador_carreteras.rotonda_carriles))])
				return
			elif _subherramienta_activa == "dividir":
				var seg_info: Dictionary = controlador_carreteras.buscar_segmento_cercano(_pos_impacto_terreno, 9.0)
				if seg_info.is_empty():
					ui_editor.mostrar_notificacion("Apunta sobre una vía existente para insertar un nodo.")
					return
				_guardar_snapshot_vias()
				var nuevo_rp = controlador_carreteras.insertar_punto_en_segmento(seg_info["segmento"], seg_info["posicion"])
				if nuevo_rp:
					controlador_carreteras.seleccionar_punto_carretera(nuevo_rp)
					ui_editor.mostrar_panel_edicion_punto_via(controlador_carreteras.obtener_datos_punto_seleccionado())
					ui_editor.mostrar_notificacion("¡Nodo insertado! Arrástralo para curvar la vía.")
				return
			elif _subherramienta_activa in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"]:
				var pos_crear_c: Vector3 = _cruce_centro_arrastre if controlador_carreteras._cruce_preview_fija else _pos_impacto_terreno
				_guardar_snapshot_vias()
				controlador_carreteras.finalizar_preview_cruce()
				var res_cp: Dictionary = controlador_carreteras.crear_cruce_procedural(pos_crear_c, _subherramienta_activa)
				if res_cp.get("exito", false):
					if res_cp.has("nodo") and is_instance_valid(res_cp["nodo"]):
						controlador_carreteras.seleccionar_cruce_procedural(res_cp["nodo"])
					_marcar_cambios_sin_guardar()
					ui_editor.mostrar_notificacion("¡Cruce procedural colocado! Arrástralo o edítalo abajo.")
			elif controlador_carreteras.modo_conectar_activo:
				_guardar_snapshot_vias()
				var res_con = controlador_carreteras.ejecutar_paso_conexion(_pos_impacto_terreno)
				ui_editor.mostrar_notificacion(res_con["mensaje"])
				var origen_fijado = (controlador_carreteras._punto_origen_conexion != null)
				ui_editor.actualizar_estado_boton_colocar("vias", _subherramienta_activa, false, false, origen_fijado)
			else:
				# Si no hay trazo activo y el cursor apunta a un cruce o rotonda existente, seleccionarlo para editar
				if controlador_carreteras._ultimo_road_point == null:
					var cruce_apuntado = controlador_carreteras.buscar_cruce_cercano(_pos_impacto_terreno, 10.0)
					if cruce_apuntado != null:
						controlador_carreteras.seleccionar_cruce(cruce_apuntado)
						var datos = controlador_carreteras.obtener_datos_cruce_seleccionado()
						var datos_ramales = controlador_carreteras.obtener_datos_ramales_cruce()
						ui_editor.mostrar_panel_edicion_cruce(datos, datos_ramales)
						ui_editor.mostrar_notificacion("Cruce seleccionado para editar.")
						return
					var rot_apuntada := controlador_carreteras.buscar_rotonda_cercana(_pos_impacto_terreno, 2.0)
					if rot_apuntada != null:
						controlador_carreteras.seleccionar_rotonda(rot_apuntada)
						ui_editor.mostrar_notificacion("Rotonda seleccionada para editar sus salidas.")
						return
						
				_guardar_snapshot_vias()
				var rp_previo = controlador_carreteras.punto_snap_detectado
				var es_conexion = (rp_previo != null and rp_previo != controlador_carreteras._ultimo_road_point)
				controlador_carreteras.agregar_punto_carretera(controlador_carreteras.obtener_posicion_trazo_snapped(_pos_impacto_terreno))
				if es_conexion:
					ui_editor.mostrar_notificacion("¡Vías conectadas exitosamente!")
				else:
					ui_editor.mostrar_notificacion("Punto de vía colocado")
		"spawn":
			controlador_spawn.posicionar_spawn(_pos_impacto_terreno)
			ui_editor.mostrar_notificacion("Punto de Spawn posicionado")

var _accum_telemetria: float = 0.0
var _distancia_renderizado: float = 600.0
const RUTA_CFG_EDITOR := "user://editor_config.cfg"
var _config_editor: Dictionary = {
	"escala_resolucion": 0.75,
	"max_fps": 60,
	"distancia_render": 600.0,
	"sombras": false,
	"msaa": 0,
	"modo_ligero": true
}

func _cargar_config_editor() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_CFG_EDITOR) == OK:
		_config_editor["escala_resolucion"] = float(cfg.get_value("editor", "escala_resolucion", 0.75))
		_config_editor["max_fps"] = int(cfg.get_value("editor", "max_fps", 60))
		_config_editor["distancia_render"] = float(cfg.get_value("editor", "distancia_render", 600.0))
		_config_editor["sombras"] = bool(cfg.get_value("editor", "sombras", false))
		_config_editor["msaa"] = int(cfg.get_value("editor", "msaa", 0))
		_config_editor["modo_ligero"] = bool(cfg.get_value("editor", "modo_ligero", true))
	if ui_editor:
		ui_editor.aplicar_estado_config_editor_ui(_config_editor)

func _on_editor_config_cambiada(nueva_cfg: Dictionary) -> void:
	_config_editor = nueva_cfg.duplicate()
	var cfg := ConfigFile.new()
	for k in _config_editor.keys():
		cfg.set_value("editor", str(k), _config_editor[k])
	cfg.save(RUTA_CFG_EDITOR)
	_aplicar_config_rendimiento_editor()
	if ui_editor:
		ui_editor.mostrar_notificacion("✓ Ajustes del editor aplicados")

func _aplicar_config_rendimiento_editor() -> void:
	if modo_prueba and modo_prueba.en_prueba:
		return
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = clampf(float(_config_editor.get("escala_resolucion", 0.75)), 0.4, 1.0)
		vp.use_occlusion_culling = false
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		var msaa_idx := int(_config_editor.get("msaa", 0))
		if msaa_idx == 1:
			vp.msaa_3d = Viewport.MSAA_2X
		elif msaa_idx == 2:
			vp.msaa_3d = Viewport.MSAA_4X
		else:
			vp.msaa_3d = Viewport.MSAA_DISABLED
	# Desactivar AA post-proceso global únicamente dentro del editor para ahorrar GPU
	var sm_ed := get_node_or_null("/root/SettingsManager")
	if sm_ed and sm_ed.has_method("_aplicar_aa_optimizado"):
		sm_ed.call("_aplicar_aa_optimizado", false, 0, 100.0)
	var ligero := bool(_config_editor.get("modo_ligero", true))
	_aplicar_terreno_modo_ligero(ligero)
	# Nunca activar OS.low_processor_usage_mode en viewport 3D: en OpenGL 3.3 Compatibility congela el render al mover la cámara
	OS.low_processor_usage_mode = false
	var max_fps_cfg := int(_config_editor.get("max_fps", 60))
	Engine.max_fps = mini(max_fps_cfg, 45) if (ligero and max_fps_cfg > 45) else max_fps_cfg
	_aplicar_distancia_renderizado(float(_config_editor.get("distancia_render", 600.0)))
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.luz_sol.shadow_enabled = bool(_config_editor.get("sombras", false))
	if is_instance_valid(world_env_editor):
		if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_luna):
			controlador_sol_luna.luz_luna.visible = not ligero
			if ligero:
				controlador_sol_luna.luz_luna.shadow_enabled = false
		if _env_editor:
			_env_editor.glow_enabled = not ligero
			_env_editor.fog_enabled = false
			_env_editor.volumetric_fog_enabled = false
			_env_editor.ssao_enabled = false
			_env_editor.ssil_enabled = false
			_env_editor.sdfgi_enabled = false
			_env_editor.adjustment_enabled = not ligero
		world_env_editor.environment = _env_editor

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
	OS.low_processor_usage_mode = false
	_aplicar_terreno_modo_ligero(false)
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

func _aplicar_distancia_renderizado(dist: float) -> void:
	var d := clampf(dist, 250.0, 1500.0)
	_distancia_renderizado = d
	var cam_ed: Camera3D = camara_editor.obtener_camara() if camara_editor else null
	if camara_editor and camara_editor.has_method("set_distancia_renderizado"):
		camara_editor.set_distancia_renderizado(d)
	if _env_editor:
		_env_editor.fog_depth_begin = d * 0.48
		_env_editor.fog_depth_end = d * 0.96
	if _env_prueba:
		_env_prueba.fog_depth_begin = d * 0.35
		_env_prueba.fog_depth_end = d * 0.94
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.luz_sol.directional_shadow_max_distance = clampf(d * 0.25, 80.0, 220.0)
	if controlador_terreno and controlador_terreno.has_method("aplicar_distancia_renderizado"):
		controlador_terreno.aplicar_distancia_renderizado(d, cam_ed)
	if controlador_objetos and controlador_objetos.has_method("aplicar_distancia_visibilidad"):
		controlador_objetos.aplicar_distancia_visibilidad(d * 0.92)


var _acera_btn_visible_prev: bool = false

func _process(delta: float) -> void:
	if controlador_objetos and camara_editor:
		controlador_objetos.actualizar_posiciones_botones_3d(camara_editor.obtener_camara())
	if controlador_aceras and ui_editor and camara_editor:
		if controlador_aceras.modo_activo and not controlador_aceras.esta_en_edicion():
			var rp_ac: Node3D = controlador_aceras.obtener_punto_ancla()
			var cam_ac := camara_editor.obtener_camara()
			if is_instance_valid(rp_ac) and is_instance_valid(cam_ac) and not cam_ac.is_position_behind(rp_ac.global_position):
				var p2d_ac := cam_ac.unproject_position(rp_ac.global_position + Vector3(0.0, 2.2, 0.0))
				ui_editor.actualizar_boton_crear_acera_3d(true, p2d_ac, bool(controlador_aceras.es_punto_cruce_seleccionado()))
				_acera_btn_visible_prev = true
			elif _acera_btn_visible_prev:
				ui_editor.actualizar_boton_crear_acera_3d(false, Vector2.ZERO, false)
				_acera_btn_visible_prev = false
		elif _acera_btn_visible_prev:
			ui_editor.actualizar_boton_crear_acera_3d(false, Vector2.ZERO, false)
			_acera_btn_visible_prev = false
	if not modo_prueba.en_prueba and not _en_modo_multijugador:
		_accum_telemetria += delta
		if _accum_telemetria >= 0.6:
			_accum_telemetria = 0.0
			ui_editor.actualizar_telemetria(
				Engine.get_frames_per_second(),
				controlador_objetos._objetos_en_escena.size(),
				_pos_impacto_terreno.x,
				_pos_impacto_terreno.z
			)

# ── TRANSICIÓN DE MODO PRUEBA (TEST DE CONDUCCIÓN / EXPLORACIÓN) ─────

var _iniciando_prueba: bool = false

func _mostrar_anuncio_prueba_mapa() -> void:
	if not GestorAnuncios:
		return
	var terminado := [false]
	var hubo_fallo := [false]
	var msg_fallo := [""]
	var on_cerrado := func() -> void:
		terminado[0] = true
	var on_fallido := func(formato: String, mensaje: String) -> void:
		if formato == "INTERSTICIAL":
			hubo_fallo[0] = true
			msg_fallo[0] = mensaje
			terminado[0] = true
	GestorAnuncios.intersticial_cerrado.connect(on_cerrado)
	GestorAnuncios.anuncio_fallido.connect(on_fallido)
	if GestorAnuncios.modo_simulado and ui_editor:
		ui_editor.mostrar_notificacion("Mostrando anuncio de prueba (simulación PC)...")
	GestorAnuncios.mostrar_intersticial()
	var tiempo := 0.0
	var max_espera := 120.0 if GestorAnuncios.modo_simulado else 8.0
	while not terminado[0] and tiempo < max_espera and is_inside_tree():
		await get_tree().create_timer(0.1).timeout
		tiempo += 0.1
	if GestorAnuncios.intersticial_cerrado.is_connected(on_cerrado):
		GestorAnuncios.intersticial_cerrado.disconnect(on_cerrado)
	if GestorAnuncios.anuncio_fallido.is_connected(on_fallido):
		GestorAnuncios.anuncio_fallido.disconnect(on_fallido)
	if hubo_fallo[0] and ui_editor:
		ui_editor.mostrar_notificacion("Anuncio no disponible: " + msg_fallo[0])

func _on_iniciar_prueba() -> void:
	if _iniciando_prueba:
		return
	_iniciando_prueba = true
	var carga_ad: Node = null
	if GestorAnuncios and not GestorAnuncios.modo_simulado:
		carga_ad = UIEditorHelpers.crear_carga_sencilla(self, "CARGANDO ANUNCIO...")
	await _mostrar_anuncio_prueba_mapa()
	if carga_ad:
		UIEditorHelpers.cerrar_carga_sencilla(carga_ad)
	if not is_inside_tree():
		_iniciando_prueba = false
		return
	var carga := UIEditorHelpers.crear_carga_sencilla(self, "PREPARANDO PRUEBA...")
	await get_tree().process_frame
	_validar_spawn_antes_de_jugar()
	UIEditorHelpers.cerrar_carga_sencilla(carga)
	# Activar el cielo completo con nubes/sol/luna y calidad realista solo durante la prueba del mapa
	if is_instance_valid(world_env_editor) and _env_prueba:
		world_env_editor.environment = _env_prueba
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.energia_maxima_sol = 1.45
		controlador_sol_luna.luz_sol.directional_shadow_max_distance = clampf(_distancia_renderizado * 0.30, 100.0, 220.0)
	# Ocultar cámara, UI y marcadores del editor
	if camara_editor:
		camara_editor.activa = false
		camara_editor.visible = false
		camara_editor.set_process(false)
		camara_editor.set_process_input(false)
		camara_editor.set_process_unhandled_input(false)
		var cam = camara_editor.obtener_camara()
		if cam:
			cam.current = false
	if ui_editor:
		ui_editor.visible = false
	if is_instance_valid(controlador_spawn):
		controlador_spawn.visible = false
	if is_instance_valid(controlador_carreteras):
		controlador_carreteras.deseleccionar_todo()
		controlador_carreteras.actualizar_cursor_via(Vector3.ZERO, false)
		controlador_carreteras.establecer_visibilidad_manejadores_curva(false)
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
		controlador_objetos.actualizar_cursor_objeto(Vector3.ZERO, false)
	if is_instance_valid(controlador_muros):
		controlador_muros.actualizar_cursor_muro(Vector3.ZERO, false)
	if is_instance_valid(controlador_agua):
		controlador_agua.actualizar_cursor_agua(Vector3.ZERO, false, "", 0.0)
	
	# Iniciar modo prueba en el punto de spawn configurado (o modo multijugador WebRTC)
	var spawn_xf = controlador_spawn.obtener_transform_spawn() if controlador_spawn else Transform3D.IDENTITY
	var modo_sp = controlador_spawn.obtener_modo_nombre() if controlador_spawn else "vehiculo"
	if bool(Engine.get_meta("nt_mp_modo_activo", false)) and multiplayer and multiplayer.has_multiplayer_peer():
		_en_modo_multijugador = true
		if camara_editor:
			camara_editor.set_physics_process(false)
		_restaurar_rendimiento_juego_prueba()
		if controlador_objetos and controlador_objetos.has_method("aplicar_distancia_visibilidad"):
			controlador_objetos.aplicar_distancia_visibilidad(380.0)
		if controlador_terreno and "terrain" in controlador_terreno and is_instance_valid(controlador_terreno.terrain):
			controlador_terreno.terrain.free_editor_textures = true
		Engine.set_meta("nt_mp_spawn_pos", spawn_xf.origin)
		if get_node_or_null("MultiplayerManager") == null:
			var mp_script := load("res://codigo/nucleo/red/MultiplayerManager.gd")
			if mp_script:
				var mp_mgr := Node.new()
				mp_mgr.name = "MultiplayerManager"
				mp_mgr.set_script(mp_script)
				add_child(mp_mgr)
		_iniciando_prueba = false
		return
	modo_prueba.iniciar_prueba(self, spawn_xf, modo_sp)
	_restaurar_rendimiento_juego_prueba()
	_iniciando_prueba = false

func _on_prueba_finalizada() -> void:
	if GestorAnuncios and not GestorAnuncios.modo_simulado:
		GestorAnuncios.cargar_intersticial()
	# Restaurar el cielo ligero de alto rendimiento para el Editor de Mapas
	if controlador_sol_luna and is_instance_valid(controlador_sol_luna.luz_sol):
		controlador_sol_luna.energia_maxima_sol = 1.34
		controlador_sol_luna.luz_sol.shadow_enabled = false
		controlador_sol_luna.luz_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		controlador_sol_luna.luz_sol.directional_shadow_max_distance = clampf(_distancia_renderizado * 0.25, 80.0, 220.0)
	if is_instance_valid(world_env_editor) and _env_editor:
		world_env_editor.environment = _env_editor
	_aplicar_config_rendimiento_editor()
	# Restaurar cámara, UI y marcadores del editor
	if is_instance_valid(controlador_spawn):
		controlador_spawn.visible = true
	if camara_editor:
		camara_editor.activa = true
		camara_editor.visible = true
		camara_editor.set_process(true)
		camara_editor.set_process_input(true)
		camara_editor.set_process_unhandled_input(true)
		var cam = camara_editor.obtener_camara()
		if cam:
			cam.current = true
			if controlador_terreno:
				controlador_terreno.bloqueado_en_prueba = false
				controlador_terreno.configurar_camara(cam)
	if ui_editor:
		ui_editor.visible = true
		ui_editor.mostrar_notificacion("Has vuelto al editor de mapas")
	if is_instance_valid(controlador_gasolineras):
		controlador_gasolineras.establecer_manejadores_visibles(_categoria_activa == "gasolinera")
	if is_instance_valid(controlador_concreto):
		controlador_concreto.establecer_visibilidad_manejadores(_categoria_activa == "concreto")
	if is_instance_valid(controlador_estacionamientos):
		controlador_estacionamientos.establecer_visibilidad_manejadores(_categoria_activa == "parqueo")
	if is_instance_valid(controlador_carreteras):
		var mostrar_puntos_vias := (_modo_camara_movil == "seleccionar") or (_categoria_activa == "vias" and _subherramienta_activa in ["conectar_vias", "equipamiento_vias", "demoler"])
		controlador_carreteras.establecer_visibilidad_manejadores_curva(mostrar_puntos_vias)
	if is_instance_valid(controlador_trafico):
		controlador_trafico.establecer_modo_trafico_visible(_categoria_activa == "trafico")
	_actualizar_visibilidad_cursores()

# ── GUARDAR Y CARGAR MAPAS (PERSISTENCIA COMPLETA) ───────────────────

func _activar_pipeta_en_cursor() -> void:
	if not _impacto_valido or not controlador_objetos:
		return
	var id_copiado := controlador_objetos.obtener_id_en_posicion(_pos_impacto_terreno, 8.0)
	if not id_copiado.is_empty():
		controlador_objetos.modo_demolicion = false
		controlador_objetos.seleccionar_objeto(id_copiado)
		ui_editor.mostrar_notificacion("💧 Pipeta: seleccionado '%s'" % id_copiado.replace("_", " ").capitalize())
	else:
		ui_editor.mostrar_notificacion("Apunta sobre un edificio o árbol para copiarlo con la pipeta")

func _cargar_mapa_inicial_hub() -> void:
	var ruta_hub: String = str(Engine.get_meta("nt_editor_mapa_ruta", ""))
	var nombre_hub: String = str(Engine.get_meta("nt_editor_mapa_nombre", ""))
	if not ruta_hub.is_empty():
		_ruta_mapa_actual = ruta_hub
		if not nombre_hub.is_empty():
			_nombre_mapa_actual = nombre_hub
		if FileAccess.file_exists(ruta_hub):
			cargar_mapa_desde_ruta(ruta_hub)
	var accion_colab: String = str(Engine.get_meta("nt_editor_colab_accion", ""))
	var codigo_colab: String = str(Engine.get_meta("nt_editor_colab_codigo", ""))
	Engine.set_meta("nt_editor_colab_accion", "")
	Engine.set_meta("nt_editor_colab_codigo", "")
	if colab_manager and not accion_colab.is_empty():
		if accion_colab == "crear":
			colab_manager.crear_sesion_online(_nombre_mapa_actual)
		elif accion_colab == "unirse" and not codigo_colab.is_empty():
			colab_manager.abrir_modal_colab()
			colab_manager.unirse_sesion_online(codigo_colab)
		elif accion_colab == "panel":
			colab_manager.abrir_modal_colab()
	if bool(Engine.get_meta("nt_jugar_directo", false)):
		Engine.set_meta("nt_jugar_directo", false)
		call_deferred("_on_iniciar_prueba")

func serializar_estado_mapa_dict(dir_terreno: String = "") -> Dictionary:
	var out := {
		"formato": "NT_MAP",
		"version": 2,
		"nombre": _nombre_mapa_actual,
		"autor": "EditorNuestraTierra",
		"hora_dia": hora_actual_editor,
		"terreno_dir": dir_terreno,
		"terreno_regiones": controlador_terreno.serializar_regiones_online() if controlador_terreno else [],
		"objetos": controlador_objetos.serializar_objetos(),
		"vegetacion_multimesh": controlador_objetos.serializar_vegetacion_multimesh(),
		"carreteras": controlador_carreteras.serializar_carreteras(),
		"equipamiento_vias": controlador_equipamiento.serializar_equipamiento() if controlador_equipamiento else [],
		"aceras_manuales": controlador_aceras.serializar_aceras() if controlador_aceras else [],
		"muros": controlador_muros.serializar_muros() if controlador_muros else [],
		"estacionamientos": controlador_estacionamientos.serializar_estacionamientos() if controlador_estacionamientos else [],
		"zonas_concreto": controlador_concreto.serializar_zonas() if controlador_concreto else [],
		"gasolineras": controlador_gasolineras.serializar_gasolineras() if controlador_gasolineras else [],
		"zonas_cs2": controlador_zonificacion.serializar_zonas() if controlador_zonificacion else [],
		"cuerpos_agua": controlador_agua.serializar_aguas() if controlador_agua else [],
		"spawn": controlador_spawn.serializar_spawn()
	}
	if not _descripcion_mapa_actual.is_empty():
		out["descripcion"] = _descripcion_mapa_actual
	if not _portada_url_actual.is_empty():
		out["portada_url"] = _portada_url_actual
	if not _id_mapa_publicado.is_empty():
		out["id_mapa_publicado"] = _id_mapa_publicado
	if not _categoria_publicada.is_empty():
		out["categoria_publicada"] = _categoria_publicada
	if not _autor_uid_publicado.is_empty():
		out["autor_uid_publicado"] = _autor_uid_publicado
	if _fecha_publicado > 0:
		out["fecha_publicado"] = _fecha_publicado
	return out

func aplicar_estado_mapa_dict(datos: Dictionary, cargar_terreno_disco: bool = true, ruta_archivo: String = "") -> void:
	if datos.has("nombre"):
		_nombre_mapa_actual = str(datos["nombre"])
	if datos.has("descripcion"):
		_descripcion_mapa_actual = str(datos["descripcion"])
	if datos.has("portada_url"):
		_portada_url_actual = str(datos["portada_url"])
	if datos.has("id_mapa_publicado"):
		_id_mapa_publicado = str(datos["id_mapa_publicado"])
	if datos.has("categoria_publicada"):
		_categoria_publicada = str(datos["categoria_publicada"])
	if datos.has("autor_uid_publicado"):
		_autor_uid_publicado = str(datos["autor_uid_publicado"])
	if datos.has("fecha_publicado"):
		_fecha_publicado = int(datos["fecha_publicado"])
	if cargar_terreno_disco:
		var dir_terreno := str(datos.get("terreno_dir", ""))
		if dir_terreno.is_empty() and not ruta_archivo.is_empty():
			dir_terreno = ruta_archivo.get_basename() + "_terreno"
		if controlador_terreno and not dir_terreno.is_empty():
			controlador_terreno.cargar_terreno(dir_terreno)
	if controlador_terreno and datos.has("terreno_regiones") and datos["terreno_regiones"] is Array:
		controlador_terreno.asegurar_regiones_online(datos["terreno_regiones"])
	if datos.has("carreteras"):
		controlador_carreteras.deserializar_carreteras(datos["carreteras"])
	if datos.has("equipamiento_vias") and controlador_equipamiento:
		controlador_equipamiento.deserializar_equipamiento(datos["equipamiento_vias"])
	if datos.has("aceras_manuales") and controlador_aceras and datos["aceras_manuales"] is Array:
		controlador_aceras.deserializar_aceras(datos["aceras_manuales"])
	if datos.has("muros") and controlador_muros and datos["muros"] is Array:
		controlador_muros.deserializar_muros(datos["muros"])
	if datos.has("estacionamientos") and controlador_estacionamientos and datos["estacionamientos"] is Array:
		controlador_estacionamientos.deserializar_estacionamientos(datos["estacionamientos"])
	if datos.has("zonas_concreto") and controlador_concreto and datos["zonas_concreto"] is Array:
		controlador_concreto.deserializar_zonas(datos["zonas_concreto"])
	if datos.has("gasolineras") and controlador_gasolineras and datos["gasolineras"] is Array:
		controlador_gasolineras.deserializar_gasolineras(datos["gasolineras"])
	if datos.has("zonas_cs2") and controlador_zonificacion and datos["zonas_cs2"] is Array:
		controlador_zonificacion.deserializar_zonas(datos["zonas_cs2"])
	var pos_prioridad := Vector3.INF
	if datos.has("spawn"):
		controlador_spawn.deserializar_spawn(datos["spawn"])
		pos_prioridad = controlador_spawn.obtener_posicion()
		if camara_editor and controlador_spawn:
			camara_editor.enfocar_punto(pos_prioridad + Vector3(0.0, 4.0, 0.0))
	if datos.has("objetos"):
		var lista_obj: Array = datos["objetos"] if datos["objetos"] is Array else []
		if lista_obj.size() > 15 and controlador_objetos.has_method("deserializar_objetos_progresivo"):
			if ui_editor:
				ui_editor.mostrar_notificacion("Cargando %d objetos (cercanos primero)..." % lista_obj.size())
			controlador_objetos.deserializar_objetos_progresivo(lista_obj, func(act: int, tot: int):
				if ui_editor and act == tot:
					ui_editor.mostrar_notificacion("¡Mapa cargado (%d objetos)!" % tot)
			, 10, 3, pos_prioridad)
		else:
			controlador_objetos.deserializar_objetos(lista_obj)
	if datos.has("vegetacion_multimesh") and datos["vegetacion_multimesh"] is Dictionary:
		var dic_veg: Dictionary = datos["vegetacion_multimesh"]
		if not dic_veg.is_empty() and controlador_objetos.has_method("deserializar_vegetacion_multimesh_progresivo"):
			controlador_objetos.deserializar_vegetacion_multimesh_progresivo(dic_veg)
		else:
			controlador_objetos.deserializar_vegetacion_multimesh(dic_veg)
	if datos.has("cuerpos_agua") and controlador_agua:
		controlador_agua.deserializar_aguas(datos["cuerpos_agua"])
	if datos.has("hora_dia"):
		_cambiar_hora_dia(int(datos["hora_dia"]))
	if not cargar_terreno_disco and datos.has("terreno_heights"):
		if controlador_terreno and controlador_terreno.has_method("aplicar_alturas_online"):
			controlador_terreno.aplicar_alturas_online(datos["terreno_heights"])
	elif not cargar_terreno_disco and controlador_carreteras and not controlador_carreteras._puntos_creados.is_empty():
		controlador_carreteras.nivelar_terreno_bajo_carreteras()

func guardar_mapa() -> void:
	var dir_mapas = "user://mapas"
	if not DirAccess.dir_exists_absolute(dir_mapas):
		DirAccess.make_dir_recursive_absolute(dir_mapas)
		
	var ruta_ntmap = _ruta_mapa_actual if not _ruta_mapa_actual.is_empty() else (dir_mapas + "/mapa_guardado.ntmap")
	_ruta_mapa_actual = ruta_ntmap
	var dir_terreno := ruta_ntmap.get_basename() + "_terreno"
	var terreno_ok := false
	if controlador_terreno:
		terreno_ok = controlador_terreno.guardar_terreno(dir_terreno)

	var datos := serializar_estado_mapa_dict(dir_terreno if terreno_ok else "")
	
	var file = FileAccess.open_compressed(ruta_ntmap, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if not file:
		file = FileAccess.open(ruta_ntmap, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(datos))
		file.close()
		_cambios_sin_guardar = false
		if ui_editor and ui_editor.has_method("actualizar_estado_guardado"):
			ui_editor.actualizar_estado_guardado(false)
		_guardar_miniatura_mapa(ruta_ntmap)
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.sincronizar_ahora("Guardó el mapa")
		ui_editor.mostrar_notificacion("¡Mapa guardado en %s!" % ruta_ntmap.get_file())
	else:
		push_error("Error al abrir archivo para guardar mapa: %s (err=%d)" % [ruta_ntmap, FileAccess.get_open_error()])
		ui_editor.mostrar_notificacion("Error al guardar mapa.")

func cargar_mapa() -> void:
	var dir_mapas = "user://mapas"
	var ruta_archivo = _ruta_mapa_actual if (not _ruta_mapa_actual.is_empty() and FileAccess.file_exists(_ruta_mapa_actual)) else (dir_mapas + "/mapa_guardado.ntmap")
	if not FileAccess.file_exists(ruta_archivo):
		ruta_archivo = dir_mapas + "/mapa_guardado.json"
		if not FileAccess.file_exists(ruta_archivo):
			ui_editor.mostrar_notificacion("No se encontró ningún mapa guardado (.ntmap).")
			return
	cargar_mapa_desde_ruta(ruta_archivo)

func _leer_texto_ntmap(ruta_archivo: String) -> String:
	var f_comp = FileAccess.open_compressed(ruta_archivo, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f_comp:
		var txt_c := f_comp.get_as_text()
		f_comp.close()
		if txt_c.strip_edges().begins_with("{"):
			return txt_c
	var f_plain = FileAccess.open(ruta_archivo, FileAccess.READ)
	if f_plain:
		var txt_p := f_plain.get_as_text()
		f_plain.close()
		return txt_p
	return ""

func cargar_mapa_desde_ruta(ruta_archivo: String) -> void:
	if not FileAccess.file_exists(ruta_archivo):
		return
	var texto := _leer_texto_ntmap(ruta_archivo)
	if texto.is_empty():
		return
	
	var json = JSON.new()
	if json.parse(texto) == OK:
		var datos = json.data
		if datos is Dictionary:
			_ruta_mapa_actual = ruta_archivo
			aplicar_estado_mapa_dict(datos, true, ruta_archivo)
			ui_editor.mostrar_notificacion("¡Mapa '%s' cargado!" % _nombre_mapa_actual)

func _capturar_snap_vias_dict() -> Dictionary:
	if not controlador_carreteras:
		return {}
	return {
		"vias": controlador_carreteras.serializar_carreteras(),
		"equip": controlador_equipamiento.serializar_equipamiento() if controlador_equipamiento else []
	}

func _guardar_snapshot_vias() -> void:
	if not controlador_carreteras or _ignorar_registro_undo:
		return
	var snap_antes := _capturar_snap_vias_dict()
	call_deferred("_confirmar_snapshot_vias_undo", snap_antes)

var _ignorar_registro_undo: bool = false
var _cambios_sin_guardar: bool = false
var _timer_autoguardado: Timer = null

func _iniciar_autoguardado() -> void:
	_timer_autoguardado = Timer.new()
	_timer_autoguardado.wait_time = 120.0
	_timer_autoguardado.one_shot = false
	_timer_autoguardado.autostart = true
	_timer_autoguardado.timeout.connect(func():
		if _cambios_sin_guardar and not modo_prueba.en_prueba and not _en_modo_multijugador:
			guardar_mapa()
			if ui_editor:
				ui_editor.mostrar_notificacion("Autoguardado completado")
	)
	add_child(_timer_autoguardado)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _cambios_sin_guardar and not modo_prueba.en_prueba and not _en_modo_multijugador:
			guardar_mapa()

func _marcar_cambios_sin_guardar() -> void:
	_cambios_sin_guardar = true


func _conectar_objeto_a_carretera_cercana() -> void:
	if not controlador_objetos or not is_instance_valid(controlador_objetos.objeto_seleccionado):
		ui_editor.mostrar_notificacion("Selecciona primero la Fábrica de Mensajería.")
		return
	if not controlador_carreteras or not controlador_carreteras.road_container or not is_instance_valid(controlador_carreteras.road_container):
		ui_editor.mostrar_notificacion("No hay carreteras en el mapa para conectar.")
		return

	var obj: Node3D = controlador_objetos.objeto_seleccionado
	var pt_cen := obj.get_node_or_null("PuntoConexionCarretera") as Node3D
	var pt_izq := obj.get_node_or_null("PuntoConexionIzq") as Node3D
	var pt_der := obj.get_node_or_null("PuntoConexionDer") as Node3D
	if not pt_cen:
		ui_editor.mostrar_notificacion("Este objeto no tiene punto de conexión vial.")
		return

	var p_ent: Vector3 = pt_cen.global_position
	var p_izq_w: Vector3 = pt_izq.global_position if pt_izq else (p_ent - obj.global_transform.basis.x * 6.0)
	var p_der_w: Vector3 = pt_der.global_position if pt_der else (p_ent + obj.global_transform.basis.x * 6.0)

	var mejor_pt := Vector3.ZERO
	var mejor_dist := 260.0
	var mejor_ancho := 8.8
	var encontro := false
	for seg_obj in controlador_carreteras.road_container.get_segments():
		var seg := seg_obj as Node3D
		if not is_instance_valid(seg):
			continue
		var curva: Curve3D = seg.get("curve") as Curve3D
		if not curva:
			continue
		var local_p: Vector3 = seg.to_local(p_ent) if seg.is_inside_tree() else (p_ent - seg.position)
		var closest_local: Vector3 = curva.get_closest_point(local_p)
		var closest_world: Vector3 = seg.to_global(closest_local) if seg.is_inside_tree() else (seg.position + closest_local)
		var d := p_ent.distance_to(closest_world)
		if d < mejor_dist:
			mejor_dist = d
			mejor_pt = closest_world
			if controlador_carreteras.has_method("_obtener_ancho_via_punto") and seg.get("start_point") != null:
				mejor_ancho = float(controlador_carreteras._obtener_ancho_via_punto(seg.get("start_point")))
			encontro = true

	if not encontro:
		ui_editor.mostrar_notificacion("No se encontró ninguna carretera cercana (máx. 260 m).")
		return

	var prev := obj.get_node_or_null("ConexionCarretera")
	if prev:
		obj.remove_child(prev)
		prev.queue_free()

	var cont := Node3D.new()
	cont.name = "ConexionCarretera"
	obj.add_child(cont)

	# Construir rampa asfaltada acampanada en espacio local de obj
	var p0_c := obj.to_local(p_ent)
	var p0_l := obj.to_local(p_izq_w)
	var p0_r := obj.to_local(p_der_w)
	var p_via_l := obj.to_local(mejor_pt)

	var dir_tot := Vector3(p_via_l.x - p0_c.x, 0.0, p_via_l.z - p0_c.z)
	if dir_tot.length() < 0.6:
		ui_editor.mostrar_notificacion("✓ La salida ya está pegada a la carretera.")
		return

	var dir_xz := dir_tot.normalized()
	var recorte := maxf(0.0, mejor_ancho * 0.5 - 0.35)
	var dist_util := maxf(1.2, dir_tot.length() - recorte)
	var p_dest := p0_c + dir_xz * dist_util
	p_dest.y = p_via_l.y + 0.03

	var right := Vector3.UP.cross(dir_xz).normalized()
	var hw_base := maxf(5.5, p0_l.distance_to(p0_r) * 0.50)
	var flare := minf(3.6, dist_util * 0.38)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 6
	var pts_l: Array[Vector3] = []
	var pts_r: Array[Vector3] = []
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var c_t := p0_c.lerp(p_dest, t)
		var hw_t := hw_base + flare * (t * t)
		pts_l.append(c_t - right * hw_t)
		pts_r.append(c_t + right * hw_t)

	for i in range(segs):
		var a0 := pts_l[i]; var b0 := pts_r[i]
		var a1 := pts_l[i + 1]; var b1 := pts_r[i + 1]
		var v0 := float(i) * (dist_util / float(segs)) / 4.0
		var v1 := float(i + 1) * (dist_util / float(segs)) / 4.0
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(a0)
		st.set_uv(Vector2(3.0, v0)); st.add_vertex(b0)
		st.set_uv(Vector2(3.0, v1)); st.add_vertex(b1)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(a0)
		st.set_uv(Vector2(3.0, v1)); st.add_vertex(b1)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(a1)

	var mesh_via := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "MallaConexionAsfalto"
	mi.mesh = mesh_via
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_albedo.png"):
		mat.albedo_texture = load("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_albedo.png")
	if ResourceLoader.exists("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_normal.png"):
		mat.normal_enabled = true
		mat.normal_texture = load("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_normal.png")
	if ResourceLoader.exists("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_roughness.png"):
		mat.roughness_texture = load("res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_roughness.png")
	mi.material_override = mat
	cont.add_child(mi)

	var sb := StaticBody3D.new()
	sb.name = "ColisionConexionAsfalto"
	var cs := CollisionShape3D.new()
	cs.shape = mesh_via.create_trimesh_shape()
	sb.add_child(cs)
	cont.add_child(sb)

	_adaptar_terreno_bajo_fabrica(obj)
	_adaptar_terreno_conexion_via(p_ent, obj.to_global(p_dest), hw_base, hw_base + flare)
	_marcar_cambios_sin_guardar()
	ui_editor.mostrar_notificacion("✓ Conectado a la carretera más cercana (%.1f m)" % mejor_dist)


func _adaptar_terreno_bajo_fabrica(obj: Node3D) -> void:
	if not is_instance_valid(obj) or not controlador_terreno or not controlador_terreno.terrain or not controlador_terreno.terrain.data:
		return
	var terrain = controlador_terreno.terrain
	var t_data = terrain.data
	var y_base := obj.global_position.y - 0.25

	var esquinas_local: Array[Vector3] = [
		Vector3(-13.5, 0.0, -10.2),
		Vector3(36.5, 0.0, -10.2),
		Vector3(36.5, 0.0, 23.6),
		Vector3(-13.5, 0.0, 23.6),
	]
	var poly := PackedVector2Array()
	var min_x := INF; var max_x := -INF
	var min_z := INF; var max_z := -INF
	for el: Vector3 in esquinas_local:
		var ew: Vector3 = obj.to_global(el)
		poly.append(Vector2(ew.x, ew.z))
		min_x = minf(min_x, ew.x); max_x = maxf(max_x, ew.x)
		min_z = minf(min_z, ew.z); max_z = maxf(max_z, ew.z)

	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var margin := 1.5
	var falloff := 5.0
	var pad := margin + falloff + vs * 2.0
	var min_xz := Vector3(min_x - pad, 0.0, min_z - pad).snapped(Vector3(vs, 0.0, vs))
	var max_xz := Vector3(max_x + pad, 0.0, max_z + pad).snapped(Vector3(vs, 0.0, vs)) + Vector3(vs, 0.0, vs)

	var modificado := false
	var x := min_xz.x
	while x <= max_xz.x:
		var z := min_xz.z
		while z <= max_xz.z:
			var wp := Vector3(x, 0.0, z)
			if t_data.has_regionp(wp):
				var curr_h: float = t_data.get_height(wp)
				if not is_nan(curr_h):
					var p2 := Vector2(x, z)
					var dentro := Geometry2D.is_point_in_polygon(p2, poly)
					var dist := 0.0
					if not dentro:
						dist = INF
						for i in range(poly.size()):
							var q := Geometry2D.get_closest_point_to_segment(p2, poly[i], poly[(i + 1) % poly.size()])
							dist = minf(dist, p2.distance_to(q))
					if dist <= margin:
						if absf(curr_h - y_base) > 0.015:
							t_data.set_height(wp, y_base)
							modificado = true
					elif dist <= margin + falloff:
						var t := (dist - margin) / falloff
						var factor := t * t * (3.0 - 2.0 * t)
						var desired := lerpf(y_base, curr_h, factor)
						if absf(curr_h - desired) > 0.015:
							t_data.set_height(wp, desired)
							modificado = true
			z += vs
		x += vs

	if modificado:
		t_data.update_maps(3)
		t_data.calc_height_range()
		if controlador_terreno.has_signal("terreno_modificado"):
			controlador_terreno.terreno_modificado.emit()


func _adaptar_terreno_conexion_via(p_ini: Vector3, p_fin: Vector3, hw_ini: float, hw_fin: float) -> void:
	if not controlador_terreno or not controlador_terreno.terrain or not controlador_terreno.terrain.data:
		return
	var terrain = controlador_terreno.terrain
	var t_data = terrain.data
	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0

	var p2_ini := Vector2(p_ini.x, p_ini.z)
	var p2_fin := Vector2(p_fin.x, p_fin.z)
	var seg_vec := p2_fin - p2_ini
	var seg_len_sq := seg_vec.length_squared()
	if seg_len_sq < 0.01:
		return

	var falloff := 3.5
	var pad := maxf(hw_ini, hw_fin) + falloff + vs * 2.0
	var min_x := minf(p2_ini.x, p2_fin.x) - pad
	var max_x := maxf(p2_ini.x, p2_fin.x) + pad
	var min_z := minf(p2_ini.y, p2_fin.y) - pad
	var max_z := maxf(p2_ini.y, p2_fin.y) + pad
	var min_xz := Vector3(min_x, 0.0, min_z).snapped(Vector3(vs, 0.0, vs))
	var max_xz := Vector3(max_x, 0.0, max_z).snapped(Vector3(vs, 0.0, vs)) + Vector3(vs, 0.0, vs)

	var modificado := false
	var x := min_xz.x
	while x <= max_xz.x:
		var z := min_xz.z
		while z <= max_xz.z:
			var wp := Vector3(x, 0.0, z)
			if t_data.has_regionp(wp):
				var curr_h: float = t_data.get_height(wp)
				if not is_nan(curr_h):
					var p2 := Vector2(x, z)
					var t_proj := clampf((p2 - p2_ini).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
					var q := p2_ini + seg_vec * t_proj
					var dist_eje := p2.distance_to(q)
					var hw_t := lerpf(hw_ini, hw_fin, t_proj * t_proj) + 0.5
					var h_target := lerpf(p_ini.y - 0.25, p_fin.y - 0.14, t_proj)
					if dist_eje <= hw_t:
						if absf(curr_h - h_target) > 0.015:
							t_data.set_height(wp, h_target)
							modificado = true
					elif dist_eje <= hw_t + falloff:
						var f := (dist_eje - hw_t) / falloff
						var s := f * f * (3.0 - 2.0 * f)
						var desired := lerpf(h_target, curr_h, s)
						if absf(curr_h - desired) > 0.015:
							t_data.set_height(wp, desired)
							modificado = true
			z += vs
		x += vs

	if modificado:
		t_data.update_maps(3)
		t_data.calc_height_range()
		if controlador_terreno.has_signal("terreno_modificado"):
			controlador_terreno.terreno_modificado.emit()
	if ui_editor and ui_editor.has_method("actualizar_estado_guardado"):
		ui_editor.actualizar_estado_guardado(true)

func _guardar_miniatura_mapa(ruta_ntmap: String) -> void:
	if not is_inside_tree() or not get_viewport():
		return
	var tex := get_viewport().get_texture()
	if not tex:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	img.save_jpg(ruta_ntmap.get_basename() + "_thumb.jpg", 0.78)

func _validar_spawn_antes_de_jugar() -> void:
	if not controlador_spawn or not controlador_terreno:
		return
	var pos_s: Vector3 = controlador_spawn.obtener_posicion()
	var h_t: float = controlador_terreno.obtener_altura(pos_s)
	if not is_nan(h_t) and pos_s.y < h_t + 0.15:
		controlador_spawn.posicionar_spawn(Vector3(pos_s.x, h_t + 0.35, pos_s.z))
		if ui_editor:
			ui_editor.mostrar_notificacion("Spawn ajustado sobre el terreno")

func _on_terreno_pintura_completada(snap_antes: Dictionary, snap_despues: Dictionary) -> void:
	if _ignorar_registro_undo or snap_antes.is_empty():
		return
	_marcar_cambios_sin_guardar()
	_undo_redo.create_action("Pintar terreno")
	_undo_redo.add_do_method(func(): controlador_terreno.restaurar_snapshot_pintura(snap_despues))
	_undo_redo.add_undo_method(func(): controlador_terreno.restaurar_snapshot_pintura(snap_antes))
	_undo_redo.commit_action(false)

func _confirmar_snapshot_vias_undo(snap_antes: Dictionary) -> void:
	if not controlador_carreteras or _ignorar_registro_undo:
		return
	var snap_despues := {
		"vias": controlador_carreteras.serializar_carreteras(),
		"equip": controlador_equipamiento.serializar_equipamiento() if controlador_equipamiento else []
	}
	if JSON.stringify(snap_antes) == JSON.stringify(snap_despues):
		return
	_undo_redo.create_action("Editar vías")
	_undo_redo.add_do_method(func():
		_ignorar_registro_undo = true
		controlador_carreteras.deserializar_carreteras(snap_despues["vias"])
		if controlador_equipamiento:
			controlador_equipamiento.deserializar_equipamiento(snap_despues["equip"])
		_ignorar_registro_undo = false
	)
	_undo_redo.add_undo_method(func():
		_ignorar_registro_undo = true
		controlador_carreteras.deserializar_carreteras(snap_antes["vias"])
		if controlador_equipamiento:
			controlador_equipamiento.deserializar_equipamiento(snap_antes["equip"])
		_ignorar_registro_undo = false
	)
	_undo_redo.commit_action(false)
	_marcar_cambios_sin_guardar()
	if colab_manager and colab_manager.sesion_activa:
		colab_manager.notificar_cambio_categoria("vias", "Editó vías")

func _on_terreno_trazo_completado(snap_antes: Dictionary, snap_despues: Dictionary) -> void:
	if _ignorar_registro_undo or snap_antes.is_empty():
		return
	_undo_redo.create_action("Modificar terreno")
	_undo_redo.add_do_method(func():
		controlador_terreno.restaurar_snapshot_altura(snap_despues)
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.registrar_terreno_delta(snap_despues)
	)
	_undo_redo.add_undo_method(func():
		controlador_terreno.restaurar_snapshot_altura(snap_antes)
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.registrar_terreno_delta(snap_antes)
	)
	_undo_redo.commit_action(false)
	_marcar_cambios_sin_guardar()
	if colab_manager and colab_manager.sesion_activa:
		colab_manager.registrar_terreno_delta(snap_despues)
		colab_manager.notificar_cambio_categoria("terreno", "Modificó terreno")

func _registrar_objeto_colocado_undo(obj: Node3D, titulo: String) -> void:
	if not is_instance_valid(obj) or _ignorar_registro_undo:
		return
	var antes = _capturar_estado_categoria("objetos")
	# El objeto ya fue agregado, así que buscamos su diccionario serializado para poder recrearlo si otros sincronizaron
	var item_dict: Dictionary = {}
	if antes is Array and not antes.is_empty():
		item_dict = antes[antes.size() - 1]
	_undo_redo.create_action(titulo)
	_undo_redo.add_do_method(func():
		if is_instance_valid(obj):
			obj.visible = true
		elif not item_dict.is_empty():
			var lista := controlador_objetos.serializar_objetos()
			lista.append(item_dict)
			controlador_objetos.deserializar_objetos(lista)
	)
	_undo_redo.add_undo_method(func():
		if is_instance_valid(obj):
			controlador_objetos._objetos_en_escena.erase(obj)
			obj.queue_free()
		elif not item_dict.is_empty():
			var lista := controlador_objetos.serializar_objetos()
			var clave := JSON.stringify(item_dict)
			for i in range(lista.size() - 1, -1, -1):
				if JSON.stringify(lista[i]) == clave:
					lista.remove_at(i)
					break
			controlador_objetos.deserializar_objetos(lista)
	)
	_undo_redo.commit_action(false)
	_marcar_cambios_sin_guardar()
	if colab_manager and colab_manager.sesion_activa:
		colab_manager.notificar_cambio_categoria("objetos", titulo)

func _capturar_estado_categoria(cat: String) -> Variant:
	match cat:
		"objetos":
			return controlador_objetos.serializar_objetos() if controlador_objetos else []
		"vegetacion_multimesh":
			return controlador_objetos.serializar_vegetacion_multimesh() if controlador_objetos else {}
		"zonas_rojas_arboleda":
			return controlador_objetos.serializar_zonas_rojas() if controlador_objetos else []
		"muros":
			return controlador_muros.serializar_muros() if controlador_muros else []
		"estacionamientos":
			return controlador_estacionamientos.serializar_estacionamientos() if controlador_estacionamientos else []
		"zonas_concreto":
			return controlador_concreto.serializar_zonas() if controlador_concreto else []
		"gasolineras":
			return controlador_gasolineras.serializar_gasolineras() if controlador_gasolineras else []
		"cuerpos_agua":
			return controlador_agua.serializar_aguas() if controlador_agua else []
	return []

func _aplicar_estado_categoria(cat: String, estado) -> void:
	match cat:
		"objetos":
			if controlador_objetos and estado is Array:
				controlador_objetos.deserializar_objetos(estado)
		"vegetacion_multimesh":
			if controlador_objetos and estado is Dictionary:
				controlador_objetos.deserializar_vegetacion_multimesh(estado)
		"zonas_rojas_arboleda":
			if controlador_objetos and estado is Array:
				controlador_objetos.deserializar_zonas_rojas(estado)
				if ui_editor:
					ui_editor.actualizar_contador_zona_roja(controlador_objetos.obtener_cantidad_zonas_rojas())
		"muros":
			if controlador_muros and estado is Array:
				controlador_muros.deserializar_muros(estado)
		"estacionamientos":
			if controlador_estacionamientos and estado is Array:
				controlador_estacionamientos.deserializar_estacionamientos(estado)
		"zonas_concreto":
			if controlador_concreto and estado is Array:
				controlador_concreto.deserializar_zonas(estado)
		"gasolineras":
			if controlador_gasolineras and estado is Array:
				controlador_gasolineras.deserializar_gasolineras(estado)
		"cuerpos_agua":
			if controlador_agua and estado is Array:
				controlador_agua.deserializar_aguas(estado)

func _registrar_diff_categoria(titulo: String, cat: String, antes, despues) -> void:
	if _ignorar_registro_undo:
		return
	if JSON.stringify(antes) == JSON.stringify(despues):
		return
	if antes is Array and despues is Array:
		var claves_antes: Dictionary = {}
		for it in antes:
			claves_antes[JSON.stringify(it)] = true
		var claves_desp: Dictionary = {}
		for it in despues:
			claves_desp[JSON.stringify(it)] = true
		var agregados: Array = []
		for it in despues:
			if not claves_antes.has(JSON.stringify(it)):
				agregados.append(it)
		var eliminados: Array = []
		for it in antes:
			if not claves_desp.has(JSON.stringify(it)):
				eliminados.append(it)
		_undo_redo.create_action(titulo)
		_undo_redo.add_do_method(func():
			var actual = _capturar_estado_categoria(cat)
			if actual is Array:
				_aplicar_diff_array(cat, actual, eliminados, agregados)
		)
		_undo_redo.add_undo_method(func():
			var actual = _capturar_estado_categoria(cat)
			if actual is Array:
				_aplicar_diff_array(cat, actual, agregados, eliminados)
		)
		_undo_redo.commit_action(false)
	else:
		_undo_redo.create_action(titulo)
		_undo_redo.add_do_method(func(): _aplicar_estado_categoria(cat, despues))
		_undo_redo.add_undo_method(func(): _aplicar_estado_categoria(cat, antes))
		_undo_redo.commit_action(false)
	_marcar_cambios_sin_guardar()
	if colab_manager and colab_manager.sesion_activa:
		colab_manager.notificar_cambio_categoria(cat, titulo)

func _aplicar_diff_array(cat: String, actual: Array, quitar: Array, poner: Array) -> void:
	var res := actual.duplicate()
	for q in quitar:
		var ck := JSON.stringify(q)
		for i in range(res.size() - 1, -1, -1):
			if JSON.stringify(res[i]) == ck:
				res.remove_at(i)
				break
	for p in poner:
		res.append(p)
	_aplicar_estado_categoria(cat, res)

func _deshacer_accion() -> void:
	if _undo_redo.has_undo():
		_ignorar_registro_undo = true
		_undo_redo.undo()
		_ignorar_registro_undo = false
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_local("Deshizo una acción")
		ui_editor.mostrar_notificacion("Acción deshecha.")
	elif not _historial_vias_undo.is_empty():
		var actual := {
			"vias": controlador_carreteras.serializar_carreteras(),
			"equip": controlador_equipamiento.serializar_equipamiento() if controlador_equipamiento else []
		}
		_historial_vias_redo.append(actual)
		var prev: Dictionary = _historial_vias_undo.pop_back()
		controlador_carreteras.deserializar_carreteras(prev.get("vias", []))
		if controlador_equipamiento:
			controlador_equipamiento.deserializar_equipamiento(prev.get("equip", []))
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_local("Deshizo acción vial")
		ui_editor.mostrar_notificacion("Acción vial deshecha.")
	else:
		controlador_carreteras.deshacer_ultimo_punto()
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_local("Deshizo punto de vía")
		ui_editor.mostrar_notificacion("Último punto de vía deshecho.")

func _rehacer_accion() -> void:
	if _undo_redo.has_redo():
		_ignorar_registro_undo = true
		_undo_redo.redo()
		_ignorar_registro_undo = false
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_local("Rehizo una acción")
		ui_editor.mostrar_notificacion("Acción rehecha.")
	elif not _historial_vias_redo.is_empty():
		var actual := {
			"vias": controlador_carreteras.serializar_carreteras(),
			"equip": controlador_equipamiento.serializar_equipamiento() if controlador_equipamiento else []
		}
		_historial_vias_undo.append(actual)
		var sig: Dictionary = _historial_vias_redo.pop_back()
		controlador_carreteras.deserializar_carreteras(sig.get("vias", []))
		if controlador_equipamiento:
			controlador_equipamiento.deserializar_equipamiento(sig.get("equip", []))
		if colab_manager and colab_manager.sesion_activa:
			colab_manager.notificar_cambio_local("Rehizo acción vial")
		ui_editor.mostrar_notificacion("Acción vial rehecha.")
	else:
		ui_editor.mostrar_notificacion("No hay acciones por rehacer.")

func _aplicar_hora_solar_ia(hora_solar: float) -> void:
	# El .ntdsl usa hora solar 0..24; el editor guarda 4 presets (0..3).
	var h := clampf(hora_solar, 0.0, 24.0)
	var opciones := [6.5, 12.0, 18.25, 22.5]
	var mejor_idx := 0
	var mejor_dist := 999.0
	for idx in range(opciones.size()):
		var d: float = absf(h - float(opciones[idx]))
		if d < mejor_dist:
			mejor_dist = d
			mejor_idx = idx
	_cambiar_hora_dia(mejor_idx)

func _cambiar_hora_dia(hora: int) -> void:
	hora_actual_editor = hora
	if _sky_mat_editor:
		match hora:
			0: # Amanecer
				_sky_mat_editor.sky_top_color = Color(0.26, 0.36, 0.58, 1.0)
				_sky_mat_editor.sky_horizon_color = Color(0.86, 0.62, 0.44, 1.0)
			1: # Mediodía
				_sky_mat_editor.sky_top_color = Color(0.20, 0.44, 0.76, 1.0)
				_sky_mat_editor.sky_horizon_color = Color(0.62, 0.76, 0.88, 1.0)
			2: # Atardecer
				_sky_mat_editor.sky_top_color = Color(0.18, 0.22, 0.42, 1.0)
				_sky_mat_editor.sky_horizon_color = Color(0.90, 0.52, 0.24, 1.0)
			3: # Noche
				_sky_mat_editor.sky_top_color = Color(0.03, 0.04, 0.08, 1.0)
				_sky_mat_editor.sky_horizon_color = Color(0.06, 0.09, 0.16, 1.0)
	
	if controlador_sol_luna:
		match hora:
			0: # Amanecer (06:30)
				controlador_sol_luna.hora_actual = 6.5
				_actualizar_luces_nocturnas(false)
				ui_editor.mostrar_notificacion("Hora cambiada: 🌅 Amanecer (06:30)")
			1: # Mediodía (12:00)
				controlador_sol_luna.hora_actual = 12.0
				_actualizar_luces_nocturnas(false)
				ui_editor.mostrar_notificacion("Hora cambiada: ☀️ Mediodía (12:00)")
			2: # Atardecer (18:15)
				controlador_sol_luna.hora_actual = 18.25
				_actualizar_luces_nocturnas(false)
				ui_editor.mostrar_notificacion("Hora cambiada: 🌇 Atardecer (18:15)")
			3: # Noche (22:00)
				controlador_sol_luna.hora_actual = 22.5
				_actualizar_luces_nocturnas(true)
				ui_editor.mostrar_notificacion("Hora cambiada: 🌙 Noche (22:30) — Alumbrado encendido")
	else:
		var sol = find_child("DirectionalLight3D", true, false) as DirectionalLight3D
		if sol:
			match hora:
				0: sol.rotation_degrees = Vector3(-15.0, 75.0, 0.0)
				1: sol.rotation_degrees = Vector3(-65.0, 45.0, 0.0)
				2: sol.rotation_degrees = Vector3(-12.0, -80.0, 0.0)
				3: sol.rotation_degrees = Vector3(45.0, 45.0, 0.0)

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

func _abrir_disenador_casa_modular(editar_sel: bool) -> void:
	var cfg := controlador_objetos.config_casa_modular_actual.duplicate(true)
	if editar_sel and controlador_objetos.objeto_seleccionado and controlador_objetos.objeto_seleccionado.get_meta("es_casa_modular", false):
		cfg = controlador_objetos.objeto_seleccionado.get_meta("config_casa", cfg).duplicate(true)

	var disenador := UIDisenadorCasaModular.new()
	ui_editor.add_child(disenador)
	disenador.abrir_con_config(cfg)
	disenador.casa_confirmada.connect(func(nueva_cfg: Dictionary):
		if editar_sel and controlador_objetos.aplicar_config_a_casa_seleccionada(nueva_cfg):
			ui_editor.mostrar_notificacion("Casa modular actualizada.")
		else:
			controlador_objetos.establecer_config_casa_modular(nueva_cfg)
			_categoria_activa = "ciudad"
			_subherramienta_activa = "casa_modular"
			ui_editor.mostrar_notificacion("Casa modular lista. Toca el mapa para colocarla.")
	)

func _on_variacion_garaje_cambiada(nuevo_id: String) -> void:
	controlador_objetos.seleccionar_objeto(nuevo_id)
	var obj_objetivo: Node3D = null
	if is_instance_valid(controlador_objetos.objeto_seleccionado):
		var id_sel := str(controlador_objetos.objeto_seleccionado.get_meta("id_modelo", ""))
		if id_sel in ["garaje_camiones", "garaje_doble", "garaje_terminal", "garaje_moderno"]:
			obj_objetivo = controlador_objetos.objeto_seleccionado
	if not is_instance_valid(obj_objetivo) and has_meta("ultimo_garaje_colocado"):
		var ult = get_meta("ultimo_garaje_colocado")
		if ult is Node3D and is_instance_valid(ult):
			obj_objetivo = ult
	if is_instance_valid(obj_objetivo):
		var nuevo_obj := controlador_objetos.reemplazar_objeto_en_sitio(obj_objetivo, nuevo_id)
		if is_instance_valid(nuevo_obj):
			set_meta("ultimo_garaje_colocado", nuevo_obj)
			ui_editor.mostrar_notificacion("✓ Variación cambiada: %s" % nuevo_id.replace("_", " ").capitalize())


func _on_generar_mapa_ia_solicitado(codigo: String, on_progreso: Callable, on_fin: Callable) -> void:
	const CompiladorES = preload("res://mundo/editor_mapas/CompiladorMapaES.gd")
	var res: Dictionary = CompiladorES.compilar_dict(codigo)
	var errores: Array = res.get("errores", [])
	var avisos: Array = res.get("avisos", [])
	var mapa: Dictionary = res.get("mapa", {})
	if mapa.is_empty():
		on_fin.call(false, "Error al compilar el código.")
		return
	if not errores.is_empty():
		on_fin.call(false, "Corrige los errores de sintaxis antes de generar.")
		return

	if on_progreso.is_valid():
		on_progreso.call(10.0, "Configurando mapa y hora del día...")
	await get_tree().process_frame

	if mapa.has("nombre"):
		_nombre_mapa_actual = str(mapa["nombre"])
	if mapa.has("hora_dia"):
		_aplicar_hora_solar_ia(float(mapa["hora_dia"]))

	if on_progreso.is_valid():
		on_progreso.call(22.0, "Construyendo carreteras...")
	await get_tree().process_frame

	if controlador_carreteras and mapa.has("carreteras"):
		controlador_carreteras.deserializar_carreteras(mapa["carreteras"])
	await get_tree().process_frame

	if on_progreso.is_valid():
		on_progreso.call(30.0, "Aplicando gasolineras, parqueos, concreto y agua...")
	await get_tree().process_frame
	# Se deserializa siempre (aunque el arreglo venga vacío) para limpiar el mapa anterior.
	if controlador_muros:
		controlador_muros.deserializar_muros(mapa.get("muros", []))
	if controlador_estacionamientos:
		controlador_estacionamientos.deserializar_estacionamientos(mapa.get("estacionamientos", []))
	if controlador_concreto:
		controlador_concreto.deserializar_zonas(mapa.get("zonas_concreto", []))
	if controlador_gasolineras:
		controlador_gasolineras.deserializar_gasolineras(mapa.get("gasolineras", []))
	if controlador_agua:
		controlador_agua.deserializar_aguas(mapa.get("cuerpos_agua", []))
	if controlador_zonificacion:
		controlador_zonificacion.deserializar_zonas(mapa.get("zonas_cs2", []))
	if controlador_equipamiento:
		controlador_equipamiento.deserializar_equipamiento(mapa.get("equipamiento_vias", []))
	await get_tree().process_frame

	var objetos: Array = mapa.get("objetos", [])
	var total_obj := objetos.size()
	if controlador_objetos:
		controlador_objetos.limpiar_todos_los_objetos()
		for i in range(total_obj):
			var d = objetos[i]
			if d is Dictionary:
				controlador_objetos.agregar_objeto_desde_dict(d)
			var pct := 34.0 + (56.0 * float(i + 1) / float(maxi(1, total_obj)))
			if on_progreso.is_valid():
				on_progreso.call(pct, "Colocando objeto %d / %d..." % [i + 1, total_obj])
			await get_tree().process_frame
		controlador_objetos.lista_objetos_actualizada.emit(controlador_objetos._objetos_en_escena.size())

	if on_progreso.is_valid():
		on_progreso.call(94.0, "Aplicando spawn y nivelando terreno...")
	await get_tree().process_frame

	if controlador_spawn and mapa.has("spawn"):
		controlador_spawn.deserializar_spawn(mapa["spawn"])
		if camara_editor:
			camara_editor.enfocar_punto(controlador_spawn.obtener_posicion() + Vector3(0.0, 4.0, 0.0))
	if controlador_carreteras and not controlador_carreteras._puntos_creados.is_empty():
		controlador_carreteras.nivelar_terreno_bajo_carreteras()

	var msg_final := "¡Mapa '%s' creado (%d objetos)!" % [_nombre_mapa_actual, total_obj]
	if not avisos.is_empty():
		msg_final += " (%d aviso(s))" % avisos.size()
	if ui_editor:
		ui_editor.mostrar_notificacion("✨ " + msg_final)
	on_fin.call(true, msg_final)
