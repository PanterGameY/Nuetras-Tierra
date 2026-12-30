extends Node3D
class_name EmpresaContenedores

# ═══════════════════════════════════════════════════════════════════════════
# EmpresaContenedores.gd
# Terminal logística procedimental ("Empresa de Contenedores"):
#  • Distribución lógica y amplia:
#    - Portón Sur amplio (16m) con talanquera automática y avenida central.
#    - Caseta de contratos junto al acceso Suroeste.
#    - Bodega abierta drive-through de alquiler de tráiler al Oeste con
#      carril recto despejado para enganchar cómodamente.
#    - Bahías de carga amplias en el centro-sur con gran radio de giro.
#    - Zona Norte de contenedores ROTADOS 90° (eje Este-Oeste) con colisión
#      sólida real y pasillos amplios para agarre frontal con Reach Stacker.
#    - Grúas Reach Stacker independientes (ReachStackerVehiculo, RigidBody3D)
#      en la explanada Este a las que el jugador sube a pie como otro vehículo.
#  • Interfaz Automotive Glassmorphism (diseño.md) y notificaciones vía
#    NotificationManager / CelularUI.
#  • Twist-locks diegéticos 3D (PuntoTwistLock3D): rojo "BLOQUEAR" -> verde "".
# ═══════════════════════════════════════════════════════════════════════════

const RUTA_C40 := "res://modelos3d/vehiculos/Trailers/contenedores/Contenedor40ft_NORMAR.tscn"
const RUTA_C20 := "res://modelos3d/vehiculos/Trailers/contenedores/Contenedor20ft_SIEMPREVERDE.tscn"
const RUTA_REACH_SCRIPT := "res://codigo/sistemas/logistica/ReachStackerVehiculo.gd"
const RUTA_TWIST_SCRIPT := "res://codigo/sistemas/logistica/PuntoTwistLock3D.gd"
const FUENTE_MOD := "res://recursos/fonts/Moderniz.otf"
const RUTA_CASETA_GLB := "res://codigo/sistemas/logistica/edificios_patio/caseta_contenedores.glb"
const RUTA_BODEGA_GLB := "res://codigo/sistemas/logistica/edificios_patio/bodega_contenedores.glb"
const RUTA_TALANQUERA_GLB := "res://codigo/sistemas/logistica/edificios_patio/talanquera_acceso.glb"
const RUTA_ASFALTO_ALB := "res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_albedo.png"
const RUTA_ASFALTO_NRM := "res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_normal.png"
const RUTA_CEMENTO_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/cemento_albedo.png"
const RUTA_CEMENTO_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/cemento_normal.png"
const RUTA_MURO_TEX := "res://recursos/texturas/mapas/02_vias_urbanismo/muros_cunetas/Muros_1.jpg"

# Tokens Automotive Glassmorphism (diseño.md)
const C_BG_GLASS := Color(0.06, 0.07, 0.08, 0.95)
const C_SURFACE_CARD := Color(0.09, 0.10, 0.12, 0.90)
const C_SURFACE_ELEV := Color(0.12, 0.14, 0.17, 0.92)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_TEXT_PRIMARY := Color(0.88, 0.90, 0.93, 0.95)
const C_TEXT_MUTED := Color(0.54, 0.58, 0.63, 0.88)

const COLORES_CONTENEDORES: Array[Color] = [
	Color(1.0, 1.0, 1.0),       # Original de marca (NORMAR / SIEMPREVERDE)
	Color(0.84, 0.28, 0.22),    # Rojo óxido industrial
	Color(0.94, 0.50, 0.16),    # Naranja carga
	Color(0.38, 0.42, 0.46),    # Gris grafito
	Color(0.22, 0.46, 0.72),    # Azul naviero
	Color(0.24, 0.56, 0.34),    # Verde puerto
]

enum EstadoCarga {
	INACTIVO,
	ESPERANDO_TRAILER,
	ESPERANDO_MODO_CARGA,
	GRUA_BUSCANDO,
	CARGA_MANUAL_GRUA,
	ESPERANDO_DESPEJAR_BAHIA,
	ESPERANDO_ALINEACION,
	BAJANDO_CONTENEDOR,
	ASEGURANDO_SEGUROS,
	EN_RUTA_DESCARGA,
	DESCARGANDO_SOLTAR_SEGUROS,
	DESCARGANDO_CARRETERA,
	DEVOLVER_TRAILER,
	COMPLETADO
}

var tamano_lote: Vector3 = Vector3(68.0, 6.0, 74.0)
var _es_fantasma: bool = false
var _estado: EstadoCarga = EstadoCarga.INACTIVO
var _tipo_contrato: String = "" # "1x20" | "2x20" | "1x40"
var _contenedores_pendientes: int = 0
var _indice_actual: int = 0
var _bahia_activa: int = 0

# Nodos procedimentales
var _cont_visual: Node3D = null
var _icono_3d_caseta: Node3D = null
var _caseta_area: Area3D = null
var _bahias: Array[Dictionary] = []
var _gruas: Array[ReachStackerVehiculo] = []
var _gruas_homes: Array[Vector3] = []
var _pila_origenes: Array[Vector3] = []
var _contenedores_patio: Array[Node3D] = []
var _pos_bodega_local: Vector3 = Vector3.ZERO
var _timer_prox_gruas: float = 0.0
const DIST_SPAWN_GRUAS := 140.0
const DIST_DESPAWN_GRUAS := 185.0

# UI Glassmorphism (solo modales y acciones contextuales; notificaciones vía NotificationManager)
var _ui_layer: CanvasLayer = null
var _panel_contrato: PanelContainer = null
var _panel_modo_carga: PanelContainer = null
var _barra_accion_ctx: PanelContainer = null
var _barra_alineacion: ProgressBar = null
var _btn_bajar_cont: Button = null
var _btn_descargar_ruta: Button = null
var _btn_devolver_trailer: Button = null
var _marcador_obj_grua: Node3D = null

var _trailer_actual: Node3D = null
var _jugador_en_caseta: bool = false
var _seguros_activos: Array[PuntoTwistLock3D] = []
var _tween_grua: Tween = null
var _t_anim: float = 0.0
var _alerta_salida_emitida: bool = false
var _contenedores_en_trailer: Array[Node3D] = []
var _destino_tipo: String = "" # "EMPRESA" | "CASA_RUTA"
var _destino_empresa: Node3D = null
var _destino_pos: Vector3 = Vector3.ZERO
var _destino_rot_y: float = 0.0
var _cp_descarga: Node3D = null
var _modo_recepcion: bool = false
var _pago_contrato: int = 0
var _pago_base_contrato: int = 0
var _pago_dist_contrato: int = 0
var _exp_contrato: int = 0
var _dist_ruta_km: float = 0.0
var _uso_carga_manual: bool = false
var _talanquera_pivot_ref: Node3D = null
var _talanquera_baliza_ref: MeshInstance3D = null

static var _cache_mat_cont: Dictionary = {}


func _ready() -> void:
	var p: Node = get_parent()
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			_es_fantasma = true
			break
		p = p.get_parent()
	reconstruir(tamano_lote)
	if not _es_fantasma and not _en_editor_sin_prueba():
		call_deferred("_hundir_terreno_bajo_patio")


func _en_editor_sin_prueba() -> bool:
	if not is_inside_tree() or not get_tree() or not get_tree().current_scene:
		return false
	var cs := get_tree().current_scene
	if cs.name.to_lower().contains("editormapas"):
		var mp := cs.get_node_or_null("ModoPrueba")
		return not (mp and mp.get("en_prueba") == true)
	return false


