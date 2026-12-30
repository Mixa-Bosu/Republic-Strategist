class_name RunPlace
extends RunLand
## What the places of the run to command that men have lived in have in common:
## lanterns on the walls of the trenches and in the dugouts, ladders, what lies
## about, the dead. RunLand is the ground they are dug into.

const LONG := 2.62               ## metres, a ladder for an attack
const LEANS := 0.115
const MOST_LIGHTS := 6
const BACK := 0.26               ## so much of a lantern's light comes back off the walls of a room

var ladder := {}                 ## number -> {node, foot, top, tile}
var lights: Array[Dictionary] = []       ## as RidgeKit.lantern() has them, and where, and whether it throws shadows
var spots := {}                  ## what is where, by name: Transform3D
var timber: RunTimber
var dead: Array[TrooperRig] = []
var still := {}                  ## nodes that go somewhere else later: they are not melted together
var _hat: Node3D
var _in := 0.0                   # under a roof: 1
var _fog := [0.0, 0.0]
var _look_t := 0.0
var _burns := {}                 # which of the lanterns, and how far up


# ================================================================ where things go

## A place on the wall of a tile: +z looks into the trench.
func on_wall(c: Vector2i, side: int, high: float, aside := 0.0, out := 0.0) -> Transform3D:
	var d := Vector2(Trenches.DIRS4[side])
	var m := dug.mid(c) + d * (Trenches.CELL * 0.5 - BOARDS - out) + Vector2(TrenchView.along(Trenches.DIRS4[side])) * aside
	return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(m.x, deck(m.x, m.y) + high, m.y))


## On the floor of a tile, so far off its middle.
func on_floor(c: Vector2i, off := Vector2.ZERO, deg := 0.0, up := 0.0) -> Transform3D:
	var m := dug.mid(c) + off
	return Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), Vector3(m.x, deck(m.x, m.y) + up, m.y))


# ================================================================ lanterns

## Lanterns on the walls, without shadows: [tile, side, how bright, how far].
func hang(list: Array) -> void:
	for e: Array in list:
		lamp(on_wall(e[0], e[1], 1.74, 0.0, 0.10).origin, e[2], e[3], false)


## One more lantern, hanging there. In a room (shadow) the walls throw some of its
## light back, and that is a second one without any shadows.
func lamp(at: Vector3, energy: float, reach: float, shadow: bool, up: Node3D = null) -> Dictionary:
	var l := RidgeKit.lantern(self, self if up == null else up, energy, reach, shadow)
	(l.node as Node3D).position = at
	still[(l.node as Node3D).get_child((l.node as Node3D).get_child_count() - 1)] = true
	var tin := LiveSet.worn(Color("4b4a45"), 0.45, 1.0, 0.5, 0.4, 0.0)
	for m: MeshInstance3D in (l.node as Node3D).find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.material_override == tin:
			# (bright metal is blue all over out here, from the sky)
			m.material_override = LiveSet.worn(Color("3f372b"), 0.45, 1.0, 0.75, 0.0, 0.0)
	if shadow:
		var back := OmniLight3D.new()
		(l.node as Node3D).add_child(back)
		back.position.y = -0.75
		back.light_color = Color("e59a56")
		back.omni_range = reach
		back.omni_attenuation = 0.55
		back.light_specular = 0.0
		back.shadow_enabled = false
		l["back"] = back
	l["at"] = at
	l["shadow"] = shadow
	l["reach"] = reach
	lights.append(l)
	return l


# ================================================================ things

## Something of the props, on the floor or on something, not brighter than it is in there.
func thing_at(file: String, called: String, at: Transform3D, k := 1.0, lit := RunDugout.LIT) -> Node3D:
	var n := EnvProps.piece(file, 0) if called == "" else EnvProps.scene_part(file, called)
	if n == null:
		push_warning("no %s in %s" % [called, file])
		return Node3D.new()
	add_child(n)
	n.transform = at * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
	if lit < 0.99:
		RunDress.dim(n, lit)
	return n


func mug_at(at: Transform3D) -> void:
	var m := MessHall.mug()
	add_child(m)
	m.transform = at
	RunDress.dim(m)


## A helmet that belongs to nobody now.
func helmet(at: Transform3D, lit := 1.0) -> Node3D:
	if _hat == null:
		var r := RidgeMen.make(self, "hand", {"mud": 0.0})
		_hat = r.take_off("helmet")
		r.visible = false
		r.queue_free()
		if _hat == null:
			return null
	var h := _hat.duplicate() as Node3D
	add_child(h)
	h.transform = at
	if lit < 0.99:
		RunDress.dim(h, lit)
	return h


