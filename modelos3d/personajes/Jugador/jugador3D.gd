extends CharacterBody3D

const SENSIBILIDAD_1P = 0.0015
const PITCH_MIN = -PI/4.0
const PITCH_MAX = PI/3.5
const LERP_ROTACION = 10.0
const LERP_ROTACION_1P = 3.5
const ZOOM_MIN = 1.8
const ZOOM_MAX = 6.5
const FOV_1P = 72.0
const TILT_MAX = 0.045
const TILT_LERP = 8.0
const BOB_FREQ_CAMINAR = 1.8
const BOB_FREQ_CORRER = 2.6
const BOB_AMP_Y = 0.025
const BOB_AMP_X = 0.015
const COYOTE_TIME = 0.12
const LERP_AGACHAR = 12.0
const BLEND_LOCOMOCION = 0.25
const BLEND_OTROS = 0.16
const CAM_1P_OFFSET = Vector3(0, 1.65, 0.05)
const CAM_1P_FORWARD = 0.34
const YAW_1P_MAX = PI * 0.72
const ZOOM_1P = 0.0
const AUTO_CENTER_DELAY = 3.0
const AUTO_CENTER_LERP = 2.5

const ANIM_IDLE = "Idle"
const ANIM_CAMINAR = "caminar"
const ANIM_CORRER = "corriendo2"
const ANIM_SALTAR = "Saltar Corriendo"
const ANIM_AGACHARSE = "Agacharse"
const ANIM_CONDUCIR = "Conducir"
const ANIM_CARGAR_IDLE = "IdleCargarCaja"
const ANIM_CARGAR_CAMINAR = "CaminarCargarCaja"

@export_group("Nodos")
@export var spring_arm_path: NodePath = ^"SpringArm3D"
@export var ui_pie_path: NodePath = ^"UIpie"

@export_group("Velocidades de Movimiento")
@export_range(1.0, 10.0, 0.1) var v_caminar: float = 4.0
@export_range(5.0, 20.0, 0.1) var v_correr: float = 7.5
@export_range(1.0, 10.0, 0.1) var v_salto: float = 5.0
@export_range(0.0, 10.0, 0.1) var impulso_salto_fwd: float = 2.5
@export_range(1.0, 10.0, 0.1) var v_agachado: float = 2.0

@export_group("Fisicas y Control")
@export_range(1.0, 50.0, 0.5) var aceleracion: float = 18.0
@export_range(1.0, 50.0, 0.5) var friccion: float = 14.0
@export_range(0.1, 1.0, 0.05) var control_aire: float = 0.35
@export_range(0.0, 1.0, 0.05) var altura_paso: float = 0.4
@export var permitir_teclado_movimiento: bool = true

@export_group("Camara y Sensibilidad")
@export var solo_touch_camara: bool = true
@export_range(0.0001, 0.01, 0.0001) var sensibilidad_raton: float = 0.0025
@export var invertir_eje_y: bool = false
@export_range(1.0, 10.0, 0.1) var zoom_default: float = 3.0
@export_range(50.0, 95.0, 1.0) var fov_base: float = 72.0
## Aumento dinámico suave del FOV al correr (sprint)
@export_range(0.0, 10.0, 0.5) var fov_sprint_boost: float = 3.5

@export_group("Configuracion Vehiculo")
@export var asiento_offset_pos: Vector3 = Vector3.ZERO
@export var asiento_offset_rot: Vector3 = Vector3.ZERO
@export var ocultar_modelo_conduciendo: bool = true

@export_group("Agarre de Caja")
## Posición de la caja respecto al jugador
@export var caja_offset_pos: Vector3 = Vector3(0.0435, 1.255, -0.345)
## Rotación de la caja respecto al jugador
@export var caja_offset_rot: Vector3 = Vector3(12.0, 0.0, 0.0)
## Ajuste de posición de la mano izquierda respecto a su punto base
@export var mano_izq_offset_pos: Vector3 = Vector3.ZERO
## Rotación (en grados) de la mano izquierda respecto a la caja
@export var mano_izq_offset_rot: Vector3 = Vector3.ZERO
## Ajuste de posición de la mano derecha respecto a su punto base
@export var mano_der_offset_pos: Vector3 = Vector3.ZERO
## Rotación (en grados) de la mano derecha respecto a la caja
@export var mano_der_offset_rot: Vector3 = Vector3.ZERO
## Si es verdadero, el IK forzará la rotación de la muñeca al objetivo del Marker3D. Si es falso, se usará rotación manual por código.
@export var ik_override_tip_basis: bool = false
## Hueso raíz para el IK del brazo izquierdo (ej: UpperArm_L, Shoulder_L o mixamorig_LeftShoulder)
@export var ik_izq_root_bone: String = "UpperArm_L"
## Hueso raíz para el IK del brazo derecho (ej: UpperArm_R, Shoulder_R o mixamorig_RightShoulder)
@export var ik_der_root_bone: String = "UpperArm_R"
## Rotación extra (en grados) para el hombro izquierdo
@export var hombro_izq_offset_rot: Vector3 = Vector3.ZERO
## Rotación extra (en grados) para el hombro derecho
@export var hombro_der_offset_rot: Vector3 = Vector3.ZERO

@export_group("Posicionamiento Tableta")
## Posición local de la tableta cuando el jugador la lleva en las manos
@export var tableta_offset_pos: Vector3 = Vector3(0.06, 1.285, -0.475)
## Rotación local de la tableta (grados) cuando el jugador la lleva en las manos
@export var tableta_offset_rot: Vector3 = Vector3(15.49, 0.0, 0.0)

var _modelo: Node3D
var _camera: Camera3D
var _camara_1p: Camera3D
var _cabeza: Node
var _skeleton: Skeleton3D
var _cabeza_bone_idx = -1
var _hips_bone_idx = -1
var _spine_bone_idx = -1
var _hips_offset_y: float = 0.0
var _spine_rot_x: float = 0.0
var _hips_base_pos: Vector3 = Vector3.ZERO
var _spine_base_rot: Quaternion = Quaternion.IDENTITY
var _tiene_base_bones: bool = false
var _vigneta_layer: CanvasLayer
var _collision_shape: CollisionShape3D

@onready var spring_arm = get_node_or_null(spring_arm_path) as SpringArm3D
@onready var ui_pie = get_node_or_null(ui_pie_path) as CanvasLayer
@onready var firestore = null
var anim_player: AnimationPlayer
@export var debug_interaction: bool = false

var _camara_yaw = 0.0
var _camara_pitch = 0.0
var _camara_tilt = 0.0
var _bob_tiempo = 0.0
var _bob_offset = Vector3.ZERO
var _auto_center_timer = 0.0
var _shake_mag = 0.0
var _spring_arm_pos_base = Vector3.ZERO
var _vel_horizontal = Vector3.ZERO
var _en_aire = false
var _coyote_timer = 0.0
var _anim_actual = ""
var _agachado = false
var esta_agachado: bool:
	get:
		return _agachado
	set(value):
		_set_agachado(value)
var _primera_persona = true
var _agachado_t = 0.0
var _anim_lock = false
var _reproduciendo_agachado_reverso = false
var _zona_camara_activa = false
var _zoom_guardado = 3.5
var _conduciendo = false
var _entrando_vehiculo: bool = false
var _fade_vehiculo_layer: CanvasLayer = null
var _fade_vehiculo_rect: ColorRect = null
var _recien_bajado_timer: float = 0.0
var _recien_subido_timer: float = 0.0
var _autosave_timer: float = 0.0
const AUTOSAVE_INTERVAL: float = 15.0
var _vehiculo_actual: Node3D
var _vehiculo_cerca: Node3D
var _asiento_cache: Node3D
var _volante_cache: Node3D
var _ui_boton_interactuar: Button
var _ui_joystick: Node
var _pos_objetivo: Vector3 = Vector3.ZERO
var _rot_y_objetivo: float = 0.0
var celular: CanvasLayer = null
var inventario: CanvasLayer = null
var item_en_mano_ctrl: ControladorItemEnMano = null
var tienda_ui: TiendaUI = null
const ControladorManosConduccionScript = preload("res://codigo/entidades/jugador/ControladorManosConduccion.gd")

var mano_izq_ik: SkeletonIK3D = null
var mano_der_ik: SkeletonIK3D = null
var controlador_manos_conduccion: Node = null
var caja_agarrada: Node3D = null
var _mano_izq_base_rot: Vector3 = Vector3.ZERO
var _mano_der_base_rot: Vector3 = Vector3.ZERO
var _mano_izq_base_pos: Vector3 = Vector3.ZERO
var _mano_der_base_pos: Vector3 = Vector3.ZERO
var _ultima_pos_segura: Vector3 = Vector3.ZERO
var _tiene_pos_segura: bool = false
var _spawn_estabilizar_timer: float = 0.0


func _recursive_find_by_name(node: Node, target: String) -> Node:
	if node == null:
		return null
	if node.name == target:
		return node
	for child in node.get_children():
		if child is Node:
			var res = _recursive_find_by_name(child, target)
			if res:
				return res
	return null

func _es_modo_prueba() -> bool:
	if get_meta("en_modo_prueba", false):
		return true
	var cs := get_tree().current_scene if get_tree() else null
	if cs and cs.scene_file_path != "":
		var sp := cs.scene_file_path.to_lower()
		if "academia_licencias" in sp or "/pruebas/" in sp:
			return true
	return false

