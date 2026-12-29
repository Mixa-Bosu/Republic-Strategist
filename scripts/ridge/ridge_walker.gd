class_name RidgeWalker
extends SoiMan
## Private Rook out on the wire: by daylight with a can of soup by its handle
## (`takes_can`), in the dark with his rifle. He walks, and doesn't run much: it
## is mud, and one can see as far as the next stake.
##
##   you.takes_can(can)                       in his right hand from now on
##   you.puts_can(transform)                  down there, his hand still on the handle
##   you.lifts_can()

const WALK := 1.75               ## metres a second, with the can, and at a trot
const TROT := 3.0
const HANDLE := 0.372            ## how high its handle is over its foot

var can: Node3D
var _can_to: Variant = null      # Transform3D: where it stands, or null: in his hand
var _can_k := 0.0                # how far it is on its way there
var _dangle := Vector2.ZERO      # how it hangs out of the straight (radians: ahead, to his right)
var _dangle_v := Vector2.ZERO
var _was_v := Vector3.ZERO
var _stride := 0.0


func takes_can(c: Node3D) -> void:
	can = c
	_can_to = null
	_can_k = 0.0
	reach("r", _on_handle, 0.02)
	reach("l", _free_arm, 0.02)


func puts_can(at_: Transform3D) -> void:
	_can_to = at_


func lifts_can() -> void:
	_can_to = null


## Carrying it, does he still have a hand for his rifle? No.
func laden() -> bool:
	return can != null


func _free(dt: float) -> void:
	if not laden():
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
	_stride += dt * v * 4.6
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


func tick(dt: float) -> void:
	super(dt)
	if can != null and dt > 0.0:
		_carry(dt)


## His right hand: round the handle, his arm nearly straight, a little out so
## that it doesn't knock against his leg.
func _on_handle() -> Array:
	var r := right()
	var f := fore()
	var v := clampf(speed / WALK, 0.0, 1.4)
	var hang := pos + r * 0.275 + Vector3.UP * (0.775 + 0.010 * v * sin(_stride * 2.0)) + f * (0.035 + 0.045 * v * sin(_stride))
	if _can_k > 0.0 and _can_to is Transform3D:
		hang = hang.lerp((_can_to as Transform3D) * Vector3(0, HANDLE, 0), TrooperRig.ease(_can_k))
	return [hang + Vector3.UP * 0.01, (Vector3.DOWN * 0.9 + f * 0.25 - r * 0.18).normalized(), (-r * 0.95 + Vector3.DOWN * 0.15).normalized(), 0.94, (r * 0.25 - f * 0.9 + Vector3.DOWN * 0.1).normalized()]


## The other swings by his side as he walks, out a little further against the weight.
func _free_arm() -> Array:
	var r := right()
	var f := fore()
	var v := clampf(speed / WALK, 0.0, 1.5)
	var s := sin(_stride)
	var p := pos - r * (0.262 + 0.02 * v) + Vector3.UP * (0.775 + 0.045 * v * absf(s)) + f * (0.05 - 0.17 * v * s)
	if speed > 2.3:
		p += Vector3.UP * 0.13 + f * 0.08 + r * 0.04
	return [p, (Vector3.DOWN + f * (0.22 - 0.2 * v * s)).normalized(), (r * 0.95 - f * 0.2).normalized(), 0.35, (-r * 0.22 - f * 0.95).normalized()]


func _carry(dt: float) -> void:
	_can_k = move_toward(_can_k, 1.0 if _can_to is Transform3D else 0.0, dt / 0.55)
	var acc := (vel - _was_v) / dt
	_was_v = vel
	var to := Vector2(acc.dot(fore()), acc.dot(right())) * -0.028 + Vector2(0.05 * sin(_stride + 0.7), 0.03 * sin(_stride * 0.5)) * clampf(speed / WALK, 0.0, 1.2)
	_dangle_v += ((to - _dangle) * 46.0 - _dangle_v * 4.2) * dt
	_dangle += _dangle_v * dt
	_dangle = _dangle.limit_length(0.42)
	var grip := part("r_palm")
	var b := Basis(Vector3.UP, yaw + PI * 0.5) * Basis(Vector3.RIGHT, 0.0)
	b = Basis(right(), _dangle.x) * Basis(fore(), _dangle.y) * b
	var hangs := Transform3D(b, grip - b.y * HANDLE)
	if _can_k > 0.0 and _can_to is Transform3D:
		var e := smoothstep(0.55, 1.0, _can_k)
		hangs = hangs.interpolate_with(_can_to, e)
	can.global_transform = hangs


func _on_it(s: String, how: Dictionary) -> Array:
	if can != null:
		if s == "r":
			return _on_handle()
		# (his left on his own knee)
		return [part("l_calf") + Vector3.UP * 0.07 + fore() * 0.05, (fore() * 0.8 + right() * 0.45 + Vector3.DOWN * 0.25).normalized(), (Vector3.DOWN * 0.95 - fore() * 0.1).normalized(), 0.25, (-right() * 0.8 - fore() * 0.4).normalized()]
	return super(s, how)


# ================================================================ up a ladder that ends at the edge

## There are no rails up there: the last thing he has hold of is the ground.
func _hold_at(n: float, k: float) -> Vector3:
	var out: Vector3 = job.out
	var top := float(job.top)
	var past := smoothstep(-0.5, 0.5, n - top - 0.5)
	return job.at + Vector3.UP * minf(n * SoiKit.RUNG, top * SoiKit.RUNG + 0.075) + right() * k * lerpf(0.13, 0.27, past) + out * lerpf(0.03, -0.24, past)


func _on_rung(s: String) -> Array:
	var h := super(s)
	if job.has("at"):
		var k := 1.0 if s == "r" else -1.0
		var g := _goes_on(s, 4)
		var past := smoothstep(-0.5, 0.5, lerpf(g[0], g[1], g[2]) - float(job.top) - 0.5)
		h[1] = (h[1] as Vector3).lerp((fore() * 0.9 - right() * k * 0.25).normalized(), past).normalized()
		h[2] = (h[2] as Vector3).lerp((Vector3.DOWN * 0.95 + fore() * 0.1).normalized(), past).normalized()
		h[3] = lerpf(h[3], 0.25, past)
	return h
