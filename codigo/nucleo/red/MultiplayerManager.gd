extends Node

# ═══════════════════════════════════════════════════════════════════════
# MultiplayerManager.gd — Gestor de Escena Multijugador (Máximo 5 Personas)
# Sincronizado con PrincipalMultijugador.tscn, jugador3D.gd y coche_pesado.gd
# Soporta:
#   - Host Jugador (Listen Server: 1 Host + hasta 4 Clientes = 5 personas)
#   - Servidor Dedicado VPS Headless (--server: hasta 5 Clientes = 5 personas)
# ═══════════════════════════════════════════════════════════════════════

const PLAYER_SCENE: String = "res://modelos3d/personajes/Jugador/JugadorVoxel.tscn"
const VEHICLE_SCENE: String = "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn"
const VEHICLE_SCENE_FALLBACK: String = "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn"
const MAX_JUGADORES: int = 10

# Coordenadas base en el parqueadero principal (junto al remolque carpado)
const BASE_PLAYER_POS := Vector3(30.4923, 0.95, 786.3555)
const BASE_VEHICLE_POS := Vector3(33.8119, 1.11, 783.8547)
const SPAWN_OFFSETS_X: Array[float] = [0.0, 8.0, -8.0, 16.0, -16.0, 24.0, -24.0, 32.0, -32.0, 40.0]

var _slots_ocupados: Dictionary = {} # peer_id (int) -> slot_index (0..4)
var _peers_spawneados: Dictionary = {} # peer_id (int) -> bool
var _vehiculos_peers: Dictionary = {} # peer_id (int) -> String (modelo_id)
var _personalizacion_vehiculos: Dictionary = {} # peer_id (int) -> Dictionary
var _apariencias_jugadores: Dictionary = {} # peer_id (int) -> Dictionary
var _trailers_activos: Dictionary = {} # peer_id (int) -> Dictionary {ruta, pos, rot, carga_id}
var _vehiculos_trabajo_activos: Dictionary = {} # peer_id (int) -> Dictionary {ruta, pos, rot}
var _uids_supabase_peers: Dictionary = {} # peer_id (int) -> String
var _nombres_verificados_db: Dictionary = {} # peer_id (int) -> bool

const CATALOGO_VEHICULOS_MP := {
	"T800_Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"T800Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"Ken T800 Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"T800_A": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800_Alargada": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"800_Modular": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T680": "res://modelos3d/vehiculos/tractomulas/cabezotes/T680/T680.tscn",
	"Kodiak": "res://modelos3d/vehiculos/tractomulas/cabezotes/KODIAK/kodiak.tscn",
	"NPR": "res://modelos3d/vehiculos/NPR/npr.tscn",
	"Duster": "res://modelos3d/vehiculos/automoviles/Duster/duster.tscn",
	"Mespark": "res://modelos3d/vehiculos/automoviles/Mespark/mespark.tscn",
	"ToyotaHiace": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Hiage": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Pardo": "res://modelos3d/vehiculos/automoviles/Pardo/pardo.tscn",
	"Sprinter": "res://modelos3d/vehiculos/automoviles/sprinter/sprinter_repartidor.tscn"
}

func _obtener_vehiculo_local_id() -> String:
	var du := get_node_or_null("/root/DatosUsuario")
	var id_veh := "T800_A"
	if du:
		if "guardado_player_vehiculo_nombre" in du and str(du.guardado_player_vehiculo_nombre) != "":
			id_veh = str(du.guardado_player_vehiculo_nombre)
		elif "vehiculo_actual" in du and str(du.vehiculo_actual) != "":
			id_veh = str(du.vehiculo_actual)
	if not CATALOGO_VEHICULOS_MP.has(id_veh):
		for k in CATALOGO_VEHICULOS_MP.keys():
			if k.to_lower() in id_veh.to_lower() or id_veh.to_lower() in k.to_lower():
				return k
		return "T800_A"
	return id_veh

func _resolver_ruta_vehiculo(modelo_id: String) -> String:
	var clave := modelo_id if modelo_id != "" else "T800_A"
	if not CATALOGO_VEHICULOS_MP.has(clave):
		for k in CATALOGO_VEHICULOS_MP.keys():
			if k.to_lower() in clave.to_lower() or clave.to_lower() in k.to_lower():
				clave = k
				break
	var ruta: String = CATALOGO_VEHICULOS_MP.get(clave, VEHICLE_SCENE)
	return ruta if ResourceLoader.exists(ruta) else VEHICLE_SCENE_FALLBACK

var _contenedor_jugadores: Node3D = null
var _contenedor_vehiculos: Node3D = null
var _world_sync: MultiplayerSynchronizer = null

var _hud_mp_canvas: CanvasLayer = null
var _lbl_estado_sala: Label = null
var _panel_espera_mp: PanelContainer = null
var _lbl_espera_mp: Label = null
var _timer_handshake_cliente: Timer = null
var _intentos_handshake: int = 0
var _relay_veh_accum: float = 0.0
var _remote_sync_targets: Dictionary = {} # node_name -> {pos, rot, lin_v, ang_v, t_recv, es_trailer}
var _ultimos_flags_luces_veh: int = -1
var _ultimos_flags_luces_vt: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("multiplayer_manager")
	var raiz = get_parent()
	if not raiz:
		return

	var net_sig = get_node_or_null("/root/Network")
	if net_sig and net_sig.has_signal("lista_jugadores_actualizada") and not net_sig.lista_jugadores_actualizada.is_connected(_on_lista_jugadores_red_actualizada):
		net_sig.lista_jugadores_actualizada.connect(_on_lista_jugadores_red_actualizada)

	_configurar_contenedores(raiz)
	_ocultar_nodos_default(raiz)
	_crear_hud_multijugador(raiz)
	_limpiar_nodos_default.call_deferred()

	# Si se ejecuta PrincipalMultijugador.tscn directamente desde el editor (F6) sin pasar por el Lobby,
	# levantar automáticamente un Host local para pruebas inmediatas (hasta 5 personas).
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		var net = get_node_or_null("/root/Network")
		if net and net.has_method("start_server_on_port"):
			print("[MultiplayerManager] Iniciando Host local automático (puerto 10567, máx 5 jugadores)...")
			net.start_server_on_port(10567, MAX_JUGADORES, "SALA LOCAL")

	if multiplayer.is_server():
		if not multiplayer.peer_connected.is_connected(_on_peer_connected):
			multiplayer.peer_connected.connect(_on_peer_connected)
		if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
			multiplayer.peer_disconnected.connect(_on_peer_disconnected)

		if _world_sync:
			_world_sync.set_multiplayer_authority(1)

		# Spawnear al Host jugador (peer_id = 1) salvo que sea un servidor VPS headless sin pantalla
		var net = get_node_or_null("/root/Network")
		var es_dedicado = (DisplayServer.get_name() == "headless") or (net != null and net.get("is_dedicated_vps") == true)
		if not es_dedicado:
			_asignar_y_spawnear_peer.call_deferred(1)

		# Esperar brevemente a que los clientes terminen de cambiar a esta escena antes de consultar
		# para evitar errores "Node not found: EditorMapas/MultiplayerManager" durante la pantalla de carga.
		# En el servidor dedicado 24/7 los clientes llegan desde la Sala de Espera al pulsar JUGAR
		# y son ellos quienes inician el handshake, así que no se les sondea antes de tiempo.
		if not es_dedicado:
			var t_srv := get_tree().create_timer(2.0)
			t_srv.timeout.connect(func() -> void:
				if not is_inside_tree() or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
					return
				for p in multiplayer.get_peers():
					if _buscar_entidad("Jugador_" + str(p)) == null:
						solicitar_listo_a_peer.rpc_id(p)
			)
	else:
		# Somos Cliente: iniciar ciclo de handshake robusto con el Host
		_iniciar_handshake_cliente()

	var du := get_node_or_null("/root/DatosUsuario")
	if du and du.has_signal("apariencia_cambiada") and not du.apariencia_cambiada.is_connected(_on_apariencia_local_cambiada):
		du.apariencia_cambiada.connect(_on_apariencia_local_cambiada)

	_actualizar_hud_multijugador()

func _physics_process(delta: float) -> void:
	if not is_inside_tree() or not multiplayer or not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		return
	var net := get_node_or_null("/root/Network")
	if not net or net.get("is_dedicated_vps") != true:
		return

	# Interpolación + predicción de velocidad por frame para entidades remotas (evita lag/salto del remolque)
	_interpolar_entidades_remotas(delta)

	_relay_veh_accum += delta
	if _relay_veh_accum < 0.05:
		return
	_relay_veh_accum = 0.0
	var mi_id := multiplayer.get_unique_id()
	var veh := _buscar_entidad("Vehiculo_" + str(mi_id))
	if is_instance_valid(veh) and veh.is_multiplayer_authority() and not veh.has_meta("remolcado_por_peer"):
		var lin_v: Vector3 = (veh as RigidBody3D).linear_velocity if veh is RigidBody3D else Vector3.ZERO
		var ang_v: Vector3 = (veh as RigidBody3D).angular_velocity if veh is RigidBody3D else Vector3.ZERO
		var activo_v := bool(veh.get("activo")) if "activo" in veh else false
		var emerg_v := bool(veh.get("luces_emergencia")) if "luces_emergencia" in veh else false
		var dir_i := bool(veh.get("direccional_izquierda")) if "direccional_izquierda" in veh else false
		var dir_d := bool(veh.get("direccional_derecha")) if "direccional_derecha" in veh else false
		var ang_d := float(veh.get("angulo_direccion_red")) if "angulo_direccion_red" in veh else 0.0
		_rpc_relay_vehiculo.rpc_id(1, mi_id, veh.global_position, veh.global_rotation, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)
		var flags_veh := _leer_flags_luces_locales(veh, emerg_v, dir_i, dir_d)
		if flags_veh != _ultimos_flags_luces_veh:
			_ultimos_flags_luces_veh = flags_veh
			_rpc_relay_luces_vehiculo.rpc_id(1, mi_id, flags_veh, false)
	var tr := _buscar_entidad("Trailer_" + str(mi_id))
	if is_instance_valid(tr) and tr.is_multiplayer_authority():
		var lin_t: Vector3 = (tr as RigidBody3D).linear_velocity if tr is RigidBody3D else Vector3.ZERO
		var ang_t: Vector3 = (tr as RigidBody3D).angular_velocity if tr is RigidBody3D else Vector3.ZERO
		_rpc_relay_trailer.rpc_id(1, mi_id, tr.global_position, tr.global_rotation, lin_t, ang_t)
	var vt := _buscar_entidad("VehiculoTrabajo_" + str(mi_id))
	if is_instance_valid(vt) and vt.is_multiplayer_authority():
		var lin_vt: Vector3 = (vt as RigidBody3D).linear_velocity if vt is RigidBody3D else Vector3.ZERO
		var ang_vt: Vector3 = (vt as RigidBody3D).angular_velocity if vt is RigidBody3D else Vector3.ZERO
		var activo_vt := bool(vt.get("activo")) if "activo" in vt else false
		var emerg_vt := bool(vt.get("luces_emergencia")) if "luces_emergencia" in vt else false
		var dir_i_vt := bool(vt.get("direccional_izquierda")) if "direccional_izquierda" in vt else false
		var dir_d_vt := bool(vt.get("direccional_derecha")) if "direccional_derecha" in vt else false
		var ang_d_vt := float(vt.get("angulo_direccion_red")) if "angulo_direccion_red" in vt else 0.0
		_rpc_relay_vehiculo_trabajo.rpc_id(1, mi_id, vt.global_position, vt.global_rotation, lin_vt, ang_vt, activo_vt, emerg_vt, dir_i_vt, dir_d_vt, ang_d_vt)
		var flags_vt := _leer_flags_luces_locales(vt, emerg_vt, dir_i_vt, dir_d_vt)
		if flags_vt != _ultimos_flags_luces_vt:
			_ultimos_flags_luces_vt = flags_vt
			_rpc_relay_luces_vehiculo.rpc_id(1, mi_id, flags_vt, true)

