extends Control
# Tienda del menu principal - Glassmorphism Automotriz
# Layout cockpit de 2 columnas: catalogo (65%) + inspector en vivo (35%).

signal compra_realizada(item: Dictionary)

const C_TEXT_PRIMARY := Color(0.88, 0.90, 0.93, 0.95)
const C_TEXT_MUTED := Color(0.50, 0.54, 0.58, 0.95)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_SURFACE_CARD := Color(0.09, 0.10, 0.12, 0.90)
const C_STEEL := Color(0.62, 0.72, 0.82, 1.0)

const ARCHIVO_COMPRAS := "user://tienda_compras.cfg"
const RUTA_FUENTE_CUERPO := "res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf"
const RUTA_ICONO_ESMERALDA := "res://recursos/botones/Esmeralda.png"
const RUTA_ICONO_BILLETES := "res://recursos/iconos_tienda/icono_billetes.png"
const RUTA_TEXTURA_BOTON := "res://recursos/iconos_tienda/btn_tienda.png"

const CATEGORIAS := [
	{"id": "packs", "nombre": "PASES Y PACKS", "corto": "PASES"},
	{"id": "licencias", "nombre": "LICENCIAS", "corto": "LICENCIAS"},
	{"id": "tarjetas", "nombre": "TARJETAS", "corto": "TARJETAS"},
	{"id": "vehiculos", "nombre": "VEHICULOS", "corto": "VEHICULOS"},
	{"id": "mejoras", "nombre": "MEJORAS", "corto": "MEJORAS"},
	{"id": "estilos", "nombre": "PERSONALIZACION", "corto": "ESTILOS"},
	{"id": "economia", "nombre": "ECONOMIA", "corto": "ECONOMIA"}
]

