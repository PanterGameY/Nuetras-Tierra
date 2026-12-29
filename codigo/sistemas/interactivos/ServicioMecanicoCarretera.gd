# ServicioMecanicoCarretera.gd - Sistema Autónomo de Asistencia Mecánica y Auxilio Vial con Tráfico IA
# Desarrollado para Nuestra Tierra 2.0 (Godot 4.7) - Panter Studio
# Integra despacho retrasado realista, navegación fluida en la red vial de tráfico IA (TrafficNetworkManager3D),
# aproximación cinemática detrás del camión/remolque, rótulos 3D llamativos, luces de emergencia,
# descenso del personaje mecánico (cápsula 3D), abastecimiento de combustible, reparación de llanta, motor y rescate.
extends Node3D
class_name ServicioMecanicoCarretera

signal asistencia_iniciada(tipo_servicio: int)
signal reparacion_completada(tipo_servicio: int)
signal vehiculo_retirado()

enum TipoServicio {
	COMBUSTIBLE = 0,
	PINCHAZO = 1,
	AVERIA_MECANICA = 2,
	DESVOLCAR_RESCATE = 3
}

enum EstadoAuxilio {
	INACTIVO = 0,
	DESPACHADO = 1,
	EN_RUTA_IA = 2,
	ESTACIONANDO = 3,
	TRABAJANDO = 4,
	RETIRADA = 5
}

const NOMBRES_SERVICIO: Dictionary = {
	TipoServicio.COMBUSTIBLE: "Suministro de Combustible",
	TipoServicio.PINCHAZO: "Cambio de Llanta Ponchada",
	TipoServicio.AVERIA_MECANICA: "Reparación de Avería de Motor",
	TipoServicio.DESVOLCAR_RESCATE: "Rescate y Desvolcado"
}

const TARIFAS: Dictionary = {
	TipoServicio.COMBUSTIBLE: 60000,
	TipoServicio.PINCHAZO: 85000,
	TipoServicio.AVERIA_MECANICA: 120000,
	TipoServicio.DESVOLCAR_RESCATE: 150000
}

static var instance: ServicioMecanicoCarretera = null

@export_group("Configuración de Despacho y Tráfico IA")
@export var demora_despacho_s: float = 3.5           # Tiempo de comunicación y despacho por radio
@export var distancia_spawn_carretera_m: float = 170.0 # Distancia atrás en la vía donde aparece el vehículo
@export var velocidad_crucero_ia_ms: float = 14.5      # ~52 km/h velocidad de circulación en el tráfico
@export var distancia_estacionamiento_m: float = 9.0   # Distancia de parada detrás del camión averiado
@export var duracion_reparacion_s: float = 5.5

const RUTA_T800_GRUA_TSCN := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn"
const RUTA_T800_GRUA_GLB := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.glb"
const RUTA_MECANICO_GLB := "res://modelos3d/personajes/mecanico_vial/mecanico_vial.glb"
const RADIO_RUEDA_GRUA := 0.52

var _mecanico_anim_player: AnimationPlayer = null
var _mecanico_es_modelo_3d: bool = false

# Referencias a nodos visuales
var chasis_camioneta: Node3D = null
var _grua_visual: Node3D = null
var _ruedas_visuales: Array[Node3D] = []
var _ruedas_directrices: Array[Node3D] = []
var _ruedas_base_basis: Dictionary = {}
var _grua_base_pos: Vector3 = Vector3.ZERO
var _ground_y_objetivo: float = 0.0
var _ray_timer: float = 0.0
var _vel_actual_ms: float = 0.0
var _vel_prev_ms: float = 0.0
var _yaw_prev: float = 0.0
var _angulo_rueda: float = 0.0
var _steer_actual: float = 0.0
var _pitch_chasis: float = 0.0
var _roll_chasis: float = 0.0
var _luces_grua_hazard: Array[MeshInstance3D] = []
var luces_estacionarias: Array[MeshInstance3D] = []
var torreta_ambar: MeshInstance3D = null
var cartel_mecanico: Label3D = null
var personaje_mecanico: Node3D = null
var prop_herramienta: Node3D = null

# Estado y navegación IA
var estado_actual: EstadoAuxilio = EstadoAuxilio.INACTIVO
var camión_objetivo: Node3D = null
var tipo_servicio_actual: int = TipoServicio.PINCHAZO
var rueda_objetivo_nombre: String = ""

var _posicion_estacionamiento: Vector3 = Vector3.ZERO
var _camino_ia: Path3D = null
var _path_follow_ia: PathFollow3D = null
var _sentido_ia: float = 1.0
var _notif_media_enviada: bool = false
var _hazard_tween: Tween = null
var _cartel_pulse_tween: Tween = null
var _en_servicio: bool = false

func _ready() -> void:
	instance = self
	add_to_group("servicio_mecanico")
	
	chasis_camioneta = get_node_or_null("ChasisCamioneta")
	torreta_ambar = get_node_or_null("ChasisCamioneta/TorretaAmbar")
	cartel_mecanico = get_node_or_null("ChasisCamioneta/CartelMecanico")
	personaje_mecanico = get_node_or_null("PersonajeMecanico")
	
	for l in find_children("*Estacionaria*", "MeshInstance3D", true, false):
		luces_estacionarias.append(l as MeshInstance3D)

	_montar_visual_t800_grua()

	if is_instance_valid(cartel_mecanico):
		_iniciar_pulso_cartel()


