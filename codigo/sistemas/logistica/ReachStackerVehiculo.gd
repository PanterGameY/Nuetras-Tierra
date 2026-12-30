extends RigidBody3D
class_name ReachStackerVehiculo

# ═══════════════════════════════════════════════════════════════════════════
# ReachStackerVehiculo.gd
# Vehículo pesado independiente (Reach Stacker / Grúa Portacontenedores):
#  • Física realista RigidBody3D (38 ton) con 4 suspensiones RayCast3D,
#    tracción delantera pesada, dirección en ruedas traseras (como en la vida
#    real), giro visual de ruedas y colisiones sólidas con contenedores/muros.
#  • Entrada/salida a pie igual que cualquier vehículo (ZonaEntrada +
#    IconoEntradaVehiculo "CONDUCIR"), completamente desacoplada del camión.
#  • Brazo hidráulico con inercia realista, spreader siempre nivelado
#    (sin inclinarse/torcerse al rotar), agarre y suelta manual de contenedores
#    por alineación real (posición, altura y ángulo).
#  • Cámara orbital 360° alrededor de la grúa + Vista Gancho + Vista Cabina.
# ═══════════════════════════════════════════════════════════════════════════

signal jugador_subio(grua: ReachStackerVehiculo)
signal jugador_bajo(grua: ReachStackerVehiculo)
signal contenedor_agarrado(grua: ReachStackerVehiculo, contenedor: Node3D)
signal contenedor_soltado(grua: ReachStackerVehiculo, contenedor: Node3D, en_trailer: bool, trailer: Node3D)

const RUTA_REACH_STACKER_GLB := "res://codigo/sistemas/logistica/edificios_patio/reach_stacker.glb"
const RUTA_ICONO_ENTRADA := "res://codigo/entidades/vehiculo/icono_entrada_vehiculo.gd"
const RUTA_HUD_GRUA := "res://codigo/sistemas/logistica/ControlGruaHUD.gd"
const SFX_MOTOR := "res://recursos/sonidos_vehiculo/motor/camion_pesado/default_diesel_idle.wav"
const SFX_HIDR := "res://recursos/sonidos_vehiculo/efectos/Hidraulico.mp3"
const SFX_REV := "res://recursos/sonidos_vehiculo/motor/camion_pesado/default_reverse_beep.wav"
const SFX_LOCK := "res://recursos/sonidos_vehiculo/efectos/golpe_metal.mp3"

# Estado vehicular estándar (compatible con GestorVehiculos / jugador3D / IconoEntradaVehiculo)
var activo: bool = false
var jugador_ref: Node3D = null
var empresa_ref: Node3D = null
var indice_grua: int = 0
var home_local: Vector3 = Vector3.ZERO
var modo_automatico: bool = false

# Físicas pesadas calibradas (38 toneladas en vacío)
const MASA_VACIA_KG: float = 38000.0
const MASA_CONT_20_KG: float = 16000.0
const MASA_CONT_40_KG: float = 24000.0
const VEL_MAX_FWD: float = 5.4       # ~19.5 km/h (realista en patio)
const VEL_MAX_REV: float = 3.6       # ~13.0 km/h en reversa
const FUERZA_MOTOR_MAX: float = 145000.0
const FUERZA_FRENO_MAX: float = 210000.0
const ANG_DIRECCION_MAX: float = deg_to_rad(42.0)
const LARGO_SUSPENSION: float = 0.34
const SHADER_SOMBRA_UNIVERSAL := "res://shaders/vehiculos/sombra_suelo_universal.gdshader"

# Nodos del modelo GLB
var modelo: Node3D = null
var brazo_pivot: Node3D = null
var brazo_tele: Node3D = null
var spreader_pivot: Node3D = null
var punto_contenedor: Node3D = null
var _tele_base_pos: Vector3 = Vector3(0, 0.12, -2.65)
var _spreader_base_pos: Vector3 = Vector3(0, -0.52, -4.02)

# Ruedas con suspensión física RayCast3D
var _ruedas_data: Array[Dictionary] = []
var _steer_actual: float = 0.0
var _vel_forward: float = 0.0

# Brazo hidráulico y spreader con suavizado (inercia pesada)
var boom_ang: float = 16.0:         # Grados (2° .. 56°)
	set(val):
		boom_ang = val
		if is_node_ready():
			_aplicar_cinematica_brazo()
var boom_ext: float = 0.0           # Metros extensión telescópica (0.0 .. 4.2)
var spreader_yaw: float = 0.0       # Grados respecto a transversal (-95° .. +95°)
var spreader_drop: float = 0.0      # Ajuste vertical fino hacia abajo (0.0 .. 1.6 m)
var _boom_ang_vel: float = 0.0
var _boom_ext_vel: float = 0.0
var _spr_yaw_vel: float = 0.0
var _spr_drop_vel: float = 0.0

# Estado de carga manual
var contenedor_sujeto: Node3D = null
var _contenedor_origen_padre: Node = null
var _contenedor_cols_desactivadas: Array[CollisionShape3D] = []
var _indicadores_spreader: Array[MeshInstance3D] = []
var _mat_ind_spreader: StandardMaterial3D = null

# Entrada / Salida diegética
var zona_entrada: Area3D = null
var asiento_conductor: Marker3D = null
var icono_entrada: Area3D = null

# Cámaras (0: Orbital 360°, 1: Vista Gancho, 2: Cabina)
var _cam_pivote: Node3D = null
var _spring_arm: SpringArm3D = null
var _cam_orbital: Camera3D = null
var _cam_gancho: Camera3D = null
var _cam_cabina: Camera3D = null
var _cam_modo: int = 0
var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.34
var _cam_dist: float = 13.5

# HUD independiente de la grúa
var _hud_layer: CanvasLayer = null
var hud_grua: Control = null

# Audio 3D (carga diferida al subir a la grúa para no cargar 4 audios al iniciar el mapa)
var _sfx_motor: AudioStreamPlayer3D = null
var _sfx_hidr: AudioStreamPlayer3D = null
var _sfx_rev: AudioStreamPlayer3D = null
var _sfx_lock: AudioStreamPlayer3D = null
var _sonidos_listos: bool = false

# Sincronización multijugador
var _sync_t: float = 0.0
var _inicializado_juego: bool = false
var _check_juego_t: float = 0.0
static var _mat_sombra_compartido: ShaderMaterial = null
static var _ps_reach_glb: PackedScene = null


