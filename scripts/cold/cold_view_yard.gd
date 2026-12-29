class_name ColdYardView
extends ColdView
## The yard behind Cold Store Nine while the alarm posts in it are switched off:
## the same yard the scene after the fight plays in (ColdLandYard), drawn a
## little smaller so that two of its metres are one tile, and as it was before
## anybody fired at it. The loading door is shut, nothing burns.
##
## You look into it from above and from outside, so each side of it (the store
## in the north, a wall in the west, the east and the south) goes down into the
## ground while the camera is on its far side, and leaves its foot standing.

const K := CELL * 0.5                    # its metres to those of the battlefield
const FACE := ColdLandYard.FACE
const SIDE := ColdLandYardWalls.SIDE
const SOUTH := ColdLandYardWalls.SOUTH
const DOOR := ColdLandYardWalls.DOOR
const MID := Vector2(0.0, -2.0)
const DOWN := {"n": 48.0, "s": 24.0, "w": 34.0, "e": 34.0}      # how far each side goes down: as high as it is
const FOLDS := 0.42                      # seconds that takes
const ALARM := Color("ff3a22")
const OPENS := 0.75
const PALER := {"wall": 2.2, "trim": 1.9, "deep": 1.6, "gate": 1.8, "pipe": 1.5, "iron": 1.8, "frost": 1.2}
## What stands on the tiles of ColdMaps' yard where the scene has none of it: they
## bring everything in before the guns open up. [what, degrees]
const LOADS := {
	Vector2i(20, 2): ["drums", 12.0], Vector2i(14, 3): ["case", 90.0], Vector2i(20, 5): ["case", 4.0], Vector2i(16, 7): ["flasks", 0.0],
	Vector2i(13, 9): ["case", -6.0], Vector2i(21, 9): ["genny", 80.0], Vector2i(18, 11): ["case", 86.0], Vector2i(5, 12): ["drums", 90.0],
	Vector2i(10, 12): ["flasks", 90.0], Vector2i(14, 13): ["flasks", 3.0], Vector2i(17, 13): ["tube", 78.0], Vector2i(11, 15): ["tube", 90.0],
	Vector2i(19, 15): ["case", 0.0], Vector2i(17, 17): ["drums", 3.0], Vector2i(22, 17): ["tube", 4.0], Vector2i(14, 18): ["genny", -12.0],
	Vector2i(17, 20): ["tube", 96.0], Vector2i(20, 21): ["flasks", 90.0], Vector2i(15, 22): ["case", 8.0], Vector2i(25, 22): ["case", 90.0],
	Vector2i(12, 25): ["tube", 90.0], Vector2i(18, 25): ["drums", -4.0],
}
const POOL := 3.6                        # metres of red ground round an alarm post

## One side of the yard: what is built there and what shines on it.
class Flank extends RefCounted:
	var node: Node3D
	var shine: Shine
	var up := 1.0

## Its lamps and windows. The wire is said once and drawn with its own side.
class Shine extends ColdLandYardLights:
	var wires: Array = []
	func wire(a: Vector3, b: Vector3, high := 1.5) -> void:
		wires.append([a, b, high])
	func search(_at: Vector3, _mid: float, _side: float, _high: float, _secs: float, _from: float, _long := 95.0, _power := 0.085) -> void:
		pass
	func strung() -> void:
		for w in wires:
			super.wire(w[0], w[1], w[2])
		wires = []

var place: ColdLand
var _sides := {}                         # n, s, w, e, and far: all that is beyond them
var _ground: Shine                       # what lies on the ground or stands in the yard
var _warn: Flank                          # lamps that turn once the alarm is raised
var _slats: Array = []                  # the loading door's two
var _passage: SpotLight3D
var _inside: OmniLight3D
var _spill: ShaderMaterial
var _open := 0.0
var _want := 0.0
var _posts: Array = []                   # for each alarm: {lens, led, light, on, want, spin}
var _raised := -1
var _eye := Vector3.INF
var _next_boom := 1.5
var _flash := 0.0


