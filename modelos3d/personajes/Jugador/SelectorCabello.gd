@tool
extends Node3D

## Índice del cabello visible (-1 = ninguno, 0..13 = Cabello_00..Cabello_13).
@export_range(-1, 13, 1) var cabello_activo: int = 0:
	set(value):
		cabello_activo = value
		_actualizar_cabellos()

const TEXTURA_PIEL_MODULAR := preload("res://modelos3d/personajes/Jugador/personaje_humano_modular_Image_0.jpg")

const TEXTURAS_ROSTRO := [
	preload("res://modelos3d/personajes/Jugador/Face_Var_1.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Var_2.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Var_3.png"),
	preload("res://modelos3d/personajes/Jugador/Face_Var_4.png"),
]

var es_remoto: bool = false
var _rostro_tex_original: Texture2D = null

var _apariencia_actual: Dictionary = {
	"cabello": 12,
	"color_cabello": "#C8CCD2",
	"rostro": 0,
	"tono_piel": "#FFFFFF",
	"camisa": "Camisa_Urbana",
	"chaqueta": "ninguna",
	"pantalon": "Pantalon_Jean",
	"zapatos": "Zapatilla",
	"boxers": true,
}

func _asegurar_apariencia() -> void:
	if not (_apariencia_actual is Dictionary) or _apariencia_actual.is_empty():
		_apariencia_actual = {
			"cabello": 12,
			"color_cabello": "#C8CCD2",
			"rostro": 0,
			"tono_piel": "#FFFFFF",
			"camisa": "Camisa_Urbana",
			"chaqueta": "ninguna",
			"pantalon": "Pantalon_Jean",
			"zapatos": "Zapatilla",
			"boxers": true,
		}

func _ready() -> void:
	_asegurar_apariencia()
	_aplicar_cull_disabled_cabellos()
	if not Engine.is_editor_hint() and not es_remoto and has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		if "apariencia_jugador" in du and du.apariencia_jugador is Dictionary:
			_apariencia_actual = du.apariencia_jugador.duplicate(true)
			cabello_activo = int(_apariencia_actual.get("cabello", cabello_activo))
		if du.has_signal("apariencia_cambiada") and not du.apariencia_cambiada.is_connected(aplicar_apariencia):
			du.apariencia_cambiada.connect(aplicar_apariencia)
	_actualizar_todo()

func seleccionar_cabello(indice: int) -> void:
	cabello_activo = indice
	_apariencia_actual["cabello"] = indice

func siguiente_cabello() -> void:
	var lista := _obtener_nodos_prefijo("Cabello_")
	if lista.is_empty():
		return
	seleccionar_cabello((cabello_activo + 1) % lista.size())

func aplicar_apariencia(apariencia: Dictionary) -> void:
	_asegurar_apariencia()
	for k in apariencia.keys():
		_apariencia_actual[k] = apariencia[k]
	if _apariencia_actual.has("cabello"):
		cabello_activo = int(_apariencia_actual["cabello"])
	_actualizar_todo()

func _actualizar_todo() -> void:
	_asegurar_apariencia()
	_actualizar_cabellos()
	_actualizar_rostro_y_piel()
	_actualizar_prendas()

func _actualizar_rostro_y_piel() -> void:
	if not is_inside_tree():
		return
	_asegurar_apariencia()
	var rostro_idx := int(_apariencia_actual.get("rostro", 0))
	var piel_str := str(_apariencia_actual.get("tono_piel", "#FFFFFF"))
	var piel_col := Color.from_string(piel_str, Color.WHITE)
	_aplicar_rostro_y_piel_rec(self, rostro_idx, piel_col)

func _obtener_o_duplicar_override(mi: MeshInstance3D, s: int) -> BaseMaterial3D:
	if s < mi.get_surface_override_material_count():
		var existente := mi.get_surface_override_material(s) as BaseMaterial3D
		if existente != null:
			return existente
	var base := mi.mesh.surface_get_material(s)
	if base is BaseMaterial3D:
		var dup := base.duplicate() as BaseMaterial3D
		mi.set_surface_override_material(s, dup)
		return dup
	return null

func _aplicar_rostro_y_piel_rec(nodo: Node, rostro_idx: int, piel_col: Color) -> void:
	if nodo is MeshInstance3D and nodo.name.begins_with("Cuerpo_"):
		var mi_mod := nodo as MeshInstance3D
		if mi_mod.mesh:
			for s in range(mi_mod.mesh.get_surface_count()):
				var dup := _obtener_o_duplicar_override(mi_mod, s)
				if dup != null:
					dup.albedo_texture = TEXTURA_PIEL_MODULAR
					dup.albedo_color = piel_col
	elif nodo is MeshInstance3D and nodo.name == "Humano_Nuevo":
		var mi := nodo as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					var mname := mat.resource_name
					var es_piel := (
						mname.contains("Skin")
						or mname.contains("Face")
						or mname.contains("Ear")
						or mname.contains("Torso")
						or s < 4
					)
					if not es_piel:
						continue
					var dup := _obtener_o_duplicar_override(mi, s)
					if dup == null:
						continue
					dup.albedo_color = piel_col
					if mname.contains("Face") or s == 1:
						if _rostro_tex_original == null and dup.albedo_texture != null:
							_rostro_tex_original = dup.albedo_texture
						if rostro_idx >= 1 and rostro_idx <= TEXTURAS_ROSTRO.size():
							dup.albedo_texture = TEXTURAS_ROSTRO[rostro_idx - 1]
						elif _rostro_tex_original != null:
							dup.albedo_texture = _rostro_tex_original
	for hijo in nodo.get_children():
		_aplicar_rostro_y_piel_rec(hijo, rostro_idx, piel_col)

