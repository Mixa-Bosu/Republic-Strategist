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
const CARD_H := 206.0
const MINIMAP := Vector2(236, 158)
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
var _call_banner: Button     # Hunker's call waiting (part 5)
var _tips: HunkerTips        # Hunker's tips in the space tutorial (Prologue)
var _tutorial_key := ""      # the tutorial battle this view is showing
var _top_panel: PanelContainer   # title and goals, top left (the tips sit beside it)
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
var _title: Label
var _clock: Label
var _strength: Control
var _log: RichTextLabel
var _log_head: Label
var _result: PanelContainer
var _time := 0.0
var _last_sig := ""

# Bottom-left unit card
var _card: PanelContainer
var _card_vp: SubViewport
var _card_spin: Node3D
var _card_kind := ""
var _card_name: Label
var _card_class: Label
var _card_bars: Control
var _card_status: Label
var _cmd_row: HBoxContainer
var _ab_panel: PanelContainer
var _ab_row: HBoxContainer
var _ab_title: Label
var _ab_buttons := []      # [{btn, id}]
var _strip: HBoxContainer
var _strip_sig := ""
var _minimap: Control
var _auto_btn: IconButton
var _popup: PanelContainer
var _hint: Label
var _clock_box: CenterContainer   ## the war's clock, over the ship strip (v0.50)
var _wheel: CommandWheel
var _wheel_uid := -1
var _pick_move := false     # the wheel's MOVE: next left click sets the destination
var _def_panel: PanelContainer
var _def_box: VBoxContainer
var _log_panel: PanelContainer
var _comm: PanelContainer      # who's talking on the comm, in a box (v0.54: no log, but the lines stay)
var _comm_pic: Control
var _comm_who: Label
var _comm_text: Label
var _comm_line: Speech       # who is on the comm now: types it, stops for breath, hums (v0.56)
var _comm_t := 0.0
var _comm_last := ""
var _speech := RegEx.create_from_string("([A-Z][A-Za-z.' -]{1,40}?): \"([^\"]+)\"")
var _tier_lbl: Label
var _goals: Control          # objectives (custom drawn, rows clickable)
var _goal_rows := []         # [{rect, kind}] for clicks
var _follow := -1            # unit id the camera follows (-1: none)
var _hp_spots := []          # hardpoint markers drawn this frame: [{uid, i, p}]
var _hover_hp := {}          # the hardpoint under the mouse: {uid, i}
var _hover_uid := -1         # the enemy ship under the mouse
var _hover_mine := -1        # ... and yours
var _ride: Node3D            # sits on the fighter the film camera chases
var _ride_of = null
var _bubble: MeshInstance3D  # the planetary shield around the planet
var _bubble_on := false
var _speed_btn: Button       # test battles only: run the fight faster
# Flight deck (v0.23)
var _hangar: PanelContainer
var _hangar_title: Label
var _hangar_types: HBoxContainer
var _hangar_sig := ""
var _hangar_btns := []       # [{btn, kind}]
var _deck: Control           # the bays, custom drawn and clickable
var _deck_slots := []        # [{rect, type, i / uid}]
var _budget_btn: Button
var _prize_btn: Button       # part 6: "take prizes" standing order
const HANGAR_H := 168.0
const ION_COL := Color(0.62, 0.85, 1.0)
var _terrain := []           # scenery for the battle's terrain zones: [{node, kind}]
var _ion_seen := {}          # ion cannon unit id -> time of the last shot we drew
const TEST_SPEEDS := [1.0, 10.0, 60.0, 300.0]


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
	_strip_sig = ""
	_last_sig = ""
	_hangar_sig = ""
	_close_popup()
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
	_comm_last = ""
	_comm_t = 0.0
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
	_title.text = ("SPACE BATTLE · %s" % b.label).to_upper()
	var tier: String = b.get("tier", "")
	_tier_lbl.visible = tier != ""
	if tier != "":
		var ti: Dictionary = DefenceTiers.info(tier)
		_tier_lbl.text = "%s  ·  %s" % [String(ti.name).to_upper(), ti.length]
		_tier_lbl.add_theme_color_override("font_color", ti.col)
		_tier_lbl.tooltip_text = String(ti.about)
	_goals.visible = true
	_speed_btn.visible = b.get("test", false) or b.get("tutorial", false)
	_speed_btn.text = "SPEED %dX" % int(b.get("speed", 1.0))
	if b.get("tutorial", false):
		if _tutorial_key != key or _tips.lesson != String(b.get("lesson", "space")):
			_tips.reset()
			_tips.lesson = String(b.get("lesson", "space"))
		_tutorial_key = key
	else:
		_tutorial_key = ""
		_tips.reset()
	_auto_btn.active = b.get("auto", true)
	_auto_btn.visible = true
	_prize_btn.visible = true
	_show_prize_btn()
	_def_panel.visible = false
	# No battle log any more (v0.53, Casper): the ships and the call-outs tell it.
	_log_panel.visible = false
	_result.hide()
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
	_title.text = ("DEFENCE PLAN · %s" % Game.planets[pid].name).to_upper()
	_tier_lbl.visible = false
	_goals.visible = false
	_speed_btn.visible = false
	_auto_btn.visible = false
	_prize_btn.visible = false
	_def_panel.visible = true
	_log_panel.visible = false
	_log_head.text = "DEFENCE PLAN"
	_result.hide()
	_rebuild_def_panel()
	_show()
	_cam.home(to_world(Vector2(1500, 1450)))
	_cam.yaw = 180.0   # from behind your line, looking out at where they'll come from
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
	_comm_t = 0.0
	if _comm_line != null:
		_comm_line.stop()
	_close_popup()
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
		_last_sig = ""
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


## Hunker's call (part 5): a gold banner under the strength bars while he
## waits for an answer, with the time left. Click it to open the call.
## Hunker talks you through the space tutorial (Prologue).
func _update_tips(b: Dictionary) -> void:
	if _tutorial_key == "" or _tutorial_key != key or mode != "battle":
		_tips.visible = false
		return
	if b.is_empty():
		var res: Dictionary = Game.space_results.get(key, {})
		if res.get("won", true):
			_tips.step({"over": true})
			_place_tips()
		else:
			_tips.visible = false
		return
	var crippled := false
	for u in b.units:
		if u.side != Game.REPUBLIC and u.get("crippled", false):
			crippled = true
	_tips.step({"sel": not _sel.is_empty() or _wheel.visible, "deck": _hangar != null and _hangar.visible,
		"prize": Game.eco.get("prize_fire", false), "crippled": crippled})
	_place_tips()


## Between the goals and the battle log when the window is wide enough, under
## the goals when it isn't (so he never covers either).
func _place_tips() -> void:
	if not _tips.visible:
		return
	var left := _top_panel.position.x + _top_panel.size.x + 10.0
	var right := _log_panel.position.x - 10.0 if _log_panel.visible else get_viewport().get_visible_rect().size.x - 12.0
	if right - left >= 420.0:
		_tips.place(Vector2(left, 92), minf(right - left, 640.0))
	else:
		_tips.place(Vector2(_top_panel.position.x, _top_panel.position.y + _top_panel.size.y + 8.0), maxf(_top_panel.size.x, 440.0))


