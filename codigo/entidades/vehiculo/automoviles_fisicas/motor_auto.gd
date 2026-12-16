# motor_auto.gd - Motor y transmisión independiente para automóviles turismos
extends Node3D

# --- Parámetros de Configuración del Motor ---
@export var fuerza_aceleracion_auto: float = 1050.0
@export var rpm_limite_auto: float = 6200.0
@export var rpm_idle: float = 800.0
@export var velocidad_maxima_kmh: float = 160.0
@export var tiempo_cambio: float = 0.24

@export_group("Combustible y Telemetria")
@export var capacidad_combustible_l: float = 42.0
@export var nivel_combustible_l: float = 42.0

# --- Referencias a Componentes ---
var coche: RigidBody3D = null
var rpm_logic: Node = null

# --- Variables de Estado Interno ---
var gas_suavizado: float = 0.0
var rpm_motor: float = 800.0
var fuerza_ruedas: float = 0.0
var _current_gear: int = 0
var current_gear: int:
	get:
		return _current_gear
var _shifting: bool = false
var _shift_timer: float = 0.0
var _recover_timer: float = 0.0
var _sonidos_ref: Node = null

# --- Telemetría de Diagnóstico (estilo T800) ---
var temperatura_motor: float = 88.0
var bateria_porcentaje: float = 96.0
var bateria_voltaje: float = 12.6
var nivel_aceite: float = 94.0
var presion_aceite_psi: float = 0.0
var nivel_agua: float = 95.0
var nivel_refrigerante: float = 96.0
var estado_mecanico: float = 98.0
var motor_danado: bool = false
var tipo_falla: String = ""

func _ready() -> void:
	coche = get_parent()
	rpm_logic = get_node_or_null("ControladorRPM")
	if not rpm_logic and coche:
		rpm_logic = coche.find_child("ControladorRPM", true, false)
	_sonidos_ref = get_node_or_null("Sonidos")
	_sincronizar_config_motor()


func _sincronizar_config_motor() -> void:
	if coche and "config" in coche and coche.get("config") != null:
		var veh_cfg: Resource = coche.get("config")
		var m_cfg = veh_cfg.get("motor_config") if veh_cfg.has_method("get") else null
		if m_cfg != null:
			var r_min = m_cfg.get("rpm_minimas")
			var r_max = m_cfg.get("rpm_maximas")
			var v_max = m_cfg.get("velocidad_maxima_kmh")
			if r_min != null:
				rpm_idle = float(r_min)
			if r_max != null:
				rpm_limite_auto = float(r_max)
			if v_max != null:
				velocidad_maxima_kmh = maxf(float(v_max), 40.0)
	rpm_motor = rpm_idle
	if rpm_logic and rpm_logic.has_method("configurar_limites_motor"):
		rpm_logic.call("configurar_limites_motor", rpm_idle, rpm_limite_auto)

