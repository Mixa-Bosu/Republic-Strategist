class_name MessWreck
extends Node3D
## The mess hall as the Bastion's end left it, until it's repaired (Works): two
## tables thrown over and one on its knees, plates and wiring out of the ceiling,
## the shutter jammed over the galley's hatch, a burst pipe, and hardly a lamp
## left. In the mess hall's own frame (MessHall), over the same floor plan.

const LAMP_AT := Vector3(0.63, 0, 10.85)       # the one that still flickers
const WIRE := Vector3(0.74, 2.16, 14.22)       # the end of the torn cable that spits
const PIPE_AT := 12.55                         # where along the wall the pipe has burst
const GAP := 0.17                              # and how far its ends are from there
# The holes in the ceiling (x and z), and what was in them: the flap that still
# hangs from one edge (its first corner and its last lie on it), what fell out.
const HOLES := [[Vector2(-2.15, 11.55), Vector2(-1.95, 11.22), Vector2(-1.45, 11.18), Vector2(-1.12, 11.30), Vector2(-0.72, 11.20), Vector2(-0.42, 11.42), Vector2(-0.42, 12.40), Vector2(-0.86, 12.55), Vector2(-1.20, 12.72), Vector2(-1.66, 12.62), Vector2(-2.02, 12.38), Vector2(-2.20, 12.0)],
	[Vector2(0.22, 13.62), Vector2(0.60, 13.36), Vector2(1.10, 13.46), Vector2(1.62, 13.36), Vector2(1.84, 13.80), Vector2(1.72, 14.28), Vector2(1.84, 14.75), Vector2(1.55, 15.15), Vector2(0.55, 15.15), Vector2(0.20, 14.95), Vector2(0.34, 14.40), Vector2(0.12, 14.0)]]
const FLAPS := [[Vector2(-0.42, 11.45), Vector2(-0.72, 11.25), Vector2(-1.08, 11.36), Vector2(-1.22, 11.75), Vector2(-1.12, 12.15), Vector2(-1.18, 12.60), Vector2(-0.86, 12.50), Vector2(-0.42, 12.37)],
	[Vector2(1.52, 15.15), Vector2(1.62, 14.76), Vector2(1.30, 14.54), Vector2(1.02, 14.66), Vector2(0.72, 14.50), Vector2(0.47, 14.74), Vector2(0.58, 15.15)]]
const FALLEN := {"plate_a": [0, Vector2(-1.718, 11.892), [Vector2(-2.11, 11.57), Vector2(-1.93, 11.27), Vector2(-1.49, 11.23), Vector2(-1.33, 11.60), Vector2(-1.45, 12.08), Vector2(-1.30, 12.62), Vector2(-1.64, 12.57), Vector2(-1.98, 12.35), Vector2(-2.15, 12.0)], [[-1.85, 11.55, 12.25], [-1.52, 11.50, 12.40]]],
	"plate_b": [1, Vector2(1.356, 13.936), [Vector2(1.10, 13.51), Vector2(1.60, 13.41), Vector2(1.79, 13.81), Vector2(1.66, 14.26), Vector2(1.40, 14.40), Vector2(1.04, 14.48), Vector2(0.96, 13.95)], [[1.22, 13.70, 14.30], [1.55, 13.65, 14.10]]]}
const SHEET := 0.012                           # how thick those plates are
# Where everything came to rest: piece (MessHall.pieces), place, turn. Worked
# out by dropping them as solid bodies, so nothing stands in anything else.
const REST := [
	# On its side.
	["table", Vector3(-3.0038, 0.3788, 10.8408), Quaternion(0.46288, 0.52553, -0.42310, 0.57494)], ["bench", Vector3(-1.7027, -0.6928, 11.0271), Quaternion(-0.51687, 0.48223, 0.47841, 0.52099)],
	["bench2", Vector3(-3.5540, -0.6896, 10.7536), Quaternion(0.51587, 0.48408, -0.49474, 0.50475)], ["plate_a", Vector3(-2.3155, 0.7562, 11.7815), Quaternion(0.29531, 0.41982, -0.42830, 0.74371)],
	["tray", Vector3(-2.2276, 0.2508, 11.3179), Quaternion(-0.16172, 0.18216, -0.76450, -0.59683)], ["mug", Vector3(-1.9337, 0.0120, 10.0306), Quaternion(0.0, 0.59589, 0.0, 0.80306)],
	# The legs at one end gone.
	["table3", Vector3(0.6648, -0.2732, 10.9292), Quaternion(-0.09424, -0.71636, 0.09017, 0.68543)], ["frame", Vector3(0.1754, 1.6377, 10.1030), Quaternion(-0.32261, -0.31893, 0.62668, 0.63362)],
	["bench", Vector3(1.5631, 0.9046, 10.7167), Quaternion(-0.77146, 0.09133, 0.62163, -0.10044)], ["bench2", Vector3(-0.3161, -0.6896, 10.7731), Quaternion(0.50115, 0.49866, -0.50965, 0.49035)],
	["tray", Vector3(0.4937, 0.5092, 10.9391), Quaternion(-0.02048, 0.96872, -0.13413, 0.20779)], ["mug", Vector3(0.3618, 0.5956, 11.1224), Quaternion(0.47626, 0.47365, -0.62503, -0.39771)],
	# Still standing, shoved round.
	["table", Vector3(-2.5527, 0.0120, 15.1700), Quaternion(0.0, 0.73411, 0.0, 0.67903)], ["bench", Vector3(-1.9936, 1.0910, 15.2332), Quaternion(0.52112, 0.47866, -0.48921, 0.50989)],
	["bench2", Vector3(-3.7475, -0.5250, 15.1280), Quaternion(0.58359, 0.40548, -0.56574, 0.41827)], ["tray", Vector3(-2.5314, 0.7620, 14.6154), Quaternion(0.0, 0.49127, 0.0, -0.87101)],
	["mug", Vector3(-2.1724, 0.7976, 15.0037), Quaternion(-0.69726, 0.64107, 0.04705, -0.31725)], ["bowl", Vector3(-2.3588, 0.7620, 14.9891), Quaternion(0.0, -0.55974, 0.0, 0.82867)],
	# On its back, with the light from over it.
	["table", Vector3(0.6249, 0.7620, 15.0980), Quaternion(-0.72585, 0.0, 0.68785, 0.0)], ["bench", Vector3(1.7911, 0.8458, 15.1681), Quaternion(-0.78276, 0.11673, 0.60594, -0.08056)],
	["bench2", Vector3(0.5684, 0.0057, 15.2681), Quaternion(0.0, 0.70063, 0.0, 0.71353)], ["pane", Vector3(0.2154, 0.4675, 15.2318), Quaternion(0.43450, 0.36949, -0.49686, 0.65408)],
	["plate_b", Vector3(1.3300, 0.2610, 14.5204), Quaternion(-0.06898, -0.03378, -0.27931, 0.95713)],
]
const DECK := 0.012
const MACHINE := Vector3(3.65, DECK + 0.605, 15.34)     # the drinks machine's foot, now that it lies along the wall
const TRESTLES := Vector3(3.72, 0, 10.05)
const WIRE_REST := Vector2(1.6, 5.2)           # seconds from one shower to the next
const SNAPS := [[0.0, 0.09, 0.24, 0.34], [0.01, 0.09, 0.16, 0.29], [0.0, 0.07], [0.0, 0.17, 0.24, 0.36, 0.44], [0.01, 0.11, 0.3, 0.4], [0.0, 0.13, 0.25, 0.47]]     # when wire_1.wav to wire_6.wav snap

