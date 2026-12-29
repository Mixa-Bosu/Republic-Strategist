class_name FlightWorld
extends Node3D
## Everything that flies while you do: the sky and the planet, your fighter
## and your wing pilot's, droids, big ships, rocks, bolts and torpedoes. 10 m
## to the unit. A sortie (FlightPart) fills it and asks it for a frame.

signal killed(who: FlightFlyer, by_you: bool)
signal you_hit(through: float)
signal you_down
signal scraped
signal dodged                        ## a shot that would have hit went by while you rolled
signal mark_hit(mark: Dictionary, by_torpedo: bool)
signal mark_down(mark: Dictionary)
signal mate_down
signal mate_freed                    ## the one behind him is shot down

const BLUE := Color(0.25, 0.55, 1.0)
const RED := Color(1.0, 0.2, 0.12)
const FAR := 0.035                   ## how much of your flight the planet notices
const BOLT := 190.0                  ## how fast your shots are
const DROID_BOLT := 125.0            ## ... and theirs: slow enough to roll out of
const REACH := 150.0
const LOCK := 140.0                  ## how far a torpedo can see
const LOCK_CONE := 0.24
const LOCK_TIME := 0.95
const TAIL_GAP := 15.0               ## how far behind your wing pilot a droid hangs on
const TAIL_AIM := 0.05               ## ... and how wide it shoots
const TAIL_HITS := 30.0              ## so many of its hits and he has to go home, however hurt he was before
const HELP_FAR := 130.0              ## further off than this he doesn't count on you
const FLEE_WIDE := 60.0              ## how wide the circles are that he flies till you come

var stage: SpaceStage
var fx: SpaceFx
var ship: FlightShip
var cam: FlightCam
var fill: OmniLight3D
var home: ShipRig                    ## the Mixoo-1
var bay := Vector3.ZERO              ## the mouth of her hangar
var solids: Array = []               ## what else you can't fly through: {ends: Callable -> [a, b], r, of}
var foes: Array[FlightFlyer] = []
var mate: FlightFlyer                ## your wing pilot, or null
var friends: Array = []              ## {node, hp, max, name, size, vel}
var rigs: Array[ShipRig] = []
var marks: Array = []                ## what isn't a fighter and can be shot: {name, spot: Callable, hp, max, r, lock, node, guns, alive}
var target: FlightFlyer = null
var locked: Variant = null           ## what a torpedo is looking at: a mark, or a FlightFlyer
var lock := 0.0
var torpedoes := 4
var kills := 0
var mate_kills := 0
var tail: FlightFlyer = null         ## the droid that is after your wing pilot (chase_mate), or null
var tail_on := false                 ## ... and it sits right behind him
var on_you := 2                      ## how many go for you at one time, at the most
var hit_mark := 0.0
var kill_mark := 0.0
var time := 0.0
var danger := Vector3.ZERO           ## where the last shots at you came from ...
var danger_t := 0.0                  ## ... and how fresh that is
var behind_you: FlightFlyer = null   ## the one on your tail
var still := false                   ## nobody shoots (the lesson)
var where := ""

var _shots: Array = []
var _torps: Array = []
var _kinds := {}                     # kind -> [MultiMesh, scale]
var _gun_t := 0.0
var _gun_i := 0
var _flee_at := Vector3.ZERO         # the middle of his circles
var _flee_way := 1.0
var _flee_roll := 0.0
var _mate_look := 0.0
var _planet_at := Vector3.ZERO
var _dust := MultiMesh.new()
var _dust_mat := ShaderMaterial.new()
var _rocks: Array = []
var _rock_mm: Array = []
var _rock_half: Array = []           ## half as wide, high and long as each kind is, at r = 1
var _tube := 1.0
var _bump := 0.0
var _smoke := 0.0


# ================================================================ the place

## where: the world whose sky it is. turn: where the sun and the planet are (as
## it is: the sun to your left, the planet low on your right). sky: which part of
## the sky lies ahead.
func build(world_id: String, turn := 2.0, sky := PI) -> void:
	where = world_id
	stage = SpaceStage.new()
	stage.one_sun = true
	add_child(stage)
	stage.dress(world_id, world_id)
	stage._dust.hide()               # (its own specks stand still: these ones streak)
	_planet_at = stage.planet_at
	stage.rotation.y = turn
	if stage._sights:
		WorldSights.light(stage._sights, stage.basis * stage.sun_dir())
	# (a sky with a glow of its own for the sun goes round with the sun)
	stage.env.sky_rotation.y += turn if SpaceSkies.SKIES[SpaceSkies.pick(world_id)].get("to", Vector2.ZERO) == SpaceSkies.SUN else sky
	fx = SpaceFx.new()
	add_child(fx)
	_dust_up()
	fill = OmniLight3D.new()         # (your own ship is never a black cut-out)
	fill.omni_range = 8.0
	fill.light_energy = 1.5
	fill.light_color = Color(0.86, 0.92, 1.0)
	fill.light_specular = 0.2
	fill.omni_attenuation = 0.6
	add_child(fill)


func you(look: String, with := {}) -> void:
	ship = FlightShip.new()
	add_child(ship)
	ship.setup(look, with)
	torpedoes = int(ship.stats.torpedoes)
	cam = FlightCam.new()
	cam.ship = ship
	cam.environment = stage.env
	add_child(cam)
	cam.make_current()


func wing(look: String, coat: Variant = null) -> FlightFlyer:
	mate = FlightFlyer.new()
	mate.ours = true
	mate.size = 2.0
	mate.hp = 60.0
	mate.full = 60.0
	mate.aim = 0.030                  # (he helps; the fight stays yours)
	mate.rate = 0.7
	mate.own = 0.37
	mate.node = StarFighter.new(false)
	mate.node.scale = Vector3.ONE * FlightShip.SCALE
	mate.node.stretch = 2.1
	mate.node.set_coat(coat)
	add_child(mate.node)
	mate.pilot = FlightSeat.put(mate.node, look)
	mate.state = FlightFlyer.FORM
	mate.slot = Vector3(4.6, 0.5, -1.4)
	return mate


func rig(kind: String, side: String, at: Vector3, yaw_deg: float) -> ShipRig:
	var r := ShipRig.make(kind, CineKit.length_of(kind), side)
	add_child(r)
	r.position = at
	r.rotation.y = deg_to_rad(yaw_deg)
	rigs.append(r)
	return r


func friend(r: ShipRig, called: String, vel := Vector3.ZERO, hp := 100.0) -> Dictionary:
	var f := {"node": r, "hp": hp, "max": hp, "name": called, "size": r.size, "vel": vel}
	friends.append(f)
	return f


## Something to shoot that isn't a fighter.
func mark(called: String, spot: Callable, hp: float, r: float, more := {}) -> Dictionary:
	var m := {"name": called, "spot": spot, "hp": hp, "max": hp, "r": r, "size": r * 2.0, "lock": true, "alive": true, "gun": randf() * 2.0}
	m.merge(more, true)
	marks.append(m)
	return m


