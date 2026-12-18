extends Node3D

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## The command room: you stand at a holotable that projects the galaxy
## (see holo_map.gd). Click one of your ships, then any world to set a course;
## fleets take a few turns to get there. Click one of your worlds to open its
## build slots.
##
## Your own models go in assets/models/ (see README). If a file is missing a
## simple placeholder is built instead.

signal army_requested
signal armoury_requested
signal dev_requested
signal help_requested
signal logistics_requested
signal talk_requested(pid: String)
signal cast_talk_requested(id: String)   # talk to a story clone in the hub
signal story_requested
signal space_requested(key: String)
signal defence_requested(pid: String)
signal ship_requested(id: int)
signal import_requested
signal planet_requested(pid: String)

const HOLOTABLE_MODELS := ["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"]
const TROOPER_HEIGHT := 1.8   # troopers in the room are scaled to this many metres
const HOLO_Y := 1.30          # height of the projected map
const HOLO_BLUE := Color(0.35, 0.75, 1.0)
const ZOOM_MIN := 0.35
const ZOOM_MAX := 3.6

var holo: HoloMap
var selected_planet := "":
	set(v):
		selected_planet = v
		if holo:
			holo.selected_planet = v
var selected_army := {}:
	set(v):
		selected_army = v
		if holo:
			holo.selected_army = v

var _camera: Camera3D
var _yaw := 0.0
var _pitch := 52.0
var _distance := 3.0
var _focus := Vector3.ZERO    # point on the map (holo-local) the camera looks at
var _intro_playing := false
var _dragging := false
var _panning := false
var _time := 0.0
var _hum: AudioStreamPlayer
var _beep_timer := 5.0
var _dressing := {}

# HUD
var _turn_label: Label
var _forecast: ResourceForecast
var _forecast_hover := false
var _forecast_out := 0.0
var _credits_label: Label
var _supplies_btn: Button
var _dock_label: Label
var _panel_title: Label
var _panel_body: RichTextLabel
var _army_list: VBoxContainer
var _open_btn: Button
var _recruit_btn: Button
var _cancel_btn: Button
var _hint: Label
var _toast: Label
var _toast_time := 0.0
var _end_btn: Button
var _progress: Control
var _pause_panel: PanelContainer
var _drag_moved := 0.0
var _capture_lbl: Label
var _sec_tick := 0.0
var _pause_box: VBoxContainer
var _layer: CanvasLayer
var _crew := {}            # story clone id -> their TrooperRig in the hub
var _tag: TalkTag
var _hover_crew := ""


func _ready() -> void:
	_build_room()
	holo = HoloMap.new()
	holo.position = Vector3(0, HOLO_Y, 0)
	add_child(holo)
	_build_hud()
	Game.changed.connect(refresh)
	Game.message.connect(toast)
	visibility_changed.connect(func(): _layer.visible = visible)
	_layer.visible = visible
	refresh()


# ================================================================ room

func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2a3850")
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var holo_light := OmniLight3D.new()
	holo_light.light_color = HOLO_BLUE
	holo_light.light_energy = 1.0
	holo_light.omni_range = 5.0
	holo_light.position = Vector3(0, HOLO_Y, 0)
	add_child(holo_light)

	var top := SpotLight3D.new()
	top.light_color = Color("ffd9b0")
	top.light_energy = 1.4
	top.spot_range = 8.0
	top.spot_angle = 50.0
	top.position = Vector3(0, 5, 0)
	top.rotation_degrees = Vector3(-90, 0, 0)
	add_child(top)

	_dressing = RoomDressing.build(self)
	_hum = Sfx.loop("room_hum", self)

	var table := Models.load_model(HOLOTABLE_MODELS)
	if table == null:
		table = _placeholder_table()
	add_child(table)

	# Two troopers at the table: one leaning over the map, one standing back
	# with his arms crossed. Your side (front) stays open.
	var leaner := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "", false)
	leaner.pose = "lean"
	leaner.position = Vector3(-1.24, 0.08, -1.24)
	add_child(leaner)
	leaner.look_at(Vector3(0, leaner.position.y, 0), Vector3.UP, true)
	_crew["chime"] = leaner     # Chime leans over the map, dreaming of the front
	var watcher := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "clone_officer", false)
	watcher.pose = "behind"
	watcher.position = Vector3(2.6, 0.08, -1.3)
	add_child(watcher)
	watcher.look_at(Vector3(0, watcher.position.y, 0), Vector3.UP, true)
	_crew["minks"] = watcher
	# A third one in the back, idly working one of the wall consoles.
	var a := TAU / RoomDressing.SIDES
	var to_wall := Vector3(-sin(a), 0, -cos(a))
	var tech := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "", false)
	tech.pose = "console"
	tech.position = to_wall * (RoomDressing.RADIUS - 1.15)
	add_child(tech)
	tech.look_at(tech.position + to_wall, Vector3.UP, true)
	_crew["vale"] = tech
	# The medic (327th medic model) checks his datapad by the far wall.
	var a2 := TAU / RoomDressing.SIDES * 3.0
	var to_wall2 := Vector3(-sin(a2), 0, -cos(a2))
	var medic := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "clone_medic", false)
	medic.pose = "check"
	medic.position = to_wall2 * (RoomDressing.RADIUS - 1.4)
	add_child(medic)
	medic.look_at(Vector3(0, medic.position.y, 0), Vector3.UP, true)
	_crew["pike"] = medic
	# A pilot waiting for orders, and an ARC trooper keeping watch.
	var a3 := -TAU / RoomDressing.SIDES * 3.0
	var to_wall3 := Vector3(-sin(a3), 0, -cos(a3))
	var pilot := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "clone_pilot", false)
	pilot.pose = "check"
	pilot.position = to_wall3 * (RoomDressing.RADIUS - 1.4)
	add_child(pilot)
	pilot.look_at(Vector3(0, pilot.position.y, 0), Vector3.UP, true)
	_crew["hunker"] = pilot
	var a4 := -TAU / RoomDressing.SIDES * 1.5
	var to_wall4 := Vector3(-sin(a4), 0, -cos(a4))
	var arc := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, "clone_arc", false)
	arc.pose = "behind"
	arc.position = to_wall4 * (RoomDressing.RADIUS - 1.2)
	add_child(arc)
	arc.look_at(Vector3(0, arc.position.y, 0), Vector3.UP, true)
	_crew["rook"] = arc
	# The rest of the tutorial squad (Casper: they disappear if they die).
	for e in [["tessek", -2.15, "check", "clone_arf", 1.3], ["sully", 2.1, "behind", "", 1.25], ["torque", 0.55, "console", "", 1.15]]:
		var ang: float = TAU / RoomDressing.SIDES * float(e[1])
		var wall := Vector3(-sin(ang), 0, -cos(ang))
		var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, String(e[3]), false)
		rig.pose = e[2]
		rig.position = wall * (RoomDressing.RADIUS - float(e[4]))
		add_child(rig)
		if e[2] == "console":
			rig.look_at(rig.position + wall, Vector3.UP, true)
		else:
			rig.look_at(Vector3(0, rig.position.y, 0), Vector3.UP, true)
		_crew[e[0]] = rig
	Game.changed.connect(_refresh_crew)
	_refresh_crew()

	_camera = Camera3D.new()
	_camera.fov = 50
	_camera.near = 0.02
	add_child(_camera)
	_update_camera()


