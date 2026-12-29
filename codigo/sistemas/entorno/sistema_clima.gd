# ═══════════════════════════════════════════════════════════════════════════════
# sistema_clima.gd
# Sistema Dinámico de Climas y Precipitación (Lluvia / Nublado / Soleado)
# Diseñado para integrarse con el Sky Shader volumétrico y WorldEnvironment
# Proyecto: Nuestra Tierra 2.0
# ═══════════════════════════════════════════════════════════════════════════════
@tool
class_name SistemaClima
extends Node3D

signal clima_cambiado(tipo: TipoClima, nombre: String)
signal temporada_cambiada(temporada: Temporada, nombre: String)
signal factor_lluvia_actualizado(factor: float)
signal factor_nieve_actualizado(factor: float)

enum Temporada {
	PRIMAVERA,
	VERANO,
	OTONO,
	INVIERNO
}

enum TipoClima {
	DESPEJADO,             # Normal / soleado, cielo azul limpio
	PARCIALMENTE_NUBLADO,  # Cúmulos dispersos con sombra suave
	NUBLADO,               # Cielo cubierto de nubes densas grisáceas
	LLUVIA_LIGERA,         # Lluvia, nubes oscuras, capa húmeda superior
	TORMENTA,              # Nubes de tormenta gris carbón, lluvia fuerte, viento veloz
	CALOR_EXTREMO,         # Sol intenso, bruma cálida dorada, tierra seca y polvo
	TEMPLADO,              # Fresco, cielo claro suave y luz equilibrada
	NEVADO                 # Nieve cayendo + capa de nieve superior en terreno, árboles y vehículos
}

@export_group("🌦️ Control de Clima")
## Temporada activa. Influye en los climas que se eligen automáticamente.
@export var temporada_actual: Temporada = Temporada.PRIMAVERA:
	set(valor):
		temporada_actual = valor
		temporada_cambiada.emit(valor, obtener_nombre_temporada())

## Clima activo actualmente. Modificarlo en el Inspector inicia una transición suave.
@export var clima_actual: TipoClima = TipoClima.DESPEJADO:
	set(valor):
		clima_actual = valor
		_iniciar_transicion(valor)

## Tiempo en segundos que dura la transición suave entre dos climas.
@export_range(0.1, 30.0, 0.5) var tiempo_transicion: float = 6.0

## Si está activo, el clima cambia aleatoriamente con el paso del tiempo en el juego.
@export var cambio_automatico: bool = false
## Intervalo en segundos reales para evaluar un cambio de clima aleatorio.
@export_range(30.0, 600.0, 10.0) var intervalo_cambio_segundos: float = 180.0

@export_group("🔗 Referencias de Escena")
## Nodo WorldEnvironment con el material de cielo. Si no se asigna, se busca en la escena.
@export var world_environment: WorldEnvironment
## Nodo DirectionalLight3D del Sol (o ControladorSolLuna).
@export var luz_sol: DirectionalLight3D

@export_group("🌧️ Precipitación (Partículas)")
## Nodo GPUParticles3D para la lluvia. Si no existe, se genera automáticamente.
@export var particulas_lluvia: GPUParticles3D
## Seguir la posición de la cámara activa para que la lluvia siempre rodee al jugador.
@export var lluvia_sigue_camara: bool = true

# Estructura de perfiles climáticos
var _perfiles: Dictionary = {}

# Variables de transición interna (lerp)
var _valores_actuales: Dictionary = {}
var _valores_objetivo: Dictionary = {}
var _tiempo_restante_transicion: float = 0.0
var _duracion_transicion_actual: float = 1.0
var _temporizador_clima_auto: float = 0.0

# Caché de ShaderMaterial de cielo y materiales de vehículos/entorno
var _mat_cielo: ShaderMaterial = null
var _mat_cromo_cache: ShaderMaterial = null
var _mat_carroceria_cache: ShaderMaterial = null
var _mat_carretera_cache: ShaderMaterial = null
var _mats_terreno_cache: Array[ShaderMaterial] = []
var _mats_vehiculo_cache: Array[ShaderMaterial] = []
var _mats_superficie_cache: Array[StandardMaterial3D] = []
var _cache_entorno_listo: bool = false
var _timer_clima_ruedas: float = 0.0
var _particulas_superficie: GPUParticles3D = null
var _ultima_lluvia_aplicada: float = -1.0
var _ultima_nieve_aplicada: float = -1.0
var _ultimo_calor_aplicado: float = -1.0
var _modo_nieve_particulas: bool = false


