class_name ColdPrisonView
extends ColdView
## Cold Store Nine from the inside while you fight over it: the loading hall
## with its shelves of empty tubes, the corridors, the three cell blocks with
## their tank crews behind bars, and the foot of the stairs, with the light
## from General Renn's office coming down them.

const STEP := Vector2(0.36, 0.175)      # one step of the stairs: how deep, how high
const STEPS := 13
const BAR := 0.17                       # from one bar to the next
const WARM := Color("ffb27a")
const CELL_BARS := Color("8496aa")

var _speakers: Array = []               # {lamp, light, on}
var _talks := false
var _pads: ShaderMaterial
var _clear: ShaderMaterial
var _shiver := 0.0
var _dust: Array = []                   # [where, sheets, grit]
var _front: OmniLight3D                 # Bulwark's fire, through the slit in the front wall
var _flash := 0.0
var _slits: ShaderMaterial
var _blocks: Array = []                 # {bars, lamp, open, ...}
var _boomed := 0
var _on_you: OmniLight3D               # you wear dark things in a dark house: a little light goes with you


func zone(c: Vector2i) -> String:
	for i in ColdMaps.BLOCKS.size():
		if (ColdMaps.BLOCKS[i].room as Rect2i).has_point(c):
			return "block%d" % i
	return ""


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("010204")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a2acc6")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.02
	v.camera.environment = env
	# From behind them and above: it draws a bright edge on every man.
	v._sun.light_color = Color("b4ccff")
	v._sun.light_energy = 0.62
	v._sun.light_specular = 0.3
	v._sun.rotation_degrees = Vector3(-52, 158, 0)
	v._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	v._sun.directional_shadow_max_distance = 46.0
	# ... and a little from where you look, so that they have faces.
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("a9bfe6")
	fill.light_energy = 0.55
	fill.light_specular = 0.1
	fill.rotation_degrees = Vector3(-38, -18, 0)
	add_child(fill)
	# What the lamps in the ceiling give: the ceiling isn't there, they are.
	for e in [[5.0, 6.5], [5.0, 11.5], [5.0, 16.0], [12.0, 6.0], [12.0, 11.5], [12.0, 17.0], [18.0, 5.5], [16.0, 11.5], [20.0, 8.7], [20.0, 14.3], [18.0, 16.8], [25.0, 7.0], [25.3, 11.5], [25.0, 16.0]]:
		lamp(corner(e[0], e[1], 2.9), Color("bcd4ff"), 1.25, 8.0).light_specular = 0.15
	for e in [[14.2, 5.95, 21.8], [14.2, 16.95, 21.8], [23.2, 5.95, 26.8], [23.2, 16.95, 26.8]]:
		_lines.append([corner(e[0], e[1], 2.9), corner(e[2], e[1], 2.9), 0.8, 0.05])
	for e in [[12.0, 5.2, 17.8], [25.5, 5.2, 17.8]]:
		_lines.append([corner(e[0], e[1], 2.9), corner(e[0], e[2], 2.9), 0.8, 0.05])


func _first_look() -> void:
	v._cam_target = v.cell_pos(Vector2i(8, 11)) + Vector3(2.4, 0, 0.6)
	v._cam_pitch = 55.0
	v._cam_dist = 23.0


func _dress() -> void:
	_shades({"floor": Color("292d33"), "wall": Color("2d343e"), "dark": Color("141a22"), "trim": Color("44505f"), "door": Color("3a4654"), "desk": Color("141a22")})
	_forms = ColdRooms.paper()
	_forms.set_shader_parameter("light", 0.9)
	_pads = CineKit.shader_mat(ColdRooms.PAD, {"power": 0.55, "tall": 2.2})
	_tube_glow = ColdRooms.pane(ColdRooms.COLD, 1.1)
	_clear = CineKit.shader_mat(ColdRooms.GLASS, {"power": 0.8})
	_shelves()
	_loading_door()
	_things()
	_pillars()
	_stairs()
	_hairlines()
	_names()
	for i in ColdMaps.BLOCKS.size():
		_blocks.append(_block(i))
	_voices()
	_air()


# ================================================================ the loading hall

