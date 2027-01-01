extends SceneTree
## Bakes the animation FBX files (anim_src/, not in git: Mixamo files
## retargeted onto the clone's ValveBiped skeleton) into two animation
## libraries the game loads: assets/anims/hub.res and assets/anims/loco.res.
## Tracks are re-rooted to the Skeleton3D itself (".:Bone"), so they play on
## any of the clone models. Locomotion is made in-place (the battle moves the
## unit). Run: godot --headless --path . -s res://tools/bake_anims.gd
##
## The droids play the Lite Rifle Pack (anim_src/lite/), made on the same clone
## skeleton and retargeted here onto each droid's own skeleton
## (assets/models/droid_b1.fbx, droid_b2.fbx): both are ValveBiped, but a
## droid's bones can point another way at rest (the B2's upper arms do), so
## every frame keeps each bone's world turn away from its rest, not its raw
## local rotation. The rest that counts is the clone MODEL's (the clip files
## carry another one, arms 50 degrees off). Writes assets/anims/droid_b1.res
## and droid_b2.res.

const HUB := {
	"unarmed_idle": ["hub/unarmed_idle", true], "rifle_idle": ["hub/rifle_idle", true], "bored": ["hub/bored", true],
	"leaning": ["hub/leaning", true], "standing": ["hub/standing_pose", true], "sitting_idle": ["hub/sitting_idle", true],
	"sitting_talking": ["hub/sitting_talking", true],
}
const LOCO := {
	"idle": ["loco/idle", true], "idle_aiming": ["loco/idle_aiming", true], "idle_crouching": ["loco/idle_crouching", true],
	"idle_crouching_aiming": ["loco/idle_crouching_aiming", true], "walk_forward": ["loco/walk_forward", true],
	"run_forward": ["loco/run_forward", true], "sprint_forward": ["loco/sprint_forward", true],
	"walk_crouching_forward": ["loco/walk_crouching_forward", true], "turn_90_left": ["loco/turn_90_left", false],
	"turn_90_right": ["loco/turn_90_right", false],
	"death_front": ["loco/death_from_the_front", false], "death_back": ["loco/death_from_the_back", false],
	"death_right": ["loco/death_from_right", false], "death_front_head": ["loco/death_from_front_headshot", false],
	"death_back_head": ["loco/death_from_back_headshot", false], "death_crouching": ["loco/death_crouching_headshot_front", false],
	# Every way he can step while he faces a foe.
	"run_backward": ["loco/run_backward", true], "run_left": ["loco/run_left", true], "run_right": ["loco/run_right", true],
	"walk_backward": ["loco/walk_backward", true], "walk_left": ["loco/walk_left", true], "walk_right": ["loco/walk_right", true],
	"walk_crouching_backward": ["loco/walk_crouching_backward", true], "walk_crouching_left": ["loco/walk_crouching_left", true],
	"walk_crouching_right": ["loco/walk_crouching_right", true],
	"crouching_turn_90_left": ["loco/crouching_turn_90_left", false], "crouching_turn_90_right": ["loco/crouching_turn_90_right", false],
	"jump_up": ["loco/jump_up", false], "jump_loop": ["loco/jump_loop", true], "jump_down": ["loco/jump_down", false],
}

