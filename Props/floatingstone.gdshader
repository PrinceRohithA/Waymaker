shader_type spatial;

// Exposed parameters you can tweak in the Inspector
uniform vec3 grass_color : source_color = vec3(0.25, 0.60, 0.20);
uniform vec3 dirt_color : source_color = vec3(0.35, 0.20, 0.10);

// Where the color splits on the Y-axis (0.0 is usually the middle of the mesh)
uniform float split_height = 0.0; 

// How smooth the blend is between the two colors (0.0 = perfectly sharp line)
uniform float blend_softness = 0.1; 

varying float local_y;

void vertex() {
	// Grab the local Y height of every vertex in the 3D model
	// and pass it to the fragment shader
	local_y = -VERTEX.z;
}

void fragment() {
	// Calculate a smooth transition based on the height
	float transition = smoothstep(
		split_height - (blend_softness / 2.0), 
		split_height + (blend_softness / 2.0), 
		local_y
	);
	
	// Mix the dirt and grass colors using our transition value
	ALBEDO = mix(dirt_color, grass_color, transition);
	
	// Optional: Add a slight roughness so it looks like natural ground, not plastic
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
