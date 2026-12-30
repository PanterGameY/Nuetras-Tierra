class_name CompiladorMapaES
extends RefCounted

# ==============================================================================
# CompiladorMapaES.gd — Compilador del lenguaje simple en español (.ntdsl)
# Soporta vías (1-8 carriles), superficies, separadores, objetos, filas,
# bosques, casas procedurales, gasolineras, parqueos, muros, concreto y agua.
# Devuelve errores y avisos con número de línea para retroalimentar a la IA.
# ==============================================================================

const TIPOS_VIA := {
	"calle_2": 0, "calle": 0,
	"avenida_4": 1, "avenida": 1,
	"autopista_6": 2, "autopista": 2,
	"trocha": 3,
	"calle_1": 4,
	"nacional": 5, "carretera_nacional": 5,
	"doble_calzada": 6,
	"adoquin": 7, "via_adoquinada": 7,
	"recebo": 8, "via_recebo": 8,
	"ciclovia": 9,
	"calle_3": 10
}

const SUPERFICIES := {
	"asfalto": 0,
	"adoquin": 3,
	"recebo": 4,
	"arena": 6,
	"cemento": 7,
	"tierra": 8
}

const SEPARADORES := {
	"ninguno": 0,
	"verde": 1, "bulevar": 1, "bulevar_verde": 1,
	"jersey": 2, "new_jersey": 2,
	"concreto": 3
}

const TIPOS_LOTE := {
	"residencial": 1,
	"comercial": 2,
	"industrial": 3,
	"mixto": 4
}

const TIPOS_TECHO_VALIDOS := ["plano", "dos_aguas", "cuatro_aguas", "un_agua", "boveda", "diente_sierra"]

## IDs de modelo reales que entiende GeneradorModelosCiudad.gd (incluye alias).
const MODELOS_VALIDOS := {
	"casa_suburbana": true,
	"casa_moderna": true,
	"edificio_residencial": true,
	"tienda_barrio": true,
	"centro_comercial": true,
	"gasolinera": true,
	"garaje_camiones": true,
	"garaje_doble": true,
	"garaje_terminal": true,
	"garaje_moderno": true,
	"rascacielos": true,
	"bodega_industrial": true,
	"hospital": true,
	"estacion_bomberos": true,
	"plaza_parque": true,
	"fabrica_mensajeria": true,
	"zona_carga": true,
	"zona_descarga": true,
	"zona_alquiler_trailer": true,
	"casa_modular": true,
	"arbol_sabanero": true,
	"arbol_roble_3d": true,
	"arbol_palmera": true,
	"arbol_alto_silvestre": true,
	"arbol_frondoso": true,
	"arboleda_grupo": true,
	"arboleda_unidad": true,
	"arbol_roble": true,
	"arbol_pino": true,
	"arbusto_flores": true,
	"poste_luz": true,
	"semaforo": true,
	"senal_pare": true,
	"banca_parque": true
}


static func _rect_puntos(cx: float, cz: float, ancho: float, fondo: float, y: float) -> Array:
	var hw := ancho * 0.5
	var hd := fondo * 0.5
	return [
		[snappedf(cx - hw, 0.01), y, snappedf(cz - hd, 0.01)],
		[snappedf(cx + hw, 0.01), y, snappedf(cz - hd, 0.01)],
		[snappedf(cx + hw, 0.01), y, snappedf(cz + hd, 0.01)],
		[snappedf(cx - hw, 0.01), y, snappedf(cz + hd, 0.01)]
	]


static func _a_bool(s: String, defecto: bool = false) -> bool:
	var l := s.strip_edges().to_lower()
	if l in ["true", "si", "sí", "1", "on"]:
		return true
	if l in ["false", "no", "0", "off"]:
		return false
	return defecto


static func _validar_modelo(avisos: Array[String], i: int, id_modelo: String, contexto: String = "") -> void:
	if MODELOS_VALIDOS.has(id_modelo):
		return
	var sufijo := (" en " + contexto) if not contexto.is_empty() else ""
	avisos.append("Línea %d: modelo desconocido '%s'%s; usa un ID real del catálogo (se dibujará casa_suburbana por defecto)." % [i, id_modelo, sufijo])


