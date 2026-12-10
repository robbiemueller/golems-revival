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
uniform float ao_strength : hint_range(0.0, 1.0) = 0.65;

uniform vec4 team_armor_color : source_color = vec4(0.22, 0.59, 1.0, 1.0);
uniform vec4 team_glow_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec3 stone_tint = vec3(1.0, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.0;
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

	// Detect Cobalt-Blue painted armor (hue ~0.58..0.72, saturated) -> crisp player armor tint
	float is_cobalt = smoothstep(0.55, 0.60, hsv.x) * (1.0 - smoothstep(0.69, 0.75, hsv.x))
		* smoothstep(0.35, 0.55, hsv.y) * smoothstep(0.14, 0.28, hsv.z);

	// Detect bright Cyan energy cores/blades/joints (hue ~0.46..0.57, saturated & bright) -> emissive team plasma
	float is_cyan = smoothstep(0.45, 0.50, hsv.x) * (1.0 - smoothstep(0.56, 0.60, hsv.x))
		* smoothstep(0.40, 0.60, hsv.y) * smoothstep(0.42, 0.68, hsv.z);

	// Preserve Tripo's painterly AO & metal/stone bevel luminance without flat plastic washout
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	vec3 recolored_armor = team_armor_color.rgb * mix(0.38, 1.38, clamp(luma * 1.4, 0.0, 1.0));
	vec3 recolored_glow = mix(team_glow_color.rgb, vec3(1.0), 0.22);

	vec3 base_stone = clamp(rgb * stone_tint, vec3(0.0), vec3(1.0));
	vec3 final_albedo = mix(base_stone, recolored_armor, is_cobalt);
	final_albedo = mix(final_albedo, recolored_glow, is_cyan);

	float rgh_sample = has_roughness_tex ? pick_channel(texture(roughness_tex, UV), roughness_channel) : 1.0;
	float met_sample = has_metallic_tex ? pick_channel(texture(metallic_tex, UV), metallic_channel) : 1.0;
	float ao_sample = has_ao_tex ? pick_channel(texture(ao_tex, UV), ao_channel) : 1.0;

	ALBEDO = final_albedo;
	METALLIC = clamp(met_sample * metallic_val, 0.0, 1.0);
	ROUGHNESS = clamp(rgh_sample * roughness_val, 0.12, 0.98);
	AO = ao_sample;
	AO_LIGHT_AFFECT = ao_strength;

	if (has_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}

	vec3 nat_em = vec3(0.0);
	if (native_emission_energy > 0.001) {
		nat_em = (has_emission_tex ? texture(emission_tex, UV).rgb : vec3(1.0)) * native_emission_color.rgb * native_emission_energy;
	}

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 rim_em = (rim_strength > 0.001)
		? mix(team_glow_color.rgb, vec3(1.0, 0.86, 0.42), is_hero_rim * 0.45) * (fresnel * rim_strength)
		: vec3(0.0);

	// True energy cores glow brightly; armor gets a subtle 8% accent (no synthetic film over the whole mesh)
	EMISSION = nat_em + team_glow_color.rgb * (is_cyan * 1.95) + team_armor_color.rgb * (is_cobalt * 0.08) + rim_em;
}
