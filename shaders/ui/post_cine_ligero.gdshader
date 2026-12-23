// ═══════════════════════════════════════════════════════════════════════════════
// post_cine_ligero.gdshader
// Color grading cálido/frío + viñeta sutil ultra-ligera (compatible OpenGL 3 / Mobile)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float contraste : hint_range(0.9, 1.25) = 1.06;
uniform float saturacion : hint_range(0.8, 1.25) = 1.08;
uniform float fuerza_calido_frio : hint_range(0.0, 0.25) = 0.08;
uniform float fuerza_vineta : hint_range(0.0, 0.5) = 0.16;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// Split-toning sutil: sombras ligeramente frías, luces ligeramente cálidas
	vec3 shadow_tint = vec3(0.93, 0.97, 1.06);
	vec3 high_tint = vec3(1.06, 1.01, 0.94);
	vec3 tone = mix(shadow_tint, high_tint, smoothstep(0.20, 0.78, lum));
	col = mix(col, col * tone, fuerza_calido_frio);

	// Contraste y saturación suaves
	col = (col - 0.5) * contraste + 0.5;
	col = mix(vec3(lum), col, saturacion);

	// Viñeta suave en los bordes de pantalla
	vec2 d = SCREEN_UV - vec2(0.5);
	float vig = 1.0 - smoothstep(0.38, 0.92, length(d)) * fuerza_vineta;
	col *= vig;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