func _placeholder_table() -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderHolotable"
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.8
	cyl.height = 0.95
	base.mesh = cyl
	base.position.y = 0.475
	base.material_override = _mat(Color("2b3442"), 0.6, 0.4)
	root.add_child(base)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.45
	disc.bottom_radius = 1.4
	disc.height = 0.08
	top.mesh = disc
	top.position.y = 0.99
	top.material_override = _mat(Color("1d2430"), 0.7, 0.35)
	root.add_child(top)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.32
	torus.outer_radius = 1.38
	ring.mesh = torus
	ring.position.y = 1.035
	ring.material_override = _glow(HOLO_BLUE, 1.0)
	root.add_child(ring)
	# Light cone of the projector.
	var cone := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.35
	c.bottom_radius = 1.3
	c.height = HOLO_Y - 1.04
	c.cap_top = false
	c.cap_bottom = false
	cone.mesh = c
	cone.position.y = 1.04 + c.height / 2
	cone.material_override = _glow(HOLO_BLUE, 0.06)
	root.add_child(cone)
	return root


func _placeholder_trooper(col: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderTrooper"
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 1.45
	body.mesh = cap
	body.position.y = 0.73
	body.material_override = _mat(Color("b9c0cb"), 0.05, 0.8)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.15
	sph.height = 0.3
	head.mesh = sph
	head.position.y = 1.6
	head.material_override = _mat(col, 0.1, 0.4)
	root.add_child(head)
	var visor := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.2, 0.04, 0.05)
	visor.mesh = bx
	visor.position = Vector3(0, 1.62, 0.13)
	visor.material_override = _mat(Color("0b0f17"), 0.0, 0.2)
	root.add_child(visor)
	return root



# ================================================================ map

func refresh() -> void:
	if holo == null:
		return
	if not selected_army.is_empty() and not selected_army in Game.armies:
		selected_army = {}
	holo.refresh()
	_refresh_hud()
	_wrap_buttons(_army_list)


## What the pilot says when you right-click these buttons (by label start).
const HELP := {
	"PASS THROUGH": "Keep flying through this system. Slow in hostile space, and patrols may stop and search an upgraded ship.",
	"SCOUT": "Small ships only. Fly low and gather intel: the longer you stay, the more you learn, and the likelier you get spotted.",
	"SIEGE": "Attack the world. Stage 1 is a space battle, stage 2 landing your troops, then you hold it against their counter-attack.",
	"⚙ SHIP": "Open the ship manager: modules, paint, crew, tactics and reputation.",
	"FORM FLEET": "Group every ship here into one fleet so they fly and fight together.",
	"LEAVE FLEET": "Take this ship out of its fleet.",
	"⚔ BATTLE": "Land a detachment and fight the ground battle for this world.",
	"⚔ SPACE BATTLE": "Open the space battle map. It keeps running even when you're not watching.",
	"◈ DEFENCE PLAN": "Set where your ships wait, their formation and what your orbital batteries shoot when this world is attacked.",
	"OPEN PLANET": "Open the world view: buildings, slots, upkeep and how the people feel about you.",
	"☰ ARMY": "Your order of battle, ships and promotions.",
	"GALAXY": "Zoom the holotable out to the whole galaxy.",
	"◎ FOCUS": "Zoom back to your home world.",
	"SYNC": "Re-read your clone army tracker export. New troopers ship in through your Docks.",
	"PAUSE": "Freeze the war. One pause a week, as long as you like.",
	"GHOST CLOAK": "Dark-market cloak: invisible to every scope for an hour, once a day.",
	"STOP SCOUTING": "Pull your scout out before it gets spotted.",
	"TAKE BOUNTY": "Hunt a target for this station. Pays credits and raises your standing with the traders.",
	"DEV": "Developer only: speeds up the war clock (1x, 2x, 5x, 10x).",
}


## Long button labels wrap instead of pushing the side panel off screen.
## Buttons in a row share the row's width (without this they shrink to nothing).
func _wrap_buttons(n: Node) -> void:
	for c in n.get_children():
		if c is Button:
			_add_help(c)
			c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.custom_minimum_size.x = 0
			if n is HBoxContainer:
				c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				c.custom_minimum_size.x = 64
		_wrap_buttons(c)


func _add_help(c: Button) -> void:
	if c.has_meta("help"):
		return
	for k in HELP:
		if c.text.begins_with(k):
			c.set_meta("help", HELP[k])
			return