func _init() -> void:
	_definir_perfiles_clima()
	_valores_actuales = _perfiles[TipoClima.DESPEJADO].duplicate()
	_valores_objetivo = _perfiles[TipoClima.DESPEJADO].duplicate()


func _ready() -> void:
	_buscar_nodos_si_faltan()
	_obtener_material_cielo()
	_asegurar_particulas_lluvia()
	_iniciar_transicion(clima_actual, true)


func _process(delta: float) -> void:
	# Seguir la cámara con el emisor de lluvia
	if lluvia_sigue_camara and is_instance_valid(particulas_lluvia):
		var cam = get_viewport().get_camera_3d() if get_viewport() else null
		if cam:
			particulas_lluvia.global_position = cam.global_position + Vector3(0, 10.0, 0)

	# Procesar interpolación suave de clima
	if _tiempo_restante_transicion > 0.0:
		_tiempo_restante_transicion = maxf(_tiempo_restante_transicion - delta, 0.0)
		var factor_t = 1.0 - (_tiempo_restante_transicion / _duracion_transicion_actual)
		# Curva cúbica suave
		var t_suave = factor_t * factor_t * (3.0 - 2.0 * factor_t)
		_interpolar_valores(t_suave)
		_aplicar_valores_a_escena()

	# Sincronización periódica (2 Hz) de ruedas + polvo/barro según clima y terreno
	if not Engine.is_editor_hint():
		_timer_clima_ruedas += delta
		if _timer_clima_ruedas >= 0.5:
			_timer_clima_ruedas = 0.0
			_sincronizar_ruedas_y_particulas(_valores_actuales.get("intensidad_lluvia", 0.0))

	# Cambio automático de clima en el juego
	if cambio_automatico and not Engine.is_editor_hint():
		_temporizador_clima_auto += delta
		if _temporizador_clima_auto >= intervalo_cambio_segundos:
			_temporizador_clima_auto = 0.0
			_elegir_siguiente_clima_aleatorio()


# ═══════════════════════════════════════════════════════════════════════════════
# MÉTODOS PÚBLICOS DE CONTROL
# ═══════════════════════════════════════════════════════════════════════════════

## Cambia el clima con una duración de transición personalizada (en segundos).
func cambiar_clima(nuevo_clima: TipoClima, duracion_segundos: float = -1.0) -> void:
	if duracion_segundos > 0.0:
		tiempo_transicion = duracion_segundos
	clima_actual = nuevo_clima


## Retorna el factor actual de lluvia (0.0 a 1.0).
func obtener_factor_lluvia() -> float:
	return float(_valores_actuales.get("intensidad_lluvia", 0.0))


## Retorna el factor actual de nieve (0.0 a 1.0).
func obtener_factor_nieve() -> float:
	return float(_valores_actuales.get("nivel_nieve", 0.0))


## Retorna el factor actual de calor extremo (0.0 a 1.0).
func obtener_factor_calor() -> float:
	return float(_valores_actuales.get("nivel_calor", 0.0))


## Cambia la temporada activa y opcionalmente ajusta el clima acorde.
func cambiar_temporada(nueva_temporada: Temporada, ajustar_clima: bool = true) -> void:
	temporada_actual = nueva_temporada
	if ajustar_clima:
		_elegir_siguiente_clima_aleatorio()


func obtener_nombre_temporada() -> String:
	match temporada_actual:
		Temporada.PRIMAVERA: return "Primavera"
		Temporada.VERANO: return "Verano"
		Temporada.OTONO: return "Otoño"
		Temporada.INVIERNO: return "Invierno"
		_: return "Desconocida"


## Retorna el nombre legible del clima actual.
func obtener_nombre_clima() -> String:
	match clima_actual:
		TipoClima.CALOR_EXTREMO: return "Calor Extremo"
		TipoClima.DESPEJADO: return "Normal"
		TipoClima.TEMPLADO: return "Templado"
		TipoClima.PARCIALMENTE_NUBLADO: return "Parcialmente Nublado"
		TipoClima.NUBLADO: return "Nublado"
		TipoClima.LLUVIA_LIGERA: return "Lluvia"
		TipoClima.TORMENTA: return "Tormenta"
		TipoClima.NEVADO: return "Nevado"
		_: return "Desconocido"


# ═══════════════════════════════════════════════════════════════════════════════
# NÚCLEO DE PERFILES Y TRANSICIÓN
# ═══════════════════════════════════════════════════════════════════════════════

