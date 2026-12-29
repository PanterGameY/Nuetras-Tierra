extends Control

# ═══════════════════════════════════════════════════════════════════════
# MainMenuModerno.gd — Menú Principal (Glassmorphism Automotriz)
# ═══════════════════════════════════════════════════════════════════════
# Sigue el sistema de diseño de diseño.md / manual_diseno_ui.md:
#   · Cristal ahumado de alta densidad + borde frost de 1px
#   · Acento ámbar instrumental para acciones y selecciones
#   · Carmesí técnico para la acción destructiva (salir)
#   · Tipografía Moderniz, botones de 58-100 px de alto
#   · Entrada animada con Tweens (escala + fundido)
# La esquina superior izquierda la ocupa el logotipo de la marca; el panel
# de perfil vive en el lateral derecho, centrado verticalmente, como
# tarjeta de conductor (avatar, nivel, experiencia y acceso al perfil).
# ═══════════════════════════════════════════════════════════════════════

const FONT := preload("res://recursos/fonts/Moderniz.otf")
const ESCENA_CARGA := "res://interfaz/sistema/escena_carga.tscn"
const ESCENA_JUEGO_PRINCIPAL := "res://mundo/principal/Principal.tscn"
const ESCENA_LOBBY_MULTI := "res://interfaz/pantallas/multijugador/LobbyMultijugadorModerno.tscn"
const ESCENA_LOBBY_MULTI_FALLBACK := "res://interfaz/pantallas/multijugador/LobbyMultijugador.tscn"
const ESCENA_TIENDA := "res://interfaz/pantallas/tienda/Tienda.tscn"
const ESCENA_PASE_ELITE := "res://interfaz/pantallas/pase_elite/PaseElite.tscn"
const ESCENA_GARAJE := "res://interfaz/pantallas/garaje/GarajeBodega.tscn"
const ESCENA_MISIONES := "res://interfaz/pantallas/misiones/MisionesMenu.tscn"
const ESCENA_CONFIG := "res://interfaz/pantallas/configuraciones/configuraciones.tscn"
const ESCENA_PERFIL := "res://interfaz/pantallas/perfil/Perfil_Menu.tscn"
const ESCENA_EDITOR_MAPAS := "res://mundo/editor_mapas/HubEditorMapas.tscn"
const SCRIPT_COMUNIDAD_MODAL := preload("res://interfaz/pantallas/menu_principal/ComunidadModal.gd")
const SCRIPT_TUTORIAL_MENU := preload("res://interfaz/pantallas/menu_principal/TutorialMenuPrincipal.gd")
const MENU_MUSIC_PATH := "res://recursos/Musica/Aire-de-son.mp3"

# ── Tokens de diseño (diseño.md) ───────────────────────────────────────
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_AMBER_BRIGHT := Color(1.0, 0.80, 0.40, 1.0)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_BORDER_BRIGHT := Color(0.85, 0.88, 0.92, 0.42)
const C_TEXT_MUTED := Color(0.50, 0.54, 0.58, 0.85)

# Tintes aplicados por modulate a iconos y etiquetas (el shader de iconos
# multiplica por COLOR, por lo que el icono blanco adopta el tinte).
const TINTE_NEUTRO := Color(1.0, 1.0, 1.0, 1.0)
const TINTE_AMBER := Color(1.0, 0.82, 0.45, 1.0)
const TINTE_PELIGRO := Color(1.0, 0.56, 0.54, 1.0)
const TINTE_PELIGRO_HOVER := Color(1.0, 0.70, 0.68, 1.0)
const TINTE_TINTA := Color(0.12, 0.09, 0.04, 1.0)
const TINTE_TINTA_HOVER := Color(0.05, 0.04, 0.02, 1.0)

var _audio_player_menu: AudioStreamPlayer = null
var _toast_actual: PanelContainer = null
static var _bienvenida_mostrada: bool = false
var _ad_view = null
var _comunidad_modal: Control = null
var _timer_presencia: Timer = null

@onready var fondo_3d: TextureRect = $Fondo3D
@onready var camera_menu: Camera3D = null

@onready var top_bar: HBoxContainer = $TopBar
@onready var nav_panel: PanelContainer = $LeftNav
@onready var perfil_panel: PanelContainer = $PerfilPanel
@onready var bottom_dock: CenterContainer = $BottomDock
@onready var hint_chip: PanelContainer = $HintChip

@onready var barra_divisas: BarraDivisas = $TopBar/TopRightEconomy

@onready var btn_tienda: Button = $LeftNav/VBox/BtnTienda
@onready var btn_garaje: Button = $LeftNav/VBox/BtnGaraje
@onready var btn_pase_elite: Button = $LeftNav/VBox/BtnPaseElite
@onready var punto_pase: Panel = $LeftNav/VBox/BtnPaseElite/PuntoPase
@onready var btn_misiones: Button = $LeftNav/VBox/BtnMisiones
@onready var btn_comunidad: Button = $LeftNav/VBox/BtnComunidad
@onready var btn_soporte: Button = $LeftNav/VBox/BtnSoporte
var btn_misiones_menu: Button = null
var btn_chat: Button = null
var _soporte_layer: CanvasLayer = null

@onready var avatar_perfil: TextureRect = $PerfilPanel/VBox/HBoxAvatar/AvatarMarco/Lienzo/Avatar
@onready var avatar_inicial: Label = $PerfilPanel/VBox/HBoxAvatar/AvatarMarco/Lienzo/LabelInicial
@onready var label_nombre: Label = $PerfilPanel/VBox/LabelNombre
@onready var label_nivel: Label = $PerfilPanel/VBox/HBoxNivel/PanelNivel/LabelNivel
@onready var label_id: Label = $PerfilPanel/VBox/HBoxHeader/LabelId
@onready var label_xp: Label = $PerfilPanel/VBox/VBoxProgreso/HBoxCaption/LabelXp
@onready var barra_xp: ProgressBar = $PerfilPanel/VBox/VBoxProgreso/BarraXp
@onready var btn_ver_perfil: Button = $PerfilPanel/VBox/BtnVerPerfil

var _perfil_root: Control = null
var _tarjeta_fondo_rect: TextureRect = null
var _xp_ring_mat: ShaderMaterial = null
var _nivel_lateral_box: VBoxContainer = null

@onready var btn_multijugador: Button = $BottomDock/DockBar/Contenido/BtnMultijugador
@onready var btn_editor_mapas: Button = $BottomDock/DockBar/Contenido/BtnEditorMapas
@onready var btn_config: Button = $BottomDock/DockBar/Contenido/IconCluster/BtnConfig
@onready var btn_salir: Button = $BottomDock/DockBar/Contenido/IconCluster/BtnSalir


func _ready() -> void:
	var sv_bodega := get_node_or_null("Node3D/SubViewport2") as SubViewport
	if sv_bodega:
		sv_bodega.positional_shadow_atlas_size = 0
		sv_bodega.msaa_3d = Viewport.MSAA_DISABLED
		sv_bodega.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		sv_bodega.use_taa = false
		sv_bodega.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		sv_bodega.scaling_3d_scale = 0.85
		if OS.get_name() in ["Android", "iOS"] or OS.has_feature("mobile"):
			sv_bodega.size = Vector2i(960, 432)
		else:
			sv_bodega.size = Vector2i(1280, 576)
	camera_menu = get_node_or_null("Node3D/SubViewport2/Bodega/Camera3D")
	if fondo_3d:
		fondo_3d.mouse_filter = Control.MOUSE_FILTER_PASS
		if not fondo_3d.gui_input.is_connected(_on_fondo_gui_input):
			fondo_3d.gui_input.connect(_on_fondo_gui_input)

	_reorganizar_perfil_superior_izquierda()
	_crear_boton_misiones_menu()
	_crear_boton_chat_menu()
	_estilizar_controles()
	_actualizar_label_version()
	_aplicar_avatar_circular()
	_conectar_botones()
	_actualizar_datos_usuario()
	_animar_entrada()
	_mostrar_bienvenida_usuario()

	if DatosUsuario:
		if not DatosUsuario.nombre_usuario_cambiado.is_connected(_on_nombre_actualizado):
			DatosUsuario.nombre_usuario_cambiado.connect(_on_nombre_actualizado)
		if (
			DatosUsuario.has_signal("avatar_cambiada")
			and not DatosUsuario.avatar_cambiada.is_connected(_on_avatar_actualizada)
		):
			DatosUsuario.avatar_cambiada.connect(_on_avatar_actualizada)

	if not visibility_changed.is_connected(_actualizar_datos_usuario):
		visibility_changed.connect(_actualizar_datos_usuario)

	_start_menu_music()
	_iniciar_anuncio_menu()
	_cargar_vehiculo_seleccionado_en_fondo()
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb:
		if sb.has_signal("perfil_cargado") and not sb.perfil_cargado.is_connected(_on_perfil_nube_cargado):
			sb.perfil_cargado.connect(_on_perfil_nube_cargado)
		if sb.has_method("esta_autenticado") and sb.esta_autenticado() and ("perfil_sincronizado" in sb) and not sb.perfil_sincronizado and sb.has_method("obtener_perfil"):
			sb.obtener_perfil()
	_iniciar_presencia_ligera()
	_verificar_onboarding_inicial()

