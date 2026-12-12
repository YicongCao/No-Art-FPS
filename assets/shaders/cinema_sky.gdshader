shader_type sky;

uniform sampler2D cloudbank : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_direction;
uniform float daylight;
uniform float nightfall;
uniform float frenzy;

void sky() {
	float longitude = atan(EYEDIR.x,-EYEDIR.z)/TAU;
	float latitude = asin(clamp(EYEDIR.y,-1.,1.));
	float azimuth = atan(sun_direction.x,-sun_direction.z)/TAU;
	float across = fract(longitude-azimuth+.60);
	float elevation = clamp(.945-latitude*.93,0.,1.);
	vec3 cloud = textureLod(cloudbank,vec2(across,elevation),0.).rgb;
	cloud = mix(cloud,textureLod(cloudbank,vec2((1.-across)*.5,elevation),0.).rgb,smoothstep(.92,1.,across));
	vec3 gradient = mix(horizon,zenith,smoothstep(-.06,.68,latitude));
	float distance_to_sun = max(0.,1.-dot(EYEDIR,sun_direction));
	vec3 day = mix(cloud,gradient,.28)+vec3(1.,.93,.84)*cloud.g*.13;
	vec3 sky = mix(cloud*1.13+gradient*.21,day,daylight);
	sky += vec3(1.,.67,.34)*(.23*exp(-distance_to_sun*8.)+.68*exp(-distance_to_sun*85.)
			+2.*exp(-distance_to_sun*4500.));
	sky = mix(sky,zenith,smoothstep(.76,1.43,latitude));
	sky = mix(horizon*.45,sky,smoothstep(-.14,.0,latitude));
	sky = mix(sky,sky*vec3(.28,.15,.39)+vec3(.021,.01,.056),max(nightfall,frenzy));
	COLOR = sky;
}
