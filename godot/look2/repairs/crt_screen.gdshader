shader_type spatial;
// Chapter 9, R-3: the television's face. A curved glass (the quad bulges towards the viewer) that shows a simple test card when
// the line stage has its B+. on: brightness 0..1; shrink: the raster's size (a sagging B+ shrinks it); bars: depth of the dark
// hum bars that roll up the picture with the ripple; roll: their phase. Presentation only: RepairDesk sets these from the
// engine's gadget query.
uniform float on = 0.0;
uniform float shrink = 1.0;
uniform float bars = 0.0;
uniform float roll = 0.0;
uniform float bulge = 0.012;
uniform bool mirror = false;   // the bench mirror shows the picture flipped left to right, a little darker

void vertex() {
	vec2 q = UV - 0.5;
	VERTEX.y += bulge * (1.0 - 2.2 * dot(q, q) * 2.0);
}

vec3 card(vec2 uv) {
	vec3 c = vec3(0.0);
	if (uv.y < 0.62) {
		int i = int(floor(uv.x * 7.0));
		vec3 b[7] = vec3[7](vec3(0.75), vec3(0.75, 0.75, 0.0), vec3(0.0, 0.75, 0.75), vec3(0.0, 0.75, 0.0), vec3(0.75, 0.0, 0.75), vec3(0.75, 0.0, 0.0), vec3(0.0, 0.0, 0.75));
		c = b[clamp(i, 0, 6)];
	} else if (uv.y < 0.72) {
		c = vec3(floor(uv.x * 6.0) / 5.0);
	} else {
		c = vec3(0.08);
		if (fract(uv.x * 12.0) < 0.5 && uv.y < 0.86) c = vec3(0.9);
	}
	vec2 d = (uv - vec2(0.5, 0.5)) * vec2(1.333, 1.0);
	float r = length(d);
	if (abs(r - 0.36) < 0.008) c = vec3(0.95);
	if (abs(uv.x - 0.5) < 0.003 || abs(uv.y - 0.5) < 0.004) c = vec3(0.95);
	return c;
}

void fragment() {
	vec2 uv = vec2(mirror ? 1.0 - UV.x : UV.x, UV.y);
	vec2 s = (uv - 0.5) / max(shrink, 0.05) + 0.5;
	vec3 pic = vec3(0.0);
	if (s.x >= 0.0 && s.x <= 1.0 && s.y >= 0.0 && s.y <= 1.0) pic = card(s);
	float band = 0.5 + 0.5 * sin((uv.y + roll) * 6.2831 * 2.0);
	float hum = clamp(1.0 - 1.2 * bars * smoothstep(0.45, 0.85, band), 0.08, 1.0);   // two dark bars rolling up the picture
	float scan = 0.88 + 0.12 * sin(uv.y * 900.0);
	vec2 q = uv - 0.5;
	float vig = 1.0 - 1.4 * dot(q, q);
	ALBEDO = vec3(0.025, 0.028, 0.03);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	EMISSION = pic * on * hum * scan * vig * (mirror ? 1.3 : 1.6);
	if (mirror) { ALBEDO = vec3(0.0); ROUGHNESS = 0.15; SPECULAR = 0.05; EMISSION += vec3(0.010, 0.011, 0.013) * (1.0 - on); }   // no diffuse: the lamp must not wash the glass to a tan card (art reads 11-30, 12-06); off, it reads as dark glass
}