func esta_peer_listo(peer_id: int) -> bool:
	return _peers_spawneados.has(peer_id)

func obtener_peers_listos(excluir_peer: int = -1) -> Array[int]:
	var res: Array[int] = []
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		return res
	for p in multiplayer.get_peers():
		var pid: int = int(p)
		if pid != excluir_peer and _peers_spawneados.has(pid):
			res.append(pid)
	return res

func _enviar_a_peers_listos_apariencia(peer_id: int, ap_json: String) -> void:
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		sincronizar_apariencia_jugador_json(peer_id, ap_json)
		return
	var net := get_node_or_null("/root/Network")
	if not multiplayer.is_server() and net and net.get("is_dedicated_vps") == true:
		sincronizar_apariencia_jugador_json.rpc_id(1, peer_id, ap_json)
		sincronizar_apariencia_jugador_json(peer_id, ap_json)
		return
	sincronizar_apariencia_jugador_json(peer_id, ap_json)
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		sincronizar_apariencia_jugador_json.rpc_id(p, peer_id, ap_json)

func _enviar_a_peers_listos_personalizacion(peer_id: int, json_str: String) -> void:
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		sincronizar_personalizacion_vehiculo_json(peer_id, json_str)
		return
	var net := get_node_or_null("/root/Network")
	if not multiplayer.is_server() and net and net.get("is_dedicated_vps") == true:
		sincronizar_personalizacion_vehiculo_json.rpc_id(1, peer_id, json_str)
		sincronizar_personalizacion_vehiculo_json(peer_id, json_str)
		return
	sincronizar_personalizacion_vehiculo_json(peer_id, json_str)
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		sincronizar_personalizacion_vehiculo_json.rpc_id(p, peer_id, json_str)

@rpc("any_peer", "unreliable_ordered")
func _rpc_relay_vehiculo(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3, activo_v: bool, emerg_v: bool, dir_i: bool, dir_d: bool, ang_d: float) -> void:
	if multiplayer.is_server():
		var remitente := multiplayer.get_remote_sender_id()
		var id_real := remitente if remitente > 0 else peer_id
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true:
			for p in obtener_peers_listos(id_real):
				_rpc_relay_vehiculo.rpc_id(p, id_real, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)
		_aplicar_estado_vehiculo_remoto(id_real, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)
		return
	if peer_id == multiplayer.get_unique_id():
		return
	_aplicar_estado_vehiculo_remoto(peer_id, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)

func _interpolar_entidades_remotas(delta: float) -> void:
	if _remote_sync_targets.is_empty():
		return
	var ahora := Time.get_ticks_msec() * 0.001
	var stale: Array[String] = []
	for node_name in _remote_sync_targets.keys():
		var ent := _buscar_entidad(str(node_name))
		if not is_instance_valid(ent) or ent.is_multiplayer_authority() or ent.has_meta("remolcado_por_peer"):
			stale.append(str(node_name))
			continue
		var st: Dictionary = _remote_sync_targets[node_name]
		var age := clampf(ahora - float(st.get("t_recv", ahora)), 0.0, 0.12)
		var lin_v: Vector3 = st.get("lin_v", Vector3.ZERO)
		var ang_v: Vector3 = st.get("ang_v", Vector3.ZERO)
		var target_pos: Vector3 = (st.get("pos", ent.global_position) as Vector3) + lin_v * age
		var target_rot: Vector3 = (st.get("rot", ent.global_rotation) as Vector3) + ang_v * age
		if ent.global_position.distance_squared_to(target_pos) > 100.0:
			# Teletransporte / desfase grande (>10m): ajuste inmediato sin arrastre
			ent.global_position = target_pos
			ent.global_rotation = target_rot
		else:
			var rate := 22.0 if bool(st.get("es_trailer", false)) else 18.0
			var alpha := 1.0 - exp(-rate * delta)
			ent.global_position = ent.global_position.lerp(target_pos, alpha)
			ent.global_rotation = Vector3(
				lerp_angle(ent.global_rotation.x, target_rot.x, alpha),
				lerp_angle(ent.global_rotation.y, target_rot.y, alpha),
				lerp_angle(ent.global_rotation.z, target_rot.z, alpha)
			)
		if ent is RigidBody3D:
			(ent as RigidBody3D).linear_velocity = lin_v
			(ent as RigidBody3D).angular_velocity = ang_v
	for k in stale:
		_remote_sync_targets.erase(k)


func _aplicar_estado_vehiculo_remoto(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3, activo_v: bool, emerg_v: bool, dir_i: bool, dir_d: bool, ang_d: float) -> void:
	var nname := "Vehiculo_" + str(peer_id)
	var veh := _buscar_entidad(nname)
	if not is_instance_valid(veh) or veh.is_multiplayer_authority():
		return
	if not veh.has_meta("remolcado_por_peer"):
		_remote_sync_targets[nname] = {
			"pos": pos,
			"rot": rot,
			"lin_v": lin_v,
			"ang_v": ang_v,
			"t_recv": Time.get_ticks_msec() * 0.001,
			"es_trailer": false
		}
	if "activo" in veh:
		veh.set("activo", activo_v)
	if "luces_emergencia" in veh:
		veh.set("luces_emergencia", emerg_v)
	if "direccional_izquierda" in veh:
		veh.set("direccional_izquierda", dir_i)
	if "direccional_derecha" in veh:
		veh.set("direccional_derecha", dir_d)
	if "angulo_direccion_red" in veh:
		veh.set("angulo_direccion_red", ang_d)

@rpc("any_peer", "unreliable_ordered")
func _rpc_relay_trailer(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3) -> void:
	if multiplayer.is_server():
		var remitente := multiplayer.get_remote_sender_id()
		var id_real := remitente if remitente > 0 else peer_id
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true:
			for p in obtener_peers_listos(id_real):
				_rpc_relay_trailer.rpc_id(p, id_real, pos, rot, lin_v, ang_v)
		_aplicar_estado_trailer_remoto(id_real, pos, rot, lin_v, ang_v)
		return
	if peer_id == multiplayer.get_unique_id():
		return
	_aplicar_estado_trailer_remoto(peer_id, pos, rot, lin_v, ang_v)

func _aplicar_estado_trailer_remoto(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3) -> void:
	var nname := "Trailer_" + str(peer_id)
	var tr := _buscar_entidad(nname)
	if not is_instance_valid(tr) or tr.is_multiplayer_authority():
		return
	_remote_sync_targets[nname] = {
		"pos": pos,
		"rot": rot,
		"lin_v": lin_v,
		"ang_v": ang_v,
		"t_recv": Time.get_ticks_msec() * 0.001,
		"es_trailer": true
	}

@rpc("any_peer", "unreliable_ordered")
func _rpc_relay_vehiculo_trabajo(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3, activo_v: bool, emerg_v: bool, dir_i: bool, dir_d: bool, ang_d: float) -> void:
	if multiplayer.is_server():
		var remitente := multiplayer.get_remote_sender_id()
		var id_real := remitente if remitente > 0 else peer_id
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true:
			for p in obtener_peers_listos(id_real):
				_rpc_relay_vehiculo_trabajo.rpc_id(p, id_real, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)
		_aplicar_estado_vehiculo_trabajo_remoto(id_real, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)
		return
	if peer_id == multiplayer.get_unique_id():
		return
	_aplicar_estado_vehiculo_trabajo_remoto(peer_id, pos, rot, lin_v, ang_v, activo_v, emerg_v, dir_i, dir_d, ang_d)

func _aplicar_estado_vehiculo_trabajo_remoto(peer_id: int, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3, activo_v: bool, emerg_v: bool, dir_i: bool, dir_d: bool, ang_d: float) -> void:
	var nname := "VehiculoTrabajo_" + str(peer_id)
	var veh := _buscar_entidad(nname)
	if not is_instance_valid(veh) or veh.is_multiplayer_authority():
		return
	_remote_sync_targets[nname] = {
		"pos": pos,
		"rot": rot,
		"lin_v": lin_v,
		"ang_v": ang_v,
		"t_recv": Time.get_ticks_msec() * 0.001,
		"es_trailer": false
	}
	if "activo" in veh:
		veh.set("activo", activo_v)
	if "luces_emergencia" in veh:
		veh.set("luces_emergencia", emerg_v)
	if "direccional_izquierda" in veh:
		veh.set("direccional_izquierda", dir_i)
	if "direccional_derecha" in veh:
		veh.set("direccional_derecha", dir_d)
	if "angulo_direccion_red" in veh:
		veh.set("angulo_direccion_red", ang_d)


func _leer_flags_luces_locales(veh: Node, emerg_v: bool, dir_i: bool, dir_d: bool) -> int:
	var flags := 0
	var faros := veh.get_node_or_null("Luces/Luces delanteras")
	if is_instance_valid(faros) and "modo_luces" in faros:
		flags |= (clampi(int(faros.get("modo_luces")), 0, 2) & 3)
	var activo_v := bool(veh.get("activo")) if "activo" in veh else false
	var iv := get_node_or_null("/root/InputVehiculo")
	if activo_v and is_instance_valid(iv):
		var freno_on := (float(iv.get("freno")) > 0.05) or (bool(iv.get("freno_mano")) if "freno_mano" in iv else false)
		if freno_on:
			flags |= 4
		var rev_on := bool(iv.call("esta_en_reversa")) if iv.has_method("esta_en_reversa") else (int(iv.get("marcha_actual")) == 1)
		if rev_on:
			flags |= 8
	if dir_i:
		flags |= 16
	if dir_d:
		flags |= 32
	if emerg_v:
		flags |= 64
	return flags


@rpc("any_peer", "reliable")
func _rpc_relay_luces_vehiculo(peer_id: int, flags: int, es_trabajo: bool) -> void:
	if multiplayer.is_server():
		var remitente := multiplayer.get_remote_sender_id()
		var id_real := remitente if remitente > 0 else peer_id
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true:
			for p in obtener_peers_listos(id_real):
				_rpc_relay_luces_vehiculo.rpc_id(p, id_real, flags, es_trabajo)
		_aplicar_luces_vehiculo_remoto(id_real, flags, es_trabajo)
		return
	if peer_id == multiplayer.get_unique_id():
		return
	_aplicar_luces_vehiculo_remoto(peer_id, flags, es_trabajo)