func _build(units: Array) -> void:
	super(units)
	for u in units:
		if u.has("face") and v.fighter(u) != null:
			var f := v.fighter(u)
			f.face(PI * 0.5 - float(u.face))
			f.node.rotation.y = f.stance.yaw
			f._yaw = f.stance.yaw
	if v.rules != null and v.rules.mission is ColdAlarms:
		after(0.6, v.rules.mission.first_words)


# ================================================================ sky and light

func _light() -> void:
	place = ColdLand.new()
	place.scale = Vector3.ONE * K
	place.set_meta("ground", true)       # (what stops a man or a bolt is laid by hand: _solid)
	v._scenery.add_child(place)
	place.sun.visible = false
	place.night(0.40)
	var env := place.env
	env.ambient_light_color = Color("929cbc")
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED      # (from up here the sky in the puddles is only white blots)
	env.tonemap_exposure = 1.75
	env.fog_density = 0.0022
	env.glow_intensity = 0.6
	env.adjustment_saturation = 0.92
	v.camera.environment = env
	v._sun.light_color = Color("aab4ff")
	v._sun.light_energy = 1.05
	v._sun.light_specular = 0.0
	v._sun.rotation_degrees = Vector3(-50, 156, 0)
	v._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	v._sun.directional_shadow_max_distance = 48.0
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("a6b6e6")
	fill.light_energy = 0.60
	fill.light_specular = 0.0
	fill.rotation_degrees = Vector3(-42, -16, 0)
	add_child(fill)
	# The lamps on their masts, and the ones over the gate and the machines.
	for e in [[Vector3(-12.9, 9.1, 5.8), Vector3(-2.0, 0.0, 1.0), 7.0, 46.0, 28.0], [Vector3(-13.5, 9.1, 6.1), Vector3(-22.0, 0.0, 10.5), 6.5, 50.0, 25.0],
			[Vector3(-13.7, 10.7, -15.0), Vector3(-20.5, 0.0, -21.0), 9.0, 60.0, 30.0], [Vector3(13.6, 8.7, -6.4), Vector3(21.0, 0.0, -18.0), 9.0, 52.0, 32.0],
			[Vector3(13.7, 9.0, 17.0), Vector3(22.5, 0.0, 10.0), 8.0, 62.0, 26.0], [Vector3(0.0, 8.3, 29.0), Vector3(0.0, 0.0, 21.0), 6.0, 58.0, 24.0],
			[Vector3(0.0, 6.4, FACE + 1.8), Vector3(0.0, 0.0, FACE + 7.0), 5.0, 62.0, 18.0]]:
		ShipKit.spot(v._scenery, e[0] * K, e[1] * K, Color("c4d6ff"), e[2], e[3], float(e[4]) * K, false).light_specular = 0.05


# ================================================================ the yard

func _shell() -> void:
	_ground = Shine.new(place)
	var things := ColdLandYardThings.new(place, _ground)
	for f: Callable in [things._ground, things._tubes, things._crane, things._cold_tanks, things._racks, things._hauler, things._power, things._stores, things._masts]:
		f.call()
	_loads(things)
	var none := PackedVector4Array()
	none.resize(14)
	things.floor_mat.set_shader_parameter("burn", none)
	things.floor_mat.set_shader_parameter("col", Vector3(0.150, 0.163, 0.192))
	_alarm_posts()
	ColdLandYardKit.one_shadow(place, MID)
	ColdLandYardKit.melt(place, MID)
	_walls()
	_around()
	_loading_door()
	_ground.done()
	_paler()
	for k: String in _sides:
		var s: Flank = _sides[k]
		for m: GeometryInstance3D in s.node.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in v.cols:
		for r in v.rows:
			if ColdMaps.LOW.contains(char_at(Vector2i(c, r))):
				v._cover[Vector2i(c, r)] = place


