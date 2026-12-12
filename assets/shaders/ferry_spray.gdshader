shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

varying float brightness;

void vertex() {
	float falling = fract(TIME*(.62+INSTANCE_CUSTOM.g*.18) + INSTANCE_CUSTOM.r);
	vec3 center = MODEL_MATRIX[3].xyz + vec3(3.1*falling,10.*(1.-falling),falling);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 streak = vec3(-.31,1.,-.1)*VERTEX.y*(.52+INSTANCE_CUSTOM.b);
	VERTEX = (inverse(MODEL_MATRIX)*vec4(center+right*VERTEX.x+streak,1.)).xyz;
	brightness = smoothstep(.45,3.,distance(CAMERA_POSITION_WORLD,center))*.21;
}

void fragment() {
	ALBEDO = vec3(.68,.81,.91);
	ALPHA = brightness * (1.-abs(UV.y*2.-1.));
}
