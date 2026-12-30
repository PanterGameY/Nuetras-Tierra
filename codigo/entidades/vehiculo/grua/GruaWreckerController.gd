extends Node3D
class_name GruaWreckerController

## ══════════════════════════════════════════════════════════════════════════════
##  GruaWreckerController.gd — Sistema articulado de grúa pesada + remolque
##  para la Ken T800 Grua.
##  • Toggle [Volante | Gancho] arriba de los frenos (FilaFrenosAux).
##  • Modo Gancho: Doble Joystick con JoystickShader.gdshader e iconos SVG
##    idéntico a ControlGruaHUD.gd (contenedor).
##  • Jerarquía 3D real: Pivote de pluma -> Carro telescópico -> Ganchos
##    (los ganchos siempre cuelgan verticales por gravedad).
##  • Cilindros hidráulicos animados dinámicamente entre base y cuna de pluma.
##  • Cables de acero 3D dinámicos siempre visibles (winche -> polea -> gancho).
##  • Remolque real por defensa delantera o trasera (con excepción de colisión).
## ══════════════════════════════════════════════════════════════════════════════

const SHADER_JOY := "res://interfaz/hud/a_pie/JoystickShader.gdshader"
const FUENTE_MOD := "res://recursos/fonts/Moderniz.otf"
const DIR_ICOS := "res://recursos/iconos/grua/"
const ICO_VOLANTE := DIR_ICOS + "ico_volante.svg"
const ICO_GANCHO := DIR_ICOS + "ico_gancho.svg"

# Tokens Automotive Glassmorphism
const C_BG_PANEL := Color(0.06, 0.07, 0.08, 0.88)
const C_BG_BTN := Color(0.08, 0.09, 0.11, 0.82)
const C_BORDER := Color(0.78, 0.81, 0.85, 0.24)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.94)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_GREEN := Color(0.18, 0.78, 0.45, 0.92)
const C_TEXT := Color(0.92, 0.94, 0.97, 0.98)
const C_MUTED := Color(0.60, 0.65, 0.72, 0.90)

@export var radio_deteccion_remolque: float = 12.0
@export var velocidad_pluma_deg: float = 14.5
@export var max_pluma_deg: float = 34.0
@export var max_extension_m: float = 1.55
@export var max_gancho_drop_m: float = 2.2
@export var max_underlift_drop_m: float = 0.42
@export var max_underlift_lift_m: float = 0.65

var _vehiculo: RigidBody3D = null
var _font: Font = null
var _rig_listo: bool = false

# Estado de articulaciones
var modo_gancho: bool = false
var pluma_deg: float = 0.0            # 0° .. +34°
var pluma_extension: float = 0.0      # 0.0m .. 1.55m
var gancho_drop: float = 0.0          # 0.0m .. 2.2m
var underlift_offset_y: float = 0.0   # -0.42m (bajar) .. +0.65m (subir)
var underlift_ext: float = 0.0        # 0.0m .. 0.65m (extender atras)
var estabilizadores_abajo: bool = false

# Velocidades con inercia hidráulica realista (sin movimiento arcade)
var _vel_pluma_deg: float = 0.0
var _vel_ext: float = 0.0
var _vel_gancho: float = 0.0
var _vel_underlift_y: float = 0.0
var _vel_underlift_ext: float = 0.0
var _hook_sway_x: float = 0.0
var _hook_sway_z: float = 0.0
var _hook_sway_t: float = 0.0
var _en_tope_prev: bool = false

# Salidas continuas de los dos joysticks (-1..+1)
var joy_izq: Vector2 = Vector2.ZERO   # Y: Gancho subir/bajar | X: Underlift bajar/subir
var joy_der: Vector2 = Vector2.ZERO   # Y: Pluma subir/bajar  | X: Extension recoger/estirar

# Rig jerárquico 3D real (multi-etapa telescópica sin huecos)
var _pivote_pluma: Node3D = null
var _carro_etapa2: Node3D = null
var _carro_extension: Node3D = null
var _grupo_ganchos: Node3D = null
var _eje_boom_local: Vector3 = Vector3(0.0, 0.25, 0.97).normalized()
var _base_ganchos_pos: Vector3 = Vector3.ZERO

# Anclajes dinámicos de cilindros hidráulicos (2 lados)
var _hyd_base_pos: Array[Vector3] = []
var _hyd_top_markers: Array[Node3D] = []
var _hyd_barrels: Array[MeshInstance3D] = []
var _hyd_collars: Array[MeshInstance3D] = []
var _hyd_rods: Array[MeshInstance3D] = []

# Anclajes y cables 3D dinámicos (winche -> polea -> gancho)
var _winch_markers: Array[Node3D] = []
var _sheave_markers: Array[Node3D] = []
var _hook_markers: Array[Node3D] = []
var _cables_upper: Array[MeshInstance3D] = []
var _cables_drop: Array[MeshInstance3D] = []

# Underlift y estabilizadores
var _partes_underlift: Array[Node3D] = []
var _bases_underlift: Array[Vector3] = []
var _partes_estab: Array[Node3D] = []
var _bases_estab: Array[Vector3] = []

# Remolque
var _vehiculo_remolcado: RigidBody3D = null
var _vehiculo_cercano: RigidBody3D = null
var _joint_remolque: Generic6DOFJoint3D = null
var _scan_timer: float = 0.0
var _ui_vehiculos_ocultos: Array[CanvasLayer] = []
var _engancho_frente: bool = true
var _target_damp_prev: float = 0.05
var _target_bumper_local: Vector3 = Vector3.ZERO
var _cables_remolque: Array[MeshInstance3D] = []
var _lift_altura_actual: float = 0.0
var _gancho_altura_manual: float = 0.45

# Sincronización multijugador (remolque de otros jugadores + articulación en vivo)
var _mp_sync_timer: float = 0.0
var _mp_tow_timer: float = 0.0
var _mp_target_remoto_pos: Vector3 = Vector3.ZERO
var _mp_target_remoto_rot: Vector3 = Vector3.ZERO
var _mp_target_pose_valida: bool = false
var _remoto_pluma_deg: float = 0.0
var _remoto_ext: float = 0.0
var _remoto_gancho_drop: float = 0.0
var _remoto_ul_y: float = 0.0
var _remoto_ul_ext: float = 0.0
var _remoto_gancho_alt: float = 0.0
var _remoto_art_valida: bool = false
var _target_freeze_prev: bool = false

# Sistema de audio procedural avanzado (hidráulica + winche + cadenas + tope)
var _audio_hyd: AudioStreamPlayer3D = null
var _audio_hyd_pb: AudioStreamGeneratorPlayback = null
var _audio_sfx: AudioStreamPlayer3D = null
var _hyd_phase_a: float = 0.0
var _hyd_phase_b: float = 0.0
var _hyd_phase_winch: float = 0.0
var _hyd_noise_lp: float = 0.0
var _hyd_click_t: float = 0.0
var _hyd_intensidad_suave: float = 0.0
var _winch_intensidad_suave: float = 0.0
var _sfx_clank: AudioStreamWAV = null
var _sfx_soltar: AudioStreamWAV = null
var _sfx_tope: AudioStreamWAV = null
var _sfx_estab: AudioStreamWAV = null

# HUD Dual Joystick
var _canvas: CanvasLayer = null
var _toggle_panel: PanelContainer = null
var _toggle_row: HBoxContainer = null
var _btn_modo_conducir: Button = null
var _btn_modo_gancho: Button = null
var _grupo_gancho_ui: Control = null
var _panel_tel: PanelContainer = null
var _lbl_estado: Label = null
var _btn_remolcar: Button = null
var _btn_estab: Button = null
var _ji_rect: ColorRect = null
var _jd_rect: ColorRect = null
var _ji_dedo: int = -1
var _jd_dedo: int = -1
var _cam_dedo: int = -1
var _cam_pos_prev: Vector2 = Vector2.ZERO


var _audio_inicializado: bool = false
var _ultimo_txt_remolcar: String = ""


func _es_modo_escaparate() -> bool:
	var n: Node = get_parent()
	while n != null:
		var nm: String = String(n.name)
		if nm == "Bodega" or nm == "SubViewport2" or nm == "MainMenuModerno" or nm == "GarajeBodega" or nm == "MenuPersonalizacion":
			return true
		n = n.get_parent()
	return false


func _ready() -> void:
	_vehiculo = get_parent() as RigidBody3D
	# En menú principal, garaje o taller (escaparate), NO crear audio, CanvasLayers ni bucles pesados
	if _es_modo_escaparate():
		set_process(false)
		set_physics_process(false)
		set_process_input(false)
		return
	if ResourceLoader.exists(FUENTE_MOD):
		_font = load(FUENTE_MOD) as Font
	call_deferred("_construir_rig_articulado")
	_construir_hud()
	_actualizar_visibilidad_hud()


