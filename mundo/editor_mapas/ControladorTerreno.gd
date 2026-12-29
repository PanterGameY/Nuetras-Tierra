class_name ControladorTerreno
extends Node3D

## ControladorTerreno.gd — Integración de Terrain3D para escultura y pintado en tiempo real
## Permite modificar elevaciones (elevar, bajar, aplanar, suavizar) y texturizar el terreno móvil.

signal terreno_modificado()
signal trazo_completado_con_undo(snap_antes: Dictionary, snap_despues: Dictionary)
signal pintura_completada_con_undo(snap_antes: Dictionary, snap_despues: Dictionary)

enum ModoTerreno {
	ELEVAR,
	BAJAR,
	APLANAR,
	SUAVIZAR,
	PINTAR_CESPED,
	PINTAR_TIERRA,
	PINTAR_ROCA,
	PINTAR_MATERIAL,
	PINTAR_FOLLAJE,
	BORRAR_FOLLAJE,
	PENDIENTE,
	LOTES
}

const MATERIALES_PINTURA: Array[Dictionary] = [
	{
		"id": "cesped_verde",
		"nombre": "Césped Verde",
		"categoria": "pastos",
		"tipo": "Pasto / Pradera",
		"descripcion": "Césped verde vivo y denso de pradera húmeda.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde_normal.png",
		"fallback": "res://materiales/Mapa/Cesped/Grass004_2K_Color.jpg",
		"tinte": Color.WHITE
	},
	{
		"id": "pasto_kikuyo",
		"nombre": "Pasto Kikuyo",
		"categoria": "pastos",
		"tipo": "Pasto / Andino",
		"descripcion": "Kikuyo espeso colombiano de finca y potrero verde.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/pasto_kikuyo.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/pasto_kikuyo_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde.png",
		"tinte": Color.WHITE
	},
	{
		"id": "trebol_pradera",
		"nombre": "Pradera Trébol",
		"categoria": "pastos",
		"tipo": "Pasto / Jardín",
		"descripcion": "Pradera con tréboles y pequeñas flores silvestres.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/trebol_pradera.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/trebol_pradera_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde.png",
		"tinte": Color.WHITE
	},
	{
		"id": "cesped_seco",
		"nombre": "Césped Seco",
		"categoria": "pastos",
		"tipo": "Pasto / Sabana",
		"descripcion": "Pasto seco dorado-oliva de sabana o potrero.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_seco.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_seco_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/pasto_cesped/Cesped_2.png",
		"tinte": Color.WHITE
	},
	{
		"id": "cesped_paramo",
		"nombre": "Pajonal Páramo",
		"categoria": "pastos",
		"tipo": "Pasto / Montaña",
		"descripcion": "Pajonal andino dorado-oliva sobre suelo oscuro de altura.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_paramo.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_paramo_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_seco.png",
		"tinte": Color.WHITE
	},
	{
		"id": "musgo_bosque",
		"nombre": "Musgo Bosque",
		"categoria": "pastos",
		"tipo": "Pasto / Sotobosque",
		"descripcion": "Musgo profundo de bosque húmedo con hojarasca.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/musgo_bosque.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/musgo_bosque_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/pasto_cesped/Cesped_1.png",
		"tinte": Color.WHITE
	},
	{
		"id": "tierra_fertil",
		"nombre": "Tierra Fértil",
		"categoria": "suelos",
		"tipo": "Suelo / Orgánico",
		"descripcion": "Tierra oscura fértil con grumos y gravilla fina.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/tierra_fertil.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/tierra_fertil_normal.png",
		"fallback": "res://materiales/Mapa/ground/Ground103_1K-JPG_Color.jpg",
		"tinte": Color.WHITE
	},
	{
		"id": "barro_arcilla",
		"nombre": "Barro Arcilla",
		"categoria": "suelos",
		"tipo": "Suelo / Húmedo",
		"descripcion": "Arcilla rojiza andina húmeda con grietas finas.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/tierra_barro/Tierra_1.png",
		"tinte": Color.WHITE
	},
	{
		"id": "arena_grava",
		"nombre": "Arena y Grava",
		"categoria": "suelos",
		"tipo": "Suelo / Ribera",
		"descripcion": "Arena natural de río mezclada con cantos suaves.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/tierra_barro/Tierra_2.png",
		"tinte": Color.WHITE
	},
	{
		"id": "cascajo_recebo",
		"nombre": "Cascajo",
		"categoria": "rocas",
		"tipo": "Piedra / Trocha",
		"descripcion": "Recebo y piedra triturada compacta para caminos.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo_normal.png",
		"fallback": "res://materiales/Mapa/Trocha/trocha_cascajo_albedo.png",
		"tinte": Color.WHITE
	},
	{
		"id": "roca_gris",
		"nombre": "Roca Gris",
		"categoria": "rocas",
		"tipo": "Roca / Montaña",
		"descripcion": "Granito y andesita gris andina con fracturas.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris_normal.png",
		"fallback": "res://demo/assets/textures/rock023_alb_ht.png",
		"tinte": Color.WHITE
	},
	{
		"id": "roca_ocre",
		"nombre": "Roca Ocre",
		"categoria": "rocas",
		"tipo": "Roca / Acantilado",
		"descripcion": "Arenisca ocre estratificada de talud o acantilado.",
		"albedo": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_ocre.png",
		"normal": "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_ocre_normal.png",
		"fallback": "res://recursos/texturas/mapas/01_terrenos/rocas_acantilados/roca-amarilla.jpg",
		"tinte": Color.WHITE
	}
]

const FOLLAJE_CATALOGO: Array[Dictionary] = [
	{
		"id": "follaje_cesped_fino",
		"mesh_id": 0,
		"nombre": "Césped Fresco",
		"categoria": "fresco",
		"tipo": "Césped 3D / Fresco",
		"descripcion": "Matas densas y realistas de césped verde vivo para praderas y bordes.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_cesped_fresco.png",
		"height_offset": 0.25,
		"density": 12.0,
		"escala": 95.0
	},
	{
		"id": "follaje_pasto_alto",
		"mesh_id": 1,
		"nombre": "Pasto Alto",
		"categoria": "fresco",
		"tipo": "Césped 3D / Potrero",
		"descripcion": "Brizna alta silvestre ideal para potreros y laderas.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_pasto_alto.png",
		"height_offset": 0.42,
		"density": 8.0,
		"escala": 120.0
	},
	{
		"id": "follaje_pajonal_seco",
		"mesh_id": 2,
		"nombre": "Césped Seco",
		"categoria": "seco",
		"tipo": "Césped 3D / Seco",
		"descripcion": "Pajonal seco dorado y oliva realista para sabana o verano.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_cesped_seco.png",
		"height_offset": 0.38,
		"density": 8.0,
		"escala": 115.0
	},
	{
		"id": "follaje_trebol_flores",
		"mesh_id": 3,
		"nombre": "Flores Pradera",
		"categoria": "flores",
		"tipo": "Flores 3D / Pradera",
		"descripcion": "Césped verde con flores silvestres amarillas, blancas y violetas.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_flores_pradera.png",
		"height_offset": 0.32,
		"density": 9.0,
		"escala": 105.0
	},
	{
		"id": "follaje_helecho",
		"mesh_id": 4,
		"nombre": "Helecho Andino",
		"categoria": "fresco",
		"tipo": "Sotobosque 3D / Helecho",
		"descripcion": "Frondas verdes de helecho para bosques y quebradas.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_helecho.png",
		"height_offset": 0.48,
		"density": 5.0,
		"escala": 135.0
	},
	{
		"id": "follaje_arbusto_bajo",
		"mesh_id": 5,
		"nombre": "Arbusto Bajo",
		"categoria": "fresco",
		"tipo": "Sotobosque 3D / Matorral",
		"descripcion": "Matorral frondoso bajo para bordes de camino y monte.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_arbusto_bajo.png",
		"height_offset": 0.52,
		"density": 4.0,
		"escala": 145.0
	},
	{
		"id": "follaje_kikuyo_denso",
		"mesh_id": 6,
		"nombre": "Kikuyo Esmeralda",
		"categoria": "fresco",
		"tipo": "Césped 3D / Hiperrealista",
		"descripcion": "Mata espesa de kikuyo andino verde vivo con detalle botánico.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_kikuyo_denso.png",
		"height_offset": 0.30,
		"density": 11.0,
		"escala": 105.0
	},
	{
		"id": "follaje_espiga_dorada",
		"mesh_id": 7,
		"nombre": "Espiga Dorada",
		"categoria": "seco",
		"tipo": "Césped 3D / Hiperrealista",
		"descripcion": "Tallos altos de espiga silvestre dorada y oliva con semillas.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_espiga_dorada.png",
		"height_offset": 0.45,
		"density": 7.5,
		"escala": 125.0
	},
	{
		"id": "follaje_cola_zorro",
		"mesh_id": 8,
		"nombre": "Cola de Zorro",
		"categoria": "seco",
		"tipo": "Césped 3D / Hiperrealista",
		"descripcion": "Macolla de cortadera andina con plumeros blancos sedosos.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_cola_zorro.png",
		"height_offset": 0.55,
		"density": 5.5,
		"escala": 145.0
	},
	{
		"id": "follaje_lirio_silvestre",
		"mesh_id": 9,
		"nombre": "Lirio de Pradera",
		"categoria": "flores",
		"tipo": "Flores 3D / Hiperrealista",
		"descripcion": "Césped con flores andinas naranjas, amarillas y violetas.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_lirio_silvestre.png",
		"height_offset": 0.36,
		"density": 8.0,
		"escala": 115.0
	},
	{
		"id": "follaje_junco_ribera",
		"mesh_id": 10,
		"nombre": "Junco de Ribera",
		"categoria": "fresco",
		"tipo": "Ribera 3D / Hiperrealista",
		"descripcion": "Juncos altos verde oscuro ideales para lagos, ríos y humedales.",
		"tex": "res://recursos/texturas/mapas/04_vegetacion/hojas_follaje/follaje_junco_ribera.png",
		"height_offset": 0.52,
		"density": 6.5,
		"escala": 135.0
	}
]

