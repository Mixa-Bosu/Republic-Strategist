extends SceneTree
const FPS := 60.0
const VB := "ValveBiped.Bip01_"
const PLACE := -1                # the key of the hips' place in a pose

## Whom it is for: his model, how large and where the game stands it, his run,
## where the clips go, and how fast he wades (metres a second, seconds a stride).
const MEN := {
	"clone": {"model": "clone_unassigned.fbx", "size": 1.2369, "at": Vector3(-0.003, 0.0026, 0.0776), "run": "loco/run_forward", "to": "trench", "wade": [2.6, 0.80]},
	"b1": {"model": "droid_b1.fbx", "size": 1.2928, "at": Vector3(-0.0016, 0.0035, 0.0292), "run": "droid_b1/run_forward", "to": "trench_b1", "wade": [2.4, 0.78]},
	"b2": {"model": "droid_b2.fbx", "size": 1.4491, "at": Vector3(-0.0031, 0.0001, 0.0518), "run": "droid_b2/run_forward", "to": "trench_b2", "wade": [1.75, 0.98]},
	"commando": {"model": "droid_commando.glb", "size": 1.0829, "at": Vector3(-0.0001, -0.0042, 0.0151), "run": "droid_commando/run_forward", "to": "trench_commando", "wade": [3.0, 0.72]},
	"tactical": {"model": "droid_tactical.glb", "size": 1.0071, "at": Vector3(-0.0001, -0.0071, -0.0028), "run": "droid_tactical/run_forward", "to": "trench_tactical", "wade": [2.4, 0.86]},
}

var _rig: Node3D
var _clips := {}
var _sk: Skeleton3D
var _to: Transform3D
var _size := 1.0
var _run := ""
var _parent := PackedInt32Array()
var _rest: Array[Quaternion] = []       # each bone's own turn at rest
var _rest_w: Array[Quaternion] = []     # ... and the way it lies in his space
var _rest_at := PackedVector3Array()


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for kind in MEN:
		if not only.is_empty() and not only.has(kind):
			continue
		_take(kind)
		var lib := AnimationLibrary.new()
		var moves: Dictionary = _moves(kind)
		for key in moves:
			lib.add_animation(key, _made(moves[key]))
		lib.add_animation("wade_run", _wade(MEN[kind].wade[0], MEN[kind].wade[1]))
		var out := "res://assets/anims/%s.res" % MEN[kind].to
		print("saved ", out, " err=", ResourceSaver.save(lib, out, ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list())
		_rig.free()
	quit()


func _take(kind: String) -> void:
	var e: Dictionary = MEN[kind]
	_rig = (load("res://assets/models/" + String(e.model)) as PackedScene).instantiate()
	_sk = _rig.find_children("*", "Skeleton3D", true, false)[0]
	_to = Transform3D.IDENTITY
	var n: Node = _sk
	while n != null:
		if n is Node3D and n != _rig:
			_to = (n as Node3D).transform * _to
		n = n.get_parent()
	_to = Transform3D(Basis.from_scale(Vector3.ONE * float(e.size)), e.at) * _to
	_size = _to.basis.get_scale().x
	_parent.clear()
	_rest.clear()
	_rest_w.clear()
	_rest_at.clear()
	_run = MEN[kind].run
	var turned := _to.basis.orthonormalized().get_rotation_quaternion()
	for i in _sk.get_bone_count():
		_parent.append(_sk.get_bone_parent(i))
		_rest.append(_sk.get_bone_rest(i).basis.get_rotation_quaternion())
		_rest_w.append((turned * _sk.get_bone_global_rest(i).basis.get_rotation_quaternion()).normalized())
		_rest_at.append(_to * _sk.get_bone_global_rest(i).origin)


func _clip(path: String) -> Animation:
	if not _clips.has(path):
		_clips[path] = (load("res://assets/anims/%s.res" % path.get_slice("/", 0)) as AnimationLibrary).get_animation(path.get_slice("/", 1))
	return _clips[path]


func _b(nm: String) -> int:
	return _sk.find_bone(VB + nm)


## A clip's pose at a time: {bone: its own turn, PLACE: where his hips are, in metres}.
func _pose(clip: String, t: float) -> Dictionary:
	var a := _clip(clip)
	var p := {PLACE: _rest_at[_b("Pelvis")]}
	for i in _rest.size():
		p[i] = _rest[i]
	for tr in a.get_track_count():
		var i := _sk.find_bone(String(a.track_get_path(tr)).get_slice(":", 1))
		if i == -1:
			continue
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			p[i] = a.rotation_track_interpolate(tr, fposmod(t, a.length))
		elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D and i == _b("Pelvis"):
			p[PLACE] = _to * a.position_track_interpolate(tr, fposmod(t, a.length))
	return p


## Where every bone is and how it is turned, in his space: [places, turns].
func _stand(p: Dictionary) -> Array:
	var pos := PackedVector3Array()
	var rot: Array[Quaternion] = []
	var turned := _to.basis.orthonormalized().get_rotation_quaternion()
	var hips := _b("Pelvis")
	for i in _rest.size():
		var u := _parent[i]
		if i == hips:
			pos.append(p[PLACE])
		else:
			pos.append(pos[u] + rot[u] * (_sk.get_bone_rest(i).origin * _size) if u != -1 else _to * _sk.get_bone_rest(i).origin)
		rot.append(((rot[u] if u != -1 else turned) * (p[i] as Quaternion)).normalized())
	return [pos, rot]


# ================================================================ his body

## Turn a bone and all that hangs on it, in his own space.
func _spin(p: Dictionary, i: int, q: Quaternion) -> void:
	var u := _parent[i]
	var rot: Array = _stand(p)[1]
	var above: Quaternion = rot[u] if u != -1 else _to.basis.orthonormalized().get_rotation_quaternion()
	p[i] = (above.inverse() * q * (rot[i] as Quaternion)).normalized()


## ... to stand exactly so.
func _set_turn(p: Dictionary, i: int, turned: Quaternion) -> void:
	var u := _parent[i]
	var rot: Array = _stand(p)[1]
	var above: Quaternion = rot[u] if u != -1 else _to.basis.orthonormalized().get_rotation_quaternion()
	p[i] = (above.inverse() * turned).normalized()


## Degrees forward, round to his left, and over to his left.
static func _by(nod: float, to_left := 0.0, tilt := 0.0) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(to_left)) * Quaternion(Vector3.RIGHT, deg_to_rad(nod)) * Quaternion(Vector3.BACK, deg_to_rad(-tilt))