## LOADS, each a tile wide: tubes on trolleys, cases, flasks of coolant on a
## pallet, drums, a generator.
func _loads(things: ColdLandYardThings) -> void:
	var k := ColdLandYardKit.new()
	var here := Node3D.new()
	place.add_child(here)
	var lying := []
	for c: Vector2i in LOADS:
		var at := Vector3(c.x - v.cols * 0.5 + 0.5, 0, c.y - v.rows * 0.5 + 0.5) * 2.0
		var turn := Basis(Vector3.UP, deg_to_rad(float(LOADS[c][1])))
		var on := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
		var rot := Vector3(0, float(LOADS[c][1]), 0)
		match String(LOADS[c][0]):
			"tube":
				k.box(things.trim, Vector3(1.82, 0.09, 0.94), on.call(0, 0.40, 0), rot)
				for x: float in [-0.72, 0.72]:
					k.box(things.deep, Vector3(0.16, 0.26, 0.86), on.call(x * 0.72, 0.56, 0), rot)
					for z: float in [-0.36, 0.36]:
						k.pipe(things.iron, on.call(x, 0.15, z - 0.04), on.call(x, 0.15, z + 0.04), 0.15, -1.0, 14)
						k.box(things.trim, Vector3(0.06, 0.18, 0.14), on.call(x, 0.28, z), rot)
				k.line(things.iron, [on.call(0.93, 0.42, -0.36), on.call(1.0, 1.16, -0.36), on.call(1.0, 1.16, 0.36), on.call(0.93, 0.42, 0.36)], 0.022, 8)
				lying.append(Transform3D(turn * (Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5)).scaled(Vector3.ONE * 0.70), on.call(0.88, 1.02, 0)))
			"case":
				_chest(k, things, on.call(0, 0, 0), rot, Vector3(1.78, 0.72, 1.20))
				_chest(k, things, on.call(-0.18, 0.74, 0.06), rot + Vector3(0, 7.0, 0), Vector3(1.24, 0.52, 0.94))
			"flasks":
				k.box(things.trim, Vector3(1.74, 0.10, 1.24), on.call(0, 0.17, 0), rot)
				for z: float in [-0.5, 0.0, 0.5]:
					k.box(things.iron, Vector3(1.74, 0.12, 0.14), on.call(0, 0.06, z), rot)
				for x: float in [-0.56, 0.0, 0.56]:
					for z: float in [-0.30, 0.30]:
						k.turned(things.frost, on.call(x, 0.22, z), [[0.25, 0.0], [0.27, 0.05], [0.27, 0.72], [0.20, 0.86], [0.10, 0.90]], 18)
						k.turned(things.iron, on.call(x, 1.12, z), [[0.10, 0.0], [0.10, 0.07], [0.05, 0.12], [0.0, 0.12]], 12)
				k.shade = false
				for y: float in [0.46, 0.80]:
					for z: float in [-0.585, 0.585]:
						k.box(things.iron, Vector3(1.70, 0.05, 0.02), on.call(0, y, z), rot)
					for x: float in [-0.845, 0.845]:
						k.box(things.iron, Vector3(0.02, 0.05, 1.18), on.call(x, y, 0), rot)
				k.shade = true
			"drums":
				for e in [[-0.50, -0.24, 0.0], [0.30, -0.30, 0.0], [-0.12, 0.34, 0.0], [0.62, 0.38, 0.0]]:
					var foot: Vector3 = on.call(e[0], 0, e[1])
					k.turned(things.gate if absf(e[0]) < 0.4 else things.pipe, foot, [[0.36, 0.0], [0.36, 0.38], [0.385, 0.40], [0.36, 0.42], [0.36, 0.78], [0.385, 0.80], [0.36, 0.82], [0.36, 1.16], [0.38, 1.18], [0.33, 1.19], [0.33, 1.15], [0.0, 1.15]], 22)
			"genny":
				things._put(here, "workshop/Generator", at.x, at.z, rot.y, 1.25, 0.0)
		things._stand(at, Vector3(1.8, 1.2, 1.2), rot.y, 0.85)
	VetKit.weld(here)
	k.commit(place)
	var steel := ColdRooms.Steel.new()
	ColdRooms.tubes(place, lying, steel, CineKit.shader_mat(ColdRooms.PAD, {"power": 1.1}), ColdRooms.pane(ColdRooms.COLD, 2.2), CineKit.shader_mat(ColdRooms.GLASS, {"power": 0.8}), false)