func _montar_visual_t800_grua() -> void:
	if not is_instance_valid(chasis_camioneta) or is_instance_valid(_grua_visual):
		return
	var ruta: String = RUTA_T800_GRUA_TSCN if ResourceLoader.exists(RUTA_T800_GRUA_TSCN) else RUTA_T800_GRUA_GLB
	if not ResourceLoader.exists(ruta):
		return
	var ps := load(ruta) as PackedScene
	if not ps:
		return

	# Ocultar la camioneta blanca provisional (mantenemos ObstaculoTraficoIA y el cartel)
	for hijo in chasis_camioneta.get_children():
		if hijo == cartel_mecanico or hijo == personaje_mecanico:
			continue
		if hijo is Node3D:
			(hijo as Node3D).visible = false

	var inst := ps.instantiate() as Node3D
	if not inst:
		return
	inst.name = "KenT800GruaIA"
	# Quitar scripts pesados de físicas/audio/HUD/controles ANTES de add_child para que sea 100% visual y ligero
	if inst is RigidBody3D:
		(inst as RigidBody3D).freeze = true
		(inst as RigidBody3D).freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		(inst as RigidBody3D).collision_layer = 0
		(inst as RigidBody3D).collision_mask = 0
	inst.set_script(null)
	var quitar_nodos: Array[Node] = []
	for ch in inst.find_children("*", "Node", true, false):
		var nm_c: String = String(ch.name)
		if nm_c in ["GruaWreckerController", "T800GruaModsSync", "Motor", "ControladorRPM", "SelectorMarchas", "SonidoVehiculoPesado", "CameraManager", "UIVehiculo", "Enganche", "SistemaDanoColision", "CustomizerComponent"]:
			quitar_nodos.append(ch)
		elif ch is CollisionShape3D:
			(ch as CollisionShape3D).disabled = true
		elif ch is RayCast3D:
			(ch as RayCast3D).enabled = false
			ch.set_script(null)
			ch.set_physics_process(false)
		elif ch is Node and ch.get_script() != null and nm_c != "T800Setup" and nm_c != "GruaMaterialSync" and nm_c != "IluminacionFalsaVehiculo":
			ch.set_script(null)
	for qn in quitar_nodos:
		if is_instance_valid(qn) and qn.get_parent():
			qn.get_parent().remove_child(qn)
			qn.free()

	chasis_camioneta.add_child(inst)
	inst.visible = true
	_grua_visual = inst

	# Bajar ligeramente la malla visual de cada rueda para apoyar el caucho exactamente en el suelo (Y=0)
	var min_wheel_bottom_y: float = 999.0
	_ruedas_visuales.clear()
	_ruedas_directrices.clear()
	_ruedas_base_basis.clear()
	for n in _grua_visual.find_children("*", "Node3D", true, false):
		var nm: String = String(n.name)
		if nm == "Grua_Cables_Estaticos" or nm.begins_with("Grua_Cil_") or nm.begins_with("Grua_Manguera_"):
			(n as Node3D).visible = false
		elif nm in ["Rueda_DD", "Rueda_DI", "Rueda_TD1", "Rueda_TD2", "Rueda_TI1", "Rueda_TI2"]:
			var rn := n as Node3D
			# En T800_Grua.tscn las ruedas reposan dentro de RayCast3D sin el script llanta_pesada; bajarlas a la línea del suelo
			rn.position.y -= 0.34
			_ruedas_visuales.append(rn)
			_ruedas_base_basis[rn.get_instance_id()] = rn.basis
			var w_bottom: float = rn.global_position.y - RADIO_RUEDA_GRUA - _grua_visual.global_position.y
			if w_bottom < min_wheel_bottom_y:
				min_wheel_bottom_y = w_bottom
			if nm in ["Rueda_DD", "Rueda_DI"]:
				_ruedas_directrices.append(rn)
		elif nm == "Grua_Torreta_Luces" and n is MeshInstance3D:
			torreta_ambar = n as MeshInstance3D
	# Compensar altura total para que el punto inferior de las llantas toque exactamente Y = 0.0
	if min_wheel_bottom_y < 100.0:
		_grua_visual.position.y -= min_wheel_bottom_y

	# Colocar luces estacionarias ámbar en esquinas delanteras y traseras de la T800 Grua (siempre visibles!)
	_luces_grua_hazard.clear()
	var sph := SphereMesh.new()
	sph.radius = 0.18
	sph.height = 0.36
	var pos_luces: Array[Vector3] = [
		Vector3(-1.16, 1.05, -4.75),
		Vector3( 1.16, 1.05, -4.75),
		Vector3(-1.22, 1.18,  4.95),
		Vector3( 1.22, 1.18,  4.95),
	]
	for p in pos_luces:
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		var mat_h := StandardMaterial3D.new()
		mat_h.albedo_color = Color(1.0, 0.65, 0.08, 1.0)
		mat_h.emission_enabled = true
		mat_h.emission = Color(1.0, 0.60, 0.05, 1.0)
		mat_h.emission_energy_multiplier = 6.0
		mi.material_override = mat_h
		mi.position = p
		_grua_visual.add_child(mi)
		_luces_grua_hazard.append(mi)

	# Elevar cartel flotante sobre la torre de la grúa si existe
	if is_instance_valid(cartel_mecanico):
		cartel_mecanico.visible = true
		cartel_mecanico.position = Vector3(0.0, 4.35, -0.5)

func _physics_process(delta: float) -> void:
	if estado_actual == EstadoAuxilio.EN_RUTA_IA:
		_procesar_transito_ia(delta)
	elif estado_actual == EstadoAuxilio.ESTACIONANDO:
		_procesar_estacionamiento_realista(delta)
	elif estado_actual == EstadoAuxilio.RETIRADA:
		_procesar_retirada_realista(delta)

# ═════════════════════════════════════════════════════════════════════════════
# API ESTÁTICA PÚBLICA
# ═════════════════════════════════════════════════════════════════════════════

static func solicitar_servicio(tipo: int = TipoServicio.PINCHAZO, objetivo: Node3D = null, rueda: String = "") -> bool:
	var tree = Engine.get_main_loop() as SceneTree
	if not tree:
		return false
		
	var servicio = instance
	if not is_instance_valid(servicio) or not servicio.is_inside_tree():
		var escena = load("res://codigo/sistemas/interactivos/VehiculoMecanicoAsistencia.tscn")
		if not escena:
			push_error("[ServicioMecanico] No se pudo cargar VehiculoMecanicoAsistencia.tscn")
			return false
		servicio = escena.instantiate() as ServicioMecanicoCarretera
		var escena_activa = tree.current_scene
		if not escena_activa:
			escena_activa = tree.root
		escena_activa.add_child(servicio)
		
	if not is_instance_valid(objetivo):
		objetivo = resolver_vehiculo_cercano(tree)
		
	if not is_instance_valid(objetivo):
		if CelularUI.instance:
			CelularUI.instance.notificar("No se encontró ningún vehículo para asistir.", "alerta")
		return false
		
	return servicio.iniciar_servicio(objetivo, tipo, rueda)

func solicitar_asistencia(camion: RigidBody3D, rueda_nombre: String = "") -> bool:
	return iniciar_servicio(camion, TipoServicio.PINCHAZO, rueda_nombre)

static func resolver_vehiculo_cercano(tree: SceneTree) -> Node3D:
	var gestor = tree.root.get_node_or_null("GestorVehiculos")
	if gestor and "vehiculo_actual" in gestor and is_instance_valid(gestor.vehiculo_actual):
		return gestor.vehiculo_actual as Node3D
		
	var iv = tree.root.get_node_or_null("InputVehiculo")
	if iv and "vehiculo_actual" in iv and is_instance_valid(iv.vehiculo_actual):
		return iv.vehiculo_actual as Node3D
		
	var jugador = tree.get_first_node_in_group("jugador") as Node3D
	if not jugador and tree.current_scene:
		jugador = tree.current_scene.find_child("Jugador", true, false) as Node3D
		
	if is_instance_valid(jugador):
		if jugador.get("_conduciendo") == true and is_instance_valid(jugador.get("_vehiculo_actual")):
			return jugador.get("_vehiculo_actual") as Node3D
		if "vehiculo_actual" in jugador and is_instance_valid(jugador.vehiculo_actual):
			return jugador.vehiculo_actual as Node3D
			
		var vehiculos = tree.get_nodes_in_group("Vehiculo")
		if vehiculos.is_empty():
			vehiculos = tree.get_nodes_in_group("vehiculos")
		var menor_dist = 999999.0
		var veh_cercano: Node3D = null
		for v in vehiculos:
			if v is Node3D and is_instance_valid(v):
				var d = jugador.global_position.distance_to((v as Node3D).global_position)
				if d < menor_dist:
					menor_dist = d
					veh_cercano = v as Node3D
		if veh_cercano and menor_dist < 60.0:
			return veh_cercano
			
		return jugador
		
	if tree.current_scene:
		var t800 = tree.current_scene.find_child("T800_A", true, false) as Node3D
		if not t800:
			t800 = tree.current_scene.find_child("T800_Alargada", true, false) as Node3D
		if t800:
			return t800
			
	return null

static func puede_costear_servicio(tipo: int) -> bool:
	var costo = TARIFAS.get(tipo, 85000)
	var tree = Engine.get_main_loop() as SceneTree
	if not tree:
		return true
	var datos = tree.root.get_node_or_null("DatosUsuario")
	if datos and "dinero" in datos:
		return datos.dinero >= costo
	return true

# ═════════════════════════════════════════════════════════════════════════════
# INICIO Y DESPACHO CON TRÁFICO IA
# ═════════════════════════════════════════════════════════════════════════════

