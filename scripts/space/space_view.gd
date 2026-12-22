extends Node3D

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## The fullscreen space battle map: slow, real time, like a classic space RTS.
## The fight itself runs in Game.space (space_combat.gd) whether this is open
## or not; this only draws it and passes on your orders.
##
## Two modes:
##   battle  - a live fight (siege, defence, pirates).
##   defence - planning screen for one of your worlds: place your ships, pick
##             a formation and each ship's doctrine for when the enemy comes.
##
## Left-click or drag a box to select your ships. Right-click an enemy to focus
## fire, right-click space to move (a marker shows where). Hold the right
## button and drag to look round, all 360 degrees (BattleCam has the rest of
## the camera's keys). 1-5 fire abilities, Esc closes.
##
## v0.60 (Casper: "lets also add 360 view to the space battles ... we will
## massively overhaul these so that theyre perfect"): the rules still work on
## a flat map, but nothing you see is flat any more. Each ship flies at her
## own height (_height) and is a ShipRig; fighters are flown one by one by
## DogFight; bolts, fire and wreckage are SpaceFx; a big ship breaks up in
## ShipDeath; sky, sun, planet and dust are SpaceStage.
##
## v0.22 (space overhaul): the objectives panel under the title (flagship,
## orbit zone, planetary shield), hardpoint markers on big ships (right-click
## one to aim at it), fires and hull breaches as ships take damage, crippled
## ships tumbling adrift, and a follow camera (F).
##
## v0.23 (part 2): squadrons are clusters of small craft that lose one each
## time a craft is shot down. Select a carrier for its FLIGHT DECK panel:
## pick a squadron to ready (supplies), watch the deck crews work, and it
## launches. Squadrons take orders like ships, plus Escort and Return to
## hangar. Heavy flagships carry a named admiral.

signal closed
signal call_requested(key: String)   # the Hunker banner was clicked (part 5)

const K := 0.02                       # world units per map unit
const SHIP_LEN := 3.6                 # a ship's length on screen, from her size in SpaceCombat.SHIPS
const CRAFT_LEN := 2.1                # ... and a fighter's
const SC := preload("res://scripts/space_combat.gd")
const SIDE_COL := {"republic": Color("4fa8ff"), "cis": Color("ff4a3a"), "hutt": Color("b86cff"), "pirate": Color("ff8a2a")}
const FRIEND := Color("5fe08a")
const FOE := Color("ff5a4a")
# What is drawn on the ships themselves (the blue glass look).
const OURS := Color("9fe0ff")
const THEIRS := Color("ff8d7a")
const PICKED := Color("ffc859")
const GOOD := Color("7df0a8")
## Bolt colours: the Republic's blue, the Separatists' red.
const BOLT_COL := {"republic": Color(0.25, 0.55, 1.0), "cis": Color(1.0, 0.2, 0.12), "hutt": Color(0.72, 0.35, 1.0), "pirate": Color(1.0, 0.5, 0.15)}
## A faint grid on the battle plane round where you look, so up stays up.
const GRID_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 mid;
uniform float reach = 30.0;
uniform float power = 1.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float lines(vec2 p, float every) {
	vec2 q = p / every;
	vec2 d = abs(fract(q - 0.5) - 0.5) / max(fwidth(q), vec2(0.0001));
	return 1.0 - min(min(d.x, d.y), 1.0);
}
void fragment() {
	float far = 1.0 - smoothstep(reach * 0.25, reach, distance(w.xz, mid.xz));
	float grain = clamp(1.0 - max(fwidth(w.x), fwidth(w.z)) * 0.8, 0.0, 1.0);
	ALBEDO = vec3(0.35, 0.65, 1.0) * (lines(w.xz, 4.0) * 0.05 + lines(w.xz, 20.0) * 0.05) * far * grain * power;
}
"""
## The planetary shield: a thin shell of light round the world, honeycombed
## where you look along it.
const BUBBLE_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform float strength = 1.0;
uniform vec3 mid;
uniform float rad = 150.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float comb(vec2 p) {
	p.x *= 1.1547;
	p.y += mod(floor(p.x), 2.0) * 0.5;
	p = abs(mod(p, 1.0) - 0.5);
	return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0);
}
void fragment() {
	// How near this line of sight passes to the middle: 1 = along the edge.
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	vec3 to = mid - CAMERA_POSITION_WORLD;
	float b = length(ray * dot(to, ray) - to) / rad;
	float rim = smoothstep(0.86, 0.985, b);
	float edge = 1.0 - smoothstep(0.985, 0.997, b);
	vec3 n = normalize(at - mid);
	vec2 uv = vec2(atan(n.x, n.z) * 26.0, n.y * 30.0);
	float cells = 1.0 - smoothstep(0.02, 0.09, comb(uv));
	float wave = 0.5 + 0.5 * sin(n.y * 9.0 - TIME * 0.5);
	ALBEDO = tint.rgb * (rim * rim * 0.4 + cells * (0.05 + rim * 0.22) * (0.35 + 0.65 * wave) + 0.012) * edge * strength;
}
"""
static var _dot_tex: GradientTexture2D

var key := ""
var _hud: SpaceHud           # everything on the glass: space_hud.gd
var _tutorial_key := ""      # the tutorial battle this view is showing
var mode := "battle"
var _preview := {}     # defence mode: a fake battle dict holding your ships
var _cam: BattleCam
var cam: BattleCam:
	get: return _cam
var _stage: SpaceStage
var _fx: SpaceFx
var _wings: DogFight
var _deaths: Array = []      # ShipDeaths still playing
var _hits: Array = []        # shots on their way: {at (SpaceFx time), uid, from, aim, big, torp}
var _grid: MeshInstance3D
var _last_b := {}            # the battle as last seen: it ends before its last ship has blown up
var _over_t := 0.0
var _rate := 1.0             # how fast the show runs (0 while the war is paused)
var _shown := 0.0            # seconds since the map was opened
var _units := {}       # unit id -> {node, model, kind, side}
var _pods := []        # pod nodes
var _gun_ms := 0       # when a ship's gun was last heard, and a fighter's (real time)
var _shot_ms := 0
var _sel := {}         # unit id -> true
var _markers := []     # {pos: Vector3, t, col, kind}
var _drag_from := Vector2.ZERO
var _dragging := false
var _drag_units := false   # defence mode: dragging selected ships around
var _drag_last := Vector2.ZERO
var _panning := false
var _rmb := false            # right button held: a click gives an order, a drag turns the view
var _rmb_from := Vector2.ZERO
var _turning := false
var _click_ms := 0           # for double clicks
var _click_uid := -1
var _ui: CanvasLayer
var _overlay: Control
var _time := 0.0
var _wheel_uid := -1
var _pick_move := false     # the wheel's Move: next left click sets the destination
var _follow := -1            # unit id the camera follows (-1: none)
var _hp_spots := []          # hardpoint markers drawn this frame: [{uid, i, p}]
var _hover_hp := {}          # the hardpoint under the mouse: {uid, i}
var _hover_uid := -1         # the enemy ship under the mouse
var _hover_mine := -1        # ... and yours
var _ride: Node3D            # sits on the fighter the film camera chases
var _ride_of = null
var _bubble: MeshInstance3D  # the planetary shield around the planet
var _bubble_on := false
const ION_COL := Color(0.62, 0.85, 1.0)
var _terrain := []           # scenery for the battle's terrain zones: [{node, kind}]
var _ion_seen := {}          # ion cannon unit id -> time of the last shot we drew


func _ready() -> void:
	visible = false
	_stage = SpaceStage.new()
	add_child(_stage)
	_grid = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	_grid.mesh = pm
	_grid.material_override = CineKit.shader_mat(GRID_CODE)
	_grid.position.y = -0.02
	add_child(_grid)
	_fx = SpaceFx.new()
	add_child(_fx)
	_wings = DogFight.new()
	_wings.fx = _fx
	_wings.on_hit = func(uid: int, from: Vector3, at: Vector3, lands: float, torp: bool):
		if _units.has(uid) and _units[uid].has("rig"):
			_hits.append({"at": lands, "uid": uid, "from": from, "aim": _units[uid].rig.to_local(at), "big": false, "torp": torp})
	add_child(_wings)
	_cam = BattleCam.new()
	_cam.environment = _stage.env
	_cam.subjects = _film_subjects
	add_child(_cam)
	_build_ui()
	_cam.snap()


static func to_world(p: Vector2) -> Vector3:
	return Vector3(-(p.x - 1500.0) * K, 0.0, (p.y - 1000.0) * K)


static func to_map(w: Vector3) -> Vector2:
	return Vector2(1500.0 - w.x / K, w.z / K + 1000.0)


# ================================================================ open / close

## The battle (or, in defence mode, the planning preview) being shown.
func _data() -> Dictionary:
	if mode == "defence":
		return _preview
	return Game.battles.get(key, {})


func _clear() -> void:
	for id in _units:
		if is_instance_valid(_units[id].node):
			_units[id].node.queue_free()
	_units.clear()
	for d in _deaths:
		if is_instance_valid(d):
			d.queue_free()
	_deaths.clear()
	_hits.clear()
	_wings.clear()
	_fx.clear()
	_last_b = {}
	_over_t = 0.0
	_shown = 0.0
	_cam.lock = null
	_cam.film = false
	for p in _pods:
		p.queue_free()
	_pods.clear()
	_sel.clear()
	_markers.clear()
	_follow = -1
	_hover_hp = {}
	_hp_spots.clear()
	_bubble = null
	_bubble_on = false
	for t in _terrain:
		t.node.queue_free()
	_terrain.clear()
	_ion_seen.clear()


func open(k: String) -> void:
	mode = "battle"
	key = k
	_clear()
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	var pid := String(b.get("pid", ""))
	_dress(pid if pid != "" else key, pid if b.planet else "")
	if b.planet:
		if b.units.any(func(u): return u.kind == "shieldgen" and u.hull > 0.0):
			_make_bubble()
	_make_terrain(b.get("terrain", []))
	_hud.open(b)
	if b.get("tutorial", false):
		if _tutorial_key != key or _hud.tips.lesson != String(b.get("lesson", "space")):
			_hud.tips.reset()
			_hud.tips.lesson = String(b.get("lesson", "space"))
		_tutorial_key = key
	else:
		_tutorial_key = ""
		_hud.tips.reset()
	_show()
	_first_view(b)


## The defence planner for one of your worlds.
func open_defence(pid: String) -> void:
	mode = "defence"
	key = pid
	_clear()
	_build_preview()
	_dress(pid, pid)
	_make_terrain(_preview.get("terrain", []))
	_hud.open_plan(String(Game.planets[pid].name))
	_show()
	_plan_view()


## From behind your line, looking out at where they'll come from.
func _plan_view() -> void:
	_cam.home(to_world(Vector2(1500, 1450)))
	_cam.yaw = 180.0
	_cam.dist = 36.0
	_cam.pitch = 38.0
	_cam.snap()


## The sky and the world this battle is fought over.
func _dress(where: String, planet_id: String) -> void:
	_stage.dress(where, planet_id)
	_cam.avoid = SpaceStage.PLANET_AT
	_cam.avoid_r = SpaceStage.PLANET_R if planet_id != "" else 0.0


## Behind your fleet, looking at theirs, far enough back to see everyone.
func _first_view(b: Dictionary) -> void:
	var a := Vector3.ZERO
	var c := Vector3.ZERO
	var mine := []
	var theirs := []
	for u in Game.space.alive(b, Game.REPUBLIC):
		mine.append(to_world(u.pos) + Vector3.UP * _height(u))
		a += mine[-1]
	for u in Game.space.alive(b, "enemy"):
		theirs.append(to_world(u.pos) + Vector3.UP * _height(u))
		c += theirs[-1]
	a /= maxf(1.0, mine.size())
	c /= maxf(1.0, theirs.size())
	if mine.is_empty() or theirs.is_empty():
		_cam.home(a + c)
	else:
		_cam.home(a.lerp(c, 0.42))
		var way := c - a
		if way.length() > 1.0:
			_cam.yaw = rad_to_deg(atan2(way.x, way.z)) + 14.0
	_cam.focus.y = 0.0
	_cam.dist = clampf(maxf(_cam.dist_for(mine), minf(_cam.dist_for(theirs), 58.0)), 22.0, 76.0)
	_cam.snap()


func _show() -> void:
	visible = true
	_ui.visible = true
	get_viewport().msaa_3d = Viewport.MSAA_4X   # thin hulls against black: every edge shows
	_cam.make_current()


