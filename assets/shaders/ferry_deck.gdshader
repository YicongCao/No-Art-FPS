shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D reflection_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool harbor_capture_active = false;
varying vec2 surface;

void vertex() {
	surface = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

float line_mask(float offset, float radius, float feather) {
	return 1. - smoothstep(radius, radius + feather, abs(offset));
}

void fragment() {
	vec2 pos = surface;
	float feather = clamp(length(fwidth(pos)) * .48, .002, .14);
	float macro = texture(detail_noise, pos*.056).r;
	float wash = texture(detail_noise, pos*.24).r;
	float grit = texture(detail_noise, pos*2.4).r;
	float pits = texture(detail_noise, pos*7.8).r;
	float wear = smoothstep(.26,.56, grit*.55 + wash*.25 + pits*.2);
	float film = smoothstep(.45,.54,macro*.75 + wash*.2 + grit*.05);
	vec2 plate = abs(mod(pos+vec2(.42,1.22), vec2(2.8,4.5)) - vec2(1.4,2.25));
	float seam = line_mask(min(plate.x,plate.y), .007, feather);
	float weld = line_mask(min(plate.x,plate.y)-.022, .006, feather);
	float drain = line_mask(abs(pos.x)-11.68, .15, feather) * step(-18.,pos.y) * step(pos.y,23.);
	float grating = line_mask(mod(pos.y,.085)-.0425, .025, feather) * drain;
	float lane = abs(pos.x+1.6);
	float edge = line_mask(lane-2.52,.076,feather) + line_mask(lane-2.78,.022,feather);
	float dash = step(.45,fract(pos.y*.38)) * line_mask(abs(pos.x)-8.38,.063,feather);
	float hazard = line_mask(lane-2.19,.225,feather) * step(.48,fract((pos.y+lane)*1.6));
	float stripes = clamp(edge+dash+hazard,0.,1.) * wear;
	vec3 base = mix(vec3(.158,.194,.206),vec3(.85,.54,.16),stripes);
	base *= (.55 + .55*wash + .28*grit) * (1.-.54*seam+.28*weld-.48*drain-.48*grating);
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	float fresnel = pow(1.-facing,3.);
	float wet = mix(.13,.59,film) + fresnel*.18;
	vec2 wobble = (vec2(grit,wash)-.5) * mix(.026,.006,film);
	wobble.y += (pits-.5)*.012;
	vec2 uv = vec2(1.-SCREEN_UV.x, SCREEN_UV.y) + wobble;
	vec3 mirrored = texture(reflection_tex,uv).rgb;
	float reflectivity = wet * (1.-.62*stripes) * (1.-.65*drain) * (1.-seam*.7);
	ALBEDO = base * (1.-.47*film);
	ROUGHNESS = mix(.58,.31,film) + (pits-.5)*.19;
	SPECULAR = .27;
	METALLIC = .24;
	EMISSION = harbor_capture_active ? mirrored * reflectivity * (.68+.38*grit) : vec3(0.);
	vec2 relief = vec2(grit-.5,pits-.5)*mix(.13,.025,film);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(relief.x,0.,relief.y,0.)).xyz);
}
