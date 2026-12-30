class_name RunPapers
extends RefCounted
## The seven notes on Rook's way to command, and the map. Each lies or hangs
## somewhere as a real page (RunSheet); E brings it up before his eyes in both
## hands, the world goes dark and soft behind it, and the same key puts it back
## where it was. The door is read where it stands. A droid that comes near
## sends the page away by itself. What he has read is in RunStory.
##
## The part has one (RunPart.papers):
##   papers.lay("pad", Transform3D(basis, on_the_ground))     +y up, he reads it from +z
##   papers.lay("order", RunPapers.on_ladder(ladder))          hangs: +z out of the wall, the origin is its nail
##   papers.lay("door", foot, {"open": 70.0})                  its foot, the chalk on +z; hinged on its left
##   papers.lay("map", floor)                                  on a table of its own ("last": on a crate; {"bare": true}: neither)
##   papers.where = 0.4                                        how far along the old mine he is, for his mark on the map
##   papers.map_open()                                         what M does, once he has the map

signal read(key: String)          ## he has had it before his eyes
signal shut(key: String)          ## and it's away again

const ASKS := {"pad": "Read it", "door": "Read the door", "first": "Read the log", "scrap": "Read it", "order": "Read the order", "last": "Read the log", "list": "Read the list", "map": "Read the map"}
const SAYS := {"door": "That's us.", "order": "They could have told us.", "last": "Who's got new kit?", "map": "It goes under them."}
const HANGS := ["scrap", "order"]
const STANDS := {"last": "crate", "map": "table"}
const THICK := {"pad": 0.0115}    ## metres under the page
const FAR := {"map": 0.50, "first": 0.42, "last": 0.42}       ## metres from his eyes, or HELD
const HELD := 0.36
const HIGH := 0.75                ## of the picture a page fills: the prompt stands under it
const OPENS := 1.0
const CLOSES := 0.68
const BENDS := Vector2(1.35, 1.75)          ## ... and so much longer for one that lies at his feet
const DROPS := 0.24
const RISES := 0.42               ## ... and if he is just bending down for it
const COUNTS := 6.0               ## seconds "Notes: 3/7" stands there
const TELLS := 5.0                ## and what M is for
const NEAR := 8.0                 ## a droid that sees him from nearer than that
const AWAKE := 22.0
const DRAWS := 5.4                ## seconds for his line on the map
const BEFORE := 1.5               ## ... after he has looked at it that long
const GONE := 100.7               ## and with the line done (_t is 100 then) his pencil is away
## Where his arm comes from, if it isn't left to itself: a small page is held close before him.
const ARMS := {"list": Vector3(0.62, -0.66, 0.42)}
const POCKET := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.36, -0.93), Vector3(0, 0.93, 0.36)), Vector3(0.02, -0.60, -0.34))
const LIFTED := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.80, -0.60), Vector3(0, 0.60, 0.80)), Vector3(0.0, -0.15, -0.44))

## Everything behind the page: dark, and out of focus.
const VEIL := "shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D deep : hint_depth_texture, repeat_disable, filter_nearest;
uniform float k = 0.0; uniform float from = 0.6; uniform float dark = 0.6;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	float d = textureLod(deep, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 at = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float far = -at.z / at.w;
	vec2 px = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * 0.022 * k;
	float turn = 6.283 * fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	vec3 c = texture(seen, SCREEN_UV).rgb;
	for (int i = 0; i < 27; i++) {
		float a = float(i) * 2.39996 + turn;
		c += texture(seen, SCREEN_UV + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 27.0) * px).rgb;
	}
	c /= 28.0;
	vec2 m = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	float round_ = smoothstep(0.30, 0.85, length(m));
	ALBEDO = c * mix(1.0, dark * mix(1.0, 0.60, round_), k);
	ALPHA = smoothstep(0.0, 0.25, k) * smoothstep(from, from + 0.10, far);
}"

