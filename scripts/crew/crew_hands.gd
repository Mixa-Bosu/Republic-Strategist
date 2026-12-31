class_name CrewHands
extends RefCounted
## What a clone's two hands are on when his clip doesn't know: a tray, a mug,
## a broom, a crate. Say where each belongs every frame (`on`) and it gets
## there in its own time, stays there as the thing moves, and goes back to
## his clip when you let go (`free`). All in his own frame: x to his left, y
## up, z ahead. A place for a hand is [the point its palm lies on, the way its
## fingers point, the way its palm faces, how far it's shut (0 to 1), and for a
## flat hand under something how far its thumb is hooked up round the edge].

## Under a tray's short side: flat along the bottom of it, the thumb up round
## the rim, so that no finger goes through it (from its middle, his left hand).
## Measured on the glove.
const TRAY := [Vector3(0.204, -0.018, -0.03), Vector3(-0.49, 0.03, 0.9), Vector3(-0.38, 1.0, -0.41), -0.33, 0.5]
const EASY := 0.02             # metres before his arm is straight (TrooperRig.easy_reach)
const TRAY_ELBOW := Vector3(1.1, -0.3, -0.4)

var _hands := {"l": Hand.new(), "r": Hand.new()}
var wrist := Vector2.ZERO      ## degrees his wrists bend at most (TrooperRig.wrist_most); none: as they're told


class Hand:
	var key := ""              # what it's on ("" = his clip has it)
	var k := 1.0               # how far it is on its way there
	var takes := 0.3
	var from := []
	var now := []
	var w := 0.0               # how much of it isn't his clip's
	var from_w := 0.0
	var turns := false         # it turns over as one piece
	var pole := Vector3.ZERO   # which way its elbow points, and which way it did for the thing before
	var pole_from := Vector3.ZERO
	var was := Vector3.INF     # where it was a frame ago, and how fast it went: let go, it goes on from that
	var v := Vector3.ZERO
	var on := Vector3.ZERO     # and how fast as it left the last thing
	var tick := 0.0            # how long the last frame was
	var past := Vector3.ZERO   # how far out of the straight way it swings halfway there (and back)


## Where a hand goes on a tray that lies like `x` (side: 1 for his left): under
## it, or by the side of it while it lies on something (rests: 1).
static func on_tray(x: Transform3D, side: float, rests := 0.0) -> Array:
	var flip := Vector3(side, 1, 1)
	return [x * ((TRAY[0] as Vector3).lerp(Vector3(0.216, 0.034, -0.03), rests) * flip),
		x.basis * ((TRAY[1] as Vector3).normalized().lerp(Vector3(0.05, -0.14, 0.98), rests) * flip),
		x.basis * ((TRAY[2] as Vector3).normalized().slerp(Vector3(-1.0, 0.1, 0.03).normalized(), rests) * flip),
		lerpf(TRAY[3], -0.25, rests), lerpf(TRAY[4], 0.3, rests)]


## His hand (s: "l" or "r") to something, or staying on it as it moves. `past`:
## for something on his other side, the way round his chest instead of through.
func on(s: String, key: String, at: Array, takes: float, past := Vector3.ZERO) -> void:
	var h: Hand = _hands[s]
	h.past = past
	if h.key != key:
		# (still on its way back from the last thing: on from there)
		h.from = at if h.now.is_empty() or h.key == "" and h.w <= 0.002 else h.now
		h.from_w = h.w
		h.pole_from = h.pole if h.w > 0.002 else Vector3.ZERO
		h.key = key
		h.on = h.v
		if h.on != Vector3.ZERO:
			h.from = h.from.duplicate()
			h.from[0] = (h.from[0] as Vector3) + h.on * h.tick
		h.k = 0.0
		h.takes = takes
		h.turns = _crosses(h.from, at)
	var e := TrooperRig.ease(h.k)
	h.now = [(h.from[0] as Vector3).lerp(at[0], e), swing(h.from[1], at[1], e),
		swing(h.from[2], at[2], e), lerpf(h.from[3], at[3], e)]
	if h.turns and e < 1.0:
		var q := _lies(h.from).slerp(_lies(at), e)
		h.now[1] = q * Vector3.BACK
		h.now[2] = q * Vector3.UP
	var hooks := [h.from[4] if h.from.size() > 4 else -1.0, at[4] if at.size() > 4 else -1.0]
	if maxf(hooks[0], hooks[1]) >= 0.0:
		h.now.append(lerpf(maxf(hooks[0], 0.0), maxf(hooks[1], 0.0), e))