func _build_preview() -> void:
	var p: Dictionary = Game.planets[key]
	var plan: Dictionary = Game.defence_plan(key)
	var mine: Array = Game.armies_at(key, Game.REPUBLIC).filter(func(a): return a.get("ship", "") != "" and not Game.in_transit(a))
	var units: Array = Game.space._republic_units(mine, false, plan.get("formation", "line"), plan.get("layout", {}))
	var nb: int = Game.defence_of(key) - mine.filter(func(a): return a.get("ship", "") == "venator").size()
	for k in maxi(0, nb):
		units.append(Game.space._unit(Game.REPUBLIC, "battery", Vector2(700 + k * 400, 1750), {"doctrine": plan.get("battery_doctrine", "nearest"), "name": "Orbital battery"}))
	units.append_array(Game.space._orbital_units(key, Game.REPUBLIC))
	_preview = {"key": "defence_" + key, "pid": key, "kind": "plan", "label": p.name, "units": units, "pods": [],
		"log": [], "last": GS._now(), "started": GS._now(), "planet": true, "terrain": SpaceTerrain.for_world(key)}


func close() -> void:
	visible = false
	_ui.visible = false
	_release_mouse()
	get_viewport().msaa_3d = ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)
	_hud.shut()
	closed.emit()


# ================================================================ ship models

## How high above (or below) the battle plane a ship flies. Only for show:
## the rules, and every order you give, stay on the plane.
func _height(u: Dictionary) -> float:
	if u.kind == "shieldgen":
		return 0.0
	var h := hash("%s %s" % [int(u.id), u.kind])
	var up := float(absi(h) % 1000) / 999.0
	var side := 1.0 if (absi(h) / 1000) % 2 == 0 else -1.0
	match SC.cls_of(u.kind):
		"capital": return side * lerpf(0.5, 1.9, up)
		"medium": return side * lerpf(0.6, 2.4, up)
		"small": return side * lerpf(0.6, 3.0, up)
		"fighter": return side * lerpf(0.4, 2.6, up)
	return side * lerpf(0.2, 1.4, up)


func _make_unit(u: Dictionary) -> Dictionary:
	if SC.is_squadron(u):
		return _make_wing(u)
	if SC.is_cluster(u):
		return _make_static(u)
	var size: float = SC.stats(u.kind).size * SHIP_LEN
	var rig := ShipRig.make(u.kind, size, u.side)
	add_child(rig)
	var high := _height(u)
	rig.position = to_world(u.pos) + Vector3.UP * high
	# Which way she faces to begin with: at the other side.
	var yaw := 0.0 if rig.position.z < 0.0 else PI
	if SC.stats(u.kind).speed <= 0.0:
		yaw = PI   # orbital defences hold the bottom of the map: guns face up it
	if mode == "defence":
		yaw = PI
	rig.rotation.y = yaw
	rig.engines(SC.stats(u.kind).speed > 0.0, 0.2)
	var beam := rig.find_child("beam", true, false) as MeshInstance3D
	if beam:
		# The shield projector's beam runs down to the planet.
		var way := (SpaceStage.PLANET_AT - rig.position).normalized()
		var x := way.cross(Vector3.UP).normalized()
		var long: float = (beam.mesh as CylinderMesh).height
		beam.global_transform = Transform3D(Basis(x, way, x.cross(way)), rig.position + way * long * 0.5)
	var v := {"node": rig, "rig": rig, "model": rig.tilt, "side": u.side, "kind": u.kind, "size": size, "box": rig.box, "high": high,
		"fires": [], "breaches": 0, "hp_fx": {}, "hp_at": {}, "fresh": true, "roll": [-1.0, 1.0].pick_random(), "out": false,
		"vel": Vector3.ZERO, "yaw": yaw, "bank": 0.0, "gun": randf_range(0.0, 1.2), "shield": float(u.get("shield", 0.0)), "heat": 0.0, "jump": -1.0}
	if mode == "battle" and _shown > 0.6 and SC.stats(u.kind).speed > 0.0:
		v.jump = 0.0   # she has only just dropped out of hyperspace
		rig.visible = false
	return v


## A squadron's craft are DogFight's; `node` only marks the middle of them.
func _make_wing(u: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var csize: float = float(SC.stats(u.kind).size) * CRAFT_LEN
	var high := _height(u)
	node.position = to_world(u.pos) + Vector3.UP * high
	var from := node.position
	var launching := false
	var b := _data()
	if u.has("carrier") and _units.has(int(u.carrier)) and _units[int(u.carrier)].has("rig") and float(b.get("last", 0.0)) - float(u.get("launched", -9999.0)) < 90.0:
		var rig: ShipRig = _units[int(u.carrier)].rig
		from = rig.to_world(rig.on_hull(SC.HP.hangar.at[0]))
		launching = true
	var head := Vector3.BACK if node.position.z < 0.0 else Vector3.FORWARD
	if mode == "defence":
		head = Vector3.FORWARD
	var craft := _wings.add(u.kind, u.side, SC.craft_left(u), csize, node.position, head, launching, from)
	return {"node": node, "model": node, "side": u.side, "kind": u.kind, "size": csize * 4.0, "csize": csize, "high": high,
		"box": AABB(-Vector3.ONE * csize * 2.0, Vector3.ONE * csize * 4.0), "fires": [], "breaches": 0, "hp_fx": {}, "hp_at": {},
		"fresh": true, "roll": 1.0, "out": false, "craft": craft, "vel": Vector3.ZERO, "head": head, "anchor": node.position, "heat": 0.0}


## Out of the battle: destroyed, jumped away, or landed.
func _lose(b: Dictionary, u: Dictionary, v: Dictionary) -> void:
	v.out = true
	_sel.erase(u.id)
	if _follow == u.id:
		_follow = -1
		_hud.again()
	var gone: bool = u.get("gone", false)
	if v.has("craft"):
		if gone or u.get("docked", false):
			_wings.leave(v.craft, not u.get("docked", false))
		else:
			for c in v.craft:
				_wings.kill(c)
			v.craft.clear()
			_bang(v.node.position, -14.0)
		return
	if v.has("pieces"):
		for c in v.pieces:
			_fx.pop(c.node.global_position, float(v.csize) * 0.8)
			c.node.visible = false
		v.pieces.clear()
		_bang(v.node.position, -12.0)
		return
	var rig: ShipRig = v.rig
	if gone:
		v.leaving = 0.0   # to hyperspace: see _jump_out
		return
	if rig.size > 2.4 or SC.is_big(u.kind):
		var d := ShipDeath.begin(rig, _fx, _cam, v.vel)
		_deaths.append(d)
		_cam.film_cut(rig, rig.size)
	else:
		_fx.blast(rig.position, rig.size * 0.55, v.vel * 0.5, 0.0, rig.size > 1.6)
		_cam.shake(0.35, rig.position)
		rig.visible = false
		_bang(rig.position, -5.0)


func _bang(at: Vector3, loud: float) -> void:
	Sfx.play("explosion", loud - clampf(_cam.global_position.distance_to(at) * 0.16, 0.0, 9.0))


# ================================================================ every frame

## Is a live battle on screen (not the defence planner)?
func is_open() -> bool:
	return visible and mode == "battle"


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shown += delta
	var b := _data()
	_hud.frame(b, delta)
	# The show runs on the war's clock: it stops when you pause, and hurries a
	# little (not twenty times over) when the war does.
	_rate = 1.0
	if mode == "battle" and not b.is_empty():
		if not Game.clock_running():
			_rate = 0.0
		elif not (b.get("test", false) or b.get("tutorial", false)):
			_rate = clampf(pow(float(GS.SPEEDS[Game.speed]) / 40.0, 0.35), 0.7, 2.0)
	var dt := minf(delta, 0.1) * _rate
	_fx.frame(dt)
	_stage.frame(_cam, dt)
	var over := b.is_empty()
	if over:
		# The battle is off the books the moment its last ship is lost, but
		# she still has to blow up.
		_over_t += delta
		if not _last_b.is_empty():
			_move_units(_last_b, dt)
		_land_hits(_last_b)
		if _over_t > (3.6 if not _deaths.is_empty() else 1.2):
			_show_result()
	else:
		_last_b = b if mode == "battle" else {}
		_move_units(b, dt)
		_land_hits(b)
	_wings.frame(dt)
	for d in _deaths.duplicate():
		if d.done():
			_deaths.erase(d)
		d.frame(dt)
	for t in _terrain:
		t.node.rotation.y += dt * (0.006 if t.kind == "asteroids" else 0.012)
	if not over:
		if _hud.wheel.visible:
			var wu: Dictionary = Game.space.unit_by_id(b, _wheel_uid)
			if wu.is_empty() or wu.hull <= 0.0 or wu.gone:
				_hud.wheel.close()
			else:
				_hud.wheel.center = _screen(wu)
				_hud.wheel.items = _wheel_items(b, wu)
		_sync_pods(b)
		_update_follow(b)
		_update_bubble(b)
		_hud.refresh(b)
	_pan_keys(delta)
	_cam.frame(delta)
	var gm: ShaderMaterial = _grid.material_override
	gm.set_shader_parameter("mid", _cam.focus)
	gm.set_shader_parameter("reach", clampf(_cam.dist * 1.5, 18.0, 70.0))
	_grid.visible = _ui.visible and not _cam.film
	for m in _markers.duplicate():
		m.t += delta
		if m.t > 1.1:
			_markers.erase(m)
	_overlay.queue_redraw()


## Every ship and squadron, one frame.
func _move_units(b: Dictionary, dt: float) -> void:
	_wings.hulls.clear()
	for id in _units:
		var v: Dictionary = _units[id]
		if v.has("rig") and not v.out:
			_wings.hulls.append([v.node.position, float(v.size) * 0.3])
	for u in b.units:
		var alive: bool = u.hull > 0.0 and not u.gone
		if not _units.has(u.id):
			if not alive:
				continue
			_units[u.id] = _make_unit(u)
		var v: Dictionary = _units[u.id]
		if not alive:
			if not v.out:
				_lose(b, u, v)
			if v.has("leaving"):
				_jump_out(v, dt)
			continue
		if v.out:
			continue
		v.heat = maxf(0.0, float(v.heat) - dt * 0.25)
		var tgt: Dictionary = Game.space.unit_by_id(b, u.get("target", -1)) if mode == "battle" else {}
		if not tgt.is_empty() and (not _units.has(tgt.id) or _units[tgt.id].out):
			tgt = {}
		if v.has("craft"):
			_move_wing(b, u, v, tgt, dt)
		elif v.has("pieces"):
			_update_static(u, v, dt, tgt)
		else:
			_move_ship(b, u, v, tgt, dt)
		if u.has("ion_shot") and mode == "battle":
			_ion_fx(b, u, v)


## A smooth chase after a place that jumps along in steps (the rules move
## ships four times a second).
func _ease(v: Dictionary, at: Vector3, goal: Vector3, time: float, dt: float) -> Vector3:
	if dt <= 0.0:
		return at
	var om := 2.0 / time
	var x := om * dt
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := at - goal
	var tmp: Vector3 = ((v.vel as Vector3) + off * om) * dt
	v.vel = ((v.vel as Vector3) - tmp * om) * e
	return goal + (off + tmp) * e


func _move_ship(b: Dictionary, u: Dictionary, v: Dictionary, tgt: Dictionary, dt: float) -> void:
	var rig: ShipRig = v.rig
	var goal := to_world(u.pos) + Vector3.UP * float(v.high)
	if mode == "defence":
		dt = maxf(dt, 0.001)
		rig.position = rig.position.lerp(goal, 1.0 - exp(-dt * 12.0))
		rig.frame(_fx.now, dt)
		return
	if float(v.jump) >= 0.0:
		_jump_in(v, goal, dt)
		rig.frame(_fx.now, dt)
		return
	rig.position = _ease(v, rig.position, goal, 0.55, dt)
	_sync_damage(u, v, dt)
	var vel: Vector3 = v.vel
	if u.get("crippled", false):
		# Adrift: listing over and turning slowly, fires burning, no lights.
		v.high = float(v.high) - dt * 0.012
		rig.engines(false, 0.0)
		if rig.lamps and rig.lamps.off_at == INF:
			rig.lamps.off_at = _fx.now
		rig.tilt.rotation.z = lerpf(rig.tilt.rotation.z, 0.42 * v.roll, 1.0 - exp(-dt * 0.12))
		rig.tilt.rotation.x = lerpf(rig.tilt.rotation.x, 0.16, 1.0 - exp(-dt * 0.08))
		rig.rotation.y += dt * 0.022 * v.roll
		rig.frame(_fx.now, dt)
		return
	var cls := SC.cls_of(u.kind)
	var speed: float = SC.stats(u.kind).speed
	# Which way to point: where she is going, or, in a fight, nearly side on
	# to whoever she is shooting at, so her batteries bear.
	var want := float(v.yaw)
	if speed > 0.0 and Vector2(vel.x, vel.z).length() > 0.22:
		want = atan2(vel.x, vel.z)
	elif not tgt.is_empty():
		var to: Vector3 = _units[tgt.id].node.position - rig.position
		want = atan2(to.x, to.z)
		if speed > 0.0:
			want += v.roll * (0.62 if cls == "capital" else 0.4 if cls == "medium" else 0.15)
	if speed > 0.0 or u.kind == "platform":
		var most := (0.2 if cls == "capital" else 0.34 if cls == "medium" else 0.9 if cls == "small" else 0.3) * dt
		var by := clampf(angle_difference(v.yaw, want) * (1.0 - exp(-dt * 1.1)), -most, most)
		v.yaw = wrapf(float(v.yaw) + by, -PI, PI)
		v.bank = lerpf(float(v.bank), clampf(-by / maxf(dt, 0.0001) * 0.7, -0.3, 0.3), 1.0 - exp(-dt * 1.2)) if dt > 0.0 else v.bank
	rig.rotation.y = v.yaw
	rig.tilt.rotation.z = float(v.bank) + sin(_fx.now * 0.5 + float(u.id)) * 0.012
	rig.tilt.rotation.x = sin(_fx.now * 0.37 + float(u.id) * 2.0) * 0.008
	rig.engines(speed > 0.0 and not (Game.space.hp_total(u, "engines") > 0 and Game.space.hp_down(u, "engines")), clampf(vel.length() / 1.6, 0.0, 1.0))
	if float(u.get("ion_until", 0.0)) > float(b.get("last", 0.0)):
		# Hit by an ion cannon: dead in space, crackling.
		rig.engines(false, 0.0)
		if randf() < dt * 9.0:
			var p := ShipSkin.pick(rig.kind)
			_fx.flash(rig.to_world(rig.on_hull(p[0])), rig.size * randf_range(0.08, 0.2), Color(0.5, 0.75, 1.0), 0.16, 0.9)
	rig.frame(_fx.now, dt)
	if u.get("firing", false) and not tgt.is_empty():
		_fire(b, u, v, tgt, dt)


func _move_wing(_b: Dictionary, u: Dictionary, v: Dictionary, tgt: Dictionary, dt: float) -> void:
	var craft: Array = v.craft
	var left: int = SC.craft_left(u)
	while craft.size() > left and not craft.is_empty():
		_wings.kill(craft.pop_at(randi() % craft.size()))
		_bang(v.node.position, -17.0)
	var high: float = v.high
	var foe := {}
	if not tgt.is_empty():
		var tv: Dictionary = _units[tgt.id]
		high = float(tv.high) + float(v.high) * 0.3
		if u.get("firing", false):
			foe = {"uid": tgt.id, "at": tv.node.position, "size": tv.size, "hot": true}
			if tv.has("craft"):
				foe.craft = tv.craft
			elif tv.has("rig"):
				var rig: ShipRig = tv.rig
				foe.point = func(from: Vector3) -> Vector3: return rig.hit_point(from + Vector3(randfn(0, 2), randfn(1, 2), randfn(0, 2)))[0]
			else:
				var pieces: Array = tv.pieces
				foe.point = func(_from: Vector3) -> Vector3: return pieces.pick_random().node.global_position if not pieces.is_empty() else tv.node.position
			v.heat = minf(1.0, float(v.heat) + dt)
	var goal := to_world(u.pos)
	goal.y = lerpf((v.anchor as Vector3).y, high, 1.0 - exp(-dt * 0.9))
	if mode == "defence":
		v.anchor = goal
	else:
		v.anchor = _ease(v, v.anchor, goal, 0.45, dt)
	var way: Vector3 = v.vel
	way.y *= 0.4
	if way.length() < 0.5 and not tgt.is_empty():
		way = _units[tgt.id].node.position - v.anchor
	if way.length() > 0.1:
		v.head = (v.head as Vector3).slerp(way.normalized(), 1.0 - exp(-dt * 2.5)).normalized()
	_wings.fly(craft, v.anchor, v.head, foe, SC.stats(u.kind).get("bomber", false), BOLT_COL.get(u.side, Color.WHITE), dt)
	v.node.position = DogFight.middle(craft, v.anchor)
	if not foe.is_empty() and dt > 0.0:
		_gun_sound(true)


## Out of hyperspace: a streak that slams to a stop where she belongs.
func _jump_in(v: Dictionary, goal: Vector3, dt: float) -> void:
	var rig: ShipRig = v.rig
	v.jump = float(v.jump) + dt
	var u := clampf((float(v.jump) - 0.25) / 0.5, 0.0, 1.0)
	var fwd := Vector3(sin(v.yaw), 0, cos(v.yaw))
	rig.visible = u > 0.0
	var left := pow(1.0 - u, 3.0)
	rig.position = goal - fwd * left * rig.size * 26.0
	rig.scale = Vector3(1, 1, 1.0 + left * 14.0)
	rig.engines(true, 1.0)
	if u >= 1.0:
		v.jump = -1.0
		v.vel = fwd * 0.8
		rig.scale = Vector3.ONE
		_fx.flash(goal - fwd * rig.size * 0.3, rig.size * 1.8, Color(0.7, 0.85, 1.0), 0.6)
		_bang(goal, -16.0)


func _jump_out(v: Dictionary, dt: float) -> void:
	var rig: ShipRig = v.rig
	if not is_instance_valid(rig) or not rig.visible:
		return
	var was := float(v.leaving)
	v.leaving = was + dt
	var u := clampf((float(v.leaving) - 0.7) / 0.35, 0.0, 1.0)
	var fwd := rig.global_basis.z.normalized()
	rig.engines(true, 2.0)
	rig.frame(_fx.now, dt)
	rig.position += fwd * dt * (0.6 + 420.0 * u * u * u)
	rig.scale = Vector3(1, 1, 1.0 + u * u * 16.0)
	if u >= 1.0:
		rig.visible = false
		_fx.flash(rig.position - fwd * 2.0, rig.size * 1.4, Color(0.7, 0.85, 1.0), 0.45)


## What the film camera can point at.
func _film_subjects() -> Array:
	var out := []
	for id in _units:
		var v: Dictionary = _units[id]
		if v.out or not is_instance_valid(v.node) or (v.has("rig") and not v.rig.visible) or v.has("pieces"):
			continue
		if v.has("craft"):
			var up: Array = v.craft.filter(func(c): return c.state != DogFight.HANGAR)
			if up.is_empty() or float(v.heat) <= 0.0:
				continue
			# Ride with one craft of the squadron.
			var ride := _rider(up.pick_random())
			out.append({"node": ride, "size": v.csize, "foe": v.side != Game.REPUBLIC, "fighter": true, "heat": v.heat, "at": ride.global_position})
		else:
			out.append({"node": v.node, "size": v.size, "foe": v.side != Game.REPUBLIC, "fighter": false, "heat": float(v.heat) + v.fires.size() * 0.2, "at": v.node.global_position})
	return out


## A node that sits on one fighter, for the camera to chase.
func _rider(c) -> Node3D:
	if _ride == null:
		_ride = Node3D.new()
		add_child(_ride)
	_ride_of = c
	_ride.global_transform = Transform3D(c.basis(), c.pos)
	return _ride


func _pan_keys(delta: float) -> void:
	if _ride_of != null and _ride != null:
		_ride.visible = not _ride_of.gone
		_ride.global_transform = Transform3D(_ride_of.basis(), _ride_of.pos)
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var dir := Vector2.ZERO
	dir.y += float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	dir.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var spin := Vector2(float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q)), float(Input.is_key_pressed(KEY_Z)) - float(Input.is_key_pressed(KEY_X)))
	if dir == Vector2.ZERO and spin == Vector2.ZERO:
		return
	_end_film()
	if dir != Vector2.ZERO:
		_cam.pan(dir.normalized(), delta)
	if spin != Vector2.ZERO:
		_cam.turn(Vector2(spin.x, spin.y * 0.8) * delta * 330.0)


