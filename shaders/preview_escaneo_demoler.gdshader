shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec3 color_base : source_color = vec3(0.82, 0.22, 0.20);
uniform vec3 color_escaneo : source_color = vec3(1.0, 0.35, 0.28);
uniform float velocidad : hint_range(0.1, 3.0) = 0.65;

void fragment() {
	// UV.x = ancho de la calzada (0..1), UV.y = progreso A -> B (0..1)
	float scan = fract(TIME * velocidad);
	float d_scan = UV.y - scan;
	// Envolver para transición continua
	if (d_scan > 0.5) d_scan -= 1.0;
	if (d_scan < -0.5) d_scan += 1.0;

	float banda = exp(-pow(d_scan / 0.055, 2.0));
	float estela = smoothstep(-0.22, 0.0, d_scan) * (1.0 - step(0.02, d_scan));
	float borde_lat = 1.0 - smoothstep(0.03, 0.08, min(UV.x, 1.0 - UV.x));

	vec3 col = mix(color_base, color_escaneo, clamp(banda * 0.95 + estela * 0.45 + borde_lat * 0.55, 0.0, 1.0));
	float alpha = clamp(0.24 + banda * 0.62 + estela * 0.22 + borde_lat * 0.35, 0.0, 0.92);

	ALBEDO = col;
	ALPHA = alpha;
}
