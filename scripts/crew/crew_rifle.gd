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
## isn't in his hands. CrewWalk sends him to the rack's `stop`; there he does
## `serve`. CrewBody calls `pose` once he's posed, for his arms and the rifle.
## In his own frame: x to his left, y up, z ahead.

const WATCH := "rifle_idle"
const PUT := 1.7               # seconds from his hands to the peg, and his hands off it
const THERE := 0.66            # how far into that it's on the peg
const HOLD := 5.0              # how fast his arms come round it as he sets off (1/s)
const SWING := Vector3(0, 0.05, -0.12)   # it swings up in front of him, not through him
const FORE := 0.26             # metres from its grip to his other hand

var rig: TrooperRig
var peg: Dictionary            # the rack's: {at, stop, node}
var has := true                # it's in his hands
var u := -1.0                  # how far he is with putting it up (-1: he isn't)
var _putting := false
var _arms := {}                # how his arms hold it on watch
var _w := 0.0                  # how much of that is on top of his clip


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
	return true


## How far he leans in to it, degrees.
func lean() -> float:
	return 0.0 if u < 0.0 else 7.0 * sin(PI * clampf((u if _putting else 1.0 - u) / (THERE * 1.4), 0.0, 1.0))


func pose(delta: float) -> void:
	if rig == null or not rig.armed:
		return
	if u < 0.0:
		# With it to the rack or back from it, or while he nods along to a
		# talk, his arms stay round it. (On watch his own clip has them.)
		var watch := rig.playing() == WATCH
		_w = move_toward(_w, 1.0 if has and not watch else 0.0, delta * (1.2 if watch else HOLD))
		if _w > 0.0:
			rig.arms_to(_arms, TrooperRig.ease(_w))
			rig.gun_held()
		return
	# k: 0 as he holds it, 1 on the peg. His hands close on it, go with it,
	# and let go once it hangs.
	var x := u if _putting else 1.0 - u
	var k := TrooperRig.ease(x / THERE)
	var on := 1.0 - smoothstep(THERE + 0.02, 1.0, x)
	rig.arms_to(_arms, on)
	var me := rig.global_transform
	var held := rig.gun_held()
	var hung := me.affine_inverse() * (peg.at as Transform3D)
	var at := held.interpolate_with(hung, k)
	at.origin += SWING * rig.size() * sin(PI * k)
	if k > 0.0:
		var b := me.basis.orthonormalized()
		var gun := at.basis.orthonormalized()
		var grip := at * rig.gun_grip()
		var w := on * smoothstep(0.0, 0.25, k)
		rig.lay_hand("r", me * grip, b * (gun * TrooperRig.GRIP_FINGERS), b * -gun.x, Vector3(-0.7, -0.6, -0.3), 0.75, -1.0, w)
		rig.lay_hand("l", me * (grip - gun.z * FORE * rig.size() + gun.y * 0.03), b * (gun.y * 0.5 - gun.x), b * (gun.y + gun.x * 0.4), Vector3(0.7, -0.7, -0.2), 0.6, -1.0, w)
	rig.gun_put(at)
