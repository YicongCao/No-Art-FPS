shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool compact_ao = false;
uniform float aim_focus : hint_range(0.,1.) = 0.;
uniform float frenzy_phase : hint_range(0.,1.) = 0.;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

float depth_at(vec2 uv, mat4 projection) {
	float depth = textureLod(scene_depth,uv,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		depth = depth * 2. - 1.;
	#endif
	return 1. / max(.0001,projection[2].w * depth + projection[3].w);
}

float occlusion_pair(vec2 uv, vec2 delta, float center, mat4 projection) {
	vec2 near_by = vec2(depth_at(uv + delta,projection),depth_at(uv - delta,projection));
	vec2 gap = (center - near_by) / center;
	vec2 cutoff = 1. - smoothstep(vec2(.046),vec2(.145),abs(gap));
	return smoothstep(.002,.034,dot(gap,cutoff));
}

float contact_shade(vec2 uv, vec2 screen, mat4 projection) {
	float center = depth_at(uv,projection);
	if (center > 30.) return 1.;
	vec2 step_uv = clamp(screen.y * .008,3.,12.) / screen;
	float shade = occlusion_pair(uv,vec2(step_uv.x,0.),center,projection)
		+ occlusion_pair(uv,vec2(0.,step_uv.y),center,projection);
	if (!compact_ao) {
		shade += occlusion_pair(uv,step_uv * 1.35,center,projection)
			+ occlusion_pair(uv,step_uv * vec2(-1.35,1.35),center,projection);
		shade *= .5;
	}
	return 1. - .19 * shade * (1. - smoothstep(9.,30.,center));
}

void fragment() {
	vec3 color = textureLod(scene,SCREEN_UV,0.).rgb;
	vec3 haze = textureLod(scene,SCREEN_UV,3.).rgb;
	vec3 glare = compact_ao ? haze : textureLod(scene,SCREEN_UV,5.).rgb;
	vec3 bloom = max(haze-.58,vec3(0.))*.21 + max(glare-.48,vec3(0.))*.13;
	float highlight = max(color.r,max(color.g,color.b));
	bloom += max(textureLod(scene,SCREEN_UV,1.75).rgb-.68,vec3(0.))*.36;
	color *= mix(contact_shade(SCREEN_UV,VIEWPORT_SIZE,INV_PROJECTION_MATRIX),1.,smoothstep(.68,1.,highlight));
	float value = dot(color,vec3(.213,.715,.072));
	vec3 shadows = vec3(-.019,.012,.021)*(1.-smoothstep(.0,.45,value));
	vec2 corner = SCREEN_UV - .5;
	float grain = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
	vec3 graded = (color + bloom + shadows) * (1.-.68*dot(corner,corner));
	if (frenzy_phase > 0.) {
		vec2 frame = corner * vec2(1.55,1.);
		float radius = length(frame);
		float front = radius - mix(.03,1.22,frenzy_phase);
		float wave = exp2(-56.*front*front);
		float edge = smoothstep(.08,.64,radius) * (1.-aim_focus*.55);
		float pulse = wave * edge * smoothstep(0.,.15,frenzy_phase);
		graded += pulse * (vec3(.15,.058,.012) + bloom * .54 + haze * vec3(.075,.045,.01));
		graded *= 1.-vec3(.025,.085,.095)*edge*exp2(-36.*(front-.19)*(front-.19))*smoothstep(0.,.17,frenzy_phase);
	}
	if (aim_focus > 0.) {
		vec2 lens = corner * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.);
		float radius = length(lens);
		float edge = smoothstep(.15,.68,radius) * aim_focus;
		graded += (haze - color) * (.55 * edge);
		graded = mix(graded, vec3(dot(graded,vec3(.213,.715,.072))), .26 * edge);
		graded *= 1. - vec3(.36,.27,.21) * edge;
		float coating = smoothstep(.055,.098,radius) * (1. - smoothstep(.098,.114,radius));
		float tilt = dot(lens,vec2(-.74,.67));
		vec3 glint = vec3(.07,.18,.21) * smoothstep(.03,.1,tilt)
			+ vec3(.13,.065,.018) * smoothstep(.06,.1,-tilt);
		graded += glint * coating * smoothstep(.68,1.,aim_focus);
	}
	ALBEDO = max(vec3(0.), graded + grain*.013);
}
