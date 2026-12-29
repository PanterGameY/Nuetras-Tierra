class_name PantallaCargaMapa
extends CanvasLayer

## PantallaCargaMapa.gd — Pantalla de carga progresiva de mapas (Automotive Glassmorphism).
## Diseñada para bajo consumo de memoria: sin SubViewport 3D ni precargas pesadas.
## Se adjunta a `get_tree().root` para persistir durante la transición
## entre HubEditorMapas y CargadorMapas.

const NOMBRE_NODO := "PantallaCargaMapaActiva"
const RUTA_FUENTE_MODERNIZ := "res://recursos/fonts/Moderniz.otf"
const ESCENA_HUB_MAPAS := "res://mundo/editor_mapas/HubEditorMapas.tscn"

const COLOR_FONDO := Color(0.04, 0.05, 0.06, 0.98)
const COLOR_PANEL := Color(0.06, 0.07, 0.08, 0.94)
const COLOR_CARD := Color(0.09, 0.10, 0.12, 0.90)
const COLOR_BORDE := Color(0.78, 0.81, 0.85, 0.22)
const COLOR_AMBAR := Color(0.88, 0.68, 0.28, 0.95)
const COLOR_VERDE := Color(0.26, 0.84, 0.50, 0.98)
const COLOR_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const COLOR_TEXTO := Color(0.94, 0.95, 0.97, 0.98)
const COLOR_TEXTO_SUAVE := Color(0.74, 0.78, 0.83, 0.88)

const CONSEJOS := [
	"Cargando el mapa por bloques para proteger la memoria del dispositivo.",
	"Usa el freno de motor en descensos prolongados de montaña.",
	"Revisa la presión de tus neumáticos antes de iniciar un viaje largo.",
	"Reduce la velocidad antes de entrar a curvas cerradas o trocha.",
	"Conserva una aceleración constante en terrenos irregulares.",
	"Puedes ajustar la distancia de renderizado desde Configuración si notas lentitud."
]

var _fuente: Font = null
var _fondo: ColorRect = null
var _panel: PanelContainer = null
var _lbl_titulo: Label = null
var _lbl_mapa: Label = null
var _lbl_paso: Label = null
var _lbl_porcentaje: Label = null
var _lbl_estado: Label = null
var _lbl_detalle: Label = null
var _lbl_ram: Label = null
var _lbl_consejo: Label = null
var _barra: ProgressBar = null
var _punto_pulso: Panel = null
var _btn_volver: Button = null
var _cortina: ColorRect = null

var _progreso_objetivo: float = 0.0
var _progreso_visual: float = 0.0
var _tiempo: float = 0.0
var _timer_consejo: float = 0.0
var _timer_ram: float = 0.0
var _indice_consejo: int = 0
var _cerrando: bool = false
var _en_error: bool = false

static func obtener_o_crear(tree: SceneTree, nombre_mapa: String = "") -> PantallaCargaMapa:
	if tree == null or tree.root == null:
		return null
	var existente := tree.root.get_node_or_null(NOMBRE_NODO) as PantallaCargaMapa
	if is_instance_valid(existente) and not existente._cerrando:
		if not nombre_mapa.strip_edges().is_empty():
			existente.establecer_nombre_mapa(nombre_mapa)
		return existente
	var inst := PantallaCargaMapa.new()
	inst.name = NOMBRE_NODO
	tree.root.add_child(inst)
	inst.configurar(nombre_mapa)
	return inst

static func obtener_activa(tree: SceneTree) -> PantallaCargaMapa:
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(NOMBRE_NODO) as PantallaCargaMapa

func _init() -> void:
	layer = 210
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(RUTA_FUENTE_MODERNIZ):
		_fuente = load(RUTA_FUENTE_MODERNIZ) as Font

func configurar(nombre_mapa: String = "") -> void:
	if _fondo != null:
		establecer_nombre_mapa(nombre_mapa)
		return
	_construir_ui(nombre_mapa)
	_animar_entrada()