## The bone points at a place: its child ends up on the line there.
func _aim(p: Dictionary, nm: String, child: String, to: Vector3) -> void:
	var st: Array = _stand(p)
	var from: Vector3 = st[0][_b(nm)]
	_spin(p, _b(nm), Quaternion(((st[0][_b(child)] as Vector3) - from).normalized(), (to - from).normalized()))


## Two bones reach for a place, bending towards `out`.
func _reach(p: Dictionary, a: String, c: String, e: String, to: Vector3, out: Vector3) -> void:
	var from: Vector3 = _stand(p)[0][_b(a)]
	var la := _rest_at[_b(a)].distance_to(_rest_at[_b(c)])
	var lc := _rest_at[_b(c)].distance_to(_rest_at[_b(e)])
	var d := to - from
	var far := clampf(d.length(), absf(la - lc) + 0.02, (la + lc) * 0.998)
	d = d.normalized()
	out = (out - d * out.dot(d)).normalized()
	var cosine := (la * la + far * far - lc * lc) / (2.0 * la * far)
	_aim(p, a, c, from + d * la * cosine + out * la * sqrt(maxf(0.0, 1.0 - cosine * cosine)))
	_aim(p, c, e, from + d * far)


## His ankle at a place, his boot turned heel up by `heel` degrees and its toe out.
func _boot(p: Dictionary, s: String, at: Vector3, heel: float, toe_out: float, knee_out: float) -> void:
	var side := 1.0 if s == "L_" else -1.0
	_reach(p, s + "Thigh", s + "Calf", s + "Foot", at, Vector3(side * knee_out, 0.0, 1.0))
	_set_turn(p, _b(s + "Foot"), Quaternion(Vector3.UP, deg_to_rad(side * toe_out)) * Quaternion(Vector3.RIGHT, deg_to_rad(heel)) * _rest_w[_b(s + "Foot")])


## His palm at a place, the fingers along `along`, w of the way there from
## where the clip has it. open: his fingers straight.
func _palm_on(p: Dictionary, s: String, to: Vector3, along: Vector3, palm: Vector3, elbow: Vector3, w: float, open := true) -> void:
	if w <= 0.001:
		return
	var had := {}
	for i in _rest.size():
		var nm := _sk.get_bone_name(i).trim_prefix(VB + s)
		if nm in ["UpperArm", "Forearm", "Hand"] or nm.begins_with("Finger"):
			had[i] = p[i]
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	_reach(p, s + "UpperArm", s + "Forearm", s + "Hand", to - along * 0.075 - palm * 0.03, elbow)
	var hand := _b(s + "Hand")
	var along0 := (_rest_at[_b(s + "Finger2")] - _rest_at[hand]).normalized()
	var thumb := _rest_at[_b(s + "Finger1")] - _rest_at[_b(s + "Finger2")]
	var palm0 := (along0.cross(thumb) if s == "L_" else thumb.cross(along0)).normalized()
	var to_b := Basis(along, palm, along.cross(palm))
	var from_b := Basis(along0, palm0, along0.cross(palm0))
	_set_turn(p, hand, (to_b * from_b.inverse()).get_rotation_quaternion() * _rest_w[hand])
	for i in had:
		if open and "Finger" in _sk.get_bone_name(i):
			p[i] = _rest[i]
		p[i] = (had[i] as Quaternion).slerp(p[i], w)