func reconstruir(nuevo_tamano: Vector3) -> void:
	tamano_lote = Vector3(maxf(nuevo_tamano.x, 54.0), maxf(nuevo_tamano.y, 4.0), maxf(nuevo_tamano.z, 58.0))
	if is_instance_valid(_cont_visual):
		_cont_visual.queue_free()
	_bahias.clear()
	_gruas.clear()
	_gruas_homes.clear()
	_pila_origenes.clear()
	_contenedores_patio.clear()

	_cont_visual = Node3D.new()
	_cont_visual.name = "PatioProcedural"
	add_child(_cont_visual)

	var W := tamano_lote.x
	var L := tamano_lote.z
	var hw := W * 0.5
	var hl := L * 0.5

	# ── 1. LOSA DE ASFALTO PBR + SEÑALIZACIÓN VIAL ────────────────────────
	var mat_asfalto := _crear_mat_asfalto(W, L)
	var mat_concreto := _crear_mat_cemento()
	var mat_amarillo := _mat_std(Color(0.90, 0.68, 0.10), 0.45, 0.15)
	var mat_caseta := _mat_std(Color(0.08, 0.10, 0.13), 0.55, 0.20)
	var mat_vidrio := _mat_std(Color(0.22, 0.48, 0.65, 0.72), 0.15, 0.10, true)

	_caja(_cont_visual, "LosaPatioBase", Vector3(W, 0.56, L), Vector3(0, -0.285, 0), mat_concreto)
	var losa_asfalto := MeshInstance3D.new()
	losa_asfalto.name = "LosaPatio"
	var plano_asf := PlaneMesh.new()
	plano_asf.size = Vector2(W, L)
	plano_asf.subdivide_width = 24
	plano_asf.subdivide_depth = 24
	losa_asfalto.mesh = plano_asf
	losa_asfalto.position = Vector3(0, 0.004, 0)
	losa_asfalto.material_override = mat_asfalto
	_cont_visual.add_child(losa_asfalto)
	if not _es_fantasma:
		_agregar_colision_caja(_cont_visual, "LosaPatio_Col", Vector3(W, 0.56, L), Vector3(0, -0.28, 0))

	# Bordes amarillos perimetrales y líneas guía de circulación
	_caja(_cont_visual, "BordeN", Vector3(W, 0.03, 0.25), Vector3(0, 0.015, -hl + 0.15), mat_amarillo)
	_caja(_cont_visual, "BordeS", Vector3(W, 0.03, 0.25), Vector3(0, 0.015,  hl - 0.15), mat_amarillo)
	_caja(_cont_visual, "BordeO", Vector3(0.25, 0.03, L), Vector3(-hw + 0.15, 0.015, 0), mat_amarillo)
	_caja(_cont_visual, "BordeE", Vector3(0.25, 0.03, L), Vector3( hw - 0.15, 0.015, 0), mat_amarillo)

	# ── 1B. MUROS PERIMETRALES CON PORTÓN SUR CENTRADO (16 m) ─────────────
	_crear_muros_perimetrales(W, L, hw, hl, mat_concreto)

	# ── 2. CASETA DE CONTRATOS (ESQUINA SUROESTE JUNTO AL PORTÓN) ─────────
	var pos_caseta := Vector3(-hw + 5.5, 0.0, hl - 6.0)
	var caseta := Node3D.new()
	caseta.name = "CasetaDespacho"
	caseta.position = pos_caseta
	caseta.rotation_degrees.y = 90.0
	_cont_visual.add_child(caseta)
	if ResourceLoader.exists(RUTA_CASETA_GLB):
		var ps_cas := load(RUTA_CASETA_GLB) as PackedScene
		if ps_cas:
			var m_cas := ps_cas.instantiate() as Node3D
			m_cas.name = "ModeloCaseta"
			caseta.add_child(m_cas)
	else:
		_caja(caseta, "Cuerpo", Vector3(3.8, 2.9, 3.2), Vector3(0, 1.45, 0), mat_caseta)
		_caja(caseta, "Techo", Vector3(4.3, 0.22, 3.7), Vector3(0, 2.95, 0), mat_amarillo)
		_caja(caseta, "Ventana", Vector3(2.8, 1.15, 0.12), Vector3(0, 1.75, 1.62), mat_vidrio)

	_icono_3d_caseta = Node3D.new()
	_icono_3d_caseta.name = "Icono3DCaseta"
	_icono_3d_caseta.position = Vector3(0, 4.9, 0)
	caseta.add_child(_icono_3d_caseta)
	var mat_ico := _mat_std(Color(0.95, 0.72, 0.18), 0.25, 0.2, false, Color(0.95, 0.70, 0.14), 1.4)
	var ico_m := _caja(_icono_3d_caseta, "ContenedorIco", Vector3(1.4, 0.85, 0.85), Vector3.ZERO, mat_ico)
	ico_m.rotation_degrees = Vector3(14, 30, 0)
	var lbl_ico := Label3D.new()
	lbl_ico.text = "CONTRATOS\nCONTENEDORES"
	lbl_ico.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl_ico.font_size = 44
	lbl_ico.modulate = Color(0.98, 0.84, 0.36)
	lbl_ico.position = Vector3(0, 1.15, 0)
	_icono_3d_caseta.add_child(lbl_ico)

	if not _es_fantasma:
		_agregar_colision_caja(caseta, "Caseta_Col", Vector3(4.4, 3.2, 3.6), Vector3(0, 1.6, 0))
		_caseta_area = Area3D.new()
		_caseta_area.name = "AreaCasetaContratos"
		_caseta_area.position = Vector3(0, 1.2, 2.6)
		var cs_c := CollisionShape3D.new()
		var bs_c := BoxShape3D.new()
		bs_c.size = Vector3(4.4, 2.6, 3.8)
		cs_c.shape = bs_c
		_caseta_area.add_child(cs_c)
		_caseta_area.body_entered.connect(_on_caseta_entered)
		_caseta_area.body_exited.connect(_on_caseta_exited)
		caseta.add_child(_caseta_area)

	# ── 3. BODEGA DRIVE-THROUGH DE ALQUILER DE TRÁILER (COSTADO OESTE) ────
	# Carril recto 100% despejado adelante y atrás para enganchar el tráiler sin maniobras incómodas
	_pos_bodega_local = Vector3(-hw + 6.8, 0.0, 4.0)
	if not _es_fantasma:
		var z_alq := Node3D.new()
		z_alq.name = "BodegaAlquilerTrailer"
		z_alq.position = _pos_bodega_local
		_cont_visual.add_child(z_alq)
		_agregar_colision_caja(z_alq, "BodegaMuroOeste_Col", Vector3(0.55, 5.6, 15.6), Vector3(-3.95, 2.8, 0.0))
		_agregar_colision_caja(z_alq, "BodegaColumnaPatioN_Col", Vector3(0.40, 5.6, 0.40), Vector3(4.18, 2.8, -7.4))
		_agregar_colision_caja(z_alq, "BodegaColumnaPatioS_Col", Vector3(0.40, 5.6, 0.40), Vector3(4.18, 2.8,  7.4))
		if ResourceLoader.exists(RUTA_BODEGA_GLB):
			var ps_bod := load(RUTA_BODEGA_GLB) as PackedScene
			if ps_bod:
				var m_bod := ps_bod.instantiate() as Node3D
				m_bod.name = "ModeloBodega"
				z_alq.add_child(m_bod)
		else:
			_caja(z_alq, "Techado", Vector3(8.4, 0.30, 16.0), Vector3(0, 5.6, 0), mat_caseta)
		var lbl_b := Label3D.new()
		lbl_b.text = "ALQUILER DE TRÁILER\n(PASO RECTO)"
		lbl_b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl_b.font_size = 44
		lbl_b.modulate = Color(0.35, 0.85, 0.98)
		lbl_b.position = Vector3(0, 6.8, 0)
		z_alq.add_child(lbl_b)

		var za_scr := preload("res://mundo/editor_mapas/ZonaAlquilerTrailer.gd").new()
		za_scr.name = "ZonaAlquilerTrailer"
		za_scr.position = Vector3(7.4, 0.0, 2.5)
		za_scr.set("offset_spawn_local", Vector3(-7.4, 0.0, -2.5))
		z_alq.add_child(za_scr)

		var mat_pad_alq := _mat_std(Color(0.18, 0.78, 0.92, 0.28), 0.4, 0.1, true, Color(0.16, 0.72, 0.90), 0.45)
		_caja(z_alq, "PadAlquiler", Vector3(4.6, 0.02, 7.2), Vector3(7.4, 0.015, 2.5), mat_pad_alq)
		var lbl_pad := Label3D.new()
		lbl_pad.text = "ESTACIONA AQUÍ\nPARA ALQUILAR"
		lbl_pad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl_pad.font_size = 34
		lbl_pad.modulate = Color(0.35, 0.90, 1.0)
		lbl_pad.position = Vector3(7.4, 2.3, 2.5)
		z_alq.add_child(lbl_pad)

	# ── 4. BAHÍAS DE CARGA AMPLIAS (CENTRO-SUR, ALINEADAS AL PORTÓN) ──────
	# Espacio generoso para entrar derecho, cargar desde el costado con la Reach Stacker y salir cómodo
	var z_bahia := hl - 21.0
	_crear_bahia_carga(Vector3(1.5, 0.0, z_bahia), 0.0, 1)
	if W >= 58.0:
		_crear_bahia_carga(Vector3(12.0, 0.0, z_bahia), 0.0, 2)

	# ── 5. ZONA NORTE DE CONTENEDORES — ROTADOS 90° (EJE ESTE-OESTE) ──────
	# Al estar rotados 90°, la Reach Stacker se acerca de frente (Norte-Sur) por el pasillo
	# central y agarra el contenedor transversalmente sin maniobras forzadas!
	var ps40 := load(RUTA_C40) as PackedScene if ResourceLoader.exists(RUTA_C40) else null
	var ps20 := load(RUTA_C20) as PackedScene if ResourceLoader.exists(RUTA_C20) else null
	var z_norte_ini := -hl + 5.0
	var z_norte_fin := -10.5
	var x_oeste_lim := -hw + 13.5
	var x_este_lim := hw - 6.0

	var fila_z := z_norte_ini
	var idx_fila := 0
	var idx_c := 0
	while fila_z <= z_norte_fin:
		var usar_40 := (idx_fila % 2 == 0)
		var largo_c := 12.192 if usar_40 else 6.058
		var paso_x := largo_c + 2.4
		var x_cur := x_oeste_lim + largo_c * 0.5
		while x_cur + largo_c * 0.5 <= x_este_lim:
			var ps_sel: PackedScene = ps40 if (usar_40 and ps40) else ps20
			if not ps_sel:
				break
			var c_base := ps_sel.instantiate() as Node3D
			c_base.position = Vector3(x_cur, 0.0, fila_z)
			c_base.rotation_degrees.y = 90.0 # ROTADOS 90 GRADOS!
			_asegurar_colision_contenedor(c_base)
			_cont_visual.add_child(c_base)
			_aplicar_color_contenedor(c_base, COLORES_CONTENEDORES[idx_c % COLORES_CONTENEDORES.size()])
			_contenedores_patio.append(c_base)
			_pila_origenes.append(c_base.position)
			idx_c += 1

			# Segundo nivel en filas traseras para realismo portuario
			if idx_fila == 0 and (idx_c % 2 == 0):
				var c_top := ps_sel.instantiate() as Node3D
				c_top.position = Vector3(x_cur, 2.591, fila_z)
				c_top.rotation_degrees.y = 90.0
				_asegurar_colision_contenedor(c_top)
				_cont_visual.add_child(c_top)
				_aplicar_color_contenedor(c_top, COLORES_CONTENEDORES[(idx_c + 2) % COLORES_CONTENEDORES.size()])
				c_base.set_meta("bloqueado_arriba", true)
				c_top.set_meta("contenedor_debajo", c_base)
				_contenedores_patio.append(c_top)
				idx_c += 1

			x_cur += paso_x
		fila_z += 5.4 # Pasillo cómodo entre hileras de contenedores
		idx_fila += 1

	# ── 6. POSICIONES DE GRÚAS REACH STACKER (SOLO EN JUEGO Y POR PROXIMIDAD) ─
	# En el Editor de Mapas NO se instancian grúas; en juego solo aparecen cuando el jugador está cerca.
	var num_gruas := 2 if W >= 58.0 else 1
	for gi in range(num_gruas):
		var home_g := Vector3(hw - 7.5, 0.35, -1.5 + float(gi) * 12.0)
		_gruas_homes.append(home_g)
	_timer_prox_gruas = 0.75 # Evaluar proximidad en el primer tick de juego


func _asegurar_colision_contenedor(cont: Node3D) -> void:
	if cont is StaticBody3D:
		var sb := cont as StaticBody3D
		sb.collision_layer = 1
		sb.collision_mask = 1
	if not cont.is_in_group("contenedores"):
		cont.add_to_group("contenedores")
	# Culling por distancia para que las pilas lejanas no consuman draw calls
	var pila: Array[Node] = [cont]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).visibility_range_end = 220.0
		for h in n.get_children():
			pila.append(h)


func _crear_bahia_carga(pos: Vector3, rot_y: float, num_bahia: int) -> void:
	var marco := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.4, 15.0)
	marco.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.88, 0.68, 0.28, 0.26)
	mat.emission_enabled = true
	mat.emission = Color(0.88, 0.68, 0.28)
	mat.emission_energy_multiplier = 0.55
	marco.material_override = mat
	marco.position = pos + Vector3(0, 0.025, 0)
	marco.rotation.y = rot_y
	_cont_visual.add_child(marco)

	var lbl := Label3D.new()
	lbl.text = "BAHÍA DE CARGA %d" % num_bahia
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 36
	lbl.modulate = Color(0.95, 0.78, 0.30)
	lbl.position = pos + Vector3(0, 2.8, -7.8)
	_cont_visual.add_child(lbl)

	_bahias.append({"pos": pos, "rot_y": rot_y, "marco": marco, "mat": mat})


func _crear_reach_stacker_vehiculo(idx: int, home: Vector3) -> void:
	var rs_scr := load(RUTA_REACH_SCRIPT)
	if not rs_scr:
		return
	var rs: ReachStackerVehiculo = rs_scr.new() as ReachStackerVehiculo
	rs.name = "ReachStacker_%d" % idx
	rs.position = home
	rs.rotation_degrees.y = 90.0 # Mirando hacia el patio (Oeste)
	rs.empresa_ref = self
	rs.indice_grua = idx
	rs.home_local = home
	if _es_fantasma:
		rs.freeze = true
		rs.modo_automatico = true
	_cont_visual.add_child(rs)
	rs.jugador_subio.connect(_on_grua_jugador_subio)
	rs.jugador_bajo.connect(_on_grua_jugador_bajo)
	rs.contenedor_agarrado.connect(_on_grua_contenedor_agarrado)
	rs.contenedor_soltado.connect(_on_grua_contenedor_soltado)
	_gruas.append(rs)


func _process(delta: float) -> void:
	_t_anim += delta
	if is_instance_valid(_icono_3d_caseta):
		_icono_3d_caseta.position.y = 4.35 + sin(_t_anim * 2.4) * 0.22
		_icono_3d_caseta.rotation.y = _t_anim * 0.85

	if _es_fantasma:
		return

	# Streaming de grúas Reach Stacker: desactivadas en EditorMapas y activas solo cerca del jugador en juego
	_timer_prox_gruas += delta
	if _timer_prox_gruas >= 0.75:
		_timer_prox_gruas = 0.0
		_actualizar_streaming_gruas()

	if _en_editor_sin_prueba():
		return

	if _estado == EstadoCarga.ESPERANDO_TRAILER:
		_buscar_trailer_portacontenedores()
		if is_instance_valid(_trailer_actual):
			_iniciar_siguiente_entrega()
	elif _estado == EstadoCarga.ESPERANDO_MODO_CARGA:
		if _trailer_en_bahia(_bahia_activa) and is_instance_valid(_panel_modo_carga) and not _panel_modo_carga.visible:
			_mostrar_modal_animado(_panel_modo_carga)
	elif _estado == EstadoCarga.ESPERANDO_DESPEJAR_BAHIA:
		if not _trailer_en_bahia(_bahia_activa):
			_iniciar_siguiente_entrega()
	elif _estado == EstadoCarga.ESPERANDO_ALINEACION:
		_evaluar_alineacion_trailer()
	elif _estado == EstadoCarga.EN_RUTA_DESCARGA:
		_actualizar_en_ruta_descarga()
	elif _estado == EstadoCarga.DESCARGANDO_CARRETERA:
		_actualizar_descarga_carretera()
	elif _estado == EstadoCarga.DEVOLVER_TRAILER:
		_actualizar_devolver_trailer()

	if is_instance_valid(_marcador_obj_grua) and _marcador_obj_grua.visible:
		_marcador_obj_grua.rotation.y += delta * 1.8

	_verificar_advertencia_seguros_al_conducir()


# ── NOTIFICACIONES OFICIALES (NotificationManager / CelularUI) ──────────────