## Developer fast-forward (temporary): cycles 1x, 2x, 5x, 10x.
func _dev_speed(dev: Button) -> void:
	var k: float = Game.cycle_dev_speed()
	dev.text = "DEV %dx" % int(k)
	dev.add_theme_color_override("font_color", UITheme.TEXT if k == 1.0 else Color("ff6b5b"))
	toast("Developer speed: the war clock now runs %dx." % int(k) if k > 1.0 else "Developer speed off: back to real time.")


func _can_move() -> bool:
	return Game.phase == "campaign" and not selected_army.is_empty() \
		and selected_army.faction == Game.REPUBLIC and selected_army.planet != "" \
		and selected_army in Game.armies


func _process(delta: float) -> void:
	_time += delta
	if _hum:
		_hum.stream_paused = not visible
	if not visible:
		return
	# Now and then the console trooper's station chirps.
	_beep_timer -= delta
	if _beep_timer <= 0.0:
		_beep_timer = randf_range(7.0, 16.0)
		Sfx.play("console_beeps", -12.0, 0.15)
	holo.position.y = HOLO_Y + sin(_time * 1.3) * 0.004
	_hover_hub()
	_update_clock()
	RoomDressing.animate(_dressing, _time)
	if _toast_time > 0:
		_toast_time -= delta
		_toast.modulate.a = clamp(_toast_time, 0.0, 1.0)
	if _intro_playing or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var orbit := 0.0
	if Input.is_key_pressed(KEY_Q):
		orbit -= 1
	if Input.is_key_pressed(KEY_E):
		orbit += 1
	var pan := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if orbit != 0:
		_yaw += orbit * delta * 1.2
	if pan != Vector2.ZERO:
		_pan(pan * delta * (0.3 + _distance * 0.35))
	if orbit != 0 or pan != Vector2.ZERO:
		_update_camera()


func _pan(v: Vector2) -> void:
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	_focus += right * v.x + fwd * v.y
	var lim := HoloMap.RADIUS
	_focus.x = clamp(_focus.x, -lim, lim)
	_focus.z = clamp(_focus.z, -lim, lim)


func make_camera_current() -> void:
	_camera.make_current()


func _update_camera() -> void:
	if _camera == null or holo == null:
		return
	var pitch := deg_to_rad(_pitch)
	var target := holo.global_transform * Vector3(_focus.x, -0.03, _focus.z)
	var dir := Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))
	_camera.position = target + dir * _distance
	_camera.look_at(target)


## Where you are: Mixoo-1 in deep space, or your home world once you have one.
func home_focus() -> Vector3:
	if Game.phase == "campaign" and Game.planets.has(Game.HOME):
		return holo.planet_pos(Game.HOME)
	var m := Game.mixoo_ship()
	if not m.is_empty():
		return holo.ship_target(m)
	return Vector3.ZERO


