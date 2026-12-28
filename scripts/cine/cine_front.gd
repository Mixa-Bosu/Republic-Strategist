class_name CineFront
extends Node3D
## The front line under the gunship (Mimban, CineWeather's "front"): she comes
## in low there, over mud, shell holes, trenches and what is left of a forest,
## with fog lying on all of it and shells going off in it a long way out.

const GROUND := -33.0         # how far under her it lies, metres
const LEN := 280.0            # one length of forest; it goes round and round
const LOTS := 4
const LINES := 140.0          # metres between two trenches (LEN is a whole number of these)
const CLEAR := 21.0           # nothing stands nearer to her way than this
const WIDE := 230.0
const TREES := 120            # in one length
const TRUNKS := ["trunk_tall", "trunk_tall", "trunk_thin", "trunk_high", "trunk_mid"]
const SHELLS := 5
const FIRE := Color(1.0, 0.52, 0.2)

const SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D mud : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rocks : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 light = vec3(0.7);          // how much there is down here
uniform vec3 pale : source_color = vec3(0.6);      // the sky in a puddle
uniform vec3 mist : source_color = vec3(0.52);
uniform float thick = 0.8;               // the fog on the ground
uniform float slide = 0.0;
uniform float flash = 0.0;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(at.x, at.z - slide);
	float far = length(at - CAMERA_POSITION_WORLD);
	float big = texture(noise, p * 0.0062).r;
	float mid = texture(noise, p * 0.031 + 0.4).r;
	vec3 c = mix(texture(mud, p * 0.11).rgb, texture(rocks, p * 0.071).rgb * vec3(0.62, 0.6, 0.58), smoothstep(0.35, 0.85, mid) * 0.7);
	// The lie of it: the slope towards the light is paler.
	float slope = texture(noise, (p + vec2(1.6, 1.9)) * 0.031 + 0.4).r - mid;
	c *= clamp(1.0 + slope * 3.2, 0.55, 1.5) * mix(0.7, 1.15, big);
	float water = smoothstep(0.2, 0.18, mid);
	// Shell holes.
	vec2 g = floor(p / 13.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 k = g + vec2(float(x), float(y));
			if (hash(k + 5.3) > 0.42) { continue; }
			float r = 1.3 + 4.4 * pow(hash(k + 3.7), 1.6);
			vec2 off = p - (k + 0.2 + 0.6 * vec2(hash(k), hash(k + 9.1))) * 13.0;
			float d = length(off) / r * (0.75 + 0.6 * texture(noise, p * 0.09).r);
			if (d < 1.4) {
				float lit = dot(off / r, vec2(0.64, 0.77));
				float in_it = 1.0 - smoothstep(0.85, 1.0, d);
				c *= mix(1.0 + 0.35 * smoothstep(1.4, 1.05, d), 0.5 + 0.28 * lit, in_it);
				water = max(water, 1.0 - smoothstep(0.44, 0.5, d));
			}
		}
	}
	// The trenches, square bays all along.
	float z = mod(p.y - sin(p.x * 0.013) * 14.0 - sin(p.x * 0.031 + 1.0) * 6.0 + LINES * 0.5, LINES) - LINES * 0.5;
	float bay = floor(p.x / 11.0);
	float way = mod(bay, 2.0) < 0.5 ? 3.6 : -3.6;
	float across = abs(mod(p.x + 5.5, 11.0) - 5.5);
	float t = min(abs(z - way), length(vec2(across, max(abs(z) - 3.6, 0.0))));
	float bags = 1.0 - smoothstep(0.35, 0.6, abs(t - 1.5));
	c = mix(c, c * 1.3, (1.0 - smoothstep(2.0, 5.0, t)) * step(1.5, t));
	c = mix(c, vec3(0.36, 0.31, 0.23) * (0.75 + 0.5 * hash(floor(p * 1.7))), bags);
	c = mix(c, vec3(0.045, 0.038, 0.03), 1.0 - smoothstep(0.95, 1.2, t));
	water *= smoothstep(1.6, 2.6, t);
	c = mix(c * light, pale * 0.42, water * 0.75);
	// Fog in banks over it.
	float bank = texture(noise, p * 0.0052 + vec2(0.13, slide * 0.00002)).r * 0.65 + texture(noise, p * 0.017 + 0.7).r * 0.35;
	bank = smoothstep(0.4, 0.68, bank) * thick;
	ALBEDO = mix(c, mist, clamp(bank + smoothstep(30.0, 330.0, far) * 0.35, 0.0, 1.0)) * (1.0 + flash * 0.7);
}
"