# ================================================================ marks

## Where a line of [[seconds, value, value...], ...] is at `t`, value number k.
## It never overshoots a mark, and two marks alike hold him still between them.
static func _on(line: Array, t: float, k := 1) -> float:
	var n := line.size()
	if t <= float(line[0][0]):
		return float(line[0][k])
	if t >= float(line[n - 1][0]):
		return float(line[n - 1][k])
	var i := 0
	while float(line[i + 1][0]) <= t:
		i += 1
	var x0 := float(line[i][0])
	var h := float(line[i + 1][0]) - x0
	var u := (t - x0) / h
	var a := float(line[i][k])
	var c := float(line[i + 1][k])
	return a * (1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u) + c * u * u * (3.0 - 2.0 * u) \
			+ h * (_slope(line, i, k) * u * (1.0 - u) * (1.0 - u) - _slope(line, i + 1, k) * u * u * (1.0 - u))


## How steep that line runs through its mark i.
static func _slope(line: Array, i: int, k: int) -> float:
	var way := func(j: int) -> float: return (float(line[j + 1][k]) - float(line[j][k])) / (float(line[j + 1][0]) - float(line[j][0]))
	if i == 0:
		return way.call(0)
	if i == line.size() - 1:
		return way.call(i - 1)
	var a: float = way.call(i - 1)
	var c: float = way.call(i)
	if a * c <= 0.0:
		return 0.0
	var ha := float(line[i][0]) - float(line[i - 1][0])
	var hc := float(line[i + 1][0]) - float(line[i][0])
	return 3.0 * (ha + hc) / ((2.0 * hc + ha) / a + (hc + 2.0 * ha) / c)


# ================================================================ a move

