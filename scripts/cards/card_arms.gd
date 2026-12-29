class_name CardArms
extends RangeHands
## Your own arms at the card table, the same ones as in a lane of the range. This
## node is your eye (PlayerCards puts it there every frame): the left hand holds
## your cards before you, the right one comes up from below when there's
## something for it to do, and goes away again.
##
## What the right hand does is a list of moments (`_keys`): where it is by then
## and how its fingers are bent. A card it has goes where the hand goes; before
## and after, the card is CardTable's.
##
## Both hands are laid by their grip: the point where thumb and fingers meet,
## y from the thumb to the fingers, z the way the fingers go.

const HELD := Vector3(-0.60, -0.60, 0.62)    # your cards: across and up the screen (1 is its edge), and metres ahead
const LOWERED := 0.12          # how much further down you hold them while you've nothing to lay
const SPREAD := 0.27           # from one card in your hand to the next (radians) ...
const ROUND_IT := 0.115        # ... round a point this far under its middle
const OUT := 0.092             # metres a card is pushed up out of your hand for the other one
const REST := Vector3(0.24, -0.66, -0.36)    # your right hand while it has nothing to do, before your eyes
const REACH := 0.50            # further than this from its shoulder, and the shoulder comes after it
const SHOULDERS := {"l": Vector3(-0.20, -0.46, -0.10), "r": Vector3(0.18, -0.44, -0.16)}
const ELBOWS := {"l": Vector3(-0.55, -0.80, 0.15), "r": Vector3(1.0, -0.10, 0.20)}
const HOLD := Vector3(-0.006, -0.024, 0.35)  # the left grip on the middle card: to its right, up it, and the fingers' slant

# A grip, as the palm has it (palm: x across, y out of it, z along the fingers).
const GRIP := {
	"l": Transform3D(Basis(Vector3(-0.9806, 0.1792, 0.0797), Vector3(-0.0747, -0.7171, 0.6930), Vector3(0.1813, 0.6736, 0.7165)), Vector3(0.0117, 0.0470, 0.0341)),
	"r": Transform3D(Basis(Vector3(-0.9958, -0.0916, -0.0056), Vector3(0.0679, -0.7761, 0.6269), Vector3(-0.0618, 0.6239, 0.7790)), Vector3(-0.0083, 0.0472, 0.0443))}

# How the fingers are bent, joint by joint: the thumb, how far its first and
# last joints are turned besides (axis times radians), then the other four.
const FAN_HAND := [0.35, -0.19, -0.14, -0.03, 0.04, 0.29, 0.28, 0.47, -1.10, 0.63, 0.30, 0.13, 0.55, 0.29, 0.14, 0.50, 0.10, 0.25, 0.60, 0.20, 0.25]
const SHUT := [0.39, -0.14, -0.20, -0.18, 0.02, 0.27, -0.81, -0.67, -1.49, 0.53, 0.28, 0.12, 0.46, 0.27, 0.21, 0.40, 0.10, 0.25, 0.40, 0.30, 0.25]
const OPEN := [0.14, -0.14, -0.20, -0.18, 0.02, 0.27, -0.81, -0.67, -1.49, 0.31, 0.23, 0.12, 0.24, 0.22, 0.21, 0.18, 0.10, 0.25, 0.18, 0.30, 0.25]
const EASY := [0.10, -0.10, 0.0, -0.11, 0.01, 0.16, -0.49, -0.40, -0.89, 0.25, 0.25, 0.30, 0.32, 0.28, 0.30, 0.38, 0.30, 0.30, 0.42, 0.30, 0.30]
const FLAT := [0.05, -0.20, -0.10, -0.13, 0.01, 0.19, -0.57, -0.47, -1.04, 0.10, 0.10, 0.25, 0.10, 0.10, 0.25, 0.12, 0.12, 0.25, 0.12, 0.12, 0.25]
const FIST := [0.75, 0.75, 0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.95]

