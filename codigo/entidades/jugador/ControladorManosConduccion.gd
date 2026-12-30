# ControladorManosConduccion.gd
# SkeletonModifier3D con IK analítico de 2 huesos (Hombro -> Codo -> Muñeca) para conducción realista:
# - Se acopla con precisión milimétrica a los Marker3D del volante (AgarreManoIzq, AgarreManoDer) y palanca (AgarrePalanca).
# - Animación realista "mano sobre mano" (hand-over-hand) para giros de múltiples vueltas (hasta 720°+).
# - Lleva la mano derecha a la palanca de cambios al cambiar de marcha (1..10, N/D/R) y regresa al volante.
# - Oculta únicamente cabeza/cabello/sombrero en cámara interna 1P y muestra el cuerpo completo en 3P.
class_name ControladorManosConduccion
extends SkeletonModifier3D

enum EstadoManoDerecha {
	VOLANTE,
	YENDO_A_PALANCA,
	EN_PALANCA,
	VOLVIENDO_A_VOLANTE,
	YENDO_A_CLAXON,
	EN_CLAXON,
	VOLVIENDO_DE_CLAXON,
}

@export_group("Ajustes de Agarre y Animación")
## Distancia desde la muñeca hacia atrás para que la palma/dedos envuelvan el aro del volante sin atravesarlo
@export var offset_muneca_volante: float = 0.098
## Distancia desde la muñeca para apoyar la palma sobre el pomo de la palanca
@export var offset_muneca_palanca: float = 0.078
## Duración del movimiento de reacomodo de mano en el volante (segundos)
@export var duracion_reagarre: float = 0.28
## Pausa mínima antes de volver a la posición de reposo al enderezar
@export var cooldown_reagarre: float = 0.25
## Elevación hacia el conductor al soltar el aro durante el reacomodo (metros)
@export var altura_arco_reagarre: float = 0.072

@export_group("Animación de Palanca de Cambios")
## Duración del viaje de la mano derecha desde el volante hasta la palanca
@export var duracion_ida_palanca: float = 0.28
## Tiempo mínimo sosteniendo la palanca al cambiar de marcha
@export var duracion_hold_palanca_min: float = 0.36
## Duración del regreso de la mano derecha desde la palanca al volante
@export var duracion_vuelta_volante: float = 0.32
## Elevación en arco para no atravesar el aro del volante al ir a la palanca
@export var altura_arco_palanca: float = 0.068

@export_group("Animación de Claxon (Bocina)")
## Duración del viaje de la mano derecha hacia el centro del volante al pitar
@export var duracion_ida_claxon: float = 0.13
## Tiempo mínimo presionando el claxon para que se aprecie incluso en pitazos cortos
@export var duracion_hold_claxon_min: float = 0.22
## Duración del regreso al aro del volante tras soltar el claxon
@export var duracion_vuelta_claxon: float = 0.20
## Distancia de muñeca respecto al centro del claxon
@export var offset_muneca_claxon: float = 0.065
## Apertura de mano al presionar el claxon (palma abierta sobre el centro)
@export_range(0.0, 1.0, 0.02) var apertura_en_claxon: float = 0.78

@export_group("Realismo Corporal")
## Inclinación sutil del torso al girar y al alcanzar la palanca
@export var habilitar_inclinacion_torso: bool = true
## Relajación y apertura realista de dedos alrededor del aro del volante y al girar
@export var habilitar_apertura_dedos: bool = true
## Apertura base de dedos al sujetar el volante (abiertos en "C" abrazando el grosor del aro)
@export_range(0.0, 1.0, 0.02) var apertura_base_volante: float = 0.65
## Apertura extra de dedos en cualquier giro (corto o largo, en ambas manos)
@export_range(0.0, 0.6, 0.02) var apertura_extra_giro: float = 0.32
## Apertura máxima al soltar el volante para reacomodo o viaje a la palanca
@export_range(0.0, 1.0, 0.02) var apertura_soltar_mano: float = 1.0
## Apertura de dedos al sujetar el pomo de la palanca de cambios
@export_range(0.0, 1.0, 0.02) var apertura_en_palanca: float = 0.68

var _activo: bool = false
var _jugador: Node3D = null
var _modelo: Node3D = null
var _skeleton: Skeleton3D = null
var _ik_izq_legacy: SkeletonIK3D = null
var _ik_der_legacy: SkeletonIK3D = null

var _vehiculo: Node3D = null
var _volante: Node3D = null
var _motor: Node = null
var _sonidos: Node = null
var _cam_interna: Camera3D = null
var _marker_izq: Marker3D = null
var _marker_der: Marker3D = null
var _marker_palanca: Marker3D = null
var _marker_claxon: Marker3D = null

# Transformaciones objetivo actuales en espacio global
var _target_izq_xf: Transform3D = Transform3D.IDENTITY
var _target_der_xf: Transform3D = Transform3D.IDENTITY

# Índices de huesos del rig humanoide
var _upper_l: int = -1
var _forearm_l: int = -1
var _hand_l: int = -1
var _upper_r: int = -1
var _forearm_r: int = -1
var _hand_r: int = -1
var _chest_idx: int = -1
var _dedos_izq_prox: Array[int] = []
var _dedos_izq_dist: Array[int] = []
var _dedos_der_prox: Array[int] = []
var _dedos_der_dist: Array[int] = []

# Dinámica de giro del volante para apertura natural de manos
var _angulo_volante_previo: float = 0.0
var _factor_giro_suave: float = 0.0
var _apertura_izq_actual: float = 0.28
var _apertura_der_actual: float = 0.28

# Geometría calibrada del volante en espacio local del volante (pose base)
var _eje_volante_local: Vector3 = Vector3(1, 0, 0)
var _radio_izq_local: Vector3 = Vector3(0, 0.119, 0.444)
var _radio_der_local: Vector3 = Vector3(0, 0.119, -0.444)
var _signo_eje_clock: float = 1.0
var _tiene_markers_volante: bool = false

# Estado de reacomodo en arco superior para cada mano
var _offset_ang_izq: float = 0.0
var _offset_ang_der: float = 0.0
var _regrip_izq_activo: bool = false
var _regrip_izq_t: float = 0.0
var _regrip_izq_desde_reloj: float = 0.0
var _regrip_izq_hacia_reloj: float = 0.0
var _regrip_izq_a_reposo: bool = false

var _regrip_der_activo: bool = false
var _regrip_der_t: float = 0.0
var _regrip_der_desde_reloj: float = 0.0
var _regrip_der_hacia_reloj: float = 0.0
var _regrip_der_a_reposo: bool = false
var _regrip_cooldown_timer: float = 0.0

# Estado de la palanca de cambios y claxon (mano derecha)
var _estado_der: EstadoManoDerecha = EstadoManoDerecha.VOLANTE
var _palanca_t: float = 0.0
var _palanca_hold_timer: float = 0.0
var _claxon_hold_timer: float = 0.0
var _pitando_previo: bool = false
var _palanca_origen_local_veh: Vector3 = Vector3.ZERO
var _palanca_origen_basis_veh: Basis = Basis.IDENTITY
var _marcha_ui_previa: String = ""
var _gear_motor_previo: int = -1

# Suavizado de postura y visibilidad de cabeza
var _cabeza_oculta_actual: bool = false
var _nodos_cabeza_visibilidad_prev: Dictionary = {}
var _torso_lean_actual: Vector2 = Vector2.ZERO


func _ready() -> void:
	# Prioridad alta: corre estrictamente DESPUÉS de volante_visual.gd y t800_setup_modular.gd
	# garantizando 0 frames de desfase entre el volante 3D y las manos del conductor.
	process_priority = 20


