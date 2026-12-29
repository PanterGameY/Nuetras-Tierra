extends Control

# ==============================================================================
# MISIONES_MENU.GD - Centro de Despacho de Trabajos y Misiones "Nuestra Tierra"
# Estilo de Mundo Abierto Civil (GTA sin armas): KM, Tiempo, Búsqueda y Licencias
# Glassmorphism Automotriz
# ==============================================================================

signal mision_seleccionada(id_mision: String)
signal mision_aceptada(id_mision: String)

# Top Bar y Economía
@onready var btn_home: Button = $MainMargin/MainVBox/TopBar/BtnHome
@onready var barra_divisas: BarraDivisas = $MainMargin/MainVBox/TopBar/EconomyPill

# Filtros
@onready var btn_filtro_todos: Button = $MainMargin/MainVBox/FilterBar/BtnFiltroTodos
@onready var btn_filtro_km: Button = $MainMargin/MainVBox/FilterBar/BtnFiltroKm
@onready var btn_filtro_min: Button = $MainMargin/MainVBox/FilterBar/BtnFiltroMin
@onready var btn_filtro_busqueda: Button = $MainMargin/MainVBox/FilterBar/BtnFiltroBusqueda
@onready var btn_filtro_licencias: Button = $MainMargin/MainVBox/FilterBar/BtnFiltroLicencias

# Columna Izquierda: Listado
@onready var list_container: VBoxContainer = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxMisiones/ScrollMisiones/ListContainer
@onready var label_count: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxMisiones/HeaderListRow/LabelCount

# Columna Derecha: Dossier (Hero Card)
@onready var hero_icon_box: PanelContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/HeaderDossier/HeroIconBox
@onready var hero_icon: TextureRect = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/HeaderDossier/HeroIconBox/Center/HeroIcon
@onready var label_estado_activo: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/HeaderDossier/TitleCol/LabelEstadoActivo
@onready var titulo_contrato: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/HeaderDossier/TitleCol/TituloContrato
@onready var desc_contrato: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/DescContrato
@onready var label_val_vehiculo: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/ChipsRequisitos/ChipVehiculo/VBox/LabelValVehiculo
@onready var label_val_licencia: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/ChipsRequisitos/ChipLicencia/VBox/LabelValLicencia
@onready var hbox_rewards: HBoxContainer = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/HBoxRewards
@onready var label_progreso_val: Label = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/VBoxProgresoDetalle/HBoxProgresoInfo/LabelProgresoVal
@onready var progress_bar_detalle: ProgressBar = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/VBoxProgresoDetalle/ProgressBarDetalle
@onready var btn_aceptar_iniciar: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/VBoxAcciones/BtnAceptarIniciar
@onready var btn_cancelar_mision: Button = $MainMargin/MainVBox/ColumnsHBox/RightCard/Margin/VBoxDossier/VBoxAcciones/BtnCancelarMision
@onready var label_list_title: Label = $MainMargin/MainVBox/ColumnsHBox/LeftCard/Margin/VBoxMisiones/HeaderListRow/LabelListTitle

const RUTA_MAIN_MENU := "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
const RUTA_ESCENA_JUEGO := "res://interfaz/sistema/escena_carga.tscn"
const CONFIG_PATH := "user://misiones_guardadas.cfg"
const FONT_MODERNIZ := preload("res://recursos/fonts/Moderniz.otf")
const FONT_CREATO_MED := preload("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf")
const FONT_CREATO_BOLD := preload("res://recursos/fonts/creato_display/CreatoDisplay-Bold.otf")

const ICO_RUTA := preload("res://recursos/iconos_misiones/ico_ruta.svg")
const ICO_TIEMPO := preload("res://recursos/iconos_misiones/ico_tiempo.svg")
const ICO_CARGA := preload("res://recursos/iconos_misiones/ico_carga.svg")
const ICO_LICENCIA := preload("res://recursos/iconos_misiones/ico_licencia.svg")
const ICO_RACHA := preload("res://recursos/iconos_misiones/ico_racha.svg")
const ICO_XP := preload("res://recursos/iconos_misiones/ico_xp.svg")
const ICO_CHECK := preload("res://recursos/iconos_misiones/ico_check.svg")
const ICO_DINERO := preload("res://recursos/iconos_tienda/icono_billetes.png")
const ICO_ESMERALDA := preload("res://recursos/iconos_tienda/esm_50.png")

var _banner_diarias_panel: PanelContainer = null

var btn_filtro_diarias: Button = null
var _lbl_racha_diaria: Label = null
var _btn_cofre_diario: Button = null
var _timer_reloj_diario: Timer = null

var sfx_player: AudioStreamPlayer = null
var filtro_actual: String = "diarias" # "diarias", "todos", "km", "tiempo", "busqueda", "licencias"
var id_mision_seleccionada: String = "km_bogota_girardot"
var id_mision_activa: String = ""

