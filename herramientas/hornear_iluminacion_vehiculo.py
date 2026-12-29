#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
hornear_iluminacion_vehiculo.py
Horneador de Sombras de Suelo 360° (PCSS + AO Hemisférico) y Refinador de Bake UV2
para Nuestra Tierra 2.0 (0 dependencias externas: solo numpy + Pillow).

Uso:
  1) Hornear sombra de suelo 360° desde cualquier .glb:
     python herramientas/hornear_iluminacion_vehiculo.py --glb modelos3d/vehiculos/.../T800_Alargada.glb --out modelos3d/vehiculos/.../textures/T800 --res 1024

  2) Refinar/mejorar una textura UV2 raytrace_bake.png existente (denoise + micro-contraste AO + dilatación UV):
     python herramientas/hornear_iluminacion_vehiculo.py --enhance-bake modelos3d/vehiculos/.../textures/T800_raytrace_bake.png

Formato de salida (compatible 100% con sombra_suelo_horneada.gdshader y AutoIluminacionVehiculo.gd):
  - <out>_ground_shadow_a.png : R=0°, G=60°, B=120°, A=AO de contacto (1=iluminado, 0=sombra)
  - <out>_ground_shadow_b.png : R=180°, G=240°, B=300°, A=Cenit (1=iluminado, 0=sombra)
  - <out>_ground_shadow_meta.json : tamaño exacto del PlaneMesh y centro XZ
