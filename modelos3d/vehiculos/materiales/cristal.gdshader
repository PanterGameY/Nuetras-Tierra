// ═══════════════════════════════════════════════════════════════════════════════
// cristal.gdshader — Cristal Automotriz Ultra-Ligero con Reflejo 360°
// Optimizado para Mobile / OpenGL 3 / Godot 4.8 (sin Clearcoat ni depth_draw_always)
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;

group_uniforms Vidrio_Base;
uniform vec4 glass_color : source_color = vec4(0.02, 0.035, 0.048, 1.0);
uniform float transparency : hint_range(0.0, 1.0) = 0.78;
uniform float roughness : hint_range(0.0, 1.0) = 0.03;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.95;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

group_uniforms Reflejo_Entorno_360;
uniform bool activar_reflejo_entorno = true;
uniform sampler2D env_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensidad_reflejo : hint_range(0.0, 2.0, 0.05) = 0.80;
uniform float reflejo_frontal_min : hint_range(0.0, 0.8, 0.01) = 0.12;
uniform float brillo_sol : hint_range(0.0, 2.0, 0.05) = 0.75;
uniform vec3 bake_sun_world = vec3(0.25, 0.72, -0.65);
uniform float bake_sol_intensidad : hint_range(0.0, 1.0) = 0.90;

group_uniforms Fresnel_Y_Laminado;
uniform float fresnel_power : hint_range(1.0, 8.0) = 4.2;
uniform float fresnel_intensity : hint_range(0.0, 1.0) = 0.85;
uniform vec4 fresnel_tint : source_color = vec4(0.55, 0.72, 0.78, 1.0);
uniform float surface_variation : hint_range(0.0, 0.1) = 0.008;

group_uniforms Polarizado_Y_Suciedad;
uniform bool tinted_glass = false;
uniform vec4 tint_color : source_color = vec4(0.08, 0.11, 0.13, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.25;
uniform sampler2D dirt_texture : hint_default_white;
uniform bool use_dirt_texture = false;
uniform float dirt_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dirt_color : source_color = vec4(0.38, 0.32, 0.26, 1.0);

group_uniforms Normal_Map;
uniform sampler2D normal_map_tex : hint_normal;
uniform bool use_normal_map = false;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_map_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}

	vec3 n_view = normalize(NORMAL);
	vec3 v_view = normalize(VIEW);
	vec3 n_eff = (dot(n_view, v_view) < 0.0) ? -n_view : n_view;

	vec3 albedo = glass_color.rgb;
	if (tinted_glass) {
		albedo = mix(albedo, tint_color.rgb, tint_strength);
	}

	float dirt = 0.0;
	if (use_dirt_texture && dirt_intensity > 0.0) {
		dirt = texture(dirt_texture, UV).r * dirt_intensity;
		albedo = mix(albedo, dirt_color.rgb, dirt * 0.65);
	}

	// Fresnel rápido (sin múltiples pow pesados)
	float NoV = clamp(dot(n_eff, v_view), 0.0, 1.0);
	float om = 1.0 - NoV;
	float om2 = om * om;
	float fresnel = clamp(om2 * om2 * fresnel_intensity, 0.0, 1.0);
	float limpieza = 1.0 - dirt * 0.80;

	vec3 final_albedo = mix(albedo, fresnel_tint.rgb, fresnel * 0.28);
	vec3 emis_refl = vec3(0.0);
	float refl_opacity_boost = 0.0;

	if (activar_reflejo_entorno) {
		vec3 view_dir_w = normalize((INV_VIEW_MATRIX * vec4(-v_view, 0.0)).xyz);
		vec3 norm_w = normalize((INV_VIEW_MATRIX * vec4(n_eff, 0.0)).xyz);
		vec3 refl_w = reflect(view_dir_w, norm_w);

		float safe_x = (abs(refl_w.x) < 0.0001 && abs(refl_w.z) < 0.0001) ? 0.0001 : refl_w.x;
		float u_env = fract(atan(refl_w.z, safe_x) * 0.15915494 + 0.5);
		float v_env = 0.5 - asin(clamp(refl_w.y, -1.0, 1.0)) * 0.31830989;
		vec3 env_col = texture(env_map, vec2(u_env, v_env)).rgb;

		// Contraste rápido (evita efecto lechoso sin usar pow(vec3))
		vec3 glass_env = env_col * (0.65 + 0.35 * env_col) * mix(vec3(1.0), fresnel_tint.rgb, 0.25);

		float sol_mod = mix(0.28, 1.0, clamp(bake_sol_intensidad, 0.0, 1.0));
		float refl_wgt = clamp((reflejo_frontal_min + (1.0 - reflejo_frontal_min) * fresnel) * intensidad_reflejo * limpieza, 0.0, 1.0);

		final_albedo = mix(final_albedo, glass_env, clamp(refl_wgt * 0.30, 0.0, 0.45));
		emis_refl += glass_env * (refl_wgt * 0.46 * sol_mod);

		// Destello solar rápido (multiplicaciones sucesivas en lugar de pow alto)
		vec3 sun_w = normalize(bake_sun_world);
		float s1 = max(dot(refl_w, sun_w), 0.0);
		float s2 = s1 * s1;
		float s4 = s2 * s2;
		float s16 = s4 * s4;
		float s64 = s16 * s16;
		float sun_glint = s64 * s16 * brillo_sol * clamp(bake_sol_intensidad, 0.0, 1.0) * limpieza;
		emis_refl += vec3(1.0, 0.97, 0.90) * sun_glint;

		refl_opacity_boost = clamp(refl_wgt * 0.20 + sun_glint * 0.22, 0.0, 0.32);
	}

	float base_alpha = 1.0 - transparency;
	float edge_opacity = mix(base_alpha, min(base_alpha + 0.40, 0.76), fresnel);
	float final_alpha = clamp(max(edge_opacity, base_alpha + refl_opacity_boost) + dirt * 0.35, 0.10, 0.80);

	ALBEDO = final_albedo;
	ALPHA = final_alpha;
	ROUGHNESS = clamp(roughness + dirt * 0.35, 0.02, 1.0);
	METALLIC = metallic;
	SPECULAR = specular_strength;
	EMISSION = emis_refl;
}