func _definir_perfiles_clima() -> void:
	_perfiles[TipoClima.DESPEJADO] = {
		"cloud_coverage": 0.48,
		"cloud_feather": 0.12,
		"cloud_color": Color(0.96, 0.97, 0.98, 1.0),
		"cloud_shadow_color": Color(0.52, 0.58, 0.68, 1.0),
		"sky_day": Color(0.24, 0.46, 0.72, 1.0),
		"horizon_day": Color(0.74, 0.80, 0.85, 1.0),
		"wind_speed": Vector2(0.35, 0.18),
		"sun_strength": 14.0,
		"factor_energia_sol": 1.0,
		"niebla_densidad": 0.00035,
		"niebla_color": Color(0.70, 0.78, 0.85, 1.0),
		"intensidad_lluvia": 0.0
	}

	_perfiles[TipoClima.PARCIALMENTE_NUBLADO] = {
		"cloud_coverage": 0.60,
		"cloud_feather": 0.12,
		"cloud_color": Color(0.94, 0.95, 0.96, 1.0),
		"cloud_shadow_color": Color(0.48, 0.54, 0.64, 1.0),
		"sky_day": Color(0.22, 0.42, 0.68, 1.0),
		"horizon_day": Color(0.70, 0.76, 0.82, 1.0),
		"wind_speed": Vector2(0.5, 0.25),
		"sun_strength": 11.0,
		"factor_energia_sol": 0.85,
		"niebla_densidad": 0.0006,
		"niebla_color": Color(0.66, 0.74, 0.80, 1.0),
		"intensidad_lluvia": 0.0
	}

	_perfiles[TipoClima.NUBLADO] = {
		"cloud_coverage": 0.85,
		"cloud_feather": 0.14,
		"cloud_color": Color(0.68, 0.72, 0.78, 1.0),
		"cloud_shadow_color": Color(0.40, 0.44, 0.52, 1.0),
		"sky_day": Color(0.35, 0.42, 0.52, 1.0),
		"horizon_day": Color(0.55, 0.60, 0.68, 1.0),
		"wind_speed": Vector2(0.8, 0.4),
		"sun_strength": 4.0,
		"factor_energia_sol": 0.40,
		"niebla_densidad": 0.0022,
		"niebla_color": Color(0.50, 0.55, 0.62, 1.0),
		"intensidad_lluvia": 0.0
	}

	_perfiles[TipoClima.LLUVIA_LIGERA] = {
		"cloud_coverage": 0.92,
		"cloud_feather": 0.16,
		"cloud_color": Color(0.42, 0.46, 0.52, 1.0),
		"cloud_shadow_color": Color(0.25, 0.28, 0.35, 1.0),
		"sky_day": Color(0.22, 0.28, 0.36, 1.0),
		"horizon_day": Color(0.42, 0.46, 0.54, 1.0),
		"wind_speed": Vector2(1.2, 0.6),
		"sun_strength": 1.5,
		"factor_energia_sol": 0.22,
		"niebla_densidad": 0.0040,
		"niebla_color": Color(0.40, 0.44, 0.50, 1.0),
		"intensidad_lluvia": 0.55
	}

	_perfiles[TipoClima.TORMENTA] = {
		"cloud_coverage": 0.98,
		"cloud_feather": 0.18,
		"cloud_color": Color(0.22, 0.25, 0.30, 1.0),
		"cloud_shadow_color": Color(0.12, 0.14, 0.18, 1.0),
		"sky_day": Color(0.12, 0.15, 0.22, 1.0),
		"horizon_day": Color(0.28, 0.32, 0.38, 1.0),
		"wind_speed": Vector2(2.0, 1.0),
		"sun_strength": 0.0,
		"factor_energia_sol": 0.08,
		"niebla_densidad": 0.0065,
		"niebla_color": Color(0.25, 0.28, 0.34, 1.0),
		"intensidad_lluvia": 1.0,
		"nivel_nieve": 0.0,
		"nivel_calor": 0.0
	}

	_perfiles[TipoClima.CALOR_EXTREMO] = {
		"cloud_coverage": 0.16,
		"cloud_feather": 0.10,
		"cloud_color": Color(1.0, 0.96, 0.88, 1.0),
		"cloud_shadow_color": Color(0.76, 0.68, 0.56, 1.0),
		"sky_day": Color(0.32, 0.54, 0.80, 1.0),
		"horizon_day": Color(0.95, 0.82, 0.62, 1.0),
		"wind_speed": Vector2(0.18, 0.08),
		"sun_strength": 18.0,
		"factor_energia_sol": 1.28,
		"niebla_densidad": 0.0009,
		"niebla_color": Color(0.92, 0.80, 0.62, 1.0),
		"intensidad_lluvia": 0.0,
		"nivel_nieve": 0.0,
		"nivel_calor": 1.0
	}

	_perfiles[TipoClima.TEMPLADO] = {
		"cloud_coverage": 0.52,
		"cloud_feather": 0.14,
		"cloud_color": Color(0.92, 0.95, 0.97, 1.0),
		"cloud_shadow_color": Color(0.56, 0.62, 0.70, 1.0),
		"sky_day": Color(0.28, 0.50, 0.72, 1.0),
		"horizon_day": Color(0.74, 0.82, 0.86, 1.0),
		"wind_speed": Vector2(0.45, 0.22),
		"sun_strength": 10.5,
		"factor_energia_sol": 0.88,
		"niebla_densidad": 0.00055,
		"niebla_color": Color(0.72, 0.80, 0.86, 1.0),
		"intensidad_lluvia": 0.0,
		"nivel_nieve": 0.0,
		"nivel_calor": 0.0
	}

	_perfiles[TipoClima.NEVADO] = {
		"cloud_coverage": 0.92,
		"cloud_feather": 0.20,
		"cloud_color": Color(0.88, 0.92, 0.98, 1.0),
		"cloud_shadow_color": Color(0.58, 0.65, 0.76, 1.0),
		"sky_day": Color(0.52, 0.60, 0.72, 1.0),
		"horizon_day": Color(0.80, 0.85, 0.92, 1.0),
		"wind_speed": Vector2(0.65, 0.35),
		"sun_strength": 3.5,
		"factor_energia_sol": 0.45,
		"niebla_densidad": 0.0042,
		"niebla_color": Color(0.80, 0.86, 0.94, 1.0),
		"intensidad_lluvia": 0.0,
		"nivel_nieve": 1.0,
		"nivel_calor": 0.0
	}

	# Asegurar llaves por defecto en los perfiles previos
	for k in [TipoClima.DESPEJADO, TipoClima.PARCIALMENTE_NUBLADO, TipoClima.NUBLADO, TipoClima.LLUVIA_LIGERA]:
		_perfiles[k]["nivel_nieve"] = 0.0
		_perfiles[k]["nivel_calor"] = 0.0