## Specks that streak past: without them space has no speed.
func _dust_up() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_dust_mat = CineKit.shader_mat("
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 eye;
uniform vec3 vel;
uniform float box = 60.0;
varying float a;
void vertex() {
	vec3 home = INSTANCE_CUSTOM.xyz * box;
	vec3 p = mod(home - eye, box) - box * 0.5;
	vec3 at = eye + p;
	float d = length(p);
	vec3 way = vel * 0.022 + vec3(0.0001, 0.0, 0.0);
	float len = max(length(way), 0.02);
	vec3 along = way / max(length(way), 0.0001);
	vec3 side = normalize(cross(along, p + vec3(0.001, 0.002, 0.0)));
	float w = 0.009 + 0.0011 * d;
	VERTEX = at + along * VERTEX.y * (len + w) + side * VERTEX.x * w;
	a = smoothstep(box * 0.5, box * 0.28, d) * smoothstep(1.0, 4.0, d) * (0.35 + 0.65 * INSTANCE_CUSTOM.w);
}
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.72, 0.84, 1.0);
	ALPHA = a * 0.8 * (1.0 - q.x) * (1.0 - q.y * q.y);
}
")
	q.material = _dust_mat
	_dust.transform_format = MultiMesh.TRANSFORM_3D
	_dust.use_custom_data = true
	_dust.mesh = q
	_dust.instance_count = 420
	for i in _dust.instance_count:
		_dust.set_instance_transform(i, Transform3D.IDENTITY)
		_dust.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	_many(_dust)


func _many(m: MultiMesh) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	add_child(n)
	return n


## A belt of broken rock from one place to another. clear(at, r): may one lie here?
func belt(from: Vector3, to_: Vector3, many: int, wide: float, high: float, clear := Callable(), seeds := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	mat.albedo_texture = load("res://assets/ground/dark_rock_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/ground/dark_rock_normal.jpg")
	mat.normal_scale = 1.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.9
	var maker = load("res://scripts/space/space_view.gd").new()
	for kind in 3:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = maker._rock_mesh(rng, 34)
		m.mesh.surface_set_material(0, mat)
		m.instance_count = many
		m.visible_instance_count = 0
		_many(m)
		_rock_mm.append(m)
		_rock_half.append(m.mesh.get_aabb().size * 0.5)
	maker.free()
	var got := 0
	var tries := 0
	while got < many and tries < many * 30:
		tries += 1
		var r := 0.5 + 9.0 * pow(rng.randf(), 5.0)
		var at := from.lerp(to_, rng.randf()) + Vector3(rng.randfn() * wide, rng.randfn() * high, rng.randfn() * wide)
		if clear.is_valid() and not clear.call(at, r):
			continue
		_rocks.append({"pos": at, "r": r, "n": got % 3, "axis": Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), "spin": rng.randf_range(0.02, 0.3) / r, "a": rng.randf() * TAU})
		got += 1


## One rock where it is wanted (after belt()).
func rock(at: Vector3, r: float) -> Dictionary:
	_rocks.append({"pos": at, "r": r, "n": _rocks.size() % 3, "axis": Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(), "spin": 0.0, "a": randf() * TAU})
	return _rocks[-1]


## How far a rock reaches in this direction: they are flat, not balls.
func rock_out(r: Dictionary, dir: Vector3) -> float:
	return float(r.r) / ((Basis(r.axis, r.a).inverse() * dir) / (_rock_half[r.n] as Vector3)).length()


func _belt_frame(dt: float) -> void:
	if _rocks.is_empty():
		return
	var n := [0, 0, 0]
	for r in _rocks:
		r.a += r.spin * dt
		_rock_mm[r.n].set_instance_transform(n[r.n], Transform3D(Basis(r.axis, r.a).scaled(Vector3.ONE * r.r), r.pos))
		n[r.n] += 1
	for i in 3:
		_rock_mm[i].visible_instance_count = n[i]


# ================================================================ who is up there

func _kind(kind: String) -> Array:
	if not _kinds.has(kind):
		var v := DogFight.mesh_of(kind)
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = v[0]
		m.instance_count = 48
		m.visible_instance_count = 0
		_many(m)
		_kinds[kind] = [m, v[1]]
	return _kinds[kind]


## have these ready before they're wanted
func expect(kinds: Array) -> void:
	for k in kinds:
		_kind(k)


const LIKE := {
	"vulture": {"size": 1.25, "hp": 4.0, "pace": 1.0, "aim": 0.024, "rate": 1.0},
	"trifighter": {"size": 1.15, "hp": 6.0, "pace": 1.12, "aim": 0.017, "rate": 1.3},
	"hyena": {"size": 1.9, "hp": 10.0, "pace": 0.82, "aim": 0.02, "rate": 0.8},
}


func droid(kind: String, at: Vector3, way: Vector3) -> FlightFlyer:
	_kind(kind)
	var f := FlightFlyer.new()
	var l: Dictionary = LIKE[kind]
	f.kind = kind
	f.size = l.size
	f.hp = l.hp
	f.full = l.hp
	f.pace = l.pace
	f.aim = l.aim
	f.rate = l.rate
	f.pos = at
	f.fwd = way.normalized()
	f.own = randf()
	f.t = 9.0
	f.wp = at + way * 40.0
	foes.append(f)
	return f


## A flight of them, coming on in ranks of four.
func swarm(many: int, at: Vector3, way: Vector3, kind := "vulture") -> Array[FlightFlyer]:
	var out: Array[FlightFlyer] = []
	var x := way.cross(Vector3.UP).normalized()
	for i in many:
		var f := droid(kind, at + x * ((i % 4) - 1.5) * 5.0 + Vector3.UP * (randf_range(-1.5, 1.5) + floorf(i / 4.0) * 2.5) - way * floorf(i / 4.0) * 6.0, way)
		_new_prey(f)
		out.append(f)
	return out


## Asleep on something: folded up at `at`, looking along `way`, its back to `up_`.
func asleep(kind: String, at: Vector3, way: Vector3, up_: Vector3) -> FlightFlyer:
	var f := droid(kind, at, way)
	f.up = up_
	f.state = FlightFlyer.SLEEP
	return f


func wake(f: FlightFlyer) -> void:
	if f.state != FlightFlyer.SLEEP:
		return
	f.state = FlightFlyer.BREAK
	f.t = 2.2
	f.speed = 14.0
	f.wp = f.pos + f.up * 40.0 + f.fwd * 25.0
	f.fwd = (f.up + f.fwd * 0.4).normalized()
	f.up = f.fwd.cross(f.fwd.cross(Vector3.UP)).normalized() * -1.0
	fx.flash(f.pos, 1.6, Color(1.0, 0.45, 0.3), 0.2, 0.7)
	Sfx.play_from("droideka_open", self, f.pos, -2.0, 0.1)


func awake() -> int:
	return foes.reduce(func(n, f): return n + int(f.awake()), 0)


func left() -> int:
	return foes.reduce(func(n, f): return n + int(f.alive()), 0)


func mate_up() -> bool:
	return mate != null and mate.alive() and mate.state != FlightFlyer.AWAY


func _hunting_you() -> int:
	return foes.reduce(func(n, f): return n + int(f.awake() and f.prey is FlightShip and f.state in [FlightFlyer.RUN, FlightFlyer.JINK]), 0)


## Whom a droid goes for next: you if there's room, else a friend, your wing
## pilot, or it circles till it's its turn.
func _new_prey(f: FlightFlyer) -> void:
	var can := []
	if _hunting_you() < (on_you if not tail_on else maxi(1, on_you - 1)) and not ship.dead:
		can.append(ship)
		can.append(ship)
	for x in friends:
		if x.hp > 0.0:
			can.append(x)
	if mate_up() and tail == null:
		can.append(mate)
	f.prey = can.pick_random() if not can.is_empty() else null
	f.state = FlightFlyer.RUN if f.prey != null else FlightFlyer.LOOSE
	f.t = 9.0 if f.prey != null else randf_range(1.5, 3.0)


