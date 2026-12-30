# coche_pesado.gd - Chasis independiente para vehículos pesados y tractocamiones
extends RigidBody3D

# --- Parámetros de Configuración del Chasis ---
@export var config: Resource
@export var activo: bool = false
@export var jugador_cerca: bool = false
@export var jugador_ref: Node3D = null

@export_group("Chasis Pesado")
@export var masa_pesado_kg: float = 8500.0
@export var centro_de_masa_pesado: Vector3 = Vector3(0.0, -0.20, -0.80) # Centro de masa bajo y equilibrado sobre los ejes
@export var torque_antiroll: float = 140000.0 # Firme y progresivo para mantener el camión plantado
@export var amort_antiroll: float = 18000.0
## Ángulo máximo de inclinación (roll) en curva para efecto estético de suspensión pesada
@export var angulo_max_ladeo_curva: float = 9.0

@export_group("Física en el Aire (Saltos)")
@export var gravedad_extra_aire_subida: float = 4.5
@export var gravedad_extra_aire_caida: float = 6.5
@export var torque_cabeceo_aire_pesado: float = 8000.0

@export_group("Torsión de Chasis Lateral (Torque Twist)")
## Habilita la inclinación lateral del chasis al acelerar con carga pesada.
@export var habilitar_torque_twist: bool = true
## Intensidad de la inclinación lateral (roll) del chasis.
@export var intensidad_torsion_roll: float = 12000.0
## Desvío lateral leve en el frontal al hacer fuerza.
@export var intensidad_desvio_frontal: float = 3000.0

@export_group("Levantamiento Frontal Carga Pesada (Wheelie)")
## Habilita el levantamiento dinámico de la trompa al arrancar bajo sobrecarga extrema.
@export var habilitar_levantamiento_carga: bool = false
## Masa mínima de remolque/carga en kg para activar el despegue de ruedas delanteras.
## Con 38,000 kg los remolques pesados (40t a 50t) activan el despegue inicial con fuerza moderada.
@export var peso_umbral_levantamiento_kg: float = 38000.0
## Masa de remolque/carga en kg donde el despegue alcanza su plenitud (ej. 48,000 kg).
@export var peso_pleno_levantamiento_kg: float = 48000.0
## Fuerza vertical aplicada en el parachoques delantero (calibrada a 6,000 N para evitar catapultas).
@export var fuerza_elevacion_frontal: float = 6000.0
## Par de cabeceo (Pitch-up calibrado a 8,000 Nm para evitar despegues descontrolados).
@export var torque_levantamiento_frontal: float = 8000.0
## Velocidad máxima en km/h hasta la que se aplica el esfuerzo inicial de arranque antes de asentarse por inercia y gravedad.
@export var velocidad_fin_levantamiento_kmh: float = 3.5
## Ángulo máximo de inclinación hacia arriba (en radianes, ~5 grados) para mantener estabilidad y realismo visual.
@export var max_angulo_levantamiento_rad: float = 0.088

var _torsion_par_suave: float = 0.0
var _levantamiento_trompa_suave: float = 0.0
var _vel_forward_previa: float = 0.0
var _cabeceo_suave: float = 0.0
var _ladeo_suave: float = 0.0

@export_group("Icono Entrada Diegético")
## Offset manual para calibrar la posición 3D del botón de entrada (ej: Vector3(0, 0.2, 0))
@export var offset_icono_entrada: Vector3 = Vector3.ZERO

# --- Referencias a Componentes Internos ---
var motor: Node3D = null
var spring_arm: SpringArm3D = null
var camera_manager: Node3D = null
var ui_vehiculo: CanvasLayer = null
var icono_entrada: Node3D = null
var enganche_nodo: Node3D = null # Para trailer / quinta rueda

# --- Variables de API de Compatibilidad ---
var luces_emergencia: bool = false
var direccional_izquierda: bool = false
var direccional_derecha: bool = false
var angulo_direccion_red: float = 0.0
var bloqueo_diferencial: bool = false
## Estado de ignición propio de este vehículo (se conserva al bajar y volver a subir)
var motor_encendido_vehiculo: bool = true
const SonidoChoqueScript = preload("res://codigo/entidades/vehiculo/sonido_choque_vehiculo.gd")

var _iv_cache: Node = null
var _gv_cache: Node = null
var _sonido_choque: Node3D = null
var _tiempo_en_aire: float = 0.0
var _factor_apoyo_suave: float = 1.0
var _peso_remolque_cache: float = 0.0
var _peso_remolque_timer: float = 0.0
var _capo_rot_prev_x: float = NAN
var _jugador_cache: Node3D = null
var _mangueras_timer: float = 0.0
var _mangueras_trailer_cache_id: int = 0
var _mangueras_punto_rem_cache: Node3D = null
var _mangueras_eng_rem_cache: Node3D = null
var _mangueras_prev_fin_local: Vector3 = Vector3(1e9, 1e9, 1e9)

func es_autoridad_local() -> bool:
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		return true
	if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return true
	return is_multiplayer_authority()
var luz_stop_node: Node = null
var luz_delantera_node: Node = null
var luz_direccional_node: Node = null

var llantas_todas: Array[RayCast3D] = []
var llantas_directrices: Array[RayCast3D] = []
var llantas_motrices: Array[RayCast3D] = []

# --- Variables de Control y Estado ---
var _ruedas_todas: Array[RayCast3D] = []
var _vel_previa: Vector3 = Vector3.ZERO
var _pos_segura_mapa: Vector3 = Vector3.ZERO
var salida_offset_vertical: float = 1.0
var salida_offset_lateral: float = 2.2 # Más ancho debido al cabezote

func _ready() -> void:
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
	if luz_stop_node == null:
		luz_stop_node = get_node_or_null("Luces/LuzStop")

	luz_delantera_node = find_child("*delanteras*", true, false)
	if luz_delantera_node == null:
		luz_delantera_node = find_child("*Delanteras*", true, false)
	if luz_delantera_node == null:
		luz_delantera_node = find_child("*Faros*", true, false)
	if luz_delantera_node == null:
		luz_delantera_node = find_child("*faros*", true, false)

	luz_direccional_node = find_child("*direccionales*", true, false)
	if luz_direccional_node == null:
		luz_direccional_node = find_child("*Direccionales*", true, false)

	enganche_nodo = find_child("Enganche", true, false)
	if not enganche_nodo:
		enganche_nodo = find_child("QuintaRueda", true, false)

	# Recolección recursiva de ruedas en el árbol de nodos
	_ruedas_todas.clear()
	_buscar_ruedas_recursivo(self)

	# Configuración de propiedades físicas del RigidBody3D
	mass = masa_pesado_kg
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = centro_de_masa_pesado
	inertia = Vector3(42000.0, 56000.0, 62000.0) # Inercia rotacional equilibrada para tractocamión pesado (kg*m^2)
	linear_damp = 0.04
	angular_damp = 0.20
	
	# Desactivación inicial de procesamiento físico y desactivación de congelamiento de físicas
	if not es_autoridad_local():
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
		can_sleep = false
		_alternar_sistemas(false)
		_activar_luces(activo)
		return

	freeze = false
	can_sleep = false
	continuous_cd = true
	add_to_group("vehiculo_jugador")
	var gv_ini = _get_gv()
	if gv_ini and gv_ini.has_method("restaurar_ubicacion_vehiculo"):
		gv_ini.call("restaurar_ubicacion_vehiculo", self)
	_alternar_sistemas(false)
	_activar_luces(activo)
	_conectar_deteccion()
	_sonido_choque = SonidoChoqueScript.new()
	_sonido_choque.name = "SonidoChoqueVehiculo"
	add_child(_sonido_choque)
	_sonido_choque.configurar(self)
	_inicializar_plumillas()
	_inicializar_capo()
	_inicializar_motor_animacion()
	_inicializar_punto_motor()
	_inicializar_mangueras()

func _buscar_ruedas_recursivo(node: Node) -> void:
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
	if ruedas_suelo > 0:
		_tiempo_en_aire = 0.0
		return
	_tiempo_en_aire += delta
	# Histéresis de 0.18s para evitar activación intermitente durante micro-rebotes al aterrizar
	if _tiempo_en_aire <= 0.18:
		return
	var factor_aire: float = clampf((_tiempo_en_aire - 0.18) / 0.25, 0.0, 1.0)
	var g_extra: float = gravedad_extra_aire_caida if linear_velocity.y < 0.0 else gravedad_extra_aire_subida
	apply_central_force(Vector3.DOWN * (mass * g_extra * factor_aire))
	var dot_up: float = global_transform.basis.y.dot(Vector3.UP)
	var pitch_frontal: float = (-global_transform.basis.z).dot(Vector3.UP)
	if dot_up > 0.50 and pitch_frontal > -0.12:
		apply_torque(-global_transform.basis.x.normalized() * (torque_cabeceo_aire_pesado * factor_aire))

