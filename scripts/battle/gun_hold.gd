class_name GunHold
extends RefCounted
## How a clone holds anything that isn't his DC-15S (v0.150). The rifle clips
## only know a rifle: an officer's pistol, a pair of them, a Z-6 or a launcher
## in those hands sat wherever the clip had left the fists. Here the gun has a
## place of its own against his chest for the way he is moving (Guns.HOLDS),
## it goes there and follows him with the weight it has, and his arms are
## bent to it, wrist, elbow and fingers, after whatever clip has run. So it
## works in every clip there is, from a landing to a cough.
##
## His BodyLayer calls it (a man in a battle) or a Layer of its own does (the
## cutscenes, the hub, a gunship's riders). A scene says with TrooperRig.carry
## how he has it when his clip can't know (hanging, holstered, stood on the
## deck), and can take a gun over altogether for a while: lead().

const VB := "ValveBiped.Bip01_"
## Seconds it takes from one hold into another, roughly.
const SWITCH := 0.32
## How much of a turned wrist his forearm takes (the rest is in the wrist).
const FORE_SHARE := 0.72
const BEHIND := Vector3(-0.83, 0.20, -0.52)      # where his right elbow goes with a launcher at his back
const INSIDE := Vector3(0.05, -0.55, -0.83)      # ... and as it comes past his side: in close, the tube outside of it
const OVER := 0.27               # metres he can heave a gun up from his hip
const MOST_LAG := 0.07           # metres it may trail behind his chest
const SPIN := TAU * 4.3          # how fast a Z-6's barrels go (any faster and they'd seem to go backwards)

var rig: TrooperRig
var what := ""                   ## the key in Guns.LIST
var guns: Array = []             ## one Held for each gun in his hands
var stance := ""                 ## which of its holds he is in
var own := {"l": 1.0, "r": 1.0}  # how far each arm is this layer's (0 = the clip's)
## The launcher only: how far he has it off his back (0 = it hangs there, 1 = in
## both hands), and where it hangs, asked for every frame (his own space).
var draw := 1.0
var from_back := Callable()
var ends := 1.0                  ## ... and where that way ends: on his shoulder, or IN_FRONT of him (off a wall)

## Fired from the hip over a crate: how high its barrels must be to clear that
## (metres over his boots; 0 = nothing in the way). `reach` in Guns.LIST is as
## high as he gets it.
var clear := 0.0

## Firing something big, he is pushed back and has to fight its muzzle down (0
## to 1 or so; `shove`, `climb` in Guns.LIST).
var shoved := 0.0
var _shove_v := 0.0
var _wander := Vector2.ZERO      # where the muzzle has got to meanwhile (degrees: up, to his left)

var _tip := 0.0                  # how far its muzzle is swung up just now (1 = straight up)
var _w_was := 0.0
var _fist_at := {}               # "l"/"r" -> the middle of his closed hand, in the hand bone's space
var _hand_m := {}                # "l"/"r" -> [fingers, palm, the third] of the hand, in its bone's space
var _rest_q := {}                # "l"/"r" -> the hand's rest rotation
var _arm := {}                   # "l"/"r" -> [upper, fore, hand] bones
var _mid := Vector3.ZERO         # from his chest bone to between his shoulders, standing at rest (rig space)
var _lean := Vector3.ZERO        # his back's own share: nod, turn, tilt (degrees), and how fast that goes
var _lean_v := Vector3.ZERO
var _follow := 0.6
var _dt := 0.0
var _shows := ""
var _shows_for := 0.0
var _time := randf() * 20.0
var _fresh := true
var _stride := 0.0               # his feet: 1 with the left one furthest ahead, -1 with the right one


## One gun in his hands: where it is against his chest, and what it still does
## on its own.
class Held:
	var node: Node3D
	var side := "r"              # the hand on its trigger
	var grip := Vector3.ZERO     # where that hand's fist is on it (its own space, a man of 1.8 m)
	var at := Vector3.ZERO       # the place its grip has against his chest, and its speed
	var at_v := Vector3.ZERO
	var q := Quaternion.IDENTITY
	var q_v := Vector3.ZERO
	var goal := Vector3.ZERO     # where it's bound for, softened: it doesn't set off with a jerk
	var goal_q := Quaternion.IDENTITY
	var off := Vector3.ZERO      # how far it trails behind that (rig space)
	var off_v := Vector3.ZERO
	var last := Vector3.INF
	var kick := 0.0              # a shot: back and up, a spring
	var kick_v := 0.0
	var swing := Vector4.ZERO    # how it goes with his stride now (metres, and w = degrees of tipping)
	var stow := 0.0              # a pistol: 1 = in its holster
	var spun := 0.0              # round his finger (radians, and how much of that is still to come)
	var to_spin := 0.0
	var barrels: Node3D          # what turns when it fires, and how fast that goes (radians a second)
	var turning := 0.0
	var mark = null              # its own man (world space), when he has two
	var mark_dir := Vector3.BACK
	var mark_w := 0.0
	var hot := 0.0               # seconds since the last shot it is kept turning for
	var now := Transform3D.IDENTITY
	var on := ""                 # which of its places his trigger hand is on, which one it comes from, and how far over it is
	var on_was := ""
	var on_w := 1.0
	var deck := 0.0              # how far it stands on the deck by itself
	var led := Transform3D.IDENTITY     # where a scene has it, and the last frame it did
	var led_at := -9


## For a man without a BodyLayer.
class Layer extends SkeletonModifier3D:
	var rig: TrooperRig

	func _process_modification_with_delta(delta: float) -> void:
		if is_instance_valid(rig) and rig.is_visible_in_tree():
			rig.weapon_layer(get_skeleton(), minf(delta, 0.05))


