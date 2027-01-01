extends Node3D
## They have the doors open above, and now they want the lift: droids on its
## roof, cutting themselves a hatch of their own. From inside: a line that
## glows its way round four corners, a shower of sparks, drops of roof that fall
## and burn out on the floor, and boots. How far the line has got is how long
## you have.
##
##   roof = Roof.new(); add_child(roof)
##   roof.begin(120.0)      this many seconds for the whole way round
##   roof.left()            seconds till they're through (the clock on the glass)
##   roof.step(delta)       every frame
##
## They never get through while the scene needs you: the last of the way they
## go slower and slower (`creep`).

const Kit := preload("res://scripts/veteran/vet_lift_kit.gd")
const MID := Vector3(0.0, 2.542, -0.905)          # between the lamp in the roof and the doors
const HALF := Vector2(0.50, 0.150)
const LINE := "shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap;
uniform float far = 0.0; uniform float all = 1.0; uniform float power = 1.0;
void fragment() {
	float at = UV.x;
	float wob = texture(grime, vec2(at * 0.9, 0.3)).r - 0.45;
	float y = (UV.y - 0.5) * 0.20 + wob * 0.012;
	float behind = far - at;
	float cut = step(0.0, behind);
	float hot = exp(-max(behind, 0.0) * 5.0);
	float warm = exp(-max(behind, 0.0) * 1.1);
	float slit = smoothstep(0.0075, 0.0030, abs(y)) * cut;
	float halo = smoothstep(0.085, 0.0, abs(y));
	float ahead = smoothstep(-0.09, 0.0, behind);
	vec3 c = mix(vec3(0.75, 0.09, 0.01), vec3(1.0, 0.42, 0.08), warm) * (0.8 + 1.4 * warm);
	c = mix(c, vec3(1.0, 0.92, 0.75) * 4.5, hot);
	vec3 glow = vec3(1.0, 0.26, 0.05) * halo * halo * (0.10 * cut + 0.85 * warm * cut + 1.5 * hot) * ahead;
	float soot = halo * 0.75 * cut;
	ALBEDO = (c * slit + glow) * power;
	ALPHA = clamp(slit + soot + halo * hot * ahead, 0.0, 1.0);
}"

var on := false
var _t := 0.0
var _secs := 1.0
var _now := 0.0
var _all := 0.0
var _line: MeshInstance3D
var _mat: ShaderMaterial
var _jet: GPUParticles3D
var _drops: GPUParticles3D
var _star: MeshInstance3D
var _lamp: OmniLight3D
var _noise: VetTorch
var _head: Node3D
var _boots := 3.0


## How far along something is that mustn't get there yet: at its own speed for
## three quarters of the way, then slower and slower.
static func creep(u: float) -> float:
	return u if u < 0.72 else 0.72 + 0.23 * (1.0 - exp((0.72 - u) / 0.23))


func _init() -> void:
	name = "Roof"
	_all = (HALF.x + HALF.y) * 4.0


func _corner(i: int) -> Vector3:
	var c: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][i % 4]
	return MID + Vector3(c.x * HALF.x, 0, c.y * HALF.y)


## The place on the way round, and which way it goes there.
func _on(far: float) -> Vector3:
	far = clampf(far, 0.0, _all - 0.0001)
	for i in 4:
		var a := _corner(i)
		var b := _corner(i + 1)
		var long := a.distance_to(b)
		if far <= long:
			return a.lerp(b, far / long)
		far -= long
	return _corner(0)


