extends Node
class_name PersonalizadorNeumaticos

# ═══════════════════════════════════════════════════════════════════════════
# PersonalizadorNeumaticos — Sistema universal y optimizado de ruedas/llantas
# Reutiliza las texturas PBR (banda de rodadura Nano Banana) y el shader
# neumatico_flanco_custom.gdshader para TODOS los vehículos del juego:
#   • Duster, Mespark, Toyota Hiace, NPR (delanteras y dobles traseras), T800
# ═══════════════════════════════════════════════════════════════════════════

const P_ALB_GOMA := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_albedo.png"
const P_NRM_GOMA := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_normal.png"
const P_RGH_GOMA := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_neumatico_roughness.png"
const P_SHADER_FL := "res://shaders/vehiculos/neumatico_flanco_custom.gdshader"
const P_MASK_FL := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_mascara.png"
const P_NRM_FL := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_normal.png"
const P_RGH_FL := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/t800_flanco_roughness.png"
const P_FUENTE := "res://recursos/fonts/Moderniz.otf"

# Variantes de textura ATLAS única (1024x1024: banda arriba + flanco abajo)
const P_ATLAS_DIR := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/textures/atlas/"
const ATLAS_VARIANTES := {
	"limpio": P_ATLAS_DIR + "neumatico_atlas_limpio.png",
	"mojado": P_ATLAS_DIR + "neumatico_atlas_mojado.png",
	"arena":  P_ATLAS_DIR + "neumatico_atlas_arena.png",
	"barro":  P_ATLAS_DIR + "neumatico_atlas_barro.png",
}
const P_ATLAS_NORMAL := P_ATLAS_DIR + "neumatico_atlas_normal.png"
const P_ATLAS_ROUGH := P_ATLAS_DIR + "neumatico_atlas_roughness.png"
const P_ATLAS_ROUGH_MOJADO := P_ATLAS_DIR + "neumatico_atlas_mojado_roughness.png"
const P_ATLAS_MASK := P_ATLAS_DIR + "neumatico_atlas_mascara.png"
const P_SHADER_ATLAS := "res://shaders/vehiculos/neumatico_atlas_custom.gdshader"

# Registro estático de instancias activas para sincronizar con SistemaClima (0 búsquedas por frame)
static var _instancias_activas: Array = []

var _vehiculo: Node = null
var _optimizado: bool = false
var _mat_goma: StandardMaterial3D = null
var _mat_flanco_custom: ShaderMaterial = null
var _mat_atlas_custom: ShaderMaterial = null
var _estado_neumatico: String = "limpio"
var _mallas_llanta: Array[Dictionary] = [] # { "mesh": MeshInstance3D, "sup_goma": int, "sup_flanco": int }

var _color_caucho_llanta: Color = Color(0.085, 0.088, 0.095, 1.0)
var _color_texto_llanta: Color = Color(0.115, 0.120, 0.130, 1.0)
var _mostrar_texto_llanta: bool = true
var _texto_llanta_actual: String = "NUESTRA TIERRA"
var _texto_llanta_sec: String = "TOURING HD"


static func obtener_o_crear(vehiculo: Node) -> Node:
	if not is_instance_valid(vehiculo):
		return null
	# Si el vehículo ya tiene T800Setup con la API de llantas, reutilizarlo
	var s_t800 := vehiculo.find_child("T800Setup", true, false)
	if s_t800 and s_t800.has_method("set_color_texto_llanta"):
		return s_t800
	# Si ya tiene PersonalizadorNeumaticos, devolverlo
	var existente := vehiculo.find_child("PersonalizadorNeumaticos", false, false)
	if existente:
		return existente
	for ch in vehiculo.get_children():
		if ch.has_method("set_color_texto_llanta") and ch.name != "PersonalizadorNeumaticos":
			return ch
	var pn: Node = (load("res://codigo/entidades/vehiculo/PersonalizadorNeumaticos.gd") as GDScript).new()
	pn.name = "PersonalizadorNeumaticos"
	vehiculo.add_child(pn)
	pn.aplicar_a_vehiculo(vehiculo)
	return pn


func _ready() -> void:
	if not _instancias_activas.has(self):
		_instancias_activas.append(self)