# ══════════════════════════════════════════════════════════════════════════════
#  CONSTRUCCIÓN DEL RIG 3D ARTICULADO REAL (Pluma + Hidráulicos + Cables)
# ══════════════════════════════════════════════════════════════════════════════
func _construir_rig_articulado() -> void:
	if not is_instance_valid(_vehiculo) or _rig_listo:
		return

	# Localizar pivote exacto de la pluma (Grua_Eje_Pivote_Principal)
	var eje_node := _vehiculo.find_child("Grua_Eje_Pivote_Principal", true, false) as Node3D
	var pivot_global := eje_node.global_position if eje_node else _vehiculo.to_global(Vector3(0.0, 1.74, -0.62))

	_pivote_pluma = Node3D.new()
	_pivote_pluma.name = "GruaPivotePluma"
	_vehiculo.add_child(_pivote_pluma)
	_pivote_pluma.global_position = pivot_global
	_pivote_pluma.global_basis = _vehiculo.global_basis

	_carro_etapa2 = Node3D.new()
	_carro_etapa2.name = "GruaCarroEtapa2"
	_pivote_pluma.add_child(_carro_etapa2)

	_carro_extension = Node3D.new()
	_carro_extension.name = "GruaCarroExtension"
	_pivote_pluma.add_child(_carro_extension)

	_grupo_ganchos = Node3D.new()
	_grupo_ganchos.name = "GruaGrupoGanchos"
	_carro_extension.add_child(_grupo_ganchos)

	# Clasificar y reparentar las piezas de T800_Grua.glb preservando posición global exacta
	var stage1_nodes: Array[Node3D] = []
	var stage2_nodes: Array[Node3D] = []
	var ext_nodes: Array[Node3D] = []
	var hook_nodes: Array[Node3D] = []
	var static_hide_prefixes: Array[String] = [
		"Grua_Cil_Camisa_",
		"Grua_Cil_Tuerca_Guia_",
		"Grua_Cil_Vastago_Cromo_",
		"Grua_Cil_Ojo_",
		"Grua_Manguera_Hid_",
		"Grua_Cable_",
		"Grua_Cables_Estaticos",
	]

	var cuna_node: Node3D = null
	var tip_node: Node3D = null
	var poleas_izq: Node3D = null
	var poleas_der: Node3D = null
	var pasteca_izq: Node3D = null
	var pasteca_der: Node3D = null

	for n in _vehiculo.find_children("Grua_*", "Node3D", true, false):
		var n3 := n as Node3D
		if n3 == _pivote_pluma or n3 == _carro_extension or n3 == _grupo_ganchos:
			continue
		var nm: String = String(n3.name)

		# Ocultar los cilindros/cables estáticos de Blender para sustituirlos por los dinámicos
		var ocultar := false
		for pref in static_hide_prefixes:
			if nm.begins_with(pref):
				ocultar = true
				break
		if ocultar:
			n3.visible = false
			continue

		if nm == "Grua_Cuna_Sup_Cilindros":
			cuna_node = n3
		elif nm == "Grua_Cabeza_Transversal":
			tip_node = n3
		elif nm == "Grua_Polea_Nucleo_I":
			poleas_izq = n3
		elif nm == "Grua_Polea_Nucleo_D":
			poleas_der = n3
		elif nm == "Grua_Pasteca_Rueda_I":
			pasteca_izq = n3
		elif nm == "Grua_Pasteca_Rueda_D":
			pasteca_der = n3

		# Gancho / Pastecas -> _grupo_ganchos (cuelgan verticales!)
		if nm.begins_with("Grua_Pasteca_") or nm.begins_with("Grua_Gancho_") or nm.begins_with("Grua_Seguro_"):
			hook_nodes.append(n3)
		# Etapa 2 intermedia -> _carro_etapa2 (se extiende al 52% para telescópico real sin huecos!)
		elif nm.begins_with("Grua_Pluma_Etapa2") or nm.begins_with("Grua_Pluma_Collar_2"):
			stage2_nodes.append(n3)
		# Etapa 3, Cabezal y Poleas -> _carro_extension (se extiende al 100%)
		elif nm.begins_with("Grua_Pluma_Etapa3") or nm.begins_with("Grua_Cabeza_") or nm.begins_with("Grua_Polea_"):
			ext_nodes.append(n3)
		# Etapa 1, Placas, Winches, Fairleads, Cuna -> _pivote_pluma
		elif nm.begins_with("Grua_Pluma_Etapa1") or nm.begins_with("Grua_Pluma_Placa_Lat") or nm.begins_with("Grua_Pluma_Collar_1") or nm.begins_with("Grua_Tuberia_Hid") or nm.begins_with("Grua_Abrazadera_Hid") or nm.begins_with("Grua_Cuna_Sup_Cilindros") or nm.begins_with("Grua_Pasador_Sup_Cil") or nm.begins_with("Grua_Winche_") or nm.begins_with("Grua_Guia_Base_") or nm.begins_with("Grua_Rodillo_"):
			stage1_nodes.append(n3)
		# Underlift trasero
		elif nm.begins_with("Grua_Underlift_") or nm.begins_with("Grua_Horquilla_"):
			if nm != "Grua_Underlift_Torre":
				_partes_underlift.append(n3)
				_bases_underlift.append(n3.position)
		# Estabilizadores traseros
		elif nm.begins_with("Grua_Estab_Tubo_Int") or nm.begins_with("Grua_Estab_Zapata") or nm.begins_with("Grua_Estab_Garra"):
			_partes_estab.append(n3)
			_bases_estab.append(n3.position)

	# Calcular dirección real de la pluma en el espacio local de _pivote_pluma
	if tip_node:
		var tip_local := _pivote_pluma.to_local(tip_node.global_position)
		if tip_local.length() > 0.5:
			_eje_boom_local = tip_local.normalized()

	# Colocar _grupo_ganchos centrado en la cabeza de poleas para que contra-rote sobre su propio punto
	if tip_node:
		_grupo_ganchos.global_position = tip_node.global_position
	_base_ganchos_pos = _grupo_ganchos.position

	# Reparentar conservando el transform global exacto
	for n3 in stage1_nodes:
		n3.reparent(_pivote_pluma, true)
	for n3 in stage2_nodes:
		n3.reparent(_carro_etapa2, true)
	for n3 in ext_nodes:
		n3.reparent(_carro_extension, true)
	for n3 in hook_nodes:
		n3.reparent(_grupo_ganchos, true)

	# ── Crear materiales y cilindros hidráulicos dinámicos (2 lados) ─────────
	var mat_steel := StandardMaterial3D.new()
	mat_steel.albedo_color = Color(0.08, 0.09, 0.11, 1.0)
	mat_steel.metallic = 0.80
	mat_steel.roughness = 0.32

	var mat_gun := StandardMaterial3D.new()
	mat_gun.albedo_color = Color(0.22, 0.24, 0.28, 1.0)
	mat_gun.metallic = 0.85
	mat_gun.roughness = 0.26

	var mat_chrome := StandardMaterial3D.new()
	mat_chrome.albedo_color = Color(0.92, 0.94, 0.97, 1.0)
	mat_chrome.metallic = 1.0
	mat_chrome.roughness = 0.08

	var mat_cable := StandardMaterial3D.new()
	mat_cable.albedo_color = Color(0.18, 0.20, 0.23, 1.0)
	mat_cable.metallic = 0.88
	mat_cable.roughness = 0.38

	var cuna_global := cuna_node.global_position if cuna_node else _pivote_pluma.to_global(_eje_boom_local * 2.35 + Vector3(0, -0.22, 0))
	var base_pin_node := _vehiculo.find_child("Grua_Pasador_Inf_Cil", true, false) as Node3D
	var base_pin_global := base_pin_node.global_position if base_pin_node else _vehiculo.to_global(Vector3(0.0, 1.34, 0.72))

	_hyd_base_pos.clear(); _hyd_top_markers.clear()
	_hyd_barrels.clear(); _hyd_collars.clear(); _hyd_rods.clear()

	for sx in [-0.38, 0.38]:
		var bp_loc := _vehiculo.to_local(base_pin_global) + Vector3(sx, 0.0, 0.0)
		_hyd_base_pos.append(bp_loc)

		var m_top := Node3D.new()
		_pivote_pluma.add_child(m_top)
		m_top.global_position = cuna_global + _vehiculo.global_basis.x * sx
		_hyd_top_markers.append(m_top)

		var barrel := _crear_cilindro_dinamico("DynHydBarrel", 0.105, mat_steel)
		var collar := _crear_cilindro_dinamico("DynHydCollar", 0.120, mat_gun)
		var rod := _crear_cilindro_dinamico("DynHydRod", 0.068, mat_chrome)
		_hyd_barrels.append(barrel)
		_hyd_collars.append(collar)
		_hyd_rods.append(rod)

	# ── Crear marcadores y cables de acero 3D dinámicos (izquierdo y derecho) ─
	_winch_markers.clear(); _sheave_markers.clear(); _hook_markers.clear()
	_cables_upper.clear(); _cables_drop.clear()

	var lados: Array[Dictionary] = [
		{"sx": -0.30, "polea": poleas_izq, "pasteca": pasteca_izq},
		{"sx":  0.30, "polea": poleas_der, "pasteca": pasteca_der},
	]
	for info in lados:
		var sx: float = info["sx"]
		var wm := Node3D.new()
		_pivote_pluma.add_child(wm)
		wm.position = _eje_boom_local * 0.72 + Vector3(sx * 0.78, 0.42, 0.0)
		_winch_markers.append(wm)

		var sm := Node3D.new()
		_carro_extension.add_child(sm)
		if info["polea"] != null:
			sm.global_position = (info["polea"] as Node3D).global_position
		else:
			sm.position = _eje_boom_local * 5.15 + Vector3(sx, -0.05, 0.0)
		_sheave_markers.append(sm)

		var hm := Node3D.new()
		_grupo_ganchos.add_child(hm)
		if info["pasteca"] != null:
			hm.global_position = (info["pasteca"] as Node3D).global_position + Vector3(0, 0.14, 0)
		else:
			hm.position = Vector3(sx, -1.0, 0.0)
		_hook_markers.append(hm)

		# 1 cable superior (winche -> polea) y 2 cables verticales (polea -> pasteca)
		_cables_upper.append(_crear_cilindro_dinamico("DynCableUpper", 0.022, mat_cable))
		_cables_drop.append(_crear_cilindro_dinamico("DynCableDropA", 0.020, mat_cable))
		_cables_drop.append(_crear_cilindro_dinamico("DynCableDropB", 0.020, mat_cable))

	_rig_listo = true

	# Eslinga en V (2 cadenas/cables visibles desde AMBOS ganchos hacia la defensa del vehiculo remolcado)
	_cables_remolque.clear()
	for i in range(2):
		var c_tow := _crear_cilindro_dinamico("DynCableTowLink_%d" % i, 0.025, mat_cable)
		c_tow.visible = false
		_cables_remolque.append(c_tow)

	_aplicar_poses_grua()


