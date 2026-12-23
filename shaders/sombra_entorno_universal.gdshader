// ═══════════════════════════════════════════════════════════════════════════════
// sombra_entorno_universal.gdshader
// Sombra de contacto falsa ultra-ligera para árboles, postes y edificios.
// Un solo material compartido (0 sombras dinámicas).
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.56;
uniform float dureza : hint_range(0.05, 0.9) = 0.22;
uniform vec4 color_sombra : source_color = vec4(0.025, 0.035, 0.052, 1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float alpha = (1.0 - smoothstep(dureza, 1.0, r)) * opacidad_maxima;
	ALBEDO = color_sombra.rgb;
	ALPHA = clamp(alpha, 0.0, opacidad_maxima);
}