func _sync_pods(b: Dictionary) -> void:
	while _pods.size() < b.pods.size():
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		mi.mesh = sm
		mi.material_override = Models.glow(Color(1.0, 0.95, 0.7), 0.95)
		add_child(mi)
		_pods.append(mi)
	while _pods.size() > b.pods.size():
		_pods.pop_back().queue_free()
	for i in b.pods.size():
		_pods[i].position = to_world(b.pods[i].pos) + Vector3(0, 0.1, 0)
		_pods[i].visible = fmod(_time * 2.0 + i, 1.0) < 0.75


# ---------------------------------------------------------------- guns

## A ship's batteries: every so often a volley from guns along the side that
## faces her target, one after another.
func _fire(b: Dictionary, u: Dictionary, v: Dictionary, tgt: Dictionary, dt: float) -> void:
	v.heat = minf(1.0, float(v.heat) + dt * 0.6)
	v.gun = float(v.gun) - dt
	if float(v.gun) > 0.0 or dt <= 0.0:
		return
	var rig: ShipRig = v.rig
	var tv: Dictionary = _units[tgt.id]
	var st: Dictionary = SC.stats(u.kind)
	var cls := SC.cls_of(u.kind)
	var hot: bool = float(u.get("fx", {}).get("broadside", 0.0)) > float(b.get("last", 0.0))
	var many := {"capital": 6, "medium": 4, "station": 4}.get(cls, 2) as int
	var wide := {"capital": 0.085, "medium": 0.065, "station": 0.07}.get(cls, 0.045) as float
	var col: Color = BOLT_COL.get(u.side, Color.WHITE)
	if st.get("ion", false):
		col = Color(0.45, 0.7, 1.0)
	v.gun = randf_range(1.0, 2.1) * (0.55 if hot else 1.0)
	if hot:
		many += 5
		wide *= 1.25
	var at_fighters: bool = tv.has("craft")
	for i in many:
		var wait := i * randf_range(0.05, 0.13)
		var there: Vector3 = tv.node.position
		var from: Array = rig.hit_point(there)
		var muzzle: Vector3 = from[0]
		if at_fighters:
			# Flak: thrown up in front of whichever craft is nearest the gun.
			if tv.craft.is_empty():
				return
			var c = tv.craft.pick_random()
			var spot: Vector3 = c.pos + c.fwd * c.speed * 0.3 + Vector3(randfn(0, 0.4), randfn(0, 0.4), randfn(0, 0.4))
			var lands := _fx.bolt(muzzle, spot, col, wide * 0.6, 0.6, 28.0, wait)
			_fx.flash(spot, 0.45, Color(1.0, 0.75, 0.45), 0.18, 0.7, 0.5, lands - _fx.now)
			_fx.fire(spot, 0.4, 0.6, Vector3.ZERO, lands - _fx.now, 0.0, 0.7)
		else:
			there = _aim_at(tgt, tv, muzzle)
			var lands := _fx.bolt(muzzle, there, col, wide, wide * 13.0, 23.0, wait)
			if tv.has("rig"):
				_hits.append({"at": lands, "uid": tgt.id, "from": muzzle, "aim": tv.rig.to_local(there), "big": cls != "small", "torp": false})
			else:
				_fx.flash(there, 0.35, Color(1.0, 0.75, 0.45), 0.2, 0.8, 0.4, lands - _fx.now)
		_fx.flash(muzzle, wide * 4.5, col.lightened(0.3), 0.14, 0.8, 0.2, wait, v.vel)
	_gun_sound(false, muzzle_dist(rig.position))


func muzzle_dist(at: Vector3) -> float:
	return _cam.global_position.distance_to(at)


## Where a shot from `from` meets her: her shield while it holds, else hull.
func _aim_at(u: Dictionary, v: Dictionary, from: Vector3) -> Vector3:
	if v.has("rig"):
		var rig: ShipRig = v.rig
		var p: Vector3 = rig.hit_point(from)[0]
		return rig.shield_point(from, p) if float(u.get("shield", 0.0)) > 0.0 else p
	if v.has("pieces") and not v.pieces.is_empty():
		return v.pieces.pick_random().node.global_position
	return v.node.position


## Shots that have arrived: a ripple on her shield, or fire on her plating.
func _land_hits(b: Dictionary) -> void:
	if _hits.is_empty():
		return
	var still := []
	for h in _hits:
		if float(h.at) > _fx.now:
			still.append(h)
			continue
		if not _units.has(h.uid):
			continue
		var v: Dictionary = _units[h.uid]
		if v.out or not v.has("rig"):
			continue
		var rig: ShipRig = v.rig
		var u: Dictionary = Game.space.unit_by_id(b, h.uid) if not b.is_empty() else {}
		var at: Vector3 = rig.to_global(h.aim)
		var k := 1.0 if h.big else 0.45
		if float(u.get("shield", 0.0)) > 0.0 and not h.torp:
			rig.shield_hit(at)
			_fx.flash(at, 0.55 * k + 0.1, rig.shield_col(), 0.22, 0.55)
			continue
		_fx.flash(at, 0.6 * k + 0.12, Color(1.0, 0.7, 0.4), 0.2, 0.8)
		if h.torp:
			_fx.pop(at, 0.4, v.vel)
			rig.burn(rig.near(at))
		elif randf() < 0.55 * k + 0.1:
			_fx.fire(at, 0.42 * k + 0.12, randf_range(0.4, 0.8), v.vel)
			if randf() < 0.45:
				rig.burn(rig.near(at))
				_fx.shards(at, 3, 0.05, 1.4, 1.2, v.vel, (at - rig.global_position).normalized())
	_hits = still


