// ═══════════════════════════════════════════════════════════════════════════════
// luz_proyector_suelo.gdshader
// Proyección de lightmask (cookie / gobo) de faros automotrices sobre el asfalto.
// Reemplaza SpotLight3D.light_projector (no disponible en GL Compatibility) con
// un plano alineado dinámicamente al suelo usando blending aditivo ultra ligero.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D textura_lightmask : source_color, filter_linear_mipmap, repeat_disable;
uniform bool usar_textura_lightmask = true;

uniform vec4 color_baja : source_color = vec4(0.95, 0.96, 1.0, 1.0);
uniform vec4 color_nucleo : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform float intensidad : hint_range(0.0, 5.0) = 1.05;
uniform float contraste : hint_range(0.5, 2.5) = 1.02;
uniform float radio_suavizado : hint_range(0.0, 0.04) = 0.016;
uniform float ganancia_borde_cercano : hint_range(0.0, 2.0) = 0.35;
uniform float dispersion_distancia : hint_range(0.5, 3.0) = 1.35;

// Atenuación suave si el camión está en el aire o hay un obstáculo enfrente
instance uniform float inst_intensidad = 1.0;
instance uniform float inst_altura_factor = 1.0;
instance uniform float inst_corte_t = 1.0; // 1.0 = sin obstáculo, 0..1 = distancia normalizada de corte

void fragment() {
	// UV.y = 1.0 en la base del camión (origen del haz), UV.y = 0.0 lejos hacia adelante
	vec2 mask_uv = vec2(UV.x, UV.y);

	float mask_val = 0.0;
	if (usar_textura_lightmask) {
		// Muestreo suavizado (blur ligero de 5 taps) para eliminar bordes duros y bandas
		float r = radio_suavizado;
		float s0 = texture(textura_lightmask, mask_uv).r * 0.40;
		float s1 = texture(textura_lightmask, mask_uv + vec2(r, 0.0)).r * 0.15;
		float s2 = texture(textura_lightmask, mask_uv + vec2(-r, 0.0)).r * 0.15;
		float s3 = texture(textura_lightmask, mask_uv + vec2(0.0, r * 1.35)).r * 0.15;
		float s4 = texture(textura_lightmask, mask_uv + vec2(0.0, -r * 1.35)).r * 0.15;
		float crudo = clamp(s0 + s1 + s2 + s3 + s4, 0.0, 1.0);
		mask_val = pow(crudo, contraste);
		// Compresión suave de altas luces para evitar núcleo blanco plano
		mask_val = mask_val / (1.0 + mask_val * 0.28);
	} else {
		float t = clamp(1.0 - UV.y, 0.0, 1.0);
		float x = abs(UV.x - 0.5) * 2.0;
		float ancho = mix(0.24, 0.95, pow(t, 0.72));
		float horiz = 1.0 - smoothstep(ancho * 0.35, ancho, x);
		float front = smoothstep(0.0, 0.12, t) * pow(1.0 - t, dispersion_distancia);
		mask_val = horiz * front;
	}

	// Recorte suave por obstáculo frontal (evita que la luz traspase muros)
	float t_dist = 1.0 - UV.y;
	float corte_obst = 1.0 - smoothstep(max(inst_corte_t - 0.14, 0.0), inst_corte_t + 0.04, t_dist);

	// Fade perimetral amplio y progresivo: disuelve punta lejana y costados en el asfalto
	float edge_x = smoothstep(0.0, 0.20, UV.x) * smoothstep(1.0, 0.80, UV.x);
	float fade_lejano = pow(smoothstep(0.03, 0.60, UV.y), 1.35);
	float fade_cercano = smoothstep(1.0, 0.86, UV.y);
	float edge_fade = edge_x * fade_lejano * fade_cercano * corte_obst;

	// Leve incremento de calidez e intensidad en el núcleo próximo al parachoques
	float cercania = pow(clamp(UV.y, 0.0, 1.0), 1.6);
	float boost = 1.0 + cercania * ganancia_borde_cercano * 0.28;

	vec3 col = mix(color_baja.rgb, color_nucleo.rgb, clamp(mask_val * 0.75 + cercania * 0.25, 0.0, 1.0));
	float fuerza = mask_val * edge_fade * boost * intensidad * inst_intensidad * inst_altura_factor * 1.32;

	ALBEDO = col * fuerza;
	ALPHA = 1.0;
}