func _process(delta: float) -> void:
	if not _activo:
		return
	if is_instance_valid(_jugador) and is_instance_valid(_vehiculo):
		if _jugador.has_method("_manterner_en_vehiculo"):
			_jugador.call("_manterner_en_vehiculo", _vehiculo)
	actualizar(delta)


func configurar(jugador: Node3D, modelo: Node3D, skeleton: Skeleton3D, ik_izq: SkeletonIK3D = null, ik_der: SkeletonIK3D = null) -> void:
	_jugador = jugador
	_modelo = modelo
	_skeleton = skeleton
	_ik_izq_legacy = ik_izq
	_ik_der_legacy = ik_der
	active = false

	if is_instance_valid(_skeleton):
		_upper_l = _buscar_hueso(["UpperArm_L", "mixamorig_LeftArm"])
		_forearm_l = _buscar_hueso(["Forearm_L", "mixamorig_LeftForeArm"])
		_hand_l = _buscar_hueso(["Hand_L", "mixamorig_LeftHand"])
		_upper_r = _buscar_hueso(["UpperArm_R", "mixamorig_RightArm"])
		_forearm_r = _buscar_hueso(["Forearm_R", "mixamorig_RightForeArm"])
		_hand_r = _buscar_hueso(["Hand_R", "mixamorig_RightHand"])
		_chest_idx = _buscar_hueso(["Chest", "Spine2", "mixamorig_Spine2"])
		_cachear_huesos_dedos()


func activar_para_vehiculo(vehiculo: Node3D, volante: Node3D = null) -> bool:
	desactivar()
	if not is_instance_valid(vehiculo) or not is_instance_valid(_skeleton):
		return false
	if _upper_l < 0 or _forearm_l < 0 or _hand_l < 0 or _upper_r < 0 or _forearm_r < 0 or _hand_r < 0:
		return false

	_vehiculo = vehiculo
	_volante = volante if is_instance_valid(volante) else _buscar_volante(vehiculo)
	if not is_instance_valid(_volante):
		return false

	_marker_izq = _buscar_marker(_volante, ["AgarreManoIzq", "MarkerManoIzq", "ManoIzq"])
	_marker_der = _buscar_marker(_volante, ["AgarreManoDer", "MarkerManoDer", "ManoDer"])
	if not is_instance_valid(_marker_izq) or not is_instance_valid(_marker_der):
		return false

	_marker_palanca = _buscar_marker(vehiculo, ["AgarrePalanca", "MarkerPalanca", "ManoPalanca"])
	_marker_claxon = _buscar_marker(_volante, ["AgarreClaxon", "MarkerClaxon", "Claxon"])
	_motor = vehiculo.get_node_or_null("Motor")
	if not is_instance_valid(_motor):
		_motor = vehiculo.find_child("Motor", true, false)
	_sonidos = _buscar_nodo_sonidos(vehiculo)
	_cam_interna = vehiculo.find_child("Cam_Interna", true, false) as Camera3D

	# Detener IK legacy de cajas si estuviera activo
	if is_instance_valid(_ik_izq_legacy) and _ik_izq_legacy.is_running():
		_ik_izq_legacy.stop()
	if is_instance_valid(_ik_der_legacy) and _ik_der_legacy.is_running():
		_ik_der_legacy.stop()

	_calibrar_volante()

	if is_instance_valid(_motor):
		if _motor.has_signal("cambio_marcha_iniciado"):
			var cb := Callable(self, "_on_motor_cambio_marcha")
			if not _motor.cambio_marcha_iniciado.is_connected(cb):
				_motor.cambio_marcha_iniciado.connect(cb)
		if _motor.get("_current_gear") != null:
			_gear_motor_previo = int(_motor.get("_current_gear"))

	var iv := get_node_or_null("/root/InputVehiculo")
	_marcha_ui_previa = str(iv.get("marcha")) if (iv and iv.get("marcha") != null) else ""

	_offset_ang_izq = 0.0
	_offset_ang_der = 0.0
	_regrip_izq_activo = false
	_regrip_der_activo = false
	_regrip_cooldown_timer = 0.0
	_estado_der = EstadoManoDerecha.VOLANTE
	_palanca_t = 0.0
	_palanca_hold_timer = 0.0
	_claxon_hold_timer = 0.0
	_pitando_previo = false
	_torso_lean_actual = Vector2.ZERO
	_angulo_volante_previo = _obtener_angulo_volante_rad()
	_factor_giro_suave = 0.0
	_apertura_izq_actual = apertura_base_volante
	_apertura_der_actual = apertura_base_volante
	_tiene_markers_volante = true
	_activo = true
	active = true

	actualizar(0.016)
	return true


func desactivar() -> void:
	if is_instance_valid(_motor) and _motor.has_signal("cambio_marcha_iniciado"):
		var cb := Callable(self, "_on_motor_cambio_marcha")
		if _motor.cambio_marcha_iniciado.is_connected(cb):
			_motor.cambio_marcha_iniciado.disconnect(cb)

	_restaurar_visibilidad_cabeza()

	_vehiculo = null
	_volante = null
	_motor = null
	_sonidos = null
	_cam_interna = null
	_marker_izq = null
	_marker_der = null
	_marker_palanca = null
	_marker_claxon = null
	_tiene_markers_volante = false
	_activo = false
	active = false


func esta_activo() -> bool:
	return _activo and _tiene_markers_volante


func obtener_estado_mano_derecha() -> EstadoManoDerecha:
	return _estado_der


func forzar_cambio_palanca(duracion_hold: float = 0.45) -> void:
	if not _activo or not is_instance_valid(_marker_palanca):
		return
	_iniciar_movimiento_palanca(duracion_hold)