func _ready():
	add_to_group("jugador")
	# Configuración para subir aceras/escalones automáticamente
	floor_constant_speed = true
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(65.0)
	safe_margin = maxf(safe_margin, 0.03)
	
	_modelo = get_node_or_null("Modelo")
	if not _modelo:
		for h in get_children():
			if h is Node3D and not (h is SpringArm3D or h is CollisionShape3D or h is Camera3D or h is AudioStreamPlayer3D or h is RayCast3D or h is Marker3D):
				_modelo = h
				break
	
	_skeleton = _buscar_nodo_tipo(self, "Skeleton3D")
	if _skeleton:
		_cabeza_bone_idx = _buscar_hueso(["Head", "mixamorig_Head"])
		_hips_bone_idx = _buscar_hueso(["Hips", "mixamorig_Hips"])
		_spine_bone_idx = _buscar_hueso(["Spine", "mixamorig_Spine"])
		if _hips_bone_idx >= 0:
			_hips_base_pos = _skeleton.get_bone_rest(_hips_bone_idx).origin
		if _spine_bone_idx >= 0:
			_spine_base_rot = _skeleton.get_bone_rest(_spine_bone_idx).basis.get_rotation_quaternion()
		_tiene_base_bones = true
		
		# Crear nodos IK de las manos para agarrar cajas programáticamente
		var izq_root := _nombre_hueso(["Shoulder_L", "UpperArm_L", "mixamorig_LeftShoulder"])
		var izq_tip := _nombre_hueso(["Hand_L", "mixamorig_LeftHand"])
		if izq_root != &"" and izq_tip != &"":
			mano_izq_ik = SkeletonIK3D.new()
			mano_izq_ik.name = "ManoIzquierdaIK"
			mano_izq_ik.root_bone = izq_root
			mano_izq_ik.tip_bone = izq_tip
			mano_izq_ik.override_tip_basis = false # Desactivado para rotar la muñeca manualmente sin bugs
			_skeleton.add_child(mano_izq_ik)
		
		var der_root := _nombre_hueso(["Shoulder_R", "UpperArm_R", "mixamorig_RightShoulder"])
		var der_tip := _nombre_hueso(["Hand_R", "mixamorig_RightHand"])
		if der_root != &"" and der_tip != &"":
			mano_der_ik = SkeletonIK3D.new()
			mano_der_ik.name = "ManoDerechaIK"
			mano_der_ik.root_bone = der_root
			mano_der_ik.tip_bone = der_tip
			mano_der_ik.override_tip_basis = false # Desactivado para rotar la muñeca manualmente sin bugs
			_skeleton.add_child(mano_der_ik)

		controlador_manos_conduccion = ControladorManosConduccionScript.new()
		controlador_manos_conduccion.name = "ControladorManosConduccion"
		controlador_manos_conduccion.process_priority = 10
		_skeleton.add_child(controlador_manos_conduccion)
		controlador_manos_conduccion.configurar(self, _modelo, _skeleton, mano_izq_ik, mano_der_ik)
	
	anim_player = _buscar_nodo_tipo(self, "AnimationPlayer")
	if anim_player:
		anim_player.playback_default_blend_time = BLEND_LOCOMOCION
		for nombre_loop in [ANIM_IDLE, ANIM_CAMINAR, ANIM_CORRER, "CaminarAgachado", "GirarIzq", "GirarDer", ANIM_CONDUCIR, ANIM_CARGAR_IDLE, ANIM_CARGAR_CAMINAR]:
			if anim_player.has_animation(nombre_loop):
				var anim_res := anim_player.get_animation(nombre_loop)
				if anim_res:
					anim_res.loop_mode = Animation.LOOP_LINEAR
		for nombre_unica in ["Saltar", "Saltar Corriendo", "AbrirPuerta"]:
			if anim_player.has_animation(nombre_unica):
				var anim_u := anim_player.get_animation(nombre_unica)
				if anim_u:
					anim_u.loop_mode = Animation.LOOP_NONE
		if anim_player.has_animation(ANIM_AGACHARSE):
			var anim_agachar := anim_player.get_animation(ANIM_AGACHARSE)
			if anim_agachar:
				anim_agachar.loop_mode = Animation.LOOP_NONE
		_reproducir_anim(ANIM_IDLE, 0.0)
		anim_player.animation_finished.connect(_on_animation_finished)
	
	if not spring_arm:
		spring_arm = _buscar_nodo_tipo(self, "SpringArm3D")
	
	if spring_arm:
		_camera = spring_arm.get_node_or_null("Camera3D")
		_camara_yaw = rotation.y + spring_arm.rotation.y
		_camara_pitch = spring_arm.rotation.x
		_spring_arm_pos_base = spring_arm.position
		spring_arm.spring_length = zoom_default
		_zoom_guardado = zoom_default
	
	if not _camera:
		for h in get_children():
			if h is Camera3D:
				_camera = h
				break
	
	if not _camera:
		# En modo multijugador NO buscar en toda la escena — podria capturar
		# la camara de otro jugador y luego perderla cuando ese jugador sea liberado.
		if not multiplayer.has_multiplayer_peer():
			_camera = _find_closest_camera()
	
	if _camera:
		_camera.fov = fov_base
		# Asegurar que la cámara del jugador NUNCA renderice la capa 2 (GPS/Minimapa)
		_camera.cull_mask = _camera.cull_mask & ~2
	
	var root = get_tree().current_scene if (get_tree() and get_tree().current_scene) else self
	_camara_1p = root.find_child("PrimeraPersona", true, false)
	if _camara_1p:
		_camara_1p.fov = fov_base
	if _camara_1p:
		# Asegurar que la cámara de 1ª persona tampoco renderice la capa 2 (GPS/Minimapa)
		_camara_1p.cull_mask = _camara_1p.cull_mask & ~2
	_cabeza = root.find_child("Cabeza", true, false)
	_collision_shape = _buscar_nodo_tipo(self, "CollisionShape3D")
	
	# Evitar que el jugador absorba velocidades de cuerpos cinemáticos (tráfico) y salga despedido
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	platform_floor_layers = 1
	collision_mask |= 4 # Detectar tráfico IA (capa 3) sin pisarlo como plataforma
	
	_pos_objetivo = global_position
	_rot_y_objetivo = rotation.y
	_spawn_estabilizar_timer = 0.85
	velocity = Vector3.ZERO
	_vel_horizontal = Vector3.ZERO
	set_physics_process(false)

	# Esperar un frame para dar tiempo a que la UI y colisiones del mapa se registren
	await get_tree().process_frame

	var es_multijugador := multiplayer and multiplayer.has_multiplayer_peer()
	var datos = get_node_or_null("/root/DatosUsuario")
	if not es_multijugador and not _es_modo_prueba() and datos and datos.guardado_player_scene != "":
		var current_scene_path = get_tree().current_scene.scene_file_path if get_tree() and get_tree().current_scene else ""
		if current_scene_path == datos.guardado_player_scene:
			if datos.guardado_player_pos != Vector3.ZERO:
				global_position = datos.guardado_player_pos
				rotation.y = datos.guardado_player_rot_y
				# Evitar aparecer incrustado dentro de la cabina de un vehículo restaurado
				var gv_spawn := get_node_or_null("/root/GestorVehiculos")
				if gv_spawn and gv_spawn.has_method("calcular_punto_salida_seguro"):
					for v_jug in get_tree().get_nodes_in_group("vehiculo_jugador"):
						if v_jug is Node3D and is_instance_valid(v_jug):
							var vj := v_jug as Node3D
							var d_xz := Vector2(global_position.x - vj.global_position.x, global_position.z - vj.global_position.z).length()
							if d_xz < 1.35 and absf(global_position.y - vj.global_position.y) < 2.2:
								global_position = gv_spawn.call("calcular_punto_salida_seguro", self, vj)
								break
				print("[jugador3D] Cargada posición guardada: ", global_position)

	# Asegurar altura limpia sobre el suelo estático al aparecer/respawnear (evita caer por márgenes de 0mm o lag de carga)
	velocity = Vector3.ZERO
	_vel_horizontal = Vector3.ZERO
	_ajustar_altura_aparicion()
	_verificar_seguridad_mapa(true)
	if not _tiene_pos_segura:
		var res_ini := _raycast_suelo_estatico(global_position.y + 5.0, global_position.y - 10.0, global_position)
		if not res_ini.is_empty():
			_ultima_pos_segura = global_position
			_tiene_pos_segura = true
	_pos_objetivo = global_position
	_rot_y_objetivo = rotation.y
	_spawn_estabilizar_timer = 0.65
	set_physics_process(true)

	# Instanciar UIPie dinámicamente si no está presente en la escena (solo si somos autoridad local)
	var ui_node = ui_pie if ui_pie else null
	if not multiplayer.has_multiplayer_peer() or is_multiplayer_authority():
		if not ui_node:
			if get_tree() and get_tree().has_method("get_current_scene"):
				var cs = get_tree().get_current_scene()
				if cs:
					ui_node = cs.find_child("UIpie", true, false)
		
		if not ui_node:
			var uipie_scene_path = "res://interfaz/hud/a_pie/UiPie.tscn"
			if ResourceLoader.exists(uipie_scene_path):
				var uipie_scene = load(uipie_scene_path)
				if uipie_scene:
					ui_node = uipie_scene.instantiate()
					# Añadirlo al root o a la escena actual para que no sea afectado por transformaciones 3D
					if get_tree() and get_tree().current_scene:
						get_tree().current_scene.add_child.call_deferred(ui_node)
					else:
						add_child(ui_node)
					print("[jugador3D] UIpie instanciada e integrada por código dinámicamente.")
			else:
				printerr("[jugador3D] No se encontró el archivo de escena: ", uipie_scene_path)

	if ui_node:
		# Aceptar tanto CanvasLayer (UIPie) como Control (zona específica)
		if ui_node is CanvasLayer:
			ui_pie = ui_node as CanvasLayer
			ui_pie.visible = not _conduciendo  # Asegurar visibilidad según el estado
		else:
			# si el nodo encontrado es la zona de cámara directamente, dejarlo en su lugar
			# y el código de conexión usará `z` más abajo
			pass

		# Intentar localizar el botón de interactuar de forma compatible
		if ui_pie:
			_ui_boton_interactuar = ui_pie.get_node_or_null("Controles/GridContainer/BotonEntrar")
			if not _ui_boton_interactuar:
				_ui_boton_interactuar = ui_pie.get_node_or_null("Controles/Interactuar")
			if not _ui_boton_interactuar:
				_ui_boton_interactuar = ui_pie.get_node_or_null("Controles/BotonInteractuar")
			if _ui_boton_interactuar:
				var cb_press = Callable(self, "_on_boton_entrar_pressed")
				if not _ui_boton_interactuar.pressed.is_connected(cb_press):
					_ui_boton_interactuar.pressed.connect(_on_boton_entrar_pressed)

		# Conectar señales de cámara: preferir el CanvasLayer `ui_pie`, fallback a la zona
		var z = null
		if ui_pie and ui_pie.has_signal("camara_movida"):
			if not ui_pie.is_connected("camara_movida", Callable(self, "_manejar_camara_tactil")):
				ui_pie.connect("camara_movida", Callable(self, "_manejar_camara_tactil"))
				_zona_camara_activa = true
			if ui_pie.has_signal("camara_pinch") and not ui_pie.is_connected("camara_pinch", Callable(self, "_on_camara_pinch")):
				ui_pie.connect("camara_pinch", Callable(self, "_on_camara_pinch"))
		else:
			# buscar zona interna o por grupo
			if ui_pie:
				z = ui_pie.get_node_or_null("Controles/ZonaCamara")
			if not z:
				z = get_tree().get_first_node_in_group("zona_camara")
			if z:
				if not z.is_connected("camara_movida", Callable(self, "_manejar_camara_tactil")):
					z.connect("camara_movida", Callable(self, "_manejar_camara_tactil"))
					_zona_camara_activa = true
				if z.has_signal("camara_pinch") and not z.is_connected("camara_pinch", Callable(self, "_on_camara_pinch")):
					z.connect("camara_pinch", Callable(self, "_on_camara_pinch"))

	# Conectar dinámicamente las zonas de entrada de vehículos al jugador
	# para que entrar en la collision de la puerta habilite la interacción.
	await get_tree().process_frame
	_connect_zonas_entrada()
	# Escuchar nodos añadidos para detectar ZonaEntrada instanciadas tarde
	if get_tree():
		var cb = Callable(self, "_on_node_added")
		if not get_tree().node_added.is_connected(cb):
			get_tree().node_added.connect(cb)
			if debug_interaction:
				print("jugador3D: conectado a node_added")
	
	if not _es_modo_pc():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # Juego táctil: nunca capturar el mouse
	_crear_vigneta()

	# Firestore: buscar nodo en la escena (o en /root) y conectar señales si está presente
	var tree = get_tree()
	var firebase_node = null
	if tree:
		var current = tree.current_scene
		if current:
			# Preferir Firestore/ Firebase dentro de la escena actual
			firebase_node = _recursive_find_by_name(current, "Firebase")
			if firebase_node:
				firestore = _recursive_find_by_name(firebase_node, "Firestore")
			else:
				firestore = _recursive_find_by_name(current, "Firestore")

		# Si no se encontró en la escena activa, buscar en el root (autoloads)
	if not firestore and tree:
		root = tree.get_root()
		firebase_node = _recursive_find_by_name(root, "Firebase")
		if firebase_node:
			firestore = _recursive_find_by_name(firebase_node, "Firestore")
		else:
			firestore = _recursive_find_by_name(root, "Firestore")
			
	if firestore:
		var cb_written = Callable(self, "_on_document_written")
		if firestore.has_signal("document_written") and not firestore.is_connected("document_written", cb_written):
			firestore.document_written.connect(cb_written)
		var cb_failed = Callable(self, "_on_document_write_failed")
		if firestore.has_signal("document_write_failed") and not firestore.is_connected("document_write_failed", cb_failed):
			firestore.document_write_failed.connect(cb_failed)
		# módulo alternativo: conectar write_task_completed si existe
		if firestore.has_signal("write_task_completed") and not firestore.is_connected("write_task_completed", cb_written):
			firestore.write_task_completed.connect(cb_written)

	if multiplayer.has_multiplayer_peer():
		_screen_log("[jugador3D] " + name + ": Iniciando chequeo de autoridad... is_multiplayer_authority antes = " + str(is_multiplayer_authority()) + ", auth = " + str(get_multiplayer_authority()))
		# IMPORTANTE: esperar un frame para que el MultiplayerSpawner haya asignado
		# la autoridad correcta (la asigna en la señal 'spawned' DESPUES de _ready()).
		await get_tree().process_frame
		_screen_log("[jugador3D] " + name + ": is_multiplayer_authority despues = " + str(is_multiplayer_authority()) + ", auth = " + str(get_multiplayer_authority()) + ", unique_id = " + str(multiplayer.get_unique_id()))
		if not is_multiplayer_authority():
			_screen_log("[jugador3D] " + name + ": No es authority. Liberando camaras y UI...")
			var cam = find_child("Camera3D", true, false)
			if cam: 
				_screen_log("[jugador3D] " + name + ": Liberando camara remota.")
				cam.queue_free()
			var cam1p = find_child("Camara1P", true, false)
			if cam1p: 
				_screen_log("[jugador3D] " + name + ": Liberando camara 1P remota.")
				cam1p.queue_free()
			var ui = find_child("UIpie", true, false)
			if ui: 
				_screen_log("[jugador3D] " + name + ": Liberando UIpie remota.")
				ui.queue_free()
		else:
			_screen_log("[jugador3D] " + name + ": SI ES AUTHORITY! Configurando camara local...")
			# Este es nuestro propio jugador — obtener camara fresca desde SpringArm3D
			# y hacerla activa. Usamos una referencia fresca en vez de _camera porque
			# _camera podria haber quedado invalida por los awaits anteriores.
			var cam_propia: Camera3D = null
			if spring_arm:
				cam_propia = spring_arm.get_node_or_null("Camera3D") as Camera3D
			if not cam_propia:
				cam_propia = find_child("Camera3D", true, false) as Camera3D
			if cam_propia:
				_camera = cam_propia
				_camera.cull_mask = _camera.cull_mask & ~2  # Nunca mostrar capa 2 (GPS/Minimapa) en cámara principal
				_camera.fov = fov_base
				_camera.make_current()
				_screen_log("[jugador3D] Camara activada para peer local: " + str(multiplayer.get_unique_id()) + " en nodo " + name)
			else:
				_screen_log("[jugador3D] " + name + ": ERROR: No se encontro camara propia!")

	# Esperar a que todo esté cargado y listo
	await get_tree().process_frame

	# Cargar tutorial/cinemática si es primera vez y no estamos en multijugador
	var debug_info = ""
	var datos_usuario = get_node_or_null("/root/DatosUsuario")
	if datos_usuario:
		var tutor_comp = datos_usuario.tutorial_completado
		var is_multi = multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		debug_info += "DatosUsuario: OK\n"
		debug_info += "tutorial_completado: " + str(tutor_comp) + "\n"
		debug_info += "es_multijugador: " + str(is_multi) + "\n"
		
		print("[jugador3D DEBUG] DatosUsuario detectado. tutorial_completado = ", tutor_comp, ", es_multijugador = ", is_multi)
		
		# Resetear temporalmente a false para pruebas si el usuario quiere probar de inmediato
		# DatosUsuario.tutorial_completado = false
		
		if not tutor_comp and not is_multi:
			var intro_script_path = "res://codigo/sistemas/narrativa/IntroCinematic.gd"
			var exists = ResourceLoader.exists(intro_script_path)
			debug_info += "Existe IntroCinematic.gd: " + str(exists) + "\n"
			print("[jugador3D DEBUG] ¿Existe el script en la ruta '", intro_script_path, "'? ", exists)
			
			if exists:
				var intro_script = load(intro_script_path)
				debug_info += "Script cargado: " + str(intro_script != null) + "\n"
				print("[jugador3D DEBUG] ¿Script cargado con éxito? ", intro_script != null)
				if intro_script:
					var intro_node = CanvasLayer.new()
					intro_node.set_script(intro_script)
					intro_node.name = "IntroCinematic"
					add_child(intro_node)
					debug_info += "IntroCinematic instanciada y agregada al jugador.\n"
					print("[jugador3D DEBUG] Nodo IntroCinematic instanciado y agregado como hijo de jugador3D.")
		else:
			if tutor_comp:
				debug_info += "Tutorial ya estaba completado. Omitiendo intro.\n"
				print("[jugador3D DEBUG] El tutorial ya está completado, no se muestra la cinemática.")
			if is_multi:
				debug_info += "Modo multijugador activo. Omitiendo intro.\n"
				print("[jugador3D DEBUG] Modo multijugador activo, omitiendo la cinemática.")
	else:
		debug_info += "ERROR: Autoload DatosUsuario no encontrado!\n"
		print("[jugador3D DEBUG] ERROR: Autoload DatosUsuario no encontrado.")

	# Instanciar el celular para el jugador local
	if not multiplayer.has_multiplayer_peer() or is_multiplayer_authority():
		var celular_scene_path = "res://interfaz/celular/sistema/CelularUI.tscn"
		if not ResourceLoader.exists(celular_scene_path):
			celular_scene_path = "res://interfaz/celular/CelularUI.tscn"
		if ResourceLoader.exists(celular_scene_path):
			var scene = load(celular_scene_path)
			if scene:
				var cel_node = scene.instantiate()
				cel_node.name = "CelularUI"
				add_child(cel_node)
				celular = cel_node
				print("[jugador3D] CelularUI instanciado desde escena visual para el jugador local.")
				
		var inv_scene_path = "res://interfaz/sistema/InventarioUI.tscn"
		if not ResourceLoader.exists(inv_scene_path):
			inv_scene_path = "res://interfaz/inventario/InventarioUI.tscn"
		if ResourceLoader.exists(inv_scene_path):
			var scene = load(inv_scene_path)
			if scene:
				var inv_node = scene.instantiate()
				inv_node.name = "InventarioUI"
				add_child(inv_node)
				inventario = inv_node
				print("[jugador3D] InventarioUI instanciado para el jugador local.")

		# Instanciar el controlador de item en mano / viewmodel para primera persona (estilo Minecraft)
		item_en_mano_ctrl = ControladorItemEnMano.new()
		item_en_mano_ctrl.name = "ControladorItemEnMano"
		add_child(item_en_mano_ctrl)
		var cam_init: Camera3D = get_camara_activa()
		if cam_init:
			item_en_mano_ctrl.vincular_jugador(self, cam_init)

		# Instanciar TiendaUI para el jugador
		tienda_ui = TiendaUI.new()
		tienda_ui.name = "TiendaUI"
		add_child(tienda_ui)
		tienda_ui.jugador_ref = self

		# Sin bloque en mano por defecto (solo se equipa si el jugador elige un ítem en el inventario)

	# A pie: forzar primera persona y ocultar modelo 3D
	_set_primera_persona(true)
	if _modelo:
		_modelo.hide()



