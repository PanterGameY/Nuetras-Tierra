extends Control

# Renderizador 2D de formas vectoriales en grilla 4x4 (1024x1024, 256x256 por celda)
# Permite proyeccion 3D libre sobre cualquier superficie del vehiculo (vertical, curva u horizontal).

const ATLAS_SIZE := 1024.0
const CELL_SIZE := 256.0
const GRID_COLS := 4

const SHAPES := [
	{"id": "FRANJA", "label": "FRANJA", "cell": 0},
	{"id": "DOBLE_FRANJA", "label": "DOBLE FRANJA", "cell": 1},
	{"id": "ESTRELLA", "label": "ESTRELLA", "cell": 2},
	{"id": "RAYO", "label": "RAYO", "cell": 3},
	{"id": "FLECHA", "label": "FLECHA", "cell": 4},
	{"id": "ESCUDO", "label": "ESCUDO", "cell": 5},
	{"id": "HEXAGONO", "label": "HEXAGONO", "cell": 6},
	{"id": "CIRCULO", "label": "CIRCULO", "cell": 7},
	{"id": "ANILLO", "label": "ANILLO", "cell": 8},
	{"id": "TRIANGULO", "label": "TRIANGULO", "cell": 9},
	{"id": "CORAZON", "label": "CORAZON", "cell": 10},
	{"id": "FLAMA", "label": "FLAMA", "cell": 11},
	{"id": "TEXTO", "label": "TEXTO / NUM", "cell": 12},
]

var _font: Font = null
var _custom_texts: Dictionary = {} # cell_idx -> String


func _ready() -> void:
	custom_minimum_size = Vector2(ATLAS_SIZE, ATLAS_SIZE)
	size = Vector2(ATLAS_SIZE, ATLAS_SIZE)
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		_font = load("res://recursos/fonts/Moderniz.otf")
	queue_redraw()


static func get_cell_for_shape(shape_id: String) -> int:
	for s in SHAPES:
		if str(s["id"]) == shape_id:
			return int(s["cell"])
	return 2


func set_custom_texts(texts: Dictionary) -> void:
	_custom_texts = texts
	queue_redraw()


func _draw() -> void:
	for s in SHAPES:
		var cell := int(s["cell"])
		if cell >= 12:
			continue
		_draw_shape_in_cell(str(s["id"]), cell, "")
	for c_idx in [12, 13, 14, 15]:
		var txt := str(_custom_texts.get(c_idx, "01"))
		_draw_shape_in_cell("TEXTO", c_idx, txt)


func _draw_shape_in_cell(shape_id: String, cell: int, txt_override: String) -> void:
	var col_idx := cell % GRID_COLS
	var row_idx := cell / GRID_COLS
	var origin := Vector2(col_idx * CELL_SIZE, row_idx * CELL_SIZE)
	var center := origin + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5)
	var r := CELL_SIZE * 0.42
	var col := Color.WHITE

	draw_set_transform(center, 0.0, Vector2.ONE)
	match shape_id:
		"FRANJA":
			draw_rect(Rect2(-CELL_SIZE * 0.48, -r * 0.34, CELL_SIZE * 0.96, r * 0.68), col)
		"DOBLE_FRANJA":
			draw_rect(Rect2(-CELL_SIZE * 0.48, -r * 0.42, CELL_SIZE * 0.96, r * 0.28), col)
			draw_rect(Rect2(-CELL_SIZE * 0.48, r * 0.14, CELL_SIZE * 0.96, r * 0.28), col)
		"CIRCULO":
			draw_circle(Vector2.ZERO, r * 0.92, col)
		"ANILLO":
			draw_arc(Vector2.ZERO, r * 0.80, 0.0, TAU, 48, col, r * 0.20, true)
		"TRIANGULO":
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -r * 0.95),
				Vector2(r * 0.90, r * 0.80),
				Vector2(-r * 0.90, r * 0.80),
			]), col)
		"HEXAGONO":
			var pts := PackedVector2Array()
			for i in range(6):
				var a := deg_to_rad(i * 60.0 - 30.0)
				pts.append(Vector2(cos(a), sin(a)) * (r * 0.92))
			draw_colored_polygon(pts, col)
		"ESTRELLA":
			var pts := PackedVector2Array()
			for i in range(10):
				var a := deg_to_rad(i * 36.0 - 90.0)
				var rad := (r * 0.95) if (i % 2 == 0) else (r * 0.42)
				pts.append(Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, col)
		"RAYO":
			draw_colored_polygon(PackedVector2Array([
				Vector2(r * 0.22, -r * 0.98),
				Vector2(-r * 0.55, r * 0.06),
				Vector2(-r * 0.05, r * 0.06),
				Vector2(-r * 0.26, r * 0.98),
				Vector2(r * 0.60, -r * 0.10),
				Vector2(r * 0.08, -r * 0.10),
			]), col)
		"FLECHA":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-r * 0.88, -r * 0.56),
				Vector2(r * 0.18, -r * 0.56),
				Vector2(r * 0.98, 0.0),
				Vector2(r * 0.18, r * 0.56),
				Vector2(-r * 0.88, r * 0.56),
				Vector2(-r * 0.18, 0.0),
			]), col)
		"ESCUDO":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-r * 0.72, -r * 0.88),
				Vector2(r * 0.72, -r * 0.88),
				Vector2(r * 0.80, r * 0.10),
				Vector2(0.0, r * 0.96),
				Vector2(-r * 0.80, r * 0.10),
			]), col)
		"CORAZON":
			var pts := PackedVector2Array()
			for i in range(32):
				var t := (float(i) / 32.0) * TAU
				var hx := 16.0 * pow(sin(t), 3.0)
				var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(Vector2(hx, hy) * (r * 0.055))
			draw_colored_polygon(pts, col)
		"FLAMA":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-r * 0.95, r * 0.30),
				Vector2(-r * 0.28, -r * 0.54),
				Vector2(0.0, -r * 0.14),
				Vector2(r * 0.52, -r * 0.78),
				Vector2(r * 0.28, -r * 0.18),
				Vector2(r * 0.98, -r * 0.42),
				Vector2(r * 0.44, r * 0.30),
				Vector2(r * 0.88, r * 0.66),
				Vector2(-r * 0.52, r * 0.66),
			]), col)
		"TEXTO":
			var txt := txt_override if not txt_override.is_empty() else "01"
			var f: Font = _font if _font else ThemeDB.fallback_font
			var fsize := int(r * 1.15)
			var str_size := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			if str_size.x > CELL_SIZE * 0.86:
				fsize = int(fsize * ((CELL_SIZE * 0.86) / str_size.x))
				str_size = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			draw_string(f, Vector2(-str_size.x * 0.5, str_size.y * 0.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