## What `m` says, as a clip. Everything in it is in metres from the lip: z
## ahead of it, y up from the trench floor.
##   time          seconds
##   base          [from, to]: the seconds of his run under it, one stride of it
##   ahead, up     where he himself is (the game moves him along these): z, and how much of the way up or down is behind him
##   hips          their height; side, fore: how far they are off where the run has them
##   lean          hips, back and head bent forward (degrees); turn: hips and back round to his left; tilt: over to his left
##   l, r          his boots: ankle z, y, heel up (degrees), x. The run has them at both ends
##   arms          both arms swung down (degrees; less than 0: up)
##   hand          his left palm: x, y, z and how far it is there
##   hand_r        his right one, when he has nothing in it; elbow: the way they bend
##   gun           his right hand, from his chest: x, y, z and how far it is there
func _made(m: Dictionary) -> Animation:
	var a := Animation.new()
	a.length = m.time
	var tracks := {}
	var ends := []
	for e in 2:
		var p := _pose(_run, m.base[e])
		var st: Array = _stand(p)
		var node := Vector3(0, _on(m.up, m.time * e) * float(m.rise), _on(m.ahead, m.time * e))
		var out := {"hips": p[PLACE].y + node.y}
		for s in ["l", "r"]:
			var i := _b(s.to_upper() + "_Foot")
			var at: Vector3 = st[0][i] + node
			var toes: Vector3 = (st[1][i] as Quaternion) * _rest_w[i].inverse() * Vector3.BACK
			out[s] = [m.time * e, at.z, at.y, rad_to_deg(atan2(-toes.y, toes.z)), at.x]
		ends.append(out)
	var hips: Array = [[0.0, ends[0].hips]] + m.hips + [[m.time, ends[1].hips]]
	var feet := {}
	for s in ["l", "r"]:
		feet[s] = [ends[0][s]] + m[s] + [ends[1][s]]
	var ahead := PackedFloat32Array()
	var up := PackedFloat32Array()
	var hand := PackedFloat32Array()
	var frames := roundi(float(m.time) * FPS)
	for f in frames + 1:
		var t: float = float(m.time) * f / frames
		var p := _pose(_run, lerpf(m.base[0], m.base[1], t / float(m.time)))
		var node := Vector3(0, _on(m.up, t) * float(m.rise), _on(m.ahead, t))
		ahead.append(node.z)
		up.append(_on(m.up, t))
		p[PLACE] = Vector3(p[PLACE].x + _on(m.side, t), _on(hips, t) - node.y, p[PLACE].z + _on(m.fore, t))
		var turned := _on(m.turn, t)
		var tilt := _on(m.tilt, t)
		_spin(p, _b("Pelvis"), _by(_on(m.lean, t), turned * 0.5, tilt * 0.5))
		for part in [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35]]:
			_spin(p, _b(part[0]), _by(_on(m.lean, t, 2) * part[1], turned * part[1], tilt * part[1]))
		for part in [["Neck1", 0.35], ["Head1", 0.65]]:
			_spin(p, _b(part[0]), _by(_on(m.lean, t, 3) * part[1], -turned * part[1], -tilt * part[1]))
		for s in ["L_UpperArm", "R_UpperArm"]:
			_spin(p, _b(s), _by(_on(m.arms, t)))
		for s in ["l", "r"]:
			_boot(p, s.to_upper() + "_", Vector3(_on(feet[s], t, 4), _on(feet[s], t, 2), _on(feet[s], t)) - node, _on(feet[s], t, 3), 6.0, 0.12)
		var chest: Quaternion = (_stand(p)[1][_b("Spine2")] as Quaternion) * _rest_w[_b("Spine2")].inverse()
		_palm_on(p, "R_", _stand(p)[0][_b("Spine2")] + chest * Vector3(_on(m.gun, t), _on(m.gun, t, 2), _on(m.gun, t, 3)), chest * Vector3(0.15, 0.1, 1.0), chest * Vector3(1.0, 0.1, 0.1), chest * Vector3(-0.7, -1.0, -0.5), _on(m.gun, t, 4), false)
		_palm_on(p, "L_", Vector3(_on(m.hand, t), _on(m.hand, t, 2), _on(m.hand, t, 3)) - node, Vector3(-0.25, 0.0, 1.0), Vector3.DOWN, m.get("elbow", Vector3(0.9, 0.25, -0.7)), _on(m.hand, t, 4))
		if m.has("hand_r"):
			_palm_on(p, "R_", Vector3(_on(m.hand_r, t), _on(m.hand_r, t, 2), _on(m.hand_r, t, 3)) - node, Vector3(0.25, 0.0, 1.0), Vector3.DOWN, (m.elbow as Vector3) * Vector3(-1, 1, 1), _on(m.hand_r, t, 4))
		hand.append(_on(m.hand, t, 4))
		_key(a, tracks, t, p)
	a.set_meta("ahead", ahead)
	a.set_meta("up", up)
	a.set_meta("hand", hand)
	a.set_meta("base", m.base)
	return a


func _key(a: Animation, tracks: Dictionary, t: float, p: Dictionary) -> void:
	for i: int in p:
		if not tracks.has(i):
			tracks[i] = a.add_track(Animation.TYPE_POSITION_3D if i == PLACE else Animation.TYPE_ROTATION_3D)
			a.track_set_path(tracks[i], NodePath(".:" + _sk.get_bone_name(_b("Pelvis") if i == PLACE else i)))
		if i == PLACE:
			a.position_track_insert_key(tracks[i], t, _to.affine_inverse() * (p[i] as Vector3))
		else:
			a.rotation_track_insert_key(tracks[i], t, p[i])


