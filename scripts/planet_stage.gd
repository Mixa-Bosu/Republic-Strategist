class_name PlanetStage
extends SharpView
## The world behind the planet screen: the real sky and the real globe of the
## space battles, your ships on a slow lap round it and what you've built in
## orbit, all in 3D. The planet screen asks it where things are on the screen
## (spot) and draws its tags there.

const SC := preload("res://scripts/space_combat.gd")
const R := 10.0                         ## the planet
const FOV := 40.0
const AWAY := 45.0                      ## how far off we look at it: on a wide screen (2.1 to 1)
const AWAY_NARROW := 54.0               ## and at 16:9, where the panes leave less room beside it
const REACH_NARROW := 0.86              ## the ships' lap there, squeezed from the side
const SUN := Vector3(0.7, 0.42, -0.62)  ## (we look along +Z, so +X is on the left)
const LAP := 0.045                      ## radians a second
const RING := 1.5                       ## the ships' lap, in planet radii
const LENGTH := {"venator": 7.2, "command": 8.0, "mixoo": 3.7, "frigate": 3.7, "shuttle": 1.9, "dropship": 2.4}
const ORBIT_LENGTH := {"sat": 1.35, "mines": 0.95, "ionmines": 0.95, "platform": 3.4, "comsat": 1.7}
## Where the pads are on the globe and the orbit slots beside it, in planet
## radii across the screen (right, up).
const PADS := [Vector2(-0.12, 0.2), Vector2(0.46, 0.42), Vector2(0.5, -0.24), Vector2(-0.3, -0.5), Vector2(-0.6, 0.38)]
const ORBITS := [Vector2(-0.93, 0.8), Vector2(0.93, 0.8), Vector2(-0.93, -0.96), Vector2(0.93, -0.96)]
## A few pieces side by side: satellites and mines come in groups.
const GROUP := [Vector3(0, 0, 0), Vector3(1.5, 0.5, 0.6), Vector3(-1.4, 0.55, -0.5), Vector3(0.7, -1.1, -0.7), Vector3(-0.8, -1.05, 0.8), Vector3(0.1, 1.35, 0.9)]

var stage: SpaceStage
var cam: Camera3D
var globe: PlanetGlobe
var _rigs := {}                         ## army id -> ShipRig
var _arcs: Array[ShipRig] = []
var _orbs: Array = [{}, {}, {}, {}]     ## {kind, ready, node}
var _t := 0.0
var _in := 0.0                          ## the camera's glide in, 0 to 1
var _sway := Vector2.ZERO
var _room := 1.0                        ## 0 = 16:9 or narrower, 1 = 2.1 to 1 or wider


func _init() -> void:
	UITheme.fill(self)
	most = 1080.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	stage = SpaceStage.new()
	_vp.add_child(stage)
	var we := WorldEnvironment.new()
	we.environment = stage.env
	_vp.add_child(we)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.far = 3000.0
	_vp.add_child(cam)


## Shows this world.
func dress(pid: String) -> void:
	stage.dress(pid, "")
	var sky: ShaderMaterial = stage.env.sky.sky_material
	sky.set_shader_parameter("energy", float(sky.get_shader_parameter("energy")) * 0.62)   # (the panes have to stand out)
	stage.sun.basis = Basis.looking_at(-SUN.normalized())
	stage.fill.rotation_degrees = Vector3(-20, 150, 0)
	globe = PlanetGlobe.make(pid, R, Vector3(0, 0.05, -1), SUN, 2, 2048)
	_vp.add_child(globe)
	_look()


