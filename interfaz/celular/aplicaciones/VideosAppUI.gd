extends Control
class_name VideosAppUI

## ══════════════════════════════════════════════════════════════════════════════
##  VideosAppUI.gd — App "YouTube" para la tableta iPad Pro de Nuestra Tierra
##  • En Windows / macOS / Linux (godot_wry instalado): incrusta la página real
##    de YouTube mediante el nodo WebView dentro del área de la tableta.
##  • En Android / iOS: usa singleton nativo WebView si existe, o abre YouTube
##    / YouTube Music en la app/navegador del dispositivo (audio en 2º plano).
## ══════════════════════════════════════════════════════════════════════════════

signal volver_pressed

const SAVE_PATH := "user://videos_yt_data.cfg"
const FONT_PATH := "res://recursos/fonts/Moderniz.otf"

const C_CARD := Color(0.09, 0.105, 0.135, 0.90)
const C_CARD_ELEV := Color(0.13, 0.15, 0.19, 0.94)
const C_BORDER := Color(0.84, 0.88, 0.94, 0.18)
const C_CRIMSON := Color(0.92, 0.24, 0.26, 0.95)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.94)
const C_TEXT := Color(0.96, 0.97, 0.99, 0.98)
const C_MUTED := Color(0.68, 0.73, 0.80, 0.92)

const CATEGORIAS_RAPIDAS: Array = [
	{"titulo": "Vallenato", "query": "vallenato mix para viajar"},
	{"titulo": "Salsa Clasica", "query": "salsa clasica colombiana mix"},
	{"titulo": "Musica Popular", "query": "musica popular colombiana mix"},
	{"titulo": "Reggaeton", "query": "reggaeton mix exitos"},
	{"titulo": "Rock en Espanol", "query": "rock en espanol clasicos mix"},
	{"titulo": "Lo-Fi Carretera", "query": "lofi chill driving music"},
	{"titulo": "Trailers y Camiones", "query": "tractomulas colombia carretera"},
	{"titulo": "Noticias Colombia", "query": "noticias colombia en vivo"},
]

var _font: FontFile = null
var _search_input: LineEdit = null
var _status_label: Label = null
var _recents_vbox: VBoxContainer = null
var _recents: Array[String] = []
var _favorites: Array[Dictionary] = []
var _favs_vbox: VBoxContainer = null

var _wry_webview: Control = null
var _wry_disponible: bool = false
var _tiene_nt_webview: bool = false
var _nt_webview: Object = null
var _nt_webview_creado: bool = false
var _tiene_webview_singleton: bool = false
var _webview_holder: Control = null
var _last_os_rect: Rect2 = Rect2()


func _ready() -> void:
	_font = load(FONT_PATH) as FontFile
	_wry_disponible = ClassDB.class_exists("WebView")
	_tiene_nt_webview = Engine.has_singleton("NTWebView")
	if _tiene_nt_webview:
		_nt_webview = Engine.get_singleton("NTWebView")
	_tiene_webview_singleton = _tiene_nt_webview or Engine.has_singleton("WebView") or Engine.has_singleton("GodotWebView")
	_cargar_datos()
	_construir_ui()
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _process(delta: float) -> void:
	if is_instance_valid(_webview_holder) and is_visible_in_tree():
		if is_instance_valid(_wry_webview):
			_sincronizar_rect_webview()
			_zoom_timer += delta
			if _zoom_timer >= 0.4:
				_zoom_timer = 0.0
				_aplicar_zoom_youtube()
		elif _tiene_nt_webview and _nt_webview_creado:
			_sincronizar_rect_webview()