func _physics_process(delta: float) -> void:
	_peso_remolque_timer -= delta
	if _peso_remolque_timer <= 0.0:
		_peso_remolque_timer = 0.25
		_peso_remolque_cache = _calcular_peso_remolque_real()
	_sincronizar_colision_capo()
	_actualizar_plumillas(delta)
	_actualizar_punto_capo()
	_actualizar_punto_motor()
	_actualizar_punto_mangueras()
	_actualizar_malla_mangueras(delta)
	if not es_autoridad_local():
		_activar_luces(activo)
		return

	# Failsafe anti-abismo / anti-traspaso bajo vías sobre suelo estático real
	var gv_seg = _get_gv()
	if gv_seg and gv_seg.has_method("asegurar_vehiculo_sobre_mapa"):
		_pos_segura_mapa = gv_seg.asegurar_vehiculo_sobre_mapa(self, _pos_segura_mapa)
	elif global_position.y < -12.0:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_position.y = 2.0

	var ruedas_suelo: int = _contar_ruedas_en_suelo()
	_aplicar_fisica_aire(delta, ruedas_suelo)
	if _sonido_choque:
		_sonido_choque.actualizar(delta, ruedas_suelo)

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
	
	# Estabilización anti-vuelco adaptada a tractocamiones pesados (solo en conducción normal, sin enderezar volcados)
	var factor_apoyo_obj: float = clampf(float(ruedas_suelo - 1) / 2.0, 0.0, 1.0)
	_factor_apoyo_suave = lerpf(_factor_apoyo_suave, factor_apoyo_obj, clampf(delta * 10.0, 0.0, 1.0))
	var factor_apoyo: float = _factor_apoyo_suave
	var local_up = global_transform.basis.y
	var dot_up = local_up.dot(Vector3.UP)
	
	# Dinámica en curva y balanceo visual estético
	var car_basis = global_transform.basis.orthonormalized()
	var vel_local = car_basis.inverse() * linear_velocity
	var vel_forward = -vel_local.z
	var velocidad_angular_y = angular_velocity.y
	
	# Aceleración centrífuga en curva (a_c = v * omega)
	# Si avanza y gira a la izquierda (omega_y > 0), a_c > 0 (ladeo a la derecha / exterior)
	var acel_centrifuga = vel_forward * velocidad_angular_y
	var factor_ladeo_obj = clampf(acel_centrifuga / 3.8, -1.0, 1.0)
	_ladeo_suave = lerpf(_ladeo_suave, factor_ladeo_obj, clampf(delta * 6.0, 0.0, 1.0))
	var max_torque_ladeo = torque_antiroll * deg_to_rad(angulo_max_ladeo_curva) * 2.1
	var torque_ladeo_obj = _ladeo_suave * max_torque_ladeo

	# Barra estabilizadora anti-vuelco firme:
	# Mantiene el camión pegado al suelo en curvas y permite ladeo estético progresivo de hasta ~5.5°.
	# Solo permite vuelco si el ángulo de inclinación supera los 25° (dot_up < 0.90) por causas extremas.
	if factor_apoyo > 0.0 and dot_up > 0.86:
		if dot_up < 0.999:
			var angulo_roll = acos(clamp(dot_up, -1.0, 1.0))
			var eje_roll = Vector3.UP.cross(local_up).normalized()
			if eje_roll.length_squared() > 0.0001:
				var decay = clamp((dot_up - 0.86) / 0.10, 0.0, 1.0) * factor_apoyo
				
				var torque_muelle = -eje_roll * (torque_antiroll * angulo_roll * decay)
				var omega_roll = angular_velocity.dot(eje_roll)
				var torque_amort = -eje_roll * (amort_antiroll * omega_roll * decay)
				
				# Aplicar ladeo suave hacia el exterior de la curva
				var torque_balanceo = -car_basis.z.normalized() * (torque_ladeo_obj * decay)
				
				apply_torque(torque_muelle + torque_amort + torque_balanceo)
		else:
			# En posición casi vertical, aplicar inicio sutil del balanceo centrífugo
			var torque_balanceo = -car_basis.z.normalized() * (torque_ladeo_obj * factor_apoyo)
			apply_torque(torque_balanceo)

	# Estabilización activa de cabeceo (Anti-Pitch):
	# Mantiene la trompa plantada al llevar remolque/peso, pero deja respirar libremente la suspensión al frenar
	var inclinacion_frontal_rad: float = -global_transform.basis.z.dot(Vector3.UP)
	var limite_pitch_up: float = deg_to_rad(2.2) if obtener_peso_remolque() > 1000.0 else deg_to_rad(3.2)
	if factor_apoyo > 0.0 and inclinacion_frontal_rad > limite_pitch_up:
		var eje_pitch: Vector3 = global_transform.basis.x.normalized()
		var exceso_pitch = inclinacion_frontal_rad - limite_pitch_up
		var torque_mag = clampf(exceso_pitch * 145000.0, 0.0, 125000.0) * factor_apoyo
		var torque_anti_pitch: Vector3 = -eje_pitch * torque_mag
		var omega_pitch = angular_velocity.dot(eje_pitch)
		var amort_pitch: Vector3 = -eje_pitch * clampf(omega_pitch * 28000.0 * factor_apoyo, -38000.0, 38000.0)
		apply_torque(torque_anti_pitch + amort_pitch)
	elif factor_apoyo > 0.0 and inclinacion_frontal_rad < deg_to_rad(-7.5):
		# Tope de seguridad muy holgado solo para evitar vuelco frontal extremo (sin restringir el cabeceo natural al frenar)
		var eje_pitch_f: Vector3 = global_transform.basis.x.normalized()
		var exceso_dive = deg_to_rad(-7.5) - inclinacion_frontal_rad
		var torque_anti_dive = eje_pitch_f * (clampf(exceso_dive * 90000.0, 0.0, 75000.0) * factor_apoyo)
		apply_torque(torque_anti_dive)

	# Control dinámico de distancia de cámara basado en la aceleración del chasis pesado
	if spring_arm and activo:
		var accel: float = (linear_velocity - _vel_previa).length() / maxf(delta, 0.001)
		var intensidad: float = clamp(accel * 0.005, -0.4, 0.4)
		spring_arm.position.z = lerp(spring_arm.position.z, intensidad, clamp(delta * 2.5, 0.0, 1.0))

	# Torsión dinámica de par motor y cabeceo realista (solo estable con >= 3 ruedas en suelo)
	var accel_long: float = 0.0
	if ruedas_suelo >= 3:
		accel_long = clampf((vel_forward - _vel_forward_previa) / maxf(delta, 0.001), -8.0, 8.0)
	_vel_forward_previa = vel_forward

	var iv_cab = _get_iv()
	var gas_cab: float = clampf(float(iv_cab.get("gas")), 0.0, 1.0) if (iv_cab and iv_cab.get("gas") != null) else 0.0
	var freno_cab: float = clampf(float(iv_cab.get("freno")), 0.0, 1.0) if (iv_cab and iv_cab.get("freno") != null) else 0.0
	var marcha_cab: int = int(iv_cab.get("marcha_actual")) if (iv_cab and iv_cab.get("marcha_actual") != null) else 2

	var impulso_input: float = 0.0
	var factor_arranque := clampf(1.0 - (absf(vel_forward) / 14.0), 0.25, 1.0)
	if marcha_cab >= 3 and gas_cab > 0.05: # Drive / marchas adelante (asentamiento firme al acelerar)
		impulso_input += gas_cab * 0.72 * factor_arranque
	elif marcha_cab == 1 and gas_cab > 0.05: # Reversa
		impulso_input -= gas_cab * 0.50 * factor_arranque
	if freno_cab > 0.05 and absf(vel_forward) > 0.4:
		impulso_input -= signf(vel_forward) * freno_cab * 0.90

	var target_cabeceo: float = clampf((accel_long / 4.5) + impulso_input, -1.0, 1.0) * factor_apoyo
	# Reducir cabeceo artificial hacia arriba cuando lleva remolque para no levantar la trompa
	if target_cabeceo > 0.0 and obtener_peso_remolque() > 1000.0:
		target_cabeceo *= 0.35
	_cabeceo_suave = lerpf(_cabeceo_suave, target_cabeceo, clampf(delta * 8.0, 0.0, 1.0))
	if factor_apoyo > 0.0 and absf(_cabeceo_suave) > 0.01:
		var fuerza_pitch: float = 95000.0 if _cabeceo_suave > 0.0 else 155000.0
		apply_torque(global_transform.basis.x.normalized() * (_cabeceo_suave * fuerza_pitch))

	_aplicar_torsion_chasis_carga(delta)

	# Arrastre aerodinámico cuadrático analítico (Rigs of Rods Aerodynamic Drag)
	var v_len = linear_velocity.length()
	if v_len > 0.5:
		var area_frontal: float = 9.2 if obtener_peso_remolque() > 1000.0 else 6.8
		var coef_arrastre: float = 0.68
		var f_aero_mag: float = 0.5 * 1.225 * coef_arrastre * area_frontal * (v_len * v_len)
		apply_central_force(-linear_velocity.normalized() * minf(f_aero_mag, 25000.0))

	_vel_previa = linear_velocity

