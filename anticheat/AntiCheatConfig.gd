class_name AntiCheatConfig
extends RefCounted

## Configuracion centralizada del sistema Anti-Cheat de Nuestra Tierra.
## Ajusta umbrales para equilibrar seguridad estricta sin falsos positivos.

const VERSION_ANTICHEAT := "1.0.0"

# ── Integridad de archivos y memoria ──────────────────────────────────────────
const RUTA_FIRMA_INTEGRIDAD := "user://nt_integrity.sig"
const RUTA_LOG_EVENTOS := "user://nt_anticheat.log"
const MAX_LINEAS_LOG := 200
const INTERVALO_CHECK_MEMORIA_SEG := 2.5

# Limites maximos razonables de incremento sin transaccion autorizada (tolerancia de redondeo)
const TOLERANCIA_DELTA_DINERO := 1.0
const TOLERANCIA_DELTA_ESMERALDAS := 0
const TOLERANCIA_DELTA_XP := 0

# ── Anti-Speedhack y Reloj ────────────────────────────────────────────────────
const INTERVALO_CHECK_TIEMPO_SEG := 3.0
const DERIVA_MAX_RELOJ_SEG := 8.0          # Diferencia max entre reloj monotono y sistema en 1 intervalo
const DESFASE_MAX_SERVIDOR_SEG := 180.0    # 3 min de tolerancia respecto a hora UTC del servidor
const TIME_SCALE_ESPERADO := 1.0
const TOLERANCIA_TIME_SCALE := 0.05

# ── Movimiento / Teletransporte ───────────────────────────────────────────────
const INTERVALO_CHECK_FISICA_SEG := 0.5
const VELOCIDAD_MAX_VEHICULO_MPS := 125.0  # ~450 km/h (margen alto para caidas/rampas)
const DISTANCIA_TELEPORT_MIN_M := 95.0     # Salto instantaneo en 0.5s sin autorizacion

# ── Red, VPN y Bloqueo de Anuncios ────────────────────────────────────────────
const INTERVALO_SONDEO_RED_SEG := 45.0
const TIMEOUT_SONDEO_HTTP_SEG := 5.0
const DURACION_MIN_ANUNCIO_RECOMPENSADO_SEG := 4.0
const COOLDOWN_ANUNCIO_RECOMPENSADO_SEG := 8.0
const MAX_ANUNCIOS_RECOMPENSADOS_POR_HORA := 25
const MAX_FALLOS_ADMOB_SEGUIDOS := 3

const URL_SONDEO_INTERNET := "https://panterstudio.lat/app-ads.txt"
const URL_SONDEO_ADS := "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js"

const PREFIJOS_INTERFAZ_VPN: Array[String] = [
	"tun",
	"tap",
	"ppp",
	"wg",
	"utun",
	"ipsec",
	"tailscale",
	"zt",
	"nord",
	"proton",
	"mullvad",
	"warp",
	"cloudflare",
]

# ── Puntuacion de riesgo ──────────────────────────────────────────────────────
const PUNTOS_SOSPECHA_BAJA := 10
const PUNTOS_SOSPECHA_MEDIA := 30
const PUNTOS_SOSPECHA_ALTA := 60
const PUNTOS_BLOQUEO_CRITICO := 100
