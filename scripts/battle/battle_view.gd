class_name BattleView
extends Node3D
## The 3D side of a battle: terrain, cover, units, camera and effects.
## battle.gd owns the rules and tells this view what to show.

const CELL := 1.7             # metres per grid tile
const UNIT_HEIGHT := 1.8
const BEHIND := 0.14          # what is left of a mark on the ground behind a crate, a wall or a man...
const BEHIND_WAY := 0.45      # ... of the tile he points at and the way there

var cols := 14
var rows := 9
var camera: Camera3D
var _noise: FastNoiseLite
var _flat := Vector2(16, 11)
var _units := {}              # unit dict (by uid key) -> {"node", "rig", "label", "ring"}
var _overlay: MeshInstance3D
var marks_in := 1.0             # the tiles, cones and rings: 0 away, 1 there (_marks_step)
var _filmed := false            # the fight is over and shown from down on the field (film)
var _ghost := BEHIND            # how much of what is drawn next is seen through what stands before it (_tri)
var fans: OverwatchFans         # the overwatch cones
var moves_shown := false        # is it drawn on the ground how far a man can walk
var _cover := {}              # grid cell -> the crate/rock standing on it
var _scenery: Node3D
var _fx: Node3D
var _cam_target := Vector3.ZERO
var _cam_yaw := 0.0
var _cam_pitch := 58.0
var _cam_dist := 24.0
var _dragging := false
var _sun: DirectionalLight3D
var _air: CineWeather.Field   # the weather the gunship came down through, on the field
var mire: MireFog              # the fog that lies on a muddy field, or null
var _trench_view: TrenchView      # what stands in its trenches, or null
var _marks: TrenchMarks           # ... and the marks that go down into them
var _flyby_timer := -1.0
var scars: GroundScars         # craters and burns in the ground (null on a ship)
var _dress := {}               # Terrain.DRESS for this battle's world
var _pan := Vector2(20, 15)   # how far the camera may slide from the middle
var _world := ""              # the battle's biome key: droids dress for it
var _planet := ""             # and the planet, for paints a planet has of its own
var _deck := {}               # door leaves, marks and pod lamps of a ship's deck
var _door_open := []
var _field_doors := []        # compound doors on an open field: {left, right, lamp, across_x}
var _props := []              # one Node3D per battle prop (terminal, locker, captive), or null
var solid: Solid = null       # what a body or a bolt can't go through
var _rects: Array = []           # the droid buildings' tiles, the main one first (barricades around them)
var _plates: Array[Rect2i] = []  # tiles with plated ground: yards, landing pads, a canal's gangway
var _plated := NAN               # how high the plated ground of a mission's field lies (FieldMap.plates)
var _decks: Array = []           # raised platforms in metres (_plan_decks)
var _floors := {}               # a town's: {tile: how high its street, pavement, deck or water lies} (CityView)
var lights: FieldLights          # lamps and flares on a night fight, or null
var eyes: SightView              # what your men see and don't, or null: everything shows
var goals: MissionView           # what the mission put on the field, or null
var _compound_cells := {}     # its plan (tile -> char; blank tiles are open field)
var _mast_at := Vector2i(-1, -1)   # the wall corner the comms mast stands on
var _outpost := []            # fort buildings planned around the field (see _plan_outpost)
var _tweens: Array[Tween] = []   # effects in flight (killed when the field is rebuilt)
var _roots_mats := {}         # pine-root material name -> its cut-out version, or null
## The landing that opens a field battle: the gunship hovers beside the field
## and the detachment jumps out and runs to its places. `drop` is set while it
## plays; `landed` fires when it is over.
signal landed
var drop: DropOff
var lull: Lull                 # idle fire, a man who looks his rifle over
var aim: AimCam               # the over-the-shoulder aim view and the kill shot
var _berth := Rect2()         # where their shuttle stands, out over the edge of the field (MissionView.berth)
var _lz := {}                 # where she comes down (DropOff.zone), or {} for the old fly-over
var _grid: Array = []
var fx: BattleFx              # flashes, sparks, burns and smoke
var close: CloseFx            # a vibrosword's cuts, a boot into a droid
var rules: Node               # battle.gd, for what is cover and who can see whom
var _tall_things := {}        # grid cell -> the rock, tree or slab standing on it (_cover has the low ones)
var field: FieldProps         # what this world's cover is made of, and what stands beside the field
var _pointed := Vector2i(-1, -1)   # the tile under his mouse
var _doomed: Array = []       # cover that goes when the next blast reaches it
var _was := {}                # where the player had the camera before that
var _follow := {}             # who the camera goes with on the droids' turn (or {})
var _gaps := {}               # how close a man can get to each piece of cover (cover_gap)
var _prop_cells := {}
var rise: VetRise             # the camera is on its way up out of a scene (the breach)
var prism: VetLandingView     # the top floor of Prism Court, while it is fought over (VetLanding)
var cold: ColdView            # Cold Store Nine and General Renn's ship, while they are fought over (ColdFight)
const PANEL_SHIFT := 0.09
const FOLLOW_DIST := 17.0      # how near the camera comes on the droids' turn
const PILLAR_SUNK := 0.22      # how much of a standing rock is in the ground
const LAAT_TURN := 180.0   # (the model's nose is at -z)
const LAAT_GUN := Vector3(0.47, -1.6, 5.7)      # her left chin gun, nose at +z and 12 m long
const V19_TURN := 0.0
const LAAT_MODELS := ["res://assets/models/laat.glb"]
const V19_MODELS := ["res://assets/models/v19_torrent.glb"]
const ARC170_MODELS := ["res://assets/models/arc170.glb"]
const ARC170_TURN := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 45
	camera.far = 400
	add_child(camera)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.light_energy = 0.9
	_sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(_sun)
	_overlay = MeshInstance3D.new()
	_overlay.mesh = ImmediateMesh.new()
	_overlay.material_override = _mark_paint(0)
	fans = OverwatchFans.new(self)
	fans.material_override = _mark_paint(-1)      # (under the grid)
	add_child(fans)
	add_child(_overlay)
	_fx = Node3D.new()
	add_child(_fx)
	fx = BattleFx.new()
	close = CloseFx.new(self)
	add_child(fx)
	lull = Lull.new(self)
	add_child(lull)
	aim = AimCam.new()
	aim.view = self
	add_child(aim)
	visibility_changed.connect(func(): if not is_visible_in_tree(): MapLand.open_for(Vector3.ZERO, []))


## What the marks on the ground are painted with: hidden by what stands before
## them, and a second pass for what is left of them there (_ghost).
static func _mark_paint(order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/battle/field_marks.gdshader")
	m.render_priority = order
	var behind := ShaderMaterial.new()
	behind.shader = preload("res://scripts/battle/field_marks_behind.gdshader")
	behind.render_priority = order
	m.next_pass = behind
	return m


## For TrenchMarks, which does this its own way.
static func _plain_paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## The rings, the tiles and the cones are for the camera high above: they fade
## while it is down among the men, and come back with it.
func _marks_step(delta: float) -> void:
	var up := not landing() and not aim.away() and not _filmed
	var k := move_toward(marks_in, 1.0 if up else 0.0, delta / maxf(Engine.time_scale, 0.01) / (0.3 if up else 0.15))
	if k != marks_in:
		_show_marks(k)


func _show_marks(k: float) -> void:
	marks_in = k
	for n: MeshInstance3D in [_overlay, fans]:
		n.visible = k > 0.0
		var m := n.material_override as ShaderMaterial
		m.set_shader_parameter("shown", k)
		(m.next_pass as ShaderMaterial).set_shader_parameter("shown", k)
	if _marks != null:
		(_marks.material_override as BaseMaterial3D).albedo_color.a = k
	for spot: Node3D in _deck.get("marks", {}).values():
		if is_instance_valid(spot):
			((spot.get_node("Ring") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("shown", k)


# ================================================================ building

func _clear() -> void:
	_filmed = false
	if lull != null:
		lull.reset()
	_floors = {}
	# Effects still running from the last battle would reach for nodes
	# that are about to go.
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	aim.reset()
	aim.see.forget()
	camera.fov = 45
	if _scenery:
		_scenery.queue_free()
	_trench_view = null
	mire = null
	if _marks != null:
		_marks.queue_free()
	_marks = null
	fx.burns = Callable()
	fx.floor_at = Callable()
	fx.bare = Callable()
	fx.dust = Color("8a7a66")
	Shards.forget()
	for k in _units:
		_units[k].node.queue_free()
	_units.clear()
	for c in _fx.get_children():
		c.queue_free()
	fx.clear()
	_cover.clear()
	_tall_things.clear()
	_gaps.clear()
	_doomed.clear()
	_follow = {}
	_was = {}
	_deck = {}
	if prism != null:
		prism.give_back()
	prism = null
	if cold != null and is_instance_valid(cold):
		cold.give_back()
	cold = null
	_door_open = []
	_field_doors = []
	_props = []
	if solid != null and is_instance_valid(solid):
		solid.queue_free()
	solid = null
	_outpost = []
	_rects = []
	_decks = []
	_plates = []
	_compound_cells = {}
	if goals != null and is_instance_valid(goals):
		goals.queue_free()
	goals = null
	if eyes != null and is_instance_valid(eyes):
		eyes.queue_free()
	eyes = null
	if lights != null and is_instance_valid(lights):
		lights.queue_free()
	lights = null
	_mast_at = Vector2i(-1, -1)
	_pan = Vector2(20, 15)
	_sun.light_energy = 0.9
	_sun.rotation_degrees = Vector3(-55, 35, 0)
	if _air != null and is_instance_valid(_air):
		_air.set_process(false)     # (or its last frame of lightning would light the next field)
		_air.queue_free()
	_air = null
	if drop != null and is_instance_valid(drop):
		drop.playing = false
		drop.queue_free()
	drop = null
	_lz = {}
	_show_marks(1.0)
	fans.clear()


## A tween bound to the view that _clear() can stop.
func _tw() -> Tween:
	var t := create_tween()
	_tweens = _tweens.filter(func(x: Tween): return x.is_valid())
	_tweens.append(t)
	return t


func build(planet_id: String, grid: Array, units: Array, compound := {}, doors := [], props := []) -> void:
	if planet_id == VetLanding.PID:
		VetLandingView.build(self, grid, units)
		return
	var indoor: bool = Terrain.biome(planet_id).get("indoor", false)
	_clear()
	_world = Terrain.biome_key(planet_id)
	_planet = planet_id
	cols = grid.size()
	rows = grid[0].size()
	_flat = Vector2(cols * CELL * 0.6, rows * CELL * 0.6)

	var b := Terrain.biome(planet_id)
	_dress = Terrain.dress(planet_id)
	fx.dust = Color(b.ground[1]) if b.has("ground") else Color("8a7a66")
	lay_fx()
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	_noise = FastNoiseLite.new()
	_noise.seed = rng.randi()
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	if indoor:
		_noise.set_meta("indoor", true)
	elif MapLand.paved(_world):
		_noise.set_meta("hills", 0.0)     # a city square, a platform over the sea
	_floors = {}
	_rects = compound.get("rects", [compound.get("rect", Rect2i())]) if not compound.is_empty() else []
	var mission: Mission = rules.mission if rules != null else null
	if mission != null and not (mission.map.mounds as Array).is_empty():
		_noise.set_meta("mounds", mission.map.mounds)
	var dug: Trenches = mission.map.get("trench") if mission != null else null
	if dug != null:
		_noise.set_meta("trenches", dug)
		_noise.set_meta("mire", true)
	_decks = []
	_plated = NAN
	_berth = MissionView.berth(mission)
	var town := CityView.town(mission) if not indoor else ""
	if town != "":
		# Streets all round, level from one end to the other.
		CityView.level(mission, _noise, cols, rows)
		_floors = CityView.floors(mission)
		_plated = 0.0
	if mission != null:
		_plates.append(mission.map.get("catwalk", Rect2i()))
		for r in mission.map.get("plates", []):
			_plates.append(r)
			_level_rect(r)
			_plated = float(_noise.get_meta("pads")[-1].level)      # (all that is built near it stands level with it)
		_level_berth()
		_plan_decks(mission.map.decks)
	_compound_cells = compound.get("cells", {}) if not compound.is_empty() else {}
	# Where the gunship lands the detachment: beside the field, level with their
	# places. Nothing is built or grown on that ground.
	_grid = grid
	if not indoor and CineLaat.style() == "full" and not SoiFight.on(rules) and not RidgeFight.on(rules):
		var sum := 0.0
		var n := 0
		for u in units:
			if u.side == Game.REPUBLIC and not u.get("holding", false):
				sum += (u.cell.y - (rows - 1) / 2.0) * CELL
				n += 1
		if n > 0:
			_lz = DropOff.zone(cols, rows, CELL, sum / n)
	_outpost = [] if indoor or town != "" else _plan_outpost(rng)
	field = FieldProps.new(_world, rng, _tint()) if not indoor and FieldProps.has(_world) else null
	if field != null and town == "":
		_plan_sets(rng)
	if not indoor and town == "":
		_level_compound()
		_level_lz()
		if mission != null:
			_level_berth()
			for r in mission.map.get("plates", []):
				_level_rect(r)      # (last again: whatever else was levelled near it mustn't tilt it)

	_scenery = Node3D.new()
	add_child(_scenery)
	var ground := Terrain.build_ground(_noise, _flat, b, _world, CityView.ground(_world) if town != "" else {})
	ground.set_meta("ground", true)
	_scenery.add_child(ground)
	scars = null
	if ground.material_override is ShaderMaterial:
		# A field that has seen fighting before. scar() adds to it.
		scars = GroundScars.new()
		var g: Dictionary = MapLand.WORLDS.get(_world, {})
		var n: Array = g.get("war", [13, 9, 3])
		scars.old_war(rng, Vector2(cols, rows) * CELL * 0.5, n[0], n[1], n[2])
		var gm := ground.material_override as ShaderMaterial
		gm.set_shader_parameter("scars", scars.texture())
		gm.set_shader_parameter("scars_wide", GroundScars.WIDE)
		gm.set_shader_parameter("lava_from", Vector2(cols, rows) * CELL * 0.62)
	if dug != null:
		fx.burns = scar
		_marks = TrenchMarks.new(self, dug, _plain_paint())
		_overlay.add_child(_marks)
		var tv := TrenchView.new()
		_trench_view = tv
		_scenery.add_child(tv)
		tv.build(dug, func(x: float, z: float) -> float: return Terrain.land(_noise, x, z, _flat), rng, func(at: Vector2) -> bool:
			var c := dug.tile(at.x, at.y)
			return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and int(grid[c.x][c.y]) != 0)
		if ground.material_override is ShaderMaterial:
			TrenchView.slough(dug, ground.material_override, tv.wet)
	# The field stands under the sky the gunship came down through (CineWeather):
	# its time of day, and whatever is falling. It is a real sky with the world's
	# own light and haze (MapLook).
	var look_name := CineWeather.look_for(planet_id)
	var sky_look := CineWeather.look(look_name)
	var land := MapLook.row(_world, look_name)
	if indoor or not MapLook.has(land):
		camera.environment = Terrain.make_environment(b)
		_sun.light_color = Color(String(b.sun))
	else:
		camera.environment = MapLook.apply(land, _sun)
	if land.has("ground_fog"):
		mire = MireFog.new(String(land.ground_fog), float(land.yaw), Vector2(cols, rows) * CELL * 0.5)
		_scenery.add_child(mire)
		mire.warm()
	fx.mist = mire
	fx.light = Color.WHITE if indoor else MapLook.on_dust(land)
	var ground_is: Dictionary = Terrain.GROUND.get(_world, {})
	fx.wet = 0.0 if indoor else clampf(maxf(float(ground_is.get("mire", 0.0)), float(ground_is.get("wet", 0.0))), 0.0, 1.0)
	if not indoor and (String(sky_look.weather) != "" or bool(sky_look.lightning)):
		_air = CineWeather.Field.new(sky_look, _sun, camera.environment)
		_air.told_when = rules != null and rules.air.kind == "thunder"
		add_child(_air)
	if not indoor and CineWeather.beds(sky_look).is_empty():
		Sfx.loop(CineWeather.calm(sky_look), self, CineWeather.FIELD_BED_DB + 3.0)

	# Cover from the grid. The compound (walls, doors, terminals) builds its own.
	var rock_col := Color(b.rock)
	var built: Dictionary = compound.get("cells", {})
	var prop_at := {}
	for p in props:
		prop_at[p.cell] = true
	if mission != null:
		for r in mission.map.get("guns", []) + mission.map.get("gens", []) + [mission.map.get("core", Rect2i())]:
			for c in FieldMap._cells(r):
				prop_at[c] = true
		for c in FieldMap._cells(mission.map.get("landmark", Rect2i())):
			prop_at[c] = true
		for t in mission.map.get("tanks", []) + [mission.map.get("armour", {})]:
			for c in FieldMap._cells((t as Dictionary).get("rect", Rect2i())):
				prop_at[c] = true
	if rules != null and rules.air.night() and not indoor:
		lights = FieldLights.new()
		add_child(lights)
		lights.setup(self, rules.air)
		for l in rules.air.lamps:
			prop_at[l.cell] = true
			_stand(lights.lamp(l, rng.randf() * TAU), [l.cell], false)
	_prop_cells = prop_at
	if field != null:
		_lay_cover(rng, grid, built)
	for x in cols:
		for y in rows:
			var c := Vector2i(x, y)
			var t: int = grid[x][y]
			if built.has(c) and String(built[c]) in ["#", "D", "X"]:
				continue
			if prop_at.has(c) or _cover.has(c) or _tall_things.has(c):
				continue
			if t == 1:
				var r := _make_cover(rng, c)
				if r != null:
					r.position = cell_pos(c) - Vector3(0, 0.06, 0)
				else:
					r = Terrain.make_rock(rng, rock_col.lerp(Color(b.ground[2]), rng.randf() * 0.3), rng.randf_range(0.9, 1.15))
					r.position = cell_pos(c) + Vector3(0, 0.25, 0)
					r.set_meta("made", "rock")
				_scenery.add_child(r)
				_cover[c] = r
			elif t == 2:
				var h := rng.randf_range(2.8, 3.8)
				var w := _tall(b, rng, h, c)
				if w == null:
					w = Terrain.make_tall(b.tall, rng, rock_col, h)
				w.position = cell_pos(c)
				_scenery.add_child(w)
				_tall_things[c] = w

	if indoor:
		if not _build_ship_interior(grid, rng):
			_build_corridor(rock_col, rng)
	else:
		_build_outpost()
		_build_scenery(b, rock_col, rng)
		_dress_field(grid, rng)
		if _dress.get("lab", false):
			_lab_scenery(rng)

	if not built.is_empty():
		_build_compound(built, doors)
		_compound_mast(built)
	for p in props:
		_props.append(_make_prop(p))
	if _muddy():
		for n in _cover.values() + _tall_things.values() + _outpost.map(func(o): return o.node):
			TrooperMud.splash(n, (n as Node3D).position.y)
	_build_decks()
	if mission != null:
		goals = MissionView.new()
		add_child(goals)
		goals.build(self, mission)
	_lay_solid()
	_cut_soon()
	if ground.material_override is ShaderMaterial:
		_lay_feet(ground.material_override, rng)
	for u in units:
		_add_unit(u)
	for u in units:
		if fighter(u) != null:
			fighter(u).snap()
		if _units[u.t.uid].rig is DroidRig:
			DroidWreck.cut(_units[u.t.uid].rig)
	if rules != null and rules.sight != null:
		eyes = SightView.new()
		add_child(eyes)
		eyes.setup(self, rules.sight)

	_cam_target = Vector3(-2.5, 0, 1.0)     # (the squad pane stands on the left)
	if mission != null:
		# A big field: start on your own men, and let the camera go to its ends.
		_cam_target = cell_pos(mission.map.start[0]) + Vector3(4.0, 0, 0)
		_cam_target.y = 0.0
		_pan = Vector2(cols, rows) * CELL * 0.5 + Vector2(3.0, 3.0)
	_cam_yaw = 0.0
	_cam_pitch = 58.0
	_cam_dist = 28.0
	var both: Array = mission.first_look() if mission != null else []
	if not both.is_empty():
		_cam_target = both.reduce(func(sum: Vector3, c: Vector2i) -> Vector3: return sum + cell_pos(c), Vector3.ZERO) / both.size()
		_cam_target.y = 0.0
		_cam_dist = 31.0
	UnitRing.warm(self, [_overlay.material_override, _overlay.material_override.next_pass] + aim.see.paints())
	_update_camera()
	camera.make_current()
	if not indoor:
		_flyby_timer = randf_range(6.0, 12.0)
		_keep_air(V19_MODELS)
		if not _lz.is_empty():
			# The landing: she hovers, they jump out and run to their places.
			drop = DropOff.new()
			add_child(drop)
			if drop.begin(self, units, _lz, _run_free):
				_show_marks(0.0)
				drop.finished.connect(_on_landed)
				return
			drop.queue_free()
			drop = null
		if not SoiFight.on(rules) and not RidgeFight.on(rules):       # (they walked)
			_fly_in(units)
	# Swoop down onto the field.
	var start_d := _cam_dist + 14.0
	var tw := _tw().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(d: float): _cam_dist = d; _update_camera(), start_d, _cam_dist, 1.6)


## What the effects have to know of this field, and the first look at them (or the
## first blast stops the picture). bare: (place) -> nothing there to throw up?
func lay_fx(bare := on_metal) -> void:
	fx.floor_at = ground_height
	fx.bare = bare
	after(0.1, func(): BattleFx.warm(get_viewport().get_camera_3d()))


## What low cover breaks into is cut before anybody fires at it: beside the game,
## during the ride and the first seconds. With it what may be left standing of a
## longer piece (_rest_of).
func _cut_soon() -> void:
	for c in _cover:
		if rules == null or not rules._fixed.has(c):
			Shards.soon(_cover[c])
	if field != null:
		for n in field.shorter():
			Shards.soon(n, true)


func _on_landed() -> void:
	drop = null
	landed.emit()
	# Off the gunship and into cover.
	for uid in _units:
		var v: Dictionary = _units[uid]
		if v.has("fighter"):
			(v.fighter as Fighter).landed()


## Is the landing still playing?
func landing() -> bool:
	return drop != null and is_instance_valid(drop) and drop.playing or rising()


## ... or the camera's way up out of the scene before it?
func rising() -> bool:
	return rise != null and is_instance_valid(rise) and rise.playing


func skip_landing() -> void:
	if rising():
		rise.skip()
	elif landing():
		drop.skip()


## Can a clone run across this tile on his way in from the gunship?
func _run_free(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and int(_grid[c.x][c.y]) == 0 and not _prop_cells.has(c) \
		and not (rules != null and (rules.decks.has(c) or rules.ramps.has(c)))


## Level the ground the gunship hovers over and the detachment runs across.
func _level_lz() -> void:
	if _lz.is_empty():
		return
	var pd := DropOff.pad(_lz)
	var sum := 0.0
	for dz in [-4.0, 0.0, 4.0]:
		sum += Terrain.height(_noise, float(_lz.edge), float(_lz.z) + dz, _flat)
	var pads: Array = _noise.get_meta("pads", [])
	pads.append({"c": pd.c, "half": pd.half, "level": sum / 3.0})
	_noise.set_meta("pads", pads)


## Part 6: the fight is aboard their ship. The deck comes from ShipDeck (the
## hallway kit, opened from above); cover is cargo and consoles, not rocks.
func build_deck(d: Dictionary, grid: Array, units: Array) -> void:
	if ColdFight.on(rules):
		ColdView.build(self, d, grid, units)
		return
	_clear()
	_world = "ship"   # boarding decks: security and pilot droids
	_planet = ""
	cols = grid.size()
	rows = grid[0].size()
	_noise = null
	_flat = Vector2(cols * CELL * 0.6, rows * CELL * 0.6)
	lay_fx()
	_grid = grid
	_scenery = Node3D.new()
	add_child(_scenery)
	camera.environment = DeckLook.environment(d)
	_sun.light_color = Color("aab8e0")
	_sun.light_energy = 0.5
	_deck = ShipDeck.build(d, _scenery)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 0))
	for x in cols:
		for y in rows:
			if grid[x][y] == 1:
				var c := Vector2i(x, y)
				var n := DeckLook.make_cover(d, c, rng)
				n.position = cell_pos(c)
				_scenery.add_child(n)
				_cover[c] = n
	# (The attack shuttle that set them down is parked in the hangar.)
	_deck.merge(DeckLook.dress(d, _scenery, DeckLook.parked_shuttle()))
	for i in d.doors.size():
		_door_open.append(false)
	_lay_solid()
	_cut_soon()
	for u in units:
		_add_unit(u)
	for u in units:
		if fighter(u) != null:
			fighter(u).snap()
		if _units[u.t.uid].rig is DroidRig:
			DroidWreck.cut(_units[u.t.uid].rig)
	_flyby_timer = -1.0
	_pan = Vector2(cols * CELL / 2.0 + 2.0, rows * CELL / 2.0 + 3.0)
	_cam_target = cell_pos((d.exits[0] + d.exits[-1]) / 2 - Vector2i(4, 0))
	_cam_yaw = 0.0
	_cam_pitch = 58.0
	_cam_dist = 27.0
	UnitRing.warm(self, [_overlay.material_override, _overlay.material_override.next_pass] + aim.see.paints())
	_update_camera()
	camera.make_current()
	var start_d := _cam_dist + 12.0
	var tw := _tw().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(dd: float): _cam_dist = dd; _update_camera(), start_d, _cam_dist, 1.4)


## Doors open for whoever stands next to them (battle.gd decides).
## states: "auto" / "open" (forced) / "locked", for the field doors' lamps.
func set_doors(open: Array, states: Array = []) -> void:
	if prism != null:
		return                # (hers open once: VetLandingView.let_in)
	if cold != null:
		cold.set_doors(open)
		return
	if not _field_doors.is_empty():
		_set_field_doors(open, states)
		return
	var leaves: Array = _deck.get("doors", [])
	for i in mini(open.size(), leaves.size()):
		if i < _door_open.size() and _door_open[i] == open[i]:
			continue
		if i < _door_open.size():
			_door_open[i] = open[i]
		solid.let_through(leaves[i].top, open[i])
		solid.let_through(leaves[i].bottom, open[i])
		var top: Node3D = leaves[i].top
		var bottom: Node3D = leaves[i].bottom
		var tw := _tw().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(top, "position:y", 1.3 if open[i] else 0.0, 0.3)
		tw.tween_property(bottom, "position:y", -0.9 if open[i] else 0.0, 0.3)
		if visible and (open[i] or i < _door_open.size()):
			Sfx.play_at("field_door", top, 0.0 if open[i] else -5.0, 0.03, 1.0 if open[i] else 0.9)


## Droids your men can't see aren't drawn.
func set_seen(u: Dictionary, seen: bool) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if not v.is_empty():
		v.node.visible = seen


## A mark that has been used goes dark.
func poi_used(id: String) -> void:
	var m: Node3D = _deck.get("marks", {}).get(id)
	if m != null and is_instance_valid(m):
		m.get_node("Ring").visible = false
		(m.get_meta("place") as Dictionary).used = true


## What on the field has a name (PlaceTags): [{id, at, cell, text, icon, col,
## goal: what you are here for, used}]. A thing that can be used keeps its own
## ("place"), a mission's marks are MissionView's.
func places() -> Array:
	var out := []
	for n in _props + _deck.get("marks", {}).values():
		if n != null and is_instance_valid(n) and (n as Node3D).has_meta("place"):
			var p: Dictionary = (n as Node3D).get_meta("place")
			p.at = (n as Node3D).global_position + Vector3(0, p.up, 0)
			out.append(p)
	if goals != null and is_instance_valid(goals):
		out.append_array(goals.places())
	return out


## The escape pods' lamps: blue while the security console holds them shut.
func set_pods_locked(locked: bool) -> void:
	for h in _deck.get("pods", []):
		if is_instance_valid(h):
			DeckThings.turn_pod(h, DeckThings.COOL if locked else DeckThings.WARM)