func _es_editor_sin_prueba() -> bool:
	if not is_inside_tree() or not get_tree() or not get_tree().current_scene:
		return false
	var cs := get_tree().current_scene
	if cs.name.to_lower().contains("editormapas"):
		var mp := cs.get_node_or_null("ModoPrueba")
		return not (mp and mp.get("en_prueba") == true)
	return false


func _ready() -> void:
	_cargar_modelo_y_ruedas()
	_aplicar_cinematica_brazo()
	if _es_editor_sin_prueba():
		# Modo vista ligera en EditorMapas: sin físicas, sin cámaras ni shaders vehiculares en Intel UHD
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		freeze = true
		collision_layer = 0
		collision_mask = 0
		return
	_inicializar_sistemas_juego()


func _process(delta: float) -> void:
	if not _inicializado_juego:
		_check_juego_t += delta
		if _check_juego_t >= 0.4:
			_check_juego_t = 0.0
			if not _es_editor_sin_prueba():
				_inicializar_sistemas_juego()


func _inicializar_sistemas_juego() -> void:
	if _inicializado_juego:
		return
	_inicializado_juego = true
	add_to_group("Vehiculo")
	add_to_group("gruas_contenedores")

	mass = MASA_VACIA_KG
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.85, 1.15)
	linear_damp = 0.30
	angular_damp = 0.55
	continuous_cd = true
	can_sleep = false
	collision_layer = 1
	collision_mask = 1

	_construir_colisiones_chasis()
	_construir_sombra_chasis()
	_construir_entrada_y_asiento()
	_construir_camaras()
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = false
	if not modo_automatico and is_inside_tree():
		get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(self) and not activo and not modo_automatico:
				linear_velocity = Vector3.ZERO
				angular_velocity = Vector3.ZERO
				freeze = true
		, CONNECT_ONE_SHOT)


func _construir_sombra_chasis() -> void:
	# Sombra de contacto ajustada únicamente al chasis (material compartido para 0 recompilaciones)
	if not ResourceLoader.exists(SHADER_SOMBRA_UNIVERSAL):
		return
	var sombra := MeshInstance3D.new()
	sombra.name = "SombraContactoUniversal"
	var plano := PlaneMesh.new()
	plano.size = Vector2(4.4, 7.6)
	sombra.mesh = plano
	if _mat_sombra_compartido == null:
		_mat_sombra_compartido = ShaderMaterial.new()
		_mat_sombra_compartido.shader = load(SHADER_SOMBRA_UNIVERSAL) as Shader
	sombra.material_override = _mat_sombra_compartido
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sombra.position = Vector3(0.0, 0.03, 0.25)
	add_child(sombra)


func _construir_colisiones_chasis() -> void:
	# Chasis inferior (elevado 0.72m del suelo para que apoye sobre sus 4 suspensiones RayCast3D)
	var cs_chasis := CollisionShape3D.new()
	cs_chasis.name = "ColChasis"
	var bx_c := BoxShape3D.new()
	bx_c.size = Vector3(2.85, 1.55, 5.85)
	cs_chasis.shape = bx_c
	cs_chasis.position = Vector3(0.0, 1.55, 0.25)
	add_child(cs_chasis)

	# Contrapeso y cabina superior
	var cs_sup := CollisionShape3D.new()
	cs_sup.name = "ColCabinaContrapeso"
	var bx_s := BoxShape3D.new()
	bx_s.size = Vector3(2.45, 1.35, 3.80)
	cs_sup.shape = bx_s
	cs_sup.position = Vector3(0.0, 2.65, 1.10)
	add_child(cs_sup)


func _cargar_modelo_y_ruedas() -> void:
	if _ps_reach_glb == null and ResourceLoader.exists(RUTA_REACH_STACKER_GLB):
		_ps_reach_glb = load(RUTA_REACH_STACKER_GLB) as PackedScene
	if _ps_reach_glb:
		var ps := _ps_reach_glb
		if ps:
			modelo = ps.instantiate() as Node3D
			modelo.name = "ModeloReachStacker"
			add_child(modelo)
			brazo_pivot = modelo.find_child("BrazoPivot", true, false) as Node3D
			brazo_tele = modelo.find_child("BrazoTelescopico", true, false) as Node3D
			spreader_pivot = modelo.find_child("SpreaderPivot", true, false) as Node3D
			punto_contenedor = modelo.find_child("PuntoContenedor", true, false) as Node3D

			if brazo_tele:
				_tele_base_pos = brazo_tele.position
			if spreader_pivot:
				_spreader_base_pos = spreader_pivot.position

			_configurar_ruedas_fisicas()
			_crear_indicadores_spreader()

	if not punto_contenedor and spreader_pivot:
		punto_contenedor = Node3D.new()
		punto_contenedor.name = "PuntoContenedor"
		punto_contenedor.position = Vector3(0.0, -0.45, 0.0)
		spreader_pivot.add_child(punto_contenedor)


func _configurar_ruedas_fisicas() -> void:
	_ruedas_data.clear()
	var specs := [
		{"nombre": "RuedaFL", "radio": 0.86, "motriz": true,  "directriz": false, "x_fallback": -1.56, "z_fallback": -1.85},
		{"nombre": "RuedaFR", "radio": 0.86, "motriz": true,  "directriz": false, "x_fallback":  1.56, "z_fallback": -1.85},
		{"nombre": "RuedaRL", "radio": 0.80, "motriz": false, "directriz": true,  "x_fallback": -1.30, "z_fallback":  2.15},
		{"nombre": "RuedaRR", "radio": 0.80, "motriz": false, "directriz": true,  "x_fallback":  1.30, "z_fallback":  2.15},
	]
	for sp in specs:
		var nodo_r: Node3D = modelo.find_child(sp["nombre"], true, false) as Node3D if modelo else null
		var pos_local := Vector3(sp["x_fallback"], sp["radio"], sp["z_fallback"])
		if nodo_r:
			# EULER_ORDER_YXZ: primero dirección Y, luego giro X sobre el eje de la rueda
			nodo_r.rotation_order = EULER_ORDER_YXZ
			pos_local = to_local(nodo_r.global_position) if nodo_r.is_inside_tree() else nodo_r.position

		var rc := RayCast3D.new()
		rc.name = "Ray_" + sp["nombre"]
		# Anclaje del muelle por encima del eje
		rc.position = Vector3(pos_local.x, pos_local.y + LARGO_SUSPENSION * 0.5, pos_local.z)
		rc.target_position = Vector3(0.0, -(LARGO_SUSPENSION + float(sp["radio"]) + 0.12), 0.0)
		rc.enabled = true
		rc.exclude_parent = true
		rc.collision_mask = 1
		add_child(rc)

		_ruedas_data.append({
			"nodo": nodo_r,
			"ray": rc,
			"radio": float(sp["radio"]),
			"motriz": bool(sp["motriz"]),
			"directriz": bool(sp["directriz"]),
			"base_y": nodo_r.position.y if nodo_r else float(sp["radio"]),
			"spin": 0.0,
			"comp_prev": 0.0,
			"en_suelo": false,
		})