@export var modo_actual: ModoTerreno = ModoTerreno.ELEVAR
@export var radio_pincel: float = 25.0
@export var fuerza_pincel: float = 0.4
@export var altura_objetivo: float = 10.0
@export var suavizado_borde_pintura: float = 0.30

var terrain: Terrain3D
var terrain_editor: Terrain3DEditor
var _cursor_pincel: MeshInstance3D
var _cursor_centro: MeshInstance3D
var _trazo_activo: bool = false
var _brush_images: Array = []

static var _cache_assets_terreno: Dictionary = {}
static var _cache_texturas_norm: Dictionary = {}
static var _cache_shader_terreno: Shader = null
var perfil_actual: int = 0 # 0: Suave, 1: Medio, 2: Fuerte
var textura_pintura_actual: int = 0
var follaje_mesh_actual: int = 0
var follaje_densidad: float = 0.85
var follaje_escala_pct: float = 100.0
var follaje_borrar_activo: bool = false

func _ready() -> void:
	_cargar_pincel_por_defecto()
	_crear_cursor_pincel()
	_inicializar_terreno()

func _inicializar_terreno() -> void:
	var t_terr_ini: int = Time.get_ticks_msec()
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.free_editor_textures = false
	terrain.mesh_lods = 5
	terrain.mesh_size = 32
	
	# Usar material con shader liviano para prevenir fallos de compilación SPIR-V en GPU móvil/Intel
	var mat := Terrain3DMaterial.new()
	if _cache_shader_terreno == null:
		var shader_path := "res://mundo/editor_mapas/terreno_pincel.gdshader"
		if not ResourceLoader.exists(shader_path):
			shader_path = "res://addons/terrain_3d/extras/shaders/lightweight.gdshader"
		if ResourceLoader.exists(shader_path):
			_cache_shader_terreno = load(shader_path) as Shader
	if _cache_shader_terreno:
		mat.shader_override = _cache_shader_terreno
		mat.shader_override_enabled = true
	mat.world_background = Terrain3DMaterial.NONE
	mat.set_shader_param("blend_sharpness", 0.0)
	mat.set_shader_param("auto_base_texture", 6)
	mat.set_shader_param("auto_overlay_texture", 0)
	terrain.material = mat
	
	# Configurar materiales de terreno reales (0: Césped, 1: Tierra, 2: Roca)
	terrain.assets = _construir_assets_terreno()
		
	# Si el mapa del Hub ya tiene su carpeta de terreno guardada, cargarla; si es nuevo, iniciar vacío y plano
	var dir_inicial := ""
	var ruta_hub := str(Engine.get_meta("nt_editor_mapa_ruta", ""))
	if not ruta_hub.is_empty():
		var dir_hub_terreno := ruta_hub.get_basename() + "_terreno"
		if _tiene_regiones_terreno(dir_hub_terreno):
			dir_inicial = dir_hub_terreno
	if not dir_inicial.is_empty():
		terrain.data_directory = dir_inicial
		set_meta("ultimo_dir_terreno_cargado", dir_inicial)
		
	add_child(terrain)
	
	# Si no hay data preexistente, crear únicamente un cuadro plano de terreno en (0, 0)
	if terrain.data and terrain.data.get_region_count() == 0:
		terrain.data.add_region_blank(Vector2i(0, 0), false)
	if terrain.data:
		terrain.data.update_maps(3, true, true)
		terrain.data.calc_height_range()
	
	# Nota: En tiempo de ejecución (fuera del editor de Godot), operamos directamente
	# sobre terrain.data para evitar errores de EditorUndoRedoManager (_store_undo).
	if terrain.assets and terrain.assets.has_method("update_texture_list"):
		terrain.assets.update_texture_list()
	actualizar_parametros_pincel()
	print("[PERF ControladorTerreno] _inicializar_terreno=%dms" % (Time.get_ticks_msec() - t_terr_ini))


func aplicar_distancia_renderizado(dist: float, cam: Camera3D = null) -> void:
	if not is_instance_valid(terrain):
		return
	var lods := 6
	if dist <= 260.0:
		lods = 4
	elif dist <= 480.0:
		lods = 5
	elif dist <= 850.0:
		lods = 6
	else:
		lods = 7
	terrain.mesh_lods = lods
	if is_instance_valid(cam) and terrain.has_method("set_camera"):
		terrain.set_camera(cam)

func aplicar_calidad_terreno(calidad: int, follaje_calidad: int, dist_render: float) -> void:
	if not is_instance_valid(terrain):
		return
	# Ajustar LODs del terreno y radio de colisión dinámica según calidad y distancia
	var lods := 5
	match calidad:
		0: lods = 4
		1: lods = 5
		2: lods = 6
		_: lods = 7
	if dist_render <= 260.0:
		lods = mini(lods, 4)
	elif dist_render <= 480.0:
		lods = mini(lods, 5)
	terrain.mesh_lods = lods

	if terrain.collision_mode != 0:
		match calidad:
			0: terrain.collision_radius = 48
			1: terrain.collision_radius = 72
			_: terrain.collision_radius = 96

	# Ajustar follaje (hierba/flores) para evitar overdraw en GPU móvil
	if terrain.assets and terrain.assets.mesh_list:
		for i in range(terrain.assets.mesh_list.size()):
			var ma: Terrain3DMeshAsset = terrain.assets.mesh_list[i]
			if not ma:
				continue
			var base_density := 1.0
			if i < FOLLAJE_CATALOGO.size():
				base_density = float(FOLLAJE_CATALOGO[i].get("density", 1.0))
			var mat_f := ma.material_override as StandardMaterial3D
			match follaje_calidad:
				0: # Apagado
					ma.density = 0.0
					ma.lod0_range = 0.0
					ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
				1: # Bajo
					ma.density = base_density * 0.45
					ma.lod0_range = 35.0
					ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
					if mat_f:
						mat_f.backlight_enabled = false
						mat_f.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
				2: # Medio
					ma.density = base_density * 0.75
					ma.lod0_range = 70.0
					ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
					if mat_f:
						mat_f.backlight_enabled = false
						mat_f.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
				_: # Alto
					ma.density = base_density
					ma.lod0_range = 128.0
					ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_ON
					if mat_f:
						mat_f.backlight_enabled = true
						mat_f.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		if terrain.assets.has_method("update_mesh_list"):
			terrain.assets.update_mesh_list()

func _obtener_tamano_textura_terreno() -> int:
	var es_movil_o_compat := OS.has_feature("mobile") or OS.get_name() in ["Android", "iOS"] or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var sm := get_node_or_null("/root/SettingsManager")
	var es_bajo_ram := false
	if sm:
		es_bajo_ram = bool(sm.get("modo_bajo_ram")) or int(sm.get("current_calidad")) == 0
	if es_movil_o_compat and es_bajo_ram:
		return 256
	if es_movil_o_compat:
		return 512
	# En modo juego (CargadorMapas) 512 reduce 4x el tiempo de descompresión/mipmap en primera carga
	return 512

