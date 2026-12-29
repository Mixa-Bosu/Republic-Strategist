class_name ColdLandCamp
extends RefCounted
## The 38th's camp behind its tanks: duckboards over the mud, a tarp with a card
## table under it, a stove, a mast, floodlights, cables, stores, and the men who
## have nothing to do until the top of the hour. Every one of them has something
## of his own in his hands or under him.
##
##   var c := ColdLandCamp.new(place)
##   c.build(after)        after: the evening later, most of them are at their guns
##   c.men(after)          the men (they go into place.men), before the scene takes them in
##   c.tick(dt)

const HOLE := Rect2(-4.75, -4.7, 0.62, 2.2)      ## the plank walk behind the tanks has a hole in it: the step
const TABLE := Vector2(-9.3, 2.2)                ## the card table
const STOVE := Vector2(8.6, 0.9)
const HATCH := Vector3(0.0, 0.80, -1.86)          ## in her hatch: its rim is at his belt

var place: ColdLand
var _t := 0.0
var _flames: Array = []
var _gate: OmniLight3D
var mugs := {}                    ## id -> the mug in his hand
var idle: Array = []              ## Idler
var props := Node3D.new()         ## what stands about, put together into few meshes


## One man with nothing to do, and what he does about it.
class Idler:
	var id := ""
	var rig: TrooperRig
	var pose := ""
	var sits := false
	var t := 0.0                  # his own clock
	var every := 7.0
	var hands: ShipHands
	var act := Callable()         # (Idler, dt): what his hands do
	var begun := false
	var data := {}


func _init(p: ColdLand) -> void:
	place = p