func _aplicar_luces_vehiculo_remoto(peer_id: int, flags: int, es_trabajo: bool) -> void:
	var prefijo := "VehiculoTrabajo_" if es_trabajo else "Vehiculo_"
	var veh := _buscar_entidad(prefijo + str(peer_id))
	if not is_instance_valid(veh) or veh.is_multiplayer_authority():
		return
	var modo_faros := flags & 3
	var freno_on := (flags & 4) != 0
	var rev_on := (flags & 8) != 0
	var dir_i := (flags & 16) != 0
	var dir_d := (flags & 32) != 0
	var emerg_v := (flags & 64) != 0

	var faros := veh.get_node_or_null("Luces/Luces delanteras")
	if is_instance_valid(faros):
		if faros.has_method("aplicar_estado_red"):
			faros.call("aplicar_estado_red", modo_faros)
		elif faros.has_method("encender_luces"):
			faros.call("encender_luces", modo_faros)

	var stop := veh.get_node_or_null("Luces/LuzStop")
	if is_instance_valid(stop):
		if freno_on and stop.has_method("forzar_encendido"):
			stop.call("forzar_encendido")
		elif not freno_on and stop.has_method("forzar_apagado"):
			stop.call("forzar_apagado")

	var rev := veh.get_node_or_null("Luces/LuzReversa")
	if is_instance_valid(rev):
		if rev_on and rev.has_method("forzar_encendido"):
			rev.call("forzar_encendido")
		elif not rev_on and rev.has_method("forzar_apagado"):
			rev.call("forzar_apagado")

	var dirs := veh.get_node_or_null("Luces/Direccionales")
	if is_instance_valid(dirs) and dirs.has_method("aplicar_estado_red"):
		dirs.call("aplicar_estado_red", dir_i, dir_d, emerg_v)

func _configurar_contenedores(raiz: Node) -> void:
	_contenedor_jugadores = raiz.get_node_or_null("ContenedorJugadores") as Node3D
	if not _contenedor_jugadores:
		_contenedor_jugadores = Node3D.new()
		_contenedor_jugadores.name = "ContenedorJugadores"
		if raiz.is_node_ready():
			raiz.add_child(_contenedor_jugadores)
		else:
			raiz.add_child.call_deferred(_contenedor_jugadores)

	_contenedor_vehiculos = raiz.get_node_or_null("ContenedorVehiculos") as Node3D
	if not _contenedor_vehiculos:
		_contenedor_vehiculos = Node3D.new()
		_contenedor_vehiculos.name = "ContenedorVehiculos"
		if raiz.is_node_ready():
			raiz.add_child(_contenedor_vehiculos)
		else:
			raiz.add_child.call_deferred(_contenedor_vehiculos)

	_world_sync = raiz.get_node_or_null("WorldStateSynchronizer") as MultiplayerSynchronizer

func _ocultar_nodos_default(raiz: Node) -> void:
	for node_name in ["Jugador2", "T800_Alargada", "RigidBody3D", "Mespark"]:
		var n = raiz.get_node_or_null(node_name)
		if n:
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED

func _limpiar_nodos_default() -> void:
	var raiz = get_parent()
	if not raiz:
		return
	for node_name in ["Jugador2", "T800_Alargada", "RigidBody3D", "Mespark"]:
		var n = raiz.get_node_or_null(node_name)
		if n and is_instance_valid(n):
			n.queue_free()

# ─────────────────────────────────────────────────────────────────────────────
# HANDSHAKE Y SINCRONIZACIÓN CLIENTE <-> HOST
# ─────────────────────────────────────────────────────────────────────────────

func _iniciar_handshake_cliente() -> void:
	_intentos_handshake = 0
	_enviar_peer_listo()

	# Configurar timer de reintento por si el Host estaba ocupado cargando mapa
	if not _timer_handshake_cliente:
		_timer_handshake_cliente = Timer.new()
		_timer_handshake_cliente.name = "TimerHandshake"
		_timer_handshake_cliente.wait_time = 0.9
		_timer_handshake_cliente.autostart = false
		_timer_handshake_cliente.one_shot = false
		_timer_handshake_cliente.timeout.connect(_on_timer_handshake_timeout)
		add_child(_timer_handshake_cliente)

	_timer_handshake_cliente.start()

func _obtener_apariencia_local_dict() -> Dictionary:
	var du := get_node_or_null("/root/DatosUsuario")
	if du and "apariencia_jugador" in du and du.apariencia_jugador is Dictionary:
		return (du.apariencia_jugador as Dictionary).duplicate(true)
	return {}

func _compactar_valor_red(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 0.01)
	if v is Array:
		var out: Array = []
		out.resize((v as Array).size())
		for i in range((v as Array).size()):
			out[i] = _compactar_valor_red(v[i])
		return out
	if v is Dictionary:
		var out_d: Dictionary = {}
		for k in (v as Dictionary).keys():
			out_d[k] = _compactar_valor_red(v[k])
		return out_d
	return v

func _serializar_json_comprimido(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var compactado: Variant = _compactar_valor_red(d)
	var raw := JSON.stringify(compactado).to_utf8_buffer()
	var comp := raw.compress(FileAccess.COMPRESSION_GZIP)
	if comp.size() > 0 and comp.size() + 4 < raw.size():
		return "GZ:%d:%s" % [raw.size(), Marshalls.raw_to_base64(comp)]
	return raw.get_string_from_utf8()

func _deserializar_json_comprimido(txt: String) -> Variant:
	var limpio := txt.strip_edges()
	if limpio.is_empty():
		return null
	if limpio.begins_with("GZ:"):
		var partes := limpio.split(":", true, 2)
		if partes.size() == 3:
			var orig_size := int(partes[1])
			var comp := Marshalls.base64_to_raw(partes[2])
			if orig_size > 0 and not comp.is_empty():
				var decomp := comp.decompress(orig_size, FileAccess.COMPRESSION_GZIP)
				if not decomp.is_empty():
					return JSON.parse_string(decomp.get_string_from_utf8())
		return null
	return JSON.parse_string(limpio)

func _obtener_apariencia_local_json() -> String:
	return _serializar_json_comprimido(_obtener_apariencia_local_dict())

func _obtener_personalizacion_vehiculo_local_dict() -> Dictionary:
	var du := get_node_or_null("/root/DatosUsuario")
	if not du or not ("vehiculos_personalizados" in du):
		return {}
	var dicts = du.get("vehiculos_personalizados")
	if not (dicts is Dictionary):
		return {}
	var id_veh := _obtener_vehiculo_local_id()
	if dicts.has(id_veh) and dicts[id_veh] is Dictionary:
		return (dicts[id_veh] as Dictionary).duplicate(true)
	var aliases := {
		"T800_A": ["T800_Alargada", "T800", "800_Modular"],
		"T800_Alargada": ["T800_A", "T800", "800_Modular"],
		"T800": ["T800_A", "T800_Alargada", "800_Modular"],
		"800_Modular": ["T800_A", "T800_Alargada", "T800"],
		"ToyotaHiace": ["Hiage"],
		"Hiage": ["ToyotaHiace"]
	}
	for alt in aliases.get(id_veh, []):
		if dicts.has(alt) and dicts[alt] is Dictionary:
			return (dicts[alt] as Dictionary).duplicate(true)
	return {}

func _obtener_personalizacion_vehiculo_local_json() -> String:
	return _serializar_json_comprimido(_obtener_personalizacion_vehiculo_local_dict())

func _on_apariencia_local_cambiada(apariencia: Dictionary) -> void:
	if not is_inside_tree() or not multiplayer or not multiplayer.has_multiplayer_peer():
		return
	var mi_id := multiplayer.get_unique_id()
	_apariencias_jugadores[mi_id] = apariencia.duplicate(true)
	_enviar_a_peers_listos_apariencia(mi_id, _serializar_json_comprimido(apariencia))

func _enviar_peer_listo() -> void:
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		return
	var mi_id = multiplayer.get_unique_id()
	var mi_nombre = _obtener_nombre_jugador(mi_id)
	var red = get_node_or_null("/root/RedManager")
	if red and red.has_method("registrar_nombre_jugador"):
		red.registrar_nombre_jugador.rpc(mi_id, mi_nombre)
	var mi_modelo := _obtener_vehiculo_local_id()
	var ap_json := _obtener_apariencia_local_json()
	var veh_json := _obtener_personalizacion_vehiculo_local_json()
	var mi_uid_db := _obtener_supabase_uid_local()
	print("[MultiplayerManager] Cliente (ID: %d) enviando peer_listo al Host (vehículo: %s, uid_db: %s)..." % [mi_id, mi_modelo, mi_uid_db])
	peer_listo.rpc_id(1, mi_nombre, mi_modelo, ap_json, veh_json, mi_uid_db)

func _obtener_supabase_uid_local() -> String:
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and "user_id" in sb:
		var uid_sb := str(sb.get("user_id")).strip_edges()
		if not uid_sb.is_empty():
			return uid_sb
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		if "firebase_uid" in du:
			var uid_fb := str(du.get("firebase_uid")).strip_edges()
			if not uid_fb.is_empty():
				return uid_fb
	return ""

func _on_timer_handshake_timeout() -> void:
	var mi_id = multiplayer.get_unique_id()
	if _buscar_entidad("Jugador_" + str(mi_id)) != null:
		# Ya aparecimos en el juego, detener el timer y ocultar aviso de espera
		if _timer_handshake_cliente:
			_timer_handshake_cliente.stop()
		_ocultar_panel_espera_mp()
		return

	_intentos_handshake += 1
	if _intentos_handshake == 5:
		_mostrar_panel_espera_mp("Esperando que el servidor envíe tu personaje y vehículo...\n(Si el VPS 24/7 aún no tiene el último parche de red o está reiniciando, puedes reintentar o volver al lobby.)")
	elif is_instance_valid(_lbl_espera_mp) and _intentos_handshake > 5:
		_lbl_espera_mp.text = "Esperando spawn del servidor (intento %d/25)...\nVerifica que el servidor VPS tenga MultiplayerManager.gd actualizado." % mini(_intentos_handshake, 25)
	if _intentos_handshake <= 25:
		print("[MultiplayerManager] Reintentando peer_listo hacia el Host (intento %d/25)..." % _intentos_handshake)
		_enviar_peer_listo()
	else:
		if _timer_handshake_cliente:
			_timer_handshake_cliente.stop()
		_mostrar_panel_espera_mp("El servidor no respondió al spawn tras 25 intentos.\nPulsa 'Reintentar' si el VPS acaba de reiniciar, o 'Volver al Lobby'.")

@rpc("authority", "call_remote", "reliable")
func solicitar_listo_a_peer() -> void:
	if not multiplayer.is_server():
		_enviar_peer_listo()

# ─────────────────────────────────────────────────────────────────────────────
# GESTIÓN DE SLOTS Y SPAWN (MÁXIMO 5 JUGADORES)
# ─────────────────────────────────────────────────────────────────────────────

func _obtener_slot_para_peer(peer_id: int) -> int:
	if _slots_ocupados.has(peer_id):
		return int(_slots_ocupados[peer_id])
	var usados: Array[int] = []
	for s in _slots_ocupados.values():
		usados.append(int(s))
	for i in range(MAX_JUGADORES):
		if not usados.has(i):
			_slots_ocupados[peer_id] = i
			return i
	return -1

func _obtener_posiciones_slot(slot_idx: int) -> Dictionary:
	var raiz = get_parent()
	var idx_clamped = clampi(slot_idx, 0, MAX_JUGADORES - 1)
	var base_p := BASE_PLAYER_POS
	var base_v := BASE_VEHICLE_POS
	if Engine.has_meta("nt_mp_spawn_pos"):
		var custom_spawn: Variant = Engine.get_meta("nt_mp_spawn_pos")
		if custom_spawn is Vector3:
			base_p = custom_spawn + Vector3(0.0, 0.25, 0.0)
			base_v = custom_spawn + Vector3(3.6, 0.35, -2.5)

	var p_pos = base_p + Vector3(SPAWN_OFFSETS_X[idx_clamped], 0.0, 0.0)
	var v_pos = base_v + Vector3(SPAWN_OFFSETS_X[idx_clamped], 0.0, 0.0)

	if raiz:
		var marker_p = raiz.get_node_or_null("PuntosSpawn/PuntosJugadores/SpawnJugador" + str(idx_clamped + 1)) as Node3D
		if marker_p:
			p_pos = marker_p.global_position
		var marker_v = raiz.get_node_or_null("PuntosSpawn/PuntosVehiculos/SpawnVehiculo" + str(idx_clamped + 1)) as Node3D
		if marker_v:
			v_pos = marker_v.global_position
		p_pos = _ajustar_pos_sobre_suelo(raiz, p_pos, 0.25)
		v_pos = _ajustar_pos_sobre_suelo(raiz, v_pos, 0.35)

	return {"player_pos": p_pos, "vehicle_pos": v_pos}


func _ajustar_pos_sobre_suelo(raiz: Node, pos: Vector3, margen_y: float) -> Vector3:
	if not (raiz is Node3D):
		return pos
	var out := pos
	var ctrl_terr := raiz.find_child("ControladorTerreno", true, false)
	if ctrl_terr and "terrain" in ctrl_terr and is_instance_valid(ctrl_terr.terrain) and ctrl_terr.terrain.data:
		var h_terr: float = ctrl_terr.terrain.data.get_height(pos)
		if not is_nan(h_terr) and not is_inf(h_terr):
			out.y = maxf(out.y, h_terr + margen_y)
	var mundo := (raiz as Node3D).get_world_3d()
	if not mundo or not mundo.direct_space_state:
		return out
	var space := mundo.direct_space_state
	var excl: Array[RID] = []
	var y_origen: float = maxf(out.y + 25.0, 40.0)
	for _i in range(6):
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(out.x, y_origen, out.z),
			Vector3(out.x, out.y - 25.0, out.z),
			1,
			excl
		)
		var res := space.intersect_ray(q)
		if res.is_empty():
			break
		var hit_col = res["collider"]
		if hit_col is VehicleBody3D or hit_col is RigidBody3D or hit_col is CharacterBody3D:
			excl.append(res["rid"])
			y_origen = (res["position"] as Vector3).y - 0.05
			continue
		var norm: Vector3 = res["normal"]
		if norm.y >= 0.45:
			out.y = maxf(out.y, (res["position"] as Vector3).y + margen_y)
			return out
		excl.append(res["rid"])
		y_origen = (res["position"] as Vector3).y - 0.05
	return out