func _crear_indicadores_spreader() -> void:
	if not is_instance_valid(spreader_pivot):
		return
	_mat_ind_spreader = StandardMaterial3D.new()
	_mat_ind_spreader.albedo_color = Color(0.55, 0.58, 0.62, 0.85)
	_mat_ind_spreader.emission_enabled = true
	_mat_ind_spreader.emission = Color(0.55, 0.58, 0.62)
	_mat_ind_spreader.emission_energy_multiplier = 0.8
	_indicadores_spreader.clear()
	# 4 balizas en las esquinas del spreader (en el GLB el spreader mide ~3m en X y ~6.7m en Z)
	for lx in [-1.22, 1.22]:
		for lz in [-2.95, 2.95]:
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.14
			sph.height = 0.28
			mi.mesh = sph
			mi.position = Vector3(lx, 0.36, lz)
			mi.material_override = _mat_ind_spreader
			spreader_pivot.add_child(mi)
			_indicadores_spreader.append(mi)


func _construir_entrada_y_asiento() -> void:
	asiento_conductor = Marker3D.new()
	asiento_conductor.name = "AsientoConductor"
	asiento_conductor.position = Vector3(0.0, 2.20, -0.30)
	add_child(asiento_conductor)

	zona_entrada = Area3D.new()
	zona_entrada.name = "ZonaEntrada"
	zona_entrada.position = Vector3(-2.35, 1.15, -0.30)
	zona_entrada.collision_layer = 0
	zona_entrada.collision_mask = 0xFFFFFFFF
	zona_entrada.monitoring = true
	zona_entrada.monitorable = false
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.4, 2.6, 3.2)
	cs.shape = bx
	zona_entrada.add_child(cs)
	add_child(zona_entrada)

	if ResourceLoader.exists(RUTA_ICONO_ENTRADA):
		var ico_scr := load(RUTA_ICONO_ENTRADA)
		if ico_scr:
			icono_entrada = ico_scr.new() as Area3D
			icono_entrada.name = "IconoEntradaVehiculo"
			zona_entrada.add_child(icono_entrada)
			icono_entrada.set("offset_posicion", Vector3(0.0, 0.45, 0.0))
			icono_entrada.set("escala_icono", 0.72)
			icono_entrada.call_deferred("configurar", self, zona_entrada)


func _construir_camaras() -> void:
	_cam_pivote = Node3D.new()
	_cam_pivote.name = "CamaraOrbitalPivote"
	_cam_pivote.position = Vector3(0.0, 3.4, 0.0)
	add_child(_cam_pivote)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArmGrua"
	_spring_arm.spring_length = _cam_dist
	_spring_arm.collision_mask = 1
	_spring_arm.margin = 0.35
	_cam_pivote.add_child(_spring_arm)

	_cam_orbital = Camera3D.new()
	_cam_orbital.name = "CamaraOrbitalGrua"
	_cam_orbital.fov = 66.0
	_cam_orbital.cull_mask = _cam_orbital.cull_mask & ~2
	_spring_arm.add_child(_cam_orbital)

	# Cámara de precisión sobre el gancho/spreader
	_cam_gancho = Camera3D.new()
	_cam_gancho.name = "CamaraGanchoGrua"
	_cam_gancho.fov = 62.0
	_cam_gancho.cull_mask = _cam_gancho.cull_mask & ~2
	if is_instance_valid(spreader_pivot):
		spreader_pivot.add_child(_cam_gancho)
		_cam_gancho.position = Vector3(0.0, 5.8, 2.8)
		_cam_gancho.rotation_degrees = Vector3(-64.0, 0.0, 0.0)
	else:
		add_child(_cam_gancho)

	# Cámara en cabina del operador
	_cam_cabina = Camera3D.new()
	_cam_cabina.name = "CamaraCabinaGrua"
	_cam_cabina.fov = 72.0
	_cam_cabina.cull_mask = _cam_cabina.cull_mask & ~2
	_cam_cabina.position = Vector3(0.0, 2.75, -0.55)
	add_child(_cam_cabina)

	_actualizar_transform_camara_orbital()