func _sincronizar_rect_webview(forzar: bool = false) -> void:
	if not is_instance_valid(_webview_holder):
		return
	var vp := get_viewport()
	if not vp:
		return
	var hr: Rect2 = _webview_holder.get_global_rect()
	if hr.size.x <= 4.0 or hr.size.y <= 4.0:
		return
	# Convertir coordenadas lógicas de Godot (canvas_items 2392x1080) a píxeles reales de la ventana OS
	var xform: Transform2D = vp.get_final_transform()
	var os_pos: Vector2 = xform * hr.position
	var os_end: Vector2 = xform * hr.end
	var os_size: Vector2 = (os_end - os_pos).max(Vector2(100, 100))
	var os_rect := Rect2(os_pos.round(), os_size.round())

	if not forzar and os_rect == _last_os_rect:
		return
	_last_os_rect = os_rect

	# Inset mínimo de 2px para no tapar el borde fino del contenedor
	var pad := Vector2(2, 2)
	var final_pos := os_rect.position + pad
	var final_size := (os_rect.size - pad * 2.0).max(Vector2(64, 64))

	if is_instance_valid(_wry_webview):
		_wry_webview.position = final_pos
		_wry_webview.size = final_size
		if _wry_webview.has_method("resize"):
			_wry_webview.call("resize")
	elif _tiene_nt_webview and _nt_webview != null:
		if not _nt_webview_creado:
			_nt_webview_creado = true
			_nt_webview.call("open", "https://m.youtube.com", int(final_pos.x), int(final_pos.y), int(final_size.x), int(final_size.y))
		else:
			_nt_webview.call("setRect", int(final_pos.x), int(final_pos.y), int(final_size.x), int(final_size.y))


func _on_visibility_changed() -> void:
	var vis := is_visible_in_tree()
	if _tiene_nt_webview and _nt_webview != null and not Engine.is_editor_hint():
		if vis:
			_last_os_rect = Rect2()
			if _nt_webview_creado:
				_nt_webview.call("setVisible", true)
			call_deferred("_sincronizar_rect_webview", true)
		else:
			# Ocultar sin pausar ni destruir para que YouTube siga reproduciendose con la tableta cerrada
			if _nt_webview_creado:
				_nt_webview.call("setVisible", false)
		return
	if _wry_disponible and not Engine.is_editor_hint():
		if vis:
			_asegurar_webview_instanciado()
		else:
			_destruir_webview()
			return
	if is_instance_valid(_wry_webview):
		_wry_webview.visible = vis
		if vis:
			_last_os_rect = Rect2()
			call_deferred("_sincronizar_rect_webview", true)


func _asegurar_webview_instanciado() -> void:
	if is_instance_valid(_wry_webview) or not _wry_disponible or Engine.is_editor_hint():
		return
	var wv_instance = ClassDB.instantiate("WebView")
	if wv_instance is Control:
		_wry_webview = wv_instance as Control
		_wry_webview.name = "YouTubeWebView"
		_wry_webview.set("full_window_size", false)
		_wry_webview.set("url", "https://www.youtube.com")
		_wry_webview.top_level = true
		_wry_webview.visible = true
		add_child(_wry_webview)
		_last_os_rect = Rect2()
		call_deferred("_sincronizar_rect_webview", true)
		call_deferred("_aplicar_zoom_youtube")


func _destruir_webview() -> void:
	if is_instance_valid(_wry_webview):
		_wry_webview.queue_free()
		_wry_webview = null


func _construir_ui() -> void:
	for c in get_children():
		c.queue_free()
	_wry_webview = null

	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.052, 0.068, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	if (_wry_disponible or _tiene_nt_webview) and not Engine.is_editor_hint():
		_construir_ui_webview_embebido()
	else:
		_construir_ui_launcher_movil()


# ══════════════════════════════════════════════════════════════════════════════
#  MODO EMBEBIDO REAL (Godot WRY — Windows / macOS / Linux)
#  Solo la página de YouTube, sin barra superior redundante y con zoom 82%.
# ══════════════════════════════════════════════════════════════════════════════
const YT_ZOOM_FACTOR := 0.82
var _zoom_timer: float = 0.0

func _construir_ui_webview_embebido() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 78)
	add_child(margin)

	# Contenedor del WebView nativo incrustado (ocupa toda el área útil)
	_webview_holder = PanelContainer.new()
	_webview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_webview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_webview_holder.clip_contents = true
	var wh_st := StyleBoxFlat.new()
	wh_st.bg_color = Color(0.06, 0.06, 0.07, 1.0)
	wh_st.set_border_width_all(1)
	wh_st.border_color = C_BORDER
	wh_st.set_corner_radius_all(20)
	_webview_holder.add_theme_stylebox_override("panel", wh_st)
	margin.add_child(_webview_holder)

	# Carga diferida: no crear WebView2 nativo hasta que la app YouTube sea visible
	# (en Windows/Godot 4.8 un WebView oculto roba el foco del teclado del juego).
	if is_visible_in_tree():
		_asegurar_webview_instanciado()

