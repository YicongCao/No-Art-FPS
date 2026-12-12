shader_type sky;

uniform sampler2D cloudbank : source_color, filter_linear_mipmap, repeat_disable;

void sky() {
	float longitude = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	float latitude = asin(clamp(EYEDIR.y, -1.0, 1.0));
	float across = fract(longitude + .54);
	float elevation = clamp(.948 - latitude * .98, .0, 1.);
	vec3 sky = textureLod(cloudbank, vec2(across, elevation), 0.).rgb;
	float seam = smoothstep(.92, 1., across);
	sky = mix(sky, textureLod(cloudbank, vec2((1.-across)*.5, elevation), 0.).rgb, seam);
	sky = mix(sky, vec3(.054, .105, .155), smoothstep(.68, 1.4, latitude));
	COLOR = mix(vec3(.085, .14, .19), sky * 1.15, smoothstep(-.13, .0, latitude));
}