func _construir_sonidos() -> void:
	if _sonidos_listos:
		return
	_sonidos_listos = true
	var crear_s := func(nom: String, ruta: String, vol: float, bucle: bool) -> AudioStreamPlayer3D:
		if not ResourceLoader.exists(ruta):
			return null
		var p := AudioStreamPlayer3D.new()
		p.name = nom
		var st := load(ruta) as AudioStream
		if bucle:
			if st is AudioStreamWAV:
				st = st.duplicate()
				(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			elif st is AudioStreamMP3:
				st = st.duplicate()
				(st as AudioStreamMP3).loop = true
		p.stream = st
		p.volume_db = vol
		p.unit_size = 12.0
		p.max_distance = 65.0
		add_child(p)
		return p

	_sfx_motor = crear_s.call("SFX_MotorGrua", SFX_MOTOR, -9.0, true)
	_sfx_hidr = crear_s.call("SFX_HidraulicoGrua", SFX_HIDR, -6.0, true)
	_sfx_rev = crear_s.call("SFX_ReversaGrua", SFX_REV, -6.0, true)
	_sfx_lock = crear_s.call("SFX_LockGrua", SFX_LOCK, -1.5, false)


func _asegurar_hud_grua() -> void:
	if is_instance_valid(hud_grua):
		return
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HUDReachStackerLayer"
	_hud_layer.layer = 16
	add_child(_hud_layer)

	var scr := load(RUTA_HUD_GRUA)
	hud_grua = scr.new() as Control
	hud_grua.name = "ControlGruaHUD"
	hud_grua.visible = false
	_hud_layer.add_child(hud_grua)
	hud_grua.connect("agarrar_soltar_pressed", _on_btn_agarrar_soltar)
	hud_grua.connect("salir_grua_pressed", bajar_jugador)
	if hud_grua.has_signal("cambiar_camara_pressed"):
		hud_grua.connect("cambiar_camara_pressed", alternar_camara)
	if hud_grua.has_signal("camara_orbitada"):
		hud_grua.connect("camara_orbitada", _on_camara_orbitada)


# ── ENTRADA / SALIDA COMO CUALQUIER VEHÍCULO INDEPENDIENTE ──────────────────

func subir_jugador(p_jugador: Node3D) -> void:
	if activo or modo_automatico:
		return
	if is_instance_valid(p_jugador) and p_jugador.has_method("_subir_al_vehiculo") and p_jugador.get("_conduciendo") != true:
		if p_jugador.get("_entrando_vehiculo") != true:
			p_jugador._subir_al_vehiculo(self)
		return

	# Neutralizar por completo InputVehiculo para que ningún camión reciba aceleración
	var iv := get_node_or_null("/root/InputVehiculo")
	if iv:
		iv.set("conduciendo", false)
		iv.set("gas", 0.0)
		iv.set("freno", 0.0)
		iv.set("direccion", 0.0)
		iv.set("freno_mano", true)

	activo = true
	jugador_ref = p_jugador
	freeze = false
	sleeping = false

	if is_instance_valid(icono_entrada):
		if icono_entrada.has_method("ocultar"):
			icono_entrada.call("ocultar")
		icono_entrada.visible = false

	var gv := get_node_or_null("/root/GestorVehiculos")
	if gv and gv.has_method("subir_jugador_a_vehiculo"):
		gv.call("subir_jugador_a_vehiculo", p_jugador, self)

	_asegurar_hud_grua()
	if is_instance_valid(hud_grua):
		hud_grua.call("set_modo_gancho", false)
		hud_grua.visible = true

	_cam_modo = 0
	_cam_yaw = 0.0
	_cam_pitch = -0.34
	_activar_camara_actual()

	_construir_sonidos()
	if is_instance_valid(_sfx_motor) and not _sfx_motor.playing:
		_sfx_motor.play()

	jugador_subio.emit(self)


func bajar_jugador() -> void:
	if not activo:
		return
	activo = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true

	if is_instance_valid(hud_grua):
		hud_grua.visible = false
	if is_instance_valid(_sfx_motor):
		_sfx_motor.stop()
	if is_instance_valid(_sfx_hidr):
		_sfx_hidr.stop()
	if is_instance_valid(_sfx_rev):
		_sfx_rev.stop()

	var pos_salida := zona_entrada.global_position - global_transform.basis.x.normalized() * 0.55 if is_instance_valid(zona_entrada) else global_position - global_transform.basis.x.normalized() * 2.6
	pos_salida.y = global_position.y + 0.15

	var j_ref := jugador_ref
	jugador_ref = null
	var gv := get_node_or_null("/root/GestorVehiculos")
	if is_instance_valid(j_ref) and gv and gv.has_method("bajar_jugador_de_vehiculo"):
		gv.call("bajar_jugador_de_vehiculo", j_ref, self, pos_salida)

	jugador_bajo.emit(self)


func alternar_camara() -> void:
	_cam_modo = (_cam_modo + 1) % 3
	_activar_camara_actual()


func _activar_camara_actual() -> void:
	if _cam_modo == 0 and is_instance_valid(_cam_orbital):
		_actualizar_transform_camara_orbital()
		_cam_orbital.make_current()
	elif _cam_modo == 1 and is_instance_valid(_cam_gancho):
		_cam_gancho.make_current()
	elif _cam_modo == 2 and is_instance_valid(_cam_cabina):
		_cam_cabina.make_current()


func _on_camara_orbitada(delta_px: Vector2) -> void:
	if not activo:
		return
	if _cam_modo != 0:
		return
	_cam_yaw -= delta_px.x * 0.0055
	_cam_pitch = clampf(_cam_pitch - delta_px.y * 0.0045, -1.08, -0.06)
	_actualizar_transform_camara_orbital()


func _actualizar_transform_camara_orbital() -> void:
	if is_instance_valid(_cam_pivote):
		_cam_pivote.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not activo:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.0, 7.5, 22.0)
			if is_instance_valid(_spring_arm):
				_spring_arm.spring_length = _cam_dist
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.0, 7.5, 22.0)
			if is_instance_valid(_spring_arm):
				_spring_arm.spring_length = _cam_dist
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C:
			alternar_camara()
		elif event.keycode == KEY_G:
			_on_btn_agarrar_soltar()


# ── FÍSICA VEHICULAR REALISTA (SUSPENSIONES, TRACCIÓN, DIRECCIÓN TRASERA) ───

func _physics_process(delta: float) -> void:
	if modo_automatico:
		return
	# Sin costo de CPU/raycasts mientras está estacionada y congelada
	if not activo and freeze:
		return

	# Leer entradas SOLO de ControlGruaHUD + teclado (independiente de InputVehiculo)
	var gas: float = 0.0
	var freno: float = 0.0
	var rev: bool = false
	var steer_in: float = 0.0
	var ji := Vector2.ZERO
	var jd := Vector2.ZERO
	var en_modo_gancho := false

	if activo:
		if is_instance_valid(hud_grua):
			en_modo_gancho = (hud_grua.get("modo_gancho") == true)
			gas = float(hud_grua.get("pedal_gas"))
			freno = float(hud_grua.get("pedal_freno"))
			rev = (hud_grua.get("marcha_reversa") == true)
			steer_in = float(hud_grua.get("direccion_volante"))
			ji = hud_grua.get("joy_izq")
			jd = hud_grua.get("joy_der")

		# Respaldo teclado PC (no afecta ningún otro vehículo porque solo esta grúa está activa)
		var kb_w := 1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0
		var kb_s := 1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0
		var kb_str := (1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0)
		if kb_w > 0.0:
			gas = maxf(gas, kb_w)
			rev = false
		elif kb_s > 0.0:
			if _vel_forward > 0.35:
				freno = maxf(freno, kb_s)
			else:
				gas = maxf(gas, kb_s)
				rev = true
		if absf(kb_str) > 0.01:
			steer_in = kb_str
		if Input.is_key_pressed(KEY_SPACE):
			freno = 1.0

		# En modo Gancho (sin acelerar), activar freno hidráulico automático para que la grúa no se mueva ni gire sola
		if en_modo_gancho and gas < 0.01:
			freno = 1.0

		# Suavizado pesado de dirección hidráulica
		_steer_actual = move_toward(_steer_actual, steer_in * ANG_DIRECCION_MAX, delta * 2.8)
		_actualizar_brazo_hidraulico(delta, ji, jd)
		_actualizar_audio(gas, freno, rev, ji, jd)
	else:
		# Freno de parqueo automático al bajarse
		freno = 1.0
		_steer_actual = move_toward(_steer_actual, 0.0, delta * 1.2)

	_simular_suspension_y_traccion(delta, gas, freno, rev, en_modo_gancho)
	_actualizar_telemetria_y_alineacion()


