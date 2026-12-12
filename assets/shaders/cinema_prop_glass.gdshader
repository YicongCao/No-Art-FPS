shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
varying vec2 panel;

void vertex() {
	panel = VERTEX.xy;
}

void fragment() {
	float streak = texture(detail_noise,panel*vec2(3.3,.18)).r;
	float film = texture(mineral,panel*.85).r;
	float dust = smoothstep(.57,.79,film*.67+streak*.33);
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float strip = 1.-smoothstep(.012,.087,abs(VIEW.x*.35+panel.x+.38*panel.y-.15));
	ALBEDO = mix(vec3(.12,.2,.22),vec3(.48,.57,.61),dust);
	ROUGHNESS = .11+dust*.24;
	METALLIC = .46;
	EMISSION = vec3(.19,.28,.34)*(.28+strip*.67+rim);
	ALPHA = .19+dust*.29+strip*.18+rim*.34;
}
