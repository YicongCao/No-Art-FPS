shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;

const int WOOD = 1;
const int METAL = 2;
const int FABRIC = 3;
const int ICE = 4;
const int DIAL = 5;
const int DISPLAY = 6;
const int ARMOR = 7;
const int FOIL = 8;
const int PRINT = 9;
const int STRIP_LIGHT = 10;
const int LENS = 11;
const int SNOW = 12;
const int KEYS = 13;

varying vec3 local_pos;
varying vec3 axis;
varying flat int finish;

void vertex() {
	local_pos = VERTEX;
	axis = NORMAL;
	finish = int(UV2.x+.5);
}

float stripe(float value, float width) {
	float pixel = max(fwidth(value),.0005);
	return 1.-smoothstep(width,width+pixel,abs(value));
}

vec3 monitor(vec2 point) {
	vec2 grid = (point+vec2(.35,.178))*vec2(2.857,40.);
	float row = floor(grid.y);
	float span = fract(row*.651+floor(grid.x)*.73);
	float line = stripe(fract(grid.y)-.5,.065)*step(.06,fract(grid.x))*step(fract(grid.x),.31+.57*span);
	line *= step(abs(point.x),.35)*step(abs(point.y),.15);
	vec3 ink = mix(vec3(.18,.38,.41),vec3(.52,.32,.15),step(.78,span));
	float header = stripe(point.y-.163,.009)*step(abs(point.x),.333);
	return ink*line + vec3(.05,.21,.25)*header;
}

void fragment() {
	vec3 face = abs(axis);
	vec2 panel = face.y>max(face.x,face.z) ? local_pos.xz :
			(face.x>face.z ? local_pos.zy : local_pos.xy);
	float fine = texture(detail_noise,panel*3.6).r;
	float mottling = texture(mineral,panel*.94).r;
	float striation = texture(detail_noise,panel*vec2(3.4,.24)).r;
	float chips = smoothstep(.66,.79,fine*.68+mottling*.32);
	vec3 paint = COLOR.rgb*mix(vec3(.6),vec3(1.),COLOR.rgb);
	float dirt = (mottling-.56)*.49+(fine-.5)*.24;
	float metal = .02;
	float rough = .61;
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float highlight = 1.-smoothstep(.03,.4,abs(reflected.y+.29*reflected.x-.28));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 glow = vec3(0.);
	if (finish==WOOD) {
		vec2 grain = face.y>.5 || abs(local_pos.y)<.04 ? panel.yx : panel;
		float veins = texture(mineral,grain*vec2(6.7,.53)+mottling*.04).r;
		dirt += (veins-.56)*1.9;
		rough = .56;
	} else if (finish==METAL || finish==ARMOR || finish==FOIL) {
		metal = .77;
		rough = .29+(striation-.5)*.34;
		if (finish==ARMOR) {
			float trim = stripe(abs(local_pos.y)-.155,.007);
			if (UV2.y>1.5) {
				float radius = length(local_pos.xy/vec2(.23,.33));
				trim = stripe(radius-.85,.045);
			}
			paint = mix(paint,vec3(.63,.37,.13),trim);
		} else if (finish==FOIL) {
			float edge = abs(local_pos.y);
			float band = stripe(edge-.083,.008);
			paint = mix(paint,vec3(.85,.76,.56),band);
			paint = mix(paint,vec3(.58,.63,.65),smoothstep(.11,.12,edge));
			metal = .47;
			glow = paint*.15;
		}
		paint = mix(paint,vec3(.55,.51,.43),chips*.75);
		glow += paint*(.23+.46*highlight+.31*rim)+vec3(.034,.046,.056)*(.6+highlight);
	} else if (finish==ICE) {
		float veins = texture(mineral,panel*vec2(6.2,.65)+vec2(UV2.y*.17,mottling*.07)).r;
		float frost = smoothstep(.36,.82,veins*.55+mottling*.45);
		vec3 ice = mix(vec3(.25,.34,.43),vec3(.64,.75,.84),frost);
		paint = mix(ice,vec3(.94,.97,1.),rim);
		metal = .31;
		rough = .09+.23*frost;
		glow = vec3(.62,.72,.82)*(.13+rim*.54+highlight*.28+chips*.21);
		BACKLIGHT = paint*.35;
		NORMAL = normalize(NORMAL+vec3((veins-.5)*.5,(fine-.5)*.14,0.));
	} else if (finish==DIAL) {
		float radius = length(local_pos.xz);
		float ring = max(stripe(radius-.34,.007),stripe(radius-.212,.006));
		ring = max(ring,stripe(radius-.108,.006));
		paint = mix(paint,vec3(.81,.69,.48),max(ring,1.-smoothstep(.034,.04,radius)));
		paint = mix(paint,vec3(.09,.061,.036),stripe(radius-.29,.006));
		dirt += (striation-.5)*.51+(mottling-.56)*.57;
		glow = paint*.16;
	} else if (finish==DISPLAY || finish==LENS) {
		metal = .38;
		rough = .13;
		glow = vec3(.1,.18,.19)*(.19+highlight*.42+rim);
		if (finish==DISPLAY) glow += monitor(local_pos.xy);
		else glow += vec3(.08,.53,.57)*stripe(abs(local_pos.x)-.052,.016)*stripe(local_pos.y-.53,.004);
	} else if (finish==KEYS) {
		paint *= .45+.55*step(.13,fract(local_pos.z*34.));
	} else if (finish==PRINT) {
		float column = fract((panel.x+.396)*6.25);
		float line = panel.y*61.;
		float ink = (1.-smoothstep(.12,.37,abs(fract(line)-.5)))*step(.12,column)*step(column,.91);
		ink *= 1.-smoothstep(.35,.85,fwidth(line));
		paint *= 1.-ink*.47;
	} else if (finish==FABRIC || finish==SNOW) {
		rough = .93;
		if (finish==SNOW)paint *= vec3(.77,.86,.96);
		else glow = paint*.15;
	} else if (finish==STRIP_LIGHT) {
		glow = paint*1.15;
	}
	ALBEDO = paint*clamp(1.+dirt,.48,1.38);
	ROUGHNESS = clamp(rough+(fine-.5)*.23,.08,.97);
	METALLIC = metal;
	EMISSION = glow+paint*.055;
}
