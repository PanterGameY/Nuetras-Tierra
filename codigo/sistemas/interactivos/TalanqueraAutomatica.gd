extends Node3D
class_name TalanqueraAutomatica

## Controla las barras vehiculares (talanqueras) de la Fábrica de Mensajería
## para abrirse suavemente cuando un vehículo se acerca por la entrada o salida.

var brazo_izq: Node3D = null
var brazo_der: Node3D = null
var _base_basis_izq: Basis = Basis.IDENTITY
var _base_basis_der: Basis = Basis.IDENTITY
var _area: Area3D = null
var _vehiculos_cerca: Array[Node] = []
var _angulo_actual: float = 0.0
var _tiempo_gracia: float = 0.0
var _es_fantasma: bool = false
var _mensajero_ref: Node = null
var _ultimo_aviso_bloqueo: float = -10.0


func _ready() -> void:
	var p: Node = self
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			_es_fantasma = true
			return
		p = p.get_parent()

	var padre := get_parent()
	if padre:
		brazo_izq = padre.find_child("Talanquera_Brazo_Izq", true, false) as Node3D
		brazo_der = padre.find_child("Talanquera_Brazo_Der", true, false) as Node3D
		_mensajero_ref = padre.find_child("Mensajero", true, false)
		if not _mensajero_ref:
			for c in padre.get_children():
				if c.get_script() and "Mensajero" in str(c.get_script().resource_path):
					_mensajero_ref = c
					break
		if is_instance_valid(brazo_izq):
			_base_basis_izq = brazo_izq.transform.basis
			_agregar_colision_brazo(brazo_izq)
		if is_instance_valid(brazo_der):
			_base_basis_der = brazo_der.transform.basis
			_agregar_colision_brazo(brazo_der)

	_area = Area3D.new()
	_area.name = "AreaSensorTalanquera"
	_area.position = Vector3(7.0, 1.5, 20.45)
	_area.monitoring = true
	_area.monitorable = false
	_area.collision_layer = 0
	_area.collision_mask = 4294967295

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 3.2, 13.5)
	col.shape = box
	_area.add_child(col)
	add_child(_area)

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


func _agregar_colision_brazo(brazo: Node3D) -> void:
	if not is_instance_valid(brazo) or brazo.find_child("ColisionBrazo", true, false):
		return
	var mi := brazo as MeshInstance3D
	if not mi:
		mi = brazo.find_child("*", true, false) as MeshInstance3D
	if not mi or not mi.mesh:
		return
	var aabb := mi.get_aabb()
	var sb := StaticBody3D.new()
	sb.name = "ColisionBrazo"
	sb.collision_layer = 1
	sb.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(aabb.size.x, 0.25), maxf(aabb.size.y, 0.25), maxf(aabb.size.z, 0.25))
	col.shape = box
	col.position = aabb.get_center()
	sb.add_child(col)
	mi.add_child(sb)

func _es_vehiculo(body: Node) -> bool:
	if not is_instance_valid(body):
		return false
	if body.is_in_group("Vehiculo") or body.is_in_group("vehiculo"):
		return true
	if body is RigidBody3D and ("activo" in body or "hiage" in body.name.to_lower() or "sprinter" in body.name.to_lower()):
		return true
	return false


func _on_body_entered(body: Node) -> void:
	if _es_fantasma or not _es_vehiculo(body):
		return
	if not _vehiculos_cerca.has(body):
		_vehiculos_cerca.append(body)
	_tiempo_gracia = 1.0


func _on_body_exited(body: Node) -> void:
	_vehiculos_cerca.erase(body)


func _process(delta: float) -> void:
	if _es_fantasma:
		return

	# Limpiar referencias inválidas
	for i in range(_vehiculos_cerca.size() - 1, -1, -1):
		if not is_instance_valid(_vehiculos_cerca[i]):
			_vehiculos_cerca.remove_at(i)

	var abierto := not _vehiculos_cerca.is_empty()
	if abierto and is_instance_valid(_mensajero_ref):
		var est := int(_mensajero_ref.get("estado_actual"))
		# Bloquear salida mientras esta cargando (1) o esperando autorizacion de salida (2)
		if est == 1 or est == 2:
			abierto = false
			var ahora := Time.get_ticks_msec() * 0.001
			if ahora - _ultimo_aviso_bloqueo > 4.0:
				_ultimo_aviso_bloqueo = ahora
				if _mensajero_ref.has_method("_mostrar_notificacion"):
					var msg := "Carga todas las cajas antes de salir." if est == 1 else "Solicita autorizacion de salida en Recepcion."
					_mensajero_ref.call("_mostrar_notificacion", msg)
	if abierto:
		_tiempo_gracia = 1.0
	elif _tiempo_gracia > 0.0:
		_tiempo_gracia = maxf(0.0, _tiempo_gracia - delta)
		abierto = true

	var objetivo := 82.0 if abierto else 0.0
	_angulo_actual = lerpf(_angulo_actual, objetivo, clampf(delta * 7.5, 0.0, 1.0))

	if is_instance_valid(brazo_izq):
		brazo_izq.transform.basis = Basis(Vector3.BACK, deg_to_rad(_angulo_actual)) * _base_basis_izq
	if is_instance_valid(brazo_der):
		brazo_der.transform.basis = Basis(Vector3.BACK, deg_to_rad(-_angulo_actual)) * _base_basis_der
