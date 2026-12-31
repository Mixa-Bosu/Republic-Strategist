class_name VetFlatRoom
extends RefCounted
## What Ferris Odom's flat is made of, and what he has in it. A customs
## officer's flat forty floors up in Chaleydonia: ribs that run up one wall,
## over the ceiling and down the other, light that comes from behind an edge,
## plates with round corners, the planet's own crystal let into the walls. It
## was a good flat thirty years ago. Half of the lights are dead, a panel is
## off and nobody has come for it, and everything he owns has been mended.
##
## Where things stand is in VetFlatKit, which calls this. What moves is given
## back in `out`: "good" (the good chair), "table", "chrono" (see chrono_at),
## "holo" (his wife, turning), "helper" (VetFlatHelper), "coves" (the strips of
## light), "tea" (the jet out of the tea machine).

const S := preload("res://scripts/veteran/vet_flat_shapes.gd")
const W := 7.0
const D := 6.0
const H := 2.75
const R := 0.42                       ## the round between wall and ceiling
const RIBS := [-2.45, -0.55, 1.35]

const PLAST := "a08c6e"               ## the wall plates ...
const WALL := "75654f"                ## ... and what is behind them
const RIB := "80684a"
const BRONZE := "8a683a"
const DARK := "2a2622"
const LOW := "6f6758"                  ## the ribbing along the foot of it
const CREAM := "b3a68a"
const TEAL := "3f6260"
const RUST := "84452c"
const LEATHER := "1e2b29"

## The round over the walls: lit from below by the strip behind the edge.
static var _cove_code := ""


static func paint(col: String, size := 2.2, dirt := 0.55, rough := 0.62, metal := 0.05, foot := 0.12) -> ShaderMaterial:
	return VetKit.worn(Color(col), size, dirt, rough, metal, foot)


static func steel(col := "6d6a62", size := 1.4) -> ShaderMaterial:
	return VetKit.worn(Color(col), size, 0.6, 0.42, 0.55, 0.1)


static func bronze() -> ShaderMaterial:
	return VetKit.worn(Color(BRONZE), 1.3, 0.55, 0.36, 0.65, 0.0)


static func _cove_mat(power: float) -> ShaderMaterial:
	if _cove_code == "":
		_cove_code = VetKit.WORN.replace("uniform float base = 0.0;", "uniform float base = 0.0; uniform vec3 glow = vec3(1.0, 0.72, 0.42); uniform float power = 0.0; uniform float from = 2.33;") \
			.replace("ROUGHNESS =", "float up = clamp((wp.y - from) / 0.42, 0.0, 1.0); EMISSION = glow * power * (0.10 + 0.90 * pow(1.0 - up, 2.2)) * clamp(k, 0.4, 1.3) * smoothstep(-0.02, 0.0, wp.y - from + 0.02); ROUGHNESS =")
	return CineKit.shader_mat(_cove_code, {"col": Vector3(0.52, 0.44, 0.33), "size": 5.0, "dirt": 0.25, "rough": 0.8, "metal": 0.0, "foot": 0.0, "power": power, "grime": load(VetKit.GRIME)})


# ================================================================ walls, floor, ceiling

