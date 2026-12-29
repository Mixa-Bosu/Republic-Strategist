class_name ColdLandYardThings
extends RefCounted
## What stands about in the yard behind Cold Store Nine, in groups along the ways
## between the loading doors, the pad and the gate. The middle, 17 m wide, is
## free from the door to the gate. Everything is square to everything else, on a
## grid of 2 m, and the ground is flat: any group could be cover.
##
##   north-west  racks of empty stasis tubes on a track that leads into the store
##   north-east  the crane over his containers, tanks of cold behind it
##   west        droids asleep in their racks along the wall
##   south-west  the pad for the haulers, one of them standing on it
##   east        the yard's own power: generator, fuel, pipes, drums
##   south-east  a tank of the droids', stores under a net

const FACE := ColdLandYard.FACE
const TINT := Color("66728e")                ## what isn't his own black gets this over its paint
const LANE := 6.6                            ## half as wide as the marked way to the gate
const TRACK := -9.55                         ## x of the rails the tubes go in and out on
const LAND := Vector3(-22.0, 0.0, 10.0)      ## the haulers' pad
const LAND_R := 6.4
const CRANE := Vector3(25.4, 0.0, -9.0)

## Big wet plates, and what is painted, burnt and spilt on them.
const GROUND := "
shader_type spatial;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 col = vec3(0.066, 0.076, 0.100);
uniform vec2 plate = vec2(2.0, 2.0);
uniform vec3 pad = vec3(0.0);          // x, z, how wide
uniform float lane = 6.0;
uniform float track = -10.0;
uniform vec4 burn[14];                 // x, z, how wide, how black
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float grey(vec2 q) { return dot(texture(g, q).rgb, vec3(0.333)); }
// A painted line `wide` metres across, `d` metres off it.
float line(float d, float wide, float w) { return (1.0 - smoothstep(wide * 0.5 - w * 0.5, wide * 0.5 + w * 0.5, abs(d))) * clamp(wide / w, 0.0, 1.0); }
void fragment() {
	vec2 q = wp.xz;
	vec2 wd = fwidth(q) + 0.004;
	float w = max(wd.x, wd.y);
	vec2 s = plate;
	vec2 f = abs(fract(q / s) - 0.5) * s;
	vec2 e = smoothstep(s * 0.5 - 0.012 - wd, s * 0.5 - 0.012 + wd * 0.2, f);
	float seam = max(e.x, e.y) * clamp(0.05 / w, 0.0, 1.0);
	float tone = fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5);
	float d = grey(q * 0.13);
	float slow = grey(q * 0.021 + 0.3);
	vec3 c = col * (0.66 + 0.62 * tone * tone) * mix(1.0, 0.45 + 1.1 * d, 0.6) * (1.0 - 0.85 * seam);
	float rough = 0.20 + 0.20 * tone + (d - 0.4) * 0.22;
	float metal = 0.35;
	// (every plate shines a little differently: that's what you see of them from far off)
	float spec = 0.60 * (0.30 + 1.05 * tone) * (0.55 + 0.9 * d) * (1.0 - 0.85 * seam);
	// The paint: worn where the way is used most.
	float p = 0.0;
	float in_ = step(-27.4, q.y) * step(q.y, 28.0);
	p = max(p, line(abs(q.x) - lane, 0.16, w) * in_);
	p = max(p, line(abs(q.x) - lane + 0.34, 0.06, w) * in_);
	// (hatched before the door and before the gate)
	vec2 box_ = abs(q - vec2(0.0, -26.6)) - vec2(3.6, 1.9);
	vec2 box2 = abs(q - vec2(0.0, 26.6)) - vec2(5.4, 1.5);
	float dg = (q.x + q.y) * 0.7071;
	float hatch = 1.0 - smoothstep(0.24 - w * 0.5, 0.24 + w * 0.5, abs(fract(dg / 0.95) - 0.5) * 0.95);
	p = max(p, max(step(max(box_.x, box_.y), 0.0), step(max(box2.x, box2.y), 0.0)) * mix(hatch, 0.5, smoothstep(0.3, 0.9, w)));
	// (the pad of the haulers: two rings, a cross)
	float r = length(q - pad.xy);
	vec2 o = abs(q - pad.xy);
	p = max(p, line(r - pad.z, 0.26, w));
	p = max(p, line(r - pad.z + 0.55, 0.08, w));
	p = max(p, line(r - 2.3, 0.16, w));
	p = max(p, max(line(o.x, 0.16, w) * step(2.3, o.y), line(o.y, 0.16, w) * step(2.3, o.x)) * step(r, pad.z - 0.6) * step(3.4, r));
	// (places to put things down in, along both sides)
	vec2 k = vec2(abs(q.x) - 13.6, q.y);
	p = max(p, line(k.x, 0.09, w) * step(-22.0, q.y) * step(q.y, 25.0) * step(0.5, abs(fract(q.y / 2.0) - 0.5) * 2.0 + 0.12));
	p *= smoothstep(0.16, 0.44, grey(q * 0.31 + 0.7)) * mix(0.6, 1.0, slow);
	c = mix(c, vec3(0.62, 0.65, 0.72), p * 0.75);
	spec = mix(spec, 0.25, p);
	rough = mix(rough, 0.52, p * 0.7);
	metal *= 1.0 - p * 0.8;
	// The rails of the tube racks, let into the plates.
	float tr = abs(abs(q.x - track) - 0.75);
	float on = step(q.y, 24.5);
	c = mix(c, vec3(0.010, 0.012, 0.016), (1.0 - smoothstep(0.09, 0.09 + w, tr)) * on);
	float steel = line(tr, 0.075, w) * on;
	c = mix(c, vec3(0.26, 0.28, 0.33), steel);
	rough = mix(rough, 0.2, steel);
	metal = mix(metal, 0.8, steel);
	// A drain down either side of the way.
	float dr = abs(abs(q.x) - 7.55);
	float grid = (1.0 - smoothstep(0.17, 0.17 + w, dr)) * in_;
	c = mix(c, vec3(0.012, 0.014, 0.018) + vec3(0.07, 0.08, 0.10) * step(0.5, fract(q.y / 0.16)) * clamp(1.0 - w * 9.0, 0.0, 1.0), grid);
	// Water in the low plates.
	float low = dot(texture(g, q * 0.055 + 0.17, 3.0).rgb, vec3(0.333));
	float wet = smoothstep(0.47, 0.60, low * 0.80 + slow * 0.30 + 0.06 * d) * (1.0 - steel);
	rough = mix(rough, 0.05, wet);
	spec = mix(spec, 0.55, wet);
	c *= 1.0 - 0.35 * wet;
	// Soot.
	for (int i = 0; i < 14; i++) {
		vec4 b = burn[i];
		if (b.z > 0.0) {
			vec2 u = q - b.xy;
			float l = length(u) / (b.z * 1.35);
			if (l < 1.0) {
				vec2 way_ = u / max(length(u), 0.01);
				float ray = grey(way_ * 0.23 + float(i) * 0.37);
				float k_ = smoothstep(0.0, 1.0, 1.0 - l * (0.62 + 1.1 * ray)) * (0.35 + 1.3 * d);
				k_ = clamp(k_ * b.w * 0.95, 0.0, 0.80) * (0.72 + 0.35 * d);
				c = mix(c, vec3(0.006), k_);
				// (its rim loses the shine before it gets rough, or a lamp draws a bright ring round it)
				float dull = 1.0 - smoothstep(0.0, 0.22, k_);
				rough = mix(rough, 0.95, smoothstep(0.12, 0.5, k_));
				metal *= dull;
				spec *= mix(0.22, 1.0, dull);
			}
		}
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
}
"
## Droids that were shot: which way of lying, where, turned how far.
const DOWN := [[0, 4.9, -24.2, 40.0], [3, -5.4, -22.6, 200.0], [4, 7.9, -15.4, 120.0], [6, -7.9, -12.2, 310.0], [1, 9.4, 5.2, 80.0], [0, 8.2, 17.4, 250.0], [6, -8.6, 21.2, 20.0], [3, 11.4, -20.8, 0.0], [4, -12.4, 1.6, 150.0]]
## Soot: x, z, how wide, how black.
const SOOT := [[-22.0, 10.0, 4.6, 0.7], [-18.6, 12.8, 2.2, 0.5], [4.9, -24.2, 1.9, 0.8], [-5.4, -22.6, 1.6, 0.7], [7.9, -15.4, 2.2, 0.9], [-7.9, -12.2, 1.7, 0.7], [9.4, 5.2, 1.8, 0.7], [8.2, 17.4, 2.0, 0.8],
	[10.6, -9.6, 2.3, 0.75], [-8.4, 15.6, 2.6, 0.9], [31.0, -14.6, 5.0, 1.0], [2.6, -28.0, 2.4, 0.7], [11.4, -20.8, 1.7, 0.7]]

