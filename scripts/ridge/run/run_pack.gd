class_name RunPack
extends Node3D
## The medic's pack as a thing by itself, its straps hanging loose, and how he
## puts it on: off the floor by one strap as he gets up, round his right side
## onto his back, his left arm into the other strap, and a pull at both. From
## then on it is the pack his rig wears.
##
##   p = RunPack.new(man, stands)   his own pack, on the floor at `stands` (world)
##   man.hand("r", p.held.bind("r"))
##   p.lifted()                     he gets up with it
##   p.on                           he has it on

const HOLE := Rect2(-0.115, 0.14, 0.23, 0.275)     ## its side towards him is open: some cloth in there,
const HOLE_AT := 0.004                              ## that far from its middle
const FLAT := 0.16                                  ## a loose strap lies nearly flat against it,
const SAGS := 0.30                                  ## and hangs lower the further it is from it
## Down the middle of his left strap as he wears it, from the top of the pack to its foot.
const STRAP := [Vector3(0.084, 0.388, -0.013), Vector3(0.113, 0.414, 0.039), Vector3(0.117, 0.425, 0.082), Vector3(0.125, 0.416, 0.132), Vector3(0.135, 0.376, 0.176),
	Vector3(0.148, 0.324, 0.202), Vector3(0.161, 0.271, 0.208), Vector3(0.168, 0.219, 0.184), Vector3(0.164, 0.180, 0.155), Vector3(0.158, 0.151, 0.120), Vector3(0.140, 0.119, 0.086), Vector3(0.097, 0.066, 0.013)]
## The way it goes, in his own space: seconds, its foot, and degrees: over
## towards him, round, and to a side. Before the first it's on the floor, after
## the last on his back.
const WAY := [
	[0.55, Vector3(-0.44, 0.10, 0.30), Vector3(4, 156, -3)],
	[0.90, Vector3(-0.43, 0.29, 0.24), Vector3(7, 128, -5)],
	[1.22, Vector3(-0.45, 0.38, 0.09), Vector3(3, 100, -4)],
	[1.55, Vector3(-0.44, 0.57, -0.10), Vector3(-12, 72, 4)],
	[1.83, Vector3(-0.31, 0.95, -0.28), Vector3(-17, 32, 8)],
]
const ON_AT := 2.10               ## seconds until it is on his back,
const TIGHT := 3.15               ## and until it sits there
const PULLS := 2.82               ## when he pulls at both straps
const GRABS := 2                  ## where along the strap he takes it,
const HOLDS := 5                  ## and where he holds it before his chest

var man: VetFieldsMan
var stands := Transform3D.IDENTITY
var on := false
var _t := -1.0                    # seconds since he lifted it
var _straps := {}                 # "l", "r" -> its mesh
var _round := {"l": 0.0, "r": 0.0}     # how far each of them is round his shoulder
var _bones := []                  # [bone, how much of it goes with that one]


func _init(m: VetFieldsMan, where: Transform3D) -> void:
	man = m
	stands = where
	name = "MedicPack"
	_cut()
	man.rig.wear(false, false)
	man.over = tick


# ---------------------------------------------------------------- what it is made of

## The pack his rig has, cut into itself and its two straps.
func _cut() -> void:
	var loose := man.rig.take_off("back")
	var src := loose.get_child(0).get_child(0) as MeshInstance3D
	var to := (loose.get_child(0) as Node3D).transform * src.transform
	set_meta("off", loose.get_meta("off"))
	var a := src.mesh.surface_get_arrays(0)
	var at := to * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var part := _pieces(at, tris)
	var kinds := {"": PackedInt32Array(), "l": PackedInt32Array(), "r": PackedInt32Array()}
	var far := {}
	for i in at.size():
		far[part[i]] = maxf(far.get(part[i], -1.0), at[i].z)
	for i in range(0, tris.size(), 3):
		var strap: bool = far[part[tris[i]]] > 0.10
		var s := "" if not strap else ("l" if at[tris[i]].x > 0.0 else "r")
		for k in 3:
			kinds[s].append(tris[i + k])
	var worn: MeshInstance3D
	for mi: MeshInstance3D in man.rig._model.find_children("*", "MeshInstance3D", true, false):
		worn = mi if mi.mesh == src.mesh else worn
	for s: String in kinds:
		var n := MeshInstance3D.new()
		n.name = "Pack" if s == "" else "Strap" + s.to_upper()
		n.mesh = _some_of(a, at, to.basis, kinds[s])
		n.material_override = src.get_active_material(0)
		for p: String in ["mud", "joint", "own"]:
			var v: Variant = worn.get_instance_shader_parameter(p) if worn != null else null
			if v != null:
				n.set_instance_shader_parameter(p, v)
		add_child(n)
		if s != "":
			_straps[s] = n
	_hangs_on(a, worn)
	loose.free()
	var pad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = HOLE.size
	pad.mesh = q
	pad.position = Vector3(HOLE.get_center().x, HOLE.get_center().y, HOLE_AT)
	pad.material_override = RunDesk.cloth(Color("2b2a27"), 3.0)
	add_child(pad)
	_lie_straps()