func _init(of: TrooperRig, key: String) -> void:
	rig = of
	what = key


func setup() -> void:
	var sk := rig._sk
	var to_rig := rig._to_model
	for s in ["l", "r"]:
		var arm := []
		for b in ["UpperArm", "Forearm", "Hand"]:
			arm.append(sk.find_bone(VB + s.to_upper() + "_" + b))
		if arm.has(-1):
			return
		_arm[s] = arm
		var hand: int = arm[2]
		_rest_q[s] = sk.get_bone_rest(hand).basis.get_rotation_quaternion()
		# The hand's own frame, off its bones at rest, and the middle of a fist in it.
		var m1: int = rig._fingers[s + "_mid1"]
		var m2: int = rig._fingers[s + "_mid2"]
		var m3: int = rig._fingers[s + "_mid3"]
		var o1 := sk.get_bone_rest(m1).origin
		var k := (sk.get_bone_rest(rig._fingers[s + "_index"]).origin - sk.get_bone_rest(rig._fingers[s + "_pinky"]).origin).normalized()
		var f := (o1 - k * o1.dot(k)).normalized()
		var n := f.cross(k) * (-1.0 if s == "r" else 1.0)
		_hand_m[s] = Basis(f, n, f.cross(n))
		var shut: Dictionary = rig._fist_shut[s]
		var p2 := o1 + Basis(shut[m1] as Quaternion) * sk.get_bone_rest(m2).origin
		var p3 := p2 + Basis((shut[m1] as Quaternion) * (shut[m2] as Quaternion)) * sk.get_bone_rest(m3).origin
		_fist_at[s] = (o1 * 1.5 + p2 + p3) * 0.25
	for g: Held in guns:
		var spins := String(Guns.LIST[what].get("spins", ""))
		if spins != "":
			g.barrels = g.node.find_child(spins, true, false)
	var chest: int = rig._bone.chest
	_mid = ((to_rig * sk.get_bone_global_rest(_arm.l[0]).origin) + (to_rig * sk.get_bone_global_rest(_arm.r[0]).origin)) * 0.5 - to_rig * sk.get_bone_global_rest(chest).origin
	_fresh = true


## His chest as the guns see it: between his shoulders, turned the way he
## faces, and of how far he bends only `follow`.
func _frame(follow: float) -> Transform3D:
	var c := rig.chest()
	var ahead := c.basis.z
	var yaw := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var tip := (yaw.inverse() * c.basis).get_rotation_quaternion()
	return Transform3D(yaw * Basis(Quaternion.IDENTITY.slerp(tip, follow)), c.origin + c.basis * _mid)


func leaning() -> bool:
	return _lean.length() > 0.05