## The guns are heard (v0.55, Casper's sounds): a ship's bolt is the slow
## tape pull, a fighter's the blaster bolt. Not every one of them: a fleet
## fires ten a second. The further off, the quieter (v0.60).
func _gun_sound(small: bool, far := 20.0) -> void:
	var now := Time.get_ticks_msec()
	if small:
		if now - _shot_ms > 320 and randf() < 0.3:
			_shot_ms = now
			Sfx.play("blaster_clone", -21.0, 0.12, 1.15)
	elif now - _gun_ms > 560:
		_gun_ms = now
		Sfx.play("turbolaser", -12.0 - clampf(far * 0.14, 0.0, 8.0), 0.1)


# ================================================================ input

## The film camera goes back to being yours on the first key, click or wheel.
func _end_film() -> void:
	if _cam.film:
		_cam.stop_film()
		_ui.visible = true


func _toggle_film() -> void:
	if _cam.film:
		_end_film()
	elif mode == "battle" and not _data().is_empty():
		_hud.close_popup()
		_hud.wheel.close()
		_follow = -1
		_cam.start_film()
		_ui.visible = false


func _release_mouse() -> void:
	if _turning:
		_turning = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(_rmb_from)
	_rmb = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		if event.pressed:
			if _cam.film:
				_end_film()
				if event.button_index == MOUSE_BUTTON_LEFT:
					return
			elif not _ui.visible and event.button_index == MOUSE_BUTTON_LEFT:
				_ui.visible = true   # (hidden with H)
				return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_cam.zoom(maxf(event.factor, 1.0) if event.factor > 0.0 else 1.0, _ground(event.position))
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_cam.zoom(-(maxf(event.factor, 1.0) if event.factor > 0.0 else 1.0))
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_LEFT:
				_hud.close_popup()
				if event.pressed:
					_drag_from = event.position
					_drag_last = event.position
					_dragging = true
					_drag_units = mode == "defence" and _unit_at(event.position, true) != -1 and _sel.has(_unit_at(event.position, true))
				else:
					_dragging = false
					if _drag_units:
						_drag_units = false
						_save_layout()
					elif _pick_move:
						_pick_move = false
						if _drag_from.distance_to(event.position) < 8.0:
							_move_to(event.position)
					else:
						var still: bool = _drag_from.distance_to(event.position) < 8.0
						if still and _double_click(event.position):
							return
						var clicked := _unit_at(event.position, true) if still else -1
						if mode == "battle" and clicked != -1 and _sel.has(clicked) and _sel.size() == 1 and not event.shift_pressed:
							_open_wheel(clicked)
						else:
							_select(_drag_from, event.position, event.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_hud.close_popup()
					_rmb = true
					_rmb_from = event.position
				elif _rmb:
					var turned := _turning
					_release_mouse()
					if not turned:
						_command(event.position)
	elif event is InputEventMouseMotion:
		if _rmb:
			# Held and dragged: look round. The mouse stays put meanwhile, so
			# it never runs into the edge of the screen.
			if not _turning and event.position.distance_to(_rmb_from) > 6.0:
				_turning = true
				_end_film()
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if _turning:
				_cam.turn(event.relative)
			return
		_hover_hp = _hp_at(event.position)
		_hover_uid = _unit_at(event.position, false) if mode == "battle" else -1
		_hover_mine = _unit_at(event.position, true)
		if _panning:
			_follow = -1
			_cam.drag(event.relative)
		elif _dragging and _drag_units:
			var a = _ground(_drag_last)
			var c = _ground(event.position)
			_drag_last = event.position
			if a != null and c != null:
				var d: Vector2 = to_map(c) - to_map(a)
				for id in _sel:
					var u: Dictionary = Game.space.unit_by_id(_preview, id)
					if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
						u.pos = (u.pos + d).clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
	elif event is InputEventMagnifyGesture:
		_cam.zoom(log(event.factor) / log(1.0 / 0.88), _ground(event.position))
	elif event is InputEventPanGesture:
		_cam.turn(event.delta * 9.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _cam.film:
				_end_film()
			elif not _ui.visible:
				_ui.visible = true
			elif _pick_move:
				_pick_move = false
			elif _hud.popup_open():
				_hud.close_popup()
			else:
				close()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			_hud.fire_key(event.keycode - KEY_1)
		elif event.keycode == KEY_TAB:
			_cycle_selection()
		elif event.keycode == KEY_F and mode == "battle":
			_end_film()
			_toggle_follow()
		elif event.keycode == KEY_C:
			_toggle_film()
		elif event.keycode == KEY_H:
			_end_film()
			_ui.visible = not _ui.visible
		elif event.keycode == KEY_HOME:
			_look_from_start()


## Back behind your fleet (Home, or the button by the radar).
func _look_from_start() -> void:
	_follow = -1
	_cam.lock = null
	if mode == "defence":
		_plan_view()
	elif not _data().is_empty():
		_first_view(_data())


## A second click on the same ship: lock the camera on her.
func _double_click(at: Vector2) -> bool:
	var id := _unit_at(at, true)
	if id == -1 and mode == "battle":
		id = _unit_at(at, false)
	var now := Time.get_ticks_msec()
	var twice: bool = id != -1 and id == _click_uid and now - _click_ms < 380
	_click_uid = id
	_click_ms = now
	if twice and mode == "battle":
		_hud.wheel.close()
		_lock_on(id)
		return true
	return false


## Where a ship is on screen (far off it when she is behind you).
func _screen(u: Dictionary) -> Vector2:
	if not _units.has(u.id) or not is_instance_valid(_units[u.id].node):
		return Vector2(-9999, -9999)
	var at: Vector3 = _units[u.id].node.global_position
	return _cam.unproject_position(at) if not _cam.is_position_behind(at) else Vector2(-9999, -9999)


## Roughly how big she is on screen: half her length, in pixels.
func _radius(u: Dictionary) -> float:
	if not _units.has(u.id) or not is_instance_valid(_units[u.id].node):
		return 0.0
	var v: Dictionary = _units[u.id]
	var far := maxf(0.2, _cam.global_position.distance_to(v.node.global_position))
	return float(v.size) * 0.5 / (far * tan(deg_to_rad(_cam.fov) * 0.5)) * get_viewport().get_visible_rect().size.y * 0.5


## World point on the battle plane under a screen position (or null, when you
## are looking past it into space).
func _ground(at: Vector2):
	var from := _cam.project_ray_origin(at)
	var dir := _cam.project_ray_normal(at)
	if absf(dir.y) < 0.0005:
		return null
	var far := -from.y / dir.y
	if far <= 0.0 or far > 420.0:
		return null
	return from + dir * far


func _unit_at(at: Vector2, mine: bool) -> int:
	var b := _data()
	if b.is_empty():
		return -1
	var best := -1
	var bd := 26.0
	var pool: Array = Game.space.alive(b, Game.REPUBLIC if mine else "enemy")
	if not mine and mode == "battle":
		pool.append_array(Game.space.wrecks(b).filter(func(w): return w.side != Game.REPUBLIC))
	for u in pool:
		# Anywhere on a big ship counts, and so does the mark over her.
		var p := _screen(u)
		var rad := _radius(u)
		var d := maxf(0.0, p.distance_to(at) - minf(rad * 0.45, 120.0))
		d = minf(d, (p + Vector2(0, -clampf(rad * 0.42, 5.0, 150.0) - 12.0)).distance_to(at))
		if d < bd:
			bd = d
			best = u.id
	return best


func _select(a: Vector2, c: Vector2, add: bool) -> void:
	var b := _data()
	if b.is_empty():
		return
	if not add:
		_sel.clear()
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	if a.distance_to(c) < 8.0:
		var id := _unit_at(c, true)
		if id != -1:
			if add and _sel.has(id):
				_sel.erase(id)
			else:
				_sel[id] = true
		return
	var r := Rect2(a, c - a).abs()
	for u in mine:
		if r.has_point(_screen(u)) and (SC.stats(u.kind).speed > 0.0 or mode == "defence"):
			_sel[u.id] = true


func _cycle_selection() -> void:
	var b := _data()
	if b.is_empty():
		return
	var mine: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not SC.stats(u.kind).get("fighter", false))
	if mine.is_empty():
		return
	var cur := -1
	for i in mine.size():
		if _sel.has(mine[i].id):
			cur = i
	_sel.clear()
	var u: Dictionary = mine[(cur + 1) % mine.size()]
	_sel[u.id] = true
	_cam.go(to_world(u.pos))


func _command(at: Vector2) -> void:
	var b := _data()
	if b.is_empty() or _sel.is_empty():
		return
	var hit = _ground(at)
	if hit == null and mode == "defence":
		return
	if mode == "defence":
		# Move the selected group so its middle lands where you clicked.
		var mid := Vector2.ZERO
		var n := 0
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(_preview, id)
			if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
				mid += u.pos
				n += 1
		if n == 0:
			return
		mid /= n
		var d: Vector2 = to_map(hit) - mid
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(_preview, id)
			if not u.is_empty() and SC.stats(u.kind).speed > 0.0:
				u.pos = (u.pos + d).clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
		_markers.append({"pos": hit, "t": 0.0, "col": FRIEND, "kind": "move"})
		_save_layout()
		Sfx.play("ui_confirm")
		return
	# A hardpoint marker under the cursor: aim at that system.
	var hp := _hp_at(at)
	if not hp.is_empty() and hp.enemy:
		var hu: Dictionary = Game.space.unit_by_id(b, hp.uid)
		var h: Dictionary = hu.hps[hp.i]
		if h.hp > 0.0:
			_markers.append({"pos": _hp_world(hu, hp.i), "t": 0.0, "col": UITheme.ORANGE, "kind": "attack", "unit": hu.id, "hp": hp.i})
			_order_selected({"type": "focus", "target": hu.id, "hp": hp.i})
			_toast("Aiming at %s's %s." % [hu.name, String(SC.HP[h.k].name).to_lower()])
			return
	# Squadrons: right-click one of your ships to escort it.
	var friend := _unit_at(at, true)
	if friend != -1 and not _sel.has(friend):
		var ward: Dictionary = Game.space.unit_by_id(b, friend)
		var n := 0
		for id in _sel:
			var su: Dictionary = Game.space.unit_by_id(b, id)
			if not su.is_empty() and SC.is_squadron(su):
				su.order = {"type": "escort", "target": friend, "player": true}
				n += 1
		if n > 0:
			_markers.append({"pos": _units[friend].node.position, "t": 0.0, "col": FRIEND, "kind": "attack", "unit": friend})
			_toast("%s escorting %s." % ["Squadron" if n == 1 else "%d squadrons" % n, ward.name])
			Sfx.play("ui_confirm")
			return
	var foe := _unit_at(at, false)
	if foe != -1:
		var fu: Dictionary = Game.space.unit_by_id(b, foe)
		_markers.append({"pos": _units[foe].node.position, "t": 0.0, "col": FOE, "kind": "attack", "unit": foe})
		_order_selected({"type": "focus", "target": fu.id})
		if fu.get("crippled", false):
			_toast("Finishing off %s (no salvage from her after the battle)." % fu.name)
		return
	if hit == null:
		_toast("Point at the grid to send them there.")
		return
	var p := to_map(hit).clamp(Vector2.ZERO, SC.MAP)
	# Keep the group's shape: each ship moves by the same offset.
	var movers: Array = []
	var mid := Vector2.ZERO
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			movers.append(u)
			mid += u.pos
	if movers.is_empty():
		return
	mid /= movers.size()
	for u in movers:
		var off: Vector2 = (u.pos - mid).limit_length(420.0)
		u.order = {"type": "move", "point": (p + off).clamp(Vector2.ZERO, SC.MAP), "player": true}
	_markers.append({"pos": hit, "t": 0.0, "col": FRIEND, "kind": "move"})
	Sfx.play("ui_confirm")


func _order_selected(order: Dictionary) -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			u.order = order.duplicate()
			u.order.player = true   # stands even with AUTO on
	Sfx.play("ui_confirm")


## Lines the selected ships (or the whole fleet) up in a formation, centred on
## where they are now, facing the enemy.
func _apply_formation(f: String) -> void:
	var b := _data()
	if b.is_empty():
		return
	var group: Array = []
	for u in Game.space.alive(b, Game.REPUBLIC):
		if SC.stats(u.kind).speed > 0.0 and not SC.stats(u.kind).get("fighter", false) and (_sel.is_empty() or _sel.has(u.id)):
			group.append(u)
	if group.is_empty():
		return
	group.sort_custom(func(x, y): return SC.stats(x.kind).size > SC.stats(y.kind).size)
	var mid := Vector2.ZERO
	for u in group:
		mid += u.pos
	mid /= group.size()
	var slots := Galaxy.formation_slots(f, group.size())
	var facing_down: bool = mode == "battle" and b.kind != "defence"
	for i in group.size():
		var off: Vector2 = slots[i]
		var spot: Vector2 = mid + (off if facing_down else Vector2(off.x, -off.y))
		spot = spot.clamp(Vector2(60, 60), SC.MAP - Vector2(60, 60))
		if mode == "defence":
			group[i].pos = spot
		else:
			group[i].order = {"type": "move", "point": spot, "player": true}
		_markers.append({"pos": to_world(spot), "t": 0.0, "col": FRIEND, "kind": "move"})
	if mode == "defence":
		Game.defence_plan(key).formation = f
		_save_layout()
	Sfx.play("ui_confirm")


func _save_layout() -> void:
	if mode != "defence":
		return
	var plan: Dictionary = Game.defence_plan(key)
	var lay := {}
	for u in _preview.units:
		if u.has("army_id"):
			lay[str(u.army_id)] = u.pos
	plan.layout = lay
	Game.queue_save()


func _set_doctrine(d: String) -> void:
	var b := _data()
	var any := false
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty():
			continue
		u.doctrine = d
		any = true
		if u.has("army_id"):
			var a: Dictionary = Game.army_by_id(u.army_id)
			if not a.is_empty():
				a.doctrine = d
		elif u.kind == "battery" and mode == "defence":
			Game.defence_plan(key).battery_doctrine = d
			for x in _preview.units:
				if x.kind == "battery":
					x.doctrine = d
	if any:
		Game.queue_save()
		Sfx.play("ui_confirm")
	_hud.again()


# ---- command wheel (Zero Company style): orders + abilities around a ship

func _open_wheel(id: int) -> void:
	var b := _data()
	var u: Dictionary = Game.space.unit_by_id(b, id)
	if u.is_empty() or mode != "battle":
		return
	_hud.close_popup()
	_sel.clear()
	_sel[id] = true
	_wheel_uid = id
	_hud.wheel.open_at(_screen(u), String(u.name), _wheel_items(b, u))
	Sfx.play("ui_click")


func _wheel_items(b: Dictionary, u: Dictionary) -> Array:
	var out := []
	var o: String = u.order.get("type", "attack")
	if SC.is_squadron(u):
		out.append({"id": "move", "icon": "move", "title": "Move", "kind": "Order", "about": "Pick a spot on the map. The squadron flies there and holds, firing at anything in range.", "active": o == "move"})
		out.append({"id": "attack", "icon": "attack", "title": "Engage", "kind": "Order", "about": "Hunt on their own, picking targets by their doctrine.", "active": o == "attack"})
		out.append({"id": "hold", "icon": "hold", "title": "Hold position", "kind": "Order", "about": "Circle here. Still shoots whatever comes into range.", "active": o == "hold"})
		if u.has("carrier"):
			out.append({"id": "escort", "icon": "escort", "title": "Escort the carrier", "kind": "Order", "about": "Stay with their carrier and jump anything that comes near her. Right-click any of your ships to escort that one instead.", "active": o == "escort"})
		out.append({"id": "dock", "icon": "dock", "title": "Return to hangar", "kind": "Order", "about": "Land to repair and rearm. Lost craft are replaced from the carrier's spares for supplies, then the squadron launches again.", "active": o == "dock"})
	elif u.speed > 0.0:
		out.append({"id": "move", "icon": "move", "title": "Move", "kind": "Order", "about": "Pick a spot on the map. The ship flies there and holds, firing at anything in range.", "active": o == "move"})
		out.append({"id": "attack", "icon": "attack", "title": "Engage", "kind": "Order", "about": "Fight on its own, picking targets by its doctrine.", "active": o == "attack"})
		out.append({"id": "hold", "icon": "hold", "title": "Hold position", "kind": "Order", "about": "Stop and hold here. Still shoots whatever comes into range.", "active": o == "hold"})
		if u.get("rescue", false):
			out.append({"id": "pods", "icon": "pods", "title": "Collect pods", "kind": "Order", "about": "Scoop up drifting escape pods before the enemy takes them prisoner.", "active": o == "rescue"})
		out.append({"id": "retreat", "icon": "retreat", "title": "Retreat", "kind": "Order", "about": "Jump out of the battle. The ship survives but leaves the fight for good.", "active": o == "retreat"})
	var doc: Dictionary = Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest)
	out.append({"id": "doctrine", "icon": "coordinate", "title": "Targets: %s" % String(doc.name).to_lower(), "kind": "Tactics", "about": "How she picks targets on her own. Click to change it. Now: %s" % doc.about})
	out.append({"id": "focus", "icon": "select", "title": "Focus camera", "kind": "View", "about": "Centre the camera on this ship."})
	out.append({"id": "follow", "icon": "follow", "title": "Follow", "kind": "View", "about": "Keep the camera on this ship as it moves (F). Pan to stop.", "active": _follow == u.id})
	var lvl: int = int(u.get("rep_level", 0))
	for e in Galaxy.SHIP_ABILITIES.get(u.kind, []):
		var ab: Dictionary = Galaxy.AB[e[0]]
		var locked: bool = int(e[1]) > lvl
		var it := {"id": "ab:" + String(e[0]), "icon": ab.icon, "title": ab.name, "kind": "Ability", "about": ab.about, "ring": 1, "locked": locked}
		if locked:
			it.about += "\nUnlocks when the ship is %s." % Game.REP_NAMES[int(e[1])]
		else:
			var abd := {"id": e[0]}
			abd.merge(ab)
			var wait: float = Game.space.ability_wait(b, u, abd)
			it.ready = wait <= 0.0
			it.wait = wait / float(ab.cd) if wait > 0.0 else 0.0
			it.wait_text = _short_time(wait) if wait > 0.0 else ""
			it.active = float(u.get("fx", {}).get(e[0], 0.0)) > b.last
		out.append(it)
	return out


