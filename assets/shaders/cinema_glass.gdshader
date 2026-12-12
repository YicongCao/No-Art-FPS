shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = abs(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec2 surface = face.y>max(face.x,face.z) ? world.xz : vec2(world.x+world.z,world.y);
	float run = texture(detail_noise,surface*vec2(2.7,.14)).r;
	float grain = texture(mineral,surface*.63).r;
	float film = smoothstep(.5,.75,run*.31+grain*.69);
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO = mix(vec3(.065,.23,.21),vec3(.36,.56,.51),film);
	METALLIC = .45;
	ROUGHNESS = .12+.29*film;
	ALPHA = .13+.14*film+.41*rim;
}
