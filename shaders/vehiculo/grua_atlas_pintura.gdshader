shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D metallic_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 paint_color : source_color = vec4(0.88, 0.68, 0.28, 1.0);
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.35;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.18;
uniform float paint_specular : hint_range(0.0, 1.0) = 0.55;
uniform float use_custom_paint : hint_range(0.0, 1.0) = 0.0;
uniform float normal_scale : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 tex_col = texture(albedo_tex, UV);
	float tex_met = texture(metallic_tex, UV).r;
	float tex_rgh = texture(roughness_tex, UV).g;
	vec3 tex_emi = texture(emission_tex, UV).rgb;

	// Máscara exacta de la pintura roja/vinotinto de la carrocería trasera en grua_atlas_albedo.png.
	// Deja 100% intactos: plataforma negra, franjas de peligro amarillas/negras, luces, cables y cromo.
	float mask_r = smoothstep(0.11, 0.18, tex_col.r);
	float mask_rg = smoothstep(tex_col.g * 1.45, tex_col.g * 1.85, tex_col.r);
	float mask_rb = smoothstep(tex_col.b * 1.45, tex_col.b * 1.85, tex_col.r);
	float mask_gmax = 1.0 - smoothstep(0.20, 0.32, tex_col.g);
	float mask_bmax = 1.0 - smoothstep(0.20, 0.32, tex_col.b);
	float paint_mask = mask_r * mask_rg * mask_rb * mask_gmax * mask_bmax * use_custom_paint;

	// Preservar el sombreado/AO original de la textura atlas sobre el color elegido
	float shade = clamp(tex_col.r / 0.34, 0.32, 1.45);
	vec3 repainted = clamp(paint_color.rgb * shade, vec3(0.0), vec3(1.0));

	ALBEDO = mix(tex_col.rgb, repainted, paint_mask);
	METALLIC = mix(tex_met, paint_metallic, paint_mask);
	ROUGHNESS = mix(tex_rgh, paint_roughness, paint_mask);
	SPECULAR = mix(0.5, paint_specular, paint_mask);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
	EMISSION = tex_emi;
}