## His back's share of a hold, before anything else turns it (BodyLayer, first).
func back(sk: Skeleton3D, dt: float) -> void:
	var want: Vector3 = _hold("r").get("lean", Vector3.ZERO) if rig.in_hands() == self else Vector3.ZERO
	if from_back.is_valid() and draw < 1.0 and not rig.tube_away:
		# (round to his right for it, and back with it)
		want += Vector3(5.0, -17.0, -3.0) * (TrooperRig.ease(draw, 0.06, 0.28) - TrooperRig.ease(draw, 0.34, 0.62)) \
				+ Vector3(4.0, 7.0, 2.0) * (TrooperRig.ease(draw, 0.5, 0.72) - TrooperRig.ease(draw, 0.78, 1.0)) * (1.0 if ends > 0.99 else 0.0)
	_lean_v += ((want - _lean) * 70.0 - _lean_v * 16.0) * dt
	_lean += _lean_v * dt
	if _fresh:
		_lean = want
		_lean_v = Vector3.ZERO
	# (Something as big as a rocket rocks him back, right shoulder first.)
	var bent := _lean + (Guns.LIST[what].get("rock", Vector3.ZERO) as Vector3) * shoved
	if bent.length() < 0.05:
		return
	var to_sk := (rig.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized().inverse()
	var q := Quaternion((to_sk * Vector3.UP).normalized(), deg_to_rad(bent.y)) * Quaternion((to_sk * Vector3.RIGHT).normalized(), deg_to_rad(bent.x)) \
			* Quaternion((to_sk * Vector3.BACK).normalized(), deg_to_rad(-bent.z))
	for e in BodyLayer.BACK:
		var i := sk.find_bone(VB + String(e[0]))
		if i != -1:
			BodyLayer._turn(sk, i, Quaternion.IDENTITY.slerp(q, float(e[1])))
	# His head stays where it looks.
	for e in [["Neck1", 0.45], ["Head1", 0.55]]:
		var i := sk.find_bone(VB + String(e[0]))
		if i != -1:
			BodyLayer._turn(sk, i, Quaternion.IDENTITY.slerp(q.inverse(), float(e[1])))


## The hold he is in now, for one of his guns.
func _hold(side: String) -> Dictionary:
	var all: Dictionary = Guns.HOLDS[what]
	var h: Dictionary = all.get(stance, all.rest)
	if side == "l" and h.has("left"):
		return h.left
	return h


## Where a gun's grip is against his chest in this hold, and how it lies.
func _want(held: Held, h: Dictionary) -> Array:
	var at: Vector3 = h.at
	var way: Vector3 = h.way
	var up: Vector3 = h.get("up", Vector3.UP)
	if held.side == "l" and not h.has("mine"):          # (the right one's, in the mirror)
		at.x = -at.x
		way.x = -way.x
		up.x = -up.x
	return [at * rig.size(), Basis.looking_at(way.normalized(), up).get_rotation_quaternion()]


## For his BodyLayer: where his weapon is as he'd aim it now, and which way it
## points: that is what his back turns on to the man he aims at.
func sights() -> Array:
	var all: Dictionary = Guns.HOLDS[what]
	var h: Dictionary = all.get("aim_low" if stance.ends_with("low") and all.has("aim_low") else "aim", all.rest)
	var f := _frame(1.0)
	var at: Vector3 = h.at
	if guns.size() > 1:
		at.x = 0.0
	return [f * (at * rig.size()), (f.basis * (h.get("sight", h.way) as Vector3)).normalized()]


## A shot leaves his n-th gun.
func shot(n: int, power: float) -> void:
	if guns.is_empty():
		return
	var g: Held = guns[n % guns.size()]
	g.kick_v += power
	g.hot = 0.35
	if Guns.LIST[what].has("shove"):
		# (One rocket is all of it at once; a Z-6 leans on him as long as it fires.)
		_shove_v += 21.0 if g.barrels == null else 4.4
	if g.barrels != null:           # (it shakes him, never twice the same way)
		g.off_v += Vector3(randf_range(-0.26, 0.26), randf_range(-0.12, 0.30), randf_range(-0.12, 0.08))


## For his boots: [how far he bends his knees, how far he is pushed back
## (metres)] with his gun up as far as `w`.
func stand(w: float) -> Array:
	var made: Dictionary = Guns.LIST[what]
	return [float(made.get("brace", 0.0)) * w * rig.size(), float(made.get("shove", 0.0)) * shoved * rig.size()]


## One of his other holds for a while (a look at his power pack).
func show(which: String, seconds: float) -> void:
	_shows = which
	_shows_for = seconds
	if which == "reload":
		for g: Held in guns:
			g.hot = maxf(g.hot, 0.3)


## Two pistols, a man each (world space; null = both on the one he aims at).
func split(left, right) -> void:
	for g: Held in guns:
		g.mark = left if g.side == "l" else right


## Round his finger, `times` over, and back into his palm (an ARC's pistols).
func twirl(times := 2) -> void:
	for g: Held in guns:
		if g.to_spin <= 0.0 and g.stow < 0.1:
			g.to_spin = TAU * times


## A scene has his n-th gun: it is at `at` now (his own space), and his hands
## are on it as far as `hands` says ("l" and "r", 0 to 1; the rest of the way
## they are his clip's). To be called every frame. When it stops, the gun goes
## on from there into his own hold at the speed it had.
func lead(n: int, at: Transform3D, hands: Dictionary) -> void:
	if n >= guns.size():
		return
	var g: Held = guns[n]
	g.led = at
	if g.led_at < Engine.get_process_frames() - 2:
		g.at_v = Vector3.INF          # (it came from somewhere else)
	g.led_at = Engine.get_process_frames()
	for s in hands:
		own[s] = float(hands[s])


func _is_led(g: Held) -> bool:
	return g.led_at == Engine.get_process_frames()


## A pistol that belongs in its holster just now.
func _put_by(g: Held) -> bool:
	if not Guns.LIST[what].get("small", false):
		return false
	if rig.carry == "away" or rig.carry == "" and rig.pose in ["strap", "act"]:
		return true
	if rig.slung > 0.3 or rig.gun_side() == "l" and g.side == "r":
		return true
	return g.side == "l" and (rig.one_hand_w > 0.3 or rig.hand_busy("l"))


## Everything of it, once a frame, after his clip and his back. w: how far
## he has it up; aim: the way to the man (rig space).
func step(sk: Skeleton3D, dt: float, w: float, aim: Vector3) -> void:
	if _arm.is_empty() or guns.is_empty():
		return
	_time += dt
	_dt = dt
	stance = rig.gun_stance(what, w)
	_shows_for -= dt
	_shove_v += (-shoved * 72.0 - _shove_v * 14.5) * dt
	shoved = clampf(shoved + _shove_v * dt, -0.2, 1.3)
	var much := clampf(absf(shoved), 0.0, 1.0)
	_wander = _wander.lerp(Vector2(sin(_time * 7.3) * 0.5 + sin(_time * 12.9 + 1.0) * 0.3, sin(_time * 5.7 + 2.0) * 0.7 + sin(_time * 10.1) * 0.4) * much, 1.0 - exp(-20.0 * dt))
	if w < 0.02 and rig.one_hand_w > 0.3 and rig.carry == "" and (Guns.HOLDS[what] as Dictionary).has("one"):
		stance = "one"
	elif w < 0.02 and _shows_for > 0.0 and stance in ["rest", "low", "low_r", "wall"]:
		stance = _shows
	var free: Dictionary = rig.gun_hands(what)
	var led := guns.any(func(g): return _is_led(g))
	for s in ["l", "r"]:
		if led:
			free[s] = own[s]
		own[s] = float(free[s]) if _fresh else move_toward(float(own[s]), float(free[s]), dt * 3.6)
	for g: Held in guns:
		var by := _put_by(g)
		if by:                       # into its holster, and then the hand goes
			g.stow = 1.0 if _fresh else minf(1.0, g.stow + dt * 4.6)
			own[g.side] = minf(float(own[g.side]), 1.0) if g.stow < 0.6 else float(own[g.side])
		elif float(own[g.side]) > 0.8 or float(free[g.side]) < 0.5:
			g.stow = maxf(0.0, g.stow - dt * 4.0)
	if from_back.is_valid() and not led:
		own.r = 0.0 if rig.tube_away else TrooperRig.ease(draw, 0.11, LEAVES)
		own.l = 0.0 if rig.tube_away else TrooperRig.ease(draw, 0.52, 0.70)
	var h := _hold("r")
	_follow = lerpf(_follow, lerpf(float(h.get("follow", 0.6)), 1.0, w), 1.0 - exp(-8.0 * dt))
	var f := _frame(_follow)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var foot := (to_rig * sk.get_bone_global_pose(rig._bone.l_foot).origin).z - (to_rig * sk.get_bone_global_pose(rig._bone.r_foot).origin).z
	_stride = lerpf(_stride, clampf(foot / (0.62 * rig.size()), -1.2, 1.2), 1.0 - exp(-22.0 * dt))
	for g: Held in guns:
		_carry(g, _hold(g.side), f, dt, w, aim)
	_eyes(sk, to_rig, w, aim)
	_arms(sk, to_rig, f.basis, w)
	_fresh = false


## Aiming, his face is on the man, whichever way his chest has had to turn for
## the gun; and on a rifle, his cheek is on its stock.
func _eyes(sk: Skeleton3D, to_rig: Transform3D, w: float, aim: Vector3) -> void:
	var head := sk.find_bone(VB + "Head1")
	var neck := sk.find_bone(VB + "Neck1")
	if w < 0.01 or head == -1 or neck == -1:
		return
	var there := to_rig.basis.orthonormalized()
	var now := there * sk.get_bone_global_pose(head).basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse() * there.inverse()
	var cheek: Vector3 = Guns.LIST[what].get("cheek", Vector3.ZERO)        # (down onto it, and over to his right)
	var side := Vector3.UP.cross(aim).normalized()
	var want := Basis(aim, deg_to_rad(cheek.z)) * Basis(side, deg_to_rad(cheek.x)) * Basis(side, aim.cross(side).normalized(), aim)
	var q := ((there.inverse() * want * now.inverse() * there).get_rotation_quaternion()).normalized()
	BodyLayer._turn(sk, neck, Quaternion.IDENTITY.slerp(q, 0.4 * w))
	BodyLayer._turn(sk, head, Quaternion.IDENTITY.slerp(q, 0.6 * w))


func _carry(g: Held, h: Dictionary, f: Transform3D, dt: float, w: float, aim: Vector3) -> void:
	var made: Dictionary = Guns.LIST[what]
	if _is_led(g):
		_follow_lead(g, f, dt, 5.9 / float(h.get("time", made.get("time", SWITCH))))
		return
	if g.at_v == Vector3.INF:
		g.at_v = Vector3.ZERO
	var want := _want(g, h)
	var target: Vector3 = want[0]
	var tq: Quaternion = want[1]
	var over := clear > 0.0 and made.has("reach")
	var tip := 0.0                      # (muzzle up while it's still below the edge; coming down again, only a little)
	if not over:
		_tip = 0.0
	else:
		target.y += clampf(clear - _bore(f * target), 0.0, OVER) * TrooperRig.ease(minf(1.0, w * 1.5))
		var under := clear - _bore(f * g.at)
		# As steep as it takes for the barrels' end to stay above the edge.
		var up_it := clampf(asin(clampf((under + 0.06) / (0.8 * rig.size()), 0.0, 0.92)) / (PI * 0.5), 0.0, 0.75) if under > 0.0 else 0.0
		if w < _w_was:
			up_it = 0.15 * clampf(under / 0.22, 0.0, 1.0)
		_tip = lerpf(_tip, up_it, 1.0 - exp(-(24.0 if up_it > _tip else 11.0) * dt))
		_w_was = w
		tip = _tip
		var lies_so := Basis(tq)
		tq = Basis.looking_at((-lies_so.z).slerp(Vector3.UP, tip), lies_so.y).get_rotation_quaternion()
	# A little life of his own in it.
	var idle := float(h.get("sway", 1.0)) * (1.0 - 0.75 * w)
	target += Vector3(0.35 * sin(_time * 0.83), sin(_time * 1.7), 0.5 * sin(_time * 1.13 + 1.0)) * 0.0035 * idle
	tq = Quaternion(Vector3.RIGHT, 0.014 * idle * sin(_time * 1.31)) * Quaternion(Vector3.UP, 0.016 * idle * sin(_time * 0.71 + 2.0)) * tq
	if _fresh:
		g.at = target
		g.q = tq
		g.goal = target
		g.goal_q = tq
		g.at_v = Vector3.ZERO
		g.q_v = Vector3.ZERO
		g.off = Vector3.ZERO
		g.off_v = Vector3.ZERO
		g.last = Vector3.INF
	# There, and stopping there: a spring that never swings past.
	var o := 5.9 / float(h.get("time", made.get("time", SWITCH)))
	var n := maxi(1, ceili(dt / 0.009))
	var d := dt / n
	for i in n:
		g.goal += (target - g.goal) * (1.0 - exp(-o * d))
		g.goal_q = g.goal_q.slerp(tq, 1.0 - exp(-o * d))
		g.at_v += ((g.goal - g.at) * o * o - g.at_v * 2.0 * o) * d
		g.at += g.at_v * d
		var turn := _turned(g.q, g.goal_q)
		g.q_v += (turn * o * o - g.q_v * 2.0 * o) * d
		if g.q_v.length() > 0.00001:
			g.q = (Quaternion(g.q_v.normalized(), g.q_v.length() * d) * g.q).normalized()
	# An arm swings with the leg on its other side.
	var at := g.at
	var lies := g.q
	var goes: Vector3 = h.get("swing", Vector3.ZERO)
	g.swing = g.swing.lerp(Vector4(goes.x, goes.y, goes.z, float(h.get("tip", 0.0))), 1.0 if _fresh else 1.0 - exp(-7.0 * dt))
	if g.swing.length_squared() > 0.00001:
		var k := _stride * (1.0 if g.side == "r" else -1.0)
		at += Vector3((g.swing.x if g.side == "r" else -g.swing.x) * k, g.swing.y * k, g.swing.z * k) * rig.size()
		lies = Quaternion(Vector3.RIGHT, -deg_to_rad(g.swing.w) * k) * lies
	# What it weighs: it comes after his chest, and swings a touch past it.
	var place := f * at
	var ow: float = made.get("follow", 26.0)
	if g.last != Vector3.INF and place.distance_to(g.last) < 0.4:
		g.off -= place - g.last
	g.last = place
	for i in n:
		g.off_v += (-g.off * ow * ow - g.off_v * 2.0 * float(made.get("damp", 0.62)) * ow) * d
		g.off += g.off_v * d
		g.kick_v += (-g.kick * float(made.get("kick_k", 330.0)) - g.kick_v * float(made.get("kick_damp", 24.0))) * d
		g.kick += g.kick_v * d
	var off := g.off / (1.0 + g.off.length() / (MOST_LAG * 2.0))
	var b := f.basis.orthonormalized() * Basis(lies)
	if w > 0.001:
		var up := Vector3.UP - aim * aim.y
		if up.length() > 0.05:
			var line := aim
			if guns.size() > 1:         # (two of them: both on the one man, not side by side past him)
				line = (f.origin + aim * 9.0 - place).normalized()
				g.mark_w = move_toward(g.mark_w, 1.0 if g.mark != null else 0.0, dt * 4.5)
				if g.mark != null:
					var there: Vector3 = (rig.global_transform.affine_inverse() * (g.mark as Vector3) - f.origin).normalized()
					g.mark_dir = there if g.mark_w < 0.1 else g.mark_dir.slerp(there, 1.0 - exp(-12.0 * dt)).normalized()
				if g.mark_w > 0.0:      # (each arm out at its own)
					var own_way := aim.slerp(g.mark_dir, TrooperRig.ease(g.mark_w)).normalized()
					var side_at := Vector3((0.16 if g.side == "l" else -0.16) * rig.size(), 0.0, 0.0)
					var from := f * side_at
					place = place.lerp(from + own_way * (place - from).length(), TrooperRig.ease(g.mark_w) * w)
					line = own_way
			line = line.slerp(Vector3.UP, tip)
			b = Basis(b.get_rotation_quaternion().slerp(Basis.looking_at(line, up).get_rotation_quaternion(), w))
	if g.barrels != null:
		g.hot = maxf(0.0, g.hot - dt)
		var fast := SPIN if g.hot > 0.0 else (SPIN * 0.55 if w > 0.3 else 0.0)
		g.turning = move_toward(g.turning, fast, dt * (70.0 if fast > g.turning else 14.0))
		g.barrels.rotate_object_local(Vector3.UP, -g.turning * dt)      # (the file has them along its Y)
	var k := clampf(g.kick, -0.4, 1.8)
	b = Basis(b.x.normalized(), deg_to_rad(float(made.get("rise", 6.0)) * k)) * b
	if made.has("climb") and w > 0.01:
		var much := float(made.climb) * w
		b = Basis(Vector3.UP, deg_to_rad(_wander.y * 0.45 * much)) * Basis(b.x.normalized(), deg_to_rad((shoved * 0.75 + _wander.x * 0.4) * much)) * b
	var size := rig.size()
	g.now = Transform3D(b, place + off + b.z * float(made.get("back", 0.03)) * k - b * (g.grip * size))
	# Stood on the deck by his boot: it stays there while he sways, but for
	# what his hand on it does to it.
	g.deck = 1.0 if _fresh and h.has("deck") else move_toward(g.deck, 1.0 if h.has("deck") else 0.0, dt * 2.2)
	if g.deck > 0.0 and h.has("deck"):
		g.now = g.now.interpolate_with(_stood(g, h, f), TrooperRig.ease(g.deck))
	if from_back.is_valid() and draw < ends - 0.001:
		g.now = _off_back(g, f)


## The way a launcher comes off his back and round him onto his shoulder: how
## far through it (`draw`), where its grip is then from between his shoulders
## (as in Guns.HOLDS), the way its muzzle points and its top. Out behind his
## right hip, forward past his side with his elbow inside it, across his front
## where his other hand takes it, up with its tail swung out to his right, and
## over the shoulder from there. (Casper: "the RPS needs to be brought around
## his body, at the moment he brings it from under and it clips through his arm".)
const ROUND_HIM := [
	[0.40, Vector3(-0.43, -0.43, -0.17), Vector3(-0.12, -0.93, 0.34), Vector3(-0.3, 0.2, -1.0)],
	[0.54, Vector3(-0.47, -0.40, 0.10), Vector3(0.06, -0.52, 0.85), Vector3(-0.35, 0.9, -0.2)],
	[0.68, Vector3(-0.31, -0.27, 0.34), Vector3(0.52, 0.06, 0.85), Vector3(-0.35, 1.0, 0.1)],
	[0.82, Vector3(-0.25, 0.04, 0.38), Vector3(0.80, 0.10, 0.60), Vector3(-0.1, 1.0, 0.0)],
	[0.92, Vector3(-0.18, 0.155, 0.27), Vector3(0.34, 0.10, 0.94), Vector3(0.0, 1.0, 0.0)]]
const LEAVES := 0.30             # ... and when it leaves the clamp there
const IN_FRONT := 0.80           # ... and how far along it is held across his front

func _off_back(g: Held, f: Transform3D) -> Transform3D:
	var size := rig.size()
	var hangs: Transform3D = from_back.call()
	var ts := [LEAVES]
	var ps := [hangs * (g.grip * size)]
	var qs := [hangs.basis.get_rotation_quaternion()]
	var fb := f.basis.orthonormalized()
	for e in ROUND_HIM:
		if float(e[0]) > ends - 0.08:
			break
		ts.append(float(e[0]))
		ps.append(f * ((e[1] as Vector3) * size))
		qs.append((fb * Basis.looking_at((e[2] as Vector3).normalized(), e[3])).get_rotation_quaternion())
	ts.append(ends)
	ps.append(g.now * (g.grip * size))
	qs.append(g.now.basis.orthonormalized().get_rotation_quaternion())
	var n := ts.size()
	if draw <= LEAVES:
		return hangs
	var i := 0
	while i < n - 2 and draw > float(ts[i + 1]):
		i += 1
	# Through all of them without a stop: a curve in place and in turn.
	var h: float = float(ts[i + 1]) - float(ts[i])
	var x: float = (draw - float(ts[i])) / h
	var v0: Vector3 = _speed_at(ts, ps, i) * h
	var v1: Vector3 = _speed_at(ts, ps, i + 1) * h
	var x2 := x * x
	var x3 := x2 * x
	var at: Vector3 = ps[i] * (2.0 * x3 - 3.0 * x2 + 1.0) + v0 * (x3 - 2.0 * x2 + x) + ps[i + 1] * (3.0 * x2 - 2.0 * x3) + v1 * (x3 - x2)
	var a: Quaternion = qs[i]
	var b: Quaternion = qs[i + 1]
	var turn := _turned(a, b)
	var w0 := _spin_at(ts, qs, i) * h
	var w1 := _spin_at(ts, qs, i + 1) * h
	var r := w0 * (x3 - 2.0 * x2 + x) + turn * (3.0 * x2 - 2.0 * x3) + w1 * (x3 - x2)
	var q := a if r.length() < 0.00001 else (Quaternion(r.normalized(), r.length()) * a).normalized()
	var lies := Basis(q)
	# (Down on a knee: its muzzle stays off the ground.)
	var muzzle: Vector3 = at + lies * (((Guns.LIST[what].muzzle as Vector3) - g.grip) * size)
	at.y += maxf(0.0, 0.07 - muzzle.y)
	return Transform3D(lies, at - lies * (g.grip * size))


static func _speed_at(ts: Array, ps: Array, i: int) -> Vector3:
	if i == 0 or i == ts.size() - 1:
		return Vector3.ZERO
	return ((ps[i + 1] as Vector3) - ps[i - 1]) / (float(ts[i + 1]) - float(ts[i - 1]))


static func _spin_at(ts: Array, qs: Array, i: int) -> Vector3:
	if i == 0 or i == ts.size() - 1:
		return Vector3.ZERO
	return (_turned(qs[i - 1], qs[i]) + _turned(qs[i], qs[i + 1])) / (float(ts[i + 1]) - float(ts[i - 1]))


## How high its barrels are with its grip there, held level.
func _bore(grip_at: Vector3) -> float:
	return grip_at.y + (Guns.LIST[what].muzzle.y - Guns.LIST[what].grip.y) * rig.size()


## Where a scene has it. His own hold keeps up with it, place and speed, so
## that it has nothing to catch up with once the scene lets go.
func _follow_lead(g: Held, f: Transform3D, dt: float, o: float) -> void:
	g.now = g.led
	var inv := f.affine_inverse()
	var at := inv * (g.led * (g.grip * rig.size()))
	var q := (inv.basis * g.led.basis).orthonormalized().get_rotation_quaternion()
	if _fresh or g.at_v == Vector3.INF or dt < 0.0001:
		g.at_v = Vector3.ZERO
		g.q_v = Vector3.ZERO
	else:
		g.at_v = g.at_v.lerp(((at - g.at) / dt).limit_length(3.0), 0.5)
		g.q_v = g.q_v.lerp((_turned(g.q, q) / dt).limit_length(9.0), 0.5)
	g.at = at
	g.q = q
	g.goal = at + g.at_v * 2.0 / o
	g.goal_q = q
	if g.q_v.length() > 0.001:
		g.goal_q = (Quaternion(g.q_v.normalized(), g.q_v.length() * 2.0 / o) * q).normalized()
	g.off = Vector3.ZERO
	g.off_v = Vector3.ZERO
	g.last = Vector3.INF
	g.swing = Vector4.ZERO
	g.kick = 0.0
	g.kick_v = 0.0
	g.deck = 0.0


## On the deck at `deck` (his own space), on its `foot` (its muzzle, if the
## hold doesn't say), leaning the way `way` has it and a little with his
## shoulders.
func _stood(g: Held, h: Dictionary, f: Transform3D) -> Transform3D:
	var size := rig.size()
	var way: Vector3 = (h.way as Vector3).normalized()
	way += Vector3(f.origin.x, 0.0, f.origin.z) * 0.10 * signf(way.y)
	var b := Basis.looking_at(way.normalized(), h.get("up", Vector3.UP))
	return Transform3D(b, (h.deck as Vector3) * size - b * ((h.get("foot", Guns.LIST[what].muzzle) as Vector3) * size))


## The turn from one way of lying to another, as an axis times its angle.
static func _turned(from: Quaternion, to: Quaternion) -> Vector3:
	if from.dot(to) < 0.0:
		to = -to
	var q := (to * from.inverse()).normalized()
	var v := Vector3(q.x, q.y, q.z)
	var l := v.length()
	return Vector3.ZERO if l < 0.000001 else v / l * 2.0 * atan2(l, q.w)


## His hands on them, and the guns in his hands. An arm that isn't this
## layer's (a gesture, a man to see to) stays the clip's, and a gun with
## nobody else's hand on it goes with its own hand.
func _arms(sk: Skeleton3D, to_rig: Transform3D, facing: Basis, w: float) -> void:
	var made: Dictionary = Guns.LIST[what]
	var done := {}
	for g: Held in guns:
		var s := g.side
		var o := "l" if s == "r" else "r"
		var mine := TrooperRig.ease(float(own[s]))
		var at := g.now
		if g.stow > 0.0:
			at = at.interpolate_with(_holster(sk, to_rig, s, g), TrooperRig.ease(g.stow))
		elif mine < 0.999 and not made.get("strapped", false) and not from_back.is_valid() and not _is_led(g):
			# In his fist, wherever the clip has that, or on its sling.
			if not rig._tube_out():      # (else TrooperRig._on_sling sees to it)
				var hang := rig.slung_at(to_rig) if rig.slung > 0.0 else _in_fist(sk, to_rig, s if guns.size() > 1 else rig.gun_side(), g)
				at = hang.interpolate_with(g.now, mine)
		if g.to_spin > 0.0:
			at = _twirled(g, at, _dt)
		var h := _hold(s)
		# (one hold can have his hand somewhere else on it: it goes over to
		# there from where it was)
		var on := String(h.get("main", made.get("main", "grip")))
		if g.on != on:
			g.on_was = g.on if g.on != "" else on
			g.on_w = 1.0 if g.on == "" or _fresh else 0.0
			g.on = on
		g.on_w = minf(1.0, g.on_w + _dt * 2.8)
		if g.on_w < 1.0:
			_hand_to(sk, to_rig, s, at, made.hands[g.on_was], facing, made.elbow, mine)
		var bends: Vector3 = h.get("elbow", made.elbow)
		if clear > 0.0 and w > 0.0 and made.has("over_elbow"):      # (heaved up, his elbow stays down)
			bends = bends.normalized().slerp((made.over_elbow as Vector3).normalized(), TrooperRig.ease(w))
		if from_back.is_valid():     # (behind him it goes out and back, not in under his own arm)
			bends = BEHIND.slerp(INSIDE, TrooperRig.ease(draw, 0.34, 0.54)).slerp(bends.normalized(), TrooperRig.ease(draw, 0.66, minf(0.9, ends)))
		_hand_to(sk, to_rig, s, at, made.hands[on], facing, bends, mine * TrooperRig.ease(g.on_w))
		done[s] = true
		var close: Dictionary = made.hands[on]
		_shut(s, float(close.get("curl", 1.0)), lerpf(float(close.get("rest", 0.8)), float(close.get("fire", 0.35)), w), maxf(mine, 1.0 - TrooperRig.ease(g.stow)))
		if made.hands.has("other") and guns.size() == 1:
			var both := float(h.get("both", 1.0)) * TrooperRig.ease(float(own[o])) * mine
			_other = both if _fresh or _is_led(g) else move_toward(_other, both, _dt * 5.0)
			if _other > 0.001:
				var there: Dictionary = made.hands[h.get("other", "other")]
				_hand_to(sk, to_rig, o, at, there, facing, h.get("elbow_o", made.elbow_o), TrooperRig.ease(_other))
				_shut(o, float(there.get("curl", 0.8)), float(there.get("rest", 0.0)), TrooperRig.ease(_other))
		g.node.transform = at
		g.node.visible = not rig.gun_away if not from_back.is_valid() else draw > LEAVES - 0.02 and not rig.tube_away
		if made.get("rifle", false):
			rig.sling_seen(to_rig)


## His fingers round it, as far as that hand is on it (`w`; the rest of the way
## they are his clip's: a pistol in its holster leaves him an open hand).
func _shut(s: String, curl: float, straight: float, w: float) -> void:
	if w <= 0.001 or not rig._fist_shut.has(s):
		return
	var sk := rig._sk
	var was := {}
	if w < 0.999:
		for i in rig._fist_shut[s]:
			was[i] = sk.get_bone_pose_rotation(i)
	rig._grip(s, curl, straight)
	for i in was:
		sk.set_bone_pose_rotation(i, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), w))


