class_name HeavyBolt
extends Node3D
## What a tank or a big gun fires: a short, fat bolt with a white-hot middle
## and a thick coloured skin round it, bits of it coming off behind. Blue is
## the Republic's, red the droids'. The flash at the barrel and the burst
## where it ends are made of the same stuff. (A rifle's bolt: BattleFx.bolt.)
##
##   make(red, thick)      one that somebody else moves; it flies towards its -z
##   shot(...)             one that flies by itself and bursts
##   muzzle(...), burst(...)
##   warm(camera)          before the first one, so that it doesn't stutter
##
## All of them share five meshes and a few materials. The bolt's mesh is one
## thick and 3.4 long, so its scale is its thickness in metres.

# (these go through the tone curve, which washes out what is bright: so they
# start out deeper than they end up)
const SKIN := [Color(0.0, 0.2, 1.0), Color(1.0, 0.03, 0.0)]
const DEEP := [Color(0.0, 0.035, 0.62), Color(0.5, 0.0, 0.0)]
const HEART := [Color(0.86, 0.96, 1.0), Color(1.0, 0.9, 0.74)]
const LIGHT := [Color("5aa8ff"), Color("ff5a38")]

const NOISE := "
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float lumps(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
"

## How far the look into the picture passes from the bolt's middle line, in
## half thicknesses, and where along it (0 nose, 1 tail). So it is the same
## fat thing from the side, from behind and from the front.
const INNER := "
varying vec3 here;
varying vec3 eye;
vec2 inner() {
	vec3 rd = normalize(here - eye);
	vec3 oa = eye - vec3(0.0, 0.0, -1.18);
	float bard = rd.z * 2.3;
	float h = clamp((oa.z * 2.3 - dot(rd, oa) * bard) / max(5.29 - bard * bard, 0.0001), 0.0, 1.0);
	float t = h * bard - dot(rd, oa);
	return vec2(length(oa + rd * t - vec3(0.0, 0.0, 2.3 * h)) * 2.0, h);
}
"

## (Bolt, flash and bits count as see-through, though they aren't: so they are
## drawn after the shade and the snowstorm SightView lays over a field, and
## shine through it.)
##
## The bolt. UV.x goes round it, UV.y from the nose to the tail; the bits
## behind it have UV2.x = 1 + their number.
const BODY := "
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec3 skin : source_color;
uniform vec3 deep : source_color;
uniform vec3 heart : source_color;
" + NOISE + INNER + "
varying float bit;
void vertex() {
	bit = UV2.x;
	float beat = floor(TIME * 30.0);
	if (bit > 0.5) {
		// Shed at the tail, and left behind as it shrinks.
		float k = fract(TIME * 5.3 + bit * 0.381);
		vec3 mid = vec3(UV2.y * cos(bit * 2.4), UV2.y * sin(bit * 2.4), 1.35);
		float left = (1.0 - k) * (0.75 + 0.5 * hash(vec2(bit, 3.0)));
		VERTEX = mid * vec3(1.0 + k * 0.7, 1.0 + k * 0.7, 1.0) + vec3(0.0, 0.0, k * 2.3) + (VERTEX - mid) * left;
	} else {
		float rough = lumps(vec2(VERTEX.x * 3.1 + VERTEX.y * 2.3 + beat * 1.7, VERTEX.y * 1.9 + UV.y * 5.0 - TIME * 11.0)) - 0.5;
		VERTEX.xy *= 1.0 + rough * mix(0.14, 0.5, UV.y);
		VERTEX.z += smoothstep(0.7, 1.0, UV.y) * (hash(vec2(beat, 1.0)) - 0.3) * 0.45;
	}
	here = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec2 at = inner();
	float rough = lumps(vec2(here.x * 3.3 + here.y * 2.1 + 9.0, here.z * 1.9 + here.y * 2.7 - TIME * 13.0)) - 0.5;
	float edge = mix(0.68, 0.36, smoothstep(0.45, 1.0, at.y)) + rough * 0.34;
	float far = at.x;
	if (bit > 0.5) {
		far = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		edge = 0.4;
	}
	float w = fwidth(far) + 0.03;
	float hot = 1.0 - smoothstep(edge - w, edge + w, far);
	float rim = smoothstep(edge + 0.2 - w, edge + 0.2 + w, far);
	float beat = 0.9 + 0.2 * hash(vec2(floor(TIME * 30.0), 7.0));
	ALBEDO = mix(mix(skin * 1.7, deep * 1.5, rim) * beat, heart * 3.2, hot);
	ALPHA = 1.0;
}
"

## The light right round it: tight, uneven, and gone after half its width.
const HALO := "
shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 skin : source_color;
uniform float much = 0.7;
" + NOISE + INNER + "
void vertex() {
	here = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec2 at = inner();
	float rough = lumps(vec2(here.x * 2.3 + here.y * 1.3 + 9.0, here.z * 1.7 + here.y * 1.9 - TIME * 12.0));
	float beat = 0.85 + 0.3 * hash(vec2(floor(TIME * 30.0), 2.0));
	float near = 1.0 - smoothstep(0.85, 1.72, at.x + (rough - 0.5) * 0.45);
	ALBEDO = skin * 1.5;
	ALPHA = clamp(near * near * much * beat, 0.0, 1.0);
}
"

## The flash and the burst: a torn lump of the same stuff that swells, rips
## open and is gone. how: age 0 to 1, how long it is drawn out along -z, and
## a number of its own.
const LUMP := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec3 skin : source_color;
uniform vec3 deep : source_color;
uniform vec3 heart : source_color;
instance uniform vec4 how = vec4(0.0, 1.0, 0.0, 0.0);
" + NOISE + "
varying vec3 at;
varying vec3 here;
varying vec3 eye;
float solid(vec3 p) {
	return (lumps(p.xy + p.z * 1.31) + lumps(p.yz * 1.07 + p.x * 0.83 + 17.0) + lumps(p.zx * 0.93 + p.y * 1.13 + 31.0)) / 3.0;
}
void vertex() {
	vec3 way = normalize(VERTEX);
	float k = how.x;
	float open = 1.0 - pow(1.0 - min(1.0, k * 1.5 + 0.3), 3.0);
	float arm = smoothstep(0.42, 0.68, solid(way * 2.4 + how.z * 7.7));
	float far = mix(0.34, 1.0, arm) * open;
	far *= 0.9 + 0.2 * solid(way * 7.0 + how.z + floor(TIME * 30.0));
	at = way * far;
	VERTEX = at;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	if (how.y > 1.0) {
		// (drawn out: narrow at the barrel, thick in the middle, torn in front)
		float fore = max(0.0, -way.z);
		VERTEX = vec3(at.xy * mix(0.62, 0.9, smoothstep(0.0, 0.5, fore)) / sqrt(how.y), at.z * mix(0.35, how.y, step(0.0, -way.z)));
	}
	here = VERTEX;
}
void fragment() {
	// How near the look into the picture comes to the middle of it.
	vec3 rd = normalize(here - eye);
	float len = max(0.02, (how.y - 1.0) * 0.8);
	vec3 oa = eye;
	float bard = -rd.z * len;
	float h = clamp((-oa.z * len - dot(rd, oa) * bard) / max(len * len - bard * bard, 0.0001), 0.0, 1.0);
	float off = length(oa + rd * (h * bard - dot(rd, oa)) + vec3(0.0, 0.0, len * h)) * (how.y > 1.0 ? 1.35 : 1.0) * (1.0 + 0.5 * h * step(1.01, how.y));
	float rough = solid(at * 3.7 + how.z * 3.0 + vec3(0.0, 0.0, how.x * 2.0)) - 0.5;
	float heat = 1.22 - off * 1.1 + rough * 1.25 - how.x * how.x * 1.55;
	if (heat < 0.0) discard;
	vec3 c = mix(deep * 1.6, skin * 1.8, smoothstep(0.0, 0.2, heat));
	ALBEDO = mix(c, heart * 3.4, smoothstep(0.42, 0.56, heat));
	ALPHA = 1.0;
}
"

static var _meshes := {}
static var _mats := {}
static var _warm := false

var red := false
var _lamp: OmniLight3D


# ---------------------------------------------------------------- the bolt

static func make(is_red: bool, thick := 0.4) -> HeavyBolt:
	var b := HeavyBolt.new()
	b.red = is_red
	b._part(_mesh("bolt"), _mat("body", is_red))
	b._part(_mesh("halo"), _mat("halo", is_red))
	b.scale = Vector3.ONE * thick
	return b


func _part(m: Mesh, mat: Material) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


## Put it there, on its way along `way`, `thick` metres thick.
func put(at: Vector3, way: Vector3, thick: float) -> void:
	look_at_from_position(at, at + way, Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
	scale = Vector3.ONE * thick
	if is_instance_valid(_lamp):
		_lamp.global_position = at


## It lights what it passes, with one of the lamps all of BattleFx share.
func carry_light(fx: BattleFx, reach := 7.0, energy := 3.0) -> void:
	if _lamp == null:
		_lamp = fx.lend(LIGHT[int(red)], energy, reach)
		if is_instance_valid(_lamp):
			_lamp.global_position = global_position


func drop_light() -> void:
	if is_instance_valid(_lamp):
		_lamp.visible = false
	_lamp = null


func _exit_tree() -> void:
	drop_light()


## One flies from `from` to `to` and bursts there. `what` it ends in: as in
## BattleFx.bolt ("air": in nothing). arc: how high it goes in between. lit: it
## lights what it passes. Returns its time in the air.
static func shot(fx: BattleFx, from: Vector3, to: Vector3, is_red: bool, what: String, thick := 0.36, time := -1.0, arc := 0.0, lit := true) -> float:
	var far := from.distance_to(to)
	if far < 0.05:
		return 0.0
	if time < 0.0:
		time = far / BattleFx.SPEED
	var b := make(is_red, thick)
	fx.add_child(b)
	if lit:
		b.carry_light(fx)
	var at := func(k: float) -> Vector3: return from.lerp(to, k) + Vector3(0, 4.0 * k * (1.0 - k) * arc, 0)
	var fly := func(k: float) -> void: b.put(at.call(k), at.call(k + 0.02) - at.call(k), thick * lerpf(0.75, 1.0, minf(1.0, k * 5.0)))
	fly.call(0.0)
	var tw := b.create_tween()
	tw.tween_method(fly, 0.0, 1.0, time)
	tw.tween_callback(func():
		b.queue_free()
		b.drop_light()
		if what == "air":
			return
		if BattleFx.HEARD.has(what):
			Sfx.play_from(BattleFx.HEARD[what][0], fx, to, fx.heard + float(BattleFx.HEARD[what][1]) + 4.0, 0.08, 1.0, fx.heard_most)
		burst(fx, to, (to - from).normalized(), what, is_red, thick * 2.4))
	return time


# ---------------------------------------------------------------- where it leaves, and where it ends

## The gun goes off at `at`, barrel along `way`.
static func muzzle(fx: BattleFx, at: Vector3, way: Vector3, is_red: bool, thick := 0.4) -> void:
	_lump_of(fx, at - way * thick * 0.4, way, is_red, thick * 2.6, 2.1, 0.17)
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized().rotated(way, randf() * TAU)
	for i in 3:
		_lump_of(fx, at, (side.rotated(way, TAU * i / 3.0 + randf_range(-0.4, 0.4)) + way * 0.35).normalized(), is_red, thick * randf_range(1.0, 1.4), 1.9, 0.12)
	_bits(fx, at + way * thick, way, 9, int(is_red), thick * 0.09, 13.0 * sqrt(thick / 0.4), 26.0, 0.3)
	fx.flash(at + way * thick * 2.0, LIGHT[int(is_red)], 9.0 * thick / 0.4, 5.0 + 8.0 * thick, 0.16)
	fx.puff(at + way * thick * 1.2, 4, Color(0.42, 0.42, 0.44, 0.5), thick * 2.2, 1.4, 0.9)


## size: 1 is some three metres wide. way: how it came. soot: the burn it leaves.
static func burst(fx: BattleFx, at: Vector3, way: Vector3, what: String, is_red: bool, size := 1.0, soot := true) -> void:
	var ground := what == "ground"
	var out := (Vector3.UP * 1.6 - way * 0.4).normalized() if ground else -way
	var slow := clampf(sqrt(size), 0.9, 2.0)          # (a big one burns longer)
	_lump_of(fx, at + out * 0.25 * size, out, is_red, 1.6 * size, 1.0, 0.36 * slow)
	_lump_of(fx, at, out, is_red, 1.15 * size, 1.8, 0.28 * slow)
	fx.flash(at + out * 0.6 * size, LIGHT[int(is_red)], 8.0 * size, 4.0 + 5.0 * size, 0.3 * slow)
	_bits(fx, at + out * 0.2 * size, out, 10 if what == "shield" else 26, int(is_red), 0.05 * size, 9.5 * sqrt(size), 62.0, 0.95)
	if what == "shield":
		return
	var solid := what in ["ground", "cover"]          # (on a man or a droid: less, or you can't see him for it)
	var dust := fx.dust.lightened(0.12) if solid else Color(0.2, 0.19, 0.19)
	fx.puff(at + out * 0.25 * size, 12 if solid else 5, Color(dust, 0.95 if solid else 0.6), 1.4 * size, 2.4 * sqrt(size), 1.7)
	fx.puff(at + out * 0.4 * size, 12 if solid else 5, Color(0.1, 0.1, 0.11, 1.0 if solid else 0.6), 1.25 * size, 3.0 * sqrt(size), 2.4)
	if ground:
		_bits(fx, at + Vector3(0, 0.1, 0), Vector3.UP, 18, -1, 0.045 * minf(size, 2.0), 7.5 * sqrt(size), 55.0, 1.1, fx.dust.darkened(0.3))
		if soot:
			fx.mark(at, Vector3.UP, 1.9 * size)
	elif what == "cover":
		_bits(fx, at + out * 0.1, out, 14, -1, 0.045 * minf(size, 2.0), 6.0 * sqrt(size), 60.0, 1.0, Color("6c6a66"))
		if soot:
			fx.mark(at - way * 0.05, -way, 0.8 * size)


static func _lump_of(fx: BattleFx, at: Vector3, way: Vector3, is_red: bool, size: float, drawn: float, time: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh("lump")
	m.material_override = _mat("lump", is_red)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = size * drawn
	fx.add_child(m)
	m.look_at_from_position(at, at + way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	m.scale = Vector3.ONE * size
	var own := randf() * 10.0
	var burn := func(k: float) -> void: m.set_instance_shader_parameter("how", Vector4(k, drawn, own, 0.0))
	burn.call(0.0)
	var tw := m.create_tween()
	tw.tween_method(burn, 0.0, 1.0, time)
	tw.tween_callback(m.queue_free)


## Drops of it that fly off, fall and go dark. (which: 0 blue, 1 red, -1
## crumbs of whatever it hit, `col`.)
static func _bits(fx: BattleFx, at: Vector3, way: Vector3, n: int, which: int, size: float, speed: float, spread: float, time: float, col := Color.WHITE) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _mesh("bit" if which >= 0 else "crumb")
	p.material_override = _mat("bit" if which >= 0 else "crumb", false)
	p.particle_flag_align_y = which >= 0
	p.particle_flag_rotate_y = which < 0
	p.angular_velocity_max = 500.0 if which < 0 else 0.0
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = time
	p.lifetime_randomness = 0.45
	p.direction = way
	p.spread = spread
	p.gravity = Vector3(0, -9.8 * maxf(1.0, speed / 9.0), 0)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size * 1.5
	p.scale_amount_curve = _shrink()
	if which >= 0:
		p.color_ramp = _cooling(which == 1)
	else:
		p.color = col
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	fx.add_child(p)
	p.emitting = true
	fx._later(p, time + 0.2)


## Everything once, too small to see, before `cam`: what a first shot would
## otherwise have to wait for. It takes itself away.
static func warm(cam: Camera3D) -> void:
	if _warm or cam == null or DisplayServer.get_name() == "headless":
		return
	_warm = true
	var all := Node3D.new()
	cam.add_child(all)
	all.position = Vector3(0, 0, -maxf(1.0, cam.near * 4.0))
	for is_red in [false, true]:
		for e in [["bolt", "body"], ["halo", "halo"], ["lump", "lump"], ["bit", "bit"], ["crumb", "crumb"]]:
			var m := MeshInstance3D.new()
			m.mesh = _mesh(e[0])
			m.material_override = _mat(e[1], is_red)
			m.scale = Vector3.ONE * 0.0004
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			all.add_child(m)
	var tw := all.create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(all.queue_free)


## The same for ShaderWarm: [material, in many small copies, throws a shadow].
static func looks() -> Array:
	return [_mat("body", true), _mat("halo", true), _mat("lump", true), [_mat("bit", true), true, false], [_mat("crumb", true), true, false]]


# ---------------------------------------------------------------- what it is made of

static func _mat(what: String, is_red: bool) -> Material:
	var i := int(is_red)
	var key := "%s%d" % [what, i]
	if not _mats.has(key):
		var all := {"skin": SKIN[i], "deep": DEEP[i], "heart": HEART[i]}
		match what:
			"body":
				_mats[key] = CineKit.shader_mat(BODY, all)
			"halo":
				_mats[key] = CineKit.shader_mat(HALO, {"skin": SKIN[i]})
			"lump":
				_mats[key] = CineKit.shader_mat(LUMP, all)
			_:
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if what == "bit" else BaseMaterial3D.SHADING_MODE_PER_PIXEL
				m.vertex_color_use_as_albedo = true
				m.disable_fog = what == "bit"
				if what == "bit":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
				_mats[key] = m
	return _mats[key]


static func _shrink() -> Curve:
	if not _mats.has("shrink"):
		var c := Curve.new()
		c.add_point(Vector2(0, 1))
		c.add_point(Vector2(0.6, 0.85))
		c.add_point(Vector2(1, 0.1))
		_mats["shrink"] = c
	return _mats["shrink"]


static func _cooling(is_red: bool) -> Gradient:
	var key := "cooling%d" % int(is_red)
	if not _mats.has(key):
		var g := Gradient.new()
		g.set_color(0, HEART[int(is_red)])
		g.set_color(1, Color(DEEP[int(is_red)], 1.0))
		g.add_point(0.34, HEART[int(is_red)])
		g.add_point(0.5, Color(SKIN[int(is_red)] * 1.6, 1.0))
		_mats[key] = g
	return _mats[key]


static func _mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		match name:
			"bolt":
				# Blunt in front, thick to past its middle, then a stub of a tail.
				_meshes[name] = _turned([[0.0, -1.62], [0.27, -1.6], [0.42, -1.48], [0.5, -1.2], [0.5, -0.3], [0.47, 0.4], [0.39, 1.0], [0.26, 1.45], [0.12, 1.7], [0.0, 1.78]], 14, 7)
			"halo":
				_meshes[name] = _turned([[0.0, -2.05], [0.4, -1.95], [0.72, -1.6], [0.88, -1.0], [0.9, -0.2], [0.82, 0.6], [0.62, 1.4], [0.36, 2.0], [0.0, 2.3]], 16, 0)
			"lump":
				var ball := SphereMesh.new()
				ball.radius = 1.0
				ball.height = 2.0
				ball.radial_segments = 40
				ball.rings = 24
				_meshes[name] = ball
			"bit", "crumb":
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				_lump(st, Vector3.ZERO, 0.4 if name == "bit" else 1.0, 2.2 if name == "bit" else 0.8, Vector3.UP, Vector2.ZERO)
				_meshes[name] = st.commit()
	return _meshes[name]


## Turned round the z axis from [[how far out, z]…], and `bits` lumps behind.
static func _turned(line: Array, sides: int, bits: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0: float = line[0][1]
	var z1: float = line[-1][1]
	var norm := []
	for i in line.size():
		var a: Array = line[maxi(0, i - 1)]
		var b: Array = line[mini(line.size() - 1, i + 1)]
		norm.append(Vector2(b[1] - a[1], -(b[0] - a[0])).normalized() if i > 0 and i < line.size() - 1 else Vector2(0, -1.0 if i == 0 else 1.0))
	for i in line.size():
		for j in sides + 1:
			var a := TAU * j / sides
			var way := Vector3(cos(a), sin(a), 0)
			st.set_normal((way * norm[i].x + Vector3(0, 0, norm[i].y)).normalized())
			st.set_uv(Vector2(float(j) / sides, (line[i][1] - z0) / (z1 - z0)))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(way * line[i][0] + Vector3(0, 0, line[i][1]))
	for i in line.size() - 1:
		for j in sides:
			var p := i * (sides + 1) + j
			for q in [p, p + sides + 1, p + 1, p + 1, p + sides + 1, p + sides + 2]:
				st.add_index(q)
	if bits > 0:
		var solid := SurfaceTool.new()
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in bits:
			var out := 0.1 + 0.16 * fposmod(i * 0.618, 1.0)
			var a := (i + 1) * 2.4
			_lump(solid, Vector3(out * cos(a), out * sin(a), 1.35), 0.17, 0.42, Vector3.BACK, Vector2(i + 1, out))
		# (one surface: one draw)
		var more := solid.commit_to_arrays()
		var first := line.size() * (sides + 1)
		for k in (more[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			st.set_normal(more[Mesh.ARRAY_NORMAL][k])
			st.set_uv(Vector2(0, 0.9))
			st.set_uv2(more[Mesh.ARRAY_TEX_UV2][k])
			st.add_vertex(more[Mesh.ARRAY_VERTEX][k])
			st.add_index(first + k)
	return st.commit()


## A lump, not two sides of it alike: `wide` to each side, `long` along `way`.
static func _lump(st: SurfaceTool, at: Vector3, wide: float, long: float, way: Vector3, tag: Vector2) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7 + int(tag.x)
	var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	var rings := []
	for e in [[0.0, -1.0], [0.72, -0.5], [1.0, 0.15], [0.6, 0.7], [0.0, 1.0]]:
		var ring := []
		for i in 6:
			ring.append(x.rotated(way, TAU * i / 6.0) * wide * e[0] * r.randf_range(0.72, 1.25) + way * long * (e[1] + r.randf_range(-0.1, 0.1) * e[0]))
		rings.append(ring)
	for k in 4:
		for i in 6:
			var a: Vector3 = rings[k][i]
			var b: Vector3 = rings[k][(i + 1) % 6]
			var c: Vector3 = rings[k + 1][(i + 1) % 6]
			var d: Vector3 = rings[k + 1][i]
			for p: Vector3 in ([a, d, c] if k == 0 else []) + ([a, d, b] if k == 3 else []) + ([a, c, b, a, d, c] if k in [1, 2] else []):
				st.set_color(Color.WHITE)
				st.set_normal((p - way * p.dot(way) * (0.0 if absf(p.dot(way)) > long * 0.9 else 0.7)).normalized())
				st.set_uv2(tag)
				st.add_vertex(at + p)
