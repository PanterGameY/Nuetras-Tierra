class_name ControladorTrafico
extends Node3D

const RoadSegment = preload("res://addons/road-generator/nodes/road_segment.gd")

signal trafico_actualizado()
signal nodo_trafico_seleccionado(hay_seleccion: bool, info: Dictionary)

var road_container: RoadContainer = null
var modo_trafico_activo: bool = false

var _malla_paths: MeshInstance3D = null
var _immediate_paths: ImmediateMesh = null
var _mat_paths: StandardMaterial3D = null
var _contenedor_cuadrados: Node3D = null
var _nodos_cuadrados: Array[Dictionary] = []
var _puntos_centro_cruce: Array[Dictionary] = []
var _sprites_prioridad: Array[Dictionary] = []
var _cruce_prioridad_activo: RoadIntersection = null
var _mostrar_prioridades_cruce: bool = false
var _panel_3d_viewport: SubViewport = null
var _panel_3d_sprite: Sprite3D = null
var _panel_3d_btn_box: PanelContainer = null
var _panel_3d_btn_lbl: Label = null
var _nodo_origen_sel: Dictionary = {}
var _nodo_destino_sel: Dictionary = {}

var _mesh_cuadrado: BoxMesh = null
var _mesh_punto_centro: SphereMesh = null
var _mat_entrada: StandardMaterial3D = null
var _mat_salida: StandardMaterial3D = null
var _mat_seleccionado: StandardMaterial3D = null
var _mat_destino_activo: StandardMaterial3D = null
var _mat_centro_cruce: StandardMaterial3D = null
var _tex_prio_prioridad: Texture2D = null
var _tex_prio_pare: Texture2D = null
var _tex_prio_ceda: Texture2D = null

func _ready() -> void:
	_inicializar_recursos()

func _inicializar_recursos() -> void:
	_malla_paths = MeshInstance3D.new()
	_malla_paths.name = "MallaPathsTrafico"
	_immediate_paths = ImmediateMesh.new()
	_malla_paths.mesh = _immediate_paths
	_mat_paths = StandardMaterial3D.new()
	_mat_paths.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_paths.vertex_color_use_as_albedo = true
	_mat_paths.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_paths.no_depth_test = true
	_mat_paths.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_paths.render_priority = 15
	_malla_paths.material_override = _mat_paths
	_malla_paths.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla_paths.visible = false
	add_child(_malla_paths)

	_contenedor_cuadrados = Node3D.new()
	_contenedor_cuadrados.name = "CuadradosCrucesTrafico"
	_contenedor_cuadrados.visible = false
	add_child(_contenedor_cuadrados)

	_mesh_cuadrado = BoxMesh.new()
	_mesh_cuadrado.size = Vector3(1.45, 0.28, 1.45)

	_mesh_punto_centro = SphereMesh.new()
	_mesh_punto_centro.radius = 1.25
	_mesh_punto_centro.height = 1.25

	_mat_centro_cruce = StandardMaterial3D.new()
	_mat_centro_cruce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_centro_cruce.albedo_color = Color(0.96, 0.96, 0.98, 0.95)
	_mat_centro_cruce.no_depth_test = true
	_mat_centro_cruce.render_priority = 18

	if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_prioridad.png"):
		_tex_prio_prioridad = load("res://recursos/iconos/editor_trafico/prio_prioridad.png")
	if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_pare.png"):
		_tex_prio_pare = load("res://recursos/iconos/editor_trafico/prio_pare.png")
	if ResourceLoader.exists("res://recursos/iconos/editor_trafico/prio_ceda.png"):
		_tex_prio_ceda = load("res://recursos/iconos/editor_trafico/prio_ceda.png")

	_construir_panel_3d_cruce()

func _construir_panel_3d_cruce() -> void:
	_panel_3d_viewport = SubViewport.new()
	_panel_3d_viewport.size = Vector2i(360, 112)
	_panel_3d_viewport.transparent_bg = true
	_panel_3d_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_panel_3d_viewport)

	_panel_3d_btn_box = PanelContainer.new()
	_panel_3d_btn_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.88, 0.68, 0.28, 0.92)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_right = 18
	sb.corner_radius_bottom_left = 18
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_panel_3d_btn_box.add_theme_stylebox_override("panel", sb)
	_panel_3d_viewport.add_child(_panel_3d_btn_box)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	_panel_3d_btn_box.add_child(hbox)

	_panel_3d_btn_lbl = Label.new()
	_panel_3d_btn_lbl.text = "◆ PRIORIDADES"
	_panel_3d_btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_3d_btn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel_3d_btn_lbl.add_theme_font_size_override("font_size", 32)
	_panel_3d_btn_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.98))
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_panel_3d_btn_lbl.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf"))
	hbox.add_child(_panel_3d_btn_lbl)

	_panel_3d_sprite = Sprite3D.new()
	_panel_3d_sprite.name = "Panel3DBotonPrioridades"
	_panel_3d_sprite.texture = _panel_3d_viewport.get_texture()
	_panel_3d_sprite.pixel_size = 0.018
	_panel_3d_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_panel_3d_sprite.no_depth_test = true
	_panel_3d_sprite.render_priority = 20
	_panel_3d_sprite.visible = false
	add_child(_panel_3d_sprite)

	_mat_entrada = StandardMaterial3D.new()
	_mat_entrada.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_entrada.albedo_color = Color(0.22, 0.90, 0.56, 0.95)
	_mat_entrada.no_depth_test = true
	_mat_entrada.render_priority = 16

	_mat_salida = StandardMaterial3D.new()
	_mat_salida.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_salida.albedo_color = Color(0.88, 0.68, 0.28, 0.95)
	_mat_salida.no_depth_test = true
	_mat_salida.render_priority = 16

	_mat_seleccionado = StandardMaterial3D.new()
	_mat_seleccionado.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_seleccionado.albedo_color = Color(0.20, 0.92, 1.0, 1.0)
	_mat_seleccionado.no_depth_test = true
	_mat_seleccionado.render_priority = 17

	_mat_destino_activo = StandardMaterial3D.new()
	_mat_destino_activo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_destino_activo.albedo_color = Color(1.0, 0.88, 0.35, 1.0)
	_mat_destino_activo.no_depth_test = true
	_mat_destino_activo.render_priority = 17

