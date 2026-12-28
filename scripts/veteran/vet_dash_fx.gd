class_name VetDashFx
extends Node3D
## What the rifle does to the lobby: bits of stone, dust, black stars on the
## wall, a pillar that comes down course by course, the glass front that goes
## all at once. The bits are worked out by hand and lie where they stop, so
## there is nothing to clean up after them.

const MOST := 90                 # bits lying about; then the oldest go

var place: LivePlace
var cam: Camera3D
var shake := 0.0                 ## 0 to 1; the camera reads it
var _bits: Array = []            # {n, v, w, h, rest}
var _dust: Array = []            # {n, v, t, secs, size, a}
var _lamps: Array = []           # {n, t, secs, k}
var _marks: Array = []           # scorch marks: {n, t}
var _rng := RandomNumberGenerator.new()


func setup(p: LivePlace, c: Camera3D) -> VetDashFx:
	place = p
	cam = c
	name = "Fx"
	_rng.seed = 40
	return self


## One of everything it throws about, for ShaderWarm.
static func looks() -> Node3D:
	var n := Node3D.new()
	VetKit.bolt(n, Vector3.ZERO, Vector3.FORWARD)
	VetKit.puff(n, Vector3.ZERO, 1.0, Color.WHITE)
	VetKit.spark_jet(n, Vector3.ZERO, Vector3.UP)
	VetLobbyKit.scorch(n, Vector3.ZERO, Vector3.UP)
	n.add_child(_shards([2, 0.05, 1.0, 1.0], 1.0, 1.0))
	return n


func tick(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 1.5)
	for b in _bits:
		if b.rest:
			continue
		b.wait -= dt
		if b.wait > 0.0:
			continue
		var n: Node3D = b.n
		n.visible = true
		b.v.y -= 9.8 * dt
		n.position += b.v * dt
		var way: Vector3 = b.w
		if way.length() > 0.01:
			n.basis = (Basis(way.normalized(), way.length() * dt) * n.basis).orthonormalized() * Basis.from_scale(b.s)
		var g: float = float(place.floor_at.call(Vector2(n.position.x, n.position.z))) + b.h
		if n.position.y < g and b.v.y < 0.0:
			n.position.y = g
			if absf(b.v.y) > 2.4 and b.h > 0.1:
				Sfx.play_from("hit_ground", self, n.position, -8.0 + minf(absf(b.v.y), 6.0), 0.2, 0.8)
				puff(n.position, 0.9, 0.4)
			b.v = Vector3(b.v.x * 0.45, -b.v.y * 0.22, b.v.z * 0.45)
			b.w *= 0.45
			if b.v.length() < 0.5:
				b.rest = true
				# (a slab lies flat, whatever it did on the way)
	for d in _dust.duplicate():
		d.t += dt
		var u: float = d.t / d.secs
		var n: MeshInstance3D = d.n
		if u >= 1.0:
			n.queue_free()
			_dust.erase(d)
			continue
		d.v *= exp(-1.7 * dt)
		n.position += d.v * dt
		n.scale = Vector3.ONE * float(d.size) * (0.35 + 0.9 * (1.0 - exp(-4.0 * u))) / maxf(CineKit.quad().size.x, 0.001)
		var c: Color = d.c
		c.a = float(d.a) * smoothstep(0.0, 0.05, u) * pow(1.0 - u, 1.6)
		(n.material_override as ShaderMaterial).set_shader_parameter("c", c)
	for l in _lamps.duplicate():
		l.t += dt
		var u: float = l.t / l.secs
		if u >= 1.0:
			l.n.queue_free()
			_lamps.erase(l)
		else:
			(l.n as OmniLight3D).light_energy = float(l.k) * pow(1.0 - u, 2.0)
	for m in _marks.duplicate():
		m.t += dt
		(m.n.material_override as ShaderMaterial).set_shader_parameter("heat", exp(-m.t * 1.6))
		if m.t > 4.0:
			_marks.erase(m)


## The camera's jolt: a turn and a push, gone in half a second.
func jolt(t: float) -> Transform3D:
	var k := shake * shake
	if k < 0.0005:
		return Transform3D.IDENTITY
	var r := Vector3(sin(t * 61.0) + sin(t * 37.0 + 1.0), sin(t * 53.0 + 2.0) + sin(t * 31.0), sin(t * 47.0 + 4.0)) * 0.5
	return Transform3D(Basis.from_euler(Vector3(r.x * 0.045, r.y * 0.04, r.z * 0.05) * k), Vector3(r.y, r.x, 0) * 0.09 * k)