var _tube: OmniLight3D
var _pane: Array              # its glass (LampKit.own)
var _t := 0.0
var _out := 0.0                # seconds the tube stays as it is
var _on := 1.0
var _faces: Array = []         # the drinks machine's front: [material, how bright]
var _glow: OmniLight3D
var _shower: Array = []
var _turn := 0
var _flash: OmniLight3D
var _next := 2.0
var _snaps: Array = []
var _hot := 0.0
var _parts: Viewport           # whose shadow map is shared out for the tube just now
var _were := 0                 # and how it was before
var _site: Node3D              # the lamps and trestles they work by
var _lying: Array = []         # what the deck is covered by: [Transform2D, half]
var _boxes: Array = []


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
		it._build(info)
		info.mess_wreck = it
		# (whatever is lit or written behind the hatch and over it, the burst pipe, the torn plates)
		info.mess_gone = (info.mess as Node3D).find_children("*", "Node3D", true, false).filter(func(n: Node3D) -> bool:
			var menu := n.get_parent().name == "Menu"
			return (n is Light3D and (menu or n.position.x > 3.2) or menu and n.name.begins_with("Lamp")) and not it.is_ancestor_of(n) and not (info.mess_whole as Node3D).is_ancestor_of(n))
		info.mess_gone.append(info.mess_pipe)
		info.mess_gone.append_array(it._torn_plates)
		var x := ((info.mess as Node3D).get_parent() as Node3D).transform * (info.mess as Node3D).transform
		WorksSite._block(it._boxes, x * Vector3(MACHINE.x, 0, MACHINE.z + 0.975), Vector3(1.22, 0, 1.97), x.basis.get_euler().y)
	if it == null:
		return
	it.visible = wrecked
	(info.mess_whole as Node3D).visible = not wrecked
	for n: Node3D in info.mess_gone:
		n.visible = not wrecked
	for b: Array in it._boxes:
		WorksSite._drop(info.boxes, b)
		if wrecked:
			info.boxes.append(b)
	it.set_process(wrecked)


## They're at it: two work lamps on their stands, and a pair of trestles.
func lamps(info: Dictionary, on: bool) -> void:
	if on and _site == null:
		_site = Node3D.new()
		add_child(_site)
		for e in [[Vector3(-4.08, 0, 9.22), Vector3(-1.5, 0.9, 12.6)], [Vector3(2.55, 0, 16.95), Vector3(1.6, 0.9, 13.4)]]:
			WorksSite.work_lamp(_site, e[0], e[1], 1 << (RoomDressing.ANNEX_LAYER - 1), 2.6)
		var h := RangeKit.Heap.new([])
		WorksSite.trestles(h, Transform3D(Basis.IDENTITY, TRESTLES))
		_site.set_meta("trestles", [TRESTLES])
		h.done(_site)
		RoomDressing._set_layer(_site, RoomDressing.ANNEX_LAYER)
	if _site != null:
		_site.visible = on
		var room := info.mess as Node3D
		WorksSite.stands(info, _site, (room.get_parent() as Node3D).transform * room.transform, on)


## What lies there, for the crew to walk round (`x`: the room's own place). They
## step close by a tray or a mug.
func in_the_way(x: Transform3D) -> Array:
	var out := _boxes.duplicate()
	for e in _lying:
		var t: Transform2D = e[0]
		var size: Vector2 = e[1] * 2.0
		if size.length() < 0.7:
			size -= Vector2(0.26, 0.26)
		out.append(HubWalk.box_from(x * Transform3D(Basis(Vector3(t.x.x, 0, t.x.y), Vector3.UP, Vector3(t.y.x, 0, t.y.y)), Vector3(t.origin.x, 0, t.origin.y)), Vector3(size.x, 0, size.y)))
	if _site != null and _site.visible:
		out.append_array(_site.get_meta("boxes"))
	return out


func _build(info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var h := RangeKit.Heap.new([])
	var holes := []
	for i in HOLES.size():
		holes.append(_ragged(HOLES[i], 0.016, rng, 5 + 2 * i))
	_furniture(h, info)
	_shutter()
	_ceiling(h, info, rng, holes)
	_above(h)
	_wires(h)
	_pipe(h)
	_litter(h, rng, holes)
	h.done(self)
	_light()
	RoomDressing._set_layer(self, RoomDressing.ANNEX_LAYER)
	for l: Light3D in find_children("*", "Light3D", true, false):
		l.light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)


# ================================================================ what lies about