func establecer_modo_trafico_visible(activo: bool) -> void:
	modo_trafico_activo = activo
	if _malla_paths:
		_malla_paths.visible = activo
	if _contenedor_cuadrados:
		_contenedor_cuadrados.visible = activo
	if not activo:
		_nodo_origen_sel = {}
		_nodo_destino_sel = {}
		_cruce_prioridad_activo = null
		_mostrar_prioridades_cruce = false
		if _panel_3d_sprite:
			_panel_3d_sprite.visible = false
		nodo_trafico_seleccionado.emit(false, {})
	else:
		reconstruir_visualizacion_trafico()

func reconstruir_visualizacion_trafico() -> void:
	if not modo_trafico_activo or not road_container or not is_instance_valid(road_container):
		return

	_limpiar_cuadrados()
	_immediate_paths.clear_surfaces()
	_immediate_paths.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Dibujar todos los carriles de segmentos con flechas direccionales
	for obj_seg in road_container.get_segments():
		var seg := obj_seg as RoadSegment
		if not is_instance_valid(seg) or not seg.curve or seg.curve.get_baked_length() < 1.0:
			continue
		var rp_ref: RoadPoint = seg.start_point if is_instance_valid(seg.start_point) else seg.end_point
		if not is_instance_valid(rp_ref):
			continue
		var dirs: Array = rp_ref.traffic_dir
		var n_lanes := dirs.size()
		if n_lanes == 0:
			continue
		var lw := rp_ref.lane_width
		var clen := seg.curve.get_baked_length()
		var pasos := maxi(4, int(ceil(clen / 2.5)))
		var step_arrow := maxi(2, int(round(12.0 / maxf(clen / float(pasos), 1.0))))

		for l_idx in range(n_lanes):
			var d_dir := int(dirs[l_idx])
			if d_dir == RoadPoint.LaneDir.NONE:
				continue
			var lat_off := (float(l_idx) - (float(n_lanes) - 1.0) * 0.5) * lw
			var es_rev := (d_dir != RoadPoint.LaneDir.REVERSE)
			var col_linea := Color(0.25, 0.85, 0.98, 0.88) if not es_rev else Color(0.32, 0.92, 0.62, 0.88)
			_dibujar_linea_carril_segmento(seg, clen, pasos, lat_off, es_rev, col_linea, step_arrow)

	# 2. Dibujar cuadrados de entrada/salida y conexiones en cada cruce
	for obj_i in road_container.get_intersections():
		var inter := obj_i as RoadIntersection
		if not is_instance_valid(inter) or inter.edge_points.is_empty():
			continue
		_crear_punto_centro_cruce(inter)
		_procesar_cruce_trafico(inter)

	# 2b. Dibujar carriles, cuadrados de entrada/salida, flechas y señales de prioridad en cruces procedurales
	for cp_child in road_container.get_children():
		if cp_child is Node3D and cp_child.is_in_group("cruces_procedurales") and not cp_child.is_queued_for_deletion():
			_procesar_cruce_procedural_trafico(cp_child as Node3D)

	_reconstruir_sprites_prioridad()
	_immediate_paths.surface_end()
	_actualizar_materiales_cuadrados()

func _dibujar_linea_carril_segmento(seg: RoadSegment, clen: float, pasos: int, lat_off: float, es_rev: bool, col: Color, step_arrow: int) -> void:
	var pts: Array[Vector3] = []
	var fwds: Array[Vector3] = []
	var lats: Array[Vector3] = []
	for i in range(pasos + 1):
		var s := clen * float(i) / float(pasos)
		var c := seg.to_global(seg.curve.sample_baked(s)) + Vector3(0, 0.32, 0)
		var t_n := clampf(s / clen, 0.0, 1.0)
		var lat_loc := seg._normal_for_offset(seg.curve, t_n)
		var lat_w := (seg.global_transform.basis * lat_loc)
		lat_w.y = 0.0
		lat_w = lat_w.normalized() if lat_w.length_squared() > 0.0001 else Vector3.RIGHT
		var p_n := seg.to_global(seg.curve.sample_baked(minf(clen, s + 0.5)))
		var p_p := seg.to_global(seg.curve.sample_baked(maxf(0.0, s - 0.5)))
		var fwd := p_n - p_p
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
		if es_rev:
			fwd = -fwd
		pts.append(c + lat_w * lat_off)
		fwds.append(fwd)
		lats.append(lat_w)

	for i in range(pasos):
		_agregar_cinta(pts[i], pts[i + 1], lats[i], lats[i + 1], 0.14, col)
		if (i % step_arrow) == (step_arrow / 2):
			_agregar_flecha_3d(pts[i], fwds[i], lats[i], 0.55, 0.95, col)

