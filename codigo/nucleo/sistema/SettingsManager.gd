extends Node

const SAVE_PATH = "user://settings.cfg"

const LEGAL_URLS := {
	"privacidad": "https://panterstudio.lat/pages/privacidad.html",
	"terminos": "https://panterstudio.lat/pages/terminos.html",
	"eliminacion": "https://panterstudio.lat/pages/eliminacion-datos.html",
	"soporte": "https://panterstudio.lat/pages/soporte.html",
	"web": "https://panterstudio.lat/pages/nuestra-tierra.html",
}

func abrir_url_legal(clave: String) -> void:
	var url: String = LEGAL_URLS.get(clave, "https://panterstudio.lat")
	OS.shell_open(url)

signal modo_pc_cambiado(activo: bool)
signal escala_atajos_pc_cambiada(escala: float)
signal trafico_activo_cambiado(activo: bool)
signal trafico_densidad_cambiada(densidad: int)

var last_scene_path: String = ""
var _instancia_ui: Node = null
var current_calidad: int = 1
var current_cielo_calidad: int = 1
var current_sombras: int = 2
var follaje_calidad: int = 2 # 0: Apagado, 1: Bajo, 2: Medio, 3: Alto
var luces_mapa_activas: bool = true
var modo_bajo_ram: bool = false
var occlusion_culling_enabled: bool = false
var dof_far_enabled: bool = false
var city_optimizer_enabled: bool = true
var city_optimizer_dist: float = 200.0
var modo_pc: bool = false
var escala_atajos_pc: float = 1.0
var trafico_activo: bool = true
var trafico_densidad: int = 2 # 0: Apagado, 1: Bajo (4), 2: Medio (8), 3: Alto (12)
var _aa_layer: CanvasLayer = null
var _aa_rect: ColorRect = null
var _aa_mat: ShaderMaterial = null

func change_to_settings() -> void:
	if _instancia_ui and is_instance_valid(_instancia_ui):
		_instancia_ui.visible = true
		if _instancia_ui.has_method("_load_settings"):
			_instancia_ui.call("_load_settings")
		if _instancia_ui.has_method("_actualizar_ui_completa"):
			_instancia_ui.call("_actualizar_ui_completa")
		return

	var path = "res://interfaz/pantallas/configuraciones/configuraciones.tscn"
	var scn = load(path)
	if scn:
		_instancia_ui = scn.instantiate()
		# Aseguramos que sea una capa superior
		if _instancia_ui is CanvasLayer:
			_instancia_ui.layer = 100
		get_tree().root.add_child(_instancia_ui)
		_instancia_ui.visible = true
	else:
		push_error("[SettingsManager] No se pudo cargar configuraciones.tscn")

func return_from_settings() -> void:
	if _instancia_ui and is_instance_valid(_instancia_ui):
		_instancia_ui.visible = false

func _ready() -> void:
	_ensure_audio_buses()
	_adaptar_ventana_pc()
	# Aplicar configuraciones al arrancar el juego
	apply_all_settings()
	get_tree().node_added.connect(_on_node_added)
	if get_tree().has_signal("scene_changed"):
		get_tree().scene_changed.connect(_on_scene_changed)

func _es_modo_editor_mapas() -> bool:
	var tree := get_tree()
	if not tree:
		return false
	var escena := tree.current_scene
	if not is_instance_valid(escena):
		return false
	# EditorMapas tiene su propia configuración (user://editor_config.cfg) cuando está editando.
	# Cuando está en modo prueba o multijugador, debe usar las configuraciones del juego.
	if "modo_prueba" in escena and escena.get("modo_prueba") != null:
		var mp = escena.get("modo_prueba")
		var en_prueba := bool(mp.get("en_prueba")) if mp else false
		var en_mp := bool(escena.get("_en_modo_multijugador")) if "_en_modo_multijugador" in escena else false
		return not en_prueba and not en_mp
	return false

func _on_scene_changed() -> void:
	if _es_modo_editor_mapas():
		return
	call_deferred("apply_all_settings")

func _adaptar_ventana_pc() -> void:
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		if usable.size.x > 0 and usable.size.y > 0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func _es_dispositivo_bajo_ram() -> bool:
	var mem: Dictionary = OS.get_memory_info()
	if mem.has("physical"):
		var phys := int(mem["physical"])
		# <= 4.5 GB RAM física (típico de móviles de 4 GB)
		if phys > 0 and phys <= 4831838208:
			return true
	return false