func _furniture(h: RangeKit.Heap, info: Dictionary) -> void:
	var kinds := MessHall.pieces(Color(0.66, 0.64, 0.61))
	var spots: Array = []
	for e in REST:
		var at := Transform3D(Basis((e[2] as Quaternion).normalized()), e[1])
		var box := AABB()
		if kinds.has(e[0]):
			var mi := MeshInstance3D.new()
			mi.mesh = kinds[e[0]]
			mi.transform = at
			box = mi.mesh.get_aabb()
			h.take(mi)
		elif FALLEN.has(e[0]):
			box = _fallen(h, info, FALLEN[e[0]], at)
		elif e[0] == "pane":
			# (its glass up and dark, the tin box it had in the ceiling behind it)
			at = at * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0, 0.005))
			h.add(LampKit.pane(Vector2(1.7, 0.5), Color("aab4c4"), 0.22, {"high": 0.055, "throw": 0.0}), at, null, false)
			h.add(ShipKit.box(Vector3(1.80, 0.60, 0.044)), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.027)), RangeRoom.m(Color("50555b")))
			box = AABB(Vector3(-0.93, -0.33, -0.05), Vector3(1.86, 0.66, 0.105))
		else:
			_crockery(e[0], at)
			box = AABB(Vector3(-0.21, 0, -0.13), Vector3(0.42, 0.02, 0.26)) if e[0] == "tray" else AABB(Vector3(-0.05, 0, -0.05), Vector3(0.1, 0.09, 0.1))
		_covers(at, box, spots)
	# The drinks machine lies on its side along the wall, its front just alight.
	var vend := ShipKit.prop(self, "vending", "Vending", Vector3.ZERO, 0.0, Color(0.95, 0.97, 1.02))
	if vend != null:
		vend.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, -PI / 2.0), MACHINE)
		for mi: MeshInstance3D in vend.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s) as BaseMaterial3D
				if m != null and m.emission_enabled:
					m = m.duplicate()
					m.emission_energy_multiplier *= 0.3
					mi.set_surface_override_material(s, m)
					_faces.append([m, m.emission_energy_multiplier])
		MessHall.flap(vend)
		_under(h, Transform3D(Basis(Vector3.UP, PI), MACHINE))
	_covers(Transform3D(Basis.IDENTITY, MACHINE), AABB(Vector3(-0.6, -0.6, 0), Vector3(1.2, 1.2, 1.95)), spots)
	_covers(Transform3D(Basis(Vector3.UP, 0.05), MessHall.CRATE), AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.7, 0.8)), spots)
	# What was in it, down its front.
	for e in [[Vector3(2.72, 0, 16.62), 0.4], [Vector3(2.36, 0, 15.47), 1.9], [Vector3(2.86, 0, 15.72), 2.6]]:
		_can(h, Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, PI / 2.0), (e[0] as Vector3) + Vector3(0, DECK + 0.0335, 0)))
		_lying.append([Transform2D(0.0, Vector2(e[0].x, e[0].z)), Vector2(0.06, 0.06)])
		spots.append([Transform3D(Basis(Vector3.UP, e[1]), e[0]), Vector2(0.10, 0.03), 0.6, 0.035])
	ShipShade.lay(self, spots)


## The machine's underside, which it shows you now (z: down, as it stood).
func _under(h: RangeKit.Heap, x: Transform3D) -> void:
	RangeRoom.box(h, Vector3(1.06, 1.06, 0.012), x * Vector3(0, 0, 0.004), Color("3a3f45"), x.basis)
	for e in [[Vector3(0, -0.24, 0.013), Vector3(0.66, 0.34, 0.010)], [Vector3(0.26, 0.30, 0.013), Vector3(0.34, 0.26, 0.010)]]:
		RangeRoom.box(h, e[1], x * (e[0] as Vector3), Color("23272c"), x.basis)
	for k in 9:
		RangeRoom.box(h, Vector3(0.60, 0.014, 0.010), x * Vector3(0, -0.376 + 0.034 * k, 0.019), Color("555c64"), x.basis)
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			var foot := x * Vector3(s * 0.46, t * 0.46, 0.010)
			RangeRoom.rod(h, foot, foot + x.basis.z * 0.022, 0.016, RangeRoom.m(Color("6d747c")), 10)
			RangeRoom.rod(h, foot + x.basis.z * 0.022, foot + x.basis.z * 0.040, 0.034, RangeRoom.m(Color("15171a")), 16)


## A drinks can lying on its side, its length along y.
func _can(h: RangeKit.Heap, x: Transform3D) -> void:
	var foot := [Vector2(0.0, -0.0535), Vector2(0.024, -0.0535), Vector2(0.0255, -0.0575), Vector2(0.0275, -0.0575), Vector2(0.033, -0.049)]
	var lid := [Vector2(0.033, 0.046), Vector2(0.0275, 0.0545), Vector2(0.0285, 0.0560), Vector2(0.0280, 0.0575), Vector2(0.0262, 0.0572), Vector2(0.0258, 0.0535), Vector2(0.0, 0.0535)]
	h.add(BrigKit.arc(foot, 0.0, 360.0, 24), x, RangeRoom.m(Color("7c838a")))
	h.add(BrigKit.arc(lid, 0.0, 360.0, 24), x, RangeRoom.m(Color("7c838a")))
	for e in [[-0.049, -0.040, "20466e"], [-0.040, 0.020, "2d6796"], [0.020, 0.028, "b9c2c8"], [0.028, 0.046, "2d6796"]]:
		h.add(BrigKit.arc([Vector2(0.033, e[0]), Vector2(0.033, e[1])], 0.0, 360.0, 24), x, RangeRoom.m(Color(e[2])))
	RangeRoom.box(h, Vector3(0.010, 0.0016, 0.020), x * Vector3(0, 0.0546, 0.006), Color("9aa1a8"), x.basis, false)


## Something on the deck: no litter goes where it lies, and it's darker under it.
func _covers(at: Transform3D, box: AABB, spots: Array) -> void:
	var low := INF
	for k in 8:
		low = minf(low, (at * box.get_endpoint(k)).y)
	var on_table := absf(low - MessHall.TABLE_Y) < 0.014
	if low > 0.25 and not on_table:
		return
	var along := Vector2.ZERO
	for k in 3:
		var a := at.basis[k] * box.size[k]
		if Vector2(a.x, a.z).length() > along.length():
			along = Vector2(a.x, a.z)
	along = along.normalized()
	var way := Transform2D(along, along.orthogonal(), Vector2.ZERO)
	var r := Rect2()
	for k in 8:
		var p := at * box.get_endpoint(k)
		var q := way.affine_inverse() * Vector2(p.x, p.z)
		r = Rect2(q, Vector2.ZERO) if k == 0 else r.expand(q)
	var mid := way * r.get_center()
	if box.size.length() < 0.8 and (on_table or low < 0.05):
		spots.append([Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x)), Vector3(mid.x, low - ShipShade.OVER + 0.002 if on_table else 0.0, mid.y)), r.size * 0.86, 0.55, 0.035])
	if on_table:
		return
	_lying.append([Transform2D(along, along.orthogonal(), mid), r.size / 2.0])
	if box.size.length() > 0.8:
		spots.append_array(ShipShade.under(Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x)), Vector3(mid.x, 0, mid.y)), r.size * 0.92, 0.55))


func _crockery(what: String, at: Transform3D) -> void:
	var n: Node3D
	match what:
		"tray":
			n = MessHall.tray(Color(0.42, 0.44, 0.47))
		"mug":
			n = MessHall.mug()
			n.get_child(1).visible = false
		_:
			n = MessHall.bowl()
			n.get_node("Stew").visible = false
			n.get_node("Spoon").visible = false
	add_child(n)
	n.transform = at