func _actualizar_cabellos() -> void:
	if not is_inside_tree():
		return
	_asegurar_apariencia()
	var cabellos := _obtener_nodos_prefijo("Cabello_")
	var col_str := str(_apariencia_actual.get("color_cabello", "#C8CCD2"))
	var col := Color.from_string(col_str, Color(0.78, 0.80, 0.82, 1.0))
	for i in range(cabellos.size()):
		cabellos[i].visible = (i == cabello_activo)
		if cabellos[i].visible:
			_aplicar_material_cabello_rec(cabellos[i], col)

func _aplicar_material_cabello_rec(nodo: Node, col: Color) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var dup := _obtener_o_duplicar_override(mi, s)
				if dup != null:
					dup.cull_mode = BaseMaterial3D.CULL_DISABLED
					dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					dup.alpha_scissor_threshold = 0.32
					dup.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
					dup.albedo_color = col
	for hijo in nodo.get_children():
		_aplicar_material_cabello_rec(hijo, col)

func _actualizar_prendas() -> void:
	if not is_inside_tree():
		return
	_asegurar_apariencia()
	var camisa_sel := str(_apariencia_actual.get("camisa", "Camisa_Urbana"))
	var chaqueta_sel := str(_apariencia_actual.get("chaqueta", "ninguna"))
	var espalda_sel := str(_apariencia_actual.get("espalda", "ninguna"))
	var cabeza_sel := str(_apariencia_actual.get("cabeza", "ninguna"))
	var pantalon_sel := str(_apariencia_actual.get("pantalon", "Pantalon_Jean"))
	var zapatos_sel := str(_apariencia_actual.get("zapatos", "Zapatilla"))
	var mostrar_boxers := bool(_apariencia_actual.get("boxers", true))

	for nodo in _obtener_nodos_prefijo("Camisa_"):
		nodo.visible = (camisa_sel != "ninguna" and nodo.name == camisa_sel)
	_actualizar_prenda_skel_modular(camisa_sel, CAMISAS_MODULARES)
	for nodo in _obtener_nodos_prefijo("Chaqueta_"):
		nodo.visible = (chaqueta_sel != "ninguna" and nodo.name == chaqueta_sel)
	_actualizar_accesorio_modular(espalda_sel, "espalda")
	_actualizar_accesorio_modular(cabeza_sel, "cabeza")
	for nodo in _obtener_nodos_prefijo("Pantalon_"):
		nodo.visible = (pantalon_sel != "ninguno" and nodo.name == pantalon_sel)
	_actualizar_prenda_skel_modular(pantalon_sel, PANTALONES_MODULARES)
	for nodo in _obtener_nodos_prefijo("Zapatilla_"):
		nodo.visible = (zapatos_sel != "ninguno" and nodo.name.begins_with(zapatos_sel))
	_actualizar_prenda_skel_modular(zapatos_sel, ZAPATOS_MODULARES)
	for nodo in _obtener_nodos_prefijo("Boxers"):
		nodo.visible = mostrar_boxers and not PANTALONES_MODULARES.has(pantalon_sel)
	_actualizar_visibilidad_cuerpo_modular(pantalon_sel, zapatos_sel)

const ACCESORIOS_MODULARES := {
	"Chaqueta_Maleta_Pantera": {
		"path": "res://modelos3d/personajes/Jugador/accesorios/espalda/maleta_pantera/Maleta_Pantera.glb",
		"bone": "Chest",
		"slot": "espalda",
		"pos": Vector3(0.0, 0.055, -0.165),
		"rot": Vector3(20.0, 0.0, 0.0),
	},
	"Sombrero_Clasico": {
		"path": "res://modelos3d/personajes/Jugador/accesorios/cabeza/sombrero_clasico/Sombrero_Clasico.glb",
		"bone": "Head",
		"slot": "cabeza",
		"pos": Vector3.ZERO,
	},
}

const CAMISAS_MODULARES := {
	"Camiseta_Clasica": "res://modelos3d/personajes/Jugador/accesorios/camisas/camiseta_clasica/Camiseta_Clasica.glb",
}

const PANTALONES_MODULARES := {
	"Pantalon_Pantera": "res://modelos3d/personajes/Jugador/accesorios/pantalones/pantalon_pantera/Pantalon_Pantera.glb",
	"Jean_Clasico": "res://modelos3d/personajes/Jugador/accesorios/pantalones/jean_clasico/Jean_Clasico.glb",
}

