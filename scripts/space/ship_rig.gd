class_name ShipRig
extends Node3D
## One warship on the space battle map (v0.60). The node faces +Z and sits on
## the ship's place; `tilt` under it holds the model, so she can bank and
## list without turning the things pinned to her. Built on the cutscenes'
## ships (CineKit): real engines and running lights, plus a shield that
## ripples where she is hit, burns and embers on the plating, fires, and
## guns that sit on her hull.

const NOZZLE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Looking into an engine: a bright ring round the lip, the fire at the bottom
// of the bell, and swirls between them.
uniform vec4 col : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float power = 1.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// The fire sits deeper than the lip, so it slides as you move round.
	vec3 v = normalize(VIEW);
	vec2 deep = p + vec2(dot(v, normalize(TANGENT)), -dot(v, normalize(BINORMAL))) * 0.42;
	float d = length(p);
	float inside = smoothstep(1.0, 0.94, d);
	float a = atan(deep.y, deep.x);
	float r = length(deep);
	float swirl = 0.82 + 0.18 * sin(a * 9.0 + sin(r * 7.0 - TIME * 5.0 + seed) * 1.6 + TIME * 1.7);
	float fire = smoothstep(0.95, 0.1, r) * swirl;
	float heart = smoothstep(0.42, 0.0, r);
	float lip = smoothstep(0.8, 0.95, d) * 0.5;
	ALBEDO = (col.rgb * col.rgb * (fire * 0.6 + lip) + mix(col.rgb, vec3(1.0), 0.7) * heart * 0.6) * inside * power;
}
"

const SHIELD_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A shield bubble you only see where it is hit: a flash, and a ring that
// runs out over it from there.
uniform vec4 col : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec4 hits[6];
uniform float down = -1.0;   // seconds since it collapsed (-1 = it holds)
varying vec3 lp;

float hexes(vec2 p) {
	p.x *= 1.1547;
	p.y += mod(floor(p.x), 2.0) * 0.5;
	p = abs(fract(p) - 0.5);
	return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0);
}

void vertex() {
	lp = normalize(VERTEX);
}

