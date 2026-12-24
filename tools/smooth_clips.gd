extends SceneTree
## Takes the jolts out of clips that are in the game already, and turns knees
## that bend the wrong way round to the front. Casper, Dec 24: "check all these
## animations to see if they're smooth, bones and joints bend right".
##
##  - a bone that changes its speed by more in one frame than a man can is
##    evened out over the few frames round it. The rest of the clip stays as it
##    was, to the last bit.
##  - a knee that goes back the other way in the recording bends forward by as
##    much: his boot stays where it was, and so does his hip.
##
## Run it again after tools/bake_free.gd has made a library anew:
##   godot --headless --path . -s res://tools/smooth_clips.gd -- life/laughing life/datapad ...
## ("life" alone: all of that library; -n in front: only say what it would do;
## -s2: let twice as much pass, for runs: a boot that lands does stop at once;
## -c: and draw a curve through the keys, not straight lines from one to the
## next. The keys go at even distances for that: the baker leaves out those of
## a bone that keeps still for a moment, and over a long gap next to a short one
## the curve swings right out, half round a shoulder at worst.)

## -m0.6: he does only 0.6 of what the recording's man did with his back and his
## head (life/laughing: he doubles over, his face at his knees), and doesn't
## shake his head about faster than anybody's neck likes.

const BIP := "ValveBiped.Bip01_"
const LIMBS := ["Forearm", "Hand", "Finger", "Calf", "Foot", "Toe"]
const LIMB := 7.0           # radians a second that a limb's speed may change by in one 60th of a second ...
const TRUNK := 3.5          # ... and his back, his head, his upper arms and thighs
const ROUNDS := 40
const OPEN := 2.5           # degrees a knee is never straighter than, where it had to be turned round
const BACK := -4.0          # degrees: from here on it's one that goes the wrong way

var _sk: Skeleton3D
var _pass := 1.0
var _curve := false
var _much := 1.0


func _init() -> void:
	var dry := false
	var by := {}
	for a in OS.get_cmdline_user_args():
		if a == "-n":
			dry = true
			continue
		if a == "-c":
			_curve = true
			continue
		if a.begins_with("-m"):
			_much = float(a.trim_prefix("-m"))
			continue
		if a.begins_with("-s"):
			_pass = float(a.trim_prefix("-s"))
			continue
		var lib := a.get_slice("/", 0)
		if not by.has(lib):
			by[lib] = []
		if "/" in a:
			by[lib].append(a.get_slice("/", 1))
	var scene: Node = (load("res://assets/models/clone_deluxe.glb") as PackedScene).instantiate() if ResourceLoader.exists("res://assets/models/clone_deluxe.glb") else null
	if scene == null:
		scene = _any_clone()
	_sk = scene.find_children("*", "Skeleton3D", true, false)[0]
	for lib in by:
		var path := "res://assets/anims/%s.res" % lib
		var l: AnimationLibrary = load(path)
		var changed := false
		for c in l.get_animation_list():
			if not by[lib].is_empty() and not String(c) in by[lib]:
				continue
			var a := l.get_animation(c)
			if _curve:
				changed = true
				_even(a)
			if _much < 1.0:
				changed = true
				_less(a)
			var knees := _knees(a)
			var bones := _smooth(a)
			if knees > 0 or bones > 0:
				changed = true
				print("%s/%s: %d frames of a knee, %d keys evened out" % [lib, c, knees, bones])
		if changed and not dry:
			print("saved ", path, " ", ResourceSaver.save(l, path, ResourceSaver.FLAG_COMPRESS))
	scene.free()
	quit()


