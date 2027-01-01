extends VenatorSet
## The Bastion's big hangar, for the story's live scenes: where the rescued
## General comes down the Mixoo-1's ramp (story/chip/opening.txt), and what
## the last of them run through when the ship dies (story/chip/sabotage.txt).
## Dark plate two storeys high with tall slots of light in it, gunships down the
## sides, a shining deck and a lit mouth onto space. The Mixoo-1 lies in the dock along its right side, close enough
## that only her flank fits in the picture, and her ramp comes down on the deck
## near the door to the ship's corridors: everything happens in that corner.
##
##   [place bastion_hangar]         an ordinary busy day
##   red       the Bastion is dying: alarm light, fires, a gantry down
##   shut      the Mixoo-1's ramp is up
##   empty     nobody about
##   deep      no planet outside, only the stars and the other ship
##
##   [do ramp open|shut]     hers                                [wait_cue ramp]
##   [do doors shut|open]    the hangar's own, across both mouths [wait_cue doors]
##                           (a number after it: in so many seconds)
##   [do quake 0.7]          the deck jumps: dust, sparks
##   [do fall]               the gunship on the crane comes down  [wait_cue fall]
##   [do alarm on|off]       the beacons
##   [do leave]              the Mixoo-1 lets go and slides out, with whoever is
##                           aboard                               [wait_cue leave]
##
## The back wall is z 0, the mouth is at -z, the dock at +x.

const FAR := -89.84                      # the inside of the wall with the mouth in it
const SIDE := 21.75                      # from the middle to the walls
const TWICE := 2.02                      # how much bigger the wall's parts are in here
const STOREY := 3.372 * TWICE            # and how high one of them stands
const EDGE := 21.7                       # where the deck ends and the dock begins
const RIBS := [-10.0, -21.5, -33.0, -44.7, -56.0, -67.5, -79.0]
const GATE := Vector3(25.3, 1.5, -27.3)  # the sill of her hatch, the ramp's hinge
const SHIP := Vector3(38.4, 6.4, -11.3)  # her middle
const RAMP := 4.7                        # how long her ramp is
const FOOT := 0.309                      # and how far it leans, in radians
const DOOR := 12.0                       # the way in from the corridor: its x
const MOUTH := Vector2(15.6, 12.4)       # half as wide as the mouth is, and its top
const HANGS := Vector3(5.4, 9.2, -10.8)  # the gunship on the crane
const HULL := 1 << 5                     # the layer of her hull, which has its own lamps
const LOCK := 1 << 6                     # and of the room behind her hatch
const RAMP_T := 2.4
const RED := Color("ff2614")

const PAINT := "
shader_type spatial;
// A big ship's paint: plates and their seams, streaks and a year of dirt. It
// lies on her own axes, so it goes where she goes.
uniform vec3 col = vec3(0.6);
uniform sampler2D scuffed : filter_linear_mipmap_anisotropic, repeat_enable;        // (LiveSet.SCUFFED)
uniform float metal = 0.15;
// what is stencilled on her side: her name (the upper half of the picture) and
// the 77th's number (the lower), each at z, y and so many metres wide and high
uniform sampler2D names : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 name_at = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 number_at = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
float cell(vec2 q, vec2 s) {
	q.x += floor(q.y / s.y) * s.x * 0.37;
	return fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5);
}
float seam(vec2 q, vec2 s, float wide) {
	q.x += floor(q.y / s.y) * s.x * 0.37;
	vec2 f = s * 0.5 - abs(fract(q / s) - 0.5) * s;
	vec2 w = fwidth(q) + 0.002;
	vec2 l = (1.0 - smoothstep(vec2(wide), vec2(wide) + w * 1.4, f)) * clamp(wide / w * 2.0, 0.0, 1.0);
	return max(l.x, l.y);
}
float stencil(vec4 at, float half_) {
	vec2 u = (p.zy - at.xy) / max(at.zw, vec2(0.001));
	float on = step(abs(u.x), 0.499) * step(abs(u.y), 0.49) * step(0.01, at.z);
	return texture(names, vec2(u.x + 0.5, clamp(0.25 - u.y * 0.5, 0.004, 0.496) + half_)).r * on;
}
void fragment() {
	vec3 w = pow(abs(normalize(n)), vec3(8.0));
	w /= w.x + w.y + w.z;
	vec2 q = w.x > 0.5 ? p.zy : (w.y > 0.5 ? p.zx : p.xy);
	vec4 near = texture(scuffed, vec2(q.x, -q.y) / 2.6);
	float a = 1.0 + (texture(scuffed, vec2(q.x, -q.y) / 8.6 + 0.31).b - 0.5) * 3.0;
	float b = 1.0 + (texture(scuffed, vec2(q.x / 3.4, -q.y / 15.0) + 0.3).b - 0.5) * 2.4;
	float c = 1.0 + (near.b - 0.5) * 1.6;
	float k = mix(1.0, clamp(a, 0.5, 1.2), 0.6) * mix(1.0, clamp(b, 0.4, 1.15), 0.6) * mix(1.0, clamp(c, 0.6, 1.2), 0.7);
	// (long strakes with a fine seam: short ones with a wide one were a brick wall)
	k *= mix(0.88, 1.04, cell(q, vec2(7.4, 1.85)));
	float s = seam(q, vec2(7.4, 1.85), 0.011);
	float s2 = seam(q + 0.4, vec2(2.47, 3.7), 0.005) * step(0.6, cell(q, vec2(7.4, 1.85)));
	k *= (1.0 - 0.5 * s) * (1.0 - 0.3 * s2);
	float gone = clamp(near.a * a, 0.0, 1.0) * (1.0 - s);
	k *= mix(1.0, 0.62, smoothstep(-4.4, -9.0, p.y));
	// (thin where years of dirt and doors have rubbed at it)
	float worn = smoothstep(0.55, 0.95, a) * mix(0.55, 1.0, smoothstep(0.7, 1.1, c));
	float side = smoothstep(0.12, 0.35, -normalize(n).x) * step(p.x, 0.0) * mix(0.62, 1.0, worn) * (1.0 - 0.6 * s);
	vec3 paint = mix(col, vec3(0.075, 0.085, 0.10), 0.88 * side * stencil(name_at, 0.0));
	paint = mix(paint, vec3(0.42, 0.075, 0.05), 0.88 * side * stencil(number_at, 0.5));
	ALBEDO = mix(paint * k, vec3(0.30, 0.31, 0.33), gone * 0.55);
	ROUGHNESS = clamp(0.58 + 0.5 * (1.0 - k) - gone * 0.15, 0.3, 1.0);
	METALLIC = mix(metal, 0.6, gone * 0.5);
	SPECULAR = 0.4;
}
"

static var _kept := {}      # the big meshes, cut once

var is_red := false
var _bars := RangeKit.Heap.new([-73.0, -62.0, -50.0, -39.0, -27.0, -16.0, -4.0])      # the lamps, a bay's at a time
var day := 1.0
var red := 0.0
var turns := 0.0            # the beacons
var ship: Node3D            # the Mixoo-1 and what is fixed to her
var ramp: Node3D
var _tip: Node3D            # the end of it, which runs in under the rest
var _open := 1.0
var _want := 1.0
var _rams: Array = []       # the two pistons that hold the ramp: [body, rod, z]
var _shut_solid: Array = []
var _ramp_solid: Array = []
var _clamps: Array = []     # what holds her in the dock
var _doors: Array = []      # [node, where it is open, where it is shut]
var _door := 0.0
var _door_to := 0.0
var _door_t := 9.0
var _beacons: Array = []
var _keys: Array = []       # lamps that throw shadows: [light, what they are for]
var _craft: Node3D          # the gunship on the crane, and the hoist it hangs from
var _hoist: Node3D
var _fell := -1.0
var _fell_solid: Array = []
var _late: Array = []       # what burns only once it is down
var _gone := -1.0
var _eyes: Array = []       # the cameras that go with her
var _burners: Array = []
var _leak: Light3D          # what the hall throws in at the hatch
var _burn := 0.0            # her engines: they idle in the alarm, she's ready to go
var _wash: Light3D
var _sky: Array = []        # what is out there: it stays as far off as it is
var _bits: Array = []       # wreckage: [node, axis, turn, drift]
var _crowd: Array = []


func build(args: Array) -> void:
	is_red = "red" in args
	sound = "room_hangar"
	sound_db = -7.0
	rim = 0.6
	env.ambient_light_color = Color("6f8299")
	env.ambient_light_energy = 1.35
	env.fog_enabled = true
	env.fog_light_color = Color("27364a")
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.tonemap_exposure = 1.3
	if is_red:
		day = 0.0
		red = 1.0
		turns = 1.0
		env.ambient_light_color = Color("665058")
		env.ambient_light_energy = 1.25
		env.fog_light_color = Color("4c2a23")
		env.fog_density = 0.011
		env.tonemap_exposure = 1.45
		rim_col = Color("ffc0a4")
	_outside("deep" in args)
	_hall()
	_steel()
	_deck()
	_corridor()
	_mouths()
	_dock()
	_bars.done(self)
	_bars = null
	_mixoo("shut" in args)
	_craft_about()
	_stores()
	_lights()
	if is_red:
		_wrecked()
	elif not "empty" in args:
		_busy()
	_plan()
	_cameras()
	laid()
	floor_at = _floor
	start = "in"
	light_up(day, red)
	_own_lamps()


# ---------------------------------------------------------------- big meshes

## A lamp of the grid's, in the heap with the rest: `out`, the way it looks.
## Long ones come in lengths of `each` metres.
func _glow(size: Vector3, at: Vector3, out: Vector3, group := 0, each := 1.5, power := 1.5) -> void:
	var paint := grid_paint(size, group)
	var by := [size.x, size.y, size.z]
	by.sort()
	if by[1] <= 0.15:
		LampKit.strip(_bars, Transform3D.IDENTITY, size, at, paint, power, {"out": out, "throw": 0.4, "each": each})
		return
	var ax := size.max_axis_index()
	var n := maxi(1, roundi(size[ax] / each))
	var one := size
	one[ax] = size[ax] / n - 0.07
	var step := Vector3.ZERO
	step[ax] = size[ax] / n
	for i in n:
		LampKit.strip(_bars, Transform3D.IDENTITY, one, at + step * (i - (n - 1) / 2.0), paint, power, {"out": out, "throw": 0.4, "lens_round": 0.03})


## Short bars one over the other, on a post: `at` is its foot.
func _bar_post(at: Vector3, out: Vector3, high: float, bar: float, group := 0) -> void:
	var mesh := LampKit.upright(high, Color.WHITE, 1.5, {"bar": bar, "throw": 0.4})
	LampKit.add_own(_bars, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at + Vector3(0, high / 2.0, 0)), mesh, grid_paint(Vector3(0.05, high, 0.1), group))


# ---------------------------------------------------------------- the hall

static func _steel_grey() -> ShaderMaterial:
	return worn(Color("393b42"), 3.4, 0.5, 0.48, 0.3, 0.12)


static func _dark() -> ShaderMaterial:
	return worn(Color("222327"), 2.4, 0.55, 0.5, 0.25, 0.2)


