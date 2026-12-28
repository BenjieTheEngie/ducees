shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 tile = world_xz / 1.22;
	vec2 width = max(fwidth(tile), vec2(0.0001));
	vec2 edge = min(fract(tile), 1.0 - fract(tile));
	vec2 line = 1.0 - smoothstep(vec2(0.002), width + vec2(0.003), edge);
	float checks = mod(floor(tile.x) + floor(tile.y), 2.0);
	vec3 base = mix(vec3(0.64, 0.69, 0.642), vec3(0.73, 0.757, 0.704), checks);
	vec3 grout = vec3(0.39, 0.48, 0.46);
	float fade = 1.0 - smoothstep(0.02, 0.16, max(width.x, width.y));
	ALBEDO = mix(base, grout, max(line.x, line.y) * fade * 0.58);
	ROUGHNESS = 0.84;
}