const DROID := {
	"idle": ["lite/idle", true], "idle_aiming": ["lite/idle_aiming", true], "idle_crouching": ["lite/idle_crouching", true],
	"run_forward": ["lite/run_forward", true], "run_backward": ["lite/run_backward", true],
	"run_left": ["lite/run_left", true], "run_right": ["lite/run_right", true],
	"turn_90_left": ["lite/turn_90_left", false], "turn_90_right": ["lite/turn_90_right", false],
	"death_front_head": ["lite/death_from_front_headshot", false],
	# The clones' own pack is on the same skeleton.
	"idle_crouching_aiming": ["loco/idle_crouching_aiming", true], "walk_forward": ["loco/walk_forward", true],
	"walk_left": ["loco/walk_left", true], "walk_right": ["loco/walk_right", true], "walk_backward": ["loco/walk_backward", true],
	"death_front": ["loco/death_from_the_front", false], "death_back": ["loco/death_from_the_back", false],
}
## The mess hall's cook: a B1 with no rifle in his hands, on the clips the
## clones already have ("<library>:<clip>" in assets/anims).
## Run: ... -s res://tools/bake_anims.gd -- cook
const COOK := {
	"idle": ["hub:unarmed_idle", true], "bored": ["hub:bored", true],
	"walk": ["act:walk", true], "look": ["melee:look", true],
	"shake": ["gest:shake", false], "sigh": ["gest:sigh", false], "dismissing": ["gest:dismissing", false],
	"nod": ["gest:nod", false],
}
## A tactical droid with no blaster in his hands (the story's), as the cook's.
## Run: ... -s res://tools/bake_anims.gd -- officer
const OFFICER := {
	"stand": ["hub:standing", true], "shake": ["gest:shake", false], "forward": ["gest:hands_forward", false],
	"walk": ["walk:officer", true],
}
## How a B1 walks when nobody shoots at it: upright, on the clones' own walks
## (tools/bake_walks.gd). Run: ... -s res://tools/bake_anims.gd -- walks
const WALKS := {
	"officer": ["walk:officer", true], "stiff": ["walk:stiff", true], "slouch": ["walk:slouch", true], "march": ["walk:march", true],
}
## A commando droid with a vibrosword (the boarding fights'), beside the clips it
## has already. Run: ... -s res://tools/bake_anims.gd -- blade
const BLADE := {
	"idle": ["melee:idle", true], "run": ["melee:run", true], "walk": ["melee:walk", true],
	"swing": ["melee:swing", false], "chop": ["melee:chop", false], "backhand": ["melee:backhand", false],
	"leap": ["melee:leap", false], "block": ["melee:block", false], "cry": ["melee:battlecry", false],
	"react_left": ["melee:react_left", false], "react_right": ["melee:react_right", false], "react_gut": ["melee:react_gut", false],
	"kick": ["melee:kick2", false],
}
## A droid throws something with its left hand, its blaster in the right one: the
## clones' throw, the other way round. Run: ... -s res://tools/bake_anims.gd -- throw
const THROW := {"throw": ["fight:throw", false]}
## A B2 has its blasters in its arms and nothing to hold: it stands and walks
## upright, its arms hanging. The steps it has no other clip for keep the rifle
## pack's legs, with its own back and arms on them: [legs, the rest]. "stalk" is
## its slow walk, 1.5 m/s. Run: ... -s res://tools/bake_anims.gd -- b2
const B2 := {
	"stand": ["hub:unarmed_idle", true], "stalk": ["walk:stiff", true], "legs": ["stride:stern", true], "jog": ["run:stiff", true],
}
const B2_MIX := {
	"idle": ["stand", "stand"], "idle_aiming": ["stand", "stand"], "walk_forward": ["legs", "stalk"], "run_forward": ["run_forward", "jog"],
	"idle_crouching": ["idle_crouching", "stand"], "idle_crouching_aiming": ["idle_crouching_aiming", "stand"],
	"turn_90_left": ["turn_90_left", "stand"], "turn_90_right": ["turn_90_right", "stand"],
	"walk_backward": ["walk_backward", "stalk"], "walk_left": ["walk_left", "stand"], "walk_right": ["walk_right", "stand"],
	"run_backward": ["run_backward", "jog"], "run_left": ["run_left", "stand"], "run_right": ["run_right", "stand"],
}
## How it gets round somebody with the sword up: the legs of its own steps
## under the rest of its idle.
const ROUND := {"step_left": "walk_left", "step_right": "walk_right", "step_back": "walk_backward"}
const LEGS := ["Pelvis", "Thigh", "Calf", "Foot", "Toe"]
const AHEAD := Vector3(0, -1, 0)          # (in the skeleton's own space)
const CLONE_MODEL := "res://assets/models/clone_unassigned.fbx"
const DROID_MODELS := {"droid_b1": "res://assets/models/droid_b1.fbx", "droid_b2": "res://assets/models/droid_b2.fbx"}
const FPS := 30.0


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only.has("clones"):
		_bake(HUB, "res://assets/anims/hub.res", false)
		_bake(LOCO, "res://assets/anims/loco.res", true)
	if only.is_empty() or only.has("droids"):
		for key in DROID_MODELS:
			_bake_droid(DROID_MODELS[key], "res://assets/anims/%s.res" % key)
	if only.is_empty() or only.has("droids") or only.has("b2"):
		_bake_b2("res://assets/anims/droid_b2.res")
	if only.is_empty() or only.has("cook"):
		_bake_droid(DROID_MODELS.droid_b1, "res://assets/anims/droid_cook.res", COOK)
	if only.is_empty() or only.has("officer"):
		_bake_droid("res://assets/models/droid_tactical.glb", "res://assets/anims/droid_officer.res", OFFICER)
	if only.is_empty() or only.has("walks"):
		_bake_droid(DROID_MODELS.droid_b1, "res://assets/anims/droid_walks.res", WALKS)
	if only.is_empty() or only.has("blade"):
		_bake_droid("res://assets/models/droid_commando.glb", "res://assets/anims/droid_blade.res", BLADE)
		_steps_round("res://assets/anims/droid_blade.res", "res://assets/anims/droid_commando.res")
	if only.is_empty() or only.has("throw"):
		_bake_droid(DROID_MODELS.droid_b1, "res://assets/anims/throw_b1.res", THROW, true)
		_bake_droid("res://assets/models/droid_commando.glb", "res://assets/anims/throw_commando.res", THROW, true)
		_bake_droid("res://assets/models/droid_tactical.glb", "res://assets/anims/throw_tactical.res", THROW, true)
	quit()


