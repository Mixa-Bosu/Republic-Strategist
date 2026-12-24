class_name KamaCloth
extends Node
## A clone's kama as cloth. The model's own is fixed stiff to his thighs, so
## it bent like two boards with every step, stood off his knees when he sat
## and stuck up like wings when he crouched. Casper, Dec 22: "all the
## animations on people who wear kamas look super messed up".
##
## Each half hangs from his belt on a small net of points (COLS by ROWS a
## side). They have weight, keep their distance from each other, stay outside
## his leg and above the floor, and like to keep the kama's own flare. Over a
## raised thigh the front lies on it, and what he sits on stays under him.
## The mesh is the same one, bound to the net instead of to the thighs.
##
## TrooperRig puts it on every rig whose kama shows (`dress`). It runs after
## all of the rig's skeleton modifiers, in the rig's own space, so a man can
## be carried, turned or put somewhere else without the cloth flying off.

const COLS := 5
const ROWS := 4                 ## free rows; the row above them is the belt line
const BELT := 0.97              ## metres up on a man of 1.8 m: above this it is part of the belt
const VB := "ValveBiped.Bip01_"
const DRAG := 0.86              ## of its speed it keeps, a sixtieth of a second
const SHAPE := 0.07             ## how much it goes back to its own shape, a sixtieth of a second
const THIGH := 0.115            ## how thick his legs are to the cloth
const CALF := 0.095
const FLOOR := 0.012
const CARRY := 0.7              ## how much of his hips' own movement takes it along at once
const UNDER := -0.036           ## it stays under an ARC's holsters: so far out from the middle of one at most (their inner face)
const CLOSE := Vector2(0.084, 0.110)     ## ... and lies close on his leg there: how thick that is to its side and to its front

static var _made := {}          ## mesh and height -> what `_cut` works out

var _rig: TrooperRig
var _sk: Skeleton3D
var _mi: MeshInstance3D
var _net: Dictionary
var _rid: RID
var _bones := {}
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _pelvis: Transform3D
var _hips: Vector3
var _fresh := true
var _stepped := -1
var _owed := 0.0
var _k := 1.0
var _leather: Holsters          ## an ARC's, and the middles of the two just now (left, right; his own space)
var _holds: Array[Transform3D] = []