func _verificar_onboarding_inicial() -> void:
	if not DatosUsuario or not ("onboarding_menu_completado" in DatosUsuario):
		return
	if bool(DatosUsuario.onboarding_menu_completado):
		return
	# Esperar a que termine la animacion de entrada para obtener los rectangulos reales de cada boton
	await get_tree().create_timer(0.65).timeout
	if not is_inside_tree() or not visible:
		return
	if bool(DatosUsuario.onboarding_menu_completado):
		return
	var target_perfil: Control = _perfil_root if is_instance_valid(_perfil_root) else perfil_panel
	var target_misiones: Control = btn_misiones_menu if is_instance_valid(btn_misiones_menu) else btn_misiones
	var pasos: Array = [
		{
			"control": target_perfil,
			"titulo": "TU PERFIL",
			"descripcion": "AQUI VES TU NOMBRE, NIVEL Y EXPERIENCIA. TOCALO PARA PERSONALIZAR TU IDENTIDAD."
		},
		{
			"control": barra_divisas,
			"titulo": "ECONOMIA",
			"descripcion": "CONSULTA TU DINERO Y TUS ESMERALDAS PARA COMPRAR Y MEJORAR DENTRO DEL JUEGO."
		},
		{
			"control": btn_garaje,
			"titulo": "GARAJE",
			"descripcion": "ADMINISTRA TUS VEHICULOS Y PERSONALIZA SU APARIENCIA, INTERIOR Y ACCESORIOS."
		},
		{
			"control": btn_tienda,
			"titulo": "TIENDA",
			"descripcion": "CONSIGUE ARTICULOS, ACCESORIOS, MONEDA Y CONTENIDO EXCLUSIVO."
		},
		{
			"control": btn_pase_elite,
			"titulo": "PASE ELITE",
			"descripcion": "RECLAMA RECOMPENSAS DIARIAS Y PREMIOS EXCLUSIVOS DE CADA TEMPORADA."
		},
		{
			"control": target_misiones,
			"titulo": "MISIONES DIARIAS",
			"descripcion": "COMPLETA RETOS TODOS LOS DIAS PARA GANAR DINERO, EXPERIENCIA Y RECOMPENSAS."
		},
		{
			"control": btn_multijugador,
			"titulo": "CONVOY ONLINE",
			"descripcion": "UNETE A SALAS ACTIVAS O CONDUCE CON OTROS JUGADORES EN TIEMPO REAL."
		},
		{
			"control": btn_editor_mapas,
			"titulo": "EDITOR DE MAPAS",
			"descripcion": "CREA, EDITA Y COMPARTE TUS PROPIAS RUTAS CON LA COMUNIDAD."
		}
	]
	var tutorial := SCRIPT_TUTORIAL_MENU.new()
	add_child(tutorial)
	tutorial.iniciar(pasos)

func _actualizar_label_version() -> void:
	var lbl_beta := get_node_or_null("TopBar/VBoxLogotipo/HBoxBeta/BetaPill/LabelBeta") as Label
	if not lbl_beta:
		return
	var ver := _obtener_version_exportacion()
	if not ver.is_empty():
		lbl_beta.text = "ALPHA " + ver


func _obtener_version_exportacion() -> String:
	if FileAccess.file_exists("res://version_export.txt"):
		var f := FileAccess.open("res://version_export.txt", FileAccess.READ)
		if f:
			var txt := f.get_as_text().strip_edges()
			if not txt.is_empty():
				return txt

	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") == OK:
		for sec in cfg.get_sections():
			if sec.ends_with(".options"):
				continue
			var opt_sec := sec + ".options"
			if not cfg.has_section(opt_sec):
				continue
			var v := str(cfg.get_value(opt_sec, "version/name", "")).strip_edges()
			if not v.is_empty():
				return v

	return str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()


func _on_perfil_nube_cargado(_perfil: Dictionary) -> void:
	_actualizar_datos_usuario()
	_cargar_vehiculo_seleccionado_en_fondo()

const CATALOGO_VEHICULOS_MENU := {
	"T800_A": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800_Alargada": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800_Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"T800Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"Ken T800 Grua": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/T800_Grua.tscn",
	"Mespark": "res://modelos3d/vehiculos/automoviles/Mespark/mespark.tscn",
	"Duster": "res://modelos3d/vehiculos/automoviles/Duster/duster.tscn",
	"ToyotaHiace": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Hiage": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Pardo": "res://modelos3d/vehiculos/automoviles/Pardo/pardo.tscn",
	"T800": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"800_Modular": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T680": "res://modelos3d/vehiculos/tractomulas/cabezotes/T680/T680.tscn",
	"Kodiak": "res://modelos3d/vehiculos/tractomulas/cabezotes/KODIAK/kodiak.tscn",
	"NPR": "res://modelos3d/vehiculos/NPR/npr.tscn",
	"Sprinter": "res://modelos3d/vehiculos/automoviles/sprinter/sprinter_repartidor.tscn"
}

func _cargar_vehiculo_seleccionado_en_fondo() -> void:
	var bodega := get_node_or_null("Node3D/SubViewport2/Bodega")
	if not bodega:
		return

	var id_vehiculo := "T800_A"
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		if "guardado_player_vehiculo_nombre" in du and str(du.guardado_player_vehiculo_nombre) != "":
			id_vehiculo = str(du.guardado_player_vehiculo_nombre)
		elif "vehiculo_actual" in du and str(du.vehiculo_actual) != "":
			id_vehiculo = str(du.vehiculo_actual)

	if not CATALOGO_VEHICULOS_MENU.has(id_vehiculo):
		for k in CATALOGO_VEHICULOS_MENU.keys():
			if k.to_lower() in id_vehiculo.to_lower() or id_vehiculo.to_lower() in k.to_lower():
				id_vehiculo = k
				break
		if not CATALOGO_VEHICULOS_MENU.has(id_vehiculo):
			id_vehiculo = "T800_A"

	var vehiculo_actual_nodo: Node3D = bodega.get_node_or_null("VehiculoMenuSeleccionado")
	if not vehiculo_actual_nodo:
		vehiculo_actual_nodo = bodega.get_node_or_null("T800_Alargada")
		if not vehiculo_actual_nodo:
			vehiculo_actual_nodo = bodega.find_child("*T800*", true, false) as Node3D

	var spawn_xform := Transform3D.IDENTITY
	if vehiculo_actual_nodo:
		spawn_xform = vehiculo_actual_nodo.transform
		var ya_coincide := vehiculo_actual_nodo.has_meta("modelo_id") and str(vehiculo_actual_nodo.get_meta("modelo_id")) == id_vehiculo
		var es_t800_default := (id_vehiculo == "T800_A" or id_vehiculo == "T800_Alargada" or id_vehiculo == "T800") and ("T800" in vehiculo_actual_nodo.name)
		if not ya_coincide and not es_t800_default:
			vehiculo_actual_nodo.queue_free()
			vehiculo_actual_nodo = null

	if not vehiculo_actual_nodo:
		var ruta: String = CATALOGO_VEHICULOS_MENU.get(id_vehiculo, CATALOGO_VEHICULOS_MENU["T800_A"])
		print("[MainMenuModerno] Cargando vehiculo fondo: ", id_vehiculo, " ruta=", ruta)
		if ResourceLoader.exists(ruta):
			var ps := load(ruta) as PackedScene
			if ps:
				vehiculo_actual_nodo = ps.instantiate() as Node3D
				if vehiculo_actual_nodo:
					vehiculo_actual_nodo.name = "VehiculoMenuSeleccionado"
					bodega.add_child(vehiculo_actual_nodo)
					vehiculo_actual_nodo.transform = spawn_xform
					print("[MainMenuModerno] Vehiculo fondo instanciado OK: ", id_vehiculo)

	if not vehiculo_actual_nodo:
		return

	if vehiculo_actual_nodo is RigidBody3D:
		vehiculo_actual_nodo.freeze = true
		vehiculo_actual_nodo.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	elif "freeze" in vehiculo_actual_nodo:
		vehiculo_actual_nodo.set("freeze", true)

	vehiculo_actual_nodo.set_meta("modelo_id", id_vehiculo)
	var cust: Node = vehiculo_actual_nodo.get_node_or_null("CustomizerComponent")
	if not cust:
		cust = vehiculo_actual_nodo.find_child("CustomizerComponent", true, false)
	if not cust:
		var cust_script := load("res://codigo/sistemas/taller/customizer_component.gd")
		if cust_script:
			cust = Node.new()
			cust.set_script(cust_script)
			cust.name = "CustomizerComponent"
			vehiculo_actual_nodo.add_child(cust)
	if cust and cust.has_method("cargar_personalizacion"):
		cust.cargar_personalizacion()
	_desactivar_logica_vehiculo_menu(vehiculo_actual_nodo)
	if not ("T800" in id_vehiculo):
		call_deferred("_posicionar_vehiculo_en_piso_menu", vehiculo_actual_nodo)
	call_deferred("_ajustar_camara_menu_vehiculo", vehiculo_actual_nodo)


