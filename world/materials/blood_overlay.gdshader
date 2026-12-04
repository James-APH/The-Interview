shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float blood_amount : hint_range(0.0, 1.0) = 0.85;
uniform float puddle_scale = 0.8;
uniform float macro_scale = 0.08;
uniform float macro_strength : hint_range(0.0, 1.0) = 0.65;
uniform float puddle_softness : hint_range(0.01, 0.25) = 0.04;
uniform float rim_sharpness : hint_range(0.005, 0.1) = 0.015;
uniform float puddle_rim_depth : hint_range(0.0, 5.0) = 2.8;
uniform float liquid_leveling : hint_range(0.0, 1.0) = 0.92; // Flattens concrete bumps under the pool

// Blood Material Properties
uniform vec3 fresh_blood_color : source_color = vec3(0.22, 0.01, 0.01);
uniform vec3 deep_blood_color : source_color = vec3(0.05, 0.002, 0.002);
uniform float blood_roughness : hint_range(0.02, 0.4) = 0.08;
uniform float blood_specular : hint_range(0.01, 1.0) = 0.7;
uniform float blood_opacity : hint_range(0.1, 1.0) = 0.94;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D macro_noise_tex : repeat_enable, filter_linear;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

vec2 rotate_uv(vec2 uv, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c)) * uv;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float up_mask = smoothstep(0.65, 0.95, v_world_norm.y);

	vec2 base_uv = v_world_pos.xz * puddle_scale;
	float n1 = texture(noise_tex, base_uv * 0.25).r;
	float n2 = texture(noise_tex, rotate_uv(base_uv * 1.1, 0.785)).r;
	float base_noise = mix(n1, n2, 0.3);

	vec2 macro_uv = rotate_uv(v_world_pos.xz * macro_scale, 0.5);
	float macro_n = texture(macro_noise_tex, macro_uv).r;
	float combined = mix(base_noise, base_noise * macro_n * 1.6, macro_strength);

	float edge_center = 0.54;
	// Outer thin stain border vs. inner thick liquid pool
	float stain_mask = smoothstep(edge_center - 0.06, edge_center - 0.01, combined) * up_mask * blood_amount;
	float pool_mask = smoothstep(edge_center - 0.01, edge_center + 0.02, combined) * up_mask * blood_amount;

	// Viscous meniscus rim right where the thick liquid starts
	vec2 rim_grad = vec2(dFdx(pool_mask), dFdy(pool_mask)) * 4.5;
	rim_grad *= (1.0 - smoothstep(0.85, 0.98, pool_mask));
	NORMAL = normalize(NORMAL + vec3(-rim_grad.x, -rim_grad.y, 0.0));

	// Thin edge is deep crimson; thick center is near-black so reflections dominate
	ALBEDO = mix(vec3(0.09, 0.003, 0.003), vec3(0.012, 0.0005, 0.0005), pool_mask);

	// Semi-transparent stained rim (0.55) -> fully opaque thick pool (0.98)
	ALPHA = mix(stain_mask * 0.55, 0.98, pool_mask);

	// Rougher damp stain on the edge -> mirror-smooth wet liquid in the pool
	ROUGHNESS = mix(0.35, 0.03, pool_mask);
	METALLIC = 0.0;
	SPECULAR = 1.0;
	CLEARCOAT = pool_mask;
	CLEARCOAT_ROUGHNESS = 0.02;
}