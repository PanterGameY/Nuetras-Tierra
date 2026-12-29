extends Node
class_name CustomizerComponent

signal mesh_selected(slot_idx)

# Minimal, robust CustomizerComponent compatible with MenuPersonalizacion
# Provides the properties and methods expected by the UI and Taller

@export_group("Nodos de Carrocería")
@export var material_index: int = 0

var wheel_offset_actual: float = 0.0
var wheel_camber_actual: float = 0.0

var neon_node: Node3D = null
var neon_enabled_actual: bool = false
var neon_color_actual: Color = Color.BLUE
var neon_intensity_actual: float = 1.0

var plate_text_actual: String = "ABC 123"
var plate_city_actual: String = "BOGOTÁ"
var plate_is_public_actual: bool = false

var skin_actual_path: String = ""
var vinyl_layers: Array = []
var _vinyl_viewport: SubViewport = null
var _vinyl_renderer: Control = null

# Compatibility props used by the UI
var color_actual: Color = Color.WHITE
var metallic_actual: float = 0.0
var roughness_actual: float = 0.5
var specular_actual: float = 0.5

var color_sec_actual: Color = Color.WHITE
var metallic_sec_actual: float = 0.0
var roughness_sec_actual: float = 0.5
var specular_sec_actual: float = 0.5

var glass_color_actual: Color = Color.BLACK
var glass_opacity_actual: float = 0.0

var rims_color_actual: Color = Color.WHITE
var rims_metallic_actual: float = 0.8
var rims_roughness_actual: float = 0.2
var modelo_rines: String = "original"
var bomper_delantero_id: String = "original"
var bomper_trasero_id: String = "original"
var exosto_id: String = "original"
var parrilla_delantera_id: String = "original"
var tanque_id: String = "original"
var escalera_id: String = "original"
var filtro_aire_id: String = "original"
var parrilla_techo_id: String = "original"
var bodykit_lateral_id: String = "original"
var rejillas_laterales_id: String = "original"
var espejos_id: String = "original"
var aleron_id: String = "original"
var visera_id: String = "original"
var snorkel_id: String = "original"
var volante_id: String = "madera_cromo"

const BOMPER_DELANTERO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "desc": "Defensa cromada de fábrica", "nodos": ["parachoques_delantero", "Accesorio_parachoquesD", "bump_front_ok_001"]},
	{"id": "texas", "nombre": "TEXAS CURVO", "desc": "Clásico envolvente con bisel", "nodos": ["Bomper_Texas"]},
	{"id": "heavy", "nombre": "HEAVY DUTY", "desc": "Aerodinámico con toma inferior", "nodos": ["Bomper_HeavyDuty"]},
	{"id": "offroad", "nombre": "OFF-ROAD", "desc": "Defensa alta con mataburro", "nodos": ["Bomper_OffRoad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "desc": "Alargado deportivo con faldón", "nodos": ["Bomper_LowRider"]},
	{"id": "hiage_aero", "nombre": "DEPORTIVO AERO", "desc": "Bomper delantero aerodinámico", "nodos": ["Bomper_Del_Mod_1_Deportivo_Aero"]},
	{"id": "hiage_offroad", "nombre": "OFF-ROAD BULLBAR", "desc": "Defensa off-road con mataburro", "nodos": ["Bomper_Del_Mod_2_Offroad_Bullbar"]},
	{"id": "hiage_urbano", "nombre": "URBANO COMERCIAL", "desc": "Bomper urbano con exploradoras", "nodos": ["Bomper_Del_Mod_3_Urbano_Comercial"]},
]

const BOMPER_TRASERO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["parachoques_trasero", "Bomper_trasero"]},
	{"id": "tbar", "nombre": "T-BAR", "nodos": ["Bomper_Trasero_TBar"]},
	{"id": "california", "nombre": "CALIFORNIA", "nodos": ["Bomper_Trasero_California"]},
	{"id": "tubular", "nombre": "TUBULAR", "nodos": ["Bomper_Trasero_Tubular"]},
	{"id": "offroad", "nombre": "OFF-ROAD", "nodos": ["Bomper_Trasero_OffRoad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "nodos": ["Bomper_Trasero_LowRider"]},
	{"id": "deportivov", "nombre": "DEPORTIVO V", "nodos": ["Bomper_Trasero_DeportivoV"]},
	{"id": "hiage_difusor", "nombre": "DEPORTIVO DIFUSOR", "nodos": ["Bomper_Tras_Mod_1_Deportivo_Difusor"]},
	{"id": "hiage_estribo", "nombre": "CARGA ESTRIBO", "nodos": ["Bomper_Tras_Mod_2_Carga_Estribo_Remolque"]},
	{"id": "hiage_offroad", "nombre": "OFF-ROAD TACTICO", "nodos": ["Bomper_Tras_Mod_3_Offroad_Tactico"]},
]

const EXOSTO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["GuardaEscape", "GuardaEscape_001"]},
	{"id": "curvo", "nombre": "CURVO CLASICO", "nodos": ["Exosto_CurvoClasico"]},
	{"id": "miter", "nombre": "MITER CUT", "nodos": ["Exosto_MiterCut"]},
	{"id": "bull", "nombre": "BULL HAULER", "nodos": ["Exosto_BullHauler"]},
	{"id": "aussie", "nombre": "AUSSIE ALTO", "nodos": ["Exosto_AussieAlto"]},
	{"id": "lateral", "nombre": "DOBLE LATERAL", "nodos": ["Exosto_LateralDoble"]},
]

const PARRILLA_DELANTERA_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Rejilla_radiador", "Parrilla"]},
	{"id": "vertical", "nombre": "BARRAS VERTICALES", "nodos": ["Parrilla_BarrasVerticales"]},
	{"id": "panal", "nombre": "PANAL DEPORTIVO", "nodos": ["Parrilla_PanalDeportiva"]},
	{"id": "cruz", "nombre": "CRUZ BILLET", "nodos": ["Parrilla_CruzBillet"]},
	{"id": "offroad", "nombre": "ARMADA OFF-ROAD", "nodos": ["Parrilla_ArmadaOffRoad"]},
	{"id": "diamante", "nombre": "DIAMANTE CLASICA", "nodos": ["Parrilla_DiamanteClasica"]},
	{"id": "hiage_gt", "nombre": "DEPORTIVA GT", "nodos": ["Parrilla_Mod_1_Deportiva_GT"]},
	{"id": "hiage_offroad", "nombre": "OFF-ROAD TACTICA", "nodos": ["Parrilla_Mod_2_Offroad_Tactica"]},
]

const TANQUE_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Cylinder", "Cylinder_002", "Tanques_combustible_002", "Tanques_combustible_003"]},
	{"id": "cilindrico", "nombre": "CILINDRICO PELDANO", "nodos": ["Tanque_CilindricoPeldano"]},
	{"id": "cuadrado", "nombre": "CUADRADO PESADO", "nodos": ["Tanque_CuadradoPesado"]},
	{"id": "doblebala", "nombre": "DOBLE BALA", "nodos": ["Tanque_DobleBala"]},
	{"id": "faldon", "nombre": "FALDON AERO", "nodos": ["Tanque_AerodinamicoFaldon"]},
	{"id": "octagonal", "nombre": "OCTAGONAL BLINDADO", "nodos": ["Tanque_OctagonalBlindado"]},
	{"id": "largo", "nombre": "LARGO EXTRA", "nodos": ["Tanque_LargoExtraCapacidad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "nodos": ["Tanque_LowRiderRecortado"]},
	{"id": "retro", "nombre": "RETRO REMACHADO", "nodos": ["Tanque_RetroRemachado"]},
]

const ESCALERA_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Cube_002"]},
	{"id": "ninguna", "nombre": "SIN ESCALERA", "nodos": [], "sin_malla": true},
	{"id": "clasica", "nombre": "CLASICA PELDANOS", "nodos": ["Escalera_ClasicaPeldanos"]},
	{"id": "cajon", "nombre": "CAJON CROMO", "nodos": ["Escalera_CajonCromo"]},
	{"id": "offroad", "nombre": "TUBULAR OFF-ROAD", "nodos": ["Escalera_TubularOffRoad"]},
	{"id": "lowrider", "nombre": "FALDON LOW-RIDER", "nodos": ["Escalera_FaldonLowRider"]},
	{"id": "doble", "nombre": "ESCALONES DOBLES", "nodos": ["Escalera_EscalonesDobles"]},
	{"id": "hiage_techo", "nombre": "ESCALERA TRASERA", "nodos": ["Acc_4_Escalera_Trasera_Techo"]},
]

const PARRILLA_TECHO_OPCIONES := [
	{"id": "original", "nombre": "SIN PARRILLA", "nodos": [], "sin_malla": true},
	{"id": "carga_industrial", "nombre": "CARGA INDUSTRIAL", "nodos": ["Parrilla_Techo_Mod_1_Carga_Industrial"]},
	{"id": "offroad_canasta", "nombre": "OFF-ROAD CANASTA", "nodos": ["Parrilla_Techo_Mod_2_Offroad_Canasta"]},
]

const BODYKIT_LATERAL_OPCIONES := [
	{"id": "original", "nombre": "SIN BODYKIT", "nodos": [], "sin_malla": true},
	{"id": "widebody_aero", "nombre": "WIDEBODY AERO GT", "nodos": ["Bodykit_Lat_Mod_1_Widebody_Aero_GT"]},
]

const REJILLAS_LATERALES_OPCIONES := [
	{"id": "original", "nombre": "SIN REJILLAS", "nodos": [], "sin_malla": true},
	{"id": "louvers", "nombre": "LOUVERS LATERALES", "nodos": ["Acc_5_Louvers_Paneles_Laterales"]},
]

const ESPEJOS_OPCIONES := [
	{"id": "original", "nombre": "CLASICOS JDM", "nodos": ["Espejo_derecho_3", "espejo_izquierdo_3", "Espejos_Mod_3_Clasicos_Cromados_JDM"]},
	{"id": "deportivos_aero", "nombre": "DEPORTIVOS AERO GT", "nodos": ["Espejos_Mod_1_Deportivos_Aero_GT"]},
	{"id": "carga_doble", "nombre": "CARGA DOBLE LUNA", "nodos": ["Espejos_Mod_2_Carga_Remolque_DobleLuna"]},
]

const ALERON_OPCIONES := [
	{"id": "original", "nombre": "SIN ALERON", "nodos": [], "sin_malla": true},
	{"id": "deportivo_gt", "nombre": "ALERON DEPORTIVO GT", "nodos": ["Acc_1_Aleron_Trasero_Deportivo_GT"]},
]

const VISERA_OPCIONES := [
	{"id": "original", "nombre": "SIN VISERA", "nodos": [], "sin_malla": true},
	{"id": "exterior", "nombre": "VISERA EXTERIOR", "nodos": ["Acc_2_Visera_Parabrisas_Exterior"]},
]

const SNORKEL_OPCIONES := [
	{"id": "original", "nombre": "SIN SNORKEL", "nodos": [], "sin_malla": true},
	{"id": "admision_4x4", "nombre": "SNORKEL 4x4", "nodos": ["Acc_3_Snorkel_Admision_4x4"]},
]

const FILTRO_AIRE_OPCIONES := [
	{"id": "ninguno", "nombre": "SIN FILTROS", "nodos": [], "sin_malla": true},
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Filtro_aire"]},
	{"id": "vortox", "nombre": "VORTOX CROMO", "nodos": ["Filtro_VortoxCromo"]},
	{"id": "cono", "nombre": "CONO DEPORTIVO", "nodos": ["Filtro_ConoDeportivo"]},
	{"id": "ciclone", "nombre": "CICLONICO OFF-ROAD", "nodos": ["Filtro_PreFiltroCiclone"]},
	{"id": "retro", "nombre": "DOBLE TOMA RETRO", "nodos": ["Filtro_DobleTomaRetro"]},
	{"id": "aero", "nombre": "AERO BISELADO", "nodos": ["Filtro_AerodinamicoBiselado"]},
]

var materiales_detectados: Array = []
var meshes_materiales_mapeo: Dictionary = {}
var meshes_detectados: Array = []

func _ready() -> void:
	await get_tree().process_frame
	detectar_materiales_personalizables()
	detectar_meshes_personalizables()
	aplicar_bomper_delantero(bomper_delantero_id)
	aplicar_bomper_trasero(bomper_trasero_id)
	aplicar_exosto(exosto_id)
	aplicar_parrilla_delantera(parrilla_delantera_id)
	aplicar_tanque(tanque_id)
	aplicar_escalera(escalera_id)
	aplicar_filtro_aire(filtro_aire_id)
	aplicar_parrilla_techo(parrilla_techo_id)
	aplicar_bodykit_lateral(bodykit_lateral_id)
	aplicar_rejillas_laterales(rejillas_laterales_id)
	aplicar_espejos(espejos_id)
	aplicar_aleron(aleron_id)
	aplicar_visera(visera_id)
	aplicar_snorkel(snorkel_id)
	var parent := get_parent()
	var es_vehiculo_remoto := (
		parent != null
		and multiplayer != null
		and multiplayer.has_multiplayer_peer()
		and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED
		and not parent.is_multiplayer_authority()
	)
	if not es_vehiculo_remoto:
		cargar_personalizacion()

func _es_material_carroceria(mat: Material) -> bool:
	if not mat:
		return false
	var m_name := mat.resource_name.to_lower() if mat.resource_name != null else ""
	var m_path := mat.resource_path.to_lower() if mat.resource_path != null else ""
	var s_path := ""
	if mat is ShaderMaterial and mat.shader and mat.shader.resource_path != null:
		s_path = mat.shader.resource_path.to_lower()
	return "carroceria" in m_name or "carroceria" in m_path or "carroceria" in s_path or "paint" in m_name


const RUTA_SHADER_GRUA_ATLAS := "res://shaders/vehiculo/grua_atlas_pintura.gdshader"
var grua_color_independiente: bool = false
var grua_color_actual: Color = Color(0.88, 0.68, 0.28, 1.0)
var grua_metallic_actual: float = 0.35
var grua_roughness_actual: float = 0.18
var grua_specular_actual: float = 0.55
var _grua_atlas_shader_mat: ShaderMaterial = null
var _grua_atlas_slot_idx: int = -1


func _es_material_grua_atlas(mat: Material) -> bool:
	if not mat:
		return false
	var m_name: String = mat.resource_name.to_lower() if mat.resource_name != null else ""
	var m_path: String = mat.resource_path.to_lower() if mat.resource_path != null else ""
	return "grua_atlas" in m_name or "grua_atlas" in m_path


func _asegurar_shader_grua_atlas(slot_idx: int) -> ShaderMaterial:
	if is_instance_valid(_grua_atlas_shader_mat):
		return _grua_atlas_shader_mat
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return null
	var mat_orig: Material = materiales_detectados[slot_idx]
	if mat_orig is ShaderMaterial:
		_grua_atlas_shader_mat = mat_orig as ShaderMaterial
		return _grua_atlas_shader_mat
	if not ResourceLoader.exists(RUTA_SHADER_GRUA_ATLAS):
		return null
	var sm := ShaderMaterial.new()
	sm.shader = load(RUTA_SHADER_GRUA_ATLAS) as Shader
	sm.resource_name = "Grua_Atlas_PBR"
	sm.set_meta("_custom_dup", true)
	if mat_orig is StandardMaterial3D:
		var std := mat_orig as StandardMaterial3D
		if std.albedo_texture:
			sm.set_shader_parameter("albedo_tex", std.albedo_texture)
		if std.metallic_texture:
			sm.set_shader_parameter("metallic_tex", std.metallic_texture)
		if std.roughness_texture:
			sm.set_shader_parameter("roughness_tex", std.roughness_texture)
		if std.normal_texture:
			sm.set_shader_parameter("normal_tex", std.normal_texture)
		if std.emission_texture:
			sm.set_shader_parameter("emission_tex", std.emission_texture)
		sm.set_shader_parameter("normal_scale", std.normal_scale)
	var lista: Array = meshes_materiales_mapeo.get(mat_orig, [])
	for item in lista:
		var mesh: MeshInstance3D = item["mesh"]
		var index: int = int(item["index"])
		if not is_instance_valid(mesh):
			continue
		if index == -1:
			mesh.material_override = sm
		else:
			mesh.set_surface_override_material(index, sm)
	_grua_atlas_shader_mat = sm
	return sm