## Which piece of the mesh every point of it belongs to.
static func _pieces(at: PackedVector3Array, tris: PackedInt32Array) -> PackedInt32Array:
	var up := PackedInt32Array()
	var same := {}
	for i in at.size():
		var key := Vector3i((at[i] * 5000.0).round())
		up.append(same.get(key, i))
		same[key] = up[i]
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for i in range(0, tris.size(), 3):
		var r: int = root.call(tris[i])
		for k in [1, 2]:
			up[root.call(tris[i + k])] = r
	for i in up.size():
		up[i] = root.call(i)
	return up


## A mesh of these triangles, without the bones, every point where it is on the pack.
static func _some_of(a: Array, at: PackedVector3Array, turn: Basis, tris: PackedInt32Array) -> ArrayMesh:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var new := {}
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var rest := PackedFloat32Array()
	var idx := PackedInt32Array()
	var mud: bool = a[Mesh.ARRAY_CUSTOM0] != null
	for i in tris:
		if not new.has(i):
			new[i] = v.size()
			v.append(at[i])
			nor.append((turn * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
			if mud:
				for k in 3:
					rest.append(a[Mesh.ARRAY_CUSTOM0][i * 3 + k])
		idx.append(new[i])
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = idx
	if mud:
		b[Mesh.ARRAY_CUSTOM0] = rest
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if mud else 0)
	return m


## His bones that carry it while he has it on, and how much each of them does.
func _hangs_on(a: Array, worn: MeshInstance3D) -> void:
	var share := {}
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var most: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var all := 0.0
	for i in bones.size():
		share[bones[i]] = share.get(bones[i], 0.0) + most[i]
		all += most[i]
	for b: int in share:
		if worn != null and worn.skin != null and float(share[b]) / all > 0.03:
			var i := worn.skin.get_bind_bone(b)
			_bones.append([i if i >= 0 else man.rig.skeleton().find_bone(worn.skin.get_bind_name(b)), share[b] / all])


# ---------------------------------------------------------------- where it is

## On his back as his bones are right now: exactly where the one he wears is drawn.
func worn() -> Transform3D:
	var off := Transform3D(Basis.IDENTITY, get_meta("off"))
	if _bones.is_empty():
		return man.body.worn(self, "back")
	var sk := man.rig.skeleton()
	var sum := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	var all := 0.0
	for b: Array in _bones:
		var x := sk.global_transform * man.rig._bone_global(b[0]) * sk.get_bone_global_rest(b[0]).affine_inverse() * man.rig._to_model.affine_inverse() * off
		var w := float(b[1])
		sum = Transform3D(Basis(sum.basis.x + x.basis.x * w, sum.basis.y + x.basis.y * w, sum.basis.z + x.basis.z * w), sum.origin + x.origin * w)
		all += w
	return Transform3D(sum.basis * (1.0 / all), sum.origin / all)


## He has his hand on it and gets up.
func lifted() -> void:
	_t = 0.0


func tick(dt: float) -> void:
	if on:
		return
	if _t < 0.0:
		global_transform = stands
		return
	_t += dt
	_gives()
	_round.r = lerpf(smoothstep(0.0, 0.6, _t) * 0.40, 1.0, smoothstep(1.25, 1.95, _t))
	_round.l = lerpf(smoothstep(0.3, 1.0, _t) * 0.15, 1.0, _through_it())
	_lie_straps()
	global_transform = _goes()
	if _t >= TIGHT:
		on = true
		visible = false
		man.rig.wear(false, true)


## Between the floor and his back, smoothly through every place on its way.
func _goes() -> Transform3D:
	var me := man.rig.global_transform.orthonormalized()
	var home := worn()
	if _t >= ON_AT:
		# (it comes down hard, and up again a little as he pulls)
		var u := _t - ON_AT
		var by := -0.016 * sin(PI * minf(u / 0.30, 1.0)) * exp(-3.0 * u) + 0.014 * _pull()
		return home.translated(home.basis.y.normalized() * by)
	var keys := [_key(0.0, me, stands)]
	keys.append_array(WAY)
	keys.append(_key(ON_AT, me, home))
	var i := 0
	while i < keys.size() - 2 and _t > float(keys[i + 1][0]):
		i += 1
	var k := [keys[maxi(i - 1, 0)], keys[i], keys[i + 1], keys[mini(i + 2, keys.size() - 1)]]
	var u := (_t - float(k[1][0])) / (float(k[2][0]) - float(k[1][0]))
	var by := []
	for c in [1, 2]:
		by.append(_through(k[0][c], k[1][c], k[2][c], k[3][c], u, k[0][0], k[1][0], k[2][0], k[3][0]))
	var at := Transform3D(Basis.from_euler(by[1] * (PI / 180.0)), by[0])
	# (his size is the pack's size)
	return me * Transform3D(at.basis * home.basis.get_scale().x, at.origin)


static func _key(when: float, me: Transform3D, x: Transform3D) -> Array:
	var own := me.affine_inverse() * x
	var e := own.basis.orthonormalized().get_euler() * (180.0 / PI)
	return [when, own.origin, Vector3(e.x, fposmod(e.y + 40.0, 360.0) - 40.0, e.z)]


## A curve through b and c that knows where it came from and goes on to; at
## either end of the way it stands still.
static func _through(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float, ta: float, tb: float, tc: float, td: float) -> Vector3:
	var secs := tc - tb
	var from := (c - a) / (tc - ta) * secs if tb > ta else Vector3.ZERO
	var to := (d - b) / (td - tb) * secs if td > tc else (c - b) * 0.9
	var uu := u * u
	var u3 := uu * u
	return b * (2.0 * u3 - 3.0 * uu + 1.0) + from * (u3 - 2.0 * uu + u) + c * (3.0 * uu - 2.0 * u3) + to * (u3 - uu)


## How hard he pulls at his straps, 0 to 1.
func _pull() -> float:
	return pow(sin(PI * clampf((_t - PULLS + 0.22) / 0.5, 0.0, 1.0)), 2.0)


## His shoulders give under it as it comes down on him, and go up when he pulls.
func _gives() -> void:
	var u := _t - ON_AT + 0.10
	var by := 0.10 * _pull()
	if u > 0.0:
		by -= 0.11 * sin(PI * minf(u / 0.55, 1.0)) * (1.0 - 0.4 * minf(u / 0.55, 1.0))
	var sk := man.rig.skeleton()
	var world := sk.global_basis.orthonormalized().get_rotation_quaternion()
	var ahead := man.rig.global_basis.z.normalized()
	for i in man.body._arms.size():
		var arm: Array = man.body._arms[i]
		var turn := by * (1.0 if i == 0 else -1.0) * (0.45 if i == 0 and _t < ON_AT + 0.3 else 1.0)
		if int(arm[0]) >= 0 and int(arm[2]) >= 0 and absf(turn) > 0.0005:
			CrewBody._twist(sk, world, arm[2], Quaternion(ahead, turn))
			CrewBody._twist(sk, world, arm[0], Quaternion(ahead, -turn))


func _lie_straps() -> void:
	for s: String in _straps:
		(_straps[s] as MeshInstance3D).transform = _strap_lies(_round[s])


## A strap flat against the pack (0), as he wears it (1), or in between.
static func _strap_lies(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0.0, -SAGS * (1.0 - k), lerpf(FLAT, 1.0, k))), Vector3(0, 0, 0.014 * (1.0 - k)))


