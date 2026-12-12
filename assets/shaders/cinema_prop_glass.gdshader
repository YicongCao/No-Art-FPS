shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
varying vec2 panel;
varying float vending;

void vertex() {
	panel = VERTEX.xy;
	vending = step(.54,abs(VERTEX.y));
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
	if (vending > .5) {
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float fresnel = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
		vec2 gap = vec2(.40,.55)-abs(panel);
		float seal = 1.-smoothstep(.002,.015,min(gap.x,gap.y));
		vec2 ceiling = ray.xy/max(abs(ray.z),.25)+panel*.24;
		float band = abs(ceiling.y-.24*ceiling.x-.49+(film-.5)*.012);
		float light = 1.-smoothstep(.012,.049,band);
		float halo = exp2(-8.*band);
		float mullion = 1.-smoothstep(.012,.070,abs(ceiling.x+.38));
		vec3 station = mix(vec3(.08,.16,.20),vec3(.29,.41,.48),smoothstep(-.25,.55,ray.y));
		station += vec3(.72,.84,.87)*(light*.65+halo*.32)+vec3(.37,.24,.14)*mullion;
		ALBEDO = vec3(.04,.13,.16)+dust*.08;
		EMISSION = station*(.64+.36*fresnel)+vec3(.11,.28,.31)*seal;
		METALLIC = .08;
		ROUGHNESS = .10+.15*dust;
		ALPHA = clamp(.12+.07*dust+.15*light+.10*halo+.36*fresnel+.24*seal,.12,.62);
	}
}
