shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float value = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
	float peak = max(COLOR.r, max(COLOR.g, COLOR.b));
	float relief = smoothstep(0.22, 0.86, mix(value, peak, 0.42));
	vec3 steel = mix(vec3(0.04, 0.10, 0.15), vec3(0.77, 0.93, 1.0), relief);
	COLOR.rgb = mix(steel, COLOR.rgb, 0.16);
}
