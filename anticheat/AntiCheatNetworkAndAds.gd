class_name AntiCheatNetworkAndAds
extends Node

## Modulo anti-VPN, anti-AdBlocker/DNS-privado y proteccion de recompensas de anuncios.
## Evita que los jugadores se salten anuncios mediante VPNs bloqueadoras (AdGuard, Blokada,
## NextDNS, Pi-hole) o mediante hooks que disparan recompensas sin ver el anuncio.

signal estado_red_actualizado(vpn_activa: bool, adblock_activo: bool, detalle: String)

var vpn_detectada: bool = false
var interfaz_vpn_nombre: String = ""
var bloqueador_anuncios_detectado: bool = false
var dns_sinkhole_detectado: bool = false
var internet_disponible: bool = true
var detalle_ultimo_sondeo: String = ""

var _fallos_admob_consecutivos: int = 0
var _inicio_anuncio_recompensado_msec: int = 0
var _ultimo_reclamo_recompensado_msec: int = 0
var _timestamps_recompensas_hora: Array[int] = []

var _http_internet: HTTPRequest = null
var _http_ads: HTTPRequest = null
var _sondeo_en_curso: bool = false
var _ok_internet_temp: bool = false
var _ok_ads_temp: bool = false
var _respuestas_pendientes: int = 0


func _ready() -> void:
	_http_internet = HTTPRequest.new()
	_http_internet.name = "ACHttpInternet"
	_http_internet.timeout = AntiCheatConfig.TIMEOUT_SONDEO_HTTP_SEG
	add_child(_http_internet)
	_http_internet.request_completed.connect(_on_internet_probe_done)

	_http_ads = HTTPRequest.new()
	_http_ads.name = "ACHttpAds"
	_http_ads.timeout = AntiCheatConfig.TIMEOUT_SONDEO_HTTP_SEG
	add_child(_http_ads)
	_http_ads.request_completed.connect(_on_ads_probe_done)


# ── Deteccion de VPN por interfaces de red locales ────────────────────────────

func inspeccionar_interfaces_vpn() -> Dictionary:
	vpn_detectada = false
	interfaz_vpn_nombre = ""

	var interfaces := IP.get_local_interfaces()
	for iface in interfaces:
		var nombre := str(iface.get("name", "")).to_lower()
		var friendly := str(iface.get("friendly", "")).to_lower()
		for prefijo in AntiCheatConfig.PREFIJOS_INTERFAZ_VPN:
			if nombre.begins_with(prefijo) or prefijo in friendly:
				# Verificar que la interfaz tenga al menos una IP asignada (activa)
				var addresses: Array = iface.get("addresses", [])
				if not addresses.is_empty():
					vpn_detectada = true
					interfaz_vpn_nombre = str(iface.get("name", friendly))
					break
		if vpn_detectada:
			break

	return {
		"vpn": vpn_detectada,
		"interfaz": interfaz_vpn_nombre,
	}


# ── Deteccion de DNS Sinkhole (AdGuard / Blokada / NextDNS / hosts) ───────────

func inspeccionar_dns_anuncios() -> Dictionary:
	dns_sinkhole_detectado = false
	var hosts_anuncios: Array[String] = [
		"googleads.g.doubleclick.net",
		"pagead2.googlesyndication.com",
	]
	for host in hosts_anuncios:
		var ip_resuelta := IP.resolve_hostname(host, IP.TYPE_IPV4)
		if ip_resuelta == "0.0.0.0" or ip_resuelta == "127.0.0.1" or ip_resuelta == "::1":
			dns_sinkhole_detectado = true
			bloqueador_anuncios_detectado = true
			detalle_ultimo_sondeo = "DNS sinkhole detectado en %s -> %s" % [host, ip_resuelta]
			return {"sinkhole": true, "host": host, "ip": ip_resuelta}

	return {"sinkhole": false, "host": "", "ip": ""}


# ── Sondeo comparativo HTTPS (Internet general vs Servidores de Anuncios) ─────

func ejecutar_sondeo_red_y_anuncios() -> void:
	if _sondeo_en_curso:
		return

	inspeccionar_interfaces_vpn()
	var dns_res := inspeccionar_dns_anuncios()
	if dns_res.get("sinkhole", false):
		estado_red_actualizado.emit(vpn_detectada, true, detalle_ultimo_sondeo)
		return

	_sondeo_en_curso = true
	_respuestas_pendientes = 2
	_ok_internet_temp = false
	_ok_ads_temp = false

	var err1 := _http_internet.request(AntiCheatConfig.URL_SONDEO_INTERNET, [], HTTPClient.METHOD_HEAD)
	if err1 != OK:
		_respuestas_pendientes -= 1

	var err2 := _http_ads.request(AntiCheatConfig.URL_SONDEO_ADS, [], HTTPClient.METHOD_HEAD)
	if err2 != OK:
		_respuestas_pendientes -= 1

	if _respuestas_pendientes <= 0:
		_finalizar_sondeo()