func _steps_round(path: String, from: String) -> void:
	var lib: AnimationLibrary = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var steps: AnimationLibrary = load(from)
	var idle := lib.get_animation("idle")
	for clip: String in ROUND:
		var a: Animation = steps.get_animation(ROUND[clip]).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var bone := String(a.track_get_path(i).get_concatenated_subnames())
			if LEGS.any(func(l: String) -> bool: return bone.contains(l)):
				continue
			a.remove_track(i)
		for i in idle.get_track_count():
			var bone := String(idle.track_get_path(i).get_concatenated_subnames())
			if idle.track_get_type(i) != Animation.TYPE_ROTATION_3D or LEGS.any(func(l: String) -> bool: return bone.contains(l)):
				continue
			# (one round of the steps takes one breath of the idle)
			var n := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(n, idle.track_get_path(i))
			for k in 13:
				a.rotation_track_insert_key(n, a.length * k / 12.0, idle.rotation_track_interpolate(i, idle.length * k / 12.0))
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(clip, a)
	ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS)


func _bake_b2(path: String) -> void:
	var own := _bake_droid(DROID_MODELS.droid_b2, "", B2)
	var lib: AnimationLibrary = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE).duplicate(true)
	var model: Node = (load(DROID_MODELS.droid_b2) as PackedScene).instantiate()
	var sk := _skeleton(model)
	var mixed := {"stalk": own.get_animation("stalk")}
	for clip: String in B2_MIX:
		var from := B2_MIX[clip].map(func(n: String) -> Animation: return own.get_animation(n) if own.has_animation(n) else lib.get_animation(n)) as Array
		mixed[clip] = from[0] if from[0] == from[1] else _legs_under(sk, from[0], from[1])
	for clip: String in mixed:
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		lib.add_animation(clip, (mixed[clip] as Animation).duplicate(true))
	model.free()
	print("saved ", path, " err=", ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS), " anims=", lib.get_animation_list().size())


## One clip's hips and legs under another one's back and arms. A swing of the
## arms takes one round of the steps, each arm against its own leg.
static func _legs_under(sk: Skeleton3D, legs: Animation, top: Animation) -> Animation:
	var out := legs.duplicate(true) as Animation
	for i in range(out.get_track_count() - 1, -1, -1):
		if not LEGS.any(func(l: String) -> bool: return String(out.track_get_path(i)).contains(l)):
			out.remove_track(i)
	var walks := top.length < 2.0
	var late := _left_ahead(sk, top) - _left_ahead(sk, legs) if walks else 0.0
	var hips := sk.find_bone("ValveBiped.Bip01_Pelvis")
	var n := maxi(1, roundi(legs.length * FPS))
	for i in top.get_track_count():
		var bone := String(top.track_get_path(i).get_concatenated_subnames())
		if top.track_get_type(i) != Animation.TYPE_ROTATION_3D or LEGS.any(func(l: String) -> bool: return bone.contains(l)):
			continue
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, top.track_get_path(i))
		for f in n + 1:
			var at := legs.length * f / n
			var there := fposmod(f / float(n) + late, 1.0) * top.length if walks else minf(at, top.length)
			var q := top.rotation_track_interpolate(i, there)
			if sk.get_bone_parent(sk.find_bone(bone)) == hips:
				# (whichever way its hips turn, its back stays as it was)
				q = _pelvis(sk, legs, at).inverse() * _pelvis(sk, top, there) * q
			out.rotation_track_insert_key(t, at, q.normalized())
	return out


