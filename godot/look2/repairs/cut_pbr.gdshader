shader_type spatial;
render_mode cull_disabled;
// Chapter 9, R-3: the television model's PBR material (Poly Haven ARM packing: R ambient occlusion, G roughness, B metal) with a cut
// along the model's z: keep_front keeps the bezel and glass (the set with its hood off); otherwise only the hood is kept (the hood
// being lifted away). cut_on off: the whole model.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float cut_z = 0.06;
uniform bool keep_front = true;
uniform bool cut_on = false;
varying float lz;

void vertex() {
	lz = VERTEX.z;
}

void fragment() {
	if (cut_on && ((keep_front && lz < cut_z) || (!keep_front && lz >= cut_z))) discard;
	vec3 orm = texture(orm_tex, UV).rgb;
	ALBEDO = texture(albedo_tex, UV).rgb;
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	if (!FRONT_FACING) { ALBEDO *= 0.35; NORMAL = -NORMAL; }   // the inside of the shell, seen through the cut
}