func _on_internet_probe_done(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_ok_internet_temp = (result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 400)
	_respuestas_pendientes -= 1
	if _respuestas_pendientes <= 0:
		_finalizar_sondeo()


func _on_ads_probe_done(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_ok_ads_temp = (result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 400)
	_respuestas_pendientes -= 1
	if _respuestas_pendientes <= 0:
		_finalizar_sondeo()


func _finalizar_sondeo() -> void:
	_sondeo_en_curso = false
	internet_disponible = _ok_internet_temp

	# Si hay internet normal pero los servidores de Google Ads estan bloqueados -> AdBlocker / VPN filtrando
	if _ok_internet_temp and not _ok_ads_temp:
		bloqueador_anuncios_detectado = true
		detalle_ultimo_sondeo = "Conexion general activa pero servidores de anuncios inaccesibles (posible VPN/AdBlock/DNS privado)."
	elif _ok_ads_temp:
		bloqueador_anuncios_detectado = false
		_fallos_admob_consecutivos = 0
		detalle_ultimo_sondeo = "Red y servidores de anuncios verificados."
	else:
		detalle_ultimo_sondeo = "Sin conexion a internet verificable."

	estado_red_actualizado.emit(vpn_detectada, bloqueador_anuncios_detectado, detalle_ultimo_sondeo)


# ── Seguimiento de AdMob y proteccion contra saltos/replays ───────────────────

func registrar_inicio_anuncio_recompensado() -> void:
	_inicio_anuncio_recompensado_msec = Time.get_ticks_msec()


func registrar_exito_admob() -> void:
	_fallos_admob_consecutivos = 0


func registrar_fallo_admob(formato: String, mensaje: String) -> bool:
	_fallos_admob_consecutivos += 1
	var msg_lower := mensaje.to_lower()
	var es_error_red := ("network" in msg_lower or "unable to obtain" in msg_lower or "timeout" in msg_lower or "failed to connect" in msg_lower)
	if es_error_red and internet_disponible and _fallos_admob_consecutivos >= AntiCheatConfig.MAX_FALLOS_ADMOB_SEGUIDOS:
		bloqueador_anuncios_detectado = true
		detalle_ultimo_sondeo = "AdMob (%s) bloqueado repetidamente con internet activo: %s" % [formato, mensaje]
		estado_red_actualizado.emit(vpn_detectada, bloqueador_anuncios_detectado, detalle_ultimo_sondeo)
		return true
	return false


func puede_mostrar_anuncio() -> Dictionary:
	inspeccionar_interfaces_vpn()
	if dns_sinkhole_detectado or bloqueador_anuncios_detectado:
		return {
			"ok": false,
			"vpn": vpn_detectada,
			"adblock": true,
			"motivo": "Se detectó un bloqueador de anuncios o DNS privado. Desactívalo para continuar.",
		}
	if vpn_detectada:
		return {
			"ok": false,
			"vpn": true,
			"adblock": bloqueador_anuncios_detectado,
			"motivo": "Se detectó una VPN activa (%s). Desactívala para cargar anuncios y recibir recompensas." % interfaz_vpn_nombre,
		}
	return {"ok": true, "vpn": false, "adblock": false, "motivo": ""}


func validar_recompensa_anuncio(es_simulado: bool = false) -> Dictionary:
	var ahora := Time.get_ticks_msec()

	# Limpiar ventana de 1 hora
	var limite_hora := ahora - 3600 * 1000
	var filtrados: Array[int] = []
	for ts in _timestamps_recompensas_hora:
		if ts >= limite_hora:
			filtrados.append(ts)
	_timestamps_recompensas_hora = filtrados

	if _timestamps_recompensas_hora.size() >= AntiCheatConfig.MAX_ANUNCIOS_RECOMPENSADOS_POR_HORA:
		return {"ok": false, "motivo": "limite_horario_recompensas"}

	if _ultimo_reclamo_recompensado_msec > 0:
		var desde_ultimo := float(ahora - _ultimo_reclamo_recompensado_msec) / 1000.0
		if desde_ultimo < AntiCheatConfig.COOLDOWN_ANUNCIO_RECOMPENSADO_SEG:
			return {"ok": false, "motivo": "cooldown_recompensa_violado"}

	if not es_simulado and _inicio_anuncio_recompensado_msec > 0:
		var duracion := float(ahora - _inicio_anuncio_recompensado_msec) / 1000.0
		if duracion < AntiCheatConfig.DURACION_MIN_ANUNCIO_RECOMPENSADO_SEG:
			return {"ok": false, "motivo": "anuncio_recompensado_demasiado_rapido"}

	_ultimo_reclamo_recompensado_msec = ahora
	_timestamps_recompensas_hora.append(ahora)
	return {"ok": true, "motivo": ""}