func _hall() -> void:
	var up := Vector3(0, STOREY, 0)
	# to port: a bay between two ribs at a time
	var lines := [0.0] + RIBS + [FAR]
	for i in lines.size() - 1:
		var a := Vector3(-SIDE, 0, lines[i])
		var b := Vector3(-SIDE, 0, lines[i + 1])
		wall(a, b, ["lvppsl", "svlplv", "plvpls"][i % 3], "port%d" % i, i, TWICE)
		wall(a + up, b + up, "splvps" if i % 2 == 0 else "pslpsv", "port%d" % i, i, TWICE)
		# to starboard only where the dock isn't
		if i == 0 or i > 4:
			a.x = SIDE
			b.x = SIDE
			wall(b, a, "lvpslp", "star%d" % i, i, TWICE)
			wall(b + up, a + up, "spvlps", "star%d" % i, i, TWICE)
	# the wall with the door in it, and the one with the mouth in it
	var back := 0.08
	for e in [[SIDE, 15.9, 0.0, "lpv"], [8.1, 4.15, 0.0, "pl"], [-4.15, -SIDE, 0.0, "pvlpslvpl"], [SIDE, 4.15, STOREY, "lpslvlspl"], [-4.15, -SIDE, STOREY, "pvplvlpvl"]]:
		wall(Vector3(e[0], e[2], back), Vector3(e[1], e[2], back), e[3], "back_r" if float(e[0]) > 0.0 else "back_l", 1, TWICE)
	for y in [0.0, STOREY]:
		for s: float in [-1.0, 1.0]:
			var a := Vector3(minf(s * SIDE, s * (MOUTH.x + 1.2)), y, FAR)
			wall(a, Vector3(a.x + SIDE - MOUTH.x - 1.2, y, FAR), "slv", "fore", 0, TWICE)
	# over them a dark band, and beams right across: a corridor's roof, much bigger
	var dark := _dark()
	for i in lines.size() - 1:
		var m: float = (float(lines[i]) + float(lines[i + 1])) / 2.0
		var long: float = float(lines[i]) - float(lines[i + 1])
		lump([[Vector3(0.7, 3.2, long), Vector3(-SIDE, STOREY * 2.0 + 1.6, m)], [Vector3(0.7, 3.2, long), Vector3(SIDE, STOREY * 2.0 + 1.6, m)]], dark, null, false)
		var k := 3.96
		for j in 3:
			for s: float in [-1.0, 1.0]:
				lay("Roof", Transform3D(Basis(Vector3(0, 0, -long / 3.0 / U), Vector3.UP * k, Vector3(-1, 0, 0) * k), Vector3(s * HALF * k, 15.3 - 3.36 * k, float(lines[i]) - long * (j + 0.5) / 3.0)), "over%d" % i, 0, true)
	lump([[Vector3(SIDE * 2.0, 3.2, 0.6), Vector3(0, STOREY * 2.0 + 1.6, 0.3)], [Vector3(SIDE * 2.0, 3.4, 0.6), Vector3(0, STOREY * 2.0 + 1.5, FAR - 0.3)]], dark, null, false)
	box(Vector3(SIDE * 2.0, 0.2, -FAR), Vector3(0, 16.6, FAR / 2.0), Models.mat(Color("08090b"), 0.0, 1.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gallery()


## The flight controllers' windows, over the deck in the back wall.
func _gallery() -> void:
	var at := Vector3(-13.0, 9.2, 0.0)
	var steel := _steel_grey()
	var dark := _dark()
	lump([[Vector3(13.4, 0.5, 2.0), at + Vector3(0, -1.55, -0.6)], [Vector3(13.4, 0.6, 2.3), at + Vector3(0, 1.62, -0.75)], [Vector3(0.6, 3.3, 1.9), at + Vector3(-6.5, 0, -0.6)], [Vector3(0.6, 3.3, 1.9), at + Vector3(6.5, 0, -0.6)],
			[Vector3(12.6, 0.3, 1.2), at + Vector3(0, -1.95, -0.3)]], steel)
	var bars := []
	for i in 7:
		bars.append([Vector3(0.16, 2.8, 0.2), at + Vector3(-6.0 + i * 2.0, 0.02, -1.32), Vector3(-9, 0, 0)])
	lump(bars, dark)
	box(Vector3(12.4, 2.7, 0.04), at + Vector3(0, 0.02, -1.28), _window(), null, Vector3(-9, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow(Vector3(12.0, 0.08, 0.08), at + Vector3(0, -1.72, -1.62), Vector3.FORWARD, 1, 2.0)


## Glass with a dim room behind it: consoles along the sill, lamps in its roof.
static func _window() -> ShaderMaterial:
	return CineKit.shader_mat("
shader_type spatial;
render_mode specular_schlick_ggx;
varying vec3 p;
varying vec3 eye;
void vertex() { p = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }
void fragment() {
	vec3 d = normalize(p - eye);
	// (the back wall is 3 m in, the roof a little over the glass)
	float t = 3.0 / max(d.z, 0.05);
	vec3 q = p + d * t;
	float roof = (1.5 - p.y) / max(d.y, 0.001);
	vec3 c = vec3(0.020, 0.030, 0.046);
	if (d.y > 0.0 && roof < t) {
		q = p + d * roof;
		c = vec3(0.016, 0.022, 0.032) + vec3(0.62, 0.78, 1.0) * 0.9 * smoothstep(0.75, 0.6, abs(fract(q.x / 2.1) - 0.5) * 2.1) * smoothstep(0.16, 0.08, abs(q.z - 1.4));
	} else {
		float i = floor(q.x / 1.1);
		vec2 f = vec2(fract(q.x / 1.1) - 0.5, q.y - 0.1);
		float on = smoothstep(0.40, 0.37, abs(f.x)) * smoothstep(0.34, 0.31, abs(f.y));
		float line = 0.55 + 0.45 * step(0.5, fract(q.y * 9.0 + hash(i) * 3.0)) * step(f.x + 0.4, 0.3 + 0.6 * hash(i + floor(q.y * 9.0)));
		c += on * line * mix(vec3(0.10, 0.34, 0.60), vec3(0.60, 0.30, 0.10), step(0.8, hash(i + 3.0)));
		c += vec3(0.03, 0.045, 0.07) * smoothstep(-1.2, 1.4, q.y);
	}
	ALBEDO = vec3(0.01);
	EMISSION = c * 0.75;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}", {})


## The ribs, the beam over the dock, the girders under the roof, the catwalk
## down the left side.
func _steel() -> void:
	var steel := _steel_grey()
	var dark := _dark()
	for i in RIBS.size():
		var z: float = RIBS[i]
		for s in [-1.0, 1.0]:
			var open: bool = s > 0.0 and i < 5
			var x: float = s * (22.35 if open else 21.7)
			lump([[Vector3(1.3, 13.2, 1.25), Vector3(x, 6.6, z)], [Vector3(1.75, 1.1, 1.7), Vector3(x, 0.55, z)], [Vector3(1.5, 0.35, 1.45), Vector3(x, 3.4, z)],
					[Vector3(0.22, 9.4, 0.3), Vector3(x - s * 0.7, 7.9, z - 0.42)], [Vector3(0.22, 9.4, 0.3), Vector3(x - s * 0.7, 7.9, z + 0.42)],
					[Vector3(1.1, 5.4, 1.2), Vector3(s * 20.1, 14.0, z), Vector3(0, 0, s * 40.0)]], steel)
			_bar_post(Vector3(x - s * 0.652, 4.2, z), Vector3(-s, 0, 0), 2.7, 0.34, i)
		# a girder over to the other side, and its web
		var web := [[Vector3(38.0, 0.42, 1.1), Vector3(0, 15.1, z)], [Vector3(38.0, 0.3, 0.7), Vector3(0, 13.5, z)]]
		for k in 12:
			web.append([Vector3(0.2, 2.0, 0.26), Vector3(-17.4 + k * 3.16, 14.3, z), Vector3(0, 0, 48.0 if k % 2 == 0 else -48.0)])
		lump(web, dark, null, false)
		# the long bars of light under them
		if i < RIBS.size() - 1:
			for x in [-7.2, 5.4]:
				var l: float = z - RIBS[i + 1] - 1.4
				var m: float = (z + RIBS[i + 1]) / 2.0
				box(Vector3(1.25, 0.3, l + 0.2), Vector3(x, 13.46, m), dark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_glow(Vector3(0.8, 0.1, l), Vector3(x, 13.28, m), Vector3.DOWN, i, 1.7)
	# over the opening to the dock
	for i in 4:
		var a: float = RIBS[i]
		var b: float = RIBS[i + 1]
		var m := (a + b) / 2.0
		lump([[Vector3(1.2, 1.5, a - b - 1.2), Vector3(22.4, 13.0, m)], [Vector3(0.3, 0.3, a - b - 1.2), Vector3(21.75, 12.2, m)]], steel)
		_glow(Vector3(0.1, 0.12, a - b - 2.4), Vector3(21.56, 12.42, m), Vector3.LEFT, i)
	# the catwalk to port, its rail and brackets, and the pipes under it
	for i in RIBS.size() - 1:
		var a: float = RIBS[i]
		var b: float = RIBS[i + 1]
		var m := (a + b) / 2.0
		var parts := [[Vector3(1.9, 0.16, a - b - 1.3), Vector3(-20.7, 6.2, m)], [Vector3(0.12, 0.3, a - b - 1.3), Vector3(-19.78, 6.22, m)]]
		for y in [6.75, 7.2]:
			parts.append([Vector3(0.05, 0.05, a - b - 1.3), Vector3(-19.8, y, m)])
		for k in 5:
			parts.append([Vector3(0.06, 1.0, 0.06), Vector3(-19.8, 6.7, lerpf(a - 0.7, b + 0.7, k / 4.0))])
		for z in [a - 2.6, b + 2.6]:
			parts.append([Vector3(0.16, 2.2, 0.2), Vector3(-20.7, 5.4, z), Vector3(0, 0, 45)])
		lump(parts, dark)
		for e in [[-20.9, 4.6, 0.2], [-21.0, 4.05, 0.13], [-21.0, 1.2, 0.26]]:
			rod(Vector3(e[0], e[1], a - 0.5), Vector3(e[0], e[1], b + 0.5), e[2], worn(Color("5b6066") if float(e[2]) < 0.25 else Color("6b4a34"), 1.4, 0.8, 0.5, 0.4, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The deck, and what is painted on it. The long lamps under the roof and the
## sky in the mouth shine back from it.
func _deck() -> void:
	deck_hall(Vector3(-22.0, 0, 0.56), Vector3(EDGE, 0, FAR), Vector2i(4, 6), {"box": Vector2(40.0, 13.2), "strips": 6.3, "middle": -0.9, "every": Vector3(11.5, 10.1, -10.0),
			"mouth": Vector3(FAR, MOUTH.x, MOUTH.y), "sky": Vector3(0.20, 0.30, 0.46) if not is_red else Vector3(0.10, 0.12, 0.22)})
	var lane := worn(Color("5e211a"), 1.6, 0.85, 0.7, 0.0, 0.0)
	var pale := worn(Color("93a0ad"), 1.6, 0.85, 0.8, 0.0, 0.0)
	for i in 4:
		var z := -11.5 - 22.0 * i
		lump([[Vector3(0.2, 0.012, 21.9), Vector3(-7.6, 0.006, z)], [Vector3(0.2, 0.012, 21.9), Vector3(8.4, 0.006, z)]], lane, null, false)
	# the walkway from the door to her ramp, and the box in front of it
	lump([[Vector3(0.12, 0.012, 24.4), Vector3(11.0, 0.007, -14.0)], [Vector3(0.12, 0.012, 17.6), Vector3(14.4, 0.007, -10.6)], [Vector3(6.6, 0.012, 0.12), Vector3(17.7, 0.007, -19.4)],
			[Vector3(9.9, 0.012, 0.12), Vector3(15.95, 0.007, -34.6)], [Vector3(0.12, 0.012, 8.5), Vector3(11.0, 0.007, -30.4)]], pale, null, false)
	for k in 6:
		lump([[Vector3(0.16, 0.012, 1.1), Vector3(12.45, 0.007, -4.0 - k * 2.7), Vector3(0, 40, 0)], [Vector3(0.16, 0.012, 1.1), Vector3(13.1, 0.007, -4.0 - k * 2.7), Vector3(0, -40, 0)]], pale, null, false)
	# the deck's edge over the dock: a lip, stripes, lamps, a rail with a gate in it
	var dark := _dark()
	for i in 5:
		var a: float = RIBS[i] if i > 0 else 0.0
		var b: float = RIBS[i + 1] if i > 0 else RIBS[0]
		var m := (a + b) / 2.0
		lump([[Vector3(1.0, 1.6, a - b), Vector3(EDGE + 0.35, -0.82, m)]], dark, null, false)
		if i == 0:
			continue
		box(Vector3(0.5, 0.02, a - b - 1.3), Vector3(EDGE - 0.12, 0.008, m), hazard(1.1, Color("a87a1c"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rail := []
		var from := [[a - 0.7, b + 0.7]] if GATE.z > a or GATE.z < b else [[a - 0.7, GATE.z + 1.9], [GATE.z - 1.9, b + 0.7]]
		for e in from:
			var l: float = e[0] - e[1]
			var c: float = (e[0] + e[1]) / 2.0
			for y in [0.55, 1.08]:
				rail.append([Vector3(0.07, 0.07, l), Vector3(EDGE + 0.3, y, c)])
			var posts := maxi(2, roundi(l / 1.9) + 1)
			for k in posts:
				rail.append([Vector3(0.09, 1.1, 0.09), Vector3(EDGE + 0.3, 0.55, lerpf(e[0] - 0.05, e[1] + 0.05, k / float(posts - 1)))])
			rail.append([Vector3(0.05, 0.22, l), Vector3(EDGE + 0.3, 0.12, c)])
		lump(rail, worn(Color("a5781e"), 0.9, 0.9, 0.6, 0.2, 0.0))
		for k in 4:
			shiny(Vector3(0.12, 0.03, 0.34), Vector3(EDGE - 0.55, 0.012, lerpf(a - 1.6, b + 1.6, k / 3.0)), Vector3.UP, Color("ffcf6a"), 1.6)


## The way in: the big door of deck six's corridor, open, and a piece of the
## corridor behind it.
func _corridor() -> void:
	var x := DOOR
	gate(Vector3(x, 0, 0.9), 0.0, "way", false, 1)
	corridor(Vector3(x, 0, 1.24), Vector3(x, 0, 11.16), "psvlpcplsp", "psplcpvlsp", "--o----o--", "way", [1])
	end(Vector3(x, 0, 11.33), 180.0, "way", 2)
	var steel := _steel_grey()
	lump([[Vector3(1.0, 5.6, 1.3), Vector3(x - 3.2, 2.8, -0.15)], [Vector3(1.0, 5.6, 1.3), Vector3(x + 3.2, 2.8, -0.15)], [Vector3(7.4, 2.35, 1.3), Vector3(x, 4.53, -0.15)],
			[Vector3(8.4, 0.35, 1.6), Vector3(x, 5.85, -0.2)], [Vector3(7.8, 1.0, 1.0), Vector3(x, 6.3, 0.3)], [Vector3(1.7, 5.4, 1.2), Vector3(x - 3.65, 2.7, 0.7)], [Vector3(1.7, 5.4, 1.2), Vector3(x + 3.65, 2.7, 0.7)],
			[Vector3(0.4, 5.0, 0.3), Vector3(x - 3.9, 2.5, -0.5)], [Vector3(0.4, 5.0, 0.3), Vector3(x + 3.9, 2.5, -0.5)]], steel)
	for s in [-1.0, 1.0]:
		box(Vector3(0.34, 3.3, 0.05), Vector3(x + s * 2.95, 1.7, -0.83), hazard(0.8, Color("a87a1c")))
		_glow(Vector3(0.07, 2.9, 0.06), Vector3(x + s * 2.74, 1.75, -0.82), Vector3.FORWARD, 1, 1.3)
	_glow(Vector3(5.2, 0.09, 0.06), Vector3(x, 3.62, -0.82), Vector3.FORWARD, 1)
	sign_("DECK 6  AFT", Vector3(x, 4.62, -0.83), 180.0, Color("cfe6ff"), 0.42)
	# the freight door beside it, shut: two leaves as high as the hall
	var ribs := [[Vector3(3.3, 13.4, 0.5), Vector3(-1.66, 6.7, 0.5)], [Vector3(3.3, 13.4, 0.5), Vector3(1.66, 6.7, 0.5)]]
	for k in 6:
		for s in [-1.0, 1.0]:
			ribs.append([Vector3(2.8, 0.4, 0.26), Vector3(s * 1.7, 1.2 + k * 2.2, 0.2)])
	lump(ribs, worn(Color("43464e"), 2.6, 0.7, 0.5, 0.3, 0.2))
	lump([[Vector3(0.9, 13.6, 1.1), Vector3(-3.7, 6.8, 0.0)], [Vector3(0.9, 13.6, 1.1), Vector3(3.7, 6.8, 0.0)], [Vector3(8.3, 1.0, 1.1), Vector3(0, 13.4, 0.0)]], steel)
	for s in [-1.0, 1.0]:
		box(Vector3(0.34, 13.0, 0.05), Vector3(s * 0.2, 6.6, 0.22), hazard(1.2, Color("a87a1c"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bar_post(Vector3(s * 3.7, 1.7, -0.552), Vector3.FORWARD, 2.7, 0.34, 0)
	sign_("HANGAR 2", Vector3(0, 8.9, -0.0), 180.0, Color(0.66, 0.72, 0.78), 1.15, null, false)
	var l := ShipKit.lamp(self, Vector3(x, 2.9, 4.2), Color("d4e2ff"), 2.0, 6.0, false)
	lamps.append({"light": l, "cold": 2.4, "red": 2.6, "col": Color("ff4a2a"), "group": 1})
	var l2 := ShipKit.lamp(self, Vector3(x, 2.9, 8.6), Color("d4e2ff"), 1.8, 6.0, false)
	lamps.append({"light": l2, "cold": 2.2, "red": 2.8, "col": RED, "group": 2})


## The two mouths, each with its shield and its doors: the hall's own, and the
## dock's beside it, of which you see a strip past the Mixoo-1's bow.
func _mouths() -> void:
	var steel := _steel_grey()
	var W := MOUTH.x
	var H := MOUTH.y
	for s in [-1.0, 1.0]:
		lump([[Vector3(1.6, H + 1.6, 2.6), Vector3(s * (W + 0.5), H / 2.0, FAR + 0.6)], [Vector3(0.5, H - 0.4, 0.5), Vector3(s * (W + 1.6), H / 2.0, FAR + 1.7)]], steel)
		box(Vector3(0.7, H, 0.06), Vector3(s * (W + 0.55), H / 2.0, FAR + 1.93), hazard(1.5, Color("a87a1c")))
		_glow(Vector3(0.12, H - 0.7, 0.14), Vector3(s * (W - 0.36), H / 2.0, FAR + 1.7), Vector3(-s, 0, 0), 0)
	lump([[Vector3(W * 2.0 + 2.6, 1.6, 2.6), Vector3(0, H + 0.6, FAR + 0.6)], [Vector3(W * 2.0 + 2.6, 0.5, 2.6), Vector3(0, 0.04, FAR + 0.6)]], steel)
	_glow(Vector3(W * 2.0 - 1.0, 0.12, 0.14), Vector3(0, H - 0.26, FAR + 1.7), Vector3.DOWN, 0)
	_glow(Vector3(W * 2.0 - 1.0, 0.1, 0.12), Vector3(0, 0.34, FAR + 1.86), Vector3.UP, 0)
	_shield(W * 2.0, H, Vector3(0, 0, FAR + 0.3))
	# their leaves: thick, ribbed, striped down the edge that meets the other
	for s in [-1.0, 1.0]:
		var leaf := Node3D.new()
		add_child(leaf)
		var parts := [[Vector3(W, H + 1.0, 0.7), Vector3(s * W / 2.0, H / 2.0, 0)]]
		for k in 5:
			parts.append([Vector3(W - 1.4, 0.45, 0.35), Vector3(s * (W / 2.0 + 0.5), 1.4 + k * 2.4, 0.45)])
		lump(parts, _steel_grey(), leaf, false)
		box(Vector3(0.9, H + 0.6, 0.06), Vector3(s * 0.55, H / 2.0, 0.62), hazard(1.6, Color("a87a1c")), leaf).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector3(s * (W + 0.1), 0, FAR - 1.1)
		leaf.position = out
		_doors.append([leaf, out, Vector3(0, 0, FAR - 1.1)])
	for s in [-1.0, 1.0]:
		var leaf := Node3D.new()
		add_child(leaf)
		var parts := [[Vector3(96, 20, 0.8), Vector3(0, s * 10.0, 0)]]
		for k in 9:
			parts.append([Vector3(0.6, 18.0, 0.5), Vector3(-44.0 + k * 5.0, s * 10.4, 0.5)])
		lump(parts, _steel_grey(), leaf, false)
		box(Vector3(94, 1.1, 0.06), Vector3(0, s * 0.8, 0.72), hazard(2.0, Color("a87a1c")), leaf).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector3(68.0, 7.0 + s * 19.0, FAR - 1.1)
		leaf.position = out
		_doors.append([leaf, out, Vector3(68.0, 7.0, FAR - 1.1)])


func _shield(w: float, h: float, at: Vector3) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = Vector3(0, h / 2.0, 0)
	n.mesh = q
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = CineKit.shader_mat(HangarBay.SHIELD_SHADER, {"size": Vector2(w, h), "cut": 0.0,
			"tint": Color(0.30, 0.62, 1.0) if not is_red else Color(0.34, 0.36, 0.62)})
	add_child(n)


## The dock: a dark shaft along the hangar's side, with the Mixoo-1 in it.
func _dock() -> void:
	var wall := worn(Color("1d232a"), 7.0, 0.7, 0.6, 0.2, 0.0)
	var far := worn(Color("2a323b"), 7.0, 0.7, 0.6, 0.2, 0.0)
	lump([[Vector3(92, 1, 190), Vector3(67.5, -14, -20)]], wall, null, false)
	lump([[Vector3(92, 1, 190), Vector3(67.5, 27, -20)]], wall, null, false)
	lump([[Vector3(1, 42, 190), Vector3(113, 6, -20)]], far, null, false)
	lump([[Vector3(92, 42, 1), Vector3(67.5, 6, 64)]], wall, null, false)
	# under the hall, and over its beam
	lump([[Vector3(1, 13, 100), Vector3(23.0, -7.6, -45)], [Vector3(1, 16, 100), Vector3(24.4, 21.0, -45)], [Vector3(3.2, 40, 1), Vector3(23.2, 6.6, 0.55)]], wall, null, false)
	lump([[Vector3(1.4, 14.4, 34), Vector3(23.6, 6.0, -73.6)], [Vector3(1.4, 14.4, 10), Vector3(23.6, 6.0, -5)]], wall, null, false)
	lump([[Vector3(94, 9, 1), Vector3(68, -10.5, FAR)], [Vector3(94, 9, 1), Vector3(68, 24, FAR)]], far, null, false)
	# rows of lamps, small and far: they tell how big it is
	for i in 7:
		_glow(Vector3(0.5, 0.16, 9.0), Vector3(48.0, 26.3, 40.0 - i * 20.0), Vector3.DOWN, i, 3.0)
		_glow(Vector3(0.16, 0.5, 7.0), Vector3(112.3, 9.0, 40.0 - i * 20.0), Vector3.LEFT, i + 1, 3.5)


# ---------------------------------------------------------------- the Mixoo-1

## Her hull with a hole in it where the hatch is, one mesh for each paint.
static func _hull() -> Array:
	if _kept.has("mixoo"):
		return _kept["mixoo"]
	var src := CineKit.ship("mixoo", CineKit.info("mixoo").metres, false, false)
	var at := GATE - SHIP
	var hole := AABB(at + Vector3(-1.5, 0.0, -1.35), Vector3(9.4, 2.55, 2.7))
	var tools := {}
	var todo := [[src, Transform3D.IDENTITY]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var n: Node = e[0]
		var xf: Transform3D = e[1] * ((n as Node3D).transform if n is Node3D and n != src else Transform3D.IDENTITY)
		for c in n.get_children():
			todo.append([c, xf])
		if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
			continue
		var mesh := (n as MeshInstance3D).mesh
		var out := xf.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var m := (n as MeshInstance3D).get_active_material(s)
			var paint := m.resource_name if m != null else ""
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			var st: SurfaceTool = tools[paint]
			var a := mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				var poly := []
				var box := AABB(vs[idx[i]], Vector3.ZERO)
				for k in 3:
					poly.append([vs[idx[i + k]], (out * ns[idx[i + k]]).normalized(), Vector2.ZERO])
					box = box.expand(vs[idx[i + k]])
				var polys := [poly] if not box.grow(0.01).intersects(hole) else ShipDeck._outside(poly, hole)
				for p in polys:
					for k in range(1, p.size() - 1):
						for c in [p[0], p[k], p[k + 1]]:
							st.set_normal(c[1])
							st.add_vertex(c[0])
	src.free()
	var list := []
	var cols := {"Base": Color("a5a49d"), "Base2": Color("77797a"), "material": Color("7e2620"), "Back": Color("2b2e32"), "Engine": Color("14161a"), "Glass": Color("d09a5a"), "Cube__0": Color("85888a")}
	for paint in tools:
		(tools[paint] as SurfaceTool).index()
		var c: Color = cols.get(paint, Color("8a8c8c"))
		list.append([(tools[paint] as SurfaceTool).commit(), CineKit.shader_mat(PAINT, {"col": Vector3(c.r, c.g, c.b), "scuffed": load(SCUFFED), "metal": 0.4 if paint == "Back" else 0.12, "names": load("res://assets/ground/hull_names.webp"),
				"name_at": Vector4(at.z - 3.9, at.y + 1.95, 2.4, 0.60), "number_at": Vector4(at.z - 10.2, at.y + 1.9, 7.2, 1.8)})])
	_kept["mixoo"] = list
	return list


func _mixoo(shut: bool) -> void:
	ship = Node3D.new()
	ship.name = "Mixoo1"
	ship.position = SHIP
	add_child(ship)
	for e in _hull():
		var n := MeshInstance3D.new()
		n.mesh = e[0]
		n.material_override = e[1]
		n.layers = HULL
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(n)
	var gate := Node3D.new()
	gate.position = GATE - SHIP
	ship.add_child(gate)
	_hatch(gate)
	_lock(gate)
	_ramp(gate)
	# what holds her, and what feeds her
	var steel := _steel_grey()
	for z in [-15.6, -39.6]:
		var arm := Node3D.new()
		arm.position = Vector3(0, 0, z)
		add_child(arm)
		lump([[Vector3(3.4, 0.8, 0.9), Vector3(23.6, 2.3, 0)], [Vector3(2.6, 0.3, 1.2), Vector3(23.4, 2.3, 0)], [Vector3(0.5, 2.2, 2.4), Vector3(25.2, 2.4, 0)], [Vector3(1.2, 0.35, 0.35), Vector3(22.9, 1.55, 0.3), Vector3(0, 0, 30)]], steel, arm)
		box(Vector3(0.06, 1.9, 0.4), Vector3(24.93, 2.4, 0.95), hazard(0.6, Color("a87a1c")), arm)
		box(Vector3(0.06, 1.9, 0.4), Vector3(24.93, 2.4, -0.95), hazard(0.6, Color("a87a1c")), arm)
		_clamps.append(arm)
	for i in 6:
		var e := CineKit.engine(Vector3(-11.4, -8.2, -26.0 + i * 5.2), 0.5, Color(0.62, 0.82, 1.0), i * 1.7)
		e.rotation.x = PI / 2.0          # (they blow straight down)
		(e.get_child(1) as Node3D).visible = false      # (their plumes stood under her like white cups; what they stir up says it: _leave)
		e.visible = is_red
		ship.add_child(e)
		_burners.append(e)
	_wash = ShipKit.lamp(ship, Vector3(-15.0, -7.0, -14.0), Color(0.55, 0.78, 1.0), 0.0, 13.0, false)
	_wash.set_meta("own", true)
	_burn = 0.3 if is_red else 0.0
	_blow()
	_ramp_solid = _solids([[GATE + Vector3(-2.2, 0, -1.55), Vector3(4.6, 2, 0.24)], [GATE + Vector3(-2.2, 0, 1.55), Vector3(4.6, 2, 0.24)]])
	_shut_solid = _solids([[GATE + Vector3(0.0, 0, 0), Vector3(0.6, 2, 3.4)], [Vector3(EDGE + 0.4, 0, GATE.z), Vector3(0.9, 2, 4.0)]])
	_open = 0.0 if shut else 1.0
	_want = _open
	boxes.append_array(_shut_solid if shut else _ramp_solid)
	_ramp_to(_open)


func _solids(list: Array) -> Array:
	var was := boxes.size()
	for e in list:
		solid(e[0], e[1])
	var out := boxes.slice(was)
	boxes.resize(was)
	return out


## The frame round her hatch.
func _hatch(gate: Node3D) -> void:
	var steel := worn(Color("8b8d8c"), 1.6, 0.75, 0.55, 0.25, 0.0)
	var dark := _dark()
	lump([[Vector3(1.1, 3.4, 0.42), Vector3(0.42, 1.5, -1.62)], [Vector3(1.1, 3.4, 0.42), Vector3(0.42, 1.5, 1.62)], [Vector3(1.1, 0.5, 3.66), Vector3(0.42, 2.98, 0)],
			[Vector3(0.9, 0.3, 3.66), Vector3(0.46, -0.18, 0)]], steel, gate)
	lump([[Vector3(0.16, 3.0, 0.16), Vector3(-0.2, 1.4, -1.9)], [Vector3(0.16, 3.0, 0.16), Vector3(-0.2, 1.4, 1.9)], [Vector3(0.7, 0.24, 1.9), Vector3(-0.2, 3.42, 0)]], dark, gate)
	for s in [-1.0, 1.0]:
		box(Vector3(0.03, 2.5, 0.2), Vector3(-0.145, 1.3, s * 1.62), hazard(0.4, Color("b8841e")), gate).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shiny(Vector3(0.05, 2.3, 0.05), Vector3(0.05, 1.3, s * 1.385), Vector3(0, 0, -s), Color("ffe2b6"), 1.7, gate, {"each": 1.2})
		# her own floodlights, over the ramp
		lump([[Vector3(0.45, 0.34, 0.5), Vector3(-0.35, 3.62, s * 0.7), Vector3(0, 0, 35)]], dark, gate)
		shiny(Vector3(0.05, 0.22, 0.4), Vector3(-0.54, 3.5, s * 0.7), Vector3.LEFT, Color("fff0d8"), 2.6, gate, {"throw": 0.0}).rotation_degrees.z = 35


## Behind it: her lock (LiveSet.hatch_room).
func _lock(gate: Node3D) -> void:
	var was := gate.get_child_count()
	hatch_room(gate)
	# (no lamp of the hall's shines through her side; what comes in at the hatch does)
	for n in gate.get_children():
		if n.get_index() >= was:
			_on_layer(n, LOCK)
	var in_ := ShipKit.lamp(gate, Vector3(0.1, 1.5, 0), RED if is_red else Color("b8ccec"), 1.3 if is_red else 0.7, 3.6, false)
	in_.light_cull_mask = LOCK
	in_.set_meta("own", true)
	_leak = in_


func _ramp(gate: Node3D) -> void:
	ramp = Node3D.new()
	gate.add_child(ramp)
	var steel := worn(Color("6d7277"), 1.4, 0.7, 0.5, 0.4, 0.0, true)        # (it moves: its paint goes with it)
	var tread := worn(Color("2b3238"), 0.9, 0.6, 0.6, 0.25, 0.0, true)
	var dark := _dark()
	_tip = Node3D.new()
	ramp.add_child(_tip)
	const LONG := 2.95
	var stripes := hazard(0.36, Color("b8841e"))
	for e in [[ramp, 0.0, LONG, 0.0], [_tip, LONG - 0.15, RAMP - LONG + 0.15, -0.035]]:
		var from: float = e[1]
		var l: float = e[2]
		var y: float = e[3]
		var parts := [[Vector3(l, 0.07, 2.6 if y == 0.0 else 2.36), Vector3(-from - l / 2.0, y - 0.035, 0)]]
		for s in [-1.0, 1.0]:
			parts.append([Vector3(l, 0.2, 0.1), Vector3(-from - l / 2.0, y - 0.05, s * (1.28 if y == 0.0 else 1.16))])
		# (what you walk on is dark, with a bar across it for every step)
		for i in int(l / 0.34):
			parts.append([Vector3(0.05, 0.02, 2.0), Vector3(-from - 0.24 - i * 0.34, y + 0.016, 0)])
		lump(parts, steel, e[0])
		lump([[Vector3(l - 0.12, 0.012, 2.06 if y == 0.0 else 1.86), Vector3(-from - l / 2.0, y + 0.004, 0)]], tread, e[0], false)
		for s in [-1.0, 1.0]:
			box(Vector3(l - 0.08, 0.012, 0.15), Vector3(-from - l / 2.0, y + 0.006, s * (1.14 if y == 0.0 else 1.03)), stripes, e[0]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lump([[Vector3(LONG - 0.4, 0.09, 0.24), Vector3(-LONG / 2.0, -0.17, -0.8)], [Vector3(LONG - 0.4, 0.09, 0.24), Vector3(-LONG / 2.0, -0.17, 0.8)],
			[Vector3(0.24, 0.1, 2.4), Vector3(-0.5, -0.17, 0)], [Vector3(0.24, 0.1, 2.4), Vector3(-LONG + 0.4, -0.17, 0)]], dark, ramp)
	box(Vector3(0.3, 0.06, 2.4), Vector3(-RAMP - 0.12, -0.08, 0), hazard(0.5, Color("b8841e")), _tip, Vector3(0, 0, 8))
	for i in 4:
		for s in [-1.0, 1.0]:
			shiny(Vector3(0.16, 0.02, 0.04), Vector3(-0.4 - i * 0.72, 0.055, s * 1.29), Vector3.UP, Color("ffcf8a"), 1.8, ramp)
	for s in [-1.0, 1.0]:
		var body := rod(Vector3.ZERO, Vector3(0, 1, 0), 0.075, dark, gate)
		var thin := rod(Vector3.ZERO, Vector3(0, 1, 0), 0.042, worn(Color("b9bfc4"), 0.6, 0.3, 0.25, 0.7, 0.0), gate)
		_rams.append([body, thin, s * 1.42])


static func _on_layer(n: Node, layer: int) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = layer
	for c in n.get_children():
		_on_layer(c, layer)


## Down at k 1, up against her side at 0.
func _ramp_to(k: float) -> void:
	_leak.visible = k > 0.05
	_leak.light_energy = (1.3 if is_red else 0.7) * smoothstep(0.0, 0.6, k)
	ramp.rotation.z = lerpf(-PI / 2.0, FOOT, smoothstep(0.0, 0.85, k))
	_tip.position.x = 1.72 * (1.0 - smoothstep(0.6, 1.0, k))
	for e in _rams:
		var a := Vector3(-0.1, 2.5, e[2])
		var b := ramp.transform * Vector3(-2.1, -0.02, 0)
		b.z = e[2]
		var c := a + (b - a).normalized() * minf(1.5, a.distance_to(b) * 0.62)
		_span(e[0], a, c)
		_span(e[1], a, b)


static func _span(n: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a)
	var x := y.cross(Vector3.BACK).normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y.normalized())), (a + b) / 2.0)


# ---------------------------------------------------------------- what stands about

func _gunship(at: Vector3, yaw: float, blocks := true, hard := true) -> Node3D:
	var n := Models.load_model(["res://assets/models/laat.glb"])
	if n == null:
		return Node3D.new()
	add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	if blocks:
		var on := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(at.x, 0, at.z))
		var list := []
		for z in [-2.6, 2.6]:
			list.append([Vector3(2.3, 0.34, 0.8), on * Vector3(0, 0.17, z), Vector3(0, yaw, 0)])
		lump(list, _steel_grey())
	if hard:
		solid(Vector3(at.x, 0, at.z), Vector3(3.6, 2, 12.4), yaw)
	return n


func _craft_about() -> void:
	# down both sides, nose to the middle, as they always stood
	for e in [[Vector3(-14.6, 2.04, -20.5), 142.0], [Vector3(-14.6, 2.04, -39.0), 142.0], [Vector3(-14.2, 2.04, -61.5), 142.0], [Vector3(14.6, 2.04, -72.0), 218.0]]:
		_gunship(e[0], e[1])
	# and one on the crane: over the deck by the door
	_hoist = Node3D.new()
	add_child(_hoist)
	var dark := _dark()
	var yellow := worn(Color("9c7220"), 1.6, 0.9, 0.6, 0.2, 0.0)
	lump([[Vector3(1.0, 0.9, 20.0), Vector3(HANGS.x - 3.0, 13.1, -11.0)], [Vector3(1.0, 0.9, 20.0), Vector3(HANGS.x + 3.0, 13.1, -11.0)]], dark)
	lump([[Vector3(8.0, 0.7, 0.9), Vector3(0, 3.35, -1.6)], [Vector3(8.0, 0.7, 0.9), Vector3(0, 3.35, 1.6)], [Vector3(1.2, 0.9, 4.2), Vector3(0, 3.2, 0)], [Vector3(0.4, 1.0, 0.4), Vector3(-1.2, 2.6, 1.6)],
			[Vector3(0.4, 1.0, 0.4), Vector3(1.2, 2.6, 1.6)], [Vector3(0.4, 1.0, 0.4), Vector3(-1.2, 2.6, -1.6)], [Vector3(0.4, 1.0, 0.4), Vector3(1.2, 2.6, -1.6)]], yellow, _hoist)
	_hoist.position = HANGS
	_craft = _gunship(HANGS, 76.0, false, false)
	if is_red:
		_craft.rotation_degrees = Vector3(4, 76, -7)      # (one of its clamps has let go)
	_fell_solid = _solids([[Vector3(HANGS.x, 0, HANGS.z), Vector3(13.5, 2, 9.0)]])


func _thing(called: String, x: float, z: float, yaw := 0.0, k := 1.0, tint := Color("b9c4cf"), y := 0.0, hard := true) -> Node3D:
	var n := FieldProps.model(called.get_slice("/", 0), called.get_slice("/", 1) if "/" in called else "", tint)
	if n == null:
		return null
	add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3.ONE * k), Vector3(x, y, z))
	if hard:
		var s := EnvProps.size_of(n) * k
		solid(Vector3(x, 0, z), Vector3(s.x + 0.1, 2, s.z + 0.1), yaw)
	return n


func _crate(x: float, z: float, yaw := 0.0, k := 1.0, kind := "crate", y := 0.0) -> void:
	var called: String = {"crate": "Crate", "ammo": "Ammo", "case": "Case", "generator": "Generator"}[kind]
	if ShipKit.prop(self, kind, called, Vector3(x, y, z), yaw, Color("b8c0c8"), k) != null and y < 0.1:
		solid(Vector3(x, 0, z), Vector3(1.25, 2, 1.25) * k, rad_to_deg(yaw))


func _stores() -> void:
	# by the door: a cart, cases and a desk for whoever books it all in
	for e in [["workshop/StoreCart", 6.4, -1.5, 180.0, 1.15], ["half_supply_cases", 17.6, -1.6, 180.0, 1.1], ["full_crate_stack", 20.0, -2.0, 170.0, 1.0], ["half_ammo_crates", 19.8, -5.4, 90.0, 1.0],
			["workshop/ToolCart", -9.6, -15.2, 30.0, 1.05], ["workshop/Compressor", -11.4, -13.4, 0.0, 1.2], ["workshop/GasCart", -9.2, -31.6, 70.0, 1.1],
			["full_container_short", -18.2, -8.0, 90.0, 1.2], ["full_container", -18.6, -30.0, 90.0, 1.2], ["full_generator", -17.8, -50.4, 90.0, 1.15], ["full_fuel_tank", 17.6, -60.6, 90.0, 1.2],
			["half_drums", 19.2, -52.6, 0.0, 1.0], ["half_cargo_crate", 17.0, -47.4, 12.0, 1.1], ["full_crate_stack", 19.0, -44.0, 90.0, 1.0], ["half_cargo_crate", 1.0, -2.0, 176.0, 1.1], ["full_container", -5.4, -2.4, 0.0, 1.2]]:
		_thing(e[0], e[1], e[2], e[3], e[4])
	for e in [[16.4, -36.6, 0.2, 1.1], [17.7, -36.4, -0.1, 1.1], [19.0, -37.2, 0.4, 1.0], [-9.8, -52.0, 0.4, 1.2], [-8.4, -52.6, 0.1, 1.1], [2.7, -51.7, 0.25, 1.1]]:
		_crate(e[0], e[1], e[2], e[3])
	_crate(17.0, -36.5, 0.5, 0.95, "crate", 1.24)
	_crate(15.2, -37.6, 0.7, 1.0, "ammo")
	# the hoses that fill the Mixoo-1's tanks, from a pump at the deck's edge
	_crate(20.4, -34.2, -PI / 2.0, 0.8, "generator")
	var hose := worn(Color("20242a"), 0.5, 0.5, 0.6, 0.1, 0.0)
	var red_ := worn(Color("6e2a20"), 0.5, 0.5, 0.6, 0.1, 0.0)
	cable([Vector3(20.7, 0.9, -34.0), Vector3(21.6, 1.35, -34.3), Vector3(22.9, 0.7, -34.8), Vector3(24.3, 1.5, -35.1), Vector3(25.4, 2.9, -35.2)], 0.075, hose)
	cable([Vector3(20.7, 0.7, -34.5), Vector3(21.6, 1.3, -34.9), Vector3(23.1, 0.3, -35.5), Vector3(24.4, 1.2, -35.8), Vector3(25.4, 2.5, -35.9)], 0.055, red_)
	# the desk at the walkway's bend
	var desk := Node3D.new()
	desk.position = Vector3(9.4, 0, -21.6)
	desk.rotation_degrees.y = -52.0
	add_child(desk)
	lump([[Vector3(1.5, 0.95, 0.5), Vector3(0, 0.47, 0)], [Vector3(1.62, 0.08, 0.72), Vector3(0, 1.0, 0.05), Vector3(14, 0, 0)], [Vector3(1.3, 0.62, 0.06), Vector3(0, 1.42, -0.22), Vector3(-10, 0, 0)]], _dark(), desk)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.18, 0.5)
	scr.mesh = q
	scr.material_override = CineKit.shader_mat(SCREEN, {"col": Vector3(0.35, 0.75, 1.0) if not is_red else Vector3(1.0, 0.24, 0.16), "seed": 3.0})
	scr.position = Vector3(0, 1.42, -0.18)
	scr.rotation_degrees.x = -10
	desk.add_child(scr)
	var l := ShipKit.lamp(desk, Vector3(0, 1.5, 0.5), Color("8fcfff") if not is_red else Color("ff6a4a"), 0.8, 2.2, false)
	l.light_specular = 0.1
	solid(desk.position, Vector3(1.7, 2, 0.8), -52.0)


# ---------------------------------------------------------------- outside

func _outside(deep: bool) -> void:
	var was := env.ambient_light_color
	CineKit.space_sky(env, "galaxy" if deep else SpaceSkies.pick("anaxes"), 0.8 if deep else 0.5, 0.0)
	env.ambient_light_color = was
	var sun_way := Vector3(0.7, 0.4, 0.6)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(sun_way, Vector3.ZERO)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 2.4
	sun.light_cull_mask = 2
	sun.set_meta("own", true)
	if not deep:
		var at := Vector3(-168, -92, -372)
		var globe := PlanetGlobe.make("anaxes", 186.0, -at, sun_way, 2, 2048)
		add_child(globe)
		_sky.append([globe, at])
	var other := CineKit.ship("venator", 72.0, true, true)
	add_child(other)
	other.rotation_degrees = Vector3(4, 118, 0)
	if is_red:
		other.rotation_degrees = Vector3(-6, 96, 9)
	_far(other)
	_sky.append([other, Vector3(20, 3, -300)])
	if is_red:
		_wreckage()


## On the sun's layer, and out of the hall's haze.
func _far(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 2
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			var m := (n as MeshInstance3D).get_active_material(i)
			if m is BaseMaterial3D:
				var c := m.duplicate() as BaseMaterial3D
				c.disable_fog = true
				(n as MeshInstance3D).set_surface_override_material(i, c)
	for c in n.get_children():
		_far(c)


## Pieces of the Bastion going by.
func _wreckage() -> void:
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color("6f7276")
	plate.roughness = 0.8
	plate.disable_fog = true
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(3.4, 1.3, 0.4)
	hot.disable_fog = true
	for i in 9:
		var n := Node3D.new()
		var far := rng.randf_range(110.0, 210.0)
		n.position = Vector3(rng.randf_range(-0.34, 0.4) * far, rng.randf_range(-0.05, 0.16) * far + 3.0, -far)
		add_child(n)
		var parts := []
		var big := rng.randf_range(1.0, 3.4)
		for k in 7:
			parts.append([Vector3(rng.randf_range(0.6, 2.6), rng.randf_range(0.1, 0.5), rng.randf_range(0.5, 2.2)) * big, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * big * 1.1,
					Vector3(rng.randf_range(-40, 40), rng.randf_range(0, 180), rng.randf_range(-40, 40))])
		_layer(lump(parts, plate, n, false), 2)
		_layer(lump([[Vector3(0.5, 0.12, 0.7) * big, Vector3(0.6, 0.4, 0.4) * big, Vector3(20, 40, 0)], [Vector3(0.2, 0.2, 0.9) * big, Vector3(-0.7, -0.2, 0.5) * big, Vector3(0, 70, 30)]], hot, n, false), 2)
		_bits.append([n, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.1, 0.5), Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-0.6, 0.8), rng.randf_range(-4.0, 1.0))])


static func _layer(n: VisualInstance3D, layers_: int) -> void:
	n.layers = layers_


# ---------------------------------------------------------------- light

## One of the hall's lamps: how strong it is on a normal day, and in the alarm.
func _spot(from: Vector3, to: Vector3, cold: float, red_: float, angle: float, reach: float, group := 0, shadow := false, col := RED, white := Color("d4e2ff")) -> SpotLight3D:
	var l := ShipKit.spot(self, from, to, white, cold, angle, reach, shadow)
	l.distance_fade_enabled = false
	l.spot_attenuation = 0.7
	lamps.append({"light": l, "cold": cold, "red": red_, "col": col, "group": group, "white": white})
	if shadow:
		l.shadow_blur = 1.1
		l.shadow_bias = 0.14          # (the posts beside it were ruled with fine lines)
		l.shadow_normal_bias = 4.0
		_keys.append([l, to])
	return l


func _lights() -> void:
	# rows of floods under the roof
	for i in 4:
		var z := -9.0 - i * 23.5
		_spot(Vector3(-10.5, 14.6, z), Vector3(-11.5, 0, z), 24.0, 16.0 if i % 2 == 0 else 6.0, 52.0, 25.0, i)
		_spot(Vector3(8.0, 14.6, z), Vector3(7.0, 0, z), 24.0, 15.0 if i % 2 == 1 else 6.0, 52.0, 25.0, i + 1, false, RED if i % 2 == 1 else Color("ff7a4a"))
	# their glow on the walls and the roof
	for i in 4:
		for s in [-1.0, 1.0]:
			if s > 0.0 and i < 2:
				continue
			var z := -14.0 - i * 21.0
			var o := ShipKit.lamp(self, Vector3(s * 14.0, 9.4, z), Color("bcd2ee"), 5.5, 13.5, false)
			o.light_specular = 0.2
			lamps.append({"light": o, "cold": 5.5, "red": 5.0, "col": Color("ff3a20"), "group": i})
	# the mouth's own light on the deck before it
	var m := ShipKit.lamp(self, Vector3(0, 6.0, FAR + 8.0), Color("8fc4ff"), 5.0, 17.0, false)
	lamps.append({"light": m, "cold": 5.0, "red": 1.6, "col": Color("5a7cc0"), "group": 0, "white": Color("8fc4ff")})
	# three that throw shadows: on the walkway's end, on the door, on the drill
	_spot(Vector3(9.2, 13.2, -17.0), Vector3(18.8, 0, -27.0), 30.0, 17.0, 33.0, 27.0, 0, true, Color("cfe0ff"), Color("e6eeff"))
	_spot(Vector3(17.4, 10.5, -11.0), Vector3(12.6, 0, -2.0), 20.0, 20.0, 42.0, 21.0, 1, true, Color("ff4a24"), Color("dfe9ff"))
	_spot(Vector3(4.0, 13.4, -34.0), Vector3(-3.0, 0, -44.0), 22.0, 3.0, 44.0, 25.0, 2, true)
	# her floods, on the ramp and the men at its foot
	var f := ShipKit.spot(ship, GATE - SHIP + Vector3(-0.7, 3.5, 0), GATE - SHIP + Vector3(-5.6, -1.5, 0.3), Color("ffe9cc"), 7.5, 44.0, 12.0, true)
	f.distance_fade_enabled = false
	f.light_cull_mask &= ~LOCK
	f.set_meta("own", true)
	_keys.append([f, GATE + Vector3(-5, -1.5, 0)])
	# lamps for her hull alone: from the deck's edge up along her side, and
	# down on her back from the dock's roof
	for e in [[Vector3(17.5, 9.6, -18.0), Vector3(25.6, 4.2, -21.0), 6.0, 52.0, 20.0, Color("dce8ff"), 2.6], [Vector3(17.5, 9.6, -38.0), Vector3(25.6, 4.0, -35.0), 6.0, 52.0, 20.0, Color("dce8ff"), 1.8],
			[Vector3(21.0, 0.6, -14.0), Vector3(26.4, 5.5, -19.0), 1.6, 60.0, 16.0, Color("ffcf8a"), 2.4], [Vector3(30.0, 24.0, -42.0), Vector3(34.0, 4.0, -30.0), 7.0, 58.0, 40.0, Color("9fc0ee"), 2.4],
			[Vector3(24.8, 13.0, -58.0), Vector3(34.0, 2.0, -62.0), 6.0, 60.0, 34.0, Color("a8c8f2"), 2.4]]:
		var l := ShipKit.spot(self, e[0], e[1], e[5], e[2], e[3], e[4], false)
		l.distance_fade_enabled = false
		l.light_cull_mask = HULL
		l.set_meta("own", true)
		lamps.append({"light": l, "cold": e[2], "red": e[6], "col": Color("ff5230"), "group": 0, "white": e[5]})
	for e in [[Vector3(20.9, 6.4, -10.6), -1.0], [Vector3(20.9, 6.4, -33.0), -1.0], [Vector3(-20.6, 6.9, -33.0), 1.0], [Vector3(-20.6, 6.9, -67.5), 1.0], [Vector3(7.6, 6.6, -0.9), 0.0]]:
		_beacon(e[0], e[1])


func _beacon(at: Vector3, side: float) -> void:
	var hub := Node3D.new()
	hub.position = at
	add_child(hub)
	lathe([[0.0, 0.0], [0.2, 0.0], [0.2, 0.08], [0.14, 0.12]], _dark(), at - Vector3(0, 0.12, 0), 0, 360, 20)
	var glass := CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.13, 0.06), "power": 0.0})
	lathe([[0.13, 0.0], [0.135, 0.18], [0.09, 0.26], [0.0, 0.28]], glass, at, 0, 360, 20)
	var beam := SpotLight3D.new()
	beam.light_color = RED
	beam.spot_range = 24.0
	beam.spot_angle = 30.0
	beam.spot_angle_attenuation = 0.8
	beam.spot_attenuation = 0.5
	beam.rotation_degrees.x = -20.0
	hub.add_child(beam)
	_beacons.append([hub, beam, glass, rng.randf() * TAU, side])


## The hall's lamps leave her hull alone: it has its own. And nothing small, and
## nothing in the room behind her hatch, throws a shadow (each costs a draw a lamp).
func _own_lamps() -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.layers == LOCK or (g.get_aabb().size * g.global_basis.get_scale()).length() < 1.1:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in find_children("*", "Light3D", true, false):
		if not n.has_meta("own"):
			(n as Light3D).light_cull_mask &= ~(HULL | LOCK)


func light_up(day_: float, red_: float) -> void:
	super(day_, red_)
	for e in lamps:
		if e.has("white") and red_ < 1.0:
			var c := float(e.cold) * day_ * (1.0 - red_)
			var r := float(e.red) * red_
			(e.light as Light3D).light_color = (e.white as Color).lerp(e.col, r / maxf(c + r, 0.001))


# ---------------------------------------------------------------- the ship as she dies

## A big fire: its light stands higher than a small one's, or it is all in one spot.
func _blaze(at: Vector3, size: float, reach: float, power: float) -> Dictionary:
	var f := fire(at, size, reach * 1.35, power * 2.2)
	(f.light as Light3D).position.y = 1.5 + size * 0.5
	(f.light as Light3D).light_specular = 0.25
	return f


func _wrecked() -> void:
	var steel := _steel_grey()
	var dark := _dark()
	# a girder down across the deck, one end still up in the roof
	var fallen := Node3D.new()
	add_child(fallen)
	fallen.position = Vector3(2.6, 6.2, -39.0)
	fallen.rotation_degrees = Vector3(0, 24, 37)
	var web := [[Vector3(22.0, 0.42, 1.0), Vector3(0, 0.8, 0)], [Vector3(22.0, 0.3, 0.7), Vector3(0, -0.8, 0)]]
	for k in 8:
		web.append([Vector3(0.2, 2.0, 0.26), Vector3(-9.6 + k * 2.75, 0, 0), Vector3(0, 0, 48.0 if k % 2 == 0 else -48.0)])
	lump(web, dark, fallen)
	solid(Vector3(-4.4, 0, -36.4), Vector3(8.0, 2, 2.2), 24.0)
	lump([[Vector3(9.0, 0.5, 0.6), Vector3(-9.0, 0.5, -29.6), Vector3(0, 63, 5)], [Vector3(6.0, 0.4, 0.5), Vector3(3.8, 0.35, -33.4), Vector3(0, -28, 4)]], steel)
	# plates and pieces everywhere, but not where they run
	for part in 4:
		var heap := []
		for i in 26:
			var x := rng.randf_range(-9.0, 9.6)
			var z := rng.randf_range(-22.0, 0.0) - 22.0 * part
			if part == 0 and i % 3 == 0:
				x = rng.randf_range(16.0, 21.0)
				z = rng.randf_range(-20.0, -8.0)
				x = maxf(x, 15.4 - (z + 13.2) * 0.32 + 1.5)
			heap.append([Vector3(rng.randf_range(0.12, 1.1), rng.randf_range(0.03, 0.12), rng.randf_range(0.1, 0.8)), Vector3(x, rng.randf_range(0.03, 0.1), z), Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-12, 12))])
		lump(heap, dark if part % 2 == 0 else steel)
	for e in [[Vector3(-9.6, 0.1, -17.4), 3.4, 10.0, 7.0], [Vector3(2.0, 0.1, -35.6), 3.0, 10.0, 6.5], [Vector3(18.9, 0.1, -46.0), 2.6, 9.0, 5.0], [Vector3(-12.0, 0.1, -57.0), 5.0, 13.0, 8.0], [Vector3(6.4, 0.7, -1.7), 1.8, 7.0, 4.2], [Vector3(9.8, 0.1, -70.0), 5.0, 13.0, 8.0]]:
		_blaze(e[0], e[1], e[2], e[3])
	for e in [[Vector3(-9.6, 4.2, -17.4), 6.5, 0.75], [Vector3(2.4, 4.4, -35.0), 6.0, 0.7], [Vector3(-10.0, 6.5, -57.0), 9.0, 0.8], [Vector3(9.6, 6.0, -70.0), 9.0, 0.75], [Vector3(18.0, 4.0, -46.5), 5.4, 0.65]]:
		smoke(e[0], e[1], Color(0.27, 0.19, 0.17, e[2]), 11, Vector3(0.1, 0.75, -0.25), Vector3(1.2, 1.6, 1.2), 7.0)
	# the roof is full of it
	for z in [-14.0, -34.0, -56.0]:
		smoke(Vector3(3.0, 12.2, z), 11.0, Color(0.30, 0.19, 0.17, 0.5), 10, Vector3(0.1, 0.0, -0.5), Vector3(13.0, 1.2, 9.0), 12.0)
	for e in [[Vector3(10.6, 12.6, -10.4), Vector3(0.2, -0.8, 0.1), 2.6], [Vector3(20.6, 9.4, -21.4), Vector3(-0.8, -0.3, 0), 3.4], [Vector3(-3.0, 11.4, -33.0), Vector3(0.1, -1, 0), 2.2], [Vector3(8.8, 5.2, -0.8), Vector3(-0.3, -0.3, -0.8), 3.8]]:
		sparks(e[0], e[1], e[2])
	for e in [[9.6, -9.8, 4.4, 0.4], [12.6, -21.8, 3.2, 1.2], [2.6, -21.4, 5.0, 2.5], [-4.0, -10.2, 4.2, 0.2], [15.4, -33.2, 3.6, 3.0], [18.8, -10.2, 3.0, 4.2]]:
		var x := float(e[0])
		var z := float(e[1])
		var d := float(e[2])
		var a := float(e[3])
		cable([Vector3(x, 13.6, z), Vector3(x + 0.3 * cos(a), 13.6 - d * 0.5, z + 0.3 * sin(a)), Vector3(x + 0.7 * cos(a), 13.6 - d, z + 0.6 * sin(a)), Vector3(x + 1.2 * cos(a + 0.6), 13.6 - d * 0.8, z + 0.9 * sin(a + 0.6))], 0.05)


# ---------------------------------------------------------------- an ordinary day

## Somebody of the 77th nobody has a name for.
func _hand(id: String, words: Array, clip: String, armed := false) -> TrooperRig:
	var rig := LiveStage.dressed("", TrooperRig.look_for(LiveStage.nobody(id, words)), armed)
	rig.anim = clip
	add_child(rig)
	LiveStage.show_up(rig)
	return rig


func _stands(rig: TrooperRig, x: float, z: float, yaw: float, y := 0.0) -> TrooperRig:
	rig.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, y, z))
	return rig


