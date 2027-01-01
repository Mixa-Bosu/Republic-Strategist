extends "res://scripts/live/places/stasis.gd"
## The hold of the transport that was taking you away (story/chip/opening.txt):
## containers, chains, one lamp, and your pod among them, better than the drawn
## picture (assets/vn/backgrounds/convoy_hold.jpg). You never leave the pod:
## first it's shapes and flashes behind the frost, then somebody wipes the
## glass, then it opens on the end of the fight.
##
##   [view seat eyes only]
##   [do breach]     the door comes in, and the 77th after it: heard through
##                   glass, till Minks is at the pod       [wait_cue breach]
##   [do orders]     Rook to the hatch, Cider to your pod
##   [do open]       the pane goes round, and you slide down    [wait_cue open]
##   [do fight]      the ten seconds that are left of it        [wait_cue fight]
##   [do gather]     they stand round you, and Cider kneels     [wait_cue gather]
##
## Everybody in here is moved and shot by this file (Soldier): the story only
## says when.

const MY_POD := Vector3(0.55, 0, -4.6)
const PANEL_A := deg_to_rad(44.0)  # the pod's own panel stands to its left, out of the pane's way
const BLUE := Color("4aa8ff")
const RED := Color("ff3a20")
const HOT := Color("ffb067")

var fx: BattleFx
var all := {}                     # who -> Soldier
var _covers: Array[AABB] = []     # what a bolt ends in
var _lamp: Node3D                 # it swings
var _lamp_v := Vector2(0.0, 0.0)
var _lamp_a := Vector2(0.02, 0.01)
var _door_light: SpotLight3D
var _door_glow: OmniLight3D
var _door_on := 0.0
var _door_want := 0.0
var _leaf: Array = []             # the door, till it's blown in
var _bits: Array = []             # what flies about: [node, speed, spin, how it lies]
var _alarm_on := 0.0
var _beacon_l: OmniLight3D
var _beacon_m: ShaderMaterial
var _chains: Array = []
var _open_t := -1.0
var _wiping := -1.0
var _sees := false                # he has seen you
var _keys_t := -1.0               # Cider at the pod's panel
var _keyed := 0.0
var _panel: Node3D


func build(_args: Array) -> void:
	sound = "room_hangar"
	sound_db = -13.0
	env.ambient_light_color = Color("46536b")
	env.ambient_light_energy = 1.15
	env.background_color = Color("030406")
	env.fog_enabled = true
	env.fog_light_color = Color("1c222c")
	env.fog_density = 0.016
	rim = 0.32
	rim_col = Color("b9d4ff")
	open_eyes()
	fx = BattleFx.new()
	fx.dust = Color("7a746a")
	fx.floor_at = func(_x: float, _z: float) -> float: return 0.0
	fx.bare = func(_at: Vector3) -> bool: return true
	add_child(fx)
	_hold()
	_cargo()
	mine = pod(MY_POD, 0.0, 0.62)
	_air = cold(mine.node, Vector3(0, 2.44, 0.42))
	look_through(mine)
	_solid_pod()
	_panel = panel(MY_POD + Vector3(sin(PANEL_A) * 0.98, 0.03, cos(PANEL_A) * 0.98), rad_to_deg(PANEL_A))
	mark("you", MY_POD, 0.0)
	mark("eyes", MY_POD + Vector3(0, 1.97, -0.06), 0.0)
	start = "you"
	head_at = (marks["eyes"] as Transform3D).origin
	head_see = MY_POD + Vector3(-0.2, 1.62, 5)
	frost = 0.84
	soft = 0.0015
	edge = 0.22
	dizzy = 0.6
	dull = 0.72
	breath_every = 4.6
	breath_deep = 0.6
	# who's here from the start: two droids with their backs to you
	_soldier("g1", "b1", Vector3(1.35, 0, -2.10), 4.0, "security")
	_soldier("g2", "b1", Vector3(-0.75, 0, -2.0), -6.0, "")
	(all.g1 as Soldier).over_to = Vector3(1.15, 0, 0.1)      # (off to the side: Cider has to kneel there)
	_soldier("minks", "minks", Vector3(-0.5, 0, 7.4), 180.0)
	_soldier("rook", "rook", Vector3(0.5, 0, 6.9), 180.0)
	_soldier("cider", "cider", Vector3(0.1, 0, 8.6), 180.0)
	for k in ["g3", "g4", "a1", "a2", "a3", "a4"]:
		_soldier(k, "b1", Vector3(0, 0, 14), 180.0, "security" if k in ["g4", "a2"] else "")
		_away(k)
	_soldier("big", "b2", Vector3(0, 0, 14), 180.0)
	_away("big")
	camera("room", Vector3(-3.4, 2.7, -4.6), Vector3(0.4, 1.0, -0.6), 60.0)


# ---------------------------------------------------------------- the hold

func _hold() -> void:
	hall("Room_Big_Square", Vector3.ZERO, 0.0, Color("6d6a66"), 0)
	hall("Hall_NoLight", Vector3(0, 0, 5.6), 0.0, Color("7b7468"), 1)
	hall("Hall_End", Vector3(0, 0, 5.6 + M), 180.0, Color("7b7468"), 1)
	for i in panes.size():
		pane_glow(i, Vector3(1.0, 0.78, 0.5), 0.05)
	ShipKit.deck(self, "Platform_Metal2", Vector2(-7.3, -12.3), Vector2(7.3, 3.0), 0.03, "engine_deck")
	# the door: two leaves of it, till they're blown in
	for e in ["Door_Small_Top", "Door_Small_Bottom"]:
		_leaf.append(hall(e, Vector3(0, 0, 4.5 * K), 0.0, Color("7a7f86"), 1))
	# (an edge of light round it)
	for x in [-1.0, 1.0]:
		_leaf.append(shiny(Vector3(0.018, 3.3, 0.02), Vector3(x * 0.79, 1.75, 4.5 * K - 0.16), Vector3.FORWARD, Color("ffb878"), 1.3, null, {"each": 1.1}))
	# the light out of the corridor, once there's a hole in the wall
	_door_light = ShipKit.spot(self, Vector3(0.15, 2.9, 7.6), Vector3(0.05, 0.7, -2.4), HOT, 0.0, 30, 17, true)
	_door_light.spot_attenuation = 0.35
	_door_light.shadow_blur = 1.0
	_door_light.distance_fade_shadow = 24.0
	_door_glow = ShipKit.lamp(self, Vector3(0, 2.4, 5.0), HOT, 0.0, 6.0, false)
	# one lamp on a chain
	_lamp = Node3D.new()
	_lamp.position = Vector3(-0.75, 5.0, -1.5)
	add_child(_lamp)
	var dark := worn(Color("20252b"), 1.2, 0.8, 0.55, 0.3, 0.0)
	var steel := worn(Color("5d666e"), 1.2, 0.9, 0.5, 0.45, 0.0)
	rod(Vector3(0, 0, 0), Vector3(0, -1.35, 0), 0.012, dark, _lamp)
	lathe([[0.05, -1.32], [0.10, -1.36], [0.30, -1.52], [0.31, -1.56], [0.29, -1.56], [0.09, -1.40]], steel, Vector3.ZERO, 0, 360, 24, _lamp)
	_quiet(lathe([[0.0, -1.60], [0.07, -1.57], [0.09, -1.50], [0.05, -1.42]], CineKit.shader_mat(PANE, {"glow": Vector3(0.82, 0.93, 1.0), "power": 2.6}), Vector3.ZERO, 0, 360, 16, _lamp))
	for i in 6:
		var a := TAU * i / 6.0
		rod(Vector3(cos(a) * 0.28, -1.55, sin(a) * 0.28), Vector3(cos(a) * 0.10, -1.72, sin(a) * 0.10), 0.006, dark, _lamp)
	var l := ShipKit.spot(_lamp, Vector3(0, -1.55, 0), Vector3(0.0, -4.0, -0.001), Color("cfe4ff"), 7.0, 58, 7.5, true)
	l.distance_fade_shadow = 24.0
	l.spot_attenuation = 0.6
	# what's cold: the pod's light on what stands before it; what's red: the alarm
	ShipKit.lamp(self, MY_POD + Vector3(0.0, 1.5, 1.35), Color("7fd0ff"), 0.9, 3.0, false).light_specular = 0.2
	_chin_l = ShipKit.lamp(self, MY_POD + Vector3(-0.10, 1.14, 0.40), Color("9fd4ff"), 0.0, 1.0, false)      # (_holds)
	_chin_l.light_specular = 1.6          # (his suit is black: it only shows by its shine)
	_chin_l.visible = false
	_beacon_l = ShipKit.lamp(self, Vector3(5.2, 3.3, 1.6), Color("ff2a14"), 0.0, 7.5, false)
	_beacon_m = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.13, 0.06), "power": 0.1})
	_quiet(lathe([[0.09, 0.0], [0.09, 0.1], [0.05, 0.15], [0.0, 0.16]], _beacon_m, Vector3(5.75, 3.45, 2.1), 0, 360, 16))
	ShipKit.lamp(self, Vector3(-4.6, 4.3, -3.6), Color("8fa8c8"), 1.5, 6.5, false)
	# (and who comes in by the door isn't only a shadow)
	ShipKit.lamp(self, Vector3(0.6, 2.9, 0.3), Color("a9c6ff"), 2.2, 4.4, false)
	# pipes along the wall by the door, a rail of cable
	for s in [-1.0, 1.0]:
		cable([Vector3(s * 7.0, 3.9, 2.55), Vector3(s * 4.6, 3.7, 2.5), Vector3(s * 2.6, 3.95, 2.5), Vector3(s * 1.35, 4.4, 2.5)], 0.05, dark)
		cable([Vector3(s * 6.6, 3.6, 2.6), Vector3(s * 3.9, 3.35, 2.55), Vector3(s * 1.25, 3.5, 2.55)], 0.035, dark)
	smoke(Vector3(0, 0.25, -1.0), 2.6, Color(0.5, 0.55, 0.62, 0.07), 8, Vector3(0.05, 0.01, -0.06), Vector3(4.0, 0.1, 3.0), 9.0)