func _crear_cilindro_dinamico(nm: String, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 1.0
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_vehiculo.add_child(mi)
	return mi


func _orientar_cilindro_entre(mi: MeshInstance3D, p1_global: Vector3, p2_global: Vector3) -> void:
	if not is_instance_valid(mi):
		return
	var diff := p2_global - p1_global
	var length := diff.length()
	if length < 0.02:
		mi.visible = false
		return
	mi.visible = true
	mi.global_position = (p1_global + p2_global) * 0.5
	var y_axis := diff / length
	var ref_up := Vector3.FORWARD if absf(y_axis.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var x_axis := ref_up.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	mi.global_basis = Basis(x_axis, y_axis * length, z_axis)


# ══════════════════════════════════════════════════════════════════════════════
#  ACTUALIZACIÓN EN VIVO (Joysticks -> Pluma + Hidráulicos + Cables + Remolque)
# ══════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	_actualizar_visibilidad_hud()
	if not is_instance_valid(_vehiculo):
		return

	var es_local: bool = _es_autoridad_local()

	# Peer remoto: interpolar articulación de grúa y posición del vehículo remolcado en vivo
	if not es_local:
		if _rig_listo and _remoto_art_valida:
			pluma_deg = lerpf(pluma_deg, _remoto_pluma_deg, clampf(delta * 10.0, 0.0, 1.0))
			pluma_extension = lerpf(pluma_extension, _remoto_ext, clampf(delta * 10.0, 0.0, 1.0))
			gancho_drop = lerpf(gancho_drop, _remoto_gancho_drop, clampf(delta * 10.0, 0.0, 1.0))
			underlift_offset_y = lerpf(underlift_offset_y, _remoto_ul_y, clampf(delta * 10.0, 0.0, 1.0))
			underlift_ext = lerpf(underlift_ext, _remoto_ul_ext, clampf(delta * 10.0, 0.0, 1.0))
			_gancho_altura_manual = lerpf(_gancho_altura_manual, _remoto_gancho_alt, clampf(delta * 10.0, 0.0, 1.0))
			_aplicar_poses_grua()
		if is_instance_valid(_vehiculo_remolcado) and _mp_target_pose_valida:
			_vehiculo_remolcado.global_position = _vehiculo_remolcado.global_position.lerp(_mp_target_remoto_pos, clampf(delta * 16.0, 0.0, 1.0))
			_vehiculo_remolcado.global_rotation = Vector3(
				lerp_angle(_vehiculo_remolcado.global_rotation.x, _mp_target_remoto_rot.x, clampf(delta * 16.0, 0.0, 1.0)),
				lerp_angle(_vehiculo_remolcado.global_rotation.y, _mp_target_remoto_rot.y, clampf(delta * 16.0, 0.0, 1.0)),
				lerp_angle(_vehiculo_remolcado.global_rotation.z, _mp_target_remoto_rot.z, clampf(delta * 16.0, 0.0, 1.0))
			)
		return

	# Garantizar CERO superposición: ocultar TODAS las UIVehiculo mientras está activo el modo gancho
	if modo_gancho:
		_ocultar_todas_ui_vehiculo()

	if _rig_listo:
		# Factor de carga real: levantar un cabezote de 8.5t se siente mucho más pesado que levantar vacío
		var masa_carga: float = _vehiculo_remolcado.mass if is_instance_valid(_vehiculo_remolcado) else 0.0
		var load_factor: float = clampf(1.0 - masa_carga / 24000.0, 0.42, 1.0)

		var in_pluma: float = -joy_der.y if (modo_gancho and absf(joy_der.y) > 0.07) else 0.0
		var in_ext: float = joy_der.x if (modo_gancho and absf(joy_der.x) > 0.07) else 0.0
		var in_gancho: float = joy_izq.y if (modo_gancho and absf(joy_izq.y) > 0.07) else 0.0
		var in_ul: float = joy_izq.x if (modo_gancho and absf(joy_izq.x) > 0.07) else 0.0

		# Inercia de bomba y válvula hidráulica (subida progresiva y frenado suave amortiguado)
		var v_obj_pluma: float = in_pluma * velocidad_pluma_deg * load_factor
		var v_obj_ext: float = in_ext * 0.72 * lerpf(1.0, load_factor, 0.5)
		var v_obj_gancho: float = in_gancho * 0.95 * load_factor
		var v_obj_ul_y: float = in_ul * 0.42 * load_factor
		var v_obj_ul_ext: float = absf(in_ul) * 0.28

		var a_pluma: float = 28.0 if absf(v_obj_pluma) > absf(_vel_pluma_deg) else 42.0
		var a_ext: float = 1.65 if absf(v_obj_ext) > absf(_vel_ext) else 2.60
		var a_gancho: float = 2.10 if absf(v_obj_gancho) > absf(_vel_gancho) else 3.20
		var a_ul: float = 1.15 if absf(v_obj_ul_y) > absf(_vel_underlift_y) else 1.85

		_vel_pluma_deg = move_toward(_vel_pluma_deg, v_obj_pluma, a_pluma * delta)
		_vel_ext = move_toward(_vel_ext, v_obj_ext, a_ext * delta)
		_vel_gancho = move_toward(_vel_gancho, v_obj_gancho, a_gancho * delta)
		_vel_underlift_y = move_toward(_vel_underlift_y, v_obj_ul_y, a_ul * delta)
		_vel_underlift_ext = move_toward(_vel_underlift_ext, v_obj_ul_ext, 0.90 * delta)

		# Amortiguación cerca de los topes (evita golpes secos de fin de carrera)
		var tope_hit: bool = false
		if absf(_vel_pluma_deg) > 0.05:
			var next_p: float = pluma_deg + _vel_pluma_deg * delta
			if next_p <= 0.0 or next_p >= max_pluma_deg:
				tope_hit = absf(in_pluma) > 0.2
				_vel_pluma_deg *= 0.25
			pluma_deg = clampf(next_p, 0.0, max_pluma_deg)

		if absf(_vel_ext) > 0.005:
			var next_e: float = pluma_extension + _vel_ext * delta
			if next_e <= 0.0 or next_e >= max_extension_m:
				tope_hit = tope_hit or absf(in_ext) > 0.2
				_vel_ext *= 0.25
			pluma_extension = clampf(next_e, 0.0, max_extension_m)

		if absf(_vel_gancho) > 0.005:
			if is_instance_valid(_vehiculo_remolcado):
				# Al remolcar, subir el gancho (joystick arriba = _vel_gancho < 0) eleva directamente el vehículo!
				_gancho_altura_manual = clampf(_gancho_altura_manual - _vel_gancho * delta, 0.0, 1.35)
				if _gancho_altura_manual <= 0.0 or _gancho_altura_manual >= 1.35:
					tope_hit = tope_hit or absf(in_gancho) > 0.2
			else:
				var next_g: float = gancho_drop + _vel_gancho * delta
				if next_g <= 0.0 or next_g >= max_gancho_drop_m:
					tope_hit = tope_hit or absf(in_gancho) > 0.2
					_vel_gancho *= 0.25
				gancho_drop = clampf(next_g, 0.0, max_gancho_drop_m)

		if absf(_vel_underlift_y) > 0.005:
			underlift_offset_y = clampf(underlift_offset_y + _vel_underlift_y * delta, -max_underlift_drop_m, max_underlift_lift_m)
			underlift_ext = clampf(underlift_ext + _vel_underlift_ext * delta, 0.0, 0.65)

		if tope_hit and not _en_tope_prev:
			_reproducir_sfx(_sfx_tope, -8.0, randf_range(0.92, 1.08))
		_en_tope_prev = tope_hit

		# Balanceo sutil de los ganchos por péndulo cuando van sueltos
		_hook_sway_t += delta
		var vel_camion: float = _vehiculo.linear_velocity.length()
		var sway_target_x: float = clampf((-_vel_pluma_deg * 0.004) + sin(_hook_sway_t * 2.1) * clampf(vel_camion * 0.012, 0.0, 0.05), -0.09, 0.09)
		var sway_target_z: float = clampf(cos(_hook_sway_t * 1.7) * clampf(vel_camion * 0.008, 0.0, 0.04), -0.06, 0.06)
		if is_instance_valid(_vehiculo_remolcado):
			sway_target_x = 0.0
			sway_target_z = 0.0
		_hook_sway_x = lerpf(_hook_sway_x, sway_target_x, clampf(delta * 4.5, 0.0, 1.0))
		_hook_sway_z = lerpf(_hook_sway_z, sway_target_z, clampf(delta * 4.5, 0.0, 1.0))

		# Intensidad de audio hidráulico + winche en tiempo real (solo si el audio fue inicializado)
		if _audio_inicializado:
			var hyd_load: float = clampf(
				absf(_vel_pluma_deg) / maxf(1.0, velocidad_pluma_deg)
				+ absf(_vel_ext) / 0.72
				+ absf(_vel_underlift_y) / 0.42,
				0.0, 1.0
			)
			var winch_load: float = clampf(absf(_vel_gancho) / 0.95, 0.0, 1.0)
			_actualizar_audio_procedural(delta, hyd_load, winch_load, is_instance_valid(_vehiculo_remolcado))

		# Solo recomputar rig y mallas cuando hay movimiento real, modo gancho o remolque activo
		var hay_mov: bool = (
			absf(_vel_pluma_deg) > 0.01
			or absf(_vel_ext) > 0.002
			or absf(_vel_gancho) > 0.002
			or absf(_vel_underlift_y) > 0.002
			or is_instance_valid(_vehiculo_remolcado)
			or modo_gancho
		)
		if hay_mov:
			_aplicar_poses_grua()

	# Buscar vehículo cercano en modo gancho
	_scan_timer += delta
	if modo_gancho and _scan_timer >= 0.25:
		_scan_timer = 0.0
		_vehiculo_cercano = _buscar_vehiculo_cercano()
		_actualizar_etiquetas_hud()

	if is_instance_valid(_vehiculo_remolcado) and not is_instance_valid(_joint_remolque):
		_vehiculo_remolcado = null
		_actualizar_etiquetas_hud()

	# Sincronizar articulación y pose del remolque hacia los demás jugadores en red
	if _en_red_multijugador() and es_local:
		_mp_sync_timer += delta
		if _mp_sync_timer >= 0.08:
			_mp_sync_timer = 0.0
			_rpc_grua_sync_articulacion.rpc(pluma_deg, pluma_extension, gancho_drop, underlift_offset_y, underlift_ext, estabilizadores_abajo, _gancho_altura_manual)
		if is_instance_valid(_vehiculo_remolcado):
			_mp_tow_timer += delta
			if _mp_tow_timer >= 0.04:
				_mp_tow_timer = 0.0
				_rpc_grua_sync_remolcado.rpc(
					String(_vehiculo_remolcado.name),
					_vehiculo_remolcado.global_position,
					_vehiculo_remolcado.global_rotation,
					_vehiculo_remolcado.linear_velocity,
					_vehiculo_remolcado.angular_velocity
				)


func _aplicar_poses_grua() -> void:
	if not _rig_listo:
		return
	# En Godot, con el frente del camión en -Z y la parte trasera en +Z:
	# Elevar la pluma (subir +Z hacia +Y) corresponde a una rotación negativa en X
	var rad_pluma: float = -deg_to_rad(pluma_deg)
	_pivote_pluma.rotation = Vector3(rad_pluma, 0.0, 0.0)

	# Extensión telescópica MULTI-ETAPA real (sin huecos gracias a los traslapes de Blender)
	if is_instance_valid(_carro_etapa2):
		_carro_etapa2.position = _eje_boom_local * (pluma_extension * 0.52)
	_carro_extension.position = _eje_boom_local * pluma_extension

	# Ganchos: cuando hay un vehículo remolcado, los GANCHOS FORJADOS se enganchan FÍSICAMENTE en la defensa!
	if is_instance_valid(_vehiculo_remolcado):
		var bumper_w: Vector3 = _vehiculo_remolcado.to_global(_target_bumper_local)
		# Ubicar _grupo_ganchos directamente encima de la defensa para que la punta del gancho toque el acero
		_grupo_ganchos.global_position = bumper_w + Vector3(0.0, 0.92, 0.0)
		_grupo_ganchos.global_rotation = Vector3(0.0, _vehiculo.global_rotation.y, 0.0)
	else:
		# Contra-rotar grupo de ganchos para colgar verticales + ligero péndulo realista
		_grupo_ganchos.rotation = Vector3(-rad_pluma + _hook_sway_x, 0.0, _hook_sway_z)
		_grupo_ganchos.position = _base_ganchos_pos + Vector3(0.0, -gancho_drop, 0.0)

	# Underlift trasero (sube/baja + se extiende hacia atrás para recibir la defensa)
	for i in range(_partes_underlift.size()):
		if is_instance_valid(_partes_underlift[i]):
			_partes_underlift[i].position = _bases_underlift[i] + Vector3(0.0, underlift_offset_y, underlift_ext)

	_actualizar_hidraulicos_y_cables()
	if modo_gancho:
		_actualizar_etiquetas_hud()


func _physics_process(delta: float) -> void:
	if not _es_autoridad_local():
		return
	if not is_instance_valid(_vehiculo_remolcado) or not is_instance_valid(_vehiculo):
		return
	# Mantener el vehículo remolcado 100% suelto y rodando libre (sin frenos ni dormirse)
	_vehiculo_remolcado.set_meta("en_remolque_grua", true)
	_vehiculo_remolcado.sleeping = false
	_vehiculo_remolcado.freeze = false
	_vehiculo_remolcado.linear_damp = 0.02

	# Elevación responsiva: NO hace falta subir toda la pluma! Con el gancho, underlift o apenas 8-15° de pluma ya levanta!
	var lift_pluma: float = clampf((pluma_deg / 18.0) * 0.95, 0.0, 1.15)
	var lift_ul: float = clampf(underlift_offset_y * 1.45, 0.0, 0.95)
	var lift_objetivo: float = clampf(maxf(_gancho_altura_manual, maxf(lift_ul, lift_pluma)), 0.0, 1.35)
	_lift_altura_actual = lerpf(_lift_altura_actual, lift_objetivo, clampf(delta * 5.0, 0.0, 1.0))

	if is_instance_valid(_joint_remolque):
		var base_pos: Vector3 = _obtener_punto_underlift_global()
		var target_y: float = _vehiculo.global_position.y + 0.50 + _lift_altura_actual
		_joint_remolque.global_position = Vector3(base_pos.x, target_y, base_pos.z)

		# Aplicar fuerza vertical controlada en la defensa enganchada para levantar trompa o cola con peso realista
		var bumper_world: Vector3 = _vehiculo_remolcado.to_global(_target_bumper_local)
		var err_y: float = target_y - bumper_world.y
		var vel_bumper_y: float = _vehiculo_remolcado.linear_velocity.y
		var mass_t: float = maxf(800.0, _vehiculo_remolcado.mass)
		var f_lift: float = clampf((err_y * 32.0 - vel_bumper_y * 8.5) * mass_t, -mass_t * 10.0, mass_t * 22.0)
		_vehiculo_remolcado.apply_force(Vector3(0.0, f_lift, 0.0), bumper_world - _vehiculo_remolcado.global_position)

func _actualizar_hidraulicos_y_cables() -> void:
	# 1. Cilindros hidráulicos animados (camisa fija + collar + vástago cromado telescópico)
	for i in range(_hyd_barrels.size()):
		var p_base := _vehiculo.to_global(_hyd_base_pos[i])
		var p_top := _hyd_top_markers[i].global_position
		var dir := (p_top - p_base).normalized()
		var p_mid := p_base + dir * 0.92
		var p_col := p_base + dir * 1.00
		_orientar_cilindro_entre(_hyd_barrels[i], p_base, p_mid)
		_orientar_cilindro_entre(_hyd_collars[i], p_mid, p_col)
		_orientar_cilindro_entre(_hyd_rods[i], p_mid, p_top)

	# 2. Cables de acero 3D dinámicos (winche -> polea -> pasteca/gancho)
	for i in range(_winch_markers.size()):
		var pw := _winch_markers[i].global_position
		var ps := _sheave_markers[i].global_position
		var ph := _hook_markers[i].global_position
		_orientar_cilindro_entre(_cables_upper[i], pw, ps + Vector3(0.0, 0.13, 0.0))
		var off := _vehiculo.global_basis.z * 0.045
		_orientar_cilindro_entre(_cables_drop[i * 2], ps + off, ph + off)
		_orientar_cilindro_entre(_cables_drop[i * 2 + 1], ps - off, ph - off)

	# 3. Eslingas/cadenas visibles desde AMBOS ganchos hacia las esquinas de la defensa del vehiculo remolcado
	var mostrar_tow: bool = is_instance_valid(_vehiculo_remolcado) and _hook_markers.size() >= 2
	for i in range(_cables_remolque.size()):
		if not is_instance_valid(_cables_remolque[i]):
			continue
		if mostrar_tow:
			var lat: float = -0.58 if i == 0 else 0.58
			var p_hook: Vector3 = _hook_markers[i].global_position + Vector3(0.0, -0.32, 0.0)
			var p_bumper: Vector3 = _vehiculo_remolcado.to_global(_target_bumper_local + Vector3(lat, 0.0, 0.0))
			_orientar_cilindro_entre(_cables_remolque[i], p_hook, p_bumper)
		else:
			_cables_remolque[i].visible = false


func _toggle_estabilizadores() -> void:
	estabilizadores_abajo = not estabilizadores_abajo
	_aplicar_estabilizadores_visual(estabilizadores_abajo)
	if _en_red_multijugador() and _es_autoridad_local():
		_rpc_grua_sync_articulacion.rpc(pluma_deg, pluma_extension, gancho_drop, underlift_offset_y, underlift_ext, estabilizadores_abajo, _gancho_altura_manual)


func _aplicar_estabilizadores_visual(bajar: bool) -> void:
	_reproducir_sfx(_sfx_estab, -4.0, 0.92 if bajar else 1.12)
	var dy: float = -0.22 if bajar else 0.0
	for i in range(_partes_estab.size()):
		if is_instance_valid(_partes_estab[i]):
			var tw := create_tween()
			tw.tween_property(_partes_estab[i], "position", _bases_estab[i] + Vector3(0.0, dy, 0.0), 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(_btn_estab):
		_btn_estab.text = "SUBIR ESTAB." if bajar else "BAJAR ESTAB."


# ══════════════════════════════════════════════════════════════════════════════
#  SISTEMA DE AUDIO PROCEDURAL AVANZADO (Hidráulica + Winche + Cadenas + Tope)
# ══════════════════════════════════════════════════════════════════════════════
func _inicializar_audio_grua() -> void:
	if _audio_inicializado:
		return
	_audio_inicializado = true
	# 1. Generador continuo para bomba hidráulica + válvula + winche mecánico
	_audio_hyd = AudioStreamPlayer3D.new()
	_audio_hyd.name = "AudioGruaHidraulico"
	_audio_hyd.unit_size = 10.0
	_audio_hyd.max_distance = 45.0
	_audio_hyd.volume_db = -10.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.14
	_audio_hyd.stream = gen
	add_child(_audio_hyd)
	_audio_hyd.play()
	_audio_hyd_pb = _audio_hyd.get_stream_playback() as AudioStreamGeneratorPlayback

	# 2. Reproductor de impactos metálicos / neumáticos (enganche, soltar, tope, estabilizadores)
	_audio_sfx = AudioStreamPlayer3D.new()
	_audio_sfx.name = "AudioGruaSFX"
	_audio_sfx.unit_size = 12.0
	_audio_sfx.max_distance = 55.0
	add_child(_audio_sfx)

	_sfx_clank = _generar_wav_clank()
	_sfx_soltar = _generar_wav_soltar()
	_sfx_tope = _generar_wav_tope()
	_sfx_estab = _generar_wav_estab()


func _reproducir_sfx(wav: AudioStreamWAV, vol_db: float = -4.0, pitch: float = 1.0) -> void:
	if not is_instance_valid(_audio_sfx) or wav == null:
		return
	_audio_sfx.stream = wav
	_audio_sfx.volume_db = vol_db
	_audio_sfx.pitch_scale = pitch
	_audio_sfx.play()


func _actualizar_audio_procedural(delta: float, hyd_load: float, winch_load: float, con_carga: bool) -> void:
	if _audio_hyd_pb == null:
		return
	_hyd_intensidad_suave = lerpf(_hyd_intensidad_suave, hyd_load, clampf(delta * 6.5, 0.0, 1.0))
	_winch_intensidad_suave = lerpf(_winch_intensidad_suave, winch_load, clampf(delta * 8.0, 0.0, 1.0))

	var frames: int = _audio_hyd_pb.get_frames_available()
	if frames <= 0:
		return

	var total_act: float = maxf(_hyd_intensidad_suave, _winch_intensidad_suave)
	if total_act < 0.015:
		for _i in range(frames):
			_audio_hyd_pb.push_frame(Vector2.ZERO)
		return

	var sr: float = 22050.0
	var carga_mult: float = 0.86 if con_carga else 1.0
	var freq_pump: float = (92.0 + _hyd_intensidad_suave * 42.0) * carga_mult
	var freq_winch: float = (210.0 + _winch_intensidad_suave * 115.0) * carga_mult

	for _i in range(frames):
		# Bomba hidráulica (armónicos cálidos + ligera resonancia de aceite)
		_hyd_phase_a = fmod(_hyd_phase_a + freq_pump / sr, 1.0)
		_hyd_phase_b = fmod(_hyd_phase_b + (freq_pump * 2.02) / sr, 1.0)
		var pump: float = (sin(_hyd_phase_a * TAU) * 0.55 + sin(_hyd_phase_b * TAU) * 0.25) * _hyd_intensidad_suave * 0.26

		# Siseo de aceite a presión por válvula spool (ruido blanco filtrado paso bajo)
		var raw_n: float = randf_range(-1.0, 1.0)
		_hyd_noise_lp += (raw_n - _hyd_noise_lp) * (0.10 + _hyd_intensidad_suave * 0.14)
		var hiss: float = _hyd_noise_lp * (_hyd_intensidad_suave * 0.22 + _winch_intensidad_suave * 0.06)

		# Winche mecánico (zumbido de engranaje + trinquete metálico periódico)
		_hyd_phase_winch = fmod(_hyd_phase_winch + freq_winch / sr, 1.0)
		_hyd_click_t += (7.5 + _winch_intensidad_suave * 14.0) / sr
		var click_env: float = 0.0
		if _hyd_click_t >= 1.0:
			_hyd_click_t = 0.0
			click_env = 1.0
		var gear: float = (sin(_hyd_phase_winch * TAU) * 0.35 + raw_n * click_env * 0.55) * _winch_intensidad_suave * 0.22

		var s: float = clampf(pump + hiss + gear, -0.85, 0.85)
		_audio_hyd_pb.push_frame(Vector2(s, s))


func _empaquetar_wav(samples: PackedFloat32Array, sr: int = 22050) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = bytes
	return wav


func _generar_wav_clank() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.48
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env1: float = exp(-t * 14.0)
		var env2: float = exp(-maxf(0.0, t - 0.08) * 18.0) if t > 0.08 else 0.0
		var body: float = sin(TAU * 135.0 * t) * 0.45 + sin(TAU * 420.0 * t) * 0.30 + sin(TAU * 980.0 * t) * 0.18
		var chain: float = sin(TAU * 1480.0 * t) * 0.22 + randf_range(-1.0, 1.0) * 0.18
		buf[i] = clampf(body * env1 + chain * env2 * 0.75, -0.95, 0.95)
	return _empaquetar_wav(buf, sr)


func _generar_wav_soltar() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.42
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		lp += (randf_range(-1.0, 1.0) - lp) * 0.16
		var hiss: float = lp * exp(-t * 5.8) * 0.65
		var thud: float = sin(TAU * (95.0 - t * 40.0) * t) * exp(-t * 18.0) * 0.55
		buf[i] = clampf(hiss + thud, -0.95, 0.95)
	return _empaquetar_wav(buf, sr)


func _generar_wav_tope() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.22
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var thud: float = sin(TAU * (78.0 - t * 35.0) * t) * exp(-t * 20.0) * 0.65
		var groan: float = sin(TAU * 165.0 * t) * exp(-t * 12.0) * 0.22
		buf[i] = clampf(thud + groan, -0.95, 0.95)
	return _empaquetar_wav(buf, sr)


func _generar_wav_estab() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.62
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		lp += (randf_range(-1.0, 1.0) - lp) * 0.12
		var pneu: float = lp * (1.0 - t / dur) * 0.35 + sin(TAU * 110.0 * t) * 0.12
		var hit: float = (sin(TAU * 68.0 * maxf(0.0, t - 0.45)) * exp(-maxf(0.0, t - 0.45) * 24.0) * 0.72) if t > 0.45 else 0.0
		buf[i] = clampf(pneu + hit, -0.95, 0.95)
	return _empaquetar_wav(buf, sr)


# ══════════════════════════════════════════════════════════════════════════════
#  REMOLQUE POR DEFENSA DELANTERA O TRASERA (SIN COLISIÓN NI ENGANCHE CENTRAL)
# ══════════════════════════════════════════════════════════════════════════════
func _obtener_punto_underlift_global() -> Vector3:
	if not is_instance_valid(_vehiculo):
		return global_position
	return _vehiculo.to_global(Vector3(0.0, 0.42 + underlift_offset_y, 5.15 + underlift_ext))


func _obtener_mitad_largo_vehiculo(rb: RigidBody3D) -> float:
	var max_z := 2.2
	for ch in rb.find_children("*", "CollisionShape3D", true, false):
		var cs := ch as CollisionShape3D
		if cs.shape is BoxShape3D:
			var bx := cs.shape as BoxShape3D
			var lz := absf(cs.position.z) + bx.size.z * 0.5
			if lz > max_z and lz < 8.0:
				max_z = lz
	return max_z


func _buscar_vehiculo_cercano() -> RigidBody3D:
	if not is_instance_valid(_vehiculo) or not get_tree():
		return null
	var hitch_pos := _obtener_punto_underlift_global()
	var mejor: RigidBody3D = null
	var mejor_dist := radio_deteccion_remolque
	var candidatos: Array[Node] = []
	for grp in ["vehiculo", "vehiculo_jugador", "Vehiculo", "trafico"]:
		for n in get_tree().get_nodes_in_group(grp):
			if not candidatos.has(n):
				candidatos.append(n)
	if candidatos.is_empty() and get_tree().current_scene:
		candidatos = get_tree().current_scene.find_children("*", "RigidBody3D", true, false)

	for c in candidatos:
		if not (c is RigidBody3D) or not is_instance_valid(c):
			continue
		var rb := c as RigidBody3D
		if rb == _vehiculo or rb == _vehiculo_remolcado:
			continue
		var d := hitch_pos.distance_to(rb.global_position)
		if d < mejor_dist:
			mejor_dist = d
			mejor = rb
	return mejor


func enganchar_vehiculo_cercano() -> void:
	if is_instance_valid(_vehiculo_remolcado) or not is_instance_valid(_vehiculo):
		return
	var target := _buscar_vehiculo_cercano()
	if not target:
		_notificar("No hay ningun vehiculo cerca (< 12 m de la grua).", "alerta")
		return

	# Detectar si está más cerca el FRENTE (-Z) o la COLA (+Z) del vehículo objetivo
	var hitch_global := _obtener_punto_underlift_global()
	var half_len := _obtener_mitad_largo_vehiculo(target)
	var front_world := target.to_global(Vector3(0, 0, -half_len))
	var rear_world := target.to_global(Vector3(0, 0, half_len))
	var enganchar_frente := hitch_global.distance_to(front_world) <= hitch_global.distance_to(rear_world)

	# 1. Excepción mutua de colisión para evitar que se bugeen o salten
	_vehiculo.add_collision_exception_with(target)
	target.add_collision_exception_with(_vehiculo)

	# 2. Despertar y liberar 100% los frenos del vehículo objetivo (llanta_pesada y llanta auto)
	_target_damp_prev = target.linear_damp
	target.set_meta("en_remolque_grua", true)
	target.linear_damp = 0.02
	target.freeze = false
	target.sleeping = false
	target.linear_velocity = Vector3.ZERO
	target.angular_velocity = Vector3.ZERO
	for prop in ["freno_mano", "freno_mano_activo", "motor_apagado"]:
		if prop in target:
			target.set(prop, false)

	# 3. Colocar el vehículo AFUERA de la grúa, enganchado EXACTAMENTE de su defensa delantera o trasera
	var gap: float = 0.35
	var center_z_behind: float = 5.15 + underlift_ext + gap + half_len
	var new_center: Vector3 = _vehiculo.to_global(Vector3(0.0, 0.0, center_z_behind))
	target.global_position = Vector3(new_center.x, _vehiculo.global_position.y + 0.06, new_center.z)
	# Si se engancha del frente (-Z), mira hacia la grúa (misma rotación Y). Si es de atrás (+Z), mira opuesto (+PI)
	var target_yaw: float = _vehiculo.global_rotation.y + (0.0 if enganchar_frente else PI)
	target.global_rotation = Vector3(0.0, target_yaw, 0.0)
	_target_bumper_local = Vector3(0.0, 0.46, -half_len if enganchar_frente else half_len)
	_lift_altura_actual = 0.0

	# 4. Crear Generic6DOFJoint3D articulada justo en la DEFENSA/UNDERLIFT (NO en el centro!)
	if is_instance_valid(_joint_remolque):
		_joint_remolque.queue_free()
	_joint_remolque = Generic6DOFJoint3D.new()
	_joint_remolque.name = "JointRemolqueGrua"
	_vehiculo.add_child(_joint_remolque)
	_joint_remolque.global_position = _vehiculo.to_global(Vector3(0.0, 0.48, 5.15 + underlift_ext + gap * 0.5))
	_joint_remolque.node_a = _vehiculo.get_path()
	_joint_remolque.node_b = target.get_path()

	# Permitir giro lateral (yaw) y cabeceo suave (pitch) para poder subir/bajar la trompa o cola
	_joint_remolque.set_flag_x(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	_joint_remolque.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	_joint_remolque.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	_joint_remolque.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.02)
	_joint_remolque.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT,  0.02)
	_joint_remolque.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.08)
	_joint_remolque.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT,  1.15)
	_joint_remolque.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.06)
	_joint_remolque.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT,  0.06)

	_joint_remolque.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
	_joint_remolque.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, deg_to_rad(-62.0))
	_joint_remolque.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, deg_to_rad(62.0))
	_joint_remolque.set_flag_x(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
	_joint_remolque.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, deg_to_rad(-28.0))
	_joint_remolque.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, deg_to_rad(28.0))

	_vehiculo_remolcado = target
	_engancho_frente = enganchar_frente
	_gancho_altura_manual = 0.25
	var mi_peer: int = multiplayer.get_unique_id() if _en_red_multijugador() else 1
	target.set_meta("remolcado_por_peer", mi_peer)
	_reproducir_sfx(_sfx_clank, -2.0, randf_range(0.94, 1.06))
	_aplicar_poses_grua()
	_actualizar_etiquetas_hud()
	if _en_red_multijugador() and _es_autoridad_local():
		_rpc_grua_enganchar.rpc(String(target.name), enganchar_frente, _target_bumper_local, mi_peer)
	var lado_txt: String = "del frente" if enganchar_frente else "de atras"
	_notificar("Enganchado %s: %s. Sube el gancho, la pluma o el underlift." % [lado_txt, target.name], "exito")