var part: RunPart
var on := ""                      ## what he is reading
var where := -1.0                 ## how far along the old mine he is (0 to 1), for his mark
var k := 0.0                      ## how far it's up: 1 before his eyes
var _going := 0.0                 # 1 it comes up, -1 it goes back
var _secs := OPENS
var _t := 0.0                     # since it is up
var _seen := false
var _things := {}                 # key -> {node, sheet, rest, use, hangs}
var _says := ""                   # what he still has to say
var _count := 0.0
var _hint := 0.0
var _dropped := false
var _drop_k := 1.0                # ... from there
var _from_belt := false           # the map: out of his belt, not off a table
var _takes := false               # ... and this time he puts it there
var _drawn := 0.0
var _ink: SubViewport
var _his: RunMap
var _own: RunSheet
var _pencil: Node3D
var _scratch: AudioStreamPlayer
var _veil: MeshInstance3D
var _bare := false                # his hands are ours just now
var _was_near := false
var _look := 0.0


func _init(p: RunPart) -> void:
	part = p
	_veil = MeshInstance3D.new()
	_veil.mesh = QuadMesh.new()
	var m := CineKit.shader_mat(VEIL)
	m.render_priority = 100
	_veil.material_override = m
	_veil.extra_cull_margin = 16384.0
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.position.z = -1.0
	_veil.visible = false
	part.cam.add_child(_veil)
	_drawn = 1.0 if has_map() else 0.0


static func has_map() -> bool:
	return bool(RunStory.get_of("map", false))


# ================================================================ putting them out

## opts: open (the door: degrees), bare (no crate or table under it), hang (it
## hangs on a nail, whatever it is), text, reach.
func lay(key: String, at: Transform3D, opts := {}) -> Node3D:
	var had: bool = _things.has(key)
	var e: Dictionary = _things.get(key, {})
	if not had:
		e = _put_out(key, opts)
		_things[key] = e
	var n: Node3D = e.node
	n.global_transform = at
	if key == "door":
		(e.sheet as Node3D).get_parent().rotation_degrees.y = -float(opts.get("open", 0.0))
	e.rest = (e.sheet as Node3D).global_transform
	_solid(key, at, opts)
	part.uses.erase(e.get("use", {}))
	e.use = _asks(key, e, opts)
	_shown(key)
	return n


func _put_out(key: String, opts: Dictionary) -> Dictionary:
	var n := Node3D.new()
	n.name = "Paper_" + key
	part.place.add_child(n)
	var s := RunSheet.made(key)
	var hangs: bool = key in HANGS or opts.get("hang", false)
	if key == "door":
		var hinge := Node3D.new()
		hinge.position.x = -RunSheet.DOOR.x * 0.5
		n.add_child(hinge)
		hinge.add_child(s)
		s.position.x = RunSheet.DOOR.x * 0.5
		n.add_child(RunSheet.hooks())
	elif hangs:
		n.add_child(s)
		var hole: Vector2 = RunPage.SHEETS[key].get("nail", Vector2(0.5, 0.03))
		var tilt := deg_to_rad({"scrap": 3.5, "order": -2.0}.get(key, 1.5))
		s.transform = Transform3D(Basis(Vector3.BACK, tilt), Basis(Vector3.BACK, tilt) * Vector3((0.5 - hole.x) * s.size.x, (hole.y - 0.5) * s.size.y, 0.001))
		n.add_child(RunSheet.nail())
	else:
		var top := 0.0
		if STANDS.has(key) and not opts.get("bare", false):
			n.add_child(RunSheet.stand(STANDS[key]))
			top = RunSheet.STAND[STANDS[key]]
		n.add_child(s)
		s.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, top + float(THICK.get(key, 0.0)) + (0.0035 if top > 0.0 else 0.0012), 0))
		if key in ["pad", "last"]:
			# (what it was written with lies beside it)
			var p := RunSheet.pencil()
			n.add_child(p)
			var side := s.wide * 0.5 + 0.035
			p.transform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(side, top + 0.0042, 0.05))
	return {"node": n, "sheet": s, "hangs": hangs}


