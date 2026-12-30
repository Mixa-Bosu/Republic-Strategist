class_name MessWreck
extends Node3D
## The mess hall as the Bastion's end left it, until it's repaired (Works): two
## tables thrown over and one on its knees, plates and wiring out of the ceiling,
## the shutter jammed over the galley's hatch, a burst pipe, and hardly a lamp
## left. In the mess hall's own frame (MessHall), over the same floor plan.

const LAMP_AT := Vector3(0.63, 0, 10.85)       # the one that still flickers
const WIRE := Vector3(0.55, 2.16, 14.25)       # the end of the torn cable that spits
const PIPE_AT := 12.55                         # where along the wall the pipe has burst
const HOLES := [[Vector2(-1.05, 12.95), 0.0], [Vector2(0.55, 15.0), 0.7]]     # in the ceiling: where, turned how far
const WIRE_REST := Vector2(1.6, 5.2)           # seconds from one shower to the next
const SNAPS := [[0.0, 0.09, 0.24, 0.34], [0.01, 0.09, 0.16, 0.29], [0.0, 0.07], [0.0, 0.17, 0.24, 0.36, 0.44], [0.01, 0.11, 0.3, 0.4], [0.0, 0.13, 0.25, 0.47]]     # when wire_1.wav to wire_6.wav snap

var _tube: OmniLight3D
var _pane: Array              # its glass (LampKit.own)
var _t := 0.0
var _out := 0.0                # seconds the tube stays as it is
var _on := 1.0
var _shower: Array = []
var _turn := 0
var _flash: OmniLight3D
var _next := 2.0
var _snaps: Array = []
var _hot := 0.0
var _site: Node3D              # the lamps they work by


## Wrecked or whole, whichever `info` (RoomDressing.build) has it. Made the first
## time it's wanted.
static func fit(info: Dictionary, wrecked: bool) -> void:
	if not info.has("mess_whole"):
		return
	var it: MessWreck = info.get("mess_wreck")
	if wrecked and it == null:
		it = MessWreck.new()
		it.name = "Wreck"
		(info.mess as Node3D).add_child(it)
		it._build()
		info.mess_wreck = it
		# (whatever is lit or written behind the hatch and over it)
		info.mess_lit = (info.mess as Node3D).find_children("*", "Node3D", true, false).filter(func(n: Node3D) -> bool:
			var menu := n.get_parent().name == "Menu"
			return (n is Light3D and (menu or n.position.x > 3.2) or menu and n.name == "Lamp") and not it.is_ancestor_of(n) and not (info.mess_whole as Node3D).is_ancestor_of(n))
	if it == null:
		return
	it.visible = wrecked
	(info.mess_whole as Node3D).visible = not wrecked
	for n: Node3D in info.mess_lit:
		n.visible = not wrecked
	it.set_process(wrecked)


## They're at it: two work lamps on their stands.
func lamps(info: Dictionary, on: bool) -> void:
	if on and _site == null:
		_site = Node3D.new()
		add_child(_site)
		for e in [[Vector3(-4.05, 0, 9.35), Vector3(-1.5, 0.9, 12.6)], [Vector3(2.55, 0, 16.95), Vector3(1.6, 0.9, 13.4)]]:
			WorksSite.work_lamp(_site, e[0], e[1], 1 << (RoomDressing.ANNEX_LAYER - 1), 2.6)
		RoomDressing._set_layer(_site, RoomDressing.ANNEX_LAYER)
	if _site != null:
		_site.visible = on
		var room := info.mess as Node3D
		WorksSite.stands(info, _site, (room.get_parent() as Node3D).transform * room.transform, on)


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var h := RangeKit.Heap.new([])
	_tables(h)
	_shutter()
	_ceiling(h, rng)
	_pipe(h)
	_litter(h, rng)
	h.done(self)
	_light()
	RoomDressing._set_layer(self, RoomDressing.ANNEX_LAYER)
	for l: Light3D in find_children("*", "Light3D", true, false):
		l.light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)


# ================================================================ what lies about

func _table(at: Vector3, turn: Basis) -> void:
	var t := ShipKit.prop(self, "mess_table", "Table", Vector3.ZERO, 0.0, Color(1.05, 1.02, 0.98))
	MessHall._with_room(t)
	if t != null:
		t.transform = Transform3D(turn * Basis(Vector3.UP, PI / 2.0), at)