func _cargo() -> void:
	var tint := Color("b9ad96")
	for e in [["crate", Vector3(2.55, 0, -0.55), 14.0, 1.2], ["crate", Vector3(3.85, 0, -0.35), -5.0, 1.2], ["crate", Vector3(3.3, 1.23, -0.5), 34.0, 0.95],
			["crate", Vector3(-2.10, 0, -0.80), -12.0, 1.0], ["crate", Vector3(2.12, 0, 1.42), 4.0, 0.95], ["crate", Vector3(-1.75, 0, 1.75), -20.0, 1.05],
			["case", Vector3(2.75, 0, -3.75), 62.0, 1.0], ["ammo", Vector3(-1.05, 0, -3.95), 25.0, 0.9],
			["crate", Vector3(-3.3, 0, -3.2), 10.0, 1.2], ["crate", Vector3(-3.45, 1.23, -3.3), -16.0, 1.0], ["crate", Vector3(-3.1, 0, 1.9), 7.0, 1.2]]:
		var p := ShipKit.prop(self, e[0], {"crate": "Crate", "case": "Case", "ammo": "Ammo"}[e[0]], e[1], deg_to_rad(e[2]), tint if e[0] == "crate" else Color.WHITE, e[3])
		if p != null:
			var s := EnvProps.size_of(p) * float(e[3])
			var turn := absf(sin(deg_to_rad(float(e[2]))))
			var w := Vector3(s.x + turn * 0.25, s.y, s.z + turn * 0.25)
			_covers.append(AABB((e[1] as Vector3) - Vector3(w.x * 0.5, 0, w.z * 0.5), w))
	container(Vector3(5.6, 0, -3.3), 90.0, Color("8a4a30"))
	container(Vector3(5.75, 2.46, -3.0), 87.0, Color("4a5a63"))
	container(Vector3(-5.7, 0, -1.0), 84.0, Color("4e6066"))
	container(Vector3(-5.9, 0, -6.6), 92.0, Color("7d6a3a"))
	for e in [[Vector3(2.0, 5.2, -2.6), 17], [Vector3(2.35, 5.2, -2.2), 12], [Vector3(-2.7, 5.2, -0.2), 19], [Vector3(-1.9, 5.2, -3.1), 13], [Vector3(1.2, 5.2, 0.9), 11]]:
		_chain(e[0], e[1])
	for c in _covers:
		_block(c)
	_covers.append(AABB(Vector3(4.4, 0, -6), Vector3(2.4, 5, 5.4)))
	_covers.append(AABB(Vector3(-7.0, 0, -3.7), Vector3(2.5, 2.5, 5.4)))


## A shipping container, corrugated, 5.2 m long: its long side along x.
func container(at: Vector3, yaw: float, col: Color) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	var paint := worn(col, 2.2, 0.95, 0.62, 0.25, 0.35)
	var frame := worn(col.darkened(0.25), 1.6, 0.9, 0.55, 0.35, 0.3)
	var m := MeshInstance3D.new()
	m.mesh = _ribs()
	m.material_override = paint
	n.add_child(m)
	for x in [-2.56, 2.56]:
		for z in [-1.13, 1.13]:
			box(Vector3(0.14, 2.42, 0.14), Vector3(x, 1.21, z), frame, n)
	for y in [0.08, 2.36]:
		for z in [-1.13, 1.13]:
			box(Vector3(5.12, 0.14, 0.12), Vector3(0, y, z), frame, n)
		for x in [-2.56, 2.56]:
			box(Vector3(0.12, 0.14, 2.2), Vector3(x, y, 0), frame, n)
	box(Vector3(5.1, 0.05, 2.2), Vector3(0, 2.36, 0), paint, n)
	for s in [-1.0, 1.0]:
		box(Vector3(0.06, 2.16, 1.06), Vector3(2.53, 1.22, s * 0.54), paint, n)
		for z in [0.25, 0.8]:
			rod(Vector3(2.60, 0.2, s * z), Vector3(2.60, 2.26, s * z), 0.02, worn(Color("8a8f94"), 0.9, 0.8, 0.5, 0.4, 0.2), n)
	return n


static func _ribs() -> ArrayMesh:
	if not _own.has("ribs"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1.0, 1.0]:
			var x := -2.5
			var pts := []
			while x < 2.5:
				for q in [[0.0, 0.0], [0.11, 0.0], [0.15, 0.05], [0.26, 0.05]]:
					pts.append(Vector2(x + q[0], 1.13 - float(q[1])))
				x += 0.30
			for i in pts.size() - 1:
				var a: Vector3 = Vector3(pts[i].x, 0.12, s * pts[i].y)
				var b: Vector3 = Vector3(pts[i + 1].x, 0.12, s * pts[i + 1].y)
				var up := Vector3(0, 2.2, 0)
				var nn: Vector3 = (b - a).cross(up).normalized() * -s
				var tri := [a, a + up, b, b, a + up, b + up] if s < 0.0 else [a, b, a + up, b, b + up, a + up]
				for v in tri:
					st.set_normal(-nn if nn.z * s < 0.0 else nn)
					st.add_vertex(v)
		_own["ribs"] = st.commit()
	return _own["ribs"]


