class_name CineSteps
extends RefCounted
## Men who go where a recording went, and whose boots stay where they tread.
## (A walk clip slid along a line and turned on the spot looks wrong: nothing
## holds a boot to the deck.)
##
## Two things:
##   - a clip of the "board" library carries beside it where the man it was
##     recorded off went and how he turned, 30 times a second (its meta
##     "root", tools/bake_free.gd). root_at() reads it: whoever plays the clip
##     puts the rig there, so the step up or the turn about is the real one;
##   - Feet holds a man's boots: while his clip has a boot standing, it stays
##     on the spot it trod (TrooperRig.put_foot), whatever the rig is doing
##     above it. Clips that change over, a turn stretched to fit a place, a
##     sill a little higher than the stool in the recording: the knee takes
##     it up and the boot does not slide.

static var _roots := {}


static func _clip(clip: String) -> Animation:
	var lib := TrooperRig.anim_lib(clip.get_slice("/", 0))
	if lib == null or not lib.has_animation(clip.get_slice("/", 1)):
		return null
	return lib.get_animation(clip.get_slice("/", 1))


static func _root(clip: String) -> PackedFloat32Array:
	if not _roots.has(clip):
		var a := _clip(clip)
		_roots[clip] = (a.get_meta("root") as PackedFloat32Array) if a != null and a.has_meta("root") else PackedFloat32Array()
	return _roots[clip]


## How long a clip is, in seconds.
static func length(clip: String) -> float:
	var a := _clip(clip)
	return a.length if a != null else 0.0


## Where a clip has taken its man `time` seconds into it, from where he stood
## as it began, in his own frame then (x his left, y up, z ahead): put the rig
## at `where he stood` * root_at(...). (Up is his hips' own rise and fall: a
## step up onto something, the arc of a leap.)
static func root_at(clip: String, time: float) -> Transform3D:
	var r := _root(clip)
	var n := r.size() / 4
	if n < 2:
		return Transform3D.IDENTITY
	var x := clampf(time * 30.0, 0.0, float(n - 1) - 0.0001)
	var i := int(x) * 4
	var u := x - floorf(x)
	return Transform3D(Basis(Vector3.UP, lerpf(r[i + 2], r[i + 6], u)),
		Vector3(lerpf(r[i], r[i + 4], u), lerpf(r[i + 3], r[i + 7], u), lerpf(r[i + 1], r[i + 5], u)))


## ... and all of it: where he ends.
static func root_end(clip: String) -> Transform3D:
	return root_at(clip, length(clip))


## The same, made to end somewhere else: `ends` is where he should be when the
## clip is over, in the frame he began it in (a turn of 181 degrees used for
## one of 166, a step that has to reach a place). What is missing is put in
## evenly between `from` and `to` seconds, while he is stepping anyway.
static func root_to(clip: String, time: float, ends: Transform3D, from := 0.0, to := -1.0) -> Transform3D:
	var as_is := root_at(clip, time)
	var end := root_end(clip)
	if to < 0.0:
		to = length(clip)
	var w := TrooperRig.ease(time, from, to)
	var more := angle_difference(end.basis.get_euler().y, ends.basis.get_euler().y)
	var turned := Basis(Vector3.UP, as_is.basis.get_euler().y + more * w)
	return Transform3D(turned, as_is.origin + (ends.origin - end.origin) * w)