func _tables(h: RangeKit.Heap) -> void:
	var a: Vector3 = MessHall.TABLES[0]
	var b: Vector3 = MessHall.TABLES[1]
	var c: Vector3 = MessHall.TABLES[2]
	var d: Vector3 = MessHall.TABLES[3]
	# Over on its side, on the rims of its top and one bench.
	_table(a + Vector3(0.24, 0.925, 0.05), Basis(Vector3.UP, 0.07) * Basis(Vector3.BACK, deg_to_rad(145.0)))
	# Two of its legs have gone.
	_table(b + Vector3(0.05, -0.155, 0.0), Basis(Vector3.UP, -0.08) * Basis(Vector3.RIGHT, deg_to_rad(7.4)))
	# Still stands, shoved round.
	_table(c + Vector3(0.0, 0.0, 0.02), Basis(Vector3.UP, 0.10))
	_table(d + Vector3(-0.22, 0.925, -0.02), Basis(Vector3.UP, 0.06) * Basis(Vector3.BACK, deg_to_rad(-145.0)))
	var spots: Array = []
	for e in [[a, 0.6], [b, 0.95], [c, 0.8], [d, 0.6]]:
		spots.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, e[0]), Vector2(1.7, 2.8), float(e[1])))
	spots.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, Vector3(3.62, 0, 16.5)), Vector2(1.2, 1.1), 0.85))
	spots.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, Vector3(MessHall.X.x + 0.75, 0, MessHall.Z.y - 0.95)), Vector2(1.05, 1.05), 0.85))
	ShipShade.lay(self, spots)
	# The drinks machine has come off its feet and leans on the sill, dead.
	var vend := ShipKit.prop(self, "vending", "Vending", Vector3.ZERO, 0.0, Color(0.95, 0.97, 1.02))
	if vend != null:
		vend.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(10.5)) * Basis(Vector3.UP, -PI / 2.0), Vector3(3.65, 0.10, 16.28))
		for mi: MeshInstance3D in vend.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s) as BaseMaterial3D
				if m != null and m.emission_enabled:
					m = m.duplicate()
					m.emission_enabled = false
					mi.set_surface_override_material(s, m)
	# What was on it, down its front.
	for e in [[Vector3(2.62, 0.034, 16.62), 0.4], [Vector3(2.45, 0.034, 16.30), 1.9], [Vector3(2.75, 0.034, 15.92), 2.6]]:
		var can := RangeKit.round_bar(0.033, 0.115, 16)
		h.add(can, Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, PI / 2.0), e[0]), ShipKit.metal(Color("4d7f9c"), 0.4, 0.4, "satin"))


## The shutter came down when the power went and stuck there: slats with a dent
## in them, off its rail at one end.
func _shutter() -> void:
	var z0 := MessHall.HATCH.x - 0.12
	var z1 := MessHall.HATCH.y + 0.12
	var x := MessHall.X.y - 0.41
	var top := 2.44
	const N := 64
	const SLAT := 0.075
	var foot := func(z: float) -> float:
		var k := (z - z0) / (z1 - z0)
		return lerpf(0.965, 1.42, k * k * k)
	var out := func(z: float, y: float) -> float:
		return 0.15 * exp(-(pow((z - 11.9) / 0.42, 2.0) + pow((y - 1.55) / 0.30, 2.0))) + 0.09 * exp(-(pow((z - 13.5) / 0.7, 2.0) + pow((y - 1.35) / 0.25, 2.0))) - 0.02 * sin(z * 3.1) * smoothstep(2.4, 1.2, y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := ceili((top - 0.95) / SLAT)
	# (a slat: its face, and the groove under it)
	var prof := [[0.0, 0.0], [0.010, -0.010], [0.010, -0.058], [0.0, -0.068], [-0.004, -0.075]]
	var n := 0
	for r in rows:
		for p in prof.size():
			for i in N + 1:
				var z := lerpf(z0, z1, float(i) / N)
				# (where it hangs crooked the slats have slid into each other)
				var far: float = top - (top - float(foot.call(z))) / (rows * SLAT) * (r * SLAT - float(prof[p][1]))
				st.set_uv(Vector2(z, far) * 0.8)
				st.set_color(Color(0.95, 0.95, 0.95) if p in [1, 2] else Color(0.45, 0.45, 0.45))
				st.add_vertex(Vector3(x - float(prof[p][0]) - float(out.call(z, far)), far, z))
	for r in rows * prof.size() - 1:
		for i in N:
			var a := r * (N + 1) + i
			for v in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]:
				st.add_index(v)
			n += 1
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var steel := ShipKit.metal(Color("8a9099"), 0.45, 0.5, "steel").duplicate() as StandardMaterial3D
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	steel.vertex_color_use_as_albedo = true
	mi.material_override = steel
	add_child(mi)
	# Its housing, its bottom rail and the guide it has left.
	var h := RangeKit.Heap.new([])
	RangeRoom.box(h, Vector3(0.30, 0.26, z1 - z0 + 0.10), Vector3(x + 0.06, 2.50, (z0 + z1) / 2.0), Color("3c424a"))
	RangeRoom.box(h, Vector3(0.09, 1.52, 0.07), Vector3(x + 0.03, 1.66, z0 - 0.02), Color("3c424a"))
	RangeRoom.box(h, Vector3(0.09, 1.52, 0.07), Vector3(x + 0.03, 1.66, z1 + 0.02), Color("3c424a"))
	var pts := []
	for i in 17:
		var z := lerpf(z0, z1, i / 16.0)
		var y := float(foot.call(z))
		pts.append(Vector3(x - float(out.call(z, y)) - 0.004, y - 0.012, z))
	for i in 16:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		h.add(ShipKit.box(Vector3(0.045, 0.05, a.distance_to(b) + 0.006)), Transform3D(Basis(d.cross(Vector3.UP).normalized() * -1.0, d.cross(d.cross(Vector3.UP)).normalized() * -1.0, d), (a + b) / 2.0), RangeRoom.m(Color("5a4a22")))
	h.done(self)


