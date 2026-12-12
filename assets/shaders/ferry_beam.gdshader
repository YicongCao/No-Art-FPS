shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.);
uniform float density = .21;
uniform float shaft_length = 24.;
varying float distance_along;

void vertex() {
	distance_along = .5 - VERTEX.y / shaft_length;
}

void fragment() {
	float chord = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float falloff = (1.-smoothstep(.05,.96,distance_along)) * smoothstep(.0,.024,distance_along);
	ALBEDO = tint.rgb;
	ALPHA = density * falloff * smoothstep(.0,.85,chord) * chord * smoothstep(.4,1.8,length(VERTEX));
}