static func compilar_dict(codigo: String) -> Dictionary:
	if codigo.begins_with("\ufeff"):
		codigo = codigo.substr(1)
	var mapa := {
		"formato": "NT_MAP",
		"version": 2,
		"nombre": "Mapa IA",
		"autor": "NuestraTierra-AI-DSL",
		"hora_dia": 12.0,
		"terreno_dir": "",
		"terreno_regiones": [],
		"objetos": [],
		"vegetacion_multimesh": [],
		"carreteras": [],
		"equipamiento_vias": [],
		"muros": [],
		"estacionamientos": [],
		"zonas_concreto": [],
		"gasolineras": [],
		"zonas_cs2": [],
		"cuerpos_agua": [],
		"spawn": {"posicion": [0.0, 1.0, 0.0], "rotacion_y": 0.0}
	}

	var puntos_via: Array = []
	var islas_rotonda: Array = []
	var rp_counter := 0
	var vias_creadas := 0
	var comandos_validos := 0
	var lineas := codigo.split("\n", false)
	var i := 0
	var errores: Array[String] = []
	var avisos: Array[String] = []

	while i < lineas.size():
		var raw := lineas[i].strip_edges()
		i += 1
		if raw.is_empty() or raw.begins_with("#") or raw.begins_with("//"):
			continue

		var tokens := _tokenizar(raw)
		if tokens.is_empty():
			continue
		var cmd := tokens[0].to_lower()
		var errores_antes := errores.size()

		match cmd:
			"mapa":
				if tokens.size() >= 2:
					mapa["nombre"] = tokens[1]
				else:
					errores.append("Línea %d: mapa \"Nombre\"" % i)
			"autor":
				if tokens.size() >= 2:
					mapa["autor"] = tokens[1]
				else:
					errores.append("Línea %d: autor \"Nombre\"" % i)
			"hora":
				if tokens.size() >= 2:
					var hora_val := tokens[1].to_float()
					if hora_val < 0.0 or hora_val > 24.0:
						avisos.append("Línea %d: hora %.1f fuera de rango 0..24; se ajustó." % [i, hora_val])
					mapa["hora_dia"] = clampf(hora_val, 0.0, 24.0)
				else:
					errores.append("Línea %d: hora 0..24" % i)
			"spawn":
				if tokens.size() >= 4:
					var sp_x := tokens[1].to_float()
					var sp_y := tokens[2].to_float()
					var sp_z := tokens[3].to_float()
					if sp_y < 0.5:
						avisos.append("Línea %d: spawn con y=%.2f; usa y >= 1.0 para evitar quedar enterrado." % [i, sp_y])
					mapa["spawn"] = {
						"posicion": [sp_x, sp_y, sp_z],
						"rotacion_y": tokens[4].to_float() if tokens.size() >= 5 else 0.0
					}
				else:
					errores.append("Línea %d: spawn x y z [rot_y]" % i)
			"objeto":
				if tokens.size() >= 5:
					var id_obj := tokens[1]
					_validar_modelo(avisos, i, id_obj)
					var esc := tokens[6].to_float() if tokens.size() >= 7 else 1.0
					var obj := {
						"id": id_obj,
						"posicion": [tokens[2].to_float(), tokens[3].to_float(), tokens[4].to_float()],
						"rotacion_y": tokens[5].to_float() if tokens.size() >= 6 else 0.0
					}
					if absf(esc - 1.0) > 0.001:
						obj["escala"] = [esc, esc, esc]
					(mapa["objetos"] as Array).append(obj)
				else:
					errores.append("Línea %d: objeto \"id\" x y z [rot_y] [escala]" % i)
			"casa_procedural":
				# casa_procedural x y z rot_y ancho fondo pisos tipo_techo [garaje] [balcon] [luz]
				if tokens.size() >= 9:
					var techo_casa := tokens[8].to_lower()
					if not (techo_casa in TIPOS_TECHO_VALIDOS):
						avisos.append("Línea %d: tipo_techo '%s' no válido; usa dos_aguas, plano o cuatro_aguas (se usó dos_aguas)." % [i, tokens[8]])
						techo_casa = "dos_aguas"
					var ancho_casa := tokens[5].to_float()
					var fondo_casa := tokens[6].to_float()
					if ancho_casa < 4.0 or ancho_casa > 36.0 or fondo_casa < 4.0 or fondo_casa > 30.0:
						avisos.append("Línea %d: dimensiones de casa fuera de rango; ancho 4..36 m y fondo 4..30 m." % i)
					var cfg_casa := {
						"ancho": clampf(ancho_casa, 4.0, 36.0),
						"fondo": clampf(fondo_casa, 4.0, 30.0),
						"pisos": clampi(tokens[7].to_int(), 1, 12),
						"tipo_techo": techo_casa,
						"tiene_garaje": _a_bool(tokens[9], false) if tokens.size() >= 10 else false,
						"tiene_balcon": _a_bool(tokens[10], false) if tokens.size() >= 11 else false,
						"luz_nocturna": _a_bool(tokens[11], true) if tokens.size() >= 12 else true,
						"forma": "rectangular",
						"altura_piso": 3.0,
						"ventanas_frente": 2,
						"ventanas_lados": 2,
						"ventanas_atras": 2
					}
					(mapa["objetos"] as Array).append({
						"id": "casa_modular",
						"posicion": [tokens[1].to_float(), tokens[2].to_float(), tokens[3].to_float()],
						"rotacion_y": tokens[4].to_float(),
						"config_casa": cfg_casa
					})
				else:
					errores.append("Línea %d: casa_procedural x y z rot_y ancho fondo pisos tipo_techo [garaje] [balcon] [luz]" % i)
			"fila":
				if tokens.size() >= 7:
					var id_mod := tokens[1]
					_validar_modelo(avisos, i, id_mod, "fila")
					var x1 := tokens[2].to_float()
					var z1 := tokens[3].to_float()
					var x2 := tokens[4].to_float()
					var z2 := tokens[5].to_float()
					var cant_pedida := tokens[6].to_int()
					if cant_pedida < 2:
						avisos.append("Línea %d: fila con cantidad %d; se ajustó a 2." % [i, cant_pedida])
					elif cant_pedida > 80:
						avisos.append("Línea %d: fila con %d elementos; divide la fila para mejor rendimiento." % [i, cant_pedida])
					var cant := maxi(2, cant_pedida)
					var y := tokens[7].to_float() if tokens.size() >= 8 else 0.0
					var rot_y := tokens[8].to_float() if tokens.size() >= 9 else 0.0
					for k in range(cant):
						var t := float(k) / float(cant - 1)
						(mapa["objetos"] as Array).append({
							"id": id_mod,
							"posicion": [snappedf(lerpf(x1, x2, t), 0.01), y, snappedf(lerpf(z1, z2, t), 0.01)],
							"rotacion_y": rot_y
						})
				else:
					errores.append("Línea %d: fila \"id\" x1 z1 x2 z2 cantidad [y] [rot_y]" % i)
			"via":
				# via tipo x1 y1 z1 x2 y2 z2 [superficie] [separador]
				if tokens.size() >= 8:
					var tipo_str := tokens[1].to_lower()
					if not TIPOS_VIA.has(tipo_str):
						avisos.append("Línea %d: tipo de vía desconocido '%s'; usa calle_2, avenida_4, autopista_6, nacional, trocha... (se usó calle_2)." % [i, tokens[1]])
					var tipo_id := int(TIPOS_VIA.get(tipo_str, 0))
					var sup_txt := tokens[8].to_lower()
					if tokens.size() >= 9 and not SUPERFICIES.has(sup_txt):
						avisos.append("Línea %d: superficie desconocida '%s'; usa asfalto, adoquin, recebo, arena, cemento o tierra (se usó asfalto)." % [i, tokens[8]])
					var sep_txt := tokens[9].to_lower()
					if tokens.size() >= 10 and not SEPARADORES.has(sep_txt):
						avisos.append("Línea %d: separador desconocido '%s'; usa ninguno, verde, jersey o concreto (se usó ninguno)." % [i, tokens[9]])
					var sup_id := int(SUPERFICIES.get(sup_txt, 0)) if tokens.size() >= 9 else 0
					var sep_id := int(SEPARADORES.get(sep_txt, 0)) if tokens.size() >= 10 else 0
					rp_counter += 1
					var n1 := "RP_%d" % rp_counter
					rp_counter += 1
					var n2 := "RP_%d" % rp_counter
					var p1 := Vector3(tokens[2].to_float(), tokens[3].to_float(), tokens[4].to_float())
					var p2 := Vector3(tokens[5].to_float(), tokens[6].to_float(), tokens[7].to_float())
					if p1.distance_to(p2) < 1.0:
						avisos.append("Línea %d: tramo de vía demasiado corto (%.2f m); separa los puntos al menos 10 m." % [i, p1.distance_to(p2)])
					vias_creadas += 1
					var yaw := rad_to_deg(atan2(p2.x - p1.x, p2.z - p1.z))
					var mag := clampf(p1.distance_to(p2) * 0.35, 4.0, 25.0)
					var d1 := {
						"nombre": n1,
						"posicion": [snappedf(p1.x, 0.01), snappedf(p1.y, 0.01), snappedf(p1.z, 0.01)],
						"rotacion": [0.0, snappedf(deg_to_rad(yaw), 0.001), 0.0],
						"prior_mag": snappedf(mag, 0.01),
						"next_mag": snappedf(mag, 0.01),
						"tipo_via": tipo_id,
						"next": n2,
						"trazo_recto": true
					}
					var d2 := {
						"nombre": n2,
						"posicion": [snappedf(p2.x, 0.01), snappedf(p2.y, 0.01), snappedf(p2.z, 0.01)],
						"rotacion": [0.0, snappedf(deg_to_rad(yaw), 0.001), 0.0],
						"prior_mag": snappedf(mag, 0.01),
						"next_mag": snappedf(mag, 0.01),
						"tipo_via": tipo_id,
						"prior": n1,
						"trazo_recto": true
					}
					if sup_id != 0:
						d1["superficie_via"] = sup_id
						d2["superficie_via"] = sup_id
					if sep_id != 0:
						d1["separador_tipo"] = sep_id
						d2["separador_tipo"] = sep_id
					puntos_via.append(d1)
					puntos_via.append(d2)
				else:
					errores.append("Línea %d: via tipo x1 y1 z1 x2 y2 z2 [superficie] [separador]" % i)
			"ruta":
				# ruta tipo superficie separador x1 y1 z1 x2 y2 z2 [x3 y3 z3 ...]
				if tokens.size() >= 10 and ((tokens.size() - 4) % 3 == 0):
					var tipo_r_str := tokens[1].to_lower()
					if not TIPOS_VIA.has(tipo_r_str):
						avisos.append("Línea %d: tipo de vía desconocido '%s' en ruta; se usó calle_2." % [i, tokens[1]])
					var sup_r_str := tokens[2].to_lower()
					if not SUPERFICIES.has(sup_r_str):
						avisos.append("Línea %d: superficie desconocida '%s' en ruta; se usó asfalto." % [i, tokens[2]])
					var sep_r_str := tokens[3].to_lower()
					if not SEPARADORES.has(sep_r_str):
						avisos.append("Línea %d: separador desconocido '%s' en ruta; se usó ninguno." % [i, tokens[3]])
					var tipo_r := int(TIPOS_VIA.get(tipo_r_str, 0))
					var sup_r := int(SUPERFICIES.get(sup_r_str, 0))
					var sep_r := int(SEPARADORES.get(sep_r_str, 0))
					var pts_r: Array[Vector3] = []
					for idx_p in range(4, tokens.size(), 3):
						pts_r.append(Vector3(tokens[idx_p].to_float(), tokens[idx_p + 1].to_float(), tokens[idx_p + 2].to_float()))
					for idx_seg in range(1, pts_r.size()):
						if pts_r[idx_seg].distance_to(pts_r[idx_seg - 1]) < 1.0:
							avisos.append("Línea %d: la ruta tiene dos puntos casi iguales; sepáralos al menos 10 m." % i)
							break
					vias_creadas += maxi(0, pts_r.size() - 1)
					var nombres_r: Array[String] = []
					for _k in range(pts_r.size()):
						rp_counter += 1
						nombres_r.append("RP_%d" % rp_counter)
					for k in range(pts_r.size()):
						var p_act: Vector3 = pts_r[k]
						var dir_v := Vector3.FORWARD
						if k == 0 and pts_r.size() > 1:
							dir_v = (pts_r[1] - p_act)
						elif k == pts_r.size() - 1 and pts_r.size() > 1:
							dir_v = (p_act - pts_r[k - 1])
						elif k > 0 and k < pts_r.size() - 1:
							dir_v = (pts_r[k + 1] - pts_r[k - 1])
						var yaw_r := atan2(dir_v.x, dir_v.z)
						var dist_ref := 20.0
						if k > 0:
							dist_ref = p_act.distance_to(pts_r[k - 1])
						elif pts_r.size() > 1:
							dist_ref = p_act.distance_to(pts_r[1])
						var mag_r := clampf(dist_ref * 0.35, 5.0, 28.0)
						var d_rp := {
							"nombre": nombres_r[k],
							"posicion": [snappedf(p_act.x, 0.01), snappedf(p_act.y, 0.01), snappedf(p_act.z, 0.01)],
							"rotacion": [0.0, snappedf(yaw_r, 0.001), 0.0],
							"prior_mag": snappedf(mag_r, 0.01),
							"next_mag": snappedf(mag_r, 0.01),
							"tipo_via": tipo_r,
							"trazo_recto": false
						}
						if k > 0:
							d_rp["prior"] = nombres_r[k - 1]
						if k < pts_r.size() - 1:
							d_rp["next"] = nombres_r[k + 1]
						if sup_r != 0:
							d_rp["superficie_via"] = sup_r
						if sep_r != 0:
							d_rp["separador_tipo"] = sep_r
						puntos_via.append(d_rp)
				else:
					errores.append("Línea %d: ruta tipo superficie separador x1 y1 z1 x2 y2 z2 [...]" % i)
			"lote":
				# lote tipo cx cz ancho fondo [rot_y] [ocupada] [y]
				if tokens.size() >= 6:
					var tipo_l_str := tokens[1].to_lower()
					if not TIPOS_LOTE.has(tipo_l_str) and not tokens[1].is_valid_int():
						avisos.append("Línea %d: tipo de lote desconocido '%s'; usa residencial, comercial, industrial o mixto." % [i, tokens[1]])
					var tipo_l := int(TIPOS_LOTE.get(tipo_l_str, tokens[1].to_int() if tokens[1].is_valid_int() else 1))
					var cx := tokens[2].to_float()
					var cz := tokens[3].to_float()
					var ancho := maxf(4.0, tokens[4].to_float())
					var fondo := maxf(4.0, tokens[5].to_float())
					var rot_y := tokens[6].to_float() if tokens.size() >= 7 else 0.0
					var ocupada := _a_bool(tokens[7], false) if tokens.size() >= 8 else false
					var y := tokens[8].to_float() if tokens.size() >= 9 else 0.0
					var clave := "ia_lote_%d_%d" % [int(round(cx)), int(round(cz))]
					(mapa["zonas_cs2"] as Array).append({
						"k": clave,
						"pts": _rect_puntos(cx, cz, ancho, fondo, y),
						"centro": [snappedf(cx, 0.01), y, snappedf(cz, 0.01)],
						"rot_y": snappedf(rot_y, 0.01),
						"tipo": tipo_l,
						"ocupada": ocupada
					})
				else:
					errores.append("Línea %d: lote tipo cx cz ancho fondo [rot_y] [ocupada] [y]" % i)
			"bosque":
				if tokens.size() >= 6:
					var id_arb := tokens[1]
					_validar_modelo(avisos, i, id_arb, "bosque (usa un ID de vegetación)")
					var cx := tokens[2].to_float()
					var cz := tokens[3].to_float()
					var radio := maxf(2.0, tokens[4].to_float())
					var cant_arb := tokens[5].to_int()
					if cant_arb > 150:
						avisos.append("Línea %d: bosque con %d árboles; usa máximo 150 por comando para buen rendimiento." % [i, cant_arb])
					var cant := clampi(cant_arb, 1, 200)
					var y := tokens[6].to_float() if tokens.size() >= 7 else 0.0
					var rng := RandomNumberGenerator.new()
					rng.seed = hash("%s_%f_%f_%d" % [id_arb, cx, cz, cant])
					for _k in range(cant):
						var ang := rng.randf_range(0.0, TAU)
						var dist := sqrt(rng.randf()) * radio
						var esc := rng.randf_range(0.82, 1.28)
						(mapa["objetos"] as Array).append({
							"id": id_arb,
							"posicion": [snappedf(cx + cos(ang) * dist, 0.01), y, snappedf(cz + sin(ang) * dist, 0.01)],
							"rotacion_y": snappedf(rng.randf_range(0.0, 360.0), 0.1),
							"escala": [snappedf(esc, 0.02), snappedf(esc, 0.02), snappedf(esc, 0.02)]
						})
				else:
					errores.append("Línea %d: bosque \"id\" cx cz radio cantidad [y]" % i)
			"gasolinera":
				# gasolinera cx cz ancho fondo [bahias] [surtidores] [altura_techo] [y]
				if tokens.size() >= 5:
					var cx := tokens[1].to_float()
					var cz := tokens[2].to_float()
					var ancho := maxf(12.0, tokens[3].to_float())
					var fondo := maxf(12.0, tokens[4].to_float())
					var bahias := clampi(tokens[5].to_int(), 1, 6) if tokens.size() >= 6 else 2
					var surt := clampi(tokens[6].to_int(), 1, 12) if tokens.size() >= 7 else 4
					var alt_t := tokens[7].to_float() if tokens.size() >= 8 else 5.2
					var y := tokens[8].to_float() if tokens.size() >= 9 else 0.0
					(mapa["gasolineras"] as Array).append({
						"puntos": _rect_puntos(cx, cz, ancho, fondo, y),
						"rotacion": 0.0,
						"altura_losa": 0.16,
						"adaptar_terreno": true,
						"cantidad_bahias": bahias,
						"cantidad_surtidores": surt,
						"tipo_techo": 0,
						"altura_techo": alt_t,
						"tipo_letrero": 0,
						"pos_letrero": [cx + ancho * 0.42, y, cz],
						"rotacion_letrero": 0.0,
						"color_primario": [0.86, 0.14, 0.14, 1.0],
						"color_secundario": [0.95, 0.72, 0.12, 1.0],
						"color_estructura": [0.88, 0.90, 0.92, 1.0],
						"lado_conexion": 0,
						"conexion_via": {},
						"finalizado": true
					})
				else:
					errores.append("Línea %d: gasolinera cx cz ancho fondo [bahias] [surtidores] [altura_techo] [y]" % i)
			"parqueo", "estacionamiento":
				# parqueo cx cz ancho fondo [tipo] [iluminacion] [arbolado] [y]
				if tokens.size() >= 5:
					var cx := tokens[1].to_float()
					var cz := tokens[2].to_float()
					var ancho := maxf(10.0, tokens[3].to_float())
					var fondo := maxf(10.0, tokens[4].to_float())
					var tipo := tokens[5].to_int() if tokens.size() >= 6 else 0
					var ilum := _a_bool(tokens[6], true) if tokens.size() >= 7 else true
					var arb := _a_bool(tokens[7], true) if tokens.size() >= 8 else true
					var y := tokens[8].to_float() if tokens.size() >= 9 else 0.0
					(mapa["estacionamientos"] as Array).append({
						"puntos": _rect_puntos(cx, cz, ancho, fondo, y),
						"tipo": tipo,
						"color_lineas": 0,
						"iluminacion": ilum,
						"arbolado": arb,
						"u_entrada": 0.50,
						"adaptar_terreno": true,
						"finalizado": true,
						"conexion_via": {}
					})
				else:
					errores.append("Línea %d: parqueo cx cz ancho fondo [tipo] [iluminacion] [arbolado] [y]" % i)
			"muro":
				# muro "id_muro" x1 z1 x2 z2 [escala_y] [y]
				if tokens.size() >= 6:
					var y := tokens[7].to_float() if tokens.size() >= 8 else 0.0
					(mapa["muros"] as Array).append({
						"id": tokens[1],
						"escala_y": tokens[6].to_float() if tokens.size() >= 7 else 1.0,
						"puntos": [
							[tokens[2].to_float(), y, tokens[3].to_float()],
							[tokens[4].to_float(), y, tokens[5].to_float()]
						]
					})
				else:
					errores.append("Línea %d: muro \"id_muro\" x1 z1 x2 z2 [escala_y] [y]" % i)
			"concreto":
				# concreto cx cz ancho fondo [acabado] [bordillo] [y]
				if tokens.size() >= 5:
					var cx := tokens[1].to_float()
					var cz := tokens[2].to_float()
					var ancho := maxf(4.0, tokens[3].to_float())
					var fondo := maxf(4.0, tokens[4].to_float())
					var acabado := tokens[5].to_int() if tokens.size() >= 6 else 0
					var bordillo := _a_bool(tokens[6], false) if tokens.size() >= 7 else false
					var y := tokens[7].to_float() if tokens.size() >= 8 else 0.0
					(mapa["zonas_concreto"] as Array).append({
						"puntos": _rect_puntos(cx, cz, ancho, fondo, y),
						"acabado": acabado,
						"altura_losa": 0.16,
						"bordillo": bordillo,
						"adaptar_terreno": true,
						"finalizado": true
					})
				else:
					errores.append("Línea %d: concreto cx cz ancho fondo [acabado] [bordillo] [y]" % i)
			"agua":
				# agua x y z radio [profundidad] [tipo]
				if tokens.size() >= 5:
					var ax := tokens[1].to_float()
					var ay := tokens[2].to_float()
					var az := tokens[3].to_float()
					(mapa["cuerpos_agua"] as Array).append({
						"tipo": tokens[6].to_int() if tokens.size() >= 7 else 0,
						"posicion": [ax, ay, az],
						"radio": maxf(4.0, tokens[4].to_float()),
						"profundidad": tokens[5].to_float() if tokens.size() >= 6 else 3.0,
						"puntos": []
					})
				else:
					errores.append("Línea %d: agua x y z radio [profundidad] [tipo]" % i)
			"rotonda":
				# rotonda x z radio salidas [carriles_anillo] [estilo_isla] [aceras] [rotacion_grados] [y]
				if tokens.size() >= 5:
					var rx := tokens[1].to_float()
					var rz := tokens[2].to_float()
					var rr := clampf(tokens[3].to_float(), 12.0, 50.0)
					var rsal := clampi(tokens[4].to_int(), 3, 12)
					var rcarr := clampi(tokens[5].to_int(), 1, 4) if tokens.size() >= 6 else 2
					var rest := tokens[6].to_lower() if tokens.size() >= 7 else "cesped"
					if not (rest in ["cesped", "concreto", "adoquin", "mini", "vacia"]):
						avisos.append("Línea %d: estilo_isla '%s' no válido; se usó 'cesped'." % [i, rest])
						rest = "cesped"
					var race := (tokens[7].to_lower() in ["1", "true", "si", "sí", "aceras"]) if tokens.size() >= 8 else false
					var rrot := tokens[8].to_float() if tokens.size() >= 9 else 0.0
					var ry := tokens[9].to_float() if tokens.size() >= 10 else 0.0
					var cfg_r := GeneradorRotondaProcedural.normalizar_config({
						"radio_anillo": rr,
						"num_salidas": rsal,
						"carriles_anillo": rcarr,
						"estilo_isla": rest,
						"aceras": race,
						"rotacion_y": deg_to_rad(rrot)
					})
					islas_rotonda.append({
						"posicion": [rx, ry, rz],
						"radio": float(cfg_r["radio_anillo"]),
						"salidas": int(cfg_r["num_salidas"]),
						"rotonda_id": "rot_es_%d" % (islas_rotonda.size() + 1),
						"config": cfg_r
					})
				else:
					errores.append("Línea %d: rotonda x z radio salidas [carriles_anillo] [estilo_isla] [aceras] [rotacion_grados] [y]" % i)
			_:
				errores.append("Línea %d: comando desconocido '%s'" % [i, cmd])

		if errores.size() == errores_antes:
			comandos_validos += 1

	if not puntos_via.is_empty() or not islas_rotonda.is_empty():
		mapa["carreteras"] = [{
			"formato": 2,
			"puntos": puntos_via,
			"intersecciones": [],
			"islas_rotonda": islas_rotonda
		}]

	var total_objetos := (mapa["objetos"] as Array).size()
	if total_objetos > 1500:
		avisos.append("El mapa tiene %d objetos; considera reducir la cantidad para buen rendimiento en móviles." % total_objetos)

	var resumen := {
		"lineas": comandos_validos,
		"vias": vias_creadas,
		"rotondas": islas_rotonda.size(),
		"objetos": total_objetos,
		"lotes": (mapa["zonas_cs2"] as Array).size(),
		"muros": (mapa["muros"] as Array).size(),
		"gasolineras": (mapa["gasolineras"] as Array).size(),
		"parqueos": (mapa["estacionamientos"] as Array).size(),
		"concreto": (mapa["zonas_concreto"] as Array).size(),
		"agua": (mapa["cuerpos_agua"] as Array).size()
	}

	return {"exito": errores.is_empty(), "errores": errores, "avisos": avisos, "resumen": resumen, "mapa": mapa}