# Catalogo completo de la Tienda
const CATALOGO := {
	"vehiculos": [],
	"licencias": [
		{
			"id": "licencia_c1",
			"licencia_cat": "C1",
			"codigo": "LIC-C1",
			"nombre": "Licencia C1",
			"tipo": "Livianos y Camionetas",
			"desc": "Habilita automóviles, camionetas y carga liviana.",
			"imagen": "res://recursos/iconos_tienda/licencia_c1.jpg",
			"precio_monedas": 250000,
			"precio_esmeraldas": 0,
			"rating": 0.45,
			"specs": [["Categoría", "C1"], ["Vehículos", "Autos y Camionetas"], ["Fletes", "Carga Liviana"]]
		},
		{
			"id": "licencia_c2",
			"licencia_cat": "C2",
			"codigo": "LIC-C2",
			"nombre": "Licencia C2",
			"tipo": "Camión Rígido",
			"desc": "Autoriza camiones rígidos y carga comercial media.",
			"imagen": "res://recursos/iconos_tienda/licencia_c2.jpg",
			"precio_monedas": 650000,
			"precio_esmeraldas": 0,
			"rating": 0.75,
			"specs": [["Categoría", "C2"], ["Vehículos", "Camiones Rígidos"], ["Incluye", "Categoría C1"]]
		},
		{
			"id": "licencia_c3",
			"licencia_cat": "C3",
			"codigo": "LIC-C3",
			"nombre": "Licencia C3",
			"tipo": "Tractomula Pesada",
			"desc": "Máxima categoría para tractocamiones y tráileres.",
			"imagen": "res://recursos/iconos_tienda/licencia_c3.jpg",
			"precio_monedas": 1400000,
			"precio_esmeraldas": 0,
			"rating": 1.0,
			"specs": [["Categoría", "C3"], ["Vehículos", "Tractomulas y Tráileres"], ["Incluye", "C1 y C2"]]
		}
	],
	"mejoras": [],
	"estilos": [],
	"tarjetas": [
		{
			"id": "tarjeta_alpha",
			"codigo": "CARD-01",
			"nombre": "Tarjeta Alpha",
			"tipo": "Tarjeta de Convoy",
			"desc": "Fondo panorámico exclusivo para tu tarjeta de conductor en el menú principal y salas de Convoy Online.",
			"imagen": "res://recursos/tarjetas/Tarjeta_Aplha.jpg",
			"tarjeta_url": "res://recursos/tarjetas/Tarjeta_Aplha.jpg",
			"precio_monedas": 25000,
			"precio_esmeraldas": 0,
			"rating": 0.90,
			"specs": [["Uso", "Menú y Convoy"], ["Formato", "Panorámico 3:1"], ["Edición", "Alpha"]]
		},
		{
			"id": "tarjeta_gracias",
			"codigo": "CARD-02",
			"nombre": "Tarjeta Gracias",
			"tipo": "Tarjeta de Convoy",
			"desc": "Tarjeta especial de agradecimiento para tu perfil en el menú principal y Convoy Online.",
			"imagen": "res://recursos/tarjetas/Tarjeta_Gracias.jpg",
			"tarjeta_url": "res://recursos/tarjetas/Tarjeta_Gracias.jpg",
			"precio_monedas": 35000,
			"precio_esmeraldas": 0,
			"rating": 0.95,
			"specs": [["Uso", "Menú y Convoy"], ["Formato", "Panorámico 3:1"], ["Edición", "Especial"]]
		}
	],
	"packs": [
		{
			"id": "pase_mapa",
			"codigo": "PASS-MAP",
			"nombre": "Pase de Mapa",
			"tipo": "Pase de Creador",
			"desc": "Ticket oficial para publicar un mapa en la comunidad y ganar +1 Esmeralda por cada descarga.",
			"imagen": "res://recursos/botones/PaseMapa.png",
			"precio_monedas": 0,
			"precio_esmeraldas": 100,
			"consumible": true,
			"rating": 1.0,
			"specs": [["Uso", "1 Publicación"], ["Recompensa", "+1 Esm. / descarga"], ["Acumulable", "Sí"]]
		}
	],
	"economia": [
		{
			"id": "mon_pack_50k",
			"subcat": "monedas",
			"codigo": "MON-50K",
			"nombre": "50.000 MONEDAS",
			"tipo": "Pila de Monedas",
			"desc": "Recarga inicial de 50.000 monedas. Elige pagar con esmeraldas o dinero real.",
			"imagen": "res://recursos/iconos_tienda/monedas_pila.png",
			"precio_usd": 0.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 5,
			"recompensa_monedas": 50000,
			"consumible": true,
			"rating": 0.35,
			"specs": [["Cantidad", "$ 50.000"], ["Con Esmeraldas", "5 ESM"], ["Dinero Real", "$ 0,99 USD"]]
		},
		{
			"id": "mon_pack_250k",
			"subcat": "monedas",
			"codigo": "MON-250K",
			"nombre": "250.000 MONEDAS",
			"tipo": "Bolsa de Monedas",
			"desc": "Bolsa de 250.000 monedas para compras y mejoras. Paga con esmeraldas o dinero real.",
			"imagen": "res://recursos/iconos_tienda/monedas_bolsa.png",
			"precio_usd": 1.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 20,
			"recompensa_monedas": 250000,
			"consumible": true,
			"rating": 0.58,
			"specs": [["Cantidad", "$ 250.000"], ["Con Esmeraldas", "20 ESM"], ["Dinero Real", "$ 1,99 USD"]]
		},
		{
			"id": "mon_pack_1m",
			"subcat": "monedas",
			"codigo": "MON-1M",
			"nombre": "1.000.000 MONEDAS",
			"tipo": "Cofre de Monedas",
			"desc": "Cofre de 1.000.000 monedas ideal para licencias y flota. Paga con esmeraldas o dinero real.",
			"imagen": "res://recursos/iconos_tienda/monedas_cofre.png",
			"precio_usd": 4.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 65,
			"recompensa_monedas": 1000000,
			"consumible": true,
			"rating": 0.82,
			"specs": [["Cantidad", "$ 1.000.000"], ["Con Esmeraldas", "65 ESM"], ["Dinero Real", "$ 4,99 USD"]]
		},
		{
			"id": "mon_pack_5m",
			"subcat": "monedas",
			"codigo": "MON-5M",
			"nombre": "5.000.000 MONEDAS",
			"tipo": "Boveda de Oro",
			"desc": "Reserva maxima de 5.000.000 monedas. Paga con esmeraldas o dinero real.",
			"imagen": "res://recursos/iconos_tienda/monedas_boveda.png",
			"precio_usd": 14.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 250,
			"recompensa_monedas": 5000000,
			"consumible": true,
			"rating": 1.0,
			"specs": [["Cantidad", "$ 5.000.000"], ["Con Esmeraldas", "250 ESM"], ["Dinero Real", "$ 14,99 USD"]]
		},
		{
			"id": "esm_pack_50",
			"subcat": "esmeraldas",
			"codigo": "ESM-050",
			"nombre": "50 ESMERALDAS",
			"tipo": "Paquete Inicial",
			"desc": "Recarga inicial de 50 esmeraldas para usar en tienda y personalizacion.",
			"imagen": "res://recursos/iconos_tienda/esm_50.png",
			"precio_usd": 0.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 50,
			"consumible": true,
			"rating": 0.25,
			"specs": [["Cantidad", "50 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		},
		{
			"id": "esm_pack_150",
			"subcat": "esmeraldas",
			"codigo": "ESM-150",
			"nombre": "150 ESMERALDAS",
			"tipo": "Paquete Estandar",
			"desc": "Bolsa de 150 esmeraldas ideal para adquirir pases y articulos.",
			"imagen": "res://recursos/iconos_tienda/esm_150.png",
			"precio_usd": 2.49,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 150,
			"consumible": true,
			"rating": 0.45,
			"specs": [["Cantidad", "150 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		},
		{
			"id": "esm_pack_500",
			"subcat": "esmeraldas",
			"codigo": "ESM-500",
			"nombre": "500 ESMERALDAS",
			"tipo": "Paquete Popular",
			"desc": "Cofre de 500 esmeraldas para varios pases de mapa y mejoras.",
			"imagen": "res://recursos/iconos_tienda/esm_500.png",
			"precio_usd": 6.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 500,
			"consumible": true,
			"rating": 0.65,
			"specs": [["Cantidad", "500 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		},
		{
			"id": "esm_pack_1200",
			"subcat": "esmeraldas",
			"codigo": "ESM-1200",
			"nombre": "1.200 ESMERALDAS",
			"tipo": "Paquete Avanzado",
			"desc": "Reserva amplia de 1.200 esmeraldas para contenido exclusivo.",
			"imagen": "res://recursos/iconos_tienda/esm_1200.png",
			"precio_usd": 14.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 1200,
			"consumible": true,
			"rating": 0.80,
			"specs": [["Cantidad", "1.200 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		},
		{
			"id": "esm_pack_3000",
			"subcat": "esmeraldas",
			"codigo": "ESM-3000",
			"nombre": "3.000 ESMERALDAS",
			"tipo": "Paquete Elite",
			"desc": "Boveda de 3.000 esmeraldas para toda tu flota y mapas.",
			"imagen": "res://recursos/iconos_tienda/esm_3000.png",
			"precio_usd": 29.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 3000,
			"consumible": true,
			"rating": 0.92,
			"specs": [["Cantidad", "3.000 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		},
		{
			"id": "esm_pack_10000",
			"subcat": "esmeraldas",
			"codigo": "ESM-10K",
			"nombre": "10.000 ESMERALDAS",
			"tipo": "Boveda Suprema",
			"desc": "Reserva maxima de 10.000 esmeraldas con entrega inmediata.",
			"imagen": "res://recursos/iconos_tienda/esm_10000.png",
			"precio_usd": 49.99,
			"precio_monedas": 0,
			"precio_esmeraldas": 0,
			"recompensa_esmeraldas": 10000,
			"consumible": true,
			"rating": 1.0,
			"specs": [["Cantidad", "10.000 Esmeraldas"], ["Entrega", "Inmediata"], ["Uso", "Tienda y Taller"]]
		}
	]
}

@onready var main_container: MarginContainer = $MainContainer
@onready var barra_divisas: BarraDivisas = %Divisas
@onready var btn_salir: Button = %BtnSalir

@onready var pills_box: HBoxContainer = %PillsBox
@onready var label_conteo: Label = %LabelConteo
@onready var scroll_items: ScrollContainer = %ScrollItems
@onready var grid_items: GridContainer = %GridItems

@onready var ins_codigo: Label = %InsCodigo
@onready var ins_tipo: Label = %InsTipo
@onready var ins_categoria: Label = %InsCategoria
@onready var ins_nombre: Label = %InsNombre
@onready var ins_precio: Label = %InsPrecio
@onready var ins_desc: Label = %InsDesc
@onready var ins_specs: VBoxContainer = %InsSpecs
@onready var ins_rendimiento_box: VBoxContainer = %InsRendimientoBox
@onready var ins_barra: ProgressBar = %InsBarra
@onready var ins_valor_rendimiento: Label = %InsValorRendimiento
@onready var ins_disp_valor: Label = %InsDispValor
@onready var ins_costo_valor: Label = %InsCostoValor
@onready var btn_comprar: Button = %BtnComprar
@onready var ins_estado: Label = %InsEstado
@onready var vbox_inspector: VBoxContainer = %VBoxInspector
@onready var ins_tile: PanelContainer = %InsTile

@onready var toast: PanelContainer = %Toast
@onready var label_toast: Label = %LabelToast

@onready var modal_compra: Control = %ModalCompra
@onready var panel_compra: PanelContainer = %PanelCompra
@onready var modal_eyebrow: Label = %ModalEyebrow
@onready var modal_titulo: Label = %ModalTitulo
@onready var modal_tipo: Label = %ModalTipo
@onready var modal_desc: Label = %ModalDesc
@onready var modal_precio: Label = %ModalPrecio
@onready var modal_saldo_actual: Label = %ModalSaldoActual
@onready var modal_saldo_despues: Label = %ModalSaldoDespues
@onready var modal_incluye: Label = %ModalIncluye
@onready var modal_alerta: Label = %ModalAlerta
@onready var modal_confirmar: Button = %BtnConfirmar
@onready var modal_cancelar: Button = %BtnCancelar
@onready var dim: ColorRect = %Dim

var _item_seleccionado: Dictionary = {}
var _categoria_actual: String = "packs"
var _cards: Dictionary = {}
var _pills: Dictionary = {}
var _compras: Dictionary = {}
var _modal_tween: Tween = null
var _toast_tween: Tween = null
var _audio_compra: AudioStreamPlayer = null
var _pago_en_curso: bool = false
var _fuente_cuerpo: Font = null
var _tex_esmeralda: Texture2D = null
var _tex_billetes: Texture2D = null
var _tex_btn_tienda: Texture2D = null
var _subcat_economia: String = "monedas"
var _metodo_pago_dual: String = "esmeraldas"
var _subpills_box: HBoxContainer = null
var _subpills_economia: Dictionary = {}
var _hbox_pago_dual: HBoxContainer = null
var _btn_pago_esm: Button = null
var _btn_pago_usd: Button = null
var _lbl_pago_grande_modal: Label = null
var _modal_img_panel: PanelContainer = null
var _modal_img_rect: TextureRect = null
var _lbl_pregunta_pago: Label = null


func _ready() -> void:
	if ResourceLoader.exists(RUTA_FUENTE_CUERPO):
		_fuente_cuerpo = load(RUTA_FUENTE_CUERPO) as Font
	if ResourceLoader.exists(RUTA_ICONO_ESMERALDA):
		_tex_esmeralda = load(RUTA_ICONO_ESMERALDA) as Texture2D
	if ResourceLoader.exists(RUTA_ICONO_BILLETES):
		_tex_billetes = load(RUTA_ICONO_BILLETES) as Texture2D
	if ResourceLoader.exists(RUTA_TEXTURA_BOTON):
		_tex_btn_tienda = load(RUTA_TEXTURA_BOTON) as Texture2D
	var ins_panel := main_container.find_child("Inspector", true, false) as Control
	if ins_panel:
		ins_panel.visible = false
	_aplicar_textura_botones_globales()
	_aplicar_estilo_cuerpo_inspector()
	_cargar_compras()
	modal_compra.visible = false
	toast.visible = false

	btn_salir.pressed.connect(_on_btn_volver_pressed)
	btn_comprar.pressed.connect(_on_btn_comprar_pressed)
	modal_confirmar.pressed.connect(_on_confirmar_compra)
	modal_cancelar.pressed.connect(_ocultar_modal_compra)
	dim.gui_input.connect(_on_dim_gui_input)

	_construir_pills()
	_actualizar_divisas()
	_cambiar_categoria("packs")
	_animar_entrada()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if modal_compra.visible:
			_ocultar_modal_compra()
		else:
			_on_btn_volver_pressed()


# ---------------------------------------------------------------------------
# Construccion de la interfaz
# ---------------------------------------------------------------------------

func _construir_pills() -> void:
	for hijo in pills_box.get_children():
		hijo.free()
	_pills.clear()
	pills_box.visible = false

	var body := main_container.find_child("Body", true, false) as HBoxContainer
	if not body:
		return

	var prev_sidebar := body.get_node_or_null("ScrollSidebarCategorias")
	if prev_sidebar:
		prev_sidebar.queue_free()

	var scroll_side := ScrollContainer.new()
	scroll_side.name = "ScrollSidebarCategorias"
	scroll_side.custom_minimum_size = Vector2(240, 0)
	scroll_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_side.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(scroll_side)
	body.move_child(scroll_side, 0)

	var vbox_side := VBoxContainer.new()
	vbox_side.name = "SidebarCategorias"
	vbox_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_side.add_theme_constant_override("separation", 18)
	scroll_side.add_child(vbox_side)

	for i in range(CATEGORIAS.size()):
		var categoria: Dictionary = CATEGORIAS[i]
		var id: String = str(categoria["id"])
		var btn := Button.new()
		btn.text = ""
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0, 78)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_cambiar_categoria.bind(id))

		var barra := ColorRect.new()
		barra.name = "BarraActiva"
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barra.color = C_AMBER
		barra.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		barra.offset_right = 4.0
		btn.add_child(barra)

		var mc := MarginContainer.new()
		mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mc.add_theme_constant_override("margin_left", 14)
		mc.add_theme_constant_override("margin_right", 14)
		btn.add_child(mc)

		var lbl := Label.new()
		lbl.name = "Texto"
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.text = str(categoria.get("corto", categoria["nombre"]))
		lbl.add_theme_font_size_override("font_size", 28)
		if _fuente_cuerpo:
			lbl.add_theme_font_override("font", _fuente_cuerpo)
		mc.add_child(lbl)

		vbox_side.add_child(btn)
		_pills[id] = btn

	_actualizar_pills()


func _actualizar_pills() -> void:
	for categoria in CATEGORIAS:
		var id: String = str(categoria["id"])
		if not _pills.has(id):
			continue
		var btn: Button = _pills[id]
		var activo: bool = id == _categoria_actual
		btn.add_theme_stylebox_override("normal", _estilo_boton_cuadrado_cat(activo, false))
		btn.add_theme_stylebox_override("hover", _estilo_boton_cuadrado_cat(activo, true))
		btn.add_theme_stylebox_override("pressed", _estilo_boton_cuadrado_cat(true, false))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var barra := btn.find_child("BarraActiva", true, false) as ColorRect
		if barra:
			barra.visible = activo
		var lbl := btn.find_child("Texto", true, false) as Label
		if lbl:
			lbl.add_theme_color_override("font_color", C_AMBER if activo else C_TEXT_PRIMARY)
		var lbl_cnt := btn.find_child("Conteo", true, false) as Label
		if lbl_cnt:
			lbl_cnt.add_theme_color_override("font_color", C_AMBER if activo else C_TEXT_MUTED)


func _estilo_boton_textura(modulate_col: Color = Color.WHITE) -> StyleBox:
	if _tex_btn_tienda:
		var sb := StyleBoxTexture.new()
		sb.texture = _tex_btn_tienda
		sb.texture_margin_left = 72.0
		sb.texture_margin_right = 72.0
		sb.texture_margin_top = 26.0
		sb.texture_margin_bottom = 26.0
		sb.content_margin_left = 18.0
		sb.content_margin_right = 18.0
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 10.0
		sb.modulate_color = modulate_col
		return sb
	var fb := StyleBoxFlat.new()
	fb.bg_color = Color(0.10, 0.12, 0.15, 0.90)
	fb.border_color = C_AMBER
	fb.set_border_width_all(1)
	fb.set_corner_radius_all(12)
	return fb


func _estilo_boton_modal(es_primario: bool, es_peligro: bool = false, activo: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2 if (es_primario or activo) else 1)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 5
	if es_peligro:
		sb.bg_color = Color(0.78, 0.28, 0.26, 0.20)
		sb.border_color = C_CRIMSON
	elif es_primario:
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.26)
		sb.border_color = C_AMBER
	elif activo:
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.18)
		sb.border_color = C_AMBER
	else:
		sb.bg_color = Color(0.08, 0.09, 0.11, 0.82)
		sb.border_color = C_FROST
	return sb


func _aplicar_textura_botones_globales() -> void:
	if is_instance_valid(btn_salir):
		btn_salir.add_theme_stylebox_override("normal", _estilo_boton_modal(false, true, false))
		btn_salir.add_theme_stylebox_override("hover", _estilo_boton_modal(false, true, true))
		btn_salir.add_theme_stylebox_override("pressed", _estilo_boton_modal(false, true, true))
		btn_salir.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn_salir.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98, 1.0))
	if is_instance_valid(modal_cancelar):
		modal_cancelar.add_theme_stylebox_override("normal", _estilo_boton_modal(false, true, false))
		modal_cancelar.add_theme_stylebox_override("hover", _estilo_boton_modal(false, true, true))
		modal_cancelar.add_theme_stylebox_override("pressed", _estilo_boton_modal(false, true, true))
		modal_cancelar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		modal_cancelar.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98, 1.0))
		modal_cancelar.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	if is_instance_valid(modal_confirmar):
		modal_confirmar.add_theme_stylebox_override("normal", _estilo_boton_modal(true, false, true))
		modal_confirmar.add_theme_stylebox_override("hover", _estilo_boton_modal(true, false, true))
		modal_confirmar.add_theme_stylebox_override("pressed", _estilo_boton_modal(true, false, true))
		modal_confirmar.add_theme_stylebox_override("disabled", _estilo_boton_modal(false, false, false))
		modal_confirmar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		modal_confirmar.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44, 1.0))
		modal_confirmar.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.62, 1.0))
		modal_confirmar.add_theme_color_override("font_disabled_color", C_TEXT_MUTED)
	if is_instance_valid(modal_incluye):
		modal_incluye.add_theme_font_size_override("font_size", 22)
		modal_incluye.add_theme_color_override("font_color", Color(0.45, 0.95, 0.62, 1.0))
		modal_incluye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var desglose_panel := panel_compra.find_child("ModalDesglose", true, false) as Control
	if desglose_panel:
		desglose_panel.visible = false
	for lbl_m in [modal_eyebrow, modal_titulo, modal_tipo, modal_desc, modal_alerta]:
		if is_instance_valid(lbl_m):
			lbl_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hbox_btns := panel_compra.find_child("HBoxBotones", true, false) as HBoxContainer
	if hbox_btns:
		hbox_btns.alignment = BoxContainer.ALIGNMENT_CENTER


func _estilo_boton_cuadrado_cat(activo: bool, hover: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 5
	if activo:
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.18)
		sb.border_color = C_AMBER
	elif hover:
		sb.bg_color = Color(0.14, 0.16, 0.19, 0.90)
		sb.border_color = Color(0.85, 0.88, 0.92, 0.42)
	else:
		sb.bg_color = Color(0.08, 0.09, 0.11, 0.78)
		sb.border_color = C_FROST
	return sb


func _estilo_pill(activo: bool, hover: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(28)
	sb.set_border_width_all(1)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	if activo:
		sb.bg_color = Color(0.88, 0.68, 0.28, 0.16)
		sb.border_color = Color(0.88, 0.68, 0.28, 0.70)
	elif hover:
		sb.bg_color = Color(0.14, 0.16, 0.19, 0.90)
		sb.border_color = Color(0.85, 0.88, 0.92, 0.38)
	else:
		sb.bg_color = Color(0.08, 0.09, 0.11, 0.72)
		sb.border_color = Color(0.78, 0.81, 0.85, 0.18)
	return sb


func _cambiar_categoria(cat: String) -> void:
	_categoria_actual = cat
	_actualizar_pills()
	_cargar_categoria(cat)
	scroll_items.scroll_vertical = 0


func _asegurar_subpills_economia() -> void:
	if _subpills_box != null:
		return
	var col_vbox := scroll_items.get_parent()
	if not col_vbox:
		return
	_subpills_box = HBoxContainer.new()
	_subpills_box.name = "SubPillsEconomia"
	_subpills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subpills_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_subpills_box.add_theme_constant_override("separation", 24)
	col_vbox.add_child(_subpills_box)
	col_vbox.move_child(_subpills_box, scroll_items.get_index())

	for sub in [{"id": "monedas", "nombre": "MONEDAS"}, {"id": "esmeraldas", "nombre": "ESMERALDAS"}]:
		var sub_id: String = str(sub["id"])
		var btn := Button.new()
		btn.text = str(sub["nombre"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(280, 74)
		btn.add_theme_font_size_override("font_size", 30)
		if _fuente_cuerpo:
			btn.add_theme_font_override("font", _fuente_cuerpo)
		btn.pressed.connect(func() -> void:
			_subcat_economia = sub_id
			_cargar_categoria("economia")
			scroll_items.scroll_vertical = 0
		)
		_subpills_box.add_child(btn)
		_subpills_economia[sub_id] = btn

func _actualizar_subpills_economia() -> void:
	if _subpills_box == null:
		return
	_subpills_box.visible = (_categoria_actual == "economia")
	for sub_id in _subpills_economia:
		var btn: Button = _subpills_economia[sub_id]
		var activo: bool = (str(sub_id) == _subcat_economia)
		btn.add_theme_stylebox_override("normal", _estilo_pill(activo, false))
		btn.add_theme_stylebox_override("hover", _estilo_pill(activo, true))
		btn.add_theme_stylebox_override("pressed", _estilo_pill(true, false))
		btn.add_theme_color_override("font_color", C_AMBER if activo else C_TEXT_MUTED)
		btn.add_theme_color_override("font_hover_color", C_AMBER if activo else C_TEXT_PRIMARY)

func _cargar_categoria(cat: String) -> void:
	for hijo in grid_items.get_children():
		hijo.free()
	_cards.clear()

	_asegurar_subpills_economia()
	_actualizar_subpills_economia()

	var items_base: Array = CATALOGO.get(cat, [])
	var items: Array = []
	if cat == "economia":
		for it in items_base:
			if str(it.get("subcat", "esmeraldas")) == _subcat_economia:
				items.append(it)
	else:
		items = items_base
	label_conteo.text = "%d ARTICULOS" % items.size()

	var tiene_imagenes := false
	for it in items:
		if str(it.get("imagen", "")) != "":
			tiene_imagenes = true
			break

	if tiene_imagenes:
		grid_items.columns = 4 if items.size() >= 4 else 3
		grid_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_items.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid_items.add_theme_constant_override("h_separation", 20)
		grid_items.add_theme_constant_override("v_separation", 20)
	else:
		grid_items.columns = 2
		grid_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_items.size_flags_vertical = Control.SIZE_FILL

	for i in range(items.size()):
		var item: Dictionary = items[i]
		_crear_tarjeta(item, cat, i, false)

	if items.is_empty():
		var lbl_vacio := Label.new()
		lbl_vacio.text = "No hay artículos disponibles por ahora."
		lbl_vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vacio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_vacio.custom_minimum_size = Vector2(0, 200)
		lbl_vacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_vacio.add_theme_font_size_override("font_size", 22)
		lbl_vacio.add_theme_color_override("font_color", C_TEXT_MUTED)
		grid_items.add_child(lbl_vacio)
		_item_seleccionado = {}
		_mostrar_inspector_vacio()
		return

	_item_seleccionado = {}
	_mostrar_inspector_sin_seleccion()
	_actualizar_tarjetas()
	_animar_grid()


func _crear_tarjeta(item: Dictionary, cat: String, indice: int, compacto: bool = false) -> void:
	var id: String = str(item.get("id", ""))
	var acento := _color_categoria(cat)
	var acento_suave := Color(acento.r, acento.g, acento.b, 0.55)

	var card := Button.new()
	card.text = ""
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.custom_minimum_size = Vector2(0, 108 if compacto else 158)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var normal := _estilo_tarjeta(Color(0.08, 0.09, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.18), 1)
	var hover := _estilo_tarjeta(Color(0.11, 0.13, 0.17, 0.96), Color(0.85, 0.88, 0.92, 0.42), 1)
	var seleccionada := _estilo_tarjeta(Color(0.10, 0.12, 0.16, 0.98), Color(0.88, 0.68, 0.28, 0.92), 2)
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", seleccionada)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if compacto:
		var franja_compacta := ColorRect.new()
		franja_compacta.color = acento_suave
		franja_compacta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(franja_compacta)
		franja_compacta.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		franja_compacta.offset_right = 3.0

		var margen_compacto := MarginContainer.new()
		margen_compacto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margen_compacto.add_theme_constant_override("margin_left", 18)
		margen_compacto.add_theme_constant_override("margin_top", 14)
		margen_compacto.add_theme_constant_override("margin_right", 16)
		margen_compacto.add_theme_constant_override("margin_bottom", 14)
		margen_compacto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(margen_compacto)

		var fila_compacta := HBoxContainer.new()
		fila_compacta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila_compacta.add_theme_constant_override("separation", 12)
		margen_compacto.add_child(fila_compacta)

		var lbl_nombre_compacto := Label.new()
		lbl_nombre_compacto.text = str(item.get("nombre", ""))
		lbl_nombre_compacto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_nombre_compacto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_nombre_compacto.clip_text = true
		lbl_nombre_compacto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl_nombre_compacto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_nombre_compacto.add_theme_font_size_override("font_size", 18)
		lbl_nombre_compacto.add_theme_color_override("font_color", C_TEXT_PRIMARY)
		fila_compacta.add_child(lbl_nombre_compacto)

		var lbl_precio_compacto := Label.new()
		lbl_precio_compacto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_precio_compacto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_precio_compacto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_precio_compacto.add_theme_font_size_override("font_size", 18)
		lbl_precio_compacto.add_theme_color_override("font_color", C_AMBER)
		lbl_precio_compacto.text = _texto_precio(item, true)
		fila_compacta.add_child(lbl_precio_compacto)

		card.pressed.connect(_on_card_pressed.bind(item))
		grid_items.add_child(card)
		_cards[id] = {
			"button": card,
			"normal": normal,
			"hover": hover,
			"selected": seleccionada,
			"precio": lbl_precio_compacto,
			"item": item
		}

		card.modulate.a = 0.0
		var tw_compacto := create_tween()
		tw_compacto.tween_interval(0.025 * float(indice))
		tw_compacto.tween_property(card, "modulate:a", 1.0, 0.20)
		return

	# Franja de color por categoria
	var franja := ColorRect.new()
	franja.color = acento_suave
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(franja)
	franja.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	franja.offset_right = 3.0

	var margen := MarginContainer.new()
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_theme_constant_override("margin_left", 18)
	margen.add_theme_constant_override("margin_top", 14)
	margen.add_theme_constant_override("margin_right", 16)
	margen.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var ruta_img := str(item.get("imagen", ""))
	var tiene_img := _es_imagen_valida(ruta_img)
	if tiene_img and not compacto:
		card.custom_minimum_size = Vector2(260, 410)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margen.add_theme_constant_override("margin_left", 16)
		margen.add_theme_constant_override("margin_top", 16)
		margen.add_theme_constant_override("margin_right", 16)
		margen.add_theme_constant_override("margin_bottom", 16)
		var cont_v := VBoxContainer.new()
		cont_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont_v.add_theme_constant_override("separation", 12)
		margen.add_child(cont_v)

		# Nombre arriba
		var lbl_nombre_img := Label.new()
		lbl_nombre_img.text = str(item.get("nombre", "")).to_upper()
		lbl_nombre_img.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_nombre_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_nombre_img.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_nombre_img.add_theme_font_size_override("font_size", 24)
		lbl_nombre_img.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
		if _fuente_cuerpo:
			lbl_nombre_img.add_theme_font_override("font", _fuente_cuerpo)
		cont_v.add_child(lbl_nombre_img)

		# Marco de imagen central
		var preview_panel := PanelContainer.new()
		preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_panel.clip_contents = true
		var pv_sb := StyleBoxFlat.new()
		pv_sb.bg_color = Color(0.05, 0.06, 0.08, 1.0)
		pv_sb.set_border_width_all(1)
		pv_sb.border_color = Color(0.78, 0.81, 0.85, 0.14)
		pv_sb.set_corner_radius_all(12)
		preview_panel.add_theme_stylebox_override("panel", pv_sb)
		var tex_rect := TextureRect.new()
		_asignar_textura_item(ruta_img, tex_rect)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		preview_panel.add_child(tex_rect)
		cont_v.add_child(preview_panel)

		# Botón abajo de la tarjeta con textura de botón
		var btn_card := Button.new()
		btn_card.text = ""
		btn_card.focus_mode = Control.FOCUS_NONE
		btn_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_card.custom_minimum_size = Vector2(0, 74)
		btn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_card.add_theme_stylebox_override("normal", _estilo_boton_textura(Color.WHITE))
		btn_card.add_theme_stylebox_override("hover", _estilo_boton_textura(Color(1.12, 1.12, 1.12, 1.0)))
		btn_card.add_theme_stylebox_override("pressed", _estilo_boton_textura(Color(0.88, 0.88, 0.88, 1.0)))
		btn_card.pressed.connect(_on_card_pressed.bind(item))
		cont_v.add_child(btn_card)

		var hb_precio_img := HBoxContainer.new()
		hb_precio_img.alignment = BoxContainer.ALIGNMENT_CENTER
		hb_precio_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb_precio_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb_precio_img.add_theme_constant_override("separation", 10)
		btn_card.add_child(hb_precio_img)

		if _tex_esmeralda and int(item.get("precio_esmeraldas", 0)) > 0 and not _tiene_pago_dual(item):
			var tr_esm := TextureRect.new()
			tr_esm.texture = _tex_esmeralda
			tr_esm.custom_minimum_size = Vector2(28, 28)
			tr_esm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr_esm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr_esm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tr_esm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_precio_img.add_child(tr_esm)

		var lbl_precio_img := Label.new()
		lbl_precio_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_precio_img.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_precio_img.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_precio_img.add_theme_font_size_override("font_size", 28)
		lbl_precio_img.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
		if _fuente_cuerpo:
			lbl_precio_img.add_theme_font_override("font", _fuente_cuerpo)
		hb_precio_img.add_child(lbl_precio_img)

		card.pressed.connect(_on_card_pressed.bind(item))
		grid_items.add_child(card)
		_cards[id] = {
			"button": card,
			"normal": normal,
			"hover": hover,
			"selected": seleccionada,
			"precio": lbl_precio_img,
			"item": item
		}

		card.modulate.a = 0.0
		var tw_img := create_tween()
		tw_img.tween_interval(0.025 * float(indice))
		tw_img.tween_property(card, "modulate:a", 1.0, 0.20)
		return

	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 14)
	margen.add_child(fila)

	# Insignia tipografica del producto
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(58, 58)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.clip_contents = true
	var tile_sb := StyleBoxFlat.new()
	tile_sb.bg_color = Color(acento.r, acento.g, acento.b, 0.14)
	tile_sb.set_border_width_all(1)
	tile_sb.border_color = Color(acento.r, acento.g, acento.b, 0.34)
	tile_sb.set_corner_radius_all(10)
	tile.add_theme_stylebox_override("panel", tile_sb)
	var lbl_codigo := Label.new()
	lbl_codigo.text = str(item.get("codigo", "--"))
	lbl_codigo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_codigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_codigo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_codigo.add_theme_font_size_override("font_size", 17)
	lbl_codigo.add_theme_color_override("font_color", acento)
	tile.add_child(lbl_codigo)
	fila.add_child(tile)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	fila.add_child(vbox)

	var lbl_nombre := Label.new()
	lbl_nombre.text = str(item.get("nombre", ""))
	lbl_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_nombre.clip_text = true
	lbl_nombre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_nombre.add_theme_font_size_override("font_size", 19)
	lbl_nombre.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	vbox.add_child(lbl_nombre)

	var lbl_tipo := Label.new()
	lbl_tipo.text = str(item.get("tipo", "")).to_upper()
	lbl_tipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_tipo.add_theme_font_size_override("font_size", 11)
	lbl_tipo.add_theme_color_override("font_color", C_TEXT_MUTED)
	vbox.add_child(lbl_tipo)

	var lbl_desc := Label.new()
	lbl_desc.text = str(item.get("desc", ""))
	lbl_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.max_lines_visible = 2
	lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_desc.add_theme_font_size_override("font_size", 13)
	lbl_desc.add_theme_color_override("font_color", C_TEXT_MUTED)
	vbox.add_child(lbl_desc)

	var pie := HBoxContainer.new()
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pie.add_theme_constant_override("separation", 10)
	vbox.add_child(pie)

	var specs: Array = item.get("specs", [])
	var lbl_specs := Label.new()
	lbl_specs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_specs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_specs.clip_text = true
	lbl_specs.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if specs.size() >= 2:
		lbl_specs.text = "%s  /  %s" % [str(specs[0][1]), str(specs[1][1])]
	elif specs.size() == 1:
		lbl_specs.text = str(specs[0][1])
	lbl_specs.add_theme_font_size_override("font_size", 12)
	lbl_specs.add_theme_color_override("font_color", C_TEXT_MUTED)
	pie.add_child(lbl_specs)

	var lbl_precio := Label.new()
	lbl_precio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_precio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_precio.add_theme_font_size_override("font_size", 14)
	lbl_precio.add_theme_color_override("font_color", C_AMBER)
	pie.add_child(lbl_precio)

	card.pressed.connect(_on_card_pressed.bind(item))
	grid_items.add_child(card)

	_cards[id] = {
		"button": card,
		"normal": normal,
		"hover": hover,
		"selected": seleccionada,
		"precio": lbl_precio,
		"item": item
	}

	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.025 * float(indice))
	tw.tween_property(card, "modulate:a", 1.0, 0.20)


func _estilo_tarjeta(bg: Color, borde: Color, radio: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(1)
	sb.border_color = borde
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _on_card_pressed(item: Dictionary) -> void:
	_seleccionar_item(item, true)
	if not _esta_comprado(str(item.get("id", ""))) or _es_paquete_usd(item) or _es_licencia_reintento(item) or bool(item.get("consumible", false)):
		_mostrar_modal_compra()


func _seleccionar_item(item: Dictionary, animar: bool) -> void:
	_item_seleccionado = item
	_actualizar_tarjetas()
	_actualizar_inspector()

	if animar and _cards.has(str(item.get("id", ""))):
		var card: Button = _cards[str(item.get("id", ""))]["button"]
		card.pivot_offset = card.size * 0.5
		var tw := create_tween()
		tw.tween_property(card, "scale", Vector2(0.985, 0.985), 0.06)
		tw.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animar_grid() -> void:
	for i in range(grid_items.get_child_count()):
		var card: Control = grid_items.get_child(i)
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.02 * float(i))
		tw.tween_property(card, "modulate:a", 1.0, 0.18)


# ---------------------------------------------------------------------------
# Inspector en vivo
# ---------------------------------------------------------------------------

func _actualizar_inspector() -> void:
	var item := _item_seleccionado
	if item.is_empty():
		_mostrar_inspector_vacio()
		return

	var acento := _color_categoria(_categoria_actual)
	ins_codigo.text = str(item.get("codigo", "--"))
	ins_codigo.add_theme_color_override("font_color", acento)
	ins_tipo.text = str(item.get("tipo", "")).to_upper()
	ins_categoria.text = _nombre_categoria(_categoria_actual).to_upper()
	ins_nombre.text = str(item.get("nombre", ""))
	ins_precio.text = _texto_precio(item, false)
	_asegurar_icono_esmeralda_junto_a(ins_precio, int(item.get("precio_esmeraldas", 0)) > 0 and not _es_paquete_usd(item), 26)
	_asegurar_selector_pago_dual(item)
	ins_desc.text = str(item.get("desc", ""))

	var tile_sb := StyleBoxFlat.new()
	tile_sb.bg_color = Color(acento.r, acento.g, acento.b, 0.12)
	tile_sb.set_border_width_all(1)
	tile_sb.border_color = Color(acento.r, acento.g, acento.b, 0.32)
	tile_sb.set_corner_radius_all(10)
	ins_tile.add_theme_stylebox_override("panel", tile_sb)
	var ins_img := ins_tile.get_node_or_null("InsImg") as TextureRect
	var margen_tile := ins_tile.get_node_or_null("MargenTile") as Control
	var ruta_img_ins := str(item.get("imagen", ""))
	var tiene_img_ins := _es_imagen_valida(ruta_img_ins)
	if tiene_img_ins:
		ins_tile.custom_minimum_size = Vector2(0, 320)
		if margen_tile:
			margen_tile.visible = false
		if ins_img == null:
			ins_img = TextureRect.new()
			ins_img.name = "InsImg"
			ins_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ins_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ins_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ins_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ins_tile.add_child(ins_img)
		_asignar_textura_item(ruta_img_ins, ins_img)
		ins_img.visible = true
		ins_codigo.visible = false
	else:
		ins_tile.custom_minimum_size = Vector2(0, 120)
		if margen_tile:
			margen_tile.visible = true
		if ins_img:
			ins_img.visible = false
		ins_codigo.visible = true

	for hijo in ins_specs.get_children():
		hijo.free()
	var specs: Array = item.get("specs", [])
	for spec in specs:
		ins_specs.add_child(_crear_fila_spec(str(spec[0]), str(spec[1])))

	var paquete_usd := _es_paquete_usd(item)
	var es_licencia := item.has("licencia_cat")
	var ocultar_detalle := paquete_usd or tiene_img_ins
	ins_specs.visible = not ocultar_detalle
	ins_rendimiento_box.visible = not ocultar_detalle
	var specs_titulo := ins_specs.get_parent().find_child("InsSpecsTitulo", false, false)
	if specs_titulo is Label:
		(specs_titulo as Label).visible = not ocultar_detalle

	var fila_disp := vbox_inspector.get_node_or_null("InsDisponibleFila") as Control
	var fila_costo := vbox_inspector.get_node_or_null("InsCostoFila") as Control
	var div2_ctrl := vbox_inspector.get_node_or_null("InsDivisor2") as Control
	if fila_disp: fila_disp.visible = not es_licencia
	if fila_costo: fila_costo.visible = not es_licencia
	if div2_ctrl: div2_ctrl.visible = not es_licencia

	# Empujar el bloque de precio/disponible/botón hacia abajo cuando hay imagen grande
	var scroll_ins := vbox_inspector.get_parent() as ScrollContainer
	if tiene_img_ins and scroll_ins:
		vbox_inspector.custom_minimum_size.y = maxf(scroll_ins.size.y - 4.0, 0.0)
	else:
		vbox_inspector.custom_minimum_size.y = 0.0
	vbox_inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL if tiene_img_ins else Control.SIZE_FILL
	var spacer_inf := vbox_inspector.get_node_or_null("InsBottomSpacer") as Control
	if tiene_img_ins:
		if spacer_inf == null:
			spacer_inf = Control.new()
			spacer_inf.name = "InsBottomSpacer"
			spacer_inf.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer_inf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox_inspector.add_child(spacer_inf)
			var div2 := vbox_inspector.get_node_or_null("InsDivisor2")
			if div2:
				vbox_inspector.move_child(spacer_inf, div2.get_index())
		spacer_inf.visible = true
	elif spacer_inf:
		spacer_inf.visible = false

	if paquete_usd:
		ins_barra.value = 0.0
		ins_valor_rendimiento.text = ""
	else:
		var rating: float = float(item.get("rating", 0.5))
		ins_barra.value = rating * 100.0
		ins_valor_rendimiento.text = "%d%%" % int(round(rating * 100.0))

	_actualizar_balance_inspector()
	_actualizar_estado_compra()

	vbox_inspector.modulate.a = 0.55
	create_tween().tween_property(vbox_inspector, "modulate:a", 1.0, 0.18)


func _aplicar_estilo_cuerpo_inspector() -> void:
	if ins_desc:
		ins_desc.add_theme_font_size_override("font_size", 28)
		ins_desc.add_theme_color_override("font_color", Color(0.84, 0.87, 0.91, 0.95))
		if _fuente_cuerpo:
			ins_desc.add_theme_font_override("font", _fuente_cuerpo)
	var lbl_disp := vbox_inspector.find_child("LabelDisponible", true, false) as Label
	var lbl_costo := vbox_inspector.find_child("LabelCosto", true, false) as Label
	for lbl in [lbl_disp, lbl_costo]:
		if lbl:
			lbl.add_theme_font_size_override("font_size", 20)
			if _fuente_cuerpo:
				lbl.add_theme_font_override("font", _fuente_cuerpo)
	for lbl_val in [ins_disp_valor, ins_costo_valor]:
		if lbl_val:
			lbl_val.add_theme_font_size_override("font_size", 22)
			if _fuente_cuerpo:
				lbl_val.add_theme_font_override("font", _fuente_cuerpo)
	if ins_estado:
		ins_estado.add_theme_font_size_override("font_size", 20)
		if _fuente_cuerpo:
			ins_estado.add_theme_font_override("font", _fuente_cuerpo)

	# Agrandar cabecera de catálogo y barra inferior de pasos para legibilidad en celular
	var col_cat := main_container.find_child("ColCatalogo", true, false) as Control
	if col_cat:
		var lbl_cat := col_cat.find_child("LabelCatalogo", true, false) as Label
		if lbl_cat:
			lbl_cat.add_theme_font_size_override("font_size", 18)
		if label_conteo:
			label_conteo.add_theme_font_size_override("font_size", 18)
		for titulo_paso in ["TituloPaso1", "TituloPaso2", "TituloPaso3"]:
			var tp := col_cat.find_child(titulo_paso, true, false) as Label
			if tp:
				tp.add_theme_font_size_override("font_size", 17)
		for desc_paso in ["DescPaso1", "DescPaso2", "DescPaso3"]:
			var dp := col_cat.find_child(desc_paso, true, false) as Label
			if dp:
				dp.add_theme_font_size_override("font_size", 18)
				dp.add_theme_color_override("font_color", Color(0.72, 0.76, 0.81, 0.95))
				if _fuente_cuerpo:
					dp.add_theme_font_override("font", _fuente_cuerpo)
	var scroll_ins := vbox_inspector.get_parent() as ScrollContainer
	if scroll_ins and not scroll_ins.resized.is_connected(_on_inspector_resized):
		scroll_ins.resized.connect(_on_inspector_resized)


func _on_inspector_resized() -> void:
	var scroll_ins := vbox_inspector.get_parent() as ScrollContainer
	if scroll_ins and str(_item_seleccionado.get("imagen", "")) != "":
		vbox_inspector.custom_minimum_size.y = maxf(scroll_ins.size.y - 4.0, 0.0)


func _crear_fila_spec(clave: String, valor: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 10)

	var lbl_clave := Label.new()
	lbl_clave.text = clave
	lbl_clave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_clave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_clave.add_theme_font_size_override("font_size", 11)
	lbl_clave.add_theme_color_override("font_color", C_TEXT_MUTED)

	var lbl_valor := Label.new()
	lbl_valor.text = valor
	lbl_valor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_valor.add_theme_font_size_override("font_size", 13)
	lbl_valor.add_theme_color_override("font_color", C_TEXT_PRIMARY)

	fila.add_child(lbl_clave)
	fila.add_child(lbl_valor)
	return fila


func _asegurar_imagen_modal(item: Dictionary) -> void:
	var vbox_modal := panel_compra.find_child("VBoxModal", true, false) as VBoxContainer
	var divisor := panel_compra.find_child("ModalDivisor", true, false) as Control
	if _modal_img_panel == null and vbox_modal and divisor:
		_modal_img_panel = PanelContainer.new()
		_modal_img_panel.name = "ModalImgPanel"
		_modal_img_panel.custom_minimum_size = Vector2(240, 240)
		_modal_img_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_modal_img_panel.clip_contents = true
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.06, 0.08, 0.95)
		sb.border_color = C_FROST
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(14)
		_modal_img_panel.add_theme_stylebox_override("panel", sb)
		vbox_modal.add_child(_modal_img_panel)
		vbox_modal.move_child(_modal_img_panel, divisor.get_index() + 1)

		_modal_img_rect = TextureRect.new()
		_modal_img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_modal_img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_modal_img_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_modal_img_panel.add_child(_modal_img_rect)

	if _modal_img_panel:
		var ruta := str(item.get("imagen", ""))
		var tiene := _es_imagen_valida(ruta)
		_modal_img_panel.visible = tiene
		if tiene and _modal_img_rect:
			_asignar_textura_item(ruta, _modal_img_rect)


func _crear_contenido_boton_pago(btn: Button, tex: Texture2D, tam_ico: int) -> Label:
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(hb)

	var lbl := Label.new()
	lbl.name = "TextoPago"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 36)
	if _fuente_cuerpo:
		lbl.add_theme_font_override("font", _fuente_cuerpo)
	hb.add_child(lbl)

	if tex:
		var tr := TextureRect.new()
		tr.name = "IconoPago"
		tr.texture = tex
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.custom_minimum_size = Vector2(tam_ico, tam_ico)
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)
	return lbl


func _asegurar_selector_pago_dual(item: Dictionary) -> void:
	var vbox_modal := panel_compra.find_child("VBoxModal", true, false) as VBoxContainer
	var desglose := panel_compra.find_child("ModalDesglose", true, false) as Control
	if _hbox_pago_dual == null and vbox_modal and desglose:
		_lbl_pregunta_pago = Label.new()
		_lbl_pregunta_pago.name = "LblPreguntaPago"
		_lbl_pregunta_pago.text = "¿CON QUÉ DESEAS PAGAR?"
		_lbl_pregunta_pago.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_pregunta_pago.add_theme_font_size_override("font_size", 28)
		_lbl_pregunta_pago.add_theme_color_override("font_color", C_AMBER)
		if _fuente_cuerpo:
			_lbl_pregunta_pago.add_theme_font_override("font", _fuente_cuerpo)
		vbox_modal.add_child(_lbl_pregunta_pago)
		vbox_modal.move_child(_lbl_pregunta_pago, desglose.get_index())

		_hbox_pago_dual = HBoxContainer.new()
		_hbox_pago_dual.name = "HBoxPagoDual"
		_hbox_pago_dual.alignment = BoxContainer.ALIGNMENT_CENTER
		_hbox_pago_dual.add_theme_constant_override("separation", 24)
		vbox_modal.add_child(_hbox_pago_dual)
		vbox_modal.move_child(_hbox_pago_dual, desglose.get_index())

		_btn_pago_esm = Button.new()
		_btn_pago_esm.text = ""
		_btn_pago_esm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_btn_pago_esm.custom_minimum_size = Vector2(280, 96)
		_btn_pago_esm.focus_mode = Control.FOCUS_NONE
		_btn_pago_esm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_crear_contenido_boton_pago(_btn_pago_esm, _tex_esmeralda, 60)
		_btn_pago_esm.pressed.connect(func() -> void:
			_metodo_pago_dual = "esmeraldas"
			_refrescar_selector_pago_dual()
		)
		_hbox_pago_dual.add_child(_btn_pago_esm)

		_btn_pago_usd = Button.new()
		_btn_pago_usd.text = ""
		_btn_pago_usd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_btn_pago_usd.custom_minimum_size = Vector2(310, 96)
		_btn_pago_usd.focus_mode = Control.FOCUS_NONE
		_btn_pago_usd.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_crear_contenido_boton_pago(_btn_pago_usd, _tex_billetes, 66)
		_btn_pago_usd.pressed.connect(func() -> void:
			_metodo_pago_dual = "usd"
			_refrescar_selector_pago_dual()
		)
		_hbox_pago_dual.add_child(_btn_pago_usd)

	if _hbox_pago_dual == null:
		return
	var es_dual := _tiene_pago_dual(item)
	_hbox_pago_dual.visible = es_dual
	if is_instance_valid(_lbl_pregunta_pago):
		_lbl_pregunta_pago.visible = es_dual
	if es_dual:
		var lbl_e := _btn_pago_esm.find_child("TextoPago", true, false) as Label
		if lbl_e:
			lbl_e.text = _formato_entero(int(item.get("precio_esmeraldas", 0)))
		var lbl_u := _btn_pago_usd.find_child("TextoPago", true, false) as Label
		if lbl_u:
			lbl_u.text = _formato_usd(float(item.get("precio_usd", 0.0)))
		_estilo_botones_pago_dual()


func _estilo_botones_pago_dual() -> void:
	for par in [[_btn_pago_esm, _metodo_pago_dual == "esmeraldas"], [_btn_pago_usd, _metodo_pago_dual == "usd"]]:
		var b: Button = par[0]
		var activo: bool = par[1]
		if not is_instance_valid(b):
			continue
		b.add_theme_stylebox_override("normal", _estilo_boton_modal(false, false, activo))
		b.add_theme_stylebox_override("hover", _estilo_boton_modal(false, false, true))
		b.add_theme_stylebox_override("pressed", _estilo_boton_modal(true, false, true))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var lbl := b.find_child("TextoPago", true, false) as Label
		if lbl:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0) if activo else Color(0.84, 0.87, 0.92, 0.92))
		var ico := b.find_child("IconoPago", true, false) as TextureRect
		if ico:
			ico.modulate = Color(1.0, 1.0, 1.0, 1.0) if activo else Color(0.85, 0.85, 0.85, 0.78)


