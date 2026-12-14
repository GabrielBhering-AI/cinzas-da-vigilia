
shader_type canvas_item;

render_mode unshaded;

uniform sampler2D screen_texture :
	hint_screen_texture,
	repeat_disable,
	filter_linear_mipmap;

uniform float blur_strength :
	hint_range(0.0, 4.0, 0.1) = 1.5;

void fragment() {
	COLOR = textureLod(
		screen_texture,
		SCREEN_UV,
		blur_strength
	);
}