func _busy() -> void:
	# a squad at drill, two by two, round and round the long way
	for i in 6:
		var r := _hand("drill%d" % i, ["trooper"] if i > 0 else ["trooper", "sergeant"], "walk/march", true)
		_crowd.append({"rig": r, "way": "drill", "at": -1.35 * float(i / 2), "side": 0.5 if i % 2 == 0 else -0.5, "pace": 1.41})
	# two pilots and the man who keeps their ship flying
	_stands(_hand("pilot_a", ["pilot"], "life/talking"), -8.4, -19.6, 118.0)
	_stands(_hand("pilot_b", ["pilot"], "walk/folded"), -7.1, -20.2, -66.0)
	_stands(_hand("mech_a", ["engineer"], "life/wrench"), -10.7, -15.8, 218.0)
	# stores: one lifts, one carries, one ticks it off (he keeps clear of the
	# squad's two lanes, and meets the one who walks across a good metre apart)
	_stands(_hand("hand_a", ["trooper"], "life/lift_box"), 15.37, -35.84, 150.0)
	_stands(_hand("hand_b", ["engineer"], "life/datapad"), 13.4, -36.6, 74.0).hand_prop(CrewWalk._datapad())
	var c := _hand("hand_c", ["trooper"], "walk/carry")
	ShipKit.prop(c, "case", "Case", Vector3(0, 0.98, 0.42), 0.0, Color("aab2ba"), 0.6)
	_crowd.append({"rig": c, "way": "to", "a": Vector2(12.4, -39.2), "b": Vector2(3.6, -50.0), "at": 6.0, "pace": 1.09})
	# at the desk, and one on his way across
	_stands(_hand("desk", ["trooper", "corporal"], "life/typing"), 8.86, -21.18, 128.0)
	var w := _hand("walks", ["trooper"], "walk/plain", true)
	_crowd.append({"rig": w, "way": "to", "a": Vector2(5.2, -6.0), "b": Vector2(9.6, -58.0), "at": 10.0, "pace": 1.21})
	_stands(_hand("lean", ["trooper"], "life/sit_chat"), -8.6, -51.2, 20.0, 0.9)


