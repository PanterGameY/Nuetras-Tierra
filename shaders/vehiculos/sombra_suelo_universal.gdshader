// ═══════════════════════════════════════════════════════════════════════════════
// sombra_suelo_universal.gdshader
// Sombra de contacto analítica universal (NO requiere horneado ni texturas)
// Funciona en cualquier carro, moto, bus, NPR, tractomula o tráiler.
// Se desplaza automáticamente según la dirección del sol por instancia.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.86;
uniform float suavidad_borde : hint_range(0.05, 0.45) = 0.24;
uniform float radio_esquina : hint_range(0.05, 0.48) = 0.22;
uniform float desplazamiento_sol : hint_range(0.0, 0.35) = 0.14;
uniform vec4 color_sombra : source_color = vec4(0.02, 0.028, 0.042, 1.0);

instance uniform vec3 inst_bake_sun_local = vec3(0.0, 0.72, -0.70);

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 uv_c = UV - vec2(0.5);

	// Desplazamiento direccional opuesto al sol en el plano horizontal del vehículo
	vec2 sun_xz = inst_bake_sun_local.xz;
	float sun_y = clamp(inst_bake_sun_local.y, 0.15, 1.0);
	vec2 shift = clamp(-sun_xz / (sun_y + 0.35), vec2(-1.0), vec2(1.0)) * desplazamiento_sol;

	// Sombra proyectada principal (borde más suave al bajar el sol)
	float soft_sun = suavidad_borde * mix(1.35, 0.85, sun_y);
	float d_proj = sd_rounded_box(uv_c - shift, vec2(0.32, 0.36), radio_esquina);
	float s_proj = 1.0 - smoothstep(-0.04, soft_sun, d_proj);

	// Núcleo oscuro de contacto directo bajo el chasis (siempre ancla el vehículo)
	float d_core = sd_rounded_box(uv_c, vec2(0.24, 0.29), radio_esquina * 0.9);
	float s_core = 1.0 - smoothstep(-0.06, 0.18, d_core);

	// Combinar sombra proyectada + contacto de chasis y desvanecer en el borde del quad
	float combined = max(s_proj * 0.68, s_core * 0.92);
	float edge_fade = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x)
		* smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);

	ALBEDO = color_sombra.rgb;
	ALPHA = clamp(combined * opacidad_maxima * edge_fade, 0.0, opacidad_maxima);
}
