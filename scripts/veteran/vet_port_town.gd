class_name VetPortTown
extends RefCounted
## The ground plan of the port of Chaleydonia, built piece by piece: the pad
## with its gate and the mast over it, the service yard and the lane behind the
## first houses, the street of shops, the square, and Prism Court, a street
## like any other with 1140 as one of its houses and the droids' barricade at
## its end. vet_port builds all of it in the evening, vet_pad only the pad and
## what you can see of the street, at night, and the lobby the court as you see
## it through the glass.
##
## -z leads away from the ramp of the shuttle. The street runs down -z from the
## gate to the square; there you turn right (+x) into the court. 1140 is on the
## left-hand side of that, half way down (its door at HOUSE, looking +z).
##
##   var t := VetPortTown.new(self, false)
##   t.pad(); t.cargo(); t.gate(); t.street(); t.square(); t.court(); t.barricade(); t.finish()
##   t.solids        what you can't walk through: [middle, size, yaw]
##   t.posts         and the round ones: [middle, radius]
##   t.blinds        what nobody sees through, with its height (VetDashSolids: ray())

const PAVE := 0.12                # how high the pavement is
const KERB := 3.3                 # half the road
const TOES := 0.06                # how far toes may reach over a kerb before that boot is up on it
const FRONT := 6.0                # and where the houses begin
const PAD := Rect2(-19, -36, 38, 51)       # x, z
const GATE_Z := -38.0
const MAST_Z := -42.0
const STREET := [-46.0, -104.0]
const SQUARE := Rect2(-10, -127, 26, 23)
const COURT_Z := -114.0
const COURT := 7.5                # half as wide as the court is
const COURT_X := [16.0, 118.0]
const HOUSE := Vector3(62.1, 0.9, -124.5)     # the door of 1140: three metres behind the row's front
const HOUSE_HALF := 6.5           # half as wide as it is
const ACROSS := -107.1            # the front of the house opposite, which stands out a little
const ROW := 7.4                  # how high the houses of the court are, before the towers begin
const BARS := 108.0               # x of the droids' barricade in the evening
const BARS_NIGHT := 77.6          # and at night, when they have come nearer
const LANE_X := [-15.9, -13.15]   # the service lane behind the first houses
const ALLEY_Z := [-56.8, -54.4]   # and the alley from it to the street
const GAP_X := [-17.3, -15.6]     # where a panel of the fence is gone
const CART_AT := Vector3(9.3, 0, -107.1)
const CART_YAW := 208.0

var root: Node3D
var night := false
var paved := false                 # the court's own ground is there (the lobby brings its own)
var rng := RandomNumberGenerator.new()
var plots: Array = []
var shines: Array = []
var glows: Array = []
var solids: Array = []
var posts: Array = []
var blinds := VetDashSolids.new()
var lamps: Array = []              # street lamps' lights, for a flicker
var arm: Node3D                    # the barrier
var arm_lamps: Array = []          # [red, green] materials on it
var gate_box := -1                 # the barrier in `solids`
var cart := {}
var front := {}
var beacon: MeshInstance3D
var dust_at := Vector3.ZERO        # the awning the dust falls from


func _init(to: Node3D, at_night := false) -> void:
	root = Node3D.new()
	root.name = "Town"
	to.add_child(root)
	night = at_night
	rng.seed = 1140


func _plot(called: String, mid: Vector3) -> VetPortKit.Plot:
	var p := VetPortKit.Plot.new(root, called, mid)
	plots.append(p)
	return p


## One of the things that were found for this chapter, stood in the town. You
## can't walk through it.
func thing(called: String, at: Vector3, yaw := 0.0, k := 1.0, hard := true) -> Node3D:
	var n := VetProps.put(root, called, at, yaw, k)
	if hard:
		solids.append([at + Vector3(0, 1, 0), VetProps.box_of(called) * k, yaw])
	return n


## A lamp's glass in its housing, on whatever it hangs from: `size` and `at` as a
## box, `out` the way it shines. At night it's off.
func lamp_glass(size: Vector3, at: Vector3, col: Color, out := Vector3.DOWN, energy := 1.7) -> Node3D:
	var n := LampKit.on(root, size, at, col, energy if not night else 0.05, {"out": out, "throw": 0.0})
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 60.0
	return n


## Crystal that has come up through the ground, that high, and what broke off
## at its foot. small: where that lies.
func crystals(at: Vector3, high: float, yaw: float, small := Vector3.INF) -> void:
	var big := "crystal_c" if high > 1.95 else "crystal_b"
	var all := [thing(big, at, yaw, high / VetProps.size_of(big).y, false)]
	if small != Vector3.INF:
		all.append(thing("crystal_a", small, yaw + 140.0, clampf(high * 0.36, 0.6, 1.1), false))
	for n: Node3D in all:
		no_shadow(n)


## It glows itself, and is far too fine to be drawn once more for every lamp.
static func no_shadow(n: Node) -> void:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A stone tub, and one that grows in it.
func tub(s: VetPortPile, at: Vector3, r: float, yaw: float) -> void:
	VetPortKit.planter(s, VetPortKit.put(at, yaw), r)
	no_shadow(thing("crystal_c", at + Vector3(0, 0.30, 0), yaw, r * 0.68, false))
	posts.append([at, r + 0.03])


func finish() -> void:
	_together()
	for p: VetPortKit.Plot in plots:
		p.finish(shines)
	if not glows.is_empty():
		VetPortKit.glows(root, glows)


## The small things that stand near each other (lamps, tubs, pipes, benches,
## stalls) become one mesh for every sixteen metres: a lamp a draw, and one
## more for each lamp that throws its shadow, is most of what a street costs.
## The houses stay by themselves, and so does what has goods or panes.
func _together() -> void:
	var by := {}
	for p: VetPortKit.Plot in plots:
		if p.solid.is_empty() or not p.pane.is_empty() or not p.inside.is_empty() or not p.solid.whole.is_empty() or String(p.node.name).begins_with("Street bars"):
			continue
		var cell := Vector2i(roundi(p.mid.x / 16.0), roundi(p.mid.z / 16.0))
		if not by.has(cell):
			by[cell] = p
		else:
			(by[cell] as VetPortKit.Plot).solid.take(p.solid)
			p.solid = VetPortPile.new()
			(by[cell] as VetPortKit.Plot).bare.take(p.bare)
			p.bare = VetPortPile.new()


func hum(k: float) -> void:
	for p: VetPortKit.Plot in plots:
		if p.floor_mat != null:
			p.floor_mat.set_shader_parameter("hum", k)


## Where no tower of the city may stand.
static func clear() -> Array:
	return [Rect2(-21, -50, 42, 67), Rect2(-14, -106, 28, 60), Rect2(-18, -135, 42, 34), Rect2(-4, -190, 8, 60), Rect2(14, -130, 146, 32), Rect2(-20, -60, 12, 14), Rect2(54, -146, 17, 20)] + CROSSING


## Where the traffic crosses, low over the roofs: through here no tower stands
## (VetPortSkyLanes).
const CROSSING := [Rect2(-150, -66, 300, 10), Rect2(-150, -114, 140, 10), Rect2(-150, -35, 300, 12)]


# ================================================================ the pad

func pad() -> void:
	var ink := VetPortKit.paint("e8edf2", 0.8, 0.0)
	for ix in 4:
		for iz in 5:
			var x0 := PAD.position.x + ix * PAD.size.x / 4.0
			var z0 := PAD.position.y + iz * PAD.size.y / 5.0
			var x1 := x0 + PAD.size.x / 4.0
			var z1 := z0 + PAD.size.y / 5.0
			var p := _plot("Pad %d %d" % [ix, iz], Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0))
			VetPortKit.slab(p.ground, x0, x1, z0, z1, 0.0, VetPortKit.floor_paint(Color("5d6c84").lightened(rng.randf_range(-0.05, 0.05)), 0.30))
			# joints between the plates
			for k in 4:
				var x := x0 + (x1 - x0) * k / 4.0
				p.solid.box(Vector3(0.05, 0.006, z1 - z0), Vector3(x, 0.001, (z0 + z1) / 2.0), VetPortKit.BLACK, Vector3.ZERO, 0.0)
				var z := z0 + (z1 - z0) * k / 4.0
				p.solid.box(Vector3(x1 - x0, 0.006, 0.05), Vector3((x0 + x1) / 2.0, 0.001, z), VetPortKit.BLACK, Vector3.ZERO, 0.0)
	# the bit before the fence, and the ground all of it stands on
	var under := _plot("Under", Vector3(0, 0, -60))
	VetPortKit.slab(under.solid, -260, 280, -330, 190, -0.07, VetPortKit.paint("2c3c58", 0.8, 0.0))
	for e in [-1.0, 1.0]:
		var p := _plot("Pad edge", Vector3(e * 14, 0, -37))
		VetPortKit.slab(p.ground, minf(e * 9.0, e * 19.0), maxf(e * 9.0, e * 19.0), GATE_Z, PAD.position.y, 0.0, VetPortKit.floor_paint("5d6c84", 0.3))
	# the circle she stands in, painted; its lamps; the way out
	var m := _plot("Marks", Vector3(0, 0, -6))
	var paint_ := VetPortKit.paint("b9a14a", 0.75)
	var mid := Vector3(0, 0, -1.5)
	for i in 72:
		var a := TAU * i / 72.0
		var b := TAU * (i + 1) / 72.0
		if i % 6 == 5:
			continue
		for r in [[14.4, 14.75, paint_], [15.2, 15.3, ink]]:
			m.solid.quad(mid + Vector3(sin(a) * r[0], 0.009, cos(a) * r[0]), mid + Vector3(sin(a) * r[1], 0.009, cos(a) * r[1]), mid + Vector3(sin(b) * r[1], 0.009, cos(b) * r[1]), mid + Vector3(sin(b) * r[0], 0.009, cos(b) * r[0]), r[2])
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		var at := mid + Vector3(sin(a), 0, cos(a)) * 15.75
		m.solid.lathe([[0.0, 0.07], [0.07, 0.065], [0.11, 0.02], [0.12, 0.0]], at, VetPortKit.IRON, 18)
		m.solid.lathe([[0.0, 0.085], [0.05, 0.08], [0.06, 0.06]], at, VetPortKit.paint("8fd8ff" if i % 3 else "ffb060", 0.3, 0, 2.6), 18)
		glows.append([at + Vector3(0, 0.1, 0), 0.5, Color("8fd8ff") if i % 3 else Color("ffb060")])
	for i in 9:                       # stripes to the gate
		for s in [-1.0, 1.0]:
			m.solid.quad(Vector3(s * 2.3 - 0.07, 0.009, -17.6 - i * 2.1), Vector3(s * 2.3 + 0.07, 0.009, -17.6 - i * 2.1), Vector3(s * 2.3 + 0.07, 0.009, -18.8 - i * 2.1), Vector3(s * 2.3 - 0.07, 0.009, -18.8 - i * 2.1), ink)
	for s in [-1.0, 1.0]:
		m.solid.box(Vector3(0.4, 0.012, 30.0), Vector3(s * 7.4, 0.007, -6), VetPortKit.DARK, Vector3.ZERO, 0.0)   # drains
		for k in 60:
			m.solid.box(Vector3(0.34, 0.014, 0.05), Vector3(s * 7.4, 0.011, -20.8 + k * 0.5), VetPortKit.IRON, Vector3.ZERO, 0.0)
	_fence()
	_pad_things()


