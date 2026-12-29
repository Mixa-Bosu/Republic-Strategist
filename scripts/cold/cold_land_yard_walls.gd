class_name ColdLandYardWalls
extends RefCounted
## What stands round the yard behind Cold Store Nine: the back of the store with
## its loading doors, cells and machines, his floors on top with the pad his ship
## stood on, the walls with the wire and the guard towers, the gate, and the
## rest of the prison further off.
##
## The bays of the store's wall are 7 m wide: a buttress at 14, 21, 28 and 35 m on
## either side of the door. West (-x) are the cells and the gallery, east the
## cooling plant.

const FACE := ColdLandYard.FACE
const LOWER := ColdLandYard.LOWER
const UPPER := ColdLandYard.UPPER
const ROOF := ColdLandYard.ROOF
const PAD := ColdLandYard.PAD
const DOOR := Vector2(6.0, 4.6)              ## the loading door you came out of
const BAY := Vector3(-17.5, 3.8, 3.6)        ## the one that stands half open: x, how wide, how high
const GALLERY := 6.0
const DEEP := 2.4                            ## how far the gallery stands out
const SIDE := 35.5                           ## the inner face of the walls to the west and east
const HIGH := 14.0
const SOUTH := 30.5                          ## ... and of the one with the gate in it
const PAD_R := 10.6

## The buildings further off: the same black steel, and cells behind it. COLOR.r:
## how many of its windows burn (0: it has none).
const FAR := "
shader_type spatial;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 col = vec3(0.050, 0.060, 0.088);
varying vec3 wp;
varying vec3 wn;
varying float cells;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	cells = COLOR.r;
}
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec3 w = abs(wn);
	vec2 q = w.y > 0.6 ? wp.xz : (w.x > w.z ? wp.zy : wp.xy);
	float d = dot(texture(g, q * 0.045).rgb, vec3(0.333));
	vec2 s = vec2(7.0, 3.4);
	vec2 f = abs(fract(q / s) - 0.5) * s;
	vec2 wd = fwidth(q) + 0.004;
	vec2 e = smoothstep(s * 0.5 - 0.05 - wd, s * 0.5 - 0.03 + wd * 0.2, f);
	ALBEDO = col * (0.6 + 0.9 * d) * (0.88 + 0.24 * h(floor(q / s))) * (1.0 - 0.6 * max(e.x, e.y) * clamp(0.12 / max(wd.x, wd.y), 0.0, 1.0));
	ROUGHNESS = 0.42;
	METALLIC = 0.45;
	vec3 glow = vec3(0.0);
	if (cells > 0.01 && w.y < 0.5) {
		vec2 c = vec2(1.75, 3.4);
		vec2 id = floor(q / c);
		vec2 u = (fract(q / c) - 0.5) * c;
		vec2 a = smoothstep(vec2(0.19, 0.80) + wd * 0.7, vec2(0.19, 0.80) - wd * 0.7, abs(u));
		float n = h(id + 3.0);
		// (every fourth column is wall, and whole stretches of a floor are dark)
		float on = step(1.0 - cells, n) * step(0.5, mod(id.x, 4.0)) * step(0.35, h(vec2(floor(id.x / 4.0), id.y) + 9.0));
		vec3 tint_ = mix(vec3(0.62, 0.76, 1.0), vec3(1.0, 0.72, 0.42), step(0.86, h(id + 17.0)));
		glow = tint_ * a.x * a.y * on * (0.22 + 0.75 * h(id + 5.0)) * 0.75;
	}
	EMISSION = glow;
}
"

static var _far_mat: ShaderMaterial

var p: ColdLand
var l: ColdLandYardLights
var r := RandomNumberGenerator.new()
var whole := false                           ## nobody has fired at it yet: no hole in the east wall (ColdYardView)
var hose: Node3D                             ## what still swings on the pad after she has gone
var wall := ColdLandYardKit.paint("wall")
var trim := ColdLandYardKit.paint("trim")
var deep := ColdLandYardKit.paint("deep")
var gate := ColdLandYardKit.paint("gate")
var pipe := ColdLandYardKit.paint("pipe")
var iron := ColdLandYardKit.paint("iron")
var lit := ColdLandYardKit.lit(ColdLandYardLights.COLD, 1.5)
var dim := ColdLandYardKit.lit(ColdLandYardLights.COLD, 0.55)


func _init(place: ColdLand, lights: ColdLandYardLights) -> void:
	p = place
	l = lights
	r.seed = 39


func build() -> void:
	_store()
	_cells_side()
	_plant_side()
	_office()
	_pad()
	_sides()
	_gate()
	_towers()
	_beyond()


## Any number of boxes on both sides of the door: s is -1 in the west, +1 in the east.
func _kit() -> ColdLandYardKit:
	return ColdLandYardKit.new()


# ================================================================ the store's wall

func _store() -> void:
	for s: float in [-1.0, 1.0]:
		var k := _kit()
		var from := DOOR.x * 0.5
		if s < 0.0:
			# (round the bay that stands open)
			var a := absf(BAY.x) - BAY.y * 0.5
			var b := absf(BAY.x) + BAY.y * 0.5
			_piece(k, s, from, a, 0.0, LOWER)
			_piece(k, s, a, b, BAY.z, LOWER)
			_piece(k, s, b, 36.0, 0.0, LOWER)
		else:
			_piece(k, s, from, 36.0, 0.0, LOWER)
		# the roof over it, its edge, and what stands on that over every buttress
		k.box(trim, Vector3(36.0, 0.6, 9.0), Vector3(s * 18.0, LOWER + 0.3, FACE - 3.2))
		for i in 4:
			var x := s * (14.0 + 7.0 * i)
			k.box(wall, Vector3(1.4, LOWER - 0.9, 1.9), Vector3(x, 0.9 + (LOWER - 0.9) * 0.5, FACE + 0.95), Vector3.ZERO, Vector2(1.0, 0.5), Vector2(0, -0.47))
			k.box(trim, Vector3(1.8, 0.95, 2.3), Vector3(x, 0.475, FACE + 1.15), Vector3.ZERO, Vector2(0.86, 0.9), Vector2(0, -0.1))
			k.box(trim, Vector3(1.1, 1.5, 1.7), Vector3(x, LOWER + 1.35, FACE + 0.3), Vector3.ZERO, Vector2(1.0, 0.55), Vector2(0, -0.35))
			p.solid(Vector3(x, 0, FACE + 1.15), Vector3(1.8, 2.0, 2.3))
		k.shade = false
		for i in 3:
			k.rail(iron, Vector3(s * (14.8 + 7.0 * i), LOWER + 0.6, FACE + 0.9), Vector3(s * (20.2 + 7.0 * i), LOWER + 0.6, FACE + 0.9), 1.0, 1.8)
		k.rail(iron, Vector3(s * 5.4, LOWER + 0.6, FACE + 0.9), Vector3(s * 13.2, LOWER + 0.6, FACE + 0.9), 1.0, 1.95)
		k.box(lit, Vector3(35.0, 0.10, 0.06), Vector3(s * 17.6, LOWER - 0.7, FACE + 0.05))
		k.commit(p)
		l.strip(Vector3(s * 5.4, LOWER - 0.75, FACE), Vector3(s * 35.4, LOWER - 0.75, FACE), Vector3.BACK, 4.6, ColdLandYardLights.COLD, 0.50)
		l.strip(Vector3(s * 0.1, LOWER, FACE + 1.32), Vector3(s * 35.4, LOWER, FACE + 1.32), Vector3.BACK, -0.6, ColdLandYardLights.COLD, 0.05)
	_portal()