func apply_all_settings() -> void:
	var cfg = ConfigFile.new()
	var err = cfg.load(SAVE_PATH)
	
	if err != OK:
		var bajo_ram := _es_dispositivo_bajo_ram()
		var preset_inicial := 0 if bajo_ram else 1
		print("[SettingsManager] No se pudo cargar settings.cfg (error %d), inicializando con preset %d (bajo_ram=%s)." % [err, preset_inicial, str(bajo_ram)])
		apply_preset(preset_inicial)
		var cfg_def := ConfigFile.new()
		cfg_def.load(SAVE_PATH)
		if bajo_ram:
			cfg_def.set_value("graficos", "modo_bajo_ram", true)
			cfg_def.set_value("juego", "trafico_densidad", 1)
			cfg_def.save(SAVE_PATH)
		_apply_audio(cfg_def)
		_apply_juego(cfg_def)
		return

	_apply_audio(cfg)
	_apply_controls(cfg)
	_apply_juego(cfg)
	if not _es_modo_editor_mapas():
		_apply_graphics(cfg)
	print("[SettingsManager] Configuraciones aplicadas correctamente.")

func apply_preset(preset_idx: int) -> void:
	var cfg = ConfigFile.new()
	cfg.load(SAVE_PATH)
	
	match preset_idx:
		0: # BAJO (Gama baja / móvil 4 GB RAM)
			cfg.set_value("graficos", "calidad", 0)
			cfg.set_value("graficos", "cielo_calidad", 0)
			cfg.set_value("graficos", "sombras", 0)
			cfg.set_value("graficos", "aa", 0)
			cfg.set_value("graficos", "render_scale", 55)
			cfg.set_value("graficos", "fps", 0) # 30 FPS
			cfg.set_value("graficos", "ssao_enabled", false)
			cfg.set_value("graficos", "glow_enabled", false)
			cfg.set_value("graficos", "sdfgi_enabled", false)
			cfg.set_value("graficos", "dof_far_enabled", false)
			cfg.set_value("graficos", "follaje_calidad", 1)
			cfg.set_value("graficos", "luces_mapa", false)
			cfg.set_value("graficos", "city_optimizer_enabled", true)
			cfg.set_value("graficos", "city_optimizer_dist", 180.0)
			cfg.set_value("graficos", "modo_bajo_ram", _es_dispositivo_bajo_ram())
		1: # MEDIO (Gama media)
			cfg.set_value("graficos", "calidad", 1)
			cfg.set_value("graficos", "cielo_calidad", 1)
			cfg.set_value("graficos", "sombras", 1)
			cfg.set_value("graficos", "aa", 1)
			cfg.set_value("graficos", "render_scale", 75)
			cfg.set_value("graficos", "fps", 1) # 60 FPS
			cfg.set_value("graficos", "ssao_enabled", false)
			cfg.set_value("graficos", "glow_enabled", false)
			cfg.set_value("graficos", "sdfgi_enabled", false)
			cfg.set_value("graficos", "dof_far_enabled", false)
			cfg.set_value("graficos", "follaje_calidad", 2)
			cfg.set_value("graficos", "luces_mapa", true)
			cfg.set_value("graficos", "city_optimizer_enabled", true)
			cfg.set_value("graficos", "city_optimizer_dist", 280.0)
			cfg.set_value("graficos", "modo_bajo_ram", false)
		2: # ALTO (Estilo ATS - Optimizado)
			cfg.set_value("graficos", "calidad", 2)
			cfg.set_value("graficos", "cielo_calidad", 2)
			cfg.set_value("graficos", "sombras", 2)
			cfg.set_value("graficos", "aa", 1)
			cfg.set_value("graficos", "render_scale", 85)
			cfg.set_value("graficos", "fps", 1) # 60 FPS
			cfg.set_value("graficos", "ssao_enabled", false)
			cfg.set_value("graficos", "glow_enabled", true)
			cfg.set_value("graficos", "sdfgi_enabled", false)
			cfg.set_value("graficos", "follaje_calidad", 3)
			cfg.set_value("graficos", "luces_mapa", true)
			cfg.set_value("graficos", "city_optimizer_enabled", true)
			cfg.set_value("graficos", "city_optimizer_dist", 420.0)
			cfg.set_value("graficos", "modo_bajo_ram", false)
		3: # ULTRA (Gama alta / PC)
			cfg.set_value("graficos", "calidad", 3)
			cfg.set_value("graficos", "cielo_calidad", 3)
			cfg.set_value("graficos", "sombras", 3)
			cfg.set_value("graficos", "aa", 2)
			cfg.set_value("graficos", "render_scale", 100)
			cfg.set_value("graficos", "fps", 1) # 60 FPS
			cfg.set_value("graficos", "ssao_enabled", true)
			cfg.set_value("graficos", "glow_enabled", true)
			cfg.set_value("graficos", "sdfgi_enabled", false)
			cfg.set_value("graficos", "follaje_calidad", 3)
			cfg.set_value("graficos", "luces_mapa", true)
			cfg.set_value("graficos", "city_optimizer_enabled", false)
			cfg.set_value("graficos", "city_optimizer_dist", 600.0)
			cfg.set_value("graficos", "modo_bajo_ram", false)

	cfg.save(SAVE_PATH)
	_apply_graphics(cfg)
	print("[SettingsManager] Preset %d aplicado y guardado." % preset_idx)