func _fence() -> void:
	var r := PAD
	var runs_ := [[Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y)], [Vector2(r.position.x, r.position.y - 2.0), Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y - 2.0), Vector2(r.end.x, r.end.y)],
		[Vector2(-19, GATE_Z), Vector2(GAP_X[0], GATE_Z)], [Vector2(GAP_X[1], GATE_Z), Vector2(-9.0, GATE_Z)], [Vector2(9.0, GATE_Z), Vector2(19, GATE_Z)]]
	for e in runs_:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var l := a.distance_to(b)
		var parts := maxi(1, roundi(l / 9.0))
		for k in parts:
			var p0 := a.lerp(b, float(k) / parts)
			var p1 := a.lerp(b, float(k + 1) / parts)
			var mid := (p0 + p1) / 2.0
			var p := _plot("Fence", Vector3(mid.x, 0, mid.y))
			var w := p0.distance_to(p1)
			var was := p.push(VetPortKit.put(Vector3(mid.x, 0, mid.y), rad_to_deg(-(p1 - p0).angle())))
			var s := p.solid
			s.box(Vector3(w, 0.62, 0.34), Vector3(0, 0.31, 0), VetPortKit.DEEP)
			s.box(Vector3(w, 0.07, 0.42), Vector3(0, 0.65, 0), VetPortKit.PALE)
			for i in 3:
				var x := -w / 2.0 + w * (i + 0.5) / 3.0
				s.box(Vector3(0.1, 2.3, 0.12), Vector3(x, 1.75, 0), VetPortKit.DARK)
				s.box(Vector3(0.1, 0.66, 0.08), Vector3(x, 3.05, -0.15), VetPortKit.DARK, Vector3(-30, 0, 0))
				s.box(Vector3(0.05, 0.05, 0.05), Vector3(x, 2.4, 0.09), VetPortKit.paint("ff8a50", 0.4, 0, 1.6))
			for y in [0.95, 2.75]:
				s.rod(Vector3(-w / 2.0, y, 0), Vector3(w / 2.0, y, 0), 0.022, VetPortKit.DARK, 6)
			for i in int(w / 0.28):
				var x := -w / 2.0 + 0.14 + i * 0.28
				s.box(Vector3(0.018, 1.8, 0.018), Vector3(x, 1.85, 0), VetPortKit.IRON, Vector3(0, 45, 0), 0.0)
			for i in 3:
				s.rod(Vector3(-w / 2.0, 2.98 + i * 0.13, -0.1 - i * 0.075), Vector3(w / 2.0, 2.98 + i * 0.13, -0.1 - i * 0.075), 0.006, VetPortKit.IRON, 4)
			p.pop(was)
		solids.append([Vector3((a.x + b.x) / 2.0, 1, (a.y + b.y) / 2.0), Vector3(l + 0.3, 2, 0.45), rad_to_deg(-(b - a).angle())])


func _pad_things() -> void:
	# masts with lamps at the corners
	for e in [[-17.4, 10.5, 1.0], [17.4, 10.5, -1.0], [-17.4, -31.5, 1.0], [17.4, -31.5, -1.0]]:
		var p := _plot("Flood", Vector3(e[0], 0, e[1]))
		_floodmast(p, Vector3(e[0], 0, e[1]), Vector3(0, 0, -13) if not night else Vector3(signf(e[0]) * (3.0 if e[1] < 0 else 14.0), 0, -24.5 if e[1] < 0 else -3.0), 1.0 if not night or e[1] < 0 else 0.35)
		posts.append([Vector3(e[0], 0, e[1]), 0.45])
	# the port's office: a window with somebody's tea in it
	var o := _plot("Office", Vector3(16, 0, -19))
	var got := VetPortKit.front(o, VetPortKit.put(Vector3(18.6, 0, -19), -90), [["window", 2.6], ["door", 1.3], ["window", 2.2]], {"sign": "PORT OFFICE", "room": "parts" if not night else "", "wall": Color("6a7a80"),
		"light": Color("ffcf96") if not night else Color("4a5a78"), "high": 3.5}, rng)
	shines.append_array(got.shines)
	if not night:
		VetPortKit.light(root, got.light, VetPortKit.WARM_LIGHT, 1.8, 6.5, false, 26)
	solids.append([Vector3(18.6 + 3.0, 1, -19), Vector3(6.2, 2, 6.6), 0.0])
	# two containers, crates, the tank with its hose to her side
	var c := _plot("Cargo", Vector3(-15, 0, -14))
	for e in [[Vector3(-16.2, 0, -8.5), "5d7a88", 0.0], [Vector3(-15.9, 0, -16.2), "8a5a3a", 4.0], [Vector3(-16.1, 2.52, -8.8), "6e6a4a", -3.0]]:
		_container(c.solid, VetPortKit.put(e[0], e[2]), Color(e[1]))
	solids.append([Vector3(-16.1, 1, -8.6), Vector3(2.7, 2, 6.4), 0.0])
	solids.append([Vector3(-15.9, 1, -16.2), Vector3(2.7, 2, 6.4), 4.0])
	var d := _plot("Crates", Vector3(-12, 0, -24))
	for e in [[Vector3(-13.6, 0, -24.4), Vector3(1.2, 0.9, 0.9), 8.0], [Vector3(-12.3, 0, -24.9), Vector3(0.9, 0.7, 0.9), -12.0], [Vector3(-13.5, 0.9, -24.4), Vector3(0.8, 0.6, 0.7), 22.0], [Vector3(-13.2, 0, -26.0), Vector3(1.4, 1.1, 0.9), 3.0]]:
		VetPortKit.crate(d.solid, VetPortKit.put(e[0], e[2]), e[1])
	solids.append([Vector3(-13.1, 1, -25.2), Vector3(2.7, 2, 2.6), 0.0])
	# (in the evening clear of the rounds the droids go)
	for e in [Vector3(-10.6, 0, -25.8) if night else Vector3(-11.5, 0, -23.7), Vector3(9.4, 0, -29.5), Vector3(-7.9, 0, -32.6) if night else Vector3(-7.9, 0, -31.0), Vector3(7.9, 0, -32.6)]:
		VetPortKit.cone(d.solid, VetPortKit.put(e, rng.randf() * 90))
		if not night:
			posts.append([e, 0.16])
	var t := _plot("Tank", Vector3(13, 0, -6))
	_tank(t, VetPortKit.put(Vector3(14.6, 0, -4.4)))
	var s := t.solid
	s.cable([Vector3(13.6, 0.5, -5.0), Vector3(12.6, 0.06, -5.4), Vector3(10.4, 0.05, -3.8), Vector3(8.0, 0.05, -4.8), Vector3(5.2, 0.05, -2.2), Vector3(3.6, 0.06, -1.4), Vector3(2.6, 0.9, -1.0), Vector3(1.7, 1.55, -0.9)], 0.055, VetPortKit.RUBBER, 0.0, 7)
	# a trolley, benches by the fence, bins
	var b := _plot("Bits", Vector3(12, 0, -27))
	VetPortKit.bench(b.solid, VetPortKit.put(Vector3(17.9, 0, -26.0), -90))
	solids.append([Vector3(17.9, 1, -26.0), Vector3(0.7, 2, 2.0), 0.0])
	VetPortKit.bin(b.solid, VetPortKit.put(Vector3(18.1, 0, -27.6)))
	posts.append([Vector3(18.1, 0, -27.6), 0.25])
	for i in 5:
		VetPortKit.jug(b.solid, VetPortKit.put(Vector3(12.4 + (i % 3) * 0.36, 0, -33.4 - (i / 3) * 0.36), i * 40), VetPortKit.paint(["8a5a3a", "5d7a88"][i % 2], 0.4))
	VetPortKit.crate(b.solid, VetPortKit.put(Vector3(11.2, 0, -33.6), 12), Vector3(1.0, 0.8, 0.8))
	solids.append([Vector3(12.0, 1, -33.6), Vector3(2.4, 2, 1.2), 0.0])


## A fuel tank on its cradle, four metres long along z, its word to -x.
func _tank(t: VetPortKit.Plot, xf: Transform3D, words := "FUEL") -> void:
	var s := t.solid
	var was := t.push(xf)
	s.lathe([[0.0, 2.1], [0.24, 2.085], [0.46, 2.03], [0.64, 1.93], [0.77, 1.78], [0.835, 1.61], [0.85, 1.42], [0.85, -1.42], [0.835, -1.61], [0.77, -1.78], [0.64, -1.93], [0.46, -2.03], [0.24, -2.085], [0.0, -2.1]], Vector3(0, 1.25, 0), VetPortKit.paint("a8a294", 0.45, 0.4), 30, Basis(Vector3.RIGHT, PI / 2.0))
	for z in [-1.2, 1.2]:
		s.box(Vector3(1.5, 0.5, 0.24), Vector3(0, 0.36, z), VetPortKit.IRON)
		s.lathe([[0.87, 0.08], [0.88, 0.0], [0.87, -0.08]], Vector3(0, 1.25, z), VetPortKit.IRON, 30, Basis(Vector3.RIGHT, PI / 2.0))
	s.box(Vector3(1.9, 0.18, 4.4), Vector3(0, 0.08, 0), VetPortKit.DARK)
	s.box(Vector3(0.5, 0.9, 0.5), Vector3(-0.95, 0.62, 1.4), VetPortKit.paint("8a3a28", 0.5, 0.3))
	s.box(Vector3(0.05, 0.12, 0.2), Vector3(-1.21, 0.86, 1.4), VetPortKit.paint("9be0a0", 0.4, 0, 1.4))
	s.lathe([[0.0, 0.12], [0.34, 0.12], [0.34, 0.06], [0.2, 0.06], [0.2, -0.06], [0.34, -0.06], [0.34, -0.12], [0.0, -0.12]], Vector3(-0.98, 0.7, -0.6), VetPortKit.IRON, 18, Basis(Vector3.BACK, PI / 2.0))
	s.rod(Vector3(-1.08, 0.7, -0.6), Vector3(-0.55, 0.7, -0.6), 0.045, VetPortKit.STEEL, 8)
	s.box(Vector3(0.07, 0.62, 0.1), Vector3(-0.79, 0.42, -0.6), VetPortKit.IRON)
	t.pop(was)
	# (painted on: it lies against the round of it)
	VetPortKit.poster(t, xf * Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.3), Vector3(0, 1.25, 0) + Vector3(-cos(0.3), sin(0.3), 0) * 0.868), 0.001, 0.001, words, Color("a8a294"), Color("8a3a28"), 0.009)
	_stands(xf.origin + Vector3(0, 1.05, 0), Vector3(2.0, 2.1, 4.5), rad_to_deg(xf.basis.get_euler().y))


