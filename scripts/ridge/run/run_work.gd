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
## in, out: seconds he takes to get down there and up again, if he takes his
## time. over: how far his head goes from where he stands, if he leans in.
## by: a place his hands go round by, on their way there and back. reach: how
## far they go from his shoulders, if that is more than FAR.
## else: in place of then, if he was taken off it. sure: a hit doesn't do that.
## After the grip a hand can have what RunHands.bare_at has there: its fingers,
## one by one, and which way his elbow goes.
## All of it in the world's space.

const IN := 0.38                 ## seconds until his hands are there
const OUT := 0.42
const FAR := 0.60                ## metres from the shoulder: further than that no hand goes
const UP_LOOKS := -0.32          ## how far down he still looks as he gets up from somebody

var part: RunPart
var on := false
var k := 0.0                     ## how far it is
var held := 0.0                  ## how far his hands are up: 0 to 1
var eye := Transform3D.IDENTITY  ## where his eyes are in this frame
var _job := {}
var _goes := 0.0                 # 1 he's at it, -1 he's had enough
var _done := false
var _bare := false
var _lent := Callable()          # while he walks about with something in his hands
var _was := {}                   # how he stood as he began, or as he had enough
var _knee := false               # it's on the ground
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
	_knee = false
	k = 0.0
	held = 1.0 if _lent.is_valid() else 0.0
	_lent = Callable()
	var w := part.walk
	_stood(w)
	if job.has("in") and job.has("stand"):
		_job["in"] = float(job["in"]) + 0.42 * maxf(0.0, _way_there(1.0).length_to - 0.6)
	w.held = true
	w.low = false
	part._throw = -1.0               # (not thrown yet: it stays with him)
	part.hands.let_be()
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
	if _goes > 0.0 and not _done and held > 0.5 and (hold and not bool(h.get("use", false)) or part.you.since < 0.1 and not _job.get("sure", false)):
		_enough(w)
	held = clampf(held + _goes * dt / float(_job.get("in", IN) if _goes > 0.0 else _job.get("out", OUT)), 0.0, 1.0)
	if _goes > 0.0 and held >= 1.0:
		k = minf(1.0, k + dt / maxf(float(_job.get("secs", 1.0)), 0.01))
		if _job.has("each"):
			(_job.each as Callable).call(k)
		if k >= 1.0:
			_done = true
			_enough(w)
	_ring.k = k
	_ring.show_to = 1.0 if hold and _goes > 0.0 else 0.0
	if _job.has("in"):
		_gets_down(w, dt)
	else:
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
		w.pos = w.pos.lerp(Vector3(s.x, part.place.stands(s.x, s.z, w.pos.y), s.z), 1.0 - exp(-7.0 * dt))
	var to: Vector3 = (_job.at as Vector3) - (w.pos + Vector3.UP * w.tall)
	var soft := 1.0 - exp(-8.0 * dt)
	w.yaw = lerp_angle(w.yaw, atan2(-to.x, -to.z), soft)
	w.pitch = lerpf(w.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.35, 1.35), soft)


func _stood(w: RunWalk) -> void:
	_was = {"pos": w.pos, "yaw": w.yaw, "pitch": w.pitch, "tall": w.tall, "held": held}


func _enough(w: RunWalk) -> void:
	_goes = -1.0
	_stood(w)