func _procesar_cruce_procedural_trafico(cp_nodo: Node3D) -> void:
	var cfg_raw: Dictionary = cp_nodo.get_meta("cruce_proc_config", {}) if cp_nodo.has_meta("cruce_proc_config") else {}
	if cfg_raw.is_empty():
		return
	var gen_cp = preload("res://mundo/editor_mapas/GeneradorCruceProcedural.gd")
	var cfg: Dictionary = gen_cp.normalizar_config(cfg_raw)
	var ramales: Array = cfg["ramales"]
	if ramales.size() < 2:
		return
	var centro: Vector3 = cp_nodo.global_position
	var r_nuc: float = float(cfg["radio_nucleo"])
	var ctrl_global: String = str(cfg.get("control_trafico", "pare"))
	var entradas: Dictionary = {}
	var salidas: Dictionary = {}
	var y_pad: float = centro.y + 0.42

	for i in range(ramales.size()):
		var r_d: Dictionary = ramales[i]
		var ang: float = float(r_d["angulo"])
		var ancho: float = float(r_d["ancho"])
		var half_w: float = ancho * 0.5
		var long_r: float = float(r_d.get("longitud", 11.0))
		var ne: int = int(r_d.get("carriles_entrada", 1))
		var ns: int = int(r_d.get("carriles_salida", 1))
		var n_tot: int = maxi(1, ne + ns)
		var w_lane: float = ancho / float(n_tot)
		var rad := Vector3(cos(ang), 0.0, -sin(ang))
		var right := Vector3(sin(ang), 0.0, cos(ang))
		var d_pad: float = r_nuc + minf(long_r - 2.0, 5.5)

		for c in range(ne):
			var lat_e: float = -half_w + (float(c) + 0.5) * w_lane
			var p_e := Vector3(centro.x + rad.x * d_pad + right.x * lat_e, y_pad, centro.z + rad.z * d_pad + right.z * lat_e)
			var clave_e := "e_%d_%d" % [i, c]
			var mi_e := MeshInstance3D.new()
			mi_e.mesh = _mesh_cuadrado
			mi_e.position = p_e
			mi_e.look_at(p_e - rad, Vector3.UP)
			mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_e.material_override = _mat_entrada
			_contenedor_cuadrados.add_child(mi_e)
			var info_e := {"nodo": mi_e, "inter": null, "cruce_proc": cp_nodo, "arm": i, "lane": c, "clave": clave_e, "es_entrada": true, "pos": p_e, "dir": -rad}
			_nodos_cuadrados.append(info_e)
			entradas[clave_e] = info_e

		for c in range(ns):
			var lat_s: float = -half_w + (float(ne) + float(c) + 0.5) * w_lane
			var p_s := Vector3(centro.x + rad.x * d_pad + right.x * lat_s, y_pad, centro.z + rad.z * d_pad + right.z * lat_s)
			var clave_s := "s_%d_%d" % [i, c]
			var mi_s := MeshInstance3D.new()
			mi_s.mesh = _mesh_cuadrado
			mi_s.position = p_s
			mi_s.look_at(p_s + rad, Vector3.UP)
			mi_s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_s.material_override = _mat_salida
			_contenedor_cuadrados.add_child(mi_s)
			var info_s := {"nodo": mi_s, "inter": null, "cruce_proc": cp_nodo, "arm": i, "lane": c, "clave": clave_s, "es_entrada": false, "pos": p_s, "dir": rad}
			_nodos_cuadrados.append(info_s)
			salidas[clave_s] = info_s

		# Señal de prioridad clickable por ramal directamente en modo Tráfico IA
		var prio_r := str(r_d.get("prioridad", ctrl_global))
		var sp := Sprite3D.new()
		sp.texture = _obtener_textura_prioridad(prio_r)
		sp.pixel_size = 0.024
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.render_priority = 19
		var pos_sp := Vector3(centro.x + rad.x * (r_nuc + 3.2), centro.y + 3.2, centro.z + rad.z * (r_nuc + 3.2))
		sp.position = pos_sp
		_contenedor_cuadrados.add_child(sp)
		_sprites_prioridad.append({"sprite": sp, "cruce_proc": cp_nodo, "ramal_idx": i, "pos": pos_sp})

	# Asegurar mapa de conexiones por defecto (cada entrada hacia salidas de otros ramales)
	var mapa: Dictionary = {}
	if cp_nodo.has_meta("conexiones_trafico") and cp_nodo.get_meta("conexiones_trafico") is Dictionary:
		mapa = (cp_nodo.get_meta("conexiones_trafico") as Dictionary).duplicate(true)
	if mapa.is_empty():
		for ke in entradas.keys():
			var arm_e: int = int(entradas[ke]["arm"])
			var dests: Array = []
			for ks in salidas.keys():
				if int(salidas[ks]["arm"]) != arm_e:
					dests.append(ks)
			mapa[ke] = dests
		cp_nodo.set_meta("conexiones_trafico", mapa)

	# Dibujar arcos curvos y flechas de conexión entre carriles
	for ke in mapa.keys():
		if not entradas.has(ke):
			continue
		var p0: Vector3 = entradas[ke]["pos"]
		var d_in: Vector3 = entradas[ke]["dir"]
		var dest_list: Array = mapa[ke]
		var es_sel_o: bool = (not _nodo_origen_sel.is_empty() and _nodo_origen_sel.get("cruce_proc") == cp_nodo and str(_nodo_origen_sel.get("clave", "")) == str(ke))
		var col_c := Color(1.0, 0.80, 0.24, 0.96) if es_sel_o else Color(0.22, 0.88, 0.98, 0.82)
		for ks_raw in dest_list:
			var ks := str(ks_raw)
			if not salidas.has(ks):
				continue
			var p2: Vector3 = salidas[ks]["pos"]
			var d_out: Vector3 = salidas[ks]["dir"]
			var p_mid := Vector3(centro.x, y_pad, centro.z) + (d_in * 0.25 - d_out * 0.25) * r_nuc
			var pasos := 10
			var prev := p0
			for s in range(1, pasos + 1):
				var t := float(s) / float(pasos)
				var u := 1.0 - t
				var pt := (u * u) * p0 + (2.0 * u * t) * p_mid + (t * t) * p2
				var seg_d := pt - prev
				seg_d.y = 0.0
				var lat := Vector3(-seg_d.z, 0.0, seg_d.x).normalized() if seg_d.length_squared() > 0.0001 else Vector3.RIGHT
				_agregar_cinta(prev, pt, lat, lat, 0.13 if es_sel_o else 0.09, col_c)
				if s == pasos / 2 and seg_d.length_squared() > 0.001:
					_agregar_flecha_3d(pt, seg_d.normalized(), lat, 0.42, 0.78, col_c)
				prev = pt


