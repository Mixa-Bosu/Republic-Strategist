class_name VetDashCover
extends RefCounted
## One thing to get behind: a pillar, a bench, a speeder, a piece of wall. It
## knows where a man can press himself against it, whether that side is out of
## the rifle's sight, how many bolts it takes, and what is left of it then.

var id := ""
var kind := ""
var at := Vector3.ZERO           # the middle of its foot
var size := Vector3.ONE
var yaw := 0.0                   # radians
var low := true                  # he crouches behind it (false: he stands)
var hits := 1                    # how many bolts it still takes
var full := 1
var states: Array[Node3D] = []   # what it looks like: whole, bitten ..., gone
var stands := true
var margin := 0.24               # how near its corner he may stand


func setup(called: String, what: String, foot: Vector3, dims: Vector3, turn: float, takes: int, is_low: bool) -> VetDashCover:
	id = called
	kind = what
	at = foot
	size = dims
	yaw = deg_to_rad(turn)
	hits = takes
	full = takes
	low = is_low
	return self


## Show how much of it there is.
func show_state() -> void:
	var n := states.size()
	if n == 0:
		return
	var i := n - 1 if not stands else clampi(full - hits, 0, maxi(n - 2, 0))
	for k in n:
		states[k].visible = k == i


func mend() -> void:
	hits = full
	stands = true
	show_state()


## Its four sides: [middle, the way it faces, the way along it, half its length].
func faces() -> Array:
	var b := Basis(Vector3.UP, yaw)
	var out := []
	for e in [[Vector3.BACK, Vector3.RIGHT, size.z, size.x], [Vector3.FORWARD, Vector3.LEFT, size.z, size.x], [Vector3.RIGHT, Vector3.FORWARD, size.x, size.z], [Vector3.LEFT, Vector3.BACK, size.x, size.z]]:
		var n: Vector3 = b * (e[0] as Vector3)
		out.append([at + n * float(e[2]) / 2.0, n, b * (e[1] as Vector3), float(e[3]) / 2.0])
	return out


## The place on it nearest to p: {pos, out (away from it), along, u (how far
## along, metres), half, far, safe (out of sight of `eye`)}. gap: how far his
## middle is from it. With `solids`, a place the rifle can see is no place.
func slot(p: Vector3, eye: Vector3, gap: float, only_safe := true, solids: VetDashSolids = null) -> Dictionary:
	var best := {}
	for f in faces():
		var n: Vector3 = f[1]
		var to_eye := eye - (f[0] as Vector3)
		to_eye.y = 0.0
		var hidden := n.dot(to_eye.normalized())
		if only_safe and hidden > -0.16:
			continue
		var along: Vector3 = f[2]
		var half := maxf(0.0, float(f[3]) - margin)
		var u := clampf((p - (f[0] as Vector3)).dot(along), -half, half)
		var pos: Vector3 = (f[0] as Vector3) + along * u + n * gap
		pos.y = at.y
		if only_safe and solids != null and solids.ray(eye, pos + Vector3.UP * (0.5 if low else 1.1)).is_empty():
			continue
		var far := Vector2(pos.x - p.x, pos.z - p.z).length()
		var cost := far + (1.0 + hidden) * 0.9
		if best.is_empty() or cost < float(best.cost):
			best = {"cover": self, "pos": pos, "out": n, "along": along, "u": u, "half": half, "far": far, "safe": hidden <= -0.16, "cost": cost, "mid": f[0]}
	return best