func _iniciar_transicion(nuevo_clima: TipoClima, instantaneo: bool = false) -> void:
	if not _perfiles.has(nuevo_clima):
		return

	_valores_objetivo = _perfiles[nuevo_clima].duplicate()

	if instantaneo or tiempo_transicion <= 0.01:
		_valores_actuales = _valores_objetivo.duplicate()
		_tiempo_restante_transicion = 0.0
		_aplicar_valores_a_escena()
	else:
		_duracion_transicion_actual = tiempo_transicion
		_tiempo_restante_transicion = tiempo_transicion

	clima_cambiado.emit(nuevo_clima, obtener_nombre_clima())


func _interpolar_valores(t: float) -> void:
	for clave in _valores_objetivo.keys():
		var v_origen = _valores_actuales[clave]
		var v_destino = _valores_objetivo[clave]

		if v_origen is float:
			_valores_actuales[clave] = lerpf(v_origen, v_destino, t)
		elif v_origen is Color:
			_valores_actuales[clave] = (v_origen as Color).lerp(v_destino, t)
		elif v_origen is Vector2:
			_valores_actuales[clave] = (v_origen as Vector2).lerp(v_destino, t)


func _aplicar_valores_a_escena() -> void:
	_obtener_material_cielo()

	# 1. Actualizar uniformes del shader de cielo
	if is_instance_valid(_mat_cielo):
		_mat_cielo.set_shader_parameter("cloud_coverage", _valores_actuales["cloud_coverage"])
		_mat_cielo.set_shader_parameter("cloud_feather", _valores_actuales["cloud_feather"])
		_mat_cielo.set_shader_parameter("cloud_color", _valores_actuales["cloud_color"])
		_mat_cielo.set_shader_parameter("cloud_shadow_color", _valores_actuales["cloud_shadow_color"])
		_mat_cielo.set_shader_parameter("sky_day", _valores_actuales["sky_day"])
		_mat_cielo.set_shader_parameter("horizon_day", _valores_actuales["horizon_day"])
		_mat_cielo.set_shader_parameter("wind_speed", _valores_actuales["wind_speed"])
		_mat_cielo.set_shader_parameter("sun_strength", _valores_actuales["sun_strength"])

	# 2. Niebla y ambiente en WorldEnvironment
	if is_instance_valid(world_environment) and world_environment.environment:
		var env = world_environment.environment
		env.fog_enabled = true
		env.fog_density = _valores_actuales["niebla_densidad"]
		env.fog_light_color = _valores_actuales["niebla_color"]
		env.ambient_light_color = _valores_actuales["niebla_color"].lerp(Color.WHITE, 0.15)

	# 3. Factor de lluvia/nieve en partículas y emisión de señales
	var lluvia_fac: float = float(_valores_actuales.get("intensidad_lluvia", 0.0))
	var nieve_fac: float = float(_valores_actuales.get("nivel_nieve", 0.0))
	var calor_fac: float = float(_valores_actuales.get("nivel_calor", 0.0))
	if is_instance_valid(particulas_lluvia):
		var usar_nieve := nieve_fac > 0.25 and nieve_fac >= lluvia_fac
		if usar_nieve != _modo_nieve_particulas:
			_configurar_estilo_particulas_precipitacion(usar_nieve)
		var intensidad_p := maxf(lluvia_fac, nieve_fac)
		if intensidad_p > 0.01:
			particulas_lluvia.visible = true
			particulas_lluvia.emitting = true
			particulas_lluvia.amount_ratio = clampf(intensidad_p, 0.05, 1.0)
		else:
			particulas_lluvia.emitting = false
			particulas_lluvia.visible = false

	factor_lluvia_actualizado.emit(lluvia_fac)
	factor_nieve_actualizado.emit(nieve_fac)

	# 4. Sincronizar gotas de lluvia con cromo y carrocería (usando caché en memoria)
	if not _mat_cromo_cache and ResourceLoader.exists("res://materiales/Vehiculos/cromo.tres"):
		_mat_cromo_cache = load("res://materiales/Vehiculos/cromo.tres") as ShaderMaterial
	if _mat_cromo_cache:
		_mat_cromo_cache.set_shader_parameter("nivel_lluvia", lluvia_fac)
	if not _mat_carroceria_cache and ResourceLoader.exists("res://modelos3d/vehiculos/materiales/carroceria.tres"):
		_mat_carroceria_cache = load("res://modelos3d/vehiculos/materiales/carroceria.tres") as ShaderMaterial
	if _mat_carroceria_cache:
		_mat_carroceria_cache.set_shader_parameter("nivel_lluvia", lluvia_fac)
	if not _mat_carretera_cache and ResourceLoader.has_cached("res://materiales/Mapa/Carretera_PBR_Realista.tres"):
		_mat_carretera_cache = load("res://materiales/Mapa/Carretera_PBR_Realista.tres") as ShaderMaterial
	if _mat_carretera_cache:
		_mat_carretera_cache.set_shader_parameter("humedad", lluvia_fac)

	# 5. Sincronizar terreno (barro/nieve/calor), vehículos, árboles y césped
	_sincronizar_materiales_terreno_y_cesped(lluvia_fac, nieve_fac, calor_fac)