func _construir_assets_terreno() -> Terrain3DAssets:
	var tam_tex: int = _obtener_tamano_textura_terreno()
	var clave_assets: String = "assets_%d" % tam_tex
	if _cache_assets_terreno.has(clave_assets):
		var cached_assets = _cache_assets_terreno[clave_assets]
		if cached_assets is Terrain3DAssets:
			return cached_assets

	var assets := Terrain3DAssets.new()
	var lista_meshes: Array[Terrain3DMeshAsset] = []
	for f_info in FOLLAJE_CATALOGO:
		var ma := Terrain3DMeshAsset.new()
		ma.id = int(f_info["mesh_id"])
		ma.name = str(f_info["nombre"])
		ma.generated_type = Terrain3DMeshAsset.TYPE_TEXTURE_CARD
		ma.height_offset = float(f_info["height_offset"])
		ma.density = float(f_info["density"])
		ma.last_lod = 0
		ma.last_shadow_lod = 0
		ma.lod0_range = 128.0
		var mat_f := StandardMaterial3D.new()
		mat_f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat_f.alpha_scissor_threshold = 0.42
		mat_f.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_f.vertex_color_use_as_albedo = true
		mat_f.backlight_enabled = true
		mat_f.backlight = Color(0.5, 0.5, 0.5)
		mat_f.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat_f.distance_fade_min_distance = 128.0
		mat_f.distance_fade_max_distance = 96.0
		var ruta_tex: String = str(f_info["tex"])
		if ResourceLoader.exists(ruta_tex):
			mat_f.albedo_texture = load(ruta_tex) as Texture2D
		ma.material_override = mat_f
		lista_meshes.append(ma)
	assets.mesh_list = lista_meshes
	if assets.has_method("set_mesh_asset"):
		for idx in lista_meshes.size():
			assets.set_mesh_asset(idx, lista_meshes[idx])
	if assets.has_method("update_mesh_list"):
		assets.update_mesh_list()

	var lista_texturas: Array[Terrain3DTextureAsset] = []
	for idx in MATERIALES_PINTURA.size():
		var mat_info: Dictionary = MATERIALES_PINTURA[idx]
		var tex_asset := _crear_textura_terreno(
			idx,
			mat_info["nombre"],
			mat_info["albedo"],
			mat_info["normal"],
			mat_info["fallback"],
			mat_info["tinte"]
		)
		lista_texturas.append(tex_asset)
	assets.texture_list = lista_texturas
	if assets.has_method("set_texture_asset"):
		for idx in lista_texturas.size():
			assets.set_texture_asset(idx, lista_texturas[idx])
	if assets.has_method("update_texture_list"):
		assets.update_texture_list()
	_cache_assets_terreno[clave_assets] = assets
	return assets

func _crear_textura_terreno(
	id_tex: int,
	nombre: String,
	ruta_albedo: String,
	ruta_normal: String,
	fallback_albedo: String,
	color_tinte: Color
) -> Terrain3DTextureAsset:
	var tex_asset := Terrain3DTextureAsset.new()
	tex_asset.id = id_tex
	tex_asset.name = nombre
	tex_asset.albedo_color = color_tinte
	tex_asset.uv_scale = 0.22
	tex_asset.normal_depth = 1.65
	tex_asset.ao_strength = 0.85
	tex_asset.detiling_rotation = 0.15

	var tamano_tex: int = _obtener_tamano_textura_terreno()

	var tex_albedo := _normalizar_textura(ruta_albedo, fallback_albedo, tamano_tex)
	if tex_albedo:
		tex_asset.albedo_texture = tex_albedo

	var tex_normal := _normalizar_textura(ruta_normal, "", tamano_tex)
	if tex_normal:
		tex_asset.normal_texture = tex_normal
	return tex_asset

func _normalizar_textura(ruta: String, fallback: String, tamano: int = 512) -> Texture2D:
	var clave_cache: String = "%s|%s|%d" % [ruta, fallback, tamano]
	if _cache_texturas_norm.has(clave_cache):
		var cached_tex = _cache_texturas_norm[clave_cache]
		if cached_tex is Texture2D:
			return cached_tex

	var tex: Texture2D = null
	if not ruta.is_empty() and ResourceLoader.exists(ruta):
		tex = load(ruta) as Texture2D
	if not tex and not fallback.is_empty() and ResourceLoader.exists(fallback):
		tex = load(fallback) as Texture2D
	if not tex:
		return null

	var img := tex.get_image()
	if not img:
		_cache_texturas_norm[clave_cache] = tex
		return tex
	if img.is_compressed():
		if img.decompress() != OK:
			if not fallback.is_empty() and ResourceLoader.exists(fallback):
				var tex_fb := load(fallback) as Texture2D
				if tex_fb:
					var img_fb := tex_fb.get_image()
					if img_fb and (not img_fb.is_compressed() or img_fb.decompress() == OK):
						img = img_fb
	if img.get_width() != tamano or img.get_height() != tamano:
		img.resize(tamano, tamano, Image.INTERPOLATE_NEAREST)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var resultado: ImageTexture = ImageTexture.create_from_image(img)
	_cache_texturas_norm[clave_cache] = resultado
	return resultado

func configurar_camara(cam: Camera3D) -> void:
	if terrain and is_instance_valid(terrain) and cam and is_instance_valid(cam):
		terrain.set_camera(cam)
		terrain.set_clipmap_target(cam)

func _cargar_pincel_por_defecto() -> void:
	var path_brush = "res://addons/terrain_3d/brushes/circle1.exr"
	if FileAccess.file_exists(path_brush):
		var img = Image.load_from_file(path_brush)
		if img:
			img.resize(512, 512, Image.INTERPOLATE_CUBIC)
			var tex = ImageTexture.create_from_image(img)
			_brush_images = [img, tex]
			return

	# Fallback procedimental para garantizar siempre [Image, Texture]
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	var centro := Vector2(128, 128)
	var radio_max := 128.0
	for x in 256:
		for y in 256:
			var d = centro.distance_to(Vector2(x, y))
			var v = clamp(1.0 - (d / radio_max), 0.0, 1.0)
			v = smoothstep(0.0, 1.0, v)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex = ImageTexture.create_from_image(img)
	_brush_images = [img, tex]

func _crear_cursor_pincel() -> void:
	_cursor_pincel = MeshInstance3D.new()
	_cursor_pincel.name = "CursorPincel"

	var box := BoxMesh.new()
	box.size = Vector3(2.2, 2.2, 2.2)
	_cursor_pincel.mesh = box
	_cursor_pincel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 color_principal : source_color = vec4(1.0, 0.773, 0.180, 0.95);
