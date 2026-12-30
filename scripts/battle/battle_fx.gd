class_name BattleFx
extends Node3D
## What a fight does to the air and the ground: muzzle flashes, bolts with a
## trail, sparks and dirt where they land, scorch marks that stay, explosions,
## smoke off a wreck. The pictures are Kenney's Particle Pack (CC0), in
## assets/fx; the scorch marks are there for anyone who wants burnt ground.
##
## The renderer gives a mesh at most eight lamps, and the ground is one
## mesh, so all of this shares LAMPS lights: the newest flash takes the
## oldest one's.

const DIR := "res://assets/fx/"
const LAMPS := 3
const MARKS := 60                 # scorch marks kept; then the oldest go
const SPEED := 62.0               # a bolt, metres a second

var dust := Color("8a7a66")       ## what the ground throws up on this world
var light := Color.WHITE          ## how light it is out there (MapLook.on_dust): clouds of dust and smoke take it
var wet := 0.0                    ## how much water is in the ground, 0 to 1
var mist: MireFog                 ## the fog on the ground, or null: a cloud far off is lost in it
var shake := 0.0                  ## how hard the camera is shaken right now (BattleView reads it)
var floor_at: Callable            ## (x, z) -> how high the ground is there; not set = there is none, and what is thrown up is gone before it lands
var bare: Callable                ## (place) -> is it a metal floor, with nothing on it to throw up?

static var _tex := {}
static var _mats := {}
var _lamps: Array[OmniLight3D] = []
var _next := 0
var _marks: Array[MeshInstance3D] = []
var _quad: QuadMesh
var _clods: Clods
static var _warm := false


func _ready() -> void:
	_quad = QuadMesh.new()
	for i in LAMPS:
		var l := OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		add_child(l)
		_lamps.append(l)
	_clods = Clods.new()
	add_child(_clods)


func clear() -> void:
	for c in get_children():
		if not (c is OmniLight3D and c in _lamps) and c != _clods:
			c.queue_free()
	for l in _lamps:
		l.visible = false
	_clods.clear()
	_marks.clear()
	light = Color.WHITE
	wet = 0.0
	mist = null
	shake = 0.0


func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * (0.4 + shake * 3.0))


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := DIR + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


