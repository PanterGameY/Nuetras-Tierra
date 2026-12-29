extends Node

## AntiCheat — Orquestador central de seguridad de Nuestra Tierra Job Simulator.
## Combina proteccion de memoria/guardado (HMAC-SHA256 + boveda XOR),
## deteccion de VPN/AdBlock/DNS-privado para anuncios, anti-speedhack,
## verificacion de reloj contra servidor y control de movimiento/teletransporte.

signal infraccion_detectada(codigo: String, severidad: String, detalle: String)
signal vpn_o_adblock_detectado(vpn: bool, adblock: bool, mensaje: String)
signal integridad_comprometida(motivo: String)
signal estado_actualizado(nivel_sospecha: int, bloqueado: bool)

var integrity: AntiCheatIntegrity = null
var network_ads: AntiCheatNetworkAndAds = null
var time_physics: AntiCheatTimeAndPhysics = null

var nivel_sospecha: int = 0
var bloqueado_por_seguridad: bool = false
var infracciones: Array[Dictionary] = []

var _timer_memoria: float = 0.0
var _timer_tiempo: float = 0.0
var _timer_fisica: float = 0.0
var _timer_red: float = 0.0
var _en_pausa_transicion: bool = false


func _init() -> void:
	integrity = AntiCheatIntegrity.new()


func _ensure_integrity() -> AntiCheatIntegrity:
	if integrity == null:
		integrity = AntiCheatIntegrity.new()
	return integrity


func _ready() -> void:
	# Desactivar anticheat de cliente (sondeos VPN/anuncios, velocidad, memoria) en servidor dedicado headless
	if ("--server" in OS.get_cmdline_args()) or DisplayServer.get_name() == "headless":
		set_process(false)
		set_physics_process(false)
		print("[AntiCheat] Desactivado en modo servidor dedicado/headless.")
		return

	_ensure_integrity()
	network_ads = AntiCheatNetworkAndAds.new()
	network_ads.name = "AntiCheatNetworkAndAds"
	add_child(network_ads)

	time_physics = AntiCheatTimeAndPhysics.new()
	time_physics.name = "AntiCheatTimeAndPhysics"
	add_child(time_physics)

	network_ads.estado_red_actualizado.connect(_on_estado_red_actualizado)
	time_physics.anomalia_tiempo_detectada.connect(_on_anomalia_tiempo)
	time_physics.anomalia_movimiento_detectada.connect(_on_anomalia_movimiento)

	# Inspeccion inicial de entorno y red
	var env := integrity.inspeccionar_entorno()
	if env.get("root_o_hook", false):
		_registrar_infraccion(
			str(env.get("motivo", "entorno_comprometido")),
			"alta",
			"Entorno root o herramienta de hook detectada en el dispositivo.",
			AntiCheatConfig.PUNTOS_SOSPECHA_MEDIA
		)

	# Sincronizar boveda inicial si DatosUsuario ya cargo
	sincronizar_desde_datos_usuario()

	# Sondeo inicial de red/anuncios y hora del servidor en segundo plano
	call_deferred("_sondeo_inicial")


func _sondeo_inicial() -> void:
	network_ads.ejecutar_sondeo_red_y_anuncios()
	time_physics.sincronizar_hora_servidor()


func _process(delta: float) -> void:
	if _en_pausa_transicion:
		return

	_timer_memoria += delta
	if _timer_memoria >= AntiCheatConfig.INTERVALO_CHECK_MEMORIA_SEG:
		_timer_memoria = 0.0
		_verificar_memoria_usuario()

	_timer_tiempo += delta
	if _timer_tiempo >= AntiCheatConfig.INTERVALO_CHECK_TIEMPO_SEG:
		_timer_tiempo = 0.0
		time_physics.verificar_tiempo_y_speedhack()

	_timer_fisica += delta
	if _timer_fisica >= AntiCheatConfig.INTERVALO_CHECK_FISICA_SEG:
		_timer_fisica = 0.0
		time_physics.verificar_entidades_fisicas()

	_timer_red += delta
	if _timer_red >= AntiCheatConfig.INTERVALO_SONDEO_RED_SEG:
		_timer_red = 0.0
		network_ads.ejecutar_sondeo_red_y_anuncios()