## The holes in the ceiling, what hangs out of them and what fell from them.
func _ceiling(h: RangeKit.Heap, rng: RandomNumberGenerator) -> void:
	var y := MessHall.H - 0.03
	var plate := Color("3a3e44")
	var black := RoomDressing._emit(Color("040506"), 1.0)
	for e in HOLES:
		var mid: Vector2 = e[0]
		var ps := PackedVector2Array()
		for k in 11:
			var a := TAU * k / 11.0
			var r := rng.randf_range(0.42, 0.78)
			ps.append(Vector2(cos(a) * r * 1.15, sin(a) * r * 0.85))
		var at := Transform3D(Basis(Vector3.UP, float(e[1])), Vector3(mid.x, y, mid.y))
		h.add(RangeKit.cut(ps, 0.004), at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), black, false)
		# its torn rim, bent down
		for k in ps.size():
			var a := ps[k]
			var b := ps[(k + 1) % ps.size()]
			var d := (b - a)
			var tooth := PackedVector2Array([Vector2(0, 0), Vector2(d.length(), 0), Vector2(d.length() * rng.randf_range(0.55, 0.9), rng.randf_range(0.10, 0.24)), Vector2(d.length() * rng.randf_range(0.15, 0.4), rng.randf_range(0.05, 0.14))])
			var ax := Vector3(d.x, 0, d.y).normalized()
			var way := -Vector3((a + b).x, 0, (a + b).y).normalized()
			var down := (way * rng.randf_range(0.2, 0.9) + Vector3.DOWN).normalized()
			h.add(RangeKit.cut(tooth, 0.006), at * Transform3D(Basis(ax, down, ax.cross(down)).orthonormalized(), Vector3(a.x, 0.0, a.y)), RangeRoom.m(plate.lightened(0.12)))
		# pipes and trays up in there
		for k in 3:
			var x := -0.35 + 0.33 * k
			RangeRoom.rod(h, at * Vector3(x, 0.012, -0.7), at * Vector3(x + 0.05, 0.012, 0.7), 0.024, RangeRoom.m([Color("6b4632"), Color("565b61"), Color("2f3439")][k]))
	# The plate that still hangs by one edge.
	var hang := Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, deg_to_rad(-62.0)), Vector3(-1.72, y - 0.01, 12.95))
	h.add(ShipKit.box(Vector3(1.02, 0.022, 1.05)), hang * Transform3D(Basis.IDENTITY, Vector3(0.51, -0.011, 0)), RangeRoom.m(plate.lightened(0.18)))
	for z in [-0.49, 0.49]:
		h.add(ShipKit.box(Vector3(1.02, 0.05, 0.03)), hang * Transform3D(Basis.IDENTITY, Vector3(0.51, 0.02, z)), RangeRoom.m(plate))
	# One that fell on the table under it.
	h.add(ShipKit.box(Vector3(1.05, 0.022, 0.95)), Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.17), Vector3(-2.05, 0.86, 15.3)), RangeRoom.m(plate.lightened(0.18)))
	# Cables, each out of a hole to where it ends.
	var skins := [Color("15171a"), Color("5a2a1c"), Color("22262b"), Color("6a5524")]
	for e in [[Vector3(-1.2, y, 12.8), Vector3(-1.0, 2.2, 12.72), 0.013, 0], [Vector3(-0.85, y, 13.1), Vector3(-0.62, 2.35, 13.2), 0.010, 3], [Vector3(-1.0, y, 13.3), Vector3(-1.12, 2.55, 13.45), 0.010, 1],
			[Vector3(0.45, y, 14.75), WIRE, 0.015, 0], [Vector3(0.7, y, 15.2), Vector3(0.92, 2.25, 15.5), 0.011, 2], [Vector3(0.3, y, 15.1), Vector3(0.12, 2.5, 15.28), 0.010, 3]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var pts := PackedVector3Array()
		for k in 13:
			var t := k / 12.0
			var p := a.lerp(b, t)
			p.x += 0.05 * sin(t * 5.0 + a.z)
			p.z += 0.04 * sin(t * 4.0 + a.x * 3.0)
			pts.append(p)
		h.add(RangeKit.cable(pts, e[2]), Transform3D.IDENTITY, RangeRoom.m(skins[e[3]]))
		# (bare copper at the end)
		var d := (pts[12] - pts[11]).normalized()
		for k in 4:
			var o := Vector3(0.012, 0, 0).rotated(Vector3.UP, TAU * k / 4.0)
			RangeRoom.rod(h, b + o * 0.3, b + d * 0.05 + o * 1.4, 0.0022, RangeRoom.m(Color("b06a3a")), 5)
	# A loop of them from one hole to the other.
	for k in 2:
		var pts := PackedVector3Array()
		for i in 17:
			var t := i / 16.0
			pts.append(Vector3(lerpf(-0.75, 0.25, t) + 0.05 * k, y - sin(t * PI) * (0.42 + 0.13 * k), lerpf(13.3, 14.7, t)))
		h.add(RangeKit.cable(pts, 0.012), Transform3D.IDENTITY, RangeRoom.m(skins[k * 2]))
	# The light panels: dark, one off at a corner.
	for e in [[0, 0.0, 0.0], [1, 0.0, 0.0], [2, 0.16, 0.05]]:
		var t: Vector3 = MessHall.TABLES[e[0]]
		var x := Transform3D(Basis(Vector3.RIGHT, e[1]) * Basis(Vector3.BACK, e[2]), Vector3(t.x, y - 0.03 - 0.14 * signf(e[1]), t.z))
		x *= Transform3D(BrigKit.LYING * Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.03, 0))
		if e[0] != 1:
			h.add(LampKit.pane(Vector2(1.7, 0.5), Color("aab4c4"), 0.10, {"high": 0.055, "throw": 0.0}), x, null, false)
			continue
		_pane = LampKit.own(Color("dfeaff"), 1.0, true)
		for s in [-1.0, 1.0]:
			var half := x.translated_local(Vector3(s * 0.465, 0, 0))
			if s < 0.0:
				h.add(LampKit.pane(Vector2(0.77, 0.5), Color("aab4c4"), 0.10, {"high": 0.055, "throw": 0.0}), half, null, false)
			else:
				LampKit.add_own(h, half, LampKit.pane(Vector2(0.77, 0.5), Color.WHITE, 1.3, {"high": 0.055, "throw": 0.0}), _pane)


