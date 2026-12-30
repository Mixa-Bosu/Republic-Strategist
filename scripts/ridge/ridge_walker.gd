class_name RidgeWalker
extends SoiMan
## Private Rook out on the wire: by daylight with a can of soup by its handle
## (`takes_can`), in the dark with his rifle. He walks, and doesn't run much: it
## is mud, and one can see as far as the next stake.
##
##   you.takes_can(can)                       in his right hand from now on
##   you.puts_can(transform)                  down there, his hand still on the handle
##   you.lifts_can()
##   you.ladles(mug)                          while it stands there: soup into that one

const WALK := 1.75               ## metres a second, with the can, and at a trot
const TROT := 3.0
const PUT_DOWN := 0.55          ## seconds till the can stands where he puts it
const HANDLE := 0.372            ## how high its handle is over its foot
const CLEAR_OF := 0.22             ## metres from the middle of the can to the middle of his thigh as he kneels with it

var can: Node3D
var empty := false               ## nothing in his hands: he goes as he does with the can
var _can_to: Variant = null      # Transform3D: where it stands, or null: in his hand
var _spot := Transform3D.IDENTITY       # ... and where that was, till it's in his hand again
var _can_k := 0.0                # how far it is on its way there
var _aside := 0.0                # metres he holds it further out than he would, clear of his thigh
var _dangle := Vector2.ZERO      # how it hangs out of the straight (radians: ahead, to his right)
var _dangle_v := Vector2.ZERO
var _was_v := Vector3.ZERO
var _stride := 0.0
var _stood := false              # it's down, and he has let go of it
var _takes := -1.0               # seconds till his hand is on its hoop to lift it, -1: he isn't at that
var _low := 0.0                  # how far down he is for the ladle: he stays there till it's back
var _serves := {}                # {t: seconds at it, mug, over: where the bowl of the ladle goes to (world)}


func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at_: Transform3D) -> VetDashMan:
	super(r, p, s, at_)
	var b := RidgeOver.Treads.new(r)
	b.trails = 0.17
	b.walker = self
	r.body.boots = b
	return self


func takes_can(c: Node3D) -> void:
	can = c
	_can_to = null
	_can_k = 0.0
	reach("r", _on_handle, 0.02)


func puts_can(at_: Transform3D) -> void:
	_can_to = at_
	_spot = at_
	_stood = false
	bend = true


func lifts_can() -> void:
	bend = true
	_takes = TO_HOOP
	reach("r", _on_handle, TO_HOOP)


## Seconds from when his right hand sets off for the ladle: he has it, it's over
## the mug, that's full, it's upright again, and back in the can.
const LADLES := [0.56, 1.24, 1.58, 1.76, 2.38]
const POURS := 1.02              ## radians he tips it, to his right
const TO_HOOP := 0.38           ## seconds till his hand is back on the can's hoop

const IDLE_LOW := 0.09           ## ... and when he only kneels there
const LOW := 0.50                ## radians he bends down to the can for it, or more if his arm needs it

func ladles(mug: Node3D) -> void:
	_stood = true
	_serves = {"t": 0.0, "mug": mug, "over": mug.global_position}
	bend = true
	reach("r", _on_ladle, LADLES[0])


## Seconds till he can start on the next mug.
func till_free() -> float:
	return maxf((1.0 - _can_k) * PUT_DOWN, 0.0 if _serves.is_empty() else LADLES[4] - float(_serves.t) + 0.05)


func _over_mug() -> Vector3:
	return (_serves.mug as Node3D).global_position + Vector3.UP * 0.128 - right() * 0.046


func _tips(k: float) -> float:
	return smoothstep(LADLES[1] - 0.12, LADLES[1] + 0.14, k) * (1.0 - smoothstep(LADLES[2] - 0.04, LADLES[3] + 0.04, k))