func _recolectar_materiales_entorno() -> void:
	if _cache_entorno_listo or not get_tree():
		return
	_cache_entorno_listo = true
	_mats_terreno_cache.clear()
	_mats_superficie_cache.clear()
	var raiz := get_parent() if get_parent() else get_tree().current_scene
	if not raiz:
		return
	_escanear_mats_entorno(raiz)


func _escanear_mats_entorno(nodo: Node) -> void:
	if nodo is MeshInstance3D or nodo is MultiMeshInstance3D:
		var n := nodo.name.to_lower()
		var es_suelo_o_cesped := (
			n.contains("pisoprincipal") or n.contains("terreno") or n.contains("tierra")
			or n.contains("cesped") or n.contains("grass") or n.contains("pasto")
			or n.contains("pajonal") or n.contains("suelo")
			or n.contains("roble") or n.contains("arbol") or n.contains("hoja") or n.contains("copa") or n.contains("foliage")
		)
		var mat: Material = null
		if nodo is MeshInstance3D:
			var mi := nodo as MeshInstance3D
			mat = mi.material_override if mi.material_override else (mi.get_active_material(0) if mi.mesh and mi.mesh.get_surface_count() > 0 else null)
		elif nodo is MultiMeshInstance3D:
			var mmi := nodo as MultiMeshInstance3D
			mat = mmi.material_override if mmi.material_override else (mmi.multimesh.mesh.surface_get_material(0) if mmi.multimesh and mmi.multimesh.mesh and mmi.multimesh.mesh.get_surface_count() > 0 else null)
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			if sm.shader:
				var sp := sm.shader.resource_path
				if sp.contains("terreno_pincel") and not _mats_terreno_cache.has(sm):
					_mats_terreno_cache.append(sm)
				elif sp.contains("vehiculo_pbr_horneado") and not _mats_vehiculo_cache.has(sm):
					_mats_vehiculo_cache.append(sm)
		elif es_suelo_o_cesped and mat is StandardMaterial3D:
			var std := mat as StandardMaterial3D
			if not _mats_superficie_cache.has(std):
				if not std.has_meta("clima_albedo_seco"):
					std.set_meta("clima_albedo_seco", std.albedo_color)
					std.set_meta("clima_rough_seco", std.roughness)
					std.set_meta("clima_es_tierra", n.contains("tierra") or n.contains("pisoprincipal") or n.contains("suelo"))
				_mats_superficie_cache.append(std)
	elif "material" in nodo and nodo.material is ShaderMaterial:
		var sm_t := nodo.material as ShaderMaterial
		if sm_t.shader and sm_t.shader.resource_path.contains("terreno_pincel") and not _mats_terreno_cache.has(sm_t):
			_mats_terreno_cache.append(sm_t)
	for ch in nodo.get_children():
		_escanear_mats_entorno(ch)


