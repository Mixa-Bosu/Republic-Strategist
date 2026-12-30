class_name RunMateBody
extends SkeletonModifier3D
## What the beam has left of PTE Epsilon: his left arm hangs in a strap round
## his neck, held in against his chest however he limps, with a dressing on it
## and one on the thigh he drags. His clips and BodyLayer come first; this has
## the last word on that arm, on whatever his right hand is given to do
## (`gives`), and on his head while he lies there.

## Where that palm lies against his chest (from the chest bone, a man of 1.8 m),
## and how: fingers, palm, elbow.
const HELD := Vector3(-0.066, 0.040, 0.272)
const FINGERS := Vector3(-0.96, 0.27, -0.08)
const PALM := Vector3(0.14, -0.02, -1.0)
const ELBOW := Vector3(0.72, -0.66, -0.22)
## His good hand while he lies on his back: on his side, where it hurts.
const SIDE := Vector3(0.092, -0.150, 0.158)
const SIDE_FINGERS := Vector3(0.93, -0.22, -0.28)
const SIDE_PALM := Vector3(-0.30, 0.10, -0.95)
const SIDE_ELBOW := Vector3(-0.80, -0.55, 0.10)
const TURNS := 0.95              ## radians his head goes round to you as he lies
## The engineers' lamp, on the right of his helmet (the man standing at rest).
const LAMP := Vector3(-0.118, 1.672, 0.062)
const POWER := 6.5

var rig: TrooperRig
var arm_in := 1.0                ## 0: that arm is his clip's
var gives := []                  ## [palm, fingers, palm's way, elbow (his own space), grip]: his right hand is there
var gives_w := 0.0
var lying := 0.0                 ## 1: on his back, that hand on his side
var looks := Vector3.INF         ## ... and what he looks at from there (in the world)
var seen := {}                   ## where these of him were drawn last (in the world)
const SEEN := ["head", "chest", "r_upper", "l_upper", "l_fore", "l_hand", "l_foot", "r_foot"]
var _lying := 0.0
var _look := Vector2.ZERO        # how far his head has gone round, and up
var _t := 0.0


static func on(r: TrooperRig) -> RunMateBody:
	var m := RunMateBody.new()
	m.rig = r
	r.skeleton().add_child(m)
	_wind(r, "l_thigh", "l_calf", ["L_Thigh"], 0.44, 0.13, 4.6, "9a917d")
	m._wraps = [_wind(r, "l_fore", "l_hand", ["L_Forearm"], 0.56, 0.15, 5.6, "b0a78f"), _strap(r)]
	return m


## A night's worth of roof on him: grey all over, and nothing shines.
func dusty() -> void:
	for mi in rig.get_meta("mud_on", []):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(i) as StandardMaterial3D
			if m != null:
				m.albedo_color *= Color(0.70, 0.66, 0.60)
				m.roughness = maxf(m.roughness, 0.9)
				m.metallic_specular = minf(m.metallic_specular, 0.15)


var _wraps: Array[MeshInstance3D] = []
var _dressing: ArrayMesh         # all of the one on his arm

## Has anybody tied up that arm yet, and hung it round his neck?
func wrapped(arm: bool, strap: bool) -> void:
	_wraps[0].visible = arm
	_wraps[1].visible = strap
	if arm and _dressing != null:
		_wraps[0].mesh = _dressing


## Where that dressing goes: its middle, and the way from his elbow to his hand
## (in the world).
func sore() -> Transform3D:
	var up := bone_at("l_hand") - bone_at("l_fore")
	return Transform3D(Basis(Quaternion(Vector3.UP, up.normalized())), bone_at("l_fore") + up * 0.56)


func bone_at(b: String) -> Vector3:
	return seen.get(b, rig.bone_pos(b))