## Where the ladle is by then: up out of the can, over in a bow, tipped, back.
func _ladle_at(k: float) -> Transform3D:
	var rests := can.global_transform * RidgeKit.LADLE_RESTS
	var u := smoothstep(LADLES[0], LADLES[1], k) * (1.0 - smoothstep(LADLES[3] - 0.08, LADLES[4], k))
	var high := can.global_position + Vector3.UP * 0.52 + right() * 0.11 + fore() * 0.05
	var p := rests.origin * (1.0 - u) * (1.0 - u) + high * 2.0 * u * (1.0 - u) + (_serves.over as Vector3) * u * u
	var tips := _tips(k)
	var q := rests.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, yaw), smoothstep(0.0, 0.55, u))
	return Transform3D(Basis(q) * Basis(Vector3.BACK, POURS * tips), p)


## It stands there: his arm over his knee, and his back comes up again.
func _hand_rests() -> void:
	reach("r", _on_thigh, 0.55)


func _on_thigh() -> Array:
	var r := right()
	var f := fore()
	return [part("l_calf") + Vector3.UP * 0.095 - f * 0.15 + r * 0.055, (f * 0.72 - r * 0.62 + Vector3.DOWN * 0.18).normalized(), (Vector3.DOWN * 0.96 + f * 0.1).normalized(), 0.22, (r * 0.85 + Vector3.DOWN * 0.35 - f * 0.25).normalized()]


## (His right hand doesn't let go of the can when he's done here.)
func let_hand(s: String, secs := 0.4) -> void:
	if s != "r" or not laden():
		super(s, secs)


## His fist round its handle, his thumb at the top of it.
func _on_ladle() -> Array:
	var l := _ladle_at(float(_serves.get("t", 0.0)))
	var b := l.basis
	# (his elbow comes up and out as he tips it)
	var elbow := (Vector3.DOWN * 0.8 + right() * 0.55 - fore() * 0.15).lerp(right() + Vector3.DOWN * 0.15 - fore() * 0.25, _tips(float(_serves.get("t", 0.0))))
	return [l * Vector3(-0.020, RidgeKit.LADLE_GRIP, -RidgeKit.LADLE_BACK), (b.z - b.y * 0.30).normalized(), b.x, 0.92, elbow.normalized()]


func _dips(dt: float) -> void:
	var l: Node3D = can.get_meta("ladle")
	var pours: MeshInstance3D = l.get_meta("pours")
	pours.visible = false
	if _serves.is_empty():
		return
	var k: float = _serves.t
	l.global_transform = _ladle_at(k)
	var out := k > LADLES[1] + 0.03 and k < LADLES[2] + 0.02
	if out:
		# (from its lip down into the mug)
		var lip := l.global_transform * Vector3(-0.035, 0.029, 0)
		var deep := maxf(0.01, lip.y - (_serves.mug as Node3D).global_position.y - 0.07)
		pours.global_transform = Transform3D(Basis.from_scale(Vector3(1, deep, 1)), lip + Vector3.DOWN * deep * 0.5)
		pours.visible = true
	(l.get_meta("soup") as Node3D).visible = k < LADLES[1] + 0.10 or k > LADLES[4] - 0.1
	if k >= LADLES[4]:
		l.transform = RidgeKit.LADLE_RESTS
		_serves = {}
		_hand_rests()


## Carrying it, does he still have a hand for his rifle? No.
func laden() -> bool:
	return can != null


func _free(dt: float) -> void:
	if not laden() and not empty:
		super(dt)
		return
	foot_w = 0.0
	var w := want.limit_length(1.0)
	top = TROT if sprint else WALK
	var to := w * top
	vel = vel.move_toward(to, (5.5 if w.length() > 0.1 else 7.5) * dt)
	_move(dt)
	var v := vel.length()
	var off := 0.0
	if w.length() > 0.1:
		_swing(atan2(w.x, w.z), 8.0 if v > 0.5 else 10.0, 5.5, dt)
	elif turn_to is Vector3 and Vector2(turn_to.x - pos.x, turn_to.z - pos.z).length() > 0.05:
		var y := atan2(turn_to.x - pos.x, turn_to.z - pos.z)
		off = absf(angle_difference(yaw, y))
		_swing(y, 7.0, 4.0, dt)
	else:
		_swing(yaw, 9.0, 7.0, dt)
	# (with his legs: his right hand is ahead as his left boot comes down)
	_stride = lerp_angle(_stride + dt * v * 4.3, TAU * rig.clip_phase() + PI * 0.5, 1.0 - exp(-7.0 * dt)) if v > 0.25 else _stride
	if v > 2.35:
		_gait = "jog"
		_play("run/easy", clampf(v / 3.11, 0.7, 1.1), 0.3)
	elif v > 0.25 or off > 0.4:
		_gait = "walk"
		_play("walk/march", clampf(maxf(v, 0.8) / 1.41, 0.5, 1.45), 0.3)
	else:
		_gait = "stand"
		_play("gest/idle_neutral", 1.0, 0.4)
	sway.tip_to = fore() * 0.03 * clampf(v / TROT, 0.0, 1.0) - right() * 0.03
	sway.crouch_to = 0.02