func _apply_graphics(cfg: ConfigFile) -> void:
	var vp = get_viewport()
	var es_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	
	# Anti-aliasing + Glow atmosférico falso (1 sola pasada FXAA + bloom en gl_compatibility)
	var aa: int = int(cfg.get_value("graficos", "aa", 1))
	var glow_cfg: bool = bool(cfg.get_value("graficos", "glow_enabled", false))
	var render_pct_aa: float = clampf(float(cfg.get_value("graficos", "render_scale", 75)), 40.0, 100.0)
	if es_compat:
		# En OpenGL ES 3 (gl_compatibility), MSAA/FXAA en FBO puede invertir o corromper el Z-buffer en emuladores.
		# Usamos un post-proceso 2D combinado (FXAA direccional + glow falso) que NO toca el depth/Z-buffer.
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_aplicar_aa_optimizado(aa > 0, aa, render_pct_aa, glow_cfg)
	else:
		# En renderer nativo mobile/PC: MSAA/FXAA nativo; el glow falso solo si native glow no se prefiere
		_aplicar_aa_optimizado(false, 0, render_pct_aa, false)
		match aa:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			1:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			2:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			3:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			4:
				vp.msaa_3d = Viewport.MSAA_8X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED

	# VSync
	var vsync = cfg.get_value("graficos", "vsync", true)
	if vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	# Sombras
	var sombras = cfg.get_value("graficos", "sombras", 1)
	current_sombras = sombras
	var atlas_size = 0
	# Aplicar calidad de sombras en tiempo real a nivel de RenderingServer
	# 0: Off, 1: Low (1024), 2: Mid (2048), 3: High (4096)
	match sombras:
		0:
			# NUNCA asignar 0 a directional_shadow_atlas_set_size en Vulkan.
			# Asignar 0 destruye el framebuffer del atlas de sombras en la GPU.
			# Si cualquier luz tiene o activa shadow_enabled=true, Godot intenta
			# dibujar en un framebuffer nulo y explota con:
			# "Parameter framebuffer is null" / "draw_list_begin".
			# El apagado de sombras se hace mediante light.shadow_enabled = false.
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			atlas_size = 1024
		1:
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			atlas_size = 1024
		2:
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			atlas_size = 2048
		3:
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			atlas_size = 4096

	vp.positional_shadow_atlas_size = atlas_size

	# Aplicar en tiempo real a todas las luces del árbol
	var all_lights: Array = []
	_find_all_lights(get_tree().root, all_lights)
	for l in all_lights:
		_configurar_luz_sombras(l, sombras)

	# Render scale & FSR (40% - 100%)
	var render_pct: float = clampf(float(cfg.get_value("graficos", "render_scale", 75)), 40.0, 100.0)
	var render_scale := render_pct / 100.0
	var method = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	if not es_compat and method == "forward_plus" and render_pct >= 60.0:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = render_scale

	# FPS cap
	var fps_idx = cfg.get_value("graficos", "fps", 1)
	var fps_values: Array[int] = [30, 60, 90, 120, 0]
	if fps_idx < fps_values.size():
		Engine.max_fps = fps_values[fps_idx]

	# Cargar variables de optimización y calidad
	current_calidad = int(cfg.get_value("graficos", "calidad", 1))
	current_cielo_calidad = int(cfg.get_value("graficos", "cielo_calidad", 1))
	follaje_calidad = int(cfg.get_value("graficos", "follaje_calidad", 2))
	luces_mapa_activas = bool(cfg.get_value("graficos", "luces_mapa", current_calidad >= 1))
	modo_bajo_ram = bool(cfg.get_value("graficos", "modo_bajo_ram", false))
	occlusion_culling_enabled = bool(cfg.get_value("graficos", "occlusion_culling", false))
	dof_far_enabled = bool(cfg.get_value("graficos", "dof_far_enabled", false))
	vp.use_occlusion_culling = occlusion_culling_enabled
	city_optimizer_enabled = bool(cfg.get_value("graficos", "city_optimizer_enabled", true))
	city_optimizer_dist = clampf(float(cfg.get_value("graficos", "city_optimizer_dist", 240.0)), 120.0, 1200.0)

	# Modificar Environment (SSAO, Glow, SDFGI) en tiempo real
	var env = vp.find_world_3d().environment if vp.find_world_3d() else null
	if env:
		_apply_environment_settings(env, cfg)

	# Notificar a los optimizadores de ciudad activos
	var optimizers = get_tree().get_nodes_in_group("city_optimizer")
	for opt in optimizers:
		if opt.has_method("update_settings_from_config"):
			opt.update_settings_from_config()

	# Aplicar la calidad de cielo guardada
	var cielo = _find_cielo_sistema(get_tree().root)
	if cielo:
		if "perfil_calidad" in cielo:
			cielo.perfil_calidad = current_cielo_calidad

	aplicar_optimizaciones_mapa_actual()

