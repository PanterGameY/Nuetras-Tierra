class_name GeneradorCruceProcedural
extends RefCounted
## Generador procedural de cruces e intersecciones para el Editor de Mapas.
## Misma arquitectura paramétrica y calidad visual que GeneradorRotondaProcedural:
## - Cualquier número de ramales (3..6: T, Y, +, 5 vías, 6 vías) con ángulo y ancho independientes.
## - carriles_entrada / carriles_salida independientes por ramal (0..4 cada uno).
## - Texturas PBR reales del proyecto (asfalto, adoquín, cemento, recebo, arena, tierra).
## - Aceras exteriores con UVs alineados al recorrido, esquinas curvas Bézier, cebras, flechas y control de tráfico.
## - Compatible con los renderers mobile y gl_compatibility.

const RUTA_ASFALTO_ALB := "res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_albedo.png"
const RUTA_ASFALTO_NRM := "res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_normal.png"
const RUTA_ASFALTO_RGH := "res://mundo/editor_mapas/modelos/texturas/asfalto_pbr_roughness.png"
const RUTA_ADOQUIN_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_albedo.png"
const RUTA_ADOQUIN_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_normal.png"
const RUTA_ADOQUIN_RGH := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_roughness.png"
const RUTA_CEMENTO_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/cemento_albedo.png"
const RUTA_CEMENTO_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/cemento_pbr/cemento_normal.png"
const RUTA_RECEBO_ALB := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo.png"
const RUTA_RECEBO_NRM := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cascajo_recebo_normal.png"
const RUTA_ARENA_ALB := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava.png"
const RUTA_ARENA_NRM := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/arena_grava_normal.png"
const RUTA_TIERRA_ALB := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla.png"
const RUTA_TIERRA_NRM := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/barro_arcilla_normal.png"
const RUTA_ACERA_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_albedo.png"
const RUTA_ACERA_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_normal.png"

const ESCALA_UV_ASFALTO: float = 0.14
const ESCALA_UV_CONCRETO: float = 0.35
const ALTURA_CALZADA: float = 0.025
const ALTURA_PINTURA: float = 0.052
const PROFUNDIDAD_FALDON: float = 0.60

static var _cache_materiales: Dictionary = {}


static func generar_ramales_tipo(tipo: String, rotacion_y: float = 0.0, ancho_carril: float = 4.2) -> Array[Dictionary]:
	var angs: Array[float] = []
	match tipo:
		"cruce_t":
			angs = [0.0, PI * 0.5, PI]
		"cruce_y":
			angs = [0.0, TAU / 3.0, 2.0 * TAU / 3.0]
		"cruce_5":
			for i in range(5):
				angs.append(float(i) * (TAU / 5.0))
		"cruce_6":
			for i in range(6):
				angs.append(float(i) * (TAU / 6.0))
		_: # cruce_4
			angs = [0.0, PI * 0.5, PI, PI * 1.5]
	var lista: Array[Dictionary] = []
	for a in angs:
		lista.append({
			"angulo": wrapf(a + rotacion_y, 0.0, TAU),
			"carriles_entrada": 1,
			"carriles_salida": 1,
			"ancho": maxf(4.8, 2.0 * ancho_carril),
			"longitud": 11.0,
			"prioridad": "pare"
		})
	return lista


static func normalizar_config(config_raw: Dictionary) -> Dictionary:
	var tipo: String = str(config_raw.get("tipo", "cruce_4"))
	var ancho_carril: float = clampf(float(config_raw.get("ancho_carril", 4.2)), 3.4, 5.5)
	var rot_y: float = float(config_raw.get("rotacion_y", 0.0))
	var control: String = str(config_raw.get("control_trafico", "pare"))
	if not (control in ["ninguno", "pare", "ceda", "semaforo"]):
		control = "pare"

	var ramales_in: Array = config_raw.get("ramales", [])
	var ramales: Array[Dictionary] = []
	if ramales_in.is_empty():
		ramales = generar_ramales_tipo(tipo, rot_y, ancho_carril)
	else:
		for r in ramales_in:
			if r is Dictionary:
				var ne: int = clampi(int(r.get("carriles_entrada", 1)), 0, 4)
				var ns: int = clampi(int(r.get("carriles_salida", 1)), 0, 4)
				if ne + ns <= 0:
					ns = 1
				var n_tot: int = ne + ns
				var w_auto: float = maxf(4.6, float(n_tot) * ancho_carril)
				var prio_r: String = str(r.get("prioridad", control))
				if not (prio_r in ["ninguno", "pare", "ceda", "semaforo"]):
					prio_r = control
				ramales.append({
					"angulo": wrapf(float(r.get("angulo", 0.0)), 0.0, TAU),
					"carriles_entrada": ne,
					"carriles_salida": ns,
					"carriles": n_tot,
					"prioridad": prio_r,
					"ancho": clampf(float(r.get("ancho", w_auto)), 4.4, 28.0),
					"longitud": clampf(float(r.get("longitud", 11.0)), 6.0, 28.0)
				})
		ramales.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["angulo"]) < float(b["angulo"])
		)

	# Radio del núcleo central proporcional al ramal más ancho
	var max_w: float = 8.4
	for r in ramales:
		max_w = maxf(max_w, float(r["ancho"]))
	var radio_nucleo: float = clampf(float(config_raw.get("radio_nucleo", max_w * 0.62 + 1.8)), 5.5, 22.0)

	return {
		"tipo": tipo,
		"ramales": ramales,
		"num_ramales": ramales.size(),
		"ancho_carril": ancho_carril,
		"radio_nucleo": radio_nucleo,
		"superficie": int(config_raw.get("superficie", 0)),
		"control_trafico": control,
		"pasos_peatonales": bool(config_raw.get("pasos_peatonales", true)),
		"demarcacion": bool(config_raw.get("demarcacion", true)),
		"aceras": bool(config_raw.get("aceras", true)),
		"ancho_acera": clampf(float(config_raw.get("ancho_acera", 2.4)), 1.2, 4.5),
		"altura_bordillo": clampf(float(config_raw.get("altura_bordillo", 0.18)), 0.08, 0.35),
		"rotacion_y": rot_y
	}


