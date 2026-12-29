class_name ListeningPost
extends Node3D
## A Separatist listening post, our own: a barrel of a hull between the rocks,
## a big dish that never quite holds still, two small ones, a long mast of
## aerials under it and two ball turrets. 77 m from end to end; 1 unit = 1 m in
## here, and FlightPatrol draws it at SCALE.
##
## Its pieces are its own to lose: down() runs fire along it, then the hull
## goes in the middle and every piece drifts off by itself, burning.

const SCALE := 0.115
const HULL := Color("827d70")
const DARK := Color("3c3d40")
const BLUE := Color("41566f")

const DISH := "
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	// Panels between ribs, ring by ring; darker behind.
	float r = length(p.xz);
	float a = atan(p.z, p.x) / 6.2831853 + 0.5;
	float n = r > 9.5 ? 36.0 : (r > 4.5 ? 18.0 : 9.0);
	float ga = abs(fract(a * n) - 0.5) / n * 6.2831853 * r;
	float gr = abs(fract(r / 2.45) - 0.5) * 2.45;
	float pa = fwidth(r) * 1.2;
	float line = max(smoothstep(0.075 + pa, 0.02, 0.5 / n * 6.2831853 * r - ga), smoothstep(0.075 + pa, 0.02, 1.225 - gr));
	float s = texture(wear, p.xz * 0.045).r;
	float tone = fract(sin(dot(floor(vec2(a * n, r / 2.45)), vec2(12.98, 78.23))) * 43758.5);
	vec3 c = mix(vec3(0.46, 0.455, 0.43), vec3(0.56, 0.55, 0.52), tone) * mix(0.72, 1.1, s);
	c = mix(c, vec3(0.10, 0.10, 0.11), line * 0.85);
	if (!FRONT_FACING) { c *= 0.42; }
	c = mix(c, vec3(0.20, 0.27, 0.36), step(12.3, r) * step(r, 13.9) * 0.85);
	ALBEDO = c;
	ROUGHNESS = mix(0.42, 0.75, s);
	METALLIC = 0.25;
}
"
## Where it was torn: embers that go out.
const TORN := "
shader_type spatial;
render_mode cull_disabled;
uniform float heat = 1.0;
varying vec3 p;
float hash(vec2 q) { return fract(sin(dot(q, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = VERTEX; VERTEX.y += (noise(p.xz * 0.9) - 0.5) * 3.0; }
void fragment() {
	float n = noise(p.xz * 1.1) * 0.6 + noise(p.xz * 3.7) * 0.4;
	float bar = step(0.80, fract(p.x * 0.23)) + step(0.84, fract(p.z * 0.31));
	ALBEDO = mix(vec3(0.018, 0.017, 0.016), vec3(0.07), clamp(bar, 0.0, 1.0));
	ROUGHNESS = 0.9;
	float h = smoothstep(0.62 - heat * 0.35, 0.95, n + 0.15 * heat);
	EMISSION = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.75, 0.35), h) * h * 1.25 * heat;
}
"

var parts := {}                      ## name -> Node3D, each with its middle as its origin
var turrets: Array[Node3D] = []
var fx: SpaceFx
var broke := false
var _dying := -1.0
var _loose: Array = []               # {node, vel, axis, rate}
var _torn: Array = []
var _lamps: Array = []
var _mats := {}
var _t := 0.0
var _next := 0.0


func _init() -> void:
	scale = Vector3.ONE * SCALE
	_build()


# ================================================================ making it

func _paint(col: Color, painted := 0.0, tile := 13.0, rough := 0.6) -> ShaderMaterial:
	var key := "%s/%.1f/%.1f" % [col.to_html(), painted, tile]
	if not _mats.has(key):
		_mats[key] = CineKit.shader_mat(HullPaint.SHADER, {"base": col, "plates": load(HullPaint.PLATES), "plates_n": load(HullPaint.PLATES_N), "tile": tile, "painted": painted, "rough": rough, "metal": 0.16, "contrast": 1.0, "upright": 1.0})
	return _mats[key]


func _part(called: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = called
	n.position = at
	add_child(n)
	parts[called] = n
	return n


func _put(on: Node3D, mesh: Mesh, xf: Transform3D, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = xf
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader.code == HullPaint.SHADER:
		mat = mat.duplicate()
		mat.set_shader_parameter("to_ship", on.transform * xf)
	m.material_override = mat
	on.add_child(m)
	return m


## A shape turned on a lathe: [[radius, height], ...] from the bottom up.
static func lathe(profile: Array, sides: int, smooth := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if smooth else -1)
	for i in profile.size() - 1:
		var a: Array = profile[i]
		var b: Array = profile[i + 1]
		for k in sides:
			var u := TAU * k / sides
			var v := TAU * (k + 1) / sides
			var q := [Vector3(cos(u) * a[0], a[1], sin(u) * a[0]), Vector3(cos(v) * a[0], a[1], sin(v) * a[0]), Vector3(cos(v) * b[0], b[1], sin(v) * b[0]), Vector3(cos(u) * b[0], b[1], sin(u) * b[0])]
			for j in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[j])
	st.generate_normals()
	st.index()
	return st.commit()


static func _box(size: Vector3) -> Mesh:
	return ShipKit.box(size)


func _bar(on: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides := 8) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var d := (b - a).normalized()
	_put(on, c, Transform3D(Basis(Quaternion(Vector3.UP, d)) if absf(d.y) < 0.9999 else Basis.IDENTITY, (a + b) * 0.5), mat)


func _build() -> void:
	var hull := _paint(HULL)
	var dark := _paint(DARK, 0.0, 9.0, 0.7)
	var blue := _paint(BLUE, 1.0, 11.0)
	var steel := Models.mat(Color("6d7073"), 0.35, 0.55)
	var black := Models.mat(Color("191b1e"), 0.2, 0.7)
	# ---- the hull, in two halves: it goes at y = 0
	var top := _part("top", Vector3(0, 5, 0))
	var low := _part("low", Vector3(0, -7, 0))
	_put(top, lathe([[9.6, -5.0], [9.6, -1.2], [10.3, -0.8], [10.3, 0.8], [9.6, 1.2], [8.6, 3.2], [6.0, 4.6], [6.0, 6.0]], 16), Transform3D.IDENTITY, hull)
	_put(top, lathe([[5.4, 5.6], [5.4, 7.4], [3.4, 8.8], [3.4, 9.8], [0.0, 9.8]], 16), Transform3D.IDENTITY, dark)
	_put(top, lathe([[9.72, -4.4], [9.72, -2.9]], 16), Transform3D.IDENTITY, blue)
	_put(low, lathe([[0.0, -10.2], [2.6, -10.2], [3.4, -8.0], [5.6, -6.6], [8.2, -5.4], [9.6, -2.4], [9.6, 1.4], [9.0, 1.9], [9.0, 3.2], [9.6, 3.7], [9.6, 7.0]], 16), Transform3D.IDENTITY, hull)
	_put(low, lathe([[9.12, 2.0], [9.12, 3.1]], 16), Transform3D.IDENTITY, black)
	for k in 8:
		# fins up its sides, boxes and pipes between them
		var a := TAU * (k + 0.5) / 8.0
		var b := Basis(Vector3.UP, -a)
		_put(low, _box(Vector3(2.2, 9.4, 0.9)), Transform3D(b, b * Vector3(10.0, 1.2, 0)), dark if k % 2 else hull)
		_put(low, _box(Vector3(2.5, 1.2, 1.3)), Transform3D(b, b * Vector3(10.1, 5.6, 0)), blue)
		_put(low, _box(Vector3(1.2, 1.6, 2.6)), Transform3D(b, b * Vector3(9.9, -1.6, 2.3)), dark)
		_put(top, _box(Vector3(1.6, 1.0, 3.2)), Transform3D(b, b * Vector3(9.5, 2.0, 1.4)), dark)
		_put(top, _box(Vector3(0.7, 3.4, 0.7)), Transform3D(b, b * Vector3(9.9, -2.6, 0)), steel)
		_bar(low, b * Vector3(10.2, -4.0, -1.6), b * Vector3(10.2, 6.6, -1.6), 0.22, steel)
		_bar(low, b * Vector3(10.1, -4.0, -2.2), b * Vector3(10.1, 6.6, -2.2), 0.16, black)
	# (what the droids look out of: a slit all the way round)
	var slit := CineKit.shader_mat("shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float on = 1.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = atan(p.z, p.x) / 6.2831853 * 64.0;
	float b = smoothstep(0.12, 0.2, fract(a)) * smoothstep(0.88, 0.8, fract(a));
	float l = step(0.35, fract(sin(floor(a) * 91.7) * 4375.5));
	ALBEDO = mix(vec3(0.012, 0.014, 0.018), vec3(1.0, 0.42, 0.16) * 1.6, b * l * on);
}", {})
	_mats["slit"] = slit
	_put(low, lathe([[9.16, 2.25], [9.16, 2.85]], 32), Transform3D.IDENTITY, slit)
	# ---- the big dish on its yoke
	var dish := _part("dish", Vector3(0, 17.5, 0))
	_put(dish, lathe([[2.0, -3.2], [2.0, -1.6], [2.8, -1.2], [2.8, 0.6], [1.6, 1.4], [0.0, 1.4]], 14), Transform3D.IDENTITY, dark)
	for s in [-1.0, 1.0]:
		_put(dish, _box(Vector3(0.9, 5.6, 1.7)), Transform3D(Basis(Vector3.BACK, -0.16 * s), Vector3(3.0 * s, 1.8, 0)), hull)
		_put(dish, lathe([[0.0, -0.7], [1.1, -0.7], [1.1, 0.7], [0.0, 0.7]], 14), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(3.5 * s, 4.0, 0)), steel)
	var tip := Node3D.new()
	tip.name = "tip"
	tip.position = Vector3(0, 4.2, 0)
	tip.rotation = Vector3(0.95, 0, 0)
	dish.add_child(tip)
	parts["tip"] = tip
	_dish(tip, 15.0, 4.4, dark, steel, true)
	# ---- a small one on an arm to either side
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var arm := _part("arm%d" % i, Vector3(13.5 * s, -3.4 + 2.0 * i, 0))
		_put(arm, _box(Vector3(8.4, 1.5, 1.9)), Transform3D(Basis(Vector3.BACK, 0.06 * s), Vector3(-0.4 * s, 0, 0)), hull)
		_put(arm, _box(Vector3(3.0, 1.9, 2.3)), Transform3D(Basis(Vector3.BACK, 0.06 * s), Vector3(1.4 * s, 0, 0)), blue)
		_bar(arm, Vector3(-3.6 * s, 2.8, 0), Vector3(2.6 * s, 0.6, 0), 0.24, steel)
		_bar(arm, Vector3(-3.6 * s, -2.8, 0.4), Vector3(2.6 * s, -0.6, 0.4), 0.24, steel)
		var j := Node3D.new()
		j.position = Vector3(4.4 * s, 0.9, 0)
		j.rotation = Vector3(0.7 if i == 0 else -0.9, 0.5 * s, -0.9 * s)
		arm.add_child(j)
		_dish(j, 5.6, 1.7, dark, steel, false)
	# ---- the mast under it
	var mast := _part("mast", Vector3(0, -30, 0))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		_bar(mast, o * 2.2 + Vector3(0, 13.2, 0), o * 0.5 + Vector3(0, -14, 0), 0.2, steel)
	for r in 9:
		var y := 11.5 - r * 2.9
		var w := lerpf(2.2, 0.5, (13.2 - y) / 27.2)
		var w2 := lerpf(2.2, 0.5, clampf((13.2 - y + 2.9) / 27.2, 0, 1))
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var b := TAU * (k + 1.5) / 4.0
			_bar(mast, Vector3(cos(a), 0, sin(a)) * w + Vector3(0, y, 0), Vector3(cos(b), 0, sin(b)) * w + Vector3(0, y, 0), 0.11, steel, 6)
			_bar(mast, Vector3(cos(a), 0, sin(a)) * w + Vector3(0, y, 0), Vector3(cos(b), 0, sin(b)) * w2 + Vector3(0, y - 2.9, 0), 0.08, steel, 6)
	for r in 6:
		var y := -1.0 - r * 2.3
		var long := 7.6 - r * 0.9
		var turn := Vector3.RIGHT.rotated(Vector3.UP, 0.4 if r % 2 else 0.4 + PI / 2.0)
		_bar(mast, turn * long + Vector3(0, y, 0), -turn * long + Vector3(0, y, 0), 0.12, black, 6)
		for e in [-1.0, 1.0]:
			_bar(mast, turn * long * e + Vector3(0, y - 1.0, 0), turn * long * e + Vector3(0, y + 1.0, 0), 0.10, steel, 6)
	_bar(mast, Vector3(0, -13, 0), Vector3(0, -19.5, 0), 0.13, black, 6)
	_put(mast, _box(Vector3(2.6, 2.2, 2.6)), Transform3D(Basis(Vector3.UP, 0.78), Vector3(0, 5.6, 0)), dark)
	# ---- its guns
	for s in [-1.0, 1.0]:
		var base := lathe([[2.4, -0.8], [2.4, 0.4], [1.7, 1.0], [0.0, 1.0]], 14)
		var way := Basis(Vector3.BACK, -PI / 2.0 * s) * Basis.IDENTITY
		_put(top, base, Transform3D(way, Vector3(9.4 * s, -1.4, 4.4)).rotated_local(Vector3.UP, 0.0), dark)
		var g := Node3D.new()
		g.position = Vector3(11.0 * s, -1.4, 4.4)
		g.rotation.y = PI / 2.0 * s
		top.add_child(g)
		turrets.append(g)
		var ball := SphereMesh.new()
		ball.radius = 1.5
		ball.height = 3.0
		_put(g, ball, Transform3D.IDENTITY, hull)
		for e in [-0.55, 0.55]:
			_bar(g, Vector3(e, 0.1, 0.8), Vector3(e, 0.1, 5.2), 0.24, steel, 10)
			_bar(g, Vector3(e, 0.1, 4.6), Vector3(e, 0.1, 5.5), 0.36, black, 10)
	# ---- red lamps at its ends
	for e in [[mast, Vector3(0, -19.7, 0)], [tip, Vector3(0, 10.4, 0)], [parts.arm0, Vector3(-5.2, 0, 0)], [parts.arm1, Vector3(5.2, 0, 0)], [top, Vector3(0, 10.2, 0)]]:
		var l := _put(e[0], _box(Vector3.ONE * 0.55), Transform3D(Basis.IDENTITY, e[1]), RoomDressing._emit(Color(1.0, 0.16, 0.08), 2.6))
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamps.append(l)
	_merge()


## A dish looking up its own +y, its feed held over it by three legs.
func _dish(on: Node3D, r: float, deep: float, dark: Material, steel: Material, big: bool) -> void:
	var prof := []
	var n := 12
	for i in n + 1:
		var u := float(i) / n
		prof.append([r * u, deep * u * u])
	var m := MeshInstance3D.new()
	m.mesh = lathe(prof, 48 if big else 28, true)
	var mat := CineKit.shader_mat(DISH, {"wear": load(LiveSet.SCUFFED)})
	m.material_override = mat
	if not big:
		m.scale = Vector3.ONE
		m.mesh = lathe(prof.map(func(e): return [e[0] * 15.0 / r, e[1] * 15.0 / r]), 28, true)
		m.scale = Vector3.ONE * r / 15.0
	on.add_child(m)
	_put(on, lathe([[r, deep - 0.05], [r + 0.02 * r, deep - 0.03 * r], [r + 0.035 * r, deep + 0.02 * r], [r, deep + 0.03 * r]], 48 if big else 28, true), Transform3D.IDENTITY, steel)
	# ribs and a ring behind it
	var ribs := 12 if big else 6
	for k in ribs:
		var a := TAU * k / ribs
		var o := Vector3(cos(a), 0, sin(a))
		for j in 3:
			var u0 := 0.12 + j * 0.28
			var u1 := u0 + 0.28
			_bar(on, o * r * u0 + Vector3(0, deep * u0 * u0 - 0.028 * r, 0), o * r * u1 + Vector3(0, deep * u1 * u1 - 0.028 * r, 0), 0.016 * r, steel, 6)
	_put(on, lathe([[r * 0.10, -0.10 * r], [r * 0.2, -0.07 * r], [r * 0.2, 0.0]], 14), Transform3D.IDENTITY, dark)
	var feed := Vector3(0, r * r / (4.0 * deep) * 0.72, 0)
	for k in 3:
		var a := TAU * k / 3.0
		_bar(on, Vector3(cos(a), 0, sin(a)) * r * 0.82 + Vector3(0, deep * 0.67, 0), feed, 0.011 * r, steel, 6)
	_put(on, lathe([[r * 0.045, -0.05 * r], [r * 0.075, -0.03 * r], [r * 0.055, 0.07 * r], [0.0, 0.08 * r]], 12), Transform3D(Basis.IDENTITY, feed), dark)


## One mesh for each paint in each piece.
func _merge() -> void:
	var under: Array = [self]
	while not under.is_empty():
		var on: Node = under.pop_back()
		var heaps := {}
		for c in on.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).scale.is_equal_approx(Vector3.ONE) and not _lamps.has(c):
				var mat := (c as MeshInstance3D).material_override
				var key: Variant = mat
				if mat is ShaderMaterial and (mat as ShaderMaterial).shader.code == HullPaint.SHADER:
					key = "%s/%s/%s" % [mat.get_shader_parameter("base"), mat.get_shader_parameter("painted"), mat.get_shader_parameter("tile")]
				if not heaps.has(key):
					heaps[key] = []
				heaps[key].append(c)
			elif c is Node3D and not c is MeshInstance3D:
				under.append(c)
		for key in heaps:
			var h: Array = heaps[key]
			var st := SurfaceTool.new()
			for m: MeshInstance3D in h:
				st.append_from(m.mesh, 0, m.transform)
			var one := MeshInstance3D.new()
			one.mesh = st.commit()
			one.material_override = h[0].material_override
			if key is String:
				(one.material_override as ShaderMaterial).set_shader_parameter("to_ship", _in_me(on))
			on.add_child(one)
			for m: MeshInstance3D in h:
				on.remove_child(m)
				m.free()


