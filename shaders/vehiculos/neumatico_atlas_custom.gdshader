shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Shader ATLAS único de neumático (1 sola textura atlas 1024x1024, 1 material, 1 draw call).
// Mitad superior (V: 0.0 -> 0.5): banda de rodadura (con repetición vertical V en el shader).
// Mitad inferior (V: 0.5 -> 1.0, U: 0.25 -> 0.75): flanco circular personalizable.

uniform sampler2D tex_atlas_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_atlas_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_atlas_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_atlas_mascara : filter_linear_mipmap, repeat_disable;

uniform vec4 color_caucho : source_color = vec4(0.11, 0.118, 0.130, 1.0);
uniform vec4 color_texto : source_color = vec4(0.175, 0.185, 0.200, 1.0);
uniform vec4 color_detalle : source_color = vec4(0.155, 0.165, 0.180, 1.0);

uniform float fuerza_relieve : hint_range(0.0, 3.0) = 1.85;
uniform float mostrar_texto : hint_range(0.0, 1.0) = 1.0;
uniform float intensidad_mojado : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv_atlas = UV;
	bool es_banda = (UV.y < 0.5);
	if (es_banda) {
		// Permitir tiling vertical de la banda dentro de la mitad superior del atlas (0.002 .. 0.498)
		uv_atlas.y = mix(0.003, 0.497, fract(UV.y * 2.0));
	}

	// Usar textureLod para evitar derivadas infinitas en el salto de fract() (causa TDR en Intel UHD OpenGL 3.3)
	vec3 alb = textureLod(tex_atlas_albedo, uv_atlas, 0.0).rgb;
	float rgh = textureLod(tex_atlas_roughness, uv_atlas, 0.0).r;
	vec3 nrm = textureLod(tex_atlas_normal, uv_atlas, 0.0).rgb;
	vec3 mask = textureLod(tex_atlas_mascara, uv_atlas, 0.0).rgb;

	if (!es_banda) {
		// Personalización en vivo del caucho y texto "NUESTRA TIERRA" en el flanco
		float m_texto = mask.r * mostrar_texto;
		float m_detalle = mask.g * mostrar_texto;
		vec3 tinte = color_caucho.rgb / vec3(0.11, 0.118, 0.130);
		vec3 col_fl = alb * mix(vec3(1.0), clamp(tinte, 0.35, 3.5), 0.72);
		col_fl = mix(col_fl, color_detalle.rgb, m_detalle * 0.85);
		col_fl = mix(col_fl, color_texto.rgb, m_texto);
		alb = col_fl;
		nrm = mix(vec3(0.5, 0.5, 1.0), nrm, mix(0.35, 1.0, mostrar_texto));
	}

	// Refuerzo sutil de humedad cuando está lloviendo
	if (intensidad_mojado > 0.01) {
		alb *= (1.0 - 0.22 * intensidad_mojado);
		rgh = mix(rgh, 0.18, 0.55 * intensidad_mojado);
	}

	ALBEDO = alb;
	METALLIC = 0.0;
	ROUGHNESS = clamp(rgh, 0.12, 0.96);
	SPECULAR = mix(0.30, 0.62, intensidad_mojado);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = fuerza_relieve;
}