## Something you can't walk through and nobody looks through, as high as it is.
func _stands(mid: Vector3, size: Vector3, yaw := 0.0) -> void:
	solids.append([Vector3(mid.x, 1, mid.z), Vector3(size.x, 2, size.z), yaw])
	blinds.add(mid, size, yaw)


## A mast with three lamps, and the light they throw.
func _floodmast(p: VetPortKit.Plot, at: Vector3, to: Vector3, k: float) -> void:
	var s := p.solid
	var high := 7.6
	s.box(Vector3(0.8, 0.5, 0.8), at + Vector3(0, 0.25, 0), VetPortKit.DEEP)
	s.rod(at + Vector3(0, 0.5, 0), at + Vector3(0, high, 0), 0.1, VetPortKit.DARK, 10, 0.06)
	for i in 12:
		s.rod(at + Vector3(-0.16, 1.4 + i * 0.45, 0), at + Vector3(0.16, 1.4 + i * 0.45, 0), 0.012, VetPortKit.IRON, 4)
	var way := ((to - at) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	s.rod(at + Vector3(0, high, 0) - side * 0.9, at + Vector3(0, high, 0) + side * 0.9, 0.045, VetPortKit.DARK, 8)
	for i in 3:
		var q := at + Vector3(0, high - 0.22, 0) + side * (i - 1) * 0.72 + way * 0.12
		var b := Basis.looking_at(-(way + Vector3(0, -0.75, 0)).normalized())
		var was := s.push(Transform3D(b, q))
		s.box(Vector3(0.52, 0.36, 0.2), Vector3(0, 0, -0.06), VetPortKit.DARK)
		s.box(Vector3(0.44, 0.28, 0.02), Vector3(0, 0, 0.05), VetPortKit.paint("e8f4ff" if night else "ffe0b4", 0.3, 0, 3.4 if night else 1.5), Vector3.ZERO, 0.0)
		s.pop(was)
		for x in [-0.12, 0.12]:
			s.rod(at + Vector3(0, high, 0) + side * ((i - 1) * 0.72 + x), q - way * 0.05 + side * x, 0.022, VetPortKit.IRON, 5)
		glows.append([q + way * 0.1, 2.6 if night else 1.2, Color("dcecff") if night else Color("ffd8a0")])
	var l := VetPortKit.beam(root, at + Vector3(0, high - 0.2, 0) + way * 0.3, to, Color("cfe2ff") if night else Color("ffd9a8"), (19.0 if night else 3.2) * k, 56 if night else 52, 46 if night else 34, night and at.z < 0, 130 if night else 60)
	l.distance_fade_shadow = 60.0
	lamps.append(l)


static func _container(s: VetPortPile, xf: Transform3D, col: Color) -> void:
	var was := s.push(xf)
	var skin := VetPortKit.paint(col, 0.6, 0.25)
	s.box(Vector3(2.36, 2.4, 6.0), Vector3(0, 1.26, 0), skin)
	for x in [-1.0, 1.0]:
		for z in 19:
			s.box(Vector3(0.05, 2.1, 0.15), Vector3(x * 1.2, 1.26, -2.75 + z * 0.305), skin, Vector3.ZERO, 0.0)
		for z in [-3.0, 3.0]:
			s.box(Vector3(0.16, 2.52, 0.16), Vector3(x * 1.15, 1.26, z * 0.985), VetPortKit.IRON)
		for y in [0.08, 2.46]:
			s.box(Vector3(0.14, 0.14, 6.0), Vector3(x * 1.16, y, 0), VetPortKit.IRON)
	for z in [-1.0, 1.0]:
		for x in [-0.8, -0.3, 0.3, 0.8]:
			s.rod(Vector3(x, 0.12, z * 3.04), Vector3(x, 2.4, z * 3.04), 0.02, VetPortKit.STEEL, 6)
			for y in [0.4, 1.26, 2.12]:
				s.box(Vector3(0.09, 0.05, 0.07), Vector3(x, y, z * 3.025), VetPortKit.IRON, Vector3.ZERO, 0.0)
		s.box(Vector3(0.02, 2.2, 0.02), Vector3(0, 1.26, z * 3.0), VetPortKit.BLACK)
	s.pop(was)


# ================================================================ the gate, and the mast over it

func gate() -> void:
	var p := _plot("Gate", Vector3(0, 0, GATE_Z))
	var g := _plot("Gate floor", Vector3(0, 0, -41))
	VetPortKit.slab(g.ground, -9, 9, STREET[0], PAD.position.y, 0.0, VetPortKit.floor_paint("56657e", 0.42))
	var s := p.solid
	# the two islands, the post the arm turns on, the booth
	for e in [[-4.6, 3.2], [5.0, 3.8]]:
		s.box(Vector3(e[1], 0.14, 3.2), Vector3(e[0], 0.07, GATE_Z), VetPortKit.DEEP)
		s.box(Vector3(float(e[1]) + 0.02, 0.05, 3.22), Vector3(e[0], 0.10, GATE_Z), VetPortKit.HAZARD)
	solids.append([Vector3(-4.65, 1, GATE_Z), Vector3(3.3, 2, 3.2), 0.0])
	solids.append([Vector3(4.95, 1, GATE_Z), Vector3(3.9, 2, 3.2), 0.0])
	s.box(Vector3(0.42, 1.1, 0.42), Vector3(3.36, 0.68, GATE_Z), VetPortKit.DARK)
	s.box(Vector3(0.46, 0.08, 0.46), Vector3(3.36, 1.26, GATE_Z), VetPortKit.HAZARD)
	s.box(Vector3(0.2, 1.0, 0.2), Vector3(-3.16, 0.64, GATE_Z), VetPortKit.DARK)
	s.box(Vector3(0.3, 0.05, 0.16), Vector3(-3.1, 1.1, GATE_Z + 0.09), VetPortKit.IRON)
	s.box(Vector3(0.3, 0.05, 0.16), Vector3(-3.1, 1.1, GATE_Z - 0.09), VetPortKit.IRON)
	# booth: glass on three sides, a lamp, a seat nobody sits on
	var was := p.push(VetPortKit.put(Vector3(5.5, 0.14, GATE_Z)))
	s.box(Vector3(2.0, 1.0, 2.0), Vector3(0, 0.5, 0), VetPortKit.STONE)
	s.box(Vector3(2.06, 0.06, 2.06), Vector3(0, 1.02, 0), VetPortKit.DARK)
	for x in [-0.95, 0.95]:
		for z in [-0.95, 0.95]:
			s.box(Vector3(0.1, 1.5, 0.1), Vector3(x, 1.75, z), VetPortKit.DARK)
	s.box(Vector3(2.5, 0.16, 2.5), Vector3(0, 2.56, 0), VetPortKit.DARK)
	s.box(Vector3(2.3, 0.1, 2.3), Vector3(0, 2.68, 0), VetPortKit.IRON)
	var c := VetPortKit.paint(Color(0.6, 0.8, 1.0, 0.12))
	p.pane.quad(Vector3(-0.95, 1.05, 0.96), Vector3(0.95, 1.05, 0.96), Vector3(0.95, 2.5, 0.96), Vector3(-0.95, 2.5, 0.96), c)
	p.pane.quad(Vector3(0.95, 1.05, -0.96), Vector3(-0.95, 1.05, -0.96), Vector3(-0.95, 2.5, -0.96), Vector3(0.95, 2.5, -0.96), c)
	p.pane.quad(Vector3(-0.96, 1.05, -0.95), Vector3(-0.96, 1.05, 0.95), Vector3(-0.96, 2.5, 0.95), Vector3(-0.96, 2.5, -0.95), c)
	p.pane.quad(Vector3(0.96, 1.05, 0.95), Vector3(0.96, 1.05, -0.95), Vector3(0.96, 2.5, -0.95), Vector3(0.96, 2.5, 0.95), c)
	s.box(Vector3(1.6, 0.05, 0.5), Vector3(0, 1.06, 0.6), VetPortKit.STEEL)
	for i in 3:
		s.rod(Vector3(-0.5 + i * 0.46, 1.07, 0.55), Vector3(-0.5 + i * 0.46, 1.3, 0.52), 0.022, VetPortKit.IRON, 6)
		s.box(Vector3(0.34, 0.26, 0.04), Vector3(-0.5 + i * 0.46, 1.32, 0.5), VetPortKit.BLACK, Vector3(-12, 0, 0))
		s.box(Vector3(0.3, 0.22, 0.01), Vector3(-0.5 + i * 0.46, 1.32, 0.474), VetPortKit.paint(["5ab0d8", "d88a4a", "5ab0d8"][i], 0.4, 0, 0.9 if not night else 0.05), Vector3(-12, 180, 0), 0.0)
	s.box(Vector3(1.32, 0.05, 0.2), Vector3(0, 2.49, 0), VetPortKit.DARK)
	lamp_glass(Vector3(1.2, 0.04, 0.09), Vector3(5.5, 2.59, GATE_Z), Color("dff0ff"))
	p.pop(was)
	# the arm: striped, a weight at its back, lamps on it
	arm = Node3D.new()
	arm.name = "Arm"
	root.add_child(arm)
	arm.position = Vector3(3.36, 1.08, GATE_Z)
	var a := VetPortPile.new()
	for i in 12:
		a.box(Vector3(0.53, 0.13, 0.07), Vector3(-0.32 - i * 0.525, 0, -0.27), VetPortKit.paint("c9402c", 0.5) if i % 2 == 0 else VetPortKit.PAPER)
	a.box(Vector3(0.62, 0.34, 0.2), Vector3(0.42, 0, -0.27), VetPortKit.IRON)
	a.rod(Vector3(0, 0, -0.32), Vector3(0, 0, 0.26), 0.07, VetPortKit.STEEL, 12)
	for i in 6:
		a.rod(Vector3(-1.2 - i * 0.92, -0.06, -0.27), Vector3(-1.2 - i * 0.92, -0.52, -0.27), 0.012, VetPortKit.IRON, 5)
	a.rod(Vector3(-1.2, -0.52, -0.27), Vector3(-1.2 - 5 * 0.92, -0.52, -0.27), 0.012, VetPortKit.IRON, 5)
	a.commit(arm, VetPortKit.own(0.1), true, "Bar")
	for i in 2:
		var m := RoomDressing._emit([Color("ff3a20"), Color("4aff7a")][i], 3.0 if i == 0 else 0.02).duplicate() as StandardMaterial3D
		arm_lamps.append(m)
		for x in [-1.4, -3.4, -5.4]:
			VetKit.box(arm, Vector3(0.09, 0.07, 0.1), Vector3(x + i * 0.14, 0.09, -0.27), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate_box = solids.size()
	solids.append([Vector3(0, 1, GATE_Z - 0.27), Vector3(6.4, 2, 0.3), 0.0])
	if night:
		raise_arm(1.0)
	# signs
	s.box(Vector3(3.0, 0.8, 0.1), Vector3(0, 5.0, GATE_Z - 0.4), VetPortKit.DARK)
	s.box(Vector3(7.0, 0.16, 0.24), Vector3(0, 5.5, GATE_Z - 0.4), VetPortKit.DARK)
	for x in [-3.2, -1.2, 1.2, 3.2]:           # (the mast's beam behind it carries it)
		s.rod(Vector3(x, 4.85, MAST_Z + 2.27), Vector3(x, 5.5 if absf(x) > 2.0 else 4.85, GATE_Z - 0.4), 0.035, VetPortKit.STEEL, 6)
	VetKit.words(p.node, "PORT 4  ·  CHALEYDONIA", Vector3(0, 5.14, GATE_Z - 0.34), 0, 0.0052, Color("cfe8ff"), 48, 1.1 if not night else 0.5)
	VetKit.words(p.node, "PERMITS", Vector3(0, 4.82, GATE_Z - 0.34), 0, 0.0052, Color("ffb070"), 48, 1.3 if not night else 0.5)
	VetKit.words(p.node, "DEPARTURES", Vector3(0, 5.0, GATE_Z - 0.46), 180, 0.0062, Color("cfe8ff"), 48, 1.1 if not night else 0.5)
	_mast()
	# walls between the gate and the first houses
	for e in [-1.0, 1.0]:
		var w := _plot("Port wall", Vector3(e * 8, 0, -42))
		w.solid.box(Vector3(2.4, 3.2, 8.6), Vector3(e * 7.9, 1.6, -42.0), VetPortKit.STONE)
		w.solid.box(Vector3(2.6, 0.14, 8.7), Vector3(e * 7.9, 3.24, -42.0), VetPortKit.PALE)
		for k in 3:
			w.solid.rod(Vector3(e * 6.62, 0.6 + k * 0.24, -45.9), Vector3(e * 6.62, 0.6 + k * 0.24, -38.2), 0.06, [VetPortKit.IRON, VetPortKit.BRASS, VetPortKit.STEEL][k], 8)
		for z in [-39.4, -42.0, -44.6]:
			w.solid.box(Vector3(0.12, 0.9, 0.2), Vector3(e * 6.64, 0.84, z), VetPortKit.DARK)
		solids.append([Vector3(e * 7.8, 1, -42.0), Vector3(2.7, 2, 8.8), 0.0])
	VetWayYard.yard(self)             # (behind the fence, left of the gate)
	if not night:
		var l := VetPortKit.beam(root, Vector3(0, 5.6, GATE_Z + 0.4), Vector3(0, 0, GATE_Z + 1.2), Color("ffd2a0"), 7.5, 58, 10.0, true, 36)
		l.distance_fade_shadow = 16.0
		VetPortKit.light(root, Vector3(5.5, 2.4, GATE_Z), Color("cfe6ff"), 1.4, 5.0, false, 30)
		# (and from this side of it: you see from the ramp who stands there)
		VetPortKit.light(root, Vector3(0.2, 3.6, GATE_Z + 4.4), Color("ffd2a0"), 1.9, 6.5, false, 34)
		glows.append([Vector3(0, 5.44, GATE_Z - 0.3), 0.9, Color("ffd2a0")])
	s.box(Vector3(0.56, 0.1, 0.34), Vector3(0, 5.44, GATE_Z - 0.3), VetPortKit.DARK)
	lamp_glass(Vector3(0.46, 0.05, 0.13), Vector3(0, 5.375, GATE_Z - 0.3), Color("ffe4c0"), Vector3.DOWN, 2.4)


## The comms mast stands with its four legs over the way into town.
func _mast() -> void:
	var p := _plot("Mast", Vector3(0, 3, MAST_Z))
	var q := _plot("Mast top", Vector3(0, 14, MAST_Z))
	var s := p.solid
	var foot := func(sx: float, sz: float, y: float) -> Vector3:
		var u := y / 17.0
		return Vector3(sx * lerpf(5.15, 1.9, u), y, MAST_Z + sz * lerpf(2.5, 1.7, u))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			s.box(Vector3(1.0, 0.9, 1.0), Vector3(sx * 5.15, 0.45, MAST_Z + sz * 2.5), VetPortKit.DEEP)
			s.box(Vector3(0.7, 0.1, 0.7), Vector3(sx * 5.13, 0.95, MAST_Z + sz * 2.5), VetPortKit.IRON)
			posts.append([Vector3(sx * 5.15, 0, MAST_Z + sz * 2.5), 0.62])
			for k in 4:
				var pile := s if k < 2 else q.solid
				pile.rod(foot.call(sx, sz, 0.8 + k * 4.05), foot.call(sx, sz, 0.8 + (k + 1) * 4.05), 0.17 - k * 0.018, VetPortKit.STEEL, 8, 0.17 - (k + 1) * 0.018)
				pile.lathe([[0.0, 0.1], [0.24, 0.1], [0.24, -0.1], [0.0, -0.1]], foot.call(sx, sz, 0.8 + (k + 1) * 4.05), VetPortKit.IRON, 16)
	for k in 4:
		var y0 := 0.8 + k * 4.05
		var y1 := y0 + 4.05
		var pile := s if k < 2 else q.solid
		for e in [[[-1.0, -1.0], [-1.0, 1.0]], [[1.0, -1.0], [1.0, 1.0]], [[-1.0, -1.0], [1.0, -1.0]], [[-1.0, 1.0], [1.0, 1.0]]]:
			var a: Array = e[0]
			var b: Array = e[1]
			pile.rod(foot.call(a[0], a[1], y1), foot.call(b[0], b[1], y1), 0.07, VetPortKit.STEEL, 6)
			if k == 0 and a[1] == b[1]:
				continue            # (that's the way through)
			pile.rod(foot.call(a[0], a[1], y0), foot.call(b[0], b[1], y1), 0.045, VetPortKit.IRON, 6)
			pile.rod(foot.call(b[0], b[1], y0), foot.call(a[0], a[1], y1), 0.045, VetPortKit.IRON, 6)
	# the cable that goes up it, a ladder, dishes, a deck
	for i in 3:
		q.solid.cable([Vector3(-5.6 + i * 0.12, -0.05, MAST_Z + 1.6), foot.call(-1.0, 1.0, 4.0) + Vector3(-0.2 - i * 0.08, 0, 0), foot.call(-1.0, 1.0, 10.0) + Vector3(-0.2 - i * 0.08, 0, 0), foot.call(-1.0, 1.0, 16.8)], 0.035, VetPortKit.RUBBER, 0.0, 5)
	q.solid.box(Vector3(5.0, 0.16, 4.4), Vector3(0, 17.05, MAST_Z), VetPortKit.IRON)
	for e in [-1.0, 1.0]:
		q.solid.rod(Vector3(e * 2.5, 18.1, MAST_Z - 2.2), Vector3(e * 2.5, 18.1, MAST_Z + 2.2), 0.03, VetPortKit.HAZARD, 6)
		q.solid.rod(Vector3(-2.5, 18.1, MAST_Z + e * 2.2), Vector3(2.5, 18.1, MAST_Z + e * 2.2), 0.03, VetPortKit.HAZARD, 6)
	for e in [[Vector3(2.9, 9.4, MAST_Z + 1.8), Vector3(0.7, 0.2, 0.9), 1.0], [Vector3(-2.7, 12.6, MAST_Z + 1.2), Vector3(-0.8, 0.1, 0.6), 0.75], [Vector3(1.6, 14.5, MAST_Z + 2.0), Vector3(0.1, 0.35, 1.0), 0.6]]:
		var y: Vector3 = (e[1] as Vector3).normalized()
		var x := y.cross(Vector3.UP).normalized()
		q.solid.lathe([[0.0, 0.02], [0.4, 0.08], [0.75, 0.24], [0.95, 0.42], [0.98, 0.42], [0.78, 0.2], [0.42, 0.02], [0.0, -0.05]].map(func(l): return [l[0] * e[2], l[1] * e[2]]), e[0], VetPortKit.PALE, 20, Basis(x, y, x.cross(y)))
		q.solid.rod(e[0], (e[0] as Vector3) + y * 0.8 * e[2], 0.02, VetPortKit.IRON, 5)
	var tower := EnvProps.named("props/pylon.glb", "Tower")
	if tower != null:
		root.add_child(tower)
		tower.position = Vector3(0, 16.4, MAST_Z)
		for m in tower.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# its red lamps
	for y in [17.4, 40.0, 69.0]:
		glows.append([Vector3(0, y, MAST_Z + (2.3 if y < 20 else 0.6)), 1.6 + y * 0.05, Color("ff3a20")])


## 0 down, 1 up. (The lamps on it go from red to green.)
func raise_arm(k: float) -> void:
	arm.rotation.z = -deg_to_rad(84.0) * k
	(arm_lamps[0] as StandardMaterial3D).emission_energy_multiplier = lerpf(3.0, 0.02, smoothstep(0.75, 0.95, k))
	(arm_lamps[1] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.02, 3.0, smoothstep(0.75, 0.95, k))


# ================================================================ the street

## The houses. [side (-1 left), middle z, bays, tower height (0 = none), opts]
func _lots() -> Array:
	var r := VetPortKit.CLOTH_RED
	var w := VetPortKit.CLOTH_CREAM
	var teal := VetPortKit.paint("2d5570", 0.95)
	var ochre := VetPortKit.paint("9a7a34", 0.95)
	var plum := VetPortKit.paint("5a3550", 0.95)
	return [
		[-1, -50.4, [["shutter", 3.4], ["open", 3.2], ["door", 1.4]], 46.0, {"sign": "SPEEDER REPAIRS", "room": "parts", "deep": 3.3, "wall": Color("7a6a58"), "awning": [ochre, w], "awning_x": 0.9, "awning_w": 3.2}],
		[-1, -61.2, [["wall", 1.8], ["window", 1.8], ["gate", 1.8], ["window", 1.8], ["wall", 1.6]], 0.0, {"room": "hall", "sign": "14", "sign_lit": 0.8, "light": Color("ffd09a"), "wall": Color("7f8a80")}],
		[-1, -73.4, [["window", 3.0], ["door", 1.4], ["window", 3.0], ["vent", 1.4]], 54.0, {"sign": "CRYSTAL CUTTER", "room": "crystals", "deep": 3.3, "wall": Color("33425e"), "light": Color("a8dcff"), "sign_col": Color("bfeaff"), "awning": [teal, w]}],
		[-1, -83.0, [["shutter", 2.6], ["wall", 2.0], ["shutter", 2.6], ["wall", 1.6]], 38.0, {"sign": "TO LET", "sign_lit": 0.35}],
		[-1, -93.8, [["wall", 1.4], ["open", 6.4], ["door", 1.4], ["wall", 1.4]], 70.0, {"sign": "TEA", "sign_lit": 1.6, "room": "tea", "deep": 3.0, "wall": Color("8a5a3a"), "light": Color("ffb468"), "awning": [r, w], "awning_x": -0.7, "awning_w": 6.6}],
		[1, -50.6, [["door", 1.4], ["window", 3.4], ["window", 3.0], ["wall", 1.4]], 58.0, {"sign": "LAMPS & FILTERS", "room": "lamps", "deep": 3.3, "wall": Color("6a5048"), "awning": [plum, w], "awning_w": 6.2}],
		[1, -61.0, [["window", 2.8], ["door", 1.5], ["window", 2.8], ["wall", 2.4]], 0.0, {"sign": "WATER OFFICE", "room": "water", "wall": Color("6f8f98"), "light": Color("cfeaff"), "sign_col": Color("a8e0ff")}],
		[1, -71.4, [["wall", 1.6], ["open", 3.2], ["window", 2.4], ["door", 1.4]], 66.0, {"sign": "DROID REPAIRS", "room": "droids", "deep": 3.3, "wall": Color("6d6450"), "light": Color("ffd8a8")}],
		[1, -84.0, [["shutter", 2.4], ["door", 1.4], ["window", 2.8], ["wall", 2.0], ["vent", 2.4]], 50.0, {"sign": "ROOTS & GREENS", "sign_x": -0.4, "room": "greens", "deep": 3.3, "wall": Color("7a7a56"), "light": Color("ffe0a8"), "awning": [VetPortKit.paint("47663c", 0.95), w], "awning_x": -0.4, "awning_w": 3.0}],
		[1, -93.3, [["wall", 1.6], ["shutter", 3.0], ["wall", 2.6]], 57.0, {"sign": "BATHS  ·  CLOSED", "sign_lit": 0.4}],
		[1, -100.6, [["wall", 1.2], ["door", 1.4], ["window", 2.8], ["wall", 1.2]], 44.0, {"sign": "TAILOR", "room": "cloth", "wall": Color("8a7460"), "awning": [teal, w], "awning_w": 4.6}],
		[-1, -101.7, [["vent", 2.2], ["wall", 2.2]], 36.0, {}],
	]


func street(until := -104.0) -> void:
	# the road, plot by plot
	var z := float(STREET[0])
	var i := 0
	while z > until + 0.1:
		var z1 := maxf(z - 9.67, float(STREET[1]))
		var g := _plot("Road", Vector3(0, 0, (z + z1) / 2.0))
		VetPortKit.slab(g.ground, -KERB, KERB, z1, z, 0.0, VetPortKit.floor_paint(Color("51617c").lightened(rng.randf_range(-0.04, 0.04)), 0.44))
		for s in [-1.0, 1.0]:
			VetPortKit.slab(g.ground, minf(s * (KERB + 0.24), s * (FRONT + 0.4)), maxf(s * (KERB + 0.24), s * (FRONT + 0.4)), z1, z, PAVE, VetPortKit.floor_paint(Color("66789a").lightened(rng.randf_range(-0.05, 0.03)), 0.36, true))
			_kerb(g.solid, Vector3(s * KERB, 0, z), Vector3(s * KERB, 0, z1), s)
		for k in 5:
			g.solid.box(Vector3(KERB * 2.0, 0.006, 0.035), Vector3(0, 0.001, z - 0.9 - k * 1.93), VetPortKit.BLACK, Vector3.ZERO, 0.0)
		if i % 2 == 0:
			var at := Vector3(rng.randf_range(-1.4, 1.4), 0.0, z - rng.randf_range(3.0, 6.0))
			g.solid.lathe([[0.0, 0.012], [0.36, 0.012], [0.4, 0.0]], at, VetPortKit.IRON, 20)
			for k in 5:
				g.solid.box(Vector3(0.5, 0.004, 0.05), at + Vector3(0, 0.014, -0.2 + k * 0.1), VetPortKit.BLACK, Vector3.ZERO, 0.0)
		for s in [-1.0, 1.0]:       # gullies
			g.solid.box(Vector3(0.34, 0.01, 0.6), Vector3(s * (KERB - 0.2), 0.004, z - 5.0 - s), VetPortKit.BLACK, Vector3.ZERO, 0.0)
			for k in 6:
				g.solid.box(Vector3(0.34, 0.012, 0.03), Vector3(s * (KERB - 0.2), 0.006, z - 4.75 - s - k * 0.1), VetPortKit.IRON, Vector3.ZERO, 0.0)
		z = z1
		i += 1
	for l in _lots():
		if float(l[1]) > until:
			_lot(l[0], l[1], l[2], l[3], l[4])
	_street_lamps(until)
	_street_things(until)
	VetPortDress.street(self, _lots(), until)


func _kerb(s: VetPortPile, a: Vector3, b: Vector3, side: float) -> void:
	var mid := (a + b) / 2.0
	var l := a.distance_to(b)
	var along := absf(b.z - a.z) > absf(b.x - a.x)
	var out := Vector3(side, 0, 0) if along else Vector3(0, 0, side)
	s.box(Vector3(0.26, PAVE + 0.1, l) if along else Vector3(l, PAVE + 0.1, 0.26), mid + out * 0.12 + Vector3(0, PAVE / 2.0 - 0.042, 0), VetPortKit.PALE, Vector3.ZERO, 0.03)
	# (lengths of light in a rail that is let into it, clamped down between two of them)
	var top := mid + out * 0.055 + Vector3(0, PAVE + 0.011, 0)
	s.box(Vector3(0.062, 0.008, l) if along else Vector3(l, 0.008, 0.062), top, VetPortKit.IRON, Vector3.ZERO, 0.0)
	var go := (b - a).normalized()
	var n := maxi(1, roundi(l / 1.93))
	for k in n:
		s.box(Vector3(0.026, 0.012, l / n - 0.16) if along else Vector3(l / n - 0.16, 0.012, 0.026), top + go * (l * ((k + 0.5) / n - 0.5)) + Vector3(0, 0.001, 0), VetPortKit.paint("5fbfee", 0.4, 0.0, 0.62 if not night else 0.2), Vector3.ZERO, 0.0)


func _lot(side: float, z: float, bays: Array, tall: float, opts: Dictionary) -> void:
	var p := _plot("House", Vector3(side * 5.0, 1, z))
	var xf := VetPortKit.put(Vector3(side * FRONT, PAVE, z), -side * 90.0)
	_house(p, xf, bays, tall, opts)


## One house: its front, the light in it, the tower on top.
func _house(p: VetPortKit.Plot, xf: Transform3D, bays: Array, tall: float, opts: Dictionary, solid := true) -> Dictionary:
	if night:
		opts = opts.duplicate()
		opts.light = Color("37486a")
		opts.erase("room")
		opts.sign_lit = 0.25
	var got := VetPortKit.front(p, xf, bays, opts, rng)
	shines.append_array(got.shines)
	var w: float = got.wide
	# (homes have a floor of windows over the doors, and the tower on top of that)
	var foot: float = opts.get("storey", 4.2)
	if opts.has("storey"):
		VetWayCourt.upper(p, xf, w, 4.1, foot, opts, rng, night)
	if got.has("light") and not night:
		VetPortKit.light(root, got.light, opts.get("light", VetPortKit.WARM_LIGHT), 3.4, 8.0, false, 26)
	if solid:
		solids.append([xf * Vector3(0, 0, -1.55), Vector3(w, 2, 3.5), rad_to_deg(xf.basis.get_euler().y)])
	if tall > 0.0:
		var c := VetPortPile.new()
		var r := w * 0.60
		var turn := xf.basis.get_euler().y + PI / 6.0
		var off := rng.randf_range(-0.4, 0.4)
		var mid := xf * Vector3(off, foot, -r * 0.98 - 0.1)
		var tilt := c.tower(rng, mid, r, tall, 6, 0.015, 0.95 if not night else 0.5, 1.0, turn)
		if rng.randf() < 0.7:
			c.tower(rng, xf * Vector3(rng.randf_range(-0.5, 0.5) * w, foot, -r * 2.0), r * 0.6, tall * rng.randf_range(0.5, 1.4), 5, 0.06, 0.9 if not night else 0.5)
		c.commit(p.node, VetPortKit.city_mat(1.0), false, "Tower")
		if rng.randf() < 0.55 and not opts.has("storey"):
			# (flat on the tower's front, which goes back to the right and leans in a little)
			var up := 6.6 - foot
			var rr := r * (1.0 - 0.06 * (up + 1.0) / (tall - r * 2.1 + 1.0))
			var x := rng.randf_range(-0.2, 0.2) * w - off
			var on := Vector3(x, up, rr * remap(x / rr, -0.565, 0.475, 0.9786, 0.8227) - 0.03)
			VetPortKit.balcony(p.solid, Transform3D(tilt * xf.basis * Basis(Vector3.UP, atan(0.15)), mid + tilt * (xf.basis * on)), 2.2, rng, rng.randf() < 0.7 and not night)
	return got


func _street_lamps(until: float) -> void:
	var z := -48.6
	var s := -1.0
	var n := 0
	while z > maxf(until, -103.0):
		var p := _plot("Lamp", Vector3(s * 3.9, 0, z))
		_lamp(p, Vector3(s * 3.86, PAVE, z), 90.0 if s > 0 else -90.0, n % 2 == 0)
		z -= 7.6
		s = -s
		n += 1


## A lamp at the kerb and what it lights. shadow: it throws some.
func _lamp(p: VetPortKit.Plot, at: Vector3, yaw: float, shadow := true, dead := false) -> void:
	var top := VetPortKit.post_lamp(p, at, yaw, rng, 3.05)
	posts.append([at, 0.16])
	if dead:
		return
	var k := 1.0 if not night else 0.55
	var l := VetPortKit.beam(root, top + Vector3(0, 0.1, 0), at + Vector3(0, -0.2, 0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -0.9), VetPortKit.COLD_LIGHT, 9.0 * k, 68, 9.5, shadow, 32)
	l.spot_attenuation = 1.1
	VetPortKit.light(root, top + Vector3(0, 0.15, 0), VetPortKit.COLD_LIGHT, 2.6 * k, 7.5, false, 26)
	lamps.append(l)
	glows.append([top, 1.5, Color("bfe8ff") * k])


func _street_things(until: float) -> void:
	# steps before number 14, where the man sits
	var a := _plot("Steps", Vector3(-5.5, 0, -61.2))
	for k in 2:
		a.solid.box(Vector3(0.76 - k * 0.28, 0.2, 2.2), Vector3(-6.0 + (0.76 - k * 0.28) / 2.0 + 0.02, PAVE + 0.1 + k * 0.2, -61.2), VetPortKit.PALE if k else VetPortKit.STONE)
	solids.append([Vector3(-5.55, 1, -61.2), Vector3(0.95, 2, 2.2), 0.0])
	a.solid.box(Vector3(0.24, 0.12, 0.2), Vector3(-5.94, 2.62, -61.2), VetPortKit.DARK)
	a.solid.rod(Vector3(-5.96, 2.66, -61.2), Vector3(-5.96, 3.06, -61.2), 0.02, VetPortKit.DARK, 6)
	lamp_glass(Vector3(0.09, 0.05, 0.16), Vector3(-5.9, 2.55, -61.2), Color("ffc27a"))
	if not night:
		VetPortKit.light(root, Vector3(-5.6, 2.45, -61.2), VetPortKit.WARM_LIGHT, 2.4, 4.5, false, 24)
		glows.append([Vector3(-5.86, 2.5, -61.2), 0.7, VetPortKit.WARM_LIGHT])
	# the water that isn't there: the tap, and what they brought for it
	var b := _plot("Tap", Vector3(4.8, 0, -60))
	VetPortKit.standpipe(b.solid, VetPortKit.put(Vector3(5.35, PAVE, -59.3), -90))
	solids.append([Vector3(5.35, 1, -59.3), Vector3(0.95, 2, 1.6), 0.0])
	glows.append([Vector3(5.35, 1.8, -59.3), 0.35, Color("ff5a38")])
	for e in [[4.74, -58.33, 0], [5.08, -58.2, 1], [4.74, -61.16, 2], [5.08, -61.3, 0], [5.42, -61.14, 1], [5.4, -57.95, 2]]:
		VetPortKit.jug(b.solid, VetPortKit.put(Vector3(e[0], PAVE, e[1]), rng.randf() * 360), VetPortKit.paint(["4f7fa0", "8a7a4a", "7a8a90"][e[2]], 0.4))
	solids.append([Vector3(5.1, 1, -58.15), Vector3(1.0, 2, 0.6), 0.0])
	solids.append([Vector3(5.1, 1, -61.22), Vector3(1.0, 2, 0.45), 0.0])
	VetPortKit.poster(b, VetPortKit.put(Vector3(5.12, PAVE + 0.98, -59.3), -90), 0.001, 0.001, "OFF\nUNTIL\n06:00", Color("cfc6ae"), Color("9a2a1c"), 0.0012)
	# alleys: what stands in them, and that you can't go in
	for e in [[-1.0, -67.3, 1.7], [1.0, -77.1, 1.4]]:
		if float(e[1]) < until:
			continue
		var c := _plot("Alley", Vector3(e[0] * 7, 0, e[1]))
		var x: float = e[0] * FRONT
		VetPortKit.slab(c.ground, minf(x, x + e[0] * 8.0), maxf(x, x + e[0] * 8.0), e[1] - e[2], e[1] + e[2], PAVE - 0.004, VetPortKit.floor_paint("48566e", 0.5))
		c.solid.box(Vector3(0.3, 5.0, e[2] * 2.0), Vector3(x + e[0] * 8.0, 2.5, e[1]), VetPortKit.DEEP)
		c.solid.box(Vector3(0.05, 0.05, e[2] * 2.0 - 0.6), Vector3(x + e[0] * 0.4, PAVE + 1.0, e[1]), VetPortKit.HAZARD)
		for k in 4:
			c.solid.rod(Vector3(x + e[0] * 0.4, PAVE, e[1] - e[2] + 0.5 + k * (e[2] * 2.0 - 1.0) / 3.0), Vector3(x + e[0] * 0.4, PAVE + 1.02, e[1] - e[2] + 0.5 + k * (e[2] * 2.0 - 1.0) / 3.0), 0.024, VetPortKit.DARK, 6)
		solids.append([Vector3(x + e[0] * 0.4, 1, e[1]), Vector3(0.3, 2, float(e[2]) * 2.0 + 0.6), 0.0])
		VetPortKit.bin(c.solid, VetPortKit.put(Vector3(x + e[0] * 1.3, PAVE, e[1] - 0.9)))
		VetPortKit.bin(c.solid, VetPortKit.put(Vector3(x + e[0] * 1.4, PAVE, e[1] - 0.3), 30))
		VetPortKit.crate(c.solid, VetPortKit.put(Vector3(x + e[0] * 2.4, PAVE, e[1] + 1.0), 14), Vector3(1.0, 0.7, 0.7))
		VetPortKit.crate(c.solid, VetPortKit.put(Vector3(x + e[0] * 2.5, PAVE + 0.7, e[1] + 1.0), -8), Vector3(0.7, 0.5, 0.6))
		VetPortKit.washing(c.solid, Vector3(x + e[0] * 1.6, 3.9, e[1] - e[2] - 0.01), Vector3(x + e[0] * 1.9, 3.8, e[1] + e[2] + 0.01), rng)
		VetPortKit.washing(c.solid, Vector3(x + e[0] * 4.2, 4.0, e[1] + e[2] + 0.01), Vector3(x + e[0] * 4.0, 4.1, e[1] - e[2] - 0.01), rng)
		for k in 3:
			c.solid.rod(Vector3(x + e[0] * (1.0 + k * 0.4), PAVE, e[1] - e[2] + 0.1), Vector3(x + e[0] * (1.0 + k * 0.4), 4.2, e[1] - e[2] + 0.1), 0.05, [VetPortKit.IRON, VetPortKit.STEEL, VetPortKit.BRASS][k], 7)
		crystals(Vector3(x + e[0] * 6.4, PAVE, e[1]), 2.6, e[1] * 40.0)
		if not night:
			VetPortKit.light(root, Vector3(x + e[0] * 5.2, 1.6, e[1]), Color("58c0ff"), 1.7, 6.0, false, 24)
	# a crystal in a tub here and there, by the wall (what grew between the houses has been cleared: pipes go there)
	for e in [[1.0, -66.45, 0.4], [-1.0, -78.1, 0.38], [1.0, -97.0, 0.36]]:
		if float(e[1]) > until:
			tub(_plot("Shards", Vector3(e[0] * 5.4, 0, e[1])).solid, Vector3(e[0] * 5.38, PAVE, e[1]), e[2], float(e[1]) * 60.0)
	# benches, tubs, bins, boxes of goods before the shops
	var f := _plot("Things 1", Vector3(-5, 0, -56))
	VetPortKit.bench(f.solid, VetPortKit.put(Vector3(-5.35, PAVE, -57.4), 90), 1.7)
	solids.append([Vector3(-5.38, 1, -57.4), Vector3(0.62, 2, 1.8), 0.0])
	VetPortKit.bin(f.solid, VetPortKit.put(Vector3(-5.6, PAVE, -64.0)))
	posts.append([Vector3(-5.6, 0, -64.0), 0.26])
	var h := _plot("Things 2", Vector3(5, 0, -50))
	for k in 4:
		VetPortKit.crate(h.solid, VetPortKit.put(Vector3(5.6, PAVE + (0.42 if k == 3 else 0.0), -47.5 - (k % 3) * 0.72), k * 7), Vector3(0.6, 0.42, 0.6), VetPortKit.WOOD)
	solids.append([Vector3(5.6, 1, -48.2), Vector3(0.75, 2, 2.2), 0.0])
	if until < -70.0:
		var j := _plot("Things 3", Vector3(5, 0, -70))
		VetPortKit.bench(j.solid, VetPortKit.put(Vector3(5.4, PAVE, -80.9), -90), 1.8)
		solids.append([Vector3(5.42, 1, -80.9), Vector3(0.62, 2, 1.9), 0.0])
		_vending(j, VetPortKit.put(Vector3(5.66, PAVE, -88.4), -90))
		var t := _plot("Tea", Vector3(-5, 0, -94))
		for k in 5:
			var at := Vector3(-5.12, PAVE, -91.2 - k * 1.12)
			t.solid.lathe([[0.0, 0.62], [0.17, 0.62], [0.18, 0.58], [0.16, 0.55], [0.03, 0.54], [0.03, 0.06], [0.17, 0.03], [0.18, 0.0]], at, VetPortKit.BRASS if k % 2 else VetPortKit.IRON, 26)
			t.solid.lathe([[0.0, 0.66], [0.15, 0.66], [0.17, 0.62]], at, VetPortKit.paint("7a3326", 0.8), 26)
			# (a ring to put your boots on)
			t.solid.lathe([[0.195, 0.262], [0.215, 0.25], [0.195, 0.238], [0.195, 0.262]], at, VetPortKit.IRON, 28)
			for q in 3:
				var turn := TAU * q / 3.0 + k
				t.solid.rod(at + Vector3(0, 0.25, 0), at + Vector3(sin(turn) * 0.2, 0.25, cos(turn) * 0.2), 0.008, VetPortKit.IRON, 5)
			posts.append([at, 0.18])
		tub(t.solid, Vector3(-5.3, PAVE, -88.9), 0.44, 20.0)
		dust_at = Vector3(-4.75, 2.45, -93.1)
		# posters on the house that's to let
		for e in [[-81.76, 1.7, "CURFEW\n22:00", "b8402e", "f0e2c0", 0.0030], [-82.62, 1.62, "WORK\nAT THE PITS", "c9b06a", "2a2420", 0.0020], [-86.55, 1.65, "KEEP\nQUIET", "33506a", "dfe8ee", 0.0034]]:
			VetPortKit.poster(t, VetPortKit.put(Vector3(-6.012, PAVE + e[1], e[0]), 90 + rng.randf_range(-0.4, 0.4)), 0.7, 0.95, e[2], Color(e[3]), Color(e[4]), e[5])
		# speeders at the kerb
		thing("speeder_a", Vector3(-2.1, 0, -76.6), 180.0)
		thing("speeder_b", Vector3(2.55, 0, -53.6), 1.0)
		thing("speeder_bike", Vector3(2.62, 0, -85.3), 3.0)
		thing("speeder_c", Vector3(2.5, 0, -89.7), 179.0)
	# lines across, with little lamps on some of them
	for e in [[-54.6, 5.4, true, 0.7, 0.3], [-66.5, 6.2, false, 1.3, 1.1], [-79.6, 5.6, true, 0.7, 0.6], [-90.4, 6.4, false, 0.7, 0.9], [-99.0, 5.5, true, 0.4, 0.6]]:
		if float(e[0]) < until:
			continue
		# (from a pole on the edge of the one roof to a pole on the other)
		var c := _plot("Lines", Vector3(0, 4, e[0]))
		var x0 := Vector3(-FRONT + 0.1, e[1], float(e[0]) + float(e[3]))
		var x1 := Vector3(FRONT - 0.1, float(e[1]) - 0.3, float(e[0]) - float(e[4]))
		c.solid.cable([x0, x1], 0.012, VetPortKit.BLACK, 0.5, 4)
		c.solid.cable([x0 + Vector3(0, 0.4, 0), x1 + Vector3(0, 0.5, 0)], 0.018, VetPortKit.BLACK, 0.35, 4)
		for q: Vector3 in [x0, x1]:
			c.solid.rod(Vector3(q.x, 4.2, q.z), q + Vector3(0, 0.62, 0), 0.034, VetPortKit.IRON, 7, 0.024)
			c.solid.lathe([[0.0, 0.05], [0.07, 0.05], [0.1, 0.0]], Vector3(q.x, 4.225, q.z), VetPortKit.DARK, 8)
			for y in [0.0, 0.4 if q.x < 0.0 else 0.5]:
				c.solid.lathe([[0.0, 0.04], [0.045, 0.03], [0.045, -0.03], [0.0, -0.04]], q + Vector3(0, y, 0), VetPortKit.PALE, 12)
		if e[2]:
			for k in 9:
				var u := (k + 0.5) / 9.0
				var at := x0.lerp(x1, u) - Vector3(0, 0.5 * 4.0 * u * (1.0 - u) + 0.12, 0)
				var col := [Color("ffb060"), Color("ff7a50"), Color("ffd890"), Color("8fd8ff")][k % 4] as Color
				c.solid.rod(at + Vector3(0, 0.12, 0), at + Vector3(0, 0.05, 0), 0.006, VetPortKit.BLACK, 4)
				c.solid.lathe([[0.0, 0.07], [0.06, 0.05], [0.075, 0.0], [0.05, -0.07], [0.0, -0.08]], at, VetPortKit.paint(col, 0.6, 0, 1.5 if not night else 0.03), 8)
				if not night:
					glows.append([at, 0.42, col])


func _vending(p: VetPortKit.Plot, xf: Transform3D) -> void:
	var s := p.solid
	var was := p.push(xf)
	var blue := VetPortKit.paint("2f5a78", 0.45, 0.3)
	s.box(Vector3(1.0, 1.85, 0.42), Vector3(0, 0.925, -0.14), blue)
	# the door: a frame round what it sells, which stands lit behind a pane
	s.box(Vector3(0.05, 1.83, 0.27), Vector3(-0.465, 0.925, 0.21), blue, Vector3.ZERO, 0.0)
	s.box(Vector3(0.29, 1.83, 0.27), Vector3(0.345, 0.925, 0.21), blue, Vector3.ZERO, 0.0)
	s.box(Vector3(0.64, 0.51, 0.27), Vector3(-0.12, 0.265, 0.21), blue, Vector3.ZERO, 0.0)
	s.box(Vector3(0.64, 0.12, 0.27), Vector3(-0.12, 1.78, 0.21), blue, Vector3.ZERO, 0.0)
	s.box(Vector3(0.64, 1.2, 0.01), Vector3(-0.12, 1.12, 0.077), VetPortKit.paint("bfe6ff", 0.6, 0, 0.22 if not night else 0.02), Vector3.ZERO, 0.0)
	for y in 4:
		s.box(Vector3(0.64, 0.015, 0.2), Vector3(-0.12, 0.529 + y * 0.29, 0.185), VetPortKit.STEEL, Vector3.ZERO, 0.0)
		for x in 4:
			s.lathe([[0.0, 0.17], [0.03, 0.17], [0.045, 0.12], [0.045, 0.0]], Vector3(-0.35 + x * 0.155, 0.537 + y * 0.29, 0.2), VetPortKit.paint([Color("c84a30"), Color("e0b850"), Color("4a8a6a"), Color("d8d8d0")][(x + y) % 4], 0.35, 0.1, 0.25 if not night else 0.02), 14)
	p.pane.quad(Vector3(-0.44, 0.52, 0.335), Vector3(0.2, 0.52, 0.335), Vector3(0.2, 1.72, 0.335), Vector3(-0.44, 1.72, 0.335), VetPortKit.paint(Color(0.6, 0.8, 1.0, 0.1)))
	s.box(Vector3(0.18, 0.5, 0.03), Vector3(0.35, 1.2, 0.35), VetPortKit.DARK)
	s.box(Vector3(0.12, 0.05, 0.02), Vector3(0.35, 1.36, 0.36), VetPortKit.paint("9bffb0", 0.4, 0, 0.8 if not night else 0.05))
	s.box(Vector3(0.6, 0.18, 0.03), Vector3(-0.12, 0.3, 0.342), VetPortKit.BLACK)
	p.pop(was)
	var g := xf.basis * Vector3(0.56, 0.03, 0.06)
	lamp_glass(g.abs(), xf * Vector3(-0.12, 1.705, 0.28), Color("d8f0ff"), Vector3.DOWN, 1.5)
	shines.append([xf * Vector3(-0.12, 1.12, 0.36), xf.basis.z, 0.31, 0.6, Color("bfe6ff"), 0.9])
	if not night:
		VetPortKit.light(root, xf * Vector3(0, 1.2, 0.9), Color("bfe6ff"), 0.9, 3.2, false, 18)
	solids.append([xf * Vector3(0, 0.5, 0), Vector3(1.05, 2, 0.8), rad_to_deg(xf.basis.get_euler().y)])


# ================================================================ the square

func square() -> void:
	for ix in 3:
		for iz in 3:
			var x0 := SQUARE.position.x + ix * SQUARE.size.x / 3.0
			var z0 := SQUARE.position.y + iz * SQUARE.size.y / 3.0
			var g := _plot("Square", Vector3(x0 + 4.3, 0, z0 + 3.8))
			VetPortKit.slab(g.ground, x0, x0 + SQUARE.size.x / 3.0, z0, z0 + SQUARE.size.y / 3.0, 0.0, VetPortKit.floor_paint(Color("5f7190").lightened(rng.randf_range(-0.03, 0.03)), 0.42, true))
	var e := _plot("Edge", Vector3(0, 0, -104))
	for s in [-1.0, 1.0]:
		_kerb(e.solid, Vector3(s * KERB, 0, float(STREET[1])), Vector3(s * (FRONT + 0.3), 0, float(STREET[1])), 1.0)
	# round it: the tailor's other side, two houses west, two north
	var t := VetPortKit.paint("2d5570", 0.95)
	_house(_plot("House", Vector3(11, 1, -105)), VetPortKit.put(Vector3(11, 0, -104.0), 180), [["window", 3.0], ["door", 1.4], ["window", 2.6], ["wall", 3.0]], 0.0, {"sign": "PAWN  ·  LOANS", "room": "pawn", "no_side": 1.0, "wall": Color("6e5a4a"), "awning": [VetPortKit.paint("6d6332", 0.95), t], "awning_x": -3.2, "awning_w": 3.0})
	_house(_plot("House", Vector3(-9, 1, -109)), VetPortKit.put(Vector3(-10, 0, -109.4), 90), [["window", 2.6], ["gate", 1.8], ["window", 2.6], ["wall", 2.4]], 0.0, {"room": "hall", "sign": "22", "sign_lit": 0.8, "light": Color("ffca94")})
	_house(_plot("House", Vector3(-9, 1, -121)), VetPortKit.put(Vector3(-10, 0, -120.6), 90), [["shutter", 3.0], ["wall", 2.0], ["window", 2.6], ["door", 1.4], ["wall", 2.0]], 74.0, {"sign": "UNION HALL", "sign_lit": 0.5, "room": "water", "wall": Color("7a7060")})
	_house(_plot("House", Vector3(-6.8, 1, -126)), VetPortKit.put(Vector3(-6.7, 0, -127), 0), [["wall", 1.6], ["shutter", 3.0], ["wall", 1.6]], 48.0, {"sign": "ORE & SCRAP", "sign_lit": 0.45})
	_house(_plot("House", Vector3(8, 1, -126)), VetPortKit.put(Vector3(8.7, 0, -127), 0), [["wall", 1.6], ["window", 2.8], ["door", 1.4], ["window", 2.8], ["wall", 1.6]], 60.0, {"sign": "CANTEEN", "room": "canteen", "deep": 3.3, "wall": Color("7f6248"), "light": Color("ffc184"), "awning": [VetPortKit.CLOTH_RED, VetPortKit.CLOTH_CREAM], "awning_w": 7.0})
	solids.append([Vector3(14.9, 1, -127), Vector3(3.0, 2, 1.0), 0.0])
	solids.append([Vector3(-9.8, 1, -127), Vector3(1.2, 2, 1.2), 0.0])
	solids.append([Vector3(-8.0, 1, -103.7), Vector3(4.4, 2, 0.6), 0.0])
	solids.append([Vector3(-10.2, 1, -115.0), Vector3(0.6, 2, 24.0), 0.0])
	# the dry fountain
	var f := _plot("Fountain", Vector3(0.6, 0, -117.6))
	var at := Vector3(0.6, 0, -117.6)
	var was := f.push(VetPortKit.put(at))
	f.solid.lathe([[1.9, 0.5], [2.35, 0.5], [2.4, 0.44], [2.3, 0.38], [2.3, 0.1], [2.5, 0.06], [2.5, 0.0]], Vector3.ZERO, VetPortKit.PALE, 16)
	f.solid.lathe([[0.0, 0.1], [1.9, 0.1], [1.9, 0.5]], Vector3.ZERO, VetPortKit.DEEP, 16)
	thing("crystal_c", at + Vector3(0.0, 0.08, -0.1), 25.0, 1.06, false)
	for k in 6:                        # (the pipes the water came from, round the crystal, not in it)
		var a := TAU * k / 6.0 + 0.3
		f.solid.cable([Vector3(sin(a) * 1.8, 0.1, cos(a) * 1.8), Vector3(sin(a) * 1.79, 0.72, cos(a) * 1.79), Vector3(sin(a) * 1.68, 0.82, cos(a) * 1.68)], 0.03, VetPortKit.BRASS, 0.0, 6)
	f.pop(was)
	posts.append([at, 2.45])
	if not night:
		for k in 2:
			VetPortKit.light(root, at + Vector3(-1.1 + 2.2 * k, 1.5, 1.2 - k * 2.0), Color("58c0ff"), 2.4, 7.5, false, 34)
	for e2 in [[Vector3(-3.6, 0, -114.4), 128.0], [Vector3(4.3, 0, -120.6), -52.0], [Vector3(-3.4, 0, -121.4), 45.0]]:
		VetPortKit.bench(f.solid, VetPortKit.put(e2[0], e2[1]), 1.9)
		solids.append([(e2[0] as Vector3) + Vector3(0, 1, 0), Vector3(2.0, 2, 0.62), e2[1]])
	for e3 in [[Vector3(5.6, 0, -112.4), 0.0, true], [Vector3(-6.2, 0, -106.8), 120.0, true], [Vector3(-6.0, 0, -123.6), 60.0, false], [Vector3(12.6, 0, -122.4), -40.0, true]]:
		_lamp(_plot("Lamp", e3[0]), e3[0], e3[1], e3[2])
	# tubs of crystal, and the way north that is closed
	var c := _plot("Tubs", Vector3(13, 0, -124))
	tub(c.solid, Vector3(-8.75, 0, -114.6), 0.6, 160.0)
	VetPortDress.bed(self, c, Vector3(14.45, 0, -123.7), 2.9, 0.0)
	VetPortDress.bed(self, _plot("Bed", Vector3(15.0, 0, -106.9)), Vector3(14.9, 0, -107.0), 2.3, -80.0)
	# beside the cart: somebody's speeder, a bike, and what nobody clears away
	thing("speeder_a", Vector3(10.2, 0, -112.7), -119.0)
	thing("speeder_bike", Vector3(7.35, 0, -105.35), -112.0)
	thing("speeder_e", Vector3(-8.05, 0, -110.9), 8.0)
	solids.append([Vector3(16.8, 1, -124.6), Vector3(1.6, 2, 6.2), 0.0])
	solids.append([Vector3(16.6, 1, -105.0), Vector3(1.6, 2, 2.2), 0.0])
	var n := _plot("Works", Vector3(0, 0, -127))
	for k in 4:
		var x := -2.7 + k * 1.8
		n.solid.box(Vector3(1.72, 0.24, 0.05), Vector3(x, 0.95, -127.2), VetPortKit.PAPER)
		for j in 5:
			n.solid.box(Vector3(0.17, 0.25, 0.062), Vector3(x - 0.7 + j * 0.35, 0.95, -127.2), VetPortKit.paint("c9402c", 0.6), Vector3(0, 0, 0), 0.0)
		n.solid.box(Vector3(1.72, 0.14, 0.05), Vector3(x, 0.5, -127.2), VetPortKit.PAPER)
		for j in [-0.7, 0.7]:
			n.solid.box(Vector3(0.05, 1.15, 0.05), Vector3(x + j, 0.57, -127.24), VetPortKit.IRON)
			n.solid.box(Vector3(0.06, 0.05, 0.7), Vector3(x + j, 0.03, -127.24), VetPortKit.IRON)
		VetWayCourt.beacons(n, [Transform3D(Basis.IDENTITY, Vector3(x, 1.07, -127.2))])
		glows.append([Vector3(x, 1.152, -127.15), 0.6, Color("ffb040")])
	VetKit.words(n.node, "WORKS  ·  NO WAY THROUGH", Vector3(0, 0.52, -127.17), 0, 0.0021, Color("2a2420"), 48, 0.8)
	solids.append([Vector3(0, 1, -127.2), Vector3(7.4, 2, 0.6), 0.0])
	VetPortKit.slab(n.ground, -4.2, 4.2, -150, -127, -0.004, VetPortKit.floor_paint("48566e", 0.4))
	var m := _plot("Works 2", Vector3(0, 0, -150))
	VetPortKit.slab(m.ground, -4.2, 4.2, -186, -150, -0.004, VetPortKit.floor_paint("48566e", 0.4))
	crystals(Vector3(-1.6, 0, -132), 1.6, 40.0)
	VetPortKit.crate(n.solid, VetPortKit.put(Vector3(1.6, 0, -130.4), 14), Vector3(1.2, 0.9, 0.9))
	for k in 3:
		var z := -134.0 - k * 12.0
		for s in [-1.0, 1.0]:
			glows.append([Vector3(s * 3.6, 3.2, z - s * 3), 1.5, Color("bfe8ff")])
			n.solid.rod(Vector3(s * 3.6, 0, z - s * 3), Vector3(s * 3.6, 3.1, z - s * 3), 0.05, VetPortKit.DARK, 6)
	VetPortDress.square(self)
	# the cart, on the corner
	cart = VetPortKit.cart(root, CART_AT, CART_YAW, not night)
	solids.append([CART_AT + Vector3(0, 1, 0), Vector3(2.15, 2, 1.0), CART_YAW])
	if not night:
		var xf := VetPortKit.put(CART_AT, CART_YAW)
		# the lamp itself without a shadow (it would draw everybody six times), and a beam down on the
		# cart that has one
		var hang: Vector3 = xf * Vector3(cart.light_at)
		VetPortKit.light(root, hang, Color("ffc078"), 1.9, 6.0, false, 40)
		var l := VetPortKit.beam(root, hang, hang + Vector3.DOWN, Color("ffc078"), 2.6, 74.0, 5.0, true, 40)
		l.distance_fade_shadow = 22.0
		glows.append([xf * Vector3(0.05, 1.9, 0), 1.1, Color("ffc078")])
		shines.append([xf * Vector3(0, 1.6, 0.4), xf.basis.z, 0.9, 0.5, Color("ffb468"), 0.8])


# ================================================================ Prism Court

## What stands on the pad in the evening, between you and the gate.
func cargo() -> void:
	VetWayYard.cargo(self)


func court() -> void:
	VetWayCourt.build(self)


func barricade() -> void:
	VetWayCourt.bars(self)


## Only what is near you is lit, and only the two nearest lamps throw
## shadows: call it a few times a second.
var _lights: Array = []
func lamps_near(eye: Vector3) -> void:
	if _lights.is_empty():
		for l: Light3D in root.find_children("*", "Light3D", true, false):
			_lights.append([l, l.global_position, LampShadows.throws(l), 0.0])
	var throw := []
	for e in _lights:
		var l: Light3D = e[0]
		e[3] = (e[1] as Vector3).distance_to(eye)
		l.visible = e[3] < l.distance_fade_begin + l.distance_fade_length
		if e[2] and e[3] < 15.0:
			throw.append(e)
	throw.sort_custom(func(a, b): return a[3] < b[3])
	for e in _lights:
		if e[2]:
			LampShadows.want(e[0], throw.find(e) in [0, 1])


## How high the ground is.
func floor_at(p: Vector2) -> float:
	var y := 0.0
	if p.y < -45.6 and p.y > -104.3:
		y = PAVE * smoothstep(KERB - 0.1, KERB + 0.22, absf(p.x)) * smoothstep(-104.15, -103.8, p.y) * smoothstep(-45.8, -46.1, p.y)
	if p.x < -13.0 and p.y < -45.0:       # (the yard is level, the lane behind it isn't)
		y = PAVE * smoothstep(-45.9, -46.15, p.y)
	if p.x > 15.7:
		y = maxf(y, PAVE * smoothstep(4.3, 4.62, absf(p.y - COURT_Z)) * smoothstep(15.85, 16.2, p.x))
	if absf(p.x - HOUSE.x) < 6.2 and p.y < HOUSE.z + VetFront.STEPS_TO + 0.1:
		y = maxf(y, HOUSE.y + VetFront.ground_at(p.y - HOUSE.z))
	return y


## How high it is for a boot whose ball is there: a kerb and a stair have edges,
## and toes that would go into one are up on it already.
func tread_at(p: Vector2) -> float:
	var y := 0.0
	if p.y < -46.0 + TOES and p.y > float(STREET[1]) - 0.01 - TOES and absf(p.x) > KERB - 0.05 - TOES:
		y = PAVE + (0.018 if absf(p.x) < KERB + 0.12 else 0.0)      # (the rail with the light in it lies on the kerb)
	if p.x < -13.0 and p.y < -45.0:
		y = PAVE if p.y < -45.95 + TOES else 0.0
	if p.x > 15.97 - TOES and absf(p.y - COURT_Z) > VetWayCourt.ROAD - 0.01 - TOES:
		y = PAVE
	if absf(p.x - HOUSE.x) < 6.2 and p.y < HOUSE.z + VetFront.STEPS_TO + TOES:
		y = maxf(y, HOUSE.y + VetFront.step_at(p.y - TOES - HOUSE.z))
	return y
