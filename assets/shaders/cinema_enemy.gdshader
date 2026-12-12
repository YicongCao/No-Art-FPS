shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform bool vertex_paint;
uniform bool rusher;
uniform bool visor;
uniform bool chest;
uniform vec4 surface_code;
uniform vec4 rush_color : source_color;

varying vec3 local_pos;
varying vec3 local_axis;
varying vec3 steel;
varying vec3 lamp;
varying float marked;

void vertex() {
	local_pos = VERTEX;
	local_axis = NORMAL;
	vec4 code = vertex_paint ? vec4(COLOR.rgb, UV2.y) : surface_code;
	steel = mix(vec3(.27,.32,.38), vec3(.49,.56,.62), smoothstep(.01,.17,code.b));
	if (code.g > .56) steel = vec3(.69,.74,.78);
	marked = step(.55,code.r) * (1.0-step(.25,code.g)) * (1.0-step(.5,code.a));
	if (rusher && marked > .5) steel = vec3(.50,.58,.64);
	lamp = vec3(0.0);
	if (code.a > .5) {
		lamp = code.r < .4 ? vec3(.12,.86,1.0) : vec3(1.0,.10,.035);
		if (rusher && code.r > .4) lamp = vec3(1.0,.48,.06);
	}
}

void fragment() {
	vec3 axis = abs(local_axis);
	vec2 panel = axis.y > max(axis.x,axis.z) ? local_pos.xz :
			(axis.x > axis.z ? local_pos.zy : local_pos.xy);
	float grain = texture(detail_noise,panel*2.7).r;
	float brush = texture(detail_noise,panel*vec2(.42,8.0)).r;
	float scuff = texture(detail_noise,panel*.61).r;
	float bevel = smoothstep(.03,.41,length(fwidth(local_axis)));
	float chips = smoothstep(.64,.78,grain*.66 + scuff*.34 + bevel*.21);
	float wear = max(chips,smoothstep(.73,.86,brush)*.72);
	vec3 enamel = vec3(.78,.085,.052);
	float paint = marked;
	float flash = 0.0;
	if (rusher) {
		enamel = rush_color.rgb;
		float height = local_pos.y + abs(local_pos.x)*.34;
		float band = max(height+.058, .047-abs(height+.55));
		float width = max(.001,fwidth(height));
		flash = step(.8,enamel.g)*marked;
		paint *= mix(smoothstep(-width,width,band),1.0,flash);
	}
	vec3 finish = mix(steel,enamel,paint);
	finish *= 1.0 + (scuff-.5)*.34 + (brush-.5)*.18;
	float lit = step(.5,max(lamp.r,lamp.b));
	ALBEDO = mix(mix(finish,vec3(.74,.79,.83),wear),lamp*.36,lit);
	METALLIC = mix(mix(.83,.43,paint),.94,wear) * (1.0-lit);
	ROUGHNESS = mix(.26 + paint*.11 + (grain-.5)*.21 + (brush-.5)*.24,.17,max(wear,lit));
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,NORMAL);
	float horizon = 1.0-smoothstep(.025,.38,abs(reflected.y+.24*reflected.x-.15));
	vec3 fill = vec3(.32,.36,.40) + vec3(.58,.67,.75)*horizon;
	float core = 0.0;
	if (visor) {
		float offset = abs(local_pos.y-.21*abs(local_pos.x)+.009);
		core = 1.0-smoothstep(.004,.021,offset);
	} else if (chest) {
		core = lit*(1.0-smoothstep(.006,rusher ? .031 : .049,length(local_pos.xy)));
	}
	EMISSION = lamp + core*vec3(1.0,.89,.71) + enamel*(paint*.19 + flash*.58) + ALBEDO*fill*METALLIC;
}
