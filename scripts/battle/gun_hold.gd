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
const OVER := 0.27               # metres he can heave a gun up from his hip
const MOST_LAG := 0.07           # metres it may trail behind his chest
const NODS_AT := 13.0            # a pistol that stands up in his fist: how fast his wrist lets it nod and brings it back (radians a second)
const HOPS_AT := 15.0            # ... and how fast his shoulders bounce on his body
const NODS := 2.2                # how fast a gun with that much weight nods with his back (radians a second)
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

var haste := 1.0                 ## how much faster than INTO he puts his pistols away just now (a scene)

## Fired from the hip over a crate: how high its barrels must be to clear that
## (metres over his boots; 0 = nothing in the way). `reach` in Guns.LIST is as
## high as he gets it.
var clear := 0.0
var heave := OVER                ## ... and how far up he may get it (over the bags of a trench: to his shoulder)

## Firing something big, he is pushed back and has to fight its muzzle down (0
## to 1 or so; `shove`, `climb` in Guns.LIST).
var shoved := 0.0
var _shove_v := 0.0
var _wander := Vector2.ZERO      # where the muzzle has got to meanwhile (degrees: up, to his left)

var _tip := 0.0                  # how far its muzzle is swung up just now (1 = straight up)
var _looks := 0.0                # how far his head is down over it
var _lifted := 0.0               # how far he has heaved it up to get past an edge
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
var _yaw := 0.0                  # the way his chest has faced lately: a heavy gun doesn't swing with his shoulders (`steady` in Guns.LIST)
var _still := 0.0                # ... and how little one does in the hold he is in (`steady` there)
var _drags := 0.0                # ... and the way that gun has got round with him so far
var _tilts := Quaternion.IDENTITY      # ... and how far it has nodded with him: his back is up from a crouch before that much is
var _square := 0.0               # ... and the way his clip alone has it (`turned` in a hold)
var _sink := 0.0                 # how far his knees give under it just now, metres, and how fast that goes
var _sink_v := 0.0
var _in := 0.0                   # seconds he has been in this hold, the last one, and how slowly he comes out of that
var _was_in := ""
var _slowly := 0.0
var _tips := 0.0                 # how far it rocks under his other hand (degrees), and how far that is off it (metres): a pat on a power pack
var _pats := 0.0
var _seen := -9.0                # when he was drawn last, by his own clock (a pause isn't time gone by)
var _seen_at := 0                # ... and which frame that was
var _high := 0.0                 # how high his body has been lately, as his shoulders feel it (metres), and how fast that goes
var _high_v := 0.0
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
	var eases := 0.0             # how firmly it goes with his chest in this hold (`loose` there, else its `follow`)
	var nod := Vector2.ZERO      # how far its muzzle nods over his fist with that: ahead, and to his left (degrees), and how fast that goes
	var nod_v := Vector2.ZERO
	var eased := Vector3.ZERO    # standing about he never has it quite where he had it: how far off it is (metres; ahead and out to his side, degrees), where that goes, and when he thinks of another
	var eased_to := Vector3.ZERO
	var eased_q := Vector2.ZERO
	var eased_q_to := Vector2.ZERO
	var eased_for := 0.0
	var hop := 0.0               # how far his shoulder on that side is up just now (metres), and which way that swings his elbow (as in `elbow`)
	var pump := Vector3.ZERO
	var kick := 0.0              # a shot: back and up, a spring
	var kick_v := 0.0
	var swing := Vector4.ZERO    # how it goes with his stride now (metres, and w = degrees of tipping)
	var stow := 0.0              # a pistol: 1 = in its holster
	var hold := ""               # which of its holds it is in (`stance`, but on its way to its holster)
	var down := false            # ... and it's down at his side, so that it can go there
	var ready := 1.0             # ... and out of it, how far it goes with his aim yet (first it comes out, then up)
	var spun := 0.0              # round his finger: how far through it (0 to 1), how often round, and how long it takes
	var to_spin := 0.0
	var spin_for := 0.0
	var spin_wait := 0.0         # ... and how long until it starts
	var round_him := 0.0         # how far round his side it has to go to its holster: that takes longer
	var aside := 0.0               # how far it is out of the way of his legs
	var hip := 0.0               # how far that arm is bent the way it is at his holster
	var room := 0.0              # how far he has it out to his side for that
	var barrels: Node3D          # what turns when it fires, and how fast that goes (radians a second)
	var turning := 0.0
	var mark = null              # its own man (world space), when he has two
	var mark_dir := Vector3.BACK
	var mark_w := 0.0
	var hot := 0.0               # seconds since the last shot it is kept turning for
	var now := Transform3D.IDENTITY
	var on := ""                 # which of its places his trigger hand is on, where on it that hand set out from (a place like those in Guns), and how far over it is
	var on_was := {}
	var on_w := 1.0
	var on_now := {}             # ... and where it has got to: if he thinks better of it, it goes on from there
	var on_o := ""               # ... and the same for the other one
	var on_o_was := {}
	var on_o_w := 1.0
	var on_o_now := {}
	var wing := 0.0              # how far his trigger hand's elbow is out of the way meanwhile, which way, and what's left of that from the last time
	var wing_way := Vector3.DOWN
	var wing_left := 0.0
	var loose := 0.0             # how loose the other one's wrist is, off the gun
	var loose_left := 0.0
	var middle := Vector3.INF    # where the middle of it was, and how fast that went (his knees feel it)
	var middle_v := Vector3.ZERO
	var bend := Vector3.ZERO     # the way the elbow of that hand goes now, and the other one's: from one hold into the next they swing over
	var bend_o := Vector3.ZERO
	var bend_by := Vector3.ZERO  # ... by way of these: the elbow of a man with a long gun starts off gently too
	var bend_o_by := Vector3.ZERO
	var deck := 0.0              # how far it stands on the deck by itself, and where that is (he lifts it off again from there)
	var stood := Transform3D.IDENTITY
	var shy := Vector3.ZERO      # how far his legs have pushed it out of their way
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
	for s in ["l", "r"]:
		var in_it := rig._model.find_child("holster_pistol_" + s, true, false)
		if in_it != null and Guns.LIST[what].get("small", false) and guns.any(func(g): return g.side == s):
			_in_leather[s] = in_it
	if not _in_leather.is_empty():
		leather = Holsters.of(rig)
	var chest: int = rig._bone.chest
	_mid = ((to_rig * sk.get_bone_global_rest(_arm.l[0]).origin) + (to_rig * sk.get_bone_global_rest(_arm.r[0]).origin)) * 0.5 - to_rig * sk.get_bone_global_rest(chest).origin
	_fresh = true


## His chest as the guns see it: between his shoulders, turned the way he
## faces, and of how far he bends only `follow`. steady: how little it turns with
## his shoulders from one step to the next.
func _frame(follow: float, steady := 0.0) -> Transform3D:
	var c := rig.chest()
	var ahead := c.basis.z
	var yaw := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var tip := (yaw.inverse() * c.basis).get_rotation_quaternion()
	if steady > 0.0:
		yaw = Basis(Vector3.UP, lerp_angle(atan2(ahead.x, ahead.z), _yaw, steady))
	return Transform3D(yaw * Basis(Quaternion.IDENTITY.slerp(tip, follow)), c.origin + c.basis * _mid)


## His back as the launcher comes round him: [draw, (bows, turns to his left,
## tips to his left; degrees)]. Down and round to his right for it, then away from
## it as he has all of its weight out there on one arm, and in under it as it
## comes down on his shoulder.
const LEANS := [[0.0, Vector3.ZERO], [0.12, Vector3(4.0, -9.0, -2.0)], [0.25, Vector3(7.0, -17.0, -5.0)], [0.36, Vector3(3.0, -18.0, 0.0)],
	[0.48, Vector3(-1.0, -13.0, 6.5)], [0.60, Vector3(2.0, -4.0, 5.0)], [0.74, Vector3(6.0, 4.0, 1.0)], [0.87, Vector3(5.0, 7.0, 3.0)], [1.0, Vector3.ZERO]]


## ... and his knees give as he has it off the clamp, and once more as it comes
## down on him (metres).
const GIVES := [[0.0, 0.0], [0.20, 0.0], [0.33, 0.035], [0.50, 0.022], [0.66, 0.0], [0.86, 0.0], [0.97, 0.035], [1.0, 0.035]]


func leaning() -> bool:
	return _lean.length() > 0.05


## His back's share of a hold, before anything else turns it (BodyLayer, first).
func back(sk: Skeleton3D, dt: float) -> void:
	var h := _hold("r")
	var want: Vector3 = h.get("lean", Vector3.ZERO) if rig.in_hands() == self else Vector3.ZERO
	var stiff := Vector2(70.0, 16.0)
	var clip := rig.chest().basis.z
	_square = atan2(clip.x, clip.z) if _fresh else lerp_angle(_square, atan2(clip.x, clip.z), 1.0 - exp(-dt / 0.6))
	if h.has("turned") and rig.in_hands() == self:
		want.y = clampf(rad_to_deg(angle_difference(_square, deg_to_rad(float(h.turned)))), -36.0, 36.0)
	if from_back.is_valid() and draw < 1.0 and not rig.tube_away:
		want += _on_way(LEANS, draw) * (1.0 - TrooperRig.ease(draw, ends - 0.2, ends))
		stiff = Vector2(170.0, 25.0)
	_lean_v += ((want - _lean) * stiff.x - _lean_v * stiff.y) * dt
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
func _hold(side: String, which := stance) -> Dictionary:
	var all: Dictionary = Guns.HOLDS[what]
	var h: Dictionary = all.get(which, all.rest)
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


## For his boots: [how far he bends his knees (for the shots, and under what he
## heaves about), how far he is pushed back
## (metres)] with his gun up as far as `w`.
func stand(w: float) -> Array:
	var made: Dictionary = Guns.LIST[what]
	return [float(made.get("brace", 0.0)) * w * rig.size() + maxf(0.0, _sink), float(made.get("shove", 0.0)) * shoved * rig.size()]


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
## seconds: how long that takes (0: as long as it does). after: his left one starts
## so much later (seconds).
func twirl(times := 2, seconds := 0.0, after := 0.0) -> void:
	for g: Held in guns:
		if g.to_spin <= 0.0 and (g.stow < 0.1 or not _put_by(g)):      # (still coming out: as soon as it is)
			g.to_spin = times
			g.spin_for = seconds if seconds > 0.0 else (0.18 + 0.42 * times) * (1.0 if g.side == "r" else 1.05)
			g.spin_wait = after if g.side == "l" else 0.0
			g.spun = 0.0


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
	return g.side == "l" and not rig.points and (rig.one_hand_w > 0.3 or rig.hand_busy("l"))


## How long until the pistol in his right hand is out of its holster, seconds (0:
## it is, or it is to stay there).
func drawing() -> float:
	var g: Held = guns[0]
	return 0.0 if g.stow <= 0.2 or _put_by(g) else (g.stow - 0.2) * OUT_OF * (1.0 + 0.5 * g.round_him)