func get_camara_activa() -> Camera3D:
	if is_instance_valid(_camera):
		return _camera
	if is_instance_valid(_camara_1p):
		return _camara_1p
	return get_viewport().get_camera_3d()

var _sm_pc_cache: Node = null
var _pc_cursor_libre_manual: bool = false

func _es_modo_pc() -> bool:
	if not is_instance_valid(_sm_pc_cache) and is_inside_tree():
		_sm_pc_cache = get_node_or_null("/root/SettingsManager")
	return is_instance_valid(_sm_pc_cache) and bool(_sm_pc_cache.get("modo_pc"))

func _en_campo_texto() -> bool:
	var vp := get_viewport()
	if not vp:
		return false
	var focus := vp.gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit

func _hay_ui_modal_abierta() -> bool:
	var tree := get_tree()
	if tree and tree.paused:
		return true
	if _en_campo_texto():
		return true
	if is_instance_valid(celular) and celular.get("is_open") == true:
		return true
	if is_instance_valid(tienda_ui) and tienda_ui.visible:
		return true
	if is_instance_valid(inventario):
		var inv_panel = inventario.get("panel_container")
		if is_instance_valid(inv_panel) and inv_panel is CanvasItem:
			if (inv_panel as CanvasItem).visible:
				return true
	var ms := get_node_or_null("/root/MenuSystem")
	if ms:
		if ms.has_method("es_menu_abierto") and bool(ms.call("es_menu_abierto")):
			return true
		var ov_soc = ms.get("_overlay_social")
		if is_instance_valid(ov_soc) and ov_soc is CanvasLayer and (ov_soc as CanvasLayer).visible:
			for ch in ov_soc.get_children():
				if ch is CanvasItem and (ch as CanvasItem).visible:
					return true
	var sm := get_node_or_null("/root/SettingsManager")
	if sm:
		var inst_ui = sm.get("_instancia_ui")
		if is_instance_valid(inst_ui) and inst_ui is CanvasItem and (inst_ui as CanvasItem).visible:
			return true
	if tree and tree.root:
		var mapa_g := tree.root.find_child("ModalMapaGrande", true, false)
		if is_instance_valid(mapa_g) and mapa_g is CanvasLayer and (mapa_g as CanvasLayer).visible:
			return true
		for nodo_mod in tree.get_nodes_in_group("ui_modal_pc"):
			if is_instance_valid(nodo_mod):
				if nodo_mod is CanvasLayer and (nodo_mod as CanvasLayer).visible:
					return true
				elif nodo_mod is CanvasItem and (nodo_mod as CanvasItem).visible:
					return true
	return false

func _actualizar_modo_mouse_pc() -> void:
	if not _es_modo_pc():
		return
	if _hay_ui_modal_abierta() or Input.is_physical_key_pressed(KEY_ALT):
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(e):
	if has_meta("cinematic_active") and get_meta("cinematic_active"):
		return
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		return

	var en_pc: bool = _es_modo_pc()
	var en_texto: bool = _en_campo_texto()
	
	# Abrir/cerrar celular, tienda, inventario, objeto en mano (ignorar si se escribe texto)
	if e is InputEventKey and e.pressed and not e.echo and not en_texto:
		if e.keycode == KEY_P:
			if celular and celular.has_method("toggle_phone"):
				celular.toggle_phone()
				get_viewport().set_input_as_handled()
		elif not _conduciendo:
			if e.keycode == KEY_T:
				if tienda_ui:
					tienda_ui.toggle_tienda()
					get_viewport().set_input_as_handled()
			elif e.keycode == KEY_I:
				if inventario and inventario.has_method("toggle_inventario"):
					inventario.toggle_inventario()
					get_viewport().set_input_as_handled()
			elif e.keycode == KEY_G:
				if item_en_mano_ctrl and item_en_mano_ctrl.tiene_item_equipado():
					item_en_mano_ctrl.guardar_en_inventario()
					get_viewport().set_input_as_handled()
			elif e.keycode == KEY_E:
				if item_en_mano_ctrl and item_en_mano_ctrl.tiene_item_equipado() and (not tienda_ui or not tienda_ui.visible):
					item_en_mano_ctrl.usar_item()
					get_viewport().set_input_as_handled()

	# Clic izquierdo para golpear / usar el objeto en mano (y recapturar mouse en Modo PC)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if en_pc and not _hay_ui_modal_abierta() and not Input.is_physical_key_pressed(KEY_ALT):
			_pc_cursor_libre_manual = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if not _conduciendo and item_en_mano_ctrl and item_en_mano_ctrl.tiene_item_equipado():
			if not (tienda_ui and tienda_ui.visible) and not (celular and celular.get("is_open") == true):
				item_en_mano_ctrl.usar_item()
	if _conduciendo:
		return
	if e is InputEventMouseMotion and (en_pc or not (_zona_camara_activa or solo_touch_camara)):
		if en_pc and (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or _hay_ui_modal_abierta() or Input.is_physical_key_pressed(KEY_ALT)):
			pass
		else:
			var signo_y := -1.0 if invertir_eje_y else 1.0
			_camara_yaw -= e.relative.x * sensibilidad_raton
			_camara_pitch = clamp(_camara_pitch - e.relative.y * sensibilidad_raton * signo_y, PITCH_MIN, PITCH_MAX)
			_auto_center_timer = 0
	elif e is InputEventMouseButton and e.pressed and (en_pc or not solo_touch_camara):
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ajustar_zoom(-0.15)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ajustar_zoom(0.15)
	
	if not en_texto and _accion_event(e, ["crouch"]): # Solo crouch (tecla C)
		_set_agachado(not _agachado)
	if not en_texto and _accion_event(e, ["first_person"]): # first_person (tecla O)
		pass # 3ra persona a pie desactivada

func _process(_delta: float) -> void:
	if _es_modo_pc() and (not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()):
		_actualizar_modo_mouse_pc()
	if _conduciendo and is_instance_valid(_vehiculo_actual):
		if not multiplayer.has_multiplayer_peer() or is_multiplayer_authority():
			if not (is_instance_valid(controlador_manos_conduccion) and bool(controlador_manos_conduccion.esta_activo())):
				_manterner_en_vehiculo(_vehiculo_actual)

