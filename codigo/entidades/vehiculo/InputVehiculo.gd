# input_vehiculo.gd - Sistema Central de Conducción Profesional
# Maneja: Aceleración, Frenado, Dirección, Freno de Mano, Marchas, Splitter y Range
extends Node

# ════════════════════════════════════════════════════════════════════════════
# VARIABLES DE ESTADO (LECTURA PÚBLICA)
# ════════════════════════════════════════════════════════════════════════════
var conduciendo: bool = false
var motor_encendido: bool = false
var combustible: float = 100.0 : set = _set_combustible

# Valores procesados para los componentes
var gas: float = 0.0
var freno: float = 0.0
var direccion: float = 0.0
var freno_mano: bool = false
var freno_motor: bool = false
var plumillas: bool = false
var embrague: float = 0.0 # Simulación de acople de torque

# Transmisión
enum Marcha { PARQUEO, REVERSA, NEUTRO, DRIVE }
var marcha_actual: Marcha = Marcha.NEUTRO
var marcha: String = "N"
const MARCHAS_DISPLAY := ["P", "R", "N", "D"]

# Multiplicadores para Camiones Pesados
var multiplicador_rango: bool = false
var multiplicador_splitter: bool = false

# ════════════════════════════════════════════════════════════════════════════
# CONFIGURACIÓN DE SIMULACIÓN
# ════════════════════════════════════════════════════════════════════════════
@export_group("Sensibilidad Mecánica")
@export var suavizado_direccion: float = 10.0
@export var suavizado_pedales: float = 3.5
@export var suavizado_teclado: float = 1.2
@export var retorno_volante: float = 3.5

@export_group("Seguridad")
@export var velocidad_segura_cambio: float = 8.0 # km/h para pasar de D a R

@export_group("Transmisión")
@export var habilitar_marcha_input: bool = false

@export_group("Perfil PC (Independiente de Móvil)")
@export var pc_suavizado_direccion: float = 12.0
@export var pc_suavizado_acelerador: float = 5.5
@export var pc_suavizado_freno: float = 7.5
@export var pc_retorno_volante: float = 5.5
@export var pc_sensibilidad_velocidad: bool = true
@export var pc_usar_gamepad: bool = true
@export var pc_deadzone_gamepad: float = 0.12

# ════════════════════════════════════════════════════════════════════════════
# VARIABLES INTERNAS DE PROCESAMIENTO
# ════════════════════════════════════════════════════════════════════════════
var _gas_target: float = 0.0
var _freno_target: float = 0.0
var _dir_target: float = 0.0
var _gas_teclado: float = 0.0
var _freno_teclado: float = 0.0
var _freno_mano_temporal_pc: bool = false
var _pc_freno_mano_prev_estado: bool = false
var _pc_tecla_prev: Dictionary = {}
var _sm_cache: Node = null
var velocidad_actual_kmh: float = 0.0 # Sincronizado desde el RigidBody
var modo_tactil_activo: bool = false

func _es_modo_pc() -> bool:
	if not is_instance_valid(_sm_cache) and is_inside_tree():
		_sm_cache = get_node_or_null("/root/SettingsManager")
	return is_instance_valid(_sm_cache) and bool(_sm_cache.get("modo_pc"))

func _en_campo_texto() -> bool:
	var vp := get_viewport()
	if not vp:
		return false
	var focus := vp.gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit

func _pc_just_pressed_key(key: Key) -> bool:
	var down := Input.is_physical_key_pressed(key)
	var was: bool = bool(_pc_tecla_prev.get(key, false))
	_pc_tecla_prev[key] = down
	return down and not was

# ════════════════════════════════════════════════════════════════════════════
# CICLO DE PROCESAMIENTO
# ════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if not conduciendo:
		_reset_inputs_instant()
		return
	
	if _es_modo_pc():
		_procesar_entradas_pc(delta)
		return
	
	# Entrada de teclado básica (modo normal/móvil intacto)
	_procesar_entradas_raw()
	# Cálculo de suavizado y física
	_aplicar_suavizado(delta)

