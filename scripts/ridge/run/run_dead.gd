class_name RunDead
extends RefCounted
## The men who died in the trench behind the ridge. Each lies the way he fell
## against the wall, with a burn in his back: data/run_fallen.json has what
## every bone of him does, worked out once with the Ragdoll. Nothing about them
## moves, so they cost no more than what is drawn of them.

const FILE := "res://data/run_fallen.json"
const HIP := "ValveBiped.Bip01_Pelvis"
const BURN := 9                  # points along each side of the burn's square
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
	r.transform = at * Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), Vector3(0, p.get("up", 0.0), p.d))
	still(r, p)
	TrooperMud.wear(r, Vector4(0.35 + 0.5 * mud, 0.55 * mud, 0.35 * mud, 0.0), 0.8)
	var b := scorch(p.burn, which)
	if b != null:
		r.add_child(b)
	return r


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