static func dress(rig: TrooperRig) -> void:
	for m in rig.find_children("*kama*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name.contains("gear") or not mi.visible or mi.mesh == null or mi.skin == null:
			continue
		var c := KamaCloth.new()
		c.name = "KamaCloth"
		if c._wear(rig, mi):
			rig.add_child(c)
		else:
			c.free()


func _wear(rig: TrooperRig, mi: MeshInstance3D) -> bool:
	_rig = rig
	_sk = rig.skeleton()
	_mi = mi
	_k = rig._height / 1.8
	for nm in ["Pelvis", "Spine", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot"]:
		_bones[nm] = _sk.find_bone(VB + nm)
		if _bones[nm] == -1:
			return false
	var key := [mi.mesh, snappedf(rig._height, 0.01)]
	if not _made.has(key):
		_made[key] = _cut(mi)
	_net = _made[key]
	if _net.is_empty():
		return false
	if rig.hold != null:
		_leather = rig.hold.leather
	_p.resize(COLS * ROWS * 2)
	_was.resize(COLS * ROWS * 2)
	_rid = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(_rid, 2 + COLS * ROWS * 2)
	mi.mesh = _net.mesh
	mi.skin = null
	mi.skeleton = NodePath("")
	mi.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	mi.tree_entered.connect(_tie)
	_sk.skeleton_updated.connect(_hang)
	return true


func _ready() -> void:
	_tie()
	_hang()


## The mesh lets go of a skeleton it doesn't know whenever it enters the tree.
func _tie() -> void:
	(func() -> void: if is_instance_valid(_mi): RenderingServer.instance_attach_skeleton(_mi.get_instance(), _rid)).call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rid.is_valid():
		RenderingServer.free_rid(_rid)


# --- Cutting it (once per mesh) ---------------------------------------------

## The net at rest and the mesh bound to it, in the rig's space.
func _cut(mi: MeshInstance3D) -> Dictionary:
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform if _rig.is_inside_tree() else _rig._to_model
	var src := mi.mesh as ArrayMesh
	if src == null:
		return {}
	var skin := mi.skin
	var bind: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var b := _sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_name(i) != &"" else skin.get_bind_bone(i)
		bind.append(to_rig * _sk.get_bone_global_rest(b) * skin.get_bind_pose(i))
	var mid := to_rig * _sk.get_bone_global_rest(_bones.Pelvis).origin
	var surfaces := []
	var all := PackedVector3Array()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var tan = a[Mesh.ARRAY_TANGENT]
		var per := b.size() / v.size()
		var spine := PackedFloat32Array()
		for i in v.size():
			var at := Vector3.ZERO
			var up := Vector3.ZERO
			var side := Vector3.ZERO
			var sp := 0.0
			for j in per:
				var q := i * per + j
				if w[q] > 0.0:
					at += w[q] * (bind[b[q]] * v[i])
					up += w[q] * (bind[b[q]].basis * n[i])
					if tan != null:
						side += w[q] * (bind[b[q]].basis * Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2]))
					if _is_spine(skin, b[q]):
						sp += w[q]
			v[i] = at
			n[i] = up.normalized()
			if tan != null:
				side = side.normalized()
				for c in 3:
					tan[i * 4 + c] = side[c]
			spine.append(sp)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		if tan != null:
			a[Mesh.ARRAY_TANGENT] = tan
		all.append_array(v)
		surfaces.append([a, spine])
	# Where each half starts and ends, front to back, at the belt and at the hem.
	var belt := BELT * _k
	var hem := INF
	for p in all:
		hem = minf(hem, p.y)
	if all.is_empty() or hem > belt - 0.1:
		return {}
	var round_at := func(p: Vector3) -> float: return absf(atan2(p.x - mid.x, p.z - mid.z))
	var bands := []                 # a few heights: [y, first angle, last angle]
	for r in ROWS + 1:
		var y := lerpf(belt, hem, float(r) / ROWS)
		var lo := INF
		var hi := -INF
		for p in all:
			if absf(p.y - y) < (belt - hem) / ROWS * 0.75:
				var g: float = round_at.call(p)
				lo = minf(lo, g)
				hi = maxf(hi, g)
		if lo >= hi:
			return {}
		bands.append([y, lo, hi])
	var place := func(p: Vector3) -> Vector2:      # (0 front to 1 back, rows down from the belt)
		var row := clampf((belt - p.y) / (belt - hem) * ROWS, 0.0, ROWS)
		var i := mini(int(row), ROWS - 1)
		var lo := lerpf(bands[i][1], bands[i + 1][1], row - i)
		var hi := lerpf(bands[i][2], bands[i + 1][2], row - i)
		return Vector2(clampf((round_at.call(p) - lo) / (hi - lo), 0.0, 1.0), row)
	# The net at rest: on the mesh, by the vertices nearest to each knot.
	var rest := PackedVector3Array()                # side, row 0 (belt) to ROWS, column
	for side in 2:
		var sx := 1.0 if side == 0 else -1.0
		for r in ROWS + 1:
			for c in COLS:
				var sum := 0.0
				var far := 0.0
				for p in all:
					if (p.x - mid.x) * sx < 0.0:
						continue
					var g: Vector2 = place.call(p)
					var d := Vector2((g.x - float(c) / (COLS - 1)) * COLS, g.y - r).length_squared()
					var wt := exp(-d * 4.0)
					sum += wt
					far += wt * Vector2(p.x - mid.x, p.z - mid.z).length()
				var ang := lerpf(bands[r][1], bands[r][2], float(c) / (COLS - 1)) * sx
				far /= maxf(sum, 1e-9)
				rest.append(Vector3(mid.x + sin(ang) * far, bands[r][0], mid.z + cos(ang) * far))
	# The mesh bound to the net: bone 0 his pelvis, bone 1 his spine, then the knots.
	var out := ArrayMesh.new()
	for s in surfaces.size():
		var a: Array = surfaces[s][0]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bo := PackedInt32Array()
		var we := PackedFloat32Array()
		for i in v.size():
			var g: Vector2 = place.call(v[i])
			var half := 0 if v[i].x >= mid.x else 1
			if v[i].y >= belt:
				var sp: float = surfaces[s][1][i]
				bo.append_array([0, 1, 0, 0])
				we.append_array([1.0 - sp, sp, 0.0, 0.0])
				continue
			var c := mini(int(g.x * (COLS - 1)), COLS - 2)
			var fc := g.x * (COLS - 1) - c
			var r := mini(int(g.y), ROWS - 1)
			var fr := g.y - r
			for e in [[c, r, (1.0 - fc) * (1.0 - fr)], [c + 1, r, fc * (1.0 - fr)], [c, r + 1, (1.0 - fc) * fr], [c + 1, r + 1, fc * fr]]:
				bo.append(0 if e[1] == 0 else 2 + _knot(half, e[1] - 1, e[0]))
				we.append(e[2])
		a[Mesh.ARRAY_BONES] = bo
		a[Mesh.ARRAY_WEIGHTS] = we
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), a)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	# What the simulation needs to know about it.
	var inv := {}
	for nm in _bones:
		inv[nm] = (to_rig * _sk.get_bone_global_rest(_bones[nm])).affine_inverse()
	var hangs := PackedVector3Array()
	var belts := PackedVector3Array()
	var down := PackedFloat32Array()
	var across := PackedFloat32Array()
	var frames: Array[Transform3D] = []
	for side in 2:
		for c in COLS:
			belts.append(rest[side * (ROWS + 1) * COLS + c])
		for r in range(1, ROWS + 1):
			for c in COLS:
				var i := (side * (ROWS + 1) + r) * COLS + c
				hangs.append(rest[i])
				down.append(rest[i].distance_to(rest[i - COLS]))
				across.append(rest[i].distance_to(rest[i + 1]) if c < COLS - 1 else 0.0)
	for side in 2:
		for r in ROWS:
			for c in COLS:
				frames.append(_lie(hangs, belts, side, r, c).affine_inverse())
	return {"mesh": out, "rest": hangs, "belt": belts, "down": down, "across": across, "frames": frames, "inv": inv}