func _physics_process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		return
		
	# Actualizar posición y rotación de agarre en vivo para depuración en el Inspector
	if is_instance_valid(caja_agarrada) and (not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()):
		var es_tableta = caja_agarrada.name.to_lower().contains("tableta")
		if es_tableta:
			caja_agarrada.visible = false
			caja_agarrada.position = tableta_offset_pos
			caja_agarrada.rotation_degrees = tableta_offset_rot
			if mano_izq_ik and mano_izq_ik.is_running():
				mano_izq_ik.stop()
			if mano_der_ik and mano_der_ik.is_running():
				mano_der_ik.stop()
		else:
			var delta_y_caja: float = -_agachado_t * 0.48
			if _skeleton:
				var spine_idx: int = _buscar_hueso(["Chest", "Spine2", "mixamorig_Spine2", "Spine", "mixamorig_Spine", "Hips", "mixamorig_Hips"])
				if spine_idx >= 0:
					var pose_y: float = (_skeleton.global_transform * _skeleton.get_bone_global_pose(spine_idx)).origin.y
					var rest_y: float = (_skeleton.global_transform * _skeleton.get_bone_global_rest(spine_idx)).origin.y
					delta_y_caja = clampf(pose_y - rest_y, -0.65, 0.25)
			caja_agarrada.position = caja_offset_pos + Vector3(0.0, delta_y_caja, 0.0)
			caja_agarrada.rotation_degrees = caja_offset_rot
			
			if mano_izq_ik:
				mano_izq_ik.override_tip_basis = ik_override_tip_basis
				var root_izq := _nombre_hueso([ik_izq_root_bone, "UpperArm_L", "Shoulder_L", "mixamorig_LeftShoulder"])
				if root_izq != &"" and mano_izq_ik.root_bone != root_izq:
					var was_running = mano_izq_ik.is_running()
					if was_running:
						mano_izq_ik.stop()
					mano_izq_ik.root_bone = root_izq
					if was_running:
						mano_izq_ik.start()
						
			if mano_der_ik:
				mano_der_ik.override_tip_basis = ik_override_tip_basis
				var root_der := _nombre_hueso([ik_der_root_bone, "UpperArm_R", "Shoulder_R", "mixamorig_RightShoulder"])
				if root_der != &"" and mano_der_ik.root_bone != root_der:
					var was_running = mano_der_ik.is_running()
					if was_running:
						mano_der_ik.stop()
					mano_der_ik.root_bone = root_der
					if was_running:
						mano_der_ik.start()
				
			var marker_izq = caja_agarrada.get_node_or_null("SoporteManoIzquierda")
			if marker_izq and mano_izq_ik:
				marker_izq.position = Vector3(-0.2905, 0.065, 0.035) + mano_izq_offset_pos
				marker_izq.rotation_degrees = _mano_izq_base_rot + mano_izq_offset_rot
				if mano_izq_ik.target_node != marker_izq.get_path():
					mano_izq_ik.target_node = marker_izq.get_path()
				if not mano_izq_ik.is_running():
					mano_izq_ik.start()
				
			var marker_der = caja_agarrada.get_node_or_null("SoporteManoDerecha")
			if marker_der and mano_der_ik:
				marker_der.position = Vector3(0.2035, 0.065, 0.035) + mano_der_offset_pos
				marker_der.rotation_degrees = _mano_der_base_rot + mano_der_offset_rot
				if mano_der_ik.target_node != marker_der.get_path():
					mano_der_ik.target_node = marker_der.get_path()
				if not mano_der_ik.is_running():
					mano_der_ik.start()
				
			# Modificar directamente las muñecas/manos (tip bones) y hombros solo si hay offset manual
			if _skeleton:
				if mano_izq_offset_rot != Vector3.ZERO:
					var left_hand_idx = _buscar_hueso(["Hand_L", "mixamorig_LeftHand"])
					if left_hand_idx >= 0:
						var q = Quaternion.from_euler(mano_izq_offset_rot * (PI / 180.0))
						_skeleton.set_bone_pose_rotation(left_hand_idx, q)
						
				if mano_der_offset_rot != Vector3.ZERO:
					var right_hand_idx = _buscar_hueso(["Hand_R", "mixamorig_RightHand"])
					if right_hand_idx >= 0:
						var q = Quaternion.from_euler(mano_der_offset_rot * (PI / 180.0))
						_skeleton.set_bone_pose_rotation(right_hand_idx, q)
						
				if hombro_izq_offset_rot != Vector3.ZERO:
					var left_shoulder_idx = _buscar_hueso(["Shoulder_L", "mixamorig_LeftShoulder"])
					if left_shoulder_idx >= 0:
						var q = Quaternion.from_euler(hombro_izq_offset_rot * (PI / 180.0))
						_skeleton.set_bone_pose_rotation(left_shoulder_idx, q)
						
				if hombro_der_offset_rot != Vector3.ZERO:
					var right_shoulder_idx = _buscar_hueso(["Shoulder_R", "mixamorig_RightShoulder"])
					if right_shoulder_idx >= 0:
						var q = Quaternion.from_euler(hombro_der_offset_rot * (PI / 180.0))
						_skeleton.set_bone_pose_rotation(right_shoulder_idx, q)

	# Auto-save player position & current scene path
	if not _es_modo_prueba() and (not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()):
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			_guardar_posicion_rapida()

	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		global_position = global_position.lerp(_pos_objetivo, delta * 20.0)
		rotation.y = lerp_angle(rotation.y, _rot_y_objetivo, delta * 20.0)
		if anim_player and _anim_actual != "":
			anim_player.play(_anim_actual)
		return
	if _conduciendo:
		if _recien_subido_timer > 0.0:
			_recien_subido_timer = maxf(_recien_subido_timer - delta, 0.0)
		if _vehiculo_actual:
			var gv := get_node_or_null("/root/GestorVehiculos")
			if gv and gv.has_method("asegurar_vehiculo_sobre_mapa") and _vehiculo_actual is RigidBody3D:
				var prev_seg_v: Vector3 = _vehiculo_actual.get_meta("_pos_segura_mapa", Vector3.ZERO)
				_vehiculo_actual.set_meta("_pos_segura_mapa", gv.asegurar_vehiculo_sobre_mapa(_vehiculo_actual, prev_seg_v))
			_manterner_en_vehiculo(_vehiculo_actual)
			# Cooldown tras subir para evitar que la misma pulsación de F que sube al jugador lo baje en el mismo frame
			# En Modo PC, ESC (ui_cancel) NO baja al jugador del vehículo (solo F / interactuar)
			var quiere_bajar: bool = Input.is_action_just_pressed("interactuar") or (not _es_modo_pc() and Input.is_action_just_pressed("ui_cancel"))
			if _recien_subido_timer <= 0.0 and quiere_bajar:
				_salir_del_vehiculo()
		return
	if _entrando_vehiculo:
		return
	
	if _recien_bajado_timer > 0.0:
		_recien_bajado_timer -= delta
	if _spawn_estabilizar_timer > 0.0:
		_spawn_estabilizar_timer = maxf(_spawn_estabilizar_timer - delta, 0.0)
	
	_actualizar_boton_interactuar()
	_procesar_interaccion_vehiculo()
	
	var suelo = is_on_floor()
	var recien_aterrizado = _en_aire and suelo
	_en_aire = not suelo
	_coyote_timer = COYOTE_TIME if suelo else max(_coyote_timer - delta, 0)
	
	if _en_aire:
		if _spawn_estabilizar_timer > 0.0:
			# Durante el primer instante tras respawnear, si el mapa aún no registra suelo abajo, no dejar caer al vacío
			var res_suelo_spawn := _raycast_suelo_estatico(global_position.y + 15.0, global_position.y - 30.0, global_position)
			if res_suelo_spawn.is_empty():
				velocity.y = 0.0
			else:
				velocity += get_gravity() * delta
				velocity.y = maxf(velocity.y, -4.5)
		else:
			velocity += get_gravity() * delta
		# Empuje constante "oculto" mientras el jugador gana altura en el aire
		if velocity.y > 0.1:
			var fwd_dir = Vector3(-sin(_camara_yaw), 0, -cos(_camara_yaw)).normalized()
			velocity += fwd_dir * (impulso_salto_fwd * 2.0 * delta)
	
	var en_cinematica: bool = has_meta("cinematic_active") and bool(get_meta("cinematic_active"))
	if not en_cinematica and _accion_just_pressed(["jump"]) and _coyote_timer > 0:
		_recien_bajado_timer = 0.0
		velocity.y = v_salto
		# Impulso para compensar animaciones con desplazamiento (Root Motion)
		var fwd_jump = Vector3(-sin(_camara_yaw), 0, -cos(_camara_yaw)).normalized()
		var impulso = fwd_jump * impulso_salto_fwd
		_vel_horizontal += impulso # Aplicamos a _vel_horizontal para que persista
		
		_coyote_timer = 0
		_en_aire = true
	
	var idir = _get_idir()
	var fwd = Vector3(-sin(_camara_yaw), 0, -cos(_camara_yaw))
	var side = Vector3(cos(_camara_yaw), 0, -sin(_camara_yaw))
	var cam_vp := get_viewport().get_camera_3d() if get_viewport() else null
	var usando_camara_externa := is_instance_valid(cam_vp) and cam_vp != _camera and cam_vp != _camara_1p
	if usando_camara_externa:
		var cf := -cam_vp.global_transform.basis.z
		cf.y = 0.0
		if cf.length_squared() > 0.0001:
			fwd = cf.normalized()
		var cs := cam_vp.global_transform.basis.x
		cs.y = 0.0
		if cs.length_squared() > 0.0001:
			side = cs.normalized()
	var dir = (side * idir.x + fwd * -idir.y).normalized()
	
	var run = (_accion_presionada(["run"]) or Input.is_key_pressed(KEY_SHIFT)) and idir.length() > 0.1 and not _agachado and not is_instance_valid(caja_agarrada)
	var v_obj = v_agachado if _agachado else (v_correr if run else v_caminar)
	var f_acc = control_aire if _en_aire else 1.0
	
	if _primera_persona and not usando_camara_externa:
		rotation.y = lerp_angle(rotation.y, _camara_yaw, delta * LERP_ROTACION_1P)
		_vel_horizontal = _vel_horizontal.lerp(dir * v_obj, delta * aceleracion * f_acc)
	elif dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * LERP_ROTACION)
		_vel_horizontal = _vel_horizontal.lerp(dir * v_obj, delta * aceleracion * f_acc)
	else:
		# Si estamos en el aire con impulso, reducimos drásticamente la fricción
		var friccion_aire = friccion * 0.05 if _en_aire else friccion
		_vel_horizontal = _vel_horizontal.lerp(Vector3.ZERO, delta * friccion_aire * f_acc)
	
	velocity.x = _vel_horizontal.x
	velocity.z = _vel_horizontal.z
	_agachado_t = lerp(_agachado_t, float(_agachado), delta * LERP_AGACHAR)
	_aplicar_camara(delta, idir, run)
	
	# Clamp de seguridad física anti-expulsión astronómica
	velocity.y = clampf(velocity.y, -45.0, 15.0)
	velocity.x = clampf(velocity.x, -25.0, 25.0)
	velocity.z = clampf(velocity.z, -25.0, 25.0)

	# Anti-túnel vertical: evitar que un pico de delta/gravedad atraviese mallas de grosor cero en 1 frame
	if not suelo and velocity.y < -3.0:
		var paso_y: float = absf(velocity.y * delta) + 0.25
		var res_tunel := _raycast_suelo_estatico(global_position.y + 0.3, global_position.y - paso_y, global_position)
		if not res_tunel.is_empty():
			var hit_y: float = (res_tunel["position"] as Vector3).y
			if global_position.y >= hit_y - 0.35:
				global_position.y = hit_y + 0.05
				velocity.y = 0.0
				suelo = true

	# Lógica para subir aceras/escalones
	if suelo and idir.length() > 0.1:
		move_and_slide()
		# Si colisionamos con una pared/acera horizontalmente estando en el suelo
		if is_on_wall():
			# Validar si el obstáculo es lo suficientemente bajo para subirlo (como un escalón o acera)
			# Lanzamos un rayo desde "altura_paso" (0.4m) hacia adelante. Si está libre, es un escalón.
			var espacio = get_world_3d().direct_space_state
			if espacio:
				var origen_rayo = global_position + Vector3(0.0, altura_paso + 0.05, 0.0)
				var destino_rayo = origen_rayo + dir * 0.75
				var query = PhysicsRayQueryParameters3D.create(origen_rayo, destino_rayo, 4294967295, [self])
				var result = espacio.intersect_ray(query)
				
				# Si el rayo no chocó con nada arriba, significa que el obstáculo es bajo
				if result.is_empty():
					velocity.y = v_salto * 0.65
					velocity.x = dir.x * v_obj
					velocity.z = dir.z * v_obj
					move_and_slide()
	else:
		move_and_slide()
		
	# Limitar velocidad resultante después de colisiones con cuerpos rígidos
	velocity.y = clampf(velocity.y, -45.0, 15.0)
	velocity.x = clampf(velocity.x, -25.0, 25.0)
	velocity.z = clampf(velocity.z, -25.0, 25.0)

	# Protección anti-caída bajo carretera/mapa (traspaso de mallas o vacío)
	_verificar_seguridad_mapa(false)
		
	_anim_loco(idir, run, suelo)
	
	# Animación sutil y realista de salto/aterrizaje por código en los huesos del humanoide
	if is_instance_valid(_skeleton):
		if not suelo:
			# En el aire: Cadera baja levemente y la espalda se inclina al caer rápido
			_hips_offset_y = lerp(_hips_offset_y, clamp(-velocity.y * 0.015, -0.22, 0.05), delta * 8.0)
			_spine_rot_x = lerp(_spine_rot_x, clamp(-velocity.y * 0.018, -0.05, 0.15), delta * 6.0)
		else:
			# En el suelo:
			if recien_aterrizado:
				# Impacto de caída: bajar cadera (doblar rodillas) e inclinar columna adelante
				_hips_offset_y = -0.35
				_spine_rot_x = 0.28
			else:
				# Recuperar postura original de la animación
				_hips_offset_y = lerp(_hips_offset_y, 0.0, delta * 9.0)
				_spine_rot_x = lerp(_spine_rot_x, 0.0, delta * 9.0)
		
		# Aplicar modificaciones de postura SIN acumulación infinita entre frames (no sobrescribir si está agachado)
		if (anim_player == null or not anim_player.is_playing()) and not _agachado and _anim_actual != ANIM_AGACHARSE:
			if _hips_bone_idx >= 0 and _tiene_base_bones:
				_skeleton.set_bone_pose_position(_hips_bone_idx, _hips_base_pos + Vector3(0.0, _hips_offset_y, 0.0))
			if _spine_bone_idx >= 0 and _tiene_base_bones:
				var tilt_offset := Quaternion(Vector3.RIGHT, _spine_rot_x)
				_skeleton.set_bone_pose_rotation(_spine_bone_idx, _spine_base_rot * tilt_offset)
			
	# Asegurar escala e inclinación base del modelo limpias
	if is_instance_valid(_modelo):
		_modelo.scale = Vector3.ONE
		_modelo.rotation.x = 0.0
	
	if multiplayer.has_multiplayer_peer() and is_multiplayer_authority():
		var anim_red: String = _anim_actual
		if _en_aire:
			anim_red = "Saltar Corriendo" if Vector2(velocity.x, velocity.z).length() > 1.2 else "Saltar"
		elif _agachado:
			anim_red = "CaminarAgachado" if idir.length() > 0.1 else "Agacharse"
		var net_j := get_node_or_null("/root/Network")
		if not multiplayer.is_server() and net_j and net_j.get("is_dedicated_vps") == true:
			actualizar_transform_remoto.rpc_id(1, global_position, rotation.y, velocity, anim_red, _conduciendo)
		else:
			var escena_j := get_tree().current_scene if get_tree() else null
			var mm_j := escena_j.get_node_or_null("MultiplayerManager") if escena_j else null
			if mm_j and mm_j.has_method("obtener_peers_listos"):
				var peers_listos: Array = mm_j.call("obtener_peers_listos", multiplayer.get_unique_id())
				for p in peers_listos:
					actualizar_transform_remoto.rpc_id(int(p), global_position, rotation.y, velocity, anim_red, _conduciendo)

func _anim_loco(idir, run, suelo):
	if _anim_lock:
		if _reproduciendo_agachado_reverso and idir.length() > 0.1:
			_reproduciendo_agachado_reverso = false
			_anim_lock = false
			_anim_actual = ""
		else:
			return
	
	# Si acaba de bajarse, evitar animaciones de caída/salto durante el tiempo de seguridad
	if _recien_bajado_timer > 0.0:
		if idir.length() > 0.1:
			_reproducir_anim(ANIM_CORRER if run else ANIM_CAMINAR)
		else:
			_reproducir_anim(ANIM_IDLE)
		return
			
	if not suelo:
		var anim_salto := ANIM_SALTAR if (run or Vector2(velocity.x, velocity.z).length() > 1.2) else "Saltar"
		var recien_salta := (_anim_actual != "Saltar" and _anim_actual != ANIM_SALTAR)
		_reproducir_anim(anim_salto, 0.08, 1.05)
		if recien_salta and anim_player and anim_player.has_animation(anim_salto) and velocity.y > 0.5:
			anim_player.seek(0.62, true)
	elif _agachado:
		if idir.length() > 0.1:
			_reproducir_anim("CaminarAgachado", BLEND_LOCOMOCION)
		else:
			_reproducir_anim(ANIM_AGACHARSE, 0.22)
	elif idir.length() > 0.1:
		_reproducir_anim(ANIM_CORRER if run else ANIM_CAMINAR)
	else:
		_reproducir_anim(ANIM_IDLE)

