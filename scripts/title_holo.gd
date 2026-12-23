class_name TitleHolo
extends Control
## The hologram on the title screen (Casper, Dec 23: "a hologram that rotates
## and turns off and on, every time it turns on something new is there, the
## LAAT, the Mixoo-1, Commander Minks, different each time").
##
## It stands on the holotable of the war room (TitleScreen has the photo): it
## builds itself up from the lens, turns for a while, sinks back into it and
## goes out, and the next one is something else. A click brings the next one, a
## drag turns it by hand. `power` is how bright it burns right now, flicker
## and all: the room behind lights up with it.

signal raised(show: Dictionary)       ## something new stands on the table

## The part of the screen it is drawn in, on a screen 720 high: the table's
## middle is the middle of it, the lens is DISC down.
const FIELD := Vector2(1120, 720)
const DISC := 0.774
## The photo's camera, seen from the lens, with a man on the table at 0.76 of
## his size. (env_tools/ui/titlebooth.gd has the same numbers in metres.)
const SHRINK := 0.76
const AWAY := 3.3 / SHRINK
const EYE := 0.86 / SHRINK
const LOOK := 0.6 / SHRINK
const FOV := 36.0

const BUILD := 1.15                   ## seconds to build itself up
const STAY := 10.5                    ## ... it stands there, building included
const SINK := 0.62                    ## ... to sink back into the lens
const DARK := 0.85                    ## ... with nothing on the table

