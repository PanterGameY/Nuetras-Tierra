extends Control

# ═══════════════════════════════════════════════════════════════════════
# pase_elite.gd — Pase Élite (membresía + recompensas diarias)
# ═══════════════════════════════════════════════════════════════════════
# Sigue el sistema de diseño de documentacion/interfaz_ui/manual_diseno_ui.md:
#   · Cristal ahumado + borde frost de 1px
#   · Acento ámbar para acciones y estados disponibles
#   · Tipografía Moderniz y botones de 58-100 px
#   · Entrada animada con Tweens y efectos de pulso
# La lógica económica vive en DatosUsuario (comprar_pase_elite,
# reclamar_pase_diario); esta pantalla solo presenta y anima.
# ═══════════════════════════════════════════════════════════════════════

const FONT := preload("res://recursos/fonts/Moderniz.otf")
const ESCENA_MENU := "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const MONEDA := preload("res://recursos/botones/money.png")
const SFX_ACTIVACION := preload("res://recursos/efectos/level_up.mp3")
const SFX_PREMIO_PATH := "res://recursos/efectos/pase_victoria_epica.wav"
const SFX_PREMIO_FALLBACK := preload("res://recursos/efectos/pase_premio.wav")
const SFX_MONEDA := preload("res://recursos/efectos/money.mp3")
const SFX_CLICK := preload("res://recursos/efectos/checkpoint.mp3")

const C_AMBER := Color(0.95, 0.74, 0.28, 1.0)
const C_AMBER_BRIGHT := Color(1.0, 0.86, 0.48, 1.0)
const C_CYAN := Color(0.24, 0.78, 1.0, 1.0)
const C_CYAN_SOFT := Color(0.45, 0.86, 1.0, 0.85)
const C_INK := Color(0.07, 0.06, 0.03, 1.0)
const C_TEXT := Color(0.92, 0.94, 0.98, 0.96)
const C_MUTED := Color(0.56, 0.62, 0.70, 0.88)
const C_BORDER_FROST := Color(0.45, 0.65, 0.82, 0.24)
const C_BORDER_BRIGHT := Color(0.32, 0.82, 1.0, 0.68)

var _tarjetas: Array[PanelContainer] = []
var _scroll_pase: ScrollContainer = null
var _barra_avance: ProgressBar = null
var _lbl_avance_pct: Label = null
var _preview_pivots_3d: Array[Node3D] = []
var _moneda_3d_pivot: Node3D = null
var _moneda_3d_vp: SubViewport = null
var _esmeralda_3d_pivot: Node3D = null
var _esmeralda_3d_vp: SubViewport = null
var _moneda_3d_holder: Control = null
var _preview_modal: Control = null
var _puede_reclamar: bool = false
var _drag_activo: bool = false
var _drag_movido: bool = false
var _drag_inicio_x: float = 0.0
var _drag_inicio_y: float = 0.0
var _drag_scroll_inicio: int = 0
var _carta_presionada: PanelContainer = null
var _toast_tween: Tween = null
var _sfx_activacion: AudioStreamPlayer = null
var _sfx_premio: AudioStreamPlayer = null
var _sfx_moneda: AudioStreamPlayer = null
var _sfx_ui: AudioStreamPlayer = null
var _sfx_hover: AudioStreamPlayer = null
var _capa_particulas: Control = null
var _tw_halo: Tween = null
var _tw_icono: Tween = null
var _tw_anillo: Tween = null
var _icono_base: Vector2 = Vector2.ZERO
var _premio_monedas: int = 0

@onready var header: HBoxContainer = $Main/VBox/Header
@onready var brillo_ambar: TextureRect = $BrilloAmbar
@onready var brillo_frio: TextureRect = $BrilloFrio

@onready var btn_volver: Button = $Main/VBox/Header/BtnVolver
@onready var barra_divisas: BarraDivisas = $Main/VBox/Header/EconomyPill

@onready var panel_hero: PanelContainer = $Main/VBox/Body/PanelHero
@onready var label_precio: Label = $Main/VBox/Body/PanelHero/VBoxHero/HBoxPrecio/LabelPrecio
@onready var label_precio_nota: Label = (
	$Main/VBox/Body/PanelHero/VBoxHero/HBoxPrecio/LabelPrecioNota
)
@onready var btn_comprar: Button = $Main/VBox/Body/PanelHero/VBoxHero/BtnComprar
@onready var label_membresia: Label = $Main/VBox/Body/PanelHero/VBoxHero/LabelMembresia

@onready var panel_dias: PanelContainer = $Main/VBox/Body/PanelDias
@onready var label_ciclo: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxCabecera/LabelCiclo
)
@onready var label_proximo: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxPie/VBoxEstado/LabelProximo
)
@onready var label_ayuda: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxPie/VBoxEstado/LabelAyuda
)
@onready var btn_reclamar: Button = $Main/VBox/Body/PanelDias/VBoxDias/HBoxPie/BtnReclamar

@onready var chip_monedas: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxResumen/ChipMonedas/VBox/LabelValor
)
@onready var chip_xp: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxResumen/ChipXp/VBox/LabelValor
)
@onready var chip_dias: Label = (
	$Main/VBox/Body/PanelDias/VBoxDias/HBoxResumen/ChipDias/VBox/LabelValor
)

@onready var overlay_recompensa: Control = $OverlayRecompensa
@onready var panel_recompensa: PanelContainer = $OverlayRecompensa/Centro/PanelRecompensa
@onready var rec_cabecera: Label = $OverlayRecompensa/Centro/PanelRecompensa/VBox/LabelCabecera
@onready var rec_icono: TextureRect = $OverlayRecompensa/Centro/PanelRecompensa/VBox/Icono
@onready var rec_monto: Label = $OverlayRecompensa/Centro/PanelRecompensa/VBox/LabelMonto
@onready var rec_xp: Label = $OverlayRecompensa/Centro/PanelRecompensa/VBox/LabelXp
@onready var rec_dia: Label = $OverlayRecompensa/Centro/PanelRecompensa/VBox/LabelDia
@onready var btn_continuar: Button = (
	$OverlayRecompensa/Centro/PanelRecompensa/VBox/BtnContinuar
)

@onready var overlay_compra: Control = $OverlayCompra
@onready var panel_compra: PanelContainer = $OverlayCompra/Centro/PanelCompra
@onready var compra_texto: Label = $OverlayCompra/Centro/PanelCompra/VBox/LabelTexto
@onready var btn_cancelar: Button = $OverlayCompra/Centro/PanelCompra/VBox/HBoxBotones/BtnCancelar
@onready var btn_confirmar: Button = (
	$OverlayCompra/Centro/PanelCompra/VBox/HBoxBotones/BtnConfirmar
)

@onready var overlay_activacion: Control = $OverlayActivacion
@onready var panel_activacion: PanelContainer = (
	$OverlayActivacion/Centro/PanelActivacion
)
@onready var activ_brillo: TextureRect = $OverlayActivacion/Brillo
@onready var activ_particulas: Control = $OverlayActivacion/Particulas
@onready var activ_destello: ColorRect = $OverlayActivacion/Destello
@onready var activ_halo: TextureRect = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Sello/Halo
)
@onready var activ_anillo: Panel = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Sello/Anillo
)
@onready var activ_icono: TextureRect = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Sello/Icono
)
@onready var activ_sello_label: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Sello/LabelSello
)
@onready var activ_kicker: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/Kicker
)
@onready var activ_titulo: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/LabelTituloActivacion
)
@onready var activ_sub: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/LabelSubActivacion
)
@onready var activ_separador: HSeparator = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/SeparadorActivacion
)
@onready var activ_chips: HBoxContainer = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/ChipsActivacion
)
@onready var activ_chip_premio_valor: Label = (
	activ_chips.get_node("ChipPremio/VBox/LabelValor") as Label
)
@onready var activ_nota: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Cuerpo/Contenido/LabelNotaActivacion
)
@onready var activ_botones: HBoxContainer = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Pie/HBox
)
@onready var activ_miembro: Label = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Pie/HBox/LabelMiembroActivacion
)
@onready var btn_activ_luego: Button = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Pie/HBox/BtnActivacionLuego
)
@onready var btn_activ_reclamar: Button = (
	$OverlayActivacion/Centro/PanelActivacion/VBox/Pie/HBox/BtnActivacionReclamar
)

@onready var toast_panel: PanelContainer = $Toast
@onready var toast_label: Label = $Toast/Label


func _ready() -> void:
	_preparar_audio()
	_aplicar_estilos_botones()
	_conectar_botones()
	_preparar_tarjetas()
	_actualizar_vista()
	_animar_entrada()
	_animar_brillos()
	_iniciar_efectos_pantera()
	call_deferred("_preparar_moneda_3d_recompensa")

	var reloj := Timer.new()
	reloj.name = "RelojPase"
	reloj.wait_time = 1.0
	reloj.autostart = true
	reloj.timeout.connect(_on_reloj_timeout)
	add_child(reloj)


func _preparar_audio() -> void:
	_sfx_activacion = AudioStreamPlayer.new()
	_sfx_activacion.name = "SFXActivacion"
	_sfx_activacion.stream = SFX_ACTIVACION
	_sfx_activacion.volume_db = -1.0
	add_child(_sfx_activacion)

	_sfx_premio = AudioStreamPlayer.new()
	_sfx_premio.name = "SFXPremio"
	var stream_vic: AudioStream = null
	if ResourceLoader.exists(SFX_PREMIO_PATH):
		stream_vic = load(SFX_PREMIO_PATH) as AudioStream
	if stream_vic == null:
		var abs_wav := ProjectSettings.globalize_path(SFX_PREMIO_PATH)
		if FileAccess.file_exists(abs_wav):
			stream_vic = AudioStreamWAV.load_from_file(abs_wav)
	_sfx_premio.stream = stream_vic if stream_vic else SFX_PREMIO_FALLBACK
	_sfx_premio.volume_db = 0.0
	add_child(_sfx_premio)

	_sfx_moneda = AudioStreamPlayer.new()
	_sfx_moneda.name = "SFXMoneda"
	_sfx_moneda.stream = SFX_MONEDA
	_sfx_moneda.volume_db = -5.0
	_sfx_moneda.pitch_scale = 1.08
	add_child(_sfx_moneda)

	_sfx_ui = AudioStreamPlayer.new()
	_sfx_ui.name = "SFXUI"
	_sfx_ui.stream = SFX_CLICK
	_sfx_ui.volume_db = -11.0
	_sfx_ui.pitch_scale = 1.25
	add_child(_sfx_ui)

	_sfx_hover = AudioStreamPlayer.new()
	_sfx_hover.name = "SFXHover"
	_sfx_hover.stream = SFX_CLICK
	_sfx_hover.volume_db = -21.0
	_sfx_hover.pitch_scale = 1.78
	add_child(_sfx_hover)


func _reproducir_hover() -> void:
	if _sfx_hover and _sfx_hover.stream:
		_sfx_hover.pitch_scale = randf_range(1.72, 1.88)
		_sfx_hover.play()


func _reproducir_click() -> void:
	if _sfx_ui and _sfx_ui.stream:
		_sfx_ui.pitch_scale = randf_range(1.20, 1.32)
		_sfx_ui.play()


