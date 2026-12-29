// ═══════════════════════════════════════════════════════════════════════════════
// Carroceria.gdshader — Pintura Automotriz Fotorrealista de Alta Fidelidad
// Incluye: Laca bicapa con piel de naranja (orange peel), micro-escamas metálicas (flakes),
// compatibilidad con capas dinámicas de polvo, barro procedural y lluvia.
// Proyecto: Nuestra Tierra 2.0
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// --- Configuración de Pintura Base ---
group_uniforms Pintura_Base;
uniform vec4 base_color : source_color = vec4(0.55, 0.76, 0.70, 1.0);
uniform float metallic : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float roughness : hint_range(0.01, 1.0, 0.01) = 0.18;
uniform float specular_strength : hint_range(0.0, 1.0, 0.05) = 0.60;

// --- Micro-Escamas Metálicas (Flakes) ---
group_uniforms Pintura_Base.Micro_Escamas;
uniform bool activar_escamas = true;
uniform float escala_escamas : hint_range(50.0, 500.0, 10.0) = 240.0;
uniform float brillo_escamas : hint_range(0.0, 1.0, 0.05) = 0.30;

// --- Laca y Acabado Automotriz (Clearcoat) ---
group_uniforms Laca_Clearcoat;
uniform float clearcoat : hint_range(0.0, 1.0, 0.05) = 1.0;
uniform float clearcoat_roughness_val : hint_range(0.01, 0.3, 0.005) = 0.035;
// Ondulación sutil de piel de naranja ("orange peel") para romper reflejos de espejo computarizados
uniform bool activar_piel_naranja = true;
uniform float escala_piel_naranja : hint_range(20.0, 200.0, 5.0) = 85.0;
uniform float fuerza_piel_naranja : hint_range(0.0, 0.05, 0.002) = 0.008;

// --- Control dinámico de suciedad y desgaste (desde GDScript) ---
group_uniforms Desgaste_Y_Clima;
instance uniform float dirt_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform float mud_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform float wet_amount : hint_range(0.0, 1.0) = 0.0;
uniform float nivel_lluvia : hint_range(0.0, 1.0, 0.01) = 0.0;

// --- Texturas ---
group_uniforms Texturas;
uniform sampler2D dirt_noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_noise_tex : source_color, filter_linear_mipmap, repeat_enable;

group_uniforms Reflejo_Entorno;
uniform bool activar_reflejo_entorno = false;
uniform sampler2D env_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensidad_reflejo : hint_range(0.0, 1.0, 0.05) = 0.28;

// --- Colores de suciedad ---
group_uniforms Suciedad_Colores;
uniform vec4 dust_color : source_color = vec4(0.62, 0.54, 0.42, 1.0);
uniform vec4 mud_color : source_color = vec4(0.28, 0.20, 0.12, 1.0);
uniform vec4 mud_streak_color : source_color = vec4(0.18, 0.13, 0.08, 1.0);

// --- Escalas y profundidades de normales ---
group_uniforms Escalas_Y_Relieve;
uniform float dust_scale : hint_range(0.1, 10.0) = 3.0;
uniform float mud_scale : hint_range(0.1, 10.0) = 1.8;
uniform float wet_scale : hint_range(0.1, 10.0) = 4.0;
uniform float dust_normal_depth : hint_range(0.0, 2.0) = 0.4;
uniform float mud_normal_depth : hint_range(0.0, 3.0) = 1.4;

// --- Vinilos Vectoriales 3D Libres (Proyeccion Planar por Capa) ---
group_uniforms Vinilos_Personalizados;
uniform bool activar_vinilos = false;
uniform int vinyl_count = 0;
uniform sampler2D vinyl_atlas_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D vinyl_data_tex : filter_nearest, repeat_disable;
uniform mat4 mesh_to_vehicle = mat4(1.0);
uniform vec3 vehicle_bounds_min = vec3(-1.0, 0.0, -2.0);
uniform vec3 vehicle_bounds_size = vec3(2.0, 1.6, 4.0);

// --- Sombreado Tipo Raytracing Falso (Horneado Multi-Ángulo en UV2) ---
group_uniforms Horneado_Raytracing_Falso;
uniform bool activar_raytrace_falso = false;
uniform sampler2D raytrace_bake_tex : filter_linear_mipmap, repeat_disable;
uniform vec3 bake_dir_weights = vec3(0.34, 0.33, 0.33);
uniform vec3 bake_sun_local = vec3(0.0, 0.72, -0.70);
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.88;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.94;
uniform float bake_gi_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec3 bake_sky_color : source_color = vec3(0.55, 0.72, 0.95);
uniform vec3 bake_horizon_color : source_color = vec3(0.86, 0.90, 0.96);
uniform vec3 bake_ground_color : source_color = vec3(0.18, 0.15, 0.12);
uniform vec3 bake_sun_color : source_color = vec3(1.0, 0.95, 0.86);
uniform vec3 bake_sun_world = vec3(0.25, 0.72, -0.65);
uniform float bake_sol_intensidad : hint_range(0.0, 1.0) = 0.85;