func build(after: bool) -> void:
	var p := place
	var r := p.rng
	props.name = "Camp"
	p.add_child(props)
	# The way from the gunship to the tanks, along behind them, and off to the west.
	p.holes = [HOLE]
	p.duckboards(Vector2(0.2, 14.4), Vector2(0.2, 2.9), 1.7)
	p.duckboards(Vector2(-18.0, 5.95), Vector2(-0.65, 5.95), 1.4)
	p.duckboards(Vector2(-19.0, -3.6), Vector2(19.0, -3.6), 1.3, 0.12)
	p.duckboards(Vector2(0.2, 2.9), Vector2(0.2, -2.95), 1.3, 0.125)
	# (the plank that was over the hole lies beside it)
	p.plank(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.10), p.on(-4.2, -2.35, 0.03)), Vector3(1.45, 0.04, 0.17))
	p.plank(Transform3D(Basis(Vector3.UP, 1.35) * Basis(Vector3.BACK, -0.24), p.on(-4.62, -4.05, 0.06)), Vector3(0.62, 0.04, 0.17))

	# The card table, under a tarp.
	var tarp := EnvProps.named("field/tarp_shelter.glb", "TarpOlive", Color("a59a8c"))
	if tarp != null:
		tarp.position = p.on(TABLE.x - 0.2, TABLE.y + 0.1)
		tarp.rotation_degrees.y = 184.0
		tarp.name = "Tarp"
		p.add_child(tarp)
	_put("crate_long", TABLE.x, TABLE.y, 6.0, 1.0)
	_put("box_card", TABLE.x + 2.05, TABLE.y - 0.95, 40.0, 1.0, "crate_plastic")
	p.solid(p.on(TABLE.x, TABLE.y), Vector3(1.9, 0.6, 1.5), 6.0)
	_put_on("lamp_lantern", TABLE.x - 0.44, TABLE.y - 0.04, 0.442, 10.0)
	var tin := _put_on("tin", TABLE.x + 0.46, TABLE.y + 0.13, 0.442, 0.0)
	tin.scale = Vector3.ONE * 0.8
	_put_on("cup", TABLE.x + 0.40, TABLE.y - 0.14, 0.442, 130.0)
	_pile_of_cards(Vector3(TABLE.x + 0.05, p.land(TABLE.x, TABLE.y) + 0.445, TABLE.y - 0.02))
	for e: Array in [[-0.50, -0.07, 88.0, 3], [-0.20, -0.19, 4.0, 2], [0.50, 0.13, -96.0, 4]]:
		for k: int in e[3]:
			place.box(Vector3(0.060, 0.0016, 0.090), Vector3(TABLE.x + e[0], p.land(TABLE.x, TABLE.y) + 0.4465 + k * 0.0012, TABLE.y + e[1]) + Basis(Vector3.UP, deg_to_rad(e[2])) * Vector3(k * 0.026 - 0.03, 0, 0.006 * (k % 2)),
				Models.mat(Color("d9d2c0"), 0.0, 0.75), props, Vector3(0, float(e[2]) + 5.0 * sin(k * 2.7), 0))
	p.warm_lamp(Vector3(TABLE.x - 0.44, 0.98, TABLE.y - 0.1), 1.7, 6.5, false, Color("ffbd7a"))

	# The stove, with the kettle on it, and stores round it.
	var foot := p.on(STOVE.x, STOVE.y)
	_stove(foot)
	p.solid(foot, Vector3(0.7, 0.9, 0.7), 0.0)
	var top := foot + Vector3(0, 0.805, 0)
	VetProps.put(props, "kettle", top + Vector3(-0.09, 0, 0.13), 70.0, 0.9)
	VetProps.put(props, "pot", top + Vector3(-0.02, 0, -0.15), 12.0, 0.75)
	_gate = p.warm_lamp(Vector3(STOVE.x - 0.52, 0.52, STOVE.y), 1.7, 4.4, false, Color("ff8a3c"))
	p.smoke(foot + Vector3(0.20, 2.75, 0.03), 0.7, Color(0.42, 0.40, 0.46, 0.10), 9, Vector3(0.22, 0.55, 0.12), Vector3(0.05, 0.05, 0.05), 6.0)
	p.smoke(top + Vector3(-0.09, 0.30, 0.13), 0.16, Color(0.8, 0.8, 0.86, 0.13), 6, Vector3(0.04, 0.35, 0.02), Vector3(0.02, 0.02, 0.02), 1.8)
	_put("crate_wood", STOVE.x + 0.95, STOVE.y + 1.05, 24.0)
	_put_on("thermos", STOVE.x + 0.90, STOVE.y + 1.02, 0.334, 20.0)
	_put("churn", STOVE.x + 0.95, STOVE.y - 0.45, 0.0)
	_put("bag", STOVE.x + 1.55, STOVE.y + 0.75, 80.0)
	_put("crate_old", STOVE.x - 0.45, STOVE.y + 1.5, -18.0)
	p.solid(p.on(STOVE.x + 1.1, STOVE.y + 0.6), Vector3(1.4, 0.7, 1.7), 0.0)
	p.solid(p.on(STOVE.x - 0.45, STOVE.y + 1.5), Vector3(0.9, 0.4, 0.6), -18.0)

	# Floodlights: one on the tank that gleams, one over the west walk.
	_flood(Vector2(10.9, -1.5), Vector3(6.3, 0.9, -7.6), 7.0, true)
	_flood(Vector2(-12.6, 6.9), Vector3(-6.0, 0.0, 4.6), 3.6, false)
	# The mast, on its wires.
	_mast(Vector2(-19.5, 9.5))
	# Stores, along the edges.
	_thing("half_supply_cases", 5.4, 9.6, 78.0)
	_thing("half_ammo_crates", 5.2, 13.0, 95.0)
	_thing("half_wood_crates", -3.5, 11.4, 84.0)
	_thing("half_ammo_crates", -10.2, -2.0, 176.0, 0.0)
	_thing("half_cargo_crate", 19.0, 1.2, 60.0)
	_thing("half_drums", 17.6, 4.6, 22.0)
	_thing("half_tarp_cargo", -15.5, 9.4, 12.0)
	# (the evening after nothing stands in the way of what you look at)
	_thing("half_sandbags_2t", -1.75 if not after else -9.6, -13.4, 4.0)
	_thing("half_sandbags_2t", 1.75 if not after else 10.6, -13.2, -6.0)
	_thing("half_sandbags_1t", 10.3, -13.2, 3.0)
	_thing("half_sandbags_1t", -10.2, -13.3, -5.0)
	var part := {"camp/FuelCans": [-18.6, -1.8, 20.0], "workshop/Generator": [13.4, 2.6, 160.0], "workshop/ToolCart": [-17.6, -5.4, 70.0]}
	for f in part:
		var n := EnvProps.named("field/%s.glb" % f.get_slice("/", 0), f.get_slice("/", 1))
		if n != null:
			n.position = p.on(part[f][0], part[f][1], -0.02)
			n.rotation_degrees.y = part[f][2]
			props.add_child(n)
			p.solid(n.position, EnvProps.size_of(n), part[f][2])
	_reel(Vector2(12.2, 0.5))
	# Cables from the generator to the lamps, over the mud.
	var rubber := LiveSet.worn(Color("17161a"), 1.0, 0.6, 0.5, 0.0, 0.0)
	_lying([Vector2(13.0, 2.4), Vector2(12.0, 1.6), Vector2(12.4, -0.2), Vector2(11.6, -0.9), Vector2(11.0, -1.4)], rubber)
	_lying([Vector2(13.1, 2.9), Vector2(10.4, 4.0), Vector2(6.0, 4.5), Vector2(3.0, 7.7), Vector2(1.25, 8.25)], rubber)
	_lying([Vector2(-0.85, 8.3), Vector2(-3.4, 8.9), Vector2(-8.0, 7.9), Vector2(-11.0, 7.6), Vector2(-12.5, 7.1)], rubber)
	# One that was hit, out in the field, and one that never made it to the bank.
	for e in [[-27.0, -39.0, 40.0], [33.0, -61.0, 200.0]]:
		var w := EnvProps.scene_part("field/wreck_tx130.glb", "wreck_tx130")
		if w == null:
			w = EnvProps.piece("field/wreck_tx130.glb", 0)
		if w != null:
			w.position = p.on(e[0], e[1], -0.12)
			w.rotation_degrees.y = e[2]
			p.add_child(w)
	if not after:
		_polish_things()