func _ajustar_camara_menu_vehiculo(vehiculo: Node3D) -> void:
	if not is_instance_valid(vehiculo) or not is_instance_valid(camera_menu):
		return
	if not camera_menu.has_method("ajustar_escala_vehiculo"):
		return
	var bounds := AABB()
	var tiene_bounds := false
	var cola: Array[Node] = [vehiculo]
	while not cola.is_empty():
		var n: Node = cola.pop_back()
		if n is MeshInstance3D and n.mesh and n.name != "NeonUnderglowPlane":
			var mi := n as MeshInstance3D
			var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
			if not tiene_bounds:
				bounds = aabb
				tiene_bounds = true
			else:
				bounds = bounds.merge(aabb)
		for h in n.get_children():
			cola.append(h)
	if not tiene_bounds:
		return
	var largo: float = maxf(bounds.size.x, bounds.size.z)
	var alto: float = bounds.size.y
	var factor_radio: float = clampf(largo / 7.8, 0.48, 1.0)
	var factor_altura: float = clampf(alto / 3.0, 0.62, 1.0)
	camera_menu.call("ajustar_escala_vehiculo", factor_radio, factor_altura)


func _posicionar_vehiculo_en_piso_menu(vehiculo: Node3D) -> void:
	if not is_instance_valid(vehiculo):
		return
	var min_y: float = INF
	var cola: Array[Node] = [vehiculo]
	while not cola.is_empty():
		var n: Node = cola.pop_back()
		if n is MeshInstance3D and n.mesh and n.name != "NeonUnderglowPlane":
			var mi := n as MeshInstance3D
			var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
			min_y = minf(min_y, aabb.position.y)
		for h in n.get_children():
			cola.append(h)
	if min_y < INF:
		vehiculo.global_position.y += (0.105 - min_y)

func _desactivar_logica_vehiculo_menu(vehiculo: Node) -> void:
	if not is_instance_valid(vehiculo):
		return
	vehiculo.process_mode = Node.PROCESS_MODE_DISABLED
	for n in vehiculo.find_children("*", "", true, false):
		if n is Camera3D:
			n.current = false
		elif n is Light3D:
			n.visible = false
		elif n is AudioStreamPlayer3D or n is AudioStreamPlayer:
			n.stop()


func _exit_tree() -> void:
	_destruir_anuncio_menu()


func _iniciar_anuncio_menu() -> void:
	if OS.get_name() != "Android" and OS.get_name() != "iOS":
		return
	if not ClassDB.class_exists("MobileAds") or not ClassDB.class_exists("AdView"):
		return
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status) -> void:
		_cargar_anuncio_menu()
	MobileAds.initialize(listener)


func _cargar_anuncio_menu() -> void:
	var ad_unit_id := _obtener_banner_menu_ad_unit_id()
	if ad_unit_id.is_empty():
		push_error("[AdMob] Falta configurar el banner fijo del menu principal.")
		return
	var ad_size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(int(size.x))
	if ad_size.width <= 0:
		ad_size = AdSize.BANNER
	_ad_view = AdView.new(ad_unit_id, ad_size, AdPosition.TOP)
	var listener := AdListener.new()
	listener.on_ad_loaded = func() -> void:
		if is_instance_valid(_ad_view):
			_ad_view.show()
	listener.on_ad_failed_to_load = func(error) -> void:
		push_warning("[AdMob] No se pudo cargar el banner del menu: %s" % str(error))
	_ad_view.ad_listener = listener
	_ad_view.load_ad(AdRequest.new())


func _obtener_banner_menu_ad_unit_id() -> String:
	var setting_name := "nuestra_tierra/admob/banner_menu_unit_id_android"
	if OS.get_name() == "iOS":
		setting_name = "nuestra_tierra/admob/banner_menu_unit_id_ios"
	if ProjectSettings.has_setting(setting_name):
		var configured_id := str(ProjectSettings.get_setting(setting_name)).strip_edges()
		if not configured_id.is_empty():
			return configured_id
	if OS.is_debug_build() and OS.get_name() == "Android":
		return "ca-app-pub-3940256099942544/9214589741"
	if OS.is_debug_build() and OS.get_name() == "iOS":
		return "ca-app-pub-3940256099942544/2934735716"
	return ""


func _destruir_anuncio_menu() -> void:
	if is_instance_valid(_ad_view):
		_ad_view.destroy()
	_ad_view = null


# ═══════════════════════════════════════════════════════════════════════
# ESTILOS
# ═══════════════════════════════════════════════════════════════════════

func _estilizar_controles() -> void:
	for btn in _botones_nav():
		_aplicar_estilo_nav(btn)
		_conectar_hover(btn, _icono_de(btn), _label_de(btn), TINTE_NEUTRO, TINTE_AMBER)
		_preparar_boton(btn, 1.01)

	for btn in [btn_multijugador, btn_editor_mapas]:
		if btn:
			_aplicar_estilo_secundario(btn, btn == btn_multijugador)
			_conectar_hover(
				btn, _icono_de(btn), _label_de(btn), TINTE_NEUTRO, TINTE_AMBER
			)
			_preparar_boton(btn, 1.02)

	if btn_config:
		_aplicar_estilo_icono(btn_config, false)
		_conectar_hover(btn_config, _icono_de(btn_config), _label_de(btn_config), TINTE_NEUTRO, TINTE_AMBER)
		_preparar_boton(btn_config, 1.02)

	if btn_salir:
		_aplicar_estilo_icono(btn_salir, true)
		_conectar_hover(btn_salir, _icono_de(btn_salir), _label_de(btn_salir), TINTE_PELIGRO, TINTE_PELIGRO_HOVER)
		_preparar_boton(btn_salir, 1.02)


func _botones_nav() -> Array:
	return [btn_tienda, btn_garaje, btn_pase_elite, btn_misiones_menu, btn_misiones, btn_comunidad, btn_chat, btn_soporte]


func _todos_los_botones() -> Array:
	var lista := _botones_nav()
	for btn in [btn_multijugador, btn_editor_mapas, btn_config, btn_salir, btn_ver_perfil]:
		if btn != null:
			lista.append(btn)
	return lista


func _crear_estilo(
	fondo: Color, borde: Color, radio: int, grosor: int = 1, sombra: int = 6
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.set_border_width_all(grosor)
	sb.border_color = borde
	sb.set_corner_radius_all(radio)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = sombra
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _aplicar_estilo_nav(btn: Button) -> void:
	var normal := _crear_estilo(Color(0.06, 0.07, 0.08, 0.55), Color(0.78, 0.81, 0.85, 0.10), 10, 1, 0)
	var hover := _crear_estilo(Color(0.13, 0.15, 0.18, 0.92), C_BORDER_BRIGHT, 10, 1, 6)
	var pressed := _crear_estilo(Color(0.18, 0.20, 0.24, 0.96), C_AMBER, 10, 1, 8)
	pressed.border_width_bottom = 2

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = C_AMBER

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 20)


func _aplicar_estilo_primario(btn: Button) -> void:
	var normal := _crear_estilo(
		Color(0.88, 0.68, 0.28, 1.0), Color(1.0, 0.86, 0.55, 0.9), 12, 1, 0
	)
	normal.shadow_color = Color(0.88, 0.68, 0.28, 0.22)
	normal.shadow_size = 14
	normal.shadow_offset = Vector2(0, 4)

	var hover := _crear_estilo(Color(0.96, 0.77, 0.37, 1.0), Color(1.0, 0.92, 0.66, 1.0), 12, 1, 0)
	hover.shadow_color = Color(0.88, 0.68, 0.28, 0.36)
	hover.shadow_size = 18
	hover.shadow_offset = Vector2(0, 4)

	var pressed := _crear_estilo(Color(0.78, 0.58, 0.22, 1.0), Color(1.0, 0.86, 0.55, 1.0), 12, 1, 0)
	pressed.shadow_color = Color(0.88, 0.68, 0.28, 0.18)
	pressed.shadow_size = 8

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(1.0, 1.0, 1.0, 0.85)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 30)