func _sincronizar_materiales_terreno_y_cesped(lluvia_fac: float, nieve_fac: float = 0.0, calor_fac: float = 0.0) -> void:
	if (absf(lluvia_fac - _ultima_lluvia_aplicada) < 0.005
		and absf(nieve_fac - _ultima_nieve_aplicada) < 0.005
		and absf(calor_fac - _ultimo_calor_aplicado) < 0.005):
		return
	_ultima_lluvia_aplicada = lluvia_fac
	_ultima_nieve_aplicada = nieve_fac
	_ultimo_calor_aplicado = calor_fac
	_recolectar_materiales_entorno()
	for sm in _mats_terreno_cache:
		if is_instance_valid(sm):
			sm.set_shader_parameter("humedad_clima", lluvia_fac)
			sm.set_shader_parameter("nivel_nieve", nieve_fac)
			sm.set_shader_parameter("nivel_calor", calor_fac)
	for sm_v in _mats_vehiculo_cache:
		if is_instance_valid(sm_v):
			sm_v.set_shader_parameter("nivel_lluvia", lluvia_fac)
			sm_v.set_shader_parameter("nivel_nieve", nieve_fac)
	for std in _mats_superficie_cache:
		if is_instance_valid(std):
			var alb_seco: Color = std.get_meta("clima_albedo_seco", std.albedo_color)
			var rgh_seco: float = float(std.get_meta("clima_rough_seco", std.roughness))
			var es_tierra: bool = bool(std.get_meta("clima_es_tierra", false))
			var alb_final := alb_seco
			var rgh_final := rgh_seco
			if calor_fac > 0.01:
				alb_final = alb_final.lerp(alb_final * Color(1.12, 1.00, 0.82, 1.0), calor_fac * 0.55)
				rgh_final = lerpf(rgh_final, 0.96, calor_fac * 0.4)
			if lluvia_fac > 0.01:
				if es_tierra:
					var color_barro := Color(0.28, 0.21, 0.14, alb_seco.a)
					alb_final = alb_final.lerp(color_barro, 0.52 * lluvia_fac) * lerpf(1.0, 0.72, lluvia_fac)
					rgh_final = lerpf(rgh_final, 0.24, lluvia_fac)
				else:
					alb_final = alb_final * lerpf(1.0, 0.76, lluvia_fac)
					rgh_final = lerpf(rgh_final, 0.36, lluvia_fac)
			if nieve_fac > 0.01:
				# Capa superior de nieve en árboles, césped y suelo
				alb_final = alb_final.lerp(Color(0.90, 0.94, 0.99, alb_seco.a), nieve_fac * (0.72 if es_tierra else 0.62))
				rgh_final = lerpf(rgh_final, 0.80, nieve_fac * 0.7)
			std.albedo_color = alb_final
			std.roughness = rgh_final