## Everything of it, once a frame, after his clip and his back. w: how far
## he has it up; aim: the way to the man (rig space).
func step(sk: Skeleton3D, dt: float, w: float, aim: Vector3) -> void:
	if _arm.is_empty() or guns.is_empty():
		return
	# (out of sight for a while, a cut: his pistols are where they belong by now)
	if Guns.LIST[what].get("small", false) and rig._t > _seen + 0.4 and Engine.get_process_frames() > _seen_at + 3:
		_fresh = true
	_seen = rig._t
	_seen_at = Engine.get_process_frames()
	_time += dt
	_dt = dt
	if leather != null:
		leather.give()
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
	var was := own.duplicate()
	for s in ["l", "r"]:
		if led:
			free[s] = own[s]
		own[s] = float(free[s]) if _fresh else move_toward(float(own[s]), float(free[s]), dt * (1.3 * (1.0 + haste) * (2.0 if haste > 1.0 and float(own[s]) > OFF_IT_BY else 1.0) if guns.any(func(g): return g.side == s and g.stow >= 1.0) else 3.6))
	var sides: Dictionary = (Guns.HOLDS[what] as Dictionary).get("hip", {})
	for g: Held in guns:
		if sides.is_empty() or _is_led(g) or _fresh:
			g.down = true
		elif not _put_by(g) and g.stow <= 0.0:
			g.down = false
		elif not g.down:             # (from beside his head it comes down before him first)
			g.down = g.at.distance_to(_want(g, sides)[0]) < 0.17 * rig.size()
		if not _put_by(g) and (_is_led(g) or g.stow <= 0.0 or float(free[g.side]) >= 0.5):
			if _is_led(g):
				g.stow = 0.0
			elif float(own[g.side]) > 0.97:    # his hand is on it first, and then it comes out
				g.stow = maxf(0.0, g.stow - dt / (OUT_OF * (1.0 + 0.5 * g.round_him)))
		elif _fresh or rig.gun_away:
			g.stow = 1.0
		elif _is_led(g):             # (the scene has it still)
			g.stow = 0.0
		elif g.stow < 1.0:           # into its holster, and only then the hand goes
			own[g.side] = move_toward(float(was[g.side]), 1.0, dt * 6.0)
			if float(own[g.side]) > 0.6 and g.down:
				# (in a hurry it slides home the faster: turning over the holster takes a wrist its time)
				g.stow = minf(1.0, g.stow + dt * haste * (1.0 if haste <= 1.0 else lerpf(1.0, 1.5, smoothstep(0.38, 0.6, g.stow))) / ((INTO if rig.carry == "away" else INTO * 0.65) * (1.0 + 0.5 * g.round_him)))
	if haste != 1.0 and guns.all(func(g): return g.stow >= 1.0 and float(own[g.side]) <= 0.0):
		haste = 1.0
	if from_back.is_valid() and not led:
		own.r = 0.0 if rig.tube_away else 1.0      # (_round_arms has them)
		own.l = own.r
	var h := _hold("r")
	_follow = lerpf(_follow, lerpf(float(h.get("follow", 0.6)), 1.0, w), 1.0 - exp(-8.0 * dt))
	var ahead := rig.chest().basis.z
	var faces := atan2(ahead.x, ahead.z)
	_yaw = faces if _fresh or led else lerp_angle(_yaw, faces, 1.0 - exp(-dt / 0.6))
	_in = _in + dt if stance == _was_in and not _fresh else 0.0
	if stance != _was_in:
		_slowly = float((Guns.HOLDS[what] as Dictionary).get(_was_in, {}).get("out", 0.0)) if w < 0.02 else 0.0
		_was_in = stance
	elif _in > 1.2 or w > 0.02:
		_slowly = 0.0
	_still = lerpf(_still, float(h.get("steady", 0.0)), 1.0 if _fresh else 1.0 - exp(-8.0 * dt))
	var f := _frame(_follow, maxf(_still, float(Guns.LIST[what].get("steady", 0.0))) * (1.0 - w))
	if Guns.LIST[what].has("steady"):       # (nor as fast as they do, when he lands and is off in one go)
		var so := atan2(f.basis.z.x, f.basis.z.z)
		_drags = so if _fresh or led else rotate_toward(_drags, so, dt * (4.0 if clear == 0.0 else 15.0))
		var nods := (Basis(Vector3.UP, -so) * f.basis).get_rotation_quaternion()
		var far := _tilts.angle_to(nods)
		_tilts = nods if _fresh or led or far < 0.0001 else _tilts.slerp(nods, maxf(w, minf(1.0, dt * NODS / far)))
		f.basis = Basis(Vector3.UP, so + angle_difference(so, _drags) * (1.0 - w)) * Basis(_tilts)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var foot := (to_rig * sk.get_bone_global_pose(rig._bone.l_foot).origin).z - (to_rig * sk.get_bone_global_pose(rig._bone.r_foot).origin).z
	_stride = lerpf(_stride, clampf(foot / (0.62 * rig.size()), -1.2, 1.2), 1.0 - exp(-22.0 * dt))
	_bounces(f.origin.y / rig.size(), dt)
	for g: Held in guns:
		var up := w
		var as_is := stance
		if Guns.LIST[what].get("small", false):
			# (told to fire with it in its holster, he draws it to his side first:
			# straight out at the man his elbow went over the top of his arm)
			var by := not sides.is_empty() and (g.stow > 0.0 or _put_by(g))
			g.ready = move_toward(g.ready, 0.0 if g.stow > 0.2 or by and _put_by(g) else 1.0, dt / 0.16) if not _fresh else 1.0 if g.stow <= 0.2 else 0.0
			up = w * TrooperRig.ease(g.ready)
			if g.ready < 0.5 and stance.begins_with("aim"):
				as_is = "low" if rig._player != null and Guns.stance_of(String(rig._player.current_animation)) == "low" else "rest"
			if by and (g.ready < 0.5 or not stance.begins_with("aim")):
				as_is = "hip"
		g.hold = as_is
		_carry(g, _hold(g.side, as_is), f, dt, up, aim)
		if Guns.LIST[what].get("small", false) and not _is_led(g):
			_off_legs(sk, to_rig, g, dt, up)
	if from_back.is_valid():
		_sink = lerpf(_sink, _track(GIVES, draw) if draw < 1.0 else 0.0, 1.0 - exp(-11.0 * dt))
		_watch_it(sk, to_rig, dt)
	_eyes(sk, to_rig, w, aim)
	_look_over(sk, to_rig, h, w)
	if from_back.is_valid() and not led:
		_round_arms(sk, to_rig, f, w)
	else:
		_arms(sk, to_rig, f.basis, w)
	_fresh = false


## His shoulders are no part of a statue: as his body goes down on a boot they
## stay up a moment, and go down as it comes up (`hop`, `pump` in a hold).
func _bounces(high: float, dt: float) -> void:
	if _fresh or absf(high - _high) > 0.2:
		_high = high
		_high_v = 0.0
	var n := maxi(1, ceili(dt / 0.009))
	for i in n:
		_high_v += ((high - _high) * HOPS_AT * HOPS_AT - _high_v * 2.0 * 0.38 * HOPS_AT) * dt / n
		_high += _high_v * dt / n
	var up := _high - high
	for g: Held in guns:
		var h := _hold(g.side, g.hold if g.hold != "" else stance)
		var hop := float(h.get("hop", 0.0))
		var pump: Vector2 = h.get("pump", Vector2.ZERO)
		var k := _stride * (1.0 if g.side == "r" else -1.0)
		var to := clampf(up * hop + hop * 0.006 * sin(_time * 1.7 + 0.5) * float(h.get("sway", 1.0)) * 0.5 + (0.007 * k if pump.y > 0.0 else 0.0), -0.027, 0.031)
		var way := Vector3(-clampf(up * hop * pump.x * 4.0, -0.2, 0.35), 0.0, pump.y * k)
		var soft := 1.0 if _fresh else 1.0 - exp(-26.0 * dt)
		g.hop = lerpf(g.hop, to, soft)
		g.pump = g.pump.lerp(way, soft)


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


