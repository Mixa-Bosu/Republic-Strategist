class_name RunPool
extends Node3D
## The water that stands in the low part of the mine, up to a man's knees. It
## knows how deep it is anywhere, and rings run over it from whatever moves:
## your legs, a droid's, a drop from the roof. A ring that gets to somebody who
## stands still in it breaks round his legs, and that is how one finds him.
##
##   var p := RunPool.in_(mine, "w", -4.90)
##   p.ring(at, 0.6)        p.splash(at, 1.0)        p.legs = [Vector3, ...]

const MOST := 24                 # rings at a time (run_water.gdshader)
const CELL := 0.425              # metres
const FAST := 1.15               # metres a second, a ring
const LASTS := 4.2               # seconds

var level := 0.0
var land: RunMine
var legs: Array = []             ## who stands in it and isn't you: where
var mat: ShaderMaterial
var drops: Array = []            ## where it drips, and when next: [at, seconds]
var _has := {}                   # its tiles
var _rings: Array = []           # [from, seconds, how strong, is it one that broke off another]
var _rng := RandomNumberGenerator.new()


## All tiles of the plan with that letter, up to so high.
static func in_(l: RunMine, letter: String, high: float) -> RunPool:
	var p := RunPool.new()
	p.name = "Pool"
	p.land = l
	p.level = high
	for c in l.tiles(letter):
		p._has[c] = true
	l.add_child(p)
	p._made()
	return p


func _made() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://scripts/ridge/run/run_water.gdshader")
	var cells := {}
	for c: Vector2i in _has:
		var m := land.dug.mid(c)
		for i in range(-3, 3):
			for j in range(-3, 3):
				cells[Vector2i(roundi(m.x / CELL) + i, roundi(m.y / CELL) + j)] = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in cells:
		for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
			var p := Vector2(c + e) * CELL
			st.set_color(Color(clampf(level - land.deck(p.x, p.y), 0.0, 1.0), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0, p.y))
	st.index()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.position.y = level
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_shows()


## How deep somebody stands in it there, metres.
func deep(p: Vector3) -> float:
	return maxf(0.0, level - land.deck(p.x, p.z)) if _has.has(land.dug.tile(p.x, p.z)) else 0.0


func ring(at: Vector3, k: float) -> void:
	_new_ring(Vector2(at.x, at.z), k, false)


func _new_ring(at: Vector2, k: float, broken: bool) -> void:
	if _rings.size() >= MOST:
		_rings.pop_front()
	_rings.append([at, 0.0, k, broken])


## Something goes into it, or through it: drops fly up.
func splash(at: Vector3, k := 1.0) -> void:
	ring(at, 0.55 * k)
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.008
	s.height = 0.020
	s.radial_segments = 6
	s.rings = 3
	s.material = drop_mat()
	p.mesh = s
	p.amount = int(10 + 18 * k)
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1 + 1.5 * k
	p.gravity = Vector3(0, -9.0, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.10
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(at.x, level + 0.01, at.z)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static var _drop: StandardMaterial3D

static func drop_mat() -> StandardMaterial3D:
	if _drop == null:
		_drop = StandardMaterial3D.new()
		_drop.albedo_color = Color(0.42, 0.46, 0.50)
		_drop.roughness = 0.08
		_drop.metallic_specular = 0.9
		_drop.emission_enabled = true
		_drop.emission = Color(0.05, 0.06, 0.07)
	return _drop


func tick(dt: float) -> void:
	for d: Array in drops:
		d[1] = float(d[1]) - dt
		if float(d[1]) <= 0.0:
			d[1] = _rng.randf_range(1.6, 6.5)
			ring(d[0], _rng.randf_range(0.10, 0.18))
	for r: Array in _rings.duplicate():
		var was := float(r[1]) * FAST
		r[1] = float(r[1]) + dt
		if float(r[1]) > LASTS:
			_rings.erase(r)
			continue
		var out := float(r[1]) * FAST
		if r[3]:
			continue
		# it gets to somebody's legs, and breaks there
		for p: Vector3 in legs:
			var far := (r[0] as Vector2).distance_to(Vector2(p.x, p.z))
			if far > 0.6 and was < far and out >= far:
				_new_ring(Vector2(p.x, p.z), clampf(float(r[2]) * 0.9, 0.10, 0.5) * _left(float(r[1])) + 0.10, true)
	_shows()


static func _left(age: float) -> float:
	return pow(clampf(1.0 - age / LASTS, 0.0, 1.0), 1.4)


func _shows() -> void:
	var out := PackedVector4Array()
	for i in MOST:
		if i < _rings.size():
			var r: Array = _rings[i]
			out.append(Vector4((r[0] as Vector2).x, (r[0] as Vector2).y, float(r[1]) * FAST, float(r[2]) * _left(float(r[1]))))
		else:
			out.append(Vector4.ZERO)
	mat.set_shader_parameter("rings", out)
	var s := PackedVector4Array()
	for i in 6:
		s.append(Vector4((legs[i] as Vector3).x, (legs[i] as Vector3).z, 1.0, 0.0) if i < legs.size() else Vector4.ZERO)
	mat.set_shader_parameter("stands", s)
