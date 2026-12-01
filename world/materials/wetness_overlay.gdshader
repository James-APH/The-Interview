shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float wall_wetness : hint_range(0.0, 1.5) = 0.85;
uniform float wall_roughness : hint_range(0.05, 0.6) = 0.18;

uniform float wetness : hint_range(0.0, 1.0) = 0.85;
uniform float puddle_scale = 0.8;
uniform float macro_scale = 0.08;
uniform float macro_strength : hint_range(0.0, 1.0) = 0.65;
uniform float puddle_softness : hint_range(0.01, 0.25) = 0.08;
uniform float rim_sharpness : hint_range(0.005, 0.1) = 0.02;
uniform float puddle_rim_depth : hint_range(0.0, 5.0) = 2.0;

uniform float damp_roughness : hint_range(0.1, 0.8) = 0.36;
uniform float water_roughness : hint_range(0.02, 0.3) = 0.08;
uniform float water_specular : hint_range(0.01, 1.0) = 0.55;

// Rain Ripple Atlas Uniforms
uniform sampler2D ripple_atlas : hint_normal, repeat_enable, filter_linear_mipmap;
uniform ivec2 atlas_grid = ivec2(8, 8);
uniform float ripple_fps = 24.0;
uniform float ripple_scale = 1.5;
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.6;
uniform float ripple_visibility : hint_range(0.0, 2.0) = 0.25;

// Indoor Dry Zones: vec4(min_x, min_z, max_x, max_z)
uniform vec4 building_1 = vec4(15.0, 10.0, 33.0, 38.0);
uniform vec4 building_2 = vec4(18.0, 0.0, 31.0, 10.0);
uniform vec4 building_3 = vec4(-24.6, -14.0, 31.0, 0.0);
uniform vec4 building_4 = vec4(-42.0, 8.0, -25.0, 42.0);
uniform float doorway_fade : hint_range(0.05, 3.0) = 0.8; // Soft dampness bleed at doorways
uniform float roof_cutoff_y = 2.5; // Surfaces above this Y height (roofs) stay wet

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D macro_noise_tex : repeat_enable, filter_linear;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

vec2 rotate_uv(vec2 uv, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c)) * uv;
}

// Returns 0.0 inside the box, 1.0 outside, with a smooth fade at the edges
float get_box_dry_mask(vec2 pos, vec4 box, float fade) {
	if (box.x == box.z && box.y == box.w) return 1.0;
	vec2 d = max(box.xy - pos, pos - box.zw);
	float dist = max(d.x, d.y);
	return smoothstep(-fade, fade, dist);
}