# Base de datos canónica de misiones estilo mundo abierto civil / GTA sin armas
var catalogo_misiones: Array[Dictionary] = [
	# 1. KILOMETRAJE / RUTAS
	{
		"id": "km_bogota_girardot",
		"categoria": "km",
		"titulo": "Flete Cafetero: Bogotá - Girardot",
		"desc": "Conduce 35 km por la autopista y el descenso de montaña transportando bultos de café tipo exportación. Cada km registrado en el odómetro suma a tu liquidación.",
		"tipo_objetivo": "kilometros",
		"meta": 35.0,
		"unidad": "KM",
		"vehiculo": "Camión NPR / Kodiak",
		"licencia": "C1 / C2",
		"pago_dinero": 280000,
		"pago_xp": 450,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(120.0, 0.0, 450.0)
	},
	{
		"id": "km_la_linea",
		"categoria": "km",
		"titulo": "Desafío Cordillera: Alto de La Línea",
		"desc": "Maneja 50 km continuos de alta montaña y curvas cerradas. Requiere uso intensivo de freno de motor y control térmico del tractocamión para evitar volcamiento.",
		"tipo_objetivo": "kilometros",
		"meta": 50.0,
		"unidad": "KM",
		"vehiculo": "Tractomula T800 con Tráiler",
		"licencia": "C3 (Pesados)",
		"pago_dinero": 650000,
		"pago_xp": 900,
		"pago_esmeraldas": 5,
		"gps_coord": Vector3(-350.0, 25.0, 890.0)
	},
	{
		"id": "km_circuito_rapido",
		"categoria": "km",
		"titulo": "Circuito Expreso Sabana",
		"desc": "Recorre 15 km a velocidad constante sin choques para entregar paquetes ligeros entre los peajes de la sabana.",
		"tipo_objetivo": "kilometros",
		"meta": 15.0,
		"unidad": "KM",
		"vehiculo": "Sprinter / Duster / Mespark",
		"licencia": "B1 (Livianos)",
		"pago_dinero": 140000,
		"pago_xp": 250,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(200.0, 0.0, -150.0)
	},

	# 2. TRABAJOS TEMPORALES (MINUTOS)
	{
		"id": "min_repartidor",
		"categoria": "tiempo",
		"titulo": "Turno de Reparto Urbano",
		"desc": "Trabaja durante 5 minutos continuos en la furgoneta de encomiendas entregando cajas en los puntos comerciales de la ciudad.",
		"tipo_objetivo": "tiempo_min",
		"meta": 5.0,
		"unidad": "MIN",
		"vehiculo": "Sprinter Repartidor / Hiace",
		"licencia": "B1 / C1",
		"pago_dinero": 180000,
		"pago_xp": 300,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(45.0, 0.0, 30.0)
	},
	{
		"id": "min_montacargas",
		"categoria": "tiempo",
		"titulo": "Turno Logístico con Montacargas",
		"desc": "Opera 3 minutos en el patio de maniobras de la bodega cargando estibas y pallets industriales a las plataformas de los camiones.",
		"tipo_objetivo": "tiempo_min",
		"meta": 3.0,
		"unidad": "MIN",
		"vehiculo": "Forklift Industrial (Bodega)",
		"licencia": "Libre (Operario Patio)",
		"pago_dinero": 110000,
		"pago_xp": 220,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(-0.648, 0.0, 0.0)
	},
	{
		"id": "min_colectivo",
		"categoria": "tiempo",
		"titulo": "Turno de Colectivo Intermunicipal",
		"desc": "Conduce 8 minutos en servicio de transporte público realizando paradas de pasajeros en los paraderos autorizados de la ruta.",
		"tipo_objetivo": "tiempo_min",
		"meta": 8.0,
		"unidad": "MIN",
		"vehiculo": "Bus / Colectivo",
		"licencia": "C1 / C2",
		"pago_dinero": 380000,
		"pago_xp": 600,
		"pago_esmeraldas": 3,
		"gps_coord": Vector3(310.0, 0.0, -80.0)
	},

	# 3. BÚSQUEDA Y RECOLECCIÓN
	{
		"id": "busc_repuestos",
		"categoria": "busqueda",
		"titulo": "Repuestos Perdidos en la Trocha",
		"desc": "Un tractocamión derramó cajas de herramientas en la berma durante la noche. Explora la trocha a pie o en 4x4 y localiza las 3 cajas extraviadas.",
		"tipo_objetivo": "recoleccion",
		"meta": 3.0,
		"unidad": "CAJAS",
		"vehiculo": "A pie / Duster 4x4",
		"licencia": "Libre",
		"pago_dinero": 200000,
		"pago_xp": 400,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(85.0, 5.0, 220.0)
	},
	{
		"id": "busc_trailer",
		"categoria": "busqueda",
		"titulo": "Rescate de Tráiler Cisterna",
		"desc": "Localiza un remolque cisterna abandonado en los patios de la zona industrial, acopla la quinta rueda y transpórtalo al taller central.",
		"tipo_objetivo": "recoleccion",
		"meta": 1.0,
		"unidad": "TRÁILER",
		"vehiculo": "Tractomula T800 / T680",
		"licencia": "C3 (Tractomula)",
		"pago_dinero": 500000,
		"pago_xp": 750,
		"pago_esmeraldas": 4,
		"gps_coord": Vector3(-180.0, 0.0, 600.0)
	},
	{
		"id": "busc_esmeraldas",
		"categoria": "busqueda",
		"titulo": "Prospección de Esmeraldas en Miradores",
		"desc": "Explora a pie en primera persona los cerros y miradores naturales del valle para hallar 5 alijos minerales de esmeraldas sin tallar.",
		"tipo_objetivo": "recoleccion",
		"meta": 5.0,
		"unidad": "ALIJOS",
		"vehiculo": "A pie (Primera Persona)",
		"licencia": "Libre",
		"pago_dinero": 250000,
		"pago_xp": 500,
		"pago_esmeraldas": 15,
		"gps_coord": Vector3(450.0, 60.0, -320.0)
	},

	# 4. LICENCIAS Y HOMOLOGACIÓN RUNT
	{
		"id": "lic_c1_examen",
		"categoria": "licencias",
		"titulo": "Examen Licencia C1 (Camionetas y Reparto)",
		"desc": "Prueba oficial en pista de maniobras de la academia: prueba de arranque en pendiente, frenado en seco y parqueo en reversa con furgón.",
		"tipo_objetivo": "examen",
		"meta": 1.0,
		"unidad": "PRUEBA",
		"vehiculo": "Sprinter / Camioneta",
		"licencia": "B1 aprobada previa",
		"pago_dinero": 150000,
		"pago_xp": 350,
		"pago_esmeraldas": 0,
		"gps_coord": Vector3(12.0, 0.0, 80.0)
	},
	{
		"id": "lic_c2_examen",
		"categoria": "licencias",
		"titulo": "Examen Licencia C2 (Camiones Rígidos)",
		"desc": "Prueba de maniobra en camión de dos ejes (NPR/Kodiak): calibración de frenos de aire y estacionamiento en bahía de cargue estrecha.",
		"tipo_objetivo": "examen",
		"meta": 1.0,
		"unidad": "PRUEBA",
		"vehiculo": "Camión Rígido NPR",
		"licencia": "C1 aprobada",
		"pago_dinero": 350000,
		"pago_xp": 550,
		"pago_esmeraldas": 2,
		"gps_coord": Vector3(12.0, 0.0, 80.0)
	},
	{
		"id": "lic_c3_examen",
		"categoria": "licencias",
		"titulo": "Examen Maestro Licencia C3 (Tractomula)",
		"desc": "La prueba cumbre del transporte nacional: enganche de tractomula, maniobra de tijera controlada y parqueo de tráiler articulado.",
		"tipo_objetivo": "examen",
		"meta": 1.0,
		"unidad": "PRUEBA",
		"vehiculo": "Tractomula T800 + Tráiler",
		"licencia": "C2 aprobada",
		"pago_dinero": 800000,
		"pago_xp": 1000,
		"pago_esmeraldas": 5,
		"gps_coord": Vector3(12.0, 0.0, 80.0)
	}
]

# Diccionario de progreso guardado: id -> { "progreso": float, "completada": bool }
var progreso_misiones: Dictionary = {}

func _ready() -> void:
	_inicializar_audio()
	_estilizar_controles_base()
	_crear_ui_diarias()
	_cargar_progreso_archivo()
	_conectar_senales()
	_actualizar_economia_top()
	_filtrar_misiones("diarias")
	var lista_diarias := _obtener_misiones_diarias()
	if not lista_diarias.is_empty():
		_seleccionar_mision(str(lista_diarias[0]["id"]))
	else:
		_seleccionar_mision(id_mision_seleccionada)
	call_deferred("_animacion_entrada")