## A chain from the ceiling with a hook on it.
func _chain(at: Vector3, links: int) -> void:
	var hold := Node3D.new()
	hold.position = at
	add_child(hold)
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.026
	t_mesh.outer_radius = 0.046
	t_mesh.rings = 10
	t_mesh.ring_segments = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = t_mesh
	mm.instance_count = links
	for i in links:
		var b := Basis(Vector3.UP, PI / 2.0 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1.0, 1.45))
		mm.set_instance_transform(i, Transform3D(b, Vector3(0, -0.055 - i * 0.104, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var metal := worn(Color("4a4e52"), 0.6, 0.9, 0.45, 0.5, 0.0)
	mi.material_override = metal
	hold.add_child(mi)
	var y := -links * 0.104 - 0.05
	box(Vector3(0.07, 0.12, 0.05), Vector3(0, y, 0), metal, hold)
	var hook := lathe([[0.075, -0.016], [0.105, 0.0], [0.075, 0.016], [0.055, 0.0], [0.075, -0.016]], metal, Vector3(0, y - 0.15, 0), -40, 200, 14, hold)
	hook.rotation_degrees = Vector3(90, 0, 0)
	_chains.append([hold, rng.randf() * TAU, 0.012])


func _block(b: AABB) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Solid.LAYER
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = b.size
	c.shape = sh
	s.position = b.get_center()
	s.add_child(c)
	add_child(s)


## What falls against your pod stays outside.
func _solid_pod() -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Solid.LAYER
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.74
	sh.height = 3.0
	c.shape = sh
	s.position = MY_POD + Vector3(0, 1.5, 0)
	s.add_child(c)
	add_child(s)


# ---------------------------------------------------------------- who's in it

const STANDS := [Vector3(1.10, 0, -2.40), Vector3(-1.29, 0, -2.15), Vector3(0.0, 0, -2.3)]

## Somebody in the fight, theirs or ours: he goes where he's told, points his
## blaster at what he's told and falls when he's hit.
class Soldier:
	extends RefCounted
	const WALKS := {"walk_forward": 1.97, "walk_backward": 1.97, "walk_left": 1.97, "walk_right": 1.97, "run_forward": 4.92, "run_backward": 4.92, "run_left": 4.92, "run_right": 4.92,
			"stalk": 1.5}          # (metres a second by themselves)
	var rig: Node3D
	var man := false
	var big := false
	var stand: Node3D             # where the story thinks he is
	var way: Array = []
	var fast := true
	var pace := 0.0
	var speed := 0.0
	var yaw := 0.0
	var face: Variant = null      # a point he goes on facing
	var aim: Variant = null       # a point, or a Soldier
	var low := false
	var down := false
	var clip := ""                # something he does instead of standing there
	var clip_at := -1.0           # ... how far into it he is (seconds; -1: it runs by itself)
	var over := 0.18              # ... and how long he takes to get into it
	var step := 0.0
	var place: Node3D
	var over_to := Vector3.ZERO   # (a droid) where he's thrown, if not where the bolt went
	var bow: Bow                  # (a man) how he bends to what he works on

	func pos() -> Vector3:
		return rig.position

	func chest() -> Vector3:
		return rig.position + Vector3(0, 0.95 if low else (1.5 if big else 1.28), 0)

	func at() -> Variant:
		return (aim as Soldier).chest() if aim is Soldier else aim

	func go(points: Array, run := true, at_pace := 0.0) -> void:
		way = points.duplicate()
		fast = run
		pace = at_pace
		clip = ""

	func tick(delta: float) -> void:
		if down or not rig.visible:
			if stand != null:
				stand.position = rig.position
			return
		var left := 0.0
		var dir := Vector3.ZERO
		if not way.is_empty():
			dir = (way[0] as Vector3) - rig.position
			dir.y = 0.0
			var on := rig.position
			for p: Vector3 in way:
				left += on.distance_to(p)
				on = p
			if dir.length() < (0.35 if way.size() > 1 else 0.05):
				way.pop_front()
				if way.is_empty():
					left = 0.0
		var most := pace if pace > 0.0 else (3.9 if fast else 1.45)
		var want := minf(most, sqrt(2.0 * 6.0 * left) + 0.05) if left > 0.0 else 0.0
		speed = move_toward(speed, want, (9.0 if fast else 5.0) * delta)
		if left > 0.0 and dir.length() > 0.01:
			dir = dir.normalized()
			rig.position += dir * minf(speed * delta, left)
		var see: Variant = at()
		var look: Variant = face if face != null else see
		rig.position.y = lerpf(rig.position.y, 0.03 if rig.position.z < 2.9 else 0.0, 1.0 - exp(-12.0 * delta))      # (the deck in here lies on the hall's floor)
		var to := yaw
		if look != null:
			var d: Vector3 = (look as Vector3) - rig.position
			to = atan2(d.x, d.z)
		if left > 0.3 and speed > 0.4 and (look == null or absf(angle_difference(to, atan2(dir.x, dir.z))) < 1.0):
			to = atan2(dir.x, dir.z)
		if bow != null and bow.pod:
			# (nobody spins round on the spot: he steps round)
			bow.spin = move_toward(bow.spin, clampf(angle_difference(yaw, to) * 8.0, -4.2, 4.2), 26.0 * delta)
			yaw += bow.spin * delta
			bow.turned += absf(bow.spin) * delta
		else:
			yaw = lerp_angle(yaw, to, 1.0 - exp(-(9.0 if fast else 6.0) * delta))
		rig.rotation.y = yaw
		if rig.body != null:
			rig.body.aim_at = see
		var c := ""
		var k := 1.0
		if speed > 0.35 and left > 0.02:
			var off := angle_difference(yaw, atan2(dir.x, dir.z))
			var gait := "run_" if speed > 2.2 else "walk_"
			c = gait + ("forward" if absf(off) < 0.85 else ("backward" if absf(off) > 2.3 else ("left" if off > 0.0 else "right")))
			if big and c == "walk_forward":
				c = "stalk"
			k = clampf(speed / float(WALKS[c]), 0.5, 1.5)
			step += speed * delta
			if step > (1.15 if speed > 2.2 else 0.72):
				step = 0.0
				place.noise("step_crew" if man else ("step_b2" if big else "step_b1"), rig.position, -2.0 if man else 0.0)
		elif clip != "":
			c = clip
		elif low:
			c = "idle_crouching_aiming" if see != null else "idle_crouching"
		else:
			c = "idle_aiming" if see != null else "idle"
		if c == clip and clip_at >= 0.0:
			rig.drive_to(c, clip_at, 0.0, over)
		else:
			rig.drive(c, k, over if c == clip else 0.18)
		if bow != null:
			bow.stands = move_toward(bow.stands, 1.0 if c == clip and not bow.boots.is_empty() else 0.0, delta / 0.45)
			bow.pod = clip != "" and not bow.boots.is_empty()
			# (down goes his blaster on his last steps there, or it's through the
			# pane before he is at it; and it hangs behind him, clear of the pod's foot)
			bow.gun_down = move_toward(bow.gun_down, 1.0 if bow.pod and left < (1.3 if bow.both else 0.15) else 0.0, delta / 0.45)
			(rig as TrooperRig).one_hand = Vector3(-0.35, -0.85, -0.40)
			(rig as TrooperRig).one_hand_w = TrooperRig.ease(bow.gun_down)
			bow.by_side = bow.gun_down * (1.0 - bow.stands) if bow.pod and bow.both else 0.0
			if bow.by_side > 0.0:
				# (and his other hand comes down to his side with it)
				rig.body.hands = {"l": [rig.global_transform * SIDE, bow.by_side, 0.0,
						{"fingers": rig.global_basis * Vector3(0.05, -1.0, 0.15).normalized(), "palm": rig.global_basis * Vector3(-1.0, 0.0, 0.1).normalized(), "elbow": Vector3(0.35, -0.2, -0.9), "grip": 0.25}]}
		if stand != null:
			stand.position = rig.position - Vector3(0, 0.5 if low else 0.0, 0)


## He leans into what he does, from his hips and his back, and his boots stay
## where they are. Before his BodyLayer: his gun, his head and his hands go
## with it. Everything goes there by itself, with some weight.
class Bow:
	extends SkeletonModifier3D
	var rig: TrooperRig
	var lean := 0.0               # how far forward (radians), to his left, and over to his left
	var turn := 0.0
	var tip := 0.0
	var hips := Vector3.ZERO      # where his hips go meanwhile (his own space, metres)
	var hangs := 1.0              # his arms hang down as he bends (0: they go with his chest)
	var boots := {}               # "l"/"r" -> where that ankle stands (his own space)
	var pod := false              # he comes to stand at your pod: no boot of his goes under its rim
	var stands := 0.0             # how much of that he shows
	var spin := 0.0               # how fast he's turning there (radians a second), and how far he has
	var turned := 0.0
	var gun_down := 0.0           # his blaster's in the one hand, down by his leg
	var both := false             # ... and the other hand by his side, not before him
	var by_side := 0.0
	var quick := 8.0
	var _breath := randf() * 6.0
	var _now := [Vector3.ZERO, Vector3.ZERO]
	var _v := [Vector3.ZERO, Vector3.ZERO]

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		var dt := minf(delta, 0.05)
		var want := [Vector3(lean, turn, tip), hips]
		for i in 2:
			_v[i] += ((want[i] - _now[i]) * quick * quick - _v[i] * 2.0 * quick) * dt
			_now[i] += _v[i] * dt
		_breath += dt
		var at: Vector3 = _now[0]
		at += Vector3(0.016 * sin(_breath * 1.5), 0.022 * sin(_breath * 0.62), 0.012 * sin(_breath * 0.81 + 1.0)) * TrooperRig.ease(stands)
		if at.length() < 0.002 and (_now[1] as Vector3).length() < 0.002 and stands <= 0.0 and not pod:
			return
		var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
		var to_sk := to_rig.basis.orthonormalized().inverse()
		var legs := {}
		for s in ["l", "r"]:
			legs[s] = [rig.bone_at(s + "_foot"), rig.bone_basis(s + "_foot")]
		var across := (to_sk * Vector3.RIGHT).normalized()
		var bend := Quaternion(across, at.x)
		var round := Quaternion((to_sk * Vector3.UP).normalized(), at.y) * Quaternion((to_sk * Vector3.BACK).normalized(), -at.z)
		var hip: int = rig._bone.pelvis
		var up := sk.get_bone_parent(hip)
		var by := to_rig.basis.inverse() * (_now[1] as Vector3)
		sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) + (sk.get_bone_global_pose(up).basis.inverse() * by if up != -1 else by))
		BodyLayer._turn(sk, hip, Quaternion.IDENTITY.slerp(bend, 0.35) * Quaternion.IDENTITY.slerp(round, 0.25))
		for e in BodyLayer.BACK:
			BodyLayer._turn(sk, sk.find_bone(BodyLayer.VB + String(e[0])), Quaternion.IDENTITY.slerp(bend, 0.65 * float(e[1])) * Quaternion.IDENTITY.slerp(round, 0.75 * float(e[1])))
		for s in ["l", "r"]:
			BodyLayer._turn(sk, rig._bone[s + "_upper"], Quaternion.IDENTITY.slerp(bend.inverse(), hangs))
			var on: Vector3 = legs[s][0]
			if boots.has(s):
				on = on.lerp(rig.global_transform * (boots[s] as Vector3), TrooperRig.ease(stands))
				on.y += 0.07 * clampf(absf(spin) * 0.6, 0.0, 1.0) * maxf(0.0, sin(turned * 4.0 + (0.0 if s == "l" else PI))) * stands
			if pod:
				var off := Vector3(on.x - MY_POD.x, 0, on.z - MY_POD.z)
				on += off.normalized() * maxf(0.0, 1.02 - off.length())
			rig.put_foot(s, on, 1.0, legs[s][1])


## A hand that's laid on something turns his whole forearm with it, as far as
## it goes: left to the wrist alone the glove sits askew on the arm. And the
## fingers of a flat hand lie side by side.
class Wrists:
	extends SkeletonModifier3D
	var rig: TrooperRig

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		for s: String in rig.body.hands:
			var h: Array = rig.body.hands[s]
			var w := TrooperRig.ease(float(h[1]))
			if h.size() < 4 or w <= 0.0:
				continue
			var fore: int = rig._bone[s + "_fore"]
			var hand: int = rig._bone[s + "_hand"]
			var rest := sk.get_bone_rest(hand)
			var along := rest.origin.normalized()
			var lies := sk.get_bone_pose_rotation(hand)
			var q := lies * rest.basis.get_rotation_quaternion().inverse()
			var by := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(along), q.w), -PI, PI) * 0.8 * w
			sk.set_bone_pose_rotation(fore, (sk.get_bone_pose_rotation(fore) * Quaternion(along, by)).normalized())
			sk.set_bone_pose_rotation(hand, (Quaternion(along, -by) * lies).normalized())
			_side_by_side(sk, s, w * smoothstep(0.45, 0.15, float((h[3] as Dictionary).get("grip", 0.3))))

	## How far each may stand off from the middle one (degrees; first his thumb).
	const OFF := {0: 30.0, 1: 2.0, 3: 2.0, 4: 4.0}

	func _side_by_side(sk: Skeleton3D, s: String, w: float) -> void:
		var all: Dictionary = rig._finger_chains.get(s, {})
		if w <= 0.0 or all.size() < 5:
			return
		var way := func(f: int, j: int) -> Vector3: return sk.get_bone_global_pose(all[f][j + 1]).origin - sk.get_bone_global_pose(all[f][j]).origin
		var mid: Vector3 = (way.call(2, 0) as Vector3).normalized()
		var row := sk.get_bone_global_pose(all[1][0]).origin - sk.get_bone_global_pose(all[4][0]).origin
		var n := mid.cross(row).normalized()          # out of his palm, or out of the back of his hand
		for f: int in OFF:
			for j in 2 if f > 0 else 1:
				var d: Vector3 = way.call(f, j)
				d -= n * d.dot(n)
				var off := mid.signed_angle_to(d.normalized(), n)
				var keep := clampf(off, -deg_to_rad(OFF[f]), deg_to_rad(OFF[f]))
				BodyLayer._turn(sk, all[f][j], Quaternion(n, (keep - off) * w))