vec2 sample_ripple_atlas(vec2 world_xz, float time_offset) {
	vec2 grid = vec2(atlas_grid);
	float total_frames = grid.x * grid.y;
	float frame = floor(mod((TIME + time_offset) * ripple_fps, total_frames));

	float col = mod(frame, grid.x);
	float row = floor(frame / grid.x);

	// Tile UVs inside the current frame's cell
	vec2 cell_uv = fract(world_xz);
	vec2 atlas_uv = (vec2(col, row) + clamp(cell_uv, 0.015, 0.985)) / grid;

	// Use textureGrad with zero derivatives to prevent mipmap bleeding across fract() seams
	vec3 n = textureGrad(ripple_atlas, atlas_uv, vec2(0.0), vec2(0.0)).xyz * 2.0 - 1.0;
	return n.xy;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float up_mask = smoothstep(0.65, 0.95, v_world_norm.y);
	float wall_mask = 1.0 - up_mask; // 1.0 on vertical walls, 0.0 on flat floors

	// Combine all 4 building footprints (0.0 = indoors, 1.0 = outdoors)
	float m1 = get_box_dry_mask(v_world_pos.xz, building_1, doorway_fade);
	float m2 = get_box_dry_mask(v_world_pos.xz, building_2, doorway_fade);
	float m3 = get_box_dry_mask(v_world_pos.xz, building_3, doorway_fade);
	float m4 = get_box_dry_mask(v_world_pos.xz, building_4, doorway_fade);
	float outdoor_mask = min(min(m1, m2), min(m3, m4));

	// Keep roofs above roof_cutoff_y wet even when inside building XZ bounds
	float is_roof = smoothstep(roof_cutoff_y - 0.3, roof_cutoff_y + 0.3, v_world_pos.y);
	outdoor_mask = max(outdoor_mask, is_roof);

	float effective_wetness = wetness * outdoor_mask;

	vec2 base_uv = v_world_pos.xz * puddle_scale;
	float n1 = texture(noise_tex, base_uv * 0.25).r;
	float n2 = texture(noise_tex, rotate_uv(base_uv * 1.1, 0.785)).r;
	float base_noise = mix(n1, n2, 0.3);

	vec2 macro_uv = rotate_uv(v_world_pos.xz * macro_scale, 0.5);
	float macro_n = texture(macro_noise_tex, macro_uv).r;
	float combined = mix(base_noise, base_noise * macro_n * 1.6, macro_strength);

	// Vertical rain-streak noise stretched along Y so walls have organic wet/dry patches
	vec2 wall_uv = vec2((v_world_pos.x + v_world_pos.z) * 0.4, v_world_pos.y * 0.12);
	float wall_streaks = texture(noise_tex, wall_uv).r;
	float wall_damp = smoothstep(0.25, 0.75, mix(macro_n, wall_streaks, 0.6)) * wall_mask * wall_wetness * effective_wetness;

	float edge_center = 0.54;
	float puddle = smoothstep(edge_center - puddle_softness, edge_center + puddle_softness, combined) * up_mask * effective_wetness;
	float water_edge = smoothstep(edge_center - rim_sharpness, edge_center + rim_sharpness, combined) * up_mask * effective_wetness;

	// Inset normal rim along the shoreline
	vec2 rim_grad = vec2(dFdx(water_edge), dFdy(water_edge)) * puddle_rim_depth;
	rim_grad *= (1.0 - smoothstep(0.85, 0.98, water_edge));

	// Two staggered ripple layers so impacts overlap organically
	vec2 r1 = sample_ripple_atlas(v_world_pos.xz * ripple_scale, 0.0);
	vec2 r2 = sample_ripple_atlas(rotate_uv(v_world_pos.xz * ripple_scale * 1.37, 1.1) + vec2(0.37, 0.71), 1.35);
	vec2 raw_ripple = (r1 + r2);
	vec2 ripple_xy = raw_ripple * ripple_strength * water_edge;

	// Combine shoreline rim and interior rain ripples into view-space NORMAL
	NORMAL = normalize(NORMAL + vec3(-rim_grad.x + ripple_xy.x, -rim_grad.y + ripple_xy.y, 0.0));

	// Measure the steepness of the ripple rings so they catch ambient light in dark zones
	float ripple_ring = clamp(length(raw_ripple) * 1.5, 0.0, 1.0) * water_edge;

	// Add a faint cool highlight to the ripple crests so they read in shadow
	vec3 base_water_color = vec3(0.015, 0.02, 0.025);
	vec3 ripple_tint = vec3(0.08, 0.10, 0.12);
	ALBEDO = mix(base_water_color, ripple_tint, ripple_ring * ripple_visibility);

	// Darken both floor dampness and vertical wall dampness
	float floor_damp = mix(0.22, 0.22 * macro_n, macro_strength * 0.5) * effective_wetness * up_mask;
	float base_alpha = max(floor_damp, wall_damp * 0.45);
	ALPHA = mix(base_alpha, 0.68, puddle) + (ripple_ring * ripple_visibility * 0.15);

	// Glossy wet sheen on vertical walls -> mirror-like water inside floor puddles
	float surface_roughness = mix(damp_roughness, wall_roughness, wall_damp);
	ROUGHNESS = mix(surface_roughness, water_roughness, water_edge);
	METALLIC = 0.0;
	SPECULAR = mix(mix(0.18, 0.32, wall_damp), water_specular, water_edge);
}