# coche_auto.gd - Chasis independiente para automóviles ligeros
@tool
extends RigidBody3D

# --- Parámetros de Configuración del Chasis ---
@export var config: Resource
@export var activo: bool = false
@export var jugador_cerca: bool = false
@export var jugador_ref: Node3D = null
@export var debug_vehiculo: bool = false

@export_group("Chasis Automóvil")
@export var masa_kg: float = 1550.0
@export var centro_de_masa: Vector3 = Vector3(0.0, -0.48, 0.0)
@export var torque_antiroll: float = 18000.0
@export var amort_antiroll: float = 5000.0

@export_group("Física en el Aire (Saltos)")
@export var gravedad_extra_aire_subida: float = 3.5
@export var gravedad_extra_aire_caida: float = 5.5
@export var torque_cabeceo_aire: float = 700.0

# --- Referencias a Componentes Internos ---
var motor: Node3D = null
var spring_arm: SpringArm3D = null
var camera_manager: Node3D = null
var ui_vehiculo: CanvasLayer = null
var icono_entrada: Node3D = null

@export_group("Icono Entrada Diegético")
## Offset manual para calibrar la posición 3D del botón de entrada (ej: Vector3(0, 0.2, 0))
@export var offset_icono_entrada: Vector3 = Vector3.ZERO

@export_group("Pruebas de Sistemas")
@export var probar_limpiaparabrisas: bool = false:
	set(val):
		probar_limpiaparabrisas = val
		_plumillas_encendidas = val
		if Engine.is_editor_hint():
			set_process(true)
			if not is_instance_valid(_plumilla_izq) and not is_instance_valid(_plumilla_der) and not is_instance_valid(_plumilla_trasera):
				_inicializar_plumillas()
			if not val:
				_plumilla_fase = 0.0
				_aplicar_angulo_plumillas(0.0)
@export_range(10.0, 110.0, 1.0) var barrido_limpiaparabrisas_deg: float = 90.0
@export_range(1.0, 10.0, 0.2) var velocidad_limpiaparabrisas: float = 3.8
@export var probar_capo_abierto: bool = false:
	set(val):
		probar_capo_abierto = val
		_capo_abierto = val
		if Engine.is_editor_hint():
			set_process(true)
			if not is_instance_valid(_nodo_capo):
				_inicializar_compuertas()
@export var probar_baul_abierto: bool = false:
	set(val):
		probar_baul_abierto = val
		_baul_abierto = val
		if Engine.is_editor_hint():
			set_process(true)
			if not is_instance_valid(_nodo_baul):
				_inicializar_compuertas()
@export_range(15.0, 80.0, 1.0) var angulo_capo_deg: float = 48.0
@export_range(15.0, 95.0, 1.0) var angulo_baul_deg: float = 65.0
@export_range(1.0, 12.0, 0.5) var velocidad_compuertas: float = 4.5

# --- Variables de API de Compatibilidad ---
var luces_emergencia: bool = false
var direccional_izquierda: bool = false
var direccional_derecha: bool = false
var angulo_direccion_red: float = 0.0

func es_autoridad_local() -> bool:
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		return true
	if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return true
	return is_multiplayer_authority()
## Estado de ignición propio de este vehículo (se conserva al bajar y volver a subir)
var motor_encendido_vehiculo: bool = true
var luz_stop_node: Node = null
var luz_delantera_node: Node = null
var luz_direccional_node: Node = null
var retrovisores_node: Node = null

var llantas_todas: Array[RayCast3D] = []
var llantas_directrices: Array[RayCast3D] = []
var llantas_motrices: Array[RayCast3D] = []

# --- Variables de Control y Estado ---
var _ruedas_todas: Array[RayCast3D] = []
var _vel_previa: Vector3 = Vector3.ZERO
var _pos_segura_mapa: Vector3 = Vector3.ZERO
const SonidoChoqueScript = preload("res://codigo/entidades/vehiculo/sonido_choque_vehiculo.gd")

var _jugador_cam_node: Camera3D = null
var _jugador_cam_original_parent: Node = null
var _jugador_cam_original_global_transform: Transform3D = Transform3D()
var _sonido_choque: Node3D = null
var _tiempo_en_aire: float = 0.0
var _factor_apoyo_suave: float = 1.0
var salida_offset_vertical: float = 0.5
var salida_offset_lateral: float = 1.6

func _ready() -> void:
	if Engine.is_editor_hint():
		_inicializar_plumillas()
		_inicializar_compuertas()
		set_process(true)
		return
	set_process(false)
	add_to_group("vehiculo")
	collision_mask |= 4 # Colisión física con tráfico IA (capa 3)
	if get_node_or_null("SistemaDanoColision") == null:
		var dano_scr: Script = preload("res://codigo/entidades/vehiculo/SistemaDanoColision.gd")
		var dano_nodo: Node = dano_scr.new()
		dano_nodo.name = "SistemaDanoColision"
		add_child(dano_nodo)
	# Localización de nodos internos y componentes bajo la raíz del chasis
	motor = get_node_or_null("Motor")
	spring_arm = find_child("SpringArm3D", true, false) as SpringArm3D
	camera_manager = find_child("CameraManager", true, false)
	luz_stop_node = find_child("*traseras*", true, false)
	if luz_stop_node == null:
		luz_stop_node = find_child("*Traseras*", true, false)
	if luz_stop_node == null:
		luz_stop_node = find_child("*stop*", true, false)
	if luz_stop_node == null:
		luz_stop_node = find_child("*Stop*", true, false)

	luz_delantera_node = find_child("*delanteras*", true, false)
	if luz_delantera_node == null:
		luz_delantera_node = find_child("*Delanteras*", true, false)

	luz_direccional_node = find_child("*direccionales*", true, false)
	if luz_direccional_node == null:
		luz_direccional_node = find_child("*Direccionales*", true, false)

	retrovisores_node = find_child("*retrovisores*", true, false)
	if retrovisores_node == null:
		retrovisores_node = find_child("*Retrovisores*", true, false)

	# Recolección recursiva de ruedas en el árbol de nodos
	_ruedas_todas.clear()
	_buscar_ruedas_recursivo(self)
	_inicializar_plumillas()
	_inicializar_compuertas()
	_conectar_zonas_compuertas()

	# Configuración de propiedades físicas del RigidBody3D
	mass = masa_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = centro_de_masa
	linear_damp = 0.05
	angular_damp = 1.2
	
	# Desactivación inicial de procesamiento físico
	if not es_autoridad_local():
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
		can_sleep = false
		_alternar_sistemas(false)
		_activar_luces(activo)
		return

	_alternar_sistemas(false)
	_activar_luces(false)
	_conectar_deteccion()
	add_to_group("vehiculo")
	add_to_group("vehiculo_jugador")
	var gv_ini := get_node_or_null("/root/GestorVehiculos")
	if gv_ini and gv_ini.has_method("restaurar_ubicacion_vehiculo"):
		gv_ini.call("restaurar_ubicacion_vehiculo", self)
	freeze = false
	can_sleep = false
	continuous_cd = true
	_sonido_choque = SonidoChoqueScript.new()
	_sonido_choque.name = "SonidoChoqueVehiculo"
	add_child(_sonido_choque)
	_sonido_choque.configurar(self)