## Their leader is away: a thump, a flash, and he's gone from the deck.
func escape(u: Dictionary) -> float:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return 0.0
	_float_text(v.node.position + Vector3(0, 2.4, 0), "Pod away", Color("ff6060"))
	_blast(v.node.position + Vector3(0, 0.6, 0), Color("ffb347"))
	v.node.visible = false
	return 1.0


## Leave a mark on the ground at a point: "scorch" for a grenade or a blaster
## burn, "crater" for a shell; size in metres. Nothing happens aboard a ship.
func scar(at: Vector3, size := 1.6, kind := "scorch") -> void:
	if scars != null:
		scars.stamp(at, size, kind)


## Slide the camera over to a tile (the deck is far wider than the screen).
func focus(c: Vector2i, force := false) -> void:
	var to := cell_pos(c)
	to.y = 0.0
	if not force and absf(to.x - _cam_target.x) < 9.0 and absf(to.z - _cam_target.z) < 5.0:
		return
	var tw := _tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(p: Vector3): _cam_target = p; _update_camera(), _cam_target, to, 0.45)


## The camera goes along with this unit until it is told something else or
## the player moves it himself (the droids' turn: you see who does what).
func follow(u: Dictionary) -> void:
	_come_close()
	_follow = {"a": u}


## A shot is coming: the camera draws back to take both of them in.
func show_pair(u: Dictionary, target: Dictionary, delay := 0.0) -> void:
	after(delay, func():
		_come_close()
		_follow = {"a": u, "b": target})


## Your move again: the camera goes back to where you had it.
func unfollow() -> void:
	_follow = {}
	if _was.is_empty():
		return
	var d0 := _cam_dist
	var d1: float = _was.dist
	var p0 := _cam_target
	var p1: Vector3 = _was.target
	_was = {}
	var tw := _tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float):
		_cam_dist = lerpf(d0, d1, t)
		_cam_target = p0.lerp(p1, t)
		_update_camera(), 0.0, 1.0, 0.6)


## How long the camera needs to get to him.
func way_to(u: Dictionary) -> float:
	var n := _units[u.t.uid].node as Node3D
	var far := Vector2(n.position.x - _cam_target.x, n.position.z - _cam_target.z).length()
	return clampf(far * 0.07, 0.0, 0.7)


func _come_close() -> void:
	if _was.is_empty():
		_was = {"dist": _cam_dist, "target": _cam_target}


func _follow_step(delta: float) -> void:
	if _follow.is_empty() or aim.active() or landing():
		return
	var a: Dictionary = _units.get(_follow.a.t.uid, {})
	if a.is_empty() or not is_instance_valid(a.node):
		_follow = {}
		return
	var to: Vector3 = (a.node as Node3D).position
	var near := FOLLOW_DIST
	if _follow.has("b") and _units.has(_follow.b.t.uid):
		var b: Vector3 = _units[_follow.b.t.uid].node.position
		near = maxf(near, to.distance_to(b) * 1.05 + 7.0)
		# (A little nearer the man who is shot at: that is what you want to see.)
		to = to.lerp(b, 0.55)
	# The middle of the part of the screen the side panel leaves free.
	to += camera.global_transform.basis.x * minf(near, _cam_dist) * PANEL_SHIFT
	to.x = clampf(to.x, -_pan.x, _pan.x)
	to.z = clampf(to.z, -_pan.y, _pan.y)
	to.y = 0.0
	if not _was.is_empty():
		_cam_dist = lerpf(_cam_dist, minf(near, _was.dist), 1.0 - exp(-2.6 * delta))
		_update_camera()
	var off := to - _cam_target
	if off.length() < 0.02:
		return
	# Things near the middle of the picture don't need the camera to move.
	var slack := _cam_dist * 0.10
	if off.length() < slack and not _follow.get("moving", false):
		return
	_follow.moving = off.length() > 0.4
	_cam_target += off * (1.0 - exp(-3.6 * delta))
	_update_camera()


## Does everything here stand in mud (Mimban)?
func _muddy() -> bool:
	return _world != "ship" and float((Terrain.GROUND.get(_world, {}) as Dictionary).get("mire", 0.0)) > 0.0


## Scenery around the edges. The country out to the horizon and the world's
## landmarks are MapLand's; here are the trees and boulders between.
func _build_scenery(b: Dictionary, rock_col: Color, rng: RandomNumberGenerator) -> void:
	var trees: Array = _dress.get("trees", [])
	var land := MapLand.has(_world)
	if land:
		MapLand.build(_scenery, _world, _noise, _flat, Vector2(cols, rows) * CELL * 0.5, rng,
			func(p: Vector3, room: float) -> bool: return not _on_pad(p, room) and not DropOff.keep_clear(_lz, p, room) and (_floors.is_empty() or maxf(absf(p.x), absf(p.z)) > CityView.FAR + room), _sun.rotation_degrees.y, not _floors.is_empty(), _laid)
		if MapLand.paved(_world) or not _floors.is_empty():
			return
	if b.tall == "stump" and TrenchView.has():
		TrenchView.wood(_scenery, 130, rng, Vector2(cols, rows) * CELL * 0.5, func(p: Vector3) -> float:
			if _on_pad(p, 1.5) or DropOff.keep_clear(_lz, p, 2.0) or _noise.has_meta("trenches") and (_noise.get_meta("trenches") as Trenches).out_of(p.x, p.z) < 9.0 or _noise.has_meta("trenches") and (_noise.get_meta("trenches") as Trenches).has((_noise.get_meta("trenches") as Trenches).tile(p.x, p.z)):
				return NAN
			return ground_height(p.x, p.z))
		return
	for i in 70:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(1.45, 3.4)
		var p := Vector3(cos(ang) * _flat.x * dist, 0, sin(ang) * _flat.y * dist)
		if absf(p.x) < cols * CELL * 0.55 and absf(p.z) < rows * CELL * 0.55:
			continue
		if _on_pad(p, 3.0):
			continue
		p.y = ground_height(p.x, p.z) - 0.3
		var big := rng.randf_range(4.0, 16.0) if rng.randf() < 0.6 else rng.randf_range(1.0, 2.0)
		if DropOff.keep_clear(_lz, p, 6.0 if big > 3.0 else 2.0):
			continue
		# Keep the camera side low so giant spires don't block the view.
		if p.z > 0.0:
			big = minf(big, rng.randf_range(1.0, 3.6))
		var n: Node3D = null
		if big > 3.0:
			if not trees.is_empty() and EnvProps.has(EnvProps.PLANTS[trees[0]]):
				n = EnvProps.piece(EnvProps.PLANTS[trees[rng.randi() % trees.size()]], -1, rng)
				EnvProps.fit_height(n, clampf(big * 1.4, 9.0, 19.0))
				n.rotation.y = rng.randf() * TAU
				p.y += 0.25
			elif _dress.get("pillars", false) and not land:
				n = _pillar(rng, big)
			if n == null and land:
				continue
			if n == null:
				n = Terrain.make_tall(b.tall, rng, rock_col.darkened(rng.randf() * 0.2), big)
				n.scale = Vector3.ONE * (1.0 + big / 8.0)
		else:
			n = _rock(rng, ["rock_c", "boulder_a", "boulder_b"], big * rng.randf_range(0.8, 1.6))
			if n != null:
				p.y = _bed(n, p)
			else:
				n = Terrain.make_rock(rng, rock_col, big)
		n.position = p
		_scenery.add_child(n)


## The environment packs on an outdoor field: rocky outcrops and rock fields
## around the edges, plants for the world, pebbles and the odd succulent
## between the cells.
func _dress_field(grid: Array, rng: RandomNumberGenerator) -> void:
	if not EnvProps.has(EnvProps.ROCKS.outcrop_a) or _dress.get("cover", "") != "rock" or not _floors.is_empty():
		return
	var inner := Vector2(cols * CELL * 0.55, rows * CELL * 0.55)
	# Outcrops and big rock fields, low and flat: they read as the land itself.
	for i in 9:
		var kind: String = ["outcrop_a", "outcrop_b", "outcrop_c", "rock_c"][i % 4]
		var n := _rock(rng, [kind], 0.0)
		var ang := rng.randf() * TAU
		var p := Vector3(cos(ang) * _flat.x * rng.randf_range(1.2, 2.4), 0, sin(ang) * _flat.y * rng.randf_range(1.2, 2.4))
		if (absf(p.x) < inner.x + 3.0 and absf(p.z) < inner.y + 3.0) or p.z > -inner.y or _on_pad(p, 4.0) or DropOff.keep_clear(_lz, p, 5.0):
			n.free()
			continue
		if kind == "rock_c":
			EnvProps.fit_width(n, rng.randf_range(4.0, 9.0))
		else:
			n.scale = Vector3.ONE * rng.randf_range(0.5, 0.9)
		n.position = Vector3(p.x, minf(ground_height(p.x, p.z) - 0.25, _bed(n, p)), p.z)
		_scenery.add_child(n)
	# What grows here.
	var plants: Array = _dress.get("plants", [])
	for kind in plants:
		var file: String = EnvProps.PLANTS.get(kind, "")
		if file == "" or not EnvProps.has(file):
			continue
		var count: int = {"succulent": 46, "shrub": 30, "pine_roots": 10}.get(kind, 12)
		for i in count:
			var n := EnvProps.piece(file, -1, rng)
			var p: Vector3
			if kind == "succulent" and i % 2 == 0:
				# Half the succulents grow between the cells.
				var c := Vector2i(rng.randi() % cols, rng.randi() % rows)
				p = cell_pos(c) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
				if _laid(p) or on_metal(cell_pos(c)):      # (not out of a steel deck)
					n.free()
					continue
			else:
				var ang := rng.randf() * TAU
				p = Vector3(cos(ang) * _flat.x * rng.randf_range(1.05, 2.3), 0, sin(ang) * _flat.y * rng.randf_range(1.05, 2.3))
				if (absf(p.x) < inner.x and absf(p.z) < inner.y) or _on_pad(p, 0.5) or DropOff.keep_clear(_lz, p, 0.5):
					n.free()
					continue
			match kind:
				"succulent":
					n.scale = Vector3.ONE * rng.randf_range(1.2, 2.2)
				"shrub":
					n.scale = Vector3.ONE * rng.randf_range(0.8, 1.5)
				"pine_roots":
					n.scale = Vector3.ONE * rng.randf_range(1.0, 1.8)
					_cut_soil(n)
			n.rotation.y = rng.randf() * TAU
			n.position = Vector3(p.x, ground_height(p.x, p.z) - 0.03, p.z)
			_scenery.add_child(n)


## Pine roots: the scan is a disc of black forest soil with the roots in it,
## which reads as a dark blob on the textured ground. <clump>_cut.png is the
## same scan, lightened, with the soil made transparent, so only the roots and
## twigs show on the ground around them.
func _cut_soil(n: Node3D) -> void:
	if n == null:
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for s in m3.mesh.get_surface_count():
			var base := m3.mesh.surface_get_material(s) as BaseMaterial3D
			if base == null:
				continue
			var key := String(base.resource_name)
			if not _roots_mats.has(key):
				var path := "res://assets/env/plants/%s_cut.png" % key
				var cut: BaseMaterial3D = null
				if ResourceLoader.exists(path):
					cut = base.duplicate() as BaseMaterial3D
					cut.albedo_texture = load(path)
					cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					cut.alpha_scissor_threshold = 0.5
				_roots_mats[key] = cut
			if _roots_mats[key] != null:
				m3.set_surface_override_material(s, _roots_mats[key])


## A scanned rock of one of these kinds, tinted for the world. size > 0 sets
## its height (and keeps it from getting wider than twice that).
func _rock(rng: RandomNumberGenerator, kinds: Array, size: float) -> Node3D:
	var kind: String = kinds[rng.randi() % kinds.size()]
	var file: String = EnvProps.ROCKS.get(kind, "")
	if file == "" or not EnvProps.has(file):
		return null
	var n := EnvProps.piece(file, -1, rng, _tint())
	MapLand.dress_rock(_world, n)
	if size > 0.0:
		var s := EnvProps.size_of(n)
		n.scale = Vector3.ONE * minf(size / maxf(s.y, 0.01), size * 2.0 / maxf(maxf(s.x, s.z), 0.01))
	n.rotation.y = rng.randf() * TAU
	return n


## How high a rock's foot lies at p so that it sits in the ground: down to the
## lowest place under it (on a slope its low side hung in the air), and a bit
## more, for a boulder is round underneath.
func _bed(n: Node3D, p: Vector3) -> float:
	var s := EnvProps.size_of(n) * n.scale.x
	var r := minf(s.x, s.z) * 0.4
	var here := ground_height(p.x, p.z)
	var low := here
	for i in 8:
		var a := TAU * i / 8.0
		low = minf(low, ground_height(p.x + cos(a) * r, p.z + sin(a) * r))
	return maxf(low, here - s.y * 0.45) - s.y * 0.1


func _tint() -> Color:
	return Color(String(_dress.get("tint", "ffffff"))) * 1.15


## A standing rock: the long boulder stood on its end, h metres tall. It
## stands straight, sunk to where it is wide, so a man can put his back to it.
func _pillar(rng: RandomNumberGenerator, h: float) -> Node3D:
	if not EnvProps.has(EnvProps.ROCKS.boulder_b):
		return null
	var rock := EnvProps.piece(EnvProps.ROCKS.boulder_b, -1, rng, _tint())
	MapLand.dress_rock(_world, rock)
	var outer := Node3D.new()
	outer.add_child(rock)
	rock.rotation = Vector3(PI / 2 + rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04))
	var box := Models.bounds(rock, Transform3D.IDENTITY)
	rock.position -= Vector3(box.get_center().x, box.position.y + box.size.y * PILLAR_SUNK, box.get_center().z)
	outer.scale = Vector3.ONE * (h / maxf(box.size.y * (1.0 - PILLAR_SUNK), 0.01))
	outer.rotation.y = rng.randf() * TAU
	return outer


## The cover that belongs to this world. Two tiles of it side by side become
## one piece two tiles long: `_cover` / `_tall_things` then have the same node
## for both.
func _lay_cover(rng: RandomNumberGenerator, grid: Array, built: Dictionary) -> void:
	var up: Dictionary = rules.lift if rules != null else {}
	var decks: Dictionary = rules.decks if rules != null else {}
	for t in [1, 2]:
		var left := []
		for x in cols:
			for y in rows:
				var c := Vector2i(x, y)
				if grid[x][y] == t and not _prop_cells.has(c) and not (built.has(c) and String(built[c]) in ["#", "D", "X"]):
					left.append(c)
		while not left.is_empty():
			var c: Vector2i = left.pop_front()
			var inside := _compound_cells.has(c)
			# The fort's own barricades and slabs still stand by its walls.
			if not inside and _near_compound(c) and rng.randf() < 0.3:
				continue
			if t == 2 and _keep_tall(rng):
				continue
			var brought: bool = inside or not _floors.is_empty() or decks.has(c) or _near_compound(c) or rng.randf() > float(field.row.wild)
			var with := [Vector2i.RIGHT, Vector2i.DOWN]
			if rng.randf() < 0.5:
				with.reverse()
			var n: Node3D = null
			var cells := [c]
			for d in with:
				var o: Vector2i = c + d
				if n == null and left.has(o) and _compound_cells.has(o) == inside and absf(float(up.get(o, 0.0)) - float(up.get(c, 0.0))) < 0.04:
					n = field.cover(true, t == 2, brought)
					if n != null:
						cells = [c, o]
						left.erase(o)
						n.rotation.y = (PI / 2 if d.y != 0 else 0.0) + PI * (rng.randi() % 2)
			if n == null:
				n = field.cover(false, t == 2, brought)
				if n == null:
					continue
				# Alone, it mostly lies across the field, the way the fighting comes.
				n.rotation.y = (PI / 2 if rng.randf() < 0.7 else 0.0) + PI * (rng.randi() % 2)
			if FieldProps.KINDS[n.get_meta("kind")].get("rock", false):
				n.rotation.y += rng.randf_range(-0.14, 0.14)
			_stand(n, cells, t == 2)


func _stand(n: Node3D, cells: Array, tall: bool) -> void:
	var at := Vector3.ZERO
	for c in cells:
		at += cell_pos(c) / cells.size()
	n.position = at - Vector3(0, 0.05, 0)
	n.set_meta("cells", cells)
	_scenery.add_child(n)
	for c in cells:
		(_tall_things if tall else _cover)[c] = n


## Some of a world's own tall things stay: the pillars, the firs, the fungus,
## the cloning tanks.
func _keep_tall(rng: RandomNumberGenerator) -> bool:
	var odds: float = {"kashyyyk": 0.45, "felucia": 0.45, "kamino": 0.35, "christophsis": 0.3, "mygeeto": 0.15}.get(_world, 0.12)
	return rng.randf() < odds


## Half cover on a cell: a scanned boulder (or crates and barrels indoors and
## in cities), about waist high and no wider than the cell. Around a droid
## compound the fort's barricades, on Kamino lab consoles, in the cities cafe
## benches.
func _make_cover(rng: RandomNumberGenerator, c := Vector2i(-99, -99)) -> Node3D:
	if _compound_cells.has(c):
		var crate := _kit_cover(rng)
		if crate != null:
			return crate
	if _near_compound(c) and EnvProps.has_prop("fort") and rng.randf() < 0.8:
		var bar := _barricade(rng)
		if bar != null:
			return bar
	if _dress.get("lab", false) and EnvProps.has_prop("lab") and rng.randf() < 0.25:
		var con := EnvProps.prop("lab", "Terminal")
		EnvProps.fit_height(con, rng.randf_range(1.05, 1.15))
		con.rotation.y = (rng.randi() % 4) * PI / 2
		return con
	if _dress.get("cafe", false) and EnvProps.has_prop("kitchen") and rng.randf() < 0.45:
		var cafe := _cafe(rng)
		if cafe != null:
			return cafe
	if _dress.get("cover", "") == "kit" or not _floors.is_empty():
		return _kit_cover(rng)
	var r := _rock(rng, ["boulder_a", "boulder_b", "rock_c"], rng.randf_range(0.95, 1.15))
	if r != null:
		var s := EnvProps.size_of(r) * r.scale.x
		if maxf(s.x, s.z) > CELL * 1.2:
			r.scale *= CELL * 1.2 / maxf(s.x, s.z)
		r.set_meta("made", "rock")
	return r


## Crates and barrels from the sci-fi kit (Quaternius), waist high.
func _kit_cover(rng: RandomNumberGenerator) -> Node3D:
	var pick: String = ["Prop_Crate3", "Prop_Crate4", "Prop_Barrel_Large", "Prop_Crate3"][rng.randi() % 4]
	var n := EnvProps.kit(pick)
	if n == null:
		return null
	if pick == "Prop_Barrel_Large":
		# Barrels come in a cluster of three.
		var group := Node3D.new()
		for j in 3:
			var bar := EnvProps.kit(pick) if j > 0 else n
			EnvProps.fit_height(bar, 1.05)
			bar.position = Vector3(cos(j * TAU / 3.0), 0, sin(j * TAU / 3.0)) * 0.32
			group.add_child(bar)
		group.rotation.y = rng.randf() * TAU
		return group
	EnvProps.fit_height(n, rng.randf_range(0.95, 1.1))
	n.rotation.y = (rng.randi() % 4) * PI / 2 + rng.randf_range(-0.15, 0.15)
	return n


## Full cover on a cell, h metres tall: a standing rock, a fir tree, or a
## pipe column / stacked crates indoors and in cities. By a droid compound a
## slab of the fort's wall or a fence, on Kamino a cloning tank.
func _tall(b: Dictionary, rng: RandomNumberGenerator, h: float, c := Vector2i(-99, -99)) -> Node3D:
	if b.tall == "stump" and TrenchView.has():
		return TrenchView.trunk(["trunk_mid", "trunk_thin", "trunk_high", "trunk_tall"][rng.randi() % 4], rng)
	if _near_compound(c) and EnvProps.has_prop("fort") and rng.randf() < 0.75:
		var slab := _fort_tall(rng)
		if slab != null:
			return slab
	if _dress.get("lab", false) and EnvProps.has_prop("lab") and (field != null or rng.randf() < 0.6):
		var tank := EnvProps.prop("lab", "Tank")
		MapLand.clone_tank(tank)
		EnvProps.fit_width(tank, rng.randf_range(1.4, 1.55))
		tank.rotation.y = rng.randf() * TAU
		return tank
	if _dress.get("cover", "") == "kit" or not _floors.is_empty():
		var own := field.cover(false, true, true) if field != null else null
		if own != null:
			own.rotation.y = PI / 2 * (rng.randi() % 4)
			return own
		if rng.randf() < 0.5:
			var col := EnvProps.kit("Column_Pipes")
			if col != null:
				EnvProps.fit_height(col, h + 0.6)
				return col
		var chest := EnvProps.kit("Prop_Chest")
		if chest == null:
			return null
		var stack := Node3D.new()
		EnvProps.fit_height(chest, 1.9)
		chest.rotation.y = (rng.randi() % 4) * PI / 2
		stack.add_child(chest)
		var top := EnvProps.kit("Prop_Crate3")
		if top != null:
			EnvProps.fit_height(top, 1.0)
			top.position.y = 1.9
			top.rotation.y = rng.randf_range(-0.6, 0.6)
			stack.add_child(top)
		return stack
	if _world == "kashyyyk" and b.tall == "tree":
		var t := MapLand.tree(rng)
		if t != null:
			EnvProps.fit_height(t, h * rng.randf_range(2.6, 3.4))
			t.rotation.y = rng.randf() * TAU
			# A clump of roots at its foot reads as "big tree, solid cover".
			var roots := EnvProps.piece(EnvProps.PLANTS.pine_roots, -1, rng)
			if roots != null:
				roots.scale = Vector3.ONE * 1.6
				roots.rotation.y = rng.randf() * TAU
				_cut_soil(roots)
				t.add_child(roots)
				roots.scale /= t.scale.x
			return t
	if _dress.get("pillars", false):
		return _pillar(rng, h)
	if b.tall == "crystal":
		return MapLand.crystal("christophsis" if _world == "umbara" else _world, h, rng)
	if b.tall == "tree":
		return MapLand.fungus(h, rng, true)
	return null


# ---------------------------------------------------------------- the Sketchfab packs

## Within three tiles of the droid compound (and not inside it).
func _near_compound(c: Vector2i) -> bool:
	if c.x < 0 or _compound_cells.has(c):
		return false
	return _rects.any(func(q: Rect2i): return q.grow(3 if _rects.size() < 2 else 2).has_point(c))


## Half cover by a compound: one of Fort Sunfire's barricades, about waist
## high, lying across the field so it faces the way the fighting comes.
func _barricade(rng: RandomNumberGenerator) -> Node3D:
	var pick: String = EnvProps.FORT_BARRIERS[rng.randi() % EnvProps.FORT_BARRIERS.size()]
	var n := CompoundKit.fort(EnvProps.prop("fort", pick), _world)
	if n == null:
		return null
	var s := EnvProps.size_of(n)
	n.scale = Vector3.ONE * minf(rng.randf_range(1.0, 1.15) / maxf(s.y, 0.01), CELL * 1.1 / maxf(maxf(s.x, s.z), 0.01))
	n.rotation.y = (PI / 2 if rng.randf() < 0.2 else 0.0) + (rng.randi() % 2) * PI + rng.randf_range(-0.08, 0.08)
	return n


## Full cover by a compound: an end slab of the fort's sloped wall, or a
## fence panel stood up a little taller.
func _fort_tall(rng: RandomNumberGenerator) -> Node3D:
	var pick: String = "wall_end_b" if rng.randf() < 0.6 else ["fence_a", "fence_b", "fence_posts"][rng.randi() % 3]
	var n := CompoundKit.fort(EnvProps.prop("fort", pick), _world)
	if n == null:
		return null
	var s := EnvProps.size_of(n)
	var fit := CELL * 1.05 / maxf(maxf(s.x, s.z), 0.01)
	n.scale = Vector3(fit, minf(fit * 1.35, 3.4 / maxf(s.y, 0.01)), fit)
	n.rotation.y = (rng.randi() % 2) * PI + (PI / 2 if s.x > s.z else 0.0)
	return n


## City cover from the Genesis kitchen kit: a booth, a bench, a cooker, or
## a table with its bench, no wider than the tile.
func _cafe(rng: RandomNumberGenerator) -> Node3D:
	var sets := [["outer_bench"], ["inner_bench"], ["double_bench"], ["strait_bench"], ["cooking_station"],
		["cooking_large_heating_pod"], ["table_strait_large", "simple_bench"], ["cooker_large"]]
	var pick: Array = sets[rng.randi() % sets.size()]
	var root := Node3D.new()
	var z := 0.0
	for i in pick.size():
		var n := EnvProps.prop("kitchen", String(pick[i]))
		if n == null:
			continue
		var s := EnvProps.size_of(n)
		if i == 0:
			z = s.z * 0.5
		else:
			n.position.z = z + s.z * 0.5 + 0.05
		root.add_child(n)
	if root.get_child_count() == 0:
		root.free()
		return null
	# Centre the set on the tile and keep it inside it.
	var box := Models.bounds(root, Transform3D.IDENTITY)
	for k in root.get_children():
		(k as Node3D).position -= Vector3(box.get_center().x, 0, box.get_center().z)
	var k := CELL * 1.05 / maxf(maxf(box.size.x, box.size.z), 0.01)
	var hk := 1.2 / maxf(box.size.y, 0.01)
	root.scale = Vector3.ONE * minf(1.0, minf(k, hk))
	root.rotation.y = (rng.randi() % 4) * PI / 2 + rng.randf_range(-0.1, 0.1)
	return root


## Where the fort's buildings (and the Moss comms mast) stand around the
## field: along the far edge and the far halves of the sides, never on the
## camera side. Runs before the ground is built: the ground under each one
## is levelled (Terrain pads). [{node, at: Vector2, rot, level}]
func _plan_outpost(rng: RandomNumberGenerator) -> Array:
	var out := []
	var n: int = int(_dress.get("base", 0)) if EnvProps.has_prop("fort") else 0
	# With camps, yards and wrecks round the field (_plan_sets) the big buildings
	# are fewer and stand behind those.
	var back := 0.0
	if FieldProps.has(_world):
		n = mini(n, 3)
		back = 8.0
	var mast: bool = EnvProps.has_prop("pylon") and rng.randf() < float(_dress.get("pylon", 0.0))
	if n <= 0 and not mast:
		return out
	var hx := cols * CELL * 0.5
	var hz := rows * CELL * 0.5
	# Keep clear of the field, so levelling a pad doesn't tilt the edge tiles.
	var taken: Array[Rect2] = [Rect2(-hx - 4.0, -hz - 4.0, hx * 2.0 + 8.0, hz * 2.0 + 8.0)]
	if _berth.has_area():
		taken.append(_berth.grow(3.0))
	if not _lz.is_empty():
		# And clear of where the gunship comes down.
		taken.append(Rect2(float(_lz.x) - 12.5, float(_lz.z) - 13.0, float(_lz.edge) - float(_lz.x) + 13.0, 27.0))
	var pool: Array = EnvProps.FORT_BUILDINGS.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var pads := []
	if mast:
		var pad := EnvProps.prop("pylon", "Pad")
		var tower := EnvProps.prop("pylon", "Tower")
		if pad != null and tower != null:
			var k := rng.randf_range(0.4, 0.5)
			var holder := Node3D.new()
			pad.scale = Vector3.ONE * k
			tower.scale = Vector3.ONE * k
			# The mast's foot sinks 2.4 m into the pad (or its feet would stand on tiptoe).
			tower.position.y = -2.4 * k
			holder.add_child(pad)
			holder.add_child(tower)
			var ps := EnvProps.size_of(pad) * k
			var at := Vector2(rng.randf_range(-hx, hx), -(hz + 14.0 + back * 0.5 + rng.randf_range(0.0, 8.0)))
			out.append({"node": holder, "at": at, "rot": rng.randf() * TAU, "half": Vector2(ps.x, ps.z) * 0.5})
			taken.append(Rect2(at - Vector2(ps.x, ps.z) * 0.5 - Vector2(2, 2), Vector2(ps.x, ps.z) + Vector2(4, 4)))
	for piece_name in pool:
		if n <= 0:
			break
		var node := CompoundKit.fort(EnvProps.fort(String(piece_name)), _world)
		if node == null:
			continue
		var sz := EnvProps.size_of(node) * EnvProps.FORT_SCALE
		var placed := false
		for attempt in 14:
			var far := rng.randf() < 0.6
			var rot := (rng.randi() % 2) * PI + (0.0 if far else PI / 2)
			var w := sz.x if absf(sin(rot)) < 0.5 else sz.z
			var d := sz.z if absf(sin(rot)) < 0.5 else sz.x
			var at: Vector2
			if far:
				at = Vector2(rng.randf_range(-hx - 8.0, hx + 8.0), -(hz + 5.6 + back + d * 0.5 + rng.randf_range(0.0, 5.0)))
			else:
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				at = Vector2(side * (hx + 5.6 + back + w * 0.5 + rng.randf_range(0.0, 4.0)), rng.randf_range(-hz - 6.0, hz * 0.15))
			var foot := Rect2(at - Vector2(w, d) * 0.5 - Vector2(1.5, 1.5), Vector2(w, d) + Vector2(3, 3))
			if taken.any(func(r: Rect2): return r.intersects(foot)):
				continue
			taken.append(foot)
			out.append({"node": node, "at": at, "rot": rot + rng.randf_range(-0.06, 0.06), "half": Vector2(w, d) * 0.5})
			placed = true
			n -= 1
			break
		if not placed:
			node.free()
	# Levels: the ground's own height around each footprint, before any pads.
	for o in out:
		var at: Vector2 = o.at
		var hf: Vector2 = o.half
		var sum := 0.0
		for q in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			sum += Terrain.height(_noise, at.x + q.x * hf.x, at.y + q.y * hf.y, _flat)
		o["level"] = sum / 5.0
		pads.append({"c": at, "half": hf + Vector2(1.3, 1.3), "level": o["level"]})
	if not pads.is_empty():
		_noise.set_meta("pads", pads)
	return out