static func _pelvis(sk: Skeleton3D, a: Animation, at: float) -> Quaternion:
	return a.rotation_track_interpolate(a.find_track(NodePath(".:ValveBiped.Bip01_Pelvis"), Animation.TYPE_ROTATION_3D), at)


## When its left foot is furthest ahead of the right one (0 to 1).
static func _left_ahead(sk: Skeleton3D, a: Animation) -> float:
	var best := -INF
	var when := 0.0
	for f in 40:
		var x := {}
		for s in ["L", "R"]:
			var at := Transform3D(Basis(_pelvis(sk, a, a.length * f / 40.0)), Vector3.ZERO)
			for b in ["Thigh", "Calf", "Foot"]:
				var bone := "ValveBiped.Bip01_%s_%s" % [s, b]
				var rest := sk.get_bone_rest(sk.find_bone(bone))
				at *= Transform3D(Basis(a.rotation_track_interpolate(a.find_track(NodePath(".:" + bone), Animation.TYPE_ROTATION_3D), a.length * f / 40.0)), rest.origin)
			x[s] = at.origin
		var ahead := (x.L as Vector3 - x.R as Vector3).dot(AHEAD)
		if ahead > best:
			best = ahead
			when = f / 40.0
	return when


static func _skeleton(n: Node) -> Skeleton3D:
	var found := n.find_children("*", "Skeleton3D", true, false)
	return found[0] if not found.is_empty() else null


## Each bone's rest turn in skeleton space.
static func _global_rests(sk: Skeleton3D) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for i in sk.get_bone_count():
		out.append(sk.get_bone_global_rest(i).basis.get_rotation_quaternion())
	return out


## A clip to bake from: a file under anim_src/, or "<library>:<clip>" for one
## already in assets/anims.
func _source(what: String) -> Animation:
	if what.contains(":"):
		var from := load("res://assets/anims/%s.res" % what.get_slice(":", 0)) as AnimationLibrary
		return from.get_animation(what.get_slice(":", 1)) if from != null and from.has_animation(what.get_slice(":", 1)) else null
	var ps := load("res://anim_src/%s.fbx" % what) as PackedScene
	if ps == null:
		return null
	var n: Node = ps.instantiate()
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var a: Animation = ap.get_animation(ap.get_animation_list()[0])
	n.free()
	return a


## The bone on his other side.
static func _other_side(sk: Skeleton3D, i: int) -> int:
	var nm := sk.get_bone_name(i)
	var to := nm.replace("_L_", "_R_") if nm.contains("_L_") else nm.replace("_R_", "_L_")
	var o := sk.find_bone(to)
	return o if o != -1 else i


