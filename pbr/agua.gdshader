shader_type spatial;
render_mode world_vertex_coords;
// Mar con oleaje: refleja el cielo, los destellos del sol y, cerca de la costa,
// la escena vista por la cámara espejo (reflejo plano).

uniform vec3 deep : source_color = vec3(0.04,0.27,0.36);
uniform vec3 shallow : source_color = vec3(0.14,0.52,0.58);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;
uniform float mirroring = 0.0;
// Brillo propio del agua: baja de noche.
uniform float dim = 1.0;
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
	float a = texture(noise,p*0.061+TIME*vec2(0.011,0.007)).r;
	float b = texture(noise,p*0.143-TIME*vec2(0.009,0.014)).r;
	slope += (vec2(a,b)-0.5)*1.3;
	vec3 normal = normalize(vec3(-slope.x*0.3,1.0,-slope.y*0.3));
	NORMAL = normalize((VIEW_MATRIX*vec4(normal,0.0)).xyz);
	float crest = 0.5+0.5*sin(bend.x*0.33+bend.y*0.21+TIME*0.4);
	vec3 water = mix(deep,shallow,0.2+0.3*crest+0.2*slope.x+0.3*a);
	// La cámara espejo ve la escena con izquierda y derecha cambiadas.
	vec2 look = vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+slope*vec2(0.0045,0.007);
	vec3 image = texture(mirror,look).rgb;
	float share = 0.5*mirroring;
	ALBEDO = water*(1.0-share);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	METALLIC = 0.35;
	// Brillo de las crestas y espuma rota por el ruido.
	float glint = smoothstep(0.62,0.95,slope.x*0.7+slope.y*0.55);
	float foam = smoothstep(0.018,0.0,abs(a-b*0.5-0.27))*smoothstep(0.5,0.7,b);
	EMISSION = vec3(0.55,0.72,0.74)*(glint*0.4+foam*0.35)*dim+image*share;
}
