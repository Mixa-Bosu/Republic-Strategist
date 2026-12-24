class_name VetFront
extends RefCounted
## The front of 1140 Prism Court: steps, the glass doors, and the number over
## them, taller than you are. It is seen from the street in the evening, from
## the pilot's run at night, and from the lobby behind it.
##
## 13 metres wide, facing +z, the middle of its door at the origin, the steps
## going down to z = 5 (the street there is 0.9 m lower).

const WIDE := 13.0
const DOWN := 0.9
const STEPS_TO := 5.0
const TOP := 9.0                 # how high the stone goes; over it the tower begins
const GLASS_W := 4.2             # half of the glass front ...
const GLASS_H := 3.8             # ... and how high it is
const DOOR_H := 2.7
const LEAF := 1.05               # one of the two doors that slide
const LANDING := 2.0             # the flat bit before the doors
const STEPS := 6
const NUMBER_Y := 6.55


## How high the ground is before the door: the landing, the steps as a slope,
## the street. (For floor_at, with z as the front has it.)
static func ground_at(z: float) -> float:
	return -DOWN * clampf((z - LANDING) / (STEPS_TO - LANDING), 0.0, 1.0)


## The top of the step somebody's boot comes down on.
static func step_at(z: float) -> float:
	if z <= LANDING:
		return 0.0
	return -DOWN * minf(1.0, ceilf((z - LANDING) / (STEPS_TO - LANDING) * STEPS) / STEPS)


