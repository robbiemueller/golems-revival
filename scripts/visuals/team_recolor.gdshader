shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool has_normal_tex = false;
uniform vec4 base_albedo : source_color = vec4(1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.25;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.52;

uniform vec4 team_armor_color : source_color = vec4(0.22, 0.59, 1.0, 1.0);
uniform vec4 team_glow_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec3 stone_tint = vec3(1.0, 1.0, 1.0);

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec4 tex_col = has_albedo_tex ? texture(albedo_tex, UV) : base_albedo;
	vec3 rgb = tex_col.rgb;
	vec3 hsv = rgb2hsv(rgb);

	// Detect Cobalt-Blue painted armor (hue ~0.58..0.72, saturated) -> recolor to player armor!
	float is_cobalt = smoothstep(0.55, 0.60, hsv.x) * (1.0 - smoothstep(0.69, 0.75, hsv.x))
		* smoothstep(0.35, 0.55, hsv.y) * smoothstep(0.14, 0.28, hsv.z);

	// Detect bright Cyan energy cores/blades/joints (hue ~0.46..0.57, saturated & bright) -> glowing team plasma!
	float is_cyan = smoothstep(0.45, 0.50, hsv.x) * (1.0 - smoothstep(0.56, 0.60, hsv.x))
		* smoothstep(0.40, 0.60, hsv.y) * smoothstep(0.42, 0.68, hsv.z);

	// Preserve Tripo's painterly AO & stone/bronze bevel luminance!
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	vec3 recolored_armor = team_armor_color.rgb * mix(0.42, 1.48, clamp(luma * 1.45, 0.0, 1.0));
	vec3 recolored_glow = mix(team_glow_color.rgb, vec3(1.0), 0.28);

	vec3 base_stone = clamp(rgb * stone_tint, vec3(0.0), vec3(1.0));
	vec3 final_albedo = mix(base_stone, recolored_armor, is_cobalt);
	final_albedo = mix(final_albedo, recolored_glow, is_cyan);

	ALBEDO = final_albedo;
	METALLIC = metallic_val;
	ROUGHNESS = roughness_val;
	if (has_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	EMISSION = team_glow_color.rgb * (is_cyan * 2.2) + team_armor_color.rgb * (is_cobalt * 0.22);
}
