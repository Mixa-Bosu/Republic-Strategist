class_name ColdView
extends Node3D
## What the two decks of the hunt for General Renn look like (ColdMaps has the
## plans, ColdFight the rules). What both have is in here: walls sliced off at
## breast height, their floor, the thin lines of light along them and what
## those give, the doors, the camera. ColdPrisonView and ColdShipView put into
## it what is only in one of them.
##
## The steel is the one the scenes in Cold Store Nine are made of (ColdRooms):
## it shows the lamp lines of the room it is in.
##
## The rules call set_doors(), slam(), guns(), open_block(), speakers() and
## taken(), and in the yard alarm(), post_off(), goes_open() and goes_in(); each
## says how long it takes.

const CELL := BattleView.CELL
const CUT := ShipDeck.CUT
const LOT := 8                      # tiles to a side of what is drawn as one
const SKIN := 0.15                  # how thick the two sheets of a wall are
const HERE := 2.6                   # metres: a door opens for whoever is this near
const RED := Color("ff4326")

## The light that falls from a line of lamps on the wall and floor below it:
## COLOR.a says how much.
const WASH := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow = vec3(0.81, 0.89, 1.0);
uniform float power = 1.0;
void fragment() { ALBEDO = glow * power * COLOR.a * COLOR.a; }
"
## Steel that ends at a height of its own: what goes up through the ceiling is
## gone from there on (bars, a door's upper half).
const SLICED := "
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col = vec3(0.4, 0.47, 0.55);
uniform float cut = 1.35;
uniform float rough = 0.3;
varying float y;
void vertex() { y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (y > cut) { discard; }
	ALBEDO = FRONT_FACING ? col : col * 0.25;
	METALLIC = 0.6;
	ROUGHNESS = rough;
	EMISSION = col * 0.10;
}
"

static var plain := false           # a test that nobody looks at: no picture

var v: BattleView
var d := {}
var which := ""
var rng := RandomNumberGenerator.new()
var doors: Array = []               # one for each of the rules' doors: {at, across, left, right, lamp, wash, open, want, ...}
var _lots := {}                     # Vector2i -> {node, steel}
var _lines: Array = []              # the lamp lines: [from, to, how bright, how thick]
var _panes := {}                    # zone -> what its lines are painted with
var _washes := {}                   # zone -> SurfaceTool, later its paint
var _lamps: Array = []              # [light, how bright]
var _dip := 0.0                     # the lamps, when something hits the building
var _t := 0.0
var _late: Array = []               # [seconds left, what then]
var _far := 400.0
var _split := 0
var _reach := 100.0
var _spec := 1.0
var _forms: ShaderMaterial
var _tube_glow: ShaderMaterial        # a thin lamp in a thing: a case, a tube, a pillar


static func build(view: BattleView, deck: Dictionary, grid: Array, units: Array) -> void:
	view._clear()
	view._world = "ship"
	view._planet = ""
	view.cols = grid.size()
	view.rows = grid[0].size()
	view._noise = null
	view._flat = Vector2(view.cols * CELL * 0.6, view.rows * CELL * 0.6)
	view._grid = grid
	view.lay_fx()
	view._scenery = Node3D.new()
	view.add_child(view._scenery)
	var me: ColdView = null
	match String(deck.cold):
		"coldstore":
			me = ColdPrisonView.new()
		"yard":
			me = ColdYardView.new()
		_:
			me = ColdShipView.new()
	if plain:
		me = ColdView.new()
	me.v = view
	me.d = deck
	me.which = String(deck.cold)
	view._scenery.add_child(me)
	view.cold = me
	me._build(units)


## The battle's camera and sun go back to what every other fight has
## (BattleView._clear).
func give_back() -> void:
	v.camera.far = _far
	v._sun.directional_shadow_mode = _split as DirectionalLight3D.ShadowMode
	v._sun.directional_shadow_max_distance = _reach
	v._sun.light_specular = _spec


# ================================================================ building it

