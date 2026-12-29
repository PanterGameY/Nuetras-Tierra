shader_type canvas_item;

// Post-proceso combinado ultra-optimizado para mobile / gl_compatibility (1 sola pasada):
// 1) Suavizado de bordes direccional estilo FXAA (funde dientes de sierra a lo largo de la arista).
// 2) Glow / Bloom atmosférico "falso" (screen blend suave en luces altas, faros, horizonte y cromo).
// No modifica MSAA ni el FBO/Z-buffer, por lo que evita corrupciones de profundidad en emuladores.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

// Anti-aliasing direccional
uniform bool aa_activo = true;
uniform float suavizado : hint_range(0.0, 1.0) = 0.85;
uniform float umbral_borde : hint_range(0.01, 0.20) = 0.045;
uniform float nitidez : hint_range(0.0, 0.5) = 0.10;

// Glow atmosférico falso (0 pases extra de render)
uniform bool glow_activo = false;
uniform float glow_intensidad : hint_range(0.0, 1.0) = 0.34;
uniform float glow_umbral : hint_range(0.4, 1.0) = 0.68;
uniform float glow_radio_px : hint_range(1.0, 10.0) = 4.5;
uniform vec3 glow_tinte : source_color = vec3(1.0, 0.96, 0.88);

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 extraer_brillo(vec3 c, float umbral) {
	float l = luma(c);
	float k = smoothstep(umbral, 1.0, l);
	return c * k;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c_m = texture(screen_texture, SCREEN_UV).rgb;
	vec3 col = c_m;

	if (aa_activo) {
		// Muestreo de las 4 esquinas a 1.0 px para detectar la dirección real de la arista
		vec3 c_nw = texture(screen_texture, SCREEN_UV + vec2(-px.x, -px.y)).rgb;
		vec3 c_ne = texture(screen_texture, SCREEN_UV + vec2( px.x, -px.y)).rgb;
		vec3 c_sw = texture(screen_texture, SCREEN_UV + vec2(-px.x,  px.y)).rgb;
		vec3 c_se = texture(screen_texture, SCREEN_UV + vec2( px.x,  px.y)).rgb;

		float l_m  = luma(c_m);
		float l_nw = luma(c_nw);
		float l_ne = luma(c_ne);
		float l_sw = luma(c_sw);
		float l_se = luma(c_se);

		float l_min = min(l_m, min(min(l_nw, l_ne), min(l_sw, l_se)));
		float l_max = max(l_m, max(max(l_nw, l_ne), max(l_sw, l_se)));
		float rango = l_max - l_min;

		if (rango < max(umbral_borde, l_max * 0.08)) {
			// Zona plana: solo aplicar nitidez sutil si render_scale < 100%
			if (nitidez > 0.005) {
				vec3 avg_flat = (c_nw + c_ne + c_sw + c_se) * 0.25;
				col = clamp(c_m + (c_m - avg_flat) * nitidez, 0.0, 1.0);
			}
		} else {
			// Dirección tangente a la arista (estilo FXAA real: suaviza a lo largo del borde)
			vec2 dir;
			dir.x = -((l_nw + l_ne) - (l_sw + l_se));
			dir.y =  ((l_nw + l_sw) - (l_ne + l_se));

			float dir_reduce = max((l_nw + l_ne + l_sw + l_se) * (0.25 * 0.125), 1.0 / 128.0);
			float rcp_dir_min = 1.0 / (min(abs(dir.x), abs(dir.y)) + dir_reduce);
			dir = clamp(dir * rcp_dir_min, vec2(-4.0), vec2(4.0)) * px;

			// 2 muestras cercanas sobre la dirección del borde + 2 lejanas suaves
			vec3 rgb_a = 0.5 * (
				texture(screen_texture, SCREEN_UV + dir * (1.0 / 3.0 - 0.5)).rgb +
				texture(screen_texture, SCREEN_UV + dir * (2.0 / 3.0 - 0.5)).rgb
			);
			vec3 rgb_b = rgb_a * 0.5 + 0.25 * (
				texture(screen_texture, SCREEN_UV + dir * -0.5).rgb +
				texture(screen_texture, SCREEN_UV + dir *  0.5).rgb
			);

			float l_b = luma(rgb_b);
			vec3 aa_col = (l_b < l_min || l_b > l_max) ? rgb_a : rgb_b;

			// Mezcla clara y controlada proporcional a la fuerza del borde
			float peso = smoothstep(umbral_borde, umbral_borde * 2.5, rango) * suavizado;
			col = mix(c_m, aa_col, peso);
		}
	}

	if (glow_activo && glow_intensidad > 0.005) {
		// Halo atmosférico suave con 4 lecturas amplias + muestra central (sin pases extra)
		vec2 r1 = px * glow_radio_px;
		vec2 r2 = px * (glow_radio_px * 1.9);

		vec3 b = extraer_brillo(col, glow_umbral) * 0.20;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2(-r1.x, -r1.y)).rgb, glow_umbral) * 0.12;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2( r1.x, -r1.y)).rgb, glow_umbral) * 0.12;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2(-r1.x,  r1.y)).rgb, glow_umbral) * 0.12;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2( r1.x,  r1.y)).rgb, glow_umbral) * 0.12;

		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2( r2.x,  0.0)).rgb, glow_umbral) * 0.08;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2(-r2.x,  0.0)).rgb, glow_umbral) * 0.08;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2( 0.0,  r2.y)).rgb, glow_umbral) * 0.08;
		b += extraer_brillo(texture(screen_texture, SCREEN_UV + vec2( 0.0, -r2.y)).rgb, glow_umbral) * 0.08;

		// Screen blend suave: resalta luces/horizonte sin quemar ni lavar la imagen
		vec3 bloom = clamp(b * glow_tinte * glow_intensidad * 1.85, 0.0, 0.65);
		col = 1.0 - (1.0 - col) * (1.0 - bloom);
	}

	COLOR = vec4(col, 1.0);
}