func _configurar_estilo_particulas_precipitacion(modo_nieve: bool) -> void:
	_modo_nieve_particulas = modo_nieve
	if not is_instance_valid(particulas_lluvia):
		return
	var pm := particulas_lluvia.process_material as ParticleProcessMaterial
	if pm:
		if modo_nieve:
			pm.gravity = Vector3(0.4, -2.2, 0.2)
			pm.initial_velocity_min = 0.6
			pm.initial_velocity_max = 1.6
			pm.spread = 35.0
		else:
			pm.gravity = Vector3(0.0, -24.0, 0.0)
			pm.initial_velocity_min = 12.0
			pm.initial_velocity_max = 18.0
			pm.spread = 6.0
	var q := particulas_lluvia.draw_pass_1 as QuadMesh
	if q:
		q.size = Vector2(0.14, 0.14) if modo_nieve else Vector2(0.035, 0.55)
		var mat_q := q.material as StandardMaterial3D
		if mat_q:
			mat_q.albedo_color = Color(0.95, 0.97, 1.0, 0.85) if modo_nieve else Color(0.75, 0.85, 0.96, 0.55)


func _sincronizar_ruedas_y_particulas(lluvia_fac: float) -> void:
	var pn_scr := preload("res://codigo/entidades/vehiculo/PersonalizadorNeumaticos.gd")
	var en_tierra := _jugador_sobre_tierra()
	pn_scr.actualizar_clima_global(lluvia_fac, en_tierra)

	var veh := _obtener_vehiculo_activo()
	if not veh:
		if is_instance_valid(_particulas_superficie):
			_particulas_superficie.emitting = false
		return
	var vel := 0.0
	if "linear_velocity" in veh:
		vel = (veh.linear_velocity as Vector3).length()
	if vel < 2.5:
		if is_instance_valid(_particulas_superficie):
			_particulas_superficie.emitting = false
		return
	_asegurar_particulas_superficie()
	if not is_instance_valid(_particulas_superficie):
		return
	_particulas_superficie.global_position = veh.global_position + Vector3(0.0, 0.25, 0.0)
	var mat_p := _particulas_superficie.draw_pass_1.surface_get_material(0) as StandardMaterial3D
	if lluvia_fac >= 0.30:
		# Lluvia sobre tierra = barro oscuro | sobre asfalto = spray de agua claro
		if mat_p:
			mat_p.albedo_color = Color(0.24, 0.17, 0.10, 0.55) if en_tierra else Color(0.72, 0.78, 0.84, 0.38)
		_particulas_superficie.amount_ratio = clampf(vel / 25.0, 0.25, 1.0)
		_particulas_superficie.emitting = true
	elif en_tierra:
		# Clima seco sobre tierra = polvo / arena seca
		if mat_p:
			mat_p.albedo_color = Color(0.68, 0.58, 0.42, 0.44)
		_particulas_superficie.amount_ratio = clampf(vel / 22.0, 0.20, 1.0)
		_particulas_superficie.emitting = true
	else:
		_particulas_superficie.emitting = false


func _obtener_vehiculo_activo() -> Node3D:
	if not get_tree():
		return null
	for v in get_tree().get_nodes_in_group("vehiculo"):
		if v is Node3D and "activo" in v and bool(v.activo):
			return v as Node3D
	return null


func _jugador_sobre_tierra() -> bool:
	# Si la escena tiene terreno/piso de tierra (ej. pista_pruebas_pesados) o no hay carretera bajo el vehículo, se considera tierra
	var veh := _obtener_vehiculo_activo()
	if not veh or not get_tree():
		return true
	var espacio := veh.get_world_3d().direct_space_state
	if not espacio:
		return true
	var q := PhysicsRayQueryParameters3D.create(veh.global_position + Vector3(0, 1.0, 0), veh.global_position + Vector3(0, -2.5, 0), 1)
	var hit := espacio.intersect_ray(q)
	if hit.is_empty():
		return true
	var col_obj: Node = hit.get("collider") as Node
	if not col_obj:
		return true
	var nm := col_obj.name.to_lower()
	if nm.contains("carretera") or nm.contains("asfalto") or nm.contains("road") or nm.contains("via") or nm.contains("pista_asfalto"):
		return false
	return true


func _asegurar_particulas_superficie() -> void:
	if is_instance_valid(_particulas_superficie):
		return
	var p := GPUParticles3D.new()
	p.name = "ParticulasPolvoBarro"
	p.amount = 28
	p.lifetime = 0.75
	p.explosiveness = 0.0
	p.randomness = 0.55
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.45, -1.0)
	pm.spread = 48.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.0, -3.5, 0.0)
	pm.scale_min = 0.35
	pm.scale_max = 1.15
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.albedo_color = Color(0.68, 0.58, 0.42, 0.42)
	smat.vertex_color_use_as_albedo = false
	quad.material = smat
	p.draw_pass_1 = quad
	p.emitting = false
	add_child(p)
	_particulas_superficie = p


