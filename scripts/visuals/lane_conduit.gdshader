shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 conduit_color : source_color = vec4(1.0, 0.75, 0.20, 1.0);
uniform vec4 core_glow_color : source_color = vec4(0.35, 0.90, 1.0, 1.0);
uniform float flow_speed = 4.2;
uniform float intensity = 2.6;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float radial = length(v_world_pos.xz);
	// Flow inward from outer base (r=80) toward Center Citadel (r=15)
	float wave_a = pow(0.5 + 0.5 * sin(radial * 0.55 + TIME * flow_speed), 3.0);
	float wave_b = pow(0.5 + 0.5 * sin(radial * 1.35 + TIME * (flow_speed * 1.45)), 4.0);
	float pulse = 0.35 + wave_a * 0.55 + wave_b * 0.45;
	vec3 col = mix(conduit_color.rgb, core_glow_color.rgb, clamp(wave_b * 0.65, 0.0, 1.0));

	ALBEDO = col * (0.75 + pulse * 0.45);
	ROUGHNESS = 0.20;
	METALLIC = 0.25;
	EMISSION = col * (pulse * intensity);
}
