@tool
extends StaticBody3D

# ═══════════════════════════════════════════════════════════════════════════
# arbol_atlas_cruzado.gd
# Constructor ultra-ligero de árboles con planos cruzados desde 1 atlas único
# (2048x2048, grilla 4x4, tronco centrado en X=0.5).
# Comparte 1 solo material y cachea cada ArrayMesh por especie.
# ═══════════════════════════════════════════════════════════════════════════

const RUTA_ATLAS := "res://modelos3d/mapa/arboles/atlas_arboles_nt.png"

static var _cache_mats: Dictionary = {}
static var _cache_mallas: Dictionary = {}

@export var atlas_path: String = RUTA_ATLAS
@export var atlas_grid: float = 4.0
@export_range(0, 3) var atlas_col: int = 0
@export_range(0, 3) var atlas_row: int = 0
@export var ancho_m: float = 8.0
@export var alto_m: float = 12.0


func _ready() -> void:
	var mi := get_node_or_null("MallaArbol") as MeshInstance3D
	if mi == null:
		return
	if not _cache_mats.has(atlas_path):
		var m := StandardMaterial3D.new()
		m.resource_name = "AtlasArboles_" + atlas_path.get_file().get_basename()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.62
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.88
		m.metallic = 0.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.albedo_color = Color(0.92, 0.94, 0.90, 1.0)
		if ResourceLoader.exists(atlas_path):
			m.albedo_texture = load(atlas_path) as Texture2D
		else:
			var img := Image.load_from_file(ProjectSettings.globalize_path(atlas_path))
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				m.albedo_texture = ImageTexture.create_from_image(img)
		_cache_mats[atlas_path] = m
	var key := "%s_%d_%d_%.1f_%.2f_%.2f" % [atlas_path, atlas_col, atlas_row, atlas_grid, ancho_m, alto_m]
	if not _cache_mallas.has(key):
		_cache_mallas[key] = _construir_malla_cruzada(atlas_col, atlas_row, atlas_grid, ancho_m, alto_m)
	mi.mesh = _cache_mallas[key] as ArrayMesh
	mi.material_override = _cache_mats[atlas_path] as StandardMaterial3D


static func _construir_malla_cruzada(col: int, row: int, grid: float, w: float, h: float) -> ArrayMesh:
	var pad := 0.0025
	var u0 := float(col) / grid + pad
	var u1 := float(col + 1) / grid - pad
	var v0 := float(row) / grid + pad
	var v1 := float(row + 1) / grid - pad
	var hw := w * 0.5

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Plano 1 (eje X) y Plano 2 (eje Z) cruzados exactamente en el tronco (0, y, 0)
	var planos := [
		[Vector3(-hw, 0.0, 0.0), Vector3(hw, 0.0, 0.0), Vector3(hw, h, 0.0), Vector3(-hw, h, 0.0)],
		[Vector3(0.0, 0.0, -hw), Vector3(0.0, 0.0, hw), Vector3(0.0, h, hw), Vector3(0.0, h, -hw)],
	]
	for p: Array in planos:
		var p0: Vector3 = p[0]
		var p1: Vector3 = p[1]
		var p2: Vector3 = p[2]
		var p3: Vector3 = p[3]
		st.set_normal(Vector3(0.0, 0.85, 0.52).normalized())
		st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
		st.set_uv(Vector2(u1, v1)); st.add_vertex(p1)
		st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
		st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
		st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
		st.set_uv(Vector2(u0, v0)); st.add_vertex(p3)
	return st.commit()
