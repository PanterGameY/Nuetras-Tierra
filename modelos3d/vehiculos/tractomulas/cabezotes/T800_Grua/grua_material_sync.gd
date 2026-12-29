@tool
extends Node

## Sincroniza el material del modulo trasero Grua_* con Carroceria.tres
## tanto en el editor como en tiempo de juego (solo pinta el cuadrante de carroceria del atlas).

const MAT_GRUA_PATH := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Grua/grua_atlas_carroceria.tres"
const MAT_CARROCERIA_PATH := "res://materiales/Vehiculos/Carroceria.tres"
const MAT_CROMO_PATH := "res://modelos3d/vehiculos/materiales/cromo.tres"

var _mat_grua: ShaderMaterial = null
var _mat_carroceria: ShaderMaterial = null
var _ultimo_color: Color = Color(-1, -1, -1, -1)
var _timer_sync: float = 0.0


func _ready() -> void:
	_aplicar_material_grua()
	_sincronizar_color_desde_carroceria(true)
	if _es_modo_escaparate():
		set_process(false)


func _es_modo_escaparate() -> bool:
	var n: Node = get_parent()
	while n != null:
		var nm: String = String(n.name)
		if nm == "Bodega" or nm == "SubViewport2" or nm == "MainMenuModerno" or nm == "GarajeBodega" or nm == "MenuPersonalizacion":
			return true
		n = n.get_parent()
	return false


func _process(delta: float) -> void:
	_timer_sync += delta
	if _timer_sync >= 0.35:
		_timer_sync = 0.0
		_sincronizar_color_desde_carroceria(false)


func _aplicar_material_grua() -> void:
	var raiz := get_parent()
	if not raiz:
		return
	if ResourceLoader.exists(MAT_GRUA_PATH):
		var base := load(MAT_GRUA_PATH) as ShaderMaterial
		if base:
			_mat_grua = base if Engine.is_editor_hint() else base.duplicate() as ShaderMaterial
	if ResourceLoader.exists(MAT_CARROCERIA_PATH):
		_mat_carroceria = load(MAT_CARROCERIA_PATH) as ShaderMaterial
	if not _mat_grua:
		return
	var mat_cromo: Material = load(MAT_CROMO_PATH) as Material if ResourceLoader.exists(MAT_CROMO_PATH) else null
	var camion := raiz.get_node_or_null("T800_Camion")
	var buscar_en: Node = camion if camion else raiz
	for ch in buscar_en.get_children():
		if ch is MeshInstance3D:
			var nm := String(ch.name)
			if nm.begins_with("Grua_Bisel_Cromo_"):
				if mat_cromo:
					(ch as MeshInstance3D).material_override = mat_cromo
			elif nm.begins_with("Grua_"):
				(ch as MeshInstance3D).material_override = _mat_grua


func _obtener_material_cabina_activo() -> ShaderMaterial:
	var raiz := get_parent()
	if raiz:
		var capo := raiz.find_child("Capo", true, false) as MeshInstance3D
		if capo:
			if capo.material_override is ShaderMaterial:
				return capo.material_override as ShaderMaterial
			if capo.mesh and capo.mesh.get_surface_count() > 0:
				var sm := capo.get_surface_override_material(0)
				if sm is ShaderMaterial:
					return sm as ShaderMaterial
	return _mat_carroceria


func _sincronizar_color_desde_carroceria(forzar: bool) -> void:
	if not is_instance_valid(_mat_grua):
		return
	var ref := _obtener_material_cabina_activo()
	if not is_instance_valid(ref):
		return
	var col_v = ref.get_shader_parameter("base_color")
	if not (col_v is Color):
		return
	var col := col_v as Color
	if not forzar and col.is_equal_approx(_ultimo_color):
		return
	_ultimo_color = col
	_mat_grua.set_shader_parameter("base_color", col)
	var met = ref.get_shader_parameter("metallic")
	if met != null:
		_mat_grua.set_shader_parameter("paint_metallic", float(met))
	var rgh = ref.get_shader_parameter("roughness")
	if rgh != null:
		_mat_grua.set_shader_parameter("paint_roughness", float(rgh))
	var cc = ref.get_shader_parameter("clearcoat")
	if cc != null:
		_mat_grua.set_shader_parameter("clearcoat", float(cc))
	var ccr = ref.get_shader_parameter("clearcoat_roughness_val")
	if ccr != null:
		_mat_grua.set_shader_parameter("clearcoat_roughness_val", float(ccr))
	var irefl = ref.get_shader_parameter("intensidad_reflejo")
	if irefl != null:
		_mat_grua.set_shader_parameter("intensidad_reflejo", float(irefl))
