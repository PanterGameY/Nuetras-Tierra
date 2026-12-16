shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_cemento_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

instance uniform float semi_ancho_asfalto = 3.6;
instance uniform float ancho_carril = 3.6;
instance uniform int num_carriles = 2;
instance uniform int modo_demarcacion = 0; // 0/3 = doble amarilla + bordes, 1 = continua, 2 = discontinua, 4 = limpio

group_uniforms Losas_y_Tonalidad;
uniform float escala_cemento : hint_range(0.05, 1.5) = 0.16;
uniform float largo_losa : hint_range(1.5, 8.0) = 4.2;
uniform float grosor_junta : hint_range(0.005, 0.08) = 0.015;
uniform vec3 tinte_cemento : source_color = vec3(0.98, 0.98, 0.96);
uniform vec3 color_junta : source_color = vec3(0.45, 0.46, 0.46);
uniform float intensidad_junta : hint_range(0.0, 1.0) = 0.55;
uniform float intensidad_normal : hint_range(0.0, 2.5) = 1.05;
uniform float intensidad_rodadura : hint_range(0.0, 0.35) = 0.08;
uniform float variacion_por_losa : hint_range(0.0, 0.15) = 0.032;

group_uniforms Senalizacion_Vial;
uniform vec3 color_linea_amarilla : source_color = vec3(0.92, 0.71, 0.14);
uniform vec3 color_linea_blanca : source_color = vec3(0.92, 0.93, 0.92);
uniform float desgaste_pintura : hint_range(0.0, 0.5) = 0.10;

