//This is just a basic shader to blur the background
//I cant take credit for this one, it was found online
shader_type canvas_item;

uniform float blur_amount : hint_range(0.0, 5.0) = 2.0;
uniform float darken_amount : hint_range(0.0, 1.0) = 0.2;

uniform sampler2D screen_texture :
    hint_screen_texture, filter_linear_mipmap;

void fragment() {
    vec4 blurred = textureLod(
        screen_texture,
        SCREEN_UV,
        blur_amount
    );

    blurred.rgb *= 1.0 - darken_amount;
    COLOR = blurred;
}