# Where the right grip is on a card: to the right as you see its face, up it,
# and the way the fingers lie across it (radians, from up it to that right).
const IN_FAN := Vector3(0.034, 0.050, -1.25)
const LAID := Vector3(0.030, 0.045, 0.65 - PI)
const TURN := Vector3(0.0, 0.045, 0.50 - PI)
const TURNED := Vector3(0.0, 0.045, -0.45 - PI)
const TILT := 0.50             # how steeply a card comes down on the table and off it
const SHOW := Vector3(-0.02, 0.20, 0.0)      # where you hold up a card you've turned, from where it lay

var table: CardTable
var fan := Transform3D.IDENTITY              # your cards before your eyes: the middle one, x its right, y up it, z to you
var below := 1.0                              # your left hand: 1 below the picture, 0 up with your cards
var want_below := 1.0
var low := 0.0
var _sway := Spring.new(9.0, 0.8)
var _was := Basis.IDENTITY
var _keys := []                              # [when, the grip then (Transform3D or what gives one; world), its fingers]
var _calls := []                             # [when, what]
var _t := 0.0
var _busy := false
var _right := Transform3D.IDENTITY           # the right grip now (world)
var _bent := PackedFloat64Array(EASY)
var _has: CardTable.Piece                    # the card it has, and where that goes when it lets go
var _to: CardTable.Pose
var _dark: MeshInstance3D                    # what they keep of the lamp's light, on the table
var _from := PackedVector4Array()            # as rods: from, to (as the table has them; w: how thick)
var _till := PackedVector4Array()


static func sat(at: CardTable) -> CardArms:
	var h := CardArms.new()
	h.name = "CardArms"
	h.table = at
	at.add_child(h)
	h._arms()
	# (nothing moves them on once they're where the cards are: no breath, no lean)
	for n in h._rig.skeleton().get_children():
		if n is SkeletonModifier3D:
			(n as SkeletonModifier3D).active = false
	h._sleeves()
	h._shadow_sheet()
	h._lit(h)
	h.visible = false
	return h