func _wheel_picked(it: Dictionary) -> void:
	var id := String(it.id)
	if id.begins_with("ab:"):
		_fire_ability(id.substr(3))
		return
	match id:
		"move":
			_pick_move = true
		"attack":
			_order_selected({"type": "attack"})
		"hold":
			_order_selected({"type": "hold"})
		"pods":
			_order_selected({"type": "rescue"})
		"retreat":
			_order_selected({"type": "retreat"})
		"dock":
			_dock_selected()
		"escort":
			_order_selected({"type": "escort"})
		"doctrine":
			_hud.open_doctrines()
		"follow":
			_toggle_follow()
		"focus":
			var u: Dictionary = Game.space.unit_by_id(_data(), _wheel_uid)
			if not u.is_empty():
				_cam.go(to_world(u.pos))


func _move_to(at: Vector2) -> void:
	_command(at)   # same as a right-click: ground = move there, enemy = attack it


func _fire_ability(id: String) -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	var fired := false
	for sid in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, sid)
		if not u.is_empty() and Game.space.use_ability(b, u, id):
			fired = true
	if fired:
		Sfx.play("ui_confirm")
	_hud.again()


# ================================================================ HUD

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	_ui.visible = false
	add_child(_ui)
	var root := Control.new()
	UITheme.fill(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	_ui.add_child(root)
	_overlay = Control.new()
	UITheme.fill(_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)
	_hud = SpaceHud.new(self)
	root.add_child(_hud)
	Sfx.wire_buttons(root)


func _toast(text: String) -> void:
	Game.message.emit(text)


func _short_time(sec: float) -> String:
	if sec >= 3600.0:
		return "%dh%02d" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]
	return "%dm" % maxi(1, int(sec / 60.0))


# ---- the 3D overlay: badges, bars, rings, markers

## A circle on the battle plane, seen through the camera (an ellipse).
func _ring(center: Vector3, radius: float, col: Color, width: float, gaps: bool) -> void:
	var n := 40
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		var w := center + Vector3(cos(a), 0, sin(a)) * radius
		if _cam.is_position_behind(w):
			return
		pts.append(_cam.unproject_position(w))
	if not gaps:
		_overlay.draw_polyline(pts, col, width, true)
		return
	# Four arcs with gaps, like a targeting reticle.
	for q in 4:
		var seg := PackedVector2Array()
		for i in range(q * 10 + 1, q * 10 + 9):
			seg.append(pts[i])
		_overlay.draw_polyline(seg, col, width, true)


func _draw_overlay() -> void:
	var b := _data()
	for m in _markers:
		var f: float = m.t / 1.1
		var pos: Vector3 = m.pos
		if m.has("unit") and _units.has(m.unit):
			pos = _units[m.unit].node.position
			if m.has("hp") and not b.is_empty():
				var mu: Dictionary = Game.space.unit_by_id(b, m.unit)
				if not mu.is_empty():
					pos = _hp_world(mu, m.hp)
		var col: Color = Color(m.col, 1.0 - f)
		if m.kind == "move":
			_ring(pos, lerpf(1.2, 0.25, f), col, 2.0, false)
			_ring(pos, lerpf(0.7, 0.1, f), Color(col, col.a * 0.7), 1.5, false)
			if not _cam.is_position_behind(pos):
				var p := _cam.unproject_position(pos)
				for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					_overlay.draw_line(p + d * (10.0 - 6.0 * f), p + d * (16.0 - 6.0 * f), col, 2.0)
		elif m.has("hp"):
			_ring(pos, lerpf(0.9, 0.25, f), col, 2.5, true)
		else:
			_ring(pos, lerpf(2.2, 1.2, f), col, 2.5, true)
	_hp_spots.clear()
	if b.is_empty():
		return
	_draw_orbit_zone(b)
	_draw_terrain(b)
	# Where your selected ships are going, and who they are shooting at.
	if mode == "battle":
		for id in _sel:
			var u: Dictionary = Game.space.unit_by_id(b, id)
			if u.is_empty() or not _units.has(u.id) or _units[u.id].out:
				continue
			var t: Dictionary = Game.space.unit_by_id(b, u.get("target", -1))
			var at: Vector3 = _units[u.id].node.position
			if u.order.type == "move":
				_line3d(Vector3(at.x, 0, at.z), to_world(u.order.point), Color(OURS, 0.6), true)
				_ring(to_world(u.order.point), 0.35, Color(OURS, 0.7), 1.5, false)
			elif not t.is_empty() and t.hull > 0.0 and _units.has(t.id) and not _units[t.id].out:
				_line3d(at, _units[t.id].node.position, Color(THEIRS, 0.4), true)
	for u in Game.space.alive(b):
		if _units.has(u.id) and not _units[u.id].out:
			_draw_tag(b, u, _units[u.id])
	_draw_wrecks(b)
	_draw_hardpoints(b)
	_draw_hp_tip(b)
	if _dragging and not _drag_units:
		var m := get_viewport().get_mouse_position()
		var r := Rect2(_drag_from, m - _drag_from).abs()
		if r.size.length() > 8.0:
			_overlay.draw_rect(r, Color(FRIEND, 0.1))
			_overlay.draw_rect(r, Color(FRIEND, 0.8), false, 1.0)


## Lines from a ship to where she is going, and down to the battle plane.
func _line3d(a: Vector3, c: Vector3, col: Color, dashed: bool) -> void:
	if _cam.is_position_behind(a) or _cam.is_position_behind(c):
		return
	var p := _cam.unproject_position(a)
	var q := _cam.unproject_position(c)
	if p.length() > 9000.0 or q.length() > 9000.0:
		return
	if dashed:
		_dash(p, q, col)
	else:
		_overlay.draw_line(p, q, col, 1.0, true)