func _asignar_y_spawnear_peer(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if _slots_ocupados.size() >= MAX_JUGADORES and not _slots_ocupados.has(peer_id):
		print("[MultiplayerManager] Cupo máximo alcanzado (5/5). Rechazando spawn para peer: ", peer_id)
		return

	var slot = _obtener_slot_para_peer(peer_id)
	if slot < 0:
		return

	var coords = _obtener_posiciones_slot(slot)
	var nombre = _obtener_nombre_jugador(peer_id)
	if peer_id == multiplayer.get_unique_id():
		if not _vehiculos_peers.has(peer_id):
			_vehiculos_peers[peer_id] = _obtener_vehiculo_local_id()
		if not _apariencias_jugadores.has(peer_id):
			var ap_local := _obtener_apariencia_local_dict()
			if not ap_local.is_empty():
				_apariencias_jugadores[peer_id] = ap_local
		if not _personalizacion_vehiculos.has(peer_id):
			var veh_local := _obtener_personalizacion_vehiculo_local_dict()
			if not veh_local.is_empty():
				_personalizacion_vehiculos[peer_id] = veh_local
	var modelo_veh: String = str(_vehiculos_peers.get(peer_id, "T800_A"))
	_peers_spawneados[peer_id] = true

	print("[MultiplayerManager] Spawneando peer %d (%s, %s) en slot %d..." % [peer_id, nombre, modelo_veh, slot])
	spawn_entidad("vehicle", peer_id, coords.vehicle_pos, nombre, modelo_veh)
	spawn_entidad("player", peer_id, coords.player_pos, nombre, "")
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		spawn_entidad.rpc_id(p, "vehicle", peer_id, coords.vehicle_pos, nombre, modelo_veh)
		spawn_entidad.rpc_id(p, "player", peer_id, coords.player_pos, nombre, "")
	if _apariencias_jugadores.has(peer_id):
		var ap_json_sp := _serializar_json_comprimido(_apariencias_jugadores[peer_id])
		sincronizar_apariencia_jugador_json(peer_id, ap_json_sp)
		for p in obtener_peers_listos(multiplayer.get_unique_id()):
			sincronizar_apariencia_jugador_json.rpc_id(p, peer_id, ap_json_sp)
	if _personalizacion_vehiculos.has(peer_id):
		var pv_json_sp := _serializar_json_comprimido(_personalizacion_vehiculos[peer_id])
		sincronizar_personalizacion_vehiculo_json(peer_id, pv_json_sp)
		for p in obtener_peers_listos(multiplayer.get_unique_id()):
			sincronizar_personalizacion_vehiculo_json.rpc_id(p, peer_id, pv_json_sp)
	_actualizar_hud_multijugador()

@rpc("any_peer", "call_remote", "reliable")
func peer_listo(nombre_cliente: String = "", modelo_vehiculo: String = "", apariencia_json: String = "", personalizacion_veh_json: String = "", supabase_uid: String = "") -> void:
	if not multiplayer.is_server():
		return
	var peer_id = multiplayer.get_remote_sender_id()
	if peer_id <= 0:
		return
	var uid_limpio := supabase_uid.strip_edges()
	if not uid_limpio.is_empty():
		_uids_supabase_peers[peer_id] = uid_limpio
	if modelo_vehiculo.strip_edges() != "":
		_vehiculos_peers[peer_id] = modelo_vehiculo.strip_edges()
	if apariencia_json.strip_edges() != "":
		var ap_parsed = _deserializar_json_comprimido(apariencia_json)
		if ap_parsed is Dictionary and not ap_parsed.is_empty():
			_apariencias_jugadores[peer_id] = ap_parsed
	if personalizacion_veh_json.strip_edges() != "":
		var pv_parsed = _deserializar_json_comprimido(personalizacion_veh_json)
		if pv_parsed is Dictionary and not pv_parsed.is_empty():
			_personalizacion_vehiculos[peer_id] = pv_parsed

	print("[MultiplayerManager] Host recibió peer_listo de peer: ", peer_id, " (", nombre_cliente, ")")

	# Verificar límite estricto de 5 personas
	if _slots_ocupados.size() >= MAX_JUGADORES and not _slots_ocupados.has(peer_id):
		return

	var nom_cli := nombre_cliente.strip_edges()
	if nom_cli != "" and nom_cli != "Jugador" and nom_cli != "Conductor":
		var net = get_node_or_null("/root/Network")
		if net:
			net.nombres_jugadores[peer_id] = nom_cli
		var red = get_node_or_null("/root/RedManager")
		if red:
			red.nombres_jugadores[peer_id] = nom_cli

	# 1. Sincronizar lista completa de nombres al cliente entrante
	var net_node = get_node_or_null("/root/Network")
	if net_node and net_node.has_method("_rpc_sincronizar_lista_jugadores"):
		net_node._rpc_sincronizar_lista_jugadores.rpc(net_node.nombres_jugadores, net_node.current_room_name, MAX_JUGADORES)

	# 2. Enviar al nuevo cliente todas las entidades que ya existen en el juego
	for existing_peer in _peers_spawneados.keys():
		var ep := int(existing_peer)
		if ep == peer_id:
			continue
		var p_node = _buscar_entidad("Jugador_" + str(ep))
		var v_node = _buscar_entidad("Vehiculo_" + str(ep))
		var p_nombre = _obtener_nombre_jugador(ep)
		if v_node:
			spawn_entidad.rpc_id(peer_id, "vehicle", ep, v_node.global_position, p_nombre, str(_vehiculos_peers.get(ep, "T800_A")))
		if p_node:
			spawn_entidad.rpc_id(peer_id, "player", ep, p_node.global_position, p_nombre, "")
		if _apariencias_jugadores.has(ep):
			sincronizar_apariencia_jugador_json.rpc_id(peer_id, ep, _serializar_json_comprimido(_apariencias_jugadores[ep]))
		if _personalizacion_vehiculos.has(ep):
			sincronizar_personalizacion_vehiculo_json.rpc_id(peer_id, ep, _serializar_json_comprimido(_personalizacion_vehiculos[ep]))
		var t_node = _buscar_entidad("Trailer_" + str(ep))
		if t_node and _trailers_activos.has(ep):
			var td: Dictionary = _trailers_activos[ep]
			spawn_trailer_red.rpc_id(peer_id, ep, str(td.get("ruta", "")), t_node.global_position, t_node.global_rotation, str(td.get("carga_id", "")), false)
		var vt_node = _buscar_entidad("VehiculoTrabajo_" + str(ep))
		if vt_node and _vehiculos_trabajo_activos.has(ep):
			var vtd: Dictionary = _vehiculos_trabajo_activos[ep]
			spawn_vehiculo_trabajo_red.rpc_id(peer_id, ep, str(vtd.get("ruta", "")), vt_node.global_position, vt_node.global_rotation)
		if _nombres_verificados_db.get(ep, false) == true:
			sincronizar_nombre_verificado_red.rpc_id(peer_id, ep, p_nombre, true)

	# 3. Spawnear al nuevo cliente solo en los peers que ya están listos en partida
	_asignar_y_spawnear_peer(peer_id)
	var nom_notif := _obtener_nombre_jugador(peer_id)
	notificar_conexion_jugador(peer_id, nom_notif)
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		notificar_conexion_jugador.rpc_id(p, peer_id, nom_notif)

	# 4. Verificar el nombre real del jugador contra Supabase (public.perfiles)
	if not uid_limpio.is_empty():
		_verificar_nombre_peer_en_db(peer_id, uid_limpio)

	# 5. Actualizar visibilidad de todos los sincronizadores
	_actualizar_visibilidad_sincronizadores()

func _verificar_nombre_peer_en_db(peer_id: int, uid_db: String) -> void:
	if not multiplayer.is_server() or uid_db.is_empty():
		return
	var sb := get_node_or_null("/root/SupabaseManager")
	if not sb or not sb.has_method("consultar_nombre_verificado_por_id"):
		return
	sb.call("consultar_nombre_verificado_por_id", uid_db, func(nombre_db: String, verificado: bool):
		if not is_inside_tree() or not verificado or nombre_db.strip_edges().is_empty():
			return
		var nom_final := nombre_db.strip_edges()
		print("[MultiplayerManager] Nombre verificado en DB para peer %d: %s" % [peer_id, nom_final])
		var net_v := get_node_or_null("/root/Network")
		if net_v and "nombres_jugadores" in net_v:
			net_v.nombres_jugadores[peer_id] = nom_final
			if net_v.has_method("_rpc_sincronizar_lista_jugadores"):
				net_v._rpc_sincronizar_lista_jugadores.rpc(net_v.nombres_jugadores, net_v.current_room_name, MAX_JUGADORES)
		var red_v := get_node_or_null("/root/RedManager")
		if red_v and "nombres_jugadores" in red_v:
			red_v.nombres_jugadores[peer_id] = nom_final
		sincronizar_nombre_verificado_red(peer_id, nom_final, true)
		for p in obtener_peers_listos(multiplayer.get_unique_id()):
			sincronizar_nombre_verificado_red.rpc_id(p, peer_id, nom_final, true)
	)

@rpc("authority", "call_local", "reliable")
func sincronizar_nombre_verificado_red(peer_id: int, nombre_verificado: String, verificado_db: bool = true) -> void:
	var nom_limpio := nombre_verificado.strip_edges()
	if nom_limpio.is_empty():
		return
	_nombres_verificados_db[peer_id] = verificado_db
	var net_v := get_node_or_null("/root/Network")
	if net_v and "nombres_jugadores" in net_v:
		net_v.nombres_jugadores[peer_id] = nom_limpio
	var red_v := get_node_or_null("/root/RedManager")
	if red_v and "nombres_jugadores" in red_v:
		red_v.nombres_jugadores[peer_id] = nom_limpio
	_actualizar_etiquetas_nombres_en_mundo()
	_actualizar_hud_multijugador()

@rpc("authority", "call_local", "reliable")
func spawn_entidad(type: String, peer_id: int, pos: Vector3, nombre_jugador: String = "", modelo_vehiculo: String = "") -> void:
	_peers_spawneados[peer_id] = true
	var nom_param := nombre_jugador.strip_edges()
	var nombre_mostrar := nom_param if (nom_param != "" and nom_param != "Jugador") else _obtener_nombre_jugador(peer_id)

	if type == "player":
		var node_name = "Jugador_" + str(peer_id)
		if _buscar_entidad(node_name) != null:
			return

		var es_local := (peer_id == multiplayer.get_unique_id())
		var player: Node3D = null
		var pos_segura := _ajustar_pos_sobre_suelo(get_parent(), pos, 0.25)

		if es_local:
			var scene = load(PLAYER_SCENE) as PackedScene
			if not scene:
				push_error("[MultiplayerManager] No se encontró PLAYER_SCENE: " + PLAYER_SCENE)
				return
			player = scene.instantiate()
		else:
			player = _crear_capsula_jugador_remoto(peer_id)

		player.name = node_name
		# CRÍTICO: Asignar autoridad ANTES de add_child() para que jugador3D._ready() detecte si es local o remoto
		player.set_multiplayer_authority(peer_id)
		player.position = pos_segura

		_add_synchronizer(player, peer_id, {
			".:global_position": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:global_rotation": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:_conduciendo": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
			".:_anim_actual": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE
		})

		_agregar_etiqueta_nombre_3d(player, nombre_mostrar, Vector3(0, 2.15, 0), bool(_nombres_verificados_db.get(peer_id, false)))

		var parent_target: Node = _contenedor_jugadores if (is_instance_valid(_contenedor_jugadores) and _contenedor_jugadores.is_inside_tree()) else get_parent()
		parent_target.add_child(player, true)

		if es_local:
			if _timer_handshake_cliente:
				_timer_handshake_cliente.stop()
			_ocultar_panel_espera_mp()
			_activar_camara_y_terreno(player)
			_estabilizar_entidad_en_suelo(player, pos_segura, 0.28)
			_activar_camara_deferred.call_deferred(player)
			var ap_json := _obtener_apariencia_local_json()
			if ap_json != "" and multiplayer.has_multiplayer_peer():
				_enviar_a_peers_listos_apariencia(peer_id, ap_json)
		elif _apariencias_jugadores.has(peer_id) and player.has_method("aplicar_apariencia_remota"):
			player.call_deferred("aplicar_apariencia_remota", _apariencias_jugadores[peer_id])

	elif type == "vehicle":
		var node_name = "Vehiculo_" + str(peer_id)
		if _buscar_entidad(node_name) != null:
			return

		var modelo_resuelto := modelo_vehiculo if modelo_vehiculo != "" else (_obtener_vehiculo_local_id() if peer_id == multiplayer.get_unique_id() else "T800_A")
		var ruta_veh := _resolver_ruta_vehiculo(modelo_resuelto)
		var scene = load(ruta_veh) as PackedScene
		var vehicle: Node3D = null
		if scene:
			vehicle = scene.instantiate() as Node3D
		elif multiplayer.is_server():
			push_warning("[MultiplayerManager] Usando nodo RigidBody3D placeholder en servidor para: " + ruta_veh)
			var rb_ph := RigidBody3D.new()
			rb_ph.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			rb_ph.freeze = true
			vehicle = rb_ph
		else:
			push_error("[MultiplayerManager] No se encontró escena de vehículo: " + ruta_veh)
			return
		var es_veh_local := (peer_id == multiplayer.get_unique_id())
		var pos_veh_segura := _ajustar_pos_sobre_suelo(get_parent(), pos, 0.35)
		vehicle.name = node_name
		vehicle.set_meta("modelo_id", modelo_resuelto)
		# CRÍTICO: Asignar autoridad ANTES de add_child()
		vehicle.set_multiplayer_authority(peer_id)
		vehicle.position = pos_veh_segura
		if vehicle is RigidBody3D:
			var rb := vehicle as RigidBody3D
			if es_veh_local:
				rb.freeze = true
			else:
				rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
				rb.freeze = true

		var net_sync := get_node_or_null("/root/Network")
		if not (net_sync and net_sync.get("is_dedicated_vps") == true):
			_add_synchronizer(vehicle, peer_id, {
				".:global_position": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
				".:global_rotation": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
				".:linear_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
				".:angular_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
				".:activo": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
				".:luces_emergencia": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
				".:direccional_izquierda": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
				".:direccional_derecha": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
				".:angulo_direccion_red": SceneReplicationConfig.REPLICATION_MODE_ALWAYS
			})

		if peer_id != multiplayer.get_unique_id():
			_agregar_etiqueta_nombre_3d(vehicle, "🚛 " + nombre_mostrar, Vector3(0, 4.2, 0))

		var parent_target: Node = _contenedor_vehiculos if (is_instance_valid(_contenedor_vehiculos) and _contenedor_vehiculos.is_inside_tree()) else get_parent()
		parent_target.add_child(vehicle, true)
		if es_veh_local and vehicle is RigidBody3D:
			_estabilizar_entidad_en_suelo(vehicle, pos_veh_segura, 0.38)

		if _personalizacion_vehiculos.has(peer_id):
			_aplicar_personalizacion_vehiculo_deferred.call_deferred(peer_id, _personalizacion_vehiculos[peer_id])
		elif peer_id == multiplayer.get_unique_id():
			_enviar_personalizacion_guardada_deferred.call_deferred(peer_id)

	_actualizar_hud_multijugador()

func _buscar_entidad(nombre: String) -> Node3D:
	if is_instance_valid(_contenedor_jugadores) and _contenedor_jugadores.has_node(nombre):
		return _contenedor_jugadores.get_node(nombre) as Node3D
	if is_instance_valid(_contenedor_vehiculos) and _contenedor_vehiculos.has_node(nombre):
		return _contenedor_vehiculos.get_node(nombre) as Node3D
	if get_parent() and get_parent().has_node(nombre):
		return get_parent().get_node(nombre) as Node3D
	return null

func _crear_capsula_jugador_remoto(_peer_id: int) -> CharacterBody3D:
	var cuerpo := CharacterBody3D.new()
	var script_remoto := load("res://codigo/nucleo/red/JugadorCapsulaRemota.gd")
	if script_remoto:
		cuerpo.set_script(script_remoto)
	cuerpo.collision_layer = 2
	cuerpo.collision_mask = 1

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.76
	col.shape = shape
	col.position = Vector3(0.0, 0.88, 0.0)
	cuerpo.add_child(col)

	var glb_path := "res://modelos3d/personajes/Jugador/personaje_humano_modular.glb"
	var escena_voxel := load(glb_path) as PackedScene if ResourceLoader.exists(glb_path) else null
	if escena_voxel:
		var modelo := escena_voxel.instantiate() as Node3D
		modelo.name = "ModeloVoxel"
		# Igual que Modelo en Jugador.tscn (Transform3D -1..): Blender -Y exporta a +Z en glTF,
		# mientras jugador3D.gd orienta el movimiento hacia -Z (atan2(-dir.x, -dir.z)).
		modelo.rotation.y = PI
		var script_cabello := load("res://modelos3d/personajes/Jugador/SelectorCabello.gd")
		if script_cabello:
			modelo.set_script(script_cabello)
			modelo.set("es_remoto", true)
		cuerpo.add_child(modelo)
	else:
		var malla := MeshInstance3D.new()
		var capsula := CapsuleMesh.new()
		capsula.radius = 0.35
		capsula.height = 1.75
		malla.mesh = capsula
		malla.position = Vector3(0.0, 0.875, 0.0)
		cuerpo.add_child(malla)

	return cuerpo

func _activar_camara_y_terreno(player_node: Node) -> void:
	if not is_instance_valid(player_node):
		return
	var cam = player_node.find_child("Camera3D", true, false) as Camera3D
	if cam:
		cam.cull_mask = cam.cull_mask & ~2
		cam.make_current()
	var raiz := get_parent()
	if is_instance_valid(raiz):
		var cam_esp := raiz.get_node_or_null("CamaraEsperaMP")
		if is_instance_valid(cam_esp):
			cam_esp.queue_free()
		var ctrl_terr := raiz.find_child("ControladorTerreno", true, false)
		if ctrl_terr:
			if "bloqueado_en_prueba" in ctrl_terr:
				ctrl_terr.bloqueado_en_prueba = true
			if "terrain" in ctrl_terr and is_instance_valid(ctrl_terr.terrain):
				var t = ctrl_terr.terrain
				t.collision_mode = 1
				t.collision_radius = 96
				t.collision_target = player_node
				if cam:
					t.set_camera(cam)
					t.set_clipmap_target(cam)
			if cam and ctrl_terr.has_method("aplicar_distancia_renderizado"):
				ctrl_terr.aplicar_distancia_renderizado(450.0, cam)

func _activar_camara_deferred(player_node: Node) -> void:
	_activar_camara_y_terreno(player_node)
	_limpiar_nodos_default()

func _estabilizar_entidad_en_suelo(entidad: Node3D, pos_base: Vector3, margen_y: float) -> void:
	if not is_instance_valid(entidad) or not is_inside_tree():
		return
	var raiz := get_parent()
	for _f in range(36):
		await get_tree().physics_frame
		if not is_instance_valid(entidad) or not is_inside_tree():
			return
		var pos_suelo := _ajustar_pos_sobre_suelo(raiz, pos_base, margen_y)
		var tiene_colision := false
		if raiz is Node3D:
			var mundo := (raiz as Node3D).get_world_3d()
			if mundo and mundo.direct_space_state:
				var q := PhysicsRayQueryParameters3D.create(
					Vector3(pos_base.x, maxf(pos_suelo.y + 20.0, 40.0), pos_base.z),
					Vector3(pos_base.x, pos_suelo.y - 10.0, pos_base.z),
					1
				)
				var res := mundo.direct_space_state.intersect_ray(q)
				if not res.is_empty():
					var hit_col = res["collider"]
					if not (hit_col is VehicleBody3D or hit_col is RigidBody3D or hit_col is CharacterBody3D):
						tiene_colision = true
						pos_suelo.y = maxf(pos_suelo.y, (res["position"] as Vector3).y + margen_y)
		if tiene_colision or _f >= 24:
			if entidad is CharacterBody3D:
				if not (entidad.get("_conduciendo") == true):
					if entidad.global_position.y < pos_suelo.y - 0.1 or not tiene_colision:
						entidad.global_position = Vector3(pos_base.x, pos_suelo.y, pos_base.z)
					(entidad as CharacterBody3D).velocity = Vector3.ZERO
			elif entidad is RigidBody3D:
				var rb := entidad as RigidBody3D
				rb.global_position = Vector3(pos_base.x, pos_suelo.y, pos_base.z)
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
				rb.freeze = false
			return

func _on_peer_connected(peer_id: int) -> void:
	print("[MultiplayerManager] Peer conectado a la partida: ", peer_id)
	var net = get_node_or_null("/root/Network")
	var es_dedicado = (net != null and net.get("is_dedicated_vps") == true)
	if not es_dedicado:
		solicitar_listo_a_peer.rpc_id(peer_id)
	_actualizar_visibilidad_sincronizadores()
	_actualizar_hud_multijugador()

func _on_peer_disconnected(peer_id: int) -> void:
	print("[MultiplayerManager] Peer desconectado de la partida: ", peer_id)
	var estaba_en_partida := _slots_ocupados.has(peer_id) or _peers_spawneados.has(peer_id)
	_slots_ocupados.erase(peer_id)
	_peers_spawneados.erase(peer_id)
	if estaba_en_partida:
		despawn_entidades_peer(peer_id)
		for p in obtener_peers_listos(multiplayer.get_unique_id()):
			despawn_entidades_peer.rpc_id(p, peer_id)
	_actualizar_hud_multijugador()

@rpc("authority", "call_local", "reliable")
func despawn_entidades_peer(peer_id: int) -> void:
	_peers_spawneados.erase(peer_id)
	var player = _buscar_entidad("Jugador_" + str(peer_id))
	if player:
		player.queue_free()
	var vehicle = _buscar_entidad("Vehiculo_" + str(peer_id))
	if vehicle:
		vehicle.queue_free()
	var trailer = _buscar_entidad("Trailer_" + str(peer_id))
	if trailer:
		trailer.queue_free()
	var veh_trab = _buscar_entidad("VehiculoTrabajo_" + str(peer_id))
	if veh_trab:
		veh_trab.queue_free()
	_personalizacion_vehiculos.erase(peer_id)
	_apariencias_jugadores.erase(peer_id)
	_trailers_activos.erase(peer_id)
	_remote_sync_targets.erase("Vehiculo_" + str(peer_id))
	_remote_sync_targets.erase("Trailer_" + str(peer_id))
	_remote_sync_targets.erase("VehiculoTrabajo_" + str(peer_id))
	_vehiculos_trabajo_activos.erase(peer_id)
	_uids_supabase_peers.erase(peer_id)
	_nombres_verificados_db.erase(peer_id)
	_actualizar_hud_multijugador()

func _enviar_personalizacion_guardada_deferred(peer_id: int) -> void:
	var veh := _buscar_entidad("Vehiculo_" + str(peer_id))
	if veh:
		var cust := veh.get_node_or_null("CustomizerComponent")
		if not cust:
			cust = veh.find_child("CustomizerComponent", true, false)
		if not cust:
			var cust_script := load("res://codigo/sistemas/taller/customizer_component.gd")
			if cust_script:
				cust = Node.new()
				cust.set_script(cust_script)
				cust.name = "CustomizerComponent"
				veh.add_child(cust)
		if cust and cust.has_method("cargar_personalizacion"):
			cust.cargar_personalizacion()

	var d := _obtener_personalizacion_vehiculo_local_dict()
	if d.is_empty():
		return
	var json_str := _serializar_json_comprimido(d)
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		_enviar_a_peers_listos_personalizacion(peer_id, json_str)
	else:
		sincronizar_personalizacion_vehiculo_json(peer_id, json_str)

func _aplicar_personalizacion_vehiculo_deferred(peer_id: int, pdata: Dictionary) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_aplicar_personalizacion_vehiculo_en_nodo(peer_id, pdata)

func _aplicar_personalizacion_vehiculo_en_nodo(peer_id: int, pdata: Dictionary) -> void:
	var veh := _buscar_entidad("Vehiculo_" + str(peer_id))
	if not veh or pdata.is_empty():
		return
	var comp := veh.find_child("CustomizerComponent", true, false) as CustomizerComponent
	if not comp:
		comp = CustomizerComponent.new()
		comp.name = "CustomizerComponent"
		veh.add_child(comp)
		comp.detectar_materiales_personalizables()
		comp.detectar_meshes_personalizables()
	if comp.has_method("aplicar_personalizacion_dict") and (pdata.has("colores_slots") or pdata.has("meshes_colores") or pdata.has("bomper_delantero") or pdata.has("plate_text")):
		comp.aplicar_personalizacion_dict(pdata)
	else:
		if comp.materiales_detectados.is_empty():
			comp.detectar_materiales_personalizables()
		comp.aplicar_pintura(Color.html(str(pdata.get("color_hex", "ffffff"))), float(pdata.get("metallic", 0.3)), float(pdata.get("roughness", 0.35)), 0.5)
		comp.aplicar_neon(bool(pdata.get("neon_on", false)), Color.html(str(pdata.get("neon_hex", "0066ff"))), float(pdata.get("neon_intensity", 1.2)))

@rpc("any_peer", "call_local", "reliable")
func sincronizar_personalizacion_vehiculo_json(peer_id: int, personalizacion_json: String) -> void:
	if personalizacion_json.strip_edges() == "":
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var rem := multiplayer.get_remote_sender_id()
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true and rem > 0:
			for p in obtener_peers_listos(rem):
				sincronizar_personalizacion_vehiculo_json.rpc_id(p, peer_id, personalizacion_json)
	var parsed = _deserializar_json_comprimido(personalizacion_json)
	if not (parsed is Dictionary) or parsed.is_empty():
		return
	_personalizacion_vehiculos[peer_id] = parsed
	_aplicar_personalizacion_vehiculo_deferred(peer_id, parsed)

@rpc("any_peer", "call_local", "reliable")
func sincronizar_personalizacion_vehiculo(peer_id: int, color_hex: String, metallic: float, roughness: float, neon_on: bool, neon_hex: String, neon_intensity: float) -> void:
	var pdata := {
		"color_hex": color_hex,
		"metallic": metallic,
		"roughness": roughness,
		"neon_on": neon_on,
		"neon_hex": neon_hex,
		"neon_intensity": neon_intensity
	}
	_personalizacion_vehiculos[peer_id] = pdata
	_aplicar_personalizacion_vehiculo_en_nodo(peer_id, pdata)

@rpc("any_peer", "call_local", "reliable")
func sincronizar_apariencia_jugador_json(peer_id: int, apariencia_json: String) -> void:
	if apariencia_json.strip_edges() == "":
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var rem := multiplayer.get_remote_sender_id()
		var net := get_node_or_null("/root/Network")
		if net and net.get("is_dedicated_vps") == true and rem > 0:
			for p in obtener_peers_listos(rem):
				sincronizar_apariencia_jugador_json.rpc_id(p, peer_id, apariencia_json)
	var parsed = _deserializar_json_comprimido(apariencia_json)
	if not (parsed is Dictionary) or parsed.is_empty():
		return
	_apariencias_jugadores[peer_id] = parsed
	var player := _buscar_entidad("Jugador_" + str(peer_id))
	if not player:
		return
	if player.has_method("aplicar_apariencia_remota"):
		player.call("aplicar_apariencia_remota", parsed)
	else:
		var selector := player.find_child("Modelo", true, false)
		if selector and selector.has_method("aplicar_apariencia"):
			selector.call("aplicar_apariencia", parsed)

@rpc("any_peer", "call_local", "reliable")
func solicitar_spawn_trailer(peer_id: int, ruta_trailer: String = "", usar_pos_custom: bool = false, pos_custom: Vector3 = Vector3.ZERO, rot_custom: Vector3 = Vector3.ZERO) -> void:
	if not multiplayer.is_server():
		return
	var remitente := multiplayer.get_remote_sender_id()
	var id_real := remitente if remitente > 0 else peer_id
	var ruta := ruta_trailer
	if ruta.is_empty() or not ResourceLoader.exists(ruta):
		ruta = TrailerFactory.RUTA_CHASIS_DEFECTO
	var pos: Vector3 = pos_custom
	var rot: Vector3 = rot_custom
	if not usar_pos_custom:
		var veh := _buscar_entidad("Vehiculo_" + str(id_real)) as Node3D
		if not veh:
			return
		var atras := veh.global_transform.basis.z.normalized()
		pos = veh.global_position + atras * 9.5 + Vector3(0.0, 0.35, 0.0)
		rot = Vector3(0.0, veh.rotation.y, 0.0)
	spawn_trailer_red(id_real, ruta, pos, rot, "", usar_pos_custom)
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		spawn_trailer_red.rpc_id(p, id_real, ruta, pos, rot, "", usar_pos_custom)

@rpc("authority", "call_local", "reliable")
func spawn_trailer_red(peer_id: int, ruta_trailer: String, pos: Vector3, rot: Vector3, carga_id: String = "", bloquear_enganche: bool = false) -> void:
	var node_name := "Trailer_" + str(peer_id)
	var previo := _buscar_entidad(node_name)
	if previo:
		previo.queue_free()
	var ruta := ruta_trailer if (ruta_trailer != "" and ResourceLoader.exists(ruta_trailer)) else TrailerFactory.RUTA_CHASIS_DEFECTO
	var trailer := TrailerFactory.crear_trailer(ruta, "rin_t2_cromo", pos, rot)
	if not trailer and ruta != TrailerFactory.RUTA_CHASIS_DEFECTO:
		trailer = TrailerFactory.crear_trailer(TrailerFactory.RUTA_CHASIS_DEFECTO, "rin_t2_cromo", pos, rot)
	if not trailer:
		return
	trailer.name = node_name
	trailer.set_multiplayer_authority(peer_id)
	trailer.position = pos
	trailer.rotation = rot
	if bloquear_enganche:
		trailer.set_meta("no_auto_reconectar", true)
	if trailer is RigidBody3D and peer_id != multiplayer.get_unique_id():
		var rb_tr := trailer as RigidBody3D
		rb_tr.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		rb_tr.freeze = true
	_trailers_activos[peer_id] = {"ruta": ruta, "pos": pos, "rot": rot, "carga_id": carga_id}
	var net_tr := get_node_or_null("/root/Network")
	if not (net_tr and net_tr.get("is_dedicated_vps") == true):
		_add_synchronizer(trailer, peer_id, {
			".:global_position": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:global_rotation": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:linear_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:angular_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS
		})
	var parent_target: Node = _contenedor_vehiculos if is_instance_valid(_contenedor_vehiculos) else get_parent()
	parent_target.add_child(trailer, true)
	trailer.global_position = pos
	trailer.global_rotation = rot
	if bloquear_enganche and peer_id == multiplayer.get_unique_id():
		var bloqueo_hasta: float = (Time.get_ticks_msec() / 1000.0) + 1.5
		var eng_tr := trailer.find_child("Enganche", true, false)
		if eng_tr and "_tiempo_desenganche_bloqueo" in eng_tr:
			eng_tr.set("_tiempo_desenganche_bloqueo", bloqueo_hasta)
		var veh_loc := _buscar_entidad("Vehiculo_" + str(peer_id))
		if is_instance_valid(veh_loc):
			var eng_cam := veh_loc.find_child("Enganche", true, false)
			if eng_cam and "_tiempo_desenganche_bloqueo" in eng_cam:
				eng_cam.set("_tiempo_desenganche_bloqueo", bloqueo_hasta)
	if carga_id != "" and trailer is RigidBody3D:
		ZonaCargaInteractiva.aplicar_carga_visual_en_trailer(trailer as RigidBody3D, carga_id)
	_actualizar_visibilidad_sincronizadores()

func notificar_carga_trailer_local(id_carga: String) -> void:
	if not is_inside_tree() or not multiplayer or not multiplayer.has_multiplayer_peer():
		return
	var mi_id := multiplayer.get_unique_id()
	if multiplayer.is_server():
		sincronizar_carga_trailer_red(mi_id, id_carga)
		for p in obtener_peers_listos(mi_id):
			sincronizar_carga_trailer_red.rpc_id(p, mi_id, id_carga)
	else:
		sincronizar_carga_trailer_red.rpc_id(1, mi_id, id_carga)

@rpc("any_peer", "call_local", "reliable")
func sincronizar_carga_trailer_red(peer_id: int, id_carga: String) -> void:
	var id_real := peer_id
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var rem := multiplayer.get_remote_sender_id()
		if rem > 0:
			id_real = rem
		if _trailers_activos.has(id_real):
			(_trailers_activos[id_real] as Dictionary)["carga_id"] = id_carga
		for p in obtener_peers_listos(id_real):
			sincronizar_carga_trailer_red.rpc_id(p, id_real, id_carga)
	var tr := _buscar_entidad("Trailer_" + str(id_real))
	if is_instance_valid(tr) and tr is RigidBody3D:
		ZonaCargaInteractiva.aplicar_carga_visual_en_trailer(tr as RigidBody3D, id_carga)

func registrar_y_sincronizar_vehiculo_trabajo_local(vehiculo: RigidBody3D, ruta_escena: String, pos: Vector3, rot: Vector3) -> void:
	if not is_instance_valid(vehiculo) or not multiplayer or not multiplayer.has_multiplayer_peer():
		return
	var mi_id := multiplayer.get_unique_id()
	var node_name := "VehiculoTrabajo_" + str(mi_id)
	var previo := _buscar_entidad(node_name)
	if previo and previo != vehiculo:
		previo.queue_free()
	vehiculo.name = node_name
	vehiculo.set_multiplayer_authority(mi_id)
	var parent_target: Node = _contenedor_vehiculos if is_instance_valid(_contenedor_vehiculos) else get_parent()
	if vehiculo.get_parent() != parent_target:
		if vehiculo.get_parent():
			vehiculo.get_parent().remove_child(vehiculo)
		parent_target.add_child(vehiculo, true)
	vehiculo.global_position = pos
	vehiculo.global_rotation = rot
	var net_vt := get_node_or_null("/root/Network")
	if not (net_vt and net_vt.get("is_dedicated_vps") == true):
		_add_synchronizer(vehiculo, mi_id, {
			".:global_position": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:global_rotation": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:linear_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:angular_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
			".:activo": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE
		})
	_vehiculos_trabajo_activos[mi_id] = {"ruta": ruta_escena, "pos": pos, "rot": rot}
	if multiplayer.is_server():
		for p in obtener_peers_listos(mi_id):
			spawn_vehiculo_trabajo_red.rpc_id(p, mi_id, ruta_escena, pos, rot)
	else:
		solicitar_spawn_vehiculo_trabajo.rpc_id(1, mi_id, ruta_escena, pos, rot)
	_actualizar_visibilidad_sincronizadores()

@rpc("any_peer", "call_local", "reliable")
func solicitar_spawn_vehiculo_trabajo(peer_id: int, ruta_escena: String, pos: Vector3, rot: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var rem := multiplayer.get_remote_sender_id()
	var id_real := rem if rem > 0 else peer_id
	if ruta_escena.is_empty() or not ResourceLoader.exists(ruta_escena):
		return
	_vehiculos_trabajo_activos[id_real] = {"ruta": ruta_escena, "pos": pos, "rot": rot}
	spawn_vehiculo_trabajo_red(id_real, ruta_escena, pos, rot)
	for p in obtener_peers_listos(id_real):
		spawn_vehiculo_trabajo_red.rpc_id(p, id_real, ruta_escena, pos, rot)

@rpc("authority", "call_local", "reliable")
func spawn_vehiculo_trabajo_red(peer_id: int, ruta_escena: String, pos: Vector3, rot: Vector3) -> void:
	var node_name := "VehiculoTrabajo_" + str(peer_id)
	var previo := _buscar_entidad(node_name)
	if is_instance_valid(previo):
		if peer_id == multiplayer.get_unique_id():
			return
		previo.queue_free()
	if ruta_escena.is_empty() or not ResourceLoader.exists(ruta_escena):
		return
	var scene := load(ruta_escena) as PackedScene
	if not scene:
		return
	var veh := scene.instantiate() as Node3D
	if not veh:
		return
	veh.name = node_name
	veh.set_multiplayer_authority(peer_id)
	veh.position = pos
	veh.rotation = rot
	veh.set_meta("es_alquiler_mensajero", true)
	if veh is RigidBody3D and peer_id != multiplayer.get_unique_id():
		var rb_vt := veh as RigidBody3D
		rb_vt.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		rb_vt.freeze = true
		var cam_v := veh.find_child("Camera3D", true, false) as Camera3D
		if cam_v:
			cam_v.current = false
	_vehiculos_trabajo_activos[peer_id] = {"ruta": ruta_escena, "pos": pos, "rot": rot}
	_add_synchronizer(veh, peer_id, {
		".:global_position": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
		".:global_rotation": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
		".:linear_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
		".:angular_velocity": SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
		".:activo": SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE
	})
	var parent_target: Node = _contenedor_vehiculos if is_instance_valid(_contenedor_vehiculos) else get_parent()
	parent_target.add_child(veh, true)
	veh.add_to_group("vehiculo")
	veh.global_position = pos
	veh.global_rotation = rot
	_actualizar_visibilidad_sincronizadores()

@rpc("any_peer", "call_local", "reliable")
func solicitar_despawn_vehiculo_trabajo(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var rem := multiplayer.get_remote_sender_id()
	var id_real := rem if rem > 0 else peer_id
	despawn_vehiculo_trabajo_red(id_real)
	for p in obtener_peers_listos(multiplayer.get_unique_id()):
		despawn_vehiculo_trabajo_red.rpc_id(p, id_real)

@rpc("authority", "call_local", "reliable")
func despawn_vehiculo_trabajo_red(peer_id: int) -> void:
	var vt := _buscar_entidad("VehiculoTrabajo_" + str(peer_id))
	if is_instance_valid(vt):
		vt.queue_free()
	_vehiculos_trabajo_activos.erase(peer_id)

func _add_synchronizer(node: Node, authority: int, properties: Dictionary) -> void:
	var sync = MultiplayerSynchronizer.new()
	sync.name = "Sync"
	sync.set_multiplayer_authority(authority)
	sync.public_visibility = false
	sync.replication_interval = 0.05 # 20 Hz fluido sin saturar CPU ni canal WebRTC
	sync.delta_interval = 0.10
	var replication_config = SceneReplicationConfig.new()
	for prop in properties.keys():
		var mode = properties[prop]
		replication_config.add_property(prop)
		replication_config.property_set_replication_mode(prop, mode)
		replication_config.property_set_spawn(prop, true)
	sync.replication_config = replication_config
	node.add_child(sync)
	_aplicar_visibilidad_a_sync(sync)

func _aplicar_visibilidad_a_sync(sync_node: MultiplayerSynchronizer) -> void:
	if not is_instance_valid(sync_node) or not multiplayer or not multiplayer.has_multiplayer_peer():
		return
	var es_srv := multiplayer.is_server()
	for p in multiplayer.get_peers():
		var pid: int = int(p)
		var visible_para_peer := _peers_spawneados.has(pid) or (not es_srv and pid == 1)
		sync_node.set_visibility_for(pid, visible_para_peer)
	sync_node.update_visibility()

func _actualizar_visibilidad_sincronizadores() -> void:
	for cont in [_contenedor_jugadores, _contenedor_vehiculos, get_parent()]:
		if not is_instance_valid(cont):
			continue
		for child in cont.get_children():
			var sync_node = child.get_node_or_null("Sync")
			if sync_node and sync_node is MultiplayerSynchronizer:
				_aplicar_visibilidad_a_sync(sync_node)

func _agregar_etiqueta_nombre_3d(target: Node3D, texto: String, offset: Vector3, verificado_db: bool = false) -> void:
	var lbl := target.get_node_or_null("NombreJugador3D") as Label3D
	if not lbl:
		lbl = Label3D.new()
		lbl.name = "NombreJugador3D"
		lbl.position = offset
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.pixel_size = 0.0045
		lbl.font_size = 32
		lbl.outline_size = 10
		lbl.outline_modulate = Color(0.05, 0.05, 0.08, 0.95)
		if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
			lbl.font = load("res://recursos/fonts/Moderniz.otf")
		target.add_child(lbl)
	lbl.text = texto.to_upper()
	lbl.modulate = Color(0.95, 0.78, 0.30, 0.98) if verificado_db else Color(1.0, 0.85, 0.15, 0.95)

func _on_lista_jugadores_red_actualizada(_nombres: Dictionary) -> void:
	_actualizar_etiquetas_nombres_en_mundo()

func _actualizar_etiquetas_nombres_en_mundo() -> void:
	if is_instance_valid(_contenedor_jugadores):
		for child in _contenedor_jugadores.get_children():
			if child.name.begins_with("Jugador_") and child is Node3D:
				var pid := int(child.name.trim_prefix("Jugador_"))
				var nom_j := _obtener_nombre_jugador(pid)
				var verif: bool = bool(_nombres_verificados_db.get(pid, false))
				_agregar_etiqueta_nombre_3d(child as Node3D, nom_j, Vector3(0, 2.15, 0), verif)
	if is_instance_valid(_contenedor_vehiculos):
		for child in _contenedor_vehiculos.get_children():
			if child.name.begins_with("Vehiculo_") and child is Node3D:
				var pid := int(child.name.trim_prefix("Vehiculo_"))
				var lbl := child.get_node_or_null("NombreJugador3D") as Label3D
				if lbl:
					lbl.text = "🚛 " + _obtener_nombre_jugador(pid).to_upper()

func _obtener_nombre_jugador(peer_id: int) -> String:
	var net = get_node_or_null("/root/Network")
	if _nombres_verificados_db.get(peer_id, false) == true and net and "nombres_jugadores" in net and net.nombres_jugadores.has(peer_id):
		var nom_verif := String(net.nombres_jugadores[peer_id]).strip_edges()
		if not nom_verif.is_empty():
			return nom_verif
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer() and peer_id == multiplayer.get_unique_id():
		var datos = get_node_or_null("/root/DatosUsuario")
		if datos and "nombre_usuario" in datos and String(datos.nombre_usuario).strip_edges() != "":
			return String(datos.nombre_usuario).strip_edges()
	if net and "nombres_jugadores" in net and net.nombres_jugadores.has(peer_id):
		var nom_net := String(net.nombres_jugadores[peer_id]).strip_edges()
		if nom_net != "" and not nom_net.begins_with("JUGADOR "):
			return nom_net
	var pm = get_node_or_null("/root/PlayersManager")
	if pm and pm.has_method("obtener_nombre"):
		var nom_pm := String(pm.obtener_nombre(peer_id)).strip_edges()
		if nom_pm != "" and not nom_pm.begins_with("CONDUCTOR #"):
			return nom_pm
	return "Jugador"

# ─────────────────────────────────────────────────────────────────────────────
# HUD DE ESTADO MULTIJUGADOR Y NOTIFICACIONES EN PANTALLA
# ─────────────────────────────────────────────────────────────────────────────

func _crear_hud_multijugador(raiz: Node) -> void:
	_hud_mp_canvas = CanvasLayer.new()
	_hud_mp_canvas.name = "HUDMultijugador"
	_hud_mp_canvas.layer = 95

	var panel = PanelContainer.new()
	panel.name = "BadgeSala"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -170.0
	panel.offset_right = 170.0
	panel.offset_top = 18.0
	panel.offset_bottom = 60.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.12, 0.78)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.15, 0.75, 0.45, 0.85)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)

	_lbl_estado_sala = Label.new()
	_lbl_estado_sala.add_theme_font_size_override("font_size", 15)
	_lbl_estado_sala.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_lbl_estado_sala.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
	panel.add_child(_lbl_estado_sala)
	_hud_mp_canvas.add_child(panel)

	# CRÍTICO: add_child.call_deferred para evitar 'Parent node is busy setting up children'
	raiz.add_child.call_deferred(_hud_mp_canvas)