func iniciar_servicio(vehiculo: Node3D, tipo: int, rueda_nombre: String = "") -> bool:
	if _en_servicio:
		if CelularUI.instance:
			CelularUI.instance.notificar("La unidad de auxilio vial ya está en camino a tu posición.", "info")
		return false
		
	var costo = TARIFAS.get(tipo, 85000)
	var nombre_srv = NOMBRES_SERVICIO.get(tipo, "Auxilio Vial")
	
	# Verificar y debitar saldo
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos and "dinero" in datos:
		if datos.dinero < costo:
			if CelularUI.instance:
				CelularUI.instance.notificar("Saldo insuficiente ($ %d). Solicita un préstamo en el Banco." % costo, "alerta")
			return false
		datos.dinero -= costo
		if datos.has_method("save_local"):
			datos.save_local()
			
	var nequi = get_node_or_null("/root/SistemaFinancieroNequi")
	if nequi and nequi.has_method("registrar_transaccion"):
		nequi.call("registrar_transaccion", "Auxilio Mecánico (%s)" % nombre_srv, -costo, "Servicios")
	elif CelularUI.instance:
		CelularUI.instance.registrar_movimiento_nequi("out", "Auxilio Mecánico (%s)" % nombre_srv, costo)
		
	camión_objetivo = vehiculo
	tipo_servicio_actual = tipo
	rueda_objetivo_nombre = rueda_nombre
	_en_servicio = true
	_notif_media_enviada = false
	estado_actual = EstadoAuxilio.DESPACHADO
	
	emit_signal("asistencia_iniciada", tipo)
	
	# Notificación diegética de llamada y despacho
	if CelularUI.instance:
		CelularUI.instance.notificar("📻 Central Auxilio Vial: Solicitud de %s aprobada (-$ %d). Despachando móvil con tráfico en ruta..." % [nombre_srv, costo], "exito")
		
	# Demora inicial de despacho realista (2.8 - 3.5 segundos)
	var tw_dispatch = create_tween()
	tw_dispatch.tween_interval(demora_despacho_s)
	tw_dispatch.tween_callback(func():
		_iniciar_transito_en_trafico_ia()
	)
	
	return true

func _iniciar_transito_en_trafico_ia() -> void:
	if not is_instance_valid(camión_objetivo):
		_en_servicio = false
		estado_actual = EstadoAuxilio.INACTIVO
		return
		
	# 1. Determinar referencia de cola y posición de parada final detrás
	var ref_node = camión_objetivo
	var remolque = _obtener_remolque_acoplado(camión_objetivo)
	if is_instance_valid(remolque):
		ref_node = remolque
		
	var ref_trans = ref_node.global_transform
	var forward = -ref_trans.basis.z.normalized()
	
	var dist_detras = distancia_estacionamiento_m
	if is_instance_valid(remolque):
		dist_detras += 3.5
		
	_posicion_estacionamiento = ref_trans.origin - (forward * dist_detras)
	_posicion_estacionamiento.y = _obtener_altura_suelo(_posicion_estacionamiento, ref_trans.origin.y)
	
	# 2. Buscar si el camión está sobre un carril de la red de tráfico IA
	var red_trafico = _obtener_gestor_trafico()
	var mejor_camino: Path3D = null
	var mejor_offset: float = 0.0
	var menor_dist: float = INF
	
	if red_trafico and "all_paths" in red_trafico and not red_trafico.all_paths.is_empty():
		for p in red_trafico.all_paths:
			if not is_instance_valid(p) or p.curve == null:
				continue
			var loc = p.to_local(_posicion_estacionamiento)
			var off = p.curve.get_closest_offset(loc)
			var pt_world = p.to_global(p.curve.sample_baked(off))
			var d = _posicion_estacionamiento.distance_to(pt_world)
			if d < menor_dist:
				menor_dist = d
				mejor_camino = p
				mejor_offset = off
				
	# 3. Configurar spawn integrado en el tráfico con arranque realista
	visible = true
	scale = Vector3.ONE
	_vel_actual_ms = 6.5
	_vel_prev_ms = 6.5
	_steer_actual = 0.0
	_pitch_chasis = 0.0
	_roll_chasis = 0.0
	_ray_timer = 0.0
	_activar_luces_estacionarias(true)
	
	if mejor_camino != null and menor_dist <= 180.0:
		# Integrado directamente sobre el carril de tráfico más cercano
		_camino_ia = mejor_camino
		var len_c: float = _camino_ia.curve.get_baked_length()
		
		# Determinar sentido de circulación respecto al camión
		var off_next: float = minf(mejor_offset + 3.0, len_c)
		var pt_next: Vector3 = _camino_ia.to_global(_camino_ia.curve.sample_baked(off_next))
		var pt_now: Vector3 = _camino_ia.to_global(_camino_ia.curve.sample_baked(mejor_offset))
		var dir_camino: Vector3 = (pt_next - pt_now).normalized()
		_sentido_ia = 1.0 if forward.dot(dir_camino) >= 0.0 else -1.0
		
		var spawn_offset: float = fposmod(mejor_offset - (_sentido_ia * distancia_spawn_carretera_m), len_c)
		
		_path_follow_ia = PathFollow3D.new()
		_path_follow_ia.loop = true
		_path_follow_ia.rotation_mode = PathFollow3D.ROTATION_Y
		_camino_ia.add_child(_path_follow_ia)
		_path_follow_ia.progress = spawn_offset
		
		global_transform = _path_follow_ia.global_transform
		_ground_y_objetivo = _obtener_altura_suelo(global_position, global_position.y)
		global_position.y = _ground_y_objetivo
	else:
		# Si está fuera de una carretera con Path3D, aparece a 150m en dirección libre
		_camino_ia = null
		_path_follow_ia = null
		var spawn_pos: Vector3 = _posicion_estacionamiento - (forward * distancia_spawn_carretera_m)
		_ground_y_objetivo = _obtener_altura_suelo(spawn_pos, _posicion_estacionamiento.y)
		spawn_pos.y = _ground_y_objetivo
		global_position = spawn_pos
		look_at(_posicion_estacionamiento, Vector3.UP)

	_yaw_prev = global_rotation.y
	estado_actual = EstadoAuxilio.EN_RUTA_IA
	
	if CelularUI.instance:
		CelularUI.instance.notificar("🚨 Ken T800 Grua despachada por el carril más cercano hacia tu ubicación...", "info")