func _iniciar_efectos_pantera() -> void:
	# Capa sutil de chispas energeticas cian/ambar flotando sobre el fondo Pantera
	if get_node_or_null("ChispasPantera") == null:
		_capa_particulas = Control.new()
		_capa_particulas.name = "ChispasPantera"
		_capa_particulas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa_particulas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_capa_particulas)
		var idx := 1
		if get_node_or_null("Main"):
			idx = get_node("Main").get_index()
		move_child(_capa_particulas, idx)
		for i in range(18):
			_lanzar_chispa_ambiente(i * 0.25)

	# Pulso energetico suave en el borde superior de PanelHero y PanelDias
	for p in [panel_hero, panel_dias]:
		if not p:
			continue
		var sb: StyleBox = p.get_theme_stylebox("panel")
		if sb is StyleBoxFlat:
			var sb_dup := sb.duplicate() as StyleBoxFlat
			p.add_theme_stylebox_override("panel", sb_dup)
			var tw_b := create_tween().set_loops()
			tw_b.tween_property(sb_dup, "border_color", Color(0.32, 0.86, 1.0, 0.68), 2.2).set_trans(Tween.TRANS_SINE)
			tw_b.tween_property(sb_dup, "border_color", Color(0.20, 0.68, 0.92, 0.24), 2.2).set_trans(Tween.TRANS_SINE)

	# Conectar sonido hover/click sutil a los botones principales
	for btn in [btn_volver, btn_comprar, btn_reclamar, btn_confirmar, btn_cancelar, btn_continuar, btn_activ_reclamar, btn_activ_luego]:
		if btn:
			if not btn.mouse_entered.is_connected(_reproducir_hover):
				btn.mouse_entered.connect(_reproducir_hover)
			if not btn.pressed.is_connected(_reproducir_click):
				btn.pressed.connect(_reproducir_click)


func _lanzar_chispa_ambiente(retraso: float = 0.0) -> void:
	if not is_instance_valid(_capa_particulas):
		return
	if retraso > 0.0:
		await get_tree().create_timer(retraso).timeout
	if not is_instance_valid(_capa_particulas):
		return
	var tam := randf_range(3.0, 7.0)
	var es_cyan := randf() > 0.35
	var spark := Panel.new()
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spark.custom_minimum_size = Vector2(tam, tam)
	spark.size = Vector2(tam, tam)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.84, 1.0, 0.85) if es_cyan else Color(0.98, 0.78, 0.32, 0.85)
	sb.set_corner_radius_all(int(tam))
	sb.shadow_size = 8
	sb.shadow_color = sb.bg_color * Color(1, 1, 1, 0.55)
	spark.add_theme_stylebox_override("panel", sb)

	var vp_w := maxf(size.x, 1920.0)
	var vp_h := maxf(size.y, 1080.0)
	var x0 := randf_range(40.0, vp_w - 40.0)
	var y0 := randf_range(vp_h * 0.45, vp_h + 20.0)
	spark.position = Vector2(x0, y0)
	spark.modulate.a = 0.0
	_capa_particulas.add_child(spark)

	var dur := randf_range(4.2, 7.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(spark, "position", Vector2(x0 + randf_range(-90.0, 90.0), y0 - randf_range(260.0, 560.0)), dur).set_trans(Tween.TRANS_SINE)
	var tw_a := create_tween()
	tw_a.tween_property(spark, "modulate:a", randf_range(0.32, 0.78), dur * 0.35)
	tw_a.tween_property(spark, "modulate:a", 0.0, dur * 0.65)
	tw.finished.connect(func():
		if is_instance_valid(spark):
			spark.queue_free()
		_lanzar_chispa_ambiente(randf_range(0.1, 0.8))
	)


func _rafaga_chispas_reclamo(origen: Vector2) -> void:
	for i in range(22):
		var sp := Panel.new()
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tam := randf_range(5.0, 11.0)
		sp.size = Vector2(tam, tam)
		var sb := StyleBoxFlat.new()
		var es_oro := (i % 2 == 0)
		sb.bg_color = C_AMBER_BRIGHT if es_oro else C_CYAN
		sb.set_corner_radius_all(int(tam))
		sb.shadow_size = 10
		sb.shadow_color = sb.bg_color * Color(1, 1, 1, 0.65)
		sp.add_theme_stylebox_override("panel", sb)
		sp.global_position = origen
		add_child(sp)
		var ang := randf() * TAU
		var dist := randf_range(90.0, 290.0)
		var dest := origen + Vector2(cos(ang), sin(ang)) * dist
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "global_position", dest, randf_range(0.45, 0.80))
		tw.tween_property(sp, "modulate:a", 0.0, randf_range(0.45, 0.80))
		tw.tween_property(sp, "scale", Vector2(0.2, 0.2), 0.72)
		tw.finished.connect(sp.queue_free)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if overlay_activacion.visible:
		_cerrar_activacion()
	elif overlay_compra.visible:
		_ocultar_overlay(overlay_compra, panel_compra)
	elif overlay_recompensa.visible:
		_ocultar_overlay(overlay_recompensa, panel_recompensa)
	else:
		_volver()


# ═══════════════════════════════════════════════════════════════════════
# CONSTRUCCIÓN DE ESTILOS
# ═══════════════════════════════════════════════════════════════════════

func _crear_estilo(fondo: Color, borde: Color, radio: int, sombra: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.set_border_width_all(1)
	sb.border_color = borde
	sb.set_corner_radius_all(radio)
	if sombra > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = sombra
		sb.shadow_offset = Vector2(0, 4)
	return sb


func _aplicar_estilos_botones() -> void:
	_aplicar_boton_primario(btn_comprar, 22)
	_aplicar_boton_primario(btn_reclamar, 21)
	_aplicar_boton_primario(btn_confirmar, 20)
	_aplicar_boton_primario(btn_continuar, 20)
	_aplicar_boton_primario(btn_activ_reclamar, 20)
	_aplicar_boton_salir(btn_volver, 19)
	_aplicar_boton_fantasma(btn_cancelar, 20)
	_aplicar_boton_fantasma(btn_activ_luego, 19)

	for btn in [
		btn_comprar, btn_reclamar, btn_confirmar, btn_continuar, btn_activ_reclamar
	]:
		_preparar_boton(btn, 1.02)
	for btn in [btn_volver, btn_cancelar, btn_activ_luego]:
		_preparar_boton(btn, 1.03)


func _aplicar_boton_primario(btn: Button, tam: int) -> void:
	var normal := _crear_estilo(Color(0.95, 0.74, 0.26, 1.0), Color(1.0, 0.90, 0.60, 0.95), 14)
	normal.border_width_top = 2
	normal.border_width_bottom = 4
	normal.border_color = Color(1.0, 0.92, 0.68, 0.95)
	normal.shadow_color = Color(0.95, 0.72, 0.22, 0.34)
	normal.shadow_size = 18
	normal.shadow_offset = Vector2(0, 6)

	var hover := _crear_estilo(Color(1.0, 0.82, 0.36, 1.0), Color(0.45, 0.90, 1.0, 0.95), 14)
	hover.border_width_top = 2
	hover.border_width_bottom = 4
	hover.shadow_color = Color(0.28, 0.82, 1.0, 0.42)
	hover.shadow_size = 24
	hover.shadow_offset = Vector2(0, 6)

	var pressed := _crear_estilo(Color(0.80, 0.58, 0.16, 1.0), C_AMBER_BRIGHT, 14)
	pressed.border_width_bottom = 1
	var disabled := _crear_estilo(Color(0.18, 0.22, 0.28, 0.38), Color(0.45, 0.65, 0.82, 0.18), 14)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(1.0, 1.0, 1.0, 0.85)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", tam)
	btn.add_theme_color_override("font_color", C_INK)
	btn.add_theme_color_override("font_hover_color", C_INK)
	btn.add_theme_color_override("font_pressed_color", C_INK)
	btn.add_theme_color_override("font_focus_color", C_INK)
	btn.add_theme_color_override("font_disabled_color", C_MUTED)


func _aplicar_boton_fantasma(btn: Button, tam: int) -> void:
	var normal := _crear_estilo(Color(0.08, 0.12, 0.18, 0.58), Color(0.28, 0.72, 0.96, 0.32), 12)
	var hover := _crear_estilo(Color(0.12, 0.26, 0.38, 0.78), C_CYAN, 12)
	hover.shadow_color = Color(0.24, 0.78, 1.0, 0.28)
	hover.shadow_size = 14
	var pressed := _crear_estilo(Color(0.18, 0.42, 0.58, 0.92), Color(1.0, 1.0, 1.0, 0.85), 12)
	var disabled := _crear_estilo(Color(1.0, 1.0, 1.0, 0.02), C_BORDER_FROST, 12)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = C_CYAN

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", tam)
	btn.add_theme_color_override("font_color", C_TEXT)
	btn.add_theme_color_override("font_hover_color", Color(0.75, 0.94, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", C_CYAN)
	btn.add_theme_color_override("font_disabled_color", C_MUTED)


func _aplicar_boton_salir(btn: Button, tam: int) -> void:
	var normal := _crear_estilo(Color(0.22, 0.08, 0.09, 0.65), Color(0.86, 0.30, 0.28, 0.55), 12)
	var hover := _crear_estilo(Color(0.82, 0.26, 0.24, 0.85), Color(1.0, 0.58, 0.54, 0.95), 12)
	hover.shadow_color = Color(0.86, 0.28, 0.26, 0.36)
	hover.shadow_size = 14
	var pressed := _crear_estilo(Color(0.66, 0.18, 0.18, 0.95), Color(1.0, 0.72, 0.68, 1.0), 12)
	pressed.border_width_bottom = 2

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", tam)
	btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.88, 0.96))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", C_TEXT)


func _estilo_carta(estado: String, bono: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(16)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 3
	sb.border_width_bottom = 6
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 18.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 8)

	if estado == "disponible":
		sb.bg_color = Color(0.16, 0.12, 0.04, 0.92)
		sb.border_color = Color(1.0, 0.82, 0.34, 1.0)
		sb.shadow_color = Color(0.95, 0.72, 0.22, 0.42)
		sb.shadow_size = 24
	elif estado == "reclamado":
		sb.bg_color = Color(0.05, 0.09, 0.08, 0.68)
		sb.border_color = Color(0.22, 0.82, 0.54, 0.32)
	else:
		sb.bg_color = Color(0.045, 0.062, 0.088, 0.76)
		sb.border_color = Color(0.28, 0.68, 0.92, 0.26)

	if bono and estado != "disponible":
		sb.bg_color = Color(0.04, 0.10, 0.16, 0.88)
		sb.border_color = Color(0.26, 0.82, 1.0, 0.88)
		sb.shadow_color = Color(0.20, 0.74, 1.0, 0.32)
		sb.shadow_size = 22
	return sb


# ═══════════════════════════════════════════════════════════════════════
# TARJETAS Y ESTADO
# ═══════════════════════════════════════════════════════════════════════

func _preparar_tarjetas() -> void:
	var vbox_dias := get_node_or_null("Main/VBox/Body/PanelDias/VBoxDias") as VBoxContainer
	var plantilla := find_child("Dia1", true, false) as PanelContainer
	if vbox_dias == null or plantilla == null:
		return

	var plantilla_duplicada := plantilla.duplicate() as PanelContainer
	for nombre_fila in ["Fila1", "Fila2"]:
		var fila := vbox_dias.get_node_or_null(nombre_fila)
		if fila:
			fila.visible = false
			fila.queue_free()

	_scroll_pase = ScrollContainer.new()
	_scroll_pase.name = "ScrollPaseHorizontal"
	_scroll_pase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_pase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_pase.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_pase.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_pase.clip_contents = true
	vbox_dias.add_child(_scroll_pase)
	# Colocar el carrusel de recompensas justo debajo de la cabecera y arriba del resumen/pie
	var sep_pie := vbox_dias.get_node_or_null("SeparadorPie")
	if sep_pie:
		vbox_dias.move_child(_scroll_pase, sep_pie.get_index())

	# Barra de avance del ciclo justo debajo del carrusel de recompensas
	if vbox_dias.get_node_or_null("BarraAvanceWrap") == null:
		var avance_wrap := VBoxContainer.new()
		avance_wrap.name = "BarraAvanceWrap"
		avance_wrap.add_theme_constant_override("separation", 6)

		var avance_hdr := HBoxContainer.new()
		avance_wrap.add_child(avance_hdr)

		var lbl_av := Label.new()
		lbl_av.text = "PROGRESO DEL CICLO"
		lbl_av.add_theme_font_override("font", FONT)
		lbl_av.add_theme_font_size_override("font_size", 14)
		lbl_av.add_theme_color_override("font_color", Color(0.45, 0.86, 1.0, 0.90))
		avance_hdr.add_child(lbl_av)

		var sp_av := Control.new()
		sp_av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		avance_hdr.add_child(sp_av)

		_lbl_avance_pct = Label.new()
		_lbl_avance_pct.text = "0 / 30  ·  0%"
		_lbl_avance_pct.add_theme_font_override("font", FONT)
		_lbl_avance_pct.add_theme_font_size_override("font_size", 14)
		_lbl_avance_pct.add_theme_color_override("font_color", C_AMBER_BRIGHT)
		avance_hdr.add_child(_lbl_avance_pct)

		_barra_avance = ProgressBar.new()
		_barra_avance.custom_minimum_size = Vector2(0, 14)
		_barra_avance.show_percentage = false
		_barra_avance.min_value = 0.0
		_barra_avance.max_value = 100.0
		_barra_avance.value = 0.0
		var sb_av_bg := StyleBoxFlat.new()
		sb_av_bg.bg_color = Color(0.08, 0.12, 0.18, 0.78)
		sb_av_bg.set_border_width_all(1)
		sb_av_bg.border_color = Color(0.28, 0.74, 0.98, 0.25)
		sb_av_bg.set_corner_radius_all(7)
		_barra_avance.add_theme_stylebox_override("background", sb_av_bg)
		var sb_av_fill := StyleBoxFlat.new()
		sb_av_fill.bg_color = Color(0.24, 0.80, 1.0, 0.96)
		sb_av_fill.set_corner_radius_all(7)
		sb_av_fill.shadow_size = 10
		sb_av_fill.shadow_color = Color(0.24, 0.80, 1.0, 0.35)
		_barra_avance.add_theme_stylebox_override("fill", sb_av_fill)
		avance_wrap.add_child(_barra_avance)

		vbox_dias.add_child(avance_wrap)
		if sep_pie:
			vbox_dias.move_child(avance_wrap, sep_pie.get_index())

	var h_bar := _scroll_pase.get_h_scroll_bar()
	if h_bar:
		h_bar.custom_minimum_size = Vector2(0, 0)
		h_bar.modulate.a = 0.0
		h_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_scroll_pase.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_scroll_pase.scroll_horizontal += 110
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll_pase.scroll_horizontal = maxi(0, _scroll_pase.scroll_horizontal - 110)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_drag_activo = true
					_drag_movido = false
					_drag_inicio_x = mb.global_position.x
					_drag_scroll_inicio = _scroll_pase.scroll_horizontal
				else:
					_drag_activo = false
		elif ev is InputEventMouseMotion and _drag_activo:
			var mm := ev as InputEventMouseMotion
			var dx := mm.global_position.x - _drag_inicio_x
			if absf(dx) > 14.0:
				_drag_movido = true
			if _drag_movido:
				_scroll_pase.scroll_horizontal = maxi(0, _drag_scroll_inicio - int(dx))
		elif ev is InputEventScreenTouch:
			var st := ev as InputEventScreenTouch
			if st.pressed:
				_drag_activo = true
				_drag_movido = false
				_drag_inicio_x = st.position.x
				_drag_scroll_inicio = _scroll_pase.scroll_horizontal
			else:
				_drag_activo = false
		elif ev is InputEventScreenDrag and _drag_activo:
			var sd := ev as InputEventScreenDrag
			var dx_t := sd.position.x - _drag_inicio_x
			if absf(dx_t) > 14.0:
				_drag_movido = true
			if _drag_movido:
				_scroll_pase.scroll_horizontal = maxi(0, _drag_scroll_inicio - int(dx_t))
	)

	var margen := MarginContainer.new()
	margen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_left", 10)
	margen.add_theme_constant_override("margin_right", 28)
	margen.add_theme_constant_override("margin_top", 12)
	margen.add_theme_constant_override("margin_bottom", 18)
	_scroll_pase.add_child(margen)

	var track := HBoxContainer.new()
	track.name = "TrackHorizontal3D"
	track.size_flags_vertical = Control.SIZE_EXPAND_FILL
	track.add_theme_constant_override("separation", 24)
	margen.add_child(track)

	var total_dias: int = DatosUsuario.recompensas_pase().size()
	var premios_lista: Array = DatosUsuario.recompensas_pase()
	for i in range(1, total_dias + 1):
		var carta := plantilla_duplicada.duplicate() as PanelContainer
		carta.name = "Dia%d" % i
		var es_hito := (i % 7 == 0) or (i == total_dias)
		carta.custom_minimum_size = Vector2(348 if es_hito else 296, 444 if es_hito else 396)
		carta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var premio_dia: Dictionary = premios_lista[i - 1] if (i - 1) < premios_lista.size() else {}
		_construir_preview_carta(carta, i, premio_dia, es_hito)
		carta.set_meta("dia_num", i)
		carta.set_meta("premio_dict", premio_dia)
		track.add_child(carta)
		_tarjetas.append(carta)
		carta.resized.connect(_actualizar_pivote.bind(carta))
		carta.mouse_entered.connect(_escalar_control.bind(carta, 1.045))
		carta.mouse_entered.connect(_reproducir_hover)
		carta.mouse_exited.connect(_escalar_control.bind(carta, 1.0))
		carta.gui_input.connect(_on_tarjeta_gui_input.bind(carta))
		_actualizar_pivote(carta)

	plantilla_duplicada.queue_free()


