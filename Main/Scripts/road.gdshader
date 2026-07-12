shader_type spatial;

uniform vec3 asphalt_color : source_color = vec3(0.15, 0.15, 0.15);
uniform vec3 line_color : source_color = vec3(0.85, 0.85, 0.85);

// Line width is now in real 3D meters
uniform float line_width : hint_range(0.0, 2.0) = 0.4; 

// Dash controls are now also in exact meters
uniform bool is_dashed = true;
uniform float dash_length = 3.0;
uniform float dash_gap = 3.0;

varying vec3 local_pos;

void vertex() {
	// Grab the actual 3D vertex data of the mesh instead of the 2D UVs
	local_pos = VERTEX;
}

void fragment() {
	vec3 final_color = asphalt_color;

	// local_pos.x is the left/right axis. 0.0 is the exact center of the mesh.
	if (abs(local_pos.x) < (line_width / 2.0)) {
		
		if (is_dashed) {
			// local_pos.z runs directly down the Z-Axis
			float total_dash = dash_length + dash_gap;
			
			// Using mod() to loop the dashes perfectly along the Z-Axis
			if (mod(local_pos.z, total_dash) < dash_length) {
				final_color = line_color;
			}
		} else {
			final_color = line_color; 
		}
	}

	ALBEDO = final_color;
	
	// Gritty apocalypse road settings
	ROUGHNESS = 0.95; 
	SPECULAR = 0.05;
}