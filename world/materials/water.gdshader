shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform sampler2D waves_hmap : filter_linear_mipmap, repeat_enable;
uniform sampler2D med_ripples_1 : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D med_ripples_2 : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tiny_ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : source_color, filter_linear_mipmap, repeat_enable;

global uniform vec3 wind_velocity;

// Horizon Mist
uniform vec4 horizon_mist_color : source_color = vec4(0.08, 0.12, 0.14, 1.0);
uniform float horizon_fade_start : hint_range(10.0, 150.0) = 35.0;
uniform float horizon_fade_end : hint_range(20.0, 300.0) = 110.0;

// Stormy Ocean Colors
uniform vec4 shallow_color : source_color = vec4(0.04, 0.09, 0.1, 1.0);
uniform vec4 deep_color : source_color = vec4(0.004, 0.008, 0.012, 1.0);
uniform vec4 crest_sss_color : source_color = vec4(0.12, 0.22, 0.24, 1.0);
uniform float crest_sss_strength : hint_range(0.0, 3.0) = 1.1;
uniform vec4 sky_reflect_color : source_color = vec4(0.14, 0.21, 0.26, 1.0);
uniform float sky_reflect_strength : hint_range(0.0, 2.0) = 0.85;
uniform float depth_fade_distance : hint_range(0.1, 15.0) = 3.5;
uniform float refraction_strength : hint_range(0.0, 0.2) = 0.025;

// Storm Swell & Chop Settings
uniform float wave_scale = 0.012;
uniform float wave_height : hint_range(0.0, 2.0) = 0.75;
uniform float wave_steepness : hint_range(0.05,2) = 0.42;
uniform float wave_speed = 0.06;
uniform float chop_strength : hint_range(0.0, 0.5) = 0.12;

uniform float cross_swell_angle : hint_range(-90.0, 90.0) = 42.0;
uniform vec2 wave_direction = vec2(0.0, 1.0); // (0, 1) rolls toward +Z
uniform float wind_steer_amount : hint_range(0.0, 1.0) = 0.25;
uniform vec3 harbor_center = vec3(0.0, 0.0, 0.0); // Set to your dock's world XZ position
uniform float calm_radius : hint_range(0.0, 100.0) = 15.0;
uniform float storm_radius : hint_range(1.0, 200.0) = 55.0;
uniform float harbor_min_wave_scale : hint_range(0.0, 1.0) = 0.15;

// Detail Ripples
uniform float ripple_scale = 0.35;
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.65;
uniform float wind_line_stretch : hint_range(0.1, 12.0) = 6.5;
uniform float wind_line_strength : hint_range(0.0, 10.0) = 0.85;
uniform float wind_line_highlight : hint_range(0.0, 1.0) = 0.28; // Controls how much light the wind lines catch

// Storm Foam & Wind Streaks
uniform vec4 foam_color : source_color = vec4(0.55, 0.62, 0.66, 1.0);
uniform float contact_foam_distance : hint_range(0.05, 6.0) = 0.55;
uniform float crest_foam_threshold : hint_range(0.0, 1.0) = 0.52;
uniform float foam_scale = 0.3;

varying vec3 v_world_pos;
varying float v_crest_factor;

vec3 gerstner_wave(vec2 pos, vec2 dir, float steepness, float wavelength, float speed, float time) {
	float k = 6.2831853 / wavelength;
	float c = sqrt(9.8 / k) * speed;
	vec2 d = normalize(dir);
	float f = k * (dot(d, pos) - c * time);
	float a = steepness / k;

	return vec3(
		d.x * (a * cos(f)),
		a * sin(f),
		d.y * (a * cos(f))
	);
}

