// ═══════════════════════════════════════════════════════════════════════════════
// vehiculo_pbr_horneado.gdshader
// Sistema de Iluminación Avanzada Falsa ("Ultra Graphics" a ~0 FPS)
// Compatible con Forward Mobile y Compatibility (OpenGL 3)
//
// Características sin costo de GI/SSR/ShadowMaps:
// 1. Horneado raytraced dinámico 3-direcciones + AO (cuando hay UV2 + raytrace_bake_tex)
// 2. AO procedural universal mejorado (bajos, arcos de rueda, cavidades y altura real)
// 3. Fake IBL analítico (reflexión de cielo, banda de horizonte, disco solar y suelo)
// 4. Fake Clearcoat automotriz (barniz especular nítido con Fresnel de Schlick)
// 5. Rim Light / Backlight solar en ángulos rasantes (espectacular al amanecer/atardecer)
// 6. Clima dinámico (lluvia con barniz húmedo + nieve acumulada en caras superiores)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

group_uniforms PBR_Base;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform bool usar_albedo_tex = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool usar_normal_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(0.0, 2.5) = 1.0;
uniform float metallic : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float roughness : hint_range(0.01, 1.0, 0.01) = 0.5;
uniform float specular : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms Emision;
uniform bool emission_enabled = false;
uniform vec4 emission_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0, 0.05) = 1.0;

group_uniforms Horneado_Raytracing_Falso;
uniform bool activar_raytrace_falso = false;
uniform sampler2D raytrace_bake_tex : filter_linear_mipmap, repeat_disable;
uniform vec3 bake_dir_weights = vec3(0.34, 0.33, 0.33);
uniform vec3 bake_sun_local = vec3(0.0, 0.72, -0.70);
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.82;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.90;
uniform float bake_ao_floor : hint_range(0.0, 1.0) = 0.16;
uniform float bake_gi_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec3 bake_sky_color : source_color = vec3(0.56, 0.74, 0.96);
uniform vec3 bake_horizon_color : source_color = vec3(0.86, 0.90, 0.96);
uniform vec3 bake_ground_color : source_color = vec3(0.22, 0.19, 0.15);
uniform vec3 bake_sun_color : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 bake_sun_world = vec3(0.25, 0.72, -0.65);
uniform float bake_sol_intensidad : hint_range(0.0, 1.0) = 0.85;

group_uniforms Iluminacion_Ultra_Falsa;
uniform bool activar_ao_universal = true;
uniform float universal_bajos_ao : hint_range(0.0, 1.0) = 0.64;
uniform float universal_arco_ao : hint_range(0.0, 0.8) = 0.36;
uniform float universal_fresnel_strength : hint_range(0.0, 1.0) = 0.42;
uniform float universal_fresnel_power : hint_range(1.5, 6.0) = 3.6;
uniform float fake_ibl_strength : hint_range(0.0, 1.0) = 0.46;
uniform float fake_clearcoat_strength : hint_range(0.0, 1.0) = 0.55;
uniform float fake_rim_strength : hint_range(0.0, 1.0) = 0.28;

group_uniforms Clima_Dinamico;
uniform float nivel_lluvia : hint_range(0.0, 1.0) = 0.0;
uniform float nivel_nieve : hint_range(0.0, 1.0) = 0.0;

// Solo 2 instance uniforms ligeros con índice fijo (coincide con Carroceria.gdshader)
instance uniform vec3 inst_bake_dir_weights : instance_index(4) = vec3(0.0, 0.0, 0.0);
instance uniform vec2 inst_veh_y_range : instance_index(5) = vec2(-9999.0, 2.5);

varying float v_local_y;
varying vec3 v_local_pos;
varying vec3 v_world_pos;

