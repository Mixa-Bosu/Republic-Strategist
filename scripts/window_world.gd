class_name WindowWorld
extends Node
## What the ship's windows look out on: the world she is at, the stars going by
## on the way to the next one, or the empty sky in between.
##
##   WindowWorld.now()                     what that is, out of the campaign
##   WindowWorld.fill(holder, what)        puts that world and its moon, or the
##                                         station, into an empty Node3D
##   WindowWorld.hang(holder, view, eye)   hangs it where that room's window
##                                         shows it best (VIEWS)
##
## The room itself has one of these for all its windows (RoomDressing.build,
## then take): tick() every frame, stand() wherever the camera goes. So the sky,
## the world and the stars going by are the same out of every window.
##
## A new room with a window: a line in VIEWS, and stand(its name, eye) while you
## are in it. On a deck of its own it needs nothing else, the sky comes along.

const RAD := 8.6                                 ## half a world across, in its holder
const SUN := Vector3(-0.6, 0.45, 0.8)            ## the way to its light: behind you, high on the left
const PLANET_LAYER := 2

## at: how many degrees to the right of straight out it hangs, and how far above
## level. half: how many degrees half of it is across. far: metres. from: the
## place that is counted from: then it grows as you walk up to the window. (Without
## it, it goes where you go and keeps its size, as something that big does.)
## faces: which way the window looks, in degrees to the left of ahead. sky: how
## big its dome has to be.
const VIEWS := {
	"hub": {"at": Vector2(3.6, -0.8), "half": 11.0, "far": 30.0, "from": Vector3(0, 1.4, 0)},
	"cockpit": {"at": Vector2(14.0, 6.0), "half": 11.0, "far": 40.0},
	"hangar": {"at": Vector2(3.0, 8.0), "half": 7.6, "far": 115.0, "from": Vector3(0, ShipDecks.HANGAR_Y + 1.6, 10.0), "sky": 1.6},
}

const LEAVE := 3.9            ## seconds: she turns away, and the stars begin to run
const TURN_SECS := 2.7
const TURN := 0.62            ## how far round she comes, in radians
const PAST := 2.3             ## ... and how much further the world falls behind
const RUN_UP := 1.5           ## the stars stretching
const LEAST := 0.9            ## between the stars for this long, however short the hop
const ARRIVE := 3.4
const RUN_DOWN := 1.4
const AFAR := 0.035           ## how small it is when it comes up ahead
const EDGE := 0.7             ## how big a hostile world is, from the edge of its system
const SPEED := 21.0           ## how fast the stars go by
const KEEP := 3               ## the pictures of so many worlds are kept

const SPACE_GLOW := Color("6f8fc8")
const LANE_GLOW := Color("7aa6ee")
const DOCK_GLOW := Color("c6d6f4")
const CANYON_GLOW := Color("d9b08a")

## How each of the painted skies (SpaceSkies) hangs out there: what is straight
## ahead (0-1 across the painting), how bright it is, and how many degrees it is
## lifted. Its best part goes to the left of the world, and low enough that the
## room stays dark.
const SKIES := {"goldcloud": [0.41, 0.34], "webs": [0.46, 0.36], "storm": [0.36, 0.30], "spiral": [0.024, 0.5, 36.0],
	"embers": [0.55, 0.36], "bluehaze": [0.74, 1.0], "galaxy": [0.5, 0.8]}
const STATIONS := {"st_bothan": "station_xq6", "st_naboo": "station_disc", "st_mantell": "station_rings",
	"st_rodia": "station_fuel", "st_florrum": "station_wheel", "st_alderaan": "station_disc"}