uniform vec4 color_secundario : source_color = vec4(0.85, 0.90, 0.96, 0.55);
uniform vec3 centro_pincel = vec3(0.0);
uniform float radio_cursor = 25.0;
uniform float radio_nucleo = 0.71;

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	if (depth <= 0.00001) {
		discard;
	}

	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;

	vec3 delta = world_pos - centro_pincel;
	float r = length(delta) / max(radio_cursor, 0.01);
	if (r > 1.0) {
		discard;
	}

	// Aro exterior fino y nítido (0.965 - 1.0)
	float aro_ext = smoothstep(0.965, 0.975, r) * (1.0 - smoothstep(0.994, 1.0, r));
	// Aro interior de núcleo sólido con trazado suave
	float aro_int = smoothstep(radio_nucleo - 0.010, radio_nucleo - 0.002, r) * (1.0 - smoothstep(radio_nucleo + 0.005, radio_nucleo + 0.013, r)) * 0.45;

	// 4 marcas cardinales en el plano XZ relativo
	vec2 p_xz = delta.xz / max(radio_cursor, 0.01);
	float eje_x = step(abs(p_xz.y), 0.022) * step(0.88, r) * step(r, 1.0);
	float eje_y = step(abs(p_xz.x), 0.022) * step(0.88, r) * step(r, 1.0);
	float marcas = clamp(eje_x + eje_y, 0.0, 1.0) * 0.85;

	// Relleno radial translúcido sutil
	float relleno = mix(0.05, 0.16, smoothstep(0.0, 0.98, r)) * (1.0 - smoothstep(0.975, 1.0, r));

	vec3 col = mix(color_principal.rgb, color_secundario.rgb, clamp(aro_int * 1.5, 0.0, 0.6));
	float alpha = clamp(aro_ext * color_principal.a + aro_int + marcas + relleno, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_cursor_pincel.material_override = mat
	_cursor_pincel.visible = false
	add_child(_cursor_pincel)

	_cursor_centro = MeshInstance3D.new()
	_cursor_centro.name = "CursorCentro"
	var sph := SphereMesh.new()
	sph.radius = 0.32
	sph.height = 0.64
	_cursor_centro.mesh = sph
	_cursor_centro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_c := StandardMaterial3D.new()
	mat_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_c.albedo_color = Color(1.0, 0.773, 0.180, 0.98)
	mat_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_c.no_depth_test = true
	_cursor_centro.material_override = mat_c
	_cursor_centro.visible = false
	add_child(_cursor_centro)

func actualizar_cursor(pos_mundo: Vector3, visible_en_pantalla: bool) -> void:
	if not _cursor_pincel:
		return
	_cursor_pincel.visible = visible_en_pantalla
	if _cursor_centro:
		_cursor_centro.visible = visible_en_pantalla
	if visible_en_pantalla:
		_cursor_pincel.global_position = pos_mundo
		_cursor_pincel.scale = Vector3.ONE * max(radio_pincel, 0.1)
		var mat := _cursor_pincel.material_override as ShaderMaterial
		if mat:
			mat.set_shader_parameter("centro_pincel", pos_mundo)
			mat.set_shader_parameter("radio_cursor", radio_pincel)
			var es_pintura: bool = modo_actual in [ModoTerreno.PINTAR_CESPED, ModoTerreno.PINTAR_TIERRA, ModoTerreno.PINTAR_ROCA, ModoTerreno.PINTAR_MATERIAL, ModoTerreno.PINTAR_FOLLAJE, ModoTerreno.BORRAR_FOLLAJE]
			mat.set_shader_parameter("radio_nucleo", _obtener_nucleo_pintura() if es_pintura else 0.72)
		if _cursor_centro:
			_cursor_centro.global_position = pos_mundo

func establecer_perfil(tipo: int) -> void:
	perfil_actual = clamp(tipo, 0, 2)
	_generar_textura_perfil()
	actualizar_parametros_pincel()

func _generar_textura_perfil() -> void:
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	var centro := Vector2(128, 128)
	var radio_max := 128.0
	for x in 256:
		for y in 256:
			var d = centro.distance_to(Vector2(x, y))
			var dist_norm = clamp(d / radio_max, 0.0, 1.0)
			var v: float = 0.0
			match perfil_actual:
				0: # Suave (Gaussian/Smoothstep)
					v = smoothstep(1.0, 0.0, dist_norm)
				1: # Medio (Linear Cone)
					v = clamp(1.0 - dist_norm, 0.0, 1.0)
				2: # Fuerte (Pico escarpado)
					v = pow(clamp(1.0 - dist_norm, 0.0, 1.0), 0.45)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex = ImageTexture.create_from_image(img)
	_brush_images = [img, tex]

func establecer_modo(nuevo_modo: ModoTerreno) -> void:
	modo_actual = nuevo_modo
	if nuevo_modo != ModoTerreno.PENDIENTE:
		limpiar_pendiente()
	actualizar_parametros_pincel()

func establecer_info_vista(modo: int) -> void:
	if terrain and terrain.material:
		terrain.material.set_shader_param("info_vista_modo", clampi(modo, 0, 3))

func establecer_material_pintura(id_material: String) -> void:
	for idx in MATERIALES_PINTURA.size():
		if MATERIALES_PINTURA[idx]["id"] == id_material:
			textura_pintura_actual = idx
			modo_actual = ModoTerreno.PINTAR_MATERIAL
			actualizar_parametros_pincel()
			return
	textura_pintura_actual = 0
	modo_actual = ModoTerreno.PINTAR_MATERIAL
	actualizar_parametros_pincel()

func establecer_follaje_pintura(id_follaje: String) -> void:
	for f_info in FOLLAJE_CATALOGO:
		if f_info["id"] == id_follaje:
			follaje_mesh_actual = int(f_info["mesh_id"])
			follaje_escala_pct = float(f_info.get("escala", 100.0))
			modo_actual = ModoTerreno.BORRAR_FOLLAJE if follaje_borrar_activo else ModoTerreno.PINTAR_FOLLAJE
			actualizar_parametros_pincel()
			return
	follaje_mesh_actual = 0
	modo_actual = ModoTerreno.BORRAR_FOLLAJE if follaje_borrar_activo else ModoTerreno.PINTAR_FOLLAJE
	actualizar_parametros_pincel()

func establecer_densidad_follaje(densidad: float) -> void:
	follaje_densidad = clampf(densidad, 0.05, 1.0)

func establecer_escala_follaje(escala_pct: float) -> void:
	follaje_escala_pct = clampf(escala_pct, 30.0, 300.0)

func establecer_borrar_follaje(borrar: bool) -> void:
	follaje_borrar_activo = borrar
	if modo_actual in [ModoTerreno.PINTAR_FOLLAJE, ModoTerreno.BORRAR_FOLLAJE]:
		modo_actual = ModoTerreno.BORRAR_FOLLAJE if borrar else ModoTerreno.PINTAR_FOLLAJE

func establecer_radio(radio: float) -> void:
	radio_pincel = clamp(radio, 3.0, 150.0)
	actualizar_parametros_pincel()

func establecer_fuerza(fuerza: float) -> void:
	fuerza_pincel = clamp(fuerza, 0.05, 1.0)
	actualizar_parametros_pincel()

func establecer_altura_objetivo(altura: float) -> void:
	altura_objetivo = altura
	actualizar_parametros_pincel()

func establecer_suavizado_borde(suavizado: float) -> void:
	suavizado_borde_pintura = clampf(suavizado, 0.0, 1.0)
	actualizar_parametros_pincel()

func _obtener_nucleo_pintura() -> float:
	return lerpf(0.98, 0.08, clampf(suavizado_borde_pintura, 0.0, 1.0))

func actualizar_parametros_pincel() -> void:
	# Sincroniza los parámetros del pincel para el procesador en tiempo real
	pass

func _obtener_id_textura_actual() -> int:
	match modo_actual:
		ModoTerreno.PINTAR_CESPED:
			return 0
		ModoTerreno.PINTAR_TIERRA:
			return 3
		ModoTerreno.PINTAR_ROCA:
			return 7
		ModoTerreno.PINTAR_MATERIAL:
			return clamp(textura_pintura_actual, 0, MATERIALES_PINTURA.size() - 1)
	return 0

func _calcular_peso_perfil(dist_norm: float) -> float:
	match perfil_actual:
		0: # Suave
			return smoothstep(1.0, 0.0, dist_norm)
		1: # Medio
			return clamp(1.0 - dist_norm, 0.0, 1.0)
		2: # Fuerte
			return pow(clamp(1.0 - dist_norm, 0.0, 1.0), 0.45)
	return smoothstep(1.0, 0.0, dist_norm)

var _ultimo_update_maps_ms: int = 0

func _asegurar_region_en(data: Terrain3DData, pt: Vector3) -> bool:
	if is_nan(pt.x) or is_nan(pt.z) or is_inf(pt.x) or is_inf(pt.z):
		return false
	if absf(pt.x) > 8192.0 or absf(pt.z) > 8192.0:
		return false
	# Evitar crear regiones de 1024x1024 en caliente durante un trazo (previene TDR en GPU integrada/móvil)
	return data.has_regionp(pt)

func _aplicar_pincel_en_tiempo_real(pos_mundo: Vector3) -> void:
	if not terrain or not terrain.data:
		return
	if is_nan(pos_mundo.x) or is_nan(pos_mundo.z) or absf(pos_mundo.x) > 8192.0 or absf(pos_mundo.z) > 8192.0:
		return

	var data := terrain.data
	if modo_actual == ModoTerreno.PINTAR_FOLLAJE or modo_actual == ModoTerreno.BORRAR_FOLLAJE:
		if not _asegurar_region_en(data, pos_mundo):
			return
		if terrain.instancer:
			var params_inst := {
				"size": maxf(radio_pincel * 2.0, 2.0),
				"strength": clampf(follaje_densidad, 0.05, 1.0),
				"mesh_asset_ids": [follaje_mesh_actual],
				"fixed_scale": follaje_escala_pct,
				"random_scale": 25.0,
				"fixed_spin": 0.0,
				"random_spin": 360.0,
				"fixed_tilt": 0.0,
				"random_tilt": 12.0,
				"align_to_normal": true,
				"vertex_color": Color.WHITE,
				"random_hue": 8.0,
				"random_darken": 30.0,
				"height_offset": 0.0,
				"random_height": 0.04,
				"on_collision": false,
				"raycast_height": 10.0
			}
			if modo_actual == ModoTerreno.PINTAR_FOLLAJE:
				var ctrl_carr = get_parent().find_child("ControladorCarreteras", true, false) if get_parent() else null
				var zonas_via: Array[Dictionary] = []
				if ctrl_carr and ctrl_carr.has_method("obtener_puntos_limpieza_carretera_en_radio"):
					zonas_via = ctrl_carr.obtener_puntos_limpieza_carretera_en_radio(pos_mundo, radio_pincel)
				var cursor_en_via := false
				var p_xz := Vector2(pos_mundo.x, pos_mundo.z)
				for z in zonas_via:
					var pz := z["pos"] as Vector3
					var half_w := float(z["ancho"]) * 0.5
					if p_xz.distance_to(Vector2(pz.x, pz.z)) <= half_w:
						cursor_en_via = true
						break
				if not cursor_en_via:
					terrain.instancer.add_instances(pos_mundo, params_inst)
					if not zonas_via.is_empty():
						for z in zonas_via:
							var params_limpiar := params_inst.duplicate()
							params_limpiar["size"] = float(z["ancho"])
							params_limpiar["strength"] = 1.0
							params_limpiar["raycast_height"] = 25.0
							params_limpiar["mesh_asset_ids"] = [follaje_mesh_actual]
							terrain.instancer.remove_instances(z["pos"] as Vector3, params_limpiar)
			else:
				terrain.instancer.remove_instances(pos_mundo, params_inst)
			terreno_modificado.emit()
		return

	var paso: float = max(terrain.vertex_spacing, 1.0)
	var radio: float = max(radio_pincel, paso)
	var radio_sq: float = radio * radio

	var cx: float = snappedf(pos_mundo.x, paso)
	var cz: float = snappedf(pos_mundo.z, paso)
	var pasos_r: int = int(ceil(radio / paso))

	var es_pintura := modo_actual in [
		ModoTerreno.PINTAR_CESPED,
		ModoTerreno.PINTAR_TIERRA,
		ModoTerreno.PINTAR_ROCA,
		ModoTerreno.PINTAR_MATERIAL
	]

	if es_pintura:
		var tex_id: int = _obtener_id_textura_actual()
		var nucleo_lim: float = _obtener_nucleo_pintura()
		var mat_t := terrain.material
		var auto_base: int = 0
		var auto_overlay: int = 1
		var auto_slope_v: float = 1.0
		var auto_height_red: float = 0.1
		if mat_t:
			var v_ab = mat_t.get_shader_param("auto_base_texture")
			if v_ab != null: auto_base = int(v_ab)
			var v_ao = mat_t.get_shader_param("auto_overlay_texture")
			if v_ao != null: auto_overlay = int(v_ao)
			var v_as = mat_t.get_shader_param("auto_slope")
			if v_as != null: auto_slope_v = float(v_as)
			var v_ah = mat_t.get_shader_param("auto_height_reduction")
			if v_ah != null: auto_height_red = float(v_ah)

		for ix in range(-pasos_r, pasos_r + 1):
			var wx: float = cx + ix * paso
			for iz in range(-pasos_r, pasos_r + 1):
				var wz: float = cz + iz * paso
				var dx: float = wx - pos_mundo.x
				var dz: float = wz - pos_mundo.z
				var d_sq: float = dx * dx + dz * dz
				if d_sq > radio_sq:
					continue
				var pt := Vector3(wx, 0.0, wz)
				if not _asegurar_region_en(data, pt):
					continue
				var dist_norm: float = sqrt(d_sq) / radio
				var era_auto: bool = bool(data.get_control_auto(pt))
				var base_actual: int = int(data.get_control_base_id(pt))
				var overlay_actual: int = int(data.get_control_overlay_id(pt))
				var blend_actual: float = float(data.get_control_blend(pt))

				# Saltar celdas ya pintadas con la misma textura en el núcleo del pincel (~80% menos CPU al arrastrar)
				if not era_auto and dist_norm <= nucleo_lim and base_actual == tex_id and overlay_actual == tex_id and blend_actual <= 0.01:
					continue

				var k_p := Vector2(wx, wz)
				if not _trazo_ctrl_antes.has(k_p):
					_trazo_ctrl_antes[k_p] = [era_auto, base_actual, overlay_actual, blend_actual]
				if era_auto:
					data.set_control_auto(pt, false)
					var wy: float = data.get_height(pt)
					if is_nan(wy): wy = pos_mundo.y
					var hx0: float = data.get_height(Vector3(wx - paso, 0.0, wz))
					var hx1: float = data.get_height(Vector3(wx + paso, 0.0, wz))
					var hz0: float = data.get_height(Vector3(wx, 0.0, wz - paso))
					var hz1: float = data.get_height(Vector3(wx, 0.0, wz + paso))
					if is_nan(hx0): hx0 = wy
					if is_nan(hx1): hx1 = wy
					if is_nan(hz0): hz0 = wy
					if is_nan(hz1): hz1 = wy
					var nrm_y: float = Vector3(hx0 - hx1, 2.0 * paso, hz0 - hz1).normalized().y
					var auto_blend: float = clampf(auto_slope_v * 2.0 * (nrm_y - 1.0) + 1.0 - auto_height_red * 0.01 * wy, 0.0, 1.0)
					base_actual = auto_overlay if auto_blend >= 0.5 else auto_base
					overlay_actual = base_actual
					blend_actual = 0.0
					data.set_control_base_id(pt, base_actual)
					data.set_control_overlay_id(pt, overlay_actual)
					data.set_control_blend(pt, 0.0)

				var nuevo_base: int = base_actual
				var nuevo_over: int = overlay_actual
				var nuevo_blend_res: float = blend_actual
				if dist_norm <= nucleo_lim:
					nuevo_base = tex_id
					nuevo_over = tex_id
					nuevo_blend_res = 0.0
					data.set_control_base_id(pt, tex_id)
					data.set_control_overlay_id(pt, tex_id)
					data.set_control_blend(pt, 0.0)
				else:
					var nuevo_blend: float = smoothstep(1.0, nucleo_lim, dist_norm)
					if base_actual == tex_id:
						if overlay_actual != tex_id:
							nuevo_blend_res = clampf(minf(blend_actual, 1.0 - nuevo_blend), 0.0, 1.0)
							data.set_control_blend(pt, nuevo_blend_res)
					elif overlay_actual == tex_id:
						nuevo_blend_res = clampf(maxf(blend_actual, nuevo_blend), 0.0, 1.0)
						data.set_control_blend(pt, nuevo_blend_res)
					elif blend_actual > 0.5:
						nuevo_base = overlay_actual
						nuevo_over = tex_id
						nuevo_blend_res = clampf(nuevo_blend, 0.0, 1.0)
						data.set_control_base_id(pt, nuevo_base)
						data.set_control_overlay_id(pt, tex_id)
						data.set_control_blend(pt, nuevo_blend_res)
					else:
						nuevo_over = tex_id
						nuevo_blend_res = clampf(nuevo_blend, 0.0, 1.0)
						data.set_control_overlay_id(pt, tex_id)
						data.set_control_blend(pt, nuevo_blend_res)
				_trazo_ctrl_despues[k_p] = [false, nuevo_base, nuevo_over, nuevo_blend_res]
		var ahora_ms: int = Time.get_ticks_msec()
		if ahora_ms - _ultimo_update_maps_ms >= 85:
			_ultimo_update_maps_ms = ahora_ms
			data.update_maps(1, true, false) # 1 = Terrain3DRegion.MapType.Control (throttled a 85ms)
	else:
		# Esculpido en tiempo real (Elevar, Bajar, Aplanar, Suavizar)
		var muestras_suavizado: Array = []
		if modo_actual == ModoTerreno.SUAVIZAR:
			for ix in range(-pasos_r, pasos_r + 1):
				var wx: float = cx + ix * paso
				for iz in range(-pasos_r, pasos_r + 1):
					var wz: float = cz + iz * paso
					var dx: float = wx - pos_mundo.x
					var dz: float = wz - pos_mundo.z
					var d_sq: float = dx * dx + dz * dz
					if d_sq > radio_sq:
						continue
					var pt := Vector3(wx, 0.0, wz)
					if not _asegurar_region_en(data, pt):
						continue
					var h0: float = data.get_height(pt)
					if is_nan(h0):
						h0 = 0.0
					var h_n: float = data.get_height(Vector3(wx, 0.0, wz - paso))
					var h_s: float = data.get_height(Vector3(wx, 0.0, wz + paso))
					var h_e: float = data.get_height(Vector3(wx + paso, 0.0, wz))
					var h_o: float = data.get_height(Vector3(wx - paso, 0.0, wz))
					var suma: float = h0
					var cnt: int = 1
					for hv in [h_n, h_s, h_e, h_o]:
						if not is_nan(hv):
							suma += hv
							cnt += 1
					var peso: float = _calcular_peso_perfil(sqrt(d_sq) / radio) * fuerza_pincel
					muestras_suavizado.append([pt, lerpf(h0, suma / float(cnt), clampf(peso, 0.0, 1.0))])
			for m in muestras_suavizado:
				var p_m: Vector3 = m[0]
				var prot_s: float = _factor_proteccion_en(p_m)
				if prot_s <= 0.001:
					continue
				var k_m := Vector2(p_m.x, p_m.z)
				var h_orig_s: float = data.get_height(p_m)
				if is_nan(h_orig_s):
					h_orig_s = 0.0
				var h_final_s: float = lerpf(h_orig_s, float(m[1]), prot_s)
				if not _trazo_snap_antes.has(k_m):
					_trazo_snap_antes[k_m] = h_orig_s
				_trazo_snap_despues[k_m] = h_final_s
				data.set_height(p_m, h_final_s)
		else:
			for ix in range(-pasos_r, pasos_r + 1):
				var wx: float = cx + ix * paso
				for iz in range(-pasos_r, pasos_r + 1):
					var wz: float = cz + iz * paso
					var dx: float = wx - pos_mundo.x
					var dz: float = wz - pos_mundo.z
					var d_sq: float = dx * dx + dz * dz
					if d_sq > radio_sq:
						continue
					var pt := Vector3(wx, 0.0, wz)
					var prot: float = _factor_proteccion_en(pt)
					if prot <= 0.001:
						continue
					if not _asegurar_region_en(data, pt):
						continue
					var h_actual: float = data.get_height(pt)
					if is_nan(h_actual):
						h_actual = 0.0
					var peso: float = _calcular_peso_perfil(sqrt(d_sq) / radio) * fuerza_pincel * prot
					var h_nueva: float = h_actual
					match modo_actual:
						ModoTerreno.ELEVAR:
							h_nueva = h_actual + peso * 1.2
						ModoTerreno.BAJAR:
							h_nueva = h_actual - peso * 1.2
						ModoTerreno.APLANAR:
							h_nueva = lerpf(h_actual, altura_objetivo, clampf(peso, 0.0, 1.0))
					var k_pt := Vector2(wx, wz)
					if not _trazo_snap_antes.has(k_pt):
						_trazo_snap_antes[k_pt] = h_actual
					_trazo_snap_despues[k_pt] = h_nueva
					data.set_height(pt, h_nueva)
		var ahora_h_ms: int = Time.get_ticks_msec()
		if ahora_h_ms - _ultimo_update_maps_ms >= 33:
			_ultimo_update_maps_ms = ahora_h_ms
			data.update_maps(0, true, false)

var bloqueado_en_prueba: bool = false
var _trazo_snap_antes: Dictionary = {}
var _trazo_snap_despues: Dictionary = {}
var _trazo_ctrl_antes: Dictionary = {}
var _trazo_ctrl_despues: Dictionary = {}
var _ultima_pos_trazo: Vector3 = Vector3(1e9, 1e9, 1e9)
var _ultimo_trazo_ms: int = 0

var _zonas_protegidas: Array[Dictionary] = [] # { "inv": Transform3D, "hx": float, "hz": float, "borde": float }

func comenzar_trazo(pos_mundo: Vector3) -> void:
	if bloqueado_en_prueba or modo_actual == ModoTerreno.LOTES:
		return
	_trazo_activo = true
	_recopilar_zonas_protegidas()
	_trazo_snap_antes.clear()
	_trazo_snap_despues.clear()
	_trazo_ctrl_antes.clear()
	_trazo_ctrl_despues.clear()
	_ultimo_update_maps_ms = 0
	_ultima_pos_trazo = pos_mundo
	_ultimo_trazo_ms = Time.get_ticks_msec()
	_aplicar_pincel_en_tiempo_real(pos_mundo)
	terreno_modificado.emit()

func aplicar_trazo(pos_mundo: Vector3, _rot_camara: float = 0.0) -> void:
	if bloqueado_en_prueba or not _trazo_activo or modo_actual == ModoTerreno.LOTES:
		return
	var ahora_ms := Time.get_ticks_msec()
	var paso_min: float = maxf(1.0, radio_pincel * 0.12)
	if pos_mundo.distance_squared_to(_ultima_pos_trazo) < (paso_min * paso_min) and (ahora_ms - _ultimo_trazo_ms) < 60:
		return
	_ultima_pos_trazo = pos_mundo
	_ultimo_trazo_ms = ahora_ms
	_aplicar_pincel_en_tiempo_real(pos_mundo)

func finalizar_trazo() -> void:
	if bloqueado_en_prueba or not _trazo_activo:
		return
	_trazo_activo = false
	if terrain and terrain.data:
		terrain.data.update_maps(3, true, true) # 3 = Terrain3DRegion.MapType.Max + mipmaps
	if not _trazo_snap_antes.is_empty():
		trazo_completado_con_undo.emit(_trazo_snap_antes.duplicate(), _trazo_snap_despues.duplicate())
		_trazo_snap_antes.clear()
		_trazo_snap_despues.clear()
	if not _trazo_ctrl_antes.is_empty():
		pintura_completada_con_undo.emit(_trazo_ctrl_antes.duplicate(), _trazo_ctrl_despues.duplicate())
		_trazo_ctrl_antes.clear()
		_trazo_ctrl_despues.clear()
	terreno_modificado.emit()


var _contenedor_lotes: Node3D = null

func mostrar_lotes_disponibles(activo: bool) -> void:
	if not is_instance_valid(_contenedor_lotes):
		_contenedor_lotes = Node3D.new()
		_contenedor_lotes.name = "LotesDisponibles3D"
		add_child(_contenedor_lotes)
	for ch in _contenedor_lotes.get_children():
		ch.queue_free()
	_contenedor_lotes.visible = activo
	if not activo or not is_instance_valid(terrain) or not terrain.data:
		return

	var locs: Array = terrain.data.get_region_locations()
	var ocupados: Dictionary = {}
	for v in locs:
		ocupados[Vector2i(int(v.x), int(v.y))] = true

	var candidatos: Dictionary = {}
	for k: Vector2i in ocupados.keys():
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nc: Vector2i = k + d
			if not ocupados.has(nc):
				candidatos[nc] = true

	var r_size: float = float(terrain.region_size) if "region_size" in terrain else 1024.0
	var mat_lote := StandardMaterial3D.new()
	mat_lote.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_lote.albedo_color = Color(0.88, 0.68, 0.28, 0.72)
	mat_lote.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_lote.cull_mode = BaseMaterial3D.CULL_DISABLED

	for coord: Vector2i in candidatos.keys():
		var cx: float = (float(coord.x) + 0.5) * r_size
		var cz: float = (float(coord.y) + 0.5) * r_size
		var nodo := Node3D.new()
		nodo.position = Vector3(cx, 1.5, cz)
		_contenedor_lotes.add_child(nodo)

		# Marco perimetral del lote (1024 x 1024)
		var hw: float = r_size * 0.5 - 6.0
		var grosor: float = 8.0
		for sz in [-hw, hw]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(hw * 2.0 + grosor, 2.0, grosor)
			m.mesh = b
			m.material_override = mat_lote
			m.position = Vector3(0.0, 0.0, sz)
			nodo.add_child(m)
		for sx in [-hw, hw]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(grosor, 2.0, hw * 2.0)
			m.mesh = b
			m.material_override = mat_lote
			m.position = Vector3(sx, 0.0, 0.0)
			nodo.add_child(m)

		var lbl := Label3D.new()
		lbl.text = "＋\nAÑADIR LOTE"
		lbl.font_size = 128
		lbl.pixel_size = 0.35
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(0.95, 0.80, 0.42, 0.96)
		lbl.outline_size = 14
		lbl.outline_modulate = Color(0.06, 0.07, 0.09, 0.90)
		lbl.position = Vector3(0.0, 36.0, 0.0)
		nodo.add_child(lbl)


func obtener_datos_mapa_lotes() -> Dictionary:
	var r_size: float = float(terrain.region_size) if (is_instance_valid(terrain) and "region_size" in terrain) else 1024.0
	var ocupados: Array[Vector2i] = []
	var occ_dict: Dictionary = {}
	if is_instance_valid(terrain) and terrain.data:
		for v in terrain.data.get_region_locations():
			var c := Vector2i(int(v.x), int(v.y))
			ocupados.append(c)
			occ_dict[c] = true
	var cand_dict: Dictionary = {}
	var candidatos: Array[Vector2i] = []
	for k: Vector2i in occ_dict.keys():
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nc: Vector2i = k + d
			if not occ_dict.has(nc) and not cand_dict.has(nc):
				cand_dict[nc] = true
				candidatos.append(nc)
	return {"region_size": r_size, "ocupados": ocupados, "candidatos": candidatos}

func intentar_agregar_lote_en_coord(coord: Vector2i) -> Dictionary:
	if not is_instance_valid(terrain) or not terrain.data:
		return {"ok": false}
	var data := terrain.data
	if data.has_region(coord):
		return {"ok": false, "motivo": "ocupado"}

	var adyacente := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if data.has_region(coord + d):
			adyacente = true
			break
	if not adyacente:
		return {"ok": false, "motivo": "no_adyacente"}

	data.add_region_blank(coord, false)
	data.update_maps(3, true, true)
	if is_instance_valid(_contenedor_lotes) and _contenedor_lotes.visible:
		mostrar_lotes_disponibles(true)
	terreno_modificado.emit()
	return {"ok": true, "coord": coord}

func intentar_agregar_lote_en(pos_mundo: Vector3) -> Dictionary:
	if not is_instance_valid(terrain) or not terrain.data:
		return {"ok": false}
	var r_size: float = float(terrain.region_size) if "region_size" in terrain else 1024.0
	var coord := Vector2i(int(floorf(pos_mundo.x / r_size)), int(floorf(pos_mundo.z / r_size)))
	return intentar_agregar_lote_en_coord(coord)

var _punto_pendiente_a: Vector3 = Vector3.ZERO
var _tiene_punto_pendiente_a: bool = false
var _marcador_pendiente_a: MeshInstance3D = null

func limpiar_pendiente() -> void:
	_tiene_punto_pendiente_a = false
	if is_instance_valid(_marcador_pendiente_a):
		_marcador_pendiente_a.visible = false

func clic_pendiente(pos_mundo: Vector3) -> Dictionary:
	if not _tiene_punto_pendiente_a:
		_punto_pendiente_a = pos_mundo
		_punto_pendiente_a.y = obtener_altura(pos_mundo)
		_tiene_punto_pendiente_a = true
		if not is_instance_valid(_marcador_pendiente_a):
			_marcador_pendiente_a = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.9; sm.height = 1.8
			_marcador_pendiente_a.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.95, 0.72, 0.15)
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.72, 0.15)
			mat.emission_energy_multiplier = 1.8
			_marcador_pendiente_a.material_override = mat
			add_child(_marcador_pendiente_a)
		_marcador_pendiente_a.global_position = _punto_pendiente_a + Vector3(0.0, 0.9, 0.0)
		_marcador_pendiente_a.visible = true
		return {"paso": 1, "altura": _punto_pendiente_a.y}
	var p_b := pos_mundo
	p_b.y = obtener_altura(pos_mundo)
	var ok := _aplicar_rampa(_punto_pendiente_a, p_b)
	limpiar_pendiente()
	return {"paso": 2, "ok": ok, "h_a": _punto_pendiente_a.y, "h_b": p_b.y}