## Round his trigger finger.
func _twirled(g: Held, at: Transform3D, dt: float) -> Transform3D:
	var left := g.to_spin - g.spun
	var speed := minf(TAU * 2.6, TAU * 0.5 + minf(g.spun, left) * 7.0)
	g.spun += speed * dt
	if g.spun >= g.to_spin:
		g.spun = 0.0
		g.to_spin = 0.0
		return at
	var pin := at * ((g.grip + Vector3(0.0, 0.035, -0.045)) * rig.size())
	var turn := Basis(at.basis.x.normalized(), -g.spun)
	return Transform3D(turn, pin) * Transform3D(Basis.IDENTITY, -pin) * at


## In its holster: at the outside of his thigh, and it goes with the leg.
func _holster(sk: Skeleton3D, to_rig: Transform3D, s: String, g: Held) -> Transform3D:
	var i: int = rig._bone[s + "_thigh"]
	var leg := (to_rig.basis * sk.get_bone_global_pose(i).basis).orthonormalized() * (to_rig.basis * sk.get_bone_global_rest(i).basis).orthonormalized().inverse()
	var out := 1.0 if s == "l" else -1.0
	var size := rig.size()
	var b := leg * Basis.looking_at(Vector3(0.04 * out, -1.0, -0.06).normalized(), Vector3.BACK)
	return Transform3D(b, to_rig * sk.get_bone_global_pose(i).origin + leg * (Vector3(0.125 * out, -0.03, 0.0) * size) - b * (g.grip * size))


