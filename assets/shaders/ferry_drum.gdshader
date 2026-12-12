shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint : source_color;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 drum;

void vertex() {
	drum = VERTEX;
}

void fragment() {
	vec2 pos = vec2(atan(drum.x,drum.z)*.441,drum.y);
	float grain = texture(detail_noise,pos*3.7).r;
	float runoff = texture(detail_noise,pos*vec2(1.96,.19)).r;
	float chip = smoothstep(.6,.76,grain*.7 + runoff*.3);
	float stripe = 1.-smoothstep(.043,.046,abs(pos.y-.37));
	float panel = 1.-smoothstep(.091,.095,abs(pos.y+.02));
	float chevron = smoothstep(.48,.53,fract(12.*(pos.x+pos.y*.62)));
	float label = 1.-smoothstep(.113,.116,abs(mod(pos.x+.346,.692)-.346));
	vec3 base = mix(paint.rgb,vec3(.87,.6,.14),stripe);
	base = mix(base,mix(vec3(.057,.063,.061),vec3(.83,.72,.46),chevron),panel*label);
	base = mix(base,vec3(.16,.14,.12),chip);
	float seam = abs(abs(pos.y-.015)-.236);
	ALBEDO = base * (.52 + grain*.57 + runoff*.39) * (.6+.4*smoothstep(-.6,-.39,pos.y));
	ROUGHNESS = .35 + chip*.28 + (grain-.5)*.38;
	METALLIC = .34 + .4*chip;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(0.,(grain-.5)*.14+exp(-seam*68.)*.76,0.));
	EMISSION = paint.rgb * smoothstep(.82,.99,paint.r)*.65;
}
