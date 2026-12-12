shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D reflection_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool harbor_capture_active = false;
varying vec2 surface;

void vertex() {
	surface = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec2 swell = surface * vec2(.034, .122);
	float wave = texture(detail_noise, swell + TIME * vec2(.005, .021)).r;
	float chop = texture(detail_noise, surface * vec2(.23, .54) - TIME * .035).r;
	float ripple = (wave - .5) * .19 + (chop - .5) * .085;
	vec2 uv = vec2(1.-SCREEN_UV.x, SCREEN_UV.y) + vec2(ripple * .25, ripple);
	vec3 sea = vec3(.026, .083, .113) + .074 * chop;
	if (harbor_capture_active) {
		vec3 haze = texture(reflection_tex, uv).rgb;
		sea = mix(sea, haze * vec3(.73,.84,.94), .46 + .32 * wave);
	}
	float foam = smoothstep(.58,.83,wave*.5+chop*.5) * exp(-abs(abs(surface.x)-14.)*.65);
	ALBEDO = sea + vec3(.46,.59,.61) * foam;
}