func _refrescar_selector_pago_dual() -> void:
	_estilo_botones_pago_dual()
	if not _item_seleccionado.is_empty():
		if modal_compra.visible:
			_actualizar_contenido_modal_compra(_item_seleccionado)
		ins_precio.text = _texto_precio(_item_seleccionado, false)
		_asegurar_icono_esmeralda_junto_a(ins_precio, int(_item_seleccionado.get("precio_esmeraldas", 0)) > 0 and not _es_paquete_usd(_item_seleccionado), 26)
		_actualizar_balance_inspector()
		_actualizar_estado_compra()


func _actualizar_balance_inspector() -> void:
	ins_disp_valor.text = "$ %s  /  %d ESM" % [_formato_entero(_dinero_actual()), _esmeraldas_actuales()]
	ins_costo_valor.text = _texto_precio(_item_seleccionado, true)


func _actualizar_estado_compra() -> void:
	var item := _item_seleccionado
	if item.is_empty():
		return

	var paquete_usd := _es_paquete_usd(item)
	var es_reintento := _es_licencia_reintento(item)
	var es_consumible := bool(item.get("consumible", false))
	var adquirido := _esta_comprado(str(item.get("id", ""))) and not paquete_usd and not es_reintento and not es_consumible
	var puede := _puede_pagar(item)

	if paquete_usd:
		btn_comprar.disabled = false
		btn_comprar.text = "COMPRAR POR " + _texto_precio(item, true)
		ins_estado.text = "MODO PRUEBA: no se realiza ningun cobro real."
		ins_estado.add_theme_color_override("font_color", C_AMBER)
	elif adquirido:
		if item.has("tarjeta_url"):
			var du_t := get_node_or_null("/root/DatosUsuario")
			var equipada := du_t != null and "tarjeta_id" in du_t and str(du_t.tarjeta_id) == str(item.get("id", ""))
			if equipada and "tarjeta_url" in du_t and str(du_t.tarjeta_url) != str(item.get("tarjeta_url", "")):
				du_t.tarjeta_url = str(item.get("tarjeta_url", ""))
				du_t.save_local()
			btn_comprar.disabled = equipada
			btn_comprar.text = "EQUIPADA" if equipada else "EQUIPAR TARJETA"
			ins_estado.text = "Activa en tu perfil y Convoy Online." if equipada else "Toca para equipar esta tarjeta."
			ins_estado.add_theme_color_override("font_color", C_AMBER)
		else:
			btn_comprar.disabled = true
			btn_comprar.text = "ADQUIRIDO"
			ins_estado.text = "Este articulo ya forma parte de tu operacion."
			ins_estado.add_theme_color_override("font_color", C_AMBER)
	elif not puede:
		btn_comprar.disabled = true
		btn_comprar.text = "SALDO INSUFICIENTE"
		ins_estado.text = _texto_faltante(item)
		ins_estado.add_theme_color_override("font_color", Color(0.78, 0.42, 0.40, 0.95))
	else:
		btn_comprar.disabled = false
		if es_reintento:
			btn_comprar.text = "REINTENTAR PRUEBA"
			ins_estado.text = "Ya tienes esta licencia. Repite la prueba con tarifa reducida."
		elif es_consumible:
			if int(item.get("recompensa_monedas", 0)) > 0:
				btn_comprar.text = "COMPRAR CON %d ESM" % int(item.get("precio_esmeraldas", 0))
				ins_estado.text = "Se descontarán %d esmeraldas al confirmar." % int(item.get("precio_esmeraldas", 0))
			else:
				btn_comprar.text = "COMPRAR PASE"
				var du_c := get_node_or_null("/root/DatosUsuario")
				var cant := int(du_c.pases_mapa) if (du_c and "pases_mapa" in du_c) else 0
				ins_estado.text = "En posesión: %d pases. Se consume 1 al publicar un mapa." % cant
		elif item.has("licencia_cat"):
			btn_comprar.text = "ADQUIRIR Y PROBAR"
			ins_estado.text = "Ir a la pista para realizar la prueba de manejo."
		else:
			btn_comprar.text = "COMPRAR AHORA"
			ins_estado.text = "Se descuenta al confirmar la operacion."
		ins_estado.add_theme_color_override("font_color", C_TEXT_MUTED)