func _build(units: Array) -> void:
	rng.seed = 9
	_far = v.camera.far
	_split = v._sun.directional_shadow_mode
	_reach = v._sun.directional_shadow_max_distance
	_spec = v._sun.light_specular
	v.camera.far = 220.0
	v._deck = {"doors": []}
	if plain:
		v._lay_solid()
		for u in units:
			v._add_unit(u)
		return
	_light()
	_shell()
	_dress()
	for k in _lots:
		VetKit.weld(_lots[k].node)      # (hundreds of plates and lines: a handful of meshes)
	_spare_shadows()
	v.goals = MissionView.new()
	v.goals.view = v
	v.goals.mission = v.rules.mission if v.rules != null else null
	v.add_child(v.goals)
	for e in doors:
		v._deck.doors.append({"top": e.left, "bottom": e.right})
		v._door_open.append(false)
	v._lay_solid()
	v._cut_soon()
	for e in doors:
		_leaves(e, false)
	for u in units:
		v._add_unit(u)
	for u in units:
		if v.fighter(u) != null:
			v.fighter(u).snap()
		if v._units[u.t.uid].rig is DroidRig:
			DroidWreck.cut(v._units[u.t.uid].rig)
	_people(units)
	v._flyby_timer = -1.0
	v._pan = Vector2(v.cols * CELL * 0.5 + 1.0, v.rows * CELL * 0.5 + 2.0)
	v._cam_yaw = 0.0
	_first_look()
	v._update_camera()
	v.camera.make_current()
	var near := v._cam_dist
	v._tw().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(func(far: float):
		v._cam_dist = far
		v._update_camera(), near + 12.0, near, 1.6)


## Its steel in other shades than the scenes have it: from up here, in this
## little light, their black is only black.
func _shades(col: Dictionary) -> void:
	for k in _lots:
		for kind in col:
			var c: Color = col[kind]
			(_lots[k].steel as ColdRooms.Steel).mat(kind).set_shader_parameter("col", Vector3(c.r, c.g, c.b))


## Edges, frames and rails throw no shadow of their own: what they are on does.
## (Every mesh that does is drawn once more, or twice.)
func _spare_shadows() -> void:
	var thin := {}
	for k in _lots:
		thin[(_lots[k].steel as ColdRooms.Steel).mat("trim")] = true
	for m: MeshInstance3D in v._scenery.find_children("*", "MeshInstance3D", true, false):
		if thin.has(m.material_override):
			ColdRooms.quiet(m)


# What is different in each of the two.

func _light() -> void:
	pass


func _dress() -> void:
	pass


func _people(_units: Array) -> void:
	pass


func _first_look() -> void:
	v._cam_target = v.cell_pos(d.exits[0])
	v._cam_pitch = 56.0
	v._cam_dist = 25.0


## The lines of light along the walls of one room have one paint, so that they
## can change together: which room a tile is in ("" none of them: the house).
func zone(_c: Vector2i) -> String:
	return ""


## Does one stretch of wall end between these two tiles, though it goes on?
func _breaks(_a: Vector2i, _b: Vector2i) -> bool:
	return false


## Has the wall over this tile a line of light, on the side `n`?
func _line_on(_c: Vector2i, _n: Vector2i) -> bool:
	return true


func char_at(c: Vector2i) -> String:
	return ColdMaps.at(which, c)


func is_wall(c: Vector2i) -> bool:
	return "#A".contains(char_at(c))


func is_door(c: Vector2i) -> bool:
	return "Dd123".contains(char_at(c))


