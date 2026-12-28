class_name PackUp
extends RefCounted
## Detonators out of a case and into a man's pack. He turns his back and stands
## still, his rifle in his hands, and looks over his shoulder at it; the other
## one lets his own hang, lifts the lid of the pack up to the back of the first
## one's head, takes them out of the case one after the other, pushes each down
## into it, brings the lid down again and pats it. (Casper, Dec 28: "there is a
## weird animation, and they hover, id like it to be that they shove them in a
## backpack", and "it should open and flip up toward the back of the head".)
##
##   var p := PackUp.new(place, giver, carrier, charges)     charges: the ones in the case, in the order he takes them
##   p.tick(dt)      `began` once he starts, `over` when his hands are his own again

const TRIP := 1.52             # seconds from one to the next
## How a charge lies in his right palm (x to his little finger, y out of the
## palm, z along the fingers): he has it by its top edge, his fingers down the
## far side of it and his thumb down the near one.
const TILT := 38.0
const EDGE := Vector3(0.0, 0.074, 0.040)       # his palm, from its middle
const GRIP := 0.52
const OVER_CASE := Vector3(0.85, 0.35, -0.4)   # which way his elbow goes (CrewHands: as if it were his left)
const OVER_PACK := Vector3(0.9, -0.45, 0.05)
const DOWN := 0.15                             # metres he comes down who has it on his back
const WRIST := Vector2(48.0, 24.0)             # degrees his wrist gives (TrooperRig.wrist_most)

signal began
signal over

var place: LivePlace
var gives: LiveMan
var has: LiveMan
var charges: Array = []
var pack: LivePack
var t := -1.0                  # seconds since he began (below 0: they aren't there yet)
var ended := false
var look_at := Vector3.ZERO    # the case
var _i := -1                   # the one he is at
var _held: Node3D
var _hold := Transform3D.IDENTITY
var _here := Transform3D.IDENTITY
var _patted := false
var _stops := INF


func _init(p: LivePlace, giver: LiveMan, carrier: LiveMan, from: Array, case_at: Vector3) -> void:
	place = p
	gives = giver
	has = carrier
	charges = from
	look_at = case_at
	var a := deg_to_rad(TILT)
	var y := Vector3(0, -cos(a), sin(a))
	var z := Vector3(0, -sin(a), -cos(a))
	_hold = Transform3D(Basis(y.cross(z), y, z), EDGE).affine_inverse()


## How long all of it takes.
func takes() -> float:
	return 1.15 + charges.size() * TRIP + SHUTS


func _at(i: int) -> float:
	return 1.15 + i * TRIP


func start() -> void:
	t = 0.0
	pack = LivePack.of(has.man)
	has.pose = "rifle_idle" if has.armed() else "unarmed_idle"
	has._play(has.pose, 0.5)
	gives.pose = "unarmed_idle"
	gives._play(gives.pose, 0.5)
	ShipHands.on_rig(gives.man).arms.wrist = WRIST
	began.emit()