## A curve through every bone's keys, with as far from each key to the next.
func _even(a: Animation) -> void:
	# (how far apart they were made: what most of them are)
	var gaps := {}
	for t in a.get_track_count():
		for k in range(1, a.track_get_key_count(t)):
			var g := roundi((a.track_get_key_time(t, k) - a.track_get_key_time(t, k - 1)) * 1000.0)
			gaps[g] = int(gaps.get(g, 0)) + 1
	var most := 33
	for g in gaps:
		if int(gaps[g]) > int(gaps.get(most, 0)):
			most = g
	var n := maxi(roundi(a.length * 1000.0 / most), 1)
	var round_ := a.loop_mode == Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var turns := a.track_get_type(t) == Animation.TYPE_ROTATION_3D
		if not turns and a.track_get_type(t) != Animation.TYPE_POSITION_3D or "Finger" in String(a.track_get_path(t)):
			continue
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		var now := []
		var still := true
		for k in n + 1:
			var at := a.length * k / n
			now.append(a.rotation_track_interpolate(t, at) if turns else a.position_track_interpolate(t, at))
			if turns:
				still = still and absf((now[0] as Quaternion).dot(now[k])) > 0.9999999
			else:
				still = still and (now[0] as Vector3).distance_to(now[k]) < 0.0001
		while a.track_get_key_count(t) > 0:
			a.track_remove_key(t, 0)
		if still:
			a.track_insert_key(t, 0.0, now[0])
			continue
		# (round and round: after the last one comes the first again)
		for k in n if round_ else n + 1:
			a.track_insert_key(t, a.length * k / n, now[k])
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)


const SHAKES := 4            # frames either side that his head's own way is evened out over

func _less(a: Animation) -> void:
	for b in ["Spine", "Spine1", "Spine2", "Spine4", "Neck1", "Head1"]:
		var t := _track(a, b)
		if t == -1:
			continue
		var n := a.track_get_key_count(t)
		var q: Array[Quaternion] = []
		for k in n:
			q.append(a.track_get_key_value(t, k))
		for k in n:
			var x := q[k]
			if b in ["Neck1", "Head1"]:
				# (none of it at both ends: those are the way he stands)
				var sum := Vector4.ZERO
				for d in range(-SHAKES, SHAKES + 1):
					var p := q[clampi(k + d, 0, n - 1)]
					p = -p if p.dot(q[k]) < 0.0 else p
					sum += Vector4(p.x, p.y, p.z, p.w) * exp(-2.0 * d * d / float(SHAKES * SHAKES))
				sum = sum.normalized()
				x = Quaternion(sum.x, sum.y, sum.z, sum.w)
			a.track_set_key_value(t, k, q[0].slerp(x, _much).normalized())


func _any_clone() -> Node:
	for f in DirAccess.get_files_at("res://assets/models"):
		if f.get_extension() == "glb":
			var s: Node = (load("res://assets/models/" + f) as PackedScene).instantiate()
			var all := s.find_children("*", "Skeleton3D", true, false)
			if not all.is_empty() and (all[0] as Skeleton3D).find_bone(BIP + "L_Calf") != -1:
				return s
			s.free()
	return null


func _track(a: Animation, bone: String) -> int:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).get_slice(":", 1) == BIP + bone:
			return t
	return -1


# ---------------------------------------------------------------- knees