## Where a man of the crowd is after so many metres of his way.
func _along(e: Dictionary, s: float) -> Transform3D:
	if e.way == "to":
		var a: Vector2 = e.a
		var b: Vector2 = e.b
		var l := a.distance_to(b)
		var turn := 1.6                               # (metres' worth of time to turn round in)
		s = fposmod(s, 2.0 * (l + turn))
		var back := s > l + turn
		if back:
			s -= l + turn
		var p := (a.lerp(b, minf(s / l, 1.0)) if not back else b.lerp(a, minf(s / l, 1.0)))
		var d := (b - a) if not back else (a - b)
		return Transform3D(Basis(Vector3.UP, atan2(d.x, d.y) + PI * smoothstep(l, l + turn, s)), Vector3(p.x, 0, p.y))
	# down one lane, round, and back up the other
	var r := 2.6
	var x := -2.6
	var z0 := -24.0
	var z1 := -70.0
	var l := z0 - z1
	s = fposmod(s, 2.0 * l + TAU * r)
	var at := Vector3.ZERO
	var yaw := 0.0
	if s < l:
		at = Vector3(x + r, 0, z0 - s)
		yaw = PI
	elif s < l + PI * r:
		var a := (s - l) / r
		at = Vector3(x + r * cos(a), 0, z1 - r * sin(a))
		yaw = PI + a
	elif s < 2.0 * l + PI * r:
		at = Vector3(x - r, 0, z1 + (s - l - PI * r))
		yaw = 0.0
	else:
		var a := (s - 2.0 * l - PI * r) / r
		at = Vector3(x - r * cos(a), 0, z0 + r * sin(a))
		yaw = a
	var b := Basis(Vector3.UP, yaw)
	return Transform3D(b, at + b.x * float(e.side))