## What floats over one ship: a small mark in her side's colour, her name and
## bars only when they matter (you point at her, she is hurt, or she is the
## flagship), and nothing in the way when you are close enough to just look.
func _draw_tag(b: Dictionary, u: Dictionary, v: Dictionary) -> void:
	var p := _screen(u)
	if p.x < -900.0:
		return
	var f := UITheme.font()
	var mine: bool = u.side == Game.REPUBLIC
	var col := OURS if mine else THEIRS
	var picked := _sel.has(u.id)
	var hover: bool = _hover_uid == u.id or _hover_mine == u.id
	var flag: bool = u.get("flag", false) or u.get("objective", false)
	var wing := SC.is_squadron(u)
	var rad := _radius(u)
	var ringed: bool = _hud.ring.uid() == int(u.id)   # her shield and hull are the arcs round her
	if picked:
		var foot := Vector3(v.node.position.x, 0, v.node.position.z)
		_ring(foot, float(v.size) * 0.58, Color(PICKED, 0.85), 2.0, true)
		_line3d(foot, v.node.position, Color(PICKED, 0.45), false)
	elif hover:
		_line3d(Vector3(v.node.position.x, 0, v.node.position.z), v.node.position, Color(col, 0.35), false)
	# Up close the ship speaks for herself.
	var fade := 1.0 if picked or hover else clampf(1.5 - rad / 170.0, 0.0, 1.0)
	if fade <= 0.02:
		return
	var top := p + Vector2(0, -clampf(rad * 0.42, 5.0, 150.0) - 12.0)
	if ringed:
		top.y = _hud.ring.top() + 3.0
	var sz := 6.0 if wing else 7.0 if not flag else 10.0
	var mark := PackedVector2Array([top + Vector2(0, -sz), top + Vector2(sz, 0), top + Vector2(0, sz), top + Vector2(-sz, 0)])
	if wing:
		mark = PackedVector2Array([top + Vector2(0, -sz), top + Vector2(sz, sz * 0.8), top + Vector2(0, sz * 0.3), top + Vector2(-sz, sz * 0.8)])
	if not ringed:
		_overlay.draw_colored_polygon(mark, Color(PICKED if picked or (flag and not mine) else col, 0.92 * fade))
	if flag and not picked:
		_overlay.draw_arc(top, sz + 4.0, 0, TAU, 28, Color(PICKED, 0.75 * fade), 1.5, true)
	var y := top.y - sz - 6.0
	var hf: float = u.hull / u.max_hull
	var stun: float = float(u.get("ion_until", 0.0)) - float(b.get("last", 0.0))
	# Bars: squadrons and clusters count what is left of them.
	var parts := 0
	var left := 0
	if wing:
		parts = int(u.craft_max)
		left = SC.craft_left(u)
	elif SC.is_cluster(u):
		parts = int(u.pieces_max)
		left = SC.pieces_left(u)
	if parts > 0:
		if (hover or picked or left < parts) and not ringed:
			var pw := 5.0
			var a := Vector2(top.x - parts * pw * 0.5, y - 3.0)
			for i in parts:
				_overlay.draw_rect(Rect2(a + Vector2(i * pw, 0), Vector2(pw - 1.0, 4.0)), Color(col, 0.95 * fade) if i < left else Color(0.3, 0.45, 0.55, 0.4 * fade))
			y -= 8.0
	elif not picked and (hover or hf < 0.985 or (u.max_shield > 0.0 and u.shield < u.max_shield * 0.98)):
		var bw := clampf(rad * 0.7, 30.0, 74.0)
		var a := Vector2(top.x - bw * 0.5, y - 4.0)
		_overlay.draw_rect(Rect2(a, Vector2(bw, 3)), Color(0.03, 0.12, 0.2, 0.75 * fade))
		_overlay.draw_rect(Rect2(a, Vector2(bw * hf, 3)), Color(GOOD if hf > 0.5 else PICKED if hf > 0.25 else THEIRS, 0.95 * fade))
		if u.max_shield > 0.0:
			_overlay.draw_rect(Rect2(a - Vector2(0, 4), Vector2(bw, 2)), Color(0.03, 0.12, 0.2, 0.75 * fade))
			_overlay.draw_rect(Rect2(a - Vector2(0, 4), Vector2(bw * u.shield / u.max_shield, 2)), Color(OURS, 0.95 * fade))
			y -= 4.0
		y -= 8.0
	var lines := []
	if hover or picked or flag or u.kind == "ioncannon":
		lines.append([String(u.name) if mine or not wing else String(SC.stats(u.kind).name), 18 if ringed else 15 if flag or picked else 14, Color(1, 1, 1, 0.95 * fade)])
	if wing and u.has("callsign"):
		lines.append(["\"%s\"" % u.callsign, 12, Color(PICKED, 0.95 * fade)])
	if flag and not mine and (hover or rad > 60.0):
		if u.has("admiral"):
			var adm: Dictionary = Admirals.by_id(u.admiral)
			lines.append(["%s, %s" % [String(adm.name), String(Admirals.TRAITS[adm.trait].name).to_lower()], 12, Color(PICKED, 0.9 * fade)])
		var scr: float = Game.space.screen(b, u)
		if scr > 0.0:
			lines.append(["Escorts soak %d%%" % int(scr * 100), 12, Color(col, 0.95 * fade)])
	if mode == "battle" and stun > 0.0:
		lines.append(["Ion stun %s" % _clock_text(stun), 12, ION_COL])
	if mode == "battle" and u.has("ion_next") and not b.has("routed"):
		var wait: float = maxf(0.0, float(u.ion_next) - float(b.get("last", 0.0)))
		lines.append(["Next shot %s" % _clock_text(wait), 12, ION_COL if wait > 20.0 else PICKED])
	for i in range(lines.size() - 1, -1, -1):
		var l: Array = lines[i]
		_overlay.draw_string_outline(f, Vector2(top.x - 130, y), l[0], HORIZONTAL_ALIGNMENT_CENTER, 260, l[1], 4, Color(0, 0.03, 0.06, 0.7 * fade))
		_overlay.draw_string(f, Vector2(top.x - 130, y), l[0], HORIZONTAL_ALIGNMENT_CENTER, 260, l[1], l[2])
		y -= float(l[1]) + 2.0
	# Beside the mark: a squadron being readied, running effects, and the
	# terrain she is sitting in.
	var x := top.x + sz + 6.0
	var q: Array = u.get("hangar", {}).get("queue", [])
	if mine and not q.is_empty() and float(q[0].left) > 0.0:
		var fr: float = 1.0 - float(q[0].left) / maxf(1.0, float(q[0].prep))
		_overlay.draw_arc(Vector2(x + 5, top.y), 5.0, 0, TAU, 20, Color(PICKED, 0.25 * fade), 2.0, true)
		_overlay.draw_arc(Vector2(x + 5, top.y), 5.0, -PI / 2, -PI / 2 + TAU * fr, 20, Color(PICKED, fade), 2.0, true)
		x += 16.0
	for k in u.get("fx", {}):
		if float(u.fx[k]) > float(b.get("last", 0.0)) and Galaxy.AB.has(k):
			SpaceIcons.draw(_overlay, Galaxy.AB[k].icon, Rect2(Vector2(x, top.y - 6), Vector2(12, 12)), Color(PICKED, fade), 1.0)
			x += 14.0
	if mode == "battle":
		var ufx: Dictionary = u.get("fx", {})
		if u.get("in_rock", false) and SC.is_big(u.kind):
			SpaceIcons.draw(_overlay, "asteroids", Rect2(Vector2(x, top.y - 6), Vector2(12, 12)), Color(SpaceTerrain.KINDS.asteroids.col, (0.5 if ufx.has("rock_safe") else 1.0) * fade), 1.0)
			x += 14.0
		if u.get("in_neb", false):
			SpaceIcons.draw(_overlay, "nebula", Rect2(Vector2(x, top.y - 6), Vector2(12, 12)), Color(SpaceTerrain.KINDS.nebula.col, (0.5 if ufx.has("neb_safe") else 1.0) * fade), 1.0)


func _dash(a: Vector2, c: Vector2, col: Color) -> void:
	var d := c - a
	var n := int(d.length() / 12.0)
	for i in n:
		if i % 2 == 0:
			_overlay.draw_line(a + d * (float(i) / n), a + d * (float(i + 1) / n), col, 1.5)


func _show_result() -> void:
	if _hud.result_open() or mode != "battle":
		return
	_end_film()
	_ui.visible = true
	var won := false
	for u in _units.values():
		if u.side == Game.REPUBLIC and not u.out:
			won = true
	var res: Dictionary = Game.space_results.get(key, {})
	if not res.is_empty():
		won = res.won
	if won and not _hud.result_open():
		Sfx.victory_music()
	_hud.show_result(won, res.get("lines", []))


# ================================================================ v0.22: goals, hardpoints, damage

## The planetary shield bubble around the planet (while its projector lives).
func _make_bubble() -> void:
	if _stage.planet == null:
		return
	_bubble = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = SpaceStage.PLANET_R * 1.035
	sm.height = sm.radius * 2.0
	sm.radial_segments = 128
	sm.rings = 64
	_bubble.mesh = sm
	var sh := Shader.new()
	sh.code = BUBBLE_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("strength", 1.0)
	mat.set_shader_parameter("mid", SpaceStage.PLANET_AT)
	mat.set_shader_parameter("rad", sm.radius)
	_bubble.material_override = mat
	_stage.planet.add_child(_bubble)
	_bubble_on = true


## When the projector goes down the bubble flares and fades away.
func _update_bubble(b: Dictionary) -> void:
	if _bubble == null or not _bubble_on:
		return
	if b.units.any(func(u): return u.kind == "shieldgen" and u.hull > 0.0 and not u.gone):
		return
	_bubble_on = false
	var mat: ShaderMaterial = _bubble.material_override
	var bub := _bubble
	var tw := create_tween()
	tw.tween_method(func(x: float): mat.set_shader_parameter("strength", x), 1.0, 2.2, 0.5)
	tw.tween_method(func(x: float): mat.set_shader_parameter("strength", x), 2.2, 0.0, 2.4)
	tw.tween_callback(func(): if is_instance_valid(bub): bub.hide())


# ---- follow camera

func _toggle_follow() -> void:
	if _follow != -1:
		_follow = -1
		_cam.lock = null
		_hud.again()
		return
	var u: Dictionary = _hud.primary(_data())
	if u.is_empty():
		_toast("Select one of your ships to follow it.")
		return
	_lock_on(u.id)


func _update_follow(b: Dictionary) -> void:
	if _follow == -1:
		return
	var u: Dictionary = Game.space.unit_by_id(b, _follow)
	if u.is_empty() or u.hull <= 0.0 or u.gone or not _units.has(_follow):
		_follow = -1
		_cam.lock = null
		_hud.again()
	elif _cam.lock == null and not _cam.film:
		_follow = -1   # you slid the view away from her
		_hud.again()


## Lock the camera on a ship and circle her (F, or a double click).
func _lock_on(id: int) -> void:
	if not _units.has(id) or _units[id].out:
		return
	_follow = id
	_hud.again()
	_cam.lock_on(_units[id].node, float(_units[id].size))


# ---- fires, breaches and smoke

## A soft round dot for particles.
static func _dot() -> GradientTexture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot_tex = GradientTexture2D.new()
		_dot_tex.gradient = g
		_dot_tex.fill = GradientTexture2D.FILL_RADIAL
		_dot_tex.fill_from = Vector2(0.5, 0.5)
		_dot_tex.fill_to = Vector2(1.0, 0.5)
		_dot_tex.width = 32
		_dot_tex.height = 32
	return _dot_tex


## A random spot on her plating, on the upper side if there is one (ship-local).
func _hull_spot(v: Dictionary) -> Vector3:
	return ShipSkin.pick(v.kind, Vector3.ZERO, 0.0)[0] * float(v.size)


## Where hardpoint i sits on this ship's model (ship-local): the bit of her
## plating nearest to where SpaceCombat.HP puts it.
func _hp_local_pos(u: Dictionary, v: Dictionary, i: int) -> Vector3:
	if not v.hp_at.has(i):
		var at: Vector3 = SC.hp_local(u, i)
		var best := at
		var bd := 9.0
		for p in ShipSkin.points(v.kind):
			var d: float = ((p[0] as Vector3) - at).length_squared() - (p[1] as Vector3).y * 0.004
			if d < bd:
				bd = d
				best = p[0]
		v.hp_at[i] = best * float(v.size)
	return v.hp_at[i]


func _hp_world(u: Dictionary, i: int) -> Vector3:
	if not _units.has(u.id):
		return Vector3.ZERO
	var v: Dictionary = _units[u.id]
	return v.model.global_transform * _hp_local_pos(u, v, i)


## Fires as the hull goes (more the worse it gets), one on every knocked-out
## hardpoint, a glowing breach and a shower of sparks each time the hull drops
## past another quarter, and smoke pouring off crippled ships.
func _sync_damage(u: Dictionary, v: Dictionary, dt: float) -> void:
	if mode != "battle" or not v.has("rig"):
		return
	var rig: ShipRig = v.rig
	var hf: float = u.hull / maxf(1.0, u.max_hull)
	if v.fresh:
		# Opened in the middle of a fight: she wears what she has been through.
		for i in int((1.0 - hf) * 26.0):
			rig.burn(ShipSkin.pick(rig.kind), false)
	var sh := float(u.get("shield", 0.0))
	if float(v.shield) > 0.0 and sh <= 0.0 and not v.fresh:
		rig.shield_down()
	v.shield = sh
	var marks: int = int(hf < 0.75) + int(hf < 0.5) + int(hf < 0.25)
	while v.breaches < marks:
		v.breaches += 1
		_breach(v, _hull_spot(v), not v.fresh)
	var want := 0 if hf > 0.6 else 1 if hf > 0.35 else 2 if hf > 0.15 else 3
	if u.get("crippled", false):
		want = 5
	while v.fires.size() < want:
		v.fires.append(_fire_fx(v, _hull_spot(v), v.fires.size() >= 3))
	while v.fires.size() > want:
		v.fires.pop_back().queue_free()
	var hps: Array = u.get("hps", [])
	for i in hps.size():
		var down: bool = hps[i].hp <= 0.0
		if down and not v.hp_fx.has(i):
			var at := _hp_local_pos(u, v, i)
			v.hp_fx[i] = _fire_fx(v, at, false)
			_breach(v, at, not v.fresh)
		elif not down and v.hp_fx.has(i):
			v.hp_fx[i].queue_free()   # patched up by repair crews
			v.hp_fx.erase(i)
	for p in v.fires + v.hp_fx.values():
		p.speed_scale = _rate
	# A badly hurt ship pops and crackles.
	if hf < 0.4 and dt > 0.0 and randf() < dt * (0.9 if u.get("crippled", false) else 0.5):
		var q := ShipSkin.pick(rig.kind)
		_fx.pop(rig.to_world(rig.on_hull(q[0])), rig.size * randf_range(0.02, 0.05), v.vel)
	v.fresh = false


