extends Node3D
class_name TalanqueraConjunto

## Controla el brazo de la talanquera en porteria_conjunto.glb.
## Agrupa los segmentos BrazoSeg* en un pivote y abre suavemente al detectar
## vehículos o al jugador acercándose por la entrada/salida del conjunto.

var _pivote: Node3D = null
var _colision_brazo: StaticBody3D = null
var _area: Area3D = null
var _cuerpos_cerca: Array[Node] = []
var _angulo_actual: float = 0.0
var _tiempo_gracia: float = 0.0
var _es_fantasma: bool = false

const ANGULO_ABIERTO := deg_to_rad(78.0)
const VELOCIDAD_GIRO := 3.2


func _ready() -> void:
	var p: Node = self
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			_es_fantasma = true
			return
		p = p.get_parent()

	_configurar_pivote_brazo()
	_crear_area_sensor()


func _configurar_pivote_brazo() -> void:
	var segmentos: Array[Node3D] = []
	for ch in get_children():
		if ch is Node3D and ch.name.begins_with("BrazoSeg"):
			segmentos.append(ch as Node3D)

	if segmentos.is_empty():
		return

	# Bisagra del brazo en el gabinete GabTalanq (espacio local de porteria_conjunto.glb)
	_pivote = Node3D.new()
	_pivote.name = "PivoteBrazoTalanquera"
	_pivote.position = Vector3(2.25, 1.02, 0.55)
	add_child(_pivote)

	for seg in segmentos:
		var pos_local := seg.position - _pivote.position
		var rot_local := seg.rotation
		var esc_local := seg.scale
		remove_child(seg)
		_pivote.add_child(seg)
		seg.position = pos_local
		seg.rotation = rot_local
		seg.scale = esc_local

	# Colisión física del brazo cuando está cerrado
	_colision_brazo = StaticBody3D.new()
	_colision_brazo.name = "ColisionBrazoTalanquera"
	_colision_brazo.collision_layer = 1
	_colision_brazo.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 0.28, 0.25)
	col.shape = box
	col.position = Vector3(1.75, 0.0, 0.0)
	_colision_brazo.add_child(col)
	_pivote.add_child(_colision_brazo)


func _crear_area_sensor() -> void:
	_area = Area3D.new()
	_area.name = "AreaSensorTalanqueraConjunto"
	_area.position = Vector3(4.0, 1.5, 0.55)
	_area.monitoring = true
	_area.monitorable = false
	_area.collision_layer = 0
	_area.collision_mask = 4294967295

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.5, 3.6, 12.5)
	col.shape = box
	_area.add_child(col)
	add_child(_area)

	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


func _es_actor_valido(body: Node) -> bool:
	if not is_instance_valid(body) or body == _colision_brazo:
		return false
	if body.is_in_group("Vehiculo") or body.is_in_group("vehiculo") or body.is_in_group("Jugador"):
		return true
	if body is CharacterBody3D:
		return true
	if body is RigidBody3D and ("activo" in body or "hiage" in body.name.to_lower() or "sprinter" in body.name.to_lower()):
		return true
	return false


func _on_body_entered(body: Node) -> void:
	if _es_fantasma or not _es_actor_valido(body):
		return
	if not _cuerpos_cerca.has(body):
		_cuerpos_cerca.append(body)
	_tiempo_gracia = 1.2


func _on_body_exited(body: Node) -> void:
	_cuerpos_cerca.erase(body)


func _process(delta: float) -> void:
	if _es_fantasma or not is_instance_valid(_pivote):
		return

	for i in range(_cuerpos_cerca.size() - 1, -1, -1):
		if not is_instance_valid(_cuerpos_cerca[i]):
			_cuerpos_cerca.remove_at(i)

	var abierto := not _cuerpos_cerca.is_empty()
	if abierto:
		_tiempo_gracia = 1.2
	elif _tiempo_gracia > 0.0:
		_tiempo_gracia -= delta
		abierto = true

	var objetivo: float = ANGULO_ABIERTO if abierto else 0.0
	_angulo_actual = move_toward(_angulo_actual, objetivo, VELOCIDAD_GIRO * delta)
	_pivote.rotation.z = _angulo_actual

	if is_instance_valid(_colision_brazo):
		_colision_brazo.set_deferred("collision_layer", 0 if _angulo_actual > 0.5 else 1)
