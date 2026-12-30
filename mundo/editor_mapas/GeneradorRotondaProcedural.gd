class_name GeneradorRotondaProcedural
extends RefCounted
## Generador procedural de rotondas y glorietas para el Editor de Mapas.
## Reemplaza los modelos .glb estáticos por geometría paramétrica exacta:
## - Cualquier número de salidas (3..12) o ángulos/anchos personalizados por ramal.
## - Ancho de calzada, bordillos y demarcación en escala métrica real (sin deformación al escalar).
## - Múltiples carriles anulares (1..4) y estilos de isla central (cesped, concreto, adoquin, mini, vacia).
## - Islas divisorias triangulares, pasos peatonales (cebras), faldón inferior y colisión física exacta.
## Compatible con los renderers mobile y gl_compatibility (SurfaceTool / ArrayMesh).

const ESTILOS_ISLA := ["cesped", "concreto", "adoquin", "mini", "vacia"]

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
const RUTA_BORDILLO_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_albedo.png"
const RUTA_BORDILLO_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_normal.png"
const RUTA_ISLA_ADOQUIN_ALB := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_albedo.png"
const RUTA_ISLA_ADOQUIN_NRM := "res://recursos/texturas/mapas/02_vias_urbanismo/adoquin_pbr/adoquin_normal.png"
const RUTA_CESPED_ALB := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde.png"
const RUTA_CESPED_NRM := "res://recursos/texturas/mapas/01_terrenos/pincel_pbr/cesped_verde_normal.png"

# Igual que shader_parameter/escala_asfalto en Carretera_PBR_Realista.tres
const ESCALA_UV_ASFALTO: float = 0.14
const ESCALA_UV_CONCRETO: float = 0.35
const ESCALA_UV_CESPED: float = 0.24
const ALTURA_CALZADA: float = 0.025
const ALTURA_PINTURA: float = 0.052
const PROFUNDIDAD_FALDON: float = 0.60

static var _cache_materiales: Dictionary = {}


# ──────────────────────────────────────────────────────────────────────────────
# API PÚBLICA DE CONFIGURACIÓN
# ──────────────────────────────────────────────────────────────────────────────

static func generar_salidas_uniformes(
		num_salidas: int,
		angulo_inicio: float = 0.0,
		ancho: float = 8.0,
		carriles: int = 2,
		longitud_acceso: float = 11.5) -> Array[Dictionary]:
	var n: int = clampi(num_salidas, 3, 12)
	var lista: Array[Dictionary] = []
	for i in range(n):
		var ang: float = angulo_inicio + float(i) * (TAU / float(n))
		lista.append({
			"angulo": ang,
			"ancho": maxf(4.0, ancho),
			"carriles": clampi(carriles, 1, 6),
			"longitud_acceso": maxf(4.0, longitud_acceso),
			"flare": clampf(ancho * 0.45, 2.5, 7.0)
		})
	return lista


static func normalizar_config(config_raw: Dictionary) -> Dictionary:
	var carriles_anillo: int = clampi(int(config_raw.get("carriles_anillo", 2)), 1, 4)
	var ancho_carril: float = clampf(float(config_raw.get("ancho_carril", 4.6)), 3.5, 6.0)
	var ancho_anillo: float = float(carriles_anillo) * ancho_carril + 1.0
	var estilo: String = str(config_raw.get("estilo_isla", "cesped"))
	if not (estilo in ESTILOS_ISLA):
		estilo = "cesped"

	var radio_min: float = maxf(7.5 if estilo == "mini" else 12.0, ancho_anillo * 0.5 + (2.0 if estilo == "mini" else 5.5))
	var radio_anillo: float = clampf(float(config_raw.get("radio_anillo", 18.0)), radio_min, 60.0)
	var r_in: float = maxf(1.2, radio_anillo - ancho_anillo * 0.5)
	var r_out: float = radio_anillo + ancho_anillo * 0.5
	var rot_y: float = float(config_raw.get("rotacion_y", 0.0))

	var salidas_in: Array = config_raw.get("salidas", [])
	var salidas: Array[Dictionary] = []
	var ancho_def: float = clampf(float(config_raw.get("ancho_acceso_default", maxf(7.5, ancho_anillo * 0.85))), 4.0, 22.0)
	var long_def: float = clampf(float(config_raw.get("longitud_acceso", 11.5)), 4.0, 30.0)

	if salidas_in.is_empty():
		var n_sal: int = clampi(int(config_raw.get("num_salidas", 4)), 3, 12)
		salidas = generar_salidas_uniformes(n_sal, rot_y, ancho_def, maxi(2, carriles_anillo), long_def)
	else:
		for s in salidas_in:
			if s is Dictionary:
				var modo_s: String = str(s.get("modo", "doble"))
				if not (modo_s in ["doble", "solo_entrada", "solo_salida"]):
					modo_s = "doble"
				var carr_ent: int = 0
				var carr_sal: int = 0
				if s.has("carriles_entrada") or s.has("carriles_salida"):
					carr_ent = clampi(int(s.get("carriles_entrada", 0)), 0, 4)
					carr_sal = clampi(int(s.get("carriles_salida", 0)), 0, 4)
					if carr_ent + carr_sal <= 0:
						carr_sal = 1
				else:
					var carr_old: int = clampi(int(s.get("carriles", 1 if modo_s != "doble" else maxi(2, carriles_anillo))), 1, 6)
					if modo_s == "solo_entrada":
						carr_ent = carr_old
						carr_sal = 0
					elif modo_s == "solo_salida":
						carr_ent = 0
						carr_sal = carr_old
					elif carr_old == 1:
						carr_ent = 0
						carr_sal = 1
					else:
						carr_ent = int(floor(float(carr_old) * 0.5))
						carr_sal = carr_old - carr_ent
				# Actualizar modo derivado para compatibilidad
				if carr_ent > 0 and carr_sal > 0:
					modo_s = "doble"
				elif carr_ent > 0:
					modo_s = "solo_entrada"
				else:
					modo_s = "solo_salida"
				var carr_s: int = carr_ent + carr_sal
				var w_auto: float = maxf(4.4, float(carr_s) * ancho_carril + 0.6)
				var w_s: float = clampf(float(s.get("ancho", w_auto)), 4.0, 28.0)
				var ang_ent_deg: float = clampf(float(s.get("angulo_entrada", 0.0)), -35.0, 35.0)
				salidas.append({
					"angulo": wrapf(float(s.get("angulo", 0.0)), 0.0, TAU),
					"angulo_entrada": ang_ent_deg,
					"ancho": w_s,
					"carriles": carr_s,
					"carriles_entrada": carr_ent,
					"carriles_salida": carr_sal,
					"modo": modo_s,
					"longitud_acceso": clampf(float(s.get("longitud_acceso", long_def)), 4.0, 30.0),
					"flare": clampf(float(s.get("flare", clampf(w_s * 0.45, 2.2, 7.0))), 1.5, 9.0)
				})
		salidas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["angulo"]) < float(b["angulo"])
		)

	var alt_bord: float = 0.035 if estilo == "mini" else clampf(float(config_raw.get("altura_bordillo", 0.18)), 0.08, 0.40)

	return {
		"radio_anillo": radio_anillo,
		"radio_in": r_in,
		"radio_out": r_out,
		"carriles_anillo": carriles_anillo,
		"ancho_carril": ancho_carril,
		"ancho_anillo": ancho_anillo,
		"estilo_isla": estilo,
		"superficie": int(config_raw.get("superficie", 0)),
		"demarcacion": bool(config_raw.get("demarcacion", true)),
		"pasos_peatonales": bool(config_raw.get("pasos_peatonales", true)),
		"islas_divisorias": bool(config_raw.get("islas_divisorias", true)) and estilo != "mini",
		"delantal_camiones": bool(config_raw.get("delantal_camiones", true)) and r_in >= 6.5 and estilo != "mini" and estilo != "vacia",
		"aceras": bool(config_raw.get("aceras", false)),
		"ancho_acera": clampf(float(config_raw.get("ancho_acera", 2.4)), 1.2, 5.0),
		"altura_bordillo": alt_bord,
		"ancho_bordillo": 0.45 if estilo != "mini" else 0.25,
		"rotacion_y": rot_y,
		"num_salidas": salidas.size(),
		"salidas": salidas,
		"segmentos_anillo": clampi(int(round(TAU * r_out / 2.2)), 48, 96)
	}


