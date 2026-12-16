class_name AntiCheatIntegrity
extends RefCounted

## Modulo de integridad de memoria, firma criptografica HMAC-SHA256 de guardado local
## y deteccion basica de entorno comprometido (root / hooks / debug).

# Sal interna combinada en tiempo de ejecucion (no almacenar en texto plano en archivos de usuario).
const _SAL_INTERNA := "NT_PSGD_2026_#9fA3!xQ7"

var _clave_xor: int = 0
var _sombra_dinero_xor: int = 0
var _sombra_esmeraldas_xor: int = 0
var _sombra_xp_xor: int = 0
var _sombra_nivel_xor: int = 0
var _boveda_inicializada: bool = false

var root_detectado: bool = false
var entorno_sospechoso_motivo: String = ""


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_clave_xor = rng.randi_range(100000, 2147483000) ^ int(Time.get_ticks_usec() & 0x7FFFFFFF)
	if _clave_xor == 0:
		_clave_xor = 0x5A3C9E17


# ── Boveda en memoria (Anti-Cheat Engine / GameGuardian) ─────────────────────

func sincronizar_boveda(dinero: float, esmeraldas: int, xp: int, nivel: int) -> void:
	_sombra_dinero_xor = int(round(dinero * 100.0)) ^ _clave_xor
	_sombra_esmeraldas_xor = esmeraldas ^ _clave_xor
	_sombra_xp_xor = xp ^ _clave_xor
	_sombra_nivel_xor = nivel ^ _clave_xor
	_boveda_inicializada = true


func verificar_boveda(dinero_actual: float, esmeraldas_actual: int, xp_actual: int, nivel_actual: int) -> Dictionary:
	if not _boveda_inicializada:
		sincronizar_boveda(dinero_actual, esmeraldas_actual, xp_actual, nivel_actual)
		return {"ok": true, "anomalia": ""}

	var dinero_esperado := float(_sombra_dinero_xor ^ _clave_xor) / 100.0
	var esmeraldas_esperado := _sombra_esmeraldas_xor ^ _clave_xor
	var xp_esperado := _sombra_xp_xor ^ _clave_xor
	var nivel_esperado := _sombra_nivel_xor ^ _clave_xor

	if absf(dinero_actual - dinero_esperado) > AntiCheatConfig.TOLERANCIA_DELTA_DINERO:
		return {
			"ok": false,
			"anomalia": "tamper_memoria_dinero",
			"esperado": dinero_esperado,
			"actual": dinero_actual,
		}
	if abs(esmeraldas_actual - esmeraldas_esperado) > AntiCheatConfig.TOLERANCIA_DELTA_ESMERALDAS:
		return {
			"ok": false,
			"anomalia": "tamper_memoria_esmeraldas",
			"esperado": esmeraldas_esperado,
			"actual": esmeraldas_actual,
		}
	if abs(xp_actual - xp_esperado) > AntiCheatConfig.TOLERANCIA_DELTA_XP:
		return {
			"ok": false,
			"anomalia": "tamper_memoria_xp",
			"esperado": xp_esperado,
			"actual": xp_actual,
		}
	if nivel_actual != nivel_esperado:
		return {
			"ok": false,
			"anomalia": "tamper_memoria_nivel",
			"esperado": nivel_esperado,
			"actual": nivel_actual,
		}
	return {"ok": true, "anomalia": ""}


func obtener_valores_boveda() -> Dictionary:
	return {
		"dinero": float(_sombra_dinero_xor ^ _clave_xor) / 100.0,
		"esmeraldas": _sombra_esmeraldas_xor ^ _clave_xor,
		"experiencia": _sombra_xp_xor ^ _clave_xor,
		"nivel": _sombra_nivel_xor ^ _clave_xor,
	}


# ── Firma HMAC-SHA256 de guardado local ───────────────────────────────────────

func _obtener_huella_dispositivo() -> String:
	var uid := OS.get_unique_id()
	if uid.is_empty():
		uid = "%s|%s" % [OS.get_name(), OS.get_model_name()]
	return uid