static func obtener_info_ramal(cfg: Dictionary, ramal: Dictionary) -> Dictionary:
	var ang: float = float(ramal["angulo"])
	var rad := Vector3(cos(ang), 0.0, -sin(ang))
	var right := Vector3(sin(ang), 0.0, cos(ang))
	var r_nuc: float = float(cfg["radio_nucleo"])
	var long_r: float = float(ramal.get("longitud", 11.0))
	var pos_ext := rad * (r_nuc + long_r - 0.10)
	return {
		"angulo": ang,
		"rad": rad,
		"right": right,
		"pos_borde": rad * r_nuc,
		"pos_ext": pos_ext
	}


static func construir_cruce(config_raw: Dictionary, es_preview: bool = false, con_colision: bool = true) -> Node3D:
	var cfg := normalizar_config(config_raw)
	var raiz := Node3D.new()
	raiz.name = "PreviewCruceProcedural" if es_preview else "MallaCruceProcedural"

	var ramales: Array = cfg["ramales"]
	var r_nuc: float = float(cfg["radio_nucleo"])
	var alt_bord: float = float(cfg["altura_bordillo"])
	var usar_aceras: bool = bool(cfg["aceras"])
	var ancho_bord: float = 0.40 + (float(cfg["ancho_acera"]) if usar_aceras else 0.0)
	var surf: int = int(cfg["superficie"])
	var control: String = str(cfg["control_trafico"])

	var st_calzada := SurfaceTool.new()
	st_calzada.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_faldon := SurfaceTool.new()
	st_faldon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_acera := SurfaceTool.new()
	st_acera.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_blanca := SurfaceTool.new()
	st_blanca.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_amarilla := SurfaceTool.new()
	st_amarilla.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_metal := SurfaceTool.new()
	st_metal.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Núcleo poligonal suave de asfalto
	var segs_n: int = 36
	var c_top := Vector3(0.0, ALTURA_CALZADA, 0.0)
	for i in range(segs_n):
		var a0: float = (float(i) / float(segs_n)) * TAU
		var a1: float = (float(i + 1) / float(segs_n)) * TAU
		var p0 := _pt_polar(r_nuc, a0, ALTURA_CALZADA)
		var p1 := _pt_polar(r_nuc, a1, ALTURA_CALZADA)
		_agregar_tri_arriba(st_calzada, c_top, p1, p0, ESCALA_UV_ASFALTO)

	# 2. Ramales rectos + aceras recortadas contra el asfalto de otros ramales
	var huecos: Array[Vector2] = []
	for r_i in range(ramales.size()):
		var h := _agregar_ramal(st_calzada, st_faldon, st_acera, cfg, ramales, r_i, ancho_bord, alt_bord)
		huecos.append(h)

	# 3. Bordillos / aceras curvas entre ramales adyacentes (fusionando intervalos solapados y evitando invadir asfalto)
	if not ramales.is_empty():
		var huecos_ord: Array[Dictionary] = []
		for h_i in range(huecos.size()):
			var h: Vector2 = huecos[h_i]
			var a_i: float = wrapf(h.x, 0.0, TAU)
			var span: float = clampf(h.y - h.x, 0.04, TAU)
			var ang_h: float = float(ramales[h_i]["angulo"])
			var rt_h := Vector3(sin(ang_h), 0.0, cos(ang_h))
			huecos_ord.append({"x": a_i, "y": a_i + span, "n_ini": rt_h, "n_fin": -rt_h})
		huecos_ord.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
		var merged: Array[Dictionary] = []
		for hd in huecos_ord:
			if merged.is_empty():
				merged.append(hd)
			else:
				var last: Dictionary = merged[merged.size() - 1]
				if float(hd["x"]) <= float(last["y"]) + 0.03:
					if float(hd["y"]) > float(last["y"]):
						last["y"] = float(hd["y"])
						last["n_fin"] = hd["n_fin"]
					merged[merged.size() - 1] = last
				else:
					merged.append(hd)
		while merged.size() >= 2 and float(merged[merged.size() - 1]["y"]) >= float(merged[0]["x"]) + TAU - 0.03:
			var ultimo: Dictionary = merged.pop_back()
			var primero: Dictionary = merged[0]
			var y_ult_wrap: float = float(ultimo["y"]) - TAU
			if y_ult_wrap > float(primero["y"]):
				primero["y"] = y_ult_wrap
				primero["n_fin"] = ultimo["n_fin"]
			merged[0] = primero
		var nh: int = merged.size()
		if not (nh == 1 and (float(merged[0]["y"]) - float(merged[0]["x"])) >= TAU - 0.05):
			for i in range(nh):
				var cur_m: Dictionary = merged[i]
				var nxt_m: Dictionary = merged[(i + 1) % nh]
				var fin_a: float = float(cur_m["y"])
				var ini_b: float = float(nxt_m["x"])
				if ini_b <= fin_a:
					ini_b += TAU
				var arco: float = ini_b - fin_a
				if arco <= 0.05 or arco >= TAU - 0.05:
					continue
				# Normales exactas en ambos extremos para empatar sin salto ni Z-fighting con las aceras rectas
				var n_ext_a: Vector3 = (cur_m["n_fin"] as Vector3).normalized()
				var n_ext_b: Vector3 = (nxt_m["n_ini"] as Vector3).normalized()
				var pasos: int = clampi(int(ceil(arco * r_nuc / 0.9)), 8, 40)
				var u_arc: float = 0.0
				for k in range(pasos):
					var t0: float = float(k) / float(pasos)
					var t1: float = float(k + 1) / float(pasos)
					var a0: float = lerpf(fin_a, ini_b, t0)
					var a1: float = lerpf(fin_a, ini_b, t1)
					var nr0 := Vector3(cos(a0), 0.0, -sin(a0))
					var nr1 := Vector3(cos(a1), 0.0, -sin(a1))
					var n0 := n_ext_a.lerp(n_ext_b, t0).normalized()
					var n1 := n_ext_a.lerp(n_ext_b, t1).normalized()
					if n0.dot(nr0) < 0.25:
						n0 = nr0
					if n1.dot(nr1) < 0.25:
						n1 = nr1
					var p0 := _pt_polar(r_nuc, a0, ALTURA_CALZADA)
					var p1 := _pt_polar(r_nuc, a1, ALTURA_CALZADA)
					var u_nxt: float = u_arc + p0.distance_to(p1) * 0.28
					var mid_in := (p0 + p1) * 0.5
					var mid_out := mid_in + ((n0 + n1).normalized()) * (ancho_bord * 0.55)
					if _punto_en_asfalto_ramal(mid_in, ramales, r_nuc, -1, 0.05) or _punto_en_asfalto_ramal(mid_out, ramales, r_nuc, -1, 0.05):
						u_arc = u_nxt
						continue
					_agregar_acera_uv(st_acera, p0, p1, n0, n1, ancho_bord, alt_bord, u_arc, u_nxt)
					var off_f := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
					_agregar_quad_lat(st_faldon, p0 + n0 * ancho_bord + off_f, p1 + n1 * ancho_bord + off_f, p1 + n1 * ancho_bord, p0 + n0 * ancho_bord, (n0 + n1).normalized())
					u_arc = u_nxt

	# 4. Demarcación vial por ramal (prioridad individual) y zona antibloqueo central (normativa MinTransporte Colombia / Latam)
	var hay_semaforo: bool = (control == "semaforo")
	if not es_preview and bool(cfg["demarcacion"]):
		for r in ramales:
			var ctrl_r: String = str(r.get("prioridad", control))
			if ctrl_r == "semaforo":
				hay_semaforo = true
			_agregar_demarcacion_ramal(st_blanca, st_amarilla, cfg, r, ctrl_r)
		if hay_semaforo:
			_agregar_cuadricula_antibloqueo(st_amarilla, r_nuc)

	# 5. Semáforos con brazo ménsula o señales verticales SR-01 (PARE) / SR-02 (CEDA EL PASO) según prioridad de cada ramal
	if not es_preview:
		for r in ramales:
			if int(r.get("carriles_entrada", 1)) <= 0:
				continue
			var ctrl_r: String = str(r.get("prioridad", control))
			if ctrl_r == "semaforo" or ctrl_r == "pare" or ctrl_r == "ceda":
				_agregar_poste_control(raiz, cfg, r, ctrl_r)
				if ctrl_r == "pare":
					_agregar_texto_pare_suelo(raiz, cfg, r)

	var mat_prev: StandardMaterial3D = null
	if es_preview:
		mat_prev = StandardMaterial3D.new()
		mat_prev.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_prev.albedo_color = Color(0.88, 0.68, 0.28, 0.42)
		mat_prev.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_prev.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_prev.no_depth_test = true
		mat_prev.render_priority = 10

	var mesh_calz := _finalizar(st_calzada, mat_prev if es_preview else _mat_calzada(surf), raiz, "CalzadaCruce", not es_preview)
	if not es_preview:
		_finalizar(st_faldon, _mat_faldon(), raiz, "FaldonCruce", false)
	_finalizar(st_acera, mat_prev if es_preview else (_mat_acera() if usar_aceras else _mat_concreto()), raiz, "AcerasCruce", not es_preview)
	if not es_preview and bool(cfg["demarcacion"]):
		_finalizar(st_blanca, _mat_pintura(Color(0.95, 0.96, 0.97, 0.96)), raiz, "DemarcacionBlanca", false)
		_finalizar(st_amarilla, _mat_pintura(Color(0.92, 0.72, 0.16, 0.96)), raiz, "DemarcacionAmarilla", false)

	if con_colision and not es_preview and mesh_calz != null and mesh_calz.get_surface_count() > 0:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "ColisionCruce"
		var col := CollisionShape3D.new()
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(mesh_calz.get_faces())
		col.shape = forma
		cuerpo.add_child(col)
		raiz.add_child(cuerpo)

	return raiz