func _knees(a: Animation) -> int:
	var done := 0
	var sides := (_sk.get_bone_global_rest(_sk.find_bone(BIP + "L_Thigh")).origin - _sk.get_bone_global_rest(_sk.find_bone(BIP + "R_Thigh")).origin).normalized()
	for s in ["L", "R"]:
		var tt := _track(a, s + "_Thigh")
		var tc := _track(a, s + "_Calf")
		var tf := _track(a, s + "_Foot")
		if tt == -1 or tc == -1 or tf == -1:
			continue
		var thigh := _sk.find_bone(BIP + s + "_Thigh")
		var axis := (_sk.get_bone_global_rest(thigh).basis.orthonormalized().inverse() * sides).normalized()
		var shin := _sk.get_bone_rest(_sk.find_bone(BIP + s + "_Calf")).origin
		var ankle := _sk.get_bone_rest(_sk.find_bone(BIP + s + "_Foot")).origin
		var n := a.track_get_key_count(tc)
		var least := 0.0
		for k in n:
			least = minf(least, _bend(axis, shin, a.track_get_key_value(tc, k) * ankle))
		if least > BACK:
			continue
		var new := []
		for k in n:
			var at := a.track_get_key_time(tc, k)
			var qt := a.rotation_track_interpolate(tt, at)
			var qc := a.rotation_track_interpolate(tc, at)
			var qf := a.rotation_track_interpolate(tf, at)
			var b := _bend(axis, shin, qc * ankle)
			var to := sqrt(b * b + OPEN * OPEN)
			var c2 := Quaternion(axis, deg_to_rad(to - b)) * qc
			var was := shin + qc * ankle
			var is_ := shin + c2 * ankle
			var turn := (is_ - axis * axis.dot(is_)).signed_angle_to(was - axis * axis.dot(was), axis)
			var t2 := qt * Quaternion(axis, turn)
			new.append([at, t2.normalized(), c2.normalized(), ((t2 * c2).inverse() * (qt * qc * qf)).normalized()])
			if b < 0.0:
				done += 1
		for e in [[tt, 1], [tc, 2], [tf, 3]]:
			for k in range(a.track_get_key_count(e[0]) - 1, -1, -1):
				a.track_remove_key(e[0], k)
			var before := Quaternion.IDENTITY
			for x in new:
				var q: Quaternion = x[e[1]]
				if before.dot(q) < 0.0:
					q = -q
				before = q
				a.rotation_track_insert_key(e[0], x[0], q)
	return done


static func _bend(axis: Vector3, shin: Vector3, ankle: Vector3) -> float:
	return rad_to_deg((shin - axis * axis.dot(shin)).signed_angle_to(ankle - axis * axis.dot(ankle), axis))


# ---------------------------------------------------------------- jolts

func _smooth(a: Animation) -> int:
	var all := 0
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var n := a.track_get_key_count(t)
		if n < 6:
			continue
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		var most := (LIMB if LIMBS.any(func(k): return k in bone) else TRUNK) * _pass
		var loop := a.loop_mode != Animation.LOOP_NONE
		# (the last key of a loop is its first one over again)
		var seam: bool = loop and absf((a.track_get_key_value(t, 0) as Quaternion).dot(a.track_get_key_value(t, n - 1))) > 0.99999
		var m := n - 1 if seam else n
		var q: Array[Quaternion] = []
		for k in m:
			q.append(a.track_get_key_value(t, k))
		var step := a.track_get_key_time(t, 1) - a.track_get_key_time(t, 0)
		var hit := {}
		for r in ROUNDS:
			var w := PackedFloat32Array()
			w.resize(m)
			var any := false
			for k in m:
				if not loop and (k == 0 or k == m - 1):
					continue
				var p := q[posmod(k - 1, m)]
				var x := q[posmod(k + 1, m)]
				# how much its speed changes here (the game draws straight on from key to key)
				var jolt := (_turn(q[k], x) - _turn(p, q[k])).length() / step
				if jolt > most:
					any = true
					var much := clampf(jolt / most - 1.0, 0.15, 1.0)
					for d in range(-2, 3):
						var i := k + d
						if loop:
							i = posmod(i, m)
						elif i <= 0 or i >= m - 1:
							continue
						w[i] = maxf(w[i], much * (1.0 - absf(d) / 3.0))
			if not any:
				break
			var was := q.duplicate()
			for k in m:
				if w[k] <= 0.0:
					continue
				hit[k] = true
				var mid: Quaternion = (was[posmod(k - 1, m)] as Quaternion).slerp(was[posmod(k + 1, m)], 0.5)
				q[k] = (was[k] as Quaternion).slerp(mid, 0.6 * w[k]).normalized()
		if hit.is_empty():
			continue
		all += hit.size()
		for k in m:
			if hit.has(k):
				a.track_set_key_value(t, k, q[k])
		if seam and hit.has(0):
			a.track_set_key_value(t, n - 1, q[0])
	return all


static func _turn(a: Quaternion, b: Quaternion) -> Vector3:
	var d := b * a.inverse()
	if d.w < 0.0:
		d = -d
	var v := Vector3(d.x, d.y, d.z)
	var l := v.length()
	return v * (2.0 * atan2(l, d.w) / l) if l > 0.000001 else Vector3.ZERO
