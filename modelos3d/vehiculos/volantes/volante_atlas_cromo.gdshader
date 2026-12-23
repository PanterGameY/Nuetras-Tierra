shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;

// Atlas unico 1024x1024 del volante (coordenadas Godot/glTF, origen V=0 arriba):
//   UV.y <  0.5 (arriba):  Left = Madera / Carbono+Neon | Right = Cuero perforado
//   UV.y >= 0.5 (abajo):   Cromo real con reflejo_entorno_360.png (igual a cromo_automotriz.gdshader)
uniform sampler2D atlas_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D env_map : source_color, filter_linear_mipmap, repeat_enable;

uniform vec4 color_cromo : source_color = vec4(0.92, 0.94, 0.97, 1.0);
uniform vec4 tinte_borde : source_color = vec4(0.97, 0.98, 1.0, 1.0);
uniform float fuerza_fresnel : hint_range(0.0, 2.0) = 0.45;
uniform float intensidad_reflejo : hint_range(0.0, 1.5) = 0.90;
uniform float cromo_tint_pantera : hint_range(0.0, 1.0) = 0.0;
uniform float neon_emision : hint_range(0.0, 4.0) = 0.0;

void fragment() {
	vec3 tex_col = texture(atlas_tex, UV).rgb;
	vec3 n = NORMAL;
	vec3 v = VIEW;
	float n_dot_v = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - n_dot_v, 3.5);

	// Zona de cuero perforado (Top-Right en PNG -> Godot UV.y < 0.5, UV.x >= 0.5)
	bool es_cuero = (UV.y < 0.5 && UV.x >= 0.5);
	// Zona de madera / carbono neon (Top-Left en PNG -> Godot UV.y < 0.5, UV.x < 0.5)
	bool es_aro = (UV.y < 0.5 && UV.x < 0.5);
	// Zona cromada (Bottom half en PNG -> Godot UV.y >= 0.5 -> brazos ranurados + tapa/aro central)
	bool es_cromo = (UV.y >= 0.5);

	vec3 albedo_out = tex_col;
	vec3 emis_out = vec3(0.0);
	float met_out = 0.04;
	float rough_out = 0.52;
	float spec_out = 0.5;

	if (es_cuero) {
		albedo_out = tex_col;
		met_out = 0.02;
		rough_out = 0.58;
		spec_out = 0.35;
	} else if (es_aro) {
		albedo_out = tex_col;
		met_out = mix(0.05, 0.38, cromo_tint_pantera);
		rough_out = mix(0.14, 0.18, cromo_tint_pantera);
		spec_out = 0.85;
		// Resaltar lineas azul neon del volante Pantera
		if (neon_emision > 0.01) {
			float cyan_mask = clamp((tex_col.b - tex_col.r) * 2.2, 0.0, 1.0);
			emis_out = tex_col * cyan_mask * neon_emision;
		}
	} else if (es_cromo) {
		// Reflejo panoramico 360° identico a materiales/Vehiculos/cromo_automotriz.gdshader
		vec3 view_dir_w = normalize((INV_VIEW_MATRIX * vec4(-v, 0.0)).xyz);
		vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 refl_w = reflect(view_dir_w, norm_w);
		float safe_x = (abs(refl_w.x) < 0.0001 && abs(refl_w.z) < 0.0001) ? 0.0001 : refl_w.x;
		float u_env = fract(atan(refl_w.z, safe_x) / 6.2831853 + 0.5);
		float v_env = 0.5 - asin(clamp(refl_w.y, -1.0, 1.0)) / 3.14159265;
		vec3 env_col = textureLod(env_map, vec2(u_env, v_env), 0.12).rgb;

		vec3 base_cromo = mix(color_cromo.rgb, vec3(0.26, 0.32, 0.42), cromo_tint_pantera);
		vec3 chrome_env = env_col * mix(base_cromo, tinte_borde.rgb, fresnel * fuerza_fresnel);

		// Preservar brillo azul neon en el doble anillo del centro Pantera
		float cyan_ring = clamp((tex_col.b - tex_col.r) * 2.4, 0.0, 1.0) * step(0.1, neon_emision);
		albedo_out = mix(mix(tex_col, chrome_env, 0.88), tex_col, cyan_ring);
		emis_out = mix(chrome_env * (0.48 + 0.32 * fresnel) * intensidad_reflejo, tex_col * neon_emision * 1.15, cyan_ring);
		met_out = mix(0.22, 0.55, cromo_tint_pantera);
		rough_out = 0.14;
		spec_out = 0.95;
	}

	ALBEDO = albedo_out;
	EMISSION = emis_out;
	METALLIC = met_out;
	ROUGHNESS = rough_out;
	SPECULAR = spec_out;
}