## Three bays to a shelf, one tube in each, its form beside it. They look
## towards you; the next shelf up is where the ceiling was.
func _shelves() -> void:
	var rows: Array = ColdMaps.of(which)
	var papers := []
	for y in v.rows:
		for x in v.cols:
			if rows[y][x] != "S" or rows[y][x - 1] == "S":
				continue
			var n := 1
			while rows[y][x + n] == "S":
				n += 1
			var up := chunk(corner(x, y))
			var steel: ColdRooms.Steel = lot(Vector2i(x, y)).steel
			var trim := steel.mat("trim")
			var dark := steel.mat("dark")
			var long := n * CELL
			var deep := CELL - 0.16
			VetKit.box(up, Vector3(long - 0.06, 0.12, deep), Vector3(long * 0.5, 0.06, CELL * 0.5), dark)
			VetKit.box(up, Vector3(long - 0.06, 0.14, 0.05), Vector3(long * 0.5, 0.09, CELL * 0.5 + deep * 0.5), trim)
			VetKit.box(up, Vector3(long - 0.06, 2.02, 0.10), Vector3(long * 0.5, 1.01, CELL * 0.5 - deep * 0.5 + 0.05), steel.mat("wall"))
			for i in n + 1:
				var px := clampf(i * CELL, 0.07, long - 0.07)
				for z: float in [CELL * 0.5 - deep * 0.5 + 0.05, CELL * 0.5 + deep * 0.5 - 0.05]:
					VetKit.box(up, Vector3(0.10, 2.10, 0.10), Vector3(px, 1.05, z), trim)
				VetKit.box(up, Vector3(0.07, 0.07, deep), Vector3(px, 1.99, CELL * 0.5), trim)
			for z: float in [CELL * 0.5 - deep * 0.5 + 0.05, CELL * 0.5 + deep * 0.5 - 0.05]:
				VetKit.box(up, Vector3(long - 0.06, 0.08, 0.07), Vector3(long * 0.5, 2.02, z), trim)
			ColdRooms.quiet(VetKit.box(up, Vector3(long - 0.3, 0.03, 0.025), Vector3(long * 0.5, 1.965, CELL * 0.5 + deep * 0.5 - 0.01), _tube_glow))
			VetKit.weld(up)
			var at := []
			for i in n:
				var t := Transform3D(Basis.from_scale(Vector3.ONE * 0.76), Vector3((i + 0.5) * CELL, 0.12, CELL * 0.5 - 0.02))
				at.append(t)
				papers.append([up.transform * t * Transform3D(Basis.IDENTITY, ColdRooms.HOOK + Vector3(0, 0, 0.012)), (x * 3 + y + i) % 5, 0.80])
			ColdRooms.tubes(up, at, steel, _pads, _tube_glow, _clear, true)
	ColdRooms.forms(v._scenery, papers, _forms, ColdRooms.FORM * 0.95)


## The door you came in by, shut again.
func _loading_door() -> void:
	var steel: ColdRooms.Steel = lot(Vector2i(0, 11)).steel
	var up := chunk(corner(1, 11.5))
	var trim := steel.mat("trim")
	var wide := 4.4
	for i in 5:
		VetKit.box(up, Vector3(0.06, CUT + 0.02, wide / 5.0 - 0.03), Vector3(0.03, (CUT + 0.02) * 0.5, (i - 2) * wide / 5.0), steel.mat("door"))
	for y: float in [0.30, 0.95]:
		VetKit.box(up, Vector3(0.03, 0.10, wide - 0.2), Vector3(0.07, y, 0), trim)
	for s: float in [-1.0, 1.0]:
		VetKit.box(up, Vector3(0.24, CUT + 0.10, 0.24), Vector3(0.06, (CUT + 0.10) * 0.5, s * (wide * 0.5 + 0.10)), trim)
		ColdRooms.quiet(VetKit.box(up, Vector3(0.03, 0.9, 0.05), Vector3(0.19, 0.75, s * (wide * 0.5 + 0.10)), _tube_glow))
	VetKit.weld(up)


# ================================================================ what stands about

func _things() -> void:
	var rows: Array = ColdMaps.of(which)
	for y in v.rows:
		for x in v.cols:
			var c := Vector2i(x, y)
			var k: String = rows[y][x]
			if not "Tco".contains(k):
				continue
			var n := chunk(v.cell_pos(c))
			var steel: ColdRooms.Steel = lot(c).steel
			match k:
				"T":
					_trolley(n, steel)
				"o":
					_desk(n, steel)
				_:
					_case(n, steel, (x * 7 + y * 3) % 3)
			v._cover[c] = n