func _prey_at(f: FlightFlyer) -> Vector3:
	if f.prey is Dictionary:
		if f.prey.has("spot"):
			return f.prey.spot.call()
		return f.prey.node.global_position + Vector3(sin(f.own * 50.0), 0.15 + 0.3 * f.own, cos(f.own * 31.0)) * float(f.prey.size) * 0.22
	if f.prey is FlightFlyer:
		return f.prey.pos + f.prey.vel * (f.pos.distance_to(f.prey.pos) / (BOLT if f.ours else DROID_BOLT))
	if f.prey is FlightShip:
		return ship.position + ship.vel * (f.pos.distance_to(ship.position) / DROID_BOLT)
	return f.wp


func frame(dt: float) -> void:
	time += dt
	fx.frame(dt)
	if not ship.dead:
		ship.fly(dt)
		_bumps(dt)
	cam.frame(dt)
	fill.position = cam.position + cam.basis * Vector3(-1.2, 1.4, 0.2)
	_dust_mat.set_shader_parameter("eye", cam.position)
	_dust_mat.set_shader_parameter("vel", ship.vel)
	_belt_frame(dt)
	stage.frame(cam, dt)
	var drift: Vector3 = stage.basis.inverse() * cam.position * (1.0 - FAR)
	if stage.planet:
		stage.planet.position = _planet_at + drift
	if stage._sights:
		stage._sights.position = drift
	for f in friends:
		f.node.position += f.vel * dt
	for r in rigs:
		r.frame(fx.now, dt)
	_tails(dt)
	for f in foes.duplicate():
		_think(f, dt)
	if mate != null:
		_think(mate, dt)
		_show_mate(dt)
	_mark_guns(dt)
	_shot_frame(dt)
	_torp_frame(dt)
	if not ship.dead:
		_your_smoke(dt)
	hit_mark = maxf(0.0, hit_mark - dt * 4.0)
	kill_mark = maxf(0.0, kill_mark - dt * 1.6)
	danger_t = maxf(0.0, danger_t - dt)
	if target != null and not target.awake():
		target = null
	_draw()
	if cam.inside:
		_dash()


## What is on her own two screens.
func _dash() -> void:
	var inv := Basis.from_euler(Vector3(0, ship.yaw, 0)).inverse()
	var seen := PackedVector4Array()
	var all := []
	for f in foes:
		if f.awake():
			all.append([f.pos, 1.0])
	for m in marks:
		if m.alive and m.get("shown", true):
			all.append([m.spot.call(), 1.0])
	if mate_up():
		all.push_front([mate.pos, 2.0])
	if home != null:
		all.push_front([home.position, 3.0])
	for e in all.slice(0, 12):
		var l := inv * ((e[0] as Vector3) - ship.position)
		var p := Vector2(l.x, -l.z)
		# (near things spread out, far ones close to the rim)
		var r := 1.0 - exp(-p.length() / 90.0)
		p = p.normalized() * r
		seen.append(Vector4(p.x, p.y, e[1], clampf(l.y / 50.0, -1.5, 1.5)))
	while seen.size() < 12:
		seen.append(Vector4.ZERO)
	ship.craft.dash[0].set_shader_parameter("seen", seen)
	var m: ShaderMaterial = ship.craft.dash[1]
	m.set_shader_parameter("shield", ship.shield / float(ship.stats.shield))
	m.set_shader_parameter("hull", ship.hull / float(ship.stats.hull))
	m.set_shader_parameter("heat", ship.heat)
	m.set_shader_parameter("boost", ship.energy)


func _draw() -> void:
	var n := {}
	for f in foes:
		var k: Array = _kinds[f.kind]
		var i: int = n.get(f.kind, 0)
		var b := f.basis()
		if f.roll_t >= 0.0:
			b = b.rotated(f.fwd, f.roll_dir * TAU * smoothstep(0.0, 1.0, f.roll_t))
		if i < (k[0] as MultiMesh).instance_count:
			(k[0] as MultiMesh).set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * f.size * float(k[1])), f.pos))
			n[f.kind] = i + 1
	for kind in _kinds:
		(_kinds[kind][0] as MultiMesh).visible_instance_count = n.get(kind, 0)


func _show_mate(dt: float) -> void:
	if mate.gone:
		return
	var b := mate.basis()
	if mate.roll_t >= 0.0:
		b = b.rotated(mate.fwd, mate.roll_dir * TAU * smoothstep(0.0, 1.0, mate.roll_t))
	b = Basis(-b.x, b.y, -b.z)
	mate.node.global_transform = Transform3D(b.scaled(Vector3.ONE * FlightShip.SCALE), mate.pos + b * FlightShip.MIDDLE)
	mate.node.burn(clampf(0.35 + mate.speed / 42.0, 0.45, 2.0))
	mate.node.set_flash(mate.hot * 0.8)
	if mate.pilot:
		var to := mate.basis().inverse() * (mate.wp - mate.pos)
		var look := clampf(rad_to_deg(atan2(to.x, maxf(to.z, 1.0))) * 0.6, -45.0, 45.0)
		if mate.state == FlightFlyer.FLEE and tail != null and fmod(time, 3.4) < 1.5:
			look = 78.0 * signf((mate.basis().inverse() * (tail.pos - mate.pos)).x)      # (over his shoulder at it)
		_mate_look = lerpf(_mate_look, look, 1.0 - exp(-dt * 7.0))
		mate.pilot.looks(_mate_look, 0.0, 0.0)


# ================================================================ how they fly

func _think(f: FlightFlyer, dt: float) -> void:
	f.t -= dt
	f.hot = maxf(0.0, f.hot - dt * 5.0)
	if f.roll_t >= 0.0:
		f.roll_t += dt / 0.8
		if f.roll_t >= 1.0:
			f.roll_t = -1.0
	match f.state:
		FlightFlyer.SLEEP:
			return
		FlightFlyer.TOWED:
			var was := f.pos
			var a := f.own * TAU + time * f.tow_v / maxf(f.tow_r, 1.0)
			f.pos = f.tow + Vector3(cos(a), sin(a * 2.0) * 0.12, sin(a)) * f.tow_r
			f.vel = (f.pos - was) / maxf(dt, 0.0001) if was.distance_to(f.pos) < 3.0 else Vector3.ZERO
			f.fwd = f.fwd.rotated(f.up, dt * 0.35).rotated(Vector3(0.6, 0.2, 0.77).normalized(), dt * 0.22).normalized()
			f.up = (f.up - f.fwd * f.up.dot(f.fwd)).normalized()
			return
		FlightFlyer.DYING:
			_fall(f, dt)
			return
		FlightFlyer.FORM:
			_form(f, dt)
			return
		FlightFlyer.AWAY:
			if f == mate and f.hp <= 1.0 and home != null:
				_goes_in(f, dt)
				return
			_steer(f, f.wp - f.pos, 40.0, 1.2, dt)
			_trail(f, false)
			return
		FlightFlyer.TAIL:
			_hang_on(f, dt)
			return
		FlightFlyer.FLEE:
			_flee(f, dt)
			return
		FlightFlyer.LOOSE:
			f.wp = ship.position + Vector3(sin(time * 0.35 + f.own * TAU), sin(time * 0.2 + f.own * 9.0) * 0.35, cos(time * 0.35 + f.own * TAU)) * 62.0
			if f.t < 0.0:
				if f.ours:
					_mate_prey(f)
				else:
					_new_prey(f)
			_steer(f, f.wp - f.pos, 23.0 * f.pace, 1.3, dt)
			_trail(f, false)
			return
	if f.prey is FlightFlyer and not f.prey.alive() or f.prey is Dictionary and f.prey.hp <= 0.0 or f.prey is FlightShip and ship.dead:
		if f.ours: _mate_prey(f)
		else: _new_prey(f)
		if f.state in [FlightFlyer.FORM, FlightFlyer.LOOSE]:
			return
	var at := _prey_at(f)
	var pace := 24.0
	var nimble := 1.5
	match f.state:
		FlightFlyer.RUN:
			f.wp = at
			var gap := (float(f.prey.size) * 0.3 + 4.0) if f.prey is Dictionary and f.prey.has("node") else 7.0
			var from := _prey_middle(f)
			# On somebody's tail it sits there a while, matching him.
			if f.prey is FlightShip and _astern(f) and f.pos.distance_to(from) < 34.0:
				pace = clampf(ship.speed * 0.98, 16.0, 31.0)
			if f.pos.distance_to(from) < gap or f.t < 0.0:
				f.state = FlightFlyer.BREAK
				f.t = randf_range(1.6, 2.8)
				var out := (f.pos - from).normalized()
				f.wp = f.pos + (f.fwd * 1.4 + out * 0.8 + Vector3(randfn(0, 0.7), randfn(0.1, 0.5), randfn(0, 0.7))).normalized() * 70.0
		FlightFlyer.BREAK:
			pace = 27.0
			if f.t < 0.0 or f.pos.distance_to(f.wp) < 6.0:
				if f.ours: _mate_prey(f)
				else: _new_prey(f)
		FlightFlyer.JINK:
			pace = 28.0
			nimble = 1.7
			f.wp = f.pos + f.fwd * 20.0 + f.basis() * Vector3(sin(time * 2.3 + f.own * 20.0), cos(time * 1.9 + f.own * 9.0) * 0.7, 0) * 24.0
			if f.t < 0.0:
				if f.ours: _mate_prey(f)
				else: _new_prey(f)
	if f.ours:
		nimble = 2.1
		pace *= 1.12
	_steer(f, f.wp - f.pos, pace * f.pace, nimble, dt)
	_shoot_at(f, dt)
	_trail(f, false)