## Through deep mud: his run, slower, bent forward, and every boot has to be
## pulled straight up out of it before it can go ahead. meta "speed": how fast
## the ground goes by under his boots.
const STANDS := 0.21         # half the part of a stride that a boot is on the ground
func _wade(speed: float, time: float) -> Animation:
	var a := Animation.new()
	a.length = time
	a.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	var frames := roundi(time * 30.0)
	var hips: Vector3 = _pose(_run, 0.233)[PLACE]
	var half := speed * time * STANDS
	for f in frames + 1:
		var u := float(f % frames) / frames           # 0: he stands on his left leg
		var p := _pose(_run, 0.267 + 0.5 * u)
		p[PLACE] = Vector3(p[PLACE].x + 0.045 * cos(TAU * u), hips.y - 0.015 + 0.035 * cos(2.0 * TAU * (u - 0.17)), hips.z)
		_spin(p, _b("Pelvis"), _by(5.0, 0.0, -2.5 * cos(TAU * u)))
		for part in [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35]]:
			_spin(p, _b(part[0]), _by((9.0 - 4.0 * cos(2.0 * TAU * (u - 0.2))) * part[1], 0.0, 5.0 * cos(TAU * u) * part[1]))
		for part in [["Neck1", 0.35], ["Head1", 0.65]]:
			_spin(p, _b(part[0]), _by(-11.0 * part[1]))
		for s in ["L_", "R_"]:
			var side := 1.0 if s == "L_" else -1.0
			_spin(p, _b(s + "UpperArm"), _by(-7.0))
			var v := fposmod(u + (0.0 if s == "L_" else 0.5) + STANDS, 1.0)
			var z := half - 2.0 * half * v / (2.0 * STANDS)
			var up := 0.0
			var heel := maxf(0.0, v / (2.0 * STANDS) - 0.6) * 60.0
			if v > 2.0 * STANDS:
				var w := (v - 2.0 * STANDS) / (1.0 - 2.0 * STANDS)
				var back := -2.0 * half / (2.0 * STANDS) * (1.0 - 2.0 * STANDS)
				z = lerpf(-half, half, w * w * (3.0 - 2.0 * w)) + back * w * (1.0 - w) * (1.0 - 2.0 * w)
				up = 0.30 * sin(PI * pow(w, 0.72))
				heel = lerpf(24.0, 62.0, smoothstep(0.0, 0.28, w)) * (1.0 - smoothstep(0.3, 0.85, w)) - 6.0 * smoothstep(0.7, 1.0, w) * (1.0 - smoothstep(0.92, 1.0, w))
			_boot(p, s, Vector3(side * 0.085 * _rest_at[_b("L_Thigh")].x / 0.0887, _rest_at[_b("L_Foot")].y + up + 0.03 * heel / 60.0, hips.z + z), heel, 8.0, 0.16)
		_key(a, tracks, time * f / frames, p)
	a.set_meta("speed", speed)
	return a


const NONE := [[0.0, 0.0]]
const DEEP := 1.1            # (Trenches.DEEP)
const OUT := 1.25            # the ground a step on, where the spoil lies

func _moves(kind: String) -> Dictionary:
	var out := {}
	# (Over a bare lip, and over one with sandbags on it.)
	for bags in ["", "_bags"]:
		var top := 0.30 if bags != "" else 0.04
		var at := 0.18 if bags != "" else 0.24
		match kind:
			"clone":
				out["climb" + bags] = _up(top, at)
				out["drop" + bags] = _down(top, -at)
			"b1":
				out["climb" + bags] = _fit(_b1_up(top, at))
				out["drop" + bags] = _fit(_b1_down(top, -at))
			"b2":
				out["climb" + bags] = _b2_up(top, at)
				out["drop" + bags] = _fit(_b2_down(top, -at))
			"commando":
				out["climb" + bags] = _fit(_quicker(_up(top, at), 0.80))
				out["drop" + bags] = _fit(_quicker(_down(top, -at), 0.86))
			"tactical":
				out["climb" + bags] = _fit(_quicker(_up(top, at), 1.12))
				out["drop" + bags] = _fit(_quicker(_down(top, -at), 1.08))
	return out


## The same in k times the seconds.
func _quicker(m: Dictionary, k: float) -> Dictionary:
	m.time = float(m.time) * k
	for key in m:
		if m[key] is Array and m[key][0] is Array:
			m[key] = (m[key] as Array).map(func(e): return [float(e[0]) * k] + e.slice(1))
	return m


## Marks made for a clone, on a droid's legs: its hips are higher or lower, its
## ankles thicker, its feet further apart, and the clips stand it elsewhere.
func _fit(m: Dictionary) -> Dictionary:
	var hips: Vector3 = _pose(_run, 0.233)[PLACE]
	var ankle := _rest_at[_b("L_Foot")].y - 0.103
	var wide := (_rest_at[_b("L_Thigh")].x - _rest_at[_b("Pelvis")].x) / 0.092
	m.hips = (m.hips as Array).map(func(e): return [e[0], float(e[1]) + hips.y - 0.78])
	for s in ["l", "r"]:
		m[s] = (m[s] as Array).map(func(e): return [e[0], e[1], float(e[2]) + ankle, e[3], float(e[4]) * wide])
	var t: float = m.time
	m.fore = [[0.0, 0.0], [t * 0.2, 0.08 - hips.z], [t * 0.75, 0.08 - hips.z], [t, 0.0]]
	return m


