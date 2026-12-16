extends Node3D
class_name BaseMensajero

# ═══════════════════════════════════════════════════════════════════════
# BaseMensajero.gd — Controlador de Áreas y Diálogos de la Oficina de Correos
# ═══════════════════════════════════════════════════════════════════════

@export_group("Nodos de Referencia")
## Ruta al nodo principal que tiene el script Mensajero.gd
@export var mensajero_node: Node3D = null
## Area3D para el spawn y retorno físico del vehículo de reparto
@export var area_vehiculo: Area3D = null
## Area3D para hablar con el NPC encargado
@export var area_dialogo: Area3D = null
## MeshInstance3D de la recepcionista para mostrar el diálogo flotante y recibir la tableta
@export var recepcionista_mesh: MeshInstance3D = null

@export_group("Diálogos")
@export var dialogo_ofrecer_trabajo: Resource = null
@export var dialogo_trabajo_activo: Resource = null
@export var dialogo_cobrar_trabajo: Resource = null

# Estado
var jugador_cerca: Node3D = null
var tableta_entregada: bool = false
var label_recepcionista: Label3D = null
var _recepcion_cl: CanvasLayer = null
var _recepcion_btn: Button = null

# UI interna
var _canvas_layer: CanvasLayer = null
var _ui_box: PanelContainer = null
var _text_label: RichTextLabel = null
var _buttons_box: BoxContainer = null
var _mesh_estacionamiento: MeshInstance3D = null
var _lbl_estacionamiento: Label3D = null

func _ready() -> void:
	if not mensajero_node:
		mensajero_node = get_node_or_null("Mensajero")
		if not mensajero_node and get_parent():
			mensajero_node = get_parent().get_node_or_null("Mensajero")

	# Crear marca visual en el suelo y Label3D flotante sobre el area_dialogo
	if area_dialogo:
		area_dialogo.body_entered.connect(_on_dialogo_body_entered)
		area_dialogo.body_exited.connect(_on_dialogo_body_exited)
		
		# 1. Label3D flotante
		var label3d = Label3D.new()
		label3d.text = "RECEPCION MENSAJERIA"
		label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label3d.font_size = 56
		label3d.outline_size = 14
		label3d.modulate = Color(0.92, 0.74, 0.32)
		label3d.position = Vector3(0, 2.2, 0)
		area_dialogo.add_child(label3d)
		
		# 2. Marca ámbar instrumental circular en el suelo
		var visual_floor = MeshInstance3D.new()
		var ring = CylinderMesh.new()
		ring.top_radius = 1.3
		ring.bottom_radius = 1.3
		ring.height = 0.03
		ring.radial_segments = 32
		
		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.88, 0.68, 0.28, 0.42)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.88, 0.68, 0.28)
		mat.emission_energy_multiplier = 2.0
		
		visual_floor.mesh = ring
		visual_floor.material_override = mat
		visual_floor.position = Vector3(0.0, -0.95, 0.0)
		area_dialogo.add_child(visual_floor)

	if area_vehiculo:
		area_vehiculo.body_entered.connect(_on_vehiculo_body_entered)
		area_vehiculo.body_exited.connect(_on_vehiculo_body_exited)
		_crear_visual_estacionamiento()


func _es_jugador_local(body: Node) -> bool:
	if not is_instance_valid(body) or not body.is_in_group("jugador"):
		return false
	if multiplayer and multiplayer.has_multiplayer_peer():
		return body.is_multiplayer_authority()
	return true