## A see-through, unlit picture: `add` = light (it brightens what is behind).
static func paint(name: String, col: Color, add: bool, face := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = tex(name)
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if face:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	return m


## What a cloud of particles is made of.
func _cloud(name: String, col: Color) -> Material:
	var c := Color(col.r * light.r, col.g * light.g, col.b * light.b)
	if is_instance_valid(mist):
		return mist.smoke(tex(name), c)
	var m := paint(name, c, false)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	return m


## One of each kind of material it makes, for ShaderWarm: [material, in many
## small copies, throws a shadow]. Its pictures are read here as well.
static func looks() -> Array:
	for p in ["flare", "muzzle_a", "muzzle_b", "streak", "dot", "smoke_a", "smoke_b", "smoke_c", "arc", "ring", "fire", "dirt", "scorch_a", "scorch_b", "scorch_c"]:
		tex(p)
	var spark := paint("dot", Color.WHITE, true, false)
	spark.vertex_color_use_as_albedo = true
	var cloud := paint("smoke_a", Color.WHITE, false)
	cloud.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cloud.vertex_color_use_as_albedo = true
	return [paint("flare", Color.WHITE, true), paint("smoke_a", Color.WHITE, false), paint("streak", Color.WHITE, true, false), paint("scorch_a", Color.BLACK, false, false),
		[spark, true, false], [cloud, true, false], [Clods.paint(), true, false], [Models.mat(Color.BLACK, 0.0, 1.0), true, true], Models.glow(Color.WHITE, 1.0)]


## All of that once, too small to see, before `cam`: what the first thing that
## goes off would otherwise have to wait for. It takes itself away.
static func warm(cam: Camera3D) -> void:
	if _warm or cam == null or DisplayServer.get_name() == "headless":
		return
	_warm = true
	var all := Node3D.new()
	cam.add_child(all)
	all.position = Vector3(0, 0, -maxf(1.0, cam.near * 4.0))
	for look in looks():
		var i: GeometryInstance3D
		if look is Array and look[1]:
			i = MultiMeshInstance3D.new()
			i.multimesh = Clods.many(1)
			i.multimesh.set_instance_color(0, Color.WHITE)
		else:
			i = MeshInstance3D.new()
			i.mesh = QuadMesh.new()
		i.material_override = look[0] if look is Array else look
		i.scale = Vector3.ONE * 0.0004
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all.add_child(i)
	var tw := all.create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(all.queue_free)


func flash(at: Vector3, col: Color, energy: float, reach: float, time: float) -> void:
	var l := _lamps[_next]
	_next = (_next + 1) % LAMPS
	l.position = at
	l.light_color = col
	l.omni_range = reach
	l.light_energy = energy
	l.visible = true
	var tw := l.create_tween()
	if l.has_meta("tw") and l.get_meta("tw") is Tween and (l.get_meta("tw") as Tween).is_valid():
		(l.get_meta("tw") as Tween).kill()
	l.set_meta("tw", tw)
	tw.tween_property(l, "light_energy", 0.0, time)
	tw.tween_callback(func(): l.visible = false)


## One of the lamps, lit, for something that moves it along and puts it out
## itself. (A later flash may still take it back.)
func lend(col: Color, energy: float, reach: float) -> OmniLight3D:
	flash(Vector3.ZERO, col, energy, reach, 1.0)
	var l := _lamps[posmod(_next - 1, LAMPS)]
	(l.get_meta("tw") as Tween).kill()
	return l


## One picture that swells and goes: a flash, a ring, a puff.
func _pop(name: String, at: Vector3, col: Color, from: float, to: float, time: float, add := true, turn := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _quad
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := paint(name, col, add)
	m.material_override = mat
	add_child(m)
	m.position = at
	m.scale = Vector3.ONE * from
	if turn:
		mat.uv1_offset = Vector3.ZERO
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * to, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)
	return m


## A weapon goes off at `at`, barrel along `way`.
func muzzle(at: Vector3, way: Vector3, col: Color, size := 1.0) -> void:
	var hot := col.lerp(Color.WHITE, 0.45)
	_pop("flare", at + way * 0.05, Color(hot, 1.0), 0.75 * size, 1.15 * size, 0.09)
	# The tongue of it, along the barrel: two crossed cards.
	var name := "muzzle_a" if randf() < 0.5 else "muzzle_b"
	var holder := Node3D.new()
	add_child(holder)
	holder.position = at
	if way.cross(Vector3.UP).length() > 0.01:
		holder.basis = Basis.looking_at(way, Vector3.UP)
	var mat := paint(name, Color(hot, 1.0), true, false)
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = _quad
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(m)
		m.rotation = Vector3(-PI / 2, 0, 0)
		m.rotate(Vector3(0, 0, 1), PI / 2 * i + 0.4)
		var long := randf_range(0.55, 0.8) * size
		m.scale = Vector3(0.42 * size, long, 1.0)
		m.position = Vector3(0, 0, -long * 0.32)
	var tw := holder.create_tween()
	tw.tween_interval(0.035)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.05)
	tw.tween_callback(holder.queue_free)
	flash(at + way * 0.3, col, 2.6 * size, 4.5, 0.1)