## One man's boots.
class Feet extends RefCounted:
	## A boot counts as standing once it moves slower than this (m/s) ...
	const STANDS := 0.3
	## ... and as lifted once its clip moves it faster than this, or once the
	## man has got further than DRIFT from where it stands (metres; DRIFT_TOLD
	## for a boot we were told is down: a clip slid along a line, whose stride
	## is not the ground he covers).
	const LIFTS := 0.75
	const DRIFT := 0.34
	const DRIFT_TOLD := 0.62
	## Lifted, it goes to where its clip has it over this long, and that high
	## off the deck on the way if it has far to go (a step, not a slide).
	const LET_GO := 0.2
	const STEP_UP := 0.05
	var rig: TrooperRig
	var space: Node3D             ## what he stands on (the gunship): boots stay put in ITS space
	var ground := Callable()      ## (x, z in that space) -> how high the deck is there; no boot goes under it
	var sole := 0.118             ## how high over its sole a boot's ankle is, standing flat
	var toe_sole := 0.02          ## ... and its toe joint
	var on := true
	## A boot we are told is down while it is still this far over the deck
	## (metres; one clip going over to the next, the new one a step ahead of
	## the old) is not snatched down to it in a frame: it is taken hold of
	## once it has come down. 0 = at once, as ever.
	var soft := 0.0
	## His clip changes under him, and his body goes over into the new one on
	## its own momentum (BodyLayer.ease_over), but we are asked where his boots
	## are before that is worked out: at the frame of the change we were shown
	## the new clip's boots, a third of a second early. A boot the new clip has
	## on the floor was put there at a stroke (their leader landing in the
	## gunship off one leg: the trailing one snapped down beside it). true:
	## what a change moves a boot by dies away as his body's own going over
	## does, and it is held, or kept off the floor, by where that has it.
	var eased := false
	## A boot that is held lies as it lay when it came down, whatever his clip
	## turns it by after: right for a man who shifts his weight over it, wrong
	## for one who swivels on it (a landing that comes round on her floor: his
	## hips went round another forty degrees and his boots stayed pointing
	## the way he came down). true: a held boot stays where it is and turns as
	## its clip turns it.
	var turns := false
	## ... and one we are told is down as well.
	var swivels := false
	## true: the tip of his toe and the back of his heel stay out of what he
	## treads on as well, not only the two joints between them.
	var whole := false
	## (x, z) -> how high a boot in the air has to be there, so that it goes up
	## before a step and not into its edge (with `whole`).
	var over := Callable()
	## (x, z) -> how what he treads on lies there (a Basis: a ramp's slope), for
	## a man whose clip was walked on the level. Going up it, a boot in the air
	## is carried as much higher as the slope under it is over the slope under
	## him, and does not scrape up to where it comes down; and his soles lie
	## along it.
	var lies_as := Callable()
	const TIP := 0.085            ## how far his boot goes on past the toe's joint
	const HEEL := 0.065           ## ... and behind the ankle
	var _ends := {}
	var _feet := {}

	func _init(the_rig: TrooperRig, the_space: Node3D) -> void:
		rig = the_rig
		space = the_space
		for s in ["l", "r"]:
			_feet[s] = {"was": Vector3.ZERO, "seen": false, "held": false, "told": false, "at": Vector3.ZERO, "lies": Basis.IDENTITY,
				"yaw": 0.0, "go": 1.0, "off": Vector3.ZERO, "from": Basis.IDENTITY, "calm": 0}

	## Forget where they stood (he has been put somewhere else at a stroke).
	func let_go() -> void:
		for s in _feet:
			_feet[s].seen = false
			_feet[s].held = false
			_feet[s].go = 1.0

	## Is that boot held to the deck now?
	func stands(s: String) -> bool:
		return bool(_feet[s].held)

	## Every frame, once his clip has posed him and the rig is where it should
	## be: hold the boots that stand. `down`: which boots his clip has on the
	## ground now ({"l": true, "r": false}), where the caller knows (a walk or
	## a run slid along a line: its boots never stand still by themselves,
	## unless its stride happens to be the ground he covers). A boot that is
	## not named there is judged by how fast it moves.
	func frame(dt: float, down := {}) -> void:
		if rig == null or space == null:
			return
		var inv := space.global_transform.affine_inverse()
		var out := space.global_transform
		if dt <= 0.0:
			# (the scene's clock stands still: they stay as they were put)
			for s in ["l", "r"]:
				if on and float(_feet[s].get("w", 0.0)) > 0.0:
					rig.put_foot(s, out * (_feet[s].out as Vector3), float(_feet[s].w), out.basis.orthonormalized() * (_feet[s].out_lay as Basis))
			return
		var heading := (inv.basis.orthonormalized() * rig.global_transform.basis.orthonormalized()).get_euler().y
		for s in ["l", "r"]:
			var f: Dictionary = _feet[s]
			var raw := inv * rig.bone_pos(s + "_foot")
			var lies := inv.basis.orthonormalized() * rig.bone_basis(s + "_foot")
			if eased and rig.body != null:
				if rig.body._ease_want > 0.0 and f.seen and f.has("put"):
					f["lag"] = (f.put as Vector3) - raw
					f["lag_lay"] = ((f.out_lay as Basis).orthonormalized() * lies.orthonormalized().inverse()).get_rotation_quaternion()
					f["lag_t"] = 0.0
					f["lag_w"] = 2.67 / (0.62 * rig.body._ease_want + 0.02)
				elif f.has("lag"):
					f.lag_t = float(f.lag_t) + dt
				if f.has("lag"):
					var wt := float(f.lag_w) * float(f.lag_t)
					raw += (f.lag as Vector3) * ((1.0 + wt + 0.5 * wt * wt) * exp(-wt))
					lies = Basis(Quaternion.IDENTITY.slerp(f.lag_lay, (1.0 + wt + 0.5 * wt * wt) * exp(-wt))) * lies.orthonormalized()
					if wt > 11.0:
						f.erase("lag")
			var speed := (raw - (f.was as Vector3)).length() / dt if f.seen else 99.0
			f.was = raw
			f.seen = true
			if not on:
				f.held = false
				f.go = 1.0
				f["w"] = 0.0
				continue
			var told := down.has(s)
			# where it is put if nothing holds it: where its clip has it, or on
			# its way there from where it stood
			var tilt := Basis.IDENTITY
			var clip_at := raw
			if lies_as.is_valid() and ground.is_valid():
				var by: Vector3 = f.at if f.held else raw
				tilt = lies_as.call(by.x, by.z)
				raw.y += clampf(float(ground.call(raw.x, raw.z)) - float(ground.call(rig.position.x, rig.position.z)), 0.0, 0.2)
			var to := raw
			var lay := lies
			var w := 0.0
			if not f.held and float(f.go) < 1.0:
				f.go = minf(float(f.go) + dt / LET_GO, 1.0)
				var u := TrooperRig.ease(float(f.go))
				var far := clampf((f.off as Vector3).length() / 0.12, 0.0, 1.0)
				to = raw + (f.off as Vector3) * (1.0 - u) + Vector3.UP * (STEP_UP * far * 4.0 * u * (1.0 - u))
				lay = Basis((f.from as Basis).get_rotation_quaternion().slerp(lies.get_rotation_quaternion(), u))
				w = 1.0
			if f.held:
				var away := Vector2(raw.x - (f.at as Vector3).x, raw.z - (f.at as Vector3).z).length()
				var lifts: bool = (not bool(down[s])) if told else speed > LIFTS
				if lifts or away > (DRIFT_TOLD if f.told else DRIFT):
					f.held = false
					f.go = 0.0
					if lies_as.is_valid():      # (raised as his heel was up)
						f.at = f.put
					f.off = (f.at as Vector3) - raw
					f.from = _lay(f, lies, heading)
					to = f.at
					lay = f.from
					w = 1.0
			else:
				f.calm = int(f.calm) + 1 if speed < STANDS else 0
				var takes: bool = bool(down[s]) if told else (int(f.calm) >= 2 and float(f.go) >= 1.0)
				if takes and told and soft > 0.0 and ground.is_valid() and to.y > float(ground.call(to.x, to.z)) + sole + soft:
					takes = false
				if takes:
					f["falls"] = maxf(1.6 * ((f.put as Vector3).y - to.y) / dt, 0.6) if f.has("put") else 9.0      # (how fast it is on its way down)
					f["down_t"] = 0.0
					f.held = true
					f.told = told
					f.at = to
					f.lies = lay
					f.yaw = heading
					f.go = 1.0
					if told and ground.is_valid():
						f.at.y = float(ground.call(to.x, to.z)) + sole
			if f.held:
				to = f.at
				lay = _lay(f, lies, heading)
				w = 1.0
			# (no boot goes under the deck it is over: not its ankle, and not
			# its toe, which is over her sill before the ankle is)
			if ground.is_valid():
				var floor_y := float(ground.call(to.x, to.z)) + sole
				var turn := tilt * lay.orthonormalized() * lies.orthonormalized().inverse() if lies_as.is_valid() else tilt
				var toe := to + turn * (inv * rig.bone_pos(s + "_toe") - clip_at)
				floor_y = maxf(floor_y, to.y + float(ground.call(toe.x, toe.z)) + toe_sole - toe.y)
				if whole or tilt != Basis.IDENTITY:
					for end: Vector3 in _boot_ends(s):
						var tip := to + turn * (inv * end - clip_at)
						var clear := float(ground.call(tip.x, tip.z))
						if not f.held and over.is_valid():
							clear = maxf(clear, float(over.call(tip.x, tip.z)) * TrooperRig.ease(float(f.go)))
						floor_y = maxf(floor_y, to.y + clear - tip.y)
				if to.y < floor_y:
					to.y = floor_y
					w = 1.0
					if f.held and not lies_as.is_valid():
						f.at = to
			if f.held and lies_as.is_valid() and f.has("put"):      # (it comes down as fast as it was coming, and a heel that was up more slowly: neither drops)
				to.y = maxf(to.y, (f.put as Vector3).y - (float(f.falls) if float(f.down_t) < 0.1 else 0.3) * dt)
				f.down_t = float(f.down_t) + dt
			if raw != clip_at or tilt != Basis.IDENTITY:
				lay = tilt * lay
				w = 1.0
			f["w"] = w
			f["out"] = to
			f["out_lay"] = lay
			f["put"] = to if w > 0.0 else raw
			if w > 0.0:
				rig.put_foot(s, out * to, w, out.basis.orthonormalized() * lay)

	## The tip of his toe and the back of his heel, at the sole, as his clip has
	## them.
	func _boot_ends(s: String) -> Array:
		var sk := rig.skeleton()
		if not _ends.has(s):
			var foot: int = rig._bone[s + "_foot"]
			var toe: int = rig._bone[s + "_toe"]
			var up := (sk.global_basis.inverse() * rig.global_basis.y).normalized()
			var one := rig.global_basis.y.length() / (sk.global_basis * up).length() * rig.size()
			var ankle := sk.get_bone_global_rest(foot)
			var joint := sk.get_bone_global_rest(toe)
			var ahead := joint.origin - ankle.origin
			ahead = (ahead - up * ahead.dot(up)).normalized()
			_ends[s] = [[toe, joint.affine_inverse() * (joint.origin + (ahead * TIP - up * toe_sole) * one)],
				[foot, ankle.affine_inverse() * (ankle.origin - (ahead * HEEL + up * sole) * one)]]
		return (_ends[s] as Array).map(func(e: Array) -> Vector3: return sk.global_transform * (sk.get_bone_global_pose(int(e[0])) * (e[1] as Vector3)))

	## How a held boot lies: as it lay when it came down (as its clip has it
	## now, with `turns`). One we were told about keeps rolling from heel to
	## toe as its clip has it, and only does not turn with him.
	func _lay(f: Dictionary, lies: Basis, heading: float) -> Basis:
		if bool(f.told) and not swivels:
			return Basis(Vector3.UP, float(f.yaw) - heading) * lies
		if turns or swivels:
			f.lies = lies
		return f.lies