## A stretch of the wall from |x| = a to b, y0 to y1.
func _piece(k: ColdLandYardKit, s: float, a: float, b: float, y0: float, y1: float) -> void:
	k.box(wall, Vector3(b - a, y1 - y0, 2.0), Vector3(s * (a + b) * 0.5, (y0 + y1) * 0.5, FACE - 1.0))


## The door you came out of: two pylons up to the roof, a hood between them, and
## a lit passage behind it.
func _portal() -> void:
	var k := _kit()
	k.box(wall, Vector3(DOOR.x, LOWER - DOOR.y, 2.0), Vector3(0, (LOWER + DOOR.y) * 0.5, FACE - 1.0))
	for s: float in [-1.0, 1.0]:
		k.box(trim, Vector3(0.5, DOOR.y + 0.4, 0.7), Vector3(s * (DOOR.x * 0.5 + 0.2), (DOOR.y + 0.4) * 0.5, FACE + 0.2))
		k.box(wall, Vector3(1.9, LOWER + 1.6, 2.2), Vector3(s * 4.45, (LOWER + 1.6) * 0.5, FACE + 1.1), Vector3.ZERO, Vector2(0.92, 0.62), Vector2(0, -0.40))
		k.box(trim, Vector3(2.3, 1.0, 2.6), Vector3(s * 4.45, 0.5, FACE + 1.3), Vector3.ZERO, Vector2(0.9, 0.92), Vector2(0, -0.08))
		k.box(trim, Vector3(1.95, 0.35, 1.7), Vector3(s * 4.45, LOWER + 1.7, FACE + 0.75))
		p.solid(Vector3(s * 4.45, 0, FACE + 1.3), Vector3(2.3, 2.0, 2.6))
	k.box(trim, Vector3(DOOR.x + 0.9, 0.5, 0.7), Vector3(0, DOOR.y + 0.25, FACE + 0.2))
	k.box(trim, Vector3(DOOR.x + 1.0, 0.45, 3.4), Vector3(0, 6.75, FACE + 1.7), Vector3.ZERO, Vector2(1.0, 0.94), Vector2(0, -0.1))
	k.box(wall, Vector3(DOOR.x + 0.8, 1.45, 0.5), Vector3(0, 5.75, FACE + 0.25))
	# (the leaves, slid open to either side of the passage, and the passage)
	k.box(deep, Vector3(DOOR.x, DOOR.y, 0.1), Vector3(0, DOOR.y * 0.5, FACE - 9.0))
	k.box(wall, Vector3(DOOR.x, 0.1, 8.0), Vector3(0, DOOR.y, FACE - 5.0))
	k.box(ColdLand.steel("floor"), Vector3(DOOR.x, 0.2, 9.0), Vector3(0, -0.1, FACE - 4.5))
	k.shade = false
	for s: float in [-1.0, 1.0]:
		k.box(wall, Vector3(0.1, DOOR.y, 7.0), Vector3(s * DOOR.x * 0.5, DOOR.y * 0.5, FACE - 5.5))
		k.box(gate, Vector3(0.45, DOOR.y - 0.1, 0.32), Vector3(s * (DOOR.x * 0.5 - 0.2), DOOR.y * 0.5, FACE - 0.7))
		k.box(lit, Vector3(0.05, 0.05, 7.6), Vector3(s * (DOOR.x * 0.5 - 0.1), DOOR.y - 0.3, FACE - 5.0))
		for i in 3:
			k.box(trim, Vector3(0.22, DOOR.y, 0.3), Vector3(s * (DOOR.x * 0.5 - 0.1), DOOR.y * 0.5, FACE - 2.6 - 2.2 * i))
		# two lines of light up the wall over the hood, one down each pylon
		k.box(lit, Vector3(0.07, 4.1, 0.05), Vector3(s * 2.0, 9.15, FACE + 0.04))
		k.box(lit, Vector3(0.06, 3.0, 0.05), Vector3(s * 4.45, 2.9, FACE + 2.13), Vector3(-7.2, 0, 0))
		l.wash(Vector3(s * 2.0, 11.6, FACE), Vector3.BACK, Vector2(3.6, 6.4), ColdLandYardLights.COLD, 0.08)
		# (warning lamps, turning since the first shell)
		k.box(trim, Vector3(0.34, 0.12, 0.34), Vector3(s * 3.3, 7.04, FACE + 2.9))
		k.box(ColdLandYardKit.lit(Color("ff7a2a"), 0.8), Vector3(0.20, 0.24, 0.20), Vector3(s * 3.3, 7.20, FACE + 2.9))
		var when := 0.0 if s < 0.0 else PI
		l.bulb(Vector3(s * 3.3, 7.22, FACE + 2.9), 3.4, Color("ff6a1e"), 1.0, 1.0, when)
		l.wash(Vector3(s * 4.45, 10.6, FACE + 1.45), Vector3.BACK, Vector2(1.8, 7.0), Color("ff6a1e"), 0.30, when)
		l.pool(Vector3(s * 4.2, 0, FACE + 4.6), Vector2(8.0, 7.0), Color("ff6a1e"), 0.10, when)
	k.box(lit, Vector3(DOOR.x + 0.2, 0.05, 0.08), Vector3(0, 6.50, FACE + 3.2))
	k.box(ColdLandYardKit.lit(ColdLandYardLights.COLD, 0.9), Vector3(3.0, 0.03, 1.6), Vector3(0, 6.51, FACE + 1.9))
	k.box(ColdLandYardKit.lit(ColdLandYardLights.COLD, 0.7), Vector3(2.6, 0.05, 0.06), Vector3(0, DOOR.y - 0.5, FACE - 8.9))
	k.commit(p)
	l.pool(Vector3(0, 0, FACE + 3.4), Vector2(11.0, 9.0), ColdLandYardLights.COLD, 0.20)
	l.wash(Vector3(0, DOOR.y - 0.4, FACE - 8.93), Vector3.BACK, Vector2(6.4, 4.4), ColdLandYardLights.COLD, 0.22)
	l.puffs(Vector3(0, 0.5, FACE - 0.6), 9, 1.0, 3.2, Vector3(0.4, 0.5, 6.5), 7.0, Color(0.20, 0.23, 0.32), 0.16, 0.0, 2.2)


## A row of tall slits, bars before them: the cells. x0 and x1: from where to where.
func _slits(k: ColdLandYardKit, x0: float, x1: float, y0: float, y1: float, n: int, burn := 0.55, z := FACE) -> void:
	var way := (x1 - x0) / n
	k.shade = false
	k.box(trim, Vector3(x1 - x0 + 0.3, 0.20, 0.42), Vector3((x0 + x1) * 0.5, y0 - 0.10, z + 0.21))
	k.box(trim, Vector3(x1 - x0 + 0.3, 0.20, 0.42), Vector3((x0 + x1) * 0.5, y1 + 0.10, z + 0.21))
	for i in n + 1:
		k.box(trim, Vector3(0.24, y1 - y0, 0.36), Vector3(x0 + way * i, (y0 + y1) * 0.5, z + 0.18))
	for i in n:
		var x := x0 + way * (i + 0.5)
		var u := r.randf()
		var how := 0.0 if u < burn else (1.0 if u < burn + 0.10 else 2.0)
		var warm := r.randf() < 0.16
		var col := ColdLandYardLights.WARM if warm else ColdLandYardLights.COLD
		var power := r.randf_range(0.30, 0.95)
		var wide := way - 0.52
		k.box(deep, Vector3(way - 0.24, y1 - y0, 0.05), Vector3(x, (y0 + y1) * 0.5, z + 0.02))
		l.pane(Vector3(x, (y0 + y1) * 0.5, z + 0.055), Vector3.BACK, Vector2(wide, y1 - y0 - 0.24), col, power, how)
		k.bar(iron, Vector3(x, y0, z + 0.22), Vector3(x, y1, z + 0.22), 0.05)
		if how < 0.5:
			l.wash(Vector3(x, y0 - 0.2, z), Vector3.BACK, Vector2(way * 1.3, 1.1), col, 0.10 * power)
	for u: float in [0.33, 0.66]:
		k.bar(iron, Vector3(x0, lerpf(y0, y1, u), z + 0.22), Vector3(x1, lerpf(y0, y1, u), z + 0.22), 0.05)
	k.shade = true


