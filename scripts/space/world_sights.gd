class_name WorldSights
## Where a world stands in a space battle and what hangs round it: moons,
## rings, a gas giant far behind, a second sun, stations in orbit (v0.76,
## Casper: "so its not just the same planet every space battle").
##
## Places in the sky are Vector2(degrees left of straight ahead, degrees above
## the horizon). A battle opens looking down at about -7 to -57 degrees, so
## what should show at once hangs a little under the horizon.

const DIR := "res://assets/space/orbit/"

## at: its middle, from the middle of the battle. r: how big. sun: where its
## light comes from. sky: how far the painted sky is moved to clear the planet.
const SEATS := {
	"right": {"at": Vector3(-150, -98, 196), "r": 150.0, "sun": Vector3(0.9, 0.32, 0.3), "sky": Vector2.ZERO},
	"left": {"at": Vector3(168, -112, 186), "r": 150.0, "sun": Vector3(0.32, 0.5, -0.62), "sky": Vector2(-58, 0)},
	"low": {"at": Vector3(-46, -254, 152), "r": 212.0, "sun": Vector3(0.88, 0.42, 0.12), "sky": Vector2(0, 14)},
	"far": {"at": Vector3(-150, -112, 370), "r": 92.0, "sun": Vector3(0.8, 0.36, -0.36), "sky": Vector2.ZERO},
}
const SEAT_OF := {
	"right": ["coruscant", "naboo", "geonosis", "felucia", "alderaan", "utapau", "ilum", "nal_hutta", "ord_mantell", "serenno", "corporate_hub"],
	"left": ["kamino", "kashyyyk", "corellia", "ryloth", "christophsis", "dathomir", "mandalore", "bothawui", "raxus", "florrum", "chandrila"],
	"low": ["mustafar", "anaxes", "mygeeto", "cato_neimoidia", "rodia", "onderon", "tatooine", "kuat", "umbara", "carida"],
	"far": ["nar_shaddaa", "saleucami", "lothal", "ylesia", "toydaria", "dantooine", "muunilinst", "brentaal"],
}

