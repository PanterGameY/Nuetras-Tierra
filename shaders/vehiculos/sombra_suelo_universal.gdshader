// ═══════════════════════════════════════════════════════════════════════════════
// sombra_suelo_universal.gdshader
// Sombra de contacto automotriz multicapa 3 zonas (NO requiere texturas horneadas)
// 1. Núcleo profundo de contacto bajo chasis y ejes (ancla el vehículo al asfalto)
// 2. Penumbra ambiental difusa alrededor de la carrocería
// 3. Sombra proyectada direccional con elongación y suavizado progresivo según sol
// - Tinte ambiental sincronizado con cielo/atardecer/noche
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_back;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.88;
uniform float suavidad_borde : hint_range(0.05, 0.45) = 0.16;
uniform float radio_esquina : hint_range(0.05, 0.48) = 0.16;
uniform float desplazamiento_sol : hint_range(0.0, 0.45) = 0.30;
uniform vec4 color_sombra : source_color = vec4(0.018, 0.026, 0.048, 1.0);

// Parámetros dinámicos por instancia (sin duplicar materiales)
instance uniform vec3 inst_bake_sun_local = vec3(0.0, 0.72, -0.70);
instance uniform float inst_sol_intensidad = 1.0;
instance uniform float inst_factor_altura = 1.0;
instance uniform vec3 inst_color_sombra = vec3(0.0, 0.0, 0.0);

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// Silueta automotriz ligeramente ahusada en trompa/cola (más natural que una caja rígida)
float sd_vehiculo_silueta(vec2 p, vec2 half_size, float corner_r) {
	float taper = 1.0 - 0.10 * smoothstep(0.14, half_size.y, abs(p.y));
	vec2 b_mod = vec2(half_size.x * taper, half_size.y);
	return sd_rounded_box(p, b_mod, corner_r);
}

void fragment() {
	vec2 uv_c = UV - vec2(0.5);

	// Dirección del sol/luna en el plano horizontal del vehículo
	vec2 sun_xz = inst_bake_sun_local.xz;
	float sun_y = clamp(inst_bake_sun_local.y, 0.08, 1.0);
	float len_xz = length(sun_xz);
	vec2 dir_sombra = (len_xz > 0.001) ? (-sun_xz / len_xz) : vec2(0.0, 1.0);

	// Cuanto más bajo está el sol, más larga y desplazada se proyecta la sombra
	float factor_angulo = clamp(len_xz / (sun_y + 0.28), 0.0, 1.50);
	vec2 shift = dir_sombra * (factor_angulo * desplazamiento_sol);

	// Estirar la silueta proyectada a lo largo del eje del sol
	float elongacion = 1.0 + factor_angulo * 0.34;
	vec2 p_rel = uv_c - shift;
	float proj_along = dot(p_rel, dir_sombra);
	vec2 p_perp = p_rel - dir_sombra * proj_along;
	vec2 p_estirado = p_perp + dir_sombra * (proj_along / elongacion);

	// Suavizado progresivo (PCSS falsa): nítido cerca del chasis, más suave al alejarse o con sol bajo
	float dist_lejos = max(proj_along, 0.0);
	float soft_altura = mix(1.65, 1.0, inst_factor_altura);
	float soft_sun = (suavidad_borde * mix(1.55, 0.72, sun_y) + dist_lejos * 0.26) * soft_altura;

	// 1. Sombra proyectada direccional (silueta carrocería bien visible)
	float d_proj = sd_vehiculo_silueta(p_estirado, vec2(0.28, 0.36), radio_esquina);
	float s_proj = (1.0 - smoothstep(-0.03, soft_sun, d_proj)) * max(inst_sol_intensidad, 0.25);

	// 2. Penumbra ambiental difusa alrededor de la carrocería
	float d_ambient = sd_vehiculo_silueta(uv_c, vec2(0.30, 0.38), radio_esquina * 1.15);
	float s_ambient = (1.0 - smoothstep(-0.02, 0.20 * soft_altura, d_ambient)) * 0.62;

	// 3. Núcleo profundo de contacto bajo el chasis (siempre ancla al pavimento)
	float d_core = sd_vehiculo_silueta(uv_c, vec2(0.24, 0.33), radio_esquina * 0.75);
	float s_core = 1.0 - smoothstep(-0.05, 0.12 * soft_altura, d_core);

	// Mezcla físicamente creíble de las 3 zonas
	float fuerza_core = mix(0.65, 0.96, clamp(inst_sol_intensidad * 0.55 + 0.45, 0.0, 1.0));
	float occ_dir = s_proj * 0.84;
	float occ_ao = max(s_core * fuerza_core, s_ambient * mix(0.55, 0.90, inst_sol_intensidad));
	float combined = 1.0 - (1.0 - occ_dir) * (1.0 - occ_ao);

	// Desvanecimiento suave en los bordes del quad para evitar cortes rectos
	float edge_fade = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x)
		* smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y);

	float alpha_final = combined * opacidad_maxima * inst_factor_altura * edge_fade;

	// Tinte dinámico del cielo en la penumbra, núcleo más oscuro y neutro bajo el chasis
	vec3 col_base = (dot(inst_color_sombra, vec3(1.0)) > 0.001) ? inst_color_sombra : color_sombra.rgb;
	vec3 col_dia_noche = mix(vec3(0.030, 0.036, 0.055), col_base, inst_sol_intensidad);
	vec3 col_final = mix(col_dia_noche, col_dia_noche * 0.42, smoothstep(0.3, 0.9, s_core));

	ALBEDO = col_final;
	ALPHA = clamp(alpha_final, 0.0, opacidad_maxima);
}