func _mostrar_inspector_sin_seleccion() -> void:
	_mostrar_inspector_vacio()
	ins_tipo.text = "CATALOGO"
	ins_categoria.text = _nombre_categoria(_categoria_actual).to_upper()
	ins_nombre.text = "Selecciona un artículo"
	ins_desc.text = "Toca cualquier tarjeta del catalogo para ver sus detalles y comprar."
	_asegurar_icono_esmeralda_junto_a(ins_precio, false)
	btn_comprar.disabled = true
	btn_comprar.text = "SELECCIONA UN ARTICULO"
	ins_estado.text = "Toca una tarjeta para inspeccionar."
	ins_estado.add_theme_color_override("font_color", C_TEXT_MUTED)


func _mostrar_inspector_vacio() -> void:
	if _hbox_pago_dual:
		_hbox_pago_dual.visible = false
	ins_codigo.text = "--"
	ins_tipo.text = "TIENDA VACÍA"
	ins_categoria.text = ""
	ins_nombre.text = "Sin artículos"
	ins_precio.text = ""
	ins_desc.text = "No hay artículos disponibles en la tienda en este momento."
	for hijo in ins_specs.get_children():
		hijo.free()
	ins_specs.visible = true
	ins_rendimiento_box.visible = true
	var specs_titulo := ins_specs.get_parent().find_child("InsSpecsTitulo", false, false)
	if specs_titulo is Label:
		(specs_titulo as Label).visible = true
	ins_barra.value = 0.0
	ins_valor_rendimiento.text = "0%"
	ins_disp_valor.text = ""
	ins_costo_valor.text = ""
	btn_comprar.disabled = true
	btn_comprar.text = "COMPRAR AHORA"
	ins_estado.text = ""


