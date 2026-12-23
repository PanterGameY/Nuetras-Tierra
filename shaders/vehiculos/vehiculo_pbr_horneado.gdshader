// ═══════════════════════════════════════════════════════════════════════════════
// vehiculo_pbr_horneado.gdshader
// Shader PBR universal compatible con Forward Mobile / Compatibility (OpenGL 3)
// - Funciona SIN UV2/horneado (AO vertical de bajos + GI hemisférica + Fresnel)
// - Suma oclusión raytraced horneada si el vehículo tiene UV2 + raytrace_bake_tex
// - Soporta parámetros por instancia (varios vehículos pueden compartir material)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

group_uniforms PBR_Base;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform bool usar_albedo_tex = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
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
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.80;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.88;
uniform float bake_ao_floor : hint_range(0.0, 1.0) = 0.14;
uniform float bake_gi_strength : hint_range(0.0, 1.0) = 0.20;
uniform vec3 bake_sky_color : source_color = vec3(0.58, 0.74, 0.96);
uniform vec3 bake_ground_color : source_color = vec3(0.20, 0.17, 0.13);

group_uniforms Universal_Sin_UV2;
uniform bool activar_ao_universal = true;
uniform float universal_bajos_ao : hint_range(0.0, 1.0) = 0.68;
uniform float universal_arco_ao : hint_range(0.0, 0.8) = 0.34;
uniform float universal_fresnel_strength : hint_range(0.0, 1.0) = 0.36;
uniform float universal_fresnel_power : hint_range(1.5, 6.0) = 3.8;

// Parámetros por instancia actualizados desde C++ (IluminacionFalsaVehiculo)
instance uniform vec3 inst_bake_dir_weights = vec3(0.0, 0.0, 0.0);
instance uniform vec3 inst_bake_sun_local = vec3(0.0, 0.0, 0.0);
instance uniform vec3 inst_sky_color = vec3(0.0, 0.0, 0.0);
instance uniform vec3 inst_ground_color = vec3(0.0, 0.0, 0.0);
instance uniform vec2 inst_height_range = vec2(0.0, 2.5);

varying float v_local_y;
varying vec3 v_local_pos;

void vertex() {
	v_local_y = VERTEX.y;
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 base = albedo_color.rgb;
	if (usar_albedo_tex) {
		base *= texture(albedo_tex, UV).rgb;
	}

	vec3 emis = vec3(0.0);
	if (emission_enabled) {
		emis = emission_color.rgb * emission_energy;
	}

	// Usar valores por instancia si IluminacionFalsaVehiculo los estableció
	vec3 w_dir = (dot(inst_bake_dir_weights, vec3(1.0)) > 0.01) ? inst_bake_dir_weights : bake_dir_weights;
	vec3 sky_col = (dot(inst_sky_color, vec3(1.0)) > 0.01) ? inst_sky_color : bake_sky_color;
	vec3 gnd_col = (dot(inst_ground_color, vec3(1.0)) > 0.01) ? inst_ground_color : bake_ground_color;

	vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi = clamp(norm_w.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 gi_col = mix(gnd_col, sky_col, hemi);

	float total_occ = 1.0;
	float ao_factor = 1.0;

	if (activar_raytrace_falso) {
		vec4 bake = texture(raytrace_bake_tex, UV2);
		float dir_shadow = dot(bake.rgb, w_dir);
		float ao_bake = bake.a;
		float shadow_factor = mix(1.0, dir_shadow, bake_shadow_strength);
		ao_factor = mix(1.0, ao_bake, bake_ao_strength);
		total_occ = shadow_factor * ao_factor;
	}

	if (activar_ao_universal && !activar_raytrace_falso) {
		float h_span = max(inst_height_range.y - inst_height_range.x, 0.5);
		float h_norm = clamp((v_local_y - inst_height_range.x) / h_span, 0.0, 1.0);
		// Oscurecer suavemente bajos, chasis, arcos de rueda laterales y zona inferior
		float lower_ao = mix(1.0 - universal_bajos_ao, 1.0, smoothstep(0.0, 0.46, h_norm));
		float down_ao = mix(0.60, 1.0, smoothstep(-0.85, 0.20, norm_w.y));
		float wheel_band = (1.0 - smoothstep(0.10, 0.48, h_norm)) * smoothstep(0.25, 0.88, abs(v_local_pos.x));
		float arch_ao = 1.0 - wheel_band * universal_arco_ao * (1.0 - smoothstep(0.15, 0.65, abs(norm_w.y)));
		float uni_ao = lower_ao * down_ao * arch_ao;
		ao_factor *= uni_ao;
		total_occ *= uni_ao;
	}

	float spec = specular;

	if (activar_raytrace_falso || activar_ao_universal) {
		float occ_lit = mix(bake_ao_floor, 1.0, total_occ);
		base = base * occ_lit + base * gi_col * bake_gi_strength * ao_factor;
		spec *= occ_lit;
		AO = ao_factor;
		AO_LIGHT_AFFECT = 0.85;

		// Reflexión Fresnel falsa de cielo en ángulos rasantes (da volumen automotriz)
		float ndv = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
		float fresnel = pow(1.0 - ndv, universal_fresnel_power);
		float gloss = clamp(1.0 - roughness, 0.0, 1.0);
		float sky_vis = mix(0.25, 1.0, hemi) * ao_factor;
		emis += sky_col * fresnel * universal_fresnel_strength * gloss * sky_vis * (0.35 + metallic * 0.65);
	}

	ALBEDO = base;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = spec;
	EMISSION = emis;
}
