// ═══════════════════════════════════════════════════════════════════════════════
// luz_halo_faro.gdshader
// Glare / corona óptica direccional en la tulipa del faro.
// Reemplaza OmniLight3D de "ResplandorFaro" con un solo quad aditivo barato.
// - Se intensifica al mirar el faro de frente y desaparece suavemente desde atrás.
// ═══════════════════════════════════════════════════════════════════════════════
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color_luz : source_color = vec4(0.98, 0.98, 1.0, 1.0);
uniform float intensidad : hint_range(0.0, 6.0) = 1.9;
uniform float tamano_nucleo : hint_range(0.05, 0.5) = 0.14;
uniform float tamano_halo : hint_range(0.15, 0.8) = 0.40;
uniform bool direccional_frente = true;

instance uniform float inst_intensidad = 1.0;

void vertex() {
	// Billboard esférico manteniendo la escala del nodo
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

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);

	float nucleo = exp(-(r * r) / max(tamano_nucleo * tamano_nucleo, 0.001));
	float halo = exp(-(r * r) / max(tamano_halo * tamano_halo, 0.001)) * 0.45;

	// Sutil destello horizontal tipo lente automotriz (anamórfico ligero)
	float flare_h = exp(-(p.y * p.y) / 0.0028) * exp(-(p.x * p.x) / 0.16) * 0.30;

	float dir_fade = 1.0;
	if (direccional_frente) {
		vec3 fwd_world = normalize((MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		vec3 cam_dir = normalize(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD);
		dir_fade = smoothstep(-0.15, 0.55, dot(fwd_world, cam_dir));
	}

	float mask = (nucleo + halo + flare_h) * dir_fade;
	float edge = smoothstep(0.5, 0.22, r);

	ALBEDO = color_luz.rgb * mask * edge * intensidad * inst_intensidad;
	ALPHA = 1.0;
}