func _aplicar_camara(delta, idir, run):
	if not spring_arm: return
	
	if not _en_aire and velocity.length() > 0.5:
		_bob_tiempo += delta * (BOB_FREQ_CORRER if run else BOB_FREQ_CAMINAR) * TAU
		_bob_offset = Vector3(cos(_bob_tiempo*0.5)*BOB_AMP_X, sin(_bob_tiempo)*BOB_AMP_Y, 0)
	else:
		_bob_offset = _bob_offset.lerp(Vector3.ZERO, delta * 5)
	
	_shake_mag = move_toward(_shake_mag, 0, delta)
	var s = Vector3(randf_range(-1,1), randf_range(-1,1), 0) * _shake_mag
	var lean_axis := Input.get_axis("inclin-izq", "inclin-der")
	_camara_tilt = lerp(_camara_tilt, -lean_axis * 0.18 if _primera_persona else 0.0, delta * TILT_LERP)
	var off_h = _bob_offset.x + s.x + lean_axis * 0.38
	var off_v = _bob_offset.y + s.y
	
	if _camera:
		_camera.h_offset = off_h
		_camera.v_offset = off_v
	if _camara_1p:
		_camara_1p.h_offset = off_h
		_camara_1p.v_offset = off_v

	# FOV Dinámico suave al caminar y correr (sprint)
	var target_fov: float = fov_base + (fov_sprint_boost if (run and velocity.length() > 2.0) else 0.0)
	var cam_activa: Camera3D = get_camara_activa()
	if is_instance_valid(cam_activa):
		var nuevo_fov: float = lerpf(cam_activa.fov, target_fov, delta * 5.0)
		cam_activa.fov = nuevo_fov
		if _camera and _camera != cam_activa:
			_camera.fov = nuevo_fov
		if _camara_1p and _camara_1p != cam_activa:
			_camara_1p.fov = nuevo_fov

	if _primera_persona:
		spring_arm.rotation.y = clamp(wrapf(_camara_yaw - rotation.y, -PI, PI), -YAW_1P_MAX, YAW_1P_MAX)
		spring_arm.rotation.x = _camara_pitch
		spring_arm.rotation.z = _camara_tilt
		spring_arm.spring_length = ZOOM_1P
		var fwd = Vector3(-sin(_camara_yaw), 0, -cos(_camara_yaw))
		var head_local_pos := CAM_1P_OFFSET + Vector3(0.0, -_agachado_t * 0.5 + clampf(_hips_offset_y * 0.35, -0.25, 0.08), 0.0)
		spring_arm.global_position = to_global(head_local_pos) + fwd * CAM_1P_FORWARD
		if _camara_1p and _camera:
			_camara_1p.global_transform = _camera.global_transform
		if _cabeza:
			_cabeza.visible = false
		if is_instance_valid(caja_agarrada) and not caja_agarrada.name.to_lower().contains("tableta"):
			if _modelo and not _modelo.visible:
				_modelo.show()
		elif _modelo and _modelo.visible:
			_modelo.hide()
	else:
		if _cabeza:
			_cabeza.visible = true
		if _modelo and not _conduciendo and not _modelo.visible:
			_modelo.show()
		spring_arm.position = _spring_arm_pos_base
		spring_arm.spring_length = _zoom_guardado if _zoom_guardado > 0.25 else zoom_default
		spring_arm.rotation = Vector3(_camara_pitch, _camara_yaw - rotation.y, 0.0)
		
		# Solo centrar la cámara si el jugador está rotando hacia la dirección de movimiento
		# El bug ocurría porque _camara_yaw intentaba alinearse con rotation.y infinitamente
		if Vector2(velocity.x, velocity.z).length() > 0.5 and idir.length() > 0.1:
			_auto_center_timer += delta
			if _auto_center_timer >= AUTO_CENTER_DELAY:
				# Suavizamos el centrado para evitar giros bruscos
				_camara_yaw = lerp_angle(_camara_yaw, rotation.y + PI, delta * AUTO_CENTER_LERP)
		else:
			_auto_center_timer = 0.0

func _set_agachado(v):
	if v == _agachado: return
	_agachado = v
	if _agachado:
		_reproduciendo_agachado_reverso = false
		_anim_lock = false
		var idir: Vector2 = _get_idir()
		if idir.length() > 0.1:
			_reproducir_anim("CaminarAgachado", BLEND_LOCOMOCION)
		else:
			_reproducir_anim(ANIM_AGACHARSE, BLEND_OTROS)
	else:
		var idir: Vector2 = _get_idir()
		if idir.length() > 0.1:
			_reproduciendo_agachado_reverso = false
			_anim_lock = false
			_anim_actual = ""
		elif anim_player and anim_player.has_animation(ANIM_AGACHARSE):
			_reproduciendo_agachado_reverso = true
			_anim_lock = true
			_anim_actual = ANIM_AGACHARSE
			anim_player.play(ANIM_AGACHARSE, 0.12, -1.35, true)

func _set_primera_persona(v):
	var activar_1p := bool(v)
	var estaba_1p := bool(_primera_persona)
	_primera_persona = activar_1p
	if spring_arm and not estaba_1p and activar_1p and spring_arm.spring_length > 0.25:
		_zoom_guardado = spring_arm.spring_length
	# Si el jugador está dentro de un vehículo, solo guardar la preferencia sin tocar cámaras del camión
	if _conduciendo:
		return
	var dron_activo: bool = Engine.get_meta("dron_camara_activa", false)
	var cam_activa: Camera3D = get_camara_activa()
	if is_instance_valid(cam_activa):
		cam_activa.fov = fov_base
		if not dron_activo:
			cam_activa.make_current()
	if _camera:
		_camera.fov = fov_base
	if _camara_1p:
		_camara_1p.fov = fov_base
	if _cabeza:
		_cabeza.visible = true if dron_activo else (not activar_1p)
	if _modelo and not _conduciendo:
		if dron_activo:
			_modelo.show()
		elif activar_1p and not is_instance_valid(caja_agarrada):
			_modelo.hide()
		elif not activar_1p:
			_modelo.show()
	if spring_arm and not activar_1p:
		spring_arm.position = _spring_arm_pos_base
		spring_arm.spring_length = _zoom_guardado if _zoom_guardado > 0.25 else zoom_default
	if _vigneta_layer:
		_vigneta_layer.hide()
	if item_en_mano_ctrl:
		item_en_mano_ctrl.visible = activar_1p and item_en_mano_ctrl.tiene_item_equipado()

func alternar_primera_persona() -> bool:
	_set_primera_persona(not _primera_persona)
	return bool(_primera_persona)

func _subir_al_vehiculo(v):
	if not is_instance_valid(v):
		return
	if is_instance_valid(caja_agarrada) and not caja_agarrada.name.to_lower().contains("tableta"):
		for m in get_tree().get_nodes_in_group("mensajero_sistema"):
			if m.has_method("_mostrar_notificacion"):
				m.call("_mostrar_notificacion", "No puedes subir al vehiculo con una caja en las manos.")
				break
		return
	if _entrando_vehiculo or (_conduciendo and _vehiculo_actual == v):
		return
	_iniciar_secuencia_entrada_vehiculo(v)

func _asegurar_overlay_fade_vehiculo() -> ColorRect:
	if is_instance_valid(_fade_vehiculo_rect):
		return _fade_vehiculo_rect
	_fade_vehiculo_layer = CanvasLayer.new()
	_fade_vehiculo_layer.name = "FadeEntradaVehiculoLayer"
	_fade_vehiculo_layer.layer = 120
	add_child(_fade_vehiculo_layer)
	_fade_vehiculo_rect = ColorRect.new()
	_fade_vehiculo_rect.name = "FadeRect"
	_fade_vehiculo_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_vehiculo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_vehiculo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_vehiculo_layer.add_child(_fade_vehiculo_rect)
	return _fade_vehiculo_rect

func _buscar_asiento_vehiculo(v: Node3D) -> Node3D:
	if not is_instance_valid(v):
		return null
	if v.has_method("_find_seat_node"):
		var s = v.call("_find_seat_node")
		if s is Node3D and is_instance_valid(s) and not (s is MeshInstance3D):
			return s as Node3D
	for nombre in ["AsientoConductor", "Asiento Conductor", "Asiento"]:
		var n := v.find_child(nombre, true, false)
		if n is Node3D and not (n is MeshInstance3D):
			return n as Node3D
	for n in v.find_children("*asiento*", "", true, false):
		if n is Marker3D:
			return n as Node3D
	return null

func _buscar_volante_vehiculo(v: Node3D) -> Node3D:
	if not is_instance_valid(v):
		return null
	for nombre in ["VolanteDragon", "Volante", "Volante_001"]:
		var n := v.find_child(nombre, true, false)
		if n is Node3D and n.visible:
			return n as Node3D
	for n in v.find_children("*Volante*", "", true, false):
		if n is Node3D and n.visible and not n.name.to_lower().contains("base"):
			return n as Node3D
	return null

func _calcular_puntos_entrada_vehiculo(v: Node3D) -> Dictionary:
	var zona_entrada := v.find_child("ZonaEntrada", true, false) as Node3D
	var asiento := _buscar_asiento_vehiculo(v)
	var manija := v.find_child("Manija", true, false) as Node3D
	if manija and asiento and manija.global_position.distance_to(asiento.global_position) > 1.8:
		manija = null
	if manija == null:
		manija = v.find_child("door_lf_dummy", true, false) as Node3D
		if manija and asiento and manija.global_position.distance_to(asiento.global_position) > 1.8:
			manija = null

	var punto_entrada: Vector3
	var punto_manija: Vector3
	if is_instance_valid(zona_entrada) and is_instance_valid(asiento):
		punto_entrada = Vector3(zona_entrada.global_position.x, global_position.y, zona_entrada.global_position.z)
		if is_instance_valid(manija):
			punto_manija = manija.global_position
		else:
			var centro_puerta := Vector3(asiento.global_position.x, global_position.y + 0.98, asiento.global_position.z)
			punto_manija = punto_entrada.lerp(centro_puerta, 0.55)
	elif is_instance_valid(asiento):
		var local_x := v.to_local(asiento.global_position).x
		var signo := -1.0 if local_x <= 0.0 else 1.0
		var lado_afuera := (v.global_transform.basis.x * signo)
		lado_afuera.y = 0.0
		lado_afuera = lado_afuera.normalized() if lado_afuera.length() > 0.05 else Vector3(signo, 0.0, 0.0)
		punto_manija = manija.global_position if is_instance_valid(manija) else (asiento.global_position + lado_afuera * 0.62 + Vector3(0.0, 0.08, 0.0))
		punto_entrada = Vector3(punto_manija.x, global_position.y, punto_manija.z) + lado_afuera * 0.52
	else:
		var lado_afuera := -v.global_transform.basis.x
		lado_afuera.y = 0.0
		lado_afuera = lado_afuera.normalized() if lado_afuera.length() > 0.05 else Vector3.LEFT
		punto_manija = v.global_position + lado_afuera * 0.95 + Vector3(0.0, 1.0, 0.0)
		punto_entrada = Vector3(v.global_position.x, global_position.y, v.global_position.z) + lado_afuera * 1.45

	var dir_puerta := Vector3(punto_manija.x - punto_entrada.x, 0.0, punto_manija.z - punto_entrada.z)
	var yaw_obj := rotation.y
	if dir_puerta.length() > 0.01:
		yaw_obj = atan2(-dir_puerta.x, -dir_puerta.z)
	return {
		"entrada": punto_entrada,
		"manija": punto_manija,
		"yaw": yaw_obj,
	}

func _iniciar_secuencia_entrada_vehiculo(v: Node3D) -> void:
	_entrando_vehiculo = true
	velocity = Vector3.ZERO
	_vel_horizontal = Vector3.ZERO
	if _collision_shape:
		_collision_shape.disabled = true
	if is_instance_valid(v) and v is PhysicsBody3D:
		add_collision_exception_with(v)
	if _agachado:
		_set_agachado(false)
	if item_en_mano_ctrl:
		item_en_mano_ctrl.visible = false
	if tienda_ui and tienda_ui.visible:
		tienda_ui.cerrar_tienda(false)

	var puntos := _calcular_puntos_entrada_vehiculo(v)
	var punto_entrada: Vector3 = puntos["entrada"]
	var yaw_obj: float = float(puntos["yaw"])
	var rot_ini := rotation.y
	var dist_puerta := Vector2(punto_entrada.x - global_position.x, punto_entrada.z - global_position.z).length()
	var dur_acercar := clampf(dist_puerta / 2.2, 0.25, 0.60)

	# Paso 1: Acomodarse suavemente al lado de la puerta mirando hacia la manija sin empujar la física del vehículo
	_reproducir_anim(ANIM_CAMINAR if dist_puerta > 0.18 else ANIM_IDLE, 0.14)
	var tw_pos := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_pos.tween_property(self, "global_position", punto_entrada, dur_acercar)
	tw_pos.tween_method(func(t: float):
		rotation.y = lerp_angle(rot_ini, yaw_obj, t)
	, 0.0, 1.0, dur_acercar)
	await tw_pos.finished

	if not is_instance_valid(v):
		_entrando_vehiculo = false
		if _collision_shape:
			_collision_shape.disabled = false
		return

	# Paso 2: Animación expresiva de llevar la mano a la manija y abrir la puerta
	if anim_player and anim_player.has_animation("AbrirPuerta"):
		_reproducir_anim("AbrirPuerta", 0.12, 0.88)
		await get_tree().create_timer(1.05).timeout
	else:
		_reproducir_anim(ANIM_IDLE, 0.12)
		await get_tree().create_timer(0.35).timeout

	# Paso 3: Pantalla negra leve y transición al modo vehículo
	var fade_rect := _asegurar_overlay_fade_vehiculo()
	fade_rect.visible = true
	var tw_in := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(fade_rect, "color:a", 0.78, 0.25)
	await tw_in.finished

	_entrando_vehiculo = false
	if is_instance_valid(v):
		_completar_subida_vehiculo(v)

	var tw_out := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_out.tween_property(fade_rect, "color:a", 0.0, 0.28)
	await tw_out.finished
	if is_instance_valid(fade_rect):
		fade_rect.visible = false