## A loading door, shut: a frame and a shutter in slats.
func _shutter(k: ColdLandYardKit, x: float, wide: float, high: float, down := 0.0, z := FACE) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(trim, Vector3(0.45, high + 0.4, 0.75), Vector3(x + s * (wide * 0.5 + 0.22), (high + 0.4) * 0.5, z + 0.36))
		k.box(trim, Vector3(0.36, 1.0, 0.36), Vector3(x + s * (wide * 0.5 + 0.6), 0.5, z + 1.5))
		p.solid(Vector3(x + s * (wide * 0.5 + 0.6), 0, z + 1.5), Vector3(0.4, 1.0, 0.4))
	k.box(trim, Vector3(wide + 0.9, 0.62, 1.0), Vector3(x, high + 0.31, z + 0.48))
	k.shade = false
	var n := roundi((high - down) / 0.40)
	var way := (high - down) / n
	for i in n:
		k.box(gate, Vector3(wide, way - 0.05, 0.16), Vector3(x, down + way * (i + 0.5), z + 0.10), Vector3(4, 0, 0))
	k.box(trim, Vector3(wide, 0.16, 0.24), Vector3(x, down + 0.08, z + 0.12))
	k.box(dim, Vector3(wide * 0.8, 0.05, 0.05), Vector3(x, high + 0.34, z + 0.99))
	k.shade = true


# ================================================================ west: the cells

func _cells_side() -> void:
	var k := _kit()
	var a := -27.6
	var b := -5.9
	var mid := (a + b) * 0.5
	var z := FACE + DEEP
	k.box(trim, Vector3(b - a, 0.22, DEEP), Vector3(mid, GALLERY - 0.11, FACE + DEEP * 0.5))
	for i in 8:
		var x := a + 0.6 + (b - a - 1.2) * i / 7.0
		k.box(iron, Vector3(0.22, 0.95, DEEP - 0.5), Vector3(x, GALLERY - 0.68, FACE + (DEEP - 0.5) * 0.5), Vector3.ZERO, Vector2(1.0, 1.0))
	# The stairs down from it, in front of the third bay.
	var top := Vector3(-20.6, GALLERY, z + 0.72)
	var foot := Vector3(-29.0, 0.0, z + 0.72)
	k.box(trim, Vector3(1.9, 0.22, 1.5), Vector3(-19.7, GALLERY - 0.11, z + 0.74))
	var n := 26
	for i in n:
		var q := top.lerp(foot, (i + 0.5) / n)
		k.box(trim, Vector3(0.36, 0.06, 1.24), Vector3(q.x, q.y + 0.09, q.z))
	for s: float in [-1.0, 1.0]:
		var off := Vector3(0, 0, s * 0.66)
		k.bar(iron, top + off + Vector3(0, -0.12, 0), foot + off + Vector3(0, 0.02, 0), 0.10, 0.34)
	k.bar(iron, Vector3(-24.8, 0, z + 0.72), Vector3(-24.8, 2.75, z + 0.72), 0.22)
	k.shade = false
	for s: float in [-1.0, 1.0]:
		k.rail(iron, top + Vector3(0, 0, s * 0.66), foot + Vector3(0, 0, s * 0.66), 1.05, 1.7)
	k.rail(iron, Vector3(a, GALLERY, z - 0.07), Vector3(-20.6, GALLERY, z - 0.07), 1.05, 1.75)
	k.rail(iron, Vector3(-18.75, GALLERY, z - 0.07), Vector3(b, GALLERY, z - 0.07), 1.05, 1.75)
	k.rail(iron, Vector3(-18.75, GALLERY, z), Vector3(-18.75, GALLERY, z + 1.45), 1.05, 1.45)
	k.rail(iron, Vector3(-20.6, GALLERY, z + 1.45), Vector3(-18.75, GALLERY, z + 1.45), 1.05, 1.9)
	for x: float in [a, b]:
		k.rail(iron, Vector3(x, GALLERY, FACE + 0.1), Vector3(x, GALLERY, z - 0.07), 1.05, 2.2)
	k.box(dim, Vector3(b - a - 0.4, 0.05, 0.05), Vector3(mid, GALLERY - 0.18, z + 0.02))
	k.shade = true
	l.strip(Vector3(a, GALLERY, z), Vector3(b, GALLERY, z), Vector3.BACK, 0.22, ColdLandYardLights.COLD, 0.2)
	p.solid(Vector3(-24.8, 0, z + 0.72), Vector3(8.4, 3.0, 1.5))
	# Doors and cells on the gallery.
	for e in [[-9.55, 5.9, 13.3], [-17.5, 14.7, 20.3], [-24.5, 21.7, 27.3]]:
		var x: float = e[0]
		_door(k, x, GALLERY, FACE)
		_slits(k, -float(e[2]) + 0.2, x - 1.15, 7.0, 10.3, 2)
		_slits(k, x + 1.15, -float(e[1]) - 0.2, 7.0, 10.3, 2)
	_slits(k, -34.0, -29.0, 7.0, 10.3, 5, 0.7)
	_slits(k, -34.0, -29.0, 2.2, 4.6, 5, 0.4)
	# Under it: a door that is shut, one half open with the light on behind it, a store of tubes in the third.
	_shutter(k, -9.55, 4.2, 4.0)
	_shutter(k, BAY.x, BAY.y, BAY.z, 1.55)
	l.wall_lamp(k, Vector3(-9.55, 5.35, FACE), Vector3.BACK, ColdLandYardLights.COLD, 1.0, 5.3, 6.0)
	_open_bay(k)
	k.commit(p)


## A door for one man, its lamp and its frame, on a floor at y.
func _door(k: ColdLandYardKit, x: float, y: float, z: float, col := ColdLandYardLights.COLD) -> void:
	k.shade = false
	for s: float in [-1.0, 1.0]:
		k.box(trim, Vector3(0.20, 2.4, 0.42), Vector3(x + s * 0.72, y + 1.2, z + 0.21))
	k.box(trim, Vector3(1.64, 0.22, 0.42), Vector3(x, y + 2.45, z + 0.21))
	k.box(gate, Vector3(1.24, 2.34, 0.10), Vector3(x, y + 1.17, z + 0.05))
	k.box(deep, Vector3(0.62, 0.20, 0.03), Vector3(x, y + 1.72, z + 0.11))
	k.box(ColdLandYardKit.lit(Color("ff5136"), 0.9), Vector3(0.05, 0.12, 0.03), Vector3(x + 0.72, y + 1.25, z + 0.43))
	k.shade = true
	l.wall_lamp(k, Vector3(x, y + 3.05, z), Vector3.BACK, col, 0.75, 3.0, 3.0)


