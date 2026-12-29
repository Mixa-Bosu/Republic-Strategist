class_name CrewTools
extends RefCounted
## The things the clones aboard work with (CrewJob): what they carry on their
## belts, and what stands about the ship for them to pick up. Small and plain,
## built here.
##
## Hand tools are made for TrooperRig.hand_prop: x runs through his fist
## towards his thumb, z along his fingers, y out of his palm. The broom stands
## on its bristles and runs up along y; the strings run along the x of the
## guitar, its front towards z.

const BROOM := 1.46            # metres, bristles to the end of its handle
const NECK := 0.1              # and up to where that goes in, and turns
const CRATE := Vector3(0.44, 0.27, 0.3)
const CASE := Vector3(1.3, 0.8, 0.81)      # the case it's made of, at its own size

static var _mats := {}


static func _mat(col: Color, metal := 0.0, rough := 0.7) -> Material:
	var key := [col, metal, rough]
	if not _mats.has(key):
		_mats[key] = Models.mat(col, metal, rough)
	return _mats[key]


static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	return RoomDressing._box(parent, size, at, mat)


## A rod from `a` to `b`.
static func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, r2 := -1.0, sides := 10) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0.0 else r2
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = mat
	var y := a.direction_to(b)
	var x := y.cross(Vector3(0.0, 0.0, 1.0) if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	parent.add_child(m)
	return m


# ---------------------------------------------------------------- off his belt

## A fusion cutter: its tip is at x 0.17.
static func torch() -> Node3D:
	var n := Node3D.new()
	_rod(n, Vector3(-0.06, 0, 0), Vector3(0.075, 0, 0), 0.017, _mat(Color("30353c"), 0.3, 0.6))
	_rod(n, Vector3(0.075, 0, 0), Vector3(0.1, 0, 0), 0.021, _mat(Color("c98a2b"), 0.2, 0.55))
	_rod(n, Vector3(0.1, 0, 0), Vector3(0.17, 0, 0), 0.012, _mat(Color("8d949c"), 0.4, 0.4), 0.006)
	return n


## Its handle comes out of a right fist by the thumb: that is -x there (TrooperRig.hand_prop).
static func hammer() -> Node3D:
	var n := Node3D.new()
	_rod(n, Vector3(0.07, 0, 0), Vector3(-0.06, 0, 0), 0.016, _mat(Color("23272d"), 0.0, 0.85))
	_rod(n, Vector3(-0.06, 0, 0), Vector3(-0.21, 0, 0), 0.011, _mat(Color("8d949c"), 0.4, 0.4))
	_box(n, Vector3(0.042, 0.042, 0.12), Vector3(-0.21, 0, 0.005), _mat(Color("5d646d"), 0.4, 0.45))
	_box(n, Vector3(0.048, 0.048, 0.02), Vector3(-0.21, 0, 0.062), _mat(Color("8d949c"), 0.4, 0.35))
	return n


## A cloth: flat under his palm, or hanging from his fist (`hang`).
static func rag() -> Node3D:
	var n := Node3D.new()
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = _cloth()
	cloth.material_override = _woven()
	n.add_child(cloth)
	return n


## Where the cloth comes out of his fist, in his palm's own frame (z along his fingers).
const FIST := Vector3(0, 0.03, 0.03)

## How much of the cloth hangs, 0 to 1. Flat, it lies square to the ground, whichever
## way his fingers point; hanging, it goes straight down and doesn't turn as his hand
## does. `palm`: the frame it is held in, `was`: how it lay a frame ago. Returns how it
## lies (both in the world's space).
static func hang(cloth: Node3D, k: float, palm: Basis, was: Basis) -> Basis:
	var it := cloth.get_node("Cloth") as MeshInstance3D
	it.set_blend_shape_value(0, k)
	palm = palm.orthonormalized()
	var out := CrewHands.swing(was.y, palm.y, 1.0 - k)
	var down := Vector3.DOWN - out * out.dot(Vector3.DOWN)
	down = CrewHands.swing(down if down.length() > 0.1 else was.z, Vector3.DOWN, k)
	out = (out - down * out.dot(down)).normalized()
	var lies := Basis(out.cross(down), out, down)
	var turn := palm.inverse() * lies
	it.transform = Transform3D(turn, FIST * k - turn * FIST * k)
	return lies


static var _rag: ArrayMesh
static var _weave: StandardMaterial3D

const THREADS := 14            # squares along a side of the cloth


static func _cloth() -> ArrayMesh:
	if _rag == null:
		var flat_out := _spread(_crease)
		var n := THREADS + 1
		var index := PackedInt32Array()
		var uv := PackedVector2Array()
		for k in n * n:
			uv.append(Vector2(k / n, k % n) / THREADS)
			if k / n < THREADS and k % n < THREADS:
				index.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
		flat_out[Mesh.ARRAY_TEX_UV] = uv
		flat_out[Mesh.ARRAY_INDEX] = index
		_rag = ArrayMesh.new()
		_rag.add_blend_shape("hangs")
		_rag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flat_out, [_spread(_fold)])
		_rag.custom_aabb = AABB(Vector3(-0.16, -0.08, -0.14), Vector3(0.32, 0.16, 0.44))
	return _rag