static func obtener_info_salida(cfg: Dictionary, salida: Dictionary) -> Dictionary:
	var ang: float = float(salida["angulo"])
	var dir_ang: float = ang + deg_to_rad(float(salida.get("angulo_entrada", 0.0)))
	var rad_pos := Vector3(cos(ang), 0.0, -sin(ang))
	var rad := Vector3(cos(dir_ang), 0.0, -sin(dir_ang))
	var right := Vector3(sin(dir_ang), 0.0, cos(dir_ang))
	var r_out: float = float(cfg["radio_out"])
	var long_acc: float = float(salida["longitud_acceso"])
	var pos_borde := rad_pos * r_out
	# Un solo punto de conexión exactamente en la boca del brazo procedural (sin tramo extra)
	var pos_ext := pos_borde + rad * (long_acc - 0.12)
	var pos_in := pos_ext
	return {
		"angulo": ang,
		"angulo_entrada": float(salida.get("angulo_entrada", 0.0)),
		"rad": rad,
		"rad_pos": rad_pos,
		"right": right,
		"pos_borde": pos_borde,
		"pos_in": pos_in,
		"pos_ext": pos_ext
	}


# ──────────────────────────────────────────────────────────────────────────────
# CONSTRUCCIÓN DEL NODO 3D COMPLETO (O PREVIEW FANTASMA)
# ──────────────────────────────────────────────────────────────────────────────

static func construir_rotonda(config_raw: Dictionary, es_preview: bool = false, con_colision: bool = true) -> Node3D:
	var cfg := normalizar_config(config_raw)
	var raiz := Node3D.new()
	raiz.name = "PreviewRotondaProcedural" if es_preview else "MallaRotondaProcedural"

	var r_in: float = float(cfg["radio_in"])
	var r_out: float = float(cfg["radio_out"])
	var segs: int = int(cfg["segmentos_anillo"])
	var salidas: Array = cfg["salidas"]
	var estilo: String = str(cfg["estilo_isla"])
	var alt_bord: float = float(cfg["altura_bordillo"])
	var ancho_bord: float = float(cfg["ancho_bordillo"])
	var surf_tipo: int = int(cfg["superficie"])

	var st_calzada := SurfaceTool.new()
	st_calzada.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_faldon := SurfaceTool.new()
	st_faldon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_bordillo := SurfaceTool.new()
	st_bordillo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_acera := SurfaceTool.new()
	st_acera.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_isla := SurfaceTool.new()
	st_isla.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_delantal := SurfaceTool.new()
	st_delantal.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_pintura_blanca := SurfaceTool.new()
	st_pintura_blanca.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_pintura_amarilla := SurfaceTool.new()
	st_pintura_amarilla.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Calzada anular continua
	_agregar_anillo(st_calzada, r_in, r_out, ALTURA_CALZADA, segs, ESCALA_UV_ASFALTO)
	_agregar_faldon_cilindrico(st_faldon, r_in, ALTURA_CALZADA, ALTURA_CALZADA - PROFUNDIDAD_FALDON, segs, true)

	# 2. Pre-calcular flare y ancho angular seguro para cada brazo según la distancia real a sus vecinos
	#    (evita que dos salidas cercanas o un anillo pequeño crucen sus aceras)
	var usar_aceras: bool = bool(cfg.get("aceras", false))
	var st_borde_ext: SurfaceTool = st_acera if usar_aceras else st_bordillo
	var n_sal: int = salidas.size()
	var huecos_angulares: Array[Vector2] = [] # (ang_inicio, ang_fin) ocupados por cada brazo
	var ancho_bord_base: float = float(cfg["ancho_bordillo"]) + (float(cfg.get("ancho_acera", 2.8)) if usar_aceras else 0.0)
	var flares_seguros: Array[float] = []
	var bordes_seguros: Array[float] = []
	for i in range(n_sal):
		var s_i: Dictionary = salidas[i]
		var a_i: float = float(s_i["angulo"])
		var hw_i: float = float(s_i["ancho"]) * 0.5
		var ang_calz_i: float = clampf(asin(clampf(hw_i / r_out, 0.04, 0.85)), 0.05, 0.65)
		var gap_izq: float = TAU
		var gap_der: float = TAU
		if n_sal >= 2:
			var a_prev: float = float(salidas[(i - 1 + n_sal) % n_sal]["angulo"])
			var a_next: float = float(salidas[(i + 1) % n_sal]["angulo"])
			var hw_prev: float = float(salidas[(i - 1 + n_sal) % n_sal]["ancho"]) * 0.5
			var hw_next: float = float(salidas[(i + 1) % n_sal]["ancho"]) * 0.5
			var ang_prev: float = clampf(asin(clampf(hw_prev / r_out, 0.04, 0.85)), 0.05, 0.65)
			var ang_next: float = clampf(asin(clampf(hw_next / r_out, 0.04, 0.85)), 0.05, 0.65)
			var d_prev: float = a_i - a_prev
			while d_prev <= 0.0:
				d_prev += TAU
			var d_next: float = a_next - a_i
			while d_next <= 0.0:
				d_next += TAU
			gap_izq = maxf(0.0, d_prev - ang_calz_i - ang_prev)
			gap_der = maxf(0.0, d_next - ang_calz_i - ang_next)
		var gap_min: float = minf(gap_izq, gap_der)
		# Limitar el flare al 35% del hueco libre hacia el vecino más cercano
		var flare_max_rad: float = gap_min * 0.35
		var hw_flare_des: float = hw_i + float(s_i["flare"])
		var ang_flare_max: float = clampf(ang_calz_i + flare_max_rad, ang_calz_i, 0.72)
		var hw_flare_seg: float = maxf(hw_i, minf(hw_flare_des, r_out * sin(ang_flare_max)))
		flares_seguros.append(maxf(0.0, hw_flare_seg - hw_i))
		# Limitar también el ancho de la acera exterior si dos brazos quedan casi pegados
		var cuerda_libre: float = maxf(0.4, (gap_min - flare_max_rad * 1.4) * r_out)
		bordes_seguros.append(clampf(minf(ancho_bord_base, cuerda_libre * 0.42), 0.35, ancho_bord_base))

	var curvas_brazos: Array[Dictionary] = []
	for i in range(n_sal):
		var res_b := _agregar_brazo_salida(st_calzada, st_faldon, st_borde_ext, cfg, salidas[i], flares_seguros[i], bordes_seguros[i])
		huecos_angulares.append(res_b["hueco"])
		curvas_brazos.append(res_b)

	# 3. Bordillos / aceras exteriores y relleno sólido de concreto en ángulos pequeños entre salidas cercanas
	if not es_preview or estilo != "vacia":
		_agregar_bordillos_exteriores(st_borde_ext, st_faldon, cfg, huecos_angulares)
		if usar_aceras and n_sal >= 2:
			_rellenar_cunas_aceras_cercanas(st_bordillo, st_faldon, cfg, curvas_brazos, ancho_bord_base)

	# 4. Isla central (según estilo)
	var usar_delantal: bool = bool(cfg["delantal_camiones"])
	var ancho_delantal: float = clampf(r_in * 0.18, 1.4, 2.6) if usar_delantal else 0.0
	var r_isla_sup: float = maxf(0.8, r_in - ancho_delantal)
	if estilo == "vacia":
		_agregar_disco(st_calzada, r_in + 0.05, ALTURA_CALZADA, segs, ESCALA_UV_ASFALTO)
	elif estilo == "mini":
		_agregar_disco(st_bordillo, r_in, ALTURA_CALZADA + alt_bord, segs, ESCALA_UV_CONCRETO)
		_agregar_anillo_vertical(st_bordillo, r_in, ALTURA_CALZADA, ALTURA_CALZADA + alt_bord, segs, false)
	else:
		if usar_delantal:
			_agregar_anillo_inclinado(st_delantal, r_isla_sup, r_in, ALTURA_CALZADA + alt_bord * 0.65, ALTURA_CALZADA + 0.06, segs, ESCALA_UV_CONCRETO)
			_agregar_anillo_vertical(st_bordillo, r_in, ALTURA_CALZADA, ALTURA_CALZADA + 0.06, segs, false)
			_agregar_bordillo_circular(st_bordillo, r_isla_sup, ancho_bord, ALTURA_CALZADA + alt_bord * 0.65, ALTURA_CALZADA + alt_bord, segs)
		else:
			_agregar_bordillo_circular(st_bordillo, r_in, ancho_bord, ALTURA_CALZADA, ALTURA_CALZADA + alt_bord, segs)
		var r_relleno: float = maxf(0.5, r_isla_sup - ancho_bord)
		var alt_centro: float = ALTURA_CALZADA + alt_bord + (clampf(r_relleno * 0.035, 0.0, 0.45) if estilo == "cesped" else 0.0)
		_agregar_domo_isla(st_isla, r_relleno, ALTURA_CALZADA + alt_bord, alt_centro, segs, ESCALA_UV_CESPED if estilo == "cesped" else ESCALA_UV_CONCRETO)

	# 5. Islas divisorias triangulares en cada acceso
	if bool(cfg["islas_divisorias"]):
		for s in salidas:
			_agregar_isla_divisoria(st_bordillo, st_pintura_amarilla, cfg, s)

	# 6. Demarcación vial (líneas de carril, borde, ceda el paso y cebras)
	if bool(cfg["demarcacion"]) and not es_preview:
		_agregar_demarcacion_anillo(st_pintura_blanca, st_pintura_amarilla, cfg)
		for s in salidas:
			_agregar_demarcacion_brazo(st_pintura_blanca, st_pintura_amarilla, cfg, s)

	# Material fantasma único si es preview
	var mat_preview: StandardMaterial3D = null
	if es_preview:
		mat_preview = StandardMaterial3D.new()
		mat_preview.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_preview.albedo_color = Color(0.88, 0.68, 0.28, 0.42)
		mat_preview.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_preview.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_preview.no_depth_test = true
		mat_preview.render_priority = 10

	var mat_calz: Material = mat_preview if es_preview else _obtener_material_calzada(surf_tipo)
	var mesh_calzada := _finalizar_st(st_calzada, mat_calz, raiz, "CalzadaRotonda", not es_preview)

	if not es_preview:
		_finalizar_st(st_faldon, _obtener_material_faldon(), raiz, "FaldonRotonda", false)

	_finalizar_st(st_bordillo, mat_preview if es_preview else _obtener_material_bordillo(), raiz, "BordillosRotonda", not es_preview)
	if usar_aceras:
		_finalizar_st(st_acera, mat_preview if es_preview else _obtener_material_acera(), raiz, "AcerasRotonda", not es_preview)

	if not es_preview and usar_delantal:
		_finalizar_st(st_delantal, _obtener_material_delantal(), raiz, "DelantalCamiones", false)

	if estilo != "vacia" and estilo != "mini":
		_finalizar_st(st_isla, mat_preview if es_preview else _obtener_material_isla(estilo), raiz, "IslaCentralRotonda", false)

	if not es_preview and bool(cfg["demarcacion"]):
		_finalizar_st(st_pintura_blanca, _obtener_material_pintura(Color(0.95, 0.96, 0.97, 0.96)), raiz, "DemarcacionBlanca", false)
		_finalizar_st(st_pintura_amarilla, _obtener_material_pintura(Color(0.92, 0.72, 0.16, 0.96)), raiz, "DemarcacionAmarilla", false)

	# 7. Colisiones físicas exactas
	if con_colision and not es_preview:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "ColisionRotonda"
		raiz.add_child(cuerpo)

		if mesh_calzada != null and mesh_calzada.get_surface_count() > 0:
			var col_calz := CollisionShape3D.new()
			col_calz.name = "ColisionCalzada"
			var forma := ConcavePolygonShape3D.new()
			forma.set_faces(mesh_calzada.get_faces())
			col_calz.shape = forma
			cuerpo.add_child(col_calz)

		if estilo != "vacia" and estilo != "mini":
			var col_isla := CollisionShape3D.new()
			col_isla.name = "ColisionIslaCentral"
			var cyl := CylinderShape3D.new()
			cyl.radius = maxf(1.0, r_isla_sup)
			cyl.height = alt_bord + 0.9
			col_isla.shape = cyl
			col_isla.position = Vector3(0.0, (alt_bord + 0.9) * 0.5, 0.0)
			cuerpo.add_child(col_isla)

	return raiz