static func _punto_en_asfalto_ramal(pt: Vector3, ramales: Array, r_nuc: float, excluir_idx: int, margen: float = 0.05) -> bool:
	for j in range(ramales.size()):
		if j == excluir_idx:
			continue
		var rj: Dictionary = ramales[j]
		var ang_j: float = float(rj["angulo"])
		var hw_j: float = float(rj["ancho"]) * 0.5
		var long_j: float = float(rj.get("longitud", 11.0))
		var rad_j := Vector3(cos(ang_j), 0.0, -sin(ang_j))
		var right_j := Vector3(sin(ang_j), 0.0, cos(ang_j))
		var ah_j: float = clampf(asin(clampf(hw_j / r_nuc, 0.06, 0.85)), 0.08, 0.72)
		var d_fwd: float = pt.x * rad_j.x + pt.z * rad_j.z
		var d_lat: float = absf(pt.x * right_j.x + pt.z * right_j.z)
		if d_fwd >= r_nuc * cos(ah_j) - 0.15 and d_fwd <= r_nuc + long_j + 0.15 and d_lat <= hw_j + margen:
			return true
	return false


static func _agregar_ramal(
		st_calz: SurfaceTool,
		st_faldon: SurfaceTool,
		st_acera: SurfaceTool,
		cfg: Dictionary,
		ramales: Array,
		ramal_idx: int,
		ancho_bord: float,
		alt_bord: float) -> Vector2:
	var ramal: Dictionary = ramales[ramal_idx]
	var ang: float = float(ramal["angulo"])
	var ancho: float = float(ramal["ancho"])
	var half_w: float = ancho * 0.5
	var long_r: float = float(ramal.get("longitud", 11.0))
	var r_nuc: float = float(cfg["radio_nucleo"])
	var rad := Vector3(cos(ang), 0.0, -sin(ang))
	var right := Vector3(sin(ang), 0.0, cos(ang))
	var ang_half: float = clampf(asin(clampf(half_w / r_nuc, 0.06, 0.85)), 0.08, 0.72)

	var p_in_l := rad * (r_nuc * cos(ang_half)) - right * half_w + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var p_in_r := rad * (r_nuc * cos(ang_half)) + right * half_w + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var p_out_l := rad * (r_nuc + long_r) - right * half_w + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var p_out_r := rad * (r_nuc + long_r) + right * half_w + Vector3(0.0, ALTURA_CALZADA, 0.0)
	_agregar_quad_arriba(st_calz, p_in_l, p_out_l, p_out_r, p_in_r, ESCALA_UV_ASFALTO)

	var off_f := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
	_agregar_quad_lat(st_faldon, p_in_l + off_f, p_out_l + off_f, p_out_l, p_in_l, -right)
	_agregar_quad_lat(st_faldon, p_in_r + off_f, p_out_r + off_f, p_out_r, p_in_r, right)
	_agregar_quad_lat(st_faldon, p_out_l + off_f, p_out_r + off_f, p_out_r, p_out_l, rad)

	# Subdividir aceras rectas y omitir tramos que invadan el asfalto de un ramal vecino
	var segs_ac: int = 12
	var len_l: float = p_in_l.distance_to(p_out_l)
	for k in range(segs_ac):
		var t0: float = float(k) / float(segs_ac)
		var t1: float = float(k + 1) / float(segs_ac)
		var u0: float = len_l * t0 * 0.28
		var u1: float = len_l * t1 * 0.28

		var l0 := p_in_l.lerp(p_out_l, t0)
		var l1 := p_in_l.lerp(p_out_l, t1)
		var lm_in := (l0 + l1) * 0.5
		var lm_out := lm_in - right * (ancho_bord * 0.55)
		if not _punto_en_asfalto_ramal(lm_in, ramales, r_nuc, ramal_idx, 0.06) and not _punto_en_asfalto_ramal(lm_out, ramales, r_nuc, ramal_idx, 0.06):
			_agregar_acera_uv(st_acera, l0, l1, -right, -right, ancho_bord, alt_bord, u0, u1)

		var r0 := p_in_r.lerp(p_out_r, t0)
		var r1 := p_in_r.lerp(p_out_r, t1)
		var rm_in := (r0 + r1) * 0.5
		var rm_out := rm_in + right * (ancho_bord * 0.55)
		if not _punto_en_asfalto_ramal(rm_in, ramales, r_nuc, ramal_idx, 0.06) and not _punto_en_asfalto_ramal(rm_out, ramales, r_nuc, ramal_idx, 0.06):
			_agregar_acera_uv(st_acera, r0, r1, right, right, ancho_bord, alt_bord, u0, u1)

	return Vector2(ang - ang_half, ang + ang_half)