## The dressing as far as it has gone round, 0 to 1. Returns where the end of it
## is; with a hand to hold the roll the strip runs on to there.
func winding(k: float, roll := Vector3.INF) -> Vector3:
	const ROW := 5
	var strip := _wraps[0]
	if _dressing == null:
		_dressing = strip.mesh
	strip.visible = k > 0.0
	var all := _dressing.surface_get_arrays(0)
	var pts: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var rows := pts.size() / ROW
	var last := clampi(roundi(k * (rows - 1)), 1, rows - 1)
	var x := strip.global_transform
	if k > 0.0:
		var from := last * ROW
		var hold := x.affine_inverse() * roll if roll != Vector3.INF else pts[from + 2]
		var into := []
		into.resize(Mesh.ARRAY_MAX)
		for i in all.size():
			if i == Mesh.ARRAY_INDEX or all[i] == null:
				continue
			var each := 4 if i == Mesh.ARRAY_TANGENT else 1
			into[i] = all[i].slice(0, (from + ROW) * each)
			into[i].append_array(all[i].slice(from * each, (from + ROW) * each))
		var got: PackedVector3Array = into[Mesh.ARRAY_VERTEX]
		var tex: PackedVector2Array = into[Mesh.ARRAY_TEX_UV]
		for j in ROW:
			got[from + ROW + j] += hold - pts[from + 2]
			tex[from + ROW + j].x += 0.55 * hold.distance_to(pts[from + 2]) / 0.06
		into[Mesh.ARRAY_VERTEX] = got
		into[Mesh.ARRAY_TEX_UV] = tex
		var index := PackedInt32Array()
		for i in last + (1 if roll != Vector3.INF else 0):
			for j in ROW - 1:
				for v: int in [0, ROW, 1, 1, ROW, ROW + 1]:
					index.append(i * ROW + j + v)
		into[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, into)
		strip.mesh = m
	return x * pts[last * ROW + 2]


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(rig) or rig._player == null:
		return
	if rig.body != null and rig.body.get_index() > get_index():
		sk.move_child.call_deferred(self, -1)
		return
	_t += minf(delta, 0.05)
	var x := rig.global_transform * rig.chest()
	var b := x.basis.orthonormalized()
	if arm_in > 0.001:
		var at := HELD + Vector3(0.0, 0.003 * sin(_t * 1.9), 0.0)
		rig.lay_hand("l", x * (at * rig.size()), b * FINGERS, b * PALM, rig.global_basis.orthonormalized().inverse() * (b * ELBOW), 0.34, -1.0, TrooperRig.ease(arm_in))
	_lying = move_toward(_lying, lying, minf(delta, 0.05) / 0.9)
	var free := _lying * (1.0 - gives_w)
	if _lying > 0.001:
		_heads(sk, delta)
	if free > 0.001:
		var y := 0.006 * sin(_t * 2.4)
		rig.lay_hand("r", x * ((SIDE + Vector3(0, 0, y)) * rig.size()), b * SIDE_FINGERS, b * SIDE_PALM, rig.global_basis.orthonormalized().inverse() * (b * SIDE_ELBOW), 0.30, -1.0, TrooperRig.ease(_lying) if gives_w <= 0.0 else 1.0)
	if gives_w > 0.001 and gives.size() >= 5:
		rig.lay_hand("r", gives[0], gives[1], gives[2], gives[3], gives[4], -1.0, TrooperRig.ease(gives_w))
	for b2: String in SEEN:
		seen[b2] = rig.bone_pos(b2)


## Flat on his back he can still turn his head to you.
func _heads(sk: Skeleton3D, delta: float) -> void:
	var head: int = rig._bone.head
	var in_sk := sk.global_transform.affine_inverse()
	var up := in_sk.basis.orthonormalized()
	var now := sk.get_bone_global_pose(head)
	var turned := now.basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse()
	var stand := (rig.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized().inverse()
	var face := turned * (stand * Vector3.BACK)
	var crown := turned * (stand * Vector3.UP)
	var left := crown.cross(face).normalized()
	var want := Vector2.ZERO
	if looks != Vector3.INF:
		var to := (in_sk * looks - now.origin).normalized()
		want = Vector2(atan2(to.dot(left), to.dot(face)), asin(clampf(to.dot(crown), -1.0, 1.0)))
		want = Vector2(clampf(want.x, -TURNS, TURNS), clampf(want.y, -0.5, 0.45))
	_look = _look.lerp(want, 1.0 - exp(-3.2 * minf(delta, 0.05)))
	var k := TrooperRig.ease(_lying)
	var q := Quaternion(crown.normalized(), _look.x * k) * Quaternion(left, -_look.y * k)
	BodyLayer._turn(sk, rig.body._neck, Quaternion.IDENTITY.slerp(q, 0.35))
	BodyLayer._turn(sk, head, Quaternion.IDENTITY.slerp(q, 0.65))


# ================================================================ his lamp

## The engineers' lamp, strapped to his helmet: {light, glass, star}.
func lamp() -> Dictionary:
	var sk := rig.skeleton()
	var bone: int = rig._bone.head
	var hook := BoneAttachment3D.new()
	hook.bone_idx = bone
	sk.add_child(hook)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var on := Node3D.new()
	hook.add_child(on)
	on.transform = (to_rig * sk.get_bone_global_rest(bone)).affine_inverse() * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.10), LAMP * rig.size())
	var glass := RunLamp.case_(on)
	var light := SpotLight3D.new()
	light.light_color = RunLamp.COL
	light.spot_range = 11.0
	light.spot_angle = 31.0
	light.spot_attenuation = 0.8
	light.spot_angle_attenuation = 0.4
	light.light_specular = 0.4
	light.light_energy = 0.0
	light.shadow_enabled = true
	light.shadow_bias = 0.05
	light.shadow_normal_bias = 1.4
	light.position = Vector3(0, 0, -0.10)
	light.visible = false
	on.add_child(light)
	var star := MeshInstance3D.new()
	star.mesh = CineKit.quad()
	star.material_override = BattleFx.paint("flare", RunLamp.COL, true)
	star.position = Vector3(0, 0, -0.055)
	star.scale = Vector3.ONE * 0.34
	star.visible = false
	on.add_child(star)
	# (the glow round the glass, or it's a white disc in the dark)
	var glow := MeshInstance3D.new()
	glow.mesh = star.mesh
	glow.material_override = BattleFx.paint("dot", Color(RunLamp.COL, 0.55), true)
	glow.position = Vector3(0, 0, -0.01)
	star.add_child(glow)
	return {"light": light, "glass": glass, "star": star}