## The same, by somebody who takes his time: he bends his knees, one of them
## comes down, and he leans over; and up again the way he came.
func _gets_down(w: RunWalk, dt: float) -> void:
	w.vel = Vector3.ZERO
	w.going = 0.0
	var tall: float = _job.get("tall", HubWalk.EYE)
	var over: Vector3 = _job.get("over", Vector3.ZERO)
	var at: Vector3 = _job.at
	var stand: Vector3 = _job.get("stand", _was.pos if _goes > 0.0 else w.pos)
	if _goes < 0.0:
		_steps(w, 0.0, dt)
		var up := 1.0 - held / maxf(float(_was.held), 0.01)
		w.tall = lerpf(_was.tall, HubWalk.EYE, TrooperRig.ease(up, 0.05, 1.0))
		w.pitch = lerpf(_was.pitch, maxf(_was.pitch, UP_LOOKS), TrooperRig.ease(up, 0.25, 1.0))
		var back := part.place.keep_out(Vector2(stand.x, stand.z), HubWalk.BODY, stand.y) as Vector2
		w.pos = (_was.pos as Vector3).lerp(Vector3(back.x, part.place.stands(back.x, back.y, (_was.pos as Vector3).y), back.y), TrooperRig.ease(up, 0.0, 0.8))
		return
	var before := w.pos
	var p: Vector2 = _way_there(TrooperRig.ease(held, 0.0, 0.85)).at
	w.pos = Vector3(p.x, part.place.stands(p.x, p.y, w.pos.y), p.y) + over * TrooperRig.ease(held, 0.25, 1.0)
	_steps(w, before.distance_to(w.pos), dt)
	var knee := 0.60 * TrooperRig.ease(held, 0.0, 0.60) + 0.40 * TrooperRig.ease(held, 0.48, 1.0)
	w.tall = lerpf(_was.tall, tall, knee) - 0.016 * sin(PI * clampf((held - 0.56) / 0.24, 0.0, 1.0)) + 0.0035 * sin(part.clock * 1.9) * held
	if not _knee and held > 0.56 and tall < 1.1:
		_knee = true
		Sfx.play("step_ground", -15.0, 0.08, 0.72)
		Sfx.play("armour_move", -14.0, 0.1, 0.95)
	var to := at - (w.pos + Vector3.UP * w.tall)
	var looks := TrooperRig.ease(held, 0.0, 0.8)
	w.yaw = lerp_angle(_was.yaw, atan2(-to.x, -to.z), looks)
	w.pitch = lerpf(_was.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.35, 1.35), looks)


## How far he is, that part of the way: at, on the ground, and length_to, the
## metres of all of it. (Round whom he has before him, not over him.)
func _way_there(k_: float) -> Dictionary:
	var at: Vector3 = _job.at
	var stand: Vector3 = _job.get("stand", _was.pos)
	var a := Vector2(_was.pos.x - at.x, _was.pos.z - at.z)
	var b := Vector2(stand.x - at.x, stand.z - at.z)
	var mid := Vector2(at.x, at.z)
	if a.length() < 0.2 or b.length() < 0.2:
		return {"at": mid + a.lerp(b, k_), "length_to": a.distance_to(b)}
	var turns := angle_difference(a.angle(), b.angle())
	return {"at": mid + Vector2.from_angle(a.angle() + turns * k_) * lerpf(a.length(), b.length(), k_),
		"length_to": Vector2(turns * (a.length() + b.length()) * 0.5, a.length() - b.length()).length()}


## His steps, as far as he takes any.
func _steps(w: RunWalk, moved: float, dt: float) -> void:
	var fast := moved / maxf(dt, 0.0001)
	var was := floori(w._bob / PI)
	w._bob += moved / RunWalk.STEP * PI
	w._stride = lerpf(w._stride, clampf(fast / RunWalk.PACE, 0.0, 1.0) * (1.0 - held), 1.0 - exp(-10.0 * dt))
	if floori(w._bob / PI) != was and fast > 0.6:
		part._step(fast)


## Where his hands are, once he has his eyes where they are for this frame.
func tick(e: Transform3D) -> void:
	eye = e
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
		var hangs := RangeHands._lying(Vector3(0, 0.2, -1), Vector3(-s, 0, 0))
		var g: Array = (where as Callable).call(side, k) if where is Callable else []
		if g.is_empty():
			h.bare_at[side] = [low, hangs, 0.4]
			continue
		var inv := e.affine_inverse()
		var root := RunFists.SHOULDER * Vector3(s, 1, 1)
		var p := inv * (g[0] as Vector3)
		var most: float = _job.get("reach", FAR)
		if p.distance_to(root) > most:
			p = root + (p - root).normalized() * most
		var from := low
		if _job.has("by") and on:
			var by: Vector3 = inv * (_job.by as Vector3)
			from = low.lerp(by, there)
			p = by.lerp(p, there)
		p = from.lerp(p, there)
		var turn := e.basis * Basis(hangs.slerp(RangeHands._lying(inv.basis * (g[1] as Vector3), inv.basis * (g[2] as Vector3)), smoothstep(0.0, 0.85, there)))
		var lies := h.wrist(side, e * root, e * p, turn.z, turn.y, g[5] if g.size() > 5 else Vector3.ZERO)
		h.bare_at[side] = [p, RangeHands._lying(inv.basis * (lies[0] as Vector3), inv.basis * (lies[1] as Vector3)), float(g[3])]
		if g.size() > 4:
			h.bare_at[side].append_array([g[4], inv.basis * (g[5] as Vector3)])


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
	if then is Callable and (then as Callable).is_valid():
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