func _aplicar_color_grua_atlas(color: Color, metallic: float, roughness: float, specular: float) -> void:
	if _grua_atlas_slot_idx < 0:
		return
	var sm: ShaderMaterial = _asegurar_shader_grua_atlas(_grua_atlas_slot_idx)
	if not sm:
		return
	sm.set_shader_parameter("use_custom_paint", 1.0)
	sm.set_shader_parameter("paint_color", color)
	sm.set_shader_parameter("paint_metallic", metallic)
	sm.set_shader_parameter("paint_roughness", roughness)
	sm.set_shader_parameter("paint_specular", specular)


func set_grua_color_independiente(indep: bool) -> void:
	grua_color_independiente = indep
	if not indep and _grua_atlas_slot_idx >= 0:
		grua_color_actual = color_actual
		grua_metallic_actual = metallic_actual
		grua_roughness_actual = roughness_actual
		grua_specular_actual = specular_actual
		_aplicar_color_grua_atlas(color_actual, metallic_actual, roughness_actual, specular_actual)


func tiene_grua_atlas() -> bool:
	return _grua_atlas_slot_idx >= 0


func get_grua_atlas_slot_idx() -> int:
	return _grua_atlas_slot_idx


func detectar_materiales_personalizables() -> void:
	materiales_detectados.clear()
	meshes_materiales_mapeo.clear()
	_grua_atlas_slot_idx = -1
	_grua_atlas_shader_mat = null
	var parent = get_parent()
	if parent:
		_detectar_materiales_recursivo(parent)
	# Agrupar todos los materiales de carroceria en el slot 0 para que aplicar_pintura pinte todo el vehiculo
	var mats_carroceria: Array[Material] = []
	for mat in materiales_detectados:
		if _es_material_carroceria(mat):
			mats_carroceria.append(mat)
	if not mats_carroceria.is_empty():
		var mat_principal: Material = mats_carroceria[0]
		var lista_unificada: Array = meshes_materiales_mapeo.get(mat_principal, []).duplicate()
		for j in range(1, mats_carroceria.size()):
			var mat_extra: Material = mats_carroceria[j]
			for item in meshes_materiales_mapeo.get(mat_extra, []):
				lista_unificada.append(item)
			meshes_materiales_mapeo.erase(mat_extra)
			materiales_detectados.erase(mat_extra)
		meshes_materiales_mapeo[mat_principal] = lista_unificada
		var idx_p := materiales_detectados.find(mat_principal)
		if idx_p > 0:
			materiales_detectados.remove_at(idx_p)
			materiales_detectados.insert(0, mat_principal)
	for k in range(materiales_detectados.size()):
		if _es_material_grua_atlas(materiales_detectados[k]):
			_grua_atlas_slot_idx = k
			break