const SFX_CLICK_PATH := "res://recursos/efectos/ui_click_grave.wav"
const SFX_REWARD_PATH := "res://recursos/efectos/money.mp3"
var _stream_click: AudioStream = null
var _stream_reward: AudioStream = null

func _inicializar_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	add_child(sfx_player)
	if ResourceLoader.exists(SFX_CLICK_PATH):
		_stream_click = load(SFX_CLICK_PATH) as AudioStream
	if _stream_click == null and ClassDB.class_has_method(&"AudioStreamWAV", &"load_from_file"):
		_stream_click = AudioStreamWAV.load_from_file(SFX_CLICK_PATH)
	if _stream_click == null and ResourceLoader.exists("res://recursos/efectos/checkpoint.mp3"):
		_stream_click = load("res://recursos/efectos/checkpoint.mp3") as AudioStream
	if ResourceLoader.exists(SFX_REWARD_PATH):
		_stream_reward = load(SFX_REWARD_PATH) as AudioStream

func _play_sfx(path: String = "") -> void:
	if not sfx_player:
		return
	if path.is_empty():
		if _stream_click:
			sfx_player.stream = _stream_click
			sfx_player.volume_db = -6.0 if _stream_click.resource_path.ends_with("checkpoint.mp3") else 4.0
			sfx_player.play()
	elif path == SFX_REWARD_PATH and _stream_reward:
		sfx_player.stream = _stream_reward
		sfx_player.volume_db = -4.0
		sfx_player.play()
	elif ResourceLoader.exists(path):
		sfx_player.stream = load(path) as AudioStream
		sfx_player.volume_db = -6.0
		sfx_player.play()

func _conectar_senales() -> void:
	if btn_home:
		btn_home.pressed.connect(_on_btn_home_pressed)
	if btn_filtro_diarias:
		btn_filtro_diarias.pressed.connect(func(): _filtrar_misiones("diarias"))
	var md := get_node_or_null("/root/MisionesDiarias")
	if md and md.has_signal("misiones_actualizadas") and not md.misiones_actualizadas.is_connected(_refrescar_diarias_live):
		md.misiones_actualizadas.connect(_refrescar_diarias_live)

	if btn_filtro_todos:
		btn_filtro_todos.pressed.connect(func(): _filtrar_misiones("todos"))
	if btn_filtro_km:
		btn_filtro_km.pressed.connect(func(): _filtrar_misiones("km"))
	if btn_filtro_min:
		btn_filtro_min.pressed.connect(func(): _filtrar_misiones("tiempo"))
	if btn_filtro_busqueda:
		btn_filtro_busqueda.pressed.connect(func(): _filtrar_misiones("busqueda"))
	if btn_filtro_licencias:
		btn_filtro_licencias.pressed.connect(func(): _filtrar_misiones("licencias"))

	if btn_aceptar_iniciar:
		btn_aceptar_iniciar.pressed.connect(_on_btn_aceptar_iniciar_pressed)
	if btn_cancelar_mision:
		btn_cancelar_mision.pressed.connect(_on_btn_cancelar_mision_pressed)

func _actualizar_economia_top() -> void:
	var dinero = 0
	var esmeraldas = 0
	if DatosUsuario:
		if DatosUsuario.has_method("obtener_dinero"):
			dinero = DatosUsuario.obtener_dinero()
		elif "dinero" in DatosUsuario:
			dinero = DatosUsuario.dinero

		if DatosUsuario.has_method("obtener_esmeraldas"):
			esmeraldas = DatosUsuario.obtener_esmeraldas()
		elif "esmeraldas" in DatosUsuario:
			esmeraldas = DatosUsuario.esmeraldas

	if barra_divisas:
		barra_divisas.set_valores(float(dinero), int(esmeraldas))

func _icono_para_mision(mision: Dictionary) -> Texture2D:
	var cat: String = str(mision.get("categoria", ""))
	if cat == "diarias":
		var tipo: String = str(mision.get("tipo", ""))
		if tipo.contains("km") or tipo.contains("distancia") or tipo.contains("ruta"):
			return ICO_RUTA
		elif tipo.contains("tiempo") or tipo.contains("min"):
			return ICO_TIEMPO
		elif tipo.contains("carga") or tipo.contains("entrega"):
			return ICO_CARGA
		return ICO_RACHA
	elif cat == "km":
		return ICO_RUTA
	elif cat == "tiempo":
		return ICO_TIEMPO
	elif cat == "busqueda":
		return ICO_CARGA
	elif cat == "licencias":
		return ICO_LICENCIA
	return ICO_RUTA

func _filtrar_misiones(categoria: String) -> void:
	filtro_actual = categoria
	_actualizar_estilo_pills()

	if is_instance_valid(_banner_diarias_panel):
		_banner_diarias_panel.visible = (categoria == "diarias")

	# Limpiar contenedor de lista
	for c in list_container.get_children():
		c.queue_free()

	var filtradas: Array[Dictionary] = []
	if categoria == "diarias":
		filtradas = _obtener_misiones_diarias()
	else:
		for m in catalogo_misiones:
			if categoria == "todos" or m["categoria"] == categoria:
				filtradas.append(m)

	var tit_map := {
		"diarias": "DIARIAS",
		"todos": "TODAS",
		"km": "RUTAS",
		"tiempo": "TIEMPO",
		"busqueda": "CARGA",
		"licencias": "LICENCIAS",
	}
	if label_list_title:
		label_list_title.text = str(tit_map.get(categoria, "MISIONES"))
	if label_count:
		label_count.text = "%d" % filtradas.size()

	for mision in filtradas:
		var card = _crear_tarjeta_mision(mision)
		list_container.add_child(card)
	_actualizar_banner_diario()