func _buscar_ruedas_recursivo(node: Node) -> void:
	# Recorrido recursivo para clasificar las ruedas del vehículo
	for child in node.get_children():
		if child is RayCast3D:
			_ruedas_todas.append(child)
			llantas_todas.append(child)
			if child.get("es_directriz") == true:
				llantas_directrices.append(child)
			else:
				llantas_motrices.append(child)
		_buscar_ruedas_recursivo(child)

func _contar_ruedas_en_suelo() -> int:
	var en_suelo: int = 0
	for rueda in _ruedas_todas:
		if is_instance_valid(rueda) and rueda.is_colliding():
			if "compresion_anterior" in rueda:
				if float(rueda.get("compresion_anterior")) > 0.0:
					en_suelo += 1
			else:
				en_suelo += 1
	return en_suelo

func _aplicar_fisica_aire(delta: float, ruedas_suelo: int) -> void:
	var dot_up_actual: float = global_transform.basis.y.dot(Vector3.UP)
	if ruedas_suelo > 0:
		_tiempo_en_aire = 0.0
		angular_damp = 1.2 if dot_up_actual >= 0.86 else 0.25
		return
	_tiempo_en_aire += delta
	angular_damp = 0.25
	if _tiempo_en_aire <= 0.18:
		return
	var factor_aire: float = clampf((_tiempo_en_aire - 0.18) / 0.25, 0.0, 1.0)
	var g_extra: float = gravedad_extra_aire_caida if linear_velocity.y < 0.0 else gravedad_extra_aire_subida
	apply_central_force(Vector3.DOWN * (mass * g_extra * factor_aire))
	var pitch_frontal: float = (-global_transform.basis.z).dot(Vector3.UP)
	if dot_up_actual > 0.50 and pitch_frontal > -0.12:
		apply_torque(-global_transform.basis.x.normalized() * (torque_cabeceo_aire * factor_aire))

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if probar_limpiaparabrisas or absf(_plumilla_fase) > 0.001:
			if not is_instance_valid(_plumilla_izq) and not is_instance_valid(_plumilla_der) and not is_instance_valid(_plumilla_trasera):
				_inicializar_plumillas()
			_actualizar_plumillas(delta)
		var objetivo_capo: float = 1.0 if (probar_capo_abierto or _capo_abierto) else 0.0
		var objetivo_baul: float = 1.0 if (probar_baul_abierto or _baul_abierto) else 0.0
		if absf(_capo_progreso - objetivo_capo) > 0.0005 or absf(_baul_progreso - objetivo_baul) > 0.0005:
			if not is_instance_valid(_nodo_capo) and not is_instance_valid(_nodo_baul):
				_inicializar_compuertas()
			_actualizar_compuertas(delta)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not es_autoridad_local():
		_activar_luces(activo)
		return
	var gv_seg = get_node_or_null("/root/GestorVehiculos")
	if gv_seg and gv_seg.has_method("asegurar_vehiculo_sobre_mapa"):
		_pos_segura_mapa = gv_seg.asegurar_vehiculo_sobre_mapa(self, _pos_segura_mapa)
	var ruedas_suelo: int = _contar_ruedas_en_suelo()
	_aplicar_fisica_aire(delta, ruedas_suelo)
	if _sonido_choque:
		_sonido_choque.actualizar(delta, ruedas_suelo)
	_actualizar_plumillas(delta)
	_actualizar_compuertas(delta)
	if not activo:
		if ruedas_suelo >= 2 and not get_meta("en_remolque_grua", false) and linear_velocity.length() < 0.45:
			linear_velocity.x = move_toward(linear_velocity.x, 0.0, delta * 8.0)
			linear_velocity.z = move_toward(linear_velocity.z, 0.0, delta * 8.0)
			angular_velocity = angular_velocity.move_toward(Vector3.ZERO, delta * 8.0)
			if linear_velocity.length() < 0.04:
				linear_velocity = Vector3.ZERO
				angular_velocity = Vector3.ZERO
		return

	var iv_sync := _get_iv()
	if iv_sync:
		motor_encendido_vehiculo = (iv_sync.get("motor_encendido") == true)
		var fm_on: bool = iv_sync.get("freno_mano") == true
		var gas_in: float = float(iv_sync.get("acelerar")) if iv_sync.get("acelerar") != null else 0.0
		if fm_on and gas_in < 0.05 and ruedas_suelo >= 2 and not get_meta("en_remolque_grua", false) and linear_velocity.length() < 0.40:
			linear_velocity.x = move_toward(linear_velocity.x, 0.0, delta * 8.0)
			linear_velocity.z = move_toward(linear_velocity.z, 0.0, delta * 8.0)
			angular_velocity = angular_velocity.move_toward(Vector3.ZERO, delta * 8.0)
			if linear_velocity.length() < 0.04:
				linear_velocity = Vector3.ZERO
				angular_velocity = Vector3.ZERO

	# Estabilización anti-vuelco (Antiroll) solo en conducción normal (sin enderezar vehículos volcados)
	var factor_apoyo_obj: float = clampf(float(ruedas_suelo - 1) / 2.0, 0.0, 1.0)
	var factor_apoyo: float = _factor_apoyo_suave
	var local_up = global_transform.basis.y
	var dot_up = local_up.dot(Vector3.UP)
	if factor_apoyo > 0.0 and dot_up > 0.86 and dot_up < 0.998:
		var angulo_roll = acos(clamp(dot_up, -1.0, 1.0))
		var eje_roll = Vector3.UP.cross(local_up).normalized()
		if eje_roll.length_squared() > 0.001:
			var decay = clamp((dot_up - 0.86) / 0.10, 0.0, 1.0) * factor_apoyo
			var torque_muelle = -eje_roll * (torque_antiroll * angulo_roll * decay)
			var omega_roll = angular_velocity.dot(eje_roll)
			var torque_amort = -eje_roll * (amort_antiroll * omega_roll * decay)
			apply_torque(torque_muelle + torque_amort)

	# Control dinámico de distancia de cámara basado en la aceleración del chasis
	if spring_arm and activo:
		var accel: float = (linear_velocity - _vel_previa).length() / maxf(delta, 0.001)
		var intensidad: float = clamp(accel * 0.008, -0.25, 0.25)
		spring_arm.position.z = lerp(spring_arm.position.z, intensidad, clamp(delta * 4.0, 0.0, 1.0))

	_vel_previa = linear_velocity

