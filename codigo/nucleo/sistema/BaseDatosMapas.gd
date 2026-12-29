extends Node

## BaseDatosMapas.gd — Base de datos local por mapa (JSON en user://)
## Guarda y restaura el estado de cada mapa jugado (posición del jugador,
## vehículo, combustible, hora del día y datos extra) para evitar reinicios al spawn.

signal estado_mapa_guardado(map_key: String)
signal estado_mapa_eliminado(map_key: String)

const DB_PATH := "user://base_datos_mapas.json"
const DB_VERSION := 1

var _db: Dictionary = {
	"version": DB_VERSION,
	"mapas": {}
}
var _cargada: bool = false


func _ready() -> void:
	cargar_db()


func obtener_clave_mapa(ruta_mapa: String, nombre_mapa: String = "") -> String:
	var base := ruta_mapa.strip_edges().replace("\\", "/")
	if base.is_empty():
		base = nombre_mapa.strip_edges()
	if base.is_empty():
		return ""
	# Normalizar para que la misma ruta/nombre siempre genere la misma clave
	var lower := base.to_lower()
	# Si es ruta absoluta/res/user, conservamos el nombre de archivo + carpeta padre inmediata
	# para evitar colisiones entre mapas con igual nombre en carpetas distintas.
	if "/" in lower:
		var sin_ext := lower.get_basename()
		var partes := sin_ext.split("/", false)
		if partes.size() >= 2:
			lower = partes[partes.size() - 2] + "_" + partes[partes.size() - 1]
		elif partes.size() == 1:
			lower = partes[0]
	else:
		lower = lower.get_basename()

	var slug := ""
	for i in range(lower.length()):
		var ch := lower[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			slug += ch
		else:
			slug += "_"
	while "__" in slug:
		slug = slug.replace("__", "_")
	return slug.strip_edges().trim_prefix("_").trim_suffix("_")


func cargar_db() -> void:
	_cargada = true
	if not FileAccess.file_exists(DB_PATH):
		_db = {"version": DB_VERSION, "mapas": {}}
		return

	var f := FileAccess.open(DB_PATH, FileAccess.READ)
	if not f:
		push_warning("[BaseDatosMapas] No se pudo abrir " + DB_PATH)
		_db = {"version": DB_VERSION, "mapas": {}}
		return

	var texto := f.get_as_text()
	f.close()
	if texto.strip_edges().is_empty():
		_db = {"version": DB_VERSION, "mapas": {}}
		return

	var json := JSON.new()
	var err := json.parse(texto)
	if err != OK or not (json.data is Dictionary):
		push_warning("[BaseDatosMapas] JSON inválido en " + DB_PATH + ". Reiniciando estructura.")
		_db = {"version": DB_VERSION, "mapas": {}}
		return

	var data: Dictionary = json.data
	if not data.has("mapas") or not (data["mapas"] is Dictionary):
		data["mapas"] = {}
	data["version"] = DB_VERSION
	_db = data


func guardar_db() -> bool:
	var texto := JSON.stringify(_db, "\t")
	var tmp_path := DB_PATH + ".tmp"
	var f_tmp := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f_tmp:
		f_tmp.store_string(texto)
		f_tmp.flush()
		f_tmp.close()
		var abs_tmp := ProjectSettings.globalize_path(tmp_path)
		var abs_dst := ProjectSettings.globalize_path(DB_PATH)
		if DirAccess.rename_absolute(abs_tmp, abs_dst) == OK:
			return true
		# Fallback si rename_absolute falla en alguna plataforma móvil
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_tmp)

	var f := FileAccess.open(DB_PATH, FileAccess.WRITE)
	if not f:
		push_warning("[BaseDatosMapas] No se pudo escribir " + DB_PATH)
		return false
	f.store_string(texto)
	f.flush()
	f.close()
	return true


func tiene_estado_mapa(map_key: String) -> bool:
	if not _cargada:
		cargar_db()
	if map_key.is_empty():
		return false
	var mapas: Dictionary = _db.get("mapas", {})
	if not mapas.has(map_key):
		return false
	var entry = mapas[map_key]
	return entry is Dictionary and not (entry as Dictionary).is_empty()


func obtener_estado_mapa(map_key: String) -> Dictionary:
	if not _cargada:
		cargar_db()
	if map_key.is_empty():
		return {}
	var mapas: Dictionary = _db.get("mapas", {})
	if not mapas.has(map_key):
		return {}
	var entry = mapas[map_key]
	if entry is Dictionary:
		return (entry as Dictionary).duplicate(true)
	return {}