func _process(delta: float) -> void:
	for p in _preview_pivots_3d:
		if is_instance_valid(p):
			p.rotate_y(delta * 0.95)
	if is_instance_valid(_moneda_3d_pivot):
		_moneda_3d_pivot.rotate_y(delta * 1.45)
	if is_instance_valid(_esmeralda_3d_pivot):
		_esmeralda_3d_pivot.rotate_y(delta * 1.25)


func _obtener_textura_moneda_3d() -> Texture2D:
	if _moneda_3d_vp and is_instance_valid(_moneda_3d_vp):
		return _moneda_3d_vp.get_texture()

	var vp := SubViewport.new()
	vp.name = "MonedaSharedSubViewport"
	vp.size = Vector2i(384, 384)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_moneda_3d_vp = vp

	# Entorno sutil para reflejos metalicos de oro
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.88, 0.72, 1.0)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var l_key := DirectionalLight3D.new()
	l_key.light_color = Color(1.0, 0.92, 0.74)
	l_key.light_energy = 2.6
	l_key.rotation_degrees = Vector3(-28, 36, 0)
	vp.add_child(l_key)

	var l_rim := DirectionalLight3D.new()
	l_rim.light_color = Color(0.45, 0.85, 1.0)
	l_rim.light_energy = 1.65
	l_rim.rotation_degrees = Vector3(-16, -145, 0)
	vp.add_child(l_rim)

	var l_fill := OmniLight3D.new()
	l_fill.light_color = Color(1.0, 0.86, 0.56)
	l_fill.light_energy = 1.9
	l_fill.omni_range = 8.0
	l_fill.position = Vector3(-1.8, -0.4, 2.2)
	vp.add_child(l_fill)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 0.05, 2.15)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)

	var pivot := Node3D.new()
	pivot.name = "MonedaPivot"
	vp.add_child(pivot)
	_moneda_3d_pivot = pivot

	var inst: Node = null
	var ruta_glb := "res://modelos3d/ui/moneda_nuestra_tierra.glb"
	if ResourceLoader.exists(ruta_glb):
		var packed := load(ruta_glb) as PackedScene
		if packed:
			inst = packed.instantiate()
	if inst == null:
		var abs_glb := ProjectSettings.globalize_path(ruta_glb)
		if FileAccess.file_exists(abs_glb):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(abs_glb, state) == OK:
				inst = doc.generate_scene(state)

	if inst:
		pivot.add_child(inst)
		if inst is Node3D:
			(inst as Node3D).position = Vector3.ZERO
			(inst as Node3D).scale = Vector3.ONE * 1.05

	return vp.get_texture()


func _obtener_textura_esmeralda_3d() -> Texture2D:
	if _esmeralda_3d_vp and is_instance_valid(_esmeralda_3d_vp):
		return _esmeralda_3d_vp.get_texture()

	var vp := SubViewport.new()
	vp.name = "EsmeraldaSharedSubViewport"
	vp.size = Vector2i(384, 384)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_esmeralda_3d_vp = vp

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 1.0, 0.86, 1.0)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var l_key := DirectionalLight3D.new()
	l_key.light_color = Color(0.95, 1.0, 0.96)
	l_key.light_energy = 2.8
	l_key.rotation_degrees = Vector3(-24, 34, 0)
	vp.add_child(l_key)

	var l_rim := DirectionalLight3D.new()
	l_rim.light_color = Color(0.32, 0.90, 1.0)
	l_rim.light_energy = 1.9
	l_rim.rotation_degrees = Vector3(-16, -145, 0)
	vp.add_child(l_rim)

	var l_fill := OmniLight3D.new()
	l_fill.light_color = Color(0.24, 0.96, 0.56)
	l_fill.light_energy = 1.7
	l_fill.omni_range = 8.0
	l_fill.position = Vector3(-1.8, -0.5, 2.2)
	vp.add_child(l_fill)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 0.04, 2.05)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)

	var pivot := Node3D.new()
	pivot.name = "EsmeraldaPivot"
	vp.add_child(pivot)
	_esmeralda_3d_pivot = pivot

	var inst: Node = null
	var ruta_glb := "res://modelos3d/ui/esmeralda_nuestra_tierra.glb"
	if ResourceLoader.exists(ruta_glb):
		var packed := load(ruta_glb) as PackedScene
		if packed:
			inst = packed.instantiate()
	if inst == null:
		var abs_glb := ProjectSettings.globalize_path(ruta_glb)
		if FileAccess.file_exists(abs_glb):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(abs_glb, state) == OK:
				inst = doc.generate_scene(state)

	if inst:
		pivot.add_child(inst)
		if inst is Node3D:
			(inst as Node3D).position = Vector3.ZERO
			(inst as Node3D).scale = Vector3.ONE * 1.12

	return vp.get_texture()