vec2 rotate_vec2(vec2 v, float deg) {
	float rad = radians(deg);
	float c = cos(rad);
	float s = sin(rad);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

vec3 evaluate_storm_ocean(vec2 world_xz, vec2 wind_dir, float time) {
	vec3 disp = vec3(0.0);
	// Shorter base_len (9.0 instead of 16.0) shortens wavelengths and sharpens wave peaks
	float base_len = 9.0 / max(wave_scale * 100.0, 0.1);
	float spd = wave_speed * 20.0;

	// Split primary swells into two balanced, opposing angles so they intersect instead of forming straight lines
	vec2 dir_a = rotate_vec2(wind_dir, cross_swell_angle * 0.65);
	vec2 dir_b = rotate_vec2(wind_dir, -cross_swell_angle * 0.85);
	vec2 dir_c = rotate_vec2(wind_dir, 72.0);
	vec2 dir_d = rotate_vec2(wind_dir, -64.0);

	// Balanced intersecting swells (breaks up parallel wave lines into chaotic peaks)
	disp += gerstner_wave(world_xz, dir_a, wave_steepness * 0.36 * wave_height, base_len * 1.05, spd * 1.0, time);
	disp += gerstner_wave(world_xz, dir_b, wave_steepness * 0.34 * wave_height, base_len * 0.90, spd * 1.12, time);
	disp += gerstner_wave(world_xz, dir_c, wave_steepness * 0.24 * wave_height, base_len * 0.58, spd * 1.32, time);
	disp += gerstner_wave(world_xz, dir_d, chop_strength * 0.55 * wave_height, base_len * 0.36, spd * 1.55, time);

	return disp;
}

vec2 get_wave_dir() {
	vec2 base_dir = length(wave_direction) > 0.01 ? normalize(wave_direction) : vec2(0.0, 1.0);
	vec2 wind_dir = length(wind_velocity.xz) > 0.01 ? normalize(wind_velocity.xz) : base_dir;
	return normalize(mix(base_dir, wind_dir, wind_steer_amount));
}

float get_harbor_damping(vec2 world_xz) {
	float dist = distance(world_xz, harbor_center.xz);
	float t = smoothstep(calm_radius, storm_radius, dist);
	return mix(harbor_min_wave_scale, 1.0, t);
}

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 dir = get_wave_dir();
	float damp = get_harbor_damping(world_pos.xz);

	// 1. Evaluate storm waves and flatten smoothly near the dock
	vec3 disp = evaluate_storm_ocean(world_pos.xz, dir, TIME) * damp;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(disp, 0.0)).xyz;

	// Track wave peak height for crest foam
	float local_max_h = max(wave_height * damp * 0.30, 0.06);
	v_crest_factor = clamp((disp.y / local_max_h) * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.05, 0.20, damp);

	// 2. Tighter normal sample step (0.35m instead of 0.65m) so wave crests shade sharply
	float eps = 0.35;
	vec3 disp_x = evaluate_storm_ocean(world_pos.xz + vec2(eps, 0.0), dir, TIME) * get_harbor_damping(world_pos.xz + vec2(eps, 0.0));
	vec3 disp_z = evaluate_storm_ocean(world_pos.xz + vec2(0.0, eps), dir, TIME) * get_harbor_damping(world_pos.xz + vec2(0.0, eps));
	vec3 tangent = normalize(vec3(eps, 0.0, 0.0) + (disp_x - disp));
	vec3 bitangent = normalize(vec3(0.0, 0.0, eps) + (disp_z - disp));
	vec3 wave_norm = normalize(cross(bitangent, tangent));
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(wave_norm, 0.0)).xyz);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 unpack_normal_xy(vec2 rg) {
	vec2 xy = rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

void fragment() {
	vec2 wind_dir = get_wave_dir();
	vec2 wind_perp = vec2(-wind_dir.y, wind_dir.x);
	float t = TIME * 0.07;

	// 1. Liquid-Smooth Ripple Normals + Harsh Wind-Whipped Striation Lines
	vec3 n1 = unpack_normal_xy(texture(med_ripples_1, v_world_pos.xz * ripple_scale + wind_dir * t).xy);
	vec3 n2 = unpack_normal_xy(texture(med_ripples_2, v_world_pos.xz * (ripple_scale * 1.4) + wind_perp * (t * 0.7)).xy);
	
	// Base fine ripples
	vec2 streak_uv = vec2(dot(v_world_pos.xz, wind_dir) * 0.4, dot(v_world_pos.xz, wind_perp) * 1.8) * (ripple_scale * 2.5);
	vec3 n3 = unpack_normal_xy(texture(tiny_ripples, streak_uv - vec2(t * 1.6, 0.0)).xy);

// Extra unstretched intersecting ripple layer with stronger organic warp
	vec2 ripple_warp = (n1.xy + n2.xy) * 0.14;
	vec2 extra_ripple_uv = rotate_vec2(v_world_pos.xz, 32.0) * (ripple_scale * wind_line_stretch) - wind_perp * (t * 1.4);
	vec3 n_extra = unpack_normal_xy(texture(med_ripples_1, extra_ripple_uv + ripple_warp).xy);
	vec2 sharp_lines = n_extra.xy * wind_line_strength;

	// Large-scale wind gust breakup mask (prevents repeating grid lines across the ocean)
	float gust_mask_a = texture(waves_hmap, v_world_pos.xz * 0.025 + wind_dir * (t * 0.35)).r;
	float gust_mask_b = texture(waves_hmap, rotate_vec2(v_world_pos.xz, 47.0) * 0.06 - wind_perp * (t * 0.25)).g;
	float wind_patch = smoothstep(0.28, 0.68, gust_mask_a * 0.6 + gust_mask_b * 0.4);

	// Negative divergence isolates ONLY outward-pointing ridges, masked into organic patches
	float ridge_curvature = -(dFdx(n_extra.x) + dFdy(n_extra.y));
	float wind_line_mask = smoothstep(0.01, 0.08, ridge_curvature) * wind_patch * clamp(wind_line_strength, 0.0, 2.0);

	vec2 hmap_uv = v_world_pos.xz * (wave_scale * 3.5) + wind_dir * (t * 0.5);
	float h_c = texture(waves_hmap, hmap_uv).r;
	float h_u = texture(waves_hmap, hmap_uv + vec2(0.02, 0.0)).r;
	float h_v = texture(waves_hmap, hmap_uv + vec2(0.0, 0.02)).r;
	vec2 chop_slope = vec2(h_c - h_u, h_c - h_v) * (chop_strength * 3.5);

	vec2 combined_xy = (n1.xy * 0.7 + n2.xy * 0.6 + n3.xy * 0.25 + sharp_lines + chop_slope) * ripple_strength;
	if (length(combined_xy) > 0.75) {
		combined_xy = normalize(combined_xy) * 0.75;
	}

	vec3 detail_normal = normalize(vec3(combined_xy, 1.0));
	NORMAL_MAP = detail_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.9;

// 2. Depth & Refraction (prevent above-water dock overhangs from refracting into the water)
	float raw_depth = texture(depth_tex, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	// Signed depth: negative means geometry is IN FRONT of the water (like dock overhangs)
	float signed_depth = VERTEX.z - view_pos.z;
	float water_depth = max(0.0, signed_depth);

	// Only refract pixels that are actually UNDER the water surface
	vec2 refract_offset = detail_normal.xy * refraction_strength * smoothstep(0.0, 0.5, water_depth);
	vec2 refracted_uv = clamp(SCREEN_UV + refract_offset, 0.001, 0.999);
	
	// Sample depth at the refracted UV to verify we didn't accidentally sample an above-water dock plank
	float refracted_raw_depth = texture(depth_tex, refracted_uv).r;
	vec4 refracted_view = INV_PROJECTION_MATRIX * vec4(vec3(refracted_uv * 2.0 - 1.0, refracted_raw_depth), 1.0);
	refracted_view.xyz /= refracted_view.w;
	if (VERTEX.z - refracted_view.z < 0.0) {
		refracted_uv = SCREEN_UV; // Cancel refraction if it hits an above-water object
	}

	vec3 underwater_col = texture(screen_tex, refracted_uv).rgb;
	float depth_blend = 1.0 - exp(-water_depth / depth_fade_distance);
	vec3 water_body = mix(mix(underwater_col, shallow_color.rgb, 0.65), deep_color.rgb, depth_blend);

	// 3. Smooth Liquid Fresnel (keeps dark foreground water readable)
	vec3 perturbed_norm = normalize(NORMAL + vec3(detail_normal.x * 0.25, 0.0, detail_normal.y * 0.25));
	float fresnel = mix(0.05, 1.0, pow(1.0 - clamp(dot(perturbed_norm, VIEW), 0.0, 1.0), 2.5));
	water_body = mix(water_body, sky_reflect_color.rgb, fresnel * sky_reflect_strength);

	// Subsurface Scattering (SSS) on wave crests
	float crest_glow = pow(v_crest_factor, 2.2) * fresnel * crest_sss_strength;
	water_body += crest_sss_color.rgb * crest_glow;

	// Lighten the sharp wind-whipped striation lines so they read across dark wave slopes
	vec3 wind_line_tint = vec3(0.42, 0.52, 0.56);
	water_body = mix(water_body, wind_line_tint, clamp(wind_line_mask * wind_line_highlight, 0.0, 0.85));

// 4. Selective, Broken-Up Storm Foam + Soft Piling Contact Foam
	vec2 warp = detail_normal.xy * 0.25;
	float breakup = smoothstep(0.32, 0.72, texture(foam_tex, v_world_pos.xz * (foam_scale * 0.18) + wind_dir * (t * 0.25)).r);

	vec2 wind_streak_uv = vec2(
		dot(v_world_pos.xz, wind_dir) * 0.28,
		dot(v_world_pos.xz, wind_perp) * 1.5
	) * foam_scale;

	float streak_tex = textureLod(foam_tex, wind_streak_uv + vec2(t * 0.65, 0.0) + warp, -1.0).r;
	float lacy_veins = textureLod(foam_tex, v_world_pos.xz * (foam_scale * 2.0) - wind_perp * (t * 0.3) - warp, -0.5).r;
	float foam_pattern = clamp(streak_tex * 0.65 + lacy_veins * 0.45, 0.0, 1.0);

	// Soft, feathered shoreline/piling contact foam (fades both at 0.0m and at contact_foam_distance)
	float raw_contact = 1.0 - smoothstep(0.0, contact_foam_distance, water_depth);
	float contact_mask = pow(raw_contact, 1.8) * smoothstep(0.3, 0.85, foam_pattern) * 0.75;

	float ridge_mask = smoothstep(crest_foam_threshold + 0.06, crest_foam_threshold + 0.22, v_crest_factor) * breakup;
	float crest_foam = ridge_mask * smoothstep(0.45, 0.9, foam_pattern) * 0.85;
	float slope_veins = smoothstep(0.75, 0.98, lacy_veins) * smoothstep(0.5, 0.75, v_crest_factor) * breakup * 0.22;

	float total_foam = clamp(contact_mask + crest_foam + slope_veins, 0.0, 1.0);
	vec3 natural_foam_col = mix(foam_color.rgb, vec3(0.58, 0.66, 0.72), ridge_mask * 0.4);

	// 5. Blend water body into horizon mist FIRST, then let distant whitecaps punch partially through the mist
	float cam_dist = length(v_world_pos.xz - CAMERA_POSITION_WORLD.xz);
	float mist_factor = smoothstep(horizon_fade_start, horizon_fade_end, cam_dist);
	
	vec3 misty_water = mix(water_body, horizon_mist_color.rgb, mist_factor);
	// Foam fades at half the rate of the dark water so distant whitecaps remain visible further out
	float distant_foam_visibility = total_foam * (1.0 - mist_factor * 0.55);
	vec3 final_col = mix(misty_water, natural_foam_col, distant_foam_visibility);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.28, 0.86, max(distant_foam_visibility, mist_factor * 0.7));
	METALLIC = 0.0;
	SPECULAR = mix(0.05, 0.02, max(distant_foam_visibility, mist_factor));
}