## A steel case with edges, two straps and a lamp, standing on `at`.
func _chest(k: ColdLandYardKit, things: ColdLandYardThings, at: Vector3, rot: Vector3, size: Vector3) -> void:
	var turn := Basis.from_euler(rot * (PI / 180.0))
	var mid := at + Vector3(0, size.y * 0.5, 0)
	k.box(things.gate, size - Vector3(0.10, 0.06, 0.10), mid, rot)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(things.trim, Vector3(0.12, size.y, 0.12), mid + turn * Vector3(x * (size.x * 0.5 - 0.06), 0, z * (size.z * 0.5 - 0.06)), rot)
	for y: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(things.trim, Vector3(size.x, 0.10, 0.10), mid + turn * Vector3(0, y * (size.y * 0.5 - 0.05), z * (size.z * 0.5 - 0.05)), rot)
		for x: float in [-1.0, 1.0]:
			k.box(things.trim, Vector3(0.10, 0.10, size.z), mid + turn * Vector3(x * (size.x * 0.5 - 0.05), y * (size.y * 0.5 - 0.05), 0), rot)
	k.shade = false
	for x: float in [-0.24, 0.24]:
		k.box(things.iron, Vector3(0.09, size.y + 0.02, size.z + 0.02), mid + turn * Vector3(x * size.x, 0, 0), rot)
	k.box(things.dim, Vector3(0.22, 0.035, size.z + 0.03), mid + turn * Vector3(0, size.y * 0.18, 0), rot)
	k.shade = true


## The steel in lighter shades than the scene has it: from up here, in this
## little light, its black is only black.
func _paler() -> void:
	var own := {}
	for m: MeshInstance3D in place.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		for kind: String in PALER:
			if mat != null and mat == ColdLandYardKit.paint(kind):
				if not own.has(kind):
					own[kind] = mat.duplicate()
					own[kind].set_shader_parameter("col", (ColdLandYardKit.PAINTS[kind].col as Vector3) * float(PALER[kind]))
				m.material_override = own[kind]


## The store and the three walls, each a thing of its own.
func _walls() -> void:
	var l := Shine.new(place)
	var w := ColdLandYardWalls.new(place, l)
	w.whole = true
	for k in ["n", "s", "w", "e", "far"]:
		var s := Flank.new()
		s.node = Node3D.new()
		s.shine = Shine.new(place)
		_sides[k] = s
	_warn = Flank.new()
	_warn.node = Node3D.new()
	_warn.shine = Shine.new(place)
	var had := place.get_child_count()
	for f: Callable in [w._store, w._cells_side, w._plant_side, w._office, w._pad]:
		f.call()
	_hand_out(l, had, func(_at: Vector3) -> String: return "n")
	had = place.get_child_count()
	for f: Callable in [w._sides, w._gate, w._towers]:
		f.call()
	_hand_out(l, had, func(at: Vector3) -> String:
		return "w" if at.x < -SIDE + 2.4 else ("e" if at.x > SIDE - 2.4 else "s"))
	had = place.get_child_count()
	w._beyond()
	_hand_out(l, had, func(_at: Vector3) -> String: return "far")
	for k: String in _sides:
		var s: Flank = _sides[k]
		place.add_child(s.node)
		ColdLandYardKit.melt(s.node, MID)
		_lit(s)
	place.add_child(_warn.node)
	_lit(_warn)
	_warn.node.hide()


## What has been built since the place had `had` children goes to its side, and
## so does what shines there. Light on the ground stays where it is.
func _hand_out(l: Shine, had: int, whose: Callable) -> void:
	for n in place.get_children().slice(had):
		var at: Vector3 = (n as Node3D).position
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			at = (n as MeshInstance3D).transform * (n as MeshInstance3D).mesh.get_aabb().get_center()
		place.remove_child(n)
		(_sides[whose.call(at)] as Flank).node.add_child(n)
	_ground._under.append_array(l._under)
	l._under.clear()
	for list: String in ["_wash", "_pane", "_bulb", "_air"]:
		for e in l.get(list):
			var x: Transform3D = e[0]
			var own: Color = e[2]
			var to: Shine = _sides[whose.call(x.origin)].shine
			if list == "_wash" and own.g > 0.5 or list == "_bulb" and is_equal_approx(own.r, 1.0):
				to = _warn.shine
			elif list == "_wash" and own.r > 0.5 and own.r < 1.5:
				to = _ground
			to.get(list).append(e)
		l.get(list).clear()
	for e in l.wires:
		(_sides[whose.call(((e[0] as Vector3) + (e[1] as Vector3)) * 0.5)].shine as Shine).wires.append(e)
	l.wires = []


