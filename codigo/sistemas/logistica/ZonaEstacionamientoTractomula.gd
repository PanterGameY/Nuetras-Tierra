extends Node3D
class_name ZonaEstacionamientoTractomula

## Indicador visual y detector de estacionamiento obligatorio EN REVERSA
## para las 2 bahías de carga de tractocamiones en la Fábrica de Mensajería.

const BAHIAS := [
	{"nombre": "MUELLE 1", "x": 21.5, "z_centro": 4.2},
	{"nombre": "MUELLE 2", "x": 29.5, "z_centro": 4.2},
]

const COLOR_AMBAR := Color(0.88, 0.68, 0.28, 0.85)
const COLOR_VERDE := Color(0.20, 0.86, 0.36, 0.90)
const COLOR_ROJO := Color(0.85, 0.24, 0.24, 0.90)

var _es_fantasma: bool = false
var _estados_bahias: Array[Dictionary] = []


func _ready() -> void:
	var p: Node = self
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			_es_fantasma = true
			return
		p = p.get_parent()

	for cfg in BAHIAS:
		_crear_bahia(str(cfg["nombre"]), float(cfg["x"]), float(cfg["z_centro"]))


func _crear_bahia(nombre_muelle: String, cx: float, cz: float) -> void:
	var cont := Node3D.new()
	cont.name = "Indicador_" + nombre_muelle.replace(" ", "_")
	cont.position = Vector3(cx, 0.0, cz)
	add_child(cont)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_AMBAR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = COLOR_AMBAR
	mat.emission_energy_multiplier = 1.6

	# Marco luminoso en el suelo (3.6m x 12.0m)
	var bordes := [
		[Vector3(3.6, 0.02, 0.14), Vector3(0.0, 0.03, -6.0)],
		[Vector3(3.6, 0.02, 0.14), Vector3(0.0, 0.03, 6.0)],
		[Vector3(0.14, 0.02, 12.0), Vector3(-1.8, 0.03, 0.0)],
		[Vector3(0.14, 0.02, 12.0), Vector3(1.8, 0.03, 0.0)],
	]
	for b in bordes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.material_override = mat
		mi.position = b[1]
		cont.add_child(mi)

	# Flecha direccional hacia el muelle (-Z local)
	var flecha := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.4, 1.4, 0.02)
	flecha.mesh = pm
	flecha.material_override = mat
	flecha.position = Vector3(0.0, 0.035, 2.5)
	flecha.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cont.add_child(flecha)

	# Letrero flotante visible desde la cabina
	var lbl := Label3D.new()
	lbl.text = "%s\nESTACIONAR EN REVERSA ▲" % nombre_muelle
	lbl.font_size = 56
	lbl.outline_size = 10
	lbl.modulate = COLOR_AMBAR
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.8, -5.2)
	cont.add_child(lbl)

	# Area3D detectora de tráiler / vehículo
	var area := Area3D.new()
	area.name = "Area_" + nombre_muelle.replace(" ", "_")
	area.monitoring = true
	area.monitorable = false
	area.collision_layer = 0
	area.collision_mask = 4294967295
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, 4.2, 12.0)
	col.shape = shape
	col.position = Vector3(0.0, 2.0, 0.0)
	area.add_child(col)
	cont.add_child(area)

	_estados_bahias.append({
		"nombre": nombre_muelle,
		"area": area,
		"mat": mat,
		"label": lbl,
		"listo": false,
	})


func _process(_delta: float) -> void:
	if _es_fantasma:
		return
	var raiz := get_parent() as Node3D
	if not is_instance_valid(raiz):
		return

	# Dirección hacia el muelle en espacio mundo (-Z local de la fábrica)
	var dir_hacia_muelle: Vector3 = (-raiz.global_transform.basis.z).normalized()

	for b in _estados_bahias:
		var area: Area3D = b["area"]
		var mat: StandardMaterial3D = b["mat"]
		var lbl: Label3D = b["label"]
		if not is_instance_valid(area):
			continue

		var hay_trailer := false
		var trailer_en_reversa := false
		var hay_cabezote_solo := false

		for body in area.get_overlapping_bodies():
			if not is_instance_valid(body):
				continue
			if body.is_in_group("trailers") or body.is_in_group("remolque"):
				hay_trailer = true
				# En Carpado1/trailers, +Z es la parte trasera (puertas) y -Z es el kingpin.
				# En reversa hacia el muelle, +Z del tráiler apunta hacia -Z de la fábrica.
				var dir_cola_trailer := body.global_transform.basis.z.normalized()
				if dir_cola_trailer.dot(dir_hacia_muelle) >= 0.78:
					trailer_en_reversa = true
			elif body.is_in_group("Vehiculo") or body.is_in_group("vehiculo"):
				hay_cabezote_solo = true

		if hay_trailer and trailer_en_reversa:
			b["listo"] = true
			mat.albedo_color = COLOR_VERDE
			mat.emission = COLOR_VERDE
			lbl.modulate = COLOR_VERDE
			lbl.text = "✓ %s LISTO\n(TRÁILER EN REVERSA OK)" % b["nombre"]
		elif hay_trailer or hay_cabezote_solo:
			b["listo"] = false
			mat.albedo_color = COLOR_ROJO
			mat.emission = COLOR_ROJO
			lbl.modulate = COLOR_ROJO
			lbl.text = "⚠ %s\nINGRESA EL TRÁILER EN REVERSA" % b["nombre"]
		else:
			b["listo"] = false
			mat.albedo_color = COLOR_AMBAR
			mat.emission = COLOR_AMBAR
			lbl.modulate = COLOR_AMBAR
			lbl.text = "%s\nESTACIONAR EN REVERSA ▲" % b["nombre"]
