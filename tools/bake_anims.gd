extends SceneTree
## Bakes Casper's animation FBX files (anim_src/, not in git: Mixamo files
## retargeted onto the clone's ValveBiped skeleton) into two animation
## libraries the game loads: assets/anims/hub.res and assets/anims/loco.res.
## Tracks are re-rooted to the Skeleton3D itself (".:Bone"), so they play on
## any of the clone models. Locomotion is made in-place (the battle moves the
## unit). Run: godot --headless --path . -s res://tools/bake_anims.gd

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
}


func _init() -> void:
	_bake(HUB, "res://assets/anims/hub.res", false)
	_bake(LOCO, "res://assets/anims/loco.res", true)
	quit()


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