func focus_on(to: Vector3, dist: float = 0.9) -> void:
	var from := _focus
	var d0 := _distance
	var tw := create_tween()
	tw.tween_method(func(t: float):
		_focus = from.lerp(Vector3(to.x, 0, to.z), t)
		_distance = lerpf(d0, dist, t)
		_update_camera(), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func focus_home() -> void:
	focus_on(home_focus())


## Zoom right out to see the whole galaxy.
func show_galaxy() -> void:
	focus_on(Vector3.ZERO, 3.2)


# ================================================================ story moments

## Walk up to the table: the camera starts back in the room, swoops in,
## the holo-map flickers on, then it zooms to where you are.
func play_intro() -> void:
	_intro_playing = true
	_layer.visible = false
	holo.scale = Vector3(1, 0.02, 1)
	_focus = Vector3.ZERO
	_set_view(-0.9, 16.0, 5.0)
	var home := home_focus()
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float): _set_view(lerpf(-0.9, 0.0, t), lerpf(16.0, 58.0, t), lerpf(5.0, 3.2, t)), 0.0, 1.0, 2.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(holo, "scale", Vector3.ONE, 0.7).set_delay(1.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_method(func(t: float):
		_focus = Vector3(home.x, 0, home.z) * t
		_distance = lerpf(3.2, 0.9, t)
		_update_camera(), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(func():
		_intro_playing = false
		_layer.visible = visible)


## Mixoo-1 flies from deep space to Anaxes with the camera following,
## then calls done.
func play_travel(done: Callable) -> void:
	visible = true
	make_camera_current()
	refresh()
	_intro_playing = true
	_layer.visible = false
	var m := Game.mixoo_ship()
	var start := holo.ship_target(m)
	var goal := holo.planet_pos(Game.HOME) + Vector3(HoloMap.SHIP_ORBIT.mixoo, 0.02, 0)
	holo.travel_pos = start
	_focus = Vector3(start.x, 0, start.z)
	_set_view(0.3, 40.0, 1.0)
	toast("Setting course for %s…" % Game.planets[Game.HOME].name)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		holo.travel_pos = start.lerp(goal, t)
		_focus = Vector3(holo.travel_pos.x, 0, holo.travel_pos.z)
		_set_view(lerpf(0.3, 0.0, t), lerpf(40.0, 55.0, t), lerpf(1.0, 0.8, t)), 0.0, 1.0, 4.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.4)
	tw.tween_callback(func():
		holo.travel_pos = null
		_intro_playing = false
		_layer.visible = visible
		done.call())


func _set_view(yaw: float, pitch: float, distance: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_distance = distance
	_update_camera()


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _intro_playing:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
			if event.pressed:
				_drag_moved = 0.0
			elif _drag_moved < 6.0:
				deselect()   # a right click (not a drag) lets go of the ship
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = max(ZOOM_MIN, _distance * 0.9)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = min(ZOOM_MAX, _distance / 0.9)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _hover_crew != "":
			cast_talk_requested.emit(_hover_crew)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var army_id := holo.army_at(_camera, event.position)
			if army_id != -1:
				click_army(army_id)
				get_viewport().set_input_as_handled()
				return
			var pid := holo.planet_at(_camera, event.position)
			if pid != "":
				if event.double_click and _can_open(pid):
					planet_requested.emit(pid)
				else:
					click_planet(pid)
				get_viewport().set_input_as_handled()
			else:
				deselect()   # clicked empty space
	elif event is InputEventMouseMotion and _dragging:
		_drag_moved += event.relative.length()
		_yaw -= event.relative.x * 0.006
		_pitch = clamp(_pitch + event.relative.y * 0.15, 20.0, 88.0)
		_update_camera()
	elif event is InputEventMouseMotion and _panning:
		_pan(-event.relative * 0.0012 * _distance)
		_update_camera()


## Story clones killed in battle are gone from the hub.
func _refresh_crew() -> void:
	for id in _crew:
		(_crew[id] as Node3D).visible = not Game.cast_dead(id)


## Hovering a story clone in the hub: their name tag and message icon.
func _hover_hub() -> void:
	if _tag == null or _camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var best := ""
	var bd := 40.0
	var head := Vector2.ZERO
	var over := get_viewport().gui_get_hovered_control()
	if Game.phase in ["campaign", "travel"] and (over == null or over == _tag):
		for id in _crew:
			var rig: Node3D = _crew[id]
			if not rig.visible:
				continue
			var top := rig.global_position + Vector3(0, 1.85, 0)
			var mid := rig.global_position + Vector3(0, 1.0, 0)
			if _camera.is_position_behind(top):
				continue
			var a := _camera.unproject_position(top)
			var b := _camera.unproject_position(mid)
			var d := Geometry2D.get_closest_point_to_segment(mouse, a, b).distance_to(mouse)
			if d < bd:
				bd = d
				best = id
				head = a
	if best == "" and _tag.visible and _tag.get_global_rect().grow(6).has_point(mouse):
		return   # keep the tag while the mouse is on it
	_hover_crew = best
	if best == "":
		_tag.hide()
		return
	_tag.show_for(best, Game.has_new_talk(best))
	_tag.reset_size()
	_tag.position = head - Vector2(_tag.size.x * 0.5, _tag.size.y + 10)


## Clicking one of your ships shows who's aboard.
func click_army(id: int) -> void:
	selected_army = Game.army_by_id(id)
	selected_planet = selected_army.planet if not Game.in_transit(selected_army) else ""
	refresh()


## With a ship selected, clicking a world sets its course.
func click_planet(pid: String) -> void:
	if _can_move() and (pid != selected_army.planet or Game.in_transit(selected_army)):
		if Game.move_army(selected_army, pid):
			toast("%s: course set for %s, ETA %s." % [selected_army.name, Game.planets[pid].name, GS.duration_text(Game.eta_seconds(selected_army))])
			# Done with this ship: the next click on a world just selects it.
			selected_army = {}
			selected_planet = pid
			refresh()
			return
	selected_planet = pid
	selected_army = {}
	refresh()


## Let go of the selected ship (and world).
func deselect() -> void:
	if selected_army.is_empty() and selected_planet == "":
		return
	selected_army = {}
	selected_planet = ""
	refresh()


func _can_open(pid: String) -> bool:
	return Game.phase == "campaign" and Game.planets[pid].owner == Game.REPUBLIC \
		and Game.planets[pid].get("slots", []).size() > 0


# ================================================================ HUD

func _build_hud() -> void:
	_layer = CanvasLayer.new()
	var layer := _layer
	add_child(layer)
	var root := Control.new()
	UITheme.fill(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	layer.add_child(root)
	Sfx.wire_buttons(root)
	_tag = TalkTag.new()
	_tag.hide()
	_tag.talk.connect(func(id): cast_talk_requested.emit(id))
	root.add_child(_tag)

	# Top bar
	var bar := PanelContainer.new()
	bar.anchor_right = 1
	bar.offset_bottom = 58
	bar.offset_left = 12
	bar.offset_right = -12
	bar.offset_top = 10
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	# ? : the help library (Casper, round 18).
	var helpb := UITheme.button("?", func(): help_requested.emit())
	helpb.custom_minimum_size = Vector2(38, 0)
	helpb.add_theme_color_override("font_color", UITheme.ORANGE)
	helpb.set_meta("help", "The help library: how every part of the game works.")
	row.add_child(helpb)
	# Resources in mm:ss. Hover it for the next 24 hours.
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 6)
	res.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(res)
	res.add_child(UITheme.icon("timer", 24))
	_turn_label = UITheme.label("", 17, UITheme.ORANGE)
	_turn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res.add_child(_turn_label)
	res.set_meta("help", "When your worlds next pay out. Hover for everything coming in and going out over the next 24 hours.")
	_forecast = ResourceForecast.new()
	root.add_child(_forecast)
	res.mouse_entered.connect(func():
		_forecast_hover = true
		_forecast.position = Vector2(res.get_global_rect().position.x - 6, 58)
		_forecast.fold_out())
	res.mouse_exited.connect(func(): _forecast_hover = false)
	_forecast.mouse_entered.connect(func(): _forecast_hover = true)
	_forecast.mouse_exited.connect(func(): _forecast_hover = false)
	row.add_child(UITheme.icon("credits", 24))
	_credits_label = UITheme.label("", 16)
	row.add_child(_credits_label)
	row.add_child(UITheme.icon("supplies", 24))
	_supplies_btn = Button.new()
	_supplies_btn.flat = true
	_supplies_btn.focus_mode = Control.FOCUS_NONE
	_supplies_btn.add_theme_font_size_override("font_size", 16)
	_supplies_btn.pressed.connect(func(): logistics_requested.emit())
	_supplies_btn.set_meta("help", "Supplies: your second currency. Click for Logistics: upkeep, branded parts, loans and how your worlds feel about you.")
	row.add_child(_supplies_btn)
	_dock_label = UITheme.label("", 14, UITheme.MUTED)
	row.add_child(_dock_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UITheme.button("☰ Army", func(): army_requested.emit()))
	var st := UITheme.button("Story", func(): story_requested.emit())
	st.set_meta("help", "Your story clones: how much they like you, how far along their stories are, and how the war is going.")
	row.add_child(st)
	# Casper (round 18): the Armoury is reachable from Army, so this slot is Logistics now.
	var logi := UITheme.button("Logistics", func(): logistics_requested.emit())
	logi.set_meta("help", "Supplies, building upkeep, branded parts, Hutt loans and how your worlds feel about you.")
	row.add_child(logi)
	row.add_child(UITheme.button("Galaxy", show_galaxy))
	row.add_child(UITheme.button("◎ Focus", focus_home))
	row.add_child(UITheme.button("Sync", func(): import_requested.emit()))
	# (The war-clock speed button moved into the developer menu.)
	var devm := Button.new()
	devm.text = "DEV"
	devm.add_theme_color_override("font_color", Color("ff6b5b"))
	devm.pressed.connect(func(): dev_requested.emit())
	devm.tooltip_text = "Developer menu: fire events right now to test them (F10)."
	row.add_child(devm)
	_end_btn = UITheme.button("Pause", _open_pause)
	_end_btn.icon = UITheme.icon_tex("pause")
	_end_btn.expand_icon = false
	_end_btn.add_theme_constant_override("icon_max_width", 22)
	_end_btn.add_theme_color_override("font_color", UITheme.GOLD)
	row.add_child(_end_btn)
	for c in row.get_children():
		if c is Button:
			_add_help(c)

	# Who's winning: its own slim section under the top bar (Casper, round 18).
	var war := PanelContainer.new()
	war.anchor_right = 1
	war.offset_left = 12
	war.offset_right = -12
	war.offset_top = 62
	war.offset_bottom = 84
	war.add_theme_stylebox_override("panel", UITheme.box(Color(0.01, 0.02, 0.04, 0.9), Color(UITheme.LINE, 0.6), 4, 4))
	root.add_child(war)
	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 8)
	war.add_child(wrow)
	var wl := UITheme.label("WAR", 11, UITheme.MUTED)
	wl.set_meta("help", "How much of the galaxy each side holds. Hover a colour to see whose it is.")
	wl.mouse_filter = Control.MOUSE_FILTER_STOP
	wrow.add_child(wl)
	_progress = ProgressStrip.new()
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.tooltip_text = " "
	wrow.add_child(_progress)

	_pause_panel = PanelContainer.new()
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -220
	_pause_panel.offset_right = 220
	_pause_panel.offset_top = -170
	_pause_panel.offset_bottom = 170
	_pause_panel.visible = false
	_pause_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.025, 0.03, 0.96), UITheme.ORANGE, 0, 14))
	root.add_child(_pause_panel)
	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 8)
	_pause_panel.add_child(_pause_box)

	# Side panel
	var side := PanelContainer.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_left = -330
	side.offset_right = -12
	side.offset_top = 92
	side.offset_bottom = -12
	root.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_panel_title = UITheme.label("", 22, UITheme.ORANGE)
	col.add_child(_panel_title)
	_panel_body = RichTextLabel.new()
	_panel_body.bbcode_enabled = true
	_panel_body.fit_content = true
	_panel_body.scroll_active = false
	col.add_child(_panel_body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_army_list = VBoxContainer.new()
	_army_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_army_list)
	_open_btn = UITheme.button("Open planet ▸", func(): planet_requested.emit(selected_planet))
	_open_btn.add_theme_color_override("font_color", UITheme.ORANGE)
	col.add_child(_open_btn)
	_recruit_btn = UITheme.button("", func():
		if Game.recruit(selected_planet):
			toast("Fresh squad boards at %s." % Game.planets[selected_planet].name))
	col.add_child(_recruit_btn)
	_cancel_btn = UITheme.button("Stop here", func():
		Game.cancel_move(selected_army)
		refresh())
	col.add_child(_cancel_btn)
	_hint = UITheme.label("", 13, UITheme.MUTED, true)
	col.add_child(_hint)

	_toast = UITheme.label("", 17, Color.WHITE)
	_toast.anchor_left = 0
	_toast.anchor_right = 1
	_toast.anchor_top = 1
	_toast.anchor_bottom = 1
	_toast.offset_left = 20
	_toast.offset_right = -350
	_toast.offset_top = -56
	_toast.offset_bottom = -20
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0
	root.add_child(_toast)

	# The controls hint moved into the help library (Casper, round 18).