func _crear_visual_estacionamiento() -> void:
	if not area_vehiculo:
		return
	_mesh_estacionamiento = MeshInstance3D.new()
	_mesh_estacionamiento.name = "VisualEstacionamiento"
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.4, 6.0)
	_mesh_estacionamiento.mesh = plane
	_mesh_estacionamiento.position = Vector3(0.0, -0.96, 0.0)

	var shader_res = load("res://shaders/marco_zona_suelo.gdshader")
	if shader_res:
		var mat := ShaderMaterial.new()
		mat.shader = shader_res
		mat.set_shader_parameter("line_color", Color(0.88, 0.68, 0.28, 0.92))
		mat.set_shader_parameter("line_thickness", 0.06)
		mat.set_shader_parameter("corner_radius", 0.15)
		mat.set_shader_parameter("trail_speed", 2.5)
		mat.set_shader_parameter("pulse_speed", 1.8)
		mat.set_shader_parameter("es_circulo", false)
		_mesh_estacionamiento.material_override = mat
	else:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.88, 0.68, 0.28, 0.45)
		_mesh_estacionamiento.material_override = mat
	area_vehiculo.add_child(_mesh_estacionamiento)

	_lbl_estacionamiento = Label3D.new()
	_lbl_estacionamiento.text = "P · ESTACIONAMIENTO REPARTO"
	_lbl_estacionamiento.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl_estacionamiento.font_size = 48
	_lbl_estacionamiento.outline_size = 12
	_lbl_estacionamiento.modulate = Color(0.92, 0.74, 0.32)
	_lbl_estacionamiento.position = Vector3(0.0, 1.8, 0.0)
	area_vehiculo.add_child(_lbl_estacionamiento)


func _actualizar_color_estacionamiento(estacionado: bool) -> void:
	var col := Color(0.20, 0.85, 0.35, 0.95) if estacionado else Color(0.88, 0.68, 0.28, 0.92)
	if is_instance_valid(_mesh_estacionamiento) and _mesh_estacionamiento.material_override is ShaderMaterial:
		(_mesh_estacionamiento.material_override as ShaderMaterial).set_shader_parameter("line_color", col)
	if is_instance_valid(_lbl_estacionamiento):
		_lbl_estacionamiento.modulate = col
		_lbl_estacionamiento.text = "VEHICULO ESTACIONADO" if estacionado else "P · ESTACIONAMIENTO REPARTO"

func _on_dialogo_body_entered(body: Node3D) -> void:
	if _es_jugador_local(body):
		jugador_cerca = body
		
		# Evitar abrir automáticamente el diálogo si el jugador está ocupado cargando o en ruta de entrega
		if is_instance_valid(mensajero_node):
			var estado = mensajero_node.get("estado_actual")
			if estado == 1 or estado == 3: # CARGANDO (1) o ENTREGANDO (3)
				return
				
		_mostrar_opciones_dialogo()

func _on_dialogo_body_exited(body: Node3D) -> void:
	if body == jugador_cerca:
		jugador_cerca = null
		_cerrar_dialogo()

func _on_vehiculo_body_entered(body: Node3D) -> void:
	if not is_instance_valid(mensajero_node):
		return
		
	var vehiculo_trabajo = mensajero_node.get("vehiculo_instanciado")
	var estado_actual = mensajero_node.get("estado_actual")
	
	if body == vehiculo_trabajo:
		_actualizar_color_estacionamiento(true)
		if estado_actual == 4 and mensajero_node.has_method("_mostrar_notificacion"):
			mensajero_node.call("_mostrar_notificacion", "Vehiculo estacionado. Baja del vehiculo y reclama tu pago en Recepcion.")


func _on_vehiculo_body_exited(body: Node3D) -> void:
	if not is_instance_valid(mensajero_node):
		return
	var vehiculo_trabajo = mensajero_node.get("vehiculo_instanciado")
	if body == vehiculo_trabajo:
		_actualizar_color_estacionamiento(false)


# ─── Lógica de Diálogos y UI ────────────────────────────────────────────

