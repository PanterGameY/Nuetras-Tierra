// ═══════════════════════════════════════════════════════════════════════════════
// sombra_llanta_universal.gdshader
// Oclusión de contacto de neumático hiperrealista:
// - Huella ovalada-rectangular pegada a la banda de rodadura (ancla la llanta)
// - Sutil proyección direccional según la posición real del sol
// - Atenuación por altura cuando la rueda se despega del suelo
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.92;
uniform vec4 color_sombra : source_color = vec4(0.012, 0.016, 0.024, 1.0);

instance uniform vec3 inst_bake_sun_local = vec3(0.0, 0.72, -0.70);
instance uniform float inst_sol_intensidad = 1.0;
instance uniform float inst_factor_altura = 1.0;

float sd_capsule_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;

	// 1. Huella de contacto apretada justo debajo de la banda de rodadura
	float d_contact = sd_capsule_box(p, vec2(0.36, 0.56), 0.28);
	float s_contact = 1.0 - smoothstep(-0.08, 0.34, d_contact);

	// 2. Halo AO suave alrededor del neumático
	float r_soft = length(p * vec2(1.15, 0.92));
	float s_halo = (1.0 - smoothstep(0.18, 0.98, r_soft)) * 0.55;

	// 3. Pequeña proyección direccional del neumático según el sol
	vec2 sun_xz = inst_bake_sun_local.xz;
	float len_xz = length(sun_xz);
	vec2 dir_s = (len_xz > 0.001) ? (-sun_xz / len_xz) : vec2(0.0, 1.0);
	float shift_len = clamp(len_xz / (clamp(inst_bake_sun_local.y, 0.12, 1.0) + 0.35), 0.0, 1.2) * 0.24;
	float d_proj = sd_capsule_box(p - dir_s * shift_len, vec2(0.38, 0.54), 0.30);
	float s_proj = (1.0 - smoothstep(0.0, 0.42, d_proj)) * 0.48 * inst_sol_intensidad;

	float combined = max(max(s_contact, s_halo), s_proj);
	float alpha = combined * opacidad_maxima * clamp(inst_factor_altura, 0.0, 1.0);

	ALBEDO = color_sombra.rgb;
	ALPHA = clamp(alpha, 0.0, opacidad_maxima);
}