## Everything that shines on this side, drawn, and under its node.
func _lit(s: Flank) -> void:
	var had := place.get_child_count()
	s.shine.strung()
	s.shine.done()
	for n in place.get_children().slice(had):
		place.remove_child(n)
		s.node.add_child(n)


## The land outside, and what is left standing of a side that is down.
func _around() -> void:
	var out := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(420, 420)
	out.mesh = q
	out.position.y = -0.06
	out.material_override = ColdLandYardKit.paint("deep")
	out.set_meta("ground", true)
	ColdRooms.quiet(out)
	place.add_child(out)
	var k := ColdLandYardKit.new()
	k.shade = false
	var wall := ColdLandYardKit.paint("wall")
	var trim := ColdLandYardKit.paint("trim")
	var line := ColdLandYardKit.lit(ColdLandYardLights.COLD, 0.9)
	var foot := func(a: Vector2, b: Vector2, out_: Vector2) -> void:
		# (a hair behind the face of the wall, so that it is inside it while that stands)
		var mid := (a + b) * 0.5 + out_ * 1.45
		var size := Vector3(absf(b.x - a.x) + absf(out_.x) * 2.7, 1.2, absf(b.y - a.y) + absf(out_.y) * 2.7)
		k.box(wall, size, Vector3(mid.x, 0.6, mid.y))
		k.box(trim, size + Vector3(0.12, -1.08, 0.12), Vector3(mid.x, 1.24, mid.y))
		var on := (a + b) * 0.5 + out_ * 0.35
		k.box(line, Vector3(absf(b.x - a.x) + absf(out_.x) * 0.08, 0.03, absf(b.y - a.y) + absf(out_.y) * 0.08), Vector3(on.x, 1.31, on.y))
	foot.call(Vector2(-SIDE, FACE), Vector2(-SIDE, SOUTH), Vector2.LEFT)
	foot.call(Vector2(SIDE, FACE), Vector2(SIDE, SOUTH), Vector2.RIGHT)
	foot.call(Vector2(-SIDE, SOUTH), Vector2(SIDE, SOUTH), Vector2.DOWN)
	for s: float in [-1.0, 1.0]:
		foot.call(Vector2(s * 3.4, FACE), Vector2(s * SIDE, FACE), Vector2.UP)
	k.commit(place)


# ================================================================ the loading door

