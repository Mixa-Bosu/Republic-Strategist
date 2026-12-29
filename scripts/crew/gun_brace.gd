class_name GunBrace
extends RefCounted
## Somebody they brace up for walks in: a man with a blaster in his hands
## doesn't salute. The rifle comes in to his waist and snaps up across his
## belly, his forearms level and his elbows out; his heels come together and his
## back straightens (CrewBody.braced). He stays like that until he's let go, and
## takes the rifle back to where he had it.
##
## All of it is laid over the way he stands at that moment, whatever that is
## (the rifle in both hands or hanging from one), so nothing jumps at either end.
## In his own space: x to his left, y up, z ahead.

## The rifle: where its grip is from the middle of his chest (at 1.8 m), which way
## it points and which way its sights are. Across his waist on the way, and then
## held before him over his belt.
const WAIST := [Vector3(-0.17, -0.12, 0.29), Vector3(0.84, -0.22, 0.50), Vector3(0.20, 0.95, 0.0)]
const CHEST := [Vector3(-0.145, -0.022, 0.268), Vector3(0.91, -0.07, 0.33), Vector3(-0.07, 0.93, 0.30)]
## Which way his elbows point then, his right one's and his left one's.
const ELBOWS := {"r": [Vector3(-0.75, -0.25, -0.65), Vector3(-0.86, -0.44, -0.22)], "l": [Vector3(0.80, -0.45, -0.20), Vector3(0.88, -0.45, 0.0)]}
## Seconds: when each part of it begins and is there. Up ...
const TO_WAIST := [0.0, 0.50]
const TO_CHEST := [0.40, 0.90]
const HAND_ON := [0.04, 0.56]        # his left hand, if it was off the rifle
const SQUARES := [0.20, 0.92]
const STEPS := [0.68, 0.28]          # when his left boot goes, and how long it takes
const LEANS := [0.16, 0.60, 0.84, 1.24]     # his weight's on the right one for it: from when, and until when
const UP := 1.3
## ... and down again.
const OFF_CHEST := [0.06, 0.80]
const OFF_WAIST := [0.36, 1.18]
const HAND_OFF := [0.34, 1.06]
const EASES := [0.10, 1.12]
const STEPS_OUT := [0.34, 0.42]
const DOWN := 1.2
const THINKS_AGAIN := 0.25           # let go no longer ago than this, he takes it up again from where it is

const CLEARS := 0.008                # metres it's off whatever he wears on his chest, at least ...
const FARTHEST := 0.07               # ... and the most that puts it further out
const SWINGS := [0.32, Vector3(-0.04, 0.0, 0.06)]     # one that hangs from his hand comes up round his knees and his belt: radians its muzzle goes ahead, metres his fist goes out of the way
const SOON := 0.6                    # (the way out of the way comes first)
const PROUD := 0.05                  # radians his chest is out
const STOPS := [0.80, 0.42, 0.045]   # the rifle stops in his hands: from when, for how long, radians it gives
const PAST_BELT := 0.03               # metres the rifle comes further out on its way past his pouches
const ROUND_BELT := Vector3(0.17, 0.12, 0.18)     # a hand that hung at his side: how far off the straight line it comes up to the rifle
const HOLDS := "guard"               # how his hands lie on a rifle across his chest (the "title" clips)

static var _off := {}                # what he wears and carries -> _clears
static var _how := {}                # bones in his skeleton and his size -> his hands in the rifle's space, his fingers' turns

var rig: TrooperRig
var body: CrewBody
var on := false                      # he's braced, or getting there
var t := INF                         # seconds since he began
var d := INF                         # ... and since he was let go (INF: he hasn't been)
var quick := 1.0
var on_feet := true                  # his back and his boots go with it: not on a seat
var _stepped := false


func _init(r: TrooperRig) -> void:
	rig = r


func busy() -> bool:
	return t < INF


## Seconds until his rifle's low enough and his feet are his own to walk off.
func left() -> float:
	if not busy():
		return 0.0
	return maxf(0.0, 0.62 - (d if d < INF else 0.0)) / quick


## False: not with that in his hands.
func up(pace := 1.0) -> bool:
	if rig == null or rig._gun_side != "r" or rig.gun_node() == null or not rig.gun_node().visible or rig.slung > 0.5 or rig.in_hands() != null:
		return false
	if on:
		return true
	if busy() and d > THINKS_AGAIN:
		return false       # (he's on his way out of it: whoever asks can ask again)
	if not busy():
		t = 0.0
		d = INF
		_stepped = false
		quick = pace * randf_range(0.93, 1.06)
	on = true
	return true


func down() -> void:
	if on:
		on = false
		d = 0.0