func _procesar_transito_ia(delta: float) -> void:
	if not is_instance_valid(camión_objetivo):
		_retirar_camioneta_asistencia()
		return
		
	var dist_al_objetivo: float = global_position.distance_to(_posicion_estacionamiento)
	
	# Aviso intermedio de aproximación por radio
	if dist_al_objetivo <= 85.0 and not _notif_media_enviada:
		_notif_media_enviada = true
		if CelularUI.instance:
			CelularUI.instance.notificar("🛠️ Ken T800 Grua en aproximación final (a %d m)..." % int(dist_al_objetivo), "info")

	# Velocidad objetivo realista con frenado progresivo desde 48 m antes de estacionar
	var vel_obj: float = velocidad_crucero_ia_ms
	if dist_al_objetivo < 48.0:
		vel_obj = lerpf(3.2, velocidad_crucero_ia_ms, clampf((dist_al_objetivo - 12.0) / 36.0, 0.0, 1.0))
	var tasa_cambio: float = 2.8 if vel_obj > _vel_actual_ms else 3.6
	_vel_actual_ms = move_toward(_vel_actual_ms, vel_obj, tasa_cambio * delta)

	# Raycast de altura de suelo optimizado (10 Hz en vez de cada frame)
	_ray_timer += delta
	if _ray_timer >= 0.10:
		_ray_timer = 0.0
		_ground_y_objetivo = _obtener_altura_suelo(global_position, _ground_y_objetivo)
			
	if is_instance_valid(_path_follow_ia) and is_instance_valid(_camino_ia):
		# Avanzar siguiendo la curva real del carril
		_path_follow_ia.progress += _sentido_ia * _vel_actual_ms * delta
		var p_next: Vector3 = _path_follow_ia.global_position
		global_position.x = p_next.x
		global_position.z = p_next.z
		global_position.y = lerpf(global_position.y, _ground_y_objetivo, clampf(delta * 10.0, 0.0, 1.0))
		
		var len_c: float = _camino_ia.curve.get_baked_length()
		var next_off: float = fposmod(_path_follow_ia.progress + (_sentido_ia * 4.5), len_c)
		var next_pt: Vector3 = _camino_ia.to_global(_camino_ia.curve.sample_baked(next_off))
		var dir: Vector3 = next_pt - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.1:
			var target_rot: Basis = Transform3D().looking_at(dir, Vector3.UP).basis
			global_transform.basis = global_transform.basis.slerp(target_rot, clampf(delta * 5.2, 0.0, 1.0))
	else:
		# Movimiento suave en línea hacia el punto de estacionamiento
		var dir: Vector3 = _posicion_estacionamiento - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.5:
			var move_step: Vector3 = dir.normalized() * _vel_actual_ms * delta
			global_position.x += move_step.x
			global_position.z += move_step.z
			global_position.y = lerpf(global_position.y, _ground_y_objetivo, clampf(delta * 10.0, 0.0, 1.0))
			var target_rot: Basis = Transform3D().looking_at(dir, Vector3.UP).basis
			global_transform.basis = global_transform.basis.slerp(target_rot, clampf(delta * 5.2, 0.0, 1.0))

	_animar_fisica_visual_grua(delta)
			
	# Al llegar al rango de parada final (~16 m)
	if dist_al_objetivo <= 16.0:
		_iniciar_maniobra_estacionamiento()


func _animar_fisica_visual_grua(delta: float) -> void:
	if not is_instance_valid(_grua_visual):
		return
	# Giro realista de las 6 ruedas conservando su orientación base exacta
	var rot_step: float = (_vel_actual_ms * delta) / RADIO_RUEDA_GRUA
	_angulo_rueda = fmod(_angulo_rueda + rot_step, TAU)
	var yaw_rate: float = angle_difference(_yaw_prev, global_rotation.y) / maxf(0.001, delta)
	_yaw_prev = global_rotation.y
	var steer_obj: float = clampf(yaw_rate * 0.55, -0.48, 0.48)
	_steer_actual = lerpf(_steer_actual, steer_obj, clampf(delta * 6.5, 0.0, 1.0))

	var b_spin := Basis(Vector3.RIGHT, -_angulo_rueda)
	var b_steer := Basis(Vector3.UP, _steer_actual)
	for r in _ruedas_visuales:
		if not is_instance_valid(r):
			continue
		var id_r: int = r.get_instance_id()
		var base_b: Basis = _ruedas_base_basis.get(id_r, Basis.IDENTITY) as Basis
		if r in _ruedas_directrices:
			r.basis = b_steer * b_spin * base_b
		else:
			r.basis = b_spin * base_b

	# Cabeceo firme al frenar/acelerar e inclinación sutil en curva
	var accel: float = (_vel_actual_ms - _vel_prev_ms) / maxf(0.001, delta)
	_vel_prev_ms = _vel_actual_ms
	_pitch_chasis = lerpf(_pitch_chasis, clampf(accel * 0.011, -0.042, 0.036), clampf(delta * 5.5, 0.0, 1.0))
	_roll_chasis = lerpf(_roll_chasis, clampf(-yaw_rate * 0.042, -0.052, 0.052), clampf(delta * 5.5, 0.0, 1.0))
	_grua_visual.rotation = Vector3(_pitch_chasis, 0.0, _roll_chasis)


func _iniciar_maniobra_estacionamiento() -> void:
	estado_actual = EstadoAuxilio.ESTACIONANDO
	if is_instance_valid(_path_follow_ia):
		_path_follow_ia.queue_free()
		_path_follow_ia = null


func _procesar_estacionamiento_realista(delta: float) -> void:
	if not is_instance_valid(camión_objetivo):
		_retirar_camioneta_asistencia()
		return
	var diff: Vector3 = _posicion_estacionamiento - global_position
	diff.y = 0.0
	var dist: float = diff.length()
	# Frenado progresivo real (las ruedas siguen girando y la nariz baja al frenar!)
	var vel_obj: float = clampf(dist * 0.52, 0.65, 6.0)
	_vel_actual_ms = move_toward(_vel_actual_ms, vel_obj, 3.4 * delta)
	if dist > 0.25:
		var paso: float = minf(dist, _vel_actual_ms * delta)
		var dir_n: Vector3 = diff / dist
		global_position.x += dir_n.x * paso
		global_position.z += dir_n.z * paso
		var target_rot: Basis = Transform3D().looking_at(dir_n, Vector3.UP).basis
		global_transform.basis = global_transform.basis.slerp(target_rot, clampf(delta * 4.5, 0.0, 1.0))

	_ray_timer += delta
	if _ray_timer >= 0.10:
		_ray_timer = 0.0
		_ground_y_objetivo = _obtener_altura_suelo(global_position, _ground_y_objetivo)
	global_position.y = lerpf(global_position.y, _ground_y_objetivo, clampf(delta * 10.0, 0.0, 1.0))
	_animar_fisica_visual_grua(delta)

	if dist <= 0.35:
		_vel_actual_ms = 0.0
		_animar_fisica_visual_grua(delta)
		look_at(Vector3(camión_objetivo.global_position.x, global_position.y, camión_objetivo.global_position.z), Vector3.UP)
		_reproducir_sfx_llegada()
		estado_actual = EstadoAuxilio.TRABAJANDO
		if CelularUI.instance:
			CelularUI.instance.notificar("👨‍🔧 La Ken T800 Grua se estacionó detrás. El mecánico está bajando...", "info")
		_descender_mecanico()

func _obtener_gestor_trafico() -> Node:
	var mgr = get_tree().get_first_node_in_group("traffic_network_manager")
	if not mgr and get_tree().current_scene:
		mgr = get_tree().current_scene.find_child("TrafficNetworkManager3D", true, false)
	return mgr

func _obtener_altura_suelo(pos: Vector3, fallback_y: float) -> float:
	if not is_inside_tree():
		return fallback_y
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(pos + Vector3(0, 10, 0), pos - Vector3(0, 25, 0))
	query.collision_mask = 1
	var hit = space.intersect_ray(query)
	if hit:
		return hit.position.y
	return fallback_y

func _obtener_remolque_acoplado(vehiculo: Node3D) -> RigidBody3D:
	var hitch = vehiculo.find_child("Enganche", true, false)
	if hitch and "conectado" in hitch and hitch.conectado and hitch.get("enganche_remoto"):
		if hitch.has_method("_buscar_cuerpo"):
			return hitch.call("_buscar_cuerpo", hitch.enganche_remoto) as RigidBody3D
	return null

# ═════════════════════════════════════════════════════════════════════════════
# SECUENCIA DEL MECÁNICO (CÁPSULA 3D)
# ═════════════════════════════════════════════════════════════════════════════