func _build_outpost() -> void:
	for o in _outpost:
		var node: Node3D = o.node
		var foot: float = float(o.level) - float(o.get("sunk", 0.12))
		if not o.has("sunk"):
			# A big building stands on the lowest ground along its walls, or a corner hangs in the air.
			for q in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0)]:
				var p: Vector2 = o.at + (o.half + Vector2(0.5, 0.5)) * q
				foot = maxf(minf(foot, ground_height(p.x, p.y) - 0.08), float(o.level) - 0.9)
		node.position = Vector3(o.at.x, foot, o.at.y)
		node.rotation.y = float(o.rot)
		_scenery.add_child(node)
		if o.get("wreck", false):
			scar(node.position, maxf(o.half.x, o.half.y) * 0.9, "scorch")
			fx.smoke_over(node, o.smoke)


## The camps, yards and wrecks beside the field (FieldProps.SETS): round the
## far side and the far halves of the ends, on level ground of their own.
func _plan_sets(rng: RandomNumberGenerator) -> void:
	var hx := cols * CELL * 0.5
	var hz := rows * CELL * 0.5
	var taken: Array[Rect2] = [Rect2(-hx - 3.6, -hz - 3.6, hx * 2.0 + 7.2, hz * 2.0 + 7.2)]
	if _berth.has_area():
		taken.append(_berth.grow(2.0))
	if not _lz.is_empty():
		taken.append(Rect2(float(_lz.x) - 12.5, float(_lz.z) - 13.0, float(_lz.edge) - float(_lz.x) + 13.0, 27.0))
	for o in _outpost:
		taken.append(Rect2(o.at - o.half - Vector2(1.5, 1.5), o.half * 2.0 + Vector2(3, 3)))
	var ours: bool = rules != null and rules.mission != null and String(rules.mission.kind) in ["relay", "escort", "hold", "line"]
	var pads: Array = _noise.get_meta("pads", [])
	var own := String(rules.mission.info.get("landmark", "")) if rules != null and rules.mission != null else ""
	for s in field.sets(ours):
		var placed := false
		if s.wreck and own != "":
			s.node.free()    # (this fight has a wreck of its own, on the field)
			continue
		for attempt in 40:
			var camp: bool = s.ours
			var far: bool = s.far or rng.randf() < 0.6
			var rot := (0.0 if far else PI / 2 * (1.0 if rng.randf() < 0.5 else -1.0)) + rng.randf_range(-0.12, 0.12)
			if s.wreck:
				rot = rng.randf() * TAU
			var hf := Vector2(absf(cos(rot)) * s.half.x + absf(sin(rot)) * s.half.y, absf(sin(rot)) * s.half.x + absf(cos(rot)) * s.half.y)
			var at: Vector2
			if far:
				# Ours stands at our end, theirs at theirs.
				var lo := -hx - 6.0 if camp or s.wreck else -hx * 0.2
				var hi := hx + 6.0 if not camp or s.wreck else hx * 0.2
				at = Vector2(rng.randf_range(lo, hi), -(hz + 3.8 + hf.y + rng.randf_range(0.0, 3.0)))
			else:
				var side := -1.0 if camp or (s.wreck and rng.randf() < 0.4) else 1.0
				at = Vector2(side * (hx + 3.8 + hf.x + rng.randf_range(0.0, 3.0)), rng.randf_range(-hz - 4.0, hz * 0.35))
			var foot := Rect2(at - hf - Vector2(0.8, 0.8), hf * 2.0 + Vector2(1.6, 1.6))
			if taken.any(func(r: Rect2): return r.intersects(foot)):
				continue
			taken.append(foot)
			var level := 0.0
			for q in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				level += Terrain.height(_noise, at.x + q.x * hf.x, at.y + q.y * hf.y, _flat) / 5.0
			pads.append({"c": at, "half": hf + Vector2(0.4, 0.4), "level": level})
			_outpost.append({"node": s.node, "at": at, "rot": rot, "half": hf, "level": level, "sunk": 0.02, "wreck": s.wreck, "smoke": s.smoke})
			placed = true
			break
		if not placed:
			(s.node as Node3D).free()
	if not pads.is_empty():
		_noise.set_meta("pads", pads)


## Is p on (or within margin of) one of the levelled building pads?
func _on_pad(p: Vector3, margin: float) -> bool:
	if _berth.has_area() and _berth.grow(margin).has_point(Vector2(p.x, p.z)):
		return true
	for o in _outpost:
		var hf: Vector2 = o.half
		if absf(p.x - o.at.x) < hf.x + margin and absf(p.z - o.at.y) < hf.y + margin:
			return true
	return _over_ditch(p, margin)


## Is that over a trench, or nearer to one than that?
func _over_ditch(p: Vector3, margin := 0.2) -> bool:
	var dug := trenches()
	return dug != null and (dug.has(dug.tile(p.x, p.z)) or dug.out_of(p.x, p.z) < margin)


## Kamino: glowing cloning tanks from the science lab around the field.
func _lab_scenery(rng: RandomNumberGenerator) -> void:
	if not EnvProps.has_prop("lab"):
		return
	var hx := cols * CELL * 0.5
	var hz := rows * CELL * 0.5
	for i in 7:
		var tank := EnvProps.prop("lab", "Tank")
		if tank == null:
			return
		MapLand.clone_tank(tank)
		EnvProps.fit_height(tank, rng.randf_range(4.5, 7.0))
		var at: Vector3
		if i < 4:
			at = Vector3(lerpf(-hx, hx, (i + rng.randf_range(0.2, 0.8)) / 4.0), 0, -(hz + rng.randf_range(2.5, 5.0)))
		else:
			at = Vector3((hx + rng.randf_range(2.5, 4.5)) * (-1.0 if i % 2 == 0 else 1.0), 0, rng.randf_range(-hz, hz * 0.3))
		if DropOff.keep_clear(_lz, at, 2.5):
			tank.free()
			continue
		at.y = ground_height(at.x, at.z) - 0.05
		tank.position = at
		tank.rotation.y = rng.randf() * TAU
		_scenery.add_child(tank)


## A comms mast (props/pylon.glb's tower) rising from the far corner of the
## droid compound's wall: you can spot the compound from anywhere.
func _compound_mast(_cells: Dictionary) -> void:
	if _mast_at.x < 0 or not EnvProps.has_prop("pylon"):
		return
	var t := EnvProps.prop("pylon", "Tower")
	if t == null:
		return
	EnvProps.fit_width(t, 1.05)
	t.position = cell_pos(_mast_at) - Vector3(0, 0.3, 0)
	t.rotation.y = randf() * TAU
	_scenery.add_child(t)


## The far-most wall corner of the compound's outline (where the mast goes).
func _mast_cell(cells: Dictionary) -> Vector2i:
	if _rects.is_empty() or not EnvProps.has_prop("pylon"):
		return Vector2i(-1, -1)
	var r: Rect2i = _rects[0]
	var best := Vector2i(-1, -1)
	for c in [r.position, Vector2i(r.end.x - 1, r.position.y), Vector2i(r.position.x, r.end.y - 1), r.end - Vector2i.ONE]:
		if String(cells.get(c, "")) == "#" and (best.x < 0 or c.y < best.y):
			best = c
	return best


## The ground under the compound is levelled (the same pads as the fort
## buildings around the field), so its floors and walls sit flat.
func _level_compound() -> void:
	for r in _rects:
		if (r as Rect2i).size != Vector2i.ZERO:
			_level_rect(r)


## The platforms of a mission's field (FieldMap.decks), in metres: the ground
## is levelled under each, and ground_height knows their tops and ramps.
func _plan_decks(list: Array) -> void:
	for d in list:
		var top := _metres(d.top)
		var all := top
		var out := {"top": top, "ramps": [], "tiles": d}
		for r in d.ramps:
			var q := _metres(r.rect)
			var way := Vector2(r.way)
			all = all.merge(q)
			out.ramps.append({"rect": q, "way": way, "long": absf(way.x) * q.size.x + absf(way.y) * q.size.y,
				"foot": q.get_center() - way * (q.size * 0.5)})
		out.all = all
		var mid := top.get_center()
		out.level = Terrain.height(_noise, mid.x, mid.y, _flat) if is_nan(_plated) else _plated
		var pads: Array = _noise.get_meta("pads", [])
		pads.append({"c": all.get_center(), "half": all.size * 0.5 + Vector2(0.5, 0.5), "level": out.level, "ease": 2.4})
		_noise.set_meta("pads", pads)
		_decks.append(out)


## A rect of tiles on the ground, in metres (x, z).
func _metres(r: Rect2i) -> Rect2:
	return Rect2((Vector2(r.position) - Vector2(cols, rows) * 0.5) * CELL, Vector2(r.size) * CELL)


## Builds them (CompoundKit): their sides, plates and ramps, exactly as high and
## as wide as ground_height and the rules have them.
func _build_decks() -> void:
	CompoundKit.build_decks(_scenery, _world, _decks, rules.ramps if rules != null else {}, cell_pos)


func _level_rect(r: Rect2i) -> void:
	var lo := Vector2((r.position.x - (cols - 1) / 2.0) * CELL, (r.position.y - (rows - 1) / 2.0) * CELL)
	var hi := Vector2((r.end.x - 1 - (cols - 1) / 2.0) * CELL, (r.end.y - 1 - (rows - 1) / 2.0) * CELL)
	var mid := (lo + hi) / 2.0
	var sum := 0.0
	for q in [mid, lo, hi, Vector2(lo.x, hi.y), Vector2(hi.x, lo.y)]:
		sum += Terrain.height(_noise, q.x, q.y, _flat)
	var pads: Array = _noise.get_meta("pads", [])
	# (With several on one field the ground eases back sooner, or one would
	# tilt the floor of the next.)
	pads.append({"c": mid, "half": (hi - lo) / 2.0 + Vector2(CELL * 0.5 + 0.4, CELL * 0.5 + 0.4), "level": sum / 5.0 if is_nan(_plated) else _plated,
		"ease": 5.0 if _rects.size() < 2 else 2.4})
	_noise.set_meta("pads", pads)


## The ground under their shuttle, level with the pad behind her.
func _level_berth() -> void:
	if not _berth.has_area():
		return
	var pads: Array = _noise.get_meta("pads", [])
	pads.append({"c": _berth.get_center(), "half": _berth.size * 0.5, "level": _plated, "ease": 5.0})
	_noise.set_meta("pads", pads)


## Ship interior from Quaternius's sci-fi kit: deck plates, bulkheads with a
## cable run along the top on the far side, corner columns, consoles, barrels
## and wall lights. False when the kit isn't there.
func _build_ship_interior(grid: Array, rng: RandomNumberGenerator) -> bool:
	if not EnvProps.has(EnvProps.KIT):
		return false
	var half := Vector2((cols + 1) * CELL / 2.0, (rows + 1) * CELL / 2.0)
	var tile := 4.0
	# Deck: 4 m plates, a darker run down the middle.
	var nx := int(ceil(half.x * 2.0 / tile)) + 1
	var nz := int(ceil(half.y * 2.0 / tile)) + 1
	for ix in nx:
		for iz in nz:
			var x := -nx * tile / 2.0 + (ix + 0.5) * tile
			var z := -nz * tile / 2.0 + (iz + 0.5) * tile
			var kind: String = "Platform_DarkPlates" if iz == nz / 2 else ["Platform_Metal", "Platform_Squares", "Platform_Metal", "Platform_Simple"][rng.randi() % 4]
			# The plain plates are near white: grey them so the deck doesn't glare.
			var p := EnvProps.kit(kind, Color(0.6, 0.63, 0.68) if kind == "Platform_Simple" else Color.WHITE)
			if p == null:
				continue
			p.position = Vector3(x, 0.01, z)
			p.rotation.y = (rng.randi() % 4) * PI / 2 if kind != "Platform_DarkPlates" else 0.0
			_scenery.add_child(p)
	# Bulkheads: full walls on three sides, a low wall on the camera side.
	var sides := [
		[Vector3(0, 0, -1), half.x, "WallAstra_Straight"],
		[Vector3(-1, 0, 0), half.y, "WallAstra_Straight"],
		[Vector3(1, 0, 0), half.y, "WallAstra_Straight"],
		[Vector3(0, 0, 1), half.x, "ShortWall_DarkMetal2_Straight"],
	]
	for sd in sides:
		var out: Vector3 = sd[0]
		var span: float = sd[1]
		var along := Vector3(-out.z, 0, out.x)
		var dist: float = (half.y if out.z != 0.0 else half.x) + 0.55
		var n := int(ceil(span * 2.0 / tile)) + 1
		for i in n:
			var off := -n * tile / 2.0 + (i + 0.5) * tile
			var piece: String = sd[2]
			if piece == "WallAstra_Straight" and i % 3 == 1:
				piece = "WallAstra_Straight_Window" if out.z != 0.0 else "WallBand_Straight"
			var w := EnvProps.kit(piece)
			if w == null:
				continue
			# Kit walls run along z with their face toward +x: turn the face inward.
			w.rotation.y = atan2(out.z, -out.x)
			w.position = out * dist + along * off
			_scenery.add_child(w)
			if out.z < 0.0:
				var top := EnvProps.kit("TopCables_Straight")
				if top != null:
					top.rotation.y = w.rotation.y
					top.position = w.position + Vector3(0, 3.0, 0) - out * 0.2
					_scenery.add_child(top)
			# Wall lights every other panel, with a real light under them.
			if piece != "ShortWall_DarkMetal2_Straight" and i % 2 == 0:
				var lamp := EnvProps.kit("Prop_Light_Wide")
				if lamp != null:
					lamp.rotation.y = w.rotation.y
					lamp.position = out * (dist - 0.7) + along * off + Vector3(0, 2.6, 0)
					_scenery.add_child(lamp)
				var light := OmniLight3D.new()
				light.light_color = Color("c8d8ff") if i % 4 == 0 else Color("ffb890")
				light.omni_range = 7.5
				light.light_energy = 0.9
				light.position = out * (dist - 1.6) + along * off + Vector3(0, 2.4, 0)
				_scenery.add_child(light)
	# Corner columns.
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			var col := EnvProps.kit("Column_Large_Straight" if cz < 0 else "Column_Astra")
			if col == null:
				continue
			EnvProps.fit_height(col, 5.0 if cz < 0 else 2.2)
			col.position = Vector3(cx * (half.x + 0.4), 0, cz * (half.y + 0.4))
			_scenery.add_child(col)
	# Consoles, barrels and crates against the walls, outside the cells.
	for i in 12:
		var side: Vector3 = [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(1, 0, 0)][i % 3]
		var along := Vector3(-side.z, 0, side.x)
		var span: float = half.x if side.z != 0.0 else half.y
		var kind: String = ["Prop_Computer", "Prop_Barrel_Large", "Prop_Crate4", "Prop_AccessPoint"][rng.randi() % 4]
		var prop := EnvProps.kit(kind)
		if prop == null:
			continue
		if kind == "Prop_Crate4":
			EnvProps.fit_height(prop, 0.9)
		var d: float = (half.y if side.z != 0.0 else half.x) - 0.15
		prop.position = side * d + along * rng.randf_range(-span + 1.0, span - 1.0)
		prop.rotation.y = atan2(side.x, side.z) + PI
		if kind == "Prop_AccessPoint":
			prop.position.y = 0.4
		_scenery.add_child(prop)
	# A dim red alarm wash, like before.
	var alarm := OmniLight3D.new()
	alarm.light_color = Color("ff4a3a")
	alarm.omni_range = 16.0
	alarm.light_energy = 0.35
	alarm.position = Vector3(0, 4.5, -half.y * 0.5)
	_scenery.add_child(alarm)
	return true


## Ship interior: bulkhead walls and lights around the deck.
func _build_corridor(col: Color, rng: RandomNumberGenerator) -> void:
	var half := Vector2((cols + 1) * CELL / 2.0, (rows + 1) * CELL / 2.0)
	var wall_mat := Models.mat(Color("4a515c"), 0.5, 0.5)
	var trim := Models.glow(Color("ff5a3a"), 1.0)
	for side in [-1, 1]:
		for axis in [0, 1]:
			var w := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(half.x * 2 + 2, 3.0, 0.6) if axis == 0 else Vector3(0.6, 3.0, half.y * 2 + 2)
			w.mesh = box
			w.material_override = wall_mat
			w.position = Vector3(0, 1.5, side * half.y) if axis == 0 else Vector3(side * half.x, 1.5, 0)
			_scenery.add_child(w)
			# Red alarm strip along the wall.
			var strip := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(box.size.x, 0.08, box.size.z + 0.05) if axis == 0 else Vector3(box.size.x + 0.05, 0.08, box.size.z)
			strip.mesh = sb
			strip.material_override = trim
			strip.position = w.position + Vector3(0, 0.9, 0)
			_scenery.add_child(strip)
	for i in 4:
		var light := OmniLight3D.new()
		light.light_color = Color("ff6a4a") if i % 2 == 0 else Color("c8d4ff")
		light.omni_range = 9.0
		light.light_energy = 1.2
		light.position = Vector3((i - 1.5) * half.x * 0.6, 3.5, 0)
		_scenery.add_child(light)


const OFFICER_RANKS := ["2lt", "lieutenant", "captain", "major", "commander", "marshal"]


func _add_unit(u: Dictionary) -> void:
	var node := Node3D.new()
	add_child(node)
	var droid: bool = u.t.get("droid", false)
	var team: Color = Game.FACTION_COLOR[u.side]
	var rig: Node3D
	if u.t.get("relay", false):
		rig = MissionView.RelayRig.new()
	elif u.t.get("projector", false):
		rig = MissionView.ProjectorRig.new()
	elif u.t.get("tank", false):
		rig = CityView.TankRig.create(u.side == Game.REPUBLIC, rules.mission.tank_spot(u))
		HeavyBolt.warm(camera)
	elif u.t.get("turret", false):
		rig = TurretRig.new()
	else:
		rig = DroidRig.create(u.t.rank != "private", u.t.get("hutt", false), u.t.get("pirate", false), "radio" if u.get("kind", "") == "radio" else DroidRig.kind_for(u.t), DroidRig.variant_for(u.t, _world, _planet)) if droid else TrooperRig.create(UNIT_HEIGHT, team, TrooperRig.look_for(u.t), not u.get("unarmed", false))
	if rig is TrooperRig:
		(rig as TrooperRig).anim_set = "loco"   # the rifle locomotion pack
		# Officers carry a DC-17 and move with the pistol pack.
		# (What else a man has in his hands comes with his look: Guns.carried.)
		(rig as TrooperRig).sidearm = not droid and String(u.t.get("rank", "")) in OFFICER_RANKS and (rig as TrooperRig).gun == ""
	node.add_child(rig)
	if u.t.get("boss", false):
		rig.scale *= 1.15   # generals stand out on the field
	# Team ring on the ground.
	var ring := UnitRing.new(self, UnitRing.TANK if rig is CityView.TankRig else UnitRing.MAN)
	node.add_child(ring)
	# Where his health and state float (UnitTags draws them): hidden with this.
	var label := Node3D.new()
	node.add_child(label)
	node.position = cell_pos(u.cell)
	# Face the other side: Republic deploys on the left (-x).
	node.rotation.y = PI / 2 if u.side == Game.REPUBLIC else -PI / 2
	_units[u.t.uid] = {"node": node, "rig": rig, "label": label, "ring": ring, "team": _ring_of(u.side)}
	if not rig is TurretRig:
		var f := Fighter.new()
		node.add_child(f)
		_units[u.t.uid].fighter = f
		f.setup(self, u, _units[u.t.uid])
		if _muddy() and (rig is TrooperRig or rig is DroidRig):
			# (Nobody stays clean here: boots and shins first, more on some than on others.)
			var k := randf_range(0.7, 1.15)
			TrooperMud.wear(rig, (Vector4(0.86, 0.6, 0.75, 0.4) if u.side == Game.REPUBLIC else Vector4(0.8, 0.0, 0.6, 0.2)) * k)
	elif rig is MissionView.ProjectorRig and solid != null:
		solid.add(rig)
	elif rig is CityView.TankRig:
		# (The node keeps still: the hull and the turret turn on their own.)
		node.rotation.y = 0.0
		ring.position += (rig as CityView.TankRig).off
		if solid != null:
			solid.add(rig)
	update_unit(u, false)


## The ring at a unit's feet, as on the panes: hologram blue is yours, red is
## theirs, and the one you command turns amber.
static func _ring_of(side: String) -> Color:
	return Color("4fc3ff") if side == Game.REPUBLIC else Color("ff5a48")


# ================================================================ coordinates

## The trenches of this field, or null.
func trenches() -> Trenches:
	return _noise.get_meta("trenches") if _noise != null and _noise.has_meta("trenches") else null


## How high a man stands there: the ground's height, but his boots go into deep
## mud, and the broken edge of a shell hole doesn't throw him up and down.
const SINKS := 0.07
func footing(x: float, z: float) -> float:
	var h := ground_height(x, z)
	var dug := trenches()
	if dug == null:
		return h
	var hole := 0.0
	if not dug.has(dug.tile(x, z)):
		for o in dug.holes:
			hole = maxf(hole, 1.0 - smoothstep(1.2, 1.5, Vector2(x, z).distance_to(o.at) / float(o.r)))
	if hole > 0.0:
		var about := h
		for d: Vector2i in Trenches.DIRS4:
			about += lid(x + d.x * 0.32, z + d.y * 0.32)
		h = lerpf(h, about / 5.0, hole)
	return h - TrenchView.soft(dug, x, z) * SINKS


## Is there anything to stand on but one level floor?
func uneven() -> bool:
	return _noise != null or prism != null


## What a foot there stands on, of somebody who stands at height y himself. NAN:
## something else than what he stands on (the ground over a trench he is in,
## another floor).
func underfoot(x: float, z: float, y: float) -> float:
	var dug := trenches()
	if dug == null:
		var h := ground_height(x, z)
		return h if absf(h - y) < 0.5 else NAN
	var over := Terrain.land(_noise, x, z, _flat)
	if dug.has(dug.tile(x, z)):
		if y > over - Trenches.DEEP * 0.5:
			return NAN
		return maxf(ground_height(x, z), over - Trenches.DEEP + (_trench_view.step_up(x, z) if _trench_view != null else 0.0)) - TrenchView.soft(dug, x, z) * SINKS
	var h := lid(x, z)
	return h - TrenchView.soft(dug, x, z) * SINKS if h - y < 0.5 else NAN


## How far the sandbags (or whatever else lies there) stand up over the lip of
## a trench tile on that side (metres).
func lip_top(c: Vector2i, d: Vector2i) -> float:
	return float(_trench_view.tops.get([c, d], 0.0)) if _trench_view != null else 0.0


## Where a man stands who looks out over the lip there: this far along the
## wall from the middle of the tile (metres, TrenchView.along).
func lip_aside(c: Vector2i, d: Vector2i) -> float:
	return _trench_view.clear_of_ladder(c, d) if _trench_view != null else 0.0


## (TrenchView.room)
func trench_room(c: Vector2i) -> Vector4:
	return _trench_view.room(c) if _trench_view != null else Vector4.ONE * CELL


func ground_height(x: float, z: float) -> float:
	if prism != null:
		return prism.height(x)
	if _noise == null:
		return 0.0
	if not _floors.is_empty():
		var c := Vector2i(floori(x / CELL + cols * 0.5), floori(z / CELL + rows * 0.5))
		if _floors.has(c):
			return float(_floors[c])
		# (The streets and their pavements run on beyond the field.)
		var edge := c.clamp(Vector2i.ZERO, Vector2i(cols - 1, rows - 1))
		if edge != c and (edge.x != c.x) != (edge.y != c.y) and float(_floors.get(edge, -1.0)) > 0.0:
			return float(_floors[edge])
	for d in _decks:
		if (d.all as Rect2).has_point(Vector2(x, z)):
			if (d.top as Rect2).has_point(Vector2(x, z)):
				return float(d.level) + FieldMap.HILL_UP
			for r in d.ramps:
				if (r.rect as Rect2).has_point(Vector2(x, z)):
					var up: float = Vector2(x - r.foot.x, z - r.foot.y).dot(r.way) / float(r.long)
					return float(d.level) + FieldMap.HILL_UP * clampf(up, 0.0, 1.0)
	return Terrain.height(_noise, x, z, _flat)


## Is the ground metal there: a ship's deck, a compound's floor, a platform, a
## plated yard or landing pad, the gangway over a canal? (The bridge is a road.)
func on_metal(p: Vector3) -> bool:
	if not _deck.is_empty():
		return true
	var c := Vector2i(floori(p.x / CELL + cols * 0.5), floori(p.z / CELL + rows * 0.5))
	if _compound_cells.has(c) or _decks.any(func(d): return (d.all as Rect2).has_point(Vector2(p.x, p.z))):
		return true
	return _plates.any(func(r: Rect2i): return r.has_point(c))


