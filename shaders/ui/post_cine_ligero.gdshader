// ═══════════════════════════════════════════════════════════════════════════════
// post_cine_ligero.gdshader
// Post-proceso cinematográfico ultra-ligero sincronizado con el ciclo día/noche
// - Roll-off fílmico suave en altas luces (evita quemados en cielo y cromo)
// - Split-toning dinámico (amanecer/atardecer dorado, mediodía nítido, noche azul)
// - Levantamiento suave de negros + viñeta sutil (0 pases extra, OpenGL 3 / Mobile)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float contraste : hint_range(0.85, 1.25) = 1.03;
uniform float saturacion : hint_range(0.8, 1.25) = 1.06;
uniform float levantar_negros : hint_range(0.0, 0.12) = 0.022;
uniform float fuerza_calido_frio : hint_range(0.0, 0.30) = 0.08;
uniform float fuerza_vineta : hint_range(0.0, 0.5) = 0.09;
uniform float fuerza_filmico : hint_range(0.0, 0.5) = 0.18;

// Pesos horarios sincronizados desde AutoEntornoRealista (sin costo por frame)
uniform float factor_golden : hint_range(0.0, 1.0) = 0.0;
uniform float factor_noche : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;

	// Roll-off fílmico suave estilo ACES-lite en luces altas
	vec3 filmic = (col * (2.51 * col + 0.03)) / (col * (2.43 * col + 0.59) + 0.14);
	col = mix(col, clamp(filmic, vec3(0.0), vec3(1.0)), fuerza_filmico);

	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// Split-toning dinámico según hora del día
	vec3 sh_dia = vec3(0.94, 0.98, 1.05);
	vec3 hi_dia = vec3(1.04, 1.01, 0.96);

	vec3 sh_golden = vec3(0.94, 0.92, 1.06);
	vec3 hi_golden = vec3(1.10, 0.98, 0.86);

	vec3 sh_noche = vec3(0.88, 0.94, 1.08);
	vec3 hi_noche = vec3(0.95, 0.98, 1.04);

	vec3 shadow_tint = mix(mix(sh_dia, sh_golden, factor_golden), sh_noche, factor_noche);
	vec3 high_tint = mix(mix(hi_dia, hi_golden, factor_golden), hi_noche, factor_noche);

	vec3 tone = mix(shadow_tint, high_tint, smoothstep(0.20, 0.80, lum));
	float f_cf = fuerza_calido_frio * (1.0 + factor_golden * 0.65 + factor_noche * 0.35);
	col = mix(col, col * tone, clamp(f_cf, 0.0, 0.28));

	// Levantamiento suave de sombras (evita aplastar negros en llantas/chasis)
	float lift = levantar_negros * (1.0 - factor_noche * 0.35);
	col = col * (1.0 - lift) + vec3(lift);

	// Contraste y saturación suaves
	col = (col - 0.5) * contraste + 0.5;
	float lum2 = dot(col, vec3(0.299, 0.587, 0.114));
	float sat = saturacion + factor_golden * 0.06 - factor_noche * 0.06;
	col = mix(vec3(lum2), col, sat);

	// Viñeta sutil en los bordes de pantalla
	vec2 d = SCREEN_UV - vec2(0.5);
	float vig = 1.0 - smoothstep(0.46, 0.96, length(d)) * (fuerza_vineta * (1.0 + factor_noche * 0.25));
	col *= vig;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
