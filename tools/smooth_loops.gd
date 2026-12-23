extends SceneTree
## The clips a man walks and runs with in a battle, evened out (v0.150): the
## packs' keys had been thinned to straight lines, which showed as a tick in
## his head three times a step, and the pistol pack's loops stood still for one
## key where they close. Each is read over its own round, the still key is left
## out, and every bone is smoothed over a few hundredths of a second, round and
## round, so that the end runs into the beginning.
##   godot --headless --path . -s res://tools/smooth_loops.gd [-- dry]
## Once is enough: a clip done is marked with the meta "even".

const WHICH := {
	"loco": ["run_forward", "run_backward", "run_left", "run_right", "sprint_forward", "walk_forward", "walk_backward", "walk_left", "walk_right",
		"walk_crouching_forward", "walk_crouching_backward", "walk_crouching_left", "walk_crouching_right"],
	"pistol": ["run", "walk", "walk_back", "strafe"],
	"hurt": ["run", "walk", "walk_back"],
	"act": ["run", "walk"]}
const RATE := 120.0                          # what it is read at
const SOFT := {"leg": 0.013, "rest": 0.022}  # how far the evening out reaches (seconds, one sigma)
const LEGS := ["Thigh", "Calf", "Foot", "Toe"]


func _init() -> void:
	var dry := OS.get_cmdline_user_args().has("dry")
	for lib_name in WHICH:
		var path := "res://assets/anims/%s.res" % lib_name
		var lib: AnimationLibrary = load(path)
		for nm in WHICH[lib_name]:
			if not lib.has_animation(nm):
				print("no ", nm)
				continue
			var a: Animation = lib.get_animation(nm)
			if a.has_meta("even"):
				continue
			var out := _even(a, lib_name + "/" + nm)
			if not dry:
				lib.remove_animation(nm)
				lib.add_animation(nm, out)
		if not dry:
			print(lib_name, " saved: ", ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS))
	quit()


## How hard it jerks where a round of `length` closes, next to the rest of it.
func _seam(a: Animation, length: float) -> float:
	var step := 1.0 / 60.0
	var sum := 0.0
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D or "Finger" in String(a.track_get_path(t)):
			continue
		var q := []
		for k in [-2, -1, 0, 1, 2]:
			q.append(a.rotation_track_interpolate(t, fposmod(k * step, length)))
		for k in [1, 2, 3]:
			var v0 := _log((q[k] as Quaternion) * (q[k - 1] as Quaternion).inverse())
			var v1 := _log((q[k + 1] as Quaternion) * (q[k] as Quaternion).inverse())
			sum += (v1 - v0).length()
	return sum


func _log(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v := Vector3(q.x, q.y, q.z)
	var l := v.length()
	return v * 2.0 if l < 0.00001 else v / l * 2.0 * atan2(l, q.w)


func _even(a: Animation, nm: String) -> Animation:
	var length := a.length
	var was := _seam(a, length)
	for cut in [1.0 / 60.0, 1.0 / 30.0, 1.0 / 24.0]:
		var s := _seam(a, a.length - cut)
		if s < was * 0.7:
			length = a.length - cut
			was = s
	print("%-28s %.3f s -> %.3f   seam %.2f -> %.2f" % [nm, a.length, length, _seam(a, a.length), was])
	var m := roundi(length * RATE)
	var keys := roundi(length * (60.0 if length < 0.75 else 40.0))
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR
	for k in a.get_meta_list():
		out.set_meta(k, a.get_meta(k))
	out.set_meta("even", true)
	for t in a.get_track_count():
		var type := a.track_get_type(t)
		var path := a.track_get_path(t)
		if not type in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]:
			a.copy_track(t, out)
			continue
		var i := out.add_track(type)
		out.track_set_path(i, path)
		out.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
		if a.track_get_key_count(t) == 1:
			if type == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(i, 0.0, a.track_get_key_value(t, 0))
			else:
				out.position_track_insert_key(i, 0.0, a.track_get_key_value(t, 0))
			continue
		var leg := LEGS.any(func(l): return l in String(path))
		var sigma: float = SOFT.leg if leg else SOFT.rest
		if type == Animation.TYPE_POSITION_3D:
			sigma = SOFT.rest * 0.8
		var reach := ceili(sigma * RATE * 3.0)
		var raw := []
		for f in m:
			var at := length * f / m
			raw.append(a.rotation_track_interpolate(t, at) if type == Animation.TYPE_ROTATION_3D else a.position_track_interpolate(t, at))
		for k in keys + 1:
			var mid := float(k) / keys * m
			var whole := 0.0
			var sum_q := Quaternion(0, 0, 0, 0)
			var sum_p := Vector3.ZERO
			var near: Variant = raw[posmod(roundi(mid), m)]
			for d in range(-reach, reach + 1):
				var f := roundi(mid) + d
				var w := exp(-0.5 * pow((f - mid) / (sigma * RATE), 2.0))
				whole += w
				if type == Animation.TYPE_ROTATION_3D:
					var q: Quaternion = raw[posmod(f, m)]
					sum_q += q * (w if q.dot(near) >= 0.0 else -w)
				else:
					sum_p += raw[posmod(f, m)] * w
			if type == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(i, length * k / keys, sum_q.normalized())
			else:
				out.position_track_insert_key(i, length * k / keys, sum_p / whole)
	return out