# ---------------------------------------------------------------- one behind him

## A droid goes for your wing pilot and doesn't let go: the one with the
## shortest way to his tail. False: there is none that could.
func chase_mate() -> bool:
	if tail != null or not mate_up() or mate.hp < mate.full * 0.2 or ship.dead or mate.pos.distance_to(ship.position) > HELP_FAR:
		return false
	var best: FlightFlyer = null
	var bd := 130.0
	for f in foes:
		if f.awake() and f != target and f != behind_you and f.state in [FlightFlyer.RUN, FlightFlyer.BREAK, FlightFlyer.LOOSE]:
			var d := f.pos.distance_to(mate.pos - mate.fwd * TAIL_GAP)
			if d < bd and (f.pos.distance_to(mate.pos) > TAIL_GAP or _is_behind(f) and f.fwd.dot(mate.fwd) > 0.2):      # (not through him)
				bd = d
				best = f
	if best == null:
		return false
	tail = best
	tail_on = false
	tail.state = FlightFlyer.TAIL
	tail.prey = mate
	tail.bite = mate.hp / TAIL_HITS
	for f in foes:
		if f != tail and f.awake() and f.prey is FlightFlyer and f.prey == mate:
			_new_prey(f)
	return true


## It sits behind him: from now on he does nothing but fly for his life.
func mate_flees() -> void:
	tail_on = true
	tail.bite = mate.hp / TAIL_HITS
	mate.state = FlightFlyer.FLEE
	mate.prey = null
	_flee_at = mate.pos.lerp(ship.position + ship.fwd() * 40.0, 0.5)
	_flee_way = 1.0 if (mate.pos - _flee_at).cross(mate.fwd).y > 0.0 else -1.0
	_flee_roll = 2.2


## It didn't get there: it looks for somebody else.
func call_off() -> void:
	var f := tail
	_let_go()
	if f != null and f.awake():
		_new_prey(f)


## Has it got there?
func behind_mate() -> bool:
	var gap := tail.pos.distance_to(mate.pos) if tail != null else INF
	return gap > 6.0 and gap < TAIL_GAP * 1.7 and _is_behind(tail) and tail.fwd.dot(mate.fwd) > 0.3


func _is_behind(f: FlightFlyer) -> bool:
	return mate.fwd.dot((f.pos - mate.pos).normalized()) < -0.5


## Round to the place behind him, and there as close as it can, guns first,
## whatever hits it.
func _hang_on(f: FlightFlyer, dt: float) -> void:
	var off := f.pos - mate.pos
	var there := _is_behind(f)
	f.wp = _prey_at(f) if there else mate.pos - mate.fwd * TAIL_GAP
	if not there:
		var by := Geometry3D.get_closest_point_to_segment(mate.pos, f.pos, f.wp) - mate.pos
		if by.length() < 11.0:                                  # (he is in the way: round him)
			f.wp = mate.pos + (by.normalized() if by.length() > 0.5 else mate.up) * 18.0
	var want := f.wp - f.pos
	if off.length() < 10.0:
		want = want.normalized() + off.normalized() * (10.0 - off.length()) * 0.5      # (never into him)
	_steer(f, want, clampf(mate.speed + ((off.length() if there else want.length()) - (TAIL_GAP if there else 0.0)) * 0.7, 15.0, 48.0), 2.2, dt)
	if there:
		_shoot_at(f, dt)
	_trail(f, false)


## Round and round in the open where you can get at them, never quite straight,
## and after you when you fly on.
func _flee(f: FlightFlyer, dt: float) -> void:
	var far := _flee_at.distance_to(ship.position)
	if far > 45.0:
		_flee_at = _flee_at.move_toward(ship.position, dt * minf(26.0, (far - 45.0) * 0.5))
	var l := f.pos - _flee_at
	var a := atan2(l.x, l.z) + 0.6 * _flee_way
	f.wp = _flee_at + Vector3(sin(a) * FLEE_WIDE, sin(time * 0.6 + f.own * 9.0) * 13.0, cos(a) * FLEE_WIDE)
	f.wp += f.basis() * Vector3(sin(time * 1.3) * 9.0, cos(time * 0.9) * 7.0, 0.0)
	_flee_roll -= dt
	if _flee_roll < 0.0 and f.roll_t < 0.0:
		_flee_roll = randf_range(3.0, 5.0)
		f.roll_t = 0.0
		f.roll_dir = 1.0 if randf() < 0.5 else -1.0
	_steer(f, f.wp - f.pos, 23.0 + clampf((far - 60.0) * 0.35, 0.0, 13.0), 1.9, dt)
	_trail(f, false)


func _prey_middle(f: FlightFlyer) -> Vector3:
	if f.prey is FlightShip:
		return ship.position
	if f.prey is FlightFlyer:
		return f.prey.pos
	return _prey_at(f)


## Is it behind you?
func _astern(f: FlightFlyer) -> bool:
	return ship.fwd().dot((f.pos - ship.position).normalized()) < -0.35


func _tails(_dt: float) -> void:
	behind_you = null
	var best := 48.0
	for f in foes:
		if f.awake() and f.prey is FlightShip and f.state == FlightFlyer.RUN and _astern(f):
			var d := f.pos.distance_to(ship.position)
			if d < best and f.fwd.dot((ship.position - f.pos).normalized()) > 0.8:
				best = d
				behind_you = f


## Badly hit: under the Mixoo-1, up into her hangar, and that's the last you
## see of him.
func _goes_in(f: FlightFlyer, dt: float) -> void:
	if f.gone:
		return
	if f.wp.y < bay.y - 1.0:
		_steer(f, f.wp - f.pos, 34.0, 1.6, dt)
		if f.pos.distance_to(f.wp) < 7.0:
			f.wp = bay + Vector3.UP * 2.0
	else:
		_turn(f, (f.wp - f.pos).normalized(), 2.6, dt, 0.4)
		f.speed = lerpf(f.speed, 11.0, 1.0 - exp(-dt * 2.4))
		f.vel = (f.wp - f.pos).normalized() * f.speed
		f.pos = f.pos.move_toward(f.wp, f.speed * dt)
		if f.pos.distance_to(f.wp) < 0.3:
			f.gone = true
			f.node.hide()
			return
	_trail(f, false)