## Nobody walks through a table or a door.
func _solid(key: String, at: Transform3D, opts: Dictionary) -> void:
	var solids: Variant = part.place.get("solids")
	if solids == null:
		return
	var tag := "paper_" + key
	solids.drop(tag)
	var yaw := at.basis.get_euler().y
	if key == "door":
		var a := yaw - deg_to_rad(float(opts.get("open", 0.0)))
		var hinge := at * Vector3(-RunSheet.DOOR.x * 0.5, 0, 0)
		solids.add(hinge + Basis(Vector3.UP, a) * Vector3(RunSheet.DOOR.x * 0.5, RunSheet.DOOR.y * 0.5, 0), Vector3(RunSheet.DOOR.x, RunSheet.DOOR.y, 0.09), a, tag)
	elif STANDS.has(key) and not opts.get("bare", false):
		var tall: float = RunSheet.STAND[STANDS[key]]
		var big := Vector3(1.26, tall, 0.74) if STANDS[key] == "table" else Vector3(0.72, tall, 0.46)
		solids.add(at.origin + Vector3.UP * tall * 0.5, big, yaw, tag)


func _asks(key: String, e: Dictionary, opts: Dictionary) -> Dictionary:
	var s: RunSheet = e.sheet
	var rest: Transform3D = e.rest
	var at := rest.origin if key != "door" else rest * _chalk()
	var reach := float(opts.get("reach", 2.1 if key == "door" else 1.7))
	var may := func() -> bool:
		var to := part.walk.eye().origin - at
		if on != "" or to.length() > reach + 0.4 or key == "map" and has_map():
			return false
		# (nobody reads a page from behind it)
		return _free() and ((key != "door" and not e.hangs) or s.global_basis.z.dot(to) > 0.1)
	return part.use(at, String(opts.get("text", ASKS[key])), _opens.bind(key), may, reach)


## The map isn't on its table any more once he has it.
func _shown(key: String) -> void:
	if key == "map":
		(_things.map.sheet as Node3D).visible = not has_map()


## Where a page hangs on a ladder (what RunLand.ladder_at gives): the nail in the middle of that rung.
static func on_ladder(l: Dictionary, rung := 4) -> Transform3D:
	var d: Vector2 = l.out
	var out := Vector3(-d.x, 0, -d.y)
	var turn := Basis(Vector3.UP, atan2(out.x, out.z))
	return Transform3D(turn, (l.foot as Vector3) - out * 0.42 + out * 0.0385 + Vector3.UP * (rung * SoiKit.RUNG + 0.006))


## As the part starts, or starts again: nothing up, and every one of them can be read.
func again() -> void:
	if on != "":
		k = 0.0
		_away()
	_says = ""
	_was_near = false
	_drawn = 1.0 if has_map() else 0.0
	for key: String in _things:
		part.uses.erase(_things[key].use)
		part.uses.append(_things[key].use)
		_shown(key)


func later() -> Array:
	var glass := (_veil.material_override as Material).duplicate()
	return [RunSheet._paper("list"), CineKit.shader_mat(RunSheet.LEAVES), [glass, true, false]]


# ================================================================ up, and away

func _opens(key: String, belt := false) -> void:
	on = key
	_from_belt = belt
	k = 0.0
	_going = 1.0
	_secs = OPENS * (_bends().x if key != "door" else 0.7)
	_t = 0.0
	_seen = false
	_dropped = false
	_takes = false
	_count = 0.0
	part.walk.held = true
	part.walk._climb = {}
	part.walk.vel = Vector3.ZERO
	part.walk.aims = false
	part.you.out = true
	part.hands.let_be()
	part.hands.away = true
	var s := sheet()
	if key != "door":
		s.over.set_shader_parameter("over", _lines() if key == "map" else null)
	Sfx.play("armour_move", -20.0, 0.1)
	if key != "door" and key != "map":
		part.after(_secs * 0.42, func() -> void: _rustle("paper_up"))
	part._note("reads " + key)