## state: "evening" (whole; the doors open by themselves), "night" (locked,
## lamps off), "broken" (no glass left). body false: only the front, for the
## lobby that has a room of its own behind it.
## Gives back {node, doors: Doors, glass: [panes], solids: [[at, size, yaw], ...],
## blocks: [the same, with their full height], lamps: [...]}.
static func build(up: Node3D, state := "evening", body := true) -> Dictionary:
	var n := Node3D.new()
	n.name = "Front"
	up.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1140
	var day := state == "evening"
	var stone := VetKit.worn(Color("4c6488") if day else Color("46566e"), 4.0, 0.5, 0.35, 0.2, 0.2)
	var pale := VetKit.worn(Color("5b7398") if day else Color("52627a"), 3.4, 0.5, 0.4, 0.15, 0.1)
	var dark := VetKit.worn(Color("1d2836"), 2.0, 0.6, 0.45, 0.4, 0.1)
	var trim := VetKit.worn(Color("9a7638"), 2.0, 0.5, 0.3, 0.7, 0.1)
	var c := Node3D.new()
	c.name = "Stone"
	n.add_child(c)

	# The steps, each a slab that goes in under the next, between two cheeks.
	for i in STEPS:
		var z1 := LANDING + (STEPS_TO - LANDING) * float(i + 1) / STEPS
		VetKit.box(c, Vector3(WIDE - 0.9, 0.16, z1 + 0.3), Vector3(0, -0.08 - DOWN * float(i + 1) / STEPS, (z1 - 0.3) / 2.0), stone if i % 2 else pale)
		VetKit.box(c, Vector3(WIDE - 0.9, 0.012, 0.05), Vector3(0, -DOWN * float(i + 1) / STEPS + 0.002, z1 - 0.06), dark)
	VetKit.box(c, Vector3(WIDE - 0.9, 0.2, LANDING + 0.3), Vector3(0, -0.1, (LANDING - 0.3) / 2.0), pale)
	VetKit.box(c, Vector3(WIDE - 0.9, 0.012, 0.05), Vector3(0, 0.002, LANDING - 0.06), dark)
	VetKit.box(c, Vector3(3.4, 0.02, 1.0), Vector3(0, 0.008, 0.95), VetKit.worn(Color("20242a"), 0.6, 1.0, 0.95, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.5, 1.2, STEPS_TO - 0.2), Vector3(s * (WIDE / 2.0 - 0.25), -0.45, STEPS_TO / 2.0 + 0.1), dark)
		VetKit.box(c, Vector3(0.62, 0.08, STEPS_TO - 0.1), Vector3(s * (WIDE / 2.0 - 0.25), 0.18, STEPS_TO / 2.0 + 0.1), pale)

	# The stone: two sides, the great plate over the glass, its joints.
	var side := WIDE / 2.0 - GLASS_W
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(side, TOP, 0.5), Vector3(s * (GLASS_W + side / 2.0), TOP / 2.0, 0), stone)
		VetKit.box(c, Vector3(0.62, TOP + 0.3, 1.15), Vector3(s * (WIDE / 2.0 - 0.1), TOP / 2.0 + 0.1, 0.35), dark)
		VetKit.box(c, Vector3(0.62, GLASS_H + 0.5, 0.8), Vector3(s * (GLASS_W + 0.31), GLASS_H / 2.0 + 0.1, 0.42), dark)
		VetKit.box(c, Vector3(0.66, 0.07, 0.84), Vector3(s * (GLASS_W + 0.31), 1.1, 0.42), trim)
	VetKit.box(c, Vector3(GLASS_W * 2.0, TOP - GLASS_H, 0.5), Vector3(0, GLASS_H + (TOP - GLASS_H) / 2.0, 0), stone)
	for y in [5.1, 6.4, 7.7]:
		VetKit.box(c, Vector3(WIDE - 1.4, 0.02, 0.02), Vector3(0, y, 0.255), dark)
	for x in [-4.0, 0.0, 4.0]:
		for i in 4:
			VetKit.box(c, Vector3(0.02, 1.28, 0.02), Vector3(x + (1.6 if i % 2 else 0.0), 4.46 + i * 1.3, 0.255), dark)
	VetKit.box(c, Vector3(WIDE + 0.3, 0.35, 1.3), Vector3(0, TOP + 0.1, 0.3), dark)
	# The canopy with the street's name on it.
	VetKit.box(c, Vector3(9.8, 0.46, 1.9), Vector3(0, GLASS_H + 0.33, 0.95), dark)
	VetKit.box(c, Vector3(9.5, 0.05, 1.7), Vector3(0, GLASS_H + 0.09, 0.95), trim)
	VetKit.words(n, "PRISM COURT", Vector3(0, GLASS_H + 0.34, 1.912), 0, 0.0056, Color("ffd9a0"), 64, 1.4 if day else 0.45)
	# The number: letters that stand off the wall, and their light.
	var num := VetKit.words(n, "1140", Vector3(0, NUMBER_Y, 0.36), 0, 0.0158, Color("d4f0ff"), 200, 2.4 if day else 0.62)
	var under := VetKit.words(n, "1140", Vector3(0.05, NUMBER_Y - 0.05, 0.285), 0, 0.0158, Color("0b1420"), 200)
	under.render_priority = -1
	num.name = "Number"

	# Glass and its bars.
	var bars := Node3D.new()
	bars.name = "Bars"
	n.add_child(bars)
	var open_w := LEAF * 2.0
	for i in 9:
		var x := -GLASS_W + i * LEAF
		var h := GLASS_H
		if absf(x) < 0.01:
			VetKit.box(bars, Vector3(0.07, h - DOOR_H, 0.12), Vector3(0, DOOR_H + (h - DOOR_H) / 2.0, 0.02), dark)
			continue
		VetKit.box(bars, Vector3(0.07, h, 0.13), Vector3(x, h / 2.0, 0.02), dark)
	VetKit.box(bars, Vector3(GLASS_W * 2.0, 0.09, 0.14), Vector3(0, DOOR_H, 0.02), dark)
	VetKit.box(bars, Vector3(GLASS_W * 2.0, 0.08, 0.14), Vector3(0, GLASS_H - 0.03, 0.02), dark)
	for s in [-1.0, 1.0]:
		var w := GLASS_W - LEAF
		VetKit.box(bars, Vector3(w, 0.05, 0.11), Vector3(s * (LEAF + w / 2.0), 1.0, 0.02), dark)
		VetKit.box(bars, Vector3(w, 0.16, 0.13), Vector3(s * (LEAF + w / 2.0), 0.08, 0.02), dark)
	var glass: Array = []
	var pane := VetKit.glass(0.10 if day else 0.14, Color(0.62, 0.8, 1.0))
	if state != "broken":
		for s in [-1.0, 1.0]:
			var w := GLASS_W - LEAF
			glass.append(VetKit.box(n, Vector3(w, DOOR_H, 0.02), Vector3(s * (LEAF + w / 2.0), DOOR_H / 2.0, 0.02), pane))
		glass.append(VetKit.box(n, Vector3(GLASS_W * 2.0, GLASS_H - DOOR_H, 0.02), Vector3(0, (GLASS_H + DOOR_H) / 2.0, 0.02), pane))
	else:
		_teeth(n, rng)
	var doors := Doors.new()
	doors.name = "Doors"
	n.add_child(doors)
	doors.setup(state, dark, trim, pane)
	if state != "broken":
		glass.append_array(doors.panes)
	for g: MeshInstance3D in glass:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# The tower it's the foot of.
	VetKit.tower(n, rng, Vector3(0.6, TOP - 1.5, -11.4), 8.6, 118.0, 6, 0.0, 1.0 if day else 0.75, false)
	VetKit.tower(n, rng, Vector3(-6.4, TOP - 1.5, -14.0), 5.0, 64.0, 6, 0.0, 1.0 if day else 0.75, false)
	VetKit.tower(n, rng, Vector3(7.6, TOP - 1.5, -13.0), 4.4, 88.0, 6, 0.0, 1.0 if day else 0.75, false)
	if body:
		_body(n, day)
	var lamps: Array = []
	if day:
		for x in [-2.7, 0.0, 2.7]:
			lamps.append(ShipKit.lamp(n, Vector3(x, NUMBER_Y - 0.1, 1.7), Color("8fd4ff"), 2.6, 7.0, false))
		lamps.append(ShipKit.spot(n, Vector3(0, 3.5, -0.2), Vector3(0, -0.9, 7.0), Color("ffc983"), 6.0, 56, 13.0))
	VetKit.weld(c)
	VetKit.weld(bars)

	var mid := GLASS_W + side / 2.0
	var solids := [[Vector3(-mid, 1, 0.1), Vector3(side, 2, 0.8), 0.0], [Vector3(mid, 1, 0.1), Vector3(side, 2, 0.8), 0.0],
		[Vector3(-(GLASS_W + 0.31), 1, 0.42), Vector3(0.62, 2, 0.8), 0.0], [Vector3(GLASS_W + 0.31, 1, 0.42), Vector3(0.62, 2, 0.8), 0.0],
		[Vector3(-(WIDE / 2.0 - 0.25), 0, STEPS_TO / 2.0 + 0.1), Vector3(0.5, 2, STEPS_TO - 0.2), 0.0], [Vector3(WIDE / 2.0 - 0.25, 0, STEPS_TO / 2.0 + 0.1), Vector3(0.5, 2, STEPS_TO - 0.2), 0.0]]
	for s in [-1.0, 1.0]:
		var w := GLASS_W - open_w / 2.0
		solids.append([Vector3(s * (LEAF + w / 2.0), 1, 0.02), Vector3(w, 2, 0.14), 0.0])
	return {"node": n, "doors": doors, "glass": glass, "bars": bars, "solids": solids, "lamps": lamps, "number": num}