## A step vault: left palm on the lip, right boot up beside it, and through.
## top: how high over the lip he puts his boot down, at: how far in.
func _up(top: float, at: float) -> Dictionary:
	var on := DEEP + top + 0.10          # his ankle, his boot on the lip
	var grip := DEEP + maxf(top, 0.15) + 0.02
	return {"time": 0.94, "base": [0.27, 0.733], "rise": OUT,
		"ahead": [[0.0, -0.78], [0.1, -0.56], [0.22, -0.40], [0.34, -0.21], [0.46, 0.0], [0.58, 0.20], [0.72, 0.43], [0.94, 0.82]],
		"up": [[0.0, 0.0], [0.12, 0.0], [0.3, 0.3], [0.5, 0.72], [0.72, 0.96], [0.88, 1.0]],
		"hips": [[0.10, 0.73], [0.20, 0.90], [0.32, 1.26], [0.44, 1.52 + top * 0.7], [0.58, 1.73 + top * 0.5], [0.74, 1.93 + top * 0.2]],
		"side": [[0.0, 0.0], [0.34, 0.05], [0.56, 0.02], [0.92, 0.0]], "fore": NONE,
		"lean": [[0.0, 0.0, 0.0, 0.0], [0.14, 8.0, 10.0, -12.0], [0.34, 16.0, 24.0, -28.0], [0.48, 14.0, 22.0, -26.0], [0.66, 6.0, 12.0, -14.0], [0.92, 0.0, 0.0, 0.0]],
		"turn": [[0.0, 0.0], [0.28, -16.0], [0.5, -10.0], [0.8, 0.0]], "tilt": [[0.0, 0.0], [0.34, 9.0], [0.58, 4.0], [0.8, 0.0]], "arms": NONE,
		"r": [[0.12, -0.62, 0.32, 40.0, -0.12], [0.24, -0.32, 0.84, 20.0, -0.15], [0.35, at - 0.24, on + 0.18, 5.0, -0.14], [0.44, at - 0.05, on, 0.0, -0.11], [0.60, at - 0.05, on, 6.0, -0.11], [0.74, at, on + 0.08, 42.0, -0.11]],
		"l": [[0.12, -0.62, 0.13, 8.0, 0.08], [0.22, -0.57, 0.22, 48.0, 0.09], [0.34, -0.50, 0.55, 72.0, 0.10], [0.47, -0.27, 1.05 + top * 0.6, 66.0, 0.12], [0.58, 0.10, 1.42 + top, 40.0, 0.12], [0.70, 0.60, 1.62 + top * 0.5, 10.0, 0.10], [0.83, 1.02, OUT + 0.24, -8.0, 0.08]],
		"hand": [[0.0, 0.34, grip + 0.05, -0.12, 0.0], [0.10, 0.38, grip + 0.12, -0.10, 0.4], [0.21, 0.40, grip, at - 0.14, 1.0], [0.54, 0.40, grip, at - 0.14, 1.0], [0.72, 0.36, grip + 0.15, at, 0.0]],
		"gun": [[0.0, -0.24, -0.22, 0.24, 0.0], [0.2, -0.26, -0.22, 0.26, 0.9], [0.6, -0.26, -0.22, 0.26, 0.9], [0.86, -0.24, -0.22, 0.24, 0.0]]}


## He steps off the lip with his right boot, comes down on his left, and his
## knees take it. The rifle stays in both hands.
func _down(top: float, at: float) -> Dictionary:
	var on := DEEP + top + 0.11
	return {"time": 1.0, "base": [0.333, 0.85], "rise": 1.17,
		"ahead": [[0.0, -0.72], [0.1, -0.52], [0.22, -0.29], [0.34, -0.03], [0.46, 0.22], [0.58, 0.44], [0.72, 0.60], [1.0, 0.84]],
		"up": [[0.0, 1.0], [0.24, 1.0], [0.40, 0.70], [0.54, 0.16], [0.66, 0.0]],
		"hips": [[0.10, 2.0 + top * 0.3], [0.20, 1.93 + top * 0.6], [0.30, 1.78 + top * 0.6], [0.40, 1.52 + top * 0.3], [0.50, 1.17], [0.58, 0.88], [0.68, 0.66], [0.80, 0.68]],
		"side": NONE, "fore": [[0.0, 0.0], [0.6, 0.0], [0.72, 0.05], [1.0, 0.0]],
		"lean": [[0.0, 0.0, 0.0, 0.0], [0.22, 8.0, 8.0, 4.0], [0.46, -2.0, 0.0, 10.0], [0.58, 4.0, 6.0, 2.0], [0.70, 14.0, 20.0, -16.0], [0.86, 6.0, 9.0, -8.0], [1.0, 0.0, 0.0, 0.0]],
		"turn": NONE, "tilt": NONE, "arms": [[0.0, 0.0], [0.26, 0.0], [0.46, -16.0], [0.60, -4.0], [0.70, 10.0], [0.9, 0.0]],
		"r": [[0.10, at - 0.06, on, -4.0, -0.10], [0.20, at - 0.06, on, 6.0, -0.10], [0.30, at - 0.02, on + 0.06, 40.0, -0.10], [0.39, 0.04, on - 0.20, 58.0, -0.12], [0.49, 0.22, 0.70, 30.0, -0.15], [0.59, 0.33, 0.13, 8.0, -0.15], [0.74, 0.33, 0.13, 14.0, -0.15], [0.84, 0.45, 0.30, 42.0, -0.13]],
		"l": [[0.10, -0.80, 1.38, 50.0, 0.06], [0.21, -0.42, 1.60 + top * 0.5, 42.0, 0.09], [0.32, 0.04, 1.46 + top * 0.3, 12.0, 0.12], [0.42, 0.38, 0.86, 2.0, 0.13], [0.53, 0.60, 0.12, -2.0, 0.12], [0.84, 0.60, 0.12, 0.0, 0.10]],
		"hand": [[0.0, 0.3, 1.0, 0.0, 0.0]], "gun": [[0.0, 0.0, 0.0, 0.0, 0.0]]}