## The map out of his belt.
func map_open() -> void:
	if on != "" or not has_map() or part.walk.held or part.busy() or part._throw >= 0.0 or not _free():
		return
	if _own == null:
		_own = RunSheet.made("map")
		part.place.add_child(_own)
	_drawn = 1.0
	_opens("map", true)
	_his.here = where
	_own.visible = true
	_hint = 0.0
	Sfx.play("paper_map", -5.0, 0.05)


## The farther down it lies, the longer it takes him: up, and back again.
func _bends() -> Vector2:
	if on in ["", "door", "map"]:
		return Vector2.ONE
	var rest: Transform3D = _things[on].rest
	return Vector2.ONE.lerp(BENDS, smoothstep(0.8, 1.6, rest.origin.distance_to(part.walk.eye().origin)))


func close() -> void:
	if on == "" or _going < 0.0:
		return
	_going = -1.0
	_takes = on == "map" and not _from_belt and _drawn >= 1.0
	_secs = CLOSES * _bends().y if not _takes else OPENS * 1.1
	_hush()
	if on != "door":
		Sfx.play("paper_map" if on == "map" else "paper_down", -7.0, 0.05)


## One of them is there: down with it, whatever it is.
func _drops() -> void:
	_going = -1.0
	_dropped = true
	_drop_k = maxf(k, 0.01)
	_secs = maxf(DROPS, RISES * _bent(_drop_k) / _drop_k)
	if k > 0.97:
		# (he looked at the ground when he bent for it: now he looks up)
		part.walk.pitch = clampf(part.walk.pitch, -0.42, 0.10)
	_takes = on == "map" and not _from_belt and _drawn >= 1.0
	_hush()
	if on != "door":
		Sfx.play("paper_down", -3.0, 0.05, 1.15)
	part._note("drops " + on)


func _rustle(what: String) -> void:
	if on != "" and _going > 0.0:
		Sfx.play(what, -5.0, 0.06)


## It is where it was; his hands are his own again.
func _away() -> void:
	var was := on
	on = ""
	_going = 0.0
	if was != "map" or not _from_belt:
		var e: Dictionary = _things[was]
		(e.sheet as Node3D).global_transform = e.rest
		(e.sheet as RunSheet).light(0.0)
		(e.sheet as RunSheet).folded(0.0)
	if _own != null:
		_own.visible = false
	if _pencil != null:
		_pencil.visible = false
	_veil.visible = false
	_corners(1.0)
	_hush()
	if _takes:
		RunStory.put("map", true)
		_hint = TELLS
	_takes = false
	_shown_all()
	part.walk.held = false
	part.you.out = false
	_hands_back()
	if _seen and was != "map":
		_count = COUNTS
	part.goal(part._task[0], part._task[1])
	shut.emit(was)


func _shown_all() -> void:
	for key: String in _things:
		_shown(key)


func sheet() -> RunSheet:
	return _own if _from_belt else _things[on].sheet


## His hands are free, his feet are on the ground (and not on a trap), and nobody is after him.
func _free() -> bool:
	if part.laden:
		return false
	if part.traps.any(func(tr: RunTrap) -> bool: return tr.mode == RunTrap.CLICKED):
		return false
	return not part.hands.busy() and not part.work.full() and part.walk._climb.is_empty() and not part.walk.air and not near_one()


## A droid that would have him while he reads.
func near_one() -> bool:
	if part.you.since < 1.2:
		return true
	var head := part.you.head()
	for d in part.droids:
		if not d.alive():
			continue
		var far := d.pos.distance_to(part.you.pos)
		var up: bool = not (d as RunHunter).unaware() if d is RunHunter else d.awake()
		if far < (AWAKE if up else NEAR) and part.place.sees(head, d.middle()):
			return true
	return false