static func _agregar_demarcacion_ramal(st_blanca: SurfaceTool, st_amarilla: SurfaceTool, cfg: Dictionary, ramal: Dictionary, control: String) -> void:
	var ang: float = float(ramal["angulo"])
	var ancho: float = float(ramal["ancho"])
	var half_w: float = ancho * 0.5
	var long_r: float = float(ramal.get("longitud", 11.0))
	var r_nuc: float = float(cfg["radio_nucleo"])
	var n_ent: int = int(ramal.get("carriles_entrada", 1))
	var n_sal: int = int(ramal.get("carriles_salida", 1))
	var n_tot: int = maxi(1, n_ent + n_sal)
	var w_lane: float = ancho / float(n_tot)
	var lat_div: float = -half_w + float(n_ent) * w_lane
	var rad := Vector3(cos(ang), 0.0, -sin(ang))
	var right := Vector3(sin(ang), 0.0, cos(ang))
	var p_b := rad * r_nuc
	var y_p: float = ALTURA_PINTURA + 0.004

	# Doble línea amarilla continua (MinTransporte Colombia: prohibido adelantar en aproximación al cruce)
	if n_ent > 0 and n_sal > 0:
		var d_ini_y: float = 4.2 if bool(cfg["pasos_peatonales"]) else 0.8
		var d_fin_y: float = long_r - 0.15
		if d_fin_y > d_ini_y + 0.4:
			for lado_y: float in [-0.14, 0.14]:
				var a0 := p_b + rad * d_ini_y + right * (lat_div + lado_y - 0.06) + Vector3(0.0, y_p, 0.0)
				var a1 := p_b + rad * d_ini_y + right * (lat_div + lado_y + 0.06) + Vector3(0.0, y_p, 0.0)
				var a2 := p_b + rad * d_fin_y + right * (lat_div + lado_y + 0.06) + Vector3(0.0, y_p, 0.0)
				var a3 := p_b + rad * d_fin_y + right * (lat_div + lado_y - 0.06) + Vector3(0.0, y_p, 0.0)
				_agregar_quad_arriba(st_amarilla, a0, a3, a2, a1, 0.5)

	# Líneas discontinuas blancas entre carriles del mismo sentido
	for c_i in range(1, n_tot):
		if c_i == n_ent:
			continue
		var lat_c: float = -half_w + float(c_i) * w_lane
		var d_cur: float = 0.8
		while d_cur + 1.2 < long_r - 0.3:
			var d_sig: float = minf(d_cur + 1.8, long_r - 0.3)
			var l0 := p_b + rad * d_cur + right * (lat_c - 0.07) + Vector3(0.0, y_p, 0.0)
			var l1 := p_b + rad * d_cur + right * (lat_c + 0.07) + Vector3(0.0, y_p, 0.0)
			var l2 := p_b + rad * d_sig + right * (lat_c + 0.07) + Vector3(0.0, y_p, 0.0)
			var l3 := p_b + rad * d_sig + right * (lat_c - 0.07) + Vector3(0.0, y_p, 0.0)
			_agregar_quad_arriba(st_blanca, l0, l3, l2, l1, 0.5)
			d_cur += 3.2

	# Paso peatonal (cebra)
	if bool(cfg["pasos_peatonales"]) and long_r >= 6.5:
		var d_ceb: float = 0.8
		var largo_f: float = 2.6
		var paso_f: float = 0.96
		var n_fr: int = maxi(4, int(floor((ancho - 0.6) / paso_f)))
		var lat_ini: float = -(float(n_fr) * paso_f) * 0.5
		for i in range(n_fr):
			var lat0: float = lat_ini + float(i) * paso_f + 0.16
			var lat1: float = lat0 + 0.58
			var f0 := p_b + rad * d_ceb + right * lat0 + Vector3(0.0, y_p + 0.002, 0.0)
			var f1 := p_b + rad * d_ceb + right * lat1 + Vector3(0.0, y_p + 0.002, 0.0)
			var f2 := p_b + rad * (d_ceb + largo_f) + right * lat1 + Vector3(0.0, y_p + 0.002, 0.0)
			var f3 := p_b + rad * (d_ceb + largo_f) + right * lat0 + Vector3(0.0, y_p + 0.002, 0.0)
			_agregar_quad_arriba(st_blanca, f0, f3, f2, f1, 0.5)

	# Línea de parada (PARE/Semáforo: 0.50m blanca antes de la cebra) o dientes de tiburón (Ceda el paso)
	if n_ent > 0:
		var d_stop: float = 4.2 if bool(cfg["pasos_peatonales"]) else 1.2
		var lim_l: float = -half_w + 0.25
		var lim_r: float = lat_div - 0.24 if n_sal > 0 else half_w - 0.25
		if lim_r > lim_l + 0.4:
			if control == "ceda":
				var n_d: int = maxi(3, int(round((lim_r - lim_l) / 0.85)))
				for i in range(n_d):
					var t0: float = lerpf(lim_l, lim_r, float(i) / float(n_d))
					var t1: float = lerpf(lim_l, lim_r, (float(i) + 0.68) / float(n_d))
					var tm: float = (t0 + t1) * 0.5
					_agregar_tri_arriba(
						st_blanca,
						p_b + rad * (d_stop + 0.55) + right * t0 + Vector3(0.0, y_p, 0.0),
						p_b + rad * (d_stop + 0.55) + right * t1 + Vector3(0.0, y_p, 0.0),
						p_b + rad * d_stop + right * tm + Vector3(0.0, y_p, 0.0),
						0.5
					)
			elif control == "pare" or control == "semaforo":
				_agregar_quad_arriba(
					st_blanca,
					p_b + rad * d_stop + right * lim_l + Vector3(0.0, y_p, 0.0),
					p_b + rad * d_stop + right * lim_r + Vector3(0.0, y_p, 0.0),
					p_b + rad * (d_stop + 0.50) + right * lim_r + Vector3(0.0, y_p, 0.0),
					p_b + rad * (d_stop + 0.50) + right * lim_l + Vector3(0.0, y_p, 0.0),
					0.5
				)

	# Flechas direccionales en cada carril
	if long_r >= 7.5:
		var d_fl: float = long_r - 2.6
		for c_i in range(n_tot):
			var lat_f: float = -half_w + (float(c_i) + 0.5) * w_lane
			var p_f := p_b + rad * d_fl + right * lat_f + Vector3(0.0, y_p + 0.002, 0.0)
			_agregar_flecha(st_blanca, p_f, -rad if c_i < n_ent else rad, 2.4, 1.1)