## ... or something laid that no grass grows through: those, but not the ground
## along the outside of a compound's walls, only its doorsteps.
func _laid(p: Vector3) -> bool:
	if _over_ditch(p):
		return true
	var c := Vector2i(floori(p.x / CELL + cols * 0.5), floori(p.z / CELL + rows * 0.5))
	if not _compound_cells.has(c):
		for d in [Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
			var q: Vector3 = p + d
			if String(_compound_cells.get(Vector2i(floori(q.x / CELL + cols * 0.5), floori(q.z / CELL + rows * 0.5)), "")) in ["D", "X"]:
				return true
		return on_metal(p)
	return _room_tile(_compound_cells, c)


func cell_pos(c: Vector2i) -> Vector3:
	var x := (c.x - (cols - 1) / 2.0) * CELL
	var z := (c.y - (rows - 1) / 2.0) * CELL
	return Vector3(x, ground_height(x, z), z)


func screen_to_cell(screen: Vector2) -> Vector2i:
	if aim.picking():
		return aim.pick(screen)   # over a shoulder you point at droids, not at tiles
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var p := _met(from, dir)
	var cx := roundi(p.x / CELL + (cols - 1) / 2.0)
	var cy := roundi(p.z / CELL + (rows - 1) / 2.0)
	return Vector2i(cx, cy)


## Where a ray from the camera meets the ground (the battle area is nearly
## flat). Between trenches it is followed all the way down: to the floor of
## one, to the wall it ends on or to a man down there, because the tile he sees
## is the one he means.
func _met(from: Vector3, dir: Vector3) -> Vector3:
	var dug := trenches()
	if dug == null or dir.y > -0.01:
		var flat := from + dir * ((0.0 - from.y) / dir.y)
		return from + dir * ((ground_height(flat.x, flat.z) - from.y) / dir.y)
	var p := from + dir * (minf(1.5 - from.y, 0.0) / dir.y)
	var step := dir * (0.05 / -dir.y)
	for i in 60:
		if p.y + step.y <= ground_height(p.x + step.x, p.z + step.z) or p.y < 0.0 and _boards(dug, p):
			break
		p += step
	for v: Dictionary in _units.values():
		var at: Vector3 = v.node.position
		if v.node.visible and dug.has(dug.tile(at.x, at.z)):
			var near := Geometry3D.get_closest_points_between_segments(at, at + Vector3(0, 1.75, 0), p - step * 40.0, p)
			if near[0].distance_to(near[1]) < 0.25:
				return at
	if lid(p.x, p.z) - p.y < 0.15:
		return p + dir * ((ground_height(p.x, p.z) - p.y) / dir.y)
	while not dug.has(dug.tile(p.x, p.z)) and p.y < 1.0:       # (the wall stands a little outside its tile)
		p -= step
	return p


## Is this place down in a trench inside the boards along its walls?
func _boards(dug: Trenches, p: Vector3) -> bool:
	var c := dug.tile(p.x, p.z)
	var off := Vector2(p.x, p.z) - dug.mid(c)
	return dug.lips(c).any(func(d): return off.dot(Vector2(d)) > Trenches.CELL * 0.5 - TrenchView.BOARDS) and lid(p.x, p.z) > p.y


## The ground, and over a trench the height of its lip.
func lid(x: float, z: float) -> float:
	var dug := trenches()
	if dug != null and (dug.has(dug.tile(x, z)) or dug.out_of(x, z) < Trenches.CUT_OUT):
		return Terrain.land(_noise, x, z, _flat)
	return ground_height(x, z)


## The point on the ground under the mouse, in grid units (not rounded).
func screen_to_grid(screen: Vector2) -> Vector2:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return Vector2(-1, -1)
	var p := _met(from, dir)
	return Vector2(p.x / CELL + (cols - 1) / 2.0, p.z / CELL + (rows - 1) / 2.0)


## Just over his head on the screen: lower when he's down behind something, and
## the same small gap however far out the camera is.
func unit_screen_pos(u: Dictionary) -> Vector2:
	var v: Dictionary = _units[u.t.uid]
	var f := fighter(u)
	var tall := UNIT_HEIGHT * (f.tall() if f != null else (MissionView.ProjectorRig.TALL if v.rig is MissionView.ProjectorRig else (CityView.TankRig.TALL if v.rig is CityView.TankRig else 1.0)))
	if int(v.get("tag_at", -1)) != Engine.get_process_frames():
		v["tag_at"] = Engine.get_process_frames()
		v["tag_h"] = lerpf(float(v.get("tag_h", tall)), tall, 1.0 - exp(-10.0 * get_process_delta_time()))
	tall = v.tag_h
	if aim.picking():
		return camera.unproject_position(v.node.global_position + Vector3(0, tall + 0.12, 0))
	return camera.unproject_position(v.node.global_position + Vector3(0, tall + 0.18, 0)) - Vector2(0, 11)


# ================================================================ units

func update_unit(u: Dictionary, selected: bool) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return
	if v.ring is UnitRing:         # (the neighbour's is only for show)
		var dug := trenches()
		var big := 1.25 if selected else 1.0
		if dug != null and dug.has(u.cell):
			big = 0.8                  # (a trench is no wider: Fighter.RING)
		v.ring.paint(UITheme.GOLD if selected else v.team, 1.0 if selected else 0.8, big)
	if v.rig is DroidekaRig and int(v.get("shots", 0)) <= 0:
		_set_bubble(u, float(u.get("bubble", 0)) / maxf(1.0, float(u.get("bubble_max", 1))))
	# Badly hurt, he limps.
	if v.rig is TrooperRig:
		(v.rig as TrooperRig).hurt = u.hp > 0 and u.hp * 3 <= int(u.max_hp) and int(u.max_hp) > 1
	# The foes may have moved: he turns to them, or takes his cover another way.
	if v.has("fighter") and u.hp > 0:
		(v.fighter as Fighter).settle()


## A droideka's shield as strong as it is now (thinner as it is shot down).
func _set_bubble(u: Dictionary, share: float) -> void:
	var rig := _units[u.t.uid].rig as DroidekaRig
	rig.set_shield(0.0 if share <= 0.0 or int(u.hp) <= 0 or int(u.get("stunned", 0)) > 0 else lerpf(0.45, 1.0, share))


## Somebody has cut its power: the bubble gives out.
func shield_cut(u: Dictionary) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return
	_set_bubble(u, 0.0)
	fx.crackle(hit_place(u), 12)
	Sfx.play_at("shield_down", v.node, 0.0, 0.03)
	call_out(u, "Shield off")


## A droid's call for help (DroidRadio): it goes down with the handset
## ("start"), goes on ("still"), gets through, is cut off ("cut"), or somebody
## is in its radio for good ("jam", "off"). Returns how long to watch it.
func radio(u: Dictionary, what: String) -> float:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty() or not v.rig is RadioRig or v.get("fallen", false):
		return 0.0
	var rig := v.rig as RadioRig
	var f := v.get("fighter") as Fighter
	match what:
		"start", "still":
			if eyes != null:
				eyes.reveal(u)
			if what == "still":
				_look_in(cell_pos(u.cell), 12.0, 2.1)
			elif f != null and f.idle() and aim.watch(u, 3.1):
				_follow = {}
				_cam_target = Vector3(clampf(v.node.position.x, -_pan.x, _pan.x), 0.0, clampf(v.node.position.z, -_pan.y, _pan.y))
			else:
				_look_in(cell_pos(u.cell), 10.0, 2.9)
			after(0.15 if what == "start" else 0.0, func():
				rig.call_up(true)
				if f != null:
					f.settle()
				Sfx.play_at("radio_droid", v.node, 0.0, 0.03)
				grunt(u, "panic" if what == "start" else "chat", 0.0, 0.35))
			return 3.4 if what == "start" else 2.3
		"through":
			_look_in(cell_pos(u.cell), 12.0, 2.3)
			Sfx.play_at("droid_radio_answer", v.node, 2.0)
			grunt(u, "order", 0.0, 0.7)
			after(1.5, func():
				rig.call_up(false)
				if f != null:
					f.settle())
			return 2.5
	rig.call_cut(what in ["jam", "off"])
	fx.crackle(rig.pack.top(), 6, 0.35)
	Sfx.play_at("droid_radio_cut", v.node, 0.0)
	if what != "off":
		grunt(u, "panic", 0.0, 0.5)
	if f != null:
		f.settle()
	return 0.9


## The camera goes in on a place for a while, low enough to see who is there,
## and back out to how you had it.
func _look_in(p: Vector3, near: float, seconds: float) -> void:
	if landing() or aim.active():
		return
	var dist := _cam_dist if _was.is_empty() else float(_was.dist)
	var steep := _cam_pitch
	var low := 31.0
	for deg in [31.0, 42.0, 54.0]:
		low = deg
		var a := deg_to_rad(deg)
		if aim.clear_to(p + Vector3(sin(_cam_yaw) * cos(a), sin(a), cos(_cam_yaw) * cos(a)) * near, p + Vector3(0, 1.2, 0)):
			break
	look_at_place(p, near, low)
	after(seconds, func(): look_from(dist, steep))


## Who moves this unit's figure, or null for a turret.
func fighter(u: Dictionary) -> Fighter:
	return _units.get(u.t.uid, {}).get("fighter")


## Walk a unit along a path of cells, starting after `delay`. Returns how
## long the walk takes (not counting the delay). dash: he sprints.
## going_on: he is only passing the last of them (a reaction shot comes).
func move_unit(u: Dictionary, path: Array, delay := 0.0, dash := false, going_on := false) -> float:
	var f := fighter(u)
	if f != null and prism != null:
		f.lets_by = prism.lets_in(path, delay)
	return f.move(path, delay, dash, going_on) if f != null else 0.0


## A droid's walk where your men don't see all of it: seen[i] says whether it
## shows on path[i]. It starts one tile before it comes out and goes on for one
## more once it is out of sight; the rest it just is there. The camera gets to
## it before it steps out.
func walk_in_dark(u: Dictionary, path: Array, seen: Array, delay := 0.0, dash := false, going_on := false) -> float:
	var v: Dictionary = _units.get(u.t.uid, {})
	var f := fighter(u)
	if v.is_empty() or f == null:
		return 0.0
	var out: bool = (v.node as Node3D).visible
	var first := seen.find(true)
	if first < 0 and not out:
		f.put(path[-1])
		return 0.0
	var a := 0 if out else maxi(0, first - 1)
	var z := path.size() - 1
	while z > a and not seen[z] and not seen[z - 1]:
		z -= 1
	var wait := 0.0
	if not out:
		if a > 0:
			f.put(path[a - 1])
		wait = clampf(Vector2(cell_pos(path[a]).x - _cam_target.x, cell_pos(path[a]).z - _cam_target.z).length() * 0.07, 0.0, 0.7)
		after(delay, func(): follow(u))
	var t := f.move(path.slice(a, z + 1), delay + wait, dash, going_on or z < path.size() - 1)
	if z < path.size() - 1:
		var end: Vector2i = path[-1]
		after(delay + wait + t + SightView.HOLD, func(): if u.hp > 0 and u.cell == end: f.put(end))
	return wait + t


## One of yours spots somebody on his way: he says so.
func contact(u: Dictionary, word: String, delay := 0.0) -> void:
	call_out(u, word, delay)
	grunt(u, "spot", 2.0, delay)
	after(delay, func(): Sfx.play("contact"))


## ... and once he is there the camera takes them both in.
func takes_in(u: Dictionary, who: Array, delay := 0.0) -> float:
	after(delay, func():
		var near: Dictionary = who[0]
		for w in who:
			if Vector2(w.cell).distance_to(Vector2(u.cell)) < Vector2(near.cell).distance_to(Vector2(u.cell)):
				near = w
		var a := cell_pos(u.cell)
		var b := cell_pos(near.cell)
		var mid := a.lerp(b, 0.5) + camera.global_transform.basis.x * _cam_dist * PANEL_SHIFT * 0.5
		var far := Vector2(mid.x - _cam_target.x, mid.z - _cam_target.z).length()
		if far > 4.0:
			_was = {}
			var from := _cam_target
			_tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(func(k: float):
				_cam_target = from.lerp(Vector3(mid.x, 0.0, mid.z), k)
				_update_camera(), 0.0, 1.0, 0.55))
	return 0.6


## Lightning over the field, now.
func lightning() -> void:
	if _air != null and is_instance_valid(_air):
		_air.strike()


## How bright the lightning is now (0 to 1).
func flash() -> float:
	return _air.flash if _air != null and is_instance_valid(_air) else 0.0


## What your men heard on the droids' turn, on the ground.
func hear_noises() -> void:
	if eyes != null:
		eyes.hear()


func face(u: Dictionary, target_cell: Vector2i) -> void:
	var v: Dictionary = _units[u.t.uid]
	var dir: Vector3 = cell_pos(target_cell) - v.node.position
	var f := fighter(u)
	if f != null:
		f.face(atan2(dir.x, dir.z))
	elif v.rig is CityView.TankRig:
		(v.rig as CityView.TankRig).aim_at(cell_pos(target_cell))
	else:
		v.node.rotation.y = atan2(dir.x, dir.z)


## Is he drawn, where anybody can look at him?
func shows(u: Dictionary) -> bool:
	var v: Dictionary = _units.get(u.t.uid, {})
	return not v.is_empty() and is_instance_valid(v.node) and (v.node as Node3D).visible


## How many of that side have their eyes on the enemy just now (0 to 1).
func share_on_foes(side: String) -> float:
	var all := 0
	var on := 0
	for v: Dictionary in _units.values():
		var f := v.get("fighter") as Fighter
		if f == null or f.done or f.gaze == null or f.u.side != side:
			continue
		all += 1
		if f.gaze.kind in [Gaze.FOE, Gaze.STIR]:
			on += 1
	return float(on) / maxf(1.0, all)


## Something happens there: heads turn. `what`: a unit, or a place.
func stir(what: Variant, chance := 0.7, seconds := 2.0) -> void:
	var at: Vector3 = what if what is Vector3 else hit_place(what)
	for v: Dictionary in _units.values():
		var f := v.get("fighter") as Fighter
		if f == null or f.done or f.gaze == null or what is Dictionary and is_same(f.u, what) or f.u.get("idle", false):
			continue
		if what is Dictionary and f.u.side != what.side and not f._foes().any(func(o): return is_same(o, what)):
			continue
		var far := f.node.position.distance_to(at)
		if far < 26.0:
			f.gaze.stir(what, chance * (1.0 - far / 52.0), seconds)


## Where a unit is hit: the middle of his chest, lower when he is crouched.
## from: whoever fires at him (behind_lip).
func hit_place(u: Dictionary, from = null) -> Vector3:
	if u.has("at"):
		return u.at               # (a lamp: FieldLights)
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return cell_pos(u.cell) + Vector3(0, 1.2, 0)
	var f := fighter(u)
	if from != null and behind_lip(u, from):
		return v.node.position + Vector3(0, HEAD_UP, 0)
	return v.node.position + Vector3(0, (1.24 * f.tall() if f != null else 0.95) * (v.rig as Node3D).scale.y, 0)


## Is he down in a trench that `from` isn't in with him? Then all there is of
## him to fire at is his head and his shoulders, over the lip.
func behind_lip(u: Dictionary, from: Dictionary) -> bool:
	var dug := trenches()
	return dug != null and dug.has(u.cell) and not dug.joined(from.cell, u.cell)


const HEAD_UP := 1.5

## Where a unit's feet are when he fires at a foe (stepped out of his cover)...
func fire_place(u: Dictionary, target: Dictionary) -> Vector3:
	var f := fighter(u)
	return f.fire_spot(target).pos if f != null else _units[u.t.uid].node.position


## ...and when that foe's bolts reach him.
func stand_place(u: Dictionary, from: Dictionary) -> Vector3:
	var f := fighter(u)
	return shot_line(from, u).to if f != null else _units[u.t.uid].node.position


## Clear ground for a body `r` wide? (The rounding off of a path.) `who` is
## the one walking.
func free_at(p: Vector3, r: float, who: Dictionary) -> bool:
	var c := Vector2i(roundi(p.x / CELL + (cols - 1) / 2.0), roundi(p.z / CELL + (rows - 1) / 2.0))
	if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows or int(_grid[c.x][c.y]) != 0 or _prop_cells.has(c) or (rules != null and rules.cover_at(c) > 0):
		return false
	p.y = ground_height(p.x, p.z)
	if solid != null and solid.touches(p, r, 0.3) or _off(p, _wrecks(p)) < 0.0:
		return false
	# And not over the edge of a platform.
	if rules != null and not rules.decks.is_empty():
		var here := cell_pos(c)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if (p.x - here.x) * d.x + (p.z - here.z) * d.y > CELL * 0.5 - r and not rules.can_step(c, c + d):
				return false
	for uid in _units:
		var v: Dictionary = _units[uid]
		if uid == who.t.uid or v.get("fallen", false) or not is_instance_valid(v.node):
			continue
		if Vector2(p.x - v.node.position.x, p.z - v.node.position.z).length() < 0.35 + r:
			return false
	return true


## Everything on the field a man can't walk or shoot through, as it is drawn.
func _lay_solid() -> void:
	solid = Solid.new()
	add_child(solid)
	solid.field = AABB(Vector3(-cols * CELL * 0.5, -10, -rows * CELL * 0.5), Vector3(cols * CELL, 40, rows * CELL)).grow(0.5)
	# A door's leaves come and go (set_doors): each on its own.
	for d in _field_doors:
		solid.add(d.left)
		solid.add(d.right)
	for d in _deck.get("doors", []):
		solid.add(d.top)
		solid.add(d.bottom)
	for n in _scenery.get_children() + _props + (goals.solids() if goals != null else []):
		if is_instance_valid(n) and n is Node3D and not n.has_meta("ground"):
			# (nobody kneels in a box that stands by an armchair)
			solid.add(n, 0.2 if prism != null and n in _cover.values() else Solid.LOW)
	if _trench_view != null:
		solid.boxes(_trench_view.earth())
	solid.lay_floor([_scenery] + ([goals] if goals != null else []), _cover.values())


## Shade, drifts and rubble where things stand on the ground (GroundFeet).
func _lay_feet(gm: ShaderMaterial, rng: RandomNumberGenerator) -> void:
	var drawn := DisplayServer.get_name() != "headless"
	var feet := GroundFeet.new(solid, func(x: float, z: float) -> float: return Terrain.height(_noise, x, z, _flat), drawn)
	if drawn:
		gm.set_shader_parameter("feet", feet.texture)
	gm.set_shader_parameter("feet_wide", GroundFeet.WIDE if drawn else 0.0)
	MapLand.rubble(_scenery, _world, feet, rng, func(x: float, z: float) -> float:
		var h := Terrain.height(_noise, x, z, _flat)
		return h if absf(ground_height(x, z) - h) < 0.1 else NAN, _laid)


## How high the cover on a tile stands (metres).
func cover_top(c: Vector2i) -> float:
	if _compound_cells.has(c) and String(_compound_cells[c]) == "#":
		return _wall_h(_compound_cells, c)
	if not _deck.is_empty() and not _cover.has(c):
		return ShipDeck.CUT
	if prism != null and prism.cut_low(c):
		return 1.0
	return 1.1 if _cover.has(c) else 3.0


## How far it is from the middle of a tile to the face of the cover on the
## tile next to it (metres): a man goes that close to it. Rocks come in all
## widths and a wall has posts and buttresses, so it is felt for, at the
## height of his body.
func cover_gap(c: Vector2i, d: Vector2i) -> float:
	var key := [c, d]
	if _gaps.has(key):
		return _gaps[key]
	var at := cell_pos(c)
	var way := Vector3(d.x, 0, d.y)
	var side := Vector3(-d.y, 0, d.x)
	var gap := INF
	if prism != null and solid != null:
		# (among furniture there are open arms and thin legs that a ray goes by)
		gap = solid.reaches(at + Vector3(0, 0.76, 0), side.abs() * 0.8 + Vector3(0, 1.36, 0) + way.abs() * 0.02, way * CELL * 1.2) + 0.01
	else:
		for up in [0.5, 0.95, 1.4]:
			for k in [-0.25, 0.0, 0.25]:
				var a: Vector3 = at + side * k + Vector3(0, up, 0)
				var hit := solid.between(a, a + way * CELL * 1.2) if solid != null else {}
				if not hit.is_empty():
					gap = minf(gap, (hit.position as Vector3 - a).dot(way))
	_gaps[key] = clampf(gap, 0.3, CELL - 0.2) if gap < INF else 1.0
	return _gaps[key]


## The place nearest to `want` where a man fits between the things that stand
## about: on the way back to `mid` (the middle of his tile), or round it.
## stays: he stands there, and doesn't only run through.
func fit(mid: Vector3, want: Vector3, r := 0.2, stays := true) -> Vector3:
	if stays:
		want = _off_the_bank(want)
	if solid == null:
		return want
	var lie := _wrecks(mid)
	var feet := 0.3 if stays else 0.15
	for k in 7:
		var p := want.lerp(mid, k / 6.0)
		p.y = footing(p.x, p.z)
		if not solid.touches(p, r) and _off(p, lie, feet) > 0.0:
			return p
	for far in [0.2, 0.35, 0.5]:
		var best := want
		var way := INF
		for k in 8:
			var p := mid + Vector3(cos(k * PI / 4), 0, sin(k * PI / 4)) * float(far)
			p.y = footing(p.x, p.z)
			if p.distance_to(want) < way and not solid.touches(p, r) and _off(p, lie, feet) > 0.0:
				way = p.distance_to(want)
				best = p
		if way < INF:
			return best
	if lie.is_empty():
		return want
	# (no room beside those who lie there: as far from them as it goes)
	var out := want
	var top := -INF
	for k in 49:
		var p: Vector3 = want if k == 48 else mid + Vector3(cos(k * PI / 8), 0, sin(k * PI / 8)) * float([0.2, 0.42, 0.6][k / 16])
		p.y = footing(p.x, p.z)
		var off := _off(p, lie, feet) - p.distance_to(want) * 0.1
		if off > top and not solid.touches(p, r):
			top = off
			out = p
	return out


## The droids that lie about near that place on the landing: [from, to, how thick]
## for each part of them.
func _wrecks(at: Vector3) -> Array:
	var out := []
	for v: Dictionary in (_units.values() if prism != null else []):
		if not v.get("fallen", false) or not is_instance_valid(v.node) or not v.rig is DroidRig or (v.node as Node3D).position.distance_squared_to(at) > 9.0:
			continue
		var rag = v.get("rag")
		var bits = v.get("wreck")
		if is_instance_valid(rag):
			out.append_array((rag as Ragdoll).lines())
		elif is_instance_valid(bits) and (bits as DroidWreck).body() != null:
			var p := (bits as DroidWreck).body().global_position
			out.append([p, p, 0.2])
	return out


## How far a man who stands there is off all of them (under 0: he has a foot on
## one). feet: how far his feet are out from where he stands.
func _off(p: Vector3, lie: Array, feet := 0.15) -> float:
	var off := INF
	for e: Array in lie:
		if minf(e[0].y, e[1].y) < p.y + 1.0:
			var at := Vector2(p.x, p.z)
			off = minf(off, Geometry2D.get_closest_point_to_segment(at, Vector2(e[0].x, e[0].z), Vector2(e[1].x, e[1].z)).distance_to(at) - float(e[2]) - feet)
	return off


## Where a bank is too steep for him to have a foot on it and one beside it
## (Underfoot.MOST_UP), a leveller place on his tile, as near as can be and
## rather up than down.
func _off_the_bank(p: Vector3) -> Vector3:
	var dug := trenches()
	if dug == null or dug.has(dug.tile(p.x, p.z)):
		return p
	var best := p
	var least := _tilt(p)
	if least < Underfoot.MOST_UP:
		return p
	for far: float in [0.25, 0.5]:
		for k in 8:
			var q := p + Vector3(cos(k * PI / 4), 0, sin(k * PI / 4)) * far
			var t := _tilt(q) + maxf(0.0, p.y - footing(q.x, q.z)) * 0.4
			if t < least and dug.tile(q.x, q.z) == dug.tile(p.x, p.z):
				least = t
				best = q
		if least < Underfoot.MOST_UP * 0.8:
			break
	best.y = footing(best.x, best.z)
	return best


## The most the ground goes up or down from there to where his feet may be.
func _tilt(p: Vector3) -> float:
	var h := ground_height(p.x, p.z)
	var out := 0.0
	for k in 8:
		var way := Vector2.from_angle(k * PI / 4)
		out = maxf(out, absf(ground_height(p.x + way.x * 0.22, p.z + way.y * 0.22) - h))
		out = maxf(out, absf(ground_height(p.x + way.x * 0.4, p.z + way.y * 0.4) - h) * 0.75)
	return out


## Can this man stand here for a moment: in nothing solid, on nobody's toes?
func has_room(p: Vector3, who: Dictionary) -> bool:
	if solid != null and solid.touches(p, 0.17) or _off(p, _wrecks(p)) < 0.0:
		return false
	for uid in _units:
		var v: Dictionary = _units[uid]
		if uid != who.t.uid and not v.get("fallen", false) and is_instance_valid(v.node) and v.node.visible \
				and Vector2(p.x - v.node.position.x, p.z - v.node.position.z).length() < 0.5:
			return false
	return true


## The way a shot between these two goes, as they stand on the field and not
## on the grid: {from: the shooter's feet, to: his foe's, up: how high on him it
## lands, clear}. Whoever stands badly for it shifts a little, or leans out
## further, until nothing solid is in between.
func shot_line(u: Dictionary, target: Dictionary) -> Dictionary:
	var f := fighter(u)
	var tf := fighter(target)
	var a: Array = f.fire_spots(target) if f != null else [_units[u.t.uid].node.position]
	if target.has("at"):
		return {"from": a[0], "to": target.at, "up": 0.0, "clear": true}
	var b: Array = tf.hit_spots(u) if tf != null else [_units[target.t.uid].node.position]
	var low := behind_lip(target, u)
	var high: float = HEAD_UP if low else 1.24 * (tf.tall() if tf != null else 0.95 / 1.24)
	var held: Array = f.guns_up() if f != null else [GUN_UP]
	var out := {"from": a[0], "to": b[0], "up": high, "clear": false}
	if solid == null:
		return out
	if _units[target.t.uid].rig is MissionView.ProjectorRig:
		return out.merged({"clear": true}, true)      # (it is a solid thing itself)
	var still: Vector3 = _units[target.t.uid].node.position
	for gun: float in held:
		for sum in a.size() + b.size() - 1:
			for j in mini(sum + 1, b.size()):
				var i: int = sum - j
				if i >= a.size():
					continue
				# Out from behind it he stands up; down behind it, his head shows.
				for up in ([high, HEAD_UP + 0.14] if low else ([1.24] if still.distance_to(b[j]) > 0.12 else ([high] if high > 1.0 else [high, 1.02]))):
					if solid.between(a[i] + Vector3(0, gun, 0), b[j] + Vector3(0, up, 0)).is_empty():
						return {"from": a[i], "to": b[j], "up": up, "clear": true}
	return out


const GUN_UP := 1.42       # how high a rifle is held to fire


## An overwatch shot: u fires at somebody on the run, on the tile where he is by
## the rules now. Told now, because by the time there is anything to see the
## rules have him at the end of his way, and the shot would go by that. It holds
## for every question about a shot of his at him, until it is called with {}.
## {mark: him, there; cell; from: where u's feet are when he fires; to, up, clear;
## through: he is at a full run there}
var _caught := {}

func catches(u: Dictionary, target: Dictionary, through := false) -> Dictionary:
	_caught = {}
	if u.is_empty():
		return _caught
	var f := fighter(u)
	var tf := fighter(target)
	var to := fit(cell_pos(target.cell), cell_pos(target.cell))
	to.y = ground_height(to.x, to.z)
	var high := HEAD_UP if behind_lip(target, u) else (1.24 if tf != null else 0.95)
	var mark := {"t": target.t, "cell": target.cell, "at": to + Vector3(0, high * (_units[target.t.uid].rig as Node3D).scale.y, 0)}
	var spots: Array = f.fire_spots(mark) if f != null else [_units[u.t.uid].node.position]
	var out := {"u": u, "who": target, "mark": mark, "cell": target.cell, "from": spots[0], "to": to, "up": high, "clear": solid == null, "through": through}
	if solid != null:
		# With room for the gun beside his chin, if there is such a place.
		for wide in [true, false]:
			for gun: float in (f.guns_up() if f != null else [GUN_UP]):
				for up in [high, high + 0.26]:
					for p: Vector3 in spots:
						if not out.clear and _way_free(p, gun, to + Vector3(0, up, 0), wide):
							out.merge({"from": p, "up": up, "clear": true}, true)
	_caught = out
	return out


func _way_free(feet: Vector3, gun: float, to: Vector3, wide: bool) -> bool:
	var from := feet + Vector3(0, gun, 0)
	var right := (to - from).cross(Vector3.UP).normalized() * 0.2
	if gun == Fighter.HIP:
		from += right * 1.4             # a Z-6 is at his right hip, not before his eyes
	if not solid.between(from, to).is_empty():
		return false
	return not wide or solid.between(from + Vector3(0, -0.2, 0) + right, to).is_empty() and solid.between(from + Vector3(0, -0.2, 0) - right, to).is_empty()


func _caught_by(u: Dictionary, target: Dictionary) -> Dictionary:
	return _caught if not _caught.is_empty() and is_same(_caught.u, u) and is_same(_caught.who, target) else {}


## How long after shoot() the last bolt gets there (and the number shows).
## `delay` as given to shoot().
func shot_lands(u: Dictionary, target: Dictionary, delay := 0.0) -> float:
	return delay + _shot_plan(u, target).land


## The beats of a shot: {lead: until he has his man in his sights, n bolts,
## gap between them, fly: their time in the air, land}
func _shot_plan(u: Dictionary, target: Dictionary, stun := false) -> Dictionary:
	var v: Dictionary = _units[u.t.uid]
	var f := fighter(u)
	var weapon := String(u.get("weapon", "rifle"))
	var caught := _caught_by(u, target)
	var out := {"lead": 0.35, "n": 3, "gap": 0.105, "caught": caught}
	if f != null:
		out.lead = (f.aim_time(target) if caught.is_empty() else f.aim_time(caught.mark, caught.from, true)) + 0.1
	if stun or weapon == "sniper":
		out.n = 1
		out.lead += 0.18            # he takes his time over the one
	elif v.rig is TrooperRig and Guns.LIST.has((v.rig as TrooperRig).gun):
		var burst: Dictionary = (Guns.LIST[(v.rig as TrooperRig).gun].burst as Dictionary).merged(v.get("burst", {}), true)
		out.n = int(burst.n)
		out.gap = float(burst.gap)
		out.lead = float(burst.get("lead", out.lead)) + float(burst.get("wait", 0.0))      # (a Z-6 has to wind up)
		out.winds = float(burst.get("wait", 0.0)) > 0.0
	elif v.rig is CityView.TankRig:
		out.n = 2
		out.gap = 0.24
		out.lead = 0.6
	elif v.rig is TurretRig:
		out.n = 4
		out.gap = 0.09
	elif v.rig is DroidRig and (v.rig as DroidRig).kind in ["b2", "droideka"]:
		out.n = 4
		out.gap = 0.12
	elif u.side == Game.CIS:
		out.gap = 0.14
	out.boot = close.boot_time(u, target) if close.boots(u, target) and not stun else 0.0
	if out.boot > 0.0:               # (his rifle has to come up again)
		out.lead = out.boot + maxf(f.raise_time() + 0.1, WIND if out.get("winds", false) else 0.0)
	var line := shot_line(u, target) if caught.is_empty() else caught
	out.up = line.up
	out.fly = clampf((line.from as Vector3).distance_to(line.to) / BOLT_SPEED, 0.03, 0.4)
	out.land = out.lead + out.gap * (out.n - 1) + out.fly
	return out


const BOLT_SPEED := 62.0


## How far into the sound of a Z-6 winding up its first bolt comes: it is at its
## loudest there. Is he up sooner, it starts that much later in it.
const WIND := 0.95


## His gun is heard: `i` is which bolt of the burst it is (-1: the only one).
## The Z-6's sound is a whole burst, so its first bolt has it for all of them.
func gun_heard(u: Dictionary, i: int, stun := false, volume_db := 0.0, jitter := 0.08, most := 3.0) -> void:
	var v: Dictionary = _units[u.t.uid]
	var gun := gun_sound(u, stun)
	var made: Dictionary = Guns.LIST.get((v.rig as TrooperRig).gun, {}) if v.rig is TrooperRig and not stun else {}
	if made.has("one") and i != 0:
		if i > 0:
			return
		gun[0] = made.one
	Sfx.play_at(gun[0], v.node, float(gun[1]) + volume_db, jitter, float(gun[2]) if gun.size() > 2 else 1.0, 0.0, most)


## What his gun sounds like: [sound, dB], and its pitch if that isn't the file's own.
func gun_sound(u: Dictionary, stun := false) -> Array:
	var rig: Variant = _units.get(u.t.uid, {}).get("rig")
	if stun:
		return ["stun_shot", 0.0]
	if rig is CityView.TankRig:
		return ["tank_cannon", 0.0]
	if rig is TurretRig:
		return ["turret_shot", 0.0]
	if rig is DroidekaRig:
		return ["blaster_droideka", 0.0]
	if rig is DroidRig and (rig as DroidRig).kind == "b2":
		return ["blaster_b2", 0.0]
	if String(u.get("weapon", "")) == "sniper":
		return ["blaster_sniper" if u.side == Game.CIS else "sniper_rifle", 0.0]
	if rig is TrooperRig and Guns.LIST.has((rig as TrooperRig).gun):
		return (Guns.LIST[(rig as TrooperRig).gun].sound as Array).duplicate()
	# (A droid's E-5, a clone's rifle.)
	return ["blaster_light", 0.0] if u.side == Game.CIS else ["blaster_clone", 2.0]


## Step out, aim, fire a burst, after `delay`. Returns how long it takes (from
## the delay). crit: the number flies bigger, in orange. stun: a blue stun round.
## soaked: what a droideka's shield took off it.
func shoot(u: Dictionary, target: Dictionary, hit: bool, dmg: int, killed: bool, crit := false, delay := 0.0, stun := false, soaked := 0) -> float:
	if lull != null:
		lull.stop()
	var v: Dictionary = _units[u.t.uid]
	var tv: Dictionary = _units[target.t.uid]
	var bolt_col := Color("ff3b3b") if u.side == Game.CIS else Color("4fc3ff")
	if stun:
		bolt_col = Color("b8f0ff")
	var f := fighter(u)
	var tf := fighter(target)
	var plan := _shot_plan(u, target, stun)
	var low := behind_lip(target, u)
	# The bubble is up until this shot is over, whatever the rules say by now.
	var bubble: DroidekaRig = tv.rig as DroidekaRig if soaked > 0 else null
	var left := float(target.get("bubble", 0)) / maxf(1.0, float(target.get("bubble_max", 1)))
	if tv.rig is DroidekaRig:
		tv.shots = int(tv.get("shots", 0)) + 1
	# His shots still to come: he keeps his gun up until the last of them.
	v.volley = int(v.get("volley", 0)) + 1
	# One of two droids at the same time, with a pistol each (at_once).
	var pair: Dictionary = v.get("pair", {}) if (v.get("pair", {}) as Dictionary).has(target.t.uid) and plan.boot == 0.0 and not stun else {}
	var tw := _tw()
	if delay > 0.0:
		tw.tween_interval(delay)
	if plan.boot > 0.0:
		tw.tween_callback(func(): close.boot(u, target))
		tw.tween_interval(plan.boot)
	tw.tween_callback(func():
		if is_instance_valid(v.rig) and v.rig is TrooperRig and (v.rig as TrooperRig).hold != null:
			(v.rig as TrooperRig).hold.split(pair.get("left"), pair.get("right"))
		var caught: Dictionary = plan.caught
		if f != null and not caught.is_empty():
			f.aim(target, caught.from, caught.mark)
		elif f != null:
			f.aim(pair.mid if not pair.is_empty() else target)
		else:
			face(u, caught.get("cell", target.cell))
			v.rig.state = TrooperRig.AIM
		if tf != null and caught.is_empty():
			tf.lean_out(u)
		stir(u, 0.5, 1.6))
	var z6: bool = not stun and v.rig is TrooperRig and (v.rig as TrooperRig).gun == "z6"
	if z6 and plan.get("winds", false):
		var wind := minf(WIND, plan.lead - plan.boot)
		tw.tween_interval(plan.lead - plan.boot - wind)
		tw.tween_callback(func():
			if is_instance_valid(v.rig):
				(v.rig as TrooperRig).wind_up(wind + 0.15)
				Sfx.play_at("z6_spin", v.node, 0.0, 0.02, 1.0, WIND - wind))
		tw.tween_interval(wind)
	else:
		tw.tween_interval(plan.lead - plan.boot)
	for i in plan.n:
		tw.tween_callback(func():
			if not is_instance_valid(v.rig) or not is_instance_valid(tv.node):
				return
			if not pair.is_empty():
				(v.rig as TrooperRig)._shots = int(pair[target.t.uid])
			v.rig.recoil()
			gun_heard(u, i, stun)
			var from: Vector3 = v.rig.muzzle() if v.rig.has_method("muzzle") else v.node.position + Vector3(0, 1.0, 0)
			# A hit is the last bolt of the burst; the others may go wide.
			var to: Vector3 = tv.node.position + Vector3(0, plan.up * (tv.rig as Node3D).scale.y, 0)
			var runs: bool = tf != null and not (plan.caught as Dictionary).is_empty()
			var ahead := tf.going() * from.distance_to(to) / BattleFx.SPEED if runs else Vector3.ZERO
			to += ahead
			var ends := "armour" if target.t.get("droid", false) or target.get("turret", false) else "body"
			if hit and (i == plan.n - 1 or randf() < (0.6 if plan.n < 6 else 0.4)):
				to += Vector3(randf_range(-0.14, 0.14), randf_range(-0.2, 0.2) if not low else randf_range(0.0, 0.1), randf_range(-0.14, 0.14))
				if bubble != null:
					to = bubble.skin(from, to)
					ends = "shield"
					after(from.distance_to(to) / BattleFx.SPEED, func():
						if is_instance_valid(bubble):
							bubble.shield_hit(to))
				elif tv.rig is CityView.TankRig and solid != null:
					# (Its middle is two metres inside it: the bolt bursts on the hull.)
					var skin := solid.between(from, to)
					if not skin.is_empty() and (tv.rig as CityView.TankRig).box().grow(0.8).has_point(skin.position):
						to = skin.position
			else:
				var miss := _miss_place(u, target, from, runs, ahead)
				to = miss[0]
				ends = miss[1]
				after(from.distance_to(tv.node.position) / BattleFx.SPEED, func():
					if is_instance_valid(tv.node):
						Sfx.play_at("bolt_past", tv.node))
				# (Or a shield they are both under.)
				if goals != null and goals.stops(from, to):
					to = goals.skin(from, to)
					ends = "shield"
					after(from.distance_to(to) / BattleFx.SPEED, goals.shield_hit.bind(to))
				# On its way past, it may meet the bubble of another droideka.
				for o in _units.values():
					var ball := o.rig as DroidekaRig if is_instance_valid(o.rig) else null
					if ball == null or o == v or o == tv or not ball.shield_up():
						continue
					var p := ball.skin(from, to)
					if p.distance_to(to) > 0.01:
						to = p
						ends = "shield"
						after(from.distance_to(p) / BattleFx.SPEED, func():
							if is_instance_valid(ball):
								ball.shield_hit(p))
			if runs and i < plan.n - 1 and solid != null:
				# (He was not past the corner yet: it goes into the rock.)
				var edge := solid.between(from, to)
				if not edge.is_empty():
					to = edge.position
					ends = "cover"
			var way := (to - from).normalized()
			var big := 1.35 if String(u.get("weapon", "")) == "sniper" or v.rig is TurretRig else 1.0
			if v.rig is TrooperRig and Guns.LIST.has((v.rig as TrooperRig).gun):
				big = float(Guns.LIST[(v.rig as TrooperRig).gun].burst.get("big", 1.0))
			if v.rig is CityView.TankRig:
				var red: bool = u.side != Game.REPUBLIC
				HeavyBolt.muzzle(fx, from, way, red, 0.4)
				HeavyBolt.shot(fx, from, to, red, ends, 0.36)
				return
			fx.muzzle(from, way, bolt_col, big)
			fx.bolt(from, to, bolt_col, ends, big))
		if i < plan.n - 1:
			tw.tween_interval(plan.gap)
	if z6:
		tw.tween_callback(func():
			if is_instance_valid(v.rig) and int(v.volley) <= 1:
				Sfx.play_at("z6_stop", v.node, 0.0, 0.03)
				# (Its barrels steam.)
				for k in 4:
					after(0.1 + k * 0.17, func():
						if is_instance_valid(v.rig):
							fx.puff(v.rig.muzzle(), 1, Color(0.8, 0.82, 0.85, 0.35), 0.28, 0.25, 0.9)))
	tw.tween_interval(plan.fly)
	tw.tween_callback(func():
		var txt := ("Stunned" if hit else "Miss") if stun else ("-%d" % dmg if hit else "Miss")
		if crit and hit:
			txt = "CRIT -%d" % dmg
		if bubble != null:
			_float_text(tv.node.position + Vector3(0, 2.5 if dmg > 0 else 1.9, 0), "Shield -%d" % soaked if left > 0.0 else "Shield down", Color("8fd8ff"))
			if left <= 0.0:
				Sfx.play_at("shield_down", tv.node, 0.0, 0.03)
				fx.crackle(hit_place(target), 8)
		if tv.rig is DroidekaRig:
			tv.shots = int(tv.shots) - 1
			_set_bubble(target, left)
		if hit:
			watch_lost(target)
		if hit and dmg <= 0 and not stun:
			return
		_float_text(tv.node.position + Vector3(0, 1.9, 0), txt, Color("ffb347") if crit and hit else (Color("ff8080") if hit else Color("dde6f2")), 1.35 if crit else 1.0)
		var push: Vector3 = (tv.node.position - v.node.position).normalized()
		if hit:
			if stun:
				Sfx.play_at("zap_stun", tv.node)
			if tf != null:
				tf.rock(push, 1.5 if crit else 1.0)
		if killed:
			# (Shot down on the run, it goes on falling the way it ran.)
			var ran := (tv.node as Node3D).global_transform.basis.z.normalized() * 2.2 if plan.caught.get("through", false) else Vector3.ZERO
			die(target, push * (3.4 if crit else 2.4) + ran + Vector3(0, 0.8, 0))
			if randf() < 0.35:
				grunt(u, "cheer", -3.0, 0.45)
		elif hit and not stun:
			flinch(target, v.node.position)
		elif hit:
			fx.crackle(hit_place(target), 7)
			grunt(target, "zap"))
	tw.tween_interval(0.4)
	tw.tween_callback(func():
		v.volley = int(v.volley) - 1
		if int(v.volley) > 0:
			return
		_rest(u)
		if f != null:
			f.fired())
	return plan.land + 0.75


## A man with two pistols takes two droids at the same time, if they stand
## some way apart but not on either side of him: the next shot at each of them
## comes out of its own gun. False if that won't do.
func at_once(u: Dictionary, a: Dictionary, b: Dictionary) -> bool:
	var v: Dictionary = _units[u.t.uid]
	v.erase("pair")
	if not (v.rig is TrooperRig) or (v.rig as TrooperRig).gun != "twin" or v.rig.hold == null or close.boots(u, a) or close.boots(u, b):
		return false
	var me: Vector3 = fire_place(u, a)
	var pa := hit_place(a)
	var pb := hit_place(b)
	var da := Vector3(pa.x - me.x, 0, pa.z - me.z).normalized()
	var db := Vector3(pb.x - me.x, 0, pb.z - me.z).normalized()
	var turn := da.signed_angle_to(db, Vector3.UP)
	if absf(turn) < deg_to_rad(9.0) or absf(turn) > deg_to_rad(115.0):
		return false
	# (Up is +Y and he faces the middle: what's further round is on his left.)
	var left := b if turn > 0.0 else a
	var right := a if turn > 0.0 else b
	var mid := me + (da + db).normalized() * 6.0
	mid.y = (pa.y + pb.y) * 0.5
	var near: Dictionary = a if me.distance_to(pa) < me.distance_to(pb) else b
	v.pair = {"left": hit_place(left), "right": hit_place(right), "mid": {"t": {"uid": -8000, "name": "Between"}, "cell": near.cell, "hp": 1, "side": a.side, "thing": true, "at": mid},
		left.t.uid: 1, right.t.uid: 0}
	return true


## A burst of his own for the next shots ({} = as his gun fires).
func burst(u: Dictionary, how: Dictionary) -> void:
	_units[u.t.uid].burst = how


## Where a bolt that misses goes: into his cover if he has any that way, or
## past him and into whatever stands or lies behind. [place, what is there
## (BattleFx.bolt)]
## runs: he is on his way past, and by the time it gets to him he is `ahead` further.
func _miss_place(u: Dictionary, target: Dictionary, from: Vector3, runs := false, ahead := Vector3.ZERO) -> Array:
	var at := hit_place(target, u) + ahead
	var way := (at - from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var f := fighter(target)
	if solid != null and behind_lip(target, u) and randf() < 0.6:
		# Into the bags or the earth before him.
		var short := solid.between(from, at + side * randf_range(-0.6, 0.6) - Vector3(0, randf_range(0.3, 0.55), 0))
		if not short.is_empty():
			return [short.position, "cover"]
	if not runs and f != null and f.stance.kind != Fighter.OPEN and randf() < 0.65:
		var d := Vector3(f.stance.dir.x, 0, f.stance.dir.y)
		if d.dot(-way) > 0.3:
			var c: Vector2i = target.cell + f.stance.dir
			var into := cell_pos(c) + side * randf_range(-0.35, 0.35) + Vector3(0, randf_range(0.4, 0.85) * minf(1.0, cover_top(c)), 0)
			var face := solid.between(from, into) if solid != null else {}
			return [face.position if not face.is_empty() else into - way * 0.4, "cover"]
	# Past his shoulder, or low at his feet; then on until it meets something.
	var ball := _units[target.t.uid].rig as DroidekaRig if _units.has(target.t.uid) else null
	var clear := 1.0 if ball != null and ball.shield_up() else 0.0      # (round its bubble, not through it)
	var wide := at + side * ((randf_range(0.42, 0.9) + clear) * (1.0 if randf() < 0.5 else -1.0)) + Vector3(0, randf_range(-0.9, 0.45), 0)
	var dir := (wide - from).normalized()
	var p := wide
	var ends := "air"
	for i in 60:
		p += dir * 0.4
		if p.y <= ground_height(p.x, p.z):
			p.y = ground_height(p.x, p.z)
			ends = "ground"
			break
	var wall := solid.between(from, p) if solid != null else {}
	return [wall.position, "cover"] if not wall.is_empty() else [p, ends]


## A clone hit and still standing flinches away from the shot (the melee pack's
## reactions), then goes back to what he was doing.
func flinch(target: Dictionary, from: Vector3) -> void:
	var tv: Dictionary = _units.get(target.t.uid, {})
	if tv.is_empty() or target.hp <= 0:
		return
	if not (tv.rig is TrooperRig):
		grunt(target, "hurt")          # (a droid has no flinch, but he does complain)
		return
	var node: Node3D = tv.node
	var local := node.global_transform.basis.inverse() * (from - node.global_position)
	var clip := "melee/react_gut"
	if absf(local.x) > absf(local.z) * 0.8:
		clip = "melee/react_left" if local.x > 0.0 else "melee/react_right"
	# (Down behind something he only rocks: the clips are for a man on his feet.)
	var f := fighter(target)
	if f != null and f.take():
		pass
	elif f == null or f.stance.kind == Fighter.OPEN or not f.target.is_empty():
		(tv.rig as TrooperRig).gesture(clip, 0.12)
	elif f != null:
		f.rock((node.global_position - from).normalized(), 1.4)
	grunt(target, "hurt")


## The fight is won: the clones still standing cheer, each in his own way and
## not all at once.
func cheer(units: Array) -> void:
	var clips := ["melee/battlecry", "melee/chest_thump", "gest/happy_hand", "gest/hard_nod", "melee/battlecry"]
	var i := randi() % clips.size()
	for u in units:
		if u.side != Game.REPUBLIC or u.hp <= 0 or u.get("turret", false):
			continue
		var v: Dictionary = _units.get(u.t.uid, {})
		if v.is_empty() or not (v.rig is TrooperRig):
			continue
		var rig: TrooperRig = v.rig
		var clip: String = clips[i % clips.size()]
		i += 1
		after(randf_range(0.0, 0.6), func():
			if is_instance_valid(rig):
				rig.state = TrooperRig.IDLE
				rig.gesture(clip, 0.25)
				grunt(u, "cheer"))


## The droids have won it: a few of those left standing gloat.
func gloat(units: Array) -> void:
	var left := units.filter(func(u): return u.side == Game.CIS and u.hp > 0 and _heard(u))
	left.shuffle()
	for i in mini(3, left.size()):
		grunt(left[i], "cheer", 0.0, 0.3 + 0.55 * i)


## Someone speaks up on the field, from where he stands: a clone grunts and a
## droid hums in its own metal voice.
## family: ready, go, heave, hurt, down, groan, relief, cheer (voice.gd);
## droids also have order, spot, panic, zap and chat. Asking for a noise his
## kind doesn't make is fine: nothing is heard.
func grunt(u: Dictionary, family: String, db := 0.0, delay := 0.0) -> void:
	if delay > 0.0:
		after(delay, func(): grunt(u, family, db))
		return
	if not _heard(u):
		return
	var who := Voice.of(u.t)
	var shift := Voice.offset(u.t)
	if u.side != Game.REPUBLIC and not u.t.get("droid", false):
		who = "clone3"          # (the enemy's living crews aren't clones: lower and rougher)
		shift = -2.5
	Voice.grunt(who, family, {"at": _units[u.t.uid].node, "db": db, "shift": shift})


## Is he on the field, where your men can see him? (A droid behind a shut
## door doesn't give itself away.)
func _heard(u: Dictionary) -> bool:
	var v: Dictionary = _units.get(u.t.uid, {})
	return not v.is_empty() and is_instance_valid(v.node) and (v.node as Node3D).visible


## Back to his resting stance: crouched over his rifle if he's on overwatch.
func _rest(u: Dictionary) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty() or u.hp <= 0:
		return
	if v.has("fighter"):
		(v.fighter as Fighter).stand_down()
	else:
		v.rig.state = TrooperRig.IDLE


## Is there room for a man here: on the field, on the floor, not in anything?
func open_ground(p: Vector3) -> bool:
	var c := Vector2i(roundi(p.x / CELL + (cols - 1) / 2.0), roundi(p.z / CELL + (rows - 1) / 2.0))
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and int(_grid[c.x][c.y]) == 0


const DRAG_PACE := 0.85         # metres a second, in a hurry
const DRAG_REACH := 1.06        # from the hips of the man on the ground to the heels of the one who has him under the arms (his shins clear of the helmet),
const DRAG_ASIDE := 0.18        # ... and so far to one side: the boot he has in front goes past the helmet
const DRAG_CLEAR := 0.15        # ... and so much further off while he turns one over who lies on his face
const DRAG_REACH_FEET := 1.2    # ... or by the boots
const DRAG_LIFT := 0.72         # how far his back is off the ground (radians),
const DRAG_LEGS := 0.46         # ... or his legs
const DRAG_SQUAT := 0.2         # how far he goes down in the knees to take hold (metres)
const DRAG_HEAVE := 1.7         # pulls a second
const DRAG_STEPS := 2.0         # how fast his feet go against the clip
const DRAG_STANCE := 0.5        # where in it (seconds) he stands while he takes hold: his feet side by side

## u takes hold of m and pulls him along `path` (tiles, from the one m lies on),
## walking backwards, and lets go one tile short of his own: under the arms, or
## by the boots if they are nearer to where he has to go. The man on the ground
## doesn't move before there are hands on him. Returns how long it takes.
func drag(u: Dictionary, m: Dictionary, path: Array) -> float:
	var f := fighter(u)
	var v: Dictionary = _units[u.t.uid]
	var mv: Dictionary = _units[m.t.uid]
	var pts := []
	for c in path:
		pts.append(cell_pos(c))
	pts[0] = (mv.node as Node3D).position
	at_rest(mv)
	if f == null or not f.clone or not (mv.rig is TrooperRig) or (mv.rig as TrooperRig).body == null:
		(mv.node as Node3D).position = pts[-2]
		return move_unit(u, path.slice(1), 0.0)
	var tr: TrooperRig = mv.rig
	var r: TrooperRig = v.rig
	var mn: Node3D = mv.node
	# Where the man's hips and head are is read off his bones, so it doesn't
	# matter how he fell.
	var flat := Vector3(1, 0, 1)
	var old = tr.body.limp                            # (dragged before: that is how he lies)
	var hips0: Vector3 = (tr.bone_pos("pelvis") if old == null else old.at) * flat
	var head0: Vector3 = tr.bone_pos("head") * flat - hips0
	var a0 := atan2(head0.x, head0.z) if old == null else float(old.head)     # which way his head lies
	hips0.y = ground_height(hips0.x, hips0.z)
	pts[0] = hips0
	var way := Curve3D.new()
	for p in pts:
		way.add_point(p)
	var stop := way.get_baked_length() - CELL         # (how far the man himself goes)
	var pull := stop / DRAG_PACE
	var ahead: Vector3 = (way.sample_baked(DRAG_REACH) - hips0) * flat
	var hold := _drag_end(hips0, a0, atan2(ahead.x, ahead.z))
	var feet: bool = hold.feet
	var side := PI if feet else 0.0                   # (from the way he is pulled to the way his head lies)
	var reach := DRAG_REACH_FEET if feet else DRAG_REACH
	var h1: float = hold.from                         # which way from his hips the other one stands
	var roll0 := tr.body.rolled(a0) if old == null else 0.0
	var over := absf(roll0) > 0.9                     # (on his face or his side: he is turned onto his back first)
	var clear := DRAG_CLEAR if over and not feet else 0.0
	# He goes round to that end of him and takes hold...
	var stands := func(at: Vector3, a: float, off := 0.0) -> Vector3:
		return at + Vector3(sin(a), 0, cos(a)) * (reach + off) + Vector3(cos(a), 0, -sin(a)) * (0.0 if feet else DRAG_ASIDE)
	var first: Vector3 = stands.call(hips0, h1, clear)
	first.y = ground_height(first.x, first.z)
	f.held = true
	var lead := maxf(0.45, f._shift(first, h1 + PI, 0.35 + 0.3 * ((v.node as Node3D).position - first).length(), false))
	f.stance = {"kind": Fighter.OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": first, "yaw": h1 + PI, "wall": false}
	f.eyes_on = hips0 + Vector3(0, 0.3, 0)
	var grip := 1.15 + (0.85 if over else 0.0)
	var sway0: float = 0.0 if old == null else float(old.sway)
	var trail0: float = 0.0 if old == null else float(old.get("trail", 0.0))
	var limp := {"at": hips0, "head": a0, "w": 0.0 if old == null else 1.0, "lift": 0.0, "slope": 0.0 if old == null else float(old.slope),
		"sway": sway0, "roll": roll0, "roll0": roll0, "legs": 0.0, "trail": trail0}
	var mine: BodyLayer = r.body
	var lay := func(at: Vector3, a: float):           # his hips there, his head that way
		var d := Vector3(sin(a), 0, cos(a)) * 0.6
		at.y = eased(at, d / 0.6)
		limp.at = at
		limp.head = a
		var tilt := clampf(atan2(ground_height(at.x + d.x, at.z + d.z) - ground_height(at.x - d.x, at.z - d.z), 1.2), -0.5, 0.5)
		limp.slope = lerpf(limp.slope, tilt, 1.0 - exp(-7.0 * get_process_delta_time()))
		f.eyes_on = at + Vector3(0, 0.3, 0)
	var holds := func(w: float, turned := 1.0):       # his hands on him; turned: 0 = still on what of him comes up as he is turned over
		var p: Array = tr.body.ankles() if feet else tr.body.pits()
		if p.size() < 2:
			return
		if turned < 1.0:
			var up := tr.body.grip(("L" if roll0 > 0.0 else "R") + ("_Calf" if feet else "_UpperArm"))
			var by := Vector3(cos(h1), 0, -sin(h1)) * 0.07
			p = [(up - by).lerp(p[0], turned), (up + by).lerp(p[1], turned)]
		mine.hands["l"] = [p[0], w, 0.0]
		mine.hands["r"] = [p[1], w, 0.0]
	var scrape := DragSound.new(mn)
	var in_line := minf(stop, 0.7 + 0.75 * absf(angle_difference(h1, atan2(ahead.x, ahead.z))))      # (in so many metres he has him in line behind him)
	var step := func(s: float):
		# He goes in heaves: a pull, and his feet catch up.
		var t := s / DRAG_PACE * DRAG_HEAVE * TAU
		scrape.slide(DRAG_PACE * (1.0 - 0.75 * cos(t)), get_process_delta_time())
		s = clampf(s - sin(t) * 0.75 * DRAG_PACE / (DRAG_HEAVE * TAU), 0.0, stop)
		var at: Vector3 = way.sample_baked(s)
		var dir: Vector3 = (way.sample_baked(s + reach) - at) * flat
		var k := smoothstep(0.0, in_line, s)
		var a := lerp_angle(h1, atan2(dir.x, dir.z), k)
		limp.sway = sin(t * 0.5)
		if feet:
			limp.legs = DRAG_LEGS - 0.04 * cos(t)
			limp.trail = maxf(trail0, smoothstep(0.0, 1.1, s))
		else:
			limp.lift = DRAG_LIFT - 0.05 * cos(t)
			limp.trail = trail0 * (1.0 - smoothstep(0.0, 1.1, s))
		lay.call(at, lerp_angle(a0, atan2(dir.x, dir.z) + side, k))
		holds.call(1.0)
		mn.position = limp.at
		var q: Vector3 = stands.call(at, a, clear * (1.0 - smoothstep(0.0, 0.5, s)))
		q.y = eased(q, Vector3(sin(a), 0, cos(a)))
		v.node.position = q
		f._yaw = a + PI
		v.node.rotation.y = f._yaw
		f.stance.pos = q
		f.stance.yaw = f._yaw
	var ring0: Vector3 = mn.position
	var up0 := (DRAG_LEGS - 0.04) if feet else (DRAG_LIFT - 0.05)
	var tw := _tw()
	tw.tween_interval(lead)
	tw.tween_callback(func():
		tr.body.laid_out(limp, 0.05)
		mine.look_down = 62.0
		r.gesture("rescue/drag_man", 0.35, 0.01, DRAG_STANCE, DRAG_STANCE + (grip + 0.5) * 0.01))
	tw.tween_method(func(k: float):
		var t := k * grip
		r.puts_away(clampf(t / 0.42, 0.0, 1.0))
		mine.lean_in = smoothstep(0.05, 0.4, t)
		mine.squat = DRAG_SQUAT * smoothstep(0.05, 0.4, t) * (1.0 - smoothstep(grip - 0.5, grip, t))
		var turned := clampf((t - 0.46) / 0.98, 0.0, 1.0) if over else 1.0
		if old == null:
			limp.w = turned if over else clampf((t - 0.42) / 0.62, 0.0, 1.0)      # (BodyLayer eases it)
			limp.roll = roll0 * (1.0 - TrooperRig.ease(limp.w))
		holds.call(smoothstep(0.1, 0.42, t), smoothstep(0.55, 1.0, turned))
		mn.position = ring0.lerp(hips0, TrooperRig.ease(limp.w))
		lay.call(hips0, a0)
		limp["legs" if feet else "lift"] = up0 * smoothstep(grip - 0.55, grip, t), 0.0, 1.0, grip)
	# ...they go...
	tw.tween_callback(func(): r.gesture("rescue/drag_man", 0.2, DRAG_STEPS, 0.0, pull * DRAG_STEPS))
	tw.tween_method(step, 0.0, stop, pull)
	var held := {}
	tw.tween_callback(func():
		scrape.stop()
		held.up = limp["legs" if feet else "lift"])
	# ...and he lets him down.
	tw.tween_method(func(k: float):
		limp["legs" if feet else "lift"] = float(held.up) * (1.0 - smoothstep(0.0, 0.8, k))
		limp.sway = lerpf(limp.sway, 0.3, k)
		mine.lean_in = 1.0 - smoothstep(0.6, 1.0, k)
		mine.squat = DRAG_SQUAT * smoothstep(0.0, 0.5, k) * (1.0 - smoothstep(0.6, 1.0, k))
		holds.call(1.0 - smoothstep(0.6, 1.0, k)), 0.0, 1.0, 0.45)
	tw.tween_callback(func():
		mine.hands.erase("l")
		mine.hands.erase("r")
		mine.look_down = BodyLayer.LOOK_PITCH
		mine.lean_in = 0.0
		mine.squat = 0.0
		f.eyes_on = null
		f._plan = v.node.position
		f.held = false
		r.end_gesture()
		f.settle())
	tw.tween_method(func(k: float): r.puts_away(k), 1.0, 0.0, 0.35)
	grunt(u, "heave", 0.0, lead + 0.2)
	grunt(m, "groan", 0.0, lead + 0.9)
	return lead + grip + pull + 0.8


## Which end of a man on the ground to take hold of: {feet, from: which way from
## his hips to stand}. `head`: the way his head lies, `to`: where he has to go. He
## is turned round as little as can be, and there has to be room to stand there.
func _drag_end(hips: Vector3, head: float, to: float) -> Dictionary:
	var best := {"feet": absf(angle_difference(head, to)) > PI * 0.5, "from": to}
	var least := INF
	for feet: bool in [false, true]:
		var end := head + (PI if feet else 0.0)
		for off: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
			var cost := absf(angle_difference(end + off, to)) + absf(off) * 1.3 + (0.35 if feet else 0.0)
			if cost < least and open_ground(hips + Vector3(sin(end + off), 0, cos(end + off)) * (DRAG_REACH_FEET if feet else DRAG_REACH)):
				least = cost
				best = {"feet": feet, "from": end + off}
	return best


## How high the ground is from `reach` behind him to `reach` ahead of him, all in
## all: a doorstep on the way is a slope to whoever is dragged over it. (The
## wall of a trench is not.)
func _even_height(at: Vector3, reach: Vector3) -> float:
	var mid := ground_height(at.x, at.z)
	var sum := 0.0
	for i in 9:
		var p := at + reach * (i / 4.0 - 1.0)
		var h := ground_height(p.x, p.z)
		sum += h if absf(h - mid) < 0.6 else mid
	return sum / 9.0


## A medkit: he goes down beside the man (or sees to himself), a hand on the
## wound. n: the health it gave him. Returns how long it takes.
func heal(target: Dictionary, u := {}, n := 3) -> float:
	var v: Dictionary = _units[target.t.uid]
	var t := 0.0
	var f := fighter(u) if not u.is_empty() else null
	if f != null and is_same(u, target):
		t = f.patch_self()
	elif f != null:
		t = f.patch(fighter(target))
		# The other holds still for it and looks at him.
		var tf := fighter(target)
		if tf != null and tf.target.is_empty():
			tf.mind(v_of(u).position + Vector3(0, 1.55, 0), t + 0.8, 40.0)
	after(maxf(0.0, t - 0.5), func(): Sfx.play_at("medkit", v.node))
	after(t, func():
		var at := hit_place(target)
		fx.glow_up(at, Color("7dffb0"))
		_float_text(v.node.position + Vector3(0, 2.2, 0), "+%d" % n, Color("6fd36f")))
	grunt(target, "relief", 0.0, t + 0.2)
	return t + 0.9


func v_of(u: Dictionary) -> Node3D:
	return _units[u.t.uid].node


## How a man on the ground lies: {hips: on the ground, head: which way it
## lies (radians), back: on his back}. {} if he has no skeleton to tell by.
func lies(u: Dictionary) -> Dictionary:
	at_rest(_units[u.t.uid])
	var tr := _units[u.t.uid].rig as TrooperRig
	if tr == null or not tr.is_animated():
		return {}
	var limp = tr.body.limp if tr.body != null else null
	if limp != null:
		return {"hips": limp.at, "head": float(limp.head), "back": true}
	var hips := tr.bone_pos("pelvis")
	var way := tr.bone_pos("head") - hips
	return {"hips": Vector3(hips.x, ground_height(hips.x, hips.z), hips.z), "head": atan2(way.x, way.z), "back": tr.chest_faces().y > 0.0}


## Down on a knee beside a man who is bleeding. Returns how long it takes.
func tend(u: Dictionary, down: Dictionary) -> float:
	var f := fighter(u)
	if f == null:
		return 0.4
	var mv: Dictionary = _units[down.t.uid]
	at_rest(mv)
	var at: Vector3 = mv.node.position + Vector3(0, 0.3, 0)
	var spot = null
	if mv.rig is TrooperRig and (mv.rig as TrooperRig).is_animated():
		# At his side, by his belly: not standing on his head.
		var tr: TrooperRig = mv.rig
		var flat := Vector3(1, 0, 1)
		var limp = tr.body.limp if tr.body != null else null
		var hips: Vector3 = (tr.bone_pos("pelvis") if limp == null else limp.at) * flat
		var way: Vector3 = (tr.bone_pos("head") * flat - hips).normalized() if limp == null else Vector3(sin(limp.head), 0, cos(limp.head))
		if way.length() > 0.5:
			var belly := hips + way * 0.22
			var me: Vector3 = _units[u.t.uid].node.position * flat
			for k in [1.0, -1.0]:
				var p := belly + Vector3(way.z, 0, -way.x) * Fighter.TEND_FAR * float(k)
				if open_ground(p) and (spot == null or p.distance_to(me) < (spot as Vector3).distance_to(me)):
					spot = p
			at = belly + Vector3(0, ground_height(belly.x, belly.z) + 0.27, 0)
	var t := f.tend(at, spot, 1.5) if spot != null else -1.0
	if t < 0.0:
		t = f.work(at, 1.1, true, spot)
	after(t + 0.9, func(): fx.glow_up(at, Color("7dffb0")))
	return t + 1.5


## What the mission marks on the field (Mission.marks), its charges, its
## cannons and the gunship at the end: MissionView draws them.
func set_goals(list: Array) -> void:
	if goals != null:
		goals.set_goals(list)


func set_charge(i: int, on: bool) -> void:
	goals.set_charge(i, on)


func blow_gun(i: int, hits: Array) -> float:
	return goals.blow(i, hits)


func breach(i: int, by: Dictionary) -> void:
	goals.breach(_field_doors[i], cell_pos(by.cell))


func pick_up() -> float:
	return goals.pick_up() if goals != null else 0.0


## A droid that joins the fight walks in from off the field, `from`.
func arrive(u: Dictionary, from: Vector2i, delay := 0.0) -> float:
	_add_unit(u)
	var v: Dictionary = _units[u.t.uid]
	if eyes != null:
		eyes.added(u)
		if not (v.node as Node3D).visible:
			return 0.0          # (nobody sees it come: battle.gd says what your men hear)
	(v.node as Node3D).position = cell_pos(from)
	var f := fighter(u)
	if f == null:
		(v.node as Node3D).position = cell_pos(u.cell)
		return 0.0
	if delay <= 0.4:
		look_at_place(cell_pos(u.cell), 19.0, 44.0)
	f.place()
	var way := []
	var step := Vector2i(signi(u.cell.x - from.x), signi(u.cell.y - from.y))
	var c := from + step
	while c != u.cell and way.size() < 6:
		way.append(c)
		c += step
	way.append(u.cell)
	return delay + f.move(way, delay)


## The camera goes and looks at a place (a charge going off, droids coming
## in), no further off than `near` and no steeper than `steep` if you say so.
func look_at_place(p: Vector3, near := 0.0, steep := 0.0) -> void:
	if landing() or aim.active():
		return
	_follow = {}
	var to := Vector3(clampf(p.x, -_pan.x, _pan.x), 0.0, clampf(p.z, -_pan.y, _pan.y))
	var tw := _tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var d0 := _cam_dist
	var p0 := _cam_pitch
	var d1 := minf(d0, near) if near > 0.0 else d0
	var p1 := minf(p0, steep) if steep > 0.0 else p0
	var from := _cam_target
	tw.tween_method(func(k: float):
		_cam_target = from.lerp(to, k)
		_cam_dist = lerpf(d0, d1, k)
		_cam_pitch = lerpf(p0, p1, k)
		_update_camera(), 0.0, 1.0, 0.7)


## The camera stays on something that moves: `at` gives the place to look at
## (its argument goes 0..1 while the camera gets there), turned to somewhere
## between the two yaws. For the end of a fight: nothing gives the camera back.
func watch(at: Callable, dist: float, pitch: float, yaws: Vector2, seconds: float) -> void:
	if landing() or aim.active():
		return
	_follow = {}
	var from := _cam_target
	var d0 := _cam_dist
	var p0 := _cam_pitch
	var y0 := wrapf(_cam_yaw, -PI, PI)
	_tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(func(k: float):
		_cam_target = from.lerp(at.call(k), k)
		_cam_yaw = lerpf(y0, clampf(y0, yaws.x, yaws.y), k)
		_cam_dist = lerpf(d0, dist, k)
		_cam_pitch = lerpf(p0, pitch, k)
		_update_camera(), 0.0, 1.0, seconds)
	after(seconds, func():
		_tw().tween_method(func(_k: float):
			_cam_target = at.call(1.0)
			_update_camera(), 0.0, 1.0, 12.0))


## The end of a fight, seen from down on the field: the camera goes to `eye` and
## looks at `at`, a place that may move (its argument is the seconds since). What
## was only drawn for the player goes off the ground. Nothing gives the camera
## back: that comes with the next field.
func film(eye: Vector3, at: Callable, seconds: float, long: float) -> void:
	if landing():
		return
	# (Won by an aimed shot: that camera is still out there, and this goes on from where it is.)
	aim.reset()
	var from := camera.transform
	var fov := camera.fov
	_follow = {}
	_filmed = true
	_show_marks(0.0)
	for uid in _units:
		_units[uid].label.visible = false
		_units[uid].ring.visible = false
	var look0 := from.origin - from.basis.z * (clampf(from.origin.y / from.basis.z.y, 2.0, 60.0) if from.basis.z.y > 0.05 else 10.0)
	_tw().tween_method(func(t: float):
		var k := TrooperRig.ease(t, 0.0, seconds)
		camera.fov = lerpf(fov, 45.0, k)
		var look := look0.lerp(at.call(t), k)
		# (down in a bow, not through whatever lies in between)
		var off := from.origin.lerp(eye, k) + Vector3.UP * sin(k * PI) * 2.0 - look
		_cam_target = look
		_cam_dist = off.length()
		_cam_pitch = rad_to_deg(asin(off.y / _cam_dist))
		_cam_yaw = atan2(off.x, off.z)
		_update_camera(), 0.0, long, long)


## Back to how far off and how steep the player had it.
func look_from(dist: float, pitch: float) -> void:
	if landing() or aim.active():
		return
	var d0 := _cam_dist
	var p0 := _cam_pitch
	_tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(func(k: float):
		_cam_dist = lerpf(d0, dist, k)
		_cam_pitch = lerpf(p0, pitch, k)
		_update_camera(), 0.0, 1.0, 0.7)


## What it sounds like when somebody works at a thing: [while he is at it, as it gives].
const WORK := {"slice": ["hack_work", "hack_done"], "core": ["hack_work", "hack_done"], "intel": ["hack_work", "hack_done"],
	"turret_turn": ["hack_work", "hack_done"], "turret_off": ["hack_work", "hack_done"], "cut": ["hack_work", "hack_done"],
	"records": ["hack_work", "hack_done"], "track": ["hack_work", "hack_done"], "console": ["hack_work", ""], "drain": ["hack_work", ""],
	"jam": ["hack_work", "hack_done"], "cameras": ["hack_work", "hack_done"], "doors_open": ["hack_work", "hack_done"],
	"doors_lock": ["hack_work", "hack_done"], "disarm": ["hack_work", "hack_done"], "off": ["hack_work", ""], "lights": ["hack_work", ""],
	"lamp_off": ["hack_work", ""], "free": ["hack_work", ""], "loot": ["locker_open", ""],
	"plant": ["charge_set", ""], "charge": ["charge_set", ""], "sticky": ["charge_set", ""], "breach": ["charge_set", ""], "blow": ["charge_set", ""]}

## At a door's lock, a terminal, a locker: he turns to it and works it.
func use_at(u: Dictionary, c: Vector2i, act := "") -> float:
	var f := fighter(u)
	if f == null:
		face_cell(u, c)
		return 0.4
	var way := (cell_pos(c) - (_units[u.t.uid].node as Node3D).position) * Vector3(1, 0, 1)
	if act == "force":
		var boot := f.kick(cell_pos(c))
		if boot >= 0.0:
			after(boot, func():
				Sfx.play_at("door_ram", _units[u.t.uid].node, 0.0, 0.06)
				fx.puff(cell_pos(c) + Vector3(0, 0.4, 0), 5, Color(fx.dust.lightened(0.1), 0.5), 0.7, 0.4))
			return boot
	var at: Vector3 = (_units[u.t.uid].node as Node3D).position + way.normalized() * minf(0.62, way.length()) + Vector3(0, 1.12, 0)
	var long := 0.9 if act in ["slice", "core", "intel", "turret_turn", "turret_off", "plant", "records", "track", "discs"] else 0.45
	var t := f.work(at, long)
	var hear: Array = WORK.get(act, ["", ""])
	for i in 2:
		if hear[i] != "":
			after(t if i == 0 else t + long, func(): Sfx.play_from(hear[i], _fx, at, 0.0, 0.03))
	if act in ["slice", "turret_turn"]:
		after(t + 0.2, func(): fx.crackle(at, 5, 0.3))
	return t + long


## He points a man or a droid out: his free arm straight at it. rally: he
## waves him on.
func point_out(u: Dictionary, at: Dictionary, rally := false) -> float:
	var f := fighter(u)
	if f == null:
		face_cell(u, at.cell)
		return 0.4
	return f.point(hit_place(at), rally)


## A one-off move, if he has it.
func gesture(u: Dictionary, clip: String, speed := 1.0) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if not v.is_empty() and v.rig is TrooperRig:
		(v.rig as TrooperRig).gesture(clip, 0.15, speed)


## push: the way he is thrown (metres a second); blown: by an explosion. A bolt
## and he goes limp, whoever he is (Ragdoll); an explosion throws a man and blows
## a droid to bits (DroidWreck).
func die(u: Dictionary, push := Vector3.ZERO, blown := false) -> void:
	var v: Dictionary = _units[u.t.uid]
	if v.get("fallen", false):
		return
	v.fallen = true
	fans.drop(u.t.uid)
	if eyes != null:
		eyes.reveal(u)
	v.label.visible = false
	v.ring.visible = false
	v.rig.state = TrooperRig.IDLE
	if v.has("fighter"):
		(v.fighter as Fighter).fall()
	var droid: bool = u.t.get("droid", false)
	var limp: bool = Ragdoll.can(v.rig) and not (droid and blown)
	if not v.rig is TurretRig and not limp:
		if droid:
			Sfx.play_at("droid_break_deck" if on_metal(v.node.position) else "droid_break", v.node)
		else:
			after(0.45, func(): Sfx.play_at("body_fall", v.node))      # (as he gets to the ground)
	grunt(u, "down")
	if v.rig is MissionView.ProjectorRig:
		goals.drop_shield(v)
		return
	if v.rig is CityView.TankRig:
		CityView.tank_dies(self, goals, u)
		return
	if v.rig is TurretRig:
		# A turret goes dark and slumps where it stands.
		(v.rig as TurretRig).set_eye(Color("1a1a1a"))
		_tw().tween_property(v.rig, "rotation:x", 0.3, 0.6)
		Sfx.play_at("boom_big", v.node, -5.0, 0.08, 1.15)
		fx.explosion(v.node.position + Vector3(0, 0.6, 0), 0.7)
		fx.smoulder(v.node, 12.0)
		return
	var off := push == Vector3.ZERO and droid      # (nobody shot it: it is switched off, and folds up where it stands)
	if off and limp:
		push = Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
	elif push == Vector3.ZERO:
		push = -(v.node as Node3D).global_transform.basis.z * 1.6 + Vector3(0, 0.6, 0)
	if v.rig is RadioRig:
		(v.rig as RadioRig).call_cut(true)
		Sfx.play_at("droid_radio_cut", v.node, -2.0)
	if v.rig is BladeRig:
		(v.rig as BladeRig).drop(_fx, push, ground_height((v.node as Node3D).position.x, (v.node as Node3D).position.z))
	if limp:
		_goes_limp(u, v, push, blown, off)
		return
	# A droid comes to pieces, and the pieces stay on the field.
	if v.rig is DroidRig and (v.rig as DroidRig).body != null:
		var wreck := DroidWreck.from_rig(v.rig, _fx, push, blown, ground_height)
		if wreck != null:
			(v.rig as DroidRig).visible = false
			v.rig.process_mode = Node.PROCESS_MODE_DISABLED
			v.wreck = wreck
			if v.rig is RadioRig:
				(v.rig as RadioRig).leave_pack(wreck.body())
			var at := hit_place(u)
			fx.sparks(at, push.normalized(), 22, Color(1.0, 0.75, 0.35), 1.3)
			fx.puff(at, 4, Color(0.12, 0.12, 0.12, 0.6), 0.6, 1.0, 1.1)
			fx.crackle(at, 4, 0.6)
			if wreck.body() != null:
				fx.smoulder(wreck.body(), randf_range(5.0, 9.0))
			after(0.55, func(): fx.puff((v.node as Node3D).position + Vector3(0, 0.1, 0), 5, Color(fx.dust.lightened(0.1), 0.5), 0.9, 0.7))
			return
	# One of yours stays where he fell: he may be bleeding out (battle.gd's u.down).
	var stays: bool = u.side == Game.REPUBLIC and not droid
	var tw := _tw().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var clip := "" if not v.rig is TrooperRig else _death_way(v.node, push)
	if clip != "" and trenches() != null:
		clip = _falls_in(v.node, clip)
	if (v.rig is TrooperRig and (v.rig as TrooperRig).play_death(clip)) or (v.rig is DroidRig and (v.rig as DroidRig).play_death()):
		if stays:
			tw.tween_interval(1.4)
			tw.tween_callback(func(): v.lying = true; update_down(u))
			return
		tw.tween_interval(3.6)    # a death from the locomotion pack, then he sinks away
	else:
		tw.tween_property(v.rig, "rotation:x", -PI / 2, 0.55)
		tw.parallel().tween_property(v.rig, "position:y", 0.15, 0.55)
		if stays:
			tw.tween_callback(func(): v.lying = true; update_down(u))
			return
		tw.tween_interval(2.5)
	tw.tween_property(v.rig, "position:y", -0.6, 1.2)


## From here on nobody holds him up. off: a droid nobody shot, only switched off.
func _goes_limp(u: Dictionary, v: Dictionary, push: Vector3, blown: bool, off: bool) -> void:
	var node: Node3D = v.node
	var droid: bool = u.t.get("droid", false)
	if v.rig is RadioRig:
		(v.rig as RadioRig).hangs_up()
	elif v.rig is RocketRig:
		(v.rig as RocketRig).goes_limp()
	var rag := Ragdoll.fall(v.rig, push, func(p: Vector2) -> float: return ground_height(p.x, p.y), solid, blown)
	if prism != null:
		rag.lies_on = _wrecks(node.global_position)
	v.rag = rag
	rag.into = _fx
	rag.follow = node                          # (the ring, the tag and whoever looks for him go along)
	rag.keeps_near()
	rag.slides_off = not droid
	for o: Dictionary in _units.values():
		if o != v and o.has("fighter") and not o.get("fallen", false) and (o.node as Node3D).visible and (o.node as Node3D).global_position.distance_to(node.global_position) < 3.4:
			rag.stands((o.node as Node3D).global_position, 1.75 * (o.fighter as Fighter).tall())
	rag.landed.connect(func(at: Vector3, fast: float) -> void:
		var hard := on_metal(at)
		if droid:
			Sfx.play_from("droid_break_deck" if hard else "droid_break", _fx, at, clampf(-13.0 + fast * 2.0, -12.0, -4.0), 0.1)
		else:
			Sfx.play_from("body_fall", _fx, at, clampf(-9.0 + fast * 2.5, -9.0, 0.0), 0.08)
		if not hard:
			fx.puff(at, 4, Color(fx.dust.lightened(0.1), 0.45), 0.7, 0.6))
	if droid:
		var at := hit_place(u)
		if not off:
			Sfx.play_at("droid_break_deck", node, -6.0)
			fx.sparks(at, push.normalized(), 22, Color(1.0, 0.75, 0.35), 1.3)
			fx.puff(at, 4, Color(0.12, 0.12, 0.12, 0.6), 0.6, 1.0, 1.1)
			var smoke := Node3D.new()
			smoke.position.y = 0.25
			node.add_child(smoke)
			fx.smoulder(smoke, randf_range(5.0, 9.0))
		fx.crackle(at, 4, 0.6)
		rag.rested.connect(func(): (v.rig as Node3D).process_mode = Node.PROCESS_MODE_DISABLED)
		return
	# He stays where he fell. One of yours may be bleeding out (battle.gd's u.down).
	if u.side == Game.REPUBLIC:
		after(1.4, func():
			v.lying = true
			update_down(u))


## Still falling or not: that is how he lies, and somebody can see to him, take
## hold of him or help him up.
func at_rest(v: Dictionary) -> void:
	var rag = v.get("rag")
	if is_instance_valid(rag):
		(rag as Ragdoll).rest()


## Which way he goes down: away from what hit him.
func _death_way(node: Node3D, push: Vector3) -> String:
	var l := node.global_transform.basis.orthonormalized().inverse() * push
	if absf(l.x) > absf(l.z) * 1.2 and l.x > 0.0:
		return "death_right"                              # (shot from his right)
	if l.z > 0.0:
		return ["death_back", "death_back_head"].pick_random()
	return ["death_front", "death_front", "death_front_head"].pick_random()


## Where his hips and his head end up in each fall, from where he stood (to his
## left and ahead, metres).
const LIES := {"death_right": [Vector2(0.79, 0.0), Vector2(1.28, 0.0)], "death_back": [Vector2(0.21, 1.11), Vector2(0.39, 1.63)],
	"death_back_head": [Vector2(-0.06, 0.95), Vector2(0.03, 1.52)], "death_front": [Vector2(0.25, 1.02), Vector2(0.11, 1.52)],
	"death_front_head": [Vector2(-0.28, -0.11), Vector2(-0.39, -0.69)], "rescue/knocked_back": [Vector2(0.0, 0.08), Vector2(-0.14, -0.52)]}

## In a trench or beside one a man can't come to lie any way he likes: of these
## falls (the first is the one he would have) the one that takes the least
## turning for all of him to be on the ground he stands on. [the fall, from
## where, facing which way]
func room_to_lie(clips: Array, at: Vector3, yaw: float) -> Array:
	var dug := trenches()
	var c := dug.tile(at.x, at.z)
	var down := dug.has(c)
	if not down and dug.out_of(at.x, at.z) > 2.0:
		return [clips[0], at, yaw]
	var mid := dug.mid(c)
	var best := [clips[0], at, yaw]
	var least := INF
	for clip: String in clips:
		var hips: Vector2 = LIES[clip][0]
		var head: Vector2 = LIES[clip][1]
		var along := (head - hips).normalized()
		var body := [head + along * 0.2, hips, hips - along * 0.5, hips - along * 0.95]
		for k: float in [0.0, 0.5, 1.0]:
			var p := Vector2(at.x, at.z).lerp(mid, k)
			for turn in 16:
				var a := yaw + (turn - 8) * PI / 8.0
				var cost := absf(turn - 8) * 0.3 + p.distance_to(Vector2(at.x, at.z)) * 1.5 + (0.0 if clip == clips[0] else 0.4)
				for q: Vector2 in body:
					var w := p + Vector2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a))
					cost += _short_of(dug, w, down) * 14.0
				if cost < least - 0.001:
					least = cost
					best = [clip, Vector3(p.x, at.y, p.y), a]
	return best


## As far on the way to `to` as somebody gets on his own two feet, or is pushed:
## not over the lip of a trench.
func step_to(from: Vector3, to: Vector3) -> Vector3:
	var dug := trenches()
	if dug == null:
		return to
	var down := dug.has(dug.tile(from.x, from.z))
	var way := (to - from) * Vector3(1, 0, 1)
	var n := ceili(way.length() / 0.1)
	var out := from
	for i in range(1, n + 1):
		var p := from + way * (float(i) / n)
		if _short_of(dug, Vector2(p.x, p.z), down) > 0.05:
			break
		out = p
	return Vector3(out.x, ground_height(out.x, out.z), out.z)


## The ground under somebody who is pulled along `way` over a lip: no wall, but
## a slope he slides over.
func eased(p: Vector3, way: Vector3) -> float:
	var dug := trenches()
	if dug == null or not dug.has(dug.tile(p.x, p.z)) and dug.out_of(p.x, p.z) > 1.0:
		return _even_height(p, way * 0.4)
	var h := 0.0
	for i in range(-3, 4):
		h += ground_height(p.x + way.x * i * 0.13, p.z + way.z * i * 0.13)
	return h / 7.0


## How far this place is from ground where somebody can lie: down in the trench
## and clear of its walls, or out of it and clear of its edge.
func _short_of(dug: Trenches, p: Vector2, down: bool) -> float:
	var c := dug.tile(p.x, p.y)
	if not down:
		return maxf(0.0, 0.25 - dug.out_of(p.x, p.y, c)) if not dug.has(c) else 0.85
	if not dug.has(c):
		return 0.3 + dug.out_of(p.x, p.y, c)
	var out := 0.0
	for d: Vector2i in dug.lips(c):
		out = maxf(out, (p - dug.mid(c)).dot(Vector2(d)) - (CELL * 0.5 - 0.3))
	return out


## A man dies in a trench, on its lip or beside it: he goes down where there is
## room to lie, and from the wall he falls back into it. Which fall that takes.
func _falls_in(node: Node3D, clip: String) -> String:
	var dug := trenches()
	var at := node.position
	var c := dug.tile(at.x, at.z)
	if not dug.has(c) and dug.out_of(at.x, at.z) < 0.35:
		# (On his way over it: down he goes.)
		for d: Vector2i in Trenches.DIRS8:
			var m := dug.mid(c + d) - Vector2(at.x, at.z)
			if dug.has(c + d) and m.length() < CELL * 0.5 + 0.4:
				at += Vector3(m.x, 0.0, m.y).limit_length(0.6)
				break
	var lies := room_to_lie([clip] + LIES.keys().filter(func(k): return k != clip and not k.begins_with("rescue")), at, node.rotation.y)
	var to: Vector3 = lies[1]
	var from := node.position
	var ground := footing(to.x, to.z)
	var yaw := node.rotation.y
	var drop := from.y - ground
	if drop < 0.05 and to.distance_to(from) < 0.02 and absf(angle_difference(yaw, lies[2])) < 0.01:
		return lies[0]
	var fall := sqrt(maxf(0.0, drop) / 4.9)
	var turn := _tw()
	turn.tween_method(func(t: float):
		var k := smoothstep(0.0, 0.8, t)
		var p := from.lerp(to, k)
		node.position = Vector3(p.x, maxf(ground, from.y - 4.9 * t * t) if drop > 0.05 else footing(p.x, p.z), p.z)
		node.rotation.y = lerp_angle(yaw, lies[2], k), 0.0, maxf(0.8, fall), maxf(0.8, fall))
	return lies[0]


## The tag and ground ring of one of yours who is down: how many turns he
## has, that he is stable, or (bled out) neither: he only lies there.
func update_down(u: Dictionary) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	var d: Dictionary = u.get("down", {})
	if v.is_empty() or d.is_empty() or not v.get("lying", false) or v.get("gone", false):
		return
	var label: Node3D = v.label
	var ring: UnitRing = v.ring
	if String(d.out) == "lifted":
		label.visible = false      # (PerkFx.dustoff takes him away)
		ring.visible = false
		return
	if String(d.out) == "dead":
		v.gone = true
		label.visible = false
		ring.visible = false
		_float_text(v.node.position + Vector3(0, 1.4, 0), "KIA", Color("ff6060"))
		# (killed outright he may still be falling: Ragdoll lets him lie still by itself)
		if v.rig is TrooperRig and (v.rig as TrooperRig).body != null and (v.rig as TrooperRig).body.limp != null:
			(v.rig as TrooperRig).body.limp.dead = true
		return
	label.visible = true
	ring.visible = true
	if String(d.out) == "wounded":
		ring.visible = false
	elif d.stable:
		ring.paint(Color("7dff9a"), 0.5, 1.9)
	else:
		ring.paint(Color("ff4a44"), 0.7, 1.9, true)
		if int(v.get("groaned", 99)) != int(d.turns):
			# Once a turn you hear him, till somebody gets there.
			if v.has("groaned"):
				grunt(u, "groan", 0.0, randf_range(0.2, 0.9))
			v.groaned = int(d.turns)


## A crate or rock is about to be blown away: it goes when the blast gets to
## it (_shatter), or in a few seconds if none does.
func clear_cover(c: Vector2i) -> void:
	if not _cover.has(c):
		return
	var n: Node3D = _cover[c]
	_cover.erase(c)
	_gaps.clear()
	if not is_instance_valid(n):
		return
	var whole = n.get_meta("rest_of") if n.has_meta("rest_of") else null
	if is_instance_valid(whole) and whole in _doomed:
		# (its other tile goes in the same blast: nobody has seen the shorter
		# piece yet, and all of the long one breaks)
		n.queue_free()
		n = whole
		n.remove_meta("rest")
		var half = n.get_meta("shards") if n.has_meta("shards") else null
		if is_instance_valid(half):
			(half as Shards).free()
		n.set_meta("shards", Shards.make(n, _fx, ground_height))
		n.set_meta("gone", n.get_meta("gone") + PackedVector3Array([cell_pos(c)]))
		return
	# Two tiles long, and only one of them hit: a shorter piece is left.
	var stays := Vector3.INF
	for o in n.get_meta("cells", []):
		if o != c and _cover.get(o) == n:
			stays = cell_pos(o)
			var rest := _rest_of(n)
			rest.rotation.y = n.rotation.y
			_stand(rest, [o], false)
			rest.visible = false
			rest.set_meta("rest_of", n)
			n.set_meta("rest", rest)
	n.set_meta("shards", Shards.make(n, _fx, ground_height, cell_pos(c) if stays != Vector3.INF else Vector3.INF, stays))
	n.set_meta("gone", PackedVector3Array([cell_pos(c)]))
	_doomed.append(n)
	var at := n.position
	after(4.0, func(): _shatter(at, 0.5))
	# Whoever is behind it stays down until it's gone.
	for uid in _units:
		var v: Dictionary = _units[uid]
		if v.has("fighter") and _is_behind(v.node, n):
			(v.fighter as Fighter).waits = true


func _is_behind(man: Node3D, thing: Node3D) -> bool:
	return Vector2(man.position.x - thing.position.x, man.position.z - thing.position.z).length() < CELL * 1.6


## What is left on one tile of a piece that lay over two.
func _rest_of(n: Node3D) -> Node3D:
	var kind := String(n.get_meta("kind", ""))
	var out: Node3D = null
	if field != null:
		if FieldProps.KINDS.get(kind, {}).has("one"):
			out = field.make(kind, false)
		if out == null:
			out = field.cover(false, false, not FieldProps.KINDS.get(kind, {}).get("rock", false))
	if out == null:
		out = Terrain.make_rock(field.rng, _tint(), 1.0)
		out.set_meta("made", "rock")
	return out


## The blast reaches the cover round it: it flies apart, and the pieces stay.
func _shatter(at: Vector3, reach: float) -> void:
	if _doomed.is_empty():
		return
	for n in _doomed.duplicate():
		if not is_instance_valid(n):
			_doomed.erase(n)
			continue
		var long: bool = (n.get_meta("cells", []) as Array).size() > 1
		if Vector2(n.position.x - at.x, n.position.z - at.z).length() > reach + (0.9 if long else 0.0):
			continue
		_doomed.erase(n)
		solid.drop(n)
		if n.has_meta("rest") and is_instance_valid(n.get_meta("rest")):
			(n.get_meta("rest") as Node3D).visible = true
			solid.add(n.get_meta("rest"))
		Sfx.play_from("cover_smash", _fx, n.position)
		var bits = n.get_meta("shards") if n.has_meta("shards") else null
		var made := Shards.row(n)
		var col: Color = made.dust[0] if (made.dust[0] as Color).a > 0.0 else _tint().lerp(fx.dust, 0.4)
		var much: float = made.dust[1]
		var from: Vector3 = n.position
		if is_instance_valid(bits):
			from = (bits as Shards).middle()
			(bits as Shards).go(at, _men_near(from, 5.0), n.get_meta("gone"))
		fx.puff(from + Vector3(0, 0.4, 0), int(7 * much), Color(col, 0.75), 1.1 * sqrt(much), 1.9, 1.3)
		fx.dirt(from + Vector3(0, 0.45, 0), int(22 * much), 0.75, col)
		# (its pieces are drawn from the next frame on: till then it stands there)
		get_tree().process_frame.connect(n.queue_free, CONNECT_ONE_SHOT)
	for uid in _units:
		var v: Dictionary = _units[uid]
		if v.has("fighter") and (v.fighter as Fighter).waits and not _doomed.any(func(n): return is_instance_valid(n) and _is_behind(v.node, n)):
			after(0.5, func():
				if is_instance_valid(v.fighter) and (v.fighter as Fighter).waits:
					(v.fighter as Fighter).waits = false
					(v.fighter as Fighter).settle())


## Where the men and droids round there stand (on the ground).
func _men_near(at: Vector3, reach: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for uid in _units:
		var v: Dictionary = _units[uid]
		if is_instance_valid(v.node) and v.node.visible and (v.node.position as Vector3).distance_to(at) < reach:
			out.append(v.node.position)
	return out


## A salvo from orbit: heavy bolts fall on every tile of the zone, then the
## damage shows. hits: [{u, dmg, killed}]. Returns how long it takes.
func strike(centre: Vector2i, cells: Array, hits: Array, ours: bool) -> float:
	HeavyBolt.warm(camera)
	var order := cells.duplicate()
	order.shuffle()
	var lean := Vector3(-9.0 if ours else 9.0, 38.0, -6.0)
	var tw := _tw()
	Sfx.play_from("shell_in", _fx, cell_pos(centre))
	after(0.6, func(): Sfx.play_from("boom_orbital", _fx, cell_pos(centre), 0.0, 0.03))
	tw.tween_interval(0.25)
	for i in order.size():
		var c: Vector2i = order[i]
		tw.tween_callback(func():
			var to := cell_pos(c) + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3))
			heavy_bolt(to + lean, to, not ours, 0.6))
		tw.tween_interval(0.09)
	tw.tween_interval(0.75)
	tw.tween_callback(func():
		_blown(cell_pos(centre), hits))
	return 0.25 + order.size() * 0.09 + 0.75 + 0.5


