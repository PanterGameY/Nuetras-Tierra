# luces_direccionales_auto.gd - Controlador Exclusivo de Direccionales y Estacionarias Sincronizadas
@tool
extends Node3D

@export_group("Marcadores / Nodos en Inspector")
## Selecciona en el Inspector los nodos/marcadores de la IZQUIERDA (TI, DI)
@export var luces_izquierda: Array[NodePath] = []:
	set(v):
		luces_izquierda = v
		if is_node_ready():
			_crear_luces_por_codigo()

## Selecciona en el Inspector los nodos/marcadores de la DERECHA (TD, DD)
@export var luces_derecha: Array[NodePath] = []:
	set(v):
		luces_derecha = v
		if is_node_ready():
			_crear_luces_por_codigo()

## Asigna aquí las mallas MeshInstance3D de las direccionales IZQUIERDAS para iluminarlas por emisión
@export var mallas_izquierda: Array[NodePath] = []

## Asigna aquí las mallas MeshInstance3D de las direccionales DERECHAS para iluminarlas por emisión
@export var mallas_derecha: Array[NodePath] = []

@export_group("Configuración Visual")
## Color del destello (Ámbar / Naranja oficial)
@export var color_direccional: Color = Color(1.0, 0.55, 0.0, 1.0):
	set(v):
		color_direccional = v
		_actualizar_colores()

## Alcance de la iluminación proyectada al suelo/pared (metros)
@export var rango_luz: float = 2.8

## Energía del destello proyectado
@export var energia_destello: float = 8.0

## Frecuencia de parpadeo (Hz)
@export var frecuencia_parpadeo: float = 4.0

## Si es verdadero, crea un quad de brillo billboard frente a cada marcador.
## Desactívalo en vehículos cuyas mallas ya siguen la forma exacta de la óptica.
@export var usar_glow_billboard: bool = true

## Tamaño del quad de brillo billboard (metros)
@export var tamano_glow: float = 0.38

## Intensidad del brillo billboard (shader aditivo)
@export var intensidad_glow: float = 2.15

## Imprimir mensajes de diagnóstico en la consola/output
@export var activar_debug: bool = false

const SHADER_GLOW_PATH := "res://shaders/vehiculos/luz_brillo_direccional.gdshader"
const TEX_GLOW_MASK := "res://modelos3d/vehiculos/texturas_luces/turn_signal_glow_mask.jpg"

var _direccional_izq_glows: Array[Node3D] = []
var _direccional_der_glows: Array[Node3D] = []
var _materiales_emision_izq: Array[StandardMaterial3D] = []
var _materiales_emision_der: Array[StandardMaterial3D] = []
var _mat_glow: ShaderMaterial = null
var _ultimo_vis_izq: bool = false
var _ultimo_vis_der: bool = false

var _parpadeando_izq: bool = false
var _parpadeando_der: bool = false
var _estacionarias_activas: bool = false
var conductor_presente: bool = false

var _blink_timer: float = 0.0
var _energia_dir_izq: float = 0.0
var _energia_dir_der: float = 0.0

var _key_q_was_pressed: bool = false
var _key_e_was_pressed: bool = false
var _key_c_was_pressed: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if luces_izquierda.is_empty() and luces_derecha.is_empty():
		_autodetectar_rutas_inspector()

	_crear_luces_por_codigo()
	_preparar_mallas_emision(mallas_izquierda, _materiales_emision_izq)
	_preparar_mallas_emision(mallas_derecha, _materiales_emision_der)
	_actualizar_luces(0.0, 0.0)


func _preparar_mallas_emision(paths: Array[NodePath], destino: Array[StandardMaterial3D]) -> void:
	destino.clear()
	for path in paths:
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
		mat_em.emission = color_direccional
		if mat_em.albedo_texture != null:
			mat_em.emission_texture = mat_em.albedo_texture
			mat_em.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		mat_em.emission_energy_multiplier = 0.0
		mi.set_surface_override_material(0, mat_em)
		destino.append(mat_em)