## A field stove: a drum on three legs, its door open on the fire, a plate on
## top, and a flue that goes up behind.
func _stove(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = -90.0          # (its door looks at the man)
	props.add_child(n)
	var iron := LiveSet.worn(Color("3d3836"), 0.9, 0.9, 0.62, 0.45)
	var rust := LiveSet.worn(Color("5a3d2e"), 0.6, 1.0, 0.8, 0.2)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		place.rod(Vector3(cos(a) * 0.24, -0.04, sin(a) * 0.24), Vector3(cos(a) * 0.21, 0.2, sin(a) * 0.21), 0.022, iron, n)
	# (open in front: the ring stops short of the door on both sides)
	place.lathe([[0.27, 0.17], [0.285, 0.18], [0.285, 0.30], [0.295, 0.31], [0.295, 0.33], [0.285, 0.34]], rust, Vector3.ZERO, 0.0, 360.0, 28, n)
	place.lathe([[0.285, 0.34], [0.285, 0.56]], rust, Vector3.ZERO, 114.0, 426.0, 26, n)
	place.lathe([[0.285, 0.56], [0.295, 0.57], [0.295, 0.59], [0.285, 0.60], [0.285, 0.76], [0.0, 0.76]], rust, Vector3.ZERO, 0.0, 360.0, 28, n)
	place.lathe([[0.0, 0.18], [0.27, 0.18]], iron, Vector3.ZERO, 0.0, 360.0, 20, n)
	place.lathe([[0.0, 0.76], [0.325, 0.76], [0.33, 0.775], [0.33, 0.79], [0.0, 0.805]], iron, Vector3.ZERO, 0.0, 360.0, 28, n)
	place.box(Vector3(0.25, 0.22, 0.014), Vector3(0.245, 0.45, 0.335), iron, n, Vector3(0, -62.0, 0))
	var coals := place.box(Vector3(0.34, 0.05, 0.34), Vector3(0, 0.36, 0.0), Models.glow(Color("ff6a1e"), 2.0), n)
	coals.name = "Coals"
	place.rod(Vector3(0.03, 0.74, -0.20), Vector3(0.03, 2.55, -0.21), 0.058, iron, n)
	place.lathe([[0.0, 0.12], [0.13, 0.0], [0.12, 0.0], [0.0, 0.10]], iron, Vector3(0.03, 2.60, -0.21), 0.0, 360.0, 16, n)
	place.fire(at + Vector3(-0.10, 0.44, 0.0), 0.24, 0.1, 0.0)


func _put(name: String, x: float, z: float, yaw := 0.0, k := 1.0, _or := "") -> Node3D:
	return VetProps.put(props, name if _or == "" else _or, place.on(x, z, -0.015), yaw, k)


func _put_on(name: String, x: float, z: float, up: float, yaw := 0.0) -> Node3D:
	return VetProps.put(props, name, Vector3(x, place.land(x, z) + up - 0.015, z), yaw)


func _thing(file: String, x: float, z: float, yaw: float, hard := 1.0) -> void:
	var n := EnvProps.piece("field/%s.glb" % file, 0)
	if n == null:
		return
	n.position = place.on(x, z, -0.03)
	n.rotation_degrees.y = yaw
	props.add_child(n)
	if hard > 0.0:
		place.solid(n.position, EnvProps.size_of(n) * hard, yaw)


func _flood(at: Vector2, to: Vector3, power: float, shadow: bool) -> void:
	var n := EnvProps.named("field/floodlights.glb", "StandDouble")
	var from := place.on(at.x, at.y)
	var way := to - from
	n.position = from
	n.rotation.y = atan2(way.x, way.z)
	props.add_child(n)
	place.solid(from, Vector3(0.7, 1.8, 0.9), n.rotation_degrees.y)
	var head := from + Vector3(0, 1.62, 0) + Vector3(way.x, 0, way.z).normalized() * 0.42
	place.beam(head, to, power, 34.0, 15.0, shadow)
	for s in [-1.0, 1.0]:
		var g := CineKit.glow(0.85, Color("ffe2b4"), 0.9)
		g.position = head + Vector3(way.z, 0, -way.x).normalized() * s * 0.27
		place.add_child(g)


func _mast(at: Vector2) -> void:
	var foot := place.on(at.x, at.y, -0.1)
	var steel := LiveSet.worn(Color("55524f"), 1.2, 0.9, 0.55, 0.5)
	var high := 13.0
	for k in 3:
		var a := TAU * k / 3.0
		place.rod(foot + Vector3(cos(a), 0, sin(a)) * 0.24, foot + Vector3(cos(a) * 0.12, high, sin(a) * 0.12), 0.028, steel, props)
	for i in 16:
		var y := 0.5 + i * high / 16.0
		var w := lerpf(0.24, 0.12, y / high)
		for k in 3:
			var a := TAU * k / 3.0
			var b := TAU * (k + 1) / 3.0
			place.rod(foot + Vector3(cos(a) * w, y, sin(a) * w), foot + Vector3(cos(b) * w, y + 0.55, sin(b) * w), 0.013, steel, props)
	for i in 3:
		place.rod(foot + Vector3(-0.7 + 0.14 * i, high - 1.0 - i * 0.55, 0), foot + Vector3(0.7 - 0.14 * i, high - 1.0 - i * 0.55, 0), 0.016, steel, props)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var peg := Vector2(at.x + cos(a) * 5.6, at.y + sin(a) * 5.6)
		place.rod(foot + Vector3(0, high * 0.82, 0), place.on(peg.x, peg.y, 0.05), 0.008, steel, props)
	place.solid(foot, Vector3(0.7, 3.0, 0.7), 0.0)
	var red := CineKit.glow(1.3, Color("ff3a26"), 1.0)
	red.position = foot + Vector3(0, high + 0.15, 0)
	red.name = "MastLamp"
	place.add_child(red)


func _reel(at: Vector2) -> void:
	var n := Node3D.new()
	n.position = place.on(at.x, at.y, 0.36)
	n.rotation_degrees = Vector3(0, 35.0, 90.0)
	props.add_child(n)
	var wood := LiveSet.worn(Color("6d5c4a"), 0.8, 0.9, 0.85, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		place.lathe([[0.0, -0.02], [0.38, -0.02], [0.38, 0.02], [0.0, 0.02]], wood, Vector3(0, s * 0.24, 0), 0.0, 360.0, 22, n)
	place.lathe([[0.20, -0.22], [0.31, -0.20], [0.31, 0.20], [0.20, 0.22]], LiveSet.worn(Color("17161a"), 0.3, 0.6, 0.5, 0.0, 0.0), Vector3.ZERO, 0.0, 360.0, 18, n)


func _lying(pts: Array, mat: Material) -> void:
	place.cable(pts.map(func(q: Vector2) -> Vector3: return place.on(q.x, q.y, 0.012)), 0.019, mat, props)


## What he polished her with: a tin with its lid beside it, on her fender, and
## a stool he sat on to do the low parts.
func _polish_things() -> void:
	var h: Node3D = place.get("guns").hulls[ColdLandGuns.SHINE]
	var at := h.transform * Vector3(1.86, 0.695, -1.32)
	var tin := VetProps.put(props, "tin", at, 30.0, 0.85)
	tin.position = at
	var s := EnvProps.named("field/camp.glb", "Stool")
	s.position = place.on(9.05, -7.0, -0.02)
	s.rotation_degrees.y = 25.0
	props.add_child(s)
	place.solid(s.position, Vector3(0.5, 0.4, 0.5), 25.0)
	_put("bucket", 9.3, -6.2, 0.0)


func _pile_of_cards(at: Vector3) -> void:
	var back := Models.mat(Color("8c3126"), 0.0, 0.7)
	var face := Models.mat(Color("d9d2c0"), 0.0, 0.75)
	place.box(Vector3(0.062, 0.016, 0.092), at + Vector3(-0.12, 0.008, 0.03), back, props, Vector3(0, 12, 0))
	for i in 7:
		place.box(Vector3(0.060, 0.0016, 0.090), at + Vector3(0.03 + 0.021 * sin(i * 2.4), 0.001 + i * 0.0017, 0.02 * cos(i * 3.1)), face, props, Vector3(0, i * 47.0, 0))


## A hand of cards, fanned. Its zero is where the fingers have hold of it.
static func fan(n := 4) -> Node3D:
	var h := Node3D.new()
	var back := Models.mat(Color("8c3126"), 0.0, 0.7)
	var face := Models.mat(Color("d9d2c0"), 0.0, 0.75)
	for i in n:
		var a := (i - (n - 1) * 0.5) * 0.24
		for s in 2:
			var m := MeshInstance3D.new()
			m.mesh = ShipKit.box(Vector3(0.056, 0.086, 0.0008))
			m.material_override = back if s == 0 else face
			m.transform = Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.055, 0.03 + cos(a) * 0.045, i * 0.0022 + s * 0.0009))
			h.add_child(m)
	return h


