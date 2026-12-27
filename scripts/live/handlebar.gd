class_name Handlebar
extends RefCounted
## Corporal Hunker's moustache (Casper, Dec 26: "had a handlebar moustache
## which he was consistently grilled for it by his higher ups"): waxed, curled,
## four centimetres past regulation on each side. A shape of our own on the
## clones' head. And what the fire left of him: no moustache, no hair, soot.

const CM := 0.01 / 123.69                                   # a centimetre in the clones' own units
const LIP := Vector3(0.000058, -0.00073, 0.01259)            # the middle of his upper lip, where he stands at rest (his front is -y, z is up)
## One half of it, in centimetres from there: out to his left, ahead, up, how thick.
const LINE := [[0.0, 0.0, 0.25, 0.42], [1.1, 0.12, 0.12, 0.68], [2.5, 0.02, -0.28, 0.66], [4.1, -0.45, -0.42, 0.50], [5.7, -1.05, 0.05, 0.37],
	[7.0, -1.35, 1.05, 0.28], [7.5, -1.35, 2.3, 0.21], [6.9, -1.15, 3.25, 0.15], [6.0, -0.95, 3.35, 0.10], [5.55, -0.85, 2.85, 0.05]]
const COLOUR := Color("2c1c12")

const SOOT := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform float k = 0.86;
uniform float lo = 0.42;
uniform float hi = 0.86;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX * 123.69; n = abs(NORMAL); }
void fragment() {
	vec3 w = pow(n, vec3(4.0));
	w /= w.x + w.y + w.z;
	float a = texture(grime, p.zy * 1.7).r * w.x + texture(grime, p.xz * 1.7).r * w.y + texture(grime, p.xy * 1.7).r * w.z;
	float b = texture(grime, p.zy * 0.6 + 0.3).r * w.x + texture(grime, p.xz * 0.6 + 0.3).r * w.y + texture(grime, p.xy * 0.6 + 0.3).r * w.z;
	ALBEDO = vec3(0.018, 0.015, 0.013);
	ALPHA = k * (1.0 - smoothstep(lo, hi, a * 0.5 + b * 0.5));
	ROUGHNESS = 0.95;
}"

static var _mesh: ArrayMesh


## On his lip, or off it.
static func wear(rig: TrooperRig, on := true) -> void:
	var sk := rig.skeleton() if rig != null else null
	if sk == null:
		return
	var old := sk.get_node_or_null("Handlebar") as BoneAttachment3D
	if old != null:
		old.visible = on
		return
	if not on:
		return
	var bone := sk.find_bone("ValveBiped.Bip01_Head1")
	if bone == -1:
		return
	var hold := BoneAttachment3D.new()
	hold.name = "Handlebar"
	sk.add_child(hold)
	hold.bone_idx = bone
	var m := MeshInstance3D.new()
	m.mesh = _shape()
	m.material_override = _wax()
	hold.add_child(m)
	m.transform = sk.get_bone_global_rest(bone).affine_inverse() * Transform3D(Basis.IDENTITY, LIP)
	LiveStage.show_up(hold)


static func _wax() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOUR
	m.roughness = 0.38
	m.metallic_specular = 0.6
	return m


static func _shape() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [1.0, -1.0]:
		var c := Curve3D.new()
		var thick := Curve.new()
		thick.max_value = 1.0
		var pts: Array[Vector3] = []
		for e in LINE:
			pts.append(Vector3(s * e[0], -e[1], e[2]))
		for i in pts.size():
			var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
			c.add_point(pts[i], -d, d)
		var long := c.get_baked_length()
		for i in pts.size():
			thick.add_point(Vector2(c.get_closest_offset(pts[i]) / long, LINE[i][3]))
		var rings := []
		var n := 44
		for i in n + 1:
			var at := c.sample_baked(long * i / n)
			var y := (c.sample_baked(minf(long, long * i / n + 0.1)) - c.sample_baked(maxf(0.0, long * i / n - 0.1))).normalized()
			var x := y.cross(Vector3(0, -1, 0)).normalized()
			var z := x.cross(y)
			var r := thick.sample(float(i) / n)
			var ring := []
			for k in 13:
				var a := TAU * k / 12.0
				# (strands: twelve sides, every other one a little further in)
				var q := r * (1.0 if k % 2 == 0 else 0.86)
				ring.append([at + (x * cos(a) + z * sin(a) * 0.8) * q, x * cos(a) + z * sin(a)])
			rings.append(ring)
		for i in n:
			for k in 12:
				var six := [rings[i][k], rings[i + 1][k], rings[i][k + 1], rings[i][k + 1], rings[i + 1][k], rings[i + 1][k + 1]]
				if s < 0.0:
					six.reverse()
				for e in six:
					st.set_normal(e[1])
					st.add_vertex((e[0] as Vector3) * CM)
	_mesh = st.commit()
	return _mesh


## Out of the fire, under the hose: his hair gone, his armour and face black.
static func burnt(rig: TrooperRig) -> void:
	wear(rig, false)
	var soot := CineKit.shader_mat(SOOT, {"grime": load(LiveSet.GRIME)})
	# (on his skin only smudges: you must still see who it is)
	var smudge := CineKit.shader_mat(SOOT, {"grime": load(LiveSet.GRIME), "lo": 0.485, "hi": 0.56, "k": 0.74})
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if m.name.contains("hair"):
			m.visible = false
		else:
			m.material_overlay = smudge if m.name.contains("head") or m.name.contains("face") else soot