static func shell(p: Node3D, rng: RandomNumberGenerator, out: Dictionary, shot: bool) -> void:
	var wall := paint(WALL, 5.0, 0.28, 0.75)
	var plast := paint(PLAST, 4.0, 0.22, 0.5)
	var rib := paint(RIB, 3.0, 0.28, 0.45, 0.15)
	var dark := paint(DARK, 2.0, 0.6, 0.6, 0.1)
	var trim := bronze()
	_floor(p, rng)
	# ---- the ceiling, and what holds the wall plates
	VetKit.box(p, Vector3(W, 0.1, D + 0.3), Vector3(0, H + 0.05, 0), paint("85765f", 6.0, 0.22, 0.85))
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.12, H, D + 0.3), Vector3(s * (W / 2 + 0.06), H / 2, 0), wall)
	var l := VetFlatKit.DOOR.x - 0.57       # (its ends stay inside the posts of the door)
	var r := VetFlatKit.DOOR.x + 0.57
	for e in [[-W / 2, l], [r, W / 2]]:
		VetKit.box(p, Vector3(e[1] - e[0], H, 0.12), Vector3((e[0] + e[1]) / 2, H / 2, D / 2 + 0.06), wall)
	VetKit.box(p, Vector3(1.14, H - 2.16, 0.12), Vector3(VetFlatKit.DOOR.x, 2.16 + (H - 2.16) / 2, D / 2 + 0.06), wall)
	# ---- the round over the walls, in pieces; not every strip is still alive
	out["coves"] = []
	var zs := [-2.92, RIBS[0], RIBS[1], RIBS[2], 3.0]
	var alive := {-1.0: [1.0, 0.0, 1.0, 0.75], 1.0: [0.9, 1.0, 0.25, 1.0]}
	for s in [-1.0, 1.0]:
		for i in 4:
			_cove(p, Vector3(s * W / 2, H, zs[i]), Vector3(s * W / 2, H, zs[i + 1]), Vector3(-s, 0, 0), alive[s][i], shot, out)
	_cove(p, Vector3(-W / 2, H, D / 2), Vector3(0.0, H, D / 2), Vector3(0, 0, -1), 0.0, shot, out)
	_cove(p, Vector3(0.0, H, D / 2), Vector3(W / 2, H, D / 2), Vector3(0, 0, -1), 1.0, shot, out)
	# ---- the ribs: up, over and down again
	for z in RIBS:
		var line: Array = [Vector3(-W / 2, 0.0, z), Vector3(-W / 2, 1.0, z)]
		for i in 9:
			var a := PI * 0.5 * i / 8.0
			line.append(Vector3(-W / 2 + R - cos(a) * R, H - R + sin(a) * R, z))
		for i in range(8, -1, -1):
			var a := PI * 0.5 * i / 8.0
			line.append(Vector3(W / 2 - R + cos(a) * R, H - R + sin(a) * R, z))
		line.append_array([Vector3(W / 2, 1.0, z), Vector3(W / 2, 0.0, z)])
		S.sweep(p, line, Vector3(0, 0, 1), [[-0.10, 0.0], [-0.095, 0.035], [-0.065, 0.07], [0.065, 0.07], [0.095, 0.035], [0.10, 0.0]], rib)
		S.sweep(p, line, Vector3(0, 0, 1), [[-0.022, 0.068], [-0.018, 0.082], [0.018, 0.082], [0.022, 0.068]], trim)
		for s in [-1.0, 1.0]:
			S.pillow(p, Vector3(0.13, 0.20, 0.28), 0.03, dark, Vector3(s * (W / 2 - 0.045), 0.10, z))
	# ---- the plates between them
	for s in [-1.0, 1.0]:
		for i in 4:
			_bay(p, s, zs[i] + (0.0 if i == 0 else 0.11), zs[i + 1] - (0.11 if i < 3 else 0.0), i)
	_door_wall(p, plast, trim, dark)
	_window_frame(p, trim, dark)
	_ceiling_things(p, trim, dark)
	_open_panel(p, dark)