## Space by direction from the eye (no edges to find): one of the painted skies
## the battles have, and stars of our own over it. It is drawn behind everything
## there is, however near its dome is. With `jump` the stars run out into streaks
## along the way she flies, each at a distance and a speed of its own.
const SKY := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float energy = 1.0;
uniform float turn = 0.0;
uniform float lift = 0.0;
uniform vec3 ahead = vec3(0.0, 0.0, -1.0);
uniform float yaw = 0.0;      // how far she has come round to the left
uniform float jump = 0.0;     // 0 among the stars, 1 on her way
uniform float gone = 0.0;     // how far she has flown
varying vec3 wpos;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// (round: after so many it begins again)
float noise(vec2 p, float round_) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, round_), x1 = mod(i.x + 1.0, round_);
	return mix(mix(hash2(vec2(x0, i.y)), hash2(vec2(x1, i.y)), f.x), mix(hash2(vec2(x0, i.y + 1.0)), hash2(vec2(x1, i.y + 1.0)), f.x), f.y);
}
// The stars. run: how far each has drawn a line behind it, the near ones the longest.
vec3 stars(vec3 d, vec3 along, float run) {
	vec3 sum = vec3(0.0);
	int steps = run > 0.0 ? 7 : 1;
	float far = 5.2 * run;
	for (int layer = 0; layer < 3; layer++) {
		float sc = 90.0 + float(layer) * 80.0;
		vec3 most = vec3(0.0);
		for (int i = 0; i < steps; i++) {
			vec3 cell = floor(normalize(d - along * (float(i) * 0.87 * run / sc)) * sc);
			float h = hash(cell + float(layer) * 17.0);
			if (h > 0.94) {
				vec3 f = d * sc - cell - 0.5;
				float back = clamp(dot(f, along), 0.0, far);
				float s = smoothstep(0.2, 0.0, length(f - along * back)) * (0.25 + 0.75 * fract(h * 91.0)) * (1.0 - 0.8 * back / max(far, 0.001));
				most = max(most, mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.86, 0.7), fract(h * 37.0)) * s * (0.8 + 0.2 * sin(TIME * (1.0 + h * 3.0) + h * 50.0)));
			}
		}
		sum += most;
	}
	return sum;
}
// Between the stars: six shells of them round her, the near ones few and fast.
// Lengths are counted in how far off the shell is.
vec3 lane(vec3 d, float px) {
	float c = clamp(dot(d, ahead), -1.0, 1.0);
	float s = sqrt(max(1.0 - c * c, 0.000001));
	vec3 u = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
	float about = atan(dot(d, cross(u, ahead)), dot(d, u)) / TAU + 0.5;
	float cot = c / s;
	float theta = acos(c);
	float dz = px / (s * s);
	vec3 col = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float many = floor(26.0 * pow(1.52, fi));
		float a = about * many + fi * 0.37;
		float k = mod(floor(a), many);
		float h1 = hash2(vec2(k, fi * 7.3 + 1.0));
		float h2 = hash2(vec2(k, fi * 3.1 + 5.0));
		float z = cot + gone * (0.7 + 0.6 * h2) / (6.0 * pow(1.54, fi)) + h1 * 63.0;
		float cell = mod(floor(z / 9.0), 1024.0);
		float g = fract(z / 9.0) * 9.0;
		float h3 = hash2(vec2(k + cell * 17.0, fi * 5.7 + 2.0));
		float miss = 0.34 - 0.05 * fi;
		if (h3 <= miss) { continue; }
		h3 = (h3 - miss) / (1.0 - miss);
		float h4 = hash2(vec2(k * 3.0 + cell * 29.0, fi * 2.3 + 9.0));
		float len = (0.9 + 7.6 * h4 * h4) * max(jump, 0.004);
		float seen = len + dz * 2.0;
		float body = smoothstep(0.0, min(seen * 0.3 + dz, seen * 0.5), g) * (1.0 - smoothstep(seen * 0.2, seen, g));
		float thin = px / s * many / TAU;
		float w = 0.02 * pow(1.32, fi) * (0.5 + 1.1 * h4) * min(1.0, 0.25 + len);
		float wide = max(w, thin * 0.8);
		float x = abs(fract(a) - 0.5 - (hash2(vec2(k + cell * 3.0, fi * 11.0)) - 0.5) * 0.55) / wide;
		float line = exp(-x * x * 0.7) + 0.14 * exp(-x * 0.28);
		line *= pow(min(w / wide, 1.0), 0.6) * smoothstep(0.5, 0.34, abs(fract(a) - 0.5));
		// (where they'd be finer than the picture, straight ahead, they go into the glow)
		line *= smoothstep(1.5, 6.0, 1.0 / max(thin, 0.000001)) * smoothstep(0.8, 0.2, dz / max(seen, 0.01));
		vec3 tint = vec3(0.30 + 0.42 * h3 * h3, 0.58 + 0.28 * h3, 1.0);
		col += tint * body * line * pow(0.83, fi) * (0.22 + 0.78 * h3 * h3);
	}
	// The walls of the tunnel, hardly there, and a soft light a long way ahead.
	float deep = log(max(cot, 0.02) + 1.0);
	float round_ = about + deep * 0.05;
	float n = noise(vec2(round_ * 7.0, deep * 1.1 + gone * 0.014), 7.0) * 0.5 + noise(vec2(round_ * 19.0, deep * 1.5 + gone * 0.026), 19.0) * 0.32 + noise(vec2(round_ * 53.0, deep * 1.8 + gone * 0.04), 53.0) * 0.18;
	n = mix(0.5, smoothstep(0.22, 0.85, n), smoothstep(0.03, 0.2, theta));
	vec3 haze = (vec3(0.003, 0.009, 0.026) + vec3(0.01, 0.046, 0.125) * exp(-theta * 1.7)) * (0.25 + 1.5 * n);
	haze += vec3(0.34, 0.66, 1.0) * (exp(-pow(theta / 0.07, 2.0)) * 0.07 + exp(-theta / 0.14) * 0.21);
	return haze * pow(jump, 1.4) + col * smoothstep(0.0, 0.07, jump);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = -POSITION.w * 0.99999;
}
void fragment() {
	vec3 d = normalize(wpos - CAMERA_POSITION_WORLD);
	float px = 0.7 * length(fwidth(d));
	vec3 col = vec3(0.0);
	if (jump < 0.5) {
		float cy = cos(yaw), sy = sin(yaw);
		mat3 back = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy));
		vec3 e = back * d;
		vec3 at = vec3(e.x, e.y * cos(lift) + e.z * sin(lift), e.z * cos(lift) - e.y * sin(lift));
		vec2 uv = vec2(fract(turn - atan(at.x, -at.z) / TAU), acos(clamp(at.y, -1.0, 1.0)) / PI);
		col = textureLod(pano, uv, 0.0).rgb * energy * (1.0 - smoothstep(0.0, 0.5, jump));
		if (jump < 0.4) {
			vec3 out_ = d * dot(d, ahead) - ahead;
			float far = length(out_);
			col += stars(e, back * (out_ / max(far, 0.0001)), min(far * 1.6, 1.0) * min(jump * 8.0, 1.0)) * (1.0 - smoothstep(0.1, 0.4, jump));
		}
	}
	if (jump > 0.0005) { col += lane(d, px); }
	ALBEDO = col;
}
"""

## A station with the same light on it as the worlds have.
const HULL := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D lit : source_color, filter_linear_mipmap_anisotropic, hint_default_black;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 burn : source_color = vec4(0.0);
uniform vec3 sun;
varying vec3 way;
void vertex() { way = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	float day = smoothstep(-0.1, 0.9, dot(normalize(way), sun));
	vec3 c = texture(skin, UV).rgb * col.rgb * (vec3(0.055, 0.075, 0.13) + day * vec3(2.1, 2.0, 1.83));
	// (a white hull isn't brighter than a world)
	ALBEDO = c / (1.0 + c) * 1.15 + texture(lit, UV).rgb * burn.rgb;
}
"""

