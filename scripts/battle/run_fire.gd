class_name RunFire
extends SkeletonModifier3D
## A man fires his DC-15S as he runs. The run is the clip run/fire_gun; this
## turns him to what he fires at, lets off the shots and puts the kick of each
## one through the rifle, both his arms and his shoulders.
##   var gun := RunFire.on_rig(rig)
##   gun.start(target)       a point, a Node3D, or null: straight ahead of him
##   gun.run(speed)          each frame, for a figure nobody else plays clips on
##   gun.stop()              the rifle stays up, the run is whoever moves him's
## Whoever moves him does it at about PACE: the clip's boots go that fast.
## In a story: [charge ID MARK at TARGET] (LiveStage).

## A shot has left the muzzle (world space), and gets there in `lands` seconds.
signal fired(from: Vector3, to: Vector3, lands: float)

const CLIP := "run/fire_gun"
const PACE := 4.3                  # m/s his boots cover in it
const BLUE := Color("4fa8ff")
const FAR := 45.0                  # metres a bolt goes with nothing to hit
const YAW := 68.0                  # degrees he turns to either side of his way, and up and down
const PITCH := 32.0
const BEHIND := 35.0               # that much further round than he can turn, he lets it go and looks ahead again
const FOLLOWS := 11.0              # how quickly his aim follows (a spring's pull)
const COMES := 0.22                # seconds till all of it is there
const ON_IT := 6.0                 # degrees off at most, or he holds his fire
const LINE := 3.0                  # metres of the bright line a shot begins with
const PAST := 16.0                 # metres on that a bolt goes that has missed
const STRAY := 0.012               # metres a bolt strays for each it goes

## Seconds from one shot to the next: now two close together, now a longer look.
const GAPS := [0.54, 0.83, 1.62, 0.46, 1.25, 1.38, 0.58, 1.71]
const EITHER := 0.1                # and as much of that more or less

## What a shot does, every 1/24 s from the moment it leaves: metres the rifle
## goes back into his shoulder and up, degrees its muzzle goes up, and how much
## of the jolt his shoulders have.
const STEP := 1.0 / 24.0
const BACK := [0.0, 0.053, 0.070, 0.046, 0.030, 0.018, 0.010, 0.005, 0.001, 0.0]
const RISE := [0.0, 0.004, 0.012, 0.020, 0.020, 0.010, 0.003, 0.0]
const UP := [0.0, 6.0, 9.8, 9.6, 8.0, 6.0, 3.9, 2.0, 0.6, 0.0]
const JOLT := [0.0, 0.62, 1.0, 0.96, 0.82, 0.5, 0.26, 0.1, 0.0]
const CLEAR := 0.022               # metres he holds it off his helmet, and how much of a kick goes that way too
const ASIDE := 0.5
## ... and more for what sticks out of some helmets on that side.
const WIDER := {"arfhelmet": 0.05, "barc_helmet": 0.035, "helmet_engineer": 0.05, "bacara_helmet": 0.065, "helmet_comms": 0.02, "rangefinder_down": 0.03}
const LEANS := 2.4                 # degrees he's thrown back by it, and his right shoulder round
const TURNS := 2.6

var rig: TrooperRig
var on := false
var target: Variant = null         ## what he fires at: a Vector3 (world space), a Node3D (until it's gone), or null: ahead
var high := 1.1                    ## metres up a Node3D he aims
var ends := "air"                  ## what his bolts end in (BattleFx.impact)
var wide := 0.0                    ## metres his bolts go past it, but for one he's told to let off (shoot)
var holds := false                 ## he aims and doesn't fire
var lands := Callable()            ## muzzle -> [where a bolt that misses ends, in what], for a place that knows its walls
var clear := Callable()            ## (muzzle, target) -> may he fire just now: nobody and nothing in the way?
var gaps := 1.0                    ## how long he takes between two shots, times his own (GAPS)
var bolts := true                  ## a flash and a bolt for each shot. Not: whoever has `fired` sees to it
var loud := 0.0                    ## dB on top of his blaster's own
var fx: BattleFx                   ## what draws them (nobody's: one for all who run and fire in the same place)
var rng := RandomNumberGenerator.new()