func _calcular_hmac_estado(datos: Dictionary) -> String:
	var payload_canonico := JSON.stringify({
		"dinero": snappedf(float(datos.get("dinero", 0.0)), 0.01),
		"esmeraldas": int(datos.get("esmeraldas", 0)),
		"experiencia": int(datos.get("experiencia", 0)),
		"nivel": int(datos.get("nivel", 0)),
		"pase_elite": bool(datos.get("pase_elite_activo", false)),
		"vehiculos_count": (datos.get("vehiculos_comprados", {}) as Dictionary).size(),
		"mapas_count": (datos.get("mapas_comprados", []) as Array).size(),
		"c1": bool(datos.get("licencia_c1", false)),
		"c2": bool(datos.get("licencia_c2", false)),
		"c3": bool(datos.get("licencia_c3", false)),
	})
	var clave := (_SAL_INTERNA + "|" + _obtener_huella_dispositivo()).to_utf8_buffer()
	var crypto := Crypto.new()
	var hmac := crypto.hmac_digest(HashingContext.HASH_SHA256, clave, payload_canonico.to_utf8_buffer())
	return hmac.hex_encode()


func firmar_guardado_local(datos: Dictionary) -> bool:
	var firma := _calcular_hmac_estado(datos)
	var cfg := ConfigFile.new()
	cfg.set_value("integrity", "v", AntiCheatConfig.VERSION_ANTICHEAT)
	cfg.set_value("integrity", "hmac", firma)
	cfg.set_value("integrity", "ts", int(Time.get_unix_time_from_system()))
	var err := cfg.save(AntiCheatConfig.RUTA_FIRMA_INTEGRIDAD)
	return err == OK


func verificar_guardado_local(datos: Dictionary) -> Dictionary:
	# Compatibilidad retroactiva: si el jugador viene de una version previa sin firma,
	# generamos la firma inicial sin penalizarlo.
	if not FileAccess.file_exists(AntiCheatConfig.RUTA_FIRMA_INTEGRIDAD):
		firmar_guardado_local(datos)
		return {"ok": true, "migrado": true, "motivo": ""}

	var cfg := ConfigFile.new()
	if cfg.load(AntiCheatConfig.RUTA_FIRMA_INTEGRIDAD) != OK:
		return {"ok": false, "migrado": false, "motivo": "archivo_firma_corrupto"}

	var firma_guardada := str(cfg.get_value("integrity", "hmac", ""))
	if firma_guardada.is_empty():
		return {"ok": false, "migrado": false, "motivo": "firma_vacia"}

	var firma_calculada := _calcular_hmac_estado(datos)
	if not _comparacion_constante(firma_guardada, firma_calculada):
		return {"ok": false, "migrado": false, "motivo": "datos_locales_modificados"}

	return {"ok": true, "migrado": false, "motivo": ""}


func _comparacion_constante(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var diff := 0
	for i in range(a.length()):
		diff |= a.unicode_at(i) ^ b.unicode_at(i)
	return diff == 0


# ── Deteccion de entorno comprometido (Root / Hooks / Debug) ──────────────────

func inspeccionar_entorno() -> Dictionary:
	root_detectado = false
	entorno_sospechoso_motivo = ""

	if OS.get_name() == "Android":
		var rutas_root: Array[String] = [
			"/system/app/Superuser.apk",
			"/system/xbin/su",
			"/system/bin/su",
			"/sbin/su",
			"/su/bin/su",
			"/data/local/su",
			"/data/local/bin/su",
			"/data/local/xbin/su",
			"/system/bin/.ext/.su",
			"/sbin/magisk",
			"/system/bin/magisk",
		]
		for ruta in rutas_root:
			if FileAccess.file_exists(ruta):
				root_detectado = true
				entorno_sospechoso_motivo = "binario_root_detectado"
				break

		if not root_detectado and FileAccess.file_exists("/proc/self/maps"):
			var f := FileAccess.open("/proc/self/maps", FileAccess.READ)
			if f:
				var contenido := f.get_as_text().to_lower()
				if "frida" in contenido or "xposed" in contenido or "substrate" in contenido:
					root_detectado = true
					entorno_sospechoso_motivo = "hook_memoria_detectado"

	return {
		"root_o_hook": root_detectado,
		"motivo": entorno_sospechoso_motivo,
		"debug_build": OS.is_debug_build(),
	}