func _exit_tree() -> void:
	_instancias_activas.erase(self)


static func actualizar_clima_global(factor_lluvia: float, sobre_tierra: bool = true) -> void:
	var estado := "limpio"
	if factor_lluvia >= 0.35:
		estado = "barro" if sobre_tierra else "mojado"
	elif factor_lluvia >= 0.15:
		estado = "mojado"
	elif sobre_tierra:
		estado = "arena"
	for i in range(_instancias_activas.size() - 1, -1, -1):
		var inst: Node = _instancias_activas[i] as Node
		if not is_instance_valid(inst):
			_instancias_activas.remove_at(i)
			continue
		if inst.has_method("set_estado_neumatico"):
			inst.call("set_estado_neumatico", estado)


func aplicar_a_vehiculo(vehiculo: Node) -> void:
	if not _instancias_activas.has(self):
		_instancias_activas.append(self)
	if _optimizado or not is_instance_valid(vehiculo):
		return
	_vehiculo = vehiculo
	_optimizado = true
	_texto_llanta_sec = _detectar_medida_por_vehiculo(vehiculo)
	_crear_materiales()
	var objetivos := _detectar_mallas_neumatico(vehiculo)
	for info: Dictionary in objetivos:
		var mi := info["mesh"] as MeshInstance3D
		var sup_goma: int = int(info["sup_goma"])
		var ratio_int: float = float(info["ratio_int"])
		var es_doble: bool = bool(info.get("es_doble", false))
		if mi == null or mi.mesh == null or sup_goma >= mi.mesh.get_surface_count():
			continue
		var nuevo := _reconstruir_neumatico(mi, sup_goma, ratio_int, es_doble)
		if nuevo != null:
			mi.mesh = nuevo
			mi.set_surface_override_material(sup_goma, _mat_goma)
			var idx_fl := nuevo.get_surface_count() - 1
			mi.set_surface_override_material(idx_fl, _mat_flanco_custom)
			_mallas_llanta.append({"mesh": mi, "sup_goma": sup_goma, "sup_flanco": idx_fl})


func _detectar_medida_por_vehiculo(veh: Node) -> String:
	var n := (veh.name + " " + veh.scene_file_path).to_lower()
	if n.contains("duster"):
		return "215/65 R16"
	if n.contains("mespark") or n.contains("spark"):
		return "155/70 R13"
	if n.contains("hiace") or n.contains("hiage"):
		return "195R15 C"
	if n.contains("npr"):
		return "7.50R16 HD"
	if n.contains("t800"):
		return "11R22.5 HD"
	return "TOURING HD"


func _crear_materiales() -> void:
	_mat_goma = StandardMaterial3D.new()
	_mat_goma.resource_name = "NT_Neumatico_PBR_Opt"
	_mat_goma.albedo_color = Color(0.68, 0.70, 0.72, 1.0)
	if ResourceLoader.exists(P_ALB_GOMA):
		_mat_goma.albedo_texture = load(P_ALB_GOMA) as Texture2D
	if ResourceLoader.exists(P_NRM_GOMA):
		_mat_goma.normal_enabled = true
		_mat_goma.normal_scale = 1.75
		_mat_goma.normal_texture = load(P_NRM_GOMA) as Texture2D
	if ResourceLoader.exists(P_RGH_GOMA):
		_mat_goma.roughness_texture = load(P_RGH_GOMA) as Texture2D
	_mat_goma.roughness = 0.90
	_mat_goma.metallic = 0.0
	_mat_goma.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_goma.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	if ResourceLoader.exists(P_SHADER_FL) and ResourceLoader.exists(P_MASK_FL):
		var sm := ShaderMaterial.new()
		sm.resource_name = "NT_Flanco_Custom"
		sm.shader = load(P_SHADER_FL) as Shader
		sm.set_shader_parameter("tex_mascara", load(P_MASK_FL) as Texture2D)
		if ResourceLoader.exists(P_NRM_FL):
			sm.set_shader_parameter("tex_normal", load(P_NRM_FL) as Texture2D)
		if ResourceLoader.exists(P_RGH_FL):
			sm.set_shader_parameter("tex_roughness", load(P_RGH_FL) as Texture2D)
		sm.set_shader_parameter("color_caucho", _color_caucho_llanta)
		sm.set_shader_parameter("color_texto", _color_texto_llanta)
		sm.set_shader_parameter("color_detalle", Color(0.155, 0.165, 0.180, 1.0))
		sm.set_shader_parameter("mostrar_texto", 1.0 if _mostrar_texto_llanta else 0.0)
		sm.set_shader_parameter("fuerza_relieve", 2.0)
		_mat_flanco_custom = sm


