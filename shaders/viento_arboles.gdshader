shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// ── Texturas y PBR ──
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 color_albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rugosidad : hint_range(0.0, 1.0) = 0.78;
uniform float umbral_alpha : hint_range(0.0, 1.0) = 0.45; // Umbral de Alpha Scissor para hojas

// ── Sombreado falso realista (0 sombras dinámicas) ──
uniform float fuerza_ao_base : hint_range(0.0, 1.0) = 0.66;
uniform float altura_ao_copa : hint_range(0.5, 8.0) = 3.2;
uniform float variacion_tono : hint_range(0.0, 0.25) = 0.11;
uniform float fuerza_luz_cielo : hint_range(0.0, 0.5) = 0.16;
uniform float translucidez_hojas : hint_range(0.0, 0.6) = 0.22;
uniform vec3 color_rebote_cielo : source_color = vec3(0.56, 0.74, 0.92);
uniform vec3 color_sombra_fresca : source_color = vec3(0.18, 0.25, 0.22);

// ── Viento ──
uniform float fuerza_viento : hint_range(0.0, 5.0) = 0.6;
uniform float velocidad_viento : hint_range(0.0, 10.0) = 3.0;
uniform float altura_minima = 0.0;
uniform float sensibilidad_altura = 0.8;

varying float v_local_y;
varying vec3 v_world_origin;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
	v_world_origin = MODEL_MATRIX[3].xyz;

	// Calcular el peso de viento usando la altura relativa local en Y
	float h = max(0.0, VERTEX.y - altura_minima);
	float peso = pow(h * sensibilidad_altura, 1.3);

	// Deformación de viento fluida
	float swing_x = sin(TIME * velocidad_viento + world_pos.x * 0.4) * 0.15 * fuerza_viento * peso;
	float swing_z = cos(TIME * velocidad_viento * 0.85 + world_pos.z * 0.4) * 0.15 * fuerza_viento * peso;

	// Micro temblor en las hojas
	float flutter = sin(TIME * velocidad_viento * 4.0 + world_pos.y * 5.0) * 0.03 * fuerza_viento * peso;

	VERTEX.x += swing_x + flutter;
	VERTEX.z += swing_z + flutter;
}

void fragment() {
	vec4 tex_color = texture(albedo_texture, UV) * color_albedo;

	// Variación orgánica de tono por árbol para que no se vean todos iguales
	float tree_seed = fract(sin(dot(v_world_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 tint_var = mix(vec3(0.92, 0.96, 0.88), vec3(1.08, 1.04, 0.92), tree_seed);
	vec3 base = mix(tex_color.rgb, tex_color.rgb * tint_var, clamp(variacion_tono * 4.0, 0.0, 1.0));

	// AO falso vertical (base/tronco más oscuro, copa más luminosa)
	float h_rel = clamp((v_local_y - altura_minima) / max(altura_ao_copa, 0.5), 0.0, 1.0);
	float ao_v = mix(1.0 - fuerza_ao_base, 1.0, smoothstep(0.0, 1.0, h_rel));

	// Rebote hemisférico frío/cálido según normal del mundo
	vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi = clamp(norm_w.y * 0.5 + 0.5, 0.0, 1.0);

	// Simular luz atravesando las hojas en los bordes
	float back_rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	vec3 foliage_lit = base * mix(color_sombra_fresca * 1.85, vec3(1.0), ao_v * mix(0.65, 1.0, hemi));
	foliage_lit += base * color_rebote_cielo * (hemi * fuerza_luz_cielo * ao_v);
	foliage_lit += base * vec3(1.15, 1.18, 0.72) * (back_rim * translucidez_hojas * h_rel);

	ALBEDO = foliage_lit;
	ALPHA = tex_color.a;
	ALPHA_SCISSOR_THRESHOLD = umbral_alpha;
	ROUGHNESS = clamp(rugosidad - back_rim * 0.08, 0.35, 1.0);
	AO = clamp(ao_v, 0.25, 1.0);
	AO_LIGHT_AFFECT = 0.75;
}
