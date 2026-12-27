extends Node
## A walk of his own for every clone who wanders the ship (Casper, Dec 22: "I
## dont like how the clones are in sync when they walk doesnt feel natural",
## and of the first set of these: "still walk really stiff, swing their arms a
## ton"). His packs hold one plain walk (the legs come from it) with a hero's
## big arm swing, no weight going from foot to foot (the retarget keeps the
## hips on the spot) and long strides made for a faster pace.
## So only the feet are the clip's. Each walk is put together the way people
## walk: hips that sway over the foot that carries him, dip as both feet land
## and drop a little on the free side; shoulders turning against the hips;
## arms hanging loose, swinging from the shoulder a little and bending at the
## elbow a moment later; a head that stays level. The legs are then set to
## reach the feet (two-bone IK), so no foot slides or goes through the deck.
## Each comes out as one step cycle in assets/anims/walk.res, his left heel
## landing at 0, with how fast his feet go printed for CrewWalk.GAITS.
##
##   godot --headless --path . res://tools/bake_walks.tscn     (ONLY=akimbo for one of them)
##
## secs      how long one cycle (two steps) takes
## stride    his stride, of the clip's (0.81 m)
## swing     degrees his upper arms swing, back to front
## mid       degrees that swing sits ahead of straight down
## elbow     degrees his elbows are bent at least, bend: and more, in front
## out       degrees his arms hang out from his sides
## twist     degrees his shoulders turn each way
## sway      metres his hips go from side to side, each way; bob: up and down
## list      degrees his hips drop on the free side
## lean      degrees his back tips forward; head: how far he looks down
## wide      metres his feet are further apart; toes: degrees turned out
## limp      how much longer he stays on his good leg (the left) than on the
##           other, of a cycle; dip: metres he sinks on the bad one
## guard     degrees he's bent over to his right, over what hurts there; still:
##           how much of the swing his right arm has left
## hands     "behind" his back ("at_ease" where he stands), on a "pad" (left hand), "carry" (both)
const PLAIN := {"secs": 1.08, "stride": 0.8, "swing": 22.0, "mid": -5.0, "elbow": 16.0, "bend": 13.0, "out": 11.0,
	"twist": 4.0, "sway": 0.022, "bob": 0.016, "list": 2.4, "lean": 1.5, "head": 1.0, "wide": 0.0, "toes": 0.0}
