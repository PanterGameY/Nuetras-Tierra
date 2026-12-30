// ═══════════════════════════════════════════════════════════════════════════════
// luz_cono_faro.gdshader
// Shader volumétrico realista para conos de faros automotrices.
// Compatible con GL Compatibility (móvil y escritorio), costo GPU mínimo.
// - Sin depth texture ni volumetric fog (usa Fresnel + fade longitudinal + mask).
// - Se integra con el lightmask de rayos generado con Nano Banana.
// - Se atenúa suavemente cerca de la cámara y en bordes geométricos.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color_luz : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec4 color_nucleo : source_color = vec4(1.0, 0.99, 0.96, 1.0);
uniform float intensidad : hint_range(0.0, 8.0) = 1.35;
uniform float opacidad_base : hint_range(0.0, 1.0) = 0.22;

// Lightmask de rayos volumétricos (Nano Banana)
uniform sampler2D textura_rayos : source_color, filter_linear_mipmap, repeat_disable;
uniform bool usar_textura_rayos = false;
uniform float fuerza_rayos : hint_range(0.0, 1.5) = 0.65;

// Control geométrico del haz (t normalizado: 0.0 = origen en el faro, 1.0 = punta lejana)
uniform float suavidad_borde_fresnel : hint_range(0.5, 6.0) = 2.15;
uniform float inicio_fade : hint_range(0.0, 0.25) = 0.06;
uniform float exponente_distancia : hint_range(0.8, 4.0) = 1.75;
uniform float corte_superior : hint_range(0.0, 1.0) = 0.42;

// Micro-animación atmosférica sutil (polvo/bruma en el haz)
uniform float velocidad_polvo : hint_range(0.0, 1.0) = 0.06;
uniform float fuerza_polvo : hint_range(0.0, 0.5) = 0.14;

// Atenuación por distancia a cámara para evitar flashazos/cortes duros
uniform float dist_fade_camara_inicio : hint_range(0.1, 4.0) = 0.45;
uniform float dist_fade_camara_fin : hint_range(0.5, 8.0) = 2.2;

// Parámetro por instancia para evitar duplicar materiales entre faros/vehículos
instance uniform float inst_intensidad = 1.0;
instance uniform float inst_corte_t = 1.0; // 1.0 = sin obstáculo, 0..1 = corte suave en muro

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido_suave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// En CylinderMesh de Godot 4 (sin tapas), la cara lateral mapea UV.y en [0.0, 0.5]:
	// UV.y = 0.0 en la parte delgada (lente del faro) y UV.y = 0.5 en la boca ancha (alcance).
	float t = clamp(UV.y * 2.0, 0.0, 1.0);

	// 1. Fade longitudinal: nace suave en el lente y decae orgánicamente hacia la punta (o muro)
	float fade_inicio = smoothstep(0.0, max(inicio_fade, 0.005), t);
	float fade_fin = pow(clamp(1.0 - t, 0.0, 1.0), exponente_distancia);
	float corte_obst = 1.0 - smoothstep(max(inst_corte_t - 0.16, 0.0), inst_corte_t + 0.03, t);
	float fade_long = fade_inicio * fade_fin * corte_obst;

	// 2. Fresnel en los bordes del cono (funciona tanto por fuera como por dentro)
	float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = pow(clamp(ndotv, 0.0, 1.0), suavidad_borde_fresnel);

	// 3. Lightmask / textura de rayos volumétricos (Nano Banana)
	float mascara_rayos = 1.0;
	if (usar_textura_rayos) {
		// Mapear el haz central en forma de abanico desde (0.5, 0.96) hacia arriba (0.20..0.80, 0.16)
		// para aprovechar solo la zona de estrías ópticas sin costuras UV.
		float u_wave = abs(fract(UV.x * 2.0) * 2.0 - 1.0) - 0.5;
		float ancho_abanico = mix(0.03, 0.52, t);
		vec2 ray_uv = vec2(0.5 + u_wave * ancho_abanico, mix(0.95, 0.22, t));
		float r_tex = texture(textura_rayos, clamp(ray_uv, vec2(0.02), vec2(0.98))).r;
		mascara_rayos = mix(1.0, mix(0.62, 1.32, r_tex), fuerza_rayos);
	}

	// 4. Micro-bruma / polvo vivo dentro del haz (muy barato en ALU)
	float n_polvo = ruido_suave(vec2(UV.x * 9.0, t * 5.0 - TIME * velocidad_polvo));
	float modulacion_polvo = mix(1.0, 0.80 + 0.40 * n_polvo, fuerza_polvo * smoothstep(0.05, 0.45, t));

	// 5. Corte suave por cercanía de cámara (evita saturar la pantalla al mirar el faro)
	float dist_cam = length(VERTEX);
	float fade_cam = smoothstep(dist_fade_camara_inicio, dist_fade_camara_fin, dist_cam);

	// 6. Núcleo más caliente cerca del lente, tinte principal en el resto del haz
	float nucleo_t = pow(clamp(1.0 - t, 0.0, 1.0), 3.0) * fresnel;
	vec3 col = mix(color_luz.rgb, color_nucleo.rgb, nucleo_t * 0.72);

	// Suavizado ligero del borde superior para que no corte el cielo de forma artificial
	float corte = mix(1.0, 0.88 + 0.12 * smoothstep(0.0, 1.0, corte_superior), 1.0);

	float energia = fade_long * fresnel * mascara_rayos * modulacion_polvo * fade_cam * corte;
	float factor_final = clamp(energia * opacidad_base * intensidad * inst_intensidad, 0.0, 1.85);

	ALBEDO = col * factor_final;
	ALPHA = 1.0;
}
