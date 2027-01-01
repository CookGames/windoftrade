shader_type spatial;
render_mode world_vertex_coords;
// Copas de los árboles: el viento las mece y el ruido les da hojas y huecos.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 place;
void vertex() {
	place = VERTEX;
	float lift = clamp((VERTEX.y-0.8)*0.22,0.0,1.3);
	float gust = sin(TIME*1.1+VERTEX.x*0.21+VERTEX.z*0.17)+0.4*sin(TIME*2.7+VERTEX.x*0.9);
	VERTEX.xz += vec2(0.085,0.05)*gust*lift;
}
// Dos proyecciones: una sola deja vetas en las caras inclinadas.
float leafy(vec3 p) {
	return (texture(noise,p.xy*0.5+p.z*0.11).r+texture(noise,p.zy*0.5+0.37+p.x*0.11).r)*0.5;
}
void fragment() {
	float fine = leafy(place);
	float large = texture(noise,place.xz*0.045+place.y*0.03).r;
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	vec3 tone = tint*mix(0.42,1.62,smoothstep(0.34,0.66,fine))*mix(vec3(0.78,0.92,0.9),vec3(1.24,1.1,0.82),large);
	ALBEDO = OUTPUT_IS_SRGB ? pow(tone,vec3(1.0/2.2)) : tone;
	// Relieve a partir de la pendiente del ruido.
	float dx = leafy(place+vec3(0.03,0.0,0.0))-fine;
	float dy = leafy(place+vec3(0.0,0.03,0.0))-fine;
	NORMAL = normalize(NORMAL-vec3(dx,dy,0.0)*5.0);
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