func _aplicar_rampa(p_a: Vector3, p_b: Vector3) -> bool:
	if not terrain or not terrain.data:
		return false
	var data := terrain.data
	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var a2 := Vector2(p_a.x, p_a.z)
	var b2 := Vector2(p_b.x, p_b.z)
	var len_ab := a2.distance_to(b2)
	if len_ab < 0.5:
		return false
	var half_w := maxf(2.0, radio_pincel * 0.5)
	var falloff := maxf(2.0, radio_pincel * 0.4 + 2.0)
	var pad := half_w + falloff + vs * 2.0
	var min_xz := Vector3(minf(p_a.x, p_b.x) - pad, 0.0, minf(p_a.z, p_b.z) - pad).snapped(Vector3(vs, 0.0, vs))
	var max_xz := Vector3(maxf(p_a.x, p_b.x) + pad, 0.0, maxf(p_a.z, p_b.z) + pad).snapped(Vector3(vs, 0.0, vs)) + Vector3(vs, 0.0, vs)
	var mod := false
	var r_antes: Dictionary = {}
	var r_despues: Dictionary = {}
	var x := min_xz.x
	while x <= max_xz.x:
		var z := min_xz.z
		while z <= max_xz.z:
			var wp := Vector3(x, 0.0, z)
			if data.has_regionp(wp):
				var curr_h := data.get_height(wp)
				if not is_nan(curr_h):
					var p2 := Vector2(x, z)
					var q := Geometry2D.get_closest_point_to_segment(p2, a2, b2)
					var d := p2.distance_to(q)
					if d <= half_w + falloff:
						var t_ab := clampf(a2.distance_to(q) / len_ab, 0.0, 1.0)
						var h_ramp := lerpf(p_a.y, p_b.y, t_ab)
						var desired := h_ramp
						if d > half_w:
							var f := clampf((d - half_w) / falloff, 0.0, 1.0)
							var s := f * f * (3.0 - 2.0 * f)
							desired = lerpf(h_ramp, curr_h, s)
						if absf(curr_h - desired) > 0.015:
							r_antes[p2] = curr_h
							r_despues[p2] = desired
							data.set_height(wp, desired)
							mod = true
			z += vs
		x += vs
	if mod:
		data.update_maps(0)
		data.calc_height_range()
		trazo_completado_con_undo.emit(r_antes, r_despues)
		terreno_modificado.emit()
	return mod