func _completar_subida_vehiculo(v: Node3D) -> void:
	if not is_instance_valid(v):
		return
	_recien_subido_timer = 0.35
	_conduciendo = true
	_vehiculo_actual = v
	_asiento_cache = _buscar_asiento_vehiculo(v)
	_volante_cache = _buscar_volante_vehiculo(v)
	velocity = Vector3.ZERO
	if item_en_mano_ctrl:
		item_en_mano_ctrl.visible = false
	if tienda_ui and tienda_ui.visible:
		tienda_ui.cerrar_tienda(false)
	if _collision_shape: _collision_shape.disabled = true

	ocultar_interfaz_pie()

	_anim_lock = false
	_anim_actual = ""
	_manterner_en_vehiculo(v)
	_reproducir_anim(ANIM_CONDUCIR, 0.08)
	if is_instance_valid(anim_player) and anim_player.has_animation(ANIM_CONDUCIR):
		anim_player.advance(0.0)

	var manos_activas := false
	if is_instance_valid(controlador_manos_conduccion):
		manos_activas = controlador_manos_conduccion.activar_para_vehiculo(v, _volante_cache)

	if _modelo:
		if manos_activas:
			_modelo.show()
		elif ocultar_modelo_conduciendo:
			_modelo.hide()
		else:
			_modelo.show()
	if _cabeza:
		# Dejar la cabeza visible en 3P; ControladorManosConduccion la oculta automáticamente solo en cámara interna 1P
		_cabeza.visible = true if manos_activas else (not ocultar_modelo_conduciendo)
	if v.has_method("subir_jugador"): v.subir_jugador(self)

func _salir_del_vehiculo():
	if not _vehiculo_actual: return
	var v = _vehiculo_actual
	if is_instance_valid(controlador_manos_conduccion):
		controlador_manos_conduccion.desactivar()
	_conduciendo = false
	_vehiculo_actual = null
	_asiento_cache = null
	_volante_cache = null
	_set_primera_persona(_primera_persona)
	
	mostrar_interfaz_pie()
	var cam_activa: Camera3D = get_camara_activa()
	if item_en_mano_ctrl:
		if is_instance_valid(cam_activa):
			item_en_mano_ctrl.vincular_jugador(self, cam_activa)
		item_en_mano_ctrl.visible = bool(_primera_persona) and item_en_mano_ctrl.tiene_item_equipado()
			
	var gestionado_por_gv: bool = has_meta("_bajando_de_vehiculo") and get_meta("_bajando_de_vehiculo") == true
	if v.has_method("bajar_jugador") and not gestionado_por_gv:
		v.bajar_jugador()
	if not gestionado_por_gv:
		if _collision_shape: _collision_shape.disabled = false
		if is_instance_valid(v) and v is PhysicsBody3D:
			remove_collision_exception_with(v)
		_verificar_seguridad_mapa(true)
	_recien_bajado_timer = 1.0 # Previene animaciones de caída/salto temporalmente (tiempo de seguridad)
	_reproducir_anim(ANIM_IDLE)

func salir_del_vehiculo():
	_salir_del_vehiculo()

## Llamado por GestorVehiculos al descender del vehiculo para restaurar la camara 1P limpia
func restaurar_camara_salida_vehiculo() -> void:
	if is_instance_valid(controlador_manos_conduccion):
		controlador_manos_conduccion.desactivar()
	if is_instance_valid(_vehiculo_actual) and _vehiculo_actual is PhysicsBody3D:
		remove_collision_exception_with(_vehiculo_actual)
	if _collision_shape:
		_collision_shape.disabled = false
	_conduciendo = false
	_vehiculo_actual = null
	_asiento_cache = null
	_volante_cache = null
	_set_primera_persona(_primera_persona)
	var cam_activa: Camera3D = get_camara_activa()
	if is_instance_valid(cam_activa):
		cam_activa.fov = fov_base
		if not Engine.get_meta("dron_camara_activa", false):
			cam_activa.make_current()
	mostrar_interfaz_pie()
	if item_en_mano_ctrl:
		if is_instance_valid(cam_activa):
			item_en_mano_ctrl.vincular_jugador(self, cam_activa)
		item_en_mano_ctrl.visible = bool(_primera_persona) and item_en_mano_ctrl.tiene_item_equipado()

func equipar_item_en_mano(item_id: String) -> void:
	if not item_en_mano_ctrl:
		item_en_mano_ctrl = ControladorItemEnMano.new()
		item_en_mano_ctrl.name = "ControladorItemEnMano"
		add_child(item_en_mano_ctrl)
	var cam_activa: Camera3D = get_camara_activa()
	if cam_activa:
		item_en_mano_ctrl.vincular_jugador(self, cam_activa)
	item_en_mano_ctrl.equipar_item(item_id)

func desequipar_item_en_mano() -> void:
	if item_en_mano_ctrl:
		item_en_mano_ctrl.desequipar_item(true)

func abrir_tienda() -> void:
	if tienda_ui:
		tienda_ui.abrir_tienda(self)

func ocultar_interfaz_pie() -> void:
	if is_instance_valid(ui_pie):
		ui_pie.visible = false
		ui_pie.process_mode = Node.PROCESS_MODE_DISABLED
		var walk_controls = ui_pie.get_node_or_null("Controles")
		if walk_controls:
			walk_controls.visible = false

	var tree := get_tree()
	if tree and tree.get_root():
		for pat in ["*UIpie*", "*UiPie*", "*uipie*", "*UIPie*"]:
			var encontrados = tree.get_root().find_children(pat, "", true, false)
			for n in encontrados:
				if is_instance_valid(n) and (n is CanvasLayer or n is Control):
					n.visible = false
					n.process_mode = Node.PROCESS_MODE_DISABLED
					var c = n.get_node_or_null("Controles")
					if c:
						c.visible = false

func mostrar_interfaz_pie() -> void:
	if is_instance_valid(ui_pie):
		ui_pie.process_mode = Node.PROCESS_MODE_INHERIT
		ui_pie.visible = true
		var walk_controls = ui_pie.get_node_or_null("Controles")
		if walk_controls:
			walk_controls.visible = true

	var tree := get_tree()
	if tree and tree.get_root():
		for pat in ["*UIpie*", "*UiPie*", "*uipie*", "*UIPie*"]:
			var encontrados = tree.get_root().find_children(pat, "", true, false)
			for n in encontrados:
				if is_instance_valid(n) and (n is CanvasLayer or n is Control):
					n.process_mode = Node.PROCESS_MODE_INHERIT
					n.visible = true
					var c = n.get_node_or_null("Controles")
					if c:
						c.visible = true

func guardar_progreso_conductor() -> void:
	# Guardado robusto: construir un diccionario de datos y usar la API pública del plugin cuando sea posible.
	var datos = get_node_or_null("/root/DatosUsuario")
	var doc_id: String = ""
	var auth_node = null
	var tree = get_tree()
	if tree:
		var current = tree.current_scene
		var firebase_node = null
		if current:
			firebase_node = _recursive_find_by_name(current, "Firebase")
			if firebase_node:
				auth_node = _recursive_find_by_name(firebase_node, "Auth")
			else:
				auth_node = _recursive_find_by_name(current, "Auth")

		if not auth_node:
			var root = tree.get_root()
			firebase_node = _recursive_find_by_name(root, "Firebase")
			if firebase_node:
				auth_node = _recursive_find_by_name(firebase_node, "Auth")
			else:
				auth_node = _recursive_find_by_name(root, "Auth")

	if auth_node and auth_node.has_method("is_signed_in") and auth_node.is_signed_in():
		var user_data = null
		if auth_node.has_method("get_current_user_data"):
			user_data = auth_node.get_current_user_data()
		if typeof(user_data) == TYPE_DICTIONARY:
			doc_id = str(user_data.get("id", user_data.get("uid", "")))
		else:
			# Fallback: si el objeto devuelve otra estructura, intentar string
			doc_id = str(user_data)
	else:
		# No hay sesión: guardar localmente y salir
		print("guardar_progreso_conductor: usuario no autenticado. Guardando localmente en vez de Firestore.")
		if datos and datos.has_method("guardar_progreso"):
			datos.guardar_progreso()
		elif datos and datos.has_method("save_local"):
			datos.save_local()
		return

	# Construir el diccionario de datos a enviar
	var doc_map = {}
	doc_map["dinero"] = datos.dinero if datos else 0
	doc_map["nombre_usuario"] = datos.nombre_usuario if datos else ""
	doc_map["vehiculo_actual"] = str(_vehiculo_actual.name) if _vehiculo_actual else ""
	doc_map["region_desbloqueada"] = "Fusagasugá"

	# Intentar enviar usando la API expuesta por 'firestore' (autoload o plugin)
	if firestore:
		# API más común: set_document(collection, id, data)
		if firestore.has_method("set_document"):
			firestore.set_document("conductores", doc_id, doc_map)
		elif firestore.has_method("firestoreSetDocument"):
			firestore.firestoreSetDocument("conductores", doc_id, doc_map)
		elif firestore.has_method("setDocument"):
			firestore.setDocument("conductores", doc_id, doc_map)
		elif firestore.has_method("add_document"):
			# add_document suele recibir (collection, data)
			firestore.add_document("conductores", doc_map)
		else:
			print("guardar_progreso_conductor: API de Firestore no reconocida en el nodo 'firestore'.")
		print("guardar_progreso_conductor: enviado a Firestore")
	else:
		print("guardar_progreso_conductor: Firestore no disponible — guardando localmente")
		if datos and datos.has_method("guardar_progreso"):
			datos.guardar_progreso()
		elif datos and datos.has_method("save_local"):
			datos.save_local()


func _on_document_written(_resultado) -> void:
	print("Progreso guardado correctamente en la nube.")
	# Backup local
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos and datos.has_method("save_local"):
		datos.save_local()


func _on_document_write_failed(error) -> void:
	printerr("Error al guardar progreso en Firestore:", error)
	# Fallback a guardado local
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos and datos.has_method("save_local"):
		datos.save_local()

func _procesar_interaccion_vehiculo():
	if _vehiculo_cerca and not _conduciendo:
		if _accion_just_pressed(["interactuar"]): # Cambiado a la acción definida en project.godot
			_subir_al_vehiculo(_vehiculo_cerca)

func puede_interactuar() -> bool:
	if _conduciendo:
		return false
	if is_instance_valid(_vehiculo_cerca):
		return true
	for v in get_tree().get_nodes_in_group("vehiculo"):
		if v and v.get("jugador_cerca") == true:
			_vehiculo_cerca = v
			return true
	return false

func interactuar_contextual() -> void:
	if _conduciendo:
		_salir_del_vehiculo()
		return
	if not is_instance_valid(_vehiculo_cerca):
		for v in get_tree().get_nodes_in_group("vehiculo"):
			if v and v.get("jugador_cerca") == true:
				_vehiculo_cerca = v
				break
	if is_instance_valid(_vehiculo_cerca):
		_subir_al_vehiculo(_vehiculo_cerca)

func ejecutar_salto_tactil(fuerza_v: float, impulso_h: Vector3 = Vector3.ZERO) -> void:
	if _conduciendo:
		return
	if is_on_floor() or _coyote_timer > 0.0:
		_recien_bajado_timer = 0.0
		velocity.y = maxf(fuerza_v, v_salto)
		var fwd_jump := Vector3(-sin(_camara_yaw), 0.0, -cos(_camara_yaw)).normalized()
		var side_jump := Vector3(cos(_camara_yaw), 0.0, -sin(_camara_yaw)).normalized()
		if impulso_h.length() > 0.05:
			_vel_horizontal += (side_jump * impulso_h.x + fwd_jump * -impulso_h.z)
		else:
			_vel_horizontal += fwd_jump * impulso_salto_fwd
		_coyote_timer = 0.0
		_en_aire = true
		if _agachado:
			_set_agachado(false)

func alternar_linterna_jugador(estado: Variant = null) -> bool:
	var luz := find_child("LinternaJugador", true, false) as SpotLight3D
	if not luz and _camera:
		luz = SpotLight3D.new()
		luz.name = "LinternaJugador"
		luz.light_energy = 2.8
		luz.spot_range = 28.0
		luz.spot_angle = 38.0
		luz.shadow_enabled = false
		luz.visible = false
		_camera.add_child(luz)
	if not luz:
		return false
	if estado is bool:
		luz.visible = estado
	else:
		luz.visible = not luz.visible
	return luz.visible

func ajustar_fov_suave(nuevo_fov: float) -> void:
	var fov_clamped := clampf(nuevo_fov, 45.0, 95.0)
	fov_base = fov_clamped
	var cam_activa: Camera3D = get_camara_activa()
	if is_instance_valid(cam_activa):
		var tw: Tween = create_tween()
		tw.tween_property(cam_activa, "fov", fov_clamped, 0.2)
		if _camera and _camera != cam_activa:
			_camera.fov = fov_clamped
		if _camara_1p and _camara_1p != cam_activa:
			_camara_1p.fov = fov_clamped

