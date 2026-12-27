class_name ShipYards
extends Node3D
## The queue over Kuat, out of the Mixoo-1's cockpit window: three Venators
## with their bows to us, the yards behind them and the world below
## (story/side/emberwake_kuat.txt). It hangs in space where the cockpit is
## (Ship: `[do yards on]`), and the painted dome makes room for it.
##
##   talks N         a thin frame round the ship who's talking (1 is the left one; 0: nobody)
##   test A B        all three put their shields up. A blinks on her PORT side,
##                   B on her starboard side. Then they come down again    done("yards")
##   pick N          the frame goes amber
##   caught N        her port shields blink, and stay out
##   fires N         she shoots at us
##
## They look at us, so their port side is on our right: where the red lamp is.

signal over

const FAR := 118.0
const APART := 37.0
const LONG := 58.0
const LOW := -10.5
const LIT := 1 << 18                    # (their sun shines on nobody in the cockpit)

const SHELL := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Her shields: a shell in two halves, port and starboard, each with a power of its own.
uniform float port = 0.0;
uniform float star = 0.0;
uniform float up = 0.0;      // how far they have come up, from the bow aft
varying vec3 lp;
float hexes(vec2 p) {
	p.x *= 1.1547;
	p.y += mod(floor(p.x), 2.0) * 0.5;
	p = abs(fract(p) - 0.5);
	return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0);
}
void vertex() { lp = normalize(VERTEX); }
void fragment() {
	float rim = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	vec3 n = abs(lp);
	vec2 uv = n.y > n.x && n.y > n.z ? lp.xz : (n.x > n.z ? lp.zy : lp.xy);
	float cell = smoothstep(0.10, 0.0, hexes(uv * 7.0));
	float half_ = lp.x < 0.0 ? port : star;
	float seam = smoothstep(0.035, 0.0, abs(lp.x)) * min(port, star);
	float come = smoothstep(up * 2.3 - 1.25, up * 2.3 - 1.45, lp.z);
	float edge = smoothstep(0.16, 0.0, abs(lp.z - (up * 2.3 - 1.35))) * step(up, 0.995) * step(0.005, up);
	float a = 0.045 + 0.62 * pow(rim, 2.2) + 0.16 * cell * (0.35 + rim) + 0.05 * sin(TIME * 2.0 + lp.z * 9.0) * rim;
	ALBEDO = vec3(0.22, 0.58, 1.0) * ((a - 0.1 * seam) * half_ * come + edge * 0.9 * half_);
}"

const FRAME := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Four corners round a ship, as the window draws them.
uniform vec3 col : source_color = vec3(0.35, 0.75, 1.0);
uniform float on = 0.0;
uniform vec2 size = vec2(30.0, 14.0);
uniform float wide = 0.13;
void fragment() {
	vec2 m = abs(UV - 0.5) * size;
	vec2 to = size * 0.5 - m;
	float line = step(min(to.x, to.y), wide);
	float corner = step(to.x, 3.2) * step(to.y, 3.2);
	ALBEDO = col * line * corner * on * (0.85 + 0.15 * sin(TIME * 9.0));
}"

var _ships: Array[Node3D] = []
var _shells: Array[ShaderMaterial] = []
var _frames: Array[ShaderMaterial] = []
var _powers := []                       # each: [port, starboard, how far up]
var _globe: PlanetGlobe
var _docks: Array[Node3D] = []
var _bolts := []                        # [node, way]
var _t := 0.0
var _test := -1.0                       # seconds since the test began
var _crackled := 0
var _port_one := 0
var _star_one := 0
var _caught := 0
var _caught_t := 0.0
var _fires := 0
var _next_shot := 0.0
var _rng := RandomNumberGenerator.new()


## In the cockpit's own frame, with her sky in `env`.
static func make(env: Environment) -> ShipYards:
	var y := ShipYards.new()
	y.name = "Yards"
	CineKit.space_sky(env, "goldcloud", 0.75, 150.0)
	return y