func _simular_suspension_y_traccion(delta: float, gas: float, freno: float, rev: bool, en_modo_gancho: bool = false) -> void:
	var b := global_transform.basis.orthonormalized()
	var fwd := -b.z
	var up := b.y
	var right := b.x
	_vel_forward = linear_velocity.dot(fwd)

	# Calibrar muelles a la masa actual (vacía o con contenedor)
	var peso_total := mass * 9.81
	var rigidez_por_rueda := (peso_total * 0.25) / (LARGO_SUSPENSION * 0.32)
	var amort_por_rueda := rigidez_por_rueda * 0.14

	var comp_izq := 0.0
	var comp_der := 0.0
	var n_izq := 0
	var n_der := 0
	var ruedas_apoyadas := 0

	for r in _ruedas_data:
		var rc: RayCast3D = r["ray"]
		var nodo_r: Node3D = r["nodo"]
		var radio: float = float(r["radio"])
		var es_motriz: bool = bool(r["motriz"])
		var es_dir: bool = bool(r["directriz"])

		rc.force_raycast_update()
		var offset_cuerpo := rc.global_position - global_position

		if rc.is_colliding():
			r["en_suelo"] = true
			ruedas_apoyadas += 1
			var hit_p := rc.get_collision_point()
			var dist := rc.global_position.distance_to(hit_p)
			var comp := clampf((LARGO_SUSPENSION + radio) - dist, 0.0, LARGO_SUSPENSION)
			var vel_comp := (comp - float(r["comp_prev"])) / maxf(delta, 0.001)
			r["comp_prev"] = comp

			# 1. Fuerza vertical de suspensión (muelle + amortiguador)
			var f_susp := maxf(0.0, comp * rigidez_por_rueda + vel_comp * amort_por_rueda)
			apply_force(up * f_susp, offset_cuerpo)

			if rc.position.x < 0.0:
				comp_izq += comp
				n_izq += 1
			else:
				comp_der += comp
				n_der += 1

			# Velocidad del punto de contacto de la rueda
			var vel_punto := linear_velocity + angular_velocity.cross(offset_cuerpo)

			# Dirección real de esta rueda: en una Reach Stacker las ruedas traseras giran
			# en +_steer_actual (al doblar a la derecha _steer_actual > 0, las ruedas traseras apuntan
			# hacia la izquierda para barrer la cola a la izquierda y girar la trompa a la derecha!)
			var ang_rueda := _steer_actual if es_dir else 0.0
			var dir_fwd_r := fwd.rotated(up, ang_rueda).normalized()
			var dir_lat_r := right.rotated(up, ang_rueda).normalized()

			# 2. Agarre lateral (ahora alineado en el mismo sentido del giro Ackermann!)
			var v_lat := vel_punto.dot(dir_lat_r)
			var mult_lat := 3.4 if es_dir else 2.8
			var f_lat := clampf(-v_lat * mass * mult_lat, -mass * 14.0, mass * 14.0)
			apply_force(dir_lat_r * f_lat, offset_cuerpo)

			# 3. Tracción pesada en ruedas delanteras
			var v_long := vel_punto.dot(dir_fwd_r)
			if es_motriz and gas > 0.01 and freno < 0.05:
				var vel_lim := VEL_MAX_REV if rev else VEL_MAX_FWD
				var dir_sign := -1.0 if rev else 1.0
				var factor_curva := clampf(1.0 - (absf(_vel_forward) / vel_lim), 0.0, 1.0)
				# Más par a bajas RPM para sensación pesada de convertidor de par diésel
				var f_drive := dir_sign * gas * FUERZA_MOTOR_MAX * (0.35 + 0.65 * factor_curva) * 0.5
				apply_force(dir_fwd_r * f_drive, offset_cuerpo)

			# 4. Frenado hidráulico + resistencia a la rodadura
			if freno > 0.01:
				var f_brk := clampf(-v_long * mass * 3.8 * freno, -FUERZA_FRENO_MAX * 0.25, FUERZA_FRENO_MAX * 0.25)
				apply_force(dir_fwd_r * f_brk, offset_cuerpo)
			elif gas < 0.01:
				# Arrastre natural de transmisión hidrostática pesada
				apply_force(dir_fwd_r * (-v_long * mass * 0.48), offset_cuerpo)

			# 5. Actualizar visual de la rueda (compresión vertical + giro + dirección trasera)
			if is_instance_valid(nodo_r):
				var y_obj := float(r["base_y"]) + (comp - LARGO_SUSPENSION * 0.32) * 0.65
				nodo_r.position.y = lerpf(nodo_r.position.y, y_obj, clampf(delta * 14.0, 0.0, 1.0))
				r["spin"] = float(r["spin"]) - (v_long * delta) / maxf(radio, 0.2)
				nodo_r.rotation.y = lerpf(nodo_r.rotation.y, ang_rueda, clampf(delta * 12.0, 0.0, 1.0))
				nodo_r.rotation.x = float(r["spin"])
		else:
			r["en_suelo"] = false
			r["comp_prev"] = 0.0
			if is_instance_valid(nodo_r):
				var y_ext := float(r["base_y"]) - LARGO_SUSPENSION * 0.30
				nodo_r.position.y = lerpf(nodo_r.position.y, y_ext, clampf(delta * 8.0, 0.0, 1.0))
				if es_dir:
					nodo_r.rotation.y = lerpf(nodo_r.rotation.y, _steer_actual, clampf(delta * 10.0, 0.0, 1.0))

	# Barra estabilizadora anti-vuelco firme (pesada y estable)
	if n_izq > 0 and n_der > 0:
		var diff_roll := (comp_izq / float(n_izq)) - (comp_der / float(n_der))
		var roll_vel := angular_velocity.dot(fwd)
		apply_torque(fwd * (diff_roll * 650000.0 - roll_vel * 110000.0))

	# Amortiguación extra de cabeceo (pitch) + giro Ackermann directo 1:1 con las ruedas traseras
	if ruedas_apoyadas >= 2:
		var pitch_vel := angular_velocity.dot(right)
		apply_torque(right * (-pitch_vel * 95000.0))

		if en_modo_gancho and gas < 0.01:
			# Bloqueo hidráulico total mientras operas el gancho: no se desliza ni gira sola
			linear_velocity.x = move_toward(linear_velocity.x, 0.0, delta * 12.0)
			linear_velocity.z = move_toward(linear_velocity.z, 0.0, delta * 12.0)
			angular_velocity.y = move_toward(angular_velocity.y, 0.0, delta * 14.0)
		elif absf(_vel_forward) > 0.06 and absf(_steer_actual) > 0.01:
			# Giro Ackermann fiel al ángulo real de las ruedas traseras (radio cerrado de Reach Stacker)
			var yaw_objetivo := -(_vel_forward / 2.6) * tan(_steer_actual)
			angular_velocity.y = lerpf(angular_velocity.y, yaw_objetivo, clampf(delta * 12.0, 0.0, 1.0))
		else:
			angular_velocity.y = move_toward(angular_velocity.y, 0.0, delta * 8.0)

	# Frenado completo al estar detenida sin acelerador (evita micro-deslizamientos y giros fantasmas)
	if (not activo or (gas < 0.01 and linear_velocity.length() < 0.35)) and ruedas_apoyadas >= 2:
		linear_velocity.x = move_toward(linear_velocity.x, 0.0, delta * 8.0)
		linear_velocity.z = move_toward(linear_velocity.z, 0.0, delta * 8.0)
		angular_velocity.y = move_toward(angular_velocity.y, 0.0, delta * 10.0)


