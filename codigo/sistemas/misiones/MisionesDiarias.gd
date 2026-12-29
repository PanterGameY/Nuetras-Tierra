extends Node

# ==============================================================================
# MisionesDiarias.gd — Generador Automático y Tracker de Misiones Diarias
# Genera 10 misiones diarias por jugador cada día y rastrea progreso en tiempo
# real (anuncios, entregas, kilómetros, minutos jugados, convoy y mapas).
# ==============================================================================

signal misiones_actualizadas
signal mision_completada(mision: Dictionary)
signal bono_diario_disponible

const SAVE_PATH := "user://misiones_diarias.cfg"
const CANTIDAD_DIARIAS := 10
const BONO_MAESTRO_MONEDAS := 500000
const BONO_MAESTRO_ESMERALDAS := 5
const BONO_MAESTRO_XP := 2000

const POOL_PLANTILLAS: Array[Dictionary] = [
	{
		"id": "diaria_tiempo_10",
		"tipo": "minutos",
		"titulo": "Calentando Motores",
		"desc": "Permanece jugando durante 10 minutos hoy en cualquier modo.",
		"meta": 10.0,
		"unidad": "MIN",
		"pago_dinero": 25000,
		"pago_xp": 150,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_tiempo_30",
		"tipo": "minutos",
		"titulo": "Turno Completo",
		"desc": "Acumula 30 minutos dentro del juego en el día de hoy.",
		"meta": 30.0,
		"unidad": "MIN",
		"pago_dinero": 80000,
		"pago_xp": 450,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_tiempo_60",
		"tipo": "minutos",
		"titulo": "Maratón del Volante",
		"desc": "Juega durante 1 hora (60 minutos) hoy para demostrar tu resistencia.",
		"meta": 60.0,
		"unidad": "MIN",
		"pago_dinero": 220000,
		"pago_xp": 1000,
		"pago_esmeraldas": 1
	},
	{
		"id": "diaria_anuncios_3",
		"tipo": "anuncios",
		"titulo": "Patrocinio Express",
		"desc": "Mira 3 anuncios recompensados hoy en cualquier pantalla del juego.",
		"meta": 3.0,
		"unidad": "ANUNCIOS",
		"pago_dinero": 35000,
		"pago_xp": 250,
		"pago_esmeraldas": 1
	},
	{
		"id": "diaria_anuncios_5",
		"tipo": "anuncios",
		"titulo": "Apoyo al Transporte",
		"desc": "Mira 5 anuncios recompensados hoy y recibe un bono extra.",
		"meta": 5.0,
		"unidad": "ANUNCIOS",
		"pago_dinero": 75000,
		"pago_xp": 500,
		"pago_esmeraldas": 2
	},
	{
		"id": "diaria_entregas_20",
		"tipo": "entregas",
		"titulo": "Ruta de Encomiendas",
		"desc": "Completa 20 entregas de mensajería en la ciudad o carretera.",
		"meta": 20.0,
		"unidad": "ENTREGAS",
		"pago_dinero": 130000,
		"pago_xp": 450,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_entregas_50",
		"tipo": "entregas",
		"titulo": "Mensajero Incansable",
		"desc": "Haz 50 entregas de mensajería exitosas durante el día de hoy.",
		"meta": 50.0,
		"unidad": "ENTREGAS",
		"pago_dinero": 380000,
		"pago_xp": 1400,
		"pago_esmeraldas": 2
	},
	{
		"id": "diaria_km_25",
		"tipo": "kilometros",
		"titulo": "Paseo por la Sabana",
		"desc": "Conduce 25 km por las vías en tu vehículo favorito.",
		"meta": 25.0,
		"unidad": "KM",
		"pago_dinero": 45000,
		"pago_xp": 220,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_km_100",
		"tipo": "kilometros",
		"titulo": "Viajero Nacional",
		"desc": "Recorre 100 km al volante en rutas urbanas o de montaña.",
		"meta": 100.0,
		"unidad": "KM",
		"pago_dinero": 190000,
		"pago_xp": 700,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_km_300",
		"tipo": "kilometros",
		"titulo": "Rey de la Carretera",
		"desc": "Conduce 300 km en un solo día y reclama el premio mayor de ruta.",
		"meta": 300.0,
		"unidad": "KM",
		"pago_dinero": 480000,
		"pago_xp": 1600,
		"pago_esmeraldas": 3
	},
	{
		"id": "diaria_multi_1",
		"tipo": "multijugador",
		"titulo": "Convoy con Amigos",
		"desc": "Únete o crea una sala y conduce en Multijugador Online.",
		"meta": 1.0,
		"unidad": "PARTIDA",
		"pago_dinero": 110000,
		"pago_xp": 400,
		"pago_esmeraldas": 0
	},
	{
		"id": "diaria_mapa_1",
		"tipo": "mapa_comunidad",
		"titulo": "Explorador de Rutas",
		"desc": "Juega un mapa de la comunidad desde el Centro de Mapas.",
		"meta": 1.0,
		"unidad": "MAPA",
		"pago_dinero": 85000,
		"pago_xp": 350,
		"pago_esmeraldas": 0
	}
]

