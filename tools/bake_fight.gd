extends SceneTree
## The moves no pack has (v0.61, the ground overhaul), put together from the
## clips that are baked already: the legs and body of one with the rifle arms
## of another, and two or three run into each other. Writes
## assets/anims/fight.res; every battle clone carries it as "fight/...".
## Needs no source files (it reads the libraries in assets/anims). Run:
##   godot --headless --path . -s res://tools/bake_fight.gd

const OUT := "res://assets/anims/fight.res"
const CLONE := "res://assets/models/clone_unassigned.fbx"
const FPS := 30.0
const VB := "ValveBiped.Bip01_"
const PLACE := -1         # the key of the hips' place in a pose

var _sk: Skeleton3D
var _clips := {}
var _arms := {}          # bone index -> true: both arms from the collar bones down
var _left := {}          # ...the left one only
var _pel := -1


func _init() -> void:
	var n: Node = (load(CLONE) as PackedScene).instantiate()
	_sk = n.find_children("*", "Skeleton3D", true, false)[0]
	_pel = _sk.find_bone(VB + "Pelvis")
	for i in _sk.get_bone_count():
		var p := i
		while p != -1:
			var nm := _sk.get_bone_name(p)
			if nm == VB + "L_Clavicle":
				_left[i] = true
			if nm == VB + "L_Clavicle" or nm == VB + "R_Clavicle":
				_arms[i] = true
			p = _sk.get_bone_parent(p)
	var lib := AnimationLibrary.new()

	# Back to a wall, rifle across his chest: the end of the pack's
	# "stand to cover", breathing, with the arms of the rifle idle.
	lib.add_animation("wall", _make(4.0, true, func(t: float) -> Dictionary:
		return _mix(_breathe(_at("act/to_cover", 99.0), t, 4.0), _at("loco/idle", fmod(t, _len("loco/idle"))), _arms)))
	# ...and sat back on his heels against something low, keeping his head down.
	lib.add_animation("low", _make(4.0, true, func(t: float) -> Dictionary:
		return _mix(_breathe(_at("act/to_cover2", 99.0), t, 4.0), _at("loco/idle", fmod(t, _len("loco/idle"))), _arms)))
	# Turning his back to the wall, the rifle still in both hands.
	lib.add_animation("to_wall", _make(_len("act/to_cover"), false, func(t: float) -> Dictionary:
		return _mix(_at("act/to_cover", t), _at("loco/idle", t), _arms)))
	lib.add_animation("to_low", _make(_len("act/to_cover2"), false, func(t: float) -> Dictionary:
		return _mix(_at("act/to_cover2", t), _at("loco/idle", t), _arms)))

	# The same the other way round, for a man who will step out to his left.
	# (His arms stay as they are: the rifle is in his right hand.)
	lib.add_animation("wall_l", _make(4.0, true, func(t: float) -> Dictionary:
		return _mix(_mirror(_breathe(_at("act/to_cover", 99.0), t, 4.0)), _at("loco/idle", fmod(t, _len("loco/idle"))), _arms)))
	lib.add_animation("low_l", _make(4.0, true, func(t: float) -> Dictionary:
		return _mix(_mirror(_breathe(_at("act/to_cover2", 99.0), t, 4.0)), _at("loco/idle", fmod(t, _len("loco/idle"))), _arms)))
	lib.add_animation("to_wall_l", _make(_len("act/to_cover"), false, func(t: float) -> Dictionary:
		return _mix(_mirror(_at("act/to_cover", t)), _at("loco/idle", t), _arms)))
	# A grenade: a hand to the back of his belt, then overarm. (Half a second
	# to fetch it; it leaves his hand 0.92 s in: Fighter.THROW_AT.)
	lib.add_animation("throw", _make(1.85, false, func(t: float) -> Dictionary:
		var fetch := _at("melee/to_belt", 0.1 + minf(t, 0.56))
		if t < 0.46:
			return fetch
		return _blend(fetch, _at("melee/chop", 0.28 + (t - 0.46) * 1.0), smoothstep(0.46, 0.62, t))))
	# An officer has his pistol there.
	for side in ["", "_l"]:
		var left: bool = side == "_l"
		lib.add_animation("pwall" + side, _make(4.0, true, func(t: float) -> Dictionary:
			var p := _breathe(_at("act/to_cover", 99.0), t, 4.0)
			return _mix(_mirror(p) if left else p, _at("pistol/idle", fmod(t, _len("pistol/idle"))), _arms)))

	var err := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("saved ", OUT, " err=", err, " anims=", lib.get_animation_list())
	n.free()
	quit()