func _soldier(id: String, what: String, at: Vector3, yaw: float, paint := "") -> Soldier:
	var s := Soldier.new()
	s.place = self
	if what in ["b1", "b2"]:
		s.rig = DroidRig.create(false, false, false, what, paint)
		s.big = what == "b2"
	else:
		var r := TrooperRig.create(1.8, Color.WHITE, VnBust.look_of(what), true)
		r.anim_set = "loco"
		s.rig = r
		s.man = true
		s.stand = Node3D.new()
		add_child(s.stand)
		men[id] = s.stand
	add_child(s.rig)
	s.rig.position = at
	s.yaw = deg_to_rad(yaw)
	s.rig.rotation.y = s.yaw
	LiveStage.show_up(s.rig)
	if s.rig.body != null and not s.man:
		s.rig.body.aim_rate = 5.0
	elif s.rig.body != null:
		s.bow = Bow.new()
		s.bow.rig = s.rig
		s.rig.hinged = {"l": true, "r": true}
		var sk: Skeleton3D = s.rig.skeleton()
		sk.add_child(s.bow)
		sk.move_child(s.bow, s.rig.body.get_index())      # (his back first, then his gun, his head and his hands)
		var w := Wrists.new()
		w.rig = s.rig
		sk.add_child(w)
	all[id] = s
	return s


func _away(id: String) -> void:
	var s: Soldier = all[id]
	s.rig.visible = false
	s.rig.process_mode = Node.PROCESS_MODE_DISABLED


func _enter(id: String, at: Vector3, yaw := 180.0) -> Soldier:
	var s: Soldier = all[id]
	s.rig.process_mode = Node.PROCESS_MODE_INHERIT
	s.rig.visible = true
	s.rig.position = at
	s.yaw = deg_to_rad(yaw)
	s.rig.rotation.y = s.yaw
	return s


# ---------------------------------------------------------------- shooting

## He shoots at what he's aiming at. `miss`: how far beside it the bolt goes
## (it flies on till something stops it). `kills`: the one it hits falls.
func _shoot(id: String, kills := false, miss := Vector3.ZERO, power := 1.0) -> void:
	var s: Soldier = all[id]
	var to: Variant = s.at()
	if s.down or not s.rig.visible or to == null:
		return
	var from: Vector3 = s.rig.muzzle()
	var hit: Soldier = s.aim if s.aim is Soldier and miss == Vector3.ZERO else null
	var end: Vector3 = to
	if hit != null:
		end += Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.12, 0.14), 0)
	else:
		end = _flies_to(from, ((to as Vector3) + miss - from).normalized())
	var dir := (end - from).normalized()
	var col := BLUE if s.man else RED
	s.rig.recoil()
	fx.muzzle(from, dir, col, 1.0 if not s.big else 1.3)
	noise("blaster_clone" if s.man else ("blaster_b2" if s.big else "blaster_light"), from, 1.0 if s.man else 0.0, 1.0, 9.0)
	var takes := fx.bolt(from, end, col, "air", power)
	var near := Geometry3D.get_closest_point_to_segment(head_at, from, end).distance_to(head_at)
	if near < 1.4:
		later(takes * 0.5, func(): noise("bolt_past", null, -1.0))
	later(takes, func(): _lands(end, dir, col, hit, kills))


## Where a bolt that hits nobody ends.
func _flies_to(from: Vector3, dir: Vector3) -> Vector3:
	var best := 16.0
	for c in _covers + [AABB(MY_POD - Vector3(0.72, 0, 0.72), Vector3(1.44, 3.0, 1.44))]:
		if (c as AABB).has_point(from):
			continue
		var p: Variant = (c as AABB).intersects_ray(from, dir)
		if p != null and (p as Vector3).distance_to(from) > 0.4:
			best = minf(best, (p as Vector3).distance_to(from))
	# the walls, the deck, the roof; and out through the door
	var out := absf((from + dir * 3.0).x) < 0.8
	for e in [[Vector3.RIGHT, 7.0], [Vector3.LEFT, 7.0], [Vector3.BACK, 2.6 if not out else 9.0], [Vector3.FORWARD, 12.0], [Vector3.DOWN, -0.03], [Vector3.UP, 4.8]]:
		var k := dir.dot(e[0])
		if k > 0.001:
			best = minf(best, maxf(0.3, (float(e[1]) - from.dot(e[0])) / k))
	return from + dir * best


func _lands(at: Vector3, dir: Vector3, col: Color, hit: Soldier, kills: bool) -> void:
	if hit != null:
		fx._pop("flare", at - dir * 0.15, Color(col.lerp(Color.WHITE, 0.5), 1.0), 0.5, 1.1, 0.13)
		fx.sparks(at - dir * 0.1, -dir, 16 if not hit.big else 24, Color(1.0, 0.75, 0.35), 1.1)
		fx.puff(at - dir * 0.1, 3, Color(0.16, 0.15, 0.15, 0.5), 0.4, 0.7)
		fx.flash(at - dir * 0.3, col, 2.4, 3.4, 0.12)
		noise("hit_armour" if hit.man else "hit_metal", at, 1.0)
		if hit.rig.body != null:
			hit.rig.body.rock(dir, 1.6 if not hit.big else 0.7)
		if kills:
			_falls(hit, dir)
		return
	fx._pop("flare", at - dir * 0.12, Color(col.lerp(Color.WHITE, 0.4), 1.0), 0.45, 0.95, 0.12)
	fx.sparks(at - dir * 0.08, (-dir + Vector3(0, 0.5, 0)).normalized(), 14, Color(1.0, 0.7, 0.35), 1.2)
	fx.puff(at - dir * 0.12, 3, Color(fx.dust.lightened(0.15), 0.5), 0.45, 0.6)
	fx.flash(at - dir * 0.3, col, 2.0, 3.2, 0.12)
	if at.y < 0.1:
		fx.mark(at, Vector3.UP, 0.5, col)
	noise("hit_ground", at, 0.0)