func _clasificar_categoria_slot(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return "DETALLES"
	var mat: Material = materiales_detectados[slot_idx]
	if slot_idx == 0 and _es_material_carroceria(mat):
		return "CARROCERIA"
	if slot_idx == _grua_atlas_slot_idx:
		return "GRUA TRASERA"
	var lista: Array = meshes_materiales_mapeo.get(mat, [])
	var nombres := ""
	for item in lista:
		var m = item.get("mesh")
		if is_instance_valid(m):
			nombres += " " + m.name.to_lower()
	if "baul" in nombres or "boot" in nombres or "puerta trasera capo" in nombres:
		return "PUERTA BAUL"
	if "puerta" in nombres or "door" in nombres or "espejo" in nombres:
		return "PUERTAS"
	if "parachoques" in nombres or "bomper" in nombres or "bump" in nombres:
		return "PARACHOQUES"
	if "capo" in nombres or "techo" in nombres or "lata" in nombres or "guardafango" in nombres or "chassis" in nombres:
		return "CARROCERIA EXT"
	if "asiento" in nombres or "volante" in nombres or "tablero" in nombres or "consola" in nombres or "piso" in nombres or "interior" in nombres or "pedales" in nombres or "palancas" in nombres:
		return "INTERIOR"
	if "motor" in nombres or "caja_motor" in nombres or "rejilla" in nombres:
		return "MOTOR"
	return "DETALLES"


func obtener_grupos_pintura() -> Array:
	var orden := ["CARROCERIA", "GRUA TRASERA", "PUERTA BAUL", "PUERTAS", "PARACHOQUES", "CARROCERIA EXT", "INTERIOR", "MOTOR", "DETALLES"]
	var mapa: Dictionary = {}
	for cat in orden:
		mapa[cat] = []
	for i in range(materiales_detectados.size()):
		var cat := _clasificar_categoria_slot(i)
		if not mapa.has(cat):
			mapa[cat] = []
		mapa[cat].append(i)
	var resultado: Array = []
	for cat in orden:
		var slots: Array = mapa.get(cat, [])
		if not slots.is_empty():
			resultado.append({"titulo": cat, "slots": slots})
	return resultado

func _detectar_materiales_recursivo(nodo: Node) -> void:
	if not nodo:
		return
	if nodo is MeshInstance3D:
		if nodo.material_override and (nodo.material_override is StandardMaterial3D or nodo.material_override is ShaderMaterial):
			_registrar_material(nodo.material_override, nodo, -1)
		else:
			for i in range(nodo.get_surface_override_material_count()):
				var mat = nodo.get_surface_override_material(i)
				if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
					_registrar_material(mat, nodo, i)
			if nodo.mesh:
				for i in range(nodo.mesh.get_surface_count()):
					var mat = nodo.get_active_material(i)
					if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
						_registrar_material(mat, nodo, i)
	for hijo in nodo.get_children():
		_detectar_materiales_recursivo(hijo)

func _registrar_material(mat: Material, mesh: MeshInstance3D, index: int) -> void:
	var m_name = mat.resource_name.to_lower() if mat.resource_name != null else ""
	var _path = mat.resource_path.to_lower() if mat.resource_path != null else ""
	if "tire" in m_name or "rubber" in m_name or "caucho" in m_name or "neumatico" in _path:
		return
	if not materiales_detectados.has(mat):
		materiales_detectados.append(mat)
		meshes_materiales_mapeo[mat] = []
	var ya = false
	for item in meshes_materiales_mapeo[mat]:
		if item["mesh"] == mesh and item["index"] == index:
			ya = true
			break
	if not ya:
		meshes_materiales_mapeo[mat].append({"mesh": mesh, "index": index})

func aplicar_color_slot(slot_idx: int, color: Color, metallic: float, roughness: float, specular: float) -> void:
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return
	# Pintar la carrocería trasera de la grúa con máscara de atlas (independiente o sincronizada con la cabina)
	if slot_idx == _grua_atlas_slot_idx:
		grua_color_independiente = true
		grua_color_actual = color
		grua_metallic_actual = metallic
		grua_roughness_actual = roughness
		grua_specular_actual = specular
		_aplicar_color_grua_atlas(color, metallic, roughness, specular)
		return
	if slot_idx == 0:
		color_actual = color
		metallic_actual = metallic
		roughness_actual = roughness
		specular_actual = specular
		if _grua_atlas_slot_idx >= 0 and not grua_color_independiente:
			grua_color_actual = color
			grua_metallic_actual = metallic
			grua_roughness_actual = roughness
			grua_specular_actual = specular
			_aplicar_color_grua_atlas(color, metallic, roughness, specular)
	elif slot_idx == 1:
		color_sec_actual = color
		metallic_sec_actual = metallic
		roughness_sec_actual = roughness
		specular_sec_actual = specular
	var mat_original = materiales_detectados[slot_idx]
	var lista_meshes: Array = meshes_materiales_mapeo.get(mat_original, [])
	var mat_duplicado: Material = null
	for item in lista_meshes:
		var mesh: MeshInstance3D = item["mesh"]
		var index: int = item["index"]
		if not is_instance_valid(mesh):
			continue
		var mat_actual = mesh.material_override if index == -1 else mesh.get_surface_override_material(index)
		if not mat_actual and mesh.mesh and index >= 0:
			mat_actual = mesh.mesh.surface_get_material(index)
		if not mat_actual:
			if not mat_duplicado:
				mat_duplicado = mat_original.duplicate()
				mat_duplicado.set_meta("_custom_dup", true)
			mat_actual = mat_duplicado
		elif not mat_actual.has_meta("_custom_dup"):
			mat_actual = mat_actual.duplicate()
			mat_actual.set_meta("_custom_dup", true)
		if mat_actual is StandardMaterial3D:
			mat_actual.albedo_color = color
			mat_actual.metallic = metallic
			mat_actual.roughness = roughness
			mat_actual.metallic_specular = specular
		elif mat_actual is ShaderMaterial:
			var uniform_names: Array = []
			if mat_actual.shader:
				for u in mat_actual.shader.get_shader_uniform_list():
					uniform_names.append(u.get("name", ""))
			if "use_custom_paint" in uniform_names:
				mat_actual.set_shader_parameter("use_custom_paint", 1.0)
			for param in ["albedo", "paint_color", "albedo_color", "base_color", "color"]:
				if param in uniform_names or mat_actual.get_shader_parameter(param) != null:
					mat_actual.set_shader_parameter(param, color)
					break
			for p_met in ["metallic", "paint_metallic", "metalico"]:
				if p_met in uniform_names or mat_actual.get_shader_parameter(p_met) != null:
					mat_actual.set_shader_parameter(p_met, metallic)
					break
			for p_rgh in ["roughness", "paint_roughness", "rugosidad_base"]:
				if p_rgh in uniform_names or mat_actual.get_shader_parameter(p_rgh) != null:
					mat_actual.set_shader_parameter(p_rgh, roughness)
					break
			for p_spc in ["especular", "paint_specular", "specular"]:
				if p_spc in uniform_names or mat_actual.get_shader_parameter(p_spc) != null:
					mat_actual.set_shader_parameter(p_spc, specular)
					break
			if "specular_strength" in uniform_names or mat_actual.get_shader_parameter("specular_strength") != null:
				mat_actual.set_shader_parameter("specular_strength", specular)
		if index == -1:
			mesh.material_override = mat_actual
		else:
			mesh.set_surface_override_material(index, mat_actual)
	if mat_duplicado:
		meshes_materiales_mapeo[mat_duplicado] = lista_meshes
		meshes_materiales_mapeo.erase(mat_original)
		materiales_detectados[slot_idx] = mat_duplicado

func aplicar_offset_ruedas(val: float) -> void:
	wheel_offset_actual = val
	var parent = get_parent()
	if parent:
		for hijo in parent.get_children():
			if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
				for llanta in hijo.get_children():
					if llanta.has_method("aplicar_offset"):
						llanta.aplicar_offset(val)

func aplicar_camber_ruedas(val: float) -> void:
	wheel_camber_actual = val
	var parent = get_parent()
	if parent:
		for hijo in parent.get_children():
			if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
				for llanta in hijo.get_children():
					if "camber_deg" in llanta:
						llanta.camber_deg = val

const RUTA_SHADER_NEON := "res://shaders/vehiculos/neon_underglow.gdshader"

func _obtener_y_suelo_vehiculo(parent: Node3D) -> float:
	var inv_parent := parent.global_transform.affine_inverse()
	var min_y := INF
	var cola: Array[Node] = [parent]
	while not cola.is_empty():
		var n: Node = cola.pop_back()
		if n is MeshInstance3D and n.mesh and n.name != "NeonUnderglowPlane":
			var mesh_node := n as MeshInstance3D
			var local_xform: Transform3D = inv_parent * mesh_node.global_transform
			var m_aabb: AABB = local_xform * mesh_node.mesh.get_aabb()
			min_y = minf(min_y, m_aabb.position.y)
		for h in n.get_children():
			cola.append(h)
	return (min_y + 0.012) if min_y < INF else 0.012

func _calcular_bounds_vehiculo(parent: Node3D) -> AABB:
	var inv_parent := parent.global_transform.affine_inverse()
	var combined := AABB()
	var has_bounds := false
	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	for m in meshes_detectados:
		var mesh_node := m as MeshInstance3D
		if not is_instance_valid(mesh_node) or not mesh_node.mesh:
			continue
		var local_xform: Transform3D = inv_parent * mesh_node.global_transform
		var m_aabb: AABB = local_xform * mesh_node.mesh.get_aabb()
		if not has_bounds:
			combined = m_aabb
			has_bounds = true
		else:
			combined = combined.merge(m_aabb)
	if not has_bounds:
		return AABB(Vector3(-1.0, 0.25, -2.4), Vector3(2.0, 2.0, 4.8))
	return combined

func aplicar_neon(enabled: bool, color: Color, intensity: float) -> void:
	neon_enabled_actual = enabled
	neon_color_actual = color
	neon_intensity_actual = intensity
	var parent = get_parent() as Node3D
	if not parent:
		return
	if not enabled:
		var ex_neon = parent.get_node_or_null("UnderglowNeon")
		if ex_neon:
			ex_neon.queue_free()
		neon_node = null
		return
	if not neon_node or not is_instance_valid(neon_node):
		neon_node = parent.get_node_or_null("UnderglowNeon")
		if not neon_node:
			neon_node = Node3D.new()
			neon_node.name = "UnderglowNeon"
			parent.add_child(neon_node)

			var bounds := _calcular_bounds_vehiculo(parent)
			var cx := bounds.get_center().x
			var cz := bounds.get_center().z
			var area_w := clampf(bounds.size.x * 1.15, 1.8, 3.2)
			var area_l := clampf(bounds.size.z * 1.05, 3.0, 9.0)
			var floor_y := _obtener_y_suelo_vehiculo(parent)

			var spot := SpotLight3D.new()
			spot.name = "NeonSpotLight"
			spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			spot.position = Vector3(cx, floor_y + 0.35, cz)
			spot.spot_range = 1.1
			spot.spot_attenuation = 2.0
			spot.spot_angle = 75.0
			spot.shadow_enabled = false
			neon_node.add_child(spot)

			var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
			for py in range(128):
				var ny := (float(py) / 127.0) * 2.0 - 1.0
				for px in range(64):
					var nx := (float(px) / 63.0) * 2.0 - 1.0
					var d := sqrt(nx * nx + ny * ny)
					var a := clampf(1.0 - smoothstep(0.25, 1.0, d), 0.0, 1.0)
					img.set_pixel(px, py, Color(1.0, 1.0, 1.0, a * a * 0.75))
			var tex := ImageTexture.create_from_image(img)
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_texture = tex
			mat.albedo_color = color
			var plane_mesh := PlaneMesh.new()
			plane_mesh.size = Vector2(area_w, area_l)
			var plane := MeshInstance3D.new()
			plane.name = "NeonUnderglowPlane"
			plane.mesh = plane_mesh
			plane.material_override = mat
			plane.position = Vector3(cx, floor_y + 0.015, cz)
			plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			neon_node.add_child(plane)

	for child in neon_node.get_children():
		if child is SpotLight3D:
			child.light_color = color
			child.light_energy = 0.4 + intensity * 1.1
		elif child is MeshInstance3D and child.material_override is StandardMaterial3D:
			var m := child.material_override as StandardMaterial3D
			var c_glow := color
			c_glow.a = clampf(0.35 + intensity * 0.55, 0.2, 0.95)
			m.albedo_color = c_glow

func aplicar_placa(texto: String, ciudad: String, es_publica: bool) -> void:
	plate_text_actual = texto
	plate_city_actual = ciudad
	plate_is_public_actual = es_publica
	var parent = get_parent()
	if parent:
		_actualizar_placas_recursivo(parent, texto, ciudad, es_publica)

func _actualizar_placas_recursivo(nodo: Node, texto: String, ciudad: String, es_publica: bool) -> void:
	if not nodo:
		return
	var is_placa = nodo.has_method("set_plate") or "plate_text" in nodo
	if is_placa:
		if "plate_text" in nodo:
			nodo.set("plate_text", texto)
		if "city" in nodo:
			nodo.set("city", ciudad)
		if "publico" in nodo:
			nodo.set("publico", es_publica)
		if nodo.has_method("_update_labels"):
			nodo.call("_update_labels")
		if nodo.has_method("_update_color"):
			nodo.call("_update_color")
	for hijo in nodo.get_children():
		_actualizar_placas_recursivo(hijo, texto, ciudad, es_publica)

func aplicar_skin(textura_path: String) -> void:
	skin_actual_path = textura_path
	if textura_path == "" or not ResourceLoader.exists(textura_path):
		return
	var tex = load(textura_path)
	if not tex:
		return
	if materiales_detectados.size() > 0:
		var mat = materiales_detectados[0]
		if mat is StandardMaterial3D:
			mat.albedo_texture = tex

func _obtener_clave_vehiculo() -> String:
	var p := get_parent()
	if not p:
		return "<unknown>"
	if p.has_meta("modelo_id"):
		return str(p.get_meta("modelo_id"))
	var pname := String(p.name)
	if pname.begins_with("Vehiculo_"):
		return "T800_A"
	return pname

const MATERIAL_CROMO_PATH := "res://modelos3d/vehiculos/materiales/cromo.tres"
const SHADER_CROMO_PATH := "res://materiales/Vehiculos/cromo_automotriz.gdshader"

func es_material_cromado(mat: Material) -> bool:
	var sm := mat as ShaderMaterial
	if sm and sm.shader:
		var sp: String = sm.shader.resource_path.to_lower()
		return sp == SHADER_CROMO_PATH.to_lower() or "cromo" in sp
	return false

func _leer_color_material(mat: Material) -> Dictionary:
	if mat is StandardMaterial3D:
		return {"color": mat.albedo_color, "metallic": mat.metallic, "roughness": mat.roughness, "specular": mat.metallic_specular, "cromado": false}
	elif mat is ShaderMaterial:
		var col = null
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color", "color_cromo"]:
			col = mat.get_shader_parameter(param)
			if col != null:
				break
		if col == null:
			col = Color.WHITE
		var met = mat.get_shader_parameter("metallic")
		if met == null:
			met = mat.get_shader_parameter("metalico")
		var rough = mat.get_shader_parameter("roughness")
		if rough == null:
			rough = mat.get_shader_parameter("rugosidad_base")
		var spec = mat.get_shader_parameter("especular")
		return {
			"color": col,
			"metallic": float(met) if met != null else 0.0,
			"roughness": float(rough) if rough != null else 0.5,
			"specular": float(spec) if spec != null else 0.5,
			"cromado": es_material_cromado(mat)
		}
	return {}

func exportar_personalizacion_dict() -> Dictionary:
	var col_hex_list = []
	var met_list = []
	var rough_list = []
	var spec_list = []
	for mat in materiales_detectados:
		var info := _leer_color_material(mat)
		if not info.is_empty():
			col_hex_list.append((info["color"] as Color).to_html())
			met_list.append(info["metallic"])
			rough_list.append(info["roughness"])
			spec_list.append(info["specular"])

	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	var meshes_colores := {}
	for mesh in meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		for entry in obtener_materiales_de_mesh(mesh):
			var s_idx: int = int(entry["surface_idx"])
			var mat: Material = entry["material"]
			var info := _leer_color_material(mat)
			if not info.is_empty():
				var key := String(mesh.name) + ":" + str(s_idx)
				meshes_colores[key] = {
					"color": (info["color"] as Color).to_html(),
					"metallic": info["metallic"],
					"roughness": info["roughness"],
					"specular": info["specular"],
					"cromado": bool(info.get("cromado", false))
				}

	return {
		"colores_slots": col_hex_list,
		"metallic_slots": met_list,
		"roughness_slots": rough_list,
		"specular_slots": spec_list,
		"meshes_colores": meshes_colores,
		"glass_color": glass_color_actual.to_html(),
		"glass_opacity": glass_opacity_actual,
		"rims_color": rims_color_actual.to_html(),
		"rims_metallic": rims_metallic_actual,
		"rims_roughness": rims_roughness_actual,
		"modelo_rines": modelo_rines,
		"wheel_offset": wheel_offset_actual,
		"wheel_camber": wheel_camber_actual,
		"skin": skin_actual_path,
		"vinyl_layers": vinyl_layers.duplicate(true),
		"neon_enabled": neon_enabled_actual,
		"neon_color": neon_color_actual.to_html(),
		"neon_intensity": neon_intensity_actual,
		"plate_text": plate_text_actual,
		"plate_city": plate_city_actual,
		"plate_is_public": plate_is_public_actual,
		"bomper_delantero": bomper_delantero_id,
		"bomper_trasero": bomper_trasero_id,
		"exosto": exosto_id,
		"parrilla_delantera": parrilla_delantera_id,
		"tanque": tanque_id,
		"escalera": escalera_id,
		"filtro_aire": filtro_aire_id,
		"parrilla_techo": parrilla_techo_id,
		"bodykit_lateral": bodykit_lateral_id,
		"rejillas_laterales": rejillas_laterales_id,
		"espejos": espejos_id,
		"aleron": aleron_id,
		"visera": visera_id,
		"snorkel": snorkel_id,
		"volante": volante_id,
		"grua_indep": grua_color_independiente,
		"grua_color": grua_color_actual.to_html(false),
		"grua_metallic": grua_metallic_actual,
		"grua_roughness": grua_roughness_actual,
		"grua_specular": grua_specular_actual
	}

func guardar_personalizacion() -> void:
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		var parent_name = _obtener_clave_vehiculo()
		if not "vehiculos_personalizados" in du:
			du.set("vehiculos_personalizados", {})
		var dict := exportar_personalizacion_dict()
		var vp: Dictionary = du.get("vehiculos_personalizados")
		vp[parent_name] = dict
		if parent_name == "ToyotaHiace":
			vp["Hiage"] = dict.duplicate(true)
		elif parent_name == "Hiage":
			vp["ToyotaHiace"] = dict.duplicate(true)
		elif parent_name in ["T800_Grua", "T800Grua", "Ken T800 Grua"]:
			vp["T800_Grua"] = dict.duplicate(true)
			vp["T800Grua"] = dict.duplicate(true)
			vp["Ken T800 Grua"] = dict.duplicate(true)
		du.save_local(true)
		var sb := get_node_or_null("/root/SupabaseManager")
		if sb and sb.has_method("esta_autenticado") and sb.esta_autenticado() and sb.has_method("guardar_perfil"):
			sb.guardar_perfil({"vehiculos_personalizados": du.get("vehiculos_personalizados")})
		print("CustomizerComponent: Personalización guardada para ", parent_name)

func _buscar_dict_personalizacion(dicts: Dictionary, clave: String) -> Dictionary:
	if dicts.has(clave) and dicts[clave] is Dictionary:
		return dicts[clave]
	var aliases := {
		"T800_A": ["T800_Alargada", "T800", "800_Modular"],
		"T800_Alargada": ["T800_A", "T800", "800_Modular"],
		"T800": ["T800_A", "T800_Alargada", "800_Modular"],
		"800_Modular": ["T800_A", "T800_Alargada", "T800"],
		"T800_Grua": ["T800Grua", "Ken T800 Grua"],
		"T800Grua": ["T800_Grua", "Ken T800 Grua"],
		"Ken T800 Grua": ["T800_Grua", "T800Grua"],
		"ToyotaHiace": ["Hiage"],
		"Hiage": ["ToyotaHiace"]
	}
	for alt in aliases.get(clave, []):
		if dicts.has(alt) and dicts[alt] is Dictionary:
			return dicts[alt]
	return {}

func aplicar_personalizacion_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	if materiales_detectados.is_empty():
		detectar_materiales_personalizables()
	var col_list = data.get("colores_slots", [])
	var met_list = data.get("metallic_slots", [])
	var rough_list = data.get("roughness_slots", [])
	var spec_list = data.get("specular_slots", [])
	for i in range(min(col_list.size(), materiales_detectados.size())):
		if i == _grua_atlas_slot_idx:
			continue
		var col = Color.html(str(col_list[i]))
		var met = float(met_list[i]) if i < met_list.size() else 0.0
		var rough = float(rough_list[i]) if i < rough_list.size() else 0.5
		var spec = float(spec_list[i]) if i < spec_list.size() else 0.5
		aplicar_color_slot(i, col, met, rough, spec)
	if _grua_atlas_slot_idx >= 0 and data.has("grua_color"):
		grua_color_independiente = bool(data.get("grua_indep", false))
		grua_color_actual = Color.html(str(data.get("grua_color", color_actual.to_html(false))))
		grua_metallic_actual = float(data.get("grua_metallic", metallic_actual))
		grua_roughness_actual = float(data.get("grua_roughness", roughness_actual))
		grua_specular_actual = float(data.get("grua_specular", specular_actual))
		if grua_color_independiente:
			_aplicar_color_grua_atlas(grua_color_actual, grua_metallic_actual, grua_roughness_actual, grua_specular_actual)
		else:
			_aplicar_color_grua_atlas(color_actual, metallic_actual, roughness_actual, specular_actual)
	var meshes_colores: Dictionary = data.get("meshes_colores", {})
	if not meshes_colores.is_empty():
		if meshes_detectados.is_empty():
			detectar_meshes_personalizables()
		for mesh in meshes_detectados:
			if not is_instance_valid(mesh):
				continue
			for entry in obtener_materiales_de_mesh(mesh):
				var s_idx: int = int(entry["surface_idx"])
				var key := String(mesh.name) + ":" + str(s_idx)
				if meshes_colores.has(key):
					var mc: Dictionary = meshes_colores[key]
					if bool(mc.get("cromado", false)):
						aplicar_cromado_a_mesh_material(mesh, s_idx)
					aplicar_color_a_mesh_material(
						mesh,
						s_idx,
						Color.html(str(mc.get("color", "ffffff"))),
						float(mc.get("metallic", 0.0)),
						float(mc.get("roughness", 0.5)),
						float(mc.get("specular", 0.5))
					)
	if data.has("glass_color") or data.has("glass_opacity"):
		aplicar_vidrios(Color.html(str(data.get("glass_color", "000000"))), float(data.get("glass_opacity", 0.0)))
	if data.has("rims_color") or data.has("rims_metallic") or data.has("rims_roughness"):
		aplicar_color_rines(
			Color.html(str(data.get("rims_color", "ffffff"))),
			float(data.get("rims_metallic", 0.8)),
			float(data.get("rims_roughness", 0.2))
		)
	if data.has("modelo_rines"):
		aplicar_rines(str(data.get("modelo_rines", "original")))
	aplicar_offset_ruedas(float(data.get("wheel_offset", 0.0)))
	aplicar_camber_ruedas(float(data.get("wheel_camber", 0.0)))
	aplicar_neon(bool(data.get("neon_enabled", false)), Color.html(str(data.get("neon_color", "0000ff"))), float(data.get("neon_intensity", 1.0)))
	aplicar_placa(str(data.get("plate_text", "ABC 123")), str(data.get("plate_city", "BOGOTÁ")), bool(data.get("plate_is_public", false)))
	aplicar_bomper_delantero(str(data.get("bomper_delantero", "original")))
	aplicar_bomper_trasero(str(data.get("bomper_trasero", "original")))
	aplicar_exosto(str(data.get("exosto", "original")))
	aplicar_parrilla_delantera(str(data.get("parrilla_delantera", "original")))
	aplicar_tanque(str(data.get("tanque", "original")))
	aplicar_escalera(str(data.get("escalera", "original")))
	aplicar_filtro_aire(str(data.get("filtro_aire", "original")))
	aplicar_parrilla_techo(str(data.get("parrilla_techo", "original")))
	aplicar_bodykit_lateral(str(data.get("bodykit_lateral", "original")))
	aplicar_rejillas_laterales(str(data.get("rejillas_laterales", "original")))
	aplicar_espejos(str(data.get("espejos", "original")))
	aplicar_aleron(str(data.get("aleron", "original")))
	aplicar_visera(str(data.get("visera", "original")))
	aplicar_snorkel(str(data.get("snorkel", "original")))
	var vol_data := str(data.get("volante", ""))
	if vol_data.is_empty() or vol_data == "original":
		var du_vol := get_node_or_null("/root/DatosUsuario")
		if du_vol and "volante_actual" in du_vol:
			vol_data = str(du_vol.volante_actual)
	if vol_data.is_empty() or vol_data == "original":
		vol_data = "madera_cromo"
	aplicar_volante(vol_data)
	if data.has("skin") and str(data["skin"]) != "":
		aplicar_skin(str(data["skin"]))
	if data.has("vinyl_layers") and data["vinyl_layers"] is Array:
		aplicar_vinilos(data["vinyl_layers"])
	else:
		aplicar_vinilos([])

func cargar_personalizacion() -> void:
	if materiales_detectados.is_empty():
		detectar_materiales_personalizables()
	var du := get_node_or_null("/root/DatosUsuario")
	var aplico_dict := false
	if du and "vehiculos_personalizados" in du:
		var parent_name = _obtener_clave_vehiculo()
		var dicts = du.get("vehiculos_personalizados")
		if dicts is Dictionary:
			var data := _buscar_dict_personalizacion(dicts, parent_name)
			if not data.is_empty():
				aplicar_personalizacion_dict(data)
				aplico_dict = true
	if not aplico_dict:
		# De fabrica viene con el volante de madera y cromo
		aplicar_volante("madera_cromo")

func crear_snapshot() -> Dictionary:
	var slots: Array = []
	for mat in materiales_detectados:
		if mat is StandardMaterial3D:
			slots.append({"color": mat.albedo_color, "metallic": mat.metallic, "roughness": mat.roughness, "specular": mat.metallic_specular})
		elif mat is ShaderMaterial:
			var col = mat.get_shader_parameter("albedo")
			if col == null: col = mat.get_shader_parameter("paint_color")
			if col == null: col = Color.WHITE
			var met = mat.get_shader_parameter("metallic")
			var rough = mat.get_shader_parameter("roughness")
			slots.append({"color": col, "metallic": float(met) if met != null else 0.0, "roughness": float(rough) if rough != null else 0.5, "specular": 0.5})
		else:
			slots.append({})
	var mesh_overrides: Array = []
	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	for mesh in meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		var surf_ov: Array = []
		for si in range(mesh.get_surface_override_material_count()):
			surf_ov.append(mesh.get_surface_override_material(si))
		mesh_overrides.append({
			"mesh": mesh,
			"override": mesh.material_override,
			"surfaces": surf_ov
		})
	return {
		"slots": slots,
		"mesh_overrides": mesh_overrides,
		"color": color_actual, "metallic": metallic_actual, "roughness": roughness_actual, "specular": specular_actual,
		"color_sec": color_sec_actual, "metallic_sec": metallic_sec_actual, "roughness_sec": roughness_sec_actual, "specular_sec": specular_sec_actual,
		"glass_color": glass_color_actual, "glass_opacity": glass_opacity_actual,
		"rims_color": rims_color_actual, "rims_metallic": rims_metallic_actual, "rims_roughness": rims_roughness_actual, "modelo_rines": modelo_rines,
		"wheel_offset": wheel_offset_actual, "wheel_camber": wheel_camber_actual,
		"neon_enabled": neon_enabled_actual, "neon_color": neon_color_actual, "neon_intensity": neon_intensity_actual,
		"plate_text": plate_text_actual, "plate_city": plate_city_actual, "plate_is_public": plate_is_public_actual,
		"skin": skin_actual_path,
		"vinyl_layers": vinyl_layers.duplicate(true),
		"bomper_delantero": bomper_delantero_id,
		"bomper_trasero": bomper_trasero_id,
		"exosto": exosto_id,
		"parrilla_delantera": parrilla_delantera_id,
		"tanque": tanque_id,
		"escalera": escalera_id,
		"filtro_aire": filtro_aire_id,
		"parrilla_techo": parrilla_techo_id,
		"bodykit_lateral": bodykit_lateral_id,
		"rejillas_laterales": rejillas_laterales_id,
		"espejos": espejos_id,
		"aleron": aleron_id,
		"visera": visera_id,
		"snorkel": snorkel_id,
		"volante": volante_id
	}

func restaurar_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	var mesh_overrides: Array = snap.get("mesh_overrides", [])
	for mo in mesh_overrides:
		var m := mo.get("mesh") as MeshInstance3D
		if not is_instance_valid(m):
			continue
		m.material_override = mo.get("override")
		var surfs: Array = mo.get("surfaces", [])
		for si in range(min(surfs.size(), m.get_surface_override_material_count())):
			m.set_surface_override_material(si, surfs[si])
	var slots: Array = snap.get("slots", [])
	for i in range(min(slots.size(), materiales_detectados.size())):
		var s: Dictionary = slots[i]
		if not s.is_empty():
			aplicar_color_slot(i, s["color"], s["metallic"], s["roughness"], s["specular"])
	color_actual = snap.get("color", color_actual)
	metallic_actual = snap.get("metallic", metallic_actual)
	roughness_actual = snap.get("roughness", roughness_actual)
	specular_actual = snap.get("specular", specular_actual)
	color_sec_actual = snap.get("color_sec", color_sec_actual)
	metallic_sec_actual = snap.get("metallic_sec", metallic_sec_actual)
	roughness_sec_actual = snap.get("roughness_sec", roughness_sec_actual)
	specular_sec_actual = snap.get("specular_sec", specular_sec_actual)
	aplicar_vidrios(snap.get("glass_color", Color.BLACK), float(snap.get("glass_opacity", 0.0)))
	aplicar_color_rines(snap.get("rims_color", Color.WHITE), float(snap.get("rims_metallic", 0.8)), float(snap.get("rims_roughness", 0.2)))
	aplicar_rines(str(snap.get("modelo_rines", "original")))
	aplicar_offset_ruedas(float(snap.get("wheel_offset", 0.0)))
	aplicar_camber_ruedas(float(snap.get("wheel_camber", 0.0)))
	aplicar_neon(bool(snap.get("neon_enabled", false)), snap.get("neon_color", Color.BLUE), float(snap.get("neon_intensity", 1.0)))
	aplicar_placa(str(snap.get("plate_text", "ABC 123")), str(snap.get("plate_city", "BOGOTÁ")), bool(snap.get("plate_is_public", false)))
	aplicar_bomper_delantero(str(snap.get("bomper_delantero", "original")))
	aplicar_bomper_trasero(str(snap.get("bomper_trasero", "original")))
	aplicar_exosto(str(snap.get("exosto", "original")))
	aplicar_parrilla_delantera(str(snap.get("parrilla_delantera", "original")))
	aplicar_tanque(str(snap.get("tanque", "original")))
	aplicar_escalera(str(snap.get("escalera", "original")))
	aplicar_filtro_aire(str(snap.get("filtro_aire", "original")))
	aplicar_parrilla_techo(str(snap.get("parrilla_techo", "original")))
	aplicar_bodykit_lateral(str(snap.get("bodykit_lateral", "original")))
	aplicar_rejillas_laterales(str(snap.get("rejillas_laterales", "original")))
	aplicar_espejos(str(snap.get("espejos", "original")))
	aplicar_aleron(str(snap.get("aleron", "original")))
	aplicar_visera(str(snap.get("visera", "original")))
	aplicar_snorkel(str(snap.get("snorkel", "original")))
	aplicar_volante(str(snap.get("volante", "madera_cromo")))
	var sk := str(snap.get("skin", ""))
	if sk != "":
		aplicar_skin(sk)
	if snap.has("vinyl_layers") and snap["vinyl_layers"] is Array:
		aplicar_vinilos(snap["vinyl_layers"])
	else:
		aplicar_vinilos([])


# ═══════════════════════════════════════════════════════════════════════
# Personalizacion de Volante (Garaje, Offline y Online)
# ═══════════════════════════════════════════════════════════════════════

func _buscar_nodo_volante_vehiculo() -> Node3D:
	var root_v: Node = get_parent()
	if not root_v:
		return null
	var candidatos_visibles: Array[Node3D] = []
	var candidatos_todos: Array[Node3D] = []
	var pila: Array[Node] = [root_v]
	while not pila.is_empty():
		var act: Node = pila.pop_back()
		var nom := str(act.name).to_lower()
		if act is Node3D and ("volante" in nom or "steering" in nom or "timon" in nom):
			var n3 := act as Node3D
			candidatos_todos.append(n3)
			if n3.is_visible_in_tree():
				var padre := n3.get_parent()
				var pnom := str(padre.name).to_lower() if padre else ""
				if not ("volante" in pnom or "steering" in pnom or "timon" in pnom):
					return n3
				candidatos_visibles.append(n3)
		for h in act.get_children():
			pila.append(h)
	if not candidatos_visibles.is_empty():
		return candidatos_visibles[0]
	if not candidatos_todos.is_empty():
		return candidatos_todos[0]
	return null

func _obtener_aabb_local_volante(raiz: Node) -> AABB:
	var tiene := false
	var acc := AABB()
	var meshes: Array[MeshInstance3D] = []
	if raiz is MeshInstance3D:
		meshes.append(raiz as MeshInstance3D)
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		if m.name != "VolanteCustomGLB" and not m.has_meta("es_volante_custom") and not m.is_queued_for_deletion():
			var mi := m as MeshInstance3D
			if mi.mesh != null and (mi.visible or raiz.name != "VolanteDragon"):
				meshes.append(mi)
	for mi in meshes:
		var aabb_m := mi.get_aabb()
		if mi != raiz:
			var t := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != raiz:
				if cur is Node3D:
					t = (cur as Node3D).transform * t
				cur = cur.get_parent()
			aabb_m = t * aabb_m
		if not tiene:
			acc = aabb_m
			tiene = true
		else:
			acc = acc.merge(aabb_m)
	return acc

func _alinear_volante_glb_a_original(inst3d: Node3D, aabb_orig: AABB) -> void:
	if not is_instance_valid(inst3d) or aabb_orig.size.length_squared() <= 0.00001:
		return
	var aabb_glb := _obtener_aabb_local_volante(inst3d)
	if aabb_glb.size.length_squared() <= 0.00001:
		return
	var s_o := aabb_orig.size
	var s_g := aabb_glb.size
	var eje_fino_o := 0
	if s_o.y <= s_o.x and s_o.y <= s_o.z:
		eje_fino_o = 1
	elif s_o.z <= s_o.x and s_o.z <= s_o.y:
		eje_fino_o = 2
	var eje_fino_g := 0
	if s_g.y <= s_g.x and s_g.y <= s_g.z:
		eje_fino_g = 1
	elif s_g.z <= s_g.x and s_g.z <= s_g.y:
		eje_fino_g = 2

	var rot_deg := Vector3.ZERO
	if eje_fino_g == 2 and eje_fino_o == 0:
		rot_deg = Vector3(0.0, 90.0, 0.0)
	elif eje_fino_g == 2 and eje_fino_o == 1:
		rot_deg = Vector3(-90.0, 0.0, 0.0)
	inst3d.rotation_degrees = rot_deg

	# Factor 0.78 para un tamano realista en cabina (~42 cm, sin tapar el tablero)
	var diam_o := maxf(maxf(s_o.x, s_o.y), s_o.z)
	var diam_g := maxf(maxf(s_g.x, s_g.y), s_g.z)
	var escala := clampf((diam_o / maxf(diam_g, 0.001)) * 0.78, 0.25, 3.2)
	inst3d.scale = Vector3.ONE * escala

	var centro_o := aabb_orig.get_center()
	var centro_g_rot := inst3d.transform.basis * aabb_glb.get_center()
	inst3d.position = centro_o - centro_g_rot

func _aplicar_shader_cromo_volante(raiz: Node, id_vol: String) -> void:
	var ruta_shader := "res://modelos3d/vehiculos/volantes/volante_atlas_cromo.gdshader"
	var ruta_env := "res://materiales/Vehiculos/reflejo_entorno_360.png"
	var es_pantera := (id_vol == "volante_pantera")
	var ruta_atlas := "res://modelos3d/vehiculos/volantes/texturas/volante_pantera_atlas.png" if es_pantera else "res://modelos3d/vehiculos/volantes/texturas/volante_madera_cromo_atlas.png"
	if not ResourceLoader.exists(ruta_shader) or not ResourceLoader.exists(ruta_env):
		return
	var sm := ShaderMaterial.new()
	sm.shader = load(ruta_shader) as Shader
	sm.set_shader_parameter("env_map", load(ruta_env) as Texture2D)
	var tex_atlas: Texture2D = null
	if ResourceLoader.exists(ruta_atlas):
		tex_atlas = load(ruta_atlas) as Texture2D
	if tex_atlas == null:
		var abs_a := ProjectSettings.globalize_path(ruta_atlas)
		if FileAccess.file_exists(abs_a):
			var img_a := Image.load_from_file(abs_a)
			if img_a and not img_a.is_empty():
				tex_atlas = ImageTexture.create_from_image(img_a)
	if tex_atlas:
		sm.set_shader_parameter("atlas_tex", tex_atlas)
	sm.set_shader_parameter("cromo_tint_pantera", 1.0 if es_pantera else 0.0)
	sm.set_shader_parameter("neon_emision", 2.2 if es_pantera else 0.0)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = sm
	if raiz is MeshInstance3D:
		(raiz as MeshInstance3D).material_override = sm

func aplicar_volante(nuevo_id: String) -> void:
	var id_norm := nuevo_id if not nuevo_id.is_empty() else "madera_cromo"
	if id_norm == "original":
		id_norm = "madera_cromo"
	# El volante Pantera solo se puede equipar si fue adquirido en el Pase Elite
	if id_norm == "volante_pantera":
		var du_check := get_node_or_null("/root/DatosUsuario")
		if du_check and "volantes_desbloqueados" in du_check:
			if not ("volante_pantera" in du_check.volantes_desbloqueados):
				id_norm = "madera_cromo"
	volante_id = id_norm
	var nodo_v := _buscar_nodo_volante_vehiculo()
	if not nodo_v:
		return
	var a_quitar: Array[Node] = []
	for h in nodo_v.get_children():
		if h.has_meta("es_volante_custom") or h.name == "VolanteCustomGLB" or str(h.name).begins_with("VolanteCustomGLB"):
			a_quitar.append(h)
	for q in a_quitar:
		nodo_v.remove_child(q)
		q.queue_free()

	if not nodo_v.has_meta("volante_orig_vis"):
		var mapa_vis := {}
		if nodo_v is MeshInstance3D:
			mapa_vis[nodo_v.get_instance_id()] = (nodo_v as MeshInstance3D).visible
		for h in nodo_v.get_children():
			if h is MeshInstance3D:
				mapa_vis[h.get_instance_id()] = (h as MeshInstance3D).visible
		nodo_v.set_meta("volante_orig_vis", mapa_vis)
	var orig_vis: Dictionary = nodo_v.get_meta("volante_orig_vis", {})
	if not nodo_v.has_meta("volante_aabb_orig"):
		nodo_v.set_meta("volante_aabb_orig", _obtener_aabb_local_volante(nodo_v))
	var aabb_orig: AABB = nodo_v.get_meta("volante_aabb_orig", AABB())

	if volante_id == "original":
		if nodo_v is MeshInstance3D:
			(nodo_v as MeshInstance3D).visible = bool(orig_vis.get(nodo_v.get_instance_id(), true))
		for h in nodo_v.get_children():
			if h is MeshInstance3D:
				h.visible = bool(orig_vis.get(h.get_instance_id(), true))
		return

	var ruta_glb := ""
	if volante_id == "madera_cromo":
		ruta_glb = "res://modelos3d/vehiculos/volantes/volante_madera_cromo.glb"
	elif volante_id == "volante_pantera":
		ruta_glb = "res://modelos3d/vehiculos/volantes/volante_pantera.glb"
	if ruta_glb.is_empty():
		return

	var inst: Node = null
	if ResourceLoader.exists(ruta_glb):
		var sc := load(ruta_glb) as PackedScene
		if sc:
			inst = sc.instantiate()
	if inst == null:
		var abs_p := ProjectSettings.globalize_path(ruta_glb)
		if FileAccess.file_exists(abs_p):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_p, st) == OK:
				inst = doc.generate_scene(st)
	if inst:
		inst.name = "VolanteCustomGLB"
		inst.set_meta("es_volante_custom", true)
		_aplicar_shader_cromo_volante(inst, volante_id)
		if nodo_v is MeshInstance3D:
			(nodo_v as MeshInstance3D).visible = false
		for h in nodo_v.get_children():
			if h is MeshInstance3D:
				h.visible = false
		nodo_v.add_child(inst)
		if inst is Node3D:
			_alinear_volante_glb_a_original(inst as Node3D, aabb_orig)

