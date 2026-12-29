// ═══════════════════════════════════════════════════════════════════════════════
// sombra_entorno_universal.gdshader
// Sombra direccional falsa ultra-ligera para árboles, postes y mobiliario.
// Un solo material compartido (0 shadow maps dinámicos):
// - Núcleo de contacto en la base + sombra proyectada elongada según el sol real.
// - Bordes orgánicos sutiles sin lecturas de textura.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;

uniform float opacidad_maxima : hint_range(0.0, 1.0) = 0.58;
uniform float dureza : hint_range(0.05, 0.9) = 0.20;
uniform vec4 color_sombra : source_color = vec4(0.024, 0.036, 0.058, 1.0);
uniform vec2 sun_dir_xz = vec2(0.35, -0.94);
uniform float sun_elev : hint_range(0.05, 1.0) = 0.70;
uniform float sol_intensidad : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;

	// Dirección de proyección opuesta al sol
	float len_xz = length(sun_dir_xz);
	vec2 dir_s = (len_xz > 0.001) ? (-sun_dir_xz / len_xz) : vec2(0.0, 1.0);
	float elong = clamp(len_xz / (sun_elev + 0.35), 0.0, 1.35);

	// 1. Núcleo de contacto en la base del tronco/poste
	float r_base = length(p);
	float s_base = (1.0 - smoothstep(dureza, 0.72, r_base)) * 0.75;

	// 2. Sombra proyectada elongada con ligera variación orgánica de copa
	vec2 p_rel = p - dir_s * (elong * 0.28);
	float along = dot(p_rel, dir_s);
	vec2 perp = p_rel - dir_s * along;
	vec2 p_proj = perp + dir_s * (along / (1.0 + elong * 0.45));
	float ang = atan(p_proj.y, p_proj.x);
	float organico = 1.0 + 0.06 * sin(ang * 5.0) + 0.04 * cos(ang * 3.0);
	float r_proj = length(p_proj) * organico;
	float s_proj = (1.0 - smoothstep(dureza * 0.8, 0.92, r_proj)) * sol_intensidad;

	// Desvanecimiento en bordes del quad
	vec2 edge = smoothstep(vec2(0.0), vec2(0.10), UV) * smoothstep(vec2(1.0), vec2(0.90), UV);
	float combined = max(s_base, s_proj * 0.88);
	float alpha = combined * opacidad_maxima * edge.x * edge.y;

	ALBEDO = color_sombra.rgb;
	ALPHA = clamp(alpha, 0.0, opacidad_maxima);
}
