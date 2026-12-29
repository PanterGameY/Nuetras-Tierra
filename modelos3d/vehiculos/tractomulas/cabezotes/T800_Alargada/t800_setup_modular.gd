@tool
extends Node3D

## t800_setup_modular.gd
## Conecta automáticamente la jerarquía modular de T800_Alargada.glb (Cabina_Exterior,
## Interior_Cabina, Cristales_y_Espejos, Chasis_y_Suspension, Ruedas) con todos los
## materiales texturizados de Godot (tanto en editor como en tiempo de ejecución),
## doble cara en suelo interior y asientos, espejos retrovisores funcionales y quinta rueda.

const MAT_CARROCERIA := "res://materiales/Vehiculos/Carroceria.tres"
const MAT_CROMO := "res://modelos3d/vehiculos/materiales/cromo.tres"
const MAT_CROMO_ALT := "res://materiales/Vehiculos/cromo.tres"
const MAT_CROMADO := "res://shaders/cromado_realista.tres"
const MAT_NEGRO := "res://materiales/negro.tres"
const MAT_PLASTICO_NEGRO := "res://modelos3d/vehiculos/materiales/basicos/plastico_negro.tres"
const MAT_CRISTAL := "res://modelos3d/vehiculos/materiales/cristal.tres"
const MAT_RADIADOR := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/radiador_t800.tres"
const SHADER_PBR_HORNEADO := "res://shaders/vehiculos/vehiculo_pbr_horneado.gdshader"
const TEX_RAYTRACE_BAKE := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/T800_raytrace_bake.png"

const TEX_DIR := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/"
const TEX_DETALI := TEX_DIR + "detali.png"
const TEX_DETAILS := TEX_DIR + "details.png"
const TEX_NEGRO := TEX_DIR + "negro.png"
const TEX_PLASTIC3 := TEX_DIR + "plastic3 (2).png"
const TEX_PLAST_WOOD := TEX_DIR + "plast_wood.png"
const TEX_LEATHER_DARK := TEX_DIR + "leather_dark.png"
const TEX_WOOD := TEX_DIR + "woodtexture.png"
const TEX_WOOD_KNOB := TEX_DIR + "wood.png"
const TEX_INTERIOR_BARKAI := TEX_DIR + "interiorbarkai.png"
const TEX_PALANCA := TEX_DIR + "tex de palanca.png"
const TEX_GREY := TEX_DIR + "grey.png"
const TEX_FARO := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_Alargada_Faro.jpg"
const TEX_ECON4 := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800/T800 Econom_0_4.png"

var _coche: RigidBody3D = null
var _motor: Node = null
var _cam_interna: Camera3D = null
var _espejos_viewports: Array[SubViewport] = []
var _espejos_camaras: Array[Camera3D] = []
var _espejos_activos: bool = false
var _palanca_pivot: Node3D = null
var _palanca_rot_base: Vector3 = Vector3.ZERO
var _palanca_tilt_actual: Vector2 = Vector2.ZERO
var _sombra_suelo: MeshInstance3D = null
var _timer_sombras: float = 0.0
var _ultimo_estado_sombras: int = -1
var _mat_flanco_custom: ShaderMaterial = null
var _neumaticos_optimizados: bool = false
var _texto_llanta_actual: String = "NUESTRA TIERRA"
var _texto_llanta_sec: String = "11R22.5 HD"
var _color_texto_llanta: Color = Color(0.175, 0.185, 0.200, 1.0)
var _color_caucho_llanta: Color = Color(0.110, 0.118, 0.130, 1.0)
var _mostrar_texto_llanta: bool = true


func _ready() -> void:
	_coche = _buscar_vehiculo_raiz()
	if is_instance_valid(_coche):
		_alinear_plumillas_al_parabrisas()
	if is_instance_valid(_coche) and not Engine.is_editor_hint():
		_cam_interna = _coche.find_child("Cam_Interna", true, false) as Camera3D
		_motor = _coche.get_node_or_null("Motor")
		_palanca_pivot = _coche.find_child("Palanca_Pivot", true, false) as Node3D
		if _palanca_pivot:
			_palanca_rot_base = _palanca_pivot.rotation
	if not Engine.is_editor_hint():
		_aplicar_material_radiador()
		call_deferred("_optimizar_neumaticos_t800")
		call_deferred("_activar_raytrace_en_vehiculo")
		call_deferred("_conectar_ruedas_a_fisicas")
		call_deferred("_reconectar_enganche")


func _alinear_plumillas_al_parabrisas() -> void:
	if not is_instance_valid(_coche):
		return
	var p_der := _coche.find_child("Limpiaparabrisas_Der", true, false) as Node3D
	if p_der:
		p_der.position = Vector3(0.18, 2.2057, -3.460)
		p_der.basis = Basis.from_euler(Vector3(deg_to_rad(18.8), deg_to_rad(-5.2), deg_to_rad(2.2)), EULER_ORDER_YXZ)
	var p_izq := _coche.find_child("Limpiaparabrisas_Izq", true, false) as Node3D
	if p_izq:
		p_izq.position = Vector3(-0.18, 2.2057, -3.460)
		p_izq.basis = Basis.from_euler(Vector3(deg_to_rad(18.8), deg_to_rad(5.2), deg_to_rad(-2.2)), EULER_ORDER_YXZ)
	if not Engine.is_editor_hint() and _coche.has_method("recalibrar_plumillas_base"):
		_coche.call("recalibrar_plumillas_base")


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_coche):
		return
	_timer_sombras += delta
	if _timer_sombras >= 0.5:
		_timer_sombras = 0.0
		_actualizar_visibilidad_sombra_suelo()
	var activo_actual := bool(_coche.get("activo")) if "activo" in _coche else false
	_actualizar_estado_espejos(activo_actual)
	_actualizar_animacion_palanca(delta, activo_actual)


