shader_type canvas_item;
// Applied only to the scenery, never the player, enemies or attack effects.
uniform float saturation : hint_range(0.0, 1.0) = 0.3;
uniform vec3 tone = vec3(1.0, 1.0, 1.0);
uniform float exposure : hint_range(0.0, 1.5) = 1.0;
void fragment() {
	vec4 src = COLOR;
	float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(clamp(mix(vec3(lum), src.rgb, saturation) * tone * exposure, vec3(0.0), vec3(1.0)), src.a);
}