## What you see under the half-raised shutter: a lit hold, and tubes waiting in it.
func _open_bay(k: ColdLandYardKit) -> void:
	var x := BAY.x
	var z := FACE - 5.0
	k.shade = false
	k.box(wall, Vector3(BAY.y, BAY.z, 0.1), Vector3(x, BAY.z * 0.5, z))
	k.box(ColdLand.steel("floor"), Vector3(BAY.y, 0.2, 5.0), Vector3(x, -0.1, FACE - 2.5))
	k.box(deep, Vector3(BAY.y, 0.1, 5.0), Vector3(x, BAY.z + 0.05, FACE - 2.5))
	for s: float in [-1.0, 1.0]:
		k.box(wall, Vector3(0.1, BAY.z, 5.0), Vector3(x + s * BAY.y * 0.5, BAY.z * 0.5, FACE - 2.5))
		k.box(lit, Vector3(0.05, 0.05, 4.6), Vector3(x + s * (BAY.y * 0.5 - 0.1), 2.9, FACE - 2.5))
	k.box(lit, Vector3(2.8, 0.08, 0.05), Vector3(x, 1.25, z + 0.08))
	k.shade = true
	l.wash(Vector3(x, 3.3, z + 0.06), Vector3.BACK, Vector2(4.4, 4.2), ColdLandYardLights.COLD, 0.55)
	l.pool(Vector3(x, 0, FACE - 2.0), Vector2(5.0, 6.0), ColdLandYardLights.COLD, 0.40)
	l.pool(Vector3(x, 0, FACE + 1.6), Vector2(5.4, 6.4), ColdLandYardLights.COLD, 0.42)
	l.bulb(Vector3(x, 1.2, FACE - 1.0), 4.5, ColdLandYardLights.COLD, 0.22)
	l.puffs(Vector3(x, 0.35, FACE + 0.3), 9, 0.7, 2.6, Vector3(0.5, 0.35, 5.2), 6.0, Color(0.22, 0.26, 0.36), 0.20, 0.0, 1.4)


# ================================================================ east: the cooling plant

func _plant_side() -> void:
	var k := _kit()
	_door(k, 9.4, 0.0, FACE, ColdLandYardLights.WARM)
	_slits(k, 6.4, 13.0, 7.0, 10.3, 6)
	_slits(k, 29.0, 34.0, 7.0, 10.3, 5, 0.3)
	# Three machines that make the cold, each with a duct up and over the roof.
	for i in 3:
		var x := 16.0 + 4.6 * i
		if i == 1:
			x = 19.2
		elif i == 2:
			x = 24.5
		_cooler(k, x)
	# Two pipes along the wall, on brackets out over the buttresses.
	for e in [[4.95, 0.26], [5.65, 0.17]]:
		var y: float = e[0]
		var q: float = e[1]
		k.line(pipe, [Vector3(6.6, y - 4.9, FACE + 2.45), Vector3(6.6, y, FACE + 2.45), Vector3(34.6, y, FACE + 2.45), Vector3(34.6, y, FACE + 0.1)], q)
	for i in 8:
		var x := 8.2 + 3.7 * i
		k.box(iron, Vector3(0.16, 1.5, 0.16), Vector3(x, 5.3, FACE + 2.12))
		k.box(iron, Vector3(0.16, 0.16, 2.6), Vector3(x, 4.60, FACE + 1.3))
	p.solid(Vector3(6.6, 0, FACE + 2.45), Vector3(0.8, 2.0, 0.8))
	k.shade = false
	for x: float in [12.0, 22.0, 30.6]:
		k.pipe(trim, Vector3(x - 0.08, 4.95, FACE + 2.45), Vector3(x + 0.08, 4.95, FACE + 2.45), 0.36, -1.0, 14)
	k.commit(p)
	l.wall_lamp(k, Vector3(17.5, 6.3, FACE), Vector3.BACK, ColdLandYardLights.COLD, 0.9, 6.0, 6.0)
	l.wall_lamp(k, Vector3(31.5, 6.3, FACE), Vector3.BACK, ColdLandYardLights.COLD, 0.8, 6.0, 5.0)
	k.commit(p)


## One of them: a tall box on feet, a fan behind a grille on its front, frost on its pipes.
func _cooler(k: ColdLandYardKit, x: float) -> void:
	var z := FACE + 1.35
	k.box(trim, Vector3(2.5, 0.25, 2.6), Vector3(x, 0.125, z))
	k.box(wall, Vector3(2.3, 3.0, 2.3), Vector3(x, 1.75, z), Vector3.ZERO, Vector2(1.0, 0.9), Vector2(0, -0.1))
	k.box(trim, Vector3(2.4, 0.18, 2.3), Vector3(x, 3.30, z - 0.05))
	# (the duct: up, and over the edge of the roof)
	k.box(gate, Vector3(1.25, LOWER - 3.2, 0.95), Vector3(x, 3.3 + (LOWER - 3.2) * 0.5, FACE + 0.52))
	k.box(gate, Vector3(1.25, 1.1, 1.9), Vector3(x, LOWER + 1.1, FACE + 0.55))
	k.box(trim, Vector3(1.4, 1.25, 0.16), Vector3(x, LOWER + 1.1, FACE + 1.5))
	k.shade = false
	for y: float in [4.6, 7.0, 9.4]:
		k.box(trim, Vector3(1.40, 0.14, 1.06), Vector3(x, y, FACE + 0.55))
	k.pipe(trim, Vector3(x, 1.85, z + 1.0), Vector3(x, 1.85, z + 1.18), 0.98, 0.98, 24)
	k.pipe(deep, Vector3(x, 1.85, z + 1.10), Vector3(x, 1.85, z + 1.20), 0.86, 0.86, 24)
	k.pipe(trim, Vector3(x, 1.85, z + 1.15), Vector3(x, 1.85, z + 1.26), 0.17, 0.12, 12)
	for i in 4:
		var a := PI * i / 4.0 + 0.3
		var o := Vector3(cos(a), sin(a), 0) * 0.86
		k.bar(iron, Vector3(x, 1.85, z + 1.22) - o, Vector3(x, 1.85, z + 1.22) + o, 0.05)
	k.box(ColdLandYardKit.lit(Color("7fc4ff"), 1.0), Vector3(0.5, 0.05, 0.04), Vector3(x + 0.7, 3.06, z + 1.06))
	for i in 5:
		k.box(deep, Vector3(0.9, 0.05, 0.05), Vector3(x, LOWER + 0.72 + 0.18 * i, FACE + 1.58))
	k.shade = true
	p.solid(Vector3(x, 0, z), Vector3(2.5, 3.2, 2.6))
	l.under(Vector3(x, 0, z), Vector2(2.4, 2.5))
	l.wash(Vector3(x, 3.2, z + 1.18), Vector3.BACK, Vector2(2.4, 3.0), Color("9fd0ff"), 0.10)
	l.puffs(Vector3(x + 0.3, 3.5, z + 0.4), 6, 0.5, 2.4, Vector3(1.4, 4.4, 1.6), 4.2, Color(0.24, 0.28, 0.38), 0.26, 0.0, 0.5)
	l.puffs(Vector3(x, LOWER + 1.2, FACE + 1.9), 7, 0.7, 3.6, Vector3(3.0, 5.5, 2.6), 5.0, Color(0.21, 0.23, 0.32), 0.24, 0.0, 0.2)


# ================================================================ his floors, on top of it