## Checking it, he bows his head to it, whoever is out there (`look`: how far
## round he turns to it). And a glance down at his pistols as they go round.
func _look_over(sk: Skeleton3D, to_rig: Transform3D, h: Dictionary, w: float) -> void:
	var spins := guns.any(func(g): return g.to_spin > 0.0 and g.spun < 0.6 and not _is_led(g))
	_looks = move_toward(_looks, maxf(float(h.get("look", 0.0)), 0.36 if spins else 0.0) * (1.0 - w), _dt * 2.6)
	var head := sk.find_bone(VB + "Head1")
	var neck := sk.find_bone(VB + "Neck1")
	if _looks < 0.001 or head == -1 or neck == -1:
		return
	var there := to_rig.basis.orthonormalized()
	var eyes := to_rig * sk.get_bone_global_pose(head).origin + Vector3(0.0, 0.08, 0.05) * rig.size()
	var now := (there * (sk.get_bone_global_pose(head).basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse() * (there.inverse() * Vector3.BACK))).normalized()
	var to: Vector3 = ((guns[0] as Held).now.origin - eyes).normalized()
	var turn := now.cross(to)
	if turn.length() < 0.01:
		return
	var q := Quaternion((there.inverse() * turn).normalized(), minf(now.angle_to(to), 0.9) * TrooperRig.ease(_looks))
	BodyLayer._turn(sk, neck, Quaternion.IDENTITY.slerp(q, 0.4))
	BodyLayer._turn(sk, head, Quaternion.IDENTITY.slerp(q, 0.6))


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
	var lift: Vector2 = made.get("lift", Vector2.ZERO)
	if not over:                        # (stepping out past an edge or back in: up, till he is round it)
		_lifted = move_toward(_lifted, 1.0 if rig.muzzle_up else 0.0, dt * 1.7)
		_tip = lift.x * TrooperRig.ease(_lifted)
		tip = _tip
	else:
		target.y += clampf(clear - _bore(f * target), 0.0, heave) * TrooperRig.ease(minf(1.0, w * 1.5))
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
	var eases := float(h.get("eases", 0.0)) * (1.0 - w)
	if eases > 0.0 or g.eased != Vector3.ZERO:
		g.eased_for -= dt
		if g.eased_for <= 0.0:
			g.eased_for = randf_range(1.6, 5.0)
			g.eased_to = Vector3(randf_range(-0.012, 0.012), randf_range(-0.042, 0.016), randf_range(-0.016, 0.022))
			g.eased_q_to = Vector2(randf_range(-3.0, 17.0), randf_range(-5.0, 9.0))
		var bit := 1.0 - exp(-2.6 * dt)
		g.eased = g.eased.lerp(g.eased_to * eases, bit)
		g.eased_q = g.eased_q.lerp(g.eased_q_to * eases, bit)
		if eases == 0.0 and g.eased.length() < 0.0005:
			g.eased = Vector3.ZERO
			g.eased_q = Vector2.ZERO
		target += g.eased * rig.size()
		tq = Quaternion(Vector3.BACK, deg_to_rad(-g.eased_q.y if g.side == "l" else g.eased_q.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(g.eased_q.x)) * tq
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
	if h.has("knock") and _in >= float(h.knock) and _in - dt < float(h.knock) and not _fresh:
		g.off_v += f.basis * Basis(g.q) * Vector3(-0.42, -0.10, 0.0)      # (his palm on it: see `pats` in Guns)
	# There, and stopping there: a spring that never swings past.
	var o := 5.9 / maxf(float(h.get("time", made.get("time", SWITCH))), _slowly)
	var n := maxi(1, ceili(dt / 0.009))
	var d := dt / n
	var about: Vector3 = (h.get("about", Vector3.ZERO) as Vector3) * rig.size()
	if about != Vector3.ZERO:           # (it turns over about the hand that has it, not about its grip)
		target += tq * about
		g.goal += g.goal_q * about
		g.at_v += g.q_v.cross(g.q * about)
		g.at += g.q * about
	for i in n:
		g.goal += (target - g.goal) * (1.0 - exp(-o * d))
		g.goal_q = g.goal_q.slerp(tq, 1.0 - exp(-o * d))
		g.at_v += ((g.goal - g.at) * o * o - g.at_v * 2.0 * o) * d
		g.at += g.at_v * d
		var turn := _turned(g.q, g.goal_q)
		g.q_v += (turn * o * o - g.q_v * 2.0 * o) * d
		if g.q_v.length() > 0.00001:
			g.q = (Quaternion(g.q_v.normalized(), g.q_v.length() * d) * g.q).normalized()
	if about != Vector3.ZERO:
		g.goal -= g.goal_q * about
		g.at -= g.q * about
		g.at_v -= g.q_v.cross(g.q * about)
	if made.has("heft"):
		_bears(g, float(made.heft), d * n)
	# An arm swings with the leg on its other side.
	var at := g.at
	var lies := g.q
	_tips = lerpf(_tips, _track(h.tips, _in) if h.has("tips") else 0.0, 1.0 - exp(-22.0 * dt))
	if absf(_tips) > 0.01:       # (what he does with it there)
		lies = lies * Quaternion(Vector3.BACK, deg_to_rad(_tips))
	var goes: Vector3 = h.get("swing", Vector3.ZERO)
	g.swing = g.swing.lerp(Vector4(goes.x, goes.y, goes.z, float(h.get("tip", 0.0))), 1.0 if _fresh else 1.0 - exp(-7.0 * dt))
	if g.swing.length_squared() > 0.00001:
		var k := _stride * (1.0 if g.side == "r" else -1.0)
		at += Vector3((g.swing.x if g.side == "r" else -g.swing.x) * k, g.swing.y * k, g.swing.z * k) * rig.size()
		lies = Quaternion(Vector3.RIGHT, -deg_to_rad(g.swing.w) * k) * lies
	if made.get("small", false):        # (it needs room to go round in: clear of his legs and his holster)
		g.room = move_toward(g.room, 1.0 if g.to_spin > 0.0 and g.spun < 0.9 and g.stow <= 0.0 else 0.0, dt / 0.28)
		var clear_of: Vector3 = (TWIRLS_UP if (h.way as Vector3).y > 0.7 else TWIRLS) * rig.size()
		if g.side == "r":
			clear_of.x = -clear_of.x
		at = at.lerp(clear_of, TrooperRig.ease(g.room) * (1.0 - w))
		lies = lies.slerp(Quaternion(Vector3.UP, PI) * Quaternion(Vector3.RIGHT, deg_to_rad(-12.0)), TrooperRig.ease(g.room) * (1.0 - w))
	# What it weighs: it comes after his chest, and swings a touch past it.
	var place := f * at
	var ow: float = h.get("loose", made.get("follow", 26.0))
	g.eases = ow if _fresh or g.eases == 0.0 else lerpf(g.eases, ow, 1.0 - exp(-7.0 * dt))
	ow = g.eases
	if g.last != Vector3.INF and place.distance_to(g.last) < 0.4:
		g.off -= place - g.last
	g.last = place
	for i in n:
		g.off_v += (-g.off * ow * ow - g.off_v * 2.0 * float(made.get("damp", 0.62)) * ow) * d
		g.off += g.off_v * d
		g.kick_v += (-g.kick * float(made.get("kick_k", 330.0)) - g.kick_v * float(made.get("kick_damp", 24.0))) * d
		g.kick += g.kick_v * d
	var off := g.off / (1.0 + g.off.length() / (MOST_LAG * 2.0))
	# One that stands up in his fist nods over it: ahead as he comes down on a
	# boot, back as he goes, and to the side his shoulders come from.
	var nods: float = h.get("nod", 0.0)
	if nods > 0.0 or g.nod.length_squared() > 0.0001:
		var o_in := (f.basis.inverse() * off) / rig.size()
		var to := Vector2(o_in.z * 1.2 - o_in.y, o_in.x) * nods * (1.0 - w)
		for i in n:
			g.nod_v += ((to - g.nod) * NODS_AT * NODS_AT - g.nod_v * 2.0 * 0.45 * NODS_AT) * d
			g.nod += g.nod_v * d
		if _fresh:
			g.nod = Vector2.ZERO
			g.nod_v = Vector2.ZERO
		lies = Quaternion(Vector3.RIGHT, deg_to_rad(g.nod.x)) * Quaternion(Vector3.BACK, deg_to_rad(-g.nod.y)) * lies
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
			if not over and tip > 0.0:
				up = up.rotated(aim, deg_to_rad(lift.y) * tip / lift.x)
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
	if g.deck > 0.0:
		if h.has("deck"):
			g.stood = _stood(g, h, f)
		g.now = g.now.interpolate_with(g.stood, TrooperRig.ease(g.deck))
	if from_back.is_valid() and draw < ends - 0.001:
		g.now = _off_back(g, f)
	elif made.has("girth"):
		g.shy = _off_his_legs(g.now, made.girth, Vector3.ZERO if _fresh else g.shy * exp(-dt * 14.0))
		g.now.origin += g.shy * (1.0 - TrooperRig.ease(g.deck))


## What it takes to heave that much about: his knees give as he pushes it up or
## catches it coming down, and he stands up again under it. heft: how much of
## its weight they feel.
func _bears(g: Held, heft: float, dt: float) -> void:
	if dt < 0.0001:
		return
	var middle := g.at + Basis(g.q) * (Vector3(0.0, 0.0, -0.40) * rig.size())
	if _fresh or g.middle == Vector3.INF or middle.distance_to(g.middle) > 0.3:
		g.middle_v = Vector3.ZERO
		_sink = 0.0
		_sink_v = 0.0
	else:
		var v := (middle - g.middle) / dt
		_sink_v += ((v.y - g.middle_v.y) * heft) - (_sink * 60.0 + _sink_v * 13.0) * dt
		_sink = clampf(_sink + _sink_v * dt, -0.03, 0.10)
		g.middle_v = v
	g.middle = middle


## A line of [[seconds, value], ...] in a hold.
static func _track(line: Array, t: float) -> float:
	for i in range(line.size() - 1, -1, -1):
		if t >= float(line[i][0]):
			if i == line.size() - 1:
				return float(line[i][1])
			return lerpf(float(line[i][1]), float(line[i + 1][1]), TrooperRig.ease(t, float(line[i][0]), float(line[i + 1][0])))
	return float(line[0][1])


## A long gun hangs where his thighs swing: a knee that comes up at it (a first
## step, up from a crouch, over a sill) pushes it out of the way, it doesn't go
## through. girth: [where on the gun that starts, where it ends (along its
## barrel, its own space), how thick it is there, how high its middle]. How far
## it has to go, from where it was (`out`): it stays on the side of his leg it is on.
const LEG := [0.115, 0.095, 0.085]      # how thick his leg is with the plates on: at his hip, his knee, his ankle
const LEG_SOFT := 0.012                 # it starts to give that long before they touch
const LEG_MOST := 0.22                  # and that is as far as his arms let it go

func _off_his_legs(at: Transform3D, girth: Array, out: Vector3) -> Vector3:
	var size := rig.size()
	var sk := rig._sk
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var a := at * (Vector3(0.0, float(girth[3]), float(girth[0])) * size)
	var b := at * (Vector3(0.0, float(girth[3]), float(girth[1])) * size)
	for s in ["l", "r", "l"]:      # (off the one may be into the other)
		var j := [to_rig * sk.get_bone_global_pose(rig._bone[s + "_thigh"]).origin, to_rig * sk.get_bone_global_pose(rig._bone[s + "_calf"]).origin,
			to_rig * sk.get_bone_global_pose(rig._bone[s + "_foot"]).origin]
		for i in 2:
			var near := Geometry3D.get_closest_points_between_segments(a + out, b + out, j[i], j[i + 1])
			var off := near[0] - near[1]
			var d := off.length()
			var along: float = (near[1] - (j[i] as Vector3)).length() / maxf(0.001, ((j[i + 1] as Vector3) - (j[i] as Vector3)).length())
			var x := (float(girth[2]) + lerpf(LEG[i], LEG[i + 1], along) + LEG_SOFT) * size - d
			if x <= 0.0 or d < 0.001:
				continue
			var m := LEG_SOFT * size
			out += off / d * (x * x / (4.0 * m) if x < 2.0 * m else x - m)
	return out.limit_length(LEG_MOST * size)


## The way a launcher comes off his back and round him onto his shoulder: how
## far through it (`draw`), where its grip is then from between his shoulders
## (as in Guns.HOLDS), the way its muzzle points and its top. The clamp lets go
## of it as his hand gets there and its lower end swings out into that, grip
## round to him; then upright round his right side, close by him, and past his
## own gun on its strap there; to his front, where his other hand comes up under
## it, and there it tips over, tail first, onto the shoulder. (Lying flat on its
## way, one end of it can only go through his arm: Casper, "the RPS needs to be
## brought around his body, at the moment he brings it from under and it clips
## through his arm".)
const ROUND_HIM := [
	[GRABS, Vector3(-0.243, -0.386, -0.166), Vector3(0.12, -0.99, -0.08), Vector3(0.95, 0.14, -0.28)],
	[0.363, Vector3(-0.355, -0.4, -0.19), Vector3(0.02, -0.98, -0.2), Vector3(0.77, 0.14, -0.62)],
	[0.471, Vector3(-0.544, -0.424, -0.104), Vector3(-0.11, -0.98, -0.14), Vector3(0.08, 0.13, -0.99)],
	[0.526, Vector3(-0.544, -0.414, 0.023), Vector3(-0.11, -0.99, -0.09), Vector3(-0.99, 0.12, -0.1)],
	[0.625, Vector3(-0.361, -0.328, 0.164), Vector3(0.08, -1, -0.02), Vector3(-0.78, -0.07, 0.62)],
	[0.798, Vector3(-0.168, -0.178, 0.244), Vector3(0.33, -0.69, 0.64), Vector3(-0.21, 0.61, 0.77)],
	[0.927, Vector3(-0.174, -0.01, 0.277), Vector3(0.25, -0.18, 0.95), Vector3(-0.11, 0.97, 0.21)]]
const LEAVES := 0.225            # ... when the clamp lets go of it there
const GRABS := 0.280             # ... when he has it by the grip
const KNEEL := Vector3(-0.001, 0.052, -0.011)      # ... down on a knee he brings it round so much further out and up, over his boot,
const KNEEL_TIPS := Vector3(0.11, -0.04, -0.25)      # ... and tipped so much (an axis times an angle)
const IN_FRONT := 0.80           # ... and how far along it is held across his front

func _off_back(g: Held, f: Transform3D) -> Transform3D:
	var size := rig.size()
	var hangs: Transform3D = from_back.call()
	var ts := [LEAVES]
	var ps := [hangs * (g.grip * size)]
	var qs := [hangs.basis.get_rotation_quaternion()]
	var fb := f.basis.orthonormalized()
	var knee := clampf((1.15 * size - f.origin.y) / (0.3 * size), 0.0, 1.0)
	for e in ROUND_HIM:
		if float(e[0]) > ends - 0.08:
			break
		ts.append(float(e[0]))
		var low := knee * (1.0 - TrooperRig.ease(float(e[0]), 0.42, 0.66))
		ps.append(f * (((e[1] as Vector3) + KNEEL * low) * size))
		qs.append((fb * Basis.from_euler(KNEEL_TIPS * low) * Basis.looking_at((e[2] as Vector3).normalized(), e[3])).get_rotation_quaternion())
	ts.append(ends)
	ps.append(g.now * (g.grip * size))
	qs.append(g.now.basis.orthonormalized().get_rotation_quaternion())
	if draw <= LEAVES:
		return hangs
	var at := _way_at(ts, ps, draw)
	var lies := Basis(_way_turn(ts, qs, draw))
	# (On the move his legs swing where its lower end goes past: that gives.)
	var past := Transform3D(lies, at - lies * (g.grip * size))
	g.shy = _off_his_legs(past, [-0.10, -0.50, 0.055, 0.02], Vector3.ZERO if _fresh or draw < LEAVES + 0.02 else g.shy * exp(-_dt * 14.0))
	var gives := TrooperRig.ease(draw, LEAVES, GRABS) * (1.0 - TrooperRig.ease(draw, 0.78, 0.92))
	var tip := (-lies.z).cross(g.shy / (0.45 * size)) * gives
	at += g.shy * 0.5 * gives
	if tip.length() > 0.0001:
		lies = Basis(tip.normalized(), tip.length()) * lies
	# (Down on a knee: its muzzle stays off the ground.)
	var muzzle: Vector3 = at + lies * (((Guns.LIST[what].muzzle as Vector3) - g.grip) * size)
	at.y += maxf(0.0, 0.07 - muzzle.y)
	return Transform3D(lies, at - lies * (g.grip * size))


## Through a row of places (`ps`, at the moments `ts`) without a stop: a curve,
## standing still at both ends of it. The same for a row of turns.
static func _way_at(ts: Array, ps: Array, t: float) -> Vector3:
	var i := _leg(ts, t)
	var h: float = float(ts[i + 1]) - float(ts[i])
	var x := clampf((t - float(ts[i])) / h, 0.0, 1.0)
	var x2 := x * x
	var x3 := x2 * x
	return ps[i] * (2.0 * x3 - 3.0 * x2 + 1.0) + _speed_at(ts, ps, i) * h * (x3 - 2.0 * x2 + x) + ps[i + 1] * (3.0 * x2 - 2.0 * x3) + _speed_at(ts, ps, i + 1) * h * (x3 - x2)


static func _way_turn(ts: Array, qs: Array, t: float) -> Quaternion:
	var i := _leg(ts, t)
	var h: float = float(ts[i + 1]) - float(ts[i])
	var x := clampf((t - float(ts[i])) / h, 0.0, 1.0)
	var x2 := x * x
	var x3 := x2 * x
	var a: Quaternion = qs[i]
	var r := _spin_at(ts, qs, i) * h * (x3 - 2.0 * x2 + x) + _turned(a, qs[i + 1]) * (3.0 * x2 - 2.0 * x3) + _spin_at(ts, qs, i + 1) * h * (x3 - x2)
	return a if r.length() < 0.00001 else (Quaternion(r.normalized(), r.length()) * a).normalized()


static func _leg(ts: Array, t: float) -> int:
	var i := 0
	while i < ts.size() - 2 and t > float(ts[i + 1]):
		i += 1
	return i


static func _speed_at(ts: Array, ps: Array, i: int) -> Vector3:
	if i == 0 or i == ts.size() - 1:
		return Vector3.ZERO
	return ((ps[i + 1] as Vector3) - ps[i - 1]) / (float(ts[i + 1]) - float(ts[i - 1]))


static func _spin_at(ts: Array, qs: Array, i: int) -> Vector3:
	if i == 0 or i == ts.size() - 1:
		return Vector3.ZERO
	return (_turned(qs[i - 1], qs[i]) + _turned(qs[i], qs[i + 1])) / (float(ts[i + 1]) - float(ts[i - 1]))


## A line of [[draw, a vector], ...].
static func _on_way(line: Array, t: float) -> Vector3:
	return _way_at(line.map(func(e): return e[0]), line.map(func(e): return e[1]), clampf(t, float(line[0][0]), float(line[-1][0])))


# ... and his hands with it. Each goes along a way of its own: a place in the
# air, a turn of the hand and a way for the elbow, all three of them known at
# every moment. (Blending the joints of two arms, as elsewhere here, wrung the
# forearm: Casper, "his arm discombobulates when his front hand reaches for
# the rocket launcher".)
const LETS_GO := 0.15           # his right hand lets go of his own gun, at his side ...
const STRAP := [0.01, 0.24, 0.39]      # his left one goes to the strap across his chest, is there, and leaves it ...
const MEETS := 0.77              # ... and is under the tube
const UNDER := Vector3(0.02, -0.07, -0.035)      # (this far off it, as the tube comes over)
## The way his right elbow goes with it: out to his side as he takes hold of it
## behind him, then under his shoulder and back as it comes past. That arm turns
## once round its own length with the launcher: evenly, all the way, or it looks
## as if it came apart.
const ELBOW := [
	[GRABS, Vector3(-0.97, 0.15, 0.20)],
	[0.330, Vector3(-1.12, -0.30, 0.47)],
	[0.380, Vector3(-0.61, -0.52, 0.78)],
	[0.430, Vector3(-0.23, -1.00, 0.59)],
	[0.480, Vector3(-0.12, -1.11, 0.04)],
	[0.530, Vector3(-0.25, -0.94, -0.30)],
	[0.600, Vector3(-0.53, -0.65, -0.52)],
	[0.690, Vector3(-1.08, -0.75, -0.87)],
	[0.798, Vector3(-0.81, -0.45, -0.37)],
	[0.927, Vector3(-0.79, -0.58, -0.21)],
	[1.000, Vector3(-0.80, -0.60, 0.05)]]
## ... and off a wall, where he goes straight on to the gun that still hangs there:
## out to his side as it goes home on its clamp, and the hand comes past his hip and
## up before him from there, [draw, the fist, fingers, palm, elbow] against his chest.
const OUT_THERE := Vector3(-0.48, -0.86, -0.15)
const ON_IT := 0.044             # ... and there he has that one
const PAST_HIM := [
	[0.070, Vector3(-0.183, 0.070, 0.343), Vector3(-0.12, 0.93, 0.36), Vector3(0.23, -0.32, 0.92), Vector3(-0.29, -0.32, 0.90)],
	[0.174, Vector3(-0.153, -0.299, 0.184), Vector3(0.31, -0.55, 0.78), Vector3(-0.25, -0.83, -0.49), Vector3(-0.34, -0.88, 0.34)]]
## ... and how that hand gives a little on the grip: [draw, fingers, palm], as in
## Guns.LIST "hands".
const WRIST := [
	[GRABS, Vector3(-0.38, 0.28, -0.88), Vector3(-0.92, -0.09, 0.37)],
	[0.363, Vector3(-0.41, 0.08, -0.91), Vector3(-0.91, -0.05, 0.41)],
	[0.471, Vector3(-0.52, -0.29, -0.8), Vector3(-0.84, 0.04, 0.53)],
	[0.526, Vector3(-0.15, 0.37, -0.92), Vector3(-0.99, -0.04, 0.14)],
	[0.625, Vector3(-0.46, 0.44, -0.77), Vector3(-0.88, -0.15, 0.44)],
	[0.798, Vector3(-0.34, 0.09, -0.94), Vector3(-0.94, -0.08, 0.34)],
	[0.927, Vector3(-0.42, 0.29, -0.86), Vector3(-0.91, -0.17, 0.39)],
	[1.000, Vector3(-0.25, 0.17, -0.95), Vector3(-0.96, -0.13, 0.23)]]
## His left hand from the strap to the tube, turning up on its way: [draw, the
## fist, fingers, palm, elbow], against his chest.
const COMES_UP := [
	[0.54, Vector3(0.05, -0.21, 0.31), Vector3(-0.62, 0.30, 0.72), Vector3(-0.35, 0.55, -0.55), Vector3(0.6, -0.8, 0.0)],
	[0.66, Vector3(-0.05, -0.26, 0.37), Vector3(-0.72, 0.05, 0.70), Vector3(-0.1, 1.0, 0.05), Vector3(0.45, -0.9, 0.05)]]


## A hand as his clip has it: [the middle of the fist, its turn (fingers, palm,
## the third), the way the elbow goes], his own space.
func _hand_is(sk: Skeleton3D, to_rig: Transform3D, s: String) -> Array:
	var x := sk.get_bone_global_pose(_arm[s][2])
	var elbow := sk.get_bone_global_pose(_arm[s][1]).origin
	var way := to_rig.basis * (elbow - sk.get_bone_global_pose(_arm[s][0]).origin)
	return [to_rig * (x * (_fist_at[s] as Vector3)), ((to_rig.basis * x.basis).orthonormalized() * (_hand_m[s] as Basis)).get_rotation_quaternion(), way.normalized()]


## ... on a gun ...
func _hand_on(gun: Transform3D, on: Dictionary, s: String, elbow: Vector3) -> Array:
	return [gun * ((on.at as Vector3) * rig.size()), (gun.basis.orthonormalized() * _lies(on, s)).get_rotation_quaternion(), elbow]


## ... in the air before him ...
func _hand_free(f: Transform3D, key: Array, s := "l") -> Array:
	return [f * ((key[1] as Vector3) * rig.size()), (f.basis.orthonormalized() * _lies({"fingers": key[2], "palm": key[3], "side": s}, s)).get_rotation_quaternion(), f.basis * (key[4] as Vector3)]


## ... and that far between them: `by` is [[draw, one of those], ...].
func _hand_way(by: Array, t: float) -> Array:
	var ts := by.map(func(e): return e[0])
	return [_way_at(ts, by.map(func(e): return e[1][0]), t), _way_turn(ts, by.map(func(e): return e[1][1]), t), _way_at(ts, by.map(func(e): return (e[1][2] as Vector3).normalized()), t)]


func _hand_put(sk: Skeleton3D, to_rig: Transform3D, s: String, h: Array, w := 1.0) -> void:
	var hb := Basis(h[1] as Quaternion) * (_hand_m[s] as Basis).inverse()
	var wrist: Vector3 = (h[0] as Vector3) - hb * ((_fist_at[s] as Vector3) * to_rig.basis.get_scale().x)
	var rb := to_rig.basis.orthonormalized().inverse()
	arm_to(sk, _arm[s], to_rig.affine_inverse() * wrist, (rb * hb).get_rotation_quaternion(), (rb * (h[2] as Vector3)).normalized(), _rest_q[s], w)


var _lay := []                   # how his right hand lies on the grip in the hold he is in, and his elbow's way (it goes over from one to the next)

func _round_arms(sk: Skeleton3D, to_rig: Transform3D, f: Transform3D, w: float) -> void:
	var made: Dictionary = Guns.LIST[what]
	var g: Held = guns[0]
	var h := _hold("r")
	var fb := f.basis.orthonormalized()
	g.node.transform = g.now
	g.node.visible = draw > LEAVES - 0.02 and not rig.tube_away
	if rig.tube_away:
		return
	var alone := rig.tube_alone
	# His right hand: with his own gun to his side, back to the grip, and round with that.
	var grip: Dictionary = made.hands.grip
	var steep: Dictionary = made.hands[h.get("main", "grip")]
	var goes := (h.get("elbow", made.elbow) as Vector3).normalized()
	var soon := 1.0 if _fresh or draw < 0.6 else 1.0 - exp(-9.0 * _dt)
	_lay = [steep.fingers, steep.palm, goes] if _lay.is_empty() else [(_lay[0] as Vector3).lerp(steep.fingers, soon), (_lay[1] as Vector3).lerp(steep.palm, soon), (_lay[2] as Vector3).lerp(goes, soon)]
	var up := TrooperRig.ease(draw, ends - 0.14, ends)
	var gives := WRIST.map(func(e): return [e[0], e[2]])
	grip = {"at": grip.at, "fingers": _on_way(WRIST, draw).lerp(_lay[0] if ends > 0.99 else grip.fingers, up), "palm": _on_way(gives, draw).lerp(_lay[1] if ends > 0.99 else grip.palm, up)}
	var bends := _on_way(ELBOW, draw).normalized()
	if alone:
		bends = bends.slerp(OUT_THERE.normalized(), 1.0 - TrooperRig.ease(draw, GRABS, 0.38))
	var r := _hand_on(g.now, grip, "r", fb * bends.slerp((_lay[2] as Vector3).normalized(), TrooperRig.ease(draw, 0.85, 1.0)))
	var on := 1.0
	if draw < GRABS:
		var had := _hand_is(sk, to_rig, "r")
		on = TrooperRig.ease(draw, 0.0, 0.02 if alone else 0.06)
		if alone:                 # (off a wall it goes straight on to the next gun there, past his side)
			r = _hand_way([[ON_IT, had], [PAST_HIM[0][0], _hand_free(f, PAST_HIM[0], "r")], [PAST_HIM[1][0], _hand_free(f, PAST_HIM[1], "r")], [GRABS, r]], maxf(draw, ON_IT))
		else:
			had = rig.hand_with_own(self, fb, had)
			# (swung past his side at arm's length: bent, his elbow would go up)
			var mid := [((had[0] as Vector3) + (r[0] as Vector3)) * 0.5 + fb * Vector3(-0.055, -0.09, 0.03) * rig.size(), (had[1] as Quaternion).slerp(r[1], 0.5), ((had[2] as Vector3) + (r[2] as Vector3)).normalized()]
			r = _hand_way([[LETS_GO, had], [lerpf(LETS_GO, GRABS, 0.5), mid], [GRABS, r]], maxf(draw, LETS_GO))
	_hand_put(sk, to_rig, "r", r, on)
	var open := (1.0 if alone else TrooperRig.ease(draw, LETS_GO, LETS_GO + 0.04)) * (1.0 - TrooperRig.ease(draw, GRABS - 0.03, GRABS + 0.015))
	_shut("r", lerpf(1.0, 0.25, open), lerpf(lerpf(0.8, 0.35, w), 0.8, open), TrooperRig.ease(draw, 0.02, 0.10) if alone else TrooperRig.ease(draw, LETS_GO - 0.03, LETS_GO + 0.02))
	# His left one: to the strap his own gun hangs by, and from there up under the tube.
	var under: Dictionary = made.hands["across" if alone else "other"]
	var tube := _hand_on(g.now, under, "l", fb * (h.get("elbow_o", made.elbow_o) as Vector3))
	tube[0] += g.now.basis.z.normalized() * _in_reach(sk, to_rig, tube, g.now.basis.z.normalized())
	var l := tube
	var hers := 1.0
	var curl := float(under.curl)
	if draw < MEETS:
		var by := []
		if alone:
			hers = TrooperRig.ease(draw, 0.36, 0.44)
			by = [[0.40, _hand_is(sk, to_rig, "l")]]
			curl = lerpf(0.2, curl, TrooperRig.ease(draw, 0.64, MEETS))
		elif draw < STRAP[1]:
			hers = TrooperRig.ease(draw, 0.0, 0.06)
			by = [[STRAP[0], _hand_is(sk, to_rig, "l")], [STRAP[1], rig.hand_on_strap(self)]]
			curl = lerpf(0.75, 0.25, TrooperRig.ease(draw, 0.02, 0.08)) + 0.7 * TrooperRig.ease(draw, 0.18, 0.25)
		else:
			by = [[STRAP[2], rig.hand_on_strap(self)]]
			curl = lerpf(0.95, 0.2, TrooperRig.ease(draw, 0.40, 0.48)) - 0.2 * TrooperRig.ease(draw, 0.60, 0.70) + curl * TrooperRig.ease(draw, MEETS - 0.04, MEETS + 0.02)
		if alone or draw >= STRAP[1]:
			for e in COMES_UP:
				by.append([e[0], _hand_free(f, e)])
			by.append([MEETS, tube])
		l = _hand_way(by, maxf(draw, float(by[0][0])))
	# (open and from below, for the tube comes to it from the side its fingers are on)
	var low := TrooperRig.ease(draw, MEETS - 0.13, MEETS - 0.05) * (1.0 - TrooperRig.ease(draw, MEETS - 0.04, MEETS + 0.03))
	l[0] += g.now.basis.orthonormalized() * (UNDER * rig.size()) * low
	_hand_put(sk, to_rig, "l", l, hers)
	_shut("l", curl, 0.0, hers)
	_cradles(sk, TrooperRig.ease(draw, MEETS - 0.04, MEETS + 0.03) * hers)
	_other = 1.0
	for s in ["l", "r"]:
		_pad_stays(sk, s, TrooperRig.ease(draw, 0.0, 0.14), PAD_LIES * (1.0 - TrooperRig.ease(draw, 0.58, 0.85)) if s == "r" else 0.0)


## The launcher's tube lies in his left hand, too thick for a fist: how far each
## of its joints is shut round that, from his thumb to his little finger.
const CRADLE := [[0.10, 0.88, 0.76], [0.03, 0.23, 0.22], [0.05, 0.25, 0.24], [-0.05, 0.16, 0.14], [-0.14, 0.07, 0.05]]

func _cradles(sk: Skeleton3D, w: float) -> void:
	if w <= 0.001 or not rig._fist_shut.has("l"):
		return
	for f in CRADLE.size():
		for j in 3:
			var i := sk.find_bone("%sL_Finger%d%s" % [VB, f, ["", "1", "2"][j]])
			if rig._fist_shut.l.has(i):
				var round_it := (rig._fist_open.l[i] as Quaternion).slerp(rig._fist_shut.l[i], CRADLE[f][j])
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(round_it, w))


