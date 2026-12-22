class_name MessCook
extends Node3D
## Stew, the mess hall's cook (v0.58.1): a B1 Pte Bell rewired for the galley.
## Casper, Dec 22: "give him some unique paint and make some of the clones
## verbally abuse him or something". Galley white with a checked bib, sooty
## arms and a gold 77th stripe (assets/models/droid_cook_*.jpg), and whatever
## the troopers have written on him.
##
## He stands behind the hatch and stirs the stew: his clips are the clones'
## own, baked onto a B1 (tools/bake_anims.gd, "cook"), and his right hand
## follows the ladle round the pot. Talks: id "stew" in Cast and Talks.

const LIB := "res://assets/anims/droid_cook.res"
const VARIANT := "cook"
const BONE := "ValveBiped.Bip01_"
const LADLE := 0.34            # from his fist to the bowl of it

var pot := Vector3.ZERO        # the middle of the stew, in this node's space
var droid: DroidRig
var ladle: Node3D
var _sk: Skeleton3D
var _player: AnimationPlayer
var _bones := {}
var _t := 0.0
var _hold := 1.0               # 1 = his hand is on the ladle in the pot
var _busy := 0.0               # seconds left of a gesture
var _next := 9.0
var _bowl := Vector3.ZERO      # the bowl he's filling, in this node's space
var _serves := -1.0            # seconds into it (-1 = he isn't)
var _serve_w := 0.0            # how far he leans over the counter for it


## `pot_at`: the stew he stirs, in the cook's own space (he faces +z).
static func create(pot_at: Vector3) -> MessCook:
	var c := MessCook.new()
	c.pot = pot_at
	c.droid = DroidRig.create(false, false, false, "b1", VARIANT)
	c.add_child(c.droid)
	c._player = c.droid.find_children("*", "AnimationPlayer", true, false).front()
	if c._player == null or not ResourceLoader.exists(LIB):
		return c      # (the plain droid with his rifle: no rigged model here)
	c.droid.set_process(false)
	if c.droid._gun:
		c.droid._gun.visible = false
	c._sk = c._player.get_parent()
	for b in ["R_UpperArm", "R_Forearm", "R_Hand", "Head1"]:
		c._bones[b] = c._sk.find_bone(BONE + b)
	c._player.add_animation_library("cook", load(LIB))
	c._player.play("cook/idle")
	c._player.seek(randf() * 3.0, true)
	c._player.mixer_applied.connect(c._pose)
	c.ladle = c._ladle()
	c.add_child(c.ladle)
	return c


## A ladle of stew into somebody's bowl (world), 2.2 to 2.6 seconds from now.
func serve(bowl_at: Vector3) -> void:
	_bowl = to_local(bowl_at)
	_serves = 0.0
	if _busy > 0.0 and _player != null:
		_busy = 0.0
		_player.play("cook/idle", 0.3)


func serving() -> bool:
	return _serves >= 0.0


func _process(delta: float) -> void:
	_t += delta
	if _player == null or ladle == null:
		return
	if _serves >= 0.0:
		_serves += delta
		_next = maxf(_next, 3.0)
		if _serves > 3.6:
			_serves = -1.0
	_serve_w = TrooperRig.ease(_serves, 0.7, 1.5) - TrooperRig.ease(_serves, 2.5, 3.4) if _serves >= 0.0 else 0.0
	# (his feet are behind the counter: he tips over them)
	droid.rotation.x = 0.36 * _serve_w
	droid.position = Vector3(0, -0.04 * _serve_w, 0.1 * _serve_w)
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			_player.play("cook/idle", 0.4)
	else:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(9.0, 18.0)
			gesture(["look", "sigh", "shake"].pick_random())
	_hold = move_toward(_hold, 0.0 if _busy > 0.35 else 1.0, delta * 2.5)


## Leave the pot for a moment: a sigh, a shake of the head, a look round.
func gesture(clip: String) -> void:
	if serving() or _player == null or not _player.has_animation("cook/" + clip):
		return
	_player.play("cook/" + clip, 0.35)
	_busy = minf(_player.get_animation("cook/" + clip).length, 4.0)