func _procesar_cruce_trafico(inter: RoadIntersection) -> void:
	var conexiones: Dictionary = _asegurar_conexiones_cruce(inter)
	var entradas_cruce: Dictionary = {} # key -> Dictionary
	var salidas_cruce: Dictionary = {}  # key -> Dictionary

	for arm_i in range(inter.edge_points.size()):
		var rp: RoadPoint = inter.edge_points[arm_i]
		if not is_instance_valid(rp):
			continue
		var dir_in := (inter.global_position - rp.global_position)
		dir_in.y = 0.0
		dir_in = dir_in.normalized() if dir_in.length_squared() > 0.001 else Vector3.FORWARD
		var rp_fwd := -rp.global_transform.basis.z
		rp_fwd.y = 0.0
		rp_fwd = rp_fwd.normalized() if rp_fwd.length_squared() > 0.001 else Vector3.FORWARD
		var apunta_al_cruce := rp_fwd.dot(dir_in) >= 0.0
		var lat_arm := Vector3(-dir_in.z, 0.0, dir_in.x)

		var n_lanes := rp.traffic_dir.size()
		var lw := rp.lane_width
		for l_idx in range(n_lanes):
			var d_dir := int(rp.traffic_dir[l_idx])
			if d_dir == RoadPoint.LaneDir.NONE:
				continue
			var lat_off := (float(l_idx) - (float(n_lanes) - 1.0) * 0.5) * lw
			# Alinear signo lateral respecto a rp.basis.x
			var rp_right := rp.global_transform.basis.x
			rp_right.y = 0.0
			rp_right = rp_right.normalized() if rp_right.length_squared() > 0.001 else lat_arm
			var pos_pad := rp.global_position + rp_right * lat_off + dir_in * 1.2 + Vector3(0, 0.42, 0)

			var es_entrada := false
			if d_dir == RoadPoint.LaneDir.FORWARD:
				es_entrada = apunta_al_cruce
			elif d_dir == RoadPoint.LaneDir.REVERSE:
				es_entrada = not apunta_al_cruce

			var clave := "%d_%d" % [arm_i, l_idx]
			var info_pad := _crear_cuadrado_cruce(inter, arm_i, l_idx, es_entrada, pos_pad, dir_in if es_entrada else -dir_in)
			if es_entrada:
				entradas_cruce[clave] = info_pad
			else:
				salidas_cruce[clave] = info_pad

	# Dibujar las curvas de conexión activas dentro del cruce
	var sel_activa: bool = not _nodo_origen_sel.is_empty() and _nodo_origen_sel.get("inter") == inter
	var sel_clave := str(_nodo_origen_sel.get("clave", ""))
	for ent_k in conexiones.keys():
		if not entradas_cruce.has(ent_k):
			continue
		var p_ini: Vector3 = entradas_cruce[ent_k]["pos"]
		var dests: Array = conexiones[ent_k]
		var es_sel_linea: bool = sel_activa and str(ent_k) == sel_clave
		var col_c := Color(0.20, 0.94, 1.0, 0.98) if es_sel_linea else Color(0.88, 0.68, 0.28, 0.72)
		for sal_k in dests:
			if not salidas_cruce.has(sal_k):
				continue
			var p_fin: Vector3 = salidas_cruce[sal_k]["pos"]
			_dibujar_curva_cruce(p_ini, inter.global_position + Vector3(0, 0.42, 0), p_fin, col_c)

func _asegurar_conexiones_cruce(inter: RoadIntersection) -> Dictionary:
	if inter.has_meta("conexiones_trafico"):
		var d = inter.get_meta("conexiones_trafico")
		if d is Dictionary:
			return d
	var mapa: Dictionary = {}
	var entradas: Array[Dictionary] = []
	var salidas: Array[Dictionary] = []
	for arm_i in range(inter.edge_points.size()):
		var rp: RoadPoint = inter.edge_points[arm_i]
		if not is_instance_valid(rp):
			continue
		var dir_in := (inter.global_position - rp.global_position)
		dir_in.y = 0.0
		dir_in = dir_in.normalized() if dir_in.length_squared() > 0.001 else Vector3.FORWARD
		var rp_fwd := -rp.global_transform.basis.z
		rp_fwd.y = 0.0
		rp_fwd = rp_fwd.normalized() if rp_fwd.length_squared() > 0.001 else Vector3.FORWARD
		var apunta := rp_fwd.dot(dir_in) >= 0.0
		for l_idx in range(rp.traffic_dir.size()):
			var d_dir := int(rp.traffic_dir[l_idx])
			if d_dir == RoadPoint.LaneDir.NONE:
				continue
			var es_ent := (d_dir == RoadPoint.LaneDir.FORWARD and apunta) or (d_dir == RoadPoint.LaneDir.REVERSE and not apunta)
			var item := {"arm": arm_i, "clave": "%d_%d" % [arm_i, l_idx]}
			if es_ent:
				entradas.append(item)
			else:
				salidas.append(item)

	for ent in entradas:
		var list_sal: Array = []
		for sal in salidas:
			if int(sal["arm"]) != int(ent["arm"]):
				list_sal.append(sal["clave"])
		mapa[ent["clave"]] = list_sal

	inter.set_meta("conexiones_trafico", mapa)
	return mapa

func _dibujar_curva_cruce(p0: Vector3, p_ctrl: Vector3, p2: Vector3, col: Color) -> void:
	var pasos := 8
	var pts: Array[Vector3] = []
	for i in range(pasos + 1):
		var t := float(i) / float(pasos)
		var omt := 1.0 - t
		pts.append((omt * omt) * p0 + (2.0 * omt * t) * p_ctrl + (t * t) * p2)
	for i in range(pasos):
		var fwd := (pts[i + 1] - pts[i])
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
		var lat := Vector3(-fwd.z, 0.0, fwd.x)
		_agregar_cinta(pts[i], pts[i + 1], lat, lat, 0.13, col)
		if i == 5:
			_agregar_flecha_3d(pts[i], fwd, lat, 0.50, 0.85, col)

func _agregar_cinta(p0: Vector3, p1: Vector3, lat0: Vector3, lat1: Vector3, hw: float, col: Color) -> void:
	var a := p0 - lat0 * hw
	var b := p0 + lat0 * hw
	var c := p1 + lat1 * hw
	var d := p1 - lat1 * hw
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(a)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(b)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(c)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(a)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(c)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(d)

