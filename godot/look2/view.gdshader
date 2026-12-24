shader_type spatial;
// What a room's window looks out on: a picture, bright by itself, with rain on the glass side of the night market.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D view : source_color, filter_linear_mipmap;
uniform float gain = 1.0;
uniform float rain = 0.0;
float h1(float p) { return fract(sin(p * 127.1) * 43758.5453); }
void fragment() {
	vec3 c = texture(view, UV).rgb;
	if (rain > 0.0) {
		float r = 0.0;
		for (int i = 0; i < 2; i++) {
			float s = 90.0 + 70.0 * float(i); vec2 q = vec2(UV.x * s + UV.y * 3.0, UV.y); float col = floor(q.x); float k = h1(col + 13.0 * float(i));
			float y = fract(q.y * (1.4 + k) - TIME * (1.6 + 1.2 * k) + k * 7.0); r += smoothstep(0.90, 1.0, y) * smoothstep(0.5, 0.15, abs(fract(q.x) - 0.5)) * step(0.45, k);
		}
		c += vec3(0.55, 0.65, 0.95) * r * 0.16 * rain;
	}
	ALBEDO = c * gain;
}