# ================================================================ the men

const LOOKS := {
	"crew1": ["38", "infantry", "private", 7101],
	"crew2": ["38", "heavy", "corporal", 7102],
	"crew3": ["38", "infantry", "private", 7203],
	"crew4": ["38", "ordnance", "private", 7304],
	"crew5": ["38", "medic", "private", 7405],
	"crew6": ["38", "ordnance", "corporal", 7506],
	"crew7": ["38", "pilot", "sergeant", 7607],
	"crew8": ["38", "infantry", "private", 7708],
	"crew9": ["38", "infantry", "corporal", 7826],
}


static func clone(id: String, cls := "infantry", rank := "private", uid := 7000) -> TrooperRig:
	var look := TrooperRig.look_for({"name": "Trooper", "rank": rank, "role": String(Classes.info(cls).role), "cls": cls, "reg": "38", "uid": uid})
	return LiveStage.dressed(id, look, false)


func _add(id: String, at: Vector3, yaw: float, pose: String, sits: bool, hat := true) -> Idler:
	var l: Array = LOOKS[id]
	var rig := clone(id, l[1], l[2], l[3])
	place.add_child(rig)
	rig.position = at
	rig.rotation_degrees.y = yaw
	if not hat:
		rig.wear(false)
	rig.anim = pose
	place.men[id] = rig
	var i := Idler.new()
	i.id = id
	i.rig = rig
	i.pose = pose
	i.sits = sits
	i.t = float(l[3] % 17) * 0.61
	idle.append(i)
	return i