func _mostrar_panel_espera_mp(texto: String) -> void:
	if not is_instance_valid(_hud_mp_canvas):
		return
	if is_instance_valid(_panel_espera_mp):
		if is_instance_valid(_lbl_espera_mp):
			_lbl_espera_mp.text = texto
		_panel_espera_mp.visible = true
		return
	var p := PanelContainer.new()
	p.name = "PanelEsperaSpawnMP"
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -290.0
	p.offset_right = 290.0
	p.offset_top = -95.0
	p.offset_bottom = 95.0
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.90)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.85)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)

	var lbl := Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		lbl.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
	vb.add_child(lbl)
	_lbl_espera_mp = lbl

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)

	var btn_retry := Button.new()
	btn_retry.text = "Reintentar"
	btn_retry.custom_minimum_size = Vector2(180, 46)
	btn_retry.add_theme_font_size_override("font_size", 18)
	var sb_r := StyleBoxFlat.new()
	sb_r.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_r.set_corner_radius_all(10)
	btn_retry.add_theme_stylebox_override("normal", sb_r)
	btn_retry.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08))
	btn_retry.pressed.connect(func() -> void:
		_intentos_handshake = 0
		if is_instance_valid(_lbl_espera_mp):
			_lbl_espera_mp.text = "Reintentando conexión de spawn con el servidor..."
		_enviar_peer_listo()
		if is_instance_valid(_timer_handshake_cliente):
			_timer_handshake_cliente.start()
	)
	hb.add_child(btn_retry)

	var btn_salir := Button.new()
	btn_salir.text = "Volver al Lobby"
	btn_salir.custom_minimum_size = Vector2(200, 46)
	btn_salir.add_theme_font_size_override("font_size", 18)
	var sb_s := StyleBoxFlat.new()
	sb_s.bg_color = Color(0.78, 0.28, 0.26, 0.95)
	sb_s.set_corner_radius_all(10)
	btn_salir.add_theme_stylebox_override("normal", sb_s)
	btn_salir.add_theme_color_override("font_color", Color.WHITE)
	btn_salir.pressed.connect(func() -> void:
		var net := get_node_or_null("/root/Network")
		if net and net.has_method("cerrar_conexion"):
			net.cerrar_conexion()
		Engine.set_meta("nt_mp_modo_activo", false)
		var ruta_lobby := "res://interfaz/pantallas/multijugador/LobbyMultijugadorModerno.tscn"
		if ResourceLoader.exists(ruta_lobby):
			get_tree().change_scene_to_file(ruta_lobby)
	)
	hb.add_child(btn_salir)

	_hud_mp_canvas.add_child(p)
	_panel_espera_mp = p

