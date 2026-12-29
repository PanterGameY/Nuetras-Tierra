shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Atlas PBR de T800_Grua (4x3).
// Solo el cuadrante superior izquierdo (UV.x < 0.25, UV.y < 0.3333) es pintura de carroceria.
// Los otros 11 cuadrantes (lamina diamantada, acero, cromo, cables, franjas, manometro, LEDs)
// conservan sus texturas originales intactas.

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_metallic_roughness : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_emission : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 base_color : source_color = vec4(1.0, 0.94655716, 0.0, 1.0);
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.39;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.15;
uniform float paint_specular : hint_range(0.0, 1.0) = 0.72;
uniform float clearcoat : hint_range(0.0, 1.0) = 1.0;
uniform float clearcoat_roughness_val : hint_range(0.0, 1.0) = 0.03;
uniform float normal_scale : hint_range(0.0, 2.0) = 1.0;
uniform float emission_energy : hint_range(0.0, 8.0) = 1.0;

uniform bool activar_reflejo_entorno = true;
uniform sampler2D env_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensidad_reflejo : hint_range(0.0, 1.5) = 0.34;

varying vec3 world_normal;
varying vec3 world_pos;

vec2 dir_to_equirect_uv(vec3 dir) {
	vec3 d = normalize(dir);
	float u = atan(d.z, d.x) / (2.0 * PI) + 0.5;
	float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
	return vec2(u, v);
}

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	vec3 alb = texture(tex_albedo, uv).rgb;
	vec3 orm = texture(tex_metallic_roughness, uv).rgb;
	vec3 emi = texture(tex_emission, uv).rgb;

	// Detectar unicamente el cuadrante superior izquierdo del atlas (carroceria pintable)
	float es_carroceria = step(uv.x, 0.2495) * step(uv.y, 0.3328);

	// Preservar una sutil variacion del albedo original (sombreado/textura fina) al pintar
	float lum_orig = dot(alb, vec3(0.299, 0.587, 0.114));
	float sombreado = clamp(lum_orig / 0.28, 0.78, 1.12);
	vec3 color_pintura = base_color.rgb * sombreado;

	// Reflejo de entorno 360 igual al de Carroceria.gdshader (siempre fuera de branch para evitar TDR en Intel OpenGL)
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 refl_dir = reflect(-view_dir, normalize(world_normal));
	vec3 env_col = textureLod(env_map, dir_to_equirect_uv(refl_dir), 1.0).rgb;
	float fresnel = pow(1.0 - max(dot(normalize(world_normal), view_dir), 0.0), 3.0);
	float refl_mix = activar_reflejo_entorno ? clamp((0.18 + fresnel * 0.82) * intensidad_reflejo, 0.0, 0.65) : 0.0;
	color_pintura = mix(color_pintura, env_col, refl_mix);

	ALBEDO = mix(alb, color_pintura, es_carroceria);
	METALLIC = mix(orm.b, paint_metallic, es_carroceria);
	ROUGHNESS = mix(orm.g, paint_roughness, es_carroceria);
	SPECULAR = mix(0.5, paint_specular, es_carroceria);
	CLEARCOAT = mix(0.0, clearcoat, es_carroceria);
	CLEARCOAT_ROUGHNESS = mix(1.0, clearcoat_roughness_val, es_carroceria);

	NORMAL_MAP = texture(tex_normal, uv).rgb;
	NORMAL_MAP_DEPTH = mix(normal_scale, 0.25, es_carroceria);
	EMISSION = emi * emission_energy;
}
