extends SceneTree
## A man who fires as he runs, his rifle up at his cheek: "run/fire_gun", beside
## the other runs in assets/anims/run.res. The upper half hardly moves, all of
## the running is below the belt, so that he can aim.
##
##   godot --headless --path . -s tools/bake_run_fire.gd
##
## tools/run_fire.json holds it as waves over one round (two steps), for each
## bone how it is turned on average and then [x, y, z] of a turn on top of that:
## a fixed part, and a cosine and a sine for one swing a round, for two, and so
## on. `hips` is the same for where his hips are. `feet`: when his left boot is
## down and off the ground, and his right one (0 to 1). `aim`: which way the
## rifle points on average (his own space, he faces +Z). `held`: how the rifle is
## turned in his right hand (that bone's own space). `fore`: where his left hand is
## on it, metres from the grip, and how that is turned (the rifle's space).
## tools/bake_free.gd puts it back after it has baked the other runs.

const FROM := "res://tools/run_fire.json"
const LIB := "res://assets/anims/run.res"
const NAME := "fire_gun"
const FPS := 60.0
const VB := "ValveBiped.Bip01_"


func _init() -> void:
	var lib: AnimationLibrary = ResourceLoader.load(LIB, "", ResourceLoader.CACHE_MODE_IGNORE)
	put_in(lib)
	var err := ResourceSaver.save(lib, LIB, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s, %d clips" % [LIB, error_string(err), lib.get_animation_list().size()])
	quit()


static func put_in(lib: AnimationLibrary) -> void:
	if lib.has_animation(NAME):
		lib.remove_animation(NAME)
	var a := clip()
	lib.add_animation(NAME, a)
	print("run/%s %.3f s  %.2f m/s" % [NAME, a.length, a.get_meta("speed")])


static func clip() -> Animation:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM))
	var a := Animation.new()
	a.length = d.secs
	a.loop_mode = Animation.LOOP_LINEAR
	a.step = 1.0 / FPS
	var n := roundi(a.length * FPS)
	for bone: String in d.bones:
		var e: Array = d.bones[bone]
		var q := Quaternion(e[0][0], e[0][1], e[0][2], e[0][3]).normalized()
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(".:" + VB + bone))
		if e.size() == 1:
			a.rotation_track_insert_key(t, 0.0, q)
			continue
		for j in n + 1:
			var v := _at(e[1], float(j % n) / n)
			var by := Quaternion(v.normalized(), v.length()) if v.length() > 0.00001 else Quaternion.IDENTITY
			a.rotation_track_insert_key(t, a.length * j / n, (q * by).normalized())
	var p := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(p, NodePath(".:" + VB + "Pelvis"))
	for j in n + 1:
		a.position_track_insert_key(p, a.length * j / n, _at(d.hips, float(j % n) / n))
	a.set_meta("speed", float(d.speed))
	a.set_meta("feet", PackedFloat32Array(d.feet))
	a.set_meta("aim", Vector3(d.aim[0], d.aim[1], d.aim[2]).normalized())
	a.set_meta("fore", Transform3D(Basis(Quaternion(d.fore[1][0], d.fore[1][1], d.fore[1][2], d.fore[1][3]).normalized()), Vector3(d.fore[0][0], d.fore[0][1], d.fore[0][2])))
	a.set_meta("held", Quaternion(d.held[0], d.held[1], d.held[2], d.held[3]).normalized())
	return a


## Where the waves are at `u` (0 to 1).
static func _at(waves: Array, u: float) -> Vector3:
	var out := Vector3(waves[0][0], waves[0][1], waves[0][2])
	for k in range(1, waves.size()):
		var w := TAU * ((k + 1) / 2) * u
		out += Vector3(waves[k][0], waves[k][1], waves[k][2]) * (cos(w) if k % 2 == 1 else sin(w))
	return out