# ================================================================ a man who lies there

## A hand that feels for a pulse: two fingers out, the others half shut.
const FEELS := [Vector3(0.10, 0.10, 0.0), Vector3(-0.10, -0.30, -0.30), Vector3(-0.12, -0.30, -0.30), Vector3(0.25, 0.50, 0.40), Vector3(0.30, 0.60, 0.50)]
const TIPS := Vector3(0.0073, 0.0226, 0.110)     ## between those two fingertips, from the middle of his palm: to the side, out of it, along his fingers
const TIP := 0.0062              # half as thick as one of them
const KNEELS := 0.40             ## metres from there
const KNEELING := 0.54           ## his eyes over the place on his neck
const ELBOW := Vector3(0.90, -0.45, 0.10)        # which way it goes, before his eyes


## Down on one knee by him, two fingers on his neck under the edge of the
## helmet, and up again.
func feels_for(r: TrooperRig, then := Callable(), or_else := Callable()) -> void:
	var spot := RunDead.pulse(r, part.walk.pos)
	var at: Vector3 = spot.at
	var out: Vector3 = spot.out
	var stand := at + (spot.side as Vector3) * KNEELS
	var free: Vector2 = part.place.keep_out(Vector2(stand.x, stand.z), 0.2, part.walk.pos.y)
	stand = Vector3(free.x, part.place.stands(free.x, free.y, part.walk.pos.y), free.y)
	at_it({"at": at, "stand": stand, "tall": clampf(at.y - stand.y + KNEELING, 0.66, 0.90), "in": 1.15, "secs": 2.0, "out": 1.0,
		"hands": func(side: String, k_: float) -> Array:
			return [] if side == "l" else _two_fingers(at, out, k_),
		"then": then, "else": or_else})


## The palm behind two fingertips on a place, the wrist as straight as that goes.
func _two_fingers(at: Vector3, out: Vector3, k_: float) -> Array:
	# (they come down on it, find it, and lie still)
	var off := 1.0 - TrooperRig.ease(held, 0.70, 1.0)
	var finds := TrooperRig.ease(k_, 0.10, 0.24) - 0.55 * TrooperRig.ease(k_, 0.30, 0.42)
	var along := out.cross(eye.basis.x).normalized()
	var tip := at + out * (TIP - 0.0025 * TrooperRig.ease(k_, 0.0, 0.10) + 0.055 * off + 0.003 * sin(PI * clampf((k_ - 0.10) / 0.14, 0.0, 1.0))) + along * 0.010 * finds
	var root := eye * RunFists.SHOULDER
	var elbow := eye.basis * ELBOW
	var way := (tip - root).normalized()
	var palm := Vector3.ZERO
	var where := tip
	for i in 5:
		# (neither along the skin nor straight into it)
		var into := asin(clampf(-way.dot(out), -1.0, 1.0))
		var flat := (way + out * way.dot(out) * -1.0).normalized()
		var lies := clampf(into, 0.10, 0.60)
		way = flat * cos(lies) - out * sin(lies)
		palm = (-out + way * way.dot(out)).normalized()
		where = tip - (palm.cross(way) * TIPS.x + palm * TIPS.y + way * TIPS.z)
		if i < 4:
			way = part.hands.fore_way("r", root, where - way * RunHands.WRIST.y - palm * RunHands.WRIST.x, elbow)
	return [where, way, palm, 0.3, FEELS, elbow]