func _procesar_entradas_pc(delta: float) -> void:
	if _en_campo_texto():
		_gas_teclado = move_toward(_gas_teclado, 0.0, pc_suavizado_acelerador * delta)
		_freno_teclado = move_toward(_freno_teclado, 0.0, pc_suavizado_freno * delta)
		_dir_target = move_toward(_dir_target, 0.0, pc_retorno_volante * delta)
		direccion = lerpf(direccion, _dir_target, clampf(pc_suavizado_direccion * delta, 0.0, 1.0))
		gas = _gas_teclado if motor_encendido and combustible > 0 else 0.0
		freno = _freno_teclado
		return

	# 1. Encendido manual (N)
	if Input.is_action_just_pressed("encender_motor"):
		if marcha_actual <= Marcha.NEUTRO:
			motor_encendido = not motor_encendido

	# 2. Dirección (WASD + Flechas + Gamepad analógico opcional)
	var dir_raw: float = 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir_raw -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir_raw += 1.0

	var usando_gamepad_dir: bool = false
	if pc_usar_gamepad and not Input.get_connected_joypads().is_empty():
		var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(joy_x) > pc_deadzone_gamepad:
			var signo: float = signf(joy_x)
			var norm: float = (absf(joy_x) - pc_deadzone_gamepad) / maxf(1.0 - pc_deadzone_gamepad, 0.001)
			dir_raw = signo * pow(clampf(norm, 0.0, 1.0), 1.35)
			usando_gamepad_dir = true

	modo_tactil_activo = false
	var vel_abs: float = absf(velocidad_actual_kmh)
	var factor_vel: float = 1.0
	if pc_sensibilidad_velocidad and not usando_gamepad_dir:
		# A alta velocidad suaviza el giro y evita coletazos bruscos con teclado
		factor_vel = lerpf(1.0, 0.42, clampf((vel_abs - 25.0) / 115.0, 0.0, 1.0))

	if absf(dir_raw) > 0.01:
		var objetivo_dir: float = dir_raw * factor_vel
		_dir_target = clampf(objetivo_dir, -1.0, 1.0)
	else:
		var retorno: float = pc_retorno_volante * lerpf(1.0, 1.35, clampf(vel_abs / 100.0, 0.0, 1.0))
		_dir_target = move_toward(_dir_target, 0.0, retorno * delta)

	var vel_suav_dir: float = pc_suavizado_direccion * (1.25 if usando_gamepad_dir else factor_vel)
	direccion = lerpf(direccion, _dir_target, clampf(vel_suav_dir * delta, 0.0, 1.0))

	# 3. Acelerador y freno (WASD + Flechas + Gatillos Gamepad)
	var gas_raw: float = 1.0 if (Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)) else 0.0
	var freno_raw: float = 1.0 if (Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) else 0.0

	if pc_usar_gamepad and not Input.get_connected_joypads().is_empty():
		var trig_gas: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
		var trig_freno: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
		if trig_gas > 0.05:
			gas_raw = maxf(gas_raw, clampf(trig_gas, 0.0, 1.0))
		if trig_freno > 0.05:
			freno_raw = maxf(freno_raw, clampf(trig_freno, 0.0, 1.0))

	_gas_teclado = move_toward(_gas_teclado, gas_raw, (pc_suavizado_acelerador if gas_raw > _gas_teclado else pc_suavizado_acelerador * 1.4) * delta)
	_freno_teclado = move_toward(_freno_teclado, freno_raw, (pc_suavizado_freno if freno_raw > _freno_teclado else pc_suavizado_freno * 1.5) * delta)

	var crucero_on: bool = bool(get_meta("crucero_activo", false))
	var gas_efectivo: float = maxf(_gas_teclado, _gas_target) if crucero_on else _gas_teclado
	gas = (gas_efectivo if motor_encendido and combustible > 0 else 0.0)
	freno = _freno_teclado

	# 4. Freno de mano (B toggle + Espacio momentáneo mientras se mantiene)
	if Input.is_action_just_pressed("freno_mano"):
		freno_mano = not freno_mano
		_freno_mano_temporal_pc = false

	var space_down: bool = Input.is_physical_key_pressed(KEY_SPACE)
	if space_down and not _freno_mano_temporal_pc:
		_pc_freno_mano_prev_estado = freno_mano
		_freno_mano_temporal_pc = true
		freno_mano = true
	elif not space_down and _freno_mano_temporal_pc:
		_freno_mano_temporal_pc = false
		freno_mano = _pc_freno_mano_prev_estado

	# 5. Marchas directas PC: 1=P, 2=R, 3=N, 4=D (con protección D<->R en movimiento)
	if _pc_just_pressed_key(KEY_1):
		if vel_abs <= velocidad_segura_cambio:
			set_marcha_enum(Marcha.PARQUEO)
			freno_mano = true
	elif _pc_just_pressed_key(KEY_2):
		if marcha_actual != Marcha.DRIVE or vel_abs <= velocidad_segura_cambio:
			set_marcha_enum(Marcha.REVERSA)
			if not _freno_mano_temporal_pc:
				freno_mano = false
	elif _pc_just_pressed_key(KEY_3):
		set_marcha_enum(Marcha.NEUTRO)
	elif _pc_just_pressed_key(KEY_4):
		if marcha_actual != Marcha.REVERSA or vel_abs <= velocidad_segura_cambio:
			set_marcha_enum(Marcha.DRIVE)
			if not _freno_mano_temporal_pc:
				freno_mano = false

	# 6. Embrague automático suave
	if gas > 0.1 and puede_moverse():
		embrague = lerpf(embrague, 1.0, clampf(5.5 * delta, 0.0, 1.0))
	else:
		embrague = lerpf(embrague, 0.0, clampf(7.5 * delta, 0.0, 1.0))