func _agregar_flecha_3d(pos: Vector3, fwd: Vector3, lat: Vector3, half_w: float, largo: float, col: Color) -> void:
	var tip := pos + fwd * largo
	var bl := pos - lat * half_w
	var br := pos + lat * half_w
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(bl)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(br)
	_immediate_paths.surface_set_color(col); _immediate_paths.surface_add_vertex(tip)

func _limpiar_cuadrados() -> void:
	_nodos_cuadrados.clear()
	_puntos_centro_cruce.clear()
	_sprites_prioridad.clear()
	if not _contenedor_cuadrados:
		return
	for ch in _contenedor_cuadrados.get_children():
		_contenedor_cuadrados.remove_child(ch)
		ch.queue_free()

func _crear_punto_centro_cruce(inter: RoadIntersection) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_punto_centro
	var pos_c := inter.global_position + Vector3(0, 0.85, 0)
	mi.position = pos_c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var es_act: bool = (inter == _cruce_prioridad_activo)
	mi.material_override = _mat_seleccionado if es_act else _mat_centro_cruce
	if es_act:
		mi.scale = Vector3(1.3, 1.3, 1.3)
	_contenedor_cuadrados.add_child(mi)
	_puntos_centro_cruce.append({
		"nodo": mi,
		"inter": inter,
		"pos": pos_c
	})

func _obtener_textura_prioridad(estado: String) -> Texture2D:
	match estado:
		"pare": return _tex_prio_pare
		"ceda": return _tex_prio_ceda
		_: return _tex_prio_prioridad

func _reconstruir_sprites_prioridad() -> void:
	_sprites_prioridad.clear()
	if not is_instance_valid(_cruce_prioridad_activo) or not _contenedor_cuadrados:
		if _panel_3d_sprite:
			_panel_3d_sprite.visible = false
		return
	var inter := _cruce_prioridad_activo
	if _panel_3d_sprite:
		_panel_3d_sprite.visible = true
		_panel_3d_sprite.global_position = inter.global_position + Vector3(0, 4.4, 0)
		var sb := _panel_3d_btn_box.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.bg_color = Color(0.24, 0.18, 0.08, 0.96) if _mostrar_prioridades_cruce else Color(0.06, 0.07, 0.08, 0.94)
		if _panel_3d_btn_lbl:
			_panel_3d_btn_lbl.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28) if _mostrar_prioridades_cruce else Color(0.96, 0.97, 0.98))

	if not _mostrar_prioridades_cruce:
		return

	var prios: Dictionary = inter.get_meta("prioridad_ramales", {})
	for rp in inter.edge_points:
		if not is_instance_valid(rp):
			continue
		var clave_arm := rp.name
		var estado := str(prios.get(clave_arm, "prioridad"))
		var sp := Sprite3D.new()
		sp.texture = _obtener_textura_prioridad(estado)
		sp.pixel_size = 0.036
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.render_priority = 19
		var pos_sp := rp.global_position + Vector3(0, 3.0, 0)
		sp.position = pos_sp
		_contenedor_cuadrados.add_child(sp)
		_sprites_prioridad.append({
			"sprite": sp,
			"inter": inter,
			"arm_name": clave_arm,
			"pos": pos_sp
		})

func _crear_cuadrado_cruce(inter: RoadIntersection, arm_i: int, lane_i: int, es_entrada: bool, pos_mundo: Vector3, dir_mundo: Vector3) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_cuadrado
	mi.position = pos_mundo
	if dir_mundo.length_squared() > 0.001:
		mi.look_at(pos_mundo + dir_mundo, Vector3.UP)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mat_entrada if es_entrada else _mat_salida
	_contenedor_cuadrados.add_child(mi)

	var info := {
		"nodo": mi,
		"inter": inter,
		"arm": arm_i,
		"lane": lane_i,
		"clave": "%d_%d" % [arm_i, lane_i],
		"es_entrada": es_entrada,
		"pos": pos_mundo
	}
	_nodos_cuadrados.append(info)
	return info

func _actualizar_materiales_cuadrados() -> void:
	var hay_sel := not _nodo_origen_sel.is_empty()
	var inter_sel: RoadIntersection = _nodo_origen_sel.get("inter") if hay_sel else null
	var clave_sel := str(_nodo_origen_sel.get("clave", ""))
	var clave_dest := str(_nodo_destino_sel.get("clave", "")) if not _nodo_destino_sel.is_empty() else ""
	var dests_activos: Array = []
	if hay_sel and is_instance_valid(inter_sel):
		var mapa := _asegurar_conexiones_cruce(inter_sel)
		dests_activos = mapa.get(clave_sel, [])

	for item in _nodos_cuadrados:
		var mi: MeshInstance3D = item["nodo"]
		if not is_instance_valid(mi):
			continue
		var es_ent: bool = item["es_entrada"]
		if hay_sel and item["inter"] == inter_sel:
			if es_ent and item["clave"] == clave_sel:
				mi.material_override = _mat_seleccionado
				mi.scale = Vector3(1.28, 1.3, 1.28)
			elif not es_ent and item["clave"] == clave_dest:
				mi.material_override = _mat_seleccionado
				mi.scale = Vector3(1.28, 1.3, 1.28)
			elif not es_ent and (item["clave"] in dests_activos):
				mi.material_override = _mat_destino_activo
				mi.scale = Vector3(1.18, 1.1, 1.18)
			else:
				mi.material_override = _mat_entrada if es_ent else _mat_salida
				mi.scale = Vector3.ONE
		else:
			mi.material_override = _mat_entrada if es_ent else _mat_salida
			mi.scale = Vector3.ONE

func _dist_rayo_a_punto(ray_orig: Vector3, ray_dir: Vector3, pt: Vector3) -> float:
	var v := pt - ray_orig
	var t := maxf(0.0, v.dot(ray_dir))
	return (ray_orig + ray_dir * t).distance_to(pt)

