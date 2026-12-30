class_name RunRepeater
extends Node3D
## The droids' heavy blaster on its three legs: whoever stands behind it turns
## it on its post, and it eats what comes out of the box beside it. Its own -z
## is where it was put to look.
##
##   var g := RunRepeater.new(place, at, yaw)
##   g.at(where, dt)       it turns to there, as far as it goes
##   g.muzzle()  g.way()   where a shot of it starts, and which way it goes
##   g.kicks()             one has gone

const TALL := 1.17               ## metres from its feet to the barrel
const ROUND := 0.85              ## radians it turns to each side
const UP := 0.35
const LONG := 0.92               ## from the post to the muzzle
const QUICK := 2.4               ## radians a second, for a droid

var land: RunLand
var turn: Node3D                 ## round the post
var gun: Node3D                  ## and up and down
var hot := 0.0                   ## 1: the barrel glows
var _slide: Node3D
var _back := 0.0
var _glow: ShaderMaterial

const HEAT := "
shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled, depth_draw_never;
// How hot the barrel is, more of it towards the muzzle.
uniform float k = 0.0;
varying float along;
void vertex() { along = VERTEX.y; VERTEX += NORMAL * 0.0012; }
void fragment() {
	float h = k * smoothstep(0.25, 0.92, along);
	ALBEDO = vec3(1.0, 0.22, 0.04) * h * h * 0.9;
}"


func _init(l: RunLand, where: Vector3, yaw: float) -> void:
	land = l
	l.add_child(self)
	position = where
	rotation.y = yaw
	_made()


func _made() -> void:
	var steel := LiveSet.worn(Color("35332f"), 0.5, 0.75, 0.62, 0.30, 0.0)
	var dark := LiveSet.worn(Color("1d1c1a"), 0.4, 0.6, 0.66, 0.30, 0.0)
	var paint := LiveSet.worn(Color("5d5646"), 0.6, 0.9, 0.8, 0.08, 0.0)
	# three legs, one of them forward
	for a: float in [PI * 0.5, PI * 1.18, PI * 1.82]:
		var foot := Vector3(cos(a) * 0.62, 0.02, -sin(a) * 0.62)
		var knee := Vector3(cos(a) * 0.10, 0.72, -sin(a) * 0.10)
		land.rod(knee, foot, 0.021, steel, self)
		land.rod(knee + Vector3.DOWN * 0.30 + Vector3(cos(a), 0, -sin(a)) * 0.02, foot.lerp(knee, 0.42), 0.011, dark, self)
		land.lathe([[0.0, 0.028], [0.05, 0.022], [0.062, 0.0]], dark, foot - Vector3.UP * 0.02, 0.0, 360.0, 14, self)
	land.lathe([[0.03, 0.34], [0.034, 0.60], [0.075, 0.62], [0.082, 0.76], [0.05, 0.78], [0.045, 0.94], [0.07, 0.95], [0.07, 0.98], [0.0, 0.985]], steel, Vector3.ZERO, 0.0, 360.0, 22, self)
	turn = Node3D.new()
	add_child(turn)
	turn.position.y = 0.98
	# the fork it hangs in
	for s: float in [-1.0, 1.0]:
		land.box(Vector3(0.022, 0.24, 0.075), Vector3(s * 0.093, 0.13, 0.0), steel, turn)
		land.lathe([[0.0, 0.0], [0.030, 0.0], [0.030, 0.016], [0.018, 0.022], [0.0, 0.022]], dark, Vector3.ZERO, 0.0, 360.0, 16, _turned(turn, Vector3(s * 0.104, 0.19, 0.0), Vector3(0, 0, -s * PI * 0.5)))
	land.box(Vector3(0.208, 0.026, 0.085), Vector3(0, 0.012, 0), steel, turn)
	gun = Node3D.new()
	turn.add_child(gun)
	gun.position.y = 0.19
	_slide = Node3D.new()
	gun.add_child(_slide)
	# what holds the works: a long box with its edges off, plates and a lid on it
	var body := Node3D.new()
	_slide.add_child(body)
	land.box(Vector3(0.130, 0.115, 0.50), Vector3(0, 0.0, 0.10), paint, body)
	land.box(Vector3(0.096, 0.030, 0.46), Vector3(0, 0.070, 0.10), dark, body)
	land.box(Vector3(0.150, 0.050, 0.20), Vector3(0, -0.020, 0.16), steel, body)
	land.box(Vector3(0.100, 0.090, 0.12), Vector3(0, -0.002, -0.20), dark, body)
	for i in 5:
		land.box(Vector3(0.138, 0.012, 0.010), Vector3(0, 0.022, -0.06 + i * 0.030), dark, body)
	# the barrel along -z, in its jacket
	var tube := _turned(_slide, Vector3(0, 0.005, -0.22), Vector3(-PI * 0.5, 0, 0))
	var line := [[0.0, -0.02], [0.040, -0.02], [0.040, 0.05]]
	for i in 7:
		var y := 0.07 + i * 0.034
		line.append_array([[0.027, y], [0.027, y + 0.012], [0.041, y + 0.014], [0.041, y + 0.026]])
	line.append_array([[0.024, 0.33], [0.024, 0.56], [0.036, 0.565], [0.038, 0.60], [0.036, 0.68], [0.026, 0.70], [0.016, 0.70], [0.014, 0.60]])
	var bar := land.lathe(line, dark, Vector3.ZERO, 0.0, 360.0, 24, tube) as MeshInstance3D
	if bar != null:
		_glow = CineKit.shader_mat(HEAT, {"k": 0.0})
		bar.material_overlay = _glow
	# a thinner one under it, and the sight on top
	land.rod(Vector3(0, -0.052, -0.18), Vector3(0, -0.052, -0.62), 0.011, steel, _slide)
	land.rod(Vector3(0, -0.052, -0.60), Vector3(0, -0.012, -0.62), 0.008, steel, _slide)
	land.rod(Vector3(0, 0.085, 0.02), Vector3(0, 0.135, 0.02), 0.008, steel, _slide)
	land.lathe([[0.024, 0.0], [0.028, 0.004], [0.028, 0.018], [0.024, 0.022], [0.021, 0.018], [0.021, 0.004], [0.024, 0.0]], dark, Vector3.ZERO, 0.0, 360.0, 20, _turned(_slide, Vector3(0, 0.158, 0.03), Vector3(-PI * 0.5, 0, 0)))
	# two handles, and a plate before whoever stands there
	for s: float in [-1.0, 1.0]:
		land.rod(Vector3(s * 0.058, 0.015, 0.34), Vector3(s * 0.105, 0.020, 0.43), 0.010, steel, gun)
		land.lathe([[0.0, 0.0], [0.015, 0.0], [0.018, 0.02], [0.018, 0.10], [0.015, 0.12], [0.0, 0.12]], dark, Vector3(s * 0.108, -0.055, 0.44), 0.0, 360.0, 14, gun)
	for s: float in [-1.0, 1.0]:
		var p := _turned(turn, Vector3(s * 0.215, 0.20, -0.17), Vector3(-0.10, -s * 0.30, 0))
		land.box(Vector3(0.24, 0.40, 0.012), Vector3.ZERO, paint, p)
		land.box(Vector3(0.24, 0.025, 0.020), Vector3(0, 0.19, 0), steel, p)
		land.box(Vector3(0.24, 0.025, 0.020), Vector3(0, -0.19, 0), steel, p)
		land.rod(Vector3(s * 0.10, 0.05, -0.02), Vector3(s * 0.17, 0.16, -0.155), 0.009, steel, turn)
	# its box, and the cable
	var b := land.box(Vector3(0.30, 0.26, 0.42), Vector3(0.52, 0.13, 0.30), paint, self, Vector3(0, 8, 0))
	b.set_meta("pack", true)
	land.box(Vector3(0.31, 0.03, 0.43), Vector3(0.52, 0.235, 0.30), dark, self, Vector3(0, 8, 0))
	land.cable([Vector3(0.44, 0.22, 0.18), Vector3(0.40, 0.40, 0.10), Vector3(0.24, 0.74, 0.12), Vector3(0.11, 1.08, 0.12)], 0.016, dark, self)
	land.solids.add(global_transform * Vector3(0, 0.6, -0.05), Vector3(0.75, 1.2, 0.55), rad_to_deg(rotation.y), "repeater")