## A tube on its way to a shelf, lying on a trolley with its light on.
func _trolley(n: Node3D, steel: ColdRooms.Steel) -> void:
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	VetKit.box(n, Vector3(1.52, 0.07, 0.78), Vector3(0, 0.30, 0), trim)
	VetKit.box(n, Vector3(1.40, 0.10, 0.10), Vector3(0, 0.22, 0.28), dark)
	VetKit.box(n, Vector3(1.40, 0.10, 0.10), Vector3(0, 0.22, -0.28), dark)
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.30, 0.30]:
			var w := VetKit.lathe(n, [[0.10, -0.03], [0.10, 0.03]], dark, Vector3(x, 0.10, z), 14)
			w.rotation_degrees.x = 90
			VetKit.box(n, Vector3(0.04, 0.16, 0.10), Vector3(x, 0.19, z), trim)
		VetKit.box(n, Vector3(0.12, 0.22, 0.74), Vector3(x * 0.72, 0.42, 0), dark)
	for z: float in [-0.30, 0.30]:
		VetKit.rod(n, Vector3(0.78, 0.32, z), Vector3(0.84, 0.98, z), 0.018, trim)
	VetKit.rod(n, Vector3(0.84, 0.98, -0.30), Vector3(0.84, 0.98, 0.30), 0.022, trim)
	VetKit.weld(n)
	# (on its back: its front looks up, its lid is at the far end)
	var lie := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).orthonormalized()
	lie = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	lie = Basis(Vector3.RIGHT, -PI * 0.5)
	lie = Basis(Vector3.UP, PI * 0.5) * lie
	var k := 0.60
	ColdRooms.tubes(n, [Transform3D(lie.scaled(Vector3.ONE * k), Vector3(0.74, 0.86, 0))], steel, _pads, _tube_glow, _clear, true)


## Four of them carry the floor above. Their edges are lit.
func _pillars() -> void:
	var rows: Array = ColdMaps.of(which)
	for y in v.rows:
		for x in v.cols:
			if rows[y][x] != "I":
				continue
			var n := chunk(v.cell_pos(Vector2i(x, y)))
			var steel: ColdRooms.Steel = lot(Vector2i(x, y)).steel
			var trim := steel.mat("trim")
			var tall := CUT + 0.55
			VetKit.box(n, Vector3(0.98, tall, 0.98), Vector3(0, tall * 0.5, 0), steel.mat("wall"))
			VetKit.box(n, Vector3(1.16, 0.16, 1.16), Vector3(0, 0.08, 0), trim)
			VetKit.box(n, Vector3(0.80, 0.02, 0.80), Vector3(0, tall + 0.004, 0), steel.mat("dark"))
			for a: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					VetKit.box(n, Vector3(0.14, tall + 0.02, 0.14), Vector3(a * 0.46, (tall + 0.02) * 0.5, z * 0.46), trim)
				ColdRooms.quiet(VetKit.box(n, Vector3(0.03, tall - 0.36, 0.02), Vector3(a * 0.30, tall * 0.5 + 0.08, 0.494), _tube_glow))
				ColdRooms.quiet(VetKit.box(n, Vector3(0.02, tall - 0.36, 0.03), Vector3(a * 0.494, tall * 0.5 + 0.08, 0.30), _tube_glow))
			VetKit.weld(n)


# ================================================================ the stairs