// Solo 2 instance uniforms ligeros con índice fijo (coincide con vehiculo_pbr_horneado.gdshader)
instance uniform vec3 inst_bake_dir_weights : instance_index(4) = vec3(0.0, 0.0, 0.0);
instance uniform vec2 inst_veh_y_range : instance_index(5) = vec2(-9999.0, 2.5);

varying float v_height;
varying vec3 v_world_pos;
varying vec3 v_local_pos;
varying vec3 v_veh_pos;
varying vec3 v_veh_norm;

float hash3D(vec3 p) {
	p = fract(p * vec3(443.8975, 397.2973, 491.1871));
	p += dot(p.xyz, p.yzx + 19.19);
	return fract(p.x * p.y * p.z);
}

void vertex() {
	v_height = VERTEX.y;
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_veh_pos = (mesh_to_vehicle * vec4(VERTEX, 1.0)).xyz;
	v_veh_norm = normalize(mat3(mesh_to_vehicle) * NORMAL);
}

vec3 bump_normal(sampler2D tex, vec2 uv, float strength) {
	float s01 = texture(tex, uv + vec2(-0.008, 0.0)).r;
	float s21 = texture(tex, uv + vec2( 0.008, 0.0)).r;
	float s10 = texture(tex, uv + vec2(0.0, -0.008)).r;
	float s12 = texture(tex, uv + vec2(0.0,  0.008)).r;
	vec3 va = normalize(vec3(2.0, 0.0, s21 - s01));
	vec3 vb = normalize(vec3(0.0, 2.0, s12 - s10));
	return cross(va, vb) * strength;
}