## The shutter came down when the power went and stuck there: slats with a dent
## in them, off its rail at one end.
func _shutter() -> void:
	var z0 := MessHall.HATCH.x - 0.12
	var z1 := MessHall.HATCH.y + 0.12
	var x := MessHall.X.y - 0.41
	var counter := MessHall.HATCH_Y.x + 0.0305
	const TOP := 2.215                   # (its housing goes up from there, to the foot of the menu)
	const N := 64
	const SLAT := 0.075
	const RAIL := 0.05
	var foot := func(z: float) -> float:
		var k := (z - z0) / (z1 - z0)
		return counter + RAIL + 0.002 + 0.44 * k * k * k
	var out := func(z: float, y: float) -> float:
		var held := smoothstep(0.0, 0.5, z - z0) * smoothstep(0.0, 0.5, z1 - z)
		return held * (0.15 * exp(-(pow((z - 11.9) / 0.42, 2.0) + pow((y - 1.55) / 0.30, 2.0))) + 0.09 * exp(-(pow((z - 13.5) / 0.7, 2.0) + pow((y - 1.35) / 0.25, 2.0))) - 0.02 * sin(z * 3.1) * smoothstep(2.2, 1.2, y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := ceili((TOP - 0.95) / SLAT)
	# (a slat: its face, and the groove under it)
	var prof := [[0.0, 0.0], [0.010, -0.010], [0.010, -0.058], [0.0, -0.068], [-0.004, -0.075]]
	for r in rows:
		for p in prof.size():
			for i in N + 1:
				var z := lerpf(z0, z1, float(i) / N)
				# (where it hangs crooked the slats have slid into each other)
				var far: float = TOP - (TOP - float(foot.call(z))) / (rows * SLAT) * (r * SLAT - float(prof[p][1]))
				st.set_uv(Vector2(z, far) * 0.8)
				st.set_color(Color(0.95, 0.95, 0.95) if p in [1, 2] else Color(0.45, 0.45, 0.45))
				st.add_vertex(Vector3(x - float(prof[p][0]) - float(out.call(z, far)), far, z))
	for r in rows * prof.size() - 1:
		for i in N:
			var a := r * (N + 1) + i
			for v in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var steel := ShipKit.metal(Color("8a9099"), 0.45, 0.5, "steel").duplicate() as StandardMaterial3D
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	steel.vertex_color_use_as_albedo = true
	mi.material_override = steel
	add_child(mi)
	# Its housing, the channels it runs in, and its bottom rail.
	var h := RangeKit.Heap.new([])
	var dark := Color("3c424a")
	RangeRoom.box(h, Vector3(0.23, 0.185, z1 - z0 + 0.16), Vector3(x + 0.045, TOP + 0.095, (z0 + z1) / 2.0), dark)
	RangeRoom.box(h, Vector3(0.012, 0.022, z1 - z0 + 0.10), Vector3(x - 0.077, TOP + 0.05, (z0 + z1) / 2.0), dark.lightened(0.15))
	var tall := TOP - counter - 0.002
	for e in [[z0, -1.0], [z1, 1.0]]:
		var mid := Vector3(x, counter + tall / 2.0, float(e[0]) + 0.018 * float(e[1]))
		RangeRoom.box(h, Vector3(0.076, tall, 0.012), mid + Vector3(0, 0, 0.012 * float(e[1])), dark)
		for s in [-1.0, 1.0]:
			RangeRoom.box(h, Vector3(0.008, tall, 0.052), mid + Vector3(s * 0.034, 0, -0.021 * float(e[1])), dark)
	var pts := []
	for i in 25:
		var z := lerpf(z0 + 0.03, z1 - 0.03, i / 24.0)
		var y := float(foot.call(z))
		pts.append(Vector3(x - float(out.call(z, y)) - 0.003, y - RAIL / 2.0 - 0.001, z))
	var rail := SurfaceTool.new()
	rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		for c in [[-1, -1, Vector3.LEFT], [-1, 1, Vector3.LEFT], [-1, 1, Vector3.UP], [1, 1, Vector3.UP], [1, 1, Vector3.RIGHT], [1, -1, Vector3.RIGHT], [1, -1, Vector3.DOWN], [-1, -1, Vector3.DOWN]]:
			rail.set_color(Color.WHITE)
			rail.set_normal(c[2])
			rail.add_vertex((pts[i] as Vector3) + Vector3(0.021 * c[0], RAIL / 2.0 * c[1], 0))
	for i in pts.size() - 1:
		for k in [0, 2, 4, 6]:
			var a: int = i * 8 + k
			for v in [a, a + 1, a + 8, a + 1, a + 9, a + 8]:
				rail.add_index(v)
	for e in [[0, 1.0], [(pts.size() - 1) * 8, -1.0]]:
		for v in ([0, 5, 1, 1, 5, 4] if e[1] > 0.0 else [0, 1, 5, 1, 4, 5]):
			rail.add_index(int(e[0]) + v)
	h.add(rail.commit(), Transform3D.IDENTITY, RangeRoom.m(Color("5a4a22")))
	h.done(self)


# ================================================================ the ceiling

## Corners of something torn: `pts` with uneven edges, but for number `straight`.
## `inward`: never further out than it was.
static func _ragged(pts: Array, much: float, rng: RandomNumberGenerator, straight := -1, inward := false) -> PackedVector2Array:
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p / pts.size()
	var out := PackedVector2Array()
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		out.append(a)
		if i == straight:
			continue
		var n := maxi(1, roundi(a.distance_to(b) / 0.085))
		var side := (b - a).orthogonal().normalized()
		side *= signf(side.dot(mid - a))
		for k in range(1, n):
			out.append(a.lerp(b, (k + rng.randf_range(-0.25, 0.25)) / n) + side * rng.randf_range(0.0 if inward else -much, much))
	return out


## What of a flat mesh lies inside `shape` (x and z), or what's left outside it.
static func _part_of(mesh: Mesh, at: Transform3D, shape: PackedVector2Array, inside: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var turn := at.basis.inverse().transposed()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for j in range(0, ix.size(), 3):
			var c := [ix[j], ix[j + 1], ix[j + 2]]
			var tri := PackedVector2Array()
			for k: int in c:
				tri.append(Vector2(v[k].x, v[k].z))
			var way := signf((tri[1] - tri[0]).cross(tri[2] - tri[0]))
			for poly in (Geometry2D.intersect_polygons(tri, shape) if inside else Geometry2D.clip_polygons(tri, shape)):
				var cut := Geometry2D.triangulate_polygon(poly)
				for q in range(0, cut.size(), 3):
					var one := [poly[cut[q]], poly[cut[q + 1]], poly[cut[q + 2]]]
					if ((one[1] - one[0]) as Vector2).cross(one[2] - one[0]) * way < 0.0:
						one.reverse()
					for p: Vector2 in one:
						var w := Vector3((tri[1] - p).cross(tri[2] - p), (tri[2] - p).cross(tri[0] - p), (tri[0] - p).cross(tri[1] - p)) / (tri[1] - tri[0]).cross(tri[2] - tri[0])
						if not uv.is_empty():
							st.set_uv(uv[c[0]] * w.x + uv[c[1]] * w.y + uv[c[2]] * w.z)
						st.set_normal((turn * (n[c[0]] * w.x + n[c[1]] * w.y + n[c[2]] * w.z)).normalized())
						st.add_vertex(v[c[0]] * w.x + v[c[1]] * w.y + v[c[2]] * w.z)
	st.index()
	st.generate_tangents()
	return st.commit()


var _torn_plates: Array = []            # the ceiling's own: its slab, and the plates with a hole in them

## [mesh, where it is, its paint] of the ceiling's plate round a point.
static func _plate_at(info: Dictionary, p: Vector2) -> Array:
	for t: Node3D in (info.mess_ceiling as Node3D).get_children():
		for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			var at := t.transform * mi.transform
			var box := at * mi.mesh.get_aabb()
			if box.size.y < 0.05 and Rect2(box.position.x, box.position.z, box.size.x, box.size.z).has_point(p):
				return [mi.mesh, at, mi.get_active_material(0), t]
	return []


## A piece of ceiling: what was its underside, the tin behind it and its ribs.
func _piece(h: RangeKit.Heap, info: Dictionary, shape: PackedVector2Array, at: Transform3D) -> void:
	var own := _plate_at(info, shape[0].lerp(shape[shape.size() / 2], 0.3))
	if not own.is_empty():
		h.add(_part_of(own[0], own[1], shape, true), at, own[2])
	h.add(RangeKit.cut(shape, SHEET - 0.001), at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, MessHall.CEILING + SHEET / 2.0 + 0.001, 0)), RangeRoom.m(TIN))


const TIN := Color("4b5056")

func _fallen(h: RangeKit.Heap, info: Dictionary, what: Array, at: Transform3D) -> AABB:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3 + int(what[0])
	var mid: Vector2 = what[1]
	var x := at * Transform3D(Basis.IDENTITY, -Vector3(mid.x, MessHall.CEILING, mid.y))
	_piece(h, info, _ragged(what[2], 0.008, rng, -1, true), x)
	for e: Array in what[3]:
		for k in [[Vector2(0.034, 0.004), 0.002, 0.0], [Vector2(0.004, 0.030), 0.017, -0.015]]:
			h.add(ShipKit.box(Vector3(k[0].x, k[0].y, float(e[2]) - float(e[1]))), x * Transform3D(Basis.IDENTITY, Vector3(float(e[0]) + float(k[2]), MessHall.CEILING + SHEET + float(k[1]), (float(e[1]) + float(e[2])) / 2.0)), RangeRoom.m(TIN.darkened(0.25)))
		for k in 5:
			h.add(RangeKit.round_bar(0.007, 0.004, 8), x * Transform3D(Basis.IDENTITY, Vector3(float(e[0]) + 0.006, MessHall.CEILING + SHEET + 0.006, lerpf(float(e[1]) + 0.04, float(e[2]) - 0.04, k / 4.0))), RangeRoom.m(TIN.lightened(0.25)), false)
	var box := AABB(Vector3((what[2][0] as Vector2).x - mid.x, 0, (what[2][0] as Vector2).y - mid.y), Vector3.ZERO)
	for p: Vector2 in what[2]:
		box = box.expand(Vector3(p.x - mid.x, 0.045, p.y - mid.y))
	return box


## The holes in the ceiling, their torn rims and the flaps that hang from them.
func _ceiling(h: RangeKit.Heap, info: Dictionary, rng: RandomNumberGenerator, holes: Array) -> void:
	_torn_plates.append((info.mess_ceiling as Node3D).get_child(0))
	var y := MessHall.CEILING
	for i in holes.size():
		var hole: PackedVector2Array = holes[i]
		var mid := Vector2.ZERO
		for p in hole:
			mid += p / hole.size()
		var own := _plate_at(info, mid)
		if own.is_empty():
			continue
		_torn_plates.append(own[3])
		h.add(_part_of(own[0], own[1], hole, false), Transform3D.IDENTITY, own[2], false)
		# its edge, and teeth of it bent down
		var edge := SurfaceTool.new()
		edge.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in hole.size():
			var a := hole[k]
			var b := hole[(k + 1) % hole.size()]
			var d := (b - a).normalized()
			var way := d.orthogonal() * signf(d.orthogonal().dot(mid - a))
			var face := Vector3(way.x, 0, way.y)
			var q := [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y + SHEET, b.y), Vector3(a.x, y + SHEET, a.y)]
			var turned: bool = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).dot(face) > 0.0
			for v in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
				edge.set_normal(face)
				edge.set_color(Color.WHITE)
				edge.add_vertex(q[v])
			var long := a.distance_to(b)
			if long > 0.2 or rng.randf() < 0.55:
				continue
			var low := 0.02 + 0.13 * pow(rng.randf(), 2.0)
			var tooth := PackedVector2Array([Vector2(long * 0.06, 0), Vector2(long * 0.94, 0), Vector2(long * rng.randf_range(0.55, 0.85), low), Vector2(long * rng.randf_range(0.15, 0.45), low * rng.randf_range(0.4, 0.8))])
			var ax := Vector3(d.x, 0, d.y)
			var down := (face * rng.randf_range(0.1, 0.9) + Vector3.DOWN).normalized()
			h.add(RangeKit.cut(tooth, 0.003), Transform3D(Basis(ax, down, ax.cross(down)), q[0] + face * 0.002), RangeRoom.m(TIN))
		h.add(edge.commit(), Transform3D.IDENTITY, RangeRoom.m(TIN.lightened(0.2)))
		_flap(h, info, FLAPS[i])