func soltar_vehiculo() -> void:
	var target_name: String = String(_vehiculo_remolcado.name) if is_instance_valid(_vehiculo_remolcado) else ""
	if is_instance_valid(_joint_remolque):
		_joint_remolque.queue_free()
		_joint_remolque = null
	if is_instance_valid(_vehiculo_remolcado):
		if _vehiculo_remolcado.has_meta("en_remolque_grua"):
			_vehiculo_remolcado.remove_meta("en_remolque_grua")
		if _vehiculo_remolcado.has_meta("remolcado_por_peer"):
			_vehiculo_remolcado.remove_meta("remolcado_por_peer")
		_vehiculo_remolcado.linear_damp = _target_damp_prev
		if is_instance_valid(_vehiculo):
			_vehiculo.remove_collision_exception_with(_vehiculo_remolcado)
			_vehiculo_remolcado.remove_collision_exception_with(_vehiculo)
	var nombre: String = target_name if target_name != "" else "vehiculo"
	_vehiculo_remolcado = null
	_mp_target_pose_valida = false
	_lift_altura_actual = 0.0
	_gancho_altura_manual = 0.0
	_reproducir_sfx(_sfx_soltar, -3.0, randf_range(0.95, 1.05))
	_aplicar_poses_grua()
	_actualizar_etiquetas_hud()
	if _en_red_multijugador() and _es_autoridad_local() and target_name != "":
		_rpc_grua_soltar.rpc(target_name)
	_notificar("Remolque soltado: %s" % nombre, "info")