func manejar_toque_trafico_rayo(ray_orig: Vector3, ray_dir: Vector3, fallback_pos: Vector3) -> Dictionary:
	if not modo_trafico_activo:
		return {"ok": false}
	var dir_n := ray_dir.normalized()

	# 0. Verificar botón 3D "PRIORIDADES" si el panel 3D del cruce está visible
	if _panel_3d_sprite and _panel_3d_sprite.visible and is_instance_valid(_cruce_prioridad_activo):
		if _dist_rayo_a_punto(ray_orig, dir_n, _panel_3d_sprite.global_position) < 3.6:
			_mostrar_prioridades_cruce = not _mostrar_prioridades_cruce
			reconstruir_visualizacion_trafico()
			if _mostrar_prioridades_cruce:
				return {"ok": true, "mensaje": "Toca las señales sobre cada carretera para cambiar Prioridad / Pare / Ceda el Paso."}
			return {"ok": true, "mensaje": "Señales de prioridad ocultadas."}

	# 1. Verificar si tocó una imagen 3D de Prioridad / Pare / Ceda el Paso
	for sp_item in _sprites_prioridad:
		var sp_pos: Vector3 = sp_item["pos"]
		if _dist_rayo_a_punto(ray_orig, dir_n, sp_pos) < 2.8:
			var inter_p: RoadIntersection = sp_item["inter"]
			if is_instance_valid(inter_p):
				var prios: Dictionary = (inter_p.get_meta("prioridad_ramales", {}) as Dictionary).duplicate()
				var arm_n := str(sp_item["arm_name"])
				var act := str(prios.get(arm_n, "prioridad"))
				var sig := "pare" if act == "prioridad" else ("ceda" if act == "pare" else "prioridad")
				prios[arm_n] = sig
				inter_p.set_meta("prioridad_ramales", prios)
				var sp_n: Sprite3D = sp_item["sprite"]
				if is_instance_valid(sp_n):
					sp_n.texture = _obtener_textura_prioridad(sig)
				trafico_actualizado.emit()
				var etq := "VÍA PRIORITARIA" if sig == "prioridad" else ("PARE" if sig == "pare" else "CEDA EL PASO")
				return {"ok": true, "mensaje": "Señal cambiada a: " + etq}

	# 2. Verificar si tocó el punto blanco central de algún cruce para abrir/cerrar su panel 3D
	for c_item in _puntos_centro_cruce:
		var cp: Vector3 = c_item["pos"]
		if _dist_rayo_a_punto(ray_orig, dir_n, cp) < 2.6:
			var inter_c: RoadIntersection = c_item["inter"]
			if _cruce_prioridad_activo == inter_c:
				_cruce_prioridad_activo = null
				_mostrar_prioridades_cruce = false
			else:
				_cruce_prioridad_activo = inter_c
				_mostrar_prioridades_cruce = false
			reconstruir_visualizacion_trafico()
			if is_instance_valid(_cruce_prioridad_activo):
				return {"ok": true, "mensaje": "Panel 3D abierto. Toca '◆ PRIORIDADES' encima del cruce."}
			return {"ok": true, "mensaje": "Panel del cruce cerrado."}

	# 3. Buscar cuadrados verdes/ámbar de conexión por rayo 3D (precisión exacta desde cualquier ángulo)
	var mejor: Dictionary = {}
	var mejor_dist := 2.6
	for item in _nodos_cuadrados:
		var ip: Vector3 = item["pos"]
		var d := _dist_rayo_a_punto(ray_orig, dir_n, ip)
		if d < mejor_dist:
			mejor_dist = d
			mejor = item
	if not mejor.is_empty():
		return _procesar_seleccion_cuadrado(mejor)

	return manejar_toque_trafico(fallback_pos)

func _procesar_seleccion_cuadrado(mejor: Dictionary) -> Dictionary:
	if bool(mejor["es_entrada"]):
		_nodo_origen_sel = mejor
		_nodo_destino_sel = {}
		reconstruir_visualizacion_trafico()
		var mapa := _asegurar_conexiones_cruce(mejor["inter"])
		var dests: Array = mapa.get(mejor["clave"], [])
		var info := {
			"origen_clave": str(mejor["clave"]),
			"destino_clave": "",
			"num_conexiones": dests.size()
		}
		nodo_trafico_seleccionado.emit(true, info)
		return {"ok": true, "mensaje": "Origen %s seleccionado. Ahora toca un cuadrado ámbar y pulsa 'Agregar'." % str(mejor["clave"])}

	if not _nodo_origen_sel.is_empty() and _nodo_origen_sel.get("inter") == mejor["inter"]:
		_nodo_destino_sel = mejor
		reconstruir_visualizacion_trafico()
		var mapa := _asegurar_conexiones_cruce(mejor["inter"])
		var ent_k := str(_nodo_origen_sel["clave"])
		var sal_k := str(mejor["clave"])
		var dests: Array = mapa.get(ent_k, [])
		var ya_existe: bool = sal_k in dests
		nodo_trafico_seleccionado.emit(true, {
			"origen_clave": ent_k,
			"destino_clave": sal_k,
			"ya_conectado": ya_existe,
			"num_conexiones": dests.size()
		})
		return {
			"ok": true,
			"mensaje": "Conexión %s -> %s seleccionada. Pulsa 'Agregar' o 'Quitar'." % [ent_k, sal_k]
		}

	return {"ok": false, "mensaje": "Primero toca un cuadrado verde (entrada) en el cruce."}

