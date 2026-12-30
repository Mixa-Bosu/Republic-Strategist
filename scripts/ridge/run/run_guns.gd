class_name RunGuns
extends RefCounted
## The guns behind command, as one has them in the command room. All night they
## fire over the plain, far off: a thump, now and then some dust, and nothing to
## be seen but fog. When the captain has said so they fire on the plain itself.
## Then the fog out there goes white, again and again, and the droids stand
## black in it: three columns and their tanks, that go by before the slit and
## don't end.
##
##   g.fires()       from now on, on the plain
##   g.tick(dt)

const LINES := [
	# from, to, files, what RunArmy.column() wants: as far to both sides as one can see
	[Vector3(30, 0, -22.4), Vector3(-30, 0, -19.6), 3, {}],
	[Vector3(38, 0, -32.2), Vector3(-38, 0, -29.8), 3, {"far": true}],
	[Vector3(-48, 0, -42.0), Vector3(48, 0, -44.7), 3, {"far": true}],
]
const TANKS := [[Vector3(38, 0, -27.6), Vector3(-38, 0, -24.8), 22.0], [Vector3(44, 0, -37.9), Vector3(-44, 0, -36.1), 46.0]]
const LAYER := 1 << 19           ## what the sun leaves alone: they are dark against that fog
const DARK := 0.16               ## of its own colour a droid has against that fog
const GAP := 1.35
const KILLS := 3.0               ## metres round a shell
const FLIES := 1.5               ## seconds from the thump behind you till it lands
const HARD := 34.0               ## seconds they fire as fast as they can
const CLEARS := 2.2              ## and until they have torn the fog up, so that one sees who is in it
## How a shell throws up the earth: [how high, puffs, metres across, how fast they rise, for how long].
const SMOKE := [[0.5, 7, 3.0, 2.6, 1.5], [2.0, 6, 2.5, 3.4, 1.7], [3.7, 5, 1.9, 4.0, 1.9]]

var part: RunPart
var room: RunCommand
var army: RunArmy
var on := false                  ## on the plain
var since := 0.0                 ## seconds they have fired on it
var landed := 0                  ## how many have come down there
var _next := 3.0
var _over := 0.0                 # seconds till somebody looks who has walked out of the picture
var _crowds: Array = []          # [MultiMesh, its row]
var _rng := RandomNumberGenerator.new()


func _init(p: RunPart) -> void:
	part = p
	room = p.place
	_rng.seed = 66
	army = RunArmy.new(room)
	room.sun.light_cull_mask &= ~LAYER
	for e: Array in LINES:
		var long := (e[0] as Vector3).distance_to(e[1])
		var opt: Dictionary = {"start": long - 2.0, "gap": GAP, "holes": 0.05}
		opt.merge(e[3])
		var row := army.column(e[0], e[1], e[2], ceili(long / GAP) + 2, opt)
		row.round = (ceili(long / GAP) + 2) * GAP
		var them := army.get_child(army.get_child_count() - 1) as MultiMeshInstance3D
		them.layers = LAYER
		var mm := them.multimesh
		for i in mm.instance_count:
			mm.set_instance_color(i, mm.get_instance_color(i) * DARK)
		for m: ShaderMaterial in row.mats:
			m.set_shader_parameter("lit", 0.0)
		_crowds.append([mm, row])
	for e: Array in TANKS:
		var n := army.tank(e[0], e[1], e[2], false)
		EnvProps.tint(n, Color("3b3a37"))
		for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			m.layers = LAYER


func fires() -> void:
	on = true
	since = 0.0
	_next = 1.0


func tick(dt: float) -> void:
	army.tick(dt, room.eye)
	_over -= dt
	if _over <= 0.0:
		_over = 1.0
		_come_round()
	_next -= dt
	if on:
		since += dt
	if landed > 0:
		room.veil = move_toward(room.veil, 0.0, dt / CLEARS)
	if _next > 0.0:
		return
	if on:
		_salvo()
	else:
		_far_off()