static func _turned(up: Node3D, at_: Vector3, how: Vector3) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at_
	n.rotation = how
	return n


func muzzle() -> Vector3:
	return gun.global_transform * Vector3(0, 0.005, -LONG)


func way() -> Vector3:
	return -gun.global_basis.z.normalized()


## Turns to there, `quick` radians a second. How far off it still is.
func at(where: Vector3, dt: float, quick := QUICK) -> float:
	var h := to_local(where) - Vector3(0, TALL, 0)
	var yaw := clampf(atan2(-h.x, -h.z), -ROUND, ROUND)
	var up := clampf(atan2(h.y, Vector2(h.x, h.z).length()), -UP, UP)
	turn.rotation.y = move_toward(turn.rotation.y, yaw, quick * dt)
	gun.rotation.x = move_toward(gun.rotation.x, up, quick * 0.7 * dt)
	return maxf(absf(turn.rotation.y - yaw), absf(gun.rotation.x - up))


## By hand: so far round, so far up.
func by(yaw: float, up: float) -> void:
	turn.rotation.y = clampf(yaw, -ROUND, ROUND)
	gun.rotation.x = clampf(up, -UP, UP)


func kicks() -> void:
	_back = 0.034
	hot = minf(1.0, hot + 0.035)


func tick(dt: float) -> void:
	_back = move_toward(_back, 0.0, dt * 0.42)
	_slide.position.z = _back
	hot = maxf(0.0, hot - dt * 0.12)
	if _glow != null:
		_glow.set_shader_parameter("k", hot)


## Where the hand on that side holds it: [palm, the fingers' way, the palm's way, grip], in the world.
func grip(side: String) -> Array:
	var s := -1.0 if side == "l" else 1.0
	var g := gun.global_transform
	return [g * Vector3(s * 0.112, 0.012, 0.455), -g.basis.z.normalized(), -s * g.basis.x.normalized(), 0.95]