## The mess's own lamps are on them.
func _lit(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 1 << (RoomDressing.ANNEX_LAYER - 1)
	for c in n.get_children():
		_lit(c)


## The weave of the sleeves coarse enough to see it from here, their ends in
## the cuffs dark hide, and the buckles flat and dull: from up here you look at
## all of that from the front.
func _sleeves() -> void:
	for side in ["l", "r"]:
		var buckle: MeshInstance3D = (_cuffs[side] as Node3D).get_child(-1)
		buckle.position.z -= 0.0028
		buckle.material_override = ShipKit.metal(Color("26282b"), 0.35, 0.6)
	for mi: MeshInstance3D in _rig.find_children("suit*", "MeshInstance3D", true, false):
		for s in _ends(mi):
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			m.uv2_scale = Vector3.ONE * 11.0
			m.normal_scale = 2.0
			m.roughness = 0.95
			m.metallic_specular = 0.25


## What of the sleeves is before the wrist, or less than INSIDE behind it, gets
## surfaces of its own, after the others. How many others there are.
const INSIDE := 0.014          # metres; the cuff starts at CUFF

func _ends(mi: MeshInstance3D) -> int:
	var sk := _rig.skeleton()
	var wrists := []           # [where, which way the elbow is], as the mesh has them
	for side in ["l", "r"]:
		var at := []
		for bone in ["_hand", "_fore"]:
			for b in mi.skin.get_bind_count():
				if mi.skin.get_bind_name(b) == sk.get_bone_name(_rig._bone[side + bone]) or mi.skin.get_bind_bone(b) == _rig._bone[side + bone]:
					at.append(mi.skin.get_bind_pose(b).affine_inverse().origin)
					break
		wrists.append([at[0], (at[0] as Vector3).direction_to(at[1])])
	var was := mi.mesh as ArrayMesh
	var out := ArrayMesh.new()
	var end := []
	for s in was.get_surface_count():
		var a := was.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var parts := [PackedInt32Array(), PackedInt32Array()]
		for i in range(0, ix.size(), 3):
			var mid := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0
			var w: Array = wrists[0] if mid.distance_to(wrists[0][0]) < mid.distance_to(wrists[1][0]) else wrists[1]
			parts[1 if (mid - (w[0] as Vector3)).dot(w[1]) < INSIDE else 0].append_array(ix.slice(i, i + 3))
		for k in 2:
			if (parts[k] as PackedInt32Array).is_empty():
				continue
			var b := a.duplicate()
			b[Mesh.ARRAY_INDEX] = parts[k]
			if k == 1:
				end.append([b, was.surface_get_format(s)])
				continue
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, was.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			out.surface_set_material(out.get_surface_count() - 1, was.surface_get_material(s))
	var cloth := out.get_surface_count()
	for e in end:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[0], [], {}, int(e[1]) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		var hide := _skin("cuff", 0.8).duplicate() as StandardMaterial3D
		hide.albedo_color = Color(0.5, 0.5, 0.5)
		out.surface_set_material(out.get_surface_count() - 1, hide)
	mi.mesh = out
	return cloth


# ---------------------------------------------------------------- your cards

## Where a card in your hand is (world; as CardTable has a card's axes), `off`
## places to the right of the middle and `up` metres out of it.
func card(off: float, up: float) -> Transform3D:
	var a := off * SPREAD
	var way := Vector3(sin(a), cos(a), 0.0)
	var x := global_transform * fan * Transform3D(Basis(Vector3.BACK, -a), way * (ROUND_IT + up) + Vector3(0, -ROUND_IT, off * 0.0016 + 0.002 + minf(up, 0.02) * 0.1))
	return Transform3D(Basis(x.basis.y, -x.basis.z, -x.basis.x), x.origin)


## The same as a pose on the table, `flip` of it turned over its long side.
func pose_of(x: Transform3D, flip := 0.0) -> CardTable.Pose:
	var y := table.global_transform.affine_inverse() * x
	var o := CardTable.Pose.new()
	o.at = y.origin
	o.rot = (y.basis * Basis(Vector3.RIGHT, -flip)).get_rotation_quaternion()
	o.flip = flip
	return o


## `eye`: where your eyes are (world), fov and size of the picture.
func tick_at(eye: Transform3D, fov: float, size: Vector2, delta: float) -> void:
	global_transform = eye
	below = move_toward(below, want_below, delta / 0.42)
	visible = below < 1.0 or _busy
	_dark.visible = visible
	_rig.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	# (turn your head and your hands come after it)
	var turned := (_was.inverse() * eye.basis).get_euler() / maxf(delta, 0.001)
	_was = eye.basis
	_sway.go(Vector3(clampf(turned.y, -1.5, 1.5), clampf(turned.x, -1.5, 1.5), 0.0), delta)
	_breath += delta
	# (as big on the screen however far the view is in)
	var far := HELD.z * tan(deg_to_rad(PlayerCards.FOV) / 2.0) / tan(deg_to_rad(fov) / 2.0)
	var high := tan(deg_to_rad(fov) / 2.0) * far
	var k := smoothstep(0.0, 1.0, below)
	var at := Vector3(HELD.x * high * minf(size.x / maxf(size.y, 1.0), 2.0), (HELD.y - LOWERED * low - 1.15 * k) * high, -far + 0.06 * k)
	at += Vector3(_sway.x.x * 0.010, -_sway.x.y * 0.010 + 0.0022 * sin(_breath * 1.1), 0.0)
	fan = Transform3D(Basis.from_euler(Vector3(-0.10 - 0.5 * k, 0.16, 0.05 + _sway.x.x * 0.02 + 0.008 * sin(_breath * 0.7))), at)
	_act(delta)


## You get up: they go down out of the picture, or (`now`) are gone.
func stop(now := false) -> void:
	want_below = 1.0
	_drop()
	if now:
		below = 1.0
		_busy = false
		visible = false
		_dark.visible = false
		_rig.process_mode = Node.PROCESS_MODE_DISABLED
	elif _busy:
		_begin([[0.0, _rest, EASY], [0.35, _rest, EASY]], [])


# ---------------------------------------------------------------- your right hand

## The grip on a card at `c` (world; CardTable's: x to its top, y out of its back).
static func _grab(c: Transform3D, how: Vector3) -> Transform3D:
	var up := c.basis.x
	var right := c.basis.y.cross(up)
	var z := up * cos(how.z) + right * sin(how.z)
	return Transform3D(Basis(c.basis.y.cross(z), c.basis.y, z), c.origin + right * how.x + up * how.y)


## And the card in a grip.
static func _held_by(hand: Transform3D, how: Vector3) -> Transform3D:
	return hand * _grab(Transform3D.IDENTITY, how).affine_inverse()


## The grip on a card that lies at `c`, the hand's end of it up by TILT, and its
## lowest corner `over` the table.
static func _tilted(c: Transform3D, how: Vector3, tilt: float, over := 0.001) -> Transform3D:
	var g := _grab(c, how)
	g.basis = Basis(g.basis.x.normalized(), tilt) * g.basis
	var held := _held_by(g, how)
	var least := INF
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			least = minf(least, (held * Vector3(CardTable.LONG * x, 0.0, CardTable.WIDE * z)).y)
	g.origin.y += c.origin.y + over - least
	return g


static func _between(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)), a.origin.lerp(b.origin, k))