## mirrored: left for right.
func _bake_droid(model_path: String, out: String, clips := DROID, mirrored := false) -> AnimationLibrary:
	var model: Node = (load(model_path) as PackedScene).instantiate()
	var tsk := _skeleton(model)
	var t_rest := _global_rests(tsk)
	var clone: Node = (load(CLONE_MODEL) as PackedScene).instantiate()
	var ssk := _skeleton(clone)
	var s_rest := _global_rests(ssk)
	var across := (ssk.get_bone_global_rest(ssk.find_bone("ValveBiped.Bip01_L_UpperArm")).origin - ssk.get_bone_global_rest(ssk.find_bone("ValveBiped.Bip01_R_UpperArm")).origin).normalized()
	var lib := AnimationLibrary.new()
	for key in clips:
		var a := _source(String(clips[key][0]))
		if a == null:
			push_error("missing " + String(clips[key][0]))
			continue
		var rot_track := {}
		var pelvis_pos := -1
		for t in a.get_track_count():
			var bone := String(a.track_get_path(t)).get_slice(":", 1)
			var bi := ssk.find_bone(bone)
			if bi == -1:
				continue
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				rot_track[bi] = t
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and bone.ends_with("Pelvis"):
				pelvis_pos = t
		var b := Animation.new()
		b.length = a.length
		b.loop_mode = Animation.LOOP_LINEAR if clips[key][1] else Animation.LOOP_NONE
		# Target bone -> source bone (same ValveBiped names).
		var map := {}
		for i in tsk.get_bone_count():
			var si := ssk.find_bone(tsk.get_bone_name(i))
			if si != -1:
				map[i] = si
		var tracks := {}
		for i in map:
			if rot_track.has(map[i]):
				var tr := b.add_track(Animation.TYPE_ROTATION_3D)
				b.track_set_path(tr, NodePath(".:" + tsk.get_bone_name(i)))
				tracks[i] = tr
		var frames := maxi(1, int(round(a.length * FPS)))
		var s_glob: Array[Quaternion] = []
		var t_glob: Array[Quaternion] = []
		s_glob.resize(ssk.get_bone_count())
		t_glob.resize(tsk.get_bone_count())
		for f in frames + 1:
			var time := minf(a.length, f / FPS)
			# The source pose, in skeleton space (bones come parent first).
			for si in ssk.get_bone_count():
				var local: Quaternion = a.rotation_track_interpolate(rot_track[si], time) if rot_track.has(si) else ssk.get_bone_rest(si).basis.get_rotation_quaternion()
				var sp := ssk.get_bone_parent(si)
				s_glob[si] = (s_glob[sp] * local) if sp != -1 else local
			for ti in tsk.get_bone_count():
				var tp := tsk.get_bone_parent(ti)
				var g: Quaternion
				if map.has(ti):
					var si: int = _other_side(ssk, map[ti]) if mirrored else map[ti]
					var turn := s_glob[si] * s_rest[si].inverse()
					if mirrored:
						var v := Vector3(turn.x, turn.y, turn.z)
						v = across * 2.0 * v.dot(across) - v
						turn = Quaternion(v.x, v.y, v.z, turn.w)
					g = turn * t_rest[ti]
				else:
					g = (t_glob[tp] if tp != -1 else Quaternion.IDENTITY) * tsk.get_bone_rest(ti).basis.get_rotation_quaternion()
				t_glob[ti] = g.normalized()
				if tracks.has(ti):
					var local_t := ((t_glob[tp].inverse() if tp != -1 else Quaternion.IDENTITY) * t_glob[ti]).normalized()
					b.rotation_track_insert_key(tracks[ti], time, local_t)
		if pelvis_pos != -1:
			var sp_i := ssk.find_bone("ValveBiped.Bip01_Pelvis")
			var tp_i := tsk.find_bone("ValveBiped.Bip01_Pelvis")
			var s0 := ssk.get_bone_rest(sp_i).origin
			var t0 := tsk.get_bone_rest(tp_i).origin
			var k := t0.z / s0.z if absf(s0.z) > 0.000001 else 1.0
			var tr := b.add_track(Animation.TYPE_POSITION_3D)
			b.track_set_path(tr, NodePath(".:" + tsk.get_bone_name(tp_i)))
			var first: Vector3 = a.position_track_interpolate(pelvis_pos, 0.0)
			for f in frames + 1:
				var time := minf(a.length, f / FPS)
				var v: Vector3 = a.position_track_interpolate(pelvis_pos, time)
				if not key.begins_with("death"):
					v = Vector3(first.x, first.y, v.z)   # in place (skeleton z is up): keep the bob
				b.position_track_insert_key(tr, time, t0 + (v - s0) * k)
		lib.add_animation(key, b)
	model.free()
	clone.free()
	if out != "":
		var err := ResourceSaver.save(lib, out, ResourceSaver.FLAG_COMPRESS)
		print("saved ", out, " err=", err, " anims=", lib.get_animation_list().size())
	return lib


func _bake(list: Dictionary, out: String, in_place: bool) -> void:
	var lib := AnimationLibrary.new()
	for key in list:
		var src: String = "res://anim_src/%s.fbx" % list[key][0]
		var ps: PackedScene = load(src)
		if ps == null:
			push_error("missing " + src)
			continue
		var n: Node = ps.instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		for t in a.get_track_count():
			var p := String(a.track_get_path(t))
			a.track_set_path(t, NodePath(".:" + p.get_slice(":", 1)))
			if in_place and a.track_get_type(t) == Animation.TYPE_POSITION_3D and p.ends_with("Pelvis") and not key.begins_with("death"):
				var first: Vector3 = a.track_get_key_value(t, 0)
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, first.y, v.z))   # skeleton z is up: keep the bob
		a.loop_mode = Animation.LOOP_LINEAR if list[key][1] else Animation.LOOP_NONE
		lib.add_animation(key, a)
		n.free()
	var err := ResourceSaver.save(lib, out, ResourceSaver.FLAG_COMPRESS)
	print("saved ", out, " err=", err, " anims=", lib.get_animation_list().size())