func _aplicar_zoom_youtube() -> void:
	if not is_instance_valid(_wry_webview):
		return
	if "zoom" in _wry_webview:
		_wry_webview.set("zoom", 1.0)
	if _wry_webview.has_method("eval"):
		var pct := int(round(YT_ZOOM_FACTOR * 100.0))
		var js := "try{var fs=!!(document.fullscreenElement||document.webkitFullscreenElement||document.querySelector('.ytp-fullscreen'));document.documentElement.style.background='#000';if(document.body){document.body.style.background='#000';}document.documentElement.style.zoom=fs?'100%%':'%d%%';}catch(e){}" % pct
		_wry_webview.call("eval", js)


# ══════════════════════════════════════════════════════════════════════════════
#  MODO LAUNCHER (Android / iOS o vista previa de Editor)
# ══════════════════════════════════════════════════════════════════════════════
func _construir_ui_launcher_movil() -> void:
	var glow := TextureRect.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.88, 0.18, 0.22, 0.18), Color(0.88, 0.18, 0.22, 0.0)])
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = g
	glow.texture = gt
	glow.anchor_left = 0.25; glow.anchor_right = 1.0
	glow.anchor_top = -0.25; glow.anchor_bottom = 0.65
	add_child(glow)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 86)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 20)
	margin.add_child(root)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 18)
	root.add_child(hdr)

	var ico := TextureRect.new()
	ico.texture = load("res://recursos/iconos app/app_videos.svg") as Texture2D
	ico.custom_minimum_size = Vector2(68, 68)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr.add_child(ico)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	var title_lbl := Label.new()
	title_lbl.text = "Play NT"
	title_lbl.add_theme_font_size_override("font_size", 42)
	title_lbl.add_theme_color_override("font_color", C_TEXT)
	if _font: title_lbl.add_theme_font_override("font", _font)
	title_box.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Videos y musica en vivo"
	sub_lbl.add_theme_font_size_override("font_size", 20)
	sub_lbl.add_theme_color_override("font_color", C_MUTED)
	title_box.add_child(sub_lbl)

	var btn_home_yt := _crear_boton("Abrir Videos", C_AMBER, Vector2(230, 62), 20)
	btn_home_yt.pressed.connect(func(): _abrir_url("https://www.youtube.com", "Abriendo videos..."))
	hdr.add_child(btn_home_yt)

	var btn_music_yt := _crear_boton("Abrir Musica", Color(0.14, 0.17, 0.22, 0.95), Vector2(230, 62), 20, C_AMBER)
	btn_music_yt.pressed.connect(func(): _abrir_url("https://music.youtube.com", "Abriendo musica..."))
	hdr.add_child(btn_music_yt)

	var search_card := _crear_tarjeta(16)
	root.add_child(search_card)

	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 14)
	search_card.add_child(search_row)

	_search_input = LineEdit.new()
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.custom_minimum_size = Vector2(0, 68)
	_search_input.placeholder_text = "Buscar video, cancion o pegar enlace..."
	_search_input.add_theme_font_size_override("font_size", 22)
	_search_input.add_theme_color_override("font_color", C_TEXT)
	_search_input.add_theme_color_override("placeholder_color", C_MUTED)
	var sl_st := StyleBoxFlat.new()
	sl_st.bg_color = Color(0.06, 0.07, 0.09, 0.95)
	sl_st.set_border_width_all(1)
	sl_st.border_color = C_BORDER
	sl_st.set_corner_radius_all(18)
	sl_st.content_margin_left = 22; sl_st.content_margin_right = 18
	var sl_foc := sl_st.duplicate() as StyleBoxFlat
	sl_foc.border_color = C_CRIMSON
	_search_input.add_theme_stylebox_override("normal", sl_st)
	_search_input.add_theme_stylebox_override("focus", sl_foc)
	_search_input.text_submitted.connect(func(_t: String): _ejecutar_busqueda())
	search_row.add_child(_search_input)

	var btn_buscar := _crear_boton("Buscar", C_CRIMSON, Vector2(160, 68), 22)
	btn_buscar.pressed.connect(_ejecutar_busqueda)
	search_row.add_child(btn_buscar)

	var btn_guardar := _crear_boton("Favorito", Color(0.14, 0.16, 0.21, 0.95), Vector2(160, 68), 20, C_AMBER)
	btn_guardar.pressed.connect(_guardar_favorito_actual)
	search_row.add_child(btn_guardar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	scroll.add_child(body)

	var cat_lbl := Label.new()
	cat_lbl.text = "Explorar rapido"
	cat_lbl.add_theme_font_size_override("font_size", 24)
	cat_lbl.add_theme_color_override("font_color", C_AMBER)
	if _font: cat_lbl.add_theme_font_override("font", _font)
	body.add_child(cat_lbl)

	var cat_grid := GridContainer.new()
	cat_grid.columns = 4
	cat_grid.add_theme_constant_override("h_separation", 14)
	cat_grid.add_theme_constant_override("v_separation", 14)
	body.add_child(cat_grid)

	for item in CATEGORIAS_RAPIDAS:
		var t: String = str(item["titulo"])
		var q: String = str(item["query"])
		var cb := _crear_boton(t, C_CARD_ELEV, Vector2(0, 74), 20, C_BORDER)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func(): _buscar_en_youtube(q, t))
		cat_grid.add_child(cb)

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	body.add_child(split)

	var fav_card := _crear_tarjeta(18)
	fav_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(fav_card)
	_favs_vbox = VBoxContainer.new()
	_favs_vbox.add_theme_constant_override("separation", 10)
	fav_card.add_child(_favs_vbox)

	var rec_card := _crear_tarjeta(18)
	rec_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(rec_card)
	_recents_vbox = VBoxContainer.new()
	_recents_vbox.add_theme_constant_override("separation", 10)
	rec_card.add_child(_recents_vbox)

	var info_card := _crear_tarjeta(14)
	body.add_child(info_card)
	_status_label = Label.new()
	if _wry_disponible:
		_status_label.text = "Godot WRY listo: al ejecutar la escena en Windows se mostrara YouTube embebido aqui."
	elif _tiene_webview_singleton:
		_status_label.text = "WebView nativo detectado: YouTube se incrustara dentro de la tableta."
	else:
		_status_label.text = "En Android/iOS se abre en la app o navegador nativo de YouTube (en Windows se muestra embebido con Godot WRY)."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", C_MUTED)
	info_card.add_child(_status_label)

	_refrescar_listas()