func _construir_ui(nombre_mapa: String) -> void:
	_fondo = ColorRect.new()
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.color = COLOR_FONDO
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fondo)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1100, 520)
	_panel.add_theme_stylebox_override("panel", _crear_estilo(COLOR_PANEL, COLOR_BORDE, 16, 1, 14))
	center.add_child(_panel)

	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 48)
	mc.add_theme_constant_override("margin_right", 48)
	mc.add_theme_constant_override("margin_top", 40)
	mc.add_theme_constant_override("margin_bottom", 36)
	_panel.add_child(mc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mc.add_child(vb)

	# ── Cabecera ──
	var hbox_top := HBoxContainer.new()
	hbox_top.add_theme_constant_override("separation", 16)
	vb.add_child(hbox_top)

	var vb_titulo := VBoxContainer.new()
	vb_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_titulo.add_theme_constant_override("separation", 6)
	hbox_top.add_child(vb_titulo)

	_lbl_titulo = Label.new()
	_lbl_titulo.text = "CARGANDO MAPA"
	_lbl_titulo.add_theme_font_size_override("font_size", 40)
	_lbl_titulo.add_theme_color_override("font_color", COLOR_TEXTO)
	if _fuente:
		_lbl_titulo.add_theme_font_override("font", _fuente)
	vb_titulo.add_child(_lbl_titulo)

	_lbl_mapa = Label.new()
	var nm := nombre_mapa.strip_edges()
	_lbl_mapa.text = nm.to_upper() if not nm.is_empty() else "PREPARANDO ESCENARIO"
	_lbl_mapa.add_theme_font_size_override("font_size", 22)
	_lbl_mapa.add_theme_color_override("font_color", COLOR_AMBAR)
	if _fuente:
		_lbl_mapa.add_theme_font_override("font", _fuente)
	vb_titulo.add_child(_lbl_mapa)

	var badge_ram := PanelContainer.new()
	badge_ram.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_ram.add_theme_stylebox_override("panel", _crear_estilo(COLOR_CARD, COLOR_BORDE, 10, 1, 4))
	var mc_ram := MarginContainer.new()
	mc_ram.add_theme_constant_override("margin_left", 16)
	mc_ram.add_theme_constant_override("margin_right", 16)
	mc_ram.add_theme_constant_override("margin_top", 8)
	mc_ram.add_theme_constant_override("margin_bottom", 8)
	badge_ram.add_child(mc_ram)
	_lbl_ram = Label.new()
	_lbl_ram.text = "MEMORIA: -- MB"
	_lbl_ram.add_theme_font_size_override("font_size", 16)
	_lbl_ram.add_theme_color_override("font_color", COLOR_TEXTO_SUAVE)
	if _fuente:
		_lbl_ram.add_theme_font_override("font", _fuente)
	mc_ram.add_child(_lbl_ram)
	hbox_top.add_child(badge_ram)

	# ── Separador ──
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = COLOR_BORDE
	vb.add_child(sep)

	# ── Tarjeta central de estado ──
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _crear_estilo(COLOR_CARD, COLOR_BORDE, 12, 1, 6))
	vb.add_child(card)

	var mc_card := MarginContainer.new()
	mc_card.add_theme_constant_override("margin_left", 28)
	mc_card.add_theme_constant_override("margin_right", 28)
	mc_card.add_theme_constant_override("margin_top", 24)
	mc_card.add_theme_constant_override("margin_bottom", 24)
	card.add_child(mc_card)

	var vb_card := VBoxContainer.new()
	vb_card.add_theme_constant_override("separation", 14)
	mc_card.add_child(vb_card)

	var hbox_estado := HBoxContainer.new()
	hbox_estado.add_theme_constant_override("separation", 14)
	vb_card.add_child(hbox_estado)

	_punto_pulso = Panel.new()
	_punto_pulso.custom_minimum_size = Vector2(14, 14)
	_punto_pulso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_dot := StyleBoxFlat.new()
	sb_dot.bg_color = COLOR_AMBAR
	sb_dot.set_corner_radius_all(7)
	_punto_pulso.add_theme_stylebox_override("panel", sb_dot)
	hbox_estado.add_child(_punto_pulso)

	_lbl_estado = Label.new()
	_lbl_estado.text = "INICIALIZANDO CARGA SEGURA..."
	_lbl_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_estado.add_theme_font_size_override("font_size", 24)
	_lbl_estado.add_theme_color_override("font_color", COLOR_AMBAR)
	if _fuente:
		_lbl_estado.add_theme_font_override("font", _fuente)
	hbox_estado.add_child(_lbl_estado)

	_lbl_paso = Label.new()
	_lbl_paso.text = "INICIO"
	_lbl_paso.add_theme_font_size_override("font_size", 18)
	_lbl_paso.add_theme_color_override("font_color", COLOR_TEXTO_SUAVE)
	if _fuente:
		_lbl_paso.add_theme_font_override("font", _fuente)
	hbox_estado.add_child(_lbl_paso)

	_lbl_porcentaje = Label.new()
	_lbl_porcentaje.text = "0%"
	_lbl_porcentaje.custom_minimum_size = Vector2(90, 0)
	_lbl_porcentaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_porcentaje.add_theme_font_size_override("font_size", 28)
	_lbl_porcentaje.add_theme_color_override("font_color", COLOR_TEXTO)
	if _fuente:
		_lbl_porcentaje.add_theme_font_override("font", _fuente)
	hbox_estado.add_child(_lbl_porcentaje)

	_barra = ProgressBar.new()
	_barra.min_value = 0.0
	_barra.max_value = 100.0
	_barra.value = 0.0
	_barra.step = 0.1
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0, 22)
	_barra.add_theme_stylebox_override("background", _crear_estilo(Color(0.05, 0.06, 0.07, 0.95), COLOR_BORDE, 10, 1, 0))
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = COLOR_AMBAR
	sb_fill.set_corner_radius_all(10)
	sb_fill.shadow_color = Color(0.88, 0.68, 0.28, 0.28)
	sb_fill.shadow_size = 8
	_barra.add_theme_stylebox_override("fill", sb_fill)
	vb_card.add_child(_barra)

	_lbl_detalle = Label.new()
	_lbl_detalle.text = "Preparando escena principal en segundo plano..."
	_lbl_detalle.add_theme_font_size_override("font_size", 20)
	_lbl_detalle.add_theme_color_override("font_color", COLOR_TEXTO_SUAVE)
	vb_card.add_child(_lbl_detalle)

	# ── Pie de consejos ──
	var hbox_consejo := HBoxContainer.new()
	hbox_consejo.add_theme_constant_override("separation", 12)
	vb.add_child(hbox_consejo)

	var lbl_tag := Label.new()
	lbl_tag.text = "CONSEJO:"
	lbl_tag.add_theme_font_size_override("font_size", 18)
	lbl_tag.add_theme_color_override("font_color", COLOR_AMBAR)
	if _fuente:
		lbl_tag.add_theme_font_override("font", _fuente)
	hbox_consejo.add_child(lbl_tag)

	_indice_consejo = randi() % CONSEJOS.size()
	_lbl_consejo = Label.new()
	_lbl_consejo.text = CONSEJOS[_indice_consejo]
	_lbl_consejo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_consejo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_consejo.add_theme_font_size_override("font_size", 20)
	_lbl_consejo.add_theme_color_override("font_color", COLOR_TEXTO_SUAVE)
	hbox_consejo.add_child(_lbl_consejo)

	# ── Botón de regreso en caso de error ──
	_btn_volver = Button.new()
	_btn_volver.text = "VOLVER AL HUB DE MAPAS"
	_btn_volver.visible = false
	_btn_volver.custom_minimum_size = Vector2(360, 56)
	_btn_volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _fuente:
		_btn_volver.add_theme_font_override("font", _fuente)
	_btn_volver.add_theme_font_size_override("font_size", 20)
	_btn_volver.add_theme_color_override("font_color", Color.WHITE)
	_btn_volver.add_theme_stylebox_override("normal", _crear_estilo(Color(0.08, 0.09, 0.11, 0.85), COLOR_CRIMSON, 10, 2, 6))
	_btn_volver.add_theme_stylebox_override("hover", _crear_estilo(COLOR_CRIMSON, Color(1, 0.45, 0.42, 1), 10, 2, 8))
	_btn_volver.add_theme_stylebox_override("pressed", _crear_estilo(COLOR_CRIMSON, Color(1, 0.45, 0.42, 1), 10, 2, 4))
	_btn_volver.pressed.connect(func():
		_volver_al_hub()
	)
	vb.add_child(_btn_volver)

	_cortina = ColorRect.new()
	_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cortina.color = Color(0.0, 0.0, 0.0, 1.0)
	_cortina.modulate.a = 0.0
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cortina)

	_actualizar_ram()