func _aplicar_aa_optimizado(aa_activo: bool, nivel_aa: int, render_pct: float, glow_activo: bool = false) -> void:
	# En Intel UHD + OpenGL 3.3 (gl_compatibility), el pase de pantalla completa con hint_screen_texture
	# provoca cuelgue/reinicio del driver GPU (LKD_0x141_Tdr en igdkmd64.sys) al entrar a MainMenuModerno.
	var adapter_name: String = RenderingServer.get_video_adapter_name().to_lower()
	if "intel" in adapter_name or not aa_activo and not glow_activo:
		if is_instance_valid(_aa_layer):
			_aa_layer.visible = false
		return
	if not is_instance_valid(_aa_layer):
		var shader_aa := load("res://shaders/aa_optimizado.gdshader") as Shader
		if shader_aa == null:
			return
		_aa_mat = ShaderMaterial.new()
		_aa_mat.shader = shader_aa
		_aa_layer = CanvasLayer.new()
		_aa_layer.name = "AAOptimizadoLayer"
		# layer = -1: se dibuja justo después del 3D y antes de la UI (mantiene textos nítidos)
		_aa_layer.layer = -1
		_aa_rect = ColorRect.new()
		_aa_rect.name = "AAOptimizadoRect"
		_aa_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_aa_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aa_rect.material = _aa_mat
		_aa_layer.add_child(_aa_rect)
		add_child(_aa_layer)
	if is_instance_valid(_aa_mat):
		var suav: float = 0.80 if nivel_aa <= 1 else 1.0
		var umb: float = 0.045 if nivel_aa <= 1 else 0.032
		# Recuperar nitidez sutil cuando el render 3D está reescalado (< 100%)
		var nit: float = clampf((100.0 - render_pct) / 100.0 * 0.30, 0.0, 0.14)
		_aa_mat.set_shader_parameter("aa_activo", aa_activo)
		_aa_mat.set_shader_parameter("suavizado", suav)
		_aa_mat.set_shader_parameter("umbral_borde", umb)
		_aa_mat.set_shader_parameter("nitidez", nit)
		_aa_mat.set_shader_parameter("glow_activo", glow_activo)
		_aa_mat.set_shader_parameter("glow_intensidad", 0.16 if glow_activo else 0.0)
		_aa_mat.set_shader_parameter("glow_umbral", 0.84)
		_aa_mat.set_shader_parameter("glow_radio_px", 4.0)
	_aa_layer.visible = true

func _ensure_audio_buses() -> void:
	while AudioServer.get_bus_count() < 3:
		AudioServer.add_bus()
	if AudioServer.get_bus_name(1) != &"Musica":
		AudioServer.set_bus_name(1, &"Musica")
	AudioServer.set_bus_send(1, &"Master")
	if AudioServer.get_bus_name(2) != &"Efectos":
		AudioServer.set_bus_name(2, &"Efectos")
	AudioServer.set_bus_send(2, &"Master")

func _apply_audio(cfg: ConfigFile) -> void:
	_ensure_audio_buses()
	var master_vol = float(cfg.get_value("audio", "vol_general", 100)) / 100.0
	var music_vol = float(cfg.get_value("audio", "musica", 80)) / 100.0
	var sfx_vol = float(cfg.get_value("audio", "efectos", 100)) / 100.0
	
	_set_bus_volume(0, master_vol)
	_set_bus_volume(1, music_vol)
	_set_bus_volume(2, sfx_vol)