const ZAPATOS_MODULARES := {
	"Zapatilla_NT": "res://modelos3d/personajes/Jugador/accesorios/zapatos/zapatilla_nt/Zapatilla_NT.glb",
}

const PARTES_CUERPO_PANTALON := [
	"Cuerpo_Cadera",
	"Cuerpo_Muslo_L",
	"Cuerpo_Muslo_R",
	"Cuerpo_Pantorrilla_L",
	"Cuerpo_Pantorrilla_R",
]

const PARTES_CUERPO_ZAPATOS := [
	"Cuerpo_Pie_L",
	"Cuerpo_Pie_R",
]

func _actualizar_visibilidad_cuerpo_modular(pantalon_sel: String, zapatos_sel: String = "") -> void:
	var ocultar_pant: bool = PANTALONES_MODULARES.has(pantalon_sel)
	for parte: String in PARTES_CUERPO_PANTALON:
		for nodo in _obtener_nodos_prefijo(parte):
			if nodo.name == parte:
				nodo.visible = not ocultar_pant
	var ocultar_zap: bool = ZAPATOS_MODULARES.has(zapatos_sel)
	for parte_z: String in PARTES_CUERPO_ZAPATOS:
		for nodo_z in _obtener_nodos_prefijo(parte_z):
			if nodo_z.name == parte_z:
				nodo_z.visible = not ocultar_zap

func _actualizar_prenda_skel_modular(id_sel: String, catalogo: Dictionary) -> void:
	var skel := _buscar_skeleton_rec(self)
	if skel == null:
		return
	for item_id: String in catalogo.keys():
		var activo: bool = (id_sel == item_id)
		var nodo := skel.get_node_or_null(item_id) as MeshInstance3D
		if nodo == null and activo:
			var ruta := str(catalogo[item_id])
			if ResourceLoader.exists(ruta):
				var scn := load(ruta) as PackedScene
				if scn:
					var temp_inst := scn.instantiate()
					var mesh_src := _buscar_primer_mesh_rec(temp_inst)
					if mesh_src:
						nodo = mesh_src.duplicate() as MeshInstance3D
						nodo.name = item_id
						skel.add_child(nodo)
						nodo.skeleton = NodePath("..")
					temp_inst.queue_free()
		if nodo:
			nodo.visible = activo

func _buscar_primer_mesh_rec(nodo: Node) -> MeshInstance3D:
	if nodo is MeshInstance3D:
		return nodo as MeshInstance3D
	for hijo in nodo.get_children():
		var res := _buscar_primer_mesh_rec(hijo)
		if res != null:
			return res
	return null

func _actualizar_accesorio_modular(id_sel: String, slot_filtro: String = "") -> void:
	var skel := _buscar_skeleton_rec(self)
	if skel == null:
		return
	for acc_id: String in ACCESORIOS_MODULARES.keys():
		var cfg: Dictionary = ACCESORIOS_MODULARES[acc_id]
		if not slot_filtro.is_empty() and str(cfg.get("slot", "")) != slot_filtro:
			continue
		var attach_name := "Attach_" + str(cfg.get("bone", "Chest"))
		var attach := skel.get_node_or_null(attach_name) as BoneAttachment3D
		var activo: bool = (id_sel == acc_id)
		if attach == null and not activo:
			continue
		if attach == null:
			attach = BoneAttachment3D.new()
			attach.name = attach_name
			attach.bone_name = str(cfg.get("bone", "Chest"))
			skel.add_child(attach)
		var nodo := attach.get_node_or_null(acc_id) as Node3D
		if nodo == null and activo:
			var ruta := str(cfg.get("path", ""))
			if ResourceLoader.exists(ruta):
				var scn := load(ruta) as PackedScene
				if scn:
					nodo = scn.instantiate() as Node3D
					if nodo:
						nodo.name = acc_id
						nodo.position = cfg.get("pos", Vector3.ZERO)
						nodo.rotation_degrees = cfg.get("rot", Vector3.ZERO)
						attach.add_child(nodo)
		if nodo:
			nodo.visible = activo

func _buscar_skeleton_rec(nodo: Node) -> Skeleton3D:
	if nodo is Skeleton3D:
		return nodo as Skeleton3D
	for hijo in nodo.get_children():
		var res := _buscar_skeleton_rec(hijo)
		if res != null:
			return res
	return null

func _obtener_nodos_prefijo(prefijo: String) -> Array[Node3D]:
	var res: Array[Node3D] = []
	_buscar_prefijo_rec(self, prefijo, res)
	res.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	return res

func _aplicar_cull_disabled_cabellos() -> void:
	for cab in _obtener_nodos_prefijo("Cabello_"):
		_cull_disabled_rec(cab)

func _cull_disabled_rec(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		if mi.material_override is BaseMaterial3D:
			(mi.material_override as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for hijo in nodo.get_children():
		_cull_disabled_rec(hijo)

func _buscar_prefijo_rec(nodo: Node, prefijo: String, salida: Array[Node3D]) -> void:
	for hijo in nodo.get_children():
		if hijo is Node3D and hijo.name.begins_with(prefijo):
			salida.append(hijo)
		_buscar_prefijo_rec(hijo, prefijo, salida)