var p: ColdLand
var l: ColdLandYardLights
var floor_mat: ShaderMaterial
var wall := ColdLandYardKit.paint("wall")
var trim := ColdLandYardKit.paint("trim")
var deep := ColdLandYardKit.paint("deep")
var gate := ColdLandYardKit.paint("gate")
var pipe := ColdLandYardKit.paint("pipe")
var iron := ColdLandYardKit.paint("iron")
var frost := ColdLandYardKit.paint("frost")
var lit := ColdLandYardKit.lit(ColdLandYardLights.COLD, 1.4)
var dim := ColdLandYardKit.lit(ColdLandYardLights.COLD, 0.6)


func _init(place: ColdLand, lights: ColdLandYardLights) -> void:
	p = place
	l = lights


func build() -> void:
	_ground()
	_tubes()
	_crane()
	_cold_tanks()
	_racks()
	_hauler()
	_power()
	_stores()
	_masts()
	_down()


# ================================================================ helpers

## Something stands here: nobody walks through it, and it is dark under it.
func _stand(at: Vector3, size: Vector3, yaw := 0.0, dark := 0.8) -> void:
	p.solid(at, size, yaw)
	l.under(at, Vector2(size.x, size.z), yaw, dark)


## A model of the battlefields', in the dark paint of this place.
func _put(up: Node3D, file: String, x: float, z: float, yaw := 0.0, k := 1.0, hard := 1.0, tint := TINT, y := 0.0) -> Node3D:
	var n := FieldProps.model(file.get_slice("/", 0), file.get_slice("/", 1) if "/" in file else "", tint)
	if n == null:
		return null
	n.scale *= k
	n.rotation_degrees.y = yaw
	n.position = Vector3(x, y - 0.02, z)
	up.add_child(n)
	if hard > 0.0:
		_stand(Vector3(x, 0, z), EnvProps.size_of(n) * k * hard, yaw)
	return n


