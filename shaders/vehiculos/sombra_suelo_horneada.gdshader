// ═══════════════════════════════════════════════════════════════════════════════
// sombra_suelo_horneada.gdshader
// Sombra de contacto raytraced falsa 360° (6 ángulos a 60° + Cenit + AO)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform sampler2D ground_shadow_a : filter_linear_mipmap, repeat_disable; // R=0°, G=60°, B=120°, A=AO
uniform sampler2D ground_shadow_b : filter_linear_mipmap, repeat_disable; // R=180°, G=240°, B=300°, A=Zenith
uniform vec3 bake_sun_local = vec3(0.0, 0.72, -0.70);
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.85;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.94;
uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.86;
uniform vec4 color_sombra : source_color = vec4(0.02, 0.025, 0.035, 1.0);

void fragment() {
	vec4 sa = texture(ground_shadow_a, UV);
	vec4 sb = texture(ground_shadow_b, UV);

	// Azimut del sol en espacio local del vehículo [0, 6)
	float ang = atan(bake_sun_local.x, -bake_sun_local.z);
	if (ang < 0.0) {
		ang += 6.2831853;
	}
	float sector = ang / 1.04719755; // pi/3 = 60 deg
	int i0 = int(floor(sector)) % 6;
	int i1 = (i0 + 1) % 6;
	float f = fract(sector);
	f = f * f * (3.0 - 2.0 * f); // smoothstep

	float dirs[6] = float[6](sa.r, sa.g, sa.b, sb.r, sb.g, sb.b);
	float dir_vis = mix(dirs[i0], dirs[i1], f);

	// Mezclar hacia sombra cenital (mediodía) cuando el sol está muy alto
	float zenith_t = clamp((bake_sun_local.y - 0.65) / 0.35, 0.0, 1.0);
	dir_vis = mix(dir_vis, sb.a, zenith_t * 0.85);

	float ao_vis = sa.a;
	float vis = mix(1.0, dir_vis, bake_shadow_strength) * mix(1.0, ao_vis, bake_ao_strength);
	float shadow_alpha = clamp((1.0 - vis) * opacidad_maxima, 0.0, opacidad_maxima);

	vec2 edge = smoothstep(vec2(0.0), vec2(0.08), UV) * smoothstep(vec2(1.0), vec2(0.92), UV);
	shadow_alpha *= edge.x * edge.y;

	ALBEDO = color_sombra.rgb;
	ALPHA = shadow_alpha;
}