func _estilizar_controles_base() -> void:
	if btn_aceptar_iniciar:
		btn_aceptar_iniciar.custom_minimum_size = Vector2(0, 96)
		btn_aceptar_iniciar.focus_mode = Control.FOCUS_NONE
		btn_aceptar_iniciar.add_theme_font_override("font", FONT_MODERNIZ)
		btn_aceptar_iniciar.add_theme_font_size_override("font_size", 28)
		var sb_an := StyleBoxFlat.new()
		sb_an.bg_color = Color(0.88, 0.68, 0.28, 0.95)
		sb_an.set_border_width_all(1)
		sb_an.border_color = Color(1.0, 0.9, 0.6, 0.85)
		sb_an.set_corner_radius_all(12)
		sb_an.shadow_color = Color(0.88, 0.68, 0.28, 0.25)
		sb_an.shadow_size = 8
		var sb_ah := sb_an.duplicate() as StyleBoxFlat
		sb_ah.bg_color = Color(0.95, 0.75, 0.34, 1.0)
		var sb_ap := sb_an.duplicate() as StyleBoxFlat
		sb_ap.bg_color = Color(0.76, 0.56, 0.20, 1.0)
		var sb_ad := StyleBoxFlat.new()
		sb_ad.bg_color = Color(0.10, 0.12, 0.14, 0.75)
		sb_ad.set_border_width_all(1)
		sb_ad.border_color = Color(0.78, 0.81, 0.85, 0.15)
		sb_ad.set_corner_radius_all(12)
		btn_aceptar_iniciar.add_theme_stylebox_override("normal", sb_an)
		btn_aceptar_iniciar.add_theme_stylebox_override("hover", sb_ah)
		btn_aceptar_iniciar.add_theme_stylebox_override("pressed", sb_ap)
		btn_aceptar_iniciar.add_theme_stylebox_override("disabled", sb_ad)
		btn_aceptar_iniciar.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
		btn_aceptar_iniciar.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.66, 0.85))

	if btn_cancelar_mision:
		btn_cancelar_mision.custom_minimum_size = Vector2(0, 76)
		btn_cancelar_mision.focus_mode = Control.FOCUS_NONE
		btn_cancelar_mision.add_theme_font_override("font", FONT_MODERNIZ)
		btn_cancelar_mision.add_theme_font_size_override("font_size", 24)
		var sb_cn := StyleBoxFlat.new()
		sb_cn.bg_color = Color(0.24, 0.10, 0.10, 0.85)
		sb_cn.set_border_width_all(1)
		sb_cn.border_color = Color(0.78, 0.28, 0.26, 0.65)
		sb_cn.set_corner_radius_all(10)
		var sb_ch := sb_cn.duplicate() as StyleBoxFlat
		sb_ch.bg_color = Color(0.78, 0.28, 0.26, 0.95)
		sb_ch.border_color = Color(1.0, 0.65, 0.65, 0.75)
		var sb_cp := sb_cn.duplicate() as StyleBoxFlat
		sb_cp.bg_color = Color(0.58, 0.18, 0.18, 0.95)
		btn_cancelar_mision.add_theme_stylebox_override("normal", sb_cn)
		btn_cancelar_mision.add_theme_stylebox_override("hover", sb_ch)
		btn_cancelar_mision.add_theme_stylebox_override("pressed", sb_cp)
		btn_cancelar_mision.add_theme_color_override("font_color", Color(0.95, 0.88, 0.88, 0.95))


func _actualizar_estilo_pills() -> void:
	var pills := [
		{"btn": btn_filtro_diarias, "cat": "diarias", "ico": ICO_RACHA},
		{"btn": btn_filtro_todos, "cat": "todos", "ico": null},
		{"btn": btn_filtro_km, "cat": "km", "ico": ICO_RUTA},
		{"btn": btn_filtro_min, "cat": "tiempo", "ico": ICO_TIEMPO},
		{"btn": btn_filtro_busqueda, "cat": "busqueda", "ico": ICO_CARGA},
		{"btn": btn_filtro_licencias, "cat": "licencias", "ico": ICO_LICENCIA},
	]
	for p in pills:
		var btn: Button = p["btn"] as Button
		if btn:
			var activo: bool = (filtro_actual == p["cat"])
			btn.custom_minimum_size = Vector2(0, 78)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_override("font", FONT_MODERNIZ)
			btn.add_theme_font_size_override("font_size", 24)
			if p["ico"] != null:
				btn.icon = p["ico"]
				btn.expand_icon = true
				btn.add_theme_constant_override("icon_max_width", 32)
				btn.add_theme_constant_override("h_separation", 10)
				btn.add_theme_color_override("icon_normal_color", Color(0.06, 0.07, 0.08, 1.0) if activo else Color(0.88, 0.68, 0.28, 0.92))
				btn.add_theme_color_override("icon_hover_color", Color(0.06, 0.07, 0.08, 1.0) if activo else Color(0.95, 0.78, 0.40, 1.0))
			btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0) if activo else Color(0.88, 0.90, 0.93, 0.95))
			btn.add_theme_color_override("font_hover_color", Color(0.06, 0.07, 0.08, 1.0) if activo else Color(0.95, 0.97, 1.0, 1.0))

			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(10)
			sb.content_margin_left = 16.0
			sb.content_margin_right = 16.0
			sb.content_margin_top = 8.0
			sb.content_margin_bottom = 8.0
			if activo:
				sb.bg_color = Color(0.88, 0.68, 0.28, 0.95)
				sb.set_border_width_all(1)
				sb.border_color = Color(1.0, 0.88, 0.58, 0.85)
				sb.shadow_color = Color(0.88, 0.68, 0.28, 0.28)
				sb.shadow_size = 6
			else:
				sb.bg_color = Color(0.08, 0.09, 0.11, 0.82)
				sb.set_border_width_all(1)
				sb.border_color = Color(0.78, 0.81, 0.85, 0.20)
			var sb_hov := sb.duplicate() as StyleBoxFlat
			if not activo:
				sb_hov.bg_color = Color(0.14, 0.16, 0.19, 0.92)
				sb_hov.border_color = Color(0.85, 0.88, 0.92, 0.42)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb_hov)
			btn.add_theme_stylebox_override("pressed", sb)