func _is_spine(skin: Skin, bind: int) -> bool:
	var nm := String(skin.get_bind_name(bind))
	return (nm if nm != "" else _sk.get_bone_name(skin.get_bind_bone(bind))).begins_with(VB + "Spine")


static func _knot(side: int, row: int, col: int) -> int:
	return (side * ROWS + row) * COLS + col


## How the cloth lies at a knot: x across it, y up it, z out of it.
static func _lie(p: PackedVector3Array, belt: PackedVector3Array, side: int, r: int, c: int) -> Transform3D:
	var i := (side * ROWS + r) * COLS + c
	var above := p[i - COLS] if r > 0 else belt[side * COLS + c]
	var below := p[i + COLS] if r < ROWS - 1 else p[i]
	var y := (above - below).normalized()
	var x := p[i + 1 if c < COLS - 1 else i] - p[i - 1 if c > 0 else i]
	x = (x - y * x.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), p[i])


# --- Wearing it -------------------------------------------------------------

## His pose for this frame is done: let the cloth follow it.
func _hang() -> void:
	if not is_inside_tree() or not _mi.is_visible_in_tree():
		_fresh = true
		return
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform
	var at := {}                    # bone -> where it is
	var turn := {}                  # bone -> how it has moved from the rest pose
	for nm in _bones:
		at[nm] = to_rig * _sk.get_bone_global_pose(_bones[nm])
		turn[nm] = (at[nm] as Transform3D) * (_net.inv[nm] as Transform3D)
	var pelvis: Transform3D = turn.Pelvis
	if not _fresh and ((at.Pelvis as Transform3D).origin.distance_to(_hips) > 0.35 * _k or pelvis.basis.y.angle_to(_pelvis.basis.y) > 1.0 or pelvis.basis.z.angle_to(_pelvis.basis.z) > 1.0):
		_fresh = true
	_hips = (at.Pelvis as Transform3D).origin
	var was := _pelvis
	_pelvis = pelvis
	var belt := PackedVector3Array()
	for p in _net.belt:
		belt.append(pelvis * p)
	var goal := _goals(at, turn)
	if _leather != null:
		_leather.give()
		_holds.clear()
		for s in ["l", "r"]:
			var home := pelvis * _rig._to_model * _leather.lies(s)
			_holds.append(Transform3D(home.basis.orthonormalized(), home * GunHold.LEATHER))
	var grav := (_rig.global_basis.orthonormalized().inverse() * Vector3.DOWN) * 9.8 * _k
	if _fresh:
		_fresh = false
		for i in _p.size():
			_p[i] = goal[0][i]
			_was[i] = _p[i]
		for n in 24:
			_step(1.0 / 30.0, at, belt, goal, grav)
			if n < 20:
				for i in _p.size():
					_was[i] = _p[i].lerp(_was[i], 0.5)
	else:
		# It goes where his hips go, and then hangs, about sixty times a second
		# whatever the game runs at: finer steps than that make it shiver.
		var went := pelvis * was.affine_inverse()
		for i in _p.size():
			var by := went * _p[i] - _p[i]
			_p[i] += by * CARRY
			_was[i] += by * CARRY
		if Engine.get_process_frames() != _stepped:
			_owed = minf(_owed + get_process_delta_time(), 0.1)
			if _owed > 0.013:
				var n := ceili(_owed / 0.021)
				for i in n:
					_step(_owed / n, at, belt, goal, grav)
				_owed = 0.0
	_stepped = Engine.get_process_frames()
	# Onto the mesh.
	var to_mesh := _mi.global_transform.affine_inverse() * _rig.global_transform
	RenderingServer.skeleton_bone_set_transform(_rid, 0, to_mesh * pelvis)
	RenderingServer.skeleton_bone_set_transform(_rid, 1, to_mesh * (turn.Spine as Transform3D))
	for side in 2:
		for r in ROWS:
			for c in COLS:
				var i := _knot(side, r, c)
				RenderingServer.skeleton_bone_set_transform(_rid, 2 + i, to_mesh * _lie(_p, belt, side, r, c) * (_net.frames[i] as Transform3D))


