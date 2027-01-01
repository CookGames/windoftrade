shader_type spatial;
render_mode blend_mix, depth_draw_never, world_vertex_coords, shadows_disabled;
// Calcomanías sobre el suelo. COLOR.a indica el tipo:
// 0 tierra, 0.2 musgo, 0.4 charco, 0.6 grietas, 0.8 hojas, 1 quemadura.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float fade = 1.0;
// Color y tipo para una marca suelta, sin instancias.
uniform vec4 own = vec4(0.0);
varying vec3 place;
varying flat vec4 data;
void vertex() {
	place = VERTEX;
	data = own.a > 0.0 ? own : COLOR;
	TANGENT = vec3(1.0,0.0,0.0);
	BINORMAL = vec3(0.0,0.0,1.0);
}
void fragment() {
	int type = int(data.a*5.0+0.5);
	float soft = 1.0-length(UV-0.5)*2.0;
	float large = texture(noise,place.xz*0.11).r;
	float fine = texture(noise,place.xz*0.47+0.3).r;
	float body = soft+(large-0.5)*1.1;
	vec3 tone = pow(data.rgb,vec3(2.2));
	float shape = 0.0;
	ROUGHNESS = 0.95;
	SPECULAR = 0.3;
	if (type==0) {
		shape = smoothstep(0.18,0.62,body)*0.55*mix(0.6,1.0,fine);
	} else if (type==1) {
		shape = smoothstep(0.2,0.4,body*mix(0.55,1.25,fine))*0.72;
		tone *= mix(0.6,1.4,fine);
	} else if (type==2) {
		// Charco: borde húmedo y agua lisa que refleja el cielo.
		float water = smoothstep(0.42,0.47,body);
		shape = max(smoothstep(0.2,0.42,body)*0.34,water*0.58);
		tone = mix(tone*0.55,tone,water);
		ROUGHNESS = mix(0.7,0.04,water);
		SPECULAR = mix(0.4,0.9,water);
		METALLIC = water*0.25;
		float wave = sin(place.x*9.0+TIME*1.7)*sin(place.z*8.0-TIME*1.3);
		NORMAL = normalize(NORMAL+vec3(wave*0.015,0.0,0.0));
	} else if (type==3) {
		float vein = abs(texture(noise,place.xz*0.16+0.7).r-0.5);
		shape = (1.0-smoothstep(0.004,0.02,vein))*smoothstep(0.1,0.4,soft)*0.75;
	} else if (type==4) {
		vec2 cell = floor(place.xz*5.5);
		vec2 inside = fract(place.xz*5.5)-0.5;
		float luck = fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);
		float turn = luck*6.283;
		inside = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*inside;
		float leaf = 1.0-smoothstep(0.75,1.0,length(inside*vec2(2.5,5.2)));
		shape = leaf*step(0.45,luck)*smoothstep(0.05,0.3,body)*0.95;
		tone *= mix(vec3(0.6,0.5,0.4),vec3(1.5,1.2,0.7),fract(luck*7.0));
	} else {
		shape = smoothstep(0.1,0.6,body)*0.75;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(tone,vec3(1.0/2.2)) : tone;
	ALPHA = shape*fade;
}