func _mostrar_opciones_dialogo() -> void:
	if not jugador_cerca or not is_instance_valid(mensajero_node):
		return

	var estado = mensajero_node.get("estado_actual")
	
	# Si el jugador está viendo la cinemática de inicio, no interrumpir ni mostrar diálogos automáticos
	if jugador_cerca and jugador_cerca.has_meta("cinematic_active") and jugador_cerca.get_meta("cinematic_active") == true:
		return

	var npc_nombre = "JEFE DE LOGISTICA"
	var texto_dialogo = ""
	var opciones = []

	match estado:
		0: # INACTIVO
			texto_dialogo = "Centro de despacho listo. Inicia tu turno de reparto."
			opciones = [
				{"texto": "COMENZAR A TRABAJAR", "accion": "iniciar_aleatorio"},
				{"texto": "DE QUE TRATA EL TRABAJO", "accion": "info_trabajo"}
			]
		1: # CARGANDO
			var total = mensajero_node.get("total_entregas_mision")
			var cargadas = mensajero_node.get("cajas_cargadas")
			texto_dialogo = "Carga en progreso: %d / %d cajas en tu vehiculo." % [cargadas, total]
			opciones = [
				{"texto": "CONTINUAR", "accion": "cerrar"},
				{"texto": "CANCELAR RUTA (-$ 15.000)", "accion": "cancelar"}
			]
		2: # LISTO_PARA_PARTIR
			texto_dialogo = "Cargamento completo y asegurado en el vehiculo. Confirmar salida?"
			opciones = [
				{"texto": "CONFIRMAR SALIDA", "accion": "confirmar_salida"},
				{"texto": "ESPERAR", "accion": "cerrar"}
			]
		3: # ENTREGANDO
			texto_dialogo = "Tienes entregas pendientes en el GPS."
			opciones = [
				{"texto": "SEGUIR RUTA", "accion": "cerrar"},
				{"texto": "CANCELAR RUTA (-$ 15.000)", "accion": "cancelar"}
			]
		4: # RETORNANDO
			texto_dialogo = "Todas las entregas completadas. Reclama tu pago."
			opciones = [
				{"texto": "RECLAMAR PAGO", "accion": "cobrar"},
				{"texto": "CERRAR", "accion": "cerrar"}
			]

	_dibujar_interfaz_dialogo(npc_nombre, texto_dialogo, opciones)

func _dibujar_interfaz_dialogo(nombre_npc: String, mensaje: String, opciones: Array) -> void:
	_cerrar_dialogo()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var font_path = "res://recursos/fonts/Moderniz.otf"
	var moderniz: Font = load(font_path) if ResourceLoader.exists(font_path) else null

	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 120
	add_child(_canvas_layer)

	var backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.04, 0.52)
	_canvas_layer.add_child(backdrop)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas_layer.add_child(center)

	_ui_box = PanelContainer.new()
	_ui_box.custom_minimum_size = Vector2(1120, 680)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.07, 0.08, 0.92)
	bg_style.set_border_width_all(1)
	bg_style.border_color = Color(0.78, 0.81, 0.85, 0.24)
	bg_style.set_corner_radius_all(16)
	bg_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	bg_style.shadow_size = 22
	bg_style.content_margin_left = 36
	bg_style.content_margin_right = 36
	bg_style.content_margin_top = 30
	bg_style.content_margin_bottom = 30
	_ui_box.add_theme_stylebox_override("panel", bg_style)
	center.add_child(_ui_box)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 20)
	_ui_box.add_child(main_vbox)

	# Header
	var header_hb = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 16)
	main_vbox.add_child(header_hb)

	var npc_name_lbl = Label.new()
	npc_name_lbl.text = nombre_npc.to_upper()
	npc_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_name_lbl.add_theme_font_size_override("font_size", 40)
	npc_name_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	if moderniz:
		npc_name_lbl.add_theme_font_override("font", moderniz)
	header_hb.add_child(npc_name_lbl)

	var badge = PanelContainer.new()
	var sb_b = StyleBoxFlat.new()
	sb_b.bg_color = Color(0.88, 0.68, 0.28, 0.14)
	sb_b.set_border_width_all(1)
	sb_b.border_color = Color(0.88, 0.68, 0.28, 0.92)
	sb_b.set_corner_radius_all(8)
	sb_b.content_margin_left = 16; sb_b.content_margin_right = 16
	sb_b.content_margin_top = 8; sb_b.content_margin_bottom = 8
	badge.add_theme_stylebox_override("panel", sb_b)
	var badge_lbl = Label.new()
	badge_lbl.text = "MENSAJERIA · DESPACHO"
	badge_lbl.add_theme_font_size_override("font_size", 18)
	badge_lbl.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	if moderniz:
		badge_lbl.add_theme_font_override("font", moderniz)
	badge.add_child(badge_lbl)
	header_hb.add_child(badge)

	var btn_x = _crear_boton_glass("X", true, moderniz)
	btn_x.custom_minimum_size = Vector2(56, 48)
	btn_x.add_theme_font_size_override("font_size", 22)
	btn_x.pressed.connect(dialog_accion_cerrar)
	header_hb.add_child(btn_x)

	var sep = HSeparator.new()
	sep.modulate = Color(0.78, 0.81, 0.85, 0.22)
	main_vbox.add_child(sep)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.add_theme_color_override("default_color", Color(0.84, 0.87, 0.91, 0.95))
	_text_label.add_theme_font_size_override("normal_font_size", 26)
	if moderniz:
		_text_label.add_theme_font_override("normal_font", moderniz)
	_text_label.text = mensaje
	main_vbox.add_child(_text_label)

	var options_vbox = VBoxContainer.new()
	options_vbox.add_theme_constant_override("separation", 14)
	options_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(options_vbox)
	_buttons_box = options_vbox

	for opcion in opciones:
		var action: String = str(opcion["accion"])
		var es_cerrar := action in ["cerrar", "cancelar", "mostrar_bienvenida"]
		var btn = _crear_boton_glass(str(opcion["texto"]), es_cerrar, moderniz)
		btn.custom_minimum_size = Vector2(0, 74)
		btn.add_theme_font_size_override("font_size", 26)

		if action == "iniciar":
			btn.pressed.connect(dialog_accion_iniciar)
		elif action == "iniciar_aleatorio":
			btn.pressed.connect(dialog_accion_iniciar_aleatoria)
		elif action == "info_trabajo":
			btn.pressed.connect(dialog_accion_info_trabajo)
		elif action == "confirmar_salida":
			btn.pressed.connect(dialog_accion_confirmar_salida)
		elif action == "cobrar":
			btn.pressed.connect(dialog_accion_cobrar)
		elif action == "cancelar":
			btn.pressed.connect(dialog_accion_cancelar)
		elif action == "cerrar":
			btn.pressed.connect(dialog_accion_cerrar)
		elif action == "mostrar_bienvenida":
			btn.pressed.connect(_mostrar_opciones_dialogo)

		options_vbox.add_child(btn)

	_animar_entrada_modal(backdrop, _ui_box)