## Where each knot would like to be, how much, which way is out of his thigh
## there, and how thick that is under a holster.
func _goals(at: Dictionary, turn: Dictionary) -> Array:
	var goal := PackedVector3Array()
	var pull := PackedFloat32Array()
	var out_t := PackedVector3Array()
	var thick := PackedFloat32Array()
	var pelvis: Transform3D = turn.Pelvis
	var hip_up := pelvis.basis.y.normalized()
	var raised := []
	var sat := smoothstep(0.3, 0.7, hip_up.y)      # both knees up and his back upright
	for side in 2:
		var s := "L_" if side == 0 else "R_"
		var hip: Vector3 = at[s + "Thigh"].origin
		var knee: Vector3 = at[s + "Calf"].origin
		var along := (knee - hip).normalized()
		raised.append(smoothstep(0.6, 1.15, along.angle_to(-hip_up)))
		sat *= smoothstep(-0.75, -0.3, along.y)
	for side in 2:
		var s := "L_" if side == 0 else "R_"
		var thigh: Transform3D = turn[s + "Thigh"]
		var hip: Vector3 = at[s + "Thigh"].origin
		var axis := ((at[s + "Calf"] as Transform3D).origin - hip).normalized()
		for r in ROWS:
			for c in COLS:
				var i := goal.size()
				var rest: Vector3 = _net.rest[i]
				var back := smoothstep(0.35, 0.8, float(c) / (COLS - 1))
				var with_leg := thigh * rest
				var follow: float = raised[side] * lerpf(1.0, sat, back)
				var o := with_leg - hip
				o -= axis * o.dot(axis)
				# On a raised thigh it lies close, without its flare.
				var close := with_leg - o * (1.0 - minf(1.0, THIGH * 1.12 * _k / maxf(o.length(), 0.001)))
				goal.append((pelvis * rest).lerp(close, follow))
				pull.append(lerpf(SHAPE, lerpf(0.16, 0.45, back), follow))
				out_t.append(o.normalized())
				thick.append(lerpf(CLOSE.x, CLOSE.y, pow(thigh.basis.z.normalized().dot(out_t[i]), 2.0)))
	return [goal, pull, out_t, thick]


