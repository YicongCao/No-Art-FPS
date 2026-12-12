shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front, depth_draw_never, depth_test_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform vec2 drift;
uniform bool compact;

varying vec3 local_eye;
varying vec3 local_surface;
varying vec4 scattering;
varying vec2 offset;

void vertex() {
	local_eye = inverse(MODELVIEW_MATRIX)[3].xyz;
	local_surface = VERTEX;
	scattering = INSTANCE_CUSTOM;
	offset = MODEL_MATRIX[3].xz * .071;
}

void fragment() {
	float depth = textureLod(scene_depth,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		depth = depth * 2. - 1.;
	#endif
	vec4 surface = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1.,depth,1.);
	float scene_distance = length(surface.xyz) / max(surface.w,.0001);
	vec3 ray = (local_surface - local_eye) / length(VERTEX);
	float scale_squared = 1. / dot(ray,ray);
	float closest = -dot(local_eye,ray) * scale_squared;
	vec3 center = local_eye + ray * closest;
	float chord = sqrt(max(0.,1. - dot(center,center)) * scale_squared);
	float start = max(2.5,closest - chord);
	float end = min(scene_distance,closest + chord);
	if (end <= start) discard;

	int steps = compact ? 3 : 5;
	float stride = (end - start) / float(steps);
	float thickness = 0.;
	for (int index = 0; index < steps; index++) {
		float distance_along = start + (float(index) + .5) * stride;
		vec3 point = local_eye + ray * distance_along;
		vec2 flow = vec2(point.x + point.z * .64,point.y - point.z * .36);
		float cloud = textureLod(detail_noise,offset + flow * vec2(.16,.11) - drift,1.).r;
		if (!compact) {
			vec2 curl = point.zy * vec2(.26,.18) - point.xx * .09;
			cloud = mix(cloud,textureLod(detail_noise,curl + drift.yx * .67,1.).r,.32);
		}
		float density = (.14 + 1.48 * smoothstep(.29,.78,cloud)) * (1. - dot(point,point));
		thickness += density * smoothstep(2.5,6.,distance_along);
	}
	ALBEDO = scattering.rgb * (1. + .24 * center.y);
	ALPHA = 1. - exp(-scattering.a * stride * thickness);
}
