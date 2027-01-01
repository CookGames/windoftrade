shader_type spatial;
render_mode world_vertex_coords;
// Mar con oleaje: refleja el cielo del entorno y los destellos del sol.

uniform vec3 deep : source_color = vec3(0.04,0.27,0.36);
uniform vec3 shallow : source_color = vec3(0.14,0.52,0.58);
varying vec3 place;

void vertex() {
	place = VERTEX;
	TANGENT = vec3(1.0,0.0,0.0);
	BINORMAL = vec3(0.0,0.0,1.0);
}

vec2 swell(vec2 p, vec2 dir, float scale, float speed) {
	return dir*cos(dot(p,dir)*scale+TIME*speed);
}

void fragment() {
	vec2 p = place.xz;
	vec2 bend = p+1.3*vec2(sin(p.y*0.21+TIME*0.3),cos(p.x*0.17-TIME*0.24));
	vec2 slope = swell(bend,vec2(0.8,0.6),0.9,1.1)*0.5+swell(bend,vec2(-0.45,0.89),1.7,1.5)*0.34
		+swell(bend,vec2(0.97,-0.24),3.1,2.1)*0.24+swell(bend,vec2(0.3,0.95),5.3,2.8)*0.16;
	vec3 normal = normalize(vec3(-slope.x*0.3,1.0,-slope.y*0.3));
	NORMAL = normalize((VIEW_MATRIX*vec4(normal,0.0)).xyz);
	float crest = 0.5+0.5*sin(bend.x*0.33+bend.y*0.21+TIME*0.4);
	ALBEDO = mix(deep,shallow,0.35+0.3*crest+0.2*slope.x);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	METALLIC = 0.35;
	// Brillo de las crestas orientadas al cielo claro.
	float glint = smoothstep(0.62,0.95,slope.x*0.7+slope.y*0.55);
	EMISSION = vec3(0.55,0.72,0.74)*glint*0.45;
}