var _other := 1.0                # how far his other hand is on it


## Where a gun is that simply lies in his fist: its grip up his knuckles, its
## barrel the way his hand goes.
func _in_fist(sk: Skeleton3D, to_rig: Transform3D, s: String, g: Held) -> Transform3D:
	var hand: int = _arm[s][2]
	var x := sk.get_bone_global_pose(hand)
	var hb := (to_rig.basis * x.basis).orthonormalized()
	var on: Dictionary = Guns.LIST[what].hands[Guns.LIST[what].get("main", "grip")]
	var b := hb * (_hand_m[s] as Basis) * _lies(on, s).inverse()
	if Guns.LIST[what].get("rifle", false):        # (long: it hangs in his hand, muzzle at the ground ahead)
		var way: Vector3 = (rig._model.transform.basis * TrooperRig.HANG.lerp(rig.one_hand, rig.one_hand_w)).normalized()
		way = rig.off_deck(way, to_rig * (x * (_fist_at[s] as Vector3)))
		b = Basis(b.get_rotation_quaternion().slerp(Basis.looking_at(way, rig._roll_up(way, Vector3.ZERO, 0.0)).get_rotation_quaternion(), 0.85))
	return Transform3D(b, to_rig * (x * (_fist_at[s] as Vector3)) - b * (g.grip * rig.size()))