func _actualizar_streaming_gruas() -> void:
	if _en_editor_sin_prueba():
		if not _gruas.is_empty():
			_liberar_gruas_inactivas(true)
		return

	var ref_pos := Vector3.INF
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if is_instance_valid(cam):
		ref_pos = cam.global_position
	elif get_tree():
		var jug := get_tree().get_first_node_in_group("jugador") as Node3D
		if is_instance_valid(jug):
			ref_pos = jug.global_position

	if ref_pos == Vector3.INF:
		return

	var dist := global_position.distance_to(ref_pos)
	if dist <= DIST_SPAWN_GRUAS:
		if _gruas.is_empty() and is_instance_valid(_cont_visual):
			for gi in range(_gruas_homes.size()):
				_crear_reach_stacker_vehiculo(gi, _gruas_homes[gi])
	elif dist >= DIST_DESPAWN_GRUAS and _estado == EstadoCarga.INACTIVO:
		if not _gruas.is_empty():
			_liberar_gruas_inactivas(false)


func _liberar_gruas_inactivas(forzar: bool) -> void:
	var i := _gruas.size() - 1
	while i >= 0:
		var rs := _gruas[i]
		if not is_instance_valid(rs):
			_gruas.remove_at(i)
		elif forzar or (not rs.activo and not rs.modo_automatico):
			rs.queue_free()
			_gruas.remove_at(i)
		i -= 1


func _notificar(msg: String, tipo: String = "info") -> void:
	if has_node("/root/NotificationManager"):
		var nm := get_node("/root/NotificationManager")
		if tipo == "exito" and nm.has_method("notificar_exito"):
			nm.call("notificar_exito", msg)
			return
		elif tipo == "alerta" and nm.has_method("notificar_error"):
			nm.call("notificar_error", msg)
			return
		elif nm.has_method("notificar_info"):
			nm.call("notificar_info", msg)
			return
		elif nm.has_method("notificar_exito"):
			nm.call("notificar_exito", msg)
			return

	var cel: Node = null
	if get_tree():
		cel = get_tree().get_first_node_in_group("celular_ui")
		if not cel:
			cel = get_tree().get_first_node_in_group("celular")
	if not cel and has_node("/root/CelularUI"):
		cel = get_node("/root/CelularUI")
	if cel and cel.has_method("notificar"):
		cel.call("notificar", msg, tipo)
		return
	print("[EmpresaContenedores] ", msg)


# ── INTERACCIÓN EN CASETA Y UI AUTOMOTIVE GLASSMORPHISM ─────────────────────

func _on_caseta_entered(body: Node3D) -> void:
	if body and body.is_in_group("jugador") and _es_entidad_local(body):
		_jugador_en_caseta = true
		_abrir_panel_contratos()


func _on_caseta_exited(body: Node3D) -> void:
	if body and body.is_in_group("jugador") and _es_entidad_local(body):
		_jugador_en_caseta = false
		if is_instance_valid(_panel_contrato):
			_panel_contrato.visible = false


func _asegurar_ui() -> void:
	if is_instance_valid(_ui_layer):
		return
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UIEmpresaContenedores"
	_ui_layer.layer = 18
	add_child(_ui_layer)

	var fuente_mod: Font = load(FUENTE_MOD) if ResourceLoader.exists(FUENTE_MOD) else null

	# ── 1. MODAL DE CONTRATOS (AUTOMOTIVE GLASSMORPHISM 1120x680) ─────────
	_panel_contrato = PanelContainer.new()
	_panel_contrato.visible = false
	_panel_contrato.set_anchors_preset(Control.PRESET_CENTER)
	_panel_contrato.custom_minimum_size = Vector2(1120, 680)
	_panel_contrato.offset_left = -560; _panel_contrato.offset_top = -340
	_panel_contrato.offset_right = 560; _panel_contrato.offset_bottom = 340
	_estilar_glass(_panel_contrato, C_BG_GLASS, C_BORDER_FROST, 16, 28)
	_ui_layer.add_child(_panel_contrato)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	_panel_contrato.add_child(vb)

	# Header
	var hb_head := HBoxContainer.new()
	vb.add_child(hb_head)

	var vb_tit := VBoxContainer.new()
	vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_tit.add_theme_constant_override("separation", 4)
	hb_head.add_child(vb_tit)

	var lbl_kicker := Label.new()
	lbl_kicker.text = "TERMINAL PORTUARIA  •  DESPACHO LOGÍSTICO"
	lbl_kicker.add_theme_font_size_override("font_size", 16)
	lbl_kicker.add_theme_color_override("font_color", C_AMBER)
	if fuente_mod: lbl_kicker.add_theme_font_override("font", fuente_mod)
	vb_tit.add_child(lbl_kicker)

	var tit := Label.new()
	tit.text = "SOLICITAR CONTRATO DE CONTENEDORES"
	tit.add_theme_font_size_override("font_size", 36)
	tit.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	if fuente_mod: tit.add_theme_font_override("font", fuente_mod)
	vb_tit.add_child(tit)

	var btn_x := Button.new()
	btn_x.text = "CERRAR"
	btn_x.custom_minimum_size = Vector2(150, 56)
	btn_x.add_theme_font_size_override("font_size", 22)
	if fuente_mod: btn_x.add_theme_font_override("font", fuente_mod)
	_estilar_btn(btn_x, Color(0.24, 0.11, 0.11, 0.90), C_CRIMSON, true)
	btn_x.pressed.connect(func(): _panel_contrato.visible = false)
	hb_head.add_child(btn_x)

	var sep := HSeparator.new()
	var sb_sep := StyleBoxFlat.new()
	sb_sep.bg_color = Color(0.78, 0.81, 0.85, 0.14)
	sb_sep.content_margin_top = 1
	sep.add_theme_stylebox_override("separator", sb_sep)
	vb.add_child(sep)

	var sub := Label.new()
	sub.text = "Selecciona el tipo de carga. Requiere tráiler Portacontenedores (disponible en la bodega abierta del patio)."
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", C_TEXT_MUTED)
	vb.add_child(sub)

	# 3 Tarjetas de contrato lado a lado
	var hb_cards := HBoxContainer.new()
	hb_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb_cards.add_theme_constant_override("separation", 18)
	vb.add_child(hb_cards)

	var contratos := [
		{
			"tipo": "1x20",
			"badge": "20 FT  •  ESTÁNDAR",
			"titulo": "1 × CONTENEDOR 20ft",
			"marca": "SIEMPREVERDE",
			"peso": "22.5 Toneladas",
			"pago": "$150.000+",
			"desc": "Flete ágil ideal para rutas rápidas y maniobras urbanas.",
		},
		{
			"tipo": "2x20",
			"badge": "2 × 20 FT  •  DOBLE CARGA",
			"titulo": "2 × CONTENEDORES 20ft",
			"marca": "SIEMPREVERDE DOBLE",
			"peso": "45.0 Toneladas",
			"pago": "$260.000+",
			"desc": "Máxima rentabilidad cargando dos módulos en chasis.",
		},
		{
			"tipo": "1x40",
			"badge": "40 FT  •  CARGA PESADA",
			"titulo": "1 × CONTENEDOR 40ft",
			"marca": "NORMAR HIGH CUBE",
			"peso": "28.5 Toneladas",
			"pago": "$230.000+",
			"desc": "Contenedor marítimo completo de larga distancia.",
		},
	]

	for c in contratos:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_estilar_glass(card, C_SURFACE_CARD, C_BORDER_FROST, 14, 20)
		hb_cards.add_child(card)

		var vbc := VBoxContainer.new()
		vbc.add_theme_constant_override("separation", 12)
		card.add_child(vbc)

		var bdg := Label.new()
		bdg.text = c["badge"]
		bdg.add_theme_font_size_override("font_size", 15)
		bdg.add_theme_color_override("font_color", C_AMBER)
		if fuente_mod: bdg.add_theme_font_override("font", fuente_mod)
		vbc.add_child(bdg)

		var t_c := Label.new()
		t_c.text = c["titulo"]
		t_c.add_theme_font_size_override("font_size", 26)
		t_c.add_theme_color_override("font_color", C_TEXT_PRIMARY)
		if fuente_mod: t_c.add_theme_font_override("font", fuente_mod)
		vbc.add_child(t_c)

		var m_c := Label.new()
		m_c.text = "%s  •  %s" % [c["marca"], c["peso"]]
		m_c.add_theme_font_size_override("font_size", 18)
		m_c.add_theme_color_override("font_color", C_TEXT_MUTED)
		vbc.add_child(m_c)

		var d_c := Label.new()
		d_c.text = c["desc"]
		d_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d_c.add_theme_font_size_override("font_size", 19)
		d_c.add_theme_color_override("font_color", Color(0.76, 0.80, 0.85))
		vbc.add_child(d_c)

		var p_c := Label.new()
		p_c.text = "TARIFA EST.: %s" % c["pago"]
		p_c.add_theme_font_size_override("font_size", 22)
		p_c.add_theme_color_override("font_color", C_AMBER)
		if fuente_mod: p_c.add_theme_font_override("font", fuente_mod)
		vbc.add_child(p_c)

		var btn_ac := Button.new()
		btn_ac.text = "ACEPTAR CONTRATO"
		btn_ac.custom_minimum_size = Vector2(0, 72)
		btn_ac.add_theme_font_size_override("font_size", 22)
		if fuente_mod: btn_ac.add_theme_font_override("font", fuente_mod)
		_estilar_btn(btn_ac, Color(0.14, 0.16, 0.20, 0.90), C_AMBER, false)
		var tipo_c: String = c["tipo"]
		btn_ac.pressed.connect(func(): _aceptar_contrato(tipo_c))
		vbc.add_child(btn_ac)

	# ── 2. MODAL DE MÉTODO DE CARGA (AUTOMOTIVE GLASSMORPHISM 1100x680) ───
	_panel_modo_carga = PanelContainer.new()
	_panel_modo_carga.visible = false
	_panel_modo_carga.set_anchors_preset(Control.PRESET_CENTER)
	_panel_modo_carga.custom_minimum_size = Vector2(1100, 680)
	_panel_modo_carga.offset_left = -550; _panel_modo_carga.offset_top = -340
	_panel_modo_carga.offset_right = 550; _panel_modo_carga.offset_bottom = 340
	_estilar_glass(_panel_modo_carga, C_BG_GLASS, C_BORDER_FROST, 16, 28)
	_ui_layer.add_child(_panel_modo_carga)

	var vbm := VBoxContainer.new()
	vbm.add_theme_constant_override("separation", 20)
	_panel_modo_carga.add_child(vbm)

	var hb_mh := HBoxContainer.new()
	vbm.add_child(hb_mh)

	var vb_mt := VBoxContainer.new()
	vb_mt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_mh.add_child(vb_mt)

	var k_mod := Label.new()
	k_mod.text = "OPERACIÓN DE PATIO  •  REACH STACKER"
	k_mod.add_theme_font_size_override("font_size", 16)
	k_mod.add_theme_color_override("font_color", C_AMBER)
	if fuente_mod: k_mod.add_theme_font_override("font", fuente_mod)
	vb_mt.add_child(k_mod)

	var t_mod := Label.new()
	t_mod.text = "SELECCIONA EL MODO DE CARGA"
	t_mod.add_theme_font_size_override("font_size", 36)
	t_mod.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	if fuente_mod: t_mod.add_theme_font_override("font", fuente_mod)
	vb_mt.add_child(t_mod)

	var btn_cerrar_m := Button.new()
	btn_cerrar_m.text = "CERRAR"
	btn_cerrar_m.custom_minimum_size = Vector2(140, 54)
	btn_cerrar_m.add_theme_font_size_override("font_size", 20)
	if fuente_mod: btn_cerrar_m.add_theme_font_override("font", fuente_mod)
	_estilar_btn(btn_cerrar_m, Color(0.24, 0.11, 0.11, 0.90), C_CRIMSON, true)
	btn_cerrar_m.pressed.connect(func(): _panel_modo_carga.visible = false)
	hb_mh.add_child(btn_cerrar_m)

	var d_mod := Label.new()
	d_mod.text = "Elige si prefieres operar manualmente la Reach Stacker o solicitar asistencia automática."
	d_mod.add_theme_font_size_override("font_size", 20)
	d_mod.add_theme_color_override("font_color", C_TEXT_MUTED)
	vbm.add_child(d_mod)

	var hb_op := HBoxContainer.new()
	hb_op.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb_op.add_theme_constant_override("separation", 22)
	vbm.add_child(hb_op)

	# Tarjeta Manual (Recomendada — Acento Ámbar)
	var card_man := PanelContainer.new()
	card_man.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_man.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estilar_glass(card_man, C_SURFACE_CARD, C_AMBER, 14, 24)
	hb_op.add_child(card_man)

	var vb_cm := VBoxContainer.new()
	vb_cm.add_theme_constant_override("separation", 14)
	card_man.add_child(vb_cm)

	var l_m1 := Label.new()
	l_m1.text = "EXPERIENCIA REALISTA  •  GRATIS"
	l_m1.add_theme_font_size_override("font_size", 16)
	l_m1.add_theme_color_override("font_color", C_AMBER)
	if fuente_mod: l_m1.add_theme_font_override("font", fuente_mod)
	vb_cm.add_child(l_m1)

	var l_m2 := Label.new()
	l_m2.text = "CARGA MANUAL (GRÚA)"
	l_m2.add_theme_font_size_override("font_size", 30)
	l_m2.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	if fuente_mod: l_m2.add_theme_font_override("font", fuente_mod)
	vb_cm.add_child(l_m2)

	var l_m3 := Label.new()
	l_m3.text = "• Bájate del camión y camina hasta la Reach Stacker.\n• Súbete a la cabina, conduce hasta la pila y alinea el gancho.\n• Aprieta el contenedor manualmente y colócalo sobre el tráiler."
	l_m3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_m3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_m3.add_theme_font_size_override("font_size", 21)
	l_m3.add_theme_color_override("font_color", Color(0.80, 0.84, 0.88))
	vb_cm.add_child(l_m3)

	var btn_man := Button.new()
	btn_man.text = "ACTIVAR MODO MANUAL"
	btn_man.custom_minimum_size = Vector2(0, 78)
	btn_man.add_theme_font_size_override("font_size", 24)
	if fuente_mod: btn_man.add_theme_font_override("font", fuente_mod)
	_estilar_btn(btn_man, Color(0.20, 0.16, 0.08, 0.94), C_AMBER, false)
	btn_man.pressed.connect(_iniciar_carga_manual_grua)
	vb_cm.add_child(btn_man)

	# Tarjeta Automática (Ver Anuncio)
	var card_auto := PanelContainer.new()
	card_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_auto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estilar_glass(card_auto, C_SURFACE_CARD, C_BORDER_FROST, 14, 24)
	hb_op.add_child(card_auto)

	var vb_ca := VBoxContainer.new()
	vb_ca.add_theme_constant_override("separation", 14)
	card_auto.add_child(vb_ca)

	var l_a1 := Label.new()
	l_a1.text = "ASISTENCIA DE OPERADOR  •  ANUNCIO"
	l_a1.add_theme_font_size_override("font_size", 16)
	l_a1.add_theme_color_override("font_color", C_TEXT_MUTED)
	if fuente_mod: l_a1.add_theme_font_override("font", fuente_mod)
	vb_ca.add_child(l_a1)

	var l_a2 := Label.new()
	l_a2.text = "CARGA AUTOMÁTICA"
	l_a2.add_theme_font_size_override("font_size", 30)
	l_a2.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	if fuente_mod: l_a2.add_theme_font_override("font", fuente_mod)
	vb_ca.add_child(l_a2)

	var l_a3 := Label.new()
	l_a3.text = "• Un operador del patio conduce la Reach Stacker por ti.\n• Solo alinea tu tráiler en la bahía marcada y confirma la descarga.\n• Requiere ver un anuncio corto para activar la asistencia."
	l_a3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_a3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_a3.add_theme_font_size_override("font_size", 21)
	l_a3.add_theme_color_override("font_color", Color(0.76, 0.80, 0.85))
	vb_ca.add_child(l_a3)

	var btn_auto := Button.new()
	btn_auto.text = "VER ANUNCIO Y CARGAR"
	btn_auto.custom_minimum_size = Vector2(0, 78)
	btn_auto.add_theme_font_size_override("font_size", 24)
	if fuente_mod: btn_auto.add_theme_font_override("font", fuente_mod)
	_estilar_btn(btn_auto, C_SURFACE_ELEV, C_BORDER_FROST, false)
	btn_auto.pressed.connect(_on_elegir_carga_automatica)
	vb_ca.add_child(btn_auto)

	# ── 3. BARRA CONTEXTUAL INFERIOR (SOLO CUANDO HAY ACCIÓN DIRECTA) ─────
	_barra_accion_ctx = PanelContainer.new()
	_barra_accion_ctx.visible = false
	_barra_accion_ctx.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_barra_accion_ctx.offset_left = -260; _barra_accion_ctx.offset_right = 260
	_barra_accion_ctx.offset_top = -150; _barra_accion_ctx.offset_bottom = -42
	_estilar_glass(_barra_accion_ctx, Color(0.06, 0.07, 0.08, 0.88), C_BORDER_FROST, 12, 14)
	_ui_layer.add_child(_barra_accion_ctx)

	var vbc_ctx := VBoxContainer.new()
	vbc_ctx.add_theme_constant_override("separation", 8)
	_barra_accion_ctx.add_child(vbc_ctx)

	_barra_alineacion = ProgressBar.new()
	_barra_alineacion.min_value = 0.0
	_barra_alineacion.max_value = 100.0
	_barra_alineacion.custom_minimum_size = Vector2(0, 14)
	_barra_alineacion.visible = false
	vbc_ctx.add_child(_barra_alineacion)

	_btn_bajar_cont = Button.new()
	_btn_bajar_cont.text = "BAJAR CONTENEDOR"
	_btn_bajar_cont.visible = false
	_btn_bajar_cont.custom_minimum_size = Vector2(0, 62)
	_btn_bajar_cont.add_theme_font_size_override("font_size", 22)
	if fuente_mod: _btn_bajar_cont.add_theme_font_override("font", fuente_mod)
	_estilar_btn(_btn_bajar_cont, Color(0.14, 0.34, 0.18, 0.94), Color(0.32, 0.85, 0.45, 0.95), false)
	_btn_bajar_cont.pressed.connect(_on_bajar_contenedor_pressed)
	vbc_ctx.add_child(_btn_bajar_cont)

	_btn_descargar_ruta = Button.new()
	_btn_descargar_ruta.text = "DESCARGAR CONTENEDOR"
	_btn_descargar_ruta.visible = false
	_btn_descargar_ruta.custom_minimum_size = Vector2(0, 62)
	_btn_descargar_ruta.add_theme_font_size_override("font_size", 22)
	if fuente_mod: _btn_descargar_ruta.add_theme_font_override("font", fuente_mod)
	_estilar_btn(_btn_descargar_ruta, Color(0.14, 0.34, 0.18, 0.94), Color(0.32, 0.85, 0.45, 0.95), false)
	_btn_descargar_ruta.pressed.connect(_on_descargar_en_ruta_pressed)
	vbc_ctx.add_child(_btn_descargar_ruta)

	_btn_devolver_trailer = Button.new()
	_btn_devolver_trailer.text = "DEVOLVER TRÁILER Y COBRAR"
	_btn_devolver_trailer.visible = false
	_btn_devolver_trailer.custom_minimum_size = Vector2(0, 62)
	_btn_devolver_trailer.add_theme_font_size_override("font_size", 22)
	if fuente_mod: _btn_devolver_trailer.add_theme_font_override("font", fuente_mod)
	_estilar_btn(_btn_devolver_trailer, Color(0.22, 0.17, 0.08, 0.95), C_AMBER, false)
	_btn_devolver_trailer.pressed.connect(_on_devolver_trailer_pressed)
	vbc_ctx.add_child(_btn_devolver_trailer)