# ---------------------------------------------------------------- his hands on it

## A place on a strap (world), `i` along STRAP.
func strap_at(s: String, i: float) -> Vector3:
	var n := STRAP.size() - 1
	var a: Vector3 = STRAP[clampi(int(i), 0, n)]
	var p := a.lerp(STRAP[clampi(int(i) + 1, 0, n)], i - floorf(i))
	# (his left hand is ahead of its strap, which comes round with it)
	return global_transform * (_strap_lies(1.0 if s == "l" else _round[s]) * Vector3(p.x if s == "l" else -p.x, p.y, p.z))


## How far his left arm is through the other strap, 0 to 1.
func _through_it() -> float:
	return smoothstep(ON_AT + 0.12, ON_AT + 0.66, _t)


## A hand round one of its straps (VetFieldsMan.hand).
func held(s: String) -> Array:
	var me := man.rig.global_basis.orthonormalized()
	var k := 1.0 if s == "l" else -1.0
	# by his side, on its way up, and before his chest: [fingers, palm, elbow]
	var low := [Vector3(k * -0.05, -1.0, 0.12), Vector3(-k, 0.0, -0.35), Vector3(k * 0.35, 0.15, -0.90)]
	var mid := [Vector3(k * 0.10, 0.10, 1.0), Vector3(-k, -0.25, 0.0), Vector3(k * 0.85, -0.45, -0.30)]
	var top := [Vector3(-k * 0.42, 0.88, -0.10), Vector3(-k * 0.10, -0.05, -1.0), Vector3(k * 0.62, -0.78, 0.05)]
	var e := 2.0 * smoothstep(0.75, 1.85, _t) if s == "r" else 2.0
	var a: Array = low if e < 1.0 else mid
	var b: Array = mid if e < 1.0 else top
	var u := TrooperRig.ease(e if e < 1.0 else e - 1.0)
	var q := _lies(a).slerp(_lies(b), u)
	var i := lerpf(GRABS, HOLDS, smoothstep(1.35, 2.0, _t)) if s == "r" else float(HOLDS)
	i += 0.7 * smoothstep(PULLS - 0.2, PULLS + 0.1, _t)
	var fingers := me * (q * Vector3.RIGHT)
	var palm := me * (q * Vector3.UP)
	return [strap_at(s, i) - palm * 0.022, fingers, palm, (a[2] as Vector3).lerp(b[2], u), 0.82]


static func _lies(a: Array) -> Quaternion:
	return VetFieldsMan._lie([null, a[0], a[1]])