# ══════════════════════════════════════════════════════════════════════════════
#  MULTIJUGADOR — RPCs para remolcar vehículos de otros jugadores en vivo
# ══════════════════════════════════════════════════════════════════════════════
func _en_red_multijugador() -> bool:
	return multiplayer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _es_autoridad_local() -> bool:
	if not _en_red_multijugador():
		return true
	if is_instance_valid(_vehiculo) and _vehiculo.has_method("es_autoridad_local"):
		return bool(_vehiculo.call("es_autoridad_local"))
	return is_multiplayer_authority()


func _buscar_vehiculo_por_nombre(nombre_veh: String) -> RigidBody3D:
	if nombre_veh == "" or not get_tree():
		return null
	var n: Node = get_tree().root.find_child(nombre_veh, true, false)
	if n is RigidBody3D and is_instance_valid(n):
		return n as RigidBody3D
	return null


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grua_enganchar(nombre_veh: String, enganchar_frente: bool, bumper_local: Vector3, owner_grua_peer: int) -> void:
	var target: RigidBody3D = _buscar_vehiculo_por_nombre(nombre_veh)
	if not is_instance_valid(target):
		return
	_target_freeze_prev = target.freeze
	_target_damp_prev = target.linear_damp
	target.set_meta("en_remolque_grua", true)
	target.set_meta("remolcado_por_peer", owner_grua_peer)
	# En peers remotos (incluido el dueño original del vehículo) se mueve cinemáticamente guiado por la grúa
	target.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	target.freeze = true
	if is_instance_valid(_vehiculo):
		_vehiculo.add_collision_exception_with(target)
		target.add_collision_exception_with(_vehiculo)
	_vehiculo_remolcado = target
	_engancho_frente = enganchar_frente
	_target_bumper_local = bumper_local
	_mp_target_remoto_pos = target.global_position
	_mp_target_remoto_rot = target.global_rotation
	_mp_target_pose_valida = true
	_reproducir_sfx(_sfx_clank, -2.0, randf_range(0.94, 1.06))
	_aplicar_poses_grua()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grua_soltar(nombre_veh: String) -> void:
	var target: RigidBody3D = _buscar_vehiculo_por_nombre(nombre_veh)
	if is_instance_valid(target):
		if target.has_meta("en_remolque_grua"):
			target.remove_meta("en_remolque_grua")
		if target.has_meta("remolcado_por_peer"):
			target.remove_meta("remolcado_por_peer")
		target.linear_damp = _target_damp_prev
		if is_instance_valid(_vehiculo):
			_vehiculo.remove_collision_exception_with(target)
			target.remove_collision_exception_with(_vehiculo)
		# El dueño original recupera el control físico real; los demás lo mantienen cinemático
		var soy_dueno: bool = target.is_multiplayer_authority()
		target.freeze = not soy_dueno
		if soy_dueno:
			target.sleeping = false
	_vehiculo_remolcado = null
	_mp_target_pose_valida = false
	_lift_altura_actual = 0.0
	_gancho_altura_manual = 0.0
	_reproducir_sfx(_sfx_soltar, -3.0, randf_range(0.95, 1.05))
	_aplicar_poses_grua()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_grua_sync_articulacion(p_deg: float, p_ext: float, g_drop: float, ul_y: float, ul_ext: float, estab: bool, g_alt: float) -> void:
	_remoto_pluma_deg = p_deg
	_remoto_ext = p_ext
	_remoto_gancho_drop = g_drop
	_remoto_ul_y = ul_y
	_remoto_ul_ext = ul_ext
	_remoto_gancho_alt = g_alt
	_remoto_art_valida = true
	if estabilizadores_abajo != estab:
		estabilizadores_abajo = estab
		_aplicar_estabilizadores_visual(estab)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_grua_sync_remolcado(nombre_veh: String, pos: Vector3, rot: Vector3, lin_v: Vector3, ang_v: Vector3) -> void:
	if not is_instance_valid(_vehiculo_remolcado):
		_vehiculo_remolcado = _buscar_vehiculo_por_nombre(nombre_veh)
	if not is_instance_valid(_vehiculo_remolcado):
		return
	_mp_target_remoto_pos = pos
	_mp_target_remoto_rot = rot
	_mp_target_pose_valida = true
	_vehiculo_remolcado.linear_velocity = lin_v
	_vehiculo_remolcado.angular_velocity = ang_v