# ---------------------------------------------------------------- where they stand

func _plan() -> void:
	# walls: port, back (with the door in it), the mouth, starboard with the gate in its rail
	for e in [[Vector3(-22.4, 0, -45), Vector3(2.4, 2, 92)], [Vector3(-7.0, 0, 0.5), Vector3(33.0, 2, 1.9)], [Vector3(19.7, 0, 0.5), Vector3(10.2, 2, 1.9)], [Vector3(0, 0, FAR - 0.2), Vector3(46, 2, 3.2)],
			[Vector3(EDGE + 0.6, 0, (GATE.z + 1.6) / 2.0), Vector3(1.0, 2, -(GATE.z + 1.6))], [Vector3(EDGE + 0.6, 0, (GATE.z - 1.6 + FAR) / 2.0), Vector3(1.0, 2, GATE.z - 1.6 - FAR)],
			[Vector3(DOOR - 2.7, 0, 7.0), Vector3(1.0, 2, 14.4)], [Vector3(DOOR + 2.7, 0, 7.0), Vector3(1.0, 2, 14.4)], [Vector3(DOOR, 0, 11.6), Vector3(6, 2, 1)],
			[GATE + Vector3(4.4, 0, -1.75), Vector3(8.4, 2, 0.5)], [GATE + Vector3(4.4, 0, 1.75), Vector3(8.4, 2, 0.5)], [GATE + Vector3(8.2, 0, 0), Vector3(0.6, 2, 4)]]:
		solid(e[0], e[1])
	for i in RIBS.size():
		solid(Vector3(-21.6, 0, RIBS[i]), Vector3(2.0, 2, 1.8))
		solid(Vector3(21.9, 0, RIBS[i]), Vector3(2.0, 2, 1.8))
	# the corridor and the door
	mark("in", Vector3(DOOR, 0, 6.4), 180.0)
	for i in 6:
		mark("in%d" % (i + 1), Vector3(DOOR + (0.62 if i % 2 == 0 else -0.62), 0, 3.4 + i * 0.95), 180.0)
	mark("door", Vector3(DOOR, 0, -1.4), 180.0)
	mark("door2", Vector3(DOOR + 1.3, 0, -1.9), 180.0)
	mark("door3", Vector3(DOOR - 1.4, 0, -2.0), 180.0)
	# the way across
	mark("way1", Vector3(13.2, 0, -6.4), 170.0)
	mark("way2", Vector3(15.4, 0, -13.2), 168.0)
	mark("way3", Vector3(17.6, 0, -20.2), 165.0)
	mark("way1b", Vector3(12.0, 0, -6.8), 170.0)
	mark("way2b", Vector3(14.2, 0, -13.8), 168.0)
	mark("way3b", Vector3(16.5, 0, -21.0), 160.0)
	# her ramp: its foot, both sides of it, on it, at the top
	mark("foot", Vector3(20.2, 0, GATE.z), 90.0)
	mark("foot2", Vector3(19.4, 0, GATE.z + 0.95), 90.0)
	mark("foot3", Vector3(19.4, 0, GATE.z - 0.95), 90.0)
	mark("wave", Vector3(20.35, 0, GATE.z + 1.95), -22.0)          # beside it, turned to the door
	mark("wave2", Vector3(20.35, 0, GATE.z - 1.95), -22.0)
	mark("down", Vector3(19.6, 0, GATE.z), -90.0)                 # just come off it
	mark("ramp", _on(GATE + Vector3(-2.4, 0, 0)), 90.0)
	mark("ramp_down", _on(GATE + Vector3(-2.0, 0, 0)), -90.0)
	mark("ramp_top", GATE + Vector3(0.5, 0, 0), -90.0)
	mark("sill", GATE + Vector3(0.75, 0, 0.9), -112.0)
	mark("sill2", GATE + Vector3(0.75, 0, -0.9), -68.0)
	for i in 8:
		mark("lock%d" % (i + 1), GATE + Vector3(1.9 + 1.25 * float(i / 2), 0, 0.72 if i % 2 == 0 else -0.72), -90.0)
	mark("lock", GATE + Vector3(3.4, 0, 0), -90.0)
	mark("button", GATE + Vector3(0.72, 0, 0.90), 0.0)      # (he reaches out to his left)
	# where she is met: the Admiral, whoever he meets, and those beside them
	mark("host", Vector3(16.6, 0, -27.6), 88.0)
	mark("host2", Vector3(15.7, 0, -26.3), 96.0)
	mark("host3", Vector3(15.5, 0, -29.0), 80.0)
	mark("guest", Vector3(18.5, 0, -27.5), -90.0)
	mark("guest2", Vector3(17.75, 0, -28.15), -62.0)      # (between the two of you: from no camera behind anybody)
	mark("guest3", Vector3(19.0, 0, -26.1), -104.0)
	mark("guest4", Vector3(19.9, 0, -29.1), -80.0)
	mark("guard", Vector3(21.0, 0, GATE.z + 2.25), -90.0)
	mark("guard2", Vector3(20.9, 0, GATE.z - 2.35), -90.0)     # (seen between the Commander and you, not right behind a head)
	mark("guard3", Vector3(18.4, 0, GATE.z + 3.6), 180.0)
	mark("guard4", Vector3(18.4, 0, GATE.z - 3.6), 0.0)
	# the rest of the deck
	mark("desk", Vector3(8.86, 0, -21.18), 128.0)
	mark("crates", Vector3(15.6, 0, -35.7), 160.0)
	mark("rail", Vector3(21.0, 0, -38.6), 90.0)
	mark("middle", Vector3(1.0, 0, -30.0), 180.0)
	mark("gunship", Vector3(-9.2, 0, -21.4), -120.0)
	mark("mouth", Vector3(0.0, 0, FAR + 5.0), 180.0)