## The back left corner of a tile, in metres.
func corner(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3((x - v.cols * 0.5) * CELL, h, (y - v.rows * 0.5) * CELL)


func lot(c: Vector2i) -> Dictionary:
	var k := Vector2i(floori(c.x / float(LOT)), floori(c.y / float(LOT)))
	if not _lots.has(k):
		var n := Node3D.new()
		v._scenery.add_child(n)
		_lots[k] = {"node": n, "steel": _steel(), "at": k}
	return _lots[k]


func _steel() -> ColdRooms.Steel:
	return ColdRooms.Steel.new()


## Things that never move, put together in a few meshes.
func chunk(at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	v._scenery.add_child(n)
	n.position = at
	return n


func pane(z: String) -> ShaderMaterial:
	if not _panes.has(z):
		_panes[z] = _glass(ColdRooms.COLD, 1.15)
	return _panes[z]


## What a lamp is painted with, and the light it throws on the wall.
func _glass(col: Color, power: float) -> ShaderMaterial:
	return ColdRooms.pane(col, power)


func _wash_paint() -> ShaderMaterial:
	return CineKit.shader_mat(WASH, {})


func _wash_of(z: String) -> SurfaceTool:
	if not _washes.has(z):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_washes[z] = st
	return _washes[z]


## Four corners, each with how much light is there.
static func _pour(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, e: Vector3, ka: float, kb: float) -> void:
	for p in [[a, ka], [b, ka], [c, kb], [a, ka], [c, kb], [e, kb]]:
		st.set_color(Color(1, 1, 1, p[1]))
		st.add_vertex(p[0])


# ================================================================ walls and floors

const SIDES := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]

## The floor, and every wall that has a floor beside it.
func _shell() -> void:
	var cols := v.cols
	var rows := v.rows
	# the lines first: all the steel shows them
	var runs := []
	for n: Vector2i in SIDES:
		var along := Vector2i(absi(n.y), absi(n.x))
		for i in (rows if n.x == 0 else cols):
			var from := -1
			var span := cols if n.x == 0 else rows
			for j in span + 1:
				var c := along * j + (Vector2i(0, i) if n.x == 0 else Vector2i(i, 0))
				var bare: bool = j < span and is_wall(c) and not is_wall(c + n) and _drawn(c + n)
				var kind := ("j" if is_door(c + n) else ("l" + zone(c + n) if _line_on(c, n) else "n")) if bare else ""
				var before := along * (j - 1) + (Vector2i(0, i) if n.x == 0 else Vector2i(i, 0))
				var last := ("j" if is_door(before + n) else ("l" + zone(before + n) if _line_on(before, n) else "n")) if from >= 0 else ""
				if from >= 0 and (kind != last or j % LOT == 0 or _breaks(before, c)):
					runs.append({"n": n, "along": along, "a": along * from + (Vector2i(0, i) if n.x == 0 else Vector2i(i, 0)), "b": before, "kind": last})
					from = -1
				if bare and from < 0:
					from = j
	for r in runs:
		_measure(r)
	for x in cols:
		for y in rows:
			lot(Vector2i(x, y))
	for k in _lots:
		_give_lines(_lots[k])
	for r in runs:
		_wall_side(r)
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			if is_wall(c) and _near_floor(c) and (x == 0 or x % LOT == 0 or not (is_wall(c + Vector2i.LEFT) and _near_floor(c + Vector2i.LEFT)) or _breaks(c + Vector2i.LEFT, c)):
				var to := x
				while to + 1 < cols and (to + 1) % LOT != 0 and is_wall(Vector2i(to + 1, y)) and _near_floor(Vector2i(to + 1, y)) and not _breaks(Vector2i(to, y), Vector2i(to + 1, y)):
					to += 1
				_core(c, to - x + 1)
	_floors()
	for i in d.doors.size():
		doors.append(_door(i, d.doors[i]))
	for z in _washes:
		_panes["wash" + z] = _wash_paint()
		var m := MeshInstance3D.new()
		m.mesh = (_washes[z] as SurfaceTool).commit()
		m.material_override = _panes["wash" + z]
		m.sorting_offset = -6.0
		m.set_meta("aim_skip", true)
		ColdRooms.quiet(m)
		v._scenery.add_child(m)


## Is there anything there at all? (Beyond the ship's hull there's space.)
func _drawn(c: Vector2i) -> bool:
	return char_at(c) != " "


func _near_floor(c: Vector2i) -> bool:
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var o := c + Vector2i(x, y)
			if not is_wall(o) and _drawn(o):
				return true
	return false


## Where a stretch of wall begins and ends in metres: into the corner of a
## room both of its walls go on by as much as they are thick.
func _measure(r: Dictionary) -> void:
	var n: Vector2i = r.n
	var a: Vector2i = r.a
	var b: Vector2i = r.b
	var al: Vector2i = r.along
	var ea := SKIN if is_wall(a - al + n) else 0.0
	var eb := SKIN if is_wall(b + al + n) else 0.0
	var p := corner(a.x + maxi(n.x, 0), a.y + maxi(n.y, 0))
	var q := corner(b.x + maxi(n.x, 0) + al.x, b.y + maxi(n.y, 0) + al.y)
	var way := Vector3(al.x, 0, al.y)
	r.p = p - way * ea
	r.q = q + way * eb
	r.out = Vector3(n.x, 0, n.y)
	if String(r.kind).begins_with("l"):
		_lines.append([p + r.out * 0.02 + Vector3(0, CUT - 0.03, 0), q + r.out * 0.02 + Vector3(0, CUT - 0.03, 0), 0.75, 0.03])


## The lines that a lot's steel can show: those nearest to it.
func _near_lines(l: Dictionary) -> Array:
	var mid := corner((l.at.x + 0.5) * LOT, (l.at.y + 0.5) * LOT)
	var got := _lines.duplicate()
	var dist := func(e: Array) -> float:
		var q := Geometry3D.get_closest_point_to_segment(mid, e[0], e[1])
		return Vector2(q.x - mid.x, q.z - mid.z).length() - 0.12 * (e[0] as Vector3).distance_to(e[1])
	got.sort_custom(func(p, q): return dist.call(p) < dist.call(q))
	return got.slice(0, 12)


func _give_lines(l: Dictionary) -> void:
	for e in _near_lines(l):
		l.steel.line(e[0], e[1], e[2], e[3])


func _box(up: Node3D, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return VetKit.box(up, (b - a).abs(), (a + b) * 0.5, mat)


## One side of a wall: its sheet of steel, the bright edge where it is cut,
## a skirting, and the line of light.
func _wall_side(r: Dictionary) -> void:
	var l := lot(r.a)
	var up: Node3D = l.node
	var steel: ColdRooms.Steel = l.steel
	var n: Vector3 = r.out
	var way: Vector3 = (r.q - r.p).normalized()
	_box(up, r.p, r.q - n * SKIN + Vector3(0, CUT - 0.014, 0), steel.mat("wall"))
	ColdRooms.quiet(_box(up, r.p + Vector3(0, CUT - 0.014, 0), r.q - n * SKIN + Vector3(0, CUT, 0), steel.mat("trim")))
	if r.kind == "j":
		return
	ColdRooms.quiet(_box(up, r.p, r.q + n * 0.028 + Vector3(0, 0.10, 0), steel.mat("dark")))
	if not String(r.kind).begins_with("l"):
		return
	var z := String(r.kind).substr(1)
	# (Short of the corners, where the next one begins.)
	var a: Vector3 = r.p + way * 0.10
	var b: Vector3 = r.q - way * 0.10
	ColdRooms.quiet(_box(up, a - n * 0.008 + Vector3(0, CUT - 0.045, 0), b + n * 0.016 + Vector3(0, CUT + 0.004, 0), pane(z)))
	var st := _wash_of(z)
	var h := Vector3(0, CUT - 0.05, 0)
	var o := n * 0.008
	_pour(st, a + h + o, b + h + o, b + o + Vector3(0, 0.1, 0), a + o + Vector3(0, 0.1, 0), 0.34, 0.12)
	_pour(st, a + o + Vector3(0, 0.012, 0), b + o + Vector3(0, 0.012, 0), b + n * 1.5 + Vector3(0, 0.012, 0), a + n * 1.5 + Vector3(0, 0.012, 0), 0.30, 0.0)


## What is between the two sheets: black, with the ribs in it.
func _core(c: Vector2i, n: int) -> void:
	var l := lot(c)
	var up: Node3D = l.node
	var a := corner(c.x, c.y)
	var b := corner(c.x + n, c.y + 1, CUT - 0.10)
	VetKit.box(up, b - a - Vector3(0.02, 0, 0.02), (a + b) * 0.5, l.steel.mat("dark"))
	for i in n * 2:
		var x := a.x + (i + 0.5) * CELL * 0.5
		ColdRooms.quiet(VetKit.box(up, Vector3(0.05, 0.03, CELL), Vector3(x, CUT - 0.09, a.z + CELL * 0.5), l.steel.mat("wall")))


func _floors() -> void:
	var made := {}
	for x in v.cols:
		for y in v.rows:
			var c := Vector2i(x, y)
			if not _drawn(c) or is_wall(c) and not _near_floor(c):
				continue
			var k := Vector2i(x / LOT, y / LOT)
			if not made.has(k):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				made[k] = st
			var a := corner(x, y)
			var b := corner(x + 1, y + 1)
			for p in [a, Vector3(b.x, 0, a.z), b, a, b, Vector3(a.x, 0, b.z)]:
				(made[k] as SurfaceTool).set_normal(Vector3.UP)
				(made[k] as SurfaceTool).add_vertex(p)
	for k in made:
		var m := MeshInstance3D.new()
		m.mesh = (made[k] as SurfaceTool).commit()
		var mat: ShaderMaterial = (_lots[k].steel as ColdRooms.Steel).mat("floor")
		_floor_paint(mat)
		m.material_override = mat
		m.set_meta("ground", true)
		ColdRooms.quiet(m)
		v._scenery.add_child(m)


## Its plates are the tiles they walk on.
func _floor_paint(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("plate", Vector2(CELL, CELL))
	mat.set_shader_parameter("shift", Vector2(fposmod(v.cols * CELL * 0.5, CELL), fposmod(v.rows * CELL * 0.5, CELL)))


# ================================================================ what stands about in both

## Cases as they come in: shut, squared up, a form on each.
func _case(n: Node3D, steel: ColdRooms.Steel, kind: int) -> void:
	var trim := steel.mat("trim")
	var door := steel.mat("door")
	var dark := steel.mat("dark")
	var papers := []
	var one := func(at: Vector3, size: Vector3) -> void:
		VetKit.box(n, size - Vector3(0.04, 0.10, 0.04), at + Vector3(0, size.y * 0.5, 0), door)
		VetKit.box(n, Vector3(size.x, 0.06, size.z), at + Vector3(0, 0.05, 0), dark)
		VetKit.box(n, Vector3(size.x, 0.07, size.z), at + Vector3(0, size.y - 0.045, 0), trim)
		VetKit.box(n, Vector3(size.x - 0.24, 0.02, size.z - 0.24), at + Vector3(0, size.y - 0.004, 0), dark)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				VetKit.box(n, Vector3(0.07, size.y - 0.04, 0.07), at + Vector3(x * (size.x * 0.5 - 0.03), size.y * 0.5, z * (size.z * 0.5 - 0.03)), trim)
			VetKit.box(n, Vector3(0.12, 0.13, 0.03), at + Vector3(x * size.x * 0.26, size.y - 0.15, size.z * 0.5 + 0.004), trim)
		ColdRooms.quiet(VetKit.box(n, Vector3(0.12, 0.018, 0.012), at + Vector3(size.x * 0.5 - 0.20, 0.17, size.z * 0.5 - 0.012), _tube_glow))
		papers.append([Transform3D(Basis.IDENTITY, at + Vector3(-size.x * 0.10, size.y * 0.60, size.z * 0.5 + 0.012)), papers.size() + kind, 0.72])
	match kind:
		0:
			one.call(Vector3.ZERO, Vector3(1.36, 0.98, 1.10))
		1:
			one.call(Vector3(0, 0, 0), Vector3(1.40, 0.56, 1.16))
			one.call(Vector3(-0.24, 0.56, -0.06), Vector3(0.84, 0.50, 0.92))
		_:
			one.call(Vector3(-0.38, 0, 0), Vector3(0.68, 1.04, 1.06))
			one.call(Vector3(0.38, 0, 0), Vector3(0.68, 0.74, 1.06))
	VetKit.weld(n)
	ColdRooms.forms(n, papers, _forms, ColdRooms.FORM * 0.9)


## Where whoever watches the stairs has his papers. General Renn's hand is on
## it all the same: everything lies straight.
func _desk(n: Node3D, steel: ColdRooms.Steel) -> void:
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	VetKit.box(n, Vector3(1.0, 0.05, 1.56), Vector3(0, 0.98, 0), steel.mat("desk"))
	VetKit.box(n, Vector3(0.86, 0.95, 1.40), Vector3(0, 0.48, 0), steel.mat("door"))
	VetKit.box(n, Vector3(1.02, 0.04, 1.58), Vector3(0, 0.945, 0), trim)
	VetKit.box(n, Vector3(0.90, 0.08, 1.44), Vector3(0, 0.04, 0), dark)
	VetKit.box(n, Vector3(0.10, 0.36, 0.62), Vector3(-0.22, 1.20, -0.36), dark, Vector3(0, 0, 14))
	ColdRooms.quiet(VetKit.box(n, Vector3(0.012, 0.29, 0.54), Vector3(-0.162, 1.215, -0.36), ColdRooms.pane(Color("9fc4ff"), 1.3), Vector3(0, 0, 14)))
	ColdRooms.stamp(n, Vector3(0.16, 1.005, 0.12), steel)
	ColdRooms.pen(n, Vector3(0.05, 1.012, 0.36), 90.0)
	var white := VetKit.worn(Color("c3c8c8"), 1.0, 0.1, 0.9, 0.0, 0.0)
	VetKit.box(n, Vector3(0.24, 0.07, 0.32), Vector3(0.20, 1.04, 0.52), white)
	VetKit.weld(n)


## A word that lies on something, to be read from where you are.
func _flat(text: String, at: Vector3, px: float, col: Color, size := 96) -> Label3D:
	var l := VetKit.words(v._scenery, text, at, 0, px, col, size, 1.0)
	l.rotation_degrees = Vector3(-90, 0, 0)
	return l


# ================================================================ doors

## Two leaves in the middle of the wall that go into it left and right, a
## frame, and a lamp on each side that says whether he has shut it.
func _door(i: int, e: Dictionary) -> Dictionary:
	var c: Vector2i = e.cell
	var l := lot(c)
	var steel: ColdRooms.Steel = l.steel
	var n := Node3D.new()
	v._scenery.add_child(n)
	n.position = v.cell_pos(c)
	# (Its own x is along the wall it is in.)
	var across: bool = Vector2i(e.out).x != 0
	n.rotation_degrees.y = 90.0 if across else 0.0
	var trim := steel.mat("trim")
	var frame := Node3D.new()
	n.add_child(frame)
	var half := CELL * 0.5
	for s: float in [-1.0, 1.0]:
		VetKit.box(frame, Vector3(0.10, CUT + 0.03, CELL + 0.10), Vector3(s * (half - 0.05), (CUT + 0.03) * 0.5, 0), trim)
		VetKit.box(frame, Vector3(0.16, CUT + 0.05, 0.12), Vector3(s * (half - 0.04), (CUT + 0.05) * 0.5, half + 0.02), trim)
		VetKit.box(frame, Vector3(0.16, CUT + 0.05, 0.12), Vector3(s * (half - 0.04), (CUT + 0.05) * 0.5, -half - 0.02), trim)
	# the sill
	VetKit.box(frame, Vector3(CELL - 0.2, 0.012, 0.42), Vector3(0, 0.006, 0), steel.mat("dark"))
	for s: float in [-1.0, 1.0]:
		ColdRooms.quiet(VetKit.box(frame, Vector3(CELL - 0.2, 0.014, 0.05), Vector3(0, 0.008, s * 0.23), trim))
	VetKit.weld(frame)
	var got := {"i": i, "cell": c, "kind": String(e.kind), "node": n, "at": n.position, "across": across, "open": 0.0, "want": 0.0, "speed": 3.4, "due": -1.0, "slam": -1.0, "locked": false}
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		n.add_child(leaf)
		var w := half - 0.10
		VetKit.box(leaf, Vector3(w, CUT - 0.05, 0.17), Vector3(s * w * 0.5, (CUT - 0.05) * 0.5, 0), steel.mat("door"))
		VetKit.box(leaf, Vector3(w, 0.02, 0.17), Vector3(s * w * 0.5, CUT - 0.04, 0), trim)
		for z: float in [-1.0, 1.0]:
			VetKit.box(leaf, Vector3(0.07, CUT - 0.08, 0.02), Vector3(s * 0.045, (CUT - 0.05) * 0.5, z * 0.094), trim)
			VetKit.box(leaf, Vector3(w - 0.18, 0.08, 0.02), Vector3(s * (w * 0.5 + 0.03), 0.34, z * 0.094), trim)
			VetKit.box(leaf, Vector3(w - 0.18, 0.08, 0.02), Vector3(s * (w * 0.5 + 0.03), 0.98, z * 0.094), trim)
		VetKit.weld(leaf)
		got["left" if s < 0.0 else "right"] = leaf
	got.lamp = ColdRooms.pane(ColdRooms.COLD, 1.5)
	var lamps := Node3D.new()
	n.add_child(lamps)
	for s: float in [-1.0, 1.0]:
		# (on top of the cut wall beside the doorway, and on the sill)
		VetKit.box(lamps, Vector3(0.055, 0.03, CELL - 0.26), Vector3(s * (half + 0.10), CUT + 0.006, 0), got.lamp)
		for z: float in [-1.0, 1.0]:
			VetKit.box(lamps, Vector3(0.05, 0.62, 0.02), Vector3(s * (half - 0.04), 0.86, z * (half + 0.085)), got.lamp)
	for m in lamps.get_children():
		ColdRooms.quiet(m)
	VetKit.weld(lamps)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-1.0, 1.0]:
		var o := Vector3(0, 0.016, z * (half + 0.04))
		var w := half - 0.02
		_pour(st, o + Vector3(-w, 0, 0), o + Vector3(w, 0, 0), o + Vector3(w + 0.5, 0, z * 1.5), o + Vector3(-w - 0.5, 0, z * 1.5), 0.42, 0.0)
	_pour(st, Vector3(-half, 0.016, -half), Vector3(half, 0.016, -half), Vector3(half, 0.016, half), Vector3(-half, 0.016, half), 0.30, 0.30)
	var w_ := MeshInstance3D.new()
	w_.mesh = st.commit()
	got.wash = CineKit.shader_mat(WASH, {"power": 0.6})
	w_.material_override = got.wash
	w_.sorting_offset = -5.0
	ColdRooms.quiet(w_)
	n.add_child(w_)
	return got


## Which are locked now is in the rules. When they open is seen here: for
## whoever comes near enough (on his way too, not only where he ends up).
func set_doors(_open: Array) -> void:
	var b: Node = v.rules
	if b == null or doors.is_empty():
		return
	for i in mini(b.doors.size(), doors.size()):
		var e: Dictionary = doors[i]
		var state := String(b.doors[i].state)
		if state == "locked" and not e.locked and float(e.due) < 0.0 and float(e.slam) < 0.0:
			_lock(e)
		elif state != "locked" and e.locked:
			e.locked = false
			_leaves(e, float(e.want) > 0.5)
			_paint_door(e, ColdRooms.COLD)


func _lock(e: Dictionary) -> void:
	e.locked = true
	_paint_door(e, RED)


func _paint_door(e: Dictionary, col: Color) -> void:
	for m in [e.lamp, e.wash]:
		(m as ShaderMaterial).set_shader_parameter("glow", Vector3(col.r, col.g, col.b))
	(e.lamp as ShaderMaterial).set_shader_parameter("power", 2.2 if col == RED else 1.5)
	(e.wash as ShaderMaterial).set_shader_parameter("power", 0.9 if col == RED else 0.6)


## It opens for him as he comes, and shuts in his face, `t` seconds from now.
func slam(i: int, t: float) -> float:
	var e: Dictionary = doors[i]
	e.due = maxf(0.0, t - 0.55)
	e.slam = maxf(0.42, t + 0.10)
	return e.slam - t + 0.7


func _door_step(e: Dictionary, delta: float) -> void:
	if e.due >= 0.0:
		e.due -= delta
		if e.due < 0.0:
			_goes(e, 1.0, 3.2)
	if e.slam >= 0.0:
		e.slam -= delta
		if e.slam < 0.0:
			_shuts(e)
	elif e.due < 0.0 and not e.locked:
		var state := String(v.rules.doors[e.i].state) if v.rules != null and e.i < v.rules.doors.size() else "auto"
		_goes(e, 1.0 if state == "open" or e.has("held") or _somebody(e) or _aimed_through(e) else 0.0, 3.4)
	var was := float(e.open)
	if was != float(e.want):
		e.open = move_toward(was, float(e.want), delta * float(e.speed))
		var k := float(e.open)
		k = k * k * (3.0 - 2.0 * k) if float(e.speed) < 6.0 else k
		var far := CELL * 0.5 - 0.10
		(e.left as Node3D).position.x = -k * far
		(e.right as Node3D).position.x = k * far
		if e.want == 0.0 and e.open == 0.0 and float(e.speed) >= 6.0:
			_thud(e)


## Is anybody on his feet near this door?
func _somebody(e: Dictionary) -> bool:
	if v.rules == null:
		return false
	for u in v.rules.units:
		if int(u.hp) <= 0 or not v._units.has(u.t.uid):
			continue
		var n: Node3D = v._units[u.t.uid].node
		if n.visible and Vector2(n.position.x - e.at.x, n.position.z - e.at.z).length() < HERE:
			return true
	return false


## Is somebody aiming at somebody through it? (The leaves of a low door are not
## in the way of that.)
func _aimed_through(_e: Dictionary) -> bool:
	return false


## Do bolts, and what droids lose, go through where its leaves are?
func _leaves(e: Dictionary, open: bool) -> void:
	v.solid.let_through(e.left, open)
	v.solid.let_through(e.right, open)


func _goes(e: Dictionary, to: float, speed: float) -> void:
	if float(e.want) == to:
		return
	e.want = to
	e.speed = speed
	_leaves(e, to > 0.5)
	Sfx.play_at("field_door", e.node, -6.0 if to > 0.5 else -10.0, 0.03, 1.0 if to > 0.5 else 0.9, 0.0, -2.0)


func _shuts(e: Dictionary) -> void:
	e.want = 0.0
	e.speed = 9.0
	e.open = maxf(float(e.open), 0.2)
	_lock(e)
	_leaves(e, false)


## The two leaves meet.
func _thud(e: Dictionary) -> void:
	e.speed = 3.4
	Sfx.play_at("door_ram_1" if rng.randf() < 0.5 else "door_ram_2", e.node, -4.0, 0.03, 0.9, 0.0, -2.0)
	Sfx.play_at("door_close", e.node, -4.0, 0.03, 0.8, 0.0, -2.0)
	v.fx.shake = maxf(v.fx.shake, 0.16)
	v.fx.puff(e.at + Vector3(0, 0.15, 0), 9, Color(0.55, 0.62, 0.72, 0.20), 0.45, 0.5, 0.9)
	v.fx.sparks(e.at + Vector3(0, 0.9, 0), Vector3(1, 0.2, 0) if e.across else Vector3(0, 0.2, 1), 7, Color("ffd9a8"), 0.6)


# ================================================================ what the rules call

func speakers(_on: bool) -> void:
	pass


func guns(_n: int) -> float:
	return 0.0


func open_block(_i: int) -> float:
	return 0.0


func taken(_u: Dictionary) -> float:
	return 2.4


func alarm(_i: int) -> float:
	return 0.0


func post_off(_i: int) -> float:
	return 0.0


func goes_open() -> float:
	return 0.0


func goes_in(_u: Dictionary, _t: float) -> float:
	return 0.0


## The camera goes there by itself, this steep and this near.
func glide(to: Vector3, pitch: float, far: float, secs: float) -> void:
	var a: Vector3 = v._cam_target
	var p: float = v._cam_pitch
	var d0: float = v._cam_dist
	v._tw().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).tween_method(func(k: float):
		v._cam_target = a.lerp(to, k)
		v._cam_pitch = lerpf(p, pitch, k)
		v._cam_dist = lerpf(d0, far, k)
		v._update_camera(), 0.0, 1.0, secs)


# ================================================================ a frame

## Something, `t` seconds from now.
func after(t: float, what: Callable) -> void:
	_late.append([t, what])


func lamp(at: Vector3, col: Color, power: float, reach: float) -> OmniLight3D:
	var l := ShipKit.lamp(v._scenery, at, col, power, reach, false)
	_lamps.append([l, power])
	return l


func _process(delta: float) -> void:
	if plain or not v.visible:
		return
	_t += delta
	for e in _late.duplicate():
		e[0] -= delta
		if e[0] <= 0.0:
			_late.erase(e)
			(e[1] as Callable).call()
	for e in doors:
		_door_step(e, delta)
	_tick(delta)


func _tick(_delta: float) -> void:
	pass
