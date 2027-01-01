shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rayo de sol en el aire. Se usa también donde no hay niebla volumétrica.
uniform vec3 color : source_color = vec3(1.0,0.86,0.58);
uniform float force = 0.3;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x*0.37+MODEL_MATRIX[3].z*0.53;
}
void fragment() {
	float side = smoothstep(0.0,0.5,UV.x)*smoothstep(1.0,0.5,UV.x);
	float tall = smoothstep(0.0,0.25,UV.y)*smoothstep(1.0,0.35,UV.y);
	float streak = 0.72+0.28*sin(UV.x*17.0+seed+TIME*0.25)*sin(UV.x*7.0-TIME*0.17+seed);
	float breath = 0.65+0.35*sin(TIME*0.35+seed);
	ALBEDO = color;
	ALPHA = side*tall*streak*breath*force;
}