func subir_jugador(p_jugador: Node3D) -> void:
	# Transición de control al abordar el vehículo
	if activo:
		return
	if is_instance_valid(p_jugador) and p_jugador.has_method("_subir_al_vehiculo") and not bool(p_jugador.get("_conduciendo")):
		if not bool(p_jugador.get("_entrando_vehiculo")):
			p_jugador._subir_al_vehiculo(self)
		return
	activo = true
	jugador_ref = p_jugador
	if is_instance_valid(icono_entrada):
		if icono_entrada.has_method("ocultar"):
			icono_entrada.ocultar()
		icono_entrada.visible = false
	var gv_sub := get_node_or_null("/root/GestorVehiculos")
	if gv_sub and gv_sub.has_method("subir_jugador_a_vehiculo"):
		gv_sub.call("subir_jugador_a_vehiculo", p_jugador, self)
	
	freeze = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	# Creación e inyección de la interfaz gráfica de conducción
	if not ui_vehiculo:
		var ui_scene := load("res://interfaz/hud/conduccion/UIVehiculo.tscn") as PackedScene
		if ui_scene:
			ui_vehiculo = ui_scene.instantiate() as CanvasLayer
			add_child(ui_vehiculo)

	if ui_vehiculo:
		ui_vehiculo.set("vehiculo", self)
		ui_vehiculo.visible = true
		var speed_max_kmh = 180.0
		var rpm_max_val = 6000.0
		ui_vehiculo.set("velocidad_maxima", speed_max_kmh)
		ui_vehiculo.set("rpm_maxima", rpm_max_val)
		
		var dash = ui_vehiculo.find_child("Dashboard", true, false)
		if dash:
			dash.set("vehicle", self)
			dash.set("speedometer_max", speed_max_kmh)
			if dash.has_method("_ensure_rpm_source"):
				dash.call("_ensure_rpm_source")

	# Sincronizar bandera de entrada del conductor con el estado propio del vehículo
	var iv = _get_iv()
	if iv:
		iv.set("conduciendo", true)
		iv.call("set_marcha_enum", iv.get("Marcha").NEUTRO)
		iv.set("freno_mano", false)
		iv.set("motor_encendido", motor_encendido_vehiculo)

	_alternar_sistemas(true)
	_activar_luces(true)

	if ui_vehiculo:
		if ui_vehiculo.has_method("_sincronizar_estado_motor"):
			ui_vehiculo.call("_sincronizar_estado_motor")
		if ui_vehiculo.has_method("_actualizar_color_botones"):
			ui_vehiculo.call("_actualizar_color_botones")
		if ui_vehiculo.has_method("_actualizar_testigos_tablero"):
			ui_vehiculo.call("_actualizar_testigos_tablero")

	# Vinculación de la cámara del jugador al SpringArm del coche
	p_jugador.process_mode = Node.PROCESS_MODE_INHERIT
	var cam_p: Camera3D = p_jugador.find_child("Camera3D", true, false) as Camera3D
	if cam_p:
		cam_p.current = false

	_conectar_senales_ui()
	activar_camara(0)

func bajar_jugador() -> void:
	# Transición de control al abandonar el vehículo
	if not activo:
		return
	activo = false

	# Restablecimiento de los valores de entrada en el singleton
	var iv = _get_iv()
	if iv:
		motor_encendido_vehiculo = (iv.get("motor_encendido") == true)
		iv.set("conduciendo", false)
		iv.set("gas", 0.0)
		iv.set("freno", 0.0)
		iv.set("direccion", 0.0)
		iv.set("freno_mano", true)

	if is_instance_valid(jugador_ref):
		var zona = find_child("ZonaEntrada", true, false) as Area3D
		var posicion_salida: Vector3
		if zona and is_instance_valid(zona):
			posicion_salida = zona.global_position - global_transform.basis.x.normalized() * 0.6
			posicion_salida.y = zona.global_position.y + 0.1
		else:
			posicion_salida = global_position - global_transform.basis.x.normalized() * salida_offset_lateral
			posicion_salida.y = global_position.y + salida_offset_vertical

		var gv_baj := get_node_or_null("/root/GestorVehiculos")
		if gv_baj:
			if gv_baj.has_method("bajar_jugador_de_vehiculo"):
				gv_baj.call("bajar_jugador_de_vehiculo", jugador_ref, self, posicion_salida)
			if gv_baj.has_method("guardar_ubicacion_vehiculo"):
				gv_baj.call("guardar_ubicacion_vehiculo", self)
		jugador_ref = null

	_alternar_sistemas(false)
	_activar_luces(false)

	if camera_manager and camera_manager.has_method("desactivar_camaras"):
		camera_manager.call("desactivar_camaras")
	elif spring_arm:
		var c = spring_arm.find_child("Camera3D", true, false) as Camera3D
		if c: c.current = false

	freeze = false

func activar_camara(cam_id: int) -> void:
	if camera_manager:
		if camera_manager.has_method("_conectar_ui"):
			camera_manager.call("_conectar_ui")
		if camera_manager.has_method("activar_camaras"):
			camera_manager.call("activar_camaras", cam_id)
		elif camera_manager.has_method("seleccionar_camara"):
			camera_manager.call("seleccionar_camara", cam_id, true)
		elif camera_manager.has_method("activar_camara"):
			camera_manager.call("activar_camara", cam_id)
	elif spring_arm:
		var c = spring_arm.find_child("Camera3D", true, false) as Camera3D
		if c: c.make_current()

func _alternar_sistemas(estado: bool) -> void:
	# Encendido o apagado de los procesos de ruedas y motor
	if is_instance_valid(motor):
		motor.set_physics_process(estado)
	for rueda in _ruedas_todas:
		if is_instance_valid(rueda):
			rueda.set_physics_process(true) # Suspensión activa para colisiones y caídas de coche desocupado

func _activar_luces(presente: bool) -> void:
	if is_instance_valid(luz_stop_node) and luz_stop_node.has_method("set_conductor_presente"):
		luz_stop_node.set_conductor_presente(presente)
	if is_instance_valid(luz_delantera_node) and luz_delantera_node.has_method("set_conductor_presente"):
		luz_delantera_node.set_conductor_presente(presente)
	if is_instance_valid(luz_direccional_node) and luz_direccional_node.has_method("set_conductor_presente"):
		luz_direccional_node.set_conductor_presente(presente)
	if is_instance_valid(retrovisores_node) and retrovisores_node.has_method("set_conductor_presente"):
		retrovisores_node.set_conductor_presente(presente)