func _reproducir_anim_mecanico(nombre_anim: String, looping: bool = true) -> void:
	if not is_instance_valid(_mecanico_anim_player):
		return
	var anim_real: String = ""
	for a_name in _mecanico_anim_player.get_animation_list():
		if String(a_name).to_lower() == nombre_anim.to_lower() or nombre_anim.to_lower() in String(a_name).to_lower():
			anim_real = String(a_name)
			break
	if anim_real == "":
		return
	var anim_res: Animation = _mecanico_anim_player.get_animation(anim_real)
	if anim_res:
		anim_res.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	if _mecanico_anim_player.current_animation != anim_real or not _mecanico_anim_player.is_playing():
		_mecanico_anim_player.play(anim_real, 0.22)


func _asegurar_mecanico_3d() -> void:
	if is_instance_valid(personaje_mecanico) and _mecanico_es_modelo_3d:
		return
	if ResourceLoader.exists(RUTA_MECANICO_GLB):
		var ps := load(RUTA_MECANICO_GLB) as PackedScene
		if ps:
			# Ocultar cápsula vieja si existía
			if is_instance_valid(personaje_mecanico):
				personaje_mecanico.visible = false
				personaje_mecanico.queue_free()
			var inst := ps.instantiate() as Node3D
			inst.name = "MecanicoVial3D"
			add_child(inst)
			personaje_mecanico = inst
			_mecanico_es_modelo_3d = true
			_mecanico_anim_player = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if not is_instance_valid(prop_herramienta):
				prop_herramienta = Node3D.new()
				prop_herramienta.name = "PropHerramienta"
				prop_herramienta.position = Vector3(-0.34, 0.85, -0.22)
				inst.add_child(prop_herramienta)
			_reproducir_anim_mecanico("Idle", true)
			return
	# Respaldo solo si no existiera el GLB
	if not is_instance_valid(personaje_mecanico):
		personaje_mecanico = _crear_personaje_mecanico_capsula()


func _orientar_mecanico_hacia(punto: Vector3) -> void:
	if not is_instance_valid(personaje_mecanico):
		return
	var p_flat := Vector3(punto.x, personaje_mecanico.global_position.y, punto.z)
	if personaje_mecanico.global_position.distance_squared_to(p_flat) < 0.001:
		return
	personaje_mecanico.look_at(p_flat, Vector3.UP)
	# mecanico_vial.glb mira hacia +Z local; giramos 180° para que camine y trabaje SIEMPRE de frente!
	if _mecanico_es_modelo_3d:
		personaje_mecanico.rotate_y(PI)
	personaje_mecanico.rotation.x = 0.0
	personaje_mecanico.rotation.z = 0.0


func _construir_ruta_bordeando_camion(inicio: Vector3, fin: Vector3) -> Array[Vector3]:
	# Ruta perimetral estricta en L/U para rodear AMBOS vehículos (la grúa y el camión del jugador) sin atravesarlos jamás
	var ruta: Array[Vector3] = []
	if not is_instance_valid(camión_objetivo):
		ruta.append(fin)
		return ruta
	var c_xf: Transform3D = camión_objetivo.global_transform
	var fin_loc: Vector3 = c_xf.affine_inverse() * fin
	var lado: float = -1.0 if (c_xf.affine_inverse() * inicio).x <= 0.1 else 1.0
	var clearance_x: float = 2.85 * lado

	# 1. Salir perpendicularmente de la puerta del conductor de la grúa al pasillo libre
	var p1_puerta: Vector3 = to_global(Vector3(-2.85, 0.0, -2.1))
	p1_puerta.y = _obtener_altura_suelo(p1_puerta, fin.y)
	ruta.append(p1_puerta)

	# 2. Avanzar por el costado exterior de la grúa hasta pasar su defensa delantera
	var p2_frente_grua: Vector3 = to_global(Vector3(-2.85, 0.0, -5.8))
	p2_frente_grua.y = _obtener_altura_suelo(p2_frente_grua, fin.y)
	ruta.append(p2_frente_grua)

	# 3. Si el punto de trabajo está en el frente o en el lado opuesto, bordear la esquina correspondiente
	var fin_lado: float = 1.0 if fin_loc.x >= 0.0 else -1.0
	if tipo_servicio_actual == TipoServicio.AVERIA_MECANICA:
		var p_esq: Vector3 = c_xf * Vector3(-2.85, 0.0, -5.6)
		p_esq.y = _obtener_altura_suelo(p_esq, fin.y)
		ruta.append(p_esq)
	elif fin_lado != lado:
		var p_tras: Vector3 = c_xf * Vector3(clearance_x, 0.0, 5.6)
		p_tras.y = _obtener_altura_suelo(p_tras, fin.y)
		var p_tras_op: Vector3 = c_xf * Vector3(2.85 * fin_lado, 0.0, 5.6)
		p_tras_op.y = _obtener_altura_suelo(p_tras_op, fin.y)
		ruta.append(p_tras)
		ruta.append(p_tras_op)
		clearance_x = 2.85 * fin_lado

	# 4. Avanzar paralelo al camión del jugador hasta quedar frente al punto exacto de reparación
	var p_pasillo: Vector3 = c_xf * Vector3(clearance_x, 0.0, clampf(fin_loc.z, -5.6, 5.6))
	p_pasillo.y = _obtener_altura_suelo(p_pasillo, fin.y)
	ruta.append(p_pasillo)

	# 5. Entrar perpendicularmente al punto de trabajo
	ruta.append(fin)
	return ruta


func _caminar_ruta_mecanico(puntos: Array[Vector3], al_terminar: Callable) -> void:
	if puntos.is_empty() or not is_instance_valid(personaje_mecanico):
		al_terminar.call()
		return
	var idx: Array[int] = [0]
	var avanzar: Array[Callable] = [Callable()]
	avanzar[0] = func() -> void:
		if idx[0] >= puntos.size() or not is_instance_valid(personaje_mecanico):
			al_terminar.call()
			return
		var destino: Vector3 = puntos[idx[0]]
		destino.y = _obtener_altura_suelo(destino, personaje_mecanico.global_position.y)
		_orientar_mecanico_hacia(destino)
		var dist: float = maxf(0.1, personaje_mecanico.global_position.distance_to(destino))
		var dur: float = maxf(0.25, dist / 1.70)
		var tw: Tween = create_tween().set_trans(Tween.TRANS_LINEAR)
		tw.tween_property(personaje_mecanico, "global_position", destino, dur)
		tw.tween_callback(func():
			idx[0] += 1
			avanzar[0].call()
		)
	avanzar[0].call()


func _descender_mecanico() -> void:
	_asegurar_mecanico_3d()
	personaje_mecanico.visible = true
	personaje_mecanico.scale = Vector3.ONE
	personaje_mecanico.position = Vector3(-1.55, 0.0, -2.1)
	_actualizar_prop_mecanico(tipo_servicio_actual)
	_reproducir_sfx_puerta()

	var target_world_pos: Vector3 = _calcular_posicion_trabajo()
	target_world_pos.y = _obtener_altura_suelo(target_world_pos, target_world_pos.y)
	_reproducir_anim_mecanico("Walk", true)

	var ruta: Array[Vector3] = _construir_ruta_bordeando_camion(personaje_mecanico.global_position, target_world_pos)
	_caminar_ruta_mecanico(ruta, func():
		if is_instance_valid(camión_objetivo):
			_orientar_mecanico_hacia(camión_objetivo.global_position)
		_ejecutar_trabajo_mecanico()
	)

