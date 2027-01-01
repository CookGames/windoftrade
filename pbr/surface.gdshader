shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D diffuse : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform float span;
uniform float strength;
// Color medio de la textura, en valores sRGB.
uniform vec3 average;
uniform float depth;
uniform float polish;
uniform bool roofing;

void vertex() {
	// World coordinates keep the texture scale uniform across MultiMesh instances.
	vec3 n = normalize(NORMAL);
	vec3 axis = abs(n.y) > 0.75 || roofing ? vec3(1.,0.,0.) : cross(vec3(0.,1.,0.),n);
	if (abs(dot(normalize(axis),n)) > 0.98) {
		axis = vec3(0.,0.,1.);
	}
	TANGENT = normalize(axis - n * dot(axis,n));
	BINORMAL = normalize(cross(n,TANGENT));
	UV = vec2(dot(VERTEX,TANGENT),dot(VERTEX,BINORMAL)) / span;
}

void fragment() {
	// El color de cada pieza manda; la textura aporta el detalle y algo de matiz.
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	vec3 mean = pow(average,vec3(2.2));
	vec3 base = texture(diffuse,UV).rgb;
	// El modo de compatibilidad entrega las texturas sin convertir.
	if (OUTPUT_IS_SRGB) {
		base = pow(base,vec3(2.2));
	}
	vec3 weights = vec3(0.2126,0.7152,0.0722);
	vec3 gray = vec3(dot(base,weights)/dot(mean,weights));
	vec3 detail = mix(gray,base/mean,0.3);
	vec3 tone = clamp(tint*mix(vec3(1.0),detail,strength),0.0,0.95);
	// Forward+ ilumina en lineal; el modo de compatibilidad, directamente en sRGB.
	ALBEDO = OUTPUT_IS_SRGB ? pow(tone,vec3(1.0/2.2)) : tone;
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = clamp(texture(rough,UV).r*polish,0.05,1.0);
	SPECULAR = 0.5;
}