# ═══════════════════════════════════════════════════════════════════════════════
# CONFIGURACIÓN AUTOMÁTICA DE COMPONENTES
# ═══════════════════════════════════════════════════════════════════════════════

func _obtener_material_cielo() -> void:
	if not _mat_cielo and is_instance_valid(world_environment) and world_environment.environment:
		if world_environment.environment.sky:
			_mat_cielo = world_environment.environment.sky.sky_material as ShaderMaterial


func _buscar_nodos_si_faltan() -> void:
	if not is_instance_valid(world_environment):
		world_environment = get_node_or_null("WorldEnvironment") as WorldEnvironment
		if not world_environment and get_parent():
			world_environment = get_parent().find_child("WorldEnvironment", true, false) as WorldEnvironment

	if not is_instance_valid(luz_sol):
		luz_sol = get_node_or_null("SunLight") as DirectionalLight3D
		if not luz_sol and get_parent():
			luz_sol = get_parent().find_child("SunLight", true, false) as DirectionalLight3D


func _asegurar_particulas_lluvia() -> void:
	if not is_instance_valid(particulas_lluvia):
		particulas_lluvia = get_node_or_null("ParticulasLluvia") as GPUParticles3D

	if not is_instance_valid(particulas_lluvia):
		particulas_lluvia = GPUParticles3D.new()
		particulas_lluvia.name = "ParticulasLluvia"
		add_child(particulas_lluvia)
		if Engine.is_editor_hint():
			particulas_lluvia.owner = get_tree().edited_scene_root if get_tree() else null

	# Configurar el sistema de partículas optimizado para gotas de lluvia
	particulas_lluvia.amount = 2400
	particulas_lluvia.lifetime = 1.0
	particulas_lluvia.speed_scale = 1.6
	particulas_lluvia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particulas_lluvia.extra_cull_margin = 100.0

	# Material de proceso
	var mat_proc = ParticleProcessMaterial.new()
	mat_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_proc.emission_box_extents = Vector3(25.0, 1.0, 25.0)
	mat_proc.direction = Vector3(0.15, -1.0, 0.05)
	mat_proc.spread = 2.0
	mat_proc.initial_velocity_min = 26.0
	mat_proc.initial_velocity_max = 34.0
	mat_proc.color = Color(0.78, 0.85, 0.95, 0.35)
	particulas_lluvia.process_material = mat_proc

	# Malla alargada vertical para simular gotas / trazos de lluvia
	var quad = QuadMesh.new()
	quad.size = Vector2(0.04, 0.70)
	var mat_gotas = StandardMaterial3D.new()
	mat_gotas.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat_gotas.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	mat_gotas.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat_gotas.billboard_keep_scale = true
	quad.material = mat_gotas
	particulas_lluvia.draw_pass_1 = quad

	particulas_lluvia.emitting = false
	particulas_lluvia.visible = false


func _elegir_siguiente_clima_aleatorio() -> void:
	var opciones: Array = []
	match temporada_actual:
		Temporada.VERANO:
			opciones = [TipoClima.CALOR_EXTREMO, TipoClima.CALOR_EXTREMO, TipoClima.DESPEJADO, TipoClima.TEMPLADO, TipoClima.TORMENTA]
		Temporada.PRIMAVERA:
			opciones = [TipoClima.DESPEJADO, TipoClima.TEMPLADO, TipoClima.TEMPLADO, TipoClima.NUBLADO, TipoClima.LLUVIA_LIGERA]
		Temporada.OTONO:
			opciones = [TipoClima.TEMPLADO, TipoClima.NUBLADO, TipoClima.NUBLADO, TipoClima.LLUVIA_LIGERA, TipoClima.TORMENTA]
		Temporada.INVIERNO:
			opciones = [TipoClima.NUBLADO, TipoClima.LLUVIA_LIGERA, TipoClima.TORMENTA, TipoClima.NEVADO, TipoClima.NEVADO]
		_:
			opciones = [TipoClima.DESPEJADO, TipoClima.TEMPLADO, TipoClima.NUBLADO, TipoClima.LLUVIA_LIGERA]
	opciones = opciones.filter(func(c): return c != clima_actual)
	if opciones.is_empty():
		return
	var prox: TipoClima = opciones[randi() % opciones.size()]
	clima_actual = prox