func tick(dt: float) -> void:
	if ended:
		return
	for m: LiveMan in [gives, has]:
		if m == null or m.man == null or not is_instance_valid(m.man):
			stop()
			return
	if t < 0.0:
		if gives.arrived and has.arrived and gives.doing == LiveMan.STAND and has.doing == LiveMan.STAND:
			start()
		return
	if gives.doing == LiveMan.GO or has.doing == LiveMan.GO:
		stop()        # (they have been sent off)
		return
	t += dt
	var mine := ShipHands.on_rig(gives.man)
	var his := ShipHands.on_rig(has.man)
	if gives.man.can_sling():
		gives.man.on_back = true       # (on his back, not hanging about behind him)
	else:
		gives.man.slung = move_toward(gives.man.slung, 1.0, dt / 0.55)
	if pack != null:
		pack.tick(dt)
	has.look = look_at + Vector3(0, 0.5, 0)
	if t > 0.2 and t < 1.15:
		his.sink = DOWN
		his.lean = 6.0
	if t > 0.40 and t < 1.55 and pack != null and mine.does("l") != "lifts":
		# His left hand under the edge of the lid, and up with it to the back of his head ...
		mine.to("l", "lifts", _lifts, 0.5, LIFTS)
	elif t > 1.55 and mine.does("l") != "lid" and _i < charges.size():
		# ... and then on the side of the pack.
		mine.to("l", "lid", _on_lid, 0.5, Vector3(0.75, -0.55, 0.1))
	if t > 0.92 and pack != null and _i < charges.size():
		pack.opens(true)
	var i := clampi(int(floorf((t - 1.15) / TRIP)), -1, charges.size())
	if t < 1.15:
		i = -1
	var u := t - _at(maxi(i, 0))
	if i != _i:
		_i = i
		if i >= 0 and i < charges.size():
			_here = (charges[i] as Node3D).global_transform.orthonormalized()
	if i >= 0 and i < charges.size():
		var c: Node3D = charges[i]
		if not mine.busy("r"):
			mine.to("r", "charge", _hand_now, 0.42, OVER_CASE)
		var k := u / TRIP
		# (his elbow up behind it over the case; out beside him over the pack, or his
		# arm goes past his own chin)
		mine._jobs["r"][3] = OVER_CASE.lerp(OVER_PACK, maxf(smoothstep(TAKE + 0.12, OVER_IT - 0.1, u), 1.0 - smoothstep(0.12, TAKE - 0.04, u) if i > 0 else 0.0))
		mine.closed["r"] = 0.0
		if u >= TAKE and _held != c and k < 0.9 and c.visible:
			_held = c
			mine.keep(c, "r", _hold, 0.12)
			Sfx.play_at("charge_set", c, -17.0)
		if _held == c and u >= LEAVE:
			mine.drop(c)
			c.visible = false        # (it is in there)
			_held = null
			Sfx.play_at("job_cloth", has.rig, -9.0)
		var down := smoothstep(0.05, 0.34, k) * (1.0 - smoothstep(0.36, 0.62, k))
		mine.lean = lerpf(5.0, 27.0, down)
		mine.turn = lerpf(17.0, -20.0, down)
		gives.look = look_at if k < 0.38 else mouth().origin
		# (he gives at the knees, so that it is within reach; and he feels it)
		his.sink = DOWN
		his.lean = 9.0 if u > PUSH and u < LEAVE + 0.08 else 6.0
	elif i >= charges.size():
		mine.lean = 3.0
		mine.turn = 4.0
		gives.look = has
		if u > TO_LID:
			if pack != null:
				pack.opens(false)
		if not _patted and u > PAT + 0.08:
			_patted = true
			his.lean = 3.5
			Sfx.play_at("hit_armour_2", has.rig, -24.0)
		elif u > PAT + 0.23:
			his.lean = 0.0
			his.sink = 0.0
		if u > PAT + 0.35 and mine.busy("r"):
			mine.free_up("r")
			mine.free_up("l")
			mine.arms.takes_longer("r", 0.75)
			mine.arms.takes_longer("l", 0.6)
			mine.lean = 0.0
			mine.turn = 0.0
		if u > SHUTS - 0.05:
			stop()


const TAKE := 0.50             # seconds into a trip: he has it
const OVER_IT := 1.02          # it is over the pack
const PUSH := 1.10
const LEAVE := 1.27            # and let go
# ... and after the last one:
const TO_LID := 0.34           # his hand is on the lid's edge, and it comes down with it
const PAT := 0.94              # shut, and patted
const SHUTS := 2.15            # until his hands are his own


func mouth() -> Transform3D:
	if pack != null:
		return pack.mouth()
	var b := has.rig.global_basis.orthonormalized()
	return Transform3D(b, has.man.bone_pos("chest") - b.z * 0.22 + Vector3.UP * 0.05)