func _clip(name: String) -> Animation:
	if not _clips.has(name):
		var lib: AnimationLibrary = load("res://assets/anims/%s.res" % name.get_slice("/", 0))
		_clips[name] = lib.get_animation(name.get_slice("/", 1))
	return _clips[name]


func _len(name: String) -> float:
	return _clip(name).length


## A clip's pose at a time: {bone index: turn, PLACE: where the hips are}.
func _at(name: String, t: float) -> Dictionary:
	var a := _clip(name)
	var time := clampf(t, 0.0, a.length)
	var out := {}
	for tr in a.get_track_count():
		var i := _sk.find_bone(String(a.track_get_path(tr)).get_slice(":", 1))
		if i == -1:
			continue
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			out[i] = a.rotation_track_interpolate(tr, time)
		elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D and i == _pel:
			out[PLACE] = a.position_track_interpolate(tr, time)
	return out


## `a` with the bones in `which` taken from `b`.
func _mix(a: Dictionary, b: Dictionary, which: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for i in which:
		if b.has(i):
			out[i] = b[i]
	return out


## From pose a to pose b (w: 0 to 1).
func _blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for i: int in a:
		if i == PLACE:
			out[i] = (a[i] as Vector3).lerp(b.get(i, a[i]), w)
		else:
			out[i] = (a[i] as Quaternion).slerp(b.get(i, a[i]), w)
	return out


## A pose the other way round: what his left side does his right side does.
## (Each bone's turn away from its rest, seen in a mirror stood along the
## middle of him, goes to the bone across from it.)
func _mirror(p: Dictionary) -> Dictionary:
	var across := (_sk.get_bone_global_rest(_sk.find_bone(VB + "L_Thigh")).origin - _sk.get_bone_global_rest(_sk.find_bone(VB + "R_Thigh")).origin)
	across = (across * Vector3(1, 1, 0)).normalized()        # skeleton z is up
	var n := _sk.get_bone_count()
	var turn: Array[Quaternion] = []
	var glob: Array[Quaternion] = []
	for i in n:
		var up := _sk.get_bone_parent(i)
		var local: Quaternion = p.get(i, _sk.get_bone_rest(i).basis.get_rotation_quaternion())
		glob.append(((glob[up] * local) if up != -1 else local).normalized())
		turn.append(glob[i] * _sk.get_bone_global_rest(i).basis.get_rotation_quaternion().inverse())
	var out := {}
	var made: Array[Quaternion] = []
	for i in n:
		var nm := _sk.get_bone_name(i)
		var other := nm.replace("_L_", "_#_").replace("_R_", "_L_").replace("_#_", "_R_")
		var j := _sk.find_bone(other)
		var q := turn[j if j != -1 else i]
		var v := Vector3(q.x, q.y, q.z)
		v = across * (2.0 * v.dot(across)) - v
		var g := (Quaternion(v.x, v.y, v.z, q.w) * _sk.get_bone_global_rest(i).basis.get_rotation_quaternion()).normalized()
		made.append(g)
		var up := _sk.get_bone_parent(i)
		if p.has(i):
			out[i] = ((made[up].inverse() * g) if up != -1 else g).normalized()
	if p.has(PLACE):
		var rest := _sk.get_bone_global_rest(_pel).origin
		var d: Vector3 = (p[PLACE] as Vector3) - rest
		out[PLACE] = rest + d - across * (2.0 * d.dot(across))
	return out


## A held pose with a chest that goes in and out.
func _breathe(p: Dictionary, t: float, loop: float) -> Dictionary:
	var out := p.duplicate()
	var s := sin(t / loop * TAU)
	for e in [["Spine1", 0.7], ["Spine2", 0.9], ["Head1", -1.1]]:
		var i := _sk.find_bone(VB + String(e[0]))
		if out.has(i):
			out[i] = (out[i] as Quaternion) * Quaternion(Vector3(0, 0, 1), deg_to_rad(float(e[1]) * s))
	return out


## Bake what `pose` gives at each moment into a clip.
func _make(length: float, loop: bool, pose: Callable) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	var frames := maxi(1, roundi(length * FPS))
	for f in frames + 1:
		var t := minf(length, f / FPS)
		var p: Dictionary = pose.call(0.0 if loop and f == frames else t)
		for i: int in p:
			if not tracks.has(i):
				var is_pos: bool = i == PLACE
				var tr := a.add_track(Animation.TYPE_POSITION_3D if is_pos else Animation.TYPE_ROTATION_3D)
				a.track_set_path(tr, NodePath(".:" + _sk.get_bone_name(_pel if is_pos else i)))
				tracks[i] = tr
			if i == PLACE:
				a.position_track_insert_key(tracks[i], t, p[i])
			else:
				a.rotation_track_insert_key(tracks[i], t, p[i])
	return a