## How near the camera is to something, 1 to 0.
func _near(at: Vector3, far := 14.0) -> float:
	return clampf(1.0 - cam.global_position.distance_to(at) / far, 0.0, 1.0) if cam != null else 0.0


func puff(at: Vector3, size := 1.4, a := 0.55, v := Vector3.ZERO, secs := 1.8, col := Color(0.55, 0.62, 0.74)) -> void:
	if _dust.size() > 46:
		return
	var n := VetKit.puff(self, at, size, Color(col, 0.0), _rng.randf() * TAU)
	_dust.append({"n": n, "v": v, "t": 0.0, "secs": secs * _rng.randf_range(0.8, 1.25), "size": size, "a": a, "c": col})


func flash(at: Vector3, k := 7.0, secs := 0.22, col := Color("ff9060")) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 7.0
	l.light_energy = k
	add_child(l)
	l.position = at
	_lamps.append({"n": l, "t": 0.0, "secs": secs, "k": k})


## One lump on its way. h: how high its middle is once it lies.
func bit(mesh: Mesh, mat: Material, at: Vector3, size: Vector3, v: Vector3, spin: Vector3, h: float, wait := 0.0, turn := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	add_child(n)
	n.transform = Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at)
	n.visible = wait <= 0.0
	_bits.append({"n": n, "v": v, "w": spin, "s": size, "h": h, "rest": false, "wait": wait})
	if _bits.size() > MOST:
		var o: Dictionary = _bits.pop_front()
		o.n.queue_free()


func clear() -> void:
	for b in _bits:
		b.n.queue_free()
	_bits.clear()


## A bolt has hit something hard.
func strike(at: Vector3, out: Vector3, what := "stone", power := 1.0) -> void:
	flash(at + out * 0.3, 8.0 * power)
	VetKit.sparks(self, at + out * 0.03, out + Vector3.UP * 0.2, int(60 * power), 6.0, 0.7)
	VetKit.sparks(self, at + out * 0.03, out, int(26 * power), 11.0, 0.35, Color("ff8a50"))
	if what != "none":
		var m := VetLobbyKit.scorch(self, at, out, _rng.randf_range(0.5, 0.8), 1.0)
		_marks.append({"n": m, "t": 0.0})
	if what in ["stone", "wood"]:
		var mat := VetLobbyKit.paint("pale" if what == "stone" else "wood")
		for i in int(9 * power):
			var k := _rng.randf_range(0.03, 0.12)
			var v := (out + _ball() * 0.8).normalized() * _rng.randf_range(1.5, 5.5) + Vector3.UP * 1.4
			bit(VetLobbyKit.lump(i), mat, at + out * 0.06 + _ball() * 0.1, Vector3(k, k * 0.7, k * 0.8), v, _ball() * 14.0, k * 0.28)
		for i in 4:
			puff(at + out * 0.2 + _ball() * 0.15, _rng.randf_range(0.8, 1.6), 0.6, out * _rng.randf_range(0.5, 1.8) + _ball() * 0.5, 1.5)
	Sfx.play_from("cover_smash" if what in ["stone", "wood"] else "hit_metal", self, at, 1.0, 0.08, 0.9)
	Sfx.play_from("ion_crackle", self, at, -14.0, 0.1, 1.4)
	shake = maxf(shake, 0.32 + 0.6 * _near(at) * power)


func _ball() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))