# ──────────────────────────────────────────────────────────────────────────────
# HELPERS DE GEOMETRÍA (WINDING CCW VISTO DESDE +Y)
# ──────────────────────────────────────────────────────────────────────────────

static func _pt_polar(r: float, ang: float, y: float) -> Vector3:
	return Vector3(cos(ang) * r, y, -sin(ang) * r)


static func _agregar_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_scale: float) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.length_squared() < 0.0001:
		return
	st.set_normal(n)
	st.set_uv(Vector2(a.x, a.z) * uv_scale)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(Vector2(b.x, b.z) * uv_scale)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(Vector2(c.x, c.z) * uv_scale)
	st.add_vertex(c)


static func _agregar_quad_arriba(st: SurfaceTool, p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, uv_scale: float) -> void:
	# Garantizar normal apuntando hacia +Y
	var n := (p11 - p00).cross(p10 - p00)
	if n.y >= 0.0:
		_agregar_tri(st, p00, p10, p11, uv_scale)
		_agregar_tri(st, p00, p11, p01, uv_scale)
	else:
		_agregar_tri(st, p00, p11, p10, uv_scale)
		_agregar_tri(st, p00, p01, p11, uv_scale)


static func _agregar_quad_lateral(st: SurfaceTool, a_bot: Vector3, b_bot: Vector3, b_top: Vector3, a_top: Vector3, normal_dir: Vector3, uv_scale: float = 0.25) -> void:
	var n := (b_top - a_bot).cross(b_bot - a_bot)
	if n.dot(normal_dir) >= 0.0:
		_agregar_tri(st, a_bot, b_bot, b_top, uv_scale)
		_agregar_tri(st, a_bot, b_top, a_top, uv_scale)
	else:
		_agregar_tri(st, a_bot, b_top, b_bot, uv_scale)
		_agregar_tri(st, a_bot, a_top, b_top, uv_scale)


static func _agregar_anillo(st: SurfaceTool, r_in: float, r_out: float, y: float, segs: int, uv_scale: float) -> void:
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var i0 := _pt_polar(r_in, a0, y)
		var i1 := _pt_polar(r_in, a1, y)
		var o0 := _pt_polar(r_out, a0, y)
		var o1 := _pt_polar(r_out, a1, y)
		_agregar_quad_arriba(st, i0, o0, o1, i1, uv_scale)


static func _agregar_anillo_inclinado(st: SurfaceTool, r_in: float, r_out: float, y_in: float, y_out: float, segs: int, uv_scale: float) -> void:
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var i0 := _pt_polar(r_in, a0, y_in)
		var i1 := _pt_polar(r_in, a1, y_in)
		var o0 := _pt_polar(r_out, a0, y_out)
		var o1 := _pt_polar(r_out, a1, y_out)
		_agregar_quad_arriba(st, i0, o0, o1, i1, uv_scale)


static func _agregar_disco(st: SurfaceTool, r: float, y: float, segs: int, uv_scale: float) -> void:
	var c := Vector3(0.0, y, 0.0)
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var p0 := _pt_polar(r, a0, y)
		var p1 := _pt_polar(r, a1, y)
		_agregar_tri(st, c, p1, p0, uv_scale)


static func _agregar_domo_isla(st: SurfaceTool, r: float, y_borde: float, y_centro: float, segs: int, uv_scale: float) -> void:
	var anillos: int = 3
	var c := Vector3(0.0, y_centro, 0.0)
	for k in range(anillos):
		var t0: float = float(k) / float(anillos)
		var t1: float = float(k + 1) / float(anillos)
		var rk0: float = r * t0
		var rk1: float = r * t1
		var yk0: float = lerpf(y_centro, y_borde, t0 * t0)
		var yk1: float = lerpf(y_centro, y_borde, t1 * t1)
		for i in range(segs):
			var a0: float = (float(i) / float(segs)) * TAU
			var a1: float = (float(i + 1) / float(segs)) * TAU
			if k == 0:
				var p0 := _pt_polar(rk1, a0, yk1)
				var p1 := _pt_polar(rk1, a1, yk1)
				_agregar_tri(st, c, p1, p0, uv_scale)
			else:
				_agregar_quad_arriba(
					st,
					_pt_polar(rk0, a0, yk0),
					_pt_polar(rk1, a0, yk1),
					_pt_polar(rk1, a1, yk1),
					_pt_polar(rk0, a1, yk0),
					uv_scale
				)


