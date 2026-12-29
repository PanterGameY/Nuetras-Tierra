// ═══════════════════════════════════════════════════════════════════════════════
// sombra_suelo_horneada.gdshader
// Sombra de contacto raytraced falsa 360° de alta fidelidad
// - 6 sectores azimutales (0°, 60°, 120°, 180°, 240°, 300°) + Cenit + AO de contacto
// - Penumbra dinámica según altura del sol y despeje del suelo (salto/suspensión)
// - Tinte ambiental realista sincronizado con cielo/atardecer/noche
// - Soporta uniforms regulares e instance uniforms (múltiples vehículos sin duplicar)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform sampler2D ground_shadow_a : filter_linear_mipmap, repeat_disable; // R=0°, G=60°, B=120°, A=AO
uniform sampler2D ground_shadow_b : filter_linear_mipmap, repeat_disable; // R=180°, G=240°, B=300°, A=Zenith
uniform vec3 bake_sun_local = vec3(0.0, 0.72, -0.70);
uniform float sol_intensidad : hint_range(0.0, 1.0) = 1.0;
uniform float factor_altura : hint_range(0.0, 1.0) = 1.0;
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.92;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.96;
uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.92;
uniform vec4 color_sombra : source_color = vec4(0.018, 0.026, 0.048, 1.0);

void fragment() {
	vec3 sun_loc = normalize(bake_sun_local);
	float sol_int = clamp(sol_intensidad, 0.0, 1.0);
	float h_fac = clamp(factor_altura, 0.0, 1.0);
	vec3 col_base = color_sombra.rgb;

	// Cuando el vehículo se despega del suelo o el sol está muy bajo, suavizamos ligeramente el muestreo
	float sun_y = clamp(sun_loc.y, 0.05, 1.0);
	float blur_lod = mix(1.6, 0.0, h_fac) + mix(0.9, 0.0, smoothstep(0.10, 0.55, sun_y));

	vec4 sa = textureLod(ground_shadow_a, UV, blur_lod);
	vec4 sb = textureLod(ground_shadow_b, UV, blur_lod);
	// El AO de contacto se lee más nítido para anclar llantas y chasis
	// Remapear [0.015, 1.0] -> [0.0, 1.0] porque el baker evita alpha=0 exacto (fix_alpha_border)
	float ao_raw = textureLod(ground_shadow_a, UV, mix(1.0, 0.0, h_fac)).a;
	float ao_sharp = clamp((ao_raw - 0.016) / 0.984, 0.0, 1.0);

	// Azimut del sol en espacio local del vehículo [0, 6)
	float ang = atan(sun_loc.x, -sun_loc.z);
	if (ang < 0.0) {
		ang += 6.2831853;
	}
	float sector = ang / 1.04719755; // pi/3 = 60 deg
	int i0 = int(floor(sector)) % 6;
	int i1 = (i0 + 1) % 6;
	float f = fract(sector);
	f = f * f * (3.0 - 2.0 * f);

	float dirs[6] = float[6](sa.r, sa.g, sa.b, sb.r, sb.g, sb.b);
	float dir_vis = mix(dirs[i0], dirs[i1], f);

	// Mezclar hacia sombra cenital (mediodía) cuando el sol está muy alto
	float zenith_t = clamp((sun_y - 0.60) / 0.38, 0.0, 1.0);
	dir_vis = mix(dir_vis, sb.a, zenith_t * 0.88);

	// Sombra direccional (se atenúa al anochecer) + núcleo de oclusión AO (siempre presente para anclar)
	float dir_occ = (1.0 - clamp(dir_vis, 0.0, 1.0)) * bake_shadow_strength * max(sol_int, 0.25);
	float ao_occ = (1.0 - ao_sharp) * bake_ao_strength * mix(0.68, 1.0, sol_int * 0.50 + 0.50);

	// Combinación firme estilo física: proyectada bien visible + núcleo AO profundo
	float combined_occ = 1.0 - (1.0 - dir_occ * 0.92) * (1.0 - ao_occ);
	combined_occ = smoothstep(0.015, 0.90, combined_occ);

	float shadow_alpha = clamp(combined_occ * opacidad_maxima * h_fac, 0.0, opacidad_maxima);

	// Desvanecimiento suave en los bordes del plano para evitar cualquier corte recto
	vec2 edge = smoothstep(vec2(0.0), vec2(0.07), UV) * smoothstep(vec2(1.0), vec2(0.93), UV);
	shadow_alpha *= edge.x * edge.y;

	// El núcleo de contacto es ligeramente más neutro/oscuro; la penumbra exterior recoge el tinte del cielo
	float core_mask = smoothstep(0.35, 0.85, ao_occ);
	vec3 col_final = mix(col_base, col_base * 0.45, core_mask);

	ALBEDO = col_final;
	ALPHA = shadow_alpha;
}