## A hose or a cable that lies about: through these points, in one bend.
func _hose(k: ColdLandYardKit, pts: Array, r: float, n: int, seg := 8) -> void:
	var c := Curve3D.new()
	for i in pts.size():
		var way: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) * 0.22
		c.add_point(pts[i], -way, way)
	var long := c.get_baked_length()
	for i in n:
		k.pipe(iron, c.sample_baked(long * i / n), c.sample_baked(long * (i + 1) / n), r, -1.0, seg)


## One of his containers, its long side on x: ribs, posts at its corners, doors
## and a line of light at the end that looks to `side`.
func _container(k: ColdLandYardKit, at: Vector3, side: float, solid := true) -> void:
	k.box(wall, Vector3(5.86, 2.30, 2.36), at + Vector3(0, 1.27, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(trim, Vector3(0.20, 2.5, 0.20), at + Vector3(x * 2.92, 1.25, z * 1.17))
	for z: float in [-1.0, 1.0]:
		for y: float in [0.10, 2.42]:
			k.box(trim, Vector3(5.7, 0.18, 0.16), at + Vector3(0, y, z * 1.17))
	k.shade = false
	for z: float in [-1.0, 1.0]:
		for i in 9:
			k.box(wall, Vector3(0.26, 2.12, 0.10), at + Vector3(-2.4 + 0.6 * i, 1.26, z * 1.19), Vector3.ZERO, Vector2(1.0, 1.0))
	for y: float in [0.10, 2.42]:
		k.box(trim, Vector3(0.16, 0.18, 2.2), at + Vector3(2.93 * side, y, 0))
	for z: float in [-0.56, 0.56]:
		k.box(gate, Vector3(0.10, 2.10, 1.02), at + Vector3(2.96 * side, 1.26, z))
		k.box(iron, Vector3(0.07, 2.0, 0.07), at + Vector3(3.03 * side, 1.26, z * 0.45))
		k.box(iron, Vector3(0.09, 0.06, 0.34), at + Vector3(3.04 * side, 1.10, z * 0.72))
	k.box(lit, Vector3(0.05, 0.06, 1.7), at + Vector3(3.03 * side, 2.42, 0))
	k.shade = true
	if solid:
		_stand(at, Vector3(6.0, 2.5, 2.5))


# ================================================================ the ground

func _ground() -> void:
	var burn := PackedVector4Array()
	for e in SOOT:
		burn.append(Vector4(e[0], e[1], e[2], e[3]))
	burn.resize(14)
	floor_mat = CineKit.shader_mat(GROUND, {"g": load(LiveSet.GRIME), "pad": Vector3(LAND.x, LAND.z, LAND_R), "lane": LANE, "track": TRACK, "burn": burn})
	# (in nine sheets: a lamp only reaches eight things)
	for i in 3:
		for j in 3:
			var k := ColdLandYardKit.new()
			k.shade = false
			var a := Vector3(-36.0 + 24.0 * j, 0, -30.0 + 21.0 * i)
			k.quad(floor_mat, a + Vector3(0, 0, 21), a + Vector3(24, 0, 21), a + Vector3(24, 0, 0), a)
			k.commit(p)


# ================================================================ north-west: tubes

func _tubes() -> void:
	var k := ColdLandYardKit.new()
	var at := []
	# Racks on wheels, four tubes side by side, one floor or two. [x, z, floors]
	for e in [[-17.4, -19.0, 2], [-24.2, -19.0, 2], [-24.2, -13.0, 1]]:
		_rack(k, at, e[0], e[1], e[2], 4)
	# One that was on its way in, on the rails.
	_rack(k, at, TRACK, -18.6, 1, 2)
	# (and three in the bay that stands half open)
	for i in 3:
		at.append(Transform3D(Basis.IDENTITY, Vector3(ColdLandYardWalls.BAY.x - 1.25 + 1.25 * i, 0.12, FACE - 4.1)))
	# What pushes them: low, two wheels, a mast with a fork.
	_loader(k, Vector3(-17.4, 0, -12.6))
	k.commit(p)
	var steel := ColdRooms.Steel.new()
	var pad := CineKit.shader_mat(ColdRooms.PAD, {"power": 0.62})
	var glow := ColdRooms.pane(ColdRooms.COLD, 1.2)
	var glass := CineKit.shader_mat(ColdRooms.GLASS, {"power": 0.8})
	ColdRooms.tubes(p, at, steel, pad, glow, glass, false)


func _rack(k: ColdLandYardKit, at: Array, x: float, z: float, floors: int, n: int) -> void:
	var way := 1.45
	var wide := way * n + 0.2
	for f in floors:
		var y := 0.42 + 2.72 * f
		k.box(trim, Vector3(wide, 0.16, 1.7), Vector3(x, y - 0.08, z))
		for i in n:
			at.append(Transform3D(Basis(Vector3.UP, 0.0), Vector3(x + way * (i - (n - 1) * 0.5), y, z - 0.05)))
			l.pool(Vector3(x + way * (i - (n - 1) * 0.5), 0, z + 1.5), Vector2(2.4, 2.6), ColdLandYardLights.COLD, 0.05)
	var top := 0.42 + 2.72 * floors
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			k.box(trim, Vector3(0.12, top - 0.1, 0.12), Vector3(x + s * (wide * 0.5 - 0.06), 0.2 + (top - 0.1) * 0.5, z + t * 0.78))
			k.pipe(iron, Vector3(x + s * (wide * 0.5 - 0.55) - 0.08, 0.17, z + t * 0.62), Vector3(x + s * (wide * 0.5 - 0.55) + 0.08, 0.17, z + t * 0.62), 0.17, -1.0, 14)
		k.bar(iron, Vector3(x + s * (wide * 0.5 - 0.06), 0.5, z - 0.78), Vector3(x + s * (wide * 0.5 - 0.06), top, z + 0.78), 0.06)
	for t: float in [-1.0, 1.0]:
		k.box(trim, Vector3(wide, 0.12, 0.12), Vector3(x, top + 0.08, z + t * 0.78))
	_stand(Vector3(x, 0, z), Vector3(wide, 2.6, 1.8))


## A low loader with a fork, shut down, its mast up. Its fork points to -z.
func _loader(k: ColdLandYardKit, at: Vector3) -> void:
	k.box(trim, Vector3(1.5, 0.75, 2.2), at + Vector3(0, 0.75, 0.3), Vector3.ZERO, Vector2(0.9, 0.86), Vector2(0, 0.05))
	k.box(gate, Vector3(1.3, 0.55, 0.8), at + Vector3(0, 1.35, 0.95))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.55, 1.05]:
			k.pipe(iron, at + Vector3(s * 0.62, 0.36, z), at + Vector3(s * 0.86, 0.36, z), 0.36, -1.0, 16)
			k.pipe(trim, at + Vector3(s * 0.86, 0.36, z), at + Vector3(s * 0.88, 0.36, z), 0.17, -1.0, 12)
		k.bar(pipe, at + Vector3(s * 0.42, 0.3, -0.95), at + Vector3(s * 0.42, 3.4, -0.95), 0.13)
		k.bar(iron, at + Vector3(s * 0.42, 0.16, -1.0), at + Vector3(s * 0.42, 0.16, -2.3), 0.14, 0.07)
		k.bar(iron, at + Vector3(s * 0.66, 1.0, 0.5), at + Vector3(s * 0.60, 2.35, 0.7), 0.07)
	for y: float in [0.5, 1.7, 3.35]:
		k.box(iron, Vector3(0.94, 0.12, 0.10), at + Vector3(0, y, -0.95))
	k.box(trim, Vector3(1.34, 0.08, 1.2), at + Vector3(0, 2.38, 0.35))
	k.box(iron, Vector3(0.6, 0.12, 0.55), at + Vector3(0, 1.17, 0.20))
	k.box(iron, Vector3(0.6, 0.6, 0.12), at + Vector3(0, 1.45, 0.50))
	k.shade = false
	k.box(ColdLandYardKit.lit(Color("ff7a2a"), 0.7), Vector3(0.12, 0.12, 0.12), at + Vector3(0.4, 2.48, 0.6))
	k.shade = true
	_stand(at + Vector3(0, 0, -0.2), Vector3(1.8, 2.2, 3.6))


# ================================================================ north-east: the crane

func _crane() -> void:
	var here := Node3D.new()
	p.add_child(here)
	# (it runs from north to south: its legs at z = -17 and -1)
	var k_ := 1.35
	_put(here, "gantry_crane/GantryCrane", CRANE.x, CRANE.z, 90.0, k_, 0.0, Color("8794b0"))
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			_stand(CRANE + Vector3(x * 2.4, 0, z * 8.2), Vector3(0.9, 2.0, 0.9))
	var k := ColdLandYardKit.new()
	_container(k, Vector3(CRANE.x, 0, -13.6), -1.0)
	_container(k, Vector3(CRANE.x, 2.52, -13.6), -1.0, false)
	_container(k, Vector3(CRANE.x, 0, -4.0), -1.0)
	_container(k, Vector3(31.4, 0, -4.0), -1.0)
	# (one hangs from its hook)
	var y := 1.9
	_container(k, Vector3(CRANE.x, y, CRANE.z), -1.0, false)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			k.bar(iron, Vector3(CRANE.x, y + 3.75, CRANE.z), Vector3(CRANE.x + s * 2.8, y + 2.5, CRANE.z + t * 1.1), 0.05)
	_stand(CRANE, Vector3(6.0, 2.0, 2.5), 0.0, 0.45)
	k.commit(p)
	_put(here, "half_cargo_crate", 20.4, -13.6, 90.0, 1.0)
	_put(here, "half_supply_cases", 13.6, -17.4, 90.0, 1.0)
	_put(here, "full_crate_stack", 13.6, -21.0, 90.0, 1.0)
	_put(here, "half_ammo_crates", 19.6, -5.0, 0.0, 1.0)
	VetKit.weld(here)


## Three tall tanks of what the store is kept cold with, white with frost.
func _cold_tanks() -> void:
	var k := ColdLandYardKit.new()
	for i in 3:
		var at := Vector3(24.0 + 4.0 * i, 0, -23.0)
		var h: float = [8.6, 8.6, 7.2][i]
		k.pipe(trim, at, at + Vector3(0, 0.35, 0), 1.75, 1.75, 24)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			k.box(iron, Vector3(0.24, 1.1, 0.24), at + Vector3(sin(a) * 1.15, 0.8, cos(a) * 1.15))
		k.turned(frost, at, [[0.0, 0.95], [0.9, 1.02], [1.42, 1.45], [1.42, h - 0.8], [1.1, h - 0.25], [0.5, h], [0.0, h + 0.05]], 24)
		k.shade = false
		for y: float in [1.55, 3.6, 5.7, h - 0.9]:
			k.turned(trim, at, [[1.43, y - 0.09], [1.475, y - 0.07], [1.475, y + 0.07], [1.43, y + 0.09]], 24)
		for s: float in [-0.24, 0.24]:
			k.bar(iron, at + Vector3(s, 0.3, 1.62), at + Vector3(s, h + 0.4, 1.62), 0.05)
		for q in int(h / 0.42):
			k.bar(iron, at + Vector3(-0.24, 0.5 + 0.42 * q, 1.62), at + Vector3(0.24, 0.5 + 0.42 * q, 1.62), 0.035)
		k.shade = true
		k.line(pipe, [at + Vector3(0, h - 0.1, 0), at + Vector3(0, h + 0.7, 0), at + Vector3(0, h + 0.7, -2.6), Vector3(at.x, 5.65, FACE + 2.45)], 0.13)
		p.post(at, 1.85)
		l.under(at, Vector2(3.2, 3.2), 0.0, 0.8, 0.8)
		l.wash(at + Vector3(0, h - 1.0, 1.45), Vector3.BACK, Vector2(2.6, 6.0), Color("a8d0ff"), 0.10)
		l.puffs(at + Vector3(0, 0.5, 0.6), 5, 1.2, 3.2, Vector3(1.0, 0.3, 2.4), 7.0, Color(0.24, 0.28, 0.38), 0.17, 0.0, 1.5)
	k.pipe(pipe, Vector3(24.0, 0.8, -21.0), Vector3(32.0, 0.8, -21.0), 0.13)
	k.commit(p)


# ================================================================ west: droids asleep

func _racks() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var at := []
	for z: float in [-9.4, -5.0, 1.4, 5.8]:
		at.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-33.6, 0, z)))
	for z: float in [7.4, 15.6]:
		at.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(33.6, 0, z)))
	var many := []
	for x: Transform3D in at:
		_put(here, "droid_rack/DroidRack", x.origin.x, x.origin.z, rad_to_deg(x.basis.get_euler().y), 1.0, 1.0, Color("8c98b4"))
		for i in 4:
			# (an empty place here and there: that one is lying in the yard)
			if (i * 7 + int(x.origin.z * 10.0)) % 5 != 0:
				many.append(x * Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 2.3 + x.origin.z)), Vector3(-1.2 + 0.8 * i, 0.2, 0.04)))
	VetKit.weld(here)
	var mesh := SoiKit.sleeper(p)
	if mesh == null:
		return
	# (one lot for each wall: how fine they are drawn goes by how near the lot is)
	for side: float in [-1.0, 1.0]:
		var lot := many.filter(func(t: Transform3D) -> bool: return t.origin.x * side > 0.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = lot.size()
		for i in lot.size():
			mm.set_instance_transform(i, lot[i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(m)


# ================================================================ south-west: the haulers' pad

func _hauler() -> void:
	var k := ColdLandYardKit.new()
	# Lamps in the ground round the ring, blue.
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var q := LAND + Vector3(sin(a), 0, cos(a)) * (LAND_R + 0.55)
		k.box(trim, Vector3(0.34, 0.10, 0.34), q + Vector3(0, 0.05, 0), Vector3(0, rad_to_deg(a), 0), Vector2(0.7, 0.7))
		k.box(ColdLandYardKit.lit(Color("63a8ff"), 1.3), Vector3(0.14, 0.05, 0.14), q + Vector3(0, 0.12, 0))
		l.bulb(q + Vector3(0, 0.18, 0), 0.9, Color("4a98ff"), 0.9)
		l.pool(q, Vector2(2.6, 2.6), Color("4a98ff"), 0.10)
	# The hauler: down on four feet, her hatch at the back towards the tubes.
	var ship := Node3D.new()
	p.add_child(ship)
	VetProps.put(ship, "fly_truck", LAND + Vector3(0, 2.62, 0), 180.0)
	_stand(LAND, Vector3(3.0, 3.0, 9.6), 0.0, 0.6)
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.7, 2.4]:
			var q := LAND + Vector3(s * 1.05, 0, z)
			k.bar(pipe, q + Vector3(0, 0.05, 0), q + Vector3(-s * 0.15, 1.1, 0), 0.20)
			k.box(trim, Vector3(0.62, 0.10, 0.62), q + Vector3(0, 0.05, 0))
	# What holds her there, and what feeds her: clamps, a pump, a hose on the ground.
	for s: float in [-1.0, 1.0]:
		var q := LAND + Vector3(s * 3.6, 0, 0)
		k.box(trim, Vector3(0.9, 0.5, 1.2), q + Vector3(0, 0.25, 0), Vector3.ZERO, Vector2(0.8, 0.8))
		k.bar(pipe, q + Vector3(0, 0.45, 0), q + Vector3(s * 0.5, 1.7, 0), 0.24)
		k.bar(pipe, q + Vector3(s * 0.5, 1.65, 0), q + Vector3(s * 0.1, 2.3, 0), 0.18)
		_stand(q, Vector3(1.0, 1.5, 1.3))
	var pump := LAND + Vector3(7.8, 0, -2.0)
	k.box(trim, Vector3(1.3, 0.2, 1.3), pump + Vector3(0, 0.1, 0))
	k.box(gate, Vector3(0.9, 1.9, 0.8), pump + Vector3(0, 1.1, 0))
	k.box(trim, Vector3(1.05, 0.16, 0.95), pump + Vector3(0, 2.1, 0))
	k.pipe(iron, pump + Vector3(-0.62, 0.95, 0), pump + Vector3(-0.44, 0.95, 0), 0.42, -1.0, 18)
	k.shade = false
	k.box(ColdLandYardKit.lit(Color("7fc4ff"), 0.9), Vector3(0.5, 0.22, 0.03), pump + Vector3(0, 1.62, 0.41))
	k.shade = true
	_stand(pump, Vector3(1.3, 2.0, 1.3))
	var pts := [Vector3(-0.62, 0.7, 0.0), Vector3(-1.1, 0.09, 0.2), Vector3(-1.9, 0.07, 1.0), Vector3(-2.7, 0.07, 1.3), Vector3(-3.5, 0.07, 0.7), Vector3(-4.6, 0.07, 0.4), Vector3(-5.6, 0.07, 1.1), Vector3(-6.1, 0.35, 1.3), Vector3(-6.45, 1.35, 1.3)]
	_hose(k, pts.map(func(q: Vector3) -> Vector3: return pump + q), 0.062, 26)
	# Containers and a loader's load beside her.
	_container(k, Vector3(-30.0, 0, 13.0), 1.0)
	_container(k, Vector3(-30.0, 2.52, 13.0), 1.0, false)
	_container(k, Vector3(-30.0, 0, 16.0), 1.0)
	_container(k, Vector3(-19.0, 0, 23.0), 1.0)
	_container(k, Vector3(-19.0, 2.52, 23.0), 1.0, false)
	_container(k, Vector3(-26.0, 0, 23.0), 1.0)
	k.commit(p)
	var here := Node3D.new()
	p.add_child(here)
	_put(here, "half_cargo_crate", -14.2, 15.6, 90.0)
	_put(here, "half_supply_cases", -14.4, 19.0, 90.0)
	_put(here, "full_crate_stack", -13.4, 23.2, 0.0)
	_put(here, "half_drums", -27.4, 4.6, 0.0)
	VetKit.weld(here)


# ================================================================ east: power

func _power() -> void:
	var here := Node3D.new()
	p.add_child(here)
	_put(here, "full_generator", 18.0, 2.0, 180.0, 1.15)
	_put(here, "full_generator", 22.4, 2.0, 180.0, 1.15)
	_put(here, "full_fuel_tank", 18.0, 6.0, 0.0, 1.15)
	_put(here, "full_silo", 23.0, 6.0, 0.0, 1.25)
	_put(here, "full_silo", 25.6, 6.0, 0.0, 1.25)
	_put(here, "half_power_cabinets", 27.2, 2.0, 90.0, 1.1)
	_put(here, "half_drums", 14.4, 5.0, 90.0)
	_put(here, "half_pipes", 30.0, 3.0, 90.0)
	_put(here, "pipes/Bank", 20.2, 4.0, 0.0, 1.0, 0.0)
	VetKit.weld(here)
	var k := ColdLandYardKit.new()
	# (the fat cable from the generators to the store)
	k.shade = false
	for s: float in [0.0, 0.17]:
		_hose(k, [Vector3(20.2 + s, 0.30, 1.4), Vector3(20.2 + s, 0.05, 0.4), Vector3(20.6 + s, 0.05, -1.4), Vector3(21.5 + s, 0.05, -4.0), Vector3(21.8 + s * 0.8, 0.05, -9.0), Vector3(21.5 + s, 0.05, -15.0), Vector3(21.3 + s, 0.05, -21.0), Vector3(21.7 + s, 0.05, -25.4), Vector3(22.7 + s, 0.05, -27.6), Vector3(22.8 + s, 0.05, FACE + 0.3)], 0.05, 56, 6)
	k.box(trim, Vector3(0.7, 0.5, 0.4), Vector3(22.9, 0.25, FACE + 0.2))
	k.commit(p)
	l.puffs(Vector3(18.8, 3.2, 2.0), 6, 0.35, 2.0, Vector3(1.5, 4.0, 0.6), 4.0, Color(0.07, 0.07, 0.09), 0.40, 0.0, 0.1)


# ================================================================ south-east: a tank of theirs, stores under a net

func _stores() -> void:
	var here := Node3D.new()
	p.add_child(here)
	_put(here, "aat", 20.4, 13.0, -90.0, 1.0, 0.85, Color("42527c"))
	_put(here, "camo_net/NetGreen", 22.0, 21.0, 0.0, 1.35, 0.0, Color("5a6480"))
	for e in [["full_crate_stack", 20.4, 20.2, 0.0], ["full_tarp_cargo", 24.0, 20.2, 0.0], ["half_ammo_crates", 20.4, 22.6, 0.0], ["half_ammo_crates", 24.0, 22.6, 0.0]]:
		_put(here, e[0], e[1], e[2], e[3])
	_put(here, "half_tarp_cargo", 14.4, 23.0, 90.0)
	_put(here, "half_supply_cases", 14.4, 10.0, 90.0)
	for z: float in [18.6, 23.4]:
		for x: float in [18.0, 26.0]:
			p.post(Vector3(x, 0, z), 0.2)
	VetKit.weld(here)
	var k := ColdLandYardKit.new()
	_container(k, Vector3(30.0, 0, 26.4), -1.0)
	_container(k, Vector3(30.0, 2.52, 26.4), -1.0, false)
	# The hut of whoever opens the gate.
	var at := Vector3(10.6, 0, 26.4)
	k.box(trim, Vector3(3.2, 0.2, 3.2), at + Vector3(0, 0.1, 0))
	k.box(wall, Vector3(2.8, 1.1, 2.8), at + Vector3(0, 0.75, 0))
	k.box(wall, Vector3(2.8, 0.5, 2.8), at + Vector3(0, 2.75, 0))
	k.box(trim, Vector3(3.5, 0.22, 3.5), at + Vector3(0, 3.1, 0))
	k.shade = false
	k.box(deep, Vector3(2.6, 1.3, 2.6), at + Vector3(0, 1.9, 0))
	k.shade = true
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(trim, Vector3(0.2, 2.9, 0.2), at + Vector3(x * 1.34, 1.55, z * 1.34))
	for out: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		l.pane(at + out * 1.32 + Vector3(0, 1.9, 0), out, Vector2(2.4, 1.14), ColdLandYardLights.WARM, 0.75, 0.0, 2)
	l.pool(at + Vector3(0, 0, -2.6), Vector2(5.0, 4.0), ColdLandYardLights.WARM, 0.12)
	_stand(at, Vector3(3.2, 3.0, 3.2))
	# ... and his barrier, up.
	k.box(trim, Vector3(0.5, 1.1, 0.5), Vector3(8.2, 0.55, 26.4))
	k.bar(pipe, Vector3(8.2, 1.0, 26.4), Vector3(7.2, 6.4, 26.4), 0.14)
	p.post(Vector3(8.2, 0, 26.4), 0.4)
	k.commit(p)


# ================================================================ lamps on masts, and cables

func _masts() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var k := ColdLandYardKit.new()
	# [x, z, how high, the way its lamps look (degrees, 0 = south)]
	for e in [[-13.2, 6.0, 9.7, 121.0], [-13.4, -15.0, 11.4, -130.0], [13.4, -6.0, 9.4, 155.0], [13.4, 17.0, 9.7, 60.0]]:
		var k_ := float(e[2]) / 5.19
		_put(here, "floodlights/Mast", e[0], e[1], e[3], k_, 0.0, Color("8a96b2"))
		k.pipe(trim, Vector3(e[0], 0, e[1]), Vector3(e[0], 1.1, e[1]), 0.34, 0.20, 12)
		k.pipe(trim, Vector3(e[0], 0, e[1]), Vector3(e[0], 0.18, e[1]), 0.62, -1.0, 12)
		p.post(Vector3(e[0], 0, e[1]), 0.4)
		l.under(Vector3(e[0], 0, e[1]), Vector2(1.0, 1.0), 0.0, 0.7, 0.4)
		var yaw := deg_to_rad(float(e[3]))
		var out := Vector3(sin(yaw), 0, cos(yaw))
		l.bulb(Vector3(e[0], float(e[2]) - 0.7, e[1]) + out * 0.4, 5.2, Color("d6e4ff"), 0.85)
	VetKit.weld(here)
	k.shade = false
	k.hang(iron, Vector3(-13.4, 11.0, -15.0), Vector3(-14.0, 12.6, FACE + 1.0), 1.1, 0.03)
	k.hang(iron, Vector3(-13.4, 11.0, -15.0), Vector3(-13.2, 9.4, 6.0), 1.6, 0.03, 16)
	k.hang(iron, Vector3(-13.4, 10.6, -15.0), Vector3(-34.9, 12.2, -12.5), 1.5, 0.03, 14)
	k.hang(iron, Vector3(13.4, 9.1, -6.0), Vector3(14.0, 12.6, FACE + 1.0), 1.7, 0.03, 16)
	k.hang(iron, Vector3(13.4, 9.1, -6.0), Vector3(13.4, 9.4, 17.0), 1.2, 0.03, 12)
	k.hang(iron, Vector3(13.4, 9.4, 17.0), Vector3(34.9, 12.2, 11.0), 1.5, 0.03, 14)
	k.commit(p)


# ================================================================ who lies there

func _down() -> void:
	var here := Node3D.new()
	p.add_child(here)
	for e in DOWN:
		var n := p.wreck(e[0], e[1], e[2], e[3], "", true)
		n.reparent(here)
		# (flat on the ground: the dark under them does for a shadow)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.under(Vector3(e[1], 0, e[2]), Vector2(1.0, 0.8), e[3], 0.7, 0.45)
		p.post(Vector3(e[1], 0, e[2]), 0.45)
	VetKit.weld(here)
