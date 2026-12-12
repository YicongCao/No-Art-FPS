shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 sky_tint : source_color;
uniform vec3 lamp_tint : source_color;
uniform bool humid;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,NORMAL);
	float rim = pow(1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
	vec2 surface = vec2(world.x + world.z,world.y + world.z * .17);
	float film = texture(detail_noise,surface * vec2(.72,.065)).r;
	float moisture = humid ? smoothstep(.48,.79,film) : 0.;
	float sky = smoothstep(-.24,.67,ray.y + .055 * film);
	vec2 ceiling = world.xz + ray.xz * (max(1.,4.7 - world.y) / max(.09,ray.y));
	vec2 panel = abs(fract(ceiling / vec2(4.8,3.2)) - .5);
	vec2 width = min(fwidth(ceiling) / vec2(4.8,3.2),vec2(.28));
	vec2 strip = 1. - smoothstep(vec2(.19,.018),vec2(.22,.036) + width,panel);
	float light = strip.x * strip.y * smoothstep(.12,.38,ray.y) * (1. - smoothstep(.035,.19,width.y));
	float gleam = pow(max(0.,dot(ray,vec3(.602,.683,-.413))),48.);
	vec3 tint = mix(vec3(.047,.16,.19),sky_tint,sky * .84);
	ALBEDO = mix(tint,vec3(.57,.8,.76),moisture * .42) + lamp_tint * (light * .88 + gleam);
	ALPHA = clamp(.078 + .092 * sky + .36 * rim + .075 * moisture + .16 * light + .21 * gleam,0.,.55);
}
