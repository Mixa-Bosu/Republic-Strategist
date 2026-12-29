class_name Clods
extends MultiMeshInstance3D
## Lumps of earth that something throws up. They fly, hit the ground, hop once
## or twice, lie there for a moment and are gone. One of these does it for a
## whole field: one draw, however many go off, and nothing is made while it runs.

const MOST := 320
const PULL := 11.0
const DEEP := 0.35                 # so much of a lump is in the ground when it lies there
const LIES := [0.7, 1.5]           # seconds
const GOES := 0.45                 # ... and as long till the last bit of it is gone

class One:
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var turn := Basis.IDENTITY
	var axis := Vector3.RIGHT
	var spin := 0.0
	var size := Vector3.ONE        # (all of them are one mesh: pressed out of shape no two are alike)
	var under := 0.0               # how high the ground is where it comes down (-INF: there is none)
	var falls := 0.0               # ... then it is gone after so many seconds
	var lies := -1.0               # seconds it has still to lie there; below 0: it flies
	var hops := 0

var floor_at: Callable             # (x, z) -> how high the ground is; not set: they fall, and are gone in the air
var _all: Array[One] = []
var _live: Array[int] = []
var _next := 0

static var _mesh: ArrayMesh
static var _mat: StandardMaterial3D


static func lump() -> ArrayMesh:
	if _mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		HeavyBolt._lump(st, Vector3.ZERO, 1.0, 0.85, Vector3.UP, Vector2(4, 0))
		_mesh = st.commit()
	return _mesh


static func paint() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.metallic_specular = 0.2
	return _mat


static func many(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = lump()
	mm.instance_count = n
	return mm


func _init() -> void:
	multimesh = many(MOST)
	material_override = paint()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 120, 400))
	for i in MOST:
		_all.append(One.new())
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	visible = false
	set_process(false)


## n of them from around `at`. speed: metres a second, straight up or so;
## wide: how far out they lean (radians); size: metres across, smallest and biggest.
func throw(at: Vector3, n: int, speed: Vector2, wide: float, size: Vector2, cols: Array) -> void:
	for i in n:
		var k := _next
		_next = (_next + 1) % MOST
		var o := _all[k]
		if not k in _live:
			_live.append(k)
		var a := randf() * TAU
		var lean := wide * sqrt(randf())
		var out := Vector3(cos(a), 0, sin(a))
		o.at = at + out * randf_range(0.0, 0.25)
		o.vel = (out * sin(lean) + Vector3.UP * cos(lean)) * randf_range(speed.x, speed.y)
		o.axis = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		o.spin = randf_range(3.0, 16.0)
		o.turn = Basis(o.axis, a)
		o.size = Vector3(randf_range(0.7, 1.25), randf_range(0.5, 1.0), randf_range(0.7, 1.4)) * lerpf(size.x, size.y, pow(randf(), 2.0)) * 0.5
		o.lies = -1.0
		o.hops = 0
		o.under = at.y if floor_at.is_valid() else -INF
		o.falls = randf_range(0.8, 1.2)
		_aim(o)
		multimesh.set_instance_color(k, cols[randi() % cols.size()])
	visible = true
	set_process(true)


## Where it will come down, and how high the ground is there.
func _aim(o: One) -> void:
	if not floor_at.is_valid():
		return
	for i in 2:
		var t := (o.vel.y + sqrt(maxf(0.0, o.vel.y * o.vel.y + 2.0 * PULL * (o.at.y - o.under)))) / PULL
		o.under = float(floor_at.call(o.at.x + o.vel.x * t, o.at.z + o.vel.z * t))


func _process(delta: float) -> void:
	for n in range(_live.size() - 1, -1, -1):
		var k := _live[n]
		var o := _all[k]
		var left := 1.0
		if o.lies < 0.0:
			o.vel.y -= PULL * delta
			o.at += o.vel * delta
			o.turn = o.turn.rotated(o.axis, o.spin * delta)
			if o.under == -INF:
				o.falls -= delta
				left = clampf(o.falls / GOES, 0.0, 1.0)
				if left <= 0.0:
					_live.remove_at(n)
			elif o.vel.y < 0.0 and o.at.y < o.under + o.size.y * (1.0 - DEEP):
				o.at.y = o.under + o.size.y * (1.0 - DEEP)
				if o.hops < 2 and o.vel.y < -1.6:
					o.hops += 1
					o.vel = Vector3(o.vel.x * 0.45, o.vel.y * -0.25, o.vel.z * 0.45)
					o.spin *= 0.6
					_aim(o)
				else:
					o.lies = randf_range(LIES[0], LIES[1]) + GOES
		else:
			o.lies -= delta
			left = clampf(o.lies / GOES, 0.0, 1.0)
			if left >= 1.0:
				continue                # (nothing moves)
			if o.lies <= 0.0:
				left = 0.0
				_live.remove_at(n)
		multimesh.set_instance_transform(k, Transform3D(o.turn.scaled_local(o.size * left), o.at - Vector3(0, o.size.y * (1.0 - left), 0)))
	if _live.is_empty():
		visible = false
		set_process(false)


func clear() -> void:
	for k in _live:
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_live.clear()
	visible = false
	set_process(false)