static var _pictures: Array = []      # the worlds whose pictures are kept, the last one seen at the end
static var _coming: Array = []        # files that are being read ahead

var info := {}                ## RoomDressing.build's
var shown := {}               ## what is out there now, as now() has it
var part := ""                ## "" still, "leave", "away" between the stars, "ready" a world is being painted, "arrive"
var t := 0.0                  ## seconds into that
var jump := 0.0
var gone := 0.0
var yaw := 0.0
var swing := 0.0              ## how far the world has slid to the right, in radians
var near := 1.0               ## how big it is: 1 in its place
var fixed := {}               ## a story scene has told us what it is
var sky: ShaderMaterial
var dome: MeshInstance3D
var holder: Node3D
var _view := "hub"
var _eye := Vector3(0, 1.6, 0)
var _want := {}
var _poll := 0.0
var _since := -1.0            # the war's clock when the order to go was given
var _armies: Array = []
var _clock := 0.0
var _painted := false
var _seen := false
var _dock: Node3D
var _up := false              # there is something in the holder to see
var _shut := false            # nobody is by a window (put_away)
var _tint := SPACE_GLOW
var _bright := 0.7
var _warm: Node3D


# ================================================================ what is out there

## {kind, pid, far}. kind: "world", "station", "travel", "deep" (nothing but
## stars), "canyon" or "dock" (the Bastion's hangar). far: she waits at the edge
## of a hostile system.
static func now() -> Dictionary:
	match Prologue.step():
		"rescue", "setup":
			return of("dock")
		"sabotage":
			return of("deep")
		"outpost", "foothold", "runner", "skies":
			return of("canyon")
	if Game.phase == "travel":
		return of("travel", Game.HOME)
	var m := Game.mixoo_ship()
	if m.is_empty():
		return of("world", Game.HOME)
	if Game.in_transit(m):
		return of("deep") if m.get("interdicted", false) else of("travel", String(m.path[-1]))
	var pid := String(m.get("planet", ""))
	if Game.is_station(pid):
		return of("station", pid)
	if not PlanetGlobe.WORLDS.has(pid):
		return of("deep")
	var w := of("world", pid)
	w.far = Game.planets.has(pid) and Game.hostile(String(Game.planets[pid].owner)) and String(m.get("stance", "")) == "" and not Game.battles.has(pid)
	return w