## The points of the cloth and which way it faces there, lying as `how` has it.
static func _spread(how: Callable) -> Array:
	var at := PackedVector3Array()
	var facing := PackedVector3Array()
	for i in THREADS + 1:
		for j in THREADS + 1:
			var u := float(i) / THREADS * 2.0 - 1.0
			var v := float(j) / THREADS * 2.0 - 1.0
			var p: Vector3 = how.call(u, v)
			at.append(p)
			facing.append(((how.call(u, v + 0.02) as Vector3) - p).cross((how.call(u + 0.02, v) as Vector3) - p).normalized())
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = facing
	return out


## Flat on what he wipes, up in creases round his hand (u and v: -1 to 1 along its sides).
static func _crease(u: float, v: float) -> Vector3:
	var x := 0.1 * u + 0.012 * v + 0.004 * sin(v * 5.0)
	var z := 0.108 * v - 0.014 * u + 0.02 + 0.004 * sin(u * 6.0 + 1.0)
	var out := smoothstep(0.45, 1.0, maxf(absf(u), absf(v)))
	var up := 0.006 * sin(u * 7.0 + v * 2.0) + 0.005 * sin(v * 8.0 - u * 3.0)
	return Vector3(x, 0.009 - out * (0.008 + absf(up)) + 0.15 * up * (1.0 - out), z)


## Gathered in his fist, the rest of it down in folds.
static func _fold(u: float, v: float) -> Vector3:
	var down := (v + 1.0) * 0.5
	var wide := lerpf(0.032, 0.06, smoothstep(0.15, 1.0, down))
	var deep := lerpf(0.012, 0.02, down)
	return Vector3(wide * u + 0.006 * sin(down * 7.0), 0.03 + deep * sin(u * 8.0 + down * 1.5), 0.03 + 0.2 * down * (1.0 - 0.16 * u * u + 0.05 * sin(u * 3.0)))


static func _woven() -> StandardMaterial3D:
	if _weave == null:
		_weave = StandardMaterial3D.new()
		_weave.albedo_color = Color("7893ad")
		_weave.roughness = 1.0
		_weave.metallic_specular = 0.1
		_weave.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _weave


# ---------------------------------------------------------------- about the ship