## It bends down along its first edge, a little further with every strip.
func _flap(h: RangeKit.Heap, info: Dictionary, corners: Array) -> void:
	const STRIP := 0.04
	const BENDS := 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var shape := _ragged(corners, 0.018, rng, corners.size() - 1, true)
	var from: Vector2 = corners[-1]
	var d := ((corners[0] as Vector2) - from).normalized()
	var way := d.orthogonal()
	way *= signf(way.dot((corners[corners.size() / 2] as Vector2) - from))
	var axis := Vector3.UP.cross(Vector3(way.x, 0, way.y))
	var x := Transform3D.IDENTITY
	for k in BENDS + 1:
		var s := STRIP * k
		var to := s + (STRIP if k < BENDS else 2.0)
		if k > 0:
			var o := Vector3(from.x + way.x * s, MessHall.CEILING, from.y + way.y * s)
			x = x * Transform3D(Basis.IDENTITY, o) * Transform3D(Basis(axis, deg_to_rad(11.5)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -o)
		var strip := PackedVector2Array([from - d + way * s, from + d * 3.0 + way * s, from + d * 3.0 + way * to, from - d + way * to])
		for p in Geometry2D.intersect_polygons(shape, strip):
			_piece(h, info, p, x)
	var long := from.distance_to(corners[0])
	var at := from + d * long * 0.5 + way * 0.34
	h.add(ShipKit.box(Vector3(long * 0.72, 0.030, 0.004)), x * Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(d.x, 0, d.y).cross(Vector3.UP)), Vector3(at.x, MessHall.CEILING + SHEET + 0.017, at.y)), RangeRoom.m(TIN.darkened(0.25)))