static func of(kind: String, pid := "") -> Dictionary:
	return {"kind": kind, "pid": pid, "far": false}


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.get("kind", "") == b.get("kind", "") and (a.get("pid", "") == b.get("pid", "") or a.get("kind", "") == "travel")


## Puts `what` in an empty Node3D that is in the tree: a world RAD across with
## its ring and one of its moons, or a station. Nothing for the rest. It faces
## the holder's +z. Returns the globe, null without one.
static func fill(into: Node3D, what: Dictionary) -> PlanetGlobe:
	for c in into.get_children():
		into.remove_child(c)
		c.queue_free()
	var pid := String(what.get("pid", ""))
	var sun := SUN.normalized()
	var globe: PlanetGlobe
	match String(what.get("kind", "")):
		"station":
			_station(into, String(STATIONS.get(pid, "station_wheel")))
		"world":
			var ring: Dictionary = WorldSights.RINGS.get(pid, {})
			var wide := float(ring.reach[1]) if not ring.is_empty() else 1.0
			var r := RAD * clampf(1.62 / wide, 0.7, 1.0)
			globe = PlanetGlobe.make(pid, r, Vector3.BACK, sun, 1, 1024, _keep("window_" + pid))
			into.add_child(globe)
			if not ring.is_empty():
				into.add_child(WorldSights._ring(ring, r, sun))
			_moon(into, pid, r, wide, sun)
	RoomDressing._set_layer(into, PLANET_LAYER)
	var rims := []
	var suns := []
	for m: MeshInstance3D in into.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count() if m.material_override == null else 1:
			var s := (m.material_override if m.material_override != null else m.get_surface_override_material(i)) as ShaderMaterial
			if s == null:
				continue
			if s.get_shader_parameter("rad") != null:
				rims.append([s, float(s.get_shader_parameter("rad"))])
			if s.shader in [CineKit.shader(WorldSights.RING), CineKit.shader(HULL)]:
				suns.append(s)
	into.set_meta("rims", rims)
	into.set_meta("suns", suns)
	into.set_meta("size", 0.0)
	return globe


## The first of a world's moons, up beside it and a little behind.
static func _moon(into: Node3D, pid: String, r: float, wide: float, sun: Vector3) -> void:
	var all: Array = WorldSights.SIGHTS.get(pid, [])
	if all.is_empty():
		return
	var e: Dictionary = all[0]
	var mr := RAD * clampf(float(e.size) / 13.0, 0.08, 0.42)
	var orb: Node3D
	if WorldSights.texture(String(e.map)) != null:
		orb = WorldSights._orb(String(e.map), mr, Vector3.BACK, sun)
	else:
		orb = PlanetGlobe.make(String(e.map), mr, Vector3.BACK, sun, 1, 512)
	if orb == null:
		return
	# (clear of its ring, which leans up to the right)
	var side := 1.0 if hash(pid) % 3 == 0 and wide == 1.0 else -1.0
	orb.position = Vector3(side * 0.90, 0.46, -0.35).normalized() * (r * (1.0 + (wide - 1.0) * 0.8) + mr + RAD * 0.42)
	into.add_child(orb)
	if e.has("ring"):
		var band := WorldSights._ring(e.ring, mr, sun)
		band.position = orb.position
		into.add_child(band)


