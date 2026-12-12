shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint : source_color;
uniform float metalness = .22;
uniform float roughness = .46;
uniform bool facade = false;
uniform bool tinted = false;
uniform float detail_scale = 1.;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 object_position;
varying vec3 object_normal;
varying float height;

void vertex() {
	object_position = VERTEX * detail_scale;
	object_normal = NORMAL;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.)).y;
}

void fragment() {
	vec3 weight = abs(object_normal);
	vec2 uv = weight.y > max(weight.x,weight.z) ? object_position.xz :
			(weight.x > weight.z ? object_position.zy : object_position.xy);
	float streaks = texture(detail_noise,uv*vec2(.76,.063)).r;
	float mottle = texture(detail_noise,uv*.24).r;
	float grit = texture(detail_noise,uv*3.1).r;
	float edge = smoothstep(.035,.36,length(fwidth(object_normal)));
	float salt = smoothstep(.54,.82,mottle*.46 + grit*.36 + streaks*.18);
	float chips = smoothstep(.45,.72,grit)*edge;
	float patina = .68 + streaks*.33 + grit*.25 - salt*.35;
	vec3 finish = mix(paint.rgb*patina, vec3(.48,.52,.51), chips*.69);
	if (tinted) finish *= COLOR.rgb;
	if (facade) {
		vec2 panels = uv * vec2(.625,.357);
		vec2 cell = fract(panels);
		float window = step(.13,cell.x)*step(cell.x,.84)*step(.27,cell.y)*step(cell.y,.73);
		float room = fract(sin(dot(floor(panels),vec2(76.51,48.13))) * 4182.37);
		finish *= .67 + .33*step(.06,cell.y) - window*.39;
		EMISSION = mix(vec3(.24,.55,.78),vec3(1.0,.58,.25),step(.86,room)) * window * smoothstep(.74,1.,room);
	}
	ALBEDO = finish * mix(.49,1.,smoothstep(0.,.38,height));
	METALLIC = clamp(metalness + .3*chips,0.,1.);
	ROUGHNESS = clamp(roughness + (grit-.5)*.33 + .12*salt - .19*chips,.09,.96);
}
