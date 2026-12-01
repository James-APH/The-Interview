shader_type fog;

uniform sampler3D noise_tex : repeat_enable, filter_linear;
uniform float density : hint_range(0.0, 5.0) = 1.2;
uniform vec3 albedo : source_color = vec3(0.35, 0.42, 0.5);
uniform vec3 emission : source_color = vec3(0.02, 0.03, 0.04);

// Controls contrast, sharpness & tiling of wisps
uniform float noise_scale = 0.08;
uniform float noise_contrast : hint_range(0.1, 5.0) = 1.5;
uniform float wisp_threshold : hint_range(0.0, 0.95) = 0.45;
uniform float wisp_sharpness : hint_range(0.01, 1.0) = 0.12;
uniform float height_falloff : hint_range(0.0, 5.0) = 1.5;
uniform vec3 wind_velocity = vec3(0.04, 0.005, 0.02);

// Carves clear air out of WorldEnvironment global fog where texture is black
uniform float clear_background_fog : hint_range(0.0, 2.0) = 0.0;

void fog() {
	// 1. Sample 3D noise in world space
	vec3 uvw = WORLD_POSITION * noise_scale + (wind_velocity * TIME);
	float n = texture(noise_tex, uvw).r;
	
	// Add a second smaller octave for ragged edges
	float detail = texture(noise_tex, uvw * 2.3 - (wind_velocity * TIME * 0.5)).r;
	n = mix(n, detail, 0.35);
	
	// 2. Apply contrast around the midpoint (0.5) and clamp to 0..1
	n = clamp((n - 0.5) * noise_contrast + 0.5, 0.0, 1.0);
	
	// 3. Carve sharp wisps (values below wisp_threshold become 0.0)
	float wisp = smoothstep(wisp_threshold, min(wisp_threshold + wisp_sharpness, 1.0), n);
	
	// 4. Softly fade box edges (UVW is 0..1 inside the FogVolume bounds)
	vec3 edge_dist = min(UVW, 1.0 - UVW);
	float edge_fade = smoothstep(0.0, 0.15, min(edge_dist.x, min(edge_dist.y, edge_dist.z)));
	
	// 5. Keep fog hugged low to the ground/water
	float height_fade = pow(clamp(1.0 - UVW.y, 0.0, 1.0), height_falloff);
	
	float mask = wisp * edge_fade * height_fade;
	
	// Subtract background fog in black areas if clear_background_fog > 0
	float negative_cutout = (1.0 - wisp) * edge_fade * height_fade * clear_background_fog;
	
	DENSITY = (density * mask) - negative_cutout;
	ALBEDO = albedo;
	EMISSION = emission * mask;
}