## Where that has him, 0 to 1: `up_at` on the way there, `off_at` on the way back.
func _far(up_at: Array, off_at: Array) -> float:
	return TrooperRig.ease(t, up_at[0], up_at[1]) * (1.0 - (TrooperRig.ease(d, off_at[0], off_at[1]) if d < INF else 0.0))


## At once, as he was before it.
func over() -> void:
	if busy():
		_over()


## Each frame before he's posed: his hips, his back and his boots (CrewBody).
func tick(delta: float) -> void:
	if not busy():
		return
	var gun := rig.gun_node() if rig != null and is_instance_valid(rig) else null
	if gun == null or not gun.visible or rig.slung > 0.5 or t > UP and d > DOWN and d < INF:
		_over()
		return
	t += delta * quick
	if d < INF:
		d += delta * quick * (-1.0 if on else 1.0)
		if d <= 0.0:
			d = INF
	if body == null or not is_instance_valid(body):
		return
	if not on_feet:
		if body.braced > 0.0 or _stepped:
			_lets_him_be()
		return
	var w := _far(SQUARES, EASES)
	body.braced = w
	body.waits = w > 0.0 and not _stepped
	body.onto_right = TrooperRig.ease(t, LEANS[0], LEANS[1]) * (1.0 - TrooperRig.ease(t, LEANS[2], LEANS[3])) * float(d == INF)
	body.proud = PROUD * w + 0.03 * CrewBody.up_and_down((t - float(STOPS[0])) / float(STOPS[1]))
	if d < INF:
		if not on and d > float(STEPS_OUT[0]) and _stepped:
			_stepped = false
			body.heels(false, float(STEPS_OUT[1]) / quick)
	elif t > float(STEPS[0]) and not _stepped:
		_stepped = true
		body.heels(true, float(STEPS[1]) / quick)


func _over() -> void:
	t = INF
	d = INF
	on = false
	_lets_him_be()


func _lets_him_be() -> void:
	if body != null and is_instance_valid(body):
		body.braced = 0.0
		body.waits = false
		body.proud = 0.0
		body.onto_right = 0.0
		if _stepped:
			body.heels(false)
	_stepped = false


## After everything else that poses him: his arms and the rifle.
func apply() -> void:
	if not busy():
		return
	var gun := rig.gun_node()
	if gun == null or not gun.visible:
		return
	var sk := rig.skeleton()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var how := _hands_on(sk, to_rig)
	var was := gun.transform
	var big := was.basis.get_scale()
	was.basis = was.basis.orthonormalized()
	var grip := rig.gun_grip()
	var a := _far(TO_WAIST, OFF_WAIST)
	var b := _far(TO_CHEST, OFF_CHEST)
	# The rifle: from his own hold over his waist to his chest.
	var chest := rig.chest()
	var mid := _at(chest, WAIST, grip)
	var top := _at(chest, CHEST, grip)
	top.origin += chest.basis.z * _clears(gun, big, grip)
	var gives := CrewBody.up_and_down((t - float(STOPS[0])) / float(STOPS[1])) * float(STOPS[2])
	if gives > 0.0:
		top.basis = Basis(chest.basis * Vector3(0.2, -0.3, 1.0).normalized(), gives) * top.basis
	var at := _between(was, mid, a, grip)
	at.origin += chest.basis.z * PAST_BELT * rig.size() * CrewBody.up_and_down(a)
	var hung := smoothstep(0.5, 0.9, was.basis.z.y) * CrewBody.up_and_down(pow(a, SOON))
	if hung > 0.0:
		var ahead := chest.basis.z
		var out := Basis((-at.basis.z).cross(ahead).normalized(), SWINGS[0] * hung)
		at = Transform3D(out * at.basis, at * grip + chest.basis * (SWINGS[1] as Vector3) * hung * rig.size() - out * at.basis * grip)
	at = _between(at, top, b, grip)
	# His hands: where they are now, and where they belong on it.
	var hands := {}
	for s: String in ["l", "r"]:
		hands[s] = ArmReach.at(rig, s + "_hand")
	rig.gun_put(Transform3D(at.basis.scaled_local(big), at.origin))
	var r := at * (was.affine_inverse() * (hands.r as Transform3D)).interpolate_with(how.r, a)
	_arm("r", r, _elbow("r", a, b), a, how, chest)
	var l_on := _far(HAND_ON, HAND_OFF)
	var l := (hands.l as Transform3D).interpolate_with(at * (how.l as Transform3D), l_on)
	# (its own hold on the rifle moves with it; a hand that hung at his side goes round the front of his belt)
	var held := was.affine_inverse() * (hands.l as Transform3D)
	var near := 1.0 - smoothstep(0.10, 0.25, ((how.l as Transform3D).origin - held.origin).length() - 0.12)
	l = l.interpolate_with(at * held.interpolate_with(how.l, l_on), near)
	l.origin += chest.basis * ROUND_BELT * rig.size() * CrewBody.up_and_down(pow(l_on, SOON)) * (1.0 - near)
	_arm("l", l, _elbow("l", a, b), maxf(l_on, a * near), how, chest)