## One bolt of a gun that size comes down on the field and tears a hole in it.
func heavy_bolt(from: Vector3, to: Vector3, red := false, thick := 0.42) -> void:
	after(HeavyBolt.shot(fx, from, to, red, "earth", thick), func():
		_shatter(to, CELL * 0.8)
		Sfx.play_from("boom_grenade", _fx, to, -3.0, 0.12)
		fx.shake = maxf(fx.shake, 0.22)
		scar(to, randf_range(2.6, 3.6), "crater"))


## The flash and the dirt where a heavy bolt or a grenade lands.
func _blast(at: Vector3, col: Color, size := 0.62) -> void:
	var g := Vector3(at.x, ground_height(at.x, at.z), at.z)
	fx.explosion(g, size, Color(1.0, 0.72, 0.38).lerp(col, 0.3))
	_shatter(g, CELL * (1.7 if size > 0.8 else 0.8))
	Sfx.play_from("boom_grenade", _fx, at, 0.0 if size > 0.8 else -3.0, 0.12)


## Everyone an explosion caught: the numbers, and who is thrown by it.
func _blown(at: Vector3, hits: Array) -> void:
	for h in hits:
		var hv: Dictionary = _units.get(h.u.t.uid, {})
		if hv.is_empty():
			continue
		watch_lost(h.u)
		if int(h.get("soaked", 0)) > 0:
			_float_text(hv.node.position + Vector3(0, 2.5, 0), "Shield -%d" % int(h.soaked), Color("8fd8ff"))
			if int(h.dmg) <= 0:
				continue
		_float_text(hv.node.position + Vector3(0, 1.9, 0), "-%d" % int(h.dmg), Color("ffb347"))
		var push: Vector3 = hv.node.position - at
		push.y = 0.0
		push = (push.normalized() if push.length() > 0.1 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)) * 3.4 + Vector3(0, 3.2, 0)
		if h.killed:
			die(h.u, push, true)
		else:
			if hv.has("fighter") and (hv.fighter as Fighter).knock(push) <= 0.0:
				(hv.fighter as Fighter).shaken(push)
			grunt(h.u, "hurt")