static func _agregar_cuadricula_antibloqueo(st_amarilla: SurfaceTool, r_nuc: float) -> void:
	# Marca "No bloquear cruce" (cuadrícula diagonal amarilla típica de intersecciones semaforizadas en Colombia/Latam)
	var h: float = r_nuc * 0.62
	var y_q: float = ALTURA_PINTURA + 0.002
	var w_b: float = 0.14
	# Marco exterior del recuadro
	for seg: Array in [
		[Vector3(-h, y_q, -h), Vector3(h, y_q, -h)],
		[Vector3(h, y_q, -h), Vector3(h, y_q, h)],
		[Vector3(h, y_q, h), Vector3(-h, y_q, h)],
		[Vector3(-h, y_q, h), Vector3(-h, y_q, -h)]
	]:
		_agregar_franja_amarilla(st_amarilla, seg[0], seg[1], w_b)
	# Diagonales cruzadas en X (dos familias perpendiculares)
	for off in [-h * 0.48, 0.0, h * 0.48]:
		var lim: float = h - absf(off)
		if lim > 0.6:
			_agregar_franja_amarilla(st_amarilla, Vector3(-lim + maxf(0.0, off), y_q, -lim - minf(0.0, off)), Vector3(lim + minf(0.0, off), y_q, lim - maxf(0.0, off)), w_b * 0.85)
			_agregar_franja_amarilla(st_amarilla, Vector3(-lim + maxf(0.0, off), y_q, lim + minf(0.0, off)), Vector3(lim + minf(0.0, off), y_q, -lim + maxf(0.0, off)), w_b * 0.85)