func _asegurar_icono_entrada(zona: Area3D) -> void:
	if is_instance_valid(icono_entrada):
		return
	icono_entrada = find_child("IconoEntradaVehiculo", true, false)
	if not icono_entrada and zona:
		var icono_script = load("res://codigo/entidades/vehiculo/icono_entrada_vehiculo.gd")
		if icono_script:
			var icono_inst = icono_script.new()
			icono_inst.name = "IconoEntradaVehiculo"
			zona.add_child(icono_inst)
			icono_inst.configurar(self, zona)
			if offset_icono_entrada != Vector3.ZERO:
				icono_inst.offset_posicion = offset_icono_entrada
			icono_inst.escala_icono = 0.45
			icono_entrada = icono_inst

func _conectar_deteccion() -> void:
	var zona: Area3D = find_child("ZonaEntrada", true, false) as Area3D
	if zona:
		if not zona.body_entered.is_connected(_on_body_entered):
			zona.body_entered.connect(_on_body_entered)
		if not zona.body_exited.is_connected(_on_body_exited):
			zona.body_exited.connect(_on_body_exited)
		_asegurar_icono_entrada(zona)

func _on_body_entered(body: Node3D) -> void:
	if not es_autoridad_local():
		return
	if body and body.is_in_group("jugador") and (not multiplayer.has_multiplayer_peer() or body.is_multiplayer_authority()) and not activo:
		jugador_cerca = true
		jugador_ref = body
		if is_instance_valid(icono_entrada) and icono_entrada.has_method("mostrar"):
			icono_entrada.mostrar(body)
		if body.has_method("notificar_vehiculo_cerca"):
			body.notificar_vehiculo_cerca(self)

func _on_body_exited(body: Node3D) -> void:
	if body == jugador_ref and not activo:
		jugador_cerca = false
		jugador_ref = null
		if is_instance_valid(icono_entrada) and icono_entrada.has_method("ocultar"):
			icono_entrada.ocultar()
		if body.has_method("notificar_vehiculo_lejos"):
			body.notificar_vehiculo_lejos(self)

func _conectar_senales_ui() -> void:
	if not is_instance_valid(ui_vehiculo):
		return
	var zona_cam: Node = ui_vehiculo.find_child("ZonaCamara", true, false)
	if not zona_cam:
		return
	if zona_cam.has_method("_buscar_brazo"):
		zona_cam.call("_buscar_brazo")
	if not zona_cam.is_connected("camara_movida", _on_camara_movida):
		zona_cam.connect("camara_movida", _on_camara_movida)

func _on_camara_movida(vector: Vector2) -> void:
	# Enlace de señales táctiles hacia el gestor de cámara
	if camera_manager:
		if camera_manager.has_method("mover_camara"):
			var idx = camera_manager.get("indice_actual")
			camera_manager.call("mover_camara", idx if idx != null else 0, vector)
		elif camera_manager.has_method("_distribuir_entrada_camara"):
			camera_manager.call("_distribuir_entrada_camara", vector)
	elif spring_arm and spring_arm.has_method("rotar_camara"):
		spring_arm.call("rotar_camara", vector)

func _get_iv() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/InputVehiculo")


# ════════════════════════════════════════════════════════════════════
# LIMPIAPARABRISAS (PLUMILLAS DELANTERAS Y TRASERA)
# ════════════════════════════════════════════════════════════════════

var _plumilla_izq: Node3D = null
var _plumilla_der: Node3D = null
var _plumilla_trasera: Node3D = null
var _plumilla_izq_base_quat: Quaternion = Quaternion.IDENTITY
var _plumilla_der_base_quat: Quaternion = Quaternion.IDENTITY
var _plumilla_trasera_base_quat: Quaternion = Quaternion.IDENTITY
var _plumillas_encendidas: bool = false
var _plumilla_fase: float = 0.0


func _inicializar_plumillas() -> void:
	_plumilla_izq = find_child("Limpiaparabrisas_Izq", true, false) as Node3D
	if not _plumilla_izq:
		_plumilla_izq = find_child("Limpiaparabrisas", true, false) as Node3D
	_plumilla_der = find_child("Limpiaparabrisas_Der", true, false) as Node3D
	if not _plumilla_der:
		_plumilla_der = find_child("Limpiaparabrisas_001", true, false) as Node3D
	_plumilla_trasera = find_child("Limpiaparabrisas_Trasero", true, false) as Node3D
	if not _plumilla_trasera:
		_plumilla_trasera = find_child("Limpiaparabrisas_002", true, false) as Node3D

	if _plumilla_izq:
		_plumilla_izq_base_quat = _plumilla_izq.quaternion
	if _plumilla_der:
		_plumilla_der_base_quat = _plumilla_der.quaternion
	if _plumilla_trasera:
		_plumilla_trasera_base_quat = _plumilla_trasera.quaternion


func set_plumillas(estado: bool) -> void:
	_plumillas_encendidas = estado


func _actualizar_plumillas(delta: float) -> void:
	if not is_instance_valid(_plumilla_izq) and not is_instance_valid(_plumilla_der) and not is_instance_valid(_plumilla_trasera):
		return
	var iv := null if Engine.is_editor_hint() else _get_iv()
	var encendidas: bool = probar_limpiaparabrisas or _plumillas_encendidas or (activo and iv != null and iv.get("plumillas") == true)
	if encendidas:
		_plumilla_fase = wrapf(_plumilla_fase + delta * velocidad_limpiaparabrisas, 0.0, TAU)
	else:
		if absf(_plumilla_fase) > 0.01:
			_plumilla_fase = move_toward(_plumilla_fase, 0.0, delta * 5.0)
		else:
			_plumilla_fase = 0.0

	var ang := (0.5 - 0.5 * cos(_plumilla_fase)) * deg_to_rad(barrido_limpiaparabrisas_deg)
	_aplicar_angulo_plumillas(ang)


func _aplicar_angulo_plumillas(ang: float) -> void:
	if is_instance_valid(_plumilla_izq):
		_plumilla_izq.quaternion = _plumilla_izq_base_quat * Quaternion(Vector3.BACK, -ang)
	if is_instance_valid(_plumilla_der):
		_plumilla_der.quaternion = _plumilla_der_base_quat * Quaternion(Vector3.BACK, -ang)
	if is_instance_valid(_plumilla_trasera):
		_plumilla_trasera.quaternion = _plumilla_trasera_base_quat * Quaternion(Vector3.UP, ang)


# ════════════════════════════════════════════════════════════════════
# CAPÓ Y BAÚL (APERTURA Y CIERRE SUAVE)
# ════════════════════════════════════════════════════════════════════

var _nodo_capo: Node3D = null
var _nodo_baul: Node3D = null
var _capo_base_quat: Quaternion = Quaternion.IDENTITY
var _baul_base_quat: Quaternion = Quaternion.IDENTITY
var _capo_abierto: bool = false
var _baul_abierto: bool = false
var _capo_progreso: float = 0.0
var _baul_progreso: float = 0.0