## map: a picture in DIR, or a world or kind PlanetGlobe can paint. size: how
## many degrees across half of it is. ring: [inner, outer, tilt, colour].
const SIGHTS := {
	"naboo": [{"map": "ganymede", "at": Vector2(21, -12), "size": 2.4}, {"map": "europa", "at": Vector2(33, -20), "size": 1.0}],
	"coruscant": [{"map": "callisto", "at": Vector2(17, -11), "size": 1.5}, {"map": "ganymede", "at": Vector2(30, -15), "size": 0.9}],
	"mustafar": [{"map": "jupiter", "at": Vector2(26, -11), "size": 9.0, "far": 900.0}],
	"nar_shaddaa": [{"map": "nal_hutta", "at": Vector2(20, -17), "size": 15.0, "far": 760.0}],
	"nal_hutta": [{"map": "nar_shaddaa", "at": Vector2(17, -14), "size": 3.0}],
	"onderon": [{"map": "jungle", "at": Vector2(-20, -9), "size": 4.2}, {"map": "callisto", "at": Vector2(28, -10), "size": 1.1}],
	"mandalore": [{"map": "callisto", "at": Vector2(-18, -14), "size": 3.2}],
	"tatooine": [{"map": "ganymede", "at": Vector2(-24, -9), "size": 1.8}, {"map": "io", "at": Vector2(-31, -11), "size": 0.9}, {"map": "callisto", "at": Vector2(14, -8.5), "size": 1.2}],
	"kashyyyk": [{"map": "ganymede", "at": Vector2(-20, -13), "size": 2.0}, {"map": "pluto", "at": Vector2(-31, -20), "size": 1.0}],
	"corellia": [{"map": "chandrila", "at": Vector2(-17, -12), "size": 2.6}, {"map": "ganymede", "at": Vector2(-29, -17), "size": 1.2}],
	"kamino": [{"map": "europa", "at": Vector2(-19, -13), "size": 1.6}, {"map": "ganymede", "at": Vector2(-12, -10), "size": 0.8}],
	"alderaan": [{"map": "europa", "at": Vector2(19, -13), "size": 1.5}],
	"dathomir": [{"map": "io", "at": Vector2(-16, -12), "size": 2.6}, {"map": "pluto", "at": Vector2(-27, -18), "size": 1.4}],
	"ryloth": [{"map": "pluto", "at": Vector2(-20, -14), "size": 1.8}, {"map": "callisto", "at": Vector2(-31, -11), "size": 0.9}],
	"utapau": [{"map": "ganymede", "at": Vector2(24, -13), "size": 1.3}, {"map": "pluto", "at": Vector2(14, -10), "size": 0.8}, {"map": "callisto", "at": Vector2(34, -22), "size": 1.0}],
	"dantooine": [{"map": "ganymede", "at": Vector2(14, -14), "size": 2.0}, {"map": "pluto", "at": Vector2(24, -10), "size": 1.0}],
	"lothal": [{"map": "europa", "at": Vector2(10, -15), "size": 1.7}, {"map": "ganymede", "at": Vector2(27, -11), "size": 1.1}],
	"felucia": [{"map": "io", "at": Vector2(22, -13), "size": 1.5}],
	"christophsis": [{"map": "europa", "at": Vector2(-22, -12), "size": 2.0}],
	"mygeeto": [{"map": "saturn", "at": Vector2(24, -9), "size": 5.0, "far": 900.0}],
	"muunilinst": [{"map": "ringed_violet", "at": Vector2(22, -16), "size": 8.0, "far": 900.0}],
	"saleucami": [{"map": "pluto", "at": Vector2(17, -15), "size": 2.8}],
	"florrum": [{"map": "io", "at": Vector2(-20, -13), "size": 1.2}],
	"serenno": [{"map": "callisto", "at": Vector2(23, -14), "size": 1.7}],
	"raxus": [{"map": "ganymede", "at": Vector2(-19, -12), "size": 1.3}],
	"bothawui": [{"map": "pluto", "at": Vector2(-18, -11), "size": 1.4}, {"map": "callisto", "at": Vector2(-28, -19), "size": 1.0}],
	"ylesia": [{"map": "jupiter", "at": Vector2(24, -14), "size": 6.0, "far": 900.0}],
	"toydaria": [{"map": "pluto", "at": Vector2(20, -12), "size": 1.5}],
	"chandrila": [{"map": "ganymede", "at": Vector2(-18, -13), "size": 2.4}, {"map": "europa", "at": Vector2(-29, -19), "size": 1.2}],
	"corporate_hub": [{"map": "callisto", "at": Vector2(18, -13), "size": 2.0}, {"map": "io", "at": Vector2(29, -18), "size": 1.1}],
	"kuat": [{"map": "ganymede", "at": Vector2(-25, -9), "size": 1.4}],
	"ord_mantell": [{"map": "ganymede", "at": Vector2(20, -12), "size": 1.6}, {"map": "io", "at": Vector2(29, -16), "size": 1.0}],
}
## Rings round the world itself: [inner, outer] in planets, [lean, turn] in
## degrees, two colours.
const RINGS := {
	"geonosis": {"reach": [1.32, 2.15], "lean": Vector2(24, -34), "cols": ["c98a5c", "7a4630"]},
	"christophsis": {"reach": [1.45, 1.95], "lean": Vector2(27, 30), "cols": ["a8e4ea", "4c8ca8"]},
	"saleucami": {"reach": [1.4, 2.3], "lean": Vector2(17, 24), "cols": ["cbb8c0", "7c6470"]},
	"muunilinst": {"reach": [1.5, 1.85], "lean": Vector2(14, -28), "cols": ["d8dce0", "8894a0"]},
}

const MAPPED := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A moon or a gas giant from a flat map of it, lit from one side.
uniform sampler2D map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform mat3 turn;
uniform vec3 sun;
uniform float air = 0.0;    // 0 bare rock, 1 a ball of gas: how soft its edges are
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 n = normalize(way);
	vec3 p = turn * n;
	vec2 uv = vec2(atan(p.x, p.z) / 6.2831853 + 0.5, acos(clamp(p.y, -1.0, 1.0)) / 3.1415927);
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	dx.x -= round(dx.x); dy.x -= round(dy.x);
	vec3 c = textureGrad(map, uv, dx, dy).rgb;
	float l = dot(n, sun);
	float day = mix(smoothstep(-0.02, 0.45, l), smoothstep(-0.18, 0.85, l), air);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float edge = clamp(dot(n, view), 0.0, 1.0);
	ALBEDO = c * (vec3(0.018, 0.024, 0.04) + day * 0.86) * mix(1.0, smoothstep(0.0, 0.5, edge) * 0.5 + 0.5, air);
}
"