func _asegurar_renderizador_vinilos() -> void:
	if is_instance_valid(_vinyl_viewport) and is_instance_valid(_vinyl_renderer):
		return
	_vinyl_viewport = SubViewport.new()
	_vinyl_viewport.name = "VinylAtlasViewport"
	_vinyl_viewport.size = Vector2i(1024, 1024)
	_vinyl_viewport.transparent_bg = true
	_vinyl_viewport.disable_3d = true
	_vinyl_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_vinyl_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vinyl_viewport)

	var script_ren := load("res://codigo/sistemas/taller/vinyl_atlas_renderer.gd")
	_vinyl_renderer = Control.new()
	_vinyl_renderer.set_script(script_ren)
	_vinyl_renderer.name = "VinylAtlasRenderer"
	_vinyl_viewport.add_child(_vinyl_renderer)


func aplicar_vinilos(new_layers: Array) -> void:
	vinyl_layers = new_layers.duplicate(true)
	_actualizar_atlas_vinilos()


var _vinyl_data_img: Image = null
var _vinyl_data_tex: ImageTexture = null
var vinyl_mirror_mode: bool = false
var _mirror_uid_counter: int = 0


func obtener_atlas_vinilos_preview() -> Texture2D:
	_asegurar_renderizador_vinilos()
	if is_instance_valid(_vinyl_viewport):
		_vinyl_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return _vinyl_viewport.get_texture()
	return null


func set_modo_espejo_vinilo(activo: bool) -> void:
	vinyl_mirror_mode = activo