# ── BRAZO HIDRÁULICO REALISTA Y SPREADER SIEMPRE NIVELADO ───────────────────

func _actualizar_brazo_hidraulico(delta: float, ji: Vector2, jd: Vector2) -> void:
	# Joystick Derecho: arriba/abajo = subir/bajar brazo | izq/der = recoger/estirar brazo
	# Joystick Izquierdo: izq/der = rotar gancho | arriba/abajo = ajuste fino de inclinación del brazo
	var up_dn := (-jd.y) + (-ji.y * 0.35) + ((1.0 if Input.is_key_pressed(KEY_R) else 0.0) - (1.0 if Input.is_key_pressed(KEY_F) else 0.0))
	var ex_rt := (jd.x) + ((1.0 if Input.is_key_pressed(KEY_E) else 0.0) - (1.0 if Input.is_key_pressed(KEY_Q) else 0.0))
	var sp_rot := -ji.x + ((1.0 if Input.is_key_pressed(KEY_Z) else 0.0) - (1.0 if Input.is_key_pressed(KEY_X) else 0.0))

	# Velocidades hidráulicas realistas (más lentas y pesadas cuando lleva contenedor)
	var factor_carga := 0.72 if is_instance_valid(contenedor_sujeto) else 1.0
	_boom_ang_vel = move_toward(_boom_ang_vel, up_dn * 18.0 * factor_carga, delta * 42.0)
	_boom_ext_vel = move_toward(_boom_ext_vel, ex_rt * 1.45 * factor_carga, delta * 4.8)
	_spr_yaw_vel = move_toward(_spr_yaw_vel, sp_rot * 42.0 * factor_carga, delta * 95.0)

	# Límites mecánicos reales de reach_stacker.glb:
	# - Extensión telescópica máx 1.65m (el traslape real de la pluma es 1.87m -> nunca se separa ni deja hueco)
	# - Spreader fijo a la punta de la pluma (sin separación flotante)
	boom_ext = clampf(boom_ext + _boom_ext_vel * delta, 0.0, 1.65)

	# Protección anti-colisión contenedor <-> brazo cuando lleva carga y el brazo está alto o rotado
	var max_ang_seguro := 44.0
	var max_yaw_seguro := 95.0
	if is_instance_valid(contenedor_sujeto):
		var es_40 := str(contenedor_sujeto.get_meta("tipo", "")).contains("40") or contenedor_sujeto.scene_file_path.contains("40")
		var factor_ext := clampf(boom_ext / 1.65, 0.0, 1.0)
		var factor_alto := clampf((boom_ang - 16.0) / 24.0, 0.0, 1.0)
		# Si el brazo está alto, limitar el giro longitudinal para que el contenedor no atraviese la pluma
		var yaw_lim_alto := (18.0 if es_40 else 28.0) + factor_ext * 16.0
		max_yaw_seguro = lerpf(95.0, yaw_lim_alto, factor_alto)
		# Y si el contenedor ya está girado hacia lo largo, limitar la altura máxima de la pluma
		var factor_giro := clampf((absf(spreader_yaw) - 24.0) / 60.0, 0.0, 1.0)
		max_ang_seguro = lerpf(44.0, (20.0 if es_40 else 25.0) + factor_ext * 6.0, factor_giro)

	boom_ang = clampf(boom_ang + _boom_ang_vel * delta, 4.0, max_ang_seguro)
	spreader_yaw = clampf(spreader_yaw + _spr_yaw_vel * delta, -max_yaw_seguro, max_yaw_seguro)
	spreader_drop = 0.0

	_aplicar_cinematica_brazo()


func _aplicar_cinematica_brazo() -> void:
	if is_instance_valid(brazo_pivot):
		brazo_pivot.rotation = Vector3(deg_to_rad(boom_ang), 0.0, 0.0)
	if is_instance_valid(brazo_tele):
		brazo_tele.position = Vector3(_tele_base_pos.x, _tele_base_pos.y, _tele_base_pos.z - boom_ext)
	if is_instance_valid(spreader_pivot):
		# Spreader siempre acoplado sólidamente a la punta del brazo (sin huecos) y 100% horizontal
		var b_nivel := Basis(Vector3.RIGHT, deg_to_rad(-boom_ang))
		var b_yaw := Basis(Vector3.UP, deg_to_rad(90.0 + spreader_yaw))
		spreader_pivot.basis = b_nivel * b_yaw
		spreader_pivot.position = _spreader_base_pos


# ── AGARRE Y SUELTA MANUAL REALISTA (ALINEACIÓN POSICIÓN + ALTURA + ÁNGULO) ─