## On the ramp under a point, or the deck.
func _on(p: Vector3) -> Vector3:
	return Vector3(p.x, _floor(Vector2(p.x, p.z)), p.z)


func _floor(p: Vector2) -> float:
	if _gone >= 0.0:
		# (she's off, and leans as she goes: her deck where it is by now)
		var on := ship.transform.affine_inverse() * Vector3(p.x, ship.position.y, p.y) + SHIP - GATE
		if on.x > -0.4 and on.x < 9.0 and absf(on.z) < 1.9:
			return (ship.transform * Vector3(on.x + GATE.x - SHIP.x, GATE.y - SHIP.y, on.z + GATE.z - SHIP.z)).y
	var x := p.x - GATE.x
	if absf(p.y - GATE.z) > 1.9 or x < -RAMP - 0.5 or x > 9.0:
		return 0.0
	if x >= 0.0:
		return GATE.y if _gone < 0.0 else 0.0
	if _open < 0.5:
		return 0.0
	return maxf(0.0, GATE.y + x * tan(FOOT))


func _cameras() -> void:
	var span := func(x0: float, x1: float, z0: float, z1: float) -> AABB:
		return AABB(Vector3(x0, -1, z0), Vector3(x1 - x0, 1.75, z1 - z0))
	# aboard her
	camera("lock", GATE + Vector3(7.2, 2.25, 0.75), GATE + Vector3(0.6, 0.95, -0.15), 64.0, AABB(GATE + Vector3(-0.3, -0.5, -2), Vector3(9, 4, 4)))
	camera("sill", GATE + Vector3(2.6, 1.75, -0.85), GATE + Vector3(-2.6, 0.2, 0.3), 58.0)
	camera("aboard", GATE + Vector3(1.0, 2.3, 1.2), GATE + Vector3(6.0, 0.9, -0.4), 62.0)
	_eyes = ["lock", "sill", "aboard"]
	# the ramp, and the men who come down it or run up it
	camera("ramp", Vector3(16.2, 2.8, -33.4), GATE + Vector3(-2.6, 0.2, 0.3), 50.0, AABB(Vector3(20.6, 0.05, GATE.z - 2), Vector3(4.6, 3, 4)))
	camera("arrive", Vector3(14.4, 2.1, -33.0), GATE + Vector3(-1.2, 1.1, 0.4), 52.0)
	camera("foot", Vector3(15.0, 2.7, -32.6), "lead", 50.0, span.call(11.0, 21.4, -32.0, -20.0))
	# the corridor's door, and the way across
	camera("door", Vector3(8.2, 2.9, -7.4), "lead", 50.0, [span.call(9.0, 15.0, -4.6, 13.0)])
	camera("way", Vector3(19.4, 2.9, -13.6), "lead", 52.0, span.call(9.0, 21.0, -12.0, -4.6))
	camera("way2", Vector3(12.2, 2.8, -24.4), "lead", 50.0, span.call(9.0, 21.0, -20.0, -12.0))
	# the meeting
	camera("meet", Vector3(17.9, 2.55, -21.9), Vector3(17.5, 1.25, -28.5), 50.0)
	camera("host", Vector3(19.35, 2.2, -26.2), Vector3(16.3, 1.48, -27.75), 40.0)      # (over the head of whoever stands there)
	camera("guest", Vector3(15.9, 1.9, -26.4), Vector3(18.8, 1.55, -28.2), 44.0)
	camera("off", Vector3(14.8, 2.35, -30.6), Vector3(17.0, 1.5, -18.0), 50.0)          # he goes back to his bridge
	# the whole of it, as the picture had it
	camera("hall", Vector3(4.2, 3.2, -13.5), Vector3(0.6, 3.6, -60.0), 62.0)
	camera("fall", Vector3(18.8, 1.9, -23.4), Vector3(9.0, 3.4, -10.0), 58.0)
	camera("leaves", Vector3(11.6, 1.5, -35.6), Vector3(26.0, 4.6, -25.0), 60.0)
	camera("last", Vector3(15.4, 1.4, -11.2), Vector3(20.6, 5.0, -41.0), 52.0)          # she goes, and the doors close on the mouth
	camera("mouth", Vector3(5.6, 2.9, -62.0), Vector3(-1.0, 5.0, FAR), 56.0)
	camera("bay", Vector3(-6.0, 3.0, -16.0), "lead", 54.0, [span.call(-20.0, 9.0, -34.0, 0.0)])
	camera("fore", Vector3(12.6, 3.1, -46.0), "lead", 54.0, [span.call(-20.0, 21.0, -90.0, -34.0)])


