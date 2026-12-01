shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D splash_tex : source_color, filter_linear;
uniform vec4 splash_color : source_color = vec4(0.65, 0.78, 0.9, 0.45);
uniform ivec2 h_v_frames = ivec2(4, 2);

void vertex() {
	// Calculate current frame (0..7) from particle lifetime (INSTANCE_CUSTOM.y)
	float total_frames = float(h_v_frames.x * h_v_frames.y);
	// Clamp to prevent wrapping back to frame 0 at the exact end of lifetime (1.0)
	float frame = min(floor(INSTANCE_CUSTOM.y * total_frames), total_frames - 1.0);
	
	vec2 frame_size = 1.0 / vec2(h_v_frames);
	vec2 uv_offset = vec2(
		mod(frame, float(h_v_frames.x)),
		floor(frame / float(h_v_frames.x))
	) * frame_size;

	// Modify built-in UV directly in vertex()
	UV = UV * frame_size + uv_offset;

	// Billboard the splash quad toward the camera (Y-axis locked)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[2].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3] + vec4(0.0, 0.55, 0.0, 0.0)
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
}

void fragment() {
	vec4 tex = texture(splash_tex, UV);

	// Combine Red and Green channels from the UDS packed texture into droplet intensity
	float droplet_mask = max(tex.r, tex.g);

	ALBEDO = splash_color.rgb * droplet_mask * splash_color.a;
	ALPHA = droplet_mask * splash_color.a;
}