static func _agregar_anillo_vertical(st: SurfaceTool, r: float, y_bot: float, y_top: float, segs: int, hacia_adentro: bool) -> void:
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var am: float = (a0 + a1) * 0.5
		var n_dir := Vector3(-cos(am), 0.0, sin(am)) if hacia_adentro else Vector3(cos(am), 0.0, -sin(am))
		_agregar_quad_lateral(
			st,
			_pt_polar(r, a0, y_bot),
			_pt_polar(r, a1, y_bot),
			_pt_polar(r, a1, y_top),
			_pt_polar(r, a0, y_top),
			n_dir
		)


static func _agregar_faldon_cilindrico(st: SurfaceTool, r: float, y_top: float, y_bot: float, segs: int, hacia_adentro: bool) -> void:
	_agregar_anillo_vertical(st, r, y_bot, y_top, segs, hacia_adentro)


static func _agregar_bordillo_circular(st: SurfaceTool, r_ext: float, ancho: float, y_bot: float, y_top: float, segs: int) -> void:
	var r_int: float = maxf(0.2, r_ext - ancho)
	_agregar_anillo(st, r_int, r_ext, y_top, segs, ESCALA_UV_CONCRETO)
	_agregar_anillo_vertical(st, r_ext, y_bot, y_top, segs, false)
	_agregar_anillo_vertical(st, r_int, y_bot, y_top, segs, true)


static func _agregar_brazo_salida(
		st_calzada: SurfaceTool,
		st_faldon: SurfaceTool,
		st_bordillo: SurfaceTool,
		cfg: Dictionary,
		salida: Dictionary,
		flare_override: float = -1.0,
		ancho_bord_override: float = -1.0) -> Dictionary:
	var ang: float = float(salida["angulo"])
	var dir_ang: float = ang + deg_to_rad(float(salida.get("angulo_entrada", 0.0)))
	var ancho: float = float(salida["ancho"])
	var half_w: float = ancho * 0.5
	var long_acc: float = float(salida["longitud_acceso"])
	var flare: float = flare_override if flare_override >= 0.0 else float(salida["flare"])
	var r_out: float = float(cfg["radio_out"])
	var r_end: float = r_out + long_acc
	var alt_bord: float = float(cfg["altura_bordillo"])
	var usar_aceras: bool = bool(cfg.get("aceras", false))
	var ancho_bord_def: float = float(cfg["ancho_bordillo"]) + (float(cfg.get("ancho_acera", 2.8)) if usar_aceras else 0.0)
	var ancho_bord: float = ancho_bord_override if ancho_bord_override >= 0.0 else ancho_bord_def

	var rad_pos := Vector3(cos(ang), 0.0, -sin(ang))
	var rad := Vector3(cos(dir_ang), 0.0, -sin(dir_ang))
	var right := Vector3(sin(dir_ang), 0.0, cos(dir_ang))
	var p_borde_base := rad_pos * r_out + Vector3(0.0, ALTURA_CALZADA, 0.0)

	var hw_flare: float = half_w + flare
	# Ángulo que ocupa el abocardado sobre el borde exterior del anillo
	var ang_half: float = clampf(asin(clampf(hw_flare / r_out, 0.05, 0.85)), 0.06, 0.72)

	# 1. Tramo curvo abocardado con curva de Bézier cuadrática pura (sin panzas ni quiebres)
	var pasos_flare: int = 14
	var len_union: float = clampf(flare * 1.65, 3.2, long_acc * 0.62)
	var u_acum: float = 0.0
	var ang_a: float = ang - ang_half
	var ang_b: float = ang + ang_half
	var pa := _pt_polar(r_out, ang_a, ALTURA_CALZADA)
	var pb := _pt_polar(r_out, ang_b, ALTURA_CALZADA)
	var l_prev: Vector3 = pa if (pa - p_borde_base).dot(right) < 0.0 else pb
	var r_prev: Vector3 = pb if l_prev == pa else pa
	var n_izq_prev := Vector3(l_prev.x, 0.0, l_prev.z).normalized()
	var n_der_prev := Vector3(r_prev.x, 0.0, r_prev.z).normalized()

	var l_ini := l_prev
	var r_ini := r_prev
	var pts_izq := PackedVector3Array([l_ini])
	var pts_der := PackedVector3Array([r_ini])
	var l_end_f := p_borde_base + rad * len_union - right * half_w
	var r_end_f := p_borde_base + rad * len_union + right * half_w
	# Si el ángulo de entrada mete alguna esquina dentro del anillo, alargar len_union automáticamente
	var r_min_ext: float = r_out + 1.8
	for _it in range(4):
		var rl_e: float = Vector2(l_end_f.x, l_end_f.z).length()
		var rr_e: float = Vector2(r_end_f.x, r_end_f.z).length()
		if rl_e >= r_min_ext and rr_e >= r_min_ext:
			break
		len_union += 1.2
		l_end_f = p_borde_base + rad * len_union - right * half_w
		r_end_f = p_borde_base + rad * len_union + right * half_w

	# Puntos de control suaves que respetan la tangente del brazo recto (elimina el ángulo brusco)
	var ctrl_l := l_end_f - rad * (len_union * 0.58)
	var ctrl_r := r_end_f - rad * (len_union * 0.58)
	# Mantener los controles fuera del anillo
	var dl_c := Vector2(ctrl_l.x, ctrl_l.z).length()
	if dl_c > 0.01 and dl_c < r_out + 0.15:
		ctrl_l.x *= (r_out + 0.15) / dl_c
		ctrl_l.z *= (r_out + 0.15) / dl_c
	var dr_c := Vector2(ctrl_r.x, ctrl_r.z).length()
	if dr_c > 0.01 and dr_c < r_out + 0.15:
		ctrl_r.x *= (r_out + 0.15) / dr_c
		ctrl_r.z *= (r_out + 0.15) / dr_c
	ctrl_l.y = ALTURA_CALZADA
	ctrl_r.y = ALTURA_CALZADA

	for i in range(pasos_flare):
		var t1: float = float(i + 1) / float(pasos_flare)
		var omt: float = 1.0 - t1
		var l1: Vector3 = (omt * omt) * l_ini + (2.0 * omt * t1) * ctrl_l + (t1 * t1) * l_end_f
		var r1: Vector3 = (omt * omt) * r_ini + (2.0 * omt * t1) * ctrl_r + (t1 * t1) * r_end_f
		# Blindaje geométrico: ningún borde lateral del brazo puede entrar dentro del círculo r_out
		var d_l1 := Vector2(l1.x, l1.z).length()
		if d_l1 > 0.01 and d_l1 < r_out + 0.04:
			var sc_l := (r_out + 0.04) / d_l1
			l1.x *= sc_l
			l1.z *= sc_l
		var d_r1 := Vector2(r1.x, r1.z).length()
		if d_r1 > 0.01 and d_r1 < r_out + 0.04:
			var sc_r := (r_out + 0.04) / d_r1
			r1.x *= sc_r
			r1.z *= sc_r
		l1.y = ALTURA_CALZADA
		r1.y = ALTURA_CALZADA

		_agregar_quad_arriba(st_calzada, l_prev, l1, r1, r_prev, ESCALA_UV_ASFALTO)

		# Faldón inferior del brazo
		var off_f := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
		_agregar_quad_lateral(st_faldon, l_prev + off_f, l1 + off_f, l1, l_prev, -right)
		_agregar_quad_lateral(st_faldon, r_prev + off_f, r1 + off_f, r1, r_prev, right)

		# Normal perpendicular al segmento en el plano XZ para evitar cruces/traslapes en la esquina
		var seg_l := (l1 - l_prev).normalized()
		var n_izq_cur := Vector3(seg_l.z, 0.0, -seg_l.x).normalized()
		if n_izq_cur.dot(-right) < 0.0:
			n_izq_cur = -n_izq_cur
		var seg_r := (r1 - r_prev).normalized()
		var n_der_cur := Vector3(-seg_r.z, 0.0, seg_r.x).normalized()
		if n_der_cur.dot(right) < 0.0:
			n_der_cur = -n_der_cur
		if i == pasos_flare - 1:
			n_izq_cur = -right
			n_der_cur = right
		else:
			n_izq_cur = n_izq_prev.lerp(n_izq_cur, 0.55).normalized()
			n_der_cur = n_der_prev.lerp(n_der_cur, 0.55).normalized()

		var seg_len: float = l_prev.distance_to(l1)
		var u_next: float = u_acum + seg_len * 0.28
		_agregar_segmento_acera_continuo(st_bordillo, l_prev, l1, n_izq_prev, n_izq_cur, ancho_bord, alt_bord, u_acum, u_next)
		_agregar_segmento_acera_continuo(st_bordillo, r_prev, r1, n_der_prev, n_der_cur, ancho_bord, alt_bord, u_acum, u_next)
		pts_izq.append(l1)
		pts_der.append(r1)
		u_acum = u_next
		l_prev = l1
		r_prev = r1
		n_izq_prev = n_izq_cur
		n_der_prev = n_der_cur

	# 2. Rellenar la unión entre el arco real r_out y la cuerda del abocardado
	var pasos_arco: int = 6
	var p_centro_cuerda := l_ini.lerp(r_ini, 0.5)
	for i in range(pasos_arco):
		var a0: float = lerpf(ang - ang_half, ang + ang_half, float(i) / float(pasos_arco))
		var a1: float = lerpf(ang - ang_half, ang + ang_half, float(i + 1) / float(pasos_arco))
		var p0 := _pt_polar(r_out - 0.15, a0, ALTURA_CALZADA)
		var p1 := _pt_polar(r_out - 0.15, a1, ALTURA_CALZADA)
		_agregar_quad_arriba(st_calzada, p_centro_cuerda, p0, p1, p_centro_cuerda, ESCALA_UV_ASFALTO)

	# 3. Tramo recto desde len_union hasta long_acc (donde nace el RoadPoint)
	var rl0 := l_prev
	var rr0 := r_prev
	var rl1 := p_borde_base + rad * long_acc - right * half_w
	var rr1 := p_borde_base + rad * long_acc + right * half_w
	_agregar_quad_arriba(st_calzada, rl0, rl1, rr1, rr0, ESCALA_UV_ASFALTO)

	var off_fd := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
	_agregar_quad_lateral(st_faldon, rl0 + off_fd, rl1 + off_fd, rl1, rl0, -right)
	_agregar_quad_lateral(st_faldon, rr0 + off_fd, rr1 + off_fd, rr1, rr0, right)
	_agregar_quad_lateral(st_faldon, rl1 + off_fd, rr1 + off_fd, rr1, rl1, rad)

	var u_end: float = u_acum + (long_acc - len_union) * 0.28
	_agregar_segmento_acera_continuo(st_bordillo, rl0, rl1, -right, -right, ancho_bord, alt_bord, u_acum, u_end)
	_agregar_segmento_acera_continuo(st_bordillo, rr0, rr1, right, right, ancho_bord, alt_bord, u_acum, u_end)
	pts_izq.append(rl1)
	pts_der.append(rr1)

	return {
		"hueco": Vector2(ang - ang_half, ang + ang_half),
		"pts_izq": pts_izq,
		"pts_der": pts_der
	}


