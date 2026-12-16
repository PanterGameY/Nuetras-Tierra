// ═══════════════════════════════════════════════════════════════════════════════
// vehiculo_pbr_horneado.gdshader
// Shader PBR ligero compatible con Forward Mobile / Compatibility (GLES3)
// con sombreado tipo raytracing falso (sombras multi-ángulo + AO + GI hemisférica)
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
uniform bool activar_raytrace_falso = true;
uniform sampler2D raytrace_bake_tex : filter_linear_mipmap, repeat_disable;
uniform vec3 bake_dir_weights = vec3(0.34, 0.33, 0.33);
uniform vec3 bake_sun_local = vec3(0.0, 0.72, -0.70);
uniform float bake_shadow_strength : hint_range(0.0, 1.0) = 0.80;
uniform float bake_ao_strength : hint_range(0.0, 1.0) = 0.88;
uniform float bake_ao_floor : hint_range(0.0, 1.0) = 0.22;
uniform float bake_gi_strength : hint_range(0.0, 1.0) = 0.28;
uniform vec3 bake_sky_color : source_color = vec3(0.55, 0.72, 0.95);
uniform vec3 bake_ground_color : source_color = vec3(0.18, 0.15, 0.12);

void fragment() {
	vec3 base = albedo_color.rgb;
	if (usar_albedo_tex) {
		base *= texture(albedo_tex, UV).rgb;
	}

	vec3 emis = vec3(0.0);
	if (emission_enabled) {
		emis = emission_color.rgb * emission_energy;
	}

	float spec = specular;

	if (activar_raytrace_falso) {
		vec4 bake = texture(raytrace_bake_tex, UV2);
		float dir_shadow = dot(bake.rgb, bake_dir_weights);
		float ao_bake = bake.a;

		float shadow_factor = mix(1.0, dir_shadow, bake_shadow_strength);
		float ao_factor = mix(1.0, ao_bake, bake_ao_strength);
		float total_occ = shadow_factor * ao_factor;

		vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float hemi = clamp(norm_w.y * 0.5 + 0.5, 0.0, 1.0);
		vec3 gi_col = mix(bake_ground_color, bake_sky_color, hemi);

		base = base * mix(bake_ao_floor, 1.0, total_occ) + base * gi_col * bake_gi_strength * ao_factor;
		spec *= mix(bake_ao_floor, 1.0, total_occ);
		AO = ao_factor;
		AO_LIGHT_AFFECT = 0.85;
	}

	ALBEDO = base;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = spec;
	EMISSION = emis;
}