static func broom() -> Node3D:
	var n := Node3D.new()
	_rod(n, Vector3(0, 0.1, 0), Vector3(0, BROOM, 0), 0.0125, _mat(Color("a9adb1"), 0.3, 0.5))
	_rod(n, Vector3(0, BROOM - 0.16, 0), Vector3(0, BROOM, 0), 0.0155, _mat(Color("c98a2b"), 0.0, 0.7))
	_rod(n, Vector3(0, NECK - 0.012, 0), Vector3(0, 0.19, 0), 0.02, _mat(Color("30353c"), 0.2, 0.6))
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = NECK
	n.add_child(head)
	_rod(head, Vector3(-0.024, 0, 0), Vector3(0.024, 0, 0), 0.024, _mat(Color("30353c"), 0.2, 0.6))
	_box(head, Vector3(0.4, 0.035, 0.07), Vector3(0, 0.082 - NECK, 0), _mat(Color("30353c"), 0.2, 0.6))
	_box(head, Vector3(0.39, 0.065, 0.055), Vector3(0, 0.0325 - NECK, 0), _mat(Color("6b5a43"), 0.0, 1.0))
	return n


## However its handle leans, the broom's head lies flat.
static func flat(n: Node3D) -> void:
	var head: Node3D = n.get_node_or_null("Head")
	var wide := n.global_basis.x * Vector3(1, 0, 1)
	if head != null and wide.length() > 0.05:
		wide = wide.normalized()
		head.global_basis = Basis(wide, Vector3.UP, wide.cross(Vector3.UP))


## Six strings, clone made: a ration tin for a body, the neck off something
## else. x along its neck.
static func guitar() -> Node3D:
	var n := Node3D.new()
	var tin := _mat(Color("56657a"), 0.25, 0.5)
	var dark := _mat(Color("23272d"), 0.0, 0.8)
	var wood := _mat(Color("6d4a2f"), 0.0, 0.75)
	var gold := _mat(Color("c98a2b"), 0.1, 0.6)
	for e in [[-0.1, 0.165], [0.1, 0.125]]:
		_rod(n, Vector3(e[0], 0, -0.04), Vector3(e[0], 0, 0.04), e[1], tin, -1.0, 24)
		_rod(n, Vector3(e[0], 0, 0.036), Vector3(e[0], 0, 0.043), float(e[1]) - 0.014, wood, -1.0, 24)
	_box(n, Vector3(0.2, 0.225, 0.08), Vector3(0.0, 0, 0), tin)
	_box(n, Vector3(0.19, 0.2, 0.0795), Vector3(0.0, 0, 0.003), wood)
	_rod(n, Vector3(0.03, 0, 0.04), Vector3(0.03, 0, 0.0445), 0.045, dark, -1.0, 20)
	_box(n, Vector3(0.018, 0.1, 0.012), Vector3(-0.13, 0, 0.05), dark)
	_box(n, Vector3(0.52, 0.045, 0.024), Vector3(0.45, 0, 0.034), wood)
	_box(n, Vector3(0.5, 0.043, 0.004), Vector3(0.44, 0, 0.048), dark)
	for k in 9:
		_box(n, Vector3(0.003, 0.043, 0.002), Vector3(0.66 - 0.055 * k, 0, 0.0505), _mat(Color("8d949c"), 0.4, 0.4))
	_box(n, Vector3(0.13, 0.065, 0.018), Vector3(0.755, 0, 0.026), gold)
	for k in 6:
		var up := 1.0 if k < 3 else -1.0
		_rod(n, Vector3(0.715 + 0.036 * (k % 3), up * 0.03, 0.026), Vector3(0.715 + 0.036 * (k % 3), up * 0.052, 0.026), 0.007, _mat(Color("8d949c"), 0.4, 0.4), -1.0, 6)
		var y := (k - 2.5) * 0.0068
		_box(n, Vector3(0.83, 0.0012, 0.0012), Vector3(0.285, y, 0.0545), _mat(Color("d6dbe0"), 0.4, 0.3))
	return n


## One of the cases that stand along the hangar's walls, small enough for one
## man's arms. (It was a bare box with orange bars that nobody held it by.)
static func crate() -> Node3D:
	var n := Node3D.new()
	var case := ShipKit.prop(n, "case", "Case", Vector3.ZERO, 0.0, Color(0.85, 0.92, 0.8))
	if case == null:
		_box(n, CRATE, Vector3(0, CRATE.y * 0.5, 0), _mat(Color("5b6470"), 0.3, 0.6))
	else:
		case.scale = CRATE / CASE
	return n