func _office() -> void:
	var k := _kit()
	var h := ROOF - LOWER
	var mid := (ROOF + LOWER) * 0.5
	var z := UPPER
	k.box(wall, Vector3(46.0, h, 20.0), Vector3(2.0, mid, z - 10.0))
	k.box(trim, Vector3(48.0, 0.7, 22.0), Vector3(2.0, ROOF - 0.35, z - 10.0))
	for x: float in [-20.4, -13.4, 1.4, 9.0, 16.8, 24.4]:
		k.box(wall, Vector3(1.1, h - 0.7, 1.0), Vector3(x, mid - 0.35, z + 0.5), Vector3.ZERO, Vector2(1.0, 0.6), Vector2(0, -0.2))
	# His window: a deep frame, a sill, a balcony under it with a rail.
	k.box(trim, Vector3(13.8, 0.35, 0.9), Vector3(-6.0, ROOF - 2.35, z + 0.45))
	k.box(trim, Vector3(13.8, 0.35, 0.9), Vector3(-6.0, ROOF - 4.45, z + 0.45))
	k.box(trim, Vector3(14.4, 0.25, 2.3), Vector3(-6.0, ROOF - 5.55, z + 1.15))
	k.shade = false
	for i in 9:
		k.box(iron, Vector3(0.09, 1.8, 0.16), Vector3(-12.5 + 13.0 * i / 8.0, ROOF - 3.4, z + 0.14))
	k.rail(iron, Vector3(-13.1, ROOF - 5.42, z + 2.22), Vector3(1.1, ROOF - 5.42, z + 2.22), 1.0, 1.75)
	for i in 6:
		k.box(iron, Vector3(0.2, 0.9, 1.8), Vector3(-12.4 + 2.56 * i, ROOF - 6.1, z + 0.9), Vector3.ZERO, Vector2.ONE)
	# Offices under it and beside it.
	_slits(k, -12.6, 0.8, LOWER + 1.6, LOWER + 3.4, 11, 0.42, z)
	_slits(k, 2.4, 8.2, ROOF - 4.5, ROOF - 2.3, 5, 0.5, z)
	_slits(k, 10.0, 16.0, ROOF - 4.5, ROOF - 2.3, 5, 0.35, z)
	_slits(k, 17.8, 23.6, ROOF - 4.5, ROOF - 2.3, 5, 0.5, z)
	k.shade = false
	for i in 7:
		k.box(deep, Vector3(5.2, 0.16, 0.24), Vector3(20.6, LOWER + 1.7 + 0.32 * i, z + 0.12), Vector3(24, 0, 0))
	k.box(lit, Vector3(46.0, 0.08, 0.06), Vector3(2.0, ROOF - 0.95, z + 0.05))
	k.rail(iron, Vector3(-21.6, ROOF, z + 0.8), Vector3(-5.6, ROOF, z + 0.8), 1.0, 2.0)
	k.rail(iron, Vector3(16.0, ROOF, z + 0.8), Vector3(25.6, ROOF, z + 0.8), 1.0, 2.0)
	k.shade = true
	l.pane(Vector3(-6.0, ROOF - 3.4, z + 0.06), Vector3.BACK, Vector2(13.0, 1.7), Color("d4e4ff"), 1.25)
	l.wash(Vector3(-6.0, ROOF - 4.6, z), Vector3.BACK, Vector2(15.0, 2.6), ColdLandYardLights.COLD, 0.10)
	l.strip(Vector3(-20.9, ROOF - 1.0, z), Vector3(24.9, ROOF - 1.0, z), Vector3.BACK, 4.0, ColdLandYardLights.COLD, 0.42)
	k.commit(p)
	_on_the_roofs()


## Masts, a dish, chimneys, boxes: what stands on the roofs, dark against the sky.
func _on_the_roofs() -> void:
	var k := _kit()
	# (the mast is a model with some thousand struts: no shadow of it falls into the yard)
	var things := Node3D.new()
	p.add_child(things)
	VetProps.put(things, "mast", Vector3(-15.0, ROOF - 0.05, UPPER - 9.0), 20.0, 0.92)
	VetKit.weld(things)
	for m in things.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.bulb(Vector3(-15.0, ROOF + 22.3, UPPER - 8.8), 2.0, Color("ff3626"), 1.0, 2.0, 0.0)
	l.bulb(Vector3(-15.0, ROOF + 13.0, UPPER - 8.0), 1.3, Color("ff3626"), 0.8, 2.0, 0.5)
	# A dish on a turned foot, looking up and away.
	var at := Vector3(-19.4, ROOF, UPPER - 1.2)
	k.pipe(trim, at, at + Vector3(0, 1.9, 0), 0.45, 0.30)
	k.box(iron, Vector3(0.9, 0.8, 0.8), at + Vector3(0, 2.1, 0))
	k.commit(p)
	var dish := Node3D.new()
	p.add_child(dish)
	dish.position = at + Vector3(0, 2.6, 0)
	dish.rotation_degrees = Vector3(58, -140, 0)
	var d := _kit()
	d.turned(ColdLandYardKit.paint("pipe"), Vector3.ZERO, [[0.0, 0.0], [0.9, 0.10], [1.7, 0.42], [2.35, 0.95]], 26)
	d.turned(ColdLandYardKit.paint("iron"), Vector3.ZERO, [[2.35, 0.95], [2.30, 1.02], [1.62, 0.50], [0.86, 0.18], [0.0, 0.08]], 26)
	for i in 3:
		var a := TAU * i / 3.0
		d.bar(iron, Vector3(sin(a) * 1.9, 0.62, cos(a) * 1.9), Vector3(0, 2.1, 0), 0.06)
	d.box(trim, Vector3(0.3, 0.45, 0.3), Vector3(0, 2.1, 0))
	d.commit(dish)
	# On the low roof, before his floors: chimneys that steam, boxes, ducts.
	for e in [[-26.5, 3.4, 0.62], [-28.6, 2.6, 0.45], [-32.0, 3.0, 0.5], [30.5, 3.2, 0.55]]:
		var q := Vector3(e[0], LOWER + 0.6, FACE - 4.2)
		var h: float = e[1]
		var w: float = e[2]
		k.pipe(gate, q, q + Vector3(0, h, 0), w)
		k.pipe(trim, q + Vector3(0, h - 0.25, 0), q + Vector3(0, h, 0), w * 1.25)
		l.puffs(q + Vector3(0, h + 0.3, 0), 9, w * 1.6, w * 8.5, Vector3(5.0, 11.0, 2.0), 7.5, Color(0.19, 0.20, 0.29), 0.32, 0.0, 0.15)
	for e in [[-23.4, 2.6, 1.5, 2.4], [-12.0, 2.2, 1.1, 1.6], [9.5, 3.0, 1.2, 1.8], [27.4, 2.4, 1.9, 2.2], [33.4, 2.0, 1.3, 2.0]]:
		k.box(trim, Vector3(e[1], e[2], e[3]), Vector3(e[0], LOWER + 0.6 + float(e[2]) * 0.5, FACE - 3.6))
	k.line(pipe, [Vector3(-34.5, LOWER + 1.1, FACE - 1.8), Vector3(-14.4, LOWER + 1.1, FACE - 1.8), Vector3(-14.4, LOWER + 1.1, UPPER)], 0.24)
	k.commit(p)


