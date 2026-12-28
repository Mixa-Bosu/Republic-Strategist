class_name VetGunshipLeaf
extends MeshInstance3D
## The sliding leaf of the gunship's side door, starboard (Casper, Dec 28: "They
## phase through the door of the LAAT here"). The model has only the opening and,
## behind it, her flank: a hollow wall 8 cm thick. The leaf runs in that hollow.
## Every point of it follows her wall wherever it is on its way, so it never comes
## out through her skin (ROWS: her outer skin at three places along her, measured
## off the model).

## [height, x at Z0, x at Z1, x at Z2]
const ROWS := [[-1.50, 1.50, 1.73, 1.80], [-1.35, 1.52, 1.73, 1.82], [-1.25, 1.51, 1.71, 1.80], [-1.10, 1.48, 1.64, 1.79], [-0.85, 1.36, 1.52, 1.70],
	[-0.60, 1.23, 1.39, 1.60], [-0.35, 1.10, 1.26, 1.45], [-0.10, 0.96, 1.13, 1.32], [0.10, 0.85, 1.03, 1.21], [0.30, 0.74, 0.93, 1.11],
	[0.45, 0.69, 0.85, 1.03], [0.60, 0.68, 0.77, 0.95], [0.75, 0.67, 0.75, 0.88], [1.04, 0.66, 0.75, 0.82]]
const Z0 := -0.45
const Z1 := 1.90
const Z2 := 4.25
const FROM := -0.475                     ## the leaf's own front edge while it's shut
const LONG := 2.41
const RUN := 2.39
const COLS := 14
const CODE := "shader_type spatial; render_mode cull_disabled;
uniform float d = 0.0;
varying vec2 q;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	// VERTEX.x: her skin at Z2. UV2: at Z0 and Z1. UV: how deep in the wall, and how far up the leaf.
	q = vec2(VERTEX.z + 0.475, UV.y);
	float z = VERTEX.z + d;
	VERTEX = vec3((z < 1.90 ? mix(UV2.x, UV2.y, (z + 0.45) / 2.35) : mix(UV2.y, VERTEX.x, (z - 1.90) / 2.35)) + UV.x, VERTEX.y, z);
}
void fragment() {
	float dirt = n(q * 3.1) * 0.55 + n(q * 11.0) * 0.30 + n(q * 47.0) * 0.15;
	vec3 y = vec3(0.36, 0.40, 0.030) * (0.65 + 0.5 * dirt);
	vec3 c = mix(vec3(0.150, 0.160, 0.140), vec3(0.260, 0.270, 0.235), dirt);
	// A stripe of her yellow under the roof, like the one round the opening.
	c = mix(c, y * 0.8, step(abs(q.y - 1.96), 0.05) * step(0.30, dirt));
	// Her paint: teeth along the bottom, and stripes on the edge that comes to meet the post.
	float teeth = 0.13 + 0.24 * abs(fract(q.x * 3.7) - 0.5) * (0.6 + 0.9 * h(vec2(floor(q.x * 3.7), 3.0)));
	c = mix(c, y, step(q.y, teeth) * step(0.32, dirt));
	float band = step(q.x, 0.17);
	c = mix(c, step(0.5, fract((q.x + q.y) * 3.4)) > 0.5 ? y : vec3(0.018), band);
	// Panel joints, and the frame of the two hatches in it.
	float j = min(min(abs(q.x - 0.19), abs(q.x - 1.28)), min(abs(q.x - 2.30), min(abs(q.y - 0.52), abs(q.y - 1.50))));
	float line = 1.0 - smoothstep(0.005, 0.010, j);
	c *= 1.0 - 0.75 * line;
	c *= 1.0 + 0.5 * smoothstep(0.010, 0.014, j) * (1.0 - smoothstep(0.014, 0.022, j));
	c = mix(c, vec3(0.20), step(0.80, n(q * vec2(90.0, 14.0))) * step(0.66, n(q * 5.0 + 9.0)) * 0.35);
	ALBEDO = c; ROUGHNESS = 0.62 + 0.25 * dirt; METALLIC = 0.25; SPECULAR = 0.4;
}"

var _mat: ShaderMaterial


static func make() -> VetGunshipLeaf:
	var l := VetGunshipLeaf.new()
	l.name = "Leaf"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:                  # its outside, and its inside
		var up := 0.0
		for i in ROWS.size() - 1:
			var a: Array = ROWS[i]
			var b: Array = ROWS[i + 1]
			var len := Vector2(b[1] - a[1], b[0] - a[0]).length()
			for c in COLS:
				var za := FROM + LONG * c / COLS
				var zb := FROM + LONG * (c + 1) / COLS
				l._quad(st, [[a, za, up], [b, za, up + len], [b, zb, up + len], [a, zb, up]], [_out(i) * side, _out(i + 1) * side, _out(i + 1) * side, _out(i) * side], [side, side, side, side])
			up += len
	var v := 0.0
	for i in ROWS.size() - 1:                        # and its front edge
		var a: Array = ROWS[i]
		var b: Array = ROWS[i + 1]
		var len := Vector2(b[1] - a[1], b[0] - a[0]).length()
		l._quad(st, [[a, FROM, v], [b, FROM, v + len], [b, FROM, v + len], [a, FROM, v]], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], [1.0, 1.0, -1.0, -1.0])
		v += len
	l._mat = CineKit.shader_mat(CODE)
	l.mesh = st.commit()
	l.material_override = l._mat
	l.custom_aabb = AABB(Vector3(0.6, -1.5, FROM), Vector3(1.3, 2.6, LONG + RUN))
	return l


## Which way her skin faces at a row.
static func _out(i: int) -> Vector3:
	var a: Array = ROWS[maxi(i - 1, 0)]
	var b: Array = ROWS[mini(i + 1, ROWS.size() - 1)]
	return Vector3(b[0] - a[0], a[1] - b[1], 0).normalized()


func _quad(st: SurfaceTool, p: Array, n: Array, deep: Array) -> void:
	var at := func(k: int) -> Vector3: return Vector3(float(p[k][0][1]) + (0.014 * float(deep[k])), p[k][0][0], p[k][1])
	var flip: bool = ((at.call(1) - at.call(0)) as Vector3).cross(at.call(2) - at.call(0)).dot(n[0]) > 0.0
	for k: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		var row: Array = p[k][0]
		st.set_normal(n[k])
		st.set_uv(Vector2(-0.028 if float(deep[k]) > 0.0 else -0.056, p[k][2]))
		st.set_uv2(Vector2(row[1], row[2]))
		st.add_vertex(Vector3(row[3], row[0], p[k][1]))


## 0 shut .. 1 all the way back.
func slide(k: float) -> void:
	_mat.set_shader_parameter("d", RUN * k)