## Your wing pilot: whoever is on your tail first, then what is nearest you.
func _mate_prey(f: FlightFlyer) -> void:
	var best: FlightFlyer = behind_you
	if best == null:
		var bd := 170.0
		for e in foes:
			if e.awake() and e != target:
				var d := e.pos.distance_to(ship.position) * 0.6 + e.pos.distance_to(f.pos) * 0.4
				if d < bd:
					bd = d
					best = e
	if best == null and target != null and target.awake():
		best = target
	f.prey = best if best != null else _mate_mark(f)
	f.state = FlightFlyer.RUN if f.prey != null else FlightFlyer.FORM
	f.t = 7.0


## With no fighters about he helps with what else there is to shoot.
func _mate_mark(f: FlightFlyer) -> Variant:
	var best: Variant = null
	var bd := 150.0
	for m in marks:
		if m.alive and m.lock:
			var d: float = (m.spot.call() as Vector3).distance_to(ship.position) * 0.7 + (m.spot.call() as Vector3).distance_to(f.pos) * 0.3
			if d < bd:
				bd = d
				best = m
	return best


func _form(f: FlightFlyer, dt: float) -> void:
	var b := Basis.from_euler(Vector3(ship.pitch * 0.8, ship.yaw, 0))
	var goal := ship.position + b * f.slot + ship.vel * 0.0
	var to := goal - f.pos
	var d := to.length()
	# Far off he flies to you; close in he settles beside you and sits there.
	var near := smoothstep(26.0, 7.0, d)
	var way := (to.normalized() * (1.0 - near) + (ship.fwd() * 16.0 + to).normalized() * near).normalized()
	_turn(f, way, 2.4, dt, lerpf(1.0, 0.35, near))
	var pace := lerpf(clampf(ship.speed + d * 0.7, 22.0, 66.0), ship.speed + to.dot(ship.fwd()) * 1.5, near)
	f.speed = lerpf(f.speed, pace, 1.0 - exp(-dt * 3.0))
	var want := f.fwd * f.speed + to * near * 1.1
	f.vel = f.vel.lerp(want, 1.0 - exp(-dt * 4.0))
	f.pos += f.vel * dt
	f.wp = goal + ship.fwd() * 30.0
	_trail(f, false)
	if f == mate and not still and f.t < 0.0 and (awake() > 0 or not marks.is_empty()):
		_mate_prey(f)
		f.t = 7.0 if f.prey != null else 1.0


func _steer(f: FlightFlyer, want: Vector3, pace: float, nimble: float, dt: float) -> void:
	var dir := want.normalized() if want.length() > 0.01 else f.fwd
	for r in rigs:
		if r.has_meta("nest") and f.t > 0.0 and f.state == FlightFlyer.AWAY:
			continue
		# (a long ship is a long thing to go round, not a ball)
		var l := r.global_transform.affine_inverse() * (f.pos + f.fwd * 6.0)
		var half := r.box.size * 0.5
		var c := r.box.get_center()
		var q := (l - c) / (half + Vector3.ONE * 5.0)
		var k := q.length()
		if k < 1.35:
			var out := (r.global_basis * (q / (half + Vector3.ONE * 5.0))).normalized()
			dir = (dir + out * (1.35 - k) * 3.2).normalized()
	for r in _rocks:
		var l: Vector3 = f.pos + f.fwd * 8.0 - r.pos
		var rad: float = r.r * 1.3 + 3.0
		if l.length_squared() < rad * rad:
			dir = (dir + l.normalized() * 2.0).normalized()
	for s in solids:
		var e: Array = s.ends.call()
		var ahead := f.pos + f.fwd * 6.0
		var l := ahead - Geometry3D.get_closest_point_to_segment(ahead, e[0], e[1])
		if l.length_squared() < pow(float(s.r) + 3.0, 2.0):
			dir = (dir + l.normalized() * 2.0).normalized()
	# Not into each other either.
	for o in foes:
		if o != f and o.awake():
			var l := f.pos - o.pos
			if l.length_squared() < 9.0:
				dir = (dir + l.normalized() * 0.7).normalized()
	if f.ours or f.prey == null or not (f.prey is FlightShip):
		var l := f.pos + f.fwd * 5.0 - ship.position
		if l.length_squared() < 36.0:
			dir = (dir + l.normalized() * 1.2).normalized()
	_turn(f, dir, nimble, dt, 1.0)
	f.speed = lerpf(f.speed, pace, 1.0 - exp(-dt * 1.6))
	f.vel = f.fwd * f.speed
	f.pos += f.vel * dt


func _turn(f: FlightFlyer, dir: Vector3, nimble: float, dt: float, lean: float) -> void:
	var turn := f.fwd.angle_to(dir)
	if turn > 0.0005:
		var axis := f.fwd.cross(dir)
		axis = axis.normalized() if axis.length() > 0.0001 else f.up
		f.fwd = f.fwd.rotated(axis, minf(turn, nimble * dt)).normalized()
		var pull := axis.cross(f.fwd) * minf(1.0, turn * 1.8) * lean
		f.up = f.up.lerp((Vector3.UP * 0.5 + pull * 1.6).normalized(), 1.0 - exp(-dt * 4.0))
	else:
		f.up = f.up.lerp(Vector3.UP, 1.0 - exp(-dt * 2.0))
	f.up = (f.up - f.fwd * f.up.dot(f.fwd)).normalized()
	if f.up == Vector3.ZERO:
		f.up = Vector3.UP


func _fall(f: FlightFlyer, dt: float) -> void:
	f.fwd = (f.fwd + Vector3(sin(f.own * 40.0 + f.t * 3.0), -0.5, cos(f.own * 30.0)) * dt * 0.9).normalized()
	f.up = f.up.rotated(f.fwd, f.spin * dt)
	f.up = (f.up - f.fwd * f.up.dot(f.fwd)).normalized()
	f.vel = f.fwd * f.speed
	f.pos += f.vel * dt
	if randf() < dt * 26.0:
		fx.fire(f.pos, f.size * randf_range(0.6, 1.2), 0.7)
	_trail(f, true)
	if f.t <= 0.0:
		foes.erase(f)
		boom(f.pos, f.size * 2.0, f.vel * 0.4)


func _trail(f: FlightFlyer, burning: bool) -> void:
	var since := fx.now - f.last_t
	var at := f.pos - f.fwd * f.size * 0.22
	if since > 0.5:
		f.from = at
		f.piece = -1
		f.last_way = f.fwd
		f.last_t = fx.now
		return
	if since <= 0.0:
		return
	var ink := Color(1.0, 0.42, 0.12, 0.95) if burning else (Color(BLUE, 0.6) if f.ours else Color(1.0, 0.36, 0.25, 0.6))
	if f == mate:
		# (beside you he has his flames; the line is there to find him by from afar)
		ink.a *= smoothstep(18.0, 45.0, f.pos.distance_to(ship.position))
	f.piece = fx.trail(f.from, f.last_way, f.last_t, at, f.fwd, fx.now, minf(f.size, 1.6) * 0.24, ink, f.own, burning, f.piece)
	if since >= 0.09:
		f.from = at
		f.piece = -1
		f.last_way = f.fwd
		f.last_t = fx.now