## Shut: two leaves in slats that go into the wall to either side.
func _loading_door() -> void:
	var trim := ColdLandYardKit.paint("trim")
	var gate := ColdLandYardKit.paint("gate")
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		place.add_child(n)
		var k := ColdLandYardKit.new()
		k.shade = false
		var wide := DOOR.x * 0.5
		for i in 11:
			k.box(gate, Vector3(wide, DOOR.y / 11.0 - 0.05, 0.16), Vector3(s * wide * 0.5, DOOR.y * (i + 0.5) / 11.0, 0.02), Vector3(4, 0, 0))
		k.box(trim, Vector3(wide, DOOR.y, 0.12), Vector3(s * wide * 0.5, DOOR.y * 0.5, -0.06))
		k.box(trim, Vector3(0.22, DOOR.y, 0.30), Vector3(s * 0.12, DOOR.y * 0.5, 0.0))
		k.box(ColdLandYardKit.lit(ColdLandYardLights.COLD, 1.2), Vector3(0.05, 1.5, 0.03), Vector3(s * 0.34, 1.7, 0.14))
		k.commit(n)
		n.position = Vector3(0, 0, FACE - 0.55)
		_slats.append([n, s])
	_passage = ShipKit.spot(v._scenery, Vector3(0, 4.0, FACE - 5.0) * K, Vector3(0, 0.0, FACE + 12.0) * K, Color("d6e4ff"), 0.0, 44.0, 28.0 * K, false)
	_passage.light_specular = 0.05
	# (what falls out of it, and lies on the floor inside)
	_spill = CineKit.shader_mat(WASH, {"glow": Vector3(0.84, 0.91, 1.0), "power": 0.0})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := DOOR.x * 0.5 - 0.1
	var o := Vector3(0, 0.03, FACE)
	_pour(st, o + Vector3(-w, 0, -8.8), o + Vector3(w, 0, -8.8), o + Vector3(w, 0, 0), o + Vector3(-w, 0, 0), 0.75, 0.80)
	_pour(st, o + Vector3(-w, 0, 0), o + Vector3(w, 0, 0), o + Vector3(w + 2.6, 0, 9.0), o + Vector3(-w - 2.6, 0, 9.0), 0.80, 0.0)
	_pour(st, o + Vector3(-w, DOOR.y, -8.7), o + Vector3(w, DOOR.y, -8.7), o + Vector3(w, 0, -8.7), o + Vector3(-w, 0, -8.7), 0.85, 0.5)
	for s: float in [-1.0, 1.0]:
		_pour(st, o + Vector3(s * w, DOOR.y - 0.3, -8.7), o + Vector3(s * w, DOOR.y - 0.3, -1.4), o + Vector3(s * w, 0, -1.4), o + Vector3(s * w, 0, -8.7), 0.75, 0.35)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _spill
	m.sorting_offset = -4.0
	ColdRooms.quiet(m)
	place.add_child(m)
	_inside = ShipKit.lamp(v._scenery, Vector3(0, 3.4, FACE - 3.5) * K, Color("dbe8ff"), 0.0, 9.0 * K, false)


func _door_goes(delta: float) -> void:
	if _open == _want:
		return
	_open = move_toward(_open, _want, delta / OPENS)
	var u := smoothstep(0.0, 1.0, _open)
	for e in _slats:
		(e[0] as Node3D).position.x = float(e[1]) * u * (DOOR.x * 0.5 - 0.12)
	_passage.light_energy = 8.0 * u
	_inside.light_energy = 4.0 * u
	_spill.set_shader_parameter("power", 0.75 * u)


func _door_to(k: float) -> void:
	if _want == k:
		return
	_want = k
	Sfx.play_at("field_door", _slats[0][0], -1.0 if k > 0.0 else -5.0, 0.03, 0.72, 0.0, 0.0)


## Somebody has put a hand to it, and it opens.
func goes_open() -> float:
	_door_to(1.0)
	v.fx.puff(Vector3(0, 0.3, FACE + 0.5) * K, 16, Color(0.55, 0.62, 0.74, 0.20), 0.9, 0.7, 1.8)
	return OPENS + 0.5


## The one who has seen them walks in, and it shuts behind him.
func goes_in(u: Dictionary, t: float) -> float:
	var n: Node3D = v._units[u.t.uid].node
	after(maxf(0.0, t - 0.4), _door_to.bind(1.0))
	var x: int = ColdMaps.SILL.x
	var secs := v.move_unit(u, [Vector2i(x, 0), Vector2i(x, -1), Vector2i(x, -2)], t + 0.25)
	after(t + secs, func():
		n.hide()
		_door_to(0.0))
	return secs + 0.4


# ================================================================ the alarm posts