## A helmet somebody has put down.
func _hat_of(i: Idler, at: Vector3, yaw: float) -> void:
	var h := i.rig.take_off("helmet")
	if h == null:
		return
	h.position = at
	h.rotation_degrees.y = yaw
	place.add_child(h)


func men(after: bool) -> void:
	var p := place
	var guns: ColdLandGuns = p.get("guns")
	if after:
		# At their guns: one stands in his hatch, one is still with the stove.
		_hatch_man("crew7", 5)
		_warm_hands("crew5")
		return
	# On the edge of her fender, his legs over the side of her, a mug in his hand
	# and his helmet beside him.
	var h := guns.hulls[3]
	var i := _add("crew1", h.transform * Vector3(-2.0, 0.24, -1.62), rad_to_deg(h.rotation.y) - 90.0 - 14.0, "sitting_idle", true, false)
	_hat_of(i, h.transform * Vector3(-1.93, 0.685, -1.10), rad_to_deg(h.rotation.y) - 60.0)
	_mug(i)
	# Three at cards.
	var t := p.on(TABLE.x, TABLE.y)
	i = _add("crew2", _sat(TABLE.x - 1.28, TABLE.y - 0.12, 84.0), 84.0, "sitting_talking", true, false)
	_seat(i)
	_hat_of(i, p.on(TABLE.x - 1.70, TABLE.y + 0.45, 0.0), 120.0)
	_plays(i, 0)
	i = _add("crew3", _sat(TABLE.x - 0.12, TABLE.y - 0.93, 4.0) + Vector3(0, 0.022, 0), 4.0, "life/sit_chat", true)
	_seat(i)
	_plays(i, 1)
	i = _add("crew4", _sat(TABLE.x + 1.28, TABLE.y + 0.18, -96.0), -96.0, "sitting_idle", true, false)
	_seat(i)
	_hat_of(i, p.on(TABLE.x + 1.62, TABLE.y + 0.76, 0.0), -60.0)
	_plays(i, 2)
	_warm_hands("crew5")
	# With a spanner at the third tank.
	var g := guns.hulls[2]
	i = _add("crew6", g.transform * Vector3(-2.72, 0.05, -1.35), rad_to_deg(g.rotation.y) + 90.0, "life/wrench", false)
	i.rig.position.y = p.lie(i.rig.position.x, i.rig.position.z)
	_spanner(i)
	_hatch_man("crew7", 5)
	# Asleep against the crates, his chin on his chest.
	i = _add("crew8", p.on(4.35, 9.9, 0.0), -78.0, "life/on_floor", true)
	i.act = _dozes
	# On the edge of the bank, between the tanks: the lookout.
	i = _add("crew9", p.on(ColdLandFree.BANK.x, ColdLandFree.BANK.y), 180.0, "gest/idle_neutral", false)
	i.act = p.get("free").looks_out