## A B1 throws itself at it: too much swing, a boot that catches on the lip,
## and three steps to find its balance again.
func _b1_up(top: float, at: float) -> Dictionary:
	var m := _up(top, at)
	m.lean = [[0.0, 0.0, 0.0, 0.0], [0.12, 2.0, -4.0, 6.0], [0.30, 20.0, 30.0, -34.0], [0.46, 16.0, 26.0, -20.0], [0.62, 18.0, 30.0, -30.0], [0.76, 22.0, 34.0, -22.0], [0.86, 8.0, 10.0, -14.0], [0.94, 0.0, 0.0, 0.0]]
	m.turn = [[0.0, 0.0], [0.26, -22.0], [0.48, -6.0], [0.66, 14.0], [0.80, 8.0], [0.94, 0.0]]
	m.tilt = [[0.0, 0.0], [0.32, 14.0], [0.54, 2.0], [0.70, -8.0], [0.94, 0.0]]
	m.hips = [[0.10, 0.70], [0.20, 0.90], [0.31, 1.32], [0.42, 1.60 + top * 0.6], [0.56, 1.72 + top * 0.5], [0.70, 1.80 + top * 0.2], [0.82, 1.86]]
	m.l = [[0.12, -0.62, 0.13, 8.0, 0.08], [0.21, -0.57, 0.24, 52.0, 0.09], [0.33, -0.52, 0.66, 80.0, 0.14], [0.46, -0.30, 1.10 + top * 0.7, 74.0, 0.17], [0.56, -0.08, 1.20 + top, 52.0, 0.15], [0.62, 0.02, 1.24 + top, 46.0, 0.13], [0.74, 0.66, 1.58 + top * 0.4, 20.0, 0.10], [0.84, 1.04, OUT + 0.18, -4.0, 0.08]]
	return m


## ... and drops in with its legs stiff: it folds in the middle, and springs back.
func _b1_down(top: float, at: float) -> Dictionary:
	var m := _down(top, at)
	m.lean = [[0.0, 0.0, 0.0, 0.0], [0.20, 10.0, 10.0, 6.0], [0.44, -8.0, -12.0, 18.0], [0.56, -2.0, -4.0, 8.0], [0.67, 16.0, 38.0, 14.0], [0.79, 2.0, -6.0, -14.0], [0.90, 2.0, 5.0, 2.0], [1.0, 0.0, 0.0, 0.0]]
	m.hips = [[0.10, 2.0 + top * 0.3], [0.20, 1.95 + top * 0.6], [0.30, 1.82 + top * 0.6], [0.40, 1.56 + top * 0.3], [0.50, 1.20], [0.58, 0.90], [0.67, 0.72], [0.78, 0.80], [0.90, 0.76]]
	m.tilt = [[0.0, 0.0], [0.36, -6.0], [0.60, 8.0], [0.78, -3.0], [1.0, 0.0]]
	m.arms = [[0.0, 0.0], [0.24, 0.0], [0.46, -34.0], [0.58, -20.0], [0.70, 16.0], [0.84, -4.0], [1.0, 0.0]]
	return m