func actualizar(delta: float) -> void:
	if not _activo:
		return
	if not is_instance_valid(_vehiculo) or not is_instance_valid(_volante) or not is_instance_valid(_skeleton):
		desactivar()
		return

	var dt: float = clampf(delta, 0.001, 0.05)

	# 1. Visibilidad de cabeza en cámara interna vs externa
	_actualizar_visibilidad_cabeza_camara()

	# 2. Detectar cambios de marcha y activación del claxon (bocina)
	_detectar_cambios_marcha()
	_detectar_claxon()

	# 3. Ángulo actual y velocidad de giro del volante (abre manos incluso en giros cortos y suaves)
	var angulo_volante: float = _obtener_angulo_volante_rad()
	var vel_giro: float = absf(angulo_volante - _angulo_volante_previo) / dt
	_angulo_volante_previo = angulo_volante
	var factor_vel: float = clampf(vel_giro / 0.65, 0.0, 1.0)
	var factor_angulo: float = clampf(absf(angulo_volante) / deg_to_rad(25.0), 0.0, 1.0) * 0.85
	var factor_giro_obj: float = maxf(factor_vel, factor_angulo)
	var k_giro: float = clampf(dt * (6.5 if factor_giro_obj > _factor_giro_suave else 3.0), 0.0, 1.0)
	_factor_giro_suave = lerpf(_factor_giro_suave, factor_giro_obj, k_giro)

	# 4. Lógica de agarre tranquilo en arco superior sin cruces ni manoteo
	if _regrip_cooldown_timer > 0.0:
		_regrip_cooldown_timer = maxf(_regrip_cooldown_timer - dt, 0.0)
	_actualizar_reagarre_mano_izq(dt, angulo_volante, vel_giro)
	if _estado_der == EstadoManoDerecha.VOLANTE:
		_actualizar_reagarre_mano_der(dt, angulo_volante, vel_giro)

	# 5. Calcular objetivos globales de mano izquierda y derecha
	_target_izq_xf = _calcular_transform_en_volante(true, _obtener_offset_actual_izq(), _obtener_arco_lift_izq())
	var xf_der_volante := _calcular_transform_en_volante(false, _obtener_offset_actual_der(), _obtener_arco_lift_der())
	_target_der_xf = _actualizar_estado_mano_derecha(dt, xf_der_volante)

	# 6. Actualizar inclinación suave del torso y apertura dinámica de manos
	if habilitar_inclinacion_torso:
		var target_giro: float = clampf(angulo_volante / (PI * 1.5), -1.0, 1.0) * deg_to_rad(4.0)
		var target_palanca: float = deg_to_rad(4.5) if _estado_der != EstadoManoDerecha.VOLANTE else 0.0
		var k := clampf(dt * 7.0, 0.0, 1.0)
		_torso_lean_actual.x = lerpf(_torso_lean_actual.x, target_giro, k)
		_torso_lean_actual.y = lerpf(_torso_lean_actual.y, target_palanca, k)

	if habilitar_apertura_dedos:
		var obj_izq: float = apertura_base_volante + _factor_giro_suave * apertura_extra_giro
		if _regrip_izq_activo:
			var arco_i: float = sin(clampf(_regrip_izq_t, 0.0, 1.0) * PI)
			obj_izq = maxf(obj_izq, lerpf(apertura_base_volante, apertura_soltar_mano, arco_i))

		var obj_der: float = apertura_base_volante + _factor_giro_suave * apertura_extra_giro
		if _regrip_der_activo:
			var arco_d: float = sin(clampf(_regrip_der_t, 0.0, 1.0) * PI)
			obj_der = maxf(obj_der, lerpf(apertura_base_volante, apertura_soltar_mano, arco_d))
		elif _estado_der == EstadoManoDerecha.EN_PALANCA:
			obj_der = apertura_en_palanca
		elif _estado_der == EstadoManoDerecha.YENDO_A_PALANCA or _estado_der == EstadoManoDerecha.VOLVIENDO_A_VOLANTE:
			var arco_p: float = sin(clampf(_palanca_t, 0.0, 1.0) * PI)
			obj_der = lerpf(apertura_en_palanca, apertura_soltar_mano, arco_p)
		elif _estado_der == EstadoManoDerecha.EN_CLAXON:
			obj_der = apertura_en_claxon
		elif _estado_der == EstadoManoDerecha.YENDO_A_CLAXON or _estado_der == EstadoManoDerecha.VOLVIENDO_DE_CLAXON:
			var arco_c: float = sin(clampf(_palanca_t, 0.0, 1.0) * PI)
			obj_der = lerpf(apertura_en_claxon, apertura_soltar_mano, arco_c)

		var k_dedos: float = clampf(dt * 8.5, 0.0, 1.0)
		_apertura_izq_actual = lerpf(_apertura_izq_actual, clampf(obj_izq, 0.0, 1.0), k_dedos)
		_apertura_der_actual = lerpf(_apertura_der_actual, clampf(obj_der, 0.0, 1.0), k_dedos)

	# 7. Aplicar IK analítico de forma inmediata (sincronizado tras volante_visual y AnimationPlayer)
	_aplicar_ik_esqueleto()


## Ejecutado automáticamente por Skeleton3D en cada frame justo después de AnimationPlayer
func _process_modification_with_delta(_delta: float) -> void:
	_aplicar_ik_esqueleto()


func _process_modification() -> void:
	_aplicar_ik_esqueleto()


func _aplicar_ik_esqueleto() -> void:
	if not _activo or not is_instance_valid(_skeleton) or not is_instance_valid(_vehiculo):
		return

	# 1. Inclinación sutil del pecho antes del IK para que los hombros sigan el movimiento
	if habilitar_inclinacion_torso and _chest_idx >= 0:
		var base_rot: Quaternion = _skeleton.get_bone_pose_rotation(_chest_idx)
		var extra := Quaternion.from_euler(Vector3(
			_torso_lean_actual.y * 0.35,
			-_torso_lean_actual.y * 0.75 + _torso_lean_actual.x * 0.45,
			_torso_lean_actual.x
		))
		_skeleton.set_bone_pose_rotation(_chest_idx, base_rot * extra)

	# 2. Resolver IK analítico exacto de 2 huesos para ambos brazos
	# En Skeleton3D del jugador: +X = izquierda, -X = derecha, +Y = arriba, +Z = adelante
	var pole_izq := Vector3(0.75, -0.60, -0.25).normalized()
	var codo_palanca := 1.0 if (_estado_der == EstadoManoDerecha.YENDO_A_PALANCA or _estado_der == EstadoManoDerecha.EN_PALANCA or _estado_der == EstadoManoDerecha.VOLVIENDO_A_VOLANTE) else 0.0
	var pole_der := Vector3(lerpf(-0.75, -0.88, codo_palanca), lerpf(-0.60, -0.45, codo_palanca), -0.25).normalized()

	_resolver_ik_dos_huesos(_upper_l, _forearm_l, _hand_l, _target_izq_xf, pole_izq, true)
	_resolver_ik_dos_huesos(_upper_r, _forearm_r, _hand_r, _target_der_xf, pole_der, false)

	# 3. Relajación sutil de dedos durante reacomodo o viaje hacia la palanca
	if habilitar_apertura_dedos:
		_aplicar_relajacion_dedos()