func _ejecutar_busqueda() -> void:
	if not is_instance_valid(_search_input):
		return
	var raw := _search_input.text.strip_edges()
	if raw.is_empty():
		_abrir_url("https://www.youtube.com", "YouTube abierto")
		return
	if raw.begins_with("http://") or raw.begins_with("https://") or raw.contains("youtube.com") or raw.contains("youtu.be"):
		var url := raw if raw.begins_with("http") else ("https://" + raw)
		_registrar_reciente(raw)
		_abrir_url(url, "Abriendo enlace de YouTube...")
	else:
		_buscar_en_youtube(raw, raw)


func _buscar_en_youtube(query: String, etiqueta: String = "") -> void:
	var shown := query if etiqueta.is_empty() else etiqueta
	_registrar_reciente(shown)
	var url := "https://www.youtube.com/results?search_query=" + query.uri_encode()
	_abrir_url(url, "Buscando \"%s\" en YouTube..." % shown)


func _guardar_favorito_actual() -> void:
	if not is_instance_valid(_search_input):
		return
	var raw := _search_input.text.strip_edges()
	if raw.is_empty():
		if is_instance_valid(_status_label):
			_status_label.text = "Escribe una busqueda o pega un enlace para guardarlo en favoritos."
		return
	var es_url := raw.begins_with("http") or raw.contains("youtube.com") or raw.contains("youtu.be")
	var target := (raw if raw.begins_with("http") else "https://" + raw) if es_url else ("https://www.youtube.com/results?search_query=" + raw.uri_encode())
	var entry := {"nombre": raw.left(34), "url": target}
	for f in _favorites:
		if str(f.get("url", "")) == target:
			return
	_favorites.push_front(entry)
	if _favorites.size() > 10:
		_favorites.resize(10)
	_guardar_datos()
	_refrescar_listas()
	if is_instance_valid(_status_label):
		_status_label.text = "Guardado en favoritos: " + str(entry["nombre"])


func _registrar_reciente(texto: String) -> void:
	_recents.erase(texto)
	_recents.push_front(texto)
	if _recents.size() > 8:
		_recents.resize(8)
	_guardar_datos()
	_refrescar_listas()


