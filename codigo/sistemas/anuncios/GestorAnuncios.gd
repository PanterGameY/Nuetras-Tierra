extends Node

## Gestor central de anuncios AdMob (Poing Studios 5.x).
## Usa los IDs oficiales de PRUEBA de Google. En PC/editor no existe el SDK
## nativo, asi que el flujo se simula para poder validar la interfaz.

signal inicializacion_terminada(ok: bool)
signal banner_cargado
signal banner_cerrado
signal intersticial_cargado
signal intersticial_cerrado
signal recompensado_cargado
signal recompensa_obtenida(cantidad: int, tipo: String)
signal anuncio_fallido(formato: String, mensaje: String)
signal simulacion_ejecutada(formato: String)

const MODO_PRUEBA := true
const RECOMPENSA_SIMULADA := 25

# IDs oficiales de prueba de Google. No cobran y no requieren cuenta.
const BANNER_ANDROID := "ca-app-pub-3940256099942544/6300978111"
const BANNER_IOS := "ca-app-pub-3940256099942544/2934735716"
const INTERSTICIAL_ANDROID := "ca-app-pub-3940256099942544/1033173712"
const INTERSTICIAL_IOS := "ca-app-pub-3940256099942544/4411468910"
const RECOMPENSADO_ANDROID := "ca-app-pub-3940256099942544/5224354917"
const RECOMPENSADO_IOS := "ca-app-pub-3940256099942544/1712485313"

var modo_simulado := true
var inicializado := false
var banner_visible := false

var _banner = null
var _intersticial = null
var _recompensado = null
var _cargando_intersticial := false
var _cargando_recompensado := false
var _mostrar_intersticial_pendiente := false
var _mostrar_recompensado_pendiente := false
var _reward_listener = null
var _recompensa_entregada_actual := false


func _ready() -> void:
	var es_movil := OS.get_name() == "Android" or OS.get_name() == "iOS"
	modo_simulado = not es_movil or not Engine.has_singleton("PoingGodotAdMob")
	if modo_simulado:
		inicializado = true
		inicializacion_terminada.emit(true)
	else:
		_inicializar_mobile_ads()


func _inicializar_mobile_ads() -> void:
	if inicializado:
		return
	var listener = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = _al_terminar_inicializacion
	MobileAds.initialize(listener)


func _al_terminar_inicializacion(_estado) -> void:
	inicializado = true
	inicializacion_terminada.emit(true)


func plataforma() -> String:
	return OS.get_name()


func modo_texto() -> String:
	if modo_simulado:
		return "SIMULACION PC (sin SDK nativo)"
	return "NATIVO ANDROID/IOS CON IDS DE PRUEBA"


# ---------------------------------------------------------------------------
# Banner
# ---------------------------------------------------------------------------

func mostrar_banner() -> void:
	if modo_simulado:
		banner_visible = true
		_simular("BANNER")
		return
	if _banner == null:
		_crear_banner()
	if _banner == null:
		return
	banner_visible = true
	_banner.load_ad(AdRequest.new())
	_banner.show()


func ocultar_banner() -> void:
	banner_visible = false
	if modo_simulado:
		banner_cerrado.emit()
		return
	if _banner:
		_banner.hide()


func destruir_banner() -> void:
	banner_visible = false
	if modo_simulado:
		banner_cerrado.emit()
		return
	if _banner:
		_banner.destroy()
		_banner = null


func _crear_banner() -> void:
	var listener = AdListener.new()
	listener.on_ad_loaded = func() -> void:
		banner_cargado.emit()
	listener.on_ad_failed_to_load = func(error) -> void:
		anuncio_fallido.emit("BANNER", str(error.message))
	listener.on_ad_closed = func() -> void:
		banner_cerrado.emit()
	var tamano = AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
	_banner = AdView.new(_id_banner(), tamano, AdPosition.BOTTOM)
	_banner.ad_listener = listener


# ---------------------------------------------------------------------------
# Intersticial
# ---------------------------------------------------------------------------

func cargar_intersticial() -> void:
	if modo_simulado:
		_simular("INTERSTICIAL")
		return
	if _cargando_intersticial:
		return
	_cargando_intersticial = true
	var callback = InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = _al_cargar_intersticial
	callback.on_ad_failed_to_load = func(error) -> void:
		_cargando_intersticial = false
		_mostrar_intersticial_pendiente = false
		anuncio_fallido.emit("INTERSTICIAL", str(error.message))
	InterstitialAdLoader.new().load(_id_intersticial(), AdRequest.new(), callback)


func _verificar_anticheat_anuncios(formato: String) -> bool:
	if not has_node("/root/AntiCheat"):
		return true
	var ac := get_node("/root/AntiCheat")
	if ac and ac.has_method("verificar_anuncios_disponibles"):
		var res: Dictionary = ac.verificar_anuncios_disponibles()
		if not res.get("ok", true):
			anuncio_fallido.emit(formato, str(res.get("motivo", "Anuncios bloqueados por VPN o bloqueador.")))
			return false
	return true


