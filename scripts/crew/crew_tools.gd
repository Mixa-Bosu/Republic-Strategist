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
const CRATE := Vector3(0.44, 0.27, 0.32)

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


static func hammer() -> Node3D:
	var n := Node3D.new()
	_rod(n, Vector3(-0.07, 0, 0), Vector3(0.06, 0, 0), 0.016, _mat(Color("23272d"), 0.0, 0.85))
	_rod(n, Vector3(0.06, 0, 0), Vector3(0.21, 0, 0), 0.011, _mat(Color("8d949c"), 0.4, 0.4))
	_box(n, Vector3(0.042, 0.042, 0.12), Vector3(0.21, 0, 0.005), _mat(Color("5d646d"), 0.4, 0.45))
	_box(n, Vector3(0.048, 0.048, 0.02), Vector3(0.21, 0, 0.062), _mat(Color("8d949c"), 0.4, 0.35))
	return n


## A cloth under his palm.
static func rag() -> Node3D:
	var n := Node3D.new()
	var a := _box(n, Vector3(0.17, 0.01, 0.2), Vector3(0, 0.004, 0.02), _mat(Color("6f8fae"), 0.0, 0.95))
	a.rotation.y = 0.2
	var b := _box(n, Vector3(0.15, 0.016, 0.1), Vector3(0.01, 0.01, 0.06), _mat(Color("7f9fbd"), 0.0, 0.95))
	b.rotation.y = -0.3
	return n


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


static func crate() -> Node3D:
	var n := Node3D.new()
	var s := CRATE
	_box(n, s - Vector3(0.02, 0.02, 0.02), Vector3(0, s.y * 0.5, 0), _mat(Color("7d858f"), 0.2, 0.6))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box(n, Vector3(0.05, s.y, 0.05), Vector3(x * (s.x - 0.05) * 0.5, s.y * 0.5, z * (s.z - 0.05) * 0.5), _mat(Color("3a414a"), 0.3, 0.55))
		_box(n, Vector3(0.012, 0.035, 0.14), Vector3(x * s.x * 0.5, s.y * 0.62, 0), _mat(Color("23272d"), 0.0, 0.8))
	for y in [0.02, s.y - 0.02]:
		_box(n, Vector3(s.x, 0.04, s.z), Vector3(0, y, 0), _mat(Color("4a525c"), 0.3, 0.55))
	_box(n, Vector3(s.x * 0.5, 0.05, s.z + 0.002), Vector3(0, s.y * 0.5, 0), _mat(Color("c98a2b"), 0.1, 0.6))
	return n


# ---------------------------------------------------------------- the light of it

## What flies off a torch, at the end of it: {sparks, glow, light}, off.
static func sparks(tool: Node3D, at: Vector3) -> Dictionary:
	var p := CPUParticles3D.new()
	p.amount = 44
	p.lifetime = 0.6
	p.randomness = 0.6
	p.local_coords = false
	p.emitting = false
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 75.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 2.9
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := BoxMesh.new()
	q.size = Vector3(0.011, 0.011, 0.011)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.86, 0.5)
	q.material = hot
	p.mesh = q
	p.position = at
	tool.add_child(p)
	var glow := MeshInstance3D.new()
	var g := QuadMesh.new()
	g.size = Vector2(0.42, 0.42)
	glow.mesh = g
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_texture = _flare()
	gm.albedo_color = Color(0.75, 0.88, 1.0)
	glow.material_override = gm
	glow.position = at
	glow.visible = false
	tool.add_child(glow)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.85, 1.0)
	l.omni_range = 2.4
	l.light_energy = 0.0
	l.visible = false
	l.position = at + Vector3(0.03, 0.03, 0)
	tool.add_child(l)
	return {"sparks": p, "glow": glow, "light": l}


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
			out.crates.append(c)
	return out


static func _stand(parent: Node3D, n: Node3D, home: Transform3D, layer: int) -> Dictionary:
	parent.add_child(n)
	n.global_transform = home
	RoomDressing._set_layer(n, layer)
	return {"node": n, "home": home}