## What can stand there. `who` = a clone of the crew, with the ways he may be
## there (how he stands, then [seconds in, clip]). It has to make sense with
## nobody else about: Casper on Minks explaining something to an empty room,
## "what the fuck is minks doing lmaoo". (Bell stands with his feet together:
## apart, the launcher on his back shows between his legs.)
## `ship` = CineKit's, `file` = any other model;
## `long` = how long it is on the table, `tip` = how far its deck is tipped
## towards you, `high` = its middle over the lens. `red` = the enemy.
const CLONES := [
	{"id": "minks", "who": "minks", "does": [["walk/parade", [1.2, SALUTE]], ["walk/folded"]]},
	{"id": "rook", "who": "rook", "gun": true, "does": [[RIFLE, [1.0, CHECK]], ["idle", [0.8, "aim"], [5.6, ""]]], "twin": TWIRLS},
	{"id": "hunker", "who": "hunker", "does": [["walk/hips", [1.2, "title/salute_hips"]], ["walk/folded"]]},
	{"id": "soi", "who": "tessek", "gun": true, "does": [[RIFLE, [1.0, CHECK]], ["idle", [0.8, "aim"], [5.6, ""]]]},
	{"id": "vale", "who": "vale", "does": [["walk/parade", [1.2, SALUTE]], ["walk/folded"]]},
	{"id": "chime", "who": "chime", "does": [["", [1.4, "shuttle/comm_press"]], ["", [1.2, "title/salute_idle"]]]},
	{"id": "cider", "who": "pike", "does": [["walk/hips"], ["walk/folded"]]},
	{"id": "marker", "who": "sully", "gun": true, "does": [["idle", [0.8, "aim"], [5.6, ""]], [RIFLE, [1.0, CHECK]]]},
	{"id": "bell", "who": "torque", "gun": true, "does": [[RIFLE, [1.0, CHECK]], [GUARD]]},
]
## What an ARC does there with his two pistols: round his fingers and up.
const TWIRLS := [["idle", [1.0, "twirl"], [4.4, "aim"], [7.4, ""]], ["idle", [0.8, "aim"], [4.2, ""], [5.6, "twirl"]]]
const RIFLE := "hub/rifle_idle"                 ## how they stand with one: check_rifle begins and ends in it
const CHECK := "shuttle/check_rifle"
const GUARD := "title/guard"                    ## his rifle up across his chest, his eyes going round
const EASY := "title/shoulder"                  ## his rifle on his shoulder, a hand on his hip
const SALUTE := "title/salute"                  ## from at ease and back into it, all of it his own move
const COMMS := "title/comms"                    ## two fingers to his helmet's comm, his other hand behind him
const EASE := 0.9                               ## seconds from a move back into the way he stands
## Where in a move he is on his way back already (seconds into it), if it isn't
## just before its end: the rifle comes down from the look he took at it
## straight to where he rests it.
const LEAVES := {CHECK: 2.4}
## How fast they go: these are quick in a scene, here there's time for them.
const PACE := {CHECK: 0.75, RIFLE: 0.75, "idle": 0.75, "shuttle/comm_press": 0.8}
const CRAFT := [
	{"id": "laat", "file": "res://assets/models/laat.glb", "name": "LAAT/i", "line": "Republic gunship", "long": 2.1, "tip": 13.0, "high": 1.08, "sway": 1.0},
	{"id": "mixoo", "ship": "mixoo", "name": "Mixoo-1", "line": "Republic frigate", "long": 2.6, "tip": 15.0, "high": 1.05, "gain": 0.62},
	{"id": "venator", "ship": "venator", "name": "Venator", "line": "Republic Star Destroyer", "long": 2.8, "tip": 20.0, "high": 1.02, "gain": 1.5},
	{"id": "shuttle", "file": AttackShuttle.MODEL, "name": "Attack shuttle", "line": "Boarding parties", "long": 1.4, "tip": 12.0, "high": 1.0, "sway": 0.6},
	{"id": "arc170", "ship": "arc170", "name": "ARC-170", "line": "Republic fighter", "long": 1.6, "tip": 18.0, "high": 1.05, "sway": 1.0},
	{"id": "v19", "ship": "v19", "name": "V-19 Torrent", "line": "Republic fighter", "long": 1.1, "tip": 14.0, "high": 1.0, "sway": 1.0},
	{"id": "ywing", "ship": "ywing", "name": "Y-wing", "line": "Republic bomber", "long": 2.1, "tip": 18.0, "high": 1.05, "sway": 0.8},
	{"id": "tx130", "file": "res://assets/env/field/tx130.glb", "name": "TX-130", "line": "38th Armoured Division", "long": 1.9, "tip": 10.0, "high": 0.78, "sway": 0.35},
	# (nobody in the fireteam stands like the next one. Casper: "have some
	# standing a little differently, the commander taking helmet comms". `at` =
	# where: to his left, ahead of the middle; `faces` = degrees to his left)
	{"id": "squad", "squad": [
		{"who": "minks", "at": Vector2(0.0, 0.62), "way": ["walk/parade", [1.0, COMMS]]},
		{"who": "rook", "gun": true, "at": Vector2(-0.9, 0.1), "faces": -14.0, "way": [RIFLE, [3.0, CHECK]], "twin": [TWIRLS[0]]},
		{"who": "sully", "gun": true, "at": Vector2(0.86, 0.02), "faces": 24.0, "way": ["idle", [1.8, "aim"], [7.4, ""]]},
		{"who": "torque", "gun": true, "at": Vector2(-0.45, -0.72), "faces": -8.0, "way": [GUARD]},
		{"who": "pike", "gun": true, "at": Vector2(0.6, -0.74), "faces": 8.0, "way": [EASY]}],
		"name": Cast.COMPANY, "line": "77th Expeditionary Fleet"},
]
const ENEMY := [
	{"id": "tactical", "droid": "tactical", "name": "Tactical droid", "line": "Separatist command", "red": true},
	{"id": "droideka", "droid": "droideka", "name": "Droideka", "line": "Separatist droid", "red": true},
	{"id": "vulture", "ship": "vulture", "name": "Vulture droid", "line": "Separatist fighter", "long": 1.7, "tip": 16.0, "high": 1.0, "sway": 1.0, "red": true},
]
const FIRST := ["laat", "mixoo", "minks"]      ## the ones Casper named come first, in any order

