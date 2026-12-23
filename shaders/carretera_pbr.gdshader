shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Trimsheet del RoadGenerator (líneas amarillas/blancas, bordes, bermas)
uniform sampler2D tex_carriles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// Mapas PBR de asfalto real proyectados en espacio de mundo XZ
uniform sampler2D tex_asfalto_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_asfalto_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_asfalto_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

group_uniforms Escala_y_Color;
uniform float escala_asfalto : hint_range(0.05, 2.0) = 0.42;
uniform vec3 tinte_asfalto : source_color = vec3(0.96, 0.97, 1.00);
uniform float aclarado_asfalto : hint_range(0.0, 0.4) = 0.04;
uniform float contraste_asfalto : hint_range(0.5, 1.8) = 1.04;
uniform float intensidad_normal : hint_range(0.0, 2.5) = 1.35;
uniform float rugosidad_base : hint_range(0.2, 1.0) = 0.88;
uniform float intensidad_desgaste_rodadura : hint_range(0.0, 0.5) = 0.10;
uniform float intensidad_macro_variacion : hint_range(0.0, 0.4) = 0.08;

group_uniforms Desgaste;
uniform float intensidad_parches : hint_range(0.0, 1.0) = 0.14;

group_uniforms Pintura_Vial;
uniform float desgaste_pintura : hint_range(0.0, 0.6) = 0.14;
uniform float rugosidad_pintura : hint_range(0.2, 1.0) = 0.48;
uniform float brillo_pintura : hint_range(0.8, 1.5) = 1.06;

group_uniforms Clima_Humedad;
uniform float humedad : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.65 * noise2d(p);
	v += 0.35 * noise2d(p * 2.13 + vec2(5.2, 1.3));
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// 1. Leer trimsheet de RoadGenerator para detectar líneas y demarcación
	vec3 col_trim = texture(tex_carriles, UV).rgb;
	float lum_trim = dot(col_trim, vec3(0.299, 0.587, 0.114));
	float sat_amarilla = max(col_trim.r - col_trim.b, 0.0);

	float mask_blanca = smoothstep(0.50, 0.72, lum_trim);
	float mask_amarilla = smoothstep(0.10, 0.24, sat_amarilla) * smoothstep(0.25, 0.50, lum_trim);
	float mask_linea = clamp(max(mask_blanca, mask_amarilla), 0.0, 1.0);

	// 2. Asfalto PBR en coordenadas de mundo (grano fino y nítido)
	vec2 uv_mundo = world_pos.xz * escala_asfalto;
	vec3 asf_alb = texture(tex_asfalto_albedo, uv_mundo).rgb;
	vec3 asf_nrm = texture(tex_asfalto_normal, uv_mundo).rgb;
	float asf_rgh = texture(tex_asfalto_roughness, uv_mundo).r;

	asf_alb = clamp((asf_alb - 0.5) * contraste_asfalto + 0.5 + aclarado_asfalto, 0.0, 1.0) * tinte_asfalto;
	asf_alb = clamp(asf_alb, vec3(0.0), vec3(1.0));

	// 3. Macro-variación orgánica anti-tiling, parches suaves y rodadura
	float n_macro = fbm2(world_pos.xz * 0.045);
	float n_detalle = fbm2(world_pos.xz * 0.24);
	float n_parche = fbm2(world_pos.xz * 0.075 + vec2(17.3, 9.1));
	float var_macro = mix(1.0 - intensidad_macro_variacion, 1.0 + intensidad_macro_variacion * 0.45, n_macro);

	float mask_parche = smoothstep(0.68, 0.78, n_parche) * intensidad_parches;
	asf_alb *= var_macro;
	asf_alb = mix(asf_alb, asf_alb * vec3(0.80, 0.81, 0.83), mask_parche);

	// Huellas de rodadura suaves en los carriles
	float carril_wave = pow(abs(sin(UV.x * 6.2831853)), 3.0);
	float factor_rodadura = carril_wave * (0.7 + 0.3 * n_macro);
	asf_alb *= (1.0 - factor_rodadura * intensidad_desgaste_rodadura);

	vec3 nrm_final = asf_nrm;

	// 4. Pintura vial con micro-grano del asfalto
	float grano_desgaste = mix(1.0, asf_alb.r * 1.55 + 0.22, desgaste_pintura * (0.65 + 0.35 * n_detalle));
	vec3 col_pintura = clamp(col_trim * brillo_pintura * grano_desgaste, 0.0, 1.0);
	float mask_efectiva = mask_linea * (1.0 - desgaste_pintura * 0.22 * (1.0 - n_detalle));

	vec3 albedo_final = mix(asf_alb, col_pintura, mask_efectiva);

	// 5. Rugosidad, AO PBR y sutil brillo Fresnel de horizonte en el asfalto
	float rgh_asfalto = clamp(asf_rgh * rugosidad_base - factor_rodadura * 0.08 - mask_parche * 0.06, 0.36, 0.98);
	float rgh_final = mix(rgh_asfalto, rugosidad_pintura, mask_efectiva);
	float ao_final = clamp(0.80 + 0.20 * asf_alb.r - mask_parche * 0.06, 0.58, 1.0);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float road_fresnel = pow(1.0 - ndv, 4.0);
	vec3 sky_sheen = vec3(0.54, 0.68, 0.86) * road_fresnel * mix(0.06, 0.24, max(factor_rodadura, humedad));
	albedo_final = clamp(albedo_final + sky_sheen, vec3(0.0), vec3(1.0));

	// 7. Humedad y charcos cuando llueve
	if (humedad > 0.01) {
		float charco = smoothstep(0.46, 0.72, n_macro * 0.65 + factor_rodadura * 0.45) * humedad;
		albedo_final *= mix(1.0, 0.54, clamp(humedad * 0.85 + charco * 0.25, 0.0, 0.85));
		rgh_final = mix(rgh_final, 0.08, charco * 0.92);
		rgh_final = mix(rgh_final, rgh_final * 0.65, humedad * 0.5);
		nrm_final = mix(nrm_final, vec3(0.5, 0.5, 1.0), charco * 0.82);
	}

	ALBEDO = albedo_final;
	ROUGHNESS = clamp(rgh_final, 0.06, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.42, 0.65, humedad);
	AO = ao_final;
	NORMAL_MAP = nrm_final;
	NORMAL_MAP_DEPTH = mix(intensidad_normal, intensidad_normal * 0.45, mask_efectiva);
}