## One length of the round: the wall's edge, the strip behind it, and the glow.
static func _cove(p: Node3D, a: Vector3, b: Vector3, into: Vector3, power: float, shot: bool, out: Dictionary) -> void:
	var k := power * (0.55 if shot else 1.0)
	var m := _cove_mat(k * 1.15)
	var s := VetFlatShapes.new()
	var down := Vector3(0, -R, 0)
	for i in 8:
		var q: Array = []
		for j in [i, i + 1]:
			var u: float = PI * 0.5 * j / 8.0
			q.append([into * (R - cos(u) * R) + down + Vector3(0, sin(u) * R, 0), (into * cos(u) - Vector3(0, sin(u), 0)).normalized()])
		s.quad(a + q[0][0], b + q[0][0], b + q[1][0], a + q[1][0], q[0][1], q[0][1], q[1][1], q[1][1])
	var n := s.done(p, m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_to_group("loose")
	out.coves.append({"mat": m, "power": k * 1.15})
	# the edge it sits behind
	var y := H - R - 0.035
	var mid := (a + b) * 0.5 + into * 0.035
	var long := a.distance_to(b)
	var size := Vector3(0.075, 0.075, long) if absf(into.x) > 0.5 else Vector3(long, 0.075, 0.075)
	S.pillow(p, size, 0.028, bronze(), Vector3(mid.x, y, mid.z))
	if k > 0.0:
		var g := VetKit.glow_box(p, size * Vector3(0.45 if absf(into.x) > 0.5 else 1.0, 0.18, 1.0 if absf(into.x) > 0.5 else 0.45), Vector3(mid.x, y + 0.040, mid.z), Color("ffc98a"), 1.2 * k)
		g.name = "Strip"


## What is on a wall between two ribs. s: -1 the left wall. i: which bay, from the window.
static func _bay(p: Node3D, s: float, a: float, b: float, i: int) -> void:
	var plast := paint(PLAST, 4.0, 0.22, 0.5)
	var low := paint(LOW, 3.0, 0.30, 0.5, 0.08)
	var trim := bronze()
	var x := s * W / 2
	var into := Vector3(-s, 0, 0)
	var wide := b - a
	var mid := (a + b) * 0.5
	var yaw := 90.0 * -s
	# below: soft ribs along the wall, where the furniture bumps into it
	S.pillow(p, Vector3(0.05, 0.90, wide), 0.01, low, Vector3(x, 0.55, mid), Vector3.ZERO, 1)
	for k in 7:
		var y := 0.180 + k * 0.122
		S.sweep(p, [Vector3(x + into.x * 0.024, y, a), Vector3(x + into.x * 0.024, y, b)], Vector3.UP, S.half(0.042, 0.022 * s, 4), low, true)
	S.pillow(p, Vector3(0.05, 0.11, wide), 0.02, paint(DARK, 1.6, 0.5, 0.5, 0.2), Vector3(x + into.x * 0.02, 0.055, mid))
	S.pillow(p, Vector3(0.075, 0.055, wide), 0.026, trim, Vector3(x + into.x * 0.03, 1.02, mid))
	if wide < 0.3:
		return
	# above: plates
	var high := 1.14
	var y := 1.05 + 0.03 + high * 0.5
	if s > 0.0 and i == 1:
		_niche(p, Vector3(x, y, mid), yaw, wide - 0.12, high, 9)
		return
	if s < 0.0 and i == 3:
		_niche(p, Vector3(x, y, a + 0.52), yaw, 0.90, high, 5)
		S.plate(p, wide - 1.12, high, 0.035, 0.10, 0.012, plast, Vector3(x, y, b - (wide - 1.12) * 0.5 - 0.06), Vector3(0, yaw, 0), 7)
		return
	if s < 0.0 and i == 2:
		return            # (the one that's been taken off: _open_panel)
	if s > 0.0 and i >= 2:
		# the kitchen: tiles that can be wiped
		var tile := VetKit.worn(Color("8f8c76"), 2.0, 0.35, 0.32, 0.05, 0.0)
		var n := maxi(2, roundi(wide / 0.46))
		for c in n:
			for r in 2:
				S.plate(p, wide / n - 0.03, 0.54, 0.028, 0.06, 0.010, tile, Vector3(x, 1.35 + r * 0.575, a + (c + 0.5) * wide / n), Vector3(0, yaw, 0), 6)
		return
	S.plate(p, wide - 0.10, high, 0.035, 0.16, 0.014, plast, Vector3(x, y, mid), Vector3(0, yaw, 0), 7)
	S.plate(p, wide - 0.34, high - 0.24, 0.045, 0.10, 0.008, paint("ad9b7c", 4.0, 0.22, 0.45), Vector3(x, y, mid), Vector3(0, yaw, 0), 7)


## Christophsis in the wall: a lit case with its crystal in it.
static func _niche(p: Node3D, at: Vector3, yaw: float, w: float, h: float, many: int) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	S.plate(n, w - 0.04, h - 0.04, 0.012, 0.18, 0.004, CineKit.shader_mat(BEHIND, {"high": h}))
	S.frame(n, w - 0.16, h - 0.16, 0.16, 0.085, 0.15, bronze())
	S.pillow(n, Vector3(w - 0.20, 0.05, 0.12), 0.02, paint(DARK), Vector3(0, -h * 0.5 + 0.105, 0.07))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + many
	var mats := [crystal_mat(0.9), crystal_mat(0.55), crystal_mat(1.3)]
	for i in many:
		var u := (i + 0.5) / many * 2.0 - 1.0
		var tall := (h - 0.34) * lerpf(0.95, 0.42, absf(u + 0.12) * rng.randf_range(0.8, 1.05))
		S.crystal(n, Vector3(u * (w * 0.5 - 0.16) + rng.randf_range(-0.03, 0.03), -h * 0.5 + 0.12, 0.062 + rng.randf_range(-0.008, 0.012)), rng.randf_range(0.032, 0.055), tall, mats[i % 3], Vector3(0, 0, -u * 11.0 + rng.randf_range(-4, 4)), rng.randf() * TAU).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in many * 2:
		var u := rng.randf_range(-1, 1)
		S.crystal(n, Vector3(u * (w * 0.5 - 0.14), -h * 0.5 + 0.12, 0.09 + rng.randf_range(-0.01, 0.02)), rng.randf_range(0.012, 0.024), rng.randf_range(0.08, 0.26), mats[i % 3], Vector3(rng.randf_range(0, 14), 0, -u * 18.0), rng.randf() * TAU).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VetKit.glow_box(n, Vector3(w - 0.42, 0.012, 0.05), Vector3(0, -h * 0.5 + 0.135, 0.06), Color("8fe0e0"), 1.0)


## The back of the case: a glow that comes up from between their feet.
const BEHIND := "shader_type spatial; uniform float high = 1.1; varying vec2 q; void vertex() { q = vec2(VERTEX.x, VERTEX.y / high + 0.5); } void fragment() { float u = clamp(q.y, 0.0, 1.0); ALBEDO = vec3(0.03, 0.05, 0.05); ROUGHNESS = 0.5; EMISSION = vec3(0.05, 0.20, 0.21) * (0.25 + 1.6 * pow(1.0 - u, 2.2)) * (0.9 + 0.1 * sin(q.x * 3.0)); }"

const CRYSTAL := "shader_type spatial; uniform float power = 1.0; varying vec3 p; varying vec3 n0; void vertex() { p = VERTEX; n0 = NORMAL; }
void fragment() { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); float up = smoothstep(0.0, 0.9, p.y); float facet = 0.55 + 0.45 * abs(n0.x);
	ALBEDO = mix(vec3(0.05, 0.20, 0.22), vec3(0.16, 0.40, 0.44), f); ROUGHNESS = 0.12; SPECULAR = 0.8;
	EMISSION = mix(vec3(0.16, 0.62, 0.60), vec3(0.14, 0.36, 0.60), up) * power * facet * (0.75 + 0.95 * f) * mix(1.0, 0.6, up); }"