func _optimizar_neumaticos_t800() -> void:
	if _neumaticos_optimizados or not is_instance_valid(_coche):
		return
	_neumaticos_optimizados = true
	var mapa_sup_goma := {
		"Rueda_DD": 0,
		"Rueda_DI": 0,
		"Rueda_TD1": 0,
		"Rueda_TD2": 1,
		"Rueda_TI1": 0,
		"Rueda_TI2": 0,
	}
	var mat_goma := StandardMaterial3D.new()
	mat_goma.resource_name = "T800_Neumatico_PBR_Opt"
	mat_goma.albedo_color = Color(0.68, 0.70, 0.72, 1.0)
	var p_alb := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_albedo.png"
	var p_nrm := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_normal.png"
	var p_rgh := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_roughness.png"
	if ResourceLoader.exists(p_alb):
		mat_goma.albedo_texture = load(p_alb) as Texture2D
	if ResourceLoader.exists(p_nrm):
		mat_goma.normal_enabled = true
		mat_goma.normal_scale = 1.75
		mat_goma.normal_texture = load(p_nrm) as Texture2D
	if ResourceLoader.exists(p_rgh):
		mat_goma.roughness_texture = load(p_rgh) as Texture2D
	mat_goma.roughness = 0.90
	mat_goma.metallic = 0.0
	mat_goma.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_goma.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Material shader personalizable para flancos: permite cambiar texto y color en tiempo de juego (0 ms)
	var mat_flanco: Material = null
	var p_shader_fl := "res://shaders/vehiculos/neumatico_flanco_custom.gdshader"
	var pf_mask := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_mascara.png"
	var pf_nrm := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_normal.png"
	var pf_rgh := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_roughness.png"
	if ResourceLoader.exists(p_shader_fl) and ResourceLoader.exists(pf_mask):
		var sm_fl := ShaderMaterial.new()
		sm_fl.resource_name = "T800_Flanco_Custom"
		sm_fl.shader = load(p_shader_fl) as Shader
		sm_fl.set_shader_parameter("tex_mascara", load(pf_mask) as Texture2D)
		if ResourceLoader.exists(pf_nrm):
			sm_fl.set_shader_parameter("tex_normal", load(pf_nrm) as Texture2D)
		if ResourceLoader.exists(pf_rgh):
			sm_fl.set_shader_parameter("tex_roughness", load(pf_rgh) as Texture2D)
		sm_fl.set_shader_parameter("color_caucho", _color_caucho_llanta)
		sm_fl.set_shader_parameter("color_texto", _color_texto_llanta)
		sm_fl.set_shader_parameter("color_detalle", Color(0.155, 0.165, 0.180, 1.0))
		sm_fl.set_shader_parameter("fuerza_relieve", 2.0)
		_mat_flanco_custom = sm_fl
		mat_flanco = sm_fl
	else:
		var std_fl := StandardMaterial3D.new()
		std_fl.resource_name = "T800_Flanco_Caucho"
		std_fl.albedo_color = _color_caucho_llanta
		std_fl.roughness = 0.86
		std_fl.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_flanco = std_fl

	var ruedas_root := _coche.find_child("Ruedas", true, false)
	var buscar_en: Node = ruedas_root if ruedas_root != null else _coche
	for nombre in mapa_sup_goma.keys():
		var mi := buscar_en.find_child(str(nombre), true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var sup_goma: int = int(mapa_sup_goma[nombre])
		if sup_goma >= mi.mesh.get_surface_count():
			continue
		var nuevo_mesh := _reconstruir_rueda_neumatico_limpio(mi, sup_goma, mat_goma, mat_flanco)
		if nuevo_mesh != null:
			mi.mesh = nuevo_mesh
			mi.set_surface_override_material(sup_goma, mat_goma)


func _reconstruir_rueda_neumatico_limpio(mi: MeshInstance3D, sup_goma: int, mat_goma: Material, mat_flanco: Material) -> ArrayMesh:
	var orig := mi.mesh
	var arr_goma := orig.surface_get_arrays(sup_goma)
	var verts_g: PackedVector3Array = arr_goma[Mesh.ARRAY_VERTEX]
	if verts_g.is_empty():
		return null

	var vmin := verts_g[0]
	var vmax := verts_g[0]
	for v: Vector3 in verts_g:
		vmin.x = minf(vmin.x, v.x); vmin.y = minf(vmin.y, v.y); vmin.z = minf(vmin.z, v.z)
		vmax.x = maxf(vmax.x, v.x); vmax.y = maxf(vmax.y, v.y); vmax.z = maxf(vmax.z, v.z)

	var centro := (vmin + vmax) * 0.5
	var ancho := maxf(vmax.x - vmin.x, 0.24)
	var radio_ext := maxf(vmax.y - vmin.y, vmax.z - vmin.z) * 0.5
	var radio_int := radio_ext * 0.56
	var hw := ancho * 0.5

	# Perfil limpio de 12 puntos: [x_norm, radio_norm, u_tex]
	# Segmentos 4..6 = banda de rodadura (con textura PBR Nano Banana)
	# Segmentos 0..3 y 7..10 = flancos lisos de caucho mate (sin estiramiento)
	var perfil := [
		[-0.86, 0.00, 0.0],
		[-0.96, 0.24, 0.0],
		[-1.00, 0.56, 0.0],
		[-0.94, 0.84, 0.0],
		[-0.80, 0.97, 0.0],
		[-0.56, 1.00, 0.15],
		[ 0.56, 1.00, 0.85],
		[ 0.80, 0.97, 1.0],
		[ 0.94, 0.84, 1.0],
		[ 1.00, 0.56, 1.0],
		[ 0.96, 0.24, 1.0],
		[ 0.86, 0.00, 1.0],
	]

	const SEG_RADIAL := 32
	const V_REPEAT := 4.0

	var st_banda := SurfaceTool.new()
	st_banda.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_banda.set_smooth_group(0)

	var st_flanco := SurfaceTool.new()
	st_flanco.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_flanco.set_smooth_group(0)

	var n_prof := perfil.size()
	for i in range(SEG_RADIAL):
		var a0 := float(i) / float(SEG_RADIAL) * TAU
		var a1 := float(i + 1) / float(SEG_RADIAL) * TAU
		var v0 := float(i) / float(SEG_RADIAL) * V_REPEAT
		var v1 := float(i + 1) / float(SEG_RADIAL) * V_REPEAT

		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)

		for j in range(n_prof - 1):
			var es_banda := (j >= 4 and j <= 6)
			var st := st_banda if es_banda else st_flanco
			var pf0: Array = perfil[j]
			var pf1: Array = perfil[j + 1]

			var x0 := centro.x + float(pf0[0]) * hw
			var r0 := lerpf(radio_int, radio_ext, float(pf0[1]))
			var u0 := float(pf0[2])

			var x1 := centro.x + float(pf1[0]) * hw
			var r1 := lerpf(radio_int, radio_ext, float(pf1[1]))
			var u1 := float(pf1[2])

			var p00 := Vector3(x0, centro.y + c0 * r0, centro.z + s0 * r0)
			var p10 := Vector3(x0, centro.y + c1 * r0, centro.z + s1 * r0)
			var p11 := Vector3(x1, centro.y + c1 * r1, centro.z + s1 * r1)
			var p01 := Vector3(x1, centro.y + c0 * r1, centro.z + s0 * r1)

			if es_banda:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(p10)

				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(p01)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			else:
				# UV radial circular con signo por lado para que "NUESTRA TIERRA" se lea derecho desde afuera
				var ru0 := lerpf(0.28, 0.48, float(pf0[1]))
				var ru1 := lerpf(0.28, 0.48, float(pf1[1]))
				var signo_u := -1.0 if float(pf0[0]) > 0.0 else 1.0
				var uv00 := Vector2(0.5 + signo_u * s0 * ru0, 0.5 - c0 * ru0)
				var uv10 := Vector2(0.5 + signo_u * s1 * ru0, 0.5 - c1 * ru0)
				var uv11 := Vector2(0.5 + signo_u * s1 * ru1, 0.5 - c1 * ru1)
				var uv01 := Vector2(0.5 + signo_u * s0 * ru1, 0.5 - c0 * ru1)
				st.set_uv(uv00); st.add_vertex(p00)
				st.set_uv(uv11); st.add_vertex(p11)
				st.set_uv(uv10); st.add_vertex(p10)

				st.set_uv(uv00); st.add_vertex(p00)
				st.set_uv(uv01); st.add_vertex(p01)
				st.set_uv(uv11); st.add_vertex(p11)

	st_banda.generate_normals()
	st_banda.generate_tangents()
	st_flanco.generate_normals()
	st_flanco.generate_tangents()
	var arr_banda := st_banda.commit_to_arrays()
	var arr_flanco := st_flanco.commit_to_arrays()

	var final_mesh := ArrayMesh.new()
	for s in range(orig.get_surface_count()):
		if s == sup_goma:
			final_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_banda)
			final_mesh.surface_set_material(s, mat_goma)
		else:
			var arr_s := orig.surface_get_arrays(s)
			var mat_s := mi.get_surface_override_material(s)
			if mat_s == null:
				mat_s = orig.surface_get_material(s)
			final_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_s)
			if mat_s != null:
				final_mesh.surface_set_material(s, mat_s)
	# Agregar superficie de flancos lisos al final
	var idx_flanco := final_mesh.get_surface_count()
	final_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_flanco)
	final_mesh.surface_set_material(idx_flanco, mat_flanco)
	return final_mesh


