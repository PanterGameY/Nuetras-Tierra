shader_type canvas_item;

uniform vec2  tamano = vec2(376.0, 86.0);
uniform vec4  bg_color : source_color = vec4(0.10, 0.12, 0.15, 0.36);
uniform vec4  border_color : source_color = vec4(0.84, 0.88, 0.94, 0.28);
uniform float radio_esquina = 20.0;
uniform float profundidad_arco = 16.0;
uniform float radio_volante = 240.0;

// SDF de caja con esquinas superiores redondeadas y borde inferior cóncavo siguiendo el arco del volante
float sd_barra_curva(vec2 p) {
    vec2 half = tamano * 0.5;
    vec2 q = abs(p) - half + vec2(radio_esquina);
    float box_top = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio_esquina;

    // Arco cóncavo inferior centrado debajo de la barra
    float y_centro_arco = half.y + radio_volante - profundidad_arco;
    float d_arco = length(p - vec2(0.0, y_centro_arco)) - radio_volante;

    // Sustraer el círculo del volante de la parte inferior de la barra (suavizado en esquinas)
    float k = 10.0;
    float h = clamp(0.5 - 0.5 * (box_top + d_arco) / k, 0.0, 1.0);
    return mix(box_top, -d_arco, h) + k * h * (1.0 - h);
}

void fragment() {
    vec2 p = (UV - vec2(0.5)) * tamano;
    float d = sd_barra_curva(p);

    float aa = 1.2;
    float fill_mask = 1.0 - smoothstep(-aa, aa, d);
    float border_mask = (1.0 - smoothstep(0.0, aa * 1.4, abs(d + 0.7))) * (1.0 - smoothstep(0.0, aa, d));

    vec4 col = mix(bg_color, border_color, border_mask * border_color.a / max(bg_color.a, 0.01));
    col.a = max(bg_color.a * fill_mask, border_color.a * border_mask);
    col.a *= COLOR.a;
    COLOR = col;
}