func _mostrar_modal_animado(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	panel.visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _abrir_panel_contratos() -> void:
	_asegurar_ui()
	_mostrar_modal_animado(_panel_contrato)


func _aceptar_contrato(tipo: String) -> void:
	_modo_recepcion = false
	_tipo_contrato = tipo
	_uso_carga_manual = false
	_contenedores_pendientes = 2 if tipo == "2x20" else 1
	_indice_actual = 0
	_limpiar_seguros_activos()
	_contenedores_en_trailer.clear()
	_alerta_salida_emitida = false
	if is_instance_valid(_cp_descarga):
		_cp_descarga.queue_free()
	_panel_contrato.visible = false

	_buscar_trailer_portacontenedores()
	if not is_instance_valid(_trailer_actual):
		_estado = EstadoCarga.ESPERANDO_TRAILER
		_notificar("Contrato aceptado (%s). Alquila un tráiler Portacontenedores en la bodega abierta y engánchalo." % tipo, "info")
	else:
		_notificar("Contrato aceptado (%s). Estaciona el tráiler en la Bahía de Carga 1." % tipo, "exito")
		_iniciar_siguiente_entrega()


func _buscar_trailer_portacontenedores() -> void:
	if not get_tree():
		return
	var respaldo: Node3D = null
	for tr in get_tree().get_nodes_in_group("trailers"):
		if tr is Node3D and tr.scene_file_path.contains("Portacontenedores"):
			if _es_entidad_local(tr):
				_trailer_actual = tr as Node3D
				return
			if not respaldo:
				respaldo = tr as Node3D
	if not multiplayer.has_multiplayer_peer():
		_trailer_actual = respaldo


func _iniciar_siguiente_entrega() -> void:
	_ocultar_barra_ctx()
	if is_instance_valid(_panel_modo_carga):
		_panel_modo_carga.visible = false
	if _indice_actual == 1 and _bahias.size() > 1:
		_bahia_activa = 1
	elif _indice_actual == 1 and _bahias.size() == 1 and _trailer_en_bahia(0):
		_estado = EstadoCarga.ESPERANDO_DESPEJAR_BAHIA
		_notificar("Mueve el tráiler fuera de la bahía para preparar el 2° contenedor.", "info")
		return
	else:
		_bahia_activa = 0
	_estado = EstadoCarga.ESPERANDO_MODO_CARGA
	if _trailer_en_bahia(_bahia_activa) and is_instance_valid(_panel_modo_carga):
		_mostrar_modal_animado(_panel_modo_carga)
	else:
		_notificar("Estaciona el tráiler en la Bahía %d para elegir Carga Manual o Automática." % [_bahia_activa + 1], "info")


func _trailer_en_bahia(idx_bahia: int) -> bool:
	if not is_instance_valid(_trailer_actual) or idx_bahia >= _bahias.size():
		return false
	var p_b := to_global(_bahias[idx_bahia]["pos"] as Vector3)
	return _trailer_actual.global_position.distance_to(p_b) < 8.0


# ── MODO MANUAL: EL JUGADOR BAJA DEL CAMIÓN Y SUBE A LA GRÚA A PIE ──────────

func _iniciar_carga_manual_grua() -> void:
	if is_instance_valid(_panel_modo_carga):
		_panel_modo_carga.visible = false
	_uso_carga_manual = true
	_estado = EstadoCarga.CARGA_MANUAL_GRUA

	if _modo_recepcion and is_instance_valid(_trailer_actual):
		var slot := obtener_slot_trailer_activo()
		if not slot.is_empty():
			_actualizar_marcador_grua((slot["pos_global"] as Vector3) + Vector3(0, 3.8, 0), Color(0.22, 0.85, 0.96))
		_notificar("Descarga manual activa: bájate del camión, camina a la Reach Stacker y súbete para descargar.", "exito")
	else:
		var cont_obj := _buscar_contenedor_libre_para_contrato()
		if is_instance_valid(cont_obj):
			_actualizar_marcador_grua(cont_obj.global_position + Vector3(0, 4.2, 0), Color(0.95, 0.72, 0.16))
		_notificar("Carga manual activa: bájate del camión, camina hasta la Reach Stacker y súbete para cargar.", "exito")


func _buscar_contenedor_libre_para_contrato() -> Node3D:
	var busca_40 := (_tipo_contrato == "1x40")
	var mejor_match: Node3D = null
	var mejor_z_match := -INF
	var mejor_respaldo: Node3D = null
	var mejor_z_respaldo := -INF

	for c in _contenedores_patio:
		if not is_instance_valid(c):
			continue
		if _contenedores_en_trailer.has(c):
			continue
		if c.get_meta("bloqueado_arriba", false) or c.get_meta("asegurado_trailer", false):
			continue
		# Preferir siempre los contenedores MÁS AFUERA (mayor Z = fila frontal junto al pasillo central)
		var loc_z := to_local(c.global_position).z
		var es_40 := str(c.get_meta("tipo", "")).contains("40") or c.scene_file_path.contains("40")
		if es_40 == busca_40:
			if loc_z > mejor_z_match:
				mejor_z_match = loc_z
				mejor_match = c
		else:
			if loc_z > mejor_z_respaldo:
				mejor_z_respaldo = loc_z
				mejor_respaldo = c

	return mejor_match if is_instance_valid(mejor_match) else mejor_respaldo


func obtener_slot_trailer_activo() -> Dictionary:
	if not is_instance_valid(_trailer_actual):
		return {}
	var anchor := _trailer_actual.find_child(_obtener_anchor_objetivo_name(), true, false) as Marker3D
	var pos_loc := anchor.position if anchor else Vector3(0.0, 1.48, 0.0)
	var pos_glb := anchor.global_position if anchor else _trailer_actual.to_global(pos_loc)
	return {"trailer": _trailer_actual, "pos_local": pos_loc, "pos_global": pos_glb}


func _on_grua_jugador_subio(_grua: ReachStackerVehiculo) -> void:
	if _estado == EstadoCarga.CARGA_MANUAL_GRUA:
		if _modo_recepcion:
			_notificar("Alinea el gancho sobre el contenedor del tráiler y aprieta para descargarlo en el patio.", "info")
		else:
			_notificar("Conduce al contenedor marcado, alinea el gancho y presiona APRETAR GANCHO.", "info")


func _on_grua_jugador_bajo(_grua: ReachStackerVehiculo) -> void:
	pass


func _on_grua_contenedor_agarrado(_grua: ReachStackerVehiculo, cont: Node3D) -> void:
	# Sacar de la lista del patio para no volver a marcarlo nunca como objetivo
	_contenedores_patio.erase(cont)
	# Si había un contenedor debajo en la pila, desbloquearlo
	var debajo = cont.get_meta("contenedor_debajo", null)
	if is_instance_valid(debajo):
		(debajo as Node3D).set_meta("bloqueado_arriba", false)
		cont.set_meta("contenedor_debajo", null)

	if _estado != EstadoCarga.CARGA_MANUAL_GRUA:
		return
	if _modo_recepcion:
		_contenedores_en_trailer.erase(cont)
		_sincronizar_contenedores_trailer()
		var pila_p := _pila_origenes[0] if not _pila_origenes.is_empty() else Vector3(0, 0, -14.0)
		_actualizar_marcador_grua(to_global(pila_p) + Vector3(0, 4.0, 0), Color(0.20, 0.90, 0.42))
		_notificar("Contenedor levantado. Llévalo al patio y suéltalo en el suelo.", "exito")
	else:
		var slot := obtener_slot_trailer_activo()
		if not slot.is_empty():
			_actualizar_marcador_grua((slot["pos_global"] as Vector3) + Vector3(0, 3.8, 0), Color(0.20, 0.90, 0.42))
		_notificar("Contenedor sujeto. Llévalo sobre tu tráiler, alinéalo y suéltalo.", "exito")


func _on_grua_contenedor_soltado(_grua: ReachStackerVehiculo, cont: Node3D, en_trailer: bool, trailer: Node3D) -> void:
	if _estado != EstadoCarga.CARGA_MANUAL_GRUA:
		return

	if _modo_recepcion and not en_trailer:
		if is_instance_valid(_marcador_obj_grua):
			_marcador_obj_grua.visible = false
		_indice_actual += 1
		if _indice_actual < _contenedores_pendientes:
			_notificar("Contenedor descargado (%d/%d). Toma el siguiente del tráiler." % [_indice_actual, _contenedores_pendientes], "exito")
		else:
			_completar_contrato_y_pagar()
		return

	if not _modo_recepcion and en_trailer and trailer == _trailer_actual:
		_contenedores_patio.erase(cont)
		var ruta_c := cont.scene_file_path if cont.scene_file_path != "" else (RUTA_C40 if _tipo_contrato == "1x40" else RUTA_C20)
		cont.set_meta("ruta_cont", ruta_c)
		cont.set_meta("asegurado_trailer", true)
		_contenedores_en_trailer.append(cont)
		_sincronizar_contenedores_trailer()
		_crear_marcadores_twist_locks(cont.position, ruta_c.contains("40"))

		_indice_actual += 1
		if _indice_actual < _contenedores_pendientes:
			# En contratos de 2 contenedores, seguir directo en la grúa a buscar el 2° (el más afuera!)
			var sig_cont := _buscar_contenedor_libre_para_contrato()
			if is_instance_valid(sig_cont):
				_actualizar_marcador_grua(sig_cont.global_position + Vector3(0, 4.2, 0), Color(0.95, 0.72, 0.16))
			else:
				if is_instance_valid(_marcador_obj_grua):
					_marcador_obj_grua.visible = false
			_notificar("¡Contenedor %d/%d colocado! Ve ahora por el siguiente contenedor marcado (más afuera)." % [_indice_actual, _contenedores_pendientes], "exito")
		else:
			if is_instance_valid(_marcador_obj_grua):
				_marcador_obj_grua.visible = false
			_estado = EstadoCarga.ASEGURANDO_SEGUROS
			_notificar("¡Carga completa! Baja de la grúa y toca los puntos rojos 'BLOQUEAR' en el tráiler.", "exito")


# ── MODO AUTOMÁTICO (ANUNCIO) ───────────────────────────────────────────────

func _on_elegir_carga_automatica() -> void:
	if is_instance_valid(_panel_modo_carga):
		_panel_modo_carga.visible = false
	var ga := get_node_or_null("/root/GestorAnuncios")
	var ejecutar_auto := func():
		if _modo_recepcion:
			_despachar_grua_descarga_auto()
		else:
			_despachar_grua_a_bahia(_bahia_activa)
	if ga and ga.has_method("mostrar_recompensado"):
		_notificar("Reproduciendo anuncio para activar carga automática...", "info")
		ga.recompensa_obtenida.connect(func(_c, _t):
			if _estado == EstadoCarga.ESPERANDO_MODO_CARGA:
				ejecutar_auto.call()
		, CONNECT_ONE_SHOT)
		ga.anuncio_fallido.connect(func(_f, _m):
			if _estado == EstadoCarga.ESPERANDO_MODO_CARGA and is_instance_valid(_panel_modo_carga):
				_notificar("Anuncio cancelado. Puedes elegir Carga Manual gratis.", "alerta")
				_mostrar_modal_animado(_panel_modo_carga)
		, CONNECT_ONE_SHOT)
		ga.mostrar_recompensado()
	else:
		ejecutar_auto.call()


func _despachar_grua_a_bahia(idx_bahia: int) -> void:
	if _gruas.is_empty() or idx_bahia >= _bahias.size():
		return
	_estado = EstadoCarga.GRUA_BUSCANDO
	_notificar("La Reach Stacker está recogiendo el contenedor (%d/%d)..." % [_indice_actual + 1, _contenedores_pendientes], "info")

	var rs: ReachStackerVehiculo = _gruas[idx_bahia % _gruas.size()]
	rs.modo_automatico = true
	rs.freeze = true
	var cont_hold: Node3D = rs.punto_contenedor

	var ruta_cont := RUTA_C40 if _tipo_contrato == "1x40" else RUTA_C20
	var ps_c := load(ruta_cont) as PackedScene if ResourceLoader.exists(ruta_cont) else null
	var origen := _pila_origenes[_indice_actual % max(1, _pila_origenes.size())] if not _pila_origenes.is_empty() else Vector3(0, 0, -14.0)
	var pos_bahia: Vector3 = _bahias[idx_bahia]["pos"]

	if _tween_grua and _tween_grua.is_valid():
		_tween_grua.kill()
	_tween_grua = create_tween()
	_tween_grua.tween_property(rs, "position", origen + Vector3(0, 0.35, 7.2), 2.0).set_trans(Tween.TRANS_SINE)
	_tween_grua.tween_callback(func():
		if ps_c and is_instance_valid(cont_hold):
			var c_inst := ps_c.instantiate() as Node3D
			c_inst.position = Vector3(0, -2.591, 0)
			_desactivar_colision_contenedor(c_inst)
			cont_hold.add_child(c_inst)
	)
	_tween_grua.tween_property(rs, "position", pos_bahia + Vector3(5.8, 0.35, 0.0), 2.2).set_trans(Tween.TRANS_SINE)
	_tween_grua.tween_callback(func():
		_estado = EstadoCarga.ESPERANDO_ALINEACION
		_notificar("Alinea el tráiler en la Bahía %d para bajar el contenedor." % [idx_bahia + 1], "info")
		_barra_accion_ctx.visible = true
		_barra_alineacion.visible = true
	)


func _evaluar_alineacion_trailer() -> void:
	if not is_instance_valid(_trailer_actual) or _bahia_activa >= _bahias.size():
		return
	var anchor := _trailer_actual.find_child(_obtener_anchor_objetivo_name(), true, false) as Marker3D
	var p_trail := anchor.global_position if anchor else _trailer_actual.global_position
	var p_bahia := to_global(_bahias[_bahia_activa]["pos"] as Vector3)
	var dist := Vector2(p_trail.x - p_bahia.x, p_trail.z - p_bahia.z).length()
	_barra_alineacion.value = clampf((1.0 - dist / 5.0) * 100.0, 0.0, 100.0)

	var alineado := dist <= 1.25
	_btn_bajar_cont.visible = alineado
	var mat_b: StandardMaterial3D = _bahias[_bahia_activa]["mat"]
	if mat_b:
		mat_b.albedo_color = Color(0.18, 0.90, 0.35, 0.42) if alineado else Color(0.88, 0.68, 0.28, 0.26)
		mat_b.emission = Color(0.18, 0.90, 0.35) if alineado else Color(0.88, 0.68, 0.28)


func _on_bajar_contenedor_pressed() -> void:
	if _estado != EstadoCarga.ESPERANDO_ALINEACION or not is_instance_valid(_trailer_actual):
		return
	_estado = EstadoCarga.BAJANDO_CONTENEDOR
	_ocultar_barra_ctx()

	var rs: ReachStackerVehiculo = _gruas[_bahia_activa % _gruas.size()]
	var cont_hold: Node3D = rs.punto_contenedor
	var anchor := _trailer_actual.find_child(_obtener_anchor_objetivo_name(), true, false) as Marker3D

	var tw := create_tween()
	tw.tween_property(rs, "boom_ang", 8.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(cont_hold):
			for ch in cont_hold.get_children():
				ch.queue_free()
		var ruta_cont := RUTA_C40 if _tipo_contrato == "1x40" else RUTA_C20
		var ps_c := load(ruta_cont) as PackedScene if ResourceLoader.exists(ruta_cont) else null
		if ps_c and is_instance_valid(_trailer_actual):
			var cont_fijo := ps_c.instantiate() as Node3D
			cont_fijo.position = anchor.position if anchor else Vector3(0, 1.48, 0)
			cont_fijo.set_meta("ruta_cont", ruta_cont)
			cont_fijo.set_meta("asegurado_trailer", true)
			_desactivar_colision_contenedor(cont_fijo)
			_trailer_actual.add_child(cont_fijo)
			_contenedores_en_trailer.append(cont_fijo)
			_sincronizar_contenedores_trailer()
			_crear_marcadores_twist_locks(cont_fijo.position, ruta_cont == RUTA_C40)
			_indice_actual += 1
	)
	tw.tween_property(rs, "boom_ang", 18.0, 0.7)
	tw.tween_property(rs, "position", rs.home_local, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		rs.modo_automatico = false
		rs.freeze = false
		_estado = EstadoCarga.ASEGURANDO_SEGUROS
		_notificar("Contenedor cargado. Bájate y toca los 4 puntos rojos 'BLOQUEAR' en las esquinas.", "exito")
	)


# ── PUNTOS 3D DIEGÉTICOS DE TWIST-LOCK (ROJO "BLOQUEAR" -> VERDE "") ────────

func _crear_marcadores_twist_locks(centro_cont: Vector3, es_40: bool) -> void:
	if not is_instance_valid(_trailer_actual):
		return
	var scr := load(RUTA_TWIST_SCRIPT)
	if not scr:
		return
	var half_l := 5.95 if es_40 else 2.95
	for lx in [-1.24, 1.24]:
		for lz in [-half_l, half_l]:
			var pt: PuntoTwistLock3D = scr.new() as PuntoTwistLock3D
			pt.name = "TwistLock3D_%.1f_%.1f" % [lx, lz]
			pt.position = centro_cont + Vector3(lx, 0.25, lz)
			pt.estado_cambiado.connect(_on_twist_lock_cambiado)
			_trailer_actual.add_child(pt)
			_seguros_activos.append(pt)


func _on_twist_lock_cambiado(_pt: PuntoTwistLock3D, _bloqueado: bool) -> void:
	if _estado == EstadoCarga.ASEGURANDO_SEGUROS:
		var faltan := 0
		for s in _seguros_activos:
			if is_instance_valid(s) and not s.bloqueado:
				faltan += 1
		if faltan == 0:
			if _indice_actual < _contenedores_pendientes:
				_notificar("Contenedor asegurado. Prepara el 2° contenedor.", "exito")
				_iniciar_siguiente_entrega()
			else:
				_notificar("¡Todos los twist-locks asegurados! Ruta de entrega asignada.", "exito")
				_asignar_destino_descarga()
	elif _estado == EstadoCarga.DESCARGANDO_SOLTAR_SEGUROS:
		var puestos := 0
		for s in _seguros_activos:
			if is_instance_valid(s) and s.bloqueado:
				puestos += 1
		if puestos == 0:
			_limpiar_seguros_activos()
			for c in _contenedores_en_trailer:
				if is_instance_valid(c):
					c.set_meta("asegurado_trailer", false)
			if _modo_recepcion:
				_estado = EstadoCarga.ESPERANDO_MODO_CARGA
				_notificar("Twist-locks desbloqueados. Elige Descarga Manual o Automática.", "exito")
				if is_instance_valid(_panel_modo_carga):
					_mostrar_modal_animado(_panel_modo_carga)
			else:
				_estado = EstadoCarga.DESCARGANDO_CARRETERA
				_notificar("Twist-locks desbloqueados. Presiona DESCARGAR CONTENEDOR.", "exito")


func _limpiar_seguros_activos() -> void:
	for s in _seguros_activos:
		if is_instance_valid(s):
			s.queue_free()
	_seguros_activos.clear()


func _verificar_advertencia_seguros_al_conducir() -> void:
	var faltan := 0
	for s in _seguros_activos:
		if is_instance_valid(s) and not s.bloqueado:
			faltan += 1
	if faltan <= 0 or not is_instance_valid(_trailer_actual):
		_alerta_salida_emitida = false
		return
	if _trailer_actual is RigidBody3D and (_trailer_actual as RigidBody3D).linear_velocity.length() > 1.2:
		if not _alerta_salida_emitida:
			_alerta_salida_emitida = true
			_notificar("¡CUIDADO! Llevas %d twist-lock(s) sin bloquear en el contenedor." % faltan, "alerta")


# ── DESTINO, DESCARGA Y DEVOLUCIÓN ──────────────────────────────────────────

func _obtener_anchor_objetivo_name() -> String:
	if _tipo_contrato == "1x40":
		return "PuntoContenedor40"
	return "PuntoContenedor20_Del" if _indice_actual == 0 else "PuntoContenedor20_Tras"


func _ocultar_barra_ctx() -> void:
	if is_instance_valid(_barra_accion_ctx): _barra_accion_ctx.visible = false
	if is_instance_valid(_barra_alineacion): _barra_alineacion.visible = false
	if is_instance_valid(_btn_bajar_cont): _btn_bajar_cont.visible = false
	if is_instance_valid(_btn_descargar_ruta): _btn_descargar_ruta.visible = false
	if is_instance_valid(_btn_devolver_trailer): _btn_devolver_trailer.visible = false


func _actualizar_marcador_grua(pos_global: Vector3, col: Color) -> void:
	if not is_instance_valid(_marcador_obj_grua):
		_marcador_obj_grua = Node3D.new()
		_marcador_obj_grua.name = "MarcadorObjetivoGrua"
		add_child(_marcador_obj_grua)
		var mat_m := _mat_std(col, 0.2, 0.2, false, col, 2.0)
		var cono := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.75; cm.bottom_radius = 0.05; cm.height = 1.6
		cono.mesh = cm
		cono.material_override = mat_m
		_marcador_obj_grua.add_child(cono)
	_marcador_obj_grua.global_position = pos_global
	_marcador_obj_grua.visible = true


func _asignar_destino_descarga() -> void:
	_destino_empresa = _buscar_otra_empresa()
	if is_instance_valid(_destino_empresa):
		_destino_tipo = "EMPRESA"
		_calcular_tarifa_por_km(_destino_empresa.global_position, false)
		_destino_empresa.call("activar_recepcion_descarga", _trailer_actual, _tipo_contrato, _contenedores_pendientes, _contenedores_en_trailer, _seguros_activos, _pago_contrato, _exp_contrato)
		_estado = EstadoCarga.COMPLETADO
		_ocultar_barra_ctx()
		return

	_destino_tipo = "CASA_RUTA"
	var cp := _buscar_checkpoint_casa_en_carretera()
	_destino_pos = cp["pos"]
	_destino_rot_y = float(cp["rot_y"])
	_calcular_tarifa_por_km(_destino_pos, true)
	_crear_checkpoint_3d(_destino_pos, _destino_rot_y, Color(0.20, 0.85, 0.96), "ZONA DE DESCARGA\nENTREGA EN RUTA")
	_estado = EstadoCarga.EN_RUTA_DESCARGA
	_notificar("Ruta: %.2f km • Pago: $%d. Conduce al punto de descarga." % [_dist_ruta_km, _pago_contrato], "exito")


func _calcular_tarifa_por_km(pos_destino: Vector3, incluye_regreso: bool) -> void:
	var dist_recta_km := global_position.distance_to(pos_destino) / 1000.0
	var dist_ida := maxf(0.35, dist_recta_km * 1.35)
	_dist_ruta_km = snappedf(dist_ida * (2.0 if incluye_regreso else 1.0), 0.05)

	var base_fija := 120000.0
	var tarifa_km := 42000.0
	if _tipo_contrato == "1x40":
		base_fija = 185000.0; tarifa_km = 62000.0
	elif _tipo_contrato == "2x20":
		base_fija = 210000.0; tarifa_km = 68000.0

	var bruto := base_fija + (_dist_ruta_km * tarifa_km)
	_pago_base_contrato = int(round(base_fija / 5000.0)) * 5000
	_pago_contrato = int(round(bruto / 5000.0)) * 5000
	_pago_dist_contrato = maxi(0, _pago_contrato - _pago_base_contrato)
	_exp_contrato = int(95.0 + (_dist_ruta_km * 24.0) + (45.0 * float(_contenedores_pendientes)))


func activar_recepcion_descarga(tr: Node3D, tipo: String, pend: int, conts: Array[Node3D], segs: Array[PuntoTwistLock3D], pago: int, exp_v: int) -> void:
	_asegurar_ui()
	_modo_recepcion = true
	_trailer_actual = tr
	_tipo_contrato = tipo
	_contenedores_pendientes = pend
	_indice_actual = 0
	_contenedores_en_trailer = conts.duplicate()
	_seguros_activos = segs.duplicate()
	for s in _seguros_activos:
		if is_instance_valid(s):
			if not s.estado_cambiado.is_connected(_on_twist_lock_cambiado):
				s.estado_cambiado.connect(_on_twist_lock_cambiado)
	_pago_contrato = pago
	_exp_contrato = exp_v
	_bahia_activa = 0
	_estado = EstadoCarga.EN_RUTA_DESCARGA
	_notificar("Terminal destino activa: estaciona el tráiler en la Bahía 1 para descargar.", "info")


func _actualizar_en_ruta_descarga() -> void:
	if not is_instance_valid(_trailer_actual):
		return
	var obj := to_global(_bahias[0]["pos"] as Vector3) if (_modo_recepcion and not _bahias.is_empty()) else _destino_pos
	var d := Vector2(_trailer_actual.global_position.x - obj.x, _trailer_actual.global_position.z - obj.z).length()
	if d <= 7.2:
		_estado = EstadoCarga.DESCARGANDO_SOLTAR_SEGUROS
		for s in _seguros_activos:
			if is_instance_valid(s):
				s.configurar_modo_descarga(true)
		_notificar("Llegaste a destino. Bájate y toca los puntos rojos 'DESBLOQUEAR' en el tráiler.", "exito")


func _despachar_grua_descarga_auto() -> void:
	if _gruas.is_empty():
		_completar_contrato_y_pagar()
		return
	_estado = EstadoCarga.GRUA_BUSCANDO
	_notificar("La Reach Stacker está descargando el contenedor (%d/%d)..." % [_indice_actual + 1, _contenedores_pendientes], "info")
	var rs: ReachStackerVehiculo = _gruas[0]
	rs.modo_automatico = true
	rs.freeze = true
	var cont_hold: Node3D = rs.punto_contenedor
	var pos_bahia: Vector3 = _bahias[0]["pos"]
	var destino_pila := _pila_origenes[0] if not _pila_origenes.is_empty() else Vector3(0, 0, -14.0)
	var ruta_cont := RUTA_C40 if _tipo_contrato == "1x40" else RUTA_C20
	var ps_c := load(ruta_cont) as PackedScene if ResourceLoader.exists(ruta_cont) else null

	var tw := create_tween()
	tw.tween_property(rs, "position", pos_bahia + Vector3(5.8, 0.35, 0.0), 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if not _contenedores_en_trailer.is_empty():
			var c_rem := _contenedores_en_trailer.pop_back() as Node3D
			if is_instance_valid(c_rem): c_rem.queue_free()
			_sincronizar_contenedores_trailer()
		if ps_c and is_instance_valid(cont_hold):
			var c_inst := ps_c.instantiate() as Node3D
			c_inst.position = Vector3(0, -2.591, 0)
			_desactivar_colision_contenedor(c_inst)
			cont_hold.add_child(c_inst)
	)
	tw.tween_property(rs, "position", destino_pila + Vector3(0, 0.35, 7.2), 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(cont_hold):
			for ch in cont_hold.get_children(): ch.queue_free()
	)
	tw.tween_property(rs, "position", rs.home_local, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		rs.modo_automatico = false
		rs.freeze = false
		_indice_actual += 1
		if _indice_actual < _contenedores_pendientes:
			_estado = EstadoCarga.ESPERANDO_MODO_CARGA
			if is_instance_valid(_panel_modo_carga): _mostrar_modal_animado(_panel_modo_carga)
		else:
			_completar_contrato_y_pagar()
	)


func _actualizar_descarga_carretera() -> void:
	if not is_instance_valid(_trailer_actual):
		return
	var d := Vector2(_trailer_actual.global_position.x - _destino_pos.x, _trailer_actual.global_position.z - _destino_pos.z).length()
	var mostrar := (d <= 7.8 and not _contenedores_en_trailer.is_empty())
	_barra_accion_ctx.visible = mostrar
	_btn_descargar_ruta.visible = mostrar


func _on_descargar_en_ruta_pressed() -> void:
	_ocultar_barra_ctx()
	if not _contenedores_en_trailer.is_empty():
		var c_rem := _contenedores_en_trailer.pop_back() as Node3D
		if is_instance_valid(c_rem): c_rem.queue_free()
		_sincronizar_contenedores_trailer()
	if not _contenedores_en_trailer.is_empty():
		_notificar("Primer contenedor descargado. Descarga el segundo contenedor.", "exito")
		return
	_iniciar_devolucion_trailer()


func _iniciar_devolucion_trailer() -> void:
	if is_instance_valid(_cp_descarga):
		_cp_descarga.queue_free()
	var pos_bodega := to_global(_pos_bodega_local)
	_crear_checkpoint_3d(pos_bodega, 0.0, Color(0.95, 0.72, 0.16), "DEVOLVER TRÁILER AQUÍ")
	_estado = EstadoCarga.DEVOLVER_TRAILER
	_notificar("Entrega realizada. Devuelve el tráiler vacío a la Bodega Abierta para cobrar.", "exito")


func _actualizar_devolver_trailer() -> void:
	if not is_instance_valid(_trailer_actual):
		return
	var pos_bodega := to_global(_pos_bodega_local)
	var d := Vector2(_trailer_actual.global_position.x - pos_bodega.x, _trailer_actual.global_position.z - pos_bodega.z).length()
	var mostrar := (d <= 11.0)
	_barra_accion_ctx.visible = mostrar
	_btn_devolver_trailer.visible = mostrar


func _on_devolver_trailer_pressed() -> void:
	_ocultar_barra_ctx()
	if is_instance_valid(_cp_descarga):
		_cp_descarga.queue_free()
	_completar_contrato_y_pagar()


func _completar_contrato_y_pagar() -> void:
	_estado = EstadoCarga.COMPLETADO
	_ocultar_barra_ctx()
	var bono_manual: int = int(round((float(_pago_contrato) * 0.15) / 5000.0)) * 5000 if _uso_carga_manual else 0
	var total_final: int = _pago_contrato + bono_manual
	var exp_final: int = _exp_contrato + (35 if _uso_carga_manual else 0)

	var desc_tipo := "1 × Contenedor 40ft (NORMAR)" if _tipo_contrato == "1x40" else ("2 × Contenedores 20ft (SIEMPREVERDE)" if _tipo_contrato == "2x20" else "1 × Contenedor 20ft (SIEMPREVERDE)")
	var desglose: Array = [
		{"etiqueta": "Tarifa base contrato (%s)" % _tipo_contrato, "valor": float(_pago_base_contrato if _pago_base_contrato > 0 else _pago_contrato)},
	]
	if _pago_dist_contrato > 0:
		desglose.append({"etiqueta": "Distancia recorrida (%.2f km)" % _dist_ruta_km, "valor": float(_pago_dist_contrato)})
	if bono_manual > 0:
		desglose.append({"etiqueta": "Bono operación manual con grúa (+15%)", "valor": float(bono_manual), "bono": true})

	var pago_ui := load("res://interfaz/sistema/PagoRecibidoOverlay.gd")
	if pago_ui:
		pago_ui.call("procesar_y_mostrar", get_tree(), {
		"categoria": "LOGÍSTICA PORTUARIA",
		"titulo": "FLETE DE CONTENEDORES COMPLETADO",
		"subtitulo": "%s  •  %.2f km" % [desc_tipo, _dist_ruta_km],
		"concepto_banco": "Flete Contenedores (%s)" % _tipo_contrato,
		"dinero": float(total_final),
		"experiencia": exp_final,
		"desglose": desglose,
		"acreditar": true,
	})
	_modo_recepcion = false
	_uso_carga_manual = false


# ── UTILIDADES DE MALLA, MUROS, TERRENO Y MULTIJUGADOR ──────────────────────

func _buscar_otra_empresa() -> Node3D:
	if not is_inside_tree() or not get_tree() or not get_tree().root:
		return null
	var candidatas: Array[Node3D] = []
	var pila: Array[Node] = [get_tree().root]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		if n == self or "Preview" in n.name or "Fantasma" in n.name:
			continue
		if n is Node3D:
			var scr = n.get_script()
			if (scr != null and str(scr.resource_path).contains("EmpresaContenedores")) or n.name.begins_with("EmpresaContenedores"):
				if n != self:
					candidatas.append(n as Node3D)
				continue
		for h in n.get_children():
			pila.append(h)
	if candidatas.is_empty():
		return null
	var mejor := candidatas[0]
	var max_d := -1.0
	for c in candidatas:
		var d := global_position.distance_to(c.global_position)
		if d > max_d:
			max_d = d; mejor = c
	return mejor


func _buscar_checkpoint_casa_en_carretera() -> Dictionary:
	var casas: Array[Node3D] = []
	var vias: Array[Path3D] = []
	var pila: Array[Node] = [get_tree().root]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		if "Preview" in n.name or "Fantasma" in n.name:
			continue
		if n is Path3D and (n as Path3D).curve != null and (n as Path3D).curve.get_baked_length() > 10.0:
			vias.append(n as Path3D)
		elif n is Node3D and n.has_meta("id_modelo"):
			var id_m := str(n.get_meta("id_modelo")).to_lower()
			if id_m.contains("casa") or id_m.contains("vivienda") or id_m.contains("conjunto") or id_m.contains("edificio") or id_m.contains("finca"):
				if (n as Node3D).global_position.distance_to(global_position) > 22.0:
					casas.append(n as Node3D)
		for h in n.get_children():
			pila.append(h)

	if not casas.is_empty() and not vias.is_empty():
		var casa_obj := casas[randi() % casas.size()]
		var mejor_pos := casa_obj.global_position
		var mejor_rot := 0.0
		var d_min := INF
		for v in vias:
			var loc := v.to_local(casa_obj.global_position)
			var off := v.curve.get_closest_offset(loc)
			var xf := v.global_transform * v.curve.sample_baked_with_rotation(off)
			var d := xf.origin.distance_to(casa_obj.global_position)
			if d < d_min:
				d_min = d
				var right_v := xf.basis.x.normalized()
				mejor_pos = xf.origin + right_v * 2.2
				mejor_rot = atan2(xf.basis.z.x, xf.basis.z.z)
		return {"pos": mejor_pos, "rot_y": mejor_rot}

	if not vias.is_empty():
		var v0 := vias[randi() % vias.size()]
		var xf0 := v0.global_transform * v0.curve.sample_baked_with_rotation(v0.curve.get_baked_length() * 0.5)
		return {"pos": xf0.origin, "rot_y": atan2(xf0.basis.z.x, xf0.basis.z.z)}

	return {"pos": global_position + Vector3(0, 0, 38.0), "rot_y": 0.0}


func _crear_checkpoint_3d(pos_g: Vector3, rot_y: float, col: Color, titulo: String) -> void:
	if is_instance_valid(_cp_descarga):
		_cp_descarga.queue_free()
	_cp_descarga = Node3D.new()
	_cp_descarga.name = "CheckpointLogisticaContenedores"
	get_tree().current_scene.add_child(_cp_descarga)
	_cp_descarga.global_position = pos_g
	_cp_descarga.rotation.y = rot_y

	var pad := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.4, 15.0)
	pad.mesh = pm
	var mp := StandardMaterial3D.new()
	mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp.albedo_color = Color(col.r, col.g, col.b, 0.34)
	mp.emission_enabled = true; mp.emission = col; mp.emission_energy_multiplier = 1.2
	pad.material_override = mp
	pad.position.y = 0.06
	_cp_descarga.add_child(pad)

	var haz := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35; cm.bottom_radius = 0.55; cm.height = 14.0
	haz.mesh = cm
	var mh := mp.duplicate() as StandardMaterial3D
	mh.albedo_color = Color(col.r, col.g, col.b, 0.22)
	haz.material_override = mh
	haz.position.y = 7.0
	_cp_descarga.add_child(haz)

	var lbl := Label3D.new()
	lbl.text = titulo
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 48
	lbl.modulate = col
	lbl.position.y = 5.5
	_cp_descarga.add_child(lbl)