## The same as a ball of light, white in the middle, gone within three frames.
## `reach`: metres of a thin bright line out of it, the way the bolt goes.
func glare(at: Vector3, way: Vector3, col: Color, size := 1.0, reach := 0.0) -> void:
	var deep := Color.from_hsv(col.h + 0.01, 0.85, 1.0)
	_pop("dot", at + way * 0.08 * size, Color(deep.darkened(0.35), 0.35), 1.1 * size, 1.25 * size, 0.055)
	_pop("dot", at + way * 0.07 * size, Color(deep, 0.85), 0.72 * size, 0.8 * size, 0.055)
	for e: Array in [[0.05, 0.40], [0.11, 0.34], [0.17, 0.24]]:
		_pop("dot", at + way * float(e[0]) * size, Color.WHITE, float(e[1]) * size, float(e[1]) * 1.1 * size, 0.055)
	flash(at + way * 0.2 * size, deep, 0.8 * size, 4.0, 0.06)
	if reach <= 0.0:
		return
	var line := Node3D.new()
	add_child(line)
	line.position = at + way * reach * 0.5
	line.basis = Basis(Quaternion(Vector3.UP, way))
	var core := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.011 * size
	cap.height = reach * 0.86
	cap.radial_segments = 8
	cap.rings = 2
	core.mesh = cap
	core.material_override = Models.glow(col.lerp(Color.WHITE, 0.85), 1.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.add_child(core)
	var mat := paint("streak", deep, true, false)
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = _quad
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.rotation.y = PI / 4.0 * i
		m.scale = Vector3(0.85 * size, reach * 1.3, 1.0)
		line.add_child(m)
	line.create_tween().tween_callback(line.queue_free).set_delay(0.05)


## A bolt flies. `what` it ends in: "body", "armour" (a droid), "cover",
## "trunk" (cover too round to hold a burn), "ground" or "air". Returns its time in the air.
func bolt(from: Vector3, to: Vector3, col: Color, what := "air", size := 1.0) -> float:
	var way := to - from
	var far := way.length()
	if far < 0.05:
		return 0.0
	way /= far
	var time := far / SPEED
	var holder := Node3D.new()
	add_child(holder)
	holder.position = from
	holder.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	var core := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.028 * size
	cap.height = 0.85 * size
	cap.radial_segments = 8
	cap.rings = 2
	core.mesh = cap
	core.material_override = Models.glow(col.lerp(Color.WHITE, 0.2), 1.0)
	core.rotation.x = PI / 2
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(core)
	var mat := paint("streak", Color(col, 0.95), true, false)
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = _quad
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(m)
		m.rotation = Vector3(-PI / 2, 0, 0)
		m.rotate(Vector3(0, 0, 1), PI / 2 * i)
		m.scale = Vector3(0.9 * size, 2.1 * size, 1.0)
		m.position.z = 0.25 * size
	var tw := holder.create_tween()
	tw.tween_property(holder, "position", to - way * 0.2, time)
	tw.tween_callback(func():
		holder.queue_free()
		impact(to, way, what, col, size))
	return time


## What a bolt sounds like where it ends: [sound, dB].
const HEARD := {"body": ["hit_armour", 0.0], "armour": ["hit_metal", 0.0], "shield": ["shield_hit", 0.0],
	"cover": ["hit_ground", 0.0], "trunk": ["hit_ground", 0.0], "ground": ["hit_ground", 0.0]}

## This much louder or quieter, in dB (a story scene: you stand among them).
var burns := Callable()           ## (place, size): burns the ground itself there, where it has holes a flat burn would hang over (a trench)
var heard := 0.0
var heard_most := 3.0            # (Sfx.play_from)

## Where a bolt ends.
func impact(at: Vector3, way: Vector3, what: String, col: Color, size := 1.0) -> void:
	if HEARD.has(what):
		Sfx.play_from(HEARD[what][0], self, at, heard + float(HEARD[what][1]) + (4.0 if size > 2.0 else 0.0), 0.08, 1.0, heard_most)
	match what:
		"air":
			return
		"body", "armour":
			_pop("flare", at - way * 0.15, Color(col.lerp(Color.WHITE, 0.5), 1.0), 0.5 * size, 1.1 * size, 0.13)
			sparks(at - way * 0.1, -way, 14 if what == "armour" else 7, Color(1.0, 0.75, 0.35) if what == "armour" else col.lerp(Color.WHITE, 0.3), 1.0)
			puff(at - way * 0.1, 2, Color(0.16, 0.15, 0.15, 0.5), 0.35 * size, 0.7)
			flash(at - way * 0.3, col, 2.0 * size, 3.0, 0.12)
		"shield":
			_pop("flare", at, Color(0.6, 0.88, 1.0, 1.0), 0.5 * size, 1.3 * size, 0.16)
			sparks(at, -way, 5, Color(0.6, 0.88, 1.0), 0.8)
			flash(at - way * 0.3, Color(0.4, 0.75, 1.0), 2.2 * size, 3.0, 0.14)
		"cover", "trunk":
			_pop("flare", at - way * 0.12, Color(col.lerp(Color.WHITE, 0.4), 1.0), 0.45 * size, 0.95 * size, 0.12)
			sparks(at - way * 0.08, -way, 10, Color(1.0, 0.7, 0.35), 1.1)
			puff(at - way * 0.12, 3, Color(dust.lightened(0.15), 0.6), 0.45 * size, 0.6)
			if what == "cover":
				mark(at - way * 0.05, -way, 0.42 * size, col)
			flash(at - way * 0.3, col, 1.8 * size, 3.0, 0.12)
		"ground":
			sparks(at + Vector3(0, 0.04, 0), (Vector3.UP * 1.4 + way * 0.5).normalized(), 8, Color(1.0, 0.7, 0.35), 1.1)
			puff(at + Vector3(0, 0.08, 0), 4, Color(dust.lightened(0.1), 0.65), 0.5 * size, 1.1)
			mark(at, Vector3.UP, 0.55 * size, col)
			flash(at + Vector3(0, 0.3, 0), col, 1.8 * size, 3.0, 0.12)


## A thin column of black smoke that never stops: a wreck from before the
## battle. `at` is in the space of `on`, which it goes away with.
func smoke_over(on: Node3D, at: Vector3, thick := 1.0) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.3 * thick
	p.mesh = q
	p.material_override = _cloud("smoke_b", Color(0.09, 0.085, 0.08))
	p.amount = 16
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP
	p.spread = 9.0
	p.gravity = Vector3(0.3, 0.12, 0.0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.3
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.12, Color(1, 1, 1, 0.5))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	on.add_child(p)


## Bright bits flying off, drawn out along the way they go.
func sparks(at: Vector3, way: Vector3, n: int, col: Color, power := 1.0) -> void:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.022, 0.17)
	p.mesh = mesh
	var mat := paint("dot", col.lerp(Color.WHITE, 0.35), true, false)
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.particle_flag_align_y = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 0.45
	p.lifetime_randomness = 0.5
	p.direction = way
	p.spread = 48.0
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = 2.0 * power
	p.initial_velocity_max = 6.5 * power
	p.damping_min = 1.0
	p.damping_max = 3.0
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 0.35, 0.1, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at          # (first: it starts the moment it goes in)
	add_child(p)
	p.emitting = true
	_later(p, 0.7)