func _crear_estilo(fondo: Color, borde: Color, radio: int = 12, grosor: int = 1, sombra: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.set_border_width_all(grosor)
	sb.border_color = borde
	sb.set_corner_radius_all(radio)
	if sombra > 0:
		sb.shadow_color = Color(0, 0, 0, 0.48)
		sb.shadow_size = sombra
		sb.shadow_offset = Vector2(0, 4)
	return sb

func _animar_entrada() -> void:
	if not is_instance_valid(_panel):
		return
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.92, 0.92)
	_panel.pivot_offset = _panel.custom_minimum_size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func establecer_nombre_mapa(nombre: String) -> void:
	if is_instance_valid(_lbl_mapa):
		var nm := nombre.strip_edges()
		_lbl_mapa.text = nm.to_upper() if not nm.is_empty() else "MAPA"

func actualizar_progreso(progreso: float, estado: String, detalle: String = "", paso_texto: String = "") -> void:
	if _cerrando or _en_error:
		return
	_progreso_objetivo = maxf(_progreso_objetivo, clampf(progreso, 0.0, 1.0))
	if is_instance_valid(_lbl_estado) and not estado.is_empty():
		_lbl_estado.text = estado
	if is_instance_valid(_lbl_detalle):
		_lbl_detalle.text = detalle
	if is_instance_valid(_lbl_paso) and not paso_texto.is_empty():
		_lbl_paso.text = paso_texto