func _in_me(n: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while n != self:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


# ================================================================ while it stands

## at: what its guns follow (world), or null.
func frame(dt: float, at: Variant = null) -> void:
	_t += dt
	if _dying < 0.0:
		var dish: Node3D = parts.dish
		dish.rotation.y = 0.9 * sin(_t * 0.17) + 0.35 * sin(_t * 0.41 + 1.0)
		(parts.tip as Node3D).rotation.x = 0.85 + 0.28 * sin(_t * 0.23)
		for l: MeshInstance3D in _lamps:
			l.visible = fmod(_t, 1.4) < 0.75
		if at != null:
			for g in turrets:
				var l: Vector3 = (g.get_parent() as Node3D).global_transform.affine_inverse() * (at as Vector3) - g.position
				if l.length() > 0.1 and absf(l.normalized().y) < 0.98:
					g.basis = g.basis.orthonormalized().slerp(Basis.looking_at(-l.normalized(), Vector3.UP), 1.0 - exp(-dt * 4.0)).orthonormalized()
		return
	_dying += dt
	if not broke:
		_next -= dt
		if _next <= 0.0:
			_next = lerpf(0.2, 0.07, clampf(_dying / 0.95, 0, 1))
			var a := randf() * TAU
			var p := global_transform * Vector3(cos(a) * 10.5, randf_range(-11, 9), sin(a) * 10.5)
			fx.pop(p, randf_range(0.5, 1.1), (p - global_position).normalized() * 1.5)
			fx.shards(p, 3, 0.07, 6.0, 1.4)
			(_mats.slit as ShaderMaterial).set_shader_parameter("on", float(randf() < 0.5))
		if _dying >= 0.95:
			_break()
		return
	var u := _dying - 0.95
	for l in _loose:
		var n: Node3D = l.node
		n.global_position += l.vel * dt
		n.global_basis = Basis(l.axis, float(l.rate) * dt) * n.global_basis
		l.vel *= 1.0 - 0.10 * dt
		if u < 9.0 and randf() < dt * lerpf(7.0, 0.8, u / 9.0):
			var p := n.global_transform * Vector3(randfn(0, 3), randfn(0, 2), randfn(0, 3))
			fx.fire(p, randf_range(0.5, 1.5), randf_range(0.7, 1.4), l.vel * 0.7)
	for m: ShaderMaterial in _torn:
		m.set_shader_parameter("heat", maxf(0.0, 1.15 - u * 0.17))


# ================================================================ and when it doesn't

func down(with: SpaceFx) -> void:
	if _dying >= 0.0:
		return
	fx = with
	_dying = 0.0
	Sfx.play_from("hull_hit", self, Vector3.ZERO, 2.0)


func _break() -> void:
	broke = true
	var core := global_position
	fx.blast(core, 5.2)
	fx.flash(core, 17.0, Color(1.0, 0.82, 0.6), 0.4, 0.9)
	fx.ring(core, 22.0, 1.1, Color(1.0, 0.65, 0.35, 0.6), global_basis.y.normalized())
	fx.shards(core, 40, 0.22, 11.0, 5.0)
	for i in 4:
		fx.pop(global_transform * Vector3(randfn(0, 8), randfn(0, 10), randfn(0, 8)), randf_range(1.2, 2.2), Vector3.ZERO, 0.1 + i * 0.13)
	Sfx.play("boom_ship", -1.0, 0.05)
	(_mats.slit as ShaderMaterial).set_shader_parameter("on", 0.0)
	for l: MeshInstance3D in _lamps:
		l.hide()
	for e in [["top", -5.0], ["low", 7.0]]:
		var m := MeshInstance3D.new()
		var d := lathe([[9.4, 0.0], [7.0, 0.6], [4.5, -0.5], [2.0, 0.7], [0.0, 0.0]], 24)
		m.mesh = d
		var mat := CineKit.shader_mat(TORN, {})
		m.material_override = mat
		m.position = Vector3(0, float(e[1]), 0)
		(parts[e[0]] as Node3D).add_child(m)
		_torn.append(mat)
	for k: String in ["top", "low", "dish", "arm0", "arm1", "mast"]:
		var n: Node3D = parts[k]
		var out := (n.global_position - core)
		out = out.normalized() if out.length() > 0.01 else Vector3.UP
		out = (out + Vector3(randfn(0, 0.35), randfn(0, 0.35), randfn(0, 0.35))).normalized()
		_loose.append({"node": n, "vel": out * {"top": 1.6, "low": 1.5, "dish": 4.2, "arm0": 5.2, "arm1": 4.8, "mast": 2.6}[k], "axis": Vector3(randfn(0, 1), randfn(0, 0.6), randfn(0, 1)).normalized(), "rate": randf_range(0.18, 0.5) * (1.6 if k.begins_with("arm") or k == "dish" else 0.7)})