## Dust or smoke: a few soft clouds that swell and thin out.
func puff(at: Vector3, n: int, col: Color, size: float, rise: float, time := 0.8) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	p.mesh = mesh
	p.material_override = _cloud(["smoke_a", "smoke_b", "smoke_c"].pick_random(), col)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = time
	p.lifetime_randomness = 0.3
	p.direction = Vector3.UP
	p.spread = 60.0
	p.gravity = Vector3(0, 0.25, 0)
	p.initial_velocity_min = 0.25 * rise
	p.initial_velocity_max = 1.0 * rise
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.3, 0.8))
	grow.add_point(Vector2(1, 1.25))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, col.a))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.35, Color(1, 1, 1, col.a * 0.7))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at          # (first: it starts the moment it goes in)
	add_child(p)
	p.emitting = true
	_later(p, time + 0.2)
	return p


## Is the ground snow here? It is white all the way down, and light.
func _snow() -> bool:
	return dust.v > 0.75 and dust.s < 0.15


## n lumps of earth thrown up. col: not the ground's own. size: metres across,
## the smallest and the biggest.
func dirt(at: Vector3, n: int, power := 1.0, col := Color.TRANSPARENT, size := Vector2(0.025, 0.1)) -> void:
	var own := col if col.a > 0.0 else dust
	var cols := []
	# (Out of the ground it is dark: damp, and never in the sun.)
	for k: float in ([-0.1, 0.0, 0.15, 0.3] if col.a > 0.0 else [-0.5, -0.2, 0.0, 0.1, 0.2] if _snow() else [0.4, 0.55, 0.62, 0.68, 0.74]):
		cols.append(own.darkened(k) if k > 0.0 else own.lightened(-k))
	_clods.floor_at = floor_at
	_clods.throw(at, n, Vector2(2.0, 7.2) * power, deg_to_rad(58.0), size, cols)


