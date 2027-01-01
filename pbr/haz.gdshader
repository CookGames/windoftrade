shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rayo de sol en el aire. Se usa también donde no hay niebla volumétrica.
uniform vec3 color : source_color = vec3(1.0,0.86,0.58);
uniform float force = 0.34;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x*0.37+MODEL_MATRIX[3].z*0.53;
}
void fragment() {
	float side = smoothstep(0.0,0.5,UV.x)*smoothstep(1.0,0.5,UV.x);
	float tall = smoothstep(0.0,0.25,UV.y)*smoothstep(1.0,0.35,UV.y);
	// Vetas de luz y polvo que cruzan el rayo.
	float streak = smoothstep(0.25,0.75,texture(noise,vec2(UV.x*0.34+seed+TIME*0.006,0.3+UV.y*0.03)).r)*1.25;
	streak *= 0.65+0.6*texture(noise,vec2(UV.x*0.2+seed,UV.y*0.5-TIME*0.02)).r;
	float breath = 0.65+0.35*sin(TIME*0.35+seed);
	ALBEDO = color;
	ALPHA = side*tall*streak*breath*force;
}