## Halfway from one lie of a card to another, that way round on which its back goes over to `side`.
static func _half_over(a: Basis, b: Basis, side: Vector3) -> Basis:
	var q := (b * a.inverse()).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var angle := q.get_angle()
	var axis := q.get_axis()
	if (Basis(axis, angle * 0.5) * a.y).dot(side) < 0.0:
		angle -= TAU
	return Basis(axis, angle * 0.5) * a


## Below the picture. The palm's own lie, before your eyes.
func _rest(fingers := Vector3(-0.25, 0.25, -0.9), palm := Vector3(-0.5, -0.8, -0.3)) -> Transform3D:
	return global_transform * Transform3D(Basis(_lying(fingers, palm)), REST) * (GRIP.r as Transform3D)


## What your right arm and the card in its hand cover of the screen: a row of boxes.
func covers(cam: Camera3D) -> Array:
	var out := []
	if not _busy:
		return out
	var wrist := _rig.bone_pos("r_hand")
	var elbow := _rig.bone_pos("r_fore")
	for p: Vector3 in [_right.origin, _right.origin.lerp(wrist, 0.5), wrist, wrist.lerp(elbow, 0.25), wrist.lerp(elbow, 0.5), wrist.lerp(elbow, 0.75)]:
		var far := -(cam.global_transform.affine_inverse() * p).z
		if far > 0.05:
			var half := Vector2.ONE * 0.036 / far / tan(deg_to_rad(cam.fov) / 2.0) * cam.get_viewport().get_visible_rect().size.y / 2.0
			out.append(Rect2(cam.unproject_position(p) - half, half * 2.0))
	if _has != null:
		var card := Rect2()
		for k in 4:
			var at := cam.unproject_position(table.global_transform * _has.node.transform * Vector3(CardTable.LONG * [0.5, 0.5, -0.5, -0.5][k], 0.0, CardTable.WIDE * [0.5, -0.5, -0.5, 0.5][k]))
			card = Rect2(at, Vector2(0.01, 0.01)) if k == 0 else card.expand(at)
		out.append(card)
	return out


func _begin(keys: Array, calls: Array) -> void:
	_drop()
	if _busy:
		var x := global_transform.affine_inverse() * _right
		keys[0] = [0.0, func(): return global_transform * x, _bent.duplicate()]
	_keys = keys
	_calls = calls
	_t = 0.0
	_busy = true


func _act(delta: float) -> void:
	if not _busy:
		return
	_t += delta
	var n := _keys.size()
	var i := 1
	while i < n - 1 and _t > float(_keys[i][0]):
		i += 1
	var vals := []
	var times := []
	for k in range(i - 2, i + 2):
		var e: Array = _keys[clampi(k, 0, n - 1)]
		times.append(float(e[0]))
		vals.append(_numbers(e, vals.back() if not vals.is_empty() else null))
	var v := _through(times, vals, _t)
	_right = Transform3D(Basis(Quaternion(v[3], v[4], v[5], v[6]).normalized()), Vector3(v[0], v[1], v[2]))
	_bent = v.slice(7)
	while not _calls.is_empty() and _t >= float(_calls[0][0]):
		(_calls.pop_front()[1] as Callable).call()
	if _t >= float(_keys[-1][0]):
		_busy = false