# ---------------------------------------------------------------- what happens

func cue(what: String, args := []) -> bool:
	var a := String(args[0]) if args.size() > 0 else ""
	match what:
		"ramp":
			_want = 0.0 if a == "shut" else 1.0
			if _want != _open:
				Sfx.play_at("ramp_move", ramp, 2.0)
				for b in _shut_solid + _ramp_solid:
					boxes.erase(b)
				boxes.append_array(_shut_solid if _want == 0.0 else _ramp_solid)
			else:
				done.emit("ramp")
		"doors":
			_door_to = 0.0 if a == "open" else 1.0
			if args.size() > 1 and String(args[1]).is_valid_float():
				_door_t = maxf(0.5, float(args[1]))
			Sfx.play_at("field_door", _doors[1][0], 6.0)
			if turns == 0.0:
				turns = 0.6
		"quake":
			_quake(float(a) if a.is_valid_float() else 0.6)
		"alarm":
			turns = 0.0 if a == "off" else 1.0
		"fall":
			if _fell < 0.0:
				_fell = 0.0
				Sfx.play_at("hit_metal", _craft, 6.0)
		"leave":
			_leave()
		_:
			return false
	return true


func _once(p: CPUParticles3D, burst := 0.85) -> void:
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = burst
	p.finished.connect(p.queue_free)