func _update_call_banner(b: Dictionary) -> void:
	if _call_banner == null:
		return
	var on: bool = mode == "battle" and b.has("call")
	_call_banner.visible = on
	if on:
		var left: float = maxf(0.0, float(b.call.until) - float(b.last))
		_call_banner.text = "◉ HUNKER NEEDS A CALL  ·  %d:%02d  ·  CLICK TO ANSWER" % [int(left) / 60, int(left) % 60]
		_call_banner.modulate.a = 0.75 + 0.25 * sin(_time * 5.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shown += delta
	var b := _data()
	_update_call_banner(b)
	_update_tips(b)
	_update_comm(b, delta)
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
		if _wheel.visible:
			var wu: Dictionary = Game.space.unit_by_id(b, _wheel_uid)
			if wu.is_empty() or wu.hull <= 0.0 or wu.gone:
				_wheel.close()
			else:
				_wheel.center = _screen(wu)
				_wheel.items = _wheel_items(b, wu)
		_sync_pods(b)
		_update_follow(b)
		_update_bubble(b)
		_update_hud(b)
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
	if over:
		return
	_minimap.queue_redraw()
	_strength.queue_redraw()
	_card_bars.queue_redraw()
	if _card_spin:
		_card_spin.rotation.y += delta * 0.35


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
		_close_popup()
		_wheel.close()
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
				_close_popup()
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
					_close_popup()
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
			elif _popup and _popup.visible:
				_close_popup()
			else:
				close()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var i: int = event.keycode - KEY_1
			if i < _ab_buttons.size():
				_fire_ability(_ab_buttons[i].id)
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
			_follow = -1
			if mode == "battle" and not _data().is_empty():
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
		_wheel.close()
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
	_last_sig = ""


# ---- command wheel (Zero Company style): orders + abilities around a ship

func _open_wheel(id: int) -> void:
	var b := _data()
	var u: Dictionary = Game.space.unit_by_id(b, id)
	if u.is_empty() or mode != "battle":
		return
	_close_popup()
	_sel.clear()
	_sel[id] = true
	_wheel_uid = id
	_wheel.open_at(_screen(u), String(u.name), _wheel_items(b, u))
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
	out.append({"id": "doctrine", "icon": doc.icon, "title": "Doctrine: %s" % doc.name, "kind": "Tactics", "about": "How this ship picks targets on its own. Click to change. Now: %s" % doc.about})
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
			_open_doctrines(_card)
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
	_last_sig = ""


# ================================================================ HUD

func _panel_style(border := Color(UITheme.LINE, 0.55), pad := 10) -> StyleBoxFlat:
	var s := UITheme.frame(Color(0.012, 0.03, 0.06, 0.88), border, pad)
	return s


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

	# ---- top middle: Hunker's call, while one waits (part 5)
	_call_banner = UITheme.button("", func(): call_requested.emit(key))
	_call_banner.anchor_left = 0.5
	_call_banner.anchor_right = 0.5
	_call_banner.offset_left = -176
	_call_banner.offset_right = 284
	_call_banner.offset_top = 78
	_call_banner.offset_bottom = 116
	_call_banner.add_theme_color_override("font_color", UITheme.GOLD)
	_call_banner.add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.16), 8))
	_call_banner.visible = false
	root.add_child(_call_banner)
	# ---- top left: where and how long
	var top := PanelContainer.new()
	_top_panel = top
	top.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.7), 12))
	top.position = Vector2(12, 10)
	top.custom_minimum_size = Vector2(440, 0)
	root.add_child(top)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 0)
	top.add_child(tcol)
	_title = UITheme.label("", 22, UITheme.ORANGE)
	_title.clip_text = true
	_title.custom_minimum_size.x = 410
	tcol.add_child(_title)
	_tier_lbl = UITheme.label("", 13, UITheme.GOLD)
	_tier_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	tcol.add_child(_tier_lbl)
	_clock = UITheme.label("", 13, UITheme.MUTED, true)
	_clock.custom_minimum_size.x = 410
	tcol.add_child(_clock)
	# Objectives (v0.22): any one of them wins the space stage.
	_goals = Control.new()
	_goals.custom_minimum_size = Vector2(410, 60)
	_goals.mouse_filter = Control.MOUSE_FILTER_STOP
	_goals.draw.connect(_draw_goals)
	_goals.gui_input.connect(_goals_input)
	tcol.add_child(_goals)

	# ---- top centre: strength of each side
	_strength = Control.new()
	_strength.anchor_left = 0.5
	_strength.anchor_right = 0.5
	_strength.offset_left = -150
	_strength.offset_right = 150
	_strength.offset_top = 18
	_strength.offset_bottom = 66
	_strength.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strength.draw.connect(_draw_strength)
	root.add_child(_strength)
	# The war's clock (v0.48): the battle only moves while it runs. Space
	# pauses here too. v0.50: down above the ship strip, centred between the
	# ship card and the minimap (at the top it covered the goals, Hunker's
	# tips and his call banner).
	_clock_box = CenterContainer.new()
	_clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_box.anchor_right = 1
	_clock_box.anchor_top = 1
	_clock_box.anchor_bottom = 1
	_clock_box.offset_left = 12 + 470 + 10
	_clock_box.offset_right = -12 - MINIMAP.x - 10
	_place_clock(false)
	root.add_child(_clock_box)
	_clock_box.add_child(TimeControls.new())

	# ---- top right: back + auto
	var tr := HBoxContainer.new()
	tr.anchor_left = 1
	tr.anchor_right = 1
	tr.offset_left = -480
	tr.offset_right = -12
	tr.offset_top = 10
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)
	_speed_btn = UITheme.button("SPEED 1X", func():
		var b: Dictionary = Game.battles.get(key, {})
		if b.is_empty():
			return
		# The next step up from where it is (the tutorial's own speed can
		# sit between two steps), round to the slowest after the fastest.
		var cur := float(b.get("speed", 1.0))
		var nxt: float = TEST_SPEEDS[0]
		for sp in TEST_SPEEDS:
			if sp > cur + 0.5:
				nxt = sp
				break
		b.speed = nxt
		b.speed_set = true   # yours now: the tutorial stops adjusting it
		_speed_btn.text = "SPEED %dX" % int(b.speed))
	_speed_btn.custom_minimum_size.y = 46
	_speed_btn.tooltip_text = "Test battles and the space tutorial only: run this fight faster than the war clock (1x, 10x, 60x, 300x)."
	_speed_btn.visible = false
	tr.add_child(_speed_btn)
	_prize_btn = UITheme.button("PRIZES: OFF", func():
		Game.eco.prize_fire = not Game.eco.get("prize_fire", false)
		_show_prize_btn()
		_toast("Take prizes: gunners will cripple their frigates and capital ships so you can board them. Finishing each one takes longer." if Game.eco.prize_fire else "Shoot to kill: about 4 in 10 of their big ships still end up adrift."))
	_prize_btn.custom_minimum_size.y = 46
	_prize_btn.tooltip_text = "Standing order for every battle, also while you're away.\nON: your ships shoot to cripple the droid navy's frigates and capital ships. Nine in ten are left adrift to be boarded after a win, but below 30% hull your guns do 30% less damage to them.\nOFF: shoot to kill. About four in ten still end up adrift."
	tr.add_child(_prize_btn)
	_auto_btn = IconButton.new("auto", "AUTO on: a commander moves your ships, picks targets and hardpoints and fires abilities. Your own orders still stand.\nAUTO off: hands-on. You move them and pick targets; ships still shoot whatever is in range.\n(Offline, the commander always takes over.)", 46)
	_auto_btn.caption = "AUTO"
	_auto_btn.pressed.connect(func():
		var b: Dictionary = Game.battles.get(key, {})
		if not b.is_empty():
			b.auto = not b.get("auto", true)
			_auto_btn.active = b.auto
			_toast("AUTO: the commander runs the fleet. Your orders still stand." if b.auto else "Hands-on: movements, targets and abilities are yours."))
	tr.add_child(_auto_btn)
	var back := UITheme.button("◀ Holotable", close)
	back.custom_minimum_size.y = 46
	tr.add_child(back)

	# ---- right: battle log
	var logbg := PanelContainer.new()
	logbg.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.35), 10))
	logbg.anchor_left = 1
	logbg.anchor_right = 1
	logbg.offset_left = -340
	logbg.offset_right = -12
	logbg.offset_top = 66
	logbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logbg)
	var logp := VBoxContainer.new()
	logp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logbg.add_child(logp)
	_log_panel = logbg
	# The comm box where the log was: the crew's and the enemy's lines.
	_comm = PanelContainer.new()
	_comm.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.03, 0.05, 0.94), Color("4f9ae8"), 8, 12))
	_comm.anchor_left = 1
	_comm.anchor_right = 1
	_comm.offset_left = -420
	_comm.offset_right = -12
	_comm.offset_top = 66
	_comm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comm.visible = false
	root.add_child(_comm)
	var comm_row := HBoxContainer.new()
	comm_row.add_theme_constant_override("separation", 10)
	_comm.add_child(comm_row)
	_comm_pic = Control.new()
	_comm_pic.custom_minimum_size = Vector2(72, 72)
	comm_row.add_child(_comm_pic)
	var ccol := VBoxContainer.new()
	ccol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comm_row.add_child(ccol)
	_comm_who = UITheme.label("", 12, Color("4f9ae8"))
	_comm_who.add_theme_font_override("font", UITheme.kfont())
	ccol.add_child(_comm_who)
	_comm_text = UITheme.label("", 15, UITheme.TEXT, true)
	_comm_text.custom_minimum_size.x = 300
	ccol.add_child(_comm_text)
	# Hunker's tips go in last so they draw over the panels around them.
	_tips = HunkerTips.new()
	root.add_child(_tips)
	_log_head = UITheme.label("BATTLE LOG", 15, UITheme.ORANGE)
	logp.add_child(_log_head)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.ORANGE, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	logp.add_child(rule)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.fit_content = true
	_log.scroll_active = false
	_log.custom_minimum_size.x = 306
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 13)
	logp.add_child(_log)

	# ---- right: defence planner panel (defence mode only)
	_def_panel = PanelContainer.new()
	_def_panel.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.6), 12))
	_def_panel.anchor_left = 1
	_def_panel.anchor_right = 1
	_def_panel.offset_left = -330
	_def_panel.offset_right = -12
	_def_panel.offset_top = 66
	_def_panel.anchor_bottom = 1
	_def_panel.offset_bottom = -12 - MINIMAP.y - 20
	_def_panel.visible = false
	root.add_child(_def_panel)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_def_panel.add_child(dscroll)
	_def_box = VBoxContainer.new()
	_def_box.add_theme_constant_override("separation", 8)
	_def_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_def_box)

	# ---- bottom left: abilities bar above the unit card
	_ab_panel = PanelContainer.new()
	_ab_panel.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.5), 8))
	_ab_panel.anchor_top = 1
	_ab_panel.anchor_bottom = 1
	_ab_panel.offset_left = 12
	_ab_panel.offset_top = -12 - CARD_H - 8 - 96
	_ab_panel.offset_bottom = -12 - CARD_H - 8
	root.add_child(_ab_panel)
	var abcol := VBoxContainer.new()
	abcol.add_theme_constant_override("separation", 4)
	_ab_panel.add_child(abcol)
	_ab_title = UITheme.label("ABILITIES", 12, UITheme.ORANGE)
	abcol.add_child(_ab_title)
	_ab_row = HBoxContainer.new()
	_ab_row.add_theme_constant_override("separation", 6)
	abcol.add_child(_ab_row)

	# ---- flight deck (v0.23): right of the unit card, above the fleet strip.
	# Shown when one of your carriers is selected.
	_hangar = PanelContainer.new()
	_hangar.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.GOLD, 0.6), 8))
	_hangar.anchor_top = 1
	_hangar.anchor_bottom = 1
	_hangar.offset_left = 12 + 470 + 10
	_hangar.offset_right = 12 + 470 + 10 + 448
	_hangar.offset_top = -12 - 92 - 28 - HANGAR_H
	_hangar.offset_bottom = -12 - 92 - 28
	_hangar.visible = false
	root.add_child(_hangar)
	var hcol := VBoxContainer.new()
	hcol.add_theme_constant_override("separation", 4)
	_hangar.add_child(hcol)
	var hhead := HBoxContainer.new()
	hcol.add_child(hhead)
	_hangar_title = UITheme.label("FLIGHT DECK", 13, UITheme.GOLD)
	_hangar_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hangar_title.clip_text = true
	hhead.add_child(_hangar_title)
	_budget_btn = UITheme.button("AUTO: 30 SUP", func():
		var i := SC.AUTO_BUDGETS.find(Game.space.auto_budget())
		Game.eco.sq_budget = SC.AUTO_BUDGETS[(i + 1) % SC.AUTO_BUDGETS.size()]
		Game.queue_save()
		_toast("AUTO may spend up to %d supplies on squadrons in a battle." % Game.space.auto_budget()))
	_budget_btn.add_theme_font_size_override("font_size", 11)
	_budget_btn.custom_minimum_size = Vector2(112, 22)
	_budget_btn.tooltip_text = "How many supplies AUTO (and your captains while you're away) may spend on squadrons and replacement craft in one battle. Click to change: 0, 30, 60 or 120. What you order by hand is up to you."
	hhead.add_child(_budget_btn)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	hcol.add_child(hrow)
	_hangar_types = HBoxContainer.new()
	_hangar_types.add_theme_constant_override("separation", 6)
	hrow.add_child(_hangar_types)
	var hhelp := UITheme.label("Pick a squadron to ready. It costs supplies, takes the deck crews a while, then launches as one group you command.", 10, UITheme.MUTED, true)
	hhelp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhelp.custom_minimum_size.x = 120
	hrow.add_child(hhelp)
	_deck = Control.new()
	_deck.custom_minimum_size = Vector2(430, 46)
	_deck.mouse_filter = Control.MOUSE_FILTER_STOP
	_deck.draw.connect(_draw_deck)
	_deck.gui_input.connect(_deck_input)
	hcol.add_child(_deck)
	hcol.add_child(UITheme.label("Bays · click: select it, or launch the one on deck · right-click: call it back / stand it down", 10, Color(UITheme.MUTED, 0.8)))

	# ---- bottom left: the unit card (3D model, name, bars, orders)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.65), 8))
	_card.anchor_top = 1
	_card.anchor_bottom = 1
	_card.offset_left = 12
	_card.offset_right = 12 + 470
	_card.offset_top = -12 - CARD_H
	_card.offset_bottom = -12
	root.add_child(_card)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	_card.add_child(crow)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(176, 176)
	svc.stretch = true
	crow.add_child(svc)
	_card_vp = SubViewport.new()
	_card_vp.size = Vector2i(176, 176)
	_card_vp.own_world_3d = true
	_card_vp.transparent_bg = true
	svc.add_child(_card_vp)
	var ccam := Camera3D.new()
	ccam.position = Vector3(0, 1.3, 2.9)
	ccam.fov = 38
	_card_vp.add_child(ccam)
	ccam.look_at(Vector3.ZERO)
	var csun := DirectionalLight3D.new()
	csun.rotation_degrees = Vector3(-40, 30, 0)
	csun.light_energy = 1.5
	_card_vp.add_child(csun)
	var cfill := DirectionalLight3D.new()
	cfill.rotation_degrees = Vector3(-15, 200, 0)
	cfill.light_energy = 0.5
	cfill.light_color = Color(0.5, 0.7, 1.0)
	_card_vp.add_child(cfill)
	var grid := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.25
	disc.bottom_radius = 1.25
	disc.height = 0.01
	grid.mesh = disc
	grid.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.12)
	grid.position.y = -0.55
	_card_vp.add_child(grid)
	_card_spin = Node3D.new()
	_card_vp.add_child(_card_spin)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(info)
	_card_name = UITheme.label("", 19, UITheme.TEXT)
	_card_name.clip_text = true
	_card_name.custom_minimum_size.x = 260
	info.add_child(_card_name)
	_card_class = UITheme.label("", 12, UITheme.GOLD, true)
	_card_class.custom_minimum_size.x = 260
	info.add_child(_card_class)
	_card_bars = Control.new()
	_card_bars.custom_minimum_size = Vector2(260, 56)
	_card_bars.draw.connect(_draw_card_bars)
	info.add_child(_card_bars)
	_card_status = UITheme.label("", 12, UITheme.MUTED, true)
	_card_status.custom_minimum_size = Vector2(260, 28)
	info.add_child(_card_status)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(gap)
	_cmd_row = HBoxContainer.new()
	_cmd_row.add_theme_constant_override("separation", 5)
	info.add_child(_cmd_row)

	# ---- bottom centre: your ships, one card each
	var stripp := PanelContainer.new()
	stripp.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.LINE, 0.4), 6))
	stripp.anchor_top = 1
	stripp.anchor_bottom = 1
	stripp.anchor_right = 1
	stripp.offset_left = 12 + 470 + 10
	stripp.offset_right = -12 - MINIMAP.x - 10
	stripp.offset_top = -12 - 92
	stripp.offset_bottom = -12
	root.add_child(stripp)
	var sscroll := ScrollContainer.new()
	sscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stripp.add_child(sscroll)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 6)
	sscroll.add_child(_strip)

	# ---- bottom right: minimap
	var mmp := PanelContainer.new()
	mmp.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.55), 4))
	mmp.anchor_left = 1
	mmp.anchor_right = 1
	mmp.anchor_top = 1
	mmp.anchor_bottom = 1
	mmp.offset_left = -12 - MINIMAP.x - 8
	mmp.offset_right = -12
	mmp.offset_top = -12 - MINIMAP.y - 8
	mmp.offset_bottom = -12
	root.add_child(mmp)
	_minimap = Control.new()
	_minimap.custom_minimum_size = MINIMAP
	_minimap.draw.connect(_draw_minimap)
	_minimap.gui_input.connect(_minimap_input)
	mmp.add_child(_minimap)

	_hint = UITheme.label("", 12, Color(UITheme.MUTED, 0.85))
	_hint.anchor_right = 1
	_hint.anchor_top = 1
	_hint.anchor_bottom = 1
	_hint.offset_left = 12 + 470 + 10
	_hint.offset_right = -12 - MINIMAP.x - 10
	_hint.offset_top = -12 - 92 - 24
	_hint.offset_bottom = -12 - 92 - 6
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", _panel_style(Color(UITheme.ORANGE, 0.8), 10))
	_popup.visible = false
	root.add_child(_popup)

	_wheel = CommandWheel.new()
	_wheel.picked.connect(_wheel_picked)
	root.add_child(_wheel)

	_result = PanelContainer.new()
	_result.anchor_left = 0.5
	_result.anchor_right = 0.5
	_result.anchor_top = 0.35
	_result.offset_left = -240
	_result.offset_right = 240
	_result.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.03, 0.96), UITheme.ORANGE, 0, 18))
	_result.hide()
	root.add_child(_result)
	Sfx.wire_buttons(root)