## Up to General Renn: wide steps between two sloping walls with a line of
## light in the rail. They go up into the ceiling, and his light comes down.
func _stairs() -> void:
	var r := ColdMaps.STAIRS
	var up := chunk(corner(r.position.x, r.position.y + r.size.y * 0.5))
	var steel: ColdRooms.Steel = lot(ColdMaps.FOOT).steel
	var trim := steel.mat("trim")
	var wall := steel.mat("wall")
	var dark := steel.mat("dark")
	var wide := 3.6
	var long := r.size.x * CELL
	var deep := r.size.y * CELL
	var x0 := 0.30
	for i in STEPS:
		var h := (i + 1) * STEP.y
		VetKit.box(up, Vector3(STEP.x + 0.02, h, wide), Vector3(x0 + (i + 0.5) * STEP.x, h * 0.5, 0), dark)
		VetKit.box(up, Vector3(STEP.x + 0.04, 0.03, wide), Vector3(x0 + (i + 0.5) * STEP.x - 0.02, h - 0.013, 0), trim)
		ColdRooms.quiet(VetKit.box(up, Vector3(0.012, 0.022, wide - 0.5), Vector3(x0 + i * STEP.x - 0.036, h - 0.055, 0), _tube_glow))
	var top := STEPS * STEP.y
	var x1 := x0 + STEPS * STEP.x
	VetKit.box(up, Vector3(long - x1, top, wide), Vector3((long + x1) * 0.5, top * 0.5, 0), dark)
	VetKit.box(up, Vector3(long - x1, 0.03, wide), Vector3((long + x1) * 0.5, top + 0.002, 0), trim)
	# the walls beside them: their upper edge goes up with the steps
	for s: float in [-1.0, 1.0]:
		var z := s * (wide * 0.5 + (deep - wide) * 0.25)
		var t := (deep - wide) * 0.5
		var pr := PrismMesh.new()
		pr.size = Vector3(x1 - x0, top, t)
		pr.left_to_right = 1.0
		var m := MeshInstance3D.new()
		m.mesh = pr
		m.material_override = wall
		m.position = Vector3((x0 + x1) * 0.5, top * 0.5 + 0.55, z)
		up.add_child(m)
		VetKit.box(up, Vector3(x1 - x0, 0.55, t), Vector3((x0 + x1) * 0.5, 0.275, z), wall)
		VetKit.box(up, Vector3(long - x1, top + 0.55, t), Vector3((long + x1) * 0.5, (top + 0.55) * 0.5, z), wall)
		VetKit.box(up, Vector3(0.30, 0.95, t + 0.02), Vector3(0.16, 0.475, z), trim)
		var way := Vector3(x1 - x0, top, 0)
		var a := atan2(way.y, way.x)
		VetKit.box(up, Vector3(way.length(), 0.07, t + 0.03), Vector3((x0 + x1) * 0.5, top * 0.5 + 0.56, z), trim, Vector3(0, 0, rad_to_deg(a)))
		ColdRooms.quiet(VetKit.box(up, Vector3(way.length() - 0.1, 0.03, 0.04), Vector3((x0 + x1) * 0.5, top * 0.5 + 0.60, z - s * (t * 0.5 - 0.04)), _tube_glow, Vector3(0, 0, rad_to_deg(a))))
		ColdRooms.quiet(VetKit.box(up, Vector3(long - x1, 0.03, 0.04), Vector3((long + x1) * 0.5, top + 0.60, z - s * (t * 0.5 - 0.04)), _tube_glow))
	# the back of the stairwell
	VetKit.box(up, Vector3(0.16, top + 0.55, deep), Vector3(long - 0.08, (top + 0.55) * 0.5, 0), wall)
	VetKit.weld(up)
	VetKit.words(v._scenery, "OFFICE", up.position + Vector3(long * 0.62, 1.05, deep * 0.5 + 0.012), 0, 0.0062, Color("9ab4d8"), 96, 1.0)
	# his light, down over the steps
	var l := ShipKit.spot(v._scenery, up.position + Vector3(long + 1.5, 5.6, 0), up.position + Vector3(0.6, 0.0, 0), ColdRooms.COLD, 5.0, 24, 14.0, true)
	l.spot_attenuation = 0.4
	l.light_specular = 0.8
	l.distance_fade_enabled = false
	_lamps.append([l, 5.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-1.4, -0.5, 0.5, 1.4]:
		_pour(st, Vector3(long - 0.3, top + 1.4, z - 0.5), Vector3(long - 0.3, top + 1.4, z + 0.5), Vector3(-0.2, 0.05, z * 1.1 + 0.6), Vector3(-0.2, 0.05, z * 1.1 - 0.6), 0.34, 0.05)
	_pour(st, Vector3(-0.1, 0.014, -2.2), Vector3(-0.1, 0.014, 2.2), Vector3(-2.6, 0.014, 2.6), Vector3(-2.6, 0.014, -2.6), 0.46, 0.0)
	var beam := MeshInstance3D.new()
	beam.mesh = st.commit()
	beam.material_override = CineKit.shader_mat(WASH, {"power": 0.55})
	beam.set_meta("aim_skip", true)
	ColdRooms.quiet(beam)
	up.add_child(beam)


# ================================================================ lines and names on the floor

## As thin as a hair: the way his trolleys go, from the loading door to every
## block.
func _hairlines() -> void:
	var up := chunk()
	var hair := ColdRooms.pane(ColdRooms.COLD, 0.42)
	var row := func(x0: float, x1: float, y: float) -> void:
		ColdRooms.quiet(_box(up, corner(x0, y, 0.004) - Vector3(0, 0, 0.014), corner(x1, y, 0.008) + Vector3(0, 0, 0.014), hair))
	var col := func(x: float, y0: float, y1: float) -> void:
		ColdRooms.quiet(_box(up, corner(x, y0, 0.004) - Vector3(0.014, 0, 0), corner(x, y1, 0.008) + Vector3(0.014, 0, 0), hair))
	for y: float in [11.0, 12.0]:
		row.call(1.15, 9.95, y)
	for x: float in [11.0, 13.0]:
		col.call(x, 5.0, 11.0)
		col.call(x, 12.0, 18.0)
	for y: float in [5.02, 7.0]:
		row.call(14.0, 17.98, y)
		row.call(19.02, 22.0, y)
	VetKit.weld(up)


func _names() -> void:
	var col := Color("7f9cc4")
	_flat("COLD STORE NINE", corner(5.5, 3.5, CUT + 0.012), 0.0072, col)
	_flat("LOADING", corner(5.5, 11.5, 0.012), 0.0066, Color("50678a"))
	for i in ColdMaps.BLOCKS.size():
		var b: Dictionary = ColdMaps.BLOCKS[i]
		var front: Vector3 = v.cell_pos(b.door + b.out)
		_flat(str(i + 1), front + Vector3(b.out.x, 0, b.out.y) * 0.05 + Vector3(0, 0.013, 0), 0.0072, Color("86a5d2"), 200)
	_flat("CELL BLOCK 1", corner(16.0, 4.5, CUT + 0.012), 0.0058, col)
	_flat("CELL BLOCK 2", corner(16.0, 18.5, CUT + 0.012), 0.0058, col)
	_flat("CELL BLOCK 3", corner(27.5, 9.0, CUT + 0.012), 0.0040, col)
	_flat("6 ITEMS", corner(20.6, 4.5, CUT + 0.012), 0.0046, Color("5d7599"))
	_flat("6 ITEMS", corner(20.6, 18.5, CUT + 0.012), 0.0046, Color("5d7599"))
	_flat("7 ITEMS", corner(27.5, 13.6, CUT + 0.012), 0.0040, Color("5d7599"))


# ================================================================ the cell blocks

## Three cells behind bars, a bunk in each and tidy with it. The bars go up
## into the ceiling when the block is opened, and the lamps change.
func _block(i: int) -> Dictionary:
	var b: Dictionary = ColdMaps.BLOCKS[i]
	var z := "block%d" % i
	var got := {"bars": [], "open": 0.0, "going": -1.0, "men": [], "z": z}
	pane(z).set_shader_parameter("glow", Vector3(RED.r, RED.g, RED.b))
	(_panes["wash" + z] as ShaderMaterial).set_shader_parameter("glow", Vector3(RED.r, RED.g, RED.b))
	(_panes["wash" + z] as ShaderMaterial).set_shader_parameter("power", 1.2)
	var out: Vector2i = b.out                # from the cells to the way in
	for r: Rect2i in b.cells:
		var steel: ColdRooms.Steel = lot(r.position).steel
		var up := chunk()
		# (its open side: a line of bars from p to q)
		var p := corner(r.position.x, r.position.y)
		var q := p
		if out.y > 0:
			p = corner(r.position.x, r.end.y)
			q = corner(r.end.x, r.end.y)
		elif out.y < 0:
			q = corner(r.end.x, r.position.y)
		else:
			q = corner(r.position.x, r.end.y)
		var n := Node3D.new()
		v._scenery.add_child(n)
		n.position = p
		var way := (q - p).normalized()
		var long := p.distance_to(q)
		var bright := CineKit.shader_mat(SLICED, {"col": Vector3(0.40, 0.48, 0.58), "cut": CUT + 0.02})
		var x := BAR * 0.6
		while x < long:
			VetKit.rod(n, way * x + Vector3(0, 0.02, 0), way * x + Vector3(0, 2.7, 0), 0.020, bright)
			x += BAR
		for h: float in [0.10, 0.92, 1.80, 2.6]:
			VetKit.box(n, way.abs() * long + Vector3(0.026, 0.055, 0.026), way * long * 0.5 + Vector3(0, h, 0), bright)
		VetKit.weld(n)
		got.bars.append(n)
		# the slot they stand in, lit red
		VetKit.box(up, way.abs() * long + Vector3(0.16, 0.02, 0.16), p + way * long * 0.5 + Vector3(0, 0.012, 0), steel.mat("trim"))
		var o := Vector3(out.x, 0, out.y)
		ColdRooms.quiet(VetKit.box(up, way.abs() * (long - 0.3) + Vector3(0.04, 0.02, 0.04), p + way * long * 0.5 + o * 0.13 + Vector3(0, 0.02, 0), pane(z)))
		_bunks(up, r, out, steel)
		VetKit.weld(up)
	# the lock beside the door
	got.lock = _lock_panel(b, z)
	var mid := corner((b.room as Rect2i).position.x + (b.room as Rect2i).size.x * 0.5, (b.room as Rect2i).position.y + (b.room as Rect2i).size.y * 0.5, 2.1)
	got.light = lamp(mid, RED, 1.5, 6.4)
	return got


func _bunks(up: Node3D, r: Rect2i, out: Vector2i, steel: ColdRooms.Steel) -> void:
	var trim := steel.mat("trim")
	var pad := VetKit.worn(Color("4a5868"), 0.8, 0.25, 0.95, 0.0, 0.0)
	var wool := VetKit.worn(Color("7c8895"), 0.6, 0.3, 1.0, 0.0, 0.0)
	var mid := corner(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
	var back := Vector3(-out.x, 0, -out.y)
	var side := Vector3(back.z, 0, back.x).abs()
	var at := mid + back * (r.size.x * CELL * 0.5 - 0.44)
	var long := r.size.x * CELL - 0.5
	VetKit.box(up, side * long + back.abs() * 0.74 + Vector3(0, 0.07, 0), at + Vector3(0, 0.34, 0), trim)
	VetKit.box(up, side * (long - 0.06) + back.abs() * 0.70 + Vector3(0, 0.06, 0), at + Vector3(0, 0.40, 0), pad)
	for s: float in [-1.0, 1.0]:
		VetKit.box(up, side * 0.06 + back.abs() * 0.6 + Vector3(0, 0.32, 0), at + side * s * (long * 0.5 - 0.12) + Vector3(0, 0.16, 0), steel.mat("dark"))
	VetKit.box(up, side * 0.42 + back.abs() * 0.52 + Vector3(0, 0.08, 0), at + side * (long * 0.5 - 0.28) + Vector3(0, 0.47, 0), wool)
	# a bowl of soup inside the bars, a spoon laid straight across it
	var bowl := VetKit.worn(Color("aab4bd"), 1.0, 0.08, 0.35, 0.3, 0.0)
	for s: float in [-0.22, 0.12]:
		VetKit.lathe(up, [[0.0, 0.0], [0.05, 0.0], [0.10, 0.06], [0.11, 0.075], [0.10, 0.075], [0.0, 0.05]], bowl, mid - back * (r.size.x * CELL * 0.5 - 0.42) + side * (1.0 + s), 16)


## A box on the wall by the door with a lamp in it.
func _lock_panel(b: Dictionary, z: String) -> Node3D:
	var out := Vector3(b.out.x, 0, b.out.y)
	var side := Vector3(absf(out.z), 0, absf(out.x))
	var steel: ColdRooms.Steel = lot(b.door).steel
	var n := Node3D.new()
	v._scenery.add_child(n)
	n.position = v.cell_pos(b.door) + out * (CELL * 0.5) + side * (CELL * 0.5 + 0.34) + Vector3(0, 1.12, 0)
	n.rotation.y = atan2(out.x, out.z)
	VetKit.box(n, Vector3(0.42, 0.52, 0.12), Vector3(0, 0, 0.06), steel.mat("trim"))
	VetKit.box(n, Vector3(0.34, 0.42, 0.03), Vector3(0, 0, 0.13), steel.mat("dark"))
	for i in 9:
		VetKit.box(n, Vector3(0.055, 0.040, 0.014), Vector3((i % 3 - 1) * 0.075, 0.0 - (i / 3) * 0.060, 0.148), steel.mat("trim"))
	ColdRooms.quiet(VetKit.box(n, Vector3(0.27, 0.07, 0.012), Vector3(0, 0.13, 0.148), pane(z)))
	ColdRooms.quiet(VetKit.box(n, Vector3(0.40, 0.03, 0.10), Vector3(0, 0.275, 0.06), pane(z)))
	VetKit.weld(n)
	return n


## The crews of the 38th, two to a cell (three in the last one): one on the
## bunk, one on his feet. Nineteen in all.
func _people(_units: Array) -> void:
	const STANDS := ["walk/folded", "gest/weight_shift", "walk/hips", "unarmed_idle", "walk/chin", "gest/idle_sad", "walk/belt", "life/waiting", "gest/idle_neutral"]
	const ROLES := ["infantry", "heavy", "infantry", "ordnance", "medic", "infantry", "ordnance", "pilot", "infantry"]
	var k := 0
	for i in ColdMaps.BLOCKS.size():
		var b: Dictionary = ColdMaps.BLOCKS[i]
		var out := Vector3(b.out.x, 0, b.out.y)
		var side := Vector3(absf(out.z), 0, absf(out.x))
		for j in b.cells.size():
			var r: Rect2i = b.cells[j]
			var mid := corner(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
			var own := fposmod(k * 0.618, 1.0)
			var at := [[mid - out * 1.02 + side * lerpf(-0.75, 0.25, own), 0.0, "sitting_idle"],
				[mid + out * lerpf(0.35, 0.95, own) + side * lerpf(-0.9, 0.9, fposmod(own * 3.7, 1.0)), lerpf(-34.0, 34.0, fposmod(own * 5.3, 1.0)), STANDS[k % STANDS.size()]]]
			if i == 2 and j == 1:
				at.append([mid + out * 0.1 - side * 1.05, 70.0, "gest/idle_neutral"])
			for e in at:
				var cls: String = ROLES[k % ROLES.size()]
				var look := TrooperRig.look_for({"name": "Trooper", "rank": "private" if k % 6 else "corporal", "role": String(Classes.info(cls).role), "cls": cls, "reg": "38", "uid": 7100 + k * 37})
				var rig := LiveStage.dressed("crew%d" % k, look, false)
				v._scenery.add_child(rig)
				rig.position = e[0]
				rig.rotation.y = atan2(out.x, out.z) + deg_to_rad(e[1])
				rig.play_anim(e[2], 0.0, fposmod(k * 1.7, 5.0))
				for m in rig.find_children("*", "GeometryInstance3D", true, false):
					ColdRooms.quiet(m)
				_blocks[i].men.append({"rig": rig, "sits": e[2] == "sitting_idle", "yaw": atan2(out.x, out.z), "late": 0.9 + 0.55 * fposmod(k * 0.77, 1.0) * 2.0, "up": false})
				k += 1


## The bars are gone: up they get, one after another, and look at the way out.
func _crew_step(b: Dictionary, was: float) -> void:
	const FREE := ["gest/happy_hand", "gest/acknowledging", "gest/hard_nod", "life/stretch", "gest/nod", "gest/happy_hand2", "gest/idle_happy2"]
	for m: Dictionary in b.men:
		var rig: TrooperRig = m.rig
		var t := float(b.going) - float(m.late)
		if t < 0.0:
			continue
		rig.rotation.y = lerp_angle(rig.rotation.y, float(m.yaw), 0.05)
		if not m.up:
			m.up = true
			rig.play_anim("life/stand_up" if m.sits else String(FREE[(b.men as Array).find(m) % FREE.size()]), 0.35, 0.0)
		elif t >= 3.2 and was - float(m.late) < 3.2:
			rig.play_anim(["gest/idle_neutral", "gest/weight_shift", "gest/idle_happy2", "unarmed_idle"][(b.men as Array).find(m) % 4], 0.6)


func open_block(i: int) -> float:
	var b: Dictionary = _blocks[i]
	b.going = 0.0
	Sfx.play_at("hack_done", b.lock, -4.0, 0.0, 1.0, 0.0, -1.0)
	return 1.3


func _open_step(b: Dictionary, delta: float) -> void:
	if b.going < 0.0 or b.open >= 1.0 and b.going > 8.0:
		return
	var was := float(b.going)
	b.going += delta
	_crew_step(b, was)
	var white := smoothstep(0.10, 0.45, float(b.going))
	var col := Color(RED).lerp(ColdRooms.COLD, white)
	for m in [_panes[b.z], _panes["wash" + b.z]]:
		(m as ShaderMaterial).set_shader_parameter("glow", Vector3(col.r, col.g, col.b))
	(b.light as OmniLight3D).light_color = col
	for j in b.bars.size():
		var late: float = 0.35 + j * 0.22
		if was < late and b.going >= late:
			Sfx.play_at("field_door", b.bars[j], -6.0, 0.05, 0.75, 0.0, -2.0)
		(b.bars[j] as Node3D).position.y = 2.75 * ColdRooms.eased((float(b.going) - late) / 1.1)
	b.open = clampf((float(b.going) - 0.35) / 1.6, 0.0, 1.0)


# ================================================================ his voice

func _voices() -> void:
	for e in [[Vector2(5.5, 4.0), 0.0], [Vector2(12.0, 5.0), 0.0], [Vector2(20.5, 5.0), 0.0], [Vector2(17.6, 8.0), 0.0], [Vector2(12.0, 16.0), -1.0], [Vector2(25.0, 5.0), 0.0], [Vector2(18.0, 16.0), 0.0]]:
		if float(e[1]) < 0.0:
			continue
		var at := corner(e[0].x, e[0].y, 0.96)
		var steel: ColdRooms.Steel = lot(Vector2i(int(e[0].x), int(e[0].y))).steel
		var s := ColdRooms.speaker(v._scenery, at, 0.0, steel, 1.15)
		VetKit.weld(s.node, [])
		_speakers.append(s)


func speakers(on: bool) -> void:
	_talks = on


# ================================================================ Bulwark's guns, dust, papers

func _air() -> void:
	for e in [[4.0, 6.5], [7.0, 12.5], [5.0, 16.5], [12.0, 9.0], [12.0, 15.0], [18.0, 5.8], [16.0, 9.0], [21.5, 14.2], [18.0, 17.0], [25.0, 7.5], [25.5, 14.0]]:
		var at := corner(e[0], e[1], 3.4)
		_dust.append([at, ColdRooms.dust(v._scenery, at, Vector3(1.9, 0.1, 1.6), 16, 3.6, Color(0.62, 0.70, 0.82, 0.13)), ColdRooms.grit(v._scenery, at, Vector3(1.9, 0.3, 1.6), 26, 3.4)])
	_front = ShipKit.lamp(v._scenery, corner(29.0, 11.5, 3.2), WARM, 0.0, 15.0, false)


## `n` heavy ones against the front wall: a thump, the lamps dip, dust comes
## down. How long until it's quiet.
func guns(n: int) -> float:
	var t := 0.15
	for i in n:
		after(t, _hit.bind(rng.randf_range(0.55, 1.0) if i > 0 else 1.0))
		t += rng.randf_range(0.42, 0.75)
	return minf(1.1, t * 0.6)


func _hit(k: float) -> void:
	_boomed += 1
	Sfx.play("boom_far_1" if _boomed % 2 == 0 else "boom_far_2", -7.0 - (1.0 - k) * 4.0, 0.05, 0.9)
	if k > 0.9:
		Sfx.play("bay_rattle", -14.0, 0.05, 0.9, 0.12)
	v.fx.shake = maxf(v.fx.shake, 0.10 + 0.12 * k)
	_flash = maxf(_flash, k)
	_dip = maxf(_dip, 0.5 * k)
	_shiver = maxf(_shiver, 0.35 + 0.4 * k)
	for e in _dust:
		if rng.randf() < 0.35 + 0.35 * k:
			(e[1] as CPUParticles3D).restart()
			(e[2] as CPUParticles3D).restart()


# ================================================================ a frame

func _tick(delta: float) -> void:
	_beside_you()
	_dip = maxf(0.0, _dip - delta * 1.7)
	var burn := 1.0 - _dip * (0.40 + 0.30 * sin(_t * 53.0) * sin(_t * 21.0))
	for e in _lamps:
		(e[0] as Light3D).light_energy = float(e[1]) * burn
	_tube_glow.set_shader_parameter("power", 1.1 * burn)
	pane("").set_shader_parameter("power", 1.15 * burn)
	_flash = maxf(0.0, _flash - delta * 2.6)
	_front.light_energy = 3.0 * _flash
	_shiver = maxf(0.0, _shiver - delta * 0.5)
	_forms.set_shader_parameter("stir", clampf(0.05 + _shiver, 0.0, 1.0))
	for b in _blocks:
		_open_step(b, delta)
	for s in _speakers:
		s.on = move_toward(float(s.on), 1.0 if _talks else 0.0, delta / (0.06 if _talks else 0.35))
		var k := float(s.on) * (0.78 + 0.22 * sin(_t * 19.0) * sin(_t * 7.3 + 1.0))
		(s.lamp as ShaderMaterial).set_shader_parameter("power", 3.0 * k)
		(s.light as Light3D).light_energy = 1.7 * k


func _beside_you() -> void:
	var m = v.rules.mission if v.rules != null else null
	if not (m is ColdPrison) or m.you.is_empty() or not v._units.has(m.you.t.uid):
		return
	if _on_you == null:
		_on_you = ShipKit.lamp(v._scenery, Vector3.ZERO, Color("ffe9d2"), 3.6, 3.0, false)
		_on_you.light_specular = 0.1
	var n: Node3D = v._units[m.you.t.uid].node
	_on_you.visible = n.visible
	_on_you.position = n.position + Vector3(0.5, 1.9, 1.25)


func taken(_u: Dictionary) -> float:
	return 2.4
