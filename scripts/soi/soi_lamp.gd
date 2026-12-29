class_name SoiLamp
extends Node3D
## A search lamp that goes over the ground, for the parts where nobody may see
## you (like SoiWatch, and with the same words): it sweeps from one place to the
## next, stops where it catches somebody, goes after them, and gives the alarm
## if they don't get out of it.

signal noticed(who: SoiLamp, at: Vector3)
signal alarm(who: SoiLamp, at: Vector3)

const SWEEP := 3.0               ## metres a second over the ground
const AFTER := 3.4               ## and when it has somebody
const HAS_YOU := 0.95            ## seconds in it, standing, till it knows

var after := AFTER               ## how fast it goes after him

var seen := 0.0
var sweep := SWEEP               ## its own pace
var dull := 1.0                  ## how much longer it takes than HAS_YOU
var wide := 2.0                  ## metres, half of what it lights
var sees := Callable()           ## as SoiWatch's
var whom := Callable()
var spot := Vector3.ZERO         ## the middle of what it lights
var on := true
var _way: Array = []
var _i := 0
var _dir := 1
var _wait := 0.0
var _v := Vector3.ZERO
var _head: Node3D
var _beam: MeshInstance3D
var _light: SpotLight3D
var _had := false
var _blind := 0.0
var _col := Color("ffe9c4")


## Sits at its own position. points: where it goes on the ground, there and back.
func setup(points: Array, half := 2.0, housing := true) -> SoiLamp:
	_way = points
	wide = half
	spot = points[0]
	_head = Node3D.new()
	add_child(_head)
	if housing:
		var dark := Models.mat(Color("2a2d32"), 0.45, 0.7)
		for e in [[0.34, 0.27, 0.42, 0.0, dark], [0.36, 0.36, 0.07, 0.23, dark], [0.29, 0.29, 0.02, 0.255, Models.glow(Color("fff2d8"), 4.0)]]:
			var c := CylinderMesh.new()
			c.top_radius = e[0]
			c.bottom_radius = e[1]
			c.height = e[2]
			c.radial_segments = 22
			var m := MeshInstance3D.new()
			m.mesh = c
			m.material_override = e[4]
			m.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, e[3]))
			_head.add_child(m)
		var yoke := MeshInstance3D.new()
		yoke.mesh = ShipKit.box(Vector3(0.9, 0.08, 0.1))
		yoke.position = Vector3(0, -0.42, 0)
		yoke.material_override = dark
		add_child(yoke)
		for s in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			arm.mesh = ShipKit.box(Vector3(0.07, 0.5, 0.1))
			arm.position = Vector3(s * 0.42, -0.2, 0)
			arm.material_override = dark
			add_child(arm)
	var c := CylinderMesh.new()
	c.top_radius = 0.12
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 36
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	_beam = MeshInstance3D.new()
	_beam.mesh = c
	_beam.material_override = CineKit.shader_mat(SoiWatch.BEAM, {"col": Vector3(_col.r, _col.g, _col.b), "k": 0.055, "ends": 0.0})
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(_beam)
	_light = SpotLight3D.new()
	_light.rotation.y = PI
	_light.light_color = _col
	_light.light_energy = 9.0
	_light.spot_attenuation = 0.35
	_light.spot_angle_attenuation = 0.35
	_light.shadow_enabled = true
	_head.add_child(_light)
	_turn()
	return self


func tick(dt: float) -> void:
	if dt <= 0.0 or not on:
		return
	var who := {}
	_blind -= dt
	if whom.is_valid() and _blind <= 0.0:
		for w: Dictionary in whom.call():
			var d := Vector2(w.at.x - spot.x, w.at.z - spot.z).length()
			if d < wide * 1.08 and (not sees.is_valid() or bool(sees.call(global_position, w.at)) or w.has("head") and bool(sees.call(global_position, w.head))):
				who = w
	if not who.is_empty():
		var first := seen < 0.28
		seen = minf(1.0, seen + dt / (HAS_YOU * dull * (1.35 if who.get("low", false) else 1.0)))
		if first and seen >= 0.28:
			noticed.emit(self, who.at)
		if seen >= 1.0 and not _had:
			_had = true
			alarm.emit(self, who.at)
	else:
		seen = maxf(0.0, seen - dt * 0.42)
	# Where it goes: on along its way, or after whoever stands in it.
	var to: Vector3 = _way[_i]
	var most := sweep
	if not who.is_empty() and seen > 0.28:
		to = who.at
		most = after * sweep / SWEEP
	elif seen > 0.25:
		to = spot               # (it waits a moment where it saw something)
	elif _wait > 0.0:
		_wait -= dt
		to = spot
	var d := Vector3(to.x - spot.x, 0, to.z - spot.z)
	if d.length() < 0.25 and to == _way[_i]:
		_wait = 0.9
		if _way.size() > 1:
			if _i + _dir < 0 or _i + _dir >= _way.size():
				_dir = -_dir
			_i += _dir
	_v = _v.move_toward(d.limit_length(1.0) * most, 5.0 * dt)
	spot += _v * dt
	spot.y = to.y if to != spot else spot.y
	_turn()


## It has told the others, and goes on along its way: for so long it has no eye
## for anybody.
func lets_go(secs: float) -> void:
	seen = 0.0
	_had = false
	_wait = 0.0
	_blind = secs


func reset() -> void:
	seen = 0.0
	_had = false
	_i = 0
	_dir = 1
	_v = Vector3.ZERO
	spot = _way[0]
	_turn()


func _turn() -> void:
	var from := global_position if is_inside_tree() else position
	var d := Vector3(spot.x, 0.0, spot.z) - from
	var far := d.length()
	if far < 0.5:
		return
	# (+z of the head goes that way)
	var b := Basis.looking_at(-d / far, Vector3.UP)
	if is_inside_tree():
		_head.global_basis = b
	else:
		_head.basis = b
	var long := far + 1.2
	_beam.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled_local(Vector3(wide * long / far, long, wide * long / far)), Vector3(0, 0, long * 0.5 + 0.3))
	_light.spot_range = far + 7.0
	_light.spot_angle = rad_to_deg(atan(wide / far)) * 1.12
	var c := _col.lerp(Color("ffb43a"), smoothstep(0.12, 0.45, seen)).lerp(Color("ff3a24"), smoothstep(0.6, 1.0, seen))
	_light.light_color = c
	var m := _beam.material_override as ShaderMaterial
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("k", 0.055 + 0.05 * seen)
