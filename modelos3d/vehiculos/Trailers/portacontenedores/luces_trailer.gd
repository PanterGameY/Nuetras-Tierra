extends Node3D

# ═══════════════════════════════════════════════════════════════════════════
# luces_trailer.gd
# • Reutiliza el material Cromo oficial del proyecto (cromo.tres) en el chasis,
#   aros cromados, kingpin, manivela y barras de loderas.
# • Aplica las lentes redondas realistas Nano Banana (roja/ámbar/blanca).
# • Sincroniza posición, freno/stop, reversa y direccionales con InputVehiculo.
# ═══════════════════════════════════════════════════════════════════════════

const RUTA_CROMO := "res://materiales/Vehiculos/cromo.tres"
const RUTA_LENTE_ROJA := "res://modelos3d/vehiculos/Trailers/portacontenedores/textures/luz_redonda_roja.png"
const RUTA_LENTE_AMBAR := "res://modelos3d/vehiculos/Trailers/portacontenedores/textures/luz_redonda_ambar.png"
const RUTA_LENTE_BLANCA := "res://modelos3d/vehiculos/Trailers/portacontenedores/textures/luz_redonda_blanca.png"

@onready var luz_pos_izq: MeshInstance3D = get_node_or_null("LuzPosIzq") as MeshInstance3D
@onready var luz_pos_der: MeshInstance3D = get_node_or_null("LuzPosDer") as MeshInstance3D
@onready var luz_dir_izq: MeshInstance3D = get_node_or_null("LuzDirIzq") as MeshInstance3D
@onready var luz_dir_der: MeshInstance3D = get_node_or_null("LuzDirDer") as MeshInstance3D
@onready var luz_rev_izq: MeshInstance3D = get_node_or_null("LuzRevIzq") as MeshInstance3D
@onready var luz_rev_der: MeshInstance3D = get_node_or_null("LuzRevDer") as MeshInstance3D

var _mat_rojo: StandardMaterial3D = null
var _mat_ambar_i: StandardMaterial3D = null
var _mat_ambar_d: StandardMaterial3D = null
var _mat_reversa: StandardMaterial3D = null
var _t_blink: float = 0.0
var _enganche: Node = null


func _ready() -> void:
	_mat_rojo = _crear_mat_lente(RUTA_LENTE_ROJA, Color(0.90, 0.10, 0.08), Color(1.0, 0.14, 0.08), 0.45)
	_mat_ambar_i = _crear_mat_lente(RUTA_LENTE_AMBAR, Color(0.98, 0.58, 0.05), Color(1.0, 0.62, 0.05), 0.0)
	_mat_ambar_d = _crear_mat_lente(RUTA_LENTE_AMBAR, Color(0.98, 0.58, 0.05), Color(1.0, 0.62, 0.05), 0.0)
	_mat_reversa = _crear_mat_lente(RUTA_LENTE_BLANCA, Color(0.94, 0.96, 0.98), Color(1.0, 1.0, 0.95), 0.0)

	if is_instance_valid(luz_pos_izq): luz_pos_izq.material_override = _mat_rojo
	if is_instance_valid(luz_pos_der): luz_pos_der.material_override = _mat_rojo
	if is_instance_valid(luz_dir_izq): luz_dir_izq.material_override = _mat_ambar_i
	if is_instance_valid(luz_dir_der): luz_dir_der.material_override = _mat_ambar_d
	if is_instance_valid(luz_rev_izq): luz_rev_izq.material_override = _mat_reversa
	if is_instance_valid(luz_rev_der): luz_rev_der.material_override = _mat_reversa

	var padre := get_parent()
	if padre:
		_enganche = padre.find_child("Enganche", true, false)
		_aplicar_cromo_proyecto(padre)


func _cargar_tex(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(ruta))
	if img != null and not img.is_empty():
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	return null


func _crear_mat_lente(ruta_tex: String, col: Color, emi: Color, ener: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex := _cargar_tex(ruta_tex)
	if tex:
		m.albedo_texture = tex
		m.albedo_color = Color.WHITE
		m.emission_texture = tex
	else:
		m.albedo_color = col
	m.emission_enabled = true
	m.emission = emi
	m.emission_energy_multiplier = ener
	m.roughness = 0.16
	m.metallic = 0.05
	return m


func _aplicar_cromo_proyecto(raiz: Node) -> void:
	if not ResourceLoader.exists(RUTA_CROMO):
		return
	var mat_cromo := load(RUTA_CROMO) as Material
	if mat_cromo == null:
		return
	_reemplazar_cromo_rec(raiz, mat_cromo)


func _reemplazar_cromo_rec(nodo: Node, mat_cromo: Material) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		var nm := mi.name.to_lower()
		if nm.begins_with("aro") or nm.contains("cromo") or nm.contains("manivela") or nm.contains("pataizqint") or nm.contains("pataderint"):
			mi.material_override = mat_cromo
		elif mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mt := mi.get_active_material(s)
				if mt and mt.resource_name.to_lower().contains("cromo"):
					mi.set_surface_override_material(s, mat_cromo)
	for ch in nodo.get_children():
		_reemplazar_cromo_rec(ch, mat_cromo)


func _process(delta: float) -> void:
	_t_blink += delta
	var pulso := (fmod(_t_blink, 0.80) < 0.40)

	var conectado: bool = is_instance_valid(_enganche) and _enganche.get("conectado") == true
	var frenando := false
	var reversa := false
	var dir_izq := false
	var dir_der := false
	var luces_on := false

	if conectado:
		var iv := get_node_or_null("/root/InputVehiculo")
		if iv:
			frenando = float(iv.get("freno")) > 0.08 or iv.get("freno_mano") == true
			reversa = int(iv.get("marcha_actual")) == 0
			var est := bool(iv.get("intermitentes")) if "intermitentes" in iv else false
			dir_izq = est or (bool(iv.get("direccional_izq")) if "direccional_izq" in iv else false)
			dir_der = est or (bool(iv.get("direccional_der")) if "direccional_der" in iv else false)
			luces_on = bool(iv.get("luces")) if "luces" in iv else false

	_mat_rojo.emission_energy_multiplier = 3.2 if frenando else (1.15 if luces_on else 0.25)
	_mat_reversa.emission_energy_multiplier = 2.6 if reversa else 0.0
	_mat_ambar_i.emission_energy_multiplier = 3.2 if (dir_izq and pulso) else 0.0
	_mat_ambar_d.emission_energy_multiplier = 3.2 if (dir_der and pulso) else 0.0
