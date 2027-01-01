shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Matas de hierba instanciadas: se mecen con el viento y se apartan del jugador.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hero;
varying float tall;
void vertex() {
	tall = UV.y;
	float gust = textureLod(noise,VERTEX.xz*0.018+TIME*vec2(0.045,0.03),0.0).r-0.35;
	vec2 push = VERTEX.xz-hero.xz;
	float near = 1.0-smoothstep(0.25,1.15,length(push));
	VERTEX.xz += (vec2(0.42,0.24)*gust+normalize(push+vec2(0.001))*near*0.4)*tall*tall;
	VERTEX.y -= near*tall*0.16;
	// Igual luz que el suelo, sin caras oscuras.
	NORMAL = vec3(0.0,1.0,0.0);
}
void fragment() {
	vec3 tone = pow(COLOR.rgb,vec3(2.2))*mix(0.5,1.4,tall);
	ALBEDO = OUTPUT_IS_SRGB ? pow(tone,vec3(1.0/2.2)) : tone;
	NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