# ══════════════════════════════════════════════════════════════════════════════
#  HUD DUAL-JOYSTICK CON ICONOS SVG (Estilo ControlGruaHUD.gd)
# ══════════════════════════════════════════════════════════════════════════════
func _actualizar_visibilidad_hud() -> void:
	if not is_instance_valid(_canvas) or not is_instance_valid(_vehiculo):
		return
	var en_conduccion: bool = _es_autoridad_local() and (bool(_vehiculo.get("activo")) if ("activo" in _vehiculo) else false)
	_canvas.visible = en_conduccion
	if not en_conduccion and modo_gancho:
		set_modo_gancho(false)


func _ocultar_todas_ui_vehiculo() -> void:
	if not get_tree():
		return
	var candidatos: Array[CanvasLayer] = []
	if is_instance_valid(_vehiculo):
		var prop_ui: Variant = _vehiculo.get("ui_vehiculo")
		if prop_ui is CanvasLayer and is_instance_valid(prop_ui):
			candidatos.append(prop_ui as CanvasLayer)
	for cl in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if cl == _canvas:
			continue
		var scr: Script = cl.get_script() as Script
		var scr_path: String = scr.resource_path if scr else ""
		if String(cl.name) == "UIVehiculo" or scr_path.ends_with("ui_vehiculo.gd"):
			var cl_layer := cl as CanvasLayer
			if not candidatos.has(cl_layer):
				candidatos.append(cl_layer)
	for cl_layer in candidatos:
		if cl_layer.visible:
			if not _ui_vehiculos_ocultos.has(cl_layer):
				_ui_vehiculos_ocultos.append(cl_layer)
			cl_layer.hide()
			cl_layer.visible = false
			cl_layer.set_process_input(false)