var fecha_actual: String = ""
var misiones_hoy: Array[Dictionary] = []
var racha_dias: int = 0
var ultima_fecha_racha: String = ""
var bono_maestro_reclamado: bool = false

var _timer_tracker: Timer = null
var _segundos_acumulados: float = 0.0
var _pos_vehiculo_prev: Vector3 = Vector3.ZERO
var _tiene_pos_prev: bool = false
var _km_buffer: float = 0.0
var _toast_layer: CanvasLayer = null


func _ready() -> void:
	_cargar_estado()
	verificar_cambio_dia()
	_conectar_senales_globales()
	_iniciar_timer_tracker()


func _fecha_hoy() -> String:
	var du := get_node_or_null("/root/DatosUsuario")
	if du and du.has_method("fecha_hoy"):
		return str(du.fecha_hoy())
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.year), int(dt.month), int(dt.day)]


func verificar_cambio_dia() -> void:
	var hoy := _fecha_hoy()
	if fecha_actual == hoy and misiones_hoy.size() >= CANTIDAD_DIARIAS:
		return
	if fecha_actual != "" and fecha_actual != hoy:
		# Si ayer completó al menos una misión, mantener racha; si saltó días, reiniciar
		if _diferencia_dias(fecha_actual, hoy) > 1:
			racha_dias = 0
	fecha_actual = hoy
	bono_maestro_reclamado = false
	_generar_misiones_del_dia(hoy)
	_guardar_estado()
	misiones_actualizadas.emit()


func _diferencia_dias(f1: String, f2: String) -> int:
	var u1 := Time.get_unix_time_from_datetime_string(f1 + "T00:00:00")
	var u2 := Time.get_unix_time_from_datetime_string(f2 + "T00:00:00")
	if u1 <= 0 or u2 <= 0:
		return 1
	return int(round(float(u2 - u1) / 86400.0))


func _generar_misiones_del_dia(fecha: String) -> void:
	misiones_hoy.clear()
	var du := get_node_or_null("/root/DatosUsuario")
	var uid := str(du.id_usuario) if du and "id_usuario" in du else "local"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(fecha + "|" + uid)

	# Copiar y barajar manteniendo variedad: siempre tomamos 10 del pool
	var indices: Array[int] = []
	for i in range(POOL_PLANTILLAS.size()):
		indices.append(i)
	for i in range(indices.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := indices[i]
		indices[i] = indices[j]
		indices[j] = tmp

	var seleccionadas: Array[Dictionary] = []
	for i in range(mini(CANTIDAD_DIARIAS, indices.size())):
		var plantilla: Dictionary = POOL_PLANTILLAS[indices[i]].duplicate(true)
		plantilla["progreso"] = 0.0
		plantilla["completada"] = false
		plantilla["reclamada"] = false
		seleccionadas.append(plantilla)

	# Ordenar de menor a mayor meta relativa para sensación de progresión
	seleccionadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("pago_dinero", 0)) < int(b.get("pago_dinero", 0))
	)
	misiones_hoy = seleccionadas


func _conectar_senales_globales() -> void:
	var ga := get_node_or_null("/root/GestorAnuncios")
	if ga:
		if ga.has_signal("recompensa_obtenida") and not ga.recompensa_obtenida.is_connected(_on_anuncio_recompensado):
			ga.recompensa_obtenida.connect(_on_anuncio_recompensado)

	var net := get_node_or_null("/root/Network")
	if net and net.has_signal("partida_iniciada") and not net.partida_iniciada.is_connected(_on_partida_iniciada):
		net.partida_iniciada.connect(_on_partida_iniciada)