## A word over somebody's head, or wherever p is (HitWords).
func _float_text(p: Vector3, text: String, col: Color, big := 1.0) -> void:
	if rules.hud != null:
		rules.hud.words.add(p, text, col, big)


# ================================================================ overlay

## Everything on the ground: battle.gd's _overlay() says what.
##   moves {tile: steps} + move: blue up to that many steps, yellow where
##     going there ends his turn, each outlined XCOM-style; path: the route to
##     the hovered tile, with red marks on tiles inside an enemy cone (trip);
##     shields {dir: 20/40} on the hovered tile; cones [{cell, dir, half, range, ours, preview,
##     tiles}]; aim [from, to]; zone (+ zone_col, ring [cell, reach]);
##     danger (their bombardment); marks (who a utility can be used on);
##     picks (the target lined up); hover.
func draw_overlay(o: Dictionary) -> void:
	var im: ImmediateMesh = _overlay.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if _marks != null:
		_marks.begin()
	var n := 0
	fans.set_all(o.get("cones", []))
	_ghost = BEHIND
	var moves: Dictionary = o.get("moves", {})
	moves_shown = not moves.is_empty()
	var mv := int(o.get("move", 0))
	var blue := Color(0.35, 0.75, 1.0)
	var yellow := Color(1.0, 0.78, 0.2)
	for c in moves:
		var last: bool = int(moves[c]) > mv
		_quad(im, c, 0.47, Color(yellow if last else blue, 0.13))
		n += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nb: Vector2i = c + d
			var nb_in := moves.has(nb)
			var nb_last: bool = nb_in and int(moves[nb]) > mv
			if last and not nb_in:
				_edge(im, c, d, Color(yellow, 0.95))
			elif not last and (not nb_in or nb_last):
				_edge(im, c, d, Color(blue, 0.95))
	for c in o.get("danger", []):
		_quad(im, c, 0.48, Color(0.85, 0.0, 0.08, 0.6))
		n += 1
	var zcol := Color(1.0, 0.5, 0.05) if String(o.get("zone_col", "orange")) == "orange" else Color(0.4, 0.8, 1.0)
	for c in o.get("zone", []):
		_quad(im, c, 0.48, Color(zcol, 0.55))
		n += 1
	if o.has("ring"):
		n += _ring(im, cell_pos(o.ring[0]), float(o.ring[1]) * CELL, Color(1.0, 0.6, 0.2, 0.8))
	for c in o.get("marks", []):
		n += _ring(im, cell_pos(c), 0.75, Color(0.45, 1.0, 0.6, 0.9))
	for c in o.get("picks", []):
		n += _ring(im, cell_pos(c), 0.9, Color(UITheme.GOLD, 1.0))
		n += _ring(im, cell_pos(c), 0.8, Color(UITheme.GOLD, 0.7))
	# The route, blue or yellow, and where it walks into someone's cone.
	var path: Array = o.get("path", [])
	if not path.is_empty():
		var col := yellow if int(moves.get(path[-1], path.size())) > mv else blue
		var prev := Vector2i(-99, -99)
		_ghost = BEHIND_WAY
		for c in path:
			if prev.x != -99 and _marks != null and (_marks.dug.has(prev) or _marks.dug.has(c)):
				_ghost = 1.0            # (it has faint lines of its own for what is hidden)
				_marks.way(im, prev, c, 0.13, Color(col, 0.95))
				_ghost = BEHIND_WAY
			elif prev.x != -99:
				_shade(im, cell_pos(prev), cell_pos(c), 0.13, 0.95)
				_strip(im, cell_pos(prev), cell_pos(c), 0.13, Color(col, 0.95))
			prev = c
		n += _ring(im, cell_pos(path[-1]), 0.45, Color(col, 1.0))
		for c in o.get("trip", []):
			n += _cross(im, cell_pos(c), 0.32, Color(1.0, 0.2, 0.15, 1.0))
		_ghost = 1.0
		# A guard who would notice him there: a dashed look from its eyes to him.
		for c in o.get("notice", []):
			var eye: Vector3 = cell_pos(c) + Vector3(0, 1.6, 0)
			var him := cell_pos(path[-1]) + Vector3(0, 1.0, 0)
			var bits := maxi(3, roundi(eye.distance_to(him) / 0.7))
			for i in bits:
				_strip(im, eye.lerp(him, (i + 0.2) / bits), eye.lerp(him, (i + 0.75) / bits), 0.06, Color(1.0, 0.36, 0.28, 0.9))
			n += 1
	var hover: Vector2i = o.get("hover", Vector2i(-1, -1))
	_pointed = hover
	if hover.x >= 0 and hover.y >= 0 and hover.x < cols and hover.y < rows:
		_ghost = BEHIND_WAY
		_quad(im, hover, 0.47, Color(1, 1, 1, 0.2))
		n += 1
	_ghost = 1.0
	# Cover shields on the tile you point at (XCOM's little shields).
	var sh: Dictionary = o.get("shields", {})
	for d in sh:
		n += _shield(im, hover, d, int(sh[d]))
	var aim: Array = o.get("aim", [])
	if aim.size() == 2:
		var high := aim.map(func(c): return cell_pos(c) + Vector3(0, 1.1 if _marks == null or not _marks.dug.has(c) else HEAD_UP, 0))
		_strip(im, high[0], high[1], 0.06, Color(1, 0.35, 0.35, 0.85))
		n += 1
	if n == 0:
		_quad(im, Vector2i(-100, -100), 0.0, Color(0, 0, 0, 0))
	im.surface_end()
	_ghost = BEHIND
	if _marks != null:
		_marks.commit()