void fragment() {
	vec3 n_view = normalize(VIEW);
	vec3 normal_acumulada = NORMAL;

	// 1. Simulación de piel de naranja ("orange peel") en la laca automotriz
	if (activar_piel_naranja && clearcoat > 0.1) {
		vec3 coord_piel = v_local_pos * escala_piel_naranja;
		float n_piel_x = (hash3D(floor(coord_piel)) * 2.0 - 1.0);
		float n_piel_z = (hash3D(floor(coord_piel + vec3(1.7, 3.1, 0.9))) * 2.0 - 1.0);
		normal_acumulada = normalize(normal_acumulada + vec3(n_piel_x, 0.0, n_piel_z) * fuerza_piel_naranja);
	}

	// 2. Color base de pintura y micro-escamas metálicas (Flakes)
	vec3 albedo_paint = base_color.rgb;
	if (activar_escamas) {
		vec3 coord_escamas = v_local_pos * escala_escamas;
		float flake = step(0.70, hash3D(floor(coord_escamas)));
		float flake_spec = pow(clamp(dot(n_view, normal_acumulada), 0.0, 1.0), 3.0) * flake * brillo_escamas;
		albedo_paint += albedo_paint * flake_spec;
	}

	// 2b. Vinilos vectoriales 3D libres (se deslizan entre superficies verticales, curvas y horizontales)
	if (activar_vinilos && vinyl_count > 0) {
		for (int i = 0; i < 24; i++) {
			if (i >= vinyl_count) {
				break;
			}
			vec4 d0 = texelFetch(vinyl_data_tex, ivec2(i, 0), 0); // pos.xyz, cell_idx
			vec4 d1 = texelFetch(vinyl_data_tex, ivec2(i, 1), 0); // right.xyz, scale_x
			vec4 d2 = texelFetch(vinyl_data_tex, ivec2(i, 2), 0); // up.xyz, scale_y
			vec4 d3 = texelFetch(vinyl_data_tex, ivec2(i, 3), 0); // color.rgba

			vec3 v_pos = d0.xyz;
			vec3 v_right = d1.xyz;
			vec3 v_up = d2.xyz;
			vec3 v_norm = normalize(cross(v_right, v_up));
			vec3 rel = v_veh_pos - v_pos;
			float dist_n = dot(rel, v_norm);
			float facing = dot(v_veh_norm, v_norm);
			if (abs(dist_n) < 0.65 && facing > 0.15) {
				float u = dot(rel, v_right) / max(abs(d1.w), 0.02) + 0.5;
				float v = -dot(rel, v_up) / max(abs(d2.w), 0.02) + 0.5;
				if (d1.w < 0.0) {
					u = 1.0 - u;
				}
				if (u > 0.01 && u < 0.99 && v > 0.01 && v < 0.99) {
					int cell = int(round(d0.w));
					int cx = cell % 4;
					int cy = cell / 4;
					vec2 cell_uv = (vec2(float(cx), float(cy)) + vec2(u, v)) * 0.25;
					float shape_a = texture(vinyl_atlas_tex, cell_uv).a;
					float edge_fade = smoothstep(0.15, 0.35, facing);
					albedo_paint = mix(albedo_paint, d3.rgb, shape_a * d3.a * edge_fade);
				}
			}
		}
	}

	// 3. UVs triplanares para capas de polvo y barro
	vec2 uv_dust = v_world_pos.xz * dust_scale;
	vec2 uv_mud  = v_world_pos.xz * mud_scale;
	vec2 uv_wet  = v_world_pos.xz * wet_scale;

	float noise_dust = 0.0;
	if (dirt_amount > 0.001) {
		noise_dust = texture(dirt_noise_tex, uv_dust).r;
	}

	float noise_mud = 0.0;
	float mud_streaks = 0.0;
	if (mud_amount > 0.001) {
		noise_mud = texture(mud_noise_tex, uv_mud).r;
		float noise_mud2 = texture(mud_noise_tex, uv_mud * 0.5 + vec2(0.3, 0.7)).r;
		mud_streaks = noise_mud * noise_mud2;
	}

	float noise_wet = 0.0;
	float wet_total = max(wet_amount, nivel_lluvia);
	if (wet_total > 0.001) {
		noise_wet = texture(wet_noise_tex, uv_wet).r;
	}

	// 4. Gradientes de altura y máscaras
	float height_dust = smoothstep(2.0, -0.5, v_height);
	float height_mud  = smoothstep(1.2, -1.0, v_height);
	float height_wet  = clamp(1.0 - v_height * 0.15, 0.0, 1.0);

	float dust_mask = 0.0;
	if (dirt_amount > 0.001) {
		dust_mask = smoothstep(1.0 - dirt_amount, 1.05 - dirt_amount, noise_dust * height_dust);
	}

	float mud_mask = 0.0;
	if (mud_amount > 0.001) {
		float mud_base = smoothstep(1.0 - mud_amount, 1.08 - mud_amount, noise_mud * height_mud);
		mud_mask = clamp(mud_base + mud_streaks * mud_amount * 0.6, 0.0, 1.0);
	}

	float wet_mask = 0.0;
	if (wet_total > 0.001) {
		wet_mask = wet_total * (0.6 + noise_wet * 0.4) * height_wet;
	}

	// 5. Aplicación de normales de barro y polvo
	if (dust_mask > 0.01) {
		vec3 n_dust = bump_normal(dirt_noise_tex, uv_dust, dust_normal_depth);
		normal_acumulada = mix(normal_acumulada, normalize(normal_acumulada + n_dust), dust_mask * 0.5);
	}
	if (mud_mask > 0.01) {
		vec3 n_mud  = bump_normal(mud_noise_tex,  uv_mud,  mud_normal_depth);
		normal_acumulada = mix(normal_acumulada, normalize(normal_acumulada + n_mud), mud_mask);
	}
	NORMAL = normalize(normal_acumulada);

	// 6. Mezcla de albedo (Pintura PBR pura -> Polvo -> Barro -> Mojado)
	vec3 with_dust = mix(albedo_paint, dust_color.rgb, dust_mask);
	vec3 mud_final_color = mix(mud_color.rgb, mud_streak_color.rgb, clamp(mud_streaks * 2.0, 0.0, 1.0));
	vec3 with_mud = mix(with_dust, mud_final_color, mud_mask);
	vec3 wet_darkened = with_mud * (1.0 - wet_mask * 0.25);

	// Reflejo panorámico 360° en la laca automotriz (atenuado en zonas sucias/barro)
	vec3 emis_cc = vec3(0.0);
	if (activar_reflejo_entorno) {
		vec3 view_dir_w = normalize((INV_VIEW_MATRIX * vec4(-n_view, 0.0)).xyz);
		vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 refl_w = reflect(view_dir_w, norm_w);
		float u_env = fract(atan(refl_w.z, refl_w.x) / 6.2831853 + 0.5);
		float v_env = 0.5 - asin(clamp(refl_w.y, -1.0, 1.0)) / 3.14159265;
		vec3 env_col = textureLod(env_map, vec2(u_env, v_env), clearcoat_roughness_val * 5.0).rgb;
		float fresnel_cc = pow(1.0 - clamp(dot(NORMAL, n_view), 0.0, 1.0), 2.5);
		float clean_factor = clearcoat * (1.0 - mud_mask) * (1.0 - dust_mask * 0.85);
		float refl_mix = clamp((0.18 + 0.82 * fresnel_cc) * intensidad_reflejo * clean_factor, 0.0, 0.65);
		wet_darkened = mix(wet_darkened, env_col * (0.45 + 0.55 * wet_darkened), refl_mix);
		emis_cc = env_col * (0.12 + 0.24 * fresnel_cc) * clean_factor * intensidad_reflejo;
	}

	ALBEDO = wet_darkened;
	EMISSION = emis_cc;

	// 7. Parámetros PBR
	float m_dust = mix(metallic, 0.0, dust_mask);
	float r_dust = mix(roughness, 0.92, dust_mask);

	float m_mud = mix(m_dust, 0.0, mud_mask);
	float r_mud = mix(r_dust, 0.98, mud_mask);

	float wet_influence = wet_mask * (1.0 - mud_mask);
	METALLIC = mix(m_mud, 0.0, wet_influence);
	ROUGHNESS = mix(r_mud, 0.05, wet_influence);

	float spec = mix(specular_strength, 0.85, wet_influence);
	SPECULAR = mix(spec, 0.0, mud_mask);

	// Clearcoat automotriz de alta gama
	CLEARCOAT = clearcoat * (1.0 - mud_mask) * (1.0 - dust_mask * 0.8);
	CLEARCOAT_ROUGHNESS = mix(clearcoat_roughness_val, 0.5, dust_mask);

	// 8. Sombreado tipo raytracing falso + Iluminación Avanzada Falsa ("Ultra")
	vec3 w_dir = (dot(inst_bake_dir_weights, vec3(1.0)) > 0.01) ? inst_bake_dir_weights : bake_dir_weights;
	vec3 sky_col = bake_sky_color;
	vec3 hor_col = bake_horizon_color;
	vec3 gnd_col = bake_ground_color;
	vec3 sun_col = bake_sun_color;
	vec3 sun_w = normalize(bake_sun_world);
	float sol_int = clamp(bake_sol_intensidad, 0.08, 1.0);

	vec3 norm_w_lit = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 view_w_lit = normalize((INV_VIEW_MATRIX * vec4(n_view, 0.0)).xyz);
	float hemi = clamp(norm_w_lit.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 gi_col = mix(gnd_col, hor_col, smoothstep(0.0, 0.52, hemi));
	gi_col = mix(gi_col, sky_col, smoothstep(0.45, 1.0, hemi));

	// Altura real en espacio del vehículo (evita costuras en puertas con pivote propio)
	float h_norm = 0.5;
	if (inst_veh_y_range.x > -9000.0) {
		h_norm = clamp((v_world_pos.y - inst_veh_y_range.x) / max(inst_veh_y_range.y, 0.5), 0.0, 1.0);
	}

	float total_occ = 1.0;
	float ao_factor = 1.0;

	if (activar_raytrace_falso) {
		vec4 bake = texture(raytrace_bake_tex, UV2);
		float dir_shadow = clamp(dot(bake.rgb, w_dir), 0.0, 1.0);
		float ao_bake = pow(clamp(bake.a, 0.0, 1.0), 1.15);

		float shadow_factor = mix(1.0, dir_shadow, bake_shadow_strength * sol_int);
		ao_factor = mix(1.0, ao_bake, bake_ao_strength);
		total_occ = shadow_factor * ao_factor;
	} else {
		// AO procedural universal de bajos + caras inferiores (para vehículos sin bake UV2)
		float lower_ao = mix(0.48, 1.0, smoothstep(0.0, 0.38, h_norm));
		float down_ao = mix(0.58, 1.0, smoothstep(-0.85, 0.20, norm_w_lit.y));
		ao_factor = lower_ao * down_ao;
		total_occ = ao_factor;
	}

	// Aplicar oclusión + GI hemisférica
	float occ_lit = mix(0.12, 1.0, total_occ);
	ALBEDO = ALBEDO * occ_lit + wet_darkened * gi_col * bake_gi_strength * ao_factor;
	EMISSION *= mix(0.15, 1.0, total_occ);
	SPECULAR *= mix(0.18, 1.0, total_occ);
	CLEARCOAT *= mix(0.20, 1.0, total_occ);
	AO = ao_factor;
	AO_LIGHT_AFFECT = 0.88;

	// Rim Light / Backlight solar sutil en carrocería limpia (realza bordes al amanecer/atardecer)
	float ndv_lit = clamp(dot(norm_w_lit, view_w_lit), 0.0, 1.0);
	float rim_dir = clamp(dot(-view_w_lit, sun_w) * 0.5 + 0.5, 0.0, 1.0);
	float rim_sun = pow(1.0 - ndv_lit, 3.4) * smoothstep(0.30, 0.95, rim_dir) * smoothstep(-0.1, 0.5, norm_w_lit.y + 0.3);
	EMISSION += sun_col * rim_sun * 0.22 * sol_int * ao_factor * (1.0 - mud_mask);
}