## He leaves what he was at (`stays`: and is about), or isn't here at all.
func let_off(id: String, stays := true) -> void:
	for i: Idler in idle.duplicate():
		if i.id != id:
			continue
		idle.erase(i)
		if i.hands != null:
			i.hands.free_up()
			i.hands.lean = 0.0
			i.hands.sink = 0.0
			i.hands.head = Vector2.ZERO
		if i.data.get("tool") is Node3D:
			(i.data.tool as Node3D).hide()
		i.rig.visible = stays
		var m: LiveMan = place.stage.men.get(id) if place.stage != null else null
		if m != null:
			m.pose = ""


## Where he sits: as high as the mud under his boots, half a metre before him.
func _sat(x: float, z: float, yaw: float) -> Vector3:
	var on := Vector2(x, z) + Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))) * 0.60
	return Vector3(x, maxf(place.land(on.x, on.y), place.land(x, z) - 0.02), z)


func _seat(i: Idler) -> void:
	var s := EnvProps.named("field/camp.glb", "Stool", Color("b0a596"))
	# (his hips are a hand's breadth ahead of where his rig stands)
	s.position = i.rig.position + i.rig.basis.z * 0.06
	s.rotation_degrees.y = i.rig.rotation_degrees.y + 20.0
	props.add_child(s)


func _hatch_man(id: String, tank: int) -> void:
	var h: Node3D = place.get("guns").hulls[tank]
	var i := _add(id, h.transform * HATCH, rad_to_deg(h.rotation.y), "unarmed_idle", true)
	i.data["tank"] = h
	i.data["at"] = HATCH
	i.act = _in_hatch


func _warm_hands(id: String) -> void:
	var at := place.on(STOVE.x - 0.78, STOVE.y + 0.06)
	var i := _add(id, at, 92.0, "gest/idle_neutral", false, false)
	_hat_of(i, Vector3(STOVE.x - 0.45, place.land(STOVE.x - 0.45, STOVE.y + 1.5) + 0.30, STOVE.y + 1.5), 200.0)
	i.act = _at_stove


func _mug(i: Idler) -> void:
	var m := MessHall.mug()
	place.add_child(m)
	i.data["mug"] = m
	i.act = _drinks


# ---------------------------------------------------------------- what their hands do

func tick(dt: float) -> void:
	_t += dt
	var red := place.get_node_or_null("MastLamp") as Node3D
	if red != null:
		red.visible = fposmod(_t, 2.2) < 1.5
	if _gate != null:
		_gate.light_energy = 1.5 * (0.82 + 0.13 * sin(_t * 7.3) + 0.09 * sin(_t * 17.1 + 1.0))
	for i: Idler in idle:
		if not is_instance_valid(i.rig):
			continue
		var m: LiveMan = place.stage.men.get(i.id) if place.stage != null else null
		if not i.begun:
			i.begun = true
			i.hands = ShipHands.on_rig(i.rig)
			if m != null:
				m.pose = i.pose
				m._play(i.pose, 0.0, i.t * 0.37)
			else:
				i.rig.play_anim(i.pose, 0.0, i.t * 0.37)
		if m != null and i.sits:
			m.seated = true
		i.t += dt
		if i.act.is_valid():
			i.act.call(i, dt)


## A place for a hand that goes with his chest, however he bends: from there.
static func _by_chest(i: Idler, at: Vector3, way: Vector3, lies: Vector3, shut: float) -> Array:
	var c := i.rig.chest()
	return [c * at, (c.basis * way).normalized(), (c.basis * lies).normalized(), shut]


## The top of his own thigh, `k` of the way to his knee.
static func _on_thigh(i: Idler, s: String, k := 0.62) -> Vector3:
	var r := i.rig
	return r.global_transform.affine_inverse() * r.bone_pos(s + "_thigh").lerp(r.bone_pos(s + "_calf"), k) + Vector3(0, 0.088, 0)


## From one place for a hand to the next, `k` of the way.
static func _from_to(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), k), (a[2] as Vector3).normalized().slerp((b[2] as Vector3).normalized(), k), lerpf(a[3], b[3], k)]