## A droid's had it: it comes to pieces, or (fall) goes over as it is.
func _falls(s: Soldier, dir: Vector3, fall := "") -> void:
	if s.down:
		return
	s.down = true
	noise("droid_break_deck", s.pos(), 2.0)
	if s.over_to != Vector3.ZERO:
		dir = s.over_to
	if fall == "" and not s.big:
		var w := DroidWreck.from_rig(s.rig, self, dir * 1.7 + Vector3(0, 0.7, 0), false, func(_x, _z): return 0.05)
		if w != null:
			LiveStage.show_up(w)
			s.rig.visible = false
			s.rig.process_mode = Node.PROCESS_MODE_DISABLED
			var b := w.body()
			if b != null:
				fx.smoulder(b, 5.0)
			return
	var d: DroidRig = s.rig
	d._dying = true
	d.body.active = false
	d._player.speed_scale = 1.6
	d._player.play(fall if fall != "" else "death_front", 0.12)
	if d._gun != null:
		d._gun.visible = false


# ---------------------------------------------------------------- the first of it, through the frost

func _breach() -> void:
	_door_want = 1.0
	_door_on = 2.6
	_alarm_on = 1.0
	for n in _leaf:
		(n as Node3D).visible = false
	fx.explosion(Vector3(0, 0.9, 2.9), 1.7, Color(1.0, 0.7, 0.36), false)
	fx.sparks(Vector3(0.6, 2.6, 2.7), Vector3(0.2, 0.5, -1), 40, Color("ffb45a"), 1.7)
	fx.sparks(Vector3(-0.7, 2.0, 2.7), Vector3(-0.3, 0.3, -1), 40, Color("ffb45a"), 1.6)
	noise("boom_grenade", Vector3(0, 1, 3), 5.0, 0.9, 20.0)
	noise("boom_big", null, -4.0)
	later(0.3, func(): noise("klaxon", Vector3(5.5, 3, 2), -10.0, 0.9, 5.0))
	_jolt = 1.0
	_lamp_v += Vector2(-2.3, 0.9)
	stage.shake(16.0, 0.8)
	for i in 14:
		var b := _shard(rng.randf_range(0.16, 0.62) if i > 2 else 0.8)
		b.position = Vector3(rng.randf_range(-0.5, 0.5), 0.5 + i * 0.22, 2.7)
		_bits.append([b, Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(0.6, 3.4), rng.randf_range(-6.5, -2.0)), Vector3(rng.randf_range(-7, 7), rng.randf_range(-5, 5), rng.randf_range(-6, 6)), 90.0])
	for e in [[Vector3(0, 1.0, 4.2), 2.4, 14, Vector3(1.0, 0.8, 1.4), 0.42], [Vector3(0, 3.4, 1.6), 2.4, 10, Vector3(1.8, 0.5, 1.2), 0.30], [Vector3(0.0, 0.5, 1.5), 2.0, 9, Vector3(2.4, 0.3, 1.2), 0.24]]:
		smoke(e[0], e[1], Color(0.62, 0.50, 0.40, e[4]), e[2], Vector3(0.06, 0.12, -0.22), e[3], 6.0)
	var g1: Soldier = all.g1
	var g2: Soldier = all.g2
	var minks: Soldier = all.minks
	var rook: Soldier = all.rook
	var cider: Soldier = all.cider
	var door := Vector3(0.1, 1.35, 3.4)
	later(0.3, func(): g1.aim = door)
	later(0.45, func(): g2.aim = door + Vector3(-0.3, 0, 0))
	for x in [[0.85, "g1", 0.3], [1.05, "g2", -0.4], [1.3, "g1", 0.1], [1.55, "g2", 0.35]]:
		later(x[0], _shoot.bind(x[1], false, Vector3(x[2], rng.randf_range(-0.3, 0.5), 0)))
	# Rook first, then Minks, then Cider: out of the smoke and to the sides
	later(0.75, func():
		rook.aim = g1
		rook.go([Vector3(0.34, 0, 2.6), Vector3(0.40, 0, 1.6), Vector3(1.05, 0, 0.85)]))
	later(1.15, func():
		minks.aim = g2
		minks.go([Vector3(-0.35, 0, 2.7), Vector3(-1.0, 0, 1.0)]))
	later(1.9, func():
		cider.go([Vector3(0.05, 0, 2.8), Vector3(0.12, 0, 0.55)])
		cider.aim = all.g3)
	later(1.35, _shoot.bind("rook", false, Vector3(0.25, 0.3, 0)))
	later(1.62, _shoot.bind("rook", true))
	later(1.95, _shoot.bind("minks", false, Vector3(-0.5, 0.2, 0)))
	# the one that's left backs up against your pod
	later(1.7, func(): g2.go([Vector3(-0.1, 0, -3.35)], false, 1.7))
	later(2.1, _shoot.bind("g2", false, Vector3(0.6, 0.1, 0)))
	later(2.45, _shoot.bind("g2", false, Vector3(-0.4, 0.4, 0)))
	later(2.75, _shoot.bind("minks", false, Vector3(0.72, 0.42, 0)))
	later(2.92, _glass_hit)
	later(3.35, _shoot.bind("minks", true))
	later(3.42, func():
		_jolt = 0.9
		noise("hull_hit", null, -3.0, 1.2))
	# two more, from the sides
	later(2.2, func():
		_enter("g3", Vector3(4.15, 0, -1.75), -60.0).go([Vector3(2.95, 0, -2.10)])
		all.g3.aim = rook)
	later(2.9, _shoot.bind("g3", false, Vector3(0.5, 0.3, 0)))
	later(3.3, _shoot.bind("g3", false, Vector3(-0.4, -0.2, 0)))
	later(3.6, _shoot.bind("cider", true))
	later(3.3, func():
		_enter("g4", Vector3(-4.2, 0, 0.9), 90.0).go([Vector3(-2.7, 0, -1.9)])
		all.g4.aim = minks)
	later(4.0, _shoot.bind("g4", false, Vector3(0.3, 0.35, 0)))
	later(4.1, func(): rook.aim = all.g4)
	later(4.35, _shoot.bind("rook", false, Vector3(0.3, 0.1, 0)))
	later(4.6, _shoot.bind("rook", true))
	# and Minks is at the glass
	later(4.2, func():
		minks.aim = null
		minks.go([Vector3(-0.55, 0, -2.0), MY_POD + Vector3(0.0, 0, 1.04)])
		minks.face = MY_POD + Vector3(0.10, 1, 0)
		minks.clip = "gest/weight_shift"
		minks.over = 0.35
		minks.bow.both = true
		minks.bow.boots = {"l": Vector3(0.16, 0.11, 0.0), "r": Vector3(-0.12, 0.11, -0.07)})
	later(4.9, func():
		rook.aim = null
		cider.aim = null
		cider.face = Vector3(-4, 1, -1)      # (the side the last one came in by; not across Rook)
		rook.face = Vector3(0, 1, 5))
	later(6.0, func():
		_wiping = 0.0
		_sees = true)
	later(6.5, func(): goes("edge", 0.0, 1.5))
	later(7.0, func(): done.emit("breach"))