func _detectar_mallas_neumatico(veh: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ruta := veh.scene_file_path.to_lower()
	var vistos := {}
	_recolectar_neumaticos(veh, "", ruta, out, vistos)
	return out


func _recolectar_neumaticos(nodo: Node, path_rel: String, ruta_veh: String, out: Array[Dictionary], vistos: Dictionary) -> void:
	var n := nodo.name.to_lower()
	var mi_path := path_rel + "/" + n
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		if mi.mesh and not vistos.has(mi.get_instance_id()):
			# Evitar mallas duplicadas de decoración fuera de ControladorLlantas en Mespark
			var en_rueda := mi_path.contains("controladorllantas") or mi_path.contains("empty_ruedas") or mi_path.contains("wheels") or mi_path.contains("/ruedas/")
			if n.begins_with("neumatico_") and mi.mesh.get_surface_count() >= 1:
				# NPR: Neumatico_Del_* / Neumatico_Tras_*
				var aabb := mi.mesh.get_aabb()
				var radio_ext := maxf(aabb.size.y, aabb.size.z) * 0.5
				var doble := (aabb.size.x > radio_ext * 0.90)
				out.append({"mesh": mi, "sup_goma": 0, "ratio_int": 0.599, "es_doble": doble})
				vistos[mi.get_instance_id()] = true
			elif n.begins_with("tire_") and en_rueda and mi.mesh.get_surface_count() >= 1:
				# Toyota Hiace: Tire_Front_*, Tire_Rear_*
				out.append({"mesh": mi, "sup_goma": 0, "ratio_int": 0.668, "es_doble": false})
				vistos[mi.get_instance_id()] = true
			elif n == "wheel_004" and en_rueda and mi.mesh.get_surface_count() >= 1:
				# Mespark: wheel_004 (goma pura)
				out.append({"mesh": mi, "sup_goma": 0, "ratio_int": 0.698, "es_doble": false})
				vistos[mi.get_instance_id()] = true
			elif (n == "wheel" or ruta_veh.contains("duster")) and en_rueda and mi.mesh.get_surface_count() == 2:
				# Duster: s0 = rin (r menor), s1 = goma (r mayor)
				var r0 := _radio_max_superficie(mi.mesh, 0)
				var r1 := _radio_max_superficie(mi.mesh, 1)
				if r1 > r0 * 1.15:
					var ratio := clampf(r0 / maxf(r1, 0.01), 0.52, 0.72)
					out.append({"mesh": mi, "sup_goma": 1, "ratio_int": ratio, "es_doble": false})
					vistos[mi.get_instance_id()] = true
				elif r0 > r1 * 1.15:
					var ratio2 := clampf(r1 / maxf(r0, 0.01), 0.52, 0.72)
					out.append({"mesh": mi, "sup_goma": 0, "ratio_int": ratio2, "es_doble": false})
					vistos[mi.get_instance_id()] = true
	for ch in nodo.get_children():
		_recolectar_neumaticos(ch, mi_path, ruta_veh, out, vistos)


func _radio_max_superficie(mesh: Mesh, idx: int) -> float:
	var arr := mesh.surface_get_arrays(idx)
	if arr.size() <= Mesh.ARRAY_VERTEX or arr[Mesh.ARRAY_VERTEX] == null:
		return 0.0
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rmax := 0.0
	for v: Vector3 in verts:
		rmax = maxf(rmax, Vector2(v.y, v.z).length())
	return rmax


func _reconstruir_neumatico(mi: MeshInstance3D, sup_goma: int, ratio_int: float, es_doble: bool) -> ArrayMesh:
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
	var ancho_total := maxf(vmax.x - vmin.x, 0.16)
	var radio_ext := maxf(vmax.y - vmin.y, vmax.z - vmin.z) * 0.5
	var radio_int := radio_ext * clampf(ratio_int, 0.50, 0.74)

	var st_banda := SurfaceTool.new()
	st_banda.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_banda.set_smooth_group(0)

	var st_flanco := SurfaceTool.new()
	st_flanco.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_flanco.set_smooth_group(0)

	if es_doble:
		var ancho_uni := ancho_total * 0.47
		var sep := ancho_total * 0.265
		_emitir_toro_neumatico(st_banda, st_flanco, centro + Vector3(-sep, 0, 0), ancho_uni, radio_int, radio_ext)
		_emitir_toro_neumatico(st_banda, st_flanco, centro + Vector3( sep, 0, 0), ancho_uni, radio_int, radio_ext)
	else:
		_emitir_toro_neumatico(st_banda, st_flanco, centro, ancho_total, radio_int, radio_ext)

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
			final_mesh.surface_set_material(s, _mat_goma)
		else:
			var arr_s := orig.surface_get_arrays(s)
			var mat_s := mi.get_surface_override_material(s)
			if mat_s == null:
				mat_s = orig.surface_get_material(s)
			final_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_s)
			if mat_s != null:
				final_mesh.surface_set_material(s, mat_s)
	var idx_flanco := final_mesh.get_surface_count()
	final_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_flanco)
	if is_instance_valid(_mat_flanco_custom):
		final_mesh.surface_set_material(idx_flanco, _mat_flanco_custom)
	return final_mesh