func _autodetectar_rutas_inspector() -> void:
	luces_izquierda.clear()
	luces_derecha.clear()
	
	for child in get_children():
		var n := child.name.to_lower()
		var p := get_path_to(child)
		if n.contains("ti") or n.contains("di") or n.contains("izq") or child.position.x < 0.0:
			luces_izquierda.append(p)
		elif n.contains("td") or n.contains("dd") or n.contains("der") or child.position.x > 0.0:
			luces_derecha.append(p)

func _crear_luces_por_codigo() -> void:
	for li in _direccional_izq_glows:
		if is_instance_valid(li): li.queue_free()
	for ld in _direccional_der_glows:
		if is_instance_valid(ld): ld.queue_free()

	_direccional_izq_glows.clear()
	_direccional_der_glows.clear()

	if _mat_glow == null and ResourceLoader.exists(SHADER_GLOW_PATH):
		_mat_glow = ShaderMaterial.new()
		_mat_glow.shader = load(SHADER_GLOW_PATH) as Shader
		_mat_glow.render_priority = 5
		_mat_glow.set_shader_parameter("color_luz", color_direccional)
		_mat_glow.set_shader_parameter("color_nucleo", Color(1.0, 0.88, 0.45, 1.0))
		_mat_glow.set_shader_parameter("intensidad", intensidad_glow)
		_mat_glow.set_shader_parameter("contraste", 1.15)
		_mat_glow.set_shader_parameter("modo_billboard", true)
		_mat_glow.set_shader_parameter("direccional_frente", false)
		if ResourceLoader.exists(TEX_GLOW_MASK):
			_mat_glow.set_shader_parameter("usar_textura_mask", true)
			_mat_glow.set_shader_parameter("textura_mask", load(TEX_GLOW_MASK) as Texture2D)

	_procesar_lista_rutas(luces_izquierda, _direccional_izq_glows, "IZQUIERDA")
	_procesar_lista_rutas(luces_derecha, _direccional_der_glows, "DERECHA")

func _resolver_nodo(path: NodePath) -> Node:
	var nodo := get_node_or_null(path)
	if is_instance_valid(nodo):
		return nodo
	var nombre_base := str(path).get_file()
	if not nombre_base.is_empty():
		nodo = find_child(nombre_base, true, false)
		if is_instance_valid(nodo):
			return nodo
		if get_parent():
			nodo = get_parent().find_child(nombre_base, true, false)
			if is_instance_valid(nodo):
				return nodo
	return null

func _procesar_lista_rutas(rutas: Array[NodePath], destino_luces: Array[Node3D], etiqueta: String) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(tamano_glow, tamano_glow)
	for path in rutas:
		var nodo := _resolver_nodo(path)
		if not is_instance_valid(nodo):
			if activar_debug:
				print("[LucesDireccionales] WARNING: Ruta no resuelta [", etiqueta, "]: ", path)
			continue

		if nodo is MeshInstance3D or nodo is Light3D:
			destino_luces.append(nodo as Node3D)
		elif nodo is Marker3D or nodo is Node3D:
			for child in nodo.get_children():
				if child.name.begins_with("LuzDirInst_") or child.name.begins_with("ResplandorDirInst_") or child.name.begins_with("luz_cono_dir_"):
					child.queue_free()

			if usar_glow_billboard and _mat_glow != null:
				var glow := MeshInstance3D.new()
				glow.name = "luz_cono_dir_" + nodo.name
				glow.position = Vector3(0.0, 0.0, 0.04)
				glow.mesh = quad
				glow.material_override = _mat_glow
				glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				glow.visible = false
				nodo.add_child(glow)
				destino_luces.append(glow)

func _actualizar_colores() -> void:
	if _mat_glow != null:
		_mat_glow.set_shader_parameter("color_luz", color_direccional)

func toggle_izquierda() -> void:
	toggle_direccional_izquierda()

func toggle_direccional_izquierda() -> void:
	_estacionarias_activas = false
	_parpadeando_der = false
	_parpadeando_izq = not _parpadeando_izq
	_blink_timer = 0.0