func _show_prize_btn() -> void:
	var on: bool = Game.eco.get("prize_fire", false)
	_prize_btn.text = "PRIZES: ON" if on else "PRIZES: OFF"
	_prize_btn.add_theme_color_override("font_color", UITheme.GOLD if on else UITheme.TEXT)


## The war's clock sits just over the ship strip's hint line, or over the
## hangar card while a carrier's is open.
func _place_clock(over_hangar: bool) -> void:
	if _clock_box == null:
		return
	var bottom := -12.0 - 92.0 - 28.0 - (HANGAR_H + 6.0 if over_hangar else 2.0)
	_clock_box.offset_bottom = bottom
	_clock_box.offset_top = bottom - 60.0


func _toast(text: String) -> void:
	Game.message.emit(text)


## A new line said on the comm ("Sgt Hunker: \"...\"" in the battle's
## record) shows in the comm box for a few seconds, the speaker's face beside
## it when he's one of ours.
func _update_comm(b: Dictionary, delta: float) -> void:
	_comm_t = maxf(0.0, _comm_t - delta)
	_comm.visible = _comm_t > 0.0 and not (_tips and _tips.visible)
	if _comm_line != null and _comm.visible:
		_comm_line.tick(delta)
	if b.is_empty() or (b.get("log", []) as Array).is_empty():
		return
	var top: Dictionary = b.log[0]
	var key := "%s|%s" % [str(top.at), String(top.text)]
	if key == _comm_last:
		return
	var said := []
	for e in b.log:
		if "%s|%s" % [str(e.at), String(e.text)] == _comm_last:
			break
		var m := _speech.search(String(e.text))
		if m:
			said.append([m.get_string(1).strip_edges(), m.get_string(2)])
	var first := _comm_last == ""
	_comm_last = key
	if said.is_empty() or first:
		return
	var who: String = said[0][0]
	var line: String = said[0][1]
	_comm_who.text = "%s  ·  ON THE COMM" % who.to_upper()
	for c in _comm_pic.get_children():
		c.queue_free()
	var cid := ""
	for id in Cast.CAST:
		var n := String(Cast.info(id).get("name", ""))
		if n != "" and (n == who or n.ends_with(" " + who) or who.ends_with(" " + n.get_slice(" ", n.get_slice_count(" ") - 1))):
			cid = String(id)
			break
	_comm_pic.visible = cid != ""
	if cid != "":
		_comm_pic.add_child(CastPortrait.make(cid, 72, false))
	var voice := cid if cid != "" else who
	for a in Admirals.LIST:
		if voice == who and (who.contains(String(a.short)) or String(a.name) == who):
			voice = "droid" if a.droid else String(a.short)
	_comm_line = Speech.type_out(_comm_text, voice, line, {"radio": true, "max": 6.0})
	_comm_t = _comm_line.total + 3.0 + line.length() * 0.02
	Sfx.play("radio_b", -14.0)


func _primary(b: Dictionary) -> Dictionary:
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.hull > 0.0 and not u.gone:
			return u
	return {}


func _update_hud(b: Dictionary) -> void:
	if mode == "battle":
		var stage := "STAGE 1 OF 3 · SPACE" if b.kind == "siege" else "DEFENDING" if b.kind == "defence" else "PIRATE RAID" if b.kind == "pirate" else "TEST · NOTHING IS KEPT" if b.get("test", false) else "ENGAGEMENT"
		_clock.text = "%s  ·  fighting for %s  ·  about %s left" % [stage, GS.duration_text(float(b.last) - float(b.started)), GS.duration_text(Game.space.time_left(b))]
		if b.get("tutorial", false):
			# Hunker's sped-up clock: show what it means on yours.
			var left := Prologue.SPACE_TARGET - float(b.get("tut_real", 0.0))
			_clock.text = "%s  ·  %dx speed  ·  %s" % ["HOLDING ANAXES" if String(b.get("lesson", "")) == "defence" else "FIRST SPACE BATTLE", int(round(float(b.speed))),
				"about %d min left" % int(ceil(left / 60.0)) if left > 45.0 else "nearly done"]
			_speed_btn.text = "SPEED %dX" % int(round(float(b.speed)))
		var lines := []
		for l in b.log.slice(0, 7):
			lines.append(l.text)
		_log.text = "\n".join(lines)
		var fu: Dictionary = Game.space.unit_by_id(b, _follow) if _follow != -1 else {}
		if _pick_move:
			_hint.text = "MOVE: left-click where the ship should go   ·   Esc: cancel"
		elif not fu.is_empty():
			_hint.text = "Circling %s   ·   Hold right mouse: look round   ·   F or WASD: stop" % fu.name
		else:
			_hint.text = "Hold right mouse: look round   ·   Right-click: move, attack   ·   Double-click: circle a ship   ·   C: film   ·   H: hide"
		_goals.queue_redraw()
	else:
		var p: Dictionary = Game.planets[key]
		_clock.text = "Your ships here wait in this layout. When the enemy comes, the battle starts like this."
		_log.text = ""
		_hint.text = "Drag selected ships to place them   ·   Right-click: move them   ·   Hold right mouse: look round"
	var u := _primary(b)
	var sig := "%s|%s|%d|%s|%d" % [mode, str(u.get("id", -1)), _sel.size(), u.get("doctrine", ""), _follow]
	if sig != _last_sig:
		_last_sig = sig
		_rebuild_card(b, u)
	_update_card(b, u)
	_update_abilities(b)
	_update_strip(b)
	_update_hangar(b, u)