func mostrar_error(mensaje: String) -> void:
	_en_error = true
	if is_instance_valid(_lbl_estado):
		_lbl_estado.text = "ERROR AL CARGAR EL MAPA"
		_lbl_estado.add_theme_color_override("font_color", COLOR_CRIMSON)
	if is_instance_valid(_lbl_detalle):
		_lbl_detalle.text = mensaje
	if is_instance_valid(_btn_volver):
		_btn_volver.visible = true

func _volver_al_hub() -> void:
	if is_inside_tree() and ResourceLoader.exists(ESCENA_HUB_MAPAS):
		get_tree().change_scene_to_file(ESCENA_HUB_MAPAS)
	queue_free()

func cargar_escena_con_hilo(ruta_escena: String) -> void:
	if _en_error or _cerrando:
		return
	if not ResourceLoader.exists(ruta_escena):
		mostrar_error("No se encontró la escena del cargador: " + ruta_escena)
		return

	actualizar_progreso(0.03, "CARGANDO MOTOR DEL MAPA", "Solicitando escena en segundo plano...", "FASE 1 / 2")
	var err := ResourceLoader.load_threaded_request(ruta_escena, "", false)
	if err != OK:
		actualizar_progreso(0.12, "CARGANDO MOTOR DEL MAPA", "Cambiando a la escena del mapa...", "FASE 1 / 2")
		await get_tree().process_frame
		get_tree().change_scene_to_file(ruta_escena)
		return

	var prog := []
	while true:
		if not is_inside_tree() or _cerrando:
			return
		var st := ResourceLoader.load_threaded_get_status(ruta_escena, prog)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var p := float(prog[0]) if prog.size() > 0 else 0.0
			actualizar_progreso(0.03 + p * 0.14, "CARGANDO MOTOR DEL MAPA", "Preparando escena y controladores...", "FASE 1 / 2")
			await get_tree().process_frame
		elif st == ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(ruta_escena) as PackedScene
			actualizar_progreso(0.18, "MOTOR LISTO", "Abriendo escenario...", "FASE 2 / 2")
			await get_tree().process_frame
			if packed:
				get_tree().change_scene_to_packed(packed)
			else:
				get_tree().change_scene_to_file(ruta_escena)
			return
		else:
			mostrar_error("No se pudo cargar la escena del cargador (estado %d)." % st)
			return