func capturar_snapshot_altura(centro: Vector3, radio: float) -> Dictionary:
	var snap: Dictionary = {}
	if not terrain or not terrain.data:
		return snap
	var data := terrain.data
	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var pad := radio + vs * 2.0
	var min_xz := Vector3(centro.x - pad, 0.0, centro.z - pad).snapped(Vector3(vs, 0.0, vs))
	var max_xz := Vector3(centro.x + pad, 0.0, centro.z + pad).snapped(Vector3(vs, 0.0, vs)) + Vector3(vs, 0.0, vs)
	var x := min_xz.x
	while x <= max_xz.x:
		var z := min_xz.z
		while z <= max_xz.z:
			var wp := Vector3(x, 0.0, z)
			if data.has_regionp(wp):
				var h := data.get_height(wp)
				if not is_nan(h):
					snap[Vector2(x, z)] = h
			z += vs
		x += vs
	return snap

func restaurar_snapshot_altura(snap: Dictionary) -> void:
	if snap.is_empty() or not terrain or not terrain.data:
		return
	var data := terrain.data
	for k in snap.keys():
		var p2: Vector2 = k
		var wp := Vector3(p2.x, 0.0, p2.y)
		if _asegurar_region_en(data, wp):
			data.set_height(wp, float(snap[k]))
	data.update_maps(0)
	data.calc_height_range()
	terreno_modificado.emit()