var _w := 0.0
var _turn := Vector2.ZERO          # how far round and up he is from where his clip aims (radians), and how fast that changes
var _turn_v := Vector2.ZERO
var _shots := PackedFloat32Array() # seconds since each that still kicks
var _hard := PackedFloat32Array()  # and how hard it does
var _next := 0.0
var _gap := 0
var _told := false
var _back: Array = []
var _clear := CLEAR


## His, if he has one already.
static func of(r: TrooperRig) -> RunFire:
	if r != null:
		for c in r.skeleton().get_children():
			if c is RunFire:
				return c
	return null


static func on_rig(r: TrooperRig) -> RunFire:
	var sk := r.skeleton()
	var had := of(r)
	if had != null:
		sk.move_child(had, -1)
		return had
	var f := RunFire.new()
	f.rig = r
	for e in BodyLayer.BACK:
		var i := sk.find_bone(BodyLayer.VB + String(e[0]))
		if i != -1:
			f._back.append([i, float(e[1])])
	f.rng.randomize()
	sk.add_child(f)
	return f


## Can he? Both hands on a DC-15S: the others are too long, too short or too
## heavy for it. (And a commando's arms go into his thick chest plate.)
static func can(r: TrooperRig) -> bool:
	return r != null and not "armour=commando" in r.outfit and r.armed and r.gun == "" and not r.sidearm and r.has_clip(CLIP) and r.gun_node() != null and r.gun_node().visible and r.slung < 0.5


## He fires at this from now on, as long as he's in the clip.
func start(at: Variant = null, first := -1.0) -> void:
	target = at
	if on:
		return
	on = true
	_clear = CLEAR
	for k: String in WIDER:
		var worn := rig.skeleton().find_child(k + "*", true, false) as MeshInstance3D
		if worn != null and worn.visible:
			_clear = maxf(_clear, CLEAR + float(WIDER[k]))
	_gap = rng.randi() % GAPS.size()
	_next = first if first >= 0.0 else rng.randf_range(0.12, 0.5)


func stop() -> void:
	on = false


## Nothing left of it, at once.
func reset() -> void:
	on = false
	_told = false
	_w = 0.0
	_turn = Vector2.ZERO
	_turn_v = Vector2.ZERO
	_shots.clear()
	_hard.clear()


## His legs, for a figure that nobody else plays clips on: `speed` in m/s.
func run(speed := PACE, blend := 0.2) -> void:
	rig.drive(CLIP, speed / PACE, blend)


## One shot that hits, now, or as soon as he's round to it.
func shoot() -> void:
	_next = 0.0
	_told = true


func busy() -> bool:
	return on or _w > 0.0 or not _shots.is_empty()


func _process_modification_with_delta(delta: float) -> void:
	if not busy():
		return
	var sk := get_skeleton()
	if sk == null or rig == null or _back.is_empty():
		return
	var dt := minf(delta, 0.05)
	var runs := rig.playing() == CLIP
	_w = move_toward(_w, 1.0 if runs and (on or _w > 0.0) else 0.0, dt / COMES)
	var w := smoothstep(0.0, 1.0, _w)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var off := _aims(sk, to_rig, dt, w)
	for i in range(_shots.size() - 1, -1, -1):
		_shots[i] += delta
		if _shots[i] > STEP * UP.size():
			_shots.remove_at(i)
			_hard.remove_at(i)
	if w > 0.0:
		_holds(sk, to_rig, w)
	_kicks(sk, to_rig, w)
	if not on or not runs:
		return
	_next -= delta
	if _next > 0.0 or holds or w < 0.95 or off > ON_IT or (target != null and _where() == null):
		return
	if clear.is_valid() and target != null and not clear.call(rig.muzzle(), _where()):
		return
	_gap = (_gap + 1) % GAPS.size()
	_next = float(GAPS[_gap]) * gaps * rng.randf_range(1.0 - EITHER, 1.0 + EITHER)
	_shots.append(0.0)
	_hard.append(rng.randf_range(0.9, 1.1))
	_lets_off()


