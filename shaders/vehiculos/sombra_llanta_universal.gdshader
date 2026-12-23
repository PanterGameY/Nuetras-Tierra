// ═══════════════════════════════════════════════════════════════════════════════
// sombra_llanta_universal.gdshader
// Disco radial suave de oclusión de contacto bajo cada rueda.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.94;
uniform vec4 color_sombra : source_color = vec4(0.015, 0.018, 0.026, 1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float alpha = (1.0 - smoothstep(0.18, 0.98, r)) * opacidad_maxima;
	ALBEDO = color_sombra.rgb;
	ALPHA = clamp(alpha, 0.0, opacidad_maxima);
}