var _elbows := {}                # hand -> which way its elbow goes (his own space)

## An elbow doesn't swing round from one frame to the next. (With his arm nearly
## straight, what a wrist can do tells it now this way and now that.)
func _arms(dt: float) -> void:
	super(dt)
	for s in ["l", "r"]:
		var h: Array = rig.body.hands.get(s, []) if rig.body != null else []
		if h.is_empty():
			_elbows.erase(s)
			continue
		var to := (h[3].elbow as Vector3).normalized()
		var now := (_elbows.get(s, to) as Vector3).lerp(to, 1.0 - exp(-9.0 * dt))
		_elbows[s] = now.normalized() if now.length() > 0.05 else to
		h[3].elbow = _elbows[s]


func tick(dt: float) -> void:
	if not _serves.is_empty():
		_serves.t = float(_serves.t) + dt
		if float(_serves.t) < LADLES[2]:
			_serves.over = _over_mug()
	super(dt)
	if can != null and dt > 0.0:
		_carry(dt)
		_dips(dt)
		if _takes >= 0.0:
			_takes -= dt
			if _takes < 0.0:
				_can_to = null
				bend = false


## Down there by the can he takes his weight from one knee to the other.
func _standing_there(dt: float) -> void:
	if can != null:
		if _can_k >= 1.0 and not _stood and _takes < 0.0:
			_stood = true
			_hand_rests()
	super(dt)
	if can != null:
		# (not with his sway: that comes after his arms, and pulls his hands off what they hold)
		_low = move_toward(_low, IDLE_LOW + 0.035 * sin(clock * 0.6) if _serves.is_empty() else LOW, dt * (0.45 if _serves.is_empty() else 1.5))
		rig.body._lean_want = maxf(rig.body._lean_want, _low)
		if not _serves.is_empty():
			_low = rig.body._lean_want
		sway.tip_to += right() * 0.010 * sin(clock * 0.47)


## His right hand: round the handle, his arm nearly straight, a little out so
## that it doesn't knock against his leg.
func _on_handle() -> Array:
	var r := right()
	var f := fore()
	# (behind him as he walks; down on his knee it's out to the side, or it would flip over as he takes the can)
	var elbow := (r * 0.25 - f * 0.9 + Vector3.DOWN * 0.1).lerp(r * 0.85 - f * 0.25 + Vector3.DOWN * 0.35, TrooperRig.ease(_k))
	return [_handle_at() + r * _aside + Vector3.UP * 0.01, (Vector3.DOWN * 0.9 + f * 0.25 - r * 0.18).normalized(), (-r * 0.95 + Vector3.DOWN * 0.15).normalized(), 0.94, elbow.normalized()]


func _handle_at() -> Vector3:
	var v := clampf(speed / WALK, 0.0, 1.4)
	var low_ := TrooperRig.ease(_k)
	var hang := pos + right() * 0.275 + Vector3.UP * (0.775 - 0.27 * low_ + 0.010 * v * sin(_stride * 2.0)) + fore() * (0.035 + 0.13 * low_ + 0.045 * v * sin(_stride))
	if _can_k > 0.0:
		hang = hang.lerp(_spot * Vector3(0, HANDLE, 0), TrooperRig.ease(_can_k))
	return hang