# ================================================================ a frame of it

## His keys, before the part has them: true if he is reading.
func acts(h: Dictionary, dt: float) -> bool:
	if on == "":
		if part._fresh(h, "map"):
			map_open()
		return on != ""
	part.walk.step(Vector2.ZERO, dt)
	var now := part._fresh(h, "use") or part._fresh(h, "fire") or on == "map" and part._fresh(h, "map")
	if now and _going > 0.0 and k > 0.6:
		if on == "map" and _drawn < 1.0:
			# (he hurries his line)
			_t = maxf(_t, BEFORE)
			_look = 3.2
		elif on != "map" or _from_belt or _t > GONE:
			close()
	return true


## After the eye and the hands have been set for this frame.
func tick(dt: float) -> void:
	_tells_more(dt)
	if on == "":
		return
	var near := near_one()
	if near and _was_near and not _dropped:
		_drops()
	_was_near = near
	k = clampf(k + dt * _going / _secs, 0.0, 1.0)
	if k <= 0.0 and _going < 0.0:
		_away()
		return
	if k >= 1.0:
		_t += dt
		if not _seen:
			_seen = true
			_has_read()
	if on == "map" and not _from_belt:
		_draws(dt)
	_poses()


func _has_read() -> void:
	if on != "map":
		if SAYS.has(on) and not RunStory.has(on):
			_says = on
		RunStory.found(on)
	read.emit(on)


## His line when it's away and quiet, and how many he has found.
func _tells_more(dt: float) -> void:
	_hint = maxf(0.0, _hint - dt)
	if on != "":
		return
	if _says != "" and not near_one() and not part.busy():
		part.say("rook", SAYS[_says])
		_says = ""
	if _count > 0.0:
		_count -= dt
		if _count <= 0.0:
			part.goal(part._task[0], part._task[1])


## What stands behind the goal just now, or "".
func counts() -> String:
	return "Notes: %d/%d" % [RunStory.papers().size(), RunStory.PAPERS.size()] if _count > 0.0 else ""


## The prompt is ours while he reads.
func tells() -> bool:
	if on == "":
		return false
	if _going < 0.0 or k < 0.9 or on == "map" and not _from_belt and _t <= GONE:
		part.hud.prompt()
	elif on == "map":
		# (it stands on the map itself: not for long)
		if _t > (100.0 if not _from_belt else 0.0) + TELLS:
			part.hud.prompt()
		else:
			part.hud.prompt("M" if _from_belt else "E", "Put it away" if _from_belt else "Take it")
	else:
		part.hud.prompt("E", "Step back" if on == "door" else "Put it away")
	return true


## What M is for, once, when he has just taken the map.
func hints() -> bool:
	if _hint <= 0.0:
		return false
	part.hud.prompt("M", ASKS.map)
	return true


# ================================================================ where it all is