# ── API PÚBLICA DE PERSONALIZACIÓN DE FLANCOS DE NEUMÁTICO ──────────────

func set_color_texto_llanta(color: Color) -> void:
	_color_texto_llanta = color
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("color_texto", color)


func set_color_detalle_llanta(color: Color) -> void:
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("color_detalle", color)


func set_color_caucho_llanta(color: Color) -> void:
	_color_caucho_llanta = color
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("color_caucho", color)


func set_polvo_llanta(cantidad: float) -> void:
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("polvo_suelo", clampf(cantidad, 0.0, 1.0))


func set_texto_visible_llanta(visible: bool) -> void:
	_mostrar_texto_llanta = visible
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("mostrar_texto", 1.0 if visible else 0.0)


func obtener_config_llanta() -> Dictionary:
	return {
		"texto": _texto_llanta_actual,
		"texto_secundario": _texto_llanta_sec,
		"color_texto": _color_texto_llanta,
		"color_caucho": _color_caucho_llanta,
		"mostrar_texto": _mostrar_texto_llanta,
	}


func set_texto_llanta(texto: String, texto_secundario: String = "11R22.5 HD") -> void:
	var txt_limpio := texto.strip_edges().to_upper()
	if txt_limpio.is_empty():
		set_texto_visible_llanta(false)
		return
	set_texto_visible_llanta(true)
	if txt_limpio.length() > 18:
		txt_limpio = txt_limpio.substr(0, 18)
	_texto_llanta_actual = txt_limpio
	_texto_llanta_sec = texto_secundario.strip_edges().to_upper()
	if not is_instance_valid(_mat_flanco_custom):
		return
	call_deferred("_generar_mascara_flanco_dinamica", _texto_llanta_actual, _texto_llanta_sec)


