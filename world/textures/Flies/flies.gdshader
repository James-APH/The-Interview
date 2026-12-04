shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_prepass_alpha;

uniform sampler2D fly_texture : source_color, filter_nearest;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.5;
uniform int h_frames = 2;
uniform int v_frames = 2;

void vertex() {
	// 1. Read the velocity-aligned Y axis from MODEL_MATRIX (requires Align Y = true)
	vec3 world_dir = MODEL_MATRIX[1].xyz;
	vec3 view_dir = (VIEW_MATRIX * vec4(world_dir, 0.0)).xyz;
	
	float angle = 0.0;
	if (length(view_dir.xy) > 0.001) {
		angle = atan(view_dir.x, view_dir.y);
	}
	
	// 2. Build 2D rotation matrix around Z
	float c = cos(angle);
	float s = sin(angle);
	mat2 rot = mat2(vec2(c, -s), vec2(s, c));
	
	// 3. Billboard toward camera + apply velocity rotation
	vec3 world_pos = MODEL_MATRIX[3].xyz;
	float scale_x = length(MODEL_MATRIX[0].xyz);
	float scale_y = length(MODEL_MATRIX[1].xyz);
	
	vec2 rotated_vert = rot * (VERTEX.xy * vec2(scale_x, scale_y));
	vec4 view_pos = VIEW_MATRIX * vec4(world_pos, 1.0);
	view_pos.xy += rotated_vert;
	POSITION = PROJECTION_MATRIX * view_pos;
	
	// 4. 2x2 Sprite-sheet animation driven by ParticleProcessMaterial Animation Speed
	float total_frames = float(h_frames * v_frames);
	float frame = floor(mod(INSTANCE_CUSTOM.z * total_frames, total_frames));
	vec2 frame_size = vec2(1.0 / float(h_frames), 1.0 / float(v_frames));
	vec2 offset = vec2(mod(frame, float(h_frames)), floor(frame / float(h_frames))) * frame_size;
	UV = UV * frame_size + offset;
}

void fragment() {
	vec4 tex = texture(fly_texture, UV);
	
	// Cut out the sprite's transparent background cleanly
	if (tex.a < alpha_scissor_threshold) {
		discard;
	}
	
	// Tint with albedo_color + ParticleProcessMaterial Color/Alpha ramps
	ALBEDO = tex.rgb * albedo_color.rgb * COLOR.rgb;
	ALPHA = tex.a * albedo_color.a * COLOR.a;
}