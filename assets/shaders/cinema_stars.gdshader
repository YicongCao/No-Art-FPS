shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

#include "res://assets/shaders/cinema_star.gdshaderinc"

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 source;

void vertex() {
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	float depth = max(.01,-center.z);
	vec4 clip = PROJECTION_MATRIX * vec4(center,1.);
	source = vec3(clip.xy/depth*.5+.5,depth);
	float span = clamp(1.65/depth,.045,.16);
	clip.xy += VERTEX.xy * span * depth * vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
	POSITION = clip;
}

void fragment() {
	float raw = textureLod(scene_depth,source.xy,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		raw = raw*2.-1.;
	#endif
	float depth = 1./max(.0001,INV_PROJECTION_MATRIX[2].w*raw+INV_PROJECTION_MATRIX[3].w);
	float exposure = smoothstep(-.36,-.24,depth-source.z) * (1.-smoothstep(19.,39.,source.z));
	vec2 offset = UV*2.-1.;
	float glow = exp2(-13.*dot(offset,offset));
	ALBEDO = mix(COLOR.rgb,vec3(1.),glow*.45);
	ALPHA = exposure * (.83*eight_rays(offset)+.16*glow);
}