func _on_anuncio_recompensado(_cantidad: int, _tipo: String) -> void:
	registrar_evento("anuncios", 1.0)


func _on_partida_iniciada(_escena: String) -> void:
	registrar_evento("multijugador", 1.0)
	var ruta := str(Engine.get_meta("nt_editor_mapa_ruta", ""))
	if ruta.get_file().begins_with("com_"):
		registrar_evento("mapa_comunidad", 1.0)


func _iniciar_timer_tracker() -> void:
	_timer_tracker = Timer.new()
	_timer_tracker.wait_time = 5.0
	_timer_tracker.one_shot = false
	_timer_tracker.autostart = true
	_timer_tracker.timeout.connect(_on_tracker_tick)
	add_child(_timer_tracker)


func _on_tracker_tick() -> void:
	verificar_cambio_dia()
	# Contar tiempo activo dentro del juego
	_segundos_acumulados += 5.0
	if _segundos_acumulados >= 60.0:
		var mins := floorf(_segundos_acumulados / 60.0)
		_segundos_acumulados -= mins * 60.0
		registrar_evento("minutos", mins)

	# Medir distancia recorrida si hay vehículo/jugador en escena de juego
	var escena := get_tree().current_scene
	if not escena:
		_tiene_pos_prev = false
		return
	var nodo_mov: Node3D = _buscar_nodo_jugador_activo(escena)
	if nodo_mov:
		var pos := nodo_mov.global_position
		if _tiene_pos_prev:
			var dist_m := _pos_vehiculo_prev.distance_to(pos)
			# Filtrar teleports (> 250 m en 5 s) y ruido parado (< 1.5 m)
			if dist_m >= 1.5 and dist_m <= 250.0:
				_km_buffer += dist_m / 1000.0
				if _km_buffer >= 0.1:
					var km_sumar := _km_buffer
					_km_buffer = 0.0
					registrar_evento("kilometros", km_sumar)
		_pos_vehiculo_prev = pos
		_tiene_pos_prev = true
	else:
		_tiene_pos_prev = false


func _buscar_nodo_jugador_activo(raiz: Node) -> Node3D:
	var escena_path := raiz.scene_file_path
	if escena_path.contains("MainMenu") or escena_path.contains("Login") or escena_path.contains("Misiones") or escena_path.contains("Tienda") or escena_path.contains("Perfil") or escena_path.contains("Lobby"):
		return null
	var jugadores := get_tree().get_nodes_in_group("jugador")
	for j in jugadores:
		if j is Node3D and is_instance_valid(j):
			if j.has_method("is_multiplayer_authority") and j.is_multiplayer_authority():
				return j
			return j
	return null


func registrar_evento(tipo: String, cantidad: float = 1.0) -> void:
	if cantidad <= 0.0:
		return
	verificar_cambio_dia()
	var hubo_cambio := false
	for m in misiones_hoy:
		if str(m.get("tipo", "")) != tipo:
			continue
		if bool(m.get("completada", false)):
			continue
		var meta := float(m.get("meta", 1.0))
		var nuevo := minf(meta, float(m.get("progreso", 0.0)) + cantidad)
		m["progreso"] = nuevo
		hubo_cambio = true
		if nuevo >= meta:
			m["completada"] = true
			mision_completada.emit(m.duplicate(true))
			_mostrar_toast_completada(str(m.get("titulo", "Misión Diaria")))
			if todas_completadas():
				bono_diario_disponible.emit()

	if hubo_cambio:
		_guardar_estado()
		misiones_actualizadas.emit()


func reclamar_mision(id_mision: String) -> Dictionary:
	for m in misiones_hoy:
		if str(m.get("id", "")) == id_mision:
			if not bool(m.get("completada", false)) or bool(m.get("reclamada", false)):
				return {"exito": false}
			m["reclamada"] = true
			var dinero := int(m.get("pago_dinero", 0))
			var esm := int(m.get("pago_esmeraldas", 0))
			var xp := int(m.get("pago_xp", 0))
			_otorgar_recompensa(dinero, esm, xp)
			if ultima_fecha_racha != fecha_actual:
				racha_dias += 1
				ultima_fecha_racha = fecha_actual
			_guardar_estado()
			misiones_actualizadas.emit()
			return {"exito": true, "dinero": dinero, "esmeraldas": esm, "xp": xp}
	return {"exito": false}