func _caja(padre: Node3D, nm: String, tam: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _mat_std(col: Color, rgh: float, met: float, trans: bool = false, emi: Color = Color.BLACK, ener: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rgh; m.metallic = met
	if trans: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ener > 0.0:
		m.emission_enabled = true; m.emission = emi; m.emission_energy_multiplier = ener
	return m


func _estilar_glass(p: PanelContainer, bg: Color, border: Color, rad: int = 12, pad: int = 18) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(rad)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 10
	sb.set_content_margin_all(float(pad))
	p.add_theme_stylebox_override("panel", sb)


func _estilar_btn(b: Button, bg: Color, border: Color, es_alerta: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	sb.shadow_size = 5
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", sb)

	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg.lightened(0.08)
	sb_h.border_color = border.lightened(0.15)
	b.add_theme_stylebox_override("hover", sb_h)

	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.24, 0.11, 0.11, 0.94) if es_alerta else Color(0.18, 0.20, 0.24, 0.94)
	sb_p.border_color = C_CRIMSON if es_alerta else C_AMBER
	sb_p.border_width_bottom = 2
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	b.focus_mode = Control.FOCUS_NONE


func _crear_mat_asfalto(W: float = 68.0, L: float = 74.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.56, 0.57, 0.60)
	m.roughness = 0.92; m.metallic_specular = 0.14
	m.uv1_scale = Vector3(maxf(W / 3.5, 4.0), maxf(L / 3.5, 4.0), 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if ResourceLoader.exists(RUTA_ASFALTO_ALB):
		m.albedo_texture = load(RUTA_ASFALTO_ALB) as Texture2D
	if ResourceLoader.exists(RUTA_ASFALTO_NRM):
		m.normal_enabled = true; m.normal_texture = load(RUTA_ASFALTO_NRM) as Texture2D; m.normal_scale = 0.85
	return m


func _crear_mat_cemento() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.63, 0.65); m.roughness = 0.90
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	if ResourceLoader.exists(RUTA_CEMENTO_ALB):
		m.albedo_texture = load(RUTA_CEMENTO_ALB) as Texture2D
	if ResourceLoader.exists(RUTA_CEMENTO_NRM):
		m.normal_enabled = true; m.normal_texture = load(RUTA_CEMENTO_NRM) as Texture2D; m.normal_scale = 0.45
	return m


func _crear_muros_perimetrales(W: float, L: float, hw: float, hl: float, mat_pilar: StandardMaterial3D) -> void:
	var mat_muro := StandardMaterial3D.new()
	mat_muro.albedo_color = Color(0.84, 0.84, 0.84); mat_muro.roughness = 0.90
	if ResourceLoader.exists(RUTA_MURO_TEX):
		mat_muro.albedo_texture = load(RUTA_MURO_TEX) as Texture2D

	var h := 2.65; var t := 0.38
	var muros := Node3D.new()
	muros.name = "MurosPerimetrales"
	_cont_visual.add_child(muros)

	var agregar_tramo := func(nombre: String, sz: Vector3, pos: Vector3):
		var mi := _crear_muro_segmentado(nombre, sz, mat_muro)
		mi.position = pos
		muros.add_child(mi)
		if not _es_fantasma:
			_agregar_colision_caja(muros, nombre + "_Col", sz, pos)

	agregar_tramo.call("MuroNorte", Vector3(W, h, t), Vector3(0, h * 0.5, -hl + t * 0.5))
	agregar_tramo.call("MuroOeste", Vector3(t, h, L), Vector3(-hw + t * 0.5, h * 0.5, 0))
	agregar_tramo.call("MuroEste", Vector3(t, h, L), Vector3(hw - t * 0.5, h * 0.5, 0))

	# Portón Sur amplio de 16m centrado en X = 0
	var gate_x0 := -8.0
	var gate_x1 := 8.0
	var len_izq := gate_x0 - (-hw)
	var len_der := hw - gate_x1
	if len_izq > 0.6:
		agregar_tramo.call("MuroSurIzq", Vector3(len_izq, h, t), Vector3(-hw + len_izq * 0.5, h * 0.5, hl - t * 0.5))
	if len_der > 0.6:
		agregar_tramo.call("MuroSurDer", Vector3(len_der, h, t), Vector3(gate_x1 + len_der * 0.5, h * 0.5, hl - t * 0.5))

	var x_pil := -hw
	while x_pil <= hw + 0.1:
		_caja(muros, "PilN_%.1f" % x_pil, Vector3(0.55, h + 0.25, 0.55), Vector3(x_pil, (h + 0.25) * 0.5, -hl + t * 0.5), mat_pilar)
		x_pil += 10.0
	var z_pil := -hl + 10.0
	while z_pil <= hl - 1.0:
		_caja(muros, "PilO_%.1f" % z_pil, Vector3(0.55, h + 0.25, 0.55), Vector3(-hw + t * 0.5, (h + 0.25) * 0.5, z_pil), mat_pilar)
		_caja(muros, "PilE_%.1f" % z_pil, Vector3(0.55, h + 0.25, 0.55), Vector3(hw - t * 0.5, (h + 0.25) * 0.5, z_pil), mat_pilar)
		z_pil += 10.0

	var mat_poste := _mat_std(Color(0.92, 0.66, 0.12), 0.40, 0.20)
	_caja(muros, "PostePortonIzq", Vector3(0.65, 4.9, 0.65), Vector3(gate_x0, 2.45, hl - t * 0.5), mat_poste)
	_caja(muros, "PostePortonDer", Vector3(0.65, 4.9, 0.65), Vector3(gate_x1, 2.45, hl - t * 0.5), mat_poste)
	if not _es_fantasma:
		_agregar_colision_caja(muros, "PostePortonIzq_Col", Vector3(0.65, 4.9, 0.65), Vector3(gate_x0, 2.45, hl - t * 0.5))
		_agregar_colision_caja(muros, "PostePortonDer_Col", Vector3(0.65, 4.9, 0.65), Vector3(gate_x1, 2.45, hl - t * 0.5))
	_crear_porton_y_talanquera(muros, gate_x0, gate_x1, hl - t * 0.5)


func _crear_muro_segmentado(nombre: String, sz: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u0 := 0.03; var u1 := 0.44; var v0 := 0.03; var v1 := 0.22
	var hx := sz.x * 0.5; var hy := sz.y * 0.5; var hz := sz.z * 0.5
	var add_quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3):
		st.set_normal(n); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(u1, v1)); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(u0, v0)); st.add_vertex(p3)

	if sz.x >= sz.z:
		var segs := maxi(1, int(round(sz.x / 3.2)))
		var step := sz.x / float(segs)
		for i in range(segs):
			var x0 := -hx + float(i) * step; var x1 := x0 + step
			add_quad.call(Vector3(x0, -hy, hz), Vector3(x1, -hy, hz), Vector3(x1, hy, hz), Vector3(x0, hy, hz), Vector3.BACK)
			add_quad.call(Vector3(x1, -hy, -hz), Vector3(x0, -hy, -hz), Vector3(x0, hy, -hz), Vector3(x1, hy, -hz), Vector3.FORWARD)
			add_quad.call(Vector3(x0, hy, hz), Vector3(x1, hy, hz), Vector3(x1, hy, -hz), Vector3(x0, hy, -hz), Vector3.UP)
		add_quad.call(Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3.LEFT)
		add_quad.call(Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3.RIGHT)
	else:
		var segs := maxi(1, int(round(sz.z / 3.2)))
		var step := sz.z / float(segs)
		for i in range(segs):
			var z0 := -hz + float(i) * step; var z1 := z0 + step
			add_quad.call(Vector3(hx, -hy, z1), Vector3(hx, -hy, z0), Vector3(hx, hy, z0), Vector3(hx, hy, z1), Vector3.RIGHT)
			add_quad.call(Vector3(-hx, -hy, z0), Vector3(-hx, -hy, z1), Vector3(-hx, hy, z1), Vector3(-hx, hy, z0), Vector3.LEFT)
			add_quad.call(Vector3(-hx, hy, z1), Vector3(hx, hy, z1), Vector3(hx, hy, z0), Vector3(-hx, hy, z0), Vector3.UP)
		add_quad.call(Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3.BACK)
		add_quad.call(Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3.FORWARD)

	var mi := MeshInstance3D.new()
	mi.name = nombre; mi.mesh = st.commit(); mi.material_override = mat
	return mi