func _calcular_posicion_trabajo() -> Vector3:
	var c_trans = camión_objetivo.global_transform
	var forward = -c_trans.basis.z.normalized()
	var right = c_trans.basis.x.normalized()
	
	match tipo_servicio_actual:
		TipoServicio.COMBUSTIBLE:
			return c_trans.origin + (right * 1.5) - (forward * 0.4)
			
		TipoServicio.PINCHAZO:
			var sist_pinchazos = get_tree().get_first_node_in_group("sistema_pinchazos") as SistemaPinchazos
			if sist_pinchazos:
				if rueda_objetivo_nombre == "" or not sist_pinchazos.ruedas_estado.has(rueda_objetivo_nombre):
					for k in sist_pinchazos.ruedas_estado:
						if sist_pinchazos.ruedas_estado[k]["pinchada"]:
							rueda_objetivo_nombre = k
							break
				if rueda_objetivo_nombre != "" and sist_pinchazos.ruedas_estado.has(rueda_objetivo_nombre):
					var r = sist_pinchazos.ruedas_estado[rueda_objetivo_nombre]
					if r.get("raycast") and is_instance_valid(r["raycast"]):
						return r["raycast"].global_position + (right * 0.75)
			return c_trans.origin + (right * 1.4) + (forward * 1.2)
			
		TipoServicio.AVERIA_MECANICA:
			return c_trans.origin + (forward * 3.6)
			
		TipoServicio.DESVOLCAR_RESCATE:
			return c_trans.origin + (right * 2.8)
			
	return c_trans.origin + (right * 1.5)

func _ejecutar_trabajo_mecanico() -> void:
	if _mecanico_es_modelo_3d:
		if tipo_servicio_actual == TipoServicio.PINCHAZO or tipo_servicio_actual == TipoServicio.AVERIA_MECANICA:
			_reproducir_anim_mecanico("Work_Crouch", true)
		else:
			_reproducir_anim_mecanico("Work_Stand", true)
	else:
		var tw_crouch = create_tween()
		tw_crouch.tween_property(personaje_mecanico, "scale:y", 0.55, 0.35)
		tw_crouch.parallel().tween_property(personaje_mecanico, "position:y", -0.38, 0.35)
	
	match tipo_servicio_actual:
		TipoServicio.COMBUSTIBLE:
			_reproducir_sfx_combustible()
			if CelularUI.instance:
				CelularUI.instance.notificar("⛽ Suministrando combustible al tanque desde el bidón de emergencia...", "info")
				
		TipoServicio.PINCHAZO:
			_reproducir_sfx_gato_y_llave()
			if CelularUI.instance:
				CelularUI.instance.notificar("🛞 Mecánico usando gato hidráulico y llave neumática para montar repuesto...", "info")
				
		TipoServicio.AVERIA_MECANICA:
			_reproducir_sfx_reparacion_motor()
			if CelularUI.instance:
				CelularUI.instance.notificar("🔧 Diagnosticando inyección, circuito eléctrico y reparando avería...", "info")
				
		TipoServicio.DESVOLCAR_RESCATE:
			_reproducir_sfx_winche()
			if CelularUI.instance:
				CelularUI.instance.notificar("🏗️ Asegurando guayas y aplicando tracción con winche hidráulico...", "info")
				
	var tw_work = create_tween()
	tw_work.tween_interval(duracion_reparacion_s)
	tw_work.tween_callback(func():
		_completar_servicio_en_vehiculo()
		_levantar_y_retirar_mecanico()
	)

func _completar_servicio_en_vehiculo() -> void:
	match tipo_servicio_actual:
		TipoServicio.COMBUSTIBLE:
			if has_node("/root/InputVehiculo"):
				var iv = get_node("/root/InputVehiculo")
				iv.set("combustible", maxf(float(iv.get("combustible")), 50.0))
				iv.set("motor_encendido", false)
			if is_instance_valid(camión_objetivo) and "motor_encendido_vehiculo" in camión_objetivo:
				camión_objetivo.set("motor_encendido_vehiculo", false)
				
			var motor = camión_objetivo.find_child("Motor", true, false)
			if motor and "nivel_combustible_l" in motor and "capacidad_combustible_l" in motor:
				motor.nivel_combustible_l = maxf(motor.nivel_combustible_l, 140.0)
				motor.set("encendido", false)
				
			if CelularUI.instance:
				CelularUI.instance.notificar("✅ Tanque reabastecido con 140 L. ¡Ya puedes encender el motor!", "exito")
				
		TipoServicio.PINCHAZO:
			var sist_pinchazos = get_tree().get_first_node_in_group("sistema_pinchazos") as SistemaPinchazos
			if sist_pinchazos:
				sist_pinchazos.reparar_por_mecanico_asistencia()
			if CelularUI.instance:
				CelularUI.instance.notificar("✅ Rueda ponchada reemplazada. Presión a 110 PSI y repuesto listo.", "exito")
				
		TipoServicio.AVERIA_MECANICA:
			var motor = camión_objetivo.find_child("Motor", true, false)
			if motor:
				if "temperatura" in motor:
					motor.temperatura = 85.0
				if "temperatura_motor" in motor:
					motor.temperatura_motor = 85.0
				if "falla_motor_activa" in motor:
					motor.falla_motor_activa = false
				if "tipo_falla" in motor:
					motor.tipo_falla = ""
				if "averiado" in motor:
					motor.averiado = false
			if has_node("/root/InputVehiculo"):
				var iv = get_node("/root/InputVehiculo")
				iv.set("motor_encendido", false)
			if is_instance_valid(camión_objetivo) and "motor_encendido_vehiculo" in camión_objetivo:
				camión_objetivo.set("motor_encendido_vehiculo", false)
			if CelularUI.instance:
				CelularUI.instance.notificar("✅ Motor y transmisión calibrados al 100%. Vehículo operativo.", "exito")
				
		TipoServicio.DESVOLCAR_RESCATE:
			_enderezar_vehiculo(camión_objetivo)
			var remolque = _obtener_remolque_acoplado(camión_objetivo)
			if is_instance_valid(remolque):
				_enderezar_vehiculo(remolque)
			if CelularUI.instance:
				CelularUI.instance.notificar("✅ Vehículo enderezado y estabilizado sobre el pavimento.", "exito")
				
	emit_signal("reparacion_completada", tipo_servicio_actual)

func _enderezar_vehiculo(cuerpo: Node3D) -> void:
	if not is_instance_valid(cuerpo):
		return
	if cuerpo is RigidBody3D:
		var rb = cuerpo as RigidBody3D
		rb.freeze = true
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		var ground_y = _obtener_altura_suelo(rb.global_position, rb.global_position.y)
		var tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(rb, "rotation:z", 0.0, 1.2)
		tw.parallel().tween_property(rb, "rotation:x", 0.0, 1.2)
		tw.parallel().tween_property(rb, "global_position:y", ground_y + 0.35, 1.2)
		tw.tween_callback(func():
			if is_instance_valid(rb):
				rb.freeze = false
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
		)
	else:
		cuerpo.rotation.z = 0.0
		cuerpo.rotation.x = 0.0
		cuerpo.global_position.y = _obtener_altura_suelo(cuerpo.global_position, cuerpo.global_position.y) + 0.35

