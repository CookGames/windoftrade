shader_type spatial;
render_mode unshaded;
// Superficies que dan luz: ventanas, faroles y fuegos.
uniform float power = 1.6;
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb*pow(power,1.0/2.2) : pow(COLOR.rgb,vec3(2.2))*power;
}