func toggle_derecha() -> void:
	_estacionarias_activas = false
	_parpadeando_izq = false
	_parpadeando_der = not _parpadeando_der
	_blink_timer = 0.0

func set_emergencia(activo: bool) -> void:
	_parpadeando_izq = false
	_parpadeando_der = false
	_estacionarias_activas = activo
	_blink_timer = 0.0

func toggle_emergencia() -> void:
	toggle_estacionarias()

func toggle_estacionarias() -> void:
	_parpadeando_izq = false
	_parpadeando_der = false
	_estacionarias_activas = not _estacionarias_activas
	_blink_timer = 0.0

func aplicar_estado_red(izq: bool, der: bool, emerg: bool) -> void:
	_estacionarias_activas = emerg
	_parpadeando_izq = izq and not emerg
	_parpadeando_der = der and not emerg

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var sm_dir := get_node_or_null("/root/SettingsManager")
	var en_modo_pc: bool = sm_dir != null and bool(sm_dir.get("modo_pc"))
	var q_down := false
	var e_down := false
	var c_down := false
	if conductor_presente and not en_modo_pc:
		q_down = Input.is_physical_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_Q) or Input.is_action_pressed("inclin-izq")
		e_down = Input.is_physical_key_pressed(KEY_E) or Input.is_key_pressed(KEY_E) or Input.is_action_pressed("inclin-der")
		c_down = Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_C) or Input.is_action_pressed("crouch")

	if q_down and not _key_q_was_pressed:
		toggle_direccional_izquierda()
	_key_q_was_pressed = q_down

	if e_down and not _key_e_was_pressed:
		toggle_derecha()
	_key_e_was_pressed = e_down

	if c_down and not _key_c_was_pressed:
		toggle_estacionarias()
	_key_c_was_pressed = c_down

	if _parpadeando_izq or _parpadeando_der or _estacionarias_activas:
		_blink_timer += delta * frecuencia_parpadeo
		var flash_on := fmod(_blink_timer, 1.0) < 0.5
		
		var izq_on := (flash_on and (_estacionarias_activas or _parpadeando_izq))
		var der_on := (flash_on and (_estacionarias_activas or _parpadeando_der))
		
		_energia_dir_izq = (energia_destello if izq_on else 0.0)
		_energia_dir_der = (energia_destello if der_on else 0.0)
	else:
		_blink_timer = 0.0
		_energia_dir_izq = 0.0
		_energia_dir_der = 0.0

	_actualizar_luces(_energia_dir_izq, _energia_dir_der)

func _actualizar_luces(dir_izq: float, dir_der: float) -> void:
	var vis_izq := dir_izq > 0.01
	var vis_der := dir_der > 0.01
	if vis_izq == _ultimo_vis_izq and vis_der == _ultimo_vis_der:
		return
	_ultimo_vis_izq = vis_izq
	_ultimo_vis_der = vis_der

	for l_izq in _direccional_izq_glows:
		if is_instance_valid(l_izq):
			l_izq.visible = vis_izq

	for l_der in _direccional_der_glows:
		if is_instance_valid(l_der):
			l_der.visible = vis_der

	var em_izq: float = clampf(dir_izq * 2.5, 0.0, 6.0) if vis_izq else 0.0
	for m_izq in _materiales_emision_izq:
		if is_instance_valid(m_izq):
			m_izq.emission = color_direccional
			m_izq.emission_energy_multiplier = em_izq

	var em_der: float = clampf(dir_der * 2.5, 0.0, 6.0) if vis_der else 0.0
	for m_der in _materiales_emision_der:
		if is_instance_valid(m_der):
			m_der.emission = color_direccional
			m_der.emission_energy_multiplier = em_der

func set_conductor_presente(presente: bool) -> void:
	conductor_presente = presente
	if not presente:
		_parpadeando_izq = false
		_parpadeando_der = false
		_estacionarias_activas = false
		_actualizar_luces(0.0, 0.0)