func _construir_preview_carta(carta: PanelContainer, _dia: int, premio: Dictionary, es_hito: bool) -> void:
	var vbox := carta.get_node_or_null("VBox") as VBoxContainer
	if vbox == null:
		return
	var esp_alto := vbox.get_node_or_null("EspacioAlto")
	if esp_alto:
		esp_alto.queue_free()
	var esp_bajo := vbox.get_node_or_null("EspacioBajo")
	if esp_bajo:
		esp_bajo.queue_free()

	var preview_panel := PanelContainer.new()
	preview_panel.name = "PreviewBox"
	preview_panel.custom_minimum_size = Vector2(0, 234 if es_hito else 192)
	preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.06, 0.10, 0.90) if es_hito else Color(0.03, 0.04, 0.06, 0.86)
	st.set_corner_radius_all(14)
	st.set_border_width_all(1)
	st.border_color = Color(0.28, 0.84, 1.0, 0.55) if es_hito else Color(0.45, 0.65, 0.82, 0.18)
	st.set_content_margin_all(6)
	preview_panel.add_theme_stylebox_override("panel", st)

	var acc_id := str(premio.get("accesorio_id", ""))
	var vol_id := str(premio.get("volante_id", ""))
	var tarjeta_url := str(premio.get("tarjeta_url", ""))
	var pases := int(premio.get("pases_mapa", 0))
	var esm := int(premio.get("esmeraldas", 0))
	var mon := float(premio.get("monedas", 0.0))

	if acc_id == "Chaqueta_Maleta_Pantera":
		preview_panel.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/espalda/maleta_pantera/Maleta_Pantera.glb", Vector2i(320, 230)))
	elif acc_id == "Pantalon_Pantera":
		preview_panel.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/pantalones/pantalon_pantera/Pantalon_Pantera.glb", Vector2i(320, 230)))
	elif acc_id == "Zapatilla_NT":
		preview_panel.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/zapatos/zapatilla_nt/Zapatilla_NT.glb", Vector2i(320, 230)))
	elif vol_id == "volante_pantera":
		preview_panel.add_child(_crear_viewport_3d_premio("res://modelos3d/vehiculos/volantes/volante_pantera.glb", Vector2i(320, 230)))
	elif vol_id == "madera_cromo":
		preview_panel.add_child(_crear_viewport_3d_premio("res://modelos3d/vehiculos/volantes/volante_madera_cromo.glb", Vector2i(320, 230)))
	elif not tarjeta_url.is_empty() and ResourceLoader.exists(tarjeta_url):
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = load(tarjeta_url) as Texture2D
		preview_panel.add_child(tr)
	elif esm > 0 and pases <= 0:
		# Esmeralda 3D facetada rotando en vivo compartida desde un solo SubViewport
		var tr_esm := TextureRect.new()
		tr_esm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr_esm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_esm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_esm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr_esm.texture = _obtener_textura_esmeralda_3d()
		preview_panel.add_child(tr_esm)
	elif pases <= 0 and esm <= 0 and mon > 0.0:
		# Moneda 3D rotando en vivo compartida desde un solo SubViewport (cero lag)
		var tr_coin := TextureRect.new()
		tr_coin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr_coin.texture = _obtener_textura_moneda_3d()
		preview_panel.add_child(tr_coin)
	else:
		var ruta_tex := _ruta_icono_premio(pases, esm, mon)
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(ruta_tex):
			tr.texture = load(ruta_tex) as Texture2D
		preview_panel.add_child(tr)

	vbox.add_child(preview_panel)
	vbox.move_child(preview_panel, 1)


func _ruta_icono_premio(pases: int, esm: int, mon: float) -> String:
	if pases > 0:
		return "res://recursos/botones/PaseMapa.png"
	if esm >= 10:
		return "res://recursos/iconos_tienda/esm_150.png"
	if esm > 0:
		return "res://recursos/botones/Esmeralda.png"
	if mon >= 100000.0:
		return "res://recursos/iconos_tienda/monedas_boveda.png"
	if mon >= 55000.0:
		return "res://recursos/iconos_tienda/monedas_cofre.png"
	if mon >= 35000.0:
		return "res://recursos/iconos_tienda/monedas_bolsa.png"
	return "res://recursos/iconos_tienda/monedas_pila.png"


func _crear_viewport_3d_premio(ruta_glb: String, tam: Vector2i) -> SubViewportContainer:
	var vpc := SubViewportContainer.new()
	vpc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = tam
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.90, 1.0)
	env.ambient_light_energy = 1.25
	env_node.environment = env
	vp.add_child(env_node)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 35, 0)
	light.light_energy = 1.6
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.05, 0.62)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)

	var pivot := Node3D.new()
	vp.add_child(pivot)
	_preview_pivots_3d.append(pivot)

	if ResourceLoader.exists(ruta_glb):
		var scn := load(ruta_glb) as PackedScene
		if scn:
			var inst := scn.instantiate() as Node3D
			if inst:
				pivot.add_child(inst)
				if "volante_pantera" in ruta_glb or "volante_madera_cromo" in ruta_glb:
					_aplicar_shader_cromo_volante_pase(inst, "volante_pantera" in ruta_glb)
				var aabb := _calcular_aabb_rec(inst)
				if aabb.size.length() > 0.001:
					inst.position = -aabb.get_center()
					var dist := maxf(aabb.size.length() * 0.78, 0.44)
					cam.position = Vector3(0.0, aabb.size.y * 0.08, dist)
					cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)
				inst.rotation_degrees = Vector3.ZERO
				pivot.rotation_degrees = Vector3(0, 180, 0)

	return vpc


func _aplicar_shader_cromo_volante_pase(raiz: Node, es_pantera: bool) -> void:
	var ruta_shader := "res://modelos3d/vehiculos/volantes/volante_atlas_cromo.gdshader"
	var ruta_env := "res://materiales/Vehiculos/reflejo_entorno_360.png"
	var ruta_atlas := "res://modelos3d/vehiculos/volantes/texturas/volante_pantera_atlas.png" if es_pantera else "res://modelos3d/vehiculos/volantes/texturas/volante_madera_cromo_atlas.png"
	if not ResourceLoader.exists(ruta_shader) or not ResourceLoader.exists(ruta_env):
		return
	var sm := ShaderMaterial.new()
	sm.shader = load(ruta_shader) as Shader
	sm.set_shader_parameter("env_map", load(ruta_env) as Texture2D)
	var tex_atlas: Texture2D = null
	if ResourceLoader.exists(ruta_atlas):
		tex_atlas = load(ruta_atlas) as Texture2D
	if tex_atlas == null:
		var abs_a := ProjectSettings.globalize_path(ruta_atlas)
		if FileAccess.file_exists(abs_a):
			var img_a := Image.load_from_file(abs_a)
			if img_a and not img_a.is_empty():
				tex_atlas = ImageTexture.create_from_image(img_a)
	if tex_atlas:
		sm.set_shader_parameter("atlas_tex", tex_atlas)
	sm.set_shader_parameter("cromo_tint_pantera", 1.0 if es_pantera else 0.0)
	sm.set_shader_parameter("neon_emision", 2.2 if es_pantera else 0.0)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = sm
	if raiz is MeshInstance3D:
		(raiz as MeshInstance3D).material_override = sm


func _calcular_aabb_rec(nodo: Node) -> AABB:
	var res := AABB()
	var tiene := false
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh:
		res = (nodo as MeshInstance3D).mesh.get_aabb()
		tiene = true
	for h in nodo.get_children():
		var sub := _calcular_aabb_rec(h)
		if sub.size.length() > 0.001:
			res = res.merge(sub) if tiene else sub
			tiene = true
	return res


func _actualizar_vista() -> void:
	var premios: Array = DatosUsuario.recompensas_pase()
	var activo: bool = DatosUsuario.tiene_pase_elite()
	var dia_actual: int = DatosUsuario.dia_pase_actual()
	var ciclo: int = DatosUsuario.ciclo_pase_actual()
	var puede: bool = DatosUsuario.puede_reclamar_pase()
	_puede_reclamar = puede

	_actualizar_economia()
	_actualizar_resumen(premios)
	if is_instance_valid(_scroll_pase) and dia_actual >= 1 and dia_actual <= _tarjetas.size():
		call_deferred("_centrar_scroll_en_dia", dia_actual)

	for i in _tarjetas.size():
		var premio: Dictionary = {}
		if i < premios.size():
			premio = premios[i]
		_actualizar_tarjeta(_tarjetas[i], i + 1, premio, activo, dia_actual, puede)

	# Actualizar barra de avance inferior
	if is_instance_valid(_barra_avance):
		var total_d := maxi(1, premios.size())
		var completados := 0
		if activo:
			completados = clampi(dia_actual - 1 if puede else dia_actual, 0, total_d)
		var pct := (float(completados) / float(total_d)) * 100.0
		create_tween().tween_property(_barra_avance, "value", pct, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if is_instance_valid(_lbl_avance_pct):
			_lbl_avance_pct.text = "%d / %d DIAS  ·  %d%%" % [completados, total_d, int(round(pct))]

	if activo:
		label_ciclo.text = "CICLO %d · DIA %d DE 7" % [ciclo, dia_actual]
	else:
		label_ciclo.text = "SIN MEMBRESIA ACTIVA"

	if activo:
		btn_comprar.disabled = true
		btn_comprar.text = "PASE ACTIVO"
		label_precio.text = "ACTIVO"
		label_precio_nota.text = "TU MEMBRESIA ESTA VIGENTE"
		label_membresia.text = "MIEMBRO DESDE %s" % _fecha_legible(
			DatosUsuario.pase_elite_desde
		)
		btn_reclamar.disabled = not puede
		if puede:
			btn_reclamar.text = "RECLAMAR DIA %d" % dia_actual
			label_proximo.text = "RECOMPENSA DISPONIBLE AHORA"
			label_ayuda.text = "Un reclamo cada 24 h. El ciclo se repite cada semana."
		else:
			var cuenta := _texto_cuenta_atras(DatosUsuario.segundos_hasta_proximo_pase())
			btn_reclamar.text = "RECLAMADO · " + cuenta
			label_proximo.text = "PROXIMO RECLAMO EN " + cuenta
			label_ayuda.text = "Vuelve en 24 h para seguir tu racha."
	else:
		var costo: int = int(DatosUsuario.costo_pase_elite())
		var es_owner: bool = DatosUsuario.has_method("es_creador_principal") and DatosUsuario.es_creador_principal()
		var faltante: int = 0 if es_owner else maxi(0, costo - int(DatosUsuario.esmeraldas))
		label_precio.text = "GRATIS (OWNER)" if es_owner else ("%d ESM" % costo)
		label_precio_nota.text = "PAGO UNICO · PARA SIEMPRE"
		btn_comprar.disabled = faltante > 0
		btn_comprar.text = "ACTIVAR PASE ELITE" if faltante <= 0 else "ESMERALDAS INSUFICIENTES"
		if faltante > 0:
			label_membresia.text = "TE FALTAN %d ESM PARA ACTIVARLO" % faltante
		else:
			label_membresia.text = "AUN NO ERES MIEMBRO"
		btn_reclamar.disabled = true
		btn_reclamar.text = "ACTIVA EL PASE PARA RECLAMAR"
		label_proximo.text = "SIN MEMBRESIA ACTIVA"
		label_ayuda.text = "Compra el pase para empezar a reclamar recompensas."


func _actualizar_tarjeta(
	carta: PanelContainer,
	dia: int,
	premio: Dictionary,
	activo: bool,
	dia_actual: int,
	puede: bool
) -> void:
	var label_dia := carta.get_node_or_null("VBox/HBoxTop/LabelDia") as Label
	var label_estado := carta.get_node_or_null("VBox/HBoxTop/LabelEstadoDia") as Label
	var label_monedas := carta.get_node_or_null("VBox/HBoxValor/LabelMonedas") as Label
	var label_xp := carta.get_node_or_null("VBox/LabelXp") as Label
	var label_nota := carta.get_node_or_null("VBox/LabelNota") as Label

	var bono := bool(premio.get("bono", false))
	var esm := int(premio.get("esmeraldas", 0))
	var pases := int(premio.get("pases_mapa", 0))
	var tiene_tarjeta := not str(premio.get("tarjeta_url", "")).is_empty()
	var acc_nombre := str(premio.get("accesorio_nombre", ""))
	var vol_nombre := str(premio.get("volante_nombre", ""))
	var titulo_hito := str(premio.get("titulo", ""))
	if label_dia:
		if bono and not titulo_hito.is_empty():
			label_dia.text = "DIA %d · %s" % [dia, titulo_hito]
		elif bono:
			label_dia.text = "DIA %d · BONO" % dia
		else:
			label_dia.text = "DIA %d" % dia
	if label_monedas:
		var mon_val := int(premio.get("monedas", 0.0))
		if mon_val > 0:
			label_monedas.text = "+$ %s" % _miles(mon_val)
		elif esm > 0:
			label_monedas.text = "+%d ESM" % esm
		elif pases > 0:
			label_monedas.text = "+%d PASE" % pases
		elif not vol_nombre.is_empty():
			label_monedas.text = vol_nombre.to_upper()
		elif not acc_nombre.is_empty():
			label_monedas.text = acc_nombre.to_upper()
		else:
			label_monedas.text = "+%s XP" % _miles(int(premio.get("experiencia", 0)))
	if label_xp:
		var mon_val_xp := int(premio.get("monedas", 0.0))
		var extras: Array[String] = ["+%s XP" % _miles(int(premio.get("experiencia", 0)))]
		if esm > 0 and mon_val_xp > 0:
			extras.append("+%d ESM" % esm)
		if pases > 0 and (mon_val_xp > 0 or esm > 0):
			extras.append("+%d PASE MAPA" % pases)
		if tiene_tarjeta:
			extras.append("+TARJETA PANTERA")
		if not vol_nombre.is_empty() and mon_val_xp > 0:
			extras.append("+" + vol_nombre.to_upper())
		if not acc_nombre.is_empty() and mon_val_xp > 0:
			extras.append("+" + acc_nombre.to_upper())
		label_xp.text = " · ".join(extras)
	if label_nota:
		var mon_val_n := int(premio.get("monedas", 0.0))
		if not vol_nombre.is_empty():
			label_nota.text = "EXCLUSIVO PARA KEN T800"
		elif not acc_nombre.is_empty():
			label_nota.text = "ACCESORIO 3D EXCLUSIVO"
		elif tiene_tarjeta:
			label_nota.text = "TARJETA EXCLUSIVA PANTERA"
		elif pases > 0:
			label_nota.text = "PASE DE MAPA" if mon_val_n <= 0 else "PASE DE MAPA + BONO"
		elif esm > 0 and bono:
			label_nota.text = "PREMIO SEMANAL"
		elif esm > 0:
			label_nota.text = "ESMERALDAS" if mon_val_n <= 0 else "MONEDAS + ESMERALDAS"
		else:
			label_nota.text = "MONEDAS + EXPERIENCIA"

	var estado := "bloqueado"
	if not activo:
		if label_estado:
			label_estado.text = "BLOQUEADO"
	elif dia < dia_actual:
		estado = "reclamado"
		if label_estado:
			label_estado.text = "RECLAMADO"
	elif dia == dia_actual:
		if puede:
			estado = "disponible"
			if label_estado:
				label_estado.text = "DISPONIBLE"
		else:
			estado = "reclamado"
			if label_estado:
				label_estado.text = "RECLAMADO HOY"
	else:
		if label_estado:
			label_estado.text = "EN ESPERA"

	carta.set_meta("estado", estado)
	carta.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if estado == "disponible" else Control.CURSOR_ARROW
	)
	if estado != "disponible":
		var pulso_previo = carta.get_meta("tw_pulso") if carta.has_meta("tw_pulso") else null
		if pulso_previo is Tween and pulso_previo.is_valid():
			pulso_previo.kill()
		if carta.has_meta("tw_pulso"):
			carta.remove_meta("tw_pulso")
	carta.add_theme_stylebox_override("panel", _estilo_carta(estado, bono))

	# Tamano dinamico: la tarjeta disponible a reclamar destaca MUCHO mas grande
	var es_hito_card := bono or (dia % 7 == 0)
	var target_size := Vector2(248, 336)
	var target_preview_h := 152.0
	if estado == "disponible":
		target_size = Vector2(376, 486)
		target_preview_h = 266.0
	elif es_hito_card:
		target_size = Vector2(284, 372)
		target_preview_h = 180.0
	carta.custom_minimum_size = target_size
	var prev_box := carta.get_node_or_null("VBox/PreviewBox") as Control
	if prev_box:
		prev_box.custom_minimum_size.y = target_preview_h

	match estado:
		"disponible":
			carta.modulate = Color(1, 1, 1, 1)
			_pulsar_tarjeta(carta)
		"reclamado":
			carta.modulate = Color(1, 1, 1, 0.62)
		_:
			carta.modulate = Color(1, 1, 1, 0.50)

	if label_estado:
		if estado == "disponible":
			label_estado.add_theme_color_override("font_color", C_AMBER_BRIGHT)
		else:
			label_estado.add_theme_color_override("font_color", C_MUTED)


