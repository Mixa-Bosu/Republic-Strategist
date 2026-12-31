class_name VetFlatDocket
extends MeshInstance3D
## The freight docket out of Odom's tin: a sheet of paper folded in half and in
## three, that opens out, hangs from the hands that hold it, burns through where
## the shot goes, and flies when the window comes in.
##
## Its middle is its origin, the writing faces its own +z, up is up. `open` 0
## to 1, `burn` 0 to 1 (1: the hole as it stays), `glow` how red its edge is.

const WIDE := 0.32
const TALL := 0.427
const CORNER := {"l": Vector3(-0.150, -0.03, 0), "r": Vector3(0.150, -0.03, 0)}

const PAPER := "shader_type spatial; render_mode cull_disabled; uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D b : filter_linear_mipmap; uniform float open = 1.0; uniform float burn = 0.0; uniform float glow = 0.0; uniform float flap = 0.0; uniform float clock = 0.0; uniform float light = 0.10; uniform float dim = 1.0; const float TALL = 0.427;
vec3 fold(vec2 p, float o) {
	float half_ = 1.0 - smoothstep(0.0, 0.55, o); float third = 1.0 - smoothstep(0.42, 1.0, o);
	float y = p.y; float z = 0.0; float c = TALL / 6.0;
	float a = third * 3.07;
	if (y > c) { float d = y - c; y = c + d * cos(a); z += d * sin(a) + third * 0.0012; }
	if (y < -c) { float d = -c - y; y = -c - d * cos(a); z += d * sin(a) + third * 0.0024; }
	float x = p.x; float h = half_ * 3.08;
	if (x < 0.0) { float d = -x; float zz = z; x = -(d * cos(h)) - zz * sin(h) ; z = d * sin(h) + zz * cos(h) + half_ * 0.006; }
	return vec3(x, y, z);
}
vec3 lies(vec2 p) {
	vec3 q = fold(p, open);
	float k = smoothstep(0.6, 1.0, open);
	q.z += k * (0.50 * p.x * p.x + 0.004 * sin(p.y * 24.0) + 0.0025 * sin(p.x * 31.0 + 1.0));
	q.z += flap * (0.030 * sin(clock * 21.0 + p.y * 9.0 + p.x * 7.0) + 0.045 * sin(clock * 9.0 - p.y * 7.0 + p.x * 11.0)) * (0.3 + length(p) * 4.0);
	return q;
}
void vertex() {
	vec2 p = VERTEX.xy; vec3 a = lies(p); vec3 dx = lies(p + vec2(0.004, 0.0)) - a; vec3 dy = lies(p + vec2(0.0, 0.004)) - a;
	VERTEX = a; NORMAL = normalize(cross(dx, dy));
}
void fragment() {
	bool front = FRONT_FACING; vec3 c = front ? texture(t, UV).rgb : vec3(0.80, 0.74, 0.60) * (0.9 + 0.1 * texture(t, UV).r);
	float f = texture(b, UV).r; float k = burn * 0.5;
	if (burn > 0.001) {
		if (f < k) discard;
		float d = f - k; float w = mix(0.05, 0.30, burn);
		float char_ = 1.0 - smoothstep(w * 0.25, w, d);
		c = mix(c, vec3(0.045, 0.03, 0.022), char_ * smoothstep(0.0, 0.06, burn));
		float ember = smoothstep(0.028, 0.0, d) * glow;
		EMISSION = vec3(1.0, 0.30, 0.05) * ember * 3.2;
	}
	ALBEDO = c * dim; ROUGHNESS = 0.95; SPECULAR = 0.1;
	EMISSION += c * light;
}"

var open := 0.0: set = set_open
var burn := 0.0: set = set_burn
var glow := 0.0: set = set_glow
var flap := 0.0: set = set_flap
var _m: ShaderMaterial
var _t := 0.0


static func make(up: Node3D) -> VetFlatDocket:
	var d := VetFlatDocket.new()
	d.name = "Docket"
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = Vector2(WIDE, TALL)
	p.subdivide_width = 7
	p.subdivide_depth = 11
	d.mesh = p
	d.custom_aabb = AABB(Vector3(-0.25, -0.3, -0.25), Vector3(0.5, 0.6, 0.5))
	d._m = CineKit.shader_mat(PAPER, {"t": load("res://assets/models/vet_flat_docket.jpg"), "b": load("res://assets/models/vet_flat_burn.png"), "open": 0.0})
	d.material_override = d._m
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (thin and bent, it only throws ragged stripes on itself)
	up.add_child(d)
	return d


## Where the shot goes through it, from its middle.
static func burn_at() -> Vector3:
	return Vector3((0.5183 - 0.5) * WIDE, (0.5 - 0.5313) * TALL, 0)


func set_open(k: float) -> void:
	open = k
	_m.set_shader_parameter("open", k)


func set_burn(k: float) -> void:
	burn = k
	_m.set_shader_parameter("burn", k)


func set_glow(k: float) -> void:
	glow = k
	_m.set_shader_parameter("glow", k)


func set_flap(k: float) -> void:
	flap = k
	_m.set_shader_parameter("flap", k)


func shine(k: float) -> void:
	_m.set_shader_parameter("light", k)


## How much of the lamps it throws back: less, right before your eyes.
func dim(k: float) -> void:
	_m.set_shader_parameter("dim", k)


func tick(delta: float) -> void:
	_t += delta
	if flap > 0.001:
		_m.set_shader_parameter("clock", _t)