## The clock in the top bar: next credits, or how long the pause has left.
func _update_capture() -> void:
	if _capture_lbl == null or not is_instance_valid(_capture_lbl) or selected_planet == "":
		return
	var left := Game.capture_seconds_left(selected_planet)
	if left < 0.0:
		_capture_lbl.text = ""
	elif not Game.enemies_at(selected_planet).is_empty():
		_capture_lbl.text = "⚔ Fighting on the ground. The capture clock waits until it's clear."
	else:
		_capture_lbl.text = "⚑ Yours in %s" % GS.clock_text(left)
		if Game.is_paused():
			_capture_lbl.text += " (paused)"


func _update_clock() -> void:
	_sec_tick += get_process_delta_time()
	if _sec_tick >= 1.0:
		_sec_tick = 0.0
		_update_capture()
		if holo != null and Game.phase == "campaign":
			holo.update_sieges()
	if _turn_label == null:
		return
	if Game.phase != "campaign":
		_turn_label.text = "DEEP SPACE"
		return
	if Game.is_paused():
		_turn_label.text = "PAUSED · %s" % GS.duration_text(Game.pause_until - GS._now())
	else:
		var left := int(Game.seconds_to_income())
		_turn_label.text = "RESOURCES IN %02d:%02d" % [floori(left / 60.0), left % 60]
	if _forecast and _forecast.visible and not _forecast_hover:
		_forecast_out += get_process_delta_time()
		if _forecast_out > 0.25:
			_forecast_out = 0.0
			_forecast.fold_in()
	else:
		_forecast_out = 0.0