static var _crystals := {}

static func crystal_mat(power: float) -> ShaderMaterial:
	if not _crystals.has(power):
		_crystals[power] = CineKit.shader_mat(CRYSTAL, {"power": power})
	return _crystals[power]


# ---------------------------------------------------------------- the floor

const RUG := "shader_type spatial; uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable; varying vec2 q; void vertex() { q = VERTEX.xz; }
float band(float r, float a, float b) { return smoothstep(a - 0.004, a + 0.004, r) * (1.0 - smoothstep(b - 0.004, b + 0.004, r)); }
void fragment() {
	float r = length(q); float a = atan(q.y, q.x) / TAU;
	vec3 ground = vec3(0.165, 0.082, 0.055); vec3 night = vec3(0.050, 0.060, 0.062); vec3 bone = vec3(0.30, 0.24, 0.165); vec3 ochre = vec3(0.235, 0.135, 0.060);
	vec3 c = ground;
	c = mix(c, night, band(r, 1.44, 1.70)); c = mix(c, bone, band(r, 1.70, 1.725));
	float u = fract(a * 36.0); float k = fract(a * 6.0); c = mix(c, ochre, band(r, 1.50, 1.64) * step(0.14, u) * step(u, 0.86) * step(0.17, k));
	c = mix(c, bone, band(r, 1.44, 1.452) + band(r, 1.18, 1.19));
	c = mix(c, night * 1.3, band(r, 0.60, 1.18) * step(0.5, fract(a * 12.0 + 0.25)) * 0.55);
	c = mix(c, bone, band(r, 0.98, 1.05) * step(fract(a * 72.0), 0.45) * step(0.5, fract(a * 12.0 + 0.25)));
	c = mix(c, ochre, band(r, 0.72, 0.86) * step(0.30, fract(a * 12.0 + 0.25)) * step(fract(a * 12.0 + 0.25), 0.45));
	c = mix(c, bone, band(r, 0.588, 0.60) + band(r, 0.30, 0.312));
	float w = PI / 6.0; float ang = mod(a * TAU, 2.0 * w) - w; float hex = r * cos(ang); c = mix(c, ochre, band(hex, 0.36, 0.47)); c = mix(c, night, 1.0 - smoothstep(0.196, 0.204, r)); c = mix(c, ochre, band(hex, 0.09, 0.13));
	float g = dot(texture(grime, q * 0.45).rgb, vec3(0.333)); float g2 = dot(texture(grime, q * 0.11 + 0.3).rgb, vec3(0.333));
	float thread = 0.90 + 0.10 * sin(r * 900.0); float worn = smoothstep(0.35, 0.62, g2 + 0.25 * g);
	c = mix(c, vec3(dot(c, vec3(0.4))) * vec3(1.15, 1.0, 0.82), 0.55 * worn);
	ALBEDO = c * thread * (0.55 + 0.95 * g) * 1.05; ROUGHNESS = 1.0; SPECULAR = 0.0; }"

const RUG_AT := Vector3(0.40, 0, -0.88)

## Big worn plates, a round rug, and the mat inside the door.
static func _floor(p: Node3D, rng: RandomNumberGenerator) -> void:
	VetKit.box(p, Vector3(W, 0.1, D), Vector3(0, -0.056, 0), paint("1f1b17", 1.5, 0.5, 0.8, 0.1, 0.0))
	var tints := [paint("5e5344", 3.4, 0.45, 0.40, 0.18, 0.0), paint("574c3f", 3.8, 0.5, 0.44, 0.18, 0.0), paint("645846", 3.6, 0.45, 0.38, 0.18, 0.0)]
	var n := Vector2i(6, 5)
	var size := Vector2(W / n.x, D / n.y)
	for x in n.x:
		for z in n.y:
			S.plate(p, size.x - 0.016, size.y - 0.016, 0.012, 0.075, 0.005, tints[rng.randi() % 3], Vector3(-W / 2 + (x + 0.5) * size.x, -0.012, -D / 2 + (z + 0.5) * size.y), Vector3(-90, 0, 0), 2)
	var rug := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.76
	c.bottom_radius = 1.77
	c.height = 0.014
	c.radial_segments = 72
	c.rings = 0
	rug.mesh = c
	rug.material_override = CineKit.shader_mat(RUG, {"grime": load(VetKit.GRIME)})
	rug.name = "Rug"
	rug.add_to_group("loose")
	p.add_child(rug)
	rug.position = RUG_AT + Vector3(0, -0.002, 0)      # (thin: soles stand on it, not in it)
	# (worn thin: boots stand on it, not in it)
	S.plate(p, 1.72, 0.62, 0.020, 0.14, 0.006, paint("3b352c", 0.25, 0.9, 0.98, 0.0, 0.0), Vector3(VetFlatKit.DOOR.x, -0.014, 2.4), Vector3(-90, 0, 0))
	for i in 9:
		S.pillow(p, Vector3(1.50, 0.010, 0.030), 0.004, paint("57492f", 0.25, 0.9, 0.98, 0.0, 0.0), Vector3(VetFlatKit.DOOR.x, 0.003, 2.18 + i * 0.055), Vector3.ZERO, 1)