void vertex() {
	v_local_y = VERTEX.y;
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = albedo_color.rgb;
	if (usar_albedo_tex) {
		base *= texture(albedo_tex, UV).rgb;
	}

	if (usar_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}

	vec3 emis = vec3(0.0);
	if (emission_enabled) {
		emis = emission_color.rgb * emission_energy;
	}

	// Leer parámetros atmosféricos del material + pesos direccionales por instancia
	vec3 w_dir = (dot(inst_bake_dir_weights, vec3(1.0)) > 0.01) ? inst_bake_dir_weights : bake_dir_weights;
	vec3 sky_col = bake_sky_color;
	vec3 hor_col = bake_horizon_color;
	vec3 gnd_col = bake_ground_color;
	vec3 sun_col = bake_sun_color;
	vec3 sun_w = normalize(bake_sun_world);
	float sol_int = clamp(bake_sol_intensidad, 0.05, 1.0);

	// Vectores en espacio mundo para iluminación analítica ultra-ligera
	vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 refl_w = reflect(-view_w, norm_w);

	float hemi = clamp(norm_w.y * 0.5 + 0.5, 0.0, 1.0);
	// GI hemisférica de 3 bandas (suelo -> horizonte -> cielo)
	vec3 gi_col = mix(gnd_col, hor_col, smoothstep(0.0, 0.52, hemi));
	gi_col = mix(gi_col, sky_col, smoothstep(0.45, 1.0, hemi));

	float total_occ = 1.0;
	float ao_factor = 1.0;

	if (activar_raytrace_falso) {
		vec4 bake = texture(raytrace_bake_tex, UV2);
		float dir_shadow = clamp(dot(bake.rgb, w_dir), 0.0, 1.0);
		// Curva suave para dar profundidad sin aplastar detalles
		float ao_bake = pow(clamp(bake.a, 0.0, 1.0), 1.12);
		float shadow_factor = mix(1.0, dir_shadow, bake_shadow_strength * sol_int);
		ao_factor = mix(1.0, ao_bake, bake_ao_strength);
		total_occ = shadow_factor * ao_factor;
	}

	if (activar_ao_universal) {
		float h_norm = 0.5;
		if (inst_veh_y_range.x > -9000.0) {
			h_norm = clamp((v_world_pos.y - inst_veh_y_range.x) / max(inst_veh_y_range.y, 0.5), 0.0, 1.0);
		} else {
			h_norm = clamp(v_local_y / 2.5, 0.0, 1.0);
		}

		// Cuando ya hay raytrace horneado, aplicar solo un refuerzo sutil de bajos para anclar al piso
		float peso_uni = activar_raytrace_falso ? 0.25 : 1.0;
		float lower_ao = mix(1.0 - universal_bajos_ao * peso_uni, 1.0, smoothstep(0.0, 0.44, h_norm));
		float down_ao = mix(1.0 - 0.40 * peso_uni, 1.0, smoothstep(-0.85, 0.22, norm_w.y));
		float uni_ao = lower_ao * down_ao;

		ao_factor *= uni_ao;
		total_occ *= uni_ao;
	}

	float rgh_final = roughness;
	float met_final = metallic;
	float spec = specular;

	// Capa superior de lluvia (brillo húmedo + ligero oscurecimiento en techos/capós)
	if (nivel_lluvia > 0.01) {
		float cara_arriba_ll = smoothstep(0.18, 0.72, norm_w.y);
		float m_ll = nivel_lluvia * (0.35 + 0.65 * cara_arriba_ll);
		base *= (1.0 - 0.16 * m_ll);
		rgh_final = mix(rgh_final, 0.08, m_ll * 0.82);
		spec = mix(spec, 0.90, m_ll * 0.70);
	}

	// Capa superior de nieve acumulada (solo caras mirando hacia arriba)
	float m_nv = 0.0;
	if (nivel_nieve > 0.01) {
		float ruido_nv = fract(sin(dot(v_local_pos.xz, vec2(12.9898, 78.233))) * 43758.5453);
		float cara_arriba_nv = smoothstep(0.42 - nivel_nieve * 0.16, 0.82, norm_w.y + (ruido_nv - 0.5) * 0.08);
		m_nv = clamp(cara_arriba_nv * nivel_nieve * 1.15, 0.0, 1.0);
		vec3 color_nieve = vec3(0.90, 0.94, 0.99);
		base = mix(base, color_nieve, m_nv);
		met_final = mix(met_final, 0.0, m_nv);
		rgh_final = mix(rgh_final, 0.78, m_nv);
		spec = mix(spec, 0.42, m_nv);
	}

	if (activar_raytrace_falso || activar_ao_universal) {
		float occ_lit = mix(bake_ao_floor, 1.0, total_occ);

		// Rebote de luz solar en el suelo (warm ground bounce en bajos)
		float bounce_mask = clamp(-norm_w.y * 0.5 + 0.5, 0.0, 1.0) * (1.0 - hemi);
		vec3 ground_bounce = gnd_col * sun_col * (0.28 * sol_int * bounce_mask);

		// Iluminación difusa con GI hemisférica + oclusión
		base = base * occ_lit + base * (gi_col * bake_gi_strength + ground_bounce) * ao_factor;
		spec *= mix(0.25, 1.0, total_occ);
		AO = ao_factor;
		AO_LIGHT_AFFECT = 0.88;

		// ── Fake IBL Analítico (reflejo de cielo + horizonte + suelo) ──
		float ndv = clamp(dot(norm_w, view_w), 0.0, 1.0);
		float fresnel_schlick = pow(1.0 - ndv, universal_fresnel_power);
		float gloss = clamp(1.0 - rgh_final, 0.0, 1.0);
		float gloss_sq = gloss * gloss;

		// Mapa de entorno analítico de 3 bandas según refl_w.y
		float ry = refl_w.y;
		// Banda luminosa del horizonte (clave para dar aspecto automotriz "ultra")
		float horizon_band = exp(-abs(ry) * mix(3.2, 9.5, gloss));
		vec3 env_refl = mix(gnd_col * 0.75, sky_col, smoothstep(-0.18, 0.45, ry));
		env_refl = mix(env_refl, hor_col * 1.18, horizon_band * (0.55 + 0.35 * gloss));

		// Reflejo especular falso del disco solar (clearcoat + metálico)
		float sun_align = max(dot(refl_w, sun_w), 0.0);
		float sun_power = mix(14.0, 160.0, gloss_sq);
		float sun_spec = pow(sun_align, sun_power) * sol_int * total_occ;

		// En metales, el reflejo se tiñe con el color del metal; en pintura, con el barniz blanco
		vec3 refl_tint = mix(vec3(1.0), base, met_final * 0.85);
		float vis_refl = mix(0.20, 1.0, ao_factor) * (1.0 - m_nv * 0.85);

		// Aporte Fake IBL en carrocería, cromo y superficies pulidas
		float ibl_w = fake_ibl_strength * gloss_sq * mix(0.22, 1.0, fresnel_schlick * 0.75 + met_final * 0.65);
		emis += env_refl * refl_tint * ibl_w * vis_refl * (0.45 + 0.55 * sol_int);

		// Barniz automotriz falso (Clearcoat nítido solo en materiales brillantes, no en caucho mate)
		float es_pintura_brillante = smoothstep(0.45, 0.08, rgh_final);
		float coat_fresnel = 0.04 + 0.96 * pow(1.0 - ndv, 4.5);
		float coat_sun = pow(sun_align, 220.0) * sol_int * total_occ;
		emis += (env_refl * coat_fresnel * 0.32 + sun_col * coat_sun * 0.55)
			* fake_clearcoat_strength * es_pintura_brillante * vis_refl;

		// Brillo especular suave del sol sobre la pintura
		emis += sun_col * refl_tint * sun_spec * (0.20 + 0.35 * gloss) * vis_refl;

		// Rim Light / Backlight solar en bordes rasantes (realza silueta al amanecer/atardecer)
		float rim_dir = clamp(dot(-view_w, sun_w) * 0.5 + 0.5, 0.0, 1.0);
		float rim_sun = pow(1.0 - ndv, 3.2) * smoothstep(0.25, 0.95, rim_dir) * smoothstep(-0.1, 0.5, norm_w.y + 0.3);
		emis += sun_col * rim_sun * fake_rim_strength * sol_int * ao_factor * (0.35 + 0.65 * gloss) * (1.0 - m_nv * 0.7);

		// Fresnel clásico sutil de cielo en ángulos rasantes
		emis += sky_col * fresnel_schlick * universal_fresnel_strength * 0.35 * gloss * mix(0.25, 1.0, hemi) * ao_factor * (0.4 + met_final * 0.6);

		// Brillo extra en lluvia
		if (nivel_lluvia > 0.01) {
			float cara_arriba_ll2 = smoothstep(0.20, 0.75, norm_w.y);
			emis += (hor_col * 0.06 + sun_col * coat_sun * 0.25) * cara_arriba_ll2 * nivel_lluvia * ao_factor;
		}
	}

	ALBEDO = base;
	METALLIC = met_final;
	ROUGHNESS = rgh_final;
	SPECULAR = spec;
	EMISSION = emis;
}