func _crear_porton_y_talanquera(muros: Node3D, gate_x0: float, gate_x1: float, z_gate: float) -> void:
	var gate_w := gate_x1 - gate_x0
	var cx := (gate_x0 + gate_x1) * 0.5
	var mat_acero := _mat_std(Color(0.11, 0.13, 0.16), 0.48, 0.55)
	var mat_amarillo := _mat_std(Color(0.94, 0.68, 0.12), 0.38, 0.20)

	_caja(muros, "ArcoPorton", Vector3(gate_w + 0.65, 0.52, 0.58), Vector3(cx, 4.95, z_gate), mat_acero)
	_caja(muros, "FranjaArco", Vector3(gate_w - 0.4, 0.12, 0.62), Vector3(cx, 4.76, z_gate), mat_amarillo)
	var lbl_ent := Label3D.new()
	lbl_ent.text = "CONTROL DE ACCESO  •  CONTENEDORES"
	lbl_ent.font_size = 52
	lbl_ent.modulate = Color(0.98, 0.82, 0.28)
	lbl_ent.position = Vector3(cx, 4.96, z_gate + 0.34)
	muros.add_child(lbl_ent)

	var x_ped := gate_x0 + 0.95
	var z_tal := z_gate - 0.75
	var brazo_len := maxf(4.0, (gate_x1 - 0.85) - x_ped)
	var pivot_tal: Node3D = null
	var baliza_mi: MeshInstance3D = null

	if ResourceLoader.exists(RUTA_TALANQUERA_GLB):
		var ps_tal := load(RUTA_TALANQUERA_GLB) as PackedScene
		if ps_tal:
			var tal_inst := ps_tal.instantiate() as Node3D
			tal_inst.name = "TalanqueraBlender"
			tal_inst.position = Vector3(x_ped, 0.0, z_tal)
			muros.add_child(tal_inst)
			pivot_tal = tal_inst.find_child("BrazoPivot", true, false) as Node3D
			baliza_mi = tal_inst.find_child("BalizaLuz", true, false) as MeshInstance3D
			_talanquera_pivot_ref = pivot_tal
			_talanquera_baliza_ref = baliza_mi
			var rec := tal_inst.find_child("PosteReceptor", true, false) as Node3D
			if rec: rec.position.x = brazo_len
			if pivot_tal and absf(brazo_len - 10.0) > 0.25:
				pivot_tal.scale.x = brazo_len / 10.0

	if not _es_fantasma and pivot_tal:
		var area_tal := Area3D.new()
		area_tal.name = "AreaTalanquera"
		area_tal.position = Vector3(cx, 1.8, z_tal)
		area_tal.collision_layer = 0; area_tal.collision_mask = 0xFFFFFFFF; area_tal.monitoring = true
		var cs_t := CollisionShape3D.new()
		var bs_t := BoxShape3D.new()
		bs_t.size = Vector3(gate_w + 2.5, 4.2, 16.0)
		cs_t.shape = bs_t
		area_tal.add_child(cs_t)
		muros.add_child(area_tal)

		var cuerpos_en_entrada: Array[Node3D] = []
		area_tal.body_entered.connect(func(b: Node3D):
			if b is VehicleBody3D or b is RigidBody3D or b is CharacterBody3D:
				if not cuerpos_en_entrada.has(b): cuerpos_en_entrada.append(b)
				if multiplayer.has_multiplayer_peer(): _rpc_talanquera.rpc(true)
				else: _aplicar_estado_talanquera(true)
		)
		area_tal.body_exited.connect(func(b: Node3D):
			cuerpos_en_entrada.erase(b)
			if cuerpos_en_entrada.is_empty():
				if multiplayer.has_multiplayer_peer(): _rpc_talanquera.rpc(false)
				else: _aplicar_estado_talanquera(false)
		)


