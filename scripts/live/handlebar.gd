class_name Handlebar
extends RefCounted
## Corporal Hunker's moustache (Casper, Dec 26: "had a handlebar moustache
## which he was consistently grilled for it by his higher ups"): waxed, curled,
## four centimetres past regulation on each side. A shape of our own on the
## clones' head. And what the fire left of him: no moustache, soot, a burn.

const CM := 0.01 / 123.69                                   # a centimetre in the clones' own units
const LIP := Vector3(0.000058, -0.00073, 0.01259)            # the middle of his upper lip, where he stands at rest (his front is -y, z is up)
## One half of it, in centimetres from there: out to his left, ahead, up, how thick.
const LINE := [[0.0, 0.0, 0.25, 0.42], [1.1, 0.12, 0.12, 0.68], [2.5, 0.02, -0.28, 0.66], [4.1, -0.45, -0.42, 0.50], [5.7, -1.05, 0.05, 0.37],
	[7.0, -1.35, 1.05, 0.28], [7.5, -1.35, 2.3, 0.21], [6.9, -1.15, 3.25, 0.15], [6.0, -0.95, 3.35, 0.10], [5.55, -0.85, 2.85, 0.05]]
const COLOUR := Color("2c1c12")

## What a fire leaves on a man who was hosed down in time (Casper, Dec 28, on
## the first one: "it covers his skin and does not look good at all"). His
## armour is still white: scorched from the boots up, on both forearms and
## across one side of his chest, soft like smoke and darkest in the middle. On
## his face three smudges and a burn where the moustache was. All of it is laid
## out on the man as he stands at rest (CUSTOM0, in metres: x to his left, y to
## his back, z up), so it stays where it is on him however he moves.
const SOOT := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform int what = 0;
varying vec3 p;
float dice(vec3 c) { c = fract(c * vec3(0.1031, 0.1030, 0.0973)); c += dot(c, c.yxz + 33.33); return fract((c.x + c.y) * c.z); }
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dice(i), dice(i + vec3(1, 0, 0)), f.x), mix(dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), f.x), mix(dice(i + vec3(0, 1, 1)), dice(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float cloud(vec3 x) { return noise(x) * 0.46 + noise(x * 2.1 + 7.0) * 0.26 + noise(x * 4.3 + 3.0) * 0.17 + noise(x * 9.1) * 0.11; }
float spot(vec3 at, vec3 far, float rough) { return 1.0 - smoothstep(0.35, 1.0, length((p - at) / far) + rough); }
void vertex() { p = CUSTOM0.xyz; }
void fragment() {
	float fine = noise(p * 150.0);
	vec3 col = vec3(0.02, 0.016, 0.013);
	float a = 0.0;
	if (what == 0) {
		// (smoke goes up: longer than it's wide)
		float c = cloud(vec3(p.x * 9.0, p.y * 9.0, p.z * 4.2) + 4.0);
		float legs = 1.0 - smoothstep(0.02, 0.66, p.z);
		float arms = smoothstep(0.30, 0.62, abs(p.x));
		float chest = 1.0 - smoothstep(0.0, 0.24, length((p.xz - vec2(0.13, 1.20)) * vec2(1.0, 0.62)));
		float much = max(max(legs * 0.62, arms * 0.5), chest * 0.55);
		a = smoothstep(0.68, 1.02, c + much * 0.8) * (0.9 + 0.1 * fine);
		col = mix(vec3(0.13, 0.082, 0.05), col, smoothstep(0.12, 0.62, a));
		a *= 0.86;
	} else if (what == 1) {
		float r = (cloud(p * 46.0) - 0.5) * 1.5;
		float s = max(max(spot(vec3(0.058, -0.052, 1.592), vec3(0.030, 0.05, 0.021), r), 0.8 * spot(vec3(-0.026, -0.085, 1.668), vec3(0.042, 0.05, 0.013), r)),
			0.85 * spot(vec3(-0.050, -0.045, 1.535), vec3(0.030, 0.05, 0.022), r));
		float burn = spot(vec3(0.010, -0.095, 1.5655), vec3(0.058, 0.05, 0.0125), r * 0.55);
		a = s * 0.55;
		float b = burn * 0.62 * (0.7 + 0.3 * fine) * (1.0 - s);
		col = mix(vec3(0.045, 0.032, 0.024), vec3(0.30, 0.05, 0.03), b / max(a + b, 0.001));
		a = a + b;
	} else {
		// (ash in his hair)
		a = 0.34 * smoothstep(0.42, 0.75, cloud(p * 30.0));
		col = vec3(0.20, 0.17, 0.15);
	}
	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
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


## Out of the fire, under the hose: no moustache, soot on him (SOOT).
static func burnt(rig: TrooperRig) -> void:
	wear(rig, false)
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.skin == null or not m.mesh is ArrayMesh:
			continue
		var what := 2 if m.name.contains("hair") else (1 if m.name.contains("head") else 0)
		m.mesh = _at_rest(m.mesh)
		m.material_overlay = CineKit.shader_mat(SOOT, {"what": what})


## The same mesh, and every point of it knows where it is on him while he
## stands at rest: a shader only gets to see it where his bones have taken it.
static func _at_rest(mesh: ArrayMesh) -> ArrayMesh:
	if mesh.has_meta("at_rest"):
		return mesh
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var at := PackedFloat32Array()
		at.resize(pts.size() * 3)
		for k in pts.size():
			at[k * 3] = pts[k].x * 0.01 / CM
			at[k * 3 + 1] = pts[k].y * 0.01 / CM
			at[k * 3 + 2] = pts[k].z * 0.01 / CM
		a[Mesh.ARRAY_CUSTOM0] = at
		var eight := mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i), a, [], {}, eight | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(i, mesh.surface_get_material(i))
	out.custom_aabb = mesh.custom_aabb
	out.set_meta("at_rest", true)
	return out
