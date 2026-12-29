class_name MireFog
extends MeshInstance3D
## The fog over a muddy field, and the guns behind it (Mimban): it lies on the
## ground and rolls, and every now and then a shell far off lights it orange.

const LOOKS := {
	# cold morning: grey going blue, with a pale light behind it
	"grey": {"shade": "6c7273", "bright": "b9bcb6"},
	# the smoke of a week's shelling in it: brown and amber
	"amber": {"shade": "6e6354", "bright": "cda878"},
	"night": {"shade": "2a333e", "bright": "50607a"},
	# a day when you can't see your own wire: higher than a man, and hardly a gap in it
	"thick": {"shade": "7c8181", "bright": "b4b7b2", "tall": 1.9, "smooth_part": 0.42, "air": 0.006},
	"thick_amber": {"shade": "7b6d5a", "bright": "c4a47c", "tall": 1.9, "smooth_part": 0.42, "air": 0.006},
}
const STEPS := [6, 9, 14]     # looks along the way for each Picture setting: it's all this costs
const FAR_FIRE := Color(1.0, 0.48, 0.16)
const SMOKE := preload("res://scripts/battle/mire_smoke.gdshader")

var mat := ShaderMaterial.new()
var quiet := false            # no guns
var _spots: Array = []        # [{at, age, long, power, col}]
var _next := 1.5
var _rng := RandomNumberGenerator.new()
var _half := Vector2(20, 12)
static var _noise_tex: NoiseTexture2D


func _init(look: String, sun_yaw: float, half: Vector2) -> void:
	name = "MireFog"
	_half = half
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shader = load("res://scripts/battle/mire_fog.gdshader")
	mat.render_priority = -105     # over the puddles, under the unseen ground's shade
	if _noise_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 4
		_noise_tex = NoiseTexture2D.new()
		_noise_tex.width = 256
		_noise_tex.height = 256
		_noise_tex.seamless = true
		_noise_tex.noise = n
	mat.set_shader_parameter("billows", _noise_tex)
	dress(look)
	_finely(Picture.level())
	var y := deg_to_rad(sun_yaw)
	mat.set_shader_parameter("sun_way", Vector3(sin(y), 0.3, cos(y)))
	material_override = mat


func dress(look: String) -> void:
	var l: Dictionary = LOOKS.get(look, LOOKS.grey)
	for k in ["shade", "bright"]:
		var c := Color(String(l[k]))
		mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	for k in ["thick", "tall", "smooth_part", "air"]:
		mat.set_shader_parameter(k, l.get(k))      # (null: the shader's own)


## What smoke and dust are made of while this lies on the field (BattleFx).
func smoke(tex: Texture2D, col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SMOKE
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	for k in ["shade", "bright", "sun_way", "thick", "tall", "near_clear"]:
		m.set_shader_parameter(k, mat.get_shader_parameter(k))
	return m


## A speck of that under the ground for the first few seconds, so that the first
## shot doesn't wait for its smoke.
func warm() -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.01
	p.mesh = q
	p.material_override = smoke(BattleFx.tex("smoke_a"), Color.BLACK)
	p.amount = 1
	p.gravity = Vector3.ZERO
	p.position = Vector3(0, -4, 0)
	add_child(p)
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_callback(p.queue_free)


## The fog between `eye` and p: its colour there, and how much of p is lost in
## it (as in mire_smoke.gdshader).
func veil(eye: Vector3, p: Vector3) -> Color:
	var tall := _own("tall", 1.5)
	var y0 := maxf(eye.y, 0.0)
	var y1 := maxf(p.y, 0.0)
	var low := tall * (exp(-y0 / tall) - exp(-y1 / tall)) / (y1 - y0) if absf(y1 - y0) > 0.02 else exp(-y0 / tall)
	var to := p - eye
	var toward := maxf(to.normalized().dot((mat.get_shader_parameter("sun_way") as Vector3).normalized()), 0.0)
	var c := (mat.get_shader_parameter("shade") as Vector3).lerp(mat.get_shader_parameter("bright"), 0.25 + 0.75 * pow(toward, 2.5))
	return Color(c.x, c.y, c.z, 1.0 - exp(-_own("thick", 0.19) * low * maxf(to.length() - _own("near_clear", 3.0) - 2.0, 0.0)))


func _own(k: String, shaders: float) -> float:
	var v = mat.get_shader_parameter(k)
	return shaders if v == null else float(v)


func _finely(level: int) -> void:
	if int(mat.get_shader_parameter("steps") if mat.get_shader_parameter("steps") != null else 0) != STEPS[level]:
		mat.set_shader_parameter("steps", STEPS[level])


## A shell goes off: the fog round it lights up and dies down.
func flash(at: Vector3, power := 1.0, seconds := 0.9, col := FAR_FIRE) -> void:
	_spots.append({"at": at, "age": 0.0, "long": seconds, "power": power, "col": col})
	if _spots.size() > 6:
		_spots.pop_front()


## Hold it at this brightness (for a picture).
func still(list: Array) -> void:
	quiet = true
	_spots = list
	set_process(false)
	_tell(func(s): return float(s.power))


func _process(delta: float) -> void:
	_finely(Picture.level())
	_next -= delta
	if _next <= 0.0 and not quiet:
		_next = _rng.randf_range(2.5, 9.0)
		var from := Vector3(_rng.randf_range(-_half.x, _half.x) * 1.6, 1.0, -_half.y - _rng.randf_range(14.0, 40.0))
		for i in _rng.randi_range(1, 3):
			get_tree().create_timer(i * _rng.randf_range(0.2, 0.7)).timeout.connect(func() -> void:
				if is_inside_tree():
					flash(from + Vector3(_rng.randf_range(-9, 9), 0, _rng.randf_range(-5, 5)), _rng.randf_range(0.5, 1.2), _rng.randf_range(0.5, 1.1)))
	for s in _spots:
		s.age += delta
	_spots = _spots.filter(func(s): return s.age < s.long)
	_tell(func(s): return float(s.power) * pow(1.0 - float(s.age) / float(s.long), 1.8) * (0.8 + 0.2 * sin(float(s.age) * 47.0)))


func _tell(how: Callable) -> void:
	var at := PackedVector4Array()
	var cols := PackedVector3Array()
	for i in 6:
		if i < _spots.size():
			var p: Vector3 = _spots[i].at
			at.append(Vector4(p.x, p.y, p.z, how.call(_spots[i])))
			var c: Color = _spots[i].col
			cols.append(Vector3(c.r, c.g, c.b))
		else:
			at.append(Vector4.ZERO)
			cols.append(Vector3.ZERO)
	mat.set_shader_parameter("flashes", mini(_spots.size(), 6))
	mat.set_shader_parameter("flash", at)
	mat.set_shader_parameter("flash_col", cols)
