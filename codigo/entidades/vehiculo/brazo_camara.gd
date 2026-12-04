extends Node3D

@export var objetivo: Node3D
@export var sensibilidad_rotacion: float = 0.09
@export var sensibilidad_zoom: float = 0.02
@export var invertir_eje_y: bool = false
@export var limite_pitch: Vector2 = Vector2(-45.0, 25.0)

var yaw: float = 0.0
var pitch: float = 0.0
var spring_arm: SpringArm3D = null
var _remolque_actual: RigidBody3D = null
var _remolque_rids_excluidos: Array[RID] = []
var _base_spring_length: float = 8.0
var _extra_length_trailer: float = 0.0
var _check_timer: float = 0.0
var _offset_local: Vector3 = Vector3.ZERO
var _tiene_offset_local: bool = false

func _ready() -> void:
	yaw = rotation_degrees.y
	pitch = rotation_degrees.x
	
	spring_arm = find_child("SpringArm3D", true, false)
	
	if not objetivo:
		var parent = get_parent()
		if parent:
			var parent_parent = parent.get_parent()
			if parent_parent:
				objetivo = parent_parent

	if objetivo and is_instance_valid(objetivo):
		var ref_pos: Vector3 = spring_arm.global_position if spring_arm else global_position
		_offset_local = objetivo.global_transform.affine_inverse() * ref_pos
		_tiene_offset_local = true

	# Configurar como top_level para independizar rotaciones de la física del coche
	set_as_top_level(true)

	if spring_arm:
		_base_spring_length = spring_arm.spring_length
		if objetivo and objetivo.has_method("get_rid"):
			spring_arm.add_excluded_object(objetivo.get_rid())

var _factor_remolque: float = 0.0

func _physics_process(delta: float) -> void:
	if not objetivo or not is_instance_valid(objetivo):
		return

	_check_timer += delta
	if _check_timer >= 0.25:
		_check_timer = 0.0
		_verificar_remolque()

	var tiene_remolque := _remolque_actual != null and is_instance_valid(_remolque_actual)
	_factor_remolque = lerpf(_factor_remolque, 0.25 if tiene_remolque else 0.0, clampf(2.2 * delta, 0.0, 1.0))

	var target_pos: Vector3 = (objetivo.global_transform * _offset_local) if _tiene_offset_local else objetivo.global_position
	if tiene_remolque and _factor_remolque > 0.001:
		target_pos = target_pos.lerp(_remolque_actual.global_position, _factor_remolque)

	global_position = global_position.lerp(target_pos, 1.0 - exp(-12.0 * delta))

	if spring_arm:
		var target_len = _base_spring_length + _extra_length_trailer
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, clamp(2.5 * delta, 0.0, 1.0))

func _verificar_remolque() -> void:
	var remolque: RigidBody3D = null
	var enganche = objetivo.find_child("Enganche", true, false)
	if enganche and enganche.get("conectado") == true:
		var remoto = enganche.get("enganche_remoto")
		if remoto and is_instance_valid(remoto):
			if enganche.has_method("_buscar_cuerpo"):
				remolque = enganche.call("_buscar_cuerpo", remoto) as RigidBody3D
			elif remoto.has_method("_buscar_cuerpo"):
				remolque = remoto.call("_buscar_cuerpo", remoto) as RigidBody3D
			elif remoto.get_parent() is RigidBody3D:
				remolque = remoto.get_parent() as RigidBody3D

	if remolque != _remolque_actual:
		_remolque_actual = remolque
		_aplicar_exclusion_remolque()

func _aplicar_exclusion_remolque() -> void:
	if not spring_arm or not is_instance_valid(spring_arm):
		return
	if _remolque_actual and is_instance_valid(_remolque_actual):
		var stack: Array[Node] = [_remolque_actual]
		while stack.size() > 0:
			var n = stack.pop_back()
			if n is CollisionObject3D:
				var rid = n.get_rid()
				if not _remolque_rids_excluidos.has(rid):
					_remolque_rids_excluidos.append(rid)
					spring_arm.add_excluded_object(rid)
			for ch in n.get_children():
				stack.append(ch)
		_extra_length_trailer = 12.0
	else:
		_remolque_rids_excluidos.clear()
		_extra_length_trailer = 0.0

func _on_camara_movida(relative: Vector2) -> void:
	var signo_y := -1.0 if invertir_eje_y else 1.0
	yaw -= relative.x * sensibilidad_rotacion
	pitch -= relative.y * sensibilidad_rotacion * signo_y
	pitch = clamp(pitch, limite_pitch.x, limite_pitch.y)
	
	rotation_degrees = Vector3(pitch, yaw, 0.0)

func aplicar_configuracion_camara(cfg_cam: Dictionary) -> void:
	if cfg_cam.has("sens_vehiculo_ext"):
		sensibilidad_rotacion = clampf(float(cfg_cam["sens_vehiculo_ext"]), 0.01, 0.40)
	if cfg_cam.has("sens_zoom"):
		sensibilidad_zoom = clampf(float(cfg_cam["sens_zoom"]) * 0.02, 0.004, 0.08)
	if cfg_cam.has("invertir_y"):
		invertir_eje_y = bool(cfg_cam["invertir_y"])
	if cfg_cam.has("fov"):
		var cam := find_child("Camera3D", true, false) as Camera3D
		if cam:
			cam.fov = clampf(float(cfg_cam["fov"]), 45.0, 100.0)

func _on_camara_pinch(delta_dist: float) -> void:
	if spring_arm:
		_base_spring_length = clamp(_base_spring_length - delta_dist * sensibilidad_zoom, 3.0, 30.0)

func set_active(active: bool) -> void:
	set_physics_process(active)
