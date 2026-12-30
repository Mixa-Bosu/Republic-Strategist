class_name RunWork
extends RefCounted
## Rook has both hands at something: a man's neck, a beam, a ladder. His rifle
## goes out of the way, he gets down before it (or stays up), his hands do what
## there is to do, and he is up again. What takes long goes on only while you
## hold the key, and a ring fills round the middle of the picture; let go, or be
## hit, and he has his rifle back.
##
##   part.work.at_it({"at": neck, "stand": where, "tall": 0.7, "secs": 1.8,
##       "hands": func(side: String, k: float) -> Array: return [palm, fingers, the palm's way, grip],
##       "then": func() -> void: ...})
##
## at: what he looks at. stand: where he goes for it (or he stays). tall: how
## high his eyes are over the boards. hold: only while you hold the key. each:
## called with how far it is, 0 to 1. A hand it returns nothing for stays down.
## All of it in the world's space.

const IN := 0.38                 ## seconds until his hands are there
const OUT := 0.42
const FAR := 0.60                ## metres from the shoulder: further than that no hand goes

var part: RunPart
var on := false
var k := 0.0                     ## how far it is
var held := 0.0                  ## how far his hands are up: 0 to 1
var _job := {}
var _goes := 0.0                 # 1 he's at it, -1 he's had enough
var _done := false
var _bare := false
var _lent := Callable()          # while he walks about with something in his hands
var _ring: Ring


func _init(p: RunPart) -> void:
	part = p


## Round the middle: how much of it is done.
class Ring extends Control:
	var k := 0.0
	var show_to := 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0.0

	func _process(dt: float) -> void:
		modulate.a = move_toward(modulate.a, show_to, dt * 6.0)
		if modulate.a > 0.0:
			queue_redraw()

	func _draw() -> void:
		var m := size * 0.5
		var r := size.y * 0.030
		var w := size.y * 0.0046
		draw_arc(m, r, 0.0, TAU, 48, Color(0, 0, 0, 0.35), w * 1.7, true)
		draw_arc(m, r, 0.0, TAU, 48, Color(1, 1, 1, 0.18), w, true)
		if k > 0.0:
			draw_arc(m, r, -PI * 0.5, -PI * 0.5 + TAU * k, 48, Color(0.93, 0.96, 1.0, 0.95), w, true)


func at_it(job: Dictionary) -> void:
	if on:
		return
	on = true
	_job = job
	_goes = 1.0
	_done = false
	k = 0.0
	held = 1.0 if _lent.is_valid() else 0.0
	_lent = Callable()
	var w := part.walk
	w.held = true
	w.low = false
	part.hands.away = true
	if _ring == null:
		_ring = Ring.new()
		part.hud.add_child(_ring)


## His hands are on something while he walks about with it (an empty Callable:
## not any more).
func lends(hands: Callable) -> void:
	_lent = hands
	if not hands.is_valid() and not on:
		_back()


## Is he carrying something, or are they on something?
func full() -> bool:
	return _lent.is_valid()


## In place of what his keys do otherwise. False: he isn't at anything.
func acts(h: Dictionary, dt: float) -> bool:
	if not on:
		return false
	var w := part.walk
	var hold: bool = _job.get("hold", false)
	if _goes > 0.0 and not _done and held > 0.5 and (hold and not bool(h.get("use", false)) or part.you.since < 0.1):
		_goes = -1.0
	held = clampf(held + _goes * dt / (IN if _goes > 0.0 else OUT), 0.0, 1.0)
	if _goes > 0.0 and held >= 1.0:
		k = minf(1.0, k + dt / maxf(float(_job.get("secs", 1.0)), 0.01))
		if _job.has("each"):
			(_job.each as Callable).call(k)
		if k >= 1.0:
			_done = true
			_goes = -1.0
	_ring.k = k
	_ring.show_to = 1.0 if hold and _goes > 0.0 else 0.0
	_looks(w, dt)
	w._leans(dt)
	if _goes < 0.0 and held <= 0.0:
		_ends()
	return true


func _looks(w: RunWalk, dt: float) -> void:
	var up := 0.0 if _goes > 0.0 else 1.0
	var tall: float = _job.get("tall", HubWalk.EYE)
	w.tall = lerpf(w.tall, lerpf(tall, HubWalk.EYE, up), 1.0 - exp(-(8.0 if up < 0.5 else 5.0) * dt))
	w.vel = Vector3.ZERO
	w.going = 0.0
	w._stride = lerpf(w._stride, 0.0, 1.0 - exp(-10.0 * dt))
	if up > 0.5:
		return
	if _job.has("stand"):
		var s: Vector3 = _job.stand
		w.pos = w.pos.lerp(Vector3(s.x, part.place.lie(s.x, s.z), s.z), 1.0 - exp(-7.0 * dt))
	var to: Vector3 = (_job.at as Vector3) - (w.pos + Vector3.UP * w.tall)
	var soft := 1.0 - exp(-8.0 * dt)
	w.yaw = lerp_angle(w.yaw, atan2(-to.x, -to.z), soft)
	w.pitch = lerpf(w.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.35, 1.35), soft)


## Where his hands are, once he has his eyes where they are for this frame.
func tick(e: Transform3D) -> void:
	var there := smoothstep(0.35, 1.0, held)
	var where: Variant = _job.get("hands")
	if _lent.is_valid():
		there = 1.0
		where = _lent
	elif not on or held <= 0.02:
		if _bare:
			_back()
		return
	var h := part.hands
	if not _bare:
		if there <= 0.0 and part.rifle != "" and _goes > 0.0:
			return                # (the rifle goes down first)
		_bare = true
		h.bare = true
		h.carry = 0.0
		if h.key != "" and h._guns.has(h.key):
			(h._guns[h.key].node as Node3D).visible = false
		h.visible = true
	part.fists._k = 0.0
	for side: String in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var low := Vector3(0.22 * s, -0.66, -0.24)
		var g: Array = (where as Callable).call(side, k) if where is Callable else []
		if g.is_empty():
			h.bare_at[side] = [low, RangeHands._lying(Vector3(0, 0.2, -1), Vector3(-s, 0, 0)), 0.4]
			continue
		var inv := e.affine_inverse()
		var root := RunFists.SHOULDER * Vector3(s, 1, 1)
		var p := inv * (g[0] as Vector3)
		if p.distance_to(root) > FAR:
			p = root + (p - root).normalized() * FAR
		h.bare_at[side] = [low.lerp(p, there), RangeHands._lying(inv.basis * (g[1] as Vector3), inv.basis * (g[2] as Vector3)), float(g[3])]


func _back() -> void:
	if not _bare:
		return
	_bare = false
	var h := part.hands
	h.bare_at = {}
	if part.rifle != "":
		h.bare = false
		h._up = 0.0
		if h._guns.has(h.key):
			(h._guns[h.key].node as Node3D).visible = true
	elif part.fists.up:
		h.bare = true
	else:
		h.bare = false
		h.clear()


func _ends() -> void:
	on = false
	held = 0.0
	part.walk.held = false
	part.hands.away = false
	_back()
	var then: Variant = _job.get("then") if _done else _job.get("else")
	_job = {}
	if then is Callable:
		(then as Callable).call()


## As the part starts again.
func reset() -> void:
	_back()
	on = false
	held = 0.0
	_job = {}
	_lent = Callable()
	if _ring != null:
		_ring.show_to = 0.0
