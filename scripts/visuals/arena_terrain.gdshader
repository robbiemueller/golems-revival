shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform int biome_mode = 0; // 0:vaelora 1:malakor 2:meridian 3:helios 4:glaciar 5:null_threshold 6:cindervault 7:verdantia
uniform bool use_pbr_textures = false;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D road_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_rough : filter_linear_mipmap, repeat_enable;
uniform float pbr_uv_scale = 0.068;

uniform vec4 base_color : source_color = vec4(0.165, 0.205, 0.295, 1.0);
uniform vec4 dark_color : source_color = vec4(0.08, 0.10, 0.16, 1.0);
uniform vec4 vein_color : source_color = vec4(0.98, 0.45, 0.12, 1.0);
uniform vec4 accent_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform float roughness_base : hint_range(0.05, 1.0) = 0.65;
uniform float metallic_base : hint_range(0.0, 1.0) = 0.18;
uniform float vein_intensity : hint_range(0.0, 5.0) = 2.0;
uniform float pulse_speed : hint_range(0.0, 5.0) = 1.4;
uniform float arena_radius = 200.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

// Returns vec2(edge_distance, cell_id)
vec2 voronoi_cracks(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	float cid = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + (0.18 + 0.64 * o) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
				cid = hash21(n + g);
			}
		}
	}
	md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + (0.18 + 0.64 * o) - f;
			if (dot(mr - r, mr - r) > 0.0001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec2(md, cid);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float r = length(wp);
	float ang = atan(wp.y, wp.x);
	float t = TIME * pulse_speed;

	if (use_pbr_textures) {
		float sector = 6.283185307 / 8.0;
		float mod_ang = mod(ang + sector * 0.5, sector) - sector * 0.5;
		float radial_x = r * cos(mod_ang);
		float lane_perp = r * abs(sin(mod_ang));

		float macro_var = fbm(wp * 0.022);
		float micro_var = fbm(wp * 0.14);

		float road_edge_noise = (micro_var - 0.5) * 2.2;
		float road_band = (1.0 - smoothstep(4.2, 7.2, lane_perp + road_edge_noise))
			* smoothstep(18.0, 23.0, r) * (1.0 - smoothstep(166.0, 178.0, r));
		float center_plaza = 1.0 - smoothstep(24.5, 29.0, r);
		float d_base = length(vec2(radial_x - 162.0, r * sin(mod_ang)));
		float base_plaza = 1.0 - smoothstep(18.0, 23.5, d_base);
		float road_mask = clamp(max(road_band, max(center_plaza, base_plaza)), 0.0, 1.0);
		road_mask *= (1.0 - smoothstep(arena_radius - 10.0, arena_radius - 2.0, r));

		// Animated biome zones (moat abyss floor now lives below y=-2.25m dedicated liquid surface mesh!)
		float bridge_w = r * 0.18325957;
		float moat_band = smoothstep(46.2, 49.0, r) * (1.0 - smoothstep(67.0, 69.8, r));
		float off_bridge = smoothstep(bridge_w - 0.6, bridge_w + 1.8, lane_perp);
		float moat_mask = clamp(moat_band * off_bridge, 0.0, 1.0);
		float moat_edge = (1.0 - smoothstep(0.0, 2.2, abs(r - 48.0))) + (1.0 - smoothstep(0.0, 2.2, abs(r - 68.0)));
		moat_edge *= off_bridge;

		float mid_perp = abs(abs(mod_ang) - 0.39269908);
		float glade_d = length(vec2(r - 124.0, r * mid_perp));
		float wilds_glade = (1.0 - smoothstep(9.5, 16.5, glade_d)) * (1.0 - road_mask);
		float wilds_ring = smoothstep(106.0, 114.0, r) * (1.0 - smoothstep(134.0, 144.0, r)) * (1.0 - road_mask);

		// 2-Scale rotated anti-tiling macro ground sampling
		vec2 rot_wp = vec2(wp.x * 0.78 - wp.y * 0.62, wp.x * 0.62 + wp.y * 0.78);
		vec2 uv_g = wp * pbr_uv_scale;
		vec2 uv_g2 = rot_wp * (pbr_uv_scale * 0.43);
		float blend_m = smoothstep(0.28, 0.74, macro_var);
		vec2 uv_r = wp * (pbr_uv_scale * 1.22);
		vec3 g_alb = mix(texture(ground_albedo, uv_g).rgb, texture(ground_albedo, uv_g2).rgb, blend_m * 0.62);
		vec3 r_alb = texture(road_albedo, uv_r).rgb;
		vec3 g_nrm = mix(texture(ground_normal, uv_g).rgb, texture(ground_normal, uv_g2).rgb, blend_m * 0.62);
		vec3 r_nrm = texture(road_normal, uv_r).rgb;
		float g_rgh = mix(texture(ground_rough, uv_g).r, texture(ground_rough, uv_g2).r, blend_m * 0.62);
		float r_rgh = texture(road_rough, uv_r).r;

		float slope = 1.0 - clamp(v_world_normal.y, 0.0, 1.0);
		float cliff_mask = clamp(smoothstep(0.08, 0.38, slope) + smoothstep(arena_radius - 1.5, arena_radius + 9.0, r) * 0.55, 0.0, 1.0);
		float strata = fbm(vec2(wp.x * 0.06 + wp.y * 0.06, v_world_pos.y * 0.35));

		vec3 alb = mix(g_alb * 0.78, r_alb * 0.94, road_mask);
		alb *= mix(0.74, 1.14, macro_var);
		if (biome_mode == 1) {
			// Malakor: deep crimson-charcoal catacomb stone so bloodstone veins & crimson conduits pop
			alb = mix(alb, g_alb * vec3(0.62, 0.48, 0.52), (1.0 - road_mask) * 0.36);
		} else if (biome_mode == 2) {
			// Meridian: crisp gunmetal orbital forge deck contrast against titanium highways
			alb = mix(alb, g_alb * vec3(0.64, 0.68, 0.74), (1.0 - road_mask) * 0.34);
		} else if (biome_mode == 3) {
			// Helios: warm sandstone readability guard so golden marble roads & units never blow out
			alb = mix(alb, g_alb * vec3(0.76, 0.70, 0.60), (1.0 - road_mask) * 0.34);
		} else if (biome_mode == 4) {
			// Glaciar-IX: deep sapphire frost contrast so cyan crystal fissures read cleanly
			alb = mix(alb, g_alb * vec3(0.56, 0.66, 0.80), (1.0 - road_mask) * 0.36);
		} else if (biome_mode == 5) {
			// Null Threshold: deep void obsidian floor contrast against amethyst road circuits
			alb = mix(alb, g_alb * vec3(0.56, 0.48, 0.72), (1.0 - road_mask) * 0.34);
		} else if (biome_mode == 6) {
			// Darken volcanic basalt soil slightly so molten veins, units & obsidian roads pop!
			float soot = smoothstep(0.45, 0.85, macro_var);
			alb = mix(alb, g_alb * vec3(0.48, 0.42, 0.42), (1.0 - road_mask) * (0.35 + soot * 0.35));
		} else if (biome_mode == 7) {
			// Verdantia: rich mossy forest slate ground against bioluminescent emerald temple roads
			alb = mix(alb, g_alb * vec3(0.56, 0.68, 0.56), (1.0 - road_mask) * 0.36);
		} else {
			// Vaelora: deepen twilight slate combat ground slightly against brighter sanctuary roads
			alb = mix(alb, g_alb * vec3(0.68, 0.74, 0.84), (1.0 - road_mask) * 0.28);
		}
		vec3 cliff_tint = mix(dark_color.rgb * 0.48, g_alb * 0.56, strata);
		alb = mix(alb, cliff_tint, cliff_mask * 0.82);

		float conduit = (1.0 - smoothstep(0.18, 0.56, lane_perp)) * smoothstep(26.5, 30.0, r) * (1.0 - smoothstep(145.0, 152.0, r));
		float pulse = 0.65 + 0.35 * sin(r * 0.28 - t * 2.1);
		float zone_rim = (1.0 - smoothstep(0.22, 0.72, abs(r - 26.0))) * 0.58
			+ (1.0 - smoothstep(0.20, 0.64, abs(r - 112.0))) * 0.25
			+ (1.0 - smoothstep(0.24, 0.75, abs(r - 162.0))) * 0.38;

		float outer_lava = 0.0;
		if ((biome_mode == 6 || biome_mode == 1 || biome_mode == 4 || biome_mode == 7) && r > arena_radius + 4.0) {
			float crev = smoothstep(5.0, -0.5, v_world_pos.y) * smoothstep(0.60, 0.86, strata);
			float g_scale = (biome_mode == 6) ? 1.0 : ((biome_mode == 1) ? 0.72 : 0.48);
			outer_lava = crev * g_scale * (0.65 + 0.35 * sin(t * 1.4 + macro_var * 8.0));
		}

		float flow_m = fbm(wp * 0.24 + vec2(cos(ang) * t * 0.22, sin(ang) * t * 0.22) + t * 0.14);
		float flow_s = fbm(wp * 0.52 - vec2(sin(ang), cos(ang)) * t * 0.18);
		float glow_streak = smoothstep(0.42, 0.78, flow_m * 0.65 + flow_s * 0.35);
		vec3 moat_alb = dark_color.rgb * 0.28;
		vec3 moat_em = mix(vein_color.rgb * 0.75, accent_color.rgb * 0.92, glow_streak * 0.55) * (0.48 + glow_streak * 0.75) * vein_intensity;
		if (biome_mode == 0) {
			float neb = smoothstep(0.38, 0.76, flow_m * 0.65 + flow_s * 0.35);
			float stars = pow(clamp(value_noise(wp * 2.4 + t * 0.06), 0.0, 1.0), 10.0) * 1.45;
			moat_alb = vec3(0.018, 0.025, 0.075);
			moat_em = mix(vec3(0.08, 0.28, 0.64), vec3(0.24, 0.64, 0.94), neb) * (0.55 + neb * 0.62) + vec3(0.95, 0.80, 0.35) * stars;
		} else if (biome_mode == 6 || biome_mode == 3) {
			moat_alb = vec3(0.16, 0.04, 0.015);
			moat_em = mix(vein_color.rgb * 0.82, vec3(0.98, 0.64, 0.22), glow_streak) * (0.68 + glow_streak * 0.78);
		} else if (biome_mode == 7) {
			moat_alb = vec3(0.02, 0.10, 0.08);
			moat_em = mix(vec3(0.05, 0.58, 0.44), accent_color.rgb * 0.85, glow_streak) * (0.62 + glow_streak * 0.72);
		} else if (biome_mode == 4) {
			moat_alb = vec3(0.03, 0.11, 0.20);
			moat_em = mix(vec3(0.10, 0.55, 0.82), accent_color.rgb * 0.88, glow_streak) * (0.62 + glow_streak * 0.75);
		}

		float rim_ao = 1.0 - 0.24 * smoothstep(188.0, 196.0, r) * (1.0 - smoothstep(196.0, 204.0, r));
		alb = mix(alb, alb * 0.90 + dark_color.rgb * 0.08, wilds_ring * 0.35);
		alb = mix(alb, dark_color.rgb * 0.72 + g_alb * 0.36, wilds_glade * 0.55);
		alb = mix(alb, vein_color.rgb * 0.55, clamp(conduit * 0.55 * pulse, 0.0, 0.65));
		alb = mix(alb, accent_color.rgb * 0.50, clamp(zone_rim * 0.35, 0.0, 0.45));
		alb = mix(alb, dark_color.rgb * 0.34, moat_mask);
		alb = mix(alb, dark_color.rgb * 0.48, clamp(moat_edge * 0.78, 0.0, 0.78));
		alb = clamp(alb * rim_ao, vec3(0.015), vec3(0.56));

		NORMAL_MAP = mix(g_nrm, r_nrm, road_mask);
		NORMAL_MAP_DEPTH = 1.25;
		ALBEDO = alb;
		float rgh_val = mix(g_rgh, r_rgh, road_mask) * mix(0.86, 1.12, cliff_mask) - conduit * 0.18;
		if (biome_mode == 4) {
			rgh_val *= 0.74;
		}
		rgh_val = mix(rgh_val, 0.42, moat_mask);
		ROUGHNESS = clamp(rgh_val, 0.16, 0.96);
		float met_floor = (biome_mode == 2) ? clamp(metallic_base * 1.25, 0.28, 0.72) : mix(metallic_base * 0.55, metallic_base * 1.15, road_mask);
		METALLIC = clamp(met_floor, 0.02, 0.72);
		EMISSION = (vein_color.rgb * (conduit * pulse * vein_intensity * 0.55 + outer_lava * 1.45)
			+ accent_color.rgb * (zone_rim * vein_intensity * 0.32)) * (1.0 - moat_mask);
	} else {
	float n_macro = fbm(wp * 0.055);
	float n_micro = fbm(wp * 0.35);

	float h = n_macro * 0.45 + n_micro * 0.25;
	float vein_mask = 0.0;
	float accent_mask = 0.0;
	float tile_shade = 0.0;
	float rough_mod = roughness_base;
	float met_mod = metallic_base;

	if (biome_mode == 2) {
		// Meridian: Precision welded orbital steel plates + rivets + subtle amber/cyan grid seams
		vec2 grid = wp * 0.18;
		vec2 cell = floor(grid);
		vec2 uv_c = fract(grid);
		float edge_x = min(uv_c.x, 1.0 - uv_c.x);
		float edge_y = min(uv_c.y, 1.0 - uv_c.y);
		float seam = 1.0 - smoothstep(0.025, 0.055, min(edge_x, edge_y));
		float rivet_d = length(abs(uv_c - 0.5) - vec2(0.41, 0.41));
		float rivet = 1.0 - smoothstep(0.022, 0.045, rivet_d);
		tile_shade = (hash21(cell) - 0.5) * 0.16;
		h = 0.65 - seam * 0.45 + rivet * 0.22 + n_micro * 0.06;
		float diag = smoothstep(0.92, 0.98, sin((wp.x + wp.y) * 0.32));
		accent_mask = seam * 0.38 + diag * 0.14 * (0.65 + 0.35 * sin(t + r * 0.12));
		rough_mod = mix(roughness_base, 0.28, rivet + seam * 0.4);
		met_mod = mix(metallic_base, 0.85, 0.5 + rivet * 0.4);
	} else if (biome_mode == 3) {
		// Helios Prime: Radiant travertine marble slabs + crisp metallic gold inlaid concentric geometry
		vec2 m_uv = wp * 0.16;
		vec2 cell = floor(m_uv);
		vec2 f_uv = fract(m_uv);
		float d_edge = min(min(f_uv.x, 1.0 - f_uv.x), min(f_uv.y, 1.0 - f_uv.y));
		float seam = 1.0 - smoothstep(0.012, 0.032, d_edge);
		float marble_swirl = sin(wp.x * 0.18 + n_macro * 5.0) * 0.5 + 0.5;
		tile_shade = (hash21(cell) - 0.5) * 0.16 + (marble_swirl - 0.5) * 0.18;
		float ring_inlay = 1.0 - smoothstep(0.08, 0.24, abs(mod(r + 3.0, 16.0) - 3.0));
		float spoke = pow(max(0.0, cos(ang * 8.0)), 28.0);
		vein_mask = max(seam * 0.45, (ring_inlay + spoke * 0.6) * 0.52);
		h = 0.72 - seam * 0.35 + n_micro * 0.08;
		rough_mod = mix(roughness_base * 0.72, 0.22, vein_mask);
		met_mod = mix(metallic_base, 0.88, vein_mask);
	} else if (biome_mode == 4) {
		// Glaciar-IX: Deep sapphire crystal ice + crisp cyan cryo fractures
		vec2 vor = voronoi_cracks(wp * 0.14 + n_macro * 0.45);
		vec2 vor_fine = voronoi_cracks(wp * 0.40);
		float crack_big = 1.0 - smoothstep(0.008, 0.052, vor.x);
		float crack_sub = 1.0 - smoothstep(0.006, 0.030, vor_fine.x);
		float shimmer = pow(max(0.0, sin(wp.x * 0.4 + wp.y * 0.3 + t * 0.8)), 4.0);
		tile_shade = (vor.y - 0.5) * 0.24 + shimmer * 0.10;
		vein_mask = clamp(crack_big * 0.85 + crack_sub * 0.38, 0.0, 1.0) * (0.78 + 0.22 * sin(t * 1.1 + r * 0.09));
		h = 0.80 - crack_big * 0.45 - crack_sub * 0.18 + n_micro * 0.08;
		rough_mod = mix(0.16, 0.42, crack_big + n_micro * 0.25);
		met_mod = mix(0.32, 0.65, 1.0 - crack_big);
	} else if (biome_mode == 5) {
		// Null Threshold: Fractured obsidian slabs + sharp violet/cyan entropy rifts
		vec2 warp = vec2(fbm(wp * 0.08 + t * 0.05), fbm(wp * 0.08 - t * 0.05));
		vec2 vor = voronoi_cracks(wp * 0.14 + warp * 0.9);
		float rift = 1.0 - smoothstep(0.010, 0.068, vor.x);
		float spiral = sin(r * 0.35 - t * 1.4 + n_macro * 6.0) * 0.5 + 0.5;
		tile_shade = (vor.y - 0.5) * 0.18;
		vein_mask = rift * (0.65 + 0.35 * spiral);
		accent_mask = smoothstep(0.78, 0.96, spiral * n_micro) * 0.45;
		h = 0.72 - rift * 0.55 + n_micro * 0.12;
	} else if (biome_mode == 6) {
		// Cindervault: Charred basalt plates split by thin molten magma rivers & ember fissures
		vec2 river_warp = wp * 0.052 + vec2(fbm(wp * 0.07 + vec2(0.0, t * 0.08)), fbm(wp * 0.07 - vec2(t * 0.06, 0.0))) * 2.1;
		float river_dist = abs(sin(river_warp.x * 1.4 + river_warp.y * 0.9));
		float magma_river = 1.0 - smoothstep(0.020, 0.115, river_dist);
		vec2 vor = voronoi_cracks(wp * 0.18 + n_macro * 0.35);
		float basalt_crack = 1.0 - smoothstep(0.008, 0.044, vor.x);
		float flow_pulse = 0.76 + 0.24 * sin(t * 1.6 + wp.x * 0.18 + n_macro * 4.0);
		tile_shade = (vor.y - 0.5) * 0.16 - basalt_crack * 0.22;
		vein_mask = clamp(max(magma_river * 0.95, basalt_crack * 0.65), 0.0, 1.0) * flow_pulse;
		accent_mask = magma_river * 0.38 * flow_pulse;
		h = 0.78 - magma_river * 0.65 - basalt_crack * 0.32 + n_micro * 0.12;
		rough_mod = mix(roughness_base, 0.24, magma_river);
	} else if (biome_mode == 7) {
		// Verdantia: Ancient living flagstones + crisp bioluminescent emerald root veins
		vec2 root_uv = wp * 0.11 + vec2(n_macro * 1.9, fbm(wp * 0.09 + 7.2) * 1.9);
		float roots_a = 1.0 - smoothstep(0.014, 0.056, abs(fract(root_uv.x) - 0.5));
		float roots_b = 1.0 - smoothstep(0.014, 0.056, abs(fract(root_uv.y) - 0.5));
		float moss = smoothstep(0.38, 0.78, n_macro * 0.7 + n_micro * 0.45);
		float root_pulse = 0.68 + 0.32 * sin(t * 1.2 + r * 0.14 - n_macro * 3.0);
		tile_shade = (moss - 0.5) * 0.26;
		vein_mask = clamp(max(roots_a, roots_b), 0.0, 1.0) * root_pulse;
		accent_mask = smoothstep(0.75, 0.95, n_micro) * 0.32 * root_pulse;
		h = 0.62 + moss * 0.22 - vein_mask * 0.15;
	} else {
		// 0: Vaelora (Twilight Relic Sanctuary) & 1: Malakor (Bloodspire Catacombs)
		vec2 f_uv = wp * 0.14;
		if (biome_mode == 1) {
			f_uv += vec2(n_macro * 0.55);
		}
		vec2 row_off = vec2(step(1.0, mod(floor(f_uv.y), 2.0)) * 0.5, 0.0);
		vec2 st_uv = fract(f_uv + row_off);
		vec2 st_id = floor(f_uv + row_off);
		float mortar = 1.0 - smoothstep(0.018, 0.045, min(min(st_uv.x, 1.0 - st_uv.x), min(st_uv.y, 1.0 - st_uv.y)));
		vec2 vor = voronoi_cracks(wp * 0.15 + n_macro * 0.35);
		float fissure = 1.0 - smoothstep(0.008, 0.045, vor.x);
		float pulse = 0.72 + 0.28 * sin(t + r * 0.10);
		tile_shade = (hash21(st_id) - 0.5) * 0.18;
		if (biome_mode == 1) {
			vein_mask = fissure * 0.85 * pulse;
			accent_mask = mortar * 0.18;
			h = 0.74 - fissure * 0.48 - mortar * 0.18 + n_micro * 0.10;
		} else {
			float sanctum_ring = 1.0 - smoothstep(0.12, 0.32, abs(mod(r, 17.0) - 0.5));
			vein_mask = max(sanctum_ring * 0.50, mortar * 0.20) * pulse;
			accent_mask = fissure * 0.18 * pulse;
			h = 0.74 - mortar * 0.32 + n_micro * 0.10;
		}
	}

	// Radial sanctuary arena zone demarcations (r = 26, 48..68 moat, 112, 162, outer rim 192..200)
	float ring_15 = 1.0 - smoothstep(0.20, 0.70, abs(r - 26.0));
	float ring_52 = 1.0 - smoothstep(0.18, 0.62, abs(r - 112.0));
	float ring_80 = 1.0 - smoothstep(0.22, 0.75, abs(r - 162.0));
	float outer_rim = smoothstep(arena_radius - 9.0, arena_radius - 1.2, r);

	float zone_glow = max(ring_15 * 0.45, max(ring_52 * 0.25, ring_80 * 0.35));
	accent_mask = clamp(accent_mask + zone_glow * 0.38, 0.0, 0.95);

	vec3 stone = mix(dark_color.rgb, base_color.rgb, clamp(0.45 + tile_shade + n_macro * 0.42, 0.0, 1.0));
	stone = mix(stone, vein_color.rgb * 0.78, clamp(vein_mask * 0.65, 0.0, 1.0));
	stone = mix(stone, accent_color.rgb * 0.65, clamp(accent_mask * 0.32, 0.0, 0.75));
	stone = mix(stone, dark_color.rgb * 0.65, outer_rim * 0.65);

	// Analytical screen/world derivatives for crisp tangent-space micro-relief
	float dx = dFdx(h);
	float dy = dFdy(h);
	NORMAL_MAP = normalize(vec3(0.5 - dx * 2.8, 0.5 - dy * 2.8, 1.0));
	NORMAL_MAP_DEPTH = 0.85;

	ALBEDO = stone;
	ROUGHNESS = clamp(rough_mod - vein_mask * 0.22, 0.10, 0.96);
	METALLIC = clamp(met_mod, 0.0, 0.92);
	EMISSION = vein_color.rgb * (vein_mask * vein_intensity) + accent_color.rgb * (accent_mask * vein_intensity * 0.55);
	}
}