func _aplicar_estilo_secundario(btn: Button, destacado: bool = false) -> void:
	var borde_normal := Color(0.88, 0.68, 0.28, 0.42) if destacado else Color(0.78, 0.81, 0.85, 0.16)
	var fondo_normal := Color(0.09, 0.10, 0.12, 0.86) if destacado else Color(0.08, 0.09, 0.11, 0.78)
	var normal := _crear_estilo(fondo_normal, borde_normal, 12, 1, 4)
	var hover := _crear_estilo(Color(0.13, 0.15, 0.18, 0.94), C_AMBER if destacado else C_BORDER_BRIGHT, 12, 1, 6)
	var pressed := _crear_estilo(Color(0.88, 0.68, 0.28, 0.18), C_AMBER, 12, 1, 8)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = C_AMBER

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)


func _aplicar_estilo_perfil(btn: Button) -> void:
	var normal := _crear_estilo(
		Color(0.88, 0.68, 0.28, 0.1), Color(0.88, 0.68, 0.28, 0.42), 10, 1, 0
	)
	var hover := _crear_estilo(Color(0.88, 0.68, 0.28, 0.2), C_AMBER, 10, 1, 8)
	var pressed := _crear_estilo(Color(0.88, 0.68, 0.28, 0.3), C_AMBER_BRIGHT, 10, 1, 10)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = C_AMBER_BRIGHT

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", C_AMBER)
	btn.add_theme_color_override("font_hover_color", C_AMBER_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", C_AMBER_BRIGHT)
	btn.add_theme_color_override("font_focus_color", C_AMBER)


func _aplicar_estilo_icono(btn: Button, peligro: bool) -> void:
	if btn == null:
		return
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat

	if peligro:
		normal = _crear_estilo(Color(0.78, 0.28, 0.26, 0.10), Color(0.78, 0.28, 0.26, 0.35), 10, 1, 4)
		hover = _crear_estilo(Color(0.78, 0.28, 0.26, 0.24), Color(0.78, 0.28, 0.26, 0.80), 10, 1, 6)
		pressed = _crear_estilo(Color(0.78, 0.28, 0.26, 0.36), C_CRIMSON, 10, 1, 8)
	else:
		normal = _crear_estilo(Color(0.08, 0.09, 0.11, 0.78), Color(0.78, 0.81, 0.85, 0.16), 10, 1, 4)
		hover = _crear_estilo(Color(0.13, 0.15, 0.18, 0.92), C_BORDER_BRIGHT, 10, 1, 6)
		pressed = _crear_estilo(Color(0.88, 0.68, 0.28, 0.18), C_AMBER, 10, 1, 8)

	var focus := hover.duplicate() as StyleBoxFlat
	if not peligro:
		focus.border_color = C_AMBER

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)


# ═══════════════════════════════════════════════════════════════════════
# INTERACCIÓN (hover, foco y pulsación táctil)
# ═══════════════════════════════════════════════════════════════════════

func _icono_de(btn: Button) -> TextureRect:
	if btn == null:
		return null
	var icono := btn.get_node_or_null("Contenido/Icono") as TextureRect
	if icono == null:
		icono = btn.get_node_or_null("Icono") as TextureRect
	return icono


func _label_de(btn: Button) -> Label:
	if btn == null:
		return null
	return btn.get_node_or_null("Contenido/Label") as Label


func _conectar_hover(
	btn: Button, icono: TextureRect, label: Label, tinte_normal: Color, tinte_hover: Color
) -> void:
	if btn == null:
		return

	if icono:
		icono.modulate = tinte_normal
	if label:
		label.modulate = tinte_normal

	btn.set_meta("_hover", false)
	btn.mouse_entered.connect(func() -> void:
		btn.set_meta("_hover", true)
		_tintar(icono, label, tinte_hover)
	)
	btn.mouse_exited.connect(func() -> void:
		btn.set_meta("_hover", false)
		if not btn.has_focus():
			_tintar(icono, label, tinte_normal)
	)
	btn.focus_entered.connect(func() -> void: _tintar(icono, label, tinte_hover))
	btn.focus_exited.connect(func() -> void:
		if not btn.get_meta("_hover", false):
			_tintar(icono, label, tinte_normal)
	)


func _tintar(icono: TextureRect, label: Label, color: Color) -> void:
	for ctrl in [icono, label]:
		if ctrl == null:
			continue
		if ctrl.has_meta("tw_tinte"):
			var prev = ctrl.get_meta("tw_tinte")
			if prev is Tween and prev.is_valid():
				prev.kill()
		var tw: Tween = ctrl.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(ctrl, "modulate", color, 0.15)
		ctrl.set_meta("tw_tinte", tw)


func _preparar_boton(btn: Button, escala_hover: float) -> void:
	if btn == null:
		return

	btn.resized.connect(_actualizar_pivote.bind(btn))
	btn.mouse_entered.connect(func() -> void: _escalar(btn, escala_hover, 0.14))
	btn.mouse_exited.connect(func() -> void: _escalar(btn, 1.0, 0.18))
	btn.button_down.connect(func() -> void: _escalar(btn, 0.95, 0.08))
	btn.button_up.connect(func() -> void:
		var destino := escala_hover if (btn.has_meta("_hover") and btn.get_meta("_hover")) else 1.0
		_escalar(btn, destino, 0.18)
	)


func _escalar(ctrl: Control, factor: float, duracion: float) -> void:
	if ctrl == null:
		return
	if ctrl.has_meta("tw_escala"):
		var prev = ctrl.get_meta("tw_escala")
		if prev is Tween and prev.is_valid():
			prev.kill()
	var tw: Tween = ctrl.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2(factor, factor), duracion)
	ctrl.set_meta("tw_escala", tw)


func _actualizar_pivote(ctrl: Control) -> void:
	if ctrl:
		ctrl.pivot_offset = ctrl.size * 0.5


# ═══════════════════════════════════════════════════════════════════════
# ANIMACIÓN DE ENTRADA (diseño.md §8)
# ═══════════════════════════════════════════════════════════════════════

func _animar_entrada() -> void:
	modulate.a = 0.0
	await get_tree().process_frame

	for btn in _todos_los_botones():
		_actualizar_pivote(btn)

	var elementos := [
		[top_bar, Vector2(0.0, -16.0)],
		[nav_panel, Vector2(-26.0, 0.0)],
		[_perfil_root if is_instance_valid(_perfil_root) else perfil_panel, Vector2(-26.0, 0.0)],
		[bottom_dock, Vector2(0.0, 24.0)],
		[hint_chip, Vector2(0.0, 12.0)],
	]

	var tw: Tween = create_tween()
	tw.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.32)

	for i in elementos.size():
		var ctrl: Control = elementos[i][0]
		var desplazamiento: Vector2 = elementos[i][1]
		var destino: Vector2 = ctrl.position
		var retardo := 0.04 * float(i)
		ctrl.position = destino + desplazamiento
		ctrl.modulate.a = 0.0
		tw.tween_property(ctrl, "position", destino, 0.42).set_delay(retardo)
		tw.tween_property(ctrl, "modulate:a", 1.0, 0.34).set_delay(retardo)


# ═══════════════════════════════════════════════════════════════════════
# DATOS DE USUARIO
# ═══════════════════════════════════════════════════════════════════════

func _actualizar_datos_usuario() -> void:
	var dinero := 0.0
	var esmeraldas := 0

	if DatosUsuario:
		dinero = float(DatosUsuario.dinero)
		esmeraldas = int(DatosUsuario.esmeraldas)

	if barra_divisas:
		barra_divisas.set_valores(dinero, esmeraldas)

	_actualizar_perfil()
	_actualizar_punto_pase()


