class_name RunDead
extends RefCounted
## The men who died in the trench behind the ridge. Each lies the way he fell
## against the wall, with a burn in his back: data/run_fallen.json has what
## every bone of him does, worked out once with the Ragdoll. Nothing about them
## moves, so they cost no more than what is drawn of them.

const FILE := "res://data/run_fallen.json"
const HIP := "ValveBiped.Bip01_Pelvis"
const BURN := 9                  # points along each side of the burn's square
const NECK := "ValveBiped.Bip01_Neck1"
## Where a pulse is felt on the one who lies like that: a place on his neck that
## no armour is over, which way is out there, and from where one gets at it
## (degrees round it, from one to the other). All of it in his own space.
const PULSE := {
	0: [[Vector3(1.307, 0.178, 0.431), Vector3(0.84, 0.54, -0.09), 90.0, 150.0]],
	4: [[Vector3(-1.302, 0.330, 0.328), Vector3(-0.53, 0.80, -0.28), 146.0, 241.0]],
	11: [[Vector3(1.247, 0.079, -0.271), Vector3(0.06, -0.21, -0.98), 163.0, 185.0]],
	16: [[Vector3(-1.108, 0.080, 0.064), Vector3(-0.87, 0.38, 0.32), 191.0, 216.0]],
	25: [[Vector3(-1.291, 0.106, 1.116), Vector3(-0.68, 0.27, -0.69), 214.0, 254.0]],
	26: [[Vector3(0.921, 0.315, 0.449), Vector3(-0.14, 0.94, -0.32), 135.0, 235.0], [Vector3(0.944, 0.306, 0.526), Vector3(0.40, 0.81, 0.43), 315.0, 410.0]],
}
static var _poses: Array = []
static var _burnt := {}


static func poses() -> Array:
	if _poses.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f != null:
			_poses = JSON.parse_string(f.get_as_text())
	return _poses


## at: on the floor at the foot of the wall, -z into it. who: how he looks (RidgeMen.LOOKS).
## 25 to 27 lie in the open, 28 sits in a pilot's seat (at: the floor under it, +z the way he flies).
static func put(up: Node3D, which: int, who: String, at: Transform3D, mud := 0.95) -> TrooperRig:
	var p: Dictionary = poses()[which % poses().size()]
	var r := RidgeMen.make(up, who, {"mud": 0.0})
	r.set_meta("lies", which % poses().size())
	r.transform = at * Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), Vector3(0, p.get("up", 0.0), p.d))
	still(r, p)
	TrooperMud.wear(r, Vector4(0.35 + 0.5 * mud, 0.55 * mud, 0.35 * mud, 0.0), 0.8)
	var b := scorch(p.burn, which)
	if b != null:
		r.add_child(b)
	return r


## Where one feels for a pulse on him, coming from there (world space): at, out,
## and side, the way from it to where one kneels down.
static func pulse(r: TrooperRig, by: Vector3) -> Dictionary:
	var x := r.global_transform
	var sk := r.skeleton()
	var best := {"at": sk.global_transform * sk.get_bone_global_pose(sk.find_bone(NECK)).origin, "out": Vector3.UP, "side": Vector3.BACK}
	var least := INF
	for e: Array in PULSE.get(r.get_meta("lies", -1), []):
		var at: Vector3 = x * (e[0] as Vector3)
		var to := x.basis.inverse() * (by - at)
		var deg := rad_to_deg(atan2(to.x, to.z))
		# (how far round he has to go for it)
		var mid := (float(e[2]) + float(e[3])) * 0.5
		var off := rad_to_deg(angle_difference(deg_to_rad(mid), deg_to_rad(deg)))
		var half := (float(e[3]) - float(e[2])) * 0.5
		var round_ := maxf(0.0, absf(off) - half)
		if round_ < least:
			least = round_
			var a := deg_to_rad(mid + clampf(off, -half, half))
			best = {"at": at, "out": (x.basis * (e[1] as Vector3)).normalized(), "side": ((x.basis * Vector3(sin(a), 0, cos(a))) * Vector3(1, 0, 1)).normalized()}
	if least == INF:
		best.side = ((by - (best.at as Vector3)) * Vector3(1, 0, 1)).normalized()
	return best


## His bones as they are written there, and nothing that would move them again.
static func still(r: TrooperRig, p: Dictionary) -> void:
	var sk := r.skeleton()
	r.set_process(false)
	if r._player != null:
		r._player.active = false
	for m in sk.get_children():
		if m is SkeletonModifier3D:
			(m as SkeletonModifier3D).active = false
	var q: Array = p.q
	for b in mini(sk.get_bone_count(), q.size() / 4):
		sk.set_bone_pose_rotation(b, Quaternion(q[b * 4], q[b * 4 + 1], q[b * 4 + 2], q[b * 4 + 3]).normalized())
	sk.set_bone_pose_position(sk.find_bone(HIP), Vector3(p.hip[0], p.hip[1], p.hip[2]))
	r.process_mode = Node.PROCESS_MODE_DISABLED


## Black where the bolt went in, on his armour.
static func scorch(points: Array, which := 0) -> MeshInstance3D:
	if points.size() < BURN * BURN * 3:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in BURN:
		for i in BURN:
			var k := (j * BURN + i) * 3
			st.set_uv(Vector2(i, j) / float(BURN - 1))
			st.add_vertex(Vector3(points[k], points[k + 1], points[k + 2]))
	for j in BURN - 1:
		for i in BURN - 1:
			var a := j * BURN + i
			for x: int in [a, a + 1, a + BURN, a + 1, a + BURN + 1, a + BURN]:
				st.add_index(x)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _burn(["a", "b", "c"][which % 3])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


const CODE := "
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Black where it went in, soot round that.
uniform sampler2D soot : repeat_disable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV - 0.5;
	float s = texture(soot, UV).a;
	float r = length(p) * (1.0 + 0.25 * sin(atan(p.y, p.x) * 5.0) + 0.6 * (s - 0.3));
	float hole = smoothstep(0.17, 0.10, r);
	ALBEDO = mix(vec3(0.035, 0.029, 0.025), vec3(0.008), hole);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = max(hole, clamp(s * 1.9, 0.0, 0.9) + 0.45 * smoothstep(0.42, 0.12, r)) * smoothstep(0.5, 0.40, length(p));
}"


static func _burn(which: String) -> ShaderMaterial:
	if not _burnt.has(which):
		var m := CineKit.shader_mat(CODE, {"soot": load("res://assets/fx/scorch_%s.png" % which)})
		m.render_priority = -108
		_burnt[which] = m
	return _burnt[which]