func _resolver_ik_dos_huesos(root_idx: int, mid_idx: int, tip_idx: int, target_global_xf: Transform3D, pole_dir_local: Vector3, es_izq: bool) -> void:
	var skel_inv: Transform3D = _skeleton.global_transform.affine_inverse()
	var target_local_xf: Transform3D = skel_inv * target_global_xf
	var p_target: Vector3 = target_local_xf.origin

	var pose_root: Transform3D = _skeleton.get_bone_global_pose(root_idx)
	var pose_mid: Transform3D = _skeleton.get_bone_global_pose(mid_idx)
	var pose_tip: Transform3D = _skeleton.get_bone_global_pose(tip_idx)

	var p_root: Vector3 = pose_root.origin
	var p_mid: Vector3 = pose_mid.origin
	var p_tip: Vector3 = pose_tip.origin

	var len1: float = p_root.distance_to(p_mid)
	var len2: float = p_mid.distance_to(p_tip)
	if len1 < 0.001 or len2 < 0.001:
		return

	var vec_target: Vector3 = p_target - p_root
	var dist_raw: float = vec_target.length()
	if dist_raw < 0.001:
		return

	var dir_target: Vector3 = vec_target / dist_raw
	var dist: float = clampf(dist_raw, absf(len1 - len2) + 0.01, len1 + len2 - 0.004)

	# Ley de cosenos para ángulo en el hombro
	var cos_a: float = clampf((len1 * len1 + dist * dist - len2 * len2) / (2.0 * len1 * dist), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))

	# Dirección perpendicular del plano de flexión del codo
	var bend_dir: Vector3 = pole_dir_local - dir_target * pole_dir_local.dot(dir_target)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = Vector3.DOWN - dir_target * Vector3.DOWN.dot(dir_target)
	bend_dir = bend_dir.normalized()

	var p_mid_new: Vector3 = p_root + dir_target * (len1 * cos_a) + bend_dir * (len1 * sin_a)
	var p_tip_new: Vector3 = p_root + dir_target * dist

	# 1) Rotar UpperArm para alinear (p_mid - p_root) -> (p_mid_new - p_root) sin singularidades
	var old_u_dir: Vector3 = (p_mid - p_root).normalized()
	var new_u_dir: Vector3 = (p_mid_new - p_root).normalized()
	var q_root_delta := _quat_entre_vectores(old_u_dir, new_u_dir)
	var new_root_basis: Basis = (Basis(q_root_delta) * pose_root.basis).orthonormalized()

	# Aplicar pose global del hombro/brazo superior
	var new_root_xf := Transform3D(new_root_basis, p_root)
	_skeleton.set_bone_global_pose(root_idx, new_root_xf)

	# 2) Recalcular orientación del antebrazo tras rotar el brazo superior
	var mid_basis_after_root: Basis = (Basis(q_root_delta) * pose_mid.basis).orthonormalized()
	var old_f_dir: Vector3 = (q_root_delta * (p_tip - p_mid)).normalized()
	var new_f_dir: Vector3 = (p_tip_new - p_mid_new).normalized()
	var q_mid_delta := _quat_entre_vectores(old_f_dir, new_f_dir)
	var new_mid_basis: Basis = (Basis(q_mid_delta) * mid_basis_after_root).orthonormalized()

	# Alinear directamente la PALMA del antebrazo/mano hacia el aro del volante o pomo:
	# En personaje_humano_modular.glb: palma izquierda = +X de Forearm_L, palma derecha = -X de Forearm_R.
	# target_local_xf.basis.x contiene siempre la dirección deseada de la palma (hacia el volante/pomo).
	var palma_actual: Vector3 = new_mid_basis.x if es_izq else -new_mid_basis.x
	var palma_deseada: Vector3 = target_local_xf.basis.x
	var cur_p_proj: Vector3 = palma_actual - new_f_dir * palma_actual.dot(new_f_dir)
	var des_p_proj: Vector3 = palma_deseada - new_f_dir * palma_deseada.dot(new_f_dir)
	if cur_p_proj.length_squared() > 0.001 and des_p_proj.length_squared() > 0.001:
		cur_p_proj = cur_p_proj.normalized()
		des_p_proj = des_p_proj.normalized()
		var twist_ang: float = cur_p_proj.signed_angle_to(des_p_proj, new_f_dir)
		twist_ang = clampf(twist_ang, deg_to_rad(-85.0), deg_to_rad(85.0))
		new_mid_basis = (Basis(Quaternion(new_f_dir, twist_ang)) * new_mid_basis).orthonormalized()

	var new_mid_xf := Transform3D(new_mid_basis, p_mid_new)
	_skeleton.set_bone_global_pose(mid_idx, new_mid_xf)

	# 3) Mantener la relación natural muñeca-antebrazo de la pose Conducir (cero torsión/pellizco en la muñeca)
	var rel_hand_basis: Basis = (pose_mid.basis.inverse() * pose_tip.basis).orthonormalized()
	var new_tip_basis: Basis = (new_mid_basis * rel_hand_basis).orthonormalized()
	var new_tip_xf := Transform3D(new_tip_basis, p_tip_new)
	_skeleton.set_bone_global_pose(tip_idx, new_tip_xf)


func _quat_entre_vectores(a: Vector3, b: Vector3) -> Quaternion:
	var an := a.normalized()
	var bn := b.normalized()
	var d := an.dot(bn)
	if d > 0.9999:
		return Quaternion.IDENTITY
	if d < -0.9999:
		var perp := Vector3.UP.cross(an)
		if perp.length_squared() < 0.0001:
			perp = Vector3.RIGHT.cross(an)
		return Quaternion(perp.normalized(), PI)
	return Quaternion(an, bn)


# ==============================================================================
# CALIBRACIÓN Y GEOMETRÍA DEL VOLANTE
# ==============================================================================

func _calibrar_volante() -> void:
	_radio_izq_local = _marker_izq.position
	_radio_der_local = _marker_der.position

	if _volante.has_method("_obtener_vector_eje_activo"):
		_eje_volante_local = (_volante.call("_obtener_vector_eje_activo") as Vector3).normalized()
	else:
		var tipo_eje = _volante.get("tipo_eje")
		match tipo_eje:
			1: _eje_volante_local = Vector3(1, 0, 0)
			2: _eje_volante_local = Vector3(0, 1, 0)
			_: _eje_volante_local = Vector3(0, 0, 1)

	# Determinar el signo de rotación en coordenadas de reloj (0° = 12h arriba, -90° = 9h izq, +90° = 3h der)
	var a0 := _obtener_angulo_reloj_rad(true, 0.0)
	var a1 := _obtener_angulo_reloj_rad(true, 0.05)
	var diff := wrapf(a1 - a0, -PI, PI)
	_signo_eje_clock = 1.0 if diff >= 0.0 else -1.0


## Devuelve el ángulo en coordenadas de reloj de la mano sobre el aro del volante:
## 0° = 12 en punto (ARRIBA), -90° = 9 en punto (IZQUIERDA), +90° = 3 en punto (DERECHA), ±180° = 6 en punto (ABAJO)
func _obtener_angulo_reloj_rad(es_izq: bool, offset_ang_rad: float) -> float:
	var pos_base_local: Vector3 = _radio_izq_local if es_izq else _radio_der_local
	var pos_rot_local: Vector3 = Quaternion(_eje_volante_local, offset_ang_rad) * pos_base_local
	var pos_global: Vector3 = _volante.to_global(pos_rot_local)
	var rel: Vector3 = pos_global - _volante.global_position
	var veh_up: Vector3 = _vehiculo.global_transform.basis.y.normalized()
	var veh_right: Vector3 = _vehiculo.global_transform.basis.x.normalized()
	return atan2(rel.dot(veh_right), rel.dot(veh_up))


func _obtener_angulo_volante_rad() -> float:
	if _volante.has_method("obtener_angulo_actual_rad"):
		return float(_volante.call("obtener_angulo_actual_rad"))
	if "angulo_actual_rad" in _volante:
		return float(_volante.get("angulo_actual_rad"))
	if "rotacion_actual" in _volante:
		var ratio := float(_volante.get("steering_wheel_ratio")) if "steering_wheel_ratio" in _volante else 2.0
		return float(_volante.get("rotacion_actual")) * PI * ratio
	return 0.0


func _obtener_eje_volante_global() -> Vector3:
	if _volante.has_method("obtener_eje_giro_global"):
		return (_volante.call("obtener_eje_giro_global") as Vector3).normalized()
	return (_volante.global_transform.basis * _eje_volante_local).normalized()