## The pad his ship stood on: it stands out over the edge of the roof, on struts,
## blue lamps round its rim, an arm with a hose beside it.
func _pad() -> void:
	var k := _kit()
	var at := Vector3(PAD.x, ROOF, PAD.z)
	k.turned(trim, at, [[PAD_R - 0.9, -1.25], [PAD_R, -0.62], [PAD_R, 0.02], [PAD_R - 0.35, 0.02]], 40)
	k.turned(ColdLandYardKit.paint("wall"), at, [[0.0, 0.021], [PAD_R - 0.35, 0.02]], 40)
	k.turned(deep, at, [[PAD_R - 0.9, -1.25], [2.0, -1.25]], 40)
	for i in 5:
		var x := PAD.x + (i - 2) * 3.2
		var out := sqrt(PAD_R * PAD_R - pow(x - PAD.x, 2.0)) - 1.4
		k.bar(trim, Vector3(x, ROOF - 5.0, UPPER - 0.1), Vector3(x, ROOF - 1.1, PAD.z + out), 0.42)
	k.shade = false
	k.turned(ColdLandYardKit.lit(Color("63a8ff"), 1.3), at, [[PAD_R + 0.012, -0.34], [PAD_R + 0.012, -0.24]], 40)
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		var q := at + Vector3(sin(a) * (PAD_R - 0.18), 0.0, cos(a) * (PAD_R - 0.18))
		k.box(trim, Vector3(0.24, 0.2, 0.24), q + Vector3(0, 0.1, 0))
		if cos(a) > -0.55:
			l.bulb(q + Vector3(0, 0.26, 0), 1.35, Color("4a98ff"), 0.95)
	k.shade = true
	# Three claws at the rim that held her down, open now.
	for i in 3:
		var a: float = [-0.62, 0.05, 0.72][i]
		var o := Vector3(sin(a), 0, cos(a))
		var q := at + o * (PAD_R - 1.5)
		k.box(trim, Vector3(0.7, 0.8, 0.7), q + Vector3(0, 0.4, 0))
		k.bar(pipe, q + Vector3(0, 0.6, 0), q + o * 0.5 + Vector3(0, 1.9, 0), 0.28)
		k.bar(pipe, q + o * 0.5 + Vector3(0, 1.85, 0), q - o * 0.15 + Vector3(0, 2.5, 0), 0.22)
	# The mast of the fuel arm.
	var m := Vector3(17.6, ROOF, PAD.z + 2.6)
	k.box(trim, Vector3(1.6, 1.2, 1.6), m + Vector3(0, 0.6, 0))
	for s: float in [-1.0, 1.0]:
		k.bar(pipe, m + Vector3(s * 0.45, 1.0, 0), m + Vector3(s * 0.45, 8.6, 0), 0.20)
	for i in 6:
		var y := 1.4 + 1.2 * i
		k.bar(iron, m + Vector3(-0.45, y, 0), m + Vector3(0.45, y + 1.2, 0), 0.10)
		k.bar(iron, m + Vector3(-0.45, y, 0), m + Vector3(0.45, y, 0), 0.10)
	k.box(trim, Vector3(1.3, 0.5, 0.7), m + Vector3(0, 8.7, 0))
	k.commit(p)
	l.bulb(m + Vector3(0, 9.3, 0), 1.6, Color("ff3626"), 0.9, 2.0, 0.9)
	# (the arm itself, thrown back when she left: it still swings)
	hose = Node3D.new()
	hose.position = m + Vector3(0, 8.2, 0)
	p.add_child(hose)
	var h := _kit()
	h.shade = false
	h.bar(pipe, Vector3.ZERO, Vector3(-4.4, 1.1, 0), 0.30, 0.42)
	h.bar(iron, Vector3(0.0, 1.3, 0), Vector3(-4.2, 1.2, 0), 0.07)
	h.bar(pipe, Vector3.ZERO, Vector3(1.7, -0.1, 0), 0.5, 0.6)
	h.hang(iron, Vector3(-4.3, 1.0, 0), Vector3(-0.6, -3.2, 0.1), 1.9, 0.09, 14)
	h.box(trim, Vector3(0.36, 0.7, 0.36), Vector3(-0.6, -3.4, 0.1))
	h.commit(hose)


# ================================================================ the walls round the yard

func _sides() -> void:
	for s: float in [-1.0, 1.0]:
		for part in 2:
			var k := _kit()
			var z0 := -34.0 if part == 0 else 0.0
			var z1 := 0.0 if part == 0 else 33.0
			var out := Vector3(-s, 0, 0)
			var x := s * (SIDE + 1.5)
			if s > 0.0 and part == 0 and not whole:
				# A shell has gone through the top of it.
				k.box(wall, Vector3(3.0, HIGH, 14.6), Vector3(x, HIGH * 0.5, -26.7))
				k.box(wall, Vector3(3.0, HIGH, 11.0), Vector3(x, HIGH * 0.5, -5.5))
				var tall := [12.7, 10.4, 9.1, 7.9, 7.2, 8.3, 9.6, 11.8]
				for i in 8:
					var z := -19.4 + 8.4 * (i + 0.5) / 8.0
					k.box(wall, Vector3(3.0 - 0.25 * (i % 3), tall[i], 1.05), Vector3(x, float(tall[i]) * 0.5, z), Vector3.ZERO, Vector2(0.9, 0.75), Vector2(0.1 * (i % 2), 0.12 * (i % 3 - 1)))
			else:
				k.box(wall, Vector3(3.0, HIGH, z1 - z0), Vector3(x, HIGH * 0.5, (z0 + z1) * 0.5))
				k.box(trim, Vector3(3.6, 0.5, z1 - z0), Vector3(x, HIGH + 0.25, (z0 + z1) * 0.5))
			if s > 0.0 and part == 0 and not whole:
				k.box(trim, Vector3(3.6, 0.5, 14.4), Vector3(x, HIGH + 0.25, -26.8))
				k.box(trim, Vector3(3.6, 0.5, 10.6), Vector3(x, HIGH + 0.25, -5.3))
			k.box(trim, Vector3(0.5, 1.0, z1 - z0), Vector3(s * (SIDE - 0.2), 0.5, (z0 + z1) * 0.5), Vector3.ZERO, Vector2(0.5, 1.0), Vector2(s * 0.12, 0))
			var cut: bool = s > 0.0 and part == 0 and not whole
			for z: float in ([11.0, 22.0] if part == 1 else ([-24.5, -2.0] if cut else [-24.5, -12.5, -2.0])):
				k.box(wall, Vector3(1.5, HIGH - 1.4, 1.5), Vector3(s * (SIDE - 0.7), (HIGH - 1.4) * 0.5, z), Vector3.ZERO, Vector2(0.5, 1.0), Vector2(s * 0.37, 0))
				p.solid(Vector3(s * (SIDE - 0.7), 0, z), Vector3(1.6, 2.0, 1.6))
			k.shade = false
			for e in ([[-33.0, -19.6], [-10.8, 0.0]] if cut else [[z0, z1]]):
				var a := Vector3(s * SIDE, 12.4, e[0])
				var b := Vector3(s * SIDE, 12.4, e[1])
				k.box(lit, Vector3(0.06, 0.10, absf(b.z - a.z)), (a + b) * 0.5 - Vector3(s * 0.04, 0, 0))
				l.strip(a, b, out, 4.4, ColdLandYardLights.COLD, 0.34)
				l.wire(Vector3(x - s * 0.9, HIGH + 0.5, e[0]), Vector3(x - s * 0.9, HIGH + 0.5, e[1]), 1.7)
				var n := maxi(1, roundi(absf(b.z - a.z) / 5.0))
				for i in n + 1:
					var q := Vector3(x - s * 0.9, HIGH + 0.5, lerpf(e[0], e[1], float(i) / n))
					k.bar(iron, q, q + Vector3(0, 1.85, 0), 0.12)
			for z: float in ([4.5, 16.5, 27.0] if part == 1 else ([-21.8, -6.6] if cut else [-18.5, -6.6])):
				l.wall_lamp(k, Vector3(s * SIDE, 7.6, z), out, ColdLandYardLights.COLD, 1.0, 7.6, 6.4)
			k.commit(p)
	if whole:
		return
	# What came down when that shell hit.
	for e in [["rubble", "RubbleHeap", 33.2, -15.4, 96.0, 1.5], ["rubble", "RubbleHeap", 31.6, -13.2, 30.0, 1.0], ["rubble", "RubbleLow", 30.2, -16.4, 140.0, 1.2]]:
		p.thing("%s/%s" % [e[0], e[1]], e[2], e[3], e[4], e[5], 0.8, Color("4a5268"))
	var k2 := _kit()
	k2.box(wall, Vector3(2.6, 0.5, 3.4), Vector3(32.4, 1.0, -17.6), Vector3(24, 30, -31))
	k2.box(wall, Vector3(0.6, 2.8, 2.2), Vector3(33.9, 1.2, -11.8), Vector3(8, 14, 28))
	k2.commit(p)
	p.solid(Vector3(32.6, 0, -14.8), Vector3(4.4, 2.0, 7.0))
	for e in [[7.9, -15.6, 1.4], [8.4, -13.9, 1.0], [9.8, -17.4, 0.9]]:
		l.bulb(Vector3(SIDE - 0.1, e[0], e[1]), float(e[2]) * 2.4, Color("ff6a24"), 0.55, 3.0, float(e[1]))
	l.wash(Vector3(SIDE, 8.6, -15.4), Vector3.LEFT, Vector2(8.0, 6.0), Color("ff6a24"), 0.16)
	l.pool(Vector3(31.6, 0, -15.2), Vector2(9.0, 10.0), Color("ff6a24"), 0.30)
	l.puffs(Vector3(SIDE + 0.8, 7.4, -15.2), 12, 1.2, 6.5, Vector3(5.0, 16.0, 2.0), 8.0, Color(0.055, 0.050, 0.065), 0.60, 0.20, 1.2)


