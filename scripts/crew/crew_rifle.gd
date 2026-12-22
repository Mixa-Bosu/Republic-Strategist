class_name CrewRifle
extends RefCounted
## The rifle of whoever's on watch aboard (v0.80.1, Casper: "Lcpl Cider in the
## hub doesn't need the holding rifle animation, give it to someone else, hes
## a medic"). He stands watch by the war room's weapons rack with it in both
## hands (WATCH). Going anywhere else he puts it back on its peg first, and
## takes it down again when he comes back: nothing is ever hung on his back
## (Casper: "stop trying to make soi put his rifle on his back").
##
## The rack has a rifle of its own on that peg (RoomDressing), shown while his
## isn't in his hands. CrewWalk calls `tick` and sends him to the rack's `stop`;
## there he does `serve`. CrewBody calls `pose` once he's posed, for his arms
## and the rifle.
## In his own frame: x to his left, y up, z ahead.

const WATCH := "rifle_idle"
const UP := 1.15               # seconds to bring it up before his chest, muzzle high, as he sets off
const PUT := 2.4               # seconds from there to the peg, and his hands off it
const THERE := 0.54            # how far into that it's on the peg
const HOLD := 5.0              # how fast his arms come round it as he sets off (1/s)
const FORE := 0.3              # metres from its grip to his other hand
const UNDER := -0.012          # and how far under the middle of its grip: the folded stock is there, his hand goes round that and the barrel
## Casper (Dec 23): "his hands are clipping through his body". On watch the
## muzzle is at the deck, on the rack it's up: turned over between his chest
## and the wall it went through him. So he brings it up in front of him while
## he has the room, carries it like that, and at the rack it only goes
## straight ahead. Each is where its grip is from the middle of his chest, the
## way the barrel points and the way its top faces.
const TURNED := [Vector3(-0.07, -0.16, 0.42), Vector3(0.35, 0.1, 0.93), Vector3(0.0, 1.0, 0.0)]
const CARRY := [Vector3(-0.15, -0.1, 0.34), Vector3(0.74, 0.65, -0.06), Vector3(-0.45, 0.5, -0.74)]
## Where his hands come away to, clear of him, before his arms hang again.
const AWAY := {"r": Vector3(-0.27, -0.22, 0.36), "l": Vector3(0.27, -0.26, 0.34)}

var rig: TrooperRig
var peg: Dictionary            # the rack's: {at, stop, node}
var has := true                # it's in his hands
var u := -1.0                  # how far he is with putting it up (-1: he isn't)
var _putting := false
var _arms := {}                # how his arms hold it on watch
var _w := 0.0                  # how much of that is on top of his clip
var _up := 0.0                 # 0 as he holds it on watch, 1 up before his chest


func _init(r: TrooperRig, rack: Dictionary) -> void:
	rig = r
	peg = rack
	_arms = r.arms_of(WATCH)
	r.both_hands = true
	settle(r.anim == WATCH)


## For his new rig, if his look changed: where he had it on the old one.
static func on_rig(r: TrooperRig, was: CrewRifle, rack: Dictionary) -> CrewRifle:
	var me := CrewRifle.new(r, rack)
	if was != null:
		me.settle(was.has)
	return me


## At once, while nobody's looking.
func settle(held: bool) -> void:
	has = held or peg.is_empty()
	u = -1.0
	_w = 0.0
	_up = 0.0
	_show()


## Gone with him, wherever he went.
func gone() -> void:
	if not peg.is_empty():
		(peg.node as Node3D).visible = false


func _show() -> void:
	rig.gun_away = not has
	if not peg.is_empty():
		(peg.node as Node3D).visible = not has


## At the rack: up it goes, or down it comes. True once that's done.
func serve(delta: float) -> bool:
	if u < 0.0:
		if has and _up < 1.0:
			return false       # (he's still bringing it up)
		_putting = has
		u = 0.0
	u += delta / PUT
	var there := u >= THERE if _putting else u < 1.0 - THERE
	if has == there:
		has = not there
		_show()
	if u < 1.0:
		return false
	u = -1.0
	_w = 1.0 if has else 0.0
	_up = _w
	return true


## How far he leans in to it, degrees.
func lean() -> float:
	return 0.0 if u < 0.0 else 7.0 * sin(PI * clampf((u if _putting else 1.0 - u) / (THERE * 1.4), 0.0, 1.0))