func _calcular_transform_en_volante(es_izq: bool, offset_ang_rad: float, lift_m: float) -> Transform3D:
	var pos_base_local: Vector3 = _radio_izq_local if es_izq else _radio_der_local
	var q_off := Quaternion(_eje_volante_local, offset_ang_rad)
	var pos_rot_local: Vector3 = q_off * pos_base_local
	var pos_aro_global: Vector3 = _volante.to_global(pos_rot_local)

	var centro_volante: Vector3 = _volante.global_position
	var eje_normal: Vector3 = _obtener_eje_volante_global()
	var veh_back: Vector3 = _vehiculo.global_transform.basis.z.normalized()
	if eje_normal.dot(veh_back) < 0.0:
		eje_normal = -eje_normal

	var radial: Vector3 = pos_aro_global - centro_volante
	radial = radial - eje_normal * radial.dot(eje_normal)
	if radial.length_squared() < 0.0001:
		radial = -_vehiculo.global_transform.basis.x if es_izq else _vehiculo.global_transform.basis.x
	else:
		radial = radial.normalized()

	var dir_brazo: Vector3 = _obtener_dir_hombro_a_punto(es_izq, pos_aro_global)
	# Al levantar la mano en reacomodo, separar suavemente hacia afuera del aro (no hacia la cámara)
	var vector_lift: Vector3 = (radial * 0.65 + eje_normal * 0.35).normalized() * lift_m
	# Holgura real de palma/aro: retrocede sobre la muñeca y despega ligeramente hacia el conductor y hacia afuera
	# para que la palma abrace el aro sin atravesarlo en ningún ángulo de giro.
	var despeje_aro: Vector3 = eje_normal * 0.024 + radial * 0.018
	var pos_objetivo: Vector3 = pos_aro_global - dir_brazo * offset_muneca_volante + despeje_aro + vector_lift

	# Dirección deseada de la PALMA (guardada en basis.x): siempre mirando hacia el aro del volante (-eje_normal)
	# y ligeramente hacia el centro del aro (-radial), nunca hacia la cámara.
	var palma_dir: Vector3 = (-eje_normal * 0.72 - radial * 0.28).normalized()
	var hand_y: Vector3 = dir_brazo.normalized()
	var hand_x: Vector3 = palma_dir - hand_y * palma_dir.dot(hand_y)
	if hand_x.length_squared() < 0.0001:
		hand_x = -eje_normal
	else:
		hand_x = hand_x.normalized()
	var hand_z: Vector3 = hand_x.cross(hand_y).normalized()

	return Transform3D(Basis(hand_x, hand_y, hand_z).orthonormalized(), pos_objetivo)


func _calcular_transform_en_palanca() -> Transform3D:
	var pos_pomo: Vector3 = _marker_palanca.global_position
	var veh_up: Vector3 = _vehiculo.global_transform.basis.y.normalized()
	var veh_left: Vector3 = -_vehiculo.global_transform.basis.x.normalized()

	var dir_brazo: Vector3 = _obtener_dir_hombro_a_punto(false, pos_pomo)
	var pos_objetivo: Vector3 = pos_pomo - dir_brazo * offset_muneca_palanca + veh_up * 0.024

	# Para la palanca, la palma (basis.x) apunta hacia abajo sobre el pomo y ligeramente hacia la izquierda
	var palma_dir: Vector3 = (-veh_up * 0.85 + veh_left * 0.15).normalized()
	var hand_y: Vector3 = dir_brazo.normalized()
	var hand_x: Vector3 = palma_dir - hand_y * palma_dir.dot(hand_y)
	if hand_x.length_squared() < 0.0001:
		hand_x = -veh_up
	else:
		hand_x = hand_x.normalized()
	var hand_z: Vector3 = hand_x.cross(hand_y).normalized()

	return Transform3D(Basis(hand_x, hand_y, hand_z).orthonormalized(), pos_objetivo)


func _calcular_transform_en_claxon(presionado: bool) -> Transform3D:
	var eje_normal: Vector3 = _obtener_eje_volante_global()
	var veh_back: Vector3 = _vehiculo.global_transform.basis.z.normalized()
	if eje_normal.dot(veh_back) < 0.0:
		eje_normal = -eje_normal

	var pos_claxon: Vector3
	if is_instance_valid(_marker_claxon):
		pos_claxon = _marker_claxon.global_position
	else:
		pos_claxon = _volante.global_position + eje_normal * 0.032

	# Al presionar el claxon, empujar sutilmente 1.2 cm hacia adentro del volante
	if presionado:
		pos_claxon -= eje_normal * 0.012

	var dir_brazo: Vector3 = _obtener_dir_hombro_a_punto(false, pos_claxon)
	var pos_objetivo: Vector3 = pos_claxon - dir_brazo * offset_muneca_claxon + eje_normal * 0.015

	# Palma plana mirando directamente hacia el centro del volante (-eje_normal)
	var palma_dir: Vector3 = (-eje_normal).normalized()
	var hand_y: Vector3 = dir_brazo.normalized()
	var hand_x: Vector3 = palma_dir - hand_y * palma_dir.dot(hand_y)
	if hand_x.length_squared() < 0.0001:
		hand_x = -eje_normal
	else:
		hand_x = hand_x.normalized()
	var hand_z: Vector3 = hand_x.cross(hand_y).normalized()

	return Transform3D(Basis(hand_x, hand_y, hand_z).orthonormalized(), pos_objetivo)


func _obtener_dir_hombro_a_punto(es_izq: bool, punto_global: Vector3) -> Vector3:
	if is_instance_valid(_skeleton):
		var idx := _upper_l if es_izq else _upper_r
		if idx >= 0:
			var hombro_global: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(idx).origin
			var d := punto_global - hombro_global
			if d.length_squared() > 0.0001:
				return d.normalized()
	return -_vehiculo.global_transform.basis.z.normalized()


# ==============================================================================
# ANIMACIÓN TRANQUILA EN ARCO SUPERIOR SIN CRUCES (ESTILO CONDUCTOR EXPERTO)
# - Giros cortos (< ~60°): ambas manos se mantienen firmes y tranquilas sobre el aro (cero manoteo).
# - Giros amplios: cada mano recorre un arco amplio y cómodo (150°), y cuando llega al límite
#   suelta suavemente con cooldown para volver a agarrar arriba sin cruzarse jamás.
# ==============================================================================

func _actualizar_reagarre_mano_izq(delta: float, angulo_volante: float, vel_giro: float) -> void:
	var min_izq: float = deg_to_rad(-120.0) # ~8:00 (límite inferior visible)
	var max_izq: float = deg_to_rad(-12.0)  # ~11:35 (límite superior, nunca cruza las 12h)

	if _regrip_izq_activo:
		_regrip_izq_t += delta / maxf(duracion_reagarre, 0.08)
		if _regrip_izq_t >= 1.0:
			_regrip_izq_activo = false
			_regrip_izq_t = 0.0
			if _regrip_izq_a_reposo:
				_offset_ang_izq = 0.0
			else:
				var reloj_actual: float = _obtener_angulo_reloj_rad(true, _offset_ang_izq)
				_offset_ang_izq += wrapf(_regrip_izq_hacia_reloj - reloj_actual, -PI, PI) * _signo_eje_clock
			_regrip_cooldown_timer = cooldown_reagarre
		return

	var reloj_izq: float = _obtener_angulo_reloj_rad(true, _offset_ang_izq)
	var paso_abajo: bool = (reloj_izq < min_izq or reloj_izq > deg_to_rad(150.0))
	var paso_arriba: bool = (not paso_abajo and reloj_izq > max_izq)

	if _regrip_der_activo:
		if paso_abajo:
			_offset_ang_izq += wrapf(min_izq - reloj_izq, -PI, PI) * _signo_eje_clock
		elif paso_arriba:
			_offset_ang_izq += wrapf(max_izq - reloj_izq, -PI, PI) * _signo_eje_clock
		return

	if paso_abajo:
		_regrip_izq_activo = true
		_regrip_izq_t = 0.0
		_regrip_izq_a_reposo = false
		_regrip_izq_desde_reloj = reloj_izq
		_regrip_izq_hacia_reloj = deg_to_rad(-28.0)
	elif paso_arriba:
		_regrip_izq_activo = true
		_regrip_izq_t = 0.0
		_regrip_izq_a_reposo = false
		_regrip_izq_desde_reloj = reloj_izq
		_regrip_izq_hacia_reloj = deg_to_rad(-82.0)
	elif _regrip_cooldown_timer <= 0.0 and absf(angulo_volante) < deg_to_rad(14.0) and vel_giro < 0.6 and absf(_offset_ang_izq) > 0.14:
		_regrip_izq_activo = true
		_regrip_izq_t = 0.0
		_regrip_izq_a_reposo = true
		_regrip_izq_desde_reloj = reloj_izq
		_regrip_izq_hacia_reloj = _obtener_angulo_reloj_rad(true, 0.0)