## Round to it with his back, and his head with that. Gives how far off it he still is (degrees).
func _aims(sk: Skeleton3D, to_rig: Transform3D, dt: float, w: float) -> float:
	var a: Animation = rig._player.get_animation(CLIP)
	var rests: Vector3 = a.get_meta("aim", Vector3.BACK)
	var want := Vector2.ZERO
	var short := 0.0
	var at: Variant = _where()
	if at != null:
		var d: Vector3 = (rig.global_transform.affine_inverse() * (at as Vector3)) - (rig.barrel(to_rig)[0] as Vector3)
		if d.length() > 0.3:
			d = d.normalized()
			var yaw := atan2(d.x, d.z)
			var up := asin(clampf(d.y, -1.0, 1.0))
			var goes := Vector2(clampf(yaw, -deg_to_rad(YAW), deg_to_rad(YAW)), clampf(up, -deg_to_rad(PITCH), deg_to_rad(PITCH)))
			short = (goes - Vector2(yaw, up)).length()
			if short < deg_to_rad(BEHIND):
				want = Vector2(goes.x - atan2(rests.x, rests.z), goes.y - asin(rests.y))
	if _w <= dt / COMES + 0.001:
		_turn = want
		_turn_v = Vector2.ZERO
	var n := maxi(1, ceili(dt / 0.012))
	for i in n:
		_turn_v += ((want - _turn) * FOLLOWS * FOLLOWS - _turn_v * 2.0 * FOLLOWS) * dt / n
		_turn += _turn_v * dt / n
	if w > 0.0:
		var heading := atan2(rests.x, rests.z) + _turn.x
		_bends(sk, to_rig, heading, _turn.y * w, _turn.x * w)
	return rad_to_deg((want - _turn).length() + short)


func _where() -> Variant:
	if target is Vector3:
		return target
	if target != null and is_instance_valid(target) and target is Node3D and (target as Node3D).is_visible_in_tree():
		return (target as Node3D).global_position + Vector3(0, high, 0)
	return null


## Up by `up` and round by `yaw`, shared out over his back. `heading`: which way he looks along it.
func _bends(sk: Skeleton3D, to_rig: Transform3D, heading: float, up: float, yaw: float) -> void:
	var to_sk := to_rig.basis.orthonormalized().inverse()
	var side := (to_sk * Vector3(cos(heading), 0.0, -sin(heading))).normalized()
	var q := Quaternion(side, -up) * Quaternion((to_sk * Vector3.UP).normalized(), yaw)
	for e: Array in _back:
		BodyLayer._turn(sk, e[0], Quaternion.IDENTITY.slerp(q, float(e[1])))


## The rifle in his right hand the way the clip has it, and his left one under
## the barrel, wherever something else has put them.
func _holds(sk: Skeleton3D, to_rig: Transform3D, w: float) -> void:
	var a: Animation = rig._player.get_animation(CLIP)
	var to_sk := to_rig.affine_inverse()
	var right := (to_rig * sk.get_bone_global_pose(rig._bone.r_hand)).basis.orthonormalized()
	var b := right * Basis(a.get_meta("held", Quaternion.IDENTITY) as Quaternion)
	var gun := Transform3D(b, rig._fist("r", to_rig) - b * rig._grip_at)
	gun = rig.gun_node().transform.interpolate_with(gun, w)
	rig.gun_put(gun)
	var fore: Transform3D = a.get_meta("fore")
	var hand: int = rig._bone.l_hand
	var now := sk.get_bone_global_pose(hand)
	var way := (to_sk.basis.orthonormalized() * gun.basis.orthonormalized() * fore.basis).get_rotation_quaternion()
	var at := to_sk * (gun * (rig._grip_at + fore.origin * rig.size()))
	way = now.basis.get_rotation_quaternion().slerp(way, w)
	BodyLayer.arm_to(sk, rig._bone.l_upper, rig._bone.l_fore, hand, now.origin.lerp(at, w), false)
	BodyLayer._set_global(sk, hand, way)