func _crear_estilo_tarjeta(es_seleccionada: bool, es_activa: bool, completada: bool, reclamada: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(1)
	if es_seleccionada:
		sb.bg_color = Color(0.13, 0.15, 0.19, 0.96)
		sb.border_color = Color(0.88, 0.68, 0.28, 0.95)
		sb.border_width_bottom = 2
		sb.shadow_color = Color(0.88, 0.68, 0.28, 0.18)
		sb.shadow_size = 8
	elif es_activa:
		sb.bg_color = Color(0.11, 0.13, 0.16, 0.92)
		sb.border_color = Color(0.88, 0.68, 0.28, 0.55)
	elif reclamada:
		sb.bg_color = Color(0.07, 0.08, 0.10, 0.72)
		sb.border_color = Color(0.78, 0.81, 0.85, 0.12)
	elif completada:
		sb.bg_color = Color(0.08, 0.11, 0.10, 0.86)
		sb.border_color = Color(0.24, 0.85, 0.48, 0.48)
	else:
		sb.bg_color = Color(0.09, 0.10, 0.12, 0.90)
		sb.border_color = Color(0.78, 0.81, 0.85, 0.20)
	return sb

func _crear_reward_chip(ico: Texture2D, texto: String, color_txt: Color, color_borde: Color, color_bg: Color, tinte_ico: Color = Color.WHITE) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(0, 92)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = color_bg
	sb.set_border_width_all(2)
	sb.border_color = color_borde
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(color_borde.r, color_borde.g, color_borde.b, 0.28)
	sb.shadow_size = 10
	sb.content_margin_left = 18.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	chip.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	chip.add_child(hb)

	if ico != null:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(48, 48)
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.texture = ico
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = tinte_ico
		hb.add_child(tr)

	var lbl := Label.new()
	lbl.text = texto
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", FONT_MODERNIZ)
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", color_txt)
	hb.add_child(lbl)
	return chip

func _crear_tarjeta_mision(mision: Dictionary) -> PanelContainer:
	var id: String = str(mision["id"])
	var es_diaria := id.begins_with("diaria_")
	var datos_prog: Dictionary = mision if es_diaria else progreso_misiones.get(id, {"progreso": 0.0, "completada": false})
	var completada: bool = bool(datos_prog.get("completada", false))
	var reclamada: bool = bool(datos_prog.get("reclamada", false))
	var es_activa: bool = (id_mision_activa == id) and not es_diaria
	var es_seleccionada: bool = (id_mision_seleccionada == id)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 168)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta("mision_id", id)
	card.set_meta("es_activa", es_activa)
	card.set_meta("completada", completada)
	card.set_meta("reclamada", reclamada)
	card.add_theme_stylebox_override("panel", _crear_estilo_tarjeta(es_seleccionada, es_activa, completada, reclamada))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	margin.add_child(hbox)

	# 1. Ícono de misión a la izquierda
	var ico_box := PanelContainer.new()
	ico_box.custom_minimum_size = Vector2(92, 92)
	ico_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_ico := StyleBoxFlat.new()
	sb_ico.bg_color = Color(0.12, 0.14, 0.17, 0.94)
	sb_ico.set_border_width_all(1)
	sb_ico.border_color = Color(0.24, 0.85, 0.48, 0.55) if completada else (Color(0.88, 0.68, 0.28, 0.60) if (es_seleccionada or es_activa) else Color(0.78, 0.81, 0.85, 0.18))
	sb_ico.set_corner_radius_all(16)
	ico_box.add_theme_stylebox_override("panel", sb_ico)
	var cc := CenterContainer.new()
	ico_box.add_child(cc)
	var tr_ico := TextureRect.new()
	tr_ico.custom_minimum_size = Vector2(52, 52)
	tr_ico.texture = ICO_CHECK if (completada or reclamada) else _icono_para_mision(mision)
	tr_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_ico.modulate = Color(0.26, 0.90, 0.52, 1.0) if completada else (Color(0.55, 0.60, 0.66, 0.8) if reclamada else Color(0.88, 0.68, 0.28, 0.95))
	cc.add_child(tr_ico)
	hbox.add_child(ico_box)

	# 2. Centro: Título corto + Barra de progreso limpia
	var mid_col := VBoxContainer.new()
	mid_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_col.add_theme_constant_override("separation", 12)
	hbox.add_child(mid_col)

	var lbl_tit := Label.new()
	lbl_tit.text = str(mision["titulo"])
	lbl_tit.clip_text = true
	lbl_tit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_tit.add_theme_color_override("font_color", Color(0.55, 0.60, 0.66, 0.85) if reclamada else Color(0.92, 0.94, 0.97, 1.0))
	lbl_tit.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_tit.add_theme_font_size_override("font_size", 26)
	mid_col.add_child(lbl_tit)

	var prog_val: float = float(datos_prog.get("progreso", 0.0))
	var meta_val: float = maxf(0.01, float(mision.get("meta", 1.0)))
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, 14)
	pb.show_percentage = false
	pb.max_value = meta_val
	pb.value = prog_val
	var sb_pbg := StyleBoxFlat.new()
	sb_pbg.bg_color = Color(0.04, 0.05, 0.07, 0.85)
	sb_pbg.set_corner_radius_all(7)
	var sb_pfill := StyleBoxFlat.new()
	sb_pfill.bg_color = Color(0.26, 0.90, 0.52, 0.95) if completada else Color(0.88, 0.68, 0.28, 0.95)
	sb_pfill.set_corner_radius_all(7)
	pb.add_theme_stylebox_override("background", sb_pbg)
	pb.add_theme_stylebox_override("fill", sb_pfill)
	mid_col.add_child(pb)

	# 3. Derecha: Chip compacto de recompensa / estado
	var chip_r := PanelContainer.new()
	chip_r.custom_minimum_size = Vector2(190, 58)
	chip_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_cr := StyleBoxFlat.new()
	sb_cr.bg_color = Color(0.07, 0.16, 0.10, 0.90) if completada else Color(0.11, 0.13, 0.16, 0.90)
	sb_cr.set_border_width_all(1)
	sb_cr.border_color = Color(0.26, 0.90, 0.52, 0.50) if completada else Color(0.78, 0.81, 0.85, 0.16)
	sb_cr.set_corner_radius_all(12)
	sb_cr.content_margin_left = 16.0
	sb_cr.content_margin_right = 16.0
	sb_cr.content_margin_top = 10.0
	sb_cr.content_margin_bottom = 10.0
	chip_r.add_theme_stylebox_override("panel", sb_cr)
	var hb_cr := HBoxContainer.new()
	hb_cr.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_cr.add_theme_constant_override("separation", 10)
	chip_r.add_child(hb_cr)

	var ico_cr := TextureRect.new()
	ico_cr.custom_minimum_size = Vector2(28, 28)
	ico_cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico_cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var lbl_cr := Label.new()
	lbl_cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_cr.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_cr.add_theme_font_size_override("font_size", 22)
	if reclamada:
		ico_cr.texture = ICO_CHECK
		ico_cr.modulate = Color(0.55, 0.60, 0.66, 0.85)
		lbl_cr.text = "LISTA"
		lbl_cr.add_theme_color_override("font_color", Color(0.55, 0.60, 0.66, 0.85))
	elif completada:
		ico_cr.texture = ICO_CHECK
		ico_cr.modulate = Color(0.26, 0.90, 0.52, 1.0)
		lbl_cr.text = "COBRAR"
		lbl_cr.add_theme_color_override("font_color", Color(0.26, 0.90, 0.52, 1.0))
	else:
		ico_cr.texture = ICO_DINERO
		lbl_cr.text = "$ " + _formatear_numero(int(mision["pago_dinero"]))
		lbl_cr.add_theme_color_override("font_color", Color(0.28, 0.88, 0.52, 1.0))
	hb_cr.add_child(ico_cr)
	hb_cr.add_child(lbl_cr)
	hbox.add_child(chip_r)

	# Interacción al hacer clic en la tarjeta
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_play_sfx()
			_seleccionar_mision(id)
	)

	return card