func mostrar_intersticial() -> void:
	if not _verificar_anticheat_anuncios("INTERSTICIAL"):
		return
	if modo_simulado:
		_simular("INTERSTICIAL")
		return
	if _intersticial:
		_intersticial.show()
		return
	_mostrar_intersticial_pendiente = true
	cargar_intersticial()


func _al_cargar_intersticial(ad) -> void:
	_cargando_intersticial = false
	_intersticial = ad
	var contenido = FullScreenContentCallback.new()
	contenido.on_ad_dismissed_full_screen_content = func() -> void:
		_intersticial = null
		intersticial_cerrado.emit()
	contenido.on_ad_failed_to_show_full_screen_content = func(error) -> void:
		_intersticial = null
		anuncio_fallido.emit("INTERSTICIAL", str(error.message))
	ad.full_screen_content_callback = contenido
	intersticial_cargado.emit()
	if _mostrar_intersticial_pendiente:
		_mostrar_intersticial_pendiente = false
		_intersticial.show()


# ---------------------------------------------------------------------------
# Recompensado
# ---------------------------------------------------------------------------

func cargar_recompensado() -> void:
	if modo_simulado:
		_simular("RECOMPENSADO")
		return
	if _cargando_recompensado:
		return
	_cargando_recompensado = true
	var callback = RewardedAdLoadCallback.new()
	callback.on_ad_loaded = _al_cargar_recompensado
	callback.on_ad_failed_to_load = func(error) -> void:
		_cargando_recompensado = false
		anuncio_fallido.emit("RECOMPENSADO", str(error.message))
	RewardedAdLoader.new().load(_id_recompensado(), AdRequest.new(), callback)


func mostrar_recompensado() -> void:
	if not _verificar_anticheat_anuncios("RECOMPENSADO"):
		return
	if modo_simulado:
		_simular("RECOMPENSADO")
		return
	if _recompensado:
		_mostrar_recompensado()
		return
	_mostrar_recompensado_pendiente = true
	cargar_recompensado()


func _al_cargar_recompensado(ad) -> void:
	_cargando_recompensado = false
	_recompensado = ad
	var contenido = FullScreenContentCallback.new()
	contenido.on_ad_dismissed_full_screen_content = func() -> void:
		_recompensado = null
		intersticial_cerrado.emit()
	contenido.on_ad_failed_to_show_full_screen_content = func(error) -> void:
		_recompensado = null
		anuncio_fallido.emit("RECOMPENSADO", str(error.message))
	ad.full_screen_content_callback = contenido
	recompensado_cargado.emit()
	if _mostrar_recompensado_pendiente:
		_mostrar_recompensado_pendiente = false
		_mostrar_recompensado()


func _mostrar_recompensado() -> void:
	_recompensa_entregada_actual = false
	if has_node("/root/AntiCheat"):
		var ac := get_node("/root/AntiCheat")
		if ac and ac.network_ads:
			ac.network_ads.registrar_inicio_anuncio_recompensado()
	if _reward_listener == null:
		_reward_listener = OnUserEarnedRewardListener.new()
		_reward_listener.on_user_earned_reward = func(item) -> void:
			if _recompensa_entregada_actual:
				return
			if has_node("/root/AntiCheat"):
				var ac := get_node("/root/AntiCheat")
				if ac and ac.has_method("validar_recompensa_anuncio"):
					var val: Dictionary = ac.validar_recompensa_anuncio(false)
					if not val.get("ok", true):
						anuncio_fallido.emit("RECOMPENSADO", "Recompensa rechazada por AntiCheat: %s" % str(val.get("motivo", "")))
						return
			_recompensa_entregada_actual = true
			recompensa_obtenida.emit(int(item.amount), str(item.type))
	_recompensado.show(_reward_listener)


# ---------------------------------------------------------------------------
# Simulacion para PC / editor
# ---------------------------------------------------------------------------

var _overlay_simulado: CanvasLayer = null

func _simular(formato: String) -> void:
	simulacion_ejecutada.emit(formato)
	await get_tree().create_timer(0.3).timeout
	if formato == "BANNER":
		banner_cargado.emit()
	elif formato == "INTERSTICIAL":
		intersticial_cargado.emit()
		_mostrar_overlay_simulado("INTERSTICIAL", false)
	elif formato == "RECOMPENSADO":
		recompensado_cargado.emit()
		_mostrar_overlay_simulado("RECOMPENSADO", true)