func _generar_mascara_flanco_dinamica(txt_main: String, txt_sec: String) -> void:
	const SZ := 512
	var vp := SubViewport.new()
	vp.size = Vector2i(SZ, SZ)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)

	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.45, 1.0) # B = base anillos/grano
	bg.size = Vector2(SZ, SZ)
	vp.add_child(bg)

	var fuente: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
	_agregar_arco_texto_flanco(vp, txt_main, SZ * 0.5, 200.0, -90.0, 28, 7.8, fuente, Color(1.0, 0.0, 0.45), false)
	_agregar_arco_texto_flanco(vp, txt_main, SZ * 0.5, 200.0,  90.0, 28, 7.8, fuente, Color(1.0, 0.0, 0.45), true)
	if not txt_sec.is_empty():
		_agregar_arco_texto_flanco(vp, txt_sec, SZ * 0.5, 200.0,   0.0, 15, 4.6, fuente, Color(0.0, 1.0, 0.45), false)
		_agregar_arco_texto_flanco(vp, txt_sec, SZ * 0.5, 200.0, 180.0, 15, 4.6, fuente, Color(0.0, 1.0, 0.45), false)

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	var tex_mask := ImageTexture.create_from_image(img)
	if is_instance_valid(_mat_flanco_custom):
		_mat_flanco_custom.set_shader_parameter("tex_mascara", tex_mask)
		# Generar normal map rápido desde la nueva máscara para que el relieve siga al nuevo texto
		var img_h := img.duplicate() as Image
		img_h.clear_mipmaps()
		var nrm_data := PackedByteArray()
		nrm_data.resize(SZ * SZ * 3)
		var strength := 5.0
		for y in range(SZ):
			var ym := (y - 1 + SZ) % SZ
			var yp := (y + 1) % SZ
			for x in range(SZ):
				var xm := (x - 1 + SZ) % SZ
				var xp := (x + 1) % SZ
				var c_l := img_h.get_pixel(xm, y)
				var c_r := img_h.get_pixel(xp, y)
				var c_u := img_h.get_pixel(x, ym)
				var c_d := img_h.get_pixel(x, yp)
				var h_l := maxf(c_l.r, c_l.g * 0.8)
				var h_r := maxf(c_r.r, c_r.g * 0.8)
				var h_u := maxf(c_u.r, c_u.g * 0.8)
				var h_d := maxf(c_d.r, c_d.g * 0.8)
				var dx := (h_r - h_l) * 0.5 * strength
				var dy := (h_d - h_u) * 0.5 * strength
				var nvec := Vector3(-dx, dy, 1.0).normalized()
				var idx := (y * SZ + x) * 3
				nrm_data[idx] = int(clampf(nvec.x * 0.5 + 0.5, 0.0, 1.0) * 255.0)
				nrm_data[idx + 1] = int(clampf(nvec.y * 0.5 + 0.5, 0.0, 1.0) * 255.0)
				nrm_data[idx + 2] = int(clampf(nvec.z * 0.5 + 0.5, 0.0, 1.0) * 255.0)
		var img_nrm := Image.create_from_data(SZ, SZ, false, Image.FORMAT_RGB8, nrm_data)
		img_nrm.generate_mipmaps()
		_mat_flanco_custom.set_shader_parameter("tex_normal", ImageTexture.create_from_image(img_nrm))


func _agregar_arco_texto_flanco(padre: Node, texto: String, centro: float, radio: float, ang_centro_deg: float, tam: int, esp_deg: float, fuente: Font, color: Color, flip: bool) -> void:
	var seq := texto.reverse() if flip else texto
	var n := seq.length()
	if n == 0:
		return
	var start_deg := ang_centro_deg - float(n - 1) * esp_deg * 0.5
	for i in range(n):
		var ch := seq[i]
		if ch == " ":
			continue
		var ang_deg := start_deg + float(i) * esp_deg
		var ang_rad := deg_to_rad(ang_deg)
		var lbl := Label.new()
		lbl.text = ch
		lbl.add_theme_font_size_override("font_size", tam)
		lbl.add_theme_color_override("font_color", color)
		if fuente != null:
			lbl.add_theme_font_override("font", fuente)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size = Vector2(40, 40)
		lbl.pivot_offset = Vector2(20, 20)
		lbl.position = Vector2(centro + cos(ang_rad) * radio - 20.0, centro + sin(ang_rad) * radio - 20.0)
		lbl.rotation_degrees = ang_deg + (90.0 if not flip else -90.0)
		padre.add_child(lbl)


func _actualizar_visibilidad_sombra_suelo() -> void:
	if not is_instance_valid(_sombra_suelo) and is_instance_valid(_coche):
		_sombra_suelo = _coche.find_child("SombraContactoSuelo", true, false) as MeshInstance3D
	if not is_instance_valid(_sombra_suelo):
		return
	# Si AutoIluminacionVehiculo creó un fallback universal, ocultar la heredada;
	# si AutoIluminacionVehiculo usa directamente SombraContactoSuelo (horneada 360°), respetarla.
	if is_instance_valid(_coche) and _coche.get_node_or_null("SombraContactoUniversal") != null:
		_sombra_suelo.visible = false
		return
	var sm := get_node_or_null("/root/SettingsManager")
	var nivel := int(sm.get("current_sombras")) if sm else 1
	if nivel != _ultimo_estado_sombras:
		_ultimo_estado_sombras = nivel
		_sombra_suelo.visible = (nivel == 1)


func _aplicar_material_radiador() -> void:
	if not is_instance_valid(_coche) or not ResourceLoader.exists(MAT_RADIADOR):
		return
	var mat_rad := load(MAT_RADIADOR) as Material
	if not mat_rad:
		return
	var rejilla := _coche.find_child("Rejilla_radiador", true, false) as MeshInstance3D
	if rejilla and rejilla.mesh and rejilla.mesh.get_surface_count() > 0:
		rejilla.material_override = null
		rejilla.set_surface_override_material(0, mat_rad)
		var mat_cromo: Material = load(MAT_CROMO) if ResourceLoader.exists(MAT_CROMO) else null
		if mat_cromo:
			for si in range(1, rejilla.mesh.get_surface_count()):
				rejilla.set_surface_override_material(si, mat_cromo)
	var motor_mesh := _coche.find_child("Motor_Diesel_T800", true, false) as MeshInstance3D
	if motor_mesh and motor_mesh.mesh:
		for si in range(motor_mesh.mesh.get_surface_count()):
			var sm := motor_mesh.mesh.surface_get_material(si)
			if sm and "radiador" in sm.resource_name.to_lower():
				motor_mesh.set_surface_override_material(si, mat_rad)


func _buscar_vehiculo_raiz() -> RigidBody3D:
	var n: Node = get_parent()
	while n:
		if n is RigidBody3D:
			return n as RigidBody3D
		n = n.get_parent()
	return null