## Retorna la masa del remolque acoplado al camión (cacheada cada 0.25s para evitar lookups repetidos por rueda)
func obtener_peso_remolque() -> float:
	return _peso_remolque_cache

func _calcular_peso_remolque_real() -> float:
	if not enganche_nodo:
		enganche_nodo = find_child("Enganche", true, false)
		if not enganche_nodo:
			enganche_nodo = find_child("QuintaRueda", true, false)
	if enganche_nodo and "conectado" in enganche_nodo and enganche_nodo.conectado:
		var remolque = enganche_nodo.get("enganche_remoto")
		if remolque and enganche_nodo.has_method("_buscar_cuerpo"):
			var cuerpo = enganche_nodo._buscar_cuerpo(remolque)
			if cuerpo and "mass" in cuerpo:
				return cuerpo.mass
	return 0.0

## Aplica la torsión de par motor (Torque Twist) y levantamiento de trompa cuando el camión arranca o hace fuerza con carga pesada
func _aplicar_torsion_chasis_carga(delta: float) -> void:
	if not activo:
		_torsion_par_suave = move_toward(_torsion_par_suave, 0.0, delta * 3.0)
		_levantamiento_trompa_suave = move_toward(_levantamiento_trompa_suave, 0.0, delta * 3.0)
		return

	var peso_remolque: float = obtener_peso_remolque()
	var masa_arrastrada: float = peso_remolque

	var iv = _get_iv()
	var gas: float = 0.0
	if iv:
		gas = clampf(iv.get("gas") if iv.get("gas") != null else 0.0, 0.0, 1.0)
	elif motor and "gas_suavizado" in motor:
		gas = motor.gas_suavizado

	if gas < 0.05:
		_torsion_par_suave = move_toward(_torsion_par_suave, 0.0, delta * 5.0)
		_levantamiento_trompa_suave = move_toward(_levantamiento_trompa_suave, 0.0, delta * 5.0)
		return

	var vel_kmh: float = linear_velocity.length() * 3.6

	# 1. Torsión lateral (Roll del chasis y desvío sutil al arrancar con carga)
	if habilitar_torque_twist and masa_arrastrada >= 12000.0:
		var factor_baja_vel: float = clampf((24.0 - vel_kmh) / 24.0, 0.0, 1.0)
		var factor_peso_twist: float = clampf((masa_arrastrada - 12000.0) / 38000.0, 0.0, 1.0)
		var target_twist: float = gas * factor_baja_vel * factor_peso_twist
		var vel_lerp: float = 5.0 if target_twist > _torsion_par_suave else 3.0
		_torsion_par_suave = lerpf(_torsion_par_suave, target_twist, clampf(delta * vel_lerp, 0.0, 1.0))

		if _torsion_par_suave > 0.005:
			var eje_roll: Vector3 = global_transform.basis.z.normalized()
			var torque_roll: Vector3 = eje_roll * (intensidad_torsion_roll * _torsion_par_suave)
			apply_torque(torque_roll)

			var pos_frontal_local: Vector3 = Vector3(0.0, 0.1, -2.4)
			var pos_frontal_global: Vector3 = global_transform.basis * pos_frontal_local
			var dir_lateral: Vector3 = global_transform.basis.x.normalized()
			var fuerza_lateral: Vector3 = dir_lateral * (intensidad_desvio_frontal * _torsion_par_suave)
			apply_force(fuerza_lateral, pos_frontal_global)
	else:
		_torsion_par_suave = move_toward(_torsion_par_suave, 0.0, delta * 3.0)

	# 2. Levantamiento de Trompa (Wheelie) - DESACTIVADO MOMENTÁNEAMENTE A PETICIÓN
	_levantamiento_trompa_suave = 0.0

func subir_jugador(p_jugador: Node3D) -> void:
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
	if is_instance_valid(_sprite_capo): _sprite_capo.visible = false
	if is_instance_valid(_btn_capo): _btn_capo.visible = false
	if is_instance_valid(_sprite_mangueras): _sprite_mangueras.visible = false
	if is_instance_valid(_sprite_motor): _sprite_motor.visible = false
	if is_instance_valid(_btn_motor): _btn_motor.visible = false
	var gv = _get_gv()
	if gv and gv.has_method("subir_jugador_a_vehiculo"):
		gv.subir_jugador_a_vehiculo(p_jugador, self)
	if gv and gv.has_method("guardar_ubicacion_vehiculo"):
		gv.guardar_ubicacion_vehiculo(self)
	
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
		var speed_max_kmh = 120.0 # Límite menor para tractocamión
		var rpm_max_val = 2500.0 # Límite menor típico de motor diésel pesado
		ui_vehiculo.set("velocidad_maxima", speed_max_kmh)
		ui_vehiculo.set("rpm_maxima", rpm_max_val)
		
		var dash = ui_vehiculo.find_child("Dashboard", true, false)
		if dash:
			dash.set("vehicle", self)
			dash.set("speedometer_max", speed_max_kmh)
			if dash.has_method("_ensure_rpm_source"):
				dash.call("_ensure_rpm_source")

	# Sincronizar bandera de entrada del conductor con el estado propio del vehículo
	var estado_motor: bool = motor_encendido_vehiculo
	if is_instance_valid(motor) and "nivel_combustible_l" in motor and float(motor.get("nivel_combustible_l")) <= 0.0:
		estado_motor = false
		motor_encendido_vehiculo = false

	var iv = _get_iv()
	if iv:
		iv.set("conduciendo", true)
		if iv.has_method("set_marcha_enum"):
			iv.call("set_marcha_enum", 2) # NEUTRO
		iv.set("freno_mano", false)
		iv.set("motor_encendido", estado_motor)

	_alternar_sistemas(true)
	_activar_luces(true)
	if is_instance_valid(motor) and "_motor_estaba_encendido" in motor:
		motor.set("_motor_estaba_encendido", estado_motor)
	if motor and "sonidos_nodo" in motor and is_instance_valid(motor.sonidos_nodo):
		if estado_motor:
			if motor.sonidos_nodo.get("motor_encendido") != true and motor.sonidos_nodo.has_method("encender_motor"):
				motor.sonidos_nodo.call("encender_motor")
		elif motor.sonidos_nodo.has_method("detener_todos_los_sonidos"):
			motor.sonidos_nodo.call("detener_todos_los_sonidos")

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
	if not activo:
		return
	activo = false

	# Restablecimiento de los valores de entrada en el singleton
	var iv = _get_iv()
	if iv:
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

		var gv = _get_gv()
		if gv and gv.has_method("bajar_jugador_de_vehiculo"):
			gv.bajar_jugador_de_vehiculo(jugador_ref, self, posicion_salida)
		if gv and gv.has_method("guardar_ubicacion_vehiculo"):
			gv.guardar_ubicacion_vehiculo(self)
		jugador_ref = null

	if ui_vehiculo:
		ui_vehiculo.visible = false
		var dash_clear = ui_vehiculo.find_child("Dashboard", true, false)
		if dash_clear:
			dash_clear.set("vehicle", null)

	var motor_sigue_encendido: bool = (iv != null and iv.get("motor_encendido") == true)
	motor_encendido_vehiculo = motor_sigue_encendido
	if not motor_sigue_encendido:
		if is_instance_valid(motor) and "_motor_estaba_encendido" in motor:
			motor.set("_motor_estaba_encendido", false)
		if motor and "sonidos_nodo" in motor and is_instance_valid(motor.sonidos_nodo):
			if motor.sonidos_nodo.has_method("detener_todos_los_sonidos"):
				motor.sonidos_nodo.call("detener_todos_los_sonidos")
	_alternar_sistemas(motor_sigue_encendido)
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
	if is_instance_valid(motor):
		motor.set_physics_process(estado)
	for rueda in _ruedas_todas:
		if is_instance_valid(rueda):
			rueda.set_physics_process(true) # Suspensión activa para colisiones y caídas de camión desocupado