## A moment as one row: place, turn (the same way round as the one before it), fingers.
static func _numbers(e: Array, last: Variant) -> PackedFloat64Array:
	var x: Transform3D = e[1] if e[1] is Transform3D else e[1].call()
	var q := x.basis.get_rotation_quaternion()
	if last != null and q.dot(Quaternion(last[3], last[4], last[5], last[6])) < 0.0:
		q = -q
	var out := PackedFloat64Array([x.origin.x, x.origin.y, x.origin.z, q.x, q.y, q.z, q.w])
	out.append_array(PackedFloat64Array(e[2]))
	return out


## Between the second and the third of four moments, smoothly through all of them.
static func _through(times: Array, vals: Array, t: float) -> PackedFloat64Array:
	var a: PackedFloat64Array = vals[1]
	var b: PackedFloat64Array = vals[2]
	var long: float = times[2] - times[1]
	var before: float = times[1] - times[0]
	var after: float = times[3] - times[2]
	var s := clampf((t - times[1]) / long, 0.0, 1.0)
	var h := 3.0 * s * s - 2.0 * s * s * s
	var h0 := (s * s * s - 2.0 * s * s + s) * long
	var h1 := (s * s * s - s * s) * long
	var out := PackedFloat64Array()
	out.resize(a.size())
	for k in a.size():
		var goes := (b[k] - a[k]) / long
		var came: float = (a[k] - vals[0][k]) / before if before > 0.0 else 0.0
		var next: float = (vals[3][k] - b[k]) / after if after > 0.0 else 0.0
		var m0 := 2.0 * came * goes / (came + goes) if came * goes > 0.0 else 0.0
		var m1 := 2.0 * goes * next / (goes + next) if goes * next > 0.0 else 0.0
		out[k] = lerpf(a[k], b[k], h) + h0 * m0 + h1 * m1
	return out


func _takes(p: CardTable.Piece, to: CardTable.Pose, where: Callable) -> void:
	_has = p
	_to = to
	p.stop()
	p.home = to
	p.follow = where


## It lets go, and the card falls the last bit.
func _lets_go(secs: float) -> void:
	if _has == null:
		return
	var p := _has
	_has = null
	p.follow = Callable()
	p.pose = pose_of(table.global_transform * p.pose.xf(), _to.flip)
	p.go(_to, secs)


## Something else came up while it still had a card.
func _drop() -> void:
	_lets_go(0.25)


static func _ease(from: float, secs: float, t: float) -> float:
	return smoothstep(0.0, 1.0, (t - from) / secs)


## Card `p` out of your hand and onto the table, `to` there (as CardTable has
## it). `off`, `up`: see `card`. How long till it lies.
func lay(p: CardTable.Piece, off: float, up: float, to: CardTable.Pose) -> float:
	var ahead := table.global_basis.x
	var right := table.global_basis.z
	var on := _tilted(table.global_transform * to.xf(), LAID, TILT)
	var from := func() -> Transform3D: return _grab(card(off, OUT), IN_FAN)
	_begin([
		[0.0, _rest, EASY],
		[0.32, func(): return (from.call() as Transform3D).translated(global_basis * Vector3(0.045, -0.03, -0.004)), OPEN],
		[0.44, from, SHUT],
		[0.49, from, SHUT],
		[0.72, func(): return _midway(from.call(), on), SHUT],
		[0.98, on, SHUT],
		[1.02, on, SHUT],
		[1.16, on.translated(Vector3(0, 0.018, 0) - ahead * 0.05 + right * 0.03), OPEN],
		[1.66, _rest, EASY]], [
		[1.02, _lets_go.bind(0.10)]])
	_takes(p, to, func() -> CardTable.Pose:
		if _t < 0.46:
			return pose_of(card(off, lerpf(up, OUT, _ease(0.06, 0.34, _t))))
		return pose_of(_held_by(_right, IN_FAN.lerp(LAID, _ease(0.50, 0.44, _t)))))
	return 1.08