## A mug on his knee, and now and then up to his chin.
func _drinks(i: Idler, dt: float) -> void:
	var m: Node3D = i.data.mug
	if not i.hands.has(m):
		i.hands.keep(m, "r", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.004, 0.038, 0.062)))
		i.hands.closed["r"] = 0.55
		i.data["up"] = 0.0
	var u := fposmod(i.t, 11.0)
	i.data.up = move_toward(float(i.data.up), 1.0 if u < 2.6 else 0.0, dt / 1.1)
	# (and out to the side with it, as he says how quiet he is)
	i.data["out"] = move_toward(float(i.data.get("out", 0.0)), float(i.data.get("toast", 0.0)), dt / 0.55)
	var out := smoothstep(0.0, 1.0, float(i.data.out))
	var k := smoothstep(0.0, 1.0, float(i.data.up)) * (1.0 - out)
	var tip := smoothstep(0.75, 1.0, float(i.data.up)) * (1.0 - out)
	i.hands.to("r", "mug", func() -> Array:
		var low := _on_thigh(i, "r", 0.70) + Vector3(-0.045, 0.055, 0.0)
		var chin := i.rig.global_transform.affine_inverse() * i.rig.bone_pos("head") + Vector3(-0.055, 0.0, 0.19)
		var at := low.lerp(chin, k) + Vector3(-0.05, 0.02, 0.0) * sin(k * PI)
		at = at.lerp(Vector3(-0.56, 1.02, 0.26), out)
		return [at, Vector3(0.62, 0.12 + 0.35 * tip, 0.75).normalized(), Vector3(0.75, 0.05, -0.62).normalized(), 0.55], 0.01, Vector3(0.85, -0.65, -0.25))
	i.hands.to("l", "knee", func() -> Array: return [_on_thigh(i, "l", 0.66), Vector3(-0.22, -0.12, 0.96), Vector3(0.05, -0.98, -0.12), 0.18], 0.01, Vector3(0.9, -0.3, -0.35))
	i.hands.head = Vector2(0.0, -7.0 * tip)


## Cards in his left hand; every so often the right one takes one out of it and
## lays it on the crate.
const FAN := Vector3(0.11, 0.115, 0.315)          ## where his cards are, from the middle of his chest

func _plays(i: Idler, seat: int) -> void:
	i.data["fan"] = fan([4, 3, 5][seat])
	place.add_child(i.data.fan)
	i.data["seat"] = seat
	i.act = _cards


func _cards(i: Idler, _dt: float) -> void:
	var f: Node3D = i.data.fan
	if not i.hands.has(f):
		i.hands.keep(f, "l", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.0), Vector3(0.0, 0.030, 0.075)))
		i.hands.closed["l"] = 0.62
	var seat: int = i.data.seat
	i.hands.to("l", "fan", func() -> Array: return _by_chest(i, FAN + Vector3(0, 0.006 * sin(i.t * 1.3), 0), Vector3(-0.42, 0.62, 0.66), Vector3(-0.90, 0.0, -0.42), 0.62), 0.01, Vector3(0.9, -0.75, -0.2))
	# Fourteen seconds a round, a third of it each.
	var u := fposmod(i.t * 0.0 + _t + 14.0 - seat * 4.6, 14.0)
	var out := smoothstep(0.9, 1.8, u) - smoothstep(2.3, 3.4, u)
	var pick := smoothstep(0.0, 0.8, u) - smoothstep(0.9, 1.8, u)
	i.hands.to("r", "play", func() -> Array:
		var rest := [_on_thigh(i, "r"), Vector3(0.20, -0.12, 0.97), Vector3(-0.05, -0.98, -0.12), 0.18]
		var takes := _by_chest(i, FAN + Vector3(-0.075, 0.045, 0.045), Vector3(0.62, 0.35, 0.70), Vector3(0.68, -0.25, -0.70), 0.50)
		# (onto the edge of the crate, before him: nobody gets up for a card)
		var down := [Vector3(-0.07, 0.565, 0.655), Vector3(0.10, -0.42, 0.9), Vector3(0.05, -0.90, -0.42), 0.50]
		return _from_to(_from_to(rest, takes, pick), down, out), 0.01, Vector3(0.9, -0.60, -0.25))
	i.hands.head = Vector2(0.0, 13.0 * (1.0 - 0.5 * absf(sin(i.t * 0.21))))
	# (the one in the middle has his elbows on his knees all evening: here he sits up)
	i.hands.lean = [4.0, -17.0, 4.0][seat] + 16.0 * out


