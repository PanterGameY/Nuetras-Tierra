# punto_compuerta_vehiculo.gd - Detecta toque/clic 2D y 3D sobre los puntos de capó y baúl
extends Area3D

var callback: Callable = Callable()
var nodo_punto: Node3D = null
var nodo_texto: Node3D = null
var vehiculo: Node3D = null
var radio_px: float = 115.0
var _ultimo_toggle_ms: int = 0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	input_ray_pickable = true
	monitoring = false
	monitorable = false


func _input(event: InputEvent) -> void:
	if not is_instance_valid(nodo_punto) or not nodo_punto.visible:
		return
	if is_instance_valid(vehiculo) and vehiculo.get("activo") == true:
		return

	var click_pos := Vector2(-1.0, -1.0)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		click_pos = event.position
	elif event is InputEventScreenTouch and event.is_pressed():
		click_pos = event.position

	if click_pos == Vector2(-1.0, -1.0):
		return

	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if not is_instance_valid(cam):
		return

	var screen_center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var captured: bool = (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)

	for objetivo in [nodo_punto, nodo_texto]:
		if is_instance_valid(objetivo) and not cam.is_position_behind(objetivo.global_position):
			var sp := cam.unproject_position(objetivo.global_position)
			if click_pos.distance_to(sp) <= radio_px or (captured and screen_center.distance_to(sp) <= radio_px):
				get_viewport().set_input_as_handled()
				_disparar_con_debounce()
				return


func _input_event(_camera: Camera3D, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not is_instance_valid(nodo_punto) or not nodo_punto.visible:
		return
	if is_instance_valid(vehiculo) and vehiculo.get("activo") == true:
		return
	var valido: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or (event is InputEventScreenTouch and event.is_pressed())
	if valido:
		get_viewport().set_input_as_handled()
		_disparar_con_debounce()


func _disparar_con_debounce() -> void:
	var ahora := Time.get_ticks_msec()
	if ahora - _ultimo_toggle_ms < 250:
		return
	_ultimo_toggle_ms = ahora
	if callback.is_valid():
		callback.call()