## What you see through them: joists, pipes, a duct and a tray of cables, in the dark.
func _above(h: RangeKit.Heap) -> void:
	var y := MessHall.H
	var x0 := -2.36
	var x1 := 2.16
	var z0 := 10.97
	var z1 := 15.43
	const HIGH := 0.60
	var black := Color("17191c")
	var mid := Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)
	RangeRoom.box(h, Vector3(x1 - x0, 0.02, z1 - z0), Vector3(mid.x, y + HIGH + 0.01, mid.z), black, Basis.IDENTITY, false)
	for s in [-1.0, 1.0]:
		RangeRoom.box(h, Vector3(0.02, HIGH, z1 - z0), Vector3(mid.x + s * ((x1 - x0) / 2.0 + 0.01), y + HIGH / 2.0, mid.z), black, Basis.IDENTITY, false)
		RangeRoom.box(h, Vector3(x1 - x0, HIGH, 0.02), Vector3(mid.x, y + HIGH / 2.0, mid.z + s * ((z1 - z0) / 2.0 + 0.01)), black, Basis.IDENTITY, false)
	var steel := Color("4c5157")
	for z in [11.50, 12.35, 13.20, 14.05, 14.90]:
		for e in [[0.070, 0.008, 0.019], [0.006, 0.110, 0.078], [0.070, 0.008, 0.137]]:
			RangeRoom.box(h, Vector3(x1 - x0, e[1], e[0]), Vector3(mid.x, y + float(e[2]), z), steel, Basis.IDENTITY, false)
	for e in [[-1.76, 0.045, "7b4a2c"], [-1.56, 0.030, "5d646b"], [0.55, 0.050, "5d646b"]]:
		var at := Vector3(e[0], y + 0.142 + float(e[1]), 0)
		RangeRoom.rod(h, at + Vector3(0, 0, z0), at + Vector3(0, 0, z1), e[1], RangeRoom.m(Color(e[2])), 16)
	# (the duct in lengths, a flange where they meet)
	RangeRoom.box(h, Vector3(0.42, 0.30, z1 - z0), Vector3(-0.82, y + 0.305, mid.z), Color("6d7277"), Basis.IDENTITY, false)
	for z in [11.72, 12.62, 13.52, 14.42]:
		for s in [-1.0, 1.0]:
			RangeRoom.box(h, Vector3(0.012, 0.324, 0.03), Vector3(-0.82 + s * 0.217, y + 0.305, z), Color("5a5f64"), Basis.IDENTITY, false)
		RangeRoom.box(h, Vector3(0.42, 0.012, 0.03), Vector3(-0.82, y + 0.148, z), Color("5a5f64"), Basis.IDENTITY, false)
	for s in [-1.0, 1.0]:
		RangeRoom.box(h, Vector3(0.012, 0.06, z1 - z0), Vector3(1.38 + s * 0.16, y + 0.180, mid.z), steel, Basis.IDENTITY, false)
	for k in 15:
		RangeRoom.box(h, Vector3(0.306, 0.012, 0.024), Vector3(1.38, y + 0.156, z0 + 0.15 + 0.30 * k), steel, Basis.IDENTITY, false)
	for k in 5:
		var r := 0.013 + 0.004 * (k % 3)
		RangeRoom.rod(h, Vector3(1.27 + 0.055 * k, y + 0.163 + r, z0), Vector3(1.27 + 0.055 * k, y + 0.163 + r, z1), r, RangeRoom.m(SKINS[k % 4]), 8)


const SKINS := [Color("15171a"), Color("5a2a1c"), Color("22262b"), Color("6a5524")]

