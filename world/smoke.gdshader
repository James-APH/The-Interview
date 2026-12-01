shader_type fog;

uniform sampler3D noise_tex : repeat_enable, filter_linear;
uniform float opacity : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform float density : hint_range(0.0, 5.0, 0.01) = 0.25;
uniform vec3 albedo : source_color = vec3(0.75, 0.78, 0.82);
uniform vec3 emission : source_color = vec3(0.15, 0.17, 0.2);

// Smoke shape, contrast & curling
uniform float noise_scale = 0.45;
uniform float noise_contrast : hint_range(0.1, 5.0) = 1.4;
uniform float curl_strength : hint_range(0.0, 1.0) = 0.2;
uniform float wisp_threshold : hint_range(0.0, 0.95) = 0.62;
uniform float wisp_sharpness : hint_range(0.01, 1.0) = 0.12;
uniform float height_falloff : hint_range(0.0, 5.0) = 1.2;

// Negative Y scrolls smoke upward in world space
uniform vec3 smoke_velocity = vec3(0.03, -0.12, 0.02);

void fog() {
	vec3 uvw = WORLD_POSITION * noise_scale + (smoke_velocity * TIME);
	
	vec3 warp = texture(noise_tex, uvw * 0.5 - (smoke_velocity * TIME * 0.3)).rgb - 0.5;
	vec3 warped_uvw = uvw + warp * curl_strength;
	
	float base_noise = texture(noise_tex, warped_uvw).r;
	float detail = texture(noise_tex, warped_uvw * 2.4 + vec3(0.0, -TIME * 0.08, 0.0)).r;
	float n = mix(base_noise, detail, 0.35);
	
	n = clamp((n - 0.5) * noise_contrast + 0.5, 0.0, 1.0);
	
	float wisp = smoothstep(wisp_threshold, min(wisp_threshold + wisp_sharpness, 1.0), n);
	
	vec3 edge_dist = min(UVW, 1.0 - UVW);
	float edge_fade = smoothstep(0.0, 0.2, min(edge_dist.x, min(edge_dist.y, edge_dist.z)));
	
	float height_fade = pow(clamp(1.0 - UVW.y, 0.0, 1.0), height_falloff);
	
	// Multiply by opacity (0.0 = invisible, 1.0 = full density)
	float final_density = density * opacity * wisp * edge_fade * height_fade;
	
	DENSITY = final_density;
	ALBEDO = albedo;
	EMISSION = emission * final_density;
}