func _open_pause() -> void:
	for c in _pause_box.get_children():
		c.queue_free()
	_pause_box.add_child(UITheme.label("PAUSE THE WAR", 26, UITheme.ORANGE))
	if Game.is_paused():
		_pause_box.add_child(UITheme.label("Paused for another %s. Your next pause unlocks a week after this one ends." % GS.duration_text(Game.pause_until - GS._now()), 15, UITheme.TEXT, true))
		_pause_box.add_child(UITheme.button("Resume now", func():
			Game.end_pause()
			_pause_panel.visible = false
			refresh()))
	elif not Game.can_pause():
		_pause_box.add_child(UITheme.label("You've used this week's pause. Next one in %s." % GS.duration_text(Game.pause_ready_at - GS._now()), 15, UITheme.TEXT, true))
	else:
		_pause_box.add_child(UITheme.label("Once a week you can freeze the war for as long as you need. The Separatists stop too.", 15, UITheme.TEXT, true))
		var grid := GridContainer.new()
		grid.columns = 3
		_pause_box.add_child(grid)
		for h in [1, 4, 8, 24, 72, 168]:
			var b := UITheme.button(GS.duration_text(h * 3600.0), func():
				Game.pause(float(h))
				_pause_panel.visible = false
				refresh())
			b.custom_minimum_size = Vector2(130, 44)
			grid.add_child(b)
	_pause_box.add_child(UITheme.button("Close", func(): _pause_panel.visible = false))
	_pause_panel.visible = true


func toast(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast_time = 3.5


func _refresh_hud() -> void:
	if _turn_label == null:
		return
	var campaign := Game.phase == "campaign"
	_update_clock()
	_progress.queue_redraw()
	_credits_label.text = "%d  +%d" % [Game.credits[Game.REPUBLIC], Game.income_of(Game.REPUBLIC)]
	_credits_label.set_meta("help", "Credits, and what your worlds pay every 30 minutes.")
	_credits_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if _supplies_btn:
		var debt: int = Game.econ.debt()
		_supplies_btn.text = "%d  −%d/day%s" % [Game.econ.supplies(), Game.econ.daily_upkeep(), "  ⚠ %d owed" % debt if debt > 0 else ""]
		_supplies_btn.add_theme_color_override("font_color", UITheme.ACCENT if int(Game.eco.get("arrears", 0)) > 0 or debt > 0 else UITheme.TEXT)
	var docks := Game.dock_count()
	if Game.tracker_path == "":
		_dock_label.text = ""
	elif docks == 0:
		_dock_label.text = "%d waiting · build a Dock" % Game.arrivals.size()
	else:
		_dock_label.text = "%d inbound" % Game.arrivals.size()
	_end_btn.disabled = Game.game_over != "" or not campaign
	_end_btn.text = "RESUME" if Game.is_paused() else "PAUSE"

	for c in _army_list.get_children():
		c.queue_free()
	_open_btn.visible = false
	_recruit_btn.visible = false
	_cancel_btn.visible = not selected_army.is_empty() and Game.in_transit(selected_army)
	_hint.text = ""

	if selected_planet == "" and not selected_army.is_empty():
		# A ship between worlds, or out in deep space.
		_panel_title.text = selected_army.name
		if Game.in_transit(selected_army):
			var path: Array = selected_army.path
			_panel_body.text = "In hyperspace to [b]%s[/b]\n[color=#e9b824]%s[/color] to go" % [Game.planets[path[-1]].name, GS.duration_text(Game.eta_seconds(selected_army))]
		else:
			_panel_body.text = "[color=#8796ab]Drifting in deep space.[/color]"
		_add_ship_info(selected_army)
		if _can_move():
			_hint.text = "Click another world to change course."
		return
	if selected_planet == "":
		_panel_title.text = "Holotable"
		_panel_body.text = "[color=#8796ab][color=#f08a24]Orange[/color] is your command, [color=#d64545]red[/color] the Republic, [color=#3d82dc]blue[/color] the Separatists, [color=#a36cd6]purple[/color] the Hutts. Diamonds are space stations.[/color]\n\nSeparatist strongholds left: [b]%d[/b]" % Game.capitals_left()
		_add_intel()
		return

	var p: Dictionary = Game.planets[selected_planet]
	_panel_title.text = p.name
	if Game.is_station(selected_planet):
		_station_panel(selected_planet)
		return
	var owner_col: Color = Game.FACTION_COLOR[p.owner]
	var extra := ""
	if selected_planet in Galaxy.CAPITALS and p.owner == Game.CIS:
		extra += "\n[color=#ff7070]Separatist stronghold[/color]"
	if Game.enemy_siege_seconds_left(selected_planet) >= 0.0:
		if Game.battles.has(selected_planet):
			extra += "\n[color=#e9b824]⚔ Siege on hold: the space battle comes first[/color]"
		else:
			extra += "\n[color=#ff7070]⚔ Under siege: falls in %s[/color]" % GS.clock_text(Game.enemy_siege_seconds_left(selected_planet))
	if int(p.get("defence", 0)) > 0:
		extra += "\n[color=#7fd4ff]Defence %d[/color]" % p.defence
	if p.owner == Game.REPUBLIC:
		var rv: int = Game.econ.rep(p)
		extra += "\nPeople: [color=#%s]%s (%+d)[/color]  ·  [color=#8d9bb0]supplies +%d · upkeep %d/day[/color]" % [LogisticsView._rep_col(rv).to_html(false), Game.econ.rep_name(p), rv, Game.econ.supply_of(p), Game.econ.upkeep_of(p)]
	_panel_body.text = "[color=#%s]%s[/color]  ·  %s\n[color=#e9b824]+%d[/color] credits every 30 min%s" % [
		owner_col.to_html(false), Game.FACTION_NAME[p.owner], p.get("region", ""), Game.income_of_world(p), extra]

	if Game.battles.has(selected_planet):
		var bt: Dictionary = Game.battles[selected_planet]
		var bb := UITheme.button("⚔ Space battle · %s left" % GS.duration_text(Game.space.time_left(bt)), func(): space_requested.emit(selected_planet))
		bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_army_list.add_child(bb)
	elif p.owner == Game.REPUBLIC and Game.phase == "campaign":
		var db := UITheme.button("◈ Defence plan", func(): defence_requested.emit(selected_planet))
		db.alignment = HORIZONTAL_ALIGNMENT_LEFT
		db.tooltip_text = "Place your ships, pick a formation and how each one fights if this world is attacked."
		_army_list.add_child(db)
	if p.owner == Game.REPUBLIC and Game.phase == "campaign":
		var tb := UITheme.button("◇ Talk with Cmdr. Minks", func(): talk_requested.emit(selected_planet))
		tb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tb.set_meta("help", "Win this world's people over: propaganda, walking the markets yourself, or meeting the officials.")
		_army_list.add_child(tb)
	var known := Game.intel_level(selected_planet)
	if known > 0 and GS.hostile(p.owner):
		_army_list.add_child(UITheme.label(_intel_text(selected_planet, known), 13, Color("7fd4ff"), true))
	if not p.get("captives", []).is_empty():
		var n := 0
		for sq in p.captives:
			n += sq.troopers.size()
		_army_list.add_child(UITheme.label("⛓ %d of your troopers are held captive here." % n, 14, UITheme.ACCENT, true))
	_capture_lbl = null
	if Game.capture_seconds_left(selected_planet) >= 0.0:
		_capture_lbl = UITheme.label("", 18, UITheme.GOLD, true)
		_army_list.add_child(_capture_lbl)
		_update_capture()
	var mine := Game.armies_at(selected_planet, Game.REPUBLIC)
	var theirs := Game.enemies_at(selected_planet)
	for a in mine:
		var b := Button.new()
		var icon := "🚀 " if a.get("ship", "") != "" else ""
		b.text = "%s%s%s  ·  %d" % ["▶ " if a == selected_army else "", icon, a.name, Game.army_size(a)]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			selected_army = {} if a == selected_army else a
			refresh())
		_army_list.add_child(b)
		if a == selected_army:
			if Game.in_transit(a):
				_army_list.add_child(UITheme.label("Heading for %s, %s" % [Game.planets[a.path[-1]].name, GS.duration_text(Game.eta_seconds(a))], 14, UITheme.GOLD))
			_add_ship_info(a)
	for a in theirs:
		var what := "guards" if a.faction == Game.HUTT else "droids"
		var l := UITheme.label("◆ %s  ·  %d %s" % [a.name, Game.army_size(a), what], 15, Game.FACTION_COLOR[a.faction].lightened(0.3))
		_army_list.add_child(l)
	if mine.is_empty() and theirs.is_empty():
		_army_list.add_child(UITheme.label("No forces here.", 14, UITheme.MUTED))

	_open_btn.visible = _can_open(selected_planet)
	_recruit_btn.visible = campaign and p.owner == Game.REPUBLIC and not Game.json_led
	_recruit_btn.text = "Recruit a squad (%d)" % Game.SQUAD_COST
	_recruit_btn.disabled = Game.credits[Game.REPUBLIC] < Game.SQUAD_COST
	if _can_move():
		_hint.text = "Click any world to send %s there. Gold dashes show the route." % selected_army.name