## Would its fingers and its palm run into each other on the way, each turned by
## itself? (There is no hand like that: it spun over in two frames.) Then the
## hand is turned as one piece.
static func _crosses(from: Array, to: Array) -> bool:
	for e in [0.2, 0.35, 0.5, 0.65, 0.8]:
		var f := swing(from[1], to[1], e)
		var p := swing(from[2], to[2], e)
		if absf(f.dot(p)) > 0.75:
			return true
	return false


## One way a hand points over into another, both a metre long again. (Vector3's own
## slerp trips over two that are nearly the same.)
static func swing(a: Vector3, b: Vector3, k: float) -> Vector3:
	a = a.normalized()
	b = b.normalized()
	return a.lerp(b, k).normalized() if a.dot(b) > 0.9995 else a.slerp(b, k)


static func _lies(at: Array) -> Quaternion:
	var z := (at[1] as Vector3).normalized()
	var y := (at[2] as Vector3)
	y = (y - z * y.dot(z)).normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()


## Back to whatever his clip does with them.
func free_up(which := ["l", "r"]) -> void:
	for s in which:
		var h: Hand = _hands[s]
		if h.key != "":
			h.key = ""
			h.from_w = h.w
			h.k = 0.0
			h.takes = 0.45


## Let go, it goes back in `secs` instead (a hand that has far to go).
func takes_longer(s: String, secs: float) -> void:
	(_hands[s] as Hand).takes = secs


## What that hand is on, "" for nothing.
func holds(s: String) -> String:
	return (_hands[s] as Hand).key


## Puts his arms there. Once a frame, when the rest of him is posed. `elbows`:
## which way an elbow points for what it's on, his left one's.
func apply(rig: TrooperRig, delta: float, elbows := {}) -> void:
	var me := rig.global_transform
	var b := me.basis.orthonormalized()
	for s in _hands:
		var h: Hand = _hands[s]
		h.k = minf(1.0, h.k + delta / h.takes)
		h.tick = delta
		h.w = lerpf(h.from_w, 0.0 if h.key == "" else 1.0, TrooperRig.ease(h.k))
		if h.w <= 0.002 or h.now.is_empty():
			h.was = Vector3.INF
			h.v = Vector3.ZERO
			continue
		if h.key == "":
			h.v = h.v.limit_length(0.6)
			h.now[0] = (h.now[0] as Vector3) + h.v * delta
			h.v *= exp(-7.0 * delta)
		elif h.was != Vector3.INF and delta > 0.0:
			h.v = (((h.now[0] as Vector3) - h.was) / delta).limit_length(1.6)
		h.was = h.now[0]
		if h.on != Vector3.ZERO and not h.from.is_empty():
			# (and from one thing to the next it doesn't stop dead)
			h.from[0] = (h.from[0] as Vector3) + h.on * delta
			h.on *= exp(-9.0 * delta)
		if h.key != "":
			# (from one thing to the next his elbow takes as long as his hand)
			h.pole = (elbows.get(h.key, Vector3(0.85, -0.45, -0.3)) as Vector3).normalized()
			if h.pole_from != Vector3.ZERO:
				h.pole = h.pole_from.lerp(h.pole, TrooperRig.ease(h.k))
		var elbow := h.pole
		if s == "r":
			elbow.x *= -1.0
		rig.easy_reach = EASY
		rig.wrist_most = wrist
		rig.lay_hand(s, me * ((h.now[0] as Vector3) + h.past * sin(PI * h.w)), b * (h.now[1] as Vector3), b * (h.now[2] as Vector3), elbow, h.now[3], h.now[4] if h.now.size() > 4 else -1.0, h.w)
		rig.easy_reach = 0.0
		rig.wrist_most = Vector2.ZERO