## Each frame, whether anybody sees him or not. going: he's on his way.
func tick(going: bool, delta: float) -> void:
	_up = move_toward(_up, 1.0 if has and going else 0.0, delta / UP)


func pose(delta: float) -> void:
	if rig == null or not rig.armed:
		return
	var c := _chest()
	if u < 0.0:
		# With it to the rack or back from it, or while he nods along to a
		# talk, his arms stay round it. (On watch his own clip has them.)
		var watch := rig.playing() == WATCH
		_w = move_toward(_w, 1.0 if has and not watch else 0.0, delta * (1.2 if watch else HOLD))
		if _w > 0.0:
			rig.arms_to(_arms, TrooperRig.ease(_w))
		if _w > 0.0 or _up > 0.0:
			var held := rig.gun_held()
			if _up > 0.0:
				var k := TrooperRig.ease(_up)
				var at := _bend(held, _at(c, TURNED), _at(c, CARRY), k)
				var w := smoothstep(0.0, 0.4, _up)
				# (his other hand slides along it from where he has it on watch)
				var l := rig.gun_grip().z - (held.affine_inverse() * rig.fist("l")).z
				_hand("r", at, 0.0, w)
				_hand("l", at, 0.0, w, lerpf(l / rig.size(), FORE, k))
				rig.gun_put(at)
		return
	# k: 0 before his chest, 1 on the peg. One hand is enough to hang it: the
	# other one lets go as it leaves him.
	var x := u if _putting else 1.0 - u
	var k := TrooperRig.ease(x, 0.06, THERE)
	rig.arms_to(_arms, 1.0 - smoothstep(0.0, 0.35, x))
	var hung := rig.global_transform.affine_inverse() * (peg.at as Transform3D)
	var at := _at(c, CARRY).interpolate_with(hung, k)
	_hand("r", at, TrooperRig.ease(x, THERE + 0.02, THERE + 0.3), 1.0 - smoothstep(THERE + 0.1, 1.0, x))
	_hand("l", at, TrooperRig.ease(x, 0.04, 0.3), 1.0 - smoothstep(0.16, 0.6, x))
	rig.gun_put(at)


## The middle of his chest plate, and how it's turned.
func _chest() -> Transform3D:
	var c := rig.chest()
	return Transform3D(c.basis, c * Vector3(0, 0.12, 0))


## Where the rifle is for one of the ways he has it, from his chest `c`.
func _at(c: Transform3D, way: Array) -> Transform3D:
	var b := c.basis * Basis.looking_at(way[1], way[2])
	return Transform3D(b, c * ((way[0] as Vector3) * rig.size()) - b * rig.gun_grip())


## From a to b, round by way of `by`.
static func _bend(a: Transform3D, by: Transform3D, b: Transform3D, k: float) -> Transform3D:
	return a.interpolate_with(by, k).interpolate_with(by.interpolate_with(b, k), k)


## His hand on the rifle at `at` (the left one `fore` metres up from its grip),
## or `off` it on its way back to his side.
func _hand(s: String, at: Transform3D, off: float, w: float, fore := FORE) -> void:
	if w <= 0.0:
		return
	var me := rig.global_transform
	var b := me.basis.orthonormalized()
	var gun := at.basis.orthonormalized()
	var to := at * rig.gun_grip()
	var fingers := gun * TrooperRig.GRIP_FINGERS
	var palm := -gun.x
	var elbow := Vector3(-0.55, -0.9, -0.5)
	if s == "l":
		to += (-gun.z * fore + gun.y * UNDER) * rig.size()
		fingers = (gun.x - gun.z * 0.35).normalized()
		palm = gun.y
		elbow = Vector3(0.8, -0.8, -0.1)
	if off > 0.0:
		to = to.lerp(_chest() * ((AWAY[s] as Vector3) * rig.size()), off)
		fingers = fingers.slerp(Vector3(0.0, -0.25, 1.0).normalized(), off)
		palm = palm.slerp(Vector3(0.8 if s == "r" else -0.8, -0.6, 0.0).normalized(), off)
	rig.lay_hand(s, me * to, b * fingers, b * palm, elbow, lerpf(0.75 if s == "r" else 0.5, 0.2, off), -1.0, w)