## A post to a man's chest with a sloped panel on it and a red lamp over that,
## each beside its tile's middle, and red light on the ground round it.
func _alarm_posts() -> void:
	var trim := ColdLandYardKit.paint("trim")
	var gate := ColdLandYardKit.paint("gate")
	var pipe := ColdLandYardKit.paint("pipe")
	for i in ColdMaps.ALARMS.size():
		var at := v.cell_pos(ColdMaps.ALARMS[i]) / K
		var k := ColdLandYardKit.new()
		k.box(trim, Vector3(1.0, 0.22, 1.0), at + Vector3(0, 0.11, 0), Vector3.ZERO, Vector2(0.86, 0.86))
		k.box(gate, Vector3(0.46, 1.25, 0.40), at + Vector3(0, 0.80, 0), Vector3.ZERO, Vector2(0.86, 0.9))
		k.box(trim, Vector3(0.86, 0.60, 0.34), at + Vector3(0, 1.62, 0.02), Vector3(-24, 0, 0))
		k.bar(pipe, at + Vector3(0.0, 1.8, -0.16), at + Vector3(0.0, 2.62, -0.16), 0.09)
		k.pipe(trim, at + Vector3(0, 2.60, -0.16), at + Vector3(0, 2.68, -0.16), 0.20, -1.0, 14)
		k.pipe(trim, at + Vector3(0, 3.00, -0.16), at + Vector3(0, 3.07, -0.16), 0.20, 0.14, 14)
		k.commit(place)
		_ground.under(at, Vector2(1.0, 1.0), 0.0, 0.8, 0.5)
		var on := i != ColdMaps.DARK
		var p := {"on": 1.0 if on else 0.0, "want": 1.0 if on else 0.0, "at": at}
		p.lens = _glows(ALARM, 0.0)
		p.led = _glows(Color("a8c8ff"), 0.0)
		var lens := ColdLandYardKit.new()
		lens.shade = false
		lens.pipe(p.lens, at + Vector3(0, 2.68, -0.16), at + Vector3(0, 3.00, -0.16), 0.15, -1.0, 14)
		lens.box(p.lens, Vector3(0.60, 0.07, 0.02), at + Vector3(0, 1.78, 0.125), Vector3(-24, 0, 0))
		for j in 6:
			lens.box(p.led, Vector3(0.12, 0.08, 0.02), at + Vector3(-0.18 + 0.18 * (j % 3), 1.63 - 0.12 * (j / 3), 0.195 + 0.05 * (j / 3)), Vector3(-24, 0, 0))
		lens.commit(self)
		for m in get_children().slice(-2):
			(m as Node3D).scale = Vector3.ONE * K
		p.light = ShipKit.lamp(v._scenery, (at + Vector3(0, 2.7, 0.35)) * K, ALARM, 0.0, 5.2, false)
		p.light.light_specular = 0.0
		p.pool = CineKit.shader_mat(WASH, {"glow": Vector3(ALARM.r, ALARM.g * 0.7, ALARM.b * 0.6), "power": 0.0})
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 24:
			for e in [[0.0, 0.0, 0.85], [j, POOL * 0.35, 0.55], [j + 1, POOL * 0.35, 0.55], [j, POOL * 0.35, 0.55], [j, POOL, 0.0], [j + 1, POOL, 0.0], [j, POOL * 0.35, 0.55], [j + 1, POOL, 0.0], [j + 1, POOL * 0.35, 0.55]]:
				st.set_color(Color(1, 1, 1, e[2]))
				st.add_vertex(Vector3(sin(TAU * float(e[0]) / 24.0), 0, cos(TAU * float(e[0]) / 24.0)) * float(e[1]))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = p.pool
		m.position = at * K + Vector3(0, 0.02, 0)
		m.sorting_offset = -4.0
		ColdRooms.quiet(m)
		add_child(m)
		_posts.append(p)
	for i in _posts.size():
		_burns(i)


func _glows(col: Color, power: float) -> ShaderMaterial:
	return ColdRooms.pane(col, power)


func _burns(i: int) -> void:
	var p: Dictionary = _posts[i]
	var k := float(p.on)
	var beat := 0.80 + 0.20 * sin(_t * 2.4 + i * 1.7)
	if i == _raised:
		beat = 0.4 + 2.6 * pow(maxf(0.0, sin(_t * 9.0)), 2.0)
	(p.lens as ShaderMaterial).set_shader_parameter("power", 0.03 + 2.4 * k * beat)
	(p.led as ShaderMaterial).set_shader_parameter("power", 0.05 + 0.85 * k)
	(p.pool as ShaderMaterial).set_shader_parameter("power", 0.62 * k * beat)
	(p.light as OmniLight3D).light_energy = 2.6 * k * beat
	(p.light as OmniLight3D).visible = k > 0.01


