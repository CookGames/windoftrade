shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D diffuse : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform float span;
uniform float strength;
uniform float midpoint;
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
	vec3 base = texture(diffuse,UV).rgb;
	vec3 tint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		tint = pow(tint,vec3(2.2));
		base = pow(base,vec3(1.0/2.2));
	}
	float grain = dot(base,vec3(0.299,0.587,0.114)) - midpoint;
	float value = clamp(0.89 + grain * strength, 0.48, 1.15);
	ALBEDO = tint * (OUTPUT_IS_SRGB ? value : value * value);
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = 0.58;
	ROUGHNESS = texture(rough,UV).r;
	METALLIC = 0.0;
}