static func validar_codigo(codigo: String) -> Dictionary:
	var res := compilar_dict(codigo)
	return {
		"exito": res.get("exito", false),
		"errores": res.get("errores", []),
		"avisos": res.get("avisos", []),
		"resumen": res.get("resumen", {})
	}


static func compilar_a_ntmap(codigo: String, ruta_salida: String) -> Dictionary:
	var res := compilar_dict(codigo)
	var txt := JSON.stringify(res["mapa"], "\t")
	var f := FileAccess.open(ruta_salida, FileAccess.WRITE)
	if not f:
		return {"exito": false, "errores": ["No se pudo escribir en: " + ruta_salida], "avisos": res.get("avisos", [])}
	f.store_string(txt)
	f.close()
	return {"exito": res["exito"], "errores": res["errores"], "avisos": res.get("avisos", []), "ruta": ruta_salida}


static func _tokenizar(linea: String) -> Array[String]:
	var out: Array[String] = []
	var actual := ""
	var en_comillas := false
	var n := linea.length()
	for idx in range(n):
		var ch := linea[idx]
		if ch == "\"":
			en_comillas = not en_comillas
			if not en_comillas:
				out.append(actual)
				actual = ""
			continue
		if not en_comillas:
			# Comentarios al final de la línea también son válidos.
			if ch == "#" or (ch == "/" and idx + 1 < n and linea[idx + 1] == "/"):
				break
			if ch == ",":
				# Coma decimal entre dígitos (1,5 -> 1.5); si no, separador de tokens.
				var prev_es_digito := idx > 0 and linea[idx - 1] >= "0" and linea[idx - 1] <= "9"
				var next_es_digito := idx + 1 < n and linea[idx + 1] >= "0" and linea[idx + 1] <= "9"
				if prev_es_digito and next_es_digito and not actual.is_empty():
					actual += "."
				else:
					if not actual.is_empty():
						out.append(actual)
						actual = ""
				continue
			if ch == " " or ch == "\t" or ch == "\r":
				if not actual.is_empty():
					out.append(actual)
					actual = ""
				continue
		actual += ch
	if not actual.is_empty():
		out.append(actual)
	return out