## It goes dark: a last flicker, and the hum is gone.
func post_off(i: int) -> float:
	var p: Dictionary = _posts[i]
	Sfx.play_at("switches_%d" % (1 + i % 3), v._scenery, -4.0, 0.03)
	if i != ColdMaps.DARK:
		after(0.25, func():
			p.want = 0.0
			Sfx.play("power_down", -12.0, 0.0, 1.35))
	return 0.9


## Somebody has raised it: every warning lamp in the yard turns.
func alarm(i: int) -> float:
	_raised = i
	_warn.node.show()
	Sfx.play("klaxon", -7.0)
	glide(v.cell_pos(ColdMaps.ALARMS[i]) + Vector3(0, 0.8, 0), 44.0, 14.0, 0.8)
	return 2.4


# ================================================================ what stops a bolt

## The things in the yard as they throw their shadows, the walls as plain boxes.
func _solid() -> void:
	for m in place.get_children():
		if m is MeshInstance3D and String(m.name).begins_with("Shadow"):
			v.solid.add(m)
	var of := []
	for e in [[Vector3(-SIDE - 1.0, 5.0, 0.0), Vector3(2.0, 10.0, 64.0)], [Vector3(SIDE + 1.0, 5.0, 0.0), Vector3(2.0, 10.0, 64.0)], [Vector3(0, 5.0, SOUTH + 1.0), Vector3(74.0, 10.0, 2.0)], [Vector3(0, 5.0, FACE - 1.0), Vector3(74.0, 10.0, 2.0)]]:
		of.append([Transform3D(Basis.IDENTITY, e[0] * K), e[1] * K])
	v.solid.boxes(of)


func _people(units: Array) -> void:
	_solid()
	# (they were put down before anything stood in the way)
	for u in units:
		if v.fighter(u) != null:
			v._gaps.clear()
			v.fighter(u).snap()


func _first_look() -> void:
	v._cam_target = v.cell_pos(Vector2i(12, 25)) + Vector3(0.8, 0, -1.0)
	v._cam_pitch = 54.0
	v._cam_dist = 23.0


# ================================================================ a frame

func _tick(delta: float) -> void:
	_door_goes(delta)
	for i in _posts.size():
		var p: Dictionary = _posts[i]
		if float(p.on) != float(p.want):
			p.on = move_toward(float(p.on), float(p.want), delta * 3.0)
		_burns(i)
	_front(delta)
	_ground.tick(delta)
	_folds(delta)


## A side is down while you look into the yard from behind it.
func _folds(delta: float) -> void:
	var cam := v.get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position / K
	var cut := at.distance_to(_eye) > 4.0      # (another shot: nothing moves in it)
	_eye = at
	var up := {"n": at.z > FACE + 4.5, "s": at.z < SOUTH - 2.0, "w": at.x > -SIDE + 2.5, "e": at.x < SIDE - 2.5}
	up["far"] = up.n and up.s and up.w and up.e
	for k: String in _sides:
		var s: Flank = _sides[k]
		var want := 1.0 if up[k] else 0.0
		if s.up != want:
			s.up = want if cut or k == "far" else move_toward(s.up, want, delta / FOLDS)
			s.node.visible = s.up > 0.0
			if k != "far":
				var u := smoothstep(0.0, 1.0, s.up)
				s.node.position.y = -float(DOWN[k]) * (1.0 - u)
		if s.node.visible:
			s.shine.tick(delta)
	if _warn.node.visible:
		_warn.shine.tick(delta)


## The guns, far off on the other side of the prison.
func _front(delta: float) -> void:
	_next_boom -= delta
	if _next_boom < 0.0:
		_next_boom = randf_range(2.6, 6.0)
		Sfx.play("boom_far", -15.0, 0.1, 0.85)
		_flash = randf_range(0.10, 0.22)
	_flash *= exp(-delta * 2.2)
	place.sky_mat.set_shader_parameter("flash", 0.20 + 1.6 * _flash)
	(_sides.far as Flank).shine.fires = 0.16 + 4.0 * _flash