func _activar_luces(presente: bool) -> void:
	if is_instance_valid(luz_stop_node) and luz_stop_node.has_method("set_conductor_presente"):
		luz_stop_node.set_conductor_presente(presente)
	if is_instance_valid(luz_delantera_node) and luz_delantera_node.has_method("set_conductor_presente"):
		luz_delantera_node.set_conductor_presente(presente)
	if is_instance_valid(luz_direccional_node) and luz_direccional_node.has_method("set_conductor_presente"):
		luz_direccional_node.set_conductor_presente(presente)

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
			if offset_icono_entrada != Vector3.ZERO:
				icono_inst.offset_posicion = offset_icono_entrada
			icono_inst.configurar(self, zona)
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
	if body and body.is_in_group("jugador") and (not body.has_method("es_autoridad_local") or body.es_autoridad_local()) and not activo:
		if bool(body.get("_entrando_vehiculo")) or bool(body.get("_conduciendo")):
			return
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
	if camera_manager:
		if camera_manager.has_method("mover_camara"):
			var idx = camera_manager.get("indice_actual")
			camera_manager.call("mover_camara", idx if idx != null else 0, vector)
		elif camera_manager.has_method("_distribuir_entrada_camara"):
			camera_manager.call("_distribuir_entrada_camara", vector)
	elif spring_arm and spring_arm.has_method("rotar_camara"):
		spring_arm.call("rotar_camara", vector)

func _get_iv() -> Node:
	if is_instance_valid(_iv_cache):
		return _iv_cache
	if is_inside_tree():
		_iv_cache = get_node_or_null("/root/InputVehiculo")
	return _iv_cache

func _get_gv() -> Node:
	if is_instance_valid(_gv_cache):
		return _gv_cache
	if is_inside_tree():
		_gv_cache = get_node_or_null("/root/GestorVehiculos")
	return _gv_cache


# ════════════════════════════════════════════════════════════════════
# LIMPIAPARABRISAS (PLUMILLAS)
# ════════════════════════════════════════════════════════════════════

@export var barrido_limpiaparabrisas_deg: float = 58.0

var _plumilla_izq: Node3D = null
var _plumilla_der: Node3D = null
var _plumilla_izq_base_quat: Quaternion = Quaternion.IDENTITY
var _plumilla_der_base_quat: Quaternion = Quaternion.IDENTITY
var _plumillas_encendidas: bool = false
var _plumilla_fase: float = 0.0


func _inicializar_plumillas() -> void:
	_plumilla_izq = find_child("Limpiaparabrisas_Izq", true, false) as Node3D
	_plumilla_der = find_child("Limpiaparabrisas_Der", true, false) as Node3D
	recalibrar_plumillas_base()


func recalibrar_plumillas_base() -> void:
	if is_instance_valid(_plumilla_izq):
		_plumilla_izq_base_quat = _plumilla_izq.quaternion
	if is_instance_valid(_plumilla_der):
		_plumilla_der_base_quat = _plumilla_der.quaternion


func set_plumillas(estado: bool) -> void:
	_plumillas_encendidas = estado


func _actualizar_plumillas(delta: float) -> void:
	if not is_instance_valid(_plumilla_izq) and not is_instance_valid(_plumilla_der):
		return
	var iv := _get_iv()
	var encendidas: bool = _plumillas_encendidas or (activo and iv != null and iv.get("plumillas") == true)
	if encendidas:
		_plumilla_fase = wrapf(_plumilla_fase + delta * 3.8, 0.0, TAU)
	else:
		if absf(_plumilla_fase) > 0.01:
			_plumilla_fase = move_toward(_plumilla_fase, 0.0, delta * 5.0)
		else:
			_plumilla_fase = 0.0

	var ang := (0.5 - 0.5 * cos(_plumilla_fase)) * deg_to_rad(barrido_limpiaparabrisas_deg)
	if is_instance_valid(_plumilla_izq):
		_plumilla_izq.quaternion = _plumilla_izq_base_quat * Quaternion(Vector3.BACK, -ang)
	if is_instance_valid(_plumilla_der):
		_plumilla_der.quaternion = _plumilla_der_base_quat * Quaternion(Vector3.BACK, ang)


# ════════════════════════════════════════════════════════════════════
# CAPÓ ABATIBLE CON PUNTO 3D INTERACTIVO
# ════════════════════════════════════════════════════════════════════

var _capo_pivot: Node3D = null
var _capo_anim: AnimationPlayer = null
var _capo_abierto: bool = false
var _col_capo: CollisionShape3D = null
var _col_capo_en_pivot_xf: Transform3D = Transform3D.IDENTITY
var _tiene_col_capo_sync: bool = false
var _sprite_capo: Sprite3D = null
var _label_capo: Label3D = null
var _canvas_capo: CanvasLayer = null
var _btn_capo: Button = null


func _obtener_transform_relativo_capo() -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = _capo_pivot
	while is_instance_valid(cur) and cur != self:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _sincronizar_colision_capo() -> void:
	if not _tiene_col_capo_sync or not is_instance_valid(_col_capo) or not is_instance_valid(_capo_pivot):
		return
	var rx: float = _capo_pivot.rotation.x
	if not is_nan(_capo_rot_prev_x) and is_equal_approx(rx, _capo_rot_prev_x):
		return
	_capo_rot_prev_x = rx
	var nuevo_xf := _obtener_transform_relativo_capo() * _col_capo_en_pivot_xf
	if not _col_capo.transform.is_equal_approx(nuevo_xf):
		_col_capo.transform = nuevo_xf


func _inicializar_capo() -> void:
	_capo_pivot = find_child("Capo_Pivot", true, false) as Node3D
	_capo_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_col_capo = get_node_or_null("Collision_Capo") as CollisionShape3D
	if not is_instance_valid(_capo_pivot):
		return
	if is_instance_valid(_col_capo):
		_col_capo_en_pivot_xf = _obtener_transform_relativo_capo().affine_inverse() * _col_capo.transform
		_tiene_col_capo_sync = true

	_sprite_capo = Sprite3D.new()
	_sprite_capo.name = "Punto3DCapo"
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d <= 26.0 and d >= 18.0:
				img.set_pixel(x, y, Color(0.88, 0.68, 0.28, 0.95))
			elif d < 18.0:
				img.set_pixel(x, y, Color(0.06, 0.07, 0.08, 0.88))
	_sprite_capo.texture = ImageTexture.create_from_image(img)
	_sprite_capo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite_capo.pixel_size = 0.0062
	_sprite_capo.no_depth_test = true
	_sprite_capo.render_priority = 5
	_sprite_capo.position = Vector3(0.0, 0.85, 0.15)
	_sprite_capo.visible = false
	_capo_pivot.add_child(_sprite_capo)

	_label_capo = Label3D.new()
	_label_capo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_capo.pixel_size = 0.0032
	_label_capo.no_depth_test = true
	_label_capo.render_priority = 6
	_label_capo.position = Vector3(0.0, 0.30, 0.0)
	_label_capo.font_size = 28
	_label_capo.outline_size = 6
	_label_capo.modulate = Color(0.88, 0.68, 0.28)
	_label_capo.outline_modulate = Color(0.06, 0.07, 0.08, 0.95)
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_label_capo.font = load("res://recursos/fonts/Moderniz.otf")
	_label_capo.text = "ABRIR CAPO"
	_sprite_capo.add_child(_label_capo)

	# Hitbox en capa 2 para $InteraccionRay del jugador (sin colisión física)
	var sb := StaticBody3D.new()
	sb.name = "HitboxCapo"
	sb.collision_layer = 2
	sb.collision_mask = 0
	sb.position = Vector3(0.0, 0.85, 0.35)
	add_collision_exception_with(sb)
	var script_inter := GDScript.new()
	script_inter.source_code = """extends StaticBody3D
var _cb: Callable
func interactuar() -> void:
	if _cb.is_valid():
		_cb.call()
"""
	script_inter.reload()
	sb.set_script(script_inter)
	sb.set("_cb", Callable(self, "alternar_capo"))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 1.1, 1.4)
	cs.shape = box
	sb.add_child(cs)
	_capo_pivot.add_child(sb)

	_canvas_capo = CanvasLayer.new()
	_canvas_capo.name = "CanvasCapo3D"
	_canvas_capo.layer = 124
	add_child(_canvas_capo)

	_btn_capo = Button.new()
	_btn_capo.custom_minimum_size = Vector2(190, 190)
	_btn_capo.size = Vector2(190, 190)
	_btn_capo.flat = true
	_btn_capo.focus_mode = Control.FOCUS_NONE
	_btn_capo.visible = false
	_btn_capo.pressed.connect(alternar_capo)
	_canvas_capo.add_child(_btn_capo)