func _nuevo_mirror_uid() -> String:
	_mirror_uid_counter += 1
	return "m_%d_%d" % [Time.get_ticks_msec(), _mirror_uid_counter]


func _crear_espejo_dict(src: Dictionary, mirror_uid: String) -> Dictionary:
	var dst := src.duplicate(true)
	var z := str(src.get("zone", "LEFT"))
	if z == "LEFT":
		dst["zone"] = "RIGHT"
	elif z == "RIGHT":
		dst["zone"] = "LEFT"
	if src.has("pos") and src["pos"] is Array and (src["pos"] as Array).size() >= 3:
		var pa: Array = src["pos"]
		dst["pos"] = [-float(pa[0]), float(pa[1]), float(pa[2])]
	if src.has("normal") and src["normal"] is Array and (src["normal"] as Array).size() >= 3:
		var na: Array = src["normal"]
		var mn := Vector3(-float(na[0]), float(na[1]), float(na[2])).normalized()
		dst["normal"] = [mn.x, mn.y, mn.z]
	dst["rot"] = -float(src.get("rot", 0.0))
	if str(src.get("shape", "")) != "TEXTO":
		dst["flip_h"] = not bool(src.get("flip_h", false))
	dst["mirror_uid"] = mirror_uid
	return dst


func _normal_y_pos_inicial_zona(zone: String, bounds: AABB) -> Dictionary:
	var c := bounds.get_center()
	var hs := bounds.size * 0.5
	var pos := c
	var nrm := Vector3.LEFT
	match zone:
		"LEFT":
			pos = Vector3(bounds.position.x + 0.08, c.y, c.z)
			nrm = Vector3.LEFT
		"RIGHT":
			pos = Vector3(bounds.end.x - 0.08, c.y, c.z)
			nrm = Vector3.RIGHT
		"TOP":
			pos = Vector3(c.x, bounds.end.y - 0.05, c.z)
			nrm = Vector3.UP
		"FRONT":
			pos = Vector3(c.x, c.y, bounds.position.z + 0.08)
			nrm = Vector3.FORWARD
		"REAR":
			pos = Vector3(c.x, c.y, bounds.end.z - 0.08)
			nrm = Vector3.BACK
	var parent := get_parent() as Node3D
	if is_instance_valid(parent) and parent.is_inside_tree():
		var space := parent.get_world_3d().direct_space_state
		if space:
			var w_from: Vector3 = parent.to_global(pos + nrm * 0.8)
			var w_to: Vector3 = parent.to_global(pos - nrm * (hs.length() + 0.5))
			var qp := PhysicsRayQueryParameters3D.create(w_from, w_to)
			var hit := space.intersect_ray(qp)
			if not hit.is_empty() and (hit["collider"] == parent or parent.is_ancestor_of(hit["collider"])):
				pos = parent.to_local(hit["position"])
				nrm = (parent.global_transform.basis.inverse() * (hit["normal"] as Vector3)).normalized()
	return {"pos": pos, "normal": nrm}


func _construir_ejes_capa(normal: Vector3, rot_deg: float) -> Dictionary:
	var n := normal.normalized()
	if n.length_squared() < 0.01:
		n = Vector3.LEFT
	var ref_up := Vector3.FORWARD if absf(n.y) > 0.90 else Vector3.UP
	var base_r := ref_up.cross(n).normalized()
	if base_r.length_squared() < 0.01:
		base_r = Vector3.RIGHT
	var base_u := n.cross(base_r).normalized()
	var q_rot := Quaternion(n, -deg_to_rad(rot_deg))
	return {
		"right": (q_rot * base_r).normalized(),
		"up": (q_rot * base_u).normalized(),
		"normal": n,
	}


func _obtener_pos_normal_capa(capa: Dictionary, bounds: AABB) -> Dictionary:
	if capa.has("pos") and capa["pos"] is Array and (capa["pos"] as Array).size() >= 3:
		var pa: Array = capa["pos"]
		var na: Array = capa.get("normal", [-1.0, 0.0, 0.0])
		var pos := Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
		var nrm := Vector3(float(na[0]), float(na[1]), float(na[2])).normalized()
		return {"pos": pos, "normal": nrm}
	return _normal_y_pos_inicial_zona(str(capa.get("zone", "LEFT")), bounds)


func agregar_capa_vinilo(shape_id: String, zone: String = "LEFT", color: Color = Color(0.88, 0.68, 0.28, 1.0), text_val: String = "01") -> int:
	var parent := get_parent() as Node3D
	var bounds := _calcular_bounds_vehiculo(parent) if is_instance_valid(parent) else AABB(Vector3(-1, 0, -2), Vector3(2, 1.5, 4))
	var init_pn := _normal_y_pos_inicial_zona(zone, bounds)
	var p: Vector3 = init_pn["pos"]
	var n: Vector3 = init_pn["normal"]
	var nueva := {
		"shape": shape_id,
		"zone": zone,
		"pos": [p.x, p.y, p.z],
		"normal": [n.x, n.y, n.z],
		"scale_x": 0.65,
		"scale_y": 0.65,
		"rot": 0.0,
		"color": color.to_html(false),
		"alpha": 1.0,
		"flip_h": false,
		"text": text_val,
	}
	vinyl_layers.append(nueva)
	var idx_nueva := vinyl_layers.size() - 1
	if vinyl_mirror_mode and (zone in ["LEFT", "RIGHT"] or absf(p.x) > 0.05) and vinyl_layers.size() < 24:
		var uid := _nuevo_mirror_uid()
		nueva["mirror_uid"] = uid
		vinyl_layers[idx_nueva] = nueva
		vinyl_layers.append(_crear_espejo_dict(nueva, uid))
	_actualizar_atlas_vinilos()
	return idx_nueva


func actualizar_capa_vinilo(idx: int, props: Dictionary) -> void:
	if idx < 0 or idx >= vinyl_layers.size():
		return
	var capa: Dictionary = vinyl_layers[idx]
	for k in props.keys():
		capa[k] = props[k]
	vinyl_layers[idx] = capa
	if vinyl_mirror_mode and capa.has("mirror_uid"):
		var uid := str(capa.get("mirror_uid", ""))
		if uid != "":
			for j in range(vinyl_layers.size()):
				if j != idx and str((vinyl_layers[j] as Dictionary).get("mirror_uid", "")) == uid:
					vinyl_layers[j] = _crear_espejo_dict(capa, uid)
					break
	_actualizar_atlas_vinilos()


func duplicar_espejo_capa_vinilo(idx: int) -> int:
	if idx < 0 or idx >= vinyl_layers.size():
		return idx
	var capa: Dictionary = vinyl_layers[idx]
	var uid := str(capa.get("mirror_uid", ""))
	if uid != "":
		for j in range(vinyl_layers.size()):
			if j != idx and str((vinyl_layers[j] as Dictionary).get("mirror_uid", "")) == uid:
				vinyl_layers[j] = _crear_espejo_dict(capa, uid)
				_actualizar_atlas_vinilos()
				return idx
	if vinyl_layers.size() >= 24:
		return idx
	uid = _nuevo_mirror_uid()
	capa["mirror_uid"] = uid
	vinyl_layers[idx] = capa
	vinyl_layers.append(_crear_espejo_dict(capa, uid))
	_actualizar_atlas_vinilos()
	return idx


func duplicar_capa_vinilo(idx: int) -> int:
	if idx < 0 or idx >= vinyl_layers.size():
		return -1
	var copia: Dictionary = (vinyl_layers[idx] as Dictionary).duplicate(true)
	if copia.has("pos") and copia["pos"] is Array:
		var pa: Array = copia["pos"]
		copia["pos"] = [float(pa[0]), float(pa[1]) + 0.08, float(pa[2]) + 0.08]
	vinyl_layers.insert(idx + 1, copia)
	_actualizar_atlas_vinilos()
	return idx + 1


func mover_orden_capa_vinilo(idx: int, delta_idx: int) -> int:
	var nuevo_idx := idx + delta_idx
	if idx < 0 or idx >= vinyl_layers.size() or nuevo_idx < 0 or nuevo_idx >= vinyl_layers.size():
		return idx
	var item = vinyl_layers[idx]
	vinyl_layers.remove_at(idx)
	vinyl_layers.insert(nuevo_idx, item)
	_actualizar_atlas_vinilos()
	return nuevo_idx


func eliminar_capa_vinilo(idx: int) -> void:
	if idx < 0 or idx >= vinyl_layers.size():
		return
	var uid := str((vinyl_layers[idx] as Dictionary).get("mirror_uid", ""))
	vinyl_layers.remove_at(idx)
	if vinyl_mirror_mode and uid != "":
		for j in range(vinyl_layers.size() - 1, -1, -1):
			if str((vinyl_layers[j] as Dictionary).get("mirror_uid", "")) == uid:
				vinyl_layers.remove_at(j)
	_actualizar_atlas_vinilos()


func _actualizar_atlas_vinilos() -> void:
	var parent := get_parent() as Node3D
	if not is_instance_valid(parent):
		return
	var bounds := _calcular_bounds_vehiculo(parent)
	var count := mini(vinyl_layers.size(), 24)
	var activo := count > 0
	var tex: Texture2D = null
	if activo:
		_asegurar_renderizador_vinilos()
		var txt_map := {}
		var next_txt_cell := 12
		if not is_instance_valid(_vinyl_data_img):
			_vinyl_data_img = Image.create(24, 4, false, Image.FORMAT_RGBAF)
		_vinyl_data_img.fill(Color(0, 0, 0, 0))
		var ren_script := load("res://codigo/sistemas/taller/vinyl_atlas_renderer.gd")

		for i in range(count):
			var capa: Dictionary = vinyl_layers[i]
			var shape_id := str(capa.get("shape", "ESTRELLA"))
			var cell: int = ren_script.get_cell_for_shape(shape_id) if ren_script else 2
			if shape_id == "TEXTO":
				cell = mini(next_txt_cell, 15)
				txt_map[cell] = str(capa.get("text", "01"))
				next_txt_cell += 1
			var pn := _obtener_pos_normal_capa(capa, bounds)
			var pos: Vector3 = pn["pos"]
			var nrm: Vector3 = pn["normal"]
			var rot_deg := float(capa.get("rot", 0.0))
			var ejes := _construir_ejes_capa(nrm, rot_deg)
			var r_vec: Vector3 = ejes["right"]
			var u_vec: Vector3 = ejes["up"]
			var sx := clampf(float(capa.get("scale_x", 0.65)), 0.06, 4.0)
			if bool(capa.get("flip_h", false)):
				sx = -sx
			var sy := clampf(float(capa.get("scale_y", 0.65)), 0.06, 4.0)
			var col := Color.html(str(capa.get("color", "e0ad47")))
			col.a = clampf(float(capa.get("alpha", 1.0)), 0.0, 1.0)
			_vinyl_data_img.set_pixel(i, 0, Color(pos.x, pos.y, pos.z, float(cell)))
			_vinyl_data_img.set_pixel(i, 1, Color(r_vec.x, r_vec.y, r_vec.z, sx))
			_vinyl_data_img.set_pixel(i, 2, Color(u_vec.x, u_vec.y, u_vec.z, sy))
			_vinyl_data_img.set_pixel(i, 3, col)

		if not is_instance_valid(_vinyl_data_tex):
			_vinyl_data_tex = ImageTexture.create_from_image(_vinyl_data_img)
		else:
			_vinyl_data_tex.update(_vinyl_data_img)

		if is_instance_valid(_vinyl_renderer) and _vinyl_renderer.has_method("set_custom_texts"):
			_vinyl_renderer.call("set_custom_texts", txt_map)
		if is_instance_valid(_vinyl_viewport):
			_vinyl_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			tex = _vinyl_viewport.get_texture()

	var inv_veh := parent.global_transform.affine_inverse()
	for n in parent.find_children("*", "MeshInstance3D", true, false):
		var mesh := n as MeshInstance3D
		if not is_instance_valid(mesh) or not mesh.mesh:
			continue
		var m_to_v := inv_veh * mesh.global_transform
		for si in range(mesh.mesh.get_surface_count()):
			var mat := mesh.get_surface_override_material(si)
			if not mat:
				mat = mesh.get_active_material(si)
			if mat is ShaderMaterial and mat.shader and "carroceria" in mat.shader.resource_path.to_lower():
				if not mat.has_meta("_custom_dup"):
					mat = mat.duplicate()
					mat.set_meta("_custom_dup", true)
					mesh.set_surface_override_material(si, mat)
				mat.set_shader_parameter("activar_vinilos", activo)
				mat.set_shader_parameter("vinyl_count", count)
				if activo:
					mat.set_shader_parameter("vinyl_atlas_tex", tex)
					mat.set_shader_parameter("vinyl_data_tex", _vinyl_data_tex)
					mat.set_shader_parameter("mesh_to_vehicle", m_to_v)
					mat.set_shader_parameter("vehicle_bounds_min", bounds.position)
					mat.set_shader_parameter("vehicle_bounds_size", bounds.size)
	if _gizmo_capa_idx >= 0 and _gizmo_capa_idx < vinyl_layers.size():
		_actualizar_pos_gizmo_vinilo(_gizmo_capa_idx)
	elif is_instance_valid(_gizmo_vinilo):
		_gizmo_vinilo.visible = false


var _gizmo_vinilo: Node3D = null
var _gizmo_capa_idx: int = -1
var _modo_gizmo_vinilo: String = "MOVER"
var _gizmo_grupo_mover: Node3D = null
var _gizmo_grupo_rotar: Node3D = null
var _gizmo_grupo_escalar: Node3D = null