## His hands over the plate of the stove, turned over now and then, rubbed.
func _at_stove(i: Idler, _dt: float) -> void:
	var rub := smoothstep(5.0, 5.8, fposmod(i.t, 9.0)) - smoothstep(7.6, 8.4, fposmod(i.t, 9.0))
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		i.hands.to(s, "warm", func() -> Array:
			var open := Vector3(d * 0.13, 1.08 + 0.012 * sin(i.t * 1.7 + d), 0.40)
			var shut := Vector3(d * 0.018, 1.13, 0.30 + 0.035 * d * sin(i.t * 11.0))
			return [open.lerp(shut, rub), Vector3(-0.12 * d, 0.10, 0.98).lerp(Vector3(-0.30 * d, 0.45, 0.84), rub).normalized(), Vector3(-0.1 * d, -0.98, 0.1).lerp(Vector3(-d, 0.0, -0.25), rub).normalized(), 0.12], 0.01, Vector3(0.95, -0.5, -0.3))
	i.hands.lean = 6.0
	i.hands.head = Vector2(0.0, 12.0)


func _spanner(i: Idler) -> void:
	var steel := Models.mat(Color("9aa0a8"), 0.85, 0.35)
	var n := Node3D.new()
	var bar := MeshInstance3D.new()
	bar.mesh = ShipKit.box(Vector3(0.026, 0.009, 0.24))
	bar.material_override = steel
	bar.position = Vector3(0, 0, 0.06)
	n.add_child(bar)
	for s in [-1.0, 1.0]:
		var jaw := MeshInstance3D.new()
		jaw.mesh = ShipKit.box(Vector3(0.013, 0.012, 0.045))
		jaw.material_override = steel
		jaw.position = Vector3(s * 0.018, 0, 0.195)
		jaw.rotation.y = s * 0.22
		n.add_child(jaw)
	place.add_child(n)
	i.data["tool"] = n
	i.act = _turns


## The nut on her flank he's at: two pulls and back, two pulls and back.
func _turns(i: Idler, _dt: float) -> void:
	var n: Node3D = i.data.tool
	if not i.hands.has(n):
		i.hands.keep(n, "r", Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 0.022, 0.04)))
		i.hands.closed["r"] = 0.95
	var u := fposmod(i.t, 3.4)
	var pull := smoothstep(0.0, 0.9, u) - smoothstep(1.2, 1.9, u)
	var rest := smoothstep(0.0, 0.5, u - 2.4) - smoothstep(0.5, 1.0, u - 2.4)
	i.hands.to("r", "nut", func() -> Array:
		var a := lerpf(0.65, -0.55, pull)
		return [Vector3(-0.10 - 0.16 * cos(a), 0.80 + 0.17 * sin(a), 0.50 - 0.03 * rest), Vector3(cos(a) * 0.75, -sin(a) * 0.75, 0.62).normalized(), Vector3(-sin(a) * 0.4, -cos(a) * 0.9, 0.1).normalized(), 0.95], 0.01, Vector3(0.9, -0.3, -0.35))
	i.hands.to("l", "lean", func() -> Array: return [Vector3(0.27, 0.93, 0.50), Vector3(-0.25, 0.35, 0.9).normalized(), Vector3(0.0, -0.75, 0.65).normalized(), 0.2], 0.01, Vector3(0.9, -0.5, -0.3))
	i.hands.lean = 14.0
	i.hands.head = Vector2(-4.0, 14.0)
	i.hands.sink = 0.10


## Out of his hatch to the waist, his arms on the rim. He goes with her.
func _in_hatch(i: Idler, _dt: float) -> void:
	var h: Node3D = i.data.tank
	i.rig.global_transform = Transform3D(h.global_basis.orthonormalized(), h.global_transform * (i.data.at as Vector3))
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		i.hands.to(s, "rim", func() -> Array: return [Vector3(d * 0.385, 1.052, 0.10 + 0.05 * d), Vector3(d * 0.12, -0.12, 0.98).normalized(), Vector3(d * 0.10, -0.98, -0.10).normalized(), 0.22], 0.01, Vector3(0.75, -0.05, -0.75))
	i.hands.lean = 4.0
	i.hands.head = Vector2(16.0 * sin(i.t * 0.23) + 7.0 * sin(i.t * 0.61), 2.0)


## Asleep: his head goes down, and comes up again.
func _dozes(i: Idler, _dt: float) -> void:
	var u := fposmod(i.t, 8.5)
	var nod := smoothstep(0.0, 5.5, u) - smoothstep(6.2, 6.6, u)
	i.hands.head = Vector2(5.0, 8.0 + 20.0 * nod)
	i.hands.lean = 3.0 + 2.0 * sin(i.t * 1.1)
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		# (his arms over his knees, one hand on the other)
		i.hands.to(s, "knees", func() -> Array: return [Vector3(d * 0.035, 0.475 + 0.010 * d + 0.004 * sin(i.t * 1.1), 0.49 + d * 0.015), Vector3(-d * 0.80, -0.30, 0.50).normalized(), Vector3(-d * 0.10, -0.85, -0.50).normalized(), 0.35], 0.01, Vector3(1.0, -0.22, -0.1))