## What scouting has found out about a world, a bit more at each level.
func _intel_text(pid: String, known: int) -> String:
	var lines := ["🔭 Intel %d%%" % known]
	if known >= 25:
		var n := 0
		for a in Game.enemies_at(pid):
			n += Game.army_size(a)
		lines.append("Ground troops: %d" % n)
	if known >= 50:
		var ships := {}
		for e in Game.enemy_ships_at(pid):
			var nm: String = Game.space.stats(e.kind).name
			ships[nm] = ships.get(nm, 0) + 1
		var parts := []
		for k in ships:
			parts.append("%d× %s" % [ships[k], k])
		lines.append("Warships: %s" % (", ".join(parts) if not parts.is_empty() else "none"))
	if known >= 75:
		var boss := ""
		for a in Game.enemies_at(pid):
			for sq in a.squads:
				for t in sq.troopers:
					if t.get("boss", false):
						boss = t.name
		lines.append("Commander: %s" % (boss if boss != "" else "no general"))
	if known >= 100:
		lines.append("Weak spots found: +15% damage in space")
	return "\n".join(lines)


func _add_intel() -> void:
	if Game.intel.is_empty():
		return
	_army_list.add_child(UITheme.label("Intel", 16, UITheme.ORANGE))
	for e in Game.intel.slice(0, 6):
		var ago := GS.duration_text(GS._now() - float(e.get("at", GS._now())))
		var l := UITheme.label("%s ago  %s" % [ago, e.text], 13, UITheme.MUTED, true)
		_army_list.add_child(l)


## A space station: who's docked and what's for sale.
func _station_panel(pid: String) -> void:
	_panel_body.text = "[color=#7fd4ff]Space station[/color]  ·  %s\n[color=#8796ab]Small ships only. A shop for gear and upgrades.[/color]" % Game.planets[pid].get("region", "")
	var ship := Game.docked_ship(pid)
	if ship.is_empty():
		_army_list.add_child(UITheme.label("Send a small ship like Mixoo-1 here to trade.", 14, UITheme.MUTED, true))
		return
	_army_list.add_child(UITheme.label("%s is docked.  Standing: %s" % [ship.name, Game.standing_name()], 15, UITheme.GOLD))
	# Bounty board: clear a nearby world, earn credits and the traders' trust.
	var bounty := Game.bounty_at(pid)
	if not bounty.is_empty():
		var tgt: String = Game.planets[bounty.target].name
		if bounty.taken:
			_army_list.add_child(UITheme.label("BOUNTY TAKEN: clear the droids off %s · %d credits" % [tgt, bounty.reward], 14, UITheme.ORANGE, true))
		else:
			var bb := UITheme.button("Take bounty: %s · %d" % [tgt, bounty.reward], func():
				toast(Game.take_bounty(pid))
				refresh())
			bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_army_list.add_child(bb)
			_army_list.add_child(UITheme.label("Clear the droids off %s. Pays credits and raises your standing." % tgt, 12, UITheme.MUTED, true))
	for it in Galaxy.SHOP:
		var need := int(it.get("standing", 0))
		var locked := Game.standing < need
		var b := UITheme.button(("🔒 %s  ·  %s" % [it.name, Game.STANDING_NAMES[need]]) if locked else "%s  ·  %d" % [it.name, it.cost], func():
			toast(Game.buy(pid, it.id))
			refresh())
		b.disabled = locked or Game.credits[Game.REPUBLIC] < it.cost
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_army_list.add_child(b)
		_army_list.add_child(UITheme.label(it.about, 12, UITheme.MUTED, true))