func _emitir_toro_neumatico(st_banda: SurfaceTool, st_flanco: SurfaceTool, centro: Vector3, ancho: float, radio_int: float, radio_ext: float) -> void:
	var hw := ancho * 0.5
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


# ── API PÚBLICA IDÉNTICA A T800Setup ────────────────────────────────────────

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
		"estado": _estado_neumatico,
	}


func set_estado_neumatico(estado: String) -> void:
	var key := estado.strip_edges().to_lower()
	if not ATLAS_VARIANTES.has(key):
		key = "limpio"
	_estado_neumatico = key
	if not is_instance_valid(_mat_atlas_custom):
		_inicializar_material_atlas()
	if is_instance_valid(_mat_atlas_custom):
		var p_alb: String = str(ATLAS_VARIANTES[key])
		if ResourceLoader.exists(p_alb):
			_mat_atlas_custom.set_shader_parameter("tex_atlas_albedo", load(p_alb) as Texture2D)
		var p_rgh: String = P_ATLAS_ROUGH_MOJADO if key == "mojado" else P_ATLAS_ROUGH
		if ResourceLoader.exists(p_rgh):
			_mat_atlas_custom.set_shader_parameter("tex_atlas_roughness", load(p_rgh) as Texture2D)
		_mat_atlas_custom.set_shader_parameter("intensidad_mojado", 1.0 if key == "mojado" else 0.0)


func obtener_estado_neumatico() -> String:
	return _estado_neumatico


func _inicializar_material_atlas() -> void:
	if not ResourceLoader.exists(P_SHADER_ATLAS):
		return
	var sm := ShaderMaterial.new()
	sm.resource_name = "NT_Neumatico_Atlas"
	sm.shader = load(P_SHADER_ATLAS) as Shader
	var p_alb: String = str(ATLAS_VARIANTES.get(_estado_neumatico, ATLAS_VARIANTES["limpio"]))
	if ResourceLoader.exists(p_alb):
		sm.set_shader_parameter("tex_atlas_albedo", load(p_alb) as Texture2D)
	if ResourceLoader.exists(P_ATLAS_NORMAL):
		sm.set_shader_parameter("tex_atlas_normal", load(P_ATLAS_NORMAL) as Texture2D)
	if ResourceLoader.exists(P_ATLAS_ROUGH):
		sm.set_shader_parameter("tex_atlas_roughness", load(P_ATLAS_ROUGH) as Texture2D)
	if ResourceLoader.exists(P_ATLAS_MASK):
		sm.set_shader_parameter("tex_atlas_mascara", load(P_ATLAS_MASK) as Texture2D)
	sm.set_shader_parameter("color_caucho", _color_caucho_llanta)
	sm.set_shader_parameter("color_texto", _color_texto_llanta)
	sm.set_shader_parameter("mostrar_texto", 1.0 if _mostrar_texto_llanta else 0.0)
	_mat_atlas_custom = sm