## A bandage, rolled up.
func roll(at: Transform3D, inside := false) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.transform = at
	lathe([[0.0, 0.0], [0.010, 0.001], [0.010, 0.003], [0.024, 0.001], [0.029, 0.004], [0.029, 0.066], [0.024, 0.069], [0.010, 0.067], [0.010, 0.069], [0.0, 0.069]], RunDress.cloth(Vector3(0.62, 0.59, 0.52), 0.0, RunDugout.LIT if inside else 1.0, 3.0), Vector3.ZERO, 0.0, 360.0, 20, n)
	return n


func rifle_at(at: Transform3D, kind := "dc15a", lit := 1.0) -> Node3D:
	var g := Guns.model(kind) if Guns.LIST.has(kind) else RoomDressing.weapon(kind)
	if g == null:
		return null
	if not Guns.LIST.has(kind):
		g.get_child(0).rotation.y = PI
	add_child(g)
	g.transform = at
	if lit < 0.99:
		RunDress.dim(g, lit)
	return g


## A stack of crates one can get down behind.
func crates(c: Vector2i, off: Vector2, deg: float, high := 0.92) -> void:
	var at := on_floor(c, off, deg, -0.03)
	thing_at("field/half_wood_crates.glb", "", at, high / 0.95, 1.0)
	cover("crates", at.origin, Vector3(1.22, high, 0.52), deg)


## One of the dead trees.
func trunk(piece: String, p: Vector2, yaw: float, k: float) -> void:
	var n := TrenchView.one(piece)
	add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), Vector3(p.x, top(p.x, p.y) - 0.12, p.y))
	solids.add(n.position + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.6), rad_to_deg(yaw), "trunk")


## What RunWalk.climb() wants to know of a ladder that leans on a wall.
func climbable(c: Vector2i, side: int, aside := 0.0) -> Dictionary:
	var d := Vector2(Trenches.DIRS4[side] as Vector2i)
	var m := dug.mid(c) + d * (Trenches.CELL * 0.5 - 0.16) + Vector2(TrenchView.along(Trenches.DIRS4[side])) * aside
	var over := m + d * 0.95
	return {"foot": Vector3(m.x - d.x * 0.42, deck(m.x, m.y), m.y - d.y * 0.42), "out": d, "top": Vector3(over.x, top(over.x, over.y), over.y)}


## The short ladder out of a pit.
func way_up(c: Vector2i, side: int) -> void:
	var at := on_wall(c, side, -0.05, 0.0, 0.05 + sin(LEANS) * 2.3 * 0.86)
	var m := MeshInstance3D.new()
	m.mesh = RunDress.ladder(2.3, 5)
	add_child(m)
	m.transform = at * Transform3D(Basis(Vector3.RIGHT, -LEANS), Vector3.ZERO)
	ladder[0] = {"node": m, "foot": at.origin, "tile": c, "at": m.transform}


# ================================================================ every frame

func tick(dt: float) -> void:
	super(dt)
	_nearest(dt)


## Only the lanterns near you burn, those you could see before the others. One of
## them throws shadows: with two, the planks they both reach get no light at all.
func _nearest(dt: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	for i in lights.size():
		var l := lights[i]
		var light: OmniLight3D = l.light
		var k := move_toward(float(l.get("k", 0.0)), 1.0 if _burns.has(i) else 0.0, dt * 4.0)
		l["k"] = k
		light.visible = k > 0.01
		light.light_energy = float(l.energy) * k
		if l.has("back"):
			(l.back as OmniLight3D).visible = light.visible
			(l.back as OmniLight3D).light_energy = float(l.energy) * k * BACK
	_look_t -= dt
	if _look_t > 0.0:
		return
	_look_t = 0.2
	var e := cam.global_position
	var far := []
	for i in lights.size():
		var d := (lights[i].at as Vector3).distance_to(e)
		if d < 21.0:
			far.append([d if sees(e, (lights[i].at as Vector3) + Vector3.DOWN * 0.2, 0.0) else d * 1.6 + 1.0, i])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var first := _burns.is_empty()
	_burns.clear()
	var shades := 0
	for f: Array in far.slice(0, MOST_LIGHTS):
		_burns[f[1]] = true
		var l := lights[f[1]]
		if first:
			l["k"] = 1.0
		var on: bool = bool(l.shadow) and float(f[0]) < 12.0 and shades < 1
		(l.light as OmniLight3D).shadow_enabled = on
		shades += int(on)


## Little of the fog gets into a dugout.
func eyes(dt: float, _lamp: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _fog[0] == 0.0:
		_fog = [env.fog_depth_end, float(mist.mat.get_shader_parameter("thick"))]
	var c := dug.tile(cam.global_position.x, cam.global_position.z)
	_in = move_toward(_in, 1.0 if roofs.has(c) and in_trench(cam.global_position.x, cam.global_position.z) else 0.0, dt * 1.6)
	env.fog_depth_end = lerpf(_fog[0], _fog[0] * 2.6, _in)
	mist.mat.set_shader_parameter("thick", lerpf(_fog[1], _fog[1] * 0.15, _in))