# ---------------------------------------------------------------------------
# Divisas y formato
# ---------------------------------------------------------------------------

func _actualizar_divisas() -> void:
	if barra_divisas:
		barra_divisas.refrescar(true)


func _dinero_actual() -> int:
	if not DatosUsuario:
		return 0
	return int(round(float(DatosUsuario.dinero)))


func _esmeraldas_actuales() -> int:
	if not DatosUsuario:
		return 0
	return int(DatosUsuario.esmeraldas)


func _es_licencia_reintento(item: Dictionary) -> bool:
	return item.has("licencia_cat") and _esta_comprado(str(item.get("id", "")))


func _costo_item_monedas(item: Dictionary) -> int:
	var base := int(item.get("precio_monedas", 0))
	if _es_licencia_reintento(item):
		return int(round(float(base) * 0.20 / 1000.0)) * 1000
	return base


func _puede_pagar(item: Dictionary) -> bool:
	if item.is_empty():
		return false
	if DatosUsuario and DatosUsuario.has_method("es_creador_principal") and DatosUsuario.es_creador_principal():
		return true
	if _es_paquete_usd(item):
		return true
	return _dinero_actual() >= _costo_item_monedas(item) \
		and _esmeraldas_actuales() >= int(item.get("precio_esmeraldas", 0))