func serializar_snapshot_altura(snap: Dictionary) -> Array:
	var arr: Array = []
	for k in snap.keys():
		var p2: Vector2 = k
		arr.append([snappedf(p2.x, 0.01), snappedf(p2.y, 0.01), snappedf(float(snap[k]), 0.001)])
	return arr

func deserializar_snapshot_altura(arr: Array) -> Dictionary:
	var snap: Dictionary = {}
	for item in arr:
		if item is Array and item.size() >= 3:
			snap[Vector2(float(item[0]), float(item[1]))] = float(item[2])
	return snap


func serializar_regiones_online() -> Array:
	var res: Array = []
	if not terrain or not terrain.data:
		return res
	for loc in terrain.data.get_region_locations():
		res.append([int(loc.x), int(loc.y)])
	return res


func asegurar_regiones_online(coords: Array) -> void:
	if not terrain or not terrain.data or coords.is_empty():
		return
	var agrego := false
	for item in coords:
		if item is Array and item.size() >= 2:
			var coord := Vector2i(int(item[0]), int(item[1]))
			if not terrain.data.has_region(coord):
				terrain.data.add_region_blank(coord, false)
				agrego = true
	if agrego:
		terrain.data.update_maps(3, true, true)
		terrain.data.calc_height_range()
		terreno_modificado.emit()


func serializar_alturas_modificadas_online(max_puntos: int = 5000) -> Dictionary:
	var out: Array = []
	if not terrain or not terrain.data:
		return {"step": 1.0, "pts": out}
	var data := terrain.data
	var r_size: float = float(terrain.region_size) if "region_size" in terrain else 1024.0
	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var locs: Array = data.get_region_locations()
	var paso := vs * 8.0 if locs.size() > 2 else vs * 6.0
	for loc in locs:
		var x0 := float(loc.x) * r_size
		var z0 := float(loc.y) * r_size
		var x := x0
		while x < x0 + r_size:
			var z := z0
			while z < z0 + r_size:
				var h := data.get_height(Vector3(x, 0.0, z))
				if not is_nan(h) and absf(h) > 0.08:
					out.append([snappedf(x, 0.1), snappedf(z, 0.1), snappedf(h, 0.05)])
					if out.size() >= max_puntos:
						return {"step": paso, "pts": out}
				z += paso
			x += paso
	return {"step": paso, "pts": out}


