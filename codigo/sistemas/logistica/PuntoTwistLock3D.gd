extends Node3D
class_name PuntoTwistLock3D

## Punto 3D diegético de Twist-Lock (mismo estilo circular glassmorphic que
## CONDUCIR y CONECTAR MANGUERAS).
## - Pendiente de bloquear: aro ROJO + texto "BLOQUEAR".
## - Al tocarlo: texto vacío ("") + aro VERDE.
## - En descarga (soltar): aro ROJO + texto "DESBLOQUEAR" -> al tocarlo: "" + VERDE.

signal estado_cambiado(punto: PuntoTwistLock3D, bloqueado: bool)

const RUTA_FUENTE := "res://recursos/fonts/Moderniz.otf"
const SFX_LOCK := "res://recursos/sonidos_vehiculo/efectos/golpe_metal.mp3"

const COL_ROJO := Color(0.88, 0.22, 0.20, 0.95)
const COL_VERDE := Color(0.18, 0.88, 0.36, 0.95)
const COL_CENTRO := Color(0.06, 0.07, 0.09, 0.88)

var bloqueado: bool = false
var modo_descarga: bool = false # false = bloquear | true = desbloquear

var _sprite: Sprite3D = null
var _label: Label3D = null
var _tex_rojo: ImageTexture = null
var _tex_verde: ImageTexture = null
var _cooldown: float = 0.0
var _t_anim: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	_tex_rojo = _generar_tex_aro(COL_ROJO)
	_tex_verde = _generar_tex_aro(COL_VERDE)
	_base_y = position.y

	_sprite = Sprite3D.new()
	_sprite.name = "AroTwistLock"
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.no_depth_test = true
	_sprite.render_priority = 11
	_sprite.shaded = false
	_sprite.pixel_size = 0.0052
	_sprite.texture = _tex_rojo
	add_child(_sprite)

	_label = Label3D.new()
	_label.name = "LabelTwistLock"
	_label.text = "BLOQUEAR"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 12
	_label.shaded = false
	_label.font_size = 34
	_label.outline_size = 8
	_label.outline_modulate = Color(0.04, 0.04, 0.06, 0.95)
	_label.modulate = Color(0.96, 0.92, 0.88, 1.0)
	_label.position = Vector3(0.0, 0.34, 0.0)
	if ResourceLoader.exists(RUTA_FUENTE):
		_label.font = load(RUTA_FUENTE)
	add_child(_label)

	_actualizar_visual()


func configurar_modo_descarga(en_descarga: bool) -> void:
	modo_descarga = en_descarga
	_actualizar_visual()


func _actualizar_visual() -> void:
	if not is_instance_valid(_sprite) or not is_instance_valid(_label):
		return
	if not modo_descarga:
		# Fase de carga: rojo "BLOQUEAR" -> al oprimir verde ""
		if bloqueado:
			_sprite.texture = _tex_verde
			_label.text = ""
		else:
			_sprite.texture = _tex_rojo
			_label.text = "BLOQUEAR"
	else:
		# Fase de descarga: rojo "DESBLOQUEAR" -> al oprimir verde ""
		if bloqueado:
			_sprite.texture = _tex_rojo
			_label.text = "DESBLOQUEAR"
		else:
			_sprite.texture = _tex_verde
			_label.text = ""


func _generar_tex_aro(col_borde: Color) -> ImageTexture:
	var tam := 96
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2((tam - 1) * 0.5, (tam - 1) * 0.5)
	for y in range(tam):
		for x in range(tam):
			var d := Vector2(x, y).distance_to(c)
			if d <= 42.0:
				if d >= 32.0:
					img.set_pixel(x, y, col_borde)
				else:
					img.set_pixel(x, y, COL_CENTRO)
	return ImageTexture.create_from_image(img)


func _obtener_jugador_a_pie() -> Node3D:
	if not get_tree():
		return null
	for j in get_tree().get_nodes_in_group("jugador"):
		if j is Node3D and is_instance_valid(j):
			if j.get("_conduciendo") == true or j.get("esta_conduciendo") == true:
				return null
			return j as Node3D
	return null


func _necesita_accion() -> bool:
	return (not bloqueado) if not modo_descarga else bloqueado


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	_t_anim += delta

	var jug := _obtener_jugador_a_pie()
	if not is_instance_valid(jug):
		visible = false
		return

	var dist := jug.global_position.distance_to(global_position)
	visible = dist <= 12.0
	if visible:
		position.y = _base_y + sin(_t_anim * 3.0) * 0.025


func _input(event: InputEvent) -> void:
	if not visible or _cooldown > 0.0 or not _necesita_accion():
		return
	var click_pos := Vector2(-1, -1)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		click_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		click_pos = event.position
	if click_pos == Vector2(-1, -1):
		return

	var jug := _obtener_jugador_a_pie()
	if not is_instance_valid(jug) or jug.global_position.distance_to(global_position) > 3.6:
		return

	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if not is_instance_valid(cam) or cam.is_position_behind(global_position):
		return
	var sp := cam.unproject_position(global_position)
	if click_pos.distance_to(sp) <= 78.0:
		get_viewport().set_input_as_handled()
		activar_punto()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _cooldown > 0.0 or not _necesita_accion():
		return
	if event.is_action_pressed("interactuar"):
		var jug := _obtener_jugador_a_pie()
		if is_instance_valid(jug) and jug.global_position.distance_to(global_position) <= 2.8:
			get_viewport().set_input_as_handled()
			activar_punto()


func activar_punto() -> void:
	_cooldown = 0.25
	bloqueado = not modo_descarga
	_actualizar_visual()
	_reproducir_sonido_lock()

	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE * 1.25, 0.09)
	tw.tween_property(self, "scale", Vector3.ONE * 0.90, 0.16)

	estado_cambiado.emit(self, bloqueado)


func _reproducir_sonido_lock() -> void:
	if not ResourceLoader.exists(SFX_LOCK):
		return
	var asp := AudioStreamPlayer3D.new()
	asp.stream = load(SFX_LOCK) as AudioStream
	asp.volume_db = -1.0
	asp.unit_size = 8.0
	add_child(asp)
	asp.play()
	asp.finished.connect(asp.queue_free)