# ---- unit card

func _rebuild_card(b: Dictionary, u: Dictionary) -> void:
	for c in _cmd_row.get_children():
		c.queue_free()
	var kind: String = u.get("kind", "")
	if kind != _card_kind:
		_card_kind = kind
		for c in _card_spin.get_children():
			c.queue_free()
		if kind != "":
			var m := ShipRig.make(kind, 2.2, "")
			m.engines(true, 0.0)
			_card_spin.add_child(m)
	if u.is_empty():
		_card_name.text = "NO SHIP SELECTED"
		_card_class.text = "Click one of your ships, or drag a box around several."
		_card_status.text = ""
		return
	if mode == "battle" and SC.is_squadron(u):
		_cmd(_cmd_row, "attack", "Engage (hunt by doctrine)", func(): _order_selected({"type": "attack"}))
		_cmd(_cmd_row, "hold", "Hold position", func(): _order_selected({"type": "hold"}))
		if u.has("carrier"):
			_cmd(_cmd_row, "escort", "Escort the carrier (or right-click any of your ships)", func(): _order_selected({"type": "escort"}))
		_cmd(_cmd_row, "dock", "Return to hangar: repair, rearm, replace lost craft (supplies)", _dock_selected)
	elif mode == "battle" and u.speed > 0.0:
		_cmd(_cmd_row, "attack", "Attack (engage by doctrine)", func(): _order_selected({"type": "attack"}))
		_cmd(_cmd_row, "hold", "Hold position", func(): _order_selected({"type": "hold"}))
		if u.get("rescue", false):
			_cmd(_cmd_row, "pods", "Collect escape pods", func(): _order_selected({"type": "rescue"}))
		_cmd(_cmd_row, "retreat", "Retreat: jump out of the battle", func(): _order_selected({"type": "retreat"}))
	if mode == "battle":
		var fol := _cmd(_cmd_row, "follow", "Follow this ship with the camera (F)", _toggle_follow)
		fol.active = _follow == u.id
	var dbtn := _cmd(_cmd_row, Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest).icon, "Doctrine: how this ship picks targets", Callable())
	dbtn.pressed.connect(func(): _open_doctrines(dbtn))
	dbtn.accent = UITheme.GOLD
	if SC.stats(kind).speed > 0.0 and not SC.stats(kind).get("fighter", false):
		var fbtn := _cmd(_cmd_row, "formation", "Formation", Callable())
		fbtn.pressed.connect(func(): _open_formations(fbtn))


func _cmd(row: HBoxContainer, icon: String, tip: String, fn: Callable) -> IconButton:
	var bt := IconButton.new(icon, tip, 38)
	if fn.is_valid():
		bt.pressed.connect(fn)
	row.add_child(bt)
	return bt


func _update_card(b: Dictionary, u: Dictionary) -> void:
	if u.is_empty():
		return
	var n := _sel.size()
	_card_name.text = (String(u.name) + ("  +%d" % (n - 1) if n > 1 else "")).to_upper()
	var cls: String = SC.stats(u.kind).name
	var rep := ""
	if u.side != Game.REPUBLIC:
		var el: int = int(u.get("rep_level", 0))
		rep = "  ·  %s %s crew" % ["★".repeat(el) + "☆".repeat(4 - el), Galaxy.ENEMY_RANKS[el]]
	elif u.has("army_id"):
		var a: Dictionary = Game.army_by_id(u.army_id)
		if not a.is_empty():
			rep = "  ·  %s %s" % ["★".repeat(Game.ship_rep_level(a)) + "☆".repeat(4 - Game.ship_rep_level(a)), Game.ship_rep_name(a)]
	if SC.is_squadron(u):
		var home: Dictionary = Game.space.unit_by_id(b, int(u.get("carrier", -1)))
		rep = "  ·  %s%s" % [SC.SQUADRONS.get(u.kind, {}).get("role", "Squadron"), ("\nFlying from %s" % home.name) if not home.is_empty() else ""]
		if u.has("wing"):
			# The carrier's own squadron: its rank, and your clones in the cockpits.
			var np: int = int(u.get("wing_pilots", 0))
			rep += "  ·  %s%s" % [SC.WING_RANKS[int(u.get("wing_lvl", 0))][1], ("  ·  %d of your pilots" % np) if np > 0 else ""]
			if u.has("callsign"):
				rep = "  ·  \"%s\"%s" % [u.callsign, rep]
	elif u.has("admiral"):
		rep += "\n%s" % Admirals.by_id(u.admiral).name
	_card_class.text = cls + rep
	var o: String = {"attack": "Engaging", "hold": "Holding position", "focus": "Focus fire", "move": "Moving", "retreat": "Retreating", "rescue": "Collecting pods",
		"dock": "Returning to the hangar", "escort": "Escorting"}.get(u.order.type, "")
	if mode == "defence":
		o = "On station"
	var doc: Dictionary = Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest)
	var fx := []
	for k in u.get("fx", {}):
		if float(u.fx[k]) > float(b.get("last", 0.0)) and Galaxy.AB.has(k):
			fx.append(Galaxy.AB[k].name)
	if SC.is_cluster(u):
		fx.append("%d of %d left" % [SC.pieces_left(u), int(u.pieces_max)])
	if mode == "battle":
		var mods: Dictionary = u.get("fx", {})
		if float(u.get("ion_until", 0.0)) > float(b.get("last", 0.0)):
			fx.append("Ion stun: dead in space")
		if u.get("in_rock", false) and SC.is_big(u.kind):
			fx.append("In asteroids: deflectors holding" if mods.has("rock_safe") else "In asteroids: slowed, hull taking damage")
		if u.get("in_neb", false):
			fx.append("In a nebula: hardened sensors" if mods.has("neb_safe") else "In a nebula: short range, no shield recharge")
	if u.get("relay", false):
		fx.append("+%d%% damage for its side while it lives" % int(Orbitals.RELAY_BONUS * 100))
	_card_status.text = "%s  ·  %s%s" % [o, doc.name, ("\n" + ", ".join(fx)) if not fx.is_empty() else ""]


func _draw_card_bars() -> void:
	var b := _data()
	var u := _primary(b) if not b.is_empty() else {}
	if u.is_empty():
		return
	var w := _card_bars.size.x
	var f := UITheme.font()
	var hf: float = u.hull / u.max_hull
	if SC.is_squadron(u):
		# A squadron: one pip per craft, and what it's good at.
		var left: int = SC.craft_left(u)
		var full: int = int(u.craft_max)
		_card_bars.draw_string(f, Vector2(0, 11), "CRAFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
		for i in full:
			var pr := Rect2(46 + i * 16, 2, 12, 11)
			_card_bars.draw_rect(pr, Color("6fd36f") if i < left else Color(0, 0, 0, 0.6))
			_card_bars.draw_rect(pr, Color(UITheme.LINE, 0.6), false, 1.0)
		_card_bars.draw_string(f, Vector2(w - 40, 12), "%d/%d" % [left, full], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT)
		var st: Dictionary = SC.stats(u.kind)
		var notes := []
		if st.get("bomber", false):
			notes.append("Torpedoes: 2.5x on big ships, half through shields")
		notes.append("vs fighters x%.1f" % float(st.get("dogfight", 1.0)))
		if not st.get("bomber", false):
			notes.append("vs ships x%.1f" % float(st.get("strike", 1.0)))
		_card_bars.draw_string(f, Vector2(0, 30), "  ·  ".join(notes), HORIZONTAL_ALIGNMENT_LEFT, w, 10, UITheme.GOLD)
		_card_bars.draw_string(f, Vector2(0, 46), "Big guns can hardly track them. Flak and gunboats can.", HORIZONTAL_ALIGNMENT_LEFT, w, 10, UITheme.MUTED)
		return
	_card_bars.draw_string(f, Vector2(0, 11), "HULL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
	_card_bars.draw_rect(Rect2(46, 3, w - 92, 9), Color(0, 0, 0, 0.6))
	_card_bars.draw_rect(Rect2(46, 3, (w - 92) * hf, 9), Color("6fd36f") if hf > 0.6 else Color("e9b824") if hf > 0.3 else Color("e05a5a"))
	_card_bars.draw_string(f, Vector2(w - 40, 12), "%d%%" % int(hf * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT)
	if u.max_shield > 0.0:
		var sf: float = u.shield / u.max_shield
		_card_bars.draw_string(f, Vector2(0, 28), "SHIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
		_card_bars.draw_rect(Rect2(46, 20, w - 92, 9), Color(0, 0, 0, 0.6))
		_card_bars.draw_rect(Rect2(46, 20, (w - 92) * sf, 9), Color("4fa8ff"))
		_card_bars.draw_string(f, Vector2(w - 40, 29), "%d%%" % int(sf * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT)
		if u.get("no_shield", false):
			_card_bars.draw_string(f, Vector2(52, 29), "GENERATOR DOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ff8a7a"))
	# Hardpoints: one little icon each, coloured by how much is left of it.
	var hps: Array = u.get("hps", [])
	for i in hps.size():
		var h: Dictionary = hps[i]
		var r := Rect2(Vector2(i * 26, 36), Vector2(20, 20))
		_hp_icon(_card_bars, r, h, false, false)


# ---- abilities bar

func _update_abilities(b: Dictionary) -> void:
	# Every ability among the selected ships, locked ones too (so you can see
	# what reputation will unlock).
	var groups := {}
	var order := []
	var lvl := 0
	for id in _sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty() or u.hull <= 0.0 or u.side != Game.REPUBLIC:
			continue
		lvl = maxi(lvl, int(u.get("rep_level", 0)))
		for ab in Galaxy.abilities_of(u.kind):
			if not groups.has(ab.id):
				groups[ab.id] = {"ab": ab, "ready": [], "wait": INF, "unlocked": false, "active": false}
				order.append(ab.id)
			var gp: Dictionary = groups[ab.id]
			if ab.lvl <= int(u.get("rep_level", 0)):
				gp.unlocked = true
				var wait: float = Game.space.ability_wait(b, u, ab) if mode == "battle" else 0.0
				if wait <= 0.0:
					gp.ready.append(u)
				gp.wait = minf(gp.wait, wait)
				if float(u.get("fx", {}).get(ab.id, 0.0)) > float(b.get("last", 0.0)):
					gp.active = true
	# Several ships selected: only what they can actually fire (no locked
	# clutter). One ship: everything, so you can see what's coming.
	var mine_sel := 0
	for id in _sel:
		var su: Dictionary = Game.space.unit_by_id(b, id)
		if not su.is_empty() and su.side == Game.REPUBLIC and su.hull > 0.0:
			mine_sel += 1
	if mine_sel > 1:
		order = order.filter(func(k): return groups[k].unlocked)
	order = order.slice(0, 9)
	var sig := ",".join(order)
	if sig != str(_ab_row.get_meta("sig", "")):
		_ab_row.set_meta("sig", sig)
		for c in _ab_row.get_children():
			c.queue_free()
		_ab_buttons.clear()
		var i := 0
		for k in order:
			var ab: Dictionary = groups[k].ab
			var bt := IconButton.new(ab.icon, "", 60)
			bt.hotkey = str(i + 1)
			bt.pressed.connect(_fire_ability.bind(k))
			_ab_row.add_child(bt)
			_ab_buttons.append({"btn": bt, "id": k})
			i += 1
	_ab_panel.visible = not order.is_empty()
	_ab_title.text = "ABILITIES" if mode == "battle" else "ABILITIES (USED IN BATTLE)"
	for e in _ab_buttons:
		var gp: Dictionary = groups.get(e.id, {})
		if gp.is_empty():
			continue
		var bt: IconButton = e.btn
		var ab: Dictionary = gp.ab
		bt.locked = not gp.unlocked
		bt.count = gp.ready.size()
		bt.active = gp.active
		bt.disabled = bt.locked or gp.ready.is_empty() or mode != "battle"
		var cd: float = float(ab.cd)
		bt.cooldown = 0.0 if gp.ready.size() > 0 or bt.locked or mode != "battle" else clampf(gp.wait / cd, 0.0, 1.0)
		bt.cooldown_text = "" if bt.cooldown <= 0.0 else _short_time(gp.wait)
		var tip := "%s\n%s" % [ab.name, ab.about]
		if bt.locked:
			tip += "\nUnlocks when the ship is %s." % Game.REP_NAMES[ab.lvl]
		else:
			tip += "\nCooldown %s." % GS.duration_text(cd)
		bt.tooltip_text = tip


func _short_time(sec: float) -> String:
	if sec >= 3600.0:
		return "%dh%02d" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]
	return "%dm" % maxi(1, int(sec / 60.0))


# ---- fleet strip

func _update_strip(b: Dictionary) -> void:
	# Ships first, then the squadrons that are out.
	var mine: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not SC.stats(u.kind).get("fighter", false))
	mine.append_array(Game.space.alive(b, Game.REPUBLIC).filter(func(u): return SC.is_squadron(u)))
	var sig := ""
	for u in mine:
		sig += "%d," % u.id
	if sig != _strip_sig:
		_strip_sig = sig
		for c in _strip.get_children():
			c.queue_free()
		for u in mine:
			# A small 3D model of the ship, not a line icon (Casper, v0.21).
			var bt := ShipButton.new(String(u.kind), String(u.name), 76)
			bt.caption = String(u.name).get_slice(" ", u.name.get_slice_count(" ") - 1).left(9)
			if SC.is_squadron(u):
				bt.caption = String(u.name).get_slice(" ", 0).left(6)
			bt.accent = FRIEND
			var id: int = u.id
			bt.pressed.connect(func():
				if not Input.is_key_pressed(KEY_SHIFT):
					_sel.clear()
				_sel[id] = true
				if Input.is_key_pressed(KEY_CTRL) or bt.get_meta("last_click", 0.0) > _time - 0.4:
					var uu: Dictionary = Game.space.unit_by_id(_data(), id)
					if not uu.is_empty():
						_cam.go(to_world(uu.pos))
				elif not Input.is_key_pressed(KEY_SHIFT) and mode == "battle":
					_open_wheel(id)
				bt.set_meta("last_click", _time))
			bt.set_meta("uid", u.id)
			_strip.add_child(bt)
	for bt in _strip.get_children():
		var u: Dictionary = Game.space.unit_by_id(b, bt.get_meta("uid", -1))
		if u.is_empty():
			continue
		bt.active = _sel.has(u.id)
		bt.cooldown = 0.0
		if SC.is_squadron(u):
			bt.count = SC.craft_left(u)
			bt.tooltip_text = "%s (%s) · %d of %d craft" % [u.name, SC.SQUADRONS.get(u.kind, {}).get("short", ""), SC.craft_left(u), int(u.craft_max)]
		else:
			bt.tooltip_text = "%s · hull %d%%" % [u.name, int(100 * u.hull / u.max_hull)]


# ---- popups (doctrine, formation)

func _close_popup() -> void:
	if _popup:
		_popup.visible = false


func _open_popup(anchor: Control, title: String, items: Array, on_pick: Callable, current: String) -> void:
	for c in _popup.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_popup.add_child(col)
	col.add_child(UITheme.label(title, 14, UITheme.ORANGE))
	for it in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var ib := IconButton.new(it.icon, it.about, 40)
		ib.active = it.id == current
		ib.pressed.connect(func():
			on_pick.call(it.id)
			_close_popup())
		row.add_child(ib)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		var nm := UITheme.button(it.name, func():
			on_pick.call(it.id)
			_close_popup())
		nm.flat = true
		nm.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.add_theme_color_override("font_color", UITheme.ORANGE if it.id == current else UITheme.TEXT)
		txt.add_child(nm)
		var ab := UITheme.label(it.about, 11, UITheme.MUTED, true)
		ab.custom_minimum_size.x = 250
		txt.add_child(ab)
	_popup.reset_size()
	_popup.visible = true
	await get_tree().process_frame
	var r := anchor.get_global_rect()
	_popup.reset_size()
	_popup.position = Vector2(r.position.x, r.position.y - _popup.size.y - 8).clamp(Vector2(8, 8), get_viewport().get_visible_rect().size - _popup.size - Vector2(8, 8))


func _open_doctrines(anchor: Control) -> void:
	var b := _data()
	var u := _primary(b)
	var items := []
	for k in Galaxy.DOCTRINES:
		var d: Dictionary = Galaxy.DOCTRINES[k]
		items.append({"id": k, "icon": d.icon, "name": d.name, "about": d.about})
	_open_popup(anchor, "DOCTRINE", items, _set_doctrine, u.get("doctrine", "nearest"))


func _open_formations(anchor: Control) -> void:
	var items := []
	var icons := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}
	for k in Galaxy.FORMATIONS:
		var f: Dictionary = Galaxy.FORMATIONS[k]
		items.append({"id": k, "icon": icons.get(k, "formation"), "name": f.name, "about": f.about})
	var cur: String = Game.defence_plan(key).get("formation", "line") if mode == "defence" else ""
	_open_popup(anchor, "FORMATION" + (" (SELECTED SHIPS)" if not _sel.is_empty() else ""), items, _apply_formation, cur)


# ---- defence planner panel

func _rebuild_def_panel() -> void:
	for c in _def_box.get_children():
		c.queue_free()
	var plan: Dictionary = Game.defence_plan(key)
	var ships: Array = _preview.units.filter(func(u): return u.has("army_id"))
	var batteries: Array = _preview.units.filter(func(u): return u.kind == "battery")
	_def_box.add_child(UITheme.label("DEFENCE PLAN", 18, UITheme.ORANGE))
	_def_box.add_child(UITheme.label("GARRISON FLEET", 14, UITheme.GOLD))
	if ships.is_empty():
		_def_box.add_child(UITheme.label("No ships in orbit. Park ships here and they'll defend the world.", 13, UITheme.MUTED, true))
	for u in ships:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_def_box.add_child(row)
		var ib := IconButton.new(SpaceIcons.ship_glyph(u.kind), "Select", 36)
		ib.accent = FRIEND
		var id: int = u.id
		ib.pressed.connect(func():
			_sel.clear()
			_sel[id] = true)
		row.add_child(ib)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		var nm := UITheme.label(u.name, 14, UITheme.TEXT)
		nm.clip_text = true
		nm.custom_minimum_size.x = 230
		txt.add_child(nm)
		txt.add_child(UITheme.label(Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest).name, 11, UITheme.GOLD))
	if not batteries.is_empty():
		_def_box.add_child(UITheme.label("%d orbital batteries · %s" % [batteries.size(), Galaxy.DOCTRINES.get(plan.get("battery_doctrine", "nearest"), Galaxy.DOCTRINES.nearest).name], 12, UITheme.MUTED, true))
	var ready: Array = Game.orbitals(key).filter(func(o): return Game.orbital_ready(o))
	if not ready.is_empty():
		var built := Orbitals.describe(ready, {})
		_def_box.add_child(UITheme.label("In orbit: %s. They hold their posts and fight on their own (build more on the world's Orbit tab)." % built, 12, UITheme.MUTED, true))
	var terr: Array = _preview.get("terrain", [])
	if not terr.is_empty():
		_def_box.add_child(UITheme.label("Charts: %s. Keep your big ships out of the rocks unless they carry deflectors." % SpaceTerrain.describe(terr).to_lower() if terr.any(func(z): return z.kind == "asteroids")
			else "Charts: %s. A ship parked in it is hard to see, but her guns reach less far and her shields don't recharge." % SpaceTerrain.describe(terr).to_lower(), 12, UITheme.MUTED, true))
	var f: Dictionary = Galaxy.FORMATIONS.get(plan.get("formation", "line"), Galaxy.FORMATIONS.line)
	_def_box.add_child(UITheme.label("FORMATION", 14, UITheme.GOLD))
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	_def_box.add_child(frow)
	var icons := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}
	for k in Galaxy.FORMATIONS:
		var fb := IconButton.new(icons[k], "%s\n%s" % [Galaxy.FORMATIONS[k].name, Galaxy.FORMATIONS[k].about], 48)
		fb.active = plan.get("formation", "line") == k
		fb.pressed.connect(func():
			_sel.clear()
			_apply_formation(k)
			_rebuild_def_panel())
		frow.add_child(fb)
	_def_box.add_child(UITheme.label("%s: %s" % [f.name, f.about], 12, UITheme.MUTED, true))
	_def_box.add_child(UITheme.label("Select a ship (or a battery) and use the doctrine button on its card to choose how it fights.", 12, UITheme.MUTED, true))


# ---- minimap

func _mm(p: Vector2) -> Vector2:
	# Map (with a margin for the planet below) -> minimap pixels.
	var span := Vector2(SC.MAP.x + 400, SC.MAP.y + 900)
	# (Ahead is up: the planet sits at the top, as you see it from the start.)
	return Vector2(p.x + 200, span.y - (p.y + 200)) / span * MINIMAP


func _draw_minimap() -> void:
	var r := Rect2(Vector2.ZERO, MINIMAP)
	_minimap.draw_rect(r, Color(0.02, 0.06, 0.12, 0.95))
	for k in 6:
		var x := MINIMAP.x * k / 6.0
		_minimap.draw_line(Vector2(x, 0), Vector2(x, MINIMAP.y), Color(0.3, 0.6, 1.0, 0.08))
	for k in 5:
		var y := MINIMAP.y * k / 5.0
		_minimap.draw_line(Vector2(0, y), Vector2(MINIMAP.x, y), Color(0.3, 0.6, 1.0, 0.08))
	var b := _data()
	if b.is_empty():
		return
	if b.get("planet", false):
		var pc := _mm(SC.PLANET_POS)
		_minimap.draw_arc(pc, MINIMAP.x * 0.16, 0, PI, 24, Color(0.4, 0.7, 1.0, 0.6), 2.0)
		_minimap.draw_circle(pc, MINIMAP.x * 0.16, Color(0.2, 0.4, 0.6, 0.25))
	var field := Rect2(_mm(Vector2.ZERO), _mm(SC.MAP) - _mm(Vector2.ZERO)).abs()
	_minimap.draw_rect(field, Color(0.4, 0.7, 1.0, 0.25), false, 1.0)
	if b.get("goals", {}).has("orbit"):
		var oc := _mm(SC.ORBIT_POS)
		var orr: float = (_mm(SC.ORBIT_POS + Vector2(SC.ORBIT_R, 0)) - oc).x
		_minimap.draw_arc(oc, orr, 0, TAU, 32, Color(UITheme.GOLD, 0.55), 1.0)
	for z in b.get("terrain", []):
		var zc := _mm(z.pos)
		var zr: float = (_mm(z.pos + Vector2(float(z.r), 0)) - zc).x
		var zcol: Color = SpaceTerrain.KINDS[z.kind].col
		_minimap.draw_circle(zc, zr, Color(zcol, 0.2))
		_minimap.draw_arc(zc, zr, 0, TAU, 20, Color(zcol, 0.6), 1.0)
	for w in Game.space.wrecks(b):
		_minimap.draw_rect(Rect2(_mm(w.pos) - Vector2(2, 2), Vector2(4, 4)), Color(0.6, 0.55, 0.5, 0.8))
	for pod in b.pods:
		_minimap.draw_circle(_mm(pod.pos), 1.5, Color(1, 0.95, 0.7))
	for u in Game.space.alive(b):
		var col := FRIEND if u.side == Game.REPUBLIC else FOE
		var sz: float = clampf(SC.stats(u.kind).size * 3.0, 1.5, 5.0)
		if _sel.has(u.id):
			_minimap.draw_rect(Rect2(_mm(u.pos) - Vector2(sz + 2, sz + 2), Vector2(sz + 2, sz + 2) * 2), Color.WHITE, false, 1.0)
		elif u.get("flag", false) or u.get("objective", false):
			_minimap.draw_rect(Rect2(_mm(u.pos) - Vector2(sz + 2, sz + 2), Vector2(sz + 2, sz + 2) * 2), UITheme.GOLD, false, 1.0)
		_minimap.draw_rect(Rect2(_mm(u.pos) - Vector2(sz, sz), Vector2(sz, sz) * 2), col)
	# Where the camera is and which way it looks.
	var eye := _mm(to_map(_cam.global_position))
	var fwd := -_cam.global_basis.z
	var way := (_mm(to_map(_cam.global_position + Vector3(fwd.x, 0, fwd.z) * 10.0)) - eye).normalized()
	if way != Vector2.ZERO:
		var half := deg_to_rad(_cam.fov * 0.5) * 1.5
		var wedge := PackedVector2Array([eye, eye + way.rotated(-half) * 90.0, eye + way.rotated(half) * 90.0])
		var box := PackedVector2Array([Vector2.ZERO, Vector2(MINIMAP.x, 0), MINIMAP, Vector2(0, MINIMAP.y)])
		for piece in Geometry2D.intersect_polygons(wedge, box):
			_minimap.draw_colored_polygon(piece, Color(OURS, 0.13))
			piece.append(piece[0])
			_minimap.draw_polyline(piece, Color(OURS, 0.55), 1.0, true)


func _minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var span := Vector2(SC.MAP.x + 400, SC.MAP.y + 900)
		var p := Vector2(event.position.x / MINIMAP.x * span.x - 200.0, span.y - event.position.y / MINIMAP.y * span.y - 200.0)
		_follow = -1
		_cam.go(to_world(p))


# ---- top strength bars

func _strength_of(list: Array) -> float:
	var hp := 0.0
	var mx := 0.0
	for u in list:
		hp += u.hull + u.shield
		mx += u.max_hull + u.max_shield
	return hp / mx if mx > 0.0 else 0.0


func _draw_strength() -> void:
	var b := _data()
	if b.is_empty() or mode != "battle":
		return
	var mine: Array = Game.space.alive(b, Game.REPUBLIC)
	var theirs: Array = Game.space.alive(b, "enemy")
	var w := _strength.size.x
	var f := UITheme.font()
	var half := w * 0.5 - 22
	var a := _strength_of(mine)
	var c := _strength_of(theirs)
	_strength.draw_rect(Rect2(-10, -4, w + 20, 56), Color(0.015, 0.02, 0.028, 0.82))
	_strength.draw_line(Vector2(-10, -4), Vector2(w + 10, -4), Color(UITheme.ORANGE, 0.6), 2.0)
	_strength.draw_rect(Rect2(0, 18, half, 12), Color(0, 0, 0, 0.6))
	_strength.draw_rect(Rect2(half * (1.0 - a), 18, half * a, 12), Color("4fa8ff"))
	_strength.draw_rect(Rect2(w - half, 18, half, 12), Color(0, 0, 0, 0.6))
	_strength.draw_rect(Rect2(w - half, 18, half * c, 12), FOE)
	_strength.draw_rect(Rect2(0, 18, half, 12), Color(UITheme.LINE, 0.5), false, 1.0)
	_strength.draw_rect(Rect2(w - half, 18, half, 12), Color(UITheme.LINE, 0.5), false, 1.0)
	var my_sq: int = mine.filter(func(u): return SC.is_squadron(u)).size()
	var their_sq: int = theirs.filter(func(u): return SC.is_squadron(u)).size()
	_strength.draw_string(f, Vector2(0, 12), "REPUBLIC · %d SHIPS%s" % [mine.size() - my_sq, (" +%d SQ" % my_sq) if my_sq > 0 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8cc8ff"))
	var t := "%d SHIPS%s · ENEMY" % [theirs.size() - their_sq, (" +%d SQ" % their_sq) if their_sq > 0 else ""]
	_strength.draw_string(f, Vector2(w - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ff9a8a"))
	_strength.draw_string(f, Vector2(w * 0.5 - 8, 29), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.MUTED)
	_strength.draw_string(f, Vector2(0, 45), "%d%%" % int(a * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT)
	var ct := "%d%%" % int(c * 100)
	_strength.draw_string(f, Vector2(w - f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 45), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT)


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
	if picked:
		# (The arcs of her shield and hull round her are the interface's.)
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
	var sz := 6.0 if wing else 7.0 if not flag else 10.0
	var mark := PackedVector2Array([top + Vector2(0, -sz), top + Vector2(sz, 0), top + Vector2(0, sz), top + Vector2(-sz, 0)])
	if wing:
		mark = PackedVector2Array([top + Vector2(0, -sz), top + Vector2(sz, sz * 0.8), top + Vector2(0, sz * 0.3), top + Vector2(-sz, sz * 0.8)])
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
		if hover or picked or left < parts:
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
		lines.append([String(u.name) if mine or not wing else String(SC.stats(u.kind).name), 15 if flag or picked else 14, Color(1, 1, 1, 0.95 * fade)])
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
	if _result.visible or mode != "battle":
		return
	_end_film()
	_ui.visible = true
	for c in _result.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_result.add_child(col)
	var won := false
	for u in _units.values():
		if u.side == Game.REPUBLIC and not u.out:
			won = true
	var res: Dictionary = Game.space_results.get(key, {})
	if not res.is_empty():
		won = res.won
	col.add_child(UITheme.label("SPACE BATTLE WON" if won else "SPACE BATTLE LOST", 26, UITheme.ORANGE))
	if won:
		Sfx.victory_music()
	for line in res.get("lines", []):
		var ll := UITheme.label(String(line), 14, UITheme.GOLD, true)
		ll.custom_minimum_size.x = 440
		col.add_child(ll)
	col.add_child(UITheme.label("Check the holotable for what's next." if won else "Survivors are falling back.", 15, UITheme.TEXT, true))
	col.add_child(UITheme.button("Back to the holotable", close))
	_result.show()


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
		_last_sig = ""
		return
	var u := _primary(_data())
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
		_last_sig = ""
	elif _cam.lock == null and not _cam.film:
		_follow = -1   # you slid the view away from her
		_last_sig = ""


## Lock the camera on a ship and circle her (F, or a double click).
func _lock_on(id: int) -> void:
	if not _units.has(id) or _units[id].out:
		return
	_follow = id
	_last_sig = ""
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
	var state := "EMPTY"
	if st.a_in and st.d_in:
		col = Color(UITheme.GOLD, 0.85)
		state = "CONTESTED"
	elif st.a_in:
		col = Color(FRIEND if ours else FOE, 0.9)
		state = "WE HOLD IT" if ours else "THEY HOLD IT"
	elif st.d_in:
		col = Color(FOE if ours else FRIEND, 0.75)
		state = "THEY HOLD IT" if ours else "WE HOLD IT"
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
	var f := UITheme.font()
	_overlay.draw_string(f, p + Vector2(0, -4), "ORBIT ZONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UITheme.GOLD, 0.9))
	var line := "%s · %s / %s" % [state, _clock_text(float(goals.orbit)), _clock_text(float(goals.orbit_need))]
	_overlay.draw_string(f, p + Vector2(0, 11), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 1.0))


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
	var col := Color("6fd36f") if f > 0.6 else Color("e9b824") if f > 0.3 else Color("e05a5a")
	if down:
		col = Color(0.55, 0.3, 0.27)
	ci.draw_rect(r, Color(0, 0, 0, 0.72))
	ci.draw_rect(r, UITheme.ORANGE if aimed else Color.WHITE if hot else Color(col, 0.8), false, 2.0 if aimed or hot else 1.0)
	SpaceIcons.draw(ci, SC.HP[h.k].icon, r.grow(-3), col, 1.0)
	if down:
		ci.draw_line(r.position + Vector2(3, 3), r.end - Vector2(3, 3), Color("ff5a4a"), 1.5)
		ci.draw_line(Vector2(r.end.x - 3, r.position.y + 3), Vector2(r.position.x + 3, r.end.y - 3), Color("ff5a4a"), 1.5)
	else:
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y + 1), Vector2(r.size.x, 2)), Color(0, 0, 0, 0.6))
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y + 1), Vector2(r.size.x * f, 2)), col)


func _draw_hardpoints(b: Dictionary) -> void:
	for u in Game.space.alive(b):
		if not _show_hps(b, u) or _cam.is_position_behind(_units[u.id].node.position):
			continue
		var center := _screen(u)
		var hps: Array = u.hps
		var placed := []
		for i in hps.size():
			var p := _cam.unproject_position(_hp_world(u, i))
			# Nudge markers apart when the ship is small on screen.
			for q in placed:
				if p.distance_to(q) < 18.0:
					p += (p - center).normalized() * 12.0 if p.distance_to(center) > 1.0 else Vector2(18, 0)
			placed.append(p)
			var hot: bool = _hover_hp.get("uid", -2) == u.id and _hover_hp.get("i", -2) == i
			var r := Rect2(p - Vector2(8, 8), Vector2(16, 16))
			_overlay.draw_line(center, p, Color(1, 1, 1, 0.12), 1.0)
			_hp_icon(_overlay, r, hps[i], hot, _aimed(b, u.id, i))
			_hp_spots.append({"uid": u.id, "i": i, "p": p, "enemy": u.side != Game.REPUBLIC})


## The hardpoint marker under a screen position (from the last frame drawn).
func _hp_at(at: Vector2) -> Dictionary:
	var best := {}
	var bd := 11.0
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
	var w := 270.0
	var hint := ""
	if h.hp <= 0.0:
		hint = "Knocked out."
	elif _hover_hp.enemy:
		hint = "Right-click: your selected ships aim here." if not _sel.is_empty() else "Select ships, then right-click here to aim at it."
	var about_h: float = f.get_multiline_string_size(String(info.about), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 11, 4).y
	var r := Rect2(m, Vector2(w, 50 + about_h + (18 if hint != "" else 6)))
	r.position = r.position.clamp(Vector2(4, 4), get_viewport().get_visible_rect().size - r.size - Vector2(4, 4))
	_overlay.draw_rect(r, Color(0.012, 0.03, 0.06, 0.94))
	_overlay.draw_rect(r, Color(UITheme.ORANGE, 0.8), false, 1.5)
	var x := r.position.x + 10
	var y := r.position.y
	_overlay.draw_string(f, Vector2(x, y + 17), String(info.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.ORANGE)
	_overlay.draw_string(f, Vector2(x, y + 31), String(u.name), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 10, UITheme.MUTED)
	var fr: float = h.hp / maxf(1.0, h.max)
	_overlay.draw_rect(Rect2(x, y + 37, w - 20, 5), Color(0, 0, 0, 0.6))
	_overlay.draw_rect(Rect2(x, y + 37, (w - 20) * fr, 5), Color("6fd36f") if fr > 0.6 else Color("e9b824") if fr > 0.3 else Color("e05a5a"))
	_overlay.draw_multiline_string(f, Vector2(x, y + 58), String(info.about), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 11, 4, UITheme.TEXT)
	if hint != "":
		_overlay.draw_string(f, Vector2(x, r.end.y - 8), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(UITheme.GOLD, 0.9))


# ---- objectives panel

func _goal_list(b: Dictionary) -> Array:
	var out := []
	var goals: Dictionary = b.get("goals", {})
	if goals.is_empty():
		return out
	var defending: bool = goals.get("attacker", "") != Game.REPUBLIC
	var fid: int = int(goals.get("flagship", -1))
	if fid != -1:
		var fl: Dictionary = Game.space.unit_by_id(b, fid)
		var row := {"kind": "flag", "icon": "flagship", "title": "BREAK THEIR FLAGSHIP", "done": goals.get("flag_down", false), "frac": 0.0}
		if row.done:
			row.sub = "Their flagship is out of the fight: the fleet is running."
			row.frac = 1.0
		elif fl.is_empty() or fl.gone:
			row.sub = "Their flagship got away."
		else:
			var left: float = fl.hull / maxf(1.0, fl.max_hull)
			for h in fl.get("hps", []):
				if h.k == "bridge":
					left = h.hp / maxf(1.0, h.max)
			row.sub = "%s: bridge %d%% left" % [SC.stats(fl.kind).name, int(left * 100)]
			if fl.has("admiral"):
				row.title = "BREAK %s'S FLAGSHIP" % String(Admirals.by_id(fl.admiral).short).to_upper()
			if fl.shield > 1.0:
				row.sub += ", shields up"
			var scr: float = Game.space.screen(b, fl)
			if scr > 0.0:
				row.sub += " · escorts soak %d%%" % int(scr * 100)
			row.frac = 1.0 - left
		out.append(row)
	if goals.has("orbit"):
		var st := _orbit_state(b)
		var need: float = float(goals.orbit_need)
		var have: float = float(goals.orbit)
		var row := {"kind": "orbit", "icon": "orbit", "frac": clampf(have / maxf(1.0, need), 0.0, 1.0), "done": false}
		var held := "%s of %s" % [_clock_text(have), _clock_text(need)]
		if not defending:
			row.title = "HOLD ORBIT"
			row.done = goals.get("orbit_won", false)
			if row.done:
				row.sub = "Orbit is ours."
			elif st.a_in and st.d_in:
				row.sub = "Contested: push their ships out of the zone (%s)" % held
			elif st.a_in:
				row.sub = "Holding it alone: %s" % held
			elif st.d_in:
				row.sub = "They hold the zone. Move ships in and push them out."
			else:
				row.sub = "Get ships into the zone and hold it alone for %s." % GS.duration_text(need)
		else:
			row.title = "KEEP YOUR ORBIT"
			row.bad = true
			if st.a_in and not st.d_in:
				row.sub = "They hold it alone: %s. Get ships in there!" % held
			elif st.a_in:
				row.sub = "Contested: they can't land while we're in the zone."
			else:
				row.sub = "They need %s alone in the zone to land troops." % GS.duration_text(need)
		out.append(row)
	var sid: int = int(goals.get("shield", -1))
	if sid != -1:
		var sg: Dictionary = Game.space.unit_by_id(b, sid)
		var left: float = 0.0 if sg.is_empty() else maxf(0.0, sg.hull) / maxf(1.0, sg.max_hull)
		var row := {"kind": "shield", "icon": "planet_shield", "title": "DROP THE PLANETARY SHIELD", "done": goals.get("shield_down", false), "frac": 1.0 - left}
		row.sub = "The shield is down: the way to the surface is open." if row.done else "Shield projector: %d%% left. Bring it down to open the surface." % int(left * 100)
		out.append(row)
	return out


func _draw_goals() -> void:
	var b := _data()
	_goal_rows.clear()
	if b.is_empty() or mode != "battle":
		return
	var list := _goal_list(b)
	var w := _goals.size.x
	var f := UITheme.font()
	var want := 12.0 + list.size() * 40.0 + 18.0
	if absf(_goals.custom_minimum_size.y - want) > 0.5:
		_goals.custom_minimum_size.y = want
	_goals.draw_line(Vector2(0, 5), Vector2(w, 5), Color(UITheme.ORANGE, 0.35), 1.0)
	var mouse := _goals.get_local_mouse_position()
	var y := 12.0
	for row in list:
		var rr := Rect2(0, y, w, 36)
		if rr.has_point(mouse):
			_goals.draw_rect(rr, Color(1, 1, 1, 0.05))
		var done: bool = row.get("done", false)
		var col: Color = Color("6fe08a") if done else Color("ff8a7a") if row.get("bad", false) else UITheme.ORANGE
		var ir := Rect2(0, y + 3, 30, 30)
		_goals.draw_rect(ir, Color(0, 0, 0, 0.55))
		_goals.draw_rect(ir, Color(col, 0.8), false, 1.5)
		SpaceIcons.draw(_goals, row.icon, ir.grow(-5), col, 1.4)
		_goals.draw_string(f, Vector2(38, y + 13), row.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		if done:
			var tw := f.get_string_size(row.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			_goals.draw_string(f, Vector2(46 + tw, y + 13), "DONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("6fe08a"))
		var sub: String = row.get("sub", "")
		var fs := 11
		while fs > 8 and f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 40:
			fs -= 1
		_goals.draw_string(f, Vector2(38, y + 26), sub, HORIZONTAL_ALIGNMENT_LEFT, w - 38, fs, UITheme.MUTED)
		var bw := w - 40
		_goals.draw_rect(Rect2(38, y + 30, bw, 4), Color(0, 0, 0, 0.6))
		_goals.draw_rect(Rect2(38, y + 30, bw * float(row.frac), 4), col)
		_goal_rows.append({"rect": rr, "kind": row.kind})
		y += 40.0
	var foot := ""
	var fcol := UITheme.MUTED
	var goals: Dictionary = b.get("goals", {})
	if b.has("routed"):
		var won: bool = b.routed != Game.REPUBLIC
		foot = "VICTORY · their ships are jumping out" if won else "DEFEAT · our ships are pulling out"
		fcol = Color("6fe08a") if won else Color("ff8a7a")
	elif goals.get("attacker", "") != Game.REPUBLIC:
		foot = "Break their flagship or destroy their fleet to win. Click a goal to look at it."
	elif goals.has("orbit"):
		foot = "Any one of these wins the space stage (so does destroying every ship)."
	else:
		foot = "Break their flagship or drive them all off. Click a goal to look at it."
	_goals.draw_string(f, Vector2(0, y + 10), foot, HORIZONTAL_ALIGNMENT_LEFT, w, 11, fcol)


func _goals_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_goals.queue_redraw()
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var b := _data()
	if b.is_empty():
		return
	var goals: Dictionary = b.get("goals", {})
	for r in _goal_rows:
		if not r.rect.has_point(event.position):
			continue
		var at := Vector2(-1, -1)
		match r.kind:
			"flag":
				var fl: Dictionary = Game.space.unit_by_id(b, int(goals.get("flagship", -1)))
				if not fl.is_empty() and not fl.gone:
					at = fl.pos
			"orbit":
				at = SC.ORBIT_POS
			"shield":
				var sg: Dictionary = Game.space.unit_by_id(b, int(goals.get("shield", -1)))
				if not sg.is_empty():
					at = sg.pos
		if at.x >= 0.0:
			_follow = -1
			_cam.go(to_world(at))
			Sfx.play("ui_click")
		return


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


func _update_hangar(b: Dictionary, u: Dictionary) -> void:
	var show: bool = mode == "battle" and not u.is_empty() and u.side == Game.REPUBLIC and u.has("hangar") and u.hull > 0.0 and not u.gone
	_hangar.visible = show
	_hint.visible = not show
	_place_clock(show)
	if not show:
		_hangar_sig = ""
		return
	var h: Dictionary = u.hangar
	var types: Array = SC.CARRIERS.get(u.kind, {}).get("types", [])
	var free: bool = b.get("test", false)
	var sig := "%d|%s|%s" % [u.id, str(h.get("bomber", false)), str(free)]
	if sig != _hangar_sig:
		_hangar_sig = sig
		for c in _hangar_types.get_children():
			c.queue_free()
		_hangar_btns.clear()
		for k in types:
			var bt := ShipButton.new(String(k), "", 62)
			bt.accent = UITheme.GOLD
			bt.pressed.connect(_ready_squadron.bind(String(k)))
			_hangar_types.add_child(bt)
			_hangar_btns.append({"btn": bt, "kind": k})
	var out: int = Game.space.squadrons_out(b, u).size()
	_hangar_title.text = "FLIGHT DECK · %s · %d OF %d BAYS IN USE" % [String(u.name).to_upper(), out + h.queue.size(), int(h.bays)]
	if not Game.space.can_launch(u):
		_hangar_title.text = "FLIGHT DECK · %s · HANGAR WRECKED" % String(u.name).to_upper()
	for e in _hangar_btns:
		var kind: String = e.kind
		var sq: Dictionary = SC.SQUADRONS[kind]
		var st: Dictionary = SC.stats(kind)
		var why: String = Game.space.squadron_problem(b, u, kind)
		var locked: bool = sq.has("needs") and not h.get("bomber", false)
		var bt: ShipButton = e.btn
		bt.disabled = why != ""
		bt.modulate = Color(1, 1, 1, 0.4) if why != "" else Color.WHITE
		bt.caption = "LOCKED" if locked else "FREE" if free else "%d SUP" % int(sq.supplies)
		var tip := "%s  ·  %s\n%s\n%d craft  ·  %s  ·  on the deck for %s" % [st.name, sq.role, sq.about, int(st.craft),
			"free in test battles" if free else "%d supplies" % int(sq.supplies), GS.duration_text(float(sq.prep) / float(h.get("rate", 1.0)))]
		if why != "":
			tip += "\n" + why
		bt.tooltip_text = tip
	_budget_btn.text = "AUTO: %d SUP" % Game.space.auto_budget()
	_deck.queue_redraw()


func _ready_squadron(kind: String) -> void:
	var b := _data()
	var u := _primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	var why: String = Game.space.order_squadron(b, u, kind)
	if why != "":
		_toast(why)
		Sfx.play("ui_back")
		return
	Sfx.play("ui_confirm")
	var prep: float = float(u.hangar.queue[-1].prep)
	_toast("%s: readying %s. On the deck for %s." % [u.name, SC._a(SC.stats(kind).name), GS.duration_text(prep)])


## The carrier's bays, one box each: a squadron that's out (with its craft),
## one being readied (with a progress bar), one waiting on the deck, or empty.
func _deck_list(b: Dictionary, u: Dictionary) -> Array:
	var out := []
	for sq in Game.space.squadrons_out(b, u):
		out.append({"type": "out", "uid": sq.id, "u": sq})
	var q: Array = u.hangar.queue
	for i in q.size():
		out.append({"type": "deck", "i": i, "e": q[i]})
	while out.size() < int(u.hangar.bays):
		out.append({"type": "empty"})
	return out


func _draw_deck() -> void:
	_deck_slots.clear()
	var b := _data()
	var u := _primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	var list := _deck_list(b, u)
	var f := UITheme.font()
	var gap := 6.0
	var w: float = (_deck.size.x - gap * (list.size() - 1)) / maxf(1.0, list.size())
	var mouse := _deck.get_local_mouse_position()
	var tip := ""
	for i in list.size():
		var it: Dictionary = list[i]
		var r := Rect2(i * (w + gap), 0, w, _deck.size.y)
		var hot := r.has_point(mouse)
		var col := Color(UITheme.LINE, 0.35)
		var head := "EMPTY BAY"
		var sub := "Pick a squadron above"
		var frac := -1.0
		var pips := [0, 0]
		match it.type:
			"out":
				var sq: Dictionary = it.u
				col = FRIEND
				head = "%s · %s" % [String(sq.name).get_slice(" ", 0), SC.SQUADRONS.get(sq.kind, {}).get("short", "")]
				sub = {"dock": "COMING HOME", "escort": "ESCORTING", "move": "MOVING", "hold": "HOLDING", "focus": "ATTACK RUN"}.get(sq.order.get("type", ""), "ENGAGING")
				pips = [SC.craft_left(sq), int(sq.craft_max)]
				tip = "%s: %d of %d craft. Click to select it. Right-click to call it back to the hangar." % [sq.name, pips[0], pips[1]]
			"deck":
				var e: Dictionary = it.e
				var nm := String(e.get("name", "")).get_slice(" ", 0)
				head = (nm + " · " if nm != "" else "") + String(SC.SQUADRONS[e.kind].short)
				if float(e.left) <= 0.0:
					col = UITheme.ORANGE
					sub = "ON DECK · CLICK TO LAUNCH"
					tip = "Ready on the deck. It launches when the enemy closes in, or click to launch it now."
				elif int(it.i) == 0:
					col = UITheme.GOLD
					frac = 1.0 - float(e.left) / maxf(1.0, float(e.prep))
					sub = "%s %s" % ["REARMING" if e.get("rearm", false) else "READY IN", _short_time(float(e.left))]
					tip = "The deck crews are working on it. Right-click to stand it down (supplies back)."
				else:
					col = Color(UITheme.GOLD, 0.6)
					sub = "WAITING FOR THE DECK"
					tip = "Next in line. Right-click to stand it down (supplies back)."
		if hot and it.type != "empty":
			_deck.tooltip_text = tip
		_deck.draw_rect(r, Color(0.02, 0.05, 0.09, 0.9))
		if hot and it.type != "empty":
			_deck.draw_rect(r, Color(1, 1, 1, 0.06))
		_deck.draw_rect(r, Color(col, 0.9 if it.type != "empty" else 0.5), false, 1.5 if it.type != "empty" else 1.0)
		_deck.draw_string(f, r.position + Vector2(6, 14), head, HORIZONTAL_ALIGNMENT_LEFT, w - 10, 12, UITheme.TEXT if it.type != "empty" else Color(UITheme.MUTED, 0.6))
		_deck.draw_string(f, r.position + Vector2(6, 27), sub, HORIZONTAL_ALIGNMENT_LEFT, w - 10, 10, col if it.type != "empty" else Color(UITheme.MUTED, 0.5))
		if frac >= 0.0:
			_deck.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 11), Vector2(w - 12, 5)), Color(0, 0, 0, 0.6))
			_deck.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 11), Vector2((w - 12) * frac, 5)), UITheme.GOLD)
		for k in int(pips[1]):
			_deck.draw_rect(Rect2(r.position + Vector2(6 + k * 9, r.size.y - 12), Vector2(7, 6)), Color(FRIEND, 0.95) if k < int(pips[0]) else Color(0, 0, 0, 0.7))
		_deck_slots.append({"rect": r, "it": it})
	if not list.any(func(it): return it.type != "empty") or not Rect2(Vector2.ZERO, _deck.size).has_point(mouse):
		_deck.tooltip_text = ""


func _deck_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_deck.queue_redraw()
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	var b := _data()
	var u := _primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	for sl in _deck_slots:
		if not sl.rect.has_point(event.position):
			continue
		var it: Dictionary = sl.it
		if it.type == "out":
			var sq: Dictionary = it.u
			if event.button_index == MOUSE_BUTTON_LEFT:
				_sel.clear()
				_sel[sq.id] = true
				_cam.go(to_world(sq.pos))
				Sfx.play("ui_click")
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				sq.order = {"type": "dock", "player": true}
				_toast("%s called back to the hangar." % sq.name)
				Sfx.play("ui_confirm")
		elif it.type == "deck":
			var e: Dictionary = it.e
			if event.button_index == MOUSE_BUTTON_LEFT and float(e.left) <= 0.0:
				e.erase("free")
				Sfx.play("ui_confirm")
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				var back: int = Game.space.cancel_squadron(b, u, int(it.i))
				_toast("Stood down.%s" % ((" +%d supplies back." % back) if back > 0 else ""))
				Sfx.play("ui_back")
		return