## What is left in the bars once the glass has gone.
static func _teeth(n: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tooth := func(a: Vector3, along: Vector3, inn: Vector3) -> void:
		var w := rng.randf_range(0.05, 0.22)
		var h := rng.randf_range(0.04, 0.30)
		for p in [a, a + along * w, a + along * w * rng.randf_range(0.1, 0.9) + inn * h]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
	for i in 8:
		var x0 := -GLASS_W + i * LEAF
		var door := absf(x0 + LEAF / 2.0) < LEAF
		for r in [[0.16 if not door else 0.0, DOOR_H], [DOOR_H, GLASS_H]]:
			for k in 5:
				var y := rng.randf_range(float(r[0]), float(r[1]) - 0.2)
				if not (door and r[1] == DOOR_H):
					tooth.call(Vector3(x0 + 0.035, y, 0.02), Vector3.UP, Vector3.RIGHT)
					tooth.call(Vector3(x0 + LEAF - 0.035, y, 0.02), Vector3.UP, Vector3.LEFT)
					tooth.call(Vector3(x0 + rng.randf() * 0.8, float(r[1]) - 0.045, 0.02), Vector3.RIGHT, Vector3.DOWN)
					tooth.call(Vector3(x0 + rng.randf() * 0.8, float(r[0]) + 0.045, 0.02), Vector3.RIGHT, Vector3.UP * 0.7)
	var mi := MeshInstance3D.new()
	mi.name = "Teeth"
	mi.mesh = st.commit()
	mi.material_override = shard_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


static var _shard: StandardMaterial3D

## Broken glass, wherever it lies or flies.
static func shard_mat() -> StandardMaterial3D:
	if _shard == null:
		_shard = StandardMaterial3D.new()
		_shard.albedo_color = Color(0.62, 0.78, 0.95, 0.5)
		_shard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shard.roughness = 0.05
		_shard.metallic = 0.4
		_shard.emission_enabled = true
		_shard.emission = Color("23374e")
		_shard.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shard


## The foot of the building behind the front, for whoever only sees it from the
## street: its sides, and a lobby you can look into but not walk.
static func _body(n: Node3D, day: bool) -> void:
	var c := Node3D.new()
	c.name = "Body"
	n.add_child(c)
	var wall := VetKit.worn(Color("3f5676"), 4.0, 0.5, 0.45, 0.2, 0.2)
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.4, TOP, 18.0), Vector3(s * (WIDE / 2.0 - 0.1), TOP / 2.0, -9.2), wall)
	VetKit.box(c, Vector3(WIDE, TOP, 0.4), Vector3(0, TOP / 2.0, -18.2), wall)
	VetKit.box(c, Vector3(WIDE, 0.3, 18.0), Vector3(0, TOP - 0.1, -9.2), wall)
	if day:
		VetLobbyKit.hint(c)
	VetKit.weld(c)