## Smoothly through all of `line`.
static func _along(line: Array, many: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in many:
		var t := float(i) / (many - 1) * (line.size() - 1)
		var k := mini(int(t), line.size() - 2)
		pts.append((line[k] as Vector3).cubic_interpolate(line[k + 1], line[maxi(k - 1, 0)], line[mini(k + 2, line.size() - 1)], t - k))
	return pts


func _wires(h: RangeKit.Heap) -> void:
	var y := MessHall.H + 0.60           # (out of sight, through what's over them)
	for e in [[Vector3(-1.34, y, 11.86), Vector3(-1.30, 2.20, 11.80), 0.013, 0], [Vector3(-1.93, y, 12.05), Vector3(-1.86, 2.52, 12.10), 0.010, 3], [Vector3(-1.38, y, 12.08), Vector3(-1.46, 2.44, 12.16), 0.010, 1],
			[Vector3(0.82, y, 14.26), WIRE, 0.015, 0], [Vector3(1.10, y, 13.76), Vector3(1.16, 2.28, 13.70), 0.011, 2], [Vector3(1.66, y, 14.40), Vector3(1.58, 2.47, 14.46), 0.010, 3]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var pts := _along([a, a.lerp(b, 0.30) + Vector3(0.012, 0, -0.008), a.lerp(b, 0.62) + Vector3(-0.030, 0, 0.022), a.lerp(b, 0.86) + Vector3(0.028, 0, 0.016), b], 22)
		h.add(RangeKit.cable(pts, e[2]), Transform3D.IDENTITY, RangeRoom.m(SKINS[e[3]]))
		WorksSite.bare_end(h, b, (pts[-1] - pts[-2]).normalized())
	# Two that hang from one hole to the other, under the beam.
	for k in 2:
		var o := Vector3(0.055, 0, 0) * k
		h.add(RangeKit.cable(_along([Vector3(-1.10, y, 12.47) - o, Vector3(-1.07, 3.06, 12.50) - o, Vector3(-0.66, 2.72 - 0.10 * k, 12.88), Vector3(-0.14, 2.66 - 0.13 * k, 13.22), Vector3(0.28, 2.88 - 0.05 * k, 13.56) + o, Vector3(0.41, 3.12, 13.66) + o, Vector3(0.42, y, 13.67) + o], 40), 0.012), Transform3D.IDENTITY, RangeRoom.m(SKINS[k * 2]))
	# The lights: dark but for half of one.
	for t in 3:
		var x := Transform3D(BrigKit.LYING * Basis(Vector3.BACK, PI / 2.0), (MessHall.TABLES[t] as Vector3) + Vector3(0, MessHall.H - 0.015, 0))
		if t != 1:
			h.add(LampKit.pane(Vector2(1.7, 0.5), Color("aab4c4"), 0.22, {"high": 0.055, "throw": 0.0}), x, null, false)
			continue
		_pane = LampKit.own(Color("dfeaff"), 1.0, true)
		for s in [-1.0, 1.0]:
			var half := x.translated_local(Vector3(s * 0.467, 0, 0))
			if s < 0.0:
				h.add(LampKit.pane(Vector2(0.77, 0.5), Color("aab4c4"), 0.22, {"high": 0.055, "throw": 0.0}), half, null, false)
			else:
				LampKit.add_own(h, half, LampKit.pane(Vector2(0.77, 0.5), Color.WHITE, 1.3, {"high": 0.055, "throw": 0.0}), _pane)


## The thicker of the two pipes along the left wall has burst: two lengths of
## it, their ends torn open, and what comes out.
func _pipe(h: RangeKit.Heap) -> void:
	const R := 0.06
	var at := Vector3(MessHall.PIPES.x, MessHall.PIPES.y, 0)
	var paint := RangeRoom.m(MessHall.PIPE_COL)
	for e in [[MessHall.Z.x, PIPE_AT - GAP, 1.0], [MessHall.PIPE_END, PIPE_AT + GAP, -1.0]]:
		var far: float = e[0]
		var end: float = e[1]
		var way: float = e[2]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# outside, then back inside and shut
		var rows := [[R, far, 1.0], [R, end, 1.0], [R - 0.005, end, -1.0], [R - 0.005, end - way * 0.16, -1.0]]
		const N := 20
		for q in 2:
			for i in N:
				for v in [[0, 0], [1, 0], [0, 1], [0, 1], [1, 0], [1, 1]]:
					var row: Array = rows[q * 2 + int(v[0])]
					var a := TAU * (i + int(v[1])) / N * way
					var o := Vector3(cos(a), sin(a), 0)
					st.set_color(Color.WHITE * (1.0 if q == 0 else 0.35))
					st.set_normal(o * float(row[2]))
					st.add_vertex(at + o * float(row[0]) + Vector3(0, 0, row[1]))
		for i in N:
			for v: int in [-1, i, i + 1]:
				var o := Vector3.ZERO if v < 0 else Vector3(cos(TAU * v / N * way), sin(TAU * v / N * way), 0) * (R - 0.005)
				st.set_color(Color.WHITE * 0.12)
				st.set_normal(Vector3(0, 0, way))
				st.add_vertex(at + o + Vector3(0, 0, end - way * 0.16))
		# tongues of its wall, peeled outwards
		for k in 6:
			var mid := TAU * (k + 0.5) / 6.0 + 0.3
			var long := 0.075 + 0.030 * ((k * 5) % 3)
			for side in [1.0, -1.0]:
				for j in 4:
					var quad := []
					for v in [[j, -1.0], [j + 1, -1.0], [j + 1, 1.0], [j, 1.0]]:
						var t := float(v[0]) / 4.0
						var a := mid + float(v[1]) * TAU / 12.0 * 0.94 * (1.0 - 0.72 * t)
						var r := R + 0.030 * t * t - (0.004 if side < 0.0 else 0.0)
						quad.append(at + Vector3(cos(a) * r, sin(a) * r, end + way * long * (t - 0.18 * t * t)))
					var n: Vector3 = (quad[1] - quad[0]).cross(quad[3] - quad[0]).normalized()
					var o: Vector3 = Vector3(cos(mid), sin(mid), 0) * side
					for v in ([0, 1, 2, 0, 2, 3] if n.dot(o) < 0.0 else [0, 2, 1, 0, 3, 2]):
						st.set_color(Color.WHITE * (1.0 if side > 0.0 else 0.4))
						st.set_normal(n * signf(n.dot(o)))
						st.add_vertex(quad[v])
		h.add(st.commit(), Transform3D.IDENTITY, paint)
	# The bracket it took with it, on the deck.
	h.add(ShipKit.box(Vector3(0.05, 0.02, 0.34)), Transform3D(Basis(Vector3.UP, 0.9), Vector3(-4.02, DECK + 0.0105, 13.32)), RangeRoom.m(Color("3c424a")))
	_lying.append([Transform2D(0.0, Vector2(-4.02, 13.32)), Vector2(0.15, 0.13)])
	VetPortDress.steam(self, at + Vector3(0.02, -0.03, PIPE_AT), 0.75)
	var p := get_child(-1) as GPUParticles3D
	var m := (p.process_material as ParticleProcessMaterial)
	m.direction = Vector3(0.55, -1.0, 0.0)
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.2
	m.gravity = Vector3(0.05, 0.45, 0.0)
	m.emission_box_extents = Vector3(0.03, 0.01, 0.08)
	p.lifetime = 2.6
	p.amount = 14


## Trays, mugs and bits of the ceiling, each on a clear bit of deck.
func _litter(h: RangeKit.Heap, rng: RandomNumberGenerator, holes: Array) -> void:
	for e in [["tray", Vector3(-0.62, 0, 9.07), 0.14], ["tray", Vector3(-4.12, 0, 12.30), 1.9], ["tray", Vector3(2.35, 0, 14.35), -0.5], ["tray", Vector3(-0.92, 0, 16.15), 1.2],
			["mug", Vector3(-0.16, 0, 9.10), 0.3], ["mug", Vector3(2.12, 0, 13.88), 1.4], ["mug", Vector3(-0.66, 0, 16.55), 2.0], ["mug", Vector3(-3.92, 0, 13.62), 0.2], ["bowl", Vector3(-1.95, 0, 9.08), 0.6], ["bowl", Vector3(2.62, 0, 13.98), 2.1]]:
		var turn := Basis(Vector3.UP, e[2])
		var up := DECK + 0.0006
		if e[0] == "mug":
			turn *= Basis(Vector3.BACK, PI / 2.0 - 0.024)
			up = DECK + 0.0365
		elif e[0] == "bowl":
			turn *= Basis(Vector3.RIGHT, PI)
			up = DECK + 0.0535
		_crockery(e[0], Transform3D(turn, (e[1] as Vector3) + Vector3(0, up, 0)))
		_lying.append([Transform2D(-float(e[2]), Vector2(e[1].x, e[1].z)), Vector2(0.21, 0.135) if e[0] == "tray" else Vector2(0.09, 0.09)])
	# Bits of plate, most of them under the holes.
	var plate := [Color("33373d"), Color("454a50"), Color("6d6a62")]
	var put := []
	for k in 400:
		if put.size() >= 58:
			break
		var at := Vector2(rng.randf_range(-4.3, 3.0), rng.randf_range(9.2, 17.2))
		if put.size() < 36:
			at = Vector2(-1.2, 11.95) if k % 2 == 0 else Vector2(1.0, 14.2)
			at += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.15, 1.6)
		var r := rng.randf_range(0.03, 0.11) if k % 7 != 0 else rng.randf_range(0.13, 0.20)
		if _taken(at, r) or put.any(func(p: Array) -> bool: return (p[0] as Vector2).distance_to(at) < float(p[1]) + r):
			continue
		put.append([at, r])
		var ps := PackedVector2Array()
		var many := rng.randi_range(4, 6)
		for i in many:
			ps.append(Vector2.from_angle(TAU * i / many + rng.randf_range(-0.3, 0.3)) * r * rng.randf_range(0.6, 1.0))
		h.add(RangeKit.cut(ps, 0.006), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(at.x, DECK + 0.0032, at.y)), RangeRoom.m(plate[k % 3]), r > 0.1)
	# Burnt deck under the wire and the first hole, and the ceiling round both.
	for e in [["scorch_a", Vector3(0.85, DECK + 0.0015, 14.05), 1.9, 0.4, 0.85, -1], ["scorch_b", Vector3(-1.1, DECK + 0.0020, 12.6), 1.5, 2.0, 0.6, -1], ["scorch_c", Vector3(1.0, MessHall.CEILING - 0.002, 14.2), 3.0, 1.0, 0.9, 1],
			["scorch_a", Vector3(-1.3, MessHall.CEILING - 0.002, 11.95), 2.9, 2.6, 0.8, 0]]:
		var q := MeshInstance3D.new()
		var f := Vector3.UP if int(e[5]) < 0 else Vector3.DOWN
		var x := Transform3D(Basis(f, float(e[3])) * RangeKit.lying(f, Vector3.BACK), e[1])
		q.mesh = RangeKit.quad(Vector2.ONE * float(e[2]), Rect2(0, 0, 1, 1))
		if int(e[5]) < 0:
			q.transform = x
		else:
			q.mesh = _part_of(q.mesh, x, holes[e[5]], false)
		var m := StandardMaterial3D.new()
		m.albedo_texture = BattleFx.tex(e[0])
		m.albedo_color = Color(0.01, 0.01, 0.012, e[4])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.95
		m.metallic_specular = 0.1
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)