## The thicker of the two pipes along the left wall has come apart: its ends, and
## what comes out of it.
func _pipe(h: RangeKit.Heap) -> void:
	var x := MessHall.X.x + 0.34
	var y := MessHall.H - 0.3
	var red := ShipKit.metal(Color("8a5a3c"), 0.5, 0.45, "satin")
	# (a sleeve over the sound pipe, torn open on its underside)
	RangeRoom.rod(h, Vector3(x, y, PIPE_AT - 0.42), Vector3(x, y, PIPE_AT - 0.20), 0.076, red, 20)
	RangeRoom.rod(h, Vector3(x, y, PIPE_AT + 0.20), Vector3(x, y, PIPE_AT + 0.42), 0.076, red, 20)
	for k in 7:
		var a := deg_to_rad(-120.0 + k * 40.0)
		var way := Vector3(sin(a), -cos(a), 0)
		var tooth := PackedVector2Array([Vector2(-0.030, 0), Vector2(0.030, 0), Vector2(0.012, 0.13 + 0.05 * (k % 3)), Vector2(-0.010, 0.10)])
		var up := (Vector3(0, 0, 1.0 if k % 2 == 0 else -1.0) + way * 0.75).normalized()
		var side := way.cross(up).normalized()
		h.add(RangeKit.cut(tooth, 0.006), Transform3D(Basis(side, up, side.cross(up)), Vector3(x, y, PIPE_AT + (-0.2 if k % 2 == 0 else 0.2)) + way * 0.068), red)
	h.add(RangeKit.round_bar(0.064, 0.36, 20), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y, PIPE_AT)), RangeRoom.m(Color("0c0d0f")))
	# The bracket it took with it, on the deck.
	h.add(ShipKit.box(Vector3(0.05, 0.02, 0.34)), Transform3D(Basis(Vector3.UP, 0.9), Vector3(-3.95, 0.012, 13.25)), RangeRoom.m(Color("3c424a")))
	VetPortDress.steam(self, Vector3(x + 0.02, y - 0.10, PIPE_AT), 0.75)
	var p := get_child(-1) as GPUParticles3D
	var m := (p.process_material as ParticleProcessMaterial)
	m.direction = Vector3(0.55, -1.0, 0.0)
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.2
	m.gravity = Vector3(0.05, 0.45, 0.0)
	m.emission_box_extents = Vector3(0.03, 0.01, 0.10)
	p.lifetime = 2.6
	p.amount = 14