func _ocultar_panel_espera_mp() -> void:
	if is_instance_valid(_panel_espera_mp):
		_panel_espera_mp.queue_free()
		_panel_espera_mp = null
		_lbl_espera_mp = null

func _actualizar_hud_multijugador() -> void:
	if not is_instance_valid(_lbl_estado_sala) or not is_inside_tree() or not multiplayer:
		return
	var net = get_node_or_null("/root/Network")
	var rol = "HOST" if (multiplayer.has_multiplayer_peer() and multiplayer.is_server()) else "CLIENTE"
	if net and net.get("is_dedicated_vps") == true:
		rol = "VPS 24/7"
	var conectados = 1 + multiplayer.get_peers().size() if multiplayer.has_multiplayer_peer() else 1
	if net and net.get("is_dedicated_vps") == true and "nombres_jugadores" in net and net.nombres_jugadores is Dictionary and not net.nombres_jugadores.is_empty():
		conectados = net.nombres_jugadores.size()
	conectados = clampi(conectados, 1, MAX_JUGADORES)
	var room_code = str(net.current_room_code) if net and "current_room_code" in net and str(net.current_room_code) != "" else ""
	if room_code != "":
		_lbl_estado_sala.text = "● %s • SALA %s | JUGADORES: %d/%d" % [rol, room_code, conectados, MAX_JUGADORES]
	else:
		var ip_str = net.get_ip_address() if net and net.has_method("get_ip_address") else "127.0.0.1"
		var port_str = str(net.current_port) if net and "current_port" in net else "10567"
		_lbl_estado_sala.text = "● %s (%s:%s) | JUGADORES: %d/%d" % [rol, ip_str, port_str, conectados, MAX_JUGADORES]

