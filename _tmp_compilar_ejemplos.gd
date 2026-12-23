extends SceneTree

func _init() -> void:
	var rutas := [
		"res://documentacion/ejemplos/pueblo_pequeno.ntdsl",
		"res://documentacion/ejemplos/ciudad_cuadricula.ntdsl",
		"res://documentacion/ejemplos/corredor_industrial.ntdsl",
		"res://documentacion/ejemplos/zona_logistica.ntdsl",
		"res://documentacion/ejemplo_pueblo.ntdsl"
	]
	for r in rutas:
		var f := FileAccess.open(r, FileAccess.READ)
		if not f:
			print("FALTA: ", r)
			continue
		var codigo := f.get_as_text()
		f.close()
		var res: Dictionary = CompiladorMapaES.compilar_dict(codigo)
		print("=== ", r)
		print("  errores=", (res.get("errores", []) as Array).size(), " avisos=", (res.get("avisos", []) as Array).size())
		print("  resumen=", res.get("resumen", {}))
		for e in res.get("errores", []):
			print("  E: ", e)
		for a in res.get("avisos", []):
			print("  A: ", a)
	quit()