func _activar_raytrace_en_vehiculo() -> void:
	if not is_instance_valid(_coche):
		_coche = _buscar_vehiculo_raiz()
	if not is_instance_valid(_coche):
		return
	if not ResourceLoader.exists(TEX_RAYTRACE_BAKE) or not ResourceLoader.exists(SHADER_PBR_HORNEADO):
		return

	var bake_tex := load(TEX_RAYTRACE_BAKE) as Texture2D
	var pbr_shader := load(SHADER_PBR_HORNEADO) as Shader
	if not bake_tex or not pbr_shader:
		return

	var cache: Dictionary = {}
	_convertir_materiales_recursivo(_coche, bake_tex, pbr_shader, cache)
	_actualizar_visibilidad_sombra_suelo()

	var ilum := _coche.find_child("IluminacionFalsaVehiculo", true, false)
	if ilum:
		if ilum.has_method("set_baked_shadow_texture"):
			ilum.set_baked_shadow_texture(bake_tex)
		if ilum.has_method("refresh_materials"):
			ilum.refresh_materials()


func _convertir_material_horneado(mat: Material, bake_tex: Texture2D, pbr_shader: Shader, cache: Dictionary, es_interior: bool = false) -> Material:
	if not mat:
		return mat
	var key := str(mat.get_instance_id()) + ("_int" if es_interior else "_ext")
	if cache.has(key):
		return cache[key]

	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader and (
			sm.shader.resource_path.ends_with("sombra_suelo_horneada.gdshader")
			or sm.shader.resource_path.ends_with("neumatico_flanco_custom.gdshader")
			or sm.shader.resource_path.ends_with("cristal.gdshader")
			or sm.shader.resource_path.ends_with("parabrisas.gdshader")
		):
			cache[key] = mat
			return mat
		var dup := sm.duplicate() as ShaderMaterial
		dup.set_shader_parameter("raytrace_bake_tex", bake_tex)
		dup.set_shader_parameter("activar_raytrace_falso", true)
		cache[key] = dup
		return dup

	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or std.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			cache[key] = mat
			return mat
		var nmat := ShaderMaterial.new()
		nmat.shader = pbr_shader
		nmat.set_shader_parameter("albedo_color", std.albedo_color)
		if std.albedo_texture:
			nmat.set_shader_parameter("usar_albedo_tex", true)
			nmat.set_shader_parameter("albedo_tex", std.albedo_texture)
		else:
			nmat.set_shader_parameter("usar_albedo_tex", false)
		nmat.set_shader_parameter("metallic", std.metallic)
		nmat.set_shader_parameter("roughness", std.roughness)
		nmat.set_shader_parameter("specular", std.metallic_specular)
		nmat.set_shader_parameter("bake_ao_floor", 0.68 if es_interior else 0.15)
		nmat.set_shader_parameter("bake_gi_strength", 0.34 if es_interior else 0.22)
		nmat.set_shader_parameter("universal_fresnel_strength", 0.08 if es_interior else 0.34)
		nmat.set_shader_parameter("activar_ao_universal", false)
		if std.emission_enabled:
			nmat.set_shader_parameter("emission_enabled", true)
			nmat.set_shader_parameter("emission_color", std.emission)
			nmat.set_shader_parameter("emission_energy", std.emission_energy_multiplier)
		nmat.set_shader_parameter("raytrace_bake_tex", bake_tex)
		nmat.set_shader_parameter("activar_raytrace_falso", true)
		cache[key] = nmat
		return nmat

	cache[key] = mat
	return mat


func _convertir_materiales_recursivo(nodo: Node, bake_tex: Texture2D, pbr_shader: Shader, cache: Dictionary) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		if mi.name == "SombraContactoSuelo":
			return
		var nm := mi.name.to_lower()
		var es_exterior := (
			"capo" in nm or "puerta" in nm or "cabina" in nm or "chasis" in nm
			or "parachoque" in nm or "guardabarro" in nm or "guarbarro" in nm
			or "tanque" in nm or "escape" in nm or "accesorio" in nm
			or "parasol" in nm or "espejo" in nm or "rejilla" in nm
			or "rueda" in nm or "llanta" in nm or "rin" in nm or "plane_002" in nm
			or "logo" in nm or "kt800" in nm or "soporte_cables" in nm
			or "parrilla_trasera" in nm or "cube_002" in nm or "cylinder" in nm
			or "mangueras" in nm or "rack_mangueras" in nm
		)
		var es_interior := (
			"interior" in nm or "asientos" in nm or "fondo_panel" in nm
			or "tableta" in nm or "palanca" in nm or "pomo" in nm
			or "radio" in nm or "aguja" in nm or "negroz_ref" in nm
		)
		if not es_exterior and not es_interior:
			return
		if mi.material_override:
			mi.material_override = _convertir_material_horneado(mi.material_override, bake_tex, pbr_shader, cache, es_interior)
		elif mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var cur := mi.get_surface_override_material(s)
				if not cur:
					cur = mi.mesh.surface_get_material(s)
				if cur:
					mi.set_surface_override_material(s, _convertir_material_horneado(cur, bake_tex, pbr_shader, cache, es_interior))
	for c in nodo.get_children():
		_convertir_materiales_recursivo(c, bake_tex, pbr_shader, cache)