func _actualizar_reagarre_mano_der(delta: float, angulo_volante: float, vel_giro: float) -> void:
	var min_der: float = deg_to_rad(12.0)   # ~12:25 (límite superior, nunca cruza las 12h)
	var max_der: float = deg_to_rad(120.0)  # ~4:00 (límite inferior visible)

	if _regrip_der_activo:
		_regrip_der_t += delta / maxf(duracion_reagarre, 0.08)
		if _regrip_der_t >= 1.0:
			_regrip_der_activo = false
			_regrip_der_t = 0.0
			if _regrip_der_a_reposo:
				_offset_ang_der = 0.0
			else:
				var reloj_actual: float = _obtener_angulo_reloj_rad(false, _offset_ang_der)
				_offset_ang_der += wrapf(_regrip_der_hacia_reloj - reloj_actual, -PI, PI) * _signo_eje_clock
			_regrip_cooldown_timer = cooldown_reagarre
		return

	var reloj_der: float = _obtener_angulo_reloj_rad(false, _offset_ang_der)
	var paso_abajo: bool = (reloj_der > max_der or reloj_der < deg_to_rad(-150.0))
	var paso_arriba: bool = (not paso_abajo and reloj_der < min_der)

	if _regrip_izq_activo:
		if paso_abajo:
			_offset_ang_der += wrapf(max_der - reloj_der, -PI, PI) * _signo_eje_clock
		elif paso_arriba:
			_offset_ang_der += wrapf(min_der - reloj_der, -PI, PI) * _signo_eje_clock
		return

	if paso_abajo:
		_regrip_der_activo = true
		_regrip_der_t = 0.0
		_regrip_der_a_reposo = false
		_regrip_der_desde_reloj = reloj_der
		_regrip_der_hacia_reloj = deg_to_rad(28.0)
	elif paso_arriba:
		_regrip_der_activo = true
		_regrip_der_t = 0.0
		_regrip_der_a_reposo = false
		_regrip_der_desde_reloj = reloj_der
		_regrip_der_hacia_reloj = deg_to_rad(82.0)
	elif _regrip_cooldown_timer <= 0.0 and absf(angulo_volante) < deg_to_rad(14.0) and vel_giro < 0.6 and absf(_offset_ang_der) > 0.14:
		_regrip_der_activo = true
		_regrip_der_t = 0.0
		_regrip_der_a_reposo = true
		_regrip_der_desde_reloj = reloj_der
		_regrip_der_hacia_reloj = _obtener_angulo_reloj_rad(false, 0.0)


func _obtener_offset_actual_izq() -> float:
	if not _regrip_izq_activo:
		return _offset_ang_izq
	var s: float = _suavizar_curva(_regrip_izq_t)
	var destino_reloj: float = _obtener_angulo_reloj_rad(true, 0.0) if _regrip_izq_a_reposo else _regrip_izq_hacia_reloj
	var reloj_interp: float = _regrip_izq_desde_reloj + wrapf(destino_reloj - _regrip_izq_desde_reloj, -PI, PI) * s
	var reloj_base: float = _obtener_angulo_reloj_rad(true, _offset_ang_izq)
	return _offset_ang_izq + wrapf(reloj_interp - reloj_base, -PI, PI) * _signo_eje_clock


func _obtener_offset_actual_der() -> float:
	if not _regrip_der_activo:
		return _offset_ang_der
	var s: float = _suavizar_curva(_regrip_der_t)
	var destino_reloj: float = _obtener_angulo_reloj_rad(false, 0.0) if _regrip_der_a_reposo else _regrip_der_hacia_reloj
	var reloj_interp: float = _regrip_der_desde_reloj + wrapf(destino_reloj - _regrip_der_desde_reloj, -PI, PI) * s
	var reloj_base: float = _obtener_angulo_reloj_rad(false, _offset_ang_der)
	return _offset_ang_der + wrapf(reloj_interp - reloj_base, -PI, PI) * _signo_eje_clock


func _obtener_arco_lift_izq() -> float:
	if not _regrip_izq_activo:
		return 0.0
	return sin(clampf(_regrip_izq_t, 0.0, 1.0) * PI) * altura_arco_reagarre


func _obtener_arco_lift_der() -> float:
	if not _regrip_der_activo:
		return 0.0
	return sin(clampf(_regrip_der_t, 0.0, 1.0) * PI) * altura_arco_reagarre


# ==============================================================================
# ANIMACIÓN DE PALANCA DE CAMBIOS (MANO DERECHA)
# ==============================================================================

func _on_motor_cambio_marcha(_marcha_ant: int, _marcha_nueva: int, duracion: float) -> void:
	if not _activo or not is_instance_valid(_marker_palanca):
		return
	_iniciar_movimiento_palanca(maxf(duracion, duracion_hold_palanca_min))


func _detectar_cambios_marcha() -> void:
	if not is_instance_valid(_marker_palanca):
		return

	var iv := get_node_or_null("/root/InputVehiculo")
	if is_instance_valid(iv) and iv.get("marcha") != null:
		var m_actual := str(iv.get("marcha"))
		if _marcha_ui_previa != "" and m_actual != _marcha_ui_previa:
			_iniciar_movimiento_palanca(0.42)
		_marcha_ui_previa = m_actual

	if is_instance_valid(_motor):
		var shifting_ahora: bool = false
		if _motor.has_method("esta_cambiando_marcha"):
			shifting_ahora = bool(_motor.call("esta_cambiando_marcha"))
		elif _motor.get("_shifting") != null:
			shifting_ahora = bool(_motor.get("_shifting"))

		if shifting_ahora and _estado_der == EstadoManoDerecha.VOLANTE:
			_iniciar_movimiento_palanca(duracion_hold_palanca_min)

		if _motor.get("_current_gear") != null:
			var g_actual := int(_motor.get("_current_gear"))
			if _gear_motor_previo >= 0 and g_actual != _gear_motor_previo:
				if _estado_der == EstadoManoDerecha.VOLANTE:
					_iniciar_movimiento_palanca(duracion_hold_palanca_min)
			_gear_motor_previo = g_actual


func _iniciar_movimiento_palanca(duracion_hold: float) -> void:
	_palanca_hold_timer = maxf(_palanca_hold_timer, duracion_hold)
	if _estado_der == EstadoManoDerecha.EN_PALANCA or _estado_der == EstadoManoDerecha.YENDO_A_PALANCA:
		return

	var cur_xf: Transform3D = _target_der_xf if _target_der_xf != Transform3D.IDENTITY else _calcular_transform_en_volante(false, _offset_ang_der, 0.0)
	_palanca_origen_local_veh = _vehiculo.to_local(cur_xf.origin)
	_palanca_origen_basis_veh = _vehiculo.global_transform.basis.inverse() * cur_xf.basis
	_regrip_der_activo = false
	_estado_der = EstadoManoDerecha.YENDO_A_PALANCA
	_palanca_t = 0.0