## A hurt ship smokes, and worse than that she burns.
func _your_smoke(dt: float) -> void:
	var bad := 1.0 - ship.hull / float(ship.stats.hull)
	if bad < 0.45 or cam.inside:
		return
	_smoke -= dt
	if _smoke < 0.0:
		_smoke = randf_range(0.05, 0.16) / bad
		fx.fire(ship.spot(Vector3(randfn(0, 1.2), 0.3, randf_range(0.5, 2.8))), randf_range(0.25, 0.55) * bad, 0.6, ship.vel * 0.72, 0.0, 0.0, 0.7)


# ================================================================ guns

func shoot(from: Vector3, dir: Vector3, mine: bool, dmg: float, col: Color, pace: float, reach := REACH, wide := 0.11, own: Variant = null) -> void:
	fx.bolt(from, from + dir * reach, col, wide, 3.4, pace)
	_shots.append({"pos": from, "vel": dir * pace, "t": reach / pace, "mine": mine, "dmg": dmg, "own": own, "near": false})


func _shoot_at(f: FlightFlyer, dt: float) -> void:
	f.gun -= dt * (f.rate if f.state != FlightFlyer.TAIL else 1.0)
	if still or not f.state in [FlightFlyer.RUN, FlightFlyer.TAIL] or f.gun > 0.0 or f.prey == null:
		return
	var to := f.wp - f.pos
	if to.length() > 65.0 or f.fwd.angle_to(to) > 0.16:
		f.gun = 0.1
		return
	var b := f.basis()
	var spread := f.aim if f.state != FlightFlyer.TAIL else TAIL_AIM
	for s in [-1.0, 1.0]:
		var from: Vector3 = f.pos + b * Vector3(s * f.size * 0.25, 0, f.size * 0.4)
		if f.node != null:
			from = f.node.global_transform * StarFighter.MUZZLES[0 if s > 0.0 else 1]
		var way := (f.wp - from).normalized() if f.node != null else to.normalized()
		shoot(from, (way + Vector3(randfn(0, spread), randfn(0, spread), randfn(0, spread))).normalized(), f.ours, 0.6 if f.ours else 1.0, BLUE if f.ours else RED, BOLT if f.ours else DROID_BOLT, REACH * 0.8, 0.11, f)
	Sfx.play_from("fighter_guns" if f.ours else "fighter_guns_droid", self, f.pos, -5.0, 0.1)
	f.burst += 1
	f.gun = 0.14 if f.burst % 4 != 0 else randf_range(0.8, 1.5)
	if f.prey is FlightShip:
		danger = f.pos
		danger_t = 0.7


## Your guns: they meet where the nose points, pulled a little towards what
## you nearly hit.
func fire(dt: float) -> bool:
	_gun_t -= dt
	if _gun_t > 0.0 or ship.hot or ship.dead:
		return false
	_gun_t = maxf(_gun_t, -dt) + 0.1167     # (what is over goes into the next one: the same pace at any frame rate)
	_gun_i += 1
	ship.heat += 0.052
	if ship.heat >= 1.0:
		ship.heat = 1.0
		ship.hot = true
		Sfx.play("gun_vent", -4.0)
	ship.kick = 1.0
	cam.shake = maxf(cam.shake, 0.16)
	var muzzle := ship.spot(StarFighter.MUZZLES[_gun_i % 2])
	var aim_at := ship.position + ship.fwd() * 80.0
	var near := 0.075
	for f in foes:
		if f.alive() and f.pos.distance_to(ship.position) < 120.0:
			var l := lead(f)
			var off := ship.fwd().angle_to(l - ship.position) * (0.7 if f == target else 1.0)
			if off < near:
				near = off
				aim_at = l
	if near >= 0.075:
		var close := 0.05
		for m in marks:
			if m.alive and float(m.r) > 0.0:
				var at := mark_lead(m)
				var off := ship.fwd().angle_to(at - ship.position)
				if off < close and at.distance_to(ship.position) < REACH:
					close = off
					aim_at = at
	shoot(muzzle, (aim_at - muzzle).normalized(), true, float(ship.stats.damage), BLUE, BOLT, REACH, 0.13, ship)
	fx.flash(muzzle, 0.7, Color(0.5, 0.75, 1.0), 0.07, 0.8, 0.2, 0.0, ship.vel)
	Sfx.play("own_guns", -3.0, 0.05)
	return true


func lead(f: FlightFlyer) -> Vector3:
	return f.pos + f.vel * (f.pos.distance_to(ship.position) / BOLT)


## The same for a part of something big, which may be on its way too (`vel`).
func mark_lead(m: Dictionary) -> Vector3:
	var at: Vector3 = m.spot.call()
	return at + (m.vel as Callable).call() * (at.distance_to(ship.position) / BOLT) if m.has("vel") else at


func _shot_frame(dt: float) -> void:
	var on := []
	for s in _shots:
		var a: Vector3 = s.pos
		var b: Vector3 = a + s.vel * dt
		s.pos = b
		s.t -= dt
		if s.t > 0.0 and not _shot_hits(s, a, b):
			on.append(s)
	_shots = on


func _shot_hits(s: Dictionary, a: Vector3, b: Vector3) -> bool:
	if s.mine:
		for f in foes:
			if f.state != FlightFlyer.DYING and Geometry3D.get_closest_point_to_segment(f.pos, a, b).distance_to(f.pos) < f.size * 0.78:
				_hit(f, s.dmg, s.own is FlightShip)
				return true
		for m in marks:
			if m.alive:
				var at: Vector3 = m.spot.call()
				if Geometry3D.get_closest_point_to_segment(at, a, b).distance_to(at) < float(m.r):
					hurt_mark(m, s.dmg, s.own is FlightShip, false, b)
					return true
	else:
		if not ship.dead:
			var d := Geometry3D.get_closest_point_to_segment(ship.position, a, b).distance_to(ship.position)
			if d < FlightShip.REACH:
				if ship.rolling():
					if not s.near:
						s.near = true
						dodged.emit()
				else:
					_hit_you(3.6 * float(s.dmg), a)
					return true
			elif d < 5.0 and not s.near:
				s.near = true
				Sfx.play("bolt_past", -10.0, 0.12)
		if mate_up() and Geometry3D.get_closest_point_to_segment(mate.pos, a, b).distance_to(mate.pos) < mate.size * 0.6 and mate.roll_t < 0.0:
			_hit_mate(s.own.bite if s.own is FlightFlyer and s.own == tail else s.dmg)
			return true
	for r in rigs:
		if (r.side == "republic") == s.mine or (b - r.position).length() > r.size * 0.55:
			continue
		var n := r.near(b)
		var p := r.to_world(r.on_hull(n[0]))
		if p.distance_to(b) < maxf(1.2, r.size * 0.045):
			fx.flash(p, 1.4, Color(1.0, 0.7, 0.4), 0.16, 0.8)
			fx.shards(p, 2, 0.12, 5.0, 0.9)
			for f in friends:
				if f.node == r:
					f.hp = maxf(0.0, f.hp - float(s.dmg))
			return true
	for s_ in solids:
		var e: Array = s_.ends.call()
		var at := Geometry3D.get_closest_point_to_segment(b, e[0], e[1])
		if s.mine and at.distance_squared_to(b) < float(s_.r) * float(s_.r) * 0.8:
			fx.flash(b, 1.0, Color(1.0, 0.7, 0.4), 0.14, 0.7)
			fx.shards(b, 2, 0.1, 5.0, 0.8)
			return true
	for r in _rocks:
		var l: Vector3 = b - r.pos
		if l.length_squared() < r.r * r.r * 2.0 and l.length() < rock_out(r, l.normalized()):
			fx.flash(b, 1.0, Color(1.0, 0.7, 0.4), 0.14, 0.7)
			fx.shards(b, 3, 0.1, 5.0, 0.9)
			return true
	return false