func alternar_capo() -> void:
	if not is_instance_valid(_capo_pivot):
		return
	_capo_abierto = not _capo_abierto
	if is_instance_valid(_label_capo):
		_label_capo.text = "CERRAR CAPO" if _capo_abierto else "ABRIR CAPO"

	if is_instance_valid(_capo_anim):
		if _capo_abierto and _capo_anim.has_animation("Anim_Abrir_Capo"):
			_capo_anim.play("Anim_Abrir_Capo")
		elif not _capo_abierto and _capo_anim.has_animation("Anim_Cerrar_Capo"):
			_capo_anim.play("Anim_Cerrar_Capo")
		elif _capo_anim.has_animation("Anim_Abrir_Capo"):
			_capo_anim.play_backwards("Anim_Abrir_Capo")
		else:
			_animar_capo_tween()
	else:
		_animar_capo_tween()

	if not _capo_abierto and _motor_panel_abierto:
		cerrar_estado_motor()

	_aplicar_rebote_suspension_capo(_capo_abierto)

func _animar_capo_tween() -> void:
	var destino_x := 65.0 if _capo_abierto else 0.0
	var trans := Tween.TRANS_BACK if _capo_abierto else Tween.TRANS_BOUNCE
	create_tween().tween_property(_capo_pivot, "rotation_degrees:x", destino_x, 0.95).set_ease(Tween.EASE_OUT).set_trans(trans)

func _aplicar_rebote_suspension_capo(abriendo: bool) -> void:
	if not is_inside_tree():
		return
	# Pequeno impulso en la parte delantera del chasis al llegar al tope/cierre del capo
	var punto_frontal := global_transform.basis * Vector3(0.0, 0.2, 2.5)
	var fuerza_y := 1800.0 if abriendo else -3200.0
	var retardo := 0.72 if abriendo else 0.68
	get_tree().create_timer(retardo).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			apply_impulse(Vector3(0.0, fuerza_y, 0.0), punto_frontal)
	)


func _obtener_jugador_cache() -> Node3D:
	if is_instance_valid(_jugador_cache):
		return _jugador_cache
	var tree := get_tree()
	if not tree:
		return null
	_jugador_cache = tree.get_first_node_in_group("jugador") as Node3D
	if not is_instance_valid(_jugador_cache):
		_jugador_cache = tree.get_first_node_in_group("player") as Node3D
	return _jugador_cache


func _actualizar_punto_capo() -> void:
	if not is_instance_valid(_sprite_capo) or not is_instance_valid(_btn_capo):
		return
	if activo:
		if _sprite_capo.visible:
			_sprite_capo.visible = false
		if _btn_capo.visible:
			_btn_capo.visible = false
		return
	var j := _obtener_jugador_cache()

	var ocupado := is_instance_valid(j) and (bool(j.get("_entrando_vehiculo")) or bool(j.get("_conduciendo")))
	var mostrar := (not activo) and (not ocupado) and is_instance_valid(j) and (_sprite_capo.global_position.distance_to(j.global_position) <= 4.5)
	_sprite_capo.visible = mostrar
	if mostrar:
		var cam := get_viewport().get_camera_3d()
		if is_instance_valid(cam) and not cam.is_position_behind(_sprite_capo.global_position):
			var sp := cam.unproject_position(_sprite_capo.global_position)
			_btn_capo.global_position = sp - _btn_capo.size * 0.5
			_btn_capo.visible = true
		else:
			_btn_capo.visible = false
	else:
		_btn_capo.visible = false


# ─── Sistema Interactivo de Mangueras de Aire y Eléctrica (Camión <-> Tráiler) ───
var _mangueras_colgadas: Node3D = null
var _punto_mangueras_camion: Node3D = null
var _enganche_camion: Node = null
var _trailer_mangueras: Node3D = null
var _mangueras_conectadas: bool = false

func tiene_trailer_sin_mangueras() -> bool:
	return is_instance_valid(_enganche_camion) and _enganche_camion.get("conectado") == true and not _mangueras_conectadas
var _mangueras_dinamicas_root: Node3D = null
var _mangueras_meshes: Array[MeshInstance3D] = []
var _mangueras_conectores_trailer: Array[MeshInstance3D] = []
var _placa_trailer_mangueras: MeshInstance3D = null
var _sprite_mangueras: Sprite3D = null
var _label_mangueras: Label3D = null
var _canvas_mangueras: CanvasLayer = null
var _btn_mangueras: Button = null


func _inicializar_mangueras() -> void:
	_mangueras_colgadas = find_child("Mangueras_Colgadas_T800", true, false) as Node3D
	_punto_mangueras_camion = find_child("Punto_Mangueras_T800", true, false) as Node3D
	if not is_instance_valid(_punto_mangueras_camion):
		_punto_mangueras_camion = Marker3D.new()
		_punto_mangueras_camion.name = "Punto_Mangueras_T800"
		_punto_mangueras_camion.position = Vector3(0.0, 1.94, -1.68)
		add_child(_punto_mangueras_camion)

	_enganche_camion = find_child("Enganche", true, false)
	if is_instance_valid(_enganche_camion):
		if _enganche_camion.has_signal("enganche_desconectado"):
			_enganche_camion.connect("enganche_desconectado", func(_camion, _remolque) -> void:
				if _mangueras_conectadas:
					_mangueras_conectadas = false
					_trailer_mangueras = null
					_aplicar_estado_mangueras()
			)

	# Punto 3D interactivo junto al soporte de mangueras
	_sprite_mangueras = Sprite3D.new()
	_sprite_mangueras.name = "Punto3DMangueras"
	_sprite_mangueras.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite_mangueras.no_depth_test = true
	_sprite_mangueras.pixel_size = 0.008
	_sprite_mangueras.visible = false
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d <= 28.0:
				if d >= 22.0:
					img.set_pixel(x, y, Color(0.88, 0.68, 0.28, 0.95))
				else:
					img.set_pixel(x, y, Color(0.06, 0.07, 0.09, 0.88))
	_sprite_mangueras.texture = ImageTexture.create_from_image(img)
	add_child(_sprite_mangueras)
	_sprite_mangueras.global_position = _punto_mangueras_camion.global_position + Vector3(0.0, 0.35, 0.0)

	_label_mangueras = Label3D.new()
	_label_mangueras.text = "CONECTAR MANGUERAS"
	_label_mangueras.font_size = 34
	_label_mangueras.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_mangueras.no_depth_test = true
	_label_mangueras.modulate = Color(0.96, 0.88, 0.65, 1.0)
	_label_mangueras.outline_size = 8
	_label_mangueras.position = Vector3(0.0, 0.36, 0.0)
	_sprite_mangueras.add_child(_label_mangueras)

	_canvas_mangueras = CanvasLayer.new()
	_canvas_mangueras.layer = 18
	add_child(_canvas_mangueras)

	_btn_mangueras = Button.new()
	_btn_mangueras.text = ""
	_btn_mangueras.custom_minimum_size = Vector2(210, 56)
	_btn_mangueras.visible = false
	_btn_mangueras.flat = true
	_btn_mangueras.pressed.connect(alternar_mangueras)
	_canvas_mangueras.add_child(_btn_mangueras)

	# Contenedor de mangueras dinamicas 3D (Roja, Negra, Azul)
	_mangueras_dinamicas_root = Node3D.new()
	_mangueras_dinamicas_root.name = "ManguerasDinamicasRoot"
	_mangueras_dinamicas_root.top_level = true
	_mangueras_dinamicas_root.visible = false
	add_child(_mangueras_dinamicas_root)

	var colores := [
		Color(0.78, 0.06, 0.05), # Roja - Emergencia
		Color(0.05, 0.05, 0.06), # Negra - Electrica 7 vias
		Color(0.05, 0.28, 0.82), # Azul - Servicio
	]
	for i in range(3):
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colores[i]
		mat.roughness = 0.38 if i != 1 else 0.65
		mat.metallic = 0.05
		mi.material_override = mat
		_mangueras_dinamicas_root.add_child(mi)
		_mangueras_meshes.append(mi)

		var con := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.026
		cyl.bottom_radius = 0.026
		cyl.height = 0.055
		cyl.radial_segments = 12
		con.mesh = cyl
		var mat_c := StandardMaterial3D.new()
		mat_c.albedo_color = colores[i]
		mat_c.roughness = 0.35
		con.material_override = mat_c
		_mangueras_dinamicas_root.add_child(con)
		_mangueras_conectores_trailer.append(con)

	_placa_trailer_mangueras = MeshInstance3D.new()
	var box_p := BoxMesh.new()
	box_p.size = Vector3(0.32, 0.08, 0.04)
	_placa_trailer_mangueras.mesh = box_p
	var mat_alum := StandardMaterial3D.new()
	mat_alum.albedo_color = Color(0.72, 0.74, 0.78)
	mat_alum.metallic = 0.88
	mat_alum.roughness = 0.30
	_placa_trailer_mangueras.material_override = mat_alum
	_mangueras_dinamicas_root.add_child(_placa_trailer_mangueras)