const WALKS := {
	"easy": {},
	"march": {"secs": 1.04, "stride": 0.86, "swing": 25.0, "mid": -3.0, "elbow": 12.0, "bend": 9.0, "twist": 3.0, "sway": 0.015, "list": 1.6, "lean": -0.5, "head": -1.0},
	"stroll": {"secs": 1.2, "stride": 0.77, "swing": 17.0, "elbow": 15.0, "bend": 10.0, "sway": 0.028, "bob": 0.014, "list": 3.0, "lean": -1.0, "toes": 4.0},
	"slouch": {"secs": 1.18, "stride": 0.72, "swing": 13.0, "mid": -2.0, "elbow": 20.0, "bend": 6.0, "out": 9.0, "twist": 3.0, "sway": 0.026, "lean": 7.0, "head": 7.0, "bob": 0.012},
	"jaunty": {"secs": 1.0, "stride": 0.76, "swing": 28.0, "elbow": 22.0, "bend": 20.0, "twist": 6.0, "sway": 0.02, "bob": 0.022, "list": 3.0, "lean": 0.0, "head": -3.0},
	"heavy": {"secs": 1.22, "stride": 0.78, "swing": 18.0, "mid": -1.0, "elbow": 20.0, "bend": 8.0, "out": 17.0, "twist": 5.0, "sway": 0.036, "bob": 0.02, "list": 2.0, "lean": 3.0, "wide": 0.03, "toes": 6.0},
	"prowl": {"secs": 1.1, "stride": 0.8, "swing": 20.0, "mid": -2.0, "elbow": 24.0, "bend": 10.0, "out": 14.0, "twist": 6.0, "sway": 0.026, "bob": 0.01, "lean": 4.0, "head": -1.0},
	"officer": {"secs": 1.16, "stride": 0.76, "twist": 2.5, "sway": 0.02, "bob": 0.014, "lean": -1.5, "hands": "behind"},
	"pad": {"secs": 1.14, "stride": 0.74, "swing": 15.0, "twist": 2.5, "sway": 0.022, "head": 15.0, "lean": 2.0, "hands": "pad"},
	"carry": {"secs": 1.1, "stride": 0.7, "twist": 1.5, "sway": 0.028, "bob": 0.012, "lean": -5.0, "wide": 0.02, "hands": "carry"},
	"waddle": {"secs": 1.04, "stride": 0.62, "swing": 17.0, "mid": 0.0, "elbow": 24.0, "bend": 9.0, "out": 19.0, "twist": 5.0, "sway": 0.042, "bob": 0.014, "list": 1.0, "lean": -2.0, "wide": 0.045, "toes": 9.0},
	"bounce": {"secs": 0.96, "stride": 0.74, "swing": 24.0, "mid": -2.0, "elbow": 28.0, "bend": 16.0, "twist": 4.5, "sway": 0.016, "bob": 0.026, "lean": 2.5, "head": -4.0},
	"swagger": {"secs": 1.24, "stride": 0.78, "swing": 22.0, "elbow": 18.0, "bend": 12.0, "out": 16.0, "twist": 8.0, "sway": 0.034, "bob": 0.014, "list": 3.6, "lean": -3.0, "head": -2.0, "wide": 0.015, "toes": 7.0},
	"stiff": {"secs": 1.06, "stride": 0.78, "swing": 15.0, "elbow": 13.0, "bend": 6.0, "out": 9.0, "twist": 2.0, "sway": 0.016, "list": 1.6, "lean": -1.5},
	"tired": {"secs": 1.3, "stride": 0.68, "swing": 11.0, "mid": -3.0, "elbow": 14.0, "bend": 6.0, "twist": 3.0, "sway": 0.03, "bob": 0.012, "list": 3.0, "lean": 5.0, "head": 9.0},
	"plain": {"secs": 1.1, "stride": 0.78, "swing": 18.0, "elbow": 20.0, "bend": 11.0, "out": 12.0, "sway": 0.02, "lean": 0.5},
	# (the wounded: Casper on the pack's own injured walk, "looks too goofy, they
	# sway their arms everywhere": its arms swung 167 degrees. A hand on his
	# ribs, and one who favours a leg)
	"sore": {"secs": 1.42, "stride": 0.56, "swing": 7.0, "mid": -1.0, "elbow": 22.0, "bend": 4.0, "out": 10.0, "twist": 1.8, "sway": 0.024, "bob": 0.01, "list": 1.6,
		"lean": 10.0, "head": 8.0, "limp": 0.022, "dip": 0.01, "guard": 4.5, "hands": "ribs"},
	"limp": {"secs": 1.36, "stride": 0.58, "swing": 11.0, "mid": -1.0, "elbow": 21.0, "bend": 6.0, "out": 12.0, "twist": 2.4, "sway": 0.026, "bob": 0.01, "list": 1.6,
		"lean": 7.0, "head": 7.0, "limp": 0.055, "dip": 0.036, "guard": 2.0, "still": 0.45},
}
## Standing about with something to do with his hands, off his idle clips.
const STANDS := {
	"at_ease": {"body": "gest/idle_neutral", "hands": "at_ease"},
	# (the same without shifting his weight about: on the title's hologram a hip
	# out to the side looks odd)
	"parade": {"body": "hub/unarmed_idle", "hands": "at_ease"},
	# (v0.150, for whoever has a launcher on his back; Casper: "when he does at
	# ease, his hands clip through the launcher": one hand over the other before
	# his belt. TrooperRig.LOADED puts them in the place of the two above.)
	"at_ease_front": {"body": "gest/idle_neutral", "hands": "front"},
	"parade_front": {"body": "hub/unarmed_idle", "hands": "front"},
	"folded": {"body": "gest/weight_shift", "arms": "life/folded"},
	"reading": {"body": "gest/idle_happy2", "hands": "pad", "head": 17.0},
	"hips": {"body": "gest/idle_happy2", "hands": "hips"},
	# (the same on a long, slow idle: a man who stands there for a whole call.
	# "hips" comes round every two seconds)
	"akimbo": {"body": "hub/unarmed_idle", "hands": "hips"},
	"one_hip": {"body": "gest/idle_neutral", "hands": "one_hip"},
	"chin": {"body": "gest/weight_shift", "hands": "chin", "head": 6.0},
	"belt": {"body": "gest/idle_neutral", "hands": "belt", "head": 2.0},
	"console": {"body": "hub/unarmed_idle", "hands": "console", "head": 12.0, "tap": 7.0},
	"guarding": {"body": "gest/idle_neutral", "hands": "ribs", "head": 5.0, "lean": 9.0, "guard": 3.0},
	"favouring": {"body": "gest/idle_neutral", "hands": "thigh", "head": 5.0, "lean": 8.0, "guard": 2.5},
}
const FPS := 30.0
const VB := "ValveBiped.Bip01_"
const LOWER := ["Pelvis", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot", "L_Toe0", "R_Toe0"]
const SPINE := ["Spine", "Spine1", "Spine2", "Spine4"]
## Where his arms point (his own space, x out to the side): upper arm, forearm.
const HANDS := {
	"console": {"l": [Vector3(0.2, -1, 0.34), Vector3(-0.2, -0.02, 1)], "r": [Vector3(0.2, -1, 0.42), Vector3(-0.14, -0.06, 1)]},
	"carry": {"l": [Vector3(0.22, -1, 0.3), Vector3(-0.1, 0.08, 1)], "r": [Vector3(0.22, -1, 0.3), Vector3(-0.1, 0.08, 1)]},
}
## Hands that lie on something of his own (Casper on the first folded arms:
## "their hands are clipping into their forearms instead of crossing"). Where
## each palm is as he stands at rest, the way its fingers point, the way it
## faces, where the elbow points, how far it's shut, and the bone it goes
## with. x is out to the side. "elbow" is under the other arm's elbow.
const LAID := {
	"behind": {"l": [Vector3(-0.01, 1.01, -0.078), Vector3(-1, -0.3, 0), Vector3(0, 0, -1), Vector3(1, -0.2, 0.05), 0.35, "Spine1"],
		"r": [Vector3(-0.03, 1.0, -0.118), Vector3(-1, -0.3, 0.1), Vector3(0, 0, 1), Vector3(1, -0.2, 0.05), 0.6, "Spine1"]},
	# (standing, his chest is further ahead of his hips, and his hands go in with
	# it. Casper on Vale: "his hands need to be a tad closer to his body")
	"at_ease": {"l": [Vector3(-0.01, 1.01, -0.035), Vector3(-1, -0.3, 0), Vector3(0, 0, -1), Vector3(1, -0.2, 0.05), 0.35, "Spine1"],
		"r": [Vector3(-0.03, 1.0, -0.075), Vector3(-1, -0.3, 0.1), Vector3(0, 0, 1), Vector3(1, -0.2, 0.05), 0.6, "Spine1"]},
	"front": {"r": [Vector3(0.0, 0.935, 0.185), Vector3(-0.72, -0.69, 0.05), Vector3(0, 0, -1), Vector3(1, -0.3, -0.12), 0.75, "Pelvis"],
		"l": [Vector3(-0.012, 0.965, 0.222), Vector3(-0.76, -0.65, 0.0), Vector3(0.05, 0, -1), Vector3(1, -0.3, -0.12), 0.45, "Pelvis"]},
	"hips": {"l": [Vector3(0.18, 1.07, 0.12), Vector3(-0.15, -0.35, 0.9), Vector3(-1, 0, 0), Vector3(1, 0, -0.4), 0.15, "Pelvis"],
		"r": [Vector3(0.18, 1.07, 0.12), Vector3(-0.15, -0.35, 0.9), Vector3(-1, 0, 0), Vector3(1, 0, -0.4), 0.15, "Pelvis"]},
	"one_hip": {"l": [Vector3(0.18, 1.07, 0.12), Vector3(-0.15, -0.35, 0.9), Vector3(-1, 0, 0), Vector3(1, 0, -0.4), 0.15, "Pelvis"]},
	# (his hips are tipped as he stands there: the right one goes lower to be level)
	"belt": {"l": [Vector3(0.125, 1.16, 0.195), Vector3(-0.8, -0.6, 0.05), Vector3(-0.4, -0.1, -0.9), Vector3(1, -0.6, -0.4), 0.5, "Pelvis"],
		"r": [Vector3(0.155, 1.105, 0.2), Vector3(-0.8, -0.6, 0.05), Vector3(-0.4, -0.1, -0.9), Vector3(1, -0.6, -0.4), 0.5, "Pelvis"]},
	# (pressed to his right side, under the edge of his chest plate)
	"ribs": {"r": [Vector3(0.142, 1.165, 0.168), Vector3(-0.86, 0.06, 0.5), Vector3(-0.55, 0.0, -0.83), Vector3(0.42, -1.0, -0.9), 0.18, "Spine1"]},
	# (on the thigh that hurts)
	"thigh": {"r": [Vector3(0.145, 0.86, 0.125), Vector3(-0.3, -0.9, 0.12), Vector3(-0.25, 0.0, -0.97), Vector3(0.6, -0.35, -0.7), 0.2, "R_Thigh"]},
	"pad": {"l": [Vector3(0.08, 1.14, 0.37), Vector3(-0.5, 0.25, 0.8), Vector3(0.0, 0.85, -0.5), Vector3(0.45, -1, -0.25), -0.35, "Spine4"]},
	"chin": {"r": [Vector3(0.01, 1.45, 0.24), Vector3(-0.4, 0.85, 0.1), Vector3(-0.1, 0.2, -1), Vector3(0.25, -1, 0.35), 0.6, "Spine4"],
		"l": ["elbow", Vector3(-1, 0.05, 0.25), Vector3(0, 1, 0), Vector3(0.4, -1, -0.1), 0.3, "Spine4"]},
}

var _rig: TrooperRig
var _sk: Skeleton3D
var _b: Basis               # skeleton to his own space (x left, y up, z ahead)
var _xf: Transform3D
var _i := {}                # short name -> bone
var _names := []            # (the skeleton's own, kept: it's asked for them a lot)
var _rests := []
var _ups := []
var _soles := {}            # "L"/"R" -> [[bone, point under it]]
var _stood := {}            # his foot's own turn, stood flat with toes ahead
var _toe_ahead := {}        # and the way his toes point, in his foot's own turn


func _ready() -> void:
	var rig := TrooperRig.create(1.8, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(Bodygroups.of({"rank": "private"})), false)
	add_child(rig)
	await get_tree().process_frame
	_rig = rig
	_sk = rig.find_children("*", "Skeleton3D", true, false)[0]
	_xf = rig.global_transform.affine_inverse() * _sk.global_transform
	_b = _xf.basis.orthonormalized()
	for i in _sk.get_bone_count():
		_i[_sk.get_bone_name(i).trim_prefix(VB)] = i
		_names.append(_sk.get_bone_name(i).trim_prefix(VB))
		_rests.append(_sk.get_bone_rest(i))
		_ups.append(_sk.get_bone_parent(i))
	_find_soles()
	for S in ["L", "R"]:
		var foot := _xf * _sk.get_bone_global_rest(_i[S + "_Foot"])
		_stood[S] = foot.basis.get_rotation_quaternion()
		_toe_ahead[S] = foot.basis.get_rotation_quaternion().inverse() * Vector3(0, 0, 1)
	# (ONLY=akimbo,belt bakes just those into the library as it is)
	var only := OS.get_environment("ONLY").split(",", false)
	if not only.is_empty():
		var lib: AnimationLibrary = TrooperRig.anim_lib("walk")
		for k in only:
			if lib.has_animation(k):
				lib.remove_animation(k)
			var a: Array = _walk(WALKS[k]) if WALKS.has(k) else [_stand(STANDS[k]), 0.0]
			print("WALK %s  %.2f m/s  (%.2f s)" % [k, a[1], (a[0] as Animation).length])
			lib.add_animation(k, a[0])
		print("saved assets/anims/walk.res err=%d" % ResourceSaver.save(lib, "res://assets/anims/walk.res", ResourceSaver.FLAG_COMPRESS))
		get_tree().quit()
		return
	var out := AnimationLibrary.new()
	for k in WALKS:
		var a := _walk(WALKS[k])
		out.add_animation(k, a[0])
		print("WALK %s  %.2f m/s  (%.2f s)" % [k, a[1], (a[0] as Animation).length])
	for k in STANDS:
		out.add_animation(k, _stand(STANDS[k]))
	# His "bored" idle let his boots down through the deck and off it again
	# (Casper: "his feet clip through the floor"): the same clip, feet on it.
	var hub: AnimationLibrary = TrooperRig.anim_lib("hub")
	var bored := _on_the_deck(hub.get_animation("bored"))
	hub.remove_animation("bored")
	hub.add_animation("bored", bored)
	print("saved assets/anims/hub.res err=%d" % ResourceSaver.save(hub, "res://assets/anims/hub.res", ResourceSaver.FLAG_COMPRESS))
	var err := ResourceSaver.save(out, "res://assets/anims/walk.res", ResourceSaver.FLAG_COMPRESS)
	print("saved assets/anims/walk.res err=%d" % err)
	get_tree().quit()


func _clip(key: String) -> Animation:
	return TrooperRig.anim_lib(key.get_slice("/", 0)).get_animation(key.get_slice("/", 1))


## A clip's pose at time t: {bone: turn from its parent, "pos": pelvis}.
func _pose(a: Animation, t: float) -> Dictionary:
	var p := {}
	for tr in a.get_track_count():
		var bone := String(a.track_get_path(tr)).get_slice(":", 1).trim_prefix(VB)
		if not _i.has(bone):
			continue
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			p[bone] = a.rotation_track_interpolate(tr, t)
		elif bone == "Pelvis":
			p.pos = a.position_track_interpolate(tr, t)
	return p


## Every bone's place in the skeleton for a pose.
func _solve(p: Dictionary) -> Array:
	var g := []
	for i in _names.size():
		var nm: String = _names[i]
		var l: Transform3D = _rests[i]
		if p.has(nm):
			l.basis = Basis(p[nm] as Quaternion)
		if nm == "Pelvis" and p.has("pos"):
			l.origin = p.pos
		var up: int = _ups[i]
		g.append((g[up] as Transform3D) * l if up != -1 else l)
	return g


## Turn a bone (and all that hangs off it) about an axis of his own space.
func _turn(p: Dictionary, bone: String, r: Quaternion) -> void:
	var g := _solve(p)
	var i: int = _i[bone]
	var up := _sk.get_bone_parent(i)
	var pq: Quaternion = (g[up] as Transform3D).basis.get_rotation_quaternion() if up != -1 else Quaternion.IDENTITY
	var bq := _b.get_rotation_quaternion()
	var gq: Quaternion = (g[i] as Transform3D).basis.get_rotation_quaternion()
	p[bone] = (pq.inverse() * bq.inverse() * r * bq * gq).normalized()


func _place(g: Array, bone: String) -> Vector3:
	return _xf * (g[_i[bone]] as Transform3D).origin


## Point a bone at its child along dir (his own space).
func _aim(p: Dictionary, bone: String, child: String, dir: Vector3) -> void:
	var g := _solve(p)
	var now := (_place(g, child) - _place(g, bone)).normalized()
	_turn(p, bone, Quaternion(now, dir.normalized()))


## When his left foot is furthest ahead: where every cycle starts.
func _strike(a: Animation) -> float:
	var best := -99.0
	var at := 0.0
	for k in 60:
		var t := a.length * k / 60.0
		var g := _solve(_pose(a, t))
		var z := _place(g, "L_Foot").z - _place(g, "R_Foot").z
		if z > best:
			best = z
			at = t
	return at


static func _mean(qs: Array) -> Quaternion:
	var s := Vector4.ZERO
	for q: Quaternion in qs:
		var v := Vector4(q.x, q.y, q.z, q.w)
		s += v if v.dot(Vector4(qs[0].x, qs[0].y, qs[0].z, qs[0].w)) >= 0.0 else -v
	return Quaternion(s.x, s.y, s.z, s.w).normalized()


## One bone's own turn in his space.
func _way(g: Array, bone: String) -> Quaternion:
	return _b.get_rotation_quaternion() * (g[_i[bone]] as Transform3D).basis.get_rotation_quaternion()


## Give a bone a turn of its own in his space, whatever its parents do.
func _face(p: Dictionary, bone: String, to: Quaternion, share := 1.0) -> void:
	var now := _way(_solve(p), bone)
	_turn(p, bone, Quaternion.IDENTITY.slerp((to * now.inverse()).normalized(), share))


static func _about(axis: Vector3, degrees: float) -> Quaternion:
	return Quaternion(axis, deg_to_rad(degrees))


## Where the sole of a boot is at its lowest: the heel, the ball, the toecap.
func _sole(g: Array, S: String) -> float:
	var low := INF
	for q in _soles[S]:
		low = minf(low, (_xf * ((g[_i[q[0]]] as Transform3D) * (q[1] as Vector3))).y)
	return low


## Read off his standing rest: three points under each boot.
func _find_soles() -> void:
	for S in ["L", "R"]:
		var foot := _xf * _sk.get_bone_global_rest(_i[S + "_Foot"])
		var toe := _xf * _sk.get_bone_global_rest(_i[S + "_Toe0"])
		_soles[S] = [
			[S + "_Foot", foot.affine_inverse() * Vector3(foot.origin.x, 0, foot.origin.z - 0.07)],
			[S + "_Foot", foot.affine_inverse() * Vector3(toe.origin.x, 0, toe.origin.z - 0.03)],
			[S + "_Toe0", toe.affine_inverse() * Vector3(toe.origin.x, 0, toe.origin.z + 0.05)]]


## Degrees a boot is tipped toe down (or up, less than nothing).
func _tip(way: Quaternion, S: String) -> float:
	var to := way * (_toe_ahead[S] as Vector3)
	return rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))


