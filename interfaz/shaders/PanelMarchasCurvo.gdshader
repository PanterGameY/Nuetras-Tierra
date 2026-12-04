shader_type canvas_item;

uniform vec2  tamano = vec2(114.0, 240.0);
uniform float pos_activo_y : hint_range(0.0, 1.0) = 0.5;
uniform vec4  bg_color : source_color = vec4(0.08, 0.10, 0.12, 0.46);
uniform vec4  border_color : source_color = vec4(0.84, 0.88, 0.94, 0.24);

float sd_round_box(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

void fragment() {
    vec2 p = UV * tamano;

    // Riel base delgado a la derecha (x = 30 .. 114, ancho 84px)
    vec2 centro_riel = vec2(72.0, tamano.y * 0.5);
    float d_riel = sd_round_box(p - centro_riel, vec2(41.0, tamano.y * 0.5 - 2.0), 18.0);

    // Protuberancia curva en el lado izquierdo siguiendo la marcha activa
    float y_act = mix(43.0, tamano.y - 43.0, pos_activo_y);
    vec2 centro_bulge = vec2(44.0, y_act);
    float d_bulge = sd_round_box(p - centro_bulge, vec2(40.0, 35.0), 26.0);

    float d = smin(d_riel, d_bulge, 12.0);

    float aa = 1.2;
    float fill_mask = 1.0 - smoothstep(-aa, aa, d);
    float border_mask = (1.0 - smoothstep(0.0, aa * 1.4, abs(d + 0.7))) * (1.0 - smoothstep(0.0, aa, d));

    vec4 col = mix(bg_color, border_color, border_mask * border_color.a / max(bg_color.a, 0.01));
    col.a = max(bg_color.a * fill_mask, border_color.a * border_mask);
    col.a *= COLOR.a;
    COLOR = col;
}
