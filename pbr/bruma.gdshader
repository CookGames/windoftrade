shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Bancos de niebla baja que se deshacen y avanzan con el viento.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.93,0.95,0.93);
uniform float force = 0.21;
varying vec3 place;
void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float soft = clamp(1.0-length(UV-0.5)*2.0,0.0,1.0);
	float a = texture(noise,place.xz*0.021+TIME*vec2(0.008,0.004)).r;
	float b = texture(noise,place.xz*0.052-TIME*vec2(0.006,0.011)).r;
	ALBEDO = color;
	ALPHA = smoothstep(0.0,0.5,soft)*smoothstep(0.34,0.8,a*0.62+b*0.45)*force;
}
