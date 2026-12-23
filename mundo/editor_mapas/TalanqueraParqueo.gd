class_name TalanqueraParqueo
extends Node3D

@export var angulo_abierto_deg: float = 89.0
@export var velocidad_brazo: float = 8.0
@export var largo_deteccion: float = 13.0
@export var tiempo_gracia: float = 1.0

var _brazo: Node3D = null
var _area: Area3D = null
var _angulo_actual: float = 0.0
var _gracia_restante: float = 0.0

func _ready() -> void:
	_brazo = find_child("BrazoTalanquera", true, false) as Node3D
	_configurar_sensor()
	_configurar_colision_poste()

func _configurar_sensor() -> void:
	_area = Area3D.new()
	_area.name = "SensorVehiculo"
	_area.monitoring = true
	_area.monitorable = false
	_area.collision_layer = 0
	_area.collision_mask = 0xFFFFFFFF
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 5.2, largo_deteccion)
	cs.shape = box
	cs.position = Vector3(2.6, 2.0, 0.0)
	_area.add_child(cs)
	add_child(_area)

func _configurar_colision_poste() -> void:
	var sb := StaticBody3D.new()
	sb.name = "ColisionPosteTalanquera"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.46, 1.35, 0.46)
	cs.shape = box
	cs.position = Vector3(0.0, 0.675, 0.0)
	sb.add_child(cs)
	add_child(sb)

func _es_vehiculo_o_jugador(body: Node) -> bool:
	if not is_instance_valid(body):
		return false
	if body is VehicleBody3D or body is CharacterBody3D:
		return true
	var cur: Node = body
	for _i in range(2):
		if cur == null:
			break
		if (cur.is_in_group("Vehiculo") or cur.is_in_group("vehiculo")
				or cur.is_in_group("vehiculo_jugador") or cur.is_in_group("remolque")
				or cur.is_in_group("trailers") or cur.is_in_group("jugador")
				or cur.is_in_group("Jugador") or cur.is_in_group("player")
				or cur.is_in_group("trafico")):
			return true
		if cur is RigidBody3D and ("activo" in cur or "masa_pesado_kg" in cur):
			return true
		var n := cur.name.to_lower()
		if (n.contains("vehiculo") or n.contains("camion") or n.contains("tracto")
				or n.contains("carro") or n.contains("t800") or n.contains("t680")
				or n.contains("kodiak") or n.contains("npr") or n.contains("duster")
				or n.contains("sprinter") or n.contains("trailer") or n.contains("remolque")
				or n.contains("player") or n.contains("jugador")):
			return true
		cur = cur.get_parent()
	return false

func _hay_vehiculo_en_sensor() -> bool:
	if not is_instance_valid(_area):
		return false
	for body in _area.get_overlapping_bodies():
		if _es_vehiculo_o_jugador(body):
			return true
	return false

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_brazo):
		return
	var detectado := _hay_vehiculo_en_sensor()
	if detectado:
		_gracia_restante = tiempo_gracia
	elif _gracia_restante > 0.0:
		_gracia_restante = maxf(0.0, _gracia_restante - delta)
	var mantener_abierto := detectado or (_gracia_restante > 0.0)
	var objetivo_rad := deg_to_rad(angulo_abierto_deg) if mantener_abierto else 0.0
	_angulo_actual = move_toward(_angulo_actual, objetivo_rad, velocidad_brazo * delta)
	_brazo.rotation.z = _angulo_actual
