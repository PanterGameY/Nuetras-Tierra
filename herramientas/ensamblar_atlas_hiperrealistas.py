"""
Ensamblador de Atlas PBR Hiperrealistas (2048x2048, grilla 4x4 de 512x512)
para casas latinoamericanas comunes en Nuestra Tierra 2.0.

Combina:
  - Texturas existentes hiperrealistas del juego (Casas_2.png, Casas_3.png,
    Casas_4.png, ventanas.jpg, garaje_camiones_garaje_techo_metal.png).
  - Hojas fotorrealistas generadas para fachadas, puertas y ventanas.
  - Conversión a mosaicos tileables sin costuras (seamless) para fachadas.
  - Generación automática de mapas PBR: Normal, Roughness (con detección
    de vidrio rgh < 0.16 para reflejos Fresnel) y Emission nocturna.
"""

import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT_DIR, "recursos", "texturas_casas")
ART_DIR = r"C:\Users\johan\.gemini\antigravity\brain\281b9651-2eef-4583-a3c3-67ea2b25924d"
TRIMS_DIR = os.path.join(ROOT_DIR, "recursos", "texturas", "mapas", "06_atlases_trimsheets", "trimsheets_edificios")
ARCH_DIR = os.path.join(ROOT_DIR, "recursos", "texturas", "mapas", "03_arquitectura")
MOD_DIR = os.path.join(ROOT_DIR, "mundo", "editor_mapas", "modelos")

TILE = 512
GRID = 4
SIZE = TILE * GRID  # 2048


def _load_rgb(path: str) -> Image.Image:
    im = Image.open(path)
    if im.mode == "P" and "transparency" in im.info:
        im = im.convert("RGBA")
    if im.mode == "RGBA":
        bg = Image.new("RGB", im.size, (128, 128, 128))
        bg.paste(im, mask=im.split()[3])
        return bg
    return im.convert("RGB")


def _quad(img: Image.Image, q_idx: int, margin_frac: float = 0.0) -> Image.Image:
    """Extrae un cuadrante (0=TL, 1=TR, 2=BL, 3=BR) de una imagen 2x2."""
    w, h = img.size
    hw, hh = w // 2, h // 2
    r, c = divmod(q_idx, 2)
    x0, y0 = c * hw, r * hh
    x1, y1 = x0 + hw, y0 + hh
    mx = int(hw * margin_frac)
    my = int(hh * margin_frac)
    return img.crop((x0 + mx, y0 + my, x1 - mx, y1 - my))


def _quad_box(img: Image.Image, q_idx: int, box_frac: tuple) -> Image.Image:
    """Extrae una sub-región normalizada (fx0, fy0, fx1, fy1) dentro de un cuadrante 2x2."""
    q = _quad(img, q_idx, 0.0)
    w, h = q.size
    fx0, fy0, fx1, fy1 = box_frac
    return q.crop((int(w * fx0), int(h * fy0), int(w * fx1), int(h * fy1)))