## The two doors in the middle of the glass. In the evening they open by
## themselves for whoever comes near (the camera, and anybody in `who`); at
## night they're locked. want: 0 or 1 to say so yourself, -1 = by themselves.
class Doors:
	extends Node3D
	const REACH := 3.1
	const SECS := 0.85
	var who: Array = []              ## figures it opens for besides you
	var want := -1.0
	var locked := false
	var panes: Array = []
	var gone := false                ## no doors left
	var _leaf: Array[Node3D] = []
	var _t := 0.0                    # 0 shut, 1 open
	var _to := 0.0
	var _rattle := 0.0

	func setup(state: String, dark: Material, trim: Material, pane: Material) -> void:
		locked = state != "evening"
		gone = state == "broken"
		for s in [-1.0, 1.0]:
			var l := Node3D.new()
			l.name = "Leaf"
			add_child(l)
			l.position.z = -0.16       # (they slide away behind the bars)
			_leaf.append(l)
			if gone:
				continue
			for x in [0.035, VetFront.LEAF - 0.045]:
				VetKit.box(l, Vector3(0.07, VetFront.DOOR_H - 0.06, 0.05), Vector3(s * x, VetFront.DOOR_H / 2.0 - 0.02, 0.05), dark)
			for y in [0.09, 1.0, VetFront.DOOR_H - 0.08]:
				VetKit.box(l, Vector3(VetFront.LEAF - 0.06, 0.09 if y != 1.0 else 0.05, 0.05), Vector3(s * (VetFront.LEAF / 2.0), y, 0.05), dark)
			VetKit.rod(l, Vector3(s * 0.12, 0.86, 0.1), Vector3(s * 0.12, 1.42, 0.1), 0.012, trim)
			for y in [0.9, 1.38]:
				VetKit.rod(l, Vector3(s * 0.12, y, 0.1), Vector3(s * 0.12, y, 0.06), 0.008, trim)
			VetKit.weld(l)
			var g := VetKit.box(l, Vector3(VetFront.LEAF - 0.08, VetFront.DOOR_H - 0.1, 0.016), Vector3(s * (VetFront.LEAF / 2.0), VetFront.DOOR_H / 2.0, 0.05), pane)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			panes.append(g)
		_set_leaves()

	## Is there room to walk through?
	func is_open() -> bool:
		return gone or _t > 0.6

	## Somebody pulls at them and they don't give.
	func rattle() -> void:
		_rattle = 1.0
		Sfx.play_at("hit_metal", self, -10.0, 0.05, 0.8)

	## The glass has gone out of them; the frames stay.
	func smash() -> void:
		gone = true
		for l in _leaf:
			l.visible = false
		panes = []

	func _process(delta: float) -> void:
		if gone:
			set_process(false)
			return
		var to := want
		if to < 0.0:
			to = 0.0
			if not locked:
				var near := who.duplicate()
				var cam := get_viewport().get_camera_3d()
				if cam != null:
					near.append(cam)
				for w in near:
					if is_instance_valid(w):
						var p := to_local((w as Node3D).global_position)
						if absf(p.x) < 2.4 and absf(p.z) < REACH and absf(p.y) < 4.0:
							to = 1.0
		if to != _to:
			_to = to
			Sfx.play_at("lift_doors", self, -7.0, 0.03, 1.12 if to > 0.5 else 1.0)
		if _t == _to and _rattle <= 0.0:
			return
		_t = move_toward(_t, _to, delta / SECS)
		_rattle = maxf(0.0, _rattle - delta * 2.6)
		_set_leaves()

	func _set_leaves() -> void:
		var u := TrooperRig.ease(_t) * (VetFront.LEAF - 0.1) + sin(_rattle * 40.0) * 0.012 * _rattle
		if _leaf.size() == 2:
			_leaf[0].position.x = -u
			_leaf[1].position.x = u
