shader_type spatial;
// Cliffs, spires, far hills and giant trunks (v0.59, MapLand): the photo is
// laid on from three sides by where the point is in the world, so any shape
// can wear it without stretching. Flat tops take the ground's own texture
// (sand, snow, grass), as if it had settled there.

uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rock_size = 9.0;
uniform float top_size = 9.0;
uniform vec3 rock_tint = vec3(1.0);
uniform vec3 top_tint = vec3(1.0);
uniform float level = 0.16;             // how light the rock is on the whole, whatever its photo
uniform float rock_desat = 0.0;
uniform float top_desat = 0.0;
uniform float top_from = 0.72;           // the world normal's up part where the top layer starts
uniform float top_full = 0.86;
uniform float albedo_scale = 0.62;
uniform float bump = 1.0;
uniform vec3 foot = vec3(1.0);           // colour multiplier near the ground (dust, moss)
uniform float foot_high = 3.0;

varying vec3 v_world;
varying vec3 v_n;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 grey(vec3 c, float k) { return mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), k); }

void fragment() {
	vec3 n = normalize(v_n);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = v_world / rock_size;
	vec2 ux = vec2(p.z, -p.y);
	vec2 uz = vec2(p.x + 0.37, -p.y);
	vec2 uy = p.xz;
	vec3 a = texture(rock_albedo, ux).rgb * w.x + texture(rock_albedo, uz).rgb * w.z + texture(rock_albedo, uy).rgb * w.y;
	vec3 nx = texture(rock_normal, ux).xyz * 2.0 - 1.0;
	vec3 nz = texture(rock_normal, uz).xyz * 2.0 - 1.0;
	vec3 ny = texture(rock_normal, uy).xyz * 2.0 - 1.0;
	vec3 bent = n + bump * (vec3(0.0, nx.y, nx.x) * w.x + vec3(nz.x, nz.y, 0.0) * w.z + vec3(ny.x, 0.0, -ny.y) * w.y);
	bent = normalize(bent);
	// The same photo much larger: no two cliffs the same shade.
	vec3 slow = textureLod(rock_albedo, vec2(p.x + p.z, p.y) * 0.13, 3.0).rgb;
	vec3 mean = textureLod(rock_albedo, vec2(0.5), 10.0).rgb;
	float wash = dot(slow, vec3(0.333)) / max(dot(mean, vec3(0.333)), 0.001);
	vec3 alb = grey(a, rock_desat) * rock_tint * mix(1.0, wash, 0.7);
	alb *= level / (max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.01) * albedo_scale);
	alb *= mix(foot, vec3(1.0), smoothstep(0.0, foot_high, v_world.y));
	vec3 t = grey(texture(top_albedo, v_world.xz / top_size).rgb, top_desat) * top_tint;
	float lum = dot(a, vec3(0.333)) / max(dot(mean, vec3(0.333)), 0.001);
	float tw = smoothstep(top_from, top_full, n.y + (lum - 1.0) * -0.12);
	alb = mix(alb, t, tw);
	ALBEDO = alb * albedo_scale;
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(bent, n, tw * 0.6)), 0.0)).xyz);
}