func _tiene_pago_dual(item: Dictionary) -> bool:
	return int(item.get("precio_esmeraldas", 0)) > 0 and float(item.get("precio_usd", 0.0)) > 0.0


func _es_paquete_usd(item: Dictionary) -> bool:
	if _tiene_pago_dual(item):
		return _metodo_pago_dual == "usd"
	return float(item.get("precio_usd", 0.0)) > 0.0


func _formato_usd(valor: float) -> String:
	var centavos := int(round(valor * 100.0))
	var entero := int(floor(float(centavos) / 100.0))
	var decimales := centavos % 100
	return "$ %s,%02d USD" % [_formato_entero(entero), decimales]


func _texto_precio(item: Dictionary, compacto: bool) -> String:
	if _es_paquete_usd(item):
		return _formato_usd(float(item.get("precio_usd", 0.0)))
	var partes := PackedStringArray()
	var monedas := _costo_item_monedas(item)
	var esmeraldas := int(item.get("precio_esmeraldas", 0))
	if monedas > 0:
		partes.append("$ " + _formato_entero(monedas))
	if esmeraldas > 0:
		partes.append(_formato_entero(esmeraldas))
	return " + ".join(partes)

func _asegurar_icono_esmeralda_junto_a(lbl: Label, mostrar: bool, tam: int = 24, a_la_derecha: bool = true) -> void:
	if not is_instance_valid(lbl) or not _tex_esmeralda:
		return
	var tr: TextureRect = null
	if lbl.has_meta("_tr_esm"):
		tr = lbl.get_meta("_tr_esm") as TextureRect
	if not is_instance_valid(tr):
		var padre := lbl.get_parent()
		if not is_instance_valid(padre):
			return
		tr = TextureRect.new()
		tr.texture = _tex_esmeralda
		tr.custom_minimum_size = Vector2(tam, tam)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if padre is HBoxContainer:
			var idx := lbl.get_index()
			padre.add_child(tr)
			padre.move_child(tr, idx + 1 if a_la_derecha else idx)
		else:
			var idx := lbl.get_index()
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			padre.add_child(hb)
			padre.move_child(hb, idx)
			padre.remove_child(lbl)
			if a_la_derecha:
				hb.add_child(lbl)
				hb.add_child(tr)
			else:
				hb.add_child(tr)
				hb.add_child(lbl)
		lbl.set_meta("_tr_esm", tr)
	tr.visible = mostrar


func _texto_recompensa(item: Dictionary) -> String:
	var partes := PackedStringArray()
	var incluye := str(item.get("incluye", ""))
	if incluye != "":
		partes.append(incluye)
	var monedas := int(item.get("recompensa_monedas", 0))
	var esmeraldas := int(item.get("recompensa_esmeraldas", 0))
	if monedas > 0:
		partes.append("$ " + _formato_entero(monedas))
	if esmeraldas > 0:
		partes.append("%d esmeraldas" % esmeraldas)
	return " + ".join(partes)


func _texto_faltante(item: Dictionary) -> String:
	if _es_paquete_usd(item):
		return ""
	var faltantes := PackedStringArray()
	var monedas := _costo_item_monedas(item) - _dinero_actual()
	if monedas > 0:
		faltantes.append("$ " + _formato_entero(monedas))
	var esmeraldas := int(item.get("precio_esmeraldas", 0)) - _esmeraldas_actuales()
	if esmeraldas > 0:
		faltantes.append("%d esmeraldas" % esmeraldas)
	if faltantes.is_empty():
		return ""
	return "Te faltan " + " y ".join(faltantes) + " para esta compra."


func _texto_saldo() -> String:
	return "$ %s  /  %d ESM" % [_formato_entero(_dinero_actual()), _esmeraldas_actuales()]


func _formato_entero(valor: int) -> String:
	var negativo := valor < 0
	var digitos := str(absi(valor))
	var salida := ""
	var contador := 0
	for i in range(digitos.length() - 1, -1, -1):
		salida = digitos[i] + salida
		contador += 1
		if contador % 3 == 0 and i > 0:
			salida = "." + salida
	return ("-" if negativo else "") + salida


func _nombre_categoria(cat: String) -> String:
	for categoria in CATEGORIAS:
		if str(categoria["id"]) == cat:
			return str(categoria["nombre"])
	return cat.to_upper()


func _color_categoria(cat: String) -> Color:
	if cat == "vehiculos":
		return C_AMBER
	elif cat == "mejoras":
		return C_STEEL
	elif cat == "estilos":
		return Color(0.78, 0.28, 0.26, 1.0)
	elif cat == "packs":
		return Color(0.94, 0.80, 0.46, 1.0)
	elif cat == "economia" or cat == "esmeraldas":
		return C_STEEL
	return C_AMBER


# ---------------------------------------------------------------------------
# Estados de las tarjetas
# ---------------------------------------------------------------------------

func _actualizar_tarjetas() -> void:
	var id_seleccionado := str(_item_seleccionado.get("id", ""))

	for id in _cards:
		var datos: Dictionary = _cards[id]
		var card: Button = datos["button"]
		var item: Dictionary = datos["item"]
		var activo: bool = str(id) == id_seleccionado
		card.add_theme_stylebox_override("normal", datos["selected"] if activo else datos["normal"])
		card.add_theme_stylebox_override("hover", datos["selected"] if activo else datos["hover"])

		var precio: Label = datos["precio"]
		var es_usd := _es_paquete_usd(item)
		var es_reintento := _es_licencia_reintento(item)
		var es_consumible := bool(item.get("consumible", false))
		if es_reintento:
			precio.text = "REINTENTO"
			precio.add_theme_color_override("font_color", C_AMBER if _puede_pagar(item) else Color(0.72, 0.42, 0.40, 0.95))
		elif _esta_comprado(str(id)) and not es_usd and not es_consumible:
			precio.text = "ADQUIRIDO"
			precio.add_theme_color_override("font_color", C_AMBER)
		else:
			if _tiene_pago_dual(item):
				precio.text = "COMPRAR"
				precio.add_theme_color_override("font_color", C_AMBER)
			else:
				precio.text = _texto_precio(item, true)
				if _puede_pagar(item):
					precio.add_theme_color_override("font_color", C_AMBER)
				else:
					precio.add_theme_color_override("font_color", Color(0.72, 0.42, 0.40, 0.95))


# ---------------------------------------------------------------------------
# Modal de confirmacion
# ---------------------------------------------------------------------------

func _on_btn_comprar_pressed() -> void:
	if _item_seleccionado.is_empty():
		return
	if _esta_comprado(str(_item_seleccionado.get("id", ""))) and not _es_paquete_usd(_item_seleccionado) and not _es_licencia_reintento(_item_seleccionado) and not bool(_item_seleccionado.get("consumible", false)):
		if _item_seleccionado.has("tarjeta_url"):
			_equipar_tarjeta(_item_seleccionado)
		return
	_mostrar_modal_compra()


func _mostrar_modal_compra() -> void:
	var item := _item_seleccionado
	if item.is_empty():
		return

	_asegurar_selector_pago_dual(item)
	_actualizar_contenido_modal_compra(item)

	modal_compra.visible = true
	modal_compra.modulate.a = 0.0
	create_tween().tween_property(modal_compra, "modulate:a", 1.0, 0.16)

	await get_tree().process_frame
	panel_compra.pivot_offset = panel_compra.size * 0.5
	panel_compra.scale = Vector2(0.94, 0.94)
	panel_compra.modulate.a = 0.0

	if _modal_tween and _modal_tween.is_valid():
		_modal_tween.kill()
	_modal_tween = create_tween().set_parallel(true)
	_modal_tween.tween_property(panel_compra, "scale", Vector2.ONE, 0.30)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	_modal_tween.tween_property(panel_compra, "modulate:a", 1.0, 0.20)


func _asegurar_pago_grande_modal(item: Dictionary) -> void:
	var vbox_modal := panel_compra.find_child("VBoxModal", true, false) as VBoxContainer
	var hbox_btns := panel_compra.find_child("HBoxBotones", true, false) as Control
	if _lbl_pago_grande_modal == null and vbox_modal and hbox_btns:
		var hb := HBoxContainer.new()
		hb.name = "HBoxPagoGrandeModal"
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 12)
		vbox_modal.add_child(hb)
		vbox_modal.move_child(hb, hbox_btns.get_index())

		_lbl_pago_grande_modal = Label.new()
		_lbl_pago_grande_modal.name = "LblPagoGrandeModal"
		_lbl_pago_grande_modal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_pago_grande_modal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_pago_grande_modal.add_theme_font_size_override("font_size", 40)
		_lbl_pago_grande_modal.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36, 1.0))
		if _fuente_cuerpo:
			_lbl_pago_grande_modal.add_theme_font_override("font", _fuente_cuerpo)
		hb.add_child(_lbl_pago_grande_modal)

	if is_instance_valid(_lbl_pago_grande_modal):
		var es_usd := _es_paquete_usd(item)
		var usa_esm := int(item.get("precio_esmeraldas", 0)) > 0 and not es_usd
		_lbl_pago_grande_modal.text = "TOTAL A PAGAR: " + _texto_precio(item, false)
		_asegurar_icono_esmeralda_junto_a(_lbl_pago_grande_modal, usa_esm, 34, true)