## Trays, mugs and bits of the ceiling. Clear of the lane down the middle where
## somebody sweeps.
func _litter(h: RangeKit.Heap, rng: RandomNumberGenerator) -> void:
	for e in [[Vector3(-0.95, 0.016, 9.75), 0.7], [Vector3(-3.95, 0.016, 11.9), 2.2], [Vector3(2.35, 0.016, 14.35), -0.5], [Vector3(-0.98, 0.016, 15.9), 1.2]]:
		var t := MessHall.tray()
		add_child(t)
		t.transform = Transform3D(Basis(Vector3.UP, e[1]), e[0])
	for e in [[Vector3(-0.75, 0.0, 10.05), 0.3], [Vector3(2.2, 0.0, 13.95), 1.4], [Vector3(-0.72, 0.0, 16.25), 2.0], [Vector3(-3.9, 0.0, 14.2), 0.2]]:
		var m := MessHall.mug()
		m.get_child(1).visible = false
		add_child(m)
		m.transform = Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, PI / 2.0 - 0.03), (e[0] as Vector3) + Vector3(0.045, 0.054, 0))
	for e in [[Vector3(-1.15, 0.062, 9.95), 0.6], [Vector3(2.55, 0.062, 14.05), 2.1]]:
		var b := MessHall.bowl()
		b.get_node("Stew").visible = false
		b.get_node("Spoon").visible = false
		add_child(b)
		b.transform = Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.RIGHT, PI), e[0])
	# Bits of plate, most of them under the holes.
	var plate := [Color("33373d"), Color("454a50"), Color("6d6a62")]
	for k in 58:
		var at := Vector2(rng.randf_range(-4.3, 3.0), rng.randf_range(9.2, 17.2))
		if k < 36:
			var hole: Vector2 = HOLES[k % 2][0]
			at = hole + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.15, 1.35)
		var r := rng.randf_range(0.03, 0.11) if k % 7 != 0 else rng.randf_range(0.13, 0.22)
		var ps := PackedVector2Array()
		var many := rng.randi_range(4, 6)
		for i in many:
			ps.append(Vector2.from_angle(TAU * i / many + rng.randf_range(-0.3, 0.3)) * r * rng.randf_range(0.6, 1.0))
		var tilt := rng.randf_range(0.0, 0.10)
		h.add(RangeKit.cut(ps, 0.006), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0 + tilt), Vector3(at.x, 0.016 + r * tilt, at.y)), RangeRoom.m(plate[k % 3]), r > 0.1)
	# Burnt deck under the wire, a burnt wall behind the pipe, and the ceiling round both.
	for e in [["scorch_a", Vector3(0.75, 0.0135, 14.05), Vector3.UP, 1.9, 0.4, 0.85], ["scorch_b", Vector3(-1.1, 0.0140, 13.0), Vector3.UP, 1.5, 2.0, 0.6], ["scorch_c", Vector3(0.5, MessHall.H - 0.045, 15.0), Vector3.DOWN, 2.6, 1.0, 0.9],
			["scorch_a", Vector3(-1.05, MessHall.H - 0.045, 12.95), Vector3.DOWN, 2.3, 2.6, 0.8]]:
		var q := MeshInstance3D.new()
		q.mesh = RangeKit.quad(Vector2.ONE * float(e[3]), Rect2(0, 0, 1, 1))
		var m := StandardMaterial3D.new()
		m.albedo_texture = BattleFx.tex(e[0])
		m.albedo_color = Color(0.01, 0.01, 0.012, e[5])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.95
		m.metallic_specular = 0.1
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		var f: Vector3 = e[2]
		q.transform = Transform3D(Basis(f, float(e[4])) * RangeKit.lying(f, Vector3.BACK), e[1])