func _obtener_trailer_para_mangueras() -> Node3D:
	if is_instance_valid(_enganche_camion):
		var conectado: bool = _enganche_camion.get("conectado") == true
		var rem = _enganche_camion.get("enganche_remoto")
		if conectado and is_instance_valid(rem):
			return rem.get_parent() as Node3D
	return null


func alternar_mangueras() -> void:
	var trailer := _obtener_trailer_para_mangueras()
	if not _mangueras_conectadas and not is_instance_valid(trailer):
		return
	_mangueras_conectadas = not _mangueras_conectadas
	_trailer_mangueras = trailer if _mangueras_conectadas else null
	_aplicar_estado_mangueras()


func _aplicar_estado_mangueras() -> void:
	if is_instance_valid(_label_mangueras):
		_label_mangueras.text = "DESCONECTAR MANGUERAS" if _mangueras_conectadas else "CONECTAR MANGUERAS"
	if is_instance_valid(_mangueras_colgadas):
		_mangueras_colgadas.visible = not _mangueras_conectadas
	if is_instance_valid(_mangueras_dinamicas_root):
		_mangueras_dinamicas_root.visible = _mangueras_conectadas and is_instance_valid(_trailer_mangueras)
	if _mangueras_conectadas:
		_mangueras_prev_fin_local = Vector3(1e9, 1e9, 1e9)
		_actualizar_malla_mangueras(1.0)


func _actualizar_punto_mangueras() -> void:
	if not is_instance_valid(_sprite_mangueras) or not is_instance_valid(_btn_mangueras) or not is_instance_valid(_punto_mangueras_camion):
		return
	if activo:
		if _sprite_mangueras.visible:
			_sprite_mangueras.visible = false
		if _btn_mangueras.visible:
			_btn_mangueras.visible = false
		if _mangueras_conectadas and not is_instance_valid(_trailer_mangueras):
			_mangueras_conectadas = false
			_aplicar_estado_mangueras()
		return
	_sprite_mangueras.global_position = _punto_mangueras_camion.global_position + Vector3(0.0, 0.32, 0.0)

	var trailer := _obtener_trailer_para_mangueras()
	if _mangueras_conectadas and not is_instance_valid(trailer):
		_mangueras_conectadas = false
		_trailer_mangueras = null
		_aplicar_estado_mangueras()

	var j := _obtener_jugador_cache()

	var hay_objetivo := is_instance_valid(trailer) or _mangueras_conectadas
	var ocupado := is_instance_valid(j) and (bool(j.get("_entrando_vehiculo")) or bool(j.get("_conduciendo")))
	var mostrar := (not activo) and (not ocupado) and hay_objetivo and is_instance_valid(j) and (_punto_mangueras_camion.global_position.distance_to(j.global_position) <= 2.6)
	_sprite_mangueras.visible = mostrar

	# Evitar saturacion visual: ocultar el punto de conducir mientras el jugador esta en la zona de mangueras
	if is_instance_valid(icono_entrada) and not activo and not ocupado:
		if mostrar:
			icono_entrada.visible = false
		elif icono_entrada.get("_activo") == true:
			icono_entrada.visible = true
	if mostrar:
		var cam := get_viewport().get_camera_3d()
		if is_instance_valid(cam) and not cam.is_position_behind(_sprite_mangueras.global_position):
			var sp := cam.unproject_position(_sprite_mangueras.global_position)
			_btn_mangueras.global_position = sp - _btn_mangueras.size * 0.5
			_btn_mangueras.visible = true
		else:
			_btn_mangueras.visible = false
	else:
		_btn_mangueras.visible = false


func _actualizar_malla_mangueras(delta: float = 0.016) -> void:
	if not _mangueras_conectadas or not is_instance_valid(_trailer_mangueras) or not is_instance_valid(_punto_mangueras_camion):
		return
	if _mangueras_meshes.size() < 3:
		return

	# Cachear nodos de acople del remolque una sola vez (cero find_child por frame)
	var tid: int = _trailer_mangueras.get_instance_id()
	if _mangueras_trailer_cache_id != tid:
		_mangueras_trailer_cache_id = tid
		_mangueras_punto_rem_cache = _trailer_mangueras.find_child("PuntoMangueras", true, false) as Node3D
		_mangueras_eng_rem_cache = _trailer_mangueras.find_child("Enganche", true, false) as Node3D
		_mangueras_prev_fin_local = Vector3(1e9, 1e9, 1e9)

	var base_trailer_pos: Vector3
	var basis_trailer: Basis = _trailer_mangueras.global_transform.basis.orthonormalized()
	if is_instance_valid(_mangueras_punto_rem_cache):
		base_trailer_pos = _mangueras_punto_rem_cache.global_position
	elif is_instance_valid(_mangueras_eng_rem_cache):
		base_trailer_pos = _mangueras_eng_rem_cache.global_position + basis_trailer.y * 0.48 + basis_trailer.z * 0.95
	else:
		base_trailer_pos = _trailer_mangueras.global_position + basis_trailer.y * 1.65 - basis_trailer.z * 3.5

	if is_instance_valid(_placa_trailer_mangueras):
		_placa_trailer_mangueras.global_transform = Transform3D(basis_trailer, base_trailer_pos)

	var basis_camion := global_transform.basis.orthonormalized()
	var offsets_x: Array[float] = [-0.11, 0.0, 0.11]
	for i in range(3):
		if i < _mangueras_conectores_trailer.size() and is_instance_valid(_mangueras_conectores_trailer[i]):
			var p_fin_con: Vector3 = base_trailer_pos + basis_trailer.x * offsets_x[i]
			var b_con: Basis = Basis(basis_trailer.x, basis_trailer.z, -basis_trailer.y)
			_mangueras_conectores_trailer[i].global_transform = Transform3D(b_con, p_fin_con - basis_trailer.z * 0.03)

	# Limitar reconstrucción de malla a ~15 Hz y solo si el tráiler se movió respecto al cabezote (>1.5 cm)
	_mangueras_timer += delta
	if _mangueras_timer < 0.065:
		return
	var fin_local: Vector3 = to_local(base_trailer_pos)
	if fin_local.distance_squared_to(_mangueras_prev_fin_local) < 0.000225:
		return
	_mangueras_timer = 0.0
	_mangueras_prev_fin_local = fin_local

	for i in range(3):
		var p_ini: Vector3 = _punto_mangueras_camion.global_position + basis_camion.x * offsets_x[i]
		var p_fin: Vector3 = base_trailer_pos + basis_trailer.x * offsets_x[i]
		_mangueras_meshes[i].mesh = _construir_malla_espiral(p_ini, p_fin, 7, 0.028, 0.011, 0.36)