# ---------------------------------------------------------------- the light of it

## What flies off a torch, at the end of it: {sparks, glow, light}, off.
static func sparks(tool: Node3D, at: Vector3) -> Dictionary:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.55
	p.lifetime_randomness = 0.6
	p.randomness = 0.5
	p.local_coords = false
	p.emitting = false
	p.particle_flag_align_y = true
	p.direction = Vector3(-0.55, 1.0, 0.0)
	p.spread = 62.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.0
	p.scale_amount_curve = _burns_down()
	p.color_ramp = _cools()
	var q := BoxMesh.new()
	q.size = Vector3(0.0045, 0.055, 0.0045)
	q.material = hot()
	p.mesh = q
	p.position = at
	tool.add_child(p)
	var glow := MeshInstance3D.new()
	var g := QuadMesh.new()
	g.size = Vector2(0.3, 0.3)
	glow.mesh = g
	glow.material_override = flame()
	glow.position = at
	glow.visible = false
	tool.add_child(glow)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.85, 1.0)
	l.omni_range = 2.6
	l.light_energy = 0.0
	l.visible = false
	l.position = at + Vector3(-0.05, 0.05, 0)
	tool.add_child(l)
	return {"sparks": p, "glow": glow, "light": l}


static var _hot: StandardMaterial3D
static var _flame: ShaderMaterial
static var _cooling: Gradient
static var _burning: Curve


## A spark takes its colour from how old it is.
static func hot() -> StandardMaterial3D:
	if _hot == null:
		_hot = StandardMaterial3D.new()
		_hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hot.vertex_color_use_as_albedo = true
		_hot.vertex_color_is_srgb = true
	return _hot


## The arc at the torch's end: a flat round of light that always faces you, drawn a
## little nearer than it is, or half of it would be inside what it touches.
const FLAME_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D light : source_color, repeat_disable;
const float NEARER = 0.1;     // metres
void vertex() {
	vec3 at = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	at *= 1.0 - NEARER / max(length(at), NEARER * 2.0);
	MODELVIEW_MATRIX = mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(at, 1.0));
}
void fragment() {
	vec4 c = texture(light, UV);
	ALBEDO = c.rgb * vec3(0.52, 0.75, 1.0);
	ALPHA = c.a;
}
"


static func flame() -> ShaderMaterial:
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = Shader.new()
		_flame.shader.code = FLAME_SHADER
		_flame.set_shader_parameter("light", _flare())
	return _flame


static func _cools() -> Gradient:
	if _cooling == null:
		_cooling = Gradient.new()
		_cooling.offsets = PackedFloat32Array([0.0, 0.22, 0.6, 1.0])
		_cooling.colors = PackedColorArray([Color("fffbe6"), Color("ffc45a"), Color("f0761e"), Color("7a1f08")])
	return _cooling


static func _burns_down() -> Curve:
	if _burning == null:
		_burning = Curve.new()
		_burning.add_point(Vector2(0.0, 1.0))
		_burning.add_point(Vector2(0.5, 0.85))
		_burning.add_point(Vector2(1.0, 0.1))
	return _burning


## A torch at work with nobody holding it, drawn once while the ship gets ready, so
## that the first one doesn't stop the picture for a moment.
static func warm(parent: Node3D, at: Vector3) -> Node3D:
	var n := torch()
	parent.add_child(n)
	n.position = at
	var fire := sparks(n, Vector3(0.175, 0, 0))
	(fire.glow as Node3D).visible = true
	(fire.sparks as CPUParticles3D).preprocess = 0.3
	(fire.sparks as CPUParticles3D).emitting = true
	n.add_child(rag())
	return n


static var _flare_tex: GradientTexture2D