## A torn piece of the door, black round its edge.
func _shard(size: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rng.randi_range(5, 8)
	var line := []
	for i in n:
		var a := -TAU * i / n + rng.randf_range(-0.3, 0.3)
		line.append(Vector2(cos(a), sin(a) * 1.3) * size * rng.randf_range(0.45, 1.0))
	var thick := 0.035
	var bend := rng.randf_range(-0.28, 0.28) / size
	var on := func(p: Vector2, side: float) -> Vector3: return Vector3(p.x, p.y, side * thick + bend * p.x * p.x)
	for i in n:
		var a: Vector2 = line[i]
		var b: Vector2 = line[(i + 1) % n]
		for tri in [[on.call(Vector2.ZERO, 1.0), on.call(a, 1.0), on.call(b, 1.0)], [on.call(Vector2.ZERO, -1.0), on.call(b, -1.0), on.call(a, -1.0)],
				[on.call(a, 1.0), on.call(a, -1.0), on.call(b, 1.0)], [on.call(b, 1.0), on.call(a, -1.0), on.call(b, -1.0)]]:
			for v in tri:
				st.add_vertex(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = worn(Color("353b42"), 1.1, 1.0, 0.5, 0.5, 0.0)
	add_child(m)
	return m


## A bolt that was meant for a droid: the glass holds, just.
func _glass_hit() -> void:
	crack = Vector4(0.27, 1.98, 0.42, 1.0)
	goes("crack", Vector4(0.27, 1.98, 0.42, 0.0), 2.6)
	_jolt = 1.0
	noise("lamp_break", null, 0.0, 0.8)
	noise("hit_metal", null, 1.0, 0.7)
	stage.shake(8.0, 0.3)


## Minks clears the glass: his palm goes flat onto it, across it and back and
## across again, from his shoulder, a hand's breadth lower each time, and off it
## comes. Where it's been you can see him.
const WIPE_ON := 0.80             # his palm is there (seconds)
const STROKE := 0.60              # one way across
const STROKES := [[Vector2(-0.25, 1.82), Vector2(0.11, 1.80)], [Vector2(0.10, 1.685), Vector2(-0.25, 1.69)], [Vector2(-0.24, 1.565), Vector2(0.08, 1.555)]]
const WIPE_OFF := WIPE_ON + STROKE * 3.0 + 0.06
const WIPE_GONE := WIPE_OFF + 0.75
const SIDE := Vector3(0.26, 0.80, 0.10)      # (his left hand when it hangs by his side)
var _wipe_last := Vector2.ZERO    # where his palm left it


## Where his palm is on it (metres round, metres up) so long after it got there.
static func _across(u: float) -> Vector2:
	var out := Vector2.ZERO
	for i in STROKES.size():
		var k := clampf(u / STROKE - i, 0.0, 1.0)
		var a: Vector2 = STROKES[i][0]
		var b: Vector2 = STROKES[i][1]
		# (it bows upwards: his arm goes round his shoulder. And it's on its way
		# down to the next one before it has quite stopped)
		var on := a.lerp(b, smoothstep(0.0, 1.0, k)) + Vector2(0, 0.05 * sin(PI * k))
		out = on if i == 0 else Vector2(on.x if k > 0.0 else out.x, lerpf(out.y, on.y, smoothstep(-0.13, 0.13, u - i * STROKE)))
	return out


func _wipes(delta: float) -> void:
	if _wiping < 0.0 or _wiping >= WIPE_GONE:
		return
	var was := _wiping
	_wiping += delta
	var u := _wiping
	var minks: Soldier = all.minks
	var r: TrooperRig = minks.rig
	if r.body == null:
		return
	if u >= WIPE_GONE:
		r.body.hands = {}
		return
	var g := _across(clampf(u, WIPE_ON, WIPE_OFF) - WIPE_ON) if u < WIPE_OFF else _wipe_last
	if u < WIPE_OFF:
		_wipe_last = g
	var n: Node3D = mine.node
	var a := g.x / POD_R
	var out := n.global_basis * Vector3(sin(a), 0, cos(a))
	var round := n.global_basis * Vector3(cos(a), 0, -sin(a))
	var at := n.global_transform * Vector3(sin(a) * POD_R, g.y, cos(a) * POD_R) + out * 0.004
	# (his fingers go on along his forearm: his elbow is out to his left, and follows)
	var up := (round * (g.x * 0.62 + 0.26) + Vector3.UP * 0.62).normalized()
	# from his side up to the glass, and down again, by way of the air before
	# him, or it would go through the pane
	var me := r.global_transform
	var comes := u < WIPE_OFF
	var on := smoothstep(0.0, 1.0, u / WIPE_ON) if comes else 1.0 - smoothstep(0.0, 1.0, (u - WIPE_OFF) / (WIPE_GONE - WIPE_OFF))
	var side := me * SIDE
	var half := me * (Vector3(0.18, 1.24, 0.40) if comes else Vector3(0.32, 1.14, 0.43))
	var p := side.lerp(half, on).lerp(half.lerp(at, on), on)
	# (no nearer to the pane on the way than the length of his fingers)
	var axis := n.global_position
	var flat := Vector3(p.x - axis.x, 0, p.z - axis.z)
	p += flat.normalized() * maxf(0.0, POD_R + 0.004 + 0.10 * sin(PI * on) - flat.length())
	var fingers := (me.basis * Vector3(0.08, -1.0, 0.3)).normalized().slerp(up, smoothstep(0.0, 0.9, on))
	var palm := (me.basis * Vector3(-1.0, 0.1, 0.1)).normalized().slerp(-out, smoothstep(0.1, 0.85, on))
	# (and as his hand goes over to his other side his elbow stays back by his ribs,
	# or it would be through the glass)
	var elbow := Vector3(0.75, -0.65, -0.1).lerp(Vector3(0.55, -0.80, -0.38), smoothstep(-0.20, 0.10, g.x) * on)
	r.body.hands = {"l": [p, maxf(clampf(u / 0.45, 0.0, 1.0), minks.bow.by_side) * clampf((WIPE_GONE - u) / 0.45, 0.0, 1.0), 0.0,
			{"fingers": fingers, "palm": palm, "elbow": elbow, "grip": lerpf(0.25, -0.12, on)}]}
	# his weight's behind it, and his shoulders go with his arm
	var goes_on := smoothstep(0.0, 1.0, u / 0.5) * (1.0 - smoothstep(WIPE_OFF, WIPE_GONE, u))
	var high := smoothstep(1.71, 1.86, g.y)      # (up on his toes to the top of it, back from it for the last)
	minks.bow.lean = lerpf(0.10, 0.27, high) * goes_on
	minks.bow.turn = (-0.10 - 0.35 * g.x) * goes_on
	minks.bow.tip = 0.12 * g.x * goes_on
	minks.bow.hips = Vector3(-0.05 - 0.50 * g.x, lerpf(-0.03, 0.0, high), lerpf(-0.03, 0.08, high)) * goes_on
	if u > WIPE_ON and u < WIPE_OFF:
		wipe(g + Vector2(up.dot(round), up.y) * 0.03, 0.115)
	for i in STROKES.size():
		if was < WIPE_ON + STROKE * i and u >= WIPE_ON + STROKE * i:
			noise("job_cloth", null, -5.0, 1.0)
	# (first he sees to the glass, then to who's behind it)
	r.body.look_at = null if not _sees else at.lerp(_pos, smoothstep(WIPE_ON + 0.2, WIPE_ON + 0.8, u))


## A small panel on a post: its keys, its light, its cable to the pod's foot.
func panel(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	var steel := worn(Color("5d666e"), 1.2, 0.9, 0.5, 0.45, 0.25)
	var dark := worn(Color("20252b"), 1.2, 0.8, 0.55, 0.3, 0.2)
	lathe([[0.0, 0.0], [0.15, 0.0], [0.15, 0.025], [0.12, 0.05], [0.045, 0.07], [0.038, 0.10], [0.038, 0.84], [0.0, 0.84]], dark, Vector3.ZERO, 0, 360, 20, n)
	lathe([[0.050, 0.50], [0.056, 0.52], [0.056, 0.60], [0.050, 0.62]], steel, Vector3.ZERO, 0, 360, 20, n)
	pod_keys(n, Vector3(0, 0.90, 0.01))
	cable([Vector3(0, 0.07, -0.05), Vector3(0.05, 0.05, -0.12), Vector3(0.0, 0.09, -0.24)], 0.022, dark, n)
	return n


## Cider's left hand on its keys, his blaster down by his leg in the other one.
var _keys_w := 0.0                # how far his hand is there

func _types(delta: float) -> void:
	if _keys_t < 0.0 and _keys_w <= 0.0:
		return
	var r: TrooperRig = (all.cider as Soldier).rig
	_keys_w = move_toward(_keys_w, 1.0 if _keys_t >= 0.0 else 0.0, delta / (0.6 if _keys_t >= 0.0 else 0.35))
	r.one_hand = Vector3(-0.30, -0.85, 0.42)
	r.one_hand_w = TrooperRig.ease(_keys_w)
	if _keys_w <= 0.0:
		r.body.hands = {}
		return
	var was := _keys_t
	if _keys_t >= 0.0:
		_keys_t += delta
		_keyed = _keys_t
	var top: Node3D = _panel.get_child(2)
	var beat := 0.34
	var i := int(_keyed / beat)
	var u := fposmod(_keyed, beat) / beat
	var spot := func(j: int) -> Vector3: return Vector3(-0.09 + 0.06 * ((j * 3 + j / 4) % 4), 0.0, 0.022 + 0.045 * ((j * 7 / 3) % 2))
	var on: Vector3 = (spot.call(i) as Vector3).lerp(spot.call(i + 1), smoothstep(0.35, 0.95, u))
	var up := 0.030 + 0.030 * sin(PI * smoothstep(0.2, 1.0, u))
	var b := top.global_basis.orthonormalized()
	# (the palm is what's placed: it's behind the fingertips, on the side his arm comes from)
	r.body.hands = {"l": [top.global_position + b * (on + Vector3(-0.055, up + 0.020, 0.070)), _keys_w, 0.0,
			{"fingers": (b * Vector3(0.55, -0.35, -0.80)).normalized(), "palm": (b * Vector3(0.1, -1, 0.35)).normalized(), "elbow": Vector3(0.75, -0.65, -0.15), "grip": 0.22}]}
	if _keys_t > 0.5 and int(was / beat) != i:
		noise("switches", _panel.position + Vector3(0, 0.9, 0), -10.0, 1.1 + 0.08 * (i % 3))


# ---------------------------------------------------------------- the pod opens

func _orders() -> void:
	var minks: Soldier = all.minks
	var rook: Soldier = all.rook
	var cider: Soldier = all.cider
	minks.rig.body.look_at = null
	_sees = false
	if _wiping >= 0.0:
		_wiping = maxf(_wiping, WIPE_OFF)      # (the hand comes off the glass)
	# (he turns round when his hand's away from it, not with it)
	later(maxf(0.0, WIPE_GONE - 0.2 - _wiping) if _wiping >= 0.0 else 0.0, func(): minks.face = Vector3(0.6, 1, 4))
	rook.face = null
	rook.aim = null
	rook.go([Vector3(1.2, 0, 0.7)])
	later(0.9, func():
		rook.low = true
		rook.aim = Vector3(0.0, 1.3, 5.0))
	later(0.7, func():
		cider.face = null
		cider.go([Vector3(0.95, 0, -1.6), MY_POD + Vector3(sin(PANEL_A) * 1.58 + 0.10, 0, cos(PANEL_A) * 1.58)])
	)
	later(2.4, func():
		cider.face = _panel.position + Vector3(-0.12, 0, 0)
		cider.low = true
		_keys_t = 0.0)


func _opens() -> void:
	_open_t = 0.0
	noise("pod_open", null, 2.0)
	noise("gas_burst", null, -6.0, 1.2)
	_air.emitting = true
	goes("dull", 0.0, 1.6)
	goes("soft", 0.0, 3.2)
	goes("edge", 0.0, 2.4)
	create_tween().tween_method(func(k): pod_light(mine, k), float(mine.power), 0.75, 1.5)
	# the cold rolls out over the deck
	var p := smoke(MY_POD + Vector3(0, 0.45, 0.9), 1.1, Color(0.72, 0.86, 0.98, 0.30), 16, Vector3(0, -0.12, 0.7), Vector3(0.5, 0.25, 0.2), 2.6)
	p.preprocess = 0.0
	later(3.0, func(): p.emitting = false)


func _step_open(delta: float) -> void:
	if _open_t < 0.0 or _open_t > 9.0:
		return
	var was := _open_t
	_open_t += delta
	var u := clampf((_open_t - 0.25) / 1.7, 0.0, 1.0)
	pane_to(mine, u * u * (3.0 - 2.0 * u))
	if was < 1.0 and _open_t >= 1.0:
		# nothing holds you up any more
		head_quick = 2.6
		head_at = MY_POD + Vector3(0.02, 1.24, -0.20)
		head_see = MY_POD + Vector3(0.1, 0.78, 2.6)      # (not so far that you look at the pod's own foot, with nobody on it)
		head_roll = 0.16
		breath_every = 2.2
		breath_deep = 2.2
		noise("body_fall", null, -4.0)
	if was < 2.3 and _open_t >= 2.3:
		head_see = Vector3(0.2, 1.15, 2.0)
		head_roll = 0.05
		_air.emitting = false
	if was < 2.9 and _open_t >= 2.9:
		done.emit("open")


# ---------------------------------------------------------------- the end of the fight

func _fight() -> void:
	var minks: Soldier = all.minks
	var rook: Soldier = all.rook
	var cider: Soldier = all.cider
	var big: Soldier = all.big
	var a1: Soldier = all.a1
	var a2: Soldier = all.a2
	var a3: Soldier = all.a3
	var a4: Soldier = all.a4
	head_quick = 3.0
	breath_every = 1.9
	# they come down the corridor, two and two
	_enter("a1", Vector3(0.35, 0, 5.2)).go([Vector3(0.2, 0, 3.0), Vector3(-0.45, 0, 0.75)])
	a1.aim = minks
	_enter("a2", Vector3(-0.35, 0, 6.7)).go([Vector3(-0.1, 0, 3.0), Vector3(0.28, 0, 1.35)])
	a2.aim = rook
	later(0.25, _shoot.bind("a1", false, Vector3(0.6, 0.5, 0)))
	later(0.4, func():
		minks.face = null
		minks.aim = a1
		minks.go([Vector3(-1.26, 0, -2.0)]))
	later(0.55, func(): rook.aim = a1)
	later(0.8, _shoot.bind("rook", false, Vector3(-0.25, 0.2, 0)))
	later(0.95, _shoot.bind("a1", false, Vector3(0.0, 1.55, 0)))      # (into the lid over your head)
	later(1.15, func(): minks.low = true)
	later(1.2, _shoot.bind("minks", false, Vector3(0.2, 0.3, 0)))
	later(1.45, _shoot.bind("minks"))
	later(1.6, _shoot.bind("minks", true))
	later(1.3, _shoot.bind("a2", false, Vector3(0.35, 0.2, 0)))
	later(1.7, func(): rook.aim = a2)
	later(1.75, _shoot.bind("a2", false, Vector3(-0.2, -0.5, 0)))
	# Cider leaves your pod alone for a moment
	later(1.5, func():
		_keys_t = -1.0
		cider.aim = a2)
	later(2.05, _shoot.bind("cider"))
	later(2.2, _shoot.bind("rook", true))
	# two more: one never gets past the door
	later(1.9, func():
		_enter("a3", Vector3(-0.3, 0, 5.6)).go([Vector3(-0.15, 0, 3.0), Vector3(-0.35, 0, 1.25)])
		a3.aim = rook
		_enter("a4", Vector3(0.4, 0, 6.9)).go([Vector3(0.25, 0, 3.1), Vector3(0.40, 0, 1.95)])
		a4.aim = rook)
	later(2.7, func(): minks.aim = a3)
	later(2.9, _shoot.bind("a3", false, Vector3(0.4, 0.2, 0)))
	later(3.05, _shoot.bind("minks", true))
	later(3.0, func(): rook.aim = a4)
	later(3.25, _shoot.bind("rook", false, Vector3(0.4, 0.1, 0)))
	later(3.4, _shoot.bind("a4", false, Vector3(0.3, 0.15, 0)))
	later(3.7, _shoot.bind("a4", false, Vector3(-0.2, -0.45, 0)))
	later(3.5, func(): cider.aim = a4)
	later(3.95, _shoot.bind("cider", true))
	# the big one
	later(2.7, func():
		_enter("big", Vector3(0.05, 0, 6.9)).go([Vector3(0.05, 0, 2.7), Vector3(0.30, 0, -1.05)], false, 1.75)
		big.aim = rook
		noise("step_b2", Vector3(0, 0, 6), 6.0))
	for x in [[4.5, "rook", 0.5], [4.72, "rook", 0.3]]:
		later(x[0], _shoot.bind(x[1], false, Vector3(x[2], 0.4, 0)))
	later(4.3, func():
		rook.aim = big
		cider.aim = big
		minks.aim = big)
	for x in [[4.85, "rook"], [5.2, "minks"], [5.55, "rook"], [6.6, "minks"], [6.85, "cider"], [7.15, "minks"]]:
		later(x[0], _shoot.bind(x[1]))
	for x in [[5.0, 0.5], [5.12, 0.3], [5.7, -0.15], [5.82, 0.1]]:
		later(x[0], _shoot.bind("big", false, Vector3(x[1], -0.35, 0), 1.25))
	later(5.75, func():
		# (that crate won't stop another one)
		_bits_off(Vector3(2.12, 0.9, 1.42), 8)
		rook.low = false
		rook.go([Vector3(1.28, 0, -0.9), Vector3(1.10, 0, -2.40)]))
	later(6.2, func():
		big.aim = minks
		minks.low = false)      # (it's close and tall by now: nobody shoots up at it from his knee)
	later(6.5, _shoot.bind("big", false, Vector3(0.3, -0.3, 0), 1.25))
	later(6.62, _shoot.bind("big", false, Vector3(-0.2, -0.5, 0), 1.25))
	# it has seen you
	later(7.0, func():
		big.aim = _pos + Vector3(0, -0.05, 0)
		head_see = big.pos() + Vector3(0, 1.75, 0))
	later(7.55, func():
		minks.go([Vector3(-1.32, 0, -2.35)], false))
	for x in [[7.5, "rook"], [7.72, "minks"], [7.9, "rook"], [8.05, "minks"], [8.16, "cider"]]:
		later(x[0], _shoot.bind(x[1]))
	later(8.22, _shoot.bind("minks"))
	later(8.3, func():
		big.way = []
		big.yaw = atan2(MY_POD.x - 0.15 - big.pos().x, MY_POD.z - big.pos().z)
		big.rig.rotation.y = big.yaw
		_falls(big, Vector3(0, 0, -1), "death_front")
		noise("droid_break", big.pos(), 3.0, 0.7))
	later(8.6, func(): head_see = Vector3(-0.1, 0.45, -2.6))
	later(9.55, func():
		noise("crate_land", null, 0.0, 0.8)
		noise("body_fall", null, 3.0, 0.6)
		_jolt = 0.8
		stage.shake(9.0, 0.35)
		fx.puff(Vector3(-0.2, 0.1, -2.7), 8, Color(0.55, 0.5, 0.45, 0.4), 0.9, 1.0, 1.3)
		fx.sparks(Vector3(-0.2, 1.0, -1.9), Vector3(0, 1, 0), 18, Color("ffd9a0"), 1.0)
		fx.smoulder(big.rig, 9.0))
	later(9.9, func():
		for k in ["minks", "rook", "cider"]:
			if k != "rook":
				all[k].aim = null)
	later(10.4, func(): done.emit("fight"))


## Bits knocked off something.
func _bits_off(at: Vector3, n: int) -> void:
	noise("cover_smash", at, 2.0)
	var mat := worn(Color("8d8470"), 0.8, 0.8, 0.6, 0.2, 0.0)
	for i in n:
		var b := box(Vector3(rng.randf_range(0.06, 0.22), rng.randf_range(0.03, 0.08), rng.randf_range(0.06, 0.2)), at + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), mat)
		_bits.append([b, Vector3(rng.randf_range(-2, 2), rng.randf_range(1.5, 4), rng.randf_range(-3, 0.5)), Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9)), 0.0])