## A B2 doesn't jump: both fists on the lip, it heaves itself up between them,
## gets one foot under it and straightens the leg.
func _b2_up(top: float, at: float) -> Dictionary:
	var on := DEEP + top + 0.18
	var grip := DEEP + maxf(top, 0.15) + 0.03
	return {"time": 1.5, "base": [0.27, 0.733], "rise": OUT,
		"ahead": [[0.0, -0.80], [0.15, -0.63], [0.35, -0.56], [0.55, -0.48], [0.75, -0.24], [0.95, 0.06], [1.15, 0.30], [1.5, 0.82]],
		"up": [[0.0, 0.0], [0.3, 0.0], [0.6, 0.35], [0.9, 0.68], [1.15, 0.94], [1.35, 1.0]],
		"hips": [[0.15, 0.86], [0.31, 0.78], [0.50, 1.14], [0.68, 1.46 + top * 0.6], [0.84, 1.56 + top * 0.7], [1.05, 1.86 + top * 0.6], [1.26, 2.10 + top * 0.2]],
		"side": [[0.0, 0.0], [0.6, 0.0], [0.85, -0.06], [1.15, -0.02], [1.5, 0.0]], "fore": NONE,
		"lean": [[0.0, 0.0, 0.0, 0.0], [0.30, 12.0, 20.0, -18.0], [0.60, 22.0, 26.0, -26.0], [0.84, 24.0, 26.0, -28.0], [1.08, 12.0, 16.0, -14.0], [1.5, 0.0, 0.0, 0.0]],
		"turn": [[0.0, 0.0], [0.7, -6.0], [1.0, 6.0], [1.5, 0.0]], "tilt": [[0.0, 0.0], [0.66, 6.0], [0.92, -6.0], [1.3, 0.0]], "arms": NONE,
		"r": [[0.14, -0.72, 0.36, 24.0, -0.18], [0.27, -0.58, 0.18, 0.0, -0.20], [0.42, -0.58, 0.21, 16.0, -0.20], [0.56, -0.50, 0.80, 24.0, -0.24], [0.69, at - 0.28, on + 0.16, 4.0, -0.24], [0.78, at - 0.06, on, 0.0, -0.21], [1.12, at - 0.06, on, 8.0, -0.20], [1.28, at + 0.02, on + 0.10, 42.0, -0.18]],
		"l": [[0.30, -0.64, 0.18, 0.0, 0.18], [0.45, -0.62, 0.24, 30.0, 0.19], [0.60, -0.60, 0.56, 62.0, 0.20], [0.78, -0.44, 0.98, 66.0, 0.21], [0.95, -0.18, 1.42 + top * 0.8, 58.0, 0.22], [1.08, 0.16, 1.58 + top, 34.0, 0.20], [1.22, 0.64, 1.66, 8.0, 0.17], [1.36, 1.02, OUT + 0.22, -6.0, 0.13]],
		"elbow": Vector3(1.0, 0.6, -0.35), "hand": [[0.0, 0.54, grip + 0.1, 0.0, 0.0], [0.14, 0.58, grip + 0.14, 0.14, 0.6], [0.28, 0.58, grip, 0.27, 1.0], [0.86, 0.58, grip, 0.27, 1.0], [1.12, 0.54, grip + 0.2, 0.4, 0.0]],
		"hand_r": [[0.0, -0.52, grip + 0.1, 0.0, 0.0], [0.18, -0.58, grip + 0.16, 0.14, 0.6], [0.33, -0.58, grip, 0.27, 1.0], [0.80, -0.58, grip, 0.27, 1.0], [1.04, -0.54, grip + 0.2, 0.4, 0.0]],
		"gun": [[0.0, 0.0, 0.0, 0.0, 0.0]]}


## ... and it walks off the edge, and lands like a safe.
func _b2_down(top: float, at: float) -> Dictionary:
	var m := _down(top, at)
	m.time = 1.12
	m.lean = [[0.0, 0.0, 0.0, 0.0], [0.24, 8.0, 10.0, 0.0], [0.46, 0.0, 2.0, 6.0], [0.58, 6.0, 8.0, 0.0], [0.72, 20.0, 28.0, -18.0], [0.90, 10.0, 14.0, -12.0], [1.12, 0.0, 0.0, 0.0]]
	m.hips = [[0.10, 2.0 + top * 0.3], [0.20, 1.92 + top * 0.6], [0.30, 1.76 + top * 0.6], [0.40, 1.50 + top * 0.3], [0.50, 1.15], [0.58, 0.86], [0.70, 0.56], [0.88, 0.64]]
	m.ahead = [[0.0, -0.72], [0.1, -0.52], [0.22, -0.29], [0.34, -0.03], [0.46, 0.22], [0.58, 0.42], [0.76, 0.55], [1.12, 0.84]]
	m.arms = [[0.0, 0.0], [0.26, 0.0], [0.46, -22.0], [0.60, -8.0], [0.72, 14.0], [1.0, 0.0]]
	m.r = (m.r as Array).slice(0, 6) + [[0.84, 0.33, 0.13, 10.0, -0.15], [0.96, 0.46, 0.28, 38.0, -0.13]]
	m.l = (m.l as Array).slice(0, 5) + [[0.96, 0.60, 0.12, 0.0, 0.10]]
	return m