func frame(dt: float) -> void:
	_t += dt
	_in = minf(1.0, _in + dt / 1.1)
	var want := Vector2.ZERO
	var s := get_viewport_rect().size
	_room = clampf(remap(size.x / maxf(size.y, 1.0), 16.0 / 9.0, 2.1, 0.0, 1.0), 0.0, 1.0)
	if s.x > 0.0 and is_inside_tree():
		want = ((get_viewport().get_mouse_position() / s) - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_sway = _sway.lerp(want, 1.0 - exp(-dt * 3.0))
	_look()
	stage.frame(cam, dt)
	globe.drift(dt)
	var i := 0
	for id in _rigs:
		_fly(_rigs[id], _lap(i, _rigs.size()), RING, 0.0, dt)
		i += 1
	for k in _arcs.size():
		_fly(_arcs[k], _t * 0.21 - k * 0.09, 1.22, 0.7 - 0.45 * (k % 2), dt)
	for k in _orbs.size():
		var o: Dictionary = _orbs[k]
		if o.is_empty():
			continue
		(o.node as Node3D).position = orbit_at(k) + Vector3.UP * sin(_t * 0.5 + k * 1.7) * 0.12
		for n in o.node.get_children():
			(n as Node3D).rotate_y(dt * 0.12)
			(n as ShipRig).frame(_t, dt)


func _look() -> void:
	var ease := 1.0 - pow(1.0 - _in, 3.0)
	var d := lerpf(AWAY_NARROW, AWAY, _room) * lerpf(1.45, 1.0, ease)
	cam.position = Vector3(-_sway.x * 3.0, 1.6 - _sway.y * 2.0, -d)
	cam.look_at(Vector3(0, 0.35, 0))


## Where ship i of n is on her lap: they start spread out in front of us.
func _lap(i: int, n: int) -> float:
	var apart := minf(0.95, TAU / maxi(1, n))
	return -PI * 0.5 + (i - (n - 1) * 0.5) * apart + _t * LAP


func _fly(rig: ShipRig, a: float, ring: float, up: float, dt: float) -> void:
	# The lap leans towards us: under the middle in front, over it behind.
	var lean := Basis(Vector3.RIGHT, -0.2)
	var wide := lerpf(REACH_NARROW, 1.0, _room) if ring == RING else 1.0
	var at := lean * (Vector3(cos(a) * wide, 0, sin(a)) * R * ring) + Vector3.UP * up
	var to := lean * Vector3(-sin(a) * wide, 0, cos(a)).normalized()
	rig.position = at
	rig.basis = Basis.looking_at(-to, Vector3.UP)   # her bow is along +Z
	rig.frame(_t, dt)


func pad_at(i: int) -> Vector3:
	var p: Vector2 = PADS[i % PADS.size()]
	return Vector3(-p.x, p.y, -sqrt(maxf(0.0, 1.0 - p.length_squared()))) * R


func orbit_at(i: int) -> Vector3:
	return Vector3(-ORBITS[i].x, ORBITS[i].y, -0.32) * R


## Your ships in orbit ([{id, ship, paint}]) and how many ARC-170s fly here.
func set_ships(ships: Array, fighters: int) -> void:
	var now := {}
	for a in ships:
		now[a.id] = true
		if not _rigs.has(a.id):
			var kind := String(a.get("ship", ""))
			var rig := ShipRig.make(kind if kind != "frigate" and kind != "" else "mixoo", float(LENGTH.get(kind, 2.6)), "republic")
			rig.engines(true, 0.35)
			_vp.add_child(rig)
			_rigs[a.id] = rig
	for id in _rigs.keys():
		if not now.has(id):
			(_rigs[id] as Node).queue_free()
			_rigs.erase(id)
	while _arcs.size() > mini(fighters, 3):
		_arcs.pop_back().queue_free()
	while _arcs.size() < mini(fighters, 3):
		var f := ShipRig.make("arc170", 0.95, "republic")
		f.engines(true, 0.8)
		_vp.add_child(f)
		_arcs.append(f)


## What's in the orbit slots: [{kind, ready}], {} = empty.
func set_orbit(list: Array) -> void:
	for i in _orbs.size():
		var want: Dictionary = list[i] if i < list.size() else {}
		if str(want) == str(_orbs[i].get("is", {})):
			continue
		if not _orbs[i].is_empty():
			(_orbs[i].node as Node).queue_free()
			_orbs[i] = {}
		if want.is_empty():
			continue
		var unit: String = Orbitals.info(want.kind).get("unit", want.kind)
		var node := Node3D.new()
		for k in mini(int(SC.SHIPS[unit].get("pieces", 1)), GROUP.size()):
			var rig := ShipRig.make(unit, float(ORBIT_LENGTH.get(want.kind, 1.6)), "republic")
			rig.position = GROUP[k] * 1.15
			rig.rotation = Vector3(0.12, 0.7 + k * 0.9, 0.05 * k)
			if not want.ready:
				rig.visible = k * 2 < GROUP.size()   # still going up
			node.add_child(rig)
		_vp.add_child(node)
		_orbs[i] = {"is": want.duplicate(), "node": node}


func ship_at(id: int) -> Vector3:
	return (_rigs[id] as Node3D).position if _rigs.has(id) else Vector3.INF


## Where a point is on the screen, or Vector2.INF: behind the planet.
func spot(at: Vector3) -> Vector2:
	if at == Vector3.INF:
		return Vector2.INF
	var to := at - cam.position
	var along := to.normalized()
	var near := -cam.position.dot(along)
	if near > 0.0 and near < to.length() - 0.5 and (cam.position + along * near).length() < R:
		return Vector2.INF
	return on_picture(cam.unproject_position(at))
