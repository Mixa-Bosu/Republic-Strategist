class_name Holsters
extends RefCounted
## The two holsters of a man whose DC-17s are real guns (tools/bake_holsters.gd).
## They hang from his belt: a thigh that comes up beside one (a long step, down
## on a knee) pushes it out to his side, the pistol in it and all, instead of
## going through it. That is also the room his kama has under it, over that leg
## (KamaCloth). Fixed to his hips the plate of his thigh came through the cloth
## there, or the cloth over the holster.
##
## GunHold makes one for a man who has them on, and asks it where a pistol is
## home (`lies`). Everybody else's holsters stay on his hips by their skin.

const HANGS := Vector3(0.0325, 0.0, 0.17)    ## where a holster hangs, from its middle: in at his side, and up on his belt
const MOST := 20.0                           ## and no further out than this, degrees
const LEG := Vector2(0.086, 0.114)           ## his thigh with the cloth over it: to its outside, and to its front
const FEELS := [[-0.04, 0.0, 0.045], [-0.08, -0.035, 0.01, 0.055]]      ## where on its inner face it meets that: ahead and back, up and down

## A man who has only his right one, with no kama to leave room for: that lies
## against his thigh, the plate of it and nothing over it. So far in from
## straight down (degrees) if his leg lets it, and where nothing swings it.
const LIES_IN := 13.0
const LIES_STILL := 8.0
const BARE := Vector2(0.067, 0.092)

var rig: TrooperRig
var by_leg := 0.0                # (how far in that is for him, radians)
var _parts := {}                 # "l"/"r" -> the leather and the pistol in it
var _out := {"l": 0.0, "r": 0.0}      # how far out each has swung (radians)
var _at := -9


static func of(man: TrooperRig) -> Holsters:
	var parts := {}
	for s in ["l", "r"]:
		var it := [man._model.find_child("holster_open_" + s, true, false), man._model.find_child("holster_pistol_" + s, true, false)]
		if it[0] != null and it[1] != null:
			parts[s] = it
	if parts.is_empty():
		return null
	var me := Holsters.new()
	me.rig = man
	me._parts = parts
	if parts.size() == 1:
		me.by_leg = deg_to_rad(LIES_IN)
	for s in parts:
		for mi: MeshInstance3D in parts[s]:
			mi.skeleton = NodePath("")
	man._sk.skeleton_updated.connect(me._put)
	return me


## One pistol is enough for him: his left holster goes, and his right one is
## closer to him, also by its skin, where nothing swings it. (Before he is in the
## tree: GunHold looks for them there.)
static func only_right(model: Node) -> void:
	for n in ["holster_open_l", "holster_pistol_l"]:
		var it := model.find_child(n, true, false)
		if it != null:
			it.get_parent().remove_child(it)
			it.queue_free()
	var home: Transform3D = GunHold.HOME.r
	var into := home * _turned(-1.0, -deg_to_rad(LIES_STILL)) * home.affine_inverse()
	for n in ["holster_open_r", "holster_pistol_r"]:
		var mi := model.find_child(n, true, false) as MeshInstance3D
		if mi != null and mi.skin != null:
			mi.skin = mi.skin.duplicate()
			for i in mi.skin.get_bind_count():
				mi.skin.set_bind_pose(i, mi.skin.get_bind_pose(i) * into)


## Where a DC-17 is home in his left or his right one just now, in the space of
## the skeleton at rest (GunHold.HOME, swung out).
func lies(s: String) -> Transform3D:
	return (GunHold.HOME[s] as Transform3D) * _turned(1.0 if s == "l" else -1.0, float(_out[s]) - by_leg)


## Swung out by so much about where it hangs, in its own space.
static func _turned(side: float, by: float) -> Transform3D:
	var pin := GunHold.LEATHER + Vector3(HANGS.x * side, 0.0, HANGS.z)
	var turn := Basis(Vector3.UP, by * side)
	return Transform3D(turn, pin - turn * pin)


## Out of the way of his legs, once a frame, as they are now.
func give() -> void:
	var now := Engine.get_process_frames()
	if now == _at:
		return
	var fresh := now > _at + 3
	_at = now
	var dt := rig.get_process_delta_time()
	for s in _out:
		var to := _pushed(s)
		_out[s] = to if fresh else lerpf(_out[s], to, 1.0 - exp(-(32.0 if to > float(_out[s]) else 9.0) * dt))


## How far that thigh pushes it out just now. The thigh is thicker to its front
## than to its side.
func _pushed(s: String) -> float:
	var sk := rig._sk
	var side := 1.0 if s == "l" else -1.0
	var hips: int = rig._bone.pelvis
	var i: int = rig._bone[s + "_thigh"]
	var x: Transform3D = sk.get_bone_global_pose(hips) * sk.get_bone_global_rest(hips).affine_inverse() * (GunHold.HOME[s] as Transform3D)
	var into := x.affine_inverse()        # (metres for a man of 1.8 m, as HOME has them)
	var thigh := sk.get_bone_global_pose(i)
	var hip := into * thigh.origin
	var along := into * sk.get_bone_global_pose(rig._bone[s + "_calf"]).origin - hip
	var long := along.length()
	along /= long
	var ahead := into.basis * (thigh.basis.orthonormalized() * (sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * (rig._to_model.basis.inverse() * Vector3.BACK)))
	ahead = (ahead - along * ahead.dot(along)).normalized()
	var beside := along.cross(ahead)
	var leg := BARE if by_leg > 0.0 else LEG
	var lies_in := _turned(side, -by_leg)
	var way := Vector2(-side * beside.x / leg.x, -side * ahead.x / leg.y)
	var a := way.length_squared()
	var most := 0.0
	for y in FEELS[0]:
		for z in FEELS[1]:
			var d := lies_in * (GunHold.LEATHER + Vector3(HANGS.x * side, y, z)) - hip
			var t := d.dot(along) / long
			var has := smoothstep(-0.25, -0.05, t) * (1.0 - smoothstep(0.85, 1.0, t))
			var p := Vector2(d.dot(beside) / leg.x, d.dot(ahead) / leg.y)
			var c := p.length_squared() - 1.0
			if has <= 0.0 or c >= 0.0 or a < 0.0001:
				continue
			var b := p.dot(way)
			var e := (sqrt(b * b - a * c) - b) / a      # (so much further out it is clear of it)
			most = maxf(most, atan2(e * has * minf(1.0, -c * 4.0), HANGS.z - float(z)))
	return minf(most, deg_to_rad(MOST) + by_leg)


## His pose for this frame is done: they go with his hips.
func _put() -> void:
	if not is_instance_valid(rig):
		return
	give()
	var hips: int = rig._bone.pelvis
	var on := rig._sk.get_bone_global_pose(hips) * rig._sk.get_bone_global_rest(hips).affine_inverse()
	for s in _parts:
		var x := on * lies(s) * (GunHold.HOME[s] as Transform3D).affine_inverse()
		for mi: MeshInstance3D in _parts[s]:
			mi.transform = x