func _levantar_y_retirar_mecanico() -> void:
	if not _mecanico_es_modelo_3d:
		var tw_stand = create_tween()
		tw_stand.tween_property(personaje_mecanico, "scale:y", 1.0, 0.35)
		tw_stand.parallel().tween_property(personaje_mecanico, "position:y", 0.0, 0.35)

	var door_world_pos: Vector3 = to_global(Vector3(-1.55, 0.0, -2.1))
	door_world_pos.y = _obtener_altura_suelo(door_world_pos, door_world_pos.y)
	_reproducir_anim_mecanico("Walk", true)

	var ruta_vuelta: Array[Vector3] = _construir_ruta_bordeando_camion(door_world_pos, personaje_mecanico.global_position)
	ruta_vuelta.reverse()
	# Evitar repetir el punto inicial y entrar limpio por el lado exterior de la puerta
	if ruta_vuelta.size() > 1:
		ruta_vuelta.remove_at(0)
	ruta_vuelta.append(door_world_pos)
	_caminar_ruta_mecanico(ruta_vuelta, func():
		_reproducir_anim_mecanico("Idle", true)
		_reproducir_sfx_puerta()
		personaje_mecanico.visible = false
		_retirar_camioneta_asistencia()
	)

var _dist_retirada: float = 0.0
var _retirada_objetivo_desvio: Vector3 = Vector3.ZERO
var _retirada_en_carril: bool = false

func _retirar_camioneta_asistencia() -> void:
	estado_actual = EstadoAuxilio.RETIRADA
	_vel_actual_ms = 0.0
	_dist_retirada = 0.0
	_retirada_en_carril = false

	# Desactivar colisión del obstáculo IA para que JAMÁS choque ni mande a volar al jugador al retirarse
	var col_obs := get_node_or_null("ObstaculoTraficoIA/CollisionShape3D") as CollisionShape3D
	if col_obs:
		col_obs.disabled = true

	# Calcular punto de desvío amplio a la izquierda para rebasar el camión del jugador sin tocarlo
	var ref_forward: Vector3 = -global_transform.basis.z.normalized()
	var ref_right: Vector3 = global_transform.basis.x.normalized()
	if is_instance_valid(camión_objetivo):
		ref_forward = -camión_objetivo.global_transform.basis.z.normalized()
		ref_right = camión_objetivo.global_transform.basis.x.normalized()
		_retirada_objetivo_desvio = camión_objetivo.global_position - (ref_right * 4.4) + (ref_forward * 14.0)
	else:
		_retirada_objetivo_desvio = global_position - (ref_right * 4.4) + (ref_forward * 22.0)
	_retirada_objetivo_desvio.y = _obtener_altura_suelo(_retirada_objetivo_desvio, global_position.y)

	if CelularUI.instance:
		CelularUI.instance.notificar("La Ken T800 Grua rodea tu vehiculo y se reintegra al carril vial. ¡Buen viaje!", "info")


func _conectar_retirada_a_carril_mas_cercano() -> void:
	if not is_instance_valid(_camino_ia) or _camino_ia.curve == null:
		return
	var loc: Vector3 = _camino_ia.to_local(global_position)
	var off: float = _camino_ia.curve.get_closest_offset(loc)
	var len_c: float = _camino_ia.curve.get_baked_length()
	if is_instance_valid(_path_follow_ia):
		_path_follow_ia.queue_free()
	_path_follow_ia = PathFollow3D.new()
	_path_follow_ia.loop = true
	_path_follow_ia.rotation_mode = PathFollow3D.ROTATION_Y
	_camino_ia.add_child(_path_follow_ia)
	_path_follow_ia.progress = fposmod(off + _sentido_ia * 2.0, len_c)
	_retirada_en_carril = true


func _procesar_retirada_realista(delta: float) -> void:
	_vel_actual_ms = move_toward(_vel_actual_ms, velocidad_crucero_ia_ms * 0.85, 2.8 * delta)
	var paso: float = _vel_actual_ms * delta

	if not _retirada_en_carril:
		var diff: Vector3 = _retirada_objetivo_desvio - global_position
		diff.y = 0.0
		if diff.length() > 2.2:
			var dir_n: Vector3 = diff.normalized()
			global_position.x += dir_n.x * paso
			global_position.z += dir_n.z * paso
			var t_rot: Basis = Transform3D().looking_at(dir_n, Vector3.UP).basis
			global_transform.basis = global_transform.basis.slerp(t_rot, clampf(delta * 4.5, 0.0, 1.0))
		else:
			_conectar_retirada_a_carril_mas_cercano()
			if not _retirada_en_carril:
				_retirada_en_carril = true
	elif is_instance_valid(_path_follow_ia) and is_instance_valid(_camino_ia):
		# Ya rebasó al jugador -> seguir limpiamente la curva REAL del carril vehicular
		var len_c: float = _camino_ia.curve.get_baked_length()
		_path_follow_ia.progress = fposmod(_path_follow_ia.progress + _sentido_ia * paso, len_c)
		var p_next: Vector3 = _path_follow_ia.global_position
		global_position.x = lerpf(global_position.x, p_next.x, clampf(delta * 5.0, 0.0, 1.0))
		global_position.z = lerpf(global_position.z, p_next.z, clampf(delta * 5.0, 0.0, 1.0))
		var next_off: float = fposmod(_path_follow_ia.progress + (_sentido_ia * 4.5), len_c)
		var next_pt: Vector3 = _camino_ia.to_global(_camino_ia.curve.sample_baked(next_off))
		var dir: Vector3 = next_pt - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.1:
			var t_rot: Basis = Transform3D().looking_at(dir, Vector3.UP).basis
			global_transform.basis = global_transform.basis.slerp(t_rot, clampf(delta * 5.2, 0.0, 1.0))
	else:
		var forward: Vector3 = -global_transform.basis.z.normalized()
		global_position.x += forward.x * paso
		global_position.z += forward.z * paso

	_dist_retirada += paso
	_ray_timer += delta
	if _ray_timer >= 0.10:
		_ray_timer = 0.0
		_ground_y_objetivo = _obtener_altura_suelo(global_position, _ground_y_objetivo)
	global_position.y = lerpf(global_position.y, _ground_y_objetivo, clampf(delta * 10.0, 0.0, 1.0))
	_animar_fisica_visual_grua(delta)

	if _dist_retirada >= 95.0:
		if is_instance_valid(_path_follow_ia):
			_path_follow_ia.queue_free()
			_path_follow_ia = null
		_activar_luces_estacionarias(false)
		if _cartel_pulse_tween:
			_cartel_pulse_tween.kill()
		visible = false
		_en_servicio = false
		estado_actual = EstadoAuxilio.INACTIVO
		emit_signal("vehiculo_retirado")
		queue_free()

# ═════════════════════════════════════════════════════════════════════════════
# CONSTRUCCIÓN VISUAL DEL PERSONAJE (CÁPSULA 3D + UTILERÍA)
# ═════════════════════════════════════════════════════════════════════════════

func _crear_personaje_mecanico_capsula() -> Node3D:
	var nodo = Node3D.new()
	nodo.name = "PersonajeMecanico"
	
	var mesh_inst = MeshInstance3D.new()
	var cap = CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.65
	mesh_inst.mesh = cap
	var mat_overol = StandardMaterial3D.new()
	mat_overol.albedo_color = Color(0.12, 0.32, 0.68)
	mat_overol.roughness = 0.6
	mesh_inst.material_override = mat_overol
	mesh_inst.position.y = 0.82
	nodo.add_child(mesh_inst)
	
	var mesh_chaleco = MeshInstance3D.new()
	var box_ch = BoxMesh.new()
	box_ch.size = Vector3(0.58, 0.70, 0.58)
	mesh_chaleco.mesh = box_ch
	var mat_chaleco = StandardMaterial3D.new()
	mat_chaleco.albedo_color = Color(1.0, 0.45, 0.05)
	mat_chaleco.roughness = 0.4
	mesh_chaleco.material_override = mat_chaleco
	mesh_chaleco.position.y = 0.88
	nodo.add_child(mesh_chaleco)
	
	var mesh_casco = MeshInstance3D.new()
	var sph = SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.34
	mesh_casco.mesh = sph
	var mat_casco = StandardMaterial3D.new()
	mat_casco.albedo_color = Color(0.96, 0.96, 0.98)
	mat_casco.roughness = 0.3
	mesh_casco.material_override = mat_casco
	mesh_casco.position.y = 1.62
	nodo.add_child(mesh_casco)
	
	prop_herramienta = Node3D.new()
	prop_herramienta.name = "PropHerramienta"
	prop_herramienta.position = Vector3(0.38, 0.50, -0.15)
	nodo.add_child(prop_herramienta)
	
	add_child(nodo)
	return nodo