## Over the plain, onto somebody's lines a long way behind it.
func _far_off() -> void:
	_next = _rng.randf_range(3.6, 8.5)
	var near := _rng.randf() < 0.3
	Sfx.play_from(["boom_far_1", "boom_far_2"][_rng.randi() % 2], room, Vector3(_rng.randf_range(-20, 20), 2.0, -40.0), -4.0 if not near else 0.0, 0.1, 0.9)
	if near:
		room.jolt(0.35)
		part.bits.shake = maxf(part.bits.shake, 0.06)


func _salvo() -> void:
	var hard := since < HARD
	_next = _rng.randf_range(0.42, 1.05) if hard else _rng.randf_range(1.3, 3.4)
	if since > 7.0 and _rng.randf() < 0.16:
		_next += 1.6             # (they load)
	var at := _where()
	Sfx.play_from("tank_cannon", room, Vector3(_rng.randf_range(-14, 14), 6.0, 34.0), -9.0, 0.12, 0.62)
	part.after(FLIES, _lands.bind(at))


## Among them, most often behind the ones one sees best.
func _where() -> Vector3:
	var z := float([-25.5, -25.0, -35.5, -21.0, -39.0][_rng.randi() % 5]) + _rng.randf_range(-1.6, 1.6)
	var x := _rng.randf_range(-0.62, 0.62) * absf(z)
	return Vector3(x, room.top(x, z), z)


func _lands(at: Vector3) -> void:
	landed += 1
	var far := at.distance_to(Vector3(0, 0, RunCommand.NORTH))
	var power := clampf(1.30 - far / 52.0, 0.45, 1.0)
	room.shell(at, power)
	part.fx.dirt(at + Vector3.UP * 0.2, 26, 2.3, Color.TRANSPARENT, Vector2(0.10, 0.34))
	part.fx.spray(at + Vector3.UP * 0.2, 1.7)
	for e: Array in SMOKE:
		part.fx.puff(at + Vector3.UP * float(e[0]), e[1], Color(0.095, 0.09, 0.085, 0.9), float(e[2]) * power, e[3], e[4])
	_takes(at)
	# (one sees it before one hears it)
	part.after(far / 220.0, func() -> void:
		Sfx.play_from("boom_big" if far < 27.0 else "boom_far_%d" % _rng.randi_range(1, 2), room, at * Vector3(0.5, 1, 0.5), -5.0 if far < 27.0 else 0.0, 0.12, 0.8)
		room.jolt(0.75 * power)
		part.bits.shake = maxf(part.bits.shake, 0.34 * power))


## Whoever was standing there is gone (and comes in again at the far end, some
## time later: there are always more).
func _takes(at: Vector3) -> void:
	for e: Array in _crowds:
		var mm: MultiMesh = e[0]
		var row: Dictionary = e[1]
		var way: Vector3 = row.way
		var side := Vector3(way.z, 0, -way.x)
		var to := (at - (row.from as Vector3)) * Vector3(1, 0, 1)
		var along := to.dot(way) - army.gone
		var off := to.dot(side)
		if absf(off) > 6.0:
			continue
		for i in mm.instance_count:
			var c := mm.get_instance_custom_data(i)
			if Vector2(c.r - along, c.g - off).length() < KILLS:
				c.r -= float(row.round)
				mm.set_instance_custom_data(i, c)


## Whoever has walked out at one end comes in again at the other.
func _come_round() -> void:
	for e: Array in _crowds:
		var mm: MultiMesh = e[0]
		var row: Dictionary = e[1]
		var end := float(row.long) + 0.5 - army.gone
		for i in mm.instance_count:
			var c := mm.get_instance_custom_data(i)
			if c.r > end:
				c.r -= float(row.round)
				mm.set_instance_custom_data(i, c)
	for t: Dictionary in army.tanks:
		if float(t.at) > float(t.long) - 1.0:
			t.at = 1.0
