class_name UIEditorMapas
extends CanvasLayer

## UIEditorMapas.gd — Rediseño Completo de Interfaz para el Editor de Mapas
## Nuestra Tierra 2.0 — Estética Dark Glassmorphism Profesional con Acentos Amarillo Dorado
## Optimizado para resolución nativa 2392 x 1080 (FHD+ Táctil Móvil, Tablets y PC)

const GeneradorModelosCiudad = preload("res://mundo/editor_mapas/GeneradorModelosCiudad.gd")
const CargadorBiblioteca = preload("res://mundo/editor_mapas/CargadorBiblioteca.gd")
const UIEditorHelpers = preload("res://mundo/editor_mapas/ui/UIEditorHelpers.gd")

# ── TOKENS DE COLOR Y DISEÑO (GLASSMORPHISM AUTOMOTRIZ) ──────────────
const COLOR_FONDO_PRINCIPAL := Color(0.090, 0.098, 0.114, 0.96) # #17191D
const COLOR_PANEL           := Color(0.133, 0.145, 0.169, 0.95) # #22252B
const COLOR_PANEL_SEC       := Color(0.161, 0.176, 0.204, 0.94) # #292D34
const COLOR_BORDE           := Color(0.224, 0.239, 0.271, 0.85) # #393D45
const COLOR_BORDE_ACTIVO    := Color(1.000, 0.773, 0.180, 0.98) # #FFC52E
const COLOR_AMARILLO_PRI    := Color(0.898, 0.698, 0.247, 1.00) # #E5B23F
const COLOR_AMARILLO_SEL    := Color(1.000, 0.773, 0.180, 1.00) # #FFC52E
const COLOR_TEXTO_PRI       := Color(0.953, 0.953, 0.953, 1.00) # #F3F3F3
const COLOR_TEXTO_SEC       := Color(0.647, 0.659, 0.686, 1.00) # #A5A8AF
const COLOR_VERDE_ACTIVO    := Color(0.180, 0.800, 0.440, 1.00) # #2ECC71
const COLOR_CRIMSON_SALIR   := Color(0.780, 0.280, 0.260, 0.95) # Technical Crimson

# ── JERARQUÍA TIPOGRÁFICA EQUILIBRADA (PUNTO MEDIO ÓPTIMO TÁCTIL / DESKTOP) ─────
const FONT_TITULO_PRINCIPAL := 36 # Título principal de tarjeta contextual (ej. "Elevar Terreno")
const FONT_TITULO_SUB       := 31 # Títulos de subsección y opciones de menú
const FONT_BOTON_ACCION     := 28 # Botón maestro "Aplicar", "Colocar", "Finalizar"
const FONT_BOTON_MEDIO      := 25 # Botones de categorías ("Terreno", "Vías", "Salir")
const FONT_READOUT_VALOR    := 25 # Lectura numérica de sliders ("25 m", "0.40")
const FONT_LABEL_SLIDER     := 25 # Etiquetas de parámetros ("Radio del pincel", "Fuerza")
const FONT_BOTON_GRID       := 21 # Etiquetas de botones 3x3 ("Elevar", "Bajar", "Aplanar")
const FONT_ESTADO_HUD       := 21 # Barra de estado inferior y FPS
const FONT_TEXTO_INFO       := 22 # Descripciones contextuales
const FONT_BADGE            := 18 # Píldoras de estado ("● Activo")

# Metadatos de categorías para la cabecera del panel vertical de herramientas
const INFO_CATEGORIAS_HERRAMIENTAS := {
	"terreno": {"nom": "Terreno", "ico": "cat_terreno"},
	"vias": {"nom": "Vías", "ico": "cat_vias"},
	"ciudad": {"nom": "Ciudad", "ico": "cat_ciudad"},
	"vegetacion": {"nom": "Naturaleza", "ico": "cat_vegetacion"},
	"muros": {"nom": "Muros", "ico": "cat_muros"},
	"parqueo": {"nom": "Parqueos", "ico": "cat_parqueo"},
	"concreto": {"nom": "Concreto", "ico": "cat_concreto"},
	"gasolinera": {"nom": "Gasolineras", "ico": "cat_gasolinera"},
	"agua": {"nom": "Agua", "ico": "cat_agua"},
	"trafico": {"nom": "Tráfico", "ico": "cat_trafico"},
	"spawn": {"nom": "Spawn", "ico": "cat_spawn"}
}

# Superficies y carriles para la creación de vías (selector lateral)
const SUPERFICIES_VIA_UI := [
	{"id": "sup_asfalto", "valor": 0, "nombre": "Asfalto", "ico": "sup_asfalto"},
	{"id": "sup_adoquin", "valor": 3, "nombre": "Adoquín", "ico": "via_adoquin"},
	{"id": "sup_arena", "valor": 6, "nombre": "Arena", "ico": "sup_arena"},
	{"id": "sup_cemento", "valor": 7, "nombre": "Cemento", "ico": "sup_cemento"},
	{"id": "sup_tierra", "valor": 8, "nombre": "Tierra", "ico": "sup_tierra"},
	{"id": "sup_cintas", "valor": 9, "nombre": "Cintas", "ico": "sup_cintas"}
]
const CARRILES_VIA_UI := [1, 2, 3, 4, 6, 8]
const MAPA_CARRILES_HERRAMIENTA := {1: "calle_1", 2: "calle_2", 3: "calle_3", 4: "avenida_4", 6: "autopista_6", 8: "doble_8"}
const MAPA_HERRAMIENTA_CARRILES := {"calle_1": 1, "calle_2": 2, "calle_3": 3, "avenida_4": 4, "autopista_6": 6, "doble_8": 8}


# ── SEÑALES PÚBLICAS REQUERIDAS POR EL EDITOR ───────────────────────
signal categoria_cambiada(categoria: String)
signal subherramienta_seleccionada(id_herramienta: String)
signal radio_pincel_cambiado(nuevo_radio: float)
signal fuerza_pincel_cambiada(nueva_fuerza: float)
signal perfil_pincel_cambiado(nuevo_perfil: int)
signal altura_objetivo_terreno_cambiada(nueva_altura: float)
signal material_pintura_cambiado(id_material: String)
signal suavizado_borde_cambiado(nuevo_suavizado: float)
signal demolicion_alternada(activa: bool)
signal rotar_objeto_solicitado()
signal snap_cuadricula_alternado(activo: bool)
signal terminar_tramo_via_solicitado()
signal rotonda_salidas_cambiada(salidas: int)
signal rotonda_config_cambiada(config: Dictionary)
signal rotonda_seleccionada_editar(nuevo_cfg: Dictionary)
signal rotonda_seleccionada_eliminar()
signal rotonda_seleccionada_cerrar()
signal cruce_proc_editar(nuevo_cfg: Dictionary)
signal cruce_proc_eliminar()
signal cruce_proc_cerrar()
signal seguir_carretera_desde_punto_solicitado()
signal confirmar_union_via_solicitado()
signal seleccionar_tramo_desde_punto_solicitado()
signal umbral_altura_puente_cambiado(nuevo_umbral: float)
signal conectar_vias_solicitado()
signal deshacer_punto_via_solicitado()
signal rehacer_solicitado()
signal nivelar_terreno_vias_solicitado()
signal quitar_reductor_solicitado()
signal alternar_modo_spawn_solicitado()
signal guardar_mapa_solicitado()
signal colab_online_solicitado()
signal generar_mapa_ia_solicitado(codigo: String, on_progreso: Callable, on_fin: Callable)
var _modal_ia_layer: CanvasLayer = null
signal cargar_mapa_solicitado()
signal iniciar_prueba_solicitado()
signal accion_colocar_solicitada()

# Señales de cruces procedurales
signal cruce_radio_cambiado(nuevo_radio: float)
signal cruce_rotacion_cambiada(angulo_grados: float)
signal cruce_rotar_rapido_solicitado(delta_grados: float)
signal cruce_tipo_via_cambiado(tipo: int)
signal cruce_ramal_seleccionado(indice: int)
signal cruce_num_brazos_cambiado(num_brazos: int)
signal cruce_aplanar_alternado(activo: bool)
signal cruce_eliminar_solicitado()
signal cruce_edicion_cerrada()

# Señales de puntos de rasante de carretera
signal punto_via_eliminado_solicitado()
signal hora_dia_cambiada(hora: int)
signal distancia_renderizado_cambiada(distancia: float)
signal modo_dispersion_vegetacion_alternado(activo: bool)
signal radio_dispersion_vegetacion_cambiado(radio: float)
signal densidad_dispersion_vegetacion_cambiada(densidad: int)
signal borrar_dispersion_vegetacion_solicitado()
signal zona_roja_arboleda_alternada(activo: bool)
signal pintar_zona_roja_arboleda_solicitado()
signal limpiar_zona_roja_arboleda_solicitado()
signal punto_via_tipo_cambiado(tipo: int)
signal punto_via_peralte_cambiado(grados: float)
signal punto_via_altura_cambiada(altura: float)
signal adaptar_terreno_tramo_solicitado()
signal punto_via_edicion_cerrada()

# Señales de equipamiento vial
signal equipamiento_tipo_cambiado(tipo: int)
signal equipamiento_lado_cambiado(lado: int)
signal equipamiento_ancho_cambiado(ancho: float)
signal equipamiento_tipo_acera_cambiado(tipo_acera: int)
signal equipamiento_modo_arboles_cambiado(modo: int)
signal equipamiento_arboles_seleccionados_cambiados(arboles: Array)
signal equipamiento_aplicar_solicitado()
signal equipamiento_limpiar_solicitado()
signal equipamiento_cancelar_solicitado()
signal preset_equipamiento_solicitado(id_preset: String)
signal auto_nivelar_vias_alternado(activo: bool)

# Señales del editor interactivo de aceras
signal acera_crear_solicitada()
signal acera_listo_solicitada()
signal acera_cancelar_solicitada()
signal acera_estilo_cambiado(idx: int)
signal acera_lado_cambiado(es_izquierda: bool)
signal acera_ancho_cambiado(ancho: float)
signal acera_altura_cambiado(altura: float)

# Señales de objetos
signal objeto_rotacion_delta(delta_grados: float)
signal objeto_rotacion_fijada(grados: float)
signal objeto_inclinacion_fijada(grados: float)
signal objeto_altura_delta(delta_y: float)
signal objeto_altura_reset()
signal objeto_eliminar_solicitado()
signal objeto_reemplazar_solicitado()
signal objeto_mover_alternado(activo: bool)
signal objeto_edicion_cerrada()
signal objeto_conectar_carretera_solicitado()
signal disenador_casa_solicitado(editar_seleccionada: bool)

# Señales de cámara
signal camara_pan_solicitado(direccion: Vector2)
signal camara_zoom_solicitado(factor: float)
signal camara_orbita_solicitada(grados: float)
signal camara_pitch_solicitada(grados: float)
signal camara_cenital_solicitada()
signal centrar_camara_seleccion_solicitado()
signal listo_seleccion_solicitado()
signal modo_camara_movil_cambiado(modo: String)

var _subherramienta_via_antes_demoler: String = "superficie_personalizada"

func _alternar_demoler_vias() -> void:
	if _subherramienta_activa == "demoler":
		var restaurar := _subherramienta_via_antes_demoler if (not _subherramienta_via_antes_demoler.is_empty() and _subherramienta_via_antes_demoler != "demoler") else "superficie_personalizada"
		_subherramienta_activa = restaurar
		subherramienta_seleccionada.emit(_subherramienta_activa)
		mostrar_notificacion("Modo Demoler desactivado.")
	else:
		if not _subherramienta_activa.is_empty() and _subherramienta_activa != "demoler":
			_subherramienta_via_antes_demoler = _subherramienta_activa
		_subherramienta_activa = "demoler"
		subherramienta_seleccionada.emit("demoler")
		mostrar_notificacion("Modo Demoler: toca Punto A y Punto B de la vía.")
	_actualizar_estilo_botones_herramientas()
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

# Señales de muros modulares
signal muro_tipo_cambiado(id_muro: String)
signal muro_escala_altura_cambiada(escala: float)
signal muro_finalizar_tramo_solicitado()
signal muro_deshacer_solicitado()
signal muro_borrar_solicitado()

# Señales de vías avanzadas (tramos, superficie, demarcación y señalización)
signal superficie_via_seleccionada(superficie: int)
signal tramo_cambiar_tipo_via_solicitado(nuevo_tipo: int)
signal tramo_estilo_cambiado(superficie: int, demarcacion: int)
signal tramo_limpiar_equipamiento_solicitado()
signal equipamiento_ojos_gato_solicitado(lado: int)
signal equipamiento_tipo_senal_cambiado(tipo_senal: int)
signal via_modo_recto_cambiado(recto: bool)
signal via_separador_cambiado(tipo_sep: int)
signal tramo_separador_cambiado(tipo_sep: int)
signal tramo_flechas_cambiado(tipo_flecha: int)
signal joystick_camara_movido(vector: Vector2)
signal reset_camara_solicitado()
signal rotacion_tactil_camara(delta: Vector2)
signal trafico_limpiar_nodo_solicitado()
signal trafico_restablecer_cruce_solicitado()
signal trafico_agregar_conexion_solicitado()
signal trafico_quitar_conexion_solicitado()

# Señales de estacionamientos procedurales
signal parqueo_tipo_cambiado(tipo: int)
signal parqueo_color_lineas_cambiado(color_idx: int)
signal parqueo_iluminacion_cambiada(activa: bool)
signal parqueo_arbolado_cambiado(activo: bool)
signal parqueo_finalizar_solicitado()
signal parqueo_editar_esquinas_solicitado()
signal parqueo_unir_carretera_solicitado()
signal parqueo_nivelar_solicitado()
signal parqueo_eliminar_solicitado()
signal parqueo_rotacion_cambiada(angulo: float)
signal parqueo_rotacion_delta_solicitada(delta: float)
signal parqueo_adaptar_terreno_cambiado(activo: bool)
signal concreto_acabado_cambiado(acabado: int)
signal concreto_altura_cambiada(altura: float)
signal concreto_bordillo_cambiado(activo: bool)
signal concreto_adaptar_terreno_cambiado(activo: bool)
signal concreto_agregar_punto_solicitado()
signal concreto_subdividir_solicitado()
signal concreto_eliminar_punto_solicitado()
signal concreto_finalizar_solicitado()
signal concreto_editar_puntos_solicitado()
signal concreto_nivelar_solicitado()
signal concreto_eliminar_solicitado()
signal concreto_rotacion_delta_solicitada(delta: float)
signal gasolinera_bahias_cambiado(cantidad: int)
signal gasolinera_surtidores_cambiado(cantidad: int)
signal gasolinera_tipo_techo_cambiado(tipo: int)
signal gasolinera_altura_techo_cambiada(altura: float)
signal gasolinera_colores_cambiados(primario: Color, secundario: Color, estructura: Color)
signal gasolinera_adaptar_terreno_cambiado(activo: bool)
signal gasolinera_agregar_punto_solicitado()
signal gasolinera_subdividir_solicitado()
signal gasolinera_eliminar_punto_solicitado()
signal gasolinera_finalizar_solicitado()
signal gasolinera_editar_puntos_solicitado()
signal gasolinera_nivelar_solicitado()
signal gasolinera_adaptar_base_a_terreno_solicitado()
signal gasolinera_eliminar_solicitado()
signal gasolinera_rotacion_delta_solicitada(delta: float)
signal gasolinera_tipo_letrero_cambiado(tipo: int)
signal gasolinera_letrero_rotacion_delta_solicitada(delta: float)
signal gasolinera_lado_conexion_cambiado(lado: int)
signal gasolinera_conectar_carretera_solicitado()
signal gasolinera_desconectar_carretera_solicitado()
signal editor_config_cambiada(config: Dictionary)
signal agua_rio_limpiar_solicitado()
signal agua_rio_finalizar_solicitado()
signal agua_nivel_delta_solicitado(delta: float)
signal agua_limpiar_todo_solicitado()
signal info_vista_cambiada(modo: int)
signal via_snap_angulo_cambiado(activo: bool)
signal via_elevacion_paso_solicitada(delta_m: float)
signal via_elevacion_reset_solicitada()
signal via_mejorar_alternado(activo: bool)
signal cruce_control_trafico_cambiado(modo: String)
signal cruce_mas_opcion_solicitada(id_opcion: String)
signal cruce_modo_edicion_cambiado(modo: String)
signal cruce_conector_preset_solicitado(preset: String)
signal cruce_prioridad_preset_solicitado(preset: String)
signal cruce_ramal_prioridad_ciclar_solicitado(indice_ramal: int)
signal cruce_acceso_directo_solicitado(modo: String)
signal abrir_mapa_lotes_solicitado()
signal agregar_lote_coord_solicitado(coord: Vector2i)
signal snap_via_ciudad_alternado(activo: bool)
signal pipeta_solicitada()
signal zona_tipo_cambiado(tipo: int)
signal zona_desarrollar_solicitado()
signal zona_limpiar_solicitado()
signal zona_auto_construir_cambiado(activo: bool)
signal variacion_garaje_cambiada(nuevo_id: String)
signal salir_editor_solicitado()

const VARIACIONES_GARAJE := [
	{"id": "garaje_camiones", "nom": "Clásico 1 Bahía"},
	{"id": "garaje_doble", "nom": "Doble Bahía XL"},
	{"id": "garaje_terminal", "nom": "Nave Pasante XL"},
	{"id": "garaje_moderno", "nom": "Centro Moderno"}
]
var _panel_variaciones_garaje: PanelContainer = null
var _lbl_var_garaje: Label = null
var _idx_var_garaje: int = 0
signal zona_radio_cambiado(radio: float)
signal zona_filas_cambiado(filas: int)
signal auto_casas_seccion_cambiada(seccion_id: String)
signal auto_casas_modo_cambiado(modo: String)
signal auto_casas_radio_cambiado(radio: float)
signal auto_casas_cantidad_cambiada(cantidad: int)
signal follaje_pintura_cambiado(id_follaje: String)
signal densidad_follaje_cambiada(densidad: float)
signal escala_follaje_cambiada(escala_pct: float)
signal borrar_follaje_alternado(borrar: bool)

# ── ESTADO INTERNO ──────────────────────────────────────────────────
var _tipo_senal_ui_actual: int = 0
var _info_vista_actual: int = 0
var _via_snap_angulo_ui: bool = true
var _ultimo_datos_cruce: Dictionary = {}
var _ultimo_ramales_cruce: Array = []
var _via_mejorar_ui: bool = false
var _snap_via_ciudad_ui: bool = true
var _zona_tipo_ui: int = 1
var _zona_auto_construir_ui: bool = true
var _zona_radio_ui: float = 5.5
var _zona_filas_ui: int = 1
var _auto_casas_seccion_ui: String = "01_Residencial"
var _auto_casas_modo_ui: String = "pincel"
var _auto_casas_radio_ui: float = 35.0
var _auto_casas_cantidad_ui: int = 8
var _sup_via_ui_actual: int = 0
var _dem_via_ui_actual: int = 0
var _tab_equip_tramo: String = "equipar"
var _fuente_ui: Font = null
var _fuente_moderniz: Font = null
var _categoria_activa: String = "terreno"
var _subherramienta_activa: String = "elevar"
var _rotonda_salidas_activa: int = 4
var _rotonda_carriles_activa: int = 2
var _rotonda_estilo_isla_activo: String = "cesped"
var _rotonda_isletas_activa: bool = true
var _rotonda_cebras_activa: bool = true
var _rotonda_rotacion_activa: float = 0.0
var _panel_editar_rotonda: PanelContainer = null
var _rotonda_edit_cfg: Dictionary = {}
var _rotonda_edit_salida_idx: int = 0
var _rotonda_edit_tab: String = "salidas"
var _panel_editar_cruce_proc: PanelContainer = null
var _cruce_proc_edit_cfg: Dictionary = {}
var _cruce_proc_edit_ramal_idx: int = 0
var _cruce_proc_edit_tab: String = "ramales"
var _seccion_vias_library: String = "vias"
var _btn_flotante_rotonda: Button = null
var _btn_flotante_conectar: Button = null
var _panel_mapa_lotes: Control = null
var _canvas_mapa_lotes: MapaLotesCanvas = null
var _lbl_conteo_lotes: Label = null
var _panel_zonas_inferior: PanelContainer = null
var _hbox_zonas_inferior: HBoxContainer = null
var _id_item_activo: String = "elevar"
var _perfil_pincel_activo: int = 0 # 0: Suave, 1: Medio, 2: Fuerte
var _filtro_categoria_material: String = "todos"
var _filtro_categoria_follaje: String = "todos"
var _follaje_pintura_activo: String = "follaje_cesped_fino"
var _densidad_follaje: float = 0.85
var _escala_follaje: float = 100.0
var _borrar_follaje_activo: bool = false
var _follaje_modo_previo: bool = false
var _tex_grabber_follaje: Texture2D = null
var _tex_glow_radial_follaje: Texture2D = null
var _follaje_scroll_x: int = 0
var _arboles_scroll_x: int = 0
var _arboles_modo_previo: bool = false
var _via_modo_previo: bool = false
var _elevacion_via_ui: float = 0.0
var _btn_burbuja_follaje: Button = null
var _popup_capas_terreno: PanelContainer = null
var _radio_pincel: float = 25.0
var _fuerza_pincel: float = 0.40
var _altura_objetivo_terreno: float = 12.0
var _opacidad_textura: float = 0.85
var _suavizado_borde_pintura: float = 0.30
var _material_pintura_activo: String = "cesped_verde"
var _radio_lago: float = 24.0
var _profundidad_lago: float = 3.5
var _ancho_rio: float = 8.0
var _densidad_dispersion: int = 12
var _radio_dispersion: float = 20.0

var _modo_demolicion_activo: bool = false
var _snap_grid_activo: bool = false
var _auto_nivelar_vias_activo: bool = true
var _via_modo_recto_ui: bool = false
var _via_separador_ui: int = 0
var _flecha_via_ui_actual: int = 0
var _umbral_puente_vias: float = 3.0
var _equip_tipo_ui_actual: int = 0
var _paso_equipamiento_actual: int = 0
var _equip_lado_ui_actual: int = 0
var _modo_cenital_activo: bool = false
var _modo_dispersion_activo: bool = false
var _modo_mover_objeto_ui: bool = false
var _hora_solar_idx: int = 1 # Mediodía
var _rotacion_objeto_actual: float = 0.0
var _altura_objeto_actual: float = 0.0

# Para carreteras y cruces
var _tipo_equip_ui_actual: int = 0
var _lado_equip_ui_actual: int = 0
var _ancho_equip_ui_actual: float = 1.8
var _tipo_acera_ui_actual: int = 0
var _modo_distribucion_arboles_ui: int = 0
var _arboles_seleccionados_ui: Array[String] = ["arbol_sabanero", "arbol_roble_3d"]
var _seccion_biblioteca_activa: String = "01_Residencial"
var _seccion_ciudad_library: String = "edificios"
var _ciudad_scroll_x: int = 0
var _subapartado_biblioteca_activa: String = "todos"
var _sub_servicios_ui: String = "publicos"
var _sub_trabajos_ui: String = "mensajero"

# Textura cacheada para sliders
var _textura_grabber: Texture2D = null

# ── REFERENCIAS DE NODOS DE INTERFAZ ────────────────────────────────
var _contenedor_raiz: Control

# Barra superior
var _hud_superior: PanelContainer
var _box_categorias_hud: VBoxContainer
var _panel_categorias_izq: PanelContainer
var _dict_botones_categoria: Dictionary = {}
var _btn_deshacer_hud: Button
var _btn_rehacer_hud: Button
var _btn_menu_sistema: Button
var _popup_menu_hud: PanelContainer = null
var _colab_activo: bool = false
var _colab_codigo: String = ""
var _colab_num_editores: int = 0

# Panel flotante de herramientas (Derecha Vertical)
var _panel_herramientas: PanelContainer
var _btn_colapsar_herramientas: Button
var _btn_colapsar_tools: Button
var _esta_colapsado_herramientas: bool = false
var _box_herramientas: VBoxContainer
var _grid_herramientas: VBoxContainer
var _dict_botones_herramientas: Dictionary = {}
var _lbl_tools_titulo: Label
var _ico_tools_header: TextureRect
var _scroll_herramientas: ScrollContainer
var _linea_tools_header: ColorRect

# Selector lateral de superficie y carriles para vías
var _panel_carriles_via: PanelContainer
var _box_carriles_via: VBoxContainer
var _btn_superficies_via: Dictionary = {}
var _btn_carriles_via: Dictionary = {}
var _superficie_via_sel: int = 0
var _carriles_via_sel: int = 2
var _panel_carriles_visible: bool = false

# Panel contextual de propiedades (Derecha)
var _panel_propiedades: PanelContainer
var _joystick_camara: JoystickCamaraGlass
var _btn_reset_camara: Button
var _zona_rotacion_camara: ZonaRotacionCamaraGlass
var _btn_colapsar_propiedades: Button
var _esta_colapsado_propiedades: bool = false
var _lbl_prop_titulo: Label
var _lbl_prop_badge: Label
var _ico_prop_header: TextureRect
var _scroll_prop_contenido: ScrollContainer
var _box_prop_contenido: VBoxContainer
var _panel_sliders: PanelContainer
var _box_sliders_contenido: VBoxContainer
var _btn_prop_aplicar: Button
var _btn_prop_restablecer: Button

# Referencias para sliders y lecturas dinámicas
var _dict_sliders: Dictionary = {}
var _dict_readouts: Dictionary = {}
var _dict_botones_perfil: Dictionary = {}
var _dict_botones_material: Dictionary = {}
var _preview_mat_tex: TextureRect = null
var _preview_mat_nombre: Label = null
var _preview_mat_tipo: Label = null
var _preview_mat_desc: Label = null
var _especie_vegetacion_activa: String = "arbol_sabanero"
var _subcat_arbol_activa: String = "todos"
var _preview_veg_tex: TextureRect = null
var _preview_veg_nombre: Label = null
var _preview_veg_desc: Label = null
var _dict_botones_especie: Dictionary = {}
var _zona_roja_arboleda_activa: bool = false
var _cantidad_zonas_rojas_arboleda: int = 0
var _btn_pintar_zona_roja: Button = null
var _btn_limpiar_zona_roja: Button = null
var _lbl_estado_zona_roja: Label = null
var _muro_activo: String = "muro_ladrillo"
var _muro_filtro_cat: String = "urbano"
var _muro_escala_altura: float = 1.0
var _preview_muro_tex: TextureRect = null
var _preview_muro_nombre: Label = null
var _preview_muro_desc: Label = null
var _dict_botones_muro: Dictionary = {}

# HUD Inferior
var _hud_inferior_izquierdo: HBoxContainer
var _panel_camara_movil: PanelContainer
var _botones_camara_movil: Dictionary = {}
var _modo_camara_movil: String = "seleccionar"
var _widget_brujula: Control
var _panel_telemetria: PanelContainer
var _lbl_fps: Label
var _lbl_mapa_res: Label
var _hud_barra_estado: PanelContainer
var _lbl_modo_estado: Label

# Popup de sistema y opciones
var _popup_sistema: PanelContainer
var _panel_toast_flotante: PanelContainer
var _toast_hud: Label

# Objeto compatibilidad: Botón colocar grande histórico
var _btn_colocar_grande: Button
var _btn_centrar_seleccion: Button = null
var _btn_listo_seleccion: Button = null
var _btn_flotante_finalizar_muro: Button = null
var _hbox_flotante_inferior: HBoxContainer = null

# ── INICIALIZACIÓN ──────────────────────────────────────────────────
func _ready() -> void:
	if ResourceLoader.exists("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf"):
		_fuente_ui = load("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf")
	elif ResourceLoader.exists("res://recursos/fonts/nexa/Nexa-Heavy.ttf"):
		_fuente_ui = load("res://recursos/fonts/nexa/Nexa-Heavy.ttf")
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_fuente_moderniz = load("res://recursos/fonts/Moderniz.otf")
	_construir_interfaz_completa()
	seleccionar_categoria("terreno")
	if get_viewport():
		get_viewport().size_changed.connect(_on_viewport_size_changed)

var _ultimo_yaw_brujula: float = -999.0

func _process(_delta: float) -> void:
	# Rotar aguja de la brújula solo cuando cambia la orientación de la cámara (0 redraws en reposo)
	var cam := get_viewport().get_camera_3d()
	if cam and is_instance_valid(cam) and _widget_brujula:
		var yaw := cam.global_rotation.y
		if absf(wrapf(yaw - _ultimo_yaw_brujula, -PI, PI)) > 0.005:
			_ultimo_yaw_brujula = yaw
			if _widget_brujula.has_method("set_rotacion_camara"):
				_widget_brujula.call("set_rotacion_camara", yaw)
			else:
				_widget_brujula.queue_redraw()

static var _cache_iconos_svg: Dictionary = {}

# ── HELPER DE CARGA DE ICONOS SVG ────────────────────────────────────
func _cargar_icono_svg(nombre: String) -> Texture2D:
	if _cache_iconos_svg.has(nombre):
		return _cache_iconos_svg[nombre] as Texture2D
	var resultado: Texture2D = null
	var ruta_png_sub := "res://recursos/iconos/editor_subtools/" + nombre + ".png"
	if ResourceLoader.exists(ruta_png_sub):
		resultado = load(ruta_png_sub) as Texture2D
	if resultado == null:
		var ruta_png_cat := "res://recursos/iconos/editor_categorias/" + nombre + ".png"
		if ResourceLoader.exists(ruta_png_cat):
			resultado = load(ruta_png_cat) as Texture2D
	var ruta := "res://recursos/iconos_editor/" + nombre + ".svg"
	if resultado == null and ResourceLoader.exists(ruta):
		resultado = load(ruta) as Texture2D
	if resultado == null and FileAccess.file_exists(ruta):
		var img := Image.new()
		if img.load_svg_from_file(ruta) == OK:
			resultado = ImageTexture.create_from_image(img)
	if resultado == null and FileAccess.file_exists(ruta):
		var svg_str := FileAccess.get_file_as_string(ruta)
		if not svg_str.is_empty():
			var img := Image.new()
			if img.load_svg_from_string(svg_str, 2.0) == OK:
				resultado = ImageTexture.create_from_image(img)
	_cache_iconos_svg[nombre] = resultado
	return resultado

# ── CONSTRUCCIÓN COMPLETA DE LA INTERFAZ ─────────────────────────────
func _construir_interfaz_completa() -> void:
	_contenedor_raiz = Control.new()
	_contenedor_raiz.name = "RootUI"
	_contenedor_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contenedor_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_contenedor_raiz)

	_construir_barra_superior_hud(_contenedor_raiz)
	_construir_panel_herramientas(_contenedor_raiz)
	_construir_panel_carriles_via(_contenedor_raiz)
	_construir_panel_propiedades(_contenedor_raiz)
	_construir_panel_sliders(_contenedor_raiz)
	_construir_dock_camara_movil(_contenedor_raiz)
	_construir_panel_zonas_inferior(_contenedor_raiz)
	_construir_boton_flotante_rotonda(_contenedor_raiz)
	_construir_boton_flotante_conectar(_contenedor_raiz)
	_construir_boton_centrar_seleccion(_contenedor_raiz)
	_construir_popup_sistema(_contenedor_raiz)
	_construir_panel_config_editor(_contenedor_raiz)
	_construir_toast_flotante(_contenedor_raiz)
	_construir_barra_atajos_pc(_contenedor_raiz)

var _barra_atajos_pc_editor: PanelContainer = null

func _construir_barra_atajos_pc(padre: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "BarraAtajosPCEditor"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.grow_horizontal = Control.GROW_DIRECTION_END
	panel.offset_left = 18.0
	panel.offset_top = 18.0
	panel.offset_bottom = 52.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.08, 0.84)
	style.border_color = Color(0.78, 0.81, 0.85, 0.22)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 4
	panel.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = "WASD Mover · Q/E Orbitar · Clic Der+WASD Vuelo · Clic Medio Pan · Rueda Zoom · Shift Rapido · Ctrl Lento · F Enfocar"
	var fuente := load("res://recursos/fonts/Moderniz.otf") as Font
	if fuente:
		lbl.add_theme_font_override("font", fuente)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95, 0.92))
	panel.add_child(lbl)

	padre.add_child(panel)
	_barra_atajos_pc_editor = panel

	var sm := get_node_or_null("/root/SettingsManager")
	var en_pc: bool = sm != null and bool(sm.get("modo_pc"))
	aplicar_modo_pc(en_pc)
	if sm and sm.has_signal("modo_pc_cambiado") and not sm.modo_pc_cambiado.is_connected(aplicar_modo_pc):
		sm.modo_pc_cambiado.connect(aplicar_modo_pc)

func aplicar_modo_pc(activo: bool) -> void:
	if is_instance_valid(_barra_atajos_pc_editor):
		_barra_atajos_pc_editor.visible = activo

	# En Modo PC ocultar y desactivar completamente los controles táctiles de cámara del editor
	for nodo in [_joystick_camara, _btn_reset_camara, _zona_rotacion_camara]:
		if is_instance_valid(nodo):
			nodo.visible = not activo
			nodo.process_mode = Node.PROCESS_MODE_DISABLED if activo else Node.PROCESS_MODE_INHERIT
			if nodo is Control:
				(nodo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE if activo else Control.MOUSE_FILTER_STOP
	if activo:
		joystick_camara_movido.emit(Vector2.ZERO)

func _construir_panel_zonas_inferior(padre: Control) -> void:
	_panel_zonas_inferior = PanelContainer.new()
	_panel_zonas_inferior.name = "PanelZonasLogisticaInferior"
	_panel_zonas_inferior.anchor_left = 0.5
	_panel_zonas_inferior.anchor_right = 0.5
	_panel_zonas_inferior.anchor_top = 1.0
	_panel_zonas_inferior.anchor_bottom = 1.0
	_panel_zonas_inferior.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel_zonas_inferior.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel_zonas_inferior.offset_top = -275.0
	_panel_zonas_inferior.offset_bottom = -18.0
	_panel_zonas_inferior.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_zonas_inferior.visible = false
	_estilar_panel_glass(_panel_zonas_inferior, Color(0.06, 0.07, 0.08, 0.92), COLOR_BORDE, 18.0, 14.0)
	padre.add_child(_panel_zonas_inferior)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel_zonas_inferior.add_child(vbox)

	# Cabecera compacta del dock horizontal
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var ico_h := TextureRect.new()
	ico_h.custom_minimum_size = Vector2(26, 26)
	ico_h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_h.texture = _cargar_icono_svg("cat_logistica")
	header.add_child(ico_h)

	var lbl_tit := Label.new()
	lbl_tit.text = "PUNTOS DE CARGA, DESCARGA Y LOGÍSTICA"
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.add_theme_font_size_override("font_size", 18)
	lbl_tit.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	elif _fuente_moderniz:
		lbl_tit.add_theme_font_override("font", _fuente_moderniz)
	header.add_child(lbl_tit)

	var btn_rot := Button.new()
	btn_rot.text = " Rotar"
	btn_rot.custom_minimum_size = Vector2(124, 38)
	btn_rot.add_theme_font_size_override("font_size", 16)
	var tex_rot := _cargar_icono_svg("act_rotar")
	if tex_rot:
		btn_rot.icon = tex_rot
		btn_rot.expand_icon = true
		btn_rot.add_theme_constant_override("icon_max_width", 20)
	if _fuente_ui:
		btn_rot.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_rot, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
	btn_rot.pressed.connect(func(): rotar_objeto_solicitado.emit())
	header.add_child(btn_rot)

	var btn_col := Button.new()
	btn_col.text = " Colocar"
	btn_col.custom_minimum_size = Vector2(138, 38)
	btn_col.add_theme_font_size_override("font_size", 16)
	var tex_col := _cargar_icono_svg("act_colocar")
	if tex_col:
		btn_col.icon = tex_col
		btn_col.expand_icon = true
		btn_col.add_theme_constant_override("icon_max_width", 20)
	if _fuente_ui:
		btn_col.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_col, Color(0.18, 0.14, 0.07, 0.94), COLOR_AMARILLO_SEL, 10.0)
	btn_col.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	btn_col.pressed.connect(func(): accion_colocar_solicitada.emit())
	header.add_child(btn_col)

	# Contenedor horizontal con scroll para tarjetas grandes
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1080, 186)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(scroll)

	_hbox_zonas_inferior = HBoxContainer.new()
	_hbox_zonas_inferior.alignment = BoxContainer.ALIGNMENT_CENTER
	_hbox_zonas_inferior.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hbox_zonas_inferior.add_theme_constant_override("separation", 16)
	scroll.add_child(_hbox_zonas_inferior)

func _actualizar_panel_zonas_inferior(_categoria: String, _subherramienta: String) -> void:
	if is_instance_valid(_panel_zonas_inferior):
		# Las zonas logísticas se muestran en el carrusel horizontal unificado de Ciudad; ocultar este panel evita superposición.
		_panel_zonas_inferior.visible = false
	return

	for child in _hbox_zonas_inferior.get_children():
		child.queue_free()

	CargadorBiblioteca.inicializar()
	var items := CargadorBiblioteca.obtener_items_filtrados("01_Edificaciones", "05_Zonas_Logistica", "todos")
	if items.is_empty():
		_panel_zonas_inferior.visible = false
		return

	var ids_items: Array[String] = []
	for it_chk in items:
		ids_items.append(str(it_chk.get("id", "")))
	if not (_id_item_activo in ids_items) and not ids_items.is_empty():
		_id_item_activo = ids_items[0]

	for it in items:
		var it_id: String = str(it.get("id", ""))
		var it_nom: String = str(it.get("nombre", it_id))
		var es_sel: bool = (_id_item_activo == it_id)

		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(340, 174)
		card_btn.text = ""
		_estilar_boton(
			card_btn,
			Color(0.18, 0.14, 0.07, 0.94) if es_sel else Color(0.09, 0.10, 0.12, 0.90),
			COLOR_AMARILLO_SEL if es_sel else COLOR_BORDE,
			14.0
		)
		var v_card := VBoxContainer.new()
		v_card.set_anchors_preset(Control.PRESET_FULL_RECT)
		v_card.offset_left = 14.0
		v_card.offset_right = -14.0
		v_card.offset_top = 12.0
		v_card.offset_bottom = -12.0
		v_card.alignment = BoxContainer.ALIGNMENT_CENTER
		v_card.add_theme_constant_override("separation", 10)
		v_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(v_card)

		var lbl_n := Label.new()
		lbl_n.text = it_nom
		lbl_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_n.add_theme_font_size_override("font_size", 24)
		lbl_n.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_sel else COLOR_TEXTO_PRI)
		if _fuente_ui:
			lbl_n.add_theme_font_override("font", _fuente_ui)
		elif _fuente_moderniz:
			lbl_n.add_theme_font_override("font", _fuente_moderniz)
		v_card.add_child(lbl_n)

		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(96, 96)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_estilar_panel_glass(badge, Color(0.06, 0.07, 0.08, 0.90), COLOR_AMARILLO_SEL if es_sel else COLOR_BORDE, 14.0, 10.0)
		v_card.add_child(badge)

		var tex_ico := TextureRect.new()
		tex_ico.custom_minimum_size = Vector2(68, 68)
		tex_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var svg_tex := _cargar_icono_svg(it_id)
		if svg_tex:
			tex_ico.texture = svg_tex
		badge.add_child(tex_ico)

		card_btn.pressed.connect(func():
			_id_item_activo = it_id
			_subherramienta_activa = it_id
			subherramienta_seleccionada.emit(it_id)
			_actualizar_panel_contextual("ciudad", it_id)
		)
		_hbox_zonas_inferior.add_child(card_btn)

	if not _panel_zonas_inferior.visible:
		_panel_zonas_inferior.visible = true
		_panel_zonas_inferior.modulate.a = 0.0
		_panel_zonas_inferior.scale = Vector2(0.94, 0.94)
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_zonas_inferior, "modulate:a", 1.0, 0.25)
		tw.parallel().tween_property(_panel_zonas_inferior, "scale", Vector2.ONE, 0.25)

func _asegurar_hbox_flotante_inferior(padre: Control) -> void:
	if is_instance_valid(_hbox_flotante_inferior):
		return
	_hbox_flotante_inferior = HBoxContainer.new()
	_hbox_flotante_inferior.name = "HBoxFlotanteInferior"
	_hbox_flotante_inferior.anchor_left = 0.5
	_hbox_flotante_inferior.anchor_right = 0.5
	_hbox_flotante_inferior.anchor_top = 1.0
	_hbox_flotante_inferior.anchor_bottom = 1.0
	_hbox_flotante_inferior.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hbox_flotante_inferior.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hbox_flotante_inferior.offset_top = -194.0
	_hbox_flotante_inferior.offset_bottom = -126.0
	_hbox_flotante_inferior.alignment = BoxContainer.ALIGNMENT_CENTER
	_hbox_flotante_inferior.add_theme_constant_override("separation", 14)
	_hbox_flotante_inferior.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hbox_flotante_inferior.visible = false
	padre.add_child(_hbox_flotante_inferior)

func _construir_boton_centrar_seleccion(padre: Control) -> void:
	_btn_centrar_seleccion = Button.new()
	_btn_centrar_seleccion.name = "BtnCentrarSeleccion"
	_btn_centrar_seleccion.text = "Centrar Camara"
	_btn_centrar_seleccion.anchor_left = 0.5
	_btn_centrar_seleccion.anchor_right = 0.5
	_btn_centrar_seleccion.anchor_top = 0.0
	_btn_centrar_seleccion.anchor_bottom = 0.0
	_btn_centrar_seleccion.offset_left = -212.0
	_btn_centrar_seleccion.offset_top = 98.0
	_btn_centrar_seleccion.offset_right = 16.0
	_btn_centrar_seleccion.offset_bottom = 160.0
	_btn_centrar_seleccion.custom_minimum_size = Vector2(228, 62)
	_btn_centrar_seleccion.add_theme_font_size_override("font_size", 20)
	if _fuente_ui:
		_btn_centrar_seleccion.add_theme_font_override("font", _fuente_ui)
	elif _fuente_moderniz:
		_btn_centrar_seleccion.add_theme_font_override("font", _fuente_moderniz)
	_estilar_boton(_btn_centrar_seleccion, COLOR_PANEL, COLOR_AMARILLO_SEL, 12.0)
	_btn_centrar_seleccion.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	_btn_centrar_seleccion.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
	var ico_c := _cargar_icono_svg("act_centrar_camara")
	if ico_c:
		_btn_centrar_seleccion.icon = ico_c
		_btn_centrar_seleccion.expand_icon = true
		_btn_centrar_seleccion.add_theme_constant_override("icon_max_width", 26)
	_btn_centrar_seleccion.pressed.connect(func():
		centrar_camara_seleccion_solicitado.emit()
	)
	_btn_centrar_seleccion.visible = false
	padre.add_child(_btn_centrar_seleccion)

	_btn_listo_seleccion = Button.new()
	_btn_listo_seleccion.name = "BtnListoSeleccion"
	_btn_listo_seleccion.text = "✓ Listo"
	_btn_listo_seleccion.anchor_left = 0.5
	_btn_listo_seleccion.anchor_right = 0.5
	_btn_listo_seleccion.anchor_top = 0.0
	_btn_listo_seleccion.anchor_bottom = 0.0
	_btn_listo_seleccion.offset_left = 28.0
	_btn_listo_seleccion.offset_top = 98.0
	_btn_listo_seleccion.offset_right = 208.0
	_btn_listo_seleccion.offset_bottom = 160.0
	_btn_listo_seleccion.custom_minimum_size = Vector2(180, 62)
	_btn_listo_seleccion.add_theme_font_size_override("font_size", 22)
	if _fuente_ui:
		_btn_listo_seleccion.add_theme_font_override("font", _fuente_ui)
	elif _fuente_moderniz:
		_btn_listo_seleccion.add_theme_font_override("font", _fuente_moderniz)
	_estilar_boton(_btn_listo_seleccion, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	_btn_listo_seleccion.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	_btn_listo_seleccion.pressed.connect(func():
		listo_seleccion_solicitado.emit()
	)
	_btn_listo_seleccion.visible = false
	padre.add_child(_btn_listo_seleccion)

	_asegurar_hbox_flotante_inferior(padre)

	_btn_flotante_finalizar_muro = Button.new()
	_btn_flotante_finalizar_muro.name = "BtnFlotanteFinalizarMuro"
	_btn_flotante_finalizar_muro.text = "✓ FINALIZAR"
	_btn_flotante_finalizar_muro.custom_minimum_size = Vector2(210, 66)
	_btn_flotante_finalizar_muro.add_theme_font_size_override("font_size", 21)
	if _fuente_moderniz:
		_btn_flotante_finalizar_muro.add_theme_font_override("font", _fuente_moderniz)
	elif _fuente_ui:
		_btn_flotante_finalizar_muro.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(_btn_flotante_finalizar_muro, COLOR_PANEL, COLOR_AMARILLO_SEL, 14.0)
	_btn_flotante_finalizar_muro.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	_btn_flotante_finalizar_muro.pressed.connect(func():
		muro_finalizar_tramo_solicitado.emit()
	)
	_btn_flotante_finalizar_muro.visible = false
	_hbox_flotante_inferior.add_child(_btn_flotante_finalizar_muro)

func mostrar_boton_centrar_seleccion(activo: bool) -> void:
	if is_instance_valid(_btn_centrar_seleccion):
		_btn_centrar_seleccion.visible = activo
	if is_instance_valid(_btn_listo_seleccion):
		_btn_listo_seleccion.visible = activo

func _construir_boton_flotante_rotonda(padre: Control) -> void:
	_asegurar_hbox_flotante_inferior(padre)
	_btn_flotante_rotonda = Button.new()
	_btn_flotante_rotonda.name = "BtnFlotanteColocarRotonda"
	_btn_flotante_rotonda.text = "＋ ROTONDA"
	_btn_flotante_rotonda.custom_minimum_size = Vector2(220, 66)
	_btn_flotante_rotonda.add_theme_font_size_override("font_size", 21)
	if _fuente_moderniz:
		_btn_flotante_rotonda.add_theme_font_override("font", _fuente_moderniz)
	elif _fuente_ui:
		_btn_flotante_rotonda.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(_btn_flotante_rotonda, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 14.0)
	_btn_flotante_rotonda.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	var ico_rot := _cargar_icono_svg("via_rotonda")
	if ico_rot:
		_btn_flotante_rotonda.icon = ico_rot
		_btn_flotante_rotonda.expand_icon = true
		_btn_flotante_rotonda.add_theme_constant_override("icon_max_width", 26)
	_btn_flotante_rotonda.pressed.connect(func():
		if _btn_flotante_rotonda.is_inside_tree():
			var tw := _btn_flotante_rotonda.create_tween()
			if tw:
				tw.tween_property(_btn_flotante_rotonda, "scale", Vector2(0.95, 0.95), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(_btn_flotante_rotonda, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		accion_colocar_solicitada.emit()
	)
	_btn_flotante_rotonda.visible = false
	_hbox_flotante_inferior.add_child(_btn_flotante_rotonda)
	_hbox_flotante_inferior.move_child(_btn_flotante_rotonda, 0)

func _construir_boton_flotante_conectar(_padre: Control) -> void:
	_btn_flotante_conectar = Button.new()
	_btn_flotante_conectar.name = "BtnFlotanteConectarVia"
	_btn_flotante_conectar.text = "☍ Conectar"
	_btn_flotante_conectar.custom_minimum_size = Vector2(210, 64)
	_btn_flotante_conectar.add_theme_font_size_override("font_size", 22)
	if _fuente_moderniz:
		_btn_flotante_conectar.add_theme_font_override("font", _fuente_moderniz)
	elif _fuente_ui:
		_btn_flotante_conectar.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(_btn_flotante_conectar, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	_btn_flotante_conectar.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	_btn_flotante_conectar.pressed.connect(func():
		confirmar_union_via_solicitado.emit()
	)
	_btn_flotante_conectar.visible = false
	_hbox_flotante_inferior.add_child(_btn_flotante_conectar)
	_hbox_flotante_inferior.move_child(_btn_flotante_conectar, 0)

func mostrar_boton_conectar_via(visible_flag: bool) -> void:
	if not is_instance_valid(_btn_flotante_conectar):
		return
	if visible_flag and is_instance_valid(_hbox_flotante_inferior):
		_hbox_flotante_inferior.visible = true
	if _btn_flotante_conectar.visible == visible_flag:
		return
	_btn_flotante_conectar.visible = visible_flag
	if visible_flag and _btn_flotante_conectar.is_inside_tree():
		_btn_flotante_conectar.pivot_offset = _btn_flotante_conectar.size * 0.5
		_btn_flotante_conectar.scale = Vector2(0.92, 0.92)
		_btn_flotante_conectar.modulate.a = 0.0
		var tw := _btn_flotante_conectar.create_tween().set_parallel(true)
		tw.tween_property(_btn_flotante_conectar, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_btn_flotante_conectar, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ── 1. BARRA SUPERIOR DE NAVEGACIÓN (ZONA A) ─────────────────────────
func _construir_barra_superior_hud(padre: Control) -> void:
	_hud_superior = PanelContainer.new()
	_hud_superior.name = "HUDSuperior"
	_hud_superior.anchor_left = 1.0
	_hud_superior.anchor_right = 1.0
	_hud_superior.anchor_top = 0.0
	_hud_superior.anchor_bottom = 0.0
	_hud_superior.offset_left = -760.0
	_hud_superior.offset_right = -20.0
	_hud_superior.offset_top = 12.0
	_hud_superior.offset_bottom = 86.0
	_hud_superior.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_hud_superior, COLOR_PANEL, COLOR_BORDE, 16.0, 8.0)
	padre.add_child(_hud_superior)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	_hud_superior.add_child(hbox)

	# Barra lateral izquierda de categorías principales (1 sola columna vertical, botones cuadrados grandes sin texto)
	_panel_categorias_izq = PanelContainer.new()
	_panel_categorias_izq.name = "BarraCategoriasIzquierda"
	_panel_categorias_izq.anchor_left = 0.0
	_panel_categorias_izq.anchor_right = 0.0
	_panel_categorias_izq.anchor_top = 0.0
	_panel_categorias_izq.anchor_bottom = 1.0
	_panel_categorias_izq.offset_left = 16.0
	_panel_categorias_izq.offset_top = 96.0
	_panel_categorias_izq.offset_right = 144.0
	_panel_categorias_izq.offset_bottom = -142.0
	_panel_categorias_izq.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_categorias_izq, Color(0.06, 0.07, 0.08, 0.92), Color(0.78, 0.81, 0.85, 0.24), 18.0, 10.0)
	padre.add_child(_panel_categorias_izq)

	var scroll_cat := ScrollContainer.new()
	scroll_cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_cat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_cat.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_cat.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_cat.follow_focus = false
	_panel_categorias_izq.add_child(scroll_cat)

	_box_categorias_hud = VBoxContainer.new()
	_box_categorias_hud.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box_categorias_hud.add_theme_constant_override("separation", 10)
	scroll_cat.add_child(_box_categorias_hud)

	var cats = [
		{"id": "terreno", "nombre": "Terreno", "ico": "cat_terreno"},
		{"id": "vias", "nombre": "Vías", "ico": "cat_vias"},
		{"id": "ciudad", "nombre": "Ciudad", "ico": "cat_ciudad"},
		{"id": "vegetacion", "nombre": "Naturaleza", "ico": "cat_vegetacion"},
		{"id": "muros", "nombre": "Muros", "ico": "cat_muros"},
		{"id": "parqueo", "nombre": "Parqueos", "ico": "cat_parqueo"},
		{"id": "concreto", "nombre": "Concreto", "ico": "cat_concreto"},
		{"id": "gasolinera", "nombre": "Gasolineras", "ico": "cat_gasolinera"},
		{"id": "agua", "nombre": "Agua", "ico": "cat_agua"},
		{"id": "trafico", "nombre": "Tráfico", "ico": "cat_trafico"},
		{"id": "spawn", "nombre": "Spawn", "ico": "cat_spawn"},
		{"id": "ia", "nombre": "Generador IA (.ntdsl)", "ico": "cat_ia"}
	]

	for c in cats:
		var btn := Button.new()
		btn.text = ""
		btn.tooltip_text = c["nombre"]
		btn.custom_minimum_size = Vector2(104, 104)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		_estilar_boton_categoria_cuadrado(btn, false)

		var tex_ico: Texture2D = null
		var ruta_png := "res://recursos/iconos/editor_categorias/%s.png" % c["ico"]
		if ResourceLoader.exists(ruta_png):
			tex_ico = load(ruta_png)
		else:
			tex_ico = _cargar_icono_svg(c["ico"])
		if tex_ico:
			var tr := TextureRect.new()
			tr.texture = tex_ico
			tr.set_anchors_preset(Control.PRESET_CENTER)
			tr.custom_minimum_size = Vector2(78, 78)
			tr.offset_left = -39.0
			tr.offset_top = -39.0
			tr.offset_right = 39.0
			tr.offset_bottom = 39.0
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tr)
		elif str(c["id"]) == "ia":
			var lbl_ia := Label.new()
			lbl_ia.text = "IA"
			lbl_ia.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lbl_ia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_ia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_ia.add_theme_font_size_override("font_size", 36)
			if _fuente_moderniz:
				lbl_ia.add_theme_font_override("font", _fuente_moderniz)
			lbl_ia.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.96))
			lbl_ia.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(lbl_ia)

		var cat_id: String = c["id"]
		var drag_cat := {"ini": Vector2.ZERO, "scroll_ini": 0}
		btn.button_down.connect(func():
			drag_cat["ini"] = get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			drag_cat["scroll_ini"] = scroll_cat.scroll_vertical
		)
		btn.pressed.connect(func():
			var pos_fin := get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			var d_px: float = pos_fin.distance_to(drag_cat["ini"])
			var d_sc: int = absi(scroll_cat.scroll_vertical - int(drag_cat["scroll_ini"]))
			if d_px < 24.0 and d_sc < 16:
				if cat_id == "ia":
					_abrir_modal_generador_ia()
				else:
					seleccionar_categoria(cat_id)
		)
		_box_categorias_hud.add_child(btn)
		_dict_botones_categoria[cat_id] = btn

	# Acciones rápidas a la derecha
	var box_derecha := HBoxContainer.new()
	box_derecha.alignment = BoxContainer.ALIGNMENT_CENTER
	box_derecha.add_theme_constant_override("separation", 6)
	hbox.add_child(box_derecha)

	# Botón Mapa (Carreteras y Lotes)
	var btn_mapa_hud := Button.new()
	btn_mapa_hud.name = "BtnMapaHUD"
	btn_mapa_hud.text = "🗺 Mapa"
	btn_mapa_hud.tooltip_text = "Ver mapa de carreteras y añadir lotes"
	btn_mapa_hud.custom_minimum_size = Vector2(98, 50)
	btn_mapa_hud.add_theme_font_size_override("font_size", 18)
	if _fuente_moderniz:
		btn_mapa_hud.add_theme_font_override("font", _fuente_moderniz)
	elif _fuente_ui:
		btn_mapa_hud.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_mapa_hud, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 12.0)
	btn_mapa_hud.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	btn_mapa_hud.pressed.connect(func(): abrir_mapa_lotes_solicitado.emit())
	box_derecha.add_child(btn_mapa_hud)

	# Deshacer (↶)
	_btn_deshacer_hud = Button.new()
	_btn_deshacer_hud.tooltip_text = "Deshacer última acción"
	_btn_deshacer_hud.custom_minimum_size = Vector2(46, 50)
	_estilar_boton(_btn_deshacer_hud, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	var ico_des := _cargar_icono_svg("act_deshacer")
	if ico_des:
		_btn_deshacer_hud.icon = ico_des
		_btn_deshacer_hud.expand_icon = true
		_btn_deshacer_hud.add_theme_constant_override("icon_max_width", 24)
	else:
		_btn_deshacer_hud.text = "↶"
		_btn_deshacer_hud.add_theme_font_size_override("font_size", 22)
	_btn_deshacer_hud.pressed.connect(func(): deshacer_punto_via_solicitado.emit())
	box_derecha.add_child(_btn_deshacer_hud)

	# Rehacer (↷)
	_btn_rehacer_hud = Button.new()
	_btn_rehacer_hud.tooltip_text = "Rehacer acción"
	_btn_rehacer_hud.custom_minimum_size = Vector2(46, 50)
	_estilar_boton(_btn_rehacer_hud, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	var ico_reh := _cargar_icono_svg("act_rehacer")
	if ico_reh:
		_btn_rehacer_hud.icon = ico_reh
		_btn_rehacer_hud.expand_icon = true
		_btn_rehacer_hud.add_theme_constant_override("icon_max_width", 24)
	else:
		_btn_rehacer_hud.text = "↷"
		_btn_rehacer_hud.add_theme_font_size_override("font_size", 22)
	_btn_rehacer_hud.pressed.connect(func(): rehacer_solicitado.emit())
	box_derecha.add_child(_btn_rehacer_hud)

	# Chat Global y Privado (solo ícono, sin texto)
	var btn_chat_hud := Button.new()
	btn_chat_hud.name = "BtnChatHUD"
	btn_chat_hud.text = ""
	btn_chat_hud.tooltip_text = "Chat Global y Privado"
	btn_chat_hud.custom_minimum_size = Vector2(50, 50)
	_estilar_boton(btn_chat_hud, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 12.0)
	btn_chat_hud.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
	var ms_ed := get_node_or_null("/root/MenuSystem")
	if ms_ed and ms_ed.has_method("crear_icono_chat"):
		btn_chat_hud.icon = ms_ed.crear_icono_chat(26)
		btn_chat_hud.expand_icon = true
		btn_chat_hud.add_theme_constant_override("icon_max_width", 26)
	btn_chat_hud.pressed.connect(func():
		var ms := get_node_or_null("/root/MenuSystem")
		if ms and ms.has_method("abrir_chat"):
			ms.abrir_chat()
	)
	box_derecha.add_child(btn_chat_hud)

	# Guardar Mapa directo (siempre visible en barra superior)
	var btn_guardar_hud := Button.new()
	btn_guardar_hud.name = "BtnGuardarMapaHUD"
	btn_guardar_hud.text = " Guardar"
	btn_guardar_hud.tooltip_text = "Guardar mapa actual"
	btn_guardar_hud.custom_minimum_size = Vector2(110, 50)
	btn_guardar_hud.add_theme_font_size_override("font_size", 16)
	if _fuente_ui:
		btn_guardar_hud.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_guardar_hud, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 12.0)
	btn_guardar_hud.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	btn_guardar_hud.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
	var ico_g := _cargar_icono_svg("act_guardar")
	if ico_g:
		btn_guardar_hud.icon = ico_g
		btn_guardar_hud.expand_icon = true
		btn_guardar_hud.add_theme_constant_override("icon_max_width", 22)
	btn_guardar_hud.pressed.connect(func(): guardar_mapa_solicitado.emit())
	box_derecha.add_child(btn_guardar_hud)
	set_meta("_btn_guardar_hud", btn_guardar_hud)

	# Probar Mapa en Vivo directo (siempre visible sin abrir menús)
	var btn_probar_hud := Button.new()
	btn_probar_hud.name = "BtnProbarMapaHUD"
	btn_probar_hud.text = "▶ Probar"
	btn_probar_hud.tooltip_text = "Iniciar prueba del mapa en vivo con tráfico IA"
	btn_probar_hud.custom_minimum_size = Vector2(112, 50)
	btn_probar_hud.add_theme_font_size_override("font_size", 17)
	if _fuente_ui:
		btn_probar_hud.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_probar_hud, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	btn_probar_hud.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	btn_probar_hud.pressed.connect(func(): iniciar_prueba_solicitado.emit())
	box_derecha.add_child(btn_probar_hud)

	# Botón Menú Principal (3 líneas) con Colaboración, Configuración y Salir
	var btn_menu_hud := Button.new()
	btn_menu_hud.name = "BtnMenuPrincipalHUD"
	btn_menu_hud.text = ""
	btn_menu_hud.tooltip_text = "Menú: Colaboración, Configuración y Salir"
	btn_menu_hud.custom_minimum_size = Vector2(86, 72)
	btn_menu_hud.icon = _cargar_icono_svg("hud_menu_tres_lineas")
	btn_menu_hud.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_menu_hud.expand_icon = true
	btn_menu_hud.add_theme_constant_override("icon_max_width", 48)
	_estilar_boton(btn_menu_hud, COLOR_PANEL_SEC, Color(0.88, 0.68, 0.28, 0.55), 14.0)
	btn_menu_hud.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
	btn_menu_hud.add_theme_color_override("icon_hover_color", Color.WHITE)
	btn_menu_hud.add_theme_color_override("icon_pressed_color", COLOR_AMARILLO_SEL)
	btn_menu_hud.pressed.connect(func():
		if is_instance_valid(_popup_menu_hud):
			_popup_menu_hud.queue_free()
			_popup_menu_hud = null
			return
		var pop_m := PanelContainer.new()
		pop_m.name = "PopupMenuPrincipalHUD"
		pop_m.anchor_left = 1.0
		pop_m.anchor_right = 1.0
		pop_m.anchor_top = 0.0
		pop_m.anchor_bottom = 0.0
		pop_m.offset_left = -416.0
		pop_m.offset_right = -20.0
		pop_m.offset_top = 100.0
		pop_m.offset_bottom = 436.0
		pop_m.mouse_filter = Control.MOUSE_FILTER_STOP
		_estilar_panel_glass(pop_m, Color(0.06, 0.07, 0.08, 0.96), Color(0.78, 0.81, 0.85, 0.28), 18.0, 16.0)

		var vb_m := VBoxContainer.new()
		vb_m.add_theme_constant_override("separation", 12)
		pop_m.add_child(vb_m)

		# Encabezado visual del menú
		var hdr_m := HBoxContainer.new()
		hdr_m.add_theme_constant_override("separation", 8)
		var dot_m := Panel.new()
		dot_m.custom_minimum_size = Vector2(10, 10)
		dot_m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var sb_dot_m := StyleBoxFlat.new()
		sb_dot_m.bg_color = COLOR_VERDE_ACTIVO if _colab_activo else COLOR_AMARILLO_SEL
		sb_dot_m.set_corner_radius_all(5)
		dot_m.add_theme_stylebox_override("panel", sb_dot_m)
		hdr_m.add_child(dot_m)

		var lbl_hdr_m := Label.new()
		lbl_hdr_m.text = "MODO CREADOR · MENÚ"
		lbl_hdr_m.add_theme_font_size_override("font_size", 14)
		lbl_hdr_m.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lbl_hdr_m.add_theme_font_override("font", _fuente_ui)
		hdr_m.add_child(lbl_hdr_m)
		vb_m.add_child(hdr_m)

		var sep_m := HSeparator.new()
		var sb_sep_m := StyleBoxLine.new()
		sb_sep_m.color = Color(0.78, 0.81, 0.85, 0.18)
		sb_sep_m.thickness = 1
		sep_m.add_theme_stylebox_override("separator", sb_sep_m)
		vb_m.add_child(sep_m)

		var _construir_tarjeta_menu := func(titulo: String, subtitulo: String, icono_nombre: String, acento: Color, es_peligro: bool, al_pulsar: Callable) -> Button:
			var b := Button.new()
			b.custom_minimum_size = Vector2(364, 84)
			b.text = ""
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var bg_n := Color(0.18, 0.08, 0.08, 0.90) if es_peligro else Color(0.09, 0.10, 0.12, 0.92)
			var brd_n := Color(acento.r, acento.g, acento.b, 0.55 if es_peligro else 0.34)
			_estilar_boton(b, bg_n, brd_n, 14.0, 2 if es_peligro else 1)

			var mg := MarginContainer.new()
			mg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mg.add_theme_constant_override("margin_left", 14)
			mg.add_theme_constant_override("margin_right", 16)
			mg.add_theme_constant_override("margin_top", 10)
			mg.add_theme_constant_override("margin_bottom", 10)
			b.add_child(mg)

			var hb := HBoxContainer.new()
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_theme_constant_override("separation", 14)
			mg.add_child(hb)

			# Badge visual de ícono
			var badge := PanelContainer.new()
			badge.custom_minimum_size = Vector2(54, 54)
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb_bg := StyleBoxFlat.new()
			sb_bg.bg_color = Color(acento.r, acento.g, acento.b, 0.18)
			sb_bg.border_color = Color(acento.r, acento.g, acento.b, 0.55)
			sb_bg.set_border_width_all(1)
			sb_bg.set_corner_radius_all(12)
			badge.add_theme_stylebox_override("panel", sb_bg)
			var ic := TextureRect.new()
			ic.texture = _cargar_icono_svg(icono_nombre)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(30, 30)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.modulate = acento.lightened(0.18)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(ic)
			hb.add_child(badge)

			# Textos (Título + Subtítulo)
			var tv := VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tv.add_theme_constant_override("separation", 3)
			tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lt := Label.new()
			lt.text = titulo
			lt.add_theme_font_size_override("font_size", 21)
			lt.add_theme_color_override("font_color", COLOR_TEXTO_PRI if not es_peligro else Color(1.0, 0.88, 0.88))
			if _fuente_ui:
				lt.add_theme_font_override("font", _fuente_ui)
			lt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tv.add_child(lt)
			var ls := Label.new()
			ls.text = subtitulo
			ls.add_theme_font_size_override("font_size", 13)
			ls.add_theme_color_override("font_color", acento.lightened(0.15) if (icono_nombre == "via_conectar" and _colab_activo) else Color(0.66, 0.70, 0.76, 0.92))
			ls.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tv.add_child(ls)
			b.set_meta("_lbl_sub", ls)
			hb.add_child(tv)

			# Chevron
			var chev := Label.new()
			chev.text = "›"
			chev.add_theme_font_size_override("font_size", 28)
			chev.add_theme_color_override("font_color", Color(acento.r, acento.g, acento.b, 0.78))
			chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(chev)

			b.pressed.connect(func():
				if is_instance_valid(_popup_menu_hud):
					_popup_menu_hud.queue_free()
					_popup_menu_hud = null
				al_pulsar.call()
			)
			return b

		var sub_colab := ("● Sala %s · %d editores en vivo" % [_colab_codigo, _colab_num_editores]) if _colab_activo else "Crea o únete a un mapa en equipo"
		var btn_colab_m: Button = _construir_tarjeta_menu.call(
			"COLABORACIÓN",
			sub_colab,
			"via_conectar",
			COLOR_VERDE_ACTIVO,
			false,
			func(): colab_online_solicitado.emit()
		)
		btn_colab_m.tooltip_text = sub_colab
		vb_m.add_child(btn_colab_m)
		set_meta("_btn_colab_hud", btn_colab_m)

		var btn_cfg_m: Button = _construir_tarjeta_menu.call(
			"CONFIGURACIÓN",
			"Gráficos, cámara, controles y red",
			"act_opciones",
			COLOR_AMARILLO_SEL,
			false,
			func(): _alternar_panel_config_editor()
		)
		vb_m.add_child(btn_cfg_m)

		var btn_sal_m: Button = _construir_tarjeta_menu.call(
			"SALIR DEL EDITOR",
			"Volver al menú principal",
			"act_salir",
			COLOR_CRIMSON_SALIR,
			true,
			func(): salir_editor_solicitado.emit()
		)
		vb_m.add_child(btn_sal_m)

		padre.add_child(pop_m)
		_popup_menu_hud = pop_m
		pop_m.pivot_offset = Vector2(396.0, 0.0)
		pop_m.scale = Vector2(0.92, 0.92)
		pop_m.modulate.a = 0.0
		var tw_m := create_tween().set_parallel(true)
		tw_m.tween_property(pop_m, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_m.tween_property(pop_m, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	box_derecha.add_child(btn_menu_hud)
	call_deferred("_ajustar_barra_superior_hud")

# ── 2. PANEL FLOTANTE DE HERRAMIENTAS (ZONA C — DERECHA VERTICAL) ───────────
func _construir_panel_herramientas(padre: Control) -> void:
	_panel_herramientas = PanelContainer.new()
	_panel_herramientas.name = "PanelHerramientasFlotante"
	_panel_herramientas.anchor_left = 1.0
	_panel_herramientas.anchor_right = 1.0
	_panel_herramientas.anchor_top = 0.0
	_panel_herramientas.anchor_bottom = 0.0
	_panel_herramientas.offset_left = -246.0
	_panel_herramientas.offset_top = 112.0
	_panel_herramientas.offset_right = -16.0
	_panel_herramientas.offset_bottom = 376.0
	_panel_herramientas.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_herramientas, COLOR_PANEL, COLOR_BORDE, 18.0, 10.0)
	padre.add_child(_panel_herramientas)

	var vbox_panel := VBoxContainer.new()
	vbox_panel.name = "VBoxPanelHerramientas"
	vbox_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox_panel.add_theme_constant_override("separation", 6)
	_panel_herramientas.add_child(vbox_panel)

	# Encabezado: icono de categoría + título + botón colapsar
	var hbox_hdr := HBoxContainer.new()
	hbox_hdr.name = "HeaderHerramientas"
	hbox_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_hdr.add_theme_constant_override("separation", 8)
	vbox_panel.add_child(hbox_hdr)

	_ico_tools_header = TextureRect.new()
	_ico_tools_header.custom_minimum_size = Vector2(28, 28)
	_ico_tools_header.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ico_tools_header.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ico_tools_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_hdr.add_child(_ico_tools_header)

	_lbl_tools_titulo = Label.new()
	_lbl_tools_titulo.text = "Terreno"
	_lbl_tools_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_tools_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_tools_titulo.clip_text = true
	_lbl_tools_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_tools_titulo.add_theme_font_size_override("font_size", 20)
	_lbl_tools_titulo.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		_lbl_tools_titulo.add_theme_font_override("font", _fuente_ui)
	hbox_hdr.add_child(_lbl_tools_titulo)

	_btn_colapsar_tools = Button.new()
	_btn_colapsar_tools.text = "⌃"
	_btn_colapsar_tools.tooltip_text = "Colapsar panel de herramientas"
	_btn_colapsar_tools.custom_minimum_size = Vector2(30, 30)
	_btn_colapsar_tools.focus_mode = Control.FOCUS_NONE
	_btn_colapsar_tools.add_theme_font_size_override("font_size", 18)
	_estilar_boton(_btn_colapsar_tools, COLOR_PANEL_SEC, COLOR_BORDE, 9.0)
	_btn_colapsar_tools.pressed.connect(_alternar_colapso_herramientas)
	hbox_hdr.add_child(_btn_colapsar_tools)

	_linea_tools_header = ColorRect.new()
	_linea_tools_header.custom_minimum_size = Vector2(0, 1)
	_linea_tools_header.color = Color(0.78, 0.81, 0.85, 0.16)
	_linea_tools_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox_panel.add_child(_linea_tools_header)

	_scroll_herramientas = ScrollContainer.new()
	_scroll_herramientas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_herramientas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_herramientas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_herramientas.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_herramientas.follow_focus = false
	_scroll_herramientas.scroll_deadzone = 12
	vbox_panel.add_child(_scroll_herramientas)

	# Barra de scroll delgada con estilo glass/ámbar
	var sb_scroll := StyleBoxFlat.new()
	sb_scroll.bg_color = Color(0.04, 0.05, 0.06, 0.55)
	sb_scroll.set_corner_radius_all(4)
	sb_scroll.content_margin_left = 3.0
	sb_scroll.content_margin_right = 3.0
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.78, 0.81, 0.85, 0.30)
	sb_grab.set_corner_radius_all(4)
	sb_grab.content_margin_left = 3.0
	sb_grab.content_margin_right = 3.0
	var sb_grab_hov := sb_grab.duplicate() as StyleBoxFlat
	sb_grab_hov.bg_color = COLOR_AMARILLO_SEL
	var vsb := _scroll_herramientas.get_v_scroll_bar()
	vsb.add_theme_stylebox_override("scroll", sb_scroll)
	vsb.add_theme_stylebox_override("grabber", sb_grab)
	vsb.add_theme_stylebox_override("grabber_highlight", sb_grab_hov)
	vsb.add_theme_stylebox_override("grabber_pressed", sb_grab_hov)

	_box_herramientas = VBoxContainer.new()
	_box_herramientas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_herramientas.alignment = BoxContainer.ALIGNMENT_CENTER
	_box_herramientas.add_theme_constant_override("separation", 8)
	_scroll_herramientas.add_child(_box_herramientas)

	_grid_herramientas = VBoxContainer.new()
	_grid_herramientas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_herramientas.alignment = BoxContainer.ALIGNMENT_CENTER
	_grid_herramientas.add_theme_constant_override("separation", 8)
	_box_herramientas.add_child(_grid_herramientas)

func _ajustar_tamano_panel_herramientas(animar: bool = false) -> void:
	if not is_instance_valid(_panel_herramientas):
		return
	var vp_h: float = _contenedor_raiz.size.y if (is_instance_valid(_contenedor_raiz) and _contenedor_raiz.size.y > 100.0) else (get_viewport().get_visible_rect().size.y if get_viewport() else 720.0)
	var bottom_margin: float = 20.0
	if is_instance_valid(_panel_propiedades) and _panel_propiedades.visible and not _esta_colapsado_propiedades:
		if _panel_propiedades.offset_top < -20.0:
			bottom_margin = absf(_panel_propiedades.offset_top) + 12.0
		elif _categoria_activa == "vegetacion":
			bottom_margin = 346.0
	var max_h: float = maxf(120.0, vp_h - 112.0 - bottom_margin)
	# 65 px = encabezado + separaciones + línea + márgenes internos del panel
	var chrome_h: float = 65.0
	var content_h: float = 0.0
	if not _esta_colapsado_herramientas and is_instance_valid(_box_herramientas):
		content_h = _box_herramientas.get_combined_minimum_size().y + 6.0
	var target_h: float = minf(chrome_h + content_h, max_h)
	_panel_herramientas.anchor_left = 1.0
	_panel_herramientas.anchor_right = 1.0
	_panel_herramientas.anchor_top = 0.0
	_panel_herramientas.anchor_bottom = 0.0
	_panel_herramientas.offset_left = -246.0
	_panel_herramientas.offset_right = -16.0
	_panel_herramientas.offset_top = 112.0
	var target_bottom: float = 112.0 + target_h
	if animar and absf(_panel_herramientas.offset_bottom - target_bottom) > 1.0:
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_herramientas, "offset_bottom", target_bottom, 0.18)
	else:
		_panel_herramientas.offset_bottom = target_bottom
	_ajustar_posicion_panel_carriles_via()
	_posicionar_dock_camara_movil()

func _alternar_colapso_herramientas() -> void:
	_esta_colapsado_herramientas = not _esta_colapsado_herramientas
	if is_instance_valid(_scroll_herramientas):
		_scroll_herramientas.visible = not _esta_colapsado_herramientas
	if is_instance_valid(_linea_tools_header):
		_linea_tools_header.visible = not _esta_colapsado_herramientas
	if is_instance_valid(_btn_colapsar_tools):
		_btn_colapsar_tools.text = "⌄" if _esta_colapsado_herramientas else "⌃"
		_btn_colapsar_tools.tooltip_text = "Expandir panel de herramientas" if _esta_colapsado_herramientas else "Colapsar panel de herramientas"
	if _esta_colapsado_herramientas:
		_mostrar_panel_carriles_via(false)
	_ajustar_tamano_panel_herramientas(true)

# ── SELECTOR LATERAL DE CARRILES (VÍAS) ──────────────────────────────
func _construir_panel_carriles_via(padre: Control) -> void:
	_panel_carriles_via = PanelContainer.new()
	_panel_carriles_via.name = "PanelCarrilesVia"
	_panel_carriles_via.anchor_left = 1.0
	_panel_carriles_via.anchor_right = 1.0
	_panel_carriles_via.anchor_top = 0.0
	_panel_carriles_via.anchor_bottom = 0.0
	_panel_carriles_via.offset_left = -358.0
	_panel_carriles_via.offset_right = -254.0
	_panel_carriles_via.offset_top = 176.0
	_panel_carriles_via.offset_bottom = 564.0
	_panel_carriles_via.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_carriles_via, COLOR_PANEL_SEC, COLOR_BORDE, 16.0, 10.0)
	_panel_carriles_via.visible = false
	padre.add_child(_panel_carriles_via)

	_box_carriles_via = VBoxContainer.new()
	_box_carriles_via.add_theme_constant_override("separation", 6)
	_panel_carriles_via.add_child(_box_carriles_via)

	var lbl := Label.new()
	lbl.text = "CARRILES"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size = Vector2(0, 20)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84, 0.95))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	_box_carriles_via.add_child(lbl)

	for n: int in CARRILES_VIA_UI:
		var btn := Button.new()
		btn.text = str(n)
		btn.tooltip_text = "%d carril%s · selecciona y traza la vía" % [n, "" if n == 1 else "es"]
		btn.custom_minimum_size = Vector2(0, 52)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 24 if n <= 4 else 20)
		if _fuente_ui:
			btn.add_theme_font_override("font", _fuente_ui)
		btn.pressed.connect(func(): _seleccionar_carriles_via(n))
		_box_carriles_via.add_child(btn)
		_btn_carriles_via[n] = btn

	_actualizar_estilos_panel_carriles()
	_ajustar_posicion_panel_carriles_via()

func _ajustar_posicion_panel_carriles_via() -> void:
	if not is_instance_valid(_panel_carriles_via):
		return
	var alto: float = _box_carriles_via.get_combined_minimum_size().y + 20.0 if is_instance_valid(_box_carriles_via) else 388.0
	_panel_carriles_via.anchor_left = 1.0
	_panel_carriles_via.anchor_right = 1.0
	_panel_carriles_via.anchor_top = 0.0
	_panel_carriles_via.anchor_bottom = 0.0
	_panel_carriles_via.offset_left = -358.0
	_panel_carriles_via.offset_right = -254.0
	_panel_carriles_via.offset_top = 176.0
	_panel_carriles_via.offset_bottom = 176.0 + alto

func _mostrar_panel_carriles_via(mostrar: bool) -> void:
	_panel_carriles_visible = mostrar and _categoria_activa == "vias" and _seccion_vias_library == "vias" and not _esta_colapsado_herramientas
	if is_instance_valid(_panel_carriles_via):
		_panel_carriles_via.visible = _panel_carriles_visible
		if _panel_carriles_visible:
			_ajustar_posicion_panel_carriles_via()

func _id_superficie_actual() -> String:
	for s: Dictionary in SUPERFICIES_VIA_UI:
		if int(s["valor"]) == _superficie_via_sel:
			return str(s["id"])
	return "sup_asfalto"

func _seleccionar_superficie_via(id_sup: String) -> void:
	var valor: int = 0
	for s: Dictionary in SUPERFICIES_VIA_UI:
		if str(s["id"]) == id_sup:
			valor = int(s["valor"])
			break
	_superficie_via_sel = valor
	if _superficie_via_sel in [6, 8]:
		_auto_nivelar_vias_activo = true
		auto_nivelar_vias_alternado.emit(true)
	superficie_via_seleccionada.emit(valor)
	_actualizar_estilo_botones_herramientas()
	_actualizar_estilos_panel_carriles()
	_mostrar_panel_carriles_via(true)
	if not MAPA_HERRAMIENTA_CARRILES.has(_subherramienta_activa):
		_seleccionar_subherramienta(str(MAPA_CARRILES_HERRAMIENTA.get(_carriles_via_sel, "calle_2")))
	else:
		subherramienta_seleccionada.emit(_subherramienta_activa)
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func _seleccionar_carriles_via(n: int) -> void:
	_carriles_via_sel = n
	var id_h: String = str(MAPA_CARRILES_HERRAMIENTA.get(n, "calle_2"))
	_seleccionar_subherramienta(id_h)
	_actualizar_estilos_panel_carriles()

func _actualizar_estilos_panel_carriles() -> void:
	for n_v in _btn_carriles_via:
		var btn: Button = _btn_carriles_via[n_v]
		var activo: bool = (int(n_v) == _carriles_via_sel)
		_estilar_boton(
			btn,
			Color(0.18, 0.14, 0.07, 0.94) if activo else Color(0.08, 0.09, 0.11, 0.82),
			COLOR_AMARILLO_SEL if activo else Color(0.78, 0.81, 0.85, 0.20),
			10.0,
			2 if activo else 1
		)
		btn.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI)


# ── 3. PANEL CONTEXTUAL DE PROPIEDADES (ZONA D — DERECHA) ─────────────
func _construir_panel_propiedades(padre: Control) -> void:
	_panel_propiedades = PanelContainer.new()
	_panel_propiedades.name = "PanelPropiedadesFlotante"
	_panel_propiedades.anchor_left = 1.0
	_panel_propiedades.anchor_right = 1.0
	_panel_propiedades.anchor_top = 1.0
	_panel_propiedades.anchor_bottom = 1.0
	_panel_propiedades.offset_left = -580.0
	_panel_propiedades.offset_right = -20.0
	_panel_propiedades.offset_top = -360.0
	_panel_propiedades.offset_bottom = -16.0
	_panel_propiedades.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_propiedades, COLOR_PANEL, COLOR_BORDE, 18.0, 16.0)
	padre.add_child(_panel_propiedades)

	var vbox_main := VBoxContainer.new()
	vbox_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox_main.add_theme_constant_override("separation", 14)
	_panel_propiedades.add_child(vbox_main)

	# Encabezado del Panel Contextual
	var hbox_header := HBoxContainer.new()
	hbox_header.name = "HeaderPropiedades"
	hbox_header.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_header.add_theme_constant_override("separation", 10)
	vbox_main.add_child(hbox_header)

	_ico_prop_header = TextureRect.new()
	_ico_prop_header.custom_minimum_size = Vector2(32, 32)
	_ico_prop_header.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ico_prop_header.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox_header.add_child(_ico_prop_header)

	_lbl_prop_titulo = Label.new()
	_lbl_prop_titulo.text = "Elevar Terreno"
	_lbl_prop_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_prop_titulo.clip_text = true
	_lbl_prop_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_prop_titulo.add_theme_font_size_override("font_size", FONT_TITULO_SUB) # 26px
	_lbl_prop_titulo.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		_lbl_prop_titulo.add_theme_font_override("font", _fuente_ui)
	hbox_header.add_child(_lbl_prop_titulo)

	# Badge "● Activo"
	var badge_panel := PanelContainer.new()
	var sb_badge := StyleBoxFlat.new()
	sb_badge.bg_color = Color(0.08, 0.22, 0.14, 0.90)
	sb_badge.border_width_left = 1
	sb_badge.border_width_top = 1
	sb_badge.border_width_right = 1
	sb_badge.border_width_bottom = 1
	sb_badge.border_color = COLOR_VERDE_ACTIVO
	sb_badge.corner_radius_top_left = 10
	sb_badge.corner_radius_top_right = 10
	sb_badge.corner_radius_bottom_right = 10
	sb_badge.corner_radius_bottom_left = 10
	sb_badge.content_margin_left = 10
	sb_badge.content_margin_right = 10
	sb_badge.content_margin_top = 4
	sb_badge.content_margin_bottom = 4
	badge_panel.add_theme_stylebox_override("panel", sb_badge)
	hbox_header.add_child(badge_panel)

	_lbl_prop_badge = Label.new()
	_lbl_prop_badge.text = "● Activo"
	_lbl_prop_badge.add_theme_font_size_override("font_size", FONT_BADGE) # 14px
	_lbl_prop_badge.add_theme_color_override("font_color", COLOR_VERDE_ACTIVO)
	badge_panel.add_child(_lbl_prop_badge)

	# Botón colapsar propiedades (⌃ / ⌵)
	_btn_colapsar_propiedades = Button.new()
	_btn_colapsar_propiedades.text = "⌃"
	_btn_colapsar_propiedades.custom_minimum_size = Vector2(44, 44)
	_estilar_boton(_btn_colapsar_propiedades, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
	_btn_colapsar_propiedades.add_theme_font_size_override("font_size", 22)
	_btn_colapsar_propiedades.pressed.connect(_alternar_colapso_propiedades)
	hbox_header.add_child(_btn_colapsar_propiedades)

	# Contenedor con scroll vertical en la parte inferior derecha
	_scroll_prop_contenido = ScrollContainer.new()
	_scroll_prop_contenido.name = "ScrollPropiedades"
	_scroll_prop_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_prop_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_prop_contenido.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_prop_contenido.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox_main.add_child(_scroll_prop_contenido)

	# Contenedor dinámico vertical de controles de la herramienta activa
	_box_prop_contenido = VBoxContainer.new()
	_box_prop_contenido.name = "BoxPropContenido"
	_box_prop_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_prop_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box_prop_contenido.add_theme_constant_override("separation", 14)
	_scroll_prop_contenido.add_child(_box_prop_contenido)

func _construir_panel_sliders(padre: Control) -> void:
	_panel_sliders = PanelContainer.new()
	_panel_sliders.name = "PanelSlidersSuperiorIzq"
	_panel_sliders.anchor_left = 0.0
	_panel_sliders.anchor_right = 0.0
	_panel_sliders.anchor_top = 0.0
	_panel_sliders.anchor_bottom = 0.0
	_panel_sliders.offset_left = 148.0
	_panel_sliders.offset_right = 620.0
	_panel_sliders.offset_top = 96.0
	_panel_sliders.offset_bottom = 260.0
	_panel_sliders.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_sliders, COLOR_PANEL, COLOR_BORDE, 18.0, 14.0)
	_panel_sliders.visible = false
	padre.add_child(_panel_sliders)

	var vbox_s := VBoxContainer.new()
	vbox_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_s.add_theme_constant_override("separation", 10)
	_panel_sliders.add_child(vbox_s)

	var lbl_s := Label.new()
	lbl_s.text = "CONFIGURACIÓN DE PINCEL / PARÁMETROS"
	lbl_s.add_theme_font_size_override("font_size", 16)
	lbl_s.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui:
		lbl_s.add_theme_font_override("font", _fuente_ui)
	vbox_s.add_child(lbl_s)

	_box_sliders_contenido = VBoxContainer.new()
	_box_sliders_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_sliders_contenido.add_theme_constant_override("separation", 12)
	vbox_s.add_child(_box_sliders_contenido)

func _limpiar_sliders_contenido() -> void:
	_dict_sliders.clear()
	_dict_readouts.clear()
	if is_instance_valid(_box_sliders_contenido):
		for c in _box_sliders_contenido.get_children():
			_box_sliders_contenido.remove_child(c)
			c.queue_free()

func _actualizar_panel_sliders() -> void:
	if not is_instance_valid(_panel_sliders) or not is_instance_valid(_box_sliders_contenido):
		return
	var tiene_sliders: bool = false
	for c in _box_sliders_contenido.get_children():
		if c is Control and not (c as Control).is_queued_for_deletion():
			tiene_sliders = true
			break
	_panel_sliders.visible = tiene_sliders
	if tiene_sliders:
		var h_tot: float = 54.0 + _box_sliders_contenido.get_combined_minimum_size().y
		_panel_sliders.custom_minimum_size.y = h_tot
		_panel_sliders.offset_bottom = _panel_sliders.offset_top + h_tot
		_panel_sliders.size.y = h_tot

func _asegurar_panel_propiedades_visible_y_expandido() -> void:
	if _panel_propiedades:
		_panel_propiedades.visible = true
		if _esta_colapsado_propiedades:
			_esta_colapsado_propiedades = false
			if _btn_colapsar_propiedades:
				_btn_colapsar_propiedades.text = "⌃"
			if _scroll_prop_contenido:
				_scroll_prop_contenido.visible = true
		call_deferred("_ajustar_tamano_panel_propiedades")

func _alternar_colapso_propiedades() -> void:
	_esta_colapsado_propiedades = not _esta_colapsado_propiedades
	var es_terreno_dock: bool = (_categoria_activa == "terreno") and (not _subherramienta_activa.begins_with("pintar")) and (not (_subherramienta_activa in ["cesped", "tierra", "roca", "agua", "lago", "rio"]))
	var es_dock_follaje: bool = (_categoria_activa in ["vegetacion", "vias", "ciudad"]) or es_terreno_dock
	if _btn_colapsar_propiedades:
		_btn_colapsar_propiedades.text = "⌃" if _esta_colapsado_propiedades else "⌄"

	if es_dock_follaje and is_instance_valid(_panel_propiedades):
		var hdr := _panel_propiedades.find_child("HeaderPropiedades", true, false) as Control
		if hdr:
			hdr.visible = false
		if _scroll_prop_contenido:
			_scroll_prop_contenido.visible = not _esta_colapsado_propiedades
		var vp_w: float = _contenedor_raiz.size.x if (is_instance_valid(_contenedor_raiz) and _contenedor_raiz.size.x > 100.0) else (get_viewport().get_visible_rect().size.x if get_viewport() else 1280.0)
		var off_l_f: float = 20.0 if vp_w < 1100.0 else 480.0
		_panel_propiedades.anchor_left = 0.0
		_panel_propiedades.anchor_right = 1.0
		_panel_propiedades.anchor_top = 1.0
		_panel_propiedades.anchor_bottom = 1.0
		_panel_propiedades.offset_left = off_l_f
		_panel_propiedades.offset_right = -20.0
		_panel_propiedades.offset_bottom = -16.0
		if _esta_colapsado_propiedades:
			_panel_propiedades.custom_minimum_size.y = 0.0
			if is_inside_tree():
				var tw_f = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw_f.tween_property(_panel_propiedades, "offset_top", 20.0, 0.25)
				tw_f.tween_property(_panel_propiedades, "modulate:a", 0.0, 0.20)
			else:
				_panel_propiedades.offset_top = 20.0
				_panel_propiedades.modulate.a = 0.0
			_actualizar_burbuja_follaje(true, 0.0, off_l_f)
			if is_instance_valid(_hbox_flotante_inferior):
				_hbox_flotante_inferior.offset_top = -194.0
				_hbox_flotante_inferior.offset_bottom = -126.0
		else:
			_panel_propiedades.modulate.a = 1.0
			_ajustar_tamano_panel_propiedades()
		_ajustar_tamano_panel_herramientas()
		return

	if _scroll_prop_contenido:
		_scroll_prop_contenido.visible = not _esta_colapsado_propiedades

	var vp_h: float = float(get_viewport().size.y) if get_viewport() else 720.0
	_panel_propiedades.anchor_left = 1.0
	_panel_propiedades.anchor_right = 1.0
	_panel_propiedades.anchor_top = 1.0
	_panel_propiedades.anchor_bottom = 1.0
	_panel_propiedades.offset_left = -580.0
	_panel_propiedades.offset_right = -20.0
	_panel_propiedades.offset_bottom = -16.0
	if is_instance_valid(_panel_propiedades):
		if _esta_colapsado_propiedades:
			_panel_propiedades.custom_minimum_size.y = 0.0
			if is_inside_tree():
				var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tween.tween_property(_panel_propiedades, "offset_top", -16.0 - 68.0, 0.25)
			else:
				_panel_propiedades.offset_top = -16.0 - 68.0
		else:
			_ajustar_tamano_panel_propiedades()

# ── ACTUALIZACIÓN DINÁMICA DEL PANEL CONTEXTUAL ─────────────────────
func _actualizar_panel_contextual(categoria: String, subherramienta: String) -> void:
	_categoria_activa = categoria
	_subherramienta_activa = subherramienta
	_id_item_activo = subherramienta
	if MAPA_HERRAMIENTA_CARRILES.has(subherramienta):
		_carriles_via_sel = int(MAPA_HERRAMIENTA_CARRILES[subherramienta])
		_actualizar_estilos_panel_carriles()
	if _btn_flotante_rotonda:
		var mostrar_btn_via: bool = (categoria == "vias") and (subherramienta in ["rotonda", "calle_1", "calle_2", "calle_3", "nacional", "avenida_4", "autopista_6", "doble_8", "adoquin", "recebo", "trocha", "ciclovia", "cruce_4", "cruce_t", "dividir", "reductor_velocidad"])
		var mostrar_btn_muro: bool = (categoria == "muros")
		var mostrar_btn_fin_parqueo: bool = (categoria == "parqueo") and _parqueo_hay_seleccion and (not _parqueo_finalizado)
		var mostrar_btn_parqueo: bool = (categoria == "parqueo") and (subherramienta in ["parqueo_crear", "parqueo_nivelar", "parqueo_borrar"]) and (not mostrar_btn_fin_parqueo)
		var mostrar_btn_fin_concreto: bool = (categoria == "concreto") and _concreto_hay_seleccion and (not _concreto_finalizado)
		var mostrar_btn_concreto: bool = (categoria == "concreto") and (subherramienta in ["concreto_crear", "concreto_nivelar", "concreto_borrar"]) and (not mostrar_btn_fin_concreto)
		var mostrar_btn_fin_gasolinera: bool = (categoria == "gasolinera") and _gasolinera_hay_seleccion and (not _gasolinera_finalizado)
		var mostrar_btn_gasolinera: bool = (categoria == "gasolinera") and (subherramienta in ["gasolinera_crear", "gasolinera_nivelar", "gasolinera_borrar"]) and (not mostrar_btn_fin_gasolinera)
		var mostrar_btn_agua: bool = (categoria == "agua")
		var mostrar_btn_fin_rio: bool = (categoria == "agua") and (subherramienta == "rio")
		var mostrar_btn_ciudad: bool = (categoria == "ciudad") and (subherramienta != "zonificar")
		_btn_flotante_rotonda.visible = mostrar_btn_via or mostrar_btn_muro or mostrar_btn_parqueo or mostrar_btn_concreto or mostrar_btn_gasolinera or mostrar_btn_agua or mostrar_btn_ciudad
		if _btn_flotante_finalizar_muro:
			_btn_flotante_finalizar_muro.visible = mostrar_btn_muro or mostrar_btn_fin_parqueo or mostrar_btn_fin_concreto or mostrar_btn_fin_gasolinera or mostrar_btn_fin_rio
			_btn_flotante_finalizar_muro.text = "✓ FINALIZAR"
		if _hbox_flotante_inferior:
			_hbox_flotante_inferior.visible = _btn_flotante_rotonda.visible or (_btn_flotante_finalizar_muro != null and _btn_flotante_finalizar_muro.visible)
		if mostrar_btn_ciudad:
			if _modo_demolicion_activo:
				_btn_flotante_rotonda.text = "🗑 DEMOLER AQUÍ"
				var ico_dem_fl := _cargar_icono_svg("act_demoler")
				if ico_dem_fl:
					_btn_flotante_rotonda.icon = ico_dem_fl
			elif subherramienta == "auto_casas":
				_btn_flotante_rotonda.text = "🏠 GENERAR CASAS"
				var ico_ac := _cargar_icono_svg("ciudad_modular")
				if ico_ac:
					_btn_flotante_rotonda.icon = ico_ac
			else:
				_btn_flotante_rotonda.text = "＋ COLOCAR"
				var ico_col_c := _cargar_icono_svg("act_colocar")
				if ico_col_c:
					_btn_flotante_rotonda.icon = ico_col_c
		elif mostrar_btn_muro:
			_btn_flotante_rotonda.text = "＋ PUNTO"
			var ico_m := _cargar_icono_svg("cat_muros")
			if ico_m:
				_btn_flotante_rotonda.icon = ico_m
		elif mostrar_btn_agua:
			match subherramienta:
				"rio": _btn_flotante_rotonda.text = "＋ PUNTO RÍO"
				"cuenca": _btn_flotante_rotonda.text = "⬇ EXCAVAR CUENCA"
				"nivel": _btn_flotante_rotonda.text = "↕ SUBIR NIVEL"
				"limpiar": _btn_flotante_rotonda.text = "✕ BORRAR AGUA"
				_: _btn_flotante_rotonda.text = "＋ CREAR LAGO"
			var ico_a := _cargar_icono_svg("cat_agua")
			if ico_a:
				_btn_flotante_rotonda.icon = ico_a
		elif mostrar_btn_gasolinera:
			if subherramienta == "gasolinera_nivelar":
				_btn_flotante_rotonda.text = "⫶ NIVELAR"
			elif subherramienta == "gasolinera_borrar":
				_btn_flotante_rotonda.text = "✕ BORRAR"
			else:
				_btn_flotante_rotonda.text = "＋ CREAR GASOLINERA"
			var ico_g := _cargar_icono_svg("cat_parqueo")
			if ico_g:
				_btn_flotante_rotonda.icon = ico_g
		elif mostrar_btn_concreto:
			if subherramienta == "concreto_nivelar":
				_btn_flotante_rotonda.text = "⫶ NIVELAR"
			elif subherramienta == "concreto_borrar":
				_btn_flotante_rotonda.text = "✕ BORRAR"
			else:
				_btn_flotante_rotonda.text = "＋ CREAR CONCRETO"
			var ico_c := _cargar_icono_svg("cat_ciudad")
			if ico_c:
				_btn_flotante_rotonda.icon = ico_c
		elif mostrar_btn_parqueo:
			if subherramienta == "parqueo_nivelar":
				_btn_flotante_rotonda.text = "⫶ NIVELAR"
			elif subherramienta == "parqueo_borrar":
				_btn_flotante_rotonda.text = "✕ BORRAR"
			else:
				_btn_flotante_rotonda.text = "＋ CREAR PARQUEO"
			var ico_p := _cargar_icono_svg("cat_parqueo")
			if ico_p:
				_btn_flotante_rotonda.icon = ico_p
		elif mostrar_btn_via:
			var ico_id := "act_colocar"
			if subherramienta == "rotonda":
				_btn_flotante_rotonda.text = "＋ ROTONDA"
				ico_id = "via_rotonda"
			elif subherramienta == "reductor_velocidad":
				_btn_flotante_rotonda.text = "＋ POLICÍA ACOSTADO"
				ico_id = "via_equipamiento"
			elif subherramienta in ["cruce_4", "cruce_t"]:
				_btn_flotante_rotonda.text = "＋ CRUCE"
				ico_id = "via_" + subherramienta
			elif subherramienta == "dividir":
				_btn_flotante_rotonda.text = "＋ INSERTAR NODO"
				ico_id = "via_dividir"
			else:
				_btn_flotante_rotonda.text = "＋ PUNTO DE VÍA"
				ico_id = "act_colocar"
			var ico_b := _cargar_icono_svg(ico_id)
			if ico_b:
				_btn_flotante_rotonda.icon = ico_b

	for child in _box_prop_contenido.get_children():
		_box_prop_contenido.remove_child(child)
		child.queue_free()
	if is_instance_valid(_popup_capas_terreno):
		_popup_capas_terreno.queue_free()
		_popup_capas_terreno = null
	_limpiar_sliders_contenido()
	mostrar_boton_centrar_seleccion(false)

	var info_tool = _obtener_metadatos_herramienta(categoria, subherramienta)
	_lbl_prop_titulo.text = info_tool["titulo"]
	var tex_ico = _cargar_icono_svg(info_tool["icono"])
	if tex_ico:
		_ico_prop_header.texture = tex_ico
	_actualizar_panel_zonas_inferior(categoria, subherramienta)

	match categoria:
		"terreno":
			if subherramienta.begins_with("pintar") or subherramienta in ["cesped", "tierra", "roca"]:
				_construir_vista_pintar_textura(subherramienta)
			else:
				match subherramienta:
					"elevar", "bajar", "suavizar", "pendiente":
						_construir_vista_esculpido_terreno(subherramienta)
					"aplanar":
						_construir_vista_aplanar_terreno()
					"agua", "lago":
						_construir_vista_lago()
					"rio":
						_construir_vista_rio()
					_:
						_construir_vista_esculpido_terreno("elevar")
		"vias":
			_construir_vista_vias_general(subherramienta)
		"ciudad":
			match subherramienta:
				"construir":
					if _seccion_biblioteca_activa in ["05_Zonas_Logistica", ""]:
						_seccion_biblioteca_activa = "01_Residencial"
				"res": _seccion_biblioteca_activa = "01_Residencial"
				"com": _seccion_biblioteca_activa = "02_Comercial"
				"ind": _seccion_biblioteca_activa = "03_Industrial_Logistica"
				"inst": _seccion_biblioteca_activa = "04_Servicios_Publicos"
				"zonas", "zona_carga", "zona_descarga", "zona_alquiler_trailer": _seccion_biblioteca_activa = "05_Zonas_Logistica"
				"hist": _seccion_biblioteca_activa = "todos"
			_construir_vista_ciudad()
		"vegetacion":
			if subherramienta == "follaje":
				_construir_vista_pintar_follaje()
			else:
				_construir_vista_vegetacion()
		"muros":
			_construir_vista_muros()
		"parqueo":
			_construir_vista_parqueo()
			mostrar_boton_centrar_seleccion(_parqueo_hay_seleccion)
		"concreto":
			_construir_vista_concreto()
			mostrar_boton_centrar_seleccion(_concreto_hay_seleccion)
		"gasolinera":
			_construir_vista_gasolinera()
			mostrar_boton_centrar_seleccion(_gasolinera_hay_seleccion)
		"agua":
			match subherramienta:
				"rio": _construir_vista_rio()
				"cuenca": _construir_vista_cuenca()
				"nivel": _construir_vista_nivel_agua()
				"limpiar": _construir_vista_limpiar_agua()
				_: _construir_vista_lago()
		"spawn":
			_construir_vista_spawn()
		"trafico":
			_construir_vista_trafico()
	call_deferred("_ajustar_tamano_panel_propiedades")

func _ajustar_barra_superior_hud() -> void:
	if not is_instance_valid(_hud_superior):
		return
	var ancho := _hud_superior.get_combined_minimum_size().x
	_hud_superior.anchor_left = 1.0
	_hud_superior.anchor_right = 1.0
	_hud_superior.offset_right = -20.0
	_hud_superior.offset_left = -20.0 - ancho

var _lbl_estado_trafico: Label = null

func actualizar_estado_trafico_ui(hay_sel: bool, info: Dictionary) -> void:
	if not is_instance_valid(_lbl_estado_trafico):
		return
	if not hay_sel:
		_lbl_estado_trafico.text = "1. Toca un cuadrado VERDE (salida/entrada)\n2. Toca un cuadrado ÁMBAR (conexión) y pulsa Agregar"
		return
	var org := str(info.get("origen_clave", "-"))
	var dst := str(info.get("destino_clave", ""))
	if dst.is_empty():
		_lbl_estado_trafico.text = "🟢 Origen: %s  (%d conexiones)\nAhora toca un cuadrado ÁMBAR de destino." % [org, int(info.get("num_conexiones", 0))]
	else:
		_lbl_estado_trafico.text = "🟢 %s  →  🟡 %s\nPulsa '＋ Agregar' o '✖ Quitar'." % [org, dst]

func _construir_vista_trafico() -> void:
	var card := _crear_tarjeta_seccion("PATHS Y CONEXIONES DE TRÁFICO", _box_prop_contenido)
	_lbl_estado_trafico = Label.new()
	_lbl_estado_trafico.text = "1. Toca un cuadrado VERDE (salida/entrada)\n2. Toca un cuadrado ÁMBAR (conexión) y pulsa Agregar"
	_lbl_estado_trafico.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_estado_trafico.add_theme_font_size_override("font_size", 18)
	_lbl_estado_trafico.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui: _lbl_estado_trafico.add_theme_font_override("font", _fuente_ui)
	card.add_child(_lbl_estado_trafico)

	var hbox_conn := HBoxContainer.new()
	hbox_conn.add_theme_constant_override("separation", 10)
	card.add_child(hbox_conn)

	var btn_agregar_c := Button.new()
	btn_agregar_c.text = "＋ Agregar"
	btn_agregar_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_agregar_c.custom_minimum_size = Vector2(0, 58)
	btn_agregar_c.add_theme_font_size_override("font_size", 21)
	_estilar_boton(btn_agregar_c, Color(0.14, 0.24, 0.16, 0.94), Color(0.32, 0.85, 0.48, 0.88), 12.0, 2)
	if _fuente_ui: btn_agregar_c.add_theme_font_override("font", _fuente_ui)
	btn_agregar_c.pressed.connect(func(): trafico_agregar_conexion_solicitado.emit())
	hbox_conn.add_child(btn_agregar_c)

	var btn_quitar_c := Button.new()
	btn_quitar_c.text = "✖ Quitar"
	btn_quitar_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_quitar_c.custom_minimum_size = Vector2(0, 58)
	btn_quitar_c.add_theme_font_size_override("font_size", 21)
	_estilar_boton(btn_quitar_c, Color(0.24, 0.10, 0.10, 0.90), Color(0.78, 0.28, 0.26, 0.95), 12.0)
	if _fuente_ui: btn_quitar_c.add_theme_font_override("font", _fuente_ui)
	btn_quitar_c.pressed.connect(func(): trafico_quitar_conexion_solicitado.emit())
	hbox_conn.add_child(btn_quitar_c)

	var btn_limpiar_n := Button.new()
	btn_limpiar_n.text = "✂ Quitar Todas del Nodo"
	btn_limpiar_n.custom_minimum_size = Vector2(0, 54)
	btn_limpiar_n.add_theme_font_size_override("font_size", 19)
	_estilar_boton(btn_limpiar_n, Color(0.08, 0.09, 0.11, 0.82), Color(0.78, 0.28, 0.26, 0.85), 12.0)
	if _fuente_ui: btn_limpiar_n.add_theme_font_override("font", _fuente_ui)
	btn_limpiar_n.pressed.connect(func(): trafico_limpiar_nodo_solicitado.emit())
	card.add_child(btn_limpiar_n)

	var btn_rest_c := Button.new()
	btn_rest_c.text = "⟲ Restablecer Cruce"
	btn_rest_c.custom_minimum_size = Vector2(0, 54)
	btn_rest_c.add_theme_font_size_override("font_size", 19)
	_estilar_boton(btn_rest_c, Color(0.08, 0.09, 0.11, 0.82), COLOR_BORDE, 12.0)
	if _fuente_ui: btn_rest_c.add_theme_font_override("font", _fuente_ui)
	btn_rest_c.pressed.connect(func(): trafico_restablecer_cruce_solicitado.emit())
	card.add_child(btn_rest_c)

	var btn_probar_tr := Button.new()
	btn_probar_tr.text = "▶ Probar Tráfico en Vivo"
	btn_probar_tr.custom_minimum_size = Vector2(0, 60)
	btn_probar_tr.add_theme_font_size_override("font_size", 21)
	_estilar_boton(btn_probar_tr, Color(0.22, 0.17, 0.08, 0.94), COLOR_AMARILLO_SEL, 12.0, 2)
	btn_probar_tr.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: btn_probar_tr.add_theme_font_override("font", _fuente_ui)
	btn_probar_tr.pressed.connect(func(): iniciar_prueba_solicitado.emit())
	card.add_child(btn_probar_tr)

func _ajustar_tamano_panel_propiedades() -> void:
	if not is_instance_valid(_panel_propiedades) or _esta_colapsado_propiedades:
		return
	var vp_h: float = _contenedor_raiz.size.y if (is_instance_valid(_contenedor_raiz) and _contenedor_raiz.size.y > 100.0) else (get_viewport().get_visible_rect().size.y if get_viewport() else 720.0)
	var vp_w: float = _contenedor_raiz.size.x if (is_instance_valid(_contenedor_raiz) and _contenedor_raiz.size.x > 100.0) else (get_viewport().get_visible_rect().size.x if get_viewport() else 1280.0)
	var max_panel_h: float = maxf(210.0, vp_h - 390.0)
	var header_y_margenes: float = 120.0
	var max_scroll_h: float = maxf(100.0, max_panel_h - header_y_margenes)

	var box_h: float = 0.0
	if is_instance_valid(_box_prop_contenido):
		if not _box_prop_contenido.minimum_size_changed.is_connected(_ajustar_tamano_panel_propiedades):
			_box_prop_contenido.minimum_size_changed.connect(_ajustar_tamano_panel_propiedades)
		var sep: float = float(_box_prop_contenido.get_theme_constant("separation"))
		var vis_count: int = 0
		for c in _box_prop_contenido.get_children():
			if c is Control and (c as Control).visible and not (c as Control).is_queued_for_deletion():
				box_h += (c as Control).get_combined_minimum_size().y
				vis_count += 1
		if vis_count > 1:
			box_h += sep * float(vis_count - 1)
		box_h = maxf(box_h, _box_prop_contenido.get_combined_minimum_size().y) + 10.0

	var es_terreno_dock: bool = (_categoria_activa == "terreno") and (not _subherramienta_activa.begins_with("pintar")) and (not (_subherramienta_activa in ["cesped", "tierra", "roca", "agua", "lago", "rio"]))
	var es_dock_follaje: bool = (_categoria_activa in ["vegetacion", "vias", "ciudad"]) or es_terreno_dock
	var hdr := _panel_propiedades.find_child("HeaderPropiedades", true, false) as Control
	if hdr:
		hdr.visible = not es_dock_follaje

	if es_dock_follaje:
		if _esta_colapsado_propiedades:
			_actualizar_burbuja_follaje(true, 0.0, 20.0 if vp_w < 1100.0 else 480.0)
			if is_instance_valid(_hbox_flotante_inferior):
				_hbox_flotante_inferior.offset_top = -194.0
				_hbox_flotante_inferior.offset_bottom = -126.0
			return
		_panel_propiedades.modulate.a = 1.0
		var min_h_dock: float = 310.0 if _categoria_activa == "vegetacion" else (305.0 if _categoria_activa == "ciudad" else (120.0 if es_terreno_dock else 170.0))
		var target_h_f: float = clampf(box_h + 24.0, min_h_dock, maxf(min_h_dock, vp_h - 190.0))
		if is_instance_valid(_scroll_prop_contenido):
			_scroll_prop_contenido.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			_scroll_prop_contenido.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			_scroll_prop_contenido.custom_minimum_size.y = target_h_f - 24.0
		var off_l_f: float = 20.0 if vp_w < 1100.0 else 480.0
		_panel_propiedades.anchor_left = 0.0
		_panel_propiedades.anchor_right = 1.0
		_panel_propiedades.anchor_top = 1.0
		_panel_propiedades.anchor_bottom = 1.0
		_panel_propiedades.offset_left = off_l_f
		_panel_propiedades.offset_right = -20.0
		_panel_propiedades.custom_minimum_size.y = target_h_f
		_panel_propiedades.offset_bottom = -16.0
		_panel_propiedades.offset_top = -16.0 - target_h_f
		_panel_propiedades.size.y = target_h_f
		_actualizar_burbuja_follaje(false, target_h_f, off_l_f)
		if is_instance_valid(_hbox_flotante_inferior):
			var bot_fl: float = -16.0 - target_h_f - 66.0
			_hbox_flotante_inferior.offset_bottom = bot_fl
			_hbox_flotante_inferior.offset_top = bot_fl - 68.0
		_actualizar_panel_sliders()
		_actualizar_etiqueta_estado()
		_ajustar_tamano_panel_herramientas()
		return
	elif is_instance_valid(_btn_burbuja_follaje):
		_btn_burbuja_follaje.visible = false
	if is_instance_valid(_hbox_flotante_inferior):
		_hbox_flotante_inferior.offset_top = -194.0
		_hbox_flotante_inferior.offset_bottom = -126.0

	var necesita_scroll: bool = (box_h > max_scroll_h)
	var scroll_h: float = max_scroll_h if necesita_scroll else maxf(60.0, box_h)
	if is_instance_valid(_scroll_prop_contenido):
		_scroll_prop_contenido.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll_prop_contenido.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if necesita_scroll else ScrollContainer.SCROLL_MODE_DISABLED
		_scroll_prop_contenido.custom_minimum_size.y = scroll_h

	var target_h: float = clampf(scroll_h + header_y_margenes, 190.0, max_panel_h)
	var off_l: float = -500.0 if vp_w < 1200.0 else -580.0
	_panel_propiedades.anchor_left = 1.0
	_panel_propiedades.anchor_right = 1.0
	_panel_propiedades.anchor_top = 1.0
	_panel_propiedades.anchor_bottom = 1.0
	_panel_propiedades.offset_left = off_l
	_panel_propiedades.offset_right = -20.0
	_panel_propiedades.custom_minimum_size.y = target_h
	_panel_propiedades.offset_bottom = -16.0
	_panel_propiedades.offset_top = -16.0 - target_h
	_panel_propiedades.size.y = target_h

	_actualizar_panel_sliders()
	_actualizar_etiqueta_estado()
	_ajustar_tamano_panel_herramientas()

# ── VISTAS CONTEXTUALES ESPECÍFICAS CON TIPOGRAFÍA ~50PX ─────────────

# A. Esculpido de Terreno (Elevar, Bajar, Suavizar, Pendiente) — Dock Horizontal Compacto
func _construir_vista_esculpido_terreno(_tipo_accion: String) -> void:
	var hbox_bot := HBoxContainer.new()
	hbox_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_bot.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(hbox_bot)

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb_track.set_corner_radius_all(10)
	sb_track.content_margin_top = 10
	sb_track.content_margin_bottom = 10

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(10)
	sb_fill.content_margin_top = 10
	sb_fill.content_margin_bottom = 10

	var tex_grab := _obtener_grabber_follaje()

	var crear_slider_esc := func(titulo: String, min_v: float, max_v: float, val_init: float, sufijo: String, step_v: float, cb: Callable) -> PanelContainer:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(240, 96)
		_estilar_panel_glass(p, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 12.0, 12.0)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		p.add_child(vb)
		var hb_l := HBoxContainer.new()
		vb.add_child(hb_l)
		var lt := Label.new()
		lt.text = titulo
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 24)
		lt.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lt.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lt)
		var lv := Label.new()
		lv.text = "%d%s" % [int(round(val_init)), sufijo]
		lv.add_theme_font_size_override("font_size", 26)
		lv.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lv.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lv)
		var sl := HSlider.new()
		sl.min_value = min_v
		sl.max_value = max_v
		sl.step = step_v
		sl.value = val_init
		sl.custom_minimum_size = Vector2(0, 36)
		sl.add_theme_stylebox_override("slider", sb_track)
		sl.add_theme_stylebox_override("grabber_area", sb_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl.add_theme_icon_override("grabber", tex_grab)
		sl.add_theme_icon_override("grabber_highlight", tex_grab)
		sl.value_changed.connect(func(v: float):
			lv.text = "%d%s" % [int(round(v)), sufijo]
			cb.call(v)
		)
		vb.add_child(sl)
		return p

	hbox_bot.add_child(crear_slider_esc.call("Tamaño del pincel", 3.0, 150.0, _radio_pincel, " m", 1.0, func(val: float):
		_radio_pincel = val
		radio_pincel_cambiado.emit(val)
	))
	hbox_bot.add_child(crear_slider_esc.call("Fuerza", 5.0, 100.0, _fuerza_pincel * 100.0, "%", 1.0, func(val: float):
		_fuerza_pincel = val / 100.0
		fuerza_pincel_cambiada.emit(_fuerza_pincel)
	))

	# Botón Capas (despliega Normal / Curvas / Pend.% / Altura)
	var capa_activa: bool = (_info_vista_actual != 0)
	var btn_capas := Button.new()
	btn_capas.text = "Capas"
	btn_capas.tooltip_text = "Capas de vista topográfica"
	btn_capas.custom_minimum_size = Vector2(116, 88)
	btn_capas.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_capas.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_capas.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn_capas.icon = _cargar_icono_svg("terreno_capas")
	btn_capas.expand_icon = true
	btn_capas.add_theme_constant_override("icon_max_width", 44)
	btn_capas.add_theme_font_size_override("font_size", 17)
	if _fuente_ui:
		btn_capas.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_capas, Color(0.20, 0.16, 0.08, 0.95) if capa_activa else Color(0.08, 0.09, 0.11, 0.88), COLOR_AMARILLO_SEL if capa_activa else COLOR_BORDE, 12.0, 2 if capa_activa else 1)
	var col_cap := COLOR_AMARILLO_SEL if capa_activa else COLOR_TEXTO_PRI
	btn_capas.add_theme_color_override("font_color", col_cap)
	btn_capas.add_theme_color_override("icon_normal_color", col_cap)
	btn_capas.pressed.connect(func():
		if is_instance_valid(_popup_capas_terreno):
			_popup_capas_terreno.queue_free()
			_popup_capas_terreno = null
			return
		var pop := PanelContainer.new()
		pop.name = "PopupCapasTerreno"
		pop.mouse_filter = Control.MOUSE_FILTER_STOP
		_estilar_panel_glass(pop, Color(0.06, 0.07, 0.08, 0.96), Color(0.88, 0.68, 0.28, 0.45), 14.0, 12.0)
		var vb_pop := VBoxContainer.new()
		vb_pop.add_theme_constant_override("separation", 10)
		pop.add_child(vb_pop)
		for iv in [
			{"id": 0, "nom": "Normal", "ico": "cat_terreno"},
			{"id": 1, "nom": "Curvas", "ico": "ico_perfil"},
			{"id": 2, "nom": "Pend.%", "ico": "act_nivelar"},
			{"id": 3, "nom": "Altura", "ico": "terreno_elevar"}
		]:
			var b_iv := Button.new()
			b_iv.text = iv["nom"]
			b_iv.custom_minimum_size = Vector2(236, 72)
			b_iv.icon = _cargar_icono_svg(iv["ico"])
			b_iv.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_iv.expand_icon = true
			b_iv.add_theme_constant_override("icon_max_width", 40)
			b_iv.add_theme_constant_override("h_separation", 14)
			b_iv.add_theme_font_size_override("font_size", 22)
			if _fuente_ui:
				b_iv.add_theme_font_override("font", _fuente_ui)
			var iv_id := int(iv["id"])
			var act_iv: bool = (_info_vista_actual == iv_id)
			_estilar_boton(b_iv, Color(0.20, 0.16, 0.08, 0.95) if act_iv else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_iv else COLOR_BORDE, 12.0, 2 if act_iv else 1)
			var c_iv := COLOR_AMARILLO_SEL if act_iv else COLOR_TEXTO_PRI
			b_iv.add_theme_color_override("font_color", c_iv)
			b_iv.add_theme_color_override("icon_normal_color", c_iv)
			b_iv.pressed.connect(func():
				_info_vista_actual = iv_id
				info_vista_cambiada.emit(iv_id)
				if is_instance_valid(_popup_capas_terreno):
					_popup_capas_terreno.queue_free()
					_popup_capas_terreno = null
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			vb_pop.add_child(b_iv)
		var padre_pop: Control = _contenedor_raiz if is_instance_valid(_contenedor_raiz) else self
		padre_pop.add_child(pop)
		_popup_capas_terreno = pop
		var g_rect := btn_capas.get_global_rect()
		var pop_w := 264.0
		var pop_h := 346.0
		pop.position = Vector2(clampf(g_rect.position.x + g_rect.size.x * 0.5 - pop_w * 0.5, 20.0, (padre_pop.size.x - pop_w - 20.0)), maxf(20.0, g_rect.position.y - pop_h - 14.0))
		pop.size = Vector2(pop_w, pop_h)
	)
	hbox_bot.add_child(btn_capas)

	var btn_reset := Button.new()
	btn_reset.text = ""
	btn_reset.tooltip_text = "Restablecer parámetros del pincel"
	btn_reset.custom_minimum_size = Vector2(88, 88)
	btn_reset.icon = _cargar_icono_svg("act_restablecer")
	btn_reset.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_reset.expand_icon = true
	btn_reset.add_theme_constant_override("icon_max_width", 40)
	_estilar_boton(btn_reset, Color(0.08, 0.09, 0.11, 0.88), COLOR_BORDE, 12.0)
	btn_reset.pressed.connect(func():
		_radio_pincel = 25.0
		_fuerza_pincel = 0.40
		_perfil_pincel_activo = 0
		radio_pincel_cambiado.emit(25.0)
		fuerza_pincel_cambiada.emit(0.40)
		perfil_pincel_cambiado.emit(0)
		mostrar_notificacion("Parámetros de pincel restablecidos.")
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	hbox_bot.add_child(btn_reset)

func _seleccionar_perfil(idx: int) -> void:
	_perfil_pincel_activo = idx
	_actualizar_estilo_botones_perfil()
	perfil_pincel_cambiado.emit(idx)

func _aplicar_estilo_boton_opcion(btn: Button, es_activo: bool) -> void:
	if es_activo:
		_estilar_boton(btn, COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO, 16.0, 2)
		btn.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		btn.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
		btn.add_theme_color_override("icon_hover_color", COLOR_AMARILLO_SEL)
		btn.add_theme_color_override("icon_pressed_color", COLOR_AMARILLO_SEL)
	else:
		_estilar_boton(btn, COLOR_PANEL_SEC, COLOR_BORDE, 16.0, 1)
		btn.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
		btn.add_theme_color_override("icon_normal_color", COLOR_TEXTO_SEC)
		btn.add_theme_color_override("icon_hover_color", COLOR_TEXTO_SEC)
		btn.add_theme_color_override("icon_pressed_color", COLOR_TEXTO_SEC)

func _actualizar_estilo_botones_perfil() -> void:
	for p_idx in _dict_botones_perfil:
		_aplicar_estilo_boton_opcion(_dict_botones_perfil[p_idx], p_idx == _perfil_pincel_activo)

# B. Aplanar Terreno
func _construir_vista_aplanar_terreno() -> void:
	_crear_fila_slider("Radio del pincel", "ico_pincel_radio", 3.0, 150.0, _radio_pincel, "m", 1.0, func(val):
		_radio_pincel = val
		radio_pincel_cambiado.emit(val)
	)
	_crear_fila_slider("Fuerza", "ico_fuerza", 0.05, 1.0, _fuerza_pincel, "", 0.01, func(val):
		_fuerza_pincel = val
		fuerza_pincel_cambiada.emit(val)
	)
	_crear_fila_slider("Altura meta", "act_nivelar", -20.0, 80.0, _altura_objetivo_terreno, "m", 0.5, func(val):
		_altura_objetivo_terreno = val
		altura_objetivo_terreno_cambiada.emit(val)
	)
	_crear_botones_accion_inferiores(
		func():
			_radio_pincel = 25.0
			_fuerza_pincel = 0.50
			_altura_objetivo_terreno = 10.0
			_actualizar_slider_val("Radio del pincel", 25.0)
			_actualizar_slider_val("Fuerza", 0.50)
			_actualizar_slider_val("Altura meta", 10.0)
			radio_pincel_cambiado.emit(25.0)
			fuerza_pincel_cambiada.emit(0.50)
			altura_objetivo_terreno_cambiada.emit(10.0),
		func():
			accion_colocar_solicitada.emit()
	)

# C. Pintar Textura (Pincel general con selector de material del suelo)
func _construir_vista_pintar_textura(id_textura: String) -> void:
	var ids_validos: Array[String] = []
	for m in ControladorTerreno.MATERIALES_PINTURA:
		ids_validos.append(m["id"])
	if id_textura in ids_validos:
		_material_pintura_activo = id_textura

	# 1. Selector de Material del suelo (Cuadrícula 3x3 con vista previa real)
	var vbox_mat := VBoxContainer.new()
	vbox_mat.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(vbox_mat)

	var hbox_etq_mat := HBoxContainer.new()
	hbox_etq_mat.add_theme_constant_override("separation", 10)
	vbox_mat.add_child(hbox_etq_mat)

	var ico_mat := TextureRect.new()
	ico_mat.texture = _cargar_icono_svg("terreno_pintar")
	ico_mat.custom_minimum_size = Vector2(26, 26)
	ico_mat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_mat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox_etq_mat.add_child(ico_mat)

	var lbl_mat := Label.new()
	lbl_mat.text = "Biblioteca de Materiales"
	lbl_mat.add_theme_font_size_override("font_size", FONT_LABEL_SLIDER)
	lbl_mat.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_mat.add_theme_font_override("font", _fuente_ui)
	hbox_etq_mat.add_child(lbl_mat)

	var hbox_filt_mat := HBoxContainer.new()
	hbox_filt_mat.add_theme_constant_override("separation", 6)
	vbox_mat.add_child(hbox_filt_mat)
	for f_cat in [
		{"id": "todos", "nom": "Todos"},
		{"id": "pastos", "nom": "Pastos"},
		{"id": "suelos", "nom": "Suelos"},
		{"id": "rocas", "nom": "Rocas"}
	]:
		var btn_fc := Button.new()
		btn_fc.text = f_cat["nom"]
		btn_fc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_fc.custom_minimum_size = Vector2(0, 42)
		btn_fc.add_theme_font_size_override("font_size", 16)
		if _fuente_ui:
			btn_fc.add_theme_font_override("font", _fuente_ui)
		var cat_id: String = f_cat["id"]
		var act_fc: bool = (_filtro_categoria_material == cat_id)
		_estilar_boton(btn_fc, COLOR_AMARILLO_SEL if act_fc else COLOR_PANEL_SEC, COLOR_AMARILLO_PRI if act_fc else COLOR_BORDE, 8.0)
		btn_fc.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL if act_fc else COLOR_TEXTO_PRI)
		btn_fc.pressed.connect(func():
			_filtro_categoria_material = cat_id
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_filt_mat.add_child(btn_fc)

	var grid_btns_mat := GridContainer.new()
	grid_btns_mat.columns = 3
	grid_btns_mat.add_theme_constant_override("h_separation", 8)
	grid_btns_mat.add_theme_constant_override("v_separation", 8)
	vbox_mat.add_child(grid_btns_mat)

	_dict_botones_material.clear()
	for m in ControladorTerreno.MATERIALES_PINTURA:
		if _filtro_categoria_material != "todos" and str(m.get("categoria", "")) != _filtro_categoria_material:
			continue
		var btn_m := Button.new()
		btn_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_m.custom_minimum_size = Vector2(0, 124)
		btn_m.text = m["nombre"]
		btn_m.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_m.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn_m.clip_text = true
		btn_m.add_theme_font_size_override("font_size", 18)
		if _fuente_ui:
			btn_m.add_theme_font_override("font", _fuente_ui)

		var tex_prev: Texture2D = null
		if ResourceLoader.exists(m["albedo"]):
			tex_prev = load(m["albedo"]) as Texture2D
		elif ResourceLoader.exists(m["fallback"]):
			tex_prev = load(m["fallback"]) as Texture2D
		if tex_prev:
			btn_m.icon = tex_prev
			btn_m.expand_icon = true
			btn_m.add_theme_constant_override("icon_max_width", 74)

		var mat_id: String = m["id"]
		btn_m.pressed.connect(func(): _seleccionar_material_pintura(mat_id))
		grid_btns_mat.add_child(btn_m)
		_dict_botones_material[mat_id] = btn_m

	_actualizar_estilo_botones_material()

	# 1.5 Vista previa cuadrada ampliada del material seleccionado
	var vbox_prev := VBoxContainer.new()
	vbox_prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_prev.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_prev.add_theme_constant_override("separation", 8)
	_box_prop_contenido.add_child(vbox_prev)

	var marco_tex := PanelContainer.new()
	marco_tex.custom_minimum_size = Vector2(260, 260)
	marco_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_estilar_panel_glass(marco_tex, Color(0.05, 0.06, 0.08, 1.0), COLOR_BORDE_ACTIVO, 16.0, 8.0)
	vbox_prev.add_child(marco_tex)

	_preview_mat_tex = TextureRect.new()
	_preview_mat_tex.custom_minimum_size = Vector2(244, 244)
	_preview_mat_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_mat_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	marco_tex.add_child(_preview_mat_tex)

	_preview_mat_nombre = Label.new()
	_preview_mat_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_mat_nombre.add_theme_font_size_override("font_size", 25)
	_preview_mat_nombre.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui:
		_preview_mat_nombre.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(_preview_mat_nombre)

	_preview_mat_tipo = Label.new()
	_preview_mat_tipo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_mat_tipo.add_theme_font_size_override("font_size", 16)
	_preview_mat_tipo.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		_preview_mat_tipo.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(_preview_mat_tipo)

	_preview_mat_desc = Label.new()
	_preview_mat_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_mat_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_mat_desc.add_theme_font_size_override("font_size", 15)
	_preview_mat_desc.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		_preview_mat_desc.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(_preview_mat_desc)

	_actualizar_preview_material_pintura()

	# 2. Parámetros del pincel
	_crear_fila_slider("Radio del pincel", "ico_pincel_radio", 3.0, 150.0, _radio_pincel, "m", 1.0, func(val):
		_radio_pincel = val
		radio_pincel_cambiado.emit(val)
	)
	_crear_fila_slider("Opacidad de pintura", "ico_fuerza", 0.1, 1.0, _opacidad_textura, "", 0.05, func(val):
		_opacidad_textura = val
		fuerza_pincel_cambiada.emit(val)
	)
	_crear_fila_slider("Suavizado de borde", "ico_curva_suave", 0.0, 1.0, _suavizado_borde_pintura, "", 0.05, func(val):
		_suavizado_borde_pintura = val
		suavizado_borde_cambiado.emit(val)
	)
	_crear_botones_accion_inferiores(
		func():
			_radio_pincel = 30.0
			_opacidad_textura = 0.85
			_suavizado_borde_pintura = 0.30
			_actualizar_slider_val("Radio del pincel", 30.0)
			_actualizar_slider_val("Opacidad de pintura", 0.85)
			_actualizar_slider_val("Suavizado de borde", 0.30)
			radio_pincel_cambiado.emit(30.0)
			fuerza_pincel_cambiada.emit(0.85)
			suavizado_borde_cambiado.emit(0.30)
			_seleccionar_material_pintura("cesped_verde"),
		func():
			accion_colocar_solicitada.emit()
	)

func _seleccionar_material_pintura(mat_id: String) -> void:
	_material_pintura_activo = mat_id
	_actualizar_estilo_botones_material()
	_actualizar_preview_material_pintura()
	_actualizar_etiqueta_estado()
	material_pintura_cambiado.emit(mat_id)

func _actualizar_preview_material_pintura() -> void:
	if not is_instance_valid(_preview_mat_tex):
		return
	for m in ControladorTerreno.MATERIALES_PINTURA:
		if m["id"] == _material_pintura_activo:
			var tex: Texture2D = null
			if ResourceLoader.exists(m["albedo"]):
				tex = load(m["albedo"]) as Texture2D
			elif ResourceLoader.exists(m["fallback"]):
				tex = load(m["fallback"]) as Texture2D
			_preview_mat_tex.texture = tex
			if is_instance_valid(_preview_mat_nombre):
				_preview_mat_nombre.text = m["nombre"]
			if is_instance_valid(_preview_mat_tipo):
				_preview_mat_tipo.text = "Tipo: " + m.get("tipo", "Terreno")
			if is_instance_valid(_preview_mat_desc):
				_preview_mat_desc.text = m.get("descripcion", "")
			return

func _actualizar_estilo_botones_material() -> void:
	for mat_id in _dict_botones_material:
		var btn: Button = _dict_botones_material[mat_id]
		_aplicar_estilo_boton_opcion(btn, mat_id == _material_pintura_activo)
		# Mantener las miniaturas de textura en su color real sin teñirlas
		btn.add_theme_color_override("icon_normal_color", Color.WHITE)
		btn.add_theme_color_override("icon_hover_color", Color.WHITE)
		btn.add_theme_color_override("icon_pressed_color", Color.WHITE)

# D. Lago / Embalse
func _construir_vista_lago() -> void:
	_crear_fila_slider("Radio del lago", "ico_pincel_radio", 6.0, 80.0, _radio_lago, "m", 1.0, func(val):
		_radio_lago = val
	)
	_crear_fila_slider("Profundidad", "ico_fuerza", 1.0, 15.0, _profundidad_lago, "m", 0.5, func(val):
		_profundidad_lago = val
	)
	_crear_botones_accion_inferiores(
		func():
			_radio_lago = 24.0
			_profundidad_lago = 3.5
			_actualizar_slider_val("Radio del lago", 24.0)
			_actualizar_slider_val("Profundidad", 3.5),
		func():
			accion_colocar_solicitada.emit(),
		"Restablecer",
		"Crear Lago Aquí"
	)

# E. Río / Quebrada
func _construir_vista_rio() -> void:
	_crear_fila_slider("Ancho de calzada río", "ico_pincel_radio", 3.0, 30.0, _ancho_rio, "m", 0.5, func(val):
		_ancho_rio = val
	)

	var hbox_acts := HBoxContainer.new()
	hbox_acts.add_theme_constant_override("separation", 14)
	_box_prop_contenido.add_child(hbox_acts)

	var btn_limpiar := Button.new()
	btn_limpiar.text = "Limpiar trazo"
	btn_limpiar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_limpiar.custom_minimum_size = Vector2(0, 52)
	btn_limpiar.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO) # 21px
	_estilar_boton(btn_limpiar, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	if _fuente_ui:
		btn_limpiar.add_theme_font_override("font", _fuente_ui)
	btn_limpiar.pressed.connect(func():
		agua_rio_limpiar_solicitado.emit()
		mostrar_notificacion("Trazo de río reiniciado.")
	)
	hbox_acts.add_child(btn_limpiar)

	var btn_fin := Button.new()
	btn_fin.text = "Finalizar río"
	btn_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_fin.custom_minimum_size = Vector2(0, 52)
	btn_fin.add_theme_font_size_override("font_size", FONT_BOTON_ACCION) # 24px
	_estilar_boton(btn_fin, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	btn_fin.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	if _fuente_ui:
		btn_fin.add_theme_font_override("font", _fuente_ui)
	btn_fin.pressed.connect(func():
		agua_rio_finalizar_solicitado.emit()
	)
	hbox_acts.add_child(btn_fin)

func _construir_vista_cuenca() -> void:
	_crear_fila_slider("Radio de cuenca", "ico_pincel_radio", 6.0, 80.0, _radio_lago, "m", 1.0, func(val):
		_radio_lago = val
	)
	_crear_fila_slider("Profundidad excavación", "ico_fuerza", 1.0, 18.0, _profundidad_lago, "m", 0.5, func(val):
		_profundidad_lago = val
	)
	var lbl := Label.new()
	lbl.text = "Toca el terreno para excavar una cuenca seca lista para llenar con agua."
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	_box_prop_contenido.add_child(lbl)

func _construir_vista_nivel_agua() -> void:
	var lbl := Label.new()
	lbl.text = "Toca un lago o río para seleccionarlo y ajusta su altura de superficie:"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	_box_prop_contenido.add_child(lbl)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox)
	for paso in [{"t": "-1.0m", "d": -1.0}, {"t": "-0.25m", "d": -0.25}, {"t": "+0.25m", "d": 0.25}, {"t": "+1.0m", "d": 1.0}]:
		var b := Button.new()
		b.text = paso["t"]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		b.add_theme_font_size_override("font_size", 20)
		_estilar_boton(b, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
		if _fuente_ui:
			b.add_theme_font_override("font", _fuente_ui)
		var dv: float = float(paso["d"])
		b.pressed.connect(func(): agua_nivel_delta_solicitado.emit(dv))
		hbox.add_child(b)

func _construir_vista_limpiar_agua() -> void:
	var lbl := Label.new()
	lbl.text = "Toca sobre cualquier lago o río en el mapa para eliminarlo, o usa el botón inferior para limpiar toda el agua."
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	_box_prop_contenido.add_child(lbl)

	var btn_all := Button.new()
	btn_all.text = "✕ Eliminar Toda el Agua"
	btn_all.custom_minimum_size = Vector2(0, 58)
	btn_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_all.add_theme_font_size_override("font_size", 21)
	_estilar_boton(btn_all, COLOR_CRIMSON_SALIR, Color(1.0, 0.45, 0.45, 0.7), 10.0)
	btn_all.add_theme_color_override("font_color", Color.WHITE)
	if _fuente_ui:
		btn_all.add_theme_font_override("font", _fuente_ui)
	btn_all.pressed.connect(func(): agua_limpiar_todo_solicitado.emit())
	_box_prop_contenido.add_child(btn_all)

func _obtener_grabber_follaje() -> Texture2D:
	if _tex_grabber_follaje:
		return _tex_grabber_follaje
	var dim := 36
	var img := Image.create_empty(dim, dim, false, Image.FORMAT_RGBA8)
	var centro := Vector2(dim * 0.5, dim * 0.5)
	for x in dim:
		for y in dim:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if d <= 12.0:
				img.set_pixel(x, y, COLOR_AMARILLO_SEL)
			elif d <= 15.5:
				img.set_pixel(x, y, Color(0.98, 0.96, 0.90, 0.95))
			elif d <= 17.0:
				var aa := clampf(1.0 - (d - 15.5) / 1.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, aa * 0.45))
	_tex_grabber_follaje = ImageTexture.create_from_image(img)
	return _tex_grabber_follaje

func _obtener_glow_radial_follaje() -> Texture2D:
	if _tex_glow_radial_follaje:
		return _tex_glow_radial_follaje
	var dim := 128
	var img := Image.create_empty(dim, dim, false, Image.FORMAT_RGBA8)
	var centro := Vector2(dim * 0.5, dim * 0.5)
	var max_r := dim * 0.5
	for x in dim:
		for y in dim:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centro) / max_r
			var t := clampf(1.0 - d, 0.0, 1.0)
			var alpha := pow(t, 1.8) * 0.55
			img.set_pixel(x, y, Color(0.92, 0.70, 0.28, alpha))
	_tex_glow_radial_follaje = ImageTexture.create_from_image(img)
	return _tex_glow_radial_follaje

func _actualizar_burbuja_follaje(oculto: bool, altura_panel: float, off_l: float) -> void:
	if not is_instance_valid(_panel_propiedades) or not _panel_propiedades.get_parent():
		return
	if not is_instance_valid(_btn_burbuja_follaje):
		_btn_burbuja_follaje = Button.new()
		_btn_burbuja_follaje.name = "BtnBurbujaFollaje"
		_btn_burbuja_follaje.custom_minimum_size = Vector2(152, 56)
		_btn_burbuja_follaje.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_btn_burbuja_follaje.expand_icon = true
		_btn_burbuja_follaje.add_theme_constant_override("icon_max_width", 40)
		_btn_burbuja_follaje.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL)
		_btn_burbuja_follaje.add_theme_color_override("icon_hover_color", Color.WHITE)
		_btn_burbuja_follaje.add_theme_color_override("icon_pressed_color", COLOR_AMARILLO_SEL)
		_btn_burbuja_follaje.pressed.connect(_alternar_colapso_propiedades)
		_panel_propiedades.get_parent().add_child(_btn_burbuja_follaje)

	# Pestaña integrada al borde superior del panel (mismo cristal oscuro, sin borde inferior cuando está abierto)
	var sb_tab := StyleBoxFlat.new()
	sb_tab.bg_color = COLOR_PANEL
	sb_tab.border_color = Color(0.78, 0.81, 0.85, 0.30) if not oculto else Color(0.88, 0.68, 0.28, 0.72)
	sb_tab.border_width_left = 1
	sb_tab.border_width_top = 1
	sb_tab.border_width_right = 1
	sb_tab.border_width_bottom = 1 if oculto else 0
	sb_tab.corner_radius_top_left = 16
	sb_tab.corner_radius_top_right = 16
	sb_tab.corner_radius_bottom_left = 16 if oculto else 0
	sb_tab.corner_radius_bottom_right = 16 if oculto else 0
	sb_tab.content_margin_top = 2
	sb_tab.content_margin_bottom = 2
	var sb_tab_hov := sb_tab.duplicate() as StyleBoxFlat
	sb_tab_hov.bg_color = Color(0.11, 0.13, 0.16, 0.96)
	sb_tab_hov.border_color = Color(0.88, 0.68, 0.28, 0.80)
	_btn_burbuja_follaje.add_theme_stylebox_override("normal", sb_tab)
	_btn_burbuja_follaje.add_theme_stylebox_override("hover", sb_tab_hov)
	_btn_burbuja_follaje.add_theme_stylebox_override("pressed", sb_tab_hov)
	_btn_burbuja_follaje.add_theme_stylebox_override("focus", sb_tab)

	_btn_burbuja_follaje.visible = true
	_btn_burbuja_follaje.text = ""
	_btn_burbuja_follaje.icon = _cargar_icono_svg("dock_mostrar" if oculto else "dock_ocultar")
	_btn_burbuja_follaje.tooltip_text = "Mostrar panel" if oculto else "Ocultar panel"
	var vp_w: float = _contenedor_raiz.size.x if (is_instance_valid(_contenedor_raiz) and _contenedor_raiz.size.x > 100.0) else (get_viewport().get_visible_rect().size.x if get_viewport() else 1280.0)
	var centro_x: float = (off_l + (vp_w - 20.0)) * 0.5
	_btn_burbuja_follaje.anchor_left = 0.0
	_btn_burbuja_follaje.anchor_right = 0.0
	_btn_burbuja_follaje.anchor_top = 1.0
	_btn_burbuja_follaje.anchor_bottom = 1.0
	_btn_burbuja_follaje.offset_left = centro_x - 76.0
	_btn_burbuja_follaje.offset_right = centro_x + 76.0
	var target_top: float = -72.0 if oculto else (-16.0 - altura_panel - 54.0)
	if is_inside_tree():
		var tw_b := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_b.tween_property(_btn_burbuja_follaje, "offset_top", target_top, 0.24)
		tw_b.tween_property(_btn_burbuja_follaje, "offset_bottom", target_top + 56.0, 0.24)
	else:
		_btn_burbuja_follaje.offset_top = target_top
		_btn_burbuja_follaje.offset_bottom = target_top + 56.0

# E2. Pintar Follaje 3D (Dock Horizontal Estilo Automotive Glassmorphism - 2 Filas)
func _construir_vista_pintar_follaje() -> void:
	var vbox_fol := VBoxContainer.new()
	vbox_fol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_fol.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(vbox_fol)

	# ── FILA 1 (ARRIBA): CARRUSEL HORIZONTAL SIN BARRA DE SCROLL (SOLO IMÁGENES)
	var scroll_carr := ScrollContainer.new()
	scroll_carr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_carr.custom_minimum_size = Vector2(0, 198)
	scroll_carr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_carr.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_carr.follow_focus = false
	vbox_fol.add_child(scroll_carr)

	var hbox_carr := HBoxContainer.new()
	hbox_carr.add_theme_constant_override("separation", 14)
	scroll_carr.add_child(hbox_carr)
	if _follaje_scroll_x > 0:
		scroll_carr.set_deferred("scroll_horizontal", _follaje_scroll_x)

	for f_info in ControladorTerreno.FOLLAJE_CATALOGO:
		var fid: String = f_info["id"]
		var es_sel: bool = (fid == _follaje_pintura_activo)

		var card_f := PanelContainer.new()
		card_f.custom_minimum_size = Vector2(186, 186)
		card_f.mouse_filter = Control.MOUSE_FILTER_PASS
		_estilar_panel_glass(
			card_f,
			Color(0.12, 0.10, 0.07, 0.96) if es_sel else Color(0.09, 0.10, 0.12, 0.92),
			Color(0.88, 0.68, 0.28, 0.95) if es_sel else Color(0.78, 0.81, 0.85, 0.22),
			14.0,
			10.0
		)
		hbox_carr.add_child(card_f)

		if es_sel:
			var glow_bg := TextureRect.new()
			glow_bg.texture = _obtener_glow_radial_follaje()
			glow_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			glow_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glow_bg.stretch_mode = TextureRect.STRETCH_SCALE
			glow_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_f.add_child(glow_bg)

		var tex_c := TextureRect.new()
		tex_c.custom_minimum_size = Vector2(160, 160)
		tex_c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(str(f_info["tex"])):
			tex_c.texture = load(str(f_info["tex"])) as Texture2D
		card_f.add_child(tex_c)

		if es_sel:
			var chk_badge := Label.new()
			chk_badge.text = "✓"
			chk_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			chk_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			chk_badge.offset_left = -32.0
			chk_badge.offset_top = 6.0
			chk_badge.offset_right = -8.0
			chk_badge.offset_bottom = 32.0
			chk_badge.add_theme_font_size_override("font_size", 22)
			chk_badge.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			chk_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_f.add_child(chk_badge)

		# Botón nativo con filtro de desplazamiento: permite deslizar el ScrollContainer y siempre selecciona al tocar
		var btn_hit := Button.new()
		btn_hit.flat = true
		btn_hit.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn_hit.mouse_filter = Control.MOUSE_FILTER_PASS
		btn_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var drag_state := {"ini": Vector2.ZERO, "scroll_ini": 0}
		btn_hit.button_down.connect(func():
			drag_state["ini"] = get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			drag_state["scroll_ini"] = scroll_carr.scroll_horizontal
		)
		btn_hit.pressed.connect(func():
			var pos_fin := get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			var d_px: float = pos_fin.distance_to(drag_state["ini"])
			var d_sc: int = absi(scroll_carr.scroll_horizontal - int(drag_state["scroll_ini"]))
			if d_px < 24.0 and d_sc < 16:
				_follaje_scroll_x = scroll_carr.scroll_horizontal
				_follaje_pintura_activo = fid
				_escala_follaje = float(f_info.get("escala", 100.0))
				follaje_pintura_cambiado.emit(fid)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		card_f.add_child(btn_hit)

	# ── FILA 2 (ABAJO): 3 SLIDERS + TOGGLE UNIFICADO CON ICONOS ───────────────
	var hbox_bot := HBoxContainer.new()
	hbox_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_bot.add_theme_constant_override("separation", 12)
	vbox_fol.add_child(hbox_bot)

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb_track.set_corner_radius_all(10)
	sb_track.content_margin_top = 10
	sb_track.content_margin_bottom = 10

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(10)
	sb_fill.content_margin_top = 10
	sb_fill.content_margin_bottom = 10

	var tex_grab := _obtener_grabber_follaje()

	var crear_slider_dock := func(titulo: String, min_v: float, max_v: float, val_init: float, sufijo: String, step_v: float, cb: Callable) -> PanelContainer:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(200, 82)
		_estilar_panel_glass(p, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 12.0, 12.0)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		p.add_child(vb)
		var hb_l := HBoxContainer.new()
		vb.add_child(hb_l)
		var lt := Label.new()
		lt.text = titulo
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 17)
		lt.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lt.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lt)
		var lv := Label.new()
		lv.text = "%d%s" % [int(round(val_init)), sufijo]
		lv.add_theme_font_size_override("font_size", 19)
		lv.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lv.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lv)
		var sl := HSlider.new()
		sl.min_value = min_v
		sl.max_value = max_v
		sl.step = step_v
		sl.value = val_init
		sl.custom_minimum_size = Vector2(0, 36)
		sl.add_theme_stylebox_override("slider", sb_track)
		sl.add_theme_stylebox_override("grabber_area", sb_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl.add_theme_icon_override("grabber", tex_grab)
		sl.add_theme_icon_override("grabber_highlight", tex_grab)
		sl.value_changed.connect(func(v: float):
			lv.text = "%d%s" % [int(round(v)), sufijo]
			cb.call(v)
		)
		vb.add_child(sl)
		return p

	hbox_bot.add_child(crear_slider_dock.call("Tamaño del pincel", 3.0, 150.0, _radio_pincel, " m", 1.0, func(val: float):
		_radio_pincel = val
		radio_pincel_cambiado.emit(val)
	))
	hbox_bot.add_child(crear_slider_dock.call("Densidad de follaje", 10.0, 100.0, _densidad_follaje * 100.0, "%", 5.0, func(val: float):
		_densidad_follaje = val / 100.0
		densidad_follaje_cambiada.emit(_densidad_follaje)
	))
	hbox_bot.add_child(crear_slider_dock.call("Escala follaje", 40.0, 250.0, _escala_follaje, "%", 5.0, func(val: float):
		_escala_follaje = val
		escala_follaje_cambiada.emit(val)
	))

	# Selector unificado Pintar / Borrar solo con iconos y transición lateral
	var seg_ancho := 200.0
	var seg_alto := 82.0
	var seg_wrap := PanelContainer.new()
	seg_wrap.custom_minimum_size = Vector2(seg_ancho, seg_alto)
	_estilar_panel_glass(seg_wrap, Color(0.05, 0.06, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.24), 12.0, 6.0)
	hbox_bot.add_child(seg_wrap)

	var seg_stage := Control.new()
	seg_stage.custom_minimum_size = Vector2(seg_ancho - 12.0, seg_alto - 12.0)
	seg_wrap.add_child(seg_stage)

	var pill_ind := Panel.new()
	var pill_w := (seg_ancho - 16.0) * 0.5
	pill_ind.size = Vector2(pill_w, seg_alto - 14.0)
	var x_pintar := 1.0
	var x_borrar := pill_w + 3.0
	var sb_ind := StyleBoxFlat.new()
	sb_ind.bg_color = Color(0.78, 0.28, 0.26, 0.95) if _borrar_follaje_activo else Color(0.88, 0.68, 0.28, 0.94)
	sb_ind.set_corner_radius_all(9)
	pill_ind.add_theme_stylebox_override("panel", sb_ind)
	seg_stage.add_child(pill_ind)
	pill_ind.position = Vector2(x_borrar if _follaje_modo_previo else x_pintar, 1.0)
	if _follaje_modo_previo != _borrar_follaje_activo:
		var tw_ind := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_ind.tween_property(pill_ind, "position:x", x_borrar if _borrar_follaje_activo else x_pintar, 0.22)
		_follaje_modo_previo = _borrar_follaje_activo

	var hbox_seg_btns := HBoxContainer.new()
	hbox_seg_btns.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox_seg_btns.add_theme_constant_override("separation", 0)
	seg_stage.add_child(hbox_seg_btns)

	var ico_pintar := _cargar_icono_svg("terreno_pintar")
	if not ico_pintar:
		ico_pintar = _cargar_icono_svg("act_colocar")
	var ico_borrar := _cargar_icono_svg("act_demoler")

	for m_cfg in [
		{"borrar": false, "tip": "Pintar Follaje", "ico": ico_pintar},
		{"borrar": true, "tip": "Borrar Follaje", "ico": ico_borrar}
	]:
		var btn_md := Button.new()
		btn_md.text = ""
		btn_md.tooltip_text = m_cfg["tip"]
		btn_md.flat = true
		btn_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_md.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_md.icon = m_cfg["ico"]
		btn_md.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_md.expand_icon = true
		btn_md.add_theme_constant_override("icon_max_width", 52)
		var es_b: bool = bool(m_cfg["borrar"])
		var act_md: bool = (_borrar_follaje_activo == es_b)
		btn_md.modulate = Color.WHITE if act_md else Color(0.68, 0.72, 0.78, 0.75)
		btn_md.pressed.connect(func():
			if _borrar_follaje_activo == es_b:
				return
			_follaje_modo_previo = _borrar_follaje_activo
			_borrar_follaje_activo = es_b
			borrar_follaje_alternado.emit(es_b)
			var tw_go := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_go.tween_property(pill_ind, "position:x", x_borrar if es_b else x_pintar, 0.20)
			sb_ind.bg_color = Color(0.78, 0.28, 0.26, 0.95) if es_b else Color(0.88, 0.68, 0.28, 0.94)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_seg_btns.add_child(btn_md)

# F. Vías General (Dock Horizontal Estilo Automotive Glassmorphism)
func _construir_vista_vias_general(tipo_via: String) -> void:
	var vbox_vias := VBoxContainer.new()
	vbox_vias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_vias.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(vbox_vias)

	var es_trazo_via: bool = tipo_via in ["calle_1", "calle_2", "calle_3", "nacional", "avenida_4", "autopista_6", "doble_8", "adoquin", "recebo", "trocha", "ciclovia"]
	var es_cruce: bool = tipo_via in ["cruce_4", "cruce_t"]

	# Helper local para botones de calidad (Icono grande arriba + Texto claro abajo, sin emojis)
	var crear_btn_vias := func(texto: String, ico_nombre: String, activo: bool, ancho: float, alto: float, ico_w: int = 50) -> Button:
		var b := Button.new()
		b.text = texto
		b.custom_minimum_size = Vector2(ancho, alto)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 21)
		if _fuente_ui:
			b.add_theme_font_override("font", _fuente_ui)
		var ico := _cargar_icono_svg(ico_nombre)
		if ico:
			b.icon = ico
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", ico_w)
		_estilar_boton(
			b,
			Color(0.20, 0.16, 0.08, 0.95) if activo else Color(0.08, 0.09, 0.11, 0.86),
			COLOR_AMARILLO_SEL if activo else Color(0.78, 0.81, 0.85, 0.24),
			12.0,
			2 if activo else 1
		)
		var col_t := COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI
		b.add_theme_color_override("font_color", col_t)
		b.add_theme_color_override("icon_normal_color", col_t)
		b.add_theme_color_override("icon_hover_color", Color.WHITE)
		b.add_theme_color_override("icon_pressed_color", COLOR_AMARILLO_SEL)
		return b

	# Preparar estilo de slider grueso compartido con Follaje/Árboles
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb_track.set_corner_radius_all(10)
	sb_track.content_margin_top = 10
	sb_track.content_margin_bottom = 10

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(10)
	sb_fill.content_margin_top = 10
	sb_fill.content_margin_bottom = 10

	var tex_grab := _obtener_grabber_follaje()

	var crear_slider_vias := func(titulo: String, min_v: float, max_v: float, val_init: float, sufijo: String, step_v: float, cb: Callable) -> PanelContainer:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_FILL
		p.custom_minimum_size = Vector2(290, 96)
		_estilar_panel_glass(p, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 12.0, 12.0)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		p.add_child(vb)
		var hb_l := HBoxContainer.new()
		vb.add_child(hb_l)
		var lt := Label.new()
		lt.text = titulo
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 17)
		lt.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lt.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lt)
		var lv := Label.new()
		lv.text = "%.1f%s" % [val_init, sufijo]
		lv.add_theme_font_size_override("font_size", 19)
		lv.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lv.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lv)
		var sl := HSlider.new()
		sl.min_value = min_v
		sl.max_value = max_v
		sl.step = step_v
		sl.value = val_init
		sl.custom_minimum_size = Vector2(0, 36)
		sl.add_theme_stylebox_override("slider", sb_track)
		sl.add_theme_stylebox_override("grabber_area", sb_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl.add_theme_icon_override("grabber", tex_grab)
		sl.add_theme_icon_override("grabber_highlight", tex_grab)
		sl.value_changed.connect(func(v: float):
			lv.text = "%.1f%s" % [v, sufijo]
			cb.call(v)
		)
		vb.add_child(sl)
		return p

	if es_trazo_via:
		# ── FILA 1 (ARRIBA): VÍA ACTIVA + TOGGLE CURVA/RECTA + SEPARADOR + ÁNGULO
		var scroll_top := ScrollContainer.new()
		scroll_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_top.custom_minimum_size = Vector2(0, 118)
		scroll_top.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		scroll_top.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll_top.follow_focus = false
		vbox_vias.add_child(scroll_top)

		var hbox_top := HBoxContainer.new()
		hbox_top.add_theme_constant_override("separation", 12)
		hbox_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_top.add_child(hbox_top)

		# Selector unificado animado Curva / Recta con iconos SVG grandes
		var seg_w := 276.0
		var seg_h := 110.0
		var seg_wrap := PanelContainer.new()
		seg_wrap.custom_minimum_size = Vector2(seg_w, seg_h)
		_estilar_panel_glass(seg_wrap, Color(0.05, 0.06, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.24), 12.0, 6.0)
		hbox_top.add_child(seg_wrap)

		var seg_stage := Control.new()
		seg_stage.custom_minimum_size = Vector2(seg_w - 12.0, seg_h - 12.0)
		seg_wrap.add_child(seg_stage)

		var pill_ind := Panel.new()
		var pill_w := (seg_w - 16.0) * 0.5
		pill_ind.size = Vector2(pill_w, seg_h - 14.0)
		var x_curva := 1.0
		var x_recta := pill_w + 3.0
		var sb_ind := StyleBoxFlat.new()
		sb_ind.bg_color = Color(0.88, 0.68, 0.28, 0.94)
		sb_ind.set_corner_radius_all(9)
		pill_ind.add_theme_stylebox_override("panel", sb_ind)
		seg_stage.add_child(pill_ind)
		pill_ind.position = Vector2(x_recta if _via_modo_previo else x_curva, 1.0)
		if _via_modo_previo != _via_modo_recto_ui:
			var tw_ind := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_ind.tween_property(pill_ind, "position:x", x_recta if _via_modo_recto_ui else x_curva, 0.22)
			_via_modo_previo = _via_modo_recto_ui

		var hbox_seg := HBoxContainer.new()
		hbox_seg.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox_seg.add_theme_constant_override("separation", 0)
		seg_stage.add_child(hbox_seg)

		for m_cfg in [
			{"recta": false, "nom": "Curva", "ico": "via_modo_curva"},
			{"recta": true, "nom": "Recta", "ico": "via_modo_recta"}
		]:
			var btn_m := Button.new()
			btn_m.text = m_cfg["nom"]
			btn_m.flat = true
			btn_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn_m.icon = _cargar_icono_svg(m_cfg["ico"])
			btn_m.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn_m.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn_m.expand_icon = true
			btn_m.add_theme_constant_override("icon_max_width", 50)
			btn_m.add_theme_font_size_override("font_size", 21)
			if _fuente_ui: btn_m.add_theme_font_override("font", _fuente_ui)
			var es_r: bool = bool(m_cfg["recta"])
			var act_m: bool = (_via_modo_recto_ui == es_r)
			btn_m.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL if act_m else COLOR_TEXTO_PRI)
			btn_m.add_theme_color_override("icon_normal_color", COLOR_FONDO_PRINCIPAL if act_m else COLOR_TEXTO_PRI)
			btn_m.pressed.connect(func():
				if _via_modo_recto_ui == es_r:
					return
				_via_modo_previo = _via_modo_recto_ui
				_via_modo_recto_ui = es_r
				via_modo_recto_cambiado.emit(es_r)
				var tw_go := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw_go.tween_property(pill_ind, "position:x", x_recta if es_r else x_curva, 0.20)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hbox_seg.add_child(btn_m)

		# Separador Central + tipos con iconos SVG grandes
		var sep_activo: bool = (_via_separador_ui > 0)
		var btn_toggle_sep: Button = crear_btn_vias.call("Separador", "via_separador", sep_activo, 152.0, 110.0, 50)
		btn_toggle_sep.tooltip_text = "Activar o quitar separador central"
		btn_toggle_sep.pressed.connect(func():
			_via_separador_ui = 1 if _via_separador_ui == 0 else 0
			via_separador_cambiado.emit(_via_separador_ui)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_top.add_child(btn_toggle_sep)

		if sep_activo:
			for op_s in [
				{"id": 1, "nom": "Verde", "ico": "via_sep_verde"},
				{"id": 2, "nom": "Jersey", "ico": "via_sep_jersey"},
				{"id": 3, "nom": "Concreto", "ico": "via_sep_concreto"}
			]:
				var sid: int = op_s["id"]
				var act_s := (_via_separador_ui == sid)
				var btn_sp: Button = crear_btn_vias.call(op_s["nom"], op_s["ico"], act_s, 134.0, 110.0, 48)
				btn_sp.pressed.connect(func():
					_via_separador_ui = sid
					via_separador_cambiado.emit(sid)
					_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
				)
				hbox_top.add_child(btn_sp)

		# Snap Ángulo 45°/90°
		var btn_snap_ang: Button = crear_btn_vias.call("45° / 90°", "via_snap_angulo", _via_snap_angulo_ui, 140.0, 110.0, 50)
		btn_snap_ang.tooltip_text = "Alinear trazo a ángulos de 45° / 90°"
		btn_snap_ang.pressed.connect(func():
			_via_snap_angulo_ui = not _via_snap_angulo_ui
			via_snap_angulo_cambiado.emit(_via_snap_angulo_ui)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_top.add_child(btn_snap_ang)

		# Espaciador flexible: ancla "Adaptar Terreno" al extremo derecho del panel
		var esp_der := Control.new()
		esp_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		esp_der.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_top.add_child(esp_der)

		# Checkbox grande: Adaptar Terreno (no aplica en Trocha ni Arena: siempre adaptan el terreno)
		var es_via_terreno_natural := (_superficie_via_sel in [6, 8]) or (_subherramienta_activa in ["trocha", "trocha_rural"])
		var btn_adaptar := Button.new()
		btn_adaptar.visible = not es_via_terreno_natural
		btn_adaptar.custom_minimum_size = Vector2(258, 110)
		btn_adaptar.tooltip_text = "Activo: adapta el terreno a la vía. Desactivado: crea pilares de puente."
		_estilar_boton(
			btn_adaptar,
			Color(0.20, 0.16, 0.08, 0.95) if _auto_nivelar_vias_activo else Color(0.08, 0.09, 0.11, 0.88),
			COLOR_AMARILLO_SEL if _auto_nivelar_vias_activo else Color(0.78, 0.81, 0.85, 0.28),
			12.0,
			2 if _auto_nivelar_vias_activo else 1
		)
		var hb_ad := HBoxContainer.new()
		hb_ad.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb_ad.alignment = BoxContainer.ALIGNMENT_CENTER
		hb_ad.add_theme_constant_override("separation", 12)
		hb_ad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_adaptar.add_child(hb_ad)

		var box_chk := Panel.new()
		box_chk.custom_minimum_size = Vector2(36, 36)
		box_chk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box_chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb_chk := StyleBoxFlat.new()
		sb_chk.bg_color = COLOR_AMARILLO_SEL if _auto_nivelar_vias_activo else Color(0.05, 0.06, 0.08, 0.95)
		sb_chk.border_color = COLOR_AMARILLO_SEL if _auto_nivelar_vias_activo else Color(0.78, 0.81, 0.85, 0.45)
		sb_chk.set_border_width_all(2)
		sb_chk.set_corner_radius_all(8)
		box_chk.add_theme_stylebox_override("panel", sb_chk)
		hb_ad.add_child(box_chk)

		if _auto_nivelar_vias_activo:
			var lbl_tick := Label.new()
			lbl_tick.text = "✓"
			lbl_tick.set_anchors_preset(Control.PRESET_FULL_RECT)
			lbl_tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_tick.add_theme_font_size_override("font_size", 24)
			lbl_tick.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
			lbl_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box_chk.add_child(lbl_tick)

		var lbl_ad_t := Label.new()
		lbl_ad_t.text = "Adaptar Terreno"
		lbl_ad_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_ad_t.add_theme_font_size_override("font_size", 25)
		lbl_ad_t.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _auto_nivelar_vias_activo else COLOR_TEXTO_PRI)
		lbl_ad_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui: lbl_ad_t.add_theme_font_override("font", _fuente_ui)
		hb_ad.add_child(lbl_ad_t)

		btn_adaptar.pressed.connect(func():
			_auto_nivelar_vias_activo = not _auto_nivelar_vias_activo
			auto_nivelar_vias_alternado.emit(_auto_nivelar_vias_activo)
			_actualizar_estilo_botones_herramientas()
			mostrar_notificacion("Adaptar terreno: ACTIVADO" if _auto_nivelar_vias_activo else "Adaptar terreno: DESACTIVADO (creará pilares)")
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_top.add_child(btn_adaptar)

		# Botón Demoler (tramo A -> B) al lado derecho de Adaptar Terreno
		var demoler_via_act: bool = (_subherramienta_activa == "demoler")
		var btn_demoler := Button.new()
		btn_demoler.custom_minimum_size = Vector2(182, 110)
		btn_demoler.tooltip_text = "Demoler tramo de vía seleccionando Punto A y Punto B."
		_estilar_boton(
			btn_demoler,
			Color(0.28, 0.10, 0.10, 0.96) if demoler_via_act else Color(0.08, 0.09, 0.11, 0.88),
			COLOR_CRIMSON_SALIR if demoler_via_act else Color(0.78, 0.28, 0.26, 0.45),
			12.0,
			2 if demoler_via_act else 1
		)
		var hb_dem := HBoxContainer.new()
		hb_dem.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb_dem.alignment = BoxContainer.ALIGNMENT_CENTER
		hb_dem.add_theme_constant_override("separation", 10)
		hb_dem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_demoler.add_child(hb_dem)

		var ico_dem_tex := _cargar_icono_svg("act_demoler")
		if ico_dem_tex:
			var tr_dem := TextureRect.new()
			tr_dem.texture = ico_dem_tex
			tr_dem.custom_minimum_size = Vector2(34, 34)
			tr_dem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr_dem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr_dem.modulate = Color(1.0, 0.55, 0.52, 1.0) if demoler_via_act else COLOR_TEXTO_PRI
			tr_dem.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_dem.add_child(tr_dem)

		var lbl_dem_t := Label.new()
		lbl_dem_t.text = "Demoler"
		lbl_dem_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_dem_t.add_theme_font_size_override("font_size", 24)
		lbl_dem_t.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0) if demoler_via_act else COLOR_TEXTO_PRI)
		lbl_dem_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui: lbl_dem_t.add_theme_font_override("font", _fuente_ui)
		hb_dem.add_child(lbl_dem_t)

		btn_demoler.pressed.connect(_alternar_demoler_vias)
		hbox_top.add_child(btn_demoler)

		# ── FILA 2 (ABAJO): SLIDER LARGO DE ELEVACIÓN (-15m a +45m, 0m al 25%) + SUELO + FINALIZAR
		var hbox_bot := HBoxContainer.new()
		hbox_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_bot.add_theme_constant_override("separation", 12)
		vbox_vias.add_child(hbox_bot)

		var card_elev := PanelContainer.new()
		card_elev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_elev.custom_minimum_size = Vector2(360, 96)
		_estilar_panel_glass(card_elev, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 12.0, 14.0)
		hbox_bot.add_child(card_elev)

		var vb_elev := VBoxContainer.new()
		vb_elev.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_elev.add_theme_constant_override("separation", 8)
		card_elev.add_child(vb_elev)

		var hb_elev_lbl := HBoxContainer.new()
		vb_elev.add_child(hb_elev_lbl)

		var lt_elev := Label.new()
		lt_elev.text = "Altura / Elevación de Vía"
		lt_elev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt_elev.add_theme_font_size_override("font_size", 23)
		lt_elev.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lt_elev.add_theme_font_override("font", _fuente_ui)
		hb_elev_lbl.add_child(lt_elev)

		var fmt_elev := func(v: float) -> String:
			if absf(v) < 0.05:
				return "0.0 m (Suelo)"
			elif v > 0.0:
				return "+%.1f m (Puente)" % v
			return "%.1f m (Bajo tierra)" % v

		var lv_elev := Label.new()
		lv_elev.text = fmt_elev.call(_elevacion_via_ui)
		lv_elev.add_theme_font_size_override("font_size", 24)
		lv_elev.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lv_elev.add_theme_font_override("font", _fuente_ui)
		hb_elev_lbl.add_child(lv_elev)

		var sl_elev := HSlider.new()
		sl_elev.min_value = -15.0
		sl_elev.max_value = 45.0
		sl_elev.step = 0.5
		sl_elev.value = clampf(_elevacion_via_ui, -15.0, 45.0)
		sl_elev.custom_minimum_size = Vector2(0, 38)
		sl_elev.add_theme_stylebox_override("slider", sb_track)
		sl_elev.add_theme_stylebox_override("grabber_area", sb_fill)
		sl_elev.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl_elev.add_theme_icon_override("grabber", tex_grab)
		sl_elev.add_theme_icon_override("grabber_highlight", tex_grab)
		sl_elev.value_changed.connect(func(v: float):
			lv_elev.text = fmt_elev.call(v)
			if absf(v) < 0.05:
				_elevacion_via_ui = 0.0
				via_elevacion_reset_solicitada.emit()
			else:
				var delta_v: float = v - _elevacion_via_ui
				_elevacion_via_ui = v
				if absf(delta_v) >= 0.01:
					via_elevacion_paso_solicitada.emit(delta_v)
		)
		vb_elev.add_child(sl_elev)

		var btn_suelo: Button = crear_btn_vias.call("Suelo", "via_elev_suelo", absf(_elevacion_via_ui) < 0.05, 132.0, 96.0, 46)
		btn_suelo.tooltip_text = "Volver la carretera al nivel del suelo (0 m)"
		btn_suelo.pressed.connect(func():
			_elevacion_via_ui = 0.0
			sl_elev.value = 0.0
			lv_elev.text = fmt_elev.call(0.0)
			via_elevacion_reset_solicitada.emit()
		)
		hbox_bot.add_child(btn_suelo)

		var btn_terminar := Button.new()
		btn_terminar.text = "Finalizar Tramo"
		btn_terminar.tooltip_text = "Terminar el tramo actual de carretera"
		btn_terminar.custom_minimum_size = Vector2(216, 96)
		btn_terminar.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_terminar.icon = _cargar_icono_svg("act_aplicar")
		btn_terminar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_terminar.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn_terminar.expand_icon = true
		btn_terminar.add_theme_constant_override("icon_max_width", 44)
		btn_terminar.add_theme_font_size_override("font_size", 21)
		var sb_fin := StyleBoxFlat.new()
		sb_fin.bg_color = Color(0.08, 0.22, 0.14, 0.95)
		sb_fin.border_color = Color(0.28, 0.88, 0.52, 0.92)
		sb_fin.set_border_width_all(2)
		sb_fin.set_corner_radius_all(14)
		sb_fin.shadow_color = Color(0.20, 0.85, 0.45, 0.28)
		sb_fin.shadow_size = 8
		sb_fin.content_margin_left = 14
		sb_fin.content_margin_right = 14
		sb_fin.content_margin_top = 10
		sb_fin.content_margin_bottom = 8
		var sb_fin_hov := sb_fin.duplicate() as StyleBoxFlat
		sb_fin_hov.bg_color = Color(0.12, 0.30, 0.19, 0.98)
		btn_terminar.add_theme_stylebox_override("normal", sb_fin)
		btn_terminar.add_theme_stylebox_override("hover", sb_fin_hov)
		btn_terminar.add_theme_stylebox_override("pressed", sb_fin_hov)
		btn_terminar.add_theme_stylebox_override("focus", sb_fin)
		btn_terminar.add_theme_color_override("font_color", Color(0.88, 0.99, 0.92))
		btn_terminar.add_theme_color_override("icon_normal_color", Color(0.38, 0.95, 0.58))
		btn_terminar.add_theme_color_override("icon_hover_color", Color.WHITE)
		if _fuente_ui: btn_terminar.add_theme_font_override("font", _fuente_ui)
		btn_terminar.pressed.connect(func(): terminar_tramo_via_solicitado.emit())
		hbox_bot.add_child(btn_terminar)
	else:
		# ── VISTA MINIMALISTA EN MODO CREACIÓN DE ROTONDA (los controles completos viven solo en el panel de edición)
		if tipo_via == "rotonda":
			var card_rot_min := PanelContainer.new()
			card_rot_min.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card_rot_min.custom_minimum_size = Vector2(360, 72)
			_estilar_panel_glass(card_rot_min, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
			var lbl_rot_min := Label.new()
			lbl_rot_min.text = "ROTONDA PROCEDURAL  ·  Ubica la vista previa y pulsa '+ ROTONDA'. Toca una rotonda existente para editarla."
			lbl_rot_min.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_rot_min.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_rot_min.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_rot_min.add_theme_font_size_override("font_size", 21)
			lbl_rot_min.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			if _fuente_ui:
				lbl_rot_min.add_theme_font_override("font", _fuente_ui)
			card_rot_min.add_child(lbl_rot_min)
			vbox_vias.add_child(card_rot_min)
			return

		# ── VISTA COMPACTA HORIZONTAL PARA CRUCE / CONECTAR / NIVELAR / DIVIDIR
		var hbox_misc := HBoxContainer.new()
		hbox_misc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_misc.add_theme_constant_override("separation", 12)
		vbox_vias.add_child(hbox_misc)

		var card_info := PanelContainer.new()
		card_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_info.custom_minimum_size = Vector2(240, 106)
		_estilar_panel_glass(
			card_info,
			Color(0.14, 0.08, 0.09, 0.92) if tipo_via == "demoler" else Color(0.09, 0.10, 0.12, 0.92),
			Color(0.78, 0.28, 0.26, 0.48) if tipo_via == "demoler" else COLOR_BORDE,
			12.0,
			14.0
		)
		if tipo_via == "demoler":
			var vb_info := VBoxContainer.new()
			vb_info.alignment = BoxContainer.ALIGNMENT_CENTER
			vb_info.add_theme_constant_override("separation", 4)
			card_info.add_child(vb_info)

			var lbl_tit_dem := Label.new()
			lbl_tit_dem.text = "DEMOLER TRAMO · A → B"
			lbl_tit_dem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_tit_dem.add_theme_font_size_override("font_size", 24)
			lbl_tit_dem.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
			if _fuente_moderniz:
				lbl_tit_dem.add_theme_font_override("font", _fuente_moderniz)
			elif _fuente_ui:
				lbl_tit_dem.add_theme_font_override("font", _fuente_ui)
			vb_info.add_child(lbl_tit_dem)

			var lbl_sub_dem := Label.new()
			lbl_sub_dem.text = "Toca el Punto A y el Punto B de la vía para seleccionarla."
			lbl_sub_dem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_sub_dem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_sub_dem.add_theme_font_size_override("font_size", 23)
			lbl_sub_dem.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			if _fuente_ui:
				lbl_sub_dem.add_theme_font_override("font", _fuente_ui)
			vb_info.add_child(lbl_sub_dem)
		else:
			var lbl_desc := Label.new()
			if es_cruce:
				lbl_desc.text = "Ubica la vista previa del cruce y pulsa '＋ CRUCE'."
			elif tipo_via == "dividir":
				lbl_desc.text = "Toca un tramo de vía existente para insertar un nodo."
			elif tipo_via == "conectar":
				lbl_desc.text = "Toca dos extremos de vía para unirlos automáticamente."
			elif tipo_via == "reductor_velocidad":
				lbl_desc.text = "Toca cualquier carretera para instalar el policía acostado 3D realista."
			elif tipo_via == "nivelar":
				lbl_desc.text = "Ajusta el terreno bajo todas las carreteras."
			else:
				lbl_desc.text = "Herramienta vial activa."
			lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_desc.add_theme_font_size_override("font_size", 24)
			lbl_desc.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			if _fuente_ui: lbl_desc.add_theme_font_override("font", _fuente_ui)
			card_info.add_child(lbl_desc)
		hbox_misc.add_child(card_info)

		if es_cruce:
			var btn_rotar_cruce: Button = crear_btn_vias.call("Rotar 45°", "act_rotar", false, 180.0, 106.0, 48)
			btn_rotar_cruce.pressed.connect(func(): rotar_objeto_solicitado.emit())
			hbox_misc.add_child(btn_rotar_cruce)
		elif tipo_via == "conectar":
			var btn_conectar: Button = crear_btn_vias.call("Conectar", "via_conectar", true, 180.0, 106.0, 48)
			btn_conectar.pressed.connect(func(): conectar_vias_solicitado.emit())
			hbox_misc.add_child(btn_conectar)
		elif tipo_via == "reductor_velocidad":
			var btn_quitar_red: Button = crear_btn_vias.call("Quitar cercano", "act_demoler", false, 196.0, 106.0, 44)
			btn_quitar_red.tooltip_text = "Elimina el policía acostado más cercano al cursor."
			btn_quitar_red.pressed.connect(func(): quitar_reductor_solicitado.emit())
			hbox_misc.add_child(btn_quitar_red)
		elif tipo_via == "nivelar":
			hbox_misc.add_child(crear_slider_vias.call("Altura de puente", 1.5, 10.0, _umbral_puente_vias, " m", 0.5, func(v: float):
				_umbral_puente_vias = v
				umbral_altura_puente_cambiado.emit(v)
			))
			var btn_nivelar: Button = crear_btn_vias.call("Nivelar", "act_nivelar", true, 180.0, 106.0, 48)
			btn_nivelar.pressed.connect(func(): nivelar_terreno_vias_solicitado.emit())
			hbox_misc.add_child(btn_nivelar)
		elif tipo_via == "demoler":
			var btn_cancelar_dem := Button.new()
			btn_cancelar_dem.custom_minimum_size = Vector2(182, 106)
			btn_cancelar_dem.tooltip_text = "Cancelar demolición y volver a la herramienta anterior."
			_estilar_boton(
				btn_cancelar_dem,
				Color(0.28, 0.10, 0.10, 0.96),
				COLOR_CRIMSON_SALIR,
				12.0,
				2
			)
			var hb_canc := HBoxContainer.new()
			hb_canc.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb_canc.alignment = BoxContainer.ALIGNMENT_CENTER
			hb_canc.add_theme_constant_override("separation", 10)
			hb_canc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_cancelar_dem.add_child(hb_canc)

			var lbl_x := Label.new()
			lbl_x.text = "✕"
			lbl_x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_x.add_theme_font_size_override("font_size", 24)
			lbl_x.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
			lbl_x.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_canc.add_child(lbl_x)

			var lbl_canc := Label.new()
			lbl_canc.text = "Cancelar"
			lbl_canc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_canc.add_theme_font_size_override("font_size", 24)
			lbl_canc.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
			lbl_canc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _fuente_ui: lbl_canc.add_theme_font_override("font", _fuente_ui)
			hb_canc.add_child(lbl_canc)

			btn_cancelar_dem.pressed.connect(_alternar_demoler_vias)
			hbox_misc.add_child(btn_cancelar_dem)

# G. Ciudad (Panel Horizontal Inferior estilo Vías + Carrusel Táctil)
func _alternar_demoler_ciudad() -> void:
	_modo_demolicion_activo = not _modo_demolicion_activo
	demolicion_alternada.emit(_modo_demolicion_activo)
	_actualizar_estilo_botones_herramientas()
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func _crear_boton_accion_ciudad(texto: String, ico_nombre: String, activo: bool, cb: Callable, min_w: float = 158.0) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(min_w, 96)
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 24)
	var ico := _cargar_icono_svg(ico_nombre)
	if ico:
		btn.icon = ico
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 42)
	var col_t := COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI
	_estilar_boton(
		btn,
		Color(0.20, 0.16, 0.08, 0.95) if activo else Color(0.08, 0.09, 0.11, 0.88),
		COLOR_AMARILLO_SEL if activo else Color(0.78, 0.81, 0.85, 0.28),
		12.0,
		2 if activo else 1
	)
	btn.add_theme_color_override("font_color", col_t)
	btn.add_theme_color_override("icon_normal_color", col_t)
	if _fuente_ui:
		btn.add_theme_font_override("font", _fuente_ui)
	btn.pressed.connect(cb)
	return btn

func _construir_vista_ciudad() -> void:
	var vbox_c := VBoxContainer.new()
	vbox_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_c.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(vbox_c)

	# ── FILA 1 (ARRIBA): ACCIONES RÁPIDAS + ESPACIADOR + DEMOLER ──
	var hbox_top := HBoxContainer.new()
	hbox_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_top.add_theme_constant_override("separation", 10)
	vbox_c.add_child(hbox_top)

	hbox_top.add_child(_crear_boton_accion_ciudad("Snap Vía", "via_conectar", _snap_via_ciudad_ui, func():
		_snap_via_ciudad_ui = not _snap_via_ciudad_ui
		snap_via_ciudad_alternado.emit(_snap_via_ciudad_ui)
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	, 152.0))

	hbox_top.add_child(_crear_boton_accion_ciudad("Rotar 45°", "act_rotar", false, func():
		rotar_objeto_solicitado.emit()
	, 154.0))

	hbox_top.add_child(_crear_boton_accion_ciudad("Pipeta", "ciudad_pipeta", false, func():
		pipeta_solicitada.emit()
	, 140.0))

	hbox_top.add_child(_crear_boton_accion_ciudad("Crear Casa", "ciudad_modular", _id_item_activo == "casa_modular", func():
		_id_item_activo = "casa_modular"
		disenador_casa_solicitado.emit(false)
	, 168.0))

	var esp_der := Control.new()
	esp_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esp_der.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_top.add_child(esp_der)

	var btn_demoler := Button.new()
	btn_demoler.custom_minimum_size = Vector2(190, 96)
	btn_demoler.tooltip_text = "Demoler construcciones tocándolas en el mapa."
	_estilar_boton(
		btn_demoler,
		Color(0.28, 0.10, 0.10, 0.96) if _modo_demolicion_activo else Color(0.08, 0.09, 0.11, 0.88),
		COLOR_CRIMSON_SALIR if _modo_demolicion_activo else Color(0.78, 0.28, 0.26, 0.45),
		12.0,
		2 if _modo_demolicion_activo else 1
	)
	var hb_dem := HBoxContainer.new()
	hb_dem.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb_dem.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_dem.add_theme_constant_override("separation", 10)
	hb_dem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_demoler.add_child(hb_dem)

	var ico_dem_tex := _cargar_icono_svg("act_demoler")
	if ico_dem_tex:
		var tr_dem := TextureRect.new()
		tr_dem.texture = ico_dem_tex
		tr_dem.custom_minimum_size = Vector2(36, 36)
		tr_dem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_dem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_dem.modulate = Color(1.0, 0.55, 0.52, 1.0) if _modo_demolicion_activo else COLOR_TEXTO_PRI
		tr_dem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb_dem.add_child(tr_dem)

	var lbl_dem_t := Label.new()
	lbl_dem_t.text = "Demoler"
	lbl_dem_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_dem_t.add_theme_font_size_override("font_size", 26)
	lbl_dem_t.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0) if _modo_demolicion_activo else COLOR_TEXTO_PRI)
	lbl_dem_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fuente_ui: lbl_dem_t.add_theme_font_override("font", _fuente_ui)
	hb_dem.add_child(lbl_dem_t)

	btn_demoler.pressed.connect(_alternar_demoler_ciudad)
	hbox_top.add_child(btn_demoler)

	# ── FILA 2 (ABAJO): MODO DEMOLER / AUTO-CASAS / ZONIFICAR / CARRUSEL DE MODELOS ──
	if _modo_demolicion_activo:
		var hbox_dem_info := HBoxContainer.new()
		hbox_dem_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_dem_info.add_theme_constant_override("separation", 12)
		vbox_c.add_child(hbox_dem_info)

		var card_dem := PanelContainer.new()
		card_dem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_dem.custom_minimum_size = Vector2(240, 106)
		_estilar_panel_glass(card_dem, Color(0.14, 0.08, 0.09, 0.92), Color(0.78, 0.28, 0.26, 0.48), 12.0, 14.0)
		var vb_dem := VBoxContainer.new()
		vb_dem.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_dem.add_theme_constant_override("separation", 4)
		card_dem.add_child(vb_dem)

		var lbl_t_dem := Label.new()
		lbl_t_dem.text = "DEMOLER CONSTRUCCIÓN"
		lbl_t_dem.add_theme_font_size_override("font_size", 24)
		lbl_t_dem.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
		if _fuente_moderniz:
			lbl_t_dem.add_theme_font_override("font", _fuente_moderniz)
		elif _fuente_ui:
			lbl_t_dem.add_theme_font_override("font", _fuente_ui)
		vb_dem.add_child(lbl_t_dem)

		var lbl_s_dem := Label.new()
		lbl_s_dem.text = "Toca cualquier edificio o zona del mapa para demolerlo."
		lbl_s_dem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_s_dem.add_theme_font_size_override("font_size", 23)
		lbl_s_dem.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lbl_s_dem.add_theme_font_override("font", _fuente_ui)
		vb_dem.add_child(lbl_s_dem)
		hbox_dem_info.add_child(card_dem)

		var btn_canc_c := Button.new()
		btn_canc_c.custom_minimum_size = Vector2(182, 106)
		btn_canc_c.tooltip_text = "Cancelar demolición y volver a construir."
		_estilar_boton(btn_canc_c, Color(0.28, 0.10, 0.10, 0.96), COLOR_CRIMSON_SALIR, 12.0, 2)
		var hb_canc_c := HBoxContainer.new()
		hb_canc_c.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb_canc_c.alignment = BoxContainer.ALIGNMENT_CENTER
		hb_canc_c.add_theme_constant_override("separation", 10)
		hb_canc_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_canc_c.add_child(hb_canc_c)
		var lbl_xc := Label.new()
		lbl_xc.text = "✕"
		lbl_xc.add_theme_font_size_override("font_size", 24)
		lbl_xc.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
		lbl_xc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb_canc_c.add_child(lbl_xc)
		var lbl_cc := Label.new()
		lbl_cc.text = "Cancelar"
		lbl_cc.add_theme_font_size_override("font_size", 24)
		lbl_cc.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58, 1.0))
		lbl_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui: lbl_cc.add_theme_font_override("font", _fuente_ui)
		hb_canc_c.add_child(lbl_cc)
		btn_canc_c.pressed.connect(_alternar_demoler_ciudad)
		hbox_dem_info.add_child(btn_canc_c)
		return

	if _subherramienta_activa == "auto_casas":
		var hbox_ac := HBoxContainer.new()
		hbox_ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_ac.add_theme_constant_override("separation", 10)
		vbox_c.add_child(hbox_ac)

		var card_sec := PanelContainer.new()
		card_sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_estilar_panel_glass(card_sec, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 10.0)
		hbox_ac.add_child(card_sec)
		var hb_sec := HBoxContainer.new()
		hb_sec.add_theme_constant_override("separation", 6)
		card_sec.add_child(hb_sec)
		for sec_it in [
			{"id": "01_Residencial", "nom": "Casas"},
			{"id": "modulares", "nom": "Modulares"},
			{"id": "02_Comercial", "nom": "Comercio"},
			{"id": "03_Industrial_Logistica", "nom": "Industria"},
			{"id": "04_Servicios_Publicos", "nom": "Servicios"}
		]:
			var bs := Button.new()
			bs.text = sec_it["nom"]
			bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bs.custom_minimum_size = Vector2(0, 68)
			bs.add_theme_font_size_override("font_size", 22)
			var sid := str(sec_it["id"])
			var act_s := (_auto_casas_seccion_ui == sid)
			_estilar_boton(bs, Color(0.20, 0.16, 0.08, 0.95) if act_s else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_s else COLOR_BORDE, 10.0, 2 if act_s else 1)
			bs.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_s else COLOR_TEXTO_PRI)
			if _fuente_ui: bs.add_theme_font_override("font", _fuente_ui)
			bs.pressed.connect(func():
				_auto_casas_seccion_ui = sid
				auto_casas_seccion_cambiada.emit(sid)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hb_sec.add_child(bs)

		for m_it in [{"id": "pincel", "nom": "Pincel"}, {"id": "via", "nom": "Borde Vía"}, {"id": "cuadra", "nom": "Cuadra"}]:
			var bm := Button.new()
			bm.text = m_it["nom"]
			bm.custom_minimum_size = Vector2(138, 84)
			bm.add_theme_font_size_override("font_size", 23)
			var mid := str(m_it["id"])
			var act_m := (_auto_casas_modo_ui == mid)
			_estilar_boton(bm, Color(0.20, 0.16, 0.08, 0.95) if act_m else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_m else COLOR_BORDE, 10.0, 2 if act_m else 1)
			bm.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_m else COLOR_TEXTO_PRI)
			if _fuente_ui: bm.add_theme_font_override("font", _fuente_ui)
			bm.pressed.connect(func():
				_auto_casas_modo_ui = mid
				auto_casas_modo_cambiado.emit(mid)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hbox_ac.add_child(bm)
		return

	if _subherramienta_activa == "zonificar":
		var hbox_z := HBoxContainer.new()
		hbox_z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_z.add_theme_constant_override("separation", 8)
		vbox_c.add_child(hbox_z)
		for z_it in [
			{"id": 1, "nom": "Residencial"},
			{"id": 5, "nom": "Modulares"},
			{"id": 2, "nom": "Comercial"},
			{"id": 3, "nom": "Industrial"},
			{"id": 4, "nom": "Mixto"},
			{"id": 0, "nom": "Quitar"}
		]:
			var bz := Button.new()
			bz.text = z_it["nom"]
			bz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bz.custom_minimum_size = Vector2(0, 84)
			bz.add_theme_font_size_override("font_size", 22)
			var zid := int(z_it["id"])
			var act_z := (_zona_tipo_ui == zid)
			_estilar_boton(bz, Color(0.20, 0.16, 0.08, 0.95) if act_z else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_z else COLOR_BORDE, 10.0, 2 if act_z else 1)
			bz.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_z else COLOR_TEXTO_PRI)
			if _fuente_ui: bz.add_theme_font_override("font", _fuente_ui)
			bz.pressed.connect(func():
				_zona_tipo_ui = zid
				zona_tipo_cambiado.emit(zid)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hbox_z.add_child(bz)

		var b_des := Button.new()
		b_des.text = "Desarrollar"
		b_des.custom_minimum_size = Vector2(168, 84)
		b_des.add_theme_font_size_override("font_size", 24)
		_estilar_boton(b_des, Color(0.14, 0.56, 0.30, 0.95), Color(0.35, 0.90, 0.52, 0.95), 10.0)
		b_des.add_theme_color_override("font_color", Color.WHITE)
		if _fuente_ui: b_des.add_theme_font_override("font", _fuente_ui)
		b_des.pressed.connect(func(): zona_desarrollar_solicitado.emit())
		hbox_z.add_child(b_des)

		var b_cl := Button.new()
		b_cl.text = "Limpiar"
		b_cl.custom_minimum_size = Vector2(140, 84)
		b_cl.add_theme_font_size_override("font_size", 24)
		_estilar_boton(b_cl, COLOR_CRIMSON_SALIR, COLOR_BORDE, 10.0)
		b_cl.add_theme_color_override("font_color", Color.WHITE)
		if _fuente_ui: b_cl.add_theme_font_override("font", _fuente_ui)
		b_cl.pressed.connect(func(): zona_limpiar_solicitado.emit())
		hbox_z.add_child(b_cl)
		return

	CargadorBiblioteca.inicializar()
	var items_raw := CargadorBiblioteca.obtener_items_filtrados("01_Edificaciones", _seccion_biblioteca_activa, "todos")
	var items: Array = []
	if _seccion_biblioteca_activa == "01_Residencial":
		# Excluir casas antiguas construidas con primitivas de Godot; priorizar sistema modular/procedural y futuros modelos .glb
		var excluidas_godot := [
			"casa_suburbana", "casa_moderna", "edificio_residencial",
			"casa_moderna_cubica", "chalet_alpino_moderno", "casa_campesina_paisa",
			"casa_pueblo_colonial", "modulo_casas_adosadas", "porteria_conjunto",
			"edificio_apartamentos_ladrillo", "torre_residencial_moderna", "casona_hacienda_cafetera"
		]
		items.append({
			"id": "casa_modular",
			"nombre": "Casa Modular",
			"icono_textura": "",
			"tamano": Vector3(10.0, 6.0, 10.0)
		})
		for it_r in items_raw:
			if not (str(it_r.get("id", "")) in excluidas_godot):
				items.append(it_r)
	elif _seccion_biblioteca_activa == "02_Comercial":
		items = [
			{"id": "garaje_camiones", "nombre": "Garaje 1 Bahía", "icono_textura": "res://recursos/iconos_editor/garaje_camiones.png", "tamano": Vector3(14.0, 6.0, 18.0)},
			{"id": "garaje_doble", "nombre": "Garaje Doble", "icono_textura": "res://recursos/iconos_editor/garaje_camiones.png", "tamano": Vector3(22.0, 6.5, 18.0)},
			{"id": "garaje_terminal", "nombre": "Terminal Carga", "icono_textura": "res://recursos/iconos_editor/garaje_camiones.png", "tamano": Vector3(24.0, 7.0, 22.0)},
			{"id": "garaje_moderno", "nombre": "Garaje Moderno", "icono_textura": "res://recursos/iconos_editor/garaje_camiones.png", "tamano": Vector3(18.0, 6.5, 18.0)}
		]
	elif _seccion_biblioteca_activa == "03_Industrial_Logistica":
		for it_r in items_raw:
			if str(it_r.get("id", "")) == "bodega_industrial":
				items.append(it_r)
	elif _seccion_biblioteca_activa == "04_Servicios_Publicos":
		var hbox_serv := HBoxContainer.new()
		hbox_serv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_serv.add_theme_constant_override("separation", 8)
		vbox_c.add_child(hbox_serv)

		for s_it in [{"id": "publicos", "nom": "Servicios Públicos"}, {"id": "trabajos", "nom": "Trabajos"}]:
			var bs := Button.new()
			bs.text = s_it["nom"]
			bs.custom_minimum_size = Vector2(210, 56)
			bs.add_theme_font_size_override("font_size", 20)
			var sid := str(s_it["id"])
			var act_s := (_sub_servicios_ui == sid)
			_estilar_boton(bs, Color(0.20, 0.16, 0.08, 0.95) if act_s else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_s else COLOR_BORDE, 10.0, 2 if act_s else 1)
			bs.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_s else COLOR_TEXTO_PRI)
			if _fuente_ui: bs.add_theme_font_override("font", _fuente_ui)
			bs.pressed.connect(func():
				_sub_servicios_ui = sid
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hbox_serv.add_child(bs)

		if _sub_servicios_ui == "trabajos":
			var sep_v := VSeparator.new()
			sep_v.modulate = Color(1, 1, 1, 0.25)
			hbox_serv.add_child(sep_v)

			var btn_mens := Button.new()
			btn_mens.text = "Mensajero"
			btn_mens.custom_minimum_size = Vector2(180, 56)
			btn_mens.add_theme_font_size_override("font_size", 20)
			var act_m := (_sub_trabajos_ui == "mensajero")
			_estilar_boton(btn_mens, Color(0.20, 0.16, 0.08, 0.95) if act_m else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_m else COLOR_BORDE, 10.0, 2 if act_m else 1)
			btn_mens.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_m else COLOR_TEXTO_PRI)
			if _fuente_ui: btn_mens.add_theme_font_override("font", _fuente_ui)
			btn_mens.pressed.connect(func():
				_sub_trabajos_ui = "mensajero"
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			)
			hbox_serv.add_child(btn_mens)

			for it_r in items_raw:
				if str(it_r.get("id", "")) == "fabrica_mensajeria":
					items.append(it_r)
		else:
			for it_r in items_raw:
				if str(it_r.get("id", "")) != "fabrica_mensajeria":
					items.append(it_r)
	else:
		items = items_raw
		if items.is_empty():
			items = CargadorBiblioteca.obtener_items_por_categoria("01_Edificaciones")

	var id_en_lista := false
	for it_chk in items:
		if str(it_chk.get("id", "")) == _id_item_activo:
			id_en_lista = true
			break
	if not id_en_lista and not items.is_empty():
		var primer_id := str(items[0].get("id", ""))
		if not primer_id.is_empty():
			_id_item_activo = primer_id
			call_deferred("emit_signal", "subherramienta_seleccionada", primer_id)

	var scroll_carr := ScrollContainer.new()
	scroll_carr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_carr.custom_minimum_size = Vector2(0, 194)
	scroll_carr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_carr.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_carr.follow_focus = false
	scroll_carr.scroll_deadzone = 12
	vbox_c.add_child(scroll_carr)

	var hbox_carr := HBoxContainer.new()
	hbox_carr.add_theme_constant_override("separation", 12)
	scroll_carr.add_child(hbox_carr)
	if _ciudad_scroll_x > 0:
		scroll_carr.set_deferred("scroll_horizontal", _ciudad_scroll_x)

	var ico_cat_fallback := "ciudad_casas"
	match _seccion_biblioteca_activa:
		"02_Comercial": ico_cat_fallback = "ciudad_comercio"
		"03_Industrial_Logistica": ico_cat_fallback = "ciudad_industria"
		"04_Servicios_Publicos": ico_cat_fallback = "ciudad_servicios"
		"05_Zonas_Logistica": ico_cat_fallback = "cat_logistica"

	for it in items:
		var it_id: String = str(it.get("id", ""))
		var it_nom: String = str(it.get("nombre", it_id))
		var it_tex: String = str(it.get("icono_textura", ""))
		var tam_it: Vector3 = it.get("tamano", Vector3.ZERO)
		var es_sel: bool = (_id_item_activo == it_id)

		var card_it := PanelContainer.new()
		card_it.custom_minimum_size = Vector2(186, 184)
		card_it.mouse_filter = Control.MOUSE_FILTER_PASS
		_estilar_panel_glass(
			card_it,
			Color(0.18, 0.14, 0.07, 0.96) if es_sel else Color(0.09, 0.10, 0.12, 0.92),
			COLOR_AMARILLO_SEL if es_sel else Color(0.78, 0.81, 0.85, 0.24),
			12.0,
			10.0
		)
		hbox_carr.add_child(card_it)

		var vb_card := VBoxContainer.new()
		vb_card.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_card.add_theme_constant_override("separation", 6)
		vb_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_it.add_child(vb_card)

		var tex_rect := TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(88, 88)
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if it_tex != "" and ResourceLoader.exists(it_tex):
			tex_rect.texture = load(it_tex) as Texture2D
		else:
			tex_rect.texture = _cargar_icono_svg(ico_cat_fallback)
			tex_rect.modulate = COLOR_AMARILLO_SEL if es_sel else COLOR_TEXTO_PRI
		vb_card.add_child(tex_rect)

		var lbl_nom := Label.new()
		lbl_nom.text = it_nom
		lbl_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl_nom.add_theme_font_size_override("font_size", 22)
		lbl_nom.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_sel else COLOR_TEXTO_PRI)
		lbl_nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui: lbl_nom.add_theme_font_override("font", _fuente_ui)
		vb_card.add_child(lbl_nom)

		var lbl_dim := Label.new()
		lbl_dim.text = "%.0f×%.0fm" % [tam_it.x, tam_it.z]
		lbl_dim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_dim.add_theme_font_size_override("font_size", 18)
		lbl_dim.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
		lbl_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui: lbl_dim.add_theme_font_override("font", _fuente_ui)
		vb_card.add_child(lbl_dim)

		var btn_hit := Button.new()
		btn_hit.flat = true
		btn_hit.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn_hit.mouse_filter = Control.MOUSE_FILTER_PASS
		btn_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var drag_state := {"ini": Vector2.ZERO, "scroll_ini": 0}
		btn_hit.button_down.connect(func():
			drag_state["ini"] = get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			drag_state["scroll_ini"] = scroll_carr.scroll_horizontal
		)
		btn_hit.pressed.connect(func():
			var pos_fin := get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			var d_px: float = pos_fin.distance_to(drag_state["ini"])
			var d_sc: int = absi(scroll_carr.scroll_horizontal - int(drag_state["scroll_ini"]))
			if d_px < 24.0 and d_sc < 16:
				_ciudad_scroll_x = scroll_carr.scroll_horizontal
				_id_item_activo = it_id
				if _modo_demolicion_activo:
					_modo_demolicion_activo = false
					demolicion_alternada.emit(false)
				subherramienta_seleccionada.emit(it_id)
				_actualizar_panel_contextual("ciudad", it_id)
		)
		card_it.add_child(btn_hit)

# H. Vegetación
func _obtener_especies_vegetacion() -> Array[Dictionary]:
	return [
		{"id": "arbol_sabanero", "nombre": "Arbol Sabanero", "corto": "Sabanero", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/arbol_sabanero.png", "desc": "Copa amplia de sabana (8 x 11.5m)"},
		{"id": "arbol_roble_3d", "nombre": "Roble 3D", "corto": "Roble 3D", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/arbol_roble_3d.png", "desc": "Tronco robusto andino (8 x 12m)"},
		{"id": "arbol_palmera", "nombre": "Palmera 3D", "corto": "Palmera 3D", "cat": "palmeras", "tex": "res://recursos/iconos_editor/arboles/arbol_palmera.png", "desc": "Palma alta tropical (5 x 14m)"},
		{"id": "arbol_alto_silvestre", "nombre": "Silvestre Alto", "corto": "Silvestre", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/arbol_alto_silvestre.png", "desc": "Arbol alto de ladera (7 x 13m)"},
		{"id": "arbol_frondoso", "nombre": "Arbol Frondoso", "corto": "Frondoso", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/arbol_frondoso.png", "desc": "Follaje denso verde (9 x 10.5m)"},
		{"id": "arboleda_grupo", "nombre": "Arboleda", "corto": "Arboleda", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/arboleda_grupo.png", "desc": "Grupo natural de arboles"},
		# Atlas optimizado (1 sola textura 4x4, tronco centrado)
		{"id": "palma_coco", "nombre": "Palma de Coco", "corto": "Coco", "cat": "palmeras", "tex": "res://recursos/iconos_editor/arboles/palma_coco.png", "desc": "Palma tropical costera (6.5 x 13m)"},
		{"id": "palma_cera", "nombre": "Palma de Cera", "corto": "Cera", "cat": "palmeras", "tex": "res://recursos/iconos_editor/arboles/palma_cera.png", "desc": "Palma nacional muy alta (5.5 x 19m)"},
		{"id": "palma_real", "nombre": "Palma Real", "corto": "Real", "cat": "palmeras", "tex": "res://recursos/iconos_editor/arboles/palma_real.png", "desc": "Palma esbelta de avenida (6.5 x 15m)"},
		{"id": "palma_enana", "nombre": "Palma Enana", "corto": "Enana", "cat": "palmeras", "tex": "res://recursos/iconos_editor/arboles/palma_enana.png", "desc": "Palma compacta frondosa (4.5 x 5.5m)"},
		{"id": "pino_patula", "nombre": "Pino Pátula", "corto": "Pátula", "cat": "pinos", "tex": "res://recursos/iconos_editor/arboles/pino_patula.png", "desc": "Conífera de montaña (6.5 x 14m)"},
		{"id": "cipres_andino", "nombre": "Ciprés Andino", "corto": "Ciprés", "cat": "pinos", "tex": "res://recursos/iconos_editor/arboles/cipres_andino.png", "desc": "Ciprés estrecho vertical (4.2 x 13.5m)"},
		{"id": "pino_gigante", "nombre": "Pino Gigante", "corto": "Gigante", "cat": "pinos", "tex": "res://recursos/iconos_editor/arboles/pino_gigante.png", "desc": "Árbol gigante de bosque (10.5 x 21m)"},
		{"id": "pino_joven", "nombre": "Pino Joven", "corto": "P. Joven", "cat": "pinos", "tex": "res://recursos/iconos_editor/arboles/pino_joven.png", "desc": "Pino joven compacto (4.8 x 7.5m)"},
		{"id": "roble_andino", "nombre": "Roble Andino", "corto": "Roble", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/roble_andino.png", "desc": "Copa frondosa robusta (9.5 x 13m)"},
		{"id": "eucalipto_plateado", "nombre": "Eucalipto Plateado", "corto": "Eucalipto", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/eucalipto_plateado.png", "desc": "Follaje verde-azulado alto (7.5 x 17m)"},
		{"id": "ceiba_gigante", "nombre": "Ceiba Gigante", "corto": "Ceiba", "cat": "robles", "tex": "res://recursos/iconos_editor/arboles/ceiba_gigante.png", "desc": "Copa inmensa monumental (15 x 18m)"},
		{"id": "guayacan_amarillo", "nombre": "Guayacán Amarillo", "corto": "G. Amar.", "cat": "color", "tex": "res://recursos/iconos_editor/arboles/guayacan_amarillo.png", "desc": "Floración amarilla vibrante (9 x 12m)"},
		{"id": "guayacan_rosado", "nombre": "Guayacán Rosado", "corto": "G. Rosado", "cat": "color", "tex": "res://recursos/iconos_editor/arboles/guayacan_rosado.png", "desc": "Floración rosada primaveral (9 x 12m)"},
		{"id": "jacaranda_morado", "nombre": "Jacarandá Morado", "corto": "Jacarandá", "cat": "color", "tex": "res://recursos/iconos_editor/arboles/jacaranda_morado.png", "desc": "Copa violeta-lila tropical (9 x 12.5m)"},
		{"id": "acacia_blanca", "nombre": "Acacia Blanca", "corto": "Acacia", "cat": "color", "tex": "res://recursos/iconos_editor/arboles/acacia_blanca.png", "desc": "Floración blanca crema (8.5 x 12m)"},
		{"id": "otonal_cobrizo", "nombre": "Árbol Otoñal", "corto": "Otoñal", "cat": "color", "tex": "res://recursos/iconos_editor/arboles/otonal_cobrizo.png", "desc": "Hojas naranja-cobrizo (8.5 x 11.5m)"},
		{"id": "arbusto_verde", "nombre": "Arbusto Verde", "corto": "Arbusto", "cat": "secos", "tex": "res://recursos/iconos_editor/arboles/arbusto_verde.png", "desc": "Arbusto verde frondoso (4.2 x 3.8m)"},
		{"id": "arbusto_florido", "nombre": "Arbusto Florido", "corto": "A. Florido", "cat": "secos", "tex": "res://recursos/iconos_editor/arboles/arbusto_florido.png", "desc": "Planta baja con flores (4.5 x 4.2m)"},
		{"id": "arbol_seco", "nombre": "Árbol Seco", "corto": "Seco", "cat": "secos", "tex": "res://recursos/iconos_editor/arboles/arbol_seco.png", "desc": "Copa árida ocre-marrón (6.5 x 10m)"},
		{"id": "arbol_ramas", "nombre": "Árbol Solo Ramas", "corto": "Ramas", "cat": "secos", "tex": "res://recursos/iconos_editor/arboles/arbol_ramas.png", "desc": "Silueta seca sin hojas (6.5 x 10.5m)"},
	]

func _actualizar_preview_especie_vegetacion() -> void:
	var especies := _obtener_especies_vegetacion()
	var info: Dictionary = especies[0]
	for sp in especies:
		if sp["id"] == _especie_vegetacion_activa:
			info = sp
			break
	if is_instance_valid(_preview_veg_tex):
		var ruta_tex: String = info.get("tex", "")
		if ResourceLoader.exists(ruta_tex):
			_preview_veg_tex.texture = load(ruta_tex) as Texture2D
		else:
			_preview_veg_tex.texture = null
	if is_instance_valid(_preview_veg_nombre):
		_preview_veg_nombre.text = info.get("nombre", _especie_vegetacion_activa)
	if is_instance_valid(_preview_veg_desc):
		var modo_txt: String = "Pincel de bosque" if _modo_dispersion_activo else "Colocacion individual"
		_preview_veg_desc.text = "%s\nModo: %s" % [info.get("desc", ""), modo_txt]
	for sp_id in _dict_botones_especie:
		var btn: Button = _dict_botones_especie[sp_id]
		if is_instance_valid(btn):
			var es_sel: bool = (sp_id == _especie_vegetacion_activa)
			_estilar_boton(btn, Color(0.18, 0.14, 0.07, 0.94) if es_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if es_sel else COLOR_BORDE, 10.0)

func _construir_vista_vegetacion() -> void:
	_dict_botones_especie.clear()
	_btn_pintar_zona_roja = null
	_btn_limpiar_zona_roja = null
	_lbl_estado_zona_roja = null

	var vbox_veg := VBoxContainer.new()
	vbox_veg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_veg.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(vbox_veg)

	# ── FILA 0: BOTONES DE CATEGORÍA DE ÁRBOLES (Palmeras, Pinos, Robles, Flores, Secos)
	var scroll_cat_arb := ScrollContainer.new()
	scroll_cat_arb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_cat_arb.custom_minimum_size = Vector2(0, 48)
	scroll_cat_arb.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_cat_arb.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox_veg.add_child(scroll_cat_arb)

	var hbox_cat_arb := HBoxContainer.new()
	hbox_cat_arb.add_theme_constant_override("separation", 8)
	scroll_cat_arb.add_child(hbox_cat_arb)

	var cats_arboles := [
		{"id": "todos", "nom": "TODOS"},
		{"id": "palmeras", "nom": "PALMERAS"},
		{"id": "pinos", "nom": "PINOS"},
		{"id": "robles", "nom": "ROBLES / EUC."},
		{"id": "color", "nom": "FLORES Y COLOR"},
		{"id": "secos", "nom": "PEQ. / SECOS"},
	]
	for ca in cats_arboles:
		var cid: String = str(ca["id"])
		var btn_ca := Button.new()
		btn_ca.text = str(ca["nom"])
		btn_ca.focus_mode = Control.FOCUS_NONE
		btn_ca.custom_minimum_size = Vector2(126, 42)
		btn_ca.add_theme_font_size_override("font_size", 15)
		var activo_ca: bool = (_subcat_arbol_activa == cid)
		_estilar_boton(
			btn_ca,
			Color(0.24, 0.18, 0.08, 0.96) if activo_ca else Color(0.08, 0.09, 0.11, 0.85),
			Color(0.88, 0.68, 0.28, 0.95) if activo_ca else Color(0.78, 0.81, 0.85, 0.22),
			10.0
		)
		btn_ca.pressed.connect(func():
			_subcat_arbol_activa = cid
			_arboles_scroll_x = 0
			for ch_v in _box_prop_contenido.get_children():
				ch_v.queue_free()
			call_deferred("_construir_vista_vegetacion")
		)
		hbox_cat_arb.add_child(btn_ca)

	# ── FILA 1 (ARRIBA): CARRUSEL HORIZONTAL SIN BARRA DE SCROLL (SOLO IMÁGENES)
	var scroll_carr := ScrollContainer.new()
	scroll_carr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_carr.custom_minimum_size = Vector2(0, 198)
	scroll_carr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_carr.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_carr.follow_focus = false
	vbox_veg.add_child(scroll_carr)

	var hbox_carr := HBoxContainer.new()
	hbox_carr.add_theme_constant_override("separation", 14)
	scroll_carr.add_child(hbox_carr)
	if _arboles_scroll_x > 0:
		scroll_carr.set_deferred("scroll_horizontal", _arboles_scroll_x)

	for sp in _obtener_especies_vegetacion():
		if _subcat_arbol_activa != "todos" and str(sp.get("cat", "")) != _subcat_arbol_activa:
			continue
		var sp_id: String = sp["id"]
		var es_sel: bool = (sp_id == _especie_vegetacion_activa)

		var card_a := PanelContainer.new()
		card_a.custom_minimum_size = Vector2(186, 186)
		card_a.mouse_filter = Control.MOUSE_FILTER_PASS
		_estilar_panel_glass(
			card_a,
			Color(0.12, 0.10, 0.07, 0.96) if es_sel else Color(0.09, 0.10, 0.12, 0.92),
			Color(0.88, 0.68, 0.28, 0.95) if es_sel else Color(0.78, 0.81, 0.85, 0.22),
			14.0,
			10.0
		)
		hbox_carr.add_child(card_a)

		if es_sel:
			var glow_bg := TextureRect.new()
			glow_bg.texture = _obtener_glow_radial_follaje()
			glow_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			glow_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glow_bg.stretch_mode = TextureRect.STRETCH_SCALE
			glow_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_a.add_child(glow_bg)

		var tex_c := TextureRect.new()
		tex_c.custom_minimum_size = Vector2(160, 160)
		tex_c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(str(sp["tex"])):
			tex_c.texture = load(str(sp["tex"])) as Texture2D
		card_a.add_child(tex_c)

		if es_sel:
			var chk_badge := Label.new()
			chk_badge.text = "✓"
			chk_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			chk_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			chk_badge.offset_left = -32.0
			chk_badge.offset_top = 6.0
			chk_badge.offset_right = -8.0
			chk_badge.offset_bottom = 32.0
			chk_badge.add_theme_font_size_override("font_size", 22)
			chk_badge.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			chk_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_a.add_child(chk_badge)

		# Botón nativo con filtro de desplazamiento: permite deslizar el ScrollContainer y siempre selecciona al tocar
		var btn_hit := Button.new()
		btn_hit.flat = true
		btn_hit.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn_hit.mouse_filter = Control.MOUSE_FILTER_PASS
		btn_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var drag_state := {"ini": Vector2.ZERO, "scroll_ini": 0}
		btn_hit.button_down.connect(func():
			drag_state["ini"] = get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			drag_state["scroll_ini"] = scroll_carr.scroll_horizontal
		)
		btn_hit.pressed.connect(func():
			var pos_fin := get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
			var d_px: float = pos_fin.distance_to(drag_state["ini"])
			var d_sc: int = absi(scroll_carr.scroll_horizontal - int(drag_state["scroll_ini"]))
			if d_px < 24.0 and d_sc < 16:
				_arboles_scroll_x = scroll_carr.scroll_horizontal
				_especie_vegetacion_activa = sp_id
				if sp_id != "arboleda_grupo" and _zona_roja_arboleda_activa:
					_zona_roja_arboleda_activa = false
					zona_roja_arboleda_alternada.emit(false)
				_subherramienta_activa = sp_id
				_id_item_activo = sp_id
				_actualizar_estilo_botones_herramientas()
				subherramienta_seleccionada.emit(sp_id)
				_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		card_a.add_child(btn_hit)

	# ── FILA 2 (ABAJO): SLIDERS + TOGGLE INDIVIDUAL/BOSQUE + ACCIONES CON ICONOS ──
	var hbox_bot := HBoxContainer.new()
	hbox_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_bot.add_theme_constant_override("separation", 12)
	vbox_veg.add_child(hbox_bot)

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb_track.set_corner_radius_all(10)
	sb_track.content_margin_top = 10
	sb_track.content_margin_bottom = 10

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(10)
	sb_fill.content_margin_top = 10
	sb_fill.content_margin_bottom = 10

	var tex_grab := _obtener_grabber_follaje()

	var crear_slider_dock := func(titulo: String, min_v: float, max_v: float, val_init: float, sufijo: String, step_v: float, cb: Callable) -> PanelContainer:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(200, 82)
		_estilar_panel_glass(p, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 12.0, 12.0)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		p.add_child(vb)
		var hb_l := HBoxContainer.new()
		vb.add_child(hb_l)
		var lt := Label.new()
		lt.text = titulo
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 17)
		lt.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lt.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lt)
		var lv := Label.new()
		lv.text = "%d%s" % [int(round(val_init)), sufijo]
		lv.add_theme_font_size_override("font_size", 19)
		lv.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lv.add_theme_font_override("font", _fuente_ui)
		hb_l.add_child(lv)
		var sl := HSlider.new()
		sl.min_value = min_v
		sl.max_value = max_v
		sl.step = step_v
		sl.value = val_init
		sl.custom_minimum_size = Vector2(0, 36)
		sl.add_theme_stylebox_override("slider", sb_track)
		sl.add_theme_stylebox_override("grabber_area", sb_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl.add_theme_icon_override("grabber", tex_grab)
		sl.add_theme_icon_override("grabber_highlight", tex_grab)
		sl.value_changed.connect(func(v: float):
			lv.text = "%d%s" % [int(round(v)), sufijo]
			cb.call(v)
		)
		vb.add_child(sl)
		return p

	hbox_bot.add_child(crear_slider_dock.call("Radio de bosque", 5.0, 60.0, _radio_dispersion, " m", 1.0, func(val: float):
		_radio_dispersion = val
		radio_dispersion_vegetacion_cambiado.emit(val)
	))
	hbox_bot.add_child(crear_slider_dock.call("Densidad de árboles", 4.0, 40.0, float(_densidad_dispersion), "", 1.0, func(val: float):
		_densidad_dispersion = int(val)
		densidad_dispersion_vegetacion_cambiada.emit(int(val))
	))

	# Selector unificado Individual / Bosque solo con iconos y transición lateral
	var seg_ancho := 200.0
	var seg_alto := 82.0
	var seg_wrap := PanelContainer.new()
	seg_wrap.custom_minimum_size = Vector2(seg_ancho, seg_alto)
	_estilar_panel_glass(seg_wrap, Color(0.05, 0.06, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.24), 12.0, 6.0)
	hbox_bot.add_child(seg_wrap)

	var seg_stage := Control.new()
	seg_stage.custom_minimum_size = Vector2(seg_ancho - 12.0, seg_alto - 12.0)
	seg_wrap.add_child(seg_stage)

	var pill_ind := Panel.new()
	var pill_w := (seg_ancho - 16.0) * 0.5
	pill_ind.size = Vector2(pill_w, seg_alto - 14.0)
	var x_ind := 1.0
	var x_bosq := pill_w + 3.0
	var sb_ind := StyleBoxFlat.new()
	sb_ind.bg_color = Color(0.88, 0.68, 0.28, 0.94)
	sb_ind.set_corner_radius_all(9)
	pill_ind.add_theme_stylebox_override("panel", sb_ind)
	seg_stage.add_child(pill_ind)
	pill_ind.position = Vector2(x_bosq if _arboles_modo_previo else x_ind, 1.0)
	if _arboles_modo_previo != _modo_dispersion_activo:
		var tw_ind := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_ind.tween_property(pill_ind, "position:x", x_bosq if _modo_dispersion_activo else x_ind, 0.22)
		_arboles_modo_previo = _modo_dispersion_activo

	var hbox_seg_btns := HBoxContainer.new()
	hbox_seg_btns.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox_seg_btns.add_theme_constant_override("separation", 0)
	seg_stage.add_child(hbox_seg_btns)

	var ico_ind := _cargar_icono_svg("veg_arbol")
	if not ico_ind:
		ico_ind = _cargar_icono_svg("act_colocar")
	var ico_bosq := _cargar_icono_svg("terreno_pintar")
	if not ico_bosq:
		ico_bosq = _cargar_icono_svg("veg_bosque")

	for m_cfg in [
		{"disp": false, "tip": "Árbol Individual", "ico": ico_ind},
		{"disp": true, "tip": "Pincel de Bosque", "ico": ico_bosq}
	]:
		var btn_md := Button.new()
		btn_md.text = ""
		btn_md.tooltip_text = m_cfg["tip"]
		btn_md.flat = true
		btn_md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_md.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_md.icon = m_cfg["ico"]
		btn_md.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_md.expand_icon = true
		btn_md.add_theme_constant_override("icon_max_width", 52)
		var es_d: bool = bool(m_cfg["disp"])
		var act_md: bool = (_modo_dispersion_activo == es_d)
		btn_md.modulate = Color.WHITE if act_md else Color(0.68, 0.72, 0.78, 0.75)
		btn_md.pressed.connect(func():
			if _zona_roja_arboleda_activa:
				_zona_roja_arboleda_activa = false
				zona_roja_arboleda_alternada.emit(false)
			if _modo_dispersion_activo == es_d:
				_actualizar_panel_contextual(_categoria_activa, _especie_vegetacion_activa)
				return
			_arboles_modo_previo = _modo_dispersion_activo
			_modo_dispersion_activo = es_d
			_arboles_scroll_x = scroll_carr.scroll_horizontal
			modo_dispersion_vegetacion_alternado.emit(es_d)
			var tw_go := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_go.tween_property(pill_ind, "position:x", x_bosq if es_d else x_ind, 0.20)
			_actualizar_panel_contextual(_categoria_activa, _especie_vegetacion_activa)
		)
		hbox_seg_btns.add_child(btn_md)

	# Botones de acción rápidos solo con icono (Colocar/Dispersar y Borrar en radio)
	var btn_colocar := Button.new()
	btn_colocar.text = ""
	btn_colocar.tooltip_text = "Dispersar Árboles" if _modo_dispersion_activo else "Colocar Árbol"
	btn_colocar.custom_minimum_size = Vector2(82, 82)
	btn_colocar.icon = _cargar_icono_svg("act_colocar")
	btn_colocar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_colocar.expand_icon = true
	btn_colocar.add_theme_constant_override("icon_max_width", 52)
	_estilar_boton(btn_colocar, Color(0.16, 0.13, 0.07, 0.94), COLOR_AMARILLO_SEL, 12.0)
	btn_colocar.pressed.connect(func():
		accion_colocar_solicitada.emit()
	)
	hbox_bot.add_child(btn_colocar)

	var btn_borrar := Button.new()
	btn_borrar.text = ""
	btn_borrar.tooltip_text = "Borrar zona roja en radio" if (_especie_vegetacion_activa == "arboleda_grupo" and _zona_roja_arboleda_activa) else "Borrar en radio"
	btn_borrar.custom_minimum_size = Vector2(82, 82)
	btn_borrar.icon = _cargar_icono_svg("act_demoler")
	btn_borrar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_borrar.expand_icon = true
	btn_borrar.add_theme_constant_override("icon_max_width", 52)
	_estilar_boton(btn_borrar, Color(0.18, 0.08, 0.08, 0.94), Color(0.78, 0.28, 0.26, 0.95), 12.0)
	btn_borrar.pressed.connect(func():
		borrar_dispersion_vegetacion_solicitado.emit()
	)
	hbox_bot.add_child(btn_borrar)

	# ── FILA 3 (SOLO PARA ARBOLEDA): MARCAR ZONA ROJA Y PINTAR MANUALMENTE ──
	if _especie_vegetacion_activa == "arboleda_grupo":
		var panel_zr := PanelContainer.new()
		panel_zr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel_zr.custom_minimum_size = Vector2(0, 56)
		_estilar_panel_glass(
			panel_zr,
			Color(0.14, 0.06, 0.06, 0.92) if _zona_roja_arboleda_activa else Color(0.08, 0.09, 0.11, 0.90),
			Color(0.88, 0.28, 0.26, 0.85) if _zona_roja_arboleda_activa else Color(0.78, 0.81, 0.85, 0.22),
			10.0,
			8.0
		)
		vbox_veg.add_child(panel_zr)

		var hbox_zr := HBoxContainer.new()
		hbox_zr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_zr.add_theme_constant_override("separation", 10)
		panel_zr.add_child(hbox_zr)

		var btn_zr := Button.new()
		btn_zr.text = "ZONA ROJA: ACTIVA" if _zona_roja_arboleda_activa else "ZONA ROJA"
		btn_zr.custom_minimum_size = Vector2(180, 40)
		btn_zr.add_theme_font_size_override("font_size", 16)
		if _fuente_ui:
			btn_zr.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(
			btn_zr,
			Color(0.36, 0.09, 0.09, 0.96) if _zona_roja_arboleda_activa else Color(0.12, 0.10, 0.12, 0.92),
			Color(0.95, 0.30, 0.28, 0.98) if _zona_roja_arboleda_activa else Color(0.78, 0.28, 0.26, 0.65),
			10.0
		)
		btn_zr.pressed.connect(func():
			_zona_roja_arboleda_activa = not _zona_roja_arboleda_activa
			if _zona_roja_arboleda_activa and _modo_camara_movil != "":
				_alternar_modo_camara_movil("")
			zona_roja_arboleda_alternada.emit(_zona_roja_arboleda_activa)
			_actualizar_panel_contextual(_categoria_activa, _especie_vegetacion_activa)
		)
		hbox_zr.add_child(btn_zr)

		_lbl_estado_zona_roja = Label.new()
		_lbl_estado_zona_roja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl_estado_zona_roja.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_estado_zona_roja.clip_text = true
		_lbl_estado_zona_roja.add_theme_font_size_override("font_size", 15)
		_lbl_estado_zona_roja.add_theme_color_override("font_color", Color(0.96, 0.78, 0.76) if _zona_roja_arboleda_activa else COLOR_TEXTO_SEC)
		if _fuente_ui:
			_lbl_estado_zona_roja.add_theme_font_override("font", _fuente_ui)
		hbox_zr.add_child(_lbl_estado_zona_roja)

		_btn_pintar_zona_roja = Button.new()
		_btn_pintar_zona_roja.custom_minimum_size = Vector2(148, 40)
		_btn_pintar_zona_roja.add_theme_font_size_override("font_size", 16)
		if _fuente_ui:
			_btn_pintar_zona_roja.add_theme_font_override("font", _fuente_ui)
		_btn_pintar_zona_roja.pressed.connect(func():
			pintar_zona_roja_arboleda_solicitado.emit()
		)
		hbox_zr.add_child(_btn_pintar_zona_roja)

		_btn_limpiar_zona_roja = Button.new()
		_btn_limpiar_zona_roja.text = "LIMPIAR"
		_btn_limpiar_zona_roja.custom_minimum_size = Vector2(104, 40)
		_btn_limpiar_zona_roja.add_theme_font_size_override("font_size", 15)
		if _fuente_ui:
			_btn_limpiar_zona_roja.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(_btn_limpiar_zona_roja, Color(0.18, 0.08, 0.08, 0.94), Color(0.78, 0.28, 0.26, 0.90), 10.0)
		_btn_limpiar_zona_roja.pressed.connect(func():
			limpiar_zona_roja_arboleda_solicitado.emit()
		)
		hbox_zr.add_child(_btn_limpiar_zona_roja)

		actualizar_contador_zona_roja(_cantidad_zonas_rojas_arboleda)

func actualizar_contador_zona_roja(cantidad: int) -> void:
	_cantidad_zonas_rojas_arboleda = maxi(cantidad, 0)
	if is_instance_valid(_btn_pintar_zona_roja):
		_btn_pintar_zona_roja.text = ("PINTAR (%d)" % _cantidad_zonas_rojas_arboleda) if _cantidad_zonas_rojas_arboleda > 0 else "PINTAR"
		if _cantidad_zonas_rojas_arboleda > 0:
			_estilar_boton(_btn_pintar_zona_roja, Color(0.24, 0.17, 0.06, 0.96), COLOR_AMARILLO_SEL, 10.0)
		else:
			_estilar_boton(_btn_pintar_zona_roja, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
	if is_instance_valid(_btn_limpiar_zona_roja):
		_btn_limpiar_zona_roja.visible = (_cantidad_zonas_rojas_arboleda > 0)
	if is_instance_valid(_lbl_estado_zona_roja):
		if _cantidad_zonas_rojas_arboleda > 0:
			_lbl_estado_zona_roja.text = "Zonas marcadas: %d — pulsa PINTAR cuando quieras" % _cantidad_zonas_rojas_arboleda
		elif _zona_roja_arboleda_activa:
			_lbl_estado_zona_roja.text = "Toca o arrastra en el suelo para marcar la zona roja"
		else:
			_lbl_estado_zona_roja.text = "Activa ZONA ROJA para seleccionar dónde va la arboleda"

# H2. Muros y Cercas Modulares (Blender Atlas PBR)
const _ControladorMurosRef = preload("res://mundo/editor_mapas/ControladorMuros.gd")

func _actualizar_preview_muro() -> void:
	var catalogo := _ControladorMurosRef.obtener_catalogo_muros()
	var info: Dictionary = catalogo[0]
	for item in catalogo:
		if item["id"] == _muro_activo:
			info = item
			break
	if is_instance_valid(_preview_muro_tex):
		var ruta_tex: String = info.get("tex", "")
		if ResourceLoader.exists(ruta_tex):
			_preview_muro_tex.texture = load(ruta_tex) as Texture2D
		else:
			_preview_muro_tex.texture = null
	if is_instance_valid(_preview_muro_nombre):
		_preview_muro_nombre.text = info.get("nombre", _muro_activo)
	if is_instance_valid(_preview_muro_desc):
		var etq_cat: String = "Campo / Agricola" if info.get("cat", "urbano") == "campo" else "Urbano / Modular"
		_preview_muro_desc.text = "%s\nTipo: %s" % [info.get("desc", ""), etq_cat]
	for m_id in _dict_botones_muro:
		var btn: Button = _dict_botones_muro[m_id]
		if is_instance_valid(btn):
			var es_sel: bool = (m_id == _muro_activo)
			_estilar_boton(btn, Color(0.18, 0.14, 0.07, 0.94) if es_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if es_sel else COLOR_BORDE, 10.0)

func _construir_vista_muros() -> void:
	_dict_botones_muro.clear()

	# Tarjeta de previsualizacion grande (mismo estilo que arboles)
	var card_prev := PanelContainer.new()
	_estilar_panel_glass(card_prev, Color(0.09, 0.10, 0.12, 0.90), COLOR_BORDE, 12.0, 12.0)
	_box_prop_contenido.add_child(card_prev)

	var vbox_prev := VBoxContainer.new()
	vbox_prev.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_prev.add_theme_constant_override("separation", 8)
	card_prev.add_child(vbox_prev)

	var lbl_tag := Label.new()
	lbl_tag.text = "PREVISUALIZACION"
	lbl_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tag.add_theme_font_size_override("font_size", 13)
	lbl_tag.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_tag.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(lbl_tag)

	var marco_tex := PanelContainer.new()
	marco_tex.custom_minimum_size = Vector2(220, 220)
	marco_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_estilar_panel_glass(marco_tex, Color(0.06, 0.07, 0.08, 0.92), Color(0.88, 0.68, 0.28, 0.45), 12.0, 8.0)
	vbox_prev.add_child(marco_tex)

	_preview_muro_tex = TextureRect.new()
	_preview_muro_tex.custom_minimum_size = Vector2(204, 204)
	_preview_muro_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_muro_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco_tex.add_child(_preview_muro_tex)

	_preview_muro_nombre = Label.new()
	_preview_muro_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_muro_nombre.add_theme_font_size_override("font_size", 22)
	_preview_muro_nombre.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	_preview_muro_nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _fuente_ui:
		_preview_muro_nombre.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(_preview_muro_nombre)

	_preview_muro_desc = Label.new()
	_preview_muro_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_muro_desc.add_theme_font_size_override("font_size", 15)
	_preview_muro_desc.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	_preview_muro_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _fuente_ui:
		_preview_muro_desc.add_theme_font_override("font", _fuente_ui)
	vbox_prev.add_child(_preview_muro_desc)

	# Pestañas organizadas: Urbanos (10) / Campo (5)
	var hbox_tabs := HBoxContainer.new()
	hbox_tabs.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_tabs)

	var btn_urb := Button.new()
	btn_urb.text = "Urbanos (10)"
	btn_urb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_urb.custom_minimum_size = Vector2(0, 48)
	btn_urb.add_theme_font_size_override("font_size", 17)
	if _fuente_ui:
		btn_urb.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_urb, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _muro_filtro_cat == "urbano" else COLOR_BORDE, 10.0)
	btn_urb.pressed.connect(func():
		_muro_filtro_cat = "urbano"
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	hbox_tabs.add_child(btn_urb)

	var btn_campo := Button.new()
	btn_campo.text = "Campo (5)"
	btn_campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_campo.custom_minimum_size = Vector2(0, 48)
	btn_campo.add_theme_font_size_override("font_size", 17)
	if _fuente_ui:
		btn_campo.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_campo, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _muro_filtro_cat == "campo" else COLOR_BORDE, 10.0)
	btn_campo.pressed.connect(func():
		_muro_filtro_cat = "campo"
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	hbox_tabs.add_child(btn_campo)

	# Galería visual de muros filtrados
	var grid_muros := GridContainer.new()
	grid_muros.columns = 3
	grid_muros.add_theme_constant_override("h_separation", 8)
	grid_muros.add_theme_constant_override("v_separation", 8)
	_box_prop_contenido.add_child(grid_muros)

	for item in _ControladorMurosRef.obtener_catalogo_muros():
		if item.get("cat", "urbano") != _muro_filtro_cat:
			continue
		var m_id: String = item["id"]
		var btn_m := Button.new()
		btn_m.text = item["corto"]
		btn_m.custom_minimum_size = Vector2(0, 74)
		btn_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_m.add_theme_font_size_override("font_size", 13)
		btn_m.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_m.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn_m.expand_icon = true
		btn_m.add_theme_constant_override("icon_max_width", 44)
		if _fuente_ui:
			btn_m.add_theme_font_override("font", _fuente_ui)
		if ResourceLoader.exists(item["tex"]):
			btn_m.icon = load(item["tex"]) as Texture2D
		btn_m.pressed.connect(func():
			_muro_activo = m_id
			_actualizar_preview_muro()
			muro_tipo_cambiado.emit(m_id)
		)
		grid_muros.add_child(btn_m)
		_dict_botones_muro[m_id] = btn_m

	_actualizar_preview_muro()

	_crear_fila_slider("Escala Altura", "ico_fuerza", 0.6, 2.0, _muro_escala_altura, "x", 0.1, func(val):
		_muro_escala_altura = val
		muro_escala_altura_cambiada.emit(val)
	)

	_crear_botones_accion_inferiores(
		func():
			muro_deshacer_solicitado.emit(),
		func():
			muro_finalizar_tramo_solicitado.emit(),
		"Deshacer Punto",
		"✓ Finalizar Tramo"
	)

# I. Spawn
var _parqueo_tipo_sel: int = 0
var _parqueo_color_sel: int = 0
var _parqueo_iluminacion_sel: bool = true
var _parqueo_arbolado_sel: bool = true
var _parqueo_hay_seleccion: bool = false
var _parqueo_finalizado: bool = false
var _parqueo_tiene_conexion: bool = false
var _parqueo_rotacion_sel: float = 0.0
var _parqueo_adaptar_terreno_sel: bool = true

func actualizar_estado_parqueo_ui(hay_sel: bool, datos: Dictionary) -> void:
	_parqueo_hay_seleccion = hay_sel
	if hay_sel:
		_parqueo_tipo_sel = int(datos.get("tipo", 0))
		_parqueo_color_sel = int(datos.get("color_lineas", 0))
		_parqueo_iluminacion_sel = bool(datos.get("iluminacion", true))
		_parqueo_arbolado_sel = bool(datos.get("arbolado", true))
		_parqueo_finalizado = bool(datos.get("finalizado", false))
		_parqueo_tiene_conexion = bool(datos.get("tiene_conexion", false))
		_parqueo_rotacion_sel = float(datos.get("rotacion", 0.0))
		_parqueo_adaptar_terreno_sel = bool(datos.get("adaptar_terreno", _parqueo_adaptar_terreno_sel))
	else:
		_parqueo_finalizado = false
		_parqueo_tiene_conexion = false
		_parqueo_rotacion_sel = 0.0
	if _categoria_activa == "parqueo":
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func actualizar_rotacion_parqueo_ui(angulo: float) -> void:
	_parqueo_rotacion_sel = wrapf(angulo, 0.0, 360.0)
	_actualizar_slider_val("Rotación Parqueo", _parqueo_rotacion_sel)

func _construir_vista_parqueo() -> void:
	# 1. Tarjeta de Estado / Guía
	var card_info := PanelContainer.new()
	var borde_estado := Color(0.35, 0.90, 0.52, 0.75) if (_parqueo_hay_seleccion and _parqueo_finalizado) else (COLOR_AMARILLO_SEL if _parqueo_hay_seleccion else COLOR_BORDE)
	_estilar_panel_glass(card_info, Color(0.09, 0.10, 0.12, 0.92), borde_estado, 12.0, 14.0)
	_box_prop_contenido.add_child(card_info)

	var vbox_info := VBoxContainer.new()
	vbox_info.add_theme_constant_override("separation", 6)
	card_info.add_child(vbox_info)

	var lbl_tit := Label.new()
	if _parqueo_hay_seleccion:
		lbl_tit.text = "PARQUEO LISTO" if _parqueo_finalizado else "EDITANDO ESQUINAS"
		lbl_tit.add_theme_color_override("font_color", Color(0.42, 0.94, 0.58) if _parqueo_finalizado else COLOR_AMARILLO_SEL)
	else:
		lbl_tit.text = "PARQUEO PROCEDURAL"
		lbl_tit.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	lbl_tit.add_theme_font_size_override("font_size", 23)
	if _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_tit)

	var lbl_desc := Label.new()
	if _parqueo_hay_seleccion and not _parqueo_finalizado:
		lbl_desc.text = "Arrastra las 4 esferas amarillas para adaptar el espacio o el punto verde para mover la entrada."
	elif _parqueo_hay_seleccion:
		lbl_desc.text = "Puedes rotar el parqueo, unir la salida con la carretera o volver a editar sus esquinas."
	else:
		lbl_desc.text = "Crea un nuevo estacionamiento (R para rotar) o toca uno existente para configurarlo."
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 19)
	lbl_desc.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_desc.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_desc)

	# 2. Acciones Principales (Finalizar / Editar Esquinas + Unir con Carretera)
	if _parqueo_hay_seleccion:
		var card_flujo := PanelContainer.new()
		_estilar_panel_glass(card_flujo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
		_box_prop_contenido.add_child(card_flujo)

		var vbox_flujo := VBoxContainer.new()
		vbox_flujo.add_theme_constant_override("separation", 10)
		card_flujo.add_child(vbox_flujo)

		if not _parqueo_finalizado:
			var btn_fin := Button.new()
			btn_fin.text = "✓ FINALIZAR PARQUEO"
			btn_fin.custom_minimum_size = Vector2(0, 62)
			btn_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_fin.add_theme_font_size_override("font_size", 23)
			if _fuente_ui:
				btn_fin.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_fin, Color(0.14, 0.56, 0.30, 0.95), Color(0.35, 0.90, 0.52, 0.95), 10.0)
			btn_fin.add_theme_color_override("font_color", Color.WHITE)
			btn_fin.pressed.connect(func(): parqueo_finalizar_solicitado.emit())
			vbox_flujo.add_child(btn_fin)
		else:
			var btn_ed_esq := Button.new()
			btn_ed_esq.text = "✏️ EDITAR ESQUINAS"
			btn_ed_esq.custom_minimum_size = Vector2(0, 58)
			btn_ed_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_ed_esq.add_theme_font_size_override("font_size", 22)
			if _fuente_ui:
				btn_ed_esq.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_ed_esq, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
			btn_ed_esq.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			btn_ed_esq.pressed.connect(func(): parqueo_editar_esquinas_solicitado.emit())
			vbox_flujo.add_child(btn_ed_esq)

		var btn_unir := Button.new()
		btn_unir.text = "🛣️ ACTUALIZAR VÍA" if _parqueo_tiene_conexion else "🛣️ UNIR CON CARRETERA"
		btn_unir.custom_minimum_size = Vector2(0, 60)
		btn_unir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_unir.add_theme_font_size_override("font_size", 22)
		if _fuente_ui:
			btn_unir.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_unir, Color(0.18, 0.15, 0.08, 0.92), COLOR_AMARILLO_SEL, 10.0)
		btn_unir.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		btn_unir.pressed.connect(func(): parqueo_unir_carretera_solicitado.emit())
		vbox_flujo.add_child(btn_unir)

		# 2B. Rotación del estacionamiento
		var card_rot := PanelContainer.new()
		_estilar_panel_glass(card_rot, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
		_box_prop_contenido.add_child(card_rot)

		var vbox_rot := VBoxContainer.new()
		vbox_rot.add_theme_constant_override("separation", 8)
		card_rot.add_child(vbox_rot)

		var hbox_rot_btns := HBoxContainer.new()
		hbox_rot_btns.add_theme_constant_override("separation", 6)
		vbox_rot.add_child(hbox_rot_btns)
		for delta_r in [-90.0, -15.0, 15.0, 90.0]:
			var btn_r := Button.new()
			btn_r.text = ("%+d°" % int(delta_r))
			btn_r.custom_minimum_size = Vector2(0, 48)
			btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_r.add_theme_font_size_override("font_size", 19)
			if _fuente_ui:
				btn_r.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_r, COLOR_PANEL_SEC, COLOR_BORDE, 8.0)
			btn_r.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			var dr := float(delta_r)
			btn_r.pressed.connect(func(): parqueo_rotacion_delta_solicitada.emit(dr))
			hbox_rot_btns.add_child(btn_r)

		_crear_fila_slider("Rotación Parqueo", "act_rotar", 0.0, 360.0, _parqueo_rotacion_sel, "°", 1.0, func(v):
			_parqueo_rotacion_sel = v
			parqueo_rotacion_cambiada.emit(v)
		)

	var padre_adaptar: VBoxContainer = _box_sliders_contenido if is_instance_valid(_box_sliders_contenido) else _box_prop_contenido
	var btn_adaptar_terreno := Button.new()
	btn_adaptar_terreno.custom_minimum_size = Vector2(0, 50)
	btn_adaptar_terreno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilar_boton(btn_adaptar_terreno, Color(0.18, 0.15, 0.08, 0.92) if _parqueo_adaptar_terreno_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _parqueo_adaptar_terreno_sel else COLOR_BORDE, 10.0)
	var hbox_adaptar := HBoxContainer.new()
	hbox_adaptar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox_adaptar.offset_left = 14.0
	hbox_adaptar.offset_right = -14.0
	hbox_adaptar.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox_adaptar.add_theme_constant_override("separation", 10)
	hbox_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_adaptar_terreno.add_child(hbox_adaptar)

	var chk_adaptar := CheckBox.new()
	chk_adaptar.button_pressed = _parqueo_adaptar_terreno_sel
	chk_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_adaptar.add_child(chk_adaptar)

	var lbl_adaptar := Label.new()
	lbl_adaptar.text = "Adaptar a Terreno"
	lbl_adaptar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_adaptar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_adaptar.add_theme_font_size_override("font_size", 20)
	lbl_adaptar.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _parqueo_adaptar_terreno_sel else COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_adaptar.add_theme_font_override("font", _fuente_ui)
	lbl_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_adaptar.add_child(lbl_adaptar)

	btn_adaptar_terreno.pressed.connect(func():
		_parqueo_adaptar_terreno_sel = not _parqueo_adaptar_terreno_sel
		chk_adaptar.button_pressed = _parqueo_adaptar_terreno_sel
		_estilar_boton(btn_adaptar_terreno, Color(0.18, 0.15, 0.08, 0.92) if _parqueo_adaptar_terreno_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _parqueo_adaptar_terreno_sel else COLOR_BORDE, 10.0)
		lbl_adaptar.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _parqueo_adaptar_terreno_sel else COLOR_TEXTO_PRI)
		parqueo_adaptar_terreno_cambiado.emit(_parqueo_adaptar_terreno_sel)
	)
	padre_adaptar.add_child(btn_adaptar_terreno)

	# 3. Distribución de Bahías (Selector horizontal en 3 columnas)
	var card_tipo := PanelContainer.new()
	_estilar_panel_glass(card_tipo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
	_box_prop_contenido.add_child(card_tipo)

	var vbox_tipo := VBoxContainer.new()
	vbox_tipo.add_theme_constant_override("separation", 10)
	card_tipo.add_child(vbox_tipo)

	var lbl_tipo := Label.new()
	lbl_tipo.text = "DISTRIBUCIÓN DE BAHÍAS"
	lbl_tipo.add_theme_font_size_override("font_size", 21)
	lbl_tipo.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_tipo.add_theme_font_override("font", _fuente_ui)
	vbox_tipo.add_child(lbl_tipo)

	var hbox_tipos := HBoxContainer.new()
	hbox_tipos.add_theme_constant_override("separation", 8)
	vbox_tipo.add_child(hbox_tipos)

	var tipos := [
		{"id": 0, "nombre": "Autos 90°"},
		{"id": 1, "nombre": "Carga 45°"},
		{"id": 2, "nombre": "Mixto"}
	]
	for t in tipos:
		var btn_t := Button.new()
		btn_t.text = t["nombre"]
		btn_t.custom_minimum_size = Vector2(0, 58)
		btn_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_t.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_t.add_theme_font_override("font", _fuente_ui)
		var activo: bool = (_parqueo_tipo_sel == int(t["id"]))
		_estilar_boton(btn_t, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if activo else COLOR_BORDE, 10.0)
		btn_t.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI)
		var id_t := int(t["id"])
		btn_t.pressed.connect(func():
			_parqueo_tipo_sel = id_t
			parqueo_tipo_cambiado.emit(id_t)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		hbox_tipos.add_child(btn_t)

	# 4. Estilo y Entorno (Cuadrícula 2x2 limpia)
	var card_estilo := PanelContainer.new()
	_estilar_panel_glass(card_estilo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
	_box_prop_contenido.add_child(card_estilo)

	var vbox_est := VBoxContainer.new()
	vbox_est.add_theme_constant_override("separation", 10)
	card_estilo.add_child(vbox_est)

	var lbl_color := Label.new()
	lbl_color.text = "DEMARCACIÓN Y ENTORNO"
	lbl_color.add_theme_font_size_override("font_size", 21)
	lbl_color.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_color.add_theme_font_override("font", _fuente_ui)
	vbox_est.add_child(lbl_color)

	var grid_est := GridContainer.new()
	grid_est.columns = 2
	grid_est.add_theme_constant_override("h_separation", 8)
	grid_est.add_theme_constant_override("v_separation", 8)
	vbox_est.add_child(grid_est)

	for c_info in [{"id": 0, "nombre": "Línea Blanca"}, {"id": 1, "nombre": "Línea Amarilla"}]:
		var btn_c := Button.new()
		btn_c.text = c_info["nombre"]
		btn_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_c.custom_minimum_size = Vector2(0, 56)
		btn_c.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_c.add_theme_font_override("font", _fuente_ui)
		var act_c: bool = (_parqueo_color_sel == int(c_info["id"]))
		_estilar_boton(btn_c, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if act_c else COLOR_BORDE, 10.0)
		btn_c.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_c else COLOR_TEXTO_PRI)
		var id_c := int(c_info["id"])
		btn_c.pressed.connect(func():
			_parqueo_color_sel = id_c
			parqueo_color_lineas_cambiado.emit(id_c)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		grid_est.add_child(btn_c)

	var btn_luz := Button.new()
	btn_luz.text = "💡 Luz: ON" if _parqueo_iluminacion_sel else "💡 Luz: OFF"
	btn_luz.custom_minimum_size = Vector2(0, 56)
	btn_luz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_luz.add_theme_font_size_override("font_size", 20)
	if _fuente_ui:
		btn_luz.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_luz, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _parqueo_iluminacion_sel else COLOR_BORDE, 10.0)
	btn_luz.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _parqueo_iluminacion_sel else COLOR_TEXTO_SEC)
	btn_luz.pressed.connect(func():
		_parqueo_iluminacion_sel = not _parqueo_iluminacion_sel
		parqueo_iluminacion_cambiada.emit(_parqueo_iluminacion_sel)
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	grid_est.add_child(btn_luz)

	var btn_arb := Button.new()
	btn_arb.text = "🌳 Árboles: ON" if _parqueo_arbolado_sel else "🌳 Árboles: OFF"
	btn_arb.custom_minimum_size = Vector2(0, 56)
	btn_arb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_arb.add_theme_font_size_override("font_size", 20)
	if _fuente_ui:
		btn_arb.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_arb, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _parqueo_arbolado_sel else COLOR_BORDE, 10.0)
	btn_arb.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _parqueo_arbolado_sel else COLOR_TEXTO_SEC)
	btn_arb.pressed.connect(func():
		_parqueo_arbolado_sel = not _parqueo_arbolado_sel
		parqueo_arbolado_cambiado.emit(_parqueo_arbolado_sel)
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	grid_est.add_child(btn_arb)

	# 5. Acciones de Terreno y Borrado
	var hbox_acc := HBoxContainer.new()
	hbox_acc.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_acc)

	var btn_niv := Button.new()
	btn_niv.text = "⫶ Nivelar"
	btn_niv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_niv.custom_minimum_size = Vector2(0, 58)
	btn_niv.add_theme_font_size_override("font_size", 21)
	if _fuente_ui:
		btn_niv.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_niv, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
	btn_niv.pressed.connect(func(): parqueo_nivelar_solicitado.emit())
	hbox_acc.add_child(btn_niv)

	var btn_del := Button.new()
	btn_del.text = "✕ Eliminar"
	btn_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_del.custom_minimum_size = Vector2(0, 58)
	btn_del.add_theme_font_size_override("font_size", 21)
	if _fuente_ui:
		btn_del.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_del, COLOR_CRIMSON_SALIR, Color(1.0, 0.45, 0.45, 0.65), 10.0)
	btn_del.add_theme_color_override("font_color", Color.WHITE)
	btn_del.pressed.connect(func(): parqueo_eliminar_solicitado.emit())
	hbox_acc.add_child(btn_del)

var _concreto_hay_seleccion: bool = false
var _concreto_finalizado: bool = false
var _concreto_num_puntos: int = 8
var _concreto_acabado_sel: int = 0
var _concreto_altura_sel: float = 0.16
var _concreto_bordillo_sel: bool = false
var _concreto_adaptar_terreno_sel: bool = true

func actualizar_estado_concreto_ui(hay_sel: bool, datos: Dictionary) -> void:
	_concreto_hay_seleccion = hay_sel
	if hay_sel:
		_concreto_finalizado = bool(datos.get("finalizado", false))
		_concreto_num_puntos = int(datos.get("num_puntos", 8))
		_concreto_acabado_sel = int(datos.get("acabado", 0))
		_concreto_altura_sel = float(datos.get("altura_losa", 0.16))
		_concreto_bordillo_sel = bool(datos.get("bordillo", false))
		_concreto_adaptar_terreno_sel = bool(datos.get("adaptar_terreno", _concreto_adaptar_terreno_sel))
	else:
		_concreto_finalizado = false
		_concreto_num_puntos = 8
	if _categoria_activa == "concreto":
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func _construir_vista_concreto() -> void:
	# 1. Tarjeta de Estado
	var card_info := PanelContainer.new()
	var borde_estado := Color(0.35, 0.90, 0.52, 0.75) if (_concreto_hay_seleccion and _concreto_finalizado) else (COLOR_AMARILLO_SEL if _concreto_hay_seleccion else COLOR_BORDE)
	_estilar_panel_glass(card_info, Color(0.09, 0.10, 0.12, 0.92), borde_estado, 12.0, 14.0)
	_box_prop_contenido.add_child(card_info)

	var vbox_info := VBoxContainer.new()
	vbox_info.add_theme_constant_override("separation", 6)
	card_info.add_child(vbox_info)

	var lbl_tit := Label.new()
	if _concreto_hay_seleccion:
		lbl_tit.text = ("CONCRETO LISTO (%d pts)" % _concreto_num_puntos) if _concreto_finalizado else ("EDITANDO PUNTOS (%d)" % _concreto_num_puntos)
		lbl_tit.add_theme_color_override("font_color", Color(0.42, 0.94, 0.58) if _concreto_finalizado else COLOR_AMARILLO_SEL)
	else:
		lbl_tit.text = "SUELO DE CONCRETO"
		lbl_tit.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	lbl_tit.add_theme_font_size_override("font_size", 23)
	if _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_tit)

	var lbl_desc := Label.new()
	if _concreto_hay_seleccion and not _concreto_finalizado:
		lbl_desc.text = "Arrastra los puntos amarillos para dar forma al suelo de concreto o agrega más vértices."
	elif _concreto_hay_seleccion:
		lbl_desc.text = "Toca Editar Puntos para seguir moldeando la losa o cambia su acabado."
	else:
		lbl_desc.text = "Crea una losa de concreto con 8 puntos editables (R para rotar) y agrégale más puntos si lo necesitas."
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 19)
	lbl_desc.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_desc.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_desc)

	# 2. Edición de puntos y flujo
	if _concreto_hay_seleccion:
		var card_flujo := PanelContainer.new()
		_estilar_panel_glass(card_flujo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
		_box_prop_contenido.add_child(card_flujo)

		var vbox_flujo := VBoxContainer.new()
		vbox_flujo.add_theme_constant_override("separation", 10)
		card_flujo.add_child(vbox_flujo)

		if not _concreto_finalizado:
			var btn_fin := Button.new()
			btn_fin.text = "✓ FINALIZAR CONCRETO"
			btn_fin.custom_minimum_size = Vector2(0, 60)
			btn_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_fin.add_theme_font_size_override("font_size", 22)
			if _fuente_ui:
				btn_fin.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_fin, Color(0.14, 0.56, 0.30, 0.95), Color(0.35, 0.90, 0.52, 0.95), 10.0)
			btn_fin.add_theme_color_override("font_color", Color.WHITE)
			btn_fin.pressed.connect(func(): concreto_finalizar_solicitado.emit())
			vbox_flujo.add_child(btn_fin)
		else:
			var btn_ed := Button.new()
			btn_ed.text = "✏️ EDITAR PUNTOS"
			btn_ed.custom_minimum_size = Vector2(0, 56)
			btn_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_ed.add_theme_font_size_override("font_size", 22)
			if _fuente_ui:
				btn_ed.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_ed, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
			btn_ed.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			btn_ed.pressed.connect(func(): concreto_editar_puntos_solicitado.emit())
			vbox_flujo.add_child(btn_ed)

		var hbox_pts := HBoxContainer.new()
		hbox_pts.add_theme_constant_override("separation", 8)
		vbox_flujo.add_child(hbox_pts)

		var btn_add_pt := Button.new()
		btn_add_pt.text = "＋ Punto"
		btn_add_pt.custom_minimum_size = Vector2(0, 52)
		btn_add_pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_add_pt.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_add_pt.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_add_pt, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
		btn_add_pt.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		btn_add_pt.pressed.connect(func(): concreto_agregar_punto_solicitado.emit())
		hbox_pts.add_child(btn_add_pt)

		var btn_subdiv := Button.new()
		btn_subdiv.text = "◫ x2 Puntos"
		btn_subdiv.custom_minimum_size = Vector2(0, 52)
		btn_subdiv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_subdiv.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_subdiv.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_subdiv, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
		btn_subdiv.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		btn_subdiv.pressed.connect(func(): concreto_subdividir_solicitado.emit())
		hbox_pts.add_child(btn_subdiv)

		var btn_del_pt := Button.new()
		btn_del_pt.text = "－ Quitar"
		btn_del_pt.custom_minimum_size = Vector2(0, 52)
		btn_del_pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_del_pt.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_del_pt.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_del_pt, COLOR_PANEL_SEC, COLOR_CRIMSON_SALIR, 10.0)
		btn_del_pt.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		btn_del_pt.pressed.connect(func(): concreto_eliminar_punto_solicitado.emit())
		hbox_pts.add_child(btn_del_pt)

		var hbox_rot := HBoxContainer.new()
		hbox_rot.add_theme_constant_override("separation", 6)
		vbox_flujo.add_child(hbox_rot)
		for delta_r in [-90.0, -15.0, 15.0, 90.0]:
			var btn_r := Button.new()
			btn_r.text = ("%+d°" % int(delta_r))
			btn_r.custom_minimum_size = Vector2(0, 46)
			btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_r.add_theme_font_size_override("font_size", 19)
			if _fuente_ui:
				btn_r.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_r, COLOR_PANEL_SEC, COLOR_BORDE, 8.0)
			btn_r.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			var dr := float(delta_r)
			btn_r.pressed.connect(func(): concreto_rotacion_delta_solicitada.emit(dr))
			hbox_rot.add_child(btn_r)

		_crear_fila_slider("Espesor Losa", "act_nivelar", 0.05, 0.80, _concreto_altura_sel, "m", 0.02, func(v):
			_concreto_altura_sel = v
			concreto_altura_cambiada.emit(v)
		)

	var padre_adaptar: VBoxContainer = _box_sliders_contenido if is_instance_valid(_box_sliders_contenido) else _box_prop_contenido
	var btn_adaptar_terreno := Button.new()
	btn_adaptar_terreno.custom_minimum_size = Vector2(0, 50)
	btn_adaptar_terreno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilar_boton(btn_adaptar_terreno, Color(0.18, 0.15, 0.08, 0.92) if _concreto_adaptar_terreno_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _concreto_adaptar_terreno_sel else COLOR_BORDE, 10.0)
	var hbox_adaptar := HBoxContainer.new()
	hbox_adaptar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox_adaptar.offset_left = 14.0
	hbox_adaptar.offset_right = -14.0
	hbox_adaptar.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox_adaptar.add_theme_constant_override("separation", 10)
	hbox_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_adaptar_terreno.add_child(hbox_adaptar)

	var chk_adaptar := CheckBox.new()
	chk_adaptar.button_pressed = _concreto_adaptar_terreno_sel
	chk_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_adaptar.add_child(chk_adaptar)

	var lbl_adaptar := Label.new()
	lbl_adaptar.text = "Adaptar a Terreno"
	lbl_adaptar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_adaptar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_adaptar.add_theme_font_size_override("font_size", 20)
	lbl_adaptar.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _concreto_adaptar_terreno_sel else COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_adaptar.add_theme_font_override("font", _fuente_ui)
	lbl_adaptar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_adaptar.add_child(lbl_adaptar)

	btn_adaptar_terreno.pressed.connect(func():
		_concreto_adaptar_terreno_sel = not _concreto_adaptar_terreno_sel
		chk_adaptar.button_pressed = _concreto_adaptar_terreno_sel
		_estilar_boton(btn_adaptar_terreno, Color(0.18, 0.15, 0.08, 0.92) if _concreto_adaptar_terreno_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _concreto_adaptar_terreno_sel else COLOR_BORDE, 10.0)
		lbl_adaptar.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _concreto_adaptar_terreno_sel else COLOR_TEXTO_PRI)
		concreto_adaptar_terreno_cambiado.emit(_concreto_adaptar_terreno_sel)
	)
	padre_adaptar.add_child(btn_adaptar_terreno)

	# 3. Acabados de Concreto
	var card_acab := PanelContainer.new()
	_estilar_panel_glass(card_acab, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 14.0)
	_box_prop_contenido.add_child(card_acab)

	var vbox_acab := VBoxContainer.new()
	vbox_acab.add_theme_constant_override("separation", 10)
	card_acab.add_child(vbox_acab)

	var lbl_acab := Label.new()
	lbl_acab.text = "ACABADO DE CONCRETO"
	lbl_acab.add_theme_font_size_override("font_size", 21)
	lbl_acab.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_acab.add_theme_font_override("font", _fuente_ui)
	vbox_acab.add_child(lbl_acab)

	var grid_acab := GridContainer.new()
	grid_acab.columns = 2
	grid_acab.add_theme_constant_override("h_separation", 8)
	grid_acab.add_theme_constant_override("v_separation", 8)
	vbox_acab.add_child(grid_acab)

	var acabados := [
		{"id": 0, "nombre": "Concreto Liso"},
		{"id": 1, "nombre": "Losas / Juntas"},
		{"id": 2, "nombre": "Concreto Oscuro"},
		{"id": 3, "nombre": "Adoquín Gris"}
	]
	for ac in acabados:
		var btn_a := Button.new()
		btn_a.text = ac["nombre"]
		btn_a.custom_minimum_size = Vector2(0, 54)
		btn_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_a.add_theme_font_size_override("font_size", 19)
		if _fuente_ui:
			btn_a.add_theme_font_override("font", _fuente_ui)
		var activo: bool = (_concreto_acabado_sel == int(ac["id"]))
		_estilar_boton(btn_a, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if activo else COLOR_BORDE, 10.0)
		btn_a.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI)
		var id_a := int(ac["id"])
		btn_a.pressed.connect(func():
			_concreto_acabado_sel = id_a
			concreto_acabado_cambiado.emit(id_a)
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		grid_acab.add_child(btn_a)

	var btn_bord := Button.new()
	btn_bord.text = "Bordillo: SÍ" if _concreto_bordillo_sel else "Bordillo: NO"
	btn_bord.custom_minimum_size = Vector2(0, 54)
	btn_bord.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_bord.add_theme_font_size_override("font_size", 20)
	if _fuente_ui:
		btn_bord.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_bord, Color(0.18, 0.15, 0.08, 0.92) if _concreto_bordillo_sel else COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if _concreto_bordillo_sel else COLOR_BORDE, 10.0)
	btn_bord.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _concreto_bordillo_sel else COLOR_TEXTO_PRI)
	btn_bord.pressed.connect(func():
		_concreto_bordillo_sel = not _concreto_bordillo_sel
		concreto_bordillo_cambiado.emit(_concreto_bordillo_sel)
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
	)
	_box_prop_contenido.add_child(btn_bord)

	# 4. Nivelar y Eliminar
	var hbox_acc := HBoxContainer.new()
	hbox_acc.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_acc)

	var btn_niv := Button.new()
	btn_niv.text = "⫶ Nivelar"
	btn_niv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_niv.custom_minimum_size = Vector2(0, 58)
	btn_niv.add_theme_font_size_override("font_size", 21)
	if _fuente_ui:
		btn_niv.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_niv, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
	btn_niv.pressed.connect(func(): concreto_nivelar_solicitado.emit())
	hbox_acc.add_child(btn_niv)

	var btn_del := Button.new()
	btn_del.text = "✕ Eliminar"
	btn_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_del.custom_minimum_size = Vector2(0, 58)
	btn_del.add_theme_font_size_override("font_size", 21)
	if _fuente_ui:
		btn_del.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_del, COLOR_CRIMSON_SALIR, Color(1.0, 0.45, 0.45, 0.65), 10.0)
	btn_del.add_theme_color_override("font_color", Color.WHITE)
	btn_del.pressed.connect(func(): concreto_eliminar_solicitado.emit())
	hbox_acc.add_child(btn_del)

var _gasolinera_hay_seleccion: bool = false
var _gasolinera_finalizado: bool = false
var _gasolinera_num_puntos: int = 8
var _gasolinera_bahias_sel: int = 2
var _gasolinera_surtidores_sel: int = 4
var _gasolinera_tipo_techo_sel: int = 0
var _gasolinera_altura_techo_sel: float = 5.2
var _gasolinera_tipo_letrero_sel: int = 0
var _gasolinera_color_pri: Color = Color(0.86, 0.14, 0.14)
var _gasolinera_color_sec: Color = Color(0.95, 0.72, 0.12)
var _gasolinera_color_est: Color = Color(0.88, 0.90, 0.92)
var _gasolinera_adaptar_terreno_sel: bool = true
var _gasolinera_lado_conexion_sel: int = 0
var _gasolinera_conectada_via: bool = false
var _gasolinera_seccion_abierta: String = ""

func actualizar_estado_gasolinera_ui(hay_sel: bool, datos: Dictionary) -> void:
	_gasolinera_hay_seleccion = hay_sel
	if hay_sel:
		_gasolinera_finalizado = bool(datos.get("finalizado", false))
		_gasolinera_num_puntos = int(datos.get("num_puntos", 8))
		_gasolinera_bahias_sel = int(datos.get("cantidad_bahias", 2))
		_gasolinera_surtidores_sel = int(datos.get("cantidad_surtidores", 4))
		_gasolinera_tipo_techo_sel = int(datos.get("tipo_techo", 0))
		_gasolinera_altura_techo_sel = float(datos.get("altura_techo", 5.2))
		_gasolinera_tipo_letrero_sel = int(datos.get("tipo_letrero", 0))
		_gasolinera_color_pri = datos.get("color_primario", _gasolinera_color_pri)
		_gasolinera_color_sec = datos.get("color_secundario", _gasolinera_color_sec)
		_gasolinera_color_est = datos.get("color_estructura", _gasolinera_color_est)
		_gasolinera_adaptar_terreno_sel = bool(datos.get("adaptar_terreno", _gasolinera_adaptar_terreno_sel))
		_gasolinera_lado_conexion_sel = int(datos.get("lado_conexion", 0))
		_gasolinera_conectada_via = bool(datos.get("conectada_via", false))
	else:
		_gasolinera_finalizado = false
		_gasolinera_num_puntos = 8
	if _categoria_activa == "gasolinera":
		_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func _construir_vista_gasolinera() -> void:
	# 1. Tarjeta de Estado (Automotive Glassmorphism)
	var card_info := PanelContainer.new()
	var borde_estado := Color(0.35, 0.90, 0.52, 0.85) if (_gasolinera_hay_seleccion and _gasolinera_finalizado) else (COLOR_AMARILLO_SEL if _gasolinera_hay_seleccion else COLOR_BORDE)
	_estilar_panel_glass(card_info, Color(0.06, 0.07, 0.08, 0.94), borde_estado, 14.0, 16.0)
	_box_prop_contenido.add_child(card_info)

	var vbox_info := VBoxContainer.new()
	vbox_info.add_theme_constant_override("separation", 8)
	card_info.add_child(vbox_info)

	var lbl_tit := Label.new()
	if _gasolinera_hay_seleccion:
		lbl_tit.text = ("✓ GASOLINERA ACTIVA (%d pts)" % _gasolinera_num_puntos) if _gasolinera_finalizado else ("✎ EDITANDO BASE (%d pts)" % _gasolinera_num_puntos)
		lbl_tit.add_theme_color_override("font_color", Color(0.42, 0.94, 0.58) if _gasolinera_finalizado else COLOR_AMARILLO_SEL)
	else:
		lbl_tit.text = "⛽ GASOLINERA PROCEDURAL"
		lbl_tit.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	lbl_tit.add_theme_font_size_override("font_size", 25)
	if _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_tit)

	var lbl_desc := Label.new()
	if _gasolinera_hay_seleccion and not _gasolinera_finalizado:
		lbl_desc.text = "Moldea la base de concreto con los puntos y personaliza bahías, surtidores, techo y colores."
	elif _gasolinera_hay_seleccion:
		lbl_desc.text = "Estación lista para vehículos. Puedes ajustar bahías, techo o colores en tiempo real."
	else:
		lbl_desc.text = "Toca el terreno o pulsa + CREAR GASOLINERA para colocar la base de concreto."
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 19)
	lbl_desc.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_desc.add_theme_font_override("font", _fuente_ui)
	vbox_info.add_child(lbl_desc)

	if not _gasolinera_hay_seleccion:
		return

	# 2. Botón principal de Finalizar / Editar Puntos (siempre accesible)
	if not _gasolinera_finalizado:
		var btn_fin := Button.new()
		btn_fin.text = "✓ FINALIZAR Y ACTIVAR"
		btn_fin.custom_minimum_size = Vector2(0, 68)
		btn_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_fin.add_theme_font_size_override("font_size", 23)
		if _fuente_ui:
			btn_fin.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_fin, Color(0.14, 0.58, 0.32, 0.96), Color(0.38, 0.92, 0.56, 0.95), 12.0)
		btn_fin.add_theme_color_override("font_color", Color.WHITE)
		btn_fin.pressed.connect(func(): gasolinera_finalizar_solicitado.emit())
		_box_prop_contenido.add_child(btn_fin)
	else:
		var btn_ed := Button.new()
		btn_ed.text = "✎ EDITAR PUNTOS DE BASE"
		btn_ed.custom_minimum_size = Vector2(0, 64)
		btn_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_ed.add_theme_font_size_override("font_size", 22)
		if _fuente_ui:
			btn_ed.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_ed, Color(0.16, 0.14, 0.08, 0.92), COLOR_AMARILLO_SEL, 12.0)
		btn_ed.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		btn_ed.pressed.connect(func(): gasolinera_editar_puntos_solicitado.emit())
		_box_prop_contenido.add_child(btn_ed)

	var crear_toggle := func(id_sec: String, titulo: String) -> bool:
		var abierta: bool = (_gasolinera_seccion_abierta == id_sec)
		var btn_tog := Button.new()
		btn_tog.text = ("%s  %s" % ["▼" if abierta else "▶", titulo])
		btn_tog.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn_tog.custom_minimum_size = Vector2(0, 62)
		btn_tog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_tog.add_theme_font_size_override("font_size", 21)
		if _fuente_ui:
			btn_tog.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_tog, Color(0.16, 0.13, 0.07, 0.94) if abierta else Color(0.08, 0.09, 0.11, 0.88), COLOR_AMARILLO_SEL if abierta else COLOR_BORDE, 12.0)
		btn_tog.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if abierta else COLOR_TEXTO_PRI)
		btn_tog.pressed.connect(func():
			_gasolinera_seccion_abierta = "" if abierta else id_sec
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
		)
		_box_prop_contenido.add_child(btn_tog)
		return abierta

	# Sección A: Puntos de Base y Rotación
	if crear_toggle.call("puntos", "📐 Base de Concreto (%d pts)" % _gasolinera_num_puntos):
		var card_flujo := PanelContainer.new()
		_estilar_panel_glass(card_flujo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_flujo)

		var vbox_flujo := VBoxContainer.new()
		vbox_flujo.add_theme_constant_override("separation", 12)
		card_flujo.add_child(vbox_flujo)

		var hbox_pts := HBoxContainer.new()
		hbox_pts.add_theme_constant_override("separation", 10)
		vbox_flujo.add_child(hbox_pts)

		for pt_cfg in [
			{"txt": "＋ Punto", "cb": func(): gasolinera_agregar_punto_solicitado.emit(), "b": COLOR_BORDE},
			{"txt": "÷ Dividir", "cb": func(): gasolinera_subdividir_solicitado.emit(), "b": COLOR_BORDE},
			{"txt": "－ Quitar", "cb": func(): gasolinera_eliminar_punto_solicitado.emit(), "b": COLOR_CRIMSON_SALIR}
		]:
			var b := Button.new()
			b.text = pt_cfg["txt"]
			b.custom_minimum_size = Vector2(0, 56)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 20)
			if _fuente_ui:
				b.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(b, Color(0.08, 0.09, 0.11, 0.85), pt_cfg["b"], 10.0)
			b.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			b.pressed.connect(pt_cfg["cb"])
			hbox_pts.add_child(b)

		var hbox_rot := HBoxContainer.new()
		hbox_rot.add_theme_constant_override("separation", 8)
		vbox_flujo.add_child(hbox_rot)
		for delta_r: float in [-90.0, -15.0, 15.0, 90.0]:
			var btn_r := Button.new()
			btn_r.text = ("%+d°" % int(delta_r))
			btn_r.custom_minimum_size = Vector2(0, 54)
			btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_r.add_theme_font_size_override("font_size", 20)
			if _fuente_ui:
				btn_r.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_r, Color(0.08, 0.09, 0.11, 0.85), COLOR_BORDE, 10.0)
			btn_r.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			var dr: float = delta_r
			btn_r.pressed.connect(func(): gasolinera_rotacion_delta_solicitada.emit(dr))
			hbox_rot.add_child(btn_r)

		var btn_t_a_b := Button.new()
		btn_t_a_b.text = "⫶ Nivelar Terreno a Gasolinera"
		btn_t_a_b.custom_minimum_size = Vector2(0, 56)
		btn_t_a_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_t_a_b.add_theme_font_size_override("font_size", 19)
		if _fuente_ui:
			btn_t_a_b.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_t_a_b, Color(0.08, 0.09, 0.11, 0.88), COLOR_AMARILLO_SEL, 10.0)
		btn_t_a_b.pressed.connect(func(): gasolinera_nivelar_solicitado.emit())
		vbox_flujo.add_child(btn_t_a_b)

	# Sección B: Bahías y Surtidores
	if crear_toggle.call("bahias", "⛽ Bahías (%d) y Surtidores (%d)" % [_gasolinera_bahias_sel, _gasolinera_surtidores_sel]):
		var card_bs := PanelContainer.new()
		_estilar_panel_glass(card_bs, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_bs)

		var vbox_bs := VBoxContainer.new()
		vbox_bs.add_theme_constant_override("separation", 14)
		card_bs.add_child(vbox_bs)

		var cb_bahias := func(nv: int):
			_gasolinera_bahias_sel = nv
			gasolinera_bahias_cambiado.emit(nv)
		var cb_surtidores := func(nv: int):
			_gasolinera_surtidores_sel = nv
			gasolinera_surtidores_cambiado.emit(nv)

		for stp in [
			{"tit": "BAHÍAS / ISLAS", "val": _gasolinera_bahias_sel, "min": 1, "max": 4, "unit": "bahías", "cb": cb_bahias},
			{"tit": "SURTIDORES", "val": _gasolinera_surtidores_sel, "min": 1, "max": 8, "unit": "bombas", "cb": cb_surtidores}
		]:
			var lbl_s := Label.new()
			lbl_s.text = str(stp["tit"])
			lbl_s.add_theme_font_size_override("font_size", 20)
			lbl_s.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			if _fuente_ui:
				lbl_s.add_theme_font_override("font", _fuente_ui)
			vbox_bs.add_child(lbl_s)

			var hbox_stp := HBoxContainer.new()
			hbox_stp.add_theme_constant_override("separation", 10)
			vbox_bs.add_child(hbox_stp)

			var cur_v: int = int(stp["val"])
			var min_v: int = int(stp["min"])
			var max_v: int = int(stp["max"])
			var cb_fn: Callable = stp["cb"]

			var btn_menos := Button.new()
			btn_menos.text = "－"
			btn_menos.custom_minimum_size = Vector2(74, 64)
			btn_menos.add_theme_font_size_override("font_size", 28)
			if _fuente_ui:
				btn_menos.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_menos, Color(0.08, 0.09, 0.11, 0.90), COLOR_AMARILLO_SEL if cur_v > min_v else COLOR_BORDE, 12.0)
			btn_menos.disabled = (cur_v <= min_v)
			btn_menos.pressed.connect(func(): cb_fn.call(maxi(min_v, cur_v - 1)))
			hbox_stp.add_child(btn_menos)

			var badge := PanelContainer.new()
			badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			badge.custom_minimum_size = Vector2(0, 64)
			_estilar_panel_glass(badge, Color(0.06, 0.07, 0.08, 0.95), Color(0.88, 0.68, 0.28, 0.45), 12.0, 8.0)
			var lbl_val := Label.new()
			lbl_val.text = "%d %s" % [cur_v, str(stp["unit"])]
			lbl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_val.add_theme_font_size_override("font_size", 24)
			lbl_val.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			if _fuente_ui:
				lbl_val.add_theme_font_override("font", _fuente_ui)
			badge.add_child(lbl_val)
			hbox_stp.add_child(badge)

			var btn_mas := Button.new()
			btn_mas.text = "＋"
			btn_mas.custom_minimum_size = Vector2(74, 64)
			btn_mas.add_theme_font_size_override("font_size", 28)
			if _fuente_ui:
				btn_mas.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_mas, Color(0.08, 0.09, 0.11, 0.90), COLOR_AMARILLO_SEL if cur_v < max_v else COLOR_BORDE, 12.0)
			btn_mas.disabled = (cur_v >= max_v)
			btn_mas.pressed.connect(func(): cb_fn.call(mini(max_v, cur_v + 1)))
			hbox_stp.add_child(btn_mas)

	# Sección C: Techo Procedural
	if crear_toggle.call("techo", "🏠 Techo Procedural"):
		var card_techo := PanelContainer.new()
		_estilar_panel_glass(card_techo, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_techo)

		var vbox_techo := VBoxContainer.new()
		vbox_techo.add_theme_constant_override("separation", 12)
		card_techo.add_child(vbox_techo)

		var grid_techo := GridContainer.new()
		grid_techo.columns = 2
		grid_techo.add_theme_constant_override("h_separation", 10)
		grid_techo.add_theme_constant_override("v_separation", 10)
		vbox_techo.add_child(grid_techo)

		for tt in [
			{"id": 0, "nom": "▭ Plano Moderno"},
			{"id": 1, "nom": "⌂ Dos Aguas"},
			{"id": 2, "nom": "⌒ Curvo Arco"},
			{"id": 3, "nom": "⌵ Voladizo Ala"}
		]:
			var btn_t := Button.new()
			btn_t.text = tt["nom"]
			btn_t.custom_minimum_size = Vector2(0, 64)
			btn_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_t.add_theme_font_size_override("font_size", 20)
			if _fuente_ui:
				btn_t.add_theme_font_override("font", _fuente_ui)
			var act_t: bool = (_gasolinera_tipo_techo_sel == int(tt["id"]))
			_estilar_boton(btn_t, Color(0.18, 0.15, 0.08, 0.95) if act_t else Color(0.08, 0.09, 0.11, 0.85), COLOR_AMARILLO_SEL if act_t else COLOR_BORDE, 12.0)
			btn_t.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_t else COLOR_TEXTO_PRI)
			var id_t: int = int(tt["id"])
			btn_t.pressed.connect(func():
				_gasolinera_tipo_techo_sel = id_t
				gasolinera_tipo_techo_cambiado.emit(id_t)
			)
			grid_techo.add_child(btn_t)

		_crear_fila_slider("Altura Techo", "act_nivelar", 4.0, 7.5, _gasolinera_altura_techo_sel, "m", 0.1, func(v):
			_gasolinera_altura_techo_sel = v
			gasolinera_altura_techo_cambiada.emit(v)
		)

	# Sección D: Letrero de Precios
	if crear_toggle.call("letrero", "🪧 Letrero de Precios"):
		var card_let := PanelContainer.new()
		_estilar_panel_glass(card_let, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_let)

		var vbox_let := VBoxContainer.new()
		vbox_let.add_theme_constant_override("separation", 10)
		card_let.add_child(vbox_let)

		var lbl_let_tip := Label.new()
		lbl_let_tip.text = "Toca el punto cian para mover el letrero y arrastra su aro dorado para rotarlo."
		lbl_let_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_let_tip.add_theme_font_size_override("font_size", 17)
		lbl_let_tip.add_theme_color_override("font_color", Color(0.45, 0.88, 0.98))
		vbox_let.add_child(lbl_let_tip)

		var grid_let := GridContainer.new()
		grid_let.columns = 2
		grid_let.add_theme_constant_override("h_separation", 10)
		grid_let.add_theme_constant_override("v_separation", 10)
		vbox_let.add_child(grid_let)

		for tl in [
			{"id": 0, "nom": "Monolito Clásico"},
			{"id": 1, "nom": "Torre Moderna"},
			{"id": 2, "nom": "Doble Poste"},
			{"id": 3, "nom": "Tótem Curvo"}
		]:
			var btn_l := Button.new()
			btn_l.text = tl["nom"]
			btn_l.custom_minimum_size = Vector2(0, 60)
			btn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_l.add_theme_font_size_override("font_size", 19)
			if _fuente_ui:
				btn_l.add_theme_font_override("font", _fuente_ui)
			var act_l: bool = (_gasolinera_tipo_letrero_sel == int(tl["id"]))
			_estilar_boton(btn_l, Color(0.18, 0.15, 0.08, 0.95) if act_l else Color(0.08, 0.09, 0.11, 0.85), COLOR_AMARILLO_SEL if act_l else COLOR_BORDE, 12.0)
			btn_l.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_l else COLOR_TEXTO_PRI)
			var id_l: int = int(tl["id"])
			btn_l.pressed.connect(func():
				_gasolinera_tipo_letrero_sel = id_l
				gasolinera_tipo_letrero_cambiado.emit(id_l)
			)
			grid_let.add_child(btn_l)

	# Sección E: Tonos de Color
	if crear_toggle.call("colores", "🎨 Tonos de Color y Marca"):
		var card_col := PanelContainer.new()
		_estilar_panel_glass(card_col, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_col)

		var vbox_col := VBoxContainer.new()
		vbox_col.add_theme_constant_override("separation", 12)
		card_col.add_child(vbox_col)

		var grid_pal := GridContainer.new()
		grid_pal.columns = 2
		grid_pal.add_theme_constant_override("h_separation", 10)
		grid_pal.add_theme_constant_override("v_separation", 10)
		vbox_col.add_child(grid_pal)

		for pal in [
			{"nom": "Rojo / Oro",    "p": Color(0.76, 0.12, 0.12), "s": Color(0.88, 0.66, 0.14), "e": Color(0.84, 0.86, 0.88)},
			{"nom": "Naranja / Graf","p": Color(0.85, 0.36, 0.08), "s": Color(0.20, 0.22, 0.26), "e": Color(0.82, 0.84, 0.86)},
			{"nom": "Verde / Blanco","p": Color(0.10, 0.52, 0.26), "s": Color(0.90, 0.92, 0.94), "e": Color(0.20, 0.22, 0.25)},
			{"nom": "Azul / Plata",  "p": Color(0.12, 0.34, 0.72), "s": Color(0.80, 0.84, 0.88), "e": Color(0.18, 0.20, 0.24)}
		]:
			var btn_pal := Button.new()
			btn_pal.custom_minimum_size = Vector2(0, 60)
			btn_pal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_estilar_boton(btn_pal, Color(0.08, 0.09, 0.11, 0.88), pal["p"], 12.0)

			var hb_p := HBoxContainer.new()
			hb_p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hb_p.offset_left = 10; hb_p.offset_right = -10
			hb_p.add_theme_constant_override("separation", 8)
			hb_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_pal.add_child(hb_p)

			var sw1 := ColorRect.new()
			sw1.color = pal["p"]
			sw1.custom_minimum_size = Vector2(20, 28)
			sw1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sw1.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_p.add_child(sw1)

			var sw2 := ColorRect.new()
			sw2.color = pal["s"]
			sw2.custom_minimum_size = Vector2(14, 28)
			sw2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sw2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_p.add_child(sw2)

			var lbl_p := Label.new()
			lbl_p.text = str(pal["nom"])
			lbl_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_p.add_theme_font_size_override("font_size", 18)
			lbl_p.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			if _fuente_ui:
				lbl_p.add_theme_font_override("font", _fuente_ui)
			lbl_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb_p.add_child(lbl_p)

			var cp: Color = pal["p"]; var cs: Color = pal["s"]; var ce: Color = pal["e"]
			btn_pal.pressed.connect(func():
				_gasolinera_color_pri = cp
				_gasolinera_color_sec = cs
				_gasolinera_color_est = ce
				gasolinera_colores_cambiados.emit(cp, cs, ce)
			)
			grid_pal.add_child(btn_pal)

		var hbox_pick := HBoxContainer.new()
		hbox_pick.add_theme_constant_override("separation", 10)
		vbox_col.add_child(hbox_pick)
		for pk in [
			{"lbl": "Primario", "col": _gasolinera_color_pri, "idx": 0},
			{"lbl": "Acento", "col": _gasolinera_color_sec, "idx": 1},
			{"lbl": "Estructura", "col": _gasolinera_color_est, "idx": 2}
		]:
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 4)
			var l := Label.new()
			l.text = pk["lbl"]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 17)
			l.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
			vb.add_child(l)
			var cpb := ColorPickerButton.new()
			cpb.color = pk["col"]
			cpb.custom_minimum_size = Vector2(0, 56)
			var idx_pk: int = int(pk["idx"])
			cpb.color_changed.connect(func(nc: Color):
				if idx_pk == 0: _gasolinera_color_pri = nc
				elif idx_pk == 1: _gasolinera_color_sec = nc
				else: _gasolinera_color_est = nc
				gasolinera_colores_cambiados.emit(_gasolinera_color_pri, _gasolinera_color_sec, _gasolinera_color_est)
			)
			vb.add_child(cpb)
			hbox_pick.add_child(vb)

	# Sección F: Conectar a Carretera (eligiendo el lado)
	if crear_toggle.call("carretera", "🛣 Conectar a Carretera" + (" ✓" if _gasolinera_conectada_via else "")):
		var card_via := PanelContainer.new()
		_estilar_panel_glass(card_via, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 14.0, 16.0)
		_box_prop_contenido.add_child(card_via)

		var vbox_via := VBoxContainer.new()
		vbox_via.add_theme_constant_override("separation", 10)
		card_via.add_child(vbox_via)

		var lbl_lado := Label.new()
		lbl_lado.text = "ELIGE DESDE QUÉ LADO CONECTAR:"
		lbl_lado.add_theme_font_size_override("font_size", 18)
		lbl_lado.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
		if _fuente_ui:
			lbl_lado.add_theme_font_override("font", _fuente_ui)
		vbox_via.add_child(lbl_lado)

		var grid_lados := GridContainer.new()
		grid_lados.columns = 2
		grid_lados.add_theme_constant_override("h_separation", 10)
		grid_lados.add_theme_constant_override("v_separation", 10)
		vbox_via.add_child(grid_lados)

		for ld in [
			{"id": 0, "nom": "↑ Frontal"},
			{"id": 1, "nom": "→ Derecho"},
			{"id": 2, "nom": "↓ Trasero"},
			{"id": 3, "nom": "← Izquierdo"}
		]:
			var btn_ld := Button.new()
			btn_ld.text = ld["nom"]
			btn_ld.custom_minimum_size = Vector2(0, 56)
			btn_ld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_ld.add_theme_font_size_override("font_size", 19)
			if _fuente_ui:
				btn_ld.add_theme_font_override("font", _fuente_ui)
			var act_ld: bool = (_gasolinera_lado_conexion_sel == int(ld["id"]))
			_estilar_boton(btn_ld, Color(0.18, 0.15, 0.08, 0.95) if act_ld else Color(0.08, 0.09, 0.11, 0.85), COLOR_AMARILLO_SEL if act_ld else COLOR_BORDE, 10.0)
			btn_ld.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_ld else COLOR_TEXTO_PRI)
			var id_ld: int = int(ld["id"])
			btn_ld.pressed.connect(func():
				_gasolinera_lado_conexion_sel = id_ld
				gasolinera_lado_conexion_cambiado.emit(id_ld)
			)
			grid_lados.add_child(btn_ld)

		var hbox_cv := HBoxContainer.new()
		hbox_cv.add_theme_constant_override("separation", 10)
		vbox_via.add_child(hbox_cv)

		var btn_con := Button.new()
		btn_con.text = "🛣 Conectar Carretera"
		btn_con.custom_minimum_size = Vector2(0, 62)
		btn_con.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_con.add_theme_font_size_override("font_size", 20)
		if _fuente_ui:
			btn_con.add_theme_font_override("font", _fuente_ui)
		_estilar_boton(btn_con, Color(0.14, 0.56, 0.30, 0.95), Color(0.35, 0.90, 0.52, 0.95), 12.0)
		btn_con.add_theme_color_override("font_color", Color.WHITE)
		btn_con.pressed.connect(func(): gasolinera_conectar_carretera_solicitado.emit())
		hbox_cv.add_child(btn_con)

		if _gasolinera_conectada_via:
			var btn_desc := Button.new()
			btn_desc.text = "✕ Quitar"
			btn_desc.custom_minimum_size = Vector2(125, 62)
			btn_desc.add_theme_font_size_override("font_size", 19)
			if _fuente_ui:
				btn_desc.add_theme_font_override("font", _fuente_ui)
			_estilar_boton(btn_desc, COLOR_CRIMSON_SALIR, Color(1.0, 0.45, 0.45, 0.70), 12.0)
			btn_desc.add_theme_color_override("font_color", Color.WHITE)
			btn_desc.pressed.connect(func(): gasolinera_desconectar_carretera_solicitado.emit())
			hbox_cv.add_child(btn_desc)

	# 6. Nivelar y Eliminar (Botones amplios de acción final)
	var hbox_acc := HBoxContainer.new()
	hbox_acc.add_theme_constant_override("separation", 12)
	_box_prop_contenido.add_child(hbox_acc)

	var btn_niv := Button.new()
	btn_niv.text = "⫶ Nivelar"
	btn_niv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_niv.custom_minimum_size = Vector2(0, 64)
	btn_niv.add_theme_font_size_override("font_size", 22)
	if _fuente_ui:
		btn_niv.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_niv, Color(0.08, 0.09, 0.11, 0.88), COLOR_AMARILLO_SEL, 12.0)
	btn_niv.pressed.connect(func(): gasolinera_nivelar_solicitado.emit())
	hbox_acc.add_child(btn_niv)

	var btn_del := Button.new()
	btn_del.text = "✕ Eliminar"
	btn_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_del.custom_minimum_size = Vector2(0, 64)
	btn_del.add_theme_font_size_override("font_size", 22)
	if _fuente_ui:
		btn_del.add_theme_font_override("font", _fuente_ui)
	_estilar_boton(btn_del, COLOR_CRIMSON_SALIR, Color(1.0, 0.45, 0.45, 0.70), 12.0)
	btn_del.add_theme_color_override("font_color", Color.WHITE)
	btn_del.pressed.connect(func(): gasolinera_eliminar_solicitado.emit())
	hbox_acc.add_child(btn_del)

func _construir_vista_spawn() -> void:
	var lbl_info := Label.new()
	lbl_info.text = "Selecciona el punto y orientación de inicio para vehículos o peatones al comenzar la simulación."
	lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_info.add_theme_font_size_override("font_size", FONT_TEXTO_INFO) # 18px
	lbl_info.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_info.add_theme_font_override("font", _fuente_ui)
	_box_prop_contenido.add_child(lbl_info)

	var hbox_spw := HBoxContainer.new()
	hbox_spw.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_spw)

	var btn_tipo := Button.new()
	btn_tipo.text = "🔄 Alternar Tipo de Spawn"
	btn_tipo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tipo.custom_minimum_size = Vector2(0, 52)
	btn_tipo.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO) # 21px
	_estilar_boton(btn_tipo, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	if _fuente_ui:
		btn_tipo.add_theme_font_override("font", _fuente_ui)
	btn_tipo.pressed.connect(func(): alternar_modo_spawn_solicitado.emit())
	hbox_spw.add_child(btn_tipo)

	_crear_botones_accion_inferiores(
		func(): rotar_objeto_solicitado.emit(),
		func(): accion_colocar_solicitada.emit(),
		"Rotar Spawn",
		"Fijar Spawn Aquí"
	)

# ── HELPER DE SLIDERS MODERNOS CON READOUT EN VIVO ───────────────────
func _crear_fila_slider(titulo: String, nombre_icono: String, min_val: float, max_val: float, val_defecto: float, sufijo: String, paso: float, callback: Callable) -> void:
	var vbox_item := VBoxContainer.new()
	vbox_item.add_theme_constant_override("separation", 8)
	var destino_slider: VBoxContainer = _box_sliders_contenido if is_instance_valid(_box_sliders_contenido) else _box_prop_contenido
	destino_slider.add_child(vbox_item)

	var hbox_top := HBoxContainer.new()
	hbox_top.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_top.add_theme_constant_override("separation", 10)
	vbox_item.add_child(hbox_top)

	var tex_ico := _cargar_icono_svg(nombre_icono)
	if tex_ico:
		var rect_ico := TextureRect.new()
		rect_ico.texture = tex_ico
		rect_ico.custom_minimum_size = Vector2(28, 28)
		rect_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox_top.add_child(rect_ico)

	var lbl_tit := Label.new()
	lbl_tit.text = titulo
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.add_theme_font_size_override("font_size", FONT_LABEL_SLIDER) # 21px
	lbl_tit.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	hbox_top.add_child(lbl_tit)

	# Readout en badge oscuro como en la imagen de referencia ("25 m", "0.40")
	var badge_readout := PanelContainer.new()
	var sb_readout := StyleBoxFlat.new()
	sb_readout.bg_color = COLOR_FONDO_PRINCIPAL
	sb_readout.border_width_left = 1
	sb_readout.border_width_top = 1
	sb_readout.border_width_right = 1
	sb_readout.border_width_bottom = 1
	sb_readout.border_color = COLOR_BORDE
	sb_readout.corner_radius_top_left = 8
	sb_readout.corner_radius_top_right = 8
	sb_readout.corner_radius_bottom_right = 8
	sb_readout.corner_radius_bottom_left = 8
	sb_readout.content_margin_left = 14
	sb_readout.content_margin_right = 14
	sb_readout.content_margin_top = 4
	sb_readout.content_margin_bottom = 4
	badge_readout.add_theme_stylebox_override("panel", sb_readout)
	hbox_top.add_child(badge_readout)

	var lbl_val := Label.new()
	lbl_val.text = _formatear_valor_readout(val_defecto, sufijo, paso)
	lbl_val.add_theme_font_size_override("font_size", FONT_READOUT_VALOR) # 21px
	lbl_val.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		lbl_val.add_theme_font_override("font", _fuente_ui)
	badge_readout.add_child(lbl_val)
	_dict_readouts[titulo] = lbl_val

	# Slider con estilo moderno táctil
	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = paso
	slider.value = val_defecto
	slider.custom_minimum_size = Vector2(0, 32)
	_estilar_slider_moderno(slider)

	slider.value_changed.connect(func(nuevo_v):
		lbl_val.text = _formatear_valor_readout(nuevo_v, sufijo, paso)
		callback.call(nuevo_v)
	)
	vbox_item.add_child(slider)
	_dict_sliders[titulo] = slider

func _formatear_valor_readout(val: float, sufijo: String, paso: float) -> String:
	var txt := ""
	if paso >= 1.0:
		txt = "%d" % int(round(val))
	elif paso >= 0.1:
		txt = "%.1f" % val
	else:
		txt = "%.2f" % val
	if sufijo != "":
		txt += " " + sufijo
	return txt

func _actualizar_slider_val(titulo: String, nuevo_val: float) -> void:
	if _dict_sliders.has(titulo):
		var sl = _dict_sliders[titulo]
		if is_instance_valid(sl):
			sl.value = nuevo_val
		else:
			_dict_sliders.erase(titulo)

# ── BOTONES DE ACCIÓN INFERIORES ("Restablecer" y "Aplicar") ──────────
func _crear_botones_accion_inferiores(callback_reset: Callable, callback_aplicar: Callable, texto_reset: String = "Restablecer", texto_aplicar: String = "Aplicar") -> void:
	var hbox_acts := HBoxContainer.new()
	hbox_acts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_acts.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_acts)

	# Botón Secundario / Restablecer / Peligro
	_btn_prop_restablecer = Button.new()
	_btn_prop_restablecer.text = " " + texto_reset
	_btn_prop_restablecer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_prop_restablecer.custom_minimum_size = Vector2(0, 52)
	_btn_prop_restablecer.clip_text = true
	_btn_prop_restablecer.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO) # 21px
	if _fuente_ui:
		_btn_prop_restablecer.add_theme_font_override("font", _fuente_ui)

	var es_peligro: bool = texto_reset.begins_with("Eliminar") or texto_reset.begins_with("Demoler") or texto_reset.begins_with("Borrar")
	if es_peligro:
		_estilar_boton(_btn_prop_restablecer, Color(0.20, 0.08, 0.08, 0.92), COLOR_CRIMSON_SALIR, 12.0)
		_btn_prop_restablecer.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85, 1.0))
		var ico_del := _cargar_icono_svg("act_demoler")
		if ico_del:
			_btn_prop_restablecer.icon = ico_del
			_btn_prop_restablecer.expand_icon = true
			_btn_prop_restablecer.add_theme_constant_override("icon_max_width", 22)
	else:
		_estilar_boton(_btn_prop_restablecer, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
		var ico_rst := _cargar_icono_svg("act_restablecer")
		if ico_rst:
			_btn_prop_restablecer.icon = ico_rst
			_btn_prop_restablecer.expand_icon = true
			_btn_prop_restablecer.add_theme_constant_override("icon_max_width", 22)

	_btn_prop_restablecer.pressed.connect(callback_reset)
	hbox_acts.add_child(_btn_prop_restablecer)

	# Botón Primario / Aplicar / Acción principal
	_btn_prop_aplicar = Button.new()
	_btn_prop_aplicar.text = " " + texto_aplicar
	_btn_prop_aplicar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_prop_aplicar.custom_minimum_size = Vector2(0, 52)
	_btn_prop_aplicar.clip_text = true
	_estilar_boton(_btn_prop_aplicar, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	_btn_prop_aplicar.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	_btn_prop_aplicar.add_theme_font_size_override("font_size", FONT_BOTON_ACCION) # 24px
	if _fuente_ui:
		_btn_prop_aplicar.add_theme_font_override("font", _fuente_ui)
	var ico_apl := _cargar_icono_svg("act_aplicar")
	if ico_apl:
		_btn_prop_aplicar.icon = ico_apl
		_btn_prop_aplicar.expand_icon = true
		_btn_prop_aplicar.add_theme_constant_override("icon_max_width", 24)

	_btn_colocar_grande = _btn_prop_aplicar

	_btn_prop_aplicar.pressed.connect(func():
		if is_inside_tree():
			var tween = create_tween()
			tween.tween_property(_btn_prop_aplicar, "scale", Vector2(0.96, 0.96), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(_btn_prop_aplicar, "scale", Vector2(1.0, 1.0), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		callback_aplicar.call()
	)
	hbox_acts.add_child(_btn_prop_aplicar)

# ── LLENADO DE LA CUADRÍCULA DE HERRAMIENTAS (ZONA C) ─────────────────
func _vincular_click_sin_arrastre_scroll(btn: Button, scroll: ScrollContainer, callback: Callable) -> void:
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	var drag_state := {"ini": Vector2.ZERO, "scroll_ini": 0}
	btn.button_down.connect(func():
		drag_state["ini"] = get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
		drag_state["scroll_ini"] = scroll.scroll_vertical if is_instance_valid(scroll) else 0
	)
	btn.pressed.connect(func():
		var pos_fin := get_viewport().get_mouse_position() if get_viewport() else Vector2.ZERO
		var d_px: float = pos_fin.distance_to(drag_state["ini"])
		var d_sc: int = absi((scroll.scroll_vertical if is_instance_valid(scroll) else 0) - int(drag_state["scroll_ini"]))
		if d_px < 24.0 and d_sc < 16:
			callback.call()
	)

func _refrescar_grid_herramientas(cat_id: String) -> void:
	for child in _grid_herramientas.get_children():
		_grid_herramientas.remove_child(child)
		child.queue_free()
	if _box_herramientas:
		for child in _box_herramientas.get_children():
			if child != _grid_herramientas:
				_box_herramientas.remove_child(child)
				child.queue_free()
	_dict_botones_herramientas.clear()
	_btn_superficies_via.clear()

	var lista_tools: Array = []
	match cat_id:
		"terreno":
			lista_tools = [
				{"id": "elevar", "nombre": "Elevar", "ico": "terreno_elevar", "sec": "Esculpir", "desc": "Levanta el terreno con el pincel"},
				{"id": "bajar", "nombre": "Bajar", "ico": "terreno_bajar", "sec": "Esculpir", "desc": "Excava y baja el terreno"},
				{"id": "aplanar", "nombre": "Aplanar", "ico": "terreno_aplanar", "sec": "Esculpir", "desc": "Iguala el terreno a una altura fija"},
				{"id": "suavizar", "nombre": "Suavizar", "ico": "terreno_suavizar", "sec": "Esculpir", "desc": "Suaviza las irregularidades del terreno"},
				{"id": "pendiente", "nombre": "Rampa", "ico": "terreno_rampa", "sec": "Esculpir", "desc": "Crea rampas con inclinación uniforme"},
				{"id": "pintar", "nombre": "Pintar", "ico": "terreno_pintar", "sec": "Texturas", "desc": "Pinta texturas sobre el terreno"}
			]
		"vias":
			# Pestañas de biblioteca: Vías / Cruces / Rotondas / Accesorios
			if _box_herramientas:
				var vbox_tabs := VBoxContainer.new()
				vbox_tabs.add_theme_constant_override("separation", 6)
				vbox_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var secs_vias: Array = [
					{"id": "vias", "nom": "Vías", "ico": "via_calle_2"},
					{"id": "cruces", "nom": "Cruces", "ico": "via_cruce_4"},
					{"id": "rotondas", "nom": "Rotondas", "ico": "via_rotonda"},
					{"id": "accesorios", "nom": "Accesorios", "ico": "via_equipamiento"}
				]
				for sec: Dictionary in secs_vias:
					var s_id: String = sec["id"]
					var btn_sec := Button.new()
					btn_sec.text = str(sec["nom"])
					btn_sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					btn_sec.custom_minimum_size = Vector2(0, 56)
					btn_sec.alignment = HORIZONTAL_ALIGNMENT_LEFT
					btn_sec.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
					btn_sec.expand_icon = true
					btn_sec.focus_mode = Control.FOCUS_NONE
					btn_sec.add_theme_font_size_override("font_size", 21)
					btn_sec.add_theme_constant_override("icon_max_width", 30)
					btn_sec.add_theme_constant_override("h_separation", 12)
					if _fuente_ui:
						btn_sec.add_theme_font_override("font", _fuente_ui)
					var ico_sec := _cargar_icono_svg(str(sec["ico"]))
					if ico_sec:
						btn_sec.icon = ico_sec
					var es_sec_act: bool = (_seccion_vias_library == s_id)
					_estilar_boton(btn_sec, Color(0.18, 0.14, 0.07, 0.94) if es_sec_act else Color(0.08, 0.09, 0.11, 0.72), COLOR_AMARILLO_SEL if es_sec_act else Color(0.78, 0.81, 0.85, 0.18), 10.0)
					btn_sec.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_sec_act else COLOR_TEXTO_PRI)
					btn_sec.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL if es_sec_act else COLOR_TEXTO_SEC)
					_vincular_click_sin_arrastre_scroll(btn_sec, _scroll_herramientas, func():
						_seccion_vias_library = s_id
						_refrescar_grid_herramientas("vias")
						_mostrar_panel_carriles_via(s_id == "vias")
						if s_id == "accesorios" and not (_subherramienta_activa in ["reductor_velocidad", "equipamiento_vias", "aceras"]):
							_seleccionar_subherramienta("reductor_velocidad")
						elif s_id == "rotondas" and _subherramienta_activa != "rotonda":
							_seleccionar_subherramienta("rotonda")
						elif s_id == "cruces" and not (_subherramienta_activa in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"]):
							_seleccionar_subherramienta("cruce_4")
					)
					vbox_tabs.add_child(btn_sec)
				_box_herramientas.add_child(vbox_tabs)
				_box_herramientas.move_child(vbox_tabs, 0)

			match _seccion_vias_library:
				"cruces":
					lista_tools = [
						{"id": "cruce_4", "nombre": "Cruce 4 Vías", "ico": "via_cruce_4", "desc": "Cruce procedural de 4 ramales (+) con semáforo/pare/ceda"},
						{"id": "cruce_t", "nombre": "Cruce en T", "ico": "via_cruce_t", "desc": "Cruce procedural de 3 ramales en T"},
						{"id": "cruce_y", "nombre": "Cruce en Y", "ico": "via_cruce_t", "desc": "Cruce procedural de 3 ramales en Y"},
						{"id": "cruce_5", "nombre": "Cruce 5 Vías", "ico": "via_cruce_4", "desc": "Cruce procedural de 5 ramales"},
						{"id": "cruce_6", "nombre": "Cruce 6 Vías", "ico": "via_cruce_4", "desc": "Cruce procedural de 6 ramales"}
					]
				"rotondas":
					lista_tools = [
						{"id": "rotonda", "nombre": "Rotonda", "ico": "via_rotonda", "desc": "Coloca una rotonda con salidas configurables"}
					]
				"accesorios":
					lista_tools = [
						{"id": "aceras", "nombre": "Aceras", "ico": "via_aceras", "sec": "Aceras", "desc": "Selecciona un punto de via, crea una vista previa y arrastra sus flechas"},
						{"id": "reductor_velocidad", "nombre": "Policía Acostado", "ico": "via_equipamiento", "sec": "Reductores", "desc": "Coloca un policía acostado realista sobre cualquier carretera"},
						{"id": "equipamiento_vias", "nombre": "Equipar Tramo", "ico": "via_equipamiento", "sec": "Tramo Vial", "desc": "Instala aceras, bermas, postes, pasos peatonales y más"}
					]
				_:
					lista_tools = [
						{"id": "sup_asfalto", "nombre": "Asfalto", "ico": "sup_asfalto", "sec": "Superficie", "desc": "Carretera asfaltada. Elige los carriles en el panel lateral."},
						{"id": "sup_adoquin", "nombre": "Adoquín", "ico": "via_adoquin", "sec": "Superficie", "desc": "Carretera de adoquín. Elige los carriles en el panel lateral."},
						{"id": "sup_arena", "nombre": "Arena", "ico": "sup_arena", "sec": "Superficie", "desc": "Camino de arena. Elige los carriles en el panel lateral."},
						{"id": "sup_cemento", "nombre": "Cemento", "ico": "sup_cemento", "sec": "Superficie", "desc": "Carretera de cemento. Elige los carriles en el panel lateral."},
						{"id": "sup_tierra", "nombre": "Tierra", "ico": "sup_tierra", "sec": "Superficie", "desc": "Carretera de tierra. Elige los carriles en el panel lateral."},
						{"id": "sup_cintas", "nombre": "Cintas", "ico": "sup_cintas", "sec": "Superficie", "desc": "Trocha con cintas de concreto (placa huella)."}
					]
		"ciudad":
			if _box_herramientas:
				var vbox_tabs_c := VBoxContainer.new()
				vbox_tabs_c.add_theme_constant_override("separation", 6)
				vbox_tabs_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var secs_ciudad: Array = [
					{"id": "edificios", "nom": "Edificios", "ico": "ciudad_casas"},
					{"id": "urbanismo", "nom": "Urbanismo", "ico": "act_grid"}
				]
				for sec_c: Dictionary in secs_ciudad:
					var sc_id: String = sec_c["id"]
					var btn_sc := Button.new()
					btn_sc.text = str(sec_c["nom"])
					btn_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					btn_sc.custom_minimum_size = Vector2(0, 62)
					btn_sc.alignment = HORIZONTAL_ALIGNMENT_LEFT
					btn_sc.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
					btn_sc.expand_icon = true
					btn_sc.focus_mode = Control.FOCUS_NONE
					btn_sc.add_theme_font_size_override("font_size", 24)
					btn_sc.add_theme_constant_override("icon_max_width", 34)
					btn_sc.add_theme_constant_override("h_separation", 12)
					if _fuente_ui:
						btn_sc.add_theme_font_override("font", _fuente_ui)
					var ico_sc := _cargar_icono_svg(str(sec_c["ico"]))
					if ico_sc:
						btn_sc.icon = ico_sc
					var es_sc_act: bool = (_seccion_ciudad_library == sc_id)
					_estilar_boton(btn_sc, Color(0.18, 0.14, 0.07, 0.94) if es_sc_act else Color(0.08, 0.09, 0.11, 0.72), COLOR_AMARILLO_SEL if es_sc_act else Color(0.78, 0.81, 0.85, 0.18), 10.0)
					btn_sc.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_sc_act else COLOR_TEXTO_PRI)
					btn_sc.add_theme_color_override("icon_normal_color", COLOR_AMARILLO_SEL if es_sc_act else COLOR_TEXTO_SEC)
					_vincular_click_sin_arrastre_scroll(btn_sc, _scroll_herramientas, func():
						_seccion_ciudad_library = sc_id
						_refrescar_grid_herramientas("ciudad")
					)
					vbox_tabs_c.add_child(btn_sc)
				_box_herramientas.add_child(vbox_tabs_c)
				_box_herramientas.move_child(vbox_tabs_c, 0)

			match _seccion_ciudad_library:
				"urbanismo":
					lista_tools = [
						{"id": "crear_casa_modular", "nombre": "Crear Casa", "ico": "ciudad_modular", "desc": "Diseña una casa a tu gusto paso a paso"},
						{"id": "auto_casas", "nombre": "Auto-Casas", "ico": "ciudad_casas", "desc": "Genera casas automáticamente"},
						{"id": "zonificar", "nombre": "Zonificar", "ico": "act_grid", "desc": "Asigna uso de suelo por zona"}
					]
				_:
					lista_tools = [
						{"id": "res", "nombre": "Casas", "ico": "ciudad_casas", "sec": "Categorías", "desc": "Edificaciones residenciales"},
						{"id": "com", "nombre": "Comercio", "ico": "ciudad_comercio", "sec": "Categorías", "desc": "Locales y edificios comerciales"},
						{"id": "ind", "nombre": "Industria", "ico": "ciudad_industria", "sec": "Categorías", "desc": "Bodegas y naves industriales"},
						{"id": "inst", "nombre": "Servicios", "ico": "ciudad_servicios", "sec": "Categorías", "desc": "Servicios públicos y cívicos"},
						{"id": "zonas", "nombre": "Zonas", "ico": "cat_logistica", "sec": "Categorías", "desc": "Puntos de carga, descarga y logística"}
					]
		"vegetacion":
			lista_tools = [
				{"id": "follaje", "nombre": "Follaje 3D", "ico": "terreno_cesped", "desc": "Pinta césped y follaje 3D"},
				{"id": "dispersion", "nombre": "Árboles", "ico": "cat_vegetacion", "desc": "Dispersa árboles con el pincel"}
			]
		"muros":
			lista_tools = [
				{"id": "muro_colocar", "nombre": "Trazar", "ico": "act_colocar", "sec": "Trazado", "desc": "Traza muros y cercas"},
				{"id": "muro_finalizar", "nombre": "Finalizar", "ico": "act_aplicar", "sec": "Trazado", "desc": "Cierra el tramo de muro"},
				{"id": "muro_deshacer", "nombre": "Deshacer", "ico": "act_deshacer", "sec": "Trazado", "desc": "Quita el último punto del muro"},
				{"id": "muro_borrar", "nombre": "Borrar", "ico": "act_demoler", "sec": "Edición", "desc": "Borra muros existentes"}
			]
		"parqueo":
			lista_tools = [
				{"id": "parqueo_crear", "nombre": "Crear", "ico": "act_colocar", "sec": "Construir", "desc": "Dibuja una zona de parqueo"},
				{"id": "parqueo_editar", "nombre": "Esquinas", "ico": "act_puntos", "sec": "Construir", "desc": "Ajusta las esquinas del parqueo"},
				{"id": "parqueo_nivelar", "nombre": "Nivelar", "ico": "act_nivelar", "sec": "Construir", "desc": "Nivela el terreno del parqueo"},
				{"id": "parqueo_borrar", "nombre": "Borrar", "ico": "act_demoler", "sec": "Edición", "desc": "Borra parqueos existentes"}
			]
		"concreto":
			lista_tools = [
				{"id": "concreto_crear", "nombre": "Crear", "ico": "act_colocar", "sec": "Construir", "desc": "Dibuja una placa de concreto"},
				{"id": "concreto_editar", "nombre": "Puntos", "ico": "act_puntos", "sec": "Construir", "desc": "Edita los puntos de la placa"},
				{"id": "concreto_nivelar", "nombre": "Nivelar", "ico": "act_nivelar", "sec": "Construir", "desc": "Nivela el terreno bajo la placa"},
				{"id": "concreto_borrar", "nombre": "Borrar", "ico": "act_demoler", "sec": "Edición", "desc": "Borra placas de concreto"}
			]
		"gasolinera":
			lista_tools = [
				{"id": "gasolinera_crear", "nombre": "Crear", "ico": "act_colocar", "sec": "Construir", "desc": "Crea una estación de servicio"},
				{"id": "gasolinera_editar", "nombre": "Puntos", "ico": "act_puntos", "sec": "Construir", "desc": "Edita los puntos del lote"},
				{"id": "gasolinera_nivelar", "nombre": "Nivelar", "ico": "act_nivelar", "sec": "Construir", "desc": "Nivela el terreno de la estación"},
				{"id": "gasolinera_borrar", "nombre": "Borrar", "ico": "act_demoler", "sec": "Edición", "desc": "Borra gasolineras"}
			]
		"agua":
			lista_tools = [
				{"id": "lago", "nombre": "Lago", "ico": "terreno_agua", "sec": "Cuerpos de agua", "desc": "Crea un lago con radio y profundidad"},
				{"id": "rio", "nombre": "Río", "ico": "terreno_rio", "sec": "Cuerpos de agua", "desc": "Traza un río con ancho ajustable"},
				{"id": "cuenca", "nombre": "Cuenca", "ico": "terreno_cuenca", "sec": "Cuerpos de agua", "desc": "Excava una cuenca natural"},
				{"id": "nivel", "nombre": "Nivel", "ico": "act_nivelar", "sec": "Edición", "desc": "Ajusta el nivel del agua"},
				{"id": "limpiar", "nombre": "Limpiar", "ico": "act_demoler", "sec": "Edición", "desc": "Elimina cuerpos de agua"}
			]
		"spawn":
			lista_tools = [
				{"id": "vehiculo", "nombre": "Vehículo", "ico": "cat_spawn", "desc": "Punto de aparición de vehículos"},
				{"id": "jugador", "nombre": "Jugador", "ico": "cat_spawn", "desc": "Punto de aparición del jugador"},
				{"id": "rotar", "nombre": "Rotar", "ico": "act_rotar", "desc": "Rota el punto de aparición"}
			]
		"trafico":
			lista_tools = [
				{"id": "densidad", "nombre": "Densidad", "ico": "cat_trafico", "desc": "Densidad de tráfico en la vía"},
				{"id": "sentidos", "nombre": "Sentidos", "ico": "via_conectar", "desc": "Define el sentido de circulación"},
				{"id": "semaforos", "nombre": "Semáforos", "ico": "via_equipamiento", "desc": "Semaforiza los cruces"}
			]

	_actualizar_cabecera_herramientas(cat_id, lista_tools.size())

	var sec_actual: String = ""
	if cat_id != "vias":
		_mostrar_panel_carriles_via(false)
	for t: Dictionary in lista_tools:
		var sec_t: String = str(t.get("sec", ""))
		if not sec_t.is_empty() and sec_t != sec_actual:
			sec_actual = sec_t
			_agregar_etiqueta_seccion_herramientas(sec_t)

		var btn_t := Button.new()
		btn_t.text = str(t["nombre"])
		btn_t.tooltip_text = str(t.get("desc", t["nombre"]))
		btn_t.custom_minimum_size = Vector2(0, 112)
		btn_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_t.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_t.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_t.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn_t.focus_mode = Control.FOCUS_NONE
		btn_t.add_theme_font_size_override("font_size", 24)
		if _fuente_ui:
			btn_t.add_theme_font_override("font", _fuente_ui)

		var ico := _cargar_icono_svg(str(t["ico"]))
		if not ico:
			ico = _cargar_icono_svg("cat_" + cat_id)
		if ico:
			btn_t.icon = ico
			btn_t.expand_icon = true
			btn_t.add_theme_constant_override("icon_max_width", 60)

		var tool_id: String = t["id"]
		if tool_id.begins_with("sup_"):
			_btn_superficies_via[tool_id] = btn_t
			_vincular_click_sin_arrastre_scroll(btn_t, _scroll_herramientas, func(): _seleccionar_superficie_via(tool_id))
		else:
			_vincular_click_sin_arrastre_scroll(btn_t, _scroll_herramientas, func(): _seleccionar_subherramienta(tool_id))
		_grid_herramientas.add_child(btn_t)
		_dict_botones_herramientas[tool_id] = btn_t

	_actualizar_estilo_botones_herramientas()
	call_deferred("_ajustar_tamano_panel_herramientas")

func _actualizar_cabecera_herramientas(cat_id: String, total: int) -> void:
	if not is_instance_valid(_lbl_tools_titulo):
		return
	var info: Dictionary = INFO_CATEGORIAS_HERRAMIENTAS.get(cat_id, {"nom": str(cat_id).capitalize(), "ico": "cat_" + cat_id})
	_lbl_tools_titulo.text = str(info["nom"])
	_lbl_tools_titulo.tooltip_text = "%d herramienta(s) disponibles" % total
	if is_instance_valid(_ico_tools_header):
		_ico_tools_header.texture = _cargar_icono_svg(str(info["ico"]))

func _agregar_etiqueta_seccion_herramientas(texto: String) -> void:
	var lbl := Label.new()
	lbl.text = texto.to_upper()
	lbl.custom_minimum_size = Vector2(0, 18)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.79, 0.95))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	_grid_herramientas.add_child(lbl)

func _seleccionar_subherramienta(tool_id: String) -> void:
	if tool_id.begins_with("rotonda_"):
		var n_sal: int = clampi(int(tool_id.trim_prefix("rotonda_")), 3, 12)
		_rotonda_salidas_activa = n_sal
		rotonda_salidas_cambiada.emit(_rotonda_salidas_activa)
		tool_id = "rotonda"

	match tool_id:
		"rotar":
			rotar_objeto_solicitado.emit()
			return
		"demoler":
			if _categoria_activa == "vias":
				_alternar_demoler_vias()
				return
			_modo_demolicion_activo = not _modo_demolicion_activo
			demolicion_alternada.emit(_modo_demolicion_activo)
			_actualizar_estilo_botones_herramientas()
			_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)
			return
		"crear_casa_modular":
			_id_item_activo = "casa_modular"
			disenador_casa_solicitado.emit(false)
			return
		"construir":
			_subherramienta_activa = "res"
			_seccion_biblioteca_activa = "01_Residencial"
			_actualizar_estilo_botones_herramientas()
			subherramienta_seleccionada.emit("res")
			_actualizar_panel_contextual(_categoria_activa, "res")
			return
		"grid", "snap":
			_snap_grid_activo = not _snap_grid_activo
			snap_cuadricula_alternado.emit(_snap_grid_activo)
			mostrar_notificacion("Snap a cuadrícula: " + ("ACTIVADO" if _snap_grid_activo else "DESACTIVADO"))
			return
		"auto_nivelar":
			_auto_nivelar_vias_activo = not _auto_nivelar_vias_activo
			auto_nivelar_vias_alternado.emit(_auto_nivelar_vias_activo)
			_actualizar_estilo_botones_herramientas()
			mostrar_notificacion("Auto-nivelar al trazar: " + ("ACTIVADO" if _auto_nivelar_vias_activo else "DESACTIVADO"))
			return
		"conectar":
			conectar_vias_solicitado.emit()
			return
		"nivelar":
			nivelar_terreno_vias_solicitado.emit()
			return
		"conectores_cruce", "prioridad_cruce":
			if _modo_camara_movil != "seleccionar":
				_alternar_modo_camara_movil("seleccionar")
			cruce_acceso_directo_solicitado.emit("conectores" if tool_id == "conectores_cruce" else "prioridad")
			return
		"dispersion":
			if _especie_vegetacion_activa == "" or _especie_vegetacion_activa == "follaje":
				_especie_vegetacion_activa = "arbol_sabanero"
			_subherramienta_activa = _especie_vegetacion_activa
			_id_item_activo = _especie_vegetacion_activa
			_actualizar_estilo_botones_herramientas()
			subherramienta_seleccionada.emit(_especie_vegetacion_activa)
			_actualizar_panel_contextual(_categoria_activa, _especie_vegetacion_activa)
			return
		"borrar":
			borrar_dispersion_vegetacion_solicitado.emit()
			return
		"muro_finalizar":
			muro_finalizar_tramo_solicitado.emit()
			return
		"muro_deshacer":
			muro_deshacer_solicitado.emit()
			return
		"muro_borrar":
			muro_borrar_solicitado.emit()
			return

	if _modo_demolicion_activo and not (tool_id in ["demoler", "rotar", "crear_casa_modular"]):
		_modo_demolicion_activo = false
		demolicion_alternada.emit(false)
	_subherramienta_activa = tool_id
	_id_item_activo = tool_id
	if _categoria_activa == "vegetacion" and tool_id != "follaje":
		_especie_vegetacion_activa = tool_id
	if (_categoria_activa != "vegetacion" or _especie_vegetacion_activa != "arboleda_grupo" or tool_id == "follaje") and _zona_roja_arboleda_activa:
		_zona_roja_arboleda_activa = false
		zona_roja_arboleda_alternada.emit(false)

	_actualizar_estilo_botones_herramientas()
	if tool_id == "pintar":
		subherramienta_seleccionada.emit("pintar_" + _material_pintura_activo)
	else:
		subherramienta_seleccionada.emit(tool_id)
	_actualizar_panel_contextual(_categoria_activa, tool_id)

func _actualizar_estilo_botones_herramientas() -> void:
	for t_id in _dict_botones_herramientas:
		var btn: Button = _dict_botones_herramientas[t_id]
		var es_zona_logistica: bool = (_categoria_activa == "ciudad") and (_subherramienta_activa in ["zonas", "zona_carga", "zona_descarga", "zona_alquiler_trailer"])
		var es_demoler_act: bool = (t_id == "demoler" and _modo_demolicion_activo)
		var es_arboles_act: bool = (t_id == "dispersion" and _categoria_activa == "vegetacion" and _subherramienta_activa != "follaje")
		var es_superficie_act: bool = str(t_id).begins_with("sup_") and (str(t_id) == _id_superficie_actual())
		var es_activo: bool = (t_id == _subherramienta_activa) or es_superficie_act or (t_id == "zonas" and es_zona_logistica) or (t_id == "auto_nivelar" and _auto_nivelar_vias_activo) or (_subherramienta_activa == "rotonda" and t_id == ("rotonda_%d" % _rotonda_salidas_activa)) or es_demoler_act or es_arboles_act
		var sb_normal := StyleBoxFlat.new()
		sb_normal.set_corner_radius_all(12)
		sb_normal.content_margin_left = 12
		sb_normal.content_margin_right = 12
		sb_normal.content_margin_top = 12
		sb_normal.content_margin_bottom = 10

		if es_activo:
			sb_normal.bg_color = Color(0.18, 0.14, 0.07, 0.94)
			sb_normal.set_border_width_all(2)
			sb_normal.border_color = Color(0.88, 0.68, 0.28, 0.95)
			sb_normal.shadow_color = Color(0.88, 0.68, 0.28, 0.30)
			sb_normal.shadow_size = 8
			btn.add_theme_stylebox_override("normal", sb_normal)
			btn.add_theme_stylebox_override("hover", sb_normal)
			btn.add_theme_stylebox_override("pressed", sb_normal)
			btn.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			btn.add_theme_color_override("icon_normal_color", Color(1.0, 0.86, 0.45))
			btn.add_theme_color_override("icon_hover_color", Color.WHITE)
			btn.add_theme_color_override("icon_pressed_color", Color.WHITE)
		else:
			sb_normal.bg_color = Color(0.08, 0.09, 0.11, 0.84)
			sb_normal.set_border_width_all(1)
			sb_normal.border_color = Color(0.78, 0.81, 0.85, 0.22)
			sb_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
			sb_normal.shadow_size = 5
			var sb_hover := sb_normal.duplicate() as StyleBoxFlat
			sb_hover.bg_color = Color(0.13, 0.15, 0.19, 0.92)
			sb_hover.border_color = Color(0.88, 0.68, 0.28, 0.55)
			var sb_pressed := sb_normal.duplicate() as StyleBoxFlat
			sb_pressed.bg_color = Color(0.16, 0.13, 0.08, 0.95)
			sb_pressed.border_color = Color(0.88, 0.68, 0.28, 0.75)
			btn.add_theme_stylebox_override("normal", sb_normal)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_pressed)
			btn.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
			btn.add_theme_color_override("icon_normal_color", Color(0.92, 0.94, 0.97))
			btn.add_theme_color_override("icon_hover_color", COLOR_AMARILLO_SEL)
			btn.add_theme_color_override("icon_pressed_color", COLOR_AMARILLO_SEL)

# ── 4. HUD INFERIOR IZQUIERDO: BRÚJULA / MINIMAPA Y TELEMETRÍA ───────
func _construir_hud_inferior_izquierdo(padre: Control) -> void:
	_hud_inferior_izquierdo = HBoxContainer.new()
	_hud_inferior_izquierdo.name = "HUDInferiorIzquierdo"
	_hud_inferior_izquierdo.anchor_left = 0.0
	_hud_inferior_izquierdo.anchor_right = 1.0
	_hud_inferior_izquierdo.anchor_top = 1.0
	_hud_inferior_izquierdo.anchor_bottom = 1.0
	_hud_inferior_izquierdo.offset_left = 116.0
	_hud_inferior_izquierdo.offset_right = -496.0
	_hud_inferior_izquierdo.offset_top = -76.0
	_hud_inferior_izquierdo.offset_bottom = -16.0
	_hud_inferior_izquierdo.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_inferior_izquierdo.add_theme_constant_override("separation", 12)
	padre.add_child(_hud_inferior_izquierdo)

	# Card larga horizontal abajo con Brújula + FPS + Resolución del Mapa
	_panel_telemetria = PanelContainer.new()
	_panel_telemetria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_telemetria.custom_minimum_size = Vector2(360, 56)
	_estilar_panel_glass(_panel_telemetria, COLOR_PANEL, COLOR_BORDE, 14.0, 8.0)
	_hud_inferior_izquierdo.add_child(_panel_telemetria)

	var hbox_tel := HBoxContainer.new()
	hbox_tel.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox_tel.add_theme_constant_override("separation", 16)
	_panel_telemetria.add_child(hbox_tel)

	# Widget de Brújula circular compacto
	_widget_brujula = Control.new()
	_widget_brujula.name = "WidgetBrujula"
	_widget_brujula.custom_minimum_size = Vector2(46, 46)
	_widget_brujula.draw.connect(_dibujar_brujula_fallback)
	hbox_tel.add_child(_widget_brujula)

	_lbl_fps = Label.new()
	_lbl_fps.text = "FPS: 60"
	_lbl_fps.add_theme_font_size_override("font_size", 19)
	_lbl_fps.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		_lbl_fps.add_theme_font_override("font", _fuente_ui)
	hbox_tel.add_child(_lbl_fps)

	var sep_tel := VSeparator.new()
	hbox_tel.add_child(sep_tel)

	var hbox_map := HBoxContainer.new()
	hbox_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_map.add_theme_constant_override("separation", 8)
	hbox_tel.add_child(hbox_map)

	var lbl_ico_net := Label.new()
	lbl_ico_net.text = "📶"
	lbl_ico_net.add_theme_font_size_override("font_size", 17)
	lbl_ico_net.add_theme_color_override("font_color", COLOR_VERDE_ACTIVO)
	hbox_map.add_child(lbl_ico_net)

	_lbl_mapa_res = Label.new()
	_lbl_mapa_res.text = "Mapa: 1024 x 1024"
	_lbl_mapa_res.add_theme_font_size_override("font_size", 18)
	_lbl_mapa_res.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		_lbl_mapa_res.add_theme_font_override("font", _fuente_ui)
	hbox_map.add_child(_lbl_mapa_res)

func _dibujar_brujula_fallback() -> void:
	var r := 20.0
	var c := Vector2(23, 23)
	_widget_brujula.draw_circle(c, r, COLOR_PANEL)
	_widget_brujula.draw_arc(c, r, 0.0, TAU, 36, COLOR_BORDE, 1.8)
	_widget_brujula.draw_string(ThemeDB.fallback_font, c + Vector2(-4, -r + 12), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, COLOR_AMARILLO_SEL)

	var cam := get_viewport().get_camera_3d()
	var yaw: float = cam.global_rotation.y if cam else 0.0
	var p_top := c + Vector2(0, -13).rotated(-yaw)
	var p_der := c + Vector2(5, 7).rotated(-yaw)
	var p_not := c + Vector2(0, 3).rotated(-yaw)
	var p_izq := c + Vector2(-5, 7).rotated(-yaw)
	_widget_brujula.draw_colored_polygon(PackedVector2Array([p_top, p_der, p_not, p_izq]), COLOR_TEXTO_PRI)

# ── 5. HUD INFERIOR DERECHO: BARRA DE ESTADO CAPSULE ─────────────────
func _construir_hud_barra_estado(padre: Control) -> void:
	_hud_barra_estado = PanelContainer.new()
	_hud_barra_estado.name = "HUDBarraEstado"
	_hud_barra_estado.anchor_left = 1.0
	_hud_barra_estado.anchor_right = 1.0
	_hud_barra_estado.anchor_top = 1.0
	_hud_barra_estado.anchor_bottom = 1.0
	_hud_barra_estado.offset_left = -480.0
	_hud_barra_estado.offset_right = -20.0
	_hud_barra_estado.offset_top = -68.0
	_hud_barra_estado.offset_bottom = -20.0 # Altura 48px
	_hud_barra_estado.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_hud_barra_estado, COLOR_PANEL, COLOR_BORDE, 14.0, 8.0)
	padre.add_child(_hud_barra_estado)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	_hud_barra_estado.add_child(hbox)

	var lbl_i := Label.new()
	lbl_i.text = "ℹ"
	lbl_i.add_theme_font_size_override("font_size", 20)
	lbl_i.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	hbox.add_child(lbl_i)

	_lbl_modo_estado = Label.new()
	_lbl_modo_estado.text = "Modo: Edición de Terreno"
	_lbl_modo_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_modo_estado.add_theme_font_size_override("font_size", FONT_ESTADO_HUD) # 18px
	_lbl_modo_estado.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui:
		_lbl_modo_estado.add_theme_font_override("font", _fuente_ui)
	hbox.add_child(_lbl_modo_estado)

	var sep := VSeparator.new()
	hbox.add_child(sep)

	var lbl_capas := Label.new()
	lbl_capas.text = "≡ Capas: 1"
	lbl_capas.add_theme_font_size_override("font_size", 15)
	lbl_capas.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_capas.add_theme_font_override("font", _fuente_ui)
	hbox.add_child(lbl_capas)

func _actualizar_etiqueta_estado() -> void:
	if not _lbl_modo_estado:
		return
	var nom := _subherramienta_activa.capitalize()
	match _categoria_activa:
		"terreno":
			if _subherramienta_activa == "pintar":
				_lbl_modo_estado.text = "Modo: Terreno (Pintar: %s)" % _material_pintura_activo.replace("_", " ").capitalize()
			else:
				_lbl_modo_estado.text = "Modo: Terreno (%s)" % nom
		"vias":
			_lbl_modo_estado.text = "Modo: Trazado Vías (%s)" % nom
		"ciudad":
			_lbl_modo_estado.text = "Modo: Ciudad (%s)" % nom
		"vegetacion":
			_lbl_modo_estado.text = "Modo: Naturaleza (%s)" % nom
		"muros":
			_lbl_modo_estado.text = "Modo: Muros Modulares (Toca A -> B)"
		"parqueo":
			_lbl_modo_estado.text = "Modo: Estacionamientos (Arrastra las 4 esquinas)"
		"agua":
			_lbl_modo_estado.text = "Modo: Agua (%s)" % nom
		"spawn":
			_lbl_modo_estado.text = "Modo: Spawn"

# ── 6. POPUP DE SISTEMA Y CONFIGURACIÓN (⚙) ───────────────────────────
func _construir_popup_sistema(_padre: Control) -> void:
	# Opciones de entorno integradas dentro de _panel_config_editor
	pass

func _alternar_popup_sistema() -> void:
	_alternar_panel_config_editor()

var _panel_config_editor: PanelContainer = null
var _fondo_blur_cfg_editor: ColorRect = null
var _vbox_cfg_editor: VBoxContainer = null
var _cfg_editor_escala_res: float = 0.75
var _cfg_editor_max_fps: int = 60
var _cfg_editor_distancia: float = 600.0
var _cfg_editor_sombras: bool = false
var _cfg_editor_msaa: int = 0
var _cfg_editor_modo_ligero: bool = true

func aplicar_estado_config_editor_ui(cfg: Dictionary) -> void:
	_cfg_editor_escala_res = float(cfg.get("escala_resolucion", _cfg_editor_escala_res))
	_cfg_editor_max_fps = int(cfg.get("max_fps", _cfg_editor_max_fps))
	_cfg_editor_distancia = float(cfg.get("distancia_render", _cfg_editor_distancia))
	_cfg_editor_sombras = bool(cfg.get("sombras", _cfg_editor_sombras))
	_cfg_editor_msaa = int(cfg.get("msaa", _cfg_editor_msaa))
	_cfg_editor_modo_ligero = bool(cfg.get("modo_ligero", _cfg_editor_modo_ligero))
	if is_instance_valid(_panel_config_editor) and _panel_config_editor.visible:
		_reconstruir_contenido_config_editor()

func _construir_panel_config_editor(padre: Control) -> void:
	_fondo_blur_cfg_editor = ColorRect.new()
	_fondo_blur_cfg_editor.name = "FondoBlurConfigEditor"
	_fondo_blur_cfg_editor.visible = false
	_fondo_blur_cfg_editor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo_blur_cfg_editor.mouse_filter = Control.MOUSE_FILTER_STOP
	var sh_blur := Shader.new()
	sh_blur.code = """shader_type canvas_item;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 5.0) = 2.8;
uniform vec4 tint_color : source_color = vec4(0.03, 0.04, 0.05, 0.48);
void fragment() {
	vec4 col = textureLod(SCREEN_TEXTURE, SCREEN_UV, blur_lod);
	COLOR = vec4(mix(col.rgb, tint_color.rgb, tint_color.a), 1.0);
}
"""
	var mat_blur := ShaderMaterial.new()
	mat_blur.shader = sh_blur
	_fondo_blur_cfg_editor.material = mat_blur
	padre.add_child(_fondo_blur_cfg_editor)

	_panel_config_editor = PanelContainer.new()
	_panel_config_editor.name = "PanelConfigEditor"
	_panel_config_editor.visible = false
	_panel_config_editor.anchor_left = 0.08
	_panel_config_editor.anchor_right = 0.92
	_panel_config_editor.anchor_top = 0.07
	_panel_config_editor.anchor_bottom = 0.93
	_panel_config_editor.offset_left = 0.0
	_panel_config_editor.offset_right = 0.0
	_panel_config_editor.offset_top = 0.0
	_panel_config_editor.offset_bottom = 0.0
	_panel_config_editor.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_config_editor, Color(0.06, 0.07, 0.08, 0.96), Color(0.78, 0.81, 0.85, 0.28), 22.0, 26.0)
	padre.add_child(_panel_config_editor)

	var vbox_root := VBoxContainer.new()
	vbox_root.add_theme_constant_override("separation", 18)
	_panel_config_editor.add_child(vbox_root)

	var hbox_hdr := HBoxContainer.new()
	hbox_hdr.add_theme_constant_override("separation", 16)
	vbox_root.add_child(hbox_hdr)

	var ico_hdr := TextureRect.new()
	ico_hdr.texture = _cargar_icono_svg("act_opciones")
	ico_hdr.custom_minimum_size = Vector2(46, 46)
	ico_hdr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_hdr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_hdr.modulate = COLOR_AMARILLO_SEL
	hbox_hdr.add_child(ico_hdr)

	var lbl_tit := Label.new()
	lbl_tit.text = "CONFIGURACIÓN DEL EDITOR"
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_tit.add_theme_font_size_override("font_size", 38)
	lbl_tit.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_moderniz:
		lbl_tit.add_theme_font_override("font", _fuente_moderniz)
	elif _fuente_ui:
		lbl_tit.add_theme_font_override("font", _fuente_ui)
	hbox_hdr.add_child(lbl_tit)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "✕"
	btn_cerrar.custom_minimum_size = Vector2(70, 70)
	btn_cerrar.add_theme_font_size_override("font_size", 30)
	_estilar_boton(btn_cerrar, Color(0.18, 0.08, 0.08, 0.94), COLOR_CRIMSON_SALIR, 14.0, 2)
	btn_cerrar.add_theme_color_override("font_color", Color.WHITE)
	btn_cerrar.pressed.connect(func():
		_panel_config_editor.visible = false
		if is_instance_valid(_fondo_blur_cfg_editor):
			_fondo_blur_cfg_editor.visible = false
	)
	hbox_hdr.add_child(btn_cerrar)

	var lbl_sub := Label.new()
	lbl_sub.text = "Ajustes de entorno, cámara y rendimiento exclusivos del Editor de Mapas."
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_size_override("font_size", 22)
	lbl_sub.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui:
		lbl_sub.add_theme_font_override("font", _fuente_ui)
	vbox_root.add_child(lbl_sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	vbox_root.add_child(scroll)

	_vbox_cfg_editor = VBoxContainer.new()
	_vbox_cfg_editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox_cfg_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vbox_cfg_editor.add_theme_constant_override("separation", 20)
	scroll.add_child(_vbox_cfg_editor)

func _alternar_panel_config_editor() -> void:
	if not is_instance_valid(_panel_config_editor):
		return
	if _panel_config_editor.visible:
		_panel_config_editor.visible = false
		if is_instance_valid(_fondo_blur_cfg_editor):
			_fondo_blur_cfg_editor.visible = false
		return
	if is_instance_valid(_popup_sistema):
		_popup_sistema.visible = false
	_reconstruir_contenido_config_editor()
	if is_instance_valid(_fondo_blur_cfg_editor):
		_fondo_blur_cfg_editor.visible = true
		_fondo_blur_cfg_editor.move_to_front()
		_fondo_blur_cfg_editor.modulate.a = 0.0
	_panel_config_editor.visible = true
	_panel_config_editor.move_to_front()
	_panel_config_editor.pivot_offset = _panel_config_editor.size * 0.5
	_panel_config_editor.scale = Vector2(0.92, 0.92)
	_panel_config_editor.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel_config_editor, "scale", Vector2.ONE, 0.25)
	tw.tween_property(_panel_config_editor, "modulate:a", 1.0, 0.22)
	if is_instance_valid(_fondo_blur_cfg_editor):
		tw.tween_property(_fondo_blur_cfg_editor, "modulate:a", 1.0, 0.22)

func _emitir_config_editor(reconstruir: bool = true) -> void:
	editor_config_cambiada.emit({
		"escala_resolucion": _cfg_editor_escala_res,
		"max_fps": _cfg_editor_max_fps,
		"distancia_render": _cfg_editor_distancia,
		"sombras": _cfg_editor_sombras,
		"msaa": _cfg_editor_msaa,
		"modo_ligero": _cfg_editor_modo_ligero
	})
	if reconstruir:
		_reconstruir_contenido_config_editor()

func _reconstruir_contenido_config_editor() -> void:
	if not is_instance_valid(_vbox_cfg_editor):
		return
	for ch in _vbox_cfg_editor.get_children():
		_vbox_cfg_editor.remove_child(ch)
		ch.queue_free()

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	sb_track.set_border_width_all(1)
	sb_track.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb_track.set_corner_radius_all(10)
	sb_track.content_margin_top = 10
	sb_track.content_margin_bottom = 10

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(10)
	sb_fill.content_margin_top = 10
	sb_fill.content_margin_bottom = 10

	var tex_grab := _obtener_grabber_follaje()

	var crear_fila_puntos := func(sl: HSlider, puntos: Array, actualizar_cb: Callable) -> HBoxContainer:
		var hb_pts := HBoxContainer.new()
		hb_pts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb_pts.add_theme_constant_override("separation", 4)
		var btns_pts: Array[Dictionary] = []
		for idx_p in puntos.size():
			var pt: Dictionary = puntos[idx_p]
			var v_pt: float = float(pt["val"])
			var b_pt := Button.new()
			b_pt.flat = true
			b_pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_pt.custom_minimum_size = Vector2(0, 44)
			b_pt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var vb_p := VBoxContainer.new()
			vb_p.set_anchors_preset(Control.PRESET_FULL_RECT)
			vb_p.alignment = BoxContainer.ALIGNMENT_CENTER
			vb_p.add_theme_constant_override("separation", 4)
			vb_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b_pt.add_child(vb_p)

			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(14, 14)
			dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb_dot := StyleBoxFlat.new()
			sb_dot.set_corner_radius_all(7)
			dot.add_theme_stylebox_override("panel", sb_dot)
			vb_p.add_child(dot)

			var lbl_p := Label.new()
			lbl_p.text = str(pt["nom"])
			lbl_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_p.add_theme_font_size_override("font_size", 19)
			lbl_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _fuente_ui:
				lbl_p.add_theme_font_override("font", _fuente_ui)
			vb_p.add_child(lbl_p)

			b_pt.pressed.connect(func():
				sl.value = v_pt
			)
			hb_pts.add_child(b_pt)
			btns_pts.append({"val": v_pt, "sb": sb_dot, "lbl": lbl_p})

		var refrescar_pts := func(val_act: float, col_ac: Color = Color(0.88, 0.68, 0.28, 0.95)) -> void:
			for bp in btns_pts:
				var es_cerca: bool = absf(float(bp["val"]) - val_act) < 0.51
				var sb_d: StyleBoxFlat = bp["sb"]
				sb_d.bg_color = col_ac if es_cerca else Color(0.78, 0.81, 0.85, 0.35)
				var lp: Label = bp["lbl"]
				lp.add_theme_color_override("font_color", col_ac if es_cerca else COLOR_TEXTO_SEC)
		actualizar_cb.call(refrescar_pts)
		return hb_pts

	var agregar_slider_cfg := func(destino: VBoxContainer, titulo: String, min_v: float, max_v: float, val_init: float, step_v: float, fmt_cb: Callable, on_change: Callable, puntos: Array = [], n_ticks: int = 0) -> void:
		var card := PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_estilar_panel_glass(card, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 14.0, 18.0)
		destino.add_child(card)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)
		var hb := HBoxContainer.new()
		vb.add_child(hb)
		var lt := Label.new()
		lt.text = titulo
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lt.add_theme_font_size_override("font_size", 24)
		lt.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lt.add_theme_font_override("font", _fuente_ui)
		hb.add_child(lt)
		var lv := Label.new()
		lv.text = str(fmt_cb.call(val_init))
		lv.add_theme_font_size_override("font_size", 30)
		lv.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			lv.add_theme_font_override("font", _fuente_ui)
		hb.add_child(lv)
		var sl := HSlider.new()
		sl.min_value = min_v
		sl.max_value = max_v
		sl.step = step_v
		sl.value = val_init
		if n_ticks > 0:
			sl.tick_count = n_ticks
			sl.ticks_on_borders = true
		sl.custom_minimum_size = Vector2(0, 40)
		sl.add_theme_stylebox_override("slider", sb_track)
		sl.add_theme_stylebox_override("grabber_area", sb_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
		sl.add_theme_icon_override("grabber", tex_grab)
		sl.add_theme_icon_override("grabber_highlight", tex_grab)
		var ref_pts := {"fn": Callable()}
		sl.value_changed.connect(func(v: float):
			lv.text = str(fmt_cb.call(v))
			if ref_pts["fn"].is_valid():
				ref_pts["fn"].call(v)
			on_change.call(v)
		)
		vb.add_child(sl)
		if not puntos.is_empty():
			var hb_p: HBoxContainer = crear_fila_puntos.call(sl, puntos, func(fn_ref: Callable):
				ref_pts["fn"] = fn_ref
				fn_ref.call(val_init)
			)
			vb.add_child(hb_p)

	# Diseño organizado en 2 columnas equilibradas (4 tarjetas por lado que aprovechan todo el alto)
	var hbox_cols := HBoxContainer.new()
	hbox_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_cols.add_theme_constant_override("separation", 24)
	_vbox_cfg_editor.add_child(hbox_cols)

	var col_izq := VBoxContainer.new()
	col_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_izq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_izq.add_theme_constant_override("separation", 18)
	hbox_cols.add_child(col_izq)

	var col_der := VBoxContainer.new()
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_der.add_theme_constant_override("separation", 18)
	hbox_cols.add_child(col_der)

	# ── COLUMNA IZQUIERDA: ENTORNO Y VISUAL ───────────────────────────────
	# 1. Slider dinámico de Hora Solar con cambio de color según la hora seleccionada
	var horas_data := [
		{"nom": "Amanecer (06:00)", "bg": Color(0.22, 0.13, 0.10, 0.94), "ac": Color(0.95, 0.62, 0.36, 0.95)},
		{"nom": "Mediodía (12:00)", "bg": Color(0.10, 0.16, 0.23, 0.94), "ac": Color(0.95, 0.78, 0.30, 0.95)},
		{"nom": "Atardecer (18:00)","bg": Color(0.24, 0.11, 0.09, 0.94), "ac": Color(0.92, 0.45, 0.25, 0.95)},
		{"nom": "Noche (22:00)",    "bg": Color(0.07, 0.09, 0.18, 0.96), "ac": Color(0.45, 0.62, 0.95, 0.95)}
	]
	var card_solar := PanelContainer.new()
	card_solar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_izq.add_child(card_solar)
	var vb_sol := VBoxContainer.new()
	vb_sol.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_sol.add_theme_constant_override("separation", 12)
	card_solar.add_child(vb_sol)

	var hb_sol_hdr := HBoxContainer.new()
	hb_sol_hdr.add_theme_constant_override("separation", 10)
	vb_sol.add_child(hb_sol_hdr)

	var ico_sol := TextureRect.new()
	ico_sol.texture = _cargar_icono_svg("entorno_sol")
	ico_sol.custom_minimum_size = Vector2(32, 32)
	ico_sol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_sol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb_sol_hdr.add_child(ico_sol)

	var lt_sol := Label.new()
	lt_sol.text = "HORA SOLAR"
	lt_sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt_sol.add_theme_font_size_override("font_size", 24)
	if _fuente_ui: lt_sol.add_theme_font_override("font", _fuente_ui)
	hb_sol_hdr.add_child(lt_sol)

	var lv_sol := Label.new()
	lv_sol.add_theme_font_size_override("font_size", 28)
	lv_sol.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui: lv_sol.add_theme_font_override("font", _fuente_ui)
	hb_sol_hdr.add_child(lv_sol)

	var sb_fill_sol := sb_fill.duplicate() as StyleBoxFlat
	var sl_sol := HSlider.new()
	sl_sol.min_value = 0.0
	sl_sol.max_value = 3.0
	sl_sol.step = 1.0
	sl_sol.tick_count = 4
	sl_sol.ticks_on_borders = true
	sl_sol.value = float(clampi(_hora_solar_idx, 0, 3))
	sl_sol.custom_minimum_size = Vector2(0, 40)
	sl_sol.add_theme_stylebox_override("slider", sb_track)
	sl_sol.add_theme_stylebox_override("grabber_area", sb_fill_sol)
	sl_sol.add_theme_stylebox_override("grabber_area_highlight", sb_fill_sol)
	sl_sol.add_theme_icon_override("grabber", tex_grab)
	sl_sol.add_theme_icon_override("grabber_highlight", tex_grab)
	vb_sol.add_child(sl_sol)

	var ref_sol_pts := {"fn": Callable()}
	var hb_sol_pts: HBoxContainer = crear_fila_puntos.call(sl_sol, [
		{"val": 0.0, "nom": "06:00"},
		{"val": 1.0, "nom": "12:00"},
		{"val": 2.0, "nom": "18:00"},
		{"val": 3.0, "nom": "22:00"}
	], func(fn_ref: Callable):
		ref_sol_pts["fn"] = fn_ref
	)
	vb_sol.add_child(hb_sol_pts)

	var aplicar_tema_solar := func(idx_s: int) -> void:
		var hd: Dictionary = horas_data[clampi(idx_s, 0, 3)]
		var col_ac: Color = hd["ac"]
		var col_bg: Color = hd["bg"]
		_estilar_panel_glass(card_solar, col_bg, col_ac, 14.0, 18.0)
		ico_sol.modulate = col_ac
		lt_sol.add_theme_color_override("font_color", col_ac)
		lv_sol.text = str(hd["nom"])
		sb_fill_sol.bg_color = col_ac
		if ref_sol_pts["fn"].is_valid():
			ref_sol_pts["fn"].call(float(idx_s), col_ac)

	aplicar_tema_solar.call(_hora_solar_idx)
	sl_sol.value_changed.connect(func(v: float):
		_hora_solar_idx = clampi(int(round(v)), 0, 3)
		aplicar_tema_solar.call(_hora_solar_idx)
		hora_dia_cambiada.emit(_hora_solar_idx)
	)

	_agregar_grupo_botones_cfg("HERRAMIENTAS DE VISTA", [
		{"nom": "Cuadrícula",  "ico": "act_grid",        "act": _snap_grid_activo,    "cb": func(): _snap_grid_activo = not _snap_grid_activo; snap_cuadricula_alternado.emit(_snap_grid_activo); _reconstruir_contenido_config_editor()},
		{"nom": "Vista 2D/3D", "ico": "act_cam_cenital", "act": _modo_cenital_activo, "cb": func(): _modo_cenital_activo = not _modo_cenital_activo; camara_cenital_solicitada.emit(); _reconstruir_contenido_config_editor()}
	], col_izq)

	agregar_slider_cfg.call(col_izq, "DISTANCIA DE RENDERIZADO", 250.0, 1500.0, _cfg_editor_distancia, 50.0,
		func(v: float) -> String: return "%d m" % int(round(v)),
		func(v: float): _cfg_editor_distancia = v; _emitir_config_editor(false),
		[
			{"val": 250.0,  "nom": "250m"},
			{"val": 500.0,  "nom": "500m"},
			{"val": 750.0,  "nom": "750m"},
			{"val": 1000.0, "nom": "1000m"},
			{"val": 1500.0, "nom": "1500m"}
		],
		6
	)

	_agregar_grupo_botones_cfg("SOMBRAS DEL SOL", [
		{"nom": "Desactivadas (Más FPS)", "act": not _cfg_editor_sombras, "cb": func(): _cfg_editor_sombras = false; _emitir_config_editor()},
		{"nom": "Activadas",              "act": _cfg_editor_sombras,     "cb": func(): _cfg_editor_sombras = true;  _emitir_config_editor()}
	], col_izq)

	# ── COLUMNA DERECHA: RENDIMIENTO Y GRÁFICOS ───────────────────────────
	agregar_slider_cfg.call(col_der, "ESCALA DE RESOLUCIÓN 3D", 50.0, 100.0, round(_cfg_editor_escala_res * 100.0), 5.0,
		func(v: float) -> String: return "%d%%" % int(round(v)),
		func(v: float): _cfg_editor_escala_res = v / 100.0; _emitir_config_editor(false),
		[
			{"val": 50.0,  "nom": "50%"},
			{"val": 65.0,  "nom": "65%"},
			{"val": 75.0,  "nom": "75%"},
			{"val": 90.0,  "nom": "90%"},
			{"val": 100.0, "nom": "100%"}
		],
		6
	)

	var fps_vals: Array[int] = [30, 45, 60, 0]
	var fps_idx: int = fps_vals.find(_cfg_editor_max_fps)
	if fps_idx < 0:
		fps_idx = 2
	agregar_slider_cfg.call(col_der, "LÍMITE DE FPS EN EDITOR", 0.0, 3.0, float(fps_idx), 1.0,
		func(v: float) -> String:
			var f: int = fps_vals[clampi(int(round(v)), 0, 3)]
			return "Libre" if f == 0 else "%d FPS" % f,
		func(v: float):
			_cfg_editor_max_fps = fps_vals[clampi(int(round(v)), 0, 3)]
			_emitir_config_editor(false),
		[
			{"val": 0.0, "nom": "30"},
			{"val": 1.0, "nom": "45"},
			{"val": 2.0, "nom": "60"},
			{"val": 3.0, "nom": "Libre"}
		],
		4
	)

	var msaa_noms: Array[String] = ["Desactivado", "2x MSAA", "4x MSAA"]
	agregar_slider_cfg.call(col_der, "ANTIALIASING (MSAA 3D)", 0.0, 2.0, float(clampi(_cfg_editor_msaa, 0, 2)), 1.0,
		func(v: float) -> String: return msaa_noms[clampi(int(round(v)), 0, 2)],
		func(v: float): _cfg_editor_msaa = clampi(int(round(v)), 0, 2); _emitir_config_editor(false),
		[
			{"val": 0.0, "nom": "Off"},
			{"val": 1.0, "nom": "2x"},
			{"val": 2.0, "nom": "4x"}
		],
		3
	)

	_agregar_grupo_botones_cfg("POSTPROCESADO / CIELO", [
		{"nom": "Ligero (Recomendado)", "act": _cfg_editor_modo_ligero,     "cb": func(): _cfg_editor_modo_ligero = true;  _emitir_config_editor()},
		{"nom": "Completo",             "act": not _cfg_editor_modo_ligero, "cb": func(): _cfg_editor_modo_ligero = false; _emitir_config_editor()}
	], col_der)

func _agregar_grupo_botones_cfg(titulo: String, opciones: Array, destino: VBoxContainer = null, columnas: int = 0) -> void:
	var contenedor_padre: VBoxContainer = destino if is_instance_valid(destino) else _vbox_cfg_editor
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estilar_panel_glass(card, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.22), 14.0, 18.0)
	contenedor_padre.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = titulo
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui:
		lbl.add_theme_font_override("font", _fuente_ui)
	vb.add_child(lbl)

	var contenedor_btns: Control
	if columnas > 0:
		var grid := GridContainer.new()
		grid.columns = columnas
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		contenedor_btns = grid
	else:
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 12)
		contenedor_btns = hb
	vb.add_child(contenedor_btns)

	for op in opciones:
		var btn := Button.new()
		btn.text = str(op["nom"])
		btn.custom_minimum_size = Vector2(0, 76)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 21)
		if op.has("ico"):
			var ico_op := _cargar_icono_svg(str(op["ico"]))
			if ico_op:
				btn.icon = ico_op
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
				btn.expand_icon = true
				btn.add_theme_constant_override("icon_max_width", 36)
				btn.add_theme_constant_override("h_separation", 12)
		if _fuente_ui:
			btn.add_theme_font_override("font", _fuente_ui)
		var act: bool = bool(op["act"])
		_estilar_boton(btn, Color(0.20, 0.16, 0.08, 0.95) if act else Color(0.08, 0.09, 0.11, 0.88), COLOR_AMARILLO_SEL if act else COLOR_BORDE, 12.0, 2 if act else 1)
		var col_op := COLOR_AMARILLO_SEL if act else COLOR_TEXTO_PRI
		btn.add_theme_color_override("font_color", col_op)
		btn.add_theme_color_override("icon_normal_color", col_op)
		var cb: Callable = op["cb"]
		btn.pressed.connect(cb)
		contenedor_btns.add_child(btn)

# ── 7. TOAST NOTIFICACIONES FLOTANTES ────────────────────────────────
func _construir_toast_flotante(padre: Control) -> void:
	_panel_toast_flotante = PanelContainer.new()
	_panel_toast_flotante.name = "ToastFlotante"
	_panel_toast_flotante.anchor_left = 0.5
	_panel_toast_flotante.anchor_right = 0.5
	_panel_toast_flotante.anchor_top = 0.0
	_panel_toast_flotante.anchor_bottom = 0.0
	_panel_toast_flotante.offset_left = -260.0
	_panel_toast_flotante.offset_right = 260.0
	_panel_toast_flotante.offset_top = 100.0
	_panel_toast_flotante.offset_bottom = 154.0
	_panel_toast_flotante.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_toast_flotante.modulate.a = 0.0
	_estilar_panel_glass(_panel_toast_flotante, COLOR_FONDO_PRINCIPAL, COLOR_AMARILLO_PRI, 14.0, 10.0)
	padre.add_child(_panel_toast_flotante)

	_toast_hud = Label.new()
	_toast_hud.text = "NOTIFICACIÓN"
	_toast_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_hud.add_theme_font_size_override("font_size", 18)
	_toast_hud.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui:
		_toast_hud.add_theme_font_override("font", _fuente_ui)
	_panel_toast_flotante.add_child(_toast_hud)

func mostrar_notificacion(texto: String) -> void:
	if not _toast_hud or not _panel_toast_flotante:
		return
	_toast_hud.text = texto
	if is_inside_tree():
		var tween = create_tween()
		if tween:
			tween.tween_property(_panel_toast_flotante, "modulate:a", 1.0, 0.20)
			tween.tween_interval(2.2)
			tween.tween_property(_panel_toast_flotante, "modulate:a", 0.0, 0.35)
	else:
		_panel_toast_flotante.modulate.a = 1.0

# ── 8. MÉTODOS PÚBLICOS DE COMPATIBILIDAD CON EditorMapas.gd ─────────
func seleccionar_categoria(cat_id: String) -> void:
	_categoria_activa = cat_id
	if cat_id != "vegetacion" and _zona_roja_arboleda_activa:
		_zona_roja_arboleda_activa = false
		zona_roja_arboleda_alternada.emit(false)
	categoria_cambiada.emit(cat_id)

	for c_id in _dict_botones_categoria:
		var btn: Button = _dict_botones_categoria[c_id]
		_estilar_boton_categoria_cuadrado(btn, c_id == cat_id)

	_refrescar_grid_herramientas(cat_id)

	var sub_defecto := "elevar"
	match cat_id:
		"terreno": sub_defecto = "elevar"
		"vias": sub_defecto = "calle_2"
		"ciudad": sub_defecto = "res"
		"vegetacion": sub_defecto = "arbol_sabanero"
		"muros": sub_defecto = "muro_colocar"
		"parqueo": sub_defecto = "parqueo_crear"
		"concreto": sub_defecto = "concreto_crear"
		"gasolinera": sub_defecto = "gasolinera_crear"
		"agua": sub_defecto = "lago"
		"trafico": sub_defecto = "densidad"
		"spawn": sub_defecto = "vehiculo"

	_seleccionar_subherramienta(sub_defecto)

func _construir_dock_camara_movil(padre: Control) -> void:
	_panel_camara_movil = PanelContainer.new()
	_panel_camara_movil.name = "DockCamaraMovil"
	_panel_camara_movil.anchor_left = 0.0
	_panel_camara_movil.anchor_right = 0.0
	_panel_camara_movil.anchor_top = 1.0
	_panel_camara_movil.anchor_bottom = 1.0
	_panel_camara_movil.offset_left = 20.0
	_panel_camara_movil.offset_right = 356.0
	_panel_camara_movil.offset_top = -510.0
	_panel_camara_movil.offset_bottom = -422.0
	_panel_camara_movil.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilar_panel_glass(_panel_camara_movil, COLOR_PANEL, COLOR_BORDE, 14.0, 8.0)
	padre.add_child(_panel_camara_movil)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	_panel_camara_movil.add_child(hbox)

	var modos := [
		{"id": "seleccionar", "nom": "Selec.", "ico": "cam_seleccionar", "tip": "Toca cualquier objeto, vía o elemento de la escena para seleccionarlo"},
		{"id": "", "nom": "Pincel", "ico": "terreno_pintar", "tip": "Usar herramienta / pincel del editor"}
	]
	_botones_camara_movil.clear()
	for m in modos:
		var btn := Button.new()
		btn.tooltip_text = m["tip"]
		btn.custom_minimum_size = Vector2(96, 88)
		btn.focus_mode = Control.FOCUS_NONE
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var tex_rect := TextureRect.new()
		tex_rect.name = "Icono"
		tex_rect.custom_minimum_size = Vector2(52, 52)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.texture = _cargar_icono_svg(m["ico"])
		vb.add_child(tex_rect)

		var lbl := Label.new()
		lbl.name = "Texto"
		lbl.text = m["nom"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _fuente_ui:
			lbl.add_theme_font_override("font", _fuente_ui)
		vb.add_child(lbl)

		var id_modo: String = m["id"]
		btn.pressed.connect(func(): _alternar_modo_camara_movil(id_modo))
		hbox.add_child(btn)
		_botones_camara_movil[id_modo] = btn
	_actualizar_estilos_camara_movil()
	_posicionar_dock_camara_movil()
	_construir_joystick_camara(padre)

func _construir_joystick_camara(padre: Control) -> void:
	_joystick_camara = JoystickCamaraGlass.new()
	_joystick_camara.name = "JoystickCamaraSCG"
	_joystick_camara.anchor_left = 0.0
	_joystick_camara.anchor_right = 0.0
	_joystick_camara.anchor_top = 1.0
	_joystick_camara.anchor_bottom = 1.0
	_joystick_camara.offset_left = 148.0
	_joystick_camara.offset_right = 488.0
	_joystick_camara.offset_top = -496.0
	_joystick_camara.offset_bottom = -156.0
	_joystick_camara.joystick_cambiado.connect(func(v: Vector2): joystick_camara_movido.emit(v))
	padre.add_child(_joystick_camara)

	_btn_reset_camara = Button.new()
	_btn_reset_camara.name = "BtnResetCamaraSCG"
	_btn_reset_camara.text = "⟲ Reset"
	_btn_reset_camara.focus_mode = Control.FOCUS_NONE
	_btn_reset_camara.anchor_left = 0.0
	_btn_reset_camara.anchor_right = 0.0
	_btn_reset_camara.anchor_top = 1.0
	_btn_reset_camara.anchor_bottom = 1.0
	_btn_reset_camara.offset_left = 254.0
	_btn_reset_camara.offset_right = 382.0
	_btn_reset_camara.offset_top = -550.0
	_btn_reset_camara.offset_bottom = -504.0
	_btn_reset_camara.add_theme_font_size_override("font_size", 19)
	_estilar_boton(_btn_reset_camara, COLOR_PANEL, COLOR_BORDE, 12.0)
	if _fuente_ui:
		_btn_reset_camara.add_theme_font_override("font", _fuente_ui)
	_btn_reset_camara.pressed.connect(func(): reset_camara_solicitado.emit())
	padre.add_child(_btn_reset_camara)

	_zona_rotacion_camara = ZonaRotacionCamaraGlass.new()
	_zona_rotacion_camara.name = "ZonaRotacionCamaraTopRight"
	_zona_rotacion_camara.anchor_left = 1.0
	_zona_rotacion_camara.anchor_right = 1.0
	_zona_rotacion_camara.anchor_top = 0.0
	_zona_rotacion_camara.anchor_bottom = 1.0
	_zona_rotacion_camara.offset_left = -818.0
	_zona_rotacion_camara.offset_right = -366.0
	_zona_rotacion_camara.offset_top = 96.0
	_zona_rotacion_camara.offset_bottom = -350.0
	_zona_rotacion_camara.rotacion_arrastrada.connect(func(d: Vector2): rotacion_tactil_camara.emit(d))
	padre.add_child(_zona_rotacion_camara)

func _posicionar_dock_camara_movil() -> void:
	if not is_instance_valid(_panel_camara_movil):
		return
	var min_sz := _panel_camara_movil.get_combined_minimum_size()
	var ancho := maxf(min_sz.x, 218.0)
	var alto := maxf(min_sz.y, 108.0)
	_panel_camara_movil.anchor_top = 1.0
	_panel_camara_movil.anchor_bottom = 1.0
	_panel_camara_movil.offset_left = 16.0
	_panel_camara_movil.offset_right = 16.0 + ancho
	_panel_camara_movil.offset_bottom = -16.0
	_panel_camara_movil.offset_top = -16.0 - alto

func _alternar_modo_camara_movil(modo: String) -> void:
	if modo != "" and _modo_camara_movil == modo:
		_modo_camara_movil = ""
	else:
		_modo_camara_movil = modo
	_actualizar_estilos_camara_movil()
	modo_camara_movil_cambiado.emit(_modo_camara_movil)

func _actualizar_estilos_camara_movil() -> void:
	for k in _botones_camara_movil:
		var btn: Button = _botones_camara_movil[k]
		if is_instance_valid(btn):
			var activo: bool = (str(k) == _modo_camara_movil)
			_estilar_boton(btn, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL if activo else COLOR_BORDE, 10.0)
			var col_fg := COLOR_AMARILLO_SEL if activo else Color(0.95, 0.96, 0.98)
			var tex := btn.find_child("Icono", true, false) as TextureRect
			if tex:
				tex.modulate = col_fg
			var lbl := btn.find_child("Texto", true, false) as Label
			if lbl:
				lbl.add_theme_color_override("font_color", col_fg)

func esta_sobre_interfaz(pos_pantalla: Vector2) -> bool:
	if is_instance_valid(_panel_mapa_lotes) and _panel_mapa_lotes.visible:
		return true
	if _hud_superior and _hud_superior.visible and _hud_superior.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_herramientas and _panel_herramientas.visible and _panel_herramientas.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_categorias_izq and _panel_categorias_izq.visible and _panel_categorias_izq.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_camara_movil and _panel_camara_movil.visible and _panel_camara_movil.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_zonas_inferior and _panel_zonas_inferior.visible and _panel_zonas_inferior.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_propiedades and _panel_propiedades.visible and _panel_propiedades.get_global_rect().has_point(pos_pantalla):
		return true
	if _panel_sliders and _panel_sliders.visible and _panel_sliders.get_global_rect().has_point(pos_pantalla):
		return true
	if _popup_sistema and _popup_sistema.visible and _popup_sistema.get_global_rect().has_point(pos_pantalla):
		return true
	if is_instance_valid(_popup_menu_hud) and _popup_menu_hud.visible and _popup_menu_hud.get_global_rect().has_point(pos_pantalla):
		return true
	if is_instance_valid(_panel_config_editor) and _panel_config_editor.visible and _panel_config_editor.get_global_rect().has_point(pos_pantalla):
		return true
	if _hud_inferior_izquierdo and _hud_inferior_izquierdo.visible and _hud_inferior_izquierdo.get_global_rect().has_point(pos_pantalla):
		return true
	if _hud_barra_estado and _hud_barra_estado.visible and _hud_barra_estado.get_global_rect().has_point(pos_pantalla):
		return true
	if _btn_centrar_seleccion and _btn_centrar_seleccion.visible and _btn_centrar_seleccion.get_global_rect().has_point(pos_pantalla):
		return true
	if _btn_listo_seleccion and _btn_listo_seleccion.visible and _btn_listo_seleccion.get_global_rect().has_point(pos_pantalla):
		return true
	if _btn_flotante_rotonda and _btn_flotante_rotonda.visible and _btn_flotante_rotonda.get_global_rect().has_point(pos_pantalla):
		return true
	if is_instance_valid(_panel_editar_rotonda) and _panel_editar_rotonda.visible and _panel_editar_rotonda.get_global_rect().has_point(pos_pantalla):
		return true
	if is_instance_valid(_panel_editar_cruce_proc) and _panel_editar_cruce_proc.visible and _panel_editar_cruce_proc.get_global_rect().has_point(pos_pantalla):
		return true
	if _btn_flotante_finalizar_muro and _btn_flotante_finalizar_muro.visible and _btn_flotante_finalizar_muro.get_global_rect().has_point(pos_pantalla):
		return true
	if _joystick_camara and _joystick_camara.visible and _joystick_camara.get_global_rect().has_point(pos_pantalla):
		return true
	if _btn_reset_camara and _btn_reset_camara.visible and _btn_reset_camara.get_global_rect().has_point(pos_pantalla):
		return true
	if _zona_rotacion_camara and _zona_rotacion_camara.visible and _zona_rotacion_camara.get_global_rect().has_point(pos_pantalla):
		return true
	return false

func actualizar_telemetria_trazo_via(activa: bool, distancia_m: float, pendiente_pct: float, radio_m: float = 0.0, alerta: String = "") -> void:
	if not _lbl_modo_estado:
		return
	if not activa:
		_actualizar_etiqueta_estado()
		_lbl_modo_estado.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		return
	var texto := "Tramo: %.0fm  •  Pend: %.1f%%" % [distancia_m, pendiente_pct]
	if radio_m > 1.0 and radio_m < 500.0:
		texto += "  •  R: %.0fm" % radio_m
	if alerta != "":
		texto += "  •  %s" % alerta
	_lbl_modo_estado.text = texto
	if alerta.begins_with("Pendiente") or alerta.begins_with("Curva") or pendiente_pct > 18.0:
		_lbl_modo_estado.add_theme_color_override("font_color", COLOR_CRIMSON_SALIR)
	elif alerta != "" or pendiente_pct > 12.0:
		_lbl_modo_estado.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	else:
		_lbl_modo_estado.add_theme_color_override("font_color", COLOR_VERDE_ACTIVO)

func actualizar_telemetria(fps: int, total_objetos: int, pos_x: float, pos_z: float) -> void:
	if _lbl_fps:
		_lbl_fps.text = "FPS: %d" % fps
	if _lbl_mapa_res:
		_lbl_mapa_res.text = "Obj: %d | [X:%.0f, Z:%.0f]" % [total_objetos, pos_x, pos_z]

func actualizar_posicion_cursor(_pos_mundo: Vector3, _es_valido: bool) -> void:
	pass

func actualizar_estado_boton_colocar(categoria: String, subherramienta: String = "", modo_demolicion: bool = false, _snap_conexion: bool = false, _origen_conexion_fijado: bool = false, _sobre_cruce_existente: bool = false, _sobre_punto_existente: bool = false, punto_seleccionado: bool = false) -> void:
	_categoria_activa = categoria
	_subherramienta_activa = subherramienta
	_modo_demolicion_activo = modo_demolicion

	if not _btn_colocar_grande or not is_instance_valid(_btn_colocar_grande):
		return

	if modo_demolicion:
		_btn_colocar_grande.text = "  Demoler Aquí"
		_estilar_boton(_btn_colocar_grande, COLOR_CRIMSON_SALIR, Color(1, 1, 1, 0.4), 18.0)
		_btn_colocar_grande.add_theme_color_override("font_color", Color.WHITE)
	elif punto_seleccionado:
		_btn_colocar_grande.text = "  Mover Punto Aquí"
		_estilar_boton(_btn_colocar_grande, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 18.0)
		_btn_colocar_grande.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	else:
		match categoria:
			"vias":
				if subherramienta == "demoler":
					_btn_colocar_grande.text = "  Tocar Punto A / B"
					_estilar_boton(_btn_colocar_grande, COLOR_CRIMSON_SALIR, Color(1, 1, 1, 0.4), 18.0)
					_btn_colocar_grande.add_theme_color_override("font_color", Color.WHITE)
					return
				if subherramienta == "aceras":
					_btn_colocar_grande.text = "📍 Toca un Punto de Via"
					_estilar_boton(_btn_colocar_grande, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
					_btn_colocar_grande.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
					return
				if subherramienta == "equipamiento_vias":
					if _paso_equipamiento_actual == 2:
						_btn_colocar_grande.text = "✓ Aplicar al Tramo"
						_estilar_boton(_btn_colocar_grande, Color(0.14, 0.56, 0.30, 0.95), Color(0.35, 0.90, 0.52, 0.9), 12.0)
						_btn_colocar_grande.add_theme_color_override("font_color", Color.WHITE)
						return
					elif _paso_equipamiento_actual == 1:
						_btn_colocar_grande.text = "📍 Toca Punto B (Fin)"
					else:
						_btn_colocar_grande.text = "📍 Toca Punto A (Inicio)"
				elif subherramienta in ["cruce_4", "cruce_t"]:
					_btn_colocar_grande.text = "＋ Colocar Cruce"
				elif subherramienta == "reductor_velocidad":
					_btn_colocar_grande.text = "＋ Policía Acostado"
				elif _snap_conexion or _origen_conexion_fijado:
					_btn_colocar_grande.text = "☍ Conectar Vías Aquí"
				elif _sobre_cruce_existente:
					_btn_colocar_grande.text = "✎ Editar Cruce"
				elif _sobre_punto_existente:
					_btn_colocar_grande.text = "✎ Editar Punto"
				else:
					_btn_colocar_grande.text = "＋ Colocar Punto de Vía"
				_estilar_boton(_btn_colocar_grande, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
				_btn_colocar_grande.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
			_:
				_btn_colocar_grande.text = "  Aplicar"
				_estilar_boton(_btn_colocar_grande, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 18.0)
				_btn_colocar_grande.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)

func actualizar_boton_modo_conectar(_activo: bool) -> void:
	pass

func resaltar_tarjeta(_id_tarjeta: String) -> void:
	pass

func obtener_radio_lago() -> float:
	return _radio_lago

func obtener_profundidad_lago() -> float:
	return _profundidad_lago

func obtener_ancho_rio() -> float:
	return _ancho_rio

# ── 9. INSPECTORES CONTEXTUALES DE CRUCES, PUNTOS Y OBJETOS ──────────
func _crear_btn_cruce_compacto(texto: String, fondo: Color, borde: Color, al_pulsar: Callable, altura: float = 42.0, tam_fuente: int = 16) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, altura)
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", tam_fuente)
	_estilar_boton(btn, fondo, borde, 10.0)
	if _fuente_ui:
		btn.add_theme_font_override("font", _fuente_ui)
	btn.pressed.connect(al_pulsar)
	return btn

func _estilo_prioridad_badge(prio: String) -> Dictionary:
	match prio:
		"ceda":
			return {"txt": "▽ CEDA", "bg": Color(0.24, 0.12, 0.12, 0.92), "borde": Color(0.86, 0.24, 0.24, 0.95)}
		"pare":
			return {"txt": "🛑 PARE", "bg": Color(0.26, 0.08, 0.10, 0.94), "borde": COLOR_CRIMSON_SALIR}
		"semaforo":
			return {"txt": "🚦 SEMÁFORO", "bg": Color(0.10, 0.20, 0.14, 0.92), "borde": Color(0.24, 0.85, 0.50, 0.95)}
		_:
			return {"txt": "◆ PRIORIDAD", "bg": Color(0.18, 0.15, 0.08, 0.92), "borde": COLOR_AMARILLO_SEL}

func mostrar_panel_edicion_cruce(datos: Dictionary, datos_ramales: Array = []) -> void:
	_asegurar_panel_propiedades_visible_y_expandido()
	mostrar_boton_centrar_seleccion(true)
	if _btn_flotante_rotonda:
		_btn_flotante_rotonda.visible = false
	_ultimo_datos_cruce = datos.duplicate()
	if not datos_ramales.is_empty():
		_ultimo_ramales_cruce = datos_ramales.duplicate()

	var modo_ed := str(datos.get("modo_edicion", "general"))
	_ico_prop_header.texture = _cargar_icono_svg("via_cruce_4")
	if not _ico_prop_header.texture:
		_ico_prop_header.texture = _cargar_icono_svg("via_calle_2")
	_lbl_prop_titulo.text = "Editar Cruce"
	_lbl_prop_badge.text = {"conectores": "● Carriles", "prioridad": "● Prioridad"}.get(modo_ed, "● Cruce")
	for child in _box_prop_contenido.get_children():
		_box_prop_contenido.remove_child(child)
		child.queue_free()
	if is_instance_valid(_popup_capas_terreno):
		_popup_capas_terreno.queue_free()
		_popup_capas_terreno = null
	_limpiar_sliders_contenido()

	# Selector de 3 sub-herramientas estilo Highways & Co. (General / Conectores de Carril / Prioridad de Paso)
	var hbox_modos := HBoxContainer.new()
	hbox_modos.add_theme_constant_override("separation", 6)
	_box_prop_contenido.add_child(hbox_modos)
	for m_info in [
		{"id": "general", "nom": "📐 General"},
		{"id": "conectores", "nom": "🔀 Carriles"},
		{"id": "prioridad", "nom": "⚠ Prioridad"}
	]:
		var mid := str(m_info["id"])
		var act_m := (modo_ed == mid)
		var btn_m := _crear_btn_cruce_compacto(
			str(m_info["nom"]),
			Color(0.20, 0.16, 0.08, 0.95) if act_m else COLOR_PANEL_SEC,
			COLOR_AMARILLO_SEL if act_m else COLOR_BORDE,
			func(): cruce_modo_edicion_cambiado.emit(mid),
			44.0,
			15
		)
		hbox_modos.add_child(btn_m)

	if modo_ed == "conectores":
		var carril_act := str(datos.get("carril_activo", ""))
		var lbl_guia := Label.new()
		lbl_guia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_guia.text = ("Origen activo: %s\nToca salidas violetas/verdes para conectar o quitar." % carril_act) if not carril_act.is_empty() else "Toca en el 3D un círculo de entrada (verde) y luego sus salidas."
		lbl_guia.add_theme_font_size_override("font_size", 15)
		lbl_guia.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if not carril_act.is_empty() else Color(0.82, 0.85, 0.90))
		if _fuente_ui:
			lbl_guia.add_theme_font_override("font", _fuente_ui)
		_box_prop_contenido.add_child(lbl_guia)

		for p_info in [
			{"id": "mantener_carril", "nom": "⇄ Mantener en carril", "fondo": COLOR_PANEL_SEC, "borde": COLOR_BORDE},
			{"id": "permitir_giros_u", "nom": "↷ Permitir retornos en U", "fondo": COLOR_PANEL_SEC, "borde": COLOR_AMARILLO_SEL},
			{"id": "restablecer", "nom": "↺ Restablecer por defecto", "fondo": COLOR_PANEL_SEC, "borde": COLOR_BORDE},
			{"id": "quitar_todas", "nom": "⊘ Quitar todas las conexiones", "fondo": Color(0.18, 0.08, 0.09, 0.88), "borde": COLOR_CRIMSON_SALIR},
		]:
			var pid := str(p_info["id"])
			_box_prop_contenido.add_child(_crear_btn_cruce_compacto(
				str(p_info["nom"]), p_info["fondo"], p_info["borde"],
				func(): cruce_conector_preset_solicitado.emit(pid),
				46.0, 16
			))
	elif modo_ed == "prioridad":
		var lbl_prio := Label.new()
		lbl_prio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_prio.text = "Toca una señal 3D en el cruce o elige un ramal abajo para cambiar su prioridad:"
		lbl_prio.add_theme_font_size_override("font_size", 15)
		lbl_prio.add_theme_color_override("font_color", Color(0.82, 0.85, 0.90))
		if _fuente_ui:
			lbl_prio.add_theme_font_override("font", _fuente_ui)
		_box_prop_contenido.add_child(lbl_prio)

		var grid_pre := GridContainer.new()
		grid_pre.columns = 2
		grid_pre.add_theme_constant_override("h_separation", 6)
		grid_pre.add_theme_constant_override("v_separation", 6)
		_box_prop_contenido.add_child(grid_pre)
		for pr_info in [
			{"id": "ceda_secundaria", "nom": "▽ Ceda secundaria", "borde": Color(0.86, 0.28, 0.28, 0.95)},
			{"id": "semaforo", "nom": "🚦 Semáforos", "borde": Color(0.24, 0.85, 0.50, 0.95)},
			{"id": "pare", "nom": "🛑 Todos PARE", "borde": COLOR_CRIMSON_SALIR},
			{"id": "prioridad", "nom": "◆ Todos Prioridad", "borde": COLOR_AMARILLO_SEL},
		]:
			var prid := str(pr_info["id"])
			grid_pre.add_child(_crear_btn_cruce_compacto(
				str(pr_info["nom"]), COLOR_PANEL_SEC, pr_info["borde"],
				func(): cruce_prioridad_preset_solicitado.emit(prid),
				42.0, 14
			))

		for r_raw in _ultimo_ramales_cruce:
			var r: Dictionary = r_raw
			var idx_r := int(r.get("indice", 0))
			var etq := str(r.get("etiqueta", "Ramal %d" % (idx_r + 1)))
			var st := _estilo_prioridad_badge(str(r.get("prioridad", "prioridad")))
			_box_prop_contenido.add_child(_crear_btn_cruce_compacto(
				"%s  →  %s" % [etq, str(st["txt"])],
				st["bg"], st["borde"],
				func(): cruce_ramal_prioridad_ciclar_solicitado.emit(idx_r),
				44.0, 15
			))
	else:
		_crear_fila_slider("Radio de Cruce", "ico_pincel_radio", 8.0, 45.0, float(datos.get("radio", 16.0)), "m", 1.0, func(v):
			cruce_radio_cambiado.emit(v)
		)
		_crear_fila_slider("Rotación Cruce", "act_rotar", 0.0, 360.0, float(datos.get("rotacion", 0.0)), "°", 5.0, func(v):
			cruce_rotacion_cambiada.emit(v)
		)

		var hbox_brazos := HBoxContainer.new()
		hbox_brazos.add_theme_constant_override("separation", 8)
		_box_prop_contenido.add_child(hbox_brazos)
		hbox_brazos.add_child(_crear_btn_cruce_compacto("Cruce en T (3)", COLOR_PANEL_SEC, COLOR_BORDE, func(): cruce_num_brazos_cambiado.emit(3), 40.0, 14))
		hbox_brazos.add_child(_crear_btn_cruce_compacto("Cruce en Cruz (4)", COLOR_PANEL_SEC, COLOR_BORDE, func(): cruce_num_brazos_cambiado.emit(4), 40.0, 15))

		var hbox_ctrl := HBoxContainer.new()
		hbox_ctrl.add_theme_constant_override("separation", 6)
		_box_prop_contenido.add_child(hbox_ctrl)
		var ctrl_act := str(datos.get("control_trafico", "semaforo"))
		for ct in [{"id": "semaforo", "nom": "🚦 Semáforos"}, {"id": "pare", "nom": "🛑 PARE"}, {"id": "libre", "nom": "➡ Prioridad"}]:
			var act_ct := (ctrl_act == str(ct["id"]))
			var cid := str(ct["id"])
			hbox_ctrl.add_child(_crear_btn_cruce_compacto(
				str(ct["nom"]),
				Color(0.18, 0.15, 0.08, 0.92) if act_ct else COLOR_PANEL_SEC,
				COLOR_AMARILLO_SEL if act_ct else COLOR_BORDE,
				func(): cruce_control_trafico_cambiado.emit(cid),
				42.0, 14
			))

		_agregar_menu_mas_opciones_cruce()

	_crear_botones_accion_inferiores(
		func(): cruce_eliminar_solicitado.emit(),
		func(): cruce_edicion_cerrada.emit(),
		"Eliminar Cruce",
		"Cerrar Edición"
	)
	call_deferred("_ajustar_tamano_panel_propiedades")

func actualizar_datos_panel_cruce(datos: Dictionary) -> void:
	if datos.has("radio"):
		_actualizar_slider_val("Radio de Cruce", float(datos["radio"]))
	if datos.has("rotacion"):
		_actualizar_slider_val("Rotación Cruce", float(datos["rotacion"]))

func actualizar_seccion_ramales(datos_ramales: Array) -> void:
	_ultimo_ramales_cruce = datos_ramales.duplicate()
	if not _ultimo_datos_cruce.is_empty() and str(_ultimo_datos_cruce.get("modo_edicion", "general")) == "prioridad":
		mostrar_panel_edicion_cruce(_ultimo_datos_cruce, _ultimo_ramales_cruce)

func ocultar_panel_edicion_cruce() -> void:
	mostrar_boton_centrar_seleccion(false)
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func _seleccionar_boton_tipo_via(_tipo: int) -> void:
	pass

func mostrar_panel_edicion_punto_via(datos: Dictionary) -> void:
	_asegurar_panel_propiedades_visible_y_expandido()
	mostrar_boton_centrar_seleccion(true)
	if _btn_flotante_rotonda:
		_btn_flotante_rotonda.visible = false

	_ico_prop_header.texture = _cargar_icono_svg("via_modificar")
	if not _ico_prop_header.texture:
		_ico_prop_header.texture = _cargar_icono_svg("act_nivelar")
	_lbl_prop_titulo.text = "Editar Rasante"
	_lbl_prop_badge.text = "● Rasante"
	for child in _box_prop_contenido.get_children():
		_box_prop_contenido.remove_child(child)
		child.queue_free()
	if is_instance_valid(_popup_capas_terreno):
		_popup_capas_terreno.queue_free()
		_popup_capas_terreno = null
	_limpiar_sliders_contenido()

	_crear_fila_slider("Altura Rasante", "act_nivelar", -10.0, 35.0, float(datos.get("altura", 0.0)), "m", 0.5, func(v):
		punto_via_altura_cambiada.emit(v)
	)
	_crear_fila_slider("Peralte Curva", "act_rotar", -15.0, 15.0, float(datos.get("peralte", 0.0)), "°", 0.5, func(v):
		punto_via_peralte_cambiado.emit(v)
	)

	var btn_seguir := Button.new()
	btn_seguir.text = "＋ Seguir Carretera desde Aquí"
	btn_seguir.clip_text = true
	btn_seguir.custom_minimum_size = Vector2(0, 54)
	btn_seguir.add_theme_font_size_override("font_size", FONT_BOTON_ACCION) # 24px
	_estilar_boton(btn_seguir, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
	btn_seguir.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	if _fuente_ui:
		btn_seguir.add_theme_font_override("font", _fuente_ui)
	btn_seguir.pressed.connect(func(): seguir_carretera_desde_punto_solicitado.emit())
	_box_prop_contenido.add_child(btn_seguir)

	var btn_cerrar_tramo := Button.new()
	btn_cerrar_tramo.text = "☍ Seleccionar Tramo (A → B)"
	btn_cerrar_tramo.clip_text = true
	btn_cerrar_tramo.custom_minimum_size = Vector2(0, 48)
	btn_cerrar_tramo.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO) # 21px
	_estilar_boton(btn_cerrar_tramo, COLOR_PANEL_SEC, COLOR_AMARILLO_PRI, 12.0)
	if _fuente_ui:
		btn_cerrar_tramo.add_theme_font_override("font", _fuente_ui)
	btn_cerrar_tramo.pressed.connect(func(): seleccionar_tramo_desde_punto_solicitado.emit())
	_box_prop_contenido.add_child(btn_cerrar_tramo)

	var btn_adaptar := Button.new()
	btn_adaptar.text = "⊞ Adaptar Terreno al Tramo"
	btn_adaptar.clip_text = true
	btn_adaptar.custom_minimum_size = Vector2(0, 48)
	btn_adaptar.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO) # 21px
	_estilar_boton(btn_adaptar, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	if _fuente_ui:
		btn_adaptar.add_theme_font_override("font", _fuente_ui)
	btn_adaptar.pressed.connect(func(): adaptar_terreno_tramo_solicitado.emit())
	_box_prop_contenido.add_child(btn_adaptar)

	_agregar_menu_mas_opciones_cruce()

	_crear_botones_accion_inferiores(
		func(): punto_via_eliminado_solicitado.emit(),
		func(): punto_via_edicion_cerrada.emit(),
		"Eliminar Punto",
		"Finalizar Edición"
	)
	call_deferred("_ajustar_tamano_panel_propiedades")

func _agregar_menu_mas_opciones_cruce() -> void:
	var btn_mas_op := Button.new()
	btn_mas_op.text = "⚙ Más Opciones ▾"
	btn_mas_op.custom_minimum_size = Vector2(0, 48)
	btn_mas_op.add_theme_font_size_override("font_size", FONT_BOTON_MEDIO)
	_estilar_boton(btn_mas_op, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
	if _fuente_ui:
		btn_mas_op.add_theme_font_override("font", _fuente_ui)
	_box_prop_contenido.add_child(btn_mas_op)

	var vbox_mas_op := VBoxContainer.new()
	vbox_mas_op.add_theme_constant_override("separation", 6)
	vbox_mas_op.visible = false
	_box_prop_contenido.add_child(vbox_mas_op)

	btn_mas_op.pressed.connect(func():
		vbox_mas_op.visible = not vbox_mas_op.visible
		btn_mas_op.text = "⚙ Más Opciones ▴" if vbox_mas_op.visible else "⚙ Más Opciones ▾"
		call_deferred("_ajustar_tamano_panel_propiedades")
	)

	var opciones_cruce := [
		{"id": "cebra", "nom": "🚶 Cebra Peatonal", "color": COLOR_PANEL_SEC, "borde": COLOR_AMARILLO_SEL},
		{"id": "semaforos_3d", "nom": "🚦 Semáforos 3D", "color": COLOR_PANEL_SEC, "borde": COLOR_BORDE},
		{"id": "luminarias", "nom": "💡 Luminarias en Cruce", "color": COLOR_PANEL_SEC, "borde": COLOR_BORDE},
		{"id": "aceras", "nom": "🛣 Aceras en Cruce", "color": COLOR_PANEL_SEC, "borde": COLOR_BORDE},
		{"id": "limpiar", "nom": "🧹 Limpiar Equipamiento", "color": COLOR_PANEL_SEC, "borde": COLOR_CRIMSON_SALIR},
	]
	for op in opciones_cruce:
		var btn_op := Button.new()
		btn_op.text = op["nom"]
		btn_op.custom_minimum_size = Vector2(0, 46)
		btn_op.add_theme_font_size_override("font_size", FONT_BOTON_GRID)
		_estilar_boton(btn_op, op["color"], op["borde"], 10.0)
		if _fuente_ui:
			btn_op.add_theme_font_override("font", _fuente_ui)
		var op_id := str(op["id"])
		btn_op.pressed.connect(func(): cruce_mas_opcion_solicitada.emit(op_id))
		vbox_mas_op.add_child(btn_op)

func actualizar_datos_panel_punto_via(datos: Dictionary) -> void:
	if datos.has("altura"):
		_actualizar_slider_val("Altura Rasante", float(datos["altura"]))
	if datos.has("peralte"):
		_actualizar_slider_val("Peralte Curva", float(datos["peralte"]))

func ocultar_panel_edicion_punto_via() -> void:
	mostrar_boton_centrar_seleccion(false)
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func actualizar_subherramienta_externa(categoria: String, subherramienta: String) -> void:
	_categoria_activa = categoria
	_subherramienta_activa = subherramienta
	_id_item_activo = subherramienta
	_actualizar_estilo_botones_herramientas()
	_actualizar_panel_contextual(categoria, subherramienta)

func _seleccionar_boton_tipo_via_punto(_tipo: int) -> void:
	pass

func mostrar_panel_equipamiento_vias(_datos: Dictionary = {}) -> void:
	_asegurar_panel_propiedades_visible_y_expandido()

	_ico_prop_header.texture = _cargar_icono_svg("via_equipamiento")
	_lbl_prop_titulo.text = "Equipamiento Vial"
	_actualizar_badge_equipamiento(_datos)
	for child in _box_prop_contenido.get_children():
		_box_prop_contenido.remove_child(child)
		child.queue_free()
	if is_instance_valid(_popup_capas_terreno):
		_popup_capas_terreno.queue_free()
		_popup_capas_terreno = null
	_limpiar_sliders_contenido()

	var paso: int = int(_datos.get("paso", 0))
	_paso_equipamiento_actual = paso

	# Banner de guía paso a paso
	var panel_guia := PanelContainer.new()
	var sb_guia := StyleBoxFlat.new()
	sb_guia.bg_color = Color(0.18, 0.14, 0.06, 0.92) if paso < 2 else Color(0.08, 0.20, 0.12, 0.92)
	sb_guia.border_color = COLOR_AMARILLO_PRI if paso < 2 else Color(0.30, 0.85, 0.50, 0.85)
	sb_guia.set_border_width_all(1)
	sb_guia.set_corner_radius_all(10)
	sb_guia.set_content_margin_all(12)
	panel_guia.add_theme_stylebox_override("panel", sb_guia)
	_box_prop_contenido.add_child(panel_guia)

	var lbl_guia := Label.new()
	lbl_guia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_guia.add_theme_font_size_override("font_size", 17)
	lbl_guia.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if paso < 2 else Color(0.65, 1.0, 0.78))
	if _fuente_ui:
		lbl_guia.add_theme_font_override("font", _fuente_ui)
	if paso == 0:
		lbl_guia.text = "SELECCIÓN DE TRAMO\nToca directamente cualquier tramo de vía en 3D o elige Punto A → Punto B."
	elif paso == 1:
		lbl_guia.text = "PASO 2 DE 2 — Punto A fijado\n👉 Toca OTRO punto (●) de la carretera para elegir el FIN (Punto B)."
	else:
		lbl_guia.text = "✅ Tramo listo: %.1fm (%d puntos)\nPersonaliza tipo, superficie, señalización o equipamiento abajo." % [float(_datos.get("distancia", 0.0)), int(_datos.get("num_puntos", 0))]
	panel_guia.add_child(lbl_guia)

	if paso < 2:
		var btn_reset_a := Button.new()
		btn_reset_a.text = "↺ Cambiar Punto A" if paso == 1 else "✕ Cancelar"
		btn_reset_a.custom_minimum_size = Vector2(0, 44)
		btn_reset_a.add_theme_font_size_override("font_size", 18)
		_estilar_boton(btn_reset_a, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
		if _fuente_ui:
			btn_reset_a.add_theme_font_override("font", _fuente_ui)
		btn_reset_a.pressed.connect(func(): equipamiento_cancelar_solicitado.emit())
		_box_prop_contenido.add_child(btn_reset_a)
		_ajustar_tamano_panel_propiedades()
		return

	# Barra de 4 pestañas limpias para evitar saturar el inspector
	var hbox_tabs_tramo := HBoxContainer.new()
	hbox_tabs_tramo.add_theme_constant_override("separation", 6)
	_box_prop_contenido.add_child(hbox_tabs_tramo)

	var box_tab_equipar := VBoxContainer.new()
	box_tab_equipar.add_theme_constant_override("separation", 10)
	var box_tab_senales := VBoxContainer.new()
	box_tab_senales.add_theme_constant_override("separation", 10)
	var box_tab_estilo := VBoxContainer.new()
	box_tab_estilo.add_theme_constant_override("separation", 10)
	var box_tab_via := VBoxContainer.new()
	box_tab_via.add_theme_constant_override("separation", 10)

	var tabs_def := [
		{"id": "equipar", "nom": "Equipar", "box": box_tab_equipar},
		{"id": "senales", "nom": "Señales", "box": box_tab_senales},
		{"id": "estilo", "nom": "Superficie", "box": box_tab_estilo},
		{"id": "via", "nom": "Tipo Vía", "box": box_tab_via}
	]
	var btns_tabs_tramo: Array[Button] = []
	for t_it in tabs_def:
		var btn_t := Button.new()
		btn_t.text = t_it["nom"]
		btn_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_t.custom_minimum_size = Vector2(0, 44)
		btn_t.add_theme_font_size_override("font_size", 16)
		if _fuente_ui: btn_t.add_theme_font_override("font", _fuente_ui)
		var tid: String = t_it["id"]
		var act_t := (tid == _tab_equip_tramo)
		_estilar_boton(btn_t, Color(0.20, 0.16, 0.08, 0.94) if act_t else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if act_t else COLOR_BORDE, 10.0)
		btn_t.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_t else COLOR_TEXTO_PRI)
		btn_t.pressed.connect(func():
			_tab_equip_tramo = tid
			for idx_t in range(tabs_def.size()):
				var es_a: bool = (tabs_def[idx_t]["id"] == _tab_equip_tramo)
				(tabs_def[idx_t]["box"] as Control).visible = es_a
				_estilar_boton(btns_tabs_tramo[idx_t], Color(0.20, 0.16, 0.08, 0.94) if es_a else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if es_a else COLOR_BORDE, 10.0)
				btns_tabs_tramo[idx_t].add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_a else COLOR_TEXTO_PRI)
			_ajustar_tamano_panel_propiedades()
		)
		hbox_tabs_tramo.add_child(btn_t)
		btns_tabs_tramo.append(btn_t)
		(t_it["box"] as Control).visible = act_t

	_box_prop_contenido.add_child(box_tab_equipar)
	_box_prop_contenido.add_child(box_tab_senales)
	_box_prop_contenido.add_child(box_tab_estilo)
	_box_prop_contenido.add_child(box_tab_via)

	# ── PESTAÑA 1: EQUIPAR ───────────────────────────────────────────────
	var lbl_pre := Label.new()
	lbl_pre.text = "Estilos Rápidos (1 toque)"
	lbl_pre.add_theme_font_size_override("font_size", 17)
	lbl_pre.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_pre.add_theme_font_override("font", _fuente_ui)
	box_tab_equipar.add_child(lbl_pre)

	var hbox_pre := HBoxContainer.new()
	hbox_pre.add_theme_constant_override("separation", 8)
	box_tab_equipar.add_child(hbox_pre)
	for p in [{"id": "urbana", "nom": "Urbana"}, {"id": "carretera", "nom": "Carretera"}, {"id": "montana", "nom": "Montaña"}]:
		var btn_p := Button.new()
		btn_p.text = p["nom"]
		btn_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_p.custom_minimum_size = Vector2(0, 44)
		btn_p.add_theme_font_size_override("font_size", 16)
		_estilar_boton(btn_p, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
		if _fuente_ui: btn_p.add_theme_font_override("font", _fuente_ui)
		var pid: String = p["id"]
		btn_p.pressed.connect(func(): preset_equipamiento_solicitado.emit(pid))
		hbox_pre.add_child(btn_p)

	var lbl_elem := Label.new()
	lbl_elem.text = "Elemento Individual"
	lbl_elem.add_theme_font_size_override("font_size", 17)
	lbl_elem.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui: lbl_elem.add_theme_font_override("font", _fuente_ui)
	box_tab_equipar.add_child(lbl_elem)

	var grid_eq := GridContainer.new()
	grid_eq.columns = 3
	grid_eq.add_theme_constant_override("h_separation", 8)
	grid_eq.add_theme_constant_override("v_separation", 8)
	box_tab_equipar.add_child(grid_eq)

	var box_estilo_acera := VBoxContainer.new()
	box_estilo_acera.add_theme_constant_override("separation", 6)
	box_estilo_acera.visible = (_equip_tipo_ui_actual == 0)

	var tipos_eq := [
		{"t": 0, "nom": "Aceras"}, {"t": 1, "nom": "Bermas"}, {"t": 2, "nom": "Barreras"},
		{"t": 3, "nom": "Luces"}, {"t": 4, "nom": "Árboles"}, {"t": 5, "nom": "Reductor"},
		{"t": 6, "nom": "Puente"}, {"t": 7, "nom": "Túnel"}, {"t": 8, "nom": "Cebra"},
		{"t": 10, "nom": "Semáforo"}, {"t": 11, "nom": "Ojos Gato"}
	]
	var btns_eq: Array[Button] = []
	for item in tipos_eq:
		var btn_e := Button.new()
		btn_e.text = item["nom"]
		btn_e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_e.custom_minimum_size = Vector2(0, 44)
		btn_e.add_theme_font_size_override("font_size", 16)
		if _fuente_ui: btn_e.add_theme_font_override("font", _fuente_ui)
		var t_val: int = item["t"]
		var activo := (t_val == _equip_tipo_ui_actual)
		_estilar_boton(btn_e, Color(0.20, 0.16, 0.08, 0.94) if activo else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if activo else COLOR_BORDE, 10.0)
		btn_e.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if activo else COLOR_TEXTO_PRI)
		btn_e.pressed.connect(func():
			_equip_tipo_ui_actual = t_val
			equipamiento_tipo_cambiado.emit(t_val)
			box_estilo_acera.visible = (_equip_tipo_ui_actual == 0)
			for i in range(btns_eq.size()):
				var b_i: Button = btns_eq[i]
				var es_act: bool = (int(tipos_eq[i]["t"]) == _equip_tipo_ui_actual)
				_estilar_boton(b_i, Color(0.20, 0.16, 0.08, 0.94) if es_act else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if es_act else COLOR_BORDE, 10.0)
				b_i.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_act else COLOR_TEXTO_PRI)
			_ajustar_tamano_panel_propiedades()
		)
		grid_eq.add_child(btn_e)
		btns_eq.append(btn_e)

	box_tab_equipar.add_child(box_estilo_acera)

	# ── PESTAÑA 2: SEÑALES VERTICALES 3D ─────────────────────────────────
	var lbl_ts := Label.new()
	lbl_ts.text = "Señalización Vertical (3D Blender)"
	lbl_ts.add_theme_font_size_override("font_size", 18)
	lbl_ts.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_ts.add_theme_font_override("font", _fuente_ui)
	box_tab_senales.add_child(lbl_ts)

	var grid_ts := GridContainer.new()
	grid_ts.columns = 2
	grid_ts.add_theme_constant_override("h_separation", 8)
	grid_ts.add_theme_constant_override("v_separation", 8)
	box_tab_senales.add_child(grid_ts)
	var senales_lista := [
		{"id": 0, "nom": "PARE"}, {"id": 1, "nom": "Máx 60 km/h"},
		{"id": 5, "nom": "Máx 80 km/h"}, {"id": 2, "nom": "Curva Peligrosa"},
		{"id": 3, "nom": "Ceda el Paso"}, {"id": 4, "nom": "Zona Escolar"}
	]
	var btns_ts: Array[Button] = []
	for sn in senales_lista:
		var btn_sn := Button.new()
		btn_sn.text = sn["nom"]
		btn_sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_sn.custom_minimum_size = Vector2(0, 48)
		btn_sn.add_theme_font_size_override("font_size", 17)
		if _fuente_ui: btn_sn.add_theme_font_override("font", _fuente_ui)
		var sn_val: int = sn["id"]
		var sn_act := (sn_val == _tipo_senal_ui_actual)
		_estilar_boton(btn_sn, Color(0.20, 0.16, 0.08, 0.94) if sn_act else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if sn_act else COLOR_BORDE, 10.0)
		btn_sn.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if sn_act else COLOR_TEXTO_PRI)
		btn_sn.pressed.connect(func():
			_tipo_senal_ui_actual = sn_val
			equipamiento_tipo_cambiado.emit(9)
			equipamiento_tipo_senal_cambiado.emit(sn_val)
			for k in range(btns_ts.size()):
				var es_s: bool = (int(senales_lista[k]["id"]) == _tipo_senal_ui_actual)
				_estilar_boton(btns_ts[k], Color(0.20, 0.16, 0.08, 0.94) if es_s else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if es_s else COLOR_BORDE, 10.0)
				btns_ts[k].add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_s else COLOR_TEXTO_PRI)
		)
		grid_ts.add_child(btn_sn)
		btns_ts.append(btn_sn)

	var btn_ap_senal := Button.new()
	btn_ap_senal.text = "✓ Colocar Señal en Tramo"
	btn_ap_senal.custom_minimum_size = Vector2(0, 48)
	btn_ap_senal.add_theme_font_size_override("font_size", 18)
	_estilar_boton(btn_ap_senal, Color(0.16, 0.36, 0.20, 0.95), Color(0.35, 0.85, 0.45, 0.9), 10.0)
	if _fuente_ui: btn_ap_senal.add_theme_font_override("font", _fuente_ui)
	btn_ap_senal.pressed.connect(func():
		equipamiento_tipo_cambiado.emit(9)
		equipamiento_tipo_senal_cambiado.emit(_tipo_senal_ui_actual)
		equipamiento_aplicar_solicitado.emit()
	)
	box_tab_senales.add_child(btn_ap_senal)

	# ── PESTAÑA 3: SUPERFICIE PBR ────────────────────────────────────────
	var lbl_sup := Label.new()
	lbl_sup.text = "Material de Calzada (PBR)"
	lbl_sup.add_theme_font_size_override("font_size", 18)
	lbl_sup.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_sup.add_theme_font_override("font", _fuente_ui)
	box_tab_estilo.add_child(lbl_sup)

	var grid_sup := GridContainer.new()
	grid_sup.columns = 2
	grid_sup.add_theme_constant_override("h_separation", 8)
	grid_sup.add_theme_constant_override("v_separation", 8)
	box_tab_estilo.add_child(grid_sup)
	var sups := [
		{"id": 0, "nom": "Asfalto Estándar"}, {"id": 1, "nom": "Asfalto Nuevo"},
		{"id": 2, "nom": "Asfalto Desgastado"}, {"id": 3, "nom": "Adoquín"},
		{"id": 4, "nom": "Recebo / Grava"}, {"id": 5, "nom": "Ciclovía"},
		{"id": 6, "nom": "Arena"}, {"id": 7, "nom": "Cemento"},
		{"id": 8, "nom": "Tierra"}
	]
	for s_it in sups:
		var btn_s := Button.new()
		btn_s.text = s_it["nom"]
		btn_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_s.custom_minimum_size = Vector2(0, 46)
		btn_s.add_theme_font_size_override("font_size", 16)
		_estilar_boton(btn_s, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
		if _fuente_ui: btn_s.add_theme_font_override("font", _fuente_ui)
		var s_val: int = s_it["id"]
		btn_s.pressed.connect(func():
			_sup_via_ui_actual = s_val
			tramo_estilo_cambiado.emit(_sup_via_ui_actual, _dem_via_ui_actual)
		)
		grid_sup.add_child(btn_s)

	var lbl_dem := Label.new()
	lbl_dem.text = "Línea Central (Demarcación)"
	lbl_dem.add_theme_font_size_override("font_size", 18)
	lbl_dem.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_dem.add_theme_font_override("font", _fuente_ui)
	box_tab_estilo.add_child(lbl_dem)

	var grid_dem := GridContainer.new()
	grid_dem.columns = 2
	grid_dem.add_theme_constant_override("h_separation", 8)
	grid_dem.add_theme_constant_override("v_separation", 8)
	box_tab_estilo.add_child(grid_dem)
	var dems := [
		{"id": 0, "nom": "Estándar"}, {"id": 1, "nom": "━ Continua"},
		{"id": 2, "nom": "╌ Discontinua"}, {"id": 3, "nom": "═ Doble Continua"},
		{"id": 4, "nom": "Sin Línea"}
	]
	for d_it in dems:
		var btn_d := Button.new()
		btn_d.text = d_it["nom"]
		btn_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_d.custom_minimum_size = Vector2(0, 58)
		btn_d.add_theme_font_size_override("font_size", 20)
		var d_val: int = d_it["id"]
		_estilar_boton(btn_d, Color(0.22, 0.17, 0.08, 0.94) if _dem_via_ui_actual == d_val else Color(0.08, 0.09, 0.11, 0.82), COLOR_AMARILLO_SEL if _dem_via_ui_actual == d_val else COLOR_BORDE, 12.0, 2 if _dem_via_ui_actual == d_val else 1)
		btn_d.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _dem_via_ui_actual == d_val else COLOR_TEXTO_PRI)
		if _fuente_ui: btn_d.add_theme_font_override("font", _fuente_ui)
		btn_d.pressed.connect(func():
			_dem_via_ui_actual = d_val
			tramo_estilo_cambiado.emit(_sup_via_ui_actual, _dem_via_ui_actual)
		)
		grid_dem.add_child(btn_d)

	var lbl_fl := Label.new()
	lbl_fl.text = "Flechas Direccionales en Calzada"
	lbl_fl.add_theme_font_size_override("font_size", 19)
	lbl_fl.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_fl.add_theme_font_override("font", _fuente_ui)
	box_tab_estilo.add_child(lbl_fl)

	var grid_fl := GridContainer.new()
	grid_fl.columns = 2
	grid_fl.add_theme_constant_override("h_separation", 10)
	grid_fl.add_theme_constant_override("v_separation", 10)
	box_tab_estilo.add_child(grid_fl)
	var flechas_ops := [
		{"id": 0, "nom": "Ninguna"}, {"id": 1, "nom": "↑ Solo Recto"},
		{"id": 2, "nom": "↰ Izquierda"}, {"id": 3, "nom": "↱ Derecha"},
		{"id": 4, "nom": "↑↰ Recto + Izq"}, {"id": 5, "nom": "↑↱ Recto + Der"}
	]
	for fl_it in flechas_ops:
		var btn_fl := Button.new()
		btn_fl.text = fl_it["nom"]
		btn_fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_fl.custom_minimum_size = Vector2(0, 58)
		btn_fl.add_theme_font_size_override("font_size", 20)
		var f_val: int = fl_it["id"]
		_estilar_boton(btn_fl, Color(0.22, 0.17, 0.08, 0.94) if _flecha_via_ui_actual == f_val else Color(0.08, 0.09, 0.11, 0.82), COLOR_AMARILLO_SEL if _flecha_via_ui_actual == f_val else COLOR_BORDE, 12.0, 2 if _flecha_via_ui_actual == f_val else 1)
		btn_fl.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if _flecha_via_ui_actual == f_val else COLOR_TEXTO_PRI)
		if _fuente_ui: btn_fl.add_theme_font_override("font", _fuente_ui)
		btn_fl.pressed.connect(func():
			_flecha_via_ui_actual = f_val
			tramo_flechas_cambiado.emit(f_val)
		)
		grid_fl.add_child(btn_fl)

	var lbl_sep_tr := Label.new()
	lbl_sep_tr.text = "Separador Central del Tramo"
	lbl_sep_tr.add_theme_font_size_override("font_size", 19)
	lbl_sep_tr.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_sep_tr.add_theme_font_override("font", _fuente_ui)
	box_tab_estilo.add_child(lbl_sep_tr)

	var grid_sep_tr := GridContainer.new()
	grid_sep_tr.columns = 2
	grid_sep_tr.add_theme_constant_override("h_separation", 10)
	grid_sep_tr.add_theme_constant_override("v_separation", 10)
	box_tab_estilo.add_child(grid_sep_tr)
	var seps_tr := [
		{"id": 0, "nom": "Sin Separador"}, {"id": 1, "nom": "🌿 Verde"},
		{"id": 2, "nom": "🚧 Jersey"}, {"id": 3, "nom": "⬜ Concreto"}
	]
	for st_it in seps_tr:
		var btn_st := Button.new()
		btn_st.text = st_it["nom"]
		btn_st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_st.custom_minimum_size = Vector2(0, 58)
		btn_st.add_theme_font_size_override("font_size", 20)
		var st_val: int = st_it["id"]
		_estilar_boton(btn_st, Color(0.08, 0.09, 0.11, 0.82), COLOR_BORDE, 12.0)
		if _fuente_ui: btn_st.add_theme_font_override("font", _fuente_ui)
		btn_st.pressed.connect(func(): tramo_separador_cambiado.emit(st_val))
		grid_sep_tr.add_child(btn_st)

	# ── PESTAÑA 4: CONVERTIR TIPO DE VÍA ─────────────────────────────────
	var lbl_tipo_tramo := Label.new()
	lbl_tipo_tramo.text = "Cambiar Tipo de Vía del Tramo"
	lbl_tipo_tramo.add_theme_font_size_override("font_size", 18)
	lbl_tipo_tramo.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_ui: lbl_tipo_tramo.add_theme_font_override("font", _fuente_ui)
	box_tab_via.add_child(lbl_tipo_tramo)

	var grid_tv := GridContainer.new()
	grid_tv.columns = 2
	grid_tv.add_theme_constant_override("h_separation", 8)
	grid_tv.add_theme_constant_override("v_separation", 8)
	box_tab_via.add_child(grid_tv)
	var tipos_via_conv := [
		{"t": 4, "nom": "Calle 1C"}, {"t": 0, "nom": "Calle 2C"},
		{"t": 10, "nom": "Calle 3C"}, {"t": 1, "nom": "Avenida 4C"},
		{"t": 5, "nom": "Nacional 2C"}, {"t": 2, "nom": "Autopista 6C"},
		{"t": 6, "nom": "Doble 8C"}, {"t": 7, "nom": "Adoquín"},
		{"t": 8, "nom": "Recebo"}, {"t": 3, "nom": "Trocha"},
		{"t": 9, "nom": "Ciclovía"}
	]
	for tv_it in tipos_via_conv:
		var btn_tv := Button.new()
		btn_tv.text = tv_it["nom"]
		btn_tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_tv.custom_minimum_size = Vector2(0, 44)
		btn_tv.add_theme_font_size_override("font_size", 16)
		_estilar_boton(btn_tv, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
		if _fuente_ui: btn_tv.add_theme_font_override("font", _fuente_ui)
		var tv_val: int = tv_it["t"]
		btn_tv.pressed.connect(func(): tramo_cambiar_tipo_via_solicitado.emit(tv_val))
		grid_tv.add_child(btn_tv)

	var lbl_estilo_acera := Label.new()
	lbl_estilo_acera.text = "Material de Acera"
	lbl_estilo_acera.add_theme_font_size_override("font_size", 15)
	lbl_estilo_acera.add_theme_color_override("font_color", COLOR_TEXTO_SEC)
	if _fuente_ui: lbl_estilo_acera.add_theme_font_override("font", _fuente_ui)
	box_estilo_acera.add_child(lbl_estilo_acera)

	var hbox_acera := HBoxContainer.new()
	hbox_acera.add_theme_constant_override("separation", 6)
	box_estilo_acera.add_child(hbox_acera)
	var btns_acera: Array[Button] = []
	var estilos_acera := [
		{"id": 0, "nom": "Concreto"}, {"id": 1, "nom": "Adoquín"},
		{"id": 2, "nom": "Verde"}, {"id": 3, "nom": "Granito"}
	]
	for ea in estilos_acera:
		var btn_a := Button.new()
		btn_a.text = ea["nom"]
		btn_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_a.custom_minimum_size = Vector2(0, 38)
		btn_a.add_theme_font_size_override("font_size", 14)
		if _fuente_ui: btn_a.add_theme_font_override("font", _fuente_ui)
		var ea_val: int = ea["id"]
		var act_a := (ea_val == _tipo_acera_ui_actual)
		_estilar_boton(btn_a, Color(0.20, 0.16, 0.08, 0.94) if act_a else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if act_a else COLOR_BORDE, 8.0)
		btn_a.add_theme_color_override("font_color", COLOR_AMARILLO_SEL if act_a else COLOR_TEXTO_PRI)
		btn_a.pressed.connect(func():
			_tipo_acera_ui_actual = ea_val
			equipamiento_tipo_acera_cambiado.emit(ea_val)
			for j in range(btns_acera.size()):
				var es_aa: bool = (int(estilos_acera[j]["id"]) == _tipo_acera_ui_actual)
				_estilar_boton(btns_acera[j], Color(0.20, 0.16, 0.08, 0.94) if es_aa else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if es_aa else COLOR_BORDE, 8.0)
				btns_acera[j].add_theme_color_override("font_color", COLOR_AMARILLO_SEL if es_aa else COLOR_TEXTO_PRI)
		)
		hbox_acera.add_child(btn_a)
		btns_acera.append(btn_a)

	# 4. Lado (Ambos / Izquierda / Derecha)
	var hbox_lado := HBoxContainer.new()
	hbox_lado.add_theme_constant_override("separation", 6)
	_box_prop_contenido.add_child(hbox_lado)
	var btns_lado: Array[Button] = []
	var lados_eq := [{"l": 0, "nom": "Ambos Lados"}, {"l": 1, "nom": "Izquierda"}, {"l": 2, "nom": "Derecha"}]
	for l_it in lados_eq:
		var btn_l := Button.new()
		btn_l.text = l_it["nom"]
		btn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_l.custom_minimum_size = Vector2(0, 40)
		btn_l.add_theme_font_size_override("font_size", 15)
		if _fuente_ui: btn_l.add_theme_font_override("font", _fuente_ui)
		var l_val: int = l_it["l"]
		var act_l := (l_val == _equip_lado_ui_actual)
		_estilar_boton(btn_l, Color(0.20, 0.16, 0.08, 0.94) if act_l else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if act_l else COLOR_BORDE, 10.0)
		btn_l.pressed.connect(func():
			_equip_lado_ui_actual = l_val
			equipamiento_lado_cambiado.emit(l_val)
			for i in range(btns_lado.size()):
				var es_act: bool = (int(lados_eq[i]["l"]) == _equip_lado_ui_actual)
				_estilar_boton(btns_lado[i], Color(0.20, 0.16, 0.08, 0.94) if es_act else COLOR_PANEL_SEC, COLOR_BORDE_ACTIVO if es_act else COLOR_BORDE, 10.0)
		)
		hbox_lado.add_child(btn_l)
		btns_lado.append(btn_l)

	_crear_fila_slider("Ancho de Acera/Berma", "ico_pincel_radio", 1.0, 5.0, _ancho_equip_ui_actual, "m", 0.2, func(v):
		_ancho_equip_ui_actual = v
		equipamiento_ancho_cambiado.emit(v)
	)

	_crear_botones_accion_inferiores(
		func(): equipamiento_limpiar_solicitado.emit(),
		func(): equipamiento_aplicar_solicitado.emit(),
		"Limpiar Tramo",
		"Aplicar a Tramo"
	)

	var btn_otro_tramo := Button.new()
	btn_otro_tramo.text = "↺ Elegir Otro Tramo (A → B)"
	btn_otro_tramo.custom_minimum_size = Vector2(0, 42)
	btn_otro_tramo.add_theme_font_size_override("font_size", 16)
	_estilar_boton(btn_otro_tramo, COLOR_PANEL_SEC, COLOR_BORDE, 10.0)
	if _fuente_ui:
		btn_otro_tramo.add_theme_font_override("font", _fuente_ui)
	btn_otro_tramo.pressed.connect(func(): equipamiento_cancelar_solicitado.emit())
	_box_prop_contenido.add_child(btn_otro_tramo)

	_ajustar_tamano_panel_propiedades()

func _actualizar_badge_equipamiento(datos: Dictionary) -> void:
	var paso: int = int(datos.get("paso", 0))
	_paso_equipamiento_actual = paso
	if not is_instance_valid(_lbl_prop_badge):
		return
	if paso == 1:
		_lbl_prop_badge.text = "● Elige Punto B"
	elif paso == 2:
		_lbl_prop_badge.text = "● %.0fm (%d pts)" % [float(datos.get("distancia", 0.0)), int(datos.get("num_puntos", 0))]
	else:
		_lbl_prop_badge.text = "● Elige Punto A"

func actualizar_datos_panel_equipamiento(datos: Dictionary) -> void:
	_actualizar_badge_equipamiento(datos)
	if datos.has("ancho"):
		_actualizar_slider_val("Ancho de Acera/Berma", float(datos["ancho"]))

func ocultar_panel_equipamiento_vias() -> void:
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

var _panel_aceras_root: PanelContainer = null
var _lbl_acera_info: Label = null
var _lbl_acera_medidas: Label = null
var _btn_acera_listo: Button = null
var _btn_acera_cancelar: Button = null
var _btns_acera_estilo: Array[Button] = []
var _btn_acera_izq: Button = null
var _btn_acera_der: Button = null
var _btn_flotante_crear_acera: Button = null

func _asegurar_ui_aceras() -> void:
	if is_instance_valid(_panel_aceras_root):
		return
	# Barra inferior horizontal grande y legible (Automotive Glassmorphism, sin sliders)
	var p := PanelContainer.new()
	p.name = "PanelAceras"
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = -640
	p.offset_right = 640
	p.offset_bottom = -22
	p.offset_top = -158
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.60)
	sb.shadow_size = 18
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	_panel_aceras_root = p

	var vb_root := VBoxContainer.new()
	vb_root.add_theme_constant_override("separation", 10)
	p.add_child(vb_root)

	_lbl_acera_info = Label.new()
	_lbl_acera_info.text = "TOCA UN PUNTO AMARILLO DE LA VIA"
	_lbl_acera_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_acera_info.add_theme_font_size_override("font_size", 16)
	_lbl_acera_info.add_theme_color_override("font_color", COLOR_AMARILLO_PRI)
	if _fuente_ui: _lbl_acera_info.add_theme_font_override("font", _fuente_ui)
	vb_root.add_child(_lbl_acera_info)

	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 12)
	vb_root.add_child(fila)

	# 1. Materiales (botones grandes tactiles)
	_btns_acera_estilo.clear()
	var nombres_est := ["CONCRETO", "ADOQUIN", "VERDE", "GRANITO"]
	for i in range(nombres_est.size()):
		var b := Button.new()
		b.text = nombres_est[i]
		b.custom_minimum_size = Vector2(142, 60)
		b.focus_mode = Control.FOCUS_NONE
		if _fuente_ui: b.add_theme_font_override("font", _fuente_ui)
		b.add_theme_font_size_override("font_size", 17)
		var idx_cap := i
		b.pressed.connect(func(): acera_estilo_cambiado.emit(idx_cap))
		fila.add_child(b)
		_btns_acera_estilo.append(b)

	var sep1 := VSeparator.new()
	sep1.modulate = Color(1, 1, 1, 0.25)
	fila.add_child(sep1)

	# 2. Lado IZQ / DER
	_btn_acera_izq = Button.new()
	_btn_acera_izq.text = "IZQ"
	_btn_acera_izq.custom_minimum_size = Vector2(88, 60)
	_btn_acera_izq.focus_mode = Control.FOCUS_NONE
	if _fuente_ui: _btn_acera_izq.add_theme_font_override("font", _fuente_ui)
	_btn_acera_izq.add_theme_font_size_override("font_size", 18)
	_btn_acera_izq.pressed.connect(func(): acera_lado_cambiado.emit(true))
	fila.add_child(_btn_acera_izq)

	_btn_acera_der = Button.new()
	_btn_acera_der.text = "DER"
	_btn_acera_der.custom_minimum_size = Vector2(88, 60)
	_btn_acera_der.focus_mode = Control.FOCUS_NONE
	if _fuente_ui: _btn_acera_der.add_theme_font_override("font", _fuente_ui)
	_btn_acera_der.add_theme_font_size_override("font_size", 18)
	_btn_acera_der.pressed.connect(func(): acera_lado_cambiado.emit(false))
	fila.add_child(_btn_acera_der)

	var sep2 := VSeparator.new()
	sep2.modulate = Color(1, 1, 1, 0.25)
	fila.add_child(sep2)

	# 3. Telemetria clara (el ajuste se hace con las flechas 3D)
	_lbl_acera_medidas = Label.new()
	_lbl_acera_medidas.text = "ANCHO 2.0 M\nLARGO 0.0 M"
	_lbl_acera_medidas.custom_minimum_size = Vector2(168, 0)
	_lbl_acera_medidas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_acera_medidas.add_theme_font_size_override("font_size", 16)
	_lbl_acera_medidas.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_ui: _lbl_acera_medidas.add_theme_font_override("font", _fuente_ui)
	fila.add_child(_lbl_acera_medidas)

	var sep3 := VSeparator.new()
	sep3.modulate = Color(1, 1, 1, 0.25)
	fila.add_child(sep3)

	# 4. Acciones Cancelar / Listo
	_btn_acera_cancelar = Button.new()
	_btn_acera_cancelar.text = "X"
	_btn_acera_cancelar.custom_minimum_size = Vector2(66, 60)
	_btn_acera_cancelar.focus_mode = Control.FOCUS_NONE
	if _fuente_ui: _btn_acera_cancelar.add_theme_font_override("font", _fuente_ui)
	_btn_acera_cancelar.add_theme_font_size_override("font_size", 22)
	_estilar_boton(_btn_acera_cancelar, Color(0.26, 0.09, 0.09, 0.94), Color(0.78, 0.28, 0.26, 0.95), 12.0)
	_btn_acera_cancelar.pressed.connect(func(): acera_cancelar_solicitada.emit())
	fila.add_child(_btn_acera_cancelar)

	_btn_acera_listo = Button.new()
	_btn_acera_listo.text = "LISTO"
	_btn_acera_listo.custom_minimum_size = Vector2(148, 60)
	_btn_acera_listo.focus_mode = Control.FOCUS_NONE
	if _fuente_ui: _btn_acera_listo.add_theme_font_override("font", _fuente_ui)
	_btn_acera_listo.add_theme_font_size_override("font_size", 22)
	_estilar_boton(_btn_acera_listo, COLOR_AMARILLO_PRI, COLOR_AMARILLO_SEL, 12.0)
	_btn_acera_listo.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	_btn_acera_listo.pressed.connect(func(): acera_listo_solicitada.emit())
	fila.add_child(_btn_acera_listo)

	# Boton 3D flotante "CREAR ACERA" sobre el punto de via seleccionado
	_btn_flotante_crear_acera = Button.new()
	_btn_flotante_crear_acera.name = "BtnCrearAcera3D"
	_btn_flotante_crear_acera.text = "CREAR ACERA"
	_btn_flotante_crear_acera.visible = false
	_btn_flotante_crear_acera.custom_minimum_size = Vector2(250, 66)
	_btn_flotante_crear_acera.size = Vector2(250, 66)
	_btn_flotante_crear_acera.focus_mode = Control.FOCUS_NONE
	if _fuente_ui: _btn_flotante_crear_acera.add_theme_font_override("font", _fuente_ui)
	_btn_flotante_crear_acera.add_theme_font_size_override("font_size", 22)
	_estilar_boton(_btn_flotante_crear_acera, COLOR_AMARILLO_PRI, Color(1.0, 0.86, 0.42, 1.0), 14.0)
	_btn_flotante_crear_acera.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
	_btn_flotante_crear_acera.pressed.connect(func(): acera_crear_solicitada.emit())
	add_child(_btn_flotante_crear_acera)

func mostrar_panel_aceras(estado: Dictionary) -> void:
	_asegurar_ui_aceras()
	# En modo Aceras no mostramos el panel lateral compartido; se restaura al salir en ocultar_panel_aceras()
	if is_instance_valid(_panel_propiedades):
		_panel_propiedades.visible = false
	if is_instance_valid(_hbox_flotante_inferior):
		_hbox_flotante_inferior.visible = false
	_panel_aceras_root.visible = true
	var en_ed := bool(estado.get("en_edicion", false))
	var tiene_pt := bool(estado.get("tiene_punto", false))
	var est_idx := int(estado.get("estilo", 0))
	var es_izq := bool(estado.get("lado_izq", false))
	var ancho := float(estado.get("ancho", 2.0))
	var largo := float(estado.get("largo_total", 0.0))

	if en_ed:
		_lbl_acera_info.text = "ARRASTRA LAS FLECHAS 3D PARA AJUSTAR LARGO Y ANCHO · PULSA LISTO AL TERMINAR"
	elif tiene_pt:
		_lbl_acera_info.text = "PULSA 'CREAR ACERA' SOBRE EL PUNTO SELECCIONADO (%s)" % str(estado.get("punto_nombre", ""))
	else:
		_lbl_acera_info.text = "TOCA UN PUNTO AMARILLO DE LA VIA PARA CREAR UNA ACERA"

	for i in range(_btns_acera_estilo.size()):
		var act := (i == est_idx)
		_estilar_boton(_btns_acera_estilo[i], COLOR_AMARILLO_SEL if act else COLOR_PANEL_SEC, COLOR_AMARILLO_PRI if act else COLOR_BORDE, 10.0)
		_btns_acera_estilo[i].add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL if act else COLOR_TEXTO_PRI)

	_estilar_boton(_btn_acera_izq, COLOR_AMARILLO_SEL if es_izq else COLOR_PANEL_SEC, COLOR_AMARILLO_PRI if es_izq else COLOR_BORDE, 10.0)
	_btn_acera_izq.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL if es_izq else COLOR_TEXTO_PRI)
	_estilar_boton(_btn_acera_der, COLOR_AMARILLO_SEL if not es_izq else COLOR_PANEL_SEC, COLOR_AMARILLO_PRI if not es_izq else COLOR_BORDE, 10.0)
	_btn_acera_der.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL if not es_izq else COLOR_TEXTO_PRI)

	_lbl_acera_medidas.text = "ANCHO %.1f M\nLARGO %.1f M" % [ancho, largo]
	_btn_acera_listo.disabled = not en_ed
	_btn_acera_cancelar.disabled = not en_ed

func ocultar_panel_aceras() -> void:
	if is_instance_valid(_panel_aceras_root):
		_panel_aceras_root.visible = false
	if is_instance_valid(_btn_flotante_crear_acera):
		_btn_flotante_crear_acera.visible = false
	if is_instance_valid(_panel_propiedades):
		_panel_propiedades.visible = true

func actualizar_boton_crear_acera_3d(mostrar: bool, pos_2d: Vector2, es_cruce: bool = false) -> void:
	_asegurar_ui_aceras()
	_btn_flotante_crear_acera.visible = mostrar
	if mostrar:
		_btn_flotante_crear_acera.text = "ADAPTAR ACERAS" if es_cruce else "CREAR ACERA"
		var w_b := 290.0 if es_cruce else 250.0
		_btn_flotante_crear_acera.custom_minimum_size = Vector2(w_b, 66)
		_btn_flotante_crear_acera.size = Vector2(w_b, 66)
		_btn_flotante_crear_acera.position = pos_2d - _btn_flotante_crear_acera.size * 0.5

func mostrar_panel_edicion_objeto(datos: Dictionary) -> void:
	_asegurar_panel_propiedades_visible_y_expandido()
	mostrar_boton_centrar_seleccion(true)
	if _btn_flotante_rotonda:
		_btn_flotante_rotonda.visible = false
	if _hbox_flotante_inferior:
		_hbox_flotante_inferior.visible = false

	_ico_prop_header.texture = _cargar_icono_svg("cat_ciudad")
	_lbl_prop_titulo.text = "Inspector: " + str(datos.get("nombre", "Objeto"))
	_lbl_prop_badge.text = "● Objeto"
	for child in _box_prop_contenido.get_children():
		_box_prop_contenido.remove_child(child)
		child.queue_free()
	if is_instance_valid(_popup_capas_terreno):
		_popup_capas_terreno.queue_free()
		_popup_capas_terreno = null
	_limpiar_sliders_contenido()

	var rot := float(datos.get("rotacion_y", 0.0))
	if _categoria_activa == "ciudad":
		var hbox_ed := HBoxContainer.new()
		hbox_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox_ed.add_theme_constant_override("separation", 12)
		_box_prop_contenido.add_child(hbox_ed)

		var card_nom := PanelContainer.new()
		card_nom.custom_minimum_size = Vector2(210, 84)
		_estilar_panel_glass(card_nom, Color(0.09, 0.10, 0.12, 0.92), COLOR_AMARILLO_SEL, 12.0, 12.0)
		var lbl_n := Label.new()
		lbl_n.text = str(datos.get("nombre", "Edificación"))
		lbl_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_n.add_theme_font_size_override("font_size", 22)
		lbl_n.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui: lbl_n.add_theme_font_override("font", _fuente_ui)
		card_nom.add_child(lbl_n)
		hbox_ed.add_child(card_nom)

		var card_rot := PanelContainer.new()
		card_rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_rot.custom_minimum_size = Vector2(260, 84)
		_estilar_panel_glass(card_rot, Color(0.09, 0.10, 0.12, 0.92), COLOR_BORDE, 12.0, 12.0)
		var vb_r := VBoxContainer.new()
		vb_r.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_r.add_theme_constant_override("separation", 4)
		card_rot.add_child(vb_r)
		var lbl_r := Label.new()
		lbl_r.text = "Rotación: %d°" % int(round(rot))
		lbl_r.add_theme_font_size_override("font_size", 20)
		lbl_r.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui: lbl_r.add_theme_font_override("font", _fuente_ui)
		vb_r.add_child(lbl_r)
		var sl_r := HSlider.new()
		sl_r.min_value = 0.0
		sl_r.max_value = 360.0
		sl_r.step = 5.0
		sl_r.value = rot
		sl_r.custom_minimum_size = Vector2(0, 32)
		sl_r.value_changed.connect(func(v: float):
			lbl_r.text = "Rotación: %d°" % int(round(v))
			objeto_rotacion_fijada.emit(v)
		)
		vb_r.add_child(sl_r)
		hbox_ed.add_child(card_rot)

		if str(datos.get("id", "")) in ["fabrica_mensajeria", "casa_modular"]:
			var btn_via := Button.new()
			btn_via.text = "🛣 Conectar Carretera"
			btn_via.custom_minimum_size = Vector2(240, 84)
			btn_via.add_theme_font_size_override("font_size", 21)
			_estilar_boton(btn_via, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 12.0, 2)
			btn_via.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
			if _fuente_ui: btn_via.add_theme_font_override("font", _fuente_ui)
			btn_via.pressed.connect(func(): objeto_conectar_carretera_solicitado.emit())
			hbox_ed.add_child(btn_via)

		var btn_listo := Button.new()
		btn_listo.text = "✓ Listo"
		btn_listo.custom_minimum_size = Vector2(156, 84)
		btn_listo.add_theme_font_size_override("font_size", 24)
		_estilar_boton(btn_listo, COLOR_AMARILLO_SEL, COLOR_AMARILLO_PRI, 12.0)
		btn_listo.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
		if _fuente_ui: btn_listo.add_theme_font_override("font", _fuente_ui)
		btn_listo.pressed.connect(func(): objeto_edicion_cerrada.emit())
		hbox_ed.add_child(btn_listo)
		call_deferred("_ajustar_tamano_panel_propiedades")
		return
	_crear_fila_slider("Rotación Objeto", "act_rotar", 0.0, 360.0, rot, "°", 5.0, func(v):
		objeto_rotacion_fijada.emit(v)
	)

	var incl := float(datos.get("rotacion_z", 0.0))
	_crear_fila_slider("Inclinacion Lateral", "act_rotar", -90.0, 90.0, incl, "°", 5.0, func(v):
		objeto_inclinacion_fijada.emit(v)
	)

	var hbox_acts := HBoxContainer.new()
	hbox_acts.add_theme_constant_override("separation", 10)
	_box_prop_contenido.add_child(hbox_acts)

	var btn_mov := Button.new()
	btn_mov.text = "Mover Objeto"
	btn_mov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mov.custom_minimum_size = Vector2(0, 56)
	btn_mov.add_theme_font_size_override("font_size", 20)
	_estilar_boton(btn_mov, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	if _fuente_ui:
		btn_mov.add_theme_font_override("font", _fuente_ui)
	btn_mov.pressed.connect(func():
		_modo_mover_objeto_ui = not _modo_mover_objeto_ui
		objeto_mover_alternado.emit(_modo_mover_objeto_ui)
	)
	hbox_acts.add_child(btn_mov)

	_crear_botones_accion_inferiores(
		func(): objeto_eliminar_solicitado.emit(),
		func(): objeto_edicion_cerrada.emit(),
		"Demoler Objeto",
		"✓ Listo"
	)
	call_deferred("_ajustar_tamano_panel_propiedades")

func actualizar_datos_panel_objeto(datos: Dictionary) -> void:
	if datos.has("rotacion_y"):
		_actualizar_slider_val("Rotación Objeto", float(datos["rotacion_y"]))
	if datos.has("rotacion_z"):
		_actualizar_slider_val("Inclinacion Lateral", float(datos["rotacion_z"]))

func ocultar_panel_edicion_objeto() -> void:
	mostrar_boton_centrar_seleccion(false)
	_actualizar_panel_contextual(_categoria_activa, _subherramienta_activa)

func mostrar_panel_variaciones_garaje(id_actual: String) -> void:
	if _categoria_activa == "ciudad":
		ocultar_panel_variaciones_garaje()
		return
	for i in range(VARIACIONES_GARAJE.size()):
		if VARIACIONES_GARAJE[i]["id"] == id_actual:
			_idx_var_garaje = i
			break
	if not is_instance_valid(_panel_variaciones_garaje):
		_panel_variaciones_garaje = PanelContainer.new()
		_panel_variaciones_garaje.name = "PanelVariacionesGaraje"
		_panel_variaciones_garaje.anchor_left = 0.0
		_panel_variaciones_garaje.anchor_right = 0.0
		_panel_variaciones_garaje.anchor_top = 0.0
		_panel_variaciones_garaje.anchor_bottom = 0.0
		_panel_variaciones_garaje.offset_left = 24.0
		_panel_variaciones_garaje.offset_top = 148.0
		_panel_variaciones_garaje.custom_minimum_size = Vector2(390.0, 118.0)
		_panel_variaciones_garaje.mouse_filter = Control.MOUSE_FILTER_STOP
		_estilar_panel_glass(_panel_variaciones_garaje, COLOR_PANEL, COLOR_AMARILLO_SEL, 14.0, 14.0)
		add_child(_panel_variaciones_garaje)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 10)
		_panel_variaciones_garaje.add_child(vbox)

		var hdr := HBoxContainer.new()
		vbox.add_child(hdr)
		var lbl_t := Label.new()
		lbl_t.text = "🚛 VARIACIONES DE TALLER"
		lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_t.add_theme_font_size_override("font_size", 16)
		lbl_t.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lbl_t.add_theme_font_override("font", _fuente_ui)
		hdr.add_child(lbl_t)

		var btn_x := Button.new()
		btn_x.text = "✕"
		btn_x.custom_minimum_size = Vector2(36, 36)
		_estilar_boton(btn_x, COLOR_PANEL_SEC, COLOR_BORDE, 8.0)
		btn_x.pressed.connect(ocultar_panel_variaciones_garaje)
		hdr.add_child(btn_x)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vbox.add_child(row)

		var btn_prev := Button.new()
		btn_prev.text = "◀"
		btn_prev.custom_minimum_size = Vector2(54, 48)
		btn_prev.add_theme_font_size_override("font_size", 20)
		_estilar_boton(btn_prev, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
		btn_prev.pressed.connect(func():
			_idx_var_garaje = (_idx_var_garaje - 1 + VARIACIONES_GARAJE.size()) % VARIACIONES_GARAJE.size()
			_actualizar_texto_var_garaje()
			variacion_garaje_cambiada.emit(VARIACIONES_GARAJE[_idx_var_garaje]["id"])
		)
		row.add_child(btn_prev)

		_lbl_var_garaje = Label.new()
		_lbl_var_garaje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl_var_garaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_var_garaje.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_var_garaje.add_theme_font_size_override("font_size", 18)
		_lbl_var_garaje.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		if _fuente_ui:
			_lbl_var_garaje.add_theme_font_override("font", _fuente_ui)
		row.add_child(_lbl_var_garaje)

		var btn_next := Button.new()
		btn_next.text = "▶"
		btn_next.custom_minimum_size = Vector2(54, 48)
		btn_next.add_theme_font_size_override("font_size", 20)
		_estilar_boton(btn_next, COLOR_PANEL_SEC, COLOR_AMARILLO_SEL, 10.0)
		btn_next.pressed.connect(func():
			_idx_var_garaje = (_idx_var_garaje + 1) % VARIACIONES_GARAJE.size()
			_actualizar_texto_var_garaje()
			variacion_garaje_cambiada.emit(VARIACIONES_GARAJE[_idx_var_garaje]["id"])
		)
		row.add_child(btn_next)

	_actualizar_texto_var_garaje()
	_panel_variaciones_garaje.visible = true

func _actualizar_texto_var_garaje() -> void:
	if is_instance_valid(_lbl_var_garaje):
		var v: Dictionary = VARIACIONES_GARAJE[_idx_var_garaje]
		_lbl_var_garaje.text = "%d/%d · %s" % [_idx_var_garaje + 1, VARIACIONES_GARAJE.size(), v["nom"]]

func ocultar_panel_variaciones_garaje() -> void:
	if is_instance_valid(_panel_variaciones_garaje):
		_panel_variaciones_garaje.visible = false

# ── 10. HELPERS DE ESTILO GLASSMORPHISM ──────────────────────────────
func _estilar_panel_glass(panel: PanelContainer, color_fondo: Color, color_borde: Color = COLOR_BORDE, radio: float = 20.0, margen: float = 16.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color_fondo
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = color_borde
	sb.corner_radius_top_left = int(radio)
	sb.corner_radius_top_right = int(radio)
	sb.corner_radius_bottom_right = int(radio)
	sb.corner_radius_bottom_left = int(radio)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	sb.content_margin_left = margen
	sb.content_margin_right = margen
	sb.content_margin_top = margen
	sb.content_margin_bottom = margen
	panel.add_theme_stylebox_override("panel", sb)

func _estilar_boton(btn: Button, color_fondo: Color, color_borde: Color = COLOR_BORDE, radio: float = 12.0, grosor: int = 1) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sb_normal := StyleBoxFlat.new()
	sb_normal.bg_color = color_fondo
	sb_normal.border_width_left = grosor
	sb_normal.border_width_top = grosor
	sb_normal.border_width_right = grosor
	sb_normal.border_width_bottom = grosor
	sb_normal.border_color = color_borde
	sb_normal.corner_radius_top_left = int(radio)
	sb_normal.corner_radius_top_right = int(radio)
	sb_normal.corner_radius_bottom_right = int(radio)
	sb_normal.corner_radius_bottom_left = int(radio)
	sb_normal.content_margin_left = 14.0
	sb_normal.content_margin_right = 14.0
	sb_normal.content_margin_top = 10.0
	sb_normal.content_margin_bottom = 10.0
	sb_normal.shadow_color = Color(0, 0, 0, 0.35)
	sb_normal.shadow_size = 5
	sb_normal.shadow_offset = Vector2(0, 2)
	btn.add_theme_stylebox_override("normal", sb_normal)

	var sb_hover := sb_normal.duplicate()
	sb_hover.bg_color = color_fondo.lightened(0.08)
	sb_hover.border_color = COLOR_AMARILLO_SEL
	btn.add_theme_stylebox_override("hover", sb_hover)

	var sb_pressed := sb_normal.duplicate()
	sb_pressed.bg_color = color_fondo.lightened(0.16)
	sb_pressed.border_color = COLOR_AMARILLO_SEL
	btn.add_theme_stylebox_override("pressed", sb_pressed)

func _crear_tarjeta_seccion(titulo: String, padre: Control) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilar_panel_glass(card, Color(0.09, 0.10, 0.12, 0.90), Color(0.78, 0.81, 0.85, 0.22), 14.0, 14.0)
	padre.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	if not titulo.is_empty():
		var lbl := Label.new()
		lbl.text = titulo
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
		if _fuente_ui:
			lbl.add_theme_font_override("font", _fuente_ui)
		vbox.add_child(lbl)
	return vbox

func _estilar_boton_pildora(btn: Button, activo: bool) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_right = 16
	sb.corner_radius_bottom_left = 16

	if activo:
		sb.bg_color = COLOR_AMARILLO_SEL
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = COLOR_AMARILLO_PRI
		sb.shadow_color = Color(1.0, 0.77, 0.18, 0.35)
		sb.shadow_size = 8
		btn.add_theme_color_override("font_color", COLOR_FONDO_PRINCIPAL)
		btn.add_theme_color_override("icon_normal_color", COLOR_FONDO_PRINCIPAL)
		btn.add_theme_color_override("icon_hover_color", COLOR_FONDO_PRINCIPAL)
		btn.add_theme_color_override("icon_pressed_color", COLOR_FONDO_PRINCIPAL)
	else:
		sb.bg_color = COLOR_PANEL_SEC
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = COLOR_BORDE
		btn.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
		btn.add_theme_color_override("icon_normal_color", COLOR_TEXTO_PRI)
		btn.add_theme_color_override("icon_hover_color", COLOR_TEXTO_PRI)
		btn.add_theme_color_override("icon_pressed_color", COLOR_TEXTO_PRI)

	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate()
	if not activo:
		sb_h.border_color = COLOR_AMARILLO_SEL
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb)

func _estilar_boton_categoria_cuadrado(btn: Button, activo: bool) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_right = 14
	sb.corner_radius_bottom_left = 14
	sb.border_width_left = 2 if activo else 1
	sb.border_width_top = 2 if activo else 1
	sb.border_width_right = 2 if activo else 1
	sb.border_width_bottom = 2 if activo else 1
	if activo:
		sb.bg_color = Color(0.22, 0.17, 0.08, 0.96)
		sb.border_color = COLOR_AMARILLO_SEL
		sb.shadow_color = Color(0.88, 0.68, 0.28, 0.25)
		sb.shadow_size = 6
	else:
		sb.bg_color = Color(0.08, 0.09, 0.11, 0.88)
		sb.border_color = Color(0.78, 0.81, 0.85, 0.22)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
		sb.shadow_size = 4
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.border_color = COLOR_AMARILLO_SEL
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)

func _estilar_slider_moderno(slider: HSlider) -> void:
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = COLOR_FONDO_PRINCIPAL
	sb_bg.border_width_left = 1
	sb_bg.border_width_top = 1
	sb_bg.border_width_right = 1
	sb_bg.border_width_bottom = 1
	sb_bg.border_color = COLOR_BORDE
	sb_bg.corner_radius_top_left = 4
	sb_bg.corner_radius_top_right = 4
	sb_bg.corner_radius_bottom_right = 4
	sb_bg.corner_radius_bottom_left = 4
	sb_bg.content_margin_top = 3
	sb_bg.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", sb_bg)

	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = COLOR_AMARILLO_SEL
	sb_grab.corner_radius_top_left = 4
	sb_grab.corner_radius_top_right = 4
	sb_grab.corner_radius_bottom_right = 4
	sb_grab.corner_radius_bottom_left = 4
	sb_grab.content_margin_top = 3
	sb_grab.content_margin_bottom = 3
	slider.add_theme_stylebox_override("grabber_area", sb_grab)
	slider.add_theme_stylebox_override("grabber_area_highlight", sb_grab)

	if not _textura_grabber:
		_textura_grabber = _crear_textura_grabber()
	slider.add_theme_icon_override("grabber", _textura_grabber)
	slider.add_theme_icon_override("grabber_highlight", _textura_grabber)

func _crear_textura_grabber() -> Texture2D:
	var dim := 28
	var img := Image.create_empty(dim, dim, false, Image.FORMAT_RGBA8)
	var centro := Vector2(dim * 0.5, dim * 0.5)
	var r_fill := 9.0
	var r_anti := 12.0
	for x in dim:
		for y in dim:
			var d := centro.distance_to(Vector2(x, y))
			if d <= r_fill:
				img.set_pixel(x, y, COLOR_AMARILLO_SEL)
			elif d <= r_anti:
				var a: float = clamp(1.0 - (d - r_fill) / (r_anti - r_fill), 0.0, 1.0)
				img.set_pixel(x, y, Color(COLOR_AMARILLO_SEL.r, COLOR_AMARILLO_SEL.g, COLOR_AMARILLO_SEL.b, a))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)

# ── 11. RESPONSIVE Y REDIMENSIONADO ──────────────────────────────────
func _on_viewport_size_changed() -> void:
	if not get_viewport():
		return
	var vp_size: Vector2i = get_viewport().size
	if _panel_propiedades:
		var off_l: float = -500.0 if vp_size.x < 1200 else -580.0
		_panel_propiedades.anchor_left = 1.0
		_panel_propiedades.anchor_right = 1.0
		_panel_propiedades.anchor_top = 1.0
		_panel_propiedades.anchor_bottom = 1.0
		_panel_propiedades.offset_left = off_l
		_panel_propiedades.offset_right = -20.0
		_panel_propiedades.offset_bottom = -16.0
		if _esta_colapsado_propiedades:
			_panel_propiedades.offset_top = -16.0 - 68.0
		else:
			_ajustar_tamano_panel_propiedades()
	if _zona_rotacion_camara:
		_zona_rotacion_camara.offset_left = -738.0 if vp_size.x < 1200 else -818.0
		_zona_rotacion_camara.offset_right = -366.0
	if _panel_sliders:
		_panel_sliders.offset_left = 148.0
		_panel_sliders.offset_right = 560.0 if vp_size.x < 1200 else 620.0
		_actualizar_panel_sliders()
	_ajustar_barra_superior_hud()
	if _panel_herramientas:
		_ajustar_tamano_panel_herramientas()

func _obtener_metadatos_herramienta(categoria: String, subherramienta: String) -> Dictionary:
	var dict_nombres = {
		"elevar": {"titulo": "Elevar Terreno", "icono": "terreno_elevar"},
		"bajar": {"titulo": "Bajar Terreno", "icono": "terreno_bajar"},
		"aplanar": {"titulo": "Aplanar Terreno", "icono": "terreno_aplanar"},
		"suavizar": {"titulo": "Suavizar Terreno", "icono": "terreno_suavizar"},
		"pintar": {"titulo": "Pintar Terreno", "icono": "terreno_pintar"},
		"follaje": {"titulo": "Pintar Follaje 3D", "icono": "terreno_cesped"},
		"cesped": {"titulo": "Pintar Césped", "icono": "terreno_cesped"},
		"tierra": {"titulo": "Pintar Tierra", "icono": "terreno_tierra"},
		"roca": {"titulo": "Pintar Roca", "icono": "terreno_roca"},
		"agua": {"titulo": "Lago / Embalse", "icono": "terreno_agua"},
		"lago": {"titulo": "Lago / Embalse", "icono": "terreno_agua"},
		"rio": {"titulo": "Río / Quebrada", "icono": "terreno_rio"},
		"cuenca": {"titulo": "Cuenca", "icono": "terreno_cuenca"},
		"calle_1": {"titulo": "Calle 1 Carril", "icono": "via_calle_1"},
		"calle_2": {"titulo": "Calle 2 Carriles", "icono": "via_calle_2"},
		"calle_3": {"titulo": "Calle 3 Carriles", "icono": "via_calle_3"},
		"nacional": {"titulo": "Carretera Nacional", "icono": "via_nacional"},
		"avenida_4": {"titulo": "Avenida 4 Carriles", "icono": "via_avenida_4"},
		"autopista_6": {"titulo": "Autopista 6 Carriles", "icono": "via_autopista_6"},
		"doble_8": {"titulo": "Doble Calzada 8 Carriles", "icono": "via_doble_8"},
		"adoquin": {"titulo": "Vía Adoquinada", "icono": "via_adoquin"},
		"recebo": {"titulo": "Vía en Recebo", "icono": "via_recebo"},
		"trocha": {"titulo": "Trocha Rural", "icono": "via_trocha"},
		"ciclovia": {"titulo": "Ciclovía", "icono": "via_ciclovia"},
		"rotonda": {"titulo": "Rotonda Clásica", "icono": "via_rotonda"},
		"cruce_t": {"titulo": "Cruce en T", "icono": "via_cruce_t"},
		"cruce_4": {"titulo": "Cruce en Cruz", "icono": "via_cruce_4"},
		"dividir": {"titulo": "Dividir Vía", "icono": "via_dividir"},
		"conectar": {"titulo": "Conectar Vías", "icono": "via_conectar"},
		"conectores_cruce": {"titulo": "Conectores de Carril", "icono": "via_carriles"},
		"prioridad_cruce": {"titulo": "Prioridad de Paso", "icono": "via_prioridad"},
		"nivelar": {"titulo": "Nivelar Terreno", "icono": "act_nivelar"},
		"equipamiento_vias": {"titulo": "Equipamiento de Vía", "icono": "via_equipamiento"},
		"aceras": {"titulo": "Aceras Interactivas", "icono": "via_aceras"},
		"reductor_velocidad": {"titulo": "Policía Acostado", "icono": "via_equipamiento"},
		"muro_colocar": {"titulo": "Trazar Muro", "icono": "act_colocar"},
		"muro_finalizar": {"titulo": "Finalizar Muro", "icono": "act_aplicar"},
		"muro_deshacer": {"titulo": "Deshacer Punto", "icono": "act_deshacer"},
		"muro_borrar": {"titulo": "Borrar Muro", "icono": "act_demoler"},
		"res": {"titulo": "Zona Residencial", "icono": "cat_ciudad"},
		"com": {"titulo": "Zona Comercial", "icono": "cat_ciudad"},
		"inst": {"titulo": "Zona Institucional", "icono": "cat_ciudad"},
		"arbol_sabanero": {"titulo": "Árbol Sabanero", "icono": "cat_vegetacion"},
		"parqueo_crear": {"titulo": "Crear Parqueo", "icono": "act_colocar"},
		"parqueo_editar": {"titulo": "Editar Esquinas", "icono": "act_puntos"},
		"parqueo_nivelar": {"titulo": "Nivelar Parqueo", "icono": "act_nivelar"},
		"parqueo_borrar": {"titulo": "Borrar Parqueo", "icono": "act_demoler"},
		"concreto_crear": {"titulo": "Crear Concreto", "icono": "act_colocar"},
		"concreto_editar": {"titulo": "Editar Puntos", "icono": "act_puntos"},
		"concreto_nivelar": {"titulo": "Nivelar Concreto", "icono": "act_nivelar"},
		"concreto_borrar": {"titulo": "Borrar Concreto", "icono": "act_demoler"},
		"gasolinera_crear": {"titulo": "Crear Gasolinera", "icono": "cat_gasolinera"},
		"gasolinera_editar": {"titulo": "Editar Puntos", "icono": "act_puntos"},
		"gasolinera_nivelar": {"titulo": "Nivelar Gasolinera", "icono": "act_nivelar"},
		"gasolinera_borrar": {"titulo": "Borrar Gasolinera", "icono": "act_demoler"},
		"vehiculo": {"titulo": "Spawn Vehículo", "icono": "cat_spawn"},
		"jugador": {"titulo": "Spawn Jugador", "icono": "cat_spawn"}
	}
	if dict_nombres.has(subherramienta):
		return dict_nombres[subherramienta]
	if categoria == "trafico":
		return {"titulo": "Tráfico (" + subherramienta.capitalize() + ")", "icono": "cat_trafico"}
	return {"titulo": subherramienta.capitalize() + " (" + categoria.capitalize() + ")", "icono": "cat_" + categoria}

func actualizar_estado_colab_ui(activo: bool, codigo: String, num_editores: int) -> void:
	_colab_activo = activo
	_colab_codigo = codigo
	_colab_num_editores = num_editores
	if not has_meta("_btn_colab_hud"):
		return
	var btn = get_meta("_btn_colab_hud")
	if not (btn is Button) or not is_instance_valid(btn):
		return
	var lbl_sub = btn.get_meta("_lbl_sub", null) if btn.has_meta("_lbl_sub") else null
	if activo:
		var txt_act := "● Sala %s · %d editores en vivo" % [codigo, num_editores]
		if lbl_sub is Label and is_instance_valid(lbl_sub):
			(lbl_sub as Label).text = txt_act
			(lbl_sub as Label).add_theme_color_override("font_color", COLOR_VERDE_ACTIVO.lightened(0.20))
		else:
			btn.text = "● %s (%d)" % [codigo, num_editores]
		btn.tooltip_text = txt_act
		_estilar_boton(btn, Color(0.10, 0.24, 0.16, 0.95), COLOR_VERDE_ACTIVO, 14.0, 2)
	else:
		var txt_off := "Crea o únete a un mapa en equipo"
		if lbl_sub is Label and is_instance_valid(lbl_sub):
			(lbl_sub as Label).text = txt_off
			(lbl_sub as Label).add_theme_color_override("font_color", Color(0.66, 0.70, 0.76, 0.92))
		else:
			btn.text = "Colaboración"
		btn.tooltip_text = txt_off
		_estilar_boton(btn, Color(0.09, 0.10, 0.12, 0.92), Color(COLOR_VERDE_ACTIVO.r, COLOR_VERDE_ACTIVO.g, COLOR_VERDE_ACTIVO.b, 0.34), 14.0, 1)

func actualizar_estado_guardado(sin_guardar: bool) -> void:
	if not has_meta("_btn_guardar_hud"):
		return
	var btn = get_meta("_btn_guardar_hud")
	if not (btn is Button) or not is_instance_valid(btn):
		return
	btn.text = " Guardar •" if sin_guardar else " Guardar"
	btn.tooltip_text = "Hay cambios sin guardar" if sin_guardar else "Mapa guardado"

func _construir_modal_mapa_lotes() -> void:
	if is_instance_valid(_panel_mapa_lotes):
		return
	var fondo := ColorRect.new()
	fondo.name = "ModalMapaLotes"
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.02, 0.03, 0.04, 0.82)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	fondo.visible = false
	_contenedor_raiz.add_child(fondo)
	_panel_mapa_lotes = fondo

	var card := PanelContainer.new()
	card.name = "TarjetaMapaLotes"
	card.anchor_left = 0.02
	card.anchor_right = 0.98
	card.anchor_top = 0.03
	card.anchor_bottom = 0.97
	card.offset_left = 0.0
	card.offset_right = 0.0
	card.offset_top = 0.0
	card.offset_bottom = 0.0
	var vp := get_viewport().get_visible_rect().size
	card.custom_minimum_size = Vector2(minf(1100.0, vp.x * 0.94), minf(680.0, vp.y * 0.90))
	_estilar_panel_glass(card, Color(0.06, 0.07, 0.08, 0.95), Color(0.78, 0.81, 0.85, 0.28), 20.0, 18.0)
	fondo.add_child(card)
	fondo.set_meta("card", card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	# Encabezado Cockpit
	var hbox_top := HBoxContainer.new()
	hbox_top.add_theme_constant_override("separation", 14)
	vbox.add_child(hbox_top)

	var badge_gps := PanelContainer.new()
	_estilar_panel_glass(badge_gps, Color(0.18, 0.14, 0.06, 0.95), COLOR_AMARILLO_SEL, 10.0, 6.0)
	var lbl_badge_gps := Label.new()
	lbl_badge_gps.text = " ● MAPA "
	lbl_badge_gps.add_theme_font_size_override("font_size", 22)
	lbl_badge_gps.add_theme_color_override("font_color", COLOR_AMARILLO_SEL)
	if _fuente_moderniz:
		lbl_badge_gps.add_theme_font_override("font", _fuente_moderniz)
	badge_gps.add_child(lbl_badge_gps)
	hbox_top.add_child(badge_gps)

	var lbl_tit := Label.new()
	lbl_tit.text = "RED VIAL Y LOTES"
	lbl_tit.add_theme_font_size_override("font_size", 42)
	lbl_tit.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	if _fuente_moderniz:
		lbl_tit.add_theme_font_override("font", _fuente_moderniz)
	hbox_top.add_child(lbl_tit)

	_lbl_conteo_lotes = Label.new()
	_lbl_conteo_lotes.text = "Lotes: 1  •  Vías: 0"
	_lbl_conteo_lotes.add_theme_font_size_override("font_size", 28)
	_lbl_conteo_lotes.add_theme_color_override("font_color", COLOR_TEXTO_PRI)
	_lbl_conteo_lotes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_conteo_lotes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _fuente_ui:
		_lbl_conteo_lotes.add_theme_font_override("font", _fuente_ui)
	hbox_top.add_child(_lbl_conteo_lotes)

	var btn_centrar := Button.new()
	btn_centrar.text = "Centrar"
	btn_centrar.custom_minimum_size = Vector2(148, 60)
	btn_centrar.add_theme_font_size_override("font_size", 26)
	_estilar_boton(btn_centrar, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	if _fuente_ui:
		btn_centrar.add_theme_font_override("font", _fuente_ui)
	hbox_top.add_child(btn_centrar)

	var btn_zoom_in := Button.new()
	btn_zoom_in.text = "+"
	btn_zoom_in.custom_minimum_size = Vector2(60, 60)
	btn_zoom_in.add_theme_font_size_override("font_size", 32)
	_estilar_boton(btn_zoom_in, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	hbox_top.add_child(btn_zoom_in)

	var btn_zoom_out := Button.new()
	btn_zoom_out.text = "-"
	btn_zoom_out.custom_minimum_size = Vector2(60, 60)
	btn_zoom_out.add_theme_font_size_override("font_size", 32)
	_estilar_boton(btn_zoom_out, COLOR_PANEL_SEC, COLOR_BORDE, 12.0)
	hbox_top.add_child(btn_zoom_out)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "✕ Cerrar"
	btn_cerrar.custom_minimum_size = Vector2(168, 60)
	btn_cerrar.add_theme_font_size_override("font_size", 28)
	_estilar_boton(btn_cerrar, COLOR_CRIMSON_SALIR, Color(1, 1, 1, 0.35), 12.0)
	btn_cerrar.add_theme_color_override("font_color", Color.WHITE)
	if _fuente_ui:
		btn_cerrar.add_theme_font_override("font", _fuente_ui)
	btn_cerrar.pressed.connect(ocultar_modal_mapa_lotes)
	hbox_top.add_child(btn_cerrar)

	# Lienzo 2D interactivo
	var marco := PanelContainer.new()
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.clip_contents = true
	_estilar_panel_glass(marco, Color(0.035, 0.045, 0.055, 0.98), Color(0.78, 0.81, 0.85, 0.22), 14.0, 2.0)
	vbox.add_child(marco)

	_canvas_mapa_lotes = MapaLotesCanvas.new()
	_canvas_mapa_lotes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_mapa_lotes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas_mapa_lotes.fuente_ui = _fuente_ui if _fuente_ui else _fuente_moderniz
	_canvas_mapa_lotes.lote_pulsado.connect(func(coord: Vector2i):
		agregar_lote_coord_solicitado.emit(coord)
	)
	marco.add_child(_canvas_mapa_lotes)

	btn_centrar.pressed.connect(func():
		if is_instance_valid(_canvas_mapa_lotes):
			_canvas_mapa_lotes.centrar_vista()
	)
	btn_zoom_in.pressed.connect(func():
		if is_instance_valid(_canvas_mapa_lotes):
			_canvas_mapa_lotes.cambiar_zoom(1.25)
	)
	btn_zoom_out.pressed.connect(func():
		if is_instance_valid(_canvas_mapa_lotes):
			_canvas_mapa_lotes.cambiar_zoom(0.8)
	)

	# Barra inferior de leyenda táctica
	var hbox_ley := HBoxContainer.new()
	hbox_ley.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_ley.add_theme_constant_override("separation", 24)
	vbox.add_child(hbox_ley)

	for item_ley in [
		{"txt": "■ Lote Activo", "col": Color(0.38, 0.84, 0.62)},
		{"txt": "＋ Tocar casilla para expandir", "col": COLOR_AMARILLO_SEL},
		{"txt": "━ Red Vial", "col": Color(0.96, 0.78, 0.36)},
	]:
		var lbl_l := Label.new()
		lbl_l.text = item_ley["txt"]
		lbl_l.add_theme_font_size_override("font_size", 25)
		lbl_l.add_theme_color_override("font_color", item_ley["col"])
		if _fuente_ui:
			lbl_l.add_theme_font_override("font", _fuente_ui)
		hbox_ley.add_child(lbl_l)

func mostrar_modal_mapa_lotes(datos_lotes: Dictionary, tramos_vias: Array[Dictionary], reiniciar_vista: bool = true) -> void:
	_construir_modal_mapa_lotes()
	if not is_instance_valid(_panel_mapa_lotes):
		return
	var ocupados: Array = datos_lotes.get("ocupados", [])
	if is_instance_valid(_lbl_conteo_lotes):
		_lbl_conteo_lotes.text = "Lotes activos: %d  •  Carreteras: %d" % [ocupados.size(), tramos_vias.size()]
	if is_instance_valid(_canvas_mapa_lotes):
		_canvas_mapa_lotes.actualizar_datos(datos_lotes, tramos_vias, reiniciar_vista)
	if not _panel_mapa_lotes.visible:
		_panel_mapa_lotes.visible = true
		var card := _panel_mapa_lotes.get_meta("card") as Control
		if is_instance_valid(card):
			card.pivot_offset = card.size * 0.5
			card.scale = Vector2(0.92, 0.92)
			card.modulate.a = 0.0
			var tw := card.create_tween().set_parallel(true)
			tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func ocultar_modal_mapa_lotes() -> void:
	if is_instance_valid(_panel_mapa_lotes):
		_panel_mapa_lotes.visible = false

func _abrir_modal_generador_ia() -> void:
	if is_instance_valid(_modal_ia_layer):
		_modal_ia_layer.queue_free()
	_modal_ia_layer = CanvasLayer.new()
	_modal_ia_layer.name = "ModalGeneradorIALayer"
	_modal_ia_layer.layer = 140
	add_child(_modal_ia_layer)

	var ruta_sfx_ia := "res://recursos/efectos/funcion_experimental.wav"
	if ResourceLoader.exists(ruta_sfx_ia):
		var sfx_ia := AudioStreamPlayer.new()
		sfx_ia.stream = load(ruta_sfx_ia)
		sfx_ia.bus = "Master"
		_modal_ia_layer.add_child(sfx_ia)
		sfx_ia.play()

	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.03, 0.04, 0.78)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if is_instance_valid(_modal_ia_layer):
				_modal_ia_layer.queue_free()
				_modal_ia_layer = null
	)
	_modal_ia_layer.add_child(fondo)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_ia_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1400, 800)
	_estilar_panel_glass(panel, Color(0.06, 0.07, 0.08, 0.96), Color(0.78, 0.81, 0.85, 0.24), 16.0, 14.0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vb.add_child(header)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	header.add_child(title_vb)

	var lbl_t := Label.new()
	lbl_t.text = "GENERADOR DE MAPAS CON IA (.NTDSL)"
	lbl_t.add_theme_font_size_override("font_size", 30)
	if _fuente_moderniz:
		lbl_t.add_theme_font_override("font", _fuente_moderniz)
	lbl_t.add_theme_color_override("font_color", Color(0.96, 0.97, 0.98))
	title_vb.add_child(lbl_t)

	var lbl_sub := Label.new()
	lbl_sub.text = "Pega código en español generado por cualquier IA con documentacion/SKILL_MAPAS_NT.md. Se valida en vivo mientras escribes."
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_size_override("font_size", 16)
	lbl_sub.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.92))
	title_vb.add_child(lbl_sub)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(140, 50)
	if _fuente_moderniz:
		btn_cerrar.add_theme_font_override("font", _fuente_moderniz)
	btn_cerrar.add_theme_font_size_override("font_size", 20)
	_estilar_boton(btn_cerrar, Color(0.78, 0.28, 0.26, 0.92), Color(1.0, 0.60, 0.58, 0.95), 10.0)
	btn_cerrar.pressed.connect(func() -> void:
		if is_instance_valid(_modal_ia_layer):
			_modal_ia_layer.queue_free()
			_modal_ia_layer = null
	)
	header.add_child(btn_cerrar)

	# Cuerpo: editor de código a la izquierda + panel de diagnóstico a la derecha.
	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 16)
	vb.add_child(cuerpo)

	var editor_vb := VBoxContainer.new()
	editor_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor_vb.add_theme_constant_override("separation", 6)
	cuerpo.add_child(editor_vb)

	var lbl_editor := Label.new()
	lbl_editor.text = "CÓDIGO .NTDSL"
	lbl_editor.add_theme_font_size_override("font_size", 15)
	lbl_editor.add_theme_color_override("font_color", Color(0.62, 0.67, 0.72))
	editor_vb.add_child(lbl_editor)

	var txt_codigo := TextEdit.new()
	txt_codigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_codigo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	txt_codigo.custom_minimum_size = Vector2(0, 380)
	txt_codigo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	txt_codigo.placeholder_text = "# Ejemplo:\nmapa \"Mi Pueblo\"\nhora 16.5\nspawn 0 1 -60 0\nvia avenida_4 0 0 -100 0 0 100 asfalto verde\nfila \"casa_suburbana\" -22 -60 -22 60 5 0 90"
	txt_codigo.add_theme_font_size_override("font_size", 20)
	var sb_txt := StyleBoxFlat.new()
	sb_txt.bg_color = Color(0.04, 0.05, 0.07, 0.95)
	sb_txt.set_border_width_all(1)
	sb_txt.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb_txt.set_corner_radius_all(10)
	sb_txt.content_margin_left = 16
	sb_txt.content_margin_right = 16
	sb_txt.content_margin_top = 12
	sb_txt.content_margin_bottom = 12
	txt_codigo.add_theme_stylebox_override("normal", sb_txt)
	txt_codigo.add_theme_stylebox_override("focus", sb_txt)
	editor_vb.add_child(txt_codigo)

	var diag_panel := PanelContainer.new()
	diag_panel.custom_minimum_size = Vector2(430, 0)
	diag_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estilar_panel_glass(diag_panel, Color(0.09, 0.10, 0.12, 0.90), Color(0.78, 0.81, 0.85, 0.18), 12.0, 14.0)
	cuerpo.add_child(diag_panel)

	var diag_vb := VBoxContainer.new()
	diag_vb.add_theme_constant_override("separation", 8)
	diag_panel.add_child(diag_vb)

	var lbl_diag_tit := Label.new()
	lbl_diag_tit.text = "DIAGNÓSTICO"
	lbl_diag_tit.add_theme_font_size_override("font_size", 16)
	if _fuente_moderniz:
		lbl_diag_tit.add_theme_font_override("font", _fuente_moderniz)
	lbl_diag_tit.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
	diag_vb.add_child(lbl_diag_tit)

	var lbl_estado := Label.new()
	lbl_estado.text = "Esperando código..."
	lbl_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_estado.add_theme_font_size_override("font_size", 19)
	lbl_estado.add_theme_color_override("font_color", Color(0.80, 0.84, 0.88))
	diag_vb.add_child(lbl_estado)

	var lbl_resumen := Label.new()
	lbl_resumen.text = ""
	lbl_resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_resumen.add_theme_font_size_override("font_size", 15)
	lbl_resumen.add_theme_color_override("font_color", Color(0.68, 0.73, 0.78))
	diag_vb.add_child(lbl_resumen)

	var sep_diag := ColorRect.new()
	sep_diag.custom_minimum_size = Vector2(0, 1)
	sep_diag.color = Color(0.78, 0.81, 0.85, 0.16)
	diag_vb.add_child(sep_diag)

	var diagnostico := RichTextLabel.new()
	diagnostico.bbcode_enabled = true
	diagnostico.scroll_active = true
	diagnostico.selection_enabled = true
	diagnostico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diagnostico.custom_minimum_size = Vector2(0, 140)
	diagnostico.add_theme_font_size_override("normal_font_size", 15)
	diagnostico.add_theme_font_size_override("bold_font_size", 15)
	diagnostico.add_theme_color_override("default_color", Color(0.86, 0.89, 0.92))
	diag_vb.add_child(diagnostico)

	var lbl_diag_hint := Label.new()
	lbl_diag_hint.text = "Haz clic en un error o aviso para saltar a su línea."
	lbl_diag_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_diag_hint.add_theme_font_size_override("font_size", 13)
	lbl_diag_hint.add_theme_color_override("font_color", Color(0.55, 0.60, 0.65))
	diag_vb.add_child(lbl_diag_hint)

	# Barra de progreso.
	var prog_vb := VBoxContainer.new()
	prog_vb.add_theme_constant_override("separation", 4)
	vb.add_child(prog_vb)

	var lbl_prog := Label.new()
	lbl_prog.text = "Listo. Elige un ejemplo o pega tu código."
	lbl_prog.add_theme_font_size_override("font_size", 17)
	lbl_prog.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92))
	prog_vb.add_child(lbl_prog)

	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(0, 20)
	barra.min_value = 0.0
	barra.max_value = 100.0
	barra.value = 0.0
	var sb_bar_bg := StyleBoxFlat.new()
	sb_bar_bg.bg_color = Color(0.04, 0.05, 0.07, 0.95)
	sb_bar_bg.set_border_width_all(1)
	sb_bar_bg.border_color = Color(0.78, 0.81, 0.85, 0.20)
	sb_bar_bg.set_corner_radius_all(8)
	var sb_bar_fill := StyleBoxFlat.new()
	sb_bar_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_bar_fill.set_corner_radius_all(8)
	barra.add_theme_stylebox_override("background", sb_bar_bg)
	barra.add_theme_stylebox_override("fill", sb_bar_fill)
	prog_vb.add_child(barra)

	# Botones de acción.
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	var btn_copiar_skill := Button.new()
	btn_copiar_skill.text = "COPIAR SKILL"
	btn_copiar_skill.custom_minimum_size = Vector2(200, 56)
	if _fuente_moderniz:
		btn_copiar_skill.add_theme_font_override("font", _fuente_moderniz)
	btn_copiar_skill.add_theme_font_size_override("font_size", 19)
	_estilar_boton(btn_copiar_skill, Color(0.11, 0.14, 0.18, 0.94), Color(0.88, 0.68, 0.28, 0.72), 10.0)
	btn_copiar_skill.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
	btns.add_child(btn_copiar_skill)

	var opt_ejemplos := OptionButton.new()
	opt_ejemplos.custom_minimum_size = Vector2(250, 56)
	opt_ejemplos.add_theme_font_size_override("font_size", 18)
	if _fuente_moderniz:
		opt_ejemplos.add_theme_font_override("font", _fuente_moderniz)
	_estilar_boton(opt_ejemplos, Color(0.09, 0.10, 0.12, 0.90), Color(0.78, 0.81, 0.85, 0.30), 10.0)
	opt_ejemplos.add_theme_color_override("font_color", Color(0.90, 0.93, 0.96))
	opt_ejemplos.add_item("EJEMPLOS ▾")
	opt_ejemplos.set_item_disabled(0, true)
	var ejemplos: Array[Dictionary] = []
	var titulos_ejemplos := {
		"pueblo_pequeno": "Pueblo pequeño",
		"ciudad_cuadricula": "Ciudad cuadrícula",
		"corredor_industrial": "Corredor industrial",
		"zona_logistica": "Zona logística"
	}
	var dir_ej := DirAccess.open("res://documentacion/ejemplos")
	if dir_ej:
		var archivos_ej: Array[String] = []
		for fn in dir_ej.get_files():
			if fn.to_lower().ends_with(".ntdsl"):
				archivos_ej.append(fn)
		archivos_ej.sort()
		for fn in archivos_ej:
			var base_ej := fn.get_basename()
			ejemplos.append({
				"nombre": str(titulos_ejemplos.get(base_ej, base_ej.capitalize())),
				"ruta": "res://documentacion/ejemplos/" + fn
			})
	if ejemplos.is_empty() and FileAccess.file_exists("res://documentacion/ejemplo_pueblo.ntdsl"):
		ejemplos.append({"nombre": "Pueblo (clásico)", "ruta": "res://documentacion/ejemplo_pueblo.ntdsl"})
	for ej in ejemplos:
		opt_ejemplos.add_item(str(ej["nombre"]))
	btns.add_child(opt_ejemplos)

	var btn_limpiar := Button.new()
	btn_limpiar.text = "LIMPIAR"
	btn_limpiar.custom_minimum_size = Vector2(140, 56)
	if _fuente_moderniz:
		btn_limpiar.add_theme_font_override("font", _fuente_moderniz)
	btn_limpiar.add_theme_font_size_override("font_size", 19)
	_estilar_boton(btn_limpiar, Color(0.09, 0.10, 0.12, 0.90), Color(0.78, 0.81, 0.85, 0.30), 10.0)
	btns.add_child(btn_limpiar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(spacer)

	var btn_generar := Button.new()
	btn_generar.text = "GENERAR MAPA"
	btn_generar.custom_minimum_size = Vector2(250, 56)
	btn_generar.disabled = true
	if _fuente_moderniz:
		btn_generar.add_theme_font_override("font", _fuente_moderniz)
	btn_generar.add_theme_font_size_override("font_size", 23)
	_estilar_boton(btn_generar, Color(0.88, 0.68, 0.28, 0.95), Color(1.0, 0.86, 0.54, 1.0), 12.0)
	btn_generar.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03))
	btns.add_child(btn_generar)

	# ------------------------------------------------------------------
	# Validación en vivo
	# ------------------------------------------------------------------
	var compilador_es := preload("res://mundo/editor_mapas/CompiladorMapaES.gd")
	var estado := {"ok": false, "errores": 0, "avisos": 0}

	var escapar_bb := func(s: String) -> String:
		return s.replace("[", "[lb]")

	var extraer_linea := func(msg: String) -> int:
		var pos := msg.find("Línea ")
		if pos < 0:
			return -1
		var resto := msg.substr(pos + 6)
		var fin := resto.find(":")
		if fin >= 0:
			resto = resto.substr(0, fin)
		return resto.strip_edges().to_int()

	var validar_ahora := func() -> void:
		var codigo := txt_codigo.text
		if codigo.strip_edges().is_empty():
			estado["ok"] = false
			estado["errores"] = 0
			estado["avisos"] = 0
			lbl_estado.text = "Esperando código..."
			lbl_estado.add_theme_color_override("font_color", Color(0.80, 0.84, 0.88))
			lbl_resumen.text = "Elige un ejemplo de la lista o pega el código generado por tu IA."
			diagnostico.text = "[color=#9aa3ad]Aún no hay código que analizar.[/color]"
			btn_generar.disabled = true
			return
		var res_prev: Dictionary = compilador_es.validar_codigo(codigo)
		var errores_prev: Array = res_prev.get("errores", [])
		var avisos_prev: Array = res_prev.get("avisos", [])
		var r_prev: Dictionary = res_prev.get("resumen", {})
		estado["ok"] = errores_prev.is_empty()
		estado["errores"] = errores_prev.size()
		estado["avisos"] = avisos_prev.size()
		btn_generar.disabled = not errores_prev.is_empty()
		lbl_resumen.text = "Líneas: %d   Vías: %d   Objetos: %d\nLotes: %d   Muros: %d   Gasolineras: %d\nParqueos: %d   Concreto: %d   Agua: %d" % [
			int(r_prev.get("lineas", 0)), int(r_prev.get("vias", 0)), int(r_prev.get("objetos", 0)),
			int(r_prev.get("lotes", 0)), int(r_prev.get("muros", 0)), int(r_prev.get("gasolineras", 0)),
			int(r_prev.get("parqueos", 0)), int(r_prev.get("concreto", 0)), int(r_prev.get("agua", 0))
		]
		var texto_diag := ""
		for msg in errores_prev:
			var mtxt := str(msg)
			var lnum: int = int(extraer_linea.call(mtxt))
			var etiqueta := "[color=#ff8a80]✗ %s[/color]" % str(escapar_bb.call(mtxt))
			if lnum > 0:
				texto_diag += "[url=%d]%s[/url]\n" % [lnum, etiqueta]
			else:
				texto_diag += etiqueta + "\n"
		for msg in avisos_prev:
			var mtxt := str(msg)
			var lnum: int = int(extraer_linea.call(mtxt))
			var etiqueta := "[color=#ffd166]⚠ %s[/color]" % str(escapar_bb.call(mtxt))
			if lnum > 0:
				texto_diag += "[url=%d]%s[/url]\n" % [lnum, etiqueta]
			else:
				texto_diag += etiqueta + "\n"
		if errores_prev.is_empty() and avisos_prev.is_empty():
			lbl_estado.text = "✓ Código válido — listo para generar"
			lbl_estado.add_theme_color_override("font_color", Color(0.52, 0.88, 0.58))
			diagnostico.text = "[color=#86efac]Sin errores ni avisos. Pulsa GENERAR MAPA para construirlo.[/color]"
		elif errores_prev.is_empty():
			lbl_estado.text = "✓ Válido con %d aviso(s)" % avisos_prev.size()
			lbl_estado.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
			diagnostico.text = texto_diag
		else:
			lbl_estado.text = "✗ %d error(es) — corrige para generar" % errores_prev.size()
			lbl_estado.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44))
			diagnostico.text = texto_diag

	var diag_timer := Timer.new()
	diag_timer.one_shot = true
	diag_timer.wait_time = 0.45
	panel.add_child(diag_timer)
	diag_timer.timeout.connect(func() -> void:
		validar_ahora.call()
	)

	diagnostico.meta_clicked.connect(func(meta: Variant) -> void:
		var linea := str(meta).to_int()
		if linea <= 0:
			return
		var idx := clampi(linea - 1, 0, maxi(0, txt_codigo.get_line_count() - 1))
		txt_codigo.set_caret_line(idx)
		txt_codigo.set_caret_column(0)
		txt_codigo.center_viewport_to_caret()
		txt_codigo.grab_focus()
	)

	txt_codigo.text_changed.connect(func() -> void:
		diag_timer.start()
	)

	btn_copiar_skill.pressed.connect(func() -> void:
		var ruta_skill := "res://documentacion/SKILL_MAPAS_NT.md"
		if FileAccess.file_exists(ruta_skill):
			var f := FileAccess.open(ruta_skill, FileAccess.READ)
			if f:
				var contenido := f.get_as_text()
				f.close()
				DisplayServer.clipboard_set(contenido)
				lbl_prog.text = "Skill copiada al portapapeles. Pégala en tu IA favorita."
				return
		lbl_prog.text = "No se encontró SKILL_MAPAS_NT.md."
	)

	opt_ejemplos.item_selected.connect(func(idx: int) -> void:
		if idx <= 0 or idx > ejemplos.size():
			return
		var ruta_ej := str(ejemplos[idx - 1]["ruta"])
		if not FileAccess.file_exists(ruta_ej):
			lbl_prog.text = "No se encontró el ejemplo: " + ruta_ej
			return
		var f := FileAccess.open(ruta_ej, FileAccess.READ)
		if not f:
			lbl_prog.text = "No se pudo abrir: " + ruta_ej
			return
		txt_codigo.text = f.get_as_text()
		f.close()
		txt_codigo.set_caret_line(0)
		txt_codigo.scroll_vertical = 0
		barra.value = 0.0
		lbl_prog.text = "Ejemplo cargado: %s. Revisa el diagnóstico y pulsa GENERAR MAPA." % str(ejemplos[idx - 1]["nombre"])
		diag_timer.stop()
		validar_ahora.call()
	)

	btn_limpiar.pressed.connect(func() -> void:
		txt_codigo.text = ""
		opt_ejemplos.select(0)
		barra.value = 0.0
		lbl_prog.text = "Editor limpio. Pega código .ntdsl o elige un ejemplo."
		diag_timer.stop()
		validar_ahora.call()
	)

	btn_generar.pressed.connect(func() -> void:
		var codigo := txt_codigo.text.strip_edges()
		if codigo.is_empty():
			lbl_prog.text = "Pega código .ntdsl o elige un ejemplo."
			return
		var res_actual: Dictionary = compilador_es.validar_codigo(codigo)
		if not (res_actual.get("errores", []) as Array).is_empty():
			validar_ahora.call()
			lbl_prog.text = "Corrige los errores marcados antes de generar."
			return
		btn_generar.disabled = true
		opt_ejemplos.disabled = true
		btn_limpiar.disabled = true
		btn_copiar_skill.disabled = true
		barra.value = 2.0
		lbl_prog.text = "Compilando código .ntdsl..."
		var on_progreso := func(pct: float, msg: String) -> void:
			if is_instance_valid(barra):
				barra.value = pct
			if is_instance_valid(lbl_prog):
				lbl_prog.text = msg
		var on_fin := func(ok: bool, msg: String) -> void:
			if is_instance_valid(btn_generar):
				btn_generar.disabled = not bool(estado["ok"])
			if is_instance_valid(opt_ejemplos):
				opt_ejemplos.disabled = false
			if is_instance_valid(btn_limpiar):
				btn_limpiar.disabled = false
			if is_instance_valid(btn_copiar_skill):
				btn_copiar_skill.disabled = false
			if is_instance_valid(barra):
				barra.value = 100.0 if ok else 0.0
			if is_instance_valid(lbl_prog):
				lbl_prog.text = msg
		generar_mapa_ia_solicitado.emit(codigo, on_progreso, on_fin)
	)

	validar_ahora.call()

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(700, 400)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Notificación grande de función experimental al abrir la ventana de IA.
	var aviso_bg := ColorRect.new()
	aviso_bg.name = "OverlayAvisoExperimental"
	aviso_bg.color = Color(0.02, 0.03, 0.04, 0.88)
	aviso_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_ia_layer.add_child(aviso_bg)

	var aviso_center := CenterContainer.new()
	aviso_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aviso_bg.add_child(aviso_center)

	var aviso_panel := PanelContainer.new()
	aviso_panel.custom_minimum_size = Vector2(920, 400)
	aviso_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_estilar_panel_glass(aviso_panel, Color(0.06, 0.07, 0.08, 0.97), Color(0.88, 0.68, 0.28, 0.92), 18.0, 16.0)
	aviso_center.add_child(aviso_panel)

	var ruta_bg_aviso := "res://recursos/ui/aviso_ia_bg.png"
	var tex_bg_aviso: Texture2D = null
	if ResourceLoader.exists(ruta_bg_aviso):
		tex_bg_aviso = load(ruta_bg_aviso) as Texture2D
	else:
		var abs_bg := ProjectSettings.globalize_path(ruta_bg_aviso)
		if FileAccess.file_exists(abs_bg):
			var img_bg := Image.load_from_file(abs_bg)
			if img_bg and not img_bg.is_empty():
				tex_bg_aviso = ImageTexture.create_from_image(img_bg)
	if tex_bg_aviso:
		var tr_bg := TextureRect.new()
		tr_bg.texture = tex_bg_aviso
		tr_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		aviso_panel.add_child(tr_bg)

	var aviso_margin := MarginContainer.new()
	aviso_margin.add_theme_constant_override("margin_left", 44)
	aviso_margin.add_theme_constant_override("margin_right", 44)
	aviso_margin.add_theme_constant_override("margin_top", 38)
	aviso_margin.add_theme_constant_override("margin_bottom", 38)
	aviso_panel.add_child(aviso_margin)

	var aviso_vb := VBoxContainer.new()
	aviso_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	aviso_vb.add_theme_constant_override("separation", 26)
	aviso_margin.add_child(aviso_vb)

	var lbl_badge_exp := Label.new()
	lbl_badge_exp.text = "⚠  AVISO IMPORTANTE  ·  IA"
	lbl_badge_exp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_badge_exp.add_theme_font_size_override("font_size", 22)
	if _fuente_moderniz:
		lbl_badge_exp.add_theme_font_override("font", _fuente_moderniz)
	lbl_badge_exp.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
	aviso_vb.add_child(lbl_badge_exp)

	var lbl_msg_exp := Label.new()
	lbl_msg_exp.text = "¡Esta función es experimental,\ny está en constante desarrollo!"
	lbl_msg_exp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg_exp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg_exp.add_theme_font_size_override("font_size", 36)
	if _fuente_moderniz:
		lbl_msg_exp.add_theme_font_override("font", _fuente_moderniz)
	lbl_msg_exp.add_theme_color_override("font_color", Color(0.97, 0.98, 0.99, 1.0))
	aviso_vb.add_child(lbl_msg_exp)

	var btn_row_exp := CenterContainer.new()
	aviso_vb.add_child(btn_row_exp)

	var btn_aceptar_exp := Button.new()
	btn_aceptar_exp.text = "ACEPTAR"
	btn_aceptar_exp.custom_minimum_size = Vector2(280, 74)
	if _fuente_moderniz:
		btn_aceptar_exp.add_theme_font_override("font", _fuente_moderniz)
	btn_aceptar_exp.add_theme_font_size_override("font_size", 26)
	_estilar_boton(btn_aceptar_exp, Color(0.88, 0.68, 0.28, 0.96), Color(1.0, 0.88, 0.56, 1.0), 12.0)
	btn_aceptar_exp.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03))
	btn_aceptar_exp.pressed.connect(func() -> void:
		if is_instance_valid(aviso_bg):
			var tw_out := create_tween().set_parallel(true)
			tw_out.tween_property(aviso_bg, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tw_out.tween_callback(aviso_bg.queue_free).set_delay(0.18)
	)
	btn_row_exp.add_child(btn_aceptar_exp)

	aviso_panel.modulate.a = 0.0
	aviso_panel.scale = Vector2(0.90, 0.90)
	aviso_panel.pivot_offset = Vector2(460, 200)
	var tw_exp := create_tween().set_parallel(true)
	tw_exp.tween_property(aviso_panel, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_exp.tween_property(aviso_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func mostrar_editor_rotonda_seleccionada(activa: bool, cfg: Dictionary = {}) -> void:
	if not activa or cfg.is_empty():
		if is_instance_valid(_panel_editar_rotonda):
			_panel_editar_rotonda.visible = false
		_rotonda_edit_cfg = {}
		if _panel_propiedades:
			_panel_propiedades.visible = true
		if _btn_flotante_rotonda and _subherramienta_activa == "rotonda":
			_btn_flotante_rotonda.visible = true
		return
	# Ocultar el panel inferior de creación (_panel_propiedades) y el botón flotante para evitar superposiciones
	if _panel_propiedades:
		_panel_propiedades.visible = false
	if _panel_sliders:
		_panel_sliders.visible = false
	if _btn_flotante_rotonda:
		_btn_flotante_rotonda.visible = false
	var estaba_visible := is_instance_valid(_panel_editar_rotonda) and _panel_editar_rotonda.visible
	_rotonda_edit_cfg = cfg.duplicate(true)
	var salidas: Array = _rotonda_edit_cfg.get("salidas", [])
	if salidas.is_empty():
		_rotonda_edit_salida_idx = 0
	else:
		_rotonda_edit_salida_idx = clampi(_rotonda_edit_salida_idx, 0, salidas.size() - 1)
	if not is_instance_valid(_panel_editar_rotonda):
		_panel_editar_rotonda = PanelContainer.new()
		_panel_editar_rotonda.name = "PanelEditarRotonda"
		_panel_editar_rotonda.anchor_left = 0.5
		_panel_editar_rotonda.anchor_right = 0.5
		_panel_editar_rotonda.anchor_top = 1.0
		_panel_editar_rotonda.anchor_bottom = 1.0
		_panel_editar_rotonda.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_panel_editar_rotonda.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panel_editar_rotonda.offset_bottom = -22
		_panel_editar_rotonda.custom_minimum_size = Vector2(1140, 0)
		_estilar_panel_glass(_panel_editar_rotonda, Color(0.06, 0.07, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.25), 14.0, 20.0)
		add_child(_panel_editar_rotonda)
	_reconstruir_editor_rotonda()
	_panel_editar_rotonda.visible = true
	if not estaba_visible:
		_panel_editar_rotonda.pivot_offset = Vector2(_panel_editar_rotonda.size.x * 0.5, _panel_editar_rotonda.size.y)
		_panel_editar_rotonda.modulate.a = 0.0
		_panel_editar_rotonda.scale = Vector2(0.92, 0.92)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_panel_editar_rotonda, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_editar_rotonda, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _reconstruir_editor_rotonda() -> void:
	if not is_instance_valid(_panel_editar_rotonda):
		return
	for h in _panel_editar_rotonda.get_children():
		h.queue_free()

	var salidas: Array = _rotonda_edit_cfg.get("salidas", [])
	var num_sal: int = salidas.size()
	var radio_act: float = float(_rotonda_edit_cfg.get("radio_anillo", 18.0))
	var carr_anillo: int = int(_rotonda_edit_cfg.get("carriles_anillo", 2))
	var estilo_act: String = str(_rotonda_edit_cfg.get("estilo_isla", "cesped"))
	var isletas_act: bool = bool(_rotonda_edit_cfg.get("islas_divisorias", true))
	var cebras_act: bool = bool(_rotonda_edit_cfg.get("pasos_peatonales", true))
	var dem_act: bool = bool(_rotonda_edit_cfg.get("demarcacion", true))
	var aceras_act: bool = bool(_rotonda_edit_cfg.get("aceras", false))
	var delantal_act: bool = bool(_rotonda_edit_cfg.get("delantal_camiones", true))

	var crear_btn := func(txt: String, act: bool, w: float = 110.0, h: float = 62.0, crimson: bool = false, sz: int = 23) -> Button:
		var b := Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(w, h)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", sz)
		if _fuente_moderniz and sz >= 22:
			b.add_theme_font_override("font", _fuente_moderniz)
		elif _fuente_ui:
			b.add_theme_font_override("font", _fuente_ui)
		var bg := Color(0.30, 0.10, 0.10, 0.96) if crimson else (Color(0.24, 0.18, 0.08, 0.96) if act else Color(0.08, 0.09, 0.11, 0.84))
		var bd := COLOR_CRIMSON_SALIR if crimson else (COLOR_AMARILLO_SEL if act else Color(0.78, 0.81, 0.85, 0.22))
		var tc := Color(1.0, 0.72, 0.70, 1.0) if crimson else (COLOR_AMARILLO_SEL if act else COLOR_TEXTO_PRI)
		_estilar_boton(b, bg, bd, 12.0, 2 if (act or crimson) else 1)
		b.add_theme_color_override("font_color", tc)
		return b

	var crear_lbl := func(txt: String, col: Color = COLOR_TEXTO_SEC, sz: int = 16, modern: bool = true) -> Label:
		var l := Label.new()
		l.text = txt
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", sz)
		l.add_theme_color_override("font_color", col)
		if modern and _fuente_moderniz:
			l.add_theme_font_override("font", _fuente_moderniz)
		elif _fuente_ui:
			l.add_theme_font_override("font", _fuente_ui)
		return l

	var crear_tarjeta := func(titulo: String) -> Dictionary:
		var pc := PanelContainer.new()
		_estilar_panel_glass(pc, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.20), 12.0, 14.0)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		pc.add_child(vb)
		var lt: Label = crear_lbl.call(titulo, COLOR_TEXTO_SEC, 16, true)
		lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lt)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 10)
		vb.add_child(hb)
		return {"panel": pc, "hbox": hb}

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_panel_editar_rotonda.add_child(vbox)

	# ── BARRA SUPERIOR: 3 pestañas grandes + Eliminar + Listo
	var barra_tabs := HBoxContainer.new()
	barra_tabs.add_theme_constant_override("separation", 12)
	vbox.add_child(barra_tabs)

	for t_def: Dictionary in [
		{"id": "salidas", "nom": "SALIDAS  ·  %d" % num_sal},
		{"id": "carriles", "nom": "CARRILES  ·  %d" % carr_anillo},
		{"id": "centro", "nom": "CENTRO"}
	]:
		var t_id: String = str(t_def["id"])
		var bt: Button = crear_btn.call(str(t_def["nom"]), _rotonda_edit_tab == t_id, 215.0, 62.0, false, 22)
		bt.pressed.connect(func():
			_rotonda_edit_tab = t_id
			_reconstruir_editor_rotonda()
		)
		barra_tabs.add_child(bt)

	var esp_top := Control.new()
	esp_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_tabs.add_child(esp_top)

	var btn_del: Button = crear_btn.call("ELIMINAR", false, 150.0, 62.0, true, 21)
	btn_del.pressed.connect(func(): rotonda_seleccionada_eliminar.emit())
	barra_tabs.add_child(btn_del)

	var btn_ok: Button = crear_btn.call("LISTO", true, 130.0, 62.0, false, 22)
	btn_ok.pressed.connect(func(): rotonda_seleccionada_cerrar.emit())
	barra_tabs.add_child(btn_ok)

	# ── CUERPO ESPACIOSO SEGÚN PESTAÑA ACTIVA
	match _rotonda_edit_tab:
		"carriles":
			var fila_c := HBoxContainer.new()
			fila_c.add_theme_constant_override("separation", 16)
			vbox.add_child(fila_c)

			var g_anillo: Dictionary = crear_tarjeta.call("CARRILES DEL ANILLO")
			(g_anillo["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for nc: int in [1, 2, 3, 4]:
				var bc: Button = crear_btn.call("%d" % nc, nc == carr_anillo, 96.0, 64.0, false, 28)
				bc.pressed.connect(func():
					_rotonda_edit_cfg["carriles_anillo"] = nc
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_anillo["hbox"] as HBoxContainer).add_child(bc)
			fila_c.add_child(g_anillo["panel"])

			var g_radio: Dictionary = crear_tarjeta.call("RADIO DEL ANILLO")
			var hb_rad: HBoxContainer = g_radio["hbox"]
			var btn_r_m: Button = crear_btn.call("− 2m", false, 108.0, 64.0, false, 22)
			btn_r_m.pressed.connect(func():
				_rotonda_edit_cfg["radio_anillo"] = maxf(9.0, radio_act - 2.0)
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_rad.add_child(btn_r_m)
			var lbl_r: Label = crear_lbl.call("%.0f m" % radio_act, COLOR_AMARILLO_SEL, 30, true)
			lbl_r.custom_minimum_size = Vector2(106, 64)
			lbl_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hb_rad.add_child(lbl_r)
			var btn_r_p: Button = crear_btn.call("+ 2m", false, 108.0, 64.0, false, 22)
			btn_r_p.pressed.connect(func():
				_rotonda_edit_cfg["radio_anillo"] = minf(50.0, radio_act + 2.0)
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_rad.add_child(btn_r_p)
			fila_c.add_child(g_radio["panel"])

			var g_ext: Dictionary = crear_tarjeta.call("SEÑALIZACIÓN")
			var hb_ex: HBoxContainer = g_ext["hbox"]
			var b_isl: Button = crear_btn.call("Isletas", isletas_act, 128.0, 64.0, false, 22)
			b_isl.pressed.connect(func():
				_rotonda_edit_cfg["islas_divisorias"] = not isletas_act
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_ex.add_child(b_isl)
			var b_ceb: Button = crear_btn.call("Cebras", cebras_act, 128.0, 64.0, false, 22)
			b_ceb.pressed.connect(func():
				_rotonda_edit_cfg["pasos_peatonales"] = not cebras_act
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_ex.add_child(b_ceb)
			var b_dem: Button = crear_btn.call("Líneas", dem_act, 114.0, 64.0, false, 21)
			b_dem.pressed.connect(func():
				_rotonda_edit_cfg["demarcacion"] = not dem_act
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_ex.add_child(b_dem)
			var b_ace: Button = crear_btn.call("Aceras", aceras_act, 114.0, 64.0, false, 21)
			b_ace.pressed.connect(func():
				_rotonda_edit_cfg["aceras"] = not aceras_act
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_ex.add_child(b_ace)
			fila_c.add_child(g_ext["panel"])

		"centro":
			var fila_ce := HBoxContainer.new()
			fila_ce.add_theme_constant_override("separation", 16)
			vbox.add_child(fila_ce)

			var g_est: Dictionary = crear_tarjeta.call("ESTILO DE LA ISLA CENTRAL")
			(g_est["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for e_def: Dictionary in [
				{"id": "cesped", "nom": "CÉSPED"},
				{"id": "concreto", "nom": "CONCRETO"},
				{"id": "adoquin", "nom": "ADOQUÍN"},
				{"id": "mini", "nom": "MINI"},
				{"id": "vacia", "nom": "VACÍA"}
			]:
				var e_id: String = str(e_def["id"])
				var be: Button = crear_btn.call(str(e_def["nom"]), estilo_act == e_id, 152.0, 74.0, false, 22)
				be.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				be.pressed.connect(func():
					_rotonda_edit_cfg["estilo_isla"] = e_id
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_est["hbox"] as HBoxContainer).add_child(be)
			fila_ce.add_child(g_est["panel"])

			var g_cam: Dictionary = crear_tarjeta.call("BORDE INTERIOR")
			var b_del: Button = crear_btn.call("Delantal Camiones", delantal_act, 250.0, 74.0, false, 21)
			b_del.pressed.connect(func():
				_rotonda_edit_cfg["delantal_camiones"] = not delantal_act
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			(g_cam["hbox"] as HBoxContainer).add_child(b_del)
			fila_ce.add_child(g_cam["panel"])

		_: # "salidas"
			var scroll_sal := ScrollContainer.new()
			scroll_sal.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			scroll_sal.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll_sal.custom_minimum_size = Vector2(0, 76)
			vbox.add_child(scroll_sal)

			var hb_lista := HBoxContainer.new()
			hb_lista.add_theme_constant_override("separation", 12)
			scroll_sal.add_child(hb_lista)

			for i in range(num_sal):
				var es_sel_s := (i == _rotonda_edit_salida_idx)
				var s_i: Dictionary = salidas[i]
				var ne_i := int(s_i.get("carriles_entrada", 1))
				var ns_i := int(s_i.get("carriles_salida", 1))
				var tag_i := ""
				if ne_i > 0 and ns_i > 0:
					tag_i = "%d↓ %d↑" % [ne_i, ns_i]
				elif ne_i > 0:
					tag_i = "%d↓" % ne_i
				else:
					tag_i = "%d↑" % ns_i
				var b_s: Button = crear_btn.call("S%d · %s" % [i + 1, tag_i], es_sel_s, 152.0, 64.0, false, 20)
				b_s.pressed.connect(func():
					_rotonda_edit_salida_idx = i
					_reconstruir_editor_rotonda()
				)
				hb_lista.add_child(b_s)

			var btn_sal_mas: Button = crear_btn.call("+ AÑADIR", true, 168.0, 64.0, false, 22)
			btn_sal_mas.pressed.connect(func():
				if salidas.size() >= 12:
					return
				var ang_nuevo: float = 0.0
				if not salidas.is_empty():
					var angs: Array[float] = []
					for s in salidas:
						angs.append(wrapf(float(s.get("angulo", 0.0)), 0.0, TAU))
					angs.sort()
					var mayor_gap: float = -1.0
					for i in range(angs.size()):
						var a0: float = angs[i]
						var a1: float = angs[(i + 1) % angs.size()]
						if a1 <= a0:
							a1 += TAU
						var gap := a1 - a0
						if gap > mayor_gap:
							mayor_gap = gap
							ang_nuevo = wrapf(a0 + gap * 0.5, 0.0, TAU)
				salidas.append({"angulo": ang_nuevo, "ancho": 8.2, "carriles": 2, "modo": "doble", "longitud_acceso": 11.5})
				_rotonda_edit_salida_idx = salidas.size() - 1
				_rotonda_edit_cfg["salidas"] = salidas
				_rotonda_edit_cfg["num_salidas"] = salidas.size()
				rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
			)
			hb_lista.add_child(btn_sal_mas)

			if num_sal > 0:
				var s_idx := clampi(_rotonda_edit_salida_idx, 0, num_sal - 1)
				var s_act: Dictionary = salidas[s_idx]
				var n_ent_act: int = int(s_act.get("carriles_entrada", 1))
				var n_sal_act: int = int(s_act.get("carriles_salida", 1))

				var aplicar_conteos := func(ne: int, ns: int):
					ne = clampi(ne, 0, 4)
					ns = clampi(ns, 0, 4)
					if ne + ns <= 0:
						return
					s_act["carriles_entrada"] = ne
					s_act["carriles_salida"] = ns
					s_act["carriles"] = ne + ns
					s_act["ancho"] = maxf(4.8, float(ne + ns) * 4.6 + 0.6)
					salidas[s_idx] = s_act
					_rotonda_edit_cfg["salidas"] = salidas
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))

				var fila_det := HBoxContainer.new()
				fila_det.add_theme_constant_override("separation", 14)
				vbox.add_child(fila_det)

				var g_ent: Dictionary = crear_tarjeta.call("ENTRADA (↓) · S%d" % (s_idx + 1))
				(g_ent["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var b_em: Button = crear_btn.call("−", false, 68.0, 62.0, false, 28)
				b_em.pressed.connect(func(): aplicar_conteos.call(n_ent_act - 1, n_sal_act))
				(g_ent["hbox"] as HBoxContainer).add_child(b_em)
				var l_en: Label = crear_lbl.call("%d" % n_ent_act, COLOR_AMARILLO_SEL, 30, true)
				l_en.custom_minimum_size = Vector2(56, 62)
				l_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				(g_ent["hbox"] as HBoxContainer).add_child(l_en)
				var b_ep: Button = crear_btn.call("+", false, 68.0, 62.0, false, 28)
				b_ep.pressed.connect(func(): aplicar_conteos.call(n_ent_act + 1, n_sal_act))
				(g_ent["hbox"] as HBoxContainer).add_child(b_ep)
				fila_det.add_child(g_ent["panel"])

				var g_sal: Dictionary = crear_tarjeta.call("SALIDA (↑) · S%d" % (s_idx + 1))
				(g_sal["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var b_sm: Button = crear_btn.call("−", false, 68.0, 62.0, false, 28)
				b_sm.pressed.connect(func(): aplicar_conteos.call(n_ent_act, n_sal_act - 1))
				(g_sal["hbox"] as HBoxContainer).add_child(b_sm)
				var l_sa: Label = crear_lbl.call("%d" % n_sal_act, COLOR_AMARILLO_SEL, 30, true)
				l_sa.custom_minimum_size = Vector2(56, 62)
				l_sa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				(g_sal["hbox"] as HBoxContainer).add_child(l_sa)
				var b_sp: Button = crear_btn.call("+", false, 68.0, 62.0, false, 28)
				b_sp.pressed.connect(func(): aplicar_conteos.call(n_ent_act, n_sal_act + 1))
				(g_sal["hbox"] as HBoxContainer).add_child(b_sp)
				fila_det.add_child(g_sal["panel"])

				var g_ang: Dictionary = crear_tarjeta.call("POSICIÓN")
				var btn_am: Button = crear_btn.call("−5°", false, 72.0, 62.0, false, 21)
				btn_am.pressed.connect(func():
					s_act["angulo"] = wrapf(float(s_act.get("angulo", 0.0)) - deg_to_rad(5.0), 0.0, TAU)
					salidas[s_idx] = s_act
					_rotonda_edit_cfg["salidas"] = salidas
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_ang["hbox"] as HBoxContainer).add_child(btn_am)
				var btn_ap: Button = crear_btn.call("+5°", false, 72.0, 62.0, false, 21)
				btn_ap.pressed.connect(func():
					s_act["angulo"] = wrapf(float(s_act.get("angulo", 0.0)) + deg_to_rad(5.0), 0.0, TAU)
					salidas[s_idx] = s_act
					_rotonda_edit_cfg["salidas"] = salidas
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_ang["hbox"] as HBoxContainer).add_child(btn_ap)
				fila_det.add_child(g_ang["panel"])

				var ang_ent_act: float = float(s_act.get("angulo_entrada", 0.0))
				var g_skew: Dictionary = crear_tarjeta.call("ENTRADA · %d°" % int(round(ang_ent_act)))
				var btn_sm: Button = crear_btn.call("−5°", false, 72.0, 62.0, false, 21)
				btn_sm.pressed.connect(func():
					s_act["angulo_entrada"] = clampf(ang_ent_act - 5.0, -35.0, 35.0)
					salidas[s_idx] = s_act
					_rotonda_edit_cfg["salidas"] = salidas
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_skew["hbox"] as HBoxContainer).add_child(btn_sm)
				var btn_sp_ang: Button = crear_btn.call("+5°", false, 72.0, 62.0, false, 21)
				btn_sp_ang.pressed.connect(func():
					s_act["angulo_entrada"] = clampf(ang_ent_act + 5.0, -35.0, 35.0)
					salidas[s_idx] = s_act
					_rotonda_edit_cfg["salidas"] = salidas
					rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
				)
				(g_skew["hbox"] as HBoxContainer).add_child(btn_sp_ang)
				if num_sal > 1:
					var btn_q: Button = crear_btn.call("✕", false, 60.0, 62.0, true, 24)
					btn_q.pressed.connect(func():
						salidas.remove_at(s_idx)
						_rotonda_edit_salida_idx = clampi(_rotonda_edit_salida_idx, 0, max(0, salidas.size() - 1))
						_rotonda_edit_cfg["salidas"] = salidas
						_rotonda_edit_cfg["num_salidas"] = salidas.size()
						rotonda_seleccionada_editar.emit(_rotonda_edit_cfg.duplicate(true))
					)
					(g_skew["hbox"] as HBoxContainer).add_child(btn_q)
				fila_det.add_child(g_skew["panel"])


func mostrar_editor_cruce_procedural(activa: bool, cfg: Dictionary = {}) -> void:
	if not activa or cfg.is_empty():
		if is_instance_valid(_panel_editar_cruce_proc):
			_panel_editar_cruce_proc.visible = false
		_cruce_proc_edit_cfg = {}
		if _panel_propiedades and not (is_instance_valid(_panel_editar_rotonda) and _panel_editar_rotonda.visible):
			_panel_propiedades.visible = true
		if _btn_flotante_rotonda and _subherramienta_activa in ["cruce_4", "cruce_t", "cruce_y", "cruce_5", "cruce_6"]:
			_btn_flotante_rotonda.visible = true
		return
	if _panel_propiedades:
		_panel_propiedades.visible = false
	if _panel_sliders:
		_panel_sliders.visible = false
	if _btn_flotante_rotonda:
		_btn_flotante_rotonda.visible = false
	if is_instance_valid(_panel_editar_rotonda):
		_panel_editar_rotonda.visible = false
	var estaba_vis := is_instance_valid(_panel_editar_cruce_proc) and _panel_editar_cruce_proc.visible
	_cruce_proc_edit_cfg = cfg.duplicate(true)
	var ramales: Array = _cruce_proc_edit_cfg.get("ramales", [])
	_cruce_proc_edit_ramal_idx = 0 if ramales.is_empty() else clampi(_cruce_proc_edit_ramal_idx, 0, ramales.size() - 1)
	if not is_instance_valid(_panel_editar_cruce_proc):
		_panel_editar_cruce_proc = PanelContainer.new()
		_panel_editar_cruce_proc.name = "PanelEditarCruceProc"
		_panel_editar_cruce_proc.anchor_left = 0.5
		_panel_editar_cruce_proc.anchor_right = 0.5
		_panel_editar_cruce_proc.anchor_top = 1.0
		_panel_editar_cruce_proc.anchor_bottom = 1.0
		_panel_editar_cruce_proc.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_panel_editar_cruce_proc.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panel_editar_cruce_proc.offset_bottom = -22
		_panel_editar_cruce_proc.custom_minimum_size = Vector2(1100, 0)
		_estilar_panel_glass(_panel_editar_cruce_proc, Color(0.06, 0.07, 0.08, 0.94), Color(0.78, 0.81, 0.85, 0.25), 14.0, 20.0)
		add_child(_panel_editar_cruce_proc)
	_reconstruir_editor_cruce_proc()
	_panel_editar_cruce_proc.visible = true
	if not estaba_vis:
		_panel_editar_cruce_proc.pivot_offset = Vector2(_panel_editar_cruce_proc.size.x * 0.5, _panel_editar_cruce_proc.size.y)
		_panel_editar_cruce_proc.modulate.a = 0.0
		_panel_editar_cruce_proc.scale = Vector2(0.92, 0.92)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_panel_editar_cruce_proc, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_editar_cruce_proc, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _reconstruir_editor_cruce_proc() -> void:
	if not is_instance_valid(_panel_editar_cruce_proc):
		return
	for h in _panel_editar_cruce_proc.get_children():
		h.queue_free()

	var ramales: Array = _cruce_proc_edit_cfg.get("ramales", [])
	var num_r: int = ramales.size()
	var control_act: String = str(_cruce_proc_edit_cfg.get("control_trafico", "pare"))
	var aceras_act: bool = bool(_cruce_proc_edit_cfg.get("aceras", true))
	var cebras_act: bool = bool(_cruce_proc_edit_cfg.get("pasos_peatonales", true))
	var dem_act: bool = bool(_cruce_proc_edit_cfg.get("demarcacion", true))

	var crear_btn := func(txt: String, act: bool, w: float = 110.0, h: float = 62.0, crimson: bool = false, sz: int = 22) -> Button:
		var b := Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(w, h)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", sz)
		if _fuente_moderniz and sz >= 22:
			b.add_theme_font_override("font", _fuente_moderniz)
		elif _fuente_ui:
			b.add_theme_font_override("font", _fuente_ui)
		var bg := Color(0.30, 0.10, 0.10, 0.96) if crimson else (Color(0.24, 0.18, 0.08, 0.96) if act else Color(0.08, 0.09, 0.11, 0.84))
		var bd := COLOR_CRIMSON_SALIR if crimson else (COLOR_AMARILLO_SEL if act else Color(0.78, 0.81, 0.85, 0.22))
		var tc := Color(1.0, 0.72, 0.70, 1.0) if crimson else (COLOR_AMARILLO_SEL if act else COLOR_TEXTO_PRI)
		_estilar_boton(b, bg, bd, 12.0, 2 if (act or crimson) else 1)
		b.add_theme_color_override("font_color", tc)
		return b

	var crear_lbl := func(txt: String, col: Color = COLOR_TEXTO_SEC, sz: int = 16) -> Label:
		var l := Label.new()
		l.text = txt
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", sz)
		l.add_theme_color_override("font_color", col)
		if _fuente_moderniz:
			l.add_theme_font_override("font", _fuente_moderniz)
		return l

	var crear_tarjeta := func(titulo: String) -> Dictionary:
		var pc := PanelContainer.new()
		_estilar_panel_glass(pc, Color(0.09, 0.10, 0.12, 0.92), Color(0.78, 0.81, 0.85, 0.20), 12.0, 14.0)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		pc.add_child(vb)
		var lt: Label = crear_lbl.call(titulo, COLOR_TEXTO_SEC, 16)
		lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lt)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 10)
		vb.add_child(hb)
		return {"panel": pc, "hbox": hb}

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_panel_editar_cruce_proc.add_child(vbox)

	var barra_tabs := HBoxContainer.new()
	barra_tabs.add_theme_constant_override("separation", 12)
	vbox.add_child(barra_tabs)
	for td: Dictionary in [
		{"id": "ramales", "nom": "RAMALES (%d)" % num_r},
		{"id": "control", "nom": "CONTROL"},
		{"id": "estilo", "nom": "ESTILO"}
	]:
		var tid: String = str(td["id"])
		var bt: Button = crear_btn.call(str(td["nom"]), _cruce_proc_edit_tab == tid, 200.0, 68.0, false, 24)
		bt.pressed.connect(func():
			_cruce_proc_edit_tab = tid
			_reconstruir_editor_cruce_proc()
		)
		barra_tabs.add_child(bt)
	var esp_t := Control.new()
	esp_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_tabs.add_child(esp_t)
	var b_del: Button = crear_btn.call("ELIMINAR", false, 165.0, 68.0, true, 22)
	b_del.pressed.connect(func(): cruce_proc_eliminar.emit())
	barra_tabs.add_child(b_del)
	var b_ok: Button = crear_btn.call("LISTO", true, 140.0, 68.0, false, 24)
	b_ok.pressed.connect(func(): cruce_proc_cerrar.emit())
	barra_tabs.add_child(b_ok)

	match _cruce_proc_edit_tab:
		"control":
			var hb_ctrl := HBoxContainer.new()
			hb_ctrl.add_theme_constant_override("separation", 14)
			vbox.add_child(hb_ctrl)
			for cd: Dictionary in [
				{"id": "semaforo", "nom": "SEMÁFORO"},
				{"id": "pare", "nom": "PARE"},
				{"id": "ceda", "nom": "CEDA"},
				{"id": "ninguno", "nom": "VÍA LIBRE"}
			]:
				var cid: String = str(cd["id"])
				var bc: Button = crear_btn.call(str(cd["nom"]), control_act == cid, 190.0, 74.0, false, 24)
				bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bc.pressed.connect(func():
					_cruce_proc_edit_cfg["control_trafico"] = cid
					for k_i in range(ramales.size()):
						var rk: Dictionary = ramales[k_i]
						rk["prioridad"] = cid
						ramales[k_i] = rk
					_cruce_proc_edit_cfg["ramales"] = ramales
					cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
				)
				hb_ctrl.add_child(bc)
		"estilo":
			var hb_est := HBoxContainer.new()
			hb_est.add_theme_constant_override("separation", 14)
			vbox.add_child(hb_est)
			var b_ac: Button = crear_btn.call("ACERAS", aceras_act, 220.0, 74.0, false, 24)
			b_ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_ac.pressed.connect(func():
				_cruce_proc_edit_cfg["aceras"] = not aceras_act
				cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
			)
			var b_cb: Button = crear_btn.call("CEBRAS", cebras_act, 220.0, 74.0, false, 24)
			b_cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_cb.pressed.connect(func():
				_cruce_proc_edit_cfg["pasos_peatonales"] = not cebras_act
				cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
			)
			var b_dm: Button = crear_btn.call("LÍNEAS", dem_act, 220.0, 74.0, false, 24)
			b_dm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_dm.pressed.connect(func():
				_cruce_proc_edit_cfg["demarcacion"] = not dem_act
				cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
			)
			hb_est.add_child(b_ac)
			hb_est.add_child(b_cb)
			hb_est.add_child(b_dm)
		_: # "ramales"
			var hb_l := HBoxContainer.new()
			hb_l.add_theme_constant_override("separation", 12)
			vbox.add_child(hb_l)
			for i in range(num_r):
				var br: Button = crear_btn.call("R%d" % (i + 1), i == _cruce_proc_edit_ramal_idx, 118.0, 66.0, false, 24)
				br.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				br.pressed.connect(func():
					_cruce_proc_edit_ramal_idx = i
					_reconstruir_editor_cruce_proc()
				)
				hb_l.add_child(br)
			var b_add: Button = crear_btn.call("+", true, 92.0, 66.0, false, 30)
			b_add.pressed.connect(func():
				if ramales.size() >= 6:
					return
				ramales.append({"angulo": wrapf(float(ramales.size()) * (TAU / float(ramales.size() + 1)), 0.0, TAU), "carriles_entrada": 1, "carriles_salida": 1, "ancho": 8.4, "longitud": 11.0})
				_cruce_proc_edit_ramal_idx = ramales.size() - 1
				_cruce_proc_edit_cfg["ramales"] = ramales
				cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
			)
			hb_l.add_child(b_add)
			if num_r > 0:
				var r_idx := clampi(_cruce_proc_edit_ramal_idx, 0, num_r - 1)
				var r_act: Dictionary = ramales[r_idx]
				var ne_a := int(r_act.get("carriles_entrada", 1))
				var ns_a := int(r_act.get("carriles_salida", 1))
				var aplicar := func(ne: int, ns: int):
					ne = clampi(ne, 0, 4); ns = clampi(ns, 0, 4)
					if ne + ns <= 0:
						return
					r_act["carriles_entrada"] = ne
					r_act["carriles_salida"] = ns
					r_act["ancho"] = maxf(4.6, float(ne + ns) * 4.2)
					ramales[r_idx] = r_act
					_cruce_proc_edit_cfg["ramales"] = ramales
					cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
				var fd := HBoxContainer.new()
				fd.add_theme_constant_override("separation", 14)
				vbox.add_child(fd)
				var ge: Dictionary = crear_tarjeta.call("ENTRADA")
				(ge["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var bem: Button = crear_btn.call("−", false, 78.0, 68.0, false, 30)
				bem.pressed.connect(func(): aplicar.call(ne_a - 1, ns_a))
				var len_l: Label = crear_lbl.call("%d" % ne_a, COLOR_AMARILLO_SEL, 34)
				len_l.custom_minimum_size = Vector2(64, 68); len_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				var bep: Button = crear_btn.call("+", false, 78.0, 68.0, false, 30)
				bep.pressed.connect(func(): aplicar.call(ne_a + 1, ns_a))
				(ge["hbox"] as HBoxContainer).add_child(bem); (ge["hbox"] as HBoxContainer).add_child(len_l); (ge["hbox"] as HBoxContainer).add_child(bep)
				fd.add_child(ge["panel"])
				var gs: Dictionary = crear_tarjeta.call("SALIDA")
				(gs["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var bsm: Button = crear_btn.call("−", false, 78.0, 68.0, false, 30)
				bsm.pressed.connect(func(): aplicar.call(ne_a, ns_a - 1))
				var lsa_l: Label = crear_lbl.call("%d" % ns_a, COLOR_AMARILLO_SEL, 34)
				lsa_l.custom_minimum_size = Vector2(64, 68); lsa_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				var bsp: Button = crear_btn.call("+", false, 78.0, 68.0, false, 30)
				bsp.pressed.connect(func(): aplicar.call(ne_a, ns_a + 1))
				(gs["hbox"] as HBoxContainer).add_child(bsm); (gs["hbox"] as HBoxContainer).add_child(lsa_l); (gs["hbox"] as HBoxContainer).add_child(bsp)
				fd.add_child(gs["panel"])
				var ga: Dictionary = crear_tarjeta.call("ÁNGULO")
				var bam: Button = crear_btn.call("−5°", false, 84.0, 68.0, false, 24)
				bam.pressed.connect(func():
					r_act["angulo"] = wrapf(float(r_act.get("angulo", 0.0)) - deg_to_rad(5.0), 0.0, TAU)
					ramales[r_idx] = r_act; _cruce_proc_edit_cfg["ramales"] = ramales
					cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
				)
				var bap: Button = crear_btn.call("+5°", false, 84.0, 68.0, false, 24)
				bap.pressed.connect(func():
					r_act["angulo"] = wrapf(float(r_act.get("angulo", 0.0)) + deg_to_rad(5.0), 0.0, TAU)
					ramales[r_idx] = r_act; _cruce_proc_edit_cfg["ramales"] = ramales
					cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
				)
				(ga["hbox"] as HBoxContainer).add_child(bam); (ga["hbox"] as HBoxContainer).add_child(bap)
				if num_r > 2:
					var bq: Button = crear_btn.call("✕", false, 68.0, 68.0, true, 26)
					bq.pressed.connect(func():
						ramales.remove_at(r_idx)
						_cruce_proc_edit_ramal_idx = clampi(_cruce_proc_edit_ramal_idx, 0, max(0, ramales.size() - 1))
						_cruce_proc_edit_cfg["ramales"] = ramales
						cruce_proc_editar.emit(_cruce_proc_edit_cfg.duplicate(true))
					)
					(ga["hbox"] as HBoxContainer).add_child(bq)
				fd.add_child(ga["panel"])


class MapaLotesCanvas extends Control:
	signal lote_pulsado(coord: Vector2i)
	var fuente_ui: Font = null
	var _region_size: float = 1024.0
	var _ocupados: Array = []
	var _candidatos: Array = []
	var _tramos: Array = []
	var _zoom: float = 1.0
	var _pan: Vector2 = Vector2.ZERO
	var _arrastrando: bool = false
	var _fue_arrastrado: bool = false
	var _inicio_drag: Vector2 = Vector2.ZERO
	var _pan_prev: Vector2 = Vector2.ZERO
	var _rects_candidatos: Array[Dictionary] = []
	var _hover_coord: Vector2i = Vector2i(999999, 999999)

	func centrar_vista() -> void:
		_zoom = 1.0
		_pan = Vector2.ZERO
		queue_redraw()

	func actualizar_datos(datos: Dictionary, tramos: Array[Dictionary], reiniciar_vista: bool) -> void:
		_region_size = float(datos.get("region_size", 1024.0))
		_ocupados = datos.get("ocupados", [])
		_candidatos = datos.get("candidatos", [])
		_tramos = tramos
		if reiniciar_vista:
			_zoom = 1.0
			_pan = Vector2.ZERO
		queue_redraw()

	func cambiar_zoom(factor: float) -> void:
		_zoom = clampf(_zoom * factor, 0.25, 4.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				cambiar_zoom(1.15)
				accept_event()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				cambiar_zoom(0.87)
				accept_event()
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_arrastrando = true
					_fue_arrastrado = false
					_inicio_drag = event.position
					_pan_prev = event.position
				else:
					if _arrastrando and not _fue_arrastrado:
						_verificar_tap_lote(event.position)
					_arrastrando = false
		elif event is InputEventMouseMotion:
			if _arrastrando:
				if event.position.distance_squared_to(_inicio_drag) > 100.0:
					_fue_arrastrado = true
				if _fue_arrastrado:
					_pan += event.position - _pan_prev
					_pan_prev = event.position
					queue_redraw()
			else:
				var nuevo_hover := Vector2i(999999, 999999)
				for item in _rects_candidatos:
					if (item["rect"] as Rect2).has_point(event.position):
						nuevo_hover = item["coord"]
						break
				if nuevo_hover != _hover_coord:
					_hover_coord = nuevo_hover
					queue_redraw()
		elif event is InputEventScreenTouch:
			if event.pressed:
				_arrastrando = true
				_fue_arrastrado = false
				_inicio_drag = event.position
				_pan_prev = event.position
			else:
				if _arrastrando and not _fue_arrastrado:
					_verificar_tap_lote(event.position)
				_arrastrando = false
		elif event is InputEventScreenDrag and _arrastrando:
			if event.position.distance_squared_to(_inicio_drag) > 144.0:
				_fue_arrastrado = true
			if _fue_arrastrado:
				_pan += event.position - _pan_prev
				_pan_prev = event.position
				queue_redraw()

	func _verificar_tap_lote(pos: Vector2) -> void:
		for item in _rects_candidatos:
			var r: Rect2 = item["rect"]
			if r.has_point(pos):
				lote_pulsado.emit(item["coord"])
				return

	func _draw() -> void:
		_rects_candidatos.clear()
		var base_px: float = 165.0 * _zoom
		var centro := size * 0.5 + _pan
		var escala_mundo := base_px / maxf(_region_size, 1.0)
		var f := fuente_ui if fuente_ui else ThemeDB.fallback_font

		# Rejilla táctica de fondo
		var grid_col := Color(0.78, 0.81, 0.85, 0.045)
		var start_x := fmod(centro.x, base_px)
		var start_y := fmod(centro.y, base_px)
		var gx := start_x
		while gx < size.x:
			draw_line(Vector2(gx, 0), Vector2(gx, size.y), grid_col, 1.0)
			gx += base_px
		var gy := start_y
		while gy < size.y:
			draw_line(Vector2(0, gy), Vector2(size.x, gy), grid_col, 1.0)
			gy += base_px

		# Lotes ocupados
		for c_v in _ocupados:
			var c: Vector2i = c_v
			var rect := Rect2(centro + Vector2(c.x, c.y) * base_px + Vector2(5, 5), Vector2(base_px - 10, base_px - 10))
			draw_rect(rect, Color(0.08, 0.14, 0.12, 0.94), true)
			draw_rect(rect, Color(0.32, 0.78, 0.56, 0.55), false, 2.0)
			if f and base_px >= 64.0:
				draw_string(f, rect.position + Vector2(12, 30), "Lote (%d,%d)" % [c.x, c.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.92, 0.96, 0.94, 0.95))
				if base_px >= 115.0:
					draw_string(f, rect.position + Vector2(12, rect.size.y - 12), "%.0fm" % _region_size, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.68, 0.78, 0.74, 0.80))

		# Lotes disponibles (cruz vectorial limpia y estética)
		for c_v in _candidatos:
			var c: Vector2i = c_v
			var rect := Rect2(centro + Vector2(c.x, c.y) * base_px + Vector2(5, 5), Vector2(base_px - 10, base_px - 10))
			var es_hover := (c == _hover_coord)
			var bg_c := Color(0.18, 0.14, 0.06, 0.88) if es_hover else Color(0.07, 0.08, 0.10, 0.78)
			var bd_c := Color(0.98, 0.78, 0.36, 0.98) if es_hover else Color(0.88, 0.68, 0.28, 0.65)
			draw_rect(rect, bg_c, true)
			draw_rect(rect, bd_c, false, 2.5 if es_hover else 1.5)
			var ctr := rect.get_center()
			if base_px >= 50.0:
				var r_cruz := clampf(base_px * 0.12, 10.0, 20.0)
				var y_cruz := ctr.y - (10.0 if base_px >= 120.0 else 0.0)
				draw_line(Vector2(ctr.x - r_cruz, y_cruz), Vector2(ctr.x + r_cruz, y_cruz), bd_c, 3.5, true)
				draw_line(Vector2(ctr.x, y_cruz - r_cruz), Vector2(ctr.x, y_cruz + r_cruz), bd_c, 3.5, true)
				if f and base_px >= 120.0:
					draw_string(f, Vector2(rect.position.x, y_cruz + r_cruz + 26.0), "EXPANDIR", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, bd_c)
			_rects_candidatos.append({"rect": rect, "coord": c})

		# Carreteras y cruces en el mapa (glow + núcleo ámbar brillante)
		for t in _tramos:
			if str(t.get("tipo", "tramo")) == "cruce":
				var pos_c: Vector2 = centro + (t["pos"] as Vector2) * escala_mundo
				var r_c := clampf(float(t.get("ancho", 8.0)) * escala_mundo * 0.75, 4.0, 12.0)
				draw_circle(pos_c, r_c + 2.5, Color(0.88, 0.68, 0.28, 0.30))
				draw_circle(pos_c, r_c, Color(0.96, 0.78, 0.36, 0.98))
				continue
			var pts_w: PackedVector2Array = t["pts"]
			if pts_w.size() < 2:
				continue
			var pts_ui := PackedVector2Array()
			for p in pts_w:
				pts_ui.append(centro + p * escala_mundo)
			var w_px := clampf(float(t.get("ancho", 8.0)) * escala_mundo, 2.5, 9.0)
			draw_polyline(pts_ui, Color(0.88, 0.68, 0.28, 0.28), w_px + 4.0, true)
			draw_polyline(pts_ui, Color(0.96, 0.78, 0.36, 0.98), w_px, true)

class JoystickCamaraGlass extends ColorRect:
	signal joystick_cambiado(vector: Vector2)

	var _touch_idx: int = -1
	var _mouse_activo: bool = false
	var _vector_actual: Vector2 = Vector2.ZERO

	func _init() -> void:
		custom_minimum_size = Vector2(340, 340)
		color = Color(1, 1, 1, 1)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var ruta_sh := "res://interfaz/hud/a_pie/JoystickShader.gdshader"
		if ResourceLoader.exists(ruta_sh):
			var mat := ShaderMaterial.new()
			mat.shader = load(ruta_sh)
			mat.set_shader_parameter("joy_position", Vector2(0.5, 0.5))
			mat.set_shader_parameter("limit_pulse", 0.0)
			mat.set_shader_parameter("run_mode", 0.0)
			material = mat

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed and _touch_idx == -1:
				_touch_idx = st.index
				_actualizar_desde_local(st.position)
				accept_event()
			elif not st.pressed and st.index == _touch_idx:
				_soltar()
				accept_event()
		elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _touch_idx:
			_actualizar_desde_local((event as InputEventScreenDrag).position)
			accept_event()
		elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				_mouse_activo = true
				_actualizar_desde_local(mb.position)
				accept_event()
			elif _mouse_activo:
				_soltar()
				accept_event()
		elif event is InputEventMouseMotion and _mouse_activo:
			_actualizar_desde_local((event as InputEventMouseMotion).position)
			accept_event()

	func _actualizar_desde_local(pos_local: Vector2) -> void:
		var centro := size * 0.5
		var diff := pos_local - centro
		var radio_max := maxf(size.x * 0.5, 1.0)
		var limite := radio_max * 0.65
		var clamped_diff := diff.limit_length(limite)
		var norm := clamped_diff / maxf(limite, 1.0)
		if norm.length() < 0.08:
			norm = Vector2.ZERO
		if norm != _vector_actual:
			_vector_actual = norm
			joystick_cambiado.emit(_vector_actual)
		if material:
			var joy_pos_shader := (clamped_diff / size) + Vector2(0.5, 0.5)
			var pulse_amount := 0.0
			if clamped_diff.length() >= limite * 0.95:
				pulse_amount = clampf((clamped_diff.length() - (limite * 0.95)) / (limite * 0.05), 0.0, 1.0)
			(material as ShaderMaterial).set_shader_parameter("joy_position", joy_pos_shader)
			(material as ShaderMaterial).set_shader_parameter("limit_pulse", pulse_amount)
			(material as ShaderMaterial).set_shader_parameter("run_mode", 0.0)

	func _soltar() -> void:
		_touch_idx = -1
		_mouse_activo = false
		if _vector_actual != Vector2.ZERO:
			_vector_actual = Vector2.ZERO
			joystick_cambiado.emit(Vector2.ZERO)
		if material:
			(material as ShaderMaterial).set_shader_parameter("joy_position", Vector2(0.5, 0.5))
			(material as ShaderMaterial).set_shader_parameter("limit_pulse", 0.0)
			(material as ShaderMaterial).set_shader_parameter("run_mode", 0.0)

class ZonaRotacionCamaraGlass extends Control:
	signal rotacion_arrastrada(delta: Vector2)

	var _touch_idx: int = -1
	var _mouse_activo: bool = false
	var _pos_anterior: Vector2 = Vector2.ZERO
	var _lbl_hint: Label = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_lbl_hint = Label.new()
		_lbl_hint.text = "↻ Rotar"
		_lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_lbl_hint.anchor_right = 1.0
		_lbl_hint.offset_left = -160.0
		_lbl_hint.offset_right = -10.0
		_lbl_hint.offset_top = 8.0
		_lbl_hint.offset_bottom = 30.0
		_lbl_hint.add_theme_font_size_override("font_size", 14)
		_lbl_hint.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 0.35))
		_lbl_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_lbl_hint)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _touch_idx == -1:
				_touch_idx = event.index
				_pos_anterior = event.position
				queue_redraw()
				accept_event()
			elif not event.pressed and event.index == _touch_idx:
				_touch_idx = -1
				queue_redraw()
				accept_event()
		elif event is InputEventScreenDrag and event.index == _touch_idx:
			var drag_ev := event as InputEventScreenDrag
			var delta: Vector2 = drag_ev.position - _pos_anterior
			_pos_anterior = drag_ev.position
			rotacion_arrastrada.emit(delta)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_mouse_activo = true
				_pos_anterior = (event as InputEventMouseButton).position
				queue_redraw()
				accept_event()
			elif _mouse_activo:
				_mouse_activo = false
				queue_redraw()
				accept_event()
		elif event is InputEventMouseMotion and _mouse_activo:
			var mot_ev := event as InputEventMouseMotion
			var delta_m: Vector2 = mot_ev.position - _pos_anterior
			_pos_anterior = mot_ev.position
			rotacion_arrastrada.emit(delta_m)
			accept_event()

	func _draw() -> void:
		var activo := _touch_idx != -1 or _mouse_activo
		if not activo:
			return
		var r := Rect2(Vector2.ZERO, size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.07, 0.08, 0.08)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.88, 0.68, 0.28, 0.28)
		sb.corner_radius_top_left = 16
		sb.corner_radius_top_right = 16
		sb.corner_radius_bottom_right = 16
		sb.corner_radius_bottom_left = 16
		sb.draw(get_canvas_item(), r)
