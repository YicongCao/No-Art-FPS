shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D reflection_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 stone : source_color;
uniform vec2 spacing;
uniform float polish;
uniform bool puddles;
uniform bool reflecting;
varying vec2 plane;

void vertex() {
	plane = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 uv = plane/spacing;
	vec2 border = abs(fract(uv+.5)-.5)*spacing;
	float dist = min(border.x,border.y);
	float width = clamp(length(fwidth(plane)),.002,.065);
	float groove = 1.-smoothstep(.003,.003+width,dist);
	float lip = 1.-smoothstep(.002,.005+width,abs(dist-.012));
	float macro = texture(detail_noise,plane*.078).r;
	float grain = texture(mineral,plane*.48).r;
	float grit = texture(detail_noise,plane*4.1).r;
	float wear = mix(grain,grit,.31);
	float panel = texture(detail_noise,floor(uv)*.057).r;
	float film = puddles ? smoothstep(.41,.55,macro*.82+.18*wear) : .83;
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float sheen = (polish*film+grazing*.18)*(1.-groove*.8);
	vec2 warp = vec2(grit-.5,wear-.54)*mix(.12,.011,film);
	vec2 reflected = vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+warp;
	vec3 light = vec3(0.);
	if (reflecting) {
		vec2 blur = vec2(.001,.007)*(1.35-film);
		light = .5*texture(reflection_tex,reflected).rgb;
		light += .25*(texture(reflection_tex,reflected-blur).rgb+texture(reflection_tex,reflected+blur).rgb);
	}
	ALBEDO = stone.rgb*(.48+.32*panel+.32*macro+.34*grit+(grain-.56)*1.53)
			*(1.-.67*groove+.17*lip)*(1.-film*.36);
	ROUGHNESS = clamp(.65-film*.39+(grit-.5)*.22,.15,.93);
	METALLIC = .13;
	EMISSION = light*sheen;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(warp.x,0.,warp.y,0.)).xyz*2.);
}
