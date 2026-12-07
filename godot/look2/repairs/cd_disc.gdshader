shader_type spatial;
// Chapter 9, R-2: the disc's playing face. Silver, with the thin rainbow a disc's tracks throw: the hue moves with the radius and the
// angle to the viewer, so it slides across the disc as it turns or as the camera moves. The clear hub ring inside 7.5 mm.
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	float r = length(lp.xz);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ang = atan(lp.z, lp.x);
	vec3 rb = hue(fract(r * 22.0 + ndv * 1.6 + 0.12 * sin(ang * 2.0)));
	float band = smoothstep(0.017, 0.023, r) * (1.0 - smoothstep(0.0585, 0.06, r));
	ALBEDO = mix(vec3(0.80, 0.82, 0.86), rb, 0.5 * band);
	METALLIC = 0.95;
	ROUGHNESS = 0.10 + 0.04 * sin(r * 2400.0);
	SPECULAR = 0.7;
}