## How far back along the tube his left hand takes hold of it, for that arm to
## stay bent: held out dead straight it holds nothing up.
const ARM_BENT := 0.935          # (as much of its length as it goes out to)
const SLIDES := 0.085            # ... and that is as near as it comes to his other hand
var _slid := 0.0

func _in_reach(sk: Skeleton3D, to_rig: Transform3D, h: Array, back_way: Vector3) -> float:
	var at := _arm.l.map(func(i): return to_rig * sk.get_bone_global_pose(i).origin) as Array
	var long := ((at[1] as Vector3) - (at[0] as Vector3)).length() + ((at[2] as Vector3) - (at[1] as Vector3)).length()
	var hb := Basis(h[1] as Quaternion) * (_hand_m.l as Basis).inverse()
	var off: Vector3 = (h[0] as Vector3) - hb * ((_fist_at.l as Vector3) * to_rig.basis.get_scale().x) - (at[0] as Vector3)
	var along := off.dot(back_way)
	var far := off.length_squared() - pow(ARM_BENT * long, 2.0)
	var need := 0.0
	if far > 0.0:
		need = -along - sqrt(maxf(0.0, along * along - far))
	need = clampf(need, 0.0, SLIDES * rig.size())
	_slid = need if _fresh else lerpf(_slid, need, 1.0 - exp(-(18.0 if draw < 1.0 else 5.0) * _dt))
	return _slid


