shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cloudbank : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	bool side = abs(local_point.x) > 2.8;
	vec2 panel = vec2(side ? local_point.z : local_point.x,local_point.y-1.74);
	float streak = texture(detail_noise,panel*vec2(3.7,.24)).r;
	float weather = texture(detail_noise,panel*1.2).r;
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float height = asin(clamp(ray.y,-1.,1.)) + (weather-.5)*.009;
	float across = fract(atan(ray.x,-ray.z)/TAU+.54);
	float elevation = clamp(.948-height*.98,0.,1.);
	vec3 sky = textureLod(cloudbank,vec2(across,elevation),2.).rgb;
	sky = mix(sky,textureLod(cloudbank,vec2((1.-across)*.5,elevation),2.).rgb,smoothstep(.92,1.,across));
	vec3 sea = vec3(.064,.15,.21) + vec3(.08,.10,.115)*weather;
	vec3 harbor = mix(sea,sky,smoothstep(-.10,.018,height));
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float salt = smoothstep(.57,.85,streak*.66+weather*.34);
	float frame = abs(panel.x-1.65*round(panel.x/1.65));
	float inset = min((side ? .54 : .61)-frame,.37-abs(panel.y));
	float seal = smoothstep(.005,.035,inset);
	float light = exp2(-17.*abs(panel.y-.37));
	ALBEDO = vec3(.055,.138,.18)+salt*.08;
	EMISSION = (vec3(.028,.072,.105)+harbor*(.40+.45*grazing)+vec3(.64,.32,.12)*light)*(.5+.5*seal);
	METALLIC = .16;
	ROUGHNESS = .12+.14*salt;
}