"""

import argparse
import json
import math
import os
import struct
import time
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


# ═══════════════════════════════════════════════════════════════════════════════
# 1. Lector ligero de GLB (glTF 2.0 binario) con transformaciones de jerarquía
# ═══════════════════════════════════════════════════════════════════════════════

COMPONENT_DTYPES = {
    5120: np.int8,
    5121: np.uint8,
    5122: np.int16,
    5123: np.uint16,
    5125: np.uint32,
    5126: np.float32,
}

TYPE_COUNTS = {
    "SCALAR": 1,
    "VEC2": 2,
    "VEC3": 3,
    "VEC4": 4,
    "MAT4": 16,
}


def _quat_to_mat4(q: List[float]) -> np.ndarray:
    x, y, z, w = q
    m = np.eye(4, dtype=np.float64)
    m[0, 0] = 1 - 2 * (y * y + z * z)
    m[0, 1] = 2 * (x * y - z * w)
    m[0, 2] = 2 * (x * z + y * w)
    m[1, 0] = 2 * (x * y + z * w)
    m[1, 1] = 1 - 2 * (x * x + z * z)
    m[1, 2] = 2 * (y * z - x * w)
    m[2, 0] = 2 * (x * z - y * w)
    m[2, 1] = 2 * (y * z + x * w)
    m[2, 2] = 1 - 2 * (x * x + y * y)
    return m


def _node_local_matrix(node: dict) -> np.ndarray:
    if "matrix" in node:
        # glTF almacena matrices en orden column-major
        return np.array(node["matrix"], dtype=np.float64).reshape((4, 4)).T
    t = node.get("translation", [0.0, 0.0, 0.0])
    r = node.get("rotation", [0.0, 0.0, 0.0, 1.0])
    s = node.get("scale", [1.0, 1.0, 1.0])
    mt = np.eye(4, dtype=np.float64)
    mt[0, 3], mt[1, 3], mt[2, 3] = t[0], t[1], t[2]
    mr = _quat_to_mat4(r)
    ms = np.diag([s[0], s[1], s[2], 1.0])
    return mt @ mr @ ms


def _read_accessor(gltf: dict, bin_blob: bytes, accessor_idx: int) -> np.ndarray:
    acc = gltf["accessors"][accessor_idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    dtype = COMPONENT_DTYPES[acc["componentType"]]
    num_comp = TYPE_COUNTS[acc["type"]]
    count = acc["count"]
    byte_offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    byte_stride = bv.get("byteStride", 0)
    elem_size = np.dtype(dtype).itemsize * num_comp

    if byte_stride == 0 or byte_stride == elem_size:
        arr = np.frombuffer(bin_blob, dtype=dtype, count=count * num_comp, offset=byte_offset)
        return arr.reshape((count, num_comp)) if num_comp > 1 else arr.copy()

    # Stride intercalado
    out = np.empty((count, num_comp), dtype=dtype)
    for i in range(count):
        off = byte_offset + i * byte_stride
        out[i] = np.frombuffer(bin_blob, dtype=dtype, count=num_comp, offset=off)
    return out if num_comp > 1 else out.reshape((count,))


def cargar_triangulos_glb(glb_path: str) -> np.ndarray:
    """Devuelve un array (N, 3, 3) float32 con todos los triángulos en espacio local del vehículo."""
    with open(glb_path, "rb") as f:
        data = f.read()

    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        raise ValueError(f"El archivo no es un GLB válido: {glb_path}")

    offset = 12
    gltf_json = None
    bin_blob = b""
    while offset < length:
        chunk_len, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk_data = data[offset : offset + chunk_len]
        offset += chunk_len
        if chunk_type == b"JSON":
            gltf_json = json.loads(chunk_data.decode("utf-8"))
        elif chunk_type == b"BIN\x00":
            bin_blob = chunk_data

    if gltf_json is None:
        raise ValueError("GLB sin bloque JSON")

    nodes = gltf_json.get("nodes", [])
    meshes = gltf_json.get("meshes", [])
    scenes = gltf_json.get("scenes", [])
    scene_idx = gltf_json.get("scene", 0)
    roots = scenes[scene_idx].get("nodes", []) if scenes else list(range(len(nodes)))

    # Excluir mallas de sombras o planos auxiliares si existen dentro del GLB
    excluir_palabras = ("sombra", "shadow", "collider", "collision", "light_cone", "luz_cono")

    tris_list: List[np.ndarray] = []

    def recorrer(node_idx: int, parent_mat: np.ndarray) -> None:
        node = nodes[node_idx]
        name = str(node.get("name", "")).lower()
        local_mat = _node_local_matrix(node)
        world_mat = parent_mat @ local_mat

        if "mesh" in node and not any(k in name for k in excluir_palabras):
            mesh = meshes[node["mesh"]]
            mesh_name = str(mesh.get("name", "")).lower()
            if not any(k in mesh_name for k in excluir_palabras):
                for prim in mesh.get("primitives", []):
                    mode = prim.get("mode", 4)
                    if mode != 4:  # Solo TRIANGLES
                        continue
                    attrs = prim.get("attributes", {})
                    if "POSITION" not in attrs:
                        continue
                    pos = _read_accessor(gltf_json, bin_blob, attrs["POSITION"]).astype(np.float64)
                    # Transformar vértices al espacio raíz del vehículo
                    ones = np.ones((pos.shape[0], 1), dtype=np.float64)
                    pos_h = np.hstack([pos, ones])
                    pos_w = (pos_h @ world_mat.T)[:, :3].astype(np.float32)

                    if "indices" in prim:
                        idx = _read_accessor(gltf_json, bin_blob, prim["indices"]).astype(np.int64)
                        idx = idx[: (len(idx) // 3) * 3].reshape((-1, 3))
                        tris_list.append(pos_w[idx])
                    else:
                        n_tri = pos_w.shape[0] // 3
                        tris_list.append(pos_w[: n_tri * 3].reshape((n_tri, 3, 3)))

        for child in node.get("children", []):
            recorrer(child, world_mat)

    ident = np.eye(4, dtype=np.float64)
    for r in roots:
        recorrer(r, ident)

    if not tris_list:
        raise RuntimeError(f"No se encontraron triángulos válidos en {glb_path}")

    return np.concatenate(tris_list, axis=0)


# ═══════════════════════════════════════════════════════════════════════════════
# 2. Horneador de Sombras de Suelo 360° con Penumbra Física (PCSS Falsa) + AO
# ═══════════════════════════════════════════════════════════════════════════════

def _muestras_disco_vogel(n: int) -> List[Tuple[float, float]]:
    """Distribución de Vogel (espiral áurea) para muestreo de cono solar sin banding."""
    if n <= 1:
        return [(0.0, 0.0)]
    golden_angle = math.pi * (3.0 - math.sqrt(5.0))
    pts = []
    for i in range(n):
        r = math.sqrt((i + 0.5) / n)
        theta = i * golden_angle
        pts.append((r * math.cos(theta), r * math.sin(theta)))
    return pts


def _rasterizar_proyeccion(
    tris: np.ndarray,
    min_y: float,
    sun_dir: np.ndarray,
    bounds_x: Tuple[float, float],
    bounds_z: Tuple[float, float],
    res: int,
    max_height: Optional[float] = None,
) -> np.ndarray:
    """
    Proyecta todos los triángulos a lo largo de sun_dir sobre el plano y = min_y
    y devuelve una máscara float32 [res, res] donde 1.0 = ocluido, 0.0 = libre.
    """
    sx, sy, sz = float(sun_dir[0]), max(float(sun_dir[1]), 0.12), float(sun_dir[2])
    kx = sx / sy
    kz = sz / sy

    if max_height is not None:
        # Filtrar triángulos cuyo punto más bajo esté por debajo de max_height
        tri_min_y = tris[:, :, 1].min(axis=1)
        sub = tris[tri_min_y <= (min_y + max_height)]
    else:
        sub = tris

    if sub.shape[0] == 0:
        return np.zeros((res, res), dtype=np.float32)

    h = np.maximum(sub[:, :, 1] - min_y, 0.0)
    px = sub[:, :, 0] - h * kx
    pz = sub[:, :, 2] - h * kz

    x0, x1 = bounds_x
    z0, z1 = bounds_z
    u = (px - x0) / max(x1 - x0, 1e-5) * (res - 1)
    v = (pz - z0) / max(z1 - z0, 1e-5) * (res - 1)

    # Descartar triángulos completamente fuera del plano
    inside = (
        (u.max(axis=1) >= 0)
        & (u.min(axis=1) <= res - 1)
        & (v.max(axis=1) >= 0)
        & (v.min(axis=1) <= res - 1)
    )
    u = u[inside]
    v = v[inside]

    img = Image.new("L", (res, res), 0)
    draw = ImageDraw.Draw(img)
    # Empaquetar coordenadas en enteros para velocidad máxima en PIL
    coords = np.stack([u, v], axis=-1).astype(np.int32)
    poly_fn = draw.polygon
    for tri in coords:
        poly_fn(
            [(int(tri[0, 0]), int(tri[0, 1])),
             (int(tri[1, 0]), int(tri[1, 1])),
             (int(tri[2, 0]), int(tri[2, 1]))],
            fill=255,
        )

    return np.asarray(img, dtype=np.float32) / 255.0


def hornear_sombra_suelo_360(
    glb_path: str,
    out_prefix: str,
    res: int = 1024,
    cone_samples: int = 16,
    ao_samples: int = 24,
    elev_deg: float = 38.0,
    cone_deg: float = 6.5,
    plane_size_override: Optional[Tuple[float, float]] = None,
    center_xz_override: Optional[Tuple[float, float]] = None,
) -> Dict:
    t0 = time.time()
    print(f"[Baker] Cargando GLB: {glb_path}")
    tris = cargar_triangulos_glb(glb_path)
    print(f"[Baker] Triangulos cargados: {tris.shape[0]:,}")

    # Calcular AABB real del vehículo
    v_min = tris.reshape(-1, 3).min(axis=0)
    v_max = tris.reshape(-1, 3).max(axis=0)
    size = v_max - v_min
    min_y = float(v_min[1])
    height = float(size[1])

    if center_xz_override is not None:
        cx, cz = center_xz_override
    else:
        cx = float((v_min[0] + v_max[0]) * 0.5)
        cz = float((v_min[2] + v_max[2]) * 0.5)

    if plane_size_override is not None:
        pw, pd = plane_size_override
    else:
        # Margen suficiente para que la sombra proyectada a 38° nunca se corte en los bordes
        margen = max(height * 1.45, 2.2)
        pw = float(size[0] + margen * 2.0)
        pd = float(size[2] + margen * 2.0)

    bounds_x = (cx - pw * 0.5, cx + pw * 0.5)
    bounds_z = (cz - pd * 0.5, cz + pd * 0.5)

    # Renderizamos internamente a resolución limpia (512 o res) y aplicamos antialias suave
    work_res = min(res, 512) if res >= 512 else res
    vogel_cone = _muestras_disco_vogel(cone_samples)
    elev_rad = math.radians(elev_deg)
    cone_rad = math.radians(cone_deg)

    # ── 1. Hornear las 6 direcciones azimutales (0°, 60°, 120°, 180°, 240°, 300°) ──
    # Convención exacta de sombra_suelo_horneada.gdshader:
    # ang = atan(sun_loc.x, -sun_loc.z) => sun_x = sin(ang)*cos(elev), sun_z = -cos(ang)*cos(elev)
    canales_dir = []
    for idx_dir in range(6):
        ang_deg = idx_dir * 60.0
        ang_rad = math.radians(ang_deg)
        acc = np.zeros((work_res, work_res), dtype=np.float32)

        for ox, oy in vogel_cone:
            a_j = ang_rad + ox * cone_rad * 1.35
            e_j = max(math.radians(16.0), min(math.radians(82.0), elev_rad + oy * cone_rad))
            c_e = math.cos(e_j)
            s_dir = np.array([math.sin(a_j) * c_e, math.sin(e_j), -math.cos(a_j) * c_e], dtype=np.float32)
            acc += _rasterizar_proyeccion(tris, min_y, s_dir, bounds_x, bounds_z, work_res)

        occ = acc / float(len(vogel_cone))
        # Visibilidad = 1 - oclusión
        vis = np.clip(1.0 - occ, 0.0, 1.0)
        # Suavizado sutil de 1px para eliminar cualquier diente de sierra de rasterización
        vis_img = Image.fromarray((vis * 255.0).astype(np.uint8), mode="L")
        if work_res != res:
            vis_img = vis_img.resize((res, res), Image.Resampling.BICUBIC)
        vis_img = vis_img.filter(ImageFilter.GaussianBlur(radius=max(1.0, res / 512.0)))
        canales_dir.append(np.asarray(vis_img, dtype=np.uint8))
        print(f"  -> Sector {int(ang_deg):3d} deg horneado ({cone_samples} muestras PCSS)")

    # ── 2. Hornear Cenit (mediodía) con cono suave ──
    acc_zen = np.zeros((work_res, work_res), dtype=np.float32)
    zen_pts = _muestras_disco_vogel(max(12, cone_samples))
    for ox, oy in zen_pts:
        spread = 0.14
        s_dir = np.array([ox * spread, 1.0, oy * spread], dtype=np.float32)
        s_dir /= np.linalg.norm(s_dir)
        acc_zen += _rasterizar_proyeccion(tris, min_y, s_dir, bounds_x, bounds_z, work_res)
    vis_zen = np.clip(1.0 - acc_zen / float(len(zen_pts)), 0.0, 1.0)
    zen_img = Image.fromarray((vis_zen * 255.0).astype(np.uint8), mode="L")
    if work_res != res:
        zen_img = zen_img.resize((res, res), Image.Resampling.BICUBIC)
    zen_img = zen_img.filter(ImageFilter.GaussianBlur(radius=max(1.5, res / 380.0)))
    # Evitar alpha=0 exacto (min=5) para que fix_alpha_border de Godot NO sobrescriba los canales RGB
    canal_zenit = np.clip(np.asarray(zen_img, dtype=np.uint8), 5, 255)
    print("  -> Canal Cenit horneado")

    # ── 3. Hornear AO de Contacto Multicapa (llantas/bajos nítidos + chasis + carrocería difusa) ──
    # Capa A: contacto inmediato (0..0.38m: llantas, bajos de parachoques) -> muy nítido y profundo
    occ_low = np.zeros((work_res, work_res), dtype=np.float32)
    # Capa B: bajos del chasis (0..1.15m: ejes, tanques, chasis) -> oclusión media
    occ_mid = np.zeros((work_res, work_res), dtype=np.float32)
    # Capa C: volumen completo del vehículo -> penumbra ambiental suave
    occ_full = np.zeros((work_res, work_res), dtype=np.float32)

    golden_angle = math.pi * (3.0 - math.sqrt(5.0))
    for i in range(ao_samples):
        # Muestreo hemisférico estratificado (cosine-weighted)
        u_s = (i + 0.5) / float(ao_samples)
        theta = i * golden_angle
        # Elevación entre 28° y 86°
        sin_e = math.sqrt(0.22 + 0.76 * u_s)
        cos_e = math.sqrt(max(1.0 - sin_e * sin_e, 0.0))
        s_dir = np.array([math.cos(theta) * cos_e, sin_e, math.sin(theta) * cos_e], dtype=np.float32)

        occ_low += _rasterizar_proyeccion(tris, min_y, s_dir, bounds_x, bounds_z, work_res, max_height=0.42)
        occ_mid += _rasterizar_proyeccion(tris, min_y, s_dir, bounds_x, bounds_z, work_res, max_height=1.25)
        occ_full += _rasterizar_proyeccion(tris, min_y, s_dir, bounds_x, bounds_z, work_res, max_height=None)

    occ_low /= float(ao_samples)
    occ_mid /= float(ao_samples)
    occ_full /= float(ao_samples)

    # Mezcla de 3 escalas de AO (da ese contacto hiperrealista de juego AAA)
    img_low = Image.fromarray((np.clip(occ_low, 0.0, 1.0) * 255.0).astype(np.uint8), mode="L")
    img_mid = Image.fromarray((np.clip(occ_mid, 0.0, 1.0) * 255.0).astype(np.uint8), mode="L")
    img_full = Image.fromarray((np.clip(occ_full, 0.0, 1.0) * 255.0).astype(np.uint8), mode="L")

    if work_res != res:
        img_low = img_low.resize((res, res), Image.Resampling.BICUBIC)
        img_mid = img_mid.resize((res, res), Image.Resampling.BICUBIC)
        img_full = img_full.resize((res, res), Image.Resampling.BICUBIC)

    img_low = img_low.filter(ImageFilter.GaussianBlur(radius=max(1.5, res / 360.0)))
    img_mid = img_mid.filter(ImageFilter.GaussianBlur(radius=max(4.5, res / 120.0)))
    img_full = img_full.filter(ImageFilter.GaussianBlur(radius=max(10.0, res / 55.0)))

    a_low = np.asarray(img_low, dtype=np.float32) / 255.0
    a_mid = np.asarray(img_mid, dtype=np.float32) / 255.0
    a_full = np.asarray(img_full, dtype=np.float32) / 255.0

    # Combinación no-lineal: contacto fuerte en llantas + penumbra suave bajo carrocería
    ao_occ = np.clip(a_low * 0.65 + a_mid * 0.52 + a_full * 0.34, 0.0, 1.0)
    ao_occ = np.power(ao_occ, 0.88)
    vis_ao = np.clip(1.0 - ao_occ, 0.0, 1.0)
    # Evitar alpha=0 exacto (min=5) para que fix_alpha_border de Godot NO sobrescriba los canales RGB
    canal_ao = np.clip((vis_ao * 255.0).astype(np.uint8), 5, 255)
    print(f"  -> Canal AO de contacto horneado ({ao_samples} rayos hemisfericos x 3 escalas)")

    # Guardar ground_shadow_a.png (R=0, G=60, B=120, A=AO) y ground_shadow_b.png (R=180, G=240, B=300, A=Cenit)
    os.makedirs(os.path.dirname(os.path.abspath(out_prefix)), exist_ok=True)
    path_a = f"{out_prefix}_ground_shadow_a.png"
    path_b = f"{out_prefix}_ground_shadow_b.png"
    path_meta = f"{out_prefix}_ground_shadow_meta.json"

    arr_a = np.stack([canales_dir[0], canales_dir[1], canales_dir[2], canal_ao], axis=-1)
    arr_b = np.stack([canales_dir[3], canales_dir[4], canales_dir[5], canal_zenit], axis=-1)

    Image.fromarray(arr_a, mode="RGBA").save(path_a, optimize=True)
    Image.fromarray(arr_b, mode="RGBA").save(path_b, optimize=True)

    meta = {
        "source_glb": os.path.basename(glb_path),
        "resolution": res,
        "plane_size": [round(pw, 4), round(pd, 4)],
        "center_xz": [round(cx, 5), round(cz, 5)],
        "aabb_min": [round(float(v_min[0]), 4), round(float(v_min[1]), 4), round(float(v_min[2]), 4)],
        "aabb_max": [round(float(v_max[0]), 4), round(float(v_max[1]), 4), round(float(v_max[2]), 4)],
    }
    with open(path_meta, "w", encoding="utf-8") as mf:
        json.dump(meta, mf, indent=2)

    dt = time.time() - t0
    print(f"[Baker] Listo en {dt:.2f}s:")
    print(f"        {path_a}")
    print(f"        {path_b}")
    print(f"        {path_meta} (PlaneMesh.size = {meta['plane_size']}, center_xz = {meta['center_xz']})")
    return meta


# ═══════════════════════════════════════════════════════════════════════════════
# 3. Refinador de Texturas UV2 Horneadas (Denoise + Contraste AO + Padding UV)
# ═══════════════════════════════════════════════════════════════════════════════

def refinar_textura_bake_uv2(png_path: str, out_path: Optional[str] = None, padding_px: int = 0) -> str:
    """
    Mejora una textura UV2 raytrace_bake.png existente SIN dañar islas UV iluminadas:
    - Suavizado preservando bordes (elimina grano Monte-Carlo sin perder grietas/panelado).
    - Curva de micro-contraste realista en el canal A (AO) y canales direccionales RGB.
    - Nunca dilata píxeles oscuros sobre zonas blancas iluminadas (como puertas o techos).
    """
    t0 = time.time()
    out_file = out_path if out_path else png_path
    img = Image.open(png_path).convert("RGBA")
    arr = np.asarray(img, dtype=np.float32) / 255.0

    # 1. Denoise preservando bordes (filtro bilateral rápido por canal)
    suave = arr.copy()
    for c in range(4):
        ch = arr[:, :, c]
        pil_ch = Image.fromarray((np.clip(ch, 0.0, 1.0) * 255.0).astype(np.uint8), mode="L")
        blur_ch = np.asarray(pil_ch.filter(ImageFilter.GaussianBlur(radius=0.9)), dtype=np.float32) / 255.0
        diff = np.abs(ch - blur_ch)
        peso_blur = np.exp(-(diff * diff) / (2.0 * 0.06 * 0.06))
        suave[:, :, c] = ch * (1.0 - peso_blur * 0.55) + blur_ch * (peso_blur * 0.55)

    # 2. Realce sutil de profundidad en cavidades (AO canal A) y limpieza de sombras direccionales
    suave[:, :, 3] = np.clip(np.power(np.clip(suave[:, :, 3], 0.0, 1.0), 1.08), 0.02, 1.0)
    for c in range(3):
        suave[:, :, c] = np.clip(np.power(np.clip(suave[:, :, c], 0.0, 1.0), 1.04), 0.0, 1.0)

    out_u8 = (np.clip(suave, 0.0, 1.0) * 255.0).astype(np.uint8)
    Image.fromarray(out_u8, mode="RGBA").save(out_file, optimize=True)
    print(f"[Baker] Bake UV2 refinado en {time.time() - t0:.2f}s -> {out_file}")
    return out_file


def main() -> None:
    parser = argparse.ArgumentParser(description="Horneador realista de sombras 360° y bake UV2 para vehículos.")
    parser.add_argument("--glb", type=str, help="Ruta al archivo .glb del vehículo")
    parser.add_argument("--out", type=str, help="Prefijo de salida (genera _ground_shadow_a/b.png y _meta.json)")
    parser.add_argument("--res", type=int, default=1024, help="Resolución de salida (512 o 1024)")
    parser.add_argument("--cone-samples", type=int, default=16, help="Muestras de penumbra solar PCSS por sector")
    parser.add_argument("--ao-samples", type=int, default=24, help="Rayos hemisféricos de AO de contacto")
    parser.add_argument("--plane-w", type=float, default=None, help="Ancho fijo del PlaneMesh (opcional)")
    parser.add_argument("--plane-d", type=float, default=None, help="Largo fijo del PlaneMesh (opcional)")
    parser.add_argument("--center-x", type=float, default=None, help="Centro X fijo del PlaneMesh (opcional)")
    parser.add_argument("--center-z", type=float, default=None, help="Centro Z fijo del PlaneMesh (opcional)")
    parser.add_argument("--enhance-bake", type=str, help="Ruta a una textura UV2 raytrace_bake.png para refinar")
    parser.add_argument("--enhance-out", type=str, default=None, help="Ruta de salida opcional para --enhance-bake")
    args = parser.parse_args()

    if args.glb:
        if not args.out:
            base = os.path.splitext(args.glb)[0]
            args.out = base
        p_size = (args.plane_w, args.plane_d) if (args.plane_w and args.plane_d) else None
        c_xz = (args.center_x, args.center_z) if (args.center_x is not None and args.center_z is not None) else None
        hornear_sombra_suelo_360(
            glb_path=args.glb,
            out_prefix=args.out,
            res=args.res,
            cone_samples=args.cone_samples,
            ao_samples=args.ao_samples,
            plane_size_override=p_size,
            center_xz_override=c_xz,
        )

    if args.enhance_bake:
        refinar_textura_bake_uv2(args.enhance_bake, args.enhance_out)


if __name__ == "__main__":
    main()