# ================================================================ what is wound round him

static var _cloth := {}

static func _linen(col: String) -> StandardMaterial3D:
	if not _cloth.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(col)
		m.vertex_color_use_as_albedo = true
		m.normal_enabled = true
		m.normal_texture = load("res://assets/ship/bed_linen_n.jpg")
		m.normal_scale = 0.8
		m.roughness = 1.0
		m.metallic_specular = 0.1
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth[col] = m
	return _cloth[col]


## Cloth, wound round a limb over the plate: `mid` of the way from one joint
## to the next, `long` metres up and down, so many turns.
static func _wind(r: TrooperRig, from: String, to: String, parts: Array, mid: float, long: float, turns: float, col: String) -> MeshInstance3D:
	const SEGS := 36
	# across the strip: where, how far off, which way it looks, how dark
	const ACROSS := [[-0.5, 0.001, -0.7, 0.45], [-0.38, 0.003, -0.3, 0.85], [0.0, 0.005, 0.0, 1.0], [0.4, 0.008, 0.3, 0.95], [0.5, 0.007, 0.9, 0.62]]
	var sk := r.skeleton()
	var bone: int = r._bone[from]
	var to_rig := r.global_transform.affine_inverse() * sk.global_transform
	var a := to_rig * sk.get_bone_global_rest(bone).origin
	var b := to_rig * sk.get_bone_global_rest(r._bone[to]).origin
	var along := (b - a).normalized()
	var x := along.cross(Vector3.BACK).normalized()
	var z := x.cross(along)
	var at := a.lerp(b, mid)
	# How thick he is there, all the way round, plates and all.
	var round := PackedFloat32Array()
	round.resize(SEGS)
	for p in WornRoom.of_him(r, parts):
		var o := p - at
		if absf(o.dot(along)) < long * 0.55:
			var k := posmod(roundi(atan2(o.dot(z), o.dot(x)) / TAU * SEGS), SEGS)
			round[k] = maxf(round[k], Vector2(o.dot(x), o.dot(z)).length())
	# (a strip lies from one high spot to the next, not down in between)
	for pass_i in SEGS:
		for k in SEGS:
			var p := Vector2.from_angle(TAU * (k - 1) / SEGS) * round[posmod(k - 1, SEGS)]
			var q := Vector2.from_angle(TAU * (k + 1) / SEGS) * round[(k + 1) % SEGS]
			round[k] = maxf(round[k], ((p + q) * 0.5).length())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(turns * SEGS)
	var wide := long / turns * 1.9
	for i in n + 1:
		var ang := TAU * i / SEGS
		var dir := x * cos(ang) + z * sin(ang)
		var up := lerpf(-0.5, 0.5, float(i) / n) * (long - wide) + 0.005 * sin(ang * 0.41 + 1.0) + 0.004 * sin(ang + 0.7)
		var far := round[i % SEGS] + 0.004 + 0.004 * sin(PI * i / n)
		for e: Array in ACROSS:
			st.set_color(Color.WHITE * float(e[3]))
			st.set_uv(Vector2(ang * 0.55, float(e[0]) * 0.22))
			st.set_normal((dir + along * float(e[2])).normalized())
			st.add_vertex(at + dir * (far + float(e[1])) + along * (up + wide * float(e[0])))
	_rows(st, n, ACROSS.size())
	return _hang(r, bone, st, _linen(col))