## One of the four pillars comes down: its courses one after another from the
## bite up, away from the rifle, and a wall of dust.
func pillar(at: Vector3, away: Vector3) -> void:
	var pale := VetLobbyKit.paint("pale")
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var p := VetLobbyKit.PILLAR
	for i in 8:
		var y := 1.1 + i * 0.405
		for s in 2:
			var side := Vector3((s - 0.5) * p * 0.5, 0, 0)
			var v := away * _rng.randf_range(0.3, 1.5) + Vector3((s - 0.5) * _rng.randf_range(0.4, 2.4), _rng.randf_range(-0.4, 0.2), _rng.randf_range(-0.6, 0.6))
			var sz := Vector3(p * 0.49, 0.385, p * _rng.randf_range(0.6, 0.98))
			bit(box, pale, at + side + Vector3(0, y, 0), sz, v, Vector3(_rng.randf_range(-2, 2), _rng.randf_range(-1, 1), _rng.randf_range(-3, 3)), 0.17, 0.0 if i < 3 else 0.045 * (i - 2))
	for i in 16:
		var k := _rng.randf_range(0.1, 0.3)
		bit(VetLobbyKit.lump(i), VetLobbyKit.paint("broken" if i % 2 else "pale"), at + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(1.0, 4.2), _rng.randf_range(-0.4, 0.4)), Vector3(k, k * 0.8, k), _ball() * 1.6 + away * 0.8, _ball() * 6.0, k * 0.3, _rng.randf() * 0.25)
	for i in 12:
		var a := TAU * i / 12.0
		puff(at + Vector3(sin(a) * 0.5, 0.4 + _rng.randf() * 0.8, cos(a) * 0.5), _rng.randf_range(2.0, 3.4), 0.5, Vector3(sin(a), 0.15, cos(a)) * _rng.randf_range(1.4, 3.0), 3.4)
	for i in 5:
		puff(at + Vector3(0, 4.6, 0) + _ball() * 0.4, 1.8, 0.45, Vector3.DOWN * 0.8 + _ball() * 0.5, 2.6)
	Sfx.play_from("bridge_fall", self, at, -3.0, 0.03, 1.25)
	Sfx.play_from("hull_quake", self, at, -8.0, 0.05, 1.3)
	shake = maxf(shake, 0.55 + 0.45 * _near(at))


## Something smaller goes to pieces.
func smash(at: Vector3, size: Vector3, yaw: float, mats: Array, many := 16) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in many:
		var o := b * Vector3(_rng.randf_range(-0.5, 0.5) * size.x, _rng.randf_range(0.2, 0.9) * size.y, _rng.randf_range(-0.5, 0.5) * size.z)
		var k := _rng.randf_range(0.1, 0.34)
		bit(VetLobbyKit.lump(i), mats[i % mats.size()], at + o, Vector3(k * 1.4, k * 0.6, k), o * Vector3(1.6, 0, 1.6) + Vector3(0, _rng.randf_range(1.0, 3.4), 0) + _ball(), _ball() * 9.0, k * 0.24)
	for i in 6:
		puff(at + Vector3(0, size.y * 0.5, 0) + _ball() * 0.5, _rng.randf_range(1.2, 2.2), 0.5, _ball() * 1.2, 2.2)
	Sfx.play_from("crate_land", self, at, 0.0, 0.05, 0.8)
	shake = maxf(shake, 0.4 + 0.4 * _near(at))


## The whole glass front, inwards. panes: what is hidden for it.
func glass(at: Vector3, half: float, high: float) -> void:
	for e in [[260, 0.05, 5.0, 1.5], [150, 0.085, 3.4, 1.7]]:
		var p := _shards(e, half, high)
		add_child(p)
		p.position = at + Vector3(0, high / 2.0, 0)
		p.finished.connect(p.queue_free)
		p.restart()
	flash(at + Vector3(0, 1.6, 0.4), 10.0, 0.35)
	for i in 3:
		Sfx.play_from("lamp_break", self, at + Vector3(i * 2.0 - 2.0, 1.5, 0), 6.0 - i, 0.12, [0.7, 0.9, 1.15][i])
	Sfx.play_from("cover_smash", self, at, 2.0, 0.05, 1.3)
	shake = 1.0


## e: [how many, how big, how fast, for how long].
static func _shards(e: Array, half: float, high: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = e[0]
	p.lifetime = e[3]
	p.one_shot = true
	p.explosiveness = 0.93
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-8, -6, -12), Vector3(16, 12, 18))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(half, high / 2.0, 0.05)
	m.direction = Vector3(0, 0.12, -1)
	m.spread = 38.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = e[2]
	m.gravity = Vector3(0, -9.8, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -500.0
	m.angular_velocity_max = 500.0
	m.particle_flag_rotate_y = true
	m.scale_min = 0.4
	m.scale_max = 1.6
	p.process_material = m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k: float = e[1]
	for v in [Vector3(-k, -k, 0), Vector3(k * 0.8, -k * 0.5, 0), Vector3(0.1 * k, k * 1.2, 0)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, VetFront.shard_mat())
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