group_uniforms Clima_Humedad;
uniform float humedad : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm2(vec2 p) {
	return 0.65 * noise2d(p) + 0.35 * noise2d(p * 2.13 + vec2(5.2, 1.3));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv_m = UV; // x = distancia lateral desde el centro (m), y = distancia longitudinal (m)

	// Cuadros de losa sin línea en el borde exterior de la calzada
	float a_losa = max(ancho_carril, 2.2);
	vec2 tam_losa = vec2(a_losa, largo_losa);
	vec2 slab_id = floor(uv_m / tam_losa);
	vec2 slab_uv = fract(uv_m / tam_losa);

	vec2 dist_borde = min(slab_uv, 1.0 - slab_uv) * tam_losa;
	vec2 fw = max(fwidth(uv_m), vec2(0.004));
	float jx_raw = 1.0 - smoothstep(grosor_junta * 0.5, grosor_junta * 0.5 + fw.x * 1.3, dist_borde.x);
	// Solo dibujar juntas longitudinales interiores (nunca en el borde exterior ni en la berma)
	float mask_interior = 1.0 - smoothstep(max(semi_ancho_asfalto - 0.8, 0.1), max(semi_ancho_asfalto - 0.25, 0.35), abs(uv_m.x));
	float jx = jx_raw * mask_interior;
	float jy = (1.0 - smoothstep(grosor_junta * 0.5, grosor_junta * 0.5 + fw.y * 1.3, dist_borde.y)) * step(abs(uv_m.x), semi_ancho_asfalto + 0.05);
	float mask_junta = clamp(max(jx, jy), 0.0, 1.0);

	float bisel_x = (1.0 - smoothstep(grosor_junta * 0.5, grosor_junta * 1.8 + fw.x, dist_borde.x)) * mask_interior;
	float bisel_y = (1.0 - smoothstep(grosor_junta * 0.5, grosor_junta * 1.8 + fw.y, dist_borde.y)) * step(abs(uv_m.x), semi_ancho_asfalto + 0.05);
	float mask_bisel = clamp(max(bisel_x, bisel_y), 0.0, 1.0);

	// Textura de concreto más ampliada y sutil variación por losa
	vec2 off_losa = vec2(hash21(slab_id), hash21(slab_id + vec2(13.7, 29.1))) * 0.31;
	vec2 uv_tex = uv_m * escala_cemento + off_losa;

	vec3 alb = texture(tex_cemento_albedo, uv_tex).rgb * tinte_cemento;
	vec3 nrm = texture(tex_cemento_normal, uv_tex).rgb;
	float rgh = texture(tex_cemento_roughness, uv_tex).r;
	float ao = texture(tex_cemento_ao, uv_tex).r;

	float tono_losa = mix(1.0 - variacion_por_losa, 1.0 + variacion_por_losa, hash21(slab_id + vec2(4.1, 7.9)));
	alb *= tono_losa;

	float n_macro = fbm2(world_pos.xz * 0.045);
	alb *= mix(0.96, 1.03, n_macro);
	float huella = pow(abs(sin((uv_m.x / a_losa) * 3.14159265)), 2.4);
	alb *= (1.0 - huella * intensidad_rodadura * (0.75 + 0.25 * n_macro));

	// Juntas sutiles entre cuadros
	alb = mix(alb, alb * 0.93, mask_bisel * (1.0 - mask_junta) * 0.5);
	alb = mix(alb, color_junta, mask_junta * intensidad_junta);
	rgh = mix(rgh, 0.90, mask_junta * intensidad_junta);
	ao = mix(ao, 0.72, mask_bisel * 0.45);

	float sign_x = (slab_uv.x < 0.5) ? -1.0 : 1.0;
	float sign_y = (slab_uv.y < 0.5) ? -1.0 : 1.0;
	vec3 nrm_bisel = vec3(0.5 + sign_x * bisel_x * 0.16, 0.5 + sign_y * bisel_y * 0.16, 1.0);
	nrm = mix(nrm, normalize(nrm_bisel), mask_bisel * 0.40);

	// Señalización vial (línea central amarilla + líneas laterales blancas + divisorias en 4+ carriles)
	float mask_amarilla = 0.0;
	float mask_blanca = 0.0;
	if (modo_demarcacion != 4) {
		float w_lin = 0.055;
		// Líneas de borde blancas
		float d_borde = abs(abs(uv_m.x) - (semi_ancho_asfalto - 0.18));
		mask_blanca = max(mask_blanca, 1.0 - smoothstep(w_lin, w_lin + fw.x * 1.3, d_borde));

		if (num_carriles >= 2) {
			if (modo_demarcacion == 1) {
				float d_c = abs(uv_m.x);
				mask_amarilla = 1.0 - smoothstep(w_lin, w_lin + fw.x * 1.3, d_c);
			} else if (modo_demarcacion == 2) {
				float trazo = step(0.45, fract(uv_m.y / 6.0));
				float d_c = abs(uv_m.x);
				mask_amarilla = (1.0 - smoothstep(w_lin, w_lin + fw.x * 1.3, d_c)) * trazo;
			} else {
				// Doble línea amarilla central como en la foto
				float d_c1 = abs(uv_m.x - 0.13);
				float d_c2 = abs(uv_m.x + 0.13);
				float m1 = 1.0 - smoothstep(0.048, 0.048 + fw.x * 1.3, d_c1);
				float m2 = 1.0 - smoothstep(0.048, 0.048 + fw.x * 1.3, d_c2);
				mask_amarilla = clamp(max(m1, m2), 0.0, 1.0);
			}
		}

		// Líneas discontinuas blancas para carriles adicionales (4+ carriles)
		if (num_carriles >= 4) {
			float trazo_c = step(0.42, fract(uv_m.y / 6.5));
			float d_int = abs(abs(uv_m.x) - a_losa);
			mask_blanca = max(mask_blanca, (1.0 - smoothstep(0.048, 0.048 + fw.x * 1.3, d_int)) * trazo_c);
		}
	}

	float mask_pintura = clamp(max(mask_amarilla, mask_blanca), 0.0, 1.0);
	float micro_desgaste = 1.0 - desgaste_pintura * (1.0 - alb.r) * 0.45;
	vec3 col_pintura = (mask_amarilla >= mask_blanca) ? color_linea_amarilla : color_linea_blanca;
	alb = mix(alb, col_pintura * micro_desgaste, mask_pintura * 0.92);
	rgh = mix(rgh, 0.52, mask_pintura * 0.8);

	// Humedad / lluvia
	if (humedad > 0.01) {
		float charco = smoothstep(0.45, 0.72, n_macro * 0.65 + huella * 0.35) * humedad;
		alb *= mix(1.0, 0.62, clamp(humedad * 0.70 + charco * 0.25, 0.0, 0.80));
		rgh = mix(rgh, 0.12, charco * 0.88);
		rgh = mix(rgh, rgh * 0.72, humedad * 0.45);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), charco * 0.75);
	}

	vec3 w_nrm = normalize(world_nrm);
	vec3 dp1 = dFdx(world_pos);
	vec3 dp2 = dFdy(world_pos);
	vec2 duv1 = dFdx(uv_m);
	vec2 duv2 = dFdy(uv_m);
	vec3 dp2perp = cross(dp2, w_nrm);
	vec3 dp1perp = cross(w_nrm, dp1);
	vec3 w_T = dp2perp * duv1.x + dp1perp * duv2.x;
	vec3 w_B = dp2perp * duv1.y + dp1perp * duv2.y;
	float max_tb = max(dot(w_T, w_T), dot(w_B, w_B));
	if (max_tb > 1e-8) {
		float invmax = inversesqrt(max_tb);
		w_T *= invmax;
		w_B *= invmax;
	} else {
		w_T = vec3(1.0, 0.0, 0.0);
		w_B = vec3(0.0, 0.0, 1.0);
	}
	TANGENT = normalize((VIEW_MATRIX * vec4(w_T, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(w_B, 0.0)).xyz);

	ALBEDO = clamp(alb, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(rgh, 0.08, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.40, 0.62, humedad);
	AO = ao;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(intensidad_normal, intensidad_normal * 0.45, mask_pintura);
}