func _actualizar_perfil() -> void:
	var nombre := "CONDUCTOR"
	var nivel := 0
	var experiencia := 0
	var identificador := ""
	var textura: Texture2D = null

	if DatosUsuario:
		var nombre_guardado := str(DatosUsuario.nombre_usuario).strip_edges()
		if nombre_guardado != "":
			nombre = nombre_guardado
		nivel = int(DatosUsuario.nivel)
		experiencia = int(DatosUsuario.experiencia)
		identificador = str(DatosUsuario.id_usuario).strip_edges()
		textura = DatosUsuario.avatar_texture
		print("[MainMenuModerno] _actualizar_perfil -> nombre=", nombre, " du.nombre_usuario=", DatosUsuario.nombre_usuario, " nivel=", nivel, " id=", identificador, " avatar=", textura != null)
	else:
		print("[MainMenuModerno] _actualizar_perfil -> DatosUsuario es null, nombre=", nombre)

	if label_nombre:
		label_nombre.text = nombre
	if label_id:
		label_id.text = identificador if identificador != "" else "INVITADO"
	if label_nivel:
		label_nivel.text = "NIVEL %s" % _formatear_miles(nivel)

	var rango := RangoConductor.obtener_rango(nivel)
	var color_rango: Color = rango["color"]
	_aplicar_escudo_rango(nivel, rango)

	var requerido := maxi((nivel + 1) * 300, 1)
	var xp_clamped := clampi(experiencia, 0, requerido)
	var pct_f := clampf(float(xp_clamped) / float(requerido), 0.0, 1.0)
	if _xp_ring_mat:
		_xp_ring_mat.set_shader_parameter("progreso", pct_f)
		_xp_ring_mat.set_shader_parameter("color_progreso", color_rango)

	if avatar_perfil:
		avatar_perfil.texture = textura
	if avatar_inicial:
		avatar_inicial.visible = textura == null
		if textura == null:
			var inicial := nombre.substr(0, 1).to_upper()
			avatar_inicial.text = inicial if inicial != "" else "?"

	_actualizar_tarjeta_perfil()


func _reorganizar_perfil_superior_izquierda() -> void:
	if not is_instance_valid(perfil_panel):
		return

	# Mover logotipo/alpha de TopBar hacia la derecha para liberar la esquina superior izquierda
	var vbox_logo := get_node_or_null("TopBar/VBoxLogotipo") as Control
	var spacer_top := get_node_or_null("TopBar/Spacer") as Control
	if vbox_logo and spacer_top and top_bar:
		top_bar.move_child(vbox_logo, spacer_top.get_index() + 1)

	_perfil_root = Control.new()
	_perfil_root.name = "PerfilSuperiorIzq"
	_perfil_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_perfil_root.offset_left = 34.0
	_perfil_root.offset_top = 20.0
	_perfil_root.offset_right = 640.0
	_perfil_root.offset_bottom = 176.0
	_perfil_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perfil_root)
	move_child(_perfil_root, top_bar.get_index() + 1)

	var avatar_marco := perfil_panel.find_child("AvatarMarco", true, false) as PanelContainer
	var vbox_perfil := perfil_panel.get_node_or_null("VBox") as VBoxContainer

	# Reubicar perfil_panel empezando exactamente desde la mitad del anillo/avatar (75px)
	perfil_panel.reparent(_perfil_root)
	perfil_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	perfil_panel.offset_left = 75.0
	perfil_panel.offset_top = 14.0
	perfil_panel.offset_right = 515.0
	perfil_panel.offset_bottom = 142.0
	perfil_panel.clip_contents = true
	perfil_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	perfil_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	perfil_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	perfil_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_ver_perfil_pressed()
	)

	var sb_perfil := StyleBoxFlat.new()
	sb_perfil.bg_color = Color(0.06, 0.07, 0.08, 0.96)
	sb_perfil.set_border_width_all(1)
	sb_perfil.border_color = Color(0.88, 0.68, 0.28, 0.58)
	sb_perfil.set_corner_radius_all(22)
	sb_perfil.shadow_color = Color(0, 0, 0, 0.5)
	sb_perfil.shadow_size = 10
	sb_perfil.shadow_offset = Vector2(0, 4)
	perfil_panel.add_theme_stylebox_override("panel", sb_perfil)

	# Capa de fondo de tarjeta cubriendo el 100% del panel
	var capa_fondo := Control.new()
	capa_fondo.name = "CapaFondoTarjeta"
	capa_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perfil_panel.add_child(capa_fondo)
	perfil_panel.move_child(capa_fondo, 0)

	_tarjeta_fondo_rect = TextureRect.new()
	_tarjeta_fondo_rect.name = "ImagenTarjeta"
	_tarjeta_fondo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tarjeta_fondo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tarjeta_fondo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tarjeta_fondo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_fondo.add_child(_tarjeta_fondo_rect)

	var velo := ColorRect.new()
	velo.name = "VeloLegibilidad"
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.03, 0.04, 0.05, 0.28)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_fondo.add_child(velo)

	# Contenido dentro de la tarjeta: solo nombre grande + subtítulo (sin "PERFIL" ni "VER PERFIL" ni barra)
	if vbox_perfil:
		var margin_cont := MarginContainer.new()
		margin_cont.name = "MarginContenido"
		margin_cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin_cont.add_theme_constant_override("margin_left", 90)
		margin_cont.add_theme_constant_override("margin_right", 18)
		margin_cont.add_theme_constant_override("margin_top", 12)
		margin_cont.add_theme_constant_override("margin_bottom", 12)
		perfil_panel.add_child(margin_cont)
		vbox_perfil.reparent(margin_cont)
		vbox_perfil.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_perfil.add_theme_constant_override("separation", 4)

		for ocultar_nom in ["HBoxHeader", "Separador", "HBoxAvatar", "HBoxNivel", "VBoxProgreso"]:
			var nod := vbox_perfil.get_node_or_null(ocultar_nom) as Control
			if nod:
				nod.visible = false
		if is_instance_valid(btn_ver_perfil):
			btn_ver_perfil.visible = false

		if label_nombre:
			label_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label_nombre.add_theme_font_size_override("font_size", 28)
			label_nombre.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
			label_nombre.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
			label_nombre.add_theme_constant_override("shadow_offset_x", 2)
			label_nombre.add_theme_constant_override("shadow_offset_y", 2)

	# Contenedor circular de Avatar (150x150) con anillo de XP integrado, fuera y ENCIMA de la tarjeta
	var avatar_ring_wrap := Control.new()
	avatar_ring_wrap.name = "AvatarRingWrap"
	avatar_ring_wrap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	avatar_ring_wrap.offset_left = 0.0
	avatar_ring_wrap.offset_top = 3.0
	avatar_ring_wrap.offset_right = 150.0
	avatar_ring_wrap.offset_bottom = 153.0
	avatar_ring_wrap.z_index = 2
	avatar_ring_wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	avatar_ring_wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	avatar_ring_wrap.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_ver_perfil_pressed()
	)
	_perfil_root.add_child(avatar_ring_wrap)

	# Anillo circular de XP
	var xp_ring := ColorRect.new()
	xp_ring.name = "AnilloXP"
	xp_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_ring := Shader.new()
	sh_ring.code = """shader_type canvas_item;
uniform float progreso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_progreso : source_color = vec4(0.88, 0.68, 0.28, 1.0);
uniform vec4 color_fondo : source_color = vec4(0.12, 0.14, 0.17, 0.92);
void fragment() {
	vec2 d = UV - vec2(0.5);
	float dist = length(d);
	float ring = smoothstep(0.415, 0.425, dist) * (1.0 - smoothstep(0.485, 0.495, dist));
	float ang = atan(d.x, -d.y);
	if (ang < 0.0) ang += 6.2831853;
	float norm_ang = ang / 6.2831853;
	float fill = step(norm_ang, progreso);
	vec4 col = mix(color_fondo, color_progreso, fill);
	col.a *= ring;
	COLOR = col;
}"""
	_xp_ring_mat = ShaderMaterial.new()
	_xp_ring_mat.shader = sh_ring
	xp_ring.material = _xp_ring_mat
	avatar_ring_wrap.add_child(xp_ring)

	if avatar_marco:
		avatar_marco.reparent(avatar_ring_wrap)
		avatar_marco.set_anchors_preset(Control.PRESET_TOP_LEFT)
		avatar_marco.offset_left = 11.0
		avatar_marco.offset_top = 11.0
		avatar_marco.offset_right = 139.0
		avatar_marco.offset_bottom = 139.0
		avatar_marco.custom_minimum_size = Vector2(128, 128)
		avatar_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb_av := StyleBoxFlat.new()
		sb_av.bg_color = Color(0.07, 0.08, 0.10, 0.98)
		sb_av.set_border_width_all(2)
		sb_av.border_color = Color(0.78, 0.81, 0.85, 0.28)
		sb_av.set_corner_radius_all(64)
		avatar_marco.add_theme_stylebox_override("panel", sb_av)
		if avatar_inicial:
			avatar_inicial.add_theme_font_size_override("font_size", 42)

	# Bloque de Nivel al lado derecho de la tarjeta (Icono arriba + Número de nivel debajo)
	var nivel_panel := PanelContainer.new()
	nivel_panel.name = "NivelLateralPanel"
	nivel_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	nivel_panel.offset_left = 526.0
	nivel_panel.offset_top = 14.0
	nivel_panel.offset_right = 616.0
	nivel_panel.offset_bottom = 142.0
	var sb_np := _crear_estilo(Color(0.06, 0.07, 0.08, 0.90), Color(0.78, 0.81, 0.85, 0.22), 20, 1, 8)
	sb_np.content_margin_left = 8.0
	sb_np.content_margin_right = 8.0
	sb_np.content_margin_top = 12.0
	sb_np.content_margin_bottom = 10.0
	nivel_panel.add_theme_stylebox_override("panel", sb_np)
	_perfil_root.add_child(nivel_panel)

	_nivel_lateral_box = VBoxContainer.new()
	_nivel_lateral_box.name = "NivelLateralBox"
	_nivel_lateral_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_nivel_lateral_box.add_theme_constant_override("separation", 6)
	nivel_panel.add_child(_nivel_lateral_box)

	if label_nivel:
		label_nivel.reparent(_nivel_lateral_box)
		label_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_nivel.add_theme_font_size_override("font_size", 16)