static func _midway(from: Transform3D, on: Transform3D) -> Transform3D:
	var x := _between(from, on, 0.42)
	x.origin = from.origin.lerp(on.origin, 0.5) + Vector3(0, 0.05, 0)
	return x


## One of yours turned over: up by its near edge, your palm comes round and you
## see its face, `holds` seconds, and down on its back. How long that takes.
func turn_over(p: CardTable.Piece, holds: float) -> float:
	var lies := table.global_transform * p.home.xf()
	var to := CardTable.turned(p)
	var ahead := table.global_basis.x
	var right := table.global_basis.z
	var on := _tilted(lies, TURN, TILT)
	var face := _grab(_faces_you(lies.origin + table.global_basis * SHOW), TURNED)
	var half := Transform3D(_half_over(on.basis, face.basis, right), on.origin.lerp(face.origin, 0.5) + Vector3(0, 0.02, 0))
	var down := _tilted(table.global_transform * to.xf(), TURNED, 0.0, 0.075)
	var t2 := 1.08 + holds
	_begin([
		[0.0, _rest, EASY],
		[0.32, on.translated(Vector3(0, 0.012, 0) - ahead * 0.045 + right * 0.01), OPEN],
		[0.42, on, OPEN],
		[0.52, on, SHUT],
		[0.78, half, SHUT],
		[1.04, face, SHUT],
		[t2, face, SHUT],
		[t2 + 0.28, down, SHUT],
		[t2 + 0.31, down, SHUT],
		[t2 + 0.44, down.translated(Vector3(0, 0.012, 0) - ahead * 0.085), OPEN],
		[t2 + 0.90, _rest.bind(Vector3(-0.2, 0.2, -0.95), Vector3(-0.35, 0.9, 0.2)), EASY]], [
		[t2 + 0.32, _lets_go.bind(0.14)]])
	var up := _held_by(on, TURN)
	_takes(p, to, func() -> CardTable.Pose:
		if _t < 0.50:
			return pose_of(_between(lies, up, _ease(0.38, 0.12, _t)))
		return pose_of(_held_by(_right, TURN.lerp(TURNED, _ease(0.54, 0.46, _t)))))
	return t2 + 0.46


## A card at `at` with its face to your eyes and its top to you, as it lay.
func _faces_you(at: Vector3) -> Transform3D:
	var back := (at - global_position).normalized()
	var top := (back * back.y - Vector3.UP).normalized()
	return Transform3D(Basis(top, back, top.cross(back)), at)


## Your fingertips on something at `at` and on with it to `to` (as the table has
## them): your washers, or the cards you've laid. It moves from `SHOVES` on.
const SHOVES := 0.42

func shove(at: Vector3, to: Vector3) -> void:
	var way := (to - at).normalized()
	_begin([
		[0.0, _rest, EASY],
		[0.32, _palm_down(at - way * 0.03, way, 0.093), FLAT],
		[SHOVES, _palm_down(at - way * 0.012, way, 0.063), FLAT],
		[0.70, _palm_down(at + way * 0.12, way, 0.063), FLAT],
		[0.84, _palm_down(at + way * 0.135, way, 0.093), FLAT],
		[1.30, _rest, EASY]], [])


## The palm `high` over the table and the fingertips at `at`.
func _palm_down(at: Vector3, way: Vector3, high: float) -> Transform3D:
	var dir := Vector3(1.0, 0.0, clampf(way.z, -0.45, 0.45)).normalized()
	var lie := _lying((dir * 0.97 + Vector3(0, -0.25, 0)).normalized(), Vector3.DOWN)
	return table.global_transform * Transform3D(Basis(lie), at - dir * 0.115 + Vector3(0, high, 0)) * (GRIP.r as Transform3D)


## Twice on the table with your knuckles.
const KNOCKS := [0.34, 0.60]