func _actualizar_resumen(premios: Array) -> void:
	var total_monedas := 0.0
	var total_xp := 0
	for premio in premios:
		var dato: Dictionary = premio
		total_monedas += float(dato.get("monedas", 0.0))
		total_xp += int(dato.get("experiencia", 0))
	if chip_monedas:
		chip_monedas.text = _miles(int(total_monedas))
	if chip_xp:
		chip_xp.text = _miles(total_xp)
	if chip_dias:
		chip_dias.text = str(premios.size())


func _actualizar_economia() -> void:
	var dinero: float = float(DatosUsuario.dinero)
	var esmeraldas: int = int(DatosUsuario.esmeraldas)

	if barra_divisas:
		barra_divisas.set_valores(dinero, esmeraldas)


func _pulsar_tarjeta(carta: PanelContainer) -> void:
	var previo = carta.get_meta("tw_pulso") if carta.has_meta("tw_pulso") else null
	if previo is Tween and previo.is_valid():
		previo.kill()
	var sb := carta.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		return
	var tw: Tween = carta.create_tween().set_loops()
	tw.tween_property(sb, "border_color", C_AMBER_BRIGHT, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(
		sb, "border_color", Color(0.88, 0.68, 0.28, 0.35), 1.1
	).set_trans(Tween.TRANS_SINE)
	carta.set_meta("tw_pulso", tw)


# ═══════════════════════════════════════════════════════════════════════
# ACCIONES
# ═══════════════════════════════════════════════════════════════════════

func _conectar_botones() -> void:
	btn_volver.pressed.connect(_volver)
	btn_comprar.pressed.connect(_on_comprar_pressed)
	btn_reclamar.pressed.connect(_on_reclamar_pressed)
	btn_continuar.pressed.connect(_cerrar_recompensa)
	btn_cancelar.pressed.connect(_cerrar_compra)
	btn_confirmar.pressed.connect(_confirmar_compra)
	btn_activ_luego.pressed.connect(_cerrar_activacion)
	btn_activ_reclamar.pressed.connect(_reclamar_desde_activacion)
	$OverlayCompra/Fondo.gui_input.connect(_on_fondo_compra_input)
	$OverlayRecompensa/Fondo.gui_input.connect(_on_fondo_recompensa_input)


func _on_comprar_pressed() -> void:
	if DatosUsuario.tiene_pase_elite():
		_mostrar_toast("TU PASE YA ESTA ACTIVO")
		return
	var costo: int = int(DatosUsuario.costo_pase_elite())
	var es_owner: bool = DatosUsuario.has_method("es_creador_principal") and DatosUsuario.es_creador_principal()
	if not es_owner and int(DatosUsuario.esmeraldas) < costo:
		_mostrar_toast("ESMERALDAS INSUFICIENTES")
		return
	compra_texto.text = (
		"Modo Creador (pantergamey): activar Pase Élite sin costo."
		if es_owner else
		(
			"Esta compra descuenta %d Esmeraldas de tu saldo. Recibes una recompensa cada 24 h "
			+ "mientras el pase siga activo. El bono de experiencia empieza al instante."
		) % costo
	)
	_mostrar_overlay(overlay_compra, panel_compra)


func _confirmar_compra() -> void:
	_cerrar_compra()
	if DatosUsuario.comprar_pase_elite():
		_actualizar_vista()
		_pulso_etiqueta(label_precio)
		_pulso_etiqueta(btn_reclamar)
		_animar_activacion()
	else:
		_mostrar_toast("NO SE PUDO COMPLETAR LA COMPRA")


func _on_reclamar_pressed() -> void:
	var resultado := DatosUsuario.reclamar_pase_diario()
	if resultado.is_empty():
		_mostrar_toast("YA RECLAMASTE LA RECOMPENSA DE HOY")
		_actualizar_vista()
		return
	_reproducir(_sfx_premio)
	if _sfx_moneda and _sfx_moneda.stream:
		get_tree().create_timer(0.14).timeout.connect(func():
			if is_instance_valid(_sfx_moneda):
				_sfx_moneda.play()
		)
	_actualizar_vista()
	var indice := clampi(int(resultado.get("dia", 1)) - 1, 0, _tarjetas.size() - 1)
	if indice >= 0 and indice < _tarjetas.size():
		var card_ref := _tarjetas[indice]
		_rafaga_chispas_reclamo(card_ref.get_global_rect().get_center())
		_flotar_texto(
			card_ref, "+$ %s" % _miles(int(resultado.get("monedas", 0.0)))
		)
	await get_tree().create_timer(0.30).timeout
	_animar_recompensa(resultado)


func _centrar_scroll_en_dia(dia: int) -> void:
	if not is_instance_valid(_scroll_pase):
		return
	var idx := clampi(dia - 1, 0, _tarjetas.size() - 1)
	if idx < 0 or idx >= _tarjetas.size():
		return
	var carta := _tarjetas[idx]
	# Margenes dinamicos para que INCLUSO el Dia 1 y el Dia 30 queden centrados en pantalla
	var margen_scroll := _scroll_pase.get_child(0) as MarginContainer if _scroll_pase.get_child_count() > 0 else null
	var half_pad := int(maxf(24.0, (_scroll_pase.size.x * 0.5) - (carta.size.x * 0.5)))
	if margen_scroll:
		margen_scroll.add_theme_constant_override("margin_left", half_pad)
		margen_scroll.add_theme_constant_override("margin_right", half_pad)
	await get_tree().process_frame
	if not is_instance_valid(_scroll_pase) or not is_instance_valid(carta):
		return
	var track := carta.get_parent() as Control
	var x_en_scroll := (track.position.x + carta.position.x) if track else carta.position.x
	var destino := maxi(0, int(x_en_scroll - (_scroll_pase.size.x * 0.5) + (carta.size.x * 0.5)))
	var tw := create_tween()
	tw.tween_property(_scroll_pase, "scroll_horizontal", destino, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _preparar_moneda_3d_recompensa() -> void:
	if overlay_recompensa == null or panel_recompensa == null:
		return
	var centro := overlay_recompensa.get_node_or_null("Centro") as CenterContainer
	if centro == null or centro.get_node_or_null("StackMonedaRecompensa"):
		return

	# Desenfoque suave del fondo detras del modal de recompensa (compatible con Mobile/GL)
	var fondo_rec := overlay_recompensa.get_node_or_null("Fondo") as ColorRect
	if fondo_rec and fondo_rec.material == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 5.0) = 2.4;
uniform vec4 tint_color : source_color = vec4(0.02, 0.03, 0.05, 0.62);
void fragment() {
	vec4 col = textureLod(screen_tex, SCREEN_UV, blur_amount);
	COLOR = vec4(mix(col.rgb, tint_color.rgb, tint_color.a), 1.0);
}
"""
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("blur_amount", 2.4)
		fondo_rec.material = sm

	# Reorganizar OverlayRecompensa: MONEDA 3D GRANDE ARRIBA (fuera del panel) + PanelRecompensa abajo
	var stack := VBoxContainer.new()
	stack.name = "StackMonedaRecompensa"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", -18)
	centro.add_child(stack)

	var holder := Control.new()
	holder.name = "Moneda3DFueraPanel"
	holder.custom_minimum_size = Vector2(560, 460)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(holder)
	_moneda_3d_holder = holder

	# Halo dorado suave detras de la moneda flotante (fuera del panel)
	var halo := TextureRect.new()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	halo.offset_left = -40.0
	halo.offset_right = 40.0
	halo.offset_top = -30.0
	halo.offset_bottom = 30.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.80, 0.28, 0.42),
		Color(0.95, 0.72, 0.22, 0.14),
		Color(0.95, 0.72, 0.22, 0.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 256
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 1.0)
	halo.texture = gtex
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	holder.add_child(halo)

	var tr_mon := TextureRect.new()
	tr_mon.name = "Moneda3DTexture"
	tr_mon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_mon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr_mon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_mon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_mon.texture = _obtener_textura_moneda_3d()
	holder.add_child(tr_mon)

	# Mover PanelRecompensa debajo de la moneda 3D (con texto de premio adentro)
	panel_recompensa.reparent(stack)
	if rec_icono:
		rec_icono.visible = false
	stack.move_child(holder, 0)
	stack.move_child(panel_recompensa, 1)


func _animar_recompensa(resultado: Dictionary) -> void:
	_preparar_moneda_3d_recompensa()
	var bono := bool(resultado.get("bono", false))
	var esm := int(resultado.get("esmeraldas", 0))
	var pases := int(resultado.get("pases_mapa", 0))
	var tiene_tarjeta := not str(resultado.get("tarjeta_url", "")).is_empty()
	var tarjeta_url := str(resultado.get("tarjeta_url", ""))
	var acc_id := str(resultado.get("accesorio_id", ""))
	var acc_nombre := str(resultado.get("accesorio_nombre", ""))
	var vol_id := str(resultado.get("volante_id", ""))
	var vol_nombre := str(resultado.get("volante_nombre", ""))
	var mon_res := int(resultado.get("monedas", 0.0))
	rec_cabecera.text = "PREMIO SEMANAL · PANTERA" if bono else "RECOMPENSA DIARIA"
	if not vol_nombre.is_empty():
		rec_monto.text = vol_nombre.to_upper()
	elif not acc_nombre.is_empty():
		rec_monto.text = acc_nombre.to_upper()
	elif tiene_tarjeta:
		rec_monto.text = "TARJETA PANTERA"
	elif mon_res > 0:
		rec_monto.text = "+$ %s" % _miles(mon_res)
	elif esm > 0:
		rec_monto.text = "+%d ESMERALDAS" % esm
	elif pases > 0:
		rec_monto.text = "+%d PASE DE MAPA" % pases
	else:
		rec_monto.text = "+%s XP" % _miles(int(resultado.get("experiencia", 0)))
	var extras: Array[String] = ["+%s XP" % _miles(int(resultado.get("experiencia", 0)))]
	if esm > 0 and mon_res > 0:
		extras.append("+%d ESM" % esm)
	if pases > 0 and (mon_res > 0 or esm > 0):
		extras.append("+%d PASE MAPA" % pases)
	if tiene_tarjeta and mon_res > 0:
		extras.append("+TARJETA PANTERA")
	if not vol_nombre.is_empty():
		extras.append("EXCLUSIVO PARA KEN T800")
	if not acc_nombre.is_empty() and mon_res > 0:
		extras.append("+" + acc_nombre.to_upper())
	rec_xp.text = " · ".join(extras)
	rec_dia.text = "DIA %d DE %d" % [int(resultado.get("dia", 1)), DatosUsuario.PASE_ELITE_DIAS_CICLO]
	if is_instance_valid(_moneda_3d_holder):
		# Limpiar preview 3D temporal de item anterior si existia
		var prev_item := _moneda_3d_holder.get_node_or_null("Item3DModalPreview")
		if prev_item:
			prev_item.queue_free()
		var tr_top := _moneda_3d_holder.get_node_or_null("Moneda3DTexture") as TextureRect
		if acc_id == "Chaqueta_Maleta_Pantera":
			_moneda_3d_holder.custom_minimum_size = Vector2(600, 500)
			if tr_top: tr_top.visible = false
			var vp_item := _crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/espalda/maleta_pantera/Maleta_Pantera.glb", Vector2i(560, 480))
			vp_item.name = "Item3DModalPreview"
			vp_item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_moneda_3d_holder.add_child(vp_item)
		elif acc_id == "Pantalon_Pantera":
			_moneda_3d_holder.custom_minimum_size = Vector2(600, 500)
			if tr_top: tr_top.visible = false
			var vp_item := _crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/pantalones/pantalon_pantera/Pantalon_Pantera.glb", Vector2i(560, 480))
			vp_item.name = "Item3DModalPreview"
			vp_item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_moneda_3d_holder.add_child(vp_item)
		elif acc_id == "Zapatilla_NT":
			_moneda_3d_holder.custom_minimum_size = Vector2(600, 500)
			if tr_top: tr_top.visible = false
			var vp_item := _crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/zapatos/zapatilla_nt/Zapatilla_NT.glb", Vector2i(560, 480))
			vp_item.name = "Item3DModalPreview"
			vp_item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_moneda_3d_holder.add_child(vp_item)
		elif vol_id == "volante_pantera" or vol_id == "madera_cromo":
			_moneda_3d_holder.custom_minimum_size = Vector2(600, 500)
			if tr_top: tr_top.visible = false
			var ruta_v := "res://modelos3d/vehiculos/volantes/volante_pantera.glb" if vol_id == "volante_pantera" else "res://modelos3d/vehiculos/volantes/volante_madera_cromo.glb"
			var vp_vol := _crear_viewport_3d_premio(ruta_v, Vector2i(560, 480))
			vp_vol.name = "Item3DModalPreview"
			vp_vol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_moneda_3d_holder.add_child(vp_vol)
		elif tiene_tarjeta and ResourceLoader.exists(tarjeta_url):
			_moneda_3d_holder.custom_minimum_size = Vector2(640, 400)
			if tr_top:
				tr_top.visible = true
				tr_top.texture = load(tarjeta_url) as Texture2D
		elif pases > 0 and mon_res <= 0 and ResourceLoader.exists("res://recursos/botones/PaseMapa.png"):
			_moneda_3d_holder.custom_minimum_size = Vector2(560, 460)
			if tr_top:
				tr_top.visible = true
				tr_top.texture = load("res://recursos/botones/PaseMapa.png") as Texture2D
		elif esm > 0 and pases <= 0:
			_moneda_3d_holder.custom_minimum_size = Vector2(460, 420)
			if tr_top:
				tr_top.visible = true
				tr_top.texture = _obtener_textura_esmeralda_3d()
		else:
			_moneda_3d_holder.custom_minimum_size = Vector2(460, 420)
			if tr_top:
				tr_top.visible = true
				tr_top.texture = _obtener_textura_moneda_3d()
		_moneda_3d_holder.pivot_offset = _moneda_3d_holder.custom_minimum_size * 0.5
		_moneda_3d_holder.scale = Vector2(0.55, 0.55)
		_moneda_3d_holder.modulate.a = 0.0
		var tw_m := create_tween().set_parallel(true)
		tw_m.tween_property(_moneda_3d_holder, "modulate:a", 1.0, 0.25)
		tw_m.tween_property(_moneda_3d_holder, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Animar entrada del desenfoque de fondo
	var fondo_blur := overlay_recompensa.get_node_or_null("Fondo") as ColorRect
	if fondo_blur and fondo_blur.material is ShaderMaterial:
		var sm_b := fondo_blur.material as ShaderMaterial
		sm_b.set_shader_parameter("blur_amount", 0.0)
		var tw_bl := create_tween()
		tw_bl.tween_method(func(v: float): sm_b.set_shader_parameter("blur_amount", v), 0.0, 2.4, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_mostrar_overlay(overlay_recompensa, panel_recompensa)


func _cerrar_recompensa() -> void:
	_ocultar_overlay(overlay_recompensa, panel_recompensa)


func _cerrar_compra() -> void:
	_ocultar_overlay(overlay_compra, panel_compra)


# ═══════════════════════════════════════════════════════════════════════
# ACTIVACION DE LA MEMBRESIA
# ═══════════════════════════════════════════════════════════════════════
# La compra se celebra como un desbloqueo: destello, estallido de monedas,
# sello que brota con rebote, panel escalonado y CTA para el primer premio.

func _animar_activacion() -> void:
	if overlay_activacion == null or overlay_activacion.visible:
		return
	_preparar_panel_activacion()
	_reproducir(_sfx_activacion)

	overlay_activacion.visible = true
	overlay_activacion.modulate.a = 0.0
	await get_tree().process_frame
	_reset_estado_activacion()

	var tw_fondo := create_tween().set_parallel(true)
	tw_fondo.tween_property(overlay_activacion, "modulate:a", 1.0, 0.20)
	tw_fondo.tween_property(activ_brillo, "modulate:a", 0.95, 0.42)
	tw_fondo.tween_property(activ_destello, "color", Color(1.0, 0.86, 0.58, 0.0), 0.55).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)
	tw_fondo.tween_property(activ_halo, "modulate:a", 0.95, 0.36).set_delay(0.06)

	var tw_icono := create_tween().set_parallel(true)
	tw_icono.tween_property(activ_icono, "scale", Vector2.ONE, 0.66).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT).set_delay(0.04)
	tw_icono.tween_property(activ_icono, "rotation", 0.0, 0.74).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT).set_delay(0.04)
	tw_icono.tween_property(activ_icono, "modulate:a", 1.0, 0.20).set_delay(0.04)

	var tw_anillo := create_tween().set_parallel(true)
	tw_anillo.tween_property(activ_anillo, "scale", Vector2.ONE, 0.78).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT).set_delay(0.02)
	tw_anillo.tween_property(activ_anillo, "modulate:a", 1.0, 0.30).set_delay(0.02)
	tw_anillo.tween_property(activ_sello_label, "modulate:a", 1.0, 0.40).set_delay(0.34)

	var tw_panel := create_tween().set_parallel(true)
	tw_panel.tween_property(panel_activacion, "scale", Vector2.ONE, 0.54).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT).set_delay(0.10)
	tw_panel.tween_property(panel_activacion, "modulate:a", 1.0, 0.24).set_delay(0.10)

	_entrada_escalonada()

	await get_tree().create_timer(0.16).timeout
	if not overlay_activacion.visible:
		return
	_lanzar_particulas(
		activ_icono.get_global_rect().get_center()
		- activ_particulas.get_global_rect().position
	)

	await get_tree().create_timer(0.34).timeout
	if not overlay_activacion.visible:
		return
	_contar_premio()
	_animar_crest_loop()
	if btn_activ_reclamar:
		btn_activ_reclamar.grab_focus()


func _preparar_panel_activacion() -> void:
	var premio: Dictionary = DatosUsuario.recompensa_pase_dia(
		DatosUsuario.dia_pase_actual()
	)
	_premio_monedas = int(premio.get("monedas", 0.0))
	if activ_chip_premio_valor:
		activ_chip_premio_valor.text = "+$ 0"
	if activ_miembro:
		activ_miembro.text = "MIEMBRO DESDE %s" % _fecha_legible(
			DatosUsuario.pase_elite_desde
		)


func _contar_premio() -> void:
	if activ_chip_premio_valor == null or _premio_monedas <= 0:
		return
	var tw := create_tween()
	tw.tween_method(_escribir_premio, 0.0, float(_premio_monedas), 0.85).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_pulso_etiqueta.bind(activ_chip_premio_valor))


func _escribir_premio(valor: float) -> void:
	if activ_chip_premio_valor:
		activ_chip_premio_valor.text = "+$ %s" % _miles(int(round(valor)))


func _reset_estado_activacion() -> void:
	activ_brillo.modulate = Color(1.0, 0.92, 0.74, 0.0)
	activ_halo.modulate = Color(1.0, 0.86, 0.62, 0.0)
	activ_destello.color = Color(1.0, 0.86, 0.58, 0.72)

	_actualizar_pivote(activ_icono)
	activ_icono.modulate.a = 0.0
	activ_icono.scale = Vector2(0.25, 0.25)
	activ_icono.rotation = deg_to_rad(-24.0)
	_icono_base = activ_icono.position

	_actualizar_pivote(activ_anillo)
	activ_anillo.modulate.a = 0.0
	activ_anillo.scale = Vector2(0.82, 0.82)
	activ_sello_label.modulate.a = 0.0

	_actualizar_pivote(panel_activacion)
	panel_activacion.modulate.a = 0.0
	panel_activacion.scale = Vector2(0.90, 0.90)


func _entrada_escalonada() -> void:
	var piezas: Array[Control] = [
		activ_kicker,
		activ_titulo,
		activ_sub,
		activ_chips,
		activ_nota,
		activ_miembro,
		activ_botones,
	]
	for i in piezas.size():
		var pieza: Control = piezas[i]
		if pieza == null:
			continue
		var retardo := 0.26 + 0.055 * float(i)
		pieza.modulate.a = 0.0
		_actualizar_pivote(pieza)
		pieza.scale = Vector2(0.96, 0.96)

		var tw := create_tween().set_parallel(true)
		tw.tween_property(pieza, "modulate:a", 1.0, 0.30).set_delay(retardo).set_trans(
			Tween.TRANS_SINE
		)
		tw.tween_property(pieza, "scale", Vector2.ONE, 0.36).set_delay(retardo).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(Tween.EASE_OUT)

	_actualizar_pivote(activ_separador)
	activ_separador.modulate.a = 0.0
	activ_separador.scale = Vector2(0.15, 1.0)
	var tw_sep := create_tween().set_parallel(true)
	tw_sep.tween_property(activ_separador, "scale:x", 1.0, 0.42).set_delay(0.22).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)
	tw_sep.tween_property(activ_separador, "modulate:a", 1.0, 0.22).set_delay(0.22)


func _animar_crest_loop() -> void:
	if _tw_halo and _tw_halo.is_valid():
		_tw_halo.kill()
	_tw_halo = create_tween().set_loops()
	_tw_halo.tween_property(activ_halo, "modulate:a", 0.45, 2.2).set_trans(
		Tween.TRANS_SINE
	)
	_tw_halo.tween_property(activ_halo, "modulate:a", 0.9, 2.2).set_trans(
		Tween.TRANS_SINE
	)

	if _tw_icono and _tw_icono.is_valid():
		_tw_icono.kill()
	_tw_icono = create_tween().set_loops()
	_tw_icono.tween_property(activ_icono, "position:y", _icono_base.y - 6.0, 1.8).set_trans(
		Tween.TRANS_SINE
	)
	_tw_icono.tween_property(activ_icono, "position:y", _icono_base.y, 1.8).set_trans(
		Tween.TRANS_SINE
	)

	var estilo := activ_anillo.get_theme_stylebox("panel") as StyleBoxFlat
	if estilo:
		var anillo := estilo.duplicate() as StyleBoxFlat
		activ_anillo.add_theme_stylebox_override("panel", anillo)
		if _tw_anillo and _tw_anillo.is_valid():
			_tw_anillo.kill()
		_tw_anillo = create_tween().set_loops()
		_tw_anillo.tween_property(
			anillo, "border_color", Color(0.88, 0.68, 0.28, 0.62), 1.9
		).set_trans(Tween.TRANS_SINE)
		_tw_anillo.tween_property(
			anillo, "border_color", Color(0.88, 0.68, 0.28, 0.20), 1.9
		).set_trans(Tween.TRANS_SINE)


func _lanzar_particulas(centro: Vector2) -> void:
	if activ_particulas == null:
		return
	for previo in activ_particulas.get_children():
		previo.queue_free()

	for i in 18:
		var chispa := ColorRect.new()
		var lado := randf_range(4.0, 9.0)
		chispa.size = Vector2(lado, lado)
		chispa.position = centro - Vector2(lado, lado) * 0.5
		chispa.pivot_offset = Vector2(lado, lado) * 0.5
		chispa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chispa.color = Color(
			1.0, randf_range(0.72, 0.92), randf_range(0.34, 0.56), 0.95
		)
		activ_particulas.add_child(chispa)

		var angulo := randf_range(0.0, TAU)
		var destino := centro + Vector2(cos(angulo), sin(angulo)) * randf_range(
			110.0, 290.0
		)
		var tw := chispa.create_tween().set_parallel(true)
		tw.tween_property(chispa, "position", destino, randf_range(0.55, 0.95)).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(Tween.EASE_OUT)
		tw.tween_property(chispa, "modulate:a", 0.0, randf_range(0.45, 0.80)).set_delay(0.10)
		tw.tween_property(chispa, "scale", Vector2(0.2, 0.2), 0.72)
		tw.chain().tween_callback(chispa.queue_free)

	for i in 5:
		var moneda := TextureRect.new()
		moneda.texture = MONEDA
		moneda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		moneda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		moneda.size = Vector2(28, 28)
		moneda.position = centro - Vector2(14, 14)
		moneda.pivot_offset = Vector2(14, 14)
		moneda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		activ_particulas.add_child(moneda)

		var ang := lerpf(-PI * 0.88, -PI * 0.12, float(i) / 4.0)
		var salto := randf_range(150.0, 250.0)
		var destino_m := centro + Vector2(cos(ang), sin(ang)) * salto + Vector2(
			0.0, randf_range(40.0, 90.0)
		)
		var twm := moneda.create_tween().set_parallel(true)
		twm.tween_property(moneda, "position", destino_m, randf_range(0.62, 0.90)).set_trans(
			Tween.TRANS_QUAD
		).set_ease(Tween.EASE_OUT)
		twm.tween_property(moneda, "rotation", randf_range(-3.0, 3.0), 0.8)
		twm.tween_property(moneda, "modulate:a", 0.0, 0.42).set_delay(0.40)
		twm.tween_property(moneda, "scale", Vector2(0.45, 0.45), 0.82)
		twm.chain().tween_callback(moneda.queue_free)


func _cerrar_activacion() -> void:
	if overlay_activacion == null or not overlay_activacion.visible:
		return
	if _tw_halo and _tw_halo.is_valid():
		_tw_halo.kill()
	if _tw_icono and _tw_icono.is_valid():
		_tw_icono.kill()
	if _tw_anillo and _tw_anillo.is_valid():
		_tw_anillo.kill()
	_tw_halo = null
	_tw_icono = null
	_tw_anillo = null
	activ_icono.position = _icono_base

	var tw := create_tween().set_parallel(true)
	tw.tween_property(overlay_activacion, "modulate:a", 0.0, 0.18)
	tw.tween_property(panel_activacion, "scale", Vector2(0.96, 0.96), 0.18)
	tw.chain().tween_callback(overlay_activacion.hide)


func _reclamar_desde_activacion() -> void:
	_cerrar_activacion()
	await get_tree().create_timer(0.20).timeout
	if not DatosUsuario.puede_reclamar_pase():
		_mostrar_toast("TU PRIMER PREMIO YA ESTA RECLAMADO")
		return
	_on_reclamar_pressed()


func _reproducir(reproductor: AudioStreamPlayer) -> void:
	if reproductor == null or reproductor.stream == null:
		return
	reproductor.stop()
	reproductor.play()


func _volver() -> void:
	if ResourceLoader.exists(ESCENA_MENU):
		get_tree().change_scene_to_file(ESCENA_MENU)
	else:
		get_tree().quit()


func _input(evento: InputEvent) -> void:
	if not _drag_activo:
		return
	if evento is InputEventMouseMotion:
		var mm := evento as InputEventMouseMotion
		var dx := mm.position.x - _drag_inicio_x
		var dy := mm.position.y - _drag_inicio_y
		if absf(dx) > 12.0 or absf(dy) > 12.0:
			_drag_movido = true
		if _drag_movido and is_instance_valid(_scroll_pase):
			_scroll_pase.scroll_horizontal = maxi(0, _drag_scroll_inicio - int(dx))
	elif evento is InputEventMouseButton:
		var mb := evento as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var dist := absf(mb.position.x - _drag_inicio_x) + absf(mb.position.y - _drag_inicio_y)
			var fue_click := (not _drag_movido) and dist <= 14.0
			var c_ref := _carta_presionada
			_drag_activo = false
			_drag_movido = false
			_carta_presionada = null
			if fue_click and is_instance_valid(c_ref):
				_activar_tarjeta(c_ref)
	elif evento is InputEventScreenDrag:
		var sd := evento as InputEventScreenDrag
		var dx_t := sd.position.x - _drag_inicio_x
		var dy_t := sd.position.y - _drag_inicio_y
		if absf(dx_t) > 12.0 or absf(dy_t) > 12.0:
			_drag_movido = true
		if _drag_movido and is_instance_valid(_scroll_pase):
			_scroll_pase.scroll_horizontal = maxi(0, _drag_scroll_inicio - int(dx_t))
	elif evento is InputEventScreenTouch:
		var st := evento as InputEventScreenTouch
		if not st.pressed:
			var dist_t := absf(st.position.x - _drag_inicio_x) + absf(st.position.y - _drag_inicio_y)
			var fue_click_t := (not _drag_movido) and dist_t <= 14.0
			var c_ref_t := _carta_presionada
			_drag_activo = false
			_drag_movido = false
			_carta_presionada = null
			if fue_click_t and is_instance_valid(c_ref_t):
				_activar_tarjeta(c_ref_t)


func _on_tarjeta_gui_input(evento: InputEvent, carta: PanelContainer) -> void:
	# Solo registrar el inicio; _input decide con precision si fue arrastre o click limpio
	if evento is InputEventMouseButton:
		var clic := evento as InputEventMouseButton
		if clic.button_index == MOUSE_BUTTON_LEFT and clic.pressed:
			_drag_activo = true
			_drag_movido = false
			_drag_inicio_x = clic.global_position.x
			_drag_inicio_y = clic.global_position.y
			_carta_presionada = carta
			if is_instance_valid(_scroll_pase):
				_drag_scroll_inicio = _scroll_pase.scroll_horizontal
	elif evento is InputEventScreenTouch:
		var st := evento as InputEventScreenTouch
		if st.pressed:
			_drag_activo = true
			_drag_movido = false
			_drag_inicio_x = st.position.x
			_drag_inicio_y = st.position.y
			_carta_presionada = carta
			if is_instance_valid(_scroll_pase):
				_drag_scroll_inicio = _scroll_pase.scroll_horizontal


func _activar_tarjeta(carta: PanelContainer) -> void:
	if String(carta.get_meta("estado", "")) == "disponible":
		_on_reclamar_pressed()
	else:
		var dia_num := int(carta.get_meta("dia_num", 1))
		var p_dict: Variant = carta.get_meta("premio_dict", {})
		if p_dict is Dictionary:
			_mostrar_preview_dia(dia_num, p_dict as Dictionary)


func _mostrar_preview_dia(dia: int, premio: Dictionary) -> void:
	if is_instance_valid(_preview_modal):
		_preview_modal.queue_free()

	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.03, 0.04, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_preview_modal = overlay

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 620)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.07, 0.09, 0.96)
	st.set_corner_radius_all(16)
	st.set_border_width_all(1)
	st.border_color = Color(0.88, 0.68, 0.28, 0.65)
	st.set_content_margin_all(24)
	st.shadow_size = 20
	st.shadow_color = Color(0, 0, 0, 0.65)
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var titulo := Label.new()
	var hito := str(premio.get("titulo", ""))
	titulo.text = "DIA %d · %s" % [dia, hito] if not hito.is_empty() else "PREMIO DEL DIA %d" % dia
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if FONT: titulo.add_theme_font_override("font", FONT)
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", C_AMBER_BRIGHT)
	vb.add_child(titulo)

	var media_box := PanelContainer.new()
	media_box.custom_minimum_size = Vector2(0, 380)
	var st_m := StyleBoxFlat.new()
	st_m.bg_color = Color(0.03, 0.04, 0.06, 0.92)
	st_m.set_corner_radius_all(12)
	st_m.set_border_width_all(1)
	st_m.border_color = C_BORDER_FROST
	st_m.set_content_margin_all(8)
	media_box.add_theme_stylebox_override("panel", st_m)
	vb.add_child(media_box)

	var acc_id := str(premio.get("accesorio_id", ""))
	var vol_id := str(premio.get("volante_id", ""))
	var tarjeta_url := str(premio.get("tarjeta_url", ""))
	var pases := int(premio.get("pases_mapa", 0))
	var esm := int(premio.get("esmeraldas", 0))
	var mon := float(premio.get("monedas", 0.0))

	if acc_id == "Chaqueta_Maleta_Pantera":
		media_box.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/espalda/maleta_pantera/Maleta_Pantera.glb", Vector2i(780, 360)))
	elif acc_id == "Pantalon_Pantera":
		media_box.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/pantalones/pantalon_pantera/Pantalon_Pantera.glb", Vector2i(780, 360)))
	elif acc_id == "Zapatilla_NT":
		media_box.add_child(_crear_viewport_3d_premio("res://modelos3d/personajes/Jugador/accesorios/zapatos/zapatilla_nt/Zapatilla_NT.glb", Vector2i(780, 360)))
	elif vol_id == "volante_pantera":
		media_box.add_child(_crear_viewport_3d_premio("res://modelos3d/vehiculos/volantes/volante_pantera.glb", Vector2i(780, 360)))
	elif vol_id == "madera_cromo":
		media_box.add_child(_crear_viewport_3d_premio("res://modelos3d/vehiculos/volantes/volante_madera_cromo.glb", Vector2i(780, 360)))
	elif not tarjeta_url.is_empty() and ResourceLoader.exists(tarjeta_url):
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = load(tarjeta_url) as Texture2D
		media_box.add_child(tr)
	else:
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ruta := _ruta_icono_premio(pases, esm, mon)
		if ResourceLoader.exists(ruta):
			tr.texture = load(ruta) as Texture2D
		media_box.add_child(tr)

	var info_panel := PanelContainer.new()
	var st_info := StyleBoxFlat.new()
	st_info.bg_color = Color(0.09, 0.10, 0.12, 0.90)
	st_info.set_corner_radius_all(12)
	st_info.set_border_width_all(1)
	st_info.border_color = C_BORDER_FROST
	st_info.set_content_margin_all(14)
	info_panel.add_theme_stylebox_override("panel", st_info)
	vb.add_child(info_panel)

	var detalles := Label.new()
	var partes: Array[String] = []
	if mon > 0.0: partes.append("+$ %s" % _miles(int(mon)))
	partes.append("+%s XP" % _miles(int(premio.get("experiencia", 0))))
	if esm > 0: partes.append("+%d Esmeraldas" % esm)
	if pases > 0: partes.append("+%d Pase de Mapa" % pases)
	if not str(premio.get("volante_nombre", "")).is_empty(): partes.append("%s (Exclusivo para Ken T800)" % str(premio.get("volante_nombre", "")))
	if not str(premio.get("accesorio_nombre", "")).is_empty(): partes.append(str(premio.get("accesorio_nombre", "")))
	if not tarjeta_url.is_empty(): partes.append("Tarjeta de Perfil Pantera")
	detalles.text = "  ·  ".join(partes)
	detalles.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if FONT: detalles.add_theme_font_override("font", FONT)
	detalles.add_theme_font_size_override("font_size", 18)
	detalles.add_theme_color_override("font_color", C_TEXT)
	info_panel.add_child(detalles)

	var btn_c := Button.new()
	btn_c.text = "CERRAR"
	btn_c.custom_minimum_size = Vector2(200, 50)
	btn_c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_aplicar_boton_fantasma(btn_c, 18)
	btn_c.pressed.connect(func():
		if is_instance_valid(overlay):
			overlay.queue_free()
	)
	vb.add_child(btn_c)

	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.20)


func _on_fondo_compra_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
		_cerrar_compra()


func _on_fondo_recompensa_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
		_cerrar_recompensa()


func _on_reloj_timeout() -> void:
	if not DatosUsuario.tiene_pase_elite():
		return
	var puede := DatosUsuario.puede_reclamar_pase()
	if puede != _puede_reclamar:
		_actualizar_vista()
		return
	if puede:
		return
	var cuenta := _texto_cuenta_atras(DatosUsuario.segundos_hasta_proximo_pase())
	label_proximo.text = "PROXIMO RECLAMO EN " + cuenta
	btn_reclamar.text = "RECLAMADO · " + cuenta


# ═══════════════════════════════════════════════════════════════════════
# ANIMACIONES
# ═══════════════════════════════════════════════════════════════════════

func _animar_entrada() -> void:
	modulate.a = 0.0
	await get_tree().process_frame
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.30)

	for i in 3:
		var ctrl: Control = [header, panel_hero, panel_dias][i]
		if ctrl == null:
			continue
		_actualizar_pivote(ctrl)
		ctrl.modulate.a = 0.0
		ctrl.scale = Vector2(0.98, 0.98)
		tw.tween_property(ctrl, "modulate:a", 1.0, 0.26).set_delay(0.04 * float(i))
		tw.tween_property(ctrl, "scale", Vector2.ONE, 0.32).set_delay(0.04 * float(i))


func _animar_brillos() -> void:
	if brillo_ambar:
		brillo_ambar.modulate.a = 0.8
		var tw: Tween = create_tween().set_loops()
		tw.tween_property(brillo_ambar, "modulate:a", 0.45, 4.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(brillo_ambar, "modulate:a", 0.9, 4.5).set_trans(Tween.TRANS_SINE)
	if brillo_frio:
		brillo_frio.modulate.a = 0.55
		var tw2 := create_tween().set_loops()
		tw2.tween_property(brillo_frio, "modulate:a", 0.85, 6.0).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(brillo_frio, "modulate:a", 0.5, 6.0).set_trans(Tween.TRANS_SINE)


func _mostrar_overlay(overlay: Control, panel: Control) -> void:
	if overlay.visible:
		return
	overlay.visible = true
	overlay.modulate.a = 0.0
	await get_tree().process_frame
	_actualizar_pivote(panel)
	panel.scale = Vector2(0.94, 0.94)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)


func _ocultar_overlay(overlay: Control, panel: Control) -> void:
	if not overlay.visible:
		return
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 0.0, 0.14)
	tw.tween_property(panel, "scale", Vector2(0.97, 0.97), 0.14)
	tw.chain().tween_callback(overlay.hide)


func _flotar_texto(carta: Control, texto: String) -> void:
	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_AMBER_BRIGHT)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 50
	lbl.size = Vector2(260, 40)
	add_child(lbl)
	var centro := carta.get_global_rect().get_center() - global_position
	lbl.position = centro - Vector2(130, 20)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 74.0, 1.0).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


func _escalar_control(ctrl: Control, factor: float) -> void:
	if ctrl == null:
		return
	var previo = ctrl.get_meta("tw_escala") if ctrl.has_meta("tw_escala") else null
	if previo is Tween and previo.is_valid():
		previo.kill()
	var tw: Tween = ctrl.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(factor, factor), 0.16)
	ctrl.set_meta("tw_escala", tw)


func _preparar_boton(btn: Button, escala_hover: float) -> void:
	if btn == null:
		return
	btn.resized.connect(_actualizar_pivote.bind(btn))
	btn.mouse_entered.connect(_on_boton_hover.bind(btn, escala_hover))
	btn.mouse_exited.connect(_on_boton_hover.bind(btn, 1.0))
	btn.button_down.connect(_on_boton_down.bind(btn))
	btn.button_up.connect(_on_boton_up.bind(btn, escala_hover))
	_actualizar_pivote(btn)


func _on_boton_hover(btn: Button, factor: float) -> void:
	if btn.disabled:
		_escalar_control(btn, 1.0)
		return
	_escalar_control(btn, factor)


func _on_boton_down(btn: Button) -> void:
	if not btn.disabled:
		_escalar_control(btn, 0.97)


func _on_boton_up(btn: Button, escala_hover: float) -> void:
	if btn.disabled:
		_escalar_control(btn, 1.0)
		return
	var dentro := btn.get_global_rect().has_point(get_global_mouse_position())
	_escalar_control(btn, escala_hover if dentro else 1.0)


func _actualizar_pivote(ctrl: Control) -> void:
	if ctrl:
		ctrl.pivot_offset = ctrl.size * 0.5


func _pulso_etiqueta(ctrl: Control) -> void:
	if ctrl == null:
		return
	_actualizar_pivote(ctrl)
	var previo = ctrl.get_meta("tw_escala") if ctrl.has_meta("tw_escala") else null
	if previo is Tween and previo.is_valid():
		previo.kill()
	var tw: Tween = ctrl.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(1.06, 1.06), 0.12)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.20)
	ctrl.set_meta("tw_escala", tw)


# ═══════════════════════════════════════════════════════════════════════
# TOAST Y FORMATO
# ═══════════════════════════════════════════════════════════════════════

func _mostrar_toast(texto: String) -> void:
	if toast_label == null or toast_panel == null:
		return
	toast_label.text = texto
	toast_panel.visible = true
	toast_panel.modulate.a = 0.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	var tw: Tween = create_tween()
	tw.tween_property(toast_panel, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.2)
	tw.tween_property(toast_panel, "modulate:a", 0.0, 0.28)
	tw.tween_callback(_ocultar_toast)
	_toast_tween = tw


func _ocultar_toast() -> void:
	if toast_panel:
		toast_panel.visible = false


func _texto_cuenta_atras(segundos: int) -> String:
	var total := maxi(segundos, 0)
	var horas := int(floor(float(total) / 3600.0))
	var minutos := int(floor(float(total % 3600) / 60.0))
	return "%02dH %02dM" % [horas, minutos]


func _fecha_legible(iso: String) -> String:
	var partes := iso.split("-")
	if partes.size() != 3:
		return "HOY"
	return "%s/%s/%s" % [partes[2], partes[1], partes[0]]


func _formatear_dinero(valor: float) -> String:
	var absoluto := absf(valor)
	var entero := int(floor(absoluto))
	var centavos := int(round((absoluto - float(entero)) * 100.0))
	if centavos >= 100:
		entero += 1
		centavos = 0

	var texto := "$ " + _miles(entero)
	if centavos > 0:
		texto += ",%02d" % centavos
	if valor < 0.0:
		texto = "-" + texto
	return texto


func _miles(valor: int) -> String:
	var digitos := str(absi(valor))
	var salida := ""
	for i in range(digitos.length()):
		if i > 0 and (digitos.length() - i) % 3 == 0:
			salida += "."
		salida += digitos[i]
	return "-" + salida if valor < 0 else salida