## A hull breach: a burst of fire and torn plating, and a burn that stays.
func _breach(v: Dictionary, at: Vector3, burst: bool) -> void:
	var rig: ShipRig = v.rig
	var gp: Vector3 = v.model.global_transform * at
	rig.burn(rig.near(gp), burst)
	if burst:
		var out: Vector3 = (gp - rig.global_position).normalized()
		_fx.pop(gp, rig.size * 0.1, v.vel + out * 0.4)
		_fx.shards(gp, 8, rig.size * 0.022, 2.2, 2.4, v.vel, out)


func _fire_fx(v: Dictionary, at: Vector3, smoke: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var sc := clampf(float(v.size) * 0.055, 0.07, 0.3)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * sc * (1.6 if smoke else 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _dot()
	if not smoke:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.amount = 10 if smoke else 14
	p.lifetime = 2.6 if smoke else 0.7
	p.local_coords = false     # smoke trails behind a moving ship
	p.direction = Vector3.UP
	p.spread = 30.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = sc * (0.5 if smoke else 0.8)
	p.initial_velocity_max = sc * (1.2 if smoke else 2.2)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = sc * 0.4
	var curve := Curve.new()
	if smoke:
		curve.add_point(Vector2(0, 0.5))
		curve.add_point(Vector2(1, 2.0))
	else:
		curve.add_point(Vector2(0, 1.0))
		curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	if smoke:
		g.set_color(0, Color(0.3, 0.27, 0.25, 0.0))
		g.set_color(1, Color(0.12, 0.12, 0.12, 0.0))
		g.add_point(0.2, Color(0.32, 0.3, 0.28, 0.55))
	else:
		g.set_color(0, Color(1.0, 0.7, 0.3, 0.85))
		g.set_color(1, Color(0.45, 0.06, 0.02, 0.0))
		g.add_point(0.35, Color(1.0, 0.36, 0.08, 0.7))
	p.color_ramp = g
	p.position = at
	v.model.add_child(p)
	return p


# ---- orbit zone

# ================================================================ terrain and orbital defences (part 4)

## Scenery where the battle's terrain zones are: rock fields and gas clouds.
func _make_terrain(list: Array) -> void:
	for z in list:
		var root := Node3D.new()
		root.position = to_world(z.pos)
		add_child(root)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s %s" % [z.kind, z.pos])
		if z.kind == "asteroids":
			_rocks(root, float(z.r) * K, rng)
		else:
			_gas(root, float(z.r) * K, rng)
		_terrain.append({"node": root, "kind": z.kind})


## A cratered, lumpy rock.
func _rock_mesh(rng: RandomNumberGenerator, segs: int) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = segs
	sm.rings = segs / 2
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var squash := Vector3(rng.randf_range(0.7, 1.2), rng.randf_range(0.5, 0.9), rng.randf_range(0.7, 1.2))
	var lumps := FastNoiseLite.new()
	lumps.seed = rng.randi()
	lumps.frequency = 0.75
	lumps.fractal_octaves = 4
	var pits := []
	for i in 7:
		pits.append([Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0.18, 0.55)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in idx:
		var p: Vector3 = verts[i].normalized()
		# (The bump depends only on where the point is, so the seam stays shut.)
		var bump := 1.0 + 0.5 * lumps.get_noise_3dv(p * 1.6)
		for c in pits:
			var d: float = p.distance_to(c[0]) / float(c[1])
			if d < 1.25:
				bump += float(c[1]) * (0.3 * (d * d - 1.0) if d < 1.0 else 0.16 * (1.25 - d))
		st.add_vertex(p * bump * squash)
	st.generate_normals()
	return st.commit()


func _rocks(root: Node3D, r: float, rng: RandomNumberGenerator) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.albedo_texture = load("res://assets/ground/dark_rock_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/ground/dark_rock_normal.jpg")
	mat.normal_scale = 1.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.45
	var per := int(clampf(r * r * 1.4, 40.0, 130.0))
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _rock_mesh(rng, 26)
		mm.instance_count = per
		for i in per:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * r * 0.97
			# Mostly gravel, a few boulders: a thick drift of them above and
			# below the battle, thinner where the ships fight.
			var big: bool = rng.randf() < 0.13
			var sc: float = rng.randf_range(0.45, 1.15) if big else rng.randf_range(0.06, 0.24)
			var y: float = rng.randfn(0.0, 1.0) * r * (0.24 if big else 0.2) * (1.0 - 0.5 * d / r)
			if big and absf(y) < 2.0:
				y = 2.0 * signf(y) + y * 0.5
			var bas := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * sc)
			mm.set_instance_transform(i, Transform3D(bas, Vector3(cos(a) * d, y, sin(a) * d)))
			var shade := rng.randf_range(0.75, 1.15)
			mm.set_instance_color(i, Color(shade * 1.05, shade, shade * 0.92))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		root.add_child(mi)
	# A haze of dust so the field reads from far out.
	for i in 7:
		var a := TAU * i / 7.0
		_puff(root, Vector3(cos(a), rng.randf_range(-0.2, 0.2), sin(a)) * r * 0.45, r * 1.5, Color(0.75, 0.62, 0.45, 0.035), true)


func _gas(root: Node3D, r: float, rng: RandomNumberGenerator) -> void:
	var cols := [Color(0.5, 0.28, 0.95), Color(0.85, 0.3, 0.75), Color(0.25, 0.45, 0.95)]
	# Painted over what is behind it (so it still reads in front of a bright
	# planet), and as thick as it is wide, so it is a cloud from every side.
	for i in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.75
		var c: Color = cols[i % 3]
		_puff(root, Vector3(cos(a) * d, rng.randfn(0.0, 0.16) * r, sin(a) * d), r * rng.randf_range(0.6, 1.1), Color(c.darkened(0.25), rng.randf_range(0.13, 0.22)), true, false)
	# Bright knots where the gas is thickest.
	for i in 4:
		var a := rng.randf() * TAU
		var d := rng.randf() * r * 0.5
		_puff(root, Vector3(cos(a) * d, rng.randf_range(-0.12, 0.12) * r, sin(a) * d), r * 0.35, Color(0.8, 0.7, 1.0, 0.16), true)


## One soft glowing blob (flat on the battle plane, or always facing the camera).
func _puff(root: Node3D, at: Vector3, size: float, col: Color, face_cam: bool, add := true) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if face_cam:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		q.rotation_degrees.x = -90
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col, 0.0))
	g.gradient = grad
	m.albedo_texture = g
	q.material_override = m
	q.position = at
	root.add_child(q)


## Zone outlines with their names, so you can see where the edges are.
func _draw_terrain(b: Dictionary) -> void:
	var f := UITheme.font()
	for z in b.get("terrain", []):
		var info: Dictionary = SpaceTerrain.KINDS[z.kind]
		var col: Color = info.col
		var pts := _arc3d(to_world(z.pos), float(z.r) * K, 0.0, TAU, Color(col, 0.5), 1.2, 48, true)
		if pts.size() < 4:
			continue
		_overlay.draw_colored_polygon(pts, Color(col, 0.03))
		var top: Vector2 = pts[0]
		for p in pts:
			if p.y < top.y:
				top = p
		# The name is always there; what it does shows when you point at it.
		var spot = _ground(_overlay.get_local_mouse_position())
		var asked: bool = spot != null and SpaceTerrain.inside(z, to_map(spot)) and not _dragging
		var rows := [String(info.name)]
		if asked:
			rows.append_array(Array(String(info.hud).split("  ·  ")).map(func(t): return String(t).substr(0, 1) + String(t).substr(1).to_lower()))
		for i in rows.size():
			var at := top + Vector2(-150, -10.0 - (rows.size() - 1 - i) * 17.0)
			_overlay.draw_string_outline(f, at, rows[i], HORIZONTAL_ALIGNMENT_CENTER, 300, 14, 4, Color(0, 0.03, 0.06, 0.7))
			_overlay.draw_string(f, at, rows[i], HORIZONTAL_ALIGNMENT_CENTER, 300, 14, Color(col, 0.95) if i == 0 else Color(1, 1, 1, 0.85))


## Satellites and mines: ONE unit drawn as several pieces spread round its
## spot. They go out one by one as it takes damage.
func _make_static(u: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var high := _height(u)
	node.position = to_world(u.pos) + Vector3.UP * high
	var n: int = int(u.pieces_max)
	var csize: float = float(SC.stats(u.kind).size) * 2.6
	var spread: float = csize * (1.2 + 0.6 * n)
	var mine: bool = SC.stats(u.kind).get("mine", false)
	var pieces := []
	for i in n:
		var c := ShipRig.make(u.kind, csize, u.side)
		node.add_child(c)
		# Mines in a loose belt across the approach, satellites in a ring.
		var at := Vector3.ZERO
		if mine:
			at = Vector3((float(i) - (n - 1) * 0.5) * spread / n * 1.5, sin(i * 2.4) * csize * 1.1, (0.22 if i % 2 == 0 else -0.22) * spread)
		else:
			var a := TAU * i / n + 0.5
			at = Vector3(cos(a), 0.35 * sin(i * 2.1), sin(a)) * spread * 0.42
		c.position = at
		c.rotation.y = PI
		pieces.append({"node": c, "ph": randf() * TAU, "base": at})
	return {"node": node, "model": node, "side": u.side, "kind": u.kind, "size": spread, "csize": csize, "high": high,
		"box": AABB(-Vector3.ONE * spread * 0.5, Vector3.ONE * spread), "fires": [], "breaches": 0, "hp_fx": {}, "hp_at": {},
		"fresh": true, "roll": 1.0, "out": false, "vel": Vector3.ZERO, "gun": randf(), "heat": 0.0, "pieces": pieces}


func _update_static(u: Dictionary, v: Dictionary, dt: float, tgt: Dictionary) -> void:
	var pieces: Array = v.pieces
	var left: int = SC.pieces_left(u) if mode == "battle" else pieces.size()
	v.node.position = to_world(u.pos) + Vector3.UP * float(v.high)
	while pieces.size() > left and not pieces.is_empty():
		var gone: Dictionary = pieces.pop_at(randi() % pieces.size())
		_fx.pop(gone.node.global_position, float(v.csize) * 0.8)
		_bang(gone.node.global_position, -14.0)
		gone.node.queue_free()
	for c in pieces:
		var n: ShipRig = c.node
		n.position.y = float(c.base.y) + sin(_fx.now * 0.6 + float(c.ph)) * 0.06
		if SC.stats(u.kind).get("mine", false):
			n.rotation.y += dt * 0.25   # mines turn slowly on their axis
		elif not tgt.is_empty():
			var aim: Vector3 = _units[tgt.id].node.position - n.global_position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(aim.x, aim.z), 1.0 - exp(-dt * 1.5))
	if not u.get("firing", false) or tgt.is_empty() or pieces.is_empty() or dt <= 0.0:
		return
	v.gun = float(v.gun) - dt
	if float(v.gun) <= 0.0:
		v.gun = randf_range(0.3, 0.8)
		var from: Vector3 = pieces.pick_random().node.global_position
		var tv: Dictionary = _units[tgt.id]
		var at: Vector3 = _aim_at(tgt, tv, from)
		if tv.has("craft") and not tv.craft.is_empty():
			var c = tv.craft.pick_random()
			at = c.pos + c.fwd * c.speed * 0.25
		var col: Color = ION_COL if SC.stats(u.kind).get("ion", false) else BOLT_COL.get(u.side, Color.WHITE)
		var lands := _fx.bolt(from, at, col, 0.045, 0.6, 24.0)
		_fx.flash(from, 0.25, col, 0.14, 0.8)
		if tv.has("rig"):
			_hits.append({"at": lands, "uid": tgt.id, "from": from, "aim": tv.rig.to_local(at), "big": false, "torp": false})
		_gun_sound(true)