const VIEW := "
shader_type canvas_item;
render_mode blend_add;
uniform float power = 0.0;       // how bright it burns
uniform float rise = 0.0;        // how far up it has built itself: 0 the lens, 1 the top
uniform float jolt = 0.0;
uniform float red = 0.0;         // the enemy's
uniform float gain = 1.0;        // a dark hull needs more light, a white one less
uniform float disc = 0.774;
uniform float grain = 720.0;     // how many rows the picture has
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float beat = floor(TIME * 14.0);
	vec2 uv = UV;
	// Rows of it slip sideways: wildly as it comes and goes, else one now and then.
	float row = floor(UV.y * 90.0);
	float wild = step(0.6, dice(vec2(row, beat))) * jolt;
	float band = floor(UV.y * 22.0 + beat * 0.37);
	float rare = step(0.985, dice(vec2(band, beat))) * 0.35;
	uv.x += (dice(vec2(beat, row)) - 0.5) * 0.07 * max(wild, rare * 0.4);
	vec4 c = texture(TEXTURE, uv);
	vec2 px = TEXTURE_PIXEL_SIZE * 1.6;
	float round_ = min(min(texture(TEXTURE, uv + vec2(px.x, 0.0)).a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a),
		min(texture(TEXTURE, uv + vec2(0.0, px.y)).a, texture(TEXTURE, uv - vec2(0.0, px.y)).a));
	// (an engine's glow is a card in the air: it has no edge, and no body)
	float solid = smoothstep(0.004, 0.03, max(c.r, max(c.g, c.b))) * c.a;
	float edge = clamp(c.a - round_, 0.0, 1.0) * solid;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { c = vec4(0.0); edge = 0.0; solid = 0.0; }
	// Light on the air: blue, and a little of its own paint.
	c.rgb *= gain;
	float light = dot(c.rgb, vec3(0.3, 0.5, 0.2));
	vec3 low = mix(vec3(0.02, 0.15, 0.32), vec3(0.34, 0.03, 0.02), red);
	vec3 top = mix(vec3(0.74, 0.95, 1.0), vec3(1.0, 0.70, 0.58), red);
	vec3 air = mix(low, top, smoothstep(0.03, 0.70, light)) * smoothstep(0.004, 0.05, light);
	vec3 own = c.rgb * mix(1.25, 0.8, red);
	vec3 col = mix(air, own, mix(0.34, 0.16, red)) + low * 0.32 * solid + top * edge * 0.5;
	// Scanlines, and a brighter band that climbs it every few seconds.
	float up = (disc - UV.y) / (disc - 0.05);
	col *= 0.84 + 0.16 * sin(UV.y * grain * 1.2566 - TIME * 5.0);
	float climb = fract(TIME * 0.21) * 1.7 - 0.2;
	col *= 1.0 + 0.5 * exp(-pow((up - climb) * 16.0, 2.0));
	// Building itself up, or sinking back into the lens: blocks of it, under a
	// sheet of light.
	float block = dice(floor(UV * vec2(78.0, 50.0)) + vec2(0.0, beat));
	float there = step(up + block * 0.13 * step(rise, 1.15), rise);
	float sheet = exp(-pow((up - rise) * 46.0, 2.0)) * smoothstep(1.25, 1.0, rise);
	col = col * there + top * sheet * (c.a * 0.9 + 0.5 * exp(-pow((UV.x - 0.5) * 8.0, 2.0)));
	COLOR = vec4(col * power, 1.0);
}
"
## The lens glowing under it, the cone of light it stands in, motes going up.
const BEAM := "
shader_type canvas_item;
render_mode blend_add;
uniform float power = 0.0;
uniform float red = 0.0;
uniform float disc = 0.774;
const vec2 FIELD = vec2(1120.0, 720.0);
float dice(float p) { return fract(sin(p * 91.3458) * 47453.5453); }
void fragment() {
	vec2 p = UV * FIELD;
	vec3 tint = mix(vec3(0.42, 0.78, 1.0), vec3(1.0, 0.36, 0.26), red);
	float foot = disc * FIELD.y + 8.0;
	float h = (foot - p.y) / 540.0;
	float half_ = mix(112.0, 360.0, h);
	float x = (p.x - FIELD.x * 0.5) / half_;
	float ax = abs(x);
	float inside = smoothstep(1.0, 0.72, ax);
	float rays = 0.72 + 0.28 * sin(x * 17.0 + TIME * 0.45) * sin(x * 7.0 - TIME * 0.31);
	float cone = step(0.0, h) * inside * rays * pow(clamp(1.0 - h, 0.0, 1.0), 1.7) * (0.13 + 0.16 * smoothstep(0.45, 0.86, ax));
	vec2 e = (p - vec2(FIELD.x * 0.5, foot)) / vec2(150.0, 41.0);
	float r = length(e);
	float ripple = smoothstep(0.16, 0.0, abs(fract(r * 2.4 - TIME * 0.32) - 0.5)) * smoothstep(1.0, 0.55, r);
	float lens = exp(-r * r * 3.4) * 0.75 + ripple * 0.13 + smoothstep(0.07, 0.0, abs(r - 0.97)) * 0.30;
	float motes = 0.0;
	for (int i = 0; i < 16; i++) {
		float s = float(i) * 3.17 + 1.0;
		float go = fract(TIME * (0.05 + 0.06 * dice(s)) + dice(s + 7.0));
		float side = (dice(s + 3.0) * 2.0 - 1.0) * 0.8 + 0.06 * sin(TIME * 0.7 + s);
		vec2 at = vec2(FIELD.x * 0.5 + side * mix(112.0, 330.0, go), foot - go * 460.0);
		motes += smoothstep(2.1, 0.6, distance(p, at)) * smoothstep(0.0, 0.1, go) * smoothstep(1.0, 0.6, go) * (0.35 + 0.65 * dice(s + 11.0));
	}
	COLOR = vec4(tint * ((cone + motes * 0.8 + lens) * power + exp(-r * r * 9.0) * 0.10), 1.0);
}
"

