# DestinoMensajero.gd - Nodo visual para colocar puntos de entrega en la escena
@tool
extends Marker3D
class_name DestinoMensajero

func _ready() -> void:
	var p: Node = self
	while p:
		if "Preview" in p.name or "Fantasma" in p.name:
			return
		p = p.get_parent()
	add_to_group("destinos_mensajero")
