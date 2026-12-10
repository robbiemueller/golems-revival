shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform int biome_mode = 0;
uniform vec4 deep_color : source_color = vec4(0.02, 0.04, 0.14, 1.0);
uniform vec4 glow_color : source_color = vec4(0.18, 0.56, 0.94, 1.0);
uniform vec4 accent_color : source_color = vec4(0.95, 0.78, 0.34, 1.0);
uniform float flow_speed = 0.85;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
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
		v += a * vnoise(p);
		p = p * 2.07 + vec2(19.3, 47.1);
		a *= 0.5;
	}
	return v;
}

// Smooth circular stars via jittered Voronoi cell centers (zero square lattice artifacts)
float cosmic_pinpoints(vec2 p, float t) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 o = hash22(n);
	float h = hash21(n + vec2(7.3, 13.9));
	if (h < 0.72) {
		return 0.0;
	}
	vec2 center = 0.2 + 0.6 * o;
	vec2 d = f - center;
	float twinkle = 0.55 + 0.45 * sin(t * 2.4 + h * 40.0);
	return exp(-dot(d, d) * 68.0) * twinkle;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float r = length(wp);
	float ang = atan(wp.y, wp.x);
	float t = TIME * flow_speed;

	float warp = fbm(wp * 0.085 + vec2(cos(ang) * 0.6, t * 0.12));
	float w1 = fbm(wp * 0.16 + vec2(warp * 2.2 + t * 0.16, -t * 0.10));
	float w2 = fbm(wp * 0.34 - vec2(t * 0.14, warp * 1.9));
	float crest = smoothstep(0.42, 0.78, w1 * 0.62 + w2 * 0.38);

	float shore = smoothstep(46.8, 51.0, r) * (1.0 - smoothstep(65.0, 69.2, r));
	float shoreline_foam = (1.0 - smoothstep(0.0, 2.0, abs(r - 48.2))) + (1.0 - smoothstep(0.0, 2.0, abs(r - 67.8)));

	vec3 alb = mix(deep_color.rgb * 0.85, glow_color.rgb * 0.42, crest * 0.62);
	vec3 em = mix(deep_color.rgb * 0.35, glow_color.rgb, crest * 0.80) * (0.58 + crest * 0.72);

	if (biome_mode == 0 || biome_mode == 5) {
		// Deep astral nebula chasm with crisp circular pinpoint stars
		float stars = cosmic_pinpoints(wp * 0.95, t) * 1.2 + cosmic_pinpoints(wp * 1.65 + vec2(4.2, -3.1), t * 1.3) * 0.9;
		alb = mix(vec3(0.012, 0.022, 0.068), deep_color.rgb * 0.65, w1);
		em = mix(deep_color.rgb * 0.55, glow_color.rgb * 0.82, crest) * (0.48 + w2 * 0.55)
			+ accent_color.rgb * (stars * 1.35 + shoreline_foam * 0.10);
	} else if (biome_mode == 6 || biome_mode == 3) {
		float vein = smoothstep(0.46, 0.72, w1 * 0.7 + w2 * 0.3);
		alb = mix(vec3(0.08, 0.03, 0.02), vec3(0.32, 0.10, 0.02), vein);
		em = mix(vec3(0.55, 0.12, 0.02), accent_color.rgb, vein) * (0.62 + vein * 1.05);
	} else {
		em += glow_color.rgb * (shoreline_foam * 0.14);
	}

	ALBEDO = alb;
	METALLIC = (biome_mode == 2 || biome_mode == 4) ? 0.38 : 0.10;
	ROUGHNESS = (biome_mode == 6) ? 0.52 : 0.18;
	ALPHA = clamp(0.88 + shore * 0.10, 0.0, 0.98);
	EMISSION = em * (0.64 + 0.36 * shore);
}