func _fly(delta: float) -> void:
	for e in _bits.duplicate():
		var n: MeshInstance3D = e[0]
		var v: Vector3 = e[1]
		v.y -= 9.8 * delta
		n.position += v * delta
		n.rotation += (e[2] as Vector3) * delta
		var on := 0.075
		if n.position.y < on and v.y < 0.0:
			n.position.y = on
			for p: Vector3 in STANDS:
				# (nothing stays lying where somebody is about to put his boots)
				var off := Vector3(n.position.x - p.x, 0, n.position.z - p.z)
				if off.length() < 0.85:
					v += off.normalized() * (0.95 - off.length()) * 4.0
			if v.y > -1.6:
				_bits.erase(e)
				n.rotation = Vector3(deg_to_rad(float(e[3])), n.rotation.y, 0.0)
				continue
			v = Vector3(v.x * 0.5, -v.y * 0.28, v.z * 0.5)
			e[2] = (e[2] as Vector3) * 0.45
			if v.length() > 1.4:
				noise("hit_metal", n.position, -8.0, 0.8)
		e[1] = v


# ---------------------------------------------------------------- and then it's quiet

func _gathers() -> void:
	var minks: Soldier = all.minks
	var rook: Soldier = all.rook
	var cider: Soldier = all.cider
	breath_every = 3.0
	breath_deep = 1.4
	minks.go([Vector3(-0.85, 0, -2.95)], false)
	minks.face = MY_POD + Vector3(0, 1, 0)
	minks.bow.boots = {}
	minks.clip = "hub/rifle_idle"   # (muzzle to the deck: the fight's over, and that's you he's facing)
	minks.over = 0.5
	minks.rig.body.look_at = _pos
	rook.low = false
	rook.aim = null
	rook.go([Vector3(1.48, 0, -1.45)], false)
	rook.face = Vector3(0, 1, 5)
	cider.aim = null
	cider.low = false
	cider.go([Vector3(1.30, 0, -3.10), HELD_FROM], false)
	cider.face = MY_POD + Vector3(0, 1, 0)
	cider.clip = "gest/weight_shift"
	cider.over = 0.45
	cider.bow.boots = {"l": Vector3(0.15, 0.11, -0.03), "r": Vector3(-0.15, 0.11, -0.10)}
	cider.rig.body.look_at = _pos
	cider.rig.body.look_quick = 8.0      # (his head starts gently when he turns to Minks and back)
	head_see = HELD_FROM + Vector3(0, 1.45, 0)
	head_quick = 2.0
	cider.clip_at = 0.5
	later(0.8, func(): _held = 0.0)
	later(2.2, func():
		rook.face = Vector3(0.3, 1.2, -4)
		done.emit("gather"))
	later(4.2, func(): rook.face = Vector3(0, 1, 5))
	later(6.4, func(): _tells = true)
	later(6.8, func(): head_see = minks.pos() + Vector3(0.1, 1.55, 0))
	later(8.3, func(): _tells = false)
	later(8.6, func(): head_see = HELD_FROM + Vector3(-0.02, 1.45, -0.3))