static func _station(into: Node3D, model: String) -> void:
	var _held := _read(WorldSights.DIR + model + ".glb")
	var st := WorldSights.station(model, RAD * 2.9)
	if st == null:
		return
	st.rotation_degrees = Vector3(12, 32, -7)
	into.add_child(st)
	for m: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var b := m.get_active_material(i) as BaseMaterial3D
			if b == null:
				continue
			m.set_surface_override_material(i, CineKit.shader_mat(HULL, {"skin": b.albedo_texture, "col": b.albedo_color, "sun": SUN.normalized(),
				"lit": b.emission_texture, "burn": (b.emission if b.emission_texture == null or b.emission != Color.BLACK else Color.WHITE) if b.emission_enabled else Color.BLACK}))


## Only the last few worlds keep their pictures.
static func _keep(word: String) -> String:
	_pictures.erase(word)
	_pictures.append(word)
	while _pictures.size() > KEEP:
		PlanetGlobe.forget(_pictures.pop_front())
	return word


## Hangs what fill() made where `view` shows it best from `eye`. slid: radians to
## the right of that. size: 1 in its place, less = further off and nearer to
## straight ahead.
static func hang(what: Node3D, view: String, eye: Vector3, slid := 0.0, size := 1.0) -> void:
	var v: Dictionary = VIEWS.get(view, VIEWS.hub)
	var at: Vector2 = v.at
	var right := deg_to_rad(at.x) * minf(size, 1.0) + slid
	var up := deg_to_rad(at.y) * minf(size, 1.0)
	var way := Vector3(sin(right) * cos(up), sin(up), -cos(right) * cos(up)).rotated(Vector3.UP, deg_to_rad(float(v.get("faces", 0.0))))
	var k := float(v.far) * tan(deg_to_rad(float(v.half))) / RAD * size
	var turned := Basis.looking_at(way)
	# (a long way off it doesn't shift as you walk, nor does it once it has gone by the window)
	var from := eye.lerp(v.get("from", eye), minf(size, 1.0) * (1.0 - smoothstep(0.35, 1.2, absf(slid))))
	what.global_transform = Transform3D(turned.scaled(Vector3.ONE * k), from + way * float(v.far))
	if absf(float(what.get_meta("size", 0.0)) - k) > 0.0001:
		what.set_meta("size", k)
		for e in what.get_meta("rims", []):
			(e[0] as ShaderMaterial).set_shader_parameter("rad", float(e[1]) * k)
	for s: ShaderMaterial in what.get_meta("suns", []):
		s.set_shader_parameter("sun", turned * SUN.normalized())


## The painted sky over `what` on the SKY material.
static func paint_sky(m: ShaderMaterial, what: Dictionary) -> void:
	var called := SpaceSkies.pick(String(what.pid)) if String(what.get("kind", "")) in ["world", "station"] else "bluehaze"
	var s: Array = SKIES.get(called, SKIES.bluehaze)
	var _held := _read(SpaceSkies.DIR + called + ".jpg")
	m.set_shader_parameter("pano", SpaceSkies.texture(called))
	m.set_shader_parameter("turn", s[0])
	m.set_shader_parameter("energy", s[1])
	m.set_shader_parameter("lift", deg_to_rad(s[2]) if s.size() > 2 else 0.0)


# ================================================================ the room's own

## From here on it runs the windows of a room RoomDressing.build has made.
func take(room_info: Dictionary) -> void:
	info = room_info
	dome = info.window_dome
	holder = info.window_planet
	sky = dome.material_override
	_tint = SPACE_GLOW
	_note()
	_snap(now() if fixed.is_empty() else fixed)


## A story scene says what is out there, whatever the campaign has.
func show_only(what: Dictionary) -> void:
	fixed = what
	if sky != null:
		_snap(what)


## Something has changed: look again now. (Nobody has seen the old view since the
## room came back: no flight to show.)
func again() -> void:
	_poll = 0.0
	if sky != null and not _seen:
		_cut()


## No window in the picture: nothing of it is drawn.
func put_away(on: bool) -> void:
	if _shut != on:
		_shut = on
		_sight()


func _sight() -> void:
	dome.visible = shown.kind != "dock" and not _shut
	holder.visible = _up and not _shut
	if _dock != null:
		_dock.visible = shown.kind == "dock"


