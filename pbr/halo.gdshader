shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Resplandor alrededor de un farol o un fuego, siempre de cara a la cámara.
uniform vec3 color : source_color = vec3(1.0,0.58,0.2);
uniform float force = 0.62;
void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX*face;
}
void fragment() {
	float d = length(UV-0.5)*2.0;
	float soft = max(0.0,1.0-d);
	ALBEDO = color;
	ALPHA = soft*soft*force*(0.94+0.06*sin(TIME*5.0));
}