func knock() -> void:
	_begin([
		[0.0, _rest, EASY],
		[0.24, _fist(0.089, 0.10), FIST],
		[KNOCKS[0], _fist(0.044, 0.62), FIST],
		[0.47, _fist(0.084, 0.25), FIST],
		[KNOCKS[1], _fist(0.044, 0.62), FIST],
		[0.70, _fist(0.074, 0.20), FIST],
		[1.15, _rest, EASY]], [])


## Your fist `high` over the table before you, its knuckles tipped down by `tip`.
func _fist(high: float, tip: float) -> Transform3D:
	var lie := _lying(Vector3(cos(tip), -sin(tip), -0.35), Vector3(-sin(tip), -cos(tip), 0.0))
	return table.global_transform * Transform3D(Basis(lie), Vector3(-0.24, high, 0.13)) * (GRIP.r as Transform3D)


# ---------------------------------------------------------------- both of them

func _pose() -> void:
	if not visible:
		return
	if below < 1.0:
		var x := global_transform * fan
		var y := -x.basis.z
		var z := x.basis.y * cos(HOLD.z) + x.basis.x * sin(HOLD.z)
		_put("l", Transform3D(Basis(y.cross(z), y, z), x * Vector3(HOLD.x, HOLD.y, 0.0)), FAN_HAND, ELBOWS.l)
	if _busy:
		# (its elbow comes down as the hand goes up)
		var high := table.to_local(_right.origin).y
		_put("r", _right, _bent, (ELBOWS.r as Vector3) - Vector3(0, 0.6 * smoothstep(0.17, 0.29, high), 0))
	for side in ["l", "r"]:
		var on := below < 1.0 if side == "l" else _busy
		(_cuffs[side] as Node3D).visible = on
		if on:
			_cuff_on(side)
		else:
			_out_of_it(side)
	_shades()


## One hand by its grip (world), its fingers, and which way its elbow goes (before your eyes).
func _put(s: String, grip: Transform3D, bent: Variant, elbow: Vector3) -> void:
	var palm := grip * (GRIP[s] as Transform3D).affine_inverse()
	_shoulder(s, palm.origin)
	_rig.lay_hand(s, palm.origin, palm.basis.z, palm.basis.y, _rig.global_basis.orthonormalized().inverse() * global_basis * elbow, 0.0)
	for joint in 3:
		_rig.curl_finger(s, 0, bent[joint], joint)
		for f in 4:
			_rig.curl_finger(s, f + 1, bent[9 + f * 3 + joint], joint)
	var thumb: Array = _rig._finger_chains[s][0]
	_turn_more(thumb[0], Vector3(bent[3], bent[4], bent[5]))
	_turn_more(thumb[2], Vector3(bent[6], bent[7], bent[8]))


func _turn_more(bone: int, by: Vector3) -> void:
	if by.length_squared() > 1e-8:
		var sk := _rig.skeleton()
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone) * Quaternion(by.normalized(), by.length()))


## You lean after a hand that's far out.
func _shoulder(s: String, hand: Vector3) -> void:
	var at: Vector3 = global_transform * (SHOULDERS[s] as Vector3)
	var way := hand - at
	_arm_from(s, at + way.normalized() * maxf(0.0, way.length() - REACH))


func _arm_from(s: String, at: Vector3) -> void:
	var sk := _rig.skeleton()
	var arm: int = _rig._bone[s + "_upper"]
	var up_to := sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(arm))
	sk.set_bone_pose_position(arm, up_to.affine_inverse() * at)


## An arm you don't see: down behind your eyes.
func _out_of_it(s: String) -> void:
	_arm_from(s, global_transform * Vector3(0, -0.9, 0.6))


func _cuff_on(s: String) -> void:
	var hand := _rig.bone_pos(s + "_hand")
	var up := (_rig.bone_pos(s + "_fore") - hand).normalized()
	var flat := _rig.bone_basis(s + "_hand").z.normalized()
	flat = (flat - up * flat.dot(up)).normalized()
	(_cuffs[s] as Node3D).global_transform = Transform3D(Basis(up.cross(flat), up, flat).scaled_local(Vector3(1.04, 1.0, 1.10)), hand + up * CUFF)