func _esta_pitando() -> bool:
	if not is_instance_valid(_sonidos) and is_instance_valid(_vehiculo):
		_sonidos = _buscar_nodo_sonidos(_vehiculo)
	if is_instance_valid(_sonidos):
		if _sonidos.has_method("esta_pitando"):
			return bool(_sonidos.call("esta_pitando"))
		if _sonidos.get("bocina_activa") != null and bool(_sonidos.get("bocina_activa")):
			return true
		var p_boc = _sonidos.get("_p_sfx_bocina")
		if is_instance_valid(p_boc) and p_boc is AudioStreamPlayer3D and (p_boc as AudioStreamPlayer3D).playing:
			return true
	return false


func _detectar_claxon() -> void:
	var pitando := _esta_pitando()
	if pitando:
		_claxon_hold_timer = maxf(_claxon_hold_timer, duracion_hold_claxon_min)
		# Si la mano derecha está en el volante (o volviendo de claxon/palanca), llevarla al centro del volante
		if _estado_der == EstadoManoDerecha.VOLANTE or _estado_der == EstadoManoDerecha.VOLVIENDO_DE_CLAXON or _estado_der == EstadoManoDerecha.VOLVIENDO_A_VOLANTE:
			var cur_xf: Transform3D = _target_der_xf if _target_der_xf != Transform3D.IDENTITY else _calcular_transform_en_volante(false, _offset_ang_der, 0.0)
			_palanca_origen_local_veh = _vehiculo.to_local(cur_xf.origin)
			_palanca_origen_basis_veh = _vehiculo.global_transform.basis.inverse() * cur_xf.basis
			_regrip_der_activo = false
			_estado_der = EstadoManoDerecha.YENDO_A_CLAXON
			_palanca_t = 0.0
	_pitando_previo = pitando


func _actualizar_estado_mano_derecha(delta: float, xf_volante: Transform3D) -> Transform3D:
	if _estado_der == EstadoManoDerecha.VOLANTE:
		return xf_volante

	var veh_up := _vehiculo.global_transform.basis.y.normalized()
	var veh_back := _vehiculo.global_transform.basis.z.normalized()

	# --- ESTADOS DEL CLAXON ---
	if _estado_der == EstadoManoDerecha.YENDO_A_CLAXON or _estado_der == EstadoManoDerecha.EN_CLAXON or _estado_der == EstadoManoDerecha.VOLVIENDO_DE_CLAXON:
		var xf_claxon := _calcular_transform_en_claxon(_estado_der == EstadoManoDerecha.EN_CLAXON)
		match _estado_der:
			EstadoManoDerecha.YENDO_A_CLAXON:
				_palanca_t += delta / maxf(duracion_ida_claxon, 0.05)
				var t := clampf(_palanca_t, 0.0, 1.0)
				var s := _suavizar_curva(t)
				var pos_ini := _vehiculo.to_global(_palanca_origen_local_veh)
				var basis_ini := (_vehiculo.global_transform.basis * _palanca_origen_basis_veh).orthonormalized()
				var arco := veh_back * (sin(t * PI) * 0.035)
				var pos := pos_ini.lerp(xf_claxon.origin, s) + arco
				var rot := basis_ini.get_rotation_quaternion().slerp(xf_claxon.basis.get_rotation_quaternion(), s)
				if _palanca_t >= 1.0:
					_estado_der = EstadoManoDerecha.EN_CLAXON
					_palanca_t = 0.0
				return Transform3D(Basis(rot), pos)

			EstadoManoDerecha.EN_CLAXON:
				_claxon_hold_timer -= delta
				if _claxon_hold_timer <= 0.0 and not _esta_pitando():
					var reloj_der_actual: float = _obtener_angulo_reloj_rad(false, _offset_ang_der)
					var delta_reloj: float = wrapf(deg_to_rad(65.0) - reloj_der_actual, -PI, PI)
					_offset_ang_der += delta_reloj * _signo_eje_clock
					_palanca_origen_local_veh = _vehiculo.to_local(xf_claxon.origin)
					_palanca_origen_basis_veh = _vehiculo.global_transform.basis.inverse() * xf_claxon.basis
					_estado_der = EstadoManoDerecha.VOLVIENDO_DE_CLAXON
					_palanca_t = 0.0
				return xf_claxon

			EstadoManoDerecha.VOLVIENDO_DE_CLAXON:
				_palanca_t += delta / maxf(duracion_vuelta_claxon, 0.05)
				var t := clampf(_palanca_t, 0.0, 1.0)
				var s := _suavizar_curva(t)
				var pos_ini := _vehiculo.to_global(_palanca_origen_local_veh)
				var basis_ini := (_vehiculo.global_transform.basis * _palanca_origen_basis_veh).orthonormalized()
				var arco := veh_back * (sin(t * PI) * 0.035)
				var pos := pos_ini.lerp(xf_volante.origin, s) + arco
				var rot := basis_ini.get_rotation_quaternion().slerp(xf_volante.basis.get_rotation_quaternion(), s)
				if _palanca_t >= 1.0:
					_estado_der = EstadoManoDerecha.VOLANTE
					_palanca_t = 0.0
				return Transform3D(Basis(rot), pos)
		return xf_volante

	# --- ESTADOS DE LA PALANCA DE CAMBIOS ---
	if not is_instance_valid(_marker_palanca):
		_estado_der = EstadoManoDerecha.VOLANTE
		return xf_volante

	var xf_palanca := _calcular_transform_en_palanca()

	match _estado_der:
		EstadoManoDerecha.YENDO_A_PALANCA:
			_palanca_t += delta / maxf(duracion_ida_palanca, 0.05)
			var t := clampf(_palanca_t, 0.0, 1.0)
			var s := _suavizar_curva(t)
			var pos_ini := _vehiculo.to_global(_palanca_origen_local_veh)
			var basis_ini := (_vehiculo.global_transform.basis * _palanca_origen_basis_veh).orthonormalized()
			var arco := (veh_up * 0.55 + veh_back * 0.85).normalized() * (sin(t * PI) * altura_arco_palanca)
			var pos := pos_ini.lerp(xf_palanca.origin, s) + arco
			var rot := basis_ini.get_rotation_quaternion().slerp(xf_palanca.basis.get_rotation_quaternion(), s)
			if _palanca_t >= 1.0:
				_estado_der = EstadoManoDerecha.EN_PALANCA
				_palanca_t = 0.0
			return Transform3D(Basis(rot), pos)

		EstadoManoDerecha.EN_PALANCA:
			_palanca_hold_timer -= delta
			var motor_cambiando := false
			if is_instance_valid(_motor):
				if _motor.has_method("esta_cambiando_marcha"):
					motor_cambiando = bool(_motor.call("esta_cambiando_marcha"))
				elif _motor.get("_shifting") != null:
					motor_cambiando = bool(_motor.get("_shifting"))
			if _palanca_hold_timer <= 0.0 and not motor_cambiando:
				# Al volver de la palanca, aterrizar en un punto cómodo de la parte superior derecha (~2 en punto = +65°)
				var reloj_der_actual: float = _obtener_angulo_reloj_rad(false, _offset_ang_der)
				var delta_reloj: float = wrapf(deg_to_rad(65.0) - reloj_der_actual, -PI, PI)
				_offset_ang_der += delta_reloj * _signo_eje_clock
				_palanca_origen_local_veh = _vehiculo.to_local(xf_palanca.origin)
				_palanca_origen_basis_veh = _vehiculo.global_transform.basis.inverse() * xf_palanca.basis
				_estado_der = EstadoManoDerecha.VOLVIENDO_A_VOLANTE
				_palanca_t = 0.0
			return xf_palanca

		EstadoManoDerecha.VOLVIENDO_A_VOLANTE:
			_palanca_t += delta / maxf(duracion_vuelta_volante, 0.05)
			var t := clampf(_palanca_t, 0.0, 1.0)
			var s := _suavizar_curva(t)
			var pos_ini := _vehiculo.to_global(_palanca_origen_local_veh)
			var basis_ini := (_vehiculo.global_transform.basis * _palanca_origen_basis_veh).orthonormalized()
			var arco := (veh_up * 0.55 + veh_back * 0.85).normalized() * (sin(t * PI) * altura_arco_palanca)
			var pos := pos_ini.lerp(xf_volante.origin, s) + arco
			var rot := basis_ini.get_rotation_quaternion().slerp(xf_volante.basis.get_rotation_quaternion(), s)
			if _palanca_t >= 1.0:
				_estado_der = EstadoManoDerecha.VOLANTE
				_palanca_t = 0.0
			return Transform3D(Basis(rot), pos)

	return xf_volante