func _inicializar_compuertas() -> void:
	_nodo_capo = find_child("chassis_001", true, false) as Node3D
	if not _nodo_capo:
		_nodo_capo = find_child("chassis.001", true, false) as Node3D
	if not _nodo_capo:
		_nodo_capo = find_child("Capo", true, false) as Node3D

	_nodo_baul = find_child("boot_dummy", true, false) as Node3D
	if not _nodo_baul:
		_nodo_baul = find_child("Puerta_Baul", true, false) as Node3D
	if not _nodo_baul:
		_nodo_baul = find_child("Puerta Trasera capo", true, false) as Node3D
	if not _nodo_baul:
		_nodo_baul = find_child("Baul", true, false) as Node3D

	if _nodo_capo:
		_capo_base_quat = _nodo_capo.quaternion
	if _nodo_baul:
		_baul_base_quat = _nodo_baul.quaternion


func abrir_capo() -> void:
	set_capo_abierto(true)


func cerrar_capo() -> void:
	set_capo_abierto(false)


func alternar_capo() -> void:
	set_capo_abierto(not _capo_abierto)


func set_capo_abierto(estado: bool) -> void:
	_capo_abierto = estado
	_actualizar_etiqueta_compuerta(_zona_capo, _lbl_capo, "CAPO", _capo_abierto)


func abrir_baul() -> void:
	set_baul_abierto(true)


func cerrar_baul() -> void:
	set_baul_abierto(false)


func alternar_baul() -> void:
	set_baul_abierto(not _baul_abierto)


func set_baul_abierto(estado: bool) -> void:
	_baul_abierto = estado
	_actualizar_etiqueta_compuerta(_zona_baul, _lbl_baul, "BAUL", _baul_abierto)


var _zona_capo: Area3D = null
var _zona_baul: Area3D = null
var _zona_motor: Area3D = null
var _lbl_capo: Label3D = null
var _lbl_baul: Label3D = null
var _lbl_motor: Label3D = null
var _dot_capo: Sprite3D = null
var _dot_baul: Sprite3D = null
var _dot_motor: Sprite3D = null
var _jugador_en_capo: bool = false
var _jugador_en_baul: bool = false
var _jugador_en_motor: bool = false
var _tecla_compuerta_prev: bool = false
var _modal_motor_layer: CanvasLayer = null
var _modal_motor_panel: PanelContainer = null
var _lbl_motor_badge: Label = null
var _btn_motor_encender: Button = null
var _ui_motor_cards: Dictionary = {}
var _motor_mouse_previo: int = Input.MOUSE_MODE_VISIBLE
var _motor_mesh_bloque: Node3D = null
var _motor_base_pos: Vector3 = Vector3.ZERO
var _motor_base_rot: Vector3 = Vector3.ZERO
var _motor_vib_tiempo: float = 0.0
var _motor_vel_giro: float = 0.0


func _conectar_zonas_compuertas() -> void:
	_motor_mesh_bloque = find_child("Motor_Mespark", true, false) as Node3D
	if is_instance_valid(_motor_mesh_bloque):
		_motor_base_pos = _motor_mesh_bloque.position
		_motor_base_rot = _motor_mesh_bloque.rotation
	_zona_capo = find_child("ZonaCapo", true, false) as Area3D
	if _zona_capo:
		if not _zona_capo.body_entered.is_connected(_on_zona_capo_entered):
			_zona_capo.body_entered.connect(_on_zona_capo_entered)
		if not _zona_capo.body_exited.is_connected(_on_zona_capo_exited):
			_zona_capo.body_exited.connect(_on_zona_capo_exited)
		var res_capo := _crear_etiqueta_compuerta(_zona_capo, "CAPO", alternar_capo)
		_lbl_capo = res_capo[0] as Label3D
		_dot_capo = res_capo[1] as Sprite3D

	_zona_baul = find_child("ZonaBaul", true, false) as Area3D
	if _zona_baul:
		if not _zona_baul.body_entered.is_connected(_on_zona_baul_entered):
			_zona_baul.body_entered.connect(_on_zona_baul_entered)
		if not _zona_baul.body_exited.is_connected(_on_zona_baul_exited):
			_zona_baul.body_exited.connect(_on_zona_baul_exited)
		var res_baul := _crear_etiqueta_compuerta(_zona_baul, "BAUL", alternar_baul)
		_lbl_baul = res_baul[0] as Label3D
		_dot_baul = res_baul[1] as Sprite3D

	_zona_motor = find_child("ZonaMotor", true, false) as Area3D
	if _zona_motor:
		if not _zona_motor.body_entered.is_connected(_on_zona_motor_entered):
			_zona_motor.body_entered.connect(_on_zona_motor_entered)
		if not _zona_motor.body_exited.is_connected(_on_zona_motor_exited):
			_zona_motor.body_exited.connect(_on_zona_motor_exited)
		var res_motor := _crear_etiqueta_compuerta(_zona_motor, "MOTOR", _abrir_panel_motor, "VER MOTOR")
		_lbl_motor = res_motor[0] as Label3D
		_dot_motor = res_motor[1] as Sprite3D


func _generar_textura_punto_compuerta() -> ImageTexture:
	var tam: int = 128
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var centro := Vector2((tam - 1) * 0.5, (tam - 1) * 0.5)
	for y in range(tam):
		for x in range(tam):
			var d := Vector2(x, y).distance_to(centro)
			if d <= 54.0:
				if d >= 42.0:
					img.set_pixel(x, y, Color(0.88, 0.68, 0.28, 0.95))
				else:
					img.set_pixel(x, y, Color(0.06, 0.07, 0.09, 0.88))
	return ImageTexture.create_from_image(img)