func _restaurar_ui_vehiculo() -> void:
	for cl_layer in _ui_vehiculos_ocultos:
		if is_instance_valid(cl_layer):
			cl_layer.visible = true
			cl_layer.show()
			cl_layer.set_process_input(true)
	_ui_vehiculos_ocultos.clear()


func _posicionar_toggle_row(en_modo_gancho: bool) -> void:
	if not is_instance_valid(_toggle_panel):
		return
	if en_modo_gancho:
		# Centro inferior, agrupado limpiamente arriba de ESTAB. y ENGANCHAR (entre los dos joysticks)
		_toggle_panel.anchor_left = 0.5; _toggle_panel.anchor_right = 0.5
		_toggle_panel.anchor_top = 1.0; _toggle_panel.anchor_bottom = 1.0
		_toggle_panel.offset_left = -132.0; _toggle_panel.offset_right = 132.0
		_toggle_panel.offset_top = -284.0; _toggle_panel.offset_bottom = -196.0
	else:
		# Arriba de FilaFrenosAux (freno mano y motor) en modo conducción
		_toggle_panel.anchor_left = 1.0; _toggle_panel.anchor_right = 1.0
		_toggle_panel.anchor_top = 1.0; _toggle_panel.anchor_bottom = 1.0
		_toggle_panel.offset_left = -448.0; _toggle_panel.offset_right = -184.0
		_toggle_panel.offset_top = -376.0; _toggle_panel.offset_bottom = -286.0


func set_modo_gancho(activo: bool) -> void:
	modo_gancho = activo
	if activo:
		_inicializar_audio_grua()
	joy_izq = Vector2.ZERO
	joy_der = Vector2.ZERO
	_ji_dedo = -1
	_jd_dedo = -1
	_cam_dedo = -1
	_actualizar_shader_joy(_ji_rect, Vector2.ZERO)
	_actualizar_shader_joy(_jd_rect, Vector2.ZERO)

	# Ocultar TODAS las UIVehiculo mientras se usa el modo Gancho para CERO superposición
	if activo:
		_ocultar_todas_ui_vehiculo()
	else:
		_restaurar_ui_vehiculo()

	_posicionar_toggle_row(activo)

	if is_instance_valid(_btn_modo_conducir):
		_estilar_btn_toggle(_btn_modo_conducir, not activo)
	if is_instance_valid(_btn_modo_gancho):
		_estilar_btn_toggle(_btn_modo_gancho, activo)
	if is_instance_valid(_grupo_gancho_ui):
		_grupo_gancho_ui.visible = activo
	if is_instance_valid(_panel_tel):
		_panel_tel.visible = activo
	_actualizar_etiquetas_hud()


func _actualizar_etiquetas_hud() -> void:
	if is_instance_valid(_lbl_estado):
		var rem_txt := "REMOLCANDO" if is_instance_valid(_vehiculo_remolcado) else "LIBRE"
		_lbl_estado.text = "PLUMA %.0f°  •  EXT %.1fm  •  GANCHO %.1fm  •  %s" % [
			pluma_deg, pluma_extension, gancho_drop, rem_txt
		]
	if is_instance_valid(_btn_remolcar):
		var nuevo_txt: String = ""
		var nuevo_bg: Color = C_BG_BTN
		var nuevo_borde: Color = C_AMBER
		if is_instance_valid(_vehiculo_remolcado):
			nuevo_txt = "SOLTAR · " + String(_vehiculo_remolcado.name)
			nuevo_bg = C_CRIMSON
			nuevo_borde = C_CRIMSON
		elif is_instance_valid(_vehiculo_cercano):
			var d: float = _obtener_punto_underlift_global().distance_to(_vehiculo_cercano.global_position)
			nuevo_txt = "ENGANCHAR · %s (%.1fm)" % [_vehiculo_cercano.name, d]
			nuevo_bg = Color(0.10, 0.24, 0.16, 0.90)
			nuevo_borde = C_GREEN
		else:
			nuevo_txt = "ACERCA UN VEHICULO (< 12m)"
		if nuevo_txt != _ultimo_txt_remolcar:
			_ultimo_txt_remolcar = nuevo_txt
			_btn_remolcar.text = nuevo_txt
			_estilar_btn_accion(_btn_remolcar, nuevo_bg, nuevo_borde)


func _construir_hud() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "GruaWreckerHUD"
	_canvas.layer = 20
	_canvas.visible = false
	add_child(_canvas)

	# 1. Toggle [Volante | Gancho] en contenedor Automotive Glassmorphism
	_toggle_panel = PanelContainer.new()
	var sb_tog := StyleBoxFlat.new()
	sb_tog.bg_color = C_BG_PANEL
	sb_tog.set_border_width_all(1); sb_tog.border_color = C_BORDER
	sb_tog.set_corner_radius_all(14)
	sb_tog.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb_tog.shadow_size = 8
	sb_tog.set_content_margin_all(8)
	_toggle_panel.add_theme_stylebox_override("panel", sb_tog)
	_canvas.add_child(_toggle_panel)

	_toggle_row = HBoxContainer.new()
	_toggle_row.add_theme_constant_override("separation", 10)
	_toggle_panel.add_child(_toggle_row)
	_posicionar_toggle_row(false)

	_btn_modo_conducir = _crear_btn_icono(ICO_VOLANTE, "Modo Conducir")
	_btn_modo_conducir.pressed.connect(func(): set_modo_gancho(false))
	_toggle_row.add_child(_btn_modo_conducir)

	_btn_modo_gancho = _crear_btn_icono(ICO_GANCHO, "Modo Gancho / Grua")
	_btn_modo_gancho.pressed.connect(func(): set_modo_gancho(true))
	_toggle_row.add_child(_btn_modo_gancho)

	# 2. Telemetría compacta superior izquierda (solo en modo Gancho)
	_panel_tel = PanelContainer.new()
	_panel_tel.visible = false
	_panel_tel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_panel_tel.offset_left = 28; _panel_tel.offset_right = 620
	_panel_tel.offset_top = 24; _panel_tel.offset_bottom = 110
	var pst := StyleBoxFlat.new()
	pst.bg_color = C_BG_PANEL
	pst.set_border_width_all(1); pst.border_color = C_BORDER
	pst.set_corner_radius_all(12); pst.set_content_margin_all(14)
	_panel_tel.add_theme_stylebox_override("panel", pst)
	_canvas.add_child(_panel_tel)

	var vb_t := VBoxContainer.new()
	vb_t.add_theme_constant_override("separation", 4)
	_panel_tel.add_child(vb_t)
	var tag := Label.new()
	tag.text = "KEN T800 GRUA"
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", C_AMBER)
	if _font: tag.add_theme_font_override("font", _font)
	vb_t.add_child(tag)
	_lbl_estado = Label.new()
	_lbl_estado.add_theme_font_size_override("font_size", 16)
	_lbl_estado.add_theme_color_override("font_color", C_MUTED)
	vb_t.add_child(_lbl_estado)

	# 3. Grupo de DOBLE JOYSTICK + BOTÓN ENGANCHAR + ESTABILIZADORES
	_grupo_gancho_ui = Control.new()
	_grupo_gancho_ui.visible = false
	_grupo_gancho_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grupo_gancho_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_grupo_gancho_ui)

	var joy_mat_base: ShaderMaterial = null
	if ResourceLoader.exists(SHADER_JOY):
		joy_mat_base = ShaderMaterial.new()
		joy_mat_base.shader = load(SHADER_JOY) as Shader

	_ji_rect = _crear_joystick_con_iconos(
		Control.PRESET_BOTTOM_LEFT, Vector2(64, -520), Vector2(440, 440),
		joy_mat_base.duplicate() as ShaderMaterial if joy_mat_base else null,
		"GANCHO / LIFT",
		DIR_ICOS + "ico_gancho_subir.svg",
		DIR_ICOS + "ico_gancho_bajar.svg",
		DIR_ICOS + "ico_brazo_subir.svg",
		DIR_ICOS + "ico_brazo_bajar.svg",
		_grupo_gancho_ui
	)

	_jd_rect = _crear_joystick_con_iconos(
		Control.PRESET_BOTTOM_RIGHT, Vector2(-504, -520), Vector2(440, 440),
		joy_mat_base.duplicate() as ShaderMaterial if joy_mat_base else null,
		"PLUMA",
		DIR_ICOS + "ico_brazo_subir.svg",
		DIR_ICOS + "ico_brazo_bajar.svg",
		DIR_ICOS + "ico_brazo_recoger.svg",
		DIR_ICOS + "ico_brazo_estirar.svg",
		_grupo_gancho_ui
	)

	# Botón central inferior: ENGANCHAR / SOLTAR VEHICULO
	_btn_remolcar = Button.new()
	_btn_remolcar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_btn_remolcar.offset_left = -290; _btn_remolcar.offset_right = 290
	_btn_remolcar.offset_top = -114; _btn_remolcar.offset_bottom = -34
	_btn_remolcar.text = "ACERCA UN VEHICULO (< 12m)"
	_btn_remolcar.add_theme_font_size_override("font_size", 22)
	if _font: _btn_remolcar.add_theme_font_override("font", _font)
	_btn_remolcar.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(ICO_GANCHO):
		_btn_remolcar.icon = load(ICO_GANCHO) as Texture2D
		_btn_remolcar.expand_icon = true
	_estilar_btn_accion(_btn_remolcar, C_BG_BTN, C_AMBER)
	_btn_remolcar.pressed.connect(func():
		if is_instance_valid(_vehiculo_remolcado):
			soltar_vehiculo()
		else:
			enganchar_vehiculo_cercano()
	)
	_grupo_gancho_ui.add_child(_btn_remolcar)

	# Botón compacto estabilizadores justo arriba del botón de enganchar
	_btn_estab = Button.new()
	_btn_estab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_btn_estab.offset_left = -150; _btn_estab.offset_right = 150
	_btn_estab.offset_top = -182; _btn_estab.offset_bottom = -128
	_btn_estab.text = "BAJAR ESTAB."
	_btn_estab.add_theme_font_size_override("font_size", 18)
	if _font: _btn_estab.add_theme_font_override("font", _font)
	_btn_estab.focus_mode = Control.FOCUS_NONE
	_estilar_btn_accion(_btn_estab, C_BG_BTN, C_BORDER)
	_btn_estab.pressed.connect(_toggle_estabilizadores)
	_grupo_gancho_ui.add_child(_btn_estab)

	set_modo_gancho(false)