static func _rellenar_cunas_aceras_cercanas(
		st_concreto: SurfaceTool,
		st_faldon: SurfaceTool,
		cfg: Dictionary,
		curvas_brazos: Array[Dictionary],
		ancho_bord_base: float) -> void:
	var n: int = curvas_brazos.size()
	if n < 2:
		return
	var r_out: float = float(cfg["radio_out"])
	var alt_bord: float = float(cfg["altura_bordillo"])
	var y_top: float = ALTURA_CALZADA + alt_bord + 0.004
	var umbral_arco: float = ancho_bord_base * 2.5

	for i in range(n):
		var cur: Dictionary = curvas_brazos[i]
		var nxt: Dictionary = curvas_brazos[(i + 1) % n]
		var h_cur: Vector2 = cur["hueco"]
		var h_nxt: Vector2 = nxt["hueco"]
		var a_fin: float = wrapf(h_cur.y, 0.0, TAU)
		var a_ini: float = wrapf(h_nxt.x, 0.0, TAU)
		var arco: float = a_ini - a_fin
		while arco < -0.1:
			arco += TAU
		if arco > umbral_arco / maxf(1.0, r_out):
			continue
		# Encontrar los dos bordes enfrentados (el par cuya base en el anillo está más cerca)
		var ci_l: PackedVector3Array = cur["pts_izq"]
		var ci_r: PackedVector3Array = cur["pts_der"]
		var cn_l: PackedVector3Array = nxt["pts_izq"]
		var cn_r: PackedVector3Array = nxt["pts_der"]
		var d_rl := ci_r[0].distance_to(cn_l[0])
		var d_lr := ci_l[0].distance_to(cn_r[0])
		var d_rr := ci_r[0].distance_to(cn_r[0])
		var d_ll := ci_l[0].distance_to(cn_l[0])
		var c_a: PackedVector3Array = ci_r
		var c_b: PackedVector3Array = cn_l
		var d_min: float = d_rl
		if d_lr < d_min:
			d_min = d_lr; c_a = ci_l; c_b = cn_r
		if d_rr < d_min:
			d_min = d_rr; c_a = ci_r; c_b = cn_r
		if d_ll < d_min:
			d_min = d_ll; c_a = ci_l; c_b = cn_l
		if c_a.size() < 2 or c_b.size() < 2:
			continue
		# Tapa de concreto uniendo ambos bordes hasta ~65% del brazo o al menos 5.0m
		var pasos: int = mini(c_a.size(), c_b.size()) - 1
		var max_pasos: int = maxi(1, mini(pasos, pasos - 1))
		for k in range(max_pasos):
			var a0 := c_a[k]; a0.y = y_top
			var a1 := c_a[k + 1]; a1.y = y_top
			var b0 := c_b[k]; b0.y = y_top
			var b1 := c_b[k + 1]; b1.y = y_top
			_agregar_quad_arriba(st_concreto, a0, a1, b1, b0, ESCALA_UV_CONCRETO)
		# Cara vertical de cierre hacia afuera
		var fa := c_a[max_pasos]; fa.y = ALTURA_CALZADA
		var fb := c_b[max_pasos]; fb.y = ALTURA_CALZADA
		var fat := fa; fat.y = y_top
		var fbt := fb; fbt.y = y_top
		var n_out_c := Vector3(fa.x + fb.x, 0.0, fa.z + fb.z).normalized()
		_agregar_quad_lateral(st_concreto, fa, fb, fbt, fat, n_out_c)
		var off_f := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
		_agregar_quad_lateral(st_faldon, fa + off_f, fb + off_f, fb, fa, n_out_c)


static func _agregar_tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.length_squared() < 0.0001:
		return
	st.set_normal(n)
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(uvc)
	st.add_vertex(c)


static func _agregar_segmento_acera_continuo(
		st: SurfaceTool,
		p0: Vector3,
		p1: Vector3,
		dir0: Vector3,
		dir1: Vector3,
		ancho: float,
		alto: float,
		u0: float,
		u1: float) -> void:
	var n0 := dir0.normalized()
	var n1 := dir1.normalized()
	var y_top := Vector3(0.0, alto, 0.0)
	var o0 := p0 + n0 * ancho
	var o1 := p1 + n1 * ancho
	# En acera_concreto_latino_albedo.png las franjas corren a lo largo de V:
	# U = ancho (0.0 borde calzada -> 1.0 borde exterior), V = longitud acumulada (u0..u1)
	var t0 := p0 + y_top
	var t1 := p1 + y_top
	var ot1 := o1 + y_top
	var ot0 := o0 + y_top
	var cross_y := (ot1 - t0).cross(t1 - t0).y
	if cross_y >= 0.0:
		_agregar_tri_uv(st, t0, t1, ot1, Vector2(0.0, u0), Vector2(0.0, u1), Vector2(1.0, u1))
		_agregar_tri_uv(st, t0, ot1, ot0, Vector2(0.0, u0), Vector2(1.0, u1), Vector2(1.0, u0))
	else:
		_agregar_tri_uv(st, t0, ot1, t1, Vector2(0.0, u0), Vector2(1.0, u1), Vector2(0.0, u1))
		_agregar_tri_uv(st, t0, ot0, ot1, Vector2(0.0, u0), Vector2(1.0, u0), Vector2(1.0, u1))
	# Caras verticales (sardinel interior hacia calzada y borde exterior)
	var n_med := (n0 + n1).normalized()
	_agregar_quad_lateral(st, p0, p1, t1, t0, -n_med)
	_agregar_quad_lateral(st, o0, o1, ot1, ot0, n_med)