## Where you are looking from: a view (VIEWS) and your eye, every frame.
func stand(view: String, eye: Vector3) -> void:
	_view = view
	_eye = eye
	dome.global_position = eye
	dome.scale = Vector3.ONE * float(VIEWS.get(view, VIEWS.hub).get("sky", 1.0))
	_hang()


## seen: is the room on screen? If not, she's simply there when you come back.
## on_foot: you hear her go.
func tick(delta: float, seen: bool, on_foot := false) -> void:
	if sky == null:
		return
	if _elsewhere():
		seen = false
	_note()
	_seen = seen
	if not seen:
		_poll -= delta
		if _poll <= 0.0:
			_poll = 0.25
			_cut()
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.25
		_want = _look()
	t += delta
	if not _same(_want, shown) and not (_in_space(_want) and _in_space(shown)):
		_snap(_want)       # (a hangar or a canyon: no flight from there to show)
		return
	match part:
		"":
			if not _same(_want, shown):
				_begin("leave")
				if on_foot and _worth_hearing():
					Sfx.play("hyper_out", -21.0)
				_fetch(_want)
			elif shown.get("far", false) != _want.get("far", false):
				shown.far = _want.far
		"leave":
			yaw = TURN * _ease(t / TURN_SECS)
			swing = yaw + PAST * pow(clampf(t / (LEAVE - 0.5), 0.0, 1.0), 2.6)
			jump = pow(smoothstep(0.0, 1.0, (t - LEAVE + RUN_UP) / RUN_UP), 1.7)
			if t >= LEAVE:
				_begin("away")
				shown = of("travel", String(_want.get("pid", "")))
				_up = false
				_sight()
		"away":
			if t > LEAST and _want.get("kind", "") != "travel":
				_ready_for(_want)
		"ready":
			if _painted or t > 1.5:
				_begin("arrive")
				_up = _solid()
				_sight()
				if on_foot:
					Sfx.play("hyper_in", -23.0)
		"arrive":
			jump = pow(1.0 - smoothstep(0.0, 1.0, (t - 0.25) / RUN_DOWN), 1.7)
			yaw = -0.10 * pow(1.0 - clampf(t / ARRIVE, 0.0, 1.0), 2.5)
			var u := clampf((t - 0.45) / (ARRIVE - 0.45), 0.0, 1.0)
			near = _place() * exp(log(AFAR) * pow(1.0 - u, 3.2))
			swing = yaw
			if t >= ARRIVE:
				_rest()
	if part == "":
		near = move_toward(near, _place(), delta * 0.12)
	_show(delta)


func _begin(what: String) -> void:
	part = what
	t = 0.0


func _rest() -> void:
	part = ""
	jump = 0.0
	gone = 0.0
	yaw = 0.0
	swing = 0.0
	near = _place()


func _place() -> float:
	return EDGE if shown.get("far", false) else 1.0


func _solid() -> bool:
	return String(shown.get("kind", "")) in ["world", "station"]


static func _in_space(w: Dictionary) -> bool:
	return String(w.get("kind", "")) in ["world", "station", "deep", "travel"]