func guardar_estado_mapa(map_key: String, datos: Dictionary) -> bool:
	if not _cargada:
		cargar_db()
	if map_key.is_empty() or datos.is_empty():
		return false
	if not _db.has("mapas") or not (_db["mapas"] is Dictionary):
		_db["mapas"] = {}

	var registro := datos.duplicate(true)
	registro["map_key"] = map_key
	registro["ultima_actualizacion_unix"] = int(Time.get_unix_time_from_system())

	(_db["mapas"] as Dictionary)[map_key] = registro
	var ok := guardar_db()
	if ok:
		estado_mapa_guardado.emit(map_key)
	return ok


func actualizar_datos_extra(map_key: String, extra: Dictionary) -> bool:
	if not _cargada:
		cargar_db()
	if map_key.is_empty() or extra.is_empty():
		return false
	var actual := obtener_estado_mapa(map_key)
	var extra_actual: Dictionary = {}
	if actual.has("datos_extra") and actual["datos_extra"] is Dictionary:
		extra_actual = (actual["datos_extra"] as Dictionary).duplicate(true)
	for k in extra.keys():
		extra_actual[k] = extra[k]
	actual["datos_extra"] = extra_actual
	return guardar_estado_mapa(map_key, actual)


func eliminar_estado_mapa(map_key: String) -> bool:
	if not _cargada:
		cargar_db()
	if map_key.is_empty():
		return false
	var mapas: Dictionary = _db.get("mapas", {})
	if not mapas.has(map_key):
		return false
	mapas.erase(map_key)
	var ok := guardar_db()
	if ok:
		estado_mapa_eliminado.emit(map_key)
	return ok


func listar_mapas_guardados() -> Array[Dictionary]:
	if not _cargada:
		cargar_db()
	var resultado: Array[Dictionary] = []
	var mapas: Dictionary = _db.get("mapas", {})
	for k in mapas.keys():
		var entry = mapas[k]
		if entry is Dictionary:
			resultado.append((entry as Dictionary).duplicate(true))
	return resultado


func capturar_y_guardar_desde_escena(
	map_key: String,
	ruta_mapa: String,
	nombre_mapa: String,
	nodo_mapa: Node3D,
	jugador: Node3D,
	vehiculo: Node3D
) -> bool:
	if map_key.is_empty():
		return false

	var estado := obtener_estado_mapa(map_key)
	estado["ruta_mapa"] = ruta_mapa
	estado["nombre_mapa"] = nombre_mapa

	var conduciendo := false
	if is_instance_valid(jugador) and jugador.is_inside_tree():
		var pos_j := jugador.global_position
		if _es_vec3_valido(pos_j):
			conduciendo = bool(jugador.get("_conduciendo")) if "_conduciendo" in jugador else false
			estado["jugador"] = {
				"posicion": [pos_j.x, pos_j.y, pos_j.z],
				"rot_y": float(jugador.rotation.y),
				"conduciendo": conduciendo,
			}

	if is_instance_valid(vehiculo) and vehiculo.is_inside_tree():
		var pos_v := vehiculo.global_position
		var rot_v := vehiculo.global_rotation
		if _es_vec3_valido(pos_v) and _es_vec3_valido(rot_v):
			var modelo_id := str(vehiculo.get_meta("modelo_id", "")).strip_edges()
			if modelo_id.is_empty():
				modelo_id = vehiculo.name.replace("_Prueba", "")
			var veh_dict := {
				"modelo_id": modelo_id,
				"posicion": [pos_v.x, pos_v.y, pos_v.z],
				"rotacion": [rot_v.x, rot_v.y, rot_v.z],
			}
			var inp := get_node_or_null("/root/InputVehiculo")
			if inp and "combustible" in inp:
				var comb := float(inp.get("combustible"))
				if not is_nan(comb) and not is_inf(comb):
					veh_dict["combustible"] = clampf(comb, 0.0, 100.0)
			estado["vehiculo"] = veh_dict

	if is_instance_valid(nodo_mapa):
		var sol := nodo_mapa.find_child("ControladorSolLuna", true, false)
		if sol and "hora_actual" in sol:
			var hora := float(sol.get("hora_actual"))
			if not is_nan(hora) and not is_inf(hora):
				estado["hora_dia"] = clampf(hora, 0.0, 24.0)

	if not estado.has("jugador") and not estado.has("vehiculo"):
		return false

	return guardar_estado_mapa(map_key, estado)


func _es_vec3_valido(v: Vector3) -> bool:
	return (
		not is_nan(v.x) and not is_inf(v.x)
		and not is_nan(v.y) and not is_inf(v.y)
		and not is_nan(v.z) and not is_inf(v.z)
	)