static func _agregar_segmento_bordillo(st: SurfaceTool, p0: Vector3, p1: Vector3, dir_afuera: Vector3, ancho: float, alto: float) -> void:
	var n_out := dir_afuera.normalized()
	var y_top := Vector3(0.0, alto, 0.0)
	var o0 := p0 + n_out * ancho
	var o1 := p1 + n_out * ancho
	_agregar_quad_arriba(st, p0 + y_top, p1 + y_top, o1 + y_top, o0 + y_top, ESCALA_UV_CONCRETO)
	_agregar_quad_lateral(st, p0, p1, p1 + y_top, p0 + y_top, -n_out)
	_agregar_quad_lateral(st, o0, o1, o1 + y_top, o0 + y_top, n_out)


static func _agregar_bordillos_exteriores(
		st_bordillo: SurfaceTool,
		st_faldon: SurfaceTool,
		cfg: Dictionary,
		huecos: Array[Vector2]) -> void:
	if huecos.is_empty():
		return
	var r_out: float = float(cfg["radio_out"])
	var alt_bord: float = float(cfg["altura_bordillo"])
	var ancho_acera_extra: float = float(cfg.get("ancho_acera", 2.8)) if bool(cfg.get("aceras", false)) else 0.0
	var ancho_bord: float = float(cfg["ancho_bordillo"]) + ancho_acera_extra
	var n: int = huecos.size()
	# Normalizar y ordenar huecos por ángulo de inicio para no invertir ni perder arcos exteriores
	var huecos_ord: Array[Vector2] = []
	for h in huecos:
		var a_ini: float = wrapf(h.x, 0.0, TAU)
		var a_fin: float = a_ini + maxf(0.02, h.y - h.x)
		huecos_ord.append(Vector2(a_ini, a_fin))
	huecos_ord.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i in range(n):
		var fin_actual: float = huecos_ord[i].y
		var ini_sig: float = huecos_ord[(i + 1) % n].x
		while ini_sig <= fin_actual:
			ini_sig += TAU
		var arco: float = ini_sig - fin_actual
		if arco <= 0.05:
			continue
		var pasos: int = clampi(int(ceil(arco * r_out / 1.5)), 8, 40)
		var u_arc: float = 0.0
		for k in range(pasos):
			var a0: float = lerpf(fin_actual, ini_sig, float(k) / float(pasos))
			var a1: float = lerpf(fin_actual, ini_sig, float(k + 1) / float(pasos))
			var n0 := Vector3(cos(a0), 0.0, -sin(a0))
			var n1 := Vector3(cos(a1), 0.0, -sin(a1))
			var n_mid := (n0 + n1).normalized()
			var p0 := _pt_polar(r_out, a0, ALTURA_CALZADA)
			var p1 := _pt_polar(r_out, a1, ALTURA_CALZADA)
			var u_next: float = u_arc + p0.distance_to(p1) * 0.28
			_agregar_segmento_acera_continuo(st_bordillo, p0, p1, n0, n1, ancho_bord, alt_bord, u_arc, u_next)
			var off_f := Vector3(0.0, -PROFUNDIDAD_FALDON, 0.0)
			_agregar_quad_lateral(st_faldon, p0 + n0 * ancho_bord + off_f, p1 + n1 * ancho_bord + off_f, p1 + n1 * ancho_bord, p0 + n0 * ancho_bord, n_mid)
			u_arc = u_next


static func _agregar_isla_divisoria(
		st_bordillo: SurfaceTool,
		st_amarilla: SurfaceTool,
		cfg: Dictionary,
		salida: Dictionary) -> void:
	var ancho: float = float(salida["ancho"])
	var n_ent_i: int = int(salida.get("carriles_entrada", 1))
	var n_sal_i: int = int(salida.get("carriles_salida", 1))
	if n_ent_i <= 0 or n_sal_i <= 0 or ancho < 7.0:
		return
	var ang: float = float(salida["angulo"])
	var dir_ang: float = ang + deg_to_rad(float(salida.get("angulo_entrada", 0.0)))
	var long_acc: float = float(salida["longitud_acceso"])
	var r_out: float = float(cfg["radio_out"])
	var alt_bord: float = float(cfg["altura_bordillo"]) * 0.85

	var rad_pos := Vector3(cos(ang), 0.0, -sin(ang))
	var rad := Vector3(cos(dir_ang), 0.0, -sin(dir_ang))
	var right := Vector3(sin(dir_ang), 0.0, cos(dir_ang))
	var p_borde_b := rad_pos * r_out

	var dist_ini: float = 1.0
	var dist_fin: float = minf(long_acc - 2.8, 6.2)
	if dist_fin - dist_ini < 2.2:
		return

	var base_half: float = clampf(ancho * 0.11, 0.55, 1.15)
	var lat_div: float = -ancho * 0.5 + (ancho * float(n_ent_i) / float(n_ent_i + n_sal_i))
	var centro_div := right * lat_div
	var p_izq := p_borde_b + rad * dist_ini + centro_div - right * base_half + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var p_der := p_borde_b + rad * dist_ini + centro_div + right * base_half + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var p_punta := p_borde_b + rad * dist_fin + centro_div + Vector3(0.0, ALTURA_CALZADA, 0.0)
	var y_top := Vector3(0.0, alt_bord, 0.0)

	# Tapa superior
	_agregar_tri(st_bordillo, p_izq + y_top, p_punta + y_top, p_der + y_top, ESCALA_UV_CONCRETO)
	# Lados
	_agregar_quad_lateral(st_bordillo, p_izq, p_der, p_der + y_top, p_izq + y_top, -rad)
	_agregar_quad_lateral(st_bordillo, p_izq, p_punta, p_punta + y_top, p_izq + y_top, -right)
	_agregar_quad_lateral(st_bordillo, p_der, p_punta, p_punta + y_top, p_der + y_top, right)

	# Nariz amarilla pintada frente a la isleta
	var pn0 := p_borde_b + rad * (dist_fin + 0.15) + centro_div - right * 0.18 + Vector3(0.0, ALTURA_PINTURA, 0.0)
	var pn1 := p_borde_b + rad * (dist_fin + 0.15) + centro_div + right * 0.18 + Vector3(0.0, ALTURA_PINTURA, 0.0)
	var pn2 := p_borde_b + rad * (dist_fin + 0.95) + centro_div + right * 0.18 + Vector3(0.0, ALTURA_PINTURA, 0.0)
	var pn3 := p_borde_b + rad * (dist_fin + 0.95) + centro_div - right * 0.18 + Vector3(0.0, ALTURA_PINTURA, 0.0)
	_agregar_quad_arriba(st_amarilla, pn0, pn3, pn2, pn1, 0.5)