## The rifle back and its muzzle up, his hands with it, and his shoulders behind it.
func _kicks(sk: Skeleton3D, to_rig: Transform3D, w: float) -> void:
	var back := 0.0
	var rise := 0.0
	var up := 0.0
	var jolt := 0.0
	for i in _shots.size():
		back += _then(BACK, _shots[i]) * _hard[i]
		rise += _then(RISE, _shots[i]) * _hard[i]
		up += _then(UP, _shots[i]) * _hard[i]
		jolt += _then(JOLT, _shots[i]) * _hard[i]
	var out := _clear * w + ASIDE * back
	var gun := rig.gun_node().transform
	var b := gun.basis.orthonormalized()
	var grip := gun * rig._grip_at
	var by := Basis(b.x, deg_to_rad(up))
	var kick := Transform3D(by, grip - by * grip + (b.z * back + b.y * rise + b.x * out) * rig.size())
	# (his hands go where the rifle goes, whatever his shoulders do)
	var from := to_rig.affine_inverse() * kick * to_rig
	var turn := from.basis.orthonormalized().get_rotation_quaternion()
	var hands := {}
	for s: String in ["r", "l"]:
		var h := sk.get_bone_global_pose(rig._bone[s + "_hand"])
		hands[s] = [from * h.origin, turn * h.basis.get_rotation_quaternion()]
	var way := -b.z
	_bends(sk, to_rig, atan2(way.x, way.z), deg_to_rad(LEANS) * jolt, -deg_to_rad(TURNS) * jolt)
	for s: String in hands:
		var hand: int = rig._bone[s + "_hand"]
		BodyLayer.arm_to(sk, rig._bone[s + "_upper"], rig._bone[s + "_fore"], hand, hands[s][0], false)
		BodyLayer._set_global(sk, hand, hands[s][1])
	rig.gun_put(kick * gun)


## One of those lines `t` seconds after the shot.
static func _then(line: Array, t: float) -> float:
	var x := t / STEP
	var i := int(x)
	if i >= line.size() - 1:
		return 0.0
	return cubic_interpolate(line[i], line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], x - i)


func _lets_off() -> void:
	var from := rig.muzzle()
	var way := -rig.gun_node().global_basis.z.normalized()
	var at: Variant = _where()
	var far := from.distance_to(at) if at != null else FAR
	var to: Vector3 = at if at != null else from + way * far
	var into := ends
	if at != null and lands.is_valid() and not _told:
		var there: Array = lands.call(from)
		to = there[0]
		into = there[1]
	elif at != null and wide > 0.0 and not _told:
		# (past his ears, and on)
		var side := (to - from).cross(Vector3.UP).normalized()
		to += (side * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.UP * rng.randf_range(-0.2, 1.0)) * wide * rng.randf_range(0.8, 1.6)
		to = from + (to - from).normalized() * (far + PAST)
		into = "air"
	else:
		to += Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * STRAY * far * 0.5
	_told = false
	if not bolts:
		fired.emit(from, to, 0.0)
		return
	if fx == null or not is_instance_valid(fx):
		fx = _fx_here()
	way = (to - from).normalized()
	fx.glare(fx.to_local(from), fx.global_basis.inverse() * way, BLUE, 1.0, minf(LINE, from.distance_to(to)))
	var secs := fx.bolt(fx.to_local(from + way * 0.4), fx.to_local(to), BLUE, into, 0.8)
	Sfx.play_at("blaster_clone", rig, loud, 0.05, 1.0, 0.0, 3.0 + loud)     # (close by too)
	fired.emit(from, to, secs)


func _fx_here() -> BattleFx:
	var home := rig.get_parent()
	var had := home.get_node_or_null("RunFireFx") as BattleFx
	if had != null:
		return had
	var f := BattleFx.new()
	f.name = "RunFireFx"
	home.add_child(f)
	return f