func _hit_you(dmg: float, from: Vector3) -> void:
	var shut := ship.shield > 0.0
	var through := ship.take(dmg)
	danger = from
	danger_t = 1.0
	cam.shake = maxf(cam.shake, 0.8 if shut else 1.3)
	if ship.shield <= 0.0 and shut:
		Sfx.play("ship_shield_break", -8.0)
	if through > 0.0:
		fx.flash(ship.position, 1.6, Color(1.0, 0.7, 0.4), 0.14, 0.8, 0.4, 0.0, ship.vel)
		fx.shards(ship.position, 4, 0.08, 6.0, 0.7, ship.vel)
		Sfx.play("hull_hit", -5.0, 0.1)
	else:
		fx.flash(ship.position, 2.4, Color(0.4, 0.7, 1.0), 0.16, 0.5, 0.4, 0.0, ship.vel)
		Sfx.play("ship_shield_hit", -7.0, 0.1)
	you_hit.emit(through)
	if ship.hull <= 0.0 and not ship.dead:
		ship.dead = true
		you_down.emit()


func _hit(f: FlightFlyer, dmg: float, yours: bool) -> void:
	if f.state == FlightFlyer.SLEEP:
		f.state = FlightFlyer.BREAK
		f.t = 2.0
		f.wp = f.pos + Vector3(randfn(0, 1), 1.0, randfn(0, 1)) * 40.0
	f.hp -= dmg
	f.hot = 1.0
	fx.flash(f.pos, 1.8, Color(1.0, 0.75, 0.45), 0.12, 0.9, 0.4, 0.0, f.vel)
	fx.shards(f.pos, 3, 0.1, 7.0, 0.8, f.vel)
	if yours:
		hit_mark = 1.0
		Sfx.play("hit_metal", -4.0, 0.1)
	if f.hp <= 0.0:
		kill(f, yours)
	elif not f.state in [FlightFlyer.JINK, FlightFlyer.TOWED, FlightFlyer.TAIL] and randf() < 0.6:
		f.state = FlightFlyer.JINK
		f.t = randf_range(1.0, 1.9)
		if randf() < 0.35:
			f.roll_t = 0.0
			f.roll_dir = 1.0 if randf() < 0.5 else -1.0


func kill(f: FlightFlyer, yours := true, at_once := false) -> void:
	if f.state == FlightFlyer.DYING:
		return
	if yours:
		kills += 1
		kill_mark = 1.0
	else:
		mate_kills += 1
	if target == f:
		target = null
	f.hp = 0.0
	if at_once or randf() < 0.55:
		foes.erase(f)
		f.state = FlightFlyer.DYING
		boom(f.pos, f.size * 2.2, f.vel * 0.5)
	else:
		f.state = FlightFlyer.DYING
		f.t = randf_range(0.6, 1.3)
		f.spin = (1.0 if randf() < 0.5 else -1.0) * randf_range(6.0, 12.0)
		fx.pop(f.pos, f.size * 0.9, f.vel)
		Sfx.play_from("boom_fighter", self, f.pos, -4.0, 0.1)
	var free := f == tail and tail_on
	if f == tail:
		_let_go()
	killed.emit(f, yours)
	if free:
		mate.hp = maxf(mate.hp, mate.full * 0.4)          # (or the next stray shot sends him home after all)
		mate.node.set_hurt(clampf(1.0 - mate.hp / mate.full, 0.0, 1.0) * 0.8)
		mate_freed.emit()


func _let_go() -> void:
	tail = null
	tail_on = false
	if mate.state == FlightFlyer.FLEE:
		_mate_prey(mate)


func _hit_mate(dmg: float) -> void:
	mate.hp -= dmg
	mate.hot = 1.0
	fx.flash(mate.pos, 2.0, Color(0.4, 0.7, 1.0), 0.16, 0.5, 0.4, 0.0, mate.vel)
	mate.node.set_hurt(clampf(1.0 - mate.hp / mate.full, 0.0, 1.0) * 0.8)
	if mate.roll_t < 0.0 and randf() < 0.3:
		mate.roll_t = 0.0
		mate.roll_dir = 1.0 if randf() < 0.5 else -1.0
	if mate.hp <= 0.0:
		mate.hp = 1.0
		mate.state = FlightFlyer.AWAY
		if tail != null:
			_let_go()
		mate.wp = bay + Vector3.DOWN * 16.0 if home != null else mate.pos + mate.fwd * 900.0
		for f in foes:
			if f.awake() and f.prey is FlightFlyer and f.prey == mate:
				_new_prey(f)
		mate_down.emit()


func hurt_mark(m: Dictionary, dmg: float, yours: bool, torpedo: bool, at: Vector3) -> void:
	if not m.alive:
		return
	m.hp -= dmg
	fx.flash(at, 1.4, Color(1.0, 0.7, 0.4), 0.14, 0.8)
	fx.shards(at, 3, 0.1, 6.0, 0.9)
	if yours:
		hit_mark = 1.0
		Sfx.play("hit_metal", -6.0, 0.1)
	mark_hit.emit(m, torpedo)
	if m.hp <= 0.0:
		m.alive = false
		if yours:
			kill_mark = 1.0
		mark_down.emit(m)


## A post's own guns (mark.guns = how many shots in a burst).
func _mark_guns(dt: float) -> void:
	if still:
		return
	for m in marks:
		if not m.alive or not m.has("guns"):
			continue
		m.gun -= dt
		if m.gun > 0.0 or ship.dead:
			continue
		var at: Vector3 = m.spot.call()
		var at_mate := mate_up() and mate.pos.distance_to(at) < ship.position.distance_to(at)
		var goal: Vector3 = mate.pos + mate.vel * (at.distance_to(mate.pos) / DROID_BOLT) if at_mate else ship.position + ship.vel * (at.distance_to(ship.position) / DROID_BOLT)
		var to := goal - at
		if to.length() > 85.0:
			m.gun = 0.4
			continue
		var n := int(m.get("n", 0)) + 1
		m.n = n
		m.gun = 0.16 if n % int(m.guns) != 0 else randf_range(1.4, 2.2)
		var way := (to.normalized() + Vector3(randfn(0, 0.03), randfn(0, 0.03), randfn(0, 0.03))).normalized()
		shoot(at + way * (float(m.r) + 0.4), way, false, 1.3, RED, DROID_BOLT, 110.0, 0.16)
		fx.flash(at + way * (float(m.r) + 0.4), 1.6, Color(1.0, 0.5, 0.35), 0.1, 0.8)
		Sfx.play_from("turret_shot", self, at, -4.0, 0.1)
		if not at_mate:
			danger = at
			danger_t = 0.7


func boom(at: Vector3, size: float, drift: Vector3) -> void:
	fx.pop(at, size, drift)
	fx.pop(at + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * size * 0.3, size * 0.7, drift, 0.09)
	fx.ring(at, size * 3.0, 0.5, Color(1.0, 0.6, 0.3, 0.4), cam.global_position - at)
	Sfx.play_from("boom_fighter", self, at, 2.0, 0.1)
	if at.distance_to(ship.position) < 25.0:
		cam.shake = maxf(cam.shake, 1.4)