func _actualizar_tarjeta_perfil() -> void:
	if not is_instance_valid(_tarjeta_fondo_rect):
		return
	var url := ""
	if DatosUsuario and "tarjeta_url" in DatosUsuario:
		url = str(DatosUsuario.tarjeta_url).strip_edges()
	if url == "res://recursos/tarjetas/tarjeta_Alpha.jpg" or (url.is_empty() and DatosUsuario and "tarjeta_id" in DatosUsuario and str(DatosUsuario.tarjeta_id) == "tarjeta_alpha"):
		url = "res://recursos/tarjetas/Tarjeta_Aplha.jpg"
	if url.is_empty():
		_tarjeta_fondo_rect.texture = null
		return
	if not (url.begins_with("http://") or url.begins_with("https://")):
		if ResourceLoader.exists(url):
			_tarjeta_fondo_rect.texture = load(url) as Texture2D
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if status < 200 or status >= 300 or body.is_empty() or not is_instance_valid(_tarjeta_fondo_rect):
			return
		var img := Image.new()
		if img.load_png_from_buffer(body) == OK or img.load_jpg_from_buffer(body) == OK or img.load_webp_from_buffer(body) == OK:
			_tarjeta_fondo_rect.texture = ImageTexture.create_from_image(img)
	)
	if http.request(url, PackedStringArray(["User-Agent: Mozilla/5.0"])) != OK:
		http.queue_free()


func _aplicar_escudo_rango(nivel: int, rango: Dictionary) -> void:
	var color_rango: Color = rango["color"]
	if is_instance_valid(_nivel_lateral_box):
		var escudo_rect := _nivel_lateral_box.get_node_or_null("EscudoRango") as TextureRect
		if not escudo_rect:
			escudo_rect = TextureRect.new()
			escudo_rect.name = "EscudoRango"
			escudo_rect.custom_minimum_size = Vector2(58, 58)
			escudo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			escudo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			escudo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_nivel_lateral_box.add_child(escudo_rect)
			_nivel_lateral_box.move_child(escudo_rect, 0)
		escudo_rect.texture = RangoConductor.obtener_textura_escudo(nivel)
		escudo_rect.tooltip_text = str(rango["nombre"])

	if label_nivel:
		label_nivel.text = "NV. %s" % _formatear_miles(nivel)
		label_nivel.add_theme_color_override("font_color", color_rango.lightened(0.2))

	var vbox_perfil := perfil_panel.find_child("VBox", true, false) as VBoxContainer if is_instance_valid(perfil_panel) else null
	if vbox_perfil:
		var lbl_rango := vbox_perfil.get_node_or_null("LabelRangoConductor") as Label
		if not lbl_rango:
			lbl_rango = Label.new()
			lbl_rango.name = "LabelRangoConductor"
			lbl_rango.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl_rango.add_theme_font_override("font", FONT)
			lbl_rango.add_theme_font_size_override("font_size", 13)
			vbox_perfil.add_child(lbl_rango)
		lbl_rango.text = str(rango["nombre"]).to_upper()
		lbl_rango.add_theme_color_override("font_color", color_rango)


func _actualizar_punto_pase() -> void:
	if punto_pase == null:
		return

	var disponible := false
	if DatosUsuario:
		disponible = (
			DatosUsuario.tiene_pase_elite() and DatosUsuario.puede_reclamar_pase()
		)

	punto_pase.visible = disponible
	if not disponible:
		if punto_pase.has_meta("tw_pulso"):
			var previo = punto_pase.get_meta("tw_pulso")
			if previo is Tween and previo.is_valid():
				previo.kill()
			punto_pase.remove_meta("tw_pulso")
		punto_pase.modulate.a = 1.0
		return

	if punto_pase.has_meta("tw_pulso"):
		return
	var tw := punto_pase.create_tween().set_loops()
	tw.tween_property(punto_pase, "modulate:a", 0.45, 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_property(punto_pase, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE)
	punto_pase.set_meta("tw_pulso", tw)


func _formatear_miles(valor: int) -> String:
	var negativo := valor < 0
	var digitos := str(absi(valor))
	var salida := ""
	for i in range(digitos.length()):
		if i > 0 and (digitos.length() - i) % 3 == 0:
			salida += "."
		salida += digitos[i]
	return ("-" if negativo else "") + salida


func _on_nombre_actualizado(_nuevo_nombre: String) -> void:
	_actualizar_datos_usuario()


func _on_avatar_actualizada(_textura) -> void:
	_actualizar_datos_usuario()


# ═══════════════════════════════════════════════════════════════════════
# FONDO 3D
# ═══════════════════════════════════════════════════════════════════════

func _on_fondo_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag or (
		event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)
	):
		if camera_menu and camera_menu.has_method("rotate_from_input"):
			camera_menu.rotate_from_input(-event.relative.x)


# ═══════════════════════════════════════════════════════════════════════
# NAVEGACIÓN
# ═══════════════════════════════════════════════════════════════════════

func _conectar_botones() -> void:
	if btn_multijugador: btn_multijugador.pressed.connect(_on_multijugador_pressed)
	if btn_editor_mapas: btn_editor_mapas.pressed.connect(_on_editor_mapas_pressed)
	if btn_config: btn_config.pressed.connect(_on_config_pressed)
	if btn_salir: btn_salir.pressed.connect(_on_salir_pressed)

	if btn_tienda: btn_tienda.pressed.connect(_on_tienda_pressed)
	if btn_garaje: btn_garaje.pressed.connect(_on_garaje_nav_pressed)
	if btn_pase_elite: btn_pase_elite.pressed.connect(_on_pase_elite_pressed)
	if btn_misiones_menu: btn_misiones_menu.pressed.connect(_on_misiones_menu_pressed)
	if btn_misiones: btn_misiones.pressed.connect(_on_misiones_pressed)
	if btn_comunidad: btn_comunidad.pressed.connect(_on_comunidad_pressed)
	if btn_chat: btn_chat.pressed.connect(_on_chat_pressed)
	if btn_soporte: btn_soporte.pressed.connect(_on_soporte_pressed)
	if btn_ver_perfil: btn_ver_perfil.pressed.connect(_on_ver_perfil_pressed)


func _on_editor_mapas_pressed() -> void:
	if ResourceLoader.exists(ESCENA_EDITOR_MAPAS):
		get_tree().change_scene_to_file(ESCENA_EDITOR_MAPAS)
	else:
		_mostrar_toast("CENTRO DE MAPAS NO DISPONIBLE")


func _on_multijugador_pressed() -> void:
	var destino := ESCENA_LOBBY_MULTI
	if not ResourceLoader.exists(destino):
		destino = ESCENA_LOBBY_MULTI_FALLBACK
	if ResourceLoader.exists(destino):
		if DatosUsuario:
			DatosUsuario.cambiar_escena(destino)
		else:
			get_tree().change_scene_to_file(destino)
	else:
		_mostrar_toast("CONVOY ONLINE NO DISPONIBLE")


func _on_garage_pressed() -> void:
	if ResourceLoader.exists(ESCENA_GARAJE):
		if DatosUsuario:
			DatosUsuario.cambiar_escena(ESCENA_GARAJE)
		else:
			get_tree().change_scene_to_file(ESCENA_GARAJE)
	else:
		_on_tienda_pressed()


func _on_config_pressed() -> void:
	if has_node("/root/SettingsManager"):
		get_node("/root/SettingsManager").change_to_settings()
	elif ResourceLoader.exists(ESCENA_CONFIG):
		get_tree().change_scene_to_file(ESCENA_CONFIG)
	else:
		_mostrar_toast("CONFIGURACION NO DISPONIBLE")