void fragment() {
	float a = 0.0;
	for (int i = 0; i < 6; i++) {
		float age = hits[i].w;
		if (age < 0.0) { continue; }
		float d = distance(lp, hits[i].xyz);
		a += exp(-pow((d - age * 1.15) * 7.0, 2.0)) * exp(-age * 2.6) * 0.55;
		a += exp(-d * d * 22.0) * exp(-age * 4.5) * 1.3;
	}
	if (down >= 0.0) {
		float tear = fract(sin(dot(floor(lp * 9.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
		a += exp(-down * 2.2) * step(down * 0.8, tear) * (0.5 + 0.5 * sin(down * 60.0));
	}
	vec3 n = abs(lp);
	vec2 uv = n.y > n.x && n.y > n.z ? lp.xz : (n.x > n.z ? lp.zy : lp.xy);
	float cell = smoothstep(0.12, 0.0, hexes(uv * 9.0));
	ALBEDO = col.rgb * a * (0.45 + 0.9 * cell);
}
"

const BURN_SHADER := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
// A burn on the plating: soot with a hot heart that cools down.
uniform float now = 0.0;
varying float born;
varying float seed;
void vertex() {
	born = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = noise(p * 3.0 + seed * 17.0) * 0.6 + noise(p * 7.0 + seed * 5.0) * 0.4;
	float d = length(p) + (n - 0.5) * 0.7;
	float soot = smoothstep(0.95, 0.25, d);
	float age = now - born;
	float hot = smoothstep(0.42, 0.05, d) * (0.16 + 0.84 * exp(-age * 0.22)) * (0.85 + 0.15 * sin(now * 5.0 + seed * 40.0));
	ALBEDO = mix(vec3(0.02, 0.018, 0.016), mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.75, 0.35), hot), hot);
	ALPHA = max(soot * 0.82, hot);
}
"

const MAX_BURNS := 36
## Engines of the ships that have no model yet: x, y, how far aft, radius
## (ship lengths) and colour.
const STAND_IN_ENGINES := {
	"subjugator": [[0.0, 0.0, 0.475, 0.04, Color(0.86, 0.7, 1.0)], [-0.085, 0.0, 0.525, 0.024, Color(0.86, 0.7, 1.0)], [0.085, 0.0, 0.525, 0.024, Color(0.86, 0.7, 1.0)]],
	"hutt_cruiser": [[-0.1, 0.0, 0.47, 0.045, Color(1.0, 0.75, 0.5)], [0.1, 0.0, 0.47, 0.045, Color(1.0, 0.75, 0.5)]],
	"gunship": [[-0.12, 0.0, 0.5, 0.05, Color(1.0, 0.75, 0.5)], [0.12, 0.0, 0.5, 0.05, Color(1.0, 0.75, 0.5)]],
}

var kind := ""
var size := 1.0
var side := ""
var tilt: Node3D
var hull: Node3D            ## the ship and her engines (bow along the rig's +Z)
var model: Node             ## only her hull
var box := AABB()           ## the hull in the rig's space
var lamps: CineKit.Lamps
var fires: Array = []
var power := 1.0            ## engines, eased towards `want_power`
var want_power := 1.0
var _shield: MeshInstance3D
var _hits := PackedVector4Array()
var _hit_n := 0
var _shield_t := 0.0        ## seconds the bubble still has something to show
var _down := -1.0
var _burns: MultiMeshInstance3D
var _burn_n := 0
var _clock := 0.0
var _engine_on := true
var _jets: Array = []


static func make(ship_kind: String, length: float, ship_side: String) -> ShipRig:
	var r := ShipRig.new()
	r.kind = ship_kind
	r.size = length
	r.side = ship_side
	r._build()
	return r


func _build() -> void:
	tilt = Node3D.new()
	add_child(tilt)
	var shape: Node3D
	if HoloMap.SHIP_MODELS.has(kind):
		hull = CineKit.ship(kind, size)
		hull.rotation.y = PI
		tilt.add_child(hull)
		lamps = hull.get_node_or_null("lamps") as CineKit.Lamps
		if lamps:
			lamps.level = 0.75
		shape = hull.get_child(0)
		ShipSkin.dress(shape, kind, size)
		box = Models.bounds(shape, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	else:
		# A stand-in: its bow is along +Z already. Engines go on by hand.
		hull = Node3D.new()
		tilt.add_child(hull)
		shape = StandIns.build(kind, size)
		hull.add_child(shape)
		ShipSkin.dress(shape, kind, size)
		box = AABB(Vector3(-0.2, -0.12, -0.5) * size, Vector3(0.4, 0.26, 1.0) * size)
		for e in STAND_IN_ENGINES.get(kind, []):
			var en := CineKit.engine(Vector3(e[0], e[1], -float(e[2])) * size, float(e[3]) * size, e[4], randf() * 9.0)
			en.rotation.y = PI
			hull.add_child(en)
	model = shape
	if box.size == Vector3.ZERO:
		box = AABB(Vector3(-0.2, -0.08, -0.5) * size, Vector3(0.4, 0.16, 1.0) * size)
	# (Nothing sticks out further than her own length.)
	var cube := AABB(-Vector3.ONE * size * 0.62, Vector3.ONE * size * 1.24)
	box = box.intersection(cube)
	_hits.resize(6)
	for i in 6:
		_hits[i] = Vector4(0, 0, 0, -1)


# ---------------------------------------------------------------- places

## Baked points are in ship lengths: into the rig's own space.
func on_hull(p: Vector3) -> Vector3:
	return p * size


func to_world(local: Vector3) -> Vector3:
	return tilt.global_transform * local


## A point on the plating facing `from` (world space): [point, normal], world.
func hit_point(from: Vector3) -> Array:
	var dir := (tilt.global_transform.affine_inverse() * from).normalized()
	var p := ShipSkin.pick(kind, dir)
	return [to_world(on_hull(p[0])), (tilt.global_transform.basis * (p[1] as Vector3)).normalized()]


## The baked point (in ship lengths) nearest to a place in the world.
func near(at: Vector3) -> Array:
	var l := tilt.global_transform.affine_inverse() * at / size
	var best := []
	var bd := 1e9
	for p in ShipSkin.points(kind):
		var d := (p[0] as Vector3).distance_squared_to(l)
		if d < bd:
			bd = d
			best = p
	return best if not best.is_empty() else [l, l.normalized()]


## Where on her shield bubble a shot from `from` lands (world space).
func shield_point(from: Vector3, aim: Vector3) -> Vector3:
	var inv := tilt.global_transform.affine_inverse()
	var a := inv * from
	var c := box.get_center()
	var rad := _shield_radii()
	var d: Vector3 = ((a - c) / rad).normalized()
	# A little off the straight line, towards the spot she was aimed at.
	d = (d + ((inv * aim) - c) / rad * 0.6).normalized()
	return tilt.global_transform * (c + d * rad)


func _shield_radii() -> Vector3:
	return Vector3(maxf(box.size.x * 0.66, size * 0.16), maxf(box.size.y * 0.72, size * 0.12), box.size.z * 0.58)


# ---------------------------------------------------------------- shield

func shield_col() -> Color:
	return Color(0.35, 0.68, 1.0) if side == "republic" else Color(1.0, 0.48, 0.3) if side in ["cis", "pirate"] else Color(0.75, 0.45, 1.0)


func shield_hit(at: Vector3) -> void:
	_need_shield()
	var p: Vector3 = tilt.global_transform.affine_inverse() * at - box.get_center()
	p = (p / _shield_radii()).normalized()
	_hits[_hit_n % 6] = Vector4(p.x, p.y, p.z, 0.0)
	_hit_n += 1
	_shield_t = 1.8


## Her shields have just gone: the bubble tears open.
func shield_down() -> void:
	_need_shield()
	_down = 0.0
	_shield_t = 1.8


func _need_shield() -> void:
	if _shield != null:
		return
	_shield = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 40
	sm.rings = 20
	_shield.mesh = sm
	_shield.scale = _shield_radii()
	_shield.position = box.get_center()
	_shield.material_override = CineKit.shader_mat(SHIELD_SHADER, {"col": shield_col()})
	tilt.add_child(_shield)


# ---------------------------------------------------------------- damage

## A fresh burn on the plating (at a baked point).
func burn(p: Array, hot := true) -> void:
	if _burns == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = CineKit.quad()
		mm.instance_count = MAX_BURNS
		mm.visible_instance_count = 0
		_burns = MultiMeshInstance3D.new()
		_burns.multimesh = mm
		_burns.material_override = CineKit.shader_mat(BURN_SHADER, {"now": _clock})
		_burns.custom_aabb = box.grow(size * 0.2)
		tilt.add_child(_burns)
	var i := _burn_n % MAX_BURNS
	_burn_n += 1
	var n: Vector3 = p[1]
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var s := size * randf_range(0.035, 0.085)
	var b := Basis.looking_at(-n, up).rotated(n, randf() * TAU).scaled(Vector3.ONE * s)
	_burns.multimesh.set_instance_transform(i, Transform3D(b, on_hull(p[0]) + n * size * 0.004))
	_burns.multimesh.set_instance_custom_data(i, Color(_clock if hot else _clock - 60.0, randf(), 0, 0))
	_burns.multimesh.visible_instance_count = mini(_burn_n, MAX_BURNS)


func burns() -> int:
	return _burn_n


# ---------------------------------------------------------------- every frame

func engines(on: bool, thrust: float) -> void:
	_engine_on = on
	want_power = (0.35 + 0.95 * thrust) if on else 0.0


## (CineKit.throttle only finds a ship's first engine: Godot renames the rest.)
func _throttle(p: float) -> void:
	if _jets.is_empty():
		for e in hull.get_children():
			if e is Node3D and e != lamps and e != model:
				for part in e.get_children():
					var m := (part as MeshInstance3D).material_override as ShaderMaterial if part is MeshInstance3D else null
					if m == null:
						continue
					if m.shader == CineKit.shader(CineKit.DISC_SHADER):
						# The camera can sit right behind her here: a nozzle
						# with depth and colour instead of a white plate.
						m = CineKit.shader_mat(NOZZLE_SHADER, {"col": m.get_shader_parameter("col"), "seed": randf() * 9.0})
						(part as MeshInstance3D).material_override = m
					elif m.shader == CineKit.shader(CineKit.GLOW_SHADER):
						m.set_shader_parameter("core", 0.12)   # (or its white heart hides the nozzle)
					_jets.append(m)
	for m in _jets:
		m.set_shader_parameter("power", p * (0.6 if m.shader == CineKit.shader(CineKit.GLOW_SHADER) else 1.0))


func frame(t: float, dt: float) -> void:
	_clock = t
	if not is_equal_approx(power, want_power):
		power = move_toward(power, want_power, dt * 0.9)
		var p := power
		if not _engine_on and power > 0.02:
			p *= 1.0 if fposmod(sin(t * 41.0) * 951.3, 1.0) > 0.4 else 0.2   # dying: they stutter
		_throttle(p)
	if lamps:
		lamps.frame(t)
	if _burns:
		(_burns.material_override as ShaderMaterial).set_shader_parameter("now", t)
	if _shield and _shield_t > 0.0:
		_shield_t -= dt
		_shield.visible = _shield_t > 0.0
		if _shield.visible:
			for i in 6:
				if _hits[i].w >= 0.0:
					_hits[i].w += dt
			if _down >= 0.0:
				_down += dt
				if _down > 1.8:
					_down = -1.0
			var m := _shield.material_override as ShaderMaterial
			m.set_shader_parameter("hits", _hits)
			m.set_shader_parameter("down", _down)