## A tile, a line or a sign that goes down into a trench (TrenchMarks): what it
## draws here is seen from anywhere.
func _down_there(draw: Callable) -> void:
	var was := _ghost
	_ghost = 1.0
	draw.call()
	_ghost = was


## over: over the top of a trench, not down in it.
func _quad(im: ImmediateMesh, c: Vector2i, half: float, col: Color, over := false) -> void:
	var p := cell_pos(c) + Vector3(0, 0.08, 0)
	if _marks != null and _marks.dug.has(c):
		if not over:
			_down_there(_marks.tile.bind(im, c, half, col))
			return
		p.y = lid(p.x, p.z) + 0.08
	var h := CELL * half
	var corners := [p + Vector3(-h, 0, -h), p + Vector3(h, 0, -h), p + Vector3(h, 0, h), p + Vector3(-h, 0, h)]
	if _sloped(c):
		for i in 4:
			corners[i].y = ground_height(corners[i].x, corners[i].z) + 0.08
	im.surface_set_uv(Vector2(_ghost, 0))
	im.surface_set_color(col)
	for i in [0, 1, 2, 0, 2, 3]:
		im.surface_add_vertex(corners[i])


func _tri(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	im.surface_set_uv(Vector2(_ghost, 0))
	im.surface_set_color(col)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_add_vertex(c)


## A flat band from a to b, w metres wide, just above the ground.
func _strip(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var d := b - a
	d.y = 0.0
	if d.length() < 0.001:
		return
	var side := Vector3(-d.z, 0, d.x).normalized() * w * 0.5
	a += Vector3(0, 0.1, 0)
	b += Vector3(0, 0.1, 0)
	_tri(im, a - side, a + side, b + side, col)
	_tri(im, a - side, b + side, b - side, col)


## The outline of one side of a tile (the edge of a move range).
func _edge(im: ImmediateMesh, c: Vector2i, d: Vector2i, col: Color) -> void:
	if _marks != null and _marks.dug.has(c):
		_down_there(_marks.edge.bind(im, c, d, col))
		return
	var p := cell_pos(c)
	var h := CELL * 0.5
	var mid := p + Vector3(d.x, 0, d.y) * (h - 0.05)
	var along := Vector3(-d.y, 0, d.x) * h
	var a := mid - along
	var b := mid + along
	if _sloped(c):
		a.y = ground_height(a.x, a.z)
		b.y = ground_height(b.x, b.z)
	_shade(im, a, b, 0.09, col.a)
	_strip(im, a, b, 0.09, col)


## A thin dark rim under a line, so that it is still a line on snow and sand.
func _shade(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, power: float) -> void:
	_strip(im, a, b, w + 0.08, Color(0.0, 0.04, 0.08, 0.34 * power))


## Does this tile lie on the side of a hill (its marks have to lean with it)?
func _sloped(c: Vector2i) -> bool:
	return rules != null and (rules.lift.has(c) or _marks != null and _marks.dug.dents.has(c))


func _ring(im: ImmediateMesh, at: Vector3, r: float, col: Color) -> int:
	if _marks != null and r < CELL and _marks.dug.has(_marks.dug.tile(at.x, at.z)):
		_down_there(_marks.ring.bind(im, _marks.dug.tile(at.x, at.z), r, col))
		return 1
	var seg := 28
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := at + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := at + Vector3(cos(a1) * r, 0, sin(a1) * r)
		p0.y = lid(p0.x, p0.z)
		p1.y = lid(p1.x, p1.z)
		_shade(im, p0, p1, 0.07, col.a)
		_strip(im, p0, p1, 0.07, col)
	return 1


func _cross(im: ImmediateMesh, at: Vector3, r: float, col: Color) -> int:
	if _marks != null and _marks.dug.has(_marks.dug.tile(at.x, at.z)):
		_down_there(_marks.cross.bind(im, _marks.dug.tile(at.x, at.z), r, col))
		return 1
	_strip(im, at + Vector3(-r, 0.02, -r), at + Vector3(r, 0.02, r), 0.12, col)
	_strip(im, at + Vector3(-r, 0.02, r), at + Vector3(r, 0.02, -r), 0.12, col)
	return 1


## An upright shield on one side of a tile: tall and solid for full cover,
## half height for half cover.
func _shield(im: ImmediateMesh, c: Vector2i, d: Vector2i, k: int) -> int:
	# An XCOM shield icon at the tile's edge on the side of the cover, turned
	# to face the camera so it reads from any angle: full cover = a solid
	# shield, half cover = the lower half filled.
	var full := k >= 40
	var at := cell_pos(c) + Vector3(d.x, 0, d.y) * (CELL * 0.36) + Vector3(0, 0.75, 0)
	if _marks != null and _marks.dug.has(c):
		# (On the lip itself: down in the trench the ground would be before it.)
		at = cell_pos(c) + Vector3(d.x, 0, d.y) * CELL * 0.5
		at.y = _marks.top(c, d) + 0.42
	var basis := camera.global_transform.basis if camera else Basis.IDENTITY
	var rx: Vector3 = basis.x * 0.3
	var uy: Vector3 = basis.y * 0.38
	# The outline: flat top, straight sides, a point at the bottom.
	var tl := at - rx + uy
	var tr := at + rx + uy
	var mr := at + rx - uy * 0.25
	var bt := at - uy * 1.0
	var ml := at - rx - uy * 0.25
	var fill := Color(0.3, 0.78, 1.0, 0.92) if full else Color(0.55, 0.85, 1.0, 0.85)
	var mid := at
	if full:
		_tri(im, tl, tr, mr, fill)
		_tri(im, tl, mr, ml, fill)
		_tri(im, ml, mr, bt, fill)
	else:
		# Only below the middle line (a trench's 30: some way over it).
		var line := at + uy * (0.0 if k <= 20 else 0.5)
		var cl := line - rx
		var cr := line + rx
		_tri(im, cl, cr, mr, fill)
		_tri(im, cl, mr, ml, fill)
		_tri(im, ml, mr, bt, fill)
		_tri(im, tl, tr, line, Color(0.1, 0.2, 0.35, 0.45))
		_tri(im, tl, line, cl, Color(0.1, 0.2, 0.35, 0.45))
		_tri(im, tr, cr, line, Color(0.1, 0.2, 0.35, 0.45))
	var rim := Color(0.03, 0.1, 0.22, 0.95)
	var fwd: Vector3 = basis.z
	for e in [[tl, tr], [tr, mr], [mr, bt], [bt, ml], [ml, tl]]:
		_line_facing(im, e[0], e[1], 0.04, fwd, rim)
	var _u := mid
	return 1


## A line of width w in the plane facing the camera (fwd: the camera's z).
func _line_facing(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, fwd: Vector3, col: Color) -> void:
	var side := (b - a).cross(fwd)
	if side.length() < 0.0001:
		return
	side = side.normalized() * w * 0.5
	_tri(im, a - side, a + side, b + side, col)
	_tri(im, a - side, b + side, b - side, col)


# ================================================================ camera

func _update_camera() -> void:
	if landing() or aim.active():
		return          # (the landing, or the aim view, has the camera for now)
	camera.transform = camera_rest()
	if fx != null and fx.shake > 0.005:
		var t := Time.get_ticks_msec() * 0.001
		camera.position += camera.global_transform.basis * Vector3(sin(t * 61.0), sin(t * 47.0 + 1.7), 0.0) * 0.22 * fx.shake


## Where the player's camera is: so far from its spot, turned and tipped like that.
func camera_rest() -> Transform3D:
	var pitch := deg_to_rad(_cam_pitch)
	var dir := Vector3(sin(_cam_yaw) * cos(pitch), sin(pitch), cos(_cam_yaw) * cos(pitch))
	return Transform3D(Basis.looking_at(-dir, Vector3.UP), _cam_target + dir * _cam_dist)


func camera_input(event: InputEvent) -> bool:
	if landing() or aim.active():
		return false
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
			return true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_was = {}
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = maxf(8.0, _cam_dist - 1.5)
			_update_camera()
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = minf(45.0, _cam_dist + 1.5)
			_update_camera()
			return true
	elif event is InputEventMouseMotion and _dragging:
		_cam_yaw -= event.relative.x * 0.006
		_cam_pitch = clampf(_cam_pitch + event.relative.y * 0.2, 25.0, 85.0)
		_update_camera()
		return true
	return false


## Leaves make way for the men, and for the tile he points at.
func _open_crowns() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := PackedVector3Array()
	if _pointed.x >= 0 and _pointed.y >= 0 and _pointed.x < cols and _pointed.y < rows:
		at.append(cell_pos(_pointed) + Vector3(0, 0.4, 0))
	for k in _units:
		if _units[k].node.visible:
			at.append(_units[k].node.global_position + Vector3(0, 1.0, 0))
	MapLand.open_for(cam.global_position, at)


func _process(delta: float) -> void:
	if not visible:
		return
	Shards.ahead()
	_open_crowns()
	_marks_step(delta)
	if _flyby_timer > 0.0:
		_flyby_timer -= delta
		if _flyby_timer <= 0.0:
			_flyby()
			_flyby_timer = randf_range(14.0, 25.0)
	if landing() or aim.active():
		return
	_follow_step(delta)
	if fx.shake > 0.0:
		_update_camera()
	var pan := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): pan.x -= 1
	if Input.is_key_pressed(KEY_D): pan.x += 1
	if Input.is_key_pressed(KEY_W): pan.y -= 1
	if Input.is_key_pressed(KEY_S): pan.y += 1
	var turn := 0.0
	if Input.is_key_pressed(KEY_Q): turn -= 1
	if Input.is_key_pressed(KEY_E): turn += 1
	if pan != Vector2.ZERO or turn != 0.0:
		_follow = {}            # his hand on it: it stays where he puts it
		_was = {}
		var right := Vector3(cos(_cam_yaw), 0, -sin(_cam_yaw))
		var fwd := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
		_cam_target += (right * pan.x + fwd * pan.y) * delta * 14.0
		_cam_target.x = clampf(_cam_target.x, -_pan.x, _pan.x)
		_cam_target.z = clampf(_cam_target.z, -_pan.y, _pan.y)
		_cam_yaw += turn * delta * 1.5
		_update_camera()


# ================================================================ air support

## A model scaled so its longest side is length metres, nose along +Z.
static var _air_kept := {}    # aircraft stay loaded: reading one off the disk mid-fight was a hitch

static func _keep_air(paths: Array) -> void:
	for p in paths:
		if not _air_kept.has(p) and ResourceLoader.exists(p):
			_air_kept[p] = load(p)


func _air_model(paths: Array, length: float, turn_deg: float) -> Node3D:
	_keep_air(paths)
	var m := Models.load_model(paths)
	if m == null:
		return null
	var b := Models.bounds(m, Transform3D.IDENTITY)
	var big: float = max(b.size.x, max(b.size.y, b.size.z))
	var holder := Node3D.new()
	var spin := Node3D.new()
	spin.rotation_degrees.y = turn_deg
	holder.add_child(spin)
	m.scale = Vector3.ONE * (length / big)
	m.position = -b.get_center() * (length / big)
	spin.add_child(m)
	return holder


## The battle opens with a LAAT/i gunship dropping your squad off: it swoops
## in, hovers over them, then climbs away.
func _fly_in(units: Array) -> void:
	var centre := Vector3.ZERO
	var n := 0
	for u in units:
		if u.side == Game.REPUBLIC and not u.get("holding", false):
			centre += cell_pos(u.cell)
			n += 1
	if n == 0:
		return
	centre /= n
	var laat := _air_model(LAAT_MODELS, 12.0, LAAT_TURN)
	if laat == null:
		return
	_fx.add_child(laat)
	Sfx.play("laat_pass", -3.0)
	var hover := centre + Vector3(-1.5, 7.0, -6.0)
	var start := hover + Vector3(-55, 14, -25)
	var leave := hover + Vector3(-40, 35, 50)
	laat.position = start
	laat.look_at(hover, Vector3.UP, true)
	var tw := _tw()
	tw.tween_property(laat, "position", hover, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(laat, "rotation:x", deg_to_rad(-8), 1.8)
	tw.tween_interval(0.8)
	tw.tween_callback(func():
		if is_instance_valid(laat):
			laat.look_at(leave, Vector3.UP, true))
	tw.tween_property(laat, "position", leave, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(laat.queue_free)


## Every so often a pair of V-19 Torrents streak over the battlefield.
func _flyby() -> void:
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	if dir.length() < 0.1:
		dir = Vector3.RIGHT
	var side := Vector3(-dir.z, 0, dir.x)
	Sfx.play("v19_pass", -4.0 + Sfx.duck(true), 0.08, 1.2)      # (under the theme while a landing plays)
	# With ARC-170s from your factories, they take some of the passes.
	var arc := Game.fighters_total() > 0 and randf() < 0.5
	for i in 2:
		var f := _air_model(ARC170_MODELS, 7.0, ARC170_TURN) if arc else _air_model(V19_MODELS, 6.0, V19_TURN)
		if f == null:
			return
		_fx.add_child(f)
		var off := side * (i * 5.0 - 2.5) - dir * i * 4.0 + Vector3(0, 16 + i * 1.5, 0)
		var a := -dir * 90.0 + off
		var b := dir * 90.0 + off
		f.position = a
		f.look_at(b, Vector3.UP, true)
		f.rotation.z = deg_to_rad(randf_range(-20, 20))
		var tw := _tw()
		tw.tween_interval(i * 0.25)
		tw.tween_property(f, "position", b, 3.2)
		tw.tween_callback(f.queue_free)


# ================================================================ the action bar's effects

## Run f after delay seconds (battle.gd schedules the beats of a move that
## draws overwatch fire this way).
func after(delay: float, f: Callable) -> void:
	if delay <= 0.0:
		f.call()
		return
	var tw := _tw()
	tw.tween_interval(delay)
	tw.tween_callback(f)


## A word over his head: OVERWATCH, MARKED, STUNNED, RALLIED...
func call_out(u: Dictionary, text: String, delay := 0.0) -> void:
	after(delay, func():
		var v: Dictionary = _units.get(u.t.uid, {})
		if not v.is_empty() and (v.node as Node3D).visible:
			_float_text(v.node.position + Vector3(0, UNIT_HEIGHT + 1.0, 0), text, Color("ffd166")))


func face_cell(u: Dictionary, c: Vector2i) -> void:
	if _units.has(u.t.uid):
		face(u, c)


## On overwatch he crouches over his rifle, facing his cone.
func set_overwatch(u: Dictionary, on: bool, dir := 0.0, delay := 0.0) -> void:
	if on:
		fans.after(u.t.uid, delay)
	else:
		fans.until(u.t.uid, delay)
	after(delay, func():
		var v: Dictionary = _units.get(u.t.uid, {})
		if v.is_empty() or u.hp <= 0:
			return
		if v.has("fighter"):
			(v.fighter as Fighter).watch(dir if on else null)
		elif on:
			if v.rig is CityView.TankRig:
				(v.rig as CityView.TankRig).aim_at((v.node as Node3D).global_position + Vector3(cos(dir), 0, sin(dir)) * 10.0)
			else:
				v.node.rotation.y = atan2(cos(dir), sin(dir))
			v.rig.state = TrooperRig.AIM
		elif (u.get("ow", {}) as Dictionary).is_empty():
			v.rig.state = TrooperRig.IDLE)


## A droid's overwatch is over by the rules, but the hit that ends it is still on
## its way: its cone stays until watch_lost().
func watch_ends(u: Dictionary) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return
	v.watch_ends = true
	fans.until(u.t.uid, WATCH_WAITS)
	after(WATCH_WAITS, watch_lost.bind(u))


const WATCH_WAITS := 8.0      # longer than any hit takes to get there


func watch_lost(u: Dictionary) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if not v.get("watch_ends", false):
		return
	v.erase("watch_ends")
	if not (u.ow as Dictionary).is_empty():
		return
	fans.drop(u.t.uid)
	if u.hp > 0:
		set_overwatch(u, false)
		if int(u.get("stunned", 0)) == 0:
			call_out(u, "Overwatch lost", 0.45)


## A droid gets right down behind its cover, or up again.
func hunker(u: Dictionary, on: bool) -> void:
	var f := fighter(u)
	if f != null and u.hp > 0:
		f.hunkered = on
		f.settle()


## A turret changes hands: its ring takes the new side's colour.
func set_side(u: Dictionary, side: String) -> void:
	var v: Dictionary = _units.get(u.t.uid, {})
	if v.is_empty():
		return
	v.team = _ring_of(side)
	_float_text(v.node.position + Vector3(0, 2.4, 0), "Ours now", Color("6fd0ff"))
	if v.rig is TurretRig:
		(v.rig as TurretRig).set_eye(Color("6fd0ff"))


# ---------------------------------------------------------------- compounds

const WALL_H := 2.5
const WALL_LOW := 1.25         # walls on the camera side of a room are cut low (XCOM cutaway)
const WALL_COL := Color("8a8273")


## Walls, floors and doors of a droid compound (Compound.place cells). What it
## all looks like is CompoundKit's.
func _build_compound(cells: Dictionary, doors: Array) -> void:
	_mast_at = _mast_cell(cells)
	CompoundKit.build(self, _scenery, _world, cells, doors)
	for d in doors:
		_field_doors.append(_make_door(d))


## A tile people stand on inside the compound (floor, crate, terminal, vault,
## doorway).
func _room_tile(cells: Dictionary, c: Vector2i) -> bool:
	return String(cells.get(c, "")) in [".", "c", "T", "V", "D", "X"]


## A wall's height: cut low on the camera side of a room (XCOM cutaway); the
## tall walls around a vault rise into a strongroom.
func _wall_h(cells: Dictionary, c: Vector2i) -> float:
	var h := _wall_height(cells, c)
	if h < WALL_H:
		return h
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if String(cells.get(c + Vector2i(dx, dy), "")) == "V":
				return WALL_H + 0.75
	return h


func _wall_height(cells: Dictionary, c: Vector2i) -> float:
	if _cut_low(cells, c):
		return WALL_LOW
	# A corner on the camera side of the building follows the cut wall beside it
	# (so odd outlines don't leave tall posts in the way).
	if not cells.has(c + Vector2i(0, 1)):
		for d in [Vector2i.LEFT, Vector2i.RIGHT]:
			if String(cells.get(c + d, "")) == "#" and _cut_low(cells, c + d):
				return WALL_LOW
	return WALL_H


func _cut_low(cells: Dictionary, c: Vector2i) -> bool:
	return String(cells.get(c + Vector2i(0, -1), "")) in [".", "c", "T", "V"]


func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	return m


## A sliding door: two leaves in a frame, a lamp over it (amber = automatic,
## green = jammed open, red = locked).
func _make_door(d: Dictionary) -> Dictionary:
	var holder := Node3D.new()
	holder.position = cell_pos(d.cell)
	var across: bool = d.get("across_x", true)
	holder.rotation.y = 0.0 if across else PI / 2
	_scenery.add_child(holder)
	var lab := _lab_door(d, holder)
	if not lab.is_empty():
		return lab
	var leaf_mat := Models.mat(Color("5d5a52") if not d.vault else Color("4a3a36"), 0.55, 0.45)
	var frame_mat := Models.mat(WALL_COL.darkened(0.15), 0.4, 0.6)
	var h := 2.3
	for sx in [-1, 1]:
		var f := _box(Vector3(0.16, h + 0.25, 0.46), frame_mat)
		f.position = Vector3(sx * CELL * 0.5, (h + 0.25) / 2.0, 0)
		holder.add_child(f)
	var top := _box(Vector3(CELL, 0.25, 0.46), frame_mat)
	top.position = Vector3(0, h + 0.12, 0)
	holder.add_child(top)
	var left := _box(Vector3(CELL * 0.5, h, 0.16), leaf_mat)
	left.position = Vector3(-CELL * 0.25, h / 2.0, 0)
	holder.add_child(left)
	var right := _box(Vector3(CELL * 0.5, h, 0.16), leaf_mat)
	right.position = Vector3(CELL * 0.25, h / 2.0, 0)
	holder.add_child(right)
	var lamp := _door_lamp(holder, h + 0.25, 0.26)
	var light := OmniLight3D.new()
	light.omni_range = 3.5
	light.light_energy = 0.6
	light.position = Vector3(0, h + 0.1, 0.5)
	holder.add_child(light)
	return {"left": left, "right": right, "lamp": lamp, "light": light, "open": false, "state": ""}


## The science lab's door (Desant_Art), its frame stretched to the tile and the
## wall's height; a vault door's leaves are rust red.
func _lab_door(d: Dictionary, holder: Node3D) -> Dictionary:
	var door := EnvProps.prop("lab", "Door", Color(0.72, 0.7, 0.66))
	if door == null:
		return {}
	var inner := door.get_child(0) as Node3D
	var left := inner.get_node_or_null("LeafL") as Node3D
	var right := inner.get_node_or_null("LeafR") as Node3D
	if left == null or right == null:
		door.free()
		return {}
	var s := EnvProps.size_of(door)
	var h := 2.45
	door.scale = Vector3(CELL / maxf(s.x, 0.01), h / maxf(s.y, 0.01), 0.3 / maxf(s.z, 0.01))
	holder.add_child(door)
	# (its frame in the building's own steel, not the pack's yellow)
	var frame := inner.get_node_or_null("Frame") as MeshInstance3D
	if frame != null:
		frame.material_override = CompoundKit.mat(_world, "frame")
	for leaf in [left, right]:
		CompoundKit.scuff(leaf, Color(0.84, 0.46, 0.4) if d.vault else Color(1.0, 0.93, 0.87))
	# The leaves drop into the floor (the walls beside them are cut low, a leaf
	# that slid aside stood out over them). Theirs is the door's own, unscaled space.
	var drop := s.y * 1.02
	# Its lamp says whether it opens: a strip of light in a steel housing, seen
	# from both sides and from above.
	var k := CompoundKit.Kit.new()
	k.level(-h, 0.2)
	k.box(CompoundKit.mat(_world, "trim"), Vector3(0, h + 0.06, 0), Vector3(CELL * 0.46, 0.16, 0.30), 0.9)
	k.commit(holder)
	var lamp := _door_lamp(holder, h + 0.143, 0.153)
	var light := OmniLight3D.new()
	light.omni_range = 3.5
	light.light_energy = 0.6
	light.position = Vector3(0, h - 0.1, 0.5)
	holder.add_child(light)
	return {"left": left, "right": right, "lamp": lamp, "light": light, "open": false, "state": "",
		"rest_l": left.position.y, "rest_r": right.position.y, "drop": drop}


## A door's lamp: a tube along the top of its housing and one down each side.
## Gives back their paint (LampKit.own), which says how the door stands.
func _door_lamp(holder: Node3D, y: float, deep: float) -> Array:
	var paint := LampKit.own(Color("ffb347"), 1.7)
	LampKit.on(holder, Vector3(CELL * 0.38, 0.012, 0.055), Vector3(0, y, 0), paint, 1.4, {"out": Vector3.UP, "throw": 0.0})
	for s: float in [-1.0, 1.0]:
		LampKit.on(holder, Vector3(CELL * 0.38, 0.05, 0.012), Vector3(0, y - 0.073, s * deep), paint, 1.4, {"out": Vector3(0, 0, s), "throw": 0.0})
	return paint


func _set_field_doors(open: Array, states: Array) -> void:
	for i in mini(open.size(), _field_doors.size()):
		var d: Dictionary = _field_doors[i]
		var st: String = states[i] if i < states.size() else "auto"
		if d.state != st:
			d.state = st
			var col: Color = {"open": Color("7dff9a"), "locked": Color("ff4a3a")}.get(st, Color("ffb347"))
			for m: ShaderMaterial in d.lamp:
				m.set_shader_parameter("tint", col)
			d.light.light_color = col
		if d.open == open[i]:
			continue
		d.open = open[i]
		solid.let_through(d.left, open[i])
		solid.let_through(d.right, open[i])
		if d.get("blown", false):
			continue             # its leaves lie on the floor (MissionView.breach)
		var tw := _tw().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if d.has("drop"):
			tw.tween_property(d.left, "position:y", float(d.rest_l) - (float(d.drop) if open[i] else 0.0), 0.4)
			tw.tween_property(d.right, "position:y", float(d.rest_r) - (float(d.drop) if open[i] else 0.0), 0.4).set_delay(0.04)
		else:
			tw.tween_property(d.left, "position:x", -CELL * (0.68 if open[i] else 0.25), 0.3)
			tw.tween_property(d.right, "position:x", CELL * (0.68 if open[i] else 0.25), 0.3)
		if visible and (open[i] or i < _door_open.size()):
			Sfx.play_at("field_door", d.left, 0.0 if open[i] else -5.0, 0.03, 1.0 if open[i] else 0.9)


# ---------------------------------------------------------------- props

## A terminal, a supply locker or a prisoner in his cell.
func _make_prop(p: Dictionary) -> Node3D:
	if String(p.kind) == "poi":
		return null      # deck consoles are the deck's own marks
	var root := Node3D.new()
	root.position = cell_pos(p.cell)
	_scenery.add_child(root)
	var tag := ""
	var icon := "use"
	var col := Color("6fd0ff")
	match String(p.kind):
		"terminal":
			root.add_child(FieldTerminal.build(_world))     # its screens face the camera
			tag = "Computer core" if String(p.get("term", "")) == "core" else "Terminal"
		"locker":
			var k := EnvProps.kit("Prop_Chest")
			if k != null:
				EnvProps.fit_height(k, 1.0)
				CompoundKit.scuff(k, Color(0.92, 0.9, 0.84))
				root.add_child(k)
			else:
				var b2 := _box(Vector3(1.1, 0.9, 0.7), Models.mat(Color("5b5446"), 0.4, 0.6))
				b2.position.y = 0.45
				root.add_child(b2)
			tag = "Locker"
			icon = "crate"
			col = Color("ffd166")
		"captive":
			var rig := TrooperRig.create(UNIT_HEIGHT, Game.FACTION_COLOR[Game.REPUBLIC], TrooperRig.look_for(p.t), false)
			rig.anim_set = "loco"
			rig.state = TrooperRig.CROUCH
			rig.name = "Rig"
			root.add_child(rig)
			root.rotation.y = PI / 2
			# The droids' laser cage around him.
			var cage := EnvProps.scene_part("field/prison_cell.glb", "prison_cell")
			if cage != null:
				cage.name = "Cage"
				root.add_child(cage)
				var bars := cage.find_child("Lasers", true, false) as Node3D
				if bars != null and dark_place():
					bars.visible = false
			# (No model: a glow in the shape of one.)
			var cell := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.75
			cyl.bottom_radius = 0.75
			cyl.height = 2.2
			cell.mesh = cyl
			var m := Models.glow(Color("ff5a3a"), 0.22)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			cell.material_override = m
			cell.position.y = 1.1
			cell.name = "Cell"
			if cage != null:
				cell.free()
			else:
				root.add_child(cell)
			tag = "Prisoner"
			icon = "person"
			col = Color("7dff9a")
	root.set_meta("place", {"id": root.get_instance_id(), "cell": p.cell, "text": tag, "icon": icon, "col": col,
		"up": {"terminal": 1.6, "locker": 1.1}.get(String(p.kind), 2.5)})
	return root


## A terminal or locker that's been used goes dim.
func prop_used(i: int) -> void:
	if i < 0 or i >= _props.size() or _props[i] == null:
		return
	var n: Node3D = _props[i]
	(n.get_meta("place") as Dictionary).used = true
	FieldTerminal.off(n)


## Has the job before this one cut the power here (Operation)? No lamps then, and
## no lasers.
func dark_place() -> bool:
	return rules != null and rules.air != null and rules.air.blackout


## The prisoner is cut loose: his cell drops and he becomes one of your units.
func free_captive(i: int, u: Dictionary, by := {}) -> void:
	if i >= 0 and i < _props.size() and _props[i] != null:
		var n: Node3D = _props[i]
		var cage := n.get_node_or_null("Cage") as Node3D
		solid.drop(n)
		if cage != null:
			# The lasers flicker and die; the empty cage stays where it is.
			cage.reparent(_scenery)
			var bars := cage.find_child("Lasers", true, false) as Node3D
			var off := _tw()
			for k in 0 if dark_place() else 3:
				off.tween_callback(func(): bars.visible = false).set_delay(0.09)
				off.tween_callback(func(): bars.visible = true).set_delay(0.06)
			off.tween_callback(func():
				bars.visible = false
				solid.add(cage)).set_delay(0.12)
		var cell := n.get_node_or_null("Cell") as MeshInstance3D
		if cell:
			var tw := _tw()
			tw.tween_property(cell, "scale", Vector3(1, 0.01, 1), 0.4)
			tw.tween_callback(n.queue_free)
		else:
			n.queue_free()
		_props[i] = null
	_add_unit(u)
	var v: Dictionary = _units[u.t.uid]
	v.node.rotation.y = PI / 2
	if _units.has(by.get("t", {}).get("uid")):
		var way: Vector3 = _units[by.t.uid].node.position - v.node.position
		v.node.rotation.y = atan2(way.x, way.z)
	if fighter(u) != null:
		fighter(u).place()
		fighter(u).perform("rescue/pulled_up", 1.25)      # they haul him to his feet
	_float_text(v.node.position + Vector3(0, 2.4, 0), "Freed", Color("7dff9a"))
	grunt(u, "relief", 0.0, 0.3)


# ---------------------------------------------------------------- grenades and gunships

## A thermal detonator: lobbed from his hand, then the blast over the 3x3.
## hits: [{u, dmg, killed}]. Returns how long it takes.
func grenade(u: Dictionary, c: Vector2i, _cells: Array, hits: Array) -> float:
	var v: Dictionary = _units[u.t.uid]
	var to := cell_pos(c) + Vector3(0, 0.12, 0)
	var f := fighter(u)
	var from0: Vector3 = v.node.position + Vector3(0, 1.6, 0)
	var flight := clampf(0.45 + from0.distance_to(to) * 0.045, 0.5, 0.95)
	var high := over_lip(from0, to, 0.7 + from0.distance_to(to) * 0.17)
	flight *= sqrt(high / (0.7 + from0.distance_to(to) * 0.17))
	Sfx.play_at("grenade_arm", v.node)
	var let_go := func(from: Vector3):
		grunt(u, "heave")
		var ball := _detonator()
		_fx.add_child(ball)
		ball.position = from
		var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		var tw := _tw()
		tw.bind_node(ball)
		tw.tween_method(func(t: float):
			var p := from.lerp(to, t)
			p.y += sin(t * PI) * (high + (from.distance_to(to) - from0.distance_to(to)) * 0.17)
			ball.position = p
			ball.rotate(spin, 0.35), 0.0, 1.0, flight)
		# It drops, bounces once, and goes off.
		tw.tween_callback(func(): Sfx.play_at("grenade_bounce", ball))
		tw.tween_method(func(t: float):
			ball.position = to + (to - from).normalized() * Vector3(1, 0, 1) * 0.35 * t + Vector3(0, sin(t * PI) * 0.22, 0), 0.0, 1.0, 0.24)
		tw.tween_callback(func():
			ball.queue_free()
			_blast(to, Color("ffb347"), 1.0)
			_blown(to, hits))
	var lead := 0.0
	if f != null and f.moves:
		lead = f.throw(to, let_go)
	else:
		face(u, c)
		let_go.call(from0)
	return lead + flight + 0.24 + 1.0


## How high something has to be thrown to come down in a trench and not in the
## wall before it: `high` at the least, over the straight line at its middle.
func over_lip(from: Vector3, to: Vector3, high: float) -> float:
	var dug := trenches()
	if dug == null or not dug.has(dug.tile(to.x, to.z)):
		return high
	var way := Vector3(from.x - to.x, 0.0, from.z - to.z)
	var far := way.length()
	for i in range(1, int(far / 0.1)):
		var p := to + way * (i * 0.1 / far)
		if not dug.has(dug.tile(p.x, p.z)):
			var t := 1.0 - (i * 0.1 + 0.15) / far
			return clampf((lid(p.x, p.z) + 0.55 - lerpf(from.y, to.y, t)) / maxf(0.15, sin(t * PI)), high, high + 5.0)
	return high


## A thermal detonator: a steel ball with a red light round its middle.
func _detonator() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.062
	sp.height = 0.124
	sp.radial_segments = 16
	sp.rings = 8
	m.mesh = sp
	m.material_override = Models.mat(Color("aab2bc"), 0.7, 0.35)
	n.add_child(m)
	var band := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.0645
	cy.bottom_radius = 0.0645
	cy.height = 0.02
	cy.radial_segments = 16
	band.mesh = cy
	band.material_override = Models.glow(Color("ff3a2a"), 1.0)
	n.add_child(band)
	return n


## A LAAT runs along a row at rooftop height, its guns walking down the line.
func strafe(cells: Array, hits: Array) -> float:
	if cells.is_empty():
		return 0.0
	var a := cell_pos(cells[0])
	var b := cell_pos(cells[-1])
	var dir := (b - a)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.RIGHT
	var start := a - dir * 40.0 + Vector3(0, 9, 0)
	var end := b + dir * 40.0 + Vector3(0, 12, 0)
	var laat := _air_model(LAAT_MODELS, 12.0, LAAT_TURN)
	var run := 2.4
	if laat != null:
		_fx.add_child(laat)
		laat.position = start
		laat.look_at(end, Vector3.UP, true)
		Sfx.play("laat_pass", -2.0)
		var tw := _tw()
		tw.tween_property(laat, "position", end, run)
		tw.tween_callback(laat.queue_free)
	# The guns: a heavy bolt on every tile, in order, out of her nose. She opens
	# up well short of the first one and is all but over the last.
	HeavyBolt.warm(camera)
	var way := Vector2(end.x - start.x, end.z - start.z).length()
	var last := 0.0
	for i in cells.size():
		var to := cell_pos(cells[i])
		var short := lerpf(23.0, 9.0, float(i) / maxi(1, cells.size() - 1))
		last = maxf(last, run * ((to - a).dot(dir) + 40.0 - short) / way)
		after(last, func():
			if i == 0 and is_instance_valid(laat):
				Sfx.play_at("gunship_guns", laat)
			var at := to + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3))
			var gun := laat.to_global(LAAT_GUN * Vector3(1 if i % 2 == 0 else -1, 1, 1)) if is_instance_valid(laat) else to - dir * short + Vector3(0, 9, 0)
			HeavyBolt.muzzle(fx, gun, (at - gun).normalized(), false, 0.3, laat)
			heavy_bolt(gun, at))
	after(last + 0.6, func():
		_blown((a + b) * 0.5, hits))
	return last + 1.1


## A Separatist gun turret: a squat base, a head that turns, twin barrels, a
## red eye. (Built from simple shapes when the model isn't there.)
class TurretRig extends Node3D:
	var state := 0
	var _head: Node3D
	var _eye: MeshInstance3D
	var _kick := 0.0

	var _head_rest := Vector3.ZERO
	var _kick_dist := 0.12

	func _ready() -> void:
		if _build_model():
			return
		var metal := Models.mat(Color("7b7466"), 0.5, 0.5)
		var dark := Models.mat(Color("3e3b36"), 0.55, 0.45)
		var base := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.45
		cyl.bottom_radius = 0.7
		cyl.height = 0.6
		base.mesh = cyl
		base.material_override = dark
		base.position.y = 0.3
		add_child(base)
		var neck := MeshInstance3D.new()
		var nc := CylinderMesh.new()
		nc.top_radius = 0.22
		nc.bottom_radius = 0.3
		nc.height = 0.5
		neck.mesh = nc
		neck.material_override = metal
		neck.position.y = 0.85
		add_child(neck)
		_head = Node3D.new()
		_head.position.y = 1.25
		add_child(_head)
		var hb := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.75, 0.45, 0.85)
		hb.mesh = box
		hb.material_override = metal
		_head.add_child(hb)
		for sx in [-0.17, 0.17]:
			var barrel := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.06
			bc.bottom_radius = 0.07
			bc.height = 1.1
			barrel.mesh = bc
			barrel.material_override = dark
			barrel.rotation.x = PI / 2
			barrel.position = Vector3(sx, 0.0, 0.85)
			_head.add_child(barrel)
		_eye = MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.09
		es.height = 0.18
		_eye.mesh = es
		_eye.material_override = Models.glow(Color("ff3a2a"), 1.0)
		_eye.position = Vector3(0, 0.12, 0.43)
		_head.add_child(_eye)

	## The DF.9 turret (judpro): the column fits the tile, the head kicks back when
	## it fires, and a lamp on the head shows whose it is.
	func _build_model() -> bool:
		var m := EnvProps.prop("turret", "Turret")
		if m == null:
			return false
		CompoundKit.scuff(m, Color(0.74, 0.69, 0.62))
		var size := EnvProps.size_of(m)
		m.scale = Vector3.ONE * (1.55 / maxf(size.x, 0.01))
		# The barrel made the piece off-centre: stand the column on the tile.
		var inner := m.get_child(0) as Node3D
		inner.position = Vector3(0, inner.position.y, 0)
		add_child(m)
		_head = inner.get_node_or_null("Head") as Node3D
		if _head == null:
			return true
		_head_rest = _head.position
		_kick_dist = 0.25
		_eye = MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.11
		es.height = 0.22
		_eye.mesh = es
		_eye.material_override = Models.glow(Color("ff3a2a"), 1.0)
		_eye.position = Vector3(0, 0.58, 0.6)
		_head.add_child(_eye)
		return true

	func set_eye(c: Color) -> void:
		if _eye:
			_eye.material_override = Models.glow(c, 1.0)

	func recoil() -> void:
		_kick = 1.0

	func play_death() -> bool:
		return false

	func _process(delta: float) -> void:
		_kick = move_toward(_kick, 0.0, delta * 5.0)
		if _head:
			_head.position = _head_rest - Vector3(0, 0, _kick * _kick_dist)