func _physics_process(delta: float) -> void:
	if not coche:
		return

	var iv = _get_iv()
	if not coche.activo:
		var enc_fuera: bool = false
		if "motor_encendido_vehiculo" in coche:
			enc_fuera = bool(coche.get("motor_encendido_vehiculo")) and nivel_combustible_l > 0.0
		var rpm_fuera: float = rpm_idle if enc_fuera else 0.0
		rpm_motor = lerpf(rpm_motor, rpm_fuera, delta * 8.0)
		fuerza_ruedas = 0.0
		_actualizar_telemetria_diagnostico(delta, enc_fuera, 0.0)
		if enc_fuera and nivel_combustible_l > 0.0:
			nivel_combustible_l = maxf(0.0, nivel_combustible_l - 0.00025 * delta)
		return

	# Lectura centralizada de entradas desde el singleton del juego
	var pedal_raw: float = 0.0
	var freno_raw: float = 0.0
	var marcha_pedida = 0
	var encendido: bool = true
	if iv:
		pedal_raw = clampf(iv.get("gas"), 0.0, 1.0)
		freno_raw = clampf(iv.get("freno"), 0.0, 1.0)
		marcha_pedida = iv.get("marcha_actual")
		encendido = (iv.get("motor_encendido") == true) and nivel_combustible_l > 0.0

	# Suavizado de gas ágil: sube progresivo y corta rápido al soltar el pedal
	var tasa_gas: float = 5.5 if pedal_raw >= gas_suavizado else 8.0
	gas_suavizado = move_toward(gas_suavizado, pedal_raw, delta * tasa_gas)

	# Cálculo de la velocidad del vehículo
	var vel_local = coche.global_transform.basis.inverse() * coche.linear_velocity
	var speed_ms = -vel_local.z
	var speed_kmh = abs(speed_ms) * 3.6

	# Selección de marchas automáticas
	var en_drive: bool = false
	var en_reversa: bool = false
	if iv:
		en_drive = (marcha_pedida == iv.get("Marcha").DRIVE)
		en_reversa = (marcha_pedida == iv.get("Marcha").REVERSA)
	var en_neutro = not en_drive and not en_reversa

	if _recover_timer > 0.0:
		_recover_timer -= delta
		if _recover_timer <= 0.0 and is_instance_valid(_sonidos_ref) and _sonidos_ref.has_method("set_recovering"):
			_sonidos_ref.call("set_recovering", false)

	if _shifting:
		_shift_timer -= delta
		if _shift_timer <= 0.0:
			_shifting = false
			_recover_timer = 0.22
			if is_instance_valid(_sonidos_ref):
				if _sonidos_ref.has_method("set_shifting"):
					_sonidos_ref.call("set_shifting", false)
				if _sonidos_ref.has_method("set_recovering"):
					_sonidos_ref.call("set_recovering", true)

	if not en_drive and speed_kmh < 2.0:
		_current_gear = 0

	# Transmisión de 5 marchas escalada a la velocidad máxima del vehículo
	var escala_vel: float = velocidad_maxima_kmh / 160.0
	var velocidades_cambio := [
		0.0,
		24.0 * escala_vel,
		50.0 * escala_vel,
		82.0 * escala_vel,
		118.0 * escala_vel,
		velocidad_maxima_kmh
	]
	if en_drive and encendido and not _shifting:
		var target_g = _current_gear
		if gas_suavizado > 0.08 and speed_kmh > velocidades_cambio[_current_gear + 1] and _current_gear < 4:
			target_g += 1
		elif speed_kmh < velocidades_cambio[_current_gear] * 0.78 and _current_gear > 0:
			target_g -= 1

		if target_g != _current_gear:
			_current_gear = target_g
			_shifting = true
			_shift_timer = tiempo_cambio
			_recover_timer = 0.0
			if is_instance_valid(_sonidos_ref):
				if _sonidos_ref.has_method("set_recovering"):
					_sonidos_ref.call("set_recovering", false)
				if _sonidos_ref.has_method("set_shifting"):
					_sonidos_ref.call("set_shifting", true)
				if _sonidos_ref.has_method("reproducir_cambio"):
					var r_norm := clampf((rpm_motor - rpm_idle) / maxf(rpm_limite_auto - rpm_idle, 1.0), 0.0, 1.0)
					_sonidos_ref.call("reproducir_cambio", _current_gear + 1, 5, gas_suavizado, r_norm)

	# Cálculo de fuerza de empuje longitudinal (corte breve durante el cambio de marcha)
	fuerza_ruedas = 0.0
	if encendido and not en_neutro and not _shifting:
		if en_reversa:
			fuerza_ruedas = -fuerza_aceleracion_auto * 0.8 * gas_suavizado
		else:
			var mult_marcha = lerpf(1.0, 0.40, float(_current_gear) / 4.0)
			fuerza_ruedas = fuerza_aceleracion_auto * gas_suavizado * mult_marcha

	# Simulación de revoluciones del motor
	var rpm_obj: float = 0.0
	if encendido:
		rpm_obj = rpm_idle
		if en_neutro:
			rpm_obj = rpm_idle + gas_suavizado * (rpm_limite_auto - rpm_idle)
		elif _shifting:
			rpm_obj = rpm_idle + (rpm_limite_auto - rpm_idle) * 0.24
		else:
			if en_reversa:
				rpm_obj = rpm_idle + clampf(speed_kmh / 35.0, 0.0, 1.0) * (rpm_limite_auto - rpm_idle)
			else:
				var vel_ini: float = velocidades_cambio[_current_gear] * (0.0 if _current_gear == 0 else 0.72)
				var rango_vel: float = maxf(velocidades_cambio[_current_gear + 1] - vel_ini, 1.0)
				var progreso: float = clampf((speed_kmh - vel_ini) / rango_vel, 0.0, 1.0)
				var piso_rpm: float = 0.05 if _current_gear == 0 else 0.28
				var carga_gas: float = gas_suavizado * 0.22
				rpm_obj = rpm_idle + clampf(piso_rpm + (1.0 - piso_rpm) * progreso + carga_gas, 0.0, 1.0) * (rpm_limite_auto - rpm_idle)

		# Limitador de RPM
		if rpm_obj >= rpm_limite_auto - 100.0:
			rpm_obj = rpm_limite_auto - 200.0 if (Time.get_ticks_msec() / 50) % 2 == 0 else rpm_limite_auto

	var vel_rpm: float = 18.0 if (en_neutro and rpm_obj < rpm_motor) else 12.0
	rpm_motor = lerpf(rpm_motor, rpm_obj, clampf(delta * vel_rpm, 0.0, 1.0))

	if encendido and nivel_combustible_l > 0.0:
		var tasa_consumo: float = 0.00025 + gas_suavizado * 0.0022
		nivel_combustible_l = maxf(0.0, nivel_combustible_l - tasa_consumo * delta)
		if iv and "combustible" in iv:
			iv.combustible = (nivel_combustible_l / maxf(capacidad_combustible_l, 1.0)) * 100.0

	_actualizar_telemetria_diagnostico(delta, encendido, gas_suavizado)
	
	if rpm_logic and rpm_logic.has_method("set_rpm"):
		rpm_logic.call("set_rpm", rpm_motor, delta)

