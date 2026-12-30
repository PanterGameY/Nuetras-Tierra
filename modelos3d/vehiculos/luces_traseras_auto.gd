# luces_traseras_auto.gd - Exclusivo para Luces Traseras y Freno (stop y coculloT)
@tool
extends Node3D

@export_group("Configuración Luces Traseras")
## Si es verdadero, creará las luces por código en la posición de cada Marker3D asignado.
@export var crear_luces_automaticas: bool = true

## Si es verdadero, creará quads de brillo billboard frente a los marcadores.
## Desactívalo en vehículos cuyas mallas ya tienen la forma exacta de la óptica.
@export var usar_glow_billboard: bool = true

## Color de la luz trasera / stop (Rojo puro)
@export var color_luz: Color = Color(1.0, 0.04, 0.02, 1.0)

## Rango de proyección de la luz trasera hacia atrás (metros)
@export var rango_luz: float = 3.5

## Energía de luz de posición nocturna (se activa cuando los faros delanteros están encendidos)
@export var energia_posicion: float = 0.6

## Energía de luz al frenar
@export var energia_freno: float = 8.0

## Velocidad de ráfaga estroboscópica de los coculloT al frenar (Hz)
@export var velocidad_estroboscopica: float = 14.0

## Umbral de pedal de freno para activar stop
@export var umbral_freno: float = 0.05

## Estado de presencia del conductor en el vehículo
@export var conductor_presente: bool = false

@export_group("Selección de Nodos (Inspector)")
## Asigna aquí los Marker3D / Nodos de las Luces de Stop / Posición Traseras (ej. TD, TI)
@export var luces_stop: Array[NodePath] = []

## Asigna aquí los Marker3D / Nodos de los Cocullos Traseros (coculloT estroboscópicos)
@export var luces_cocullos_traseros: Array[NodePath] = []

## Asigna aquí las mallas MeshInstance3D de los stops traseros para iluminarlas por emisión
@export var mallas_emision: Array[NodePath] = []

const SHADER_GLOW_PATH := "res://shaders/vehiculos/luz_brillo_direccional.gdshader"
const TEX_GLOW_MASK := "res://modelos3d/vehiculos/texturas_luces/turn_signal_glow_mask.jpg"

var _glows_stop: Array[MeshInstance3D] = []
var _glows_strobe: Array[MeshInstance3D] = []
var _materiales_emision: Array[StandardMaterial3D] = []
var _del_node_cache: Node = null
var _forzar_estado: int = -1 # -1 = auto, 0 = off, 1 = on

var _energia_actual: float = 0.0
var _strobe_timer: float = 0.0
var _ultimo_em: float = -1.0
var _ultimo_vis_stop: bool = false
var _ultimo_vis_strobe: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if crear_luces_automaticas:
		_crear_luces_por_codigo()
	_preparar_mallas_emision()
	_del_node_cache = _buscar_nodo_delanteras()
	_actualizar_luces(0.0, 0.0, true)

func _buscar_nodo_delanteras() -> Node:
	var n: Node = get_node_or_null("../Luces delanteras")
	if n == null:
		n = get_node_or_null("../luces delanteras")
	if n == null and get_parent():
		n = get_parent().find_child("*delanteras*", true, false)
	if n == null and get_parent():
		n = get_parent().find_child("*Delanteras*", true, false)
	return n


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
		mat_em.emission_enabled = true
		mat_em.emission = color_luz
		if mat_em.albedo_texture != null:
			mat_em.emission_texture = mat_em.albedo_texture
			mat_em.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat_em.emission_energy_multiplier = 0.0
		mi.set_surface_override_material(0, mat_em)
		_materiales_emision.append(mat_em)

func _limpiar_luces_existentes() -> void:
	for s in _glows_stop: if is_instance_valid(s): s.queue_free()
	for cs in _glows_strobe: if is_instance_valid(cs): cs.queue_free()

	_glows_stop.clear()
	_glows_strobe.clear()