## Loose earth that goes straight up out of a hole and falls back. Snow is a
## white powder with a few fine flecks in it.
func spray(at: Vector3, size := 1.0) -> void:
	if _snow():
		_spout("smoke_a", at, 11, size * 0.75, size, 21.0, Color(dust.lightened(0.6), 0.55))
		_spout("dirt", at, 9, size * 0.5, size, 27.0, Color(dust.lightened(0.75), 0.9))
	else:
		_spout("dirt", at, 15, size * 0.55, size, 21.0, dust.darkened(0.62))


## n pictures, `size` metres across, thrown up as high as a blast of `power` does.
func _spout(name: String, at: Vector3, n: int, size: float, power: float, wide: float, col: Color) -> void:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	p.mesh = mesh
	p.material_override = _cloud(name, col)
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = n
	p.lifetime = 0.95
	p.lifetime_randomness = 0.3
	p.direction = Vector3.UP
	p.spread = wide
	p.gravity = Vector3(0, -11.0, 0)
	p.initial_velocity_min = 2.6 * sqrt(power)
	p.initial_velocity_max = 7.0 * sqrt(power)
	p.angle_max = 360.0
	p.angular_velocity_min = -70.0
	p.angular_velocity_max = 70.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.25, 1.0))
	grow.add_point(Vector2(1, 1.7))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, col.a))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.6, Color(1, 1, 1, 0.85 * col.a))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at          # (first: it starts the moment it goes in)
	add_child(p)
	p.emitting = true
	_later(p, 1.2)


## A burn on the ground or on the face of something. It glows for a moment
## and then stays black.
func mark(at: Vector3, out: Vector3, size: float, col := Color.TRANSPARENT) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _quad
	var name: String = ["scorch_a", "scorch_b", "scorch_c"].pick_random()
	if not _mats.has(name):
		var k := paint(name, Color(0.02, 0.015, 0.01, 0.85), false, false)
		k.render_priority = -108      # (on something solid: under the fog and the unseen ground's shade)
		_mats[name] = k
	m.material_override = _mats[name]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var n := out.normalized()
	m.position = at + n * 0.03
	m.basis = Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
	m.rotate_object_local(Vector3(0, 0, 1), randf() * TAU)
	m.scale = Vector3.ONE * size * randf_range(0.85, 1.2)
	_marks.append(m)
	if _marks.size() > MARKS:
		var old: MeshInstance3D = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	if col.a > 0.0:
		# Still hot.
		var g := MeshInstance3D.new()
		g.mesh = _quad
		var gm := paint("dot", Color(1.0, 0.5, 0.15, 0.9), true, false)
		g.material_override = gm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(g)
		g.position.z = 0.01
		g.scale = Vector3.ONE * 0.45
		var tw := g.create_tween()
		tw.tween_property(gm, "albedo_color:a", 0.0, 1.4)
		tw.tween_callback(g.queue_free)