func _elbow(s: String, a: float, b: float) -> Vector3:
	return ((ELBOWS[s][0] as Vector3).normalized()).lerp((ELBOWS[s][1] as Vector3).normalized(), b).normalized()


## The rifle in one of these ways, his chest being where it is.
func _at(chest: Transform3D, way: Array, grip: Vector3) -> Transform3D:
	var turned := chest.basis * Basis.looking_at(way[1], way[2])
	return Transform3D(turned, chest.origin + chest.basis * (way[0] as Vector3) * rig.size() - turned * grip)


## From one to the other about its grip, that is what he has it by.
static func _between(from: Transform3D, to: Transform3D, w: float, grip: Vector3) -> Transform3D:
	var turned := Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), w))
	return Transform3D(turned, (from * grip).lerp(to * grip, w) - turned * grip)


## How much further out it has to be for what he wears on his chest.
func _clears(gun: Node3D, big: Vector3, grip: Vector3) -> float:
	var key := "%s %.2f" % [rig.outfit, rig.size()]
	if not _off.has(key):
		var at := _at(Transform3D(Basis.IDENTITY, Vector3.ZERO), CHEST, grip)
		at.basis = at.basis.scaled_local(big)
		var sk := rig.skeleton()
		var mid := (rig.global_transform.affine_inverse() * sk.global_transform) * sk.get_bone_global_rest(rig._bone.chest).origin
		at.origin += mid
		_off[key] = clampf(WornRoom.off(WornRoom.of_him(rig, ["Spine2", "Spine4"]), WornRoom.of_thing(gun, at), Vector3.BACK) + CLEARS, 0.0, FARTHEST)
	return _off[key]


## An arm with its hand there, its elbow out
## that way, `w` of it: his own clip has the rest.
func _arm(s: String, hand: Transform3D, elbow: Vector3, w: float, how: Dictionary, chest: Transform3D) -> void:
	if w <= 0.0:
		return
	var sk := rig.skeleton()
	for i: int in how[s + "_turns"]:
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(how[s + "_turns"][i], w))
	var rolled := ArmReach.roll(rig, s)
	var out := chest.basis * elbow
	ArmReach.to(rig, s, hand.origin, out, w)
	ArmReach.to(rig, s, hand.origin, out, w)
	ArmReach.hand(rig, s, hand.basis, rolled)


## How his hands lie on a rifle he has across his chest: read off a clip once
## for every build and gun.
func _hands_on(sk: Skeleton3D, to_rig: Transform3D) -> Dictionary:
	var key := "%d/%.2f" % [sk.get_bone_count(), rig.size()]
	if _how.has(key):
		return _how[key]
	var a := TrooperRig.anim_lib("title").get_animation(HOLDS)
	var keep := {}
	for i in sk.get_bone_count():
		keep[i] = sk.get_bone_pose_rotation(i)
	var turns := {"l": {}, "r": {}}
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var nm := String(a.track_get_path(i).get_concatenated_subnames())
		var bone := sk.find_bone(nm)
		if bone < 0 or not ("Clavicle" in nm or rig._on_an_arm(bone)):
			continue
		sk.set_bone_pose_rotation(bone, a.rotation_track_interpolate(i, 0.0))
		if "Clavicle" in nm or "Finger" in nm:
			turns["l" if "_L_" in nm else "r"][bone] = a.rotation_track_interpolate(i, 0.0)
	var gun := rig.gun_node()
	var was := gun.transform
	# (it may be hanging from his right hand: read it as held in both)
	var had := {}
	var held := {"_hang_w": 0.0, "one_hand_w": 0.0, "both_hands": true, "gun_rest": null}
	for k: String in held:
		had[k] = rig.get(k)
		rig.set(k, held[k])
	rig.gun_follow()
	for k: String in had:
		rig.set(k, had[k])
	var now := gun.transform
	now.basis = now.basis.orthonormalized()
	var out := {"l_turns": turns.l, "r_turns": turns.r}
	for s: String in ["l", "r"]:
		var h := sk.get_bone_global_pose(rig._bone[s + "_hand"])
		out[s] = now.affine_inverse() * Transform3D((to_rig.basis * h.basis).orthonormalized(), to_rig * h.origin)
	for i in keep:
		sk.set_bone_pose_rotation(i, keep[i])
	gun.transform = was
	_how[key] = out
	return out