func _crear_joystick_con_iconos(preset: int, offset_tl: Vector2, tam: Vector2, smat: ShaderMaterial, titulo: String, ico_arriba: String, ico_abajo: String, ico_izq: String, ico_der: String, parent_node: Control) -> ColorRect:
	var wrap := Control.new()
	wrap.set_anchors_and_offsets_preset(preset)
	wrap.offset_left = offset_tl.x; wrap.offset_top = offset_tl.y
	wrap.offset_right = offset_tl.x + tam.x; wrap.offset_bottom = offset_tl.y + tam.y
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_node.add_child(wrap)

	var joy := ColorRect.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joy.color = Color.WHITE
	joy.mouse_filter = Control.MOUSE_FILTER_STOP
	if smat:
		joy.material = smat
		smat.set_shader_parameter("joy_position", Vector2(0.5, 0.5))
		smat.set_shader_parameter("limit_pulse", 0.0)
		smat.set_shader_parameter("run_mode", 0.0)
	wrap.add_child(joy)

	var lbl := Label.new()
	lbl.text = titulo
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	lbl.offset_left = -140; lbl.offset_right = 140
	lbl.offset_top = -42; lbl.offset_bottom = -4
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", C_AMBER)
	if _font: lbl.add_theme_font_override("font", _font)
	wrap.add_child(lbl)

	var sz_i := 58.0
	var cx := tam.x * 0.5; var cy := tam.y * 0.5; var r_off := tam.x * 0.37
	_agregar_icono_dir(wrap, ico_arriba, Vector2(cx - sz_i * 0.5, cy - r_off - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_abajo,  Vector2(cx - sz_i * 0.5, cy + r_off - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_izq,    Vector2(cx - r_off - sz_i * 0.5, cy - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_der,    Vector2(cx + r_off - sz_i * 0.5, cy - sz_i * 0.5), sz_i)
	return joy


func _agregar_icono_dir(parent_c: Control, ruta: String, pos: Vector2, sz: float) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var tr := TextureRect.new()
	tr.texture = load(ruta) as Texture2D
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = pos; tr.size = Vector2(sz, sz)
	tr.modulate = Color(1, 1, 1, 0.88)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_c.add_child(tr)


# ── Manejo táctil y ratón: dos joysticks + órbita libre de cámara en ambos lados ──
func _punto_sobre_ui_gancho(pos: Vector2) -> bool:
	for ctrl in [_ji_rect, _jd_rect, _toggle_panel, _btn_remolcar, _btn_estab, _panel_tel]:
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree() and ctrl.get_global_rect().has_point(pos):
			return true
	return false


func _rotar_camara_vehiculo(delta_p: Vector2) -> void:
	if not is_instance_valid(_vehiculo):
		return
	var cam_mgr := _vehiculo.find_child("CameraManager", true, false)
	if cam_mgr and cam_mgr.has_method("_distribuir_entrada_camara"):
		cam_mgr.call("_distribuir_entrada_camara", delta_p)
	elif _vehiculo.has_method("_on_camara_movida"):
		_vehiculo.call("_on_camara_movida", delta_p)


func _input(event: InputEvent) -> void:
	if not _es_autoridad_local() or not modo_gancho or not is_instance_valid(_canvas) or not _canvas.visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _ji_dedo == -1 and _punto_en(_ji_rect, st.position):
				_ji_dedo = st.index; _actualizar_joy(_ji_rect, st.position, true)
			elif _jd_dedo == -1 and _punto_en(_jd_rect, st.position):
				_jd_dedo = st.index; _actualizar_joy(_jd_rect, st.position, false)
			elif _cam_dedo == -1 and not _punto_sobre_ui_gancho(st.position):
				_cam_dedo = st.index; _cam_pos_prev = st.position
		else:
			if st.index == _ji_dedo:
				_ji_dedo = -1; joy_izq = Vector2.ZERO; _actualizar_shader_joy(_ji_rect, Vector2.ZERO)
			elif st.index == _jd_dedo:
				_jd_dedo = -1; joy_der = Vector2.ZERO; _actualizar_shader_joy(_jd_rect, Vector2.ZERO)
			elif st.index == _cam_dedo:
				_cam_dedo = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _ji_dedo:
			_actualizar_joy(_ji_rect, sd.position, true)
		elif sd.index == _jd_dedo:
			_actualizar_joy(_jd_rect, sd.position, false)
		elif sd.index == _cam_dedo:
			var dp := sd.position - _cam_pos_prev
			_cam_pos_prev = sd.position
			_rotar_camara_vehiculo(dp)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		var mb := event as InputEventMouseButton
		var id_m := 99 if mb.button_index == MOUSE_BUTTON_LEFT else 98
		if mb.pressed:
			if id_m == 99 and _punto_en(_ji_rect, mb.position):
				_ji_dedo = id_m; _actualizar_joy(_ji_rect, mb.position, true)
			elif id_m == 99 and _punto_en(_jd_rect, mb.position):
				_jd_dedo = id_m; _actualizar_joy(_jd_rect, mb.position, false)
			elif _cam_dedo == -1 and (id_m == 98 or not _punto_sobre_ui_gancho(mb.position)):
				_cam_dedo = id_m; _cam_pos_prev = mb.position
		else:
			if _ji_dedo == id_m:
				_ji_dedo = -1; joy_izq = Vector2.ZERO; _actualizar_shader_joy(_ji_rect, Vector2.ZERO)
			if _jd_dedo == id_m:
				_jd_dedo = -1; joy_der = Vector2.ZERO; _actualizar_shader_joy(_jd_rect, Vector2.ZERO)
			if _cam_dedo == id_m:
				_cam_dedo = -1
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _ji_dedo == 99:
			_actualizar_joy(_ji_rect, mm.position, true)
		elif _jd_dedo == 99:
			_actualizar_joy(_jd_rect, mm.position, false)
		elif _cam_dedo == 99 or _cam_dedo == 98:
			var dp_m := mm.position - _cam_pos_prev
			_cam_pos_prev = mm.position
			_rotar_camara_vehiculo(dp_m)


func _punto_en(ctrl: Control, pos: Vector2) -> bool:
	return is_instance_valid(ctrl) and ctrl.is_visible_in_tree() and ctrl.get_global_rect().has_point(pos)


func _actualizar_joy(rect: ColorRect, pos_global: Vector2, es_izq: bool) -> void:
	if not is_instance_valid(rect):
		return
	var r := rect.get_global_rect()
	var radio := r.size.x * 0.42
	var delta_v := (pos_global - r.get_center()) / maxf(1.0, radio)
	if delta_v.length() > 1.0:
		delta_v = delta_v.normalized()
	if es_izq:
		joy_izq = delta_v
	else:
		joy_der = delta_v
	_actualizar_shader_joy(rect, delta_v)


func _actualizar_shader_joy(rect: ColorRect, vec: Vector2) -> void:
	if is_instance_valid(rect) and rect.material is ShaderMaterial:
		var sm := rect.material as ShaderMaterial
		sm.set_shader_parameter("joy_position", Vector2(0.5, 0.5) + vec * 0.34)
		sm.set_shader_parameter("limit_pulse", clampf(vec.length(), 0.0, 1.0))


func _crear_btn_icono(ruta_ico: String, tooltip: String) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(80, 72)
	b.tooltip_text = tooltip
	b.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(ruta_ico):
		b.icon = load(ruta_ico) as Texture2D
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _estilar_btn_toggle(b: Button, activo: bool) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.88, 0.68, 0.28, 0.28) if activo else C_BG_BTN
	st.set_border_width_all(1)
	if activo:
		st.border_width_bottom = 3
	st.border_color = C_AMBER if activo else C_BORDER
	st.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("icon_normal_color", C_AMBER if activo else C_TEXT)


func _estilar_btn_accion(b: Button, bg: Color, border: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_border_width_all(1); st.border_color = border
	st.set_corner_radius_all(12)
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = bg.lightened(0.10); hov.border_color = C_AMBER
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", C_TEXT)


func _notificar(msg: String, tipo: String = "info") -> void:
	var nm: Node = get_node_or_null("/root/NotificationManager")
	if nm and nm.has_method("mostrar_notificacion"):
		nm.call("mostrar_notificacion", msg, tipo)
		return
	var cel: Node = get_node_or_null("/root/CelularUI")
	if cel and cel.has_method("notificar"):
		cel.call("notificar", msg, tipo)
		return
	print("[GruaWreckerController] ", msg)