func set_texto_llanta(texto: String, texto_secundario: String = "") -> void:
	var txt_limpio := texto.strip_edges().to_upper()
	if txt_limpio.is_empty():
		set_texto_visible_llanta(false)
		return
	set_texto_visible_llanta(true)
	if txt_limpio.length() > 18:
		txt_limpio = txt_limpio.substr(0, 18)
	_texto_llanta_actual = txt_limpio
	if not texto_secundario.strip_edges().is_empty():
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
	bg.color = Color(0.0, 0.0, 0.45, 1.0)
	bg.size = Vector2(SZ, SZ)
	vp.add_child(bg)

	var fuente: Font = load(P_FUENTE) if ResourceLoader.exists(P_FUENTE) else null
	_agregar_arco_texto(vp, txt_main, SZ * 0.5, 200.0, -90.0, 28, 7.8, fuente, Color(1.0, 0.0, 0.45), false)
	_agregar_arco_texto(vp, txt_main, SZ * 0.5, 200.0,  90.0, 28, 7.8, fuente, Color(1.0, 0.0, 0.45), true)
	if not txt_sec.is_empty():
		_agregar_arco_texto(vp, txt_sec, SZ * 0.5, 200.0,   0.0, 15, 4.6, fuente, Color(0.0, 1.0, 0.45), false)
		_agregar_arco_texto(vp, txt_sec, SZ * 0.5, 200.0, 180.0, 15, 4.6, fuente, Color(0.0, 1.0, 0.45), false)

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


func _agregar_arco_texto(padre: Node, texto: String, centro: float, radio: float, ang_centro_deg: float, tam: int, esp_deg: float, fuente: Font, color: Color, flip: bool) -> void:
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


# ── COLOR DE RINES UNIVERSAL (sin tocar banda ni flanco de goma) ────────────

static func aplicar_color_rines_universal(vehiculo: Node, color: Color, metallic: float, roughness: float) -> int:
	if not is_instance_valid(vehiculo):
		return 0
	var aplicados := 0
	var nodos_ruedas: Array[Node] = []
	for nombre_grupo in ["ControladorLlantas", "controlador_llantas", "Ruedas", "Empty_Ruedas", "Wheels"]:
		var g := vehiculo.find_child(nombre_grupo, true, false)
		if g:
			nodos_ruedas.append(g)
	if nodos_ruedas.is_empty():
		return 0
	for g in nodos_ruedas:
		aplicados += _pintar_rines_recursivo(g, color, metallic, roughness)
	return aplicados


static func _pintar_rines_recursivo(nodo: Node, color: Color, metallic: float, roughness: float) -> int:
	var count := 0
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		var n := mi.name.to_lower()
		# Nunca pintar mallas que son exclusivamente neumático
		if mi.mesh and not n.begins_with("neumatico_") and not n.begins_with("tire_") and n != "wheel_004":
			var sc := mi.mesh.get_surface_count()
			for s in range(sc):
				var mat := mi.get_active_material(s)
				if mat == null:
					continue
				var mname := mat.resource_name.to_lower()
				if mname.contains("neumatico") or mname.contains("flanco") or mname.contains("goma") or mname.contains("tire"):
					continue
				if mat is ShaderMaterial:
					var sm := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					if sm.shader and sm.shader.resource_path.contains("neumatico_flanco_custom"):
						continue
					for param in ["albedo_color", "base_color", "color_base", "tint_color"]:
						if sm.get_shader_parameter(param) != null:
							sm.set_shader_parameter(param, color)
					mi.set_surface_override_material(s, sm)
					count += 1
				elif mat is StandardMaterial3D:
					var std := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					std.albedo_color = color
					std.metallic = metallic
					std.roughness = roughness
					mi.set_surface_override_material(s, std)
					count += 1
	for ch in nodo.get_children():
		count += _pintar_rines_recursivo(ch, color, metallic, roughness)
	return count