## How a hand lies on a gun: [fingers, palm, the third], in the gun's space.
static func _lies(on: Dictionary, s: String) -> Basis:
	var f: Vector3 = on.fingers
	var p: Vector3 = on.palm
	if on.get("side", "r") != s:
		f.x = -f.x
		p.x = -p.x
	f = f.normalized()
	p = (p - f * p.dot(f)).normalized()
	return Basis(f, p, f.cross(p))


## One arm to its place on a gun: the hand lies on it as Guns says, the elbow
## goes the way it is told, and the forearm turns with the wrist.
var comes_from := []              # where his right hand is while it is still on another gun: [the wrist, its turn, the elbow's way] (the skeleton's space), or empty

func _hand_to(sk: Skeleton3D, to_rig: Transform3D, s: String, gun: Transform3D, on: Dictionary, facing: Basis, elbow: Vector3, w: float) -> void:
	if w <= 0.001:
		return
	var at: Vector3 = on.at
	if on.get("side", "r") != s:
		at.x = -at.x
		elbow.x = -elbow.x
	var hb := gun.basis.orthonormalized() * _lies(on, s) * (_hand_m[s] as Basis).inverse()
	var fist := gun * (at * rig.size())
	var scale := to_rig.basis.get_scale().x
	var wrist := fist - hb * ((_fist_at[s] as Vector3) * scale)
	var back := to_rig.affine_inverse()
	var rb := to_rig.basis.orthonormalized().inverse()
	var to := back * wrist
	var q := (rb * hb).get_rotation_quaternion()
	var pole := (rb * (facing * elbow)).normalized()
	if s == "r" and not comes_from.is_empty() and w < 0.999:
		# (straight over from his other gun: the hand goes from there to here.
		# Blending the two arms' joints would swing it off its way.)
		to = (comes_from[0] as Vector3).lerp(to, w)
		q = (comes_from[1] as Quaternion).slerp(q, w)
		pole = (comes_from[2] as Vector3).slerp(pole, w)
		w = TrooperRig.ease(w, 0.0, 0.15) if rig.tube_alone else 1.0
	arm_to(sk, _arm[s], to, q, pole, _rest_q[s], w)