func _construir_malla_espiral(p_ini: Vector3, p_fin: Vector3, vueltas: int, radio_espiral: float, grosor: float, caida: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pasos := vueltas * 5
	var segs := 5
	var puntos: Array[Vector3] = []
	var dir := (p_fin - p_ini).normalized()
	var lado := dir.cross(Vector3.UP)
	if lado.length_squared() < 0.001:
		lado = Vector3.RIGHT
	lado = lado.normalized()
	var arriba := lado.cross(dir).normalized()

	for k in range(pasos + 1):
		var t := float(k) / float(pasos)
		var base := p_ini.lerp(p_fin, t)
		var seno := sin(t * PI)
		base.y -= caida * seno
		var ang := t * float(vueltas) * TAU
		var amp := radio_espiral * seno
		puntos.append(base + (lado * cos(ang) + arriba * sin(ang)) * amp)

	var anillos: Array = []
	for k in range(puntos.size()):
		var tang: Vector3
		if k == 0:
			tang = (puntos[1] - puntos[0]).normalized()
		elif k == puntos.size() - 1:
			tang = (puntos[k] - puntos[k - 1]).normalized()
		else:
			tang = (puntos[k + 1] - puntos[k - 1]).normalized()
		var u := tang.cross(Vector3.UP)
		if u.length_squared() < 0.001:
			u = tang.cross(Vector3.RIGHT)
		u = u.normalized()
		var v := u.cross(tang).normalized()
		var anillo: Array[Vector3] = []
		for s in range(segs):
			var a := float(s) / float(segs) * TAU
			anillo.append(puntos[k] + (u * cos(a) + v * sin(a)) * grosor)
		anillos.append(anillo)

	for k in range(anillos.size() - 1):
		var r0: Array[Vector3] = anillos[k]
		var r1: Array[Vector3] = anillos[k + 1]
		for s in range(segs):
			var sn := (s + 1) % segs
			st.add_vertex(r0[s])
			st.add_vertex(r0[sn])
			st.add_vertex(r1[sn])
			st.add_vertex(r0[s])
			st.add_vertex(r1[sn])
			st.add_vertex(r1[s])

	st.generate_normals()
	return st.commit()


# ─── Animación del Motor Diésel (Ventilador, Poleas y Vibración) + Punto 3D e Interfaz de Diagnóstico ───
var _motor_mesh_bloque: Node3D = null
var _motor_ventilador: Node3D = null
var _motor_polea_ciguenal: Node3D = null
var _motor_polea_alternador: Node3D = null
var _motor_polea_tensor: Node3D = null
var _motor_base_pos: Vector3 = Vector3.ZERO
var _motor_base_rot: Vector3 = Vector3.ZERO
var _motor_vib_tiempo: float = 0.0
var _motor_vel_giro: float = 0.0
var _motor_ang_acum: float = 0.0

var _sprite_motor: Sprite3D = null
var _label_motor: Label3D = null
var _canvas_motor_btn: CanvasLayer = null
var _btn_motor: Button = null

var _canvas_estado_motor: CanvasLayer = null
var _panel_estado_motor: PanelContainer = null
var _motor_panel_abierto: bool = false
var _motor_mouse_previo: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _lbl_motor_badge: Label = null
var _ui_motor_cards: Dictionary = {}


func _process(delta: float) -> void:
	_actualizar_animacion_motor(delta)
	if _motor_panel_abierto:
		_refrescar_ui_estado_motor()


func _inicializar_motor_animacion() -> void:
	_motor_mesh_bloque = find_child("Motor_Diesel_T800", true, false) as Node3D
	_motor_ventilador = find_child("Motor_Ventilador", true, false) as Node3D
	_motor_polea_ciguenal = find_child("Motor_Polea_Ciguenal", true, false) as Node3D
	_motor_polea_alternador = find_child("Motor_Polea_Alternador", true, false) as Node3D
	_motor_polea_tensor = find_child("Motor_Polea_Tensor", true, false) as Node3D
	if is_instance_valid(_motor_mesh_bloque):
		_motor_base_pos = _motor_mesh_bloque.position
		_motor_base_rot = _motor_mesh_bloque.rotation
	if is_instance_valid(_capo_anim):
		for anim_nm in ["Anim_Abrir_Capo", "Anim_Cerrar_Capo"]:
			if _capo_anim.has_animation(anim_nm):
				var anim_res: Animation = _capo_anim.get_animation(anim_nm)
				for ti in range(anim_res.get_track_count() - 1, -1, -1):
					var tp := str(anim_res.track_get_path(ti))
					if not tp.contains("Capo_Pivot"):
						anim_res.remove_track(ti)


func _actualizar_animacion_motor(delta: float) -> void:
	if not is_instance_valid(_motor_mesh_bloque):
		return
	var iv := _get_iv()
	var tiene_comb: bool = (not is_instance_valid(motor)) or (float(motor.get("nivel_combustible_l")) > 0.0)
	var encendido_ref: bool = (iv != null and iv.get("motor_encendido") == true) if activo else motor_encendido_vehiculo
	var encendido: bool = (encendido_ref and tiene_comb)

	var rpm_obj: float = 0.0
	if encendido:
		if is_instance_valid(motor) and "rpm_motor" in motor and activo:
			rpm_obj = maxf(650.0, float(motor.get("rpm_motor")))
		else:
			rpm_obj = 650.0

	# Velocidad angular visual (rad/s) con inercia de arranque/parada
	var vel_obj: float = (rpm_obj / 650.0) * 16.0 if encendido else 0.0
	_motor_vel_giro = move_toward(_motor_vel_giro, vel_obj, delta * (28.0 if encendido else 12.0))

	if _motor_vel_giro > 0.01:
		_motor_ang_acum = fmod(_motor_ang_acum + _motor_vel_giro * delta, TAU * 100.0)
		if is_instance_valid(_motor_ventilador):
			_motor_ventilador.rotation.z = _motor_ang_acum
		if is_instance_valid(_motor_polea_ciguenal):
			_motor_polea_ciguenal.rotation.z = _motor_ang_acum
		if is_instance_valid(_motor_polea_alternador):
			_motor_polea_alternador.rotation.z = _motor_ang_acum * 2.0
		if is_instance_valid(_motor_polea_tensor):
			_motor_polea_tensor.rotation.z = -_motor_ang_acum * 2.0

		_motor_vib_tiempo += delta * lerpf(28.0, 62.0, clampf((rpm_obj - 650.0) / 1550.0, 0.0, 1.0))
		var amp_factor: float = clampf(_motor_vel_giro / 16.0, 0.0, 1.4)
		var sacudida_z: float = sin(_motor_vib_tiempo) * 0.0085 * amp_factor + sin(_motor_vib_tiempo * 2.3) * 0.003 * amp_factor
		var sacudida_y: float = cos(_motor_vib_tiempo * 1.7) * 0.0022 * amp_factor
		_motor_mesh_bloque.rotation = _motor_base_rot + Vector3(0.0, 0.0, sacudida_z)
		_motor_mesh_bloque.position = _motor_base_pos + Vector3(0.0, sacudida_y, 0.0)
	else:
		_motor_mesh_bloque.rotation = _motor_mesh_bloque.rotation.lerp(_motor_base_rot, clampf(delta * 10.0, 0.0, 1.0))
		_motor_mesh_bloque.position = _motor_mesh_bloque.position.lerp(_motor_base_pos, clampf(delta * 10.0, 0.0, 1.0))


func _inicializar_punto_motor() -> void:
	var ancla: Node3D = _motor_mesh_bloque if is_instance_valid(_motor_mesh_bloque) else motor
	if not is_instance_valid(ancla):
		return

	_sprite_motor = Sprite3D.new()
	_sprite_motor.name = "Punto3DMotor"
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d <= 26.0 and d >= 18.0:
				img.set_pixel(x, y, Color(0.88, 0.68, 0.28, 0.95))
			elif d < 18.0:
				img.set_pixel(x, y, Color(0.06, 0.07, 0.08, 0.88))
	_sprite_motor.texture = ImageTexture.create_from_image(img)
	_sprite_motor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite_motor.pixel_size = 0.0062
	_sprite_motor.no_depth_test = true
	_sprite_motor.render_priority = 5
	_sprite_motor.position = Vector3(0.0, 0.58, 0.05) if is_instance_valid(_motor_mesh_bloque) else Vector3(0.0, 0.45, 0.75)
	_sprite_motor.visible = false
	ancla.add_child(_sprite_motor)

	_label_motor = Label3D.new()
	_label_motor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_motor.pixel_size = 0.0032
	_label_motor.no_depth_test = true
	_label_motor.render_priority = 6
	_label_motor.position = Vector3(0.0, 0.30, 0.0)
	_label_motor.font_size = 28
	_label_motor.outline_size = 6
	_label_motor.modulate = Color(0.88, 0.68, 0.28)
	_label_motor.outline_modulate = Color(0.06, 0.07, 0.08, 0.95)
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_label_motor.font = load("res://recursos/fonts/Moderniz.otf")
	_label_motor.text = "VER MOTOR"
	_sprite_motor.add_child(_label_motor)

	var sb := StaticBody3D.new()
	sb.name = "HitboxMotor"
	sb.collision_layer = 2
	sb.collision_mask = 0
	sb.position = _sprite_motor.position
	add_collision_exception_with(sb)
	var script_inter := GDScript.new()
	script_inter.source_code = """extends StaticBody3D
var _cb: Callable
func interactuar() -> void:
	if _cb.is_valid():
		_cb.call()
"""
	script_inter.reload()
	sb.set_script(script_inter)
	sb.set("_cb", Callable(self, "abrir_estado_motor"))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 0.9, 1.3)
	cs.shape = box
	sb.add_child(cs)
	ancla.add_child(sb)

	_canvas_motor_btn = CanvasLayer.new()
	_canvas_motor_btn.name = "CanvasMotorPunto3D"
	_canvas_motor_btn.layer = 125
	add_child(_canvas_motor_btn)

	_btn_motor = Button.new()
	_btn_motor.custom_minimum_size = Vector2(180, 180)
	_btn_motor.size = Vector2(180, 180)
	_btn_motor.flat = true
	_btn_motor.focus_mode = Control.FOCUS_NONE
	_btn_motor.visible = false
	_btn_motor.pressed.connect(abrir_estado_motor)
	_canvas_motor_btn.add_child(_btn_motor)