func danar_motor() -> void:
	motor_danado = true

func reparar_motor() -> void:
	motor_danado = false
	tipo_falla = ""
	temperatura_motor = 88.0
	estado_mecanico = 98.0

func provocar_falla(tipo: String = "mecanica") -> void:
	motor_danado = true
	tipo_falla = tipo

func _actualizar_telemetria_diagnostico(delta: float, encendido: bool, pedal: float) -> void:
	if encendido:
		var rpm_f := clampf((rpm_motor - rpm_idle) / maxf(rpm_limite_auto - rpm_idle, 1.0), 0.0, 1.0)
		var temp_obj := lerpf(86.0, 96.0, clampf(pedal * 0.65 + rpm_f * 0.35, 0.0, 1.0))
		if motor_danado:
			temp_obj += 16.0
		temperatura_motor = move_toward(temperatura_motor, temp_obj, delta * 0.9)
		bateria_porcentaje = minf(100.0, bateria_porcentaje + delta * 0.12)
		bateria_voltaje = lerpf(bateria_voltaje, 14.1 + rpm_f * 0.3, clampf(delta * 4.0, 0.0, 1.0))
		var psi_obj := lerpf(36.0, 58.0, rpm_f) * clampf(nivel_aceite / 100.0, 0.3, 1.0)
		if motor_danado:
			psi_obj *= 0.6
		presion_aceite_psi = lerpf(presion_aceite_psi, psi_obj, clampf(delta * 5.0, 0.0, 1.0))
		nivel_aceite = maxf(10.0, nivel_aceite - delta * 0.0008 * (1.0 + rpm_f))
		nivel_refrigerante = maxf(15.0, nivel_refrigerante - delta * (0.004 if motor_danado else 0.0004))
		estado_mecanico = maxf(25.0, estado_mecanico - delta * (0.08 if motor_danado else 0.0005))
	else:
		temperatura_motor = move_toward(temperatura_motor, 34.0, delta * 0.15)
		bateria_voltaje = lerpf(bateria_voltaje, 12.1 + (bateria_porcentaje / 100.0) * 0.6, clampf(delta * 3.0, 0.0, 1.0))
		presion_aceite_psi = move_toward(presion_aceite_psi, 0.0, delta * 35.0)

func obtener_estado_motor() -> Dictionary:
	var iv = _get_iv()
	var encendido_flag: bool = false
	if coche and not coche.activo and "motor_encendido_vehiculo" in coche:
		encendido_flag = bool(coche.get("motor_encendido_vehiculo"))
	else:
		encendido_flag = (iv != null and iv.get("motor_encendido") == true)
	var encendido: bool = (encendido_flag and nivel_combustible_l > 0.0)
	var rpm_actual: float = rpm_motor if (encendido and coche and coche.activo) else (rpm_idle if encendido else 0.0)
	var salud_colision: float = 100.0
	if coche:
		var dano_nodo := coche.get_node_or_null("SistemaDanoColision")
		if dano_nodo and dano_nodo.get("_impactos") is Array:
			salud_colision = float(maxi(0, 100 - (dano_nodo.get("_impactos") as Array).size() * 10))
	var mec_pct: float = minf(estado_mecanico, salud_colision)
	if motor_danado:
		mec_pct = minf(mec_pct, 45.0)
	return {
		"encendido": encendido,
		"rpm": rpm_actual,
		"bateria_pct": bateria_porcentaje,
		"bateria_v": bateria_voltaje,
		"aceite_pct": nivel_aceite,
		"aceite_psi": presion_aceite_psi,
		"agua_pct": nivel_agua,
		"refrigerante_pct": nivel_refrigerante,
		"temperatura_c": temperatura_motor,
		"combustible_l": nivel_combustible_l,
		"combustible_max_l": capacidad_combustible_l,
		"estado_mecanico_pct": mec_pct,
		"danado": motor_danado or (salud_colision < 50.0),
		"falla": tipo_falla if not tipo_falla.is_empty() else ("Impacto frontal" if salud_colision < 50.0 else ""),
	}

func _get_iv() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/InputVehiculo")
	return null