func _actualizar_contenido_modal_compra(item: Dictionary) -> void:
	_asegurar_imagen_modal(item)
	_asegurar_pago_grande_modal(item)
	var paquete_usd := _es_paquete_usd(item)
	var es_reintento := _es_licencia_reintento(item)
	modal_titulo.text = str(item.get("nombre", ""))
	modal_tipo.text = str(item.get("tipo", "")).to_upper()
	modal_desc.text = str(item.get("desc", "")).replace("Ó", "O").replace("ó", "o")
	modal_precio.text = _texto_precio(item, false)
	_asegurar_icono_esmeralda_junto_a(modal_precio, int(item.get("precio_esmeraldas", 0)) > 0 and not paquete_usd, 22)
	modal_eyebrow.text = "PAGO SIMULADO" if paquete_usd else ("REINTENTAR PRUEBA" if es_reintento else "CONFIRMAR COMPRA")
	if int(item.get("recompensa_monedas", 0)) > 0 and paquete_usd:
		modal_saldo_actual.text = "$ %s" % _formato_entero(_dinero_actual())
	elif int(item.get("precio_esmeraldas", 0)) > 0 and not paquete_usd:
		modal_saldo_actual.text = "%s ESM" % _formato_entero(_esmeraldas_actuales())
	elif int(item.get("recompensa_esmeraldas", 0)) > 0:
		modal_saldo_actual.text = "%s ESM" % _formato_entero(_esmeraldas_actuales())
	else:
		modal_saldo_actual.text = "$ %s" % _formato_entero(_dinero_actual())

	if paquete_usd:
		var rec_mon_usd := int(item.get("recompensa_monedas", 0))
		var rec_esm_usd := int(item.get("recompensa_esmeraldas", 0))
		if rec_mon_usd > 0:
			modal_saldo_despues.text = "$ %s" % _formato_entero(_dinero_actual() + rec_mon_usd)
			_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, false, 22, true)
			modal_incluye.text = "INCLUYE: +$ %s MONEDAS" % _formato_entero(rec_mon_usd)
		else:
			modal_saldo_despues.text = _formato_entero(_esmeraldas_actuales() + rec_esm_usd)
			_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, true, 22, true)
			modal_incluye.text = "INCLUYE: +%d ESMERALDAS" % rec_esm_usd
		modal_saldo_despues.add_theme_color_override("font_color", C_AMBER)
		modal_incluye.visible = false
		modal_alerta.visible = true
		modal_alerta.text = "MODO PRUEBA: NO SE REALIZA NINGUN COBRO REAL."
		modal_confirmar.disabled = false
		modal_confirmar.text = "CONFIRMAR PAGO SIMULADO"
	else:
		var puede := _puede_pagar(item)
		var costo_monedas := _costo_item_monedas(item)
		var costo_esm := int(item.get("precio_esmeraldas", 0))
		var dinero_final := _dinero_actual() - costo_monedas + int(item.get("recompensa_monedas", 0))
		var esm_final := _esmeraldas_actuales() - costo_esm + int(item.get("recompensa_esmeraldas", 0))
		if puede:
			if costo_esm > 0 and costo_monedas <= 0:
				modal_saldo_despues.text = _formato_entero(esm_final)
				_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, true, 22, true)
			elif costo_esm > 0 and costo_monedas > 0:
				modal_saldo_despues.text = "$ %s  |  %s" % [_formato_entero(dinero_final), _formato_entero(esm_final)]
				_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, true, 22, true)
			else:
				modal_saldo_despues.text = "$ %s" % _formato_entero(dinero_final)
				_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, false, 22, true)
			modal_saldo_despues.add_theme_color_override("font_color", C_AMBER)
		else:
			modal_saldo_despues.text = "SALDO INSUFICIENTE"
			_asegurar_icono_esmeralda_junto_a(modal_saldo_despues, false, 22, true)
			modal_saldo_despues.add_theme_color_override("font_color", C_CRIMSON)

		var es_paquete_divisa := int(item.get("recompensa_monedas", 0)) > 0 or int(item.get("recompensa_esmeraldas", 0)) > 0
		var recompensa := _texto_recompensa(item)
		modal_incluye.visible = (recompensa != "") and not es_paquete_divisa
		modal_incluye.text = "INCLUYE: " + recompensa

		modal_alerta.visible = not puede
		modal_confirmar.disabled = not puede
		modal_confirmar.text = "CONFIRMAR COMPRA" if puede else "SALDO INSUFICIENTE"
		if not puede:
			modal_alerta.text = _texto_faltante(item)


func _ocultar_modal_compra() -> void:
	if not modal_compra.visible:
		return
	if _modal_tween and _modal_tween.is_valid():
		_modal_tween.kill()
	_modal_tween = create_tween().set_parallel(true)
	_modal_tween.tween_property(panel_compra, "scale", Vector2(0.96, 0.96), 0.14)
	_modal_tween.tween_property(panel_compra, "modulate:a", 0.0, 0.14)
	_modal_tween.tween_property(modal_compra, "modulate:a", 0.0, 0.16)
	_modal_tween.set_parallel(false)
	_modal_tween.tween_callback(func() -> void:
		modal_compra.visible = false
		modal_compra.modulate.a = 1.0
	)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			_ocultar_modal_compra()
			get_viewport().set_input_as_handled()


func _on_confirmar_compra() -> void:
	var item := _item_seleccionado
	if item.is_empty():
		return
	if _es_paquete_usd(item):
		_procesar_compra_esmeraldas(item)
		return
	if _esta_comprado(str(item.get("id", ""))) and not _es_licencia_reintento(item) and not bool(item.get("consumible", false)):
		_ocultar_modal_compra()
		return
	if not _puede_pagar(item):
		modal_alerta.text = _texto_faltante(item)
		modal_alerta.visible = true
		return

	var costo_monedas := _costo_item_monedas(item)
	var costo_esmeraldas := int(item.get("precio_esmeraldas", 0))

	if DatosUsuario:
		DatosUsuario.dinero = maxf(0.0, float(DatosUsuario.dinero) - float(costo_monedas))
		DatosUsuario.esmeraldas = maxi(0, int(DatosUsuario.esmeraldas) - costo_esmeraldas)
		DatosUsuario.dinero += float(item.get("recompensa_monedas", 0))
		DatosUsuario.esmeraldas += int(item.get("recompensa_esmeraldas", 0))
		if item.has("licencia_cat"):
			DatosUsuario.licencia_prueba_pendiente = str(item.get("licencia_cat", ""))
			DatosUsuario.next_scene = "res://mundo/pruebas/academia_licencias.tscn"
			DatosUsuario.save_local()
			_ocultar_modal_compra()
			_reproducir_sonido_compra()
			var carga_path := "res://interfaz/sistema/escena_carga.tscn"
			if ResourceLoader.exists(carga_path):
				get_tree().change_scene_to_file(carga_path)
			else:
				get_tree().change_scene_to_file("res://mundo/pruebas/academia_licencias.tscn")
			return
		else:
			var du_p := get_node_or_null("/root/DatosUsuario")
			if str(item.get("id", "")) == "pase_mapa" and du_p and "pases_mapa" in du_p:
				du_p.pases_mapa = int(du_p.pases_mapa) + 1
			if item.has("tarjeta_url") and du_p:
				if "tarjeta_id" in du_p:
					du_p.tarjeta_id = str(item.get("id", ""))
				if "tarjeta_url" in du_p:
					du_p.tarjeta_url = str(item.get("tarjeta_url", ""))
			DatosUsuario.save_local()
			var sm := get_node_or_null("/root/SupabaseManager")
			if sm and sm.has_method("guardar_perfil") and "access_token" in sm and not str(sm.access_token).is_empty():
				sm.guardar_perfil({"monedas": int(DatosUsuario.dinero), "esmeraldas": int(DatosUsuario.esmeraldas)})

	_registrar_compra(item)
	compra_realizada.emit(item.duplicate(true))
	_actualizar_divisas()
	_actualizar_tarjetas()
	_actualizar_balance_inspector()
	_actualizar_estado_compra()
	_ocultar_modal_compra()
	_mostrar_celebracion_compra(item)
	_reproducir_sonido_compra()


func _procesar_compra_esmeraldas(item: Dictionary) -> void:
	var es_owner: bool = DatosUsuario != null and DatosUsuario.has_method("es_creador_principal") and DatosUsuario.es_creador_principal()
	if not es_owner and not OS.is_debug_build() and not OS.has_feature("editor"):
		if is_instance_valid(modal_alerta):
			modal_alerta.text = "Recargas con Google Play disponibles próximamente."
			modal_alerta.visible = true
		return
	if _pago_en_curso:
		return
	_pago_en_curso = true
	var recompensa_esm := int(item.get("recompensa_esmeraldas", 0))
	var recompensa_mon := int(item.get("recompensa_monedas", 0))
	if DatosUsuario:
		DatosUsuario.esmeraldas += recompensa_esm
		DatosUsuario.dinero += float(recompensa_mon)
		DatosUsuario.save_local()
		var sm := get_node_or_null("/root/SupabaseManager")
		if sm and sm.has_method("guardar_perfil") and "access_token" in sm and not str(sm.access_token).is_empty():
			sm.guardar_perfil({"monedas": int(DatosUsuario.dinero), "esmeraldas": int(DatosUsuario.esmeraldas)})
	_registrar_compra_usd(item)
	compra_realizada.emit(item.duplicate(true))
	_actualizar_divisas()
	_actualizar_tarjetas()
	_actualizar_balance_inspector()
	_actualizar_estado_compra()
	_ocultar_modal_compra()
	_mostrar_celebracion_compra(item)
	if barra_divisas:
		if recompensa_esm > 0 and barra_divisas.has_method("pulsar_esmeraldas"):
			barra_divisas.pulsar_esmeraldas()
		if recompensa_mon > 0 and barra_divisas.has_method("pulsar_efectivo"):
			barra_divisas.pulsar_efectivo()
	_reproducir_sonido_compra()
	_pago_en_curso = false


func _pulsar_panel(panel: Control) -> void:
	panel.pivot_offset = panel.size * 0.5
	var tw := create_tween()
	tw.tween_property(panel, "scale", Vector2(1.04, 1.04), 0.10)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# Celebración de compra (modal centrado móvil)
# ---------------------------------------------------------------------------