@rpc("any_peer", "call_local", "reliable")
func notificar_conexion_jugador(peer_id: int, nombre: String = "") -> void:
	var p_name = nombre if nombre != "" else _obtener_nombre_jugador(peer_id)
	var net = get_node_or_null("/root/Network")
	var conectados := 1 + multiplayer.get_peers().size()
	if net and net.get("is_dedicated_vps") == true and "nombres_jugadores" in net and net.nombres_jugadores is Dictionary and not net.nombres_jugadores.is_empty():
		conectados = net.nombres_jugadores.size()
	_mostrar_notificacion(p_name.to_upper() + " SE HA UNIDO A LA RUTA (%d/%d)" % [clampi(conectados, 1, MAX_JUGADORES), MAX_JUGADORES])
	_actualizar_hud_multijugador()

func _mostrar_notificacion(texto: String) -> void:
	var canvas = CanvasLayer.new()
	canvas.layer = 100

	var label = Label.new()
	label.text = texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		label.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.0))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.12, 0.88)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.008, 0.43, 0.8, 0.85)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	var panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(label)
	canvas.add_child(panel)
	if get_parent():
		get_parent().add_child.call_deferred(canvas)

	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_top = 72.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH

	var tw = create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(panel, "modulate:a", 0.0, 0.8)
	tw.finished.connect(func(): canvas.queue_free())