func big_boom(at: Vector3, size: float) -> void:
	fx.blast(at, size, Vector3.ZERO)
	fx.blast(at + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * size * 0.4, size * 0.7, Vector3.ZERO, 0.18, false)
	fx.ring(at, size * 5.0, 1.3, Color(1.0, 0.65, 0.35, 0.7), cam.global_position - at)
	fx.shards(at, 14, size * 0.05, size * 2.0, 2.4)
	cam.shake = maxf(cam.shake, clampf(120.0 / maxf(at.distance_to(ship.position), 1.0), 0.5, 2.2))
	Sfx.play("torpedo_hit", 1.0)
	Sfx.play("boom_ship", -2.0)


# ================================================================ torpedoes

func spot_of(x: Variant) -> Vector3:
	return x.pos if x is FlightFlyer else x.spot.call()


## The right button is down: what is in front of her nose, and is it held?
func seek(dt: float) -> void:
	if torpedoes <= 0 or ship.dead:
		lock = 0.0
		locked = null
		return
	if locked != null and not _in_sight(locked, 1.5):
		locked = null
		lock = 0.0
	if locked == null:
		var best := LOCK_CONE
		for m in marks:
			if m.alive and m.lock and _in_sight(m, 1.0):
				var a := cam.global_basis.z.angle_to(cam.global_position - spot_of(m)) * 0.6
				if a < best:
					best = a
					locked = m
		for f in foes:
			if f.awake() and _in_sight(f, 1.0):
				var a := cam.global_basis.z.angle_to(cam.global_position - f.pos) * (0.7 if f == target else 1.0)
				if a < best:
					best = a
					locked = f
	if locked == null:
		lock = 0.0
		return
	var was := lock
	lock = minf(1.0, lock + dt / LOCK_TIME)
	if int(was * 6.0) != int(lock * 6.0):
		Sfx.play("target_ping", -8.0, 0.0, 1.0 + lock * 0.5)


func _in_sight(x: Variant, k: float) -> bool:
	if x is FlightFlyer and not x.awake() or x is Dictionary and not x.alive:
		return false
	var to := spot_of(x) - ship.position
	return to.length() < LOCK * k and ship.aim().angle_to(to) < LOCK_CONE * k


## The right button is let go. True: one is on its way.
func let_go() -> bool:
	var goes := lock >= 1.0 and locked != null and torpedoes > 0
	if goes:
		var x: Variant = locked
		var last := [spot_of(x)]
		torpedo(func() -> Vector3:
			if x is Dictionary and x.alive or x is FlightFlyer and x.alive():
				last[0] = spot_of(x)
			return last[0],
			func(at: Vector3):
				if x is Dictionary:
					fx.blast(at, 3.0)
					Sfx.play("torpedo_hit", 0.0)
					hurt_mark(x, 60.0, true, true, at)
				elif x.alive():
					kill(x, true, true)
				else:
					boom(at, 1.5, Vector3.ZERO))
	locked = null
	lock = 0.0
	return goes


## spot: where it is now. done(at): it got there.
func torpedo(spot: Callable, done: Callable) -> void:
	_tube = -_tube
	var b := ship.body.global_basis.orthonormalized()
	var at := ship.spot(StarFighter.TUBES[0 if _tube > 0.0 else 1])
	_torps.append({"pos": at, "vel": ship.vel + b.x * _tube * 6.0 - b.y * 5.0, "spot": spot, "done": done, "t": 0.0,
		"from": at, "way": ship.fwd(), "last": fx.now, "piece": -1})
	torpedoes -= 1
	cam.shake = maxf(cam.shake, 0.7)
	Sfx.play("torpedo", 0.0, 0.04)


func _torp_frame(dt: float) -> void:
	for p in _torps.duplicate():
		p.t += dt
		var goal: Vector3 = p.spot.call()
		var to: Vector3 = goal - p.pos
		var fast := maxf(30.0, ship.speed) + 55.0 * smoothstep(0.1, 1.1, p.t)
		p.vel = (p.vel as Vector3).lerp(to.normalized() * fast, 1.0 - exp(-dt * (1.5 + p.t * 5.0)))
		p.pos += p.vel * dt
		var way: Vector3 = p.vel.normalized()
		var since: float = fx.now - p.last
		if since > 0.0:
			p.piece = fx.trail(p.from, p.way, p.last, p.pos, way, fx.now, 0.30, Color(0.75, 0.85, 1.0, 0.9), 0.5, false, p.piece)
		if since > 0.08:
			p.from = p.pos
			p.way = way
			p.last = fx.now
			p.piece = -1
		fx.flash(p.pos, 1.3, Color(0.6, 0.8, 1.0), 0.05, 0.9)
		if to.length() < maxf(1.2, p.vel.length() * dt * 1.2) or p.t > 9.0:
			_torps.erase(p)
			p.done.call(p.pos)


# ================================================================ what you fly into

func _bumps(dt: float) -> void:
	_bump = maxf(0.0, _bump - dt)
	var at := ship.position
	for r in rigs:
		var l := r.global_transform.affine_inverse() * at
		if not r.box.grow(2.5).has_point(l):
			continue
		var n := r.near(at)
		var p := r.to_world(r.on_hull(n[0]))
		var out := (r.tilt.global_basis * (n[1] as Vector3)).normalized()
		var gap := (at - p).dot(out)
		var side := (at - p - out * gap).length()
		if gap < 1.1 and side < maxf(1.6, r.size * 0.05) and gap > -2.5:
			_knock(out, p, 1.1 - gap)
	for r in _rocks:
		var l: Vector3 = at - r.pos
		if l.length_squared() > pow(r.r * 1.4 + 0.7, 2.0):
			continue
		var way := l.normalized()
		var out := rock_out(r, way)
		if l.length() < out + 0.7:
			_knock(way, r.pos + way * out, out + 0.7 - l.length())
	for s in solids:
		var e: Array = s.ends.call()
		var p := Geometry3D.get_closest_point_to_segment(at, e[0], e[1])
		var l := at - p
		var rad: float = float(s.r) + 0.7
		if l.length_squared() < rad * rad and l.length() > 0.01:
			_knock(l.normalized(), p + l.normalized() * float(s.r), rad - l.length())


func _knock(out: Vector3, at: Vector3, deep: float) -> void:
	ship.position += out * deep
	var into := -ship.vel.dot(out)
	if into > 0.0:
		ship.vel += out * into * 1.5
		ship.speed *= 0.85
	var a := FlightShip.angles_of((ship.aim() + out * 0.35).normalized())
	ship.aim_yaw = a.x
	ship.aim_pitch = clampf(a.y, -1.3, 1.3)
	if _bump <= 0.0:
		_bump = 0.6
		fx.shards(at, 8, 0.08, 7.0, 0.8, ship.vel * 0.4)
		fx.flash(at, 1.6, Color(1.0, 0.75, 0.4), 0.14, 0.8)
		Sfx.play("hull_hit", -2.0, 0.1)
		cam.shake = maxf(cam.shake, 1.5)
		scraped.emit()
		var through := ship.take(clampf(into * 0.7, 4.0, 22.0))
		you_hit.emit(through)
		if ship.hull <= 0.0:
			ship.dead = true
			you_down.emit()


## The nearest droid to where you look, or the nearest of all. The one behind
## your wing pilot before any other, once he has called.
func next_target() -> void:
	if tail_on and target != tail:
		target = tail
		Sfx.play("target_ping", -9.0)
		return
	var best: FlightFlyer = null
	var bd := 1e9
	for f in foes:
		if not f.awake() or f == target and awake() > 1:
			continue
		var to := f.pos - ship.position
		var d := to.length() * (1.0 + ship.aim().angle_to(to) * 1.6)
		if d < bd:
			bd = d
			best = f
	target = best
	if best != null:
		Sfx.play("target_ping", -9.0)