func _on_salir_pressed() -> void:
	get_tree().quit()


func _on_tienda_pressed() -> void:
	if ResourceLoader.exists(ESCENA_TIENDA):
		if DatosUsuario:
			DatosUsuario.cambiar_escena(ESCENA_TIENDA)
		else:
			get_tree().change_scene_to_file(ESCENA_TIENDA)
	elif ResourceLoader.exists(ESCENA_GARAJE):
		_on_garage_pressed()
	else:
		_mostrar_toast("TIENDA NO DISPONIBLE")


func _on_garaje_nav_pressed() -> void:
	_on_garage_pressed()


func _on_pase_elite_pressed() -> void:
	if ResourceLoader.exists(ESCENA_PASE_ELITE):
		get_tree().change_scene_to_file(ESCENA_PASE_ELITE)
	else:
		_mostrar_toast("PASE ELITE NO DISPONIBLE")


func _on_misiones_menu_pressed() -> void:
	if ResourceLoader.exists(ESCENA_MISIONES):
		if DatosUsuario:
			DatosUsuario.cambiar_escena(ESCENA_MISIONES)
		else:
			get_tree().change_scene_to_file(ESCENA_MISIONES)
	else:
		_mostrar_toast("MISIONES NO DISPONIBLE")


func _crear_boton_misiones_menu() -> void:
	if not is_instance_valid(btn_misiones) or not ResourceLoader.exists(ESCENA_MISIONES):
		return
	var parent_vbox := btn_misiones.get_parent()
	if not is_instance_valid(parent_vbox):
		return
	btn_misiones_menu = btn_misiones.duplicate() as Button
	btn_misiones_menu.name = "BtnMisionesMenu"
	btn_misiones_menu.tooltip_text = "Ver misiones diarias y progreso"
	parent_vbox.add_child(btn_misiones_menu)
	parent_vbox.move_child(btn_misiones_menu, btn_misiones.get_index())
	var lbl := _label_de(btn_misiones_menu)
	if lbl:
		lbl.text = "MISIONES"


func _on_misiones_pressed() -> void:
	var ruta_ruleta := "res://interfaz/pantallas/ruleta/RuletaPremios.tscn"
	if ResourceLoader.exists(ruta_ruleta):
		if DatosUsuario:
			DatosUsuario.cambiar_escena(ruta_ruleta)
		else:
			get_tree().change_scene_to_file(ruta_ruleta)
	else:
		_mostrar_toast("RULETA NO DISPONIBLE")


func _on_comunidad_pressed() -> void:
	if not is_instance_valid(_comunidad_modal):
		_comunidad_modal = Control.new()
		_comunidad_modal.name = "ComunidadModal"
		_comunidad_modal.set_script(SCRIPT_COMUNIDAD_MODAL)
		add_child(_comunidad_modal)
	if _comunidad_modal.has_method("abrir"):
		_comunidad_modal.abrir()


func _on_chat_pressed() -> void:
	var ms := get_node_or_null("/root/MenuSystem")
	if ms and ms.has_method("abrir_chat"):
		ms.abrir_chat()


func _crear_boton_chat_menu() -> void:
	if not is_instance_valid(btn_comunidad):
		return
	var parent_vbox := btn_comunidad.get_parent()
	if not is_instance_valid(parent_vbox):
		return
	btn_chat = btn_comunidad.duplicate() as Button
	btn_chat.name = "BtnChat"
	parent_vbox.add_child(btn_chat)
	parent_vbox.move_child(btn_chat, btn_comunidad.get_index() + 1)

	var lbl := _label_de(btn_chat)
	if lbl:
		lbl.text = "CHAT"
	var ico := _icono_de(btn_chat)
	if ico:
		var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var dx := (x - 15.5) / 11.5
				var dy := (y - 13.5) / 8.5
				if dx * dx + dy * dy <= 1.0:
					img.set_pixel(x, y, Color.WHITE)
				elif x >= 8 and x <= 14 and y >= 20 and y <= 26 and (y - 20) <= (14 - x):
					img.set_pixel(x, y, Color.WHITE)
		ico.texture = ImageTexture.create_from_image(img)


func _iniciar_presencia_ligera() -> void:
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("actualizar_presencia"):
		sb.actualizar_presencia()
	_timer_presencia = Timer.new()
	_timer_presencia.wait_time = 60.0
	_timer_presencia.one_shot = false
	_timer_presencia.autostart = true
	_timer_presencia.timeout.connect(func() -> void:
		var supa := get_node_or_null("/root/SupabaseManager")
		if supa and supa.has_method("actualizar_presencia"):
			supa.actualizar_presencia()
	)
	add_child(_timer_presencia)


func _on_soporte_pressed() -> void:
	_abrir_modal_soporte()