# ================================================================ light

func _light() -> void:
	_tube = ShipKit.lamp(self, Vector3(LAMP_AT.x, MessHall.H - 0.5, LAMP_AT.z + 0.4), Color("cfe0ff"), 1.0, 5.6, true)
	_flash = ShipKit.lamp(self, WIRE + Vector3(0, -0.05, 0), Color("bcd8ff"), 0.0, 4.2, false)
	_flash.visible = false
	for i in 3:              # (one that starts again takes what is in the air away: they take turns)
		_shower.append(_sparks())
	# Two emergency lamps, in short bars (over the door, and by the window).
	for e in [[Vector3(MessHall.X.x + 0.10, 2.42, 15.3), Vector3.RIGHT], [Vector3(-0.6, 2.62, MessHall.Z.x + 0.16), Vector3.BACK]]:
		var h := RangeKit.Heap.new([])
		var f: Vector3 = e[1]
		var x := Transform3D(RangeKit.lying(f), e[0])
		h.add(WorksSite.row(5, Vector2(0.046, 0.10), 0.078, Color("ff9a3c"), 1.6, {"paint": Color("2b2f35"), "high": 0.05, "throw": 0.5}), x, null, false)
		h.done(self)
		ShipKit.lamp(self, (e[0] as Vector3) + f * 0.4, Color("ff9a4a"), 1.15, 4.8, false)
	var mid := Vector3((MessHall.X.x + MessHall.X.y) / 2.0, MessHall.H / 2.0, (MessHall.Z.x + MessHall.Z.y) / 2.0)
	ShipKit.probe(self, mid, Vector3(MessHall.X.y - MessHall.X.x + 0.2, MessHall.H + 0.2, MessHall.Z.y - MessHall.Z.x + 0.2), Color("5a6880"), 0.34)


func _sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.010, 0.085)
	p.mesh = mesh
	var mat := BattleFx.paint("dot", Color(1.0, 0.86, 0.6), true, false)
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.particle_flag_align_y = true
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.85
	p.amount = 17
	p.lifetime = 0.9
	p.lifetime_randomness = 0.5
	p.direction = Vector3(0.2, -0.6, 0.1)
	p.spread = 48.0
	p.gravity = Vector3(0, -7.5, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.8
	var fade := Gradient.new()
	fade.set_color(0, Color(1.6, 1.4, 1.1))
	fade.set_color(1, Color(1, 0.35, 0.1, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = WIRE + Vector3(0, -0.06, 0)
	add_child(p)
	return p


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	# The tube: mostly on, a stutter now and then.
	_out -= delta
	if _out <= 0.0:
		_on = 1.0 if _on < 0.5 else (0.12 if randf() < 0.8 else 0.35)
		_out = (randf_range(0.7, 4.5) if randf() < 0.35 else randf_range(0.04, 0.16)) if _on > 0.5 else randf_range(0.03, 0.11)
	_tube.light_energy = 1.15 * _on * (0.96 + 0.04 * sin(_t * 47.0))
	for m: ShaderMaterial in _pane:
		m.set_shader_parameter("power", 0.08 + 0.95 * _on)
	# The wire.
	_next -= delta
	if _next <= 0.0:
		var k := randi() % SNAPS.size()
		_snaps = (SNAPS[k] as Array).duplicate()
		_next = randf_range(WIRE_REST.x, WIRE_REST.y) + float(_snaps[-1])
		_t = 0.0
		Sfx.play_near("wire_%d" % (k + 1), _flash, -9.0, 1.5, 11.0)
	while not _snaps.is_empty() and _t >= float(_snaps[0]):
		_snaps.pop_front()
		_turn = (_turn + 1) % _shower.size()
		(_shower[_turn] as CPUParticles3D).restart()
		_hot = 1.0
	_hot = move_toward(_hot, 0.0, delta * 9.0)
	_flash.visible = _hot > 0.0
	_flash.light_energy = 2.6 * _hot