static func _flare() -> Texture2D:
	if _flare_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.08, 0.3, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(0.9, 0.95, 1.0, 0.9), Color(0.5, 0.7, 1.0, 0.18), Color(0.3, 0.5, 1.0, 0.0)])
		_flare_tex = GradientTexture2D.new()
		_flare_tex.gradient = g
		_flare_tex.fill = GradientTexture2D.FILL_RADIAL
		_flare_tex.fill_from = Vector2(0.5, 0.5)
		_flare_tex.fill_to = Vector2(1.0, 0.5)
		_flare_tex.width = 64
		_flare_tex.height = 64
	return _flare_tex


# ---------------------------------------------------------------- where it all lives

## A long thing from `foot` to `top`, `side` the way it's wide.
static func along(foot: Vector3, top: Vector3, side: Vector3) -> Transform3D:
	var y := foot.direction_to(top)
	var x := (side - y * side.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), foot)


## Puts it all in its rooms: {name: {node, home}}, and the crates for the
## gunship: {crates: [node], piles: [[place for each], [and by the ship]]}.
static func stock(room: Node3D) -> Dictionary:
	var out := {}
	var d: Dictionary = room._dressing
	if d.get("mess") != null:
		var foot := CrewLife.mess(-4.1, 12.74) + Vector3(0, 0.01, 0)
		var home := along(foot, CrewLife.mess(-4.42, 12.74) + Vector3(0, 1.3, 0), RoomDressing.wall_out(RoomDressing.MESS_WALL))
		out.broom = _stand(d.mess, broom(), home, RoomDressing.ANNEX_LAYER)
		flat(out.broom.node)
	if d.get("annex") != null:
		var up := CrewLife.annex(0.63, 14.2) + Vector3(0, 0.275, 0)
		var neck := up.direction_to(CrewLife.annex(0.78, 14.28) + Vector3(0, 1.0, 0))
		var front := (CrewLife.annex(-1.0, 13.2) - CrewLife.annex(0.63, 14.2)).normalized()
		front = (front - neck * front.dot(neck)).normalized()
		out.guitar = _stand(d.annex, guitar(), Transform3D(Basis(neck, front.cross(neck), front), up), RoomDressing.ANNEX_LAYER)
	var h: Dictionary = room._decks.get("hangar", {})
	if not h.is_empty():
		var y := float(h.y)
		var piles := []
		for at in [Vector3(12.42, y, 0.1), Vector3(0.72, y, -3.95)]:
			piles.append([Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.05), at + Vector3(0, 0, -0.24)), Transform3D(Basis(Vector3.UP, PI / 2.0 - 0.07), at + Vector3(0, 0, 0.24)),
				Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.12), at + Vector3(0, CRATE.y, 0.02))])
			RoomDressing._solid(h, Transform3D(Basis.IDENTITY, at - Vector3(0, y, 0)), Vector3(0.36, 0, 0.94))
		out.piles = piles
		out.crates = []
		for k in 3:
			var c: Node3D = _stand(h.root, crate(), piles[0][k], 1).node
			c.set_meta("pile", 0)
			c.set_meta("slot", k)
			var under := ShipShade.lay(h.root, ShipShade.under(Transform3D.IDENTITY, Vector2(CRATE.x, CRATE.z)))
			under.name = "CrateShade%d" % k
			c.set_meta("shade", under)
			shade(c)
			out.crates.append(c)
	return out


## The soft dark on the deck under one of the crates: there when it stands on it,
## less of it the higher it's lifted.
static func shade(crate: Node3D) -> void:
	var s: ShipShade = crate.get_meta("shade")
	var x := crate.global_transform
	s.global_transform = Transform3D(Basis(Vector3.UP, x.basis.get_euler().y), Vector3(x.origin.x, ShipDecks.HANGAR_Y, x.origin.z))
	s.fade(1.0 - smoothstep(0.0, 0.24, x.origin.y - ShipDecks.HANGAR_Y))


static func _stand(parent: Node3D, n: Node3D, home: Transform3D, layer: int) -> Dictionary:
	parent.add_child(n)
	n.global_transform = home
	RoomDressing._set_layer(n, layer)
	return {"node": n, "home": home}