const RING := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Dust and ice in thin bands, with the world's shadow across them.
uniform vec4 col : source_color;
uniform vec4 col2 : source_color;
uniform float seed;
uniform vec3 sun;
uniform float rad;
uniform float inner;
uniform float outer;
varying vec3 off;
float h1(float x) { return fract(sin(x * 127.1 + seed) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void vertex() { off = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz; }
void fragment() {
	float d = length(off) / rad;
	float t = (d - inner) / (outer - inner);
	float wide = fwidth(t);
	float a = 0.55 * n1(t * 9.0) + 0.3 * n1(t * 31.0 + 7.0) + 0.25 * mix(n1(t * 120.0 + 3.0), 0.5, clamp(wide * 90.0, 0.0, 1.0)) + 0.15 * mix(n1(t * 420.0), 0.5, clamp(wide * 300.0, 0.0, 1.0));
	a = smoothstep(0.32, 0.95, a) * smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.88, t);
	a *= 1.0 - 0.92 * smoothstep(0.03, 0.0, abs(t - 0.62) - 0.012);
	// In the world's shadow?
	float along = dot(off, sun);
	float miss = length(off - sun * along) / rad;
	float lit = along > 0.0 ? 1.0 : smoothstep(0.985, 1.03, miss);
	ALBEDO = mix(col2.rgb, col.rgb, n1(t * 14.0 + 40.0)) * (0.035 + 0.80 * lit);
	ALPHA = a * 0.82;
}
"

static var _maps := {}


static func seat(pid: String) -> Dictionary:
	for s in SEAT_OF:
		if pid in SEAT_OF[s]:
			return SEATS[s]
	return SEATS[SEATS.keys()[absi(hash(pid)) % SEATS.size()]]


static func way(at: Vector2) -> Vector3:
	var left := deg_to_rad(at.x)
	var up := deg_to_rad(at.y)
	return Vector3(sin(left) * cos(up), sin(up), cos(left) * cos(up))


## Everything that hangs round this world, in one node.
static func make(pid: String) -> Node3D:
	var root := Node3D.new()
	root.name = "sights"
	var s := seat(pid)
	var sun: Vector3 = (s.sun as Vector3).normalized()
	if RINGS.has(pid):
		var ring := _ring(RINGS[pid], float(s.r), sun)
		ring.position = s.at
		root.add_child(ring)
	for e in SIGHTS.get(pid, []):
		var far: float = e.get("far", 640.0)
		var orb := _orb(String(e.map), far * tan(deg_to_rad(float(e.size))), -way(e.at), sun)
		if orb == null:
			continue
		orb.position = way(e.at) * far
		root.add_child(orb)
	return root


static func _texture(map: String) -> Texture2D:
	if not _maps.has(map):
		var path := DIR + map + ".jpg"
		_maps[map] = load(path) if ResourceLoader.exists(path) else null
	return _maps[map]


static func _orb(map: String, radius: float, to_us: Vector3, sun: Vector3) -> Node3D:
	var tex := _texture(map)
	if tex == null:
		if map in ["jupiter", "saturn", "ringed_violet"]:
			return null
		var known: bool = PlanetGlobe.KINDS.has(map) or PlanetGlobe.WORLDS.has(map)
		return PlanetGlobe.make(map if known else "moon", radius, to_us, sun, 1, 1024)
	var ball := MeshInstance3D.new()
	ball.mesh = CineKit._sphere(radius, 96)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var turn := Basis(Vector3(0.2, 1.0, 0.1).normalized(), float(absi(hash(map)) % 628) * 0.01)
	ball.material_override = CineKit.shader_mat(MAPPED, {"map": tex, "turn": turn, "sun": sun, "air": 1.0 if map in ["jupiter", "saturn", "ringed_violet"] else 0.0})
	return ball


static func _ring(e: Dictionary, rad: float, sun: Vector3) -> MeshInstance3D:
	var inner := float(e.reach[0])
	var outer := float(e.reach[1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 192
	for i in n:
		var a := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * rad
		var b := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n)) * rad
		for v in [a * inner, a * outer * 1.001, b * outer * 1.001, a * inner, b * outer * 1.001, b * inner]:
			st.add_vertex(v)
	var ring := MeshInstance3D.new()
	ring.name = "ring"
	ring.mesh = st.commit()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation_degrees = Vector3((e.lean as Vector2).x, 0, (e.lean as Vector2).y)
	ring.material_override = CineKit.shader_mat(RING, {"col": Color(String(e.cols[0])), "col2": Color(String(e.cols[1])),
		"seed": float(hash(e.cols[0]) % 1000) * 0.01, "sun": sun, "rad": rad, "inner": inner, "outer": outer})
	return ring