func saludar() -> void:
	if _conduciendo or _anim_lock:
		return
	if anim_player:
		for candidate in ["Saludar", "saludar", "Wave", "wave"]:
			if anim_player.has_animation(candidate):
				anim_player.play(candidate, BLEND_OTROS)
				return

func _on_camara_pinch(delta_dist: float) -> void:
	if _conduciendo:
		return
	_ajustar_zoom(-delta_dist * 0.01)

func _actualizar_boton_interactuar():
	if _ui_boton_interactuar:
		_ui_boton_interactuar.visible = puede_interactuar()

func _on_boton_entrar_pressed():
	interactuar_contextual()

func _on_zona_entrada_body_entered(b, veh = null):
	# Handler flexible: puede recibir (body) o (body, veh) cuando se conecta con bind
	# Si recibimos el vehículo por bind, úsalo directamente (no dependemos de grupos)
	if veh != null and veh is Node:
		if debug_interaction:
			print("_on_zona_entrada_body_entered: bound veh ->", veh.get_path())
		_vehiculo_cerca = veh
		return
	# Si no hay bind, intentar inferirlo desde el body entrante
	if b and b is Node and b.is_in_group("vehiculo"):
		_vehiculo_cerca = b

func _on_zona_entrada_body_exited(b, veh = null):
	if veh != null and veh is Node:
		if _vehiculo_cerca == veh:
			_vehiculo_cerca = null
		return
	if b == _vehiculo_cerca:
		_vehiculo_cerca = null

# Métodos que coche.gd llama cuando el jugador entra/sale de la zona de un vehículo
func notificar_vehiculo_cerca(veh: Node3D) -> void:
	_vehiculo_cerca = veh

func notificar_vehiculo_lejos(veh: Node3D = null) -> void:
	if veh == null or _vehiculo_cerca == veh:
		_vehiculo_cerca = null


func _on_animation_finished(n):
	if n == ANIM_AGACHARSE and _reproduciendo_agachado_reverso:
		_reproduciendo_agachado_reverso = false
		_anim_lock = false
		_anim_actual = ""
		_reproducir_anim(ANIM_IDLE, 0.15)

func _manterner_en_vehiculo(v):
	var manos_activas: bool = is_instance_valid(controlador_manos_conduccion) and bool(controlador_manos_conduccion.esta_activo())
	if not manos_activas and ocultar_modelo_conduciendo and _modelo and _modelo.visible:
		_modelo.hide()
	elif manos_activas and _modelo and not _modelo.visible:
		_modelo.show()
	if is_instance_valid(_asiento_cache):
		global_transform = _asiento_cache.global_transform
		translate_object_local(asiento_offset_pos)
		rotate_object_local(Vector3.UP, deg_to_rad(asiento_offset_rot.y))
	elif is_instance_valid(_volante_cache) and is_instance_valid(v):
		global_transform = v.global_transform
		global_position = _volante_cache.global_position + v.global_transform.basis * Vector3(0.0, -0.60, 0.30)
		translate_object_local(asiento_offset_pos)
		rotate_object_local(Vector3.UP, deg_to_rad(asiento_offset_rot.y))
	else:
		global_position = v.global_position + Vector3.UP * 1.5

func _reproducir_anim(n, b = BLEND_LOCOMOCION, speed: float = 1.0):
	if not anim_player or _anim_lock:
		return
	if is_instance_valid(caja_agarrada) and not caja_agarrada.name.to_lower().contains("tableta"):
		if n == ANIM_IDLE and anim_player.has_animation(ANIM_CARGAR_IDLE):
			n = ANIM_CARGAR_IDLE
		elif (n == ANIM_CAMINAR or n == ANIM_CORRER) and anim_player.has_animation(ANIM_CARGAR_CAMINAR):
			n = ANIM_CARGAR_CAMINAR
	if n == ANIM_IDLE:
		if _anim_actual != ANIM_IDLE:
			if anim_player.has_animation(ANIM_IDLE):
				anim_player.play(ANIM_IDLE, b, speed)
			else:
				anim_player.stop()
				if is_instance_valid(_skeleton):
					_skeleton.reset_bone_poses()
			_anim_actual = ANIM_IDLE
		return
	if _anim_actual != n and anim_player.has_animation(n):
		anim_player.play(n, b, speed)
		_anim_actual = n

func _get_idir():
	if has_meta("cinematic_active") and get_meta("cinematic_active"):
		return Vector2.ZERO
	# Preferir la API nueva del UIPie
	if ui_pie and ui_pie.has_method("get_joystick_direction"):
		var d = ui_pie.get_joystick_direction()
		if d is Vector2 and d.length() > 0.1: return d.limit_length(1)
	if _ui_joystick:
		var d = _ui_joystick.get("direccion")
		if d is Vector2 and d.length() > 0.1: return d.limit_length(1)
	
	if not permitir_teclado_movimiento: return Vector2.ZERO
	
	# Usar estrictamente las acciones del Input Map del proyecto
	var x = Input.get_axis("izquierda", "derecha")
	var y = Input.get_axis("acelerar", "frenar")
	
	return Vector2(x, y).limit_length(1.0)

func _buscar_nodo_tipo(n, t):
	for h in n.get_children():
		if h.get_class() == t: return h
		var r = _buscar_nodo_tipo(h, t)
		if r: return r
	return null

func _find_closest_camera():
	var r = get_tree().current_scene if get_tree() else self
	var c = []
	_coll_c(r, c)
	if c.is_empty(): return null
	c.sort_custom(func(a,b): return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
	return c[0]

func _coll_c(n, a):
	for h in n.get_children():
		if h is Camera3D: a.append(h)
		_coll_c(h, a)

func _manejar_camara_tactil(r):
	if has_meta("cinematic_active") and get_meta("cinematic_active"):
		return
	var s: float = clampf(sensibilidad_raton * (0.75 if _primera_persona else 1.0), 0.0002, 0.015)
	var signo_y := -1.0 if invertir_eje_y else 1.0
	_camara_yaw -= r.x * s
	_camara_pitch = clamp(_camara_pitch - r.y * s * signo_y, PITCH_MIN, PITCH_MAX)
	_auto_center_timer = 0

func aplicar_configuracion_camara(cfg_cam: Dictionary) -> void:
	if cfg_cam.has("sens_pie"):
		sensibilidad_raton = clampf(float(cfg_cam["sens_pie"]), 0.0002, 0.012)
	if cfg_cam.has("invertir_y"):
		invertir_eje_y = bool(cfg_cam["invertir_y"])
	if cfg_cam.has("fov"):
		var f := clampf(float(cfg_cam["fov"]), 45.0, 100.0)
		fov_base = f
		if is_instance_valid(_camera):
			_camera.fov = f
		if is_instance_valid(_camara_1p):
			_camara_1p.fov = f
	if cfg_cam.has("pj_primera_persona"):
		_set_primera_persona(bool(cfg_cam["pj_primera_persona"]))

func _ajustar_zoom(d):
	# Desactivado zoom hacia 3ra persona a pie
	return

func _crear_vigneta():
	# Filtro oscuro plano eliminado por completo para máxima nitidez y pureza de imagen
	if is_instance_valid(_vigneta_layer):
		_vigneta_layer.queue_free()
		_vigneta_layer = null

func _accion_just_pressed(a):
	for x in a:
		if Input.is_action_just_pressed(x): return true
	return false

func _accion_presionada(a):
	for x in a:
		if Input.is_action_pressed(x): return true
	return false

func _accion_event(e, a):
	for x in a:
		if e.is_action_pressed(x): return true
	return false


func _connect_zonas_entrada():
	var scene_root = get_tree().get_current_scene() if get_tree().has_method("get_current_scene") else null
	if not scene_root:
		if debug_interaction:
			print("_connect_zonas_entrada: no current_scene")
		return
	var zonas = []
	_collect_zona_areas(scene_root, zonas)
	if debug_interaction:
		print("_connect_zonas_entrada: found %d ZonaEntrada(s)" % zonas.size())
	for area in zonas:
		if not area:
			continue
		var apath = str(area.get_path()) if area.has_method("get_path") else str(area.name)
		if debug_interaction:
			print("_connect_zonas_entrada: area:", apath)
		# evitar múltiples conexiones
		if area.has_meta("conectado_a_jugador") and area.get_meta("conectado_a_jugador"):
			if debug_interaction:
				print("_connect_zonas_entrada: already connected:", apath)
			continue
		var veh = _find_rigidbody_from_node(area)
		if debug_interaction:
			print("_connect_zonas_entrada: vehicle for area %s -> %s" % [apath, str(veh.get_path()) if veh else "<NULL>"])
		# Godot 4: usar signal.connect(callable.bind(arg))
		area.body_entered.connect(_on_zona_entrada_body_entered.bind(veh))
		area.body_exited.connect(_on_zona_entrada_body_exited.bind(veh))
		area.set_meta("conectado_a_jugador", true)
		if debug_interaction:
			print("_connect_zonas_entrada: connected", apath)


func _collect_zona_areas(node: Node, out_arr: Array) -> void:
	for c in node.get_children():
		if c is Area3D and c.name == "ZonaEntrada":
			out_arr.append(c)
		_collect_zona_areas(c, out_arr)


func _on_node_added(node: Node) -> void:
	if not node:
		return

	# Conectar automáticamente zonas de cámara o UI que se instancien tarde
	var cb_cam = Callable(self, "_manejar_camara_tactil")
	if (node is CanvasLayer or node is Control) and node.has_signal("camara_movida"):
		if not node.is_connected("camara_movida", cb_cam):
			node.connect("camara_movida", cb_cam)
			_zona_camara_activa = true
			if debug_interaction:
				print("jugador3D: conectado camara_movida a", node.get_path())
	elif node.is_in_group("zona_camara"):
		if node.has_signal("camara_movida") and not node.is_connected("camara_movida", cb_cam):
			node.connect("camara_movida", cb_cam)
			_zona_camara_activa = true

	# Si el nodo expone pellizco y el jugador tiene handler, conectarlo
	if node.has_signal("camara_pinch") and has_method("_on_camara_pinch"):
		var cb_pinch = Callable(self, "_on_camara_pinch")
		if not node.is_connected("camara_pinch", cb_pinch):
			node.connect("camara_pinch", cb_pinch)

	if node is Area3D and node.name == "ZonaEntrada":
		var apath = str(node.get_path()) if node.has_method("get_path") else str(node.name)
		if debug_interaction:
			print("_on_node_added: ZonaEntrada added:", apath)
		if node.has_meta("conectado_a_jugador") and node.get_meta("conectado_a_jugador"):
			if debug_interaction:
				print("_on_node_added: already connected:", apath)
			return
		var veh = _find_rigidbody_from_node(node)
		if debug_interaction:
			print("_on_node_added: vehicle bind ->", str(veh.get_path()) if veh else "<NULL>")
		node.body_entered.connect(_on_zona_entrada_body_entered.bind(veh))
		node.body_exited.connect(_on_zona_entrada_body_exited.bind(veh))
		node.set_meta("conectado_a_jugador", true)
		if debug_interaction:
			print("_on_node_added: connected", apath)


func _find_rigidbody_from_node(node: Node) -> Node:
	var n = node.get_parent()
	while n:
		if n is RigidBody3D:
			return n
		n = n.get_parent()
	return null

func _screen_log(txt: String) -> void:
	print(txt)
	var mgr = get_node_or_null("/root/Main/MultiplayerManager")
	if mgr and mgr.has_method("_print_on_screen"):
		mgr._print_on_screen(txt)

@rpc("any_peer", "unreliable")
func actualizar_transform_remoto(pos: Vector3, rot_y: float, vel: Vector3, anim: String, cond: bool) -> void:
	if not is_multiplayer_authority():
		_pos_objetivo = pos
		_rot_y_objetivo = rot_y
		velocity = vel
		_anim_actual = anim
		_conduciendo = cond

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PREDELETE:
		if is_inside_tree() and (not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()):
			_guardar_posicion_rapida(true)


func _guardar_posicion_rapida(forzar_disco: bool = false) -> void:
	if _es_modo_prueba():
		return
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos:
		var gv := get_node_or_null("/root/GestorVehiculos")
		var pos = global_position
		var rot_y = rotation.y
		if _conduciendo and is_instance_valid(_vehiculo_actual):
			if gv and gv.has_method("guardar_ubicacion_vehiculo"):
				gv.call("guardar_ubicacion_vehiculo", _vehiculo_actual, false)
			if gv and gv.has_method("calcular_punto_salida_seguro"):
				pos = gv.call("calcular_punto_salida_seguro", self, _vehiculo_actual)
			else:
				pos = _vehiculo_actual.global_position - (_vehiculo_actual.global_transform.basis.x.normalized() * 2.4)
			rot_y = _vehiculo_actual.rotation.y
		if gv and gv.has_method("guardar_ubicacion_vehiculo") and get_tree():
			for v_nodo in get_tree().get_nodes_in_group("vehiculo_jugador"):
				if v_nodo is Node3D and is_instance_valid(v_nodo):
					gv.call("guardar_ubicacion_vehiculo", v_nodo, false)
			for t_nodo in get_tree().get_nodes_in_group("remolque"):
				if t_nodo is Node3D and is_instance_valid(t_nodo):
					gv.call("guardar_ubicacion_vehiculo", t_nodo, false)
		if not _conduciendo and _tiene_pos_segura:
			if pos.y < -2.5 or _buscar_superficie_via_arriba(pos) > -9000.0:
				pos = _ultima_pos_segura
		datos.guardado_player_pos = pos
		datos.guardado_player_rot_y = rot_y
		var current_scene_path = ""
		if gv and gv.has_method("_obtener_ruta_escena_actual"):
			current_scene_path = gv.call("_obtener_ruta_escena_actual", self)
		if current_scene_path == "" and get_tree() and get_tree().current_scene:
			current_scene_path = get_tree().current_scene.scene_file_path
		datos.guardado_player_scene = current_scene_path
		datos.save_local(forzar_disco)


func _ajustar_altura_aparicion() -> void:
	var res := _raycast_suelo_estatico(maxf(global_position.y + 40.0, 60.0), -30.0, global_position)
	if not res.is_empty():
		var hit_y: float = (res["position"] as Vector3).y
		# Si el spawn quedó bajo el suelo o demasiado pegado a una malla sin grosor, elevar con margen limpio
		if global_position.y < hit_y + 0.18:
			global_position.y = hit_y + 0.25


func _es_nodo_tunel(nodo: Node) -> bool:
	var cur: Node = nodo
	for _d in range(4):
		if not is_instance_valid(cur):
			break
		var n_low := cur.name.to_lower()
		if n_low.begins_with("tubosec_") or n_low.begins_with("portal_") or n_low.begins_with("tunelmontana") or n_low.contains("tunel"):
			return true
		cur = cur.get_parent()
	return false

func _es_colision_via_o_base(col: Object, incluir_terreno: bool = false) -> bool:
	if not (col is StaticBody3D or col is CSGShape3D):
		return false
	var nodo: Node = col as Node
	if _es_nodo_tunel(nodo):
		return false
	var nom: String = nodo.name.to_lower()
	var nom_p: String = nodo.get_parent().name.to_lower() if nodo.get_parent() else ""
	for kw in ["carretera", "acera", "trocha", "asfalto", "calle", "rotonda", "edificio_base", "suelo", "piso"]:
		if nom.contains(kw) or nom_p.contains(kw):
			return true
	if incluir_terreno:
		for kw_t in ["grid", "terreno", "montana", "montaña"]:
			if nom.contains(kw_t) or nom_p.contains(kw_t):
				return true
	return false


func _raycast_suelo_estatico(desde_y: float, hasta_y: float, xz: Vector3) -> Dictionary:
	var mundo := get_world_3d()
	if not mundo or not mundo.direct_space_state:
		return {}
	var space := mundo.direct_space_state
	var excl: Array[RID] = [get_rid()]
	var cur_y: float = desde_y
	for _i in range(6):
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(xz.x, cur_y, xz.z),
			Vector3(xz.x, hasta_y, xz.z),
			1,
			excl
		)
		var res := space.intersect_ray(q)
		if res.is_empty():
			break
		var hit_col = res["collider"]
		if hit_col is VehicleBody3D or hit_col is RigidBody3D or hit_col is CharacterBody3D:
			excl.append(res["rid"])
			cur_y = (res["position"] as Vector3).y - 0.05
			continue
		var norm: Vector3 = res["normal"]
		if norm.y >= 0.45:
			return res
		excl.append(res["rid"])
		cur_y = (res["position"] as Vector3).y - 0.05
	return {}


