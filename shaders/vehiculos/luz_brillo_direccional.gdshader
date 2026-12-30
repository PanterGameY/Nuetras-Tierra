// ═══════════════════════════════════════════════════════════════════════════════
// luz_brillo_direccional.gdshader
// Shader de brillo óptico aditivo frente a direccionales (y luces de señalización).
// Reemplaza SpotLight3D/OmniLight3D en direccionales por un solo quad con el
// lightmask generado con Nano Banana (costo GPU casi nulo en GL Compatibility).
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D textura_mask : source_color, filter_linear_mipmap, repeat_disable;
uniform bool usar_textura_mask = true;

uniform vec4 color_luz : source_color = vec4(1.0, 0.52, 0.04, 1.0);
uniform vec4 color_nucleo : source_color = vec4(1.0, 0.88, 0.45, 1.0);
uniform float intensidad : hint_range(0.0, 6.0) = 1.65;
uniform float contraste : hint_range(0.5, 2.5) = 1.15;
uniform bool modo_billboard = true;
uniform bool direccional_frente = false;

instance uniform float inst_intensidad = 1.0;

void vertex() {
	if (modo_billboard) {
		vec3 scale_xyz = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz)
		);
		vec3 cam_right = normalize(INV_VIEW_MATRIX[0].xyz);
		vec3 cam_up = normalize(INV_VIEW_MATRIX[1].xyz);
		vec3 cam_fwd = normalize(INV_VIEW_MATRIX[2].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(cam_right * scale_xyz.x, 0.0),
			vec4(cam_up * scale_xyz.y, 0.0),
			vec4(cam_fwd * scale_xyz.z, 0.0),
			MODEL_MATRIX[3]
		);
	}
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);

	float mask = 0.0;
	if (usar_textura_mask) {
		mask = pow(clamp(texture(textura_mask, UV).r, 0.0, 1.0), contraste);
	} else {
		float core = exp(-(r * r) / 0.018);
		float halo = exp(-(r * r) / 0.095) * 0.55;
		mask = core + halo;
	}

	float edge = smoothstep(0.5, 0.24, r);

	float dir_fade = 1.0;
	if (direccional_frente) {
		vec3 fwd_world = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
		vec3 cam_dir = normalize(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD);
		dir_fade = smoothstep(-0.20, 0.45, dot(fwd_world, cam_dir));
	}

	// Núcleo más cálido/amarillo brillante, halo exterior ámbar intenso
	vec3 col = mix(color_luz.rgb, color_nucleo.rgb, clamp(mask * 0.72, 0.0, 1.0));
	float fuerza = mask * edge * dir_fade * intensidad * inst_intensidad;

	ALBEDO = col * fuerza;
	ALPHA = 1.0;
}