const SHELL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A shell going off in the fog: only its light, soft and wide.
uniform vec3 col : source_color = vec3(1.0, 0.5, 0.2);
uniform float power = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(1.0, 1.15));
	ALBEDO = col * power * (pow(max(1.0 - r, 0.0), 2.4) + 0.8 * pow(max(1.0 - r * 3.2, 0.0), 2.0));
}
"

var _lots: Array[Node3D] = []
var _mat: ShaderMaterial
var _shells: Array = []       # [quad, material]


func _init(look: Dictionary) -> void:
	var sun: Color = look.sun_light
	var amb: Color = look.ambient
	var light := amb * float(look.ambient_e) * 0.95 + sun * float(look.sun) * 0.42
	_mat = CineKit.shader_mat(SHADER.replace("LINES", "%.1f" % LINES), {"noise": CineLaat.noise(), "mud": load("res://assets/ground/brown_mud_02_albedo.jpg"),
		"rocks": load("res://assets/ground/brown_mud_rocks_01_albedo.jpg"), "light": Vector3(light.r, light.g, light.b), "pale": look.low, "mist": look.haze,
		"thick": clampf(0.55 + (float(look.fog) - 0.0075) * 50.0, 0.4, 0.9)})
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	var land := MeshInstance3D.new()
	land.mesh = plane
	land.material_override = _mat
	land.position.y = GROUND
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in LOTS:
		_lots.append(_wood(rng))
		add_child(_lots[-1])
	for i in SHELLS:
		var m := MeshInstance3D.new()
		m.mesh = CineKit.quad()
		m.scale = Vector3.ONE * rng.randf_range(70.0, 130.0)
		m.extra_cull_margin = 130.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := CineKit.shader_mat(SHELL_SHADER, {"col": FIRE})
		m.material_override = sm
		add_child(m)
		_shells.append([m, sm])


## Dead trees on one length of the way, none in a trench.
func _wood(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	if not TrenchView.has():
		return root
	var drift := FastNoiseLite.new()
	drift.seed = rng.randi()
	drift.frequency = 0.017
	var lots := {}
	var left := TREES
	for i in TREES * 12:
		if left == 0:
			break
		var x := rng.randf_range(CLEAR, WIDE) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(0.0, LEN)
		var line := wrapf(z - sin(x * 0.013) * 14.0 - sin(x * 0.031 + 1.0) * 6.0, -LINES * 0.5, LINES * 0.5)
		if absf(line) < 8.0 or rng.randf() > smoothstep(-0.25, 0.35, drift.get_noise_2d(x, z)):
			continue
		var piece: String = TRUNKS[rng.randi() % TRUNKS.size()]
		if not lots.has(piece):
			lots[piece] = []
		var grow := rng.randf_range(1.9, 3.0)
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)))
		lots[piece].append(Transform3D((Basis(Vector3.UP, rng.randf() * TAU) * lean).scaled(Vector3(grow, grow * rng.randf_range(0.9, 1.25), grow)), Vector3(x, GROUND - 0.2, z)))
		left -= 1
	for piece in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = TrenchView.mesh(piece)
		mm.instance_count = lots[piece].size()
		for i in lots[piece].size():
			mm.set_instance_transform(i, lots[piece][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root


## Where it all is after `travelled` metres of flying.
func frame(travelled: float) -> void:
	_mat.set_shader_parameter("slide", travelled)
	for i in LOTS:
		_lots[i].position.z = wrapf(i * LEN + travelled, -LEN * LOTS * 0.5 - LEN * 0.5, LEN * LOTS * 0.5 - LEN * 0.5)
	var t := travelled / CineLaat.SPEED
	for i in SHELLS:
		# Each of them again and again, somewhere else every time.
		var every := 2.3 + 0.55 * i
		var n := floori(t / every + i * 0.37)
		var since := (t / every + i * 0.37 - n) * every
		var a := absi(hash([i, n]))
		var x := (90.0 + a % 210) * (1.0 if (a / 211) % 2 == 0 else -1.0)
		(_shells[i][0] as Node3D).position = Vector3(x, GROUND + 5.0, -260.0 + (a / 422) % 420 + since * CineLaat.SPEED)
		(_shells[i][1] as ShaderMaterial).set_shader_parameter("power", (exp(-since * 4.5) + 0.35 * exp(-absf(since - 0.16) * 14.0)) * (0.5 + (a / 1000) % 5 * 0.1))


func flash(f: float) -> void:
	_mat.set_shader_parameter("flash", f)