func _crear_etiqueta_compuerta(zona: Area3D, titulo: String, callback: Callable, texto_inicial: String = "") -> Array:
	var dot := Sprite3D.new()
	dot.name = "Punto" + titulo
	dot.texture = _generar_textura_punto_compuerta()
	dot.position = Vector3(0.0, 0.02, 0.0)
	dot.pixel_size = 0.0014
	dot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dot.no_depth_test = true
	dot.visible = false
	zona.add_child(dot)

	var lbl := Label3D.new()
	lbl.name = "Prompt" + titulo
	lbl.text = texto_inicial if not texto_inicial.is_empty() else ("ABRIR " + titulo)
	lbl.position = Vector3(0.0, 0.17, 0.0)
	lbl.pixel_size = 0.0014
	lbl.font_size = 40
	lbl.outline_size = 9
	lbl.modulate = Color(0.88, 0.68, 0.28, 0.95)
	lbl.outline_modulate = Color(0.06, 0.07, 0.08, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.visible = false
	var f_path := "res://recursos/fonts/Moderniz.otf"
	if ResourceLoader.exists(f_path):
		lbl.font = load(f_path)
	zona.add_child(lbl)

	var punto_script := load("res://codigo/entidades/vehiculo/punto_compuerta_vehiculo.gd")
	if punto_script:
		var click_area := punto_script.new() as Area3D
		click_area.name = "Click" + titulo
		click_area.position = dot.position
		click_area.set("callback", callback)
		click_area.set("nodo_punto", dot)
		click_area.set("nodo_texto", lbl)
		click_area.set("vehiculo", self)
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.45
		col.shape = sph
		click_area.add_child(col)
		zona.add_child(click_area)
	return [lbl, dot]


func _es_jugador_local(body: Node) -> bool:
	return body != null and body.is_in_group("jugador") and (not multiplayer.has_multiplayer_peer() or body.is_multiplayer_authority())


func _on_zona_capo_entered(body: Node3D) -> void:
	if _es_jugador_local(body) and not activo:
		_jugador_en_capo = true
		_actualizar_etiqueta_compuerta(_zona_capo, _lbl_capo, "CAPO", _capo_abierto)


func _on_zona_capo_exited(body: Node3D) -> void:
	if _es_jugador_local(body):
		_jugador_en_capo = false
		if is_instance_valid(_lbl_capo):
			_lbl_capo.visible = false
		if is_instance_valid(_dot_capo):
			_dot_capo.visible = false


func _on_zona_baul_entered(body: Node3D) -> void:
	if _es_jugador_local(body) and not activo:
		_jugador_en_baul = true
		_actualizar_etiqueta_compuerta(_zona_baul, _lbl_baul, "BAUL", _baul_abierto)


func _on_zona_baul_exited(body: Node3D) -> void:
	if _es_jugador_local(body):
		_jugador_en_baul = false
		if is_instance_valid(_lbl_baul):
			_lbl_baul.visible = false
		if is_instance_valid(_dot_baul):
			_dot_baul.visible = false


func _on_zona_motor_entered(body: Node3D) -> void:
	if _es_jugador_local(body) and not activo:
		_jugador_en_motor = true
		_actualizar_punto_motor()


func _on_zona_motor_exited(body: Node3D) -> void:
	if _es_jugador_local(body):
		_jugador_en_motor = false
		_actualizar_punto_motor()
		_cerrar_panel_motor()


func _actualizar_punto_motor() -> void:
	var capo_abierto_actual: bool = (_capo_abierto or probar_capo_abierto or not is_instance_valid(_nodo_capo))
	var mostrar: bool = (_jugador_en_motor and not activo and capo_abierto_actual)
	if is_instance_valid(_lbl_motor):
		_lbl_motor.visible = mostrar
	if is_instance_valid(_dot_motor):
		_dot_motor.visible = mostrar


func _actualizar_etiqueta_compuerta(_zona: Area3D, lbl: Label3D, titulo: String, abierto: bool) -> void:
	var cerca: bool = (_jugador_en_capo if titulo == "CAPO" else _jugador_en_baul)
	var mostrar: bool = (cerca and not activo)
	if is_instance_valid(lbl):
		lbl.visible = mostrar
		lbl.text = ("CERRAR " if abierto else "ABRIR ") + titulo
	var dot: Sprite3D = (_dot_capo if titulo == "CAPO" else _dot_baul)
	if is_instance_valid(dot):
		dot.visible = mostrar


func _actualizar_compuertas(delta: float) -> void:
	if not Engine.is_editor_hint() and not activo and (_jugador_en_capo or _jugador_en_baul):
		var g_down := Input.is_physical_key_pressed(KEY_G)
		if g_down and not _tecla_compuerta_prev:
			if _jugador_en_capo:
				alternar_capo()
			elif _jugador_en_baul:
				alternar_baul()
		_tecla_compuerta_prev = g_down
	else:
		_tecla_compuerta_prev = false

	if is_instance_valid(_lbl_capo) and (_lbl_capo.visible != (_jugador_en_capo and not activo)):
		_actualizar_etiqueta_compuerta(_zona_capo, _lbl_capo, "CAPO", _capo_abierto)
	if is_instance_valid(_lbl_baul) and (_lbl_baul.visible != (_jugador_en_baul and not activo)):
		_actualizar_etiqueta_compuerta(_zona_baul, _lbl_baul, "BAUL", _baul_abierto)
	_actualizar_punto_motor()
	_actualizar_animacion_motor(delta)
	if not _capo_abierto and is_instance_valid(_nodo_capo) and is_instance_valid(_modal_motor_layer) and _modal_motor_layer.visible:
		_cerrar_panel_motor()
	_actualizar_datos_panel_motor()

	var objetivo_capo: float = 1.0 if (probar_capo_abierto or _capo_abierto) else 0.0
	var objetivo_baul: float = 1.0 if (probar_baul_abierto or _baul_abierto) else 0.0

	_capo_progreso = move_toward(_capo_progreso, objetivo_capo, delta * velocidad_compuertas)
	_baul_progreso = move_toward(_baul_progreso, objetivo_baul, delta * velocidad_compuertas)

	var t_capo := _capo_progreso * _capo_progreso * (3.0 - 2.0 * _capo_progreso)
	var t_baul := _baul_progreso * _baul_progreso * (3.0 - 2.0 * _baul_progreso)

	if is_instance_valid(_nodo_capo):
		_nodo_capo.quaternion = _capo_base_quat * Quaternion(Vector3.RIGHT, deg_to_rad(angulo_capo_deg) * t_capo)
	if is_instance_valid(_nodo_baul):
		_nodo_baul.quaternion = _baul_base_quat * Quaternion(Vector3.RIGHT, -deg_to_rad(angulo_baul_deg) * t_baul)


func _actualizar_animacion_motor(delta: float) -> void:
	if not is_instance_valid(_motor_mesh_bloque):
		return
	var iv := _get_iv()
	var tiene_comb: bool = (not is_instance_valid(motor)) or (motor.get("nivel_combustible_l") == null) or (float(motor.get("nivel_combustible_l")) > 0.0)
	var encendido_ref: bool = (iv != null and iv.get("motor_encendido") == true) if activo else motor_encendido_vehiculo
	var encendido: bool = (encendido_ref and tiene_comb)

	var rpm_obj: float = 0.0
	if encendido:
		if is_instance_valid(motor) and motor.get("rpm_motor") != null and activo:
			rpm_obj = maxf(800.0, float(motor.get("rpm_motor")))
		else:
			rpm_obj = 800.0

	var vel_obj: float = (rpm_obj / 800.0) * 16.0 if encendido else 0.0
	_motor_vel_giro = move_toward(_motor_vel_giro, vel_obj, delta * (28.0 if encendido else 12.0))

	if _motor_vel_giro > 0.01:
		_motor_vib_tiempo += delta * lerpf(32.0, 68.0, clampf((rpm_obj - 800.0) / 5400.0, 0.0, 1.0))
		var amp_factor: float = clampf(_motor_vel_giro / 16.0, 0.0, 1.4)
		var sacudida_z: float = sin(_motor_vib_tiempo) * 0.0055 * amp_factor + sin(_motor_vib_tiempo * 2.3) * 0.002 * amp_factor
		var sacudida_y: float = cos(_motor_vib_tiempo * 1.7) * 0.0016 * amp_factor
		_motor_mesh_bloque.rotation = _motor_base_rot + Vector3(0.0, 0.0, sacudida_z)
		_motor_mesh_bloque.position = _motor_base_pos + Vector3(0.0, sacudida_y, 0.0)
	else:
		_motor_mesh_bloque.rotation = _motor_mesh_bloque.rotation.lerp(_motor_base_rot, clampf(delta * 10.0, 0.0, 1.0))
		_motor_mesh_bloque.position = _motor_mesh_bloque.position.lerp(_motor_base_pos, clampf(delta * 10.0, 0.0, 1.0))


func _abrir_panel_motor() -> void:
	if Engine.is_editor_hint() or not _capo_abierto:
		return
	if not is_instance_valid(_modal_motor_layer):
		_construir_panel_motor()
	_motor_mouse_previo = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_modal_motor_layer.visible = true
	_actualizar_datos_panel_motor()
	if is_instance_valid(_modal_motor_panel):
		_modal_motor_panel.scale = Vector2(0.92, 0.92)
		_modal_motor_panel.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_modal_motor_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_modal_motor_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _cerrar_panel_motor() -> void:
	if not is_instance_valid(_modal_motor_layer) or not _modal_motor_layer.visible:
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_modal_motor_panel, "scale", Vector2(0.92, 0.92), 0.18)
	tw.tween_property(_modal_motor_panel, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(_modal_motor_layer):
			_modal_motor_layer.visible = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = _motor_mouse_previo
	)