func _resolver_marker(path: NodePath) -> Marker3D:
	var nodo := get_node_or_null(path)
	if is_instance_valid(nodo) and nodo is Marker3D:
		return nodo as Marker3D
	var nombre_base := str(path).get_file()
	if not nombre_base.is_empty():
		var child := find_child(nombre_base, true, false)
		if is_instance_valid(child) and child is Marker3D:
			return child as Marker3D
	return null

func _crear_luces_por_codigo() -> void:
	_limpiar_luces_existentes()

	var stop_markers: Array[Marker3D] = []
	var cocullo_markers: Array[Marker3D] = []

	# 1. Resolver desde la configuración manual del Inspector si se asignaron NodePaths
	for path in luces_stop:
		if not path.is_empty():
			var node := _resolver_marker(path)
			if is_instance_valid(node) and not stop_markers.has(node):
				stop_markers.append(node)

	for path in luces_cocullos_traseros:
		if not path.is_empty():
			var node := _resolver_marker(path)
			if is_instance_valid(node) and not cocullo_markers.has(node):
				cocullo_markers.append(node)

	# 2. Fallback: Autodetección de Marker3D si los arrays del Inspector están vacíos
	if stop_markers.is_empty() and cocullo_markers.is_empty():
		var all_children: Array[Node] = find_children("*", "Marker3D", true, false)
		if all_children.is_empty():
			for child in get_children():
				if child is Marker3D:
					all_children.append(child)

		for child in all_children:
			var m := child as Marker3D
			var n := m.name.to_lower().strip_edges()
			if n.contains("cocullo"):
				cocullo_markers.append(m)
			else:
				stop_markers.append(m)

	var mat_glow: ShaderMaterial = null
	if ResourceLoader.exists(SHADER_GLOW_PATH):
		mat_glow = ShaderMaterial.new()
		mat_glow.shader = load(SHADER_GLOW_PATH) as Shader
		mat_glow.render_priority = 5
		mat_glow.set_shader_parameter("color_luz", color_luz)
		mat_glow.set_shader_parameter("color_nucleo", Color(1.0, 0.45, 0.25, 1.0))
		mat_glow.set_shader_parameter("intensidad", 1.85)
		mat_glow.set_shader_parameter("contraste", 1.15)
		mat_glow.set_shader_parameter("modo_billboard", true)
		mat_glow.set_shader_parameter("direccional_frente", false)
		if ResourceLoader.exists(TEX_GLOW_MASK):
			mat_glow.set_shader_parameter("usar_textura_mask", true)
			mat_glow.set_shader_parameter("textura_mask", load(TEX_GLOW_MASK) as Texture2D)

	var quad_stop := QuadMesh.new()
	quad_stop.size = Vector2(0.42, 0.42)
	var quad_strobe := QuadMesh.new()
	quad_strobe.size = Vector2(0.32, 0.32)

	# 3. Quads glow mask en los marcadores de stop (0 SpotLight3D / 0 OmniLight3D)
	if usar_glow_billboard and mat_glow != null:
		for m in stop_markers:
			var mi := MeshInstance3D.new()
			mi.name = "luz_cono_stop_" + m.name
			mi.position = Vector3(0.0, 0.0, 0.04)
			mi.mesh = quad_stop
			mi.material_override = mat_glow
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			m.add_child(mi)
			_glows_stop.append(mi)

	# 4. Quads glow mask en los cocullos traseros estroboscópicos (0 luces 3D)
	if usar_glow_billboard and mat_glow != null:
		for m in cocullo_markers:
			var mi_c := MeshInstance3D.new()
			mi_c.name = "luz_cono_strobe_" + m.name
			mi_c.position = Vector3(0.0, 0.0, 0.04)
			mi_c.mesh = quad_strobe
			mi_c.material_override = mat_glow
			mi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_c.visible = false
			m.add_child(mi_c)
			_glows_strobe.append(mi_c)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var frenando: bool = false
	if _forzar_estado == 1:
		frenando = true
	elif _forzar_estado == 0:
		frenando = false
	elif conductor_presente:
		var iv = get_node_or_null("/root/InputVehiculo")
		if is_instance_valid(iv):
			var val_freno: float = iv.get("freno") if "freno" in iv else 0.0
			var val_freno_mano: bool = iv.get("freno_mano") if "freno_mano" in iv else false
			frenando = val_freno > umbral_freno or val_freno_mano

	var faros_delanteros_on: bool = false
	if is_instance_valid(_del_node_cache) and "modo_luces" in _del_node_cache:
		faros_delanteros_on = (_del_node_cache.modo_luces > 0)

	var reposo_efectivo: float = (energia_posicion if faros_delanteros_on else 0.0)
	var energia_objetivo: float = 0.0
	if _forzar_estado == 1:
		energia_objetivo = energia_freno
	elif _forzar_estado == 0:
		energia_objetivo = 0.0
	elif conductor_presente:
		energia_objetivo = energia_freno if frenando else reposo_efectivo

	# Early-exit real en CPU cuando no frena ni cambia el estado
	if not frenando and absf(_energia_actual - energia_objetivo) < 0.01 and not _ultimo_vis_strobe:
		if energia_objetivo <= 0.01 and not _ultimo_vis_stop:
			return
		_energia_actual = energia_objetivo
		_actualizar_luces(_energia_actual, 0.0, false)
		return

	_energia_actual = lerpf(_energia_actual, energia_objetivo, minf(delta * 18.0, 1.0))

	var energia_strobe: float = 0.0
	if (conductor_presente or _forzar_estado == 1) and frenando:
		_strobe_timer += delta * velocidad_estroboscopica
		var fase := fmod(_strobe_timer, 1.0)
		energia_strobe = (energia_freno * 1.25) if (fase < 0.5) else 0.0
	else:
		_strobe_timer = 0.0

	_actualizar_luces(_energia_actual, energia_strobe, false)