## Bend a leg so the ankle is at `to` and the boot turned `way`. Returns how
## much too far away that was.
func _leg(p: Dictionary, S: String, to: Vector3, way: Quaternion) -> float:
	var g := _solve(p)
	var h := _place(g, S + "_Thigh")
	var k := _place(g, S + "_Calf")
	var a := h.distance_to(k)
	var b := k.distance_to(_place(g, S + "_Foot"))
	var d := to - h
	var far := d.length()
	var r := clampf(far, absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := d / far
	# His knee points where his toes do, or nearly.
	var toe_dir: Vector3 = way * (_toe_ahead[S] as Vector3)
	var pole := Vector3(toe_dir.x * 0.6, 0, 1.0)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var ang := acos(clampf((a * a + r * r - b * b) / (2.0 * a * r), -1.0, 1.0))
	var knee := h + (dir * cos(ang) + pole * sin(ang)) * a
	_aim(p, S + "_Thigh", S + "_Calf", knee - h)
	_aim(p, S + "_Calf", S + "_Foot", (h + dir * r) - knee)
	_face(p, S + "_Foot", way)
	return far - r


## A wave through a cycle: 1 at `at` (0 to 1), -1 half a cycle later.
static func _wave(u: float, at := 0.0, times := 1.0) -> float:
	return cos(TAU * times * (u - at))


## How far through his two steps he is when `u` of the time is gone.
static func _when(u: float, w: Dictionary) -> float:
	return u - float(w.get("limp", 0.0)) * pow(sin(PI * u), 2.0)


func _walk(more: Dictionary) -> Array:
	var w := PLAIN.duplicate()
	w.merge(more, true)
	var clip := _clip("act/walk")
	var t0 := _strike(clip)
	var n := maxi(12, roundi(float(w.secs) * FPS))
	var raw := []
	for f in n:
		raw.append(_pose(clip, fposmod(t0 + clip.length * _when(float(f) / n, w), clip.length)))
	# The middle of everything but his legs: his arms and back hang from there.
	var mid := {}
	for bone in raw[0]:
		if bone != "pos":
			mid[bone] = _mean(raw.map(func(p): return p[bone]))
	mid.pos = raw[0].pos
	var g_mid := _solve(mid)
	var hips := _way(g_mid, "Pelvis")
	var sides := {}
	for bone in ["Spine4", "Head1"]:
		# (square to the front: the clip's back is a little to one side)
		var e := _way(g_mid, bone)
		sides[bone] = e
	# His feet as the clip has them, the stride his own.
	var feet := []
	var middle := {}
	var level := {}
	for S in ["L", "R"]:
		var z := 0.0
		for p in raw:
			z += _place(_solve(p), S + "_Foot").z / n
		middle[S] = z
		# (flat on the deck in the middle of the step that carries him)
		var g := _solve(raw[roundi(n * (0.28 if S == "L" else 0.78)) % n])
		level[S] = _tip(_way(g, S + "_Foot"), S)
	var stride := float(w.stride)
	for p in raw:
		var g := _solve(p)
		var e := {}
		for S in ["L", "R"]:
			var at := _place(g, S + "_Foot")
			var side := 1.0 if S == "L" else -1.0
			var rest_y := _place(_solve({}), S + "_Foot").y
			# (only the clip's tip of the boot, heel to toe: it's never on its edge)
			var tip := (_tip(_way(g, S + "_Foot"), S) - float(level[S])) * clampf(stride + 0.04, 0.0, 1.0)
			e[S] = [Vector3(at.x * 0.9 + side * float(w.wide), rest_y + (at.y - rest_y) * (0.2 + 0.8 * stride), middle[S] + (at.z - middle[S]) * stride),
				_about(Vector3.UP, side * (5.0 + float(w.toes))) * _about(Vector3.RIGHT, tip) * (_stood[S] as Quaternion), tip]
		feet.append(e)
	var frames := []
	var top := _place(_solve(mid), "Pelvis").y
	# As tall as he stands, or as tall as his stride lets him be.
	var lift := _place(_solve({}), "Pelvis").y - 0.008 - float(w.bob) - top
	for round_i in 12:
		frames.clear()
		var short := 0.0
		for f in n:
			var u := _when(float(f) / n, w)
			var bad := pow(0.5 + 0.5 * _wave(u, 0.7), 2.0)      # (on his bad leg)
			var p: Dictionary = mid.duplicate()
			# Hips: over the foot that carries him (the left from 0 to 0.5), low
			# as both feet land, the left one ahead as his left heel lands.
			var hip := Vector3(float(w.sway) * _wave(u, 0.27), -float(w.bob) * _wave(u, 0.02, 2.0) - float(w.get("dip", 0.0)) * bad + lift, 0.006 * _wave(u, 0.2, 2.0))
			p.pos = (mid.pos as Vector3) + _xf.basis.inverse() * hip
			_face(p, "Pelvis", _about(Vector3.UP, -float(w.twist) * 0.9 * _wave(u)) * _about(Vector3.BACK, float(w.list) * _wave(u, 0.2)) * hips)
			# Shoulders against them, a little late, tipping the other way.
			var chest := _about(Vector3.UP, float(w.twist) * _wave(u, 0.03)) * _about(Vector3.BACK, -float(w.list) * 0.45 * _wave(u, 0.24) + float(w.get("guard", 0.0)) + float(w.get("dip", 0.0)) * 90.0 * bad) \
				* _about(Vector3.RIGHT, float(w.lean) + 0.8 * _wave(u, 0.08, 2.0)) * (sides.Spine4 as Quaternion)
			_face(p, "Spine", chest * (sides.Spine4 as Quaternion).inverse() * _way(g_mid, "Spine"), 0.3)
			_face(p, "Spine1", chest * (sides.Spine4 as Quaternion).inverse() * _way(g_mid, "Spine1"), 0.6)
			_face(p, "Spine4", chest)
			# His head stays level, and turns with him only a little.
			_face(p, "Head1", _about(Vector3.UP, float(w.twist) * 0.2 * _wave(u, 0.06)) * _about(Vector3.RIGHT, float(w.head) + 0.6 * _wave(u, 0.3, 2.0)) * (sides.Head1 as Quaternion))
			_arms(p, w, u)
			for S in ["L", "R"]:
				# His toes stay flat as the heel comes up, till he's off them.
				var off := fposmod(u - (0.0 if S == "L" else 0.5), 1.0)
				p[S + "_Toe0"] = _sk.get_bone_rest(_i[S + "_Toe0"]).basis.get_rotation_quaternion()
				var bend := maxf(0.0, float(feet[f][S][2])) * (1.0 - smoothstep(0.56, 0.7, off)) * smoothstep(0.15, 0.3, off)
				_turn(p, S + "_Toe0", _about(_way(_solve(p), S + "_Foot") * (_stood[S] as Quaternion).inverse() * Vector3.RIGHT, -minf(bend, 48.0)))
				short = maxf(short, _leg(p, S, feet[f][S][0], feet[f][S][1]))
				# No boot goes under the deck, and the one he's on is on it.
				var under := _sole(_solve(p), S)
				var on := off > 0.07 and off < 0.52
				if under < 0.0 or on:
					(feet[f][S] as Array)[0] -= Vector3(0, under, 0)
					_leg(p, S, feet[f][S][0], feet[f][S][1])
			frames.append(p)
		if short <= 0.002:
			break
		lift -= maxf(short, 0.004)
	if w.has("hands"):
		_hold(frames, String(w.hands))
	# He's quicker over his bad leg than over the other: all of him gives with
	# that, and his boots stay where they are on the deck.
	for f in n:
		var u := float(f) / n
		var p: Dictionary = frames[f]
		p.pos = (p.pos as Vector3) + _xf.basis.inverse() * Vector3(0, 0, 2.0 * 0.81 * stride * (_when(u, w) - u))
	print("   hips %.3f of %.3f" % [top + lift, top])
	return _bake(frames, float(w.secs))


## Arms hanging from his shoulders: a small swing against his legs, the
## elbow following a moment behind, the hand behind that.
func _arms(p: Dictionary, w: Dictionary, u: float) -> void:
	for S in ["L", "R"]:
		var side := 1.0 if S == "L" else -1.0
		var ahead := 0.53 if S == "L" else 0.03     # when it's furthest forward
		var much := 0.92 if S == "L" else 1.08 * float(w.get("still", 1.0))      # (nobody's two arms are the same)
		var fore := deg_to_rad(float(w.mid) + float(w.swing) * 0.5 * much * (_wave(u, ahead) + 0.08 * _wave(u, ahead, 2.0)))
		var out := deg_to_rad(float(w.out) + 1.2 * _wave(u, ahead + 0.5))
		var bend := deg_to_rad(float(w.elbow) + float(w.bend) * much * (0.5 + 0.5 * _wave(u, ahead + 0.07)))
		_aim(p, S + "_UpperArm", S + "_Forearm", Vector3(side * sin(out), -cos(out) * cos(fore), cos(out) * sin(fore)))
		# The forearm swings in towards his middle as it comes up.
		var low := out * 0.35 - bend * 0.28
		_aim(p, S + "_Forearm", S + "_Hand", Vector3(side * sin(low), -cos(low) * cos(fore + bend), cos(low) * sin(fore + bend)))
		_turn(p, S + "_Hand", _about(Vector3.RIGHT, 4.0 * _wave(u, ahead + 0.2)))


## The same clip with both boots flat on the deck all through it: his knees
## and ankles give for them, the rest of him does what it did.
func _on_the_deck(a: Animation) -> Animation:
	var n := roundi(a.length * FPS / 2.0)
	var frames := []
	var under := {"L": [], "R": []}
	for f in n:
		var p := _pose(a, a.length * f / n)
		var g := _solve(p)
		for S in under:
			under[S].append(_sole(g, S))
		frames.append(p)
	for f in n:
		var p: Dictionary = frames[f]
		for pass_i in 2:
			var g := _solve(p)
			for S in under:
				var low := 0.0
				for k in range(-2, 3):
					low += float(under[S][posmod(f + k, n)]) / 5.0
				if pass_i == 1:
					low = _sole(g, S)
				_leg(p, S, _place(g, S + "_Foot") - Vector3(0, low, 0), _way(g, S + "_Foot"))
	return _bake(frames, a.length)[0]


func _stand(w: Dictionary) -> Animation:
	var body := _clip(w.body)
	var frames := []
	for f in roundi(body.length * FPS / 3.0):
		var p := _pose(body, f * 3.0 / FPS)
		if w.has("head"):
			_turn(p, "Head1", Quaternion(Vector3.RIGHT, deg_to_rad(float(w.head))))
		for bone in ["Spine", "Spine1"]:
			if w.has("lean"):
				_turn(p, bone, _about(Vector3.BACK, float(w.guard) * 0.5) * _about(Vector3.RIGHT, float(w.lean) * 0.5))
		frames.append(p)
	if w.has("arms"):
		# (another clip's arms, as they lie on his chest there)
		var from := _pose(_clip(w.arms), 0.0)
		for bone in from:
			if ["Clavicle", "UpperArm", "Forearm", "Hand", "Finger"].any(func(k): return String(bone).contains(k)):
				for p in frames:
					p[bone] = from[bone]
	else:
		_hold(frames, String(w.hands))
	# At a console his hands work the keys in bursts, one and then the other.
	for f in frames.size():
		var u := TAU * f / float(frames.size())
		for e in [["L_Forearm", 0.0, 31.0], ["R_Forearm", PI, 37.0]]:
			var k := float(w.get("tap", 0.0)) * maxf(0.0, sin(u * 2.0 + float(e[1])) + 0.35)
			if k > 0.0:
				_turn(frames[f], e[0], Quaternion(Vector3.RIGHT, deg_to_rad(k * sin(u * float(e[2])))))
				_turn(frames[f], e[0], Quaternion(Vector3.UP, deg_to_rad(k * 0.8 * sin(u * 5.0 + float(e[1])))))
	return _bake(frames, body.length)[0]


func _hold(frames: Array, what: String) -> void:
	if LAID.has(what):
		_lay(frames, LAID[what])
	else:
		_hands(frames, HANDS[what], what)


## Hands laid on himself, by the same reach the game uses, every frame.
func _lay(frames: Array, to: Dictionary) -> void:
	for p in frames:
		var g := _solve(p)
		for i in _names.size():
			_sk.set_bone_pose_rotation(i, p.get(_names[i], (_rests[i] as Transform3D).basis.get_rotation_quaternion()))
		_sk.set_bone_pose_position(_i["Pelvis"], p.pos)
		for s in to:
			var e: Array = to[s]
			var side := 1.0 if s == "l" else -1.0
			var i: int = _i[e[5]]
			var moved := _xf * (g[i] as Transform3D) * _sk.get_bone_global_rest(i).affine_inverse() * _xf.affine_inverse()
			var b := moved.basis.orthonormalized()
			var v := []
			for k in [1, 2, 3]:
				v.append(b * ((e[k] as Vector3) * Vector3(side, 1, 1)).normalized())
			var at: Vector3
			if e[0] is String:
				var o := "R" if s == "l" else "L"
				at = _xf * _sk.get_bone_global_pose(_i[o + "_Forearm"]).origin + b * Vector3(0.0, -0.075, 0.02)
			else:
				at = moved * ((e[0] as Vector3) * Vector3(side, 1, 1))
			_rig.lay_hand(s, _rig.global_transform * at, v[0], v[1], v[2], e[4])
		for bone: String in _i:
			if ["UpperArm", "Forearm", "Hand", "Finger"].any(func(k): return bone.contains(k)) and (bone.begins_with("L_") and to.has("l") or bone.begins_with("R_") and to.has("r")):
				p[bone] = _sk.get_bone_pose_rotation(_i[bone])


## His hands stay put while he walks, going with his chest.
func _hands(frames: Array, to: Dictionary, what: String) -> void:
	for s in to:
		var S := String(s).to_upper()
		var side := 1.0 if s == "l" else -1.0
		var held := {}
		var p: Dictionary = (frames[0] as Dictionary).duplicate()
		# (his chest square to the front while they're placed)
		for bone in SPINE:
			if p.has(bone):
				p[bone] = _mean(frames.map(func(q): return q[bone]))
		var up: Vector3 = to[s][0]
		var fo: Vector3 = to[s][1]
		_aim(p, S + "_UpperArm", S + "_Forearm", Vector3(up.x * side, up.y, up.z))
		_aim(p, S + "_Forearm", S + "_Hand", Vector3(fo.x * side, fo.y, fo.z))
		if what == "carry":
			_roll_palm(p, S, Vector3(-side, 0.4, 0))   # (in towards it)
		for bone in [S + "_Clavicle", S + "_UpperArm", S + "_Forearm", S + "_Hand"]:
			held[bone] = p[bone]
		for q in frames:
			for bone in held:
				q[bone] = held[bone]


## Roll his forearm so the palm faces dir.
func _roll_palm(p: Dictionary, S: String, dir: Vector3) -> void:
	var g := _solve(p)
	var hand := _place(g, S + "_Hand")
	var along := (hand - _place(g, S + "_Forearm")).normalized()
	var across := (_place(g, S + "_Finger1") - _place(g, S + "_Finger4")).normalized()
	var reach := (_place(g, S + "_Finger2") - hand).normalized()
	var palm := across.cross(reach) * (1.0 if S == "L" else -1.0)
	var a := (palm - along * palm.dot(along)).normalized()
	var b := (dir - along * dir.dot(along)).normalized()
	_turn(p, S + "_Forearm", Quaternion(along, a.signed_angle_to(b, along)))


func _lowest(g: Array) -> float:
	return minf(_place(g, "L_Toe0").y, _place(g, "R_Toe0").y)


func _bake(frames: Array, secs: float) -> Array:
	var a := Animation.new()
	a.length = secs
	a.loop_mode = Animation.LOOP_LINEAR
	var n := frames.size()
	for bone in frames[0]:
		var pos: bool = bone == "pos"
		var t := a.add_track(Animation.TYPE_POSITION_3D if pos else Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(".:" + VB + ("Pelvis" if pos else String(bone))))
		for f in n + 1:
			var v = frames[f % n][bone]
			if pos:
				a.position_track_insert_key(t, secs * f / n, v)
			else:
				a.rotation_track_insert_key(t, secs * f / n, v)
	# How fast the deck goes by under whichever foot is on it.
	var v := []
	for f in n:
		var g0 := _solve(frames[f])
		var g1 := _solve(frames[(f + 1) % n])
		var foot := "L_Toe0" if _place(g0, "L_Toe0").y < _place(g0, "R_Toe0").y else "R_Toe0"
		v.append((_place(g0, foot).z - _place(g1, foot).z) * n / secs)
	v.sort()
	return [a, v[n / 2]]