func _construir_panel_motor() -> void:
	if is_instance_valid(_modal_motor_layer):
		return
	_modal_motor_layer = CanvasLayer.new()
	_modal_motor_layer.name = "CanvasEstadoMotor"
	_modal_motor_layer.layer = 140
	_modal_motor_layer.visible = false
	add_child(_modal_motor_layer)

	var overlay := ColorRect.new()
	overlay.name = "OverlayFondo"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.04, 0.55)
	_modal_motor_layer.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_motor_layer.add_child(center)

	_modal_motor_panel = PanelContainer.new()
	_modal_motor_panel.name = "PanelEstadoMotor"
	var vp_size := get_viewport().get_visible_rect().size
	var pw := minf(1140.0, maxf(760.0, vp_size.x - 80.0))
	var ph := minf(700.0, maxf(520.0, vp_size.y - 60.0))
	_modal_motor_panel.custom_minimum_size = Vector2(pw, ph)
	_modal_motor_panel.pivot_offset = Vector2(pw * 0.5, ph * 0.5)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 10
	_modal_motor_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_modal_motor_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_modal_motor_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	margin.add_child(vbox)

	var font_p: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	# Cabecera
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	vbox.add_child(header)

	var titulo := Label.new()
	titulo.text = "ESTADO DEL MOTOR - MESPARK 1.2L"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font_p: titulo.add_theme_font_override("font", font_p)
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	header.add_child(titulo)

	_lbl_motor_badge = Label.new()
	_lbl_motor_badge.text = "APAGADO"
	_lbl_motor_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font_p: _lbl_motor_badge.add_theme_font_override("font", font_p)
	_lbl_motor_badge.add_theme_font_size_override("font_size", 22)
	_lbl_motor_badge.add_theme_color_override("font_color", Color(0.78, 0.28, 0.26, 0.95))
	header.add_child(_lbl_motor_badge)

	_btn_motor_encender = Button.new()
	_btn_motor_encender.text = "ENCENDER"
	_btn_motor_encender.custom_minimum_size = Vector2(190, 62)
	_btn_motor_encender.focus_mode = Control.FOCUS_NONE
	if font_p: _btn_motor_encender.add_theme_font_override("font", font_p)
	_btn_motor_encender.add_theme_font_size_override("font_size", 22)
	var sb_amber := StyleBoxFlat.new()
	sb_amber.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	sb_amber.border_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_amber.set_border_width_all(1)
	sb_amber.set_corner_radius_all(10)
	sb_amber.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb_amber.shadow_size = 4
	var sb_amber_h := sb_amber.duplicate() as StyleBoxFlat
	sb_amber_h.bg_color = Color(0.16, 0.14, 0.10, 0.95)
	_btn_motor_encender.add_theme_stylebox_override("normal", sb_amber)
	_btn_motor_encender.add_theme_stylebox_override("hover", sb_amber_h)
	_btn_motor_encender.add_theme_stylebox_override("pressed", sb_amber)
	_btn_motor_encender.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	_btn_motor_encender.pressed.connect(func() -> void:
		motor_encendido_vehiculo = not motor_encendido_vehiculo
		var iv := _get_iv()
		if iv:
			iv.set("motor_encendido", motor_encendido_vehiculo)
		_actualizar_datos_panel_motor()
	)
	header.add_child(_btn_motor_encender)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(170, 62)
	btn_cerrar.focus_mode = Control.FOCUS_NONE
	if font_p: btn_cerrar.add_theme_font_override("font", font_p)
	btn_cerrar.add_theme_font_size_override("font_size", 24)
	var sb_cerrar := StyleBoxFlat.new()
	sb_cerrar.bg_color = Color(0.78, 0.28, 0.26, 0.92)
	sb_cerrar.set_corner_radius_all(10)
	sb_cerrar.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb_cerrar.shadow_size = 4
	var sb_cerrar_h := sb_cerrar.duplicate() as StyleBoxFlat
	sb_cerrar_h.bg_color = Color(0.88, 0.34, 0.32, 1.0)
	btn_cerrar.add_theme_stylebox_override("normal", sb_cerrar)
	btn_cerrar.add_theme_stylebox_override("hover", sb_cerrar_h)
	btn_cerrar.add_theme_stylebox_override("pressed", sb_cerrar)
	btn_cerrar.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	btn_cerrar.pressed.connect(_cerrar_panel_motor)
	header.add_child(btn_cerrar)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	vbox.add_child(grid)

	var defs := [
		{"id": "bateria", "titulo": "BATERIA 12V"},
		{"id": "aceite", "titulo": "ACEITE DE MOTOR"},
		{"id": "refrigerante", "titulo": "REFRIGERANTE"},
		{"id": "agua", "titulo": "AGUA AUXILIAR"},
		{"id": "combustible", "titulo": "COMBUSTIBLE"},
		{"id": "mecanico", "titulo": "ESTADO MECANICO"},
	]
	_ui_motor_cards.clear()
	for d in defs:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb_card := StyleBoxFlat.new()
		sb_card.bg_color = Color(0.09, 0.10, 0.12, 0.90)
		sb_card.border_color = Color(0.78, 0.81, 0.85, 0.20)
		sb_card.set_border_width_all(1)
		sb_card.set_corner_radius_all(10)
		card.add_theme_stylebox_override("panel", sb_card)
		grid.add_child(card)

		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 20)
		cm.add_theme_constant_override("margin_right", 20)
		cm.add_theme_constant_override("margin_top", 18)
		cm.add_theme_constant_override("margin_bottom", 18)
		card.add_child(cm)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		cm.add_child(cv)

		var lbl_t := Label.new()
		lbl_t.text = str(d["titulo"])
		if font_p: lbl_t.add_theme_font_override("font", font_p)
		lbl_t.add_theme_font_size_override("font_size", 20)
		lbl_t.add_theme_color_override("font_color", Color(0.78, 0.81, 0.85, 0.90))
		cv.add_child(lbl_t)

		var lbl_v := Label.new()
		lbl_v.text = "--"
		if font_p: lbl_v.add_theme_font_override("font", font_p)
		lbl_v.add_theme_font_size_override("font_size", 32)
		lbl_v.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
		cv.add_child(lbl_v)

		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = 100.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 16)
		var sb_bg := StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.04, 0.05, 0.06, 0.9)
		sb_bg.set_corner_radius_all(6)
		var sb_fill := StyleBoxFlat.new()
		sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
		sb_fill.set_corner_radius_all(6)
		pb.add_theme_stylebox_override("background", sb_bg)
		pb.add_theme_stylebox_override("fill", sb_fill)
		cv.add_child(pb)

		var lbl_sub := Label.new()
		lbl_sub.text = ""
		lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_sub.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if font_p: lbl_sub.add_theme_font_override("font", font_p)
		lbl_sub.add_theme_font_size_override("font_size", 24)
		lbl_sub.add_theme_color_override("font_color", Color(0.84, 0.87, 0.91, 0.96))
		cv.add_child(lbl_sub)

		_ui_motor_cards[str(d["id"])] = {
			"valor": lbl_v,
			"barra": pb,
			"fill": sb_fill,
			"detalle": lbl_sub,
		}