## After the clip: send his hand round the pot with the ladle.
func _pose() -> void:
	if _sk == null or not is_inside_tree():
		return
	var turn := _t * 1.5
	var bowl := pot + Vector3(cos(turn) * 0.07, 0.0, sin(turn) * 0.05)
	var fist := bowl + Vector3(-0.09, LADLE * 0.86, -0.17)
	if _serves >= 0.0:
		# Up out of the pot, across to the bowl, tipped into it, and back.
		var up := TrooperRig.ease(_serves, 0.35, 0.95) - TrooperRig.ease(_serves, 2.9, 3.5)
		bowl = bowl.lerp(Vector3(_bowl.x, _bowl.y + 0.06, _bowl.z), _serve_w) + Vector3(0, 0.26 * up * (1.0 - _serve_w * 0.85), 0)
		fist = bowl + Vector3(-0.09, LADLE * 0.86, -0.17).lerp(Vector3(-0.05, LADLE * 0.62, -LADLE * 0.78), _serve_w)
	var k := smoothstep(0.0, 1.0, _hold)
	if k > 0.01 and int(_bones.R_UpperArm) >= 0:
		_reach(to_global(fist), k)
	var hand: Vector3 = to_local(_sk.global_transform * _sk.get_bone_global_pose(_bones.R_Hand).origin)
	# In the pot its bowl is in the stew; in his hand it hangs from his fist.
	var tip := hand + ((bowl - hand).normalized() if k > 0.5 else Vector3(0.05, -0.85, 0.5).normalized()) * LADLE
	ladle.position = hand
	ladle.basis = Basis.looking_at((tip - hand).normalized(), Vector3.RIGHT)


## Two bones: his right hand to a point, elbow out and down; k = how much of
## the way from the clip's own pose.
func _reach(to: Vector3, k: float) -> void:
	var inv := _sk.global_transform.affine_inverse()
	var sh := _sk.get_bone_global_pose(_bones.R_UpperArm).origin
	var el := _sk.get_bone_global_pose(_bones.R_Forearm).origin
	var ha := _sk.get_bone_global_pose(_bones.R_Hand).origin
	var a := sh.distance_to(el)
	var b := el.distance_to(ha)
	var target := ha.lerp(inv * to, k)
	var d := target - sh
	var dist := clampf(d.length(), absf(a - b) + 0.001, (a + b) * 0.999)
	var dir := d.normalized()
	var out := (inv.basis * (global_transform.basis * Vector3(-0.8, -0.5, -0.4))).normalized()
	var pole := (out - dir * out.dot(dir)).normalized()
	var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	_aim(_bones.R_UpperArm, _bones.R_Forearm, dir * cos(ang) + pole * sin(ang))
	el = _sk.get_bone_global_pose(_bones.R_Forearm).origin
	_aim(_bones.R_Forearm, _bones.R_Hand, (sh + dir * dist - el).normalized())


## Turn a bone so that the next one along lies in `want` (skeleton space).
func _aim(bone: int, next: int, want: Vector3) -> void:
	var g := _sk.get_bone_global_pose(bone)
	var now := (_sk.get_bone_global_pose(next).origin - g.origin).normalized()
	var turned := Quaternion(now, want.normalized()) * g.basis.get_rotation_quaternion()
	var up := _sk.get_bone_global_pose(_sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	_sk.set_bone_pose_rotation(bone, (up.inverse() * turned).normalized())


## A steel ladle: a handle along -z and a bowl at the end of it.
func _ladle() -> Node3D:
	var h := Node3D.new()
	var steel := Models.mat(Color("8b939c"), 0.6, 0.35)
	RoomDressing._box(h, Vector3(0.018, 0.008, LADLE + 0.1), Vector3(0, 0, -LADLE * 0.5 + 0.05), steel)
	var bowl := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.05
	s.is_hemisphere = true
	bowl.mesh = s
	bowl.material_override = steel
	bowl.position = Vector3(0, 0, -LADLE)
	h.add_child(bowl)
	return h