## You come off the padding, and Cider has you: he leans in at the pod's mouth
## and lays his hand on your shoulder, close enough that his elbow stays bent,
## and there it stays, whatever your head does.
const HELD_FROM := MY_POD + Vector3(0.16, 0, 1.04)
const HELD := MY_POD + Vector3(0.02, 1.27, 0.17)   # where your head is by then
const SHOULDER := Vector3(-0.19, -0.17, 0.06)      # yours, the right one, from your eyes
var _held := -1.0
var _chin_l: OmniLight3D           # the pod's light from below: without it there's a black hole between his chin and his chest
var _tells := false               # he turns to Minks ...
var _tell := 0.0                  # ... and how far he has

func _holds(delta: float) -> void:
	if _held < 0.0:
		return
	var was := _held
	_held += delta
	var u := _held
	var cider: Soldier = all.cider
	var r: TrooperRig = cider.rig
	var goes_on := smoothstep(0.0, 1.0, u / 0.75)
	cider.bow.quick = 6.0
	_chin_l.visible = true
	_chin_l.light_energy = 0.4 * goes_on
	# (to talk to Minks he comes up a little, and his shoulders go round with his
	# head: with his chest still over you his neck stood out of its collar)
	_tell = move_toward(_tell, 1.0 if _tells else 0.0, delta / 0.7)
	var up := smoothstep(0.0, 1.0, _tell)
	cider.bow.lean = lerpf(0.86, 0.58, up) * goes_on
	cider.bow.turn = lerpf(-0.22, 0.30, up) * goes_on
	cider.bow.hips = Vector3(0, -0.02, lerpf(0.10, 0.17, up)) * goes_on
	if was < 0.15 and u >= 0.15:
		head_at = HELD
		head_quick = 2.6
	if was < 1.0 and u >= 1.0:
		noise("job_cloth", null, -9.0, 0.8)
	# (his hand comes up before his own chest first, then out to you as he leans,
	# so his elbow's never straight; it's there as you come into it, and goes with
	# you from then on)
	var at := (HELD + SHOULDER).lerp(_pos + SHOULDER, smoothstep(0.9, 2.0, u))
	at = (r.position + Basis(Vector3.UP, cider.yaw) * Vector3(0.24, 1.12, 0.46)).lerp(at, smoothstep(0.3, 1.25, u))
	r.body.look_at = _pos if not _tells else r.position + Basis(Vector3.UP, cider.yaw + deg_to_rad(46.0)) * Vector3(0, 1.30, 1.5)      # (half round to him, as far as a neck goes)
	# (an open hand on its way, its fingertips up a little; it closes on the plate when it's there)
	var there := smoothstep(0.95, 1.35, u)
	r.body.hands = {"l": [at, clampf((u - 0.05) / 0.8, 0.0, 1.0), 0.0,
			{"fingers": Vector3(-0.12, lerpf(0.42, 0.10, there), -1.0).normalized(), "palm": Vector3(0.1, -1.0, lerpf(-0.42, -0.10, there)).normalized(),
			"elbow": Vector3(0.45, -0.9, 0.0), "grip": lerpf(-0.12, 0.22, there)}]}


# ---------------------------------------------------------------- a frame

func _life(delta: float) -> void:
	for s: Soldier in all.values():
		s.tick(delta)
	_wipes(delta)
	_types(delta)
	_holds(delta)
	_step_open(delta)
	_fly(delta)
	_door_on = move_toward(_door_on, _door_want, delta * 1.6)
	var fl := 0.86 + 0.09 * sin(t * 13.0) + 0.05 * sin(t * 31.0 + 1.0)
	_door_light.light_energy = 13.0 * _door_on * fl
	_door_light.visible = _door_on > 0.01
	_door_glow.light_energy = 3.4 * _door_on * fl
	_door_glow.visible = _door_on > 0.01
	# the lamp swings as a lamp does, and loses it slowly
	_lamp_v += -_lamp_a * 7.0 * delta - _lamp_v * 0.16 * delta
	_lamp_a += _lamp_v * delta
	_lamp.rotation = Vector3(_lamp_a.y, 0.0, _lamp_a.x)
	for c in _chains:
		var k: float = float(c[2]) + _lamp_a.length() * 0.12
		(c[0] as Node3D).rotation = Vector3(sin(t * 1.7 + float(c[1])) * k, 0, cos(t * 1.45 + float(c[1])) * k)
	var blink := pow(maxf(0.0, sin(t * 4.2)), 3.0) * _alarm_on
	_beacon_l.light_energy = 3.2 * blink
	_beacon_l.visible = blink > 0.01
	_beacon_m.set_shader_parameter("power", 0.1 + 2.4 * blink)
	muffle(dull, dull * 0.35)


func cue(what: String, args := []) -> bool:
	_find()
	if what in ["orders", "open", "fight", "gather"]:
		_settle()
	match what:
		"breach":
			_breach()
		"orders":
			_orders()
		"open":
			_opens()
		"fight":
			_fight()
		"gather":
			_gathers()
		_:
			return super(what, args)
	return true


func _look_at(word: String) -> void:
	if word == "":
		head_see = Vector3(0.2, 1.3, 2.0)
	else:
		super(word)