func _actualizar_punto_motor() -> void:
	if not is_instance_valid(_sprite_motor) or not is_instance_valid(_btn_motor):
		return
	if activo or not _capo_abierto or _motor_panel_abierto:
		if _sprite_motor.visible:
			_sprite_motor.visible = false
		if _btn_motor.visible:
			_btn_motor.visible = false
		return
	var j := _obtener_jugador_cache()

	var ocupado := is_instance_valid(j) and (bool(j.get("_entrando_vehiculo")) or bool(j.get("_conduciendo")))
	var mostrar: bool = (not activo) and (not ocupado) and _capo_abierto and not _motor_panel_abierto and is_instance_valid(j) and (_sprite_motor.global_position.distance_to(j.global_position) <= 4.8)
	_sprite_motor.visible = mostrar
	if mostrar:
		var cam := get_viewport().get_camera_3d()
		if is_instance_valid(cam) and not cam.is_position_behind(_sprite_motor.global_position):
			var sp := cam.unproject_position(_sprite_motor.global_position)
			_btn_motor.global_position = sp - _btn_motor.size * 0.5
			_btn_motor.visible = true
		else:
			_btn_motor.visible = false
	else:
		_btn_motor.visible = false


func _construir_ui_estado_motor() -> void:
	if is_instance_valid(_canvas_estado_motor):
		return

	_canvas_estado_motor = CanvasLayer.new()
	_canvas_estado_motor.name = "CanvasEstadoMotor"
	_canvas_estado_motor.layer = 140
	add_child(_canvas_estado_motor)

	var overlay := ColorRect.new()
	overlay.name = "OverlayFondo"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.04, 0.55)
	_canvas_estado_motor.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas_estado_motor.add_child(center)

	_panel_estado_motor = PanelContainer.new()
	_panel_estado_motor.name = "PanelEstadoMotor"
	var vp_size := get_viewport().get_visible_rect().size
	var pw := minf(1140.0, maxf(760.0, vp_size.x - 80.0))
	var ph := minf(700.0, maxf(520.0, vp_size.y - 60.0))
	_panel_estado_motor.custom_minimum_size = Vector2(pw, ph)
	_panel_estado_motor.pivot_offset = Vector2(pw * 0.5, ph * 0.5)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 10
	_panel_estado_motor.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel_estado_motor)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_panel_estado_motor.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	margin.add_child(vbox)

	var font_p: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	# Cabecera
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	vbox.add_child(header)

	var titulo := Label.new()
	titulo.text = "ESTADO DEL MOTOR  ·  CUMMINS ISX15"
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

	var btn_cerrar := Button.new()
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(180, 62)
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
	btn_cerrar.pressed.connect(cerrar_estado_motor)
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
		{"id": "bateria", "titulo": "BATERIA 24V"},
		{"id": "aceite", "titulo": "ACEITE DE MOTOR"},
		{"id": "refrigerante", "titulo": "REFRIGERANTE"},
		{"id": "agua", "titulo": "AGUA AUXILIAR"},
		{"id": "combustible", "titulo": "COMBUSTIBLE DIESEL"},
		{"id": "mecanico", "titulo": "MOTOR Y CORREAS"},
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
		lbl_sub.add_theme_font_size_override("font_size", 18)
		lbl_sub.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72, 0.92))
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


func _refrescar_ui_estado_motor() -> void:
	if _ui_motor_cards.is_empty():
		return
	var st: Dictionary = {}
	if is_instance_valid(motor) and motor.has_method("obtener_estado_motor"):
		st = motor.call("obtener_estado_motor")
	else:
		var iv := _get_iv()
		var enc: bool = iv != null and iv.get("motor_encendido") == true
		st = {
			"encendido": enc, "rpm": 650.0 if enc else 0.0,
			"bateria_pct": 96.0, "bateria_v": 27.6 if enc else 24.4,
			"aceite_pct": 92.0, "aceite_psi": 44.0 if enc else 0.0,
			"agua_pct": 94.0, "refrigerante_pct": 95.0, "temperatura_c": 85.0 if enc else 42.0,
			"combustible_l": 400.0, "combustible_max_l": 400.0,
			"estado_mecanico_pct": 98.0, "danado": false, "falla": "",
		}

	var encendido: bool = bool(st.get("encendido", false))
	if is_instance_valid(_lbl_motor_badge):
		_lbl_motor_badge.text = "ENCENDIDO  %d RPM" % int(round(float(st.get("rpm", 0.0)))) if encendido else "APAGADO"
		_lbl_motor_badge.add_theme_color_override("font_color", Color(0.28, 0.82, 0.52, 0.95) if encendido else Color(0.78, 0.28, 0.26, 0.95))

	var bat_pct := float(st.get("bateria_pct", 96.0))
	var bat_v := float(st.get("bateria_v", 24.4))
	_actualizar_tarjeta_motor("bateria", "%.1f V" % bat_v, bat_pct, "Carga: %d%% · %s" % [int(round(bat_pct)), "Alternador cargando" if encendido else "En reposo"])

	var ac_pct := float(st.get("aceite_pct", 92.0))
	var ac_psi := float(st.get("aceite_psi", 0.0))
	_actualizar_tarjeta_motor("aceite", "%d%%" % int(round(ac_pct)), ac_pct, "Presion: %d PSI · %s" % [int(round(ac_psi)), "Normal" if ac_pct >= 50.0 else "Nivel bajo"])

	var ref_pct := float(st.get("refrigerante_pct", 95.0))
	var temp_c := float(st.get("temperatura_c", 85.0))
	_actualizar_tarjeta_motor("refrigerante", "%d%%" % int(round(ref_pct)), ref_pct, "Temp. motor: %d C · %s" % [int(round(temp_c)), "Sobrecalentamiento" if temp_c > 103.0 else "Temperatura optima"])

	var agua_pct := float(st.get("agua_pct", 94.0))
	_actualizar_tarjeta_motor("agua", "%d%%" % int(round(agua_pct)), agua_pct, "Deposito limpio · Nivel operativo")

	var comb_l := float(st.get("combustible_l", 400.0))
	var comb_max := maxf(1.0, float(st.get("combustible_max_l", 400.0)))
	var comb_pct := (comb_l / comb_max) * 100.0
	_actualizar_tarjeta_motor("combustible", "%d L" % int(round(comb_l)), comb_pct, "Capacidad: %d L (%d%%)" % [int(round(comb_max)), int(round(comb_pct))])

	var mec_pct := float(st.get("estado_mecanico_pct", 98.0))
	var danado: bool = bool(st.get("danado", false))
	_actualizar_tarjeta_motor("mecanico", "%d%%" % int(round(mec_pct)), mec_pct, "Falla detectada: %s" % str(st.get("falla", "Mecanica")) if danado else ("Ventilador y correas girando" if encendido else "Correas y turbo en buen estado"))


func abrir_estado_motor() -> void:
	if not _capo_abierto:
		return
	_construir_ui_estado_motor()
	_motor_panel_abierto = true
	_motor_mouse_previo = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refrescar_ui_estado_motor()
	if is_instance_valid(_canvas_estado_motor):
		_canvas_estado_motor.visible = true
	if is_instance_valid(_panel_estado_motor):
		_panel_estado_motor.scale = Vector2(0.92, 0.92)
		_panel_estado_motor.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_panel_estado_motor, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_estado_motor, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cerrar_estado_motor() -> void:
	_motor_panel_abierto = false
	if is_instance_valid(_canvas_estado_motor):
		_canvas_estado_motor.visible = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = _motor_mouse_previo