func _seleccionar_mision(id: String) -> void:
	id_mision_seleccionada = id
	var mision: Dictionary = {}
	for m in _obtener_misiones_diarias():
		if m["id"] == id:
			mision = m
			break
	if mision.is_empty():
		for m in catalogo_misiones:
			if m["id"] == id:
				mision = m
				break

	if mision.is_empty():
		return

	mision_seleccionada.emit(id)

	if list_container:
		for child in list_container.get_children():
			if child is PanelContainer and child.has_meta("mision_id"):
				var cid: String = str(child.get_meta("mision_id"))
				var c_act: bool = bool(child.get_meta("es_activa", false))
				var c_comp: bool = bool(child.get_meta("completada", false))
				var c_recl: bool = bool(child.get_meta("reclamada", false))
				child.add_theme_stylebox_override("panel", _crear_estilo_tarjeta(cid == id, c_act, c_comp, c_recl))

	# Actualizar columna derecha (Hero Card)
	if hero_icon:
		hero_icon.texture = _icono_para_mision(mision)
		hero_icon.modulate = Color(0.88, 0.68, 0.28, 1.0)
	if titulo_contrato:
		titulo_contrato.text = str(mision["titulo"]).to_upper()
	if desc_contrato:
		desc_contrato.text = str(mision["desc"])
	if label_val_vehiculo:
		label_val_vehiculo.text = str(mision["vehiculo"])
	if label_val_licencia:
		label_val_licencia.text = str(mision["licencia"])
	if hbox_rewards:
		for ch in hbox_rewards.get_children():
			ch.queue_free()
		hbox_rewards.add_child(_crear_reward_chip(
			ICO_DINERO,
			"$ " + _formatear_numero(int(mision["pago_dinero"])),
			Color(0.98, 0.86, 0.45, 1.0),
			Color(0.88, 0.68, 0.28, 0.92),
			Color(0.16, 0.14, 0.08, 0.95)
		))
		hbox_rewards.add_child(_crear_reward_chip(
			ICO_XP,
			str(mision["pago_xp"]) + " XP",
			Color(0.55, 0.84, 1.0, 1.0),
			Color(0.38, 0.72, 0.98, 0.88),
			Color(0.08, 0.13, 0.20, 0.95),
			Color(0.55, 0.84, 1.0, 1.0)
		))
		if int(mision["pago_esmeraldas"]) > 0:
			hbox_rewards.add_child(_crear_reward_chip(
				ICO_ESMERALDA,
				str(mision["pago_esmeraldas"]) + " ESM",
				Color(0.38, 0.96, 0.70, 1.0),
				Color(0.24, 0.92, 0.62, 0.92),
				Color(0.06, 0.18, 0.14, 0.95)
			))

	# Estado y Progreso
	var es_diaria := id.begins_with("diaria_")
	var es_anuncios: bool = es_diaria and str(mision.get("tipo", "")) == "anuncios"
	var datos_prog = mision if es_diaria else progreso_misiones.get(id, {"progreso": 0.0, "completada": false})
	var completada = bool(datos_prog.get("completada", false))
	var reclamada = bool(datos_prog.get("reclamada", false))
	var progreso_actual = float(datos_prog.get("progreso", 0.0))
	var meta = float(mision["meta"])
	var porcentaje = clamp(progreso_actual / max(0.01, meta), 0.0, 1.0) * 100.0

	if label_progreso_val:
		if es_anuncios:
			label_progreso_val.text = "ANUNCIOS VISTOS: %d / %d" % [int(progreso_actual), int(meta)]
		else:
			label_progreso_val.text = "%.1f / %.1f %s (%d%%)" % [progreso_actual, meta, mision["unidad"], int(porcentaje)]
	if progress_bar_detalle:
		progress_bar_detalle.max_value = meta
		progress_bar_detalle.value = progreso_actual

	var es_activa = (id_mision_activa == id) and not es_diaria

	if label_estado_activo:
		if reclamada:
			label_estado_activo.text = "RECLAMADA"
			label_estado_activo.add_theme_color_override("font_color", Color(0.55, 0.60, 0.66, 1.0))
		elif completada:
			label_estado_activo.text = "COMPLETADO"
			label_estado_activo.add_theme_color_override("font_color", Color(0.2, 0.85, 0.45, 1.0))
		elif es_anuncios:
			label_estado_activo.text = "ANUNCIOS (%d / %d)" % [int(progreso_actual), int(meta)]
			label_estado_activo.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0))
		elif es_diaria:
			label_estado_activo.text = "ACTIVA (AUTOMÁTICA)"
			label_estado_activo.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0))
		elif es_activa:
			label_estado_activo.text = "EN CURSO"
			label_estado_activo.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0))
		else:
			label_estado_activo.text = "DISPONIBLE"
			label_estado_activo.add_theme_color_override("font_color", Color(0.78, 0.81, 0.85, 0.8))

	# Configurar botones de acción
	if btn_aceptar_iniciar:
		if reclamada:
			btn_aceptar_iniciar.text = "RECOMPENSA RECLAMADA"
			btn_aceptar_iniciar.disabled = true
		elif completada:
			btn_aceptar_iniciar.text = "RECLAMAR RECOMPENSA" if es_diaria else "RECLAMAR PAGO FINAL"
			btn_aceptar_iniciar.disabled = false
		elif es_anuncios:
			btn_aceptar_iniciar.text = "MIRAR ANUNCIO (%d / %d)" % [int(progreso_actual), int(meta)]
			btn_aceptar_iniciar.disabled = false
		elif es_diaria:
			btn_aceptar_iniciar.text = "IR AL MUNDO A JUGAR"
			btn_aceptar_iniciar.disabled = false
		elif es_activa:
			btn_aceptar_iniciar.text = "INICIAR RECORRIDO EN EL MUNDO"
			btn_aceptar_iniciar.disabled = false
		else:
			btn_aceptar_iniciar.text = "ACEPTAR CONTRATO"
			btn_aceptar_iniciar.disabled = false

	if btn_cancelar_mision:
		btn_cancelar_mision.visible = es_activa and not completada

func _on_btn_aceptar_iniciar_pressed() -> void:
	if id_mision_seleccionada.begins_with("diaria_"):
		var md := get_node_or_null("/root/MisionesDiarias")
		if md:
			for m in _obtener_misiones_diarias():
				if str(m.get("id", "")) == id_mision_seleccionada:
					if bool(m.get("completada", false)) and not bool(m.get("reclamada", false)):
						var res: Dictionary = md.call("reclamar_mision", id_mision_seleccionada)
						if res.get("exito", false):
							_play_sfx(SFX_REWARD_PATH)
							_actualizar_economia_top()
							_filtrar_misiones(filtro_actual)
							_seleccionar_mision(id_mision_seleccionada)
						return
					elif str(m.get("tipo", "")) == "anuncios" and not bool(m.get("completada", false)):
						_play_sfx()
						var ga := get_node_or_null("/root/GestorAnuncios")
						if ga and ga.has_method("mostrar_recompensado"):
							ga.call("mostrar_recompensado")
						return
		_play_sfx()
		_ir_al_mundo_con_mision()
		return
	_play_sfx(SFX_REWARD_PATH)
	var datos_prog = progreso_misiones.get(id_mision_seleccionada, {"progreso": 0.0, "completada": false})

	# Si ya está completada, otorgar recompensa y finalizar
	if datos_prog.get("completada", false):
		_cobrar_recompensa_mision(id_mision_seleccionada)
		return

	# Si no estaba activa, aceptarla
	if id_mision_activa != id_mision_seleccionada:
		id_mision_activa = id_mision_seleccionada
		_guardar_progreso_archivo()
		_filtrar_misiones(filtro_actual)
		_seleccionar_mision(id_mision_seleccionada)
		mision_aceptada.emit(id_mision_activa)
		return

	# Si ya estaba activa, conducir al mundo principal
	_ir_al_mundo_con_mision()