# ── API Publica para el juego ─────────────────────────────────────────────────

## Sincroniza la boveda en memoria tras cargar DatosUsuario (local o nube).
func sincronizar_desde_datos_usuario() -> void:
	if not has_node("/root/DatosUsuario"):
		return
	var du := get_node("/root/DatosUsuario")
	_ensure_integrity().sincronizar_boveda(
		float(du.get("dinero")),
		int(du.get("esmeraldas")),
		int(du.get("experiencia")),
		int(du.get("nivel"))
	)


## Llamar cuando el juego realiza un cambio legitimo de economia/XP
## o inmediatamente despues de modificar dinero/esmeraldas/experiencia/nivel.
func autorizar_cambio_economia(_motivo: String = "juego") -> void:
	sincronizar_desde_datos_usuario()


## Verifica y firma el guardado local de DatosUsuario.
func firmar_datos_usuario(datos: Dictionary) -> bool:
	return _ensure_integrity().firmar_guardado_local(datos)


func verificar_datos_usuario_guardados(datos: Dictionary) -> Dictionary:
	var res := _ensure_integrity().verificar_guardado_local(datos)
	if not res.get("ok", true):
		_registrar_infraccion(
			str(res.get("motivo", "guardado_alterado")),
			"critica",
			"La firma HMAC-SHA256 del archivo de guardado local no coincide.",
			AntiCheatConfig.PUNTOS_SOSPECHA_ALTA
		)
		integridad_comprometida.emit(str(res.get("motivo", "guardado_alterado")))
	return res


## Autoriza un teletransporte legitimo (cambio de escena, spawn, taller, garaje).
func autorizar_teletransporte(duracion_seg: float = 2.5) -> void:
	time_physics.autorizar_teletransporte(duracion_seg)


func registrar_entidad_vigilada(nodo: Node3D) -> void:
	time_physics.registrar_entidad_vigilada(nodo)


func desregistrar_entidad_vigilada(nodo: Node3D) -> void:
	time_physics.desregistrar_entidad_vigilada(nodo)


## Comprueba si se pueden mostrar anuncios (sin VPN ni bloqueo DNS/AdBlock).
func verificar_anuncios_disponibles() -> Dictionary:
	return network_ads.puede_mostrar_anuncio()


## Valida que la recompensa del anuncio no sea un replay/bypass instantaneo.
func validar_recompensa_anuncio(es_simulado: bool = false) -> Dictionary:
	var res := network_ads.validar_recompensa_anuncio(es_simulado)
	if not res.get("ok", true):
		_registrar_infraccion(
			str(res.get("motivo", "recompensa_anuncio_invalida")),
			"alta",
			"Intento sospechoso de reclamar recompensa de anuncio: %s" % str(res.get("motivo", "")),
			AntiCheatConfig.PUNTOS_SOSPECHA_MEDIA
		)
	return res


func obtener_tiempo_unix_confiable() -> int:
	return time_physics.obtener_tiempo_unix_confiable()


func obtener_resumen_seguridad() -> Dictionary:
	return {
		"version": AntiCheatConfig.VERSION_ANTICHEAT,
		"nivel_sospecha": nivel_sospecha,
		"bloqueado": bloqueado_por_seguridad,
		"vpn_detectada": network_ads.vpn_detectada,
		"interfaz_vpn": network_ads.interfaz_vpn_nombre,
		"adblock_detectado": network_ads.bloqueador_anuncios_detectado,
		"root_o_hook": integrity.root_detectado,
		"total_infracciones": infracciones.size(),
	}


# ── Verificacion interna de memoria ───────────────────────────────────────────