func _evaluar_contenedor_agarrable() -> Dictionary:
	if not is_instance_valid(punto_contenedor) or not get_tree():
		return {}
	var p_spr := punto_contenedor.global_position
	var spr_fwd := spreader_pivot.global_transform.basis.z
	spr_fwd.y = 0.0
	spr_fwd = spr_fwd.normalized() if spr_fwd.length() > 0.01 else Vector3.FORWARD

	var mejor: Node3D = null
	var mejor_dist := INF
	var mejor_info := {}

	for c in get_tree().get_nodes_in_group("contenedores"):
		if not (c is Node3D) or not is_instance_valid(c):
			continue
		var c3 := c as Node3D
		if c3 == contenedor_sujeto:
			continue
		# No agarrar un contenedor que tiene otro encima
		if c3.get_meta("bloqueado_arriba", false):
			continue
		# No agarrar si está asegurado con twist-locks en un tráiler
		if c3.get_meta("asegurado_trailer", false):
			continue

		var techo_c := c3.to_global(Vector3(0.0, 2.591, 0.0))
		var d_xz := Vector2(p_spr.x - techo_c.x, p_spr.z - techo_c.z).length()
		if d_xz > 6.5:
			continue
		var dy := p_spr.y - techo_c.y

		var c_fwd := c3.global_transform.basis.z
		c_fwd.y = 0.0
		c_fwd = c_fwd.normalized() if c_fwd.length() > 0.01 else Vector3.FORWARD
		# El contenedor es simétrico cada 180°
		var dot_ang := clampf(absf(spr_fwd.dot(c_fwd)), 0.0, 1.0)
		var ang_err := rad_to_deg(acos(dot_ang))

		var score := d_xz + absf(dy) * 0.8
		if score < mejor_dist:
			mejor_dist = score
			mejor = c3
			mejor_info = {
				"contenedor": c3,
				"d_xz": d_xz,
				"dy": dy,
				"ang_err": ang_err,
				"listo": (d_xz <= 1.15 and dy >= -0.55 and dy <= 1.05 and ang_err <= 18.0),
			}
	return mejor_info


func _evaluar_soltar_en_trailer() -> Dictionary:
	if not is_instance_valid(contenedor_sujeto) or not is_instance_valid(empresa_ref):
		return {}
	if not empresa_ref.has_method("obtener_slot_trailer_activo"):
		return {}
	var slot: Dictionary = empresa_ref.call("obtener_slot_trailer_activo")
	if slot.is_empty():
		return {}
	var tr: Node3D = slot.get("trailer", null)
	if not is_instance_valid(tr):
		return {}

	var p_slot: Vector3 = slot["pos_global"]
	var tr_fwd: Vector3 = tr.global_transform.basis.z
	tr_fwd.y = 0.0
	tr_fwd = tr_fwd.normalized() if tr_fwd.length() > 0.01 else Vector3.FORWARD

	var c_pos := contenedor_sujeto.global_position
	var c_fwd := contenedor_sujeto.global_transform.basis.z
	c_fwd.y = 0.0
	c_fwd = c_fwd.normalized() if c_fwd.length() > 0.01 else Vector3.FORWARD

	var d_xz := Vector2(c_pos.x - p_slot.x, c_pos.z - p_slot.z).length()
	var dy := c_pos.y - p_slot.y
	var ang_err := rad_to_deg(acos(clampf(absf(c_fwd.dot(tr_fwd)), 0.0, 1.0)))

	return {
		"trailer": tr,
		"pos_local": slot["pos_local"],
		"d_xz": d_xz,
		"dy": dy,
		"ang_err": ang_err,
		"listo": (d_xz <= 1.25 and dy >= -0.50 and dy <= 1.25 and ang_err <= 18.0),
	}


func _actualizar_telemetria_y_alineacion() -> void:
	if not activo or not is_instance_valid(hud_grua):
		return

	var kmh := absf(_vel_forward) * 3.6
	if hud_grua.has_method("actualizar_telemetria"):
		hud_grua.call("actualizar_telemetria", kmh, boom_ang, boom_ext, spreader_yaw, is_instance_valid(contenedor_sujeto))

	var btn_ag: Button = hud_grua.get("btn_agarrar") as Button
	if not is_instance_valid(btn_ag):
		return

	if not is_instance_valid(contenedor_sujeto):
		var info := _evaluar_contenedor_agarrable()
		if info.is_empty():
			btn_ag.disabled = true
			btn_ag.text = "ACERCA EL GANCHO AL CONTENEDOR"
			_set_color_indicadores(Color(0.45, 0.48, 0.52), 0.5)
		elif bool(info["listo"]):
			btn_ag.disabled = false
			btn_ag.text = "APRETAR GANCHO (BLOQUEAR)"
			_set_color_indicadores(Color(0.18, 0.92, 0.38), 2.2)
		else:
			btn_ag.disabled = true
			var d_xz: float = float(info["d_xz"])
			var dy: float = float(info["dy"])
			var ang: float = float(info["ang_err"])
			if d_xz > 1.15:
				btn_ag.text = "CENTRA EL GANCHO (%.1fm)" % d_xz
			elif ang > 18.0:
				btn_ag.text = "ROTA EL GANCHO (%.0f°)" % ang
			elif dy > 1.05:
				btn_ag.text = "BAJA MÁS EL GANCHO (%.1fm)" % dy
			else:
				btn_ag.text = "SUBE UN POCO EL GANCHO"
			_set_color_indicadores(Color(0.95, 0.68, 0.16), 1.4)
	else:
		var slot_info := _evaluar_soltar_en_trailer()
		if not slot_info.is_empty() and float(slot_info["d_xz"]) < 5.5:
			if bool(slot_info["listo"]):
				btn_ag.disabled = false
				btn_ag.text = "SOLTAR EN TRÁILER"
				_set_color_indicadores(Color(0.18, 0.92, 0.38), 2.2)
			else:
				btn_ag.disabled = true
				var d_xz: float = float(slot_info["d_xz"])
				var dy: float = float(slot_info["dy"])
				var ang: float = float(slot_info["ang_err"])
				if d_xz > 1.25:
					btn_ag.text = "ALINEA SOBRE TRÁILER (%.1fm)" % d_xz
				elif ang > 18.0:
					btn_ag.text = "ROTA CONTENEDOR (%.0f°)" % ang
				else:
					btn_ag.text = "BAJA SOBRE EL TRÁILER (%.1fm)" % dy
				_set_color_indicadores(Color(0.95, 0.68, 0.16), 1.4)
		else:
			# Permitir soltar en el patio/pila si está cerca del suelo
			var altura_suelo := contenedor_sujeto.global_position.y - global_position.y
			var cerca_suelo := altura_suelo <= 0.85
			btn_ag.disabled = not cerca_suelo
			btn_ag.text = "SOLTAR EN PATIO" if cerca_suelo else "LLEVA AL TRÁILER O BAJA AL SUELO"
			_set_color_indicadores(Color(0.25, 0.78, 0.95) if cerca_suelo else Color(0.88, 0.68, 0.28), 1.2)


