#!/usr/bin/env python3
"""
compilar_ntdsl.py — Compilador completo de mapas en español (.ntdsl -> .ntmap)
Uso:
  python herramientas/compilar_ntdsl.py entrada.ntdsl salida.ntmap
"""
import json
import math
import random
import sys
from pathlib import Path

TIPOS_VIA = {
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
    "calle_3": 10,
}

SUPERFICIES = {
    "asfalto": 0,
    "adoquin": 3,
    "recebo": 4,
    "arena": 6,
    "cemento": 7,
    "tierra": 8,
}

SEPARADORES = {
    "ninguno": 0,
    "verde": 1, "bulevar": 1, "bulevar_verde": 1,
    "jersey": 2, "new_jersey": 2,
    "concreto": 3,
}

TIPOS_LOTE = {
    "residencial": 1,
    "comercial": 2,
    "industrial": 3,
    "mixto": 4,
}

TIPOS_TECHO_VALIDOS = ["plano", "dos_aguas", "cuatro_aguas"]

MODELOS_VALIDOS = {
    "casa_suburbana", "casa_moderna", "edificio_residencial", "tienda_barrio",
    "centro_comercial", "gasolinera", "garaje_camiones", "garaje_doble",
    "garaje_terminal", "garaje_moderno", "rascacielos", "bodega_industrial",
    "hospital", "estacion_bomberos", "plaza_parque", "fabrica_mensajeria",
    "zona_carga", "zona_descarga", "zona_alquiler_trailer", "casa_modular",
    "arbol_sabanero", "arbol_roble_3d", "arbol_palmera", "arbol_alto_silvestre",
    "arbol_frondoso", "arboleda_grupo", "arboleda_unidad", "arbol_roble",
    "arbol_pino", "arbusto_flores", "poste_luz", "semaforo", "senal_pare",
    "banca_parque",
}


def rect_puntos(cx: float, cz: float, ancho: float, fondo: float, y: float):
    hw, hd = ancho * 0.5, fondo * 0.5
    return [
        [round(cx - hw, 2), y, round(cz - hd, 2)],
        [round(cx + hw, 2), y, round(cz - hd, 2)],
        [round(cx + hw, 2), y, round(cz + hd, 2)],
        [round(cx - hw, 2), y, round(cz + hd, 2)],
    ]


def a_bool(s: str, defecto: bool = False) -> bool:
    l = s.strip().lower()
    if l in ("true", "si", "sí", "1", "on"):
        return True
    if l in ("false", "no", "0", "off"):
        return False
    return defecto


def tokenizar(linea: str):
    """Tokens separados por espacios/commas, respeta comillas, comentarios inline
    y acepta coma decimal entre dígitos (16,5 -> 16.5)."""
    out = []
    actual = ""
    en_comillas = False
    n = len(linea)
    i = 0
    while i < n:
        ch = linea[i]
        if ch == '"':
            en_comillas = not en_comillas
            if not en_comillas:
                out.append(actual)
                actual = ""
            i += 1
            continue
        if not en_comillas:
            if ch == "#" or (ch == "/" and i + 1 < n and linea[i + 1] == "/"):
                break
            if ch == ",":
                prev_d = i > 0 and linea[i - 1].isdigit()
                next_d = i + 1 < n and linea[i + 1].isdigit()
                if prev_d and next_d and actual:
                    actual += "."
                elif actual:
                    out.append(actual)
                    actual = ""
                i += 1
                continue
            if ch in (" ", "\t", "\r"):
                if actual:
                    out.append(actual)
                    actual = ""
                i += 1
                continue
        actual += ch
        i += 1
    if actual:
        out.append(actual)
    return out


def _validar_modelo(avisos, num, id_modelo, contexto=""):
    if id_modelo in MODELOS_VALIDOS:
        return
    sufijo = f" en {contexto}" if contexto else ""
    avisos.append(
        f"Línea {num}: modelo desconocido '{id_modelo}'{sufijo}; "
        f"usa un ID real del catálogo (se dibujará casa_suburbana por defecto)."
    )