## The pad on his shoulder is strapped to him. Reaching behind him for the
## launcher and swinging it out and round, that arm goes all the way round its
## own length, which nobody sees in a sleeve; but the pad sits still on it but for
## a little give. (The rig has a bone for it. The one for the plate below it goes
## round with the arm: held back, the undersuit comes out through it.)
## much: 1 = like that, 0 = it goes round with the arm, as in his clips.
const PADS := {"Shoulder": 0.55}      # how far it gives at most (radians)
const PAD_LIES := -0.4           # ... about how the right one lies as he stands (while that arm is behind him or beside him)

func _pad_stays(sk: Skeleton3D, s: String, much: float, lies := 0.0) -> void:
	if much <= 0.0:
		return
	var chest: int = rig._bone.chest
	var arm: int = _arm[s][0]
	var was := (sk.get_bone_global_rest(chest).basis.inverse() * sk.get_bone_global_rest(arm).basis).orthonormalized()
	var now := (sk.get_bone_global_pose(chest).basis.inverse() * sk.get_bone_global_pose(arm).basis).orthonormalized()
	var swung := Quaternion(was.x, now.x) * was.get_rotation_quaternion()      # as it would be, only pointed there
	var rolled := (swung.inverse() * now.get_rotation_quaternion()).normalized()
	var roll := wrapf(2.0 * atan2(rolled.x, rolled.w), -PI, PI)
	for pad in PADS:
		var i := sk.find_bone(VB + s.to_upper() + "_" + String(pad))
		if i != -1:
			sk.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, (lies + float(PADS[pad]) * sin(roll - lies) - roll) * much) * sk.get_bone_rest(i).basis.get_rotation_quaternion())