static func _agregar_franja_amarilla(st: SurfaceTool, p0: Vector3, p1: Vector3, ancho: float) -> void:
	var d := p1 - p0
	d.y = 0.0
	if d.length_squared() < 0.001:
		return
	var perp := Vector3(-d.z, 0.0, d.x).normalized() * (ancho * 0.5)
	_agregar_quad_arriba(st, p0 - perp, p1 - perp, p1 + perp, p0 + perp, 0.5)


static func _agregar_texto_pare_suelo(raiz: Node3D, cfg: Dictionary, ramal: Dictionary) -> void:
	var n_ent: int = int(ramal.get("carriles_entrada", 1))
	if n_ent <= 0:
		return
	var ang: float = float(ramal["angulo"])
	var ancho: float = float(ramal["ancho"])
	var half_w: float = ancho * 0.5
	var n_sal: int = int(ramal.get("carriles_salida", 1))
	var n_tot: int = maxi(1, n_ent + n_sal)
	var w_lane: float = ancho / float(n_tot)
	var r_nuc: float = float(cfg["radio_nucleo"])
	var d_stop: float = 4.2 if bool(cfg["pasos_peatonales"]) else 1.2
	var d_txt: float = d_stop + 2.1
	var rad := Vector3(cos(ang), 0.0, -sin(ang))
	var right := Vector3(sin(ang), 0.0, cos(ang))
	# Centro transversal de los carriles de entrada
	var lat_ent_centro: float = -half_w + (float(n_ent) * w_lane) * 0.5

	var fuente: Font = load("res://recursos/fonts/Moderniz.otf") as Font if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
	var ancho_objetivo: float = w_lane * 0.76
	var ancho_px: float = 220.0
	if fuente:
		ancho_px = maxf(60.0, fuente.get_string_size("PARE", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	var p_size: float = clampf(ancho_objetivo / ancho_px, 0.008, 0.0155)
	var dir_lectura := -rad
	var yaw := atan2(dir_lectura.x, dir_lectura.z)
	for c in range(n_ent):
		var lat_lane: float = -half_w + (float(c) + 0.5) * w_lane
		var lbl := Label3D.new()
		lbl.name = "MarcaPareSuelo_%d" % c
		lbl.text = "PARE"
		lbl.font_size = 64
		lbl.pixel_size = p_size
		lbl.outline_size = 0
		lbl.modulate = Color(0.96, 0.97, 0.98, 0.96)
		lbl.shaded = false
		lbl.double_sided = false
		if fuente:
			lbl.font = fuente
		# Estirar en la dirección de marcha sin ensanchar más allá del carril
		lbl.scale = Vector3(1.0, 1.85, 1.0)
		raiz.add_child(lbl)
		lbl.position = rad * (r_nuc + d_txt) + right * lat_lane + Vector3(0.0, ALTURA_PINTURA + 0.014, 0.0)
		# Acostar plano sobre el asfalto y orientar para que se lea derecho al entrar hacia el cruce (-rad)
		lbl.rotation = Vector3(-PI * 0.5, yaw + PI, 0.0)


const RUTA_MODELO_PARE := "res://mundo/editor_mapas/modelos/senal_pare.glb"
const RUTA_MODELO_CEDA := "res://mundo/editor_mapas/modelos/senal_ceda.glb"
const RUTA_MODELO_SEMAFORO := "res://mundo/editor_mapas/modelos/semaforo_colombia.glb"
const SCRIPT_SEMAFORO := "res://mundo/editor_mapas/ControladorSemaforoVial.gd"

static func _agregar_poste_control(raiz: Node3D, cfg: Dictionary, ramal: Dictionary, control: String) -> void:
	var ang: float = float(ramal["angulo"])
	var half_w: float = float(ramal["ancho"]) * 0.5
	var r_nuc: float = float(cfg["radio_nucleo"])
	var alt_bord: float = float(cfg.get("altura_bordillo", 0.18))
	var rad := Vector3(cos(ang), 0.0, -sin(ang))
	var right := Vector3(sin(ang), 0.0, cos(ang))
	# Esquina derecha de entrada (-right) sobre la acera, según Manual de Señalización Vial Colombia
	var pos := rad * (r_nuc + 1.9) - right * (half_w + 1.15)
	pos.y = ALTURA_CALZADA + alt_bord

	var ruta_glb: String = RUTA_MODELO_PARE
	match control:
		"semaforo":
			ruta_glb = RUTA_MODELO_SEMAFORO
		"ceda":
			ruta_glb = RUTA_MODELO_CEDA

	var nodo: Node3D = null
	if ResourceLoader.exists(ruta_glb):
		var sc: PackedScene = load(ruta_glb) as PackedScene
		if sc != null:
			nodo = sc.instantiate() as Node3D

	if nodo == null:
		nodo = Node3D.new()
	nodo.name = "Poste_%s" % control
	nodo.position = pos
	nodo.rotation.y = atan2(rad.x, rad.z)
	if control == "pare" or control == "ceda":
		_desactivar_sombra_placa_superior(nodo)
	if control == "semaforo" and ResourceLoader.exists(SCRIPT_SEMAFORO):
		var ctrl_sc: Script = load(SCRIPT_SEMAFORO) as Script
		if ctrl_sc != null:
			nodo.set_script(ctrl_sc)
			# Sincronizar fase por orientación del ramal (N/S vs E/O)
			var grupo_fase := 0 if absf(rad.x) <= absf(rad.z) else 1
			nodo.set("duracion_verde", 3.4)
			nodo.set("duracion_amarillo", 0.75)
			nodo.set("duracion_rojo", 4.15)
			nodo.set("offset_fase", 0.0 if grupo_fase == 0 else 4.15)
	raiz.add_child(nodo)


static func _desactivar_sombra_placa_superior(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		var nom := nodo.name.to_lower()
		# Quitar sombra proyectada de la placa superior/abrazaderas, dejando intacta la del poste y base inferior
		if nom.contains("placa") or nom.contains("abrazadera") or nom.contains("soporte") or nom.contains("tapa") or nom.contains("tornillo"):
			(nodo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for h in nodo.get_children():
		_desactivar_sombra_placa_superior(h)


# ──────────────────────────────────────────────────────────────────────────────
# HELPERS DE MALLA Y MATERIALES
# ──────────────────────────────────────────────────────────────────────────────

static func _pt_polar(r: float, ang: float, y: float) -> Vector3:
	return Vector3(cos(ang) * r, y, -sin(ang) * r)

static func _agregar_tri_arriba(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_s: float) -> void:
	var n := (c - a).cross(b - a)
	if n.y < 0.0:
		var tmp := b; b = c; c = tmp
		n = -n
	if n.length_squared() < 0.0001:
		return
	n = n.normalized()
	st.set_normal(n); st.set_uv(Vector2(a.x, a.z) * uv_s); st.add_vertex(a)
	st.set_normal(n); st.set_uv(Vector2(b.x, b.z) * uv_s); st.add_vertex(b)
	st.set_normal(n); st.set_uv(Vector2(c.x, c.z) * uv_s); st.add_vertex(c)

static func _agregar_quad_arriba(st: SurfaceTool, p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, uv_s: float) -> void:
	_agregar_tri_arriba(st, p00, p10, p11, uv_s)
	_agregar_tri_arriba(st, p00, p11, p01, uv_s)

static func _agregar_quad_lat(st: SurfaceTool, ab: Vector3, bb: Vector3, bt: Vector3, at: Vector3, ndir: Vector3) -> void:
	var n := (bt - ab).cross(bb - ab)
	if n.dot(ndir) < 0.0:
		var t1 := ab; var t2 := at
		st.set_normal(ndir); st.set_uv(Vector2(ab.x, ab.y) * 0.25); st.add_vertex(ab)
		st.set_normal(ndir); st.set_uv(Vector2(bt.x, bt.y) * 0.25); st.add_vertex(bt)
		st.set_normal(ndir); st.set_uv(Vector2(bb.x, bb.y) * 0.25); st.add_vertex(bb)
		st.set_normal(ndir); st.set_uv(Vector2(t1.x, t1.y) * 0.25); st.add_vertex(t1)
		st.set_normal(ndir); st.set_uv(Vector2(t2.x, t2.y) * 0.25); st.add_vertex(t2)
		st.set_normal(ndir); st.set_uv(Vector2(bt.x, bt.y) * 0.25); st.add_vertex(bt)
	else:
		st.set_normal(ndir); st.set_uv(Vector2(ab.x, ab.y) * 0.25); st.add_vertex(ab)
		st.set_normal(ndir); st.set_uv(Vector2(bb.x, bb.y) * 0.25); st.add_vertex(bb)
		st.set_normal(ndir); st.set_uv(Vector2(bt.x, bt.y) * 0.25); st.add_vertex(bt)
		st.set_normal(ndir); st.set_uv(Vector2(ab.x, ab.y) * 0.25); st.add_vertex(ab)
		st.set_normal(ndir); st.set_uv(Vector2(bt.x, bt.y) * 0.25); st.add_vertex(bt)
		st.set_normal(ndir); st.set_uv(Vector2(at.x, at.y) * 0.25); st.add_vertex(at)

static func _agregar_acera_uv(st: SurfaceTool, p0: Vector3, p1: Vector3, d0: Vector3, d1: Vector3, ancho: float, alto: float, u0: float, u1: float) -> void:
	var n0 := d0.normalized()
	var n1 := d1.normalized()
	var yt := Vector3(0.0, alto, 0.0)
	var o0 := p0 + n0 * ancho
	var o1 := p1 + n1 * ancho
	var t0 := p0 + yt; var t1 := p1 + yt; var ot0 := o0 + yt; var ot1 := o1 + yt
	var cy := (ot1 - t0).cross(t1 - t0).y
	if cy >= 0.0:
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(t0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u1)); st.add_vertex(t1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(ot1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(t0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(ot1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u0)); st.add_vertex(ot0)
	else:
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(t0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(ot1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u1)); st.add_vertex(t1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(t0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u0)); st.add_vertex(ot0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(ot1)
	var nm := (n0 + n1).normalized()
	_agregar_quad_lat(st, p0, p1, t1, t0, -nm)
	_agregar_quad_lat(st, o0, o1, ot1, ot0, nm)

static func _agregar_flecha(st: SurfaceTool, centro: Vector3, dir_fwd: Vector3, largo: float, ancho_p: float) -> void:
	var fwd := Vector3(dir_fwd.x, 0.0, dir_fwd.z).normalized()
	if fwd.length_squared() < 0.001:
		return
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var hl := largo * 0.5
	var tl := largo * 0.58
	var hs := ancho_p * 0.16
	var hh := ancho_p * 0.5
	_agregar_quad_arriba(st, centro - fwd * hl - right * hs, centro - fwd * hl + right * hs, centro + fwd * (tl - hl) + right * hs, centro + fwd * (tl - hl) - right * hs, 0.5)
	_agregar_tri_arriba(st, centro + fwd * (tl - hl) - right * hh, centro + fwd * (tl - hl) + right * hh, centro + fwd * hl, 0.5)

static func _finalizar(st: SurfaceTool, mat: Material, padre: Node3D, nombre: String, sombras: bool) -> ArrayMesh:
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombras else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mesh

static func _tex(ruta: String) -> Texture2D:
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null

static func _mat_calzada(superficie: int) -> StandardMaterial3D:
	var k := "cruce_calz_%d" % superficie
	if _cache_materiales.has(k):
		return _cache_materiales[k]
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.88
	match superficie:
		3:
			mat.albedo_texture = _tex(RUTA_ADOQUIN_ALB)
			var n := _tex(RUTA_ADOQUIN_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
			var r := _tex(RUTA_ADOQUIN_RGH); if r: mat.roughness_texture = r
		4:
			mat.albedo_texture = _tex(RUTA_RECEBO_ALB)
			var n := _tex(RUTA_RECEBO_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
		6:
			mat.albedo_texture = _tex(RUTA_ARENA_ALB)
			var n := _tex(RUTA_ARENA_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
		7:
			mat.albedo_texture = _tex(RUTA_CEMENTO_ALB)
			var n := _tex(RUTA_CEMENTO_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
			mat.albedo_color = Color(0.84, 0.84, 0.82)
		8:
			mat.albedo_texture = _tex(RUTA_TIERRA_ALB)
			var n := _tex(RUTA_TIERRA_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
		_:
			mat.albedo_texture = _tex(RUTA_ASFALTO_ALB)
			var n := _tex(RUTA_ASFALTO_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n; mat.normal_scale = 1.6
			var r := _tex(RUTA_ASFALTO_RGH); if r: mat.roughness_texture = r
			mat.albedo_color = Color(0.82, 0.84, 0.88)
			mat.roughness = 0.86
	_cache_materiales[k] = mat
	return mat

static func _mat_concreto() -> StandardMaterial3D:
	var k := "cruce_concreto"
	if _cache_materiales.has(k):
		return _cache_materiales[k]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(RUTA_CEMENTO_ALB)
	var n := _tex(RUTA_CEMENTO_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
	mat.albedo_color = Color(0.76, 0.76, 0.74)
	mat.roughness = 0.86
	_cache_materiales[k] = mat
	return mat

static func _mat_acera() -> StandardMaterial3D:
	var k := "cruce_acera"
	if _cache_materiales.has(k):
		return _cache_materiales[k]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(RUTA_ACERA_ALB)
	var n := _tex(RUTA_ACERA_NRM); if n: mat.normal_enabled = true; mat.normal_texture = n
	mat.albedo_color = Color(0.84, 0.84, 0.82)
	mat.roughness = 0.88
	_cache_materiales[k] = mat
	return mat

static func _mat_faldon() -> StandardMaterial3D:
	var k := "cruce_faldon"
	if _cache_materiales.has(k):
		return _cache_materiales[k]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.20, 0.22)
	mat.roughness = 0.94
	_cache_materiales[k] = mat
	return mat

static func _mat_pintura(c: Color) -> StandardMaterial3D:
	var k := "cruce_pint_%s" % c.to_html(true)
	if _cache_materiales.has(k):
		return _cache_materiales[k]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.68
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache_materiales[k] = mat
	return mat
