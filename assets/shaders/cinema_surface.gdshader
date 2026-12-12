shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 base_color : source_color = vec4(1.);
uniform bool use_vertex_color;
uniform int kind = 0;
uniform float metallic_value = 0.;
uniform float roughness_value = .6;
uniform bool roof_pattern;
uniform float daylight = 1.;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float joint(vec2 cell, float width) {
	vec2 edge = abs(fract(cell+.5)-.5);
	vec2 filter_size = max(fwidth(cell),vec2(.001));
	vec2 line = 1.-smoothstep(vec2(width),vec2(width)+filter_size,edge);
	line *= 1.-smoothstep(vec2(.015),vec2(.15),filter_size);
	return max(line.x,line.y);
}

void fragment() {
	vec3 direction = abs(axis);
	vec2 uv = direction.y > max(direction.x,direction.z) ? world.xz :
			(direction.x > direction.z ? world.zy : world.xy);
	float rock = texture(mineral,uv*.33).r;
	float dust = texture(detail_noise,uv*.142).r;
	float fine = texture(detail_noise,uv*3.4).r;
	float streak = texture(detail_noise,uv*vec2(.81,.075)).r;
	float close = 1.-smoothstep(11.,45.,length(VERTEX));
	float bevel = smoothstep(.035,.46,length(fwidth(axis)));
	float chips = bevel*smoothstep(.42,.71,fine)*close;
	float dirt = (dust-.5)*.28+(streak-.5)*.15+(fine-.5)*.15;
	float relief = rock*.6+fine*.2+streak*.2;
	float bump = .0022;
	float metal = metallic_value;
	float rough = roughness_value;
	vec3 paint = base_color.rgb;
	paint = mix(vec3(dot(paint,vec3(.27,.62,.11))),paint,.81);
	if (use_vertex_color) paint *= COLOR.rgb;
	if (kind==1) {
		paint = mix(paint,vec3(.48,.49,.46),chips*.82);
		metal = .68;
		rough = .33+streak*.11-chips*.16;
		bump = .0009;
	} else if (kind==2 || kind==9) {
		dirt += (rock-.56)*1.54;
		if (kind==9 && direction.y<.45) {
			vec2 block = uv*vec2(1.31,2.57);
			block.x += floor(block.y)*.5;
			float groove = joint(block,.008);
			dirt += (texture(detail_noise,floor(block)*.037).r-.5)*.35-groove*.3;
			relief -= groove*.42;
		}
		rough = .78;
		bump = .009;
	} else if (kind==3) {
		float veins = texture(mineral,vec2(uv.x*.34,uv.y*2.9+dust*.033)).r;
		paint *= vec3(.86,.69,.54);
		dirt += (veins-.56)*1.9;
		relief = veins;
		bump = .004;
	} else if (kind==4) {
		dirt += (texture(mineral,uv*2.).r-.56)*1.6 - joint(uv/.75,.002)*.13;
		rough = .93;
	} else if (kind==5) {
		paint *= vec3(.47,.72,.51)*(.76+.35*axis.y);
		dirt += (rock-.56)*1.5;
		BACKLIGHT = paint*.39;
		bump = .008;
	} else if (kind==6) {
		paint = mix(paint,vec3(.57,.76,.94),.32);
		dirt = (dust-.5)*.29+(rock-.56)*.67;
		rough = .74;
		bump = .006;
	} else if (kind==7) {
		float seam = joint(uv*vec2(1.65,3.3),.009);
		dirt = dirt*.46-seam*.45;
		relief -= seam*.6;
		rough = .22+seam*.5;
	} else if (kind==12) {
		vec2 windows = uv/vec2(1.28,1.91);
		vec2 border = abs(fract(windows)-.5);
		float light = texture(detail_noise,floor(windows)*.183).r;
		float pane = step(border.x,.34)*step(border.y,.27);
		paint *= .61-.41*pane;
		EMISSION = mix(vec3(.22,.61,.89),vec3(.95,.52,.21),step(.65,light))*smoothstep(.54,.72,light)*pane;
	} else if (kind==11) {
		float ice = smoothstep(.55,.67,axis.y*.58+world.y*.014+dust*.22+rock*.16);
		paint = mix(vec3(.046,.072,.093),vec3(.72,.87,1.),ice);
		dirt += (rock-.56)*1.6;
		rough = .87;
	} else if (kind==10) {
		rough = .15;
		metal = .36;
		bump = .0004;
	} else if (kind==13) {
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,NORMAL);
		float rim = pow(1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
		float sky = smoothstep(-.21,.45,ray.y + (dust - .5) * .09);
		float glint = pow(max(0.,dot(ray,vec3(.602,.683,-.413))),56.);
		float band = smoothstep(.68,.91,texture(detail_noise,ray.xz * .29 + world.xz * .014).r);
		paint *= .52;
		EMISSION = mix(vec3(.014,.032,.047),vec3(.21,.34,.46),sky) * (.6 + rim + band * .38)
				+ vec3(.95,.8,.54) * glint * .6;
		dirt *= .12;
		metal = .19;
		rough = .14;
		bump = .00015;
	} else {
		paint = mix(paint,vec3(.39,.41,.38),chips*.61);
		dirt = dirt*.63+(rock-.56)*.41;
	}
	if (roof_pattern && axis.y>.7 && length(world.xz)<9.6) {
		paint *= 1.-joint((world.xz+world.y*vec2(.45,.2))/2.7,.019)*.43*daylight;
	}
	vec3 tangent = cross(dFdy(VERTEX),NORMAL);
	vec3 bitangent = cross(NORMAL,dFdx(VERTEX));
	float determinant_uv = dot(dFdx(VERTEX),tangent);
	vec3 gradient = (dFdx(relief)*tangent + dFdy(relief)*bitangent)*sign(determinant_uv);
	NORMAL = normalize(NORMAL-gradient*(close*bump/max(.00001,abs(determinant_uv))));
	float ao = mix(.48,1.,smoothstep(.0,.54,world.y))*(1.-direction.y)+direction.y;
	ALBEDO = paint * clamp(1.+dirt,.29,1.58)*ao;
	METALLIC = metal;
	ROUGHNESS = clamp(rough+(fine-.5)*.26+(rock-.56)*.26,.09,.98);
}