func _buscar_superficie_via_arriba(pos: Vector3, incluir_terreno: bool = false) -> float:
	var y_centro: float = _raycast_via_arriba_en_xz(pos, incluir_terreno)
	if y_centro > -9000.0:
		return y_centro
	# Si cayó por una grieta estrecha entre losas de vía/acera, revisar el perímetro de la cápsula
	if pos.y < 0.35 or incluir_terreno:
		for off in [Vector3(0.32, 0.0, 0.0), Vector3(-0.32, 0.0, 0.0), Vector3(0.0, 0.0, 0.32), Vector3(0.0, 0.0, -0.32)]:
			var y_lado: float = _raycast_via_arriba_en_xz(pos + off, incluir_terreno)
			if y_lado > -9000.0:
				return y_lado
	return -9999.0


func _raycast_via_arriba_en_xz(pos: Vector3, incluir_terreno: bool) -> float:
	var mundo := get_world_3d()
	if not mundo or not mundo.direct_space_state:
		return -9999.0
	var space := mundo.direct_space_state
	var excl: Array[RID] = [get_rid()]
	# Primero comprobar de abajo hacia arriba si existe un techo de túnel justo sobre el jugador;
	# así nunca se confunde el techo o la montaña encima de un túnel con suelo traspasado.
	var q_techo := PhysicsRayQueryParameters3D.create(
		Vector3(pos.x, pos.y + 0.35, pos.z),
		Vector3(pos.x, pos.y + 18.0, pos.z),
		1,
		excl
	)
	var res_techo := space.intersect_ray(q_techo)
	if not res_techo.is_empty():
		var col_t = res_techo["collider"]
		if col_t is Node and _es_nodo_tunel(col_t as Node):
			return -9999.0

	var cur_y: float = pos.y + 40.0
	var min_y: float = pos.y + 0.35
	for _i in range(6):
		if cur_y <= min_y:
			break
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(pos.x, cur_y, pos.z),
			Vector3(pos.x, min_y, pos.z),
			1,
			excl
		)
		var res := space.intersect_ray(q)
		if res.is_empty():
			break
		var hit_col = res["collider"]
		if hit_col is Node and _es_nodo_tunel(hit_col as Node):
			return -9999.0
		var norm: Vector3 = res["normal"]
		if norm.y >= 0.45 and _es_colision_via_o_base(hit_col, incluir_terreno):
			return (res["position"] as Vector3).y
		excl.append(res["rid"])
		cur_y = (res["position"] as Vector3).y - 0.05
	return -9999.0


func _rescatar_a_superficie_segura() -> void:
	# 1. Buscar superficie directamente sobre o bajo la columna actual
	var res := _raycast_suelo_estatico(90.0, -30.0, global_position)
	if not res.is_empty():
		global_position.y = (res["position"] as Vector3).y + 0.28
		velocity = Vector3.ZERO
		_vel_horizontal = Vector3.ZERO
		return
	# 2. Buscar en espiral alrededor por si cayó por un hueco estrecho al vacío
	for r in [2.0, 5.0]:
		for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
			var probe := global_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			var res_rad := _raycast_suelo_estatico(90.0, -30.0, probe)
			if not res_rad.is_empty():
				global_position = Vector3(probe.x, (res_rad["position"] as Vector3).y + 0.28, probe.z)
				velocity = Vector3.ZERO
				_vel_horizontal = Vector3.ZERO
				return
	# 3. Última posición segura registrada o spawn de la escena actual
	if _tiene_pos_segura:
		global_position = _ultima_pos_segura + Vector3(0.0, 0.28, 0.0)
	else:
		var fallback_spawn := Vector3(30.4923, 1.2, 786.3555)
		var cs := get_tree().current_scene if get_tree() else null
		if cs:
			var sp_node := cs.get_node_or_null("PuntosSpawn/PuntosJugadores/SpawnJugador1") as Node3D
			if sp_node:
				fallback_spawn = sp_node.global_position + Vector3(0.0, 0.35, 0.0)
			else:
				var ctrl_sp := cs.find_child("ControladorSpawn", true, false)
				if ctrl_sp and ctrl_sp.has_method("obtener_transform_spawn"):
					var xf: Transform3D = ctrl_sp.call("obtener_transform_spawn")
					fallback_spawn = xf.origin + Vector3(0.0, 0.35, 0.0)
				elif Engine.has_meta("nt_mp_spawn_pos") and Engine.get_meta("nt_mp_spawn_pos") is Vector3:
					fallback_spawn = (Engine.get_meta("nt_mp_spawn_pos") as Vector3) + Vector3(0.0, 0.35, 0.0)
		global_position = fallback_spawn
	velocity = Vector3.ZERO
	_vel_horizontal = Vector3.ZERO


func _verificar_seguridad_mapa(forzar: bool = false) -> void:
	if _conduciendo:
		return

	var en_suelo: bool = is_on_floor()

	# 1. Caída al vacío puro (ej. bajo autopista sin malla inferior) o por debajo de la cota del mapa
	if global_position.y < -2.2:
		_rescatar_a_superficie_segura()
		return
	if not en_suelo and global_position.y < -0.5:
		var res_bajo := _raycast_suelo_estatico(global_position.y + 0.5, global_position.y - 40.0, global_position)
		if res_bajo.is_empty():
			_rescatar_a_superficie_segura()
			return

	# 2. Jugador atrapado bajo una carretera/acera (solo si no pisa suelo o cayó por debajo de cota segura)
	var chequear_arriba: bool = forzar or (not en_suelo) or (_spawn_estabilizar_timer > 0.0) or (global_position.y < -0.35)
	if chequear_arriba:
		var y_via: float = _buscar_superficie_via_arriba(global_position, not en_suelo)
		if y_via > -9000.0:
			global_position.y = y_via + 0.28
			velocity = Vector3.ZERO
			_vel_horizontal = Vector3.ZERO
			return

	# 3. Registrar última posición segura cuando camina normalmente sobre una superficie válida
	if en_suelo and global_position.y >= -2.0 and (Engine.get_physics_frames() % 10 == 0 or not _tiene_pos_segura):
		if _buscar_superficie_via_arriba(global_position) <= -9000.0:
			_ultima_pos_segura = global_position
			_tiene_pos_segura = true

func agarrar_caja(caja: Node3D):
	if not caja:
		return
		
	var es_tableta = caja.name.to_lower().contains("tableta")
	
	# Si es una caja común, intentamos agregarla al inventario
	if not es_tableta and inventario:
		var agregado = inventario.call("agregar_item", caja.name, caja)
		if agregado:
			# Ocultar del mundo y deshabilitar colisiones
			if caja.get_parent():
				caja.get_parent().remove_child(caja)
			add_child(caja)
			caja.visible = false
			var col = caja.get_node_or_null("CollisionShape3D")
			if not col:
				col = caja.find_child("CollisionShape3D", true, false)
			if col and col is CollisionShape3D:
				col.disabled = true
			if caja is RigidBody3D:
				caja.freeze = true
			print("[jugador3D] Caja agregada directamente al inventario de mochila.")
			return
			
	if is_instance_valid(caja_agarrada):
		push_warning("[Jugador3D] Ya tienes un objeto en las manos!")
		return
		
	caja_agarrada = caja
	
	# Desactivar física si es un RigidBody3D o similar
	if caja is RigidBody3D:
		caja.freeze = true
		
	# Desactivar colisiones de la caja para que no empuje físicamente al jugador
	var col = caja.get_node_or_null("CollisionShape3D")
	if not col:
		col = caja.find_child("CollisionShape3D", true, false)
	if col and col is CollisionShape3D:
		col.disabled = true
	
	# Cambiar padre de la caja al jugador
	if caja.get_parent():
		caja.get_parent().remove_child(caja)
	add_child(caja)
	
	# Posición delantera relativa al jugador (según exports)
	caja.position = caja_offset_pos
	caja.rotation_degrees = caja_offset_rot
	
	# Asignar Marker3D de la caja a los SkeletonIK3D con offsets de inspector
	var marker_izq = caja.get_node_or_null("SoporteManoIzquierda")
	var marker_der = caja.get_node_or_null("SoporteManoDerecha")
	
	if marker_izq:
		_mano_izq_base_rot = marker_izq.rotation_degrees
		marker_izq.position = Vector3(-0.2905, 0.065, 0.035) + mano_izq_offset_pos
		marker_izq.rotation_degrees = _mano_izq_base_rot + mano_izq_offset_rot
		
	if marker_der:
		_mano_der_base_rot = marker_der.rotation_degrees
		marker_der.position = Vector3(0.2035, 0.065, 0.035) + mano_der_offset_pos
		marker_der.rotation_degrees = _mano_der_base_rot + mano_der_offset_rot
		
	if mano_izq_ik and marker_izq:
		mano_izq_ik.target_node = marker_izq.get_path()
		mano_izq_ik.start()
		
	if mano_der_ik and marker_der:
		mano_der_ik.target_node = marker_der.get_path()
		mano_der_ik.start()

func soltar_caja() -> Node3D:
	if not caja_agarrada:
		return null
	if caja_agarrada.name.to_lower().contains("tableta"):
		return null # No se permite soltar la tableta en zonas de cajas
		
	# Apagar los IK
	if mano_izq_ik:
		mano_izq_ik.stop()
	if mano_der_ik:
		mano_der_ik.stop()
		
	var caja = caja_agarrada
	caja_agarrada = null
	
	# Re-activar colisiones antes de soltarla
	var col = caja.get_node_or_null("CollisionShape3D")
	if not col:
		col = caja.find_child("CollisionShape3D", true, false)
	if col and col is CollisionShape3D:
		col.disabled = false
		
	# Remover del jugador y devolver a la escena
	remove_child(caja)
	get_tree().current_scene.add_child(caja)
	caja.global_position = global_position - global_transform.basis.z * 1.0
	
	if caja is RigidBody3D:
		caja.freeze = false
		
	return caja


func _buscar_hueso(candidatos: Array[String]) -> int:
	if not _skeleton:
		return -1
	for nombre in candidatos:
		var idx := _skeleton.find_bone(nombre)
		if idx >= 0:
			return idx
	return -1


func _nombre_hueso(candidatos: Array[String]) -> StringName:
	if not _skeleton:
		return &""
	for nombre in candidatos:
		if _skeleton.find_bone(nombre) >= 0:
			return StringName(nombre)
	return &""