func _add_ship_info(a: Dictionary) -> void:
	if a.has("ship") and a.faction == Game.REPUBLIC:
		_ship_controls(a)
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.text = _army_text(a)
	_army_list.add_child(info)


## Orders for one of your ships: what to do at a hostile world, fleets, cloak.
func _ship_controls(a: Dictionary) -> void:
	var hull := ""
	if a.has("hull"):
		hull = "  ·  Hull %d%%" % int(100.0 * a.hull / SpaceStats.max_hull(a))
	_army_list.add_child(UITheme.label("Reputation: %s%s" % [Game.ship_rep_name(a), hull], 13, UITheme.MUTED))
	if a.has("fleet"):
		_army_list.add_child(UITheme.label("In %s (%d ships)" % [Game.fleet_name(a), Game.fleet_members(a).size()], 13, UITheme.GOLD))
	if a.get("interdicted", false):
		_army_list.add_child(UITheme.label("⚠ Pulled out of hyperspace by pirates!", 14, UITheme.ACCENT, true))
	if a.has("recall"):
		var left := maxf(0.0, float(a.recall.at) - GS._now())
		_army_list.add_child(UITheme.label("Regrouping: jumps out for %s in %s. Still fighting until then." % [Game.planets[a.recall.to].name, GS.duration_text(left)], 14, UITheme.GOLD, true))
		var stay := UITheme.button("Stay and fight", func():
			Game.cancel_move(a)
			refresh())
		stay.set_meta("help", "Cancel the jump: the ship stays in the battle.")
		_army_list.add_child(stay)
	if Game.awaiting_orders(a):
		_army_list.add_child(UITheme.label("Holding at the system edge. Your call, Commander:", 14, UITheme.ORANGE, true))
		var onward: Array = a.get("pending_path", [])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_army_list.add_child(row)
		for k in [["pass", "Pass through"], ["scout", "Scout"], ["siege", "Siege ⚔"]]:
			var b := UITheme.button(k[1], func():
				toast(Game.set_stance(a, k[0]))
				refresh())
			b.disabled = (k[0] == "pass" and onward.is_empty()) or (k[0] == "scout" and not GS.is_small_ship(a))
			row.add_child(b)
		_army_list.add_child(UITheme.label("Pass: keep going (slow in hostile space, may be searched). Scout: small ships only, gathers intel. Siege: space battle, then landings.", 11, UITheme.MUTED, true))
	match a.get("stance", ""):
		"scout":
			_army_list.add_child(UITheme.label("🔭 Scouting %s: intel %d%%" % [Game.planets[a.planet].name, Game.intel_level(a.planet)], 14, UITheme.GOLD, true))
			_army_list.add_child(UITheme.button("Stop scouting", func():
				a.stance = ""
				refresh()))
		"siege":
			if not Game.battles.has(a.planet):
				_army_list.add_child(UITheme.label("⚔ Besieging %s" % Game.planets[a.planet].name, 14, UITheme.GOLD))
	if Game.ship_has(a, "ghost"):
		var cloak_ok := float(a.get("cloak_ready", 0.0)) <= GS._now()
		var cb := UITheme.button("Ghost cloak (1 hour)" if not Game.cloaked(a) else "Cloaked: %s left" % GS.duration_text(float(a.cloak_until) - GS._now()), func():
			a.cloak_until = GS._now() + 3600.0
			a.cloak_ready = GS._now() + 86400.0
			toast("%s vanishes from every scope for an hour." % a.name)
			refresh())
		cb.disabled = not cloak_ok or Game.cloaked(a)
		_army_list.add_child(cb)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	_army_list.add_child(row2)
	row2.add_child(UITheme.button("⚙ Ship", func(): ship_requested.emit(a.id)))
	if a.has("fleet"):
		row2.add_child(UITheme.button("Leave fleet", func():
			Game.leave_fleet(a)
			refresh()))
	elif not Game.in_transit(a) and Game.republic_ships_at(a.planet).size() > 1:
		row2.add_child(UITheme.button("Form fleet", func():
			toast(Game.form_fleet(a))
			refresh()))
	if Game.battles.has(a.planet) or Game.battles.has("deep_%d" % a.id):
		var key: String = a.planet if Game.battles.has(a.planet) else "deep_%d" % a.id
		row2.add_child(UITheme.button("⚔ Battle", func(): space_requested.emit(key)))


func _army_text(a: Dictionary) -> String:
	var lines := []
	for s in a.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var role := " [color=#8796ab](%s)[/color]" % t.role if t.get("role", "") != "" else ""
			var hurt := ""
			if t.get("in_infirmary", false):
				hurt = " [color=#6fd18b]✚ infirmary[/color]"
			elif t.get("wounded", false):
				hurt = " [color=#e05a5a]wounded[/color]"
			lines.append("   %s%s%s%s" % [tag, t.name, role, hurt])
	return "\n".join(lines)


# ================================================================ materials


static func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	return Models.mat(col, metal, rough)


## Holo materials draw after the table so the map always floats on top.
static func _glow(col: Color, alpha: float, vertex_colors: bool = false) -> StandardMaterial3D:
	var m := Models.glow(col, alpha, vertex_colors)
	m.render_priority = 12
	return m