func _actualizar_tarjeta_motor(id: String, valor_txt: String, pct: float, detalle: String) -> void:
	if not _ui_motor_cards.has(id):
		return
	var c: Dictionary = _ui_motor_cards[id]
	var lbl_v := c["valor"] as Label
	var pb := c["barra"] as ProgressBar
	var sb_fill := c["fill"] as StyleBoxFlat
	var lbl_d := c["detalle"] as Label
	lbl_v.text = valor_txt
	pb.value = clampf(pct, 0.0, 100.0)
	lbl_d.text = detalle
	var col_estado := Color(0.28, 0.82, 0.52, 0.95) if pct >= 60.0 else (Color(0.88, 0.68, 0.28, 0.95) if pct >= 30.0 else Color(0.78, 0.28, 0.26, 0.95))
	sb_fill.bg_color = col_estado
	lbl_v.add_theme_color_override("font_color", col_estado)


func _actualizar_datos_panel_motor() -> void:
	if not is_instance_valid(_modal_motor_layer) or not _modal_motor_layer.visible or _ui_motor_cards.is_empty():
		return
	var st: Dictionary = {}
	if is_instance_valid(motor) and motor.has_method("obtener_estado_motor"):
		st = motor.call("obtener_estado_motor")
	else:
		var enc_fb: bool = motor_encendido_vehiculo
		st = {
			"encendido": enc_fb, "rpm": 800.0 if enc_fb else 0.0,
			"bateria_pct": 96.0, "bateria_v": 14.2 if enc_fb else 12.6,
			"aceite_pct": 94.0, "aceite_psi": 38.0 if enc_fb else 0.0,
			"agua_pct": 95.0, "refrigerante_pct": 96.0, "temperatura_c": 88.0 if enc_fb else 34.0,
			"combustible_l": 42.0, "combustible_max_l": 42.0,
			"estado_mecanico_pct": 98.0, "danado": false, "falla": "",
		}

	var encendido: bool = bool(st.get("encendido", false))
	if is_instance_valid(_lbl_motor_badge):
		_lbl_motor_badge.text = "ENCENDIDO  %d RPM" % int(round(float(st.get("rpm", 0.0)))) if encendido else "APAGADO"
		_lbl_motor_badge.add_theme_color_override("font_color", Color(0.28, 0.82, 0.52, 0.95) if encendido else Color(0.78, 0.28, 0.26, 0.95))
	if is_instance_valid(_btn_motor_encender):
		_btn_motor_encender.text = "APAGAR" if encendido else "ENCENDER"

	var bat_pct := float(st.get("bateria_pct", 96.0))
	var bat_v := float(st.get("bateria_v", 12.6))
	_actualizar_tarjeta_motor("bateria", "%.1f V" % bat_v, bat_pct, "Carga: %d%% - %s" % [int(round(bat_pct)), "Alternador cargando" if encendido else "En reposo"])

	var ac_pct := float(st.get("aceite_pct", 94.0))
	var ac_psi := float(st.get("aceite_psi", 0.0))
	_actualizar_tarjeta_motor("aceite", "%d%%" % int(round(ac_pct)), ac_pct, "Presion: %d PSI - %s" % [int(round(ac_psi)), "Normal" if ac_pct >= 50.0 else "Nivel bajo"])

	var ref_pct := float(st.get("refrigerante_pct", 96.0))
	var temp_c := float(st.get("temperatura_c", 88.0))
	_actualizar_tarjeta_motor("refrigerante", "%d%%" % int(round(ref_pct)), ref_pct, "Temp. motor: %d C - %s" % [int(round(temp_c)), "Sobrecalentamiento" if temp_c > 103.0 else "Temperatura optima"])

	var agua_pct := float(st.get("agua_pct", 95.0))
	_actualizar_tarjeta_motor("agua", "%d%%" % int(round(agua_pct)), agua_pct, "Deposito limpio - Nivel operativo")

	var comb_l := float(st.get("combustible_l", 42.0))
	var comb_max := maxf(1.0, float(st.get("combustible_max_l", 42.0)))
	var comb_pct := (comb_l / comb_max) * 100.0
	_actualizar_tarjeta_motor("combustible", "%d L" % int(round(comb_l)), comb_pct, "Capacidad: %d L (%d%%)" % [int(round(comb_max)), int(round(comb_pct))])

	var mec_pct := float(st.get("estado_mecanico_pct", 98.0))
	var danado: bool = bool(st.get("danado", false))
	_actualizar_tarjeta_motor("mecanico", "%d%%" % int(round(mec_pct)), mec_pct, "Falla detectada: %s" % str(st.get("falla", "Mecanica")) if danado else ("Motor y correas girando" if encendido else "Correas y bloque en buen estado"))