static func _ease(x: float) -> float:
	var k := clampf(x, 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


## What is out there now. An order alone doesn't move her: she hangs over the
## world until the war's clock goes on.
func _look() -> Dictionary:
	if not fixed.is_empty():
		return fixed
	var w := now()
	if w.kind == "travel" and part == "" and _solid():
		var m := Game.mixoo_ship()
		if not m.is_empty() and String(m.planet) == String(shown.pid) and int(m.get("hop", 0)) == Game.ship_lane_turns(m, m.planet, m.path[0]):
			if _since < 0.0:
				_since = Game.clock
			if Game.clock <= _since + 0.01:
				return shown
	else:
		_since = -1.0
	return w


## Another campaign, or the clock has been moved: not the ship you were looking
## out of a moment ago.
func _elsewhere() -> bool:
	return not is_same(_armies, Game.armies) or absf(Game.clock - _clock) > Game.TICK_SECONDS * 2.0


func _note() -> void:
	_armies = Game.armies
	_clock = Game.clock


func _cut() -> void:
	var w := now() if fixed.is_empty() else fixed
	if part in ["leave", "ready", "arrive"] or not _same(w, shown):
		_snap(w)


## There at once.
func _snap(what: Dictionary) -> void:
	shown = what.duplicate()
	_want = shown
	_since = -1.0
	_rest()
	if shown.kind == "travel":
		_begin("away")
		jump = 1.0
	RoomDressing.set_outside(info, shown.kind == "canyon")
	paint_sky(sky, shown)
	fill(holder, shown)
	if shown.kind == "dock" and _dock == null:
		_dock = WindowDock.make(fixed.is_empty())
		dome.get_parent().add_child(_dock)
		_dock.global_transform = Transform3D.IDENTITY
	_up = _solid()
	_sight()
	_show(INF)
	_hang()


## The next world is made while nothing of it can be seen.
func _ready_for(what: Dictionary) -> void:
	_begin("ready")
	shown = what.duplicate()
	near = _place() * AFAR
	paint_sky(sky, shown)
	_painted = true
	var globe := fill(holder, shown)
	if globe != null and DisplayServer.get_name() != "headless":
		_painted = false
		globe.painted.connect(func(): _painted = true)


func _hang() -> void:
	if holder.visible:
		hang(holder, _view, _eye, swing, near)


func _show(delta: float) -> void:
	if jump > 0.0:
		gone += minf(delta, 0.1) * SPEED * (0.05 + 0.95 * jump)
	if part != "" or delta == INF:
		sky.set_shader_parameter("jump", jump)
		sky.set_shader_parameter("yaw", yaw)
		sky.set_shader_parameter("gone", gone)
		_hang()
	elif holder.visible:
		for c in holder.get_children():
			if c is PlanetGlobe:
				(c as PlanetGlobe).drift(delta)
	_light(delta)


## The little light that falls in by the window, a hint of what is out there.
func _light(delta: float) -> void:
	var lamp: OmniLight3D = info.get("window_glow")
	if lamp == null:
		return
	var to := SPACE_GLOW
	match String(shown.kind):
		"travel":
			to = LANE_GLOW
		"canyon":
			to = CANYON_GLOW
		"dock":
			to = DOCK_GLOW
		"world":
			if part != "leave" or t < TURN_SECS * 0.6:
				to = SPACE_GLOW.lerp(Color(String(PlanetGlobe.look_of(String(shown.pid)).air)), 0.45)
	if delta == INF:
		_tint = to
		# (a share of what it is: a scene may have the lights low)
		var bright := 1.1 if shown.kind == "canyon" else 0.7
		lamp.light_energy *= bright / _bright
		_bright = bright
	elif _tint.is_equal_approx(to):
		return
	else:
		_tint = _tint.lerp(to, 1.0 - exp(-1.4 * delta))
	lamp.light_color = _tint


## She's off for longer than it takes to hear it.
func _worth_hearing() -> bool:
	var m := Game.mixoo_ship()
	return m.is_empty() or Game.eta_seconds(m) / float(Game.SPEEDS[Game.speed]) > 3.0


## The files of the world she's making for, read while she's on her way.
static func _fetch(what: Dictionary) -> void:
	var pid := String(what.get("pid", ""))
	if pid == "":
		return
	WorldSights.fetch(pid)
	var files := [SpaceSkies.DIR + SpaceSkies.pick(pid) + ".jpg"]
	if STATIONS.has(pid):
		files.append(WorldSights.DIR + String(STATIONS[pid]) + ".glb")
	for path: String in files:
		if not path in _coming and ResourceLoader.exists(path) and not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path) == OK:
			_coming.append(path)


## Takes a file that was read ahead, if it was. (Keep it until it's in use.)
static func _read(path: String) -> Resource:
	if not path in _coming:
		return null
	_coming.erase(path)
	return ResourceLoader.load_threaded_get(path)


## While the ship gets ready (RoomWarm): a speck of everything that only turns up
## out there on the way, for the graphics card to meet.
func warm(on: bool) -> void:
	if _warm != null:
		_warm.queue_free()
		_warm = null
	if not on:
		return
	_warm = Node3D.new()
	dome.get_parent().add_child(_warm)
	_warm.global_position = Vector3(0.0, 2.0, -12.0)
	var x := 0.0
	for code in [PlanetGlobe.GLOBE, PlanetGlobe.HALO, WorldSights.MAPPED, WorldSights.RING, HULL]:
		var m := MeshInstance3D.new()
		m.mesh = CineKit._sphere(0.02, 8)
		m.material_override = CineKit.shader_mat(code)
		m.position.x = x
		_warm.add_child(m)
		x += 0.1