func _on_btn_cancelar_mision_pressed() -> void:
	_play_sfx()
	id_mision_activa = ""
	_guardar_progreso_archivo()
	_filtrar_misiones(filtro_actual)
	_seleccionar_mision(id_mision_seleccionada)

func _cobrar_recompensa_mision(id: String) -> void:
	var mision: Dictionary = {}
	for m in _obtener_misiones_diarias():
		if m["id"] == id:
			mision = m
			break
	if mision.is_empty():
		for m in catalogo_misiones:
			if m["id"] == id:
				mision = m
				break
	if mision.is_empty():
		return

	if DatosUsuario:
		if DatosUsuario.has_method("agregar_dinero"):
			DatosUsuario.agregar_dinero(mision["pago_dinero"])
		elif "dinero" in DatosUsuario:
			DatosUsuario.dinero += mision["pago_dinero"]

		if DatosUsuario.has_method("agregar_experiencia"):
			DatosUsuario.agregar_experiencia(mision["pago_xp"])
		elif "experiencia" in DatosUsuario:
			DatosUsuario.experiencia += mision["pago_xp"]

		if mision["pago_esmeraldas"] > 0:
			if DatosUsuario.has_method("agregar_esmeraldas"):
				DatosUsuario.agregar_esmeraldas(mision["pago_esmeraldas"])
			elif "esmeraldas" in DatosUsuario:
				DatosUsuario.esmeraldas += mision["pago_esmeraldas"]

		if DatosUsuario.has_method("guardar_progreso"):
			DatosUsuario.guardar_progreso()

	_actualizar_economia_top()
	id_mision_activa = ""
	progreso_misiones.erase(id)
	_guardar_progreso_archivo()
	_filtrar_misiones(filtro_actual)
	_seleccionar_mision(id_mision_seleccionada)

func _ir_al_mundo_con_mision() -> void:
	# Configurar GPS o destino en CelularUI/DatosUsuario si existe
	var mision_activa_dict: Dictionary = {}
	for m in catalogo_misiones:
		if m["id"] == id_mision_activa:
			mision_activa_dict = m
			break

	var ruta_mapa_defecto := "res://mundo/editor_mapas/mapas_defecto/ciudad_prueba_grande.ntmap"
	var ruta_cargador := "res://mundo/cargador_mapas/CargadorMapas.tscn"
	Engine.set_meta("nt_mp_modo_activo", false)
	Engine.set_meta("nt_editor_mapa_ruta", ruta_mapa_defecto)
	Engine.set_meta("nt_editor_mapa_nombre", "ciudad_prueba_grande")

	if DatosUsuario:
		DatosUsuario.set_meta("mision_activa_id", id_mision_activa)
		if not mision_activa_dict.is_empty():
			DatosUsuario.set_meta("mision_activa_gps", mision_activa_dict["gps_coord"])

	var ps_precargada: PackedScene = null
	var net := get_node_or_null("/root/Network")
	if net and net.has_method("obtener_recurso_precargado"):
		ps_precargada = net.call("obtener_recurso_precargado", ruta_cargador) as PackedScene
	if ps_precargada == null and DatosUsuario and "escenas_precargadas" in DatosUsuario and DatosUsuario.escenas_precargadas.has(ruta_cargador):
		ps_precargada = DatosUsuario.escenas_precargadas[ruta_cargador] as PackedScene

	if ps_precargada != null:
		get_tree().change_scene_to_packed(ps_precargada)
	elif DatosUsuario:
		DatosUsuario.cambiar_escena(ruta_cargador)
	else:
		get_tree().change_scene_to_file(ruta_cargador)

func _cargar_progreso_archivo() -> void:
	progreso_misiones.clear()
	var cfg = ConfigFile.new()
	var err = cfg.load(CONFIG_PATH)
	if err == OK:
		id_mision_activa = cfg.get_value("general", "mision_activa", "")
		for sec in cfg.get_sections():
			if sec != "general":
				progreso_misiones[sec] = {
					"progreso": cfg.get_value(sec, "progreso", 0.0),
					"completada": cfg.get_value(sec, "completada", false)
				}

func _guardar_progreso_archivo() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("general", "mision_activa", id_mision_activa)
	for k in progreso_misiones.keys():
		cfg.set_value(k, "progreso", progreso_misiones[k].get("progreso", 0.0))
		cfg.set_value(k, "completada", progreso_misiones[k].get("completada", false))
	cfg.save(CONFIG_PATH)

func _on_btn_home_pressed() -> void:
	_play_sfx()
	if DatosUsuario:
		DatosUsuario.cambiar_escena(RUTA_MAIN_MENU)
	elif ResourceLoader.exists(RUTA_MAIN_MENU):
		get_tree().change_scene_to_file(RUTA_MAIN_MENU)