def _detrend_vertical(arr: np.ndarray) -> np.ndarray:
    """Elimina gradientes suaves de iluminación vertical antes de hacer seamless."""
    row_mean = np.mean(arr, axis=1, keepdims=True)  # (H, 1, 3)
    global_mean = np.mean(row_mean, axis=0, keepdims=True)
    # Suavizar el perfil vertical para conservar detalles locales (nudos/juntas)
    h = arr.shape[0]
    k = max(15, h // 6)
    if k % 2 == 0:
        k += 1
    pad = k // 2
    padded = np.pad(row_mean, ((pad, pad), (0, 0), (0, 0)), mode="edge")
    smooth_row = np.convolve(padded[:, 0, 0], np.ones(k) / k, mode="valid")[:, None, None]
    smooth_row_g = np.convolve(padded[:, 0, 1], np.ones(k) / k, mode="valid")[:, None, None]
    smooth_row_b = np.convolve(padded[:, 0, 2], np.ones(k) / k, mode="valid")[:, None, None]
    smooth_prof = np.concatenate([smooth_row, smooth_row_g, smooth_row_b], axis=2)
    return np.clip(arr * (global_mean / np.maximum(smooth_prof, 0.1)), 0.0, 1.0)


def _make_seamless(arr: np.ndarray, blend_frac: float = 0.16, vertical_stripes: bool = False) -> np.ndarray:
    """Hace un tile 512x512 seamless en X e Y mediante offset + mezcla cosenoidal suave."""
    if vertical_stripes:
        arr = _detrend_vertical(arr)
    h, w, _ = arr.shape
    bw = max(16, int(w * blend_frac))
    bh = max(16, int(h * (0.28 if vertical_stripes else blend_frac)))

    # Paso 1: seamless horizontal (roll w//2)
    rolled_x = np.roll(arr, w // 2, axis=1)
    mask_x = np.zeros(w, dtype=np.float32)
    ramp_x = 0.5 * (1.0 - np.cos(np.pi * np.linspace(0.0, 1.0, bw, dtype=np.float32)))
    cx = w // 2
    mask_x[cx - bw : cx] = ramp_x
    mask_x[cx : cx + bw] = ramp_x[::-1]
    res = arr * (1.0 - mask_x[None, :, None]) + rolled_x * mask_x[None, :, None]
    # Restaurar bordes originales con roll inverso para que izquierda==derecha
    res = np.roll(res, w // 2, axis=1)

    # Paso 2: seamless vertical (roll h//2)
    rolled_y = np.roll(res, h // 2, axis=0)
    mask_y = np.zeros(h, dtype=np.float32)
    ramp_y = 0.5 * (1.0 - np.cos(np.pi * np.linspace(0.0, 1.0, bh, dtype=np.float32)))
    cy = h // 2
    mask_y[cy - bh : cy] = ramp_y
    mask_y[cy : cy + bh] = ramp_y[::-1]
    res = res * (1.0 - mask_y[:, None, None]) + rolled_y * mask_y[:, None, None]
    res = np.roll(res, h // 2, axis=0)
    return np.clip(res, 0.0, 1.0)


def _normalize_tintable(arr: np.ndarray, target_mean: float = 0.84) -> np.ndarray:
    """Neutraliza saturación excesiva y ajusta luminancia media para que COLOR.rgb tiña limpio."""
    lum = np.mean(arr, axis=2, keepdims=True)
    # Desaturación parcial (mantiene micro-variación cálida/fría natural)
    neutral = arr * 0.25 + lum * 0.75
    cur_mean = max(float(np.mean(neutral)), 0.15)
    scale = target_mean / cur_mean
    # Evitar quemar blancos manteniendo contraste
    scaled = 1.0 - np.power(np.clip(1.0 - neutral * scale, 0.0, 1.0), 1.0)
    return np.clip(neutral * scale, 0.0, 0.98)


def _height_to_normal(height: np.ndarray, strength: float = 3.2) -> np.ndarray:
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    nz = np.ones_like(height)
    length = np.sqrt(dx * dx + dy * dy + nz * nz) + 1e-6
    nx = -dx / length
    ny = -dy / length
    nz = nz / length
    rgb = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    return (np.clip(rgb, 0.0, 1.0) * 255.0).astype(np.uint8)


def _compute_facade_pbr(alb: np.ndarray, base_rgh: float, rgh_var: float, nrm_strength: float):
    """Genera height/normal y roughness realistas a partir del albedo de fachada."""
    lum = 0.299 * alb[..., 0] + 0.587 * alb[..., 1] + 0.114 * alb[..., 2]
    img_l = Image.fromarray((np.clip(lum, 0, 1) * 255).astype(np.uint8), mode="L")
    blur_soft = np.asarray(img_l.filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32) / 255.0
    blur_macro = np.asarray(img_l.filter(ImageFilter.GaussianBlur(14.0)), dtype=np.float32) / 255.0
    # Detalle local + relieve general
    detail = blur_soft - blur_macro
    height = np.clip(0.5 + detail * 1.4 + (blur_soft - 0.5) * 0.45, 0.0, 1.0)
    nrm = _height_to_normal(height, nrm_strength)
    # Zonas oscuras (juntas/mortero/grietas) son más rugosas
    rgh = np.clip(base_rgh + (0.5 - lum) * rgh_var, 0.25, 0.97)
    return nrm, (rgh * 255.0).astype(np.uint8)


def _detect_glass_mask(alb: np.ndarray, is_window: bool) -> np.ndarray:
    """Detecta zonas de vidrio para asignar roughness < 0.16 (reflejos Fresnel) y emisión."""
    lum = 0.299 * alb[..., 0] + 0.587 * alb[..., 1] + 0.114 * alb[..., 2]
    mx = np.max(alb, axis=2)
    mn = np.min(alb, axis=2)
    sat = (mx - mn) / (mx + 1e-4)

    # Gradiente local bajo (el vidrio es liso comparado con madera/rejas/marcos)
    gx = np.abs(np.roll(lum, -1, axis=1) - np.roll(lum, 1, axis=1))
    gy = np.abs(np.roll(lum, -1, axis=0) - np.roll(lum, 1, axis=0))
    grad = np.sqrt(gx * gx + gy * gy)

    if is_window:
        # En ventanas: zonas oscuras o gris-azuladas lisas (incluye reflejos suaves de cielo/interior)
        glass = (lum < 0.52) & (sat < 0.38) & (grad < 0.14)
    else:
        # En puertas: solo paneles de vidrio muy oscuros y lisos
        glass = (lum < 0.28) & (sat < 0.26) & (grad < 0.09)

    # Limpieza morfológica: rellenar huecos pequeños y eliminar ruido aislado
    g_img = Image.fromarray((glass.astype(np.uint8) * 255), mode="L")
    g_img = g_img.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    g_img = g_img.filter(ImageFilter.MedianFilter(3))
    return (np.asarray(g_img, dtype=np.float32) / 255.0) > 0.5


def _compute_opening_pbr(alb: np.ndarray, is_window: bool, has_glass: bool, nrm_strength: float = 3.0):
    lum = 0.299 * alb[..., 0] + 0.587 * alb[..., 1] + 0.114 * alb[..., 2]
    img_l = Image.fromarray((np.clip(lum, 0, 1) * 255).astype(np.uint8), mode="L")
    blur_soft = np.asarray(img_l.filter(ImageFilter.GaussianBlur(1.0)), dtype=np.float32) / 255.0
    blur_macro = np.asarray(img_l.filter(ImageFilter.GaussianBlur(12.0)), dtype=np.float32) / 255.0

    glass_mask = _detect_glass_mask(alb, is_window) if has_glass else np.zeros((TILE, TILE), dtype=bool)

    height = np.clip(0.5 + (blur_soft - blur_macro) * 1.2 + (blur_soft - 0.5) * 0.4, 0.0, 1.0)
    # El vidrio es plano
    height = np.where(glass_mask, 0.35, height)
    nrm = _height_to_normal(height, nrm_strength)

    rgh = np.clip(0.68 + (0.5 - lum) * 0.25, 0.35, 0.92)
    rgh = np.where(glass_mask, 0.07, rgh)  # < 0.16 activa reflejo Fresnel en casa_modular.gdshader

    emi = None
    if is_window:
        emi = np.zeros((TILE, TILE, 3), dtype=np.float32)
        if has_glass:
            # Brillo cálido interior sutil con variación vertical (cortina/luz arriba)
            yy = np.linspace(1.0, 0.45, TILE, dtype=np.float32)[:, None]
            glow = glass_mask.astype(np.float32) * yy
            emi[..., 0] = glow * 1.00
            emi[..., 1] = glow * 0.82
            emi[..., 2] = glow * 0.52
        emi = (np.clip(emi, 0.0, 1.0) * 255.0).astype(np.uint8)

    return nrm, (rgh * 255.0).astype(np.uint8), emi


def _place_tile(buf_a, buf_n, buf_r, idx: int, alb_f: np.ndarray, nrm_u8: np.ndarray, rgh_u8: np.ndarray, buf_e=None, emi_u8=None):
    row, col = divmod(idx, GRID)
    y0, y1 = row * TILE, (row + 1) * TILE
    x0, x1 = col * TILE, (col + 1) * TILE
    buf_a[y0:y1, x0:x1] = (np.clip(alb_f, 0.0, 1.0) * 255.0).astype(np.uint8)
    buf_n[y0:y1, x0:x1] = nrm_u8
    buf_r[y0:y1, x0:x1] = rgh_u8
    if buf_e is not None and emi_u8 is not None:
        buf_e[y0:y1, x0:x1] = emi_u8


def build_fachadas():
    f1 = _load_rgb(os.path.join(ART_DIR, "fachadas_1_1797863665606.jpg"))
    f2 = _load_rgb(os.path.join(ART_DIR, "fachadas_2_1797863665399.jpg"))
    f3 = _load_rgb(os.path.join(ART_DIR, "fachadas_3_1797863669330.jpg"))
    f4 = _load_rgb(os.path.join(ART_DIR, "fachadas_4_1797863680731.jpg"))
    lamina_game = _load_rgb(os.path.join(MOD_DIR, "garaje_camiones_garaje_techo_metal.png"))

    # (source_img, tintable, target_mean, base_rgh, rgh_var, nrm_strength, vertical_stripes)
    specs = [
        (_quad(f1, 0, 0.03), True,  0.88, 0.84, 0.14, 2.0, False),  # 0: Estuco Liso
        (_quad(f1, 1, 0.03), True,  0.84, 0.88, 0.16, 4.0, False),  # 1: Pañete Rústico / Bahareque
        (_quad(f1, 2, 0.03), False, 0.00, 0.82, 0.20, 5.2, False),  # 2: Ladrillo a la Vista
        (_quad(f1, 3, 0.03), True,  0.88, 0.78, 0.18, 4.8, False),  # 3: Ladrillo Pintado
        (_quad(f2, 0, 0.03), True,  0.80, 0.82, 0.16, 3.6, False),  # 4: Concreto Visto
        (_quad(f2, 1, 0.03), True,  0.84, 0.68, 0.22, 4.2, False),  # 5: Madera Horizontal
        (_quad(f4, 0, 0.03), False, 0.00, 0.72, 0.22, 4.8, True),   # 6: Madera Tablón Rústico
        (_quad(f2, 2, 0.03), False, 0.00, 0.82, 0.20, 5.8, False),  # 7: Piedra Laja Andina
        (_quad(f2, 3, 0.03), True,  0.85, 0.84, 0.18, 4.6, False),  # 8: Piedra Sillar Colonial
        (_quad(f4, 1, 0.03), True,  0.88, 0.42, 0.18, 2.4, False),  # 9: Mármol / Travertino
        (_quad(f4, 2, 0.03), True,  0.84, 0.56, 0.20, 4.0, True),   # 10: Paneles Ranurados
        (_quad(f3, 0, 0.03), False, 0.00, 0.66, 0.22, 5.2, True),   # 11: Guadua / Bambú
        (lamina_game,        True,  0.82, 0.46, 0.24, 4.5, True),   # 12: Lámina Acanalada (reutilizada del juego)
        (_quad(f3, 1, 0.03), True,  0.83, 0.88, 0.16, 4.2, False),  # 13: Graniplast Texturizado
        (_quad(f3, 2, 0.03), True,  0.86, 0.44, 0.22, 3.6, False),  # 14: Cerámica Exterior
        (_quad(f3, 3, 0.03), True,  0.78, 0.86, 0.14, 3.0, False),  # 15: Zócalo Concreto Base
    ]

    alb = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    nrm = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    rgh = np.zeros((SIZE, SIZE), dtype=np.uint8)

    for idx, (src, tintable, tmean, brgh, rvar, nstr, vstripes) in enumerate(specs):
        tile_img = src.resize((TILE, TILE), Image.Resampling.LANCZOS)
        arr = np.asarray(tile_img, dtype=np.float32) / 255.0
        arr = _make_seamless(arr, 0.14, vertical_stripes=vstripes)
        if tintable:
            arr = _normalize_tintable(arr, tmean)
        n_u8, r_u8 = _compute_facade_pbr(arr, brgh, rvar, nstr)
        _place_tile(alb, nrm, rgh, idx, arr, n_u8, r_u8)

    Image.fromarray(alb).save(os.path.join(OUT_DIR, "atlas_fachadas_albedo.png"))
    Image.fromarray(nrm).save(os.path.join(OUT_DIR, "atlas_fachadas_normal.png"))
    Image.fromarray(rgh, mode="L").save(os.path.join(OUT_DIR, "atlas_fachadas_roughness.png"))
    print("Saved atlas_fachadas_*")


def build_puertas():
    p1 = _load_rgb(os.path.join(ART_DIR, "puertas_1_1797863668401.jpg"))
    p2 = _load_rgb(os.path.join(ART_DIR, "puertas_2_v2_1797863716172.jpg"))
    p3 = _load_rgb(os.path.join(ART_DIR, "puertas_3_1797863681049.jpg"))
    p4 = _load_rgb(os.path.join(ART_DIR, "puertas_4_1797863691089.jpg"))
    c3 = _load_rgb(os.path.join(TRIMS_DIR, "Casas_3.png"))

    def _sharp(im: Image.Image) -> Image.Image:
        return im.resize((TILE, TILE), Image.Resampling.LANCZOS).filter(
            ImageFilter.UnsharpMask(radius=1.4, percent=105, threshold=2)
        )

    # Recortes ceñidos al marco/hoja (0..1 sin bordes de pared) + puertas reales de Casas_3.png
    crops = [
        (_quad_box(p1, 0, (0.12, 0.05, 0.88, 0.98)), False),  # 0: Colonial Tallada Doble
        (_quad_box(p1, 1, (0.19, 0.06, 0.81, 0.98)), False),  # 1: Tradicional Paisa Postigo
        (_quad_box(p1, 2, (0.15, 0.05, 0.85, 0.98)), True),   # 2: Moderna Madera y Vidrio
        (_quad_box(p3, 0, (0.11, 0.02, 0.89, 0.99)), True),   # 3: Minimalista Pivotante
        (_quad_box(p1, 3, (0.20, 0.05, 0.80, 0.98)), True),   # 4: Residencial con Reja (recorte ceñido)
        (_quad_box(p3, 1, (0.06, 0.04, 0.94, 0.98)), True),   # 5: Vidrio Doble Comercial
        (_quad_box(p2, 0, (0.02, 0.02, 0.98, 0.98)), False),  # 6: Cortina Santamaría
        (_quad_box(p2, 1, (0.01, 0.01, 0.99, 0.99)), True),   # 7: Garaje Seccional Moderno
        (_quad_box(p3, 2, (0.02, 0.03, 0.98, 0.99)), False),  # 8: Portón Madera Hacienda
        (_quad_box(p3, 3, (0.17, 0.12, 0.83, 0.99)), False),  # 9: Arco Colonial Antigua
        (_quad_box(p4, 0, (0.10, 0.07, 0.90, 0.97)), False),  # 10: Rústica de Tablones
        (_quad_box(p2, 3, (0.02, 0.02, 0.98, 0.98)), True),   # 11: Metálica Económica (acero barrio)
        (_quad_box(p4, 1, (0.15, 0.04, 0.85, 0.98)), True),   # 12: Clásica con Montante
        (_quad_box(p4, 2, (0.07, 0.06, 0.93, 0.96)), True),   # 13: Corrediza de Cristal
        (_quad_box(p2, 2, (0.01, 0.01, 0.99, 0.99)), True),   # 14: Portón Barrio Metálico
        (_quad_box(p4, 3, (0.11, 0.06, 0.89, 0.98)), True),   # 15: Hierro Forjado y Cristal
    ]

    alb = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    nrm = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    rgh = np.zeros((SIZE, SIZE), dtype=np.uint8)

    for idx, (src, has_glass) in enumerate(crops):
        tile_img = src.resize((TILE, TILE), Image.Resampling.LANCZOS)
        arr = np.asarray(tile_img, dtype=np.float32) / 255.0
        n_u8, r_u8, _ = _compute_opening_pbr(arr, is_window=False, has_glass=has_glass, nrm_strength=3.4)
        _place_tile(alb, nrm, rgh, idx, arr, n_u8, r_u8)

    Image.fromarray(alb).save(os.path.join(OUT_DIR, "atlas_puertas_albedo.png"))
    Image.fromarray(nrm).save(os.path.join(OUT_DIR, "atlas_puertas_normal.png"))
    Image.fromarray(rgh, mode="L").save(os.path.join(OUT_DIR, "atlas_puertas_roughness.png"))
    print("Saved atlas_puertas_*")


def build_ventanas():
    v2 = _load_rgb(os.path.join(ART_DIR, "ventanas_2_v2_1797863688968.jpg"))
    v3 = _load_rgb(os.path.join(ART_DIR, "ventanas_3_1797863693201.jpg"))
    v4 = _load_rgb(os.path.join(ART_DIR, "ventanas_4_1797863683137.jpg"))

    # Texturas existentes hiperrealistas del juego
    c2 = _load_rgb(os.path.join(TRIMS_DIR, "Casas_2.png"))
    c3 = _load_rgb(os.path.join(TRIMS_DIR, "Casas_3.png"))
    c4 = _load_rgb(os.path.join(TRIMS_DIR, "Casas_4.png"))
    vj = _load_rgb(os.path.join(ARCH_DIR, "vidrios_ventanas", "ventanas.jpg"))

    # Mejoras de nitidez para crops existentes
    def _sharpen(im: Image.Image) -> Image.Image:
        im = im.resize((TILE, TILE), Image.Resampling.LANCZOS)
        return im.filter(ImageFilter.UnsharpMask(radius=1.5, percent=110, threshold=2))

    # 0: Colonial con Postigos (de Casas_3.png ventana con cortinas reales + marco madera/hierro)
    w0 = _sharpen(c3.crop((74, 1215, 224, 1340)))
    # 1: Colonial Reja Forjada (de Casas_3.png reja artística con aves)
    w1 = _sharpen(c3.crop((68, 208, 262, 342)))
    # 4: Barrio con Reja Seguridad (de Casas_3.png ventana barrio con reja negra, recorte ceñido)
    w4 = _sharpen(c3.crop((446, 1494, 622, 1616)))
    # 5: Celosía Aluminio (de Casas_3.png ventana con reja blanca, sin borde rojo)
    w5 = _sharpen(c3.crop((1498, 828, 1614, 894)))

    crops = [
        (w0, True),                                              # 0: Colonial con Postigos (juego)
        (w1, True),                                              # 1: Colonial Reja Forjada (juego)
        (_quad_box(v2, 0, (0.02, 0.02, 0.98, 0.98)), True),      # 2: Moderna Minimalista
        (_quad_box(v3, 0, (0.02, 0.02, 0.98, 0.98)), True),      # 3: Ventanal Piso-Techo
        (w4, True),                                              # 4: Barrio con Reja Seguridad (juego)
        (w5, True),                                              # 5: Celosía Aluminio (juego)
        (_quad_box(v3, 1, (0.22, 0.11, 0.78, 0.89)), True),      # 6: Arco Colonial
        (_quad_box(v2, 3, (0.02, 0.02, 0.98, 0.98)), True),      # 7: Industrial Loft
        (_quad_box(v2, 1, (0.02, 0.02, 0.98, 0.98)), True),      # 8: Tradicional Paisa
        (_quad_box(v3, 2, (0.16, 0.08, 0.84, 0.90)), True),      # 9: Clásica con Montante
        (_quad_box(v3, 3, (0.19, 0.30, 0.81, 0.70)), True),      # 10: Ventila / Baño Alta
        (_quad_box(v2, 2, (0.02, 0.02, 0.98, 0.98)), True),      # 11: Vitrina Comercial
        (_quad_box(v4, 0, (0.20, 0.20, 0.80, 0.80)), True),      # 12: Circular Ojo de Buey
        (_quad_box(v4, 1, (0.11, 0.26, 0.89, 0.74)), True),      # 13: Panorámica Horizontal
        (_quad_box(v4, 2, (0.17, 0.17, 0.83, 0.83)), True),      # 14: Madera Rústica Cabaña
        (_quad_box(v4, 3, (0.02, 0.02, 0.98, 0.98)), True),      # 15: Muro Cortina Cristal
    ]

    alb = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    nrm = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    rgh = np.zeros((SIZE, SIZE), dtype=np.uint8)
    emi = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)

    for idx, (src, has_glass) in enumerate(crops):
        tile_img = src.resize((TILE, TILE), Image.Resampling.LANCZOS)
        arr = np.asarray(tile_img, dtype=np.float32) / 255.0
        n_u8, r_u8, e_u8 = _compute_opening_pbr(arr, is_window=True, has_glass=has_glass, nrm_strength=3.0)
        _place_tile(alb, nrm, rgh, idx, arr, n_u8, r_u8, emi, e_u8)

    Image.fromarray(alb).save(os.path.join(OUT_DIR, "atlas_ventanas_albedo.png"))
    Image.fromarray(nrm).save(os.path.join(OUT_DIR, "atlas_ventanas_normal.png"))
    Image.fromarray(rgh, mode="L").save(os.path.join(OUT_DIR, "atlas_ventanas_roughness.png"))
    Image.fromarray(emi).save(os.path.join(OUT_DIR, "atlas_ventanas_emission.png"))
    print("Saved atlas_ventanas_*")


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    build_fachadas()
    build_puertas()
    build_ventanas()
    print("All hyperrealistic atlases built successfully!")
