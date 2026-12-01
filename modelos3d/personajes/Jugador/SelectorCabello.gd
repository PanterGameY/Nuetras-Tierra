@tool
extends Node3D

## Índice del cabello visible (-1 = ninguno, 0..13 = Cabello_00..Cabello_13).
@export_range(-1, 13, 1) var cabello_activo: int = 0:
	set(value):
		cabello_activo = value
		_actualizar_cabellos()

func _ready() -> void:
	_actualizar_cabellos()

func seleccionar_cabello(indice: int) -> void:
	cabello_activo = indice

func siguiente_cabello() -> void:
	var lista := _obtener_cabellos()
	if lista.is_empty():
		return
	cabello_activo = (cabello_activo + 1) % lista.size()

func _actualizar_cabellos() -> void:
	if not is_inside_tree():
		return
	var cabellos := _obtener_cabellos()
	for i in range(cabellos.size()):
		cabellos[i].visible = (i == cabello_activo)

func _obtener_cabellos() -> Array[Node3D]:
	var res: Array[Node3D] = []
	_buscar_cabellos_rec(self, res)
	res.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name < b.name)
	return res

func _buscar_cabellos_rec(nodo: Node, salida: Array[Node3D]) -> void:
	for hijo in nodo.get_children():
		if hijo is Node3D and hijo.name.begins_with("Cabello_"):
			salida.append(hijo)
		_buscar_cabellos_rec(hijo, salida)