func _gate() -> void:
	var g := ColdLand.steel("gate")
	var k := _kit()
	k.box(wall, Vector3(80.0, HIGH, 3.0), Vector3(0, HIGH * 0.5, 32.0))
	k.box(trim, Vector3(80.0, 0.5, 3.6), Vector3(0, HIGH + 0.25, 32.0))
	for s: float in [-1.0, 1.0]:
		k.box(g, Vector3(2.0, 10.4, 1.9), Vector3(s * 6.7, 5.2, 29.9), Vector3.ZERO, Vector2(0.86, 0.7), Vector2(0, 0.25))
		k.box(g, Vector3(5.55, 8.4, 0.3), Vector3(s * 2.84, 4.2, 30.35))
		p.solid(Vector3(s * 6.7, 0, 29.9), Vector3(2.0, 2.0, 2.0))
		for x: float in [16.0, 25.5]:
			k.box(wall, Vector3(1.5, HIGH - 1.4, 1.5), Vector3(s * x, (HIGH - 1.4) * 0.5, 29.8), Vector3.ZERO, Vector2(1.0, 0.5), Vector2(0, 0.37))
			p.solid(Vector3(s * x, 0, 29.8), Vector3(1.6, 2.0, 1.6))
		k.shade = false
		k.box(lit, Vector3(0.05, 7.2, 0.05), Vector3(s * 0.32, 4.2, 30.17))
		for i in 3:
			k.box(wall, Vector3(5.0, 0.22, 0.16), Vector3(s * 3.1, 2.1 + 2.1 * i, 30.13))
		k.box(lit, Vector3(27.0, 0.10, 0.06), Vector3(s * 21.6, 12.4, SOUTH - 0.05))
		l.strip(Vector3(s * 8.0, 12.4, SOUTH), Vector3(s * 35.2, 12.4, SOUTH), Vector3.FORWARD, 4.4, ColdLandYardLights.COLD, 0.34)
		for x: float in [11.4, 20.8, 30.4]:
			l.wall_lamp(k, Vector3(s * x, 7.6, SOUTH), Vector3.FORWARD, ColdLandYardLights.COLD, 1.0, 7.6, 6.4)
		l.wire(Vector3(s * 8.0, HIGH + 0.5, 31.4), Vector3(s * 35.4, HIGH + 0.5, 31.4), 1.7)
		for i in 6:
			k.bar(iron, Vector3(s * (8.0 + 5.48 * i), HIGH + 0.5, 31.4), Vector3(s * (8.0 + 5.48 * i), HIGH + 2.35, 31.4), 0.12)
		# (a lamp under the lintel for each of its wings)
		k.box(trim, Vector3(1.5, 0.14, 0.42), Vector3(s * 2.9, 8.53, 29.6))
		k.box(lit, Vector3(1.3, 0.05, 0.26), Vector3(s * 2.9, 8.44, 29.6))
		l.bulb(Vector3(s * 2.9, 8.40, 29.6), 1.5, ColdLandYardLights.COLD, 0.8)
		l.wash(Vector3(s * 2.9, 8.5, 30.05), Vector3.FORWARD, Vector2(5.4, 8.4), ColdLandYardLights.COLD, 0.5)
		l.pool(Vector3(s * 2.9, 0, 28.4), Vector2(6.4, 4.6), ColdLandYardLights.COLD, 0.2)
		k.shade = true
		# Warning lamps on either side of it.
		l.bulb(Vector3(s * 6.7, 10.75, 29.6), 2.6, Color("ff6a1e"), 0.95, 1.0, 0.8 if s < 0.0 else 0.8 + PI)
	k.box(g, Vector3(15.4, 1.6, 1.7), Vector3(0, 9.4, 29.9))
	k.commit(p)


## The guard towers on the corners: a shaft, a cabin with glass all round, a searchlight on top.
func _towers() -> void:
	_tower(Vector3(-37.4, 0, -31.0), 17.5, 1.0)
	_tower(Vector3(37.4, 0, -31.0), 17.5, 1.0)
	_tower(Vector3(-37.4, 0, 32.4), 16.0, -1.0)
	_tower(Vector3(37.4, 0, 32.4), 16.0, -1.0)
	l.search(Vector3(-37.4, 23.3, -31.0), -14.0, 26.0, 33.0, 37.0, 0.10)
	l.search(Vector3(37.4, 23.3, -31.0), 48.0, 30.0, 27.0, 45.0, 0.55)
	l.search(Vector3(37.4, 21.8, 32.4), 120.0, 60.0, 16.0, 41.0, 0.30)
	l.search(Vector3(-37.4, 21.8, 32.4), 235.0, 60.0, 22.0, 49.0, 0.80)


## s: +1 it looks south into the yard, -1 north.
func _tower(at: Vector3, high: float, s: float) -> void:
	var k := _kit()
	var glass := ColdLandYardLights.COLD
	k.box(wall, Vector3(5.6, high, 5.6), at + Vector3(0, high * 0.5, 0), Vector3.ZERO, Vector2(0.82, 0.82))
	k.box(trim, Vector3(7.2, 0.45, 7.2), at + Vector3(0, high + 0.22, 0), Vector3.ZERO, Vector2(1.06, 1.06))
	k.box(wall, Vector3(6.3, 1.0, 6.3), at + Vector3(0, high + 0.95, 0), Vector3.ZERO, Vector2(1.05, 1.05))
	k.box(trim, Vector3(8.0, 0.4, 8.0), at + Vector3(0, high + 3.45, 0), Vector3.ZERO, Vector2(0.92, 0.92))
	k.box(iron, Vector3(3.0, 0.8, 3.0), at + Vector3(0, high + 4.0, 0))
	k.shade = false
	k.box(deep, Vector3(6.0, 1.8, 6.0), at + Vector3(0, high + 2.35, 0))
	for out: Vector3 in [Vector3(0, 0, s), Vector3(-signf(at.x), 0, 0), Vector3(0, 0, -s), Vector3(signf(at.x), 0, 0)]:
		var across := out.cross(Vector3.UP)
		for i in 4:
			k.bar(trim, at + out * 3.12 + across * (2.0 * i - 3.0) + Vector3(0, high + 1.4, 0), at + out * 3.12 + across * (2.0 * i - 3.0) + Vector3(0, high + 3.3, 0), 0.20)
		l.pane(at + out * 3.03 + Vector3(0, high + 2.35, 0), out, Vector2(5.9, 1.6), glass, 0.34, 3.0)
		k.rail(iron, at + out * 3.7 - across * 3.7 + Vector3(0, high + 0.45, 0), at + out * 3.7 + across * 3.7 + Vector3(0, high + 0.45, 0), 0.95, 1.85)
		if out.z != 0.0 and out.z != s or out.x == signf(at.x):
			continue
		# (ribs and a line of light down the sides you see from the yard)
		for q: float in [-1.0, 1.0]:
			k.bar(trim, at + out * 2.86 + across * 1.9 * q, at + out * 2.36 + across * 1.6 * q + Vector3(0, high, 0), 0.34)
		k.bar(lit, at + out * 2.72 + Vector3(0, 4.6, 0), at + out * 2.42 + Vector3(0, high - 1.0, 0), 0.10)
		l.wash(at + out * 2.46 + Vector3(0, high - 0.2, 0), out, Vector2(4.4, 9.0), glass, 0.20)
		l.wash(at + out * 3.2 + Vector3(0, high + 1.4, 0), out, Vector2(6.4, 1.4), glass, 0.12)
	k.bar(iron, at + Vector3(1.0, high + 4.2, 1.0), at + Vector3(1.0, high + 8.2, 1.0), 0.09)
	k.pipe(trim, at + Vector3(0, high + 4.3, 0), at + Vector3(0, high + 5.2, 0), 0.4)
	k.commit(p)
	l.bulb(at + Vector3(1.0, high + 8.3, 1.0), 1.5, Color("ff3626"), 0.95, 2.0, at.x * 0.013 + at.z * 0.01)