# ==============================================================================
# DEDOS Y VISIBILIDAD DE CABEZA
# ==============================================================================

func _aplicar_relajacion_dedos() -> void:
	if not is_instance_valid(_skeleton):
		return
	# Extensión anatómica directa sobre el eje local -X de cada falange:
	# abre los dedos hacia ADELANTE envolviendo el aro del volante (-Z) y nunca hacia la cámara.
	# Se calcula de forma determinista desde la pose rest (idempotente por frame, sin acumulación).
	_aplicar_apertura_mano_dedos(_dedos_izq_prox, _dedos_izq_dist, _apertura_izq_actual)
	_aplicar_apertura_mano_dedos(_dedos_der_prox, _dedos_der_dist, _apertura_der_actual)


func _aplicar_apertura_mano_dedos(prox_indices: Array[int], dist_indices: Array[int], apertura: float) -> void:
	var ap: float = clampf(apertura, 0.0, 1.0)
	for i in range(prox_indices.size()):
		var idx: int = prox_indices[i]
		# Índice 0 en prox_indices es el pulgar (apertura más suave que los 4 dedos principales)
		var max_deg: float = 22.0 if i == 0 else 44.0
		var q_open := Quaternion(Vector3.RIGHT, deg_to_rad(-max_deg * ap))
		var r_base := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(idx, (r_base * q_open).normalized())

	for i in range(dist_indices.size()):
		var idx: int = dist_indices[i]
		var max_deg: float = 18.0 if i == 0 else 40.0
		var q_open := Quaternion(Vector3.RIGHT, deg_to_rad(-max_deg * ap))
		var r_base := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(idx, (r_base * q_open).normalized())


func _actualizar_visibilidad_cabeza_camara() -> void:
	if not is_instance_valid(_modelo):
		return
	if not _modelo.visible:
		_modelo.show()

	var en_cam_interna := is_instance_valid(_cam_interna) and _cam_interna.current
	if en_cam_interna == _cabeza_oculta_actual:
		return
	_cabeza_oculta_actual = en_cam_interna
	if en_cam_interna:
		_ocultar_solo_cabeza()
	else:
		_restaurar_visibilidad_cabeza()


func _ocultar_solo_cabeza() -> void:
	if not is_instance_valid(_modelo):
		return
	_nodos_cabeza_visibilidad_prev.clear()
	_rec_ocultar_cabeza(_modelo)


func _rec_ocultar_cabeza(nodo: Node) -> void:
	# En cámara interna 1P: dejar visibles ÚNICAMENTE los brazos, antebrazos y manos del conductor
	# para evitar que el pecho, camiseta, cuello o cabeza tapen la vista del tablero/volante.
	if nodo is MeshInstance3D or nodo is BoneAttachment3D:
		var nm: String = nodo.name
		var es_brazo_o_mano := (
			nm == "Cuerpo_Brazo_L" or nm == "Cuerpo_Brazo_R"
			or nm == "Cuerpo_Antebrazo_L" or nm == "Cuerpo_Antebrazo_R"
			or nm == "Cuerpo_Mano_L" or nm == "Cuerpo_Mano_R"
		)
		if not es_brazo_o_mano:
			_nodos_cabeza_visibilidad_prev[nodo] = (nodo as Node3D).visible
			(nodo as Node3D).visible = false
			if nodo is BoneAttachment3D:
				return
	elif nodo is Node3D and (nodo.name == "Cabeza" or nodo.name.begins_with("Cabello_")):
		_nodos_cabeza_visibilidad_prev[nodo] = (nodo as Node3D).visible
		(nodo as Node3D).visible = false
		return
	for hijo in nodo.get_children():
		_rec_ocultar_cabeza(hijo)


func _restaurar_visibilidad_cabeza() -> void:
	for nodo in _nodos_cabeza_visibilidad_prev.keys():
		if is_instance_valid(nodo) and nodo is Node3D:
			(nodo as Node3D).visible = bool(_nodos_cabeza_visibilidad_prev[nodo])
	_nodos_cabeza_visibilidad_prev.clear()
	_cabeza_oculta_actual = false


# ==============================================================================
# UTILIDADES
# ==============================================================================

func _suavizar_curva(t: float) -> float:
	# Curva quíntica (smootherstep): inicio y frenado ultra suaves sin tirones bruscos
	var c := clampf(t, 0.0, 1.0)
	return c * c * c * (c * (c * 6.0 - 15.0) + 10.0)


func _buscar_volante(vehiculo: Node) -> Node3D:
	for nombre in ["VolanteDragon", "Volante", "volante", "Volante_Pivot"]:
		var n := vehiculo.find_child(nombre, true, false) as Node3D
		if n and n.visible:
			return n
	return null


func _buscar_nodo_sonidos(vehiculo: Node) -> Node:
	for nombre in ["Sonidos", "SonidoVehiculoPesado", "SonidoVehiculo", "Sonido_dual"]:
		var n := vehiculo.find_child(nombre, true, false)
		if n and (n.has_method("esta_pitando") or n.has_method("tocar_bocina") or n.has_method("set_bocina")):
			return n
	return null


func _buscar_marker(raiz: Node, nombres: Array[String]) -> Marker3D:
	for nm in nombres:
		var m := raiz.find_child(nm, true, false) as Marker3D
		if m:
			return m
	return null


func _buscar_hueso(nombres: Array[String]) -> int:
	if not is_instance_valid(_skeleton):
		return -1
	for nm in nombres:
		var idx := _skeleton.find_bone(nm)
		if idx >= 0:
			return idx
	return -1


func _cachear_huesos_dedos() -> void:
	_dedos_izq_prox.clear()
	_dedos_izq_dist.clear()
	_dedos_der_prox.clear()
	_dedos_der_dist.clear()
	if not is_instance_valid(_skeleton):
		return
	for b in ["Thumb_1_L", "Index_1_L", "Middle_1_L", "Ring_1_L", "Pinky_1_L"]:
		var i := _skeleton.find_bone(b)
		if i >= 0:
			_dedos_izq_prox.append(i)
	for b in ["Thumb_2_L", "Index_2_L", "Middle_2_L", "Ring_2_L", "Pinky_2_L"]:
		var i := _skeleton.find_bone(b)
		if i >= 0:
			_dedos_izq_dist.append(i)
	for b in ["Thumb_1_R", "Index_1_R", "Middle_1_R", "Ring_1_R", "Pinky_1_R"]:
		var i := _skeleton.find_bone(b)
		if i >= 0:
			_dedos_der_prox.append(i)
	for b in ["Thumb_2_R", "Index_2_R", "Middle_2_R", "Ring_2_R", "Pinky_2_R"]:
		var i := _skeleton.find_bone(b)
		if i >= 0:
			_dedos_der_dist.append(i)
