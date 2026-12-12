shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform bool streak = false;
uniform bool bolt = false;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec2 noise_offset;

void vertex() {
	noise_offset = MODEL_MATRIX[3].xz * .37;
	if (!bolt) {
		vec2 axis = vec2(1., 0.);
		if (streak) {
			vec2 projected = (mat3(VIEW_MATRIX) * INSTANCE_CUSTOM.xyz).xy;
			axis = projected / max(length(projected), .001);
		}
		vec2 width = axis * length(MODEL_MATRIX[0].xyz);
		vec2 height = vec2(-axis.y, axis.x) * length(MODEL_MATRIX[1].xyz);
		MODELVIEW_MATRIX = mat4(vec4(width, 0., 0.), vec4(height, 0., 0.),
			vec4(0., 0., 1., 0.), MODELVIEW_MATRIX[3]);
	}
}

void fragment() {
	vec2 offset = UV * 2. - 1.;
	if (streak || bolt) {
		float edge = max(.14, .55 * fwidth(offset.y));
		float core = exp2(-offset.y * offset.y / (edge * edge));
		float halo = exp2(-5. * offset.y * offset.y);
		float tail = smoothstep(0., .88, UV.x) * (1. - smoothstep(.82, 1., UV.x));
		vec3 ember = bolt ? vec3(1., .32, .055) : COLOR.rgb;
		ALBEDO = mix(ember, vec3(1., .96, .8), core * tail);
		ALPHA = tail * (.82 * core + .38 * halo);
	} else {
		float grain = texture(noise_tex, UV * .68 + noise_offset).r;
		float radius = dot(offset, offset);
		float plume = max(0., 1. - radius * (1.7 - grain));
		ALBEDO = mix(COLOR.rgb, vec3(1., .81, .46), .3 * plume);
		ALPHA = plume * plume * (.18 + .64 * grain);
	}
}