func _abrir_modal_soporte() -> void:
	if is_instance_valid(_soporte_layer):
		_soporte_layer.queue_free()
	_soporte_layer = CanvasLayer.new()
	_soporte_layer.name = "ModalSoporteLayer"
	_soporte_layer.layer = 110
	add_child(_soporte_layer)

	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.03, 0.04, 0.78)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_cerrar_modal_soporte()
	)
	_soporte_layer.add_child(fondo)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_soporte_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1100, 680)
	panel.add_theme_stylebox_override("panel", _crear_estilo(Color(0.06, 0.07, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.24), 14, 1, 14))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 20)
	margin.add_child(root_vb)

	var header := HBoxContainer.new()
	root_vb.add_child(header)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_vb)

	var lbl_t := Label.new()
	lbl_t.text = "AYUDA Y SOPORTE"
	lbl_t.add_theme_font_override("font", FONT)
	lbl_t.add_theme_font_size_override("font_size", 38)
	lbl_t.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	title_vb.add_child(lbl_t)

	var ver := _obtener_version_exportacion()
	var uid := str(DatosUsuario.id_usuario) if DatosUsuario and not str(DatosUsuario.id_usuario).is_empty() else "INVITADO"
	var lbl_sub := Label.new()
	lbl_sub.text = "VERSIÓN %s  ·  ID CONDUCTOR: %s" % [ver if not ver.is_empty() else "0.0.8", uid]
	lbl_sub.add_theme_font_override("font", FONT)
	lbl_sub.add_theme_font_size_override("font_size", 18)
	lbl_sub.add_theme_color_override("font_color", C_AMBER)
	title_vb.add_child(lbl_sub)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(160, 56)
	btn_cerrar.add_theme_font_override("font", FONT)
	btn_cerrar.add_theme_font_size_override("font_size", 24)
	btn_cerrar.add_theme_color_override("font_color", Color(1.0, 0.92, 0.92))
	btn_cerrar.add_theme_stylebox_override("normal", _crear_estilo(Color(0.78, 0.28, 0.26, 0.95), Color(1.0, 0.55, 0.52, 0.6), 10, 1, 6))
	btn_cerrar.add_theme_stylebox_override("hover", _crear_estilo(Color(0.88, 0.34, 0.32, 1.0), Color(1.0, 0.70, 0.68, 0.9), 10, 1, 8))
	btn_cerrar.pressed.connect(_cerrar_modal_soporte)
	header.add_child(btn_cerrar)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 22)
	root_vb.add_child(cols)

	# Tarjeta izquierda: Guía rápida
	var card_guia := PanelContainer.new()
	card_guia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_guia.add_theme_stylebox_override("panel", _crear_estilo(Color(0.09, 0.10, 0.12, 0.90), C_BORDER_FROST, 12, 1, 6))
	cols.add_child(card_guia)

	var m_guia := MarginContainer.new()
	m_guia.add_theme_constant_override("margin_left", 24)
	m_guia.add_theme_constant_override("margin_right", 24)
	m_guia.add_theme_constant_override("margin_top", 20)
	m_guia.add_theme_constant_override("margin_bottom", 20)
	card_guia.add_child(m_guia)

	var vb_guia := VBoxContainer.new()
	vb_guia.add_theme_constant_override("separation", 14)
	m_guia.add_child(vb_guia)

	var lbl_gt := Label.new()
	lbl_gt.text = "GUÍA RÁPIDA DEL CONDUCTOR"
	lbl_gt.add_theme_font_override("font", FONT)
	lbl_gt.add_theme_font_size_override("font_size", 24)
	lbl_gt.add_theme_color_override("font_color", C_AMBER)
	vb_guia.add_child(lbl_gt)

	var lbl_gtxt := Label.new()
	lbl_gtxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_gtxt.add_theme_font_size_override("font_size", 22)
	lbl_gtxt.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93))
	lbl_gtxt.text = "• Licencias: Aprueba C1, C2 y C3 en la Academia para conducir camiones y tractomulas.\n\n• Centro de Mapas: Crea tus propias rutas o descarga mapas de la comunidad.\n\n• Convoy Online: Crea una sala desde un mapa y comparte el código con hasta 5 amigos.\n\n• Guardado en la nube: Tu progreso se sincroniza automáticamente con tu cuenta."
	vb_guia.add_child(lbl_gtxt)

	# Tarjeta derecha: Ticket de soporte
	var card_ticket := PanelContainer.new()
	card_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_ticket.add_theme_stylebox_override("panel", _crear_estilo(Color(0.09, 0.10, 0.12, 0.90), C_BORDER_FROST, 12, 1, 6))
	cols.add_child(card_ticket)

	var m_tk := MarginContainer.new()
	m_tk.add_theme_constant_override("margin_left", 24)
	m_tk.add_theme_constant_override("margin_right", 24)
	m_tk.add_theme_constant_override("margin_top", 20)
	m_tk.add_theme_constant_override("margin_bottom", 20)
	card_ticket.add_child(m_tk)

	var vb_tk := VBoxContainer.new()
	vb_tk.add_theme_constant_override("separation", 14)
	m_tk.add_child(vb_tk)

	var lbl_tt := Label.new()
	lbl_tt.text = "REPORTAR PROBLEMA O SUGERENCIA"
	lbl_tt.add_theme_font_override("font", FONT)
	lbl_tt.add_theme_font_size_override("font_size", 24)
	lbl_tt.add_theme_color_override("font_color", C_AMBER)
	vb_tk.add_child(lbl_tt)

	var txt_ticket := TextEdit.new()
	txt_ticket.size_flags_vertical = Control.SIZE_EXPAND_FILL
	txt_ticket.placeholder_text = "Describe el fallo o tu consulta aquí..."
	txt_ticket.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	txt_ticket.add_theme_font_size_override("font_size", 22)
	txt_ticket.add_theme_stylebox_override("normal", _crear_estilo(Color(0.05, 0.06, 0.08, 0.95), C_BORDER_FROST, 10, 1, 0))
	vb_tk.add_child(txt_ticket)

	var lbl_estado := Label.new()
	lbl_estado.text = ""
	lbl_estado.add_theme_font_size_override("font_size", 18)
	lbl_estado.add_theme_color_override("font_color", Color(0.35, 0.92, 0.55))
	vb_tk.add_child(lbl_estado)

	var btn_enviar := Button.new()
	btn_enviar.text = "ENVIAR REPORTE"
	btn_enviar.custom_minimum_size = Vector2(0, 62)
	btn_enviar.add_theme_font_override("font", FONT)
	btn_enviar.add_theme_font_size_override("font_size", 24)
	btn_enviar.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04))
	btn_enviar.add_theme_stylebox_override("normal", _crear_estilo(C_AMBER, Color(1.0, 0.86, 0.55, 0.9), 10, 1, 6))
	btn_enviar.add_theme_stylebox_override("hover", _crear_estilo(C_AMBER_BRIGHT, Color(1.0, 0.92, 0.65, 1.0), 10, 1, 8))
	btn_enviar.pressed.connect(func() -> void:
		var msg := txt_ticket.text.strip_edges()
		if msg.length() < 6:
			lbl_estado.add_theme_color_override("font_color", Color(0.95, 0.45, 0.40))
			lbl_estado.text = "Escribe al menos 6 caracteres para enviar."
			return
		_guardar_ticket_soporte(msg)
		txt_ticket.text = ""
		lbl_estado.add_theme_color_override("font_color", Color(0.35, 0.92, 0.55))
		lbl_estado.text = "Reporte guardado correctamente. ¡Gracias!"
	)
	vb_tk.add_child(btn_enviar)

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(550, 340)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cerrar_modal_soporte() -> void:
	if is_instance_valid(_soporte_layer):
		_soporte_layer.queue_free()
		_soporte_layer = null


func _guardar_ticket_soporte(mensaje: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://soporte_tickets.cfg")
	var lista: Array = cfg.get_value("tickets", "items", [])
	var ticket := {
		"fecha": Time.get_datetime_string_from_system(true),
		"uid": str(DatosUsuario.id_usuario) if DatosUsuario else "",
		"nombre": str(DatosUsuario.nombre_usuario) if DatosUsuario else "",
		"version": _obtener_version_exportacion(),
		"mensaje": mensaje
	}
	lista.append(ticket)
	cfg.set_value("tickets", "items", lista)
	cfg.save("user://soporte_tickets.cfg")
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and "SUPABASE_URL" in sb and "SUPABASE_KEY" in sb:
		var http := HTTPRequest.new()
		http.timeout = 8.0
		add_child(http)
		http.request_completed.connect(func(_r: int, _s: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
			http.queue_free()
		)
		var url := "%s/rest/v1/web_colecciones" % str(sb.SUPABASE_URL)
		var hdrs := PackedStringArray([
			"apikey: " + str(sb.SUPABASE_KEY),
			"Content-Type: application/json",
			"Prefer: resolution=merge-duplicates"
		])
		var tid := "ticket_%d_%d" % [Time.get_unix_time_from_system(), randi() % 10000]
		http.request(url, hdrs, HTTPClient.METHOD_POST, JSON.stringify({"coleccion": "soporte_tickets", "id": tid, "datos": ticket}))


func _on_ver_perfil_pressed() -> void:
	if ResourceLoader.exists(ESCENA_PERFIL):
		if DatosUsuario and "escenas_precargadas" in DatosUsuario and DatosUsuario.escenas_precargadas.has(ESCENA_PERFIL):
			var ps: PackedScene = DatosUsuario.escenas_precargadas[ESCENA_PERFIL] as PackedScene
			if ps:
				get_tree().change_scene_to_packed(ps)
				return
		get_tree().change_scene_to_file(ESCENA_PERFIL)
	else:
		_mostrar_toast("PERFIL NO DISPONIBLE")


# ═══════════════════════════════════════════════════════════════════════
# AVISO FLOTANTE (feedback para acciones sin escena todavía)
# ═══════════════════════════════════════════════════════════════════════

func _aplicar_avatar_circular() -> void:
	if not avatar_perfil:
		return
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float alpha = 1.0 - smoothstep(0.48, 0.5, length(d));
	vec4 col = texture(TEXTURE, UV) * COLOR;
	col.a *= alpha;
	COLOR = col;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	avatar_perfil.material = mat


func _mostrar_bienvenida_usuario() -> void:
	if _bienvenida_mostrada:
		return
	_bienvenida_mostrada = true
	var nombre := "Conductor"
	if DatosUsuario:
		var n := str(DatosUsuario.nombre_usuario).strip_edges()
		if not n.is_empty():
			nombre = n
	call_deferred("_mostrar_toast", "BIENVENIDO, " + nombre)


func _mostrar_toast(texto: String) -> void:
	if _toast_actual and is_instance_valid(_toast_actual):
		_toast_actual.queue_free()
		_toast_actual = null

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := _crear_estilo(Color(0.09, 0.10, 0.12, 0.95), C_AMBER, 10, 1, 10)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", C_TEXT_MUTED.lightened(0.45))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)

	add_child(panel)
	_toast_actual = panel

	# Centrado en la parte alta de la pantalla, bajo la barra superior.
	panel.size = Vector2(440.0, 52.0)
	panel.position = Vector2((size.x - panel.size.x) * 0.5, 196.0)
	panel.pivot_offset = panel.size * 0.5
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.94)

	var tw: Tween = create_tween()
	tw.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.20)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.26)

	await get_tree().create_timer(1.9).timeout
	if not is_instance_valid(panel):
		return

	var tw_salida := create_tween()
	tw_salida.tween_property(panel, "modulate:a", 0.0, 0.25)
	await tw_salida.finished
	if is_instance_valid(panel):
		panel.queue_free()
	if _toast_actual == panel:
		_toast_actual = null


# ═══════════════════════════════════════════════════════════════════════
# AUDIO
# ═══════════════════════════════════════════════════════════════════════

func _start_menu_music() -> void:
	if _audio_player_menu and _audio_player_menu.playing:
		return
	if not ResourceLoader.exists(MENU_MUSIC_PATH):
		return
	var stream = load(MENU_MUSIC_PATH)
	if not stream:
		return
	_audio_player_menu = AudioStreamPlayer.new()
	_audio_player_menu.stream = stream
	_audio_player_menu.volume_db = -6
	if AudioServer.get_bus_index(&"Musica") >= 0:
		_audio_player_menu.bus = &"Musica"
	add_child(_audio_player_menu)
	_audio_player_menu.play()