func aplicar_alturas_online(payload) -> void:
	if not terrain or not terrain.data:
		return
	if payload is Array:
		restaurar_snapshot_altura(deserializar_snapshot_altura(payload))
		return
	if not (payload is Dictionary):
		return
	var step := float(payload.get("step", 1.0))
	var pts = payload.get("pts", [])
	if not (pts is Array) or pts.is_empty():
		return
	var vs: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	if step <= vs + 0.01:
		restaurar_snapshot_altura(deserializar_snapshot_altura(pts))
		return
	var grid: Dictionary = {}
	for it in pts:
		if it is Array and it.size() >= 3:
			var gx := int(round(float(it[0]) / step))
			var gz := int(round(float(it[1]) / step))
			grid[Vector2i(gx, gz)] = float(it[2])
	var data := terrain.data
	var pasos_sub := int(round(step / vs))
	for k in grid.keys():
		var g0: Vector2i = k
		var h00 := float(grid.get(g0, 0.0))
		var h10 := float(grid.get(g0 + Vector2i(1, 0), h00))
		var h01 := float(grid.get(g0 + Vector2i(0, 1), h00))
		var h11 := float(grid.get(g0 + Vector2i(1, 1), (h10 + h01) * 0.5))
		var wx0 := float(g0.x) * step
		var wz0 := float(g0.y) * step
		for ix in range(pasos_sub):
			var tx := float(ix) / float(pasos_sub)
			for iz in range(pasos_sub):
				var tz := float(iz) / float(pasos_sub)
				var h_interp := lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
				var wp := Vector3(wx0 + float(ix) * vs, 0.0, wz0 + float(iz) * vs)
				if _asegurar_region_en(data, wp):
					data.set_height(wp, h_interp)
	data.update_maps(0)
	data.calc_height_range()
	terreno_modificado.emit()

func restaurar_snapshot_pintura(snap: Dictionary) -> void:
	if snap.is_empty() or not terrain or not terrain.data:
		return
	var data := terrain.data
	for k in snap.keys():
		var p2: Vector2 = k
		var vals: Array = snap[k]
		if vals.size() < 4:
			continue
		var wp := Vector3(p2.x, 0.0, p2.y)
		if _asegurar_region_en(data, wp):
			data.set_control_auto(wp, bool(vals[0]))
			data.set_control_base_id(wp, int(vals[1]))
			data.set_control_overlay_id(wp, int(vals[2]))
			data.set_control_blend(wp, float(vals[3]))
	data.update_maps(1, true, false)
	terreno_modificado.emit()

func obtener_altura(pos_mundo: Vector3) -> float:
	if terrain and terrain.data:
		var h = terrain.data.get_height(pos_mundo)
		if not is_nan(h):
			return h
	return 0.0

func raycast_terreno(origen_rayo: Vector3, dir_rayo: Vector3) -> Dictionary:
	var res := { "impacto": false, "posicion": Vector3.ZERO }
	
	if terrain:
		var p = terrain.get_intersection(origen_rayo, dir_rayo, false)
		if p.z < 3.0e38 and not is_nan(p.y):
			res["impacto"] = true
			res["posicion"] = p
			return res
	
	# Fallback a plano horizontal Y = 0 si está fuera de regiones
	if abs(dir_rayo.y) > 0.0001:
		var d = -origen_rayo.y / dir_rayo.y
		if d > 0.0:
			res["impacto"] = true
			res["posicion"] = origen_rayo + dir_rayo * d
			return res
			
	return res

func _tiene_regiones_terreno(dir_terreno: String) -> bool:
	if dir_terreno.is_empty() or not DirAccess.dir_exists_absolute(dir_terreno):
		return false
	var d := DirAccess.open(dir_terreno)
	if not d:
		return false
	for f in d.get_files():
		if f.ends_with(".res"):
			return true
	return false

func guardar_terreno(dir_terreno: String) -> bool:
	if not terrain or not terrain.data or dir_terreno.is_empty():
		return false
	if not DirAccess.dir_exists_absolute(dir_terreno):
		var err := DirAccess.make_dir_recursive_absolute(dir_terreno)
		if err != OK:
			return false
	var locs: Array = terrain.data.get_region_locations()
	for loc in locs:
		terrain.data.set_region_modified(loc, true)
	terrain.data.save_directory(dir_terreno)
	set_meta("ultimo_dir_terreno_cargado", dir_terreno)
	return true

func cargar_terreno(dir_terreno: String) -> bool:
	if not terrain or not terrain.data or not _tiene_regiones_terreno(dir_terreno):
		return false
	if str(get_meta("ultimo_dir_terreno_cargado", "")) == dir_terreno and terrain.data.get_region_count() > 0:
		terrain.data.update_maps(3, true, true)
		terrain.data.calc_height_range()
		if is_inside_tree() and get_viewport():
			var cam_act := get_viewport().get_camera_3d()
			if is_instance_valid(cam_act):
				if terrain.has_method("set_camera"):
					terrain.set_camera(cam_act)
				if terrain.has_method("set_clipmap_target"):
					terrain.set_clipmap_target(cam_act)
		return true
	terrain.data.load_directory(dir_terreno)
	terrain.data.update_maps(3, true, true)
	terrain.data.calc_height_range()
	if is_inside_tree() and get_viewport():
		var cam_act := get_viewport().get_camera_3d()
		if is_instance_valid(cam_act) and terrain.has_method("set_camera"):
			terrain.set_camera(cam_act)
	set_meta("ultimo_dir_terreno_cargado", dir_terreno)
	terreno_modificado.emit()
	return true


func _recopilar_zonas_protegidas() -> void:
	_zonas_protegidas.clear()
	if not is_inside_tree() or not get_tree() or not get_tree().root:
		return
	const IGNORAR_IDS := ["arbol", "arboleda", "palma", "pino", "roble", "eucalipto", "arbusto", "flor", "cesped", "pasto", "roca", "piedra", "poste", "senal", "semaforo"]
	var pila: Array[Node] = [get_tree().root]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		if not is_instance_valid(n):
			continue
		if "Preview" in n.name or "Fantasma" in n.name:
			continue
		var registrado := false
		if n is Node3D:
			var n3 := n as Node3D
			var scr = n3.get_script()
			var es_empresa := (scr != null and str(scr.resource_path).contains("EmpresaContenedores")) or n3.name.begins_with("EmpresaContenedores")
			if es_empresa:
				var tam_e: Vector3 = n3.get("tamano_lote") if n3.get("tamano_lote") is Vector3 else Vector3(44.0, 6.0, 48.0)
				_zonas_protegidas.append({
					"inv": n3.global_transform.affine_inverse(),
					"hx": tam_e.x * 0.5 + 1.5,
					"hz": tam_e.z * 0.5 + 1.5,
					"borde": 2.0
				})
				registrado = true
			elif n3.has_meta("id_modelo"):
				var id_m := str(n3.get_meta("id_modelo")).to_lower()
				var ignorar := false
				for pref in IGNORAR_IDS:
					if id_m.contains(pref):
						ignorar = true
						break
				if not ignorar:
					var tam_m := Vector2.ZERO
					if n3.has_meta("tamano_modelo") and n3.get_meta("tamano_modelo") is Vector3:
						var tm: Vector3 = n3.get_meta("tamano_modelo")
						tam_m = Vector2(tm.x, tm.z)
					else:
						tam_m = _calcular_tamano_horizontal_modelo(n3)
					if tam_m.x >= 1.5 and tam_m.y >= 1.5 and tam_m.x <= 180.0 and tam_m.y <= 180.0:
						_zonas_protegidas.append({
							"inv": n3.global_transform.affine_inverse(),
							"hx": tam_m.x * 0.5 + 1.0,
							"hz": tam_m.y * 0.5 + 1.0,
							"borde": 1.6
						})
						registrado = true
		if not registrado:
			for h in n.get_children():
				pila.append(h)


func _calcular_tamano_horizontal_modelo(raiz: Node3D) -> Vector2:
	var min_x := INF; var max_x := -INF
	var min_z := INF; var max_z := -INF
	var inv_r := raiz.global_transform.affine_inverse()
	var pila: Array[Node] = [raiz]
	var hallado := false
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		for h in n.get_children():
			pila.append(h)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not mi.mesh:
				continue
			var aabb := mi.mesh.get_aabb()
			var tr := inv_r * mi.global_transform
			for sx in [0.0, 1.0]:
				for sy in [0.0, 1.0]:
					for sz in [0.0, 1.0]:
						var c_l := tr * (aabb.position + aabb.size * Vector3(sx, sy, sz))
						min_x = minf(min_x, c_l.x); max_x = maxf(max_x, c_l.x)
						min_z = minf(min_z, c_l.z); max_z = maxf(max_z, c_l.z)
						hallado = true
	if not hallado:
		return Vector2.ZERO
	return Vector2(max_x - min_x, max_z - min_z)


func _factor_proteccion_en(pos_mundo: Vector3) -> float:
	if _zonas_protegidas.is_empty():
		return 1.0
	var f_min := 1.0
	for z in _zonas_protegidas:
		var inv: Transform3D = z["inv"]
		var p_loc := inv * pos_mundo
		var dx := maxf(0.0, absf(p_loc.x) - float(z["hx"]))
		var dz := maxf(0.0, absf(p_loc.z) - float(z["hz"]))
		var d := sqrt(dx * dx + dz * dz)
		if d <= 0.001:
			return 0.0
		var borde := float(z["borde"])
		if d < borde:
			var t := d / borde
			f_min = minf(f_min, t * t)
	return f_min