static func _agregar_demarcacion_anillo(st_blanca: SurfaceTool, st_amarilla: SurfaceTool, cfg: Dictionary) -> void:
	var r_in: float = float(cfg["radio_in"])
	var r_out: float = float(cfg["radio_out"])
	var carriles: int = int(cfg["carriles_anillo"])
	var segs: int = int(cfg["segmentos_anillo"])
	var ancho_total: float = r_out - r_in
	var salidas: Array = cfg["salidas"]

	# Línea continua amarilla en borde interior del anillo (si no es mini)
	if str(cfg["estilo_isla"]) != "mini":
		_agregar_anillo(st_amarilla, r_in + 0.18, r_in + 0.34, ALTURA_PINTURA, segs, 0.5)
	else:
		# En mini-rotonda, círculo central blanco pintado bien visible
		_agregar_anillo(st_blanca, maxf(0.4, r_in - 0.16), r_in + 0.24, ALTURA_PINTURA + 0.02, segs, 0.5)

	# Línea blanca discontinua fina de guía cerca del borde exterior
	var num_guia: int = maxi(20, int(round(TAU * r_out / 3.8)))
	for g in range(num_guia):
		var a0: float = (float(g) / float(num_guia)) * TAU
		var a1: float = a0 + (TAU / float(num_guia)) * 0.45
		var p0 := _pt_polar(r_out - 0.32, a0, ALTURA_PINTURA)
		var p1 := _pt_polar(r_out - 0.16, a0, ALTURA_PINTURA)
		var p2 := _pt_polar(r_out - 0.16, a1, ALTURA_PINTURA)
		var p3 := _pt_polar(r_out - 0.32, a1, ALTURA_PINTURA)
		_agregar_quad_arriba(st_blanca, p0, p1, p2, p3, 0.5)

	# Líneas discontinuas blancas separando los carriles del anillo
	if carriles >= 2:
		for c in range(1, carriles):
			var r_sep: float = r_in + ancho_total * (float(c) / float(carriles))
			var num_guiones: int = maxi(16, int(round(TAU * r_sep / 4.8)))
			for g in range(num_guiones):
				var a0: float = (float(g) / float(num_guiones)) * TAU
				var a1: float = a0 + (TAU / float(num_guiones)) * 0.48
				var p0 := _pt_polar(r_sep - 0.08, a0, ALTURA_PINTURA)
				var p1 := _pt_polar(r_sep + 0.08, a0, ALTURA_PINTURA)
				var p2 := _pt_polar(r_sep + 0.08, a1, ALTURA_PINTURA)
				var p3 := _pt_polar(r_sep - 0.08, a1, ALTURA_PINTURA)
				_agregar_quad_arriba(st_blanca, p0, p1, p2, p3, 0.5)

	# Flechas direccionales curvas (sentido antihorario) en cada carril del anillo entre salidas
	if salidas.size() >= 2:
		var n_s: int = salidas.size()
		for i in range(n_s):
			var a_ini: float = float(salidas[i]["angulo"])
			var a_fin: float = float(salidas[(i + 1) % n_s]["angulo"])
			if a_fin <= a_ini:
				a_fin += TAU
			var a_mid: float = (a_ini + a_fin) * 0.5
			var pos_ang := a_mid
			var dir_ccw := Vector3(-sin(pos_ang), 0.0, -cos(pos_ang))
			for c in range(carriles):
				var r_c: float = r_in + ancho_total * ((float(c) + 0.5) / float(carriles))
				var pos_f := _pt_polar(r_c, pos_ang, ALTURA_PINTURA + 0.004)
				var largo_f: float = clampf(r_c * 0.14, 2.2, 3.8)
				_agregar_flecha_recta(st_blanca, pos_f, dir_ccw, largo_f, 1.35)


static func _agregar_flecha_recta(st: SurfaceTool, centro: Vector3, dir_fwd: Vector3, largo: float, ancho_punta: float) -> void:
	var fwd := Vector3(dir_fwd.x, 0.0, dir_fwd.z).normalized()
	if fwd.length_squared() < 0.001:
		return
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var half_l := largo * 0.5
	var tail_l := largo * 0.58
	var half_shaft := ancho_punta * 0.16
	var half_head := ancho_punta * 0.5

	# Cuerpo rectangular
	var b0 := centro - fwd * half_l - right * half_shaft
	var b1 := centro - fwd * half_l + right * half_shaft
	var b2 := centro + fwd * (tail_l - half_l) + right * half_shaft
	var b3 := centro + fwd * (tail_l - half_l) - right * half_shaft
	_agregar_quad_arriba(st, b0, b1, b2, b3, 0.5)

	# Punta triangular
	var t_base := centro + fwd * (tail_l - half_l)
	var t0 := t_base - right * half_head
	var t1 := t_base + right * half_head
	var t_tip := centro + fwd * half_l
	var n := (t_tip - t0).cross(t1 - t0)
	if n.y >= 0.0:
		_agregar_tri(st, t0, t1, t_tip, 0.5)
	else:
		_agregar_tri(st, t0, t_tip, t1, 0.5)


static func _agregar_demarcacion_brazo(st_blanca: SurfaceTool, st_amarilla: SurfaceTool, cfg: Dictionary, salida: Dictionary) -> void:
	var ang: float = float(salida["angulo"])
	var dir_ang: float = ang + deg_to_rad(float(salida.get("angulo_entrada", 0.0)))
	var ancho: float = float(salida["ancho"])
	var half_w: float = ancho * 0.5
	var long_acc: float = float(salida["longitud_acceso"])
	var r_out: float = float(cfg["radio_out"])
	var n_ent: int = int(salida.get("carriles_entrada", 1))
	var n_sal: int = int(salida.get("carriles_salida", 1))
	var n_tot: int = maxi(1, n_ent + n_sal)
	var w_lane: float = ancho / float(n_tot)
	# Coordenada lateral del separador entre entrada (-right) y salida (+right)
	var lat_div: float = -half_w + float(n_ent) * w_lane
	var rad_pos := Vector3(cos(ang), 0.0, -sin(ang))
	var rad := Vector3(cos(dir_ang), 0.0, -sin(dir_ang))
	var right := Vector3(sin(dir_ang), 0.0, cos(dir_ang))
	var p_b := rad_pos * r_out

	# Línea central amarilla continua (solo cuando hay entrada y salida)
	if n_ent > 0 and n_sal > 0:
		var d_inicio: float = (6.6 if bool(cfg["islas_divisorias"]) else 2.4)
		var d_fin: float = long_acc - 0.1
		if d_fin > d_inicio + 0.5:
			var a0 := p_b + rad * d_inicio + right * (lat_div - 0.09) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var a1 := p_b + rad * d_inicio + right * (lat_div + 0.09) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var a2 := p_b + rad * d_fin + right * (lat_div + 0.09) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var a3 := p_b + rad * d_fin + right * (lat_div - 0.09) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			_agregar_quad_arriba(st_amarilla, a0, a3, a2, a1, 0.5)

	# Líneas discontinuas blancas entre carriles del mismo sentido
	for c_i in range(1, n_tot):
		if c_i == n_ent:
			continue
		var lat_c: float = -half_w + float(c_i) * w_lane
		var d_ini_l: float = 1.8
		var d_fin_l: float = long_acc - 0.3
		var d_cur: float = d_ini_l
		while d_cur + 1.2 < d_fin_l:
			var d_sig: float = minf(d_cur + 1.8, d_fin_l)
			var l0 := p_b + rad * d_cur + right * (lat_c - 0.07) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var l1 := p_b + rad * d_cur + right * (lat_c + 0.07) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var l2 := p_b + rad * d_sig + right * (lat_c + 0.07) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var l3 := p_b + rad * d_sig + right * (lat_c - 0.07) + Vector3(0.0, ALTURA_PINTURA, 0.0)
			_agregar_quad_arriba(st_blanca, l0, l3, l2, l1, 0.5)
			d_cur += 3.2

	# Dientes de tiburón (Ceda el Paso): a lo ancho exacto de los carriles de entrada
	if n_ent > 0:
		var d_ceda: float = 1.25
		var lim_izq: float = -half_w + 0.25
		var lim_der: float = lat_div - 0.20 if n_sal > 0 else half_w - 0.25
		var ancho_ceda: float = maxf(0.8, lim_der - lim_izq)
		var n_dientes: int = maxi(3, int(round(ancho_ceda / 0.85)))
		for i in range(n_dientes):
			var t0: float = lerpf(lim_izq, lim_der, float(i) / float(n_dientes))
			var t1: float = lerpf(lim_izq, lim_der, (float(i) + 0.68) / float(n_dientes))
			var tm: float = (t0 + t1) * 0.5
			var p_base0 := p_b + rad * (d_ceda + 0.55) + right * t0 + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var p_base1 := p_b + rad * (d_ceda + 0.55) + right * t1 + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var p_punta := p_b + rad * d_ceda + right * tm + Vector3(0.0, ALTURA_PINTURA, 0.0)
			var n_d := (p_punta - p_base0).cross(p_base1 - p_base0)
			if n_d.y >= 0.0:
				_agregar_tri(st_blanca, p_base0, p_base1, p_punta, 0.5)
			else:
				_agregar_tri(st_blanca, p_base0, p_punta, p_base1, 0.5)

	# Flechas direccionales en CADA carril del brazo (entrada -rad, salida +rad)
	if long_acc >= 7.5:
		var d_flecha: float = clampf(long_acc - 2.3, 4.4, 9.2)
		for c_i in range(n_tot):
			var lat_f: float = -half_w + (float(c_i) + 0.5) * w_lane
			var p_f := p_b + rad * d_flecha + right * lat_f + Vector3(0.0, ALTURA_PINTURA + 0.004, 0.0)
			var dir_f: Vector3 = -rad if c_i < n_ent else rad
			_agregar_flecha_recta(st_blanca, p_f, dir_f, 2.5, 1.15)

	# Paso peatonal (cebra) mejorado: franjas nítidas + línea de parada previa
	if bool(cfg["pasos_peatonales"]) and long_acc >= 7.0:
		var y_ceb: float = ALTURA_PINTURA + 0.006
		var d_cebra: float = minf(long_acc - 3.9, 4.2)
		var largo_franja: float = 2.8
		var paso_franja: float = 0.96
		var num_franjas: int = maxi(4, int(floor((ancho - 0.6) / paso_franja)))
		var ancho_total_c: float = float(num_franjas) * paso_franja
		var lat_inicio: float = -ancho_total_c * 0.5
		var div_half: float = clampf(ancho * 0.11, 0.55, 1.15) + 0.18
		for i in range(num_franjas):
			var lat0: float = lat_inicio + float(i) * paso_franja + 0.16
			var lat1: float = lat0 + 0.58
			var lat_m: float = (lat0 + lat1) * 0.5
			if bool(cfg["islas_divisorias"]) and n_ent > 0 and n_sal > 0 and ancho >= 7.0 and absf(lat_m - lat_div) < div_half:
				continue
			var f0 := p_b + rad * d_cebra + right * lat0 + Vector3(0.0, y_ceb, 0.0)
			var f1 := p_b + rad * d_cebra + right * lat1 + Vector3(0.0, y_ceb, 0.0)
			var f2 := p_b + rad * (d_cebra + largo_franja) + right * lat1 + Vector3(0.0, y_ceb, 0.0)
			var f3 := p_b + rad * (d_cebra + largo_franja) + right * lat0 + Vector3(0.0, y_ceb, 0.0)
			_agregar_quad_arriba(st_blanca, f0, f3, f2, f1, 0.5)
		# Línea blanca de parada antes de la cebra en los carriles de entrada
		if n_ent > 0 and d_cebra + largo_franja + 0.9 < long_acc:
			var d_stop: float = d_cebra + largo_franja + 0.55
			var s_l: float = -half_w + 0.25
			var s_r: float = lat_div - 0.22 if n_sal > 0 else half_w - 0.25
			if s_r > s_l + 0.5:
				var q0 := p_b + rad * d_stop + right * s_l + Vector3(0.0, y_ceb, 0.0)
				var q1 := p_b + rad * d_stop + right * s_r + Vector3(0.0, y_ceb, 0.0)
				var q2 := p_b + rad * (d_stop + 0.34) + right * s_r + Vector3(0.0, y_ceb, 0.0)
				var q3 := p_b + rad * (d_stop + 0.34) + right * s_l + Vector3(0.0, y_ceb, 0.0)
				_agregar_quad_arriba(st_blanca, q0, q3, q2, q1, 0.5)