func _refrescar_listas() -> void:
	if is_instance_valid(_favs_vbox):
		for c in _favs_vbox.get_children():
			c.queue_free()
		var ft := Label.new()
		ft.text = "Favoritos"
		ft.add_theme_font_size_override("font_size", 22)
		ft.add_theme_color_override("font_color", C_AMBER)
		if _font: ft.add_theme_font_override("font", _font)
		_favs_vbox.add_child(ft)
		if _favorites.is_empty():
			var em := Label.new()
			em.text = "Sin favoritos aun. Escribe algo arriba y pulsa Favorito."
			em.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			em.add_theme_font_size_override("font_size", 18)
			em.add_theme_color_override("font_color", C_MUTED)
			_favs_vbox.add_child(em)
		else:
			for f in _favorites:
				var nm: String = str(f.get("nombre", "Video"))
				var u: String = str(f.get("url", "https://www.youtube.com"))
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var b := _crear_boton(nm, C_CARD_ELEV, Vector2(0, 56), 18, C_BORDER)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(func(): _abrir_url(u, "Abriendo " + nm))
				row.add_child(b)
				var del := _crear_boton("×", Color(0.42, 0.14, 0.14, 0.90), Vector2(56, 56), 22)
				del.pressed.connect(func():
					_favorites.erase(f)
					_guardar_datos()
					_refrescar_listas()
				)
				row.add_child(del)
				_favs_vbox.add_child(row)

	if is_instance_valid(_recents_vbox):
		for c in _recents_vbox.get_children():
			c.queue_free()
		var rt := Label.new()
		rt.text = "Recientes"
		rt.add_theme_font_size_override("font_size", 22)
		rt.add_theme_color_override("font_color", C_TEXT)
		if _font: rt.add_theme_font_override("font", _font)
		_recents_vbox.add_child(rt)
		if _recents.is_empty():
			var em2 := Label.new()
			em2.text = "Tus busquedas recientes apareceran aqui."
			em2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			em2.add_theme_font_size_override("font_size", 18)
			em2.add_theme_color_override("font_color", C_MUTED)
			_recents_vbox.add_child(em2)
		else:
			for r in _recents:
				var q_txt := r
				var rb := _crear_boton(q_txt, C_CARD_ELEV, Vector2(0, 56), 18, C_BORDER)
				rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				rb.pressed.connect(func():
					if q_txt.begins_with("http"):
						_abrir_url(q_txt, "Abriendo enlace...")
					else:
						_buscar_en_youtube(q_txt, q_txt)
				)
				_recents_vbox.add_child(rb)


func _abrir_url(url: String, msg: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = msg
	if _tiene_nt_webview and _nt_webview != null and _nt_webview.has_method("loadUrl"):
		_nt_webview.call("loadUrl", url)
		if is_visible_in_tree():
			_nt_webview.call("setVisible", true)
			call_deferred("_sincronizar_rect_webview", true)
		return
	if is_instance_valid(_wry_webview) and _wry_webview.has_method("load_url"):
		_wry_webview.call("load_url", url)
		return
	if Engine.has_singleton("WebView"):
		var wv = Engine.get_singleton("WebView")
		if wv.has_method("open"):
			wv.open(url)
			return
	if Engine.has_singleton("GodotWebView"):
		var gwv = Engine.get_singleton("GodotWebView")
		if gwv.has_method("open_url"):
			gwv.open_url(url)
			return
	OS.shell_open(url)


func _crear_tarjeta(pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = C_CARD
	st.set_border_width_all(1)
	st.border_color = C_BORDER
	st.set_corner_radius_all(22)
	st.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", st)
	return p


func _crear_boton(txt: String, bg: Color, min_sz: Vector2, font_sz: int, border: Color = Color(1, 1, 1, 0.14)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", C_TEXT)
	if _font: b.add_theme_font_override("font", _font)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_border_width_all(1)
	st.border_color = border
	st.set_corner_radius_all(16)
	st.content_margin_left = 16; st.content_margin_right = 16
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = bg.lightened(0.08)
	hov.border_color = C_AMBER
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _cargar_datos() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var r = cfg.get_value("yt", "recents", [])
		if r is Array:
			_recents.clear()
			for it in r:
				_recents.append(str(it))
		var f = cfg.get_value("yt", "favorites", [])
		if f is Array:
			_favorites.clear()
			for it in f:
				if it is Dictionary:
					_favorites.append(it)


func _guardar_datos() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("yt", "recents", _recents)
	cfg.set_value("yt", "favorites", _favorites)
	cfg.save(SAVE_PATH)