func _actualizar_prop_mecanico(tipo: int) -> void:
	if not is_instance_valid(prop_herramienta):
		return
	for c in prop_herramienta.get_children():
		c.queue_free()
		
	match tipo:
		TipoServicio.COMBUSTIBLE:
			var mesh_bidon = MeshInstance3D.new()
			var b = BoxMesh.new()
			b.size = Vector3(0.24, 0.36, 0.18)
			mesh_bidon.mesh = b
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.85, 0.15, 0.12)
			mesh_bidon.material_override = mat
			prop_herramienta.add_child(mesh_bidon)
			
			var boquilla = MeshInstance3D.new()
			var cyl = CylinderMesh.new()
			cyl.top_radius = 0.02
			cyl.bottom_radius = 0.03
			cyl.height = 0.16
			boquilla.mesh = cyl
			boquilla.position = Vector3(0.08, 0.22, 0.0)
			boquilla.rotation.z = deg_to_rad(-35)
			prop_herramienta.add_child(boquilla)
			
		TipoServicio.PINCHAZO:
			var caja = MeshInstance3D.new()
			var b = BoxMesh.new()
			b.size = Vector3(0.28, 0.22, 0.38)
			caja.mesh = b
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.15, 0.15, 0.18)
			caja.material_override = mat
			prop_herramienta.add_child(caja)
			
		TipoServicio.AVERIA_MECANICA:
			var caja = MeshInstance3D.new()
			var b = BoxMesh.new()
			b.size = Vector3(0.26, 0.24, 0.42)
			caja.mesh = b
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.90, 0.12, 0.12)
			caja.material_override = mat
			prop_herramienta.add_child(caja)
			
		TipoServicio.DESVOLCAR_RESCATE:
			var control = MeshInstance3D.new()
			var b = BoxMesh.new()
			b.size = Vector3(0.14, 0.22, 0.14)
			control.mesh = b
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.8, 0.05)
			control.material_override = mat
			prop_herramienta.add_child(control)

# ═════════════════════════════════════════════════════════════════════════════
# EFECTOS VISUALES Y SONOROS
# ═════════════════════════════════════════════════════════════════════════════

func _iniciar_pulso_cartel() -> void:
	if not is_instance_valid(cartel_mecanico):
		return
	if _cartel_pulse_tween:
		_cartel_pulse_tween.kill()
		
	_cartel_pulse_tween = create_tween().set_loops()
	_cartel_pulse_tween.tween_property(cartel_mecanico, "modulate", Color(1.0, 0.95, 0.3, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
	_cartel_pulse_tween.tween_property(cartel_mecanico, "modulate", Color(0.95, 0.65, 0.1, 0.85), 0.7).set_trans(Tween.TRANS_SINE)

func _activar_luces_estacionarias(activar: bool) -> void:
	if _hazard_tween:
		_hazard_tween.kill()
		_hazard_tween = null
		
	if not activar:
		for l in luces_estacionarias:
			if is_instance_valid(l) and l.material_override is StandardMaterial3D:
				(l.material_override as StandardMaterial3D).emission_enabled = false
		if is_instance_valid(torreta_ambar) and torreta_ambar.material_override is StandardMaterial3D:
			(torreta_ambar.material_override as StandardMaterial3D).emission_enabled = false
		return
		
	_hazard_tween = create_tween().set_loops()
	_hazard_tween.tween_callback(func():
		_set_hazard_emission(true)
	)
	_hazard_tween.tween_interval(0.38)
	_hazard_tween.tween_callback(func():
		_set_hazard_emission(false)
	)
	_hazard_tween.tween_interval(0.38)

func _set_hazard_emission(encendidas: bool) -> void:
	var col := Color(1.0, 0.68, 0.05, 1.0) if encendidas else Color(0.1, 0.1, 0.1, 1.0)
	for l in luces_estacionarias:
		if is_instance_valid(l) and l.material_override is StandardMaterial3D:
			var mat := l.material_override as StandardMaterial3D
			mat.emission_enabled = encendidas
			mat.emission = col
			mat.emission_energy_multiplier = 4.0 if encendidas else 0.0

	for l in _luces_grua_hazard:
		if is_instance_valid(l) and l.material_override is StandardMaterial3D:
			var mat_h := l.material_override as StandardMaterial3D
			mat_h.emission_enabled = encendidas
			mat_h.emission = col
			mat_h.emission_energy_multiplier = 5.0 if encendidas else 0.0
			l.visible = encendidas

	if is_instance_valid(torreta_ambar) and torreta_ambar.material_override is StandardMaterial3D:
		var mat_t := torreta_ambar.material_override as StandardMaterial3D
		mat_t.emission_enabled = encendidas
		mat_t.emission_energy_multiplier = 5.0 if encendidas else 0.0

func _reproducir_sfx_llegada() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXLlegada"
	var stream = load("res://recursos/sonidos_vehiculo/motor/automovil/claxon 1.mp3")
	if not stream:
		stream = load("res://recursos/efectos/checkpoint.mp3")
	if stream:
		sfx.stream = stream
		sfx.pitch_scale = 1.3
		sfx.unit_size = 15.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())

func _reproducir_sfx_puerta() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXPuerta"
	var stream = load("res://recursos/efectos/golpear_puerta.mp3")
	if stream:
		sfx.stream = stream
		sfx.unit_size = 12.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())

func _reproducir_sfx_gato_y_llave() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXHidraulico"
	var stream = load("res://recursos/sonidos_vehiculo/efectos/Hidraulico.mp3")
	if not stream:
		stream = load("res://recursos/sonidos_vehiculo/efectos/golpe_metal.mp3")
	if stream:
		sfx.stream = stream
		sfx.unit_size = 14.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())

func _reproducir_sfx_combustible() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXCombustible"
	var stream = load("res://recursos/sonidos_vehiculo/efectos/seleccion1.mp3")
	if stream:
		sfx.stream = stream
		sfx.pitch_scale = 0.85
		sfx.unit_size = 10.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())

func _reproducir_sfx_reparacion_motor() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXMotorRepara"
	var stream = load("res://recursos/sonidos_vehiculo/efectos/golpe_metal.mp3")
	if stream:
		sfx.stream = stream
		sfx.pitch_scale = 1.15
		sfx.unit_size = 14.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())

func _reproducir_sfx_winche() -> void:
	var sfx = AudioStreamPlayer3D.new()
	sfx.name = "SFXWinche"
	var stream = load("res://recursos/sonidos_vehiculo/efectos/Hidraulico.mp3")
	if stream:
		sfx.stream = stream
		sfx.pitch_scale = 0.75
		sfx.unit_size = 16.0
		add_child(sfx)
		sfx.play()
		sfx.finished.connect(func(): sfx.queue_free())
