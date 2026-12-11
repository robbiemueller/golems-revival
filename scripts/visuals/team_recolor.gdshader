shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_albedo_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool has_normal_tex = false;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_roughness_tex = false;
uniform int roughness_channel = 1; // 0:R 1:G 2:B 3:A
uniform sampler2D metallic_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_metallic_tex = false;
uniform int metallic_channel = 2; // 0:R 1:G 2:B 3:A
uniform sampler2D ao_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_ao_tex = false;
uniform int ao_channel = 0; // 0:R 1:G 2:B 3:A
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_emission_tex = false;
uniform vec4 native_emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float native_emission_energy = 0.0;

uniform vec4 base_albedo : source_color = vec4(1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.25;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.72;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.78;

uniform vec4 team_armor_color : source_color = vec4(0.22, 0.59, 1.0, 1.0);
uniform vec4 team_glow_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec3 stone_tint = vec3(1.0, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.12;
uniform float is_hero_rim : hint_range(0.0, 1.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

float pick_channel(vec4 s, int ch) {
	if (ch == 0) return s.r;
	if (ch == 1) return s.g;
	if (ch == 2) return s.b;
	return s.a;
}

void fragment() {
	vec4 tex_col = has_albedo_tex ? texture(albedo_tex, UV) : base_albedo;
	vec3 rgb = tex_col.rgb;
	vec3 hsv = rgb2hsv(rgb);

	// Detect royal cobalt-blue painted armor plates (hue ~0.56..0.72) -> crisp Blizzard team color!
	float is_cobalt = smoothstep(0.54, 0.59, hsv.x) * (1.0 - smoothstep(0.69, 0.75, hsv.x))
		* smoothstep(0.30, 0.52, hsv.y) * smoothstep(0.12, 0.26, hsv.z);

	// Detect bright cyan starlight cores, visors & plasma blades (hue ~0.46..0.56, saturated & bright)
	float is_cyan = smoothstep(0.45, 0.49, hsv.x) * (1.0 - smoothstep(0.55, 0.59, hsv.x))
		* smoothstep(0.38, 0.58, hsv.y) * smoothstep(0.44, 0.70, hsv.z);

	// Detect warm brushed gold/bronze trim so it gleams authentically as satin metal
	float is_gold = smoothstep(0.06, 0.10, hsv.x) * (1.0 - smoothstep(0.14, 0.19, hsv.x))
		* smoothstep(0.24, 0.44, hsv.y) * smoothstep(0.24, 0.46, hsv.z);

	// Preserve sculpted PBR crevices, scratches, and bevel luminance cleanly on recolored armor
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	vec3 recolored_armor = team_armor_color.rgb * mix(0.30, 1.32, clamp(luma * 1.45, 0.0, 1.0));

	// Blizzard StarCraft II crystal rule: preserve faceted starlight-cyan jewel hues & internal facets
	// while harmonizing only 20% toward team color (prevents glowing flat pink/red crystal blobs!)
	vec3 crystal_hue = mix(rgb, mix(rgb, team_glow_color.rgb, 0.22), is_cyan);
	vec3 crystal_albedo = mix(crystal_hue, vec3(0.88, 0.97, 1.0), 0.14 * clamp(luma, 0.0, 1.0));

	vec3 base_stone = clamp(rgb * stone_tint, vec3(0.0), vec3(1.0));
	vec3 final_albedo = mix(base_stone, recolored_armor, is_cobalt);
	final_albedo = mix(final_albedo, crystal_albedo, is_cyan);

	float rgh_sample = has_roughness_tex ? pick_channel(texture(roughness_tex, UV), roughness_channel) : 1.0;
	float met_sample = has_metallic_tex ? pick_channel(texture(metallic_tex, UV), metallic_channel) : 1.0;
	float ao_sample = has_ao_tex ? pick_channel(texture(ao_tex, UV), ao_channel) : 1.0;

	// Floor roughness to eliminate plastic/wet-clay glare; sharpen brushed bronze & satin painted armor
	float final_rgh = clamp(rgh_sample * roughness_val, 0.24, 0.96);
	final_rgh = mix(final_rgh, clamp(final_rgh * 0.74, 0.24, 0.44), is_gold * 0.72);
	final_rgh = mix(final_rgh, clamp(final_rgh * 0.86, 0.30, 0.56), is_cobalt * 0.55);
	final_rgh = mix(final_rgh, 0.18, is_cyan * 0.65);

	float final_met = clamp(met_sample * metallic_val, 0.0, 1.0);
	final_met = max(final_met, is_gold * 0.74);
	final_met = mix(final_met, clamp(final_met * 0.65 + 0.22, 0.22, 0.55), is_cobalt * 0.45);
	final_met = mix(final_met, 0.05, is_cyan);

	ALBEDO = final_albedo;
	METALLIC = final_met;
	ROUGHNESS = final_rgh;
	AO = mix(1.0, ao_sample, 0.92);
	AO_LIGHT_AFFECT = ao_strength;

	if (has_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 1.15;
	}

	vec3 nat_em = vec3(0.0);
	if (native_emission_energy > 0.001) {
		nat_em = (has_emission_tex ? texture(emission_tex, UV).rgb : vec3(1.0)) * native_emission_color.rgb * native_emission_energy;
	}

	// Crisp Blizzard silhouette rim light (subtle golden-sky kiss on Hero, subtle sky rim on army)
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.4);
	vec3 rim_col = mix(vec3(0.55, 0.78, 1.0), vec3(1.0, 0.88, 0.52), is_hero_rim * 0.58);
	vec3 rim_em = (rim_strength > 0.001) ? rim_col * (fresnel * rim_strength) : vec3(0.0);

	// Faceted jewel-like starlight emission (modulated by crystal facet luminance so details never blow out)
	vec3 cyan_em_col = mix(rgb, team_glow_color.rgb, 0.22);
	float facet_lum = 0.45 + 0.72 * clamp(luma, 0.0, 1.0);
	EMISSION = nat_em + cyan_em_col * (is_cyan * 0.92 * facet_lum) + team_armor_color.rgb * (is_cobalt * 0.04) + rim_em;
}