func _mostrar_celebracion_compra(item: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.03, 0.05, 0.0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	# Partículas doradas y esmeralda explotando detrás de la tarjeta
	var part_holder := Control.new()
	part_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.add_child(part_holder)
	var particulas := CPUParticles2D.new()
	particulas.emitting = true
	particulas.one_shot = true
	particulas.amount = 64
	particulas.lifetime = 1.65
	particulas.explosiveness = 0.92
	particulas.spread = 180.0
	particulas.direction = Vector2(0, -1)
	particulas.gravity = Vector2(0, 260)
	particulas.initial_velocity_min = 240.0
	particulas.initial_velocity_max = 580.0
	particulas.scale_amount_min = 6.0
	particulas.scale_amount_max = 13.0
	particulas.angular_velocity_min = -180.0
	particulas.angular_velocity_max = 180.0
	var grad_p := Gradient.new()
	grad_p.set_color(0, Color(1.0, 0.86, 0.36, 1.0))
	grad_p.add_point(0.5, Color(0.35, 0.95, 0.60, 0.95))
	grad_p.set_color(grad_p.get_point_count() - 1, Color(1.0, 0.84, 0.38, 0.0))
	particulas.color_ramp = grad_p
	part_holder.add_child(particulas)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(740, 660)
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.09, 0.96)
	sb.border_color = Color(0.95, 0.74, 0.28, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0.88, 0.68, 0.28, 0.36)
	sb.shadow_size = 34
	sb.shadow_offset = Vector2(0, 12)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	# Destello de luz (shimmer) que barre la tarjeta al aparecer
	var shimmer := ColorRect.new()
	shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shimmer.color = Color(1.0, 0.90, 0.55, 0.14)
	shimmer.custom_minimum_size = Vector2(180, 900)
	shimmer.position = Vector2(-260, -80)
	shimmer.rotation_degrees = 18.0
	card.add_child(shimmer)

	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 40)
	mc.add_theme_constant_override("margin_right", 40)
	mc.add_theme_constant_override("margin_top", 34)
	mc.add_theme_constant_override("margin_bottom", 34)
	card.add_child(mc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	mc.add_child(vb)

	# Pill superior de celebración (usa Moderniz por defecto)
	var pill_top := PanelContainer.new()
	pill_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb_top := StyleBoxFlat.new()
	sb_top.bg_color = Color(0.22, 0.16, 0.04, 0.95)
	sb_top.border_color = Color(0.95, 0.74, 0.28, 0.85)
	sb_top.set_border_width_all(1)
	sb_top.set_corner_radius_all(10)
	sb_top.content_margin_left = 22.0
	sb_top.content_margin_right = 22.0
	sb_top.content_margin_top = 8.0
	sb_top.content_margin_bottom = 8.0
	pill_top.add_theme_stylebox_override("panel", sb_top)
	vb.add_child(pill_top)

	var lbl_top := Label.new()
	lbl_top.text = "★  COMPRA EXITOSA  ★"
	lbl_top.add_theme_font_size_override("font_size", 20)
	lbl_top.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	pill_top.add_child(lbl_top)

	# Contenedor con marco redondeado para la imagen
	var hero_wrap := Control.new()
	hero_wrap.custom_minimum_size = Vector2(250, 250)
	hero_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(hero_wrap)

	var marco_hero := PanelContainer.new()
	marco_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco_hero.custom_minimum_size = Vector2(240, 240)
	marco_hero.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	marco_hero.offset_left = -120
	marco_hero.offset_top = -120
	marco_hero.offset_right = 120
	marco_hero.offset_bottom = 120
	marco_hero.clip_contents = true
	var sb_marco := StyleBoxFlat.new()
	sb_marco.bg_color = Color(0.05, 0.06, 0.08, 0.95)
	sb_marco.border_color = Color(0.88, 0.68, 0.28, 0.70)
	sb_marco.set_border_width_all(1)
	sb_marco.set_corner_radius_all(18)
	sb_marco.shadow_color = Color(0.88, 0.68, 0.28, 0.22)
	sb_marco.shadow_size = 14
	marco_hero.add_theme_stylebox_override("panel", sb_marco)
	hero_wrap.add_child(marco_hero)

	var ruta_img := str(item.get("imagen", ""))
	var tr_hero := TextureRect.new()
	if ruta_img != "" and ResourceLoader.exists(ruta_img):
		tr_hero.texture = load(ruta_img) as Texture2D
	elif _tex_esmeralda:
		tr_hero.texture = _tex_esmeralda
	tr_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_hero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco_hero.add_child(tr_hero)

	# Nombre del artículo adquirido (usa Moderniz por defecto)
	var lbl_nom := Label.new()
	lbl_nom.text = str(item.get("nombre", "Artículo")).to_upper()
	lbl_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_nom.add_theme_font_size_override("font_size", 40)
	lbl_nom.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
	vb.add_child(lbl_nom)

	# Detalle de recompensa / inventario actual
	var lbl_det := Label.new()
	lbl_det.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_det.add_theme_font_size_override("font_size", 24)
	lbl_det.add_theme_color_override("font_color", Color(0.42, 0.95, 0.62, 1.0))
	if _fuente_cuerpo:
		lbl_det.add_theme_font_override("font", _fuente_cuerpo)
	var item_id := str(item.get("id", ""))
	if item_id == "pase_mapa":
		var du_c := get_node_or_null("/root/DatosUsuario")
		var total_p := int(du_c.pases_mapa) if (du_c and "pases_mapa" in du_c) else 1
		lbl_det.text = "¡+1 Pase de Mapa añadido a tu cuenta!  (Total: %d)" % total_p
	elif int(item.get("recompensa_esmeraldas", 0)) > 0:
		lbl_det.text = "¡+%d Esmeraldas añadidas a tu saldo!" % int(item.get("recompensa_esmeraldas", 0))
	elif int(item.get("recompensa_monedas", 0)) > 0:
		lbl_det.text = "¡+$ %s Monedas añadidas a tu saldo!" % _formato_entero(int(item.get("recompensa_monedas", 0)))
	else:
		lbl_det.text = "Artículo desbloqueado y listo para usar."
	vb.add_child(lbl_det)

	# Botón grande móvil para cerrar (misma textura de botón de la tienda)
	var btn_ok := Button.new()
	btn_ok.text = "CONTINUAR"
	btn_ok.custom_minimum_size = Vector2(360, 74)
	btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_ok.focus_mode = Control.FOCUS_NONE
	btn_ok.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_ok.add_theme_font_size_override("font_size", 28)
	btn_ok.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	btn_ok.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.60, 1.0))
	if _fuente_cuerpo:
		btn_ok.add_theme_font_override("font", _fuente_cuerpo)
	btn_ok.add_theme_stylebox_override("normal", _estilo_boton_textura(Color.WHITE))
	btn_ok.add_theme_stylebox_override("hover", _estilo_boton_textura(Color(1.12, 1.12, 1.12, 1.0)))
	btn_ok.add_theme_stylebox_override("pressed", _estilo_boton_textura(Color(0.88, 0.88, 0.88, 1.0)))
	btn_ok.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	vb.add_child(btn_ok)

	var cerrar := func() -> void:
		if not is_instance_valid(overlay):
			return
		var tw_out := overlay.create_tween().set_parallel(true)
		tw_out.tween_property(overlay, "color:a", 0.0, 0.18)
		tw_out.tween_property(card, "modulate:a", 0.0, 0.18)
		tw_out.tween_property(card, "scale", Vector2(0.92, 0.92), 0.18)
		tw_out.chain().tween_callback(overlay.queue_free)

	btn_ok.pressed.connect(cerrar)
	overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			cerrar.call()
	)

	# Animación de entrada con rebote, destello y levitación continua
	card.pivot_offset = card.custom_minimum_size * 0.5
	card.scale = Vector2(0.84, 0.84)
	card.modulate.a = 0.0
	marco_hero.pivot_offset = marco_hero.custom_minimum_size * 0.5
	marco_hero.scale = Vector2(0.70, 0.70)

	var tw_in := overlay.create_tween().set_parallel(true)
	tw_in.tween_property(overlay, "color:a", 0.82, 0.22)
	tw_in.tween_property(card, "modulate:a", 1.0, 0.22)
	tw_in.tween_property(card, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(marco_hero, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(shimmer, "position:x", 920.0, 0.65).set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var tw_float := overlay.create_tween().set_loops()
	tw_float.tween_property(marco_hero, "position:y", marco_hero.position.y - 6.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_float.tween_property(marco_hero, "position:y", marco_hero.position.y + 4.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------------------------------------------------------------------------
# Aviso flotante
# ---------------------------------------------------------------------------

func _mostrar_toast(mensaje: String) -> void:
	if not toast.has_meta("_estilado_cockpit"):
		toast.set_meta("_estilado_cockpit", true)
		toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
		toast.offset_left = -270.0
		toast.offset_right = 270.0
		toast.offset_top = 108.0
		toast.offset_bottom = 172.0
		var sb_toast := StyleBoxFlat.new()
		sb_toast.bg_color = Color(0.06, 0.08, 0.11, 0.96)
		sb_toast.border_color = Color(0.32, 0.85, 0.52, 0.85)
		sb_toast.border_width_left = 4
		sb_toast.border_width_top = 1
		sb_toast.border_width_right = 1
		sb_toast.border_width_bottom = 1
		sb_toast.set_corner_radius_all(12)
		sb_toast.content_margin_left = 24.0
		sb_toast.content_margin_right = 24.0
		sb_toast.content_margin_top = 14.0
		sb_toast.content_margin_bottom = 14.0
		sb_toast.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb_toast.shadow_size = 12
		sb_toast.shadow_offset = Vector2(0, 4)
		toast.add_theme_stylebox_override("panel", sb_toast)
		label_toast.add_theme_font_size_override("font_size", 21)
		label_toast.add_theme_color_override("font_color", Color(0.95, 0.97, 0.99, 1.0))
		if _fuente_cuerpo:
			label_toast.add_theme_font_override("font", _fuente_cuerpo)

	label_toast.text = "✓   " + mensaje
	toast.visible = true
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(0.92, 0.92)
	toast.modulate.a = 0.0

	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.22)
	_toast_tween.tween_property(toast, "scale", Vector2.ONE, 0.28)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	_toast_tween.set_parallel(false)
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.28)
	_toast_tween.tween_callback(func() -> void:
		toast.visible = false
	)


# ---------------------------------------------------------------------------
# Registro de compras
# ---------------------------------------------------------------------------

func _esta_comprado(id: String) -> bool:
	if id == "pase_mapa":
		return false
	if id.begins_with("licencia_"):
		if DatosUsuario and DatosUsuario.has_method("tiene_licencia"):
			var cat := id.trim_prefix("licencia_").to_upper()
			return DatosUsuario.tiene_licencia(cat)
		return false
	if _compras.has(id):
		return true
	return false


func _registrar_compra(item: Dictionary) -> void:
	var id := str(item.get("id", ""))
	if id == "":
		return
	_compras[id] = {
		"nombre": str(item.get("nombre", "")),
		"categoria": _categoria_actual,
		"fecha": Time.get_datetime_string_from_system(),
		"precio_monedas": int(item.get("precio_monedas", 0)),
		"precio_esmeraldas": int(item.get("precio_esmeraldas", 0))
	}
	_guardar_compras()


func _cargar_compras() -> void:
	_compras.clear()
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO_COMPRAS) != OK:
		return
	if not cfg.has_section("compras"):
		return
	for key in cfg.get_section_keys("compras"):
		_compras[str(key)] = cfg.get_value("compras", key, {})


func _guardar_compras() -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_COMPRAS)
	if cfg.has_section("compras"):
		cfg.erase_section("compras")
	for id in _compras:
		cfg.set_value("compras", str(id), _compras[id])
	var err := cfg.save(ARCHIVO_COMPRAS)
	if err != OK:
		push_warning("[Tienda] No se pudo guardar el registro de compras: %s" % err)


func _registrar_compra_usd(item: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO_COMPRAS)
	var numero := int(cfg.get_value("historial_usd", "numero", 0)) + 1
	cfg.set_value("historial_usd", "numero", numero)
	cfg.set_value("historial_usd", "compra_%d" % numero, {
		"id": str(item.get("id", "")),
		"nombre": str(item.get("nombre", "")),
		"esmeraldas": int(item.get("recompensa_esmeraldas", 0)),
		"precio_usd": float(item.get("precio_usd", 0.0)),
		"fecha": Time.get_datetime_string_from_system()
	})
	var err := cfg.save(ARCHIVO_COMPRAS)
	if err != OK:
		push_warning("[Tienda] No se pudo guardar el historial USD: %s" % err)


func get_historial_esmeraldas() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO_COMPRAS) != OK:
		return []
	var salida: Array = []
	for key in cfg.get_section_keys("historial_usd"):
		if str(key).begins_with("compra_"):
			salida.append(cfg.get_value("historial_usd", key, {}))
	return salida


func get_compras() -> Dictionary:
	return _compras.duplicate(true)


# ---------------------------------------------------------------------------
# Entrada y salida
# ---------------------------------------------------------------------------

func _animar_entrada() -> void:
	main_container.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(main_container, "modulate:a", 1.0, 0.30)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)


func _reproducir_sonido_compra() -> void:
	if not ResourceLoader.exists("res://recursos/efectos/money.mp3"):
		return
	if _audio_compra == null:
		_audio_compra = AudioStreamPlayer.new()
		_audio_compra.stream = load("res://recursos/efectos/money.mp3")
		add_child(_audio_compra)
	_audio_compra.play()


func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn")


# ---------------------------------------------------------------------------
# Soporte de tarjetas (equipado y carga por URL Discord/Imgur)
# ---------------------------------------------------------------------------

var _url_tex_cache: Dictionary = {}
var _url_tex_pendientes: Dictionary = {}

func _equipar_tarjeta(item: Dictionary) -> void:
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		if "tarjeta_id" in du:
			du.tarjeta_id = str(item.get("id", ""))
		if "tarjeta_url" in du:
			du.tarjeta_url = str(item.get("tarjeta_url", ""))
		du.save_local()
	_actualizar_estado_compra()
	_reproducir_sonido_compra()

func _es_imagen_valida(ruta: String) -> bool:
	var r := ruta.strip_edges()
	if r.is_empty():
		return false
	if r.begins_with("http://") or r.begins_with("https://"):
		return true
	return ResourceLoader.exists(r)

func _asignar_textura_item(ruta: String, rect: TextureRect) -> void:
	if not is_instance_valid(rect):
		return
	var r := ruta.strip_edges()
	if r.is_empty():
		return
	if not (r.begins_with("http://") or r.begins_with("https://")):
		rect.texture = load(r) as Texture2D
		return
	if _url_tex_cache.has(r):
		rect.texture = _url_tex_cache[r] as Texture2D
		return
	if _url_tex_pendientes.has(r):
		_url_tex_pendientes[r].append(rect)
		return

	_url_tex_pendientes[r] = [rect]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	var headers := PackedStringArray(["User-Agent: Mozilla/5.0"])
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		var espera: Array = _url_tex_pendientes.get(r, [])
		_url_tex_pendientes.erase(r)
		if status < 200 or status >= 300 or body.is_empty():
			return
		var img := _decodificar_imagen_url(body)
		if img == null or img.is_empty():
			return
		var tex := ImageTexture.create_from_image(img)
		_url_tex_cache[r] = tex
		for target_rect in espera:
			if is_instance_valid(target_rect):
				target_rect.texture = tex
	)
	if http.request(r, headers) != OK:
		http.queue_free()
		_url_tex_pendientes.erase(r)

func _decodificar_imagen_url(body: PackedByteArray) -> Image:
	var img := Image.new()
	if img.load_png_from_buffer(body) == OK:
		return img
	if img.load_jpg_from_buffer(body) == OK:
		return img
	if img.load_webp_from_buffer(body) == OK:
		return img
	return null
