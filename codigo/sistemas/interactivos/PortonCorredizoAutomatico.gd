extends Node3D
class_name PortonCorredizoAutomatico

## Controla el portón corredizo doble de la zona de tractocamiones en la Fábrica de Mensajería.
## Inicia cerrado y se desliza automáticamente al acercarse un vehículo o jugador.

const DESPLAZAMIENTO_APERTURA := 6.0

var hoja_izq: Node3D = null
var hoja_der: Node3D = null
var _pos_base_izq: Vector3 = Vector3.ZERO
var _pos_base_der: Vector3 = Vector3.ZERO
var _area: Area3D = null
var _cuerpos_cerca: Array[Node] = []
var _apertura: float = 0.0
var _tiempo_gracia: float = 0.0
var _es_fantasma: bool = false


func _ready() -> void:
	var p: Node = self
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			_es_fantasma = true
			return
		p = p.get_parent()

	var padre := get_parent()
	if padre:
		hoja_izq = padre.find_child("Puerta_Corrediza_Izq", true, false) as Node3D
		hoja_der = padre.find_child("Puerta_Corrediza_Der", true, false) as Node3D
		if is_instance_valid(hoja_izq):
			_pos_base_izq = hoja_izq.position
			_agregar_colision_hoja(hoja_izq)
		if is_instance_valid(hoja_der):
			_pos_base_der = hoja_der.position
			_agregar_colision_hoja(hoja_der)

	_area = Area3D.new()
	_area.name = "AreaSensorPortonCorredizo"
	_area.position = Vector3(26.5, 2.5, 21.15)
	_area.monitoring = true
	_area.monitorable = false
	_area.collision_layer = 0
	_area.collision_mask = 4294967295

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.5, 5.5, 18.0)
	col.shape = box
	_area.add_child(col)
	add_child(_area)

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


func _agregar_colision_hoja(hoja: Node3D) -> void:
	if not is_instance_valid(hoja) or hoja.find_child("ColisionHoja", true, false):
		return
	var mi := hoja as MeshInstance3D
	if not mi:
		mi = hoja.find_child("*", true, false) as MeshInstance3D
	if not mi or not mi.mesh:
		return
	var aabb := mi.get_aabb()
	var sb := StaticBody3D.new()
	sb.name = "ColisionHoja"
	sb.collision_layer = 1
	sb.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(aabb.size.x, 0.25), maxf(aabb.size.y, 0.25), maxf(aabb.size.z, 0.25))
	col.shape = box
	col.position = aabb.get_center()
	sb.add_child(col)
	mi.add_child(sb)


func _es_objetivo_valido(body: Node) -> bool:
	if not is_instance_valid(body) or body is StaticBody3D:
		return false
	if body.is_in_group("Vehiculo") or body.is_in_group("vehiculo") or body.is_in_group("trailers") or body.is_in_group("remolque") or body.is_in_group("jugador"):
		return true
	if body is RigidBody3D or body is CharacterBody3D:
		return true
	return false


func _on_body_entered(body: Node) -> void:
	if _es_fantasma or not _es_objetivo_valido(body):
		return
	if not _cuerpos_cerca.has(body):
		_cuerpos_cerca.append(body)
	_tiempo_gracia = 1.5


func _on_body_exited(body: Node) -> void:
	_cuerpos_cerca.erase(body)


func _process(delta: float) -> void:
	if _es_fantasma:
		return

	for i in range(_cuerpos_cerca.size() - 1, -1, -1):
		if not is_instance_valid(_cuerpos_cerca[i]):
			_cuerpos_cerca.remove_at(i)

	var abierto := not _cuerpos_cerca.is_empty()
	if abierto:
		_tiempo_gracia = 1.5
	elif _tiempo_gracia > 0.0:
		_tiempo_gracia = maxf(0.0, _tiempo_gracia - delta)
		abierto = true

	var objetivo := 1.0 if abierto else 0.0
	_apertura = lerpf(_apertura, objetivo, clampf(delta * 3.5, 0.0, 1.0))

	if is_instance_valid(hoja_izq):
		hoja_izq.position = _pos_base_izq + Vector3(-DESPLAZAMIENTO_APERTURA * _apertura, 0.0, 0.0)
	if is_instance_valid(hoja_der):
		hoja_der.position = _pos_base_der + Vector3(DESPLAZAMIENTO_APERTURA * _apertura, 0.0, 0.0)
