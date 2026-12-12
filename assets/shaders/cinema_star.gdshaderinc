float eight_rays(vec2 offset) {
	vec2 local = abs(offset);
	float axis = min(local.x,local.y);
	float diagonal = abs(local.x-local.y)*.707107;
	float radius = length(local);
	float width = max(.012, .52 * fwidth(offset.x));
	vec2 distance_to_ray = vec2(axis,diagonal)/width;
	vec2 spikes = exp2(-distance_to_ray*distance_to_ray - radius*vec2(2.8,3.7));
	return dot(spikes,vec2(1.,.86)) * sqrt(.012/width) * (1.-smoothstep(.6,1.,radius));
}