func _quake(k: float) -> void:
	Sfx.play_at("hull_quake", ship, 2.0 * k)
	jolt_wires(0.5, k)
	# dust off the roof, near whoever is watching
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var at := (cam.global_position - cam.global_basis.z * 9.0) if cam != null else Vector3(15, 0, -15)
	for i in int(3 + 5 * k):
		_once(smoke(Vector3(clampf(at.x + rng.randf_range(-7, 7), -18, 19), 10.5, clampf(at.z + rng.randf_range(-7, 7), -80, -2)), 1.7, Color(0.46, 0.41, 0.38, 0.34), 9, Vector3(0, -3.2, 0), Vector3(0.9, 0.1, 0.9), 2.8), 0.7)


func _leave() -> void:
	if _gone >= 0.0:
		return
	_gone = 0.0
	if _want > 0.0:
		cue("ramp", ["shut"])
	Sfx.play_at("ramp_thud", ship, 4.0)
	Sfx.play_at("shuttle_leave", ship, 4.0, 0.0, 0.7)


func _flick(group: int) -> float:
	if red <= 0.0 or group % 3 != 1:
		return 1.0
	# (the third of them that is about to go: slow dips, no strobing)
	return 0.55 + 0.45 * smoothstep(-0.6, 0.2, sin(t * 2.3) + 0.5 * sin(t * 1.27 + group))


func tick(delta: float) -> void:
	super(delta)
	if red > 0.0:
		light_up(day, red)
	for b in _beacons:
		var on := turns > 0.0
		(b[0] as Node3D).visible = on
		if on:
			(b[0] as Node3D).rotation.y = TAU * t / 1.7 + float(b[3])
			(b[1] as Light3D).light_energy = 9.0 * turns
		(b[2] as ShaderMaterial).set_shader_parameter("power", 0.12 + 2.4 * turns * pow(0.5 + 0.5 * cos(TAU * t / 1.7 + float(b[3])), 2.0))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		for e in _sky:
			(e[0] as Node3D).position = cam.global_position + (e[1] as Vector3)
		# A shadow costs a second drawing of all the lamp lights: only near the picture.
		var mid := cam.global_position - cam.global_basis.z * 6.0
		for e in _keys:
			LampShadows.want(e[0], (e[1] as Vector3).distance_to(mid) < 15.0)
	for b in _bits:
		(b[0] as Node3D).rotate(b[1], float(b[2]) * delta)
		(b[0] as Node3D).position += (b[3] as Vector3) * delta
	for e in _crowd:
		e.at = float(e.at) + float(e.pace) * delta
		(e.rig as Node3D).transform = _along(e, e.at)
	if _open != _want:
		_open = move_toward(_open, _want, delta / RAMP_T)
		_ramp_to(_open)
		if _open == _want:
			Sfx.play_at("ramp_thud", ramp, 3.0)
			done.emit("ramp")
	if _door != _door_to:
		_door = move_toward(_door, _door_to, delta / _door_t)
		for e in _doors:
			(e[0] as Node3D).position = (e[1] as Vector3).lerp(e[2], _door)
		if _door == _door_to:
			Sfx.play_at("crate_land", _doors[1][0], 8.0)
			done.emit("doors")
	if _fell >= 0.0 and _fell < 8.0:
		_drop(delta)
	if _gone >= 0.0:
		_fly(delta)


## The gunship on the crane: its other clamps let go, it falls, it lands on
## its nose and sits down.
func _drop(delta: float) -> void:
	var was := _fell
	_fell += delta
	const HANG := 0.45
	const LANDS := HANG + 1.17
	var a := Vector3(4, 76, -7) if is_red else Vector3(0, 76, 0)
	var y := HANGS.y - 4.905 * maxf(0.0, _fell - HANG) ** 2.0
	var tip := smoothstep(0.0, LANDS, _fell)
	var lies := smoothstep(LANDS, LANDS + 0.55, _fell)
	_craft.position = Vector3(HANGS.x, maxf(y, 2.5 - 0.95 * lies * lies), HANGS.z)
	_craft.rotation_degrees = (a + Vector3(13, 0, 6) * tip).lerp(Vector3(5, 73, 12), lies)
	_hoist.rotation_degrees.z = 9.0 * tip + 5.0 * sin(_fell * 5.0) * exp(-_fell * 0.7) * tip
	if was < LANDS and _fell >= LANDS:
		boxes.append_array(_fell_solid)
		Sfx.play_at("boom_big", _craft, 4.0)
		Sfx.play_at("bridge_fall", _craft, 4.0)
		_quake(0.8)
		for i in 6:
			var d := TAU * i / 6.0
			_once(smoke(Vector3(HANGS.x + 3.0 * cos(d), 0.6, HANGS.z + 3.0 * sin(d)), 3.4, Color(0.42, 0.33, 0.29, 0.85), 12, Vector3(cos(d) * 3.4, 0.7, sin(d) * 3.4), Vector3(1.6, 0.3, 1.6), 3.2), 0.95)
		for e in [[Vector3(HANGS.x + 2.6, 0.2, HANGS.z - 2.6), 3.6, 10.0, 7.5], [Vector3(HANGS.x - 1.4, 2.6, HANGS.z - 0.4), 4.2, 11.0, 6.0], [Vector3(HANGS.x + 6.2, 0.1, HANGS.z - 1.6), 2.0, 7.0, 4.0]]:
			var f := _blaze(e[0], e[1], e[2], e[3])
			(f.light as Light3D).light_cull_mask &= ~(HULL | LOCK)
			f.on = 0.0
			_late.append(f)
		smoke(Vector3(HANGS.x, 4.6, HANGS.z), 6.5, Color(0.22, 0.155, 0.14, 0.8), 13, Vector3(0.2, 1.0, -0.2), Vector3(2.4, 1.4, 1.6), 6.0).preprocess = 0.0
		var bits := []
		for i in 30:
			bits.append([Vector3(rng.randf_range(0.1, 0.8), rng.randf_range(0.03, 0.14), rng.randf_range(0.1, 0.6)), Vector3(HANGS.x + rng.randf_range(-7, 8), rng.randf_range(0.03, 0.14), HANGS.z + rng.randf_range(-6, 6)), Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 180), rng.randf_range(-20, 20))])
		lump(bits, _dark())
		done.emit("fall")
	for f in _late:
		f.on = move_toward(float(f.on), 1.0, delta / 0.4)


func _is_aboard(n: Node) -> bool:
	if not n is TrooperRig:
		return false
	var p := (n as Node3D).position - ship.position - (GATE - SHIP)
	return p.x > -0.3 and p.y > -0.8 and absf(p.z) < 2.2


func _blow() -> void:
	_wash.visible = _burn > 0.01
	_wash.light_energy = 9.0 * _burn
	for e: Node3D in _burners:
		e.visible = _burn > 0.01
		for part in e.get_children():
			if part is MeshInstance3D and (part as MeshInstance3D).material_override is ShaderMaterial:
				((part as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", _burn)


## Her clamps let go, she lifts off them, slides clear of the hall and is off.
func _fly(delta: float) -> void:
	_gone += delta
	var free := smoothstep(0.0, 1.1, _gone)
	for c in _clamps:
		(c as Node3D).position.x = -2.4 * free
	_burn = move_toward(_burn, 1.0, delta / 1.4)
	_blow()
	# her lift jets stir up what lies on the deck: it comes in over the edge
	for i in 7:
		var when := 0.25 + 0.09 * float(absi(i - 3))
		if _gone - delta < when and _gone >= when:
			_once(smoke(Vector3(EDGE + 0.6, 0.35, lerpf(-42.0, -13.0, float(i) / 6.0)), 2.6, Color(0.60, 0.60, 0.64, 0.30), 14, Vector3(-2.3, 0.35, 0), Vector3(0.6, 0.25, 1.9), 3.4), 0.25)
	var up := 2.1 * smoothstep(0.3, 2.3, _gone)
	var out := 1.15 * pow(maxf(0.0, _gone - 1.1), 2.0)
	var ahead := 2.2 * pow(maxf(0.0, _gone - 5.2), 2.0)
	var to := SHIP + Vector3(minf(out, 40.0), up + 0.06 * sin(_gone * 1.7) * free, -ahead)
	var at := ship.position
	var aboard := get_children().filter(_is_aboard)
	# (you, looking out of your own eyes: her hatch is shut, you only hear it)
	var still := stage != null and stage.view != "room"
	if still:
		to = at
	var by := to - at
	var was := ship.transform
	ship.position = to
	ship.rotation = Vector3(0, 0, 0.0 if still else -0.022 * smoothstep(1.6, 3.2, _gone))
	var takes := ship.transform * was.affine_inverse()
	for n: Node3D in aboard:
		var along := takes * n.position - n.position
		var m: LiveMan = null
		for o: LiveMan in (stage.men.values() if stage != null else []):
			m = o if o.rig == n else m
		if m != null:
			m.carried(along)
		else:
			n.position += along
	for c in _eyes:
		cams[c].at += by
		if cams[c].room is AABB:
			cams[c].room = AABB((cams[c].room as AABB).position + by, (cams[c].room as AABB).size)
		cams[c].look += by
	if _gone - delta < 6.5 and _gone >= 6.5:
		done.emit("leave")
