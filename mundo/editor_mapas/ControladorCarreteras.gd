class_name ControladorCarreteras
extends Node3D

const RoadSegment = preload("res://addons/road-generator/nodes/road_segment.gd")
const RedTraficoEditorSc = preload("res://mundo/editor_mapas/RedTraficoEditor.gd")
const GeneradorCruceProcSc = preload("res://mundo/editor_mapas/GeneradorCruceProcedural.gd")

## ControladorCarreteras.gd — Generador y editor interactivo de carreteras (Road Generator)
## Permite trazar calles, avenidas y autopistas con mallas 3D, colisiones automáticas
## y terraformado dinámico para que el terreno NUNCA traspase la calzada.

signal carretera_actualizada()
signal tramo_finalizado()
signal cruce_seleccionado_cambiado(cruce: RoadIntersection)
signal ramal_cruce_seleccionado_cambiado(ramal: RoadPoint)
signal rotonda_seleccionada_cambiada(isla: Node3D, cfg: Dictionary)
signal cruce_procedural_seleccionado_cambiado(nodo: Node3D, cfg: Dictionary)
signal herramientas_cruce_actualizadas(datos_cruce: Dictionary)
signal punto_carretera_seleccionado_cambiado(rp: RoadPoint)
signal telemetria_trazo_actualizada(activa: bool, distancia_m: float, pendiente_pct: float)
signal telemetria_trazo_extendida(activa: bool, distancia_m: float, pendiente_pct: float, radio_curva_m: float, alerta: String)

enum TipoVia {
	CALLE_2_VIAS,
	AVENIDA_4_VIAS,
	AUTOPISTA_6_VIAS,
	TROCHA,
	CALLE_1_CARRIL,
	CARRETERA_NACIONAL,
	DOBLE_CALZADA_8C,
	VIA_ADOQUINADA,
	VIA_RECEBO,
	CICLOVIA_PEATONAL,
	CALLE_3_VIAS
}

const RUTA_MATERIAL_TROCHA: String = "res://materiales/Mapa/Trocha/Trocha.tres"
const RUTA_KIT_TROCHA_GLB: String = "res://mundo/editor_mapas/modelos/trocha_rural_latinoamericana.glb"
const RUTA_SHADER_VIA_PERS: String = "res://mundo/editor_mapas/via_superficie_personalizada.gdshader"

@export var tipo_via_actual: TipoVia = TipoVia.CALLE_2_VIAS
## Superficie de calzada para vías nuevas: 0=Asfalto, 3=Adoquín, 4=Recebo, 6=Arena, 7=Cemento, 8=Tierra
var superficie_via_actual: int = 0
@export var elevacion_sobre_terreno: float = 0.25
@export var auto_nivelar_al_trazar: bool = true
@export var umbral_altura_puente: float = 3.0

var road_manager: Node3D
var equipamiento_controller: Node = null
var road_container: RoadContainer
var controlador_terreno: Node3D = null # Referencia inyectada a ControladorTerreno

var _mat_trocha_via: ShaderMaterial = null
var _mat_trocha_cruce: ShaderMaterial = null
var _mat_trocha_talud: StandardMaterial3D = null
var _mat_adoquin_pbr: ShaderMaterial = null
var _mat_cemento_pbr: ShaderMaterial = null
var _mat_cintas_pbr: ShaderMaterial = null
var _demoler_punto_a: RoadPoint = null
var _demoler_punto_b: RoadPoint = null
var _demoler_tramo_segs: Array[RoadSegment] = []
var _demoler_preview_mesh: MeshInstance3D = null
var _demoler_marcador_a: MeshInstance3D = null
var _demoler_marcador_b: MeshInstance3D = null
var _demoler_boton_3d: Node3D = null
var _mat_escaneo_demoler: ShaderMaterial = null
var _tex_polvo_demoler: ImageTexture = null
var _mesh_polvo_demoler: QuadMesh = null
var _mesh_terron_demoler: BoxMesh = null
var _mallas_kit_trocha: Dictionary = {}
var _kit_trocha_cargado: bool = false
var _actualizando_trochas: bool = false

var _ultimo_road_point: RoadPoint = null
var _puntos_creados: Array[RoadPoint] = []
var _historial_acciones: Array = []
var _marcador_preview: MeshInstance3D
var _marcador_seleccion_conexion: MeshInstance3D
var _marcador_cruce_seleccionado: Node3D = null
var _mesh_anillo_cruce: MeshInstance3D = null
var _mesh_disco_cruce: MeshInstance3D = null
var _nodo_ramales_cruce: Node3D = null
var _mat_anillo_cruce: StandardMaterial3D = null
var _mat_disco_cruce: StandardMaterial3D = null
var _mat_overlay_cruce: StandardMaterial3D = null
var _marcador_ramal_seleccionado: MeshInstance3D = null
var _linea_preview: ImmediateMesh
var _linea_instance: MeshInstance3D

var modo_conectar_activo: bool = false
var punto_snap_detectado: RoadPoint = null
var snap_angulo_activo: bool = true
var modo_mejorar_via: bool = false
var modo_trazo_recto: bool = false
var separador_central_activo: int = 0 # 0: Ninguno, 1: Bulevar Verde, 2: Barrera New Jersey, 3: Concreto
var _ultimo_recto_ghost: bool = false
var _mat_sep_concreto: StandardMaterial3D = null
var _mat_sep_verde: StandardMaterial3D = null
var _mat_sep_jersey: StandardMaterial3D = null
var _mat_demarcacion_blanca: StandardMaterial3D = null
var _mat_demarcacion_amarilla: StandardMaterial3D = null
var angulo_trazo_actual: float = 0.0
var _angulo_snap_activo_actual: bool = false
var _pos_cursor_snapped: Vector3 = Vector3.ZERO
var _punto_origen_conexion: RoadPoint = null
var rotacion_cruce_grados: float = 0.0
var subherramienta_via_actual: String = "calle_2"
var rotonda_salidas: int = 4
var rotonda_carriles: int = 2
var rotonda_estilo_isla: String = "cesped"
var rotonda_islas_divisorias: bool = true
var rotonda_pasos_peatonales: bool = true
var rotonda_aceras: bool = false
var rotonda_rotacion_grados: float = 0.0
var _marcador_preview_cruce: Node3D = null
var _marcador_preview_rotonda: Node3D = null
var _salidas_preview_rotonda: int = 0
var _firma_preview_rotonda: String = ""
var rotonda_seleccionada: Node3D = null
var _marcador_rotonda_seleccionada: MeshInstance3D = null
var _nodo_labels_salidas_rotonda: Node3D = null
var _contador_rotonda_id: int = 0
var cruce_procedural_seleccionado: Node3D = null
var _marcador_cruce_proc_sel: MeshInstance3D = null
var _nodo_labels_cruce_proc: Node3D = null
var _contador_cruce_proc_id: int = 0
var cruce_seleccionado: RoadIntersection = null
var ramal_cruce_seleccionado: RoadPoint = null
var modo_edicion_cruce: String = "general" # "general", "conectores", "prioridad"
var carril_conector_seleccionado: String = ""
var _nodo_overlay_herramientas_cruce: Node3D = null
var _nodos_hit_conectores: Array[Dictionary] = []
var _nodos_hit_prioridad: Array[Dictionary] = []
var punto_carretera_seleccionado: RoadPoint = null
var _contenedor_seleccionadores_puntos: Node3D = null
var _marcador_punto_seleccionado: Node3D = null
var _dict_marcadores_puntos: Dictionary = {}
var _contenedor_etiquetas_transicion: Node3D = null
var _dict_etiquetas_transicion: Dictionary = {}
var _cache_texturas_transicion: Dictionary = {}
var _actualizando_transiciones_bias: bool = false
var _rp_hover_actual: RoadPoint = null
var _marcador_curvas_extremo: Node3D = null
var _manejador_curva_izq: Node3D = null
var _manejador_curva_der: Node3D = null
var _barra_curvas_extremo: MeshInstance3D = null
var _arco_curvas_extremo: MeshInstance3D = null
var _mat_gizmo_izq: StandardMaterial3D = null
var _mat_gizmo_der: StandardMaterial3D = null
var _offset_curvas_actual: float = 7.0
var _mostrar_curvas_extremo: bool = true

# Ghost preview optimizado (reutiliza ImmediateMesh + dirty check espacial)
var _malla_ghost_calzada: MeshInstance3D = null
var _immediate_ghost_calzada: ImmediateMesh = null
var _mat_ghost_calzada: StandardMaterial3D = null
var _malla_ghost_separador: MeshInstance3D = null
var _immediate_ghost_separador: ImmediateMesh = null
var _mat_ghost_separador: StandardMaterial3D = null
var _ultima_pos_ghost: Vector3 = Vector3(1e9, 1e9, 1e9)
var _ultimo_ref_ghost: Vector3 = Vector3(1e9, 1e9, 1e9)
var _ultimo_tipo_ghost: int = -1
var _ultimo_sep_ghost: int = -1
var _ultima_elev_ghost: float = -9999.0
var _ultima_alerta_ghost: String = ""
var _alerta_trazo_actual: String = ""
var vista_alturas_activa: bool = false
var _rotonda_preview_radio: float = 18.0
var _rotonda_preview_fija: bool = false
var _cruce_preview_fija: bool = false
var _salida_rotonda_destino_union: Dictionary = {}
var _ramal_cruce_destino_union: Dictionary = {}
var punto_destino_union: RoadPoint = null
var preview_fija_activa: bool = false
var pos_preview_fija: Vector3 = Vector3.ZERO
var _ultimo_rebuild_rot_ms: int = 0

func _ready() -> void:
	_inicializar_road_generator()
	_crear_marcador_preview()
	_crear_marcador_seleccion_conexion()
	_crear_marcador_preview_cruce()
	_crear_marcador_preview_rotonda()
	_crear_marcador_cruce_seleccionado()
	_crear_marcador_ramal_seleccionado()
	_crear_contenedor_seleccionadores()
	_crear_contenedor_etiquetas_transicion()
	_crear_marcador_punto_seleccionado()
	_crear_marcador_curvas_extremo()

func _inicializar_road_generator() -> void:
	road_container = RoadContainer.new()
	road_container.name = "RoadContainer_Editor"
	road_container.create_geo = true
	road_container.density = 0.85 # Mayor densidad geométrica (0.85m por bucle) para curvas continuas y suaves
	road_container.underside_thickness = 0.60 # Faldón inferior sólido para evitar huecos en pendientes
	
	var mat_path = "res://materiales/Mapa/Carretera_PBR_Realista.tres"
	if not ResourceLoader.exists(mat_path):
		mat_path = "res://addons/road-generator/resources/road_texture.tres"
	if not ResourceLoader.exists(mat_path):
		mat_path = "res://addons/road-generator/resources/road_texture.material"
	if ResourceLoader.exists(mat_path):
		road_container.material_resource = load(mat_path)
		
	# Material del faldón inferior (concreto/asfalto oscuro)
	var mat_under := StandardMaterial3D.new()
	mat_under.albedo_color = Color(0.18, 0.20, 0.22)
	mat_under.roughness = 0.92
	road_container.material_underside = mat_under
	road_container.on_road_updated.connect(_on_road_container_updated)
		
	add_child(road_container)

func _crear_marcador_preview() -> void:
	_marcador_preview = MeshInstance3D.new()
	_marcador_preview.name = "MarcadorPreviewVia"
	
	var cyl = CylinderMesh.new()
	cyl.top_radius = 2.0
	cyl.bottom_radius = 2.0
	cyl.height = 0.25
	_marcador_preview.mesh = cyl
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.88, 0.68, 0.28, 0.90) # Automotive Instrument Amber
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.render_priority = 11
	_marcador_preview.material_override = mat
	_marcador_preview.visible = false
	add_child(_marcador_preview)
	
	# Línea guía visual entre el último punto y el cursor
	_linea_instance = MeshInstance3D.new()
	_linea_instance.name = "LineaPreviewVia"
	_linea_preview = ImmediateMesh.new()
	_linea_instance.mesh = _linea_preview
	var mat_linea = StandardMaterial3D.new()
	mat_linea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_linea.albedo_color = Color(0.88, 0.68, 0.28, 0.90)
	_linea_instance.material_override = mat_linea
	_linea_instance.visible = false
	add_child(_linea_instance)

	# Cinta Ghost de calzada real (pre-asignada para 0 allocations por frame)
	_malla_ghost_calzada = MeshInstance3D.new()
	_malla_ghost_calzada.name = "GhostCalzadaPreview"
	_immediate_ghost_calzada = ImmediateMesh.new()
	_malla_ghost_calzada.mesh = _immediate_ghost_calzada
	_mat_ghost_calzada = StandardMaterial3D.new()
	_mat_ghost_calzada.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_ghost_calzada.albedo_color = Color(0.88, 0.68, 0.28, 0.40)
	_mat_ghost_calzada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ghost_calzada.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla_ghost_calzada.material_override = _mat_ghost_calzada
	_malla_ghost_calzada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla_ghost_calzada.visible = false
	add_child(_malla_ghost_calzada)

	_malla_ghost_separador = MeshInstance3D.new()
	_malla_ghost_separador.name = "GhostSeparadorPreview"
	_immediate_ghost_separador = ImmediateMesh.new()
	_malla_ghost_separador.mesh = _immediate_ghost_separador
	_mat_ghost_separador = StandardMaterial3D.new()
	_mat_ghost_separador.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_ghost_separador.albedo_color = Color(0.28, 0.72, 0.32, 0.85)
	_mat_ghost_separador.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ghost_separador.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla_ghost_separador.material_override = _mat_ghost_separador
	_malla_ghost_separador.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla_ghost_separador.visible = false
	add_child(_malla_ghost_separador)

func _crear_marcador_seleccion_conexion() -> void:
	_marcador_seleccion_conexion = MeshInstance3D.new()
	_marcador_seleccion_conexion.name = "MarcadorSeleccionConexion"
	var torus := TorusMesh.new()
	torus.inner_radius = 2.4
	torus.outer_radius = 2.8
	torus.rings = 36
	torus.ring_segments = 6
	_marcador_seleccion_conexion.mesh = torus
	
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 0.85, 1.0, 0.95) # Cyan brillante
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marcador_seleccion_conexion.material_override = mat
	_marcador_seleccion_conexion.visible = false
	add_child(_marcador_seleccion_conexion)

func _crear_marcador_preview_cruce() -> void:
	_marcador_preview_cruce = Node3D.new()
	_marcador_preview_cruce.name = "MarcadorPreviewCruce"
	
	var mat_cruce := StandardMaterial3D.new()
	mat_cruce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_cruce.albedo_color = Color(0.88, 0.68, 0.28, 0.70)
	mat_cruce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	
	# Centro del cruce
	var centro := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 4.0
	cyl.bottom_radius = 4.0
	cyl.height = 0.25
	centro.mesh = cyl
	centro.material_override = mat_cruce
	_marcador_preview_cruce.add_child(centro)
	
	# Brazo Norte (adelante)
	var b_norte := MeshInstance3D.new()
	b_norte.name = "BrazoNorte"
	var box_n := BoxMesh.new()
	box_n.size = Vector3(3.6, 0.25, 11.0)
	b_norte.mesh = box_n
	b_norte.position = Vector3(0, 0, -5.5)
	b_norte.material_override = mat_cruce
	_marcador_preview_cruce.add_child(b_norte)
	
	# Brazo Sur (atrás - se oculta en cruce en T)
	var b_sur := MeshInstance3D.new()
	b_sur.name = "BrazoSur"
	var box_s := BoxMesh.new()
	box_s.size = Vector3(3.6, 0.25, 11.0)
	b_sur.mesh = box_s
	b_sur.position = Vector3(0, 0, 5.5)
	b_sur.material_override = mat_cruce
	_marcador_preview_cruce.add_child(b_sur)
	
	# Brazo Este (derecha)
	var b_este := MeshInstance3D.new()
	b_este.name = "BrazoEste"
	var box_e := BoxMesh.new()
	box_e.size = Vector3(11.0, 0.25, 3.6)
	b_este.mesh = box_e
	b_este.position = Vector3(5.5, 0, 0)
	b_este.material_override = mat_cruce
	_marcador_preview_cruce.add_child(b_este)
	
	# Brazo Oeste (izquierda)
	var b_oeste := MeshInstance3D.new()
	b_oeste.name = "BrazoOeste"
	var box_o := BoxMesh.new()
	box_o.size = Vector3(11.0, 0.25, 3.6)
	b_oeste.mesh = box_o
	b_oeste.position = Vector3(-5.5, 0, 0)
	b_oeste.material_override = mat_cruce
	_marcador_preview_cruce.add_child(b_oeste)
	
	_marcador_preview_cruce.visible = false
	add_child(_marcador_preview_cruce)

func obtener_config_rotonda_actual(radio: float = -1.0, num_salidas: int = -1, config_extra: Dictionary = {}) -> Dictionary:
	var r: float = radio if radio > 0.0 else _rotonda_preview_radio
	var n_sal: int = clampi(num_salidas if num_salidas >= 3 else rotonda_salidas, 3, 12)
	var ancho_via: float = maxf(6.0, _obtener_ancho_total_via(tipo_via_actual))
	var cfg: Dictionary = {
		"radio_anillo": r,
		"num_salidas": n_sal,
		"carriles_anillo": clampi(rotonda_carriles, 1, 4),
		"ancho_carril": 4.6,
		"ancho_acceso_default": ancho_via,
		"estilo_isla": rotonda_estilo_isla,
		"superficie": superficie_via_actual,
		"demarcacion": true,
		"pasos_peatonales": rotonda_pasos_peatonales,
		"islas_divisorias": rotonda_islas_divisorias,
		"aceras": rotonda_aceras,
		"rotacion_y": deg_to_rad(rotonda_rotacion_grados)
	}
	for k in config_extra.keys():
		cfg[k] = config_extra[k]
	return GeneradorRotondaProcedural.normalizar_config(cfg)

func _firma_config_rotonda(cfg: Dictionary) -> String:
	return "%s|%.1f|%d|%d|%s|%d|%s|%s|%s|%.1f" % [
		str(cfg.get("num_salidas", 4)),
		float(cfg.get("radio_anillo", 18.0)),
		int(cfg.get("carriles_anillo", 2)),
		int(cfg.get("superficie", 0)),
		str(cfg.get("estilo_isla", "cesped")),
		int(round(float(cfg.get("ancho_acceso_default", 8.0)))),
		str(bool(cfg.get("islas_divisorias", true))),
		str(bool(cfg.get("pasos_peatonales", true))),
		str(bool(cfg.get("aceras", false))),
		float(cfg.get("rotacion_y", 0.0))
	]

func _crear_marcador_preview_rotonda() -> void:
	if _marcador_preview_rotonda and is_instance_valid(_marcador_preview_rotonda):
		_marcador_preview_rotonda.queue_free()
	_marcador_preview_rotonda = Node3D.new()
	_marcador_preview_rotonda.name = "MarcadorPreviewRotonda"

	var cfg := obtener_config_rotonda_actual(_rotonda_preview_radio)
	_salidas_preview_rotonda = int(cfg["num_salidas"])
	_firma_preview_rotonda = _firma_config_rotonda(cfg)

	var preview_malla := GeneradorRotondaProcedural.construir_rotonda(cfg, true, false)
	_marcador_preview_rotonda.add_child(preview_malla)

	var mat_acc := StandardMaterial3D.new()
	mat_acc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_acc.albedo_color = Color(0.88, 0.68, 0.28, 0.78)
	mat_acc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_acc.no_depth_test = true
	mat_acc.render_priority = 11

	# Indicadores de acceso radiales exactamente en los extremos de cada brazo
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.4
	cyl.bottom_radius = 1.4
	cyl.height = 0.28
	for s in cfg["salidas"]:
		var info := GeneradorRotondaProcedural.obtener_info_salida(cfg, s)
		var mi_acc := MeshInstance3D.new()
		mi_acc.mesh = cyl
		mi_acc.material_override = mat_acc
		mi_acc.position = info["pos_ext"]
		_marcador_preview_rotonda.add_child(mi_acc)

	_marcador_preview_rotonda.visible = false
	add_child(_marcador_preview_rotonda)

func _aplicar_material_fantasma_recursivo(nodo: Node, mat: Material) -> void:
	if nodo is MeshInstance3D:
		(nodo as MeshInstance3D).material_override = mat
	for hijo in nodo.get_children():
		_aplicar_material_fantasma_recursivo(hijo, mat)

func _crear_marcador_cruce_seleccionado() -> void:
	_marcador_cruce_seleccionado = Node3D.new()
	_marcador_cruce_seleccionado.name = "MarcadorCruceSeleccionado"
	
	# 1. Anillo perimetral ámbar resplandeciente
	_mesh_anillo_cruce = MeshInstance3D.new()
	_mesh_anillo_cruce.name = "AnilloExterior"
	var torus := TorusMesh.new()
	torus.inner_radius = 5.6
	torus.outer_radius = 6.4
	torus.rings = 48
	torus.ring_segments = 24
	_mesh_anillo_cruce.mesh = torus
	
	_mat_anillo_cruce = StandardMaterial3D.new()
	_mat_anillo_cruce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_anillo_cruce.albedo_color = Color(1.0, 0.78, 0.28, 0.95)
	_mat_anillo_cruce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh_anillo_cruce.material_override = _mat_anillo_cruce
	_marcador_cruce_seleccionado.add_child(_mesh_anillo_cruce)
	
	# 2. Disco holográfico semi-translúcido sobre el núcleo del cruce
	_mesh_disco_cruce = MeshInstance3D.new()
	_mesh_disco_cruce.name = "DiscoHolografico"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 5.4
	cyl.bottom_radius = 5.4
	cyl.height = 0.05
	_mesh_disco_cruce.mesh = cyl
	
	_mat_disco_cruce = StandardMaterial3D.new()
	_mat_disco_cruce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_disco_cruce.albedo_color = Color(0.88, 0.68, 0.28, 0.25)
	_mat_disco_cruce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh_disco_cruce.material_override = _mat_disco_cruce
	_marcador_cruce_seleccionado.add_child(_mesh_disco_cruce)
	
	# 3. Contenedor de marcadores para los ramales/salidas del cruce
	_nodo_ramales_cruce = Node3D.new()
	_nodo_ramales_cruce.name = "ContenedorRamales"
	_marcador_cruce_seleccionado.add_child(_nodo_ramales_cruce)
	
	# 4. Material de overlay para teñir el asfalto del cruce seleccionado
	_mat_overlay_cruce = StandardMaterial3D.new()
	_mat_overlay_cruce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_overlay_cruce.albedo_color = Color(0.92, 0.72, 0.25, 0.22)
	_mat_overlay_cruce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	
	_marcador_cruce_seleccionado.visible = false
	add_child(_marcador_cruce_seleccionado)

	# 5. Overlay independiente (escala 1:1) para Conectores de Carril y Señales de Prioridad
	_nodo_overlay_herramientas_cruce = Node3D.new()
	_nodo_overlay_herramientas_cruce.name = "OverlayHerramientasCruce"
	_nodo_overlay_herramientas_cruce.visible = false
	add_child(_nodo_overlay_herramientas_cruce)

var _accum_check_uvs: float = 0.0
var _accum_gizmo_anim: float = 0.0
var _ultima_cam_pos_etq: Vector3 = Vector3(1e9, 1e9, 1e9)

func _process(delta: float) -> void:
	# Throttle de animación de gizmos y etiquetas de transición: ~15 Hz en vez de cada frame
	_accum_gizmo_anim += delta
	if _accum_gizmo_anim >= 0.066:
		_accum_gizmo_anim = 0.0
		if is_instance_valid(cruce_seleccionado) and _marcador_cruce_seleccionado and _marcador_cruce_seleccionado.visible:
			var t = Time.get_ticks_msec() * 0.005
			var pulse_alpha = sin(t) * 0.12 + 0.88
			if _mat_anillo_cruce:
				_mat_anillo_cruce.albedo_color.a = 0.95 * pulse_alpha
			if _mat_disco_cruce:
				_mat_disco_cruce.albedo_color.a = 0.25 * pulse_alpha
		if is_instance_valid(punto_carretera_seleccionado) and _marcador_punto_seleccionado and _marcador_punto_seleccionado.visible:
			var t2 = Time.get_ticks_msec() * 0.007
			var pulse = sin(t2) * 0.10 + 1.0
			_marcador_punto_seleccionado.scale = Vector3(pulse, 1.0, pulse)
		if is_instance_valid(punto_carretera_seleccionado) or is_instance_valid(ramal_cruce_seleccionado):
			_actualizar_marcador_curvas_extremo()
		elif is_instance_valid(_marcador_curvas_extremo) and _marcador_curvas_extremo.visible:
			_marcador_curvas_extremo.visible = false
		if is_instance_valid(_contenedor_etiquetas_transicion) and _contenedor_etiquetas_transicion.visible and not _dict_etiquetas_transicion.is_empty():
			var cam_etq := get_viewport().get_camera_3d()
			if is_instance_valid(cam_etq) and cam_etq.global_position.distance_squared_to(_ultima_cam_pos_etq) > 0.25:
				_ultima_cam_pos_etq = cam_etq.global_position
				_actualizar_escala_etiquetas_transicion()
	# Throttle de revisión de UVs de adoquín/trocha: cada 0.5s en vez de cada frame
	_accum_check_uvs += delta
	if _accum_check_uvs >= 0.5:
		_accum_check_uvs = 0.0
		if road_container and is_instance_valid(road_container):
			for obj_s in road_container.get_segments():
				var seg_a := obj_s as RoadSegment
				if is_instance_valid(seg_a) and seg_a.get_meta("es_adoquin_pbr", false) and is_instance_valid(seg_a.road_mesh):
					var am_a := seg_a.road_mesh.mesh as ArrayMesh
					if am_a and (not am_a.has_meta("_uv_adq_listo") or seg_a.get_meta("_necesita_uv_adq", false)):
						_reaplicar_uv_adoquin_seg(seg_a)
				elif is_instance_valid(seg_a) and seg_a.get_meta("es_trocha", false) and is_instance_valid(seg_a.road_mesh):
					var am_t := seg_a.road_mesh.mesh as ArrayMesh
					if am_t and (not am_t.has_meta("_relieve_trocha_listo") or seg_a.get_meta("_necesita_uv_trocha", false)):
						seg_a.set_meta("_necesita_uv_trocha", false)
						_aplicar_uvs_y_material_trocha_a_segmento(seg_a)

func _crear_contenedor_seleccionadores() -> void:
	_contenedor_seleccionadores_puntos = Node3D.new()
	_contenedor_seleccionadores_puntos.name = "ContenedorSeleccionadoresPuntos"
	add_child(_contenedor_seleccionadores_puntos)

func _crear_contenedor_etiquetas_transicion() -> void:
	_contenedor_etiquetas_transicion = Node3D.new()
	_contenedor_etiquetas_transicion.name = "ContenedorEtiquetasTransicionCarriles"
	add_child(_contenedor_etiquetas_transicion)

func _crear_flecha_gizmo_rotacion(nombre: String, mat: StandardMaterial3D) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = nombre

	# Eje tangencial (orientado en Z local para indicar giro horario/antihorario)
	var asta := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.16
	cyl.height = 2.6
	asta.mesh = cyl
	asta.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	asta.material_override = mat
	raiz.add_child(asta)

	# Punta cónica delantera (-Z)
	var punta_fwd := MeshInstance3D.new()
	var cono_f := CylinderMesh.new()
	cono_f.top_radius = 0.0
	cono_f.bottom_radius = 0.48
	cono_f.height = 1.05
	punta_fwd.mesh = cono_f
	punta_fwd.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	punta_fwd.position = Vector3(0.0, 0.0, -1.75)
	punta_fwd.material_override = mat
	raiz.add_child(punta_fwd)

	# Punta cónica trasera (+Z)
	var punta_back := MeshInstance3D.new()
	var cono_b := CylinderMesh.new()
	cono_b.top_radius = 0.0
	cono_b.bottom_radius = 0.48
	cono_b.height = 1.05
	punta_back.mesh = cono_b
	punta_back.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	punta_back.position = Vector3(0.0, 0.0, 1.75)
	punta_back.material_override = mat
	raiz.add_child(punta_back)

	return raiz

func _actualizar_arco_gizmo(radio: float) -> void:
	if not is_instance_valid(_arco_curvas_extremo):
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for signo_lado in [-1.0, 1.0]:
		var pasos := 14
		var ang_ini := -0.58
		var ang_fin := 0.58
		for i in range(pasos):
			var a0 := lerpf(ang_ini, ang_fin, float(i) / float(pasos))
			var a1 := lerpf(ang_ini, ang_fin, float(i + 1) / float(pasos))
			im.surface_add_vertex(Vector3(signo_lado * cos(a0) * radio, 0.35, sin(a0) * radio))
			im.surface_add_vertex(Vector3(signo_lado * cos(a1) * radio, 0.35, sin(a1) * radio))
	im.surface_end()
	_arco_curvas_extremo.mesh = im

func _crear_marcador_curvas_extremo() -> void:
	_marcador_curvas_extremo = Node3D.new()
	_marcador_curvas_extremo.name = "MarcadorCurvasExtremoVia"
	_marcador_curvas_extremo.visible = false
	add_child(_marcador_curvas_extremo)

	var mat_guia := StandardMaterial3D.new()
	mat_guia.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_guia.albedo_color = Color(0.78, 0.81, 0.85, 0.45)
	mat_guia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_guia.no_depth_test = true
	mat_guia.render_priority = 3

	_barra_curvas_extremo = MeshInstance3D.new()
	var cyl_b := CylinderMesh.new()
	cyl_b.top_radius = 0.07
	cyl_b.bottom_radius = 0.07
	cyl_b.height = 14.0
	_barra_curvas_extremo.mesh = cyl_b
	_barra_curvas_extremo.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_barra_curvas_extremo.material_override = mat_guia
	_barra_curvas_extremo.position = Vector3(0.0, 0.35, 0.0)
	_marcador_curvas_extremo.add_child(_barra_curvas_extremo)

	_arco_curvas_extremo = MeshInstance3D.new()
	_arco_curvas_extremo.material_override = mat_guia
	_marcador_curvas_extremo.add_child(_arco_curvas_extremo)

	_mat_gizmo_izq = StandardMaterial3D.new()
	_mat_gizmo_izq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_gizmo_izq.albedo_color = Color(0.95, 0.72, 0.22, 1.0)
	_mat_gizmo_izq.no_depth_test = true
	_mat_gizmo_izq.render_priority = 4

	_mat_gizmo_der = StandardMaterial3D.new()
	_mat_gizmo_der.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_gizmo_der.albedo_color = Color(0.95, 0.72, 0.22, 1.0)
	_mat_gizmo_der.no_depth_test = true
	_mat_gizmo_der.render_priority = 4

	_manejador_curva_izq = _crear_flecha_gizmo_rotacion("ManejadorCurvaIzq", _mat_gizmo_izq)
	_marcador_curvas_extremo.add_child(_manejador_curva_izq)

	_manejador_curva_der = _crear_flecha_gizmo_rotacion("ManejadorCurvaDer", _mat_gizmo_der)
	_marcador_curvas_extremo.add_child(_manejador_curva_der)

func _obtener_rp_curvas_activo() -> RoadPoint:
	if is_instance_valid(punto_carretera_seleccionado):
		return punto_carretera_seleccionado
	if is_instance_valid(_ultimo_road_point):
		return _ultimo_road_point
	return null

func establecer_visibilidad_manejadores_curva(vis: bool) -> void:
	_mostrar_curvas_extremo = vis
	if is_instance_valid(_contenedor_seleccionadores_puntos):
		_contenedor_seleccionadores_puntos.visible = vis
	if is_instance_valid(_contenedor_etiquetas_transicion):
		_contenedor_etiquetas_transicion.visible = vis
	if not vis:
		if is_instance_valid(_marcador_curvas_extremo):
			_marcador_curvas_extremo.visible = false
		if is_instance_valid(_marcador_cruce_seleccionado):
			_marcador_cruce_seleccionado.visible = false
		if is_instance_valid(_marcador_punto_seleccionado):
			_marcador_punto_seleccionado.visible = false

func _actualizar_marcador_curvas_extremo() -> void:
	if not is_instance_valid(_marcador_curvas_extremo):
		return
	var rp := _obtener_rp_curvas_activo()
	if not _mostrar_curvas_extremo or not is_instance_valid(rp) or not rp.is_inside_tree():
		_marcador_curvas_extremo.visible = false
		return
	var escala_cam := 1.0
	var cam := get_viewport().get_camera_3d()
	if is_instance_valid(cam):
		var dist_cam: float = cam.global_position.distance_to(rp.global_position)
		escala_cam = clampf(dist_cam * 0.042, 0.85, 3.2)

	var nuevo_offset: float = (_obtener_ancho_via_punto(rp) * 0.5) + (2.8 * escala_cam)
	var cambio_radio: bool = (not _marcador_curvas_extremo.visible) or absf(nuevo_offset - _offset_curvas_actual) > 0.05
	_offset_curvas_actual = nuevo_offset
	_marcador_curvas_extremo.visible = true
	_marcador_curvas_extremo.global_position = rp.global_position
	_marcador_curvas_extremo.rotation = Vector3(0.0, rp.rotation.y, 0.0)
	if is_instance_valid(_manejador_curva_izq):
		_manejador_curva_izq.position = Vector3(-_offset_curvas_actual, 0.35, 0.0)
		_manejador_curva_izq.scale = Vector3.ONE * escala_cam
	if is_instance_valid(_manejador_curva_der):
		_manejador_curva_der.position = Vector3(_offset_curvas_actual, 0.35, 0.0)
		_manejador_curva_der.scale = Vector3.ONE * escala_cam
	if is_instance_valid(_barra_curvas_extremo) and _barra_curvas_extremo.mesh is CylinderMesh:
		(_barra_curvas_extremo.mesh as CylinderMesh).height = _offset_curvas_actual * 2.0
	if cambio_radio:
		_actualizar_arco_gizmo(_offset_curvas_actual)

func detectar_manejador_rotacion_punto_por_rayo(ray_orig: Vector3, ray_dir: Vector3, radio: float = 3.4) -> int:
	if not is_instance_valid(_marcador_curvas_extremo) or not _marcador_curvas_extremo.visible:
		return 0
	var dir_n := ray_dir.normalized()
	if dir_n.length_squared() < 0.0001:
		return 0
	var escala_hit := _manejador_curva_izq.scale.x if is_instance_valid(_manejador_curva_izq) else 1.0
	var radio_efectivo := radio * maxf(escala_hit, 1.0)
	var mejor_lado := 0
	var mejor_dist := radio_efectivo
	if is_instance_valid(_manejador_curva_izq):
		var pi := _manejador_curva_izq.global_position
		var t_i := maxf(0.0, (pi - ray_orig).dot(dir_n))
		var dist_i := pi.distance_to(ray_orig + dir_n * t_i)
		if dist_i <= mejor_dist:
			mejor_dist = dist_i
			mejor_lado = -1
	if is_instance_valid(_manejador_curva_der):
		var pd := _manejador_curva_der.global_position
		var t_d := maxf(0.0, (pd - ray_orig).dot(dir_n))
		var dist_d := pd.distance_to(ray_orig + dir_n * t_d)
		if dist_d <= mejor_dist:
			mejor_lado = 1
	return mejor_lado

func detectar_manejador_rotacion_punto(pos_mundo: Vector3, radio: float = 3.2) -> int:
	if not is_instance_valid(_marcador_curvas_extremo) or not _marcador_curvas_extremo.visible:
		return 0
	var escala_hit := _manejador_curva_izq.scale.x if is_instance_valid(_manejador_curva_izq) else 1.0
	var radio_efectivo := radio * maxf(escala_hit, 1.0)
	var p2 := Vector2(pos_mundo.x, pos_mundo.z)
	if is_instance_valid(_manejador_curva_izq):
		var pi := Vector2(_manejador_curva_izq.global_position.x, _manejador_curva_izq.global_position.z)
		if p2.distance_to(pi) <= radio_efectivo:
			return -1
	if is_instance_valid(_manejador_curva_der):
		var pd := Vector2(_manejador_curva_der.global_position.x, _manejador_curva_der.global_position.z)
		if p2.distance_to(pd) <= radio_efectivo:
			return 1
	return 0

func rotar_punto_por_arrastre(lado: int, pos_mundo: Vector3, en_tiempo_real: bool = true) -> void:
	if _mat_gizmo_izq:
		_mat_gizmo_izq.albedo_color = Color(1.0, 0.90, 0.55, 1.0) if (en_tiempo_real and lado < 0) else Color(0.95, 0.72, 0.22, 1.0)
	if _mat_gizmo_der:
		_mat_gizmo_der.albedo_color = Color(1.0, 0.90, 0.55, 1.0) if (en_tiempo_real and lado > 0) else Color(0.95, 0.72, 0.22, 1.0)
	if lado == 0:
		return
	var rp := _obtener_rp_curvas_activo()
	if not is_instance_valid(rp):
		return
	var delta_xz := Vector2(pos_mundo.x - rp.global_position.x, pos_mundo.z - rp.global_position.z)
	if delta_xz.length_squared() < 0.25:
		return
	var dir := delta_xz.normalized()
	var yaw: float = atan2(-dir.y, dir.x) if lado > 0 else atan2(dir.y, -dir.x)
	var cambio_ang: bool = absf(wrapf(yaw - rp.rotation.y, -PI, PI)) >= 0.02 # ~1.15 grados
	rp.rotation.y = yaw
	rp.set_meta("rotacion_manual", true)
	rp.set_meta("angulo_manual_y", yaw)
	_actualizar_marcador_curvas_extremo()

	if en_tiempo_real:
		if not cambio_ang:
			return
		var ahora_ms := Time.get_ticks_msec()
		if ahora_ms - _ultimo_rebuild_rot_ms < 45:
			return
		_ultimo_rebuild_rot_ms = ahora_ms
		# Reconstruir SOLO los 1-2 segmentos conectados a este punto (sin destruir el resto del mapa)
		var segs_locales := obtener_segmentos_de_punto(rp)
		for seg in segs_locales:
			if is_instance_valid(seg) and seg.has_method("do_roadmesh_creation"):
				seg.do_roadmesh_creation()
		return

	# Al soltar: reconstrucción final limpia solo de segmentos modificados y actualización de puentes/túneles (sin deformar terreno)
	_ultimo_rebuild_rot_ms = 0
	if road_container:
		road_container.rebuild_segments(false)
	if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
		equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	carretera_actualizada.emit()

func _crear_instancia_marcador_punto() -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "MarcadorPuntoVia"
	
	# Anillo a nivel de rasante
	var mesh_anillo := MeshInstance3D.new()
	mesh_anillo.name = "Anillo"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.45
	torus.rings = 24
	torus.ring_segments = 12
	mesh_anillo.mesh = torus
	var mat_anillo := StandardMaterial3D.new()
	mat_anillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_anillo.albedo_color = Color(0.88, 0.68, 0.28, 0.85) # Ámbar cabina
	mat_anillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_anillo.material_override = mat_anillo
	nodo.add_child(mesh_anillo)
	
	# Disco interior oscuro
	var mesh_disco := MeshInstance3D.new()
	mesh_disco.name = "Disco"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.04
	mesh_disco.mesh = cyl
	var mat_disco := StandardMaterial3D.new()
	mat_disco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_disco.albedo_color = Color(0.09, 0.10, 0.12, 0.65) # Dark glass
	mat_disco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_disco.material_override = mat_disco
	nodo.add_child(mesh_disco)
	
	# Baliza vertical / pin
	var mesh_pin := MeshInstance3D.new()
	mesh_pin.name = "Pin"
	var pin_cyl := CylinderMesh.new()
	pin_cyl.top_radius = 0.05
	pin_cyl.bottom_radius = 0.08
	pin_cyl.height = 1.6
	mesh_pin.mesh = pin_cyl
	mesh_pin.position.y = 0.8
	var mat_pin := StandardMaterial3D.new()
	mat_pin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_pin.albedo_color = Color(0.88, 0.68, 0.28, 0.90)
	mat_pin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_pin.material_override = mat_pin
	nodo.add_child(mesh_pin)
	
	# Cabeza reflectiva
	var mesh_cabeza := MeshInstance3D.new()
	mesh_cabeza.name = "Cabeza"
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	mesh_cabeza.mesh = sphere
	mesh_cabeza.position.y = 1.6
	var mat_cabeza := StandardMaterial3D.new()
	mat_cabeza.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_cabeza.albedo_color = Color(1.0, 0.82, 0.35, 0.95)
	mesh_cabeza.material_override = mat_cabeza
	nodo.add_child(mesh_cabeza)
	
	return nodo

func _crear_marcador_punto_seleccionado() -> void:
	_marcador_punto_seleccionado = Node3D.new()
	_marcador_punto_seleccionado.name = "MarcadorPuntoSeleccionado"
	
	# Anillo exterior cian neón
	var mesh_anillo := MeshInstance3D.new()
	mesh_anillo.name = "AnilloPulsante"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.35
	torus.outer_radius = 1.8
	torus.rings = 32
	torus.ring_segments = 16
	mesh_anillo.mesh = torus
	var mat_anillo := StandardMaterial3D.new()
	mat_anillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_anillo.albedo_color = Color(0.2, 0.85, 1.0, 0.95)
	mat_anillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_anillo.material_override = mat_anillo
	_marcador_punto_seleccionado.add_child(mesh_anillo)
	
	# Anillo interior ámbar
	var mesh_inner := MeshInstance3D.new()
	mesh_inner.name = "AnilloInterior"
	var torus_in := TorusMesh.new()
	torus_in.inner_radius = 0.8
	torus_in.outer_radius = 1.15
	mesh_inner.mesh = torus_in
	var mat_in := StandardMaterial3D.new()
	mat_in.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_in.albedo_color = Color(1.0, 0.78, 0.25, 0.95)
	mat_in.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inner.material_override = mat_in
	_marcador_punto_seleccionado.add_child(mesh_inner)
	
	# Columna vertical holográfica
	var mesh_haz := MeshInstance3D.new()
	mesh_haz.name = "HazVertical"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.14
	cyl.height = 3.2
	mesh_haz.mesh = cyl
	mesh_haz.position.y = 1.6
	var mat_haz := StandardMaterial3D.new()
	mat_haz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_haz.albedo_color = Color(0.2, 0.85, 1.0, 0.75)
	mat_haz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_haz.material_override = mat_haz
	_marcador_punto_seleccionado.add_child(mesh_haz)
	
	_marcador_punto_seleccionado.visible = false
	add_child(_marcador_punto_seleccionado)

func _crear_marcador_ramal_seleccionado() -> void:
	_marcador_ramal_seleccionado = MeshInstance3D.new()
	_marcador_ramal_seleccionado.name = "MarcadorRamalSeleccionado"
	
	var torus := TorusMesh.new()
	torus.inner_radius = 2.4
	torus.outer_radius = 2.9
	torus.rings = 32
	torus.ring_segments = 16
	_marcador_ramal_seleccionado.mesh = torus
	
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.2, 0.85, 1.0, 0.95) # Cyan brillante para salida seleccionada
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marcador_ramal_seleccionado.material_override = mat
	_marcador_ramal_seleccionado.visible = false
	add_child(_marcador_ramal_seleccionado)

func rotar_cruce(paso: float = 45.0) -> float:
	rotacion_cruce_grados = fmod(rotacion_cruce_grados + paso, 360.0)
	if _marcador_preview_cruce:
		_marcador_preview_cruce.rotation_degrees.y = rotacion_cruce_grados
	return rotacion_cruce_grados

func activar_modo_conexion() -> void:
	modo_conectar_activo = true
	_ultimo_road_point = null
	_punto_origen_conexion = null
	if _marcador_seleccion_conexion:
		_marcador_seleccion_conexion.visible = false
	if _linea_instance:
		_linea_instance.visible = false
	carretera_actualizada.emit()

func iniciar_conexion_desde_punto(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	activar_modo_conexion()
	_punto_origen_conexion = rp
	seleccionar_punto_carretera(null)
	if _marcador_seleccion_conexion:
		_marcador_seleccion_conexion.global_position = rp.global_position + Vector3(0, 0.15, 0)
		_marcador_seleccion_conexion.visible = true
	carretera_actualizada.emit()
	return true

func desactivar_modo_conexion() -> void:
	modo_conectar_activo = false
	_punto_origen_conexion = null
	if _marcador_seleccion_conexion:
		_marcador_seleccion_conexion.visible = false
	if _linea_instance:
		_linea_instance.visible = false
	if _malla_ghost_calzada:
		_malla_ghost_calzada.visible = false

func buscar_punto_cercano_snap(pos_mundo: Vector3, radio_snap: float = 6.0, solo_extremos: bool = false) -> RoadPoint:
	var punto_cercano: RoadPoint = null
	var menor_dist_sq: float = radio_snap * radio_snap
	for rp in _puntos_creados:
		if not is_instance_valid(rp):
			continue
		if solo_extremos:
			if not (rp.is_bare_edge(RoadPoint.PointInit.NEXT) or rp.is_bare_edge(RoadPoint.PointInit.PRIOR)):
				continue
		var d_sq := rp.global_position.distance_squared_to(pos_mundo)
		if d_sq < menor_dist_sq:
			menor_dist_sq = d_sq
			punto_cercano = rp
	return punto_cercano

func actualizar_cursor_via(pos_mundo: Vector3, visible_en_pantalla: bool) -> void:
	if preview_fija_activa and not is_instance_valid(punto_destino_union):
		pos_mundo = pos_preview_fija
		visible_en_pantalla = true
	var y_base: float = pos_mundo.y
	if controlador_terreno and is_instance_valid(controlador_terreno):
		y_base = (controlador_terreno as ControladorTerreno).obtener_altura(pos_mundo)
	var offset_vis: float = (maxf(elevacion_sobre_terreno, 0.25) + 0.15) if elevacion_sobre_terreno >= 0.0 else elevacion_sobre_terreno
	var target_pos := Vector3(pos_mundo.x, y_base + offset_vis, pos_mundo.z)
	var es_cruce = subherramienta_via_actual in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"]
	var es_rotonda = (subherramienta_via_actual == "rotonda")
	
	if not visible_en_pantalla:
		if _linea_instance:
			_linea_instance.visible = false
		if _malla_ghost_calzada:
			_malla_ghost_calzada.visible = false
		if _malla_ghost_separador:
			_malla_ghost_separador.visible = false
		if _marcador_preview:
			_marcador_preview.visible = false
		if _marcador_preview_cruce and not _cruce_preview_fija:
			_marcador_preview_cruce.visible = false
		if _marcador_preview_rotonda and not _rotonda_preview_fija:
			_marcador_preview_rotonda.visible = false
		if _marcador_seleccion_conexion and _punto_origen_conexion == null:
			_marcador_seleccion_conexion.visible = false
		punto_snap_detectado = null
		_alerta_trazo_actual = ""
		telemetria_trazo_actualizada.emit(false, 0.0, 0.0)
		telemetria_trazo_extendida.emit(false, 0.0, 0.0, 0.0, "")
		return
		
	if es_rotonda:
		if _marcador_preview:
			_marcador_preview.visible = false
		if _linea_instance:
			_linea_instance.visible = false
		if _malla_ghost_calzada:
			_malla_ghost_calzada.visible = false
		if _malla_ghost_separador:
			_malla_ghost_separador.visible = false
		if _marcador_preview_cruce and not _cruce_preview_fija:
			_marcador_preview_cruce.visible = false
		var cfg_prev := obtener_config_rotonda_actual(_rotonda_preview_radio)
		var firma_act := _firma_config_rotonda(cfg_prev)
		if _firma_preview_rotonda != firma_act or not is_instance_valid(_marcador_preview_rotonda):
			_crear_marcador_preview_rotonda()
		if _marcador_preview_rotonda:
			_marcador_preview_rotonda.visible = true
			if not _rotonda_preview_fija:
				_marcador_preview_rotonda.global_position = target_pos + Vector3(0.0, 0.20, 0.0)
				_marcador_preview_rotonda.scale = Vector3.ONE
		if not _rotonda_preview_fija:
			telemetria_trazo_actualizada.emit(false, 0.0, 0.0)
			telemetria_trazo_extendida.emit(false, 0.0, 0.0, _rotonda_preview_radio, "")
		return

	if _marcador_preview_rotonda:
		_marcador_preview_rotonda.visible = false
		
	if es_cruce:
		if _marcador_preview:
			_marcador_preview.visible = false
		if _linea_instance:
			_linea_instance.visible = false
		if _malla_ghost_calzada:
			_malla_ghost_calzada.visible = false
		if _malla_ghost_separador:
			_malla_ghost_separador.visible = false
		if _marcador_preview_cruce:
			_marcador_preview_cruce.visible = true
			if not _cruce_preview_fija:
				_marcador_preview_cruce.global_position = target_pos
				_marcador_preview_cruce.rotation_degrees.y = rotacion_cruce_grados
			var b_sur = _marcador_preview_cruce.get_node_or_null("BrazoSur")
			if b_sur:
				b_sur.visible = (subherramienta_via_actual != "cruce_t")
		return
		
	if _marcador_preview_cruce:
		_marcador_preview_cruce.visible = false
		
	if not _marcador_preview:
		return
	_marcador_preview.visible = visible_en_pantalla
	
	var punto_snap = buscar_punto_cercano_snap(pos_mundo, 6.0, not modo_conectar_activo)
	punto_snap_detectado = punto_snap
	_angulo_snap_activo_actual = false
	
	var es_snap_valido = (punto_snap != null and punto_snap != _ultimo_road_point and punto_snap != _punto_origen_conexion)
	var ref_pt: RoadPoint = _punto_origen_conexion if modo_conectar_activo else _ultimo_road_point
	var pos_snap_virtual: Vector3 = Vector3.ZERO
	var hay_snap_virtual: bool = false
	if is_instance_valid(punto_destino_union) and is_instance_valid(ref_pt):
		punto_snap = punto_destino_union
		punto_snap_detectado = punto_destino_union
		es_snap_valido = true
	elif is_instance_valid(ref_pt) and not _ramal_cruce_destino_union.is_empty():
		pos_snap_virtual = _ramal_cruce_destino_union.get("pos", Vector3.ZERO) + Vector3(0, 0.1, 0)
		hay_snap_virtual = true
		es_snap_valido = true
	elif is_instance_valid(ref_pt) and not _salida_rotonda_destino_union.is_empty():
		pos_snap_virtual = _salida_rotonda_destino_union.get("pos", Vector3.ZERO) + Vector3(0, 0.1, 0)
		hay_snap_virtual = true
		es_snap_valido = true

	if es_snap_valido:
		target_pos = pos_snap_virtual if hay_snap_virtual else (punto_snap.global_position + Vector3(0, 0.1, 0))
		# Feedback visual de acople / snap (Cian brillante)
		if _marcador_preview.material_override:
			_marcador_preview.material_override.albedo_color = Color(0.2, 0.85, 1.0, 0.95)
	else:
		if snap_angulo_activo and ref_pt and is_instance_valid(ref_pt):
			var snapped_xz := _aplicar_snap_angulo(ref_pt.global_position, target_pos)
			if snapped_xz != target_pos:
				target_pos = snapped_xz
				_angulo_snap_activo_actual = true
		# Cursor normal (Ámbar) o Esmeralda si está alineado a 45°/90°
		if _marcador_preview.material_override:
			_marcador_preview.material_override.albedo_color = Color(0.25, 0.92, 0.55, 0.95) if _angulo_snap_activo_actual else Color(0.88, 0.68, 0.28, 0.85)
			
	_pos_cursor_snapped = target_pos
	_marcador_preview.global_position = target_pos
	
	# Si hay un punto de referencia activo (último punto trazado o primer punto de conexión), actualizar línea guía y ghost
	if ref_pt and is_instance_valid(ref_pt) and _linea_preview:
		var pos_ref := ref_pt.global_position + Vector3(0, 0.1, 0)
		var cambio_pos: bool = (target_pos.distance_squared_to(_ultima_pos_ghost) > 0.0025) or (pos_ref.distance_squared_to(_ultimo_ref_ghost) > 0.0025) or (int(tipo_via_actual) != _ultimo_tipo_ghost) or (_ultimo_recto_ghost != modo_trazo_recto) or (_ultimo_sep_ghost != separador_central_activo) or (absf(elevacion_sobre_terreno - _ultima_elev_ghost) > 0.05)
		if cambio_pos:
			_ultima_pos_ghost = target_pos
			_ultimo_ref_ghost = pos_ref
			_ultimo_tipo_ghost = int(tipo_via_actual)
			_ultimo_recto_ghost = modo_trazo_recto
			_ultimo_sep_ghost = separador_central_activo
			_ultima_elev_ghost = elevacion_sobre_terreno

			_linea_instance.visible = true
			_linea_preview.clear_surfaces()
			_linea_preview.surface_begin(Mesh.PRIMITIVE_LINES)
			_linea_preview.surface_add_vertex(pos_ref)
			_linea_preview.surface_add_vertex(target_pos)
			# Cotas verticales y proyección en suelo si hay elevación (puente o bajo tierra)
			var y_suelo_ref: float = pos_ref.y
			if controlador_terreno and is_instance_valid(controlador_terreno):
				y_suelo_ref = (controlador_terreno as ControladorTerreno).obtener_altura(pos_ref)
			var hay_desnivel: bool = (absf(elevacion_sobre_terreno) > 0.35) or (absf(target_pos.y - y_base) > 0.5) or (absf(pos_ref.y - y_suelo_ref) > 0.5)
			if hay_desnivel:
				# Línea de proyección sobre el suelo
				var p_g_ini := Vector3(pos_ref.x, y_suelo_ref + 0.15, pos_ref.z)
				var p_g_fin := Vector3(target_pos.x, y_base + 0.15, target_pos.z)
				_linea_preview.surface_add_vertex(p_g_ini)
				_linea_preview.surface_add_vertex(p_g_fin)
				# Pilares / cotas verticales en inicio, centro y fin
				_linea_preview.surface_add_vertex(pos_ref)
				_linea_preview.surface_add_vertex(p_g_ini)
				var p_mid := pos_ref.lerp(target_pos, 0.5)
				var y_suelo_mid: float = p_mid.y
				if controlador_terreno and is_instance_valid(controlador_terreno):
					y_suelo_mid = (controlador_terreno as ControladorTerreno).obtener_altura(p_mid)
				_linea_preview.surface_add_vertex(p_mid)
				_linea_preview.surface_add_vertex(Vector3(p_mid.x, y_suelo_mid + 0.15, p_mid.z))
				_linea_preview.surface_add_vertex(target_pos)
				_linea_preview.surface_add_vertex(p_g_fin)
			_linea_preview.surface_end()

			var datos_cruce_prev := buscar_cruce_entre_tramos(ref_pt.global_position, target_pos, ref_pt, punto_snap if modo_conectar_activo else null)
			var hay_cruce_prev: bool = datos_cruce_prev.get("hay_cruce", false) and not es_snap_valido
			var dir_ent := Vector3.ZERO
			var t_salida_inicio := Vector3.ZERO
			var mag_salida_inicio := 0.0
			var has_prior: bool = not ref_pt.prior_pt_init.is_empty()
			if has_prior:
				var n_prior := ref_pt.get_node_or_null(ref_pt.prior_pt_init)
				if is_instance_valid(n_prior) and n_prior is RoadPoint:
					dir_ent = pos_ref - (n_prior as RoadPoint).global_position
					dir_ent.y = 0.0
					if dir_ent.length_squared() > 0.0001:
						dir_ent = dir_ent.normalized()
				elif is_instance_valid(n_prior) and n_prior.has_method("is_road_intersection"):
					dir_ent = pos_ref - (n_prior as Node3D).global_position
					dir_ent.y = 0.0
					if dir_ent.length_squared() > 0.0001:
						dir_ent = dir_ent.normalized()
						t_salida_inicio = dir_ent
			elif ref_pt.get_meta("rotacion_manual", false):
				dir_ent = ref_pt.global_transform.basis.z
				dir_ent.y = 0.0
				if dir_ent.length_squared() > 0.0001:
					dir_ent = dir_ent.normalized()
					t_salida_inicio = dir_ent

			var d_out := target_pos - pos_ref
			d_out.y = 0.0
			var dist_seg := d_out.length()
			if dist_seg > 0.001:
				d_out /= dist_seg
			if modo_trazo_recto:
				t_salida_inicio = d_out
				mag_salida_inicio = 1.0
			elif t_salida_inicio == Vector3.ZERO:
				if dir_ent != Vector3.ZERO and d_out != Vector3.ZERO:
					var bis := (dir_ent + d_out)
					if bis.length_squared() > 0.0001:
						t_salida_inicio = bis.normalized()
					else:
						t_salida_inicio = d_out
					var dot_io := clampf(dir_ent.dot(d_out), -1.0, 1.0)
					var tf := lerpf(0.18, 0.36, (dot_io + 1.0) * 0.5)
					mag_salida_inicio = clampf(dist_seg * tf, 1.0, 30.0)
				else:
					t_salida_inicio = d_out
					mag_salida_inicio = clampf(dist_seg * 0.35, 1.0, 30.0)
			else:
				mag_salida_inicio = clampf(dist_seg * 0.32, 1.0, 16.0)

			var val := _validar_trazo_preview(pos_ref, target_pos, dir_ent, hay_cruce_prev)
			_alerta_trazo_actual = String(val["alerta"])

			var color_ghost := Color(0.88, 0.68, 0.28, 0.38)
			if bool(val["critico"]):
				color_ghost = Color(0.78, 0.28, 0.26, 0.55) # Technical Crimson
				if _marcador_preview.material_override:
					_marcador_preview.material_override.albedo_color = Color(0.78, 0.28, 0.26, 0.95)
			elif hay_cruce_prev:
				color_ghost = Color(1.0, 0.52, 0.12, 0.45)
				if _marcador_preview.material_override:
					_marcador_preview.material_override.albedo_color = Color(1.0, 0.52, 0.12, 0.95)
			elif es_snap_valido:
				color_ghost = Color(0.2, 0.85, 1.0, 0.42)
			elif elevacion_sobre_terreno < -0.25:
				color_ghost = Color(0.22, 0.72, 0.96, 0.50)

			if _mat_ghost_calzada:
				_mat_ghost_calzada.no_depth_test = vista_alturas_activa or (elevacion_sobre_terreno < -0.25)

			var ancho_ghost: float = _obtener_ancho_total_via(tipo_via_actual)
			_actualizar_malla_ghost_calzada(pos_ref, target_pos, ancho_ghost, color_ghost, t_salida_inicio, mag_salida_inicio, d_out)
			var dist_h: float = float(val["dist_h"])
			var pend_pct: float = float(val["pendiente_pct"])
			var radio_m: float = float(val["radio_m"])
			telemetria_trazo_actualizada.emit(true, dist_h, pend_pct)
			telemetria_trazo_extendida.emit(true, dist_h, pend_pct, radio_m, _alerta_trazo_actual)
	else:
		if _linea_instance and _linea_preview:
			if absf(elevacion_sobre_terreno) > 0.35:
				_linea_instance.visible = true
				_linea_preview.clear_surfaces()
				_linea_preview.surface_begin(Mesh.PRIMITIVE_LINES)
				var p_ground := Vector3(target_pos.x, y_base + 0.12, target_pos.z)
				_linea_preview.surface_add_vertex(target_pos)
				_linea_preview.surface_add_vertex(p_ground)
				_linea_preview.surface_add_vertex(p_ground + Vector3(-2.5, 0.0, 0.0))
				_linea_preview.surface_add_vertex(p_ground + Vector3(2.5, 0.0, 0.0))
				_linea_preview.surface_add_vertex(p_ground + Vector3(0.0, 0.0, -2.5))
				_linea_preview.surface_add_vertex(p_ground + Vector3(0.0, 0.0, 2.5))
				_linea_preview.surface_end()
			else:
				_linea_instance.visible = false
		if _malla_ghost_calzada:
			_malla_ghost_calzada.visible = false
		if _malla_ghost_separador:
			_malla_ghost_separador.visible = false
		_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)
		if _alerta_trazo_actual != "":
			_alerta_trazo_actual = ""
		telemetria_trazo_actualizada.emit(false, 0.0, 0.0)
		telemetria_trazo_extendida.emit(false, 0.0, 0.0, 0.0, "")
			
	# Feedback hover sobre seleccionadores de puntos
	var rp_hover = buscar_punto_carretera_cercano(pos_mundo, 5.0)
	if rp_hover != _rp_hover_actual:
		if is_instance_valid(_rp_hover_actual) and _dict_marcadores_puntos.has(_rp_hover_actual):
			var m_old = _dict_marcadores_puntos[_rp_hover_actual]
			if is_instance_valid(m_old):
				m_old.scale = Vector3.ONE
				var an = m_old.get_node_or_null("Anillo")
				if an and an.material_override:
					an.material_override.albedo_color = Color(0.88, 0.68, 0.28, 0.85)
		_rp_hover_actual = rp_hover
		if is_instance_valid(rp_hover) and _dict_marcadores_puntos.has(rp_hover) and rp_hover != punto_carretera_seleccionado:
			var m_new = _dict_marcadores_puntos[rp_hover]
			if is_instance_valid(m_new):
				m_new.scale = Vector3(1.25, 1.25, 1.25)
				var an = m_new.get_node_or_null("Anillo")
				if an and an.material_override:
					an.material_override.albedo_color = Color(0.2, 0.85, 1.0, 0.95)

func _obtener_pendiente_maxima_via(tipo: TipoVia) -> float:
	match tipo:
		TipoVia.AUTOPISTA_6_VIAS, TipoVia.DOBLE_CALZADA_8C:
			return 10.0
		TipoVia.AVENIDA_4_VIAS, TipoVia.CARRETERA_NACIONAL, TipoVia.CICLOVIA_PEATONAL:
			return 12.0
		TipoVia.TROCHA, TipoVia.VIA_RECEBO:
			return 20.0
		_:
			return 15.0

func _validar_trazo_preview(p_inicio: Vector3, p_fin: Vector3, dir_entrada: Vector3, hay_cruce: bool) -> Dictionary:
	var dx := p_fin.x - p_inicio.x
	var dz := p_fin.z - p_inicio.z
	var dist_h := sqrt(dx * dx + dz * dz)
	var dy := absf(p_fin.y - p_inicio.y)
	var pend_pct := (dy / maxf(dist_h, 0.5)) * 100.0
	var radio_m := 0.0
	if dist_h > 2.0 and dir_entrada.length_squared() > 0.1:
		var u_c := Vector3(dx / dist_h, 0.0, dz / dist_h)
		var sin_a := dir_entrada.x * u_c.z - dir_entrada.z * u_c.x
		var abs_sin := absf(sin_a)
		if abs_sin > 0.03:
			radio_m = dist_h / (2.0 * abs_sin)

	var pend_max := _obtener_pendiente_maxima_via(tipo_via_actual)
	var alerta := ""
	var critico := false
	if pend_pct > pend_max:
		alerta = "Pendiente alta (%.0f%% > %.0f%%)" % [pend_pct, pend_max]
		critico = true
	elif radio_m > 0.0 and radio_m < 8.5 and dist_h > 3.0:
		alerta = "Curva cerrada (R=%.0fm)" % radio_m
		critico = true
	elif hay_cruce:
		alerta = "Cruce automático"
	return {"dist_h": dist_h, "pendiente_pct": pend_pct, "radio_m": radio_m, "alerta": alerta, "critico": critico}

func _actualizar_malla_ghost_calzada(p_inicio: Vector3, p_fin: Vector3, ancho: float, color: Color, t_inicio: Vector3, mag_inicio: float, t_fin: Vector3) -> void:
	if not _malla_ghost_calzada or not _immediate_ghost_calzada:
		return
	var delta := p_fin - p_inicio
	var dist_xz := Vector2(delta.x, delta.z).length()
	if dist_xz < 1.0:
		_malla_ghost_calzada.visible = false
		return

	_mat_ghost_calzada.albedo_color = color
	_immediate_ghost_calzada.clear_surfaces()
	_immediate_ghost_calzada.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	var mostrar_sep := separador_central_activo > 0 and _immediate_ghost_separador != null and _malla_ghost_separador != null
	if mostrar_sep:
		_mat_ghost_separador.albedo_color = Color(0.28, 0.72, 0.32, 0.85) if separador_central_activo == 1 else (Color(0.85, 0.86, 0.88, 0.85) if separador_central_activo == 2 else Color(0.62, 0.64, 0.66, 0.85))
		_immediate_ghost_separador.clear_surfaces()
		_immediate_ghost_separador.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	elif _malla_ghost_separador:
		_malla_ghost_separador.visible = false

	var semi := ancho * 0.5
	var semi_sep := 0.80 if separador_central_activo == 1 else (0.36 if separador_central_activo == 2 else 0.55)
	var pasos := 4 if modo_trazo_recto else 12
	var mag_fin := 1.0 if modo_trazo_recto else clampf(dist_xz * 0.35, 1.0, 30.0)
	var p1 := p_inicio + t_inicio * mag_inicio
	p1.y = lerpf(p_inicio.y, p_fin.y, 0.35)
	var p2 := p_fin - t_fin * mag_fin
	p2.y = lerpf(p_inicio.y, p_fin.y, 0.65)

	for i in range(pasos + 1):
		var t := float(i) / float(pasos)
		var omt := 1.0 - t
		var omt2 := omt * omt
		var t2 := t * t
		var pt := (omt2 * omt) * p_inicio + (3.0 * omt2 * t) * p1 + (3.0 * omt * t2) * p2 + (t2 * t) * p_fin
		if elevacion_sobre_terreno >= 0.0 and controlador_terreno and is_instance_valid(controlador_terreno):
			var h_pt: float = (controlador_terreno as ControladorTerreno).obtener_altura(pt)
			pt.y = maxf(pt.y, h_pt + 0.22)
		var tang := 3.0 * omt2 * (p1 - p_inicio) + 6.0 * omt * t * (p2 - p1) + 3.0 * t2 * (p_fin - p2)
		tang.y = 0.0
		if tang.length_squared() < 0.0001:
			tang = Vector3(delta.x, 0.0, delta.z)
		tang = tang.normalized()
		var lat_u := Vector3(-tang.z, 0.0, tang.x)
		var lat := lat_u * semi
		_immediate_ghost_calzada.surface_add_vertex(pt - lat + Vector3(0, 0.08, 0))
		_immediate_ghost_calzada.surface_add_vertex(pt + lat + Vector3(0, 0.08, 0))
		if mostrar_sep:
			var lat_s := lat_u * semi_sep
			_immediate_ghost_separador.surface_add_vertex(pt - lat_s + Vector3(0, 0.16, 0))
			_immediate_ghost_separador.surface_add_vertex(pt + lat_s + Vector3(0, 0.16, 0))

	_immediate_ghost_calzada.surface_end()
	_malla_ghost_calzada.visible = true
	if mostrar_sep:
		_immediate_ghost_separador.surface_end()
		_malla_ghost_separador.visible = true

func actualizar_preview_rotonda_radio(centro: Vector3, radio: float, activo: bool) -> void:
	_rotonda_preview_fija = activo
	var r_min: float = 8.0 if rotonda_estilo_isla == "mini" else 12.0
	_rotonda_preview_radio = clampf(radio, r_min, 50.0)
	var cfg_prev := obtener_config_rotonda_actual(_rotonda_preview_radio)
	if _firma_preview_rotonda != _firma_config_rotonda(cfg_prev) or not is_instance_valid(_marcador_preview_rotonda):
		_crear_marcador_preview_rotonda()
	if is_instance_valid(_marcador_preview_rotonda):
		_marcador_preview_rotonda.visible = true
		_marcador_preview_rotonda.global_position = centro + Vector3(0.0, 0.20, 0.0)
		_marcador_preview_rotonda.scale = Vector3.ONE
	telemetria_trazo_extendida.emit(activo, _rotonda_preview_radio, 0.0, _rotonda_preview_radio, "Radio rotonda: %.0fm (%d salidas, %d carr.)" % [_rotonda_preview_radio, int(cfg_prev["num_salidas"]), int(cfg_prev["carriles_anillo"])] if activo else "")

func finalizar_preview_rotonda() -> void:
	_rotonda_preview_fija = false
	_rotonda_preview_radio = 18.0
	_firma_preview_rotonda = ""
	if is_instance_valid(_marcador_preview_rotonda):
		_marcador_preview_rotonda.scale = Vector3.ONE
		_marcador_preview_rotonda.visible = false

func invalidar_preview_rotonda() -> void:
	_firma_preview_rotonda = ""
	if subherramienta_via_actual == "rotonda" and is_instance_valid(_marcador_preview_rotonda):
		var era_vis := _marcador_preview_rotonda.visible
		var pos_prev := _marcador_preview_rotonda.global_position
		_crear_marcador_preview_rotonda()
		_marcador_preview_rotonda.visible = era_vis
		_marcador_preview_rotonda.global_position = pos_prev

func actualizar_preview_cruce(centro: Vector3, tipo: String, activo: bool) -> void:
	_cruce_preview_fija = activo
	if is_instance_valid(_marcador_preview_cruce):
		_marcador_preview_cruce.visible = true
		_marcador_preview_cruce.global_position = _ajustar_altura_a_terreno(centro) + Vector3(0.0, 0.20, 0.0)
		_marcador_preview_cruce.rotation_degrees.y = rotacion_cruce_grados
		var b_sur = _marcador_preview_cruce.get_node_or_null("BrazoSur")
		if b_sur:
			b_sur.visible = (tipo != "cruce_t")
	telemetria_trazo_extendida.emit(activo, 0.0, 0.0, 0.0, "Cruce: %s · Pulsa '+ CRUCE'" % tipo.replace("_", " ").to_upper() if activo else "")

func finalizar_preview_cruce() -> void:
	_cruce_preview_fija = false
	if is_instance_valid(_marcador_preview_cruce):
		_marcador_preview_cruce.visible = false
	telemetria_trazo_extendida.emit(false, 0.0, 0.0, 0.0, "")

func alternar_vista_alturas(activa: bool) -> void:
	vista_alturas_activa = activa
	if _mat_ghost_calzada:
		_mat_ghost_calzada.no_depth_test = activa
		_mat_ghost_calzada.render_priority = 12 if activa else 0
	if controlador_terreno and is_instance_valid(controlador_terreno):
		# Atenuar ligeramente la visibilidad visual del terreno en vista de alturas sin tocar colisiones
		if controlador_terreno.has_method("establecer_info_vista"):
			controlador_terreno.establecer_info_vista(1 if activa else 0)

func _actualizar_orientaciones_vecindario(rp_centro: RoadPoint) -> void:
	if not is_instance_valid(rp_centro):
		return
	_actualizar_orientaciones_vecindario_lista([rp_centro])


func _actualizar_orientaciones_vecindario_lista(rps_base: Array) -> void:
	var candidatos: Array[RoadPoint] = []
	for obj in rps_base:
		var rp := obj as RoadPoint
		if not is_instance_valid(rp):
			continue
		if not candidatos.has(rp):
			candidatos.append(rp)
		for path in [rp.prior_pt_init, rp.next_pt_init]:
			if not path.is_empty():
				var n = rp.get_node_or_null(path)
				if is_instance_valid(n) and n is RoadPoint and not candidatos.has(n):
					candidatos.append(n as RoadPoint)
	if not candidatos.is_empty():
		_actualizar_orientaciones_lista(candidatos)


func _actualizar_orientaciones_y_curvaturas() -> void:
	if not road_container or not is_instance_valid(road_container):
		return
	var rps: Array = road_container.get_roadpoints()
	if rps.is_empty():
		return
	_actualizar_orientaciones_lista(rps)


func _actualizar_orientaciones_lista(rps: Array) -> void:

	# Cada RoadPoint evalúa sus conexiones reales en el grafo (prior/next),
	# evitando cualquier contaminación de tangentes entre tramos diferentes.
	for obj in rps:
		var rp: RoadPoint = obj as RoadPoint
		if not is_instance_valid(rp):
			continue
			
		var p_prior: RoadPoint = null
		var inter_prior: RoadIntersection = null
		if not rp.prior_pt_init.is_empty():
			var n = rp.get_node_or_null(rp.prior_pt_init)
			if is_instance_valid(n):
				if n is RoadPoint:
					p_prior = n
				elif n.has_method("is_road_intersection"):
					inter_prior = n as RoadIntersection
				
		var p_next: RoadPoint = null
		var inter_next: RoadIntersection = null
		if not rp.next_pt_init.is_empty():
			var n = rp.get_node_or_null(rp.next_pt_init)
			if is_instance_valid(n):
				if n is RoadPoint:
					p_next = n
				elif n.has_method("is_road_intersection"):
					inter_next = n as RoadIntersection
					
		var inter_node: RoadIntersection = inter_prior if inter_prior != null else inter_next
				
		var t_dir: Vector3
		if inter_node != null and p_prior == null and p_next == null:
			# Brazo de cruce sin conexión externa: tangente apunta estrictamente radial hacia afuera
			t_dir = (rp.global_position - inter_node.global_position)
			t_dir.y = 0.0
			t_dir = t_dir.normalized()
			rp.prior_mag = 1.0
			rp.next_mag = 1.0
		elif inter_node != null and (p_prior != null or p_next != null):
			# Brazo de cruce conectado a una carretera entrante/saliente:
			# La tangente DEBE ser estrictamente radial hacia afuera del cruce para que el corte
			# de la calzada (basis.x) sea 100% recto y perpendicular, sin sesgos diagonales ni quiebres.
			var p_ext: RoadPoint = p_prior if p_prior != null else p_next
			var dir_radial = (rp.global_position - inter_node.global_position)
			dir_radial.y = 0.0
			t_dir = dir_radial.normalized()
			if t_dir.length_squared() < 0.001:
				t_dir = (p_ext.global_position - rp.global_position).normalized()
				t_dir.y = 0.0
				
			var dist_ext = rp.global_position.distance_to(p_ext.global_position)
			var mag_ext = clampf(dist_ext * 0.28, 0.15, 16.0)
			var mag_inter = clampf(dist_ext * 0.22, 0.15, 1.0)
			
			# En el extremo que conecta con el cruce, la magnitud es corta y proporcional al tramo
			# para que jamás haya bucles ni deformaciones Bezier aunque el puente sea corto.
			if inter_prior != null:
				rp.prior_mag = mag_inter
				rp.next_mag = mag_ext
			else:
				rp.next_mag = mag_inter
				rp.prior_mag = mag_ext
		elif p_prior == null and p_next != null:
			# Inicio de tramo: la tangente sale apuntando directamente hacia el siguiente punto
			t_dir = (p_next.global_position - rp.global_position).normalized()
			var dist = rp.global_position.distance_to(p_next.global_position)
			var es_recto_ini: bool = bool(rp.get_meta("trazo_recto", false)) or bool(p_next.get_meta("trazo_recto", false))
			rp.next_mag = clampf(dist * 0.25, 0.15, 1.0) if es_recto_ini else clampf(dist * 0.35, 0.15, 30.0)
			rp.prior_mag = rp.next_mag
		elif p_prior != null and p_next == null:
			# Fin de tramo: la tangente continúa recta perpendicular al tramo entrante
			t_dir = (rp.global_position - p_prior.global_position).normalized()
			var dist = p_prior.global_position.distance_to(rp.global_position)
			var es_recto_fin: bool = bool(rp.get_meta("trazo_recto", false)) or bool(p_prior.get_meta("trazo_recto", false))
			rp.prior_mag = clampf(dist * 0.25, 0.15, 1.0) if es_recto_fin else clampf(dist * 0.35, 0.15, 30.0)
			rp.next_mag = rp.prior_mag
		elif p_prior != null and p_next != null:
			# Punto intermedio: curvatura continua Bezier suave en 3D (o recta si trazo_recto)
			var v_in = (rp.global_position - p_prior.global_position)
			var v_out = (p_next.global_position - rp.global_position)
			var d_in = v_in.normalized()
			var d_out = v_out.normalized()
			var es_recto_in: bool = bool(rp.get_meta("trazo_recto", false)) or bool(p_prior.get_meta("trazo_recto", false))
			var es_recto_out: bool = bool(rp.get_meta("trazo_recto", false)) or bool(p_next.get_meta("trazo_recto", false))
			
			# Tangente angular continua (bisectriz suave de entrada y salida)
			t_dir = (d_in + d_out).normalized()
			if t_dir.length_squared() < 0.001:
				t_dir = d_out
				
			var dist_prev = v_in.length()
			var dist_next = v_out.length()
			
			# Factor de curvatura adaptativo: en curvas fluidas (~0.36) genera arcos Bezier perfectos
			# y en giros más pronunciados modera la magnitud armónicamente para evitar sobregiro/S-bend
			var dot = clamp(d_in.dot(d_out), -1.0, 1.0)
			var turn_factor = lerp(0.18, 0.36, (dot + 1.0) * 0.5)
			
			rp.prior_mag = clampf(dist_prev * 0.25, 0.15, 1.0) if es_recto_in else clampf(dist_prev * turn_factor, 0.15, 30.0)
			rp.next_mag = clampf(dist_next * 0.25, 0.15, 1.0) if es_recto_out else clampf(dist_next * turn_factor, 0.15, 30.0)
		else:
			# Punto aislado no conectado
			continue
			
		var fwd = Vector3(t_dir.x, 0.0, t_dir.z).normalized()
		if rp.get_meta("rotacion_manual", false) and inter_node == null:
			rp.rotation.y = float(rp.get_meta("angulo_manual_y", rp.rotation.y))
			if rp.has_meta("peralte_grados"):
				rp.rotation_degrees.z = float(rp.get_meta("peralte_grados", 0.0))
		elif fwd.length_squared() > 0.001:
			var up_ref = Vector3.UP
			if absf(fwd.dot(up_ref)) > 0.96:
				up_ref = Vector3.FORWARD
			rp.global_transform.basis = Basis.looking_at(-fwd, up_ref)
			if rp.has_meta("peralte_grados"):
				rp.rotation_degrees.z = float(rp.get_meta("peralte_grados", 0.0))

func _ajustar_altura_a_terreno(pos: Vector3) -> Vector3:
	var offset_y: float = maxf(elevacion_sobre_terreno, 0.25) if elevacion_sobre_terreno >= 0.0 else elevacion_sobre_terreno
	if controlador_terreno and is_instance_valid(controlador_terreno):
		var h = (controlador_terreno as ControladorTerreno).obtener_altura(pos)
		return Vector3(pos.x, h + offset_y, pos.z)
	return Vector3(pos.x, pos.y + offset_y, pos.z)

func _crear_nodo_road_point(pos_mundo: Vector3) -> RoadPoint:
	var rp := RoadPoint.new()
	rp.name = "RP_%d" % (_puntos_creados.size() + 1)
	road_container.add_child(rp)
	rp.container = road_container
	rp.global_position = pos_mundo
	_configurar_tipo_via(rp)
	_puntos_creados.append(rp)
	return rp

func conectar_dos_puntos(rp_a: RoadPoint, rp_b: RoadPoint, actualizar_escena: bool = true) -> bool:
	if not is_instance_valid(rp_a) or not is_instance_valid(rp_b):
		return false
	if rp_a == rp_b:
		return false
	if not road_container or rp_a.container != road_container or rp_b.container != road_container:
		return false
		
	var dir_a: int = -1
	if rp_a.is_bare_edge(RoadPoint.PointInit.NEXT):
		dir_a = RoadPoint.PointInit.NEXT
	elif rp_a.is_bare_edge(RoadPoint.PointInit.PRIOR):
		dir_a = RoadPoint.PointInit.PRIOR
		
	var dir_b: int = -1
	if rp_b.is_bare_edge(RoadPoint.PointInit.PRIOR):
		dir_b = RoadPoint.PointInit.PRIOR
	elif rp_b.is_bare_edge(RoadPoint.PointInit.NEXT):
		dir_b = RoadPoint.PointInit.NEXT
		
	# No saltar a puntos aleatorios del mapa si ya tiene ambas conexiones ocupadas
	if dir_a != -1 and dir_b != -1 and rp_a != rp_b:
		var ya_conectados := (rp_a.get_node_or_null(rp_a.next_pt_init) == rp_b) or (rp_a.get_node_or_null(rp_a.prior_pt_init) == rp_b)
		if ya_conectados:
			return false
		var ok = rp_a.connect_roadpoint(dir_a, rp_b, dir_b)
		if ok:
			if not actualizar_escena:
				return true
			if road_container:
				road_container.update_edges()
			_actualizar_orientaciones_vecindario(rp_a)
			_actualizar_orientaciones_vecindario(rp_b)
			road_container.rebuild_segments(false)
			if auto_nivelar_al_trazar or _punto_es_terreno_natural(rp_a) or _punto_es_terreno_natural(rp_b):
				adaptar_terreno_en_tramo(obtener_segmentos_de_punto(rp_a))
			elif equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
				equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
			carretera_actualizada.emit()
			actualizar_seleccionadores_puntos()
			return true
			
	return false

func _buscar_extremo_libre_cercano(origen: RoadPoint, ignorar: RoadPoint = null) -> RoadPoint:
	var mejor_rp: RoadPoint = null
	var menor_dist: float = 999999.0
	for rp in _puntos_creados:
		if not is_instance_valid(rp) or rp == origen or rp == ignorar:
			continue
		if rp.is_bare_edge(RoadPoint.PointInit.NEXT) or rp.is_bare_edge(RoadPoint.PointInit.PRIOR):
			var d = rp.global_position.distance_squared_to(origen.global_position)
			if d < menor_dist:
				menor_dist = d
				mejor_rp = rp
	return mejor_rp

# ── DETECCIÓN E INTERSECCIÓN PROCEDURAL DE CARRETERAS ──────────────────

## Calcula la intersección matemática 2D en el plano XZ entre dos segmentos: (p1 -> p2) y (p3 -> p4)
func _interseccion_segmentos_2d(p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3) -> Dictionary:
	var x1 = p1.x
	var z1 = p1.z
	var x2 = p2.x
	var z2 = p2.z
	var x3 = p3.x
	var z3 = p3.z
	var x4 = p4.x
	var z4 = p4.z

	var denom = (x1 - x2) * (z3 - z4) - (z1 - z2) * (x3 - x4)
	if absf(denom) < 0.00001:
		return {"hay_interseccion": false, "punto": Vector3.ZERO, "t": 0.0, "u": 0.0}

	var t = ((x1 - x3) * (z3 - z4) - (z1 - z3) * (x3 - x4)) / denom
	var u = -((x1 - x2) * (z1 - z3) - (z1 - z2) * (x1 - x3)) / denom

	if t >= -0.001 and t <= 1.001 and u >= -0.001 and u <= 1.001:
		var pos_x = x1 + t * (x2 - x1)
		var pos_z = z1 + t * (z2 - z1)
		var pos_y = lerpf(p1.y, p2.y, t)
		return {
			"hay_interseccion": true,
			"punto": Vector3(pos_x, pos_y, pos_z),
			"t": clampf(t, 0.0, 1.0),
			"u": clampf(u, 0.0, 1.0)
		}

	return {"hay_interseccion": false, "punto": Vector3.ZERO, "t": t, "u": u}

## Desconecta limpiamente dos RoadPoints que comparten un tramo
func _desconectar_puntos(rp_a: RoadPoint, rp_b: RoadPoint) -> bool:
	if not is_instance_valid(rp_a) or not is_instance_valid(rp_b):
		return false
	var dir_a: int = -1
	var dir_b: int = -1
	
	if rp_a.next_pt_init and rp_a.get_node_or_null(rp_a.next_pt_init) == rp_b:
		dir_a = RoadPoint.PointInit.NEXT
	elif rp_a.prior_pt_init and rp_a.get_node_or_null(rp_a.prior_pt_init) == rp_b:
		dir_a = RoadPoint.PointInit.PRIOR
		
	if rp_b.next_pt_init and rp_b.get_node_or_null(rp_b.next_pt_init) == rp_a:
		dir_b = RoadPoint.PointInit.NEXT
	elif rp_b.prior_pt_init and rp_b.get_node_or_null(rp_b.prior_pt_init) == rp_a:
		dir_b = RoadPoint.PointInit.PRIOR
		
	if dir_a != -1 and dir_b != -1:
		return rp_a.disconnect_roadpoint(dir_a, dir_b)
	return false

## Crea y configura un ramal (RoadPoint) perteneciente a una RoadIntersection apuntando hacia un objetivo exterior
func _obtener_ancho_total_via(tipo: TipoVia) -> float:
	match tipo:
		TipoVia.CALLE_1_CARRIL:
			return 1.0 * 4.0 + 2.0 * 0.4 # 4.8m
		TipoVia.CARRETERA_NACIONAL:
			return 2.0 * 4.0 + 2.0 * 2.2 # 12.4m
		TipoVia.AVENIDA_4_VIAS:
			return 4.0 * 3.5 + 2.0 * 1.2 # 16.4m
		TipoVia.AUTOPISTA_6_VIAS:
			return 6.0 * 3.6 + 2.0 * 1.8 # 25.2m
		TipoVia.DOBLE_CALZADA_8C:
			return 8.0 * 3.6 + 2.0 * 2.2 # 33.2m
		TipoVia.VIA_ADOQUINADA:
			return 2.0 * 3.3 + 2.0 * 0.6 # 7.8m
		TipoVia.VIA_RECEBO:
			return 2.0 * 3.4 + 2.0 * 0.6 # 8.0m
		TipoVia.CICLOVIA_PEATONAL:
			return 1.0 * 2.6 + 2.0 * 0.3 # 3.2m
		TipoVia.TROCHA:
			return 2.0 * 2.8 + 2.0 * 0.9 # 7.4m
		TipoVia.CALLE_3_VIAS:
			return 3.0 * 3.6 + 2.0 * 0.8 # 12.4m
		_:
			return 2.0 * 3.6 + 2.0 * 0.8 # 8.8m

## Calcula la distancia mínima matemáticamente necesaria para que los hombros/bordes de dos vías en ángulo agudo jamás colisionen ni inviertan su polígono
func _calcular_distancia_segura_ramales(dir1: Vector3, dir2: Vector3, ancho_1: float, ancho_2: float) -> float:
	var d1 = Vector3(dir1.x, 0, dir1.z).normalized()
	var d2 = Vector3(dir2.x, 0, dir2.z).normalized()
	var dot = clampf(d1.dot(d2), -1.0, 1.0)
	var ang_rad = acos(dot)
	
	# Ángulo agudo entre las dos rectas
	var theta = ang_rad
	if theta > PI * 0.5:
		theta = PI - theta
		
	var half_theta = maxf(theta * 0.5, deg_to_rad(14.0)) # Mínimo ~14° para evitar división por cero
	var max_half_width = maxf(ancho_1, ancho_2) * 0.5
	
	# Geometría del cruce: distancia al vértice exterior + margen holgado para las líneas de parada
	var dist_teorica = (max_half_width / sin(half_theta)) + 3.0
	return clampf(dist_teorica, 12.0, 26.0)

## Crea y configura un ramal (RoadPoint) perteneciente a una RoadIntersection apuntando exactamente a lo largo de dir_forzada o hacia un objetivo
func _crear_brazo_hacia(inter: RoadIntersection, target_world: Vector3, dist: float, tipo: TipoVia, dir_forzada: Vector3 = Vector3.ZERO) -> RoadPoint:
	var norm_dir = dir_forzada
	if norm_dir.length_squared() < 0.001:
		var dir_out = (target_world - inter.global_position)
		dir_out.y = 0.0
		norm_dir = dir_out.normalized()
	if norm_dir.length_squared() < 0.001:
		norm_dir = Vector3.FORWARD
		
	var pos_brazo = _ajustar_altura_a_terreno(inter.global_position + norm_dir * dist)
	
	var rp := RoadPoint.new()
	rp.name = "%s_B%d" % [inter.name, inter.edge_points.size() + 1]
	rp.container = road_container
	road_container.add_child(rp)
	rp.global_position = pos_brazo
	
	var up_ref = Vector3.UP
	if absf(norm_dir.dot(up_ref)) > 0.96:
		up_ref = Vector3.FORWARD
	rp.global_transform.basis = Basis.looking_at(-norm_dir, up_ref)
	
	_aplicar_tipo_via_a_punto(rp, tipo)
	
	inter.add_branch(rp)
	_puntos_creados.append(rp)
	return rp

## Busca si la trayectoria (p_inicio -> p_fin) cruza algún tramo (RoadSegment) existente en la escena
func buscar_cruce_entre_tramos(p_inicio: Vector3, p_fin: Vector3, ignorar_punto: RoadPoint = null, ignorar_destino: RoadPoint = null) -> Dictionary:
	var res_default = {"hay_cruce": false}
	if not road_container or not is_instance_valid(road_container):
		return res_default
		
	var segmentos = road_container.get_segments()
	if segmentos.is_empty():
		return res_default
		
	var mejor_cruce: Dictionary = res_default
	var menor_t: float = 999.0
	
	for obj in segmentos:
		var seg = obj as RoadSegment
		if not is_instance_valid(seg):
			continue
		var sp = seg.start_point
		var ep = seg.end_point
		if not is_instance_valid(sp) or not is_instance_valid(ep):
			continue
			
		# Ignorar segmentos que conectan directamente con los puntos de origen/fin
		if sp == ignorar_punto or ep == ignorar_punto:
			continue
		if ignorar_destino != null and (sp == ignorar_destino or ep == ignorar_destino):
			continue
			
		var inter_detectada := false
		var punto_encontrado := Vector3.ZERO
		var t_val := 0.0
		
		# 1. Probar intersección directa entre los extremos del tramo (rápido y exacto)
		var test_directo = _interseccion_segmentos_2d(p_inicio, p_fin, sp.global_position, ep.global_position)
		if test_directo.hay_interseccion:
			inter_detectada = true
			punto_encontrado = test_directo.punto
			t_val = test_directo.t
		elif seg.curve and seg.curve.get_baked_length() > 6.0:
			# 2. Si es una curva pronunciada y el acorde directo no intersectó, evaluar a lo largo de la curva
			var curve = seg.curve
			var total_len = curve.get_baked_length()
			var pasos = clampi(int(total_len / 5.0), 3, 16)
			var dt = total_len / float(pasos)
			var p_anterior = seg.to_global(curve.sample_baked(0.0))
			for i in range(1, pasos + 1):
				var p_actual = seg.to_global(curve.sample_baked(i * dt))
				var test = _interseccion_segmentos_2d(p_inicio, p_fin, p_anterior, p_actual)
				if test.hay_interseccion:
					inter_detectada = true
					punto_encontrado = test.punto
					t_val = test.t
					break
				p_anterior = p_actual
				
		if inter_detectada:
			# Validar distancias mínimas para no crear cruces empalmados sobre puntos existentes
			var d_sp = punto_encontrado.distance_to(sp.global_position)
			var d_ep = punto_encontrado.distance_to(ep.global_position)
			var d_orig = punto_encontrado.distance_to(p_inicio)
			var d_fin = punto_encontrado.distance_to(p_fin)
			
			if d_sp > 6.0 and d_ep > 6.0 and d_orig > 6.0:
				if t_val < menor_t:
					menor_t = t_val
					var es_t = (d_fin < 6.5)
					mejor_cruce = {
						"hay_cruce": true,
						"punto_cruce": punto_encontrado,
						"segmento": seg,
						"start_point": sp,
						"end_point": ep,
						"es_cruce_t": es_t,
						"t": t_val
					}
					
	return mejor_cruce

## Genera automáticamente un RoadIntersection procedural dividiendo el tramo atravesado y conectando todos los ramales
func crear_cruce_automatico_en_interseccion(p_origen: RoadPoint, pos_destino_mundo: Vector3, datos_cruce: Dictionary, punto_destino_existente: RoadPoint = null) -> RoadIntersection:
	if not road_container or not datos_cruce.get("hay_cruce", false):
		return null
		
	var pos_cruce: Vector3 = _ajustar_altura_a_terreno(datos_cruce.punto_cruce)
	var sp: RoadPoint = datos_cruce.start_point
	var ep: RoadPoint = datos_cruce.end_point
	
	if not is_instance_valid(sp) or not is_instance_valid(ep) or not is_instance_valid(p_origen):
		return null
		
	var tipo_sp = _obtener_tipo_via_de_punto(sp)
	var tipo_ep = _obtener_tipo_via_de_punto(ep)
	var tipo_origen = _obtener_tipo_via_de_punto(p_origen)
	
	# 1. Dirección limpia y colineal de la vía atravesada (Vía 1: sp -> ep)
	var dir1 = (ep.global_position - sp.global_position)
	dir1.y = 0.0
	var d1 = dir1.normalized()
	if d1.length_squared() < 0.001:
		d1 = Vector3.FORWARD
		
	# 2. Dirección limpia y colineal de la nueva vía que cruza (Vía 2: p_origen -> destino)
	var pos_ref_dest = punto_destino_existente.global_position if punto_destino_existente != null else pos_destino_mundo
	var dir2 = (pos_ref_dest - p_origen.global_position)
	dir2.y = 0.0
	var d2 = dir2.normalized()
	if d2.length_squared() < 0.001:
		d2 = Vector3.RIGHT
		
	# 3. Calcular distancia mínima matemáticamente segura para que los hombros/bordes nunca colisionen
	var ancho_1 = _obtener_ancho_total_via(tipo_sp)
	var ancho_2 = _obtener_ancho_total_via(tipo_origen)
	var r_seguro = _calcular_distancia_segura_ramales(d1, d2, ancho_1, ancho_2)
	
	var dist_a_sp = pos_cruce.distance_to(sp.global_position)
	var dist_a_ep = pos_cruce.distance_to(ep.global_position)
	var dist_a_orig = pos_cruce.distance_to(p_origen.global_position)
	
	# Las ramas no deben sobrepasar el 60% del espacio disponible ni cruzarse jamás con extremos cercanos
	var r_sp = _calcular_radio_rama_seguro(dist_a_sp, r_seguro, 0.60)
	var r_ep = _calcular_radio_rama_seguro(dist_a_ep, r_seguro, 0.60)
	var r_orig = _calcular_radio_rama_seguro(dist_a_orig, r_seguro, 0.52)
	var r_dest = r_seguro
	
	# 4. Desconectar los dos puntos del tramo existente atravesado
	_desconectar_puntos(sp, ep)
	
	# 5. Instanciar el nodo RoadIntersection procedural
	var inter := RoadIntersection.new()
	inter.name = "Cruce_Auto_%d" % (_puntos_creados.size() + 1)
	inter.container = road_container
	road_container.add_child(inter)
	inter.global_position = pos_cruce
	
	# 6. Ramal hacia sp (-d1) y conectar
	var b_sp = _crear_brazo_hacia(inter, sp.global_position, r_sp, tipo_sp, -d1)
	conectar_dos_puntos(b_sp, sp, false)
	
	# 7. Ramal hacia ep (+d1) y conectar
	var b_ep = _crear_brazo_hacia(inter, ep.global_position, r_ep, tipo_ep, d1)
	conectar_dos_puntos(b_ep, ep, false)
	
	# 8. Ramal hacia p_origen (-d2) y conectar
	var b_orig = _crear_brazo_hacia(inter, p_origen.global_position, r_orig, tipo_origen, -d2)
	conectar_dos_puntos(b_orig, p_origen, false)
	
	# 9. Ramal 4 o terminación
	var es_t = datos_cruce.get("es_cruce_t", false) and (punto_destino_existente == null)
	var dist_a_dest_clic = pos_cruce.distance_to(pos_destino_mundo)
	var puntos_afectados: Array = [sp, ep, p_origen, b_sp, b_ep, b_orig]
	
	if punto_destino_existente != null and is_instance_valid(punto_destino_existente):
		var dist_a_dest_pt = pos_cruce.distance_to(punto_destino_existente.global_position)
		var r_dest_pt = _calcular_radio_rama_seguro(dist_a_dest_pt, r_seguro, 0.45)
		var tipo_dest = _obtener_tipo_via_de_punto(punto_destino_existente)
		var b_dest = _crear_brazo_hacia(inter, punto_destino_existente.global_position, r_dest_pt, tipo_dest, d2)
		conectar_dos_puntos(b_dest, punto_destino_existente, false)
		puntos_afectados.append(b_dest)
		puntos_afectados.append(punto_destino_existente)
		_ultimo_road_point = punto_destino_existente
	elif not es_t:
		# Ramal saliente hacia adelante (+d2)
		var b_dest = _crear_brazo_hacia(inter, pos_cruce + d2 * r_dest, r_dest, tipo_via_actual, d2)
		puntos_afectados.append(b_dest)
		
		# Si el usuario hizo clic lo suficientemente lejos (más de r_seguro + 8m), crear el punto intermedio.
		# Si hizo clic justo pasando el cruce (como suele ocurrir al cruzar vías), b_dest es el punto activo
		# para seguir trazando fluidamente sin crear muñones de 2 metros.
		if dist_a_dest_clic >= (r_dest + 8.0):
			var rp_dest = _crear_nodo_road_point(_ajustar_altura_a_terreno(pos_destino_mundo))
			conectar_dos_puntos(b_dest, rp_dest, false)
			puntos_afectados.append(rp_dest)
			_ultimo_road_point = rp_dest
			_historial_acciones.append(rp_dest)
		else:
			_ultimo_road_point = b_dest
			_historial_acciones.append(b_dest)
	else:
		_ultimo_road_point = null
		
	_actualizar_orientaciones_vecindario_lista(puntos_afectados)
	road_container.rebuild_segments(false)
	nivelar_terreno_para_puntos(puntos_afectados)
	sincronizar_cruce_procedural_desde_interseccion(inter)
	carretera_actualizada.emit()
	actualizar_seleccionadores_puntos()
	return inter

func _es_punto_intermedio(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	return (not rp.is_bare_edge(RoadPoint.PointInit.NEXT)) and (not rp.is_bare_edge(RoadPoint.PointInit.PRIOR))

func _calcular_radio_rama_seguro(dist_disponible: float, r_seguro: float, factor_max: float = 0.60) -> float:
	var limite := maxf(dist_disponible * factor_max, 2.2)
	return clampf(r_seguro, minf(4.2, limite), limite)

## Convierte un punto intermedio existente en un cruce en T al ramificar o conectar una nueva vía desde él
func crear_cruce_t_en_punto_medio(rp_medio: RoadPoint, pos_destino_mundo: Vector3, punto_destino_existente: RoadPoint = null, crear_punto_final: bool = true) -> RoadIntersection:
	if not road_container or not is_instance_valid(rp_medio):
		return null
	var sp := rp_medio.get_node_or_null(rp_medio.prior_pt_init) as RoadPoint
	var ep := rp_medio.get_node_or_null(rp_medio.next_pt_init) as RoadPoint
	if not is_instance_valid(sp) or not is_instance_valid(ep):
		return null

	var pos_cruce: Vector3 = rp_medio.global_position
	var tipo_sp := _obtener_tipo_via_de_punto(sp)
	var tipo_ep := _obtener_tipo_via_de_punto(ep)
	var tipo_medio := _obtener_tipo_via_de_punto(rp_medio)

	var d1 := (ep.global_position - sp.global_position)
	d1.y = 0.0
	d1 = d1.normalized() if d1.length_squared() > 0.001 else Vector3.FORWARD

	var pos_ref_dest := punto_destino_existente.global_position if is_instance_valid(punto_destino_existente) else pos_destino_mundo
	var d2 := (pos_ref_dest - pos_cruce)
	d2.y = 0.0
	d2 = d2.normalized() if d2.length_squared() > 0.001 else Vector3(-d1.z, 0.0, d1.x)

	var ancho_1 := _obtener_ancho_total_via(tipo_medio)
	var ancho_2 := _obtener_ancho_total_via(tipo_via_actual)
	var r_seguro := _calcular_distancia_segura_ramales(d1, d2, ancho_1, ancho_2)

	var r_sp := _calcular_radio_rama_seguro(pos_cruce.distance_to(sp.global_position), r_seguro, 0.60)
	var r_ep := _calcular_radio_rama_seguro(pos_cruce.distance_to(ep.global_position), r_seguro, 0.60)

	_desconectar_puntos(sp, rp_medio)
	_desconectar_puntos(rp_medio, ep)
	_puntos_creados.erase(rp_medio)
	rp_medio.queue_free()

	var inter := RoadIntersection.new()
	inter.name = "Cruce_T_Auto_%d" % (_puntos_creados.size() + 1)
	inter.container = road_container
	road_container.add_child(inter)
	inter.global_position = pos_cruce

	var b_sp := _crear_brazo_hacia(inter, sp.global_position, r_sp, tipo_sp, -d1)
	conectar_dos_puntos(b_sp, sp, false)

	var b_ep := _crear_brazo_hacia(inter, ep.global_position, r_ep, tipo_ep, d1)
	conectar_dos_puntos(b_ep, ep, false)

	var puntos_afectados: Array = [sp, ep, b_sp, b_ep]

	if is_instance_valid(punto_destino_existente):
		var dist_a_dest := pos_cruce.distance_to(punto_destino_existente.global_position)
		var r_dest_pt := _calcular_radio_rama_seguro(dist_a_dest, r_seguro, 0.45)
		var tipo_dest := _obtener_tipo_via_de_punto(punto_destino_existente)
		var b_dest := _crear_brazo_hacia(inter, punto_destino_existente.global_position, r_dest_pt, tipo_dest, d2)
		conectar_dos_puntos(b_dest, punto_destino_existente, false)
		puntos_afectados.append(b_dest)
		puntos_afectados.append(punto_destino_existente)
		_ultimo_road_point = punto_destino_existente
	else:
		var dist_clic := pos_cruce.distance_to(pos_destino_mundo)
		var r_brazo := _calcular_radio_rama_seguro(dist_clic, r_seguro, 0.28) if not crear_punto_final else _calcular_radio_rama_seguro(dist_clic, r_seguro, 0.45)
		var b_dest := _crear_brazo_hacia(inter, pos_cruce + d2 * r_brazo, r_brazo, tipo_via_actual, d2)
		puntos_afectados.append(b_dest)
		if crear_punto_final and dist_clic >= (r_brazo + 8.0):
			var rp_dest := _crear_nodo_road_point(_ajustar_altura_a_terreno(pos_destino_mundo))
			conectar_dos_puntos(b_dest, rp_dest, false)
			puntos_afectados.append(rp_dest)
			_ultimo_road_point = rp_dest
			_historial_acciones.append(rp_dest)
		else:
			_ultimo_road_point = b_dest
			_historial_acciones.append(b_dest)

	_actualizar_orientaciones_vecindario_lista(puntos_afectados)
	road_container.rebuild_segments(false)
	nivelar_terreno_para_puntos(puntos_afectados)
	sincronizar_cruce_procedural_desde_interseccion(inter)
	carretera_actualizada.emit()
	actualizar_seleccionadores_puntos()
	return inter

func ejecutar_paso_conexion(pos_mundo: Vector3) -> Dictionary:
	var punto = buscar_punto_cercano_snap(pos_mundo, 6.5, false)
	if not punto:
		return {"exito": false, "mensaje": "Acércate a un extremo o punto de vía para conectar"}
		
	if _punto_origen_conexion == null:
		_punto_origen_conexion = punto
		if _marcador_seleccion_conexion:
			_marcador_seleccion_conexion.global_position = punto.global_position + Vector3(0, 0.15, 0)
			_marcador_seleccion_conexion.visible = true
		return {
			"exito": true,
			"mensaje": "Primer extremo seleccionado. Ahora acércate a la segunda vía para unirlas",
			"origen_fijado": true
		}
	else:
		if punto == _punto_origen_conexion:
			return {"exito": false, "mensaje": "Selecciona un punto de vía diferente"}
			
		var origen = _punto_origen_conexion
		
		# Comprobar si entre origen y punto hay un tramo de vía intermedio que se cruza
		var datos_cruce = buscar_cruce_entre_tramos(origen.global_position, punto.global_position, origen, punto)
		var ok = false
		var creo_cruce = false
		
		if datos_cruce.get("hay_cruce", false):
			var inter = crear_cruce_automatico_en_interseccion(origen, punto.global_position, datos_cruce, punto)
			if inter:
				ok = true
				creo_cruce = true
		else:
			ok = conectar_dos_puntos(origen, punto)
		
		_punto_origen_conexion = null
		if _marcador_seleccion_conexion:
			_marcador_seleccion_conexion.visible = false
		if _linea_instance:
			_linea_instance.visible = false
			
		if creo_cruce:
			return {"exito": true, "mensaje": "¡Cruce creado automáticamente en la intersección!", "conectado": true, "cruce_creado": true}
		elif ok:
			return {"exito": true, "mensaje": "¡Vías conectadas exitosamente!", "conectado": true}
		else:
			return {"exito": false, "mensaje": "No se pudieron conectar las vías (ambos extremos podrían estar ocupados)"}

func continuar_trazo_desde_punto(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	tipo_via_actual = _obtener_tipo_via_de_punto(rp)
	_ultimo_road_point = rp
	punto_destino_union = null
	preview_fija_activa = false
	seleccionar_punto_carretera(null)
	carretera_actualizada.emit()
	return true

func fijar_preview_en_posicion(pos_mundo: Vector3) -> void:
	preview_fija_activa = true
	pos_preview_fija = pos_mundo
	punto_destino_union = null
	_salida_rotonda_destino_union = {}
	_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)
	actualizar_cursor_via(pos_mundo, true)

func limpiar_preview_fija() -> void:
	preview_fija_activa = false
	_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)

func buscar_salida_rotonda_cercana(pos_mundo: Vector3, radio_max: float = 8.5) -> Dictionary:
	if not road_container or not is_instance_valid(road_container):
		return {}
	var mejor: Dictionary = {}
	var mejor_dist: float = radio_max
	for child in road_container.get_children():
		if not (child is Node3D) or not child.is_in_group("rotonda_islas") or child.is_queued_for_deletion():
			continue
		var cfg: Dictionary = child.get_meta("rotonda_config", {})
		if cfg.is_empty():
			continue
		var rot_id := str(child.get_meta("rotonda_id", ""))
		var centro: Vector3 = (child as Node3D).global_position
		var salidas: Array = cfg.get("salidas", [])
		for i in range(salidas.size()):
			var s_dict: Dictionary = salidas[i]
			var info := GeneradorRotondaProcedural.obtener_info_salida(cfg, s_dict)
			var pos_sal: Vector3 = centro + info["pos_ext"]
			var d := Vector2(pos_mundo.x - pos_sal.x, pos_mundo.z - pos_sal.z).length()
			if d < mejor_dist:
				mejor_dist = d
				mejor = {
					"isla": child as Node3D,
					"rot_id": rot_id,
					"idx": i,
					"salida": s_dict,
					"pos": pos_sal,
					"rad": info["rad"]
				}
	return mejor

func asegurar_punto_en_salida_rotonda(info_sal: Dictionary) -> RoadPoint:
	if info_sal.is_empty() or not road_container:
		return null
	var rot_id := str(info_sal.get("rot_id", ""))
	var idx := int(info_sal.get("idx", 0))
	var s_dict: Dictionary = info_sal.get("salida", {})
	var pos_sal: Vector3 = info_sal.get("pos", Vector3.ZERO)
	# Igualar la altura de la calzada procedural (ALTURA_CALZADA = 0.025) para que no haya escalón
	pos_sal.y += 0.025
	var rad: Vector3 = info_sal.get("rad", Vector3.FORWARD)
	# Reutilizar si ya existe un RoadPoint para esa salida
	var existentes := _obtener_puntos_de_rotonda(rot_id, idx)
	for rp_e in existentes:
		if not bool(rp_e.get_meta("rotonda_es_in", false)):
			rp_e.global_position = pos_sal
			rp_e.global_transform.basis = Basis.looking_at(-rad, Vector3.UP)
			_configurar_roadpoint_salida_rotonda(rp_e, s_dict)
			return rp_e
	var rp := RoadPoint.new()
	rp.name = "Rotonda_%s_Salida_%d" % [rot_id, idx + 1]
	rp.container = road_container
	road_container.add_child(rp)
	rp.global_position = pos_sal
	rp.global_transform.basis = Basis.looking_at(-rad, Vector3.UP)
	_configurar_roadpoint_salida_rotonda(rp, s_dict)
	rp.set_meta("es_rotonda", true)
	rp.set_meta("rotonda_id", rot_id)
	rp.set_meta("rotonda_salida_idx", idx)
	rp.set_meta("rotonda_es_in", false)
	rp.set_meta("rotacion_manual", true)
	rp.set_meta("angulo_manual_y", rp.rotation.y)
	_puntos_creados.append(rp)
	return rp

func fijar_destino_union_rotonda(info_sal: Dictionary) -> bool:
	if not is_instance_valid(_ultimo_road_point) or info_sal.is_empty():
		return false
	preview_fija_activa = false
	punto_destino_union = null
	_ramal_cruce_destino_union = {}
	_salida_rotonda_destino_union = info_sal
	_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)
	actualizar_cursor_via(info_sal["pos"], true)
	return true

func buscar_ramal_cruce_proc_cercano(pos_mundo: Vector3, radio_max: float = 9.0) -> Dictionary:
	if not road_container or not is_instance_valid(road_container):
		return {}
	var mejor: Dictionary = {}
	var mejor_dist: float = radio_max
	for child in road_container.get_children():
		if not (child is Node3D) or not child.is_in_group("cruces_procedurales") or child.is_queued_for_deletion():
			continue
		var cfg: Dictionary = child.get_meta("cruce_proc_config", {})
		if cfg.is_empty():
			continue
		var cp_id := str(child.get_meta("cruce_proc_id", ""))
		var centro: Vector3 = (child as Node3D).global_position
		var ramales: Array = cfg.get("ramales", [])
		for i in range(ramales.size()):
			var r_dict: Dictionary = ramales[i]
			var info: Dictionary = GeneradorCruceProcSc.obtener_info_ramal(cfg, r_dict)
			var pos_ext: Vector3 = centro + info["pos_ext"]
			var d := Vector2(pos_mundo.x - pos_ext.x, pos_mundo.z - pos_ext.z).length()
			if d < mejor_dist:
				mejor_dist = d
				mejor = {
					"nodo": child as Node3D,
					"cruce_proc_id": cp_id,
					"idx": i,
					"ramal": r_dict,
					"pos": pos_ext,
					"rad": info["rad"]
				}
	return mejor

func asegurar_punto_en_ramal_cruce(info_ramal: Dictionary) -> RoadPoint:
	if info_ramal.is_empty() or not road_container:
		return null
	var cp_id := str(info_ramal.get("cruce_proc_id", ""))
	var idx := int(info_ramal.get("idx", 0))
	var r_dict: Dictionary = info_ramal.get("ramal", {})
	var pos_ext: Vector3 = info_ramal.get("pos", Vector3.ZERO)
	# Igualar la altura de la calzada procedural (ALTURA_CALZADA = 0.025) respecto al nodo del cruce
	var nodo_cp: Node3D = info_ramal.get("nodo") as Node3D
	if is_instance_valid(nodo_cp):
		pos_ext.y = nodo_cp.global_position.y + 0.025
	else:
		pos_ext.y += 0.025
	var rad: Vector3 = info_ramal.get("rad", Vector3.FORWARD)
	var ne: int = maxi(0, int(r_dict.get("carriles_entrada", 1)))
	var ns: int = maxi(0, int(r_dict.get("carriles_salida", 1)))
	var n_tot: int = maxi(1, ne + ns)
	var ancho: float = float(r_dict.get("ancho", maxf(4.8, float(n_tot) * 4.2)))

	# Reutilizar si ya existe un RoadPoint libre para ese ramal del cruce
	for rp_e in _puntos_creados:
		if is_instance_valid(rp_e) and str(rp_e.get_meta("cruce_proc_id", "")) == cp_id and int(rp_e.get_meta("cruce_proc_ramal_idx", -1)) == idx:
			if not rp_e.is_bare_edge(RoadPoint.PointInit.PRIOR) and rp_e.get_node_or_null(rp_e.prior_pt_init) == null:
				rp_e.prior_pt_init = ^""
			if not rp_e.is_bare_edge(RoadPoint.PointInit.NEXT) and rp_e.get_node_or_null(rp_e.next_pt_init) == null:
				rp_e.next_pt_init = ^""
			rp_e.global_position = pos_ext
			rp_e.global_transform.basis = Basis.looking_at(-rad, Vector3.UP)
			_configurar_roadpoint_ramal_cruce(rp_e, ne, ns, ancho)
			return rp_e

	var rp := RoadPoint.new()
	rp.name = "CruceProc_%s_Ramal_%d" % [cp_id, idx + 1]
	rp.container = road_container
	road_container.add_child(rp)
	rp.global_position = pos_ext
	rp.global_transform.basis = Basis.looking_at(-rad, Vector3.UP)
	_configurar_roadpoint_ramal_cruce(rp, ne, ns, ancho)
	rp.set_meta("es_ramal_cruce_proc", true)
	rp.set_meta("cruce_proc_id", cp_id)
	rp.set_meta("cruce_proc_ramal_idx", idx)
	rp.set_meta("rotacion_manual", true)
	rp.set_meta("angulo_manual_y", rp.rotation.y)
	_puntos_creados.append(rp)
	return rp

func _configurar_roadpoint_ramal_cruce(rp: RoadPoint, ne: int, ns: int, ancho: float) -> void:
	var n_tot: int = maxi(1, ne + ns)
	var dirs: Array[RoadPoint.LaneDir] = []
	# Orden estándar del editor (RoadGenerator): REVERSE primero, FORWARD después
	for _s in range(ns):
		dirs.append(RoadPoint.LaneDir.REVERSE)
	for _e in range(ne):
		dirs.append(RoadPoint.LaneDir.FORWARD)
	if dirs.is_empty():
		dirs.append(RoadPoint.LaneDir.FORWARD)
	rp.traffic_dir = dirs
	rp.lane_width = maxf(3.2, ancho / float(n_tot))
	# Sin hombros ni cuneta extra para unir al ras con el asfalto del ramal
	rp.shoulder_width_l = 0.0
	rp.shoulder_width_r = 0.0
	rp.gutter_profile = Vector2.ZERO
	rp.prior_mag = 4.0
	rp.next_mag = 4.0

func fijar_destino_union_cruce(info_ramal: Dictionary) -> bool:
	if not is_instance_valid(_ultimo_road_point) or info_ramal.is_empty():
		return false
	preview_fija_activa = false
	punto_destino_union = null
	_salida_rotonda_destino_union = {}
	_ramal_cruce_destino_union = info_ramal
	_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)
	actualizar_cursor_via(info_ramal["pos"], true)
	return true

func fijar_destino_union(rp_destino: RoadPoint) -> bool:
	if not is_instance_valid(_ultimo_road_point) or not is_instance_valid(rp_destino) or rp_destino == _ultimo_road_point:
		return false
	preview_fija_activa = false
	_salida_rotonda_destino_union = {}
	_ramal_cruce_destino_union = {}
	punto_destino_union = rp_destino
	_ultima_pos_ghost = Vector3(1e9, 1e9, 1e9)
	actualizar_cursor_via(rp_destino.global_position, true)
	return true

func confirmar_union_pendiente() -> Dictionary:
	if not is_instance_valid(_ultimo_road_point):
		punto_destino_union = null
		_salida_rotonda_destino_union = {}
		_ramal_cruce_destino_union = {}
		return {"exito": false, "mensaje": "Selecciona dos puntos válidos para conectar."}
	var rad_dest_lock: Vector3 = Vector3.ZERO
	var bloquear_rot_dest: bool = false
	if not is_instance_valid(punto_destino_union) and not _salida_rotonda_destino_union.is_empty():
		rad_dest_lock = _salida_rotonda_destino_union.get("rad", Vector3.ZERO)
		bloquear_rot_dest = (rad_dest_lock.length_squared() > 0.01)
		var rp_rot := asegurar_punto_en_salida_rotonda(_salida_rotonda_destino_union)
		_salida_rotonda_destino_union = {}
		if is_instance_valid(rp_rot):
			punto_destino_union = rp_rot
	elif not is_instance_valid(punto_destino_union) and not _ramal_cruce_destino_union.is_empty():
		rad_dest_lock = _ramal_cruce_destino_union.get("rad", Vector3.ZERO)
		bloquear_rot_dest = (rad_dest_lock.length_squared() > 0.01)
		var rp_cp := asegurar_punto_en_ramal_cruce(_ramal_cruce_destino_union)
		_ramal_cruce_destino_union = {}
		if is_instance_valid(rp_cp):
			punto_destino_union = rp_cp
	if not is_instance_valid(punto_destino_union):
		punto_destino_union = null
		return {"exito": false, "mensaje": "Selecciona dos puntos válidos para conectar."}
	var rp_origen := _ultimo_road_point
	var rp_dest := punto_destino_union
	punto_destino_union = null
	preview_fija_activa = false

	var exito := false
	if _es_punto_intermedio(rp_origen) and _es_punto_intermedio(rp_dest):
		var pos_dest_orig := rp_dest.global_position
		var inter_a := crear_cruce_t_en_punto_medio(rp_origen, pos_dest_orig, null, false)
		var brazo_origen := _ultimo_road_point
		if inter_a != null and is_instance_valid(brazo_origen) and is_instance_valid(rp_dest):
			var inter_b := crear_cruce_t_en_punto_medio(rp_dest, brazo_origen.global_position, brazo_origen, true)
			exito = (inter_b != null)
	elif _es_punto_intermedio(rp_origen):
		var inter_m := crear_cruce_t_en_punto_medio(rp_origen, rp_dest.global_position, rp_dest)
		exito = (inter_m != null)
	elif _es_punto_intermedio(rp_dest):
		var inter_d := crear_cruce_t_en_punto_medio(rp_dest, rp_origen.global_position, rp_origen)
		exito = (inter_d != null)
	else:
		var es_union_procedural := bool(rp_dest.get_meta("es_ramal_cruce_proc", false)) or bool(rp_dest.get_meta("es_rotonda", false))
		if es_union_procedural and rp_origen.traffic_dir.size() == rp_dest.traffic_dir.size():
			# Igualar exactamente el orden de carriles para que RoadSegment._match_lanes() nunca deje el segmento vacío
			rp_dest.traffic_dir = rp_origen.traffic_dir.duplicate()
		var datos_cruce := {} if es_union_procedural else buscar_cruce_entre_tramos(rp_origen.global_position, rp_dest.global_position, rp_origen, rp_dest)
		if datos_cruce.get("hay_cruce", false):
			var inter := crear_cruce_automatico_en_interseccion(rp_origen, rp_dest.global_position, datos_cruce, rp_dest)
			exito = (inter != null)
		else:
			exito = conectar_dos_puntos(rp_origen, rp_dest, true)
			if not exito and es_union_procedural:
				# Respaldo forzado si el ramal procedural tenía un extremo con dirección invertida o referencia obsoleta
				if rp_dest.get_node_or_null(rp_dest.prior_pt_init) == null:
					rp_dest.prior_pt_init = ^""
				if rp_dest.get_node_or_null(rp_dest.next_pt_init) == null:
					rp_dest.next_pt_init = ^""
				var da: int = RoadPoint.PointInit.NEXT if rp_origen.is_bare_edge(RoadPoint.PointInit.NEXT) else (RoadPoint.PointInit.PRIOR if rp_origen.is_bare_edge(RoadPoint.PointInit.PRIOR) else -1)
				var db: int = RoadPoint.PointInit.PRIOR if rp_dest.is_bare_edge(RoadPoint.PointInit.PRIOR) else (RoadPoint.PointInit.NEXT if rp_dest.is_bare_edge(RoadPoint.PointInit.NEXT) else -1)
				if da != -1 and db != -1:
					exito = rp_origen.connect_roadpoint(da, rp_dest, db)
			if exito:
				if bloquear_rot_dest and is_instance_valid(rp_dest):
					rp_dest.global_transform.basis = Basis.looking_at(-rad_dest_lock.normalized(), Vector3.UP)
					rp_dest.set_meta("rotacion_manual", true)
					rp_dest.set_meta("angulo_manual_y", rp_dest.rotation.y)
				_ultimo_road_point = rp_dest
				if road_container:
					road_container.update_edges()
					road_container.rebuild_segments(true)
				actualizar_seleccionadores_puntos()
				carretera_actualizada.emit()
			else:
				push_warning("[Conectar] Falló unión entre %s y %s (bare A: next=%s prior=%s | bare B: next=%s prior=%s)" % [
					rp_origen.name, rp_dest.name,
					str(rp_origen.is_bare_edge(RoadPoint.PointInit.NEXT)),
					str(rp_origen.is_bare_edge(RoadPoint.PointInit.PRIOR)),
					str(rp_dest.is_bare_edge(RoadPoint.PointInit.NEXT)),
					str(rp_dest.is_bare_edge(RoadPoint.PointInit.PRIOR))
				])

	if _malla_ghost_calzada:
		_malla_ghost_calzada.visible = false
	if _malla_ghost_separador:
		_malla_ghost_separador.visible = false
	if _linea_instance:
		_linea_instance.visible = false
	return {
		"exito": exito,
		"mensaje": "¡Carreteras conectadas exitosamente!" if exito else "No se pudo conectar los puntos seleccionados."
	}

func agregar_punto_carretera(pos_mundo: Vector3) -> RoadPoint:
	if not road_container:
		return null
	preview_fija_activa = false
	punto_destino_union = null
		
	var punto_snap = buscar_punto_cercano_snap(pos_mundo, 6.0, true)
	
	# Si no hay tramo activo y hace clic en un extremo existente, continuar desde ahí
	if _ultimo_road_point == null:
		if punto_snap:
			_ultimo_road_point = punto_snap
			carretera_actualizada.emit()
			return punto_snap
	else:
		# Si el punto de origen es intermedio (ya tiene 2 conexiones), convertirlo en un cruce en T automáticamente
		if _es_punto_intermedio(_ultimo_road_point):
			var rp_snap_valido: RoadPoint = punto_snap if (punto_snap and punto_snap != _ultimo_road_point) else null
			var inter_t := crear_cruce_t_en_punto_medio(_ultimo_road_point, pos_mundo, rp_snap_valido)
			if inter_t:
				return _ultimo_road_point

		# Si hay tramo activo y hace clic cerca de un extremo existente que no sea el mismo punto actual
		if punto_snap and punto_snap != _ultimo_road_point:
			# Verificar si la conexión cruza algún tramo intermedio antes de acoplar
			var datos_cruce_snap = buscar_cruce_entre_tramos(_ultimo_road_point.global_position, punto_snap.global_position, _ultimo_road_point, punto_snap)
			if datos_cruce_snap.get("hay_cruce", false):
				var inter = crear_cruce_automatico_en_interseccion(_ultimo_road_point, punto_snap.global_position, datos_cruce_snap, punto_snap)
				if inter:
					return _ultimo_road_point
			
			var conectado = conectar_dos_puntos(_ultimo_road_point, punto_snap)
			if conectado:
				_ultimo_road_point = punto_snap
				return punto_snap

	# Verificar si el nuevo tramo trazado atraviesa alguna vía existente en su camino
	if _ultimo_road_point != null and is_instance_valid(_ultimo_road_point):
		var datos_cruce = buscar_cruce_entre_tramos(_ultimo_road_point.global_position, pos_mundo, _ultimo_road_point)
		if datos_cruce.get("hay_cruce", false):
			var inter = crear_cruce_automatico_en_interseccion(_ultimo_road_point, pos_mundo, datos_cruce)
			if inter:
				return _ultimo_road_point

	var target_pos := _ajustar_altura_a_terreno(pos_mundo)
	var offset_prev: float = 0.0
	if _ultimo_road_point != null and is_instance_valid(_ultimo_road_point):
		offset_prev = float(_ultimo_road_point.get_meta("offset_y", 0.0))
		target_pos.y += offset_prev
	var rp := _crear_nodo_road_point(target_pos)
	if modo_trazo_recto:
		rp.set_meta("trazo_recto", true)
	if separador_central_activo > 0:
		rp.set_meta("separador_tipo", separador_central_activo)
	if absf(offset_prev) > 0.01:
		rp.set_meta("offset_y", offset_prev)
	
	if _ultimo_road_point != null and is_instance_valid(_ultimo_road_point):
		_actualizar_orientaciones_y_curvaturas()
		var dir_origen = RoadPoint.PointInit.NEXT
		if _ultimo_road_point.is_bare_edge(RoadPoint.PointInit.NEXT):
			dir_origen = RoadPoint.PointInit.NEXT
		elif _ultimo_road_point.is_bare_edge(RoadPoint.PointInit.PRIOR):
			dir_origen = RoadPoint.PointInit.PRIOR
			
		_ultimo_road_point.connect_roadpoint(dir_origen, rp, RoadPoint.PointInit.PRIOR)
		_actualizar_orientaciones_y_curvaturas()
		road_container.rebuild_segments(true)
		if auto_nivelar_al_trazar or _punto_es_terreno_natural(rp):
			adaptar_terreno_en_tramo(obtener_segmentos_de_punto(rp))
		elif equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
			equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	else:
		# Primer punto de la vía
		rp.global_transform.basis = Basis.IDENTITY
		
	_ultimo_road_point = rp
	_historial_acciones.append(rp)
	
	carretera_actualizada.emit()
	actualizar_seleccionadores_puntos()
	return rp

func crear_cruce(pos_mundo: Vector3, tipo: String = "cruce_4", rotacion_grados: float = 0.0) -> RoadIntersection:
	if not road_container:
		return null
	preview_fija_activa = false
	punto_destino_union = null
		
	var target_pos := _ajustar_altura_a_terreno(pos_mundo)
	
	var inter := RoadIntersection.new()
	inter.name = "Cruce_%d" % (_puntos_creados.size() + 1)
	inter.container = road_container
	road_container.add_child(inter)
	inter.global_position = target_pos
	inter.rotation_degrees.y = rotacion_grados
	
	var rot_rad = deg_to_rad(rotacion_grados)
	var dist_brazo = clampf(_obtener_ancho_total_via(tipo_via_actual) * 1.4, 13.0, 24.0)
	
	var offsets: Array[Vector3] = []
	if tipo == "cruce_t":
		offsets = [
			Vector3(0, 0, -dist_brazo).rotated(Vector3.UP, rot_rad), # Recto adelante
			Vector3(dist_brazo, 0, 0).rotated(Vector3.UP, rot_rad),  # Lateral derecha
			Vector3(-dist_brazo, 0, 0).rotated(Vector3.UP, rot_rad) # Lateral izquierda
		]
	else: # cruce_4
		offsets = [
			Vector3(0, 0, -dist_brazo).rotated(Vector3.UP, rot_rad), # Norte
			Vector3(0, 0, dist_brazo).rotated(Vector3.UP, rot_rad),  # Sur
			Vector3(dist_brazo, 0, 0).rotated(Vector3.UP, rot_rad),  # Este
			Vector3(-dist_brazo, 0, 0).rotated(Vector3.UP, rot_rad) # Oeste
		]
		
	for i in range(offsets.size()):
		var p_pos = _ajustar_altura_a_terreno(target_pos + offsets[i])
		var rp := RoadPoint.new()
		rp.name = "%s_P%d" % [inter.name, i + 1]
		rp.container = road_container
		road_container.add_child(rp)
		rp.global_position = p_pos
		var dir_out = (p_pos - target_pos)
		dir_out.y = 0.0
		if dir_out.length_squared() > 0.001:
			var fwd = dir_out.normalized()
			var up_ref = Vector3.UP
			if absf(fwd.dot(up_ref)) > 0.96:
				up_ref = Vector3.FORWARD
			rp.global_transform.basis = Basis.looking_at(-fwd, up_ref)
		_configurar_tipo_via(rp)
		
		inter.add_branch(rp)
		_puntos_creados.append(rp)
		
	_actualizar_orientaciones_y_curvaturas()
	road_container.rebuild_segments(true)
	nivelar_terreno_bajo_carreteras()
	sincronizar_cruce_procedural_desde_interseccion(inter)
	carretera_actualizada.emit()
	actualizar_seleccionadores_puntos()
	return inter

# ── GESTIÓN DE SELECCIONADORES Y MODIFICACIÓN DE CARRETERAS ──────────

func actualizar_seleccionadores_puntos() -> void:
	if not road_container or not is_instance_valid(road_container):
		return
	if not _contenedor_seleccionadores_puntos:
		return
		
	var rps: Array = road_container.get_roadpoints()
	var puntos_validos: Dictionary = {}
	
	for obj in rps:
		var rp = obj as RoadPoint
		if not is_instance_valid(rp) or rp.is_queued_for_deletion():
			continue
		puntos_validos[rp] = true
		
		var marker: Node3D = _dict_marcadores_puntos.get(rp, null)
		if not is_instance_valid(marker):
			marker = _crear_instancia_marcador_punto()
			_contenedor_seleccionadores_puntos.add_child(marker)
			_dict_marcadores_puntos[rp] = marker
			
		marker.global_position = rp.global_position + Vector3(0, 0.15, 0)
		
		# Si este punto está actualmente seleccionado o es un acceso de rotonda sin vía conectada, ocultar el marcador
		var es_rot_huerfano: bool = bool(rp.get_meta("es_rotonda", false)) and rp.prior_pt_init.is_empty() and rp.next_pt_init.is_empty()
		if rp == punto_carretera_seleccionado or es_rot_huerfano:
			marker.visible = false
		else:
			marker.visible = true
			
	# Limpiar marcadores obsoletos
	var a_borrar: Array = []
	for rp in _dict_marcadores_puntos.keys():
		if not puntos_validos.has(rp) or not is_instance_valid(rp):
			var m = _dict_marcadores_puntos[rp]
			if is_instance_valid(m):
				m.queue_free()
			a_borrar.append(rp)
			
	for rp in a_borrar:
		_dict_marcadores_puntos.erase(rp)

	actualizar_etiquetas_transicion_carriles()

func _punto_es_de_cruce(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	if rp.get_parent() is RoadIntersection:
		return true
	if road_container and is_instance_valid(road_container):
		for inter_obj in road_container.get_intersections():
			var inter := inter_obj as RoadIntersection
			if is_instance_valid(inter) and rp in inter.edge_points:
				return true
	return false

func _punto_tiene_vecino_mismos_carriles(rp: RoadPoint, excluir: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	var n_self := rp.traffic_dir.size()
	for path in [rp.prior_pt_init, rp.next_pt_init]:
		if path.is_empty():
			continue
		var vecino := rp.get_node_or_null(path) as RoadPoint
		if is_instance_valid(vecino) and vecino != excluir and vecino.traffic_dir.size() == n_self:
			return true
	return false

func _contar_vecinos_diferentes_carriles(rp: RoadPoint) -> int:
	if not is_instance_valid(rp):
		return 0
	var n_self := rp.traffic_dir.size()
	var total := 0
	for path in [rp.prior_pt_init, rp.next_pt_init]:
		if path.is_empty():
			continue
		var vecino := rp.get_node_or_null(path) as RoadPoint
		if is_instance_valid(vecino) and vecino.traffic_dir.size() != n_self:
			total += 1
	return total

func _cargar_textura_svg_transicion(ruta: String) -> Texture2D:
	if _cache_texturas_transicion.has(ruta):
		return _cache_texturas_transicion[ruta]
	var tex: Texture2D = null
	if ResourceLoader.exists(ruta):
		tex = ResourceLoader.load(ruta) as Texture2D
	if tex == null and FileAccess.file_exists(ruta):
		var svg_str := FileAccess.get_file_as_string(ruta)
		if not svg_str.is_empty():
			var img := Image.new()
			if img.load_svg_from_string(svg_str, 2.0) == OK:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_cache_texturas_transicion[ruta] = tex
	return tex

func _crear_nodo_etiqueta_transicion() -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "EtiquetaTransicionCarril"

	var mat_tallo := StandardMaterial3D.new()
	mat_tallo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_tallo.albedo_color = Color(0.88, 0.68, 0.28, 0.78)
	mat_tallo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var tallo := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.045
	cyl.height = 3.1
	cyl.radial_segments = 10
	tallo.mesh = cyl
	tallo.material_override = mat_tallo
	tallo.position = Vector3(0.0, 1.6, 0.0)
	raiz.add_child(tallo)

	var crear_opcion := func(ruta_svg: String) -> Dictionary:
		var cont := Node3D.new()
		raiz.add_child(cont)

		var spr := Sprite3D.new()
		spr.texture = _cargar_textura_svg_transicion(ruta_svg)
		spr.pixel_size = 0.022
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.no_depth_test = true
		spr.transparent = true
		cont.add_child(spr)

		return {"nodo": cont, "sprite": spr}

	var opt_izq: Dictionary = crear_opcion.call("res://recursos/iconos_editor/via_transicion_izq.svg")
	var opt_centro: Dictionary = crear_opcion.call("res://recursos/iconos_editor/via_transicion_centro.svg")
	var opt_der: Dictionary = crear_opcion.call("res://recursos/iconos_editor/via_transicion_der.svg")

	return {
		"nodo": raiz,
		"opt_izq": opt_izq,
		"opt_centro": opt_centro,
		"opt_der": opt_der,
		"mat_tallo": mat_tallo,
		"rp_obj": null,
		"rp_ref": null,
		"mostrar_centro": false,
		"pos_hits": {}
	}

func _obtener_dir_actual_carriles(rp_obj: RoadPoint) -> int:
	if not is_instance_valid(rp_obj):
		return 0
	var n_rev := 0
	var n_fwd := 0
	for d in rp_obj.traffic_dir:
		if d == RoadPoint.LaneDir.REVERSE:
			n_rev += 1
		else:
			n_fwd += 1
	if n_rev > n_fwd:
		return 1
	if n_fwd > n_rev:
		return -1
	return 0

func _actualizar_texto_etiqueta_transicion(info: Dictionary, rp_obj: RoadPoint) -> void:
	var mat_tallo: StandardMaterial3D = info["mat_tallo"]
	var dir_trans := _obtener_dir_actual_carriles(rp_obj)
	var mostrar_centro := bool(info.get("mostrar_centro", false))
	(info["opt_centro"]["nodo"] as Node3D).visible = mostrar_centro

	var aplicar_estado := func(opt: Dictionary, activo: bool) -> void:
		var spr: Sprite3D = opt["sprite"]
		if activo:
			spr.modulate = Color(1.0, 0.88, 0.50, 1.0)
			spr.scale = Vector3(1.22, 1.22, 1.22)
		else:
			spr.modulate = Color(0.84, 0.88, 0.92, 0.82)
			spr.scale = Vector3.ONE

	aplicar_estado.call(info["opt_izq"], dir_trans == 1)
	aplicar_estado.call(info["opt_centro"], dir_trans == 0)
	aplicar_estado.call(info["opt_der"], dir_trans == -1)
	mat_tallo.albedo_color = Color(0.95, 0.74, 0.30, 0.88) if dir_trans != 0 else Color(0.72, 0.78, 0.85, 0.70)

func actualizar_etiquetas_transicion_carriles() -> void:
	if _actualizando_transiciones_bias:
		return
	if not road_container or not is_instance_valid(road_container) or not _contenedor_etiquetas_transicion:
		return

	_actualizando_transiciones_bias = true
	var rp_activo: RoadPoint = null
	if is_instance_valid(punto_carretera_seleccionado) and not punto_carretera_seleccionado.is_queued_for_deletion():
		if not _punto_es_de_cruce(punto_carretera_seleccionado) and punto_carretera_seleccionado.traffic_dir.size() >= 3:
			rp_activo = punto_carretera_seleccionado

	if rp_activo != null:
		var rp_obj: RoadPoint = rp_activo
		var n_obj := rp_obj.traffic_dir.size()
		var mostrar_centro := (n_obj >= 4 and (n_obj % 2) == 0)

		var seg_ref: RoadSegment = null
		for obj in road_container.get_segments():
			var s := obj as RoadSegment
			if is_instance_valid(s) and (s.start_point == rp_activo or s.end_point == rp_activo):
				seg_ref = s
				break

		var info: Dictionary = _dict_etiquetas_transicion.get(rp_activo, {})
		if info.is_empty() or not is_instance_valid(info.get("nodo", null)):
			info = _crear_nodo_etiqueta_transicion()
			_contenedor_etiquetas_transicion.add_child(info["nodo"])
			_dict_etiquetas_transicion[rp_activo] = info

		info["rp_obj"] = rp_obj
		info["mostrar_centro"] = mostrar_centro

		var n_lat := rp_activo.global_transform.basis.x.normalized()
		if is_instance_valid(seg_ref) and seg_ref.curve:
			var t_seg := 0.0 if rp_activo == seg_ref.start_point else 1.0
			n_lat = seg_ref._normal_for_offset(seg_ref.curve, t_seg).normalized()

		var nodo: Node3D = info["nodo"]
		nodo.global_position = rp_activo.global_position

		var escala_cam := 1.15
		var cam := get_viewport().get_camera_3d()
		if is_instance_valid(cam):
			var dist_cam := cam.global_position.distance_to(nodo.global_position)
			escala_cam = clampf(dist_cam * 0.045, 1.15, 4.8)
		nodo.scale = Vector3.ONE * escala_cam

		var y_local := 3.55
		var sep_lat := 2.8 if mostrar_centro else 1.75
		var pos_c_local := Vector3(0.0, y_local, 0.0)
		var off_local_izq := nodo.to_local(nodo.global_position + n_lat * (sep_lat * escala_cam)) + Vector3(0.0, y_local, 0.0)
		var off_local_der := nodo.to_local(nodo.global_position - n_lat * (sep_lat * escala_cam)) + Vector3(0.0, y_local, 0.0)
		(info["opt_izq"]["nodo"] as Node3D).position = off_local_izq
		(info["opt_centro"]["nodo"] as Node3D).position = pos_c_local
		(info["opt_der"]["nodo"] as Node3D).position = off_local_der

		_actualizar_pos_hits_etiqueta(info, nodo)
		_actualizar_texto_etiqueta_transicion(info, rp_obj)

	var obsoletos: Array = []
	for rp_k in _dict_etiquetas_transicion.keys():
		if rp_k != rp_activo or not is_instance_valid(rp_k):
			var d_old: Dictionary = _dict_etiquetas_transicion[rp_k]
			var n_old: Node3D = d_old.get("nodo", null)
			if is_instance_valid(n_old):
				n_old.queue_free()
			obsoletos.append(rp_k)
	for rp_k in obsoletos:
		_dict_etiquetas_transicion.erase(rp_k)

	_actualizando_transiciones_bias = false

func _actualizar_pos_hits_etiqueta(info: Dictionary, nodo: Node3D) -> void:
	var n_izq: Node3D = info["opt_izq"]["nodo"]
	var n_cen: Node3D = info["opt_centro"]["nodo"]
	var n_der: Node3D = info["opt_der"]["nodo"]
	var hits := {
		1: nodo.to_global(n_izq.position),
		-1: nodo.to_global(n_der.position)
	}
	if bool(info.get("mostrar_centro", false)):
		hits[0] = nodo.to_global(n_cen.position)
	info["pos_hits"] = hits

func _actualizar_escala_etiquetas_transicion() -> void:
	var cam := get_viewport().get_camera_3d()
	if not is_instance_valid(cam):
		return
	for rp_k in _dict_etiquetas_transicion.keys():
		var info: Dictionary = _dict_etiquetas_transicion[rp_k]
		var nodo := info.get("nodo", null) as Node3D
		if not is_instance_valid(nodo) or not nodo.is_inside_tree():
			continue
		var dist_cam := cam.global_position.distance_to(nodo.global_position)
		var escala_cam := clampf(dist_cam * 0.045, 1.15, 4.8)
		if absf(nodo.scale.x - escala_cam) > 0.03:
			nodo.scale = Vector3.ONE * escala_cam
			_actualizar_pos_hits_etiqueta(info, nodo)

func establecer_direccion_transicion_punto(rp: RoadPoint, nueva_dir: int) -> Dictionary:
	if not is_instance_valid(rp) or not _dict_etiquetas_transicion.has(rp):
		return {"exito": false, "mensaje": ""}
	var info: Dictionary = _dict_etiquetas_transicion[rp]
	var rp_obj := info.get("rp_obj", rp) as RoadPoint
	if not is_instance_valid(rp_obj):
		rp_obj = rp
	var n := rp_obj.traffic_dir.size()
	if n < 2:
		return {"exito": false, "mensaje": ""}

	var dir_clamped: int = clampi(nueva_dir, -1, 1)
	if (n % 2) != 0 and dir_clamped == 0:
		dir_clamped = -1

	var n_rev := 0
	var n_fwd := 0
	for d in rp_obj.traffic_dir:
		if d == RoadPoint.LaneDir.REVERSE:
			n_rev += 1
		else:
			n_fwd += 1

	if dir_clamped == 1:
		n_rev = mini(n - 1, n_rev + 1)
		n_fwd = n - n_rev
	elif dir_clamped == -1:
		n_rev = maxi(1, n_rev - 1)
		n_fwd = n - n_rev
	else:
		n_rev = int(n / 2)
		n_fwd = n - n_rev

	var nuevos_dirs: Array[RoadPoint.LaneDir] = []
	for _i in range(n_rev):
		nuevos_dirs.append(RoadPoint.LaneDir.REVERSE)
	for _j in range(n_fwd):
		nuevos_dirs.append(RoadPoint.LaneDir.FORWARD)

	rp_obj.lane_bias = 0.0
	rp_obj.auto_lanes = true
	rp_obj.traffic_dir = nuevos_dirs
	rp_obj.emit_transform()

	if road_container and is_instance_valid(road_container):
		road_container.update_edges()
		road_container.rebuild_segments(true)
	actualizar_etiquetas_transicion_carriles()
	carretera_actualizada.emit()

	var desc_dir := "%d izq | %d der" % [n_rev, n_fwd]
	if dir_clamped == 1:
		desc_dir = "IZQUIERDA (%d izq | %d der)" % [n_rev, n_fwd]
	elif dir_clamped == -1:
		desc_dir = "DERECHA (%d izq | %d der)" % [n_rev, n_fwd]
	return {
		"exito": true,
		"dir": dir_clamped,
		"mensaje": "Carriles %s" % desc_dir
	}

func procesar_clic_etiqueta_transicion_por_rayo(ray_orig: Vector3, ray_dir: Vector3) -> Dictionary:
	var res := {"consumido": false, "mensaje": "", "cambio": false}
	if not _contenedor_etiquetas_transicion or not _contenedor_etiquetas_transicion.visible:
		return res
	if _dict_etiquetas_transicion.is_empty():
		return res

	var dir_norm := ray_dir.normalized()
	var mejor_rp: RoadPoint = null
	var mejor_dir := 0
	var mejor_score := INF
	for rp_k in _dict_etiquetas_transicion.keys():
		var rp := rp_k as RoadPoint
		if not is_instance_valid(rp):
			continue
		var info: Dictionary = _dict_etiquetas_transicion[rp]
		var pos_hits: Dictionary = info.get("pos_hits", {})
		for dir_key in pos_hits.keys():
			var pos_hit: Vector3 = pos_hits[dir_key]
			var t := maxf((pos_hit - ray_orig).dot(dir_norm), 0.0)
			var closest := ray_orig + dir_norm * t
			var dist := closest.distance_to(pos_hit)
			var nodo_lbl := info.get("nodo", null) as Node3D
			var esc_lbl := nodo_lbl.scale.x if is_instance_valid(nodo_lbl) else 1.25
			var radio_hit := maxf(1.8 * esc_lbl, t * 0.048)
			if dist <= radio_hit and dist < mejor_score:
				mejor_score = dist
				mejor_rp = rp
				mejor_dir = int(dir_key)

	if is_instance_valid(mejor_rp):
		var r_est := establecer_direccion_transicion_punto(mejor_rp, mejor_dir)
		if bool(r_est.get("exito", false)):
			res["consumido"] = true
			res["cambio"] = true
			res["mensaje"] = str(r_est.get("mensaje", ""))
	return res

func buscar_punto_carretera_cercano(pos_mundo: Vector3, radio_max: float = 7.0) -> RoadPoint:
	if not road_container or not is_instance_valid(road_container):
		return null
	var rps = road_container.get_roadpoints()
	var mejor_rp: RoadPoint = null
	var menor_dist = radio_max
	for obj in rps:
		var rp = obj as RoadPoint
		if not is_instance_valid(rp) or rp.is_queued_for_deletion():
			continue
		var dist_2d = Vector2(rp.global_position.x, rp.global_position.z).distance_to(Vector2(pos_mundo.x, pos_mundo.z))
		if dist_2d < menor_dist:
			menor_dist = dist_2d
			mejor_rp = rp
	return mejor_rp

func seleccionar_punto_carretera(rp: RoadPoint) -> void:
	if punto_carretera_seleccionado == rp and rp != null:
		return
		
	if is_instance_valid(cruce_seleccionado):
		deseleccionar_cruce()
		
	punto_carretera_seleccionado = rp
	if is_instance_valid(rp):
		if _marcador_punto_seleccionado:
			_marcador_punto_seleccionado.global_position = rp.global_position + Vector3(0, 0.2, 0)
			_marcador_punto_seleccionado.visible = true
	else:
		if _marcador_punto_seleccionado:
			_marcador_punto_seleccionado.visible = false
			
	actualizar_seleccionadores_puntos()
	punto_carretera_seleccionado_cambiado.emit(rp)

func deseleccionar_todo() -> void:
	deseleccionar_punto_carretera()
	deseleccionar_cruce()
	deseleccionar_ramal_cruce()

func deseleccionar_punto_carretera() -> void:
	if punto_carretera_seleccionado == null:
		return
	punto_carretera_seleccionado = null
	if _marcador_punto_seleccionado:
		_marcador_punto_seleccionado.visible = false
	actualizar_seleccionadores_puntos()
	punto_carretera_seleccionado_cambiado.emit(null)

func mover_punto_carretera(rp: RoadPoint, nueva_pos_mundo: Vector3, es_arrastre_temporal: bool = false) -> void:
	if not is_instance_valid(rp):
		return
		
	var target_pos = _ajustar_altura_a_terreno(nueva_pos_mundo)
	var offset_y = float(rp.get_meta("offset_y", 0.0))
	target_pos.y += offset_y
	rp.global_position = target_pos
	
	if is_instance_valid(_marcador_punto_seleccionado) and rp == punto_carretera_seleccionado:
		_marcador_punto_seleccionado.global_position = target_pos + Vector3(0, 0.2, 0)
	if _dict_marcadores_puntos.has(rp) and is_instance_valid(_dict_marcadores_puntos[rp]):
		_dict_marcadores_puntos[rp].global_position = target_pos + Vector3(0, 0.15, 0)
		
	# Identificar si es rama de un cruce
	var inter: RoadIntersection = null
	if not rp.prior_pt_init.is_empty():
		var n = rp.get_node_or_null(rp.prior_pt_init)
		if is_instance_valid(n) and n.has_method("is_road_intersection"):
			inter = n as RoadIntersection
	if inter == null and not rp.next_pt_init.is_empty():
		var n = rp.get_node_or_null(rp.next_pt_init)
		if is_instance_valid(n) and n.has_method("is_road_intersection"):
			inter = n as RoadIntersection
			
	_actualizar_orientaciones_vecindario(rp)
	
	if es_arrastre_temporal:
		rp.emit_transform(true)
		if inter and is_instance_valid(inter):
			inter.emit_transform()
	else:
		rp.emit_transform(false)
		if inter and is_instance_valid(inter):
			inter.emit_transform()
		if road_container:
			road_container.rebuild_segments(false)
		var es_puente_mv: bool = absf(float(rp.get_meta("offset_y", 0.0))) >= 1.0
		if not es_puente_mv and controlador_terreno and is_instance_valid(controlador_terreno):
			var h_suelo_mv: float = (controlador_terreno as ControladorTerreno).obtener_altura(rp.global_position)
			if absf(rp.global_position.y - h_suelo_mv) >= 1.0:
				es_puente_mv = true
		if not es_puente_mv:
			for s_m in obtener_segmentos_de_punto(rp):
				if is_instance_valid(s_m):
					var osm := float(s_m.start_point.get_meta("offset_y", 0.0)) if is_instance_valid(s_m.start_point) else 0.0
					var oem := float(s_m.end_point.get_meta("offset_y", 0.0)) if is_instance_valid(s_m.end_point) else 0.0
					if not _segmento_tiene_tunel(s_m) and (absf(osm) >= 1.0 or absf(oem) >= 1.0):
						es_puente_mv = true
						break
		var es_natural := _punto_es_terreno_natural(rp)
		if es_natural:
			es_puente_mv = false
		if (auto_nivelar_al_trazar and not es_puente_mv) or es_natural:
			nivelar_terreno_para_punto(rp)
		if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
			equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
		carretera_actualizada.emit()

func eliminar_punto_carretera_seleccionado() -> bool:
	if not is_instance_valid(punto_carretera_seleccionado):
		return false
	var rp = punto_carretera_seleccionado
	deseleccionar_punto_carretera()
	
	var p_prior: RoadPoint = null
	var p_next: RoadPoint = null
	
	if not rp.prior_pt_init.is_empty():
		var n = rp.get_node_or_null(rp.prior_pt_init)
		if is_instance_valid(n) and n is RoadPoint:
			p_prior = n as RoadPoint
	if not rp.next_pt_init.is_empty():
		var n = rp.get_node_or_null(rp.next_pt_init)
		if is_instance_valid(n) and n is RoadPoint:
			p_next = n as RoadPoint
			
	if rp.is_prior_connected():
		rp.disconnect_roadpoint(RoadPoint.PointInit.PRIOR, RoadPoint.PointInit.NEXT)
	if rp.is_next_connected():
		rp.disconnect_roadpoint(RoadPoint.PointInit.NEXT, RoadPoint.PointInit.PRIOR)
		
	# Si unía dos tramos, reconectar directamente prior y next
	if is_instance_valid(p_prior) and is_instance_valid(p_next) and p_prior != p_next:
		conectar_dos_puntos(p_prior, p_next)
		
	var idx = _puntos_creados.find(rp)
	if idx != -1:
		_puntos_creados.remove_at(idx)
	if _ultimo_road_point == rp:
		_ultimo_road_point = _puntos_creados.back() if not _puntos_creados.is_empty() else null
		
	rp.queue_free()
	
	_actualizar_orientaciones_y_curvaturas()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	nivelar_terreno_bajo_carreteras()
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	return true

func cambiar_tipo_via_punto_seleccionado(tipo: TipoVia) -> void:
	if not is_instance_valid(punto_carretera_seleccionado):
		return
	_aplicar_tipo_via_a_punto(punto_carretera_seleccionado, tipo)
	_actualizar_orientaciones_y_curvaturas()
	if road_container:
		road_container.rebuild_segments(true)
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()

func fijar_peralte_punto_seleccionado(grados: float) -> void:
	if not is_instance_valid(punto_carretera_seleccionado):
		return
	var rp = punto_carretera_seleccionado
	rp.rotation_degrees.z = grados
	rp.set_meta("peralte_grados", grados)
	
	# Compensar elevación para que el borde peraltado no se hunda en el terreno
	var ancho = _obtener_ancho_via_punto(rp)
	var caida_borde = absf(sin(deg_to_rad(grados))) * (ancho * 0.5)
	var alt_suelo = 0.0
	if controlador_terreno:
		alt_suelo = (controlador_terreno as ControladorTerreno).obtener_altura(rp.global_position)
	var offset_y = float(rp.get_meta("offset_y", 0.0))
	rp.global_position.y = alt_suelo + elevacion_sobre_terreno + caida_borde + offset_y
	
	rp.emit_transform(false)
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	nivelar_terreno_bajo_carreteras()
	if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
		equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	carretera_actualizada.emit()

func establecer_altura_punto_seleccionado(nuevo_offset_y: float) -> void:
	var rp: RoadPoint = punto_carretera_seleccionado
	if not is_instance_valid(rp):
		rp = _ultimo_road_point
	if not is_instance_valid(rp):
		return
	rp.set_meta("offset_y", nuevo_offset_y)
	var pos_actual: Vector3 = rp.global_position if rp.is_inside_tree() else rp.position
	var alt_suelo = 0.0
	if controlador_terreno:
		alt_suelo = (controlador_terreno as ControladorTerreno).obtener_altura(pos_actual)
	var peralte_deg = float(rp.get_meta("peralte_grados", 0.0))
	var caida_borde = absf(sin(deg_to_rad(peralte_deg))) * (_obtener_ancho_via_punto(rp) * 0.5)
	
	var target_y = alt_suelo + elevacion_sobre_terreno + caida_borde + nuevo_offset_y
	if rp.is_inside_tree():
		rp.global_position.y = target_y
	else:
		rp.position.y = target_y
		
	if is_instance_valid(_marcador_punto_seleccionado) and rp == punto_carretera_seleccionado:
		if _marcador_punto_seleccionado.is_inside_tree() and rp.is_inside_tree():
			_marcador_punto_seleccionado.global_position = rp.global_position + Vector3(0, 0.2, 0)
		else:
			_marcador_punto_seleccionado.position = rp.position + Vector3(0, 0.2, 0)
	if _dict_marcadores_puntos.has(rp) and is_instance_valid(_dict_marcadores_puntos[rp]):
		var m_pt: Node3D = _dict_marcadores_puntos[rp]
		if m_pt.is_inside_tree() and rp.is_inside_tree():
			m_pt.global_position = rp.global_position + Vector3(0, 0.15, 0)
		else:
			m_pt.position = rp.position + Vector3(0, 0.15, 0)
			
	_actualizar_orientaciones_y_curvaturas()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if _punto_es_terreno_natural(rp):
		adaptar_terreno_en_tramo(obtener_segmentos_de_punto(rp))
	elif absf(nuevo_offset_y) <= 0.8:
		nivelar_terreno_bajo_carreteras()
	actualizar_seleccionadores_puntos()
	if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
		equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	carretera_actualizada.emit()

func _punto_es_terreno_natural(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	if _obtener_tipo_via_de_punto(rp) == TipoVia.TROCHA or bool(rp.get_meta("es_trocha", false)):
		return true
	var sup := int(rp.get_meta("superficie_via", 0))
	return sup == 6 or sup == 8

func obtener_datos_punto_seleccionado() -> Dictionary:
	if not is_instance_valid(punto_carretera_seleccionado):
		return {}
	var rp = punto_carretera_seleccionado
	var tipo = _obtener_tipo_via_de_punto(rp)
	return {
		"nombre": rp.name,
		"tipo": tipo,
		"posicion": rp.global_position,
		"peralte": rp.get_meta("peralte_grados", rp.rotation_degrees.z),
		"elevacion": float(rp.get_meta("offset_y", 0.0))
	}

# ── OPCIONES Y EDICIÓN PROCEDURAL DE CRUCES ──────────────────────────

func buscar_cruce_cercano(pos_mundo: Vector3, radio_max: float = 14.0) -> RoadIntersection:
	if not road_container or not is_instance_valid(road_container):
		return null
	var intersections = road_container.get_intersections()
	var mejor_inter: RoadIntersection = null
	var menor_dist: float = 999999.0
	for obj in intersections:
		var inter = obj as RoadIntersection
		if not is_instance_valid(inter):
			continue
		var radio_cruce = _calcular_radio_cruce(inter)
		var umbral_dist = maxf(radio_cruce + 4.0, radio_max)
		
		# Comprobar distancia al centro del cruce
		var dist_centro = inter.global_position.distance_to(pos_mundo)
		if dist_centro <= umbral_dist and dist_centro < menor_dist:
			menor_dist = dist_centro
			mejor_inter = inter
			
		# También comprobar si se tocó directamente alguno de sus ramales salientes
		for rp in inter.edge_points:
			if is_instance_valid(rp):
				var dist_rp = rp.global_position.distance_to(pos_mundo)
				if dist_rp <= 7.0 and dist_rp < menor_dist:
					menor_dist = dist_rp
					mejor_inter = inter
					
	return mejor_inter

func seleccionar_cruce(inter: RoadIntersection) -> void:
	if cruce_seleccionado == inter and inter != null:
		return
	if is_instance_valid(cruce_seleccionado) and is_instance_valid(cruce_seleccionado._mesh):
		cruce_seleccionado._mesh.material_overlay = null
		
	cruce_seleccionado = inter
	carril_conector_seleccionado = ""
	if is_instance_valid(punto_carretera_seleccionado):
		deseleccionar_punto_carretera()
	deseleccionar_ramal_cruce()
	if _marcador_cruce_seleccionado:
		if is_instance_valid(inter):
			_marcador_cruce_seleccionado.global_position = inter.global_position + Vector3(0, 0.25, 0)
			var r = _calcular_radio_cruce(inter)
			var esc = (r / 6.0)
			_marcador_cruce_seleccionado.scale = Vector3(esc, 1.0, esc)
			_marcador_cruce_seleccionado.visible = (modo_edicion_cruce == "general")
			if is_instance_valid(inter._mesh):
				inter._mesh.material_overlay = _mat_overlay_cruce
			_actualizar_marcadores_ramales_en_cruce()
		else:
			_marcador_cruce_seleccionado.visible = false
	_actualizar_overlay_herramientas_cruce()
	cruce_seleccionado_cambiado.emit(inter)

func deseleccionar_cruce() -> void:
	if is_instance_valid(cruce_seleccionado) and is_instance_valid(cruce_seleccionado._mesh):
		cruce_seleccionado._mesh.material_overlay = null
	cruce_seleccionado = null
	carril_conector_seleccionado = ""
	deseleccionar_ramal_cruce()
	if _marcador_cruce_seleccionado:
		_marcador_cruce_seleccionado.visible = false
	_limpiar_marcadores_ramales()
	_limpiar_overlay_herramientas_cruce()
	cruce_seleccionado_cambiado.emit(null)

func _limpiar_marcadores_ramales() -> void:
	if not _nodo_ramales_cruce:
		return
	for c in _nodo_ramales_cruce.get_children():
		_nodo_ramales_cruce.remove_child(c)
		c.queue_free()

func _actualizar_marcadores_ramales_en_cruce() -> void:
	_limpiar_marcadores_ramales()
	if not is_instance_valid(cruce_seleccionado) or not _nodo_ramales_cruce:
		return
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		var m := MeshInstance3D.new()
		m.name = "RamalMarker_%s" % rp.name
		var torus := TorusMesh.new()
		torus.inner_radius = 2.0
		torus.outer_radius = 2.6
		torus.rings = 24
		torus.ring_segments = 12
		m.mesh = torus
		
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if rp == ramal_cruce_seleccionado:
			mat.albedo_color = Color(0.2, 0.85, 1.0, 0.98) # Cyan para salida activa
		else:
			mat.albedo_color = Color(1.0, 0.78, 0.28, 0.85) # Amber para las demás salidas
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		
		_nodo_ramales_cruce.add_child(m)
		m.global_position = rp.global_position + Vector3(0, 0.28, 0)
	_actualizar_overlay_herramientas_cruce()

func seleccionar_ramal_cruce(rp: RoadPoint) -> void:
	ramal_cruce_seleccionado = rp
	_actualizar_marcadores_ramales_en_cruce()
	if _marcador_ramal_seleccionado:
		if is_instance_valid(rp):
			_marcador_ramal_seleccionado.global_position = rp.global_position + Vector3(0, 0.35, 0)
			_marcador_ramal_seleccionado.visible = true
		else:
			_marcador_ramal_seleccionado.visible = false
	ramal_cruce_seleccionado_cambiado.emit(rp)

func obtener_segmentos_cruce_activo() -> Array[RoadSegment]:
	var segs: Array[RoadSegment] = []
	if is_instance_valid(ramal_cruce_seleccionado):
		for s in obtener_segmentos_de_punto(ramal_cruce_seleccionado):
			if is_instance_valid(s) and s is RoadSegment and not segs.has(s):
				segs.append(s as RoadSegment)
		return segs
	if is_instance_valid(punto_carretera_seleccionado):
		for s in obtener_segmentos_de_punto(punto_carretera_seleccionado):
			if is_instance_valid(s) and s is RoadSegment and not segs.has(s):
				segs.append(s as RoadSegment)
		return segs
	if is_instance_valid(cruce_seleccionado):
		for rp in cruce_seleccionado.edge_points:
			if not is_instance_valid(rp):
				continue
			for s in obtener_segmentos_de_punto(rp):
				if is_instance_valid(s) and s is RoadSegment and not segs.has(s):
					segs.append(s as RoadSegment)
	return segs

func aplicar_cebra_en_cruce(activar: bool = true) -> int:
	var puntos: Array[RoadPoint] = []
	if is_instance_valid(ramal_cruce_seleccionado):
		puntos.append(ramal_cruce_seleccionado)
	elif is_instance_valid(punto_carretera_seleccionado):
		puntos.append(punto_carretera_seleccionado)
	elif is_instance_valid(cruce_seleccionado):
		for rp in cruce_seleccionado.edge_points:
			if is_instance_valid(rp) and not puntos.has(rp):
				puntos.append(rp)

	if puntos.is_empty():
		return 0

	var mat_blanca := StandardMaterial3D.new()
	mat_blanca.albedo_color = Color(0.95, 0.96, 0.98)
	mat_blanca.roughness = 0.80

	var modificados := 0
	for rp in puntos:
		var old_c := rp.get_node_or_null("CebraPeatonal")
		if is_instance_valid(old_c):
			rp.remove_child(old_c)
			old_c.queue_free()

		if not activar:
			if rp.has_meta("tiene_cebra"):
				rp.remove_meta("tiene_cebra")
				modificados += 1
			continue

		var n_prior: Node = rp.get_node_or_null(rp.prior_pt_init) if not rp.prior_pt_init.is_empty() else null
		var n_next: Node = rp.get_node_or_null(rp.next_pt_init) if not rp.next_pt_init.is_empty() else null
		var dir_z: float = 0.0
		if is_instance_valid(n_prior) and n_prior.has_method("is_road_intersection"):
			dir_z = -1.0
		elif is_instance_valid(n_next) and n_next.has_method("is_road_intersection"):
			dir_z = 1.0
		if dir_z == 0.0:
			continue

		rp.set_meta("tiene_cebra", true)
		var stopsize: float = 3.2 * rp.lane_width / RoadPoint.DEFAULT_LANE_WIDTH
		var lanes_tot_width: float = rp.lane_width * float(rp.traffic_dir.size())
		var align_off: float = 0.0
		if rp.alignment == RoadPoint.Alignment.DIVIDER:
			align_off = (rp.get_rev_lane_count() - rp.traffic_dir.size() / 2.0) * rp.lane_width

		var cont := Node3D.new()
		cont.name = "CebraPeatonal"
		cont.position = Vector3(-align_off, 0.024, dir_z * (stopsize * 0.5))
		rp.add_child(cont)

		var bm_franja := BoxMesh.new()
		bm_franja.size = Vector3(0.46, 0.012, 2.3)
		var num_franjas := maxi(4, int(floor(lanes_tot_width / 1.1)))
		for i in range(num_franjas):
			var x_off := -lanes_tot_width * 0.40 + (float(i) / maxf(1.0, float(num_franjas - 1))) * (lanes_tot_width * 0.80)
			var mi := MeshInstance3D.new()
			mi.mesh = bm_franja
			mi.position = Vector3(x_off, 0.0, 0.0)
			mi.material_override = mat_blanca
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cont.add_child(mi)
		modificados += 1

	if modificados > 0 and road_container:
		road_container.rebuild_segments(false)
		carretera_actualizada.emit()
	return modificados

func obtener_tramos_para_minimapa() -> Array[Dictionary]:
	var tramos: Array[Dictionary] = []
	if not road_container or not is_instance_valid(road_container):
		return tramos
	for seg in road_container.get_segments():
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var clen: float = seg.curve.get_baked_length()
		if clen < 0.5:
			continue
		var pts := PackedVector2Array()
		var pasos := clampi(int(ceilf(clen / 18.0)), 2, 16)
		for i in range(pasos + 1):
			var d: float = (float(i) / float(pasos)) * clen
			var p_loc: Vector3 = seg.curve.sample_baked(d)
			var p_w: Vector3 = seg.to_global(p_loc) if seg.is_inside_tree() else (seg.position + p_loc)
			pts.append(Vector2(p_w.x, p_w.z))
		var ancho: float = 8.0
		if is_instance_valid(seg.start_point):
			ancho = _obtener_ancho_via_punto(seg.start_point)
		tramos.append({"tipo": "tramo", "pts": pts, "ancho": ancho})
	for obj_i in road_container.get_intersections():
		var inter := obj_i as RoadIntersection
		if not is_instance_valid(inter):
			continue
		var p_inter := Vector2(inter.global_position.x, inter.global_position.z)
		var ancho_max: float = 8.0
		for rp in inter.edge_points:
			if not is_instance_valid(rp):
				continue
			var p_rp := Vector2(rp.global_position.x, rp.global_position.z)
			var w_rp := _obtener_ancho_via_punto(rp)
			ancho_max = maxf(ancho_max, w_rp)
			var pts_brazo := PackedVector2Array([p_inter, p_rp])
			tramos.append({"tipo": "tramo", "pts": pts_brazo, "ancho": w_rp})
		tramos.append({"tipo": "cruce", "pos": p_inter, "pts": PackedVector2Array(), "ancho": ancho_max})
	return tramos

func deseleccionar_ramal_cruce() -> void:
	ramal_cruce_seleccionado = null
	_actualizar_marcadores_ramales_en_cruce()
	if _marcador_ramal_seleccionado:
		_marcador_ramal_seleccionado.visible = false
	ramal_cruce_seleccionado_cambiado.emit(null)

func seleccionar_ramal_por_indice(indice: int) -> void:
	if not is_instance_valid(cruce_seleccionado):
		deseleccionar_ramal_cruce()
		return
	if indice < 0 or indice >= cruce_seleccionado.edge_points.size():
		deseleccionar_ramal_cruce()
	else:
		seleccionar_ramal_cruce(cruce_seleccionado.edge_points[indice])

func buscar_ramal_cruce_cercano(pos_mundo: Vector3, radio_max: float = 6.0) -> RoadPoint:
	if not is_instance_valid(cruce_seleccionado):
		return null
	var mejor_rp: RoadPoint = null
	var menor_dist: float = radio_max
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		var dist = rp.global_position.distance_to(pos_mundo)
		if dist < menor_dist:
			menor_dist = dist
			mejor_rp = rp
	return mejor_rp

func _obtener_etiqueta_cardinal(centro: Vector3, pos_ramal: Vector3) -> String:
	var delta = pos_ramal - centro
	delta.y = 0.0
	var ang_deg = rad_to_deg(atan2(delta.x, -delta.z)) # 0° es -Z (Norte), 90° es +X (Este)
	ang_deg = fposmod(ang_deg, 360.0)
	if ang_deg >= 315.0 or ang_deg < 45.0:
		return "Norte"
	elif ang_deg >= 45.0 and ang_deg < 135.0:
		return "Este"
	elif ang_deg >= 135.0 and ang_deg < 225.0:
		return "Sur"
	else:
		return "Oeste"

func _obtener_tipo_via_de_punto(rp: RoadPoint) -> TipoVia:
	if not is_instance_valid(rp):
		return TipoVia.CALLE_2_VIAS
	if rp.has_meta("tipo_via"):
		var tv := int(rp.get_meta("tipo_via", 0))
		if tv >= 0 and tv <= int(TipoVia.CALLE_3_VIAS):
			return tv as TipoVia
	if bool(rp.get_meta("es_trocha", false)):
		return TipoVia.TROCHA
	if rp.traffic_dir.size() >= 8:
		return TipoVia.DOBLE_CALZADA_8C
	elif rp.traffic_dir.size() >= 6:
		return TipoVia.AUTOPISTA_6_VIAS
	elif rp.traffic_dir.size() >= 4:
		return TipoVia.AVENIDA_4_VIAS
	elif rp.traffic_dir.size() == 3:
		return TipoVia.CALLE_3_VIAS
	elif rp.traffic_dir.size() == 1:
		return TipoVia.CALLE_1_CARRIL
	else:
		return TipoVia.CALLE_2_VIAS

func obtener_datos_ramales_cruce() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not is_instance_valid(cruce_seleccionado):
		return lista
	var centro = cruce_seleccionado.global_position
	for i in range(cruce_seleccionado.edge_points.size()):
		var rp = cruce_seleccionado.edge_points[i]
		if not is_instance_valid(rp):
			continue
		var etiqueta = _obtener_etiqueta_cardinal(centro, rp.global_position)
		var tipo = _obtener_tipo_via_de_punto(rp)
		var num_carriles = rp.traffic_dir.size()
		var prioridad = RedTraficoEditorSc.obtener_prioridad_brazo(cruce_seleccionado, rp)
		lista.append({
			"indice": i,
			"nodo": rp,
			"etiqueta": etiqueta,
			"nombre": rp.name,
			"tipo_via": tipo,
			"num_carriles": num_carriles,
			"prioridad": prioridad,
			"seleccionado": (rp == ramal_cruce_seleccionado)
		})
	return lista

func _calcular_radio_cruce(inter: RoadIntersection) -> float:
	if not is_instance_valid(inter) or inter.edge_points.is_empty():
		return 11.0
	var sum_dist: float = 0.0
	var count: int = 0
	for rp in inter.edge_points:
		if is_instance_valid(rp):
			var d = (rp.global_position - inter.global_position)
			d.y = 0.0
			sum_dist += d.length()
			count += 1
	if count > 0:
		return sum_dist / float(count)
	return 11.0

func _obtener_tipo_via_de_puntos(puntos: Array[RoadPoint]) -> TipoVia:
	for rp in puntos:
		if is_instance_valid(rp):
			return _obtener_tipo_via_de_punto(rp)
	return TipoVia.CALLE_2_VIAS

func obtener_datos_cruce_seleccionado() -> Dictionary:
	if not is_instance_valid(cruce_seleccionado):
		return {}
	var topo := RedTraficoEditorSc.calcular_topologia_interseccion(cruce_seleccionado)
	return {
		"nombre": cruce_seleccionado.name,
		"posicion": cruce_seleccionado.global_position,
		"rotacion": cruce_seleccionado.rotation_degrees.y,
		"radio": _calcular_radio_cruce(cruce_seleccionado),
		"num_brazos": cruce_seleccionado.edge_points.size(),
		"tipo_via": _obtener_tipo_via_de_puntos(cruce_seleccionado.edge_points),
		"flatten_terrain": cruce_seleccionado.flatten_terrain,
		"control_trafico": str(cruce_seleccionado.get_meta("control_trafico", "semaforo")),
		"modo_edicion": modo_edicion_cruce,
		"carril_activo": carril_conector_seleccionado,
		"num_entradas": (topo["entradas"] as Array).size(),
		"topologia": topo,
	}

func establecer_control_cruce_seleccionado(modo: String) -> void:
	if is_instance_valid(cruce_seleccionado):
		var norm := "prioridad" if modo == "libre" else modo
		cruce_seleccionado.set_meta("control_trafico", modo)
		var mapa_p: Dictionary = {}
		for rp in cruce_seleccionado.edge_points:
			if is_instance_valid(rp):
				mapa_p[rp.name] = norm
		cruce_seleccionado.set_meta("prioridad_ramales", mapa_p)
		_actualizar_overlay_herramientas_cruce()
		herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())

func establecer_modo_edicion_cruce(modo: String) -> void:
	if not (modo in ["general", "conectores", "prioridad"]):
		modo = "general"
	modo_edicion_cruce = modo
	if modo != "conectores":
		carril_conector_seleccionado = ""
	if _marcador_cruce_seleccionado and is_instance_valid(cruce_seleccionado):
		_marcador_cruce_seleccionado.visible = (modo == "general")
	_actualizar_overlay_herramientas_cruce()
	if is_instance_valid(cruce_seleccionado):
		herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())

func establecer_prioridad_ramal(rp: RoadPoint, prioridad: String) -> void:
	if not is_instance_valid(cruce_seleccionado) or not is_instance_valid(rp):
		return
	var mapa: Dictionary = (cruce_seleccionado.get_meta("prioridad_ramales", {}) as Dictionary).duplicate()
	mapa[rp.name] = prioridad
	cruce_seleccionado.set_meta("prioridad_ramales", mapa)
	_actualizar_overlay_herramientas_cruce()
	herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())

func ciclar_prioridad_ramal(rp: RoadPoint) -> String:
	if not is_instance_valid(cruce_seleccionado) or not is_instance_valid(rp):
		return ""
	var orden := ["prioridad", "ceda", "pare", "semaforo"]
	var act := RedTraficoEditorSc.obtener_prioridad_brazo(cruce_seleccionado, rp)
	var idx := orden.find(act)
	var sig: String = orden[(idx + 1) % orden.size()] if idx >= 0 else "ceda"
	establecer_prioridad_ramal(rp, sig)
	return sig

func aplicar_preset_prioridad_cruce(preset: String) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var edges := cruce_seleccionado.edge_points
	if preset == "ceda_secundaria":
		# Vía principal (pareja más alineada en 180°) con PRIORIDAD; demás ramales con CEDA EL PASO
		var mapa: Dictionary = {}
		var best_a := -1
		var best_b := -1
		var best_dot := -1.0
		for i in range(edges.size()):
			var ri := edges[i]
			if not is_instance_valid(ri):
				continue
			var di := RedTraficoEditorSc._dir_hacia_cruce(ri, cruce_seleccionado)
			di.y = 0.0
			for j in range(i + 1, edges.size()):
				var rj := edges[j]
				if not is_instance_valid(rj):
					continue
				var dj := RedTraficoEditorSc._dir_hacia_cruce(rj, cruce_seleccionado)
				dj.y = 0.0
				var align := -di.normalized().dot(dj.normalized())
				if align > best_dot:
					best_dot = align
					best_a = i
					best_b = j
		for k in range(edges.size()):
			var rk := edges[k]
			if not is_instance_valid(rk):
				continue
			mapa[rk.name] = "prioridad" if (k == best_a or k == best_b) else "ceda"
		cruce_seleccionado.set_meta("prioridad_ramales", mapa)
		cruce_seleccionado.set_meta("control_trafico", "ceda")
		_actualizar_overlay_herramientas_cruce()
		herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())
	else:
		establecer_control_cruce_seleccionado(preset)

func alternar_conexion_carril_cruce(src_key: String, dst_key: String) -> bool:
	if not is_instance_valid(cruce_seleccionado) or src_key.is_empty() or dst_key.is_empty():
		return false
	var topo := RedTraficoEditorSc.calcular_topologia_interseccion(cruce_seleccionado)
	var conexiones: Dictionary = topo["conexiones"]
	var actuales: Array = (conexiones.get(src_key, []) as Array).duplicate()
	var mapa_custom: Dictionary = (cruce_seleccionado.get_meta("conexiones_carriles", {}) as Dictionary).duplicate()
	var activada := false
	if actuales.has(dst_key):
		actuales.erase(dst_key)
		activada = false
	else:
		actuales.append(dst_key)
		activada = true
	mapa_custom[src_key] = actuales
	cruce_seleccionado.set_meta("conexiones_carriles", mapa_custom)
	_actualizar_overlay_herramientas_cruce()
	herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())
	return activada

func aplicar_preset_conectores_cruce(preset: String) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var topo := RedTraficoEditorSc.calcular_topologia_interseccion(cruce_seleccionado)
	var entradas: Array = topo["entradas"]
	var conexiones: Dictionary = topo["conexiones"]
	var mapa_custom: Dictionary = (cruce_seleccionado.get_meta("conexiones_carriles", {}) as Dictionary).duplicate()

	match preset:
		"restablecer":
			cruce_seleccionado.set_meta("conexiones_carriles", {})
		"quitar_todas":
			if not carril_conector_seleccionado.is_empty():
				mapa_custom[carril_conector_seleccionado] = []
				cruce_seleccionado.set_meta("conexiones_carriles", mapa_custom)
			else:
				for ent_raw in entradas:
					var ent: Dictionary = ent_raw
					mapa_custom[str(ent["key"])] = []
				cruce_seleccionado.set_meta("conexiones_carriles", mapa_custom)
		"mantener_carril":
			for ent_raw in entradas:
				var ent: Dictionary = ent_raw
				var sk := str(ent["key"])
				if not carril_conector_seleccionado.is_empty() and sk != carril_conector_seleccionado:
					continue
				mapa_custom[sk] = (ent["stay_targets"] as Array).duplicate()
			cruce_seleccionado.set_meta("conexiones_carriles", mapa_custom)
		"permitir_giros_u":
			# Alterna si los carriles elegibles (o el seleccionado) tienen retorno en U habilitado
			var elegibles: Array[Dictionary] = []
			for ent_raw in entradas:
				var ent: Dictionary = ent_raw
				var sk := str(ent["key"])
				if not carril_conector_seleccionado.is_empty() and sk != carril_conector_seleccionado:
					continue
				var ut := str(ent.get("uturn_target", ""))
				if not ut.is_empty():
					elegibles.append(ent)
			var todos_con_u := not elegibles.is_empty()
			for ent in elegibles:
				var cur: Array = conexiones.get(str(ent["key"]), [])
				if not cur.has(str(ent["uturn_target"])):
					todos_con_u = false
					break
			for ent in elegibles:
				var sk := str(ent["key"])
				var ut := str(ent["uturn_target"])
				var cur: Array = (conexiones.get(sk, []) as Array).duplicate()
				if todos_con_u:
					cur.erase(ut)
				elif not cur.has(ut):
					cur.append(ut)
				mapa_custom[sk] = cur
			cruce_seleccionado.set_meta("conexiones_carriles", mapa_custom)

	_actualizar_overlay_herramientas_cruce()
	herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())

func procesar_clic_herramienta_cruce(pos_mundo: Vector3) -> Dictionary:
	var res := {"consumido": false, "mensaje": "", "cambio": false}
	if not is_instance_valid(cruce_seleccionado) or modo_edicion_cruce == "general":
		return res

	if modo_edicion_cruce == "prioridad":
		var mejor_p: Dictionary = {}
		var mejor_d := 5.2
		for item in _nodos_hit_prioridad:
			var p: Vector3 = item["pos"]
			var d := Vector2(pos_mundo.x - p.x, pos_mundo.z - p.z).length()
			if d < mejor_d:
				mejor_d = d
				mejor_p = item
		if not mejor_p.is_empty():
			var edge := mejor_p["edge"] as RoadPoint
			var nueva := ciclar_prioridad_ramal(edge)
			var etq := _obtener_etiqueta_cardinal(cruce_seleccionado.global_position, edge.global_position)
			var txt := str({"prioridad": "PRIORIDAD", "ceda": "CEDA EL PASO", "pare": "PARE", "semaforo": "SEMÁFORO"}.get(nueva, nueva.to_upper()))
			res["consumido"] = true
			res["cambio"] = true
			res["mensaje"] = "Ramal %s: %s" % [etq, txt]
		return res

	if modo_edicion_cruce == "conectores":
		var mejor_c: Dictionary = {}
		var mejor_dc := 2.7
		for item in _nodos_hit_conectores:
			var p: Vector3 = item["pos"]
			var d := Vector2(pos_mundo.x - p.x, pos_mundo.z - p.z).length()
			# Ligera preferencia hacia nodos de salida si ya hay una entrada activa
			var peso := d - (0.35 if (not carril_conector_seleccionado.is_empty() and str(item["tipo"]) == "salida") else 0.0)
			if d < 2.7 and peso < mejor_dc:
				mejor_dc = peso
				mejor_c = item
		if mejor_c.is_empty():
			return res
		var tipo_n := str(mejor_c["tipo"])
		var k_n := str(mejor_c["key"])
		if tipo_n == "entrada":
			if carril_conector_seleccionado == k_n:
				carril_conector_seleccionado = ""
				res["mensaje"] = "Deseleccionado carril de entrada."
			else:
				carril_conector_seleccionado = k_n
				res["mensaje"] = "Carril origen seleccionado. Toca los destinos azules/violetas para conectar."
			_actualizar_overlay_herramientas_cruce()
			herramientas_cruce_actualizadas.emit(obtener_datos_cruce_seleccionado())
			res["consumido"] = true
			return res
		elif tipo_n == "salida" and not carril_conector_seleccionado.is_empty():
			var on := alternar_conexion_carril_cruce(carril_conector_seleccionado, k_n)
			res["consumido"] = true
			res["cambio"] = true
			res["mensaje"] = "Conexión activada." if on else "Conexión eliminada."
			return res

	return res

func _limpiar_overlay_herramientas_cruce() -> void:
	_nodos_hit_conectores.clear()
	_nodos_hit_prioridad.clear()
	if not _nodo_overlay_herramientas_cruce:
		return
	_nodo_overlay_herramientas_cruce.visible = false
	for c in _nodo_overlay_herramientas_cruce.get_children():
		_nodo_overlay_herramientas_cruce.remove_child(c)
		c.queue_free()

func _actualizar_overlay_herramientas_cruce() -> void:
	_limpiar_overlay_herramientas_cruce()
	if not is_instance_valid(cruce_seleccionado) or not _nodo_overlay_herramientas_cruce:
		return
	if modo_edicion_cruce == "general":
		return
	_nodo_overlay_herramientas_cruce.visible = true
	if modo_edicion_cruce == "conectores":
		_dibujar_overlay_conectores_cruce()
	elif modo_edicion_cruce == "prioridad":
		_dibujar_overlay_prioridad_cruce()

func _crear_disco_conector(pos: Vector3, radio: float, col: Color, alto_y: float = 0.24) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radio
	cyl.bottom_radius = radio
	cyl.height = 0.08
	cyl.radial_segments = 24
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	_nodo_overlay_herramientas_cruce.add_child(m)
	m.global_position = pos + Vector3(0.0, alto_y, 0.0)
	return m

func _agregar_cinta_curva_cruce(im: ImmediateMesh, pts: PackedVector3Array, ancho: float, alto_y: float) -> void:
	if pts.size() < 2:
		return
	var mitad := ancho * 0.5
	for idx in range(pts.size() - 1):
		var a := pts[idx] + Vector3(0.0, alto_y, 0.0)
		var b := pts[idx + 1] + Vector3(0.0, alto_y, 0.0)
		var d := b - a
		d.y = 0.0
		if d.length_squared() < 0.0001:
			continue
		var lat := Vector3.UP.cross(d.normalized()).normalized() * mitad
		var a_l := a - lat
		var a_r := a + lat
		var b_l := b - lat
		var b_r := b + lat
		im.surface_add_vertex(a_l)
		im.surface_add_vertex(a_r)
		im.surface_add_vertex(b_r)
		im.surface_add_vertex(a_l)
		im.surface_add_vertex(b_r)
		im.surface_add_vertex(b_l)

func _dibujar_overlay_conectores_cruce() -> void:
	var topo := RedTraficoEditorSc.calcular_topologia_interseccion(cruce_seleccionado)
	var entradas: Array = topo["entradas"]
	var salidas: Dictionary = topo["salidas"]
	var salidas_lista: Array = topo["salidas_lista"]
	var conexiones: Dictionary = topo["conexiones"]
	var hay_sel := not carril_conector_seleccionado.is_empty()

	# 1. Cintas Bézier de conexiones activas (brillantes para origen seleccionado, tenues para el resto)
	var im_act := ImmediateMesh.new()
	var im_dim := ImmediateMesh.new()
	var tiene_act := false
	var tiene_dim := false

	for ent_raw in entradas:
		var ent: Dictionary = ent_raw
		var sk := str(ent["key"])
		var es_sel := (sk == carril_conector_seleccionado)
		for dk_raw in conexiones.get(sk, []):
			var dk := str(dk_raw)
			if not salidas.has(dk):
				continue
			var sal: Dictionary = salidas[dk]
			var pts := RedTraficoEditorSc.calcular_puntos_arco_cruce(
				ent["pos"], ent["dir"], sal["pos"], sal["dir"],
				float(ent["lane_width"]), float(sal["lane_width"]), true
			)
			if pts.size() < 2:
				continue
			if es_sel or not hay_sel:
				if not tiene_act:
					im_act.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					tiene_act = true
				_agregar_cinta_curva_cruce(im_act, pts, 0.42 if es_sel else 0.30, 0.16 if es_sel else 0.13)
			else:
				if not tiene_dim:
					im_dim.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					tiene_dim = true
				_agregar_cinta_curva_cruce(im_dim, pts, 0.24, 0.11)
	if tiene_act:
		im_act.surface_end()
	if tiene_dim:
		im_dim.surface_end()

	if tiene_act:
		var m_act := MeshInstance3D.new()
		m_act.mesh = im_act
		var mat_act := StandardMaterial3D.new()
		mat_act.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_act.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_act.albedo_color = Color(0.18, 0.92, 0.62, 0.95) if hay_sel else Color(0.24, 0.86, 0.68, 0.85)
		mat_act.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_act.material_override = mat_act
		_nodo_overlay_herramientas_cruce.add_child(m_act)

	if tiene_dim:
		var m_dim := MeshInstance3D.new()
		m_dim.mesh = im_dim
		var mat_dim := StandardMaterial3D.new()
		mat_dim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_dim.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_dim.albedo_color = Color(0.58, 0.46, 0.92, 0.32)
		mat_dim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_dim.material_override = mat_dim
		_nodo_overlay_herramientas_cruce.add_child(m_dim)

	# 2. Discos de nodos de entrada y salida para tocar con ratón o dedo
	var act_targets: Array = conexiones.get(carril_conector_seleccionado, []) if hay_sel else []
	for ent_raw in entradas:
		var ent: Dictionary = ent_raw
		var sk := str(ent["key"])
		var es_sel := (sk == carril_conector_seleccionado)
		var col := Color(0.18, 0.95, 1.0, 0.98) if es_sel else (Color(0.22, 0.88, 0.56, 0.94) if not hay_sel else Color(0.22, 0.65, 0.45, 0.48))
		_crear_disco_conector(ent["pos"], 1.05 if es_sel else 0.86, col, 0.25 if es_sel else 0.20)
		_nodos_hit_conectores.append({"tipo": "entrada", "key": sk, "pos": ent["pos"]})

	for sal_raw in salidas_lista:
		var sal: Dictionary = sal_raw
		var dk := str(sal["key"])
		var conectado := act_targets.has(dk)
		var col_s := Color(0.18, 0.95, 0.55, 0.96) if conectado else (Color(0.62, 0.46, 0.96, 0.92) if hay_sel else Color(0.55, 0.45, 0.88, 0.65))
		_crear_disco_conector(sal["pos"], 0.95 if conectado else 0.78, col_s, 0.22)
		_nodos_hit_conectores.append({"tipo": "salida", "key": dk, "pos": sal["pos"]})

func _dibujar_overlay_prioridad_cruce() -> void:
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		var dir_in := RedTraficoEditorSc._dir_hacia_cruce(rp, cruce_seleccionado)
		dir_in.y = 0.0
		dir_in = dir_in.normalized() if dir_in.length_squared() > 0.001 else Vector3.FORWARD
		var facing := RedTraficoEditorSc._obtener_facing_borde(rp, cruce_seleccionado)
		if facing == -1:
			continue
		var dir_ent := RoadPoint.LaneDir.REVERSE if facing == 1 else RoadPoint.LaneDir.FORWARD
		var ent_lanes := RedTraficoEditorSc._carriles_direccionales(rp, dir_ent)
		var pos_badge: Vector3
		if not ent_lanes.is_empty():
			var mid_l: Dictionary = ent_lanes[int(ent_lanes.size() / 2)]
			pos_badge = RedTraficoEditorSc._pos_parada_carril(rp, cruce_seleccionado, int(mid_l["index"])) - dir_in * 4.2
		else:
			pos_badge = rp.global_position - dir_in * 3.5

		var prio := RedTraficoEditorSc.obtener_prioridad_brazo(cruce_seleccionado, rp)
		_nodos_hit_prioridad.append({"edge": rp, "pos": pos_badge})

		# Soporte 3D plano + etiqueta legible en vista aérea/isométrica (estilo Highways & Co.)
		var nodo := Node3D.new()
		_nodo_overlay_herramientas_cruce.add_child(nodo)
		nodo.global_position = pos_badge + Vector3(0.0, 0.35, 0.0)

		var badge := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.height = 0.14
		var texto_badge := "PRIO"
		var col_borde := Color(0.88, 0.68, 0.22, 0.96)
		var col_fondo := Color(0.08, 0.12, 0.10, 0.95)
		match prio:
			"ceda":
				cyl.radial_segments = 3
				cyl.top_radius = 2.05
				cyl.bottom_radius = 2.05
				texto_badge = "CEDA"
				col_borde = Color(0.86, 0.18, 0.18, 0.98)
				col_fondo = Color(0.96, 0.96, 0.98, 0.96)
			"pare":
				cyl.radial_segments = 8
				cyl.top_radius = 1.85
				cyl.bottom_radius = 1.85
				texto_badge = "PARE"
				col_borde = Color(0.95, 0.95, 0.95, 0.98)
				col_fondo = Color(0.82, 0.12, 0.14, 0.98)
			"semaforo":
				cyl.radial_segments = 24
				cyl.top_radius = 1.75
				cyl.bottom_radius = 1.75
				texto_badge = "SEM"
				col_borde = Color(0.20, 0.85, 0.45, 0.98)
				col_fondo = Color(0.10, 0.12, 0.15, 0.96)
			_:
				cyl.radial_segments = 4
				cyl.top_radius = 1.85
				cyl.bottom_radius = 1.85
				texto_badge = "PRIO"
				col_borde = Color(0.24, 0.88, 0.56, 0.98)
				col_fondo = Color(0.95, 0.78, 0.24, 0.98)

		badge.mesh = cyl
		var mat_b := StandardMaterial3D.new()
		mat_b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_b.albedo_color = col_borde
		mat_b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		badge.material_override = mat_b
		# Orientar vértice del triángulo hacia el cruce en CEDA
		if prio == "ceda":
			var ang_b := atan2(dir_in.x, dir_in.z)
			badge.rotation.y = ang_b
		nodo.add_child(badge)

		var inner := MeshInstance3D.new()
		var cyl_in := CylinderMesh.new()
		cyl_in.radial_segments = cyl.radial_segments
		cyl_in.top_radius = cyl.top_radius * 0.72
		cyl_in.bottom_radius = cyl.bottom_radius * 0.72
		cyl_in.height = 0.17
		inner.mesh = cyl_in
		var mat_in := StandardMaterial3D.new()
		mat_in.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_in.albedo_color = col_fondo
		mat_in.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		inner.material_override = mat_in
		if prio == "ceda":
			inner.rotation.y = badge.rotation.y
		nodo.add_child(inner)

		var lbl := Label3D.new()
		lbl.text = texto_badge
		lbl.font_size = 64
		lbl.pixel_size = 0.028
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.modulate = Color(0.10, 0.10, 0.12) if (prio == "ceda" or prio == "prioridad" or prio == "libre") else Color(0.98, 0.98, 0.98)
		lbl.outline_size = 8
		lbl.outline_modulate = Color(0.05, 0.05, 0.07) if lbl.modulate.r > 0.5 else Color(0.98, 0.98, 0.98)
		lbl.position = Vector3(0.0, 1.35, 0.0)
		nodo.add_child(lbl)

func _aplicar_snap_angulo(origen: Vector3, destino: Vector3) -> Vector3:
	var dv := Vector2(destino.x - origen.x, destino.z - origen.z)
	var dist := dv.length()
	if dist < 2.0:
		return destino
	var ang := atan2(dv.y, dv.x)
	var paso := PI * 0.25 # 45 grados
	var ang_snap := roundf(ang / paso) * paso
	if absf(wrapf(ang - ang_snap, -PI, PI)) <= deg_to_rad(6.5):
		angulo_trazo_actual = wrapf(rad_to_deg(ang_snap), 0.0, 360.0)
		var nuevo := Vector3(origen.x + cos(ang_snap) * dist, destino.y, origen.z + sin(ang_snap) * dist)
		if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
			nuevo.y = float(controlador_terreno.obtener_altura(nuevo)) + elevacion_sobre_terreno + 0.05
		return nuevo
	angulo_trazo_actual = wrapf(rad_to_deg(ang), 0.0, 360.0)
	return destino

func obtener_posicion_trazo_snapped(pos_mundo: Vector3) -> Vector3:
	if (preview_fija_activa or _angulo_snap_activo_actual) and _pos_cursor_snapped != Vector3.ZERO:
		return _pos_cursor_snapped
	return pos_mundo

func cambiar_elevacion_paso(delta_m: float) -> float:
	elevacion_sobre_terreno = clampf(elevacion_sobre_terreno + delta_m, -15.0, 45.0)
	return elevacion_sobre_terreno

func resetear_elevacion() -> float:
	elevacion_sobre_terreno = 0.0
	return 0.0

func mejorar_segmento_en_posicion(pos_mundo: Vector3, nuevo_tipo: int) -> bool:
	if not road_container or not is_instance_valid(road_container):
		return false
	var mejor_seg: RoadSegment = null
	var mejor_d := 12.0
	for obj in road_container.get_segments():
		var seg := obj as RoadSegment
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var loc := seg.to_local(pos_mundo) if seg.is_inside_tree() else (pos_mundo - seg.position)
		var cl := seg.curve.get_closest_point(loc)
		var w_cl := seg.to_global(cl) if seg.is_inside_tree() else (seg.position + cl)
		var d := pos_mundo.distance_to(w_cl)
		if d < mejor_d:
			mejor_d = d
			mejor_seg = seg
	if mejor_seg:
		var arr: Array[RoadSegment] = [mejor_seg]
		cambiar_tipo_via_segmentos(arr, nuevo_tipo)
		return true
	return false

func modificar_radio_cruce(nuevo_radio: float) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var radio_clamped = clampf(nuevo_radio, 8.0, 35.0)
	var centro = cruce_seleccionado.global_position
	
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		var delta = rp.global_position - centro
		delta.y = 0.0
		var dir = delta.normalized()
		if dir.length_squared() < 0.001:
			dir = Vector3.FORWARD
		var nueva_pos = centro + dir * radio_clamped
		nueva_pos = _ajustar_altura_a_terreno(nueva_pos)
		rp.global_position = nueva_pos
		
	_actualizar_orientaciones_y_curvaturas()
	cruce_seleccionado.emit_transform()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if cruce_seleccionado.flatten_terrain:
		nivelar_terreno_bajo_carreteras()
	if _marcador_cruce_seleccionado and _marcador_cruce_seleccionado.visible:
		_marcador_cruce_seleccionado.global_position = cruce_seleccionado.global_position + Vector3(0, 0.25, 0)
		var esc = (radio_clamped / 6.0)
		_marcador_cruce_seleccionado.scale = Vector3(esc, 1.0, esc)
		_actualizar_marcadores_ramales_en_cruce()
		if is_instance_valid(cruce_seleccionado._mesh):
			cruce_seleccionado._mesh.material_overlay = _mat_overlay_cruce
	if _marcador_ramal_seleccionado and _marcador_ramal_seleccionado.visible and is_instance_valid(ramal_cruce_seleccionado):
		_marcador_ramal_seleccionado.global_position = ramal_cruce_seleccionado.global_position + Vector3(0, 0.35, 0)
	carretera_actualizada.emit()

func rotar_cruce_seleccionado(nuevo_angulo_grados: float) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var ang_actual = cruce_seleccionado.rotation_degrees.y
	var delta_deg = nuevo_angulo_grados - ang_actual
	rotar_cruce_seleccionado_delta(delta_deg)

func rotar_cruce_seleccionado_delta(delta_deg: float) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var centro = cruce_seleccionado.global_position
	var delta_rad = deg_to_rad(delta_deg)
	
	cruce_seleccionado.rotation_degrees.y = fposmod(cruce_seleccionado.rotation_degrees.y + delta_deg, 360.0)
	
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		var offset = rp.global_position - centro
		offset.y = 0.0
		var dist = offset.length()
		var nuevo_offset = offset.rotated(Vector3.UP, delta_rad)
		var nueva_pos = centro + nuevo_offset
		nueva_pos = _ajustar_altura_a_terreno(nueva_pos)
		rp.global_position = nueva_pos
		var dir_out = nuevo_offset.normalized()
		if dir_out.length_squared() > 0.001:
			var fwd = dir_out.normalized()
			var up_ref = Vector3.UP
			if absf(fwd.dot(up_ref)) > 0.96:
				up_ref = Vector3.FORWARD
			rp.global_transform.basis = Basis.looking_at(-fwd, up_ref)
			
	_actualizar_orientaciones_y_curvaturas()
	cruce_seleccionado.emit_transform()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if cruce_seleccionado.flatten_terrain:
		nivelar_terreno_bajo_carreteras()
	if _marcador_cruce_seleccionado and _marcador_cruce_seleccionado.visible:
		_actualizar_marcadores_ramales_en_cruce()
		if is_instance_valid(cruce_seleccionado._mesh):
			cruce_seleccionado._mesh.material_overlay = _mat_overlay_cruce
	if _marcador_ramal_seleccionado and _marcador_ramal_seleccionado.visible and is_instance_valid(ramal_cruce_seleccionado):
		_marcador_ramal_seleccionado.global_position = ramal_cruce_seleccionado.global_position + Vector3(0, 0.35, 0)
	carretera_actualizada.emit()

func cambiar_tipo_via_cruce(tipo: TipoVia) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	for rp in cruce_seleccionado.edge_points:
		if not is_instance_valid(rp):
			continue
		_aplicar_tipo_via_a_punto(rp, tipo)
				
	_actualizar_orientaciones_y_curvaturas()
	cruce_seleccionado.emit_transform()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if cruce_seleccionado.flatten_terrain:
		nivelar_terreno_bajo_carreteras()
	if _marcador_cruce_seleccionado and _marcador_cruce_seleccionado.visible:
		_actualizar_marcadores_ramales_en_cruce()
		if is_instance_valid(cruce_seleccionado._mesh):
			cruce_seleccionado._mesh.material_overlay = _mat_overlay_cruce
	carretera_actualizada.emit()

func cambiar_tipo_via_ramal(rp: RoadPoint, tipo: TipoVia) -> void:
	if not is_instance_valid(rp) or not is_instance_valid(cruce_seleccionado):
		return
	_aplicar_tipo_via_a_punto(rp, tipo)
	_actualizar_orientaciones_y_curvaturas()
	cruce_seleccionado.emit_transform()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if cruce_seleccionado.flatten_terrain:
		nivelar_terreno_bajo_carreteras()
	if _marcador_cruce_seleccionado and _marcador_cruce_seleccionado.visible:
		_actualizar_marcadores_ramales_en_cruce()
		if is_instance_valid(cruce_seleccionado._mesh):
			cruce_seleccionado._mesh.material_overlay = _mat_overlay_cruce
	carretera_actualizada.emit()

func cambiar_tipo_via_ramal_seleccionado_o_todos(tipo: TipoVia) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	if is_instance_valid(ramal_cruce_seleccionado):
		cambiar_tipo_via_ramal(ramal_cruce_seleccionado, tipo)
	else:
		cambiar_tipo_via_cruce(tipo)

func cambiar_configuracion_brazos_cruce(num_brazos: int) -> void:
	if not is_instance_valid(cruce_seleccionado) or not road_container:
		return
	var actual = cruce_seleccionado.edge_points.size()
	if actual == num_brazos:
		return
		
	var radio = _calcular_radio_cruce(cruce_seleccionado)
	var rot_rad = deg_to_rad(cruce_seleccionado.rotation_degrees.y)
	var dir_sur_norm = Vector3(0, 0, 1).rotated(Vector3.UP, rot_rad)
	
	if num_brazos == 4 and actual < 4:
		# Añadir brazo hacia el Sur (180°)
		var offset_sur = dir_sur_norm * radio
		var p_pos = _ajustar_altura_a_terreno(cruce_seleccionado.global_position + offset_sur)
		var rp := RoadPoint.new()
		rp.name = "%s_P%d" % [cruce_seleccionado.name, cruce_seleccionado.edge_points.size() + 1]
		road_container.add_child(rp)
		rp.container = road_container
		rp.global_position = p_pos
		var dir_out = offset_sur.normalized()
		if dir_out.length_squared() > 0.001:
			var fwd = dir_out.normalized()
			var up_ref = Vector3.UP
			if absf(fwd.dot(up_ref)) > 0.96:
				up_ref = Vector3.FORWARD
			rp.global_transform.basis = Basis.looking_at(-fwd, up_ref)
		var tipo_actual = _obtener_tipo_via_de_puntos(cruce_seleccionado.edge_points)
		_aplicar_tipo_via_a_punto(rp, tipo_actual)
		cruce_seleccionado.add_branch(rp)
		_puntos_creados.append(rp)
	elif num_brazos == 3 and actual >= 4:
		# Retirar el brazo más cercano al Sur
		var mejor_rp: RoadPoint = null
		var max_dot: float = -2.0
		var centro = cruce_seleccionado.global_position
		for rp in cruce_seleccionado.edge_points:
			if not is_instance_valid(rp):
				continue
			var d = (rp.global_position - centro)
			d.y = 0.0
			var dot = d.normalized().dot(dir_sur_norm)
			if dot > max_dot:
				max_dot = dot
				mejor_rp = rp
		if mejor_rp:
			var tiene_otra = false
			if not mejor_rp.prior_pt_init.is_empty() and mejor_rp.get_node_or_null(mejor_rp.prior_pt_init) != cruce_seleccionado:
				tiene_otra = true
			if not mejor_rp.next_pt_init.is_empty() and mejor_rp.get_node_or_null(mejor_rp.next_pt_init) != cruce_seleccionado:
				tiene_otra = true
			if not tiene_otra:
				cruce_seleccionado.remove_branch(mejor_rp)
				var idx = _puntos_creados.find(mejor_rp)
				if idx != -1:
					_puntos_creados.remove_at(idx)
				mejor_rp.queue_free()
				
	_actualizar_orientaciones_y_curvaturas()
	cruce_seleccionado.emit_transform()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	if cruce_seleccionado.flatten_terrain:
		nivelar_terreno_bajo_carreteras()
	carretera_actualizada.emit()

func cambiar_aplanar_cruce(aplanar: bool) -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	cruce_seleccionado.flatten_terrain = aplanar
	if aplanar:
		nivelar_terreno_bajo_carreteras()

func eliminar_cruce_seleccionado() -> void:
	if not is_instance_valid(cruce_seleccionado):
		return
	var inter = cruce_seleccionado
	deseleccionar_cruce()
	
	var edges = inter.edge_points.duplicate()
	for rp in edges:
		if not is_instance_valid(rp):
			continue
		inter.remove_branch(rp)
		var tiene_otra = false
		if not rp.prior_pt_init.is_empty() and rp.get_node_or_null(rp.prior_pt_init) != inter:
			tiene_otra = true
		if not rp.next_pt_init.is_empty() and rp.get_node_or_null(rp.next_pt_init) != inter:
			tiene_otra = true
			
		if not tiene_otra:
			var idx = _puntos_creados.find(rp)
			if idx != -1:
				_puntos_creados.remove_at(idx)
			rp.queue_free()
			
	inter.queue_free()
	_actualizar_orientaciones_y_curvaturas()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	carretera_actualizada.emit()

func _configurar_tipo_via(rp: RoadPoint) -> void:
	_aplicar_tipo_via_a_punto(rp, tipo_via_actual)

func _aplicar_tipo_via_a_punto(rp: RoadPoint, tipo: TipoVia, aplicar_superficie_actual: bool = true) -> void:
	rp.gutter_profile = Vector2(0.0, 0.0) # Desactiva zanja que causaba muescas triangulares negras en curvas
	rp.set_meta("tipo_via", int(tipo))
	rp.set_meta("es_trocha", tipo == TipoVia.TROCHA)
	match tipo:
		TipoVia.CALLE_1_CARRIL:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 4.0
			rp.shoulder_width_l = 0.4
			rp.shoulder_width_r = 0.4
		TipoVia.CALLE_2_VIAS:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 3.6
			rp.shoulder_width_l = 0.8
			rp.shoulder_width_r = 0.8
		TipoVia.CARRETERA_NACIONAL:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 4.0
			rp.shoulder_width_l = 2.2
			rp.shoulder_width_r = 2.2
		TipoVia.AVENIDA_4_VIAS:
			var dirs: Array[RoadPoint.LaneDir] = [
				RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE,
				RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD
			]
			rp.traffic_dir = dirs
			rp.lane_width = 3.5
			rp.shoulder_width_l = 1.2
			rp.shoulder_width_r = 1.2
		TipoVia.AUTOPISTA_6_VIAS:
			var dirs: Array[RoadPoint.LaneDir] = [
				RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE,
				RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD
			]
			rp.traffic_dir = dirs
			rp.lane_width = 3.8
			rp.shoulder_width_l = 1.8
			rp.shoulder_width_r = 1.8
		TipoVia.DOBLE_CALZADA_8C:
			var dirs: Array[RoadPoint.LaneDir] = [
				RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.REVERSE,
				RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD
			]
			rp.traffic_dir = dirs
			rp.lane_width = 3.6
			rp.shoulder_width_l = 2.2
			rp.shoulder_width_r = 2.2
		TipoVia.VIA_ADOQUINADA:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 3.3
			rp.shoulder_width_l = 0.6
			rp.shoulder_width_r = 0.6
			if not rp.has_meta("superficie_via"):
				rp.set_meta("superficie_via", 3)
			if not rp.has_meta("demarcacion_via"):
				rp.set_meta("demarcacion_via", 3)
		TipoVia.VIA_RECEBO:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 3.4
			rp.shoulder_width_l = 0.6
			rp.shoulder_width_r = 0.6
			if not rp.has_meta("superficie_via"):
				rp.set_meta("superficie_via", 4)
			if not rp.has_meta("demarcacion_via"):
				rp.set_meta("demarcacion_via", 3)
		TipoVia.CICLOVIA_PEATONAL:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 2.6
			rp.shoulder_width_l = 0.3
			rp.shoulder_width_r = 0.3
			if not rp.has_meta("superficie_via"):
				rp.set_meta("superficie_via", 5)
			if not rp.has_meta("demarcacion_via"):
				rp.set_meta("demarcacion_via", 3)
		TipoVia.TROCHA:
			var dirs: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs
			rp.lane_width = 2.8
			rp.shoulder_width_l = 0.9
			rp.shoulder_width_r = 0.9
		TipoVia.CALLE_3_VIAS:
			var dirs3: Array[RoadPoint.LaneDir] = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD, RoadPoint.LaneDir.FORWARD]
			rp.traffic_dir = dirs3
			rp.lane_width = 3.6
			rp.shoulder_width_l = 0.8
			rp.shoulder_width_r = 0.8

	# Superficie elegida en el selector lateral del editor (0 = asfalto estándar)
	if aplicar_superficie_actual and superficie_via_actual > 0:
		rp.set_meta("superficie_via", superficie_via_actual)
	if rp.auto_lanes or rp.lanes.size() != rp.traffic_dir.size():
		rp.assign_lanes()

func _asegurar_recursos_trocha() -> void:
	if not _mat_trocha_via and ResourceLoader.exists(RUTA_MATERIAL_TROCHA):
		var base_mat := load(RUTA_MATERIAL_TROCHA) as ShaderMaterial
		if base_mat:
			_mat_trocha_via = base_mat.duplicate() as ShaderMaterial
			_mat_trocha_via.set_shader_parameter("modo_via_procedural", true)
			_mat_trocha_via.set_shader_parameter("rotar_camino_90", false)
			_mat_trocha_via.set_shader_parameter("usar_coordenadas_mundo", false)
			_mat_trocha_via.set_shader_parameter("activar_huellones", true)
			_mat_trocha_via.set_shader_parameter("activar_camellon_central", true)
			_mat_trocha_via.set_shader_parameter("fuerza_labrado_llantas", 0.65)

			_mat_trocha_cruce = base_mat.duplicate() as ShaderMaterial
			_mat_trocha_cruce.set_shader_parameter("modo_via_procedural", false)
			_mat_trocha_cruce.set_shader_parameter("activar_huellones", false)
			_mat_trocha_cruce.set_shader_parameter("activar_maleza_bordes", false)
			_mat_trocha_cruce.set_shader_parameter("usar_coordenadas_mundo", true)
			_mat_trocha_cruce.set_shader_parameter("escala_uv", Vector2(0.25, 0.25))
			_mat_trocha_cruce.set_shader_parameter("escala_piedras_uv", Vector2(0.35, 0.35))

	if not _mat_trocha_talud:
		_mat_trocha_talud = StandardMaterial3D.new()
		_mat_trocha_talud.albedo_color = Color(0.38, 0.28, 0.18)
		_mat_trocha_talud.roughness = 0.94

	if not _kit_trocha_cargado:
		_kit_trocha_cargado = true
		if ResourceLoader.exists(RUTA_KIT_TROCHA_GLB):
			var escena_kit := load(RUTA_KIT_TROCHA_GLB) as PackedScene
			if escena_kit:
				var inst := escena_kit.instantiate()
				for nombre_nodo in ["Poste_Cerca_Rural", "Roca_Orilla_Trocha", "Alcantarilla_Rustica"]:
					var n := inst.find_child(nombre_nodo, true, false) as MeshInstance3D
					if n and n.mesh:
						var mat_p: Material = n.get_active_material(0)
						if not mat_p and n.mesh.get_surface_count() > 0:
							mat_p = n.mesh.surface_get_material(0)
						_mallas_kit_trocha[nombre_nodo] = {
							"mesh": n.mesh.duplicate(),
							"material": mat_p
						}
				inst.free()

func _on_road_container_updated(updated_segments: Array) -> void:
	if _actualizando_trochas:
		return
	_actualizar_segmentos_trocha(updated_segments)

func _actualizar_segmentos_trocha(solo_elementos: Array = []) -> void:
	if _actualizando_trochas or not road_container or not is_instance_valid(road_container):
		return
	_actualizando_trochas = true
	_asegurar_recursos_trocha()

	var filtrar: bool = not solo_elementos.is_empty()
	var segs_a_procesar: Array = []
	var inters_a_procesar: Array = []
	if filtrar:
		for elem in solo_elementos:
			if not is_instance_valid(elem):
				continue
			if elem is RoadSegment:
				segs_a_procesar.append(elem)
			elif elem is RoadIntersection:
				inters_a_procesar.append(elem)
	else:
		segs_a_procesar = road_container.get_segments()
		inters_a_procesar = road_container.get_intersections()

	for obj in segs_a_procesar:
		var seg := obj as RoadSegment
		if not is_instance_valid(seg):
			continue
		var sp_sup: int = int(seg.start_point.get_meta("superficie_via", 0)) if is_instance_valid(seg.start_point) else 0
		var ep_sup: int = int(seg.end_point.get_meta("superficie_via", 0)) if is_instance_valid(seg.end_point) else 0
		var es_cintas: bool = (sp_sup == 9 or ep_sup == 9)
		var sp_trocha: bool = is_instance_valid(seg.start_point) and (_obtener_tipo_via_de_punto(seg.start_point) == TipoVia.TROCHA or sp_sup == 8)
		var ep_trocha: bool = is_instance_valid(seg.end_point) and (_obtener_tipo_via_de_punto(seg.end_point) == TipoVia.TROCHA or ep_sup == 8)
		var es_seg_trocha: bool = (sp_trocha or ep_trocha) and (not es_cintas)
		var es_tipo_trocha: bool = (is_instance_valid(seg.start_point) and _obtener_tipo_via_de_punto(seg.start_point) == TipoVia.TROCHA) or (is_instance_valid(seg.end_point) and _obtener_tipo_via_de_punto(seg.end_point) == TipoVia.TROCHA)

		if es_seg_trocha:
			_asegurar_recursos_trocha()
			_aplicar_uvs_y_material_trocha_a_segmento(seg)
			if es_tipo_trocha:
				_instanciar_detalles_rurales_trocha(seg)
			else:
				var det_t := seg.get_node_or_null("DetallesTrocha3D")
				if det_t:
					seg.remove_child(det_t)
					det_t.queue_free()
		else:
			var det_prev := seg.get_node_or_null("DetallesTrocha3D")
			if det_prev:
				seg.remove_child(det_prev)
				det_prev.queue_free()
			var sup := 0
			var dem := 0
			if is_instance_valid(seg.start_point):
				sup = int(seg.start_point.get_meta("superficie_via", 0))
				dem = int(seg.start_point.get_meta("demarcacion_via", 0))
			if (sup == 0 and dem == 0) and is_instance_valid(seg.end_point):
				sup = int(seg.end_point.get_meta("superficie_via", 0))
				dem = int(seg.end_point.get_meta("demarcacion_via", 0))
			if sup > 0 or dem > 0:
				_aplicar_estilo_personalizado_a_segmento(seg, sup, dem)
			elif (_mat_trocha_via and seg.material == _mat_trocha_via) or seg.has_meta("estilo_pers_aplicado"):
				seg.remove_meta("estilo_pers_aplicado")
				seg.material = road_container.material_resource
				seg.material_underside = road_container.material_underside
				seg.is_dirty = true
				seg.check_rebuild()

	for obj_i in inters_a_procesar:
		var inter := obj_i as RoadIntersection
		if not is_instance_valid(inter) or not is_instance_valid(inter._mesh):
			continue
		var tiene_trocha: bool = false
		for rp_b in inter.edge_points:
			if is_instance_valid(rp_b) and _obtener_tipo_via_de_punto(rp_b) == TipoVia.TROCHA:
				tiene_trocha = true
				break
		if tiene_trocha and _mat_trocha_cruce:
			inter._mesh.set_surface_override_material(0, _mat_trocha_cruce)
		else:
			if inter._mesh.get_surface_override_material(0) == _mat_trocha_cruce:
				inter._mesh.set_surface_override_material(0, road_container.material_resource)

	for obj_f in segs_a_procesar:
		var seg_f := obj_f as RoadSegment
		if not is_instance_valid(seg_f):
			continue
		_etiquetar_fisica_superficie_segmento(seg_f)
		_actualizar_separador_segmento(seg_f)
		_actualizar_demarcacion_y_flechas_segmento(seg_f)

	_actualizando_trochas = false

func _aplicar_uvs_y_material_trocha_a_segmento(seg: RoadSegment) -> void:
	if not _mat_trocha_via or not is_instance_valid(seg.road_mesh) or not (seg.road_mesh.mesh is ArrayMesh):
		return
	seg.material = _mat_trocha_via
	seg.material_underside = _mat_trocha_talud
	seg.set_meta("es_trocha", true)
	seg.road_mesh.set_meta("es_trocha", true)
	_normalizar_uvs_curva_segmento(seg, _mat_trocha_via, _mat_trocha_talud)

func _cargar_textura_pbr_via(ruta: String) -> Texture2D:
	if _cache_texturas_transicion.has(ruta):
		return _cache_texturas_transicion[ruta]
	var tex: Texture2D = null
	if ResourceLoader.exists(ruta):
		tex = ResourceLoader.load(ruta) as Texture2D
	if tex == null and FileAccess.file_exists(ruta):
		var img := Image.load_from_file(ruta)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		_cache_texturas_transicion[ruta] = tex
	return tex

func _obtener_material_adoquin_pbr() -> ShaderMaterial:
	if _mat_adoquin_pbr != null and is_instance_valid(_mat_adoquin_pbr):
		return _mat_adoquin_pbr
	var sh_ruta := "res://shaders/carretera_adoquin_pbr.gdshader"
	if not ResourceLoader.exists(sh_ruta):
		return null
	var sh := load(sh_ruta) as Shader
	if sh == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var base := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/"
	var t_alb := _cargar_textura_pbr_via(base + "adoquin_albedo.png")
	var t_nrm := _cargar_textura_pbr_via(base + "adoquin_normal.png")
	var t_rgh := _cargar_textura_pbr_via(base + "adoquin_roughness.png")
	var t_ao := _cargar_textura_pbr_via(base + "adoquin_ao.png")
	var t_hgt := _cargar_textura_pbr_via(base + "adoquin_height.png")
	if t_alb:
		mat.set_shader_parameter("tex_adoquin_albedo", t_alb)
	if t_nrm:
		mat.set_shader_parameter("tex_adoquin_normal", t_nrm)
	if t_rgh:
		mat.set_shader_parameter("tex_adoquin_roughness", t_rgh)
	if t_ao:
		mat.set_shader_parameter("tex_adoquin_ao", t_ao)
	if t_hgt:
		mat.set_shader_parameter("tex_adoquin_height", t_hgt)
	_mat_adoquin_pbr = mat
	return _mat_adoquin_pbr

func _obtener_material_cemento_pbr() -> ShaderMaterial:
	if _mat_cemento_pbr != null and is_instance_valid(_mat_cemento_pbr):
		return _mat_cemento_pbr
	var sh_ruta := "res://shaders/carretera_cemento_pbr.gdshader"
	if not ResourceLoader.exists(sh_ruta):
		return null
	var sh := load(sh_ruta) as Shader
	if sh == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var base := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/"
	var t_alb := _cargar_textura_pbr_via(base + "cemento_albedo.png")
	var t_nrm := _cargar_textura_pbr_via(base + "cemento_normal.png")
	var t_rgh := _cargar_textura_pbr_via(base + "cemento_roughness.png")
	var t_ao := _cargar_textura_pbr_via(base + "cemento_ao.png")
	if t_alb:
		mat.set_shader_parameter("tex_cemento_albedo", t_alb)
	if t_nrm:
		mat.set_shader_parameter("tex_cemento_normal", t_nrm)
	if t_rgh:
		mat.set_shader_parameter("tex_cemento_roughness", t_rgh)
	if t_ao:
		mat.set_shader_parameter("tex_cemento_ao", t_ao)
	_mat_cemento_pbr = mat
	return _mat_cemento_pbr

func _obtener_material_cintas_pbr() -> ShaderMaterial:
	if _mat_cintas_pbr != null and is_instance_valid(_mat_cintas_pbr):
		return _mat_cintas_pbr
	var sh_ruta := "res://shaders/carretera_cintas_pbr.gdshader"
	if not ResourceLoader.exists(sh_ruta):
		return null
	var sh := load(sh_ruta) as Shader
	if sh == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var base_c := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/"
	var base_p := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/"
	var tc_alb := _cargar_textura_pbr_via(base_c + "cemento_albedo.png")
	var tc_nrm := _cargar_textura_pbr_via(base_c + "cemento_normal.png")
	var tc_rgh := _cargar_textura_pbr_via(base_c + "cemento_roughness.png")
	var tc_ao := _cargar_textura_pbr_via(base_c + "cemento_ao.png")
	var tp_alb := _cargar_textura_pbr_via(base_p + "adoquin_albedo.png")
	var tp_nrm := _cargar_textura_pbr_via(base_p + "adoquin_normal.png")
	var tp_rgh := _cargar_textura_pbr_via(base_p + "adoquin_roughness.png")
	var tp_ao := _cargar_textura_pbr_via(base_p + "adoquin_ao.png")
	if tc_alb: mat.set_shader_parameter("tex_cemento_albedo", tc_alb)
	if tc_nrm: mat.set_shader_parameter("tex_cemento_normal", tc_nrm)
	if tc_rgh: mat.set_shader_parameter("tex_cemento_roughness", tc_rgh)
	if tc_ao: mat.set_shader_parameter("tex_cemento_ao", tc_ao)
	if tp_alb: mat.set_shader_parameter("tex_piedra_albedo", tp_alb)
	if tp_nrm: mat.set_shader_parameter("tex_piedra_normal", tp_nrm)
	if tp_rgh: mat.set_shader_parameter("tex_piedra_roughness", tp_rgh)
	if tp_ao: mat.set_shader_parameter("tex_piedra_ao", tp_ao)
	_mat_cintas_pbr = mat
	return _mat_cintas_pbr

func _obtener_material_metrico_pbr_de_seg(seg: RoadSegment) -> ShaderMaterial:
	var sup_m := int(seg.get_meta("superficie_metrica_pbr", 0))
	if sup_m == 3:
		return _obtener_material_adoquin_pbr()
	if sup_m == 7:
		return _obtener_material_cemento_pbr()
	if sup_m == 9:
		return _obtener_material_cintas_pbr()
	return null

func _aplicar_estilo_personalizado_a_segmento(seg: RoadSegment, superficie: int, _demarcacion: int) -> void:
	if not is_instance_valid(seg.road_mesh):
		return
	if superficie <= 0:
		seg.remove_meta("es_adoquin_pbr")
		seg.remove_meta("superficie_metrica_pbr")
		if seg.has_meta("estilo_pers_aplicado"):
			seg.remove_meta("estilo_pers_aplicado")
			seg.material = road_container.material_resource
			seg.road_mesh.set_surface_override_material(0, road_container.material_resource)
		return
	if superficie == 3 or superficie == 7 or superficie == 9:
		seg.set_meta("superficie_metrica_pbr", superficie)
		var mat_m := _obtener_material_metrico_pbr_de_seg(seg)
		if mat_m != null:
			seg.set_meta("es_adoquin_pbr", true)
			_aplicar_uv2_metricas_curva_segmento(seg)
			var am := seg.road_mesh.mesh as ArrayMesh
			if am and not am.is_connected("changed", Callable(self, "_on_adoquin_mesh_changed").bind(seg)):
				am.connect("changed", Callable(self, "_on_adoquin_mesh_changed").bind(seg))
			seg.material = mat_m
			seg.set_meta("estilo_pers_aplicado", true)
			seg.road_mesh.set_surface_override_material(0, mat_m)
			if superficie == 7 or superficie == 9:
				_aplicar_parametros_instancia_cemento(seg, _demarcacion)
			return
	seg.remove_meta("es_adoquin_pbr")
	seg.remove_meta("superficie_metrica_pbr")
	var mat_p := StandardMaterial3D.new()
	mat_p.uv1_triplanar = true
	mat_p.uv1_world_triplanar = true
	mat_p.uv1_scale = Vector3(0.22, 0.22, 0.22)
	var ruta_alb := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris.png"
	var ruta_nrm := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris_normal.png"
	var ruta_rgh := ""
	var ruta_ao := ""
	var ruta_hgt := ""
	var esc_nrm := 0.65
	match superficie:
		1: # Asfalto Nuevo
			mat_p.albedo_color = Color(0.18, 0.19, 0.21)
			mat_p.roughness = 0.68
		2: # Asfalto Desgastado
			mat_p.albedo_color = Color(0.45, 0.46, 0.47)
			mat_p.roughness = 0.88
		3: # Adoquín PBR
			ruta_alb = "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_albedo.png"
			ruta_nrm = "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_normal.png"
			ruta_rgh = "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_roughness.png"
			ruta_ao = "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_ao.png"
			ruta_hgt = "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_height.png"
			mat_p.albedo_color = Color(0.95, 0.94, 0.92)
			mat_p.roughness = 1.0
			mat_p.uv1_scale = Vector3(0.30, 0.30, 0.30)
			esc_nrm = 1.15
		4: # Recebo
			ruta_alb = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo.png"
			ruta_nrm = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo_normal.png"
			mat_p.albedo_color = Color(0.92, 0.88, 0.82)
			mat_p.roughness = 0.94
		5: # Ciclovía
			ruta_alb = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla.png"
			ruta_nrm = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla_normal.png"
			mat_p.albedo_color = Color(0.72, 0.32, 0.24)
			mat_p.roughness = 0.78
		6: # Arena
			ruta_alb = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava.png"
			ruta_nrm = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava_normal.png"
			mat_p.albedo_color = Color(1.0, 0.96, 0.86)
			mat_p.roughness = 0.97
			mat_p.uv1_scale = Vector3(0.20, 0.20, 0.20)
		7: # Cemento
			ruta_alb = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris.png"
			ruta_nrm = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/roca_gris_normal.png"
			mat_p.albedo_color = Color(0.86, 0.86, 0.84)
			mat_p.roughness = 0.90
			mat_p.uv1_scale = Vector3(0.30, 0.30, 0.30)
		8: # Tierra
			ruta_alb = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/tierra_fertil.png"
			ruta_nrm = "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/tierra_fertil_normal.png"
			mat_p.albedo_color = Color(0.96, 0.88, 0.76)
			mat_p.roughness = 0.95
			mat_p.uv1_scale = Vector3(0.24, 0.24, 0.24)
	var tex_alb := _cargar_textura_pbr_via(ruta_alb)
	if tex_alb != null:
		mat_p.albedo_texture = tex_alb
	var tex_nrm := _cargar_textura_pbr_via(ruta_nrm)
	if tex_nrm != null:
		mat_p.normal_enabled = true
		mat_p.normal_texture = tex_nrm
		mat_p.normal_scale = esc_nrm
	if not ruta_rgh.is_empty():
		var tex_rgh := _cargar_textura_pbr_via(ruta_rgh)
		if tex_rgh != null:
			mat_p.roughness_texture = tex_rgh
	if not ruta_ao.is_empty():
		var tex_ao := _cargar_textura_pbr_via(ruta_ao)
		if tex_ao != null:
			mat_p.ao_enabled = true
			mat_p.ao_texture = tex_ao
			mat_p.ao_light_affect = 0.65
	seg.material = mat_p
	seg.set_meta("estilo_pers_aplicado", true)
	seg.road_mesh.set_surface_override_material(0, mat_p)

func _aplicar_parametros_instancia_cemento(seg: RoadSegment, dem: int) -> void:
	if not is_instance_valid(seg.road_mesh):
		return
	var n_carr := 2
	var a_carr := 3.6
	if is_instance_valid(seg.start_point):
		n_carr = maxi(seg.start_point.traffic_dir.size(), 1)
		a_carr = seg.start_point.lane_width
	elif is_instance_valid(seg.end_point):
		n_carr = maxi(seg.end_point.traffic_dir.size(), 1)
		a_carr = seg.end_point.lane_width
	var semi_a := (float(n_carr) * a_carr) * 0.5
	seg.road_mesh.set_instance_shader_parameter("semi_ancho_asfalto", semi_a)
	seg.road_mesh.set_instance_shader_parameter("ancho_carril", a_carr)
	seg.road_mesh.set_instance_shader_parameter("num_carriles", n_carr)
	seg.road_mesh.set_instance_shader_parameter("modo_demarcacion", dem)

func _on_adoquin_mesh_changed(seg: RoadSegment) -> void:
	if not is_instance_valid(seg) or seg.is_queued_for_deletion():
		return
	if seg.get_meta("_actualizando_uv_adq", false):
		return
	seg.set_meta("_necesita_uv_adq", true)
	call_deferred("_reaplicar_uv_adoquin_seg", seg)

func _reaplicar_uv_adoquin_seg(seg: RoadSegment) -> void:
	if not is_instance_valid(seg) or seg.is_queued_for_deletion():
		return
	seg.set_meta("_necesita_uv_adq", false)
	_aplicar_uv2_metricas_curva_segmento(seg)
	var mat_m := _obtener_material_metrico_pbr_de_seg(seg)
	if mat_m != null and is_instance_valid(seg.road_mesh):
		seg.road_mesh.set_surface_override_material(0, mat_m)
		var am := seg.road_mesh.mesh as ArrayMesh
		if am and not am.is_connected("changed", Callable(self, "_on_adoquin_mesh_changed").bind(seg)):
			am.connect("changed", Callable(self, "_on_adoquin_mesh_changed").bind(seg))

func _aplicar_uv2_metricas_curva_segmento(seg: RoadSegment) -> void:
	if not is_instance_valid(seg.road_mesh) or not (seg.road_mesh.mesh is ArrayMesh) or not seg.curve:
		return
	var arr_mesh := seg.road_mesh.mesh as ArrayMesh
	if arr_mesh.get_surface_count() == 0:
		return
	var curve_len: float = seg.curve.get_baked_length()
	if curve_len <= 0.05:
		return

	var arrays_0: Array = arr_mesh.surface_get_arrays(0)
	if arrays_0.is_empty():
		return
	var verts: PackedVector3Array = arrays_0[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return

	var firma_actual: String = "%d_%.2f" % [verts.size(), curve_len]
	var uvs_prev: PackedVector2Array = arrays_0[Mesh.ARRAY_TEX_UV]
	if str(arr_mesh.get_meta("firma_uv2_metrica", "")) == firma_actual and uvs_prev.size() == verts.size() and uvs_prev[0].x < -0.5:
		return

	var uv2 := PackedVector2Array()
	uv2.resize(verts.size())
	for i in range(verts.size()):
		var v_loc: Vector3 = verts[i]
		var s: float = seg.curve.get_closest_offset(v_loc)
		var t_norm: float = clampf(s / curve_len, 0.0, 1.0)
		var c_pt: Vector3 = seg.curve.sample_baked(s)
		var lat_vec: Vector3 = seg._normal_for_offset(seg.curve, t_norm)
		var lat_dist: float = (v_loc - c_pt).dot(lat_vec)
		uv2[i] = Vector2(lat_dist, s)

	seg.set_meta("_actualizando_uv_adq", true)
	arrays_0[Mesh.ARRAY_TEX_UV] = uv2
	var tiene_surf_1: bool = arr_mesh.get_surface_count() > 1
	var arrays_1: Array = arr_mesh.surface_get_arrays(1) if tiene_surf_1 else []

	arr_mesh.clear_surfaces()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_0)
	if tiene_surf_1 and not arrays_1.is_empty():
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_1)
	arr_mesh.set_meta("firma_uv2_metrica", firma_actual)
	arr_mesh.set_meta("_uv_adq_listo", true)
	seg.set_meta("_actualizando_uv_adq", false)

func _on_trocha_mesh_changed(seg: RoadSegment) -> void:
	if not is_instance_valid(seg) or seg.is_queued_for_deletion():
		return
	if seg.get_meta("_actualizando_uv_trocha", false):
		return
	seg.set_meta("_necesita_uv_trocha", true)

func _normalizar_uvs_curva_segmento(seg: RoadSegment, mat_surf0: Material, mat_surf1: Material) -> void:
	var arr_mesh := seg.road_mesh.mesh as ArrayMesh
	if arr_mesh.get_surface_count() == 0 or not seg.curve:
		return

	var curve_len: float = seg.curve.get_baked_length()
	if curve_len <= 0.05:
		return

	var arrays_0: Array = arr_mesh.surface_get_arrays(0)
	if arrays_0.is_empty():
		return
	var verts: PackedVector3Array = arrays_0[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays_0[Mesh.ARRAY_TEX_UV]
	if verts.is_empty() or uvs.size() != verts.size():
		return

	var w_start_t: float = maxf(_obtener_ancho_via_punto(seg.start_point), 2.0) if is_instance_valid(seg.start_point) else 7.4
	var w_end_t: float = maxf(_obtener_ancho_via_punto(seg.end_point), 2.0) if is_instance_valid(seg.end_point) else 7.4
	var n_carr_s: int = seg.start_point.traffic_dir.size() if is_instance_valid(seg.start_point) else 2
	var n_carr_e: int = seg.end_point.traffic_dir.size() if is_instance_valid(seg.end_point) else 2
	var n_carr_seg: int = maxi(1, maxi(n_carr_s, n_carr_e))
	var num_pares: int = n_carr_seg

	var firma_actual: String = "%d_%.2f_%d" % [verts.size(), curve_len, num_pares]
	var uvs_prev: PackedVector2Array = arrays_0[Mesh.ARRAY_TEX_UV]
	var ya_listo := (str(arr_mesh.get_meta("firma_uv_trocha", "")) == firma_actual and arr_mesh.has_meta("_relieve_trocha_listo") and uvs_prev.size() == verts.size() and uvs_prev[0].x >= 0.0 and uvs_prev[0].x <= 1.0)
	if not ya_listo:
		var normals: PackedVector3Array = arrays_0[Mesh.ARRAY_NORMAL]
		var tiene_normales := (normals.size() == verts.size())

		for i in range(verts.size()):
			var v_loc: Vector3 = verts[i]
			var s: float = seg.curve.get_closest_offset(v_loc)
			var t_norm: float = clampf(s / curve_len, 0.0, 1.0)
			var c_pt: Vector3 = seg.curve.sample_baked(s)
			var lat_vec: Vector3 = seg._normal_for_offset(seg.curve, t_norm)
			var w_here: float = maxf(lerpf(w_start_t, w_end_t, t_norm), 1.0)
			var lat_dist: float = (v_loc - c_pt).dot(lat_vec)
			var u_coord: float = clampf((lat_dist / w_here) + 0.5, 0.0, 1.0)
			var v_coord: float = s / 8.0
			uvs[i] = Vector2(u_coord, v_coord)

			# Relieve 3D irregular de trocha (huellones repetidos por par de carriles, camellón, baches y ondulaciones)
			var fade_ext: float = clampf(s / 2.2, 0.0, 1.0) * clampf((curve_len - s) / 2.2, 0.0, 1.0)
			var fade_borde: float = clampf(u_coord / 0.06, 0.0, 1.0) * clampf((1.0 - u_coord) / 0.06, 0.0, 1.0)
			var peso_relieve: float = fade_ext * fade_borde
			if peso_relieve > 0.001:
				var u_par: float = fposmod(u_coord * float(num_pares), 1.0)
				var meandro: float = sin(s * 0.22) * 0.025
				var u_huella: float = u_par + meandro
				var d_h_izq: float = (u_huella - 0.28) / 0.075
				var d_h_der: float = (u_huella - 0.72) / 0.075
				var huellon: float = exp(-d_h_izq * d_h_izq) + exp(-d_h_der * d_h_der)
				var d_cam: float = (u_huella - 0.50) / 0.11
				var camellon: float = exp(-d_cam * d_cam)
				var w_pos: Vector3 = seg.to_global(v_loc) if seg.is_inside_tree() else v_loc
				var onda_larga: float = sin(w_pos.x * 0.42 + w_pos.z * 0.37) * cos(w_pos.z * 0.29 - w_pos.x * 0.19)
				var bache: float = sin(w_pos.x * 1.15 - w_pos.z * 0.92) * cos(w_pos.z * 1.35 + w_pos.x * 0.78)
				var pozo: float = maxf(0.0, sin(s * 0.55 + u_coord * 4.5) * cos(s * 0.33 - u_coord * 3.1) - 0.55) * 2.2
				var dy: float = (-0.11 * huellon + 0.055 * camellon + 0.065 * onda_larga + 0.045 * bache - 0.12 * pozo) * peso_relieve
				v_loc.y += dy
				verts[i] = v_loc

		seg.set_meta("_actualizando_uv_trocha", true)
		arrays_0[Mesh.ARRAY_VERTEX] = verts
		arrays_0[Mesh.ARRAY_TEX_UV] = uvs
		if tiene_normales:
			var indices: PackedInt32Array = arrays_0[Mesh.ARRAY_INDEX]
			if not indices.is_empty():
				var acc_n := PackedVector3Array()
				acc_n.resize(verts.size())
				for k in range(verts.size()):
					acc_n[k] = Vector3.ZERO
				for tri in range(0, indices.size() - 2, 3):
					var i0 := indices[tri]
					var i1 := indices[tri + 1]
					var i2 := indices[tri + 2]
					var fn := (verts[i2] - verts[i0]).cross(verts[i1] - verts[i0])
					acc_n[i0] += fn
					acc_n[i1] += fn
					acc_n[i2] += fn
				for k in range(verts.size()):
					var nl := acc_n[k]
					normals[k] = nl.normalized() if nl.length_squared() > 0.00001 else Vector3.UP
				arrays_0[Mesh.ARRAY_NORMAL] = normals

		var tiene_surf_1: bool = arr_mesh.get_surface_count() > 1
		var arrays_1: Array = arr_mesh.surface_get_arrays(1) if tiene_surf_1 else []

		arr_mesh.clear_surfaces()
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_0)
		arr_mesh.surface_set_material(0, mat_surf0)
		if tiene_surf_1 and not arrays_1.is_empty():
			arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_1)
			if mat_surf1:
				arr_mesh.surface_set_material(1, mat_surf1)
		arr_mesh.set_meta("firma_uv_trocha", firma_actual)
		arr_mesh.set_meta("_relieve_trocha_listo", true)
		seg.set_meta("_actualizando_uv_trocha", false)
		if road_container and is_instance_valid(road_container):
			road_container._create_collisions(seg.road_mesh)
	if not arr_mesh.is_connected("changed", Callable(self, "_on_trocha_mesh_changed").bind(seg)):
		arr_mesh.connect("changed", Callable(self, "_on_trocha_mesh_changed").bind(seg))

	seg.road_mesh.set_instance_shader_parameter("ancho_via_metros", (w_start_t + w_end_t) * 0.5)
	seg.road_mesh.set_instance_shader_parameter("num_pares_huellas", num_pares)
	seg.road_mesh.set_surface_override_material(0, mat_surf0)
	if arr_mesh.get_surface_count() > 1 and mat_surf1:
		seg.road_mesh.set_surface_override_material(1, mat_surf1)

func cambiar_tipo_via_segmentos(segs: Array[RoadSegment], nuevo_tipo: int) -> void:
	if not road_container or segs.is_empty():
		return
	var tipo_enum: TipoVia = clampi(nuevo_tipo, 0, int(TipoVia.CALLE_3_VIAS)) as TipoVia
	var puntos_editados: Array[RoadPoint] = []
	for seg in segs:
		if not is_instance_valid(seg):
			continue
		for rp in [seg.start_point, seg.end_point]:
			if is_instance_valid(rp) and not (rp in puntos_editados):
				rp.remove_meta("superficie_via")
				rp.remove_meta("demarcacion_via")
				_aplicar_tipo_via_a_punto(rp, tipo_enum)
				puntos_editados.append(rp)
	if not puntos_editados.is_empty():
		road_container.update_edges()
		road_container.rebuild_segments(true)
		_actualizar_segmentos_trocha()
		actualizar_seleccionadores_puntos()
		carretera_actualizada.emit()

func aplicar_estilo_segmentos(segs: Array[RoadSegment], superficie: int, demarcacion: int) -> void:
	if not road_container or segs.is_empty():
		return
	for seg in segs:
		if not is_instance_valid(seg):
			continue
		for rp in [seg.start_point, seg.end_point]:
			if is_instance_valid(rp):
				if superficie >= 0:
					rp.set_meta("superficie_via", superficie)
				if demarcacion >= 0:
					rp.set_meta("demarcacion_via", demarcacion)
	_actualizar_segmentos_trocha()
	carretera_actualizada.emit()

func aplicar_separador_segmentos(segs: Array[RoadSegment], tipo_sep: int) -> void:
	if not road_container or segs.is_empty():
		return
	for seg in segs:
		if not is_instance_valid(seg):
			continue
		for rp in [seg.start_point, seg.end_point]:
			if is_instance_valid(rp):
				rp.set_meta("separador_tipo", tipo_sep)
	_actualizar_segmentos_trocha()
	carretera_actualizada.emit()

func aplicar_flechas_segmentos(segs: Array[RoadSegment], tipo_flecha: int) -> void:
	if not road_container or segs.is_empty():
		return
	for seg in segs:
		if not is_instance_valid(seg):
			continue
		for rp in [seg.start_point, seg.end_point]:
			if is_instance_valid(rp):
				rp.set_meta("flechas_via", tipo_flecha)
	_actualizar_segmentos_trocha()
	carretera_actualizada.emit()

func _asegurar_materiales_extras_via() -> void:
	if not _mat_sep_concreto:
		_mat_sep_concreto = StandardMaterial3D.new()
		_mat_sep_concreto.albedo_color = Color(0.58, 0.60, 0.62)
		_mat_sep_concreto.roughness = 0.88
	if not _mat_sep_verde:
		_mat_sep_verde = StandardMaterial3D.new()
		_mat_sep_verde.albedo_color = Color(0.22, 0.44, 0.18)
		_mat_sep_verde.roughness = 0.94
	if not _mat_sep_jersey:
		_mat_sep_jersey = StandardMaterial3D.new()
		_mat_sep_jersey.albedo_color = Color(0.72, 0.73, 0.74)
		_mat_sep_jersey.roughness = 0.78
	if not _mat_demarcacion_blanca:
		_mat_demarcacion_blanca = StandardMaterial3D.new()
		_mat_demarcacion_blanca.albedo_color = Color(0.95, 0.96, 0.97, 0.94)
		_mat_demarcacion_blanca.roughness = 0.55
		_mat_demarcacion_blanca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not _mat_demarcacion_amarilla:
		_mat_demarcacion_amarilla = StandardMaterial3D.new()
		_mat_demarcacion_amarilla.albedo_color = Color(0.96, 0.76, 0.16, 0.95)
		_mat_demarcacion_amarilla.roughness = 0.55
		_mat_demarcacion_amarilla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _etiquetar_fisica_superficie_segmento(seg: RoadSegment) -> void:
	var tipo_v := TipoVia.CALLE_2_VIAS
	var sup_override := 0
	if is_instance_valid(seg.start_point):
		tipo_v = _obtener_tipo_via_de_punto(seg.start_point)
		sup_override = int(seg.start_point.get_meta("superficie_via", 0))
	elif is_instance_valid(seg.end_point):
		tipo_v = _obtener_tipo_via_de_punto(seg.end_point)
		sup_override = int(seg.end_point.get_meta("superficie_via", 0))

	var sup_key := "asfalto"
	var agarre := 1.0
	var rugosidad := 0.0
	if tipo_v == TipoVia.TROCHA:
		sup_key = "trocha"
		agarre = 0.55
		rugosidad = 0.80
	elif tipo_v == TipoVia.VIA_RECEBO or sup_override == 4:
		sup_key = "recebo"
		agarre = 0.72
		rugosidad = 0.45
	elif tipo_v == TipoVia.VIA_ADOQUINADA or sup_override == 3:
		sup_key = "adoquin"
		agarre = 0.88
		rugosidad = 0.25
	elif tipo_v == TipoVia.CICLOVIA_PEATONAL or sup_override == 5:
		sup_key = "ciclovia"
		agarre = 0.92
		rugosidad = 0.10
	elif sup_override == 6:
		sup_key = "arena"
		agarre = 0.60
		rugosidad = 0.90
	elif sup_override == 7:
		sup_key = "cemento"
		agarre = 0.95
		rugosidad = 0.10
	elif sup_override == 8:
		sup_key = "tierra"
		agarre = 0.65
		rugosidad = 0.70

	seg.set_meta("superficie_fisica", sup_key)
	seg.set_meta("agarre_via", agarre)
	seg.set_meta("rugosidad_via", rugosidad)
	var grupos_sup := ["superficie_asfalto", "superficie_trocha", "superficie_recebo", "superficie_adoquin", "superficie_ciclovia", "superficie_arena", "superficie_cemento", "superficie_tierra"]
	var grupo_dest := "superficie_" + sup_key
	if is_instance_valid(seg.road_mesh):
		for ch in seg.road_mesh.get_children():
			if ch is StaticBody3D:
				for gs in grupos_sup:
					if ch.is_in_group(gs):
						ch.remove_from_group(gs)
				ch.add_to_group(grupo_dest)
				ch.set_meta("superficie_fisica", sup_key)
				ch.set_meta("agarre_via", agarre)
				ch.set_meta("rugosidad_via", rugosidad)

func _actualizar_separador_segmento(seg: RoadSegment) -> void:
	var prev := seg.get_node_or_null("SeparadorCentral3D")
	var tipo_sep := 0
	if is_instance_valid(seg.start_point):
		tipo_sep = int(seg.start_point.get_meta("separador_tipo", 0))
	if tipo_sep == 0 and is_instance_valid(seg.end_point):
		tipo_sep = int(seg.end_point.get_meta("separador_tipo", 0))
	if tipo_sep <= 0 or not seg.curve or seg.curve.get_baked_length() < 2.0:
		if prev:
			seg.remove_child(prev)
			prev.queue_free()
		return
	_asegurar_materiales_extras_via()
	var clen := seg.curve.get_baked_length()
	var firma := "%d_%.2f" % [tipo_sep, clen]
	if prev and str(prev.get_meta("firma_sep", "")) == firma:
		return
	if prev:
		seg.remove_child(prev)
		prev.queue_free()

	var cont := Node3D.new()
	cont.name = "SeparadorCentral3D"
	cont.set_meta("firma_sep", firma)
	seg.add_child(cont)

	var pasos := maxi(4, int(ceil(clen / 2.2)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var semi_w := 0.80 if tipo_sep == 1 else (0.36 if tipo_sep == 2 else 0.55)
	var alto := 0.22 if tipo_sep == 1 else (0.85 if tipo_sep == 2 else 0.24)
	var pts_l: Array[Vector3] = []
	var pts_r: Array[Vector3] = []
	for i in range(pasos + 1):
		var s := clen * float(i) / float(pasos)
		var c := seg.curve.sample_baked(s)
		var t_norm := clampf(s / clen, 0.0, 1.0)
		var lat := seg._normal_for_offset(seg.curve, t_norm)
		lat.y = 0.0
		if lat.length_squared() > 0.0001:
			lat = lat.normalized()
		else:
			lat = Vector3.RIGHT
		pts_l.append(c - lat * semi_w)
		pts_r.append(c + lat * semi_w)

	for i in range(pasos):
		var bl0 := pts_l[i] + Vector3(0, 0.01, 0)
		var br0 := pts_r[i] + Vector3(0, 0.01, 0)
		var bl1 := pts_l[i + 1] + Vector3(0, 0.01, 0)
		var br1 := pts_r[i + 1] + Vector3(0, 0.01, 0)
		var tl0 := pts_l[i] + Vector3(0, alto, 0)
		var tr0 := pts_r[i] + Vector3(0, alto, 0)
		var tl1 := pts_l[i + 1] + Vector3(0, alto, 0)
		var tr1 := pts_r[i + 1] + Vector3(0, alto, 0)
		# Tapa superior
		st.add_vertex(tl0); st.add_vertex(tr0); st.add_vertex(tr1)
		st.add_vertex(tl0); st.add_vertex(tr1); st.add_vertex(tl1)
		# Lado izquierdo
		st.add_vertex(bl0); st.add_vertex(tl0); st.add_vertex(tl1)
		st.add_vertex(bl0); st.add_vertex(tl1); st.add_vertex(bl1)
		# Lado derecho
		st.add_vertex(br0); st.add_vertex(br1); st.add_vertex(tr1)
		st.add_vertex(br0); st.add_vertex(tr1); st.add_vertex(tr0)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat_sep_verde if tipo_sep == 1 else (_mat_sep_jersey if tipo_sep == 2 else _mat_sep_concreto)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cont.add_child(mi)

func _actualizar_demarcacion_y_flechas_segmento(seg: RoadSegment) -> void:
	var prev := seg.get_node_or_null("DemarcacionFlechas3D")
	var dem := 0
	var flechas := 0
	if is_instance_valid(seg.start_point):
		dem = int(seg.start_point.get_meta("demarcacion_via", 0))
		flechas = int(seg.start_point.get_meta("flechas_via", 0))
	if dem == 0 and is_instance_valid(seg.end_point):
		dem = int(seg.end_point.get_meta("demarcacion_via", 0))
	if flechas == 0 and is_instance_valid(seg.end_point):
		flechas = int(seg.end_point.get_meta("flechas_via", 0))

	if (dem <= 0 and flechas <= 0) or int(seg.get_meta("superficie_metrica_pbr", 0)) == 7 or not seg.curve or seg.curve.get_baked_length() < 3.0:
		if prev:
			seg.remove_child(prev)
			prev.queue_free()
		return

	_asegurar_materiales_extras_via()
	var clen := seg.curve.get_baked_length()
	var firma := "%d_%d_%.2f" % [dem, flechas, clen]
	if prev and str(prev.get_meta("firma_dem", "")) == firma:
		return
	if prev:
		seg.remove_child(prev)
		prev.queue_free()

	var cont := Node3D.new()
	cont.name = "DemarcacionFlechas3D"
	cont.set_meta("firma_dem", firma)
	seg.add_child(cont)

	# 1. Línea central continua / discontinua / doble (dem: 1=Continua, 2=Discontinua, 3=Doble, 4=Asfalto limpio)
	if dem in [1, 2, 3]:
		var st_l := SurfaceTool.new()
		st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pasos := maxi(4, int(ceil(clen / 2.0)))
		var offsets_x: Array[float] = []
		if dem == 3:
			offsets_x = [-0.18, 0.18]
		else:
			offsets_x = [0.0]
		for ox in offsets_x:
			for i in range(pasos):
				if dem == 2 and (i % 2 == 1):
					continue
				var s0 := clen * float(i) / float(pasos)
				var s1 := clen * float(i + 1) / float(pasos)
				var c0 := seg.curve.sample_baked(s0) + Vector3(0, 0.032, 0)
				var c1 := seg.curve.sample_baked(s1) + Vector3(0, 0.032, 0)
				var lat0 := seg._normal_for_offset(seg.curve, clampf(s0 / clen, 0.0, 1.0))
				var lat1 := seg._normal_for_offset(seg.curve, clampf(s1 / clen, 0.0, 1.0))
				lat0.y = 0.0; lat0 = lat0.normalized() if lat0.length_squared() > 0.0001 else Vector3.RIGHT
				lat1.y = 0.0; lat1 = lat1.normalized() if lat1.length_squared() > 0.0001 else Vector3.RIGHT
				var hw := 0.09
				var a := c0 + lat0 * (ox - hw)
				var b := c0 + lat0 * (ox + hw)
				var c := c1 + lat1 * (ox + hw)
				var d := c1 + lat1 * (ox - hw)
				st_l.add_vertex(a); st_l.add_vertex(b); st_l.add_vertex(c)
				st_l.add_vertex(a); st_l.add_vertex(c); st_l.add_vertex(d)
		var mi_l := MeshInstance3D.new()
		mi_l.mesh = st_l.commit()
		mi_l.material_override = _mat_demarcacion_amarilla if dem != 2 else _mat_demarcacion_blanca
		mi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(mi_l)

	# 2. Flechas direccionales en carriles (1=Recto, 2=Izq, 3=Der, 4=Recto+Izq, 5=Recto+Der)
	if flechas > 0:
		var st_f := SurfaceTool.new()
		st_f.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rp_ref: RoadPoint = seg.start_point if is_instance_valid(seg.start_point) else seg.end_point
		var lw := rp_ref.lane_width if rp_ref else 4.0
		var num_muestras := maxi(1, int(floor(clen / 22.0)))
		for k in range(num_muestras):
			var s_f := clen * (float(k) + 0.5) / float(num_muestras)
			var pos_c := seg.curve.sample_baked(s_f) + Vector3(0, 0.036, 0)
			var t_n := clampf(s_f / clen, 0.0, 1.0)
			var lat := seg._normal_for_offset(seg.curve, t_n)
			lat.y = 0.0
			lat = lat.normalized() if lat.length_squared() > 0.0001 else Vector3.RIGHT
			var p_nxt := seg.curve.sample_baked(minf(clen, s_f + 0.5))
			var p_prv := seg.curve.sample_baked(maxf(0.0, s_f - 0.5))
			var fwd := p_nxt - p_prv
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
			# Dibujar flecha en carril derecho (+lat * lw*0.5) y espejo en izquierdo (-lat * lw*0.5)
			for ds_v in [1.0, -1.0]:
				var dir_sign: float = float(ds_v)
				var f_base: Vector3 = pos_c + lat * (lw * 0.5 * dir_sign)
				var f_dir: Vector3 = fwd * dir_sign
				var r_dir: Vector3 = lat * dir_sign
				# Tallo central
				_agregar_quad_flecha(st_f, f_base - f_dir * 1.1, f_base + f_dir * 0.7, r_dir, 0.16)
				# Punta recta (1, 4, 5)
				if flechas in [1, 4, 5]:
					var tip := f_base + f_dir * 1.45
					var bl := f_base + f_dir * 0.55 - r_dir * 0.45
					var br := f_base + f_dir * 0.55 + r_dir * 0.45
					st_f.add_vertex(bl); st_f.add_vertex(br); st_f.add_vertex(tip)
				# Brazo izquierdo (2, 4)
				if flechas in [2, 4]:
					_agregar_quad_flecha(st_f, f_base + f_dir * 0.1, f_base + f_dir * 0.55 - r_dir * 0.75, f_dir, 0.15)
				# Brazo derecho (3, 5)
				if flechas in [3, 5]:
					_agregar_quad_flecha(st_f, f_base + f_dir * 0.1, f_base + f_dir * 0.55 + r_dir * 0.75, f_dir, 0.15)
		var mi_f := MeshInstance3D.new()
		mi_f.mesh = st_f.commit()
		mi_f.material_override = _mat_demarcacion_blanca
		mi_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(mi_f)

func _agregar_quad_flecha(st: SurfaceTool, p0: Vector3, p1: Vector3, ancho_vec: Vector3, semi_w: float) -> void:
	var a := p0 - ancho_vec * semi_w
	var b := p0 + ancho_vec * semi_w
	var c := p1 + ancho_vec * semi_w
	var d := p1 - ancho_vec * semi_w
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)

func demoler_en_posicion(pos_mundo: Vector3, radio: float = 10.0) -> Dictionary:
	if not road_container or not is_instance_valid(road_container):
		return {"ok": false, "mensaje": "Sin contenedor vial."}
	# 1. Priorizar cruce cercano
	var cruce := buscar_cruce_cercano(pos_mundo, radio)
	if cruce:
		seleccionar_cruce(cruce)
		eliminar_cruce_seleccionado()
		return {"ok": true, "tipo": "cruce", "mensaje": "Cruce demolido."}
	# 2. Punto de vía cercano
	var rp := buscar_punto_carretera_cercano(pos_mundo, minf(radio, 6.5))
	if rp:
		seleccionar_punto_carretera(rp)
		if eliminar_punto_carretera_seleccionado():
			return {"ok": true, "tipo": "punto", "mensaje": "Nodo de vía demolido."}
	# 3. Segmento de vía cercano: desconectar ambos extremos
	var seg_info := buscar_segmento_cercano(pos_mundo, radio)
	if not seg_info.is_empty():
		var seg: RoadSegment = seg_info.get("segmento")
		if is_instance_valid(seg) and is_instance_valid(seg.start_point) and is_instance_valid(seg.end_point):
			var sp := seg.start_point
			var ep := seg.end_point
			_desconectar_puntos(sp, ep)
			if sp.prior_pt_init.is_empty() and sp.next_pt_init.is_empty():
				_puntos_creados.erase(sp)
				sp.queue_free()
			if ep.prior_pt_init.is_empty() and ep.next_pt_init.is_empty():
				_puntos_creados.erase(ep)
				ep.queue_free()
			road_container.update_edges()
			road_container.rebuild_segments(true)
			actualizar_seleccionadores_puntos()
			carretera_actualizada.emit()
			return {"ok": true, "tipo": "tramo", "mensaje": "Tramo de vía demolido."}
	return {"ok": false, "mensaje": "Toca sobre una vía, nodo o cruce para demoler."}

func _asegurar_recursos_demolicion_tramo() -> void:
	if _mat_escaneo_demoler == null:
		var sh_ruta := "res://shaders/preview_escaneo_demoler.gdshader"
		if ResourceLoader.exists(sh_ruta):
			var sh := load(sh_ruta) as Shader
			if sh:
				_mat_escaneo_demoler = ShaderMaterial.new()
				_mat_escaneo_demoler.shader = sh
	if not is_instance_valid(_demoler_preview_mesh):
		_demoler_preview_mesh = MeshInstance3D.new()
		_demoler_preview_mesh.name = "PreviewEscaneoDemoler"
		_demoler_preview_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_demoler_preview_mesh.visible = false
		add_child(_demoler_preview_mesh)

	var crear_anillo_dem := func(nombre: String) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = nombre
		var torus := TorusMesh.new()
		torus.inner_radius = 1.65
		torus.outer_radius = 2.25
		mi.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.88, 0.25, 0.23, 0.95)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mi.material_override = mat
		mi.visible = false
		add_child(mi)
		return mi

	if not is_instance_valid(_demoler_marcador_a):
		_demoler_marcador_a = crear_anillo_dem.call("MarcadorDemolerA")
	if not is_instance_valid(_demoler_marcador_b):
		_demoler_marcador_b = crear_anillo_dem.call("MarcadorDemolerB")

	if not is_instance_valid(_demoler_boton_3d):
		_demoler_boton_3d = Node3D.new()
		_demoler_boton_3d.name = "BotonDemoler3D"
		_demoler_boton_3d.visible = false
		add_child(_demoler_boton_3d)

		var spr := Sprite3D.new()
		spr.name = "FondoBoton"
		spr.texture = _cargar_textura_svg_transicion("res://recursos/iconos_editor/btn_demoler_3d.svg")
		spr.fixed_size = true
		spr.pixel_size = 0.0012
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.no_depth_test = true
		spr.transparent = true
		spr.render_priority = 10
		_demoler_boton_3d.add_child(spr)

		var lbl := Label3D.new()
		lbl.name = "TextoBoton"
		lbl.text = "DEMOLER"
		lbl.font_size = 34
		lbl.fixed_size = true
		lbl.pixel_size = 0.00105
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.outline_size = 6
		lbl.outline_modulate = Color(0.06, 0.04, 0.05, 1.0)
		lbl.modulate = Color(0.96, 0.42, 0.38, 1.0)
		lbl.render_priority = 11
		_demoler_boton_3d.add_child(lbl)

func limpiar_preview_demolicion() -> void:
	_demoler_punto_a = null
	_demoler_punto_b = null
	_demoler_tramo_segs.clear()
	if is_instance_valid(_demoler_preview_mesh):
		_demoler_preview_mesh.visible = false
	if is_instance_valid(_demoler_marcador_a):
		_demoler_marcador_a.visible = false
	if is_instance_valid(_demoler_marcador_b):
		_demoler_marcador_b.visible = false
	if is_instance_valid(_demoler_boton_3d):
		_demoler_boton_3d.visible = false

func _buscar_camino_segmentos_demoler(rp_a: RoadPoint, rp_b: RoadPoint) -> Array[RoadSegment]:
	var resultado: Array[RoadSegment] = []
	if not road_container or not is_instance_valid(road_container) or not is_instance_valid(rp_a) or not is_instance_valid(rp_b):
		return resultado
	var ady: Dictionary = {}
	for obj in road_container.get_segments():
		var seg := obj as RoadSegment
		if not is_instance_valid(seg) or not is_instance_valid(seg.start_point) or not is_instance_valid(seg.end_point):
			continue
		if not ady.has(seg.start_point):
			ady[seg.start_point] = []
		if not ady.has(seg.end_point):
			ady[seg.end_point] = []
		(ady[seg.start_point] as Array).append({"vecino": seg.end_point, "seg": seg})
		(ady[seg.end_point] as Array).append({"vecino": seg.start_point, "seg": seg})

	var cola: Array = [rp_a]
	var visitado: Dictionary = {rp_a: true}
	var padre: Dictionary = {}
	var encontrado := false
	while not cola.is_empty():
		var act: RoadPoint = cola.pop_front()
		if act == rp_b:
			encontrado = true
			break
		for edge in ady.get(act, []):
			var vec: RoadPoint = edge["vecino"]
			if not visitado.has(vec):
				visitado[vec] = true
				padre[vec] = {"prev": act, "seg": edge["seg"]}
				cola.append(vec)
	if not encontrado:
		return resultado
	var cur: RoadPoint = rp_b
	while cur != rp_a and padre.has(cur):
		var p_info: Dictionary = padre[cur]
		resultado.push_front(p_info["seg"])
		cur = p_info["prev"]
	return resultado

func _reconstruir_malla_escaneo_demoler() -> void:
	_asegurar_recursos_demolicion_tramo()
	if _demoler_tramo_segs.is_empty() or not is_instance_valid(_demoler_punto_a):
		return
	var puntos_centro: Array[Vector3] = []
	var lats: Array[Vector3] = []
	var medios_ancho: Array[float] = []
	var cur_rp: RoadPoint = _demoler_punto_a
	for seg in _demoler_tramo_segs:
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var clen := seg.curve.get_baked_length()
		if clen < 0.1:
			continue
		var invertido := (seg.end_point == cur_rp)
		var pasos := maxi(4, int(ceil(clen / 1.4)))
		var w_s := _obtener_ancho_via_punto(seg.start_point) if is_instance_valid(seg.start_point) else 8.0
		var w_e := _obtener_ancho_via_punto(seg.end_point) if is_instance_valid(seg.end_point) else 8.0
		for i in range(pasos + 1):
			if not puntos_centro.is_empty() and i == 0:
				continue
			var frac := float(i) / float(pasos)
			var t_seg := (1.0 - frac) if invertido else frac
			var s_loc := t_seg * clen
			var p_loc := seg.curve.sample_baked(s_loc)
			var p_w := seg.to_global(p_loc) if seg.is_inside_tree() else (seg.position + p_loc)
			var lat := seg._normal_for_offset(seg.curve, t_seg).normalized()
			if invertido:
				lat = -lat
			var hw := lerpf(w_s, w_e, t_seg) * 0.5 + 0.25
			puntos_centro.append(p_w + Vector3(0, 0.14, 0))
			lats.append(lat)
			medios_ancho.append(hw)
		cur_rp = seg.start_point if invertido else seg.end_point

	if puntos_centro.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total_n := puntos_centro.size() - 1
	for i in range(total_n):
		var v0 := float(i) / float(total_n)
		var v1 := float(i + 1) / float(total_n)
		var l0 := puntos_centro[i] - lats[i] * medios_ancho[i]
		var r0 := puntos_centro[i] + lats[i] * medios_ancho[i]
		var l1 := puntos_centro[i + 1] - lats[i + 1] * medios_ancho[i + 1]
		var r1 := puntos_centro[i + 1] + lats[i + 1] * medios_ancho[i + 1]
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)
	st.generate_normals()
	_demoler_preview_mesh.mesh = st.commit()
	if _mat_escaneo_demoler:
		_demoler_preview_mesh.material_override = _mat_escaneo_demoler
	_demoler_preview_mesh.visible = true

	var mid_idx := int(puntos_centro.size() / 2)
	_demoler_boton_3d.global_position = puntos_centro[mid_idx] + Vector3(0.0, 2.1, 0.0)
	_demoler_boton_3d.visible = true

func procesar_clic_demoler_tramo(pos_mundo: Vector3) -> Dictionary:
	_asegurar_recursos_demolicion_tramo()
	var rp := buscar_punto_carretera_cercano(pos_mundo, 8.5)
	if rp == null:
		return {"ok": false, "mensaje": "Toca sobre un punto de vía (A o B) para seleccionar el tramo a demoler."}
	if not is_instance_valid(_demoler_punto_a) or is_instance_valid(_demoler_punto_b):
		limpiar_preview_demolicion()
		_demoler_punto_a = rp
		_demoler_marcador_a.global_position = rp.global_position + Vector3(0.0, 0.25, 0.0)
		_demoler_marcador_a.visible = true
		return {"ok": true, "estado": "punto_a", "mensaje": "Punto A seleccionado. Ahora toca el punto B del tramo."}
	if rp == _demoler_punto_a:
		return {"ok": false, "mensaje": "Selecciona un punto B diferente al punto A."}
	var segs := _buscar_camino_segmentos_demoler(_demoler_punto_a, rp)
	if segs.is_empty():
		return {"ok": false, "mensaje": "No hay conexión continua entre el punto A y el punto B."}
	_demoler_punto_b = rp
	_demoler_tramo_segs = segs
	_demoler_marcador_b.global_position = rp.global_position + Vector3(0.0, 0.25, 0.0)
	_demoler_marcador_b.visible = true
	_reconstruir_malla_escaneo_demoler()
	return {"ok": true, "estado": "preview_lista", "mensaje": "Tramo listo (%d tramos). Pulsa 'DEMOLER' para eliminar." % segs.size()}

func procesar_clic_boton_demoler_3d(pos_pantalla: Vector2, cam: Camera3D) -> Dictionary:
	if not is_instance_valid(_demoler_boton_3d) or not _demoler_boton_3d.visible or _demoler_tramo_segs.is_empty() or not is_instance_valid(cam):
		return {"consumido": false}
	var pos_w := _demoler_boton_3d.global_position
	if cam.is_position_behind(pos_w):
		return {"consumido": false}
	var p_scr := cam.unproject_position(pos_w)
	var vp_h := maxf(cam.get_viewport().get_visible_rect().size.y, 400.0)
	var half_w := vp_h * 0.13
	var half_h := vp_h * 0.055
	if absf(pos_pantalla.x - p_scr.x) <= half_w and absf(pos_pantalla.y - p_scr.y) <= half_h:
		return {"consumido": true}
	return {"consumido": false}

func _asegurar_recursos_particulas_demolicion() -> void:
	if _tex_polvo_demoler == null:
		var sz := 48
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 4173
		noise.frequency = 0.085
		noise.fractal_octaves = 3
		var c := Vector2(sz * 0.5, sz * 0.5)
		var inv_r := 1.0 / (sz * 0.48)
		for y in sz:
			for x in sz:
				var d := Vector2(x, y).distance_to(c) * inv_r
				var radial := clampf(1.0 - d, 0.0, 1.0)
				radial = radial * radial * (3.0 - 2.0 * radial)
				var n := 0.65 + 0.35 * noise.get_noise_2d(float(x), float(y))
				var a := clampf(radial * n * 0.92, 0.0, 1.0)
				var lum := clampf(0.82 + 0.18 * n, 0.72, 1.0)
				img.set_pixel(x, y, Color(lum, lum * 0.96, lum * 0.90, a))
		_tex_polvo_demoler = ImageTexture.create_from_image(img)

	if _mesh_polvo_demoler == null:
		_mesh_polvo_demoler = QuadMesh.new()
		_mesh_polvo_demoler.size = Vector2(3.2, 3.2)
		var mat_polvo := StandardMaterial3D.new()
		mat_polvo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_polvo.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat_polvo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat_polvo.vertex_color_use_as_albedo = true
		mat_polvo.albedo_texture = _tex_polvo_demoler
		mat_polvo.roughness = 1.0
		mat_polvo.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mesh_polvo_demoler.material = mat_polvo

	if _mesh_terron_demoler == null:
		_mesh_terron_demoler = BoxMesh.new()
		_mesh_terron_demoler.size = Vector3(0.28, 0.19, 0.24)
		var mat_terron := StandardMaterial3D.new()
		mat_terron.vertex_color_use_as_albedo = true
		mat_terron.roughness = 0.96
		mat_terron.metallic = 0.0
		_mesh_terron_demoler.material = mat_terron

func _emitir_particulas_demolicion_tramo(puntos_muestra: Array[Vector3]) -> void:
	if puntos_muestra.is_empty() or not is_inside_tree():
		return
	_asegurar_recursos_particulas_demolicion()

	# Limitar a 5 focos distribuidos para mantener bajo costo en móvil/desktop
	var focos: Array[Vector3] = []
	var n := puntos_muestra.size()
	if n <= 5:
		focos = puntos_muestra
	else:
		for i in 5:
			var idx := int(round(float(i) * float(n - 1) / 4.0))
			focos.append(puntos_muestra[idx])

	var contenedor_fx := Node3D.new()
	contenedor_fx.name = "FXDemolicionTierra"
	add_child(contenedor_fx)

	var grad_polvo := Gradient.new()
	grad_polvo.offsets = PackedFloat32Array([0.0, 0.2, 0.65, 1.0])
	grad_polvo.colors = PackedColorArray([
		Color(0.50, 0.41, 0.31, 0.0),
		Color(0.47, 0.38, 0.28, 0.62),
		Color(0.40, 0.33, 0.25, 0.34),
		Color(0.35, 0.29, 0.23, 0.0)
	])

	var grad_terron := Gradient.new()
	grad_terron.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	grad_terron.colors = PackedColorArray([
		Color(0.38, 0.29, 0.20, 1.0),
		Color(0.30, 0.23, 0.16, 1.0),
		Color(0.24, 0.19, 0.14, 0.0)
	])

	var curva_polvo := Curve.new()
	curva_polvo.add_point(Vector2(0.0, 0.55))
	curva_polvo.add_point(Vector2(0.35, 1.15))
	curva_polvo.add_point(Vector2(1.0, 1.95))

	var curva_terron := Curve.new()
	curva_terron.add_point(Vector2(0.0, 1.1))
	curva_terron.add_point(Vector2(0.75, 0.9))
	curva_terron.add_point(Vector2(1.0, 0.15))

	for pos_foco in focos:
		var polvo := CPUParticles3D.new()
		polvo.position = pos_foco + Vector3(0.0, 0.35, 0.0)
		polvo.mesh = _mesh_polvo_demoler
		polvo.amount = 14
		polvo.lifetime = 1.15
		polvo.one_shot = true
		polvo.explosiveness = 0.82
		polvo.randomness = 0.4
		polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		polvo.emission_box_extents = Vector3(3.2, 0.35, 3.2)
		polvo.direction = Vector3(0.0, 1.0, 0.0)
		polvo.spread = 58.0
		polvo.gravity = Vector3(0.0, -0.6, 0.0)
		polvo.initial_velocity_min = 2.2
		polvo.initial_velocity_max = 5.0
		polvo.damping_min = 2.2
		polvo.damping_max = 3.4
		polvo.scale_amount_min = 0.75
		polvo.scale_amount_max = 1.35
		polvo.scale_amount_curve = curva_polvo
		polvo.color_ramp = grad_polvo
		contenedor_fx.add_child(polvo)
		polvo.emitting = true

		var terrones := CPUParticles3D.new()
		terrones.position = pos_foco + Vector3(0.0, 0.25, 0.0)
		terrones.mesh = _mesh_terron_demoler
		terrones.amount = 10
		terrones.lifetime = 0.85
		terrones.one_shot = true
		terrones.explosiveness = 0.92
		terrones.randomness = 0.35
		terrones.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		terrones.emission_box_extents = Vector3(2.8, 0.25, 2.8)
		terrones.direction = Vector3(0.0, 1.0, 0.0)
		terrones.spread = 48.0
		terrones.gravity = Vector3(0.0, -15.0, 0.0)
		terrones.initial_velocity_min = 3.8
		terrones.initial_velocity_max = 7.8
		terrones.angular_velocity_min = -220.0
		terrones.angular_velocity_max = 220.0
		terrones.scale_amount_min = 0.55
		terrones.scale_amount_max = 1.35
		terrones.scale_amount_curve = curva_terron
		terrones.color_ramp = grad_terron
		contenedor_fx.add_child(terrones)
		terrones.emitting = true

	var t_limp := get_tree().create_timer(1.45)
	t_limp.timeout.connect(func():
		if is_instance_valid(contenedor_fx):
			contenedor_fx.queue_free()
	)

func confirmar_demolicion_tramo() -> Dictionary:
	if not road_container or not is_instance_valid(road_container) or _demoler_tramo_segs.is_empty():
		limpiar_preview_demolicion()
		return {"ok": false, "mensaje": "No hay tramo seleccionado para demoler."}
	var cant := 0
	var pts_revisar: Array[RoadPoint] = []
	var pts_fx: Array[Vector3] = []
	for seg in _demoler_tramo_segs:
		if not is_instance_valid(seg):
			continue
		var sp := seg.start_point
		var ep := seg.end_point
		if is_instance_valid(sp) and is_instance_valid(ep):
			pts_fx.append((sp.global_position + ep.global_position) * 0.5)
		if is_instance_valid(sp) and not (sp in pts_revisar):
			pts_revisar.append(sp)
		if is_instance_valid(ep) and not (ep in pts_revisar):
			pts_revisar.append(ep)
		if is_instance_valid(sp) and is_instance_valid(ep):
			_desconectar_puntos(sp, ep)
			cant += 1
	_emitir_particulas_demolicion_tramo(pts_fx)
	for rp in pts_revisar:
		if is_instance_valid(rp) and rp.prior_pt_init.is_empty() and rp.next_pt_init.is_empty():
			_puntos_creados.erase(rp)
			rp.queue_free()
	limpiar_preview_demolicion()
	road_container.update_edges()
	road_container.rebuild_segments(true)
	_actualizar_segmentos_trocha()
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	return {"ok": true, "cantidad": cant, "mensaje": "Tramo demolido (%d segmentos eliminados)." % cant}

func buscar_segmento_por_posicion(pos_mundo: Vector3, max_dist: float = 12.0) -> RoadSegment:
	if not road_container or not is_instance_valid(road_container):
		return null
	var mejor_seg: RoadSegment = null
	var mejor_dist := max_dist
	for obj in road_container.get_segments():
		var seg := obj as RoadSegment
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var local_p := seg.to_local(pos_mundo) if seg.is_inside_tree() else (pos_mundo - seg.position)
		var closest_local := seg.curve.get_closest_point(local_p)
		var closest_world := seg.to_global(closest_local) if seg.is_inside_tree() else (seg.position + closest_local)
		var d := Vector2(pos_mundo.x - closest_world.x, pos_mundo.z - closest_world.z).length()
		var ancho := _obtener_ancho_via_punto(seg.start_point) if is_instance_valid(seg.start_point) else 8.8
		var umbral := maxf(max_dist, ancho * 0.65)
		if d < umbral and d < mejor_dist:
			mejor_dist = d
			mejor_seg = seg
	return mejor_seg

func _instanciar_detalles_rurales_trocha(seg: RoadSegment) -> void:
	if _mallas_kit_trocha.is_empty() or not seg.curve:
		return
	var curve_len: float = seg.curve.get_baked_length()
	if curve_len < 4.0:
		return

	# No colocar estacones de potrero si el tramo es un viaducto elevado (> 1.8m)
	var off_s: float = float(seg.start_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.start_point) else 0.0
	var off_e: float = float(seg.end_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.end_point) else 0.0
	var det_existente := seg.get_node_or_null("DetallesTrocha3D") as Node3D
	if absf(off_s) > 1.8 or absf(off_e) > 1.8:
		if det_existente:
			seg.remove_child(det_existente)
			det_existente.queue_free()
		return

	var firma_det: String = "%.1f_%d" % [curve_len, int(seg.get_instance_id() % 997)]
	if det_existente and str(det_existente.get_meta("firma_det", "")) == firma_det:
		return
	if det_existente:
		seg.remove_child(det_existente)
		det_existente.queue_free()

	var cont := Node3D.new()
	cont.name = "DetallesTrocha3D"
	cont.set_meta("firma_det", firma_det)
	seg.add_child(cont)

	var w_start: float = _obtener_ancho_via_punto(seg.start_point) if is_instance_valid(seg.start_point) else 7.4
	var w_end: float = _obtener_ancho_via_punto(seg.end_point) if is_instance_valid(seg.end_point) else 7.4
	var paso_postes: float = 4.5
	var num_pasos: int = maxi(1, int(floor(curve_len / paso_postes)))

	for i in range(1, num_pasos):
		var s: float = float(i) * paso_postes
		var t: float = clampf(s / curve_len, 0.0, 1.0)
		var pt_c: Vector3 = seg.curve.sample_baked(s)
		var pt_next: Vector3 = seg.curve.sample_baked(minf(s + 0.35, curve_len))
		var fwd: Vector3 = (pt_next - pt_c).normalized()
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		var lat: Vector3 = seg._normal_for_offset(seg.curve, t).normalized()
		var up: Vector3 = lat.cross(fwd).normalized()
		if up.y < 0.0:
			up = -up
		var half_w: float = lerpf(w_start, w_end, t) * 0.5

		# Estacones de cerca rural a ambos lados de la trocha
		if _mallas_kit_trocha.has("Poste_Cerca_Rural"):
			var info_p: Dictionary = _mallas_kit_trocha["Poste_Cerca_Rural"]
			for signo_lado in [-1.0, 1.0]:
				var mi_p := MeshInstance3D.new()
				mi_p.mesh = info_p["mesh"]
				if info_p["material"]:
					mi_p.material_override = info_p["material"]
				var pos_p: Vector3 = pt_c + lat * (signo_lado * (half_w + 0.25)) - up * 0.12
				var basis_p := Basis(lat * signo_lado, up, fwd * signo_lado).orthonormalized()
				mi_p.transform = Transform3D(basis_p, pos_p)
				cont.add_child(mi_p)

		# Rocas andinas sueltas en las orillas cada 2 pasos
		if (i % 2 == 0) and _mallas_kit_trocha.has("Roca_Orilla_Trocha"):
			var info_r: Dictionary = _mallas_kit_trocha["Roca_Orilla_Trocha"]
			var signo_roca: float = 1.0 if ((i + int(seg.get_instance_id())) % 2 == 0) else -1.0
			var mi_r := MeshInstance3D.new()
			mi_r.mesh = info_r["mesh"]
			if info_r["material"]:
				mi_r.material_override = info_r["material"]
			var esc_r: float = 0.75 + float((i * 37) % 5) * 0.10
			var pos_r: Vector3 = pt_c + lat * (signo_roca * (half_w - 0.15)) - up * 0.05
			var basis_r := Basis(lat, up, fwd).orthonormalized().scaled(Vector3(esc_r, esc_r, esc_r))
			mi_r.transform = Transform3D(basis_r, pos_r)
			cont.add_child(mi_r)

	# Cabezal de alcantarilla rústica de drenaje a mitad de tramos largos (> 14m)
	if curve_len >= 14.0 and _mallas_kit_trocha.has("Alcantarilla_Rustica"):
		var info_a: Dictionary = _mallas_kit_trocha["Alcantarilla_Rustica"]
		var s_mid: float = curve_len * 0.5
		var pt_m: Vector3 = seg.curve.sample_baked(s_mid)
		var pt_m2: Vector3 = seg.curve.sample_baked(minf(s_mid + 0.35, curve_len))
		var fwd_m: Vector3 = (pt_m2 - pt_m).normalized()
		var lat_m: Vector3 = seg._normal_for_offset(seg.curve, 0.5).normalized()
		var up_m: Vector3 = lat_m.cross(fwd_m).normalized()
		if up_m.y < 0.0:
			up_m = -up_m
		var half_wm: float = lerpf(w_start, w_end, 0.5) * 0.5
		var mi_a := MeshInstance3D.new()
		mi_a.mesh = info_a["mesh"]
		if info_a["material"]:
			mi_a.material_override = info_a["material"]
		var pos_a: Vector3 = pt_m + lat_m * (half_wm + 0.18) - up_m * 0.35
		var basis_a := Basis(lat_m, up_m, fwd_m).orthonormalized()
		mi_a.transform = Transform3D(basis_a, pos_a)
		cont.add_child(mi_a)

# ── TERRAFORMADO: NIVELACIÓN DEL TERRENO BAJO LAS CARRETERAS ────────

func obtener_segmentos_de_punto(rp: RoadPoint) -> Array:
	var res: Array = []
	if not rp or not is_instance_valid(rp) or not road_container:
		return res
	var segs = road_container.get_segments() if road_container.has_method("get_segments") else []
	for seg in segs:
		if seg.start_point == rp or seg.end_point == rp:
			res.append(seg)
	return res

func adaptar_terreno_en_tramo(segmentos: Array) -> bool:
	if not controlador_terreno or not is_instance_valid(controlador_terreno):
		return false
	var terrain = (controlador_terreno as ControladorTerreno).terrain
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return false
	var modificado := false
	for seg in segmentos:
		var s = seg as RoadSegment
		if not s or not is_instance_valid(s) or not s.curve:
			continue
		if _nivelar_segmento(s, terrain, true):
			modificado = true
	if modificado:
		terrain.data.update_maps(3)
		terrain.data.calc_height_range()
		if (controlador_terreno as ControladorTerreno).has_signal("terreno_modificado"):
			(controlador_terreno as ControladorTerreno).terreno_modificado.emit()
	if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
		equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	return modificado

func _segmento_tiene_tunel(seg: RoadSegment) -> bool:
	if equipamiento_controller and equipamiento_controller.has_method("obtener_tramos_tunel_segmento"):
		return not equipamiento_controller.obtener_tramos_tunel_segmento(seg).is_empty()
	return false

func nivelar_terreno_para_punto(rp: RoadPoint) -> void:
	if not is_instance_valid(rp):
		return
	nivelar_terreno_para_puntos([rp])

func nivelar_terreno_para_puntos(puntos: Array) -> void:
	if puntos.is_empty() or not controlador_terreno or not is_instance_valid(controlador_terreno):
		return
	var terrain = (controlador_terreno as ControladorTerreno).terrain
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	if not road_container or not is_instance_valid(road_container):
		return
	var puntos_set: Dictionary = {}
	for obj in puntos:
		if is_instance_valid(obj):
			puntos_set[obj] = true
	if puntos_set.is_empty():
		return
	var segs = road_container.get_segments()
	if segs.is_empty():
		return
	var modificado := false
	for seg in segs:
		if not is_instance_valid(seg) or not seg.curve:
			continue
		if not (puntos_set.has(seg.start_point) or puntos_set.has(seg.end_point)):
			continue
		var off_start := float(seg.start_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.start_point) else 0.0
		var off_end := float(seg.end_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.end_point) else 0.0
		if not _segmento_tiene_tunel(seg) and (absf(off_start) >= 1.2 or absf(off_end) >= 1.2):
			continue
		if _nivelar_segmento(seg, terrain, false):
			modificado = true
	if modificado:
		terrain.data.update_maps(3)
		terrain.data.calc_height_range()
		if (controlador_terreno as ControladorTerreno).has_signal("terreno_modificado"):
			(controlador_terreno as ControladorTerreno).terreno_modificado.emit()


func nivelar_terreno_bajo_carreteras() -> void:
	if not controlador_terreno or not is_instance_valid(controlador_terreno):
		return
	var terrain = (controlador_terreno as ControladorTerreno).terrain
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	if not road_container or not is_instance_valid(road_container):
		return
		
	var segs = road_container.get_segments()
	if segs.is_empty():
		return
		
	var modificado := false
	for seg in segs:
		if not is_instance_valid(seg) or not seg.curve:
			continue
		# No deformar el terreno automáticamente bajo viaductos elevados (pero sí proteger túneles)
		var off_start := float(seg.start_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.start_point) else 0.0
		var off_end := float(seg.end_point.get_meta("offset_y", 0.0)) if is_instance_valid(seg.end_point) else 0.0
		if not _segmento_tiene_tunel(seg) and (absf(off_start) >= 1.2 or absf(off_end) >= 1.2):
			continue
		if _nivelar_segmento(seg, terrain, false):
			modificado = true
			
	if modificado:
		terrain.data.update_maps(3) # Actualizar alturas (0) + mapa de control/huecos (1)
		terrain.data.calc_height_range()
		if (controlador_terreno as ControladorTerreno).has_signal("terreno_modificado"):
			(controlador_terreno as ControladorTerreno).terreno_modificado.emit()
		if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
			equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()

## Sincroniza únicamente los huecos de colisión física en túneles después de esculpir montañas
## sin aplastar ni deformar las elevaciones creadas por el usuario sobre la carretera.
func sincronizar_huecos_colision_tuneles() -> void:
	if not controlador_terreno or not is_instance_valid(controlador_terreno):
		return
	var terrain = (controlador_terreno as ControladorTerreno).terrain
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	if not road_container or not is_instance_valid(road_container):
		return
	var segs = road_container.get_segments()
	if segs.is_empty():
		return
	var modificado := false
	_ultimo_altura_boca_modificada = false
	var modifico_altura_boca := false
	for seg in segs:
		if not is_instance_valid(seg) or not seg.curve:
			continue
		if _nivelar_segmento(seg, terrain, false, true):
			modificado = true
			if _ultimo_altura_boca_modificada:
				modifico_altura_boca = true
	if modificado:
		terrain.data.update_maps(3 if modifico_altura_boca else 1, true, modifico_altura_boca)
		if modifico_altura_boca:
			terrain.data.calc_height_range()

func _flatten_curve(curve: Curve3D, normalization_value: float) -> void:
	for i in range(curve.point_count):
		var pos: Vector3 = curve.get_point_position(i)
		var pos_in: Vector3 = curve.get_point_in(i)
		var pos_out: Vector3 = curve.get_point_out(i)
		pos.y /= normalization_value 
		pos_in.y /= normalization_value 
		pos_out.y /= normalization_value 
		curve.set_point_position(i, pos)
		curve.set_point_in(i, pos_in)
		curve.set_point_out(i, pos_out)

func _obtener_ancho_via_punto(rp: RoadPoint) -> float:
	var n_lanes = rp.lanes.size() if rp.lanes.size() > 0 else rp.traffic_dir.size()
	return rp.gutter_profile.x * 2.0 + rp.shoulder_width_l + rp.shoulder_width_r + rp.lane_width * n_lanes

func _nivelar_segmento(seg: RoadSegment, terrain: Terrain3D, forzar_adaptacion: bool = false, solo_huecos: bool = false) -> bool:
	var curve: Curve3D = seg.curve
	if not curve or curve.get_baked_length() <= 0.001:
		return false
		
	var start_width := _obtener_ancho_via_punto(seg.start_point)
	var end_width := _obtener_ancho_via_punto(seg.end_point)
	var vertex_spacing: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0

	var edge_margin := 1.1
	var edge_falloff := 4.5
	var offset_y := -0.08 # Nivelar a 8 cm por debajo del borde superior de la calzada

	# Curva aplanada para proyección precisa en el plano XZ sin sesgo de altura 3D
	var flattened_curve: Curve3D = curve.duplicate(true)
	var norm_factor := 10000.0
	_flatten_curve(flattened_curve, norm_factor)

	# Bounding Box ampliado para abarcar calzada, bermas y taludes
	var offsets := Vector3(edge_margin + edge_falloff + 2.0, 0.0, edge_margin + edge_falloff + 2.0)
	var aabb: AABB
	if is_instance_valid(seg.road_mesh) and seg.road_mesh.mesh:
		aabb = seg.road_mesh.global_transform * seg.road_mesh.get_aabb()
	else:
		aabb = AABB(seg.start_point.global_position, Vector3.ZERO).expand(seg.end_point.global_position)
	var aabb_min := aabb.position - offsets
	var aabb_max := aabb.position + aabb.size + offsets

	# Alinear límites a la cuadrícula de vértices de Terrain3D
	var min_xz := Vector3(aabb_min.x, 0.0, aabb_min.z).snapped(Vector3(vertex_spacing, 0.0, vertex_spacing))
	var max_xz := Vector3(aabb_max.x, 0.0, aabb_max.z).snapped(Vector3(vertex_spacing, 0.0, vertex_spacing)) + Vector3(vertex_spacing, 0.0, vertex_spacing)

	var world_to_local := seg.global_transform.inverse()
	var curve_len := flattened_curve.get_baked_length()
	var tramos_tunel: Array = []
	if equipamiento_controller and equipamiento_controller.has_method("obtener_tramos_tunel_segmento"):
		tramos_tunel = equipamiento_controller.obtener_tramos_tunel_segmento(seg)
	var portal_hole_half := maxf(1.8 * vertex_spacing, 1.8)
	var modificado := false

	# Bucle sobre cada vértice de la cuadrícula: elimina por completo el traspaso o aletas de terreno
	var x := min_xz.x
	while x <= max_xz.x:
		var z := min_xz.z
		while z <= max_xz.z:
			var world_pos := Vector3(x, 0.0, z)
			if terrain.data.has_regionp(world_pos):
				var local_pos := world_to_local * world_pos
				var closest_offset := flattened_curve.get_closest_offset(local_pos)

				# Ignorar vértices más allá de los extremos del segmento
				var descartar := false
				if closest_offset <= 0.001:
					var off_start := world_pos - seg.start_point.global_position
					var z_dist := absf(seg.start_point.global_transform.basis.z.dot(off_start))
					if z_dist > vertex_spacing:
						descartar = true
				elif closest_offset >= curve_len - 0.001:
					var off_end := world_pos - seg.end_point.global_position
					var z_dist := absf(seg.end_point.global_transform.basis.z.dot(off_end))
					if z_dist > vertex_spacing:
						descartar = true

				if not descartar:
					var curve_pt := flattened_curve.sample_baked(closest_offset)
					curve_pt.y *= norm_factor
					var world_curve_pt := seg.global_transform * curve_pt

					var sample_pos := clampf(closest_offset / curve_len, 0.0, 1.0)
					var lateral_basis: Vector3 = seg.global_transform.basis * seg._normal_for_offset(seg.curve, sample_pos)
					var lat_horizontal := Vector2(lateral_basis.x, lateral_basis.z)
					var lat_len_sq := lat_horizontal.length_squared()

					if lat_len_sq > 0.0001:
						var lat_offset := Vector2(x - world_curve_pt.x, z - world_curve_pt.z).dot(lat_horizontal) / lat_len_sq
						var width := lerpf(start_width, end_width, sample_pos)
						var half_w := width * 0.5
						var lat_dist := absf(lat_offset)

						var road_lat_offset := clampf(lat_offset, -half_w, half_w)
						var target_road_bed := world_curve_pt.y + lateral_basis.y * road_lat_offset + offset_y

						var curr_h = terrain.data.get_height(world_pos)
						if not is_nan(curr_h):
							var manejado_por_tunel := false
							if not tramos_tunel.is_empty():
								manejado_por_tunel = _aplicar_regla_vertice_tunel(terrain, world_pos, closest_offset, lat_dist, half_w, vertex_spacing, portal_hole_half, target_road_bed, curr_h, tramos_tunel)
								if manejado_por_tunel:
									# _aplicar_regla_vertice_tunel devuelve true cuando gestionó este vértice (con o sin cambio)
									if _ultimo_cambio_tunel:
										modificado = true
							if not manejado_por_tunel:
								if terrain.data.get_control_hole(world_pos):
									terrain.data.set_control_hole(world_pos, false)
									modificado = true
								if solo_huecos and not tramos_tunel.is_empty():
									if _limpiar_boca_portal_si_corresponde(terrain, world_pos, closest_offset, lat_dist, half_w, target_road_bed, curr_h, tramos_tunel):
										modificado = true
										_ultimo_altura_boca_modificada = true
								elif not solo_huecos:
									# Si la montaña supera los 12.0m por encima de la vía, conservar la montaña intacta para generar túnel
									var es_montana_tunel: bool = (curr_h >= target_road_bed + 12.0)
									# Si la vía va en viaducto (umbral_altura_puente+ sobre el terreno), no rellenar el valle salvo que se fuerce
									var es_valle_puente: bool = (not forzar_adaptacion) and (target_road_bed - curr_h >= umbral_altura_puente)
									if not es_montana_tunel and not es_valle_puente:
										if lat_dist <= half_w + edge_margin:
											if absf(curr_h - target_road_bed) > 0.02:
												terrain.data.set_height(world_pos, target_road_bed)
												modificado = true
										elif lat_dist <= half_w + edge_margin + edge_falloff:
											var factor: float = (lat_dist - (half_w + edge_margin)) / edge_falloff
											var desired := lerpf(target_road_bed, curr_h, factor)
											if absf(curr_h - desired) > 0.02:
												terrain.data.set_height(world_pos, desired)
												modificado = true

			z += vertex_spacing
		x += vertex_spacing

	return modificado

var _ultimo_cambio_tunel: bool = false
var _ultimo_altura_boca_modificada: bool = false

## Limpia la tierra que invade la calzada delante de las bocas del portal existente
## (con transición lateral suave hacia las aletas) sin aplastar la montaña sobre el túnel.
func _limpiar_boca_portal_si_corresponde(terrain: Terrain3D, world_pos: Vector3, closest_offset: float, lat_dist: float, half_w: float, target_road_bed: float, curr_h: float, tramos_tunel: Array) -> bool:
	var borde_calzada := half_w + 1.15
	var borde_talud := half_w + 4.5
	if lat_dist > borde_talud or curr_h <= target_road_bed + 0.02:
		return false
	for t in tramos_tunel:
		if not bool(t.get("elevado", true)):
			continue
		var s_ini := float(t["s_inicio"])
		var s_fin := float(t["s_fin"])
		var dist_fuera := -1.0
		if bool(t["portal_entrada"]) and closest_offset >= (s_ini - 12.0) and closest_offset < (s_ini - 0.85):
			dist_fuera = (s_ini - 0.85) - closest_offset
		elif bool(t["portal_salida"]) and closest_offset > (s_fin + 0.85) and closest_offset <= (s_fin + 12.0):
			dist_fuera = closest_offset - (s_fin + 0.85)
		if dist_fuera >= 0.0 and curr_h < (target_road_bed + 7.2):
			var deseado := target_road_bed
			if lat_dist > borde_calzada:
				var f_lat := (lat_dist - borde_calzada) / maxf(borde_talud - borde_calzada, 0.1)
				deseado = lerpf(target_road_bed, curr_h, f_lat)
			if curr_h > deseado + 0.02:
				terrain.data.set_height(world_pos, deseado)
				return true
	return false

## Protege la montaña y el interior del túnel sin deformarla:
## - No modifica alturas de la montaña dentro del tramo de túnel.
## - Desactiva colisión física en Terrain3D solo en la franja interior transitable cuando la montaña cruza el gálibo
##   (terreno_pincel.gdshader mantiene la cima sólida y recorta únicamente el volumen interior del túnel).
func _aplicar_regla_vertice_tunel(terrain: Terrain3D, world_pos: Vector3, closest_offset: float, lat_dist: float, half_w: float, vertex_spacing: float, _portal_hole_half: float, target_road_bed: float, curr_h: float, tramos_tunel: Array) -> bool:
	_ultimo_cambio_tunel = false
	# Proteger la montaña solo a partir del interior de la fachada del portal (+0.85m hacia adentro),
	# permitiendo que la calzada justo frente al umbral (hasta -0.85m) quede nivelada sin muros de pasto.
	var margen_boca := 0.85
	var escala_x := maxf(half_w / 3.6, 0.5)
	var hole_open_half := (4.35 + 1.30) * escala_x

	for t in tramos_tunel:
		if not bool(t.get("elevado", true)):
			continue
		var s_ini := float(t["s_inicio"])
		var s_fin := float(t["s_fin"])
		var s_col_ini := s_ini - (margen_boca if bool(t["portal_entrada"]) else 0.0)
		var s_col_fin := s_fin + (margen_boca if bool(t["portal_salida"]) else 0.0)

		if closest_offset >= s_col_ini and closest_offset <= s_col_fin:
			var requiere_hueco_colision := (lat_dist <= hole_open_half) and (curr_h > target_road_bed + 0.25)
			if bool(terrain.data.get_control_hole(world_pos)) != requiere_hueco_colision:
				terrain.data.set_control_hole(world_pos, requiere_hueco_colision)
				_ultimo_cambio_tunel = true
			return true

	return false

func finalizar_tramo_actual() -> void:
	_ultimo_road_point = null
	_punto_origen_conexion = null
	punto_destino_union = null
	preview_fija_activa = false
	if _malla_ghost_calzada:
		_malla_ghost_calzada.visible = false
	if _marcador_seleccion_conexion:
		_marcador_seleccion_conexion.visible = false
	if _linea_instance:
		_linea_instance.visible = false
	_actualizar_orientaciones_y_curvaturas()
	if road_container:
		road_container.update_edges()
		road_container.rebuild_segments(true)
	nivelar_terreno_bajo_carreteras()
	tramo_finalizado.emit()

func deshacer_ultimo_punto() -> void:
	if _historial_acciones.is_empty():
		# Fallback por si acaso la lista de historial estuviera vacía pero hay puntos
		if not _puntos_creados.is_empty():
			var rp = _puntos_creados.pop_back()
			if is_instance_valid(rp):
				if rp.is_prior_connected():
					rp.disconnect_roadpoint(RoadPoint.PointInit.PRIOR, RoadPoint.PointInit.NEXT)
				rp.queue_free()
			_ultimo_road_point = _puntos_creados.back() if not _puntos_creados.is_empty() else null
			if road_container:
				road_container.update_edges()
				_actualizar_orientaciones_y_curvaturas()
				road_container.rebuild_segments(true)
				nivelar_terreno_bajo_carreteras()
			carretera_actualizada.emit()
		return

	var accion = _historial_acciones.pop_back()
	if accion is RoadPoint:
		var rp = accion as RoadPoint
		if is_instance_valid(rp):
			var idx = _puntos_creados.find(rp)
			if idx != -1:
				_puntos_creados.remove_at(idx)
			if rp.is_prior_connected():
				rp.disconnect_roadpoint(RoadPoint.PointInit.PRIOR, RoadPoint.PointInit.NEXT)
			if rp.is_next_connected():
				rp.disconnect_roadpoint(RoadPoint.PointInit.NEXT, RoadPoint.PointInit.PRIOR)
			rp.queue_free()
	elif accion is Dictionary:
		var puntos_a_eliminar: Array = accion.get("puntos", [])
		for rp in puntos_a_eliminar:
			if is_instance_valid(rp):
				var idx = _puntos_creados.find(rp)
				if idx != -1:
					_puntos_creados.remove_at(idx)
				if rp.is_prior_connected():
					rp.disconnect_roadpoint(RoadPoint.PointInit.PRIOR, RoadPoint.PointInit.NEXT)
				if rp.is_next_connected():
					rp.disconnect_roadpoint(RoadPoint.PointInit.NEXT, RoadPoint.PointInit.PRIOR)
				rp.queue_free()

		var p_prev = accion.get("prev_modificado", null)
		if is_instance_valid(p_prev) and accion.has("pos_original_prev") and accion["pos_original_prev"] != Vector3.ZERO:
			p_prev.global_position = accion["pos_original_prev"]

	if not _puntos_creados.is_empty():
		_ultimo_road_point = _puntos_creados.back()
	else:
		_ultimo_road_point = null

	if road_container:
		road_container.update_edges()
		_actualizar_orientaciones_y_curvaturas()
		road_container.rebuild_segments(true)
		nivelar_terreno_bajo_carreteras()
	carretera_actualizada.emit()

func limpiar_todas_las_carreteras() -> void:
	for rp in _puntos_creados:
		if is_instance_valid(rp):
			if rp.get_parent() == road_container:
				road_container.remove_child(rp)
			rp.queue_free()
	_puntos_creados.clear()
	if road_container and is_instance_valid(road_container):
		for child in road_container.get_children().duplicate():
			if child is RoadPoint or child is RoadIntersection or child is RoadSegment or child.is_in_group("rotonda_islas"):
				road_container.remove_child(child)
				child.queue_free()
	_historial_acciones.clear()
	_ultimo_road_point = null
	cruce_seleccionado = null
	ramal_cruce_seleccionado = null
	punto_carretera_seleccionado = null
	if _linea_instance:
		_linea_instance.visible = false
	if road_container:
		road_container.rebuild_segments(true)
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()

func crear_rotonda(pos_mundo: Vector3, radio: float = 18.0, num_salidas: int = -1, config_extra: Dictionary = {}) -> Dictionary:
	if not road_container:
		return {"exito": false}
	var centro := _ajustar_altura_a_terreno(pos_mundo)
	var cfg := obtener_config_rotonda_actual(radio, num_salidas, config_extra)
	var salidas: Array = cfg["salidas"]
	var rps_ext: Array[RoadPoint] = []
	var todos_rps: Array[RoadPoint] = []
	_contador_rotonda_id += 1
	var rot_id := "rot_%d_%d" % [_contador_rotonda_id, Time.get_ticks_msec() % 10000]
	var base_idx := _puntos_creados.size() + 1

	# No crear RoadPoints huérfanos ("vía invisible") en las salidas: la rotonda queda limpia
	# y los puntos se crean únicamente cuando el usuario conecta una carretera a una salida.
	var isla := _crear_isla_rotonda_procedural(centro, cfg, rot_id)
	_actualizar_orientaciones_y_curvaturas()
	road_container.rebuild_segments(true)
	if equipamiento_controller and equipamiento_controller.has_method("actualizar_puentes_y_tuneles_automaticos"):
		equipamiento_controller.actualizar_puentes_y_tuneles_automaticos()
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	return {"exito": true, "centro": centro, "isla": isla, "puntos": todos_rps, "accesos": rps_ext, "config": cfg}

func _configurar_roadpoint_salida_rotonda(rp: RoadPoint, s_dict: Dictionary) -> void:
	var n_ent: int = clampi(int(s_dict.get("carriles_entrada", 1)), 0, 4)
	var n_sal: int = clampi(int(s_dict.get("carriles_salida", 1)), 0, 4)
	if n_ent + n_sal <= 0:
		n_sal = 1
	var n_tot: int = n_ent + n_sal
	var ancho_s: float = float(s_dict.get("ancho", maxf(4.4, float(n_tot) * 3.8 + 0.6)))
	var dirs: Array[RoadPoint.LaneDir] = []
	for _k in range(n_ent):
		dirs.append(RoadPoint.LaneDir.REVERSE)
	for _k in range(n_sal):
		dirs.append(RoadPoint.LaneDir.FORWARD)
	rp.traffic_dir = dirs
	rp.lane_width = maxf(3.5, ancho_s / float(n_tot))
	# Sin bermas/hombros extra en la boca de la rotonda para que el ancho calce exacto con el brazo
	rp.shoulder_width_l = 0.0
	rp.shoulder_width_r = 0.0
	rp.gutter_profile = Vector2(0.0, 0.0)
	rp.assign_lanes()

func _crear_isla_rotonda_procedural(centro: Vector3, config_raw: Dictionary, rot_id: String = "") -> Node3D:
	if not road_container:
		return null
	var cfg := GeneradorRotondaProcedural.normalizar_config(config_raw)
	if rot_id.is_empty():
		_contador_rotonda_id += 1
		rot_id = "rot_%d_%d" % [_contador_rotonda_id, Time.get_ticks_msec() % 10000]
	var isla := Node3D.new()
	isla.name = "IslaRotonda_%d" % (_puntos_creados.size())
	isla.add_to_group("rotonda_islas")
	isla.set_meta("rotonda_id", rot_id)
	isla.set_meta("radio_anillo", float(cfg["radio_anillo"]))
	isla.set_meta("salidas", int(cfg["num_salidas"]))
	isla.set_meta("carriles_anillo", int(cfg["carriles_anillo"]))
	isla.set_meta("ancho_carril", float(cfg["ancho_carril"]))
	isla.set_meta("rotonda_config", cfg.duplicate(true))
	road_container.add_child(isla)
	isla.global_position = centro

	var malla := GeneradorRotondaProcedural.construir_rotonda(cfg, false, true)
	isla.add_child(malla)
	return isla

func buscar_rotonda_cercana(pos_mundo: Vector3, radio_extra: float = 4.0) -> Node3D:
	if not road_container or not is_instance_valid(road_container):
		return null
	var mejor: Node3D = null
	var mejor_dist := INF
	for child in road_container.get_children():
		if not (child is Node3D) or not child.is_in_group("rotonda_islas") or child.is_queued_for_deletion():
			continue
		var r_out := float((child.get_meta("rotonda_config", {}) as Dictionary).get("radio_out", float(child.get_meta("radio_anillo", 18.0)) + 5.0))
		var d := Vector2(pos_mundo.x - child.global_position.x, pos_mundo.z - child.global_position.z).length()
		if d <= r_out + radio_extra and d < mejor_dist:
			mejor_dist = d
			mejor = child as Node3D
	return mejor

func seleccionar_rotonda(isla: Node3D) -> void:
	if not is_instance_valid(isla) or not isla.is_in_group("rotonda_islas"):
		deseleccionar_rotonda()
		return
	rotonda_seleccionada = isla
	_actualizar_marcador_rotonda_seleccionada()
	var cfg: Dictionary = isla.get_meta("rotonda_config", {}) if isla.has_meta("rotonda_config") else obtener_config_rotonda_actual(float(isla.get_meta("radio_anillo", 18.0)), int(isla.get_meta("salidas", 4)))
	rotonda_seleccionada_cambiada.emit(isla, cfg.duplicate(true))

func deseleccionar_rotonda() -> void:
	rotonda_seleccionada = null
	if is_instance_valid(_marcador_rotonda_seleccionada):
		_marcador_rotonda_seleccionada.visible = false
	if is_instance_valid(_nodo_labels_salidas_rotonda):
		_nodo_labels_salidas_rotonda.visible = false
	rotonda_seleccionada_cambiada.emit(null, {})

func _actualizar_marcador_rotonda_seleccionada() -> void:
	if not is_instance_valid(rotonda_seleccionada):
		if is_instance_valid(_marcador_rotonda_seleccionada):
			_marcador_rotonda_seleccionada.visible = false
		if is_instance_valid(_nodo_labels_salidas_rotonda):
			_nodo_labels_salidas_rotonda.visible = false
		return
	if not is_instance_valid(_marcador_rotonda_seleccionada):
		_marcador_rotonda_seleccionada = MeshInstance3D.new()
		_marcador_rotonda_seleccionada.name = "MarcadorRotondaSeleccionada"
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.95, 0.72, 0.22, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 12
		_marcador_rotonda_seleccionada.material_override = mat
		add_child(_marcador_rotonda_seleccionada)
	var cfg: Dictionary = rotonda_seleccionada.get_meta("rotonda_config", {})
	var r_out := float(cfg.get("radio_out", float(rotonda_seleccionada.get_meta("radio_anillo", 18.0)) + 4.5))
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(2.0, r_out - 0.35)
	torus.outer_radius = r_out + 0.55
	torus.rings = 48
	torus.ring_segments = 6
	_marcador_rotonda_seleccionada.mesh = torus
	_marcador_rotonda_seleccionada.global_position = rotonda_seleccionada.global_position + Vector3(0.0, 0.35, 0.0)
	_marcador_rotonda_seleccionada.visible = true

	# Labels 3D numerados en cada salida para identificarlas fácilmente al editar
	if is_instance_valid(_nodo_labels_salidas_rotonda):
		_nodo_labels_salidas_rotonda.queue_free()
	_nodo_labels_salidas_rotonda = Node3D.new()
	_nodo_labels_salidas_rotonda.name = "LabelsSalidasRotonda"
	add_child(_nodo_labels_salidas_rotonda)
	var fuente_lbl: Font = null
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		fuente_lbl = load("res://recursos/fonts/Moderniz.otf") as Font
	var salidas: Array = cfg.get("salidas", [])
	var centro_rot := rotonda_seleccionada.global_position
	for i in range(salidas.size()):
		var s_dict: Dictionary = salidas[i]
		var info := GeneradorRotondaProcedural.obtener_info_salida(cfg, s_dict)
		var rad: Vector3 = info["rad"]
		var long_acc: float = float(s_dict.get("longitud_acceso", 11.5))
		var lbl := Label3D.new()
		lbl.text = "%d" % (i + 1)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.render_priority = 15
		lbl.font_size = 76
		lbl.outline_size = 18
		lbl.pixel_size = 0.045
		lbl.modulate = Color(1.0, 0.80, 0.28, 1.0)
		lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.96)
		if fuente_lbl:
			lbl.font = fuente_lbl
		_nodo_labels_salidas_rotonda.add_child(lbl)
		lbl.global_position = centro_rot + rad * (r_out + long_acc * 0.52) + Vector3(0.0, 2.4, 0.0)

func _obtener_puntos_de_rotonda(rot_id: String, idx_salida: int = -1) -> Array[RoadPoint]:
	var res: Array[RoadPoint] = []
	for rp in _puntos_creados:
		if not is_instance_valid(rp) or rp.is_queued_for_deletion():
			continue
		if str(rp.get_meta("rotonda_id", "")) != rot_id:
			continue
		if idx_salida >= 0 and int(rp.get_meta("rotonda_salida_idx", -1)) != idx_salida:
			continue
		res.append(rp)
	return res

func actualizar_rotonda_seleccionada(config_nueva: Dictionary) -> Dictionary:
	if not is_instance_valid(rotonda_seleccionada) or not road_container:
		return {}
	var isla := rotonda_seleccionada
	var centro := isla.global_position
	var rot_id := str(isla.get_meta("rotonda_id", ""))
	var cfg := GeneradorRotondaProcedural.normalizar_config(config_nueva)

	for hijo in isla.get_children():
		hijo.queue_free()
	var malla := GeneradorRotondaProcedural.construir_rotonda(cfg, false, true)
	isla.add_child(malla)
	isla.set_meta("radio_anillo", float(cfg["radio_anillo"]))
	isla.set_meta("salidas", int(cfg["num_salidas"]))
	isla.set_meta("carriles_anillo", int(cfg["carriles_anillo"]))
	isla.set_meta("ancho_carril", float(cfg["ancho_carril"]))
	isla.set_meta("rotonda_config", cfg.duplicate(true))

	if not rot_id.is_empty():
		var salidas: Array = cfg["salidas"]
		# Solo sincronizar RoadPoints que YA tengan una vía conectada; eliminar los huérfanos
		for i in range(salidas.size()):
			var s_dict: Dictionary = salidas[i]
			var info := GeneradorRotondaProcedural.obtener_info_salida(cfg, s_dict)
			var rad: Vector3 = info["rad"]
			var par := _obtener_puntos_de_rotonda(rot_id, i)
			for rp in par:
				var esta_conectado: bool = not rp.prior_pt_init.is_empty() or not rp.next_pt_init.is_empty()
				if bool(rp.get_meta("rotonda_es_in", false)) or not esta_conectado:
					_puntos_creados.erase(rp)
					rp.queue_free()
				else:
					rp.global_position = centro + info["pos_ext"]
					rp.global_transform.basis = Basis.looking_at(-rad, Vector3.UP)
					_configurar_roadpoint_salida_rotonda(rp, s_dict)

		var todos := _obtener_puntos_de_rotonda(rot_id)
		for rp in todos:
			if int(rp.get_meta("rotonda_salida_idx", 0)) >= salidas.size():
				_puntos_creados.erase(rp)
				rp.queue_free()

	_actualizar_orientaciones_y_curvaturas()
	road_container.rebuild_segments(true)
	_actualizar_marcador_rotonda_seleccionada()
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	rotonda_seleccionada_cambiada.emit(isla, cfg.duplicate(true))
	return cfg

func mover_rotonda_seleccionada(nueva_pos_mundo: Vector3, reconstruir_ahora: bool = true) -> void:
	if not is_instance_valid(rotonda_seleccionada) or not road_container:
		return
	var isla := rotonda_seleccionada
	var pos_dest := _ajustar_altura_a_terreno(nueva_pos_mundo)
	var delta := pos_dest - isla.global_position
	if delta.length_squared() < 0.0001 and not reconstruir_ahora:
		return
	isla.global_position = pos_dest
	var rot_id := str(isla.get_meta("rotonda_id", ""))
	if not rot_id.is_empty():
		var pts := _obtener_puntos_de_rotonda(rot_id)
		for rp in pts:
			rp.global_position += delta
	_actualizar_marcador_rotonda_seleccionada()
	if reconstruir_ahora:
		_actualizar_orientaciones_y_curvaturas()
		road_container.rebuild_segments(true)
		actualizar_seleccionadores_puntos()
		carretera_actualizada.emit()

func eliminar_rotonda_seleccionada() -> bool:
	if not is_instance_valid(rotonda_seleccionada):
		return false
	var isla := rotonda_seleccionada
	var rot_id := str(isla.get_meta("rotonda_id", ""))
	if not rot_id.is_empty():
		var pts := _obtener_puntos_de_rotonda(rot_id)
		for rp in pts:
			_puntos_creados.erase(rp)
			rp.queue_free()
	deseleccionar_rotonda()
	isla.queue_free()
	if road_container:
		road_container.rebuild_segments(true)
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	return true


# ──────────────────────────────────────────────────────────────────────────────
# CRUCES PROCEDURALES (misma arquitectura limpia que rotondas)
# ──────────────────────────────────────────────────────────────────────────────

func sincronizar_cruce_procedural_desde_interseccion(inter: RoadIntersection) -> Node3D:
	if not is_instance_valid(inter) or not road_container:
		return null
	var cid := "auto_%s" % String(inter.name)
	var centro := inter.global_position
	var ramales: Array[Dictionary] = []
	for ep in inter.edge_points:
		if not is_instance_valid(ep):
			continue
		var diff := ep.global_position - centro
		var ang: float = wrapf(atan2(-diff.z, diff.x), 0.0, TAU)
		var n_ent: int = 0
		var n_sal: int = 0
		for td in ep.traffic_dir:
			if td == RoadPoint.LaneDir.REVERSE:
				n_ent += 1
			elif td == RoadPoint.LaneDir.FORWARD:
				n_sal += 1
		if n_ent + n_sal <= 0:
			n_ent = 1
			n_sal = 1
		var ancho_r: float = maxf(4.6, float(n_ent + n_sal) * maxf(3.6, ep.lane_width))
		ramales.append({
			"angulo": ang,
			"carriles_entrada": clampi(n_ent, 0, 4),
			"carriles_salida": clampi(n_sal, 0, 4),
			"ancho": ancho_r,
			"longitud": clampf(Vector2(diff.x, diff.z).length(), 8.0, 14.0)
		})
	# Un cruce real requiere al menos 3 ramales; nunca convertir una unión recta de 2 vías en cruce circular
	if ramales.size() < 3:
		return null
	var tipo_auto: String = "cruce_t" if ramales.size() == 3 else ("cruce_4" if ramales.size() == 4 else "cruce_%d" % clampi(ramales.size(), 5, 6))
	var control_def: String = str(inter.get_meta("control_trafico", "pare" if ramales.size() == 3 else "semaforo"))
	var cfg: Dictionary = GeneradorCruceProcSc.normalizar_config({
		"tipo": tipo_auto,
		"ramales": ramales,
		"superficie": superficie_via_actual,
		"control_trafico": control_def,
		"aceras": true,
		"pasos_peatonales": true,
		"demarcacion": true
	})
	# Reutilizar nodo procedural existente si ya fue creado para este RoadIntersection
	for child in road_container.get_children():
		if child is Node3D and child.is_in_group("cruces_procedurales") and str(child.get_meta("cruce_proc_id", "")) == cid:
			var nodo_ex := child as Node3D
			for h in nodo_ex.get_children():
				h.queue_free()
			nodo_ex.global_position = centro
			nodo_ex.set_meta("cruce_proc_config", cfg.duplicate(true))
			nodo_ex.add_child(GeneradorCruceProcSc.construir_cruce(cfg, false, true))
			inter.set_meta("cruce_proc_id", cid)
			return nodo_ex
	var nodo := _crear_nodo_cruce_procedural(centro, cfg, cid)
	inter.set_meta("cruce_proc_id", cid)
	return nodo

func crear_cruce_procedural(pos_mundo: Vector3, tipo: String = "cruce_4", config_extra: Dictionary = {}) -> Dictionary:
	if not road_container:
		return {"exito": false}
	var centro := _ajustar_altura_a_terreno(pos_mundo)
	var base_cfg: Dictionary = {
		"tipo": tipo,
		"superficie": superficie_via_actual,
		"control_trafico": "pare",
		"aceras": true,
		"pasos_peatonales": true,
		"demarcacion": true,
		"rotacion_y": deg_to_rad(rotacion_cruce_grados)
	}
	for k in config_extra.keys():
		base_cfg[k] = config_extra[k]
	var cfg: Dictionary = GeneradorCruceProcSc.normalizar_config(base_cfg)
	_contador_cruce_proc_id += 1
	var cid := "crucep_%d_%d" % [_contador_cruce_proc_id, Time.get_ticks_msec() % 10000]
	var nodo := _crear_nodo_cruce_procedural(centro, cfg, cid)
	carretera_actualizada.emit()
	return {"exito": true, "centro": centro, "nodo": nodo, "config": cfg}

func _crear_nodo_cruce_procedural(centro: Vector3, config_raw: Dictionary, cid: String = "") -> Node3D:
	if not road_container:
		return null
	var cfg: Dictionary = GeneradorCruceProcSc.normalizar_config(config_raw)
	if cid.is_empty():
		_contador_cruce_proc_id += 1
		cid = "crucep_%d_%d" % [_contador_cruce_proc_id, Time.get_ticks_msec() % 10000]
	var nodo := Node3D.new()
	nodo.name = "CruceProcedural_%s" % cid
	nodo.add_to_group("cruces_procedurales")
	nodo.set_meta("cruce_proc_id", cid)
	nodo.set_meta("cruce_proc_config", cfg.duplicate(true))
	road_container.add_child(nodo)
	nodo.global_position = centro
	var malla: Node3D = GeneradorCruceProcSc.construir_cruce(cfg, false, true)
	nodo.add_child(malla)
	return nodo

func buscar_cruce_procedural_cercano(pos_mundo: Vector3, radio_extra: float = 3.0) -> Node3D:
	if not road_container or not is_instance_valid(road_container):
		return null
	var mejor: Node3D = null
	var mejor_dist := INF
	for child in road_container.get_children():
		if not (child is Node3D) or not child.is_in_group("cruces_procedurales") or child.is_queued_for_deletion():
			continue
		var cfg: Dictionary = child.get_meta("cruce_proc_config", {})
		var r_nuc: float = float(cfg.get("radio_nucleo", 7.0))
		var d := Vector2(pos_mundo.x - (child as Node3D).global_position.x, pos_mundo.z - (child as Node3D).global_position.z).length()
		if d <= r_nuc + 5.0 + radio_extra and d < mejor_dist:
			mejor_dist = d
			mejor = child as Node3D
	return mejor

func seleccionar_cruce_procedural(nodo: Node3D) -> void:
	if not is_instance_valid(nodo) or not nodo.is_in_group("cruces_procedurales"):
		deseleccionar_cruce_procedural()
		return
	if is_instance_valid(rotonda_seleccionada):
		deseleccionar_rotonda()
	cruce_procedural_seleccionado = nodo
	_actualizar_marcador_cruce_proc_sel()
	var cfg: Dictionary = nodo.get_meta("cruce_proc_config", {})
	cruce_procedural_seleccionado_cambiado.emit(nodo, cfg.duplicate(true))

func deseleccionar_cruce_procedural() -> void:
	cruce_procedural_seleccionado = null
	if is_instance_valid(_marcador_cruce_proc_sel):
		_marcador_cruce_proc_sel.visible = false
	if is_instance_valid(_nodo_labels_cruce_proc):
		_nodo_labels_cruce_proc.visible = false
	cruce_procedural_seleccionado_cambiado.emit(null, {})

func _actualizar_marcador_cruce_proc_sel() -> void:
	if not is_instance_valid(cruce_procedural_seleccionado):
		if is_instance_valid(_marcador_cruce_proc_sel):
			_marcador_cruce_proc_sel.visible = false
		if is_instance_valid(_nodo_labels_cruce_proc):
			_nodo_labels_cruce_proc.visible = false
		return
	if not is_instance_valid(_marcador_cruce_proc_sel):
		_marcador_cruce_proc_sel = MeshInstance3D.new()
		_marcador_cruce_proc_sel.name = "MarcadorCruceProcSel"
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.95, 0.72, 0.22, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 12
		_marcador_cruce_proc_sel.material_override = mat
		add_child(_marcador_cruce_proc_sel)
	var cfg: Dictionary = cruce_procedural_seleccionado.get_meta("cruce_proc_config", {})
	var r_nuc: float = float(cfg.get("radio_nucleo", 7.0))
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(2.0, r_nuc - 0.3)
	torus.outer_radius = r_nuc + 0.5
	torus.rings = 36
	torus.ring_segments = 6
	_marcador_cruce_proc_sel.mesh = torus
	_marcador_cruce_proc_sel.global_position = cruce_procedural_seleccionado.global_position + Vector3(0.0, 0.35, 0.0)
	_marcador_cruce_proc_sel.visible = true

	if is_instance_valid(_nodo_labels_cruce_proc):
		_nodo_labels_cruce_proc.queue_free()
	_nodo_labels_cruce_proc = Node3D.new()
	_nodo_labels_cruce_proc.name = "LabelsRamalesCruceProc"
	add_child(_nodo_labels_cruce_proc)
	var fuente_lbl: Font = load("res://recursos/fonts/Moderniz.otf") as Font if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
	var ramales: Array = cfg.get("ramales", [])
	var ctrl_global: String = str(cfg.get("control_trafico", "pare"))
	var centro_c := cruce_procedural_seleccionado.global_position
	var tex_pare: Texture2D = load("res://recursos/iconos/editor_trafico/prio_pare.png") as Texture2D if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_pare.png") else null
	var tex_ceda: Texture2D = load("res://recursos/iconos/editor_trafico/prio_ceda.png") as Texture2D if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_ceda.png") else null
	var tex_prio: Texture2D = load("res://recursos/iconos/editor_trafico/prio_prioridad.png") as Texture2D if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_prioridad.png") else null
	var tex_sem: Texture2D = _obtener_textura_semaforo_3d()
	var tex_por_prio := {
		"pare": tex_pare,
		"ceda": tex_ceda,
		"ninguno": tex_prio,
		"semaforo": tex_sem
	}
	for i in range(ramales.size()):
		var r_d: Dictionary = ramales[i]
		var info: Dictionary = GeneradorCruceProcSc.obtener_info_ramal(cfg, r_d)
		var rad: Vector3 = info["rad"]
		var long_r: float = float(r_d.get("longitud", 11.0))

		# Número de ramal en el extremo exterior para no mezclarse con la señal
		var lbl := Label3D.new()
		lbl.text = "%d" % (i + 1)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.render_priority = 15
		lbl.font_size = 64
		lbl.outline_size = 16
		lbl.pixel_size = 0.036
		lbl.modulate = Color(1.0, 0.80, 0.28, 1.0)
		lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.96)
		if fuente_lbl:
			lbl.font = fuente_lbl
		_nodo_labels_cruce_proc.add_child(lbl)
		lbl.global_position = centro_c + rad * (r_nuc + long_r * 0.82) + Vector3(0.0, 2.2, 0.0)

		# Señal 3D interactiva de prioridad (Sprite3D) cerca de la línea de parada
		var prio_r: String = str(r_d.get("prioridad", ctrl_global))
		if not tex_por_prio.has(prio_r):
			prio_r = "pare"
		var spr := Sprite3D.new()
		spr.name = "IconoPrioRamal_%d" % i
		spr.texture = tex_por_prio[prio_r]
		spr.pixel_size = 0.025
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.no_depth_test = true
		spr.transparent = true
		spr.render_priority = 17
		spr.set_meta("cruce_proc_ramal_idx", i)
		_nodo_labels_cruce_proc.add_child(spr)
		spr.global_position = centro_c + rad * (r_nuc + 3.2) + Vector3(0.0, 3.0, 0.0)

var _tex_semaforo_3d_cache: Texture2D = null
func _obtener_textura_semaforo_3d() -> Texture2D:
	if _tex_semaforo_3d_cache != null:
		return _tex_semaforo_3d_cache
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := sz * 0.5
	for y in range(10, sz - 10):
		for x in range(34, sz - 34):
			var dx := maxf(0.0, maxf(46.0 - float(x), float(x) - (sz - 46.0)))
			var dy := maxf(0.0, maxf(22.0 - float(y), float(y) - (sz - 22.0)))
			var d := sqrt(dx * dx + dy * dy)
			if d <= 12.0:
				var col_bg := Color(0.08, 0.09, 0.11, 0.96) if d <= 9.5 else Color(0.78, 0.82, 0.86, 0.96)
				img.set_pixel(x, y, col_bg)
	var luces := [
		{"y": 34.0, "c": Color(0.95, 0.24, 0.22, 1.0)},
		{"y": 64.0, "c": Color(0.98, 0.78, 0.20, 1.0)},
		{"y": 94.0, "c": Color(0.22, 0.88, 0.45, 1.0)}
	]
	for l in luces:
		var ly: float = float(l["y"])
		var lc: Color = l["c"]
		for y in range(int(ly - 13), int(ly + 14)):
			for x in range(int(cx - 13), int(cx + 14)):
				if x >= 0 and x < sz and y >= 0 and y < sz:
					var dist := Vector2(float(x) - cx, float(y) - ly).length()
					if dist <= 12.0:
						img.set_pixel(x, y, lc)
	_tex_semaforo_3d_cache = ImageTexture.create_from_image(img)
	return _tex_semaforo_3d_cache

func buscar_label_prioridad_cruce_proc_en_pantalla(pos_pantalla: Vector2, camara: Camera3D, max_dist_px: float = 64.0) -> int:
	if not is_instance_valid(cruce_procedural_seleccionado) or not is_instance_valid(_nodo_labels_cruce_proc) or not is_instance_valid(camara):
		return -1
	var mejor_idx: int = -1
	var mejor_dist: float = max_dist_px
	for hijo in _nodo_labels_cruce_proc.get_children():
		if not (hijo is Node3D) or not hijo.has_meta("cruce_proc_ramal_idx"):
			continue
		var pos_w: Vector3 = (hijo as Node3D).global_position
		if camara.is_position_behind(pos_w):
			continue
		var pos_2d: Vector2 = camara.unproject_position(pos_w)
		var d: float = pos_2d.distance_to(pos_pantalla)
		if d <= mejor_dist:
			mejor_dist = d
			mejor_idx = int(hijo.get_meta("cruce_proc_ramal_idx", -1))
	return mejor_idx

func ciclar_prioridad_ramal_cruce_proc(ramal_idx: int) -> String:
	if not is_instance_valid(cruce_procedural_seleccionado):
		return ""
	var cfg: Dictionary = cruce_procedural_seleccionado.get_meta("cruce_proc_config", {}).duplicate(true)
	var ramales: Array = cfg.get("ramales", [])
	if ramal_idx < 0 or ramal_idx >= ramales.size():
		return ""
	var ciclo := ["pare", "ceda", "ninguno", "semaforo"]
	var r_act: Dictionary = ramales[ramal_idx]
	var p_act: String = str(r_act.get("prioridad", cfg.get("control_trafico", "pare")))
	var idx_c: int = ciclo.find(p_act)
	var next_p: String = ciclo[(idx_c + 1) % ciclo.size()]
	r_act["prioridad"] = next_p
	ramales[ramal_idx] = r_act
	cfg["ramales"] = ramales
	actualizar_cruce_procedural_seleccionado(cfg)
	return next_p

func actualizar_cruce_procedural_seleccionado(config_nueva: Dictionary) -> Dictionary:
	if not is_instance_valid(cruce_procedural_seleccionado) or not road_container:
		return {}
	var nodo := cruce_procedural_seleccionado
	var cfg: Dictionary = GeneradorCruceProcSc.normalizar_config(config_nueva)
	for hijo in nodo.get_children():
		hijo.queue_free()
	var malla: Node3D = GeneradorCruceProcSc.construir_cruce(cfg, false, true)
	nodo.add_child(malla)
	nodo.set_meta("cruce_proc_config", cfg.duplicate(true))
	_actualizar_marcador_cruce_proc_sel()
	carretera_actualizada.emit()
	cruce_procedural_seleccionado_cambiado.emit(nodo, cfg.duplicate(true))
	return cfg

func mover_cruce_procedural_seleccionado(nueva_pos_mundo: Vector3) -> void:
	if not is_instance_valid(cruce_procedural_seleccionado):
		return
	var pos_dest := _ajustar_altura_a_terreno(nueva_pos_mundo)
	cruce_procedural_seleccionado.global_position = pos_dest
	_actualizar_marcador_cruce_proc_sel()

func eliminar_cruce_procedural_seleccionado() -> bool:
	if not is_instance_valid(cruce_procedural_seleccionado):
		return false
	var nodo := cruce_procedural_seleccionado
	deseleccionar_cruce_procedural()
	nodo.queue_free()
	carretera_actualizada.emit()
	return true

func _crear_isla_rotonda(centro: Vector3, radio_anillo: float, num_salidas: int = 4) -> void:
	var cfg := obtener_config_rotonda_actual(radio_anillo, num_salidas)
	_crear_isla_rotonda_procedural(centro, cfg)


func buscar_segmento_cercano(pos_mundo: Vector3, radio_max: float = 9.0) -> Dictionary:
	if not road_container or not is_instance_valid(road_container):
		return {}
	var mejor_seg: RoadSegment = null
	var mejor_dist: float = radio_max
	var mejor_pos: Vector3 = pos_mundo
	for seg in road_container.get_segments():
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var local_p: Vector3 = seg.to_local(pos_mundo)
		var offset: float = seg.curve.get_closest_offset(local_p)
		var punto_curva: Vector3 = seg.to_global(seg.curve.sample_baked(offset))
		var d: float = Vector2(punto_curva.x - pos_mundo.x, punto_curva.z - pos_mundo.z).length()
		if d < mejor_dist:
			mejor_dist = d
			mejor_seg = seg
			mejor_pos = punto_curva
	if mejor_seg:
		return {"segmento": mejor_seg, "posicion": mejor_pos, "distancia": mejor_dist}
	return {}

func insertar_punto_en_segmento(seg: RoadSegment, pos_mundo: Vector3) -> RoadPoint:
	if not road_container or not is_instance_valid(seg):
		return null
	var rp_a: RoadPoint = seg.start_point
	var rp_b: RoadPoint = seg.end_point
	if not is_instance_valid(rp_a) or not is_instance_valid(rp_b):
		return null

	var tipo_seg := _obtener_tipo_via_de_punto(rp_a)
	var pos_exacta := pos_mundo
	if seg.curve:
		var off: float = seg.curve.get_closest_offset(seg.to_local(pos_mundo))
		pos_exacta = seg.to_global(seg.curve.sample_baked(off))

	var a_era_next := (rp_a.get_node_or_null(rp_a.next_pt_init) == rp_b)
	_desconectar_puntos(rp_a, rp_b)

	var nuevo_rp := _crear_nodo_road_point(pos_exacta)
	_aplicar_tipo_via_a_punto(nuevo_rp, tipo_seg)

	if a_era_next:
		rp_a.connect_roadpoint(RoadPoint.PointInit.NEXT, nuevo_rp, RoadPoint.PointInit.PRIOR)
		nuevo_rp.connect_roadpoint(RoadPoint.PointInit.NEXT, rp_b, RoadPoint.PointInit.PRIOR)
	else:
		rp_a.connect_roadpoint(RoadPoint.PointInit.PRIOR, nuevo_rp, RoadPoint.PointInit.NEXT)
		nuevo_rp.connect_roadpoint(RoadPoint.PointInit.PRIOR, rp_b, RoadPoint.PointInit.NEXT)

	_actualizar_orientaciones_y_curvaturas()
	road_container.rebuild_segments(true)
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()
	return nuevo_rp

func _r3(v: float) -> float:
	return snappedf(v, 0.001)

func serializar_carreteras() -> Array:
	var todos_rps: Array[RoadPoint] = []
	for rp_c in _puntos_creados:
		if is_instance_valid(rp_c) and not rp_c.is_queued_for_deletion() and not (rp_c in todos_rps):
			todos_rps.append(rp_c)
	if road_container and is_instance_valid(road_container):
		for child in road_container.get_children():
			if child is RoadPoint and is_instance_valid(child) and not child.is_queued_for_deletion() and not (child in todos_rps):
				todos_rps.append(child as RoadPoint)

	var nombres_usados: Dictionary = {}
	for i in range(todos_rps.size()):
		var rp_u: RoadPoint = todos_rps[i]
		var nom_u := String(rp_u.name)
		if nom_u.is_empty() or nombres_usados.has(nom_u):
			nom_u = "RP_U_%d" % (i + 1)
			while nombres_usados.has(nom_u):
				nom_u += "_"
			rp_u.name = nom_u
		nombres_usados[nom_u] = true

	var puntos_data: Array = []
	for rp in todos_rps:
		var prior_n := ""
		if not rp.prior_pt_init.is_empty():
			var np = rp.get_node_or_null(rp.prior_pt_init)
			if is_instance_valid(np) and not np.is_queued_for_deletion():
				prior_n = np.name
		var next_n := ""
		if not rp.next_pt_init.is_empty():
			var nn = rp.get_node_or_null(rp.next_pt_init)
			if is_instance_valid(nn) and not nn.is_queued_for_deletion():
				next_n = nn.name
		var d_rp: Dictionary = {
			"nombre": String(rp.name),
			"posicion": [_r3(rp.position.x), _r3(rp.position.y), _r3(rp.position.z)],
			"rotacion": [_r3(rp.rotation.x), _r3(rp.rotation.y), _r3(rp.rotation.z)],
			"prior_mag": _r3(rp.prior_mag),
			"next_mag": _r3(rp.next_mag),
			"tipo_via": int(_obtener_tipo_via_de_punto(rp))
		}
		if not prior_n.is_empty(): d_rp["prior"] = prior_n
		if not next_n.is_empty(): d_rp["next"] = next_n
		var off_y := float(rp.get_meta("offset_y", 0.0))
		if absf(off_y) > 0.001: d_rp["offset_y"] = _r3(off_y)
		var peralte := float(rp.get_meta("peralte_grados", 0.0))
		if absf(peralte) > 0.001: d_rp["peralte_grados"] = _r3(peralte)
		var sup_v := int(rp.get_meta("superficie_via", 0))
		if sup_v != 0: d_rp["superficie_via"] = sup_v
		var dem_v := int(rp.get_meta("demarcacion_via", 0))
		if dem_v != 0: d_rp["demarcacion_via"] = dem_v
		var fl_v := int(rp.get_meta("flechas_via", 0))
		if fl_v != 0: d_rp["flechas_via"] = fl_v
		var sep_v := int(rp.get_meta("separador_tipo", 0))
		if sep_v != 0: d_rp["separador_tipo"] = sep_v
		var tr_dir := int(rp.get_meta("transicion_dir", 0))
		if tr_dir != 0: d_rp["transicion_dir"] = tr_dir
		if bool(rp.get_meta("trazo_recto", false)): d_rp["trazo_recto"] = true
		if bool(rp.get_meta("es_rotonda", false)): d_rp["es_rotonda"] = true
		if rp.has_meta("rotonda_id"): d_rp["rotonda_id"] = str(rp.get_meta("rotonda_id"))
		if rp.has_meta("rotonda_salida_idx"): d_rp["rotonda_salida_idx"] = int(rp.get_meta("rotonda_salida_idx"))
		if rp.has_meta("rotonda_es_in"): d_rp["rotonda_es_in"] = bool(rp.get_meta("rotonda_es_in"))
		if bool(rp.get_meta("rotacion_manual", false)):
			d_rp["rotacion_manual"] = true
			d_rp["angulo_manual_y"] = _r3(float(rp.get_meta("angulo_manual_y", rp.rotation.y)))
		if not rp.traffic_dir.is_empty():
			var tdir_arr: Array = []
			for td in rp.traffic_dir:
				tdir_arr.append(int(td))
			d_rp["traffic_dir"] = tdir_arr
		puntos_data.append(d_rp)

	var inter_data: Array = []
	var islas_data: Array = []
	var cruces_proc_data: Array = []
	var nombres_inter_usados: Dictionary = {}
	if road_container and is_instance_valid(road_container):
		for child in road_container.get_children():
			if child is RoadIntersection and not child.is_queued_for_deletion():
				var inter := child as RoadIntersection
				var nom_i := String(inter.name)
				if nom_i.is_empty() or nombres_inter_usados.has(nom_i):
					nom_i = "Cruce_U_%d" % (inter_data.size() + 1)
					while nombres_inter_usados.has(nom_i):
						nom_i += "_"
					inter.name = nom_i
				nombres_inter_usados[nom_i] = true
				var ramales_nombres: Array = []
				for rp_ep in inter.edge_points:
					if is_instance_valid(rp_ep):
						ramales_nombres.append(rp_ep.name)
				var d_in: Dictionary = {
					"nombre": String(inter.name),
					"posicion": [_r3(inter.position.x), _r3(inter.position.y), _r3(inter.position.z)],
					"rotacion": [_r3(inter.rotation.x), _r3(inter.rotation.y), _r3(inter.rotation.z)],
					"ramales": ramales_nombres,
					"control_trafico": str(inter.get_meta("control_trafico", "semaforo"))
				}
				var prio_r: Dictionary = inter.get_meta("prioridad_ramales", {})
				if not prio_r.is_empty(): d_in["prioridad_ramales"] = prio_r.duplicate(true)
				var con_c: Dictionary = inter.get_meta("conexiones_carriles", {})
				if not con_c.is_empty(): d_in["conexiones_carriles"] = con_c.duplicate(true)
				var con_t: Dictionary = inter.get_meta("conexiones_trafico", {})
				if not con_t.is_empty(): d_in["conexiones_trafico"] = con_t.duplicate(true)
				inter_data.append(d_in)
			elif child.is_in_group("rotonda_islas") and not child.is_queued_for_deletion():
				var d_isla: Dictionary = {
					"posicion": [_r3(child.global_position.x), _r3(child.global_position.y), _r3(child.global_position.z)],
					"radio": _r3(float(child.get_meta("radio_anillo", 18.0))),
					"salidas": int(child.get_meta("salidas", 4))
				}
				if child.has_meta("rotonda_config") and child.get_meta("rotonda_config") is Dictionary:
					d_isla["config"] = (child.get_meta("rotonda_config") as Dictionary).duplicate(true)
				if child.has_meta("rotonda_id"):
					d_isla["rotonda_id"] = str(child.get_meta("rotonda_id"))
				islas_data.append(d_isla)
			elif child.is_in_group("cruces_procedurales") and not child.is_queued_for_deletion():
				var d_cp: Dictionary = {
					"posicion": [_r3(child.global_position.x), _r3(child.global_position.y), _r3(child.global_position.z)],
					"cruce_proc_id": str(child.get_meta("cruce_proc_id", ""))
				}
				if child.has_meta("cruce_proc_config") and child.get_meta("cruce_proc_config") is Dictionary:
					d_cp["config"] = (child.get_meta("cruce_proc_config") as Dictionary).duplicate(true)
				if child.has_meta("conexiones_trafico") and child.get_meta("conexiones_trafico") is Dictionary:
					d_cp["conexiones_trafico"] = (child.get_meta("conexiones_trafico") as Dictionary).duplicate(true)
				cruces_proc_data.append(d_cp)

	return [{
		"formato": 2,
		"puntos": puntos_data,
		"intersecciones": inter_data,
		"islas_rotonda": islas_data,
		"cruces_procedurales": cruces_proc_data
	}]

func deserializar_carreteras(datos: Array) -> void:
	if not road_container or not is_instance_valid(road_container):
		return
	limpiar_todas_las_carreteras()
	if datos.is_empty():
		return

	var puntos_data: Array = datos
	var inter_data: Array = []
	var islas_data: Array = []
	var cruces_proc_data: Array = []
	if datos[0] is Dictionary and int(datos[0].get("formato", 1)) == 2:
		puntos_data = datos[0].get("puntos", [])
		inter_data = datos[0].get("intersecciones", [])
		islas_data = datos[0].get("islas_rotonda", [])
		cruces_proc_data = datos[0].get("cruces_procedurales", [])

	var mapa_rps: Dictionary = {}
	var mapa_datos_rps: Dictionary = {}
	var faltan_tangentes := false
	for item in puntos_data:
		if not (item is Dictionary):
			continue
		var rp := RoadPoint.new()
		rp._is_internal_updating = true
		var nombre_item := str(item.get("nombre", "RP_%d" % (_puntos_creados.size() + 1)))
		rp.name = nombre_item
		rp.container = road_container
		var pos_arr: Array = item.get("posicion", [0.0, 0.0, 0.0])
		if pos_arr.size() >= 3:
			rp.position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		var rot_arr: Array = item.get("rotacion", [0.0, 0.0, 0.0])
		if rot_arr.size() >= 3:
			rp.rotation = Vector3(float(rot_arr[0]), float(rot_arr[1]), float(rot_arr[2]))
		road_container.add_child(rp)
		if item.has("prior_mag"):
			rp.prior_mag = float(item["prior_mag"])
		else:
			faltan_tangentes = true
		if item.has("next_mag"):
			rp.next_mag = float(item["next_mag"])
		else:
			faltan_tangentes = true
		var tipo_v := int(item.get("tipo_via", 0)) as TipoVia
		_aplicar_tipo_via_a_punto(rp, tipo_v, false)
		if item.has("traffic_dir") and item["traffic_dir"] is Array and not (item["traffic_dir"] as Array).is_empty():
			var dirs_saved: Array[RoadPoint.LaneDir] = []
			for td_val in item["traffic_dir"]:
				dirs_saved.append(int(td_val) as RoadPoint.LaneDir)
			rp.traffic_dir = dirs_saved
		rp.assign_lanes()
		var off_y := float(item.get("offset_y", 0.0))
		if absf(off_y) > 0.001:
			rp.set_meta("offset_y", off_y)
		var peralte := float(item.get("peralte_grados", 0.0))
		if absf(peralte) > 0.001:
			rp.set_meta("peralte_grados", peralte)
		if item.has("superficie_via"):
			rp.set_meta("superficie_via", int(item["superficie_via"]))
		if item.has("demarcacion_via"):
			rp.set_meta("demarcacion_via", int(item["demarcacion_via"]))
		if item.has("flechas_via"):
			rp.set_meta("flechas_via", int(item["flechas_via"]))
		if item.has("separador_tipo"):
			rp.set_meta("separador_tipo", int(item["separador_tipo"]))
		if item.has("transicion_dir"):
			rp.set_meta("transicion_dir", int(item["transicion_dir"]))
		if bool(item.get("trazo_recto", false)):
			rp.set_meta("trazo_recto", true)
		if bool(item.get("es_rotonda", false)):
			rp.set_meta("es_rotonda", true)
		if item.has("rotonda_id"):
			rp.set_meta("rotonda_id", str(item["rotonda_id"]))
		if item.has("rotonda_salida_idx"):
			rp.set_meta("rotonda_salida_idx", int(item["rotonda_salida_idx"]))
		if item.has("rotonda_es_in"):
			rp.set_meta("rotonda_es_in", bool(item["rotonda_es_in"]))
		if bool(item.get("rotacion_manual", false)):
			rp.set_meta("rotacion_manual", true)
			rp.set_meta("angulo_manual_y", float(item.get("angulo_manual_y", rp.rotation.y)))
		_puntos_creados.append(rp)
		mapa_rps[nombre_item] = rp
		mapa_datos_rps[nombre_item] = item

	for item in puntos_data:
		if not (item is Dictionary):
			continue
		var rp_src: RoadPoint = mapa_rps.get(str(item.get("nombre", "")))
		if not rp_src:
			continue
		var next_n := str(item.get("next", ""))
		if not next_n.is_empty() and mapa_rps.has(next_n):
			var rp_n: RoadPoint = mapa_rps[next_n]
			rp_src.next_pt_init = rp_src.get_path_to(rp_n)
			if rp_n.prior_pt_init.is_empty() and str(mapa_datos_rps.get(next_n, {}).get("next", "")) != String(rp_src.name):
				rp_n.prior_pt_init = rp_n.get_path_to(rp_src)
		var prior_n := str(item.get("prior", ""))
		if not prior_n.is_empty() and mapa_rps.has(prior_n):
			var rp_p: RoadPoint = mapa_rps[prior_n]
			rp_src.prior_pt_init = rp_src.get_path_to(rp_p)
			if rp_p.next_pt_init.is_empty() and str(mapa_datos_rps.get(prior_n, {}).get("prior", "")) != String(rp_src.name):
				rp_p.next_pt_init = rp_p.get_path_to(rp_src)

	for i_item in inter_data:
		if not (i_item is Dictionary):
			continue
		var inter := RoadIntersection.new()
		inter.name = str(i_item.get("nombre", "Cruce_%d" % (_puntos_creados.size() + 1)))
		inter.container = road_container
		var pos_arr: Array = i_item.get("posicion", [0.0, 0.0, 0.0])
		if pos_arr.size() >= 3:
			inter.position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		var rot_arr: Array = i_item.get("rotacion", [0.0, 0.0, 0.0])
		if rot_arr.size() >= 3:
			inter.rotation = Vector3(float(rot_arr[0]), float(rot_arr[1]), float(rot_arr[2]))
		road_container.add_child(inter)
		for r_nombre in i_item.get("ramales", []):
			var r_key := str(r_nombre)
			var rp_ramal: RoadPoint = mapa_rps.get(r_key)
			if not is_instance_valid(rp_ramal):
				continue
			if not inter.edge_points.has(rp_ramal):
				inter.edge_points.append(rp_ramal)
			var d_ramal: Dictionary = mapa_datos_rps.get(r_key, {})
			var p_saved := str(d_ramal.get("prior", ""))
			var n_saved := str(d_ramal.get("next", ""))
			if p_saved == inter.name:
				rp_ramal.prior_pt_init = rp_ramal.get_path_to(inter)
			elif n_saved == inter.name:
				rp_ramal.next_pt_init = rp_ramal.get_path_to(inter)
			else:
				var open_dir := rp_ramal.get_facing_open_dir(inter)
				if open_dir == RoadPoint.PointInit.NEXT:
					rp_ramal.next_pt_init = rp_ramal.get_path_to(inter)
				elif open_dir == RoadPoint.PointInit.PRIOR:
					rp_ramal.prior_pt_init = rp_ramal.get_path_to(inter)
		inter._sort_edges_clockwise()
		inter.is_dirty = true
		if i_item.has("conexiones_trafico") and i_item["conexiones_trafico"] is Dictionary:
			inter.set_meta("conexiones_trafico", (i_item["conexiones_trafico"] as Dictionary).duplicate(true))
		if i_item.has("control_trafico"):
			inter.set_meta("control_trafico", str(i_item["control_trafico"]))
		if i_item.has("prioridad_ramales") and i_item["prioridad_ramales"] is Dictionary:
			inter.set_meta("prioridad_ramales", (i_item["prioridad_ramales"] as Dictionary).duplicate(true))
		if i_item.has("conexiones_carriles") and i_item["conexiones_carriles"] is Dictionary:
			inter.set_meta("conexiones_carriles", (i_item["conexiones_carriles"] as Dictionary).duplicate(true))

	for rp_u in _puntos_creados:
		if is_instance_valid(rp_u):
			rp_u._is_internal_updating = false

	for isla in islas_data:
		if isla is Dictionary:
			var pa: Array = isla.get("posicion", [0.0, 0.0, 0.0])
			if pa.size() >= 3:
				var pos_i := Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
				var rid_load := str(isla.get("rotonda_id", ""))
				if isla.has("config") and isla["config"] is Dictionary:
					_crear_isla_rotonda_procedural(pos_i, isla["config"] as Dictionary, rid_load)
				else:
					_crear_isla_rotonda(pos_i, float(isla.get("radio", 18.0)), int(isla.get("salidas", 4)))

	for cp_item in cruces_proc_data:
		if cp_item is Dictionary:
			var pc: Array = cp_item.get("posicion", [0.0, 0.0, 0.0])
			if pc.size() >= 3:
				var pos_c := Vector3(float(pc[0]), float(pc[1]), float(pc[2]))
				var cfg_cp: Dictionary = cp_item.get("config", {}) if cp_item.get("config") is Dictionary else {}
				var nodo_cp := _crear_nodo_cruce_procedural(pos_c, cfg_cp, str(cp_item.get("cruce_proc_id", "")))
				if is_instance_valid(nodo_cp) and cp_item.has("conexiones_trafico") and cp_item["conexiones_trafico"] is Dictionary:
					nodo_cp.set_meta("conexiones_trafico", (cp_item["conexiones_trafico"] as Dictionary).duplicate(true))

	if faltan_tangentes:
		_actualizar_orientaciones_y_curvaturas()
	road_container.update_edges()
	road_container.rebuild_segments(true)
	_actualizar_segmentos_trocha()
	actualizar_seleccionadores_puntos()
	carretera_actualizada.emit()

func obtener_puntos_limpieza_carretera_en_radio(pos_mundo: Vector3, radio: float) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if not road_container or not is_instance_valid(road_container):
		return resultado
	var p_xz := Vector2(pos_mundo.x, pos_mundo.z)

	for obj in road_container.get_segments():
		var seg := obj as RoadSegment
		if not is_instance_valid(seg) or not seg.curve:
			continue
		var clen: float = seg.curve.get_baked_length()
		if clen <= 0.1:
			continue
		var rp_ref: RoadPoint = seg.start_point if is_instance_valid(seg.start_point) else seg.end_point
		var ancho_via: float = 8.4
		if is_instance_valid(rp_ref):
			ancho_via = rp_ref.lane_width * float(maxi(rp_ref.traffic_dir.size(), 1)) + rp_ref.shoulder_width_l + rp_ref.shoulder_width_r
		var radio_via: float = ancho_via * 0.5 + 0.4
		var off_cercano: float = seg.curve.get_closest_offset(seg.to_local(pos_mundo))
		var pt_cercano: Vector3 = seg.to_global(seg.curve.sample_baked(off_cercano))
		if p_xz.distance_to(Vector2(pt_cercano.x, pt_cercano.z)) > (radio + radio_via + 1.0):
			continue

		var desde: float = maxf(0.0, off_cercano - radio - radio_via)
		var hasta: float = minf(clen, off_cercano + radio + radio_via)
		var paso: float = clampf(ancho_via * 0.25, 1.5, 2.2)
		var s: float = desde
		while s <= hasta:
			var pt_w: Vector3 = seg.to_global(seg.curve.sample_baked(s))
			if p_xz.distance_to(Vector2(pt_w.x, pt_w.z)) <= (radio + radio_via + 1.5):
				resultado.append({"pos": pt_w, "ancho": ancho_via + 1.4})
			s += paso
		var pt_fin: Vector3 = seg.to_global(seg.curve.sample_baked(hasta))
		if p_xz.distance_to(Vector2(pt_fin.x, pt_fin.z)) <= (radio + radio_via + 1.5):
			resultado.append({"pos": pt_fin, "ancho": ancho_via + 1.4})

	for obj_i in road_container.get_intersections():
		var inter := obj_i as RoadIntersection
		if not is_instance_valid(inter):
			continue
		var radio_inter: float = 12.0
		for ep in inter.edge_points:
			if is_instance_valid(ep):
				var d_ep: float = Vector2(inter.global_position.x, inter.global_position.z).distance_to(Vector2(ep.global_position.x, ep.global_position.z))
				var ancho_ep: float = ep.lane_width * float(maxi(ep.traffic_dir.size(), 1)) + ep.shoulder_width_l + ep.shoulder_width_r
				radio_inter = maxf(radio_inter, d_ep + ancho_ep * 0.5)
		if p_xz.distance_to(Vector2(inter.global_position.x, inter.global_position.z)) <= (radio + radio_inter + 1.0):
			resultado.append({"pos": inter.global_position, "ancho": radio_inter * 2.0 + 1.0})

	return resultado
