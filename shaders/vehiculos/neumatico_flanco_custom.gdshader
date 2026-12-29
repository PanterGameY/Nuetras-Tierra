shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Shader personalizable para flancos de neumático (mobile / gl_compatibility).
// Permite cambiar el color del caucho y del texto en 0 ms sin recargar texturas.
// tex_mascara: R = texto principal, G = texto secundario, B = anillos y grano.

uniform sampler2D tex_mascara : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_roughness : filter_linear_mipmap, repeat_disable;

uniform vec4 color_caucho : source_color = vec4(0.11, 0.118, 0.130, 1.0);
uniform vec4 color_texto : source_color = vec4(0.175, 0.185, 0.200, 1.0);
uniform vec4 color_detalle : source_color = vec4(0.155, 0.165, 0.180, 1.0);

uniform float fuerza_relieve : hint_range(0.0, 3.0) = 2.0;
uniform float rugosidad_caucho : hint_range(0.3, 1.0) = 0.86;
uniform float rugosidad_texto : hint_range(0.2, 1.0) = 0.56;
uniform float mostrar_texto : hint_range(0.0, 1.0) = 1.0;
uniform float polvo_suelo : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_polvo : source_color = vec4(0.42, 0.36, 0.26, 1.0);

void fragment() {
	vec3 mask = texture(tex_mascara, UV).rgb;
	float m_texto = mask.r * mostrar_texto;
	float m_detalle = mask.g * mostrar_texto;
	float m_grano = (mask.b - 0.45) * 0.12;

	vec3 col = color_caucho.rgb * (1.0 + m_grano);
	col = mix(col, color_detalle.rgb, m_detalle);
	col = mix(col, color_texto.rgb, m_texto);

	if (polvo_suelo > 0.005) {
		col = mix(col, color_polvo.rgb, polvo_suelo * (0.35 + (1.0 - m_texto) * 0.25));
	}

	float r_tex = texture(tex_roughness, UV).r;
	float rough = mix(rugosidad_caucho, rugosidad_texto, max(m_texto, m_detalle * 0.6));
	rough = clamp(mix(rough, r_tex, 0.35), 0.25, 0.96);

	ALBEDO = col;
	METALLIC = 0.0;
	ROUGHNESS = rough;
	SPECULAR = mix(0.28, 0.45, m_texto);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(tex_normal, UV).rgb, mostrar_texto);
	NORMAL_MAP_DEPTH = fuerza_relieve;
}