## Bend an arm so that its hand is at `to`, turned as `hand_q` (the
## skeleton's space), the elbow out towards `pole`. The upper arm is rolled so
## that the elbow bends the way an elbow does, and the forearm takes most of
## the wrist's turn: neither can flip from one frame to the next.
static func arm_to(sk: Skeleton3D, arm: Array, to: Vector3, hand_q: Quaternion, pole: Vector3, rest_q: Quaternion, w := 1.0) -> void:
	var up: int = arm[0]
	var fo: int = arm[1]
	var ha: int = arm[2]
	var was := [sk.get_bone_pose_rotation(up), sk.get_bone_pose_rotation(fo), sk.get_bone_pose_rotation(ha)]
	var a := sk.get_bone_global_pose(up).origin
	var ab := sk.get_bone_rest(fo).origin.length()
	var bc := sk.get_bone_rest(ha).origin.length()
	var d := to - a
	if d.length() < 0.0000001:
		return
	var dist := clampf(d.length(), absf(ab - bc) * 1.05, (ab + bc) * 0.997)
	var dir := d.normalized()
	var out := (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((ab * ab + dist * dist - bc * bc) / (2.0 * ab * dist), -1.0, 1.0)
	var elbow := a + dir * (ab * ca) + out * (ab * sqrt(1.0 - ca * ca))
	var wrist := a + dir * dist
	var hinge := -(elbow - a).cross(wrist - elbow).normalized()
	BodyLayer._set_global(sk, up, _along((elbow - a).normalized(), hinge))
	var straight := _along((wrist - elbow).normalized(), hinge)
	var q := straight.inverse() * hand_q * rest_q.inverse()
	var twist := wrapf(2.0 * atan2(q.x, q.w), -PI, PI)
	BodyLayer._set_global(sk, fo, straight * Quaternion(Vector3.RIGHT, twist * FORE_SHARE))
	BodyLayer._set_global(sk, ha, hand_q)
	if w < 0.999:
		sk.set_bone_pose_rotation(up, (was[0] as Quaternion).slerp(sk.get_bone_pose_rotation(up), w))
		sk.set_bone_pose_rotation(fo, (was[1] as Quaternion).slerp(sk.get_bone_pose_rotation(fo), w))
		sk.set_bone_pose_rotation(ha, (was[2] as Quaternion).slerp(sk.get_bone_pose_rotation(ha), w))


## A bone that runs along `x`, its hinge along `z`.
static func _along(x: Vector3, z: Vector3) -> Quaternion:
	z = (z - x * z.dot(x)).normalized()
	return Basis(x, z.cross(x), z).get_rotation_quaternion()