# ---------------------------------------------------------------- the wall with the door

static func _door_wall(p: Node3D, plast: Material, trim: Material, dark: Material) -> void:
	var at := VetFlatKit.DOOR
	var z := D / 2
	var low := paint(LOW, 3.0, 0.30, 0.5, 0.08)
	for e in [[-W / 2, at.x - 0.80], [at.x + 0.80, W / 2]]:
		var wide: float = e[1] - e[0]
		var mid: float = (e[0] + e[1]) * 0.5
		S.pillow(p, Vector3(wide, 0.90, 0.05), 0.01, low, Vector3(mid, 0.55, z), Vector3.ZERO, 1)
		for k in 7:
			S.sweep(p, [Vector3(e[0], 0.180 + k * 0.122, z - 0.024), Vector3(e[1], 0.180 + k * 0.122, z - 0.024)], Vector3.UP, S.half(0.042, -0.022, 4), low, true)
		S.pillow(p, Vector3(wide, 0.11, 0.05), 0.02, dark, Vector3(mid, 0.055, z - 0.02))
		S.pillow(p, Vector3(wide, 0.055, 0.075), 0.026, trim, Vector3(mid, 1.02, z - 0.03))
	for e in [[-W / 2 + 0.05, -1.08], [-1.02, -0.02], [2.36, W / 2 - 0.05]]:
		S.plate(p, e[1] - e[0], 1.14, 0.035, 0.16, 0.014, plast, Vector3((e[0] + e[1]) * 0.5, 1.65, z), Vector3(0, 180, 0), 7)
	# ---- the doorway: thick, with its corners off, as they are up here
	var frame := paint("6d6455", 1.6, 0.6, 0.45, 0.35, 0.2)
	for s in [-1.0, 1.0]:
		S.pillow(p, Vector3(0.24, 2.30, 0.26), 0.05, frame, Vector3(at.x + s * 0.665, 1.15, z + 0.005))
		VetKit.box(p, Vector3(0.02, 1.70, 0.05), Vector3(at.x + s * 0.547, 0.98, z - 0.02), dark)
		# the corner taken off
		var c := VetFlatShapes.new()
		var x0: float = at.x + s * 0.56
		var x1: float = at.x + s * 0.26
		for f in [[z - 0.10, Vector3.FORWARD], [z + 0.12, Vector3.BACK]]:
			c.tri(Vector3(x0, 2.16, f[0]), Vector3(x1, 2.16, f[0]), Vector3(x0, 1.86, f[0]), f[1], f[1], f[1])
		var under := Vector3(-s, -1, 0).normalized()
		c.quad(Vector3(x1, 2.16, z - 0.10), Vector3(x0, 1.86, z - 0.10), Vector3(x0, 1.86, z + 0.12), Vector3(x1, 2.16, z + 0.12), under, under, under, under)
		c.done(p, frame)
	S.pillow(p, Vector3(1.57, 0.26, 0.26), 0.05, frame, Vector3(at.x, 2.27, z + 0.005))
	VetKit.box(p, Vector3(1.10, 0.012, 0.22), Vector3(at.x, 0.006, z + 0.05), steel("4c4a45"))
	VetKit.glow_box(p, Vector3(0.34, 0.022, 0.012), Vector3(at.x, 2.275, z - 0.128), Color("ffb45a"), 1.3)
	# ---- by the door: its switch, on the side the leaf slides off to
	var sw := Node3D.new()
	p.add_child(sw)
	sw.position = Vector3(VetFlatKit.PANEL.x, VetFlatKit.PANEL.y, z)
	sw.rotation_degrees.y = 180
	S.plate(sw, 0.17, 0.27, 0.035, 0.04, 0.010, steel("5a5850"))
	S.plate(sw, 0.115, 0.115, 0.045, 0.045, 0.006, paint("1c2224", 0.5, 0.4, 0.35, 0.2, 0.0), Vector3(0, -0.045, 0))
	for k in 3:
		VetKit.glow_box(sw, Vector3(0.022, 0.012, 0.006), Vector3(-0.035 + k * 0.035, 0.085, 0.036), Color(["7fe0c8", "ffb45a", "ff6a3a"][k]), 1.4 if k == 0 else 0.35)
	_wall_unit(p, Vector3(0.02, 1.62, z))


