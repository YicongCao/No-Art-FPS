shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

#include "res://assets/shaders/cinema_star.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.55, 0.82, 1.0);
uniform float intensity = 1.0;

void vertex() {
	float scale = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(
		vec4(scale, 0.0, 0.0, 0.0),
		vec4(0.0, scale, 0.0, 0.0),
		vec4(0.0, 0.0, scale, 0.0),
		MODELVIEW_MATRIX[3]
	);
}

void fragment() {
	vec2 axis = UV * 2.0 - 1.0;
	vec2 offset = axis * vec2(5.0, 1.0);
	float radius_sq = dot(offset, offset);
	float core = exp2(-88.0 * radius_sq);
	float bloom = exp2(-7.5 * radius_sq);

	float across = axis.x * axis.x;
	float height_sq = axis.y * axis.y;
	float width = max(0.034, 0.55 * fwidth(axis.y));
	float streak = exp2(-2.0 * across - height_sq / (width * width)) * (0.034 / width);
	float veil = exp2(-6.0 * across - 46.0 * height_sq);

	vec2 ghost = offset - vec2(1.72, 0.0);
	vec2 echo = offset + vec2(2.65, 0.0);
	float glints = 0.075 * exp2(-28.0 * dot(ghost, ghost))
		+ 0.045 * exp2(-12.0 * dot(echo, echo));
	float fade = 1.0 - smoothstep(0.72, 1.0, max(abs(axis.x), abs(axis.y)));
	float light = 0.41 * core + 0.22 * bloom + 0.20 * streak + 0.11 * veil + glints;
	light += .48 * eight_rays(offset);
	ALBEDO = mix(tint, vec3(1.0), 0.38 * core);
	ALPHA = clamp(intensity * light * fade, 0.0, 1.0);
}