# ---------------------------------------------------------------- their shadow

## The lamp is a panel as big as the table, so the shadow of a hand close over it
## is soft, and the higher it is the fainter. Each fragment looks up at the lamp
## past a few rods: how near do they come to that line, for how far off they are?
const RODS := 6
const SOFT := 2.0              # how sharp it is (1: as wide a rim as the rod is high)
const DARK := 0.62
const SHADOW := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec4 rod_from[6];
uniform vec4 rod_to[6];
uniform vec3 lamp;
uniform float soft;
uniform float dark;
varying vec3 at;

float past(vec3 o, vec3 d, vec3 a, vec3 b, float r) {
	vec3 ba = b - a;
	vec3 oa = o - a;
	float oad = dot(oa, d);
	float dba = dot(d, ba);
	float baba = dot(ba, ba);
	float oaba = dot(oa, ba);
	vec2 h = vec2(dba * oaba - oad * baba, oaba - oad * dba) / max(baba - dba * dba, 1e-7);
	float up = max(h.x, 0.004);
	float gap = length(a + ba * clamp(h.y, 0.0, 1.0) - o - d * up) - r;
	return smoothstep(0.0, 1.0, soft * gap / up + 0.5);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 d = normalize(lamp - at);
	float light = 1.0;
	for (int i = 0; i < 6; i++) {
		if (rod_from[i].w != 0.0) {
			light *= past(at, d, rod_from[i].xyz, rod_to[i].xyz, rod_from[i].w);
		}
	}
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - light) * dark;
}
"""
static var _shadow: Shader


func _shadow_sheet() -> void:
	if _shadow == null:
		_shadow = Shader.new()
		_shadow.code = SHADOW
	var m := ShaderMaterial.new()
	m.shader = _shadow
	m.set_shader_parameter("lamp", Vector3(0.0, MessHall.H - 0.5 - MessHall.TOP, 0.0))
	m.set_shader_parameter("soft", SOFT)
	m.set_shader_parameter("dark", DARK)
	var top := PlaneMesh.new()
	top.size = Vector2(0.90, 1.70)
	top.center_offset = Vector3(-0.055, 0.0055, 0.0)      # (from the edge before you, over the cards on it)
	_dark = MeshInstance3D.new()
	_dark.mesh = top
	_dark.material_override = m
	_dark.layers = 1 << (RoomDressing.ANNEX_LAYER - 1)
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dark.visible = false
	table.add_child(_dark)
	_from.resize(RODS)
	_till.resize(RODS)


## A rod for each hand, sleeve and what the hand has.
func _shades() -> void:
	for i in RODS:
		_from[i] = Vector4.ZERO
	if below < 1.0:
		var x := global_transform * fan
		_arm(0, "l", x * Vector3(HOLD.x, HOLD.y, 0.0))
		_rod(2, x * Vector3(0, 0.035, 0), x * Vector3(0, -0.035, 0), 0.062)
	if _busy:
		_arm(3, "r", _right.origin)
		if _has != null:
			var c := table.global_transform * _has.node.transform
			# (near the table CardTable has its shadow, and it would lie in its own)
			_rod(5, c * Vector3(0.03, 0, 0), c * Vector3(-0.03, 0, 0), lerpf(-0.04, 0.045, smoothstep(0.012, 0.075, _has.node.transform.origin.y)))
	var m := _dark.material_override as ShaderMaterial
	m.set_shader_parameter("rod_from", _from)
	m.set_shader_parameter("rod_to", _till)


func _arm(i: int, s: String, grip: Vector3) -> void:
	var wrist := _rig.bone_pos(s + "_hand")
	_rod(i, wrist, grip, 0.038)
	_rod(i + 1, wrist, _rig.bone_pos(s + "_fore"), 0.046)


func _rod(i: int, a: Vector3, b: Vector3, thick: float) -> void:
	var here := table.global_transform.affine_inverse()
	a = here * a
	b = here * b
	_from[i] = Vector4(a.x, a.y, a.z, thick)
	_till[i] = Vector4(b.x, b.y, b.z, 0.0)