func _actualizar_luces(energia_stop: float, energia_strobe: float, forzar: bool) -> void:
	var vis_stop := energia_stop > 0.02
	var int_norm := clampf(energia_stop / maxf(energia_freno, 0.1), 0.0, 1.2)
	if forzar or vis_stop != _ultimo_vis_stop or vis_stop:
		for g in _glows_stop:
			if is_instance_valid(g):
				if g.visible != vis_stop:
					g.visible = vis_stop
				if vis_stop:
					g.set_instance_shader_parameter("inst_intensidad", int_norm)
		_ultimo_vis_stop = vis_stop

	var vis_strobe := energia_strobe > 0.02
	if forzar or vis_strobe != _ultimo_vis_strobe:
		for gc in _glows_strobe:
			if is_instance_valid(gc):
				gc.visible = vis_strobe
		_ultimo_vis_strobe = vis_strobe

	var em_energy: float = clampf(energia_stop * 0.28, 0.0, 3.4) if vis_stop else 0.0
	if forzar or absf(em_energy - _ultimo_em) > 0.02:
		_ultimo_em = em_energy
		for mat_em in _materiales_emision:
			if is_instance_valid(mat_em):
				mat_em.emission = color_luz
				mat_em.emission_energy_multiplier = em_energy

func set_conductor_presente(presente: bool) -> void:
	conductor_presente = presente
	if not conductor_presente:
		_forzar_estado = -1
		_energia_actual = 0.0
		_strobe_timer = 0.0
		_actualizar_luces(0.0, 0.0, true)

func forzar_encendido() -> void:
	_forzar_estado = 1
	_energia_actual = energia_freno
	_actualizar_luces(energia_freno, energia_freno, true)

func forzar_apagado() -> void:
	_forzar_estado = 0
	_energia_actual = 0.0
	_strobe_timer = 0.0
	_actualizar_luces(0.0, 0.0, true)

func modo_automatico() -> void:
	_forzar_estado = -1
