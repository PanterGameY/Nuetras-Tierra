# ═══════════════════════════════════════════════════════════════════════════════
# sonido_ambiental.gd
# Controlador dinámico de sonido ambiental para mapas de Nuestra Tierra 2.0.
# Modula el audio de aves según hora del día, clima y si el jugador conduce.
# ═══════════════════════════════════════════════════════════════════════════════
class_name SonidoAmbiental
extends Node

const RUTA_AUDIO_AVES_DEFECTO := "res://recursos/ambiente/sonido_ambiental_pajaros.mp3"

@export_group("Audio Ambiental")
@export var audio_aves: AudioStream
@export var bus_audio: StringName = &"Efectos"
@export_range(-40.0, 6.0, 0.5) var volumen_base_db: float = -12.0
@export_range(0.2, 6.0, 0.1) var velocidad_transicion: float = 1.5

@export_group("Modulación Dinámica")
@export_range(-30.0, 0.0, 0.5) var atenuacion_vehiculo_db: float = -5.5
@export_range(-40.0, 0.0, 0.5) var atenuacion_noche_db: float = -26.0
@export_range(-30.0, 0.0, 0.5) var atenuacion_lluvia_db: float = -8.5
@export_range(-40.0, 0.0, 0.5) var atenuacion_tormenta_db: float = -20.0

var _player_aves: AudioStreamPlayer = null
var _controlador_sol: Node = null
var _sistema_clima: Node = null
var _tiempo: float = 0.0
var _volumen_actual_db: float = -45.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_tiempo = randf() * 100.0
	_buscar_sistemas_entorno()
	_inicializar_reproductor()


func _buscar_sistemas_entorno() -> void:
	var raiz := get_parent()
	if not raiz:
		return
	_controlador_sol = raiz.find_child("ControladorSolLuna", true, false)
	_sistema_clima = raiz.find_child("SistemaClima", true, false)


func _inicializar_reproductor() -> void:
	var stream: AudioStream = audio_aves
	if not stream and ResourceLoader.exists(RUTA_AUDIO_AVES_DEFECTO):
		stream = load(RUTA_AUDIO_AVES_DEFECTO) as AudioStream
	if not stream:
		return

	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true

	_player_aves = get_node_or_null("PlayerAves") as AudioStreamPlayer
	if not _player_aves:
		_player_aves = AudioStreamPlayer.new()
		_player_aves.name = "PlayerAves"
		add_child(_player_aves)

	_player_aves.stream = stream
	_player_aves.bus = bus_audio if AudioServer.get_bus_index(bus_audio) != -1 else &"Master"
	_player_aves.volume_db = _volumen_actual_db

	var duracion: float = stream.get_length()
	var inicio: float = randf_range(0.0, maxf(duracion - 5.0, 0.0)) if duracion > 5.0 else 0.0
	_player_aves.play(inicio)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_player_aves):
		return

	_tiempo += delta

	var objetivo_db: float = volumen_base_db
	objetivo_db += _calcular_ajuste_horario()
	objetivo_db += _calcular_ajuste_clima()
	objetivo_db += _calcular_ajuste_vehiculo()
	objetivo_db += sin(_tiempo * 0.17) * 1.1 + sin(_tiempo * 0.07) * 0.7

	_volumen_actual_db = lerpf(_volumen_actual_db, objetivo_db, clampf(delta * velocidad_transicion, 0.0, 1.0))
	_player_aves.volume_db = _volumen_actual_db
	_player_aves.pitch_scale = 1.0 + sin(_tiempo * 0.11) * 0.015

	if not _player_aves.playing and _volumen_actual_db > -55.0:
		_player_aves.play()


func _calcular_ajuste_horario() -> float:
	if not is_instance_valid(_controlador_sol):
		return 0.0
	var hora_val = _controlador_sol.get("hora_actual")
	if hora_val == null:
		return 0.0
	var hora: float = float(hora_val)

	# Amanecer (5:30 - 7:30): transición de noche a coro matutino (+1.5 dB)
	if hora >= 5.5 and hora < 7.5:
		var t: float = (hora - 5.5) / 2.0
		return lerpf(atenuacion_noche_db, 1.5, t)
	# Mañana y tarde (7:30 - 17:30): actividad normal
	if hora >= 7.5 and hora < 17.5:
		return 0.0
	# Atardecer (17:30 - 19:30): transición hacia el silencio nocturno
	if hora >= 17.5 and hora < 19.5:
		var t: float = (hora - 17.5) / 2.0
		return lerpf(0.0, atenuacion_noche_db, t)
	# Noche (19:30 - 5:30)
	return atenuacion_noche_db


func _calcular_ajuste_clima() -> float:
	if not is_instance_valid(_sistema_clima):
		return 0.0
	var clima_val = _sistema_clima.get("clima_actual")
	if clima_val == null:
		return 0.0
	match int(clima_val):
		2: # NUBLADO
			return -2.5
		3: # LLUVIA_LIGERA
			return atenuacion_lluvia_db
		4: # TORMENTA
			return atenuacion_tormenta_db
		_:
			return 0.0


func _calcular_ajuste_vehiculo() -> float:
	var iv := get_node_or_null("/root/InputVehiculo")
	if iv and iv.get("conduciendo") == true:
		return atenuacion_vehiculo_db
	return 0.0