def compilar_dict(codigo: str):
    if codigo.startswith("\ufeff"):
        codigo = codigo[1:]
    mapa = {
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
        "spawn": {"posicion": [0.0, 1.0, 0.0], "rotacion_y": 0.0},
    }
    puntos_via = []
    errores = []
    avisos = []
    vias_creadas = 0
    comandos_validos = 0
    rp_counter = 0

    for num, raw_line in enumerate(codigo.splitlines(), start=1):
        linea = raw_line.strip()
        if not linea or linea.startswith("#") or linea.startswith("//"):
            continue
        tokens = tokenizar(linea)
        if not tokens:
            continue
        cmd = tokens[0].lower()
        errores_antes = len(errores)

        if cmd == "mapa":
            if len(tokens) >= 2:
                mapa["nombre"] = tokens[1]
            else:
                errores.append(f'Línea {num}: mapa "Nombre"')
        elif cmd == "autor":
            if len(tokens) >= 2:
                mapa["autor"] = tokens[1]
            else:
                errores.append(f'Línea {num}: autor "Nombre"')
        elif cmd == "hora":
            if len(tokens) >= 2:
                h = float(tokens[1])
                if h < 0.0 or h > 24.0:
                    avisos.append(f"Línea {num}: hora {h:.1f} fuera de rango 0..24; se ajustó.")
                mapa["hora_dia"] = max(0.0, min(24.0, h))
            else:
                errores.append(f"Línea {num}: hora 0..24")
        elif cmd == "spawn":
            if len(tokens) >= 4:
                y = float(tokens[2])
                if y < 0.5:
                    avisos.append(
                        f"Línea {num}: spawn con y={y:.2f}; usa y >= 1.0 para evitar quedar enterrado."
                    )
                mapa["spawn"] = {
                    "posicion": [float(tokens[1]), y, float(tokens[3])],
                    "rotacion_y": float(tokens[4]) if len(tokens) >= 5 else 0.0,
                }
            else:
                errores.append(f"Línea {num}: spawn x y z [rot_y]")
        elif cmd == "objeto":
            if len(tokens) >= 5:
                _validar_modelo(avisos, num, tokens[1])
                obj = {
                    "id": tokens[1],
                    "posicion": [round(float(tokens[2]), 3), round(float(tokens[3]), 3), round(float(tokens[4]), 3)],
                    "rotacion_y": round(float(tokens[5]), 2) if len(tokens) >= 6 else 0.0,
                }
                if len(tokens) >= 7:
                    esc = round(float(tokens[6]), 3)
                    if abs(esc - 1.0) > 0.001:
                        obj["escala"] = [esc, esc, esc]
                mapa["objetos"].append(obj)
            else:
                errores.append(f'Línea {num}: objeto "id" x y z [rot_y] [escala]')
        elif cmd == "casa_procedural":
            if len(tokens) >= 9:
                techo = tokens[8].lower()
                if techo not in TIPOS_TECHO_VALIDOS:
                    avisos.append(
                        f"Línea {num}: tipo_techo '{tokens[8]}' no válido; usa dos_aguas, plano o cuatro_aguas (se usó dos_aguas)."
                    )
                    techo = "dos_aguas"
                ancho = float(tokens[5])
                fondo = float(tokens[6])
                if ancho < 4.0 or ancho > 36.0 or fondo < 4.0 or fondo > 30.0:
                    avisos.append(
                        f"Línea {num}: dimensiones de casa fuera de rango; ancho 4..36 m y fondo 4..30 m."
                    )
                mapa["objetos"].append({
                    "id": "casa_modular",
                    "posicion": [float(tokens[1]), float(tokens[2]), float(tokens[3])],
                    "rotacion_y": float(tokens[4]),
                    "config_casa": {
                        "ancho": max(4.0, min(36.0, ancho)),
                        "fondo": max(4.0, min(30.0, fondo)),
                        "pisos": max(1, min(12, int(tokens[7]))),
                        "tipo_techo": techo,
                        "tiene_garaje": a_bool(tokens[9], False) if len(tokens) >= 10 else False,
                        "tiene_balcon": a_bool(tokens[10], False) if len(tokens) >= 11 else False,
                        "luz_nocturna": a_bool(tokens[11], True) if len(tokens) >= 12 else True,
                        "forma": "rectangular",
                        "altura_piso": 3.0,
                        "ventanas_frente": 2,
                        "ventanas_lados": 2,
                        "ventanas_atras": 2,
                    },
                })
            else:
                errores.append(
                    f"Línea {num}: casa_procedural x y z rot_y ancho fondo pisos tipo_techo [garaje] [balcon] [luz]"
                )
        elif cmd == "fila":
            if len(tokens) >= 7:
                id_mod = tokens[1]
                _validar_modelo(avisos, num, id_mod, "fila")
                x1, z1, x2, z2 = map(float, tokens[2:6])
                cant_pedida = int(tokens[6])
                if cant_pedida < 2:
                    avisos.append(f"Línea {num}: fila con cantidad {cant_pedida}; se ajustó a 2.")
                elif cant_pedida > 80:
                    avisos.append(
                        f"Línea {num}: fila con {cant_pedida} elementos; divide la fila para mejor rendimiento."
                    )
                cant = max(2, cant_pedida)
                y = float(tokens[7]) if len(tokens) >= 8 else 0.0
                rot_y = float(tokens[8]) if len(tokens) >= 9 else 0.0
                for k in range(cant):
                    t = k / float(cant - 1)
                    mapa["objetos"].append({
                        "id": id_mod,
                        "posicion": [round(x1 + (x2 - x1) * t, 2), y, round(z1 + (z2 - z1) * t, 2)],
                        "rotacion_y": round(rot_y, 2),
                    })
            else:
                errores.append(f'Línea {num}: fila "id" x1 z1 x2 z2 cantidad [y] [rot_y]')
        elif cmd == "via":
            if len(tokens) >= 8:
                tipo_str = tokens[1].lower()
                if tipo_str not in TIPOS_VIA:
                    avisos.append(
                        f"Línea {num}: tipo de vía desconocido '{tokens[1]}'; usa calle_2, avenida_4, autopista_6, nacional, trocha... (se usó calle_2)."
                    )
                tipo_id = TIPOS_VIA.get(tipo_str, 0)
                sup_txt = tokens[8].lower() if len(tokens) >= 9 else "asfalto"
                if len(tokens) >= 9 and sup_txt not in SUPERFICIES:
                    avisos.append(
                        f"Línea {num}: superficie desconocida '{tokens[8]}'; usa asfalto, adoquin, recebo, arena, cemento o tierra (se usó asfalto)."
                    )
                sep_txt = tokens[9].lower() if len(tokens) >= 10 else "ninguno"
                if len(tokens) >= 10 and sep_txt not in SEPARADORES:
                    avisos.append(
                        f"Línea {num}: separador desconocido '{tokens[9]}'; usa ninguno, verde, jersey o concreto (se usó ninguno)."
                    )
                sup_id = SUPERFICIES.get(sup_txt, 0) if len(tokens) >= 9 else 0
                sep_id = SEPARADORES.get(sep_txt, 0) if len(tokens) >= 10 else 0
                x1, y1, z1, x2, y2, z2 = map(float, tokens[2:8])
                dist = math.sqrt((x2 - x1) ** 2 + (y2 - y1) ** 2 + (z2 - z1) ** 2)
                if dist < 1.0:
                    avisos.append(
                        f"Línea {num}: tramo de vía demasiado corto ({dist:.2f} m); separa los puntos al menos 10 m."
                    )
                vias_creadas += 1
                rp_counter += 1
                n1 = f"RP_{rp_counter}"
                rp_counter += 1
                n2 = f"RP_{rp_counter}"
                yaw = math.atan2(x2 - x1, z2 - z1)
                mag = round(max(4.0, min(25.0, dist * 0.35)), 2)
                d1 = {
                    "nombre": n1,
                    "posicion": [round(x1, 2), round(y1, 2), round(z1, 2)],
                    "rotacion": [0.0, round(yaw, 3), 0.0],
                    "prior_mag": mag,
                    "next_mag": mag,
                    "tipo_via": tipo_id,
                    "next": n2,
                    "trazo_recto": True,
                }
                d2 = {
                    "nombre": n2,
                    "posicion": [round(x2, 2), round(y2, 2), round(z2, 2)],
                    "rotacion": [0.0, round(yaw, 3), 0.0],
                    "prior_mag": mag,
                    "next_mag": mag,
                    "tipo_via": tipo_id,
                    "prior": n1,
                    "trazo_recto": True,
                }
                if sup_id != 0:
                    d1["superficie_via"] = sup_id
                    d2["superficie_via"] = sup_id
                if sep_id != 0:
                    d1["separador_tipo"] = sep_id
                    d2["separador_tipo"] = sep_id
                puntos_via.extend([d1, d2])
            else:
                errores.append(
                    f"Línea {num}: via tipo x1 y1 z1 x2 y2 z2 [superficie] [separador]"
                )
        elif cmd == "ruta":
            if len(tokens) >= 10 and ((len(tokens) - 4) % 3 == 0):
                tipo_r_str = tokens[1].lower()
                if tipo_r_str not in TIPOS_VIA:
                    avisos.append(
                        f"Línea {num}: tipo de vía desconocido '{tokens[1]}' en ruta; se usó calle_2."
                    )
                sup_r_str = tokens[2].lower()
                if sup_r_str not in SUPERFICIES:
                    avisos.append(
                        f"Línea {num}: superficie desconocida '{tokens[2]}' en ruta; se usó asfalto."
                    )
                sep_r_str = tokens[3].lower()
                if sep_r_str not in SEPARADORES:
                    avisos.append(
                        f"Línea {num}: separador desconocido '{tokens[3]}' en ruta; se usó ninguno."
                    )
                tipo_r = TIPOS_VIA.get(tipo_r_str, 0)
                sup_r = SUPERFICIES.get(sup_r_str, 0)
                sep_r = SEPARADORES.get(sep_r_str, 0)
                pts_r = [
                    (float(tokens[k]), float(tokens[k + 1]), float(tokens[k + 2]))
                    for k in range(4, len(tokens), 3)
                ]
                for idx_seg in range(1, len(pts_r)):
                    d_seg = math.sqrt(
                        (pts_r[idx_seg][0] - pts_r[idx_seg - 1][0]) ** 2
                        + (pts_r[idx_seg][1] - pts_r[idx_seg - 1][1]) ** 2
                        + (pts_r[idx_seg][2] - pts_r[idx_seg - 1][2]) ** 2
                    )
                    if d_seg < 1.0:
                        avisos.append(
                            f"Línea {num}: la ruta tiene dos puntos casi iguales; sepáralos al menos 10 m."
                        )
                        break
                vias_creadas += max(0, len(pts_r) - 1)
                nombres_r = []
                for _ in pts_r:
                    rp_counter += 1
                    nombres_r.append(f"RP_{rp_counter}")
                for k, p_act in enumerate(pts_r):
                    if k == 0:
                        dx, dz = pts_r[1][0] - p_act[0], pts_r[1][2] - p_act[2]
                        dist_ref = math.hypot(pts_r[1][0] - p_act[0], pts_r[1][2] - p_act[2])
                    elif k == len(pts_r) - 1:
                        dx, dz = p_act[0] - pts_r[k - 1][0], p_act[2] - pts_r[k - 1][2]
                        dist_ref = math.hypot(p_act[0] - pts_r[k - 1][0], p_act[2] - pts_r[k - 1][2])
                    else:
                        dx, dz = pts_r[k + 1][0] - pts_r[k - 1][0], pts_r[k + 1][2] - pts_r[k - 1][2]
                        dist_ref = math.hypot(p_act[0] - pts_r[k - 1][0], p_act[2] - pts_r[k - 1][2])
                    yaw_r = math.atan2(dx, dz)
                    mag_r = round(max(5.0, min(28.0, dist_ref * 0.35)), 2)
                    d_rp = {
                        "nombre": nombres_r[k],
                        "posicion": [round(p_act[0], 2), round(p_act[1], 2), round(p_act[2], 2)],
                        "rotacion": [0.0, round(yaw_r, 3), 0.0],
                        "prior_mag": mag_r,
                        "next_mag": mag_r,
                        "tipo_via": tipo_r,
                        "trazo_recto": False,
                    }
                    if k > 0:
                        d_rp["prior"] = nombres_r[k - 1]
                    if k < len(pts_r) - 1:
                        d_rp["next"] = nombres_r[k + 1]
                    if sup_r != 0:
                        d_rp["superficie_via"] = sup_r
                    if sep_r != 0:
                        d_rp["separador_tipo"] = sep_r
                    puntos_via.append(d_rp)
            else:
                errores.append(
                    f"Línea {num}: ruta tipo superficie separador x1 y1 z1 x2 y2 z2 [...]"
                )
        elif cmd == "lote":
            if len(tokens) >= 6:
                t_str = tokens[1].lower()
                if t_str not in TIPOS_LOTE and not tokens[1].isdigit():
                    avisos.append(
                        f"Línea {num}: tipo de lote desconocido '{tokens[1]}'; usa residencial, comercial, industrial o mixto."
                    )
                tipo_l = TIPOS_LOTE.get(t_str, int(tokens[1]) if tokens[1].isdigit() else 1)
                cx, cz = float(tokens[2]), float(tokens[3])
                ancho, fondo = max(4.0, float(tokens[4])), max(4.0, float(tokens[5]))
                rot_y = float(tokens[6]) if len(tokens) >= 7 else 0.0
                ocupada = a_bool(tokens[7], False) if len(tokens) >= 8 else False
                y = float(tokens[8]) if len(tokens) >= 9 else 0.0
                mapa["zonas_cs2"].append({
                    "k": f"ia_lote_{round(cx)}_{round(cz)}",
                    "pts": rect_puntos(cx, cz, ancho, fondo, y),
                    "centro": [round(cx, 2), y, round(cz, 2)],
                    "rot_y": round(rot_y, 2),
                    "tipo": tipo_l,
                    "ocupada": ocupada,
                })
            else:
                errores.append(f"Línea {num}: lote tipo cx cz ancho fondo [rot_y] [ocupada] [y]")
        elif cmd == "bosque":
            if len(tokens) >= 6:
                id_arb = tokens[1]
                _validar_modelo(avisos, num, id_arb, "bosque (usa un ID de vegetación)")
                cx, cz, radio = float(tokens[2]), float(tokens[3]), max(2.0, float(tokens[4]))
                cant_arb = int(tokens[5])
                if cant_arb > 150:
                    avisos.append(
                        f"Línea {num}: bosque con {cant_arb} árboles; usa máximo 150 por comando para buen rendimiento."
                    )
                cant = max(1, min(200, cant_arb))
                y = float(tokens[6]) if len(tokens) >= 7 else 0.0
                rng = random.Random(f"{id_arb}_{cx}_{cz}_{cant}")
                for _ in range(cant):
                    ang = rng.uniform(0.0, math.tau)
                    dist = math.sqrt(rng.random()) * radio
                    esc = round(rng.uniform(0.82, 1.28), 2)
                    mapa["objetos"].append({
                        "id": id_arb,
                        "posicion": [round(cx + math.cos(ang) * dist, 2), y, round(cz + math.sin(ang) * dist, 2)],
                        "rotacion_y": round(rng.uniform(0.0, 360.0), 1),
                        "escala": [esc, esc, esc],
                    })
            else:
                errores.append(f'Línea {num}: bosque "id" cx cz radio cantidad [y]')
        elif cmd == "gasolinera":
            if len(tokens) >= 5:
                cx, cz = float(tokens[1]), float(tokens[2])
                ancho, fondo = max(12.0, float(tokens[3])), max(12.0, float(tokens[4]))
                bahias = max(1, min(6, int(tokens[5]))) if len(tokens) >= 6 else 2
                surt = max(1, min(12, int(tokens[6]))) if len(tokens) >= 7 else 4
                alt_t = float(tokens[7]) if len(tokens) >= 8 else 5.2
                y = float(tokens[8]) if len(tokens) >= 9 else 0.0
                mapa["gasolineras"].append({
                    "puntos": rect_puntos(cx, cz, ancho, fondo, y),
                    "rotacion": 0.0,
                    "altura_losa": 0.16,
                    "adaptar_terreno": True,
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
                    "finalizado": True,
                })
            else:
                errores.append(
                    f"Línea {num}: gasolinera cx cz ancho fondo [bahias] [surtidores] [altura_techo] [y]"
                )
        elif cmd in ("parqueo", "estacionamiento"):
            if len(tokens) >= 5:
                cx, cz = float(tokens[1]), float(tokens[2])
                ancho, fondo = max(10.0, float(tokens[3])), max(10.0, float(tokens[4]))
                tipo = int(tokens[5]) if len(tokens) >= 6 else 0
                ilum = a_bool(tokens[6], True) if len(tokens) >= 7 else True
                arb = a_bool(tokens[7], True) if len(tokens) >= 8 else True
                y = float(tokens[8]) if len(tokens) >= 9 else 0.0
                mapa["estacionamientos"].append({
                    "puntos": rect_puntos(cx, cz, ancho, fondo, y),
                    "tipo": tipo,
                    "color_lineas": 0,
                    "iluminacion": ilum,
                    "arbolado": arb,
                    "u_entrada": 0.50,
                    "adaptar_terreno": True,
                    "finalizado": True,
                    "conexion_via": {},
                })
            else:
                errores.append(
                    f"Línea {num}: parqueo cx cz ancho fondo [tipo] [iluminacion] [arbolado] [y]"
                )
        elif cmd == "muro":
            if len(tokens) >= 6:
                y = float(tokens[7]) if len(tokens) >= 8 else 0.0
                mapa["muros"].append({
                    "id": tokens[1],
                    "escala_y": float(tokens[6]) if len(tokens) >= 7 else 1.0,
                    "puntos": [[float(tokens[2]), y, float(tokens[3])], [float(tokens[4]), y, float(tokens[5])]],
                })
            else:
                errores.append(f'Línea {num}: muro "id_muro" x1 z1 x2 z2 [escala_y] [y]')
        elif cmd == "concreto":
            if len(tokens) >= 5:
                cx, cz = float(tokens[1]), float(tokens[2])
                ancho, fondo = max(4.0, float(tokens[3])), max(4.0, float(tokens[4]))
                acabado = int(tokens[5]) if len(tokens) >= 6 else 0
                bordillo = a_bool(tokens[6], False) if len(tokens) >= 7 else False
                y = float(tokens[7]) if len(tokens) >= 8 else 0.0
                mapa["zonas_concreto"].append({
                    "puntos": rect_puntos(cx, cz, ancho, fondo, y),
                    "acabado": acabado,
                    "altura_losa": 0.16,
                    "bordillo": bordillo,
                    "adaptar_terreno": True,
                    "finalizado": True,
                })
            else:
                errores.append(f"Línea {num}: concreto cx cz ancho fondo [acabado] [bordillo] [y]")
        elif cmd == "agua":
            if len(tokens) >= 5:
                mapa["cuerpos_agua"].append({
                    "tipo": int(tokens[6]) if len(tokens) >= 7 else 0,
                    "posicion": [float(tokens[1]), float(tokens[2]), float(tokens[3])],
                    "radio": max(4.0, float(tokens[4])),
                    "profundidad": float(tokens[5]) if len(tokens) >= 6 else 3.0,
                    "puntos": [],
                })
            else:
                errores.append(f"Línea {num}: agua x y z radio [profundidad] [tipo]")
        else:
            errores.append(f"Línea {num}: comando desconocido '{cmd}'")

        if len(errores) == errores_antes:
            comandos_validos += 1

    if puntos_via:
        mapa["carreteras"] = [{
            "formato": 2,
            "puntos": puntos_via,
            "intersecciones": [],
            "islas_rotonda": [],
        }]

    total_objetos = len(mapa["objetos"])
    if total_objetos > 1500:
        avisos.append(
            f"El mapa tiene {total_objetos} objetos; considera reducir la cantidad para buen rendimiento en móviles."
        )

    resumen = {
        "lineas": comandos_validos,
        "vias": vias_creadas,
        "objetos": total_objetos,
        "lotes": len(mapa["zonas_cs2"]),
        "muros": len(mapa["muros"]),
        "gasolineras": len(mapa["gasolineras"]),
        "parqueos": len(mapa["estacionamientos"]),
        "concreto": len(mapa["zonas_concreto"]),
        "agua": len(mapa["cuerpos_agua"]),
    }
    return {
        "exito": len(errores) == 0,
        "errores": errores,
        "avisos": avisos,
        "resumen": resumen,
        "mapa": mapa,
    }


def compilar_ntdsl(texto: str):
    """Compatibilidad: devuelve (mapa, errores)."""
    res = compilar_dict(texto)
    return res["mapa"], res["errores"]


def main():
    if len(sys.argv) < 3:
        print("Uso: python herramientas/compilar_ntdsl.py entrada.ntdsl salida.ntmap")
        sys.exit(1)
    src = Path(sys.argv[1])
    dst = Path(sys.argv[2])
    res = compilar_dict(src.read_text(encoding="utf-8"))
    if res["errores"]:
        print("Errores:")
        for e in res["errores"]:
            print("  -", e)
    if res["avisos"]:
        print("Avisos:")
        for a in res["avisos"]:
            print("  -", a)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(json.dumps(res["mapa"], ensure_ascii=False, indent=2), encoding="utf-8")
    r = res["resumen"]
    print(
        f"OK -> {dst} | vias={r['vias']} | objetos={r['objetos']} | lotes={r['lotes']}"
        f" | gasolineras={r['gasolineras']} | parqueos={r['parqueos']} | agua={r['agua']}"
    )
    sys.exit(0 if res["exito"] else 2)


if __name__ == "__main__":
    main()