## A thermal detonator, a grenade, a shell. size 1 fills about a tile and a half.
## soot: the burn it leaves on the ground under it (not for one up in the air).
func explosion(at: Vector3, size := 1.0, tint := Color(1.0, 0.72, 0.38), soot := true) -> void:
	_pop("flare", at + Vector3(0, 0.4, 0), Color(1.0, 0.95, 0.85, 1.0), 3.0 * size, 5.0 * size, 0.16)
	for i in 5:
		var off := Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 0.9), randf_range(-0.5, 0.5)) * size
		_pop("fire", at + off, Color(tint.lerp(Color(1.0, 0.45, 0.12), randf()), 1.0), 0.9 * size, randf_range(2.0, 3.0) * size, randf_range(0.28, 0.45))
	# The ring that runs out over the ground.
	var ring := MeshInstance3D.new()
	ring.mesh = _quad
	var rm := paint("ring", Color(dust.lightened(0.45), 0.7), true, false)
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.position = at + Vector3(0, 0.12, 0)
	ring.rotation.x = -PI / 2
	ring.scale = Vector3.ONE * 0.6 * size
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 6.0 * size, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(ring.queue_free)
	sparks(at + Vector3(0, 0.3, 0), Vector3.UP, int(26 * size), Color(1.0, 0.7, 0.3), 1.7)
	var metal: bool = bare.is_valid() and bare.call(at)
	dirt(at + Vector3(0, 0.1, 0), int((10 if metal else 44) * size), 1.0, Color("4c4a48") if metal else Color.TRANSPARENT)
	if soot and not metal:
		spray(at + Vector3(0, 0.15, 0), size)
	puff(at + Vector3(0, 0.3, 0), 9, Color(dust.darkened(0.25), 0.75), 1.5 * size, 2.4, 1.5)
	puff(at + Vector3(0, 0.6, 0), 6, Color(0.13, 0.12, 0.12, 0.7), 1.3 * size, 3.2, 2.2)
	if soot and burns.is_valid():
		burns.call(at, 2.4 * size)
	elif soot:
		mark(at, Vector3.UP, 2.6 * size)
	flash(at + Vector3(0, 1.0, 0), Color(1.0, 0.75, 0.45), 7.0 * size, 9.0 * size, 0.35)
	shake = maxf(shake, 0.55 * size)


## A scrapped droid smokes for a while: a thin plume off a node, of many
## clouds at their own pace that run into each other as they swell.
func smoulder(on: Node3D, seconds := 7.0) -> void:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.5
	p.mesh = mesh
	p.material_override = _cloud("smoke_a", Color(0.1, 0.1, 0.1))
	p.amount = 22
	p.lifetime = 2.6
	p.lifetime_randomness = 0.35
	p.randomness = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1
	p.direction = Vector3.UP
	p.spread = 11.0
	p.gravity = Vector3(0.14, 0.16, 0.03)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.85
	p.angle_max = 360.0
	p.angular_velocity_min = -28.0
	p.angular_velocity_max = 28.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(0.4, 1.1))
	grow.add_point(Vector2(1, 2.3))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.12, Color(1, 1, 1, 0.34))
	fade.add_point(0.5, Color(1, 1, 1, 0.17))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(func(): p.emitting = false)
	tw.tween_interval(2.8)
	tw.tween_callback(p.queue_free)


## A soft glow that rises: bacta doing its work.
func glow_up(at: Vector3, col: Color) -> void:
	for i in 5:
		var m := _pop("dot", at + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.2), randf_range(-0.25, 0.25)), Color(col, 0.9), 0.16, 0.3, 0.9)
		m.create_tween().tween_property(m, "position:y", m.position.y + randf_range(0.5, 0.9), 0.9)
	flash(at, col, 1.4, 2.5, 0.7)


## Little arcs over something electric that has been hit or stunned.
func crackle(at: Vector3, n := 4, size := 0.7, col := Color(0.6, 0.85, 1.0)) -> void:
	for i in n:
		var tw := create_tween()
		tw.tween_interval(0.09 * i)
		tw.tween_callback(func():
			_pop("arc", at + Vector3(randf_range(-0.2, 0.2), randf_range(-0.35, 0.35), randf_range(-0.2, 0.2)), Color(col, 1.0), size * randf_range(0.6, 1.0), size * randf_range(0.8, 1.2), 0.09))


func _later(n: Node, t: float) -> void:
	var tw := n.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(n.queue_free)