## gone: how many of those seconds they have been at it already.
func begin(secs: float, gone := 0.0) -> void:
	if on:
		return
	on = true
	_t = gone
	_secs = maxf(secs, 5.0)
	_mat = CineKit.shader_mat(LINE, {"grime": load(VetKit.GRIME), "all": _all}) as ShaderMaterial
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for i in 4:
		var a := _corner(i)
		var b := _corner(i + 1)
		var way := (b - a).normalized()
		var out := way.cross(Vector3.UP) * 0.10
		var long := a.distance_to(b)
		var v := [a - out, a + out, b + out, b - out]
		var uv := [Vector2(far, 0), Vector2(far, 1), Vector2(far + long, 1), Vector2(far + long, 0)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.add_vertex(v[k])
		far += long
	_line = MeshInstance3D.new()
	_line.mesh = st.commit()
	_line.material_override = _mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_head = Node3D.new()
	add_child(_head)
	_jet = VetKit.spark_jet(_head, Vector3.ZERO, Vector3.DOWN, 64, 1.5, 0.62, Color("ffc98a"))
	(_jet.process_material as ParticleProcessMaterial).spread = 48.0
	_drops = _dripping()
	_star = VetKit.star(_head, Vector3(0, -0.02, 0), 0.34, Color("ffd9a8"), false)
	_lamp = ShipKit.lamp(_head, Vector3(0, -0.14, 0.05), Color("ffb469"), 0.0, 2.9, false)
	# (loud when it starts, they stop and look up; then under what they say)
	_noise = VetTorch.new("torch_above", _head, -11.0, 7.0, true)
	if gone <= 0.0:
		Sfx.play_from("torch_strike", self, MID, 0.0, 0.04, 1.22, -6.0)
	step(0.0)


## What melts out of the line falls as drops, bigger and slower than the sparks.
func _dripping() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 9
	p.lifetime = 1.5
	p.local_coords = false
	p.randomness = 0.7
	p.visibility_aabb = AABB(Vector3.ONE * -4, Vector3.ONE * 8)
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.DOWN
	m.spread = 8.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.35
	m.gravity = Vector3(0, -7.0, 0)
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED
	p.process_material = m
	var b := SphereMesh.new()
	b.radius = 0.008
	b.height = 0.024
	b.radial_segments = 6
	b.rings = 3
	b.material = VetKit.lit(Color("ff8a3a"), 5.0)
	p.draw_pass_1 = b
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(p)
	return p


func done() -> float:
	return creep(_t / _secs) if on else 0.0


## Seconds left on the clock: what the line still has to go, at their speed.
func left() -> float:
	return _secs * (1.0 - done())


func step(delta: float) -> void:
	if not on or _head == null:
		return
	_t += delta
	_now += delta
	if _noise != null:
		_noise.tick(delta)
		if done() > 0.90 and _noise.base < -7.0:
			_noise.base = -7.0               # (nearly through)
	var far := _all * done()
	_mat.set_shader_parameter("far", far)
	var spit := 0.72 + 0.28 * sin(_now * 57.0) * sin(_now * 33.0 + 1.0)
	_mat.set_shader_parameter("power", 0.85 + 0.3 * spit)
	_head.position = _on(far) + Vector3(0, -0.012, 0)
	((_star.material_override) as ShaderMaterial).set_shader_parameter("power", 0.5 * spit)
	_lamp.light_energy = 1.7 * spit * minf(1.0, _t * 1.5)
	# Somebody walks about up there.
	_boots -= delta
	if _boots <= 0.0:
		_boots = randf_range(2.6, 6.5)
		var at := Vector3(randf_range(-0.8, 0.8), 2.75, randf_range(-0.6, 0.7))
		for i in randi_range(1, 3):
			get_tree().create_timer(0.42 * i, true, false, false).timeout.connect(func():
				if is_inside_tree():
					Sfx.play_from("step_b1", self, at + Vector3(0.25 * i, 0, 0), -4.0, 0.06, 0.8))


## The torch stops (they're through, or the scene is over).
func stop() -> void:
	if not on or _head == null:
		return
	_jet.emitting = false
	_drops.emitting = false
	_star.visible = false
	_lamp.visible = false
	if _noise != null:
		_noise.stop(0.2)
		_noise = null
	on = false