func manejar_toque_trafico(pos_mundo: Vector3) -> Dictionary:
	if not modo_trafico_activo:
		return {"ok": false}
	var p2 := Vector2(pos_mundo.x, pos_mundo.z)

	# 1. Verificar si tocó una imagen de Prioridad / Pare / Ceda el Paso sobre una carretera del cruce activo o procedural
	for sp_item in _sprites_prioridad:
		var sp_pos: Vector3 = sp_item["pos"]
		if p2.distance_squared_to(Vector2(sp_pos.x, sp_pos.z)) < 14.0:
			if sp_item.has("cruce_proc"):
				var cp_p: Node3D = sp_item["cruce_proc"]
				if is_instance_valid(cp_p):
					var r_idx: int = int(sp_item.get("ramal_idx", 0))
					var cfg_cp: Dictionary = (cp_p.get_meta("cruce_proc_config", {}) as Dictionary).duplicate(true)
					var ramales_cp: Array = cfg_cp.get("ramales", [])
					if r_idx >= 0 and r_idx < ramales_cp.size():
						var r_d: Dictionary = ramales_cp[r_idx]
						var act_cp := str(r_d.get("prioridad", cfg_cp.get("control_trafico", "pare")))
						var ciclo_cp := ["pare", "ceda", "ninguno", "semaforo"]
						var sig_cp: String = ciclo_cp[(ciclo_cp.find(act_cp) + 1) % ciclo_cp.size()]
						r_d["prioridad"] = sig_cp
						ramales_cp[r_idx] = r_d
						cfg_cp["ramales"] = ramales_cp
						cp_p.set_meta("cruce_proc_config", cfg_cp)
						var gen_cp = preload("res://mundo/editor_mapas/GeneradorCruceProcedural.gd")
						for ch_m in cp_p.get_children():
							ch_m.queue_free()
						cp_p.add_child(gen_cp.construir_cruce(cfg_cp, false, true))
						reconstruir_visualizacion_trafico()
						trafico_actualizado.emit()
						var nom_cp := {"pare": "PARE", "ceda": "CEDA EL PASO", "ninguno": "VÍA LIBRE", "semaforo": "SEMÁFORO"}
						return {"ok": true, "mensaje": "Ramal %d → %s" % [r_idx + 1, str(nom_cp.get(sig_cp, sig_cp.to_upper()))]}
			var inter_p: RoadIntersection = sp_item.get("inter") as RoadIntersection
			if is_instance_valid(inter_p):
				var prios: Dictionary = (inter_p.get_meta("prioridad_ramales", {}) as Dictionary).duplicate()
				var arm_n := str(sp_item["arm_name"])
				var act := str(prios.get(arm_n, "prioridad"))
				var sig := "pare" if act == "prioridad" else ("ceda" if act == "pare" else "prioridad")
				prios[arm_n] = sig
				inter_p.set_meta("prioridad_ramales", prios)
				var sp_n: Sprite3D = sp_item["sprite"]
				if is_instance_valid(sp_n):
					sp_n.texture = _obtener_textura_prioridad(sig)
				trafico_actualizado.emit()
				var etq := "VÍA PRIORITARIA" if sig == "prioridad" else ("PARE" if sig == "pare" else "CEDA EL PASO")
				return {"ok": true, "mensaje": "Señal de acceso cambiada a: " + etq}

	# 2. Verificar si tocó el punto central de algún cruce para abrir/cerrar sus señales de prioridad
	for c_item in _puntos_centro_cruce:
		var cp: Vector3 = c_item["pos"]
		if p2.distance_squared_to(Vector2(cp.x, cp.z)) < 14.0:
			var inter_c: RoadIntersection = c_item["inter"]
			_cruce_prioridad_activo = null if _cruce_prioridad_activo == inter_c else inter_c
			reconstruir_visualizacion_trafico()
			if is_instance_valid(_cruce_prioridad_activo):
				return {"ok": true, "mensaje": "Toca las señales sobre cada carretera para alternar Prioridad / Pare / Ceda el Paso."}
			return {"ok": true, "mensaje": "Edición de prioridad del cruce cerrada."}

	# 3. Buscar cuadrados verdes/ámbar de conexión de carriles
	var mejor: Dictionary = {}
	var mejor_dist_sq := 14.0 # ~3.7m radio táctil cómodo
	for item in _nodos_cuadrados:
		var ip: Vector3 = item["pos"]
		var d_sq := p2.distance_squared_to(Vector2(ip.x, ip.z))
		if d_sq < mejor_dist_sq:
			mejor_dist_sq = d_sq
			mejor = item

	if mejor.is_empty():
		if not _nodo_origen_sel.is_empty() or not _nodo_destino_sel.is_empty():
			_nodo_origen_sel = {}
			_nodo_destino_sel = {}
			nodo_trafico_seleccionado.emit(false, {})
			reconstruir_visualizacion_trafico()
		return {"ok": false, "mensaje": "Toca un cuadrado verde (entrada) y luego uno ámbar (conexión)."}

	# Soporte directo de cruces procedurales (entrada verde -> salida ámbar alterna la conexión del carril)
	if mejor.has("cruce_proc") and is_instance_valid(mejor["cruce_proc"]):
		var cp_sel: Node3D = mejor["cruce_proc"]
		if bool(mejor["es_entrada"]):
			_nodo_origen_sel = mejor
			_nodo_destino_sel = {}
			reconstruir_visualizacion_trafico()
			return {"ok": true, "mensaje": "Entrada R%d C%d seleccionada. Toca un cuadrado ámbar para activar/quitar ese giro." % [int(mejor["arm"]) + 1, int(mejor["lane"]) + 1]}
		elif not _nodo_origen_sel.is_empty() and _nodo_origen_sel.get("cruce_proc") == cp_sel:
			var mapa_cp: Dictionary = (cp_sel.get_meta("conexiones_trafico", {}) as Dictionary).duplicate(true)
			var ke_cp := str(_nodo_origen_sel["clave"])
			var ks_cp := str(mejor["clave"])
			var dests_cp: Array = (mapa_cp.get(ke_cp, []) as Array).duplicate()
			var msg_cp := ""
			if ks_cp in dests_cp:
				dests_cp.erase(ks_cp)
				msg_cp = "Conexión %s → %s eliminada." % [ke_cp, ks_cp]
			else:
				dests_cp.append(ks_cp)
				msg_cp = "Conexión %s → %s agregada." % [ke_cp, ks_cp]
			mapa_cp[ke_cp] = dests_cp
			cp_sel.set_meta("conexiones_trafico", mapa_cp)
			reconstruir_visualizacion_trafico()
			trafico_actualizado.emit()
			return {"ok": true, "mensaje": msg_cp}
		return {"ok": false, "mensaje": "Primero toca un cuadrado verde (entrada) en el cruce."}

	# Si toca una entrada, seleccionarla como nodo de salida/origen
	if bool(mejor["es_entrada"]):
		_nodo_origen_sel = mejor
		_nodo_destino_sel = {}
		reconstruir_visualizacion_trafico()
		var mapa := _asegurar_conexiones_cruce(mejor["inter"])
		var dests: Array = mapa.get(mejor["clave"], [])
		var info := {
			"origen_clave": str(mejor["clave"]),
			"destino_clave": "",
			"num_conexiones": dests.size()
		}
		nodo_trafico_seleccionado.emit(true, info)
		return {"ok": true, "mensaje": "Origen %s seleccionado. Ahora toca un cuadrado ámbar y pulsa 'Agregar'." % str(mejor["clave"])}

	# Si toca una salida teniendo un origen seleccionado del mismo cruce -> seleccionarla como nodo de conexión
	if not _nodo_origen_sel.is_empty() and _nodo_origen_sel.get("inter") == mejor["inter"]:
		_nodo_destino_sel = mejor
		reconstruir_visualizacion_trafico()
		var mapa := _asegurar_conexiones_cruce(mejor["inter"])
		var ent_k := str(_nodo_origen_sel["clave"])
		var sal_k := str(mejor["clave"])
		var dests: Array = mapa.get(ent_k, [])
		var ya_existe: bool = sal_k in dests
		nodo_trafico_seleccionado.emit(true, {
			"origen_clave": ent_k,
			"destino_clave": sal_k,
			"ya_conectado": ya_existe,
			"num_conexiones": dests.size()
		})
		return {
			"ok": true,
			"mensaje": "Conexión %s -> %s seleccionada. Pulsa 'Agregar' o 'Quitar'." % [ent_k, sal_k]
		}

	return {"ok": false, "mensaje": "Primero toca un cuadrado verde (entrada) en el cruce."}