func _aplicar_color_contenedor(cont: Node3D, tinte: Color) -> void:
	if tinte.is_equal_approx(Color(1.0, 1.0, 1.0)):
		return
	var key_col := tinte.to_html(false)
	var pila: Array[Node] = [cont]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		for h in n.get_children(): pila.append(h)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not mi.mesh: continue
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat_orig := mi.get_active_material(s_idx)
				if mat_orig is StandardMaterial3D:
					var sm_o := mat_orig as StandardMaterial3D
					var nom := sm_o.resource_name
					if nom.begins_with("Paint") or nom.begins_with("Side") or sm_o.albedo_texture != null:
						var cache_key := "%d_%s" % [sm_o.get_instance_id(), key_col]
						var m_dup: StandardMaterial3D = _cache_mat_cont.get(cache_key, null) as StandardMaterial3D
						if m_dup == null:
							m_dup = sm_o.duplicate() as StandardMaterial3D
							m_dup.albedo_color = tinte
							_cache_mat_cont[cache_key] = m_dup
						mi.set_surface_override_material(s_idx, m_dup)


func _hundir_terreno_bajo_patio() -> void:
	if _es_fantasma or not is_inside_tree() or not get_tree() or not get_tree().root:
		return
	var terrenos: Array[Node] = []
	var pila: Array[Node] = [get_tree().root]
	while not pila.is_empty():
		var n := pila.pop_back() as Node
		if n.get_class() == "Terrain3D":
			terrenos.append(n); continue
		for h in n.get_children(): pila.append(h)
	if terrenos.is_empty(): return

	var hw := tamano_lote.x * 0.5; var hl := tamano_lote.z * 0.5
	var margen_int := 0.8; var faldon := 2.4
	var y_objetivo := global_position.y - 0.18
	var ext_x := hw + margen_int + faldon; var ext_z := hl + margen_int + faldon

	for t_node in terrenos:
		var data = t_node.get("data")
		if data == null or not data.has_method("get_height") or not data.has_method("set_height"): continue
		var paso: float = maxf(float(t_node.get("vertex_spacing")), 2.0)
		var modificado := false
		var lx := -ext_x
		while lx <= ext_x + 0.01:
			var lz := -ext_z
			while lz <= ext_z + 0.01:
				var p_mundo := to_global(Vector3(lx, 0.0, lz))
				var pt := Vector3(p_mundo.x, 0.0, p_mundo.z)
				var h_act: float = data.get_height(pt)
				if not is_nan(h_act) and h_act > y_objetivo:
					var dx := maxf(0.0, absf(lx) - (hw + margen_int))
					var dz := maxf(0.0, absf(lz) - (hl + margen_int))
					var d_borde := sqrt(dx * dx + dz * dz)
					if d_borde <= 0.001:
						data.set_height(pt, y_objetivo); modificado = true
					elif d_borde < faldon:
						var alpha := clampf(d_borde / faldon, 0.0, 1.0)
						var h_blend := lerpf(y_objetivo, h_act, alpha * alpha)
						if h_blend < h_act:
							data.set_height(pt, h_blend); modificado = true
				lz += paso
			lx += paso
		if modificado and data.has_method("update_maps"):
			# Solo actualizar heightmap (0) sin reconstruir mipmaps completos para no congelar OpenGL Intel UHD
			data.update_maps(0, false, true)


