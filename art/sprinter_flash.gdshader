shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 sprite = COLOR;
	sprite.rgb = mix(sprite.rgb, vec3(1.0, 0.95, 0.4), flash_amount);
	COLOR = sprite;
}