# ================================================================ the rest of it, further off

func _beyond() -> void:
	if _far_mat == null:
		_far_mat = CineKit.shader_mat(FAR, {"g": load(LiveSet.GRIME)})
	var k := _kit()
	k.shade = false
	var none := Color(0, 0, 0)
	# West: a block of cells as long as the yard, a lower one before it, its stairs outside.
	k.tone = Color(0.62, 0, 0)
	k.box(_far_mat, Vector3(22, 29, 58), Vector3(-63, 14.5, -8))
	k.box(_far_mat, Vector3(18, 22, 34), Vector3(-60, 11, 44))
	# East: two more, and between them the way to the plant.
	k.box(_far_mat, Vector3(20, 25, 36), Vector3(62, 12.5, 14))
	k.box(_far_mat, Vector3(26, 33, 24), Vector3(72, 16.5, -34))
	# South, over the gate, and north beside the store.
	k.box(_far_mat, Vector3(40, 19, 14), Vector3(-34, 9.5, 74))
	k.box(_far_mat, Vector3(30, 26, 16), Vector3(-52, 13, -66))
	k.tone = none
	for e in [[-63, 29, -30, 18, 3, 8], [-63, 29, 10, 9, 5, 9], [62, 25, 22, 12, 3, 10], [72, 33, -34, 10, 4, 10], [-60, 22, 44, 8, 3, 12], [-34, 19, 74, 12, 4, 8], [-52, 26, -66, 12, 3, 8]]:
		k.box(_far_mat, Vector3(e[3], e[4], e[5]), Vector3(e[0], float(e[1]) + float(e[4]) * 0.5, e[2]))
	for z: float in [-36.0, -22.0, -8.0, 6.0, 20.0]:
		k.box(_far_mat, Vector3(2.4, 31.0, 2.0), Vector3(-51.4, 15.5, z))
	for z: float in [-3.0, 8.0, 19.0, 31.0]:
		k.box(_far_mat, Vector3(2.0, 27.0, 1.8), Vector3(51.6, 13.5, z))
	# The tower everything is watched from.
	var w := Vector3(38.0, 0, -62.0)
	k.turned(_far_mat, w, [[5.6, 0.0], [3.9, 14.0], [3.1, 34.0], [6.6, 37.0], [6.9, 38.0]], 10)
	k.turned(_far_mat, w, [[7.2, 41.0], [6.4, 42.0], [2.0, 42.6], [1.2, 44.0], [0.35, 45.0], [0.25, 54.0], [0.0, 54.2]], 10)
	k.turned(deep, w, [[6.2, 38.0], [6.5, 41.0]], 10)
	for i in 10:
		var a := TAU * i / 10.0
		k.bar(_far_mat, w + Vector3(sin(a) * 6.5, 37.9, cos(a) * 6.5), w + Vector3(sin(a) * 6.9, 41.2, cos(a) * 6.9), 0.55)
		var o := Vector3(sin(a + PI * 0.1), 0, cos(a + PI * 0.1))
		if o.z > -0.3:
			l.pane(w + o * 6.36 + Vector3(0, 39.5, 0), o, Vector2(3.5, 2.7), ColdLandYardLights.COLD, 0.34, 3.0)
	l.bulb(w + Vector3(0, 54.4, 0), 3.0, Color("ff3626"), 1.0, 2.0, 0.35)
	l.bulb(w + Vector3(0, 39.5, 5.5), 16.0, ColdLandYardLights.COLD, 0.16)
	# Cooling towers, their own cloud over them.
	for e in [[-47.0, -88.0, 13.0, 40.0], [-80.0, -78.0, 11.0, 34.0]]:
		var rr: float = e[2]
		var h: float = e[3]
		var at := Vector3(e[0], 0, e[1])
		var up := []
		for i in 9:
			var u := i / 8.0
			up.append([rr * (0.66 + 0.55 * pow(1.0 - u, 2.2) + 0.10 * smoothstep(0.75, 1.0, u)), h * u])
		up.append([rr * 0.70, h])
		up.append([rr * 0.66, h - 3.0])
		k.turned(_far_mat, at, up, 26)
		k.turned(dim, at, [[rr * 0.768, h - 1.35], [rr * 0.772, h - 1.05]], 26)
		l.puffs(at + Vector3(0, h - 1.0, 0), 11, rr * 1.3, rr * 2.9, Vector3(12.0, 30.0, 3.0), 26.0, Color(0.135, 0.140, 0.215), 0.42, 0.10, rr * 0.25)
		l.bulb(at + Vector3(0, h + 0.6, rr * 0.7), 2.4, Color("ff3626"), 0.8, 2.0, float(e[0]) * 0.1)
	# Chimneys on the east side.
	for e in [[55.0, -52.0, 31.0], [59.5, -53.5, 35.0]]:
		k.pipe(_far_mat, Vector3(e[0], 0, e[1]), Vector3(e[0], e[2], e[1]), 1.9, 1.35, 14)
		l.bulb(Vector3(e[0], float(e[2]) + 0.5, e[1]), 2.0, Color("ff3626"), 0.8, 2.0, float(e[0]) * 0.13)
	# The needles of rock this country is made of.
	for i in 26:
		var a := deg_to_rad(r.randf_range(80, 280) if i < 18 else r.randf_range(-60, 60))
		var far := r.randf_range(95, 150)
		var tall := r.randf_range(12, 40)
		var at := Vector3(sin(a) * far, -2.0, -cos(a) * far)
		k.turned(_far_mat, at, [[tall * 0.24, 0.0], [tall * 0.17, tall * 0.25], [tall * 0.12, tall * 0.5], [tall * 0.05, tall * 0.82], [0.0, tall]], 6)
	k.commit(p)
	# Under fire at the front: what the shells have lit there, and its smoke.
	for e in [[-31.0, 20.0, 64.0, 0.20], [62.0, 18.0, 60.0, 0.18], [-88.0, 14.0, 50.0, 0.16], [12.0, 14.0, 70.0, 0.14]]:
		l.bulb(Vector3(e[0], e[1], -104.0), e[2], Color("ff6d28"), e[3], 4.0, float(e[0]))
	for e in [[-31.0, 17], [58.0, 15], [-92.0, 12]]:
		l.puffs(Vector3(e[0], 8.0, -98.0), int(e[1]), 9.0, 30.0, Vector3(11.0, 62.0, 0.0), 21.0, Color(0.050, 0.044, 0.062), 0.66, 1.0, 4.0, 0.9)