func _agregar_colision_caja(padre: Node3D, nombre: String, sz: Vector3, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nombre; sb.position = pos
	sb.collision_layer = 1; sb.collision_mask = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz; cs.shape = bs
	sb.add_child(cs)
	padre.add_child(sb)
	return sb


func _es_entidad_local(n: Node) -> bool:
	if not is_instance_valid(n): return false
	if not multiplayer.has_multiplayer_peer(): return true
	var mi_id := multiplayer.get_unique_id()
	if n.get_multiplayer_authority() == mi_id: return true
	if n.has_method("is_multiplayer_authority") and n.is_multiplayer_authority(): return true
	var p := n.get_parent()
	while p:
		if p.get_multiplayer_authority() == mi_id and p != get_tree().root: return true
		p = p.get_parent()
	return false


@rpc("any_peer", "call_local", "reliable")
func _rpc_talanquera(abierta: bool) -> void:
	_aplicar_estado_talanquera(abierta)


func _aplicar_estado_talanquera(abierta: bool) -> void:
	if not is_instance_valid(_talanquera_pivot_ref): return
	var tw := create_tween()
	tw.tween_property(_talanquera_pivot_ref, "rotation_degrees:z", 82.0 if abierta else 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_talanquera_baliza_ref):
		var col := Color(0.18, 0.92, 0.36) if abierta else Color(0.95, 0.18, 0.14)
		_talanquera_baliza_ref.material_override = _mat_std(col, 0.2, 0.1, false, col, 2.2)


func _sincronizar_contenedores_trailer() -> void:
	if not is_instance_valid(_trailer_actual): return
	var peso_total := 0.0
	var slots: Array = []
	for c in _contenedores_en_trailer:
		if is_instance_valid(c):
			var r_c := str(c.get_meta("ruta_cont", RUTA_C20))
			peso_total += 28500.0 if r_c == RUTA_C40 else 22500.0
			slots.append({"ruta": r_c, "pos": c.position})
	if _trailer_actual.get("peso") != null:
		_trailer_actual.set("peso", peso_total)
	if multiplayer.has_multiplayer_peer():
		_rpc_sync_contenedores_trailer.rpc(_trailer_actual.name, slots)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_sync_contenedores_trailer(trailer_name: String, slots: Array) -> void:
	if not is_inside_tree() or not get_tree() or not get_tree().root: return
	var tr := get_tree().root.find_child(trailer_name, true, false) as Node3D
	if not is_instance_valid(tr): return
	for ch in tr.get_children():
		if ch.name.begins_with("ContenedorSync_"): ch.queue_free()
	for i in range(slots.size()):
		var s: Dictionary = slots[i]
		var r_c := str(s.get("ruta", ""))
		if r_c != "" and ResourceLoader.exists(r_c):
			var c_inst := (load(r_c) as PackedScene).instantiate() as Node3D
			c_inst.name = "ContenedorSync_%d" % i
			c_inst.position = s.get("pos", Vector3(0, 1.48, 0))
			_desactivar_colision_contenedor(c_inst)
			tr.add_child(c_inst)


func _desactivar_colision_contenedor(cont: Node3D) -> void:
	if not is_instance_valid(cont):
		return
	if cont is CollisionObject3D:
		var co := cont as CollisionObject3D
		co.collision_layer = 0
		co.collision_mask = 0
	for h in cont.get_children():
		if h is CollisionShape3D:
			(h as CollisionShape3D).disabled = true
		elif h is Node3D:
			_desactivar_colision_contenedor(h as Node3D)
