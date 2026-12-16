shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_adoquin_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_adoquin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_adoquin_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_adoquin_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_adoquin_height : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

group_uniforms Escala_y_Relieve;
uniform float escala_adoquin : hint_range(0.05, 2.0) = 0.35;
uniform vec3 tinte_adoquin : source_color = vec3(0.96, 0.95, 0.93);
uniform float intensidad_normal : hint_range(0.0, 3.0) = 1.45;
uniform float profundidad_parallax : hint_range(0.0, 0.05) = 0.006;
uniform float fuerza_ao : hint_range(0.0, 1.0) = 0.65;
uniform float intensidad_macro_variacion : hint_range(0.0, 0.4) = 0.08;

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
	vec2 uv_base = UV * escala_adoquin;

	// Base tangente alineada a la dirección real de la carretera (UV2)
	vec3 w_nrm = normalize(world_nrm);
	vec3 dp1 = dFdx(world_pos);
	vec3 dp2 = dFdy(world_pos);
	vec2 duv1 = dFdx(uv_base);
	vec2 duv2 = dFdy(uv_base);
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

	// Parallax Occlusion Mapping (4 pasos) alineado a la curva de la vía
	vec3 view_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 p_dir = vec2(dot(view_world, w_T), dot(view_world, w_B)) / max(abs(dot(view_world, w_nrm)), 0.35) * profundidad_parallax;
	vec2 uv_p = uv_base;
	float h0 = texture(tex_adoquin_height, uv_p).r;
	uv_p -= p_dir * (1.0 - h0) * 0.45;
	float h1 = texture(tex_adoquin_height, uv_p).r;
	uv_p -= p_dir * (1.0 - h1) * 0.35;
	float h2 = texture(tex_adoquin_height, uv_p).r;
	uv_p -= p_dir * (1.0 - h2) * 0.20;

	vec3 alb = texture(tex_adoquin_albedo, uv_p).rgb * tinte_adoquin;
	vec3 nrm = texture(tex_adoquin_normal, uv_p).rgb;
	float rgh = texture(tex_adoquin_roughness, uv_p).r;
	float ao = texture(tex_adoquin_ao, uv_p).r;
	float h_final = texture(tex_adoquin_height, uv_p).r;

	// Macro-variación orgánica anti-tiling
	float n_macro = fbm2(world_pos.xz * 0.055);
	alb *= mix(1.0 - intensidad_macro_variacion, 1.0 + intensidad_macro_variacion * 0.45, n_macro);

	// Profundidad de juntas con AO directo + indirecto
	alb *= mix(1.0, ao, fuerza_ao * 0.55);

	// Humedad / lluvia (charcos en las juntas bajas)
	if (humedad > 0.01) {
		float charco = smoothstep(0.25, 0.65, (1.0 - h_final) * 0.75 + n_macro * 0.35) * humedad;
		alb *= mix(1.0, 0.52, clamp(humedad * 0.75 + charco * 0.35, 0.0, 0.85));
		rgh = mix(rgh, 0.08, charco * 0.90);
		rgh = mix(rgh, rgh * 0.65, humedad * 0.45);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), charco * 0.85);
	}

	TANGENT = normalize((VIEW_MATRIX * vec4(w_T, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(w_B, 0.0)).xyz);

	ALBEDO = clamp(alb, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(rgh, 0.06, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.52, 0.72, humedad);
	AO = mix(1.0, ao, fuerza_ao);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = intensidad_normal;
}