func _taken(at: Vector2, r: float) -> bool:
	for e in _lying:
		var q := ((e[0] as Transform2D).affine_inverse() * at).abs() - (e[1] as Vector2)
		if q.x < r and q.y < r:
			return true
	return at.x < MessHall.X.x + 0.15 + r or at.x > 3.45 - r and at.y > MessHall.HATCH.x - 0.3 and at.y < MessHall.HATCH.y + 0.3


# ================================================================ light

func _light() -> void:
	_tube = ShipKit.lamp(self, Vector3(LAMP_AT.x, MessHall.H - 0.5, LAMP_AT.z + 0.4), Color("cfe0ff"), 1.0, 5.6, true)
	_glow = ShipKit.lamp(self, MACHINE + Vector3(-1.0, 0.15, 1.1), Color("7fd0ff"), 0.4, 2.2, false)
	_flash = ShipKit.lamp(self, WIRE + Vector3(0, -0.05, 0), Color("bcd8ff"), 0.0, 4.2, false)
	_flash.visible = false
	for i in 3:              # (one that starts again takes what is in the air away: they take turns)
		_shower.append(_sparks())
	# Two emergency lamps, in short bars (over the door, and by the window).
	for e in [[Vector3(MessHall.X.x + 0.033, 2.42, 15.3), Vector3.RIGHT], [Vector3(-0.6, 2.62, MessHall.Z.x + 0.031), Vector3.BACK]]:
		var h := RangeKit.Heap.new([])
		var f: Vector3 = e[1]
		var x := Transform3D(RangeKit.lying(f), e[0])
		h.add(WorksSite.row(5, Vector2(0.046, 0.10), 0.078, Color("ff9a3c"), 1.6, {"paint": Color("2b2f35"), "high": 0.05, "throw": 0.5}), x, null, false)
		h.done(self)
		ShipKit.lamp(self, (e[0] as Vector3) + f * 0.4, Color("ff9a4a"), 1.15, 4.8, false)
	var mid := Vector3((MessHall.X.x + MessHall.X.y) / 2.0, MessHall.H / 2.0, (MessHall.Z.x + MessHall.Z.y) / 2.0)
	ShipKit.probe(self, mid, Vector3(MessHall.X.y - MessHall.X.x + 0.2, MessHall.H + 0.2, MessHall.Z.y - MessHall.Z.x + 0.2), Color("5a6880"), 0.42)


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


## The tube throws the only shadows in here, long ones: while you're near they
## get a quarter of the shadow map to themselves.
func _fine(on: bool) -> void:
	if on == (_parts != null):
		return
	if on:
		_parts = get_viewport()
		_were = _parts.get_positional_shadow_atlas_quadrant_subdiv(0)
		_parts.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)
	else:
		if is_instance_valid(_parts):
			_parts.set_positional_shadow_atlas_quadrant_subdiv(0, _were)
		_parts = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_fine(false)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	_fine(cam != null and cam.global_position.distance_to(_tube.global_position) < 9.0)
	_t += delta
	# The tube: mostly on, a stutter now and then.
	_out -= delta
	if _out <= 0.0:
		_on = 1.0 if _on < 0.5 else (0.12 if randf() < 0.8 else 0.35)
		_out = (randf_range(0.7, 4.5) if randf() < 0.35 else randf_range(0.04, 0.16)) if _on > 0.5 else randf_range(0.03, 0.11)
	_tube.light_energy = 1.15 * _on * (0.96 + 0.04 * sin(_t * 47.0))
	for m: ShaderMaterial in _pane:
		m.set_shader_parameter("power", 0.08 + 0.95 * _on)
	var now := Time.get_ticks_msec() * 0.001
	var low := 0.75 + 0.25 * sin(now * 1.7) * sin(now * 0.9 + 1.0)
	low *= 0.3 if fmod(now, 3.7) < 0.09 or fmod(now + 0.2, 3.7) < 0.05 else 1.0
	_glow.light_energy = 0.4 * low
	for e: Array in _faces:
		(e[0] as BaseMaterial3D).emission_energy_multiplier = float(e[1]) * low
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
