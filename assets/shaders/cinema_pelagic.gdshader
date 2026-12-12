shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint : source_color;
uniform float metalness;
uniform float roughness;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
varying vec3 object_position;
varying vec3 object_normal;

void vertex() {
	object_position = VERTEX;
	object_normal = NORMAL;
}

void fragment() {
	vec3 normal = normalize(object_normal);
	vec3 weight = abs(normal);
	vec2 plane = weight.z > max(weight.x, weight.y) ? object_position.xy :
			vec2(object_position.z, weight.x > weight.y ? object_position.y : object_position.x);
	float grain = texture(detail_noise, plane * vec2(1.8, 29.0)).r - .5;
	float patina = texture(detail_noise, plane * 3.7).r;
	float metal = smoothstep(.2, .7, metalness);
	float bevel = smoothstep(.04, .32, length(fwidth(normal)));
	float wear = metal * bevel * (.13 + .48 * smoothstep(.36, .75, patina));
	vec3 alloy = mix(paint.rgb, vec3(.71, .75, .78), wear);
	ALBEDO = alloy * (1.0 + grain * .64 * metal + (patina - .5) * .12);
	METALLIC = mix(metalness, .94, wear);
	SPECULAR = mix(.19, .4, metal);
	float grazing = 1.0 - smoothstep(.08, .58, dot(NORMAL, VIEW));
	ROUGHNESS = clamp(roughness + .16 * grazing + grain * .21 * metal + (patina - .5) * .08 - wear * .14, .29, .78);
	vec3 reflected = reflect(-VIEW, NORMAL);
	float strip = 1.0 - smoothstep(.03, .52, abs(reflected.y + .25 * reflected.x - .36));
	vec3 fill = vec3(.105, .13, .16) + vec3(.34, .39, .46) * strip;
	EMISSION = alloy * fill * metal * (1.0 + grain * .65) + wear * vec3(.12, .14, .16);
}