# He looks at what he does (Casper: "would be good if the clone looked back at
# what he's doing when switching with the RPS-6"): over his right shoulder as
# his hand goes back for it, round with it as it comes, and up to the front as
# it settles. [draw, how far to his left (degrees), how far down], from his chest.
const LOOKS := [[0.0, Vector3(-52.0, 8.0, 0.0)], [0.15, Vector3(-60.0, 12.0, 0.0)], [0.273, Vector3(-65.0, 14.0, 0.0)], [0.373, Vector3(-66.0, 15.0, 0.0)],
	[0.466, Vector3(-61.0, 17.0, 0.0)], [0.573, Vector3(-51.0, 19.0, 0.0)], [0.669, Vector3(-36.0, 18.0, 0.0)], [0.782, Vector3(-17.0, 12.0, 0.0)], [0.9, Vector3(-3.0, 3.0, 0.0)], [1.0, Vector3.ZERO]]
const CHIN_UP := 9.0             # ... and how far his head leans away from that shoulder for it (degrees): his chin is over the pad, not in it
var _look := Vector3.ZERO        # where to now (degrees to his left, down; and how much of it is his), a spring
var _look_v := Vector3.ZERO


## Still on his way back to the front, with the launcher in its clamp again?
func looking() -> bool:
	return absf(_look.z) > 0.002 or absf(_look_v.z) > 0.01


func _watch_it(sk: Skeleton3D, to_rig: Transform3D, dt: float) -> void:
	var goal := _on_way(LOOKS, draw)
	# (Off a wall there's no gun of his own to see to: he's done with it as it's in its clamp.)
	goal.z = 0.0 if rig.tube_away or draw <= 0.0 else (TrooperRig.ease(draw, 0.14, 0.56) if rig.tube_alone else smoothstep(0.0, 0.29, draw)) * (1.0 - TrooperRig.ease(draw, 0.80, 0.97))
	if _fresh:
		_look = goal
		_look_v = Vector3.ZERO
	var n := maxi(1, ceili(dt / 0.009))
	for i in n:
		_look_v += ((goal - _look) * 150.0 - _look_v * 24.0) * dt / n
		_look += _look_v * dt / n
	var head := sk.find_bone(VB + "Head1")
	var neck := sk.find_bone(VB + "Neck1")
	var much := clampf(_look.z, 0.0, 1.0)
	if much < 0.002 or head == -1 or neck == -1:
		return
	var there := to_rig.basis.orthonormalized()
	var now := there * sk.get_bone_global_pose(head).basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse() * there.inverse()
	var ahead := rig.chest().basis.z
	var want := Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.BACK, deg_to_rad(CHIN_UP * _look.x / 66.0)) * Basis(Vector3.UP, deg_to_rad(_look.x)) * Basis(Vector3.RIGHT, deg_to_rad(_look.y))
	var q := ((there.inverse() * want * now.inverse() * there).get_rotation_quaternion()).normalized()
	BodyLayer._turn(sk, neck, Quaternion.IDENTITY.slerp(q, 0.42 * much))
	now = there * sk.get_bone_global_pose(head).basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse() * there.inverse()
	q = ((there.inverse() * want * now.inverse() * there).get_rotation_quaternion()).normalized()
	BodyLayer._turn(sk, head, Quaternion.IDENTITY.slerp(q, much))


## The last of that look, once the launcher isn't in his hands any more.
func look_up(sk: Skeleton3D, dt: float) -> void:
	_watch_it(sk, rig.global_transform.affine_inverse() * sk.global_transform, dt)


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
		var home := _holster(sk, to_rig, s, g) if made.get("small", false) else at
		if g.stow >= 1.0:
			at = home
		elif g.stow > 0.0:
			at = _into(g, at, home)
		elif mine < 0.999 and not made.get("strapped", false) and not from_back.is_valid() and not _is_led(g):
			# In his fist, wherever the clip has that, or on its sling.
			if not rig._goes_back():     # (else TrooperRig._on_sling sees to it)
				var hang := rig.slung_at(to_rig) if rig.slung > 0.0 else _in_fist(sk, to_rig, s if guns.size() > 1 else rig.gun_side(), g)
				at = hang.interpolate_with(g.now, mine)
		# (Only the pistol goes round. What he holds it by, `grip`, is his hand's.)
		var loose := _let_loose(g, _dt)
		var grip := _flicked(g, at) if loose > 0.0 else at
		var hip := 0.0                   # how far his hand is on its way to his holster, or there
		var hip_way := AT_HIP
		if made.get("small", false):
			# (off a wall his elbow is on its way there before the scene lets go of it)
			var from_home := (at * (g.grip * rig.size())).distance_to(home * (g.grip * rig.size())) / rig.size()
			hip = 1.0 - smoothstep(0.10, 0.34, from_home) if _is_led(g) else TrooperRig.ease(g.stow, 0.12 * g.round_him, 0.40 + 0.16 * g.round_him)
			if hip > g.hip or _fresh:
				g.hip = hip
			elif g.stow <= 0.0 or g.stow >= 1.0 or not _put_by(g):      # (on its way there it never goes back first)
				g.hip = move_toward(g.hip, hip, _dt * 4.0)
			hip = g.hip
			if g.stow >= 1.0:            # (letting go: see OFF_IT_BY)
				var on_it := float(own[s])
				var off := 1.0 - smoothstep(OFF_IT_BY, 1.0, on_it)
				mine = smoothstep(0.0, OFF_IT_BY, on_it)
				grip.origin += _off_grip(home, s, off)
				hip_way = hip_way.slerp(OFF_IT.normalized(), off)
			_shrug(sk, to_rig, s, facing, (SHRUG * hip + g.hop * (1.0 - hip) * (1.0 - 0.8 * w)) * rig.size() * mine)
		var h := _hold(s, g.hold)
		# (one hold can have his hand somewhere else on it: it goes over to
		# there from where it was)
		var on := String(h.get("main", made.get("main", "grip")))
		if g.on != on:
			g.on_was = g.on_now
			g.on_w = 1.0 if g.on == "" or _fresh else 0.0
			g.wing_left = g.wing
			g.on = on
		g.on_w = minf(1.0, g.on_w + _dt / maxf(float(h.get("swap", made.get("swap", 0.36))), _slowly * 0.8))
		g.bend_by = _swung_to(g.bend_by, h.get("elbow", made.elbow), 11.0)
		g.bend = _swung_to(g.bend, g.bend_by, 11.0) if made.has("lets") else _swung_to(g.bend, h.get("elbow", made.elbow), 13.0 if g.hold == "hip" else 6.0)
		var bends := g.bend
		var there_on: Dictionary = made.hands[on]
		var far := false
		g.wing_left *= exp(-9.0 * _dt)
		g.wing = g.wing_left
		if g.on_w < 1.0:
			var over := TrooperRig.ease(g.on_w)
			var was_on := g.on_was
			far = (there_on.at as Vector3).distance_to(was_on.at) > 0.1
			var wing: Vector3 = there_on.get("wing", was_on.get("wing", Vector3.ZERO))
			if wing != Vector3.ZERO and not far:     # (his elbow out of the way of the stock as that comes past)
				g.wing = maxf(g.wing, 0.5 - 0.5 * cos(TAU * g.on_w) if there_on.has("wing") else sin(PI * pow(minf(1.0, g.on_w / 0.8), 0.6)))
				g.wing_way = wing.normalized()
			var round_it := maxf(float(there_on.get("round", 0.0)), float(was_on.get("round", 0.0))) if far else 0.0
			there_on = _between(was_on, there_on, over, far)
			there_on.at += Vector3(0.0, round_it * sin(PI * over), 0.0)     # (over the top of it, not through it)
		if g.pump.length_squared() > 0.000001:
			bends = (bends.normalized() + g.pump * (1.0 - w)).normalized()
		if g.wing > 0.001:
			bends = bends.slerp(g.wing_way, g.wing)
		g.on_now = there_on
		if clear > 0.0 and w > 0.0 and made.has("over_elbow"):      # (heaved up, his elbow stays down)
			bends = bends.normalized().slerp((made.over_elbow as Vector3).normalized(), TrooperRig.ease(w))
		if from_back.is_valid():     # (a scene has it: his elbow is the clip's)
			bends = facing.inverse() * (_hand_is(sk, to_rig, s)[2] as Vector3)
		if hip > 0.0:
			bends = _elbow_over(sk, to_rig, s, facing, grip * (g.grip * rig.size()), bends, hip_way, hip)
		var were: Array = _arm[s].map(func(i): return sk.get_bone_pose_rotation(i)) if made.get("small", false) else []
		_hand_to(sk, to_rig, s, grip, there_on, facing, bends, mine)
		var spared := _spares_wrist(sk, to_rig, s, g, grip, lerpf(MOST_BENT, BENT_AT_HIP, hip)) if not were.is_empty() else grip
		if spared != grip:
			for i in 3:
				sk.set_bone_pose_rotation(_arm[s][i], were[i])
			_hand_to(sk, to_rig, s, spared, there_on, facing, bends, mine)
		if _in_leather.has(s) and mine < 0.999:
			_past_leather(sk, to_rig, s, home)
		done[s] = true
		var close: Dictionary = made.hands[on]
		var closed := mine if from_back.is_valid() else maxf(mine, 1.0 - TrooperRig.ease(g.stow))
		if made.get("small", false) and (_is_led(g) or g.stow >= 1.0):      # (open on the way to it)
			closed = smoothstep(0.7, 1.0, float(own[s]))
		_shut(s, float(close.get("curl", 1.0)), lerpf(float(close.get("rest", 0.8)), float(close.get("fire", 0.35)), w), closed)
		if made.hands.has("other") and guns.size() == 1:
			var both := float(h.get("both", 1.0)) * TrooperRig.ease(float(own[o])) * mine
			if far and g.on_w < float(h.get("till", 0.5)):     # (the other one has it till this one is nearly there)
				both = maxf(both, _other)
			if _other < 0.01 and _in < _slowly * 0.35:     # (it comes up to where that one can have it first)
				both = 0.0
			_other = both if _fresh or _is_led(g) else move_toward(_other, both, _dt * float(made.get("lets", 5.0)))
			if _other > 0.001:
				var on_o: String = h.get("other", "other")
				if g.on_o != on_o:           # (from one place on it to another, as the other hand does)
					g.on_o_w = 0.0 if g.on_o != "" and not _fresh else 1.0
					g.on_o_was = g.on_o_now
					g.loose_left = g.loose
					g.on_o = on_o
				g.on_o_w = minf(1.0, g.on_o_w + _dt * 2.0)
				var there: Dictionary = made.hands[on_o]
				g.loose_left *= exp(-9.0 * _dt)
				g.loose = g.loose_left
				if g.on_o_w < 1.0:
					g.loose = maxf(g.loose, 0.3 * sin(PI * TrooperRig.ease(g.on_o_w)))
					there = _between(g.on_o_was, there, TrooperRig.ease(g.on_o_w), true)
				g.on_o_now = there
				_pats = lerpf(_pats, _track(h.pats, _in) if h.has("pats") else 0.0, 1.0 - exp(-30.0 * _dt))
				if _pats > 0.0005:
					there = there.duplicate()
					there.at -= (there.palm as Vector3).normalized() * _pats
				g.bend_o_by = _swung_to(g.bend_o_by, h.get("elbow_o", made.elbow_o), 11.0)
				g.bend_o = _swung_to(g.bend_o, g.bend_o_by, 11.0) if made.has("lets") else _swung_to(g.bend_o, h.get("elbow_o", made.elbow_o))
				_hand_to(sk, to_rig, o, at, there, facing, g.bend_o, TrooperRig.ease(_other))
				if g.loose > 0.001:          # (off it, his wrist is loose)
					var hand: int = _arm[o][2]
					sk.set_bone_pose_rotation(hand, sk.get_bone_pose_rotation(hand).slerp(_rest_q[o], g.loose))
				_shut(o, float(there.get("curl", 0.8)), float(there.get("rest", 0.0)), TrooperRig.ease(_other))
				if from_back.is_valid():
					_cradles(sk, TrooperRig.ease(_other))
		if loose > 0.0:
			at = _round_finger(sk, to_rig, s, g, grip, loose)
		g.node.transform = at
		g.node.visible = not rig.gun_away if not from_back.is_valid() else draw > LEAVES - 0.02 and not rig.tube_away
		if _in_leather.has(s):       # home, it is the holster's own (it goes with that whatever becomes of him)
			(_in_leather[s] as Node3D).visible = g.node.visible and g.stow >= 1.0
			g.node.visible = g.node.visible and g.stow < 1.0
		if made.get("rifle", false):
			rig.sling_seen(to_rig)