func _procesar_entradas_raw() -> void:
	# Encendido manual
	if Input.is_action_just_pressed("encender_motor"):
		if marcha_actual <= Marcha.NEUTRO:
			motor_encendido = !motor_encendido
	
	# Dirección
	var dir_keyboard = Input.get_axis("izquierda", "derecha")
	if abs(dir_keyboard) > 0.02:
		modo_tactil_activo = false
		_dir_target = dir_keyboard
	
	# Pedales (PC)
	var tecla_gas = Input.get_action_strength("acelerar")
	_gas_teclado = lerp(_gas_teclado, tecla_gas, suavizado_teclado * get_process_delta_time())
	_gas_target = max(_gas_target, _gas_teclado)
	_freno_target = max(_freno_target, Input.get_action_strength("frenar"))
	
	# Freno de mano (Toggle por teclado con tecla B sin sobrescribir el estado del botón táctil)
	if Input.is_action_just_pressed("freno_mano"):
		freno_mano = not freno_mano
	# Cambios de marcha rápidos (PC)
	# Soportar nombres antiguos y nuevos de acción por compatibilidad
	if habilitar_marcha_input:
		if Input.is_action_just_pressed("subir_marcha") or Input.is_action_just_pressed("marcha_arriba"):
			cambiar_marcha_relativa(1)
		if Input.is_action_just_pressed("bajar_marcha") or Input.is_action_just_pressed("marcha_abajo"):
			cambiar_marcha_relativa(-1)

func _aplicar_suavizado(delta: float) -> void:
	# 1. Dirección con inercia
	direccion = lerp(direccion, _dir_target, suavizado_direccion * delta)
	if not modo_tactil_activo:
		_dir_target = move_toward(_dir_target, 0.0, retorno_volante * delta)
	
	# 2. Pedales (Si no hay motor o gasolina, el gas muere)
	var limite_gas = _gas_target if motor_encendido and combustible > 0 else 0.0
	gas = limite_gas
	freno = _freno_target
	
	# 3. Decaimiento natural de objetivos (para soltar teclas)
	_gas_target = move_toward(_gas_target, 0.0, delta * 2.0)
	_freno_target = move_toward(_freno_target, 0.0, delta * 2.0)
	
	# 4. Embrague automático: Simula la entrega de potencia progresiva
	if gas > 0.1 and puede_moverse():
		embrague = lerp(embrague, 1.0, 4.0 * delta)
	else:
		embrague = lerp(embrague, 0.0, 6.0 * delta)

# ════════════════════════════════════════════════════════════════════════════
# API PÚBLICA - MÓVIL Y BOTONES
# ════════════════════════════════════════════════════════════════════════════

func set_dir(v: float) -> void: _dir_target = clamp(v, -1.0, 1.0)
func set_direccion(v: float) -> void: _dir_target = clamp(v, -1.0, 1.0)

func set_direccion_tactil(v: float) -> void:
	modo_tactil_activo = true
	_dir_target = clamp(v, -1.0, 1.0)
	direccion = _dir_target

func set_gas(v: float) -> void:
	_gas_target = clamp(v, 0.0, 1.0)

func set_freno(v: float) -> void:
	_freno_target = clamp(v, 0.0, 1.0)

func set_fmano(estado: bool) -> void:
	freno_mano = estado

func centrar_direccion() -> void:
	# Forzar centrado inmediato del volante desde UI
	modo_tactil_activo = false
	_dir_target = 0.0
	direccion = 0.0

func liberar_direccion_tactil() -> void:
	# Llamado por controles táctiles al soltar el toque.
	modo_tactil_activo = false
	_dir_target = direccion

func set_marcha_enum(nueva: Marcha) -> void:
	if nueva != marcha_actual:
		_gas_target = 0.0
		_gas_teclado = 0.0
		gas = 0.0
	marcha_actual = nueva
	marcha = MARCHAS_DISPLAY[nueva]

func cambiar_marcha_relativa(dir: int) -> void:
	var nueva_idx = clamp(marcha_actual + dir, 0, Marcha.DRIVE)
	set_marcha_enum(nueva_idx as Marcha)

# ════════════════════════════════════════════════════════════════════════════
# HELPERS DE LÓGICA
# ════════════════════════════════════════════════════════════════════════════
func puede_moverse() -> bool:
	return motor_encendido and (marcha_actual == Marcha.DRIVE or marcha_actual == Marcha.REVERSA)

func esta_en_reversa() -> bool: return marcha_actual == Marcha.REVERSA

func _set_combustible(val: float) -> void:
	combustible = clamp(val, 0.0, 100.0)
	if combustible <= 0: motor_encendido = false

func _reset_inputs_instant() -> void:
	gas = 0.0; freno = 0.0; direccion = 0.0
	_gas_target = 0.0; _freno_target = 0.0; _dir_target = 0.0
	_gas_teclado = 0.0; _freno_teclado = 0.0
	_freno_mano_temporal_pc = false
	_pc_tecla_prev.clear()
	modo_tactil_activo = false
	freno_mano = true
	freno_motor = false

func start_driving() -> void:
	conduciendo = true
	# Entrar en neutro; el jugador arranca el motor con BtnCorriente
	set_marcha_enum(Marcha.NEUTRO)
	motor_encendido = false
	freno_mano = true

func stop_driving() -> void:
	conduciendo = false
	motor_encendido = false
	_reset_inputs_instant()