static func _finalizar_st(st: SurfaceTool, mat: Material, padre: Node3D, nombre: String, sombras: bool) -> ArrayMesh:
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


# ──────────────────────────────────────────────────────────────────────────────
# MATERIALES PBR CACHEADOS
# ──────────────────────────────────────────────────────────────────────────────

static func _cargar_tex(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	return null


static func _obtener_material_calzada(superficie: int) -> StandardMaterial3D:
	var key := "calzada_%d" % superficie
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.88
	mat.metallic = 0.0
	match superficie:
		3: # Adoquín
			mat.albedo_texture = _cargar_tex(RUTA_ADOQUIN_ALB)
			var nrm := _cargar_tex(RUTA_ADOQUIN_NRM)
			if nrm:
				mat.normal_enabled = true
				mat.normal_texture = nrm
			var rgh := _cargar_tex(RUTA_ADOQUIN_RGH)
			if rgh:
				mat.roughness_texture = rgh
		4: # Recebo
			mat.albedo_texture = _cargar_tex(RUTA_RECEBO_ALB)
			var nrm_rc := _cargar_tex(RUTA_RECEBO_NRM)
			if nrm_rc:
				mat.normal_enabled = true
				mat.normal_texture = nrm_rc
			mat.roughness = 0.94
		6: # Arena
			mat.albedo_texture = _cargar_tex(RUTA_ARENA_ALB)
			var nrm_ar := _cargar_tex(RUTA_ARENA_NRM)
			if nrm_ar:
				mat.normal_enabled = true
				mat.normal_texture = nrm_ar
			mat.roughness = 0.96
		7: # Cemento
			mat.albedo_texture = _cargar_tex(RUTA_CEMENTO_ALB)
			var nrm_c := _cargar_tex(RUTA_CEMENTO_NRM)
			if nrm_c:
				mat.normal_enabled = true
				mat.normal_texture = nrm_c
			mat.albedo_color = Color(0.84, 0.84, 0.82)
		8: # Tierra
			mat.albedo_texture = _cargar_tex(RUTA_TIERRA_ALB)
			var nrm_ti := _cargar_tex(RUTA_TIERRA_NRM)
			if nrm_ti:
				mat.normal_enabled = true
				mat.normal_texture = nrm_ti
			mat.roughness = 0.97
		_: # Asfalto idéntico a Carretera_PBR_Realista.tres
			mat.albedo_texture = _cargar_tex(RUTA_ASFALTO_ALB)
			var nrm_a := _cargar_tex(RUTA_ASFALTO_NRM)
			if nrm_a:
				mat.normal_enabled = true
				mat.normal_texture = nrm_a
				mat.normal_scale = 1.6
			var rgh_a := _cargar_tex(RUTA_ASFALTO_RGH)
			if rgh_a:
				mat.roughness_texture = rgh_a
			mat.albedo_color = Color(0.82, 0.84, 0.88)
			mat.roughness = 0.86
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_bordillo() -> StandardMaterial3D:
	var key := "bordillo_concreto_limpio"
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _cargar_tex(RUTA_CEMENTO_ALB)
	var nrm := _cargar_tex(RUTA_CEMENTO_NRM)
	if nrm:
		mat.normal_enabled = true
		mat.normal_texture = nrm
	mat.albedo_color = Color(0.76, 0.76, 0.74)
	mat.roughness = 0.86
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_acera() -> StandardMaterial3D:
	var key := "acera_latina_uv"
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _cargar_tex(RUTA_BORDILLO_ALB)
	var nrm := _cargar_tex(RUTA_BORDILLO_NRM)
	if nrm:
		mat.normal_enabled = true
		mat.normal_texture = nrm
	mat.albedo_color = Color(0.84, 0.84, 0.82)
	mat.roughness = 0.88
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_delantal() -> StandardMaterial3D:
	var key := "delantal"
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _cargar_tex(RUTA_ISLA_ADOQUIN_ALB)
	var nrm := _cargar_tex(RUTA_ISLA_ADOQUIN_NRM)
	if nrm:
		mat.normal_enabled = true
		mat.normal_texture = nrm
	mat.albedo_color = Color(0.78, 0.72, 0.66)
	mat.roughness = 0.90
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_isla(estilo: String) -> StandardMaterial3D:
	var key := "isla_%s" % estilo
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.92
	match estilo:
		"concreto":
			mat.albedo_texture = _cargar_tex(RUTA_CEMENTO_ALB)
			var nrm_c := _cargar_tex(RUTA_CEMENTO_NRM)
			if nrm_c:
				mat.normal_enabled = true
				mat.normal_texture = nrm_c
			mat.albedo_color = Color(0.78, 0.78, 0.76)
		"adoquin":
			mat.albedo_texture = _cargar_tex(RUTA_ISLA_ADOQUIN_ALB)
			var nrm_a := _cargar_tex(RUTA_ISLA_ADOQUIN_NRM)
			if nrm_a:
				mat.normal_enabled = true
				mat.normal_texture = nrm_a
			mat.albedo_color = Color(0.90, 0.84, 0.78)
		_: # cesped
			mat.albedo_texture = _cargar_tex(RUTA_CESPED_ALB)
			var nrm_g := _cargar_tex(RUTA_CESPED_NRM)
			if nrm_g:
				mat.normal_enabled = true
				mat.normal_texture = nrm_g
			mat.albedo_color = Color(0.72, 0.88, 0.62)
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_faldon() -> StandardMaterial3D:
	var key := "faldon"
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.20, 0.22)
	mat.roughness = 0.94
	_cache_materiales[key] = mat
	return mat


static func _obtener_material_pintura(color: Color) -> StandardMaterial3D:
	var key := "pintura_%s" % color.to_html(true)
	if _cache_materiales.has(key):
		return _cache_materiales[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.68
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache_materiales[key] = mat
	return mat