## An elbow on its way from where it went to where the new hold wants it: about
## as long as the gun itself takes (at once, it would jump in one frame).
func _swung_to(was: Vector3, to: Vector3, quick := 6.0) -> Vector3:
	to = to.normalized()
	return to if _fresh or was == Vector3.ZERO else was.slerp(to, 1.0 - exp(-quick * _dt)).normalized()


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


## --- An ARC's pistols, and anybody's holster (v0.158) --------------------------

## Seconds it takes from his hold into the holster, and out of it again.
const INTO := 0.60
const OUT_OF := 0.56
## Where his elbow goes with his hand at the holster: as far out as back. (Straight
## back, his upper arm was past where a shoulder goes and his elbow at his ears.)
const AT_HIP := Vector3(-0.90, 0.15, -0.40)
const OFF_IT := Vector3(-0.78, -0.35, -0.52)     # ... and with his hand just off it: that lets it drop
const BEHIND := Vector3(-0.45, 0.0, -0.89)       # ... and on the way between there and a hold that has it down at his side
const SHRUG := 0.025             # ... and how much his shoulder helps (metres)
## A DC-17 home in his holsters, in the space of the skeleton at rest
## (tools/bake_holsters.gd prints these).
const HOME := {
	"l": Transform3D(Vector3(-0.0075903106, 0.000193343, -0.0021411139), Vector3(-0.00063513237, -0.007707883, 0.001555539), Vector3(-0.0020538638, 0.0016690458, 0.0074317222), Vector3(0.00155231, 0.00032562818, 0.00786925)),
	"r": Transform3D(Vector3(-0.0075903106, -0.000193343, 0.0021411139), Vector3(0.00063513237, -0.007707883, 0.001555539), Vector3(0.0020538638, 0.0016690458, 0.0074317222), Vector3(-0.00155231, 0.00032562818, 0.00786925)),
}
## The way in: how far along, how far its muzzle is still from its place (metres:
## out to his side, ahead, up), how far its butt leans away from his side (his
## belt is above it) and how far it is tipped, muzzle ahead (degrees). Over the
## low back edge of the holster, its butt behind his hip, and upright only as it
## slides down: so his hand is never higher than it ends up. (Straight up over
## the mouth his elbow was behind his ears.)
const WAY_IN := [[0.32, Vector3(0.050, 0.066, 0.170), 10.0, 72.0], [0.46, Vector3(0.0, 0.050, 0.134), 8.0, 63.0], [0.60, Vector3(0.0, 0.050, 0.100), 5.0, 51.0], [0.74, Vector3(0.0, 0.046, 0.064), 2.0, 36.0], [0.87, Vector3(0.0, 0.030, 0.026), 0.0, 18.0]]
const LEATHER := Vector3(0.0, 0.0315, -0.0985)   # the middle of the holster from there
const ROUND := Vector3(0.12, 0.20, -0.10)        # out from there, ahead, up
const ROUND_TIPS := 60.0
## The middle of a DC-17's trigger guard, which his finger is through.
const GUARD := Vector3(0.0, -0.018, -0.003)
const ON_FINGER := 0.44          # how far that finger is bent then: its end lies across the guard
const PAST_WRIST := 11.0         # degrees
const TWIRLS := Vector3(0.30, -0.24, 0.22)      # where he has them for it, his left one (from his chest, as in Guns.HOLDS)
const TWIRLS_UP := Vector3(0.25, -0.12, 0.33)   # (and with them up before him)
const MOST_BENT := 50.0          # degrees
const BENT_AT_HIP := 44.0        # ... and with it at his holster: there he only has it by its butt
const OPENS := 0.15              # how much of the way round his other fingers take to open, and to shut again

var _in_leather := {}            # "l"/"r" -> the pistol modelled in that holster
var leather: Holsters            # ... and what those hang by


## In its holster: that hangs from his belt. Without one, at the outside of
## his thigh, and it goes with the leg.
func _holster(sk: Skeleton3D, to_rig: Transform3D, s: String, g: Held) -> Transform3D:
	if _in_leather.has(s):
		var hips: int = rig._bone.pelvis
		var x := to_rig * sk.get_bone_global_pose(hips) * sk.get_bone_global_rest(hips).affine_inverse() * (leather.lies(s) if leather != null else HOME[s] as Transform3D)
		return Transform3D(x.basis.orthonormalized(), x.origin)
	var i: int = rig._bone[s + "_thigh"]
	var leg := (to_rig.basis * sk.get_bone_global_pose(i).basis).orthonormalized() * (to_rig.basis * sk.get_bone_global_rest(i).basis).orthonormalized().inverse()
	var out := 1.0 if s == "l" else -1.0
	var size := rig.size()
	var b := leg * Basis.looking_at(Vector3(0.04 * out, -1.0, -0.06).normalized(), Vector3.BACK)
	return Transform3D(b, to_rig * sk.get_bone_global_pose(i).origin + leg * (Vector3(0.125 * out, -0.03, 0.0) * size) - b * (g.grip * size))


## His hand comes off a pistol that is home, and goes to it: back and out to
## his side with his fingers open for the first part of the way (OFF_IT_BY: what is
## left of it then), and only then with the rest of his arm. Straight down to
## his side it went through the holster.
const OFF_IT_BY := 0.62

func _off_grip(home: Transform3D, s: String, u: float) -> Vector3:
	return home.basis.orthonormalized() * (Vector3((0.085 if s == "r" else -0.085) * u, -0.015 * u, -0.05 * u * u) * rig.size())


## A free hand goes by outside of his holster, not through it, whatever his clip
## has it do there.
func _past_leather(sk: Skeleton3D, to_rig: Transform3D, s: String, home: Transform3D) -> void:
	var side := 1.0 if s == "l" else -1.0
	var out := -side
	var size := rig.size()
	var hand := to_rig * sk.get_bone_global_pose(_arm[s][2])
	var elbow := (to_rig * sk.get_bone_global_pose(_arm[s][1])).origin
	var short := 0.0
	for e in [[hand * (_fist_at[s] as Vector3), 0.045], [hand.origin + hand.basis.x.normalized() * 0.16 * size, 0.055], [hand.origin, 0.04], [hand.origin.lerp(elbow, 0.35), 0.05]]:
		short = maxf(short, _by_leather(home, e[0], float(e[1]), side))
	if short < 0.0005:
		return
	var back := to_rig.affine_inverse()
	var to := back * (hand.origin + home.basis.x.normalized() * out * minf(short, 0.14) * size)
	var up := sk.get_bone_global_pose(_arm[s][0]).origin
	var pole := sk.get_bone_global_pose(_arm[s][1]).origin - (up + sk.get_bone_global_pose(_arm[s][2]).origin) * 0.5
	arm_to(sk, _arm[s], to, sk.get_bone_global_pose(_arm[s][2]).basis.get_rotation_quaternion(), pole.normalized(), _rest_q[s])


## His shoulder comes up `by` (metres), as it does when a hand has to be high at
## his hip.
func _shrug(sk: Skeleton3D, to_rig: Transform3D, s: String, facing: Basis, by: float) -> void:
	var collar := sk.get_bone_parent(_arm[s][0])
	if absf(by) < 0.0005 or collar == -1:
		return
	var long := (to_rig * sk.get_bone_global_pose(_arm[s][0]).origin).distance_to(to_rig * sk.get_bone_global_pose(collar).origin)
	var turn := by / maxf(long, 0.05) * (1.0 if s == "l" else -1.0)
	BodyLayer._turn(sk, collar, Quaternion((to_rig.basis.orthonormalized().inverse() * facing.z).normalized(), turn))