## The box on the wall that runs the flat: heat, water, light, the lift's bell.
## Switches, small lamps, two dials, and a strip of tape over one of them.
static func _wall_unit(p: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	n.rotation_degrees.y = 180
	var body := paint("7d7768", 1.2, 0.6, 0.45, 0.35, 0.0)
	S.plate(n, 0.56, 0.82, 0.075, 0.07, 0.022, body)
	S.plate(n, 0.48, 0.27, 0.083, 0.035, 0.008, paint("23282a", 0.8, 0.5, 0.4, 0.3, 0.0), Vector3(0, 0.215, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var lamps := ["ffb45a", "7fe0c8", "ff6a3a", "ffe0a8"]
	for r in 3:
		for c in 7:
			var live := rng.randf() < 0.5
			VetKit.glow_box(n, Vector3(0.026, 0.014, 0.006), Vector3(-0.19 + c * 0.063, 0.30 - r * 0.075, 0.084), Color(lamps[rng.randi() % 4]) if live else Color("2b2620"), 1.5 if live else 0.1)
	var knob := paint(DARK, 0.6, 0.5, 0.35, 0.3, 0.0)
	for r in 2:
		for c in 6:
			var on := rng.randf() < 0.5
			S.pillow(n, Vector3(0.034, 0.055, 0.03), 0.008, knob if (r + c) % 3 else paint(CREAM, 0.5, 0.5, 0.5), Vector3(-0.185 + c * 0.074, 0.00 - r * 0.085, 0.088), Vector3(-14 if on else 14, 0, 0), 2)
	for c in 2:
		VetFlatThings.dial(n, Vector3(-0.13 + c * 0.26, -0.245, 0.070), 0.0, 0.054, -55 + c * 90)
	S.plate(n, 0.10, 0.045, 0.079, 0.004, 0.002, paint("c9bd9c", 0.3, 0.6, 0.9), Vector3(0.0, -0.245, 0), Vector3(0, 0, 4), 1)
	# the conduit it hangs from
	for x in [-0.16, 0.16]:
		VetKit.rod(n, Vector3(x, 0.41, 0.03), Vector3(x, 0.74, 0.03), 0.016, steel("57534a"))


# ---------------------------------------------------------------- the window's frame

static func _window_frame(p: Node3D, trim: Material, dark: Material) -> void:
	var K := VetFlatKit
	var stone := paint("6b5b46", 1.8, 0.5, 0.55, 0.08)
	# under it: a low bench of a sill, its edge round, warm air through a grille
	# (it goes down past the floor plates: the city shone through under it)
	VetKit.box(p, Vector3(W + 0.1, K.SILL + 0.01, 0.22), Vector3(0, (K.SILL - 0.11) / 2, K.GLASS - 0.02), stone)
	S.pillow(p, Vector3(W + 0.1, 0.075, 0.48), 0.035, paint("8b7859", 2.0, 0.45, 0.45, 0.08, 0.0), Vector3(0, K.SILL + 0.018 - 0.0375, K.GLASS + 0.16))
	for i in 3:
		S.sweep(p, [Vector3(-W / 2, 0.10 + i * 0.13, K.GLASS + 0.09), Vector3(W / 2, 0.10 + i * 0.13, K.GLASS + 0.09)], Vector3.UP, S.half(0.060, 0.035, 5), stone, true)
	for x in [-1.75, 0.55]:
		S.plate(p, 1.10, 0.16, 0.05, 0.07, 0.012, dark, Vector3(x + 0.1, 0.23, K.GLASS + 0.088))
		for j in 12:
			VetKit.box(p, Vector3(0.012, 0.11, 0.012), Vector3(x + 0.1 - 0.46 + j * 0.0836, 0.23, K.GLASS + 0.142), trim)
	# over it: a round lintel, and the rail the curtains hang from
	S.pillow(p, Vector3(W + 0.1, 0.26, 0.34), 0.11, paint(RIB, 1.8, 0.5, 0.5, 0.15), Vector3(0, K.TOP + 0.10, K.GLASS + 0.02))
	VetKit.rod(p, Vector3(-W / 2, K.TOP - 0.06, K.GLASS + 0.17), Vector3(W / 2, K.TOP - 0.06, K.GLASS + 0.17), 0.013, trim)
	# thin posts, and every pane with its corners round
	var lo := K.SILL + 0.02
	var hi := K.TOP - 0.02
	for x in K.POSTS:
		S.pillow(p, Vector3(0.05, hi - lo + 0.04, 0.075), 0.02, trim, Vector3(x, (hi + lo) / 2, K.GLASS), Vector3.ZERO, 2)
	for i in 3:
		_corners(p, K.POSTS[i] + 0.02, K.POSTS[i + 1] - 0.02, lo, hi, K.GLASS, 0.34, trim)
	# (one thin bar across, above a man's head)
	S.pillow(p, Vector3(W, 0.026, 0.04), 0.012, trim, Vector3(0, 2.13, K.GLASS), Vector3.ZERO, 2)


## What makes a square hole round at its corners.
static func _corners(p: Node3D, a: float, b: float, lo: float, hi: float, z: float, r: float, mat: Material) -> void:
	var s := VetFlatShapes.new()
	for q in [[a, lo, 1.0, 1.0], [b, lo, -1.0, 1.0], [a, hi, 1.0, -1.0], [b, hi, -1.0, -1.0]]:
		var c := Vector2(q[0] + q[2] * r, q[1] + q[3] * r)
		for i in 7:
			var u0 := PI * 0.5 * i / 7.0
			var u1 := PI * 0.5 * (i + 1) / 7.0
			var e := c - Vector2(q[2] * cos(u0), q[3] * sin(u0)) * r
			var f := c - Vector2(q[2] * cos(u1), q[3] * sin(u1)) * r
			for g in [[z + 0.030, Vector3.BACK], [z - 0.030, Vector3.FORWARD]]:
				s.tri(Vector3(q[0], q[1], g[0]), Vector3(e.x, e.y, g[0]), Vector3(f.x, f.y, g[0]), g[1], g[1], g[1])
			var ne := Vector3(c.x - e.x, c.y - e.y, 0).normalized()
			var nf := Vector3(c.x - f.x, c.y - f.y, 0).normalized()
			s.quad(Vector3(e.x, e.y, z - 0.03), Vector3(f.x, f.y, z - 0.03), Vector3(f.x, f.y, z + 0.03), Vector3(e.x, e.y, z + 0.03), ne, nf, nf, ne)
	s.done(p, mat)


# ---------------------------------------------------------------- overhead

static func _ceiling_things(p: Node3D, trim: Material, dark: Material) -> void:
	var at := VetFlatKit.LAMP
	# (as wide as there's room for before the next rib)
	S.lathe(p, [[0.288, H - 0.001], [0.275, H - 0.040], [0.225, H - 0.050], [0.205, H - 0.03], [0.0, H - 0.024]], paint("8d7c62", 2.0, 0.45, 0.7), Vector3(at.x, 0, at.z), 48)
	S.lathe(p, [[0.10, H - 0.02], [0.095, H - 0.07], [0.03, H - 0.085], [0.0, H - 0.085]], trim, Vector3(at.x, 0, at.z), 24)
	# the pipes nobody boxed in, along to the kitchen
	for e in [[2.62, 0.028], [2.71, 0.019]]:
		VetKit.rod(p, Vector3(e[0], H - 0.075, -2.9), Vector3(e[0], H - 0.075, 2.9), e[1], steel("6a5d49"))
	for z in [-1.5, 0.3, 2.2]:
		S.pillow(p, Vector3(0.22, 0.03, 0.05), 0.01, dark, Vector3(2.66, H - 0.040, z), Vector3.ZERO, 1)
	S.lathe(p, [[0.19, H - 0.001], [0.185, H - 0.03], [0.15, H - 0.035], [0.0, H - 0.03]], dark, Vector3(-1.9, 0, 1.9), 24)
	for i in 5:
		VetKit.box(p, Vector3(0.28, 0.012, 0.016), Vector3(-1.9, H - 0.036, 1.80 + i * 0.05), trim)


## The plate that came off the wall and never went back: what is behind them all.
static func _open_panel(p: Node3D, dark: Material) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = Vector3(-W / 2, 1.65, 0.40)
	n.rotation_degrees.y = 90
	var plast := paint(PLAST, 4.0, 0.22, 0.5)
	# (its neighbours, a hand of open wall between them)
	S.plate(n, 0.86, 1.14, 0.035, 0.16, 0.014, plast, Vector3(0.37, 0, 0), Vector3.ZERO, 7)
	S.plate(n, 0.66, 0.92, 0.045, 0.10, 0.008, paint("ad9b7c", 4.0, 0.22, 0.45), Vector3(0.37, 0, 0), Vector3.ZERO, 7)
	S.plate(n, 0.62, 1.10, 0.010, 0.03, 0.003, dark, Vector3(-0.47, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 3:
		VetKit.rod(n, Vector3(-0.70 + i * 0.065, -0.55, 0.026), Vector3(-0.70 + i * 0.065, 0.55, 0.026), 0.016, steel(["6a5d49", "57534a", "84452c"][i]))
	S.plate(n, 0.24, 0.32, 0.05, 0.02, 0.008, steel("4c4f4c"), Vector3(-0.35, 0.18, 0))
	for i in 5:
		VetKit.glow_box(n, Vector3(0.016, 0.010, 0.006), Vector3(-0.43 + i * 0.04, 0.29, 0.052), Color("7fe0c8") if i % 2 else Color("ff8a3a"), 1.2)
	for i in 4:
		var x := -0.42 + i * 0.045
		VetKit.cable(n, [Vector3(x, 0.03, 0.03), Vector3(x + 0.02, -0.12 - i * 0.03, 0.07 + 0.01 * i), Vector3(x - 0.03, -0.30, 0.06), Vector3(x + 0.03 * i - 0.05, -0.53, 0.03)], 0.006, paint(["84452c", "3f6260", "20201f", "a8893f"][i], 0.5, 0.4, 0.5))


# ================================================================ the landing's end of the door

## What there is of the landing behind his door, seen when it slides: the same
## floor, runner and lamp as the fight has there (VetLandingView).
static func hall(p: Node3D) -> void:
	var wall := VetKit.worn(Color("8a7a62"), 4.0, 0.45, 0.7, 0.05, 0.2)
	var low := VetKit.worn(Color("5f5140"), 3.0, 0.5, 0.6, 0.05, 0.2)
	var dark := VetKit.worn(Color("22252b"), 2.0, 0.6, 0.5, 0.3, 0.1)
	var x := VetFlatKit.DOOR.x
	var z := D / 2 + 0.12
	VetKit.box(p, Vector3(4.4, 0.1, 2.6), Vector3(x, -0.05, z + 1.3), VetKit.worn(Color("4a4038"), 2.4, 0.6, 0.45, 0.1, 0.0))
	S.plate(p, 0.86, 0.50, 0.016, 0.08, 0.004, VetKit.worn(Color("3b352c"), 0.3, 0.8, 0.95, 0.0, 0.0), Vector3(x, 0, z + 0.42), Vector3(-90, 0, 0))
	VetKit.box(p, Vector3(4.4, 0.1, 2.6), Vector3(x, H + 0.052, z + 1.3), dark)
	VetKit.box(p, Vector3(4.4, H, 0.1), Vector3(x, H / 2, z + 2.6), wall)
	VetKit.box(p, Vector3(4.4, 1.0, 0.04), Vector3(x, 0.5, z + 2.54), low)
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.1, H, 2.6), Vector3(x + s * 2.2, H / 2, z + 1.3), wall)
		VetKit.box(p, Vector3(0.12, 2.2, 0.1), Vector3(x + 0.25 + s * 0.56, 1.1, z + 2.52), dark)
	S.plate(p, 1.0, 2.19, 0.05, 0.03, 0.02, VetKit.worn(Color("4b5459"), 2.2, 0.5, 0.5, 0.1, 0.2), Vector3(x + 0.25, 1.095, z + 2.55), Vector3(0, 180, 0))
	VetKit.box(p, Vector3(1.24, 0.12, 0.1), Vector3(x + 0.25, 2.24, z + 2.52), dark)
	LampKit.on(p, Vector3(0.10, 0.26, 0.03), Vector3(x - 1.2, 1.95, z + 2.535), Color("ffd296"), 1.6, {"out": Vector3.FORWARD}).add_to_group("loose")


## His front door: one leaf that goes off sideways into the wall. Its front is
## the room's side (-z).
static func door_leaf(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Door"
	up.add_child(n)
	var skin := paint("6b7270", 1.8, 0.6, 0.42, 0.4, 0.15)
	var inset := paint(TEAL, 1.5, 0.7, 0.5, 0.25, 0.2)
	S.plate(n, 1.12, 2.15, 0.05, 0.03, 0.012, skin, Vector3(0, 1.075, 0.025), Vector3(0, 180, 0))
	for y in [0.48, 1.66]:
		S.plate(n, 0.90, 0.74, 0.064, 0.13, 0.014, inset, Vector3(0, y, 0.025), Vector3(0, 180, 0))
		S.plate(n, 0.90, 0.74, 0.014, 0.13, 0.010, inset, Vector3(0, y, 0.025))
	S.pillow(n, Vector3(1.10, 0.17, 0.10), 0.04, steel("57534a"), Vector3(0, 1.07, 0))
	S.lathe(n, [[0.0, 0.066], [0.10, 0.066], [0.125, 0.05], [0.125, 0.0]], bronze(), Vector3(0, 1.07, -0.012), 28).rotation_degrees.x = -90
	S.lathe(n, [[0.0, 0.078], [0.055, 0.075], [0.055, 0.0]], paint(DARK), Vector3(0, 1.07, -0.012), 20).rotation_degrees.x = -90
	for s in [-1.0, 1.0]:
		VetKit.glow_box(n, Vector3(0.10, 0.012, 0.004), Vector3(s * 0.33, 1.07, -0.051), Color("ffb45a"), 0.9)
	VetKit.weld(n)
	return n