func finalizar_y_ocultar() -> void:
	if _cerrando:
		return
	_cerrando = true
	_progreso_objetivo = 1.0
	_progreso_visual = 1.0
	if is_instance_valid(_barra):
		_barra.value = 100.0
		var sb_ok := StyleBoxFlat.new()
		sb_ok.bg_color = COLOR_VERDE
		sb_ok.set_corner_radius_all(10)
		_barra.add_theme_stylebox_override("fill", sb_ok)
	if is_instance_valid(_lbl_porcentaje):
		_lbl_porcentaje.text = "100%"
	if is_instance_valid(_lbl_estado):
		_lbl_estado.text = "MAPA LISTO — ENTRANDO A RUTA"
		_lbl_estado.add_theme_color_override("font_color", COLOR_VERDE)
	if is_instance_valid(_lbl_detalle):
		_lbl_detalle.text = "Todo está preparado. ¡Buen viaje!"
	if is_instance_valid(_lbl_paso):
		_lbl_paso.text = "COMPLETADO"

	if not is_inside_tree():
		queue_free()
		return

	await get_tree().create_timer(0.10).timeout
	var tw := create_tween()
	tw.tween_property(_cortina, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		if is_instance_valid(_fondo):
			_fondo.visible = false
	)
	tw.tween_interval(0.08)
	tw.tween_property(_cortina, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		queue_free()
	)

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_tiempo += dt

	if is_instance_valid(_punto_pulso) and not _cerrando and not _en_error:
		_punto_pulso.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_tiempo * 5.0))

	_progreso_visual = move_toward(_progreso_visual, _progreso_objetivo, dt * 1.8)
	if is_instance_valid(_barra):
		_barra.value = _progreso_visual * 100.0
	if is_instance_valid(_lbl_porcentaje):
		_lbl_porcentaje.text = "%d%%" % roundi(_progreso_visual * 100.0)

	_timer_consejo += dt
	if _timer_consejo >= 5.0 and is_instance_valid(_lbl_consejo) and not _cerrando:
		_timer_consejo = 0.0
		_indice_consejo = (_indice_consejo + 1) % CONSEJOS.size()
		var tw_c := create_tween()
		tw_c.tween_property(_lbl_consejo, "modulate:a", 0.0, 0.16)
		tw_c.tween_callback(func():
			if is_instance_valid(_lbl_consejo):
				_lbl_consejo.text = CONSEJOS[_indice_consejo]
		)
		tw_c.tween_property(_lbl_consejo, "modulate:a", 1.0, 0.22)

	_timer_ram += dt
	if _timer_ram >= 0.4:
		_timer_ram = 0.0
		_actualizar_ram()

func _actualizar_ram() -> void:
	if not is_instance_valid(_lbl_ram):
		return
	var mem_bytes: float = float(Performance.get_monitor(Performance.MEMORY_STATIC))
	var mem_mb: float = mem_bytes / 1048576.0
	_lbl_ram.text = "RAM: %.0f MB" % mem_mb