func _verificar_memoria_usuario() -> void:
	if not has_node("/root/DatosUsuario"):
		return
	var du := get_node("/root/DatosUsuario")
	var res := integrity.verificar_boveda(
		float(du.get("dinero")),
		int(du.get("esmeraldas")),
		int(du.get("experiencia")),
		int(du.get("nivel"))
	)
	if not res.get("ok", true):
		var anomalia := str(res.get("anomalia", "tamper_memoria"))
		var detalle := "Modificacion no autorizada en memoria (%s): esperado=%s, actual=%s" % [
			anomalia, str(res.get("esperado", "")), str(res.get("actual", ""))
		]
		# Revertir valores en memoria desde la boveda ofuscada
		var boveda := integrity.obtener_valores_boveda()
		du.set("dinero", float(boveda.get("dinero", du.get("dinero"))))
		du.set("esmeraldas", int(boveda.get("esmeraldas", du.get("esmeraldas"))))
		du.set("experiencia", int(boveda.get("experiencia", du.get("experiencia"))))
		du.set("nivel", int(boveda.get("nivel", du.get("nivel"))))

		_registrar_infraccion(anomalia, "critica", detalle, AntiCheatConfig.PUNTOS_SOSPECHA_ALTA)
		integridad_comprometida.emit(anomalia)


# ── Manejadores de señales de submodulos ──────────────────────────────────────

func _on_estado_red_actualizado(vpn: bool, adblock: bool, detalle: String) -> void:
	if vpn or adblock:
		vpn_o_adblock_detectado.emit(vpn, adblock, detalle)
		_registrar_infraccion(
			"vpn_o_adblock" if not adblock else "adblock_dns_detectado",
			"media",
			detalle,
			AntiCheatConfig.PUNTOS_SOSPECHA_BAJA
		)


func _on_anomalia_tiempo(tipo: String, detalle: String) -> void:
	if tipo == "time_scale_tamper":
		Engine.time_scale = AntiCheatConfig.TIME_SCALE_ESPERADO
	_registrar_infraccion(tipo, "alta", detalle, AntiCheatConfig.PUNTOS_SOSPECHA_MEDIA)


func _on_anomalia_movimiento(nodo_nombre: String, velocidad_mps: float, distancia: float) -> void:
	var detalle := "Movimiento imposible en %s (vel=%.1f m/s, dist=%.1f m)" % [nodo_nombre, velocidad_mps, distancia]
	_registrar_infraccion("movimiento_imposible", "alta", detalle, AntiCheatConfig.PUNTOS_SOSPECHA_MEDIA)


func _registrar_infraccion(codigo: String, severidad: String, detalle: String, puntos: int) -> void:
	nivel_sospecha += puntos
	if nivel_sospecha >= AntiCheatConfig.PUNTOS_BLOQUEO_CRITICO:
		bloqueado_por_seguridad = true

	var evento := {
		"ts": int(Time.get_unix_time_from_system()),
		"codigo": codigo,
		"severidad": severidad,
		"detalle": detalle,
		"puntos": puntos,
		"nivel_sospecha": nivel_sospecha,
	}
	infracciones.append(evento)
	_guardar_log_evento(evento)
	push_warning("[AntiCheat][%s] %s — %s (sospecha=%d)" % [severidad.to_upper(), codigo, detalle, nivel_sospecha])

	infraccion_detectada.emit(codigo, severidad, detalle)
	estado_actualizado.emit(nivel_sospecha, bloqueado_por_seguridad)


func _guardar_log_evento(evento: Dictionary) -> void:
	var lineas: PackedStringArray = PackedStringArray()
	if FileAccess.file_exists(AntiCheatConfig.RUTA_LOG_EVENTOS):
		var f_read := FileAccess.open(AntiCheatConfig.RUTA_LOG_EVENTOS, FileAccess.READ)
		if f_read:
			var texto := f_read.get_as_text()
			if not texto.is_empty():
				lineas = texto.split("\n", false)

	lineas.append(JSON.stringify(evento))
	while lineas.size() > AntiCheatConfig.MAX_LINEAS_LOG:
		lineas.remove_at(0)

	var f_write := FileAccess.open(AntiCheatConfig.RUTA_LOG_EVENTOS, FileAccess.WRITE)
	if f_write:
		f_write.store_string("\n".join(lineas) + "\n")