func todas_completadas() -> bool:
	if misiones_hoy.is_empty():
		return false
	for m in misiones_hoy:
		if not bool(m.get("completada", false)):
			return false
	return true


func reclamar_bono_maestro() -> Dictionary:
	if not todas_completadas() or bono_maestro_reclamado:
		return {"exito": false}
	bono_maestro_reclamado = true
	var mult := 1.0 + minf(float(maxi(0, racha_dias - 1)) * 0.10, 1.0)
	var dinero := int(round(float(BONO_MAESTRO_MONEDAS) * mult))
	var esm := int(round(float(BONO_MAESTRO_ESMERALDAS) * mult))
	var xp := int(round(float(BONO_MAESTRO_XP) * mult))
	_otorgar_recompensa(dinero, esm, xp)
	_guardar_estado()
	misiones_actualizadas.emit()
	return {"exito": true, "dinero": dinero, "esmeraldas": esm, "xp": xp}


func _otorgar_recompensa(dinero: int, esmeraldas: int, xp: int) -> void:
	if is_inside_tree() and get_tree():
		var pago_ui := load("res://interfaz/sistema/PagoRecibidoOverlay.gd")
		if pago_ui:
			pago_ui.call("procesar_y_mostrar", get_tree(), {
				"categoria": "MISIONES DIARIAS",
				"titulo": "RECOMPENSA RECLAMADA",
				"subtitulo": "Objetivos diarios cumplidos",
				"concepto_banco": "Recompensa Misión Diaria",
				"dinero": float(dinero),
				"experiencia": xp,
				"esmeraldas": esmeraldas,
				"acreditar": true,
			})
			return
	var du := get_node_or_null("/root/DatosUsuario")
	if not du:
		return
	if dinero > 0 and "dinero" in du:
		du.dinero += float(dinero)
	if esmeraldas > 0 and "esmeraldas" in du:
		du.esmeraldas += esmeraldas
	if xp > 0 and du.has_method("agregar_experiencia"):
		du.agregar_experiencia(xp)
	if du.has_method("save_local"):
		du.save_local()


func segundos_hasta_reinicio() -> int:
	var dt := Time.get_datetime_dict_from_system()
	var transcurridos := int(dt.hour) * 3600 + int(dt.minute) * 60 + int(dt.second)
	return maxi(0, 86400 - transcurridos)


func _mostrar_toast_completada(titulo: String) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 120
	add_child(_toast_layer)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_top = 18
	panel.offset_left = 340
	panel.offset_right = -340
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	_toast_layer.add_child(panel)

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.text = "★ MISIÓN DIARIA COMPLETADA: %s (Reclama en Misiones)" % titulo.to_upper()
	lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.45))
	lbl.add_theme_font_size_override("font_size", 20)
	panel.add_child(lbl)

	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_toast_layer):
			_toast_layer.queue_free()
			_toast_layer = null
	)


func _guardar_estado() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("diarias", "fecha", fecha_actual)
	cfg.set_value("diarias", "racha_dias", racha_dias)
	cfg.set_value("diarias", "ultima_fecha_racha", ultima_fecha_racha)
	cfg.set_value("diarias", "bono_maestro_reclamado", bono_maestro_reclamado)
	cfg.set_value("diarias", "misiones", misiones_hoy)
	cfg.save(SAVE_PATH)


func _cargar_estado() -> void:
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(SAVE_PATH) or cfg.load(SAVE_PATH) != OK:
		return
	fecha_actual = str(cfg.get_value("diarias", "fecha", ""))
	racha_dias = int(cfg.get_value("diarias", "racha_dias", 0))
	ultima_fecha_racha = str(cfg.get_value("diarias", "ultima_fecha_racha", ""))
	bono_maestro_reclamado = bool(cfg.get_value("diarias", "bono_maestro_reclamado", false))
	var raw = cfg.get_value("diarias", "misiones", [])
	misiones_hoy.clear()
	if raw is Array:
		for item in raw:
			if item is Dictionary:
				misiones_hoy.append(item)