## How far to the side the can has to go so that it doesn't get into his right
## thigh: metres.
func _off_his_leg() -> float:
	var foot := _handle_at() - Vector3.UP * HANDLE
	var p := Geometry3D.get_closest_points_between_segments(part("r_thigh"), part("r_calf"), foot, foot + Vector3.UP * 0.24)
	var off := p[1] - p[0]
	var clear := lerpf(0.17, CLEAR_OF, TrooperRig.ease(_k))
	var past := clear * clear - off.length_squared()
	return sqrt(pow(off.dot(right()), 2.0) + past) - off.dot(right()) if past > 0.0 else 0.0


func _carry(dt: float) -> void:
	_can_k = move_toward(_can_k, 1.0 if _can_to is Transform3D else 0.0, dt / PUT_DOWN)
	_aside = lerpf(_aside, _off_his_leg(), 1.0 - exp(-12.0 * dt))
	var acc := (vel - _was_v) / dt
	_was_v = vel
	var to := Vector2(acc.dot(fore()), acc.dot(right())) * -0.028 + Vector2(0.05 * sin(_stride + 0.7), 0.03 * sin(_stride * 0.5)) * clampf(speed / WALK, 0.0, 1.2)
	_dangle_v += ((to - _dangle) * 46.0 - _dangle_v * 4.2) * dt
	_dangle += _dangle_v * dt
	_dangle = _dangle.limit_length(0.42)
	var grip := part("r_palm")
	var b := Basis(Vector3.UP, yaw - PI * 0.5)           # (the ladle on the side away from his leg)
	b = Basis(right(), _dangle.x) * Basis(fore(), _dangle.y) * b
	var hangs := Transform3D(b, grip - b.y * HANDLE)
	if _can_k > 0.0:
		var e := smoothstep(0.55, 1.0, _can_k)
		hangs = hangs.interpolate_with(_spot, e)
	can.global_transform = hangs


func _on_it(s: String, how: Dictionary) -> Array:
	if can != null:
		if s == "r":
			return _on_handle()
		# (his left on his own knee)
		return [part("l_calf") + Vector3.UP * 0.075 - fore() * 0.045, (fore() * 0.8 + right() * 0.45 + Vector3.DOWN * 0.25).normalized(), (Vector3.DOWN * 0.95 - fore() * 0.1).normalized(), 0.25, (-right() * 0.8 - fore() * 0.4).normalized()]
	return super(s, how)


# ================================================================ up a ladder that ends at the edge

var over: RidgeOver              ## how he gets over it, and where he is in that

## The same words as SoiMan's, but there are no rails up there, and it's three
## rungs: out of the trench, low (RidgeOver).
func climb(l: Dictionary) -> void:
	super(l)
	over = RidgeOver.new(self, l)


func climbed() -> float:
	return over.risen() if over != null else 0.0


func _on_ladder(dt: float) -> void:
	look = null
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.0
	var in_ := atan2(over.fore.x, over.fore.z)
	if over.t < 0.0:
		# (over to it first, slower and slower. Somebody in his way: round him, or from where he is)
		var d := over.spot() - pos
		d.y = 0.0
		over.waits += dt
		var left := d.length() - RidgeOver.NEAR - maxf(0.0, over.waits - 3.0) * 0.6
		look = over.foot + Vector3.UP * 1.0
		if left > 0.0:
			var stuck := over.waits > 0.5 and vel.length() < 0.3 and left > 0.15
			over.aside = move_toward(over.aside, 1.0 if stuck else 0.0, dt * (4.0 if stuck else 0.7))
			want = (d.normalized() - over.fore * 1.6 * over.aside).normalized() * clampf(left * 1.3, 0.14, 0.62)
			_free(dt)
			_mine_v = vel.length()
			job["y"] = float(place.floor_at.call(Vector2(pos.x, pos.z)))
			return
		want = Vector3.ZERO
		over.begin()
	_play(RidgeOver.AFTER, 1.0, 0.35)
	var was := pos
	var done := over.step(dt)
	pos = over.at()
	job["y"] = pos.y
	_mine_v = Vector2(pos.x - was.x, pos.z - was.z).length() / dt
	_swing(in_, 9.0, 5.5, dt)
	if done:
		over = null
		vel = Vector3.ZERO
		level = null
		_over()