func _step(dt: float, at: Dictionary, belt: PackedVector3Array, goal: Array, grav: Vector3) -> void:
	var n := dt * 60.0
	var keep := pow(DRAG, n)
	var fall := grav * dt * dt
	var want: PackedVector3Array = goal[0]
	var pull: PackedFloat32Array = goal[1]
	var outward: PackedVector3Array = goal[2]
	var thick: PackedFloat32Array = goal[3]
	var down: PackedFloat32Array = _net.down
	var across: PackedFloat32Array = _net.across
	for i in _p.size():
		var now := _p[i]
		_p[i] = (now + (now - _was[i]) * keep + fall).lerp(want[i], 1.0 - pow(1.0 - pull[i], n))
		_was[i] = now
	var low := FLOOR * _k
	var slip := 0.022 * n * _k
	for turn in 2:
		for side in 2:
			var s := "L_" if side == 0 else "R_"
			var hip: Vector3 = at[s + "Thigh"].origin
			var knee: Vector3 = at[s + "Calf"].origin
			var ankle: Vector3 = at[s + "Foot"].origin
			var thigh := knee - hip
			var shin := ankle - knee
			for r in ROWS:
				var row := (side * ROWS + r) * COLS
				# Neighbours keep their distance.
				for c in COLS - 1:
					var i := row + c
					var d := _p[i + 1] - _p[i]
					var l := d.length()
					var fit := clampf(l, across[i] * 0.72, across[i] * 1.03)
					if fit != l and l > 0.0001:
						d *= (l - fit) / l * 0.5
						_p[i] += d
						_p[i + 1] -= d
				for c in COLS:
					var i := row + c
					var p := _p[i]
					var touched := false
					var wide := THIGH * _k
					# Under his holster, not over it: that is strapped on top. (And his
					# leg comes after that: nothing is ever pushed into it.)
					if not _holds.is_empty():
						var out := -1.0 if side == 0 else 1.0
						var x := _holds[side]
						var h := x.basis.inverse() * (p - x.origin) / _k
						var by := Vector2(maxf(0.0, absf(h.y) - 0.025), maxf(0.0, absf(h.z) - 0.06)).length()
						p -= x.basis.x * out * maxf(0.0, h.x * out - UNDER - by * 1.15) * _k
						wide = lerpf(thick[i], THIGH, smoothstep(0.0, 0.09, by)) * _k
					# Out of his leg.
					var q := hip + thigh * clampf((p - hip).dot(thigh) / thigh.length_squared(), 0.0, 1.0)
					var o := p - q
					# Every knot has its own side of the thigh, and stays there.
					var high := o.dot(outward[i])
					var beside := (o - outward[i] * high).length()
					var need := sqrt(maxf(0.0, wide * wide - beside * beside))
					if high < need and beside < wide * 1.4:
						p += outward[i] * minf((need - high) * smoothstep(wide * 1.4, wide, beside), slip)
						touched = true
					q = knee + shin * clampf((p - knee).dot(shin) / shin.length_squared(), 0.0, 1.0)
					o = p - q
					var l := o.length()
					wide = CALF * _k
					if l < wide:
						p += (o * (wide / maxf(l, 0.0001) - 1.0)).limit_length(slip)
						touched = true
					# No longer than it is, and not through the floor.
					var above := _p[i - COLS] if r > 0 else belt[side * COLS + c]
					var v := p - above
					l = v.length()
					if l > down[i] or l < down[i] * 0.8:
						p = above + v * (clampf(l, down[i] * 0.8, down[i]) / maxf(l, 0.0001))
					if p.y < low:
						p.y = low
						touched = true
					_p[i] = p
					# What it lies against holds it.
					if touched:
						_was[i] = _was[i].lerp(p, 0.35)
