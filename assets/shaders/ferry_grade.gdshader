shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

void fragment() {
	vec3 color = textureLod(scene,SCREEN_UV,0.).rgb;
	vec3 haze = textureLod(scene,SCREEN_UV,3.).rgb;
	vec3 glare = textureLod(scene,SCREEN_UV,5.).rgb;
	vec3 bloom = max(haze-.58,vec3(0.))*.21 + max(glare-.48,vec3(0.))*.13;
	float value = dot(color,vec3(.213,.715,.072));
	vec3 shadows = vec3(-.019,.012,.021)*(1.-smoothstep(.0,.45,value));
	vec2 corner = SCREEN_UV - .5;
	float grain = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
	ALBEDO = max(vec3(0.), (color + bloom + shadows) * (1.-.68*dot(corner,corner)) + grain*.013);
}