## Where the charge is that he has in his hand, all the way: up out of the foam,
## round to the pack, over it, and down in. (His hand is where it has to be for
## that.)
func _charge_at(i: int, u: float) -> Transform3D:
	var m := mouth()
	var up := Vector3.UP
	# (its near side to him who packs it: he stands behind that pack, and his hand
	# doesn't turn round on the way from the case)
	var in_way := Basis(-m.basis.x, m.basis.y, -m.basis.z).orthonormalized()
	# [when, where, how it lies]
	# (halfway he has it out before him, not past his own visor)
	var half := (_here.origin + up * 0.15).lerp(m.origin + in_way.y * 0.11, 0.5)
	var off := half - gives.rig.global_position
	half += Vector3(off.x, 0, off.z).normalized() * 0.13 - up * 0.05
	var keys := [
		[0.0, m.origin + in_way.y * 0.12, in_way] if i > 0 else [0.0, _here.origin + up * 0.22, _here.basis],
		[TAKE - 0.15, _here.origin + up * 0.10, _here.basis],
		[TAKE + 0.03, _here.origin, _here.basis],
		[TAKE + 0.20, _here.origin + up * 0.15, _here.basis],
		[(TAKE + 0.20 + OVER_IT) * 0.5, half, _here.basis.slerp(in_way, 0.5)],
		[OVER_IT, m.origin + in_way.y * 0.11, in_way],
		[LEAVE - 0.03, m.origin - in_way.y * 0.062, in_way],
		[LEAVE + 0.04, m.origin - in_way.y * 0.062, in_way],
		[TRIP, m.origin + in_way.y * 0.12, in_way],
	]
	if u >= TRIP:
		return Transform3D(keys[-1][2], keys[-1][1])
	var k := 0
	while k < keys.size() - 2 and u > float(keys[k + 1][0]):
		k += 1
	var a: Array = keys[k]
	var b: Array = keys[k + 1]
	var s := clampf((u - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var span := float(b[0]) - float(a[0])
	var va := _speed(keys, k) * span
	var vb := _speed(keys, k + 1) * span
	var p := (a[1] as Vector3) * (2.0 * s * s * s - 3.0 * s * s + 1.0) + va * (s * s * s - 2.0 * s * s + s) \
		+ (b[1] as Vector3) * (-2.0 * s * s * s + 3.0 * s * s) + vb * (s * s * s - s * s)
	var way := (a[2] as Basis).get_rotation_quaternion().slerp((b[2] as Basis).get_rotation_quaternion(), smoothstep(0.0, 1.0, s))
	return Transform3D(Basis(way), p)


## How fast it goes past one of them: through the ones on its way, and still where it is taken and left.
static func _speed(keys: Array, k: int) -> Vector3:
	if k <= 0 or k >= keys.size() - 1 or k in [2, 6, 7]:
		return Vector3.ZERO
	return ((keys[k + 1][1] as Vector3) - (keys[k - 1][1] as Vector3)) / (float(keys[k + 1][0]) - float(keys[k - 1][0]))


## His right hand (CrewHands.on, in his own frame).
func _hand_now() -> Array:
	var me := gives.rig.global_transform
	var u := t - _at(maxi(_i, 0))
	var x: Transform3D
	var shut := GRIP
	if _i >= charges.size():
		# (on the upper edge of the lid, down with it, and flat on it, twice)
		var m := mouth()
		var on_edge := (pack.edge() if pack != null else m.origin) - m.basis.x * 0.045 + Vector3.UP * 0.016 - m.basis.z * 0.022
		var pat := 0.05 * smoothstep(PAT - 0.10, PAT, u) * (1.0 - smoothstep(PAT + 0.02, PAT + 0.10, u))
		pat += 0.045 * smoothstep(PAT + 0.12, PAT + 0.20, u) * (1.0 - smoothstep(PAT + 0.22, PAT + 0.30, u))
		var flat := m.origin - m.basis.x * 0.02 + m.basis.y * (0.02 + pat)
		var q := smoothstep(TO_LID + 0.30, PAT, u)
		return _mine(me, on_edge.lerp(flat, q), (m.basis.z * 0.9 + m.basis.x * 0.25).normalized(), Vector3.DOWN.slerp(-m.basis.y, q), lerpf(0.26, 0.08, q))
	x = _charge_at(maxi(_i, 0), u) * _hold.affine_inverse()
	shut = lerpf(0.22, GRIP, smoothstep(TAKE - 0.16, TAKE + 0.04, u) * (1.0 - smoothstep(LEAVE - 0.03, LEAVE + 0.10, u)))
	return _mine(me, x.origin, x.basis.z, x.basis.y, shut)


## His left one: its fingertips under the loose edge of the lid, then against the
## inside of it, all the way up.
func _lifts() -> Array:
	var m := mouth()
	if pack == null:
		return _on_lid()
	var up := Vector3.UP
	var on := Vector3(m.basis.z.x, 0, m.basis.z.z).normalized()
	var k := TrooperRig.ease(pack.open)
	var edge := pack.edge()
	var to_hinge := (pack.lid.global_position - edge).normalized()
	var under := to_hinge.cross(m.basis.x.normalized())          # (out of its inside)
	under *= signf(-under.dot(pack.lid.global_basis.y))
	# (shut, his hand is up against the back of the pack; standing, it leans on the lid)
	var low := edge + m.basis.x * 0.045 - up * 0.066 - on * 0.088
	var tip := edge + m.basis.x * 0.045 + to_hinge * 0.045 + under * (LivePack.THICK + 0.008)
	var a := deg_to_rad(lerpf(0.0, 34.0, k))
	var fingers := up * cos(a) + on * sin(a)
	var palm := on * cos(a) - up * sin(a)
	ShipHands.on_rig(gives.man)._jobs["l"][3] = LIFTS.lerp(Vector3(0.4, -1.0, -0.1), k)
	return _mine(gives.rig.global_transform, low.lerp(tip - fingers * REACH.x - palm * REACH.y, k), fingers, palm, 0.10)


const LIFTS := Vector3(0.8, -0.75, -0.1)       # his elbow meanwhile
const REACH := Vector2(0.102, 0.036)           # from the middle of his palm to his fingertips: along it, and out of it

## ... and then on the left edge of the pack.
func _on_lid() -> Array:
	var m := mouth()
	var wide := pack.wide if pack != null else 0.2
	var at := m.origin + m.basis.x * (wide * 0.5 + 0.035) - m.basis.y * 0.045 - m.basis.z * 0.055
	return _mine(gives.rig.global_transform, at, (m.basis.z * 0.75 + m.basis.y * 0.6).normalized(), (-m.basis.x).normalized(), 0.3)


static func _mine(me: Transform3D, at: Vector3, fingers: Vector3, palm: Vector3, shut: float) -> Array:
	var b := me.basis.orthonormalized().inverse()
	return [me.affine_inverse() * at, b * fingers, b * palm, shut]


## All of it is over, or they have been sent off.
func stop() -> void:
	if ended:
		return
	ended = true
	for m: LiveMan in [gives, has]:
		if m == null or m.man == null or not is_instance_valid(m.man):
			continue
		var h := ShipHands.on_rig(m.man)
		h.free_up()
		h.arms.wrist = Vector2.ZERO
		h.lean = 0.0
		h.sink = 0.0
		h.turn = 0.0
		m.look = null
		if m.pose != "":
			m.pose = ""
			if m.doing == LiveMan.STAND:
				m._stand(0.6)
	if _held != null and is_instance_valid(_held):
		ShipHands.on_rig(gives.man).drop(_held)
		_held.visible = false
	if pack != null and is_instance_valid(pack):
		pack.whole()
	pack = null
	over.emit()


## His rifle comes round to his hands again.
func arms_again(dt: float) -> bool:
	if gives == null or gives.man == null or not is_instance_valid(gives.man) or gives.man.slung <= 0.0:
		return false
	gives.man.on_back = false
	if not gives.man.can_sling():
		gives.man.slung = move_toward(gives.man.slung, 0.0, dt / 0.5)
	return true