static func _rows(st: SurfaceTool, n: int, row: int) -> void:
	for i in n:
		for j in row - 1:
			for v: int in [0, row, 1, 1, row, row + 1]:
				st.add_index(i * row + j + v)
	st.generate_tangents()


static func _hang(r: TrooperRig, bone: int, st: SurfaceTool, m: Material) -> MeshInstance3D:
	var sk := r.skeleton()
	var to_rig := r.global_transform.affine_inverse() * sk.global_transform
	var strip := MeshInstance3D.new()
	strip.mesh = st.commit()
	strip.material_override = m
	var hook := BoneAttachment3D.new()
	hook.bone_idx = bone
	sk.add_child(hook)
	hook.add_child(strip)
	strip.transform = sk.get_bone_global_rest(bone).affine_inverse() * to_rig.affine_inverse()
	return strip


## The strap that arm hangs in: under his wrist, up his chest on both sides,
## over his shoulders and round behind his neck.
const LOOP := [Vector3(0.030, 1.135, 0.285), Vector3(0.012, 1.165, 0.336), Vector3(-0.006, 1.235, 0.312), Vector3(-0.036, 1.31, 0.0), Vector3(-0.066, 1.38, 0.0), Vector3(-0.088, 1.44, 0.0), Vector3(-0.104, 1.482, 0.03),
	Vector3(-0.084, 1.488, -0.045), Vector3(0.0, 1.476, -0.072), Vector3(0.084, 1.488, -0.045), Vector3(0.104, 1.482, 0.03), Vector3(0.098, 1.44, 0.0), Vector3(0.088, 1.38, 0.0), Vector3(0.076, 1.31, 0.0),
	Vector3(0.060, 1.235, 0.312), Vector3(0.046, 1.165, 0.336), Vector3(0.030, 1.135, 0.285)]

static func _strap(r: TrooperRig) -> MeshInstance3D:
	var him := WornRoom.of_him(r, ["Spine2", "Spine1", "Spine4", "Neck1", "Spine"])
	var line := Curve3D.new()
	for i in LOOP.size():
		var p: Vector3 = LOOP[i] * r.size()
		if LOOP[i].z == 0.0:             # (flat on his plate, wherever that is)
			p.z = _front(him, p.x, p.y) + 0.006
		var before: Vector3 = LOOP[maxi(0, i - 1)]
		var next: Vector3 = LOOP[mini(LOOP.size() - 1, i + 1)]
		var way := (next - before) * Vector3(1, 1, 1 if LOOP[i].z != 0.0 else 0) * r.size() / 6.0
		line.add_point(p, -way, way)
	const ACROSS := [[-0.5, 0.45, 0.001], [-0.42, 0.8, 0.0035], [-0.30, 1.0, 0.004], [0.0, 0.93, 0.0032], [0.30, 1.0, 0.004], [0.42, 0.8, 0.0035], [0.5, 0.45, 0.001]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := line.get_baked_length()
	var n := 96
	var mid := Vector3(0.0, 0.0, 0.055)
	for i in n + 1:
		var s := long * i / n
		var p := line.sample_baked(s, true)
		var way := (line.sample_baked(minf(s + 0.006, long), true) - line.sample_baked(maxf(s - 0.006, 0.0), true)).normalized()
		var off := Vector3(p.x - mid.x, 0.0, p.z - mid.z)
		if p.y > 1.46 * r.size():
			off = Vector3(p.x * 0.5, 0.12, (p.z - mid.z) * 0.6)      # (it lies on his shoulders)
		elif p.y < 1.24 * r.size():
			off = p - Vector3(0.03, 1.182, 0.285) * r.size()                 # (it goes round his wrist)
		var out := off.slide(way).normalized()
		var side := way.cross(out)
		for e: Array in ACROSS:
			st.set_color(Color.WHITE * float(e[1]))
			st.set_uv(Vector2(s * 3.0, float(e[0]) * 0.15))
			st.set_normal((out + side * float(e[0]) * 0.25).normalized())
			st.add_vertex(p + side * float(e[0]) * 0.050 + out * float(e[2]))
	_rows(st, n, ACROSS.size())
	return _hang(r, r._bone.chest, st, _linen("7f765f"))


static func _front(him: PackedVector3Array, x: float, y: float) -> float:
	var far := 0.12
	for p in him:
		if absf(p.x - x) < 0.026 and absf(p.y - y) < 0.030:
			far = maxf(far, p.z)
	return far