func _set_bus_volume(bus_idx: int, linear: float) -> void:
	_ensure_audio_buses()
	if bus_idx < 0 or bus_idx >= AudioServer.get_bus_count():
		return
	var db = linear_to_db(linear) if linear > 0.001 else -80.0
	AudioServer.set_bus_mute(bus_idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(bus_idx, db)

func _configurar_luz_sombras(l: Light3D, nivel_sombras: int) -> void:
	if not is_instance_valid(l):
		return
	if l is DirectionalLight3D:
		# nivel 1 (Baja/Móvil): usa SOLO nuestras sombras falsas dinámicas (evita doble sombra y gana FPS)
		l.shadow_enabled = (nivel_sombras >= 2)
		match nivel_sombras:
			2: # Media
				l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				l.directional_shadow_max_distance = 140.0
				l.directional_shadow_blend_splits = true
			3: # Alta
				l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				l.directional_shadow_max_distance = 200.0
				l.directional_shadow_blend_splits = true
	elif l is Light3D:
		# Luces secundarias (faros vehiculares, postes)
		l.shadow_enabled = (nivel_sombras >= 3)

func _find_all_lights(node: Node, result: Array) -> void:
	if node is Light3D:
		result.append(node)
	for child in node.get_children():
		_find_all_lights(child, result)

func _find_directional_lights(node: Node, result: Array) -> void:
	_find_all_lights(node, result)

func _apply_environment_settings(env: Environment, cfg: ConfigFile) -> void:
	if not env:
		return
	var es_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.ssao_enabled = bool(cfg.get_value("graficos", "ssao_enabled", false))
	# En gl_compatibility desactivamos el glow nativo (multi-pase caro) porque lo cubre el glow falso en 1 pasada
	env.glow_enabled = false if es_compat else bool(cfg.get_value("graficos", "glow_enabled", false))
	env.sdfgi_enabled = bool(cfg.get_value("graficos", "sdfgi_enabled", false))

static func es_plataforma_pc() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile"):
		return false
	return OS.has_feature("pc") or OS.has_feature("windows") or OS.has_feature("linuxbsd") or OS.has_feature("macos")

func _apply_controls(cfg: ConfigFile) -> void:
	var sv: int = int(cfg.get_value("controles", "sensibilidad_volante", 150))
	var s_dir: float = float(cfg.get_value("controles", "suavizado_direccion", 10.0))
	var r_vol: float = float(cfg.get_value("controles", "retorno_volante", 3.5))
	var s_ped: float = float(cfg.get_value("controles", "suavizado_pedales", 3.5))

	_apply_volante_sensitivity_recursive(get_tree().root, float(sv) / 100.0)

	var input_veh = get_node_or_null("/root/InputVehiculo")
	if input_veh:
		input_veh.suavizado_direccion = s_dir
		input_veh.retorno_volante = r_vol
		input_veh.suavizado_pedales = s_ped

	var modo_pc_default: bool = es_plataforma_pc()
	if cfg.has_section_key("controles", "modo_pc"):
		modo_pc = bool(cfg.get_value("controles", "modo_pc", modo_pc_default))
	else:
		modo_pc = modo_pc_default
		cfg.set_value("controles", "modo_pc", modo_pc)
		cfg.save(SAVE_PATH)
	if input_veh:
		input_veh.set("pc_suavizado_direccion", float(cfg.get_value("controles_pc", "suavizado_direccion", 12.0)))
		input_veh.set("pc_suavizado_acelerador", float(cfg.get_value("controles_pc", "suavizado_acelerador", 5.5)))
		input_veh.set("pc_suavizado_freno", float(cfg.get_value("controles_pc", "suavizado_freno", 7.5)))
		input_veh.set("pc_retorno_volante", float(cfg.get_value("controles_pc", "retorno_volante", 5.5)))
		input_veh.set("pc_sensibilidad_velocidad", bool(cfg.get_value("controles_pc", "sensibilidad_velocidad", true)))
		input_veh.set("pc_usar_gamepad", bool(cfg.get_value("controles_pc", "usar_gamepad", true)))
		input_veh.set("pc_deadzone_gamepad", float(cfg.get_value("controles_pc", "deadzone_gamepad", 0.12)))
	escala_atajos_pc = clampf(float(cfg.get_value("controles", "escala_atajos_pc", 1.0)), 0.6, 1.6)
	modo_pc_cambiado.emit(modo_pc)
	escala_atajos_pc_cambiada.emit(escala_atajos_pc)
	_aplicar_modo_pc_en_arbol(get_tree().root, modo_pc)
	aplicar_configuracion_camara(cfg)

func obtener_config_camara(cfg_in: ConfigFile = null) -> Dictionary:
	var cfg := cfg_in
	if cfg == null:
		cfg = ConfigFile.new()
		cfg.load(SAVE_PATH)

	var pie_pct: int = int(cfg.get_value("controles", "sens_camara_pie_pct", -1))
	if pie_pct < 0:
		var legacy := float(cfg.get_value("controles", "sensibilidad_camara", 0.0025))
		pie_pct = clampi(int(round((legacy / 0.0025) * 100.0)), 10, 200)

	var ext_pct: int = clampi(int(cfg.get_value("controles", "sens_camara_vehiculo_ext_pct", 75)), 10, 200)
	var int_pct: int = clampi(int(cfg.get_value("controles", "sens_camara_vehiculo_int_pct", 80)), 10, 200)
	var zoom_pct: int = clampi(int(cfg.get_value("controles", "sens_zoom_camara_pct", 100)), 20, 200)

	return {
		"sens_pie_pct": pie_pct,
		"sens_vehiculo_ext_pct": ext_pct,
		"sens_vehiculo_int_pct": int_pct,
		"sens_zoom_pct": zoom_pct,
		"sens_pie": (float(pie_pct) / 100.0) * 0.0025,
		"sens_vehiculo_ext": (float(ext_pct) / 100.0) * 0.12,
		"sens_vehiculo_int": (float(int_pct) / 100.0) * 0.10,
		"sens_zoom": float(zoom_pct) / 100.0,
		"invertir_y": bool(cfg.get_value("controles", "camara_invertir_y", false)),
		"inercia": bool(cfg.get_value("controles", "camara_inercia", true)),
		"auto_centrado": bool(cfg.get_value("controles", "camara_auto_centrado", false)),
		"fov": clampf(float(cfg.get_value("controles", "camara_fov", 72)), 55.0, 90.0),
		"pj_primera_persona": bool(cfg.get_value("controles", "pj_primera_persona", true)),
	}

func restablecer_config_camara() -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("controles", "sens_camara_pie_pct", 100)
	cfg.set_value("controles", "sens_camara_vehiculo_ext_pct", 75)
	cfg.set_value("controles", "sens_camara_vehiculo_int_pct", 80)
	cfg.set_value("controles", "sens_zoom_camara_pct", 100)
	cfg.set_value("controles", "camara_invertir_y", false)
	cfg.set_value("controles", "camara_inercia", true)
	cfg.set_value("controles", "camara_auto_centrado", false)
	cfg.set_value("controles", "camara_fov", 72)
	cfg.set_value("controles", "pj_primera_persona", true)
	cfg.set_value("controles", "sensibilidad_camara", 0.0025)
	cfg.save(SAVE_PATH)
	aplicar_configuracion_camara(cfg)
	return obtener_config_camara(cfg)

func restablecer_controles() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("controles", "sensibilidad_volante", 150)
	cfg.set_value("controles", "suavizado_direccion", 10.0)
	cfg.set_value("controles", "retorno_volante", 3.5)
	cfg.set_value("controles", "suavizado_pedales", 3.5)
	cfg.set_value("controles", "modo_pc", es_plataforma_pc())
	cfg.set_value("controles", "escala_atajos_pc", 1.0)
	cfg.save(SAVE_PATH)
	_apply_controls(cfg)

func aplicar_controles_en_vivo(cfg_in: ConfigFile = null) -> void:
	var cfg := cfg_in
	if cfg == null:
		cfg = ConfigFile.new()
		cfg.load(SAVE_PATH)
	_apply_controls(cfg)

func aplicar_configuracion_camara(cfg_in: ConfigFile = null) -> void:
	var tree := get_tree()
	if not tree or not is_instance_valid(tree.root):
		return
	var cfg_cam := obtener_config_camara(cfg_in)
	_aplicar_camara_en_arbol(tree.root, cfg_cam)

func _aplicar_camara_en_nodo(node: Node, cfg_cam: Dictionary) -> void:
	if not is_instance_valid(node) or node == self or node.get_script() == get_script():
		return
	if node.has_method("aplicar_configuracion_camara"):
		node.call("aplicar_configuracion_camara", cfg_cam)
	if node.is_in_group("zona_camara") or ("inercia_habilitada" in node and "sensibilidad_pellizco" in node):
		node.set("inercia_habilitada", bool(cfg_cam.get("inercia", true)))
		node.set("sensibilidad_pellizco", clampf(float(cfg_cam.get("sens_zoom", 1.0)), 0.2, 2.5))

func _aplicar_camara_en_arbol(node: Node, cfg_cam: Dictionary) -> void:
	if not is_instance_valid(node):
		return
	_aplicar_camara_en_nodo(node, cfg_cam)
	for child in node.get_children():
		_aplicar_camara_en_arbol(child, cfg_cam)

func _aplicar_camara_nodo_diferido(node_id: int) -> void:
	var node = instance_from_id(node_id)
	if not is_instance_valid(node) or not (node is Node):
		return
	_aplicar_camara_en_nodo(node, obtener_config_camara())

func _aplicar_modo_pc_en_arbol(node: Node, activo: bool) -> void:
	if not is_instance_valid(node):
		return
	if node.has_method("aplicar_modo_pc"):
		node.call("aplicar_modo_pc", activo)
	for child in node.get_children():
		_aplicar_modo_pc_en_arbol(child, activo)

func _apply_juego(cfg: ConfigFile) -> void:
	var nuevo_trafico: bool = bool(cfg.get_value("juego", "trafico_activo", true))
	var nueva_densidad: int = int(cfg.get_value("juego", "trafico_densidad", 2 if nuevo_trafico else 0))
	if not nuevo_trafico:
		nueva_densidad = 0
	var cambio_activo: bool = (nuevo_trafico != trafico_activo)
	var cambio_densidad: bool = (nueva_densidad != trafico_densidad)
	trafico_activo = nuevo_trafico
	trafico_densidad = clampi(nueva_densidad, 0, 3)
	var tree := get_tree()
	if tree and is_instance_valid(tree.root):
		_aplicar_trafico_en_arbol(tree.root, trafico_activo)
	if cambio_activo:
		trafico_activo_cambiado.emit(trafico_activo)
	if cambio_densidad:
		trafico_densidad_cambiada.emit(trafico_densidad)

func set_trafico_activo(activo: bool, guardar: bool = true) -> void:
	var nueva_densidad := trafico_densidad
	if not activo:
		nueva_densidad = 0
	elif nueva_densidad <= 0:
		nueva_densidad = 1 if modo_bajo_ram else 2
	set_trafico_densidad(nueva_densidad, guardar)

func set_trafico_densidad(densidad: int, guardar: bool = true) -> void:
	var d := clampi(densidad, 0, 3)
	var nuevo_activo := (d > 0)
	var cambio_activo := (nuevo_activo != trafico_activo)
	var cambio_densidad := (d != trafico_densidad)
	trafico_densidad = d
	trafico_activo = nuevo_activo
	if guardar:
		var cfg := ConfigFile.new()
		cfg.load(SAVE_PATH)
		cfg.set_value("juego", "trafico_activo", nuevo_activo)
		cfg.set_value("juego", "trafico_densidad", d)
		cfg.save(SAVE_PATH)
	var tree := get_tree()
	if tree and is_instance_valid(tree.root):
		_aplicar_trafico_en_arbol(tree.root, nuevo_activo)
	if cambio_activo:
		trafico_activo_cambiado.emit(nuevo_activo)
	if cambio_densidad:
		trafico_densidad_cambiada.emit(d)

func esta_trafico_activo() -> bool:
	return trafico_activo

func obtener_max_vehiculos_trafico() -> int:
	if not trafico_activo or trafico_densidad <= 0:
		return 0
	var max_v := 8
	match trafico_densidad:
		1: max_v = 4
		2: max_v = 8
		3: max_v = 12
	if modo_bajo_ram:
		max_v = mini(max_v, 4)
	return max_v

func _aplicar_trafico_en_arbol(node: Node, activo: bool) -> void:
	if not is_instance_valid(node):
		return
	if node.has_method("aplicar_densidad_trafico"):
		node.call("aplicar_densidad_trafico", trafico_densidad)
	if node.has_method("aplicar_estado_trafico"):
		node.call("aplicar_estado_trafico", activo)
	elif not activo and node.is_in_group("trafico"):
		if "visible" in node:
			node.visible = false
		node.set_physics_process(false)
		node.process_mode = Node.PROCESS_MODE_DISABLED
		if node is CollisionObject3D:
			(node as CollisionObject3D).collision_layer = 0
			(node as CollisionObject3D).collision_mask = 0
	for child in node.get_children():
		_aplicar_trafico_en_arbol(child, activo)

func _apply_volante_sensitivity_recursive(node: Node, s: float) -> void:
	for child in node.get_children():
		var scr = child.get_script()
		if scr and typeof(scr) == TYPE_OBJECT:
			var path = str(scr.resource_path)
			if path.find("volante") != -1:
				child.set("sensibilidad", s)
		_apply_volante_sensitivity_recursive(child, s)

func _on_node_added(node: Node) -> void:
	if node is SubViewport and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		node.msaa_3d = Viewport.MSAA_DISABLED
		node.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		node.scaling_3d_scale = 1.0

	var scr = node.get_script()
	if scr and typeof(scr) == TYPE_OBJECT and str(scr.resource_path).find("volante") != -1:
		var cfg_v := ConfigFile.new()
		if cfg_v.load(SAVE_PATH) == OK:
			node.set("sensibilidad", float(cfg_v.get_value("controles", "sensibilidad_volante", 150)) / 100.0)

	if node.has_method("aplicar_modo_pc"):
		node.call_deferred("aplicar_modo_pc", modo_pc)
	if node.has_method("aplicar_densidad_trafico"):
		node.call_deferred("aplicar_densidad_trafico", trafico_densidad)
	if node.has_method("aplicar_estado_trafico"):
		node.call_deferred("aplicar_estado_trafico", trafico_activo)
	if (node.has_method("aplicar_configuracion_camara") and node.get_script() != get_script()) or node.is_in_group("zona_camara") or ("inercia_habilitada" in node and "sensibilidad_pellizco" in node):
		call_deferred("_aplicar_camara_nodo_diferido", node.get_instance_id())

	if _es_modo_editor_mapas():
		return

	if node is Light3D:
		_configurar_luz_sombras(node, current_sombras)
		if node.is_in_group("luz_mapa"):
			node.visible = luces_mapa_activas
	if node is Camera3D and city_optimizer_enabled:
		var dist_cam := obtener_distancia_render_efectiva(node.far)
		if node.far > dist_cam:
			node.far = dist_cam
	if node is WorldEnvironment:
		call_deferred("_aplicar_env_nodo", node)
	if node.name == "CieloSistema" or node.has_method("clima_despejado"):
		if "perfil_calidad" in node:
			node.perfil_calidad = current_cielo_calidad
	if node.has_method("aplicar_configuracion_sombras"):
		node.call("aplicar_configuracion_sombras", current_sombras)
	if node.has_method("aplicar_calidad_terreno"):
		node.call_deferred("aplicar_calidad_terreno", current_calidad, follaje_calidad, obtener_distancia_render_efectiva(600.0))
	if node.has_method("aplicar_distancia_visibilidad"):
		node.call_deferred("aplicar_distancia_visibilidad", obtener_distancia_render_efectiva(550.0))

func _aplicar_env_nodo(node: Node) -> void:
	if not is_instance_valid(node) or not (node is WorldEnvironment):
		return
	if _es_modo_editor_mapas():
		return
	var we := node as WorldEnvironment
	if we.environment:
		var cfg := ConfigFile.new()
		if cfg.load(SAVE_PATH) == OK:
			_apply_environment_settings(we.environment, cfg)
	_aplicar_dof_a_world_env(we)

func _aplicar_dof_a_world_env(we: WorldEnvironment) -> void:
	if not is_instance_valid(we) or _es_modo_editor_mapas():
		return
	var es_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var activar := dof_far_enabled and not es_compat
	var attrs: CameraAttributesPractical = we.camera_attributes as CameraAttributesPractical
	if activar:
		if not attrs:
			attrs = CameraAttributesPractical.new()
			we.camera_attributes = attrs
		var dist_ef := obtener_distancia_render_efectiva(600.0)
		attrs.dof_blur_far_enabled = true
		attrs.dof_blur_far_distance = clampf(dist_ef * 0.45, 110.0, 220.0)
		attrs.dof_blur_far_transition = 95.0
		attrs.dof_blur_amount = 0.08
	elif attrs:
		attrs.dof_blur_far_enabled = false

func _find_cielo_sistema(node: Node) -> Node:
	if node.name == "CieloSistema" or node.has_method("clima_despejado"):
		return node
	for child in node.get_children():
		var found = _find_cielo_sistema(child)
		if found:
			return found
	return null

func obtener_distancia_render_efectiva(dist_base: float = 600.0) -> float:
	if not city_optimizer_enabled:
		return dist_base
	var limite := city_optimizer_dist
	if modo_bajo_ram:
		limite = minf(limite, 240.0)
	return clampf(minf(dist_base, limite), 200.0, 1500.0)

func aplicar_optimizaciones_mapa_actual() -> void:
	var tree := get_tree()
	if not tree or not is_instance_valid(tree.root) or _es_modo_editor_mapas():
		return

	var dist_efectiva := obtener_distancia_render_efectiva(600.0)
	var escena := tree.current_scene

	# 1. Cámara 3D activa en juego / prueba
	var vp := get_viewport()
	if vp:
		var cam := vp.get_camera_3d()
		if is_instance_valid(cam):
			if city_optimizer_enabled:
				cam.far = dist_efectiva
			elif is_instance_valid(escena) and "_distancia_renderizado" in escena:
				cam.far = float(escena.get("_distancia_renderizado"))

	# 2. Luces secundarias de mapa (farolas, estacionamientos, túneles)
	for luz in tree.get_nodes_in_group("luz_mapa"):
		if is_instance_valid(luz) and luz is Light3D:
			(luz as Light3D).visible = luces_mapa_activas

	# 3. Controladores del mapa creado (si existen en escena)
	if is_instance_valid(escena):
		for we_n in escena.find_children("*", "WorldEnvironment", true, false):
			if we_n is WorldEnvironment:
				_aplicar_dof_a_world_env(we_n as WorldEnvironment)
		if escena.has_method("aplicar_calidad_cielo_prueba"):
			escena.call("aplicar_calidad_cielo_prueba", current_cielo_calidad)
		var ctrl_obj := escena.find_child("ControladorObjetos", true, false)
		if ctrl_obj and ctrl_obj.has_method("aplicar_distancia_visibilidad"):
			ctrl_obj.call("aplicar_distancia_visibilidad", dist_efectiva)
		var ctrl_terr := escena.find_child("ControladorTerreno", true, false)
		if ctrl_terr and ctrl_terr.has_method("aplicar_calidad_terreno"):
			ctrl_terr.call("aplicar_calidad_terreno", current_calidad, follaje_calidad, dist_efectiva)