# ─────────────────────────────────────────────────────────────────────────────
# CHAT DE SALA + BURBUJA DE TEXTO 3D SOBRE EL JUGADOR / VEHÍCULO
# ─────────────────────────────────────────────────────────────────────────────

func difundir_chat_sala(msg: Dictionary) -> void:
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		recibir_chat_sala_rpc.rpc(msg)
	else:
		var p_id := int(msg.get("from_peer_id", 0))
		mostrar_burbuja_chat_3d(p_id, str(msg.get("from_name", "Jugador")), str(msg.get("text", "")))
		var cm := get_node_or_null("/root/ChatManager")
		if cm and cm.has_method("recibir_mensaje_sala_rpc"):
			cm.recibir_mensaje_sala_rpc(msg)


@rpc("any_peer", "call_local", "reliable")
func recibir_chat_sala_rpc(msg: Dictionary) -> void:
	if not (msg is Dictionary):
		return
	var peer_id := int(msg.get("from_peer_id", 0))
	var autor := str(msg.get("from_name", _obtener_nombre_jugador(peer_id)))
	var texto := str(msg.get("text", "")).strip_edges()
	if texto.is_empty():
		return
	if peer_id > 0:
		mostrar_burbuja_chat_3d(peer_id, autor, texto)
	var cm := get_node_or_null("/root/ChatManager")
	if cm and cm.has_method("recibir_mensaje_sala_rpc"):
		cm.recibir_mensaje_sala_rpc(msg)


func mostrar_burbuja_chat_3d(peer_id: int, autor: String, texto: String) -> void:
	if peer_id <= 0:
		return
	var limpio := texto.strip_edges()
	if limpio.is_empty():
		return
	if limpio.length() > 90:
		limpio = limpio.substr(0, 87) + "..."

	var player := _buscar_entidad("Jugador_" + str(peer_id))
	var vehicle := _buscar_entidad("Vehiculo_" + str(peer_id))
	var conduciendo := false
	if is_instance_valid(player):
		var c_val = player.get("_conduciendo")
		if c_val is bool and c_val:
			conduciendo = true
		elif not player.visible:
			conduciendo = true

	var target: Node3D = null
	var otro: Node3D = null
	var offset := Vector3(0, 2.75, 0)
	if conduciendo and is_instance_valid(vehicle):
		target = vehicle
		otro = player
		offset = Vector3(0, 4.95, 0)
	elif is_instance_valid(player):
		target = player
		otro = vehicle
		offset = Vector3(0, 2.75, 0)
	elif is_instance_valid(vehicle):
		target = vehicle
		offset = Vector3(0, 4.95, 0)
	else:
		return

	if is_instance_valid(otro):
		var vieja_otra := otro.get_node_or_null("BurbujaChat3D")
		if is_instance_valid(vieja_otra):
			vieja_otra.queue_free()

	var lbl := target.get_node_or_null("BurbujaChat3D") as Label3D
	if not is_instance_valid(lbl):
		lbl = Label3D.new()
		lbl.name = "BurbujaChat3D"
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.pixel_size = 0.0042
		lbl.font_size = 28
		lbl.outline_size = 9
		lbl.outline_modulate = Color(0.04, 0.05, 0.07, 0.96)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.width = 420.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
			lbl.font = load("res://recursos/fonts/Moderniz.otf")
		target.add_child(lbl)

	lbl.position = offset
	var nombre_corto := autor.strip_edges()
	if nombre_corto.is_empty():
		nombre_corto = _obtener_nombre_jugador(peer_id)
	lbl.text = "%s:\n%s" % [nombre_corto.to_upper(), limpio]
	lbl.modulate = Color(1.0, 0.96, 0.85, 0.0)

	if lbl.has_meta("chat_tween"):
		var old_tw = lbl.get_meta("chat_tween")
		if old_tw is Tween and old_tw.is_valid():
			old_tw.kill()

	var tw := create_tween()
	lbl.set_meta("chat_tween", tw)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(6.0)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.finished.connect(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