## A planetary ion cannon just fired: one fat bolt up to its target, and
## blue fire crawling over her where it lands.
func _ion_fx(b: Dictionary, u: Dictionary, v: Dictionary) -> void:
	var at: float = float(u.ion_shot.at)
	if float(_ion_seen.get(u.id, -1.0)) == at:
		return
	var first: bool = not _ion_seen.has(u.id)
	_ion_seen[u.id] = at
	if first and float(b.get("last", 0.0)) - at > 8.0:
		return   # an old shot from before you opened the screen
	var t: Dictionary = Game.space.unit_by_id(b, int(u.ion_shot.target))
	if t.is_empty() or not _units.has(t.id):
		return
	var tv: Dictionary = _units[t.id]
	var from: Vector3 = v.node.position + Vector3(0, float(v.size) * 0.3, 0)
	var to: Vector3 = tv.node.position
	var size: float = tv.size
	var lands := _fx.bolt(from, to, Color(0.45, 0.72, 1.0), 0.5, 5.0, 38.0) - _fx.now
	_fx.flash(from, 3.0, Color(0.55, 0.8, 1.0), 0.5, 1.0)
	_fx.flash(to, size * 1.5, Color(0.55, 0.8, 1.0), 0.6, 1.0, 0.6, lands)
	_fx.ring(to, size * 1.3, 1.1, Color(0.5, 0.75, 1.0, 0.8), Vector3.UP, lands)
	for i in 6:
		_fx.fire(to + SpaceFx._rnd(size * 0.35), size * randf_range(0.2, 0.4), randf_range(0.8, 1.5), tv.vel, lands + i * 0.05, 1.0)
	Sfx.play("alert", -8.0)


func _orbit_state(b: Dictionary) -> Dictionary:
	var attacker: String = b.get("goals", {}).get("attacker", "")
	var a_in := false
	var d_in := false
	for u in Game.space.alive(b):
		if not Game.space._holds(u) or not Game.space._in_orbit(u):
			continue
		if Game.space._same(u.side, attacker):
			a_in = true
		else:
			d_in = true
	return {"a_in": a_in, "d_in": d_in}


## An arc on the battle plane (angles in radians), solid or dashed.
func _arc3d(center: Vector3, radius: float, a0: float, a1: float, col: Color, width: float, n: int, dashed: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		var w := center + Vector3(cos(a), 0, sin(a)) * radius
		if _cam.is_position_behind(w):
			return PackedVector2Array()
		pts.append(_cam.unproject_position(w))
	if dashed:
		for i in range(0, n, 2):
			_overlay.draw_line(pts[i], pts[i + 1], col, width, true)
	else:
		_overlay.draw_polyline(pts, col, width, true)
	return pts


func _draw_orbit_zone(b: Dictionary) -> void:
	var goals: Dictionary = b.get("goals", {})
	if not goals.has("orbit") or mode != "battle":
		return
	var st := _orbit_state(b)
	var ours: bool = goals.get("attacker", "") == Game.REPUBLIC
	var center := to_world(SC.ORBIT_POS)
	var r := SC.ORBIT_R * K
	var col := Color(UITheme.LINE, 0.5)
	var state := "empty"
	if st.a_in and st.d_in:
		col = Color(UITheme.GOLD, 0.85)
		state = "contested"
	elif st.a_in:
		col = Color(FRIEND if ours else FOE, 0.9)
		state = "ours" if ours else "theirs"
	elif st.d_in:
		col = Color(FOE if ours else FRIEND, 0.75)
		state = "theirs" if ours else "ours"
	var pts := _arc3d(center, r, 0.0, TAU, col, 1.5, 64, true)
	if pts.size() > 3:
		_overlay.draw_colored_polygon(pts, Color(col, 0.05))
	var frac: float = clampf(float(goals.orbit) / maxf(1.0, float(goals.orbit_need)), 0.0, 1.0)
	if frac > 0.0:
		_arc3d(center, r * 1.02, -PI / 2, -PI / 2 + TAU * frac, Color(FRIEND if ours else FOE, 0.95), 4.0, maxi(4, int(64 * frac)), false)
	var side_pt := center + Vector3(-r, 0, 0)
	if _cam.is_position_behind(side_pt):
		return
	var p := _cam.unproject_position(side_pt) + Vector2(10, 0)
	# (How long it has been held is up in the goals.)
	var f := UITheme.font(600)
	var t := "Orbit: %s" % state
	var plate := Rect2(p + Vector2(0, -12), Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0, 24))
	_overlay.draw_style_box(UITheme.box(Color(0.01, 0.07, 0.13, 0.6), Color(col, 0.7), 7), plate)
	_overlay.draw_string(f, plate.position + Vector2(9, 17), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.95))


## 1:05:09 or 12:30.
func _clock_text(sec: float) -> String:
	var t := int(sec)
	if t >= 3600:
		return "%d:%02d:%02d" % [t / 3600, (t % 3600) / 60, t % 60]
	return "%d:%02d" % [t / 60, t % 60]


# ---- crippled ships

func _draw_wrecks(b: Dictionary) -> void:
	var f := UITheme.font()
	for u in Game.space.wrecks(b):
		var p := _screen(u)
		if p.x < -900.0 or _units[u.id].out:
			continue
		var top := p + Vector2(0, -clampf(_radius(u) * 0.42, 5.0, 150.0) - 14.0)
		var blink := 0.6 + 0.4 * sin(_time * 2.4)
		_overlay.draw_string_outline(f, top + Vector2(-120, 0), "Adrift", HORIZONTAL_ALIGNMENT_CENTER, 240, 14, 4, Color(0, 0.03, 0.06, 0.7))
		_overlay.draw_string(f, top + Vector2(-120, 0), "Adrift", HORIZONTAL_ALIGNMENT_CENTER, 240, 14, Color(PICKED, blink))
		if _hover_uid == u.id or _hover_mine == u.id:
			_overlay.draw_string(f, top + Vector2(-160, -16), String(u.name) + ("" if u.side == Game.REPUBLIC else ". Right-click to finish her"), HORIZONTAL_ALIGNMENT_CENTER, 320, 13, Color(1, 1, 1, 0.9))


# ---- hardpoints

## Which ships show their hardpoint markers: enemy frigates and capitals you
## point at, target or zoom in on (and your own selected ships, close up).
func _show_hps(b: Dictionary, u: Dictionary) -> bool:
	if not SC.is_big(u.kind) or u.get("hps", []).is_empty() or not _units.has(u.id) or u.get("crippled", false):
		return false
	if u.side == Game.REPUBLIC:
		return _sel.has(u.id) and _radius(u) > 90.0
	if _hover_uid == u.id or _hover_hp.get("uid", -2) == u.id:
		return true
	if _radius(u) < 26.0:
		return false
	if u.get("flag", false) and _radius(u) > 70.0:
		return true
	for id in _sel:
		var s: Dictionary = Game.space.unit_by_id(b, id)
		if not s.is_empty() and int(s.order.get("target", -1)) == u.id:
			return true
	return false


## Is any selected ship aiming at hardpoint i of this ship?
func _aimed(b: Dictionary, uid: int, i: int) -> bool:
	for id in _sel:
		var s: Dictionary = Game.space.unit_by_id(b, id)
		if not s.is_empty() and s.order.get("type", "") == "focus" and int(s.order.get("target", -1)) == uid and int(s.order.get("hp", -1)) == i:
			return true
	return false


func _hp_icon(ci: CanvasItem, r: Rect2, h: Dictionary, hot: bool, aimed: bool) -> void:
	var f: float = h.hp / maxf(1.0, h.max)
	var down: bool = h.hp <= 0.0
	var col := UITheme.GREEN if f > 0.6 else Color("ffe2a6") if f > 0.3 else UITheme.ACCENT
	if down:
		col = Color(UITheme.MUTED, 0.45)
	ci.draw_style_box(UITheme.box(UITheme.AMBER_DEEP if aimed else Color(UITheme.PANEL, 0.88), UITheme.GOLD if aimed else Color.WHITE if hot else Color(UITheme.BLUE, 0.55), 5), r)
	SpaceIcons.draw(ci, SC.HP[h.k].icon, r.grow(-3), col, 1.2)
	if down:
		ci.draw_line(r.position + Vector2(5, 5), r.end - Vector2(5, 5), UITheme.ACCENT, 2.0, true)
		ci.draw_line(Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), UITheme.ACCENT, 2.0, true)
	else:
		ci.draw_rect(Rect2(r.position + Vector2(1, r.size.y + 2), Vector2(r.size.x - 2, 3)), Color(0.02, 0.12, 0.2, 0.8))
		ci.draw_rect(Rect2(r.position + Vector2(1, r.size.y + 2), Vector2((r.size.x - 2) * f, 3)), col)


func _draw_hardpoints(b: Dictionary) -> void:
	var screen := get_viewport().get_visible_rect().grow(30.0)
	for u in Game.space.alive(b):
		if not _show_hps(b, u) or _cam.is_position_behind(_units[u.id].node.position):
			continue
		var center := _screen(u)
		var hps: Array = u.hps
		var placed := []
		for i in hps.size():
			var there := _hp_world(u, i)
			if _cam.is_position_behind(there):
				continue
			var p := _cam.unproject_position(there)
			if not screen.has_point(p):
				continue
			# Nudge markers apart when the ship is small on screen.
			for q in placed:
				if p.distance_to(q) < 23.0:
					p += (p - center).normalized() * 12.0 if p.distance_to(center) > 1.0 else Vector2(18, 0)
			placed.append(p)
			var hot: bool = _hover_hp.get("uid", -2) == u.id and _hover_hp.get("i", -2) == i
			var r := Rect2(p - Vector2(10, 10), Vector2(20, 20))
			_overlay.draw_line(center, p, Color(UITheme.LINE, 0.16), 1.0)
			_hp_icon(_overlay, r, hps[i], hot, _aimed(b, u.id, i))
			_hp_spots.append({"uid": u.id, "i": i, "p": p, "enemy": u.side != Game.REPUBLIC})


## The hardpoint marker under a screen position (from the last frame drawn).
func _hp_at(at: Vector2) -> Dictionary:
	var best := {}
	var bd := 13.0
	for s in _hp_spots:
		var d: float = s.p.distance_to(at)
		if d < bd:
			bd = d
			best = s
	return best


func _draw_hp_tip(b: Dictionary) -> void:
	if _hover_hp.is_empty():
		return
	var u: Dictionary = Game.space.unit_by_id(b, _hover_hp.uid)
	if u.is_empty() or _hover_hp.i >= u.get("hps", []).size():
		return
	var h: Dictionary = u.hps[_hover_hp.i]
	var info: Dictionary = SC.HP[h.k]
	var f := UITheme.font()
	var m := get_viewport().get_mouse_position() + Vector2(18, 12)
	var w := 290.0
	var hint := ""
	if h.hp <= 0.0:
		hint = "Knocked out."
	elif _hover_hp.enemy:
		hint = "Right-click to aim at it." if not _sel.is_empty() else "Pick ships, then right-click here to aim at it."
	var about_h: float = f.get_multiline_string_size(String(info.about), HORIZONTAL_ALIGNMENT_LEFT, w - 28, 14, 5).y
	var r := Rect2(m, Vector2(w, 60 + about_h + (22 if hint != "" else 4)))
	r.position = r.position.clamp(Vector2(4, 4), get_viewport().get_visible_rect().size - r.size - Vector2(4, 4))
	_overlay.draw_style_box(UITheme.frame(Color(UITheme.PANEL, 0.96), UITheme.LINE, 0), r)
	var x := r.position.x + 14
	var y := r.position.y
	var fr: float = h.hp / maxf(1.0, h.max)
	_overlay.draw_string(UITheme.font(700), Vector2(x, y + 24), String(info.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UITheme.TEXT)
	_overlay.draw_string(f, Vector2(x, y + 23), "%d%%" % int(ceil(fr * 100)), HORIZONTAL_ALIGNMENT_RIGHT, w - 28, 14, UITheme.MUTED)
	_overlay.draw_rect(Rect2(x, y + 33, w - 28, 5), Color(UITheme.LINE, 0.18))
	_overlay.draw_rect(Rect2(x, y + 33, (w - 28) * fr, 5), UITheme.ACCENT if _hover_hp.enemy else UITheme.GREEN)
	_overlay.draw_multiline_string(f, Vector2(x, y + 56), String(info.about), HORIZONTAL_ALIGNMENT_LEFT, w - 28, 14, 5, UITheme.MUTED)
	if hint != "":
		_overlay.draw_string(f, Vector2(x, r.end.y - 12), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.AMBER_TEXT)


# ================================================================ v0.23: squadrons and the flight deck

## Send the selected squadrons home to repair and rearm.
func _dock_selected() -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	var n := 0
	var nowhere := false
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty() or not SC.is_squadron(u):
			continue
		if Game.space._home_carrier(b, u).is_empty():
			nowhere = true
			continue
		u.order = {"type": "dock", "player": true}
		n += 1
	if n > 0:
		Sfx.play("ui_confirm")
		_toast("%s heading back to the hangar to repair and rearm." % ("Squadron" if n == 1 else "%d squadrons" % n))
	elif nowhere:
		_toast("No flight deck left to land on.")