## On its way there from where his hold has it (g.stow, 0 to 1), or back: past
## the front of his hip with its muzzle ahead, in over the low back edge
## (WAY_IN), and upright as it slides down.
func _into(g: Held, from: Transform3D, home: Transform3D) -> Transform3D:
	var size := rig.size()
	var out := 1.0 if g.side == "l" else -1.0
	var ts := [0.0]
	var ps := [from * (g.grip * size)]
	var qs := [from.basis.orthonormalized().get_rotation_quaternion()]
	var muzzle: Vector3 = Guns.LIST[what].muzzle
	for e in WAY_IN + [[1.0, Vector3.ZERO, 0.0, 0.0]]:
		var turn := Basis(Vector3.UP, -out * deg_to_rad(float(e[2]))) * Basis(Vector3.RIGHT, deg_to_rad(float(e[3])))
		var short: Vector3 = e[1]
		ts.append(float(e[0]))
		ps.append(home * ((muzzle + Vector3(-short.x * out, short.y, short.z) + turn * (g.grip - muzzle)) * size))
		qs.append((home.basis.orthonormalized() * turn).get_rotation_quaternion())
	# (an officer has his before his belly: out past the front of his hip first)
	var inside := smoothstep(-0.08, 0.05, out * home.basis.x.normalized().dot(ps[0] - ps[-1]) / size)
	g.round_him = inside
	ps[1] = (ps[1] as Vector3).lerp(home * ((g.grip + Vector3(-ROUND.x * out, ROUND.y, ROUND.z)) * size), inside)
	ts[1] = lerpf(ts[1], 0.26, inside)
	qs[1] = (qs[1] as Quaternion).slerp(home.basis.orthonormalized().get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(ROUND_TIPS)), inside)
	var i := 0
	while i < ts.size() - 2 and g.stow > float(ts[i + 1]):
		i += 1
	# (as in _off_back: through all of them without a stop)
	var h: float = float(ts[i + 1]) - float(ts[i])
	var x: float = (g.stow - float(ts[i])) / h
	var a := x * x * (3.0 - 2.0 * x)
	var b := x * (1.0 - x) * (1.0 - x) * h
	var c := x * x * (x - 1.0) * h
	var at: Vector3 = (ps[i] as Vector3).lerp(ps[i + 1], a) + _speed_at(ts, ps, i) * b + _speed_at(ts, ps, i + 1) * c
	var r := _turned(qs[i], qs[i + 1]) * a + _spin_at(ts, qs, i) * b + _spin_at(ts, qs, i + 1) * c
	var q: Quaternion = qs[i]
	if r.length() > 0.00001:
		q = (Quaternion(r.normalized(), r.length()) * q).normalized()
	at += home.basis.x.normalized() * -out * _by_leather(home, at, 0.063, out) * size
	var lies := Basis(q)
	return Transform3D(lies, at - lies * (g.grip * size))


## How much further out something so thick has to be at `p` to go by outside of
## his holster (metres for a man of 1.8 m). side: 1 his left one.
func _by_leather(home: Transform3D, p: Vector3, thick: float, side: float) -> float:
	var x := home.orthonormalized().affine_inverse() * p / rig.size() - LEATHER
	var by := (1.0 - smoothstep(0.055, 0.115 if x.y < 0.0 else 0.18, absf(x.y))) * (1.0 - smoothstep(0.105 if x.z > 0.0 else 0.09, 0.16, absf(x.z)))      # (from ahead it is on its way round it in good time)
	return maxf(0.0, (0.0325 + thick + x.x * side) * by)


## Low at his side a pistol is in the way of a knee that comes up (a jump, a
## hard stop, down on one knee): it gives way to it, up and out to its own side
## (never to whichever side is nearest: that flips over as a leg goes past).
func _off_legs(sk: Skeleton3D, to_rig: Transform3D, g: Held, dt: float, w: float) -> void:
	var much := 0.0
	if g.stow <= 0.0 and w < 0.99:
		var size := rig.size()
		var from := g.now * (g.grip * size)
		var to := g.now * ((Guns.LIST[what].muzzle as Vector3) * size)
		var legs := []
		for s in ["l", "r"]:
			var knee := (to_rig * sk.get_bone_global_pose(rig._bone[s + "_calf"])).origin
			legs.append([(to_rig * sk.get_bone_global_pose(rig._bone[s + "_thigh"])).origin, knee, 0.125 * size])
			legs.append([knee, (to_rig * sk.get_bone_global_pose(rig._bone[s + "_foot"])).origin, 0.105 * size])
		var out := _out_of_it(g)
		for i in 6:
			var short := 0.0
			for e in legs:
				var near := Geometry3D.get_closest_points_between_segments(from + out * much, to + out * much, e[0], e[1])
				short = maxf(short, float(e[2]) - near[0].distance_to(near[1]))
			if short < 0.002:
				break
			much += short
		much = minf(much, 0.16 * size)
	g.aside = much if _fresh else lerpf(g.aside, much, 1.0 - exp(-(30.0 if much > g.aside else 10.0) * dt))
	g.now.origin += _out_of_it(g) * (g.aside * (1.0 - w))


func _out_of_it(g: Held) -> Vector3:
	return Vector3(0.7 if g.side == "l" else -0.7, 0.7, 0.14)


## How far a pistol is out of his palm and on his trigger finger just now (0 to
## 1), and that a frame further on.
func _let_loose(g: Held, dt: float) -> float:
	if g.to_spin <= 0.0:
		return 0.0
	g.spin_wait -= dt
	if g.spin_wait > 0.0:
		return 0.0
	if g.spun > 0.0 or _is_led(g) or g.room > (0.7 if g.side == "r" else 0.98):      # (his left one a little after the other: no two hands do it as one)
		g.spun += dt / g.spin_for
	if g.spun >= 1.0:
		g.spun = 0.0
		g.to_spin = 0.0
		return 0.0
	var part := OPENS / sqrt(g.to_spin)
	return smoothstep(0.0, part, g.spun) * (1.0 - smoothstep(1.0 - part, 1.0, g.spun))


## Where his hand holds it while it goes round: a flick of the wrist, up and
## down again, and cocked back a little so that the barrel gets by his forearm.
func _flicked(g: Held, at: Transform3D) -> Transform3D:
	var out := 1.0 if g.side == "l" else -1.0
	var wrist := (g.grip + Vector3(0.0, 0.03, 0.08)) * rig.size()
	var back := smoothstep(0.0, 0.22 / g.to_spin, g.spun) * (1.0 - smoothstep(1.0 - 0.5 / g.to_spin, 1.0, g.spun))
	var turn := Basis(Vector3.UP, out * deg_to_rad(26.0 * back)) * Basis(Vector3.RIGHT, deg_to_rad(9.0 * sin(g.spun * PI) * sin(g.spun * TAU)))
	return at * Transform3D(turn, wrist - turn * wrist)


## A pistol goes where it goes, but no wrist is bent past `most` (degrees) for it:
## from there on his hand turns on its grip instead.
func _spares_wrist(sk: Skeleton3D, to_rig: Transform3D, s: String, g: Held, grip: Transform3D, most: float) -> Transform3D:
	var hand := sk.get_bone_global_pose(_arm[s][2])
	var along := hand.origin - sk.get_bone_global_pose(_arm[s][1]).origin
	var points := (hand.basis.orthonormalized() * Basis(_rest_q[s] as Quaternion).inverse()).x
	var over := along.angle_to(points) - deg_to_rad(most)
	if over <= 0.0:
		return grip
	var turn := Basis((to_rig.basis.orthonormalized() * points.cross(along)).normalized(), over)
	var fist := grip * (g.grip * rig.size())
	return Transform3D(turn * grip.basis, fist - turn * grip.basis * (g.grip * rig.size()))


## Round his trigger finger: that is through the guard, bent, and holds still;
## the others open and it goes over forward past the inside of his palm.
func _round_finger(sk: Skeleton3D, to_rig: Transform3D, s: String, g: Held, held: Transform3D, loose: float) -> Transform3D:
	var bones: Array = rig._index_chain[s]
	for i in rig._fist_shut[s]:
		var open: Quaternion = rig._fist_open[s][i]
		var to := open.slerp(rig._fist_shut[s][i], ON_FINGER if bones.has(i) else 0.12)
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(to, loose))
	var end := to_rig * sk.get_bone_global_pose(bones[2])
	var along := end.basis.x.normalized()
	var pin := end * rig._tip_local(s) - along * 0.006 * rig.size()
	# (its axis is nearly the pistol's own, a little that finger's, and turned
	# so that the barrel comes round inside his forearm)
	var x := held.basis.x.normalized().slerp(along if s == "l" else -along, 0.3)
	x = x.rotated(held.basis.y.normalized(), deg_to_rad(PAST_WRIST if s == "l" else -PAST_WRIST))
	var ahead := -held.basis.z
	ahead = (ahead - x * ahead.dot(x)).normalized()
	var on := Basis(x, x.cross(ahead), -ahead)
	var size := rig.size()
	var b := Basis(held.basis.orthonormalized().get_rotation_quaternion().slerp(on.get_rotation_quaternion(), loose))
	var u := clampf((g.spun - 0.06) / 0.9, 0.0, 1.0)     # (out of his palm first)
	b = b * Basis(Vector3.RIGHT, -TAU * g.to_spin * (u - sin(TAU * u) / TAU * 0.92))
	return Transform3D(b, (held * (GUARD * size)).lerp(pin, loose) - b * (GUARD * size))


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


## A hand on its way from one place on a gun to another, `k` of the way: it
## turns over as it goes, and goes round the gun, not through it. `by`: how it
## lies halfway, and how far off the straight line it is there (for one that
## goes `far`: a hand that only turns on its grip stays there).
static func _between(a: Dictionary, b: Dictionary, k: float, far: bool) -> Dictionary:
	var out := b.duplicate()
	var side: String = b.get("side", "r")
	var by: Dictionary = b.get("by", a.get("by", {})) if far else {}
	for how in ["by", "round"]:       # (if he changes his mind halfway, it is still that way round)
		if a.has(how) and not b.has(how):
			out[how] = a[how]
	var from := Quaternion(_lies(a, side))
	var to := Quaternion(_lies(b, side))
	var mid := Quaternion(_lies(by, side)) if by.has("fingers") else from.slerp(to, 0.5)
	var lies := Basis(from.slerp(mid, k).slerp(mid.slerp(to, k), k))
	out.fingers = lies.x
	out.palm = lies.y
	out.at = (a.at as Vector3).lerp(b.at, k) + (by.get("at", Vector3.ZERO) as Vector3) * sin(PI * k)
	for how in ["curl", "rest"]:
		out[how] = lerpf(float(a.get(how, 0.0)), float(b.get(how, 0.0)), k)
	return out


## One arm to its place on a gun: the hand lies on it as Guns says, the elbow
## goes the way it is told, and the forearm turns with the wrist.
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
	arm_to(sk, _arm[s], to, q, pole, _rest_q[s], w)


## An elbow on its way from one way to another, `k` of it, round the line from his
## shoulder to that hand (`fist`). (From way to way it came past that line itself,
## and there an elbow flips over to the other side.)
func _elbow_over(sk: Skeleton3D, to_rig: Transform3D, s: String, facing: Basis, fist: Vector3, from: Vector3, to: Vector3, k: float) -> Vector3:
	var line := facing.inverse() * (fist - to_rig * sk.get_bone_global_pose(_arm[s][0]).origin)
	if s == "l":                     # (all these ways are his right arm's)
		line.x = -line.x
	line = line.normalized()
	# (his hand out the way his elbow is to go: then that is no way at all, and
	# past it the elbow would be on the other side; behind him it is all right)
	from = from.normalized().slerp(BEHIND.normalized(), smoothstep(0.55, 0.88, line.dot(from.normalized())) * smoothstep(0.0, 0.3, k))
	var a := from.normalized() - line * from.normalized().dot(line)
	var b := to.normalized() - line * to.normalized().dot(line)
	if a.length() < 0.1 or b.length() < 0.1:
		return from.normalized().slerp(to.normalized(), k)
	return a.normalized().rotated(line, a.signed_angle_to(b, line) * k)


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