func _set_color_indicadores(col: Color, energia: float) -> void:
	if is_instance_valid(_mat_ind_spreader):
		_mat_ind_spreader.albedo_color = col
		_mat_ind_spreader.emission = col
		_mat_ind_spreader.emission_energy_multiplier = energia


func _on_btn_agarrar_soltar() -> void:
	if not activo:
		return
	if not is_instance_valid(contenedor_sujeto):
		var info := _evaluar_contenedor_agarrable()
		if info.is_empty() or not bool(info["listo"]):
			return
		_agarrar_contenedor(info["contenedor"] as Node3D)
	else:
		var slot_info := _evaluar_soltar_en_trailer()
		if not slot_info.is_empty() and bool(slot_info["listo"]):
			_soltar_contenedor(true, slot_info["trailer"] as Node3D, slot_info["pos_local"] as Vector3)
		else:
			var altura_suelo := contenedor_sujeto.global_position.y - global_position.y
			if altura_suelo <= 0.85:
				_soltar_contenedor(false, null, Vector3.ZERO)


func _agarrar_contenedor(cont: Node3D) -> void:
	if not is_instance_valid(cont) or not is_instance_valid(punto_contenedor):
		return
	contenedor_sujeto = cont
	_contenedor_origen_padre = cont.get_parent()

	# Desactivar colisiones del contenedor mientras está sujeto al spreader para no pelear con el chasis
	_contenedor_cols_desactivadas.clear()
	_toggle_colisiones_recursivo(cont, true, _contenedor_cols_desactivadas)
	if cont is CollisionObject3D:
		var co := cont as CollisionObject3D
		co.collision_layer = 0
		co.collision_mask = 0

	# Adjuntar exactamente debajo del PuntoContenedor (el techo del contenedor es y=2.591)
	if cont.get_parent():
		cont.get_parent().remove_child(cont)
	punto_contenedor.add_child(cont)
	cont.position = Vector3(0.0, -2.591, 0.0)
	cont.rotation = Vector3.ZERO

	# Ajustar masa física real de la Reach Stacker cargada
	var es_40 := str(cont.get_meta("tipo", "")).contains("40") or cont.scene_file_path.contains("40")
	mass = MASA_VACIA_KG + (MASA_CONT_40_KG if es_40 else MASA_CONT_20_KG)
	center_of_mass = Vector3(0.0, 1.15, 0.35)

	if is_instance_valid(_sfx_lock):
		_sfx_lock.play()
	contenedor_agarrado.emit(self, cont)


func _soltar_contenedor(en_trailer: bool, trailer: Node3D, pos_local_trailer: Vector3) -> void:
	if not is_instance_valid(contenedor_sujeto):
		return
	var cont := contenedor_sujeto
	var g_xf := cont.global_transform
	contenedor_sujeto = null

	if cont.get_parent():
		cont.get_parent().remove_child(cont)

	if en_trailer and is_instance_valid(trailer):
		trailer.add_child(cont)
		cont.position = pos_local_trailer
		cont.rotation = Vector3.ZERO
		# Mantener desactivado el StaticBody3D hijo del RigidBody3D del tráiler para evitar auto-colisiones explosivas
		if cont is CollisionObject3D:
			var co_t := cont as CollisionObject3D
			co_t.collision_layer = 0
			co_t.collision_mask = 0
		for cs in _contenedor_cols_desactivadas:
			if is_instance_valid(cs):
				cs.disabled = true
	else:
		var destino_padre: Node = _contenedor_origen_padre if is_instance_valid(_contenedor_origen_padre) else get_parent()
		destino_padre.add_child(cont)
		cont.global_transform = g_xf
		# Nivelar horizontalmente al soltar en el suelo
		var yaw_c := cont.global_rotation.y
		cont.global_rotation = Vector3(0.0, yaw_c, 0.0)
		cont.global_position.y = maxf(cont.global_position.y, global_position.y)
		# Reactivar colisiones del contenedor solo cuando vuelve al patio (fuera del tráiler)
		if cont is CollisionObject3D:
			var co_p := cont as CollisionObject3D
			co_p.collision_layer = 1
			co_p.collision_mask = 1
		for cs in _contenedor_cols_desactivadas:
			if is_instance_valid(cs):
				cs.disabled = false
	_contenedor_cols_desactivadas.clear()

	# Restaurar masa vacía de la grúa
	mass = MASA_VACIA_KG
	center_of_mass = Vector3(0.0, 0.85, 1.15)

	if is_instance_valid(_sfx_lock):
		_sfx_lock.play()
	contenedor_soltado.emit(self, cont, en_trailer, trailer)


func _toggle_colisiones_recursivo(n: Node, desactivar: bool, lista: Array[CollisionShape3D]) -> void:
	for h in n.get_children():
		if h is CollisionShape3D:
			var cs := h as CollisionShape3D
			if not cs.disabled and desactivar:
				cs.disabled = true
				lista.append(cs)
		_toggle_colisiones_recursivo(h, desactivar, lista)


func _actualizar_audio(gas: float, _freno: float, rev: bool, ji: Vector2, jd: Vector2) -> void:
	var mov_hidr := ji.length() + jd.length() > 0.08 or Input.is_key_pressed(KEY_R) or Input.is_key_pressed(KEY_F) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E)
	if is_instance_valid(_sfx_motor):
		var carga := clampf(gas * 0.75 + absf(_vel_forward) / VEL_MAX_FWD * 0.35 + (0.28 if mov_hidr else 0.0), 0.0, 1.0)
		_sfx_motor.pitch_scale = lerpf(0.84, 1.48, carga)
		_sfx_motor.volume_db = lerpf(-10.0, -3.5, carga)
	if is_instance_valid(_sfx_hidr):
		if mov_hidr and not _sfx_hidr.playing:
			_sfx_hidr.play()
		elif not mov_hidr and _sfx_hidr.playing:
			_sfx_hidr.stop()
	if is_instance_valid(_sfx_rev):
		var en_rev := rev and _vel_forward < -0.25
		if en_rev and not _sfx_rev.playing:
			_sfx_rev.play()
		elif not en_rev and _sfx_rev.playing:
			_sfx_rev.stop()