func _mostrar_overlay_simulado(formato: String, es_recompensado: bool) -> void:
	if is_instance_valid(_overlay_simulado):
		_overlay_simulado.queue_free()

	var capa := CanvasLayer.new()
	capa.layer = 128
	_overlay_simulado = capa

	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.03, 0.04, 0.05, 0.88)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	capa.add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 360)
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	estilo_panel.border_color = Color(0.88, 0.68, 0.28, 0.85)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(14)
	estilo_panel.content_margin_left = 32
	estilo_panel.content_margin_right = 32
	estilo_panel.content_margin_top = 28
	estilo_panel.content_margin_bottom = 28
	estilo_panel.shadow_size = 10
	estilo_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var lbl_badge := Label.new()
	lbl_badge.text = "GOOGLE ADMOB — ANUNCIO DE PRUEBA (SIMULACIÓN PC)"
	lbl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_badge.add_theme_font_size_override("font_size", 16)
	lbl_badge.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	vbox.add_child(lbl_badge)

	var lbl_titulo := Label.new()
	lbl_titulo.text = "ANUNCIO " + formato
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 32)
	lbl_titulo.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	vbox.add_child(lbl_titulo)

	var lbl_desc := Label.new()
	lbl_desc.text = "En Android/iOS aquí se muestra el anuncio real de prueba de Google.\nID Android: " + (_id_recompensado() if es_recompensado else _id_intersticial())
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 18)
	lbl_desc.add_theme_color_override("font_color", Color(0.78, 0.81, 0.85, 0.88))
	vbox.add_child(lbl_desc)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "ESPERA 5s..." if es_recompensado else "CERRAR ANUNCIO Y CONTINUAR"
	btn_cerrar.disabled = es_recompensado
	btn_cerrar.custom_minimum_size = Vector2(360, 56)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_cerrar.add_theme_font_size_override("font_size", 20)
	var estilo_btn := StyleBoxFlat.new()
	estilo_btn.bg_color = Color(0.88, 0.68, 0.28, 0.92) if es_recompensado else Color(0.78, 0.28, 0.26, 0.95)
	estilo_btn.set_corner_radius_all(10)
	estilo_btn.shadow_size = 5
	var estilo_btn_dis := StyleBoxFlat.new()
	estilo_btn_dis.bg_color = Color(0.16, 0.18, 0.22, 0.85)
	estilo_btn_dis.border_color = Color(0.78, 0.81, 0.85, 0.22)
	estilo_btn_dis.set_border_width_all(1)
	estilo_btn_dis.set_corner_radius_all(10)
	btn_cerrar.add_theme_stylebox_override("normal", estilo_btn)
	btn_cerrar.add_theme_stylebox_override("hover", estilo_btn)
	btn_cerrar.add_theme_stylebox_override("pressed", estilo_btn)
	btn_cerrar.add_theme_stylebox_override("disabled", estilo_btn_dis)
	btn_cerrar.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0) if es_recompensado else Color(1.0, 1.0, 1.0, 1.0))
	btn_cerrar.add_theme_color_override("font_disabled_color", Color(0.78, 0.81, 0.85, 0.65))
	btn_cerrar.pressed.connect(func() -> void:
		if is_instance_valid(capa):
			capa.queue_free()
		_overlay_simulado = null
		if es_recompensado:
			recompensa_obtenida.emit(RECOMPENSA_SIMULADA, "esmeraldas")
		intersticial_cerrado.emit()
	)
	vbox.add_child(btn_cerrar)

	if es_recompensado:
		var btn_cancelar := Button.new()
		btn_cancelar.text = "CANCELAR (SIN RECOMPENSA)"
		btn_cancelar.custom_minimum_size = Vector2(360, 48)
		btn_cancelar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_cancelar.add_theme_font_size_override("font_size", 16)
		var estilo_canc := StyleBoxFlat.new()
		estilo_canc.bg_color = Color(0.78, 0.28, 0.26, 0.90)
		estilo_canc.set_corner_radius_all(10)
		btn_cancelar.add_theme_stylebox_override("normal", estilo_canc)
		btn_cancelar.add_theme_stylebox_override("hover", estilo_canc)
		btn_cancelar.add_theme_stylebox_override("pressed", estilo_canc)
		btn_cancelar.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		btn_cancelar.pressed.connect(func() -> void:
			if is_instance_valid(capa):
				capa.queue_free()
			_overlay_simulado = null
			intersticial_cerrado.emit()
		)
		vbox.add_child(btn_cancelar)

		var restante: Array[int] = [5]
		var timer_ad := Timer.new()
		timer_ad.wait_time = 1.0
		timer_ad.one_shot = false
		timer_ad.autostart = true
		timer_ad.timeout.connect(func() -> void:
			if not is_instance_valid(capa) or not is_instance_valid(btn_cerrar):
				return
			restante[0] -= 1
			if restante[0] > 0:
				btn_cerrar.text = "ESPERA %ds..." % restante[0]
			else:
				timer_ad.stop()
				btn_cerrar.disabled = false
				btn_cerrar.text = "COMPLETAR Y CONTINUAR"
		)
		capa.add_child(timer_ad)

	get_tree().root.add_child(capa)
	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# IDs de prueba
# ---------------------------------------------------------------------------

func _id_banner() -> String:
	if OS.get_name() == "iOS":
		return BANNER_IOS
	return BANNER_ANDROID


func _id_intersticial() -> String:
	if OS.get_name() == "iOS":
		return INTERSTICIAL_IOS
	return INTERSTICIAL_ANDROID


func _id_recompensado() -> String:
	if OS.get_name() == "iOS":
		return RECOMPENSADO_IOS
	return RECOMPENSADO_ANDROID
