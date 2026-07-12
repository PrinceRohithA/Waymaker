shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

// The exact RGB colors we used in our PathManager
uniform vec3 walk_color : source_color = vec3(0.0, 0.75, 1.0);      // Blue
uniform vec3 jump_color : source_color = vec3(0.196, 0.804, 0.196); // Green

// How strict the color match needs to be. 
// If your lines turn gray, increase this. If the world stays colored, decrease this.
uniform float tolerance : hint_range(0.0, 1.0) = 0.2;

void fragment() {
    // 1. Get the original color of the game from the screen
    vec4 color = texture(SCREEN_TEXTURE, SCREEN_UV);

    // 2. Calculate what the Black & White version looks like
    float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
    vec3 bw_color = vec3(gray);

    // 3. Check how mathematically close the pixel is to our path colors
    float dist_walk = distance(color.rgb, walk_color);
    float dist_jump = distance(color.rgb, jump_color);

    // 4. If the pixel matches our path or jump colors, keep it colored!
    if (dist_walk < tolerance || dist_jump < tolerance) {
        COLOR = color;
    } else {
        // Otherwise, make it grayscale
        COLOR = vec4(bw_color, color.a);
    }
}