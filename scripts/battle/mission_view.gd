class_name MissionView
extends Node3D
## What a mission puts on the field: their two cannons and the charges on them,
## the relay, the landing zones, the marks over what you are after, and the
## gunship that comes for you at the end. battle_view.gd makes one for every
## fight that has a mission; battle.gd's mission.marks() says what is marked
## right now.

const COLS := {"blue": Color(0.45, 0.8, 1.0), "gold": Color(1.0, 0.78, 0.25), "red": Color(1.0, 0.32, 0.22)}
## (the line round a trench: pale, never like the edge of how far a man can walk)
const RIM_COLS := {"blue": Color(0.80, 0.92, 1.0), "gold": Color(1.0, 0.94, 0.80), "red": Color(1.0, 0.32, 0.22)}
const GUN_W := 3.5            # metres across, on 2x2 tiles
const GUN_SUNK := 3.2         # how much of the model's lower half stays in sight (its own units)
const RELAY_H := 3.1
const BIG_GUN := 1.12         # how much bigger than its model (2.5 x 3.4 m) it stands
const SIEGE := 2.5            # ... and their siege gun, on 4x5 tiles
const GENERATOR := 0.8        # the relay's generator is 2.9 m from foot to foot

var view: Node3D              # the BattleView
var mission: Mission
var _guns: Array = []         # [{node, at, charge, wreck}]
var _gens: Array = []         # the generators: [{node, at, ring, core, lamp, glow, on, spin}]
var _marks: Node3D
var _names: Array = []         # what stands over them: BattleView.places()
var _sig := ""
var _spin: Array = []         # marks that bob and turn: [node, height]
var _pulse: Array = []        # materials that breathe: [material, alpha]
var _rims: Array = []         # the line round a trench, whole and in dashes: their materials
var _steps_aside := 0.0       # 1 = in dashes: the ground is wanted for how far a man can walk
var _urgent := false          # ... which it never is while the other side holds it
var _t := 0.0
var _shot_in := 4.0
var _landmark: Node3D         # the wreck this fight is about (beside.gd), if it has one
var city: CityView            # the town it is fought in, if it is one
var _home := false            # won, and the gunship is on its way down


func build(v: Node3D, m: Mission) -> void:
	view = v
	mission = m
	if CityView.town(m) != "":
		city = CityView.new()
		add_child(city)
		city.build(v, m)
	for g in m.guns:
		_guns.append(_gun(g.rect))
	if not _guns.is_empty():
		HeavyBolt.warm(view.camera)
	for r in m.map.gens if not m is SoiDiscs and not m is SearchRescue else []:
		_gens.append(_generator(r) if m.kind == "power" else _charge_point(r))
	if not m.dome.is_empty():
		_raise_shield(m.dome)
	if not m.map.wall.is_empty():
		_wall_goes_on(m.map.wall.cells)
	for r in m.map.plates:
		if m.kind == "docks":
			_pad(r)
		else:
			_slab(r, 0.015)
	if m.kind == "docks":
		_shuttle_at(m.map.landmark)
	elif String(m.info.get("landmark", "")) == "siege_gun":
		_siege_gun_at(m.map.landmark, m.edge.get("standing", false))
	elif city == null and m.info.has("landmark") and (m.map.get("landmark", Rect2i()) as Rect2i).size != Vector2i.ZERO:
		_wreck_at(m.map.landmark, String(m.info.landmark))
	if m is SoiFight or m is SoiDiscs or m is RidgeFight or m is SearchRescue:
		m.dress(self)


## The things of the mission nobody walks through (Solid).
func solids() -> Array:
	return (_guns + _gens).filter(func(g): return g.node != null).map(func(g): return g.node) + ([_landmark] if _landmark != null else []) + (city.solids() if city != null else []) + (mission.solids() if mission is SoiDiscs or mission is SearchRescue else [])


## The wreck this fight is about, lying along the field and still smoking.
func _wreck_at(r: Rect2i, what: String) -> void:
	var d: Dictionary = FieldProps.SETS[what]
	_landmark = Node3D.new()
	_landmark.position = _mid(r)
	_landmark.rotation.y = PI / 2 + randf_range(-0.05, 0.05)
	for it in d.items:
		var n := FieldProps.model(String(it[0]), String(it[1]), Color.WHITE)
		if n != null:
			n.position = Vector3(it[2], -0.04, it[3])
			_landmark.add_child(n)
	add_child(_landmark)
	view.scar(_landmark.position, 3.6, "scorch")
	view.fx.smoke_over(_landmark, d.smoke)


## The base's own wall doesn't stop where the field does: it runs on into the
## country at both ends.
const WALL_ON := 9            # tiles

func _wall_goes_on(cells: Dictionary) -> void:
	var r := Rect2i(0, 0, mission.map.cols, mission.map.rows)
	var more := {}
	for c in cells:
		if String(cells[c]) != "#":
			continue
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			# (Only where the wall runs straight at the edge.)
			if r.has_point(c + d) or String(cells.get(c - d, "")) != "#" and String(cells.get(c - d, "")) != "X":
				continue
			if d.y != 0 and mission.kind == "slice" and c.x != mission.map.gate.x:
				continue
			for k in WALL_ON + 1:
				more[c + d * k] = "#"
	if more.is_empty():
		return
	var far := Node3D.new()
	add_child(far)
	CompoundKit.build(view, far, view._world, more, [])


## Plated ground, its top `up` over the field.
func _slab(r: Rect2i, up: float) -> void:
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(r.size.x * BattleView.CELL, 0.12, r.size.y * BattleView.CELL)
	slab.mesh = box
	# (A plain box has none of the kit's colours, and white would mean worn bare all over.)
	var plates: ShaderMaterial = CompoundKit.mat(view._world, "floor").duplicate()
	plates.set_shader_parameter("plain", 1.0)
	var tile: Vector3 = view.cell_pos(Vector2i.ZERO)
	plates.set_shader_parameter("plate_at", Vector2(tile.x, tile.z))
	slab.material_override = plates
	slab.position = Vector3(_mid(r).x, view.cell_pos(r.get_center()).y + up - 0.06, _mid(r).z)
	add_child(slab)


# ================================================================ the docks

## The landing pad: plated ground with a lit edge, under the shuttle and in
## front of its ramp.
func _pad(r: Rect2i) -> void:
	var size := Vector2(r.size) * BattleView.CELL
	var at: Vector3 = _mid(r)
	at.y = view.cell_pos(r.get_center()).y
	_slab(r, 0.03)
	# Lamps let into the plates round it, and a post on every corner.
	var edge := Color("ffd27a")
	var h := RangeKit.Heap.new([])
	var e := Vector3(size.x * 0.5 - 0.25, 0.031, size.y * 0.5 - 0.25)
	for s: float in [-1.0, 1.0]:
		LampKit.path(h, Transform3D.IDENTITY, Vector3(-e.x + 0.2, e.y, s * e.z), Vector3(e.x - 0.2, e.y, s * e.z), edge, 1.4)
		LampKit.path(h, Transform3D.IDENTITY, Vector3(s * e.x, e.y, -e.z + 0.2), Vector3(s * e.x, e.y, e.z - 0.2), edge, 1.4)
	var lit := Node3D.new()
	lit.position = at
	add_child(lit)
	h.done(lit)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = _beacon(edge, 1.6)
			post.position = Vector3(x * (size.x * 0.5 - 0.1), 0.03, z * (size.y * 0.5 - 0.1))
			lit.add_child(post)


var _shuttle: Node3D          # what flies: her place over the pad and her heading
var _ship: Node3D             # SeparatistShuttle, inside it

## The ground she stands on, in metres (x and z of the field): her ramp comes
## down where the pad ends, and her nose is out over the edge of the field.
static func berth(m: Mission) -> Rect2:
	if m == null or m.kind != "docks":
		return Rect2()
	var r: Rect2i = m.map.landmark
	var c := BattleView.CELL
	var foot := Vector2((r.position.x - m.b.cols * 0.5) * c, (r.position.y + (r.size.y - m.b.rows) * 0.5) * c)
	return Rect2(foot.x, foot.y - 4.1, RAMP_FOOT + SeparatistShuttle.LONG * 0.5 + 0.4, 8.2)


const RAMP_FOOT := 5.91       # metres from her middle back to the foot of her ramp
const HULL_UP := 5.0          # how high her tail end stands over the pad
var _ghostly := false
var _ghost_mat: StandardMaterial3D

## Their commander's shuttle, tail to the pad and ramp down. She stands still
## until he is aboard.
func _shuttle_at(r: Rect2i) -> void:
	_landmark = Node3D.new()
	_landmark.position = Vector3(berth(mission).position.x + RAMP_FOOT, _mid(r).y + 0.03, _mid(r).z)
	add_child(_landmark)
	_shuttle = Node3D.new()
	_shuttle.rotation.y = -PI / 2
	_landmark.add_child(_shuttle)
	_ship = SeparatistShuttle.create()
	_shuttle.add_child(_ship)


## With the camera on her nose side she would hide the pad behind her: then
## she's only an outline of light, as on a holotable.
func _ghost(on: bool) -> void:
	if on == _ghostly:
		return
	_ghostly = on
	if on and _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.albedo_color = Color(0.5, 0.78, 1.0, 0.07)
		_ghost_mat.disable_fog = true
	for m: MeshInstance3D in _ship.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) == "Glow":
			m.visible = not on
			continue
		m.material_override = _ghost_mat if on else null


## Would she stand between the camera and the pad?
func _in_the_way() -> bool:
	if _home or view.aim.active() or view.landing():
		return false
	var d: Vector3 = view.camera.global_transform.basis.z
	return HULL_UP * d.x / maxf(0.2, d.y) > (1.2 if _ghostly else 1.7)


## He is aboard: the engines come up and blow the dust off the pad.
func shuttle_warm() -> float:
	if _shuttle == null:
		return 0.0
	view.look_at_place(_landmark.position - Vector3(3.0, 0, 0), 24.0, 30.0)
	_power(0.0, 0.7, 1.2)
	Sfx.play_at("shuttle_start", _landmark, 7.0, 0.03)
	_dust_ring(8, 0.2)
	return 2.2


func _power(from: float, to: float, seconds: float) -> void:
	_ship.create_tween().tween_method(func(p: float): SeparatistShuttle.engines(_ship, p), from, to, seconds)


## He runs up the ramp. Returns when he is inside.
func _aboard(u: Dictionary) -> float:
	if not view._units.has(u.t.get("uid", 0)):
		return 0.0
	var node: Node3D = view._units[u.t.uid].node
	var rig: Node3D = view._units[u.t.uid].rig
	var way := [node.position]
	for p in SeparatistShuttle.way_in(_ship):
		way.append(to_local(_ship.to_global(p)))
	var f: Fighter = view.fighter(u)
	var pace := 4.0
	if f != null:
		f.held = true
		f.set_process(false)
		if rig.has_method("drive"):
			rig.drive("run_forward", pace / (float(Fighter.NATURAL.run_forward) * f._hips), 0.15)
	var tw := node.create_tween()
	var t := 0.0
	for i in range(1, way.size()):
		var step: Vector3 = way[i] - way[i - 1]
		var s := maxf(0.05, step.length() / pace)
		t += s
		tw.tween_property(node, "position", way[i], s)
		tw.parallel().tween_property(node, "rotation:y", node.rotation.y + angle_difference(node.rotation.y, atan2(step.x, step.z)), minf(s, 0.25))
	tw.tween_callback(node.hide)
	return t


## Gone: he is in, the ramp comes up, and she lifts off over the edge of the field.
func shuttle_off(u: Dictionary) -> float:
	if _shuttle == null:
		return 0.0
	_home = true
	view.watch(func(k: float) -> Vector3: return _landmark.position + Vector3(-1.5, 3.2, 0) + _shuttle.position * 0.72 * k, 31.0, 29.0, Vector2(-1.1, -0.45), 0.9)
	_ghost(false)
	var t := _aboard(u)
	view.after(t, func():
		SeparatistShuttle.ramp(_ship, false, 0.9)
		Sfx.play_at("ramp_move", _landmark, 6.0, 0.0)
		_power(0.7, 1.0, 0.8))
	view.after(t + 0.7, func():
		Sfx.play("shuttle_leave", 3.0)
		_dust_ring(12, 0.16)
		var tw := _shuttle.create_tween()
		tw.tween_property(_shuttle, "position", Vector3(0, 5.0, 0), 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		# (Nose down a little as she starts to move, then up and away.)
		tw.parallel().tween_property(_ship, "rotation", Vector3(deg_to_rad(-5.0), 0, deg_to_rad(4.0)), 1.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_shuttle, "position", Vector3(52.0, 27.0, -22.0), 2.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_ship, "rotation", Vector3(deg_to_rad(14.0), deg_to_rad(20.0), deg_to_rad(16.0)), 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(_shuttle.hide)
		view.after(1.0, SeparatistShuttle.legs.bind(_ship, false, 1.2)))
	return t + 4.7


func _dust_ring(n: int, every: float) -> void:
	for k in n:
		view.after(0.2 + k * every, func():
			var a := randf() * TAU
			view.fx.puff(_landmark.position + Vector3(cos(a) * 6.4, 0.15, sin(a) * 4.6), 3, Color(view.fx.dust.lightened(0.15), 0.45), 1.6, 0.6, 1.3))


## The middle of a rect of tiles, on the ground.
func _mid(r: Rect2i) -> Vector3:
	var a: Vector3 = view.cell_pos(r.position)
	var c: Vector3 = view.cell_pos(r.end - Vector2i.ONE)
	var p := (a + c) / 2.0
	p.y = view.ground_height(p.x, p.z)
	return p


# ================================================================ the power station

const BIG_GEN := 1.12         # the same machine as the relay's, bigger, on 2x2 tiles
const RUNS := Color("ff9a4a")
const STANDS := Color("2a3442")

func _generator(r: Rect2i) -> Dictionary:
	var at := _mid(r)
	var node := Node3D.new()
	node.position = at
	node.rotation.y = randf() * TAU
	add_child(node)
	var out := {"node": node, "at": at, "ring": null, "core": null, "on": true, "spin": 1.0, "hum": Sfx.loop_at("gen_hum", node, 0.0, 5.0, 26.0)}
	var g := EnvProps.scene_part("field/generator.glb", "generator")
	if g != null:
		g.scale = Vector3.ONE * BIG_GEN
		node.add_child(g)
		out.ring = g.find_child("Ring", true, false)
		out.core = g.find_child("Core", true, false)
	else:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.6, 2.4, 2.6)
		box.mesh = bm
		box.position.y = 1.2
		box.material_override = Models.mat(Color("4d4940"), 0.3, 0.7)
		node.add_child(box)
	var eye := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.16
	sp.height = 0.32
	eye.mesh = sp
	eye.position.y = 3.06 * BIG_GEN
	out.glow = Models.glow(RUNS, 1.0)
	eye.material_override = out.glow
	node.add_child(eye)
	var lamp := OmniLight3D.new()
	lamp.light_color = RUNS
	lamp.omni_range = 7.5
	lamp.light_energy = 1.5
	lamp.position.y = 3.2 * BIG_GEN
	node.add_child(lamp)
	out.lamp = lamp
	return out


## One is shut down, wrecked, or running again.
func gen_state(i: int, off: bool, wrecked: bool) -> void:
	var g: Dictionary = _gens[i]
	g.on = not off
	if city != null:
		if off and g.charge != null and is_instance_valid(g.charge):
			view.fx.crackle(g.at, 5, 0.4)
			g.charge.queue_free()
			g.charge = null
		return
	if mission.kind == "gun":
		if g.charge != null and is_instance_valid(g.charge):
			g.charge.queue_free()
		g.charge = _charge_box(g.at, 1.7) if off else null
		return
	var col := RUNS if not off else STANDS
	(g.glow as StandardMaterial3D).albedo_color = col
	(g.glow as StandardMaterial3D).emission = col
	(g.lamp as OmniLight3D).create_tween().tween_property(g.lamp, "light_energy", 0.0 if off else 1.5, 0.7)
	Sfx.play_at("power_down" if off else "power_up", g.node, 0.0, 0.02)
	if off:
		Sfx.fade_out(g.get("hum"), 1.2)
		g.hum = null
	elif g.get("hum") == null:
		g.hum = Sfx.loop_at("gen_hum", g.node, 0.0, 5.0, 26.0)
	if wrecked:
		var eye: Vector3 = (view.camera.global_position - g.at).normalized()
		view.fx.sparks(g.at + eye * 1.4 + Vector3(0, 1.5, 0), Vector3.UP, 40, Color(1.0, 0.75, 0.35), 2.0)
		view.fx.explosion(g.at + eye * 1.5 + Vector3(0, 1.3, 0), 0.8, Color(1.0, 0.72, 0.38), false)
		Sfx.play_at("boom_grenade", g.node, -3.0, 0.08, 1.15)
		view.fx.smoke_over(g.node, Vector3(0, 2.2, 0))


# ================================================================ the town (CityView)

func blow_bridge(hits: Array) -> float:
	for g in _gens:
		if g.charge != null and is_instance_valid(g.charge):
			view.after(0.9, (g.charge as Node3D).queue_free)
	return city.blow_bridge(hits)


func tank_aims(t: Dictionary, c: Vector2i) -> void:
	city.tank_aims(t, c)


func tank_fires(gun: Dictionary, c: Vector2i, cells: Array, hits: Array) -> float:
	return city.tank_fires(gun, c, cells, hits)


func sticky(u: Dictionary, t: Dictionary, h: Dictionary) -> float:
	return city.sticky(u, t, h)


func post_state(taken: int, of: int) -> void:
	city.post_state(taken, of)


# ================================================================ the siege gun

## Where a charge goes on it: on its deck, or on the turntable (its corner
## tiles reach out over the edge).
func _charge_point(r: Rect2i) -> Dictionary:
	if city != null:
		var hung := city.charge_at(r)
		return {"node": null, "at": hung, "ring": null, "core": null, "on": true, "spin": 0.0, "charge": _charge_box(hung, 1.5)}
	var mid := _mid(mission.guns[0].rect)
	var at: Vector3 = mid + (view.cell_pos(r.position) - mid) * 0.72
	var up := 0.27 if absf(at.z - mid.z) < 0.5 else 0.125
	return {"node": null, "at": Vector3(at.x, mid.y + up * SIEGE + 0.26, at.z), "ring": null, "core": null, "on": true, "spin": 0.0, "charge": null}


## The gun beside the ground that has to be held: a burning wreck, or still
## firing if the job before this one went wrong.
func _siege_gun_at(r: Rect2i, standing: bool) -> void:
	var g := _gun(r)
	_guns.append(g)
	if standing or not g.has("body"):
		return
	g.wreck = true
	var big := float(g.big)
	# (Its barrel lies across the picture, so that you see what it was.)
	(g.turn as Node3D).rotation = Vector3(-0.1, -1.9, 0.12)
	(g.turn as Node3D).position.y = -0.1
	(g.barrel as Node3D).rotation.x = _droop(g)
	# (Blown open on the side you look at it from.)
	_gut(g.body, Vector3(0.25, 0.4, 0.88).normalized(), big)
	_burn(g.node, big)
	view.scar(g.at, 5.5 * big, "crater")


# ================================================================ the shield

## Their energy shield over a piece of the field. Blaster bolts stop at it from
## both sides, men walk through (Mission.shielded has the rules).
const DOME_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(0.35, 0.7, 1.0);
uniform float power = 1.0;
uniform vec4 hit = vec4(0.0, 1.0, 0.0, 9.0);   // where (a direction), and how long ago
varying vec3 at;
void vertex() { at = normalize(VERTEX); }
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = pow(1.0 - face, 2.2);
	// Six-sided cells, thin lines only.
	vec2 p = vec2(atan(at.x, at.z) * 7.0, asin(clamp(at.y, -1.0, 1.0)) * 7.0);
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	float net = smoothstep(0.455, 0.5, max(dot(g, normalize(s)), g.x)) * smoothstep(0.96, 0.7, at.y);
	float wave = 0.6 + 0.4 * sin(TIME * 1.7 - at.y * 9.0);
	float d = acos(clamp(dot(at, normalize(hit.xyz)), -1.0, 1.0));
	float ring = exp(-pow((d - hit.w * 0.9) * 14.0, 2.0)) * exp(-hit.w * 3.0) + exp(-d * d * 90.0) * exp(-hit.w * 6.0);
	float foot = exp(-max(at.y, 0.0) * 9.0);
	float glow = edge * 0.42 + net * (0.1 + 0.16 * wave) + foot * 0.22 + 0.03 + ring * 1.5;
	ALBEDO = col * glow * power * (FRONT_FACING ? 1.0 : 0.4);
}
"
const DOME_COL := Color(0.35, 0.7, 1.0)

var _dome: MeshInstance3D
var _dome_mat: ShaderMaterial
var _dome_foot: StandardMaterial3D
var _hit_at := Vector3.UP
var _hit_t := 9.0


func _raise_shield(d: Dictionary) -> void:
	var a: Vector3 = view.cell_pos(Vector2i.ZERO)
	var at := a + Vector3(d.mid.x, 0, d.mid.y) * BattleView.CELL
	at.y = view.ground_height(at.x, at.z)
	var r := float(d.r) * BattleView.CELL      # (the line runs where Mission.under has it)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 72
	ball.rings = 36
	_dome_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DOME_SHADER
	_dome_mat.shader = sh
	_dome_mat.set_shader_parameter("col", DOME_COL)
	_dome = MeshInstance3D.new()
	_dome.mesh = ball
	_dome.scale = Vector3(r, r * 0.86, r)
	_dome.position = at
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.material_override = _dome_mat
	add_child(_dome)
	# Where it meets the ground, so that nobody has to guess which tiles are inside.
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	for i in n:
		var p := Vector2(at.x, at.z) + Vector2.from_angle(TAU * i / n) * r
		var q := Vector2(at.x, at.z) + Vector2.from_angle(TAU * (i + 1) / n) * r
		_band(im, p, q, 0.12, Color(DOME_COL.lightened(0.3), 0.95))
	im.surface_end()
	var foot := MeshInstance3D.new()
	foot.mesh = im
	_dome_foot = _flat_mat()
	foot.material_override = _dome_foot
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foot)


func shield_up() -> bool:
	return _dome != null and not mission.dome.is_empty()


## Does a bolt from here to there meet it?
func stops(from: Vector3, to: Vector3) -> bool:
	return shield_up() and skin(from, to).distance_to(to) > 0.01


## Where that is.
func skin(from: Vector3, to: Vector3) -> Vector3:
	var back := _dome.global_transform.affine_inverse()
	var a := back * from
	var d := back * to - a
	var b := a.dot(d)
	var disc := b * b - d.length_squared() * (a.length_squared() - 1.0)
	if disc < 0.0:
		return to
	for s: float in [-1.0, 1.0]:
		var t := (-b + s * sqrt(disc)) / d.length_squared()
		if t > 0.0 and t < 1.0:
			return from.lerp(to, t)
	return to


func shield_hit(at: Vector3) -> void:
	if _dome != null:
		_hit_at = (_dome.global_transform.affine_inverse() * at).normalized()
		_hit_t = 0.0


## It flickers and goes out.
func drop_dome() -> void:
	if _dome == null:
		return
	var dome := _dome
	var mat := _dome_mat
	var foot := _dome_foot
	_dome = null
	Sfx.play("shield_down", 1.0, 0.0, 0.7)
	var tw := dome.create_tween()
	var was := 1.0
	for p in [[2.4, 0.1], [0.25, 0.12], [1.7, 0.07], [0.15, 0.16], [0.9, 0.05], [0.0, 0.5]]:
		tw.tween_method(func(x: float):
			mat.set_shader_parameter("power", x)
			foot.albedo_color.a = clampf(x, 0.0, 1.0), was, float(p[0]), float(p[1]))
		was = p[0]
	tw.tween_callback(dome.queue_free)


## The projector has been shot to pieces, and the shield goes with it.
func drop_shield(v: Dictionary) -> void:
	var at: Vector3 = (v.node as Node3D).position
	var eye: Vector3 = (view.camera.global_position - at).normalized()
	(v.rig as ProjectorRig).set_eye(Color("1a1a1a"))
	view.fx.explosion(at + eye * 2.0 + Vector3(0, 1.4, 0), 1.6, Color(0.7, 0.85, 1.0), false)
	view.fx.sparks(at + eye * 1.6 + Vector3(0, 1.8, 0), Vector3.UP, 50, Color(0.6, 0.85, 1.0), 2.4)
	view.fx.crackle(at + eye * 1.8 + Vector3(0, 1.6, 0), 9, 2.6)
	view.after(0.35, func():
		view.fx.explosion(at + eye * 1.6 + Vector3(0.9, 2.0, 0.3), 1.1, Color(1.0, 0.72, 0.38), false))
	Sfx.play_at("boom_big", v.node, -2.0, 0.08)
	view.fx.smoke_over(v.node, Vector3(0, 2.4, 0))
	view.after(0.25, drop_dome)


# ================================================================ the cannons

## Their flak cannon: the upper half of an orbital gun platform, dug in.
func _gun(r: Rect2i) -> Dictionary:
	var at := _mid(r)
	var node := Node3D.new()
	node.position = at
	add_child(node)
	# A real one, on its own mount. It turns and lifts to fire.
	var big := EnvProps.scene_part("field/big_gun.glb", "big_gun")
	if big != null:
		var k := BIG_GUN if r.size.x < FieldMap.SIEGE_GUN.x else SIEGE
		big.scale = Vector3.ONE * k
		node.add_child(big)
		var turn: Node3D = big.find_child("Turn", true, false)
		var barrel := big.find_child("Barrel", true, false) as MeshInstance3D
		var tip := Vector3(0, 0, 1)
		for p in barrel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if (p as Vector3).dot(Vector3(0, 0.6, 0.8)) > tip.dot(Vector3(0, 0.6, 0.8)):
				tip = p
		turn.rotation.y = randf_range(-2.6, -1.0)
		return {"node": node, "at": at, "charge": null, "wreck": false, "foot": null, "body": big, "turn": turn, "barrel": barrel, "tip": tip, "big": k / BIG_GUN}
	var m := Models.load_model(["res://assets/models/platform.glb"])
	if m != null:
		var k := GUN_W / 16.0
		m.scale = Vector3.ONE * k
		m.position.y = GUN_SUNK * k
		EnvProps.tint(m, Color(0.78, 0.68, 0.55))
		var turn := Node3D.new()
		turn.name = "Turn"
		turn.rotation.y = randf_range(-0.6, 0.6)
		turn.add_child(m)
		node.add_child(turn)
	# A footing, so it stands on something.
	var foot := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.95
	cy.bottom_radius = 2.15
	cy.height = 0.5
	cy.radial_segments = 8
	foot.mesh = cy
	foot.material_override = Models.mat(Color("4d4940"), 0.3, 0.75)
	foot.rotation.y = PI / 8
	foot.position.y = 0.1
	node.add_child(foot)
	return {"node": node, "at": at, "charge": null, "wreck": false, "foot": foot}


## The cannons fire at the fleet now and then: what you came for.
func _fire(g: Dictionary) -> void:
	if g.has("barrel"):
		_fire_big(g)
		return
	var from: Vector3 = g.at + Vector3(0, 3.0, 0)
	var to := from + Vector3(randf_range(-14, 14), 60, randf_range(-26, -8))
	var way := (to - from).normalized()
	for i in 2:
		view.after(i * 0.16, func():
			if g.wreck:
				return
			HeavyBolt.muzzle(view.fx, from + Vector3(0.3 * (i * 2 - 1), 0.2, 0), way, true, 0.36)
			HeavyBolt.shot(view.fx, from, to, true, "air", 0.42, 0.8, 0.0, false))
	Sfx.play_at("tank_cannon", g.node, -12.0, 0.08)


## It swings round and up, and lets off three.
func _fire_big(g: Dictionary) -> void:
	var turn: Node3D = g.turn
	var barrel: Node3D = g.barrel
	var tip: Vector3 = g.tip
	var lift := -(deg_to_rad(randf_range(52, 66)) - atan2(tip.y, tip.z))
	var yaw := turn.rotation.y + clampf(angle_difference(turn.rotation.y, PI + randf_range(-0.8, 0.8)), -1.2, 1.2)
	var tw := turn.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(turn, "rotation:y", yaw, 1.3)
	tw.tween_property(barrel, "rotation:x", lift, 1.3)
	var home: Vector3 = g.get("home", barrel.position)
	g["home"] = home
	for i in 3:
		view.after(1.5 + i * 0.28, func():
			if g.wreck:
				return
			var from := barrel.to_global(tip)
			var way := (from - barrel.global_position).normalized()
			HeavyBolt.muzzle(view.fx, from, way, true, 0.42)
			HeavyBolt.shot(view.fx, from, from + way * 80.0, true, "air", 0.5, 0.9, 0.0, false)
			# The barrel jumps back and slides home.
			barrel.position = home + barrel.basis * tip.normalized() * -0.28
			barrel.create_tween().tween_property(barrel, "position", home, 0.22).set_ease(Tween.EASE_OUT)
			Sfx.play_at("tank_cannon", g.node, -12.0, 0.08))


## A charge sits on a cannon and blinks (or has been pulled off).
func set_charge(i: int, on: bool) -> void:
	var g: Dictionary = _guns[i]
	if g.charge != null and is_instance_valid(g.charge):
		g.charge.queue_free()
	g.charge = null
	if not on:
		return
	var side := -1.0 if g.at.x > 0.0 else 1.0
	g.charge = _charge_box(g.at + Vector3(side * 1.75, 0.9, 0.3))


func _charge_box(at: Vector3, size := 1.0) -> Node3D:
	var c := Node3D.new()
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.3, 0.2)
	box.mesh = bm
	box.material_override = Models.mat(Color("2d2f33"), 0.5, 0.5)
	c.add_child(box)
	var lamp := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.07
	sp.height = 0.14
	lamp.mesh = sp
	lamp.material_override = Models.glow(COLS.red, 1.0)
	lamp.position = Vector3(0, 0.19, 0.05)
	c.add_child(lamp)
	var light := OmniLight3D.new()
	light.light_color = COLS.red
	light.omni_range = 4.0
	light.position = Vector3(0, 0.5, 0.4)
	c.add_child(light)
	c.position = at
	c.rotation.y = PI / 2
	c.scale = Vector3.ONE * size
	add_child(c)
	var tw := c.create_tween().set_loops()
	tw.tween_callback(func():
		lamp.visible = true
		light.light_energy = 2.2
		if c.is_visible_in_tree():       # (the field is only put away when the fight is over)
			Sfx.play_at("charge_beep", c, 0.0, 0.0))
	tw.tween_interval(0.12)
	tw.tween_callback(func():
		lamp.visible = false
		light.light_energy = 0.0)
	tw.tween_interval(0.68)
	return c


## The charge goes off. Returns how long it is worth watching.
func blow(i: int, hits: Array) -> float:
	var g: Dictionary = _guns[i]
	var at: Vector3 = g.at
	var big := float(g.get("big", 1.0))      # (the siege gun goes up with everything on it)
	view.look_at_place(at, 21.0 if big < 1.5 else 31.0, 42.0)
	view.after(0.9, func():
		set_charge(i, false)
		for p in _gens:
			if p.get("charge") != null and is_instance_valid(p.charge):
				p.charge.queue_free()
		drop_dome()
		g.wreck = true
		# Round the gun rather than inside it, where nobody would see it.
		var eye: Vector3 = (view.camera.global_position - at).normalized()
		view.fx.explosion(at + eye * 2.6 * big + Vector3(0, 0.4, 0), 1.9 * big, Color(1.0, 0.72, 0.38), false)
		view.fx.flash(at + Vector3(0, 2.0 * big, 0), Color(1.0, 0.8, 0.5), 14.0, 22.0 * big, 0.5)
		for k in 7:
			var a := TAU * k / 7.0
			var off := Vector3(cos(a) * 1.7, randf_range(0.6, 3.0), sin(a) * 1.7) * big
			view.after(randf() * 0.25, func():
				view.fx._pop("fire", at + off + eye * 1.4, Color(1.0, randf_range(0.45, 0.75), 0.25, 1.0), 1.6 * big, randf_range(4.0, 6.0) * big, randf_range(0.4, 0.7)))
		for k in 4:
			view.after(0.15 + k * 0.3, func():
				view.fx.puff(at + Vector3(0, 1.4 + k * 0.7 * big, 0), 8, Color(0.12, 0.11, 0.1, 0.8), 2.4 * big, 3.4, 2.8))
		Sfx.play_at("boom_big", g.node, 0.0 if big < 1.5 else 2.0, 0.06)
		view._blown(at, hits)
		view._shatter(at, 4.0 * big)
		view.scar(at, 5.5 * big, "crater")
		var turn: Node3D = g.turn if g.has("turn") else g.node.get_node_or_null("Turn")
		if turn != null:
			# The gun jumps off its mount and comes down crooked, burnt black.
			_gut(g.get("body", turn), eye, big)
			_plates(at, eye, big)
			if g.foot != null:
				(g.foot as MeshInstance3D).material_override = Models.mat(Color("1b1715"), 0.1, 0.95)
			var tw: Tween = turn.create_tween()
			tw.tween_property(turn, "position:y", 1.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(turn, "rotation:x", randf_range(-0.5, -0.3) if big < 1.5 else -0.1, 0.5)
			tw.parallel().tween_property(turn, "rotation:z", randf_range(-0.4, 0.4) if big < 1.5 else 0.12, 0.5)
			if big > 1.5:
				tw.parallel().tween_property(g.barrel, "rotation:x", _droop(g), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(turn, "position:y", -0.75 if g.foot != null else -0.12, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_burn(g.node, big))
	view.after(1.3, func():
		var eye: Vector3 = (view.camera.global_position - at).normalized()
		view.fx.explosion(at + eye * 2.0 * big + Vector3(0.6, 1.8, -0.4) * big, 1.3 * big, Color(1.0, 0.72, 0.38), false)
		view.fx.sparks(at + eye * 1.5 + Vector3(0, 1.6, 0), Vector3.UP, 40, Color(1.0, 0.7, 0.3), 2.2))
	return 3.0


const WRECK := preload("res://scripts/battle/wreck.gdshader")

## Its shell is blown open towards `eye` (so that you see it) and burnt black.
func _gut(turn: Node3D, eye: Vector3, big := 1.0) -> void:
	var worn := Color(0.78, 0.68, 0.55) if turn.name == "Turn" else Color(0.8, 0.8, 0.8)
	for n in turn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var size := mi.global_transform.basis.get_scale().x
		var out := ((eye * Vector3(1, 0, 1)).normalized() * 1.5 + Vector3(0.45, 1.75, 0.0)) * big
		var burst := mi.global_transform.affine_inverse() * (turn.global_position + out)
		for s in mi.mesh.get_surface_count():
			var was := mi.mesh.surface_get_material(s) as BaseMaterial3D
			var m := ShaderMaterial.new()
			m.shader = WRECK
			if was != null:
				m.set_shader_parameter("plating", was.albedo_texture)
				m.set_shader_parameter("paint", was.albedo_color * worn)
			m.set_shader_parameter("burst", burst)
			# (Of the siege gun more stays standing: it is twice the size.)
			m.set_shader_parameter("reach", (2.1 if big < 1.5 else 1.15 * big) / size)
			if big > 1.5:
				m.set_shader_parameter("black", 0.5)
				m.set_shader_parameter("eaten", 0.62)
			m.set_shader_parameter("size", size)
			m.set_shader_parameter("heat", 2.2)
			mi.set_surface_override_material(s, m)
			mi.create_tween().tween_property(m, "shader_parameter/heat", 0.55, 7.0).set_trans(Tween.TRANS_SINE)


## How far the big one's barrel comes down: just above level.
func _droop(g: Dictionary) -> float:
	return atan2(g.tip.y, g.tip.z) - deg_to_rad(14.0)


## Torn armour that comes down round it.
func _plates(at: Vector3, eye: Vector3, big := 1.0) -> void:
	var mat := Models.mat(Color("241f1c"), 0.25, 0.85)
	for k in 9:
		var p := MeshInstance3D.new()
		var q: Mesh = PrismMesh.new() if k % 3 == 0 else BoxMesh.new()
		q.set("size", Vector3(randf_range(0.25, 0.7), 0.05, randf_range(0.2, 0.55)) if k % 3 != 0 else Vector3(randf_range(0.3, 0.7), randf_range(0.3, 0.6), 0.05))
		p.mesh = q
		p.material_override = mat
		add_child(p)
		var a := atan2(eye.x, eye.z) + randf_range(-2.0, 2.0)
		var far := randf_range(2.1, 4.2) * big
		var to := at + Vector3(sin(a) * far, 0, cos(a) * far)
		to.y = view.ground_height(to.x, to.z) + 0.04
		var from := at + Vector3(sin(a) * 1.2, 1.6, cos(a) * 1.2)
		var up := randf_range(1.2, 2.6)
		var spin := Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9))
		var lie := Vector3(PI / 2 if k % 3 == 0 else randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
		p.position = from
		p.create_tween().tween_method(func(t: float):
			p.position = from.lerp(to, t) + Vector3(0, 4.0 * up * t * (1.0 - t), 0)
			p.rotation = lie + spin * (1.0 - t), 0.0, 1.0, randf_range(0.6, 0.95))


## A wreck this size burns until the fight is over: flames that lick up and a
## column of black smoke you can see from the other end of the field.
func _burn(on: Node3D, big := 1.0) -> void:
	Sfx.loop_at("fire_loop", on, linear_to_db(clampf(big, 0.6, 1.6)), 5.0, 30.0)
	for k in 2:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * (0.9 if k == 0 else 1.7) * big
		p.mesh = q
		var mat: StandardMaterial3D = view.fx.paint("fire" if k == 0 else "smoke_b", Color(1.0, 0.62, 0.28, 1.0) if k == 0 else Color(0.07, 0.07, 0.07, 1.0), k == 0)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		p.material_override = mat
		p.amount = 10 if k == 0 else 22
		p.lifetime = 0.8 if k == 0 else 4.2
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(1.0, 0.15, 1.0) * big
		p.direction = Vector3.UP
		p.spread = 8.0
		p.gravity = Vector3.ZERO if k == 0 else Vector3(0.35, 0.25, 0.0)
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 1.5
		p.angle_max = 360.0 if k == 1 else 25.0
		var grow := Curve.new()
		grow.max_value = 2.0
		grow.add_point(Vector2(0, 0.5 if k == 1 else 1.0))
		grow.add_point(Vector2(1, 1.9 if k == 1 else 0.3))
		p.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.0))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		fade.add_point(0.18, Color(1, 1, 1, 0.85 if k == 0 else (0.55 if big < 1.5 else 0.36)))
		p.color_ramp = fade
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = Vector3(0, 1.7 if k == 0 else (2.2 if big < 1.5 else 3.0), 0) * big
		on.add_child(p)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.55, 0.25)
	glow.omni_range = 7.0 * big
	glow.light_energy = 1.6
	glow.position = Vector3(0, 3.0, 0) * lerpf(1.0, big, 0.6)
	on.add_child(glow)
	var tw := glow.create_tween().set_loops()
	for e: float in [2.1, 1.2, 1.8, 1.4]:
		tw.tween_property(glow, "light_energy", e * big, 0.13)


## The cell door is blown in: both leaves come off and land inside.
func breach(d: Dictionary, from: Vector3) -> void:
	var mid: Vector3 = ((d.left as Node3D).global_position + (d.right as Node3D).global_position) / 2.0
	var at := Vector3(mid.x, view.ground_height(mid.x, mid.z) + 1.1, mid.z)
	d.blown = true
	var way := (at - from) * Vector3(1, 0, 1)
	# (Straight through the door, whichever side he stands on.)
	var through: Vector3 = (d.left as Node3D).global_transform.basis.z.normalized()
	if through.dot(way) < 0.0:
		through = -through
	view.after(0.35, func():
		view.fx.explosion(at - through * 0.35, 0.8, Color(1.0, 0.72, 0.38), false)
		for k in 2:
			var leaf: Node3D = d.left if k == 0 else d.right
			var to := leaf.global_position + through * randf_range(0.8, 1.2)
			to.y = view.ground_height(to.x, to.z) + 0.12 + 0.07 * k
			var spin := leaf.global_transform.basis.x.normalized()
			var lie := Basis(spin, (PI / 2) * (1.0 if through.dot(leaf.global_transform.basis.z) > 0.0 else -1.0)) * leaf.global_transform.basis.orthonormalized()
			lie = Basis(Vector3.UP, randf_range(-0.5, 0.5)) * lie
			var tw := leaf.create_tween().set_parallel(true)
			tw.tween_property(leaf, "global_position", to, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(leaf, "quaternion", ((leaf.get_parent() as Node3D).global_transform.basis.orthonormalized().inverse() * lie).get_rotation_quaternion(), 0.42)
		view.fx.crackle(at, 5, 0.5)
		Sfx.play_from("boom_grenade", self, at, -1.0, 0.1, 1.1))


# ================================================================ marks

## Shows mission.marks(): only built anew when something about them changed.
func set_goals(list: Array) -> void:
	var sig := str(list)
	if sig == _sig:
		return
	_sig = sig
	if _marks != null:
		_marks.queue_free()
	_marks = Node3D.new()
	add_child(_marks)
	_names.clear()
	_spin.clear()
	_pulse.clear()
	_rims.clear()
	for m in list:
		var col: Color = COLS.get(String(m.col), COLS.blue)
		match String(m.kind):
			"zone":
				_zone(m.rect, col, String(m.text))
			"trench":
				_rim(m.cells, col, RIM_COLS.get(String(m.col), RIM_COLS.blue), String(m.text))
				_urgent = String(m.col) == "red"
			"gun":
				_pointer(_mid(m.rect) + Vector3(0, 4.6, 0), col, String(m.text))
			"spot":
				var foot: Vector3 = view.cell_pos(m.cell)
				if city != null and foot.y < -1.0:
					foot = city.charge_at(Rect2i(m.cell, Vector2i.ONE)) - Vector3(0, 1.9, 0)      # (it hangs over the water)
				_pointer(foot + Vector3(0, 3.6 + float(m.get("up", 0.0)), 0), col, String(m.text))
			"edge":
				_edge(String(m.side), col, String(m.text))


## A landing zone: its edge drawn on the ground, corner lamps, and a thin
## column of light over the middle you can find from anywhere.
func _zone(r: Rect2i, col: Color, text: String) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = view.CELL * 0.5
	var a: Vector3 = view.cell_pos(r.position)
	var b: Vector3 = view.cell_pos(r.end - Vector2i.ONE)
	var x0 := a.x - h + 0.08
	var x1 := b.x + h - 0.08
	var z0 := a.z - h + 0.08
	var z1 := b.z + h - 0.08
	var w := 0.16
	_band(im, Vector2(x0, z0), Vector2(x1, z0), w, Color(col, 0.9))
	_band(im, Vector2(x0, z1), Vector2(x1, z1), w, Color(col, 0.9))
	_band(im, Vector2(x0, z0), Vector2(x0, z1), w, Color(col, 0.9))
	_band(im, Vector2(x1, z0), Vector2(x1, z1), w, Color(col, 0.9))
	# Slanted stripes just inside the edge, like a pad's.
	var n := int((x1 - x0) / 0.85)
	for i in n:
		var x := lerpf(x0, x1, (i + 0.25) / n)
		for z in [z0 + 0.42, z1 - 0.42]:
			_band(im, Vector2(x, z - 0.2), Vector2(x + 0.34, z + 0.2), 0.14, Color(col, 0.4))
	im.surface_end()
	_lie(im)
	for p in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		_lamp_at(p, col)
	var mid := _mid(r)
	if city != null and city.kind == "square":
		_label(mid + Vector3(0, 4.7, 0), text, col)      # (over the emblem, which is mark enough)
		return
	_beam(mid, col)
	_label(mid + Vector3(0, 3.4, 0), text, col)


const RIM := 0.72             # metres from a trench's wall to that line: just past the sandbags

## A trench to take or to hold: a line on the earth along both sides of it that
## goes round every corner, with a lamp where it turns, open where other trenches
## run into this one. While the ground is drawn that a man can walk to, it is
## thin, in dashes and faint, and goes across those as well (unless it is red).
func _rim(cells: Array, col: Color, pale: Color, text: String) -> void:
	var dug: Trenches = mission.b.trench
	var half := Trenches.CELL * 0.5
	var whole := ImmediateMesh.new()
	var dashes := ImmediateMesh.new()
	whole.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	dashes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in cells:
		for d: Vector2i in Trenches.DIRS4:
			var along := Vector2(d.y, d.x)
			if dug.has(c + d):
				if not cells.has(c + d):
					var across := dug.mid(c) + Vector2(d) * (half + RIM)
					_dashed(dashes, across - along * half, across + along * half, 0.08, pale)
				continue
			var ends: Array[Vector2] = []
			for s: float in [-1.0, 1.0]:
				var next := c + Vector2i(along * s)
				# (On round an outer corner, short of an inner one.)
				var far := half + RIM if not dug.has(next) else (half - RIM if dug.has(next + d) else half)
				ends.append(dug.mid(c) + Vector2(d) * (half + RIM) + along * s * far)
				if not dug.has(next) and d.x != 0:
					_lamp_at(ends[-1], col)
			_band(whole, ends[0], ends[1], 0.16, Color(pale, 0.9))
			_dashed(dashes, ends[0], ends[1], 0.08, pale)
	for im: ImmediateMesh in [whole, dashes]:
		im.surface_end()
		_lie(im)
		_rims.append(_pulse.pop_back()[0])
	_show_rims()
	var mid: Vector2i = cells.reduce(func(a, b): return b if absi(b.y - dug.rows / 2) < absi(a.y - dug.rows / 2) else a)
	var at := Vector3(dug.mid(mid).x, 0.0, dug.mid(mid).y)
	_beam(at, col)
	# (its name beside it, clear of what stands over the men in it: on the side away from the middle of the field)
	var out := 1 if mid.x * 2 > dug.cols else -1
	if dug.has(mid + Vector2i(out, 0)) or dug.has(mid + Vector2i(out * 2, 0)):
		out = -out
	at.x += out * 3.3
	at.y = view.ground_height(at.x, at.z) + 0.9
	_label(at, text, col)


## A band in dashes, half a metre and a bit from one to the next.
func _dashed(im: ImmediateMesh, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 0.57))
	for i in n:
		_band(im, a.lerp(b, (i + 0.2) / n), a.lerp(b, (i + 0.8) / n), w, Color(col, 0.9))


func _show_rims() -> void:
	for i in _rims.size():
		var much := 1.0 - _steps_aside if i % 2 == 0 else _steps_aside * 0.42
		(_rims[i] as StandardMaterial3D).albedo_color.a = much * (0.75 + 0.25 * sin(_t * 2.6) * (1.0 - _steps_aside))


## Droids are on their way in from this side: a row of arrows along it, pointing
## onto the field.
func _edge(side: String, col: Color, text: String) -> void:
	var c: int = view._grid.size()
	var r: int = view._grid[0].size()
	var a: Vector3
	var b: Vector3
	var way: Vector2
	match side:
		"left":
			a = view.cell_pos(Vector2i(0, 0))
			b = view.cell_pos(Vector2i(0, r - 1))
			way = Vector2(1, 0)
		"top":
			a = view.cell_pos(Vector2i(0, 0))
			b = view.cell_pos(Vector2i(c - 1, 0))
			way = Vector2(0, 1)
		"bottom":
			a = view.cell_pos(Vector2i(0, r - 1))
			b = view.cell_pos(Vector2i(c - 1, r - 1))
			way = Vector2(0, -1)
		_:
			a = view.cell_pos(Vector2i(c - 1, 0))
			b = view.cell_pos(Vector2i(c - 1, r - 1))
			way = Vector2(-1, 0)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(3, int(a.distance_to(b) / 3.4))
	var along := way.orthogonal()
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var tip := Vector2(p.x, p.z) + way * 0.35
		for back: float in [0.0, 0.55]:
			var at := tip - way * back
			var k := 0.95 if back == 0.0 else 0.5
			_band(im, at, at - way * 0.6 + along * 0.6, 0.2, Color(col, k))
			_band(im, at, at - way * 0.6 - along * 0.6, 0.2, Color(col, k))
	im.surface_end()
	_lie(im)
	var mid := (a + b) * 0.5
	_label(Vector3(mid.x, view.ground_height(mid.x, mid.z) + 2.6, mid.z), text, col)


## Lines drawn on the ground, that breathe.
func _lie(im: ImmediateMesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := _flat_mat()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.add_child(mi)
	_pulse.append([mat, 1.0])


func _lamp_at(p: Vector2, col: Color) -> void:
	var lamp := MeshInstance3D.new()
	lamp.mesh = _beacon(col, 2.6)
	lamp.position = Vector3(p.x, view.ground_height(p.x, p.y), p.y)
	_marks.add_child(lamp)


static var _beacons := {}

## A steel post, knee-high, with a ring of lamps under its cap.
static func _beacon(col: Color, power: float) -> ArrayMesh:
	var key := "%s%.1f" % [col.to_html(), power]
	if _beacons.has(key):
		return _beacons[key]
	var h := RangeKit.Heap.new([])
	var steel := ShipKit.metal(LampKit.STEEL, 0.4, 0.5, "satin")
	var cap := ShipKit.metal(LampKit.DARK, 0.4, 0.5, "satin")
	for part: Array in [[0.115, 0.13, 0.05, 0.025, cap], [0.075, 0.085, 0.24, 0.16, steel], [0.060, 0.060, 0.09, 0.32, cap], [0.055, 0.098, 0.035, 0.375, cap]]:
		var ring := CylinderMesh.new()
		ring.top_radius = part[0]
		ring.bottom_radius = part[1]
		ring.height = part[2]
		ring.radial_segments = 20
		ring.rings = 0
		h.add(ring, Transform3D(Basis.IDENTITY, Vector3(0, part[3], 0)), part[4])
	LampKit.hoop(h, Transform3D(LampKit.FLAT, Vector3(0, 0.318, 0)), 0.066, col, power, {"out": true, "each": 0.058, "wide": 0.050, "high": 0.012, "collar": 0.003, "throw": 0.0})
	_beacons[key] = h.one()
	return _beacons[key]


func _flat_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A strip along the ground from a to b (x, z), w wide, that follows it.
func _band(im: ImmediateMesh, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var side := (b - a).normalized().orthogonal() * w * 0.5
	var n := maxi(1, int((b - a).length() / 0.8))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var v := []
		for c in [p - side, p + side, q + side, q - side]:
			v.append(Vector3(c.x, view.ground_height(c.x, c.y) + 0.07, c.y))
		for k in [0, 1, 2, 0, 2, 3]:
			im.surface_set_color(col)
			im.surface_add_vertex(v[k])


func _beam(at: Vector3, col: Color) -> void:
	var b := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.13
	cy.height = 16.0
	cy.radial_segments = 12
	cy.cap_top = false
	cy.cap_bottom = false
	b.mesh = cy
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.7))
	g.gradient = gr
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 0.5)     # (a cylinder's side uses the upper half of its picture)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col, 0.4)
	m.albedo_texture = g
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = at + Vector3(0, 8.0, 0)
	_marks.add_child(b)
	_pulse.append([m, 0.4])


## A turning diamond over what you are after.
func _pointer(at: Vector3, col: Color, text: String) -> void:
	var d := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.26
	pm.height = 0.8
	pm.radial_segments = 4
	pm.rings = 1
	d.mesh = pm
	var m := Models.glow(col, 1.0)
	m.emission_energy_multiplier = 1.8
	m.no_depth_test = true
	d.material_override = m
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.position = at
	_marks.add_child(d)
	_spin.append([d, at.y])
	if text != "":
		_label(at + Vector3(0, 0.75, 0), text, col)


func _label(at: Vector3, text: String, col: Color) -> void:
	if text != "":
		_names.append({"id": "goal%d" % _names.size(), "at": at, "cell": Vector2i(-99, -99), "text": text, "icon": "", "col": col, "goal": true})


## The names of the marks, for PlaceTags.
func places() -> Array:
	return _names if _marks != null and _marks.visible else []


func _process(delta: float) -> void:
	_t += delta
	var breath := 0.75 + 0.25 * sin(_t * 2.6)
	for p in _pulse:
		(p[0] as StandardMaterial3D).albedo_color.a = float(p[1]) * breath
	if not _rims.is_empty():
		_steps_aside = move_toward(_steps_aside, float(view.moves_shown and not _urgent), delta * 5.0)
		_show_rims()
	if _dome != null:
		_hit_t += delta
		_dome_mat.set_shader_parameter("hit", Vector4(_hit_at.x, _hit_at.y, _hit_at.z, _hit_t))
	for g in _gens:
		g.spin = move_toward(float(g.spin), 1.0 if g.on else 0.0, delta * 0.5)
		if g.ring != null:
			(g.ring as Node3D).rotation.y += delta * 0.8 * float(g.spin)
			(g.core as Node3D).rotation.y -= delta * 2.2 * float(g.spin)
	if _ship != null:
		_ghost(_in_the_way())
	for s in _spin:
		if is_instance_valid(s[0]):
			s[0].rotation.y = _t * 1.6
			s[0].position.y = float(s[1]) + sin(_t * 2.2) * 0.12
	# In the aim view and during the landing the marks would be in the way.
	if _marks != null:
		_marks.visible = not view.aim.active() and not view.landing() and not _home
	if view.landing():
		return
	_shot_in -= delta
	if _shot_in <= 0.0:
		_shot_in = randf_range(5.0, 11.0)
		var up := _guns.filter(func(g): return not g.wreck)
		if not up.is_empty():
			_fire(up.pick_random())


# ================================================================ the way home

## Does it end with the gunship, or with a look at what they came for?
func comes_down() -> bool:
	return mission.zone.size != Vector2i.ZERO and mission.kind != "cells"     # (they still have a landing zone to get to)


## The mission is won: the gunship comes down on the zone. Returns how much
## longer that is worth watching than the usual cheer.
func pick_up() -> float:
	if not comes_down():
		return 0.0
	if not mission.line.is_empty():
		return _gunships()
	var at := _mid(mission.zone)
	_home = true
	if mission.kind == "post":
		# (The square is yours: it's about the sign over the post, not about going home.)
		view.look_at_place(at, 15.0, 27.0)
		return 1.6
	view.look_at_place(at, 21.0, 30.0)
	var laat: Node3D = view._air_model(view.LAAT_MODELS, 10.5, view.LAAT_TURN)
	if laat == null:
		return 0.0
	add_child(laat)
	var side := -1.0 if at.x < 0.0 else 1.0
	var hover := at + Vector3(0, 2.7, 0)
	laat.position = hover + Vector3(side * 46.0, 20.0, -20.0)
	laat.look_at(Vector3(hover.x, laat.position.y - 4.0, hover.z), Vector3.UP, true)
	Sfx.play("laat_pass", -4.0)
	var way := laat.rotation.y
	var tw := laat.create_tween()
	tw.tween_property(laat, "position", hover + Vector3(0, 5.0, 0), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(laat, "rotation:x", deg_to_rad(-9.0), 1.6)
	tw.tween_property(laat, "position", hover, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(laat, "rotation", Vector3(0, way, 0), 1.0)
	for k in 10:
		view.after(1.6 + k * 0.28, func():
			var a := randf() * TAU
			view.fx.puff(at + Vector3(cos(a) * 2.4, 0.15, sin(a) * 2.4), 3, Color(view.fx.dust.lightened(0.15), 0.45), 1.5, 0.5, 1.2))
	# Whoever this was all about climbs aboard, and off they go.
	var who: Dictionary = mission.vip
	if who.is_empty() or not view._units.has(who.t.uid):
		return 2.6
	view.after(3.3, func():
		var f: Fighter = view.fighter(who)
		var node: Node3D = view._units[who.t.uid].node
		if f == null or not is_instance_valid(laat):
			return
		var c: Vector2i = mission.zone.get_center()
		var t := 0.1
		if c != who.cell:
			t = f.move([c], 0.0, true)
		view.after(maxf(0.1, t - 0.25), func():
			node.visible = false
			var up := laat.create_tween()
			up.tween_property(laat, "position", hover + Vector3(0, 3.0, 0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			up.parallel().tween_property(laat, "rotation:x", deg_to_rad(7.0), 1.0)
			up.tween_property(laat, "position", hover + Vector3(-side * 34.0, 24.0, -26.0), 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)))
	return 4.8


const PASS_SPEED := 27.0      # metres a second a gunship comes over the field at
const PASS_FROM := 34.0       # metres behind the camera where she sets out
const PASS_Z := [-6.0, 4.5]   # where across the field the two fly (the camera's side is +), and how much later the second is
const PASS_LATE := 0.5
const PASS_CLEAR := 5.0       # metres round your own men that her guns keep out of
const PASS_NEAR := 13.0       # ... and round the camera
const PASS_EYE := 2.7         # how high the camera stands
const PASS_CAM := 1.7         # ... and how long it takes to get there

## A trench held, or taken: two gunships come in low over it from your side and
## fire on whatever is out in front. The droids they catch go down (mission.struck).
## It is seen from the ground, from behind them.
func _gunships() -> float:
	_home = true
	HeavyBolt.warm(view.camera)
	var hud: Control = mission.b.hud
	view._tw().tween_property(hud, "modulate:a", 0.0, 0.3)      # (Battle._finish has it back for the next one)
	for u in mission.struck:
		if view.eyes != null:
			view.eyes.reveal(u)
	var mid := _mid(mission.zone)
	var from_x := mid.x + 4.0
	var to_x: float = view.cell_pos(Vector2i(mission.map.cols - 1, 0)).x + 3.0
	var out := Vector3(clampf(lerpf(from_x, to_x, 0.4), mid.x + 2.0, mid.x + 13.0), 0, mid.z)
	var eye := _low_eye(out)
	var side := signf(eye.z - out.z)
	view.film(eye, func(t: float) -> Vector3:
		# (up to them as they come over, and down with their fire)
		var k := TrooperRig.ease(t, PASS_CAM * 0.8, PASS_CAM * 0.8 + 1.7)
		return out + Vector3(lerpf(-2.0, 3.0, k), lerpf(7.0, 3.2, k), 0), PASS_CAM, 9.0)
	var x0 := eye.x - PASS_FROM
	var shot := []
	var ours: Array = mission.b.alive(Game.REPUBLIC).map(func(u): return view.cell_pos(u.cell))
	var clear := func(p: Vector3) -> bool:
		return Vector2(eye.x - p.x, eye.z - p.z).length() > PASS_NEAR and not ours.any(func(c: Vector3) -> bool: return Vector2(c.x - p.x, c.z - p.z).length() < PASS_CLEAR)
	for i in 2:
		var laat: Node3D = view._air_model(view.LAAT_MODELS, 12.0, 180.0)      # (nose first)
		if laat == null:
			break
		var z: float = mid.z + PASS_Z[i] * side
		var off := signf(z - mid.z)
		add_child(laat)
		laat.position = Vector3(x0, 14.0, z)
		laat.look_at(Vector3(x0 + 10.0, 14.0, z), Vector3.UP, true)
		laat.visible = false
		var facing := laat.rotation
		var fly := func(x: float) -> void:
			# (Down low over the trench, and up and off to her side past it.)
			var past := maxf(0.0, x - to_x + 6.0) / 30.0
			laat.position = Vector3(x, 8.2 + 7.0 * smoothstep(eye.x - 2.0, eye.x - PASS_FROM, x) + 7.0 * past * past, z + off * 8.0 * past * past)
			laat.rotation = Vector3(deg_to_rad(8.0 - 19.0 * smoothstep(0.0, 0.9, past)), facing.y - off * minf(1.0, past) * 0.5, deg_to_rad(off * 24.0 * smoothstep(0.0, 0.8, past)))
		var start := 0.6 + i * PASS_LATE
		view.after(start, func():
			laat.visible = true
			Sfx.play("laat_pass", -2.0 - 3.0 * i)
			var tw := laat.create_tween()
			tw.tween_method(fly, x0, to_x + 48.0, (to_x + 48.0 - x0) / PASS_SPEED)
			tw.tween_callback(laat.queue_free))
		# Her guns: left and right by turns on the ground ahead of her, on the
		# droids if there are any there.
		var ahead := 17.0
		view.after(start + (from_x - ahead - x0) / PASS_SPEED, func():
			if is_instance_valid(laat):
				Sfx.play_at("gunship_guns", laat))
		var n := clampi(roundi((to_x - from_x) / 2.4), 7, 13)
		for k in n:
			var at := Vector3(lerpf(from_x, to_x, (k + 0.5) / n), 0, z + randf_range(-2.6, 2.6))
			var fires := start + (at.x - ahead - x0) / PASS_SPEED
			for u in mission.struck:
				var c: Vector3 = view.cell_pos(u.cell)
				if not shot.has(u) and absf(c.x - at.x) < 2.6 and signf(c.z - mid.z) == off and clear.call(c):
					at = c
					shot.append(u)
					view.after(fires + 0.3, func(): view.die(u, Vector3(3.5, 3.0, randf_range(-1.5, 1.5)), true))
					break
			if not clear.call(at):
				continue
			at.y = view.ground_height(at.x, at.z)
			view.after(fires, func():
				if is_instance_valid(laat):
					var gun := laat.to_global(view.LAAT_GUN * Vector3(1 if k % 2 == 0 else -1, 1, 1))
					HeavyBolt.muzzle(view.fx, gun, (at - gun).normalized(), false, 0.3, laat)
					view.heavy_bolt(gun, at))
	# (Whoever was too far off to the side for that has had enough as well.)
	for u in mission.struck:
		if not shot.has(u):
			view.after(3.2 + randf() * 0.6, func(): view.die(u))
	return 2.6


## A clear place to stand for the camera behind and beside `out`, on the side
## the player looks from if there is one, with two or three of your men in the
## picture if that can be had.
func _low_eye(out: Vector3) -> Vector3:
	var first := Vector3.INF
	var half: float = view.rows * view.CELL * 0.5 - 0.6
	var men: Array = mission.b.alive(Game.REPUBLIC).map(func(u): return view.cell_pos(u.cell) + Vector3(0, 1.4, 0))
	for side: float in [1.0, -1.0]:
		var best := Vector3.INF
		var most := -1
		for far: float in [19.0, 16.0, 22.0]:
			for turn: float in [1.02, 0.86, 1.18]:
				var p := out + Vector3(-sin(turn) * far, 0, cos(turn) * far * side)
				p.z = clampf(p.z, -half, half)
				p.y = maxf(view.ground_height(p.x, p.z), -0.2) + PASS_EYE
				if first == Vector3.INF:
					first = p
				if not view.aim.clear_to(p, out + Vector3.UP * 3.0) or not view.aim.clear_to(p, out + Vector3(4.0, 6.0, -side * 5.0)):
					continue
				var way := Vector2(out.x + 3.0 - p.x, out.z - p.z)
				var seen := men.filter(func(m: Vector3) -> bool:
					var to := Vector2(m.x - p.x, m.z - p.z)
					return to.length() > 5.0 and to.length() < 17.0 and absf(way.angle_to(to)) < 0.5 and view.aim.clear_to(p, m)).size()
				if mini(seen, 3) > most:
					most = mini(seen, 3)
					best = p
		if best != Vector3.INF:
			return best
	return first


# ================================================================ the projector

## What keeps their shield up: a unit to the rules (Mission.set_up), and a
## machine three tiles wide to look at.
class ProjectorRig extends BattleView.TurretRig:
	const TALL := 2.15           # men high
	const SIZE := 0.044          # (the model is 100 units across)
	var _lamp: OmniLight3D

	func _ready() -> void:
		var foot := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 2.25
		cy.bottom_radius = 2.45
		cy.height = 0.7
		cy.radial_segments = 8
		foot.mesh = cy
		foot.material_override = Models.mat(Color("4a4f58"), 0.45, 0.6)
		foot.rotation.y = PI / 8
		foot.position.y = 0.25
		add_child(foot)
		var m := Models.load_model(["res://assets/models/shield_generator.glb"])
		if m != null:
			m.scale = Vector3.ONE * SIZE
			m.position.y = 0.55 + 33.05 * SIZE
			_head = m
			_head_rest = m.position
			add_child(m)
		_eye = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.2
		sp.height = 0.4
		_eye.mesh = sp
		_eye.position = Vector3(0, 3.2, 0)
		_eye.material_override = Models.glow(DOME_COL, 1.0)
		add_child(_eye)
		_lamp = OmniLight3D.new()
		_lamp.light_color = DOME_COL
		_lamp.omni_range = 9.0
		_lamp.light_energy = 1.8
		_lamp.position = Vector3(0, 3.4, 0)
		add_child(_lamp)

	func set_eye(c: Color) -> void:
		super(c)
		_lamp.light_energy = 0.0 if c.v < 0.3 else 1.8


# ================================================================ the relay

## The machine the droids are after: a unit like any other to the rules
## (Mission.set_up), a power relay to look at.
class RelayRig extends BattleView.TurretRig:
	var _lamp: OmniLight3D
	var _ring: Node3D
	var _core: Node3D
	var _spin := 1.0
	var _hum: AudioStreamPlayer3D

	func _ready() -> void:
		_hum = Sfx.loop_at("gen_hum", self, 0.0, 5.0, 26.0)
		var top := RELAY_H + 0.1
		var g := EnvProps.scene_part("field/generator.glb", "generator")
		if g != null:
			g.scale = Vector3.ONE * GENERATOR
			add_child(g)
			(g.find_child("Cable", true, false) as Node3D).visible = false
			_ring = g.find_child("Ring", true, false)
			_core = g.find_child("Core", true, false)
			top = 3.06 * GENERATOR
		var m := null if g != null else EnvProps.scene_part("props/ship/reactor.glb", "Core") if EnvProps.has("props/ship/reactor.glb") else null
		if m != null:
			m.scale = Vector3.ONE * (RELAY_H / 6.0)
			add_child(m)
		elif g == null:
			super()
		_eye = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.12
		sp.height = 0.24
		_eye.mesh = sp
		_eye.position = Vector3(0, top, 0)
		_eye.material_override = Models.glow(Color("6fd0ff"), 1.0)
		add_child(_eye)
		_lamp = OmniLight3D.new()
		_lamp.light_color = Color("6fd0ff")
		_lamp.omni_range = 6.0
		_lamp.light_energy = 1.2
		_lamp.position = Vector3(0, top + 0.1, 0)
		add_child(_lamp)

	## Its rings turn as long as it runs.
	func _process(delta: float) -> void:
		_spin = move_toward(_spin, 0.0 if _lamp.light_energy < 0.3 else 1.0, delta * 0.4)
		if _ring != null:
			_ring.rotation.y += delta * 0.7 * _spin
			_core.rotation.y -= delta * 1.9 * _spin

	func set_eye(c: Color) -> void:
		super(c)
		_lamp.light_color = c
		_lamp.light_energy = 0.2 if c.v < 0.3 else 1.2
		if c.v < 0.3 and _hum != null:
			Sfx.fade_out(_hum, 1.2)
			_hum = null