func agregar_conexion_seleccionada() -> Dictionary:
	if _nodo_origen_sel.is_empty() or _nodo_destino_sel.is_empty():
		return {"ok": false, "mensaje": "Selecciona primero un cuadrado verde y luego uno ámbar."}
	var inter: RoadIntersection = _nodo_origen_sel.get("inter")
	if not is_instance_valid(inter) or _nodo_destino_sel.get("inter") != inter:
		return {"ok": false, "mensaje": "Ambos nodos deben pertenecer al mismo cruce."}
	var mapa := _asegurar_conexiones_cruce(inter)
	var ent_k := str(_nodo_origen_sel["clave"])
	var sal_k := str(_nodo_destino_sel["clave"])
	var dests: Array = mapa.get(ent_k, []).duplicate()
	if not (sal_k in dests):
		dests.append(sal_k)
		mapa[ent_k] = dests
		inter.set_meta("conexiones_trafico", mapa)
		reconstruir_visualizacion_trafico()
		trafico_actualizado.emit()
		nodo_trafico_seleccionado.emit(true, {"origen_clave": ent_k, "destino_clave": sal_k, "ya_conectado": true, "num_conexiones": dests.size()})
		return {"ok": true, "mensaje": "✓ Conexión agregada (%s → %s)" % [ent_k, sal_k]}
	return {"ok": false, "mensaje": "Esa conexión ya existe."}

func quitar_conexion_seleccionada() -> Dictionary:
	if _nodo_origen_sel.is_empty():
		return {"ok": false, "mensaje": "Selecciona un nodo verde primero."}
	var inter: RoadIntersection = _nodo_origen_sel.get("inter")
	if not is_instance_valid(inter):
		return {"ok": false, "mensaje": "Cruce inválido."}
	var mapa := _asegurar_conexiones_cruce(inter)
	var ent_k := str(_nodo_origen_sel["clave"])
	if not _nodo_destino_sel.is_empty() and _nodo_destino_sel.get("inter") == inter:
		var sal_k := str(_nodo_destino_sel["clave"])
		var dests: Array = mapa.get(ent_k, []).duplicate()
		if sal_k in dests:
			dests.erase(sal_k)
			mapa[ent_k] = dests
			inter.set_meta("conexiones_trafico", mapa)
			reconstruir_visualizacion_trafico()
			trafico_actualizado.emit()
			nodo_trafico_seleccionado.emit(true, {"origen_clave": ent_k, "destino_clave": sal_k, "ya_conectado": false, "num_conexiones": dests.size()})
			return {"ok": true, "mensaje": "Conexión eliminada (%s → %s)" % [ent_k, sal_k]}
	return {"ok": false, "mensaje": "Selecciona un nodo ámbar conectado para quitarlo."}

func limpiar_conexiones_nodo_activo() -> bool:
	if _nodo_origen_sel.is_empty():
		return false
	var inter: RoadIntersection = _nodo_origen_sel.get("inter")
	if not is_instance_valid(inter):
		return false
	var mapa := _asegurar_conexiones_cruce(inter)
	var ent_k := str(_nodo_origen_sel["clave"])
	mapa[ent_k] = []
	inter.set_meta("conexiones_trafico", mapa)
	reconstruir_visualizacion_trafico()
	nodo_trafico_seleccionado.emit(true, {"clave": ent_k, "num_conexiones": 0})
	trafico_actualizado.emit()
	return true

func restablecer_conexiones_cruce_activo() -> bool:
	if _nodo_origen_sel.is_empty():
		return false
	var inter: RoadIntersection = _nodo_origen_sel.get("inter")
	if not is_instance_valid(inter):
		return false
	inter.remove_meta("conexiones_trafico")
	_asegurar_conexiones_cruce(inter)
	reconstruir_visualizacion_trafico()
	trafico_actualizado.emit()
	return true
