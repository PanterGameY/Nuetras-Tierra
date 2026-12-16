shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_cemento_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cemento_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_piedra_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_piedra_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_piedra_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_piedra_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

instance uniform float semi_ancho_asfalto = 3.6;
instance uniform float ancho_carril = 3.6;
instance uniform int num_carriles = 2;

group_uniforms Placa_Huella_Cintas;
uniform float escala_cemento : hint_range(0.05, 1.5) = 0.22;
uniform float escala_piedra : hint_range(0.1, 2.0) = 0.55;
uniform float largo_modulo : hint_range(1.5, 5.0) = 2.6;
uniform float ancho_riostra : hint_range(0.10, 0.50) = 0.22;
uniform vec3 tinte_cemento : source_color = vec3(0.98, 0.97, 0.94);
uniform vec3 tinte_piedra : source_color = vec3(0.92, 0.90, 0.87);
uniform float intensidad_normal : hint_range(0.0, 2.5) = 1.35;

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
	vec2 uv_m = UV; // x = lateral (m), y = longitudinal (m)
	vec2 fw = max(fwidth(uv_m), vec2(0.004));

	// Repetición por carril (1 par de cintas por cada carril)
	float num_p = max(1.0, float(num_carriles));
	float ancho_total = max(semi_ancho_asfalto * 2.0, 2.5);
	float ancho_par = ancho_total / num_p;
	float u_calzada = clamp(uv_m.x / ancho_total + 0.5, 0.0, 0.9999);
	float x_par = fract(u_calzada * num_p) * ancho_par; // 0 .. ancho_par
	float dist_centro_par = abs(x_par - ancho_par * 0.5);
	float en_calzada = 1.0 - smoothstep(semi_ancho_asfalto - 0.02, semi_ancho_asfalto + 0.05, abs(uv_m.x));

	// Geometría de placa huella:
	// - Franja central empedrada: dist_centro_par < ancho_par * 0.16
	// - Dos cintas de concreto estriadas: ancho_par * 0.16 .. ancho_par * 0.42
	// - Bordes / cunetas de concreto: > ancho_par * 0.42
	float lim_piedra = ancho_par * 0.15;
	float lim_cinta_ext = ancho_par * 0.41;

	// Riostras transversales de concreto cada largo_modulo metros
	float y_mod = fract(uv_m.y / largo_modulo) * largo_modulo;
	float dist_riostra = min(y_mod, largo_modulo - y_mod);
	float mask_riostra = 1.0 - smoothstep(ancho_riostra * 0.5, ancho_riostra * 0.5 + fw.y * 1.4, dist_riostra);

	float mask_zona_centro = (1.0 - smoothstep(lim_piedra - fw.x * 1.4, lim_piedra + fw.x * 1.4, dist_centro_par)) * en_calzada;
	float mask_piedra = mask_zona_centro * (1.0 - mask_riostra);
	float mask_cinta = smoothstep(lim_piedra - fw.x * 1.4, lim_piedra + fw.x * 1.4, dist_centro_par) * (1.0 - smoothstep(lim_cinta_ext - fw.x * 1.4, lim_cinta_ext + fw.x * 1.4, dist_centro_par)) * en_calzada;

	// Muestreo de concreto (cintas y riostras) y piedra pegada (centro)
	vec2 uv_cem = uv_m * escala_cemento;
	vec3 cem_alb = texture(tex_cemento_albedo, uv_cem).rgb * tinte_cemento;
	vec3 cem_nrm = texture(tex_cemento_normal, uv_cem).rgb;
	float cem_rgh = texture(tex_cemento_roughness, uv_cem).r;
	float cem_ao = texture(tex_cemento_ao, uv_cem).r;

	vec2 uv_pie = uv_m * escala_piedra;
	vec3 pie_alb = texture(tex_piedra_albedo, uv_pie).rgb * tinte_piedra;
	vec3 pie_nrm = texture(tex_piedra_normal, uv_pie).rgb;
	float pie_rgh = texture(tex_piedra_roughness, uv_pie).r;
	float pie_ao = texture(tex_piedra_ao, uv_pie).r;

	// Estrías transversales antideslizantes en las dos cintas de concreto
	float estria = sin(uv_m.y * (6.2831853 / 0.14));
	float estria_nrm = cos(uv_m.y * (6.2831853 / 0.14)) * 0.22 * mask_cinta * (1.0 - mask_riostra);
	cem_alb *= (1.0 - max(0.0, estria) * 0.045 * mask_cinta * (1.0 - mask_riostra));
	cem_nrm = normalize(vec3(cem_nrm.x, cem_nrm.y + estria_nrm, cem_nrm.z));

	// Juntas sutiles entre riostras y cintas
	float junta_cinta = 1.0 - smoothstep(0.015, 0.035 + fw.x, abs(dist_centro_par - lim_piedra));
	float junta_ext = 1.0 - smoothstep(0.015, 0.035 + fw.x, abs(dist_centro_par - lim_cinta_ext));
	float junta_lon = 1.0 - smoothstep(0.012, 0.030 + fw.y, abs(dist_riostra - ancho_riostra * 0.5));
	float mask_junta = clamp(max(junta_cinta, max(junta_ext, junta_lon * mask_zona_centro)), 0.0, 1.0);

	// Mezcla final piedra vs concreto
	vec3 alb = mix(cem_alb, pie_alb, mask_piedra);
	vec3 nrm = mix(cem_nrm, pie_nrm, mask_piedra);
	float rgh = mix(cem_rgh, pie_rgh, mask_piedra);
	float ao = mix(cem_ao, pie_ao, mask_piedra);

	// Macro-variación rural orgánica (tierra/polvo en juntas y bordes)
	float n_macro = fbm2(world_pos.xz * 0.06);
	alb *= mix(0.93, 1.04, n_macro);
	alb = mix(alb, vec3(0.42, 0.39, 0.35), mask_junta * 0.65);
	ao = mix(ao, 0.55, mask_junta * 0.70);

	if (humedad > 0.01) {
		float charco = smoothstep(0.42, 0.72, n_macro * 0.6 + mask_piedra * 0.35) * humedad;
		alb *= mix(1.0, 0.58, clamp(humedad * 0.72 + charco * 0.30, 0.0, 0.82));
		rgh = mix(rgh, 0.10, charco * 0.88);
		rgh = mix(rgh, rgh * 0.68, humedad * 0.45);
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
	SPECULAR = mix(0.42, 0.66, humedad);
	AO = ao;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = intensidad_normal;
}
