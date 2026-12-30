class_name ControladorSemaforoVial
extends Node3D
## Controlador funcional ligero para las luces (roja, amarilla, verde) del modelo semaforo_colombia.glb.
## Conserva las texturas Fresnel originales de cada lente y alterna su emisión/brillo en tiempo real.

@export var duracion_verde: float = 4.2
@export var duracion_amarillo: float = 1.2
@export var duracion_rojo: float = 5.4
@export var offset_fase: float = 0.0

var _mallas_rojo: Array[MeshInstance3D] = []
var _mallas_amarillo: Array[MeshInstance3D] = []
var _mallas_verde: Array[MeshInstance3D] = []
var _mats_rojo: Array[StandardMaterial3D] = []
var _mats_amarillo: Array[StandardMaterial3D] = []
var _mats_verde: Array[StandardMaterial3D] = []
var _estado_actual: int = -1 # 0=rojo, 1=verde, 2=amarillo
var _tiempo: float = 0.0


func _ready() -> void:
	_tiempo = maxf(0.0, offset_fase)
	_buscar_lentes(self)
	_aplicar_estado(_calcular_estado(), true)


func _process(delta: float) -> void:
	_tiempo += delta
	var est := _calcular_estado()
	if est != _estado_actual:
		_aplicar_estado(est, false)


func _calcular_estado() -> int:
	var ciclo := maxf(1.0, duracion_verde + duracion_amarillo + duracion_rojo)
	var t := fposmod(_tiempo, ciclo)
	if t < duracion_verde:
		return 1 # verde
	elif t < duracion_verde + duracion_amarillo:
		return 2 # amarillo
	return 0 # rojo


func _buscar_lentes(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		var nom := mi.name.to_lower()
		if nom.begins_with("luzroja"):
			_registrar_lente(mi, _mallas_rojo, _mats_rojo, Color(1.0, 0.16, 0.14))
		elif nom.begins_with("luzamarilla"):
			_registrar_lente(mi, _mallas_amarillo, _mats_amarillo, Color(1.0, 0.78, 0.12))
		elif nom.begins_with("luzverde"):
			_registrar_lente(mi, _mallas_verde, _mats_verde, Color(0.14, 1.0, 0.42))
	for h in nodo.get_children():
		_buscar_lentes(h)


func _registrar_lente(mi: MeshInstance3D, lista_m: Array[MeshInstance3D], lista_mat: Array[StandardMaterial3D], col_emit: Color) -> void:
	var orig := mi.get_active_material(0)
	var mat := StandardMaterial3D.new()
	if orig is StandardMaterial3D:
		mat = (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = col_emit
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	if mat.albedo_texture != null:
		mat.emission_texture = mat.albedo_texture
	mat.roughness = 0.18
	mi.material_override = mat
	lista_m.append(mi)
	lista_mat.append(mat)


func _aplicar_estado(est: int, forzar: bool) -> void:
	if est == _estado_actual and not forzar:
		return
	_estado_actual = est
	var on_r := (est == 0)
	var on_a := (est == 2)
	var on_v := (est == 1)
	_set_mats(_mats_rojo, on_r)
	_set_mats(_mats_amarillo, on_a)
	_set_mats(_mats_verde, on_v)


func _set_mats(mats: Array[StandardMaterial3D], encendido: bool) -> void:
	for m in mats:
		if encendido:
			m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
			m.emission_energy_multiplier = 2.6
		else:
			m.albedo_color = Color(0.24, 0.24, 0.26, 1.0)
			m.emission_energy_multiplier = 0.04