func _crear_mat_tex(ruta: String, color: Color = Color.WHITE, rough: float = 0.5, metal: float = 0.0, doble_cara: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	if doble_cara:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ruta != "" and ResourceLoader.exists(ruta):
		mat.albedo_texture = load(ruta) as Texture2D
	return mat


func _aplicar_materiales_y_texturas() -> void:
	if not is_instance_valid(_coche):
		_coche = _buscar_vehiculo_raiz()
	if not is_instance_valid(_coche):
		return

	var mat_carroceria: Material = load(MAT_CARROCERIA) if ResourceLoader.exists(MAT_CARROCERIA) else null
	var mat_cromo: Material = load(MAT_CROMO) if ResourceLoader.exists(MAT_CROMO) else null
	var mat_cromo_alt: Material = load(MAT_CROMO_ALT) if ResourceLoader.exists(MAT_CROMO_ALT) else mat_cromo
	var mat_cromado: Material = load(MAT_CROMADO) if ResourceLoader.exists(MAT_CROMADO) else mat_cromo
	var mat_negro: Material = load(MAT_NEGRO) if ResourceLoader.exists(MAT_NEGRO) else null
	var mat_plastico_negro: Material = load(MAT_PLASTICO_NEGRO) if ResourceLoader.exists(MAT_PLASTICO_NEGRO) else mat_negro
	var mat_cristal: Material = load(MAT_CRISTAL) if ResourceLoader.exists(MAT_CRISTAL) else null

	# Materiales texturizados completos (exterior, chasis, llantas e interior)
	var mat_chasis := _crear_mat_tex(TEX_NEGRO, Color(0.16, 0.17, 0.19), 0.55, 0.25)
	var mat_goma_negra := _crear_mat_tex(TEX_NEGRO, Color(0.08, 0.085, 0.09), 0.85, 0.0)
	var mat_neumatico := _crear_mat_tex(TEX_NEGRO, Color(0.07, 0.075, 0.08), 0.88, 0.0)
	var mat_asientos := _crear_mat_tex(TEX_LEATHER_DARK, Color(0.88, 0.88, 0.90), 0.48, 0.0, true)
	var mat_interior := _crear_mat_tex(TEX_INTERIOR_BARKAI, Color(0.92, 0.92, 0.94), 0.55, 0.0, true)
	var mat_interior_negro := _crear_mat_tex(TEX_NEGRO, Color(0.14, 0.145, 0.16), 0.65, 0.0, true)
	var mat_tablero_det := _crear_mat_tex(TEX_DETALI, Color(0.96, 0.96, 0.96), 0.40, 0.05)
	var mat_details := _crear_mat_tex(TEX_DETAILS, Color(0.95, 0.95, 0.95), 0.45, 0.10)
	var mat_madera := _crear_mat_tex(TEX_WOOD, Color(0.95, 0.92, 0.88), 0.35, 0.05)
	var mat_madera_pomo := _crear_mat_tex(TEX_WOOD_KNOB, Color(0.95, 0.92, 0.88), 0.32, 0.05)
	var mat_plast3 := _crear_mat_tex(TEX_PLASTIC3, Color(0.82, 0.84, 0.86), 0.52, 0.05)
	var mat_gris := _crear_mat_tex(TEX_GREY, Color(0.55, 0.57, 0.60), 0.45, 0.20)
	var mat_quinta := _crear_mat_tex(TEX_NEGRO, Color(0.22, 0.23, 0.25), 0.48, 0.45)
	var mat_palanca := _crear_mat_tex(TEX_PALANCA, Color(0.92, 0.92, 0.92), 0.45, 0.10)
	var mat_radio := _crear_mat_tex(TEX_ECON4, Color(0.95, 0.95, 0.95), 0.35, 0.0)
	var mat_aguja := _crear_mat_tex("", Color(0.92, 0.22, 0.14), 0.35, 0.0)

	var mat_faro := _crear_mat_tex(TEX_FARO, Color(1.0, 0.98, 0.92), 0.15, 0.10)
	mat_faro.emission_enabled = true
	mat_faro.emission = Color(0.95, 0.90, 0.78)
	mat_faro.emission_energy_multiplier = 0.65

	var mat_espejo_base := _crear_mat_tex("", Color(0.82, 0.88, 0.94), 0.02, 1.0)
	mat_espejo_base.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Ocultar piezas que T800_A.tscn reemplaza por nodos propios (VolanteDragon)
	var ocultar_nodos := [
		"Volante_Pivot", "ParaBichos", "Antena",
		"Insignia1", "Luz_Cono", "Corneta"
	]
	for nm_oc in ocultar_nodos:
		var nodo_oc := _coche.find_child(nm_oc, true, false) as Node3D
		if nodo_oc:
			nodo_oc.visible = false

	# Asignar materiales globales por nombre de nodo
	var mapa_mat := {
		"Capo": mat_carroceria,
		"Accesorio_parachoquesD": mat_carroceria,
		"Plane_002": mat_carroceria,
		"parachoques_delantero": mat_cromo,
		"parachoques_trasero": mat_cromo,
		"Rejilla_radiador": null,
		"Logo": mat_cromo,
		"Parasol": mat_cromo,
		"Parasol_lateral": mat_cromo,
		"Espejos": mat_cromo,
		"Filtro_aire": mat_cromo,
		"GuardaEscape": mat_cromo,
		"GuardaEscape_001": mat_cromo_alt,
		"Guarbarros_Trasero1": mat_cromo,
		"Tanques_combustible_002": mat_cromo,
		"Tanques_combustible_003": mat_cromo,
		"Cylinder_002": mat_cromo,
		"Cylinder": mat_cromo,
		"Cube_002": mat_cromo,
		"Guardabarro_delantero": mat_goma_negra,
		"Guardabarros": mat_goma_negra,
		"gomaventana_ref001_": mat_goma_negra,
		"parrilla_trasera": mat_plastico_negro,
		"Chasis": mat_chasis,
		"Soporte_cables": mat_chasis,
		"Kt800_003": mat_quinta,
		"Parabrisas": mat_cristal,
		"asientos": mat_asientos,
		"Fondo_panel": mat_tablero_det,
		"Aguja": mat_aguja,
		"Tableta": mat_plast3,
		"palanca_003": mat_palanca,
		"Palanca_intermitente": mat_interior_negro,
		"Palanca_parabrisas": mat_interior_negro,
		"palancas_ref002_": mat_interior,
		"negroz_ref001_off_click001_off__001": mat_interior_negro,
	}
	for nm_m in mapa_mat.keys():
		var m_res: Material = mapa_mat[nm_m]
		if not m_res:
			continue
		var mi := _coche.find_child(nm_m, true, false) as MeshInstance3D
		if mi:
			mi.material_override = m_res

	# Puertas: superficie 0 = carrocería, superficie 1 = moldura/marco cromado
	var puertas := _coche.find_child("Puertas", true, false) as MeshInstance3D
	if puertas and puertas.mesh:
		if mat_carroceria and puertas.mesh.get_surface_count() > 0:
			puertas.set_surface_override_material(0, mat_carroceria)
		if mat_cromo and puertas.mesh.get_surface_count() > 1:
			puertas.set_surface_override_material(1, mat_cromo)

	# Faros y cromo del capó
	var capo2 := _coche.find_child("Capo_002", true, false) as MeshInstance3D
	if capo2 and capo2.mesh:
		if mat_cromo and capo2.mesh.get_surface_count() > 0:
			capo2.set_surface_override_material(0, mat_cromo)
		if capo2.mesh.get_surface_count() > 1:
			capo2.set_surface_override_material(1, mat_faro)

	var acc_car := _coche.find_child("Accesorio_carroceria", true, false) as MeshInstance3D
	if acc_car and acc_car.mesh:
		if mat_cromado and acc_car.mesh.get_surface_count() > 0:
			acc_car.set_surface_override_material(0, mat_cromado)
		if mat_carroceria and acc_car.mesh.get_surface_count() > 1:
			acc_car.set_surface_override_material(1, mat_carroceria)

	# Tablero principal (14 superficies diferenciadas: relojes, madera, cuero, plástico, gris)
	var tablero := _coche.find_child("Interior_Tablero", true, false) as MeshInstance3D
	if tablero and tablero.mesh:
		for s in range(tablero.mesh.get_surface_count()):
			var sm := tablero.mesh.surface_get_material(s)
			var sn := sm.resource_name.to_lower() if sm else ""
			if "detali" in sn:
				tablero.set_surface_override_material(s, mat_tablero_det)
			elif "details" in sn:
				tablero.set_surface_override_material(s, mat_details)
			elif "wood" in sn:
				tablero.set_surface_override_material(s, mat_madera)
			elif "leather" in sn:
				tablero.set_surface_override_material(s, mat_asientos)
			elif "grey" in sn:
				tablero.set_surface_override_material(s, mat_gris)
			elif "negro" in sn:
				tablero.set_surface_override_material(s, mat_interior_negro)
			else:
				tablero.set_surface_override_material(s, mat_plast3)

	# Consola/techo interior secundario
	var int_ref := _coche.find_child("Interior_ref002__004", true, false) as MeshInstance3D
	if int_ref and int_ref.mesh:
		for s in range(int_ref.mesh.get_surface_count()):
			var sm := int_ref.mesh.surface_get_material(s)
			var sn := sm.resource_name.to_lower() if sm else ""
			if "negro" in sn:
				int_ref.set_surface_override_material(s, mat_interior_negro)
			else:
				int_ref.set_surface_override_material(s, mat_interior)

	# Pomo de palanca de cambios (madera, cuero y base)
	var pomo := _coche.find_child("Pomo", true, false) as MeshInstance3D
	if pomo and pomo.mesh:
		for s in range(pomo.mesh.get_surface_count()):
			var sm := pomo.mesh.surface_get_material(s)
			var sn := sm.resource_name.to_lower() if sm else ""
			if "wood" in sn:
				pomo.set_surface_override_material(s, mat_madera_pomo)
			elif "leather" in sn:
				pomo.set_surface_override_material(s, mat_asientos)
			else:
				pomo.set_surface_override_material(s, mat_cromo)

	# Radio
	var radio := _coche.find_child("radio", true, false) as MeshInstance3D
	if radio and radio.mesh:
		for s in range(radio.mesh.get_surface_count()):
			var sm := radio.mesh.surface_get_material(s)
			var sn := sm.resource_name.to_lower() if sm else ""
			if "detali" in sn:
				radio.set_surface_override_material(s, mat_radio)
			else:
				radio.set_surface_override_material(s, mat_interior_negro)

	# Interior principal: vidrios + tapicería doble cara + molduras negras
	var interior_mi := _coche.find_child("Interior", true, false) as MeshInstance3D
	if interior_mi and interior_mi.mesh:
		for s in range(interior_mi.mesh.get_surface_count()):
			var surf_mat := interior_mi.mesh.surface_get_material(s)
			var sn := surf_mat.resource_name.to_lower() if surf_mat else ""
			if "vidrio" in sn or "glass" in sn:
				if mat_cristal:
					interior_mi.set_surface_override_material(s, mat_cristal)
			elif "negro" in sn:
				interior_mi.set_surface_override_material(s, mat_interior_negro)
			else:
				interior_mi.set_surface_override_material(s, mat_interior)

	# Ruedas: caucho mate en llanta y cromo en rines/copas
	for nm_r in ["Rueda_DI", "Rueda_DD", "Rueda_TI1", "Rueda_TI2", "Rueda_TD1", "Rueda_TD2"]:
		var r_mi := _coche.find_child(nm_r, true, false) as MeshInstance3D
		if r_mi and r_mi.mesh:
			for s in range(r_mi.mesh.get_surface_count()):
				var sm := r_mi.mesh.surface_get_material(s)
				var sn := sm.resource_name.to_lower() if sm else ""
				if "negro" in sn:
					r_mi.set_surface_override_material(s, mat_neumatico)
				elif mat_cromo:
					r_mi.set_surface_override_material(s, mat_cromo)


func _conectar_ruedas_a_fisicas() -> void:
	if not is_instance_valid(_coche):
		return
	var ctrl_llantas := _coche.get_node_or_null("ControladorLlantas")
	if not ctrl_llantas:
		return

	var mapa_ruedas := {
		"Rueda_Del_Izq": "Rueda_DI",
		"Rueda_Del_Der": "Rueda_DD",
		"Rueda_Tras_Izq_1": "Rueda_TI2",
		"Rueda_Tras_Izq_2": "Rueda_TI1",
		"Rueda_Tras_Der_1": "Rueda_TD2",
		"Rueda_Tras_Der_2": "Rueda_TD1",
	}

	for nombre_pivot in mapa_ruedas.keys():
		var rueda_blender := _coche.find_child(nombre_pivot, true, false) as Node3D
		var ray_llanta := ctrl_llantas.get_node_or_null(mapa_ruedas[nombre_pivot]) as RayCast3D
		if not rueda_blender or not ray_llanta:
			continue

		var gx := rueda_blender.global_transform
		var pivot := ray_llanta.get_node_or_null("VisualPivot") as Node3D
		if not pivot:
			pivot = Node3D.new()
			pivot.name = "VisualPivot"
			ray_llanta.add_child(pivot)
			ray_llanta.move_child(pivot, 0)
		pivot.global_position = gx.origin

		if rueda_blender.get_parent():
			rueda_blender.get_parent().remove_child(rueda_blender)
		pivot.add_child(rueda_blender)
		rueda_blender.global_transform = gx

		if "rueda_visual" in ray_llanta:
			ray_llanta.set("rueda_visual", pivot)
		if "rotacion_visual_base" in ray_llanta:
			ray_llanta.set("rotacion_visual_base", pivot.quaternion)


func _reconectar_enganche() -> void:
	if not is_instance_valid(_coche):
		return
	var eng := _coche.get_node_or_null("Enganche")
	if not eng:
		return
	var quinta_rueda := _coche.find_child("Kt800_003", true, false) as MeshInstance3D
	if quinta_rueda and "mesh_enganche" in eng:
		eng.set("mesh_enganche", quinta_rueda)


func _configurar_espejos_funcionales() -> void:
	if not is_instance_valid(_coche):
		return

	var specs := [
		{ "nombres": ["Espejo_Cristal_Izq"], "dir_x": -0.18, "dir_y": -0.05, "off_x": -0.05, "off_z": 0.16, "fov": 48.0, "res": Vector2i(256, 384) },
		{ "nombres": ["Espejo_Cristal_Der"], "dir_x": 0.18,  "dir_y": -0.05, "off_x": 0.05,  "off_z": 0.16, "fov": 48.0, "res": Vector2i(256, 384) },
	]

	var shader_code := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D mirror_tex : source_color, filter_linear;
uniform vec3 aabb_min;
uniform vec3 aabb_size;
uniform float tint_strength = 0.08;
varying vec3 local_v;
void vertex() {
	local_v = VERTEX;
}
void fragment() {
	vec2 uv_m = vec2(
		1.0 - clamp((local_v.x - aabb_min.x) / max(aabb_size.x, 0.0001), 0.0, 1.0),
		1.0 - clamp((local_v.y - aabb_min.y) / max(aabb_size.y, 0.0001), 0.0, 1.0)
	);
	vec3 col = texture(mirror_tex, uv_m).rgb;
	ALBEDO = mix(col, vec3(0.75, 0.85, 0.92), tint_strength);
}
"""
	var sh := Shader.new()
	sh.code = shader_code

	for sp in specs:
		var mi: MeshInstance3D = null
		for nm in sp["nombres"]:
			mi = _coche.find_child(nm, true, false) as MeshInstance3D
			if mi:
				break
		if not mi or not mi.mesh:
			continue

		mi.layers = 1 << 2
		var aabb := mi.mesh.get_aabb()

		var vp := SubViewport.new()
		vp.name = "VP_" + mi.name
		vp.size = sp["res"]
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_DISABLED
		_coche.add_child(vp)

		var cam := Camera3D.new()
		cam.name = "Cam_" + mi.name
		cam.fov = sp["fov"]
		cam.near = 0.25
		cam.far = 450.0
		cam.cull_mask = 0xFFFFFFFF & ~(1 << 2)
		vp.add_child(cam)

		var mount := Node3D.new()
		mount.name = "Mount_" + mi.name
		_coche.add_child(mount)
		var cam_offset: Vector3 = _coche.global_transform.basis * Vector3(sp["off_x"], 0.0, sp["off_z"])
		mount.global_transform = mi.global_transform
		mount.global_position += cam_offset
		var target_pos: Vector3 = mount.global_position + (_coche.global_transform.basis * Vector3(sp["dir_x"], sp["dir_y"], 1.0)) * 20.0
		mount.look_at(target_pos, _coche.global_transform.basis.y)

		var rt := RemoteTransform3D.new()
		rt.remote_path = cam.get_path()
		mount.add_child(rt)

		var smat := ShaderMaterial.new()
		smat.shader = sh
		smat.set_shader_parameter("mirror_tex", vp.get_texture())
		smat.set_shader_parameter("aabb_min", aabb.position)
		smat.set_shader_parameter("aabb_size", aabb.size)
		mi.material_override = smat

		_espejos_viewports.append(vp)
		_espejos_camaras.append(cam)


func _actualizar_estado_espejos(activo: bool) -> void:
	if _espejos_activos == activo:
		return
	_espejos_activos = activo
	var modo := SubViewport.UPDATE_ALWAYS if activo else SubViewport.UPDATE_DISABLED
	for vp in _espejos_viewports:
		if is_instance_valid(vp):
			vp.render_target_update_mode = modo


func _actualizar_animacion_palanca(delta: float, activo: bool) -> void:
	if not is_instance_valid(_palanca_pivot):
		return
	var target_deg := Vector2.ZERO
	if activo:
		var iv: Node = get_tree().root.get_node_or_null("InputVehiculo")
		var marcha_str: String = str(iv.get("marcha")) if iv and iv.get("marcha") != null else "N"
		if marcha_str == "R":
			target_deg = Vector2(-11.0, 7.0)
		elif marcha_str == "D":
			var gear: int = 0
			if is_instance_valid(_motor) and _motor.get("_current_gear") != null:
				gear = int(_motor.get("_current_gear"))
			var row_x: float = -9.5 if (gear % 2 == 0) else 9.5
			var col_z: float = 6.0 if (gear < 3) else (0.0 if gear < 7 else -6.0)
			target_deg = Vector2(row_x, col_z)
	var factor: float = 1.0 - exp(-12.0 * delta)
	_palanca_tilt_actual = _palanca_tilt_actual.lerp(target_deg, factor)
	_palanca_pivot.rotation = _palanca_rot_base + Vector3(
		deg_to_rad(_palanca_tilt_actual.x),
		0.0,
		deg_to_rad(_palanca_tilt_actual.y)
	)
