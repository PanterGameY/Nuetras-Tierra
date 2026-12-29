extends Node

## Comparte automáticamente todos los puntos (Punto_*) y variantes de accesorios
## de T800_Alargada.glb hacia la Ken T800 Grua, EXCLUYENDO únicamente el
## parachoques trasero (Punto_Bomper_Trasero y Bomper_Trasero_*).

const RUTA_DONANTE_GLB := "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_Alargada.glb"
const PREFIJOS_COMPARTIDOS: Array[String] = [
	"Punto_",
	"Bomper_",
	"Escalera_",
	"Exosto_",
	"Filtro_",
	"Parrilla_",
	"Tanque_",
]
const EXCLUIDOS_EXACTOS: Array[String] = [
	"Punto_Bomper_Trasero",
	"Punto_Mangueras_T800",
	"Filtro_aire",
	"parrilla_trasera",
]

var _cargado: bool = false


func _ready() -> void:
	_importar_mods_compartidos()


func _importar_mods_compartidos() -> void:
	if _cargado:
		return
	var raiz := get_parent() as Node3D
	if not is_instance_valid(raiz):
		return
	if raiz.get_node_or_null("ModsCompartidosT800") != null:
		_cargado = true
		return
	if not ResourceLoader.exists(RUTA_DONANTE_GLB):
		return

	var ps := load(RUTA_DONANTE_GLB) as PackedScene
	if not ps:
		return
	var donante := ps.instantiate() as Node3D
	if not donante:
		return

	var contenedor := Node3D.new()
	contenedor.name = "ModsCompartidosT800"
	raiz.add_child(contenedor)

	var copiados: int = 0
	var cola: Array[Node] = [donante]
	while not cola.is_empty():
		var actual: Node = cola.pop_front()
		for hijo in actual.get_children():
			cola.append(hijo)
		if actual == donante or not (actual is Node3D):
			continue
		var nm: String = String(actual.name)
		if not _debe_compartirse(nm):
			continue
		# Evitar duplicar si ya existe en T800_Grua
		if raiz.find_child(nm, true, false) != null:
			continue
		var xform: Transform3D = _transform_relativo_a(donante, actual as Node3D)
		var copia: Node = actual.duplicate()
		if copia is Node3D:
			var c3 := copia as Node3D
			c3.name = nm
			c3.transform = xform
			# Las variantes empiezan ocultas hasta que CustomizerComponent active la elegida
			if not nm.begins_with("Punto_"):
				c3.visible = false
			contenedor.add_child(c3)
			copiados += 1

	donante.free()
	_cargado = true

	# Re-aplicar personalización si CustomizerComponent ya existe en el vehículo
	var cust: Node = raiz.get_node_or_null("CustomizerComponent")
	if not cust:
		cust = raiz.find_child("CustomizerComponent", true, false)
	if cust:
		if cust.has_method("detectar_materiales_personalizables"):
			cust.call_deferred("detectar_materiales_personalizables")
		if cust.has_method("cargar_personalizacion"):
			cust.call_deferred("cargar_personalizacion")


func _debe_compartirse(nm: String) -> bool:
	if nm in EXCLUIDOS_EXACTOS:
		return false
	# Excluir explícitamente cualquier parachoques trasero
	if nm.begins_with("Bomper_Trasero_"):
		return false
	for pref in PREFIJOS_COMPARTIDOS:
		if nm.begins_with(pref):
			return true
	return false


func _transform_relativo_a(ancestro: Node3D, nodo: Node3D) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var cur: Node = nodo
	while cur != null and cur != ancestro:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
