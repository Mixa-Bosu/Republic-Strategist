class_name CrewHands
extends RefCounted
## What a clone's two hands are on when his clip doesn't know: a tray, a mug,
## a broom, a crate. Say where each belongs every frame (`on`) and it gets
## there in its own time, stays there as the thing moves, and goes back to
## his clip when you let go (`free`). All in his own frame: x to his left, y
## up, z ahead. A place for a hand is [the point its palm lies on, the way its
## fingers point, the way its palm faces, how far it's shut (0 to 1), and for a
## flat hand under something how far its thumb is hooked up round the edge].

var _hands := {"l": Hand.new(), "r": Hand.new()}


class Hand:
	var key := ""              # what it's on ("" = his clip has it)
	var k := 1.0               # how far it is on its way there
	var takes := 0.3
	var from := []
	var now := []
	var w := 0.0               # how much of it isn't his clip's
	var from_w := 0.0
	var pole := Vector3.ZERO   # which way its elbow points, and which way it did for the thing before
	var pole_from := Vector3.ZERO


## His hand (s: "l" or "r") to something, or staying on it as it moves.
func on(s: String, key: String, at: Array, takes: float) -> void:
	var h: Hand = _hands[s]
	if h.key != key:
		h.from = at if h.now.is_empty() or h.key == "" else h.now
		h.from_w = h.w
		h.pole_from = h.pole if h.w > 0.002 else Vector3.ZERO
		h.key = key
		h.k = 0.0
		h.takes = takes
	var e := TrooperRig.ease(h.k)
	h.now = [(h.from[0] as Vector3).lerp(at[0], e), (h.from[1] as Vector3).normalized().slerp((at[1] as Vector3).normalized(), e),
		(h.from[2] as Vector3).normalized().slerp((at[2] as Vector3).normalized(), e), lerpf(h.from[3], at[3], e)]
	var hooks := [h.from[4] if h.from.size() > 4 else -1.0, at[4] if at.size() > 4 else -1.0]
	if maxf(hooks[0], hooks[1]) >= 0.0:
		h.now.append(lerpf(maxf(hooks[0], 0.0), maxf(hooks[1], 0.0), e))


## Back to whatever his clip does with them.
func free_up(which := ["l", "r"]) -> void:
	for s in which:
		var h: Hand = _hands[s]
		if h.key != "":
			h.key = ""
			h.from_w = h.w
			h.k = 0.0
			h.takes = 0.45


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
		h.w = lerpf(h.from_w, 0.0 if h.key == "" else 1.0, TrooperRig.ease(h.k))
		if h.w <= 0.002 or h.now.is_empty():
			continue
		if h.key != "":
			# (from one thing to the next his elbow takes as long as his hand)
			h.pole = (elbows.get(h.key, Vector3(0.85, -0.45, -0.3)) as Vector3).normalized()
			if h.pole_from != Vector3.ZERO:
				h.pole = h.pole_from.lerp(h.pole, TrooperRig.ease(h.k))
		var elbow := h.pole
		if s == "r":
			elbow.x *= -1.0
		rig.lay_hand(s, me * (h.now[0] as Vector3), b * (h.now[1] as Vector3), b * (h.now[2] as Vector3), elbow, h.now[3], h.now[4] if h.now.size() > 4 else -1.0, h.w)