func _crear_boton_glass(texto: String, es_rojo: bool, fuente: Font) -> Button:
	var btn = Button.new()
	btn.text = texto
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	if fuente:
		btn.add_theme_font_override("font", fuente)

	var acento := Color(0.78, 0.28, 0.26, 0.95) if es_rojo else Color(0.88, 0.68, 0.28, 0.92)
	var sb_n = StyleBoxFlat.new()
	sb_n.bg_color = Color(0.08, 0.09, 0.11, 0.78)
	sb_n.set_border_width_all(1)
	sb_n.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb_n.set_corner_radius_all(10)
	sb_n.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb_n.shadow_size = 5

	var sb_h = sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.14, 0.16, 0.19, 0.92)
	sb_h.border_color = acento

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	return btn


func _animar_entrada_modal(backdrop: ColorRect, panel: PanelContainer) -> void:
	backdrop.modulate.a = 0.0
	panel.modulate.a = 0.0
	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(backdrop, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ─── Eventos de Botones ─────────────────────────────────────────────────
func dialog_accion_info_trabajo() -> void:
	var resumen := "1. Recoge las cajas en la zona de carga y subelas a tu vehiculo.\n2. Sigue el GPS hasta cada casa y entrega la caja en la puerta.\n3. Al completar las paradas asignadas, regresa a la fabrica para cobrar."
	var opciones = [
		{"texto": "COMENZAR A TRABAJAR", "accion": "iniciar_aleatorio"},
		{"texto": "VOLVER", "accion": "mostrar_bienvenida"}
	]
	_dibujar_interfaz_dialogo("TRABAJO DE MENSAJERO", resumen, opciones)

func dialog_accion_iniciar_aleatoria() -> void:
	if is_instance_valid(mensajero_node):
		mensajero_node.set("min_entregas_por_ruta", 2)
		mensajero_node.set("max_entregas_por_ruta", 6)
	dialog_accion_iniciar()

func dialog_accion_iniciar() -> void:
	_cerrar_dialogo()
	if is_instance_valid(mensajero_node):
		if area_vehiculo:
			mensajero_node.set("spawn_vehiculo_posicion", area_vehiculo.global_position)
			mensajero_node.set("base_posicion", area_vehiculo.global_position)
		if mensajero_node.has_method("iniciar_trabajo"):
			mensajero_node.call("iniciar_trabajo")

func dialog_accion_cobrar() -> void:
	if is_instance_valid(mensajero_node) and mensajero_node.has_method("terminar_y_cobrar"):
		mensajero_node.call("terminar_y_cobrar")
		dialog_accion_cerrar()

func dialog_accion_confirmar_salida() -> void:
	if is_instance_valid(mensajero_node) and mensajero_node.has_method("confirmar_salida_ruta"):
		mensajero_node.call("confirmar_salida_ruta")
		dialog_accion_cerrar()

func dialog_accion_cancelar() -> void:
	if is_instance_valid(mensajero_node) and mensajero_node.has_method("cancelar_trabajo"):
		mensajero_node.call("cancelar_trabajo")
		_cerrar_dialogo() # Esto ya no bloquea el mouse
		_dibujar_interfaz_dialogo("JEFE DE LOGISTICA", "Ruta cancelada. Se descontaron $ 15.000 de tu pago. La proxima, piensalo dos veces antes de arrancar.", [
			{"texto": "Entendido, Jefe.", "accion": "cerrar"}
		])

func dialog_accion_cerrar() -> void:
	_cerrar_dialogo()


func _cerrar_dialogo() -> void:
	if is_instance_valid(_canvas_layer):
		_canvas_layer.queue_free()
	
	_canvas_layer = null
	_ui_box = null
	_text_label = null
	_buttons_box = null

func _exit_tree() -> void:
	_cerrar_dialogo()

# ─── Helpers ────────────────────────────────────────────────────────────

func _quitar_tildes(texto: String) -> String:
	var reemplazos = {
		"a": "a", "e": "e", "i": "i", "o": "o", "u": "u",
		"A": "A", "E": "E", "I": "I", "O": "O", "U": "U",
		"n": "n", "N": "N"
	}
	var resultado = texto
	for original in reemplazos:
		resultado = resultado.replace(original, reemplazos[original])
	return resultado

# ─── Recepcionista & Tableta Handover ───────────────────────────────────

func _process(delta: float) -> void:
	if recepcionista_mesh:
		var player = _find_player()
		if player:
			var dist = player.global_position.distance_to(recepcionista_mesh.global_position)
			if dist < 2.0:
				jugador_cerca = player
				_actualizar_dialogo_recepcionista(true)
			else:
				_actualizar_dialogo_recepcionista(false)

func _actualizar_dialogo_recepcionista(cerca: bool) -> void:
	if not cerca:
		if is_instance_valid(label_recepcionista):
			label_recepcionista.visible = false
		_ocultar_boton_recepcion()
		return

	# Asegurar que el Label3D exista sobre la recepcionista
	if not is_instance_valid(label_recepcionista):
		label_recepcionista = Label3D.new()
		label_recepcionista.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label_recepcionista.font_size = 24
		label_recepcionista.outline_size = 6
		label_recepcionista.modulate = Color(1.0, 0.9, 0.2) # Amarillo/oro agradable
		# Posicionarlo flotando por encima del mesh de la recepcionista
		label_recepcionista.position = Vector3(0, 1.15, 0)
		label_recepcionista.autowrap_mode = TextServer.AUTOWRAP_WORD
		label_recepcionista.width = 300.0
		recepcionista_mesh.add_child(label_recepcionista)

	label_recepcionista.visible = true

	if not tableta_entregada:
		label_recepcionista.text = "RECEPCIONISTA:\nHola, conductor. Toma, te entrego esta tableta de reparto para que veas tus destinos y el GPS.\nRecuerda posicionarla en el vehiculo."
		
		# Mostrar botón en pantalla para móviles
		_mostrar_boton_recepcion()
		
		# Leer interacción de teclado como fallback
		if Input.is_key_pressed(KEY_E) or Input.is_action_just_pressed("ui_accept"):
			tableta_entregada = true
			_entregar_tableta_a_jugador()
			_ocultar_boton_recepcion()
	else:
		label_recepcionista.text = "RECEPCIONISTA:\nListo, ya tienes la tableta.\nLlevala a tu vehiculo para activar el GPS."
		_ocultar_boton_recepcion()

func _mostrar_boton_recepcion() -> void:
	if not is_instance_valid(_recepcion_btn):
		_recepcion_cl = CanvasLayer.new()
		_recepcion_cl.layer = 110
		add_child(_recepcion_cl)
		
		_recepcion_btn = Button.new()
		_recepcion_btn.text = "RECIBIR TABLETA"
		_recepcion_btn.custom_minimum_size = Vector2(280, 90)
		
		# Centrado inferior
		_recepcion_btn.anchor_left = 0.5
		_recepcion_btn.anchor_right = 0.5
		_recepcion_btn.anchor_top = 0.75
		_recepcion_btn.anchor_bottom = 0.75
		_recepcion_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_recepcion_btn.grow_vertical = Control.GROW_DIRECTION_BOTH
		
		var sb_n = StyleBoxFlat.new()
		sb_n.bg_color = Color(0.0, 0.65, 0.85, 0.9)
		sb_n.border_width_bottom = 4
		sb_n.border_color = Color(0.0, 0.45, 0.65, 1.0)
		sb_n.corner_radius_top_left = 16
		sb_n.corner_radius_top_right = 16
		sb_n.corner_radius_bottom_left = 16
		sb_n.corner_radius_bottom_right = 16
		
		var sb_p = sb_n.duplicate()
		sb_p.bg_color = Color(0.0, 0.45, 0.65, 1.0)
		
		_recepcion_btn.add_theme_stylebox_override("normal", sb_n)
		_recepcion_btn.add_theme_stylebox_override("hover", sb_n)
		_recepcion_btn.add_theme_stylebox_override("pressed", sb_p)
		_recepcion_btn.add_theme_color_override("font_color", Color.WHITE)
		_recepcion_btn.add_theme_font_size_override("font_size", 28)
		
		var font_path = "res://recursos/fonts/Moderniz.otf"
		if ResourceLoader.exists(font_path):
			_recepcion_btn.add_theme_font_override("font", load(font_path))
			
		_recepcion_btn.pressed.connect(func():
			tableta_entregada = true
			_entregar_tableta_a_jugador()
			_ocultar_boton_recepcion()
		)
		_recepcion_cl.add_child(_recepcion_btn)

func _ocultar_boton_recepcion() -> void:
	if is_instance_valid(_recepcion_cl):
		_recepcion_cl.queue_free()
	_recepcion_cl = null
	_recepcion_btn = null

func _entregar_tableta_a_jugador() -> void:
	if jugador_cerca:
		var tableta_scene = load("res://modelos3d/inventario/tableta.tscn")
		if tableta_scene:
			var tableta_instance = tableta_scene.instantiate()
			tableta_instance.name = "tableta" # Asegurar nombre para matching
			
			if inventario_has_room_and_added(jugador_cerca, tableta_instance):
				# Ocultarla físicamente
				tableta_instance.visible = false
				
				if is_instance_valid(mensajero_node) and mensajero_node.has_method("_mostrar_notificacion"):
					mensajero_node.call("_mostrar_notificacion", "Has recibido la Tableta de Reparto. Abre tu Inventario para verla.")

func inventario_has_room_and_added(player: Node, item: Node3D) -> bool:
	var inv = player.get("inventario")
	if inv and inv.has_method("agregar_item"):
		var added = inv.call("agregar_item", item.name, item)
		if added:
			if item.get_parent():
				item.get_parent().remove_child(item)
			player.get_tree().current_scene.add_child(item)
			return true
	return false

func _find_player() -> Node3D:
	if jugador_cerca:
		return jugador_cerca
	var p = get_tree().get_first_node_in_group("jugador")
	if p:
		return p as Node3D
	return _find_player_recursive(get_tree().root)

func _find_player_recursive(node: Node) -> Node3D:
	if node.name.to_lower().contains("jugador") or node.name.to_lower().contains("player"):
		if node is CharacterBody3D:
			return node as Node3D
	for child in node.get_children():
		var res = _find_player_recursive(child)
		if res:
			return res
	return null