func _ready() -> void:
	_rng.seed = 7
	var to_sun := Vector3(-0.62, 0.55, 0.56).normalized()
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffeed8")
	sun.light_energy = 1.55
	sun.light_cull_mask = LIT
	add_child(sun)
	sun.look_at_from_position(to_sun, Vector3.ZERO)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("5b86c8")
	fill.light_energy = 0.4
	fill.light_cull_mask = LIT
	add_child(fill)
	fill.look_at_from_position(Vector3(0.8, -0.5, 0.4), Vector3.ZERO)
	var at := Vector3(38, -206, -236)
	_globe = PlanetGlobe.make("kuat", 158.0, -at, to_sun, 2, 1024)
	_globe.position = at
	add_child(_globe)
	for e in [[Vector3(-86, 9, -262), 118.0, Vector3(5, 24, 3)], [Vector3(66, 21, -318), 104.0, Vector3(-4, -32, -3)], [Vector3(182, -2, -300), 90.0, Vector3(4, 62, 2)]]:
		var d := WorldSights.station("dock_frame", e[1])
		if d == null:
			continue
		d.position = e[0]
		d.rotation_degrees = e[2]
		add_child(d)
		_docks.append(d)
	for i in 3:
		var s := CineKit.ship("venator", LONG)
		# (nobody parks three warships in a perfect row)
		s.position = Vector3((i - 1) * APART + [-0.6, 0.0, 1.2][i], LOW + [0.4, -0.9, 0.7][i], -FAR - [6.0, 0.0, 9.0][i])
		s.rotation_degrees = Vector3([-1.0, 0.5, -0.5][i], 180.0 + [12.0, 1.0, -10.0][i], [1.2, -0.8, 1.6][i])
		add_child(s)
		_ships.append(s)
		var shell := MeshInstance3D.new()
		shell.mesh = CineKit._sphere(1.0, 48)
		shell.scale = Vector3(0.305, 0.165, 0.56) * LONG
		shell.position = Vector3(0, 0.005, 0.0) * LONG
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := CineKit.shader_mat(SHELL, {})
		shell.material_override = m
		s.add_child(shell)
		_shells.append(m)
		_powers.append([1.0, 1.0, 0.0])
		# her lamps, big enough to steer by: red to port, green to starboard
		for k in [-1.0, 1.0]:
			var lamp := CineKit.glow(3.4, Color(1.0, 0.16, 0.10) if k < 0.0 else Color(0.18, 1.0, 0.42), 1.5)
			lamp.position = Vector3(k * 0.256, -0.055, 0.27) * LONG
			s.add_child(lamp)
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(LONG * 0.55, LONG * 0.31)
		f.mesh = q
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fm := CineKit.shader_mat(FRAME, {"size": q.size})
		f.material_override = fm
		f.position = s.position + Vector3(0, 1.0, LONG * 0.3)
		add_child(f)
		_frames.append(fm)
	for n: Node3D in _ships + _docks:
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			g.layers = LIT
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func cue(args: Array) -> void:
	var a := String(args[0]) if args.size() > 0 else ""
	var n := int(String(args[1])) if args.size() > 1 else 0
	match a:
		"talks", "pick":
			for i in 3:
				_frames[i].set_shader_parameter("on", 1.0 if i == n - 1 else 0.0)
				_frames[i].set_shader_parameter("col", Color(0.35, 0.75, 1.0) if a == "talks" else Color(1.0, 0.62, 0.18))
			if n > 0:
				Sfx.play("holo_on", -14.0 if a == "talks" else -8.0)
		"test":
			_port_one = n
			_star_one = int(String(args[2])) if args.size() > 2 else 0
			_test = 0.0
			_crackled = 0
			Sfx.play("scan_sweep", -10.0)
		"caught":
			_caught = n
			_caught_t = 0.0
			_test = -1.0
			for i in 3:
				_frames[i].set_shader_parameter("on", 1.0 if i == n - 1 else 0.0)
				_frames[i].set_shader_parameter("col", Color(1.0, 0.22, 0.12))
			Sfx.play("ship_shield_break", -6.0)
		"fires":
			_fires = n
			_next_shot = 0.0


## A lamp with a bad contact: on, off, on, off, on.
static func _bad(t: float) -> float:
	if t < 0.0 or t > 1.9:
		return 1.0
	for e in [[0.0, 0.30], [0.55, 0.95], [1.12, 1.24], [1.45, 1.9]]:
		if t >= e[0] and t < e[1]:
			return 0.0
	return 1.0


func step(delta: float) -> void:
	_t += delta
	_globe.drift(delta)
	for i in 3:
		var s := _ships[i]
		s.position.y += sin(_t * 0.35 + i * 2.1) * 0.05 * delta
	if _test >= 0.0:
		_test += delta
		for i in 3:
			_powers[i][2] = smoothstep(0.1 + i * 0.15, 1.2 + i * 0.15, _test) - smoothstep(6.6, 7.4, _test)
			_powers[i][0] = 1.0
			_powers[i][1] = 1.0
		# First one of them, then the other, then both again in case you were looking elsewhere.
		var first := _bad(_test - 2.0) * _bad(_test - 4.6)
		var then := _bad(_test - 2.7) * _bad(_test - 4.4)
		if _port_one > 0:
			_powers[_port_one - 1][0] = first
		if _star_one > 0:
			_powers[_star_one - 1][1] = then
		if _crackled < 2 and _test > [2.0, 4.4][_crackled]:
			_crackled += 1
			Sfx.play("ion_crackle", -13.0)
		if _test > 7.6:
			_test = -1.0
			over.emit()
	elif _caught > 0:
		_caught_t += delta
		var p: Array = _powers[_caught - 1]
		p[2] = smoothstep(0.0, 0.5, _caught_t)
		p[1] = 1.0
		p[0] = _bad(_caught_t - 0.5) if _caught_t < 1.9 else 0.0
	for i in 3:
		_shells[i].set_shader_parameter("port", _powers[i][0])
		_shells[i].set_shader_parameter("star", _powers[i][1])
		_shells[i].set_shader_parameter("up", _powers[i][2])
	_shoot(delta)


func _shoot(delta: float) -> void:
	if _fires > 0:
		_next_shot -= delta
		if _next_shot <= 0.0:
			_next_shot = _rng.randf_range(0.10, 0.28)
			var from := _ships[_fires - 1].position + Vector3(_rng.randf_range(-6, 6), 2.0, LONG * _rng.randf_range(0.1, 0.35))
			var to := Vector3(_rng.randf_range(-16, 16), _rng.randf_range(-9, 10), 4.0)
			if absf(to.x) < 5.0 and absf(to.y) < 5.0:
				to.y = 7.0
			var b := MeshInstance3D.new()
			b.mesh = CineKit.bolt_mesh()
			b.scale = Vector3(0.3, 0.3, 13.0)
			b.material_override = CineKit.shader_mat(LiveSet.PANE, {"glow": Vector3(0.45, 0.72, 1.0), "power": 4.0})
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
			b.look_at_from_position(from, to)
			_bolts.append([b, from.direction_to(to)])
	for b in _bolts.duplicate():
		var n: Node3D = b[0]
		n.position += (b[1] as Vector3) * 190.0 * delta
		if n.position.z > -2.0:
			n.queue_free()
			_bolts.erase(b)