func _animacion_entrada() -> void:
	var left: Control = $MainMargin/MainVBox/ColumnsHBox/LeftCard
	var right: Control = $MainMargin/MainVBox/ColumnsHBox/RightCard
	var top: Control = $MainMargin/MainVBox/TopBar
	var filter_bar: Control = $MainMargin/MainVBox/FilterBar

	if top:
		top.modulate.a = 0.0
		var tw_top := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_top.tween_property(top, "modulate:a", 1.0, 0.24)
	if filter_bar:
		filter_bar.modulate.a = 0.0
		var tw_f := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_f.tween_property(filter_bar, "modulate:a", 1.0, 0.26)
	for panel_card in [left, right]:
		if panel_card:
			panel_card.pivot_offset = panel_card.size * 0.5
			panel_card.scale = Vector2(0.92, 0.92)
			panel_card.modulate.a = 0.0
			var tw_c := create_tween().set_parallel(true)
			tw_c.tween_property(panel_card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw_c.tween_property(panel_card, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _formatear_numero(valor: int) -> String:
	var texto = str(abs(valor))
	var longitud = texto.length()
	var resultado = ""
	for i in range(longitud):
		if i > 0 and (longitud - i) % 3 == 0:
			resultado += "."
		resultado += texto[i]
	return ("-" if valor < 0 else "") + resultado


func _crear_ui_diarias() -> void:
	if btn_filtro_todos and btn_filtro_todos.get_parent():
		var bar := btn_filtro_todos.get_parent()
		btn_filtro_diarias = btn_filtro_todos.duplicate() as Button
		btn_filtro_diarias.name = "BtnFiltroDiarias"
		btn_filtro_diarias.text = "DIARIAS"
		bar.add_child(btn_filtro_diarias)
		bar.move_child(btn_filtro_diarias, 0)

	var vbox_mis := list_container.get_parent().get_parent() if list_container and list_container.get_parent() else null
	if vbox_mis:
		var banner_panel := PanelContainer.new()
		banner_panel.name = "BannerDiariasPanel"
		banner_panel.custom_minimum_size = Vector2(0, 76)
		_banner_diarias_panel = banner_panel
		var sb_ban := StyleBoxFlat.new()
		sb_ban.bg_color = Color(0.09, 0.10, 0.12, 0.92)
		sb_ban.set_border_width_all(1)
		sb_ban.border_color = Color(0.88, 0.68, 0.28, 0.35)
		sb_ban.set_corner_radius_all(12)
		sb_ban.content_margin_left = 18.0
		sb_ban.content_margin_right = 18.0
		sb_ban.content_margin_top = 10.0
		sb_ban.content_margin_bottom = 10.0
		banner_panel.add_theme_stylebox_override("panel", sb_ban)
		vbox_mis.add_child(banner_panel)
		vbox_mis.move_child(banner_panel, 1)

		var banner := HBoxContainer.new()
		banner.name = "BannerDiarias"
		banner.add_theme_constant_override("separation", 14)
		banner_panel.add_child(banner)

		var ico_r := TextureRect.new()
		ico_r.custom_minimum_size = Vector2(32, 32)
		ico_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico_r.texture = ICO_RACHA
		ico_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico_r.modulate = Color(0.88, 0.68, 0.28, 1.0)
		banner.add_child(ico_r)

		_lbl_racha_diaria = Label.new()
		_lbl_racha_diaria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl_racha_diaria.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_lbl_racha_diaria.add_theme_font_override("font", FONT_MODERNIZ)
		_lbl_racha_diaria.add_theme_font_size_override("font_size", 22)
		_lbl_racha_diaria.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		banner.add_child(_lbl_racha_diaria)

		_btn_cofre_diario = Button.new()
		_btn_cofre_diario.custom_minimum_size = Vector2(340, 60)
		_btn_cofre_diario.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_cofre_diario.focus_mode = Control.FOCUS_NONE
		_btn_cofre_diario.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_btn_cofre_diario.add_theme_font_override("font", FONT_MODERNIZ)
		_btn_cofre_diario.add_theme_font_size_override("font_size", 20)
		var sb_cn := StyleBoxFlat.new()
		sb_cn.bg_color = Color(0.88, 0.68, 0.28, 0.95)
		sb_cn.set_border_width_all(1)
		sb_cn.border_color = Color(1.0, 0.9, 0.6, 0.85)
		sb_cn.set_corner_radius_all(10)
		var sb_cd := StyleBoxFlat.new()
		sb_cd.bg_color = Color(0.10, 0.12, 0.15, 0.85)
		sb_cd.set_border_width_all(1)
		sb_cd.border_color = Color(0.78, 0.81, 0.85, 0.18)
		sb_cd.set_corner_radius_all(10)
		_btn_cofre_diario.add_theme_stylebox_override("normal", sb_cn)
		_btn_cofre_diario.add_theme_stylebox_override("hover", sb_cn)
		_btn_cofre_diario.add_theme_stylebox_override("disabled", sb_cd)
		_btn_cofre_diario.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
		_btn_cofre_diario.add_theme_color_override("font_disabled_color", Color(0.70, 0.75, 0.82, 0.85))
		_btn_cofre_diario.pressed.connect(_on_cofre_diario_pressed)
		banner.add_child(_btn_cofre_diario)

		_timer_reloj_diario = Timer.new()
		_timer_reloj_diario.wait_time = 1.0
		_timer_reloj_diario.autostart = true
		_timer_reloj_diario.timeout.connect(_actualizar_banner_diario)
		add_child(_timer_reloj_diario)


func _obtener_misiones_diarias() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var md := get_node_or_null("/root/MisionesDiarias")
	if not md or not ("misiones_hoy" in md):
		return out
	for m in md.misiones_hoy:
		if not (m is Dictionary):
			continue
		var d: Dictionary = m.duplicate(true)
		d["categoria"] = "diarias"
		d["vehiculo"] = "Cualquiera (Automático)"
		d["licencia"] = "Diaria · Racha"
		d["gps_coord"] = Vector3.ZERO
		out.append(d)
	return out


func _actualizar_banner_diario() -> void:
	var md := get_node_or_null("/root/MisionesDiarias")
	if not md:
		return
	var comp := 0
	var tot: int = md.misiones_hoy.size()
	for m in md.misiones_hoy:
		if bool(m.get("completada", false)):
			comp += 1
	if is_instance_valid(_lbl_racha_diaria):
		var segs: int = int(md.call("segundos_hasta_reinicio"))
		var hh := segs / 3600
		var mm := (segs % 3600) / 60
		var ss := segs % 60
		_lbl_racha_diaria.text = "RACHA: %d DÍAS  ·  REINICIO %02d:%02d:%02d" % [int(md.racha_dias), hh, mm, ss]
	if is_instance_valid(_btn_cofre_diario):
		if bool(md.bono_maestro_reclamado):
			_btn_cofre_diario.text = "COFRE RECLAMADO"
			_btn_cofre_diario.disabled = true
		elif md.call("todas_completadas"):
			_btn_cofre_diario.text = "RECLAMAR COFRE (%d/%d)" % [comp, tot]
			_btn_cofre_diario.disabled = false
		else:
			_btn_cofre_diario.text = "COFRE DIARIO (%d/%d)" % [comp, tot]
			_btn_cofre_diario.disabled = true


func _on_cofre_diario_pressed() -> void:
	var md := get_node_or_null("/root/MisionesDiarias")
	if not md:
		return
	var res: Dictionary = md.call("reclamar_bono_maestro")
	if res.get("exito", false):
		_play_sfx("res://recursos/efectos/money.mp3")
		_actualizar_economia_top()
		_actualizar_banner_diario()


func _refrescar_diarias_live() -> void:
	if filtro_actual == "diarias":
		_filtrar_misiones("diarias")
		if id_mision_seleccionada.begins_with("diaria_"):
			_seleccionar_mision(id_mision_seleccionada)