func _asegurar_gizmo_vinilo() -> void:
	if is_instance_valid(_gizmo_vinilo):
		return
	var parent := get_parent() as Node3D
	if not is_instance_valid(parent):
		return
	_gizmo_vinilo = Node3D.new()
	_gizmo_vinilo.name = "GizmoVinilo3D"
	_gizmo_vinilo.visible = false
	parent.add_child(_gizmo_vinilo)

	var crear_mat := func(col: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.render_priority = 20
		return m

	# --- 1. GRUPO MOVER (Anillo + Flechas conicas rojo/verde) ---
	_gizmo_grupo_mover = Node3D.new()
	_gizmo_vinilo.add_child(_gizmo_grupo_mover)

	var anillo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.17
	torus.outer_radius = 0.24
	anillo.mesh = torus
	anillo.rotation.x = PI * 0.5
	anillo.material_override = crear_mat.call(Color(0.95, 0.75, 0.20, 1.0))
	_gizmo_grupo_mover.add_child(anillo)

	var eje_x := MeshInstance3D.new()
	var box_x := BoxMesh.new()
	box_x.size = Vector3(0.68, 0.06, 0.06)
	eje_x.mesh = box_x
	eje_x.position = Vector3(0.34, 0.0, 0.0)
	eje_x.material_override = crear_mat.call(Color(0.95, 0.25, 0.25, 1.0))
	_gizmo_grupo_mover.add_child(eje_x)

	var punta_x := MeshInstance3D.new()
	var cono_x := CylinderMesh.new()
	cono_x.top_radius = 0.0
	cono_x.bottom_radius = 0.125
	cono_x.height = 0.22
	punta_x.mesh = cono_x
	punta_x.position = Vector3(0.72, 0.0, 0.0)
	punta_x.rotation.z = -PI * 0.5
	punta_x.material_override = crear_mat.call(Color(0.95, 0.25, 0.25, 1.0))
	_gizmo_grupo_mover.add_child(punta_x)

	var eje_y := MeshInstance3D.new()
	var box_y := BoxMesh.new()
	box_y.size = Vector3(0.06, 0.68, 0.06)
	eje_y.mesh = box_y
	eje_y.position = Vector3(0.0, 0.34, 0.0)
	eje_y.material_override = crear_mat.call(Color(0.25, 0.90, 0.45, 1.0))
	_gizmo_grupo_mover.add_child(eje_y)

	var punta_y := MeshInstance3D.new()
	var cono_y := CylinderMesh.new()
	cono_y.top_radius = 0.0
	cono_y.bottom_radius = 0.125
	cono_y.height = 0.22
	punta_y.mesh = cono_y
	punta_y.position = Vector3(0.0, 0.72, 0.0)
	punta_y.material_override = crear_mat.call(Color(0.25, 0.90, 0.45, 1.0))
	_gizmo_grupo_mover.add_child(punta_y)

	# --- 2. GRUPO ROTAR (Aro grande dorado + indicador) ---
	_gizmo_grupo_rotar = Node3D.new()
	_gizmo_grupo_rotar.visible = false
	_gizmo_vinilo.add_child(_gizmo_grupo_rotar)

	var aro_rot := MeshInstance3D.new()
	var torus_rot := TorusMesh.new()
	torus_rot.inner_radius = 0.48
	torus_rot.outer_radius = 0.56
	aro_rot.mesh = torus_rot
	aro_rot.rotation.x = PI * 0.5
	aro_rot.material_override = crear_mat.call(Color(0.95, 0.75, 0.20, 1.0))
	_gizmo_grupo_rotar.add_child(aro_rot)

	var manija_rot := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.12
	sph.height = 0.24
	manija_rot.mesh = sph
	manija_rot.position = Vector3(0.52, 0.0, 0.0)
	manija_rot.material_override = crear_mat.call(Color(0.25, 0.88, 0.95, 1.0))
	_gizmo_grupo_rotar.add_child(manija_rot)

	# --- 3. GRUPO ESCALAR (Ejes cyan/amarillo con cubos en puntas) ---
	_gizmo_grupo_escalar = Node3D.new()
	_gizmo_grupo_escalar.visible = false
	_gizmo_vinilo.add_child(_gizmo_grupo_escalar)

	var cubo_c := MeshInstance3D.new()
	var bm_c := BoxMesh.new()
	bm_c.size = Vector3(0.18, 0.18, 0.18)
	cubo_c.mesh = bm_c
	cubo_c.material_override = crear_mat.call(Color(0.95, 0.75, 0.20, 1.0))
	_gizmo_grupo_escalar.add_child(cubo_c)

	var sc_x := MeshInstance3D.new()
	sc_x.mesh = box_x
	sc_x.position = Vector3(0.34, 0.0, 0.0)
	sc_x.material_override = crear_mat.call(Color(0.20, 0.85, 0.95, 1.0))
	_gizmo_grupo_escalar.add_child(sc_x)

	var tip_x := MeshInstance3D.new()
	tip_x.mesh = bm_c
	tip_x.position = Vector3(0.71, 0.0, 0.0)
	tip_x.material_override = crear_mat.call(Color(0.20, 0.85, 0.95, 1.0))
	_gizmo_grupo_escalar.add_child(tip_x)

	var sc_y := MeshInstance3D.new()
	sc_y.mesh = box_y
	sc_y.position = Vector3(0.0, 0.34, 0.0)
	sc_y.material_override = crear_mat.call(Color(0.20, 0.85, 0.95, 1.0))
	_gizmo_grupo_escalar.add_child(sc_y)

	var tip_y := MeshInstance3D.new()
	tip_y.mesh = bm_c
	tip_y.position = Vector3(0.0, 0.71, 0.0)
	tip_y.material_override = crear_mat.call(Color(0.20, 0.85, 0.95, 1.0))
	_gizmo_grupo_escalar.add_child(tip_y)


func _obtener_marco_zona_vinilo(zone: String, bounds: AABB) -> Dictionary:
	var bmin := bounds.position
	var bsize := bounds.size
	var origin := bmin
	var u_vec := Vector3.RIGHT
	var v_vec := Vector3.DOWN
	var normal := Vector3.UP
	match zone:
		"LEFT":
			origin = Vector3(bmin.x - 0.04, bmin.y + bsize.y, bmin.z)
			u_vec = Vector3(0.0, 0.0, bsize.z)
			v_vec = Vector3(0.0, -bsize.y, 0.0)
			normal = Vector3.LEFT
		"RIGHT":
			origin = Vector3(bmin.x + bsize.x + 0.04, bmin.y + bsize.y, bmin.z + bsize.z)
			u_vec = Vector3(0.0, 0.0, -bsize.z)
			v_vec = Vector3(0.0, -bsize.y, 0.0)
			normal = Vector3.RIGHT
		"TOP":
			origin = Vector3(bmin.x, bmin.y + bsize.y + 0.04, bmin.z)
			u_vec = Vector3(bsize.x, 0.0, 0.0)
			v_vec = Vector3(0.0, 0.0, bsize.z)
			normal = Vector3.UP
		"FRONT":
			origin = Vector3(bmin.x, bmin.y + bsize.y, bmin.z - 0.04)
			u_vec = Vector3(bsize.x, 0.0, 0.0)
			v_vec = Vector3(0.0, -bsize.y, 0.0)
			normal = Vector3.FORWARD
		"REAR":
			origin = Vector3(bmin.x + bsize.x, bmin.y + bsize.y, bmin.z + bsize.z + 0.04)
			u_vec = Vector3(-bsize.x, 0.0, 0.0)
			v_vec = Vector3(0.0, -bsize.y, 0.0)
			normal = Vector3.BACK
	return {"origin": origin, "u": u_vec, "v": v_vec, "n": normal}


func _actualizar_pos_gizmo_vinilo(idx: int) -> void:
	var parent := get_parent() as Node3D
	if not is_instance_valid(parent) or idx < 0 or idx >= vinyl_layers.size():
		return
	_asegurar_gizmo_vinilo()
	var capa: Dictionary = vinyl_layers[idx]
	var bounds := _calcular_bounds_vehiculo(parent)
	var pn := _obtener_pos_normal_capa(capa, bounds)
	var pos_local: Vector3 = pn["pos"]
	var n_local: Vector3 = pn["normal"]
	_gizmo_vinilo.position = pos_local + n_local * 0.035

	var rot_deg := float(capa.get("rot", 0.0))
	var ejes := _construir_ejes_capa(n_local, rot_deg if _modo_gizmo_vinilo == "ESCALAR" else 0.0)
	_gizmo_vinilo.basis = Basis(ejes["right"], ejes["up"], ejes["normal"]).orthonormalized()
	if is_instance_valid(_gizmo_grupo_rotar):
		_gizmo_grupo_rotar.rotation.z = -deg_to_rad(rot_deg)
	_gizmo_vinilo.visible = true


func set_modo_gizmo_vinilo(modo: String) -> void:
	_modo_gizmo_vinilo = modo
	_asegurar_gizmo_vinilo()
	if is_instance_valid(_gizmo_grupo_mover): _gizmo_grupo_mover.visible = (modo == "MOVER")
	if is_instance_valid(_gizmo_grupo_rotar): _gizmo_grupo_rotar.visible = (modo == "ROTAR")
	if is_instance_valid(_gizmo_grupo_escalar): _gizmo_grupo_escalar.visible = (modo == "ESCALAR")


func mostrar_gizmo_vinilo(idx: int) -> void:
	_gizmo_capa_idx = idx
	if idx < 0 or idx >= vinyl_layers.size():
		ocultar_gizmo_vinilo()
		return
	set_modo_gizmo_vinilo(_modo_gizmo_vinilo)
	_actualizar_pos_gizmo_vinilo(idx)


func ocultar_gizmo_vinilo() -> void:
	_gizmo_capa_idx = -1
	if is_instance_valid(_gizmo_vinilo):
		_gizmo_vinilo.visible = false


func obtener_gizmo_vinilo() -> Node3D:
	if is_instance_valid(_gizmo_vinilo) and _gizmo_vinilo.visible:
		return _gizmo_vinilo
	return null


var _gizmo_eje_activo: String = "XY"


func _process(_delta: float) -> void:
	if is_instance_valid(_gizmo_vinilo) and _gizmo_vinilo.visible and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if is_instance_valid(cam):
			var dist := cam.global_position.distance_to(_gizmo_vinilo.global_position)
			var sc := clampf(dist * 0.24, 0.85, 5.0)
			_gizmo_vinilo.scale = Vector3.ONE * sc


func seleccionar_eje_gizmo_desde_pantalla(cam: Camera3D, pos_screen: Vector2) -> bool:
	_gizmo_eje_activo = "XY"
	if not is_instance_valid(cam) or not is_instance_valid(_gizmo_vinilo) or not _gizmo_vinilo.visible:
		return false
	if cam.is_position_behind(_gizmo_vinilo.global_position):
		return false
	var s0 := cam.unproject_position(_gizmo_vinilo.global_position)
	var d0 := pos_screen.distance_to(s0)
	if _modo_gizmo_vinilo == "ROTAR":
		var s_ring := cam.unproject_position(_gizmo_vinilo.to_global(Vector3(0.52, 0.0, 0.0)))
		var ring_r := s0.distance_to(s_ring)
		if d0 <= maxf(ring_r + 75.0, 165.0):
			_gizmo_eje_activo = "ROT"
			return true
		return false
	var sx_ini := cam.unproject_position(_gizmo_vinilo.to_global(Vector3(0.22, 0.0, 0.0)))
	var sx_fin := cam.unproject_position(_gizmo_vinilo.to_global(Vector3(0.84, 0.0, 0.0)))
	var sy_ini := cam.unproject_position(_gizmo_vinilo.to_global(Vector3(0.0, 0.22, 0.0)))
	var sy_fin := cam.unproject_position(_gizmo_vinilo.to_global(Vector3(0.0, 0.84, 0.0)))
	var dx := pos_screen.distance_to(Geometry2D.get_closest_point_to_segment(pos_screen, sx_ini, sx_fin))
	var dy := pos_screen.distance_to(Geometry2D.get_closest_point_to_segment(pos_screen, sy_ini, sy_fin))
	if d0 <= 68.0:
		_gizmo_eje_activo = "XY"
		return true
	if dx <= 68.0 and dx <= dy:
		_gizmo_eje_activo = "X"
		return true
	if dy <= 68.0 and dy < dx:
		_gizmo_eje_activo = "Y"
		return true
	if d0 <= 125.0:
		_gizmo_eje_activo = "XY"
		return true
	return false


func mover_vinilo_desde_pantalla(cam: Camera3D, delta_screen: Vector2, pos_screen: Vector2 = Vector2.ZERO) -> Dictionary:
	var parent := get_parent() as Node3D
	if not is_instance_valid(cam) or not is_instance_valid(parent) or _gizmo_capa_idx < 0 or _gizmo_capa_idx >= vinyl_layers.size():
		return {}
	var capa: Dictionary = vinyl_layers[_gizmo_capa_idx]
	var p0: Vector3 = _gizmo_vinilo.global_position
	var s0 := cam.unproject_position(p0)

	if _modo_gizmo_vinilo == "ROTAR":
		var r_vec := pos_screen - s0
		var d_ang := 0.0
		if r_vec.length() > 28.0:
			var tang := Vector2(-r_vec.y, r_vec.x).normalized()
			d_ang = delta_screen.dot(tang) * 0.55
		else:
			d_ang = delta_screen.x * 0.55
		var n_rot := wrapf(float(capa.get("rot", 0.0)) + d_ang, 0.0, 360.0)
		actualizar_capa_vinilo(_gizmo_capa_idx, {"rot": n_rot})
		return {"rot": n_rot}

	var g_x: Vector3 = _gizmo_vinilo.global_transform.basis.x.normalized()
	var g_y: Vector3 = _gizmo_vinilo.global_transform.basis.y.normalized()
	var sx_dir := cam.unproject_position(p0 + g_x * 0.25) - s0
	var sy_dir := cam.unproject_position(p0 + g_y * 0.25) - s0

	if _modo_gizmo_vinilo == "ESCALAR":
		var nsx := float(capa.get("scale_x", 0.65))
		var nsy := float(capa.get("scale_y", 0.65))
		if _gizmo_eje_activo == "X":
			var px_s := delta_screen.dot(sx_dir.normalized()) if sx_dir.length() > 1.0 else delta_screen.x
			nsx = clampf(nsx + px_s * 0.0055, 0.10, 4.0)
		elif _gizmo_eje_activo == "Y":
			var py_s := delta_screen.dot(sy_dir.normalized()) if sy_dir.length() > 1.0 else -delta_screen.y
			nsy = clampf(nsy + py_s * 0.0055, 0.10, 4.0)
		else:
			var d_esc := (delta_screen.x - delta_screen.y) * 0.005
			nsx = clampf(nsx + d_esc, 0.10, 4.0)
			nsy = clampf(nsy + d_esc, 0.10, 4.0)
		actualizar_capa_vinilo(_gizmo_capa_idx, {"scale_x": nsx, "scale_y": nsy})
		return {"scale_x": nsx, "scale_y": nsy}

	# MODO MOVER: Deslizamiento libre sobre la superficie 3D del vehiculo (vertical -> curva -> horizontal)
	if _gizmo_eje_activo == "XY" and parent.is_inside_tree():
		var space := parent.get_world_3d().direct_space_state
		if space:
			var ray_o := cam.project_ray_origin(pos_screen)
			var ray_d := cam.project_ray_normal(pos_screen)
			var qp := PhysicsRayQueryParameters3D.create(ray_o, ray_o + ray_d * 30.0)
			var hit := space.intersect_ray(qp)
			if not hit.is_empty() and (hit["collider"] == parent or parent.is_ancestor_of(hit["collider"])):
				var n_pos := parent.to_local(hit["position"])
				var n_nrm := (parent.global_transform.basis.inverse() * (hit["normal"] as Vector3)).normalized()
				actualizar_capa_vinilo(_gizmo_capa_idx, {
					"pos": [n_pos.x, n_pos.y, n_pos.z],
					"normal": [n_nrm.x, n_nrm.y, n_nrm.z],
				})
				return {"pos": n_pos}

	# Movimiento por eje bloqueado (flecha roja X o flecha verde Y) con re-proyeccion a la superficie
	var bounds := _calcular_bounds_vehiculo(parent)
	var pn := _obtener_pos_normal_capa(capa, bounds)
	var pos_l: Vector3 = pn["pos"]
	var nrm_l: Vector3 = pn["normal"]
	var inv_b := parent.global_transform.basis.inverse()
	var lx := (inv_b * g_x).normalized()
	var ly := (inv_b * g_y).normalized()
	var dx := (delta_screen.dot(sx_dir.normalized()) * 0.005) if (_gizmo_eje_activo != "Y" and sx_dir.length() > 1.0) else 0.0
	var dy := (delta_screen.dot(sy_dir.normalized()) * 0.005) if (_gizmo_eje_activo != "X" and sy_dir.length() > 1.0) else 0.0
	pos_l += lx * dx + ly * dy
	if parent.is_inside_tree():
		var space := parent.get_world_3d().direct_space_state
		if space:
			var qp := PhysicsRayQueryParameters3D.create(parent.to_global(pos_l + nrm_l * 0.5), parent.to_global(pos_l - nrm_l * 0.8))
			var hit := space.intersect_ray(qp)
			if not hit.is_empty() and (hit["collider"] == parent or parent.is_ancestor_of(hit["collider"])):
				pos_l = parent.to_local(hit["position"])
				nrm_l = (inv_b * (hit["normal"] as Vector3)).normalized()
	actualizar_capa_vinilo(_gizmo_capa_idx, {
		"pos": [pos_l.x, pos_l.y, pos_l.z],
		"normal": [nrm_l.x, nrm_l.y, nrm_l.z],
	})
	return {"pos": pos_l}

# Wrappers y utilidades para compatibilidad con la UI
func aplicar_pintura(color: Color, metallic: float=0.0, roughness: float=0.5, specular: float=0.5) -> void:
	color_actual = color
	metallic_actual = metallic
	roughness_actual = roughness
	specular_actual = specular
	aplicar_color_slot(0, color, metallic, roughness, specular)

func aplicar_pintura_secundaria(color: Color, metallic: float=0.0, roughness: float=0.5, specular: float=0.5) -> void:
	color_sec_actual = color
	metallic_sec_actual = metallic
	roughness_sec_actual = roughness
	specular_sec_actual = specular
	aplicar_color_slot(1, color, metallic, roughness, specular)

func aplicar_vidrios(color: Color, opacity: float) -> void:
	glass_color_actual = color
	glass_opacity_actual = opacity
	var parent = get_parent()
	if parent:
		_apply_glass_recursively(parent, color, opacity)

func _apply_glass_recursively(nodo: Node, color: Color, opacity: float) -> void:
	if nodo is MeshInstance3D:
		var n_name = nodo.name.to_lower()
		if "glass" in n_name or "vidrio" in n_name or "windshield" in n_name or "window" in n_name or "cristal" in n_name or "ventana" in n_name:
			var alpha_polarizado := lerpf(0.22, 0.95, clampf(opacity, 0.0, 1.0))
			if nodo.material_override != null:
				var mat_ov = nodo.material_override
				if not mat_ov.has_meta("_custom_dup"):
					mat_ov = mat_ov.duplicate()
					mat_ov.set_meta("_custom_dup", true)
					nodo.material_override = mat_ov
				_aplicar_parametros_vidrio_material(mat_ov, color, alpha_polarizado)
			else:
				for i in range(nodo.get_surface_override_material_count()):
					var mat = nodo.get_surface_override_material(i)
					if not mat and nodo.mesh:
						mat = nodo.get_active_material(i)
					if mat:
						if not mat.has_meta("_custom_dup"):
							mat = mat.duplicate()
							mat.set_meta("_custom_dup", true)
							nodo.set_surface_override_material(i, mat)
						_aplicar_parametros_vidrio_material(mat, color, alpha_polarizado)
	for hijo in nodo.get_children():
		_apply_glass_recursively(hijo, color, opacity)

func _aplicar_parametros_vidrio_material(mat: Material, color: Color, alpha_val: float) -> void:
	var c := color
	c.a = alpha_val
	if mat is StandardMaterial3D:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = c
		mat.metallic = 0.0
		mat.roughness = 0.04
	elif mat is ShaderMaterial:
		if mat.get_shader_parameter("base_color") != null:
			mat.set_shader_parameter("base_color", c)
			if mat.get_shader_parameter("metallic") != null:
				mat.set_shader_parameter("metallic", 0.0)
		elif mat.get_shader_parameter("tint_color") != null:
			mat.set_shader_parameter("tint_color", c)
		elif mat.get_shader_parameter("albedo") != null:
			mat.set_shader_parameter("albedo", c)

func aplicar_color_rines(color: Color, metallic: float, roughness: float) -> void:
	rims_color_actual = color
	rims_metallic_actual = metallic
	rims_roughness_actual = roughness
	var parent = get_parent()
	if not parent:
		return
	if parent.has_method("aplicar_color_rines"):
		parent.call("aplicar_color_rines", color, metallic, roughness)
	var encontro_ruedas_top := false
	for hijo in parent.get_children():
		if hijo.name in ["ControladorLlantas", "controlador_llantas", "Ruedas"]:
			encontro_ruedas_top = true
			for llanta in hijo.get_children():
				if llanta.has_method("aplicar_color_rin"):
					llanta.aplicar_color_rin(color, metallic, roughness)
				else:
					_apply_color_to_node_meshes(llanta, color, metallic, roughness, llanta)
	if not encontro_ruedas_top:
		var pn_scr := preload("res://codigo/entidades/vehiculo/PersonalizadorNeumaticos.gd")
		pn_scr.aplicar_color_rines_universal(parent, color, metallic, roughness)

func _es_nodo_neumatico(node: Node, raiz_llanta: Node) -> bool:
	var curr: Node = node
	while curr != null and curr != raiz_llanta:
		var n_low := String(curr.name).to_lower()
		for kw in ["neumatico", "tire", "caucho", "rubber", "goma", "tread"]:
			if kw in n_low:
				return true
		if n_low == "n1" or n_low == "n2":
			return true
		curr = curr.get_parent()
	return false

func _es_material_neumatico(mat: Material, node: Node) -> bool:
	if not mat:
		return true
	if mat.has_meta("_es_material_rin"):
		return false
	var m_name := mat.resource_name.to_lower() if mat.resource_name != null else ""
	var m_path := mat.resource_path.to_lower() if mat.resource_path != null else ""
	for kw in ["tire", "rubber", "caucho", "neumatico", "goma", "tread", "llanta"]:
		if kw in m_name or kw in m_path:
			return true
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if std.albedo_texture:
			var tex_path := std.albedo_texture.resource_path.to_lower() if std.albedo_texture.resource_path != null else ""
			for kw in ["negro", "black", "tire", "rubber", "caucho", "neumatico", "goma", "tread"]:
				if kw in tex_path:
					return true
		var es_nombre_metal := false
		for kw_m in ["rin", "rim", "cromo", "chrome", "cromado", "metal", "aluminio", "alloy", "steel", "plata", "silver"]:
			if kw_m in m_name or kw_m in m_path:
				es_nombre_metal = true
				break
		if not es_nombre_metal and std.metallic < 0.15 and std.roughness >= 0.7:
			# Material opaco/mate no metálico (típico de caucho/neumático o textura base de llanta)
			var n_low := String(node.name).to_lower()
			if not ("rin" in n_low or "rim" in n_low or "aro" in n_low or "copa" in n_low):
				return true
	return false

func _aplicar_propiedades_material_rin(mat: Material, color: Color, metallic: float, roughness: float) -> Material:
	var target := mat
	if not target.has_meta("_es_material_rin"):
		target = target.duplicate()
		target.set_meta("_es_material_rin", true)
	if target is StandardMaterial3D:
		var std := target as StandardMaterial3D
		std.albedo_color = color
		std.metallic = metallic
		std.roughness = roughness
	elif target is ShaderMaterial:
		var sm := target as ShaderMaterial
		if sm.get_shader_parameter("color_cromo") != null:
			sm.set_shader_parameter("color_cromo", color)
		if sm.get_shader_parameter("tinte_borde") != null:
			sm.set_shader_parameter("tinte_borde", color.lightened(0.25))
		if sm.get_shader_parameter("metalico") != null:
			sm.set_shader_parameter("metalico", metallic)
		if sm.get_shader_parameter("rugosidad_base") != null:
			sm.set_shader_parameter("rugosidad_base", clampf(roughness * 0.35, 0.01, 0.3))
		if sm.get_shader_parameter("albedo") != null:
			sm.set_shader_parameter("albedo", color)
		if sm.get_shader_parameter("metallic") != null:
			sm.set_shader_parameter("metallic", metallic)
		if sm.get_shader_parameter("roughness") != null:
			sm.set_shader_parameter("roughness", roughness)
	return target

func _apply_color_to_node_meshes(node: Node, color: Color, metallic: float, roughness: float, raiz_llanta: Node = null) -> void:
	if raiz_llanta == null:
		raiz_llanta = node
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if not _es_nodo_neumatico(mi, raiz_llanta):
			if mi.material_override:
				if not _es_material_neumatico(mi.material_override, mi):
					mi.material_override = _aplicar_propiedades_material_rin(mi.material_override, color, metallic, roughness)
			else:
				var surf_count := mi.mesh.get_surface_count() if mi.mesh else mi.get_surface_override_material_count()
				for i in range(surf_count):
					var mat = mi.get_surface_override_material(i)
					if not mat and mi.mesh:
						mat = mi.get_active_material(i)
					if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
						if not _es_material_neumatico(mat, mi):
							var mat_nuevo := _aplicar_propiedades_material_rin(mat, color, metallic, roughness)
							mi.set_surface_override_material(i, mat_nuevo)
	for c in node.get_children():
		_apply_color_to_node_meshes(c, color, metallic, roughness, raiz_llanta)

func _obtener_opciones_variante(tabla: Array) -> Array:
	var disponibles: Array = []
	var parent := get_parent()
	if not parent:
		return disponibles
	var hay_mallas := false
	for opc in tabla:
		for nom in opc.get("nodos", []):
			if parent.find_child(str(nom), true, false) != null:
				hay_mallas = true
				break
		if hay_mallas:
			break
	if not hay_mallas:
		return disponibles
	for opc in tabla:
		if opc.get("sin_malla", false):
			disponibles.append(opc)
			continue
		for nom in opc.get("nodos", []):
			if parent.find_child(str(nom), true, false) != null:
				disponibles.append(opc)
				break
	return disponibles

func _buscar_nodo_vehiculo(nombre: String) -> Node3D:
	var parent := get_parent()
	if not parent:
		return null
	return parent.find_child(nombre, true, false) as Node3D

func _aplicar_variante_nodos(tabla: Array, id_solicitado: String) -> String:
	var elegido := id_solicitado if not id_solicitado.is_empty() else "original"
	var parent := get_parent()
	if not parent:
		return elegido
	var encontrado := false
	var nodos_activos: Array = []
	for opc in tabla:
		if str(opc.get("id", "")) == elegido:
			encontrado = true
			nodos_activos = opc.get("nodos", [])
			break
	if not encontrado and not tabla.is_empty():
		for opc in tabla:
			if str(opc.get("id", "")) == "original":
				encontrado = true
				elegido = "original"
				nodos_activos = opc.get("nodos", [])
				break
		if not encontrado:
			elegido = str(tabla[0].get("id", "original"))
			nodos_activos = tabla[0].get("nodos", [])
	for opc in tabla:
		for nom in opc.get("nodos", []):
			var nodo := parent.find_child(str(nom), true, false) as Node3D
			if nodo:
				nodo.visible = (str(nom) in nodos_activos)
	return elegido

func obtener_opciones_bomper_delantero() -> Array:
	return _obtener_opciones_variante(BOMPER_DELANTERO_OPCIONES)

func obtener_punto_bomper_delantero() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Bomper_Delantero")

func aplicar_bomper_delantero(bomper_id: String) -> void:
	bomper_delantero_id = _aplicar_variante_nodos(BOMPER_DELANTERO_OPCIONES, bomper_id)

func obtener_opciones_bomper_trasero() -> Array:
	return _obtener_opciones_variante(BOMPER_TRASERO_OPCIONES)

func obtener_punto_bomper_trasero() -> Node3D:
	# En Ken T800 Grua no se permite modificar el parachoques trasero (lleva underlift/torre de grúa)
	if tiene_grua_atlas():
		return null
	return _buscar_nodo_vehiculo("Punto_Bomper_Trasero")

func aplicar_bomper_trasero(bomper_id: String) -> void:
	if tiene_grua_atlas():
		bomper_trasero_id = "original"
		return
	bomper_trasero_id = _aplicar_variante_nodos(BOMPER_TRASERO_OPCIONES, bomper_id)

func obtener_opciones_exosto() -> Array:
	return _obtener_opciones_variante(EXOSTO_OPCIONES)

func obtener_punto_exosto_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Exostos_Izq")

func obtener_punto_exosto_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Exostos_Der")

func aplicar_exosto(eid: String) -> void:
	exosto_id = _aplicar_variante_nodos(EXOSTO_OPCIONES, eid)

func obtener_opciones_parrilla_delantera() -> Array:
	return _obtener_opciones_variante(PARRILLA_DELANTERA_OPCIONES)

func obtener_punto_parrilla_delantera() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Parrilla_Delantera")

func aplicar_parrilla_delantera(pid: String) -> void:
	parrilla_delantera_id = _aplicar_variante_nodos(PARRILLA_DELANTERA_OPCIONES, pid)

func obtener_opciones_tanque() -> Array:
	return _obtener_opciones_variante(TANQUE_OPCIONES)

func obtener_punto_tanque_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Tanque_Izq")

func obtener_punto_tanque_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Tanque_Der")

func aplicar_tanque(tid: String) -> void:
	tanque_id = _aplicar_variante_nodos(TANQUE_OPCIONES, tid)

func obtener_opciones_escalera() -> Array:
	return _obtener_opciones_variante(ESCALERA_OPCIONES)

func obtener_punto_escalera_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Escalera_Izq")

func obtener_punto_escalera_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Escalera_Der")

func aplicar_escalera(eid: String) -> void:
	escalera_id = _aplicar_variante_nodos(ESCALERA_OPCIONES, eid)

func obtener_opciones_filtro_aire() -> Array:
	return _obtener_opciones_variante(FILTRO_AIRE_OPCIONES)

func obtener_punto_filtro_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Filtro_Izq")

func obtener_punto_filtro_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Filtro_Der")

func aplicar_filtro_aire(fid: String) -> void:
	filtro_aire_id = _aplicar_variante_nodos(FILTRO_AIRE_OPCIONES, fid)

func obtener_opciones_parrilla_techo() -> Array:
	return _obtener_opciones_variante(PARRILLA_TECHO_OPCIONES)

func obtener_punto_parrilla_techo() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Techo")

func aplicar_parrilla_techo(pid: String) -> void:
	parrilla_techo_id = _aplicar_variante_nodos(PARRILLA_TECHO_OPCIONES, pid)

func obtener_opciones_bodykit_lateral() -> Array:
	return _obtener_opciones_variante(BODYKIT_LATERAL_OPCIONES)

func obtener_punto_bodykit_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Bodykit_Izq")

func obtener_punto_bodykit_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Bodykit_Der")

func aplicar_bodykit_lateral(bid: String) -> void:
	bodykit_lateral_id = _aplicar_variante_nodos(BODYKIT_LATERAL_OPCIONES, bid)

func obtener_opciones_rejillas_laterales() -> Array:
	return _obtener_opciones_variante(REJILLAS_LATERALES_OPCIONES)

func obtener_punto_rejillas_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Rejillas_Izq")

func obtener_punto_rejillas_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Rejillas_Der")

func aplicar_rejillas_laterales(rid: String) -> void:
	rejillas_laterales_id = _aplicar_variante_nodos(REJILLAS_LATERALES_OPCIONES, rid)

func obtener_opciones_espejos() -> Array:
	return _obtener_opciones_variante(ESPEJOS_OPCIONES)

func obtener_punto_espejos_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Espejos_Izq")

func obtener_punto_espejos_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Espejos_Der")

func aplicar_espejos(eid: String) -> void:
	espejos_id = _aplicar_variante_nodos(ESPEJOS_OPCIONES, eid)

func obtener_opciones_aleron() -> Array:
	return _obtener_opciones_variante(ALERON_OPCIONES)

func obtener_punto_aleron_trasero() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Aleron_Trasero")

func aplicar_aleron(aid: String) -> void:
	aleron_id = _aplicar_variante_nodos(ALERON_OPCIONES, aid)

func obtener_opciones_visera() -> Array:
	return _obtener_opciones_variante(VISERA_OPCIONES)

func obtener_punto_visera() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Visera")

func aplicar_visera(vid: String) -> void:
	visera_id = _aplicar_variante_nodos(VISERA_OPCIONES, vid)

func obtener_opciones_snorkel() -> Array:
	return _obtener_opciones_variante(SNORKEL_OPCIONES)

func obtener_punto_snorkel() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Snorkel")

func aplicar_snorkel(sid: String) -> void:
	snorkel_id = _aplicar_variante_nodos(SNORKEL_OPCIONES, sid)

func aplicar_rines(modelo: String) -> void:
	modelo_rines = modelo
	var parent = get_parent()
	if not parent:
		return
	if parent.has_method("aplicar_tipo_ruedas"):
		parent.call("aplicar_tipo_ruedas", modelo)
	for hijo in parent.get_children():
		if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
			if hijo.has_method("aplicar_modelo_rines"):
				hijo.call("aplicar_modelo_rines", modelo)
			else:
				for llanta in hijo.get_children():
					if "modelo" in llanta:
						llanta.set("modelo", modelo)
					if llanta.has_method("_update_rin_model"):
						llanta.call("_update_rin_model", modelo)


func resaltar_slot(slot_idx: int, taller: Node = null, duracion: float = 0.8, pulses: int = 2) -> void:
	# Resalta y hace parpadear las mallas que corresponden al canal/slot indicado.
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return
	var mat = materiales_detectados[slot_idx]
	var lista = meshes_materiales_mapeo.get(mat, [])
	if lista.size() == 0:
		return

	# Intentar enfocar con la referencia al Taller si fue provista
	var target_entry = lista[0]
	var target_mesh = target_entry.get("mesh")
	if target_mesh and is_instance_valid(target_mesh) and taller and is_instance_valid(taller):
		if taller.has_method("enfocar_nodo"):
			var dist = 3.0
			if target_mesh.mesh:
				var aabb = target_mesh.mesh.get_aabb()
				dist = max(2.0, aabb.size.length() * 0.8)
			taller.call("enfocar_nodo", target_mesh, dist, -45.0, -15.0, Vector3.ZERO)
		else:
			if "target_pivot_pos" in taller:
				taller.target_pivot_pos = target_mesh.global_position
				if "target_distance" in taller:
					taller.target_distance = 3.0

	# Ejecutar parpadeo sobre las entradas (mesh + index)
	_blink_meshes(lista, Color(1.0, 0.9, 0.25, 1.0), duracion, pulses)

func seleccionar_mesh(mesh: MeshInstance3D, taller: Node = null, duracion: float = 0.8, pulses: int = 2) -> void:
	# Busca el slot/material asociado a la malla y lo selecciona (notifica UI)
	if not mesh or not is_instance_valid(mesh):
		return
	for i in range(materiales_detectados.size()):
		var mat = materiales_detectados[i]
		var lista = meshes_materiales_mapeo.get(mat, [])
		for entry in lista:
			if entry.get("mesh") == mesh:
				# seleccionar y notificar
				resaltar_slot(i, taller, duracion, pulses)
				emit_signal("mesh_selected", i)
				return

func _blink_meshes(entries: Array, highlight: Color, duracion: float, pulses: int = 2) -> void:
	# Parpadea creando overrides temporales de material (no modifica recursos compartidos)
	var backups := []
	for entry in entries:
		var mesh = entry.get("mesh")
		var index = entry.get("index")
		if not mesh or not is_instance_valid(mesh):
			continue
		var original = null
		if index == -1:
			original = mesh.material_override
		else:
			original = mesh.get_surface_override_material(index)
		backups.append({"mesh": mesh, "index": index, "original": original})

	var step = max(0.02, duracion / float(max(1, pulses) * 2))
	for i in range(pulses):
		# Aplicar highlight (material duplicado)
		for b in backups:
			var mesh = b.mesh
			var index = b.index
			var orig = b.original
			var dup = null
			if orig:
				dup = orig.duplicate()
			else:
				dup = StandardMaterial3D.new()
			if dup is StandardMaterial3D:
				dup.albedo_color = highlight
				dup.roughness = 0.1
				dup.metallic = 0.95
			elif dup is ShaderMaterial:
				if dup.get_shader_parameter("albedo") != null:
					dup.set_shader_parameter("albedo", highlight)
			if index == -1:
				mesh.material_override = dup
			else:
				mesh.set_surface_override_material(index, dup)

		await get_tree().create_timer(step).timeout

		# Restaurar originales
		for b in backups:
			var mesh = b.mesh
			var index = b.index
			var orig = b.original
			if index == -1:
				mesh.material_override = orig
			else:
				mesh.set_surface_override_material(index, orig)

		await get_tree().create_timer(step).timeout

# ═══════════════════════════════════════════════════════════════════════
# Métodos avanzados para Personalización por Objetos e Isolation X-Ray
# ═══════════════════════════════════════════════════════════════════════

func detectar_meshes_personalizables() -> void:
	meshes_detectados.clear()
	var parent = get_parent()
	if parent:
		_detectar_meshes_recursivo(parent)

func _detectar_meshes_recursivo(nodo: Node) -> void:
	if not nodo:
		return
	if nodo.name.to_lower() == "excluir":
		return
	if nodo is MeshInstance3D:
		var n_name = nodo.name.to_lower()
		var parent_name = nodo.get_parent().name.to_lower() if nodo.get_parent() else ""
		var es_excluido := false
		for kw in ["llanta", "wheel", "rin", "tire", "rubber", "caucho", "vidrio", "cristal", "glass", "windshield", "window", "placa", "plate", "luz", "luces", "stop", "dir_", "faro", "light", "motor", "caja_motor", "rejilla", "pedales", "palancas", "neon", "asiento", "tablero", "consola", "piso_interior", "techo_interior", "volante", "limpiaparabrisas", "antena", "dynhyd", "dyncable", "dynboom", "grua_cil_", "grua_cable_", "grua_cables_estaticos", "grua_manguera_", "grua_pasador_", "grua_tuberia_", "grua_abrazadera_", "grua_rodillo_", "grua_guia_", "grua_seguro_", "grua_polea_", "grua_pasteca_rueda", "grua_pluma_placa_lat", "grua_eje_pivote", "grua_cabeza_transversal", "grua_estab_garra", "grua_estab_zapata", "grua_underlift_cil_", "grua_underlift_pivote", "grua_cuna_"]:
			if kw in n_name:
				es_excluido = true
				break
		if es_excluido or "llanta" in parent_name or "wheel" in parent_name or "rin" in parent_name or "controlador" in parent_name:
			pass
		else:
			var mats = obtener_materiales_de_mesh(nodo)
			if mats.size() > 0:
				meshes_detectados.append(nodo)
	for hijo in nodo.get_children():
		_detectar_meshes_recursivo(hijo)

func _es_material_no_pintable_en_pieza(mat: Material) -> bool:
	if not mat:
		return true
	var m_name := mat.resource_name.to_lower() if mat.resource_name != null else ""
	var m_path := mat.resource_path.to_lower() if mat.resource_path != null else ""
	var s_path := ""
	if mat is ShaderMaterial and mat.shader and mat.shader.resource_path != null:
		s_path = mat.shader.resource_path.to_lower()
	for kw in ["cristal", "glass", "vidrio", "luces", "lights", "tire", "rubber", "caucho", "neumatico"]:
		if kw in m_name or kw in m_path or kw in s_path:
			return true
	return false


func obtener_materiales_de_mesh(mesh: MeshInstance3D) -> Array:
	var result = []
	if not mesh or not is_instance_valid(mesh):
		return result
		
	var ya_agregados = []
	
	if mesh.material_override and (mesh.material_override is StandardMaterial3D or mesh.material_override is ShaderMaterial):
		var mat = mesh.material_override
		if not _es_material_no_pintable_en_pieza(mat):
			result.append({"surface_idx": -1, "material": mat})
			ya_agregados.append(mat)
		
	for i in range(mesh.get_surface_override_material_count()):
		var mat = mesh.get_surface_override_material(i)
		if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
			if not mat in ya_agregados and not _es_material_no_pintable_en_pieza(mat):
				result.append({"surface_idx": i, "material": mat})
				ya_agregados.append(mat)
				
	if mesh.mesh:
		for i in range(mesh.mesh.get_surface_count()):
			var override_exists = false
			for entry in result:
				if entry["surface_idx"] == i or entry["surface_idx"] == -1:
					override_exists = true
					break
			if not override_exists:
				var mat = mesh.get_active_material(i)
				if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
					if not mat in ya_agregados and not _es_material_no_pintable_en_pieza(mat):
						result.append({"surface_idx": i, "material": mat})
						ya_agregados.append(mat)
	return result

var xray_material: StandardMaterial3D = null
var xray_backups: Dictionary = {}

func _obtener_material_xray() -> StandardMaterial3D:
	if not xray_material:
		xray_material = StandardMaterial3D.new()
		xray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		xray_material.albedo_color = Color(0.3, 0.4, 0.5, 0.15)
		xray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return xray_material

func activar_xray_para_mesh(mesh_seleccionado: MeshInstance3D) -> void:
	desactivar_xray()
	var parent := get_parent()
	if not parent:
		return
	var xray_mat = _obtener_material_xray()
	for n in parent.find_children("*", "MeshInstance3D", true, false):
		var mesh := n as MeshInstance3D
		if not is_instance_valid(mesh) or mesh == mesh_seleccionado or mesh.name == "NeonUnderglowPlane":
			continue
		xray_backups[mesh] = mesh.material_override
		mesh.material_override = xray_mat

func desactivar_xray() -> void:
	for mesh in xray_backups.keys():
		if is_instance_valid(mesh):
			mesh.material_override = xray_backups[mesh]
	xray_backups.clear()

func aplicar_color_a_mesh_material(mesh: MeshInstance3D, surface_idx: int, color: Color, metallic: float, roughness: float, specular: float) -> Material:
	if not is_instance_valid(mesh):
		return null
	var mat_original: Material = null
	if surface_idx == -1:
		mat_original = mesh.material_override
		if not mat_original:
			var mats = obtener_materiales_de_mesh(mesh)
			if mats.size() > 0:
				mat_original = mats[0]["material"]
				surface_idx = mats[0]["surface_idx"]
	else:
		mat_original = mesh.get_surface_override_material(surface_idx)
		if not mat_original and mesh.mesh:
			mat_original = mesh.get_active_material(surface_idx)
			
	if not mat_original:
		return null
		
	if mat_original == xray_material:
		var backup = xray_backups.get(mesh)
		if backup:
			mat_original = backup
		else:
			return null
			
	var mat_actual = mat_original
	if not mat_original.has_meta("_custom_dup"):
		mat_actual = mat_original.duplicate()
		mat_actual.set_meta("_custom_dup", true)
		_asignar_material_a_mesh(mesh, surface_idx, mat_actual)
		if surface_idx >= 0 and mesh.mesh:
			for si in range(mesh.mesh.get_surface_count()):
				if si == surface_idx:
					continue
				var m_si = mesh.get_surface_override_material(si)
				if not m_si:
					m_si = mesh.get_active_material(si)
				if m_si == mat_original:
					_asignar_material_a_mesh(mesh, si, mat_actual)
			
	if mat_actual is StandardMaterial3D:
		# Conservar albedo_texture para NO borrar detalles, láminas diamantadas ni calcomanías al cambiar de color
		mat_actual.albedo_color = color
		mat_actual.metallic = metallic
		mat_actual.roughness = roughness
		mat_actual.metallic_specular = specular
	elif mat_actual is ShaderMaterial:
		var uniform_names: Array = []
		if mat_actual.shader:
			for u in mat_actual.shader.get_shader_uniform_list():
				uniform_names.append(u.get("name", ""))
		# Si es el shader atlas de la grúa, activar inmediatamente la máscara de pintura custom
		if "use_custom_paint" in uniform_names:
			mat_actual.set_shader_parameter("use_custom_paint", 1.0)
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color", "color_cromo"]:
			if param in uniform_names or mat_actual.get_shader_parameter(param) != null:
				mat_actual.set_shader_parameter(param, color)
				break
		for p_met in ["metallic", "paint_metallic", "metalico"]:
			if p_met in uniform_names or mat_actual.get_shader_parameter(p_met) != null:
				mat_actual.set_shader_parameter(p_met, metallic)
				break
		for p_rgh in ["roughness", "paint_roughness", "rugosidad_base"]:
			if p_rgh in uniform_names or mat_actual.get_shader_parameter(p_rgh) != null:
				mat_actual.set_shader_parameter(p_rgh, roughness)
				break
		for p_spc in ["especular", "paint_specular", "specular"]:
			if p_spc in uniform_names or mat_actual.get_shader_parameter(p_spc) != null:
				mat_actual.set_shader_parameter(p_spc, specular)
				break
			
	_registrar_material_mesh(mesh, surface_idx, mat_original, mat_actual)

	var mat_idx = materiales_detectados.find(mat_actual)
	if mat_idx == 0:
		color_actual = color
		metallic_actual = metallic
		roughness_actual = roughness
		specular_actual = specular

	return mat_actual

func _asignar_material_a_mesh(mesh: MeshInstance3D, surface_idx: int, mat: Material) -> void:
	if surface_idx == -1:
		mesh.material_override = mat
	else:
		mesh.set_surface_override_material(surface_idx, mat)

func _registrar_material_mesh(mesh: MeshInstance3D, surface_idx: int, mat_anterior: Material, mat_nuevo: Material) -> void:
	if mesh in xray_backups and surface_idx == -1:
		xray_backups[mesh] = mat_nuevo
	var mat_idx := materiales_detectados.find(mat_anterior)
	if mat_idx != -1:
		materiales_detectados[mat_idx] = mat_nuevo
	elif not materiales_detectados.has(mat_nuevo):
		materiales_detectados.append(mat_nuevo)
	if not meshes_materiales_mapeo.has(mat_nuevo):
		meshes_materiales_mapeo[mat_nuevo] = []
	for entry in meshes_materiales_mapeo[mat_nuevo]:
		if entry["mesh"] == mesh and entry["index"] == surface_idx:
			return
	meshes_materiales_mapeo[mat_nuevo].append({"mesh": mesh, "index": surface_idx})

func aplicar_cromado_a_mesh_material(mesh: MeshInstance3D, surface_idx: int) -> Material:
	if not is_instance_valid(mesh) or not ResourceLoader.exists(MATERIAL_CROMO_PATH):
		return null
	var mat_anterior: Material = mesh.material_override if surface_idx == -1 else (mesh.get_surface_override_material(surface_idx) if mesh.get_surface_override_material(surface_idx) else (mesh.get_active_material(surface_idx) if mesh.mesh else null))
	var base_cromo := load(MATERIAL_CROMO_PATH) as Material
	if not base_cromo:
		return null
	var mat_cromo := base_cromo.duplicate() as Material
	_asignar_material_a_mesh(mesh, surface_idx, mat_cromo)
	_registrar_material_mesh(mesh, surface_idx, mat_anterior, mat_cromo)
	return mat_cromo

func quitar_cromado_a_mesh_material(mesh: MeshInstance3D, surface_idx: int, color: Color, metallic: float = 0.25, roughness: float = 0.20, specular: float = 0.50) -> Material:
	if not is_instance_valid(mesh):
		return null
	var mat_anterior: Material = mesh.material_override if surface_idx == -1 else (mesh.get_surface_override_material(surface_idx) if mesh.get_surface_override_material(surface_idx) else (mesh.get_active_material(surface_idx) if mesh.mesh else null))
	var mat_std := StandardMaterial3D.new()
	mat_std.albedo_color = color
	mat_std.metallic = metallic
	mat_std.roughness = roughness
	mat_std.metallic_specular = specular
	_asignar_material_a_mesh(mesh, surface_idx, mat_std)
	_registrar_material_mesh(mesh, surface_idx, mat_anterior, mat_std)
	return mat_std