var power := 0.0                      ## how bright it burns, 0 to 1
var red := 0.0                        ## 1 while it is the enemy's
var sway := 0.0                       ## how far your eye is to the side (metres in the war room)
var now := {}                         ## what stands there ({} = nothing)
var order: Array = []                 ## what comes next, in turn

var _view: TextureRect
var _mat: ShaderMaterial
var _beam: ShaderMaterial
var _vp: SubViewport
var _cam: Camera3D
var _stand: Node3D                    ## the turntable
var _thing: Node3D
var _men: Array = []
var _does: Array = []                 ## [[seconds in, clip, which man], ...] still to do
var _t := 0.0
var _state := "dark"                  ## dark, on, sinking
var _turn := 0.0                      ## degrees
var _pull := 0.0                      ## degrees a second, from a drag
var _held := false
var _dragged := 0.0
var _skip := false
var _kept: Array = []                 ## files read ahead for the next one


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_meta("help", "Click: next hologram\nDrag: turn it")
	var beam := ColorRect.new()
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam = CineKit.shader_mat(BEAM, {"disc": DISC})
	beam.material = _beam
	UITheme.fill(beam)
	add_child(beam)
	_view = TextureRect.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mat = CineKit.shader_mat(VIEW, {"disc": DISC})
	_view.material = _mat
	UITheme.fill(_view)
	add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_view.texture = _vp.get_texture()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.75)
	e.ambient_light_energy = 0.5
	env.environment = e
	_vp.add_child(env)
	for l in [[Vector3(-34, 32, 0), Color.WHITE, 1.2], [Vector3(-22, 205, 0), Color(0.5, 0.75, 1.0), 1.1]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.1
	_vp.add_child(_cam)
	_look()
	_stand = Node3D.new()
	_vp.add_child(_stand)
	add_child(After.new(_rifles))
	resized.connect(_measure)
	visibility_changed.connect(func():
		_clear())                      # (gone with the title; back with it, the next one's files are read)
	_measure()


func _measure() -> void:
	var k := clampf(float(get_window().size.y) / 720.0, 1.0, 2.0) if is_inside_tree() else 1.0
	_vp.size = Vector2i(FIELD * k)
	_mat.set_shader_parameter("grain", FIELD.y if k < 1.4 else FIELD.y * 1.25)


func _look() -> void:
	_cam.look_at_from_position(Vector3(sway / SHRINK, EYE, AWAY), Vector3(0, LOOK, 0))


## The next one, now.
func skip() -> void:
	if _state == "on":
		_state = "sinking"
		_t = 0.0
	elif _state == "dark":
		_t = maxf(_t, DARK)


## Only round the light itself, not all over that side of the screen.
func _has_point(p: Vector2) -> bool:
	var at := p / maxf(size.y, 1.0) * FIELD.y
	return absf(at.x - FIELD.x * 0.5) < 330.0 and at.y > 60.0 and at.y < 620.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_dragged = 0.0
		elif _held:
			_held = false
			if _dragged < 6.0:
				skip()
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_dragged += absf(event.relative.x)
		if _dragged >= 6.0:
			_turn += event.relative.x * 0.45
			_pull = clampf(event.relative.x * 0.45 / maxf(get_process_delta_time(), 0.004), -420.0, 420.0)


# ================================================================ on and off

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(delta, 0.1)
	_t += dt
	var jolt := 0.0
	var rise := 0.0
	match _state:
		"dark":
			power = 0.0
			if order.is_empty():
				order = shuffled(String(now.get("id", "")))
				_read_ahead()
			if _t >= DARK and _is_read():
				_raise(order.pop_front())
		"on":
			rise = 1.3 * smoothstep(0.0, 1.0, _t / BUILD) if _t < BUILD else 1.3
			power = flicker(_t)
			jolt = 1.0 - smoothstep(0.35, BUILD + 0.15, _t)
			_play(dt)
			if _t >= STAY and not _held:
				_state = "sinking"
				_t = 0.0
		"sinking":
			var u := _t / SINK
			rise = 1.12 * (1.0 - pow(clampf(u, 0.0, 1.0), 1.7))
			jolt = smoothstep(0.0, 0.3, u)
			power = (0.75 if u < 0.12 else 1.0) * (1.0 - smoothstep(0.7, 1.0, u))
			_play(dt)
			if _t >= SINK:
				_clear()
	_look()
	for m in [_mat, _beam]:
		m.set_shader_parameter("power", power)
		m.set_shader_parameter("red", red)
	_mat.set_shader_parameter("rise", rise)
	_mat.set_shader_parameter("jolt", jolt)


## A projector catching: it stutters for half a second, then it holds, with
## the smallest shiver left in it. (Never more than three flashes in a second,
## and the room only follows it slowly: flashing lights make some people ill.)
static func flicker(t: float) -> float:
	if t < 0.5:
		return [0.6, 0.12, 0.8, 0.35, 1.0][int(t * 10.0)]
	return 0.96 + 0.04 * sin(t * 21.0) * sin(t * 6.3)


## Everything there is, in an order of its own: his three first, then ships
## and clones by turns, the enemy now and then. Never `last` twice running.
static func shuffled(last := "") -> Array:
	var ships := CRAFT.duplicate()
	var men := CLONES.duplicate()
	var foes := ENEMY.duplicate()
	for l in [ships, men, foes]:
		l.shuffle()
	var out := []
	if last == "":
		out = (CRAFT + CLONES).filter(func(s): return FIRST.has(s.id))
		out.shuffle()
		ships = ships.filter(func(s): return not FIRST.has(s.id))
		men = men.filter(func(s): return not FIRST.has(s.id))
	while not (ships.is_empty() and men.is_empty() and foes.is_empty()):
		for l in [ships, men, ships, men, foes]:
			if not l.is_empty():
				out.append(l.pop_front())
	if String(out[0].id) == last:
		out.append(out.pop_front())
	return out


# ================================================================ what stands there

## The files the next one needs, read while this one is still up.
func _read_ahead() -> void:
	_kept.clear()
	if order.is_empty():
		return
	for f in _files(order[0]):
		if ResourceLoader.exists(f) and not ResourceLoader.has_cached(f):
			ResourceLoader.load_threaded_request(f)
			_kept.append(f)


func _is_read() -> bool:
	for i in _kept.size():
		if _kept[i] is String:
			if ResourceLoader.load_threaded_get_status(_kept[i]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_kept[i] = ResourceLoader.load_threaded_get(_kept[i])
	return true


static func _files(show: Dictionary) -> Array:
	if show.has("file"):
		return [show.file]
	if show.has("ship"):
		return (HoloMap.SHIP_MODELS.get(show.ship, []) as Array).filter(func(f): return ResourceLoader.exists(f)).slice(0, 1)
	if show.has("droid"):
		return [DroidRig.RIGGED[show.droid].model]
	return []


func _raise(show: Dictionary) -> void:
	now = show
	red = 1.0 if show.get("red", false) else 0.0
	_t = 0.0
	_state = "on"
	_pull = 0.0
	_does = []
	_men = []
	_thing = _make(show)
	if _thing == null:
		_state = "dark"
		return
	_stand.add_child(_thing)
	for m in _men:
		if m.has_meta("stands"):
			m.drive(m.get_meta("stands"), float(PACE.get(m.get_meta("stands"), 1.0)), 0.0)
	_play(0.0)
	_mat.set_shader_parameter("gain", float(show.get("gain", 1.0)))
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	raised.emit(show)


## Nothing on the table: the model goes, and the next one's files are read.
func _clear() -> void:
	power = 0.0
	_state = "dark"
	_t = 0.0
	_held = false
	_men = []
	_does = []
	if _thing != null:
		_thing.queue_free()
		_thing = null
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if is_visible_in_tree():
		_read_ahead()
	else:
		_kept.clear()


## The name under a hologram, and what it is.
static func caption(show: Dictionary) -> Array:
	if show.has("who"):
		var c := Cast.info(show.who)
		return [String(c.name), String(c.role)]
	return [String(show.get("name", "")), String(show.get("line", ""))]


func _make(show: Dictionary) -> Node3D:
	if show.has("who"):
		var ways: Array = show.twin if show.has("twin") and _two(show.who) else show.does
		var way: Array = ways[randi() % ways.size()]
		var man := _man(show.who, show.get("gun", false), way[0])
		_does = way.slice(1).map(func(d): return [d[0], d[1], 0])
		_turn = -44.0
		return man
	if show.has("squad"):
		var all := Node3D.new()
		for i in (show.squad as Array).size():
			var one: Dictionary = show.squad[i]
			var way: Array = one.twin[0] if one.has("twin") and _two(one.who) else one.way
			var man := _man(one.who, one.get("gun", false), way[0])
			_does.append_array(way.slice(1).map(func(d): return [d[0], d[1], i]))
			man.position = Vector3(one.at.x, 0, one.at.y)
			man.rotation.y = deg_to_rad(float(one.get("faces", 0.0)))
			all.add_child(man)
		all.scale = Vector3.ONE * 0.7
		_does.sort_custom(func(a, b): return a[0] < b[0])
		_turn = -30.0
		return all
	if show.has("droid"):
		_turn = -44.0
		if show.droid == "tactical":
			var boss: Node3D = VnDroid.create()
			if boss != null:
				_does = [[1.4, "say"]]
				return boss
		var d := DroidRig.create(false, false, false, show.droid)
		if d is DroidekaRig:
			(d as DroidekaRig).be_rolled()
			_does = [[1.5, "open"], [2.7, "shield"], [5.0, "aim"]]
			d.scale = Vector3.ONE * 0.78
		return d
	# A ship: her middle over the lens, her deck tipped towards you.
	var ship: Node3D
	if show.has("ship"):
		ship = CineKit.ship(show.ship, 1.0)
	else:
		if show.file == AttackShuttle.MODEL:
			ship = AttackShuttle.create()
			AttackShuttle.wings(ship, 1.0)
			AttackShuttle.hatch(ship, 0.0)
			AttackShuttle.legs(ship, 0.0)
		else:
			ship = Models.load_model([show.file])
		if ship == null:
			return null
		var b := Models.bounds(ship, Transform3D.IDENTITY)
		var k := 1.0 / maxf(b.size.z, 0.01)
		var mid := Node3D.new()
		ship.scale *= k
		ship.position = -b.get_center() * k
		mid.add_child(ship)
		ship = mid
	ship.name = "ship"
	ship.scale = Vector3.ONE * float(show.long)
	var hold := Node3D.new()
	hold.add_child(ship)
	_turn = 150.0
	return hold


## Does he carry two pistols?
func _two(id: String) -> bool:
	return Guns.in_look(Cast.look_of(id)) == "twin"


func _man(id: String, gun: bool, stands := "") -> TrooperRig:
	var rig := TrooperRig.create(1.8, Color.WHITE, Cast.look_of(id) if _two(id) else Guns.plain(Cast.look_of(id)), gun)
	rig.settle = EASE
	rig.libs = ["title"]
	if gun:
		rig.anim_set = "loco"
		rig.set_meta("stands", stands)
	else:
		rig.stage(id)
		rig.anim = stands if stands != "" else "unarmed_idle"
		rig.anim_cycle = []
	_men.append(rig)
	return rig


# ================================================================ how it moves

func _play(dt: float) -> void:
	if _thing == null:
		return
	# A drag turns it, and it runs out by itself.
	if not _held:
		_pull = move_toward(_pull, 0.0, 260.0 * dt)
		_turn += _pull * dt
	elif _dragged >= 6.0:
		_pull = move_toward(_pull, 0.0, 1400.0 * dt)
	var ship: bool = now.has("ship") or now.has("file")
	if not (_held and _dragged >= 6.0):
		# Men take their time while they face you and swing round quicker.
		_turn += dt * (27.0 if ship else 37.0 - 22.0 * cos(deg_to_rad(_turn)))
	if ship:
		var s := float(now.get("sway", 0.5))
		_stand.basis = Basis(Vector3.RIGHT, deg_to_rad(float(now.tip)))
		_stand.position = Vector3(0, float(now.high) + 0.018 * sin(_t * 1.1), 0)
		_thing.basis = Basis(Vector3.UP, deg_to_rad(_turn)) * Basis(Vector3.BACK, 0.05 * s * sin(_t * 0.9)) * Basis(Vector3.RIGHT, 0.03 * s * sin(_t * 0.7 + 1.0))
		if now.id == "shuttle":
			# Her wings come down into flight.
			AttackShuttle.wings(_thing, 1.0 - smoothstep(1.4, 4.6, _t))
	else:
		_stand.transform = Transform3D.IDENTITY
		_thing.rotation.y = deg_to_rad(_turn)
	for m: TrooperRig in _men:
		# (Two pistols go up at whoever stands before him, however he's turned.)
		if m.hold != null and m.body != null:
			m.body.aim_at = m.to_global(Vector3(0.0, 1.4, 9.0)) if m.get_meta("aims", false) else null
	while not _does.is_empty() and _t >= float(_does[0][0]):
		var next: Array = _does.pop_front()
		_act(String(next[1]), int(next[2]) if next.size() > 2 else 0)


func _act(what: String, who := 0) -> void:
	if _thing is VnDroid:
		(_thing as VnDroid).gesture("forward")
		return
	if _thing is DroidekaRig:
		var d := _thing as DroidekaRig
		match what:
			"open":
				d.drive("")
			"shield":
				d.set_shield(1.0)
			"aim":
				d.state = DroidRig.AIM
		return
	if who >= _men.size():
		return
	var rig: TrooperRig = _men[who]
	match what:
		"":
			var stands := String(rig.get_meta("stands", "idle"))
			rig.drive(stands, float(PACE.get(stands, 1.0)), EASE)
			rig.set_meta("aims", false)
		"aim":
			rig.drive("idle_aiming", 1.0, 0.7)
			rig.set_meta("aims", rig.hold != null)
		"kneel":
			rig.drive("idle_crouching_aiming", 1.0, 0.8)
		"twirl":
			if rig.hold != null:
				rig.hold.twirl(2)
		_:
			rig.gesture(what, 0.55, float(PACE.get(what, 1.0)), 0.0, float(LEAVES.get(what, 0.0)))
			if what == CHECK:
				rig.set_meta("checks", _t)


## The rifle he looks over goes where the clip says it lies, not only where his
## hands are, and back into his own hold as he goes back to standing. Called
## once he is posed (After).
func _rifles() -> void:
	for m in _men:
		if m.has_meta("stands") and CineMoves.note(m.get_meta("stands"), "gun") != null:
			CineMoves.rifle(m, m.get_meta("stands"))
			continue
		var pace: float = PACE[CHECK]
		var t := (_t - float(m.get_meta("checks", 99.0))) * pace
		if _state == "on" and t >= 0.0 and t < float(LEAVES[CHECK]) + EASE * pace:
			CineMoves.rifle(m, CHECK.get_file(), t, LEAVES[CHECK], EASE * pace)


## Runs after everybody else has moved.
class After extends Node:
	var does: Callable

	func _init(what: Callable) -> void:
		does = what
		process_priority = 100

	func _process(_delta: float) -> void:
		does.call()
