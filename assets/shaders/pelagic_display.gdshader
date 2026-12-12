shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform ivec2 tubes;
uniform int count = 20;

float tube_distance(vec2 point, int mask) {
	vec2 absolute = abs(point);
	if (mask == 6) {
		vec2 slope = vec2(.26,.21);
		vec2 upper = point - vec2(.025,.70);
		float cap = clamp(-dot(upper,slope)/dot(slope,slope),0.,1.);
		vec2 line = vec2(upper.x,max(absolute.y-.70,0.));
		return min(length(upper+cap*slope),length(line));
	}
	if (mask == 63) {
		vec2 offset = absolute - vec2(.19,.53);
		float arc = length(max(offset,vec2(0.))) + min(max(offset.x,offset.y),0.);
		return abs(arc-.17);
	}
	int horizontal = absolute.y < .35 ? 64 : (point.y > 0.0 ? 1 : 8);
	int vertical = point.x < 0.0 ? (point.y > 0.0 ? 32 : 16) : (point.y > 0.0 ? 2 : 4);
	vec2 bar = vec2(max(absolute.x-.35,0.0),min(absolute.y,abs(absolute.y-.70)));
	vec2 stem = vec2(absolute.x-.36,max(abs(absolute.y-.35)-.35,0.0));
	float across = (mask & horizontal) != 0 ? dot(bar,bar) : 1.0;
	float upright = (mask & vertical) != 0 ? dot(stem,stem) : 1.0;
	return sqrt(min(across,upright));
}

void fragment() {
	if (UV.y > 1.5) {
		float glint = max(0.,1.-abs(UV.x+.62)*3.5);
		ALBEDO = COLOR.rgb * (.84 + .5*glint*glint);
	} else {
		vec3 tint = count == 0 ? vec3(1.0,.19,.06) : (count <= 5 ? vec3(1.0,.52,.09) : vec3(.10,.86,1.0));
		vec2 point = vec2(UV.x - (UV.x < 0.0 ? -.57 : .57), UV.y);
		int mask = UV.x < 0.0 ? tubes.x : tubes.y;
		float distance_to_tube = tube_distance(point,mask);
		float feather = max(fwidth(UV.y)*.6,.009);
		float core = 1.0 - smoothstep(.072-feather,.072+feather,distance_to_tube);
		float halo = exp2(-9.0*distance_to_tube);
		float reflection = smoothstep(.32,.41,UV.y-.19*UV.x);
		vec3 glass = vec3(.018,.049,.075) + vec3(.05,.08,.11)*reflection;
		float marker = 1.0-smoothstep(.026,.065,abs(abs(UV.x)-1.48));
		marker *= 1.0-smoothstep(.19,.23,abs(UV.y));
		ALBEDO = glass + tint*(halo*.94 + marker*.75) + mix(tint,vec3(1.0),.84)*core;
	}
}