static func _ease(a: float, b: float, x: float) -> float:
	var u := clampf((x - a) / (b - a), 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


static func _chalk() -> Vector3:
	return Vector3(0.0, RunSheet.CHALK.y - RunSheet.CHALK.w * 0.5, 0.02)


func _poses() -> void:
	var s := sheet()
	var e := part.walk.eye()
	var rest: Transform3D = _things[on].rest if not _from_belt else Transform3D.IDENTITY
	var on_table := on == "map" and not _from_belt
	var up := _ease(0.40, 1.0, k)
	var far: float = FAR.get(on, HELD)
	var eye := e
	if on == "door":
		var mid := rest * _chalk()
		var out := rest.basis.z.normalized()
		far = minf(1.04, part.place.meets(mid + out * 0.05, out, 1.4).far - 0.12)
		var at := mid + out * far + Vector3.UP * 0.06
		var there := Transform3D(Basis.looking_at(mid + Vector3.DOWN * s.size.y / HIGH * 0.075 - at), at)
		up = _ease(0.0, 1.0, k)
		eye = e.interpolate_with(there, up)
	elif on_table:
		var there := rest * Vector3(0, -0.085, far)
		eye = e.interpolate_with(Transform3D(Basis.looking_at(rest * Vector3(0, -0.006, 0) - there, rest.basis.y), there), _ease(0.0, 0.85, k))
		up = _ease(0.35, 1.0, k)
	else:
		eye = _bows(e, rest, far)
	var hold := eye * _held(far, s)
	if _from_belt:
		s.folded(1.0 - _ease(0.30, 1.0, k))
		s.global_transform = (eye * POCKET).interpolate_with(hold, _ease(0.05, 0.85, k))
	elif on_table and _going < 0.0 and _takes:
		# (up off the table first, then together and down)
		s.folded(_ease(0.25, 0.85, 1.0 - k))
		var x := rest.interpolate_with(eye * LIFTED, _ease(0.06, 0.60, 1.0 - k)).interpolate_with(eye * POCKET, _ease(0.50, 1.0, 1.0 - k))
		x.origin += rest.basis.z * 0.09 * _ease(0.0, 0.16, 1.0 - k) * (1.0 - _ease(0.16, 0.6, 1.0 - k))
		s.global_transform = x
	elif on != "door" and not on_table:
		s.global_transform = rest.interpolate_with(hold, up)
	s.light(up)
	# how near it is, and what's behind it
	var tall := maxf(s.size.y / (0.965 if on == "map" else HIGH), s.size.x / 0.955 / _aspect())
	part.cam.fov = lerpf(part._fov, clampf(rad_to_deg(2.0 * atan(tall * 0.5 / far)), 20.0, 80.0), up)
	part.cam.global_transform = eye * part.bits.jolt(part.clock)
	part.hands.global_transform = eye
	_veil.visible = up > 0.01
	var m := _veil.material_override as ShaderMaterial
	m.set_shader_parameter("k", up)
	# (what he holds stays clear, wherever it is on its way up)
	var deep := maxf(far, -(eye.affine_inverse() * s.global_position).z)
	m.set_shader_parameter("from", deep + {"door": 0.16, "map": 0.30}.get(on, 0.22))
	m.set_shader_parameter("dark", 0.60)
	_corners(1.0 - up)
	_hands(s, eye)


## The goal and the count of his shots, out of the way of what he reads.
func _corners(solid: float) -> void:
	part.sight.modulate.a = solid
	part.hud._goal.modulate.a = solid


func _aspect() -> float:
	var v := part.hud.get_viewport()
	if v == null:
		return 16.0 / 9.0
	var r := v.get_visible_rect().size
	return r.x / maxf(r.y, 1.0)


## How far down he is, on the way up with it and on the way back.
static func _bent(at: float) -> float:
	return _ease(0.0, 0.42, at) * (1.0 - _ease(0.46, 1.0, at))


## He bends down to a thing, and stands up again with it.
func _bows(e: Transform3D, rest: Transform3D, far: float) -> Transform3D:
	var eye := e
	var bent := 0.0
	if not _from_belt:
		# (one he lets fall, he doesn't bend after)
		bent = _bent(k) if not _dropped else _bent(_drop_k) * _ease(0.0, 1.0, k / _drop_k)
		var to := rest.origin - e.origin
		var there := e.origin + to * clampf(1.0 - 0.62 / maxf(to.length(), 0.1), 0.0, 0.54)
		eye = Transform3D(e.basis.slerp(Basis.looking_at(to.normalized()), bent), e.origin.lerp(there, bent))
	# (his chin comes up, or down, to where a page is held)
	var up := _ease(0.46, 1.0, k)
	var a := e.basis.get_euler()
	eye.basis = eye.basis.slerp(Basis.from_euler(Vector3(clampf(a.x, -0.42, 0.10), a.y, 0.0)), up)
	# (and a wall before him needs a step back)
	var way := -eye.basis.z
	var room: float = part.place.meets(eye.origin, way, 1.2).far
	var want := clampf(far + 0.20 - room, 0.0, 0.42) * up
	if want > 0.0:
		var back := (eye.basis.z * Vector3(1, 0, 1)).normalized()
		eye.origin += back * minf(want, maxf(0.0, float(part.place.meets(eye.origin, back, 1.0).far) - 0.22))
	return eye


## Where he holds it, before his eyes. Nobody holds a page still.
func _held(far: float, s: RunSheet) -> Transform3D:
	var c := part.clock
	var turn := Vector3(-0.055 + 0.010 * sin(c * 0.83), 0.014 * sin(c * 0.61 + 1.0), 0.010 * sin(c * 0.52 + 2.0) - 0.010)
	var up := 0.0 if on == "map" else s.size.y / HIGH * 0.075
	return Transform3D(Basis.from_euler(turn), Vector3(0.0012 * sin(c * 0.9), 0.0016 * sin(c * 1.4) + up, -far))


# ================================================================ his hands

func _hands(s: RunSheet, eye: Transform3D) -> void:
	var h := part.hands
	if _bare and _going < 0.0 and k < 0.16:
		_hands_back()
	if on == "door" or not _bare and (k < 0.30 or _going < 0.0):
		return
	if not _bare:
		_bare = true
		h.bare = true
		h.carry = 0.0
		if h.key != "" and h._guns.has(h.key):
			(h._guns[h.key].node as Node3D).visible = false
		_plates(false)
	part.fists._k = 0.0
	var there := _ease(0.30, 0.52, k)
	var in_eye := eye.affine_inverse() * s.global_transform
	for side: String in ["r", "l"]:
		var g := s.grip(side)
		if on == "map" and not _from_belt:
			g = _picks_up(_at_table(side, s), g, _ease(0.0, 0.18, 1.0 - k) if _going < 0.0 and _takes else 0.0)
		var low := Vector3(0.20 if side == "r" else -0.20, -0.62, -0.26)
		var turn := in_eye.basis.orthonormalized()
		h.bare_at[side] = [low.lerp(in_eye * (g[0] as Vector3), there), RangeHands._lying(turn * (g[1] as Vector3), turn * (g[2] as Vector3)), g[3], g[4]]
		if on in ARMS:
			h.bare_at[side].append((ARMS[on] * Vector3(1.0 if side == "r" else -1.0, 1, 1)).normalized())


func _hands_back() -> void:
	if not _bare:
		part.hands.away = false
		return
	_bare = false
	_plates(true)
	var h := part.hands
	part.fists._k = 0.0
	h.bare_at = {}
	if part.rifle != "":
		h.bare = false
		h._up = 0.0
		if h._guns.has(h.key):
			(h._guns[h.key].node as Node3D).visible = true
	elif part.fists.up:
		h.bare = true
	else:
		h.bare = false
		h.clear()
	h.away = false


## The plates on the backs of his hands: from the side of the palm one would
## see their edge, and nothing behind it.
func _plates(yes: bool) -> void:
	for side: String in part.hands._plates:
		(part.hands._plates[side] as Node3D).visible = yes


# ================================================================ the map

## What he has drawn on it, as a picture to lay over it.
func _lines() -> Texture2D:
	if _ink == null:
		_ink = SubViewport.new()
		_ink.size = Vector2i(1600, 900)
		_ink.disable_3d = true
		_ink.transparent_bg = true
		_ink.render_target_update_mode = SubViewport.UPDATE_ONCE
		_his = RunMap.new()
		_his.bare = false
		_his.size = Vector2(1600, 900)
		_ink.add_child(_his)
		part.add_child(_ink)
	_his.drawn = _drawn
	_his.here = -1.0
	_ink.render_target_update_mode = SubViewport.UPDATE_ONCE
	return _ink.get_texture()


## His pencil goes along the old mine, slower in its bends.
func _draws(dt: float) -> void:
	if _pencil == null:
		_pencil = RunSheet.pencil()
		part.place.add_child(_pencil)
		_scratch = AudioStreamPlayer.new()
		_scratch.stream = Sfx.looped("pencil_line")
		_scratch.volume_db = -60.0
		part.add_child(_scratch)
	var goes := 0.0
	if k >= 1.0 and _going > 0.0 and _t > BEFORE and _drawn < 1.0:
		var bend := (RunMap.at(_drawn + 0.012) - RunMap.at(_drawn)).angle_to(RunMap.at(_drawn) - RunMap.at(_drawn - 0.012))
		goes = (1.12 - minf(absf(bend) * 1.6, 0.42) + 0.16 * sin(_t * 3.1)) * smoothstep(BEFORE, BEFORE + 0.35, _t) * maxf(1.0, _look)
		_drawn = minf(1.0, _drawn + dt / DRAWS * goes)
		_his.drawn = _drawn
		_ink.render_target_update_mode = SubViewport.UPDATE_ONCE
		if _drawn >= 1.0:
			_look = 0.0
			_t = 100.0
			part.say("rook", SAYS.map)
			part._note("the line is there")
	if goes > 0.0 and not _scratch.playing and _scratch.is_inside_tree():
		_scratch.play()
	_scratch.volume_db = lerpf(_scratch.volume_db, -13.0 + 5.0 * minf(goes, 1.3) if goes > 0.0 else -60.0, 1.0 - exp(-18.0 * dt))
	_scratch.pitch_scale = 0.92 + 0.10 * minf(goes, 2.0)
	if goes <= 0.0 and _scratch.volume_db < -45.0:
		_scratch.stop()


func _hush() -> void:
	if _scratch != null:
		_scratch.stop()
		_scratch.volume_db = -60.0


## From how he had his hand on the table to how it holds the edge of the map.
static func _picks_up(a: Array, b: Array, how: float) -> Array:
	if how <= 0.0:
		return a
	var out := []
	for i in 4:
		out.append(lerp(a[i], b[i], how))
	out.append([0, 1, 2].map(func(j: int) -> float: return lerpf(a[4][j], b[4][j], how)))
	return out


## Over the table: his left hand flat on the margin, the pencil in his right.
func _at_table(side: String, s: RunSheet) -> Array:
	if side == "l":
		return [Vector3(-s.wide * 0.5 + 0.050, -s.size.y * 0.5 + 0.020, 0.020), Vector3(0.30, 0.95, -0.06), Vector3(0.05, -0.05, -1.0), 0.06, [0.1, 0.1, 0.1]]
	# (it comes in from the side, and goes back there when the line is done)
	var off := 1.0 - smoothstep(BEFORE - 0.75, BEFORE - 0.05, _t) if _t < 50.0 else smoothstep(100.0, GONE, _t)
	var tip := s.spot(RunMap.point(_drawn)) + Vector3(0.0, 0.0, 0.0008 + 0.012 * smoothstep(0.0, 0.25, off))
	tip += Vector3(0.34, -0.24, 0.10) * off
	var way := Vector3(0.274, 0.433, 0.859).normalized()
	_pencil.visible = k > 0.5 and off < 1.0 and not (_going < 0.0 and _takes)
	_pencil.global_transform = s.global_transform * Transform3D(Basis(way.cross(Vector3.BACK).normalized(), way, way.cross(Vector3.BACK).normalized().cross(way)), tip)
	return [tip + Vector3(0.0534, 0.0049, 0.0357), Vector3(-0.50, 0.80, -0.08), Vector3(-0.70, -0.32, -0.62), 0.32, [0.6, 0.9, 0.9]]
