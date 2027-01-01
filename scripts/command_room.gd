extends Node3D

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const CallPanel := preload("res://scripts/space/call_panel.gd")
## The command room: you stand at a holotable that projects the galaxy
## (see holo_map.gd). Click one of your ships, then any world to set a course;
## fleets take a few turns to get there. Click one of your worlds to open its
## build slots.
##
## Your own models go in assets/models/ (see docs/MODDING.md). If a file is missing a
## simple placeholder is built instead.

signal army_requested
signal armoury_requested
signal dev_requested
signal help_requested
signal logistics_requested
signal talk_requested(pid: String)
signal cast_talk_requested(id: String)   # talk to a story clone in the hub
signal high_command_requested(id: String)   # General Cross or Commodore Tallis, "" = whoever has something
signal overheard(id: String, talk: Dictionary)   # you've walked in on two of them talking
signal trooper_requested(uid: int)        # Halves or Dumpling in the bunk room: his record
signal medic_talk_requested(t: Dictionary)  # the medic running the medbay after Cider
signal hangar_requested     # the hangar deck's console: your ships
signal story_requested(page: String)      ## a page of the crew records, "" = the last one you looked at
signal space_requested(key: String)
signal defence_requested(pid: String)
signal ship_requested(id: int)
signal import_requested
signal planet_requested(pid: String)
signal patrol_requested(pid: String)        # a world's Patrol tab
signal build_requested(pid: String, tab: String)   # ... or its Surface or Orbit tab, for a goal
signal chapter_requested                   # on with the way to Christophsis (VetRun)
signal soi_answered                        # you answer the call from Mygeeto (Soi)
signal cold_requested(what: String)         # the hunt for General Renn (Cold): "cold_pick", "cold_run", "cold_brig"
signal relief_requested(army_id: int)       # RELIEVE: a detachment lands beside another regiment (beside.gd)
signal brig_requested(id: String)         # what becomes of this prisoner ("" = whoever is first)
signal call_requested    # Sgt. Hunker is waiting for a decision in a space battle
signal prize_requested   # crippled Separatist ships are adrift, waiting to be boarded or stripped
signal research_requested
signal regiments_requested(reg: String)   # the regiment channels ("" = whoever has something for you)
signal holonet_requested(page: String)   # Chime's holonet office ("" = where it was)
signal menu_requested      # the game menu: save, load, exit
signal flight_requested(from: String)     ## the page before a flight: "table", or "deck" from beside your fighter
signal wings_requested                    ## Sergeant Hunker has something to show you (Wings)
signal workshop_requested                 ## the terminal on the catwalk
signal muster_requested    # a mission waits at the gunship: the squad pick (Muster)
signal brief_requested     # ... and its call again: what is waiting down there
signal item_found(id: String)   # you've picked up one of the ship's secrets (Finds)

const HOLOTABLE_MODELS := ["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"]
const TROOPER_HEIGHT := 1.8   # troopers in the room are scaled to this many metres
const HOLO_Y := 1.30          # height of the projected map
const HOLO_BLUE := Color(0.35, 0.75, 1.0)
const ZOOM_MIN := 0.35
const ZOOM_MAX := 3.6
const ZOOM_TALK := 1.7        # transmissions only play when the camera is this close

## How each owner reads on the planet panel.
const STATUS := {"republic": "Republic controlled", "ally": "Republic controlled", "cis": "Separatist controlled", "hutt": "Hutt controlled", "pirate": "Pirate held", "": "Unclaimed"}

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
var _sound: RoomSound
var _dressing := {}
var _outside := WindowWorld.new()       # what the windows look out on

# HUD
var _strip: PanelContainer     # the slim bar over the map: money, the war, the clock
var _forecast: ResourceForecast
var _forecast_hover := false
var _forecast_out := 0.0
var _credits_label: Label
var _income_label: Label
var _supplies_label: Label
var _senate_chip: _SenateChip   # Senate support, after the council
var _hc_btn: Button          # High Command: only there while a directive is waiting or running
var _calls_box: HBoxContainer   # calls with a clock running, under the strip
var _calls_sig := ""
var _alerts: Array = []         # what wants you, and where (HubAlerts)
var _comlink: Comlink
var _desk: HangarDesk           # the hangar's deck console
var _desk_k := 0.0              # how far the camera is on its way to the desk's view (0..1)
var _desk_shuttle := false      # which of the two views it is: the craft that was in when it opened (they may be swapped meanwhile)
var mustering := false          # the squad pick is open at the gunship (main's MusterPanel): the same view
var gunship_door := Vector2.INF # her door on the screen, once that view is there
var _shuttle_in := false        # the attack shuttle stands on the hangar's pad in the gunship's place (Game.pad_craft)
var _hud: HubHud                # everything on screen while you're on foot
var _left: VBoxContainer        # the left side of the map: the checklist, your ships
var _ships_pane: GlassPane
var _soon: Array = []           # "Coming up" under the goals, the whole of it and in one line ([] = nothing is)
var _ships_list: VBoxContainer
var _ships_scroll: ScrollContainer
var _ships_n: Label
var _side_scroll: ScrollContainer
var _lead: Control              # the line from the planet's pane to the planet
var _link_btn: Button
var _log_btn: Button
var _into: VBoxContainer        # where _force_row puts its rows (ships left, garrisons right)
var _look_t := 0.0
var _panel_title: Label
var _panel_body: RichTextLabel
var _army_list: VBoxContainer
var _open_btn: Button
var _hint: Label
var _toast: Label
var _toast_box: PanelContainer
const TOAST_W := 640.0            # a longer message wraps
var _side: PanelContainer      # the right-side panel (folds away)
var _side_tab: _SideTab
var _side_open := true
var _side_tw: Tween
var _side_seen := ""            # the selection last seen with the panel out
var _side_t := 0.0
const SIDE_PREFS := "user://ui.cfg"
var _toast_time := 0.0
var _clock_ui: TimeControls
var _turn_hint: TurnHint
var waits_on := ""             ## the story only waits for time to pass: what for ("" = it doesn't)
var _progress: Control
var _pause_panel: PanelContainer
var _drag_moved := 0.0
var _capture_lbl: Label
var _sec_tick := 0.0
var _layer: CanvasLayer
var _crew := {}            # story clone id -> their TrooperRig in the hub
var _tag: TalkTag
var _hover_crew := ""
var _ordered_at := -9.0      # when the orders menu last closed
var _transmit: TransmissionPanel
var _orders: OrdersMenu
var _console: IntelConsole
var _thumbs: ShipThumbs
var _core_count: Label
var _core_badge: Control
var _core_panel: CoreWorldsPanel
var _core_hover := false
var _core_out := 0.0
var _flashers: Array = []       # side-panel labels that flash gold/blue (awaiting orders)
var _mission: PanelContainer   # the first mission on Anaxes (Prologue), top left
var _mission_box: VBoxContainer
var _mission_sig := ""
var _crew_open := {}            # army id -> true: crew list unfolded in the ship drop-down
## main.gd sets this: true while a full-screen panel covers the room.
var covered := Callable()
## And this: true while a scene, the title or a loading screen is over the room.
var away := Callable()
## main.gd sets this too: true while anything needs the mouse (a panel, a
## prompt, an alert), so the walker lets go of it.
var needs_cursor := Callable()

# ---- On foot: walk round the room in first person, WASD and the mouse, E or
# a left click to use the holotable or talk to the crew, a right click to free
# the mouse for the buttons and lock it again.
const WALK_FOV := 72.0
const TABLE_FOV := 50.0
const MOVE_TIME := 0.85        # seconds to glide between your eyes and the table view
var walking := false           # on foot; false = at the holotable
var _walk := HubWalk.new()
var _feet := HubBody.new(self)       # (what you see of yourself when you look down)
var _talk_view := TalkView.new()   # how far your view has turned to whoever you talk to
var _facing := ""                 # who that is ("medic": the one in Cider's place)
var _table_xf := Transform3D() # where the holotable camera is
var _from_xf := Transform3D()  # where the camera was when a glide started
var _from_fov := TABLE_FOV
var _view_p := 1.0             # how far through a glide (0..1)
var _moving_view := false
var _view_tw: Tween
var _free_cursor := false      # right-clicked to use the buttons
var _look_at := ""             # "table", a crew id, or ""
var _busy_frame := -10         # last frame something covered the room
var _walk_ui: Control
var _table_ui: Control
var _back_btn: Button
var _step_cd := 0.0
var _view_t := 0.0                 # seconds into the glide
var _door_open := 0.0              # the side door: 0 shut, 1 open
var _deck := "hub"                 # where you are on foot: "hub" (the war room and the corridor) or "cockpit"
var _decks := {}                   # deck -> ShipDecks info (floor plan, lift, ...)
var _lifting := false              # riding the lift: the walker waits
var _fade: ColorRect               # the ride's dip to black
var _hunker_spots := {}            # "hub" / "cockpit" -> [where, facing]
var _bunkers: Array = []           # [{"id", "uid", "rig", "spot", "t"}] the 77th's named clones in the bunk room
var _bunk_key := ""
var _roam := CrewWalk.new()        # walks them round the ship
var _dinner: PlayerMeal            # your own meal in the mess hall
var _drink: PlayerDrink            # and a drink out of the machine
var _cards: PlayerCards            # and your seat at the card table there
var _range: PlayerRange            # and you at the firing range
var _copilot: PlayerCopilot        # and in the seat beside Hunker
var _brig: BrigDesk                # and in the brig
var _hall: MemorialDesk            # and in the memorial hall
var _board: TrophyDesk             # and in front of the tool board
var _works: WorksDesk              # and before a room that isn't there yet
var _chat := CrewTalk.new()        # and has them talk, to each other and to you
var _droid := CleanDroid.new()     # the cleaning droid, somewhere between their boots
var alarm: ShipAlert               # the red lights when one of your worlds or ships is attacked
var catwalk := Catwalk.new(self)   # and you, up by your fighter
var staged: Node = null            # a scene that plays in these rooms has the camera and the walk (FlightLaunch)


func _ready() -> void:
	_build_room()
	holo = HoloMap.new()
	holo.position = Vector3(0, HOLO_Y, 0)
	add_child(holo)
	_room_noises()
	_build_hud()
	Game.changed.connect(refresh)
	Game.clock_changed.connect(_refresh_mission)
	Game.message.connect(toast)
	Game.radio.connect(_on_radio)
	visibility_changed.connect(func():
		_layer.visible = visible
		if not visible:
			alarm.lamps_off()
			if _brig != null:
				_brig.panels_shut()
				_works.panels_shut()
				_hall.clear()
			_look_ahead()
			_apply_view()   # (or the old view shows for a frame when you're back)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	_layer.visible = visible
	refresh()


# ================================================================ room

func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("34435c")
	env.ambient_light_energy = 0.9
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.05
	# Softer whites under the ceiling panels, and dark creases where things
	# meet the deck and the walls.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var holo_light := OmniLight3D.new()
	holo_light.light_color = HOLO_BLUE
	holo_light.light_energy = 1.0
	holo_light.omni_range = 6.0
	holo_light.position = Vector3(0, HOLO_Y, 0)
	add_child(holo_light)

	var top := SpotLight3D.new()
	top.light_color = Color("ffd9b0")
	top.light_energy = 2.6
	top.spot_range = 8.5
	top.spot_angle = 52.0
	# The table and whoever stands at it throw shadows out across the deck.
	ShipKit.soften(top, true)
	top.position = Vector3(0, 5, 0)
	top.rotation_degrees = Vector3(-90, 0, 0)
	add_child(top)

	_dressing = RoomDressing.build(self)
	_decks["cockpit"] = ShipDecks.build_cockpit(self)
	_decks["hangar"] = ShipDecks.build_hangar(self)
	add_child(_outside)
	_outside.take(_dressing)
	BrigRoom.tall = _decks.hangar.brig_two
	_sound = RoomSound.new()
	add_child(_sound)

	var table := RoomDressing.holotable(HOLOTABLE_MODELS)
	if table == null:
		table = _placeholder_table()
	_keys = table.get_meta("keys", null)
	add_child(table)

	# The hub crew. Most of them are busy: Chime leans on the table, Vale and
	# Bell work the tactical consoles either side of the window, Rook leans on
	# a wall, Marker sits chatting to Cider. Hunker stares out of the window;
	# Soi is the one standing about. You can walk round the room, so everyone
	# has a spot in its layout and stands in the walker's way.
	var R := RoomDressing.RADIUS
	var dais := RoomDressing.DAIS_H
	var leaner := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Cast.look_of("chime"), false)
	leaner.pose = "lean"
	leaner.position = Vector3(-1.15, dais, -1.15)
	add_child(leaner)
	leaner.look_at(Vector3(0, leaner.position.y, 0), Vector3.UP, true)
	# His palms flat on the table's rim, a shoulder's width apart: wrists
	# just over the outer lip, fingers on the raised step (table profile:
	# step y 0.95 at r 0.94-0.98, lip y 0.91 at r 1.0, edge at r 1.05).
	var out := Vector3(leaner.position.x, 0, leaner.position.z).normalized()
	var across := leaner.transform.basis.x.normalized()
	leaner.hand_targets = []
	leaner.hand_dirs = []
	for sgn in [1.0, -1.0]:
		var ray: Vector3 = (out + across * 0.27 * sgn).normalized()
		leaner.hand_targets.append(ray * 1.03 + Vector3(0, 0.975, 0))
		leaner.hand_dirs.append((-ray + Vector3(0, -0.16, 0)).normalized())
	_crew["chime"] = leaner     # Chime leans over the map, dreaming of the front
	var watcher := _hub_rig("minks", Vector3(2.3, dais, -1.25), Vector3.ZERO)
	watcher.anim_set = "hub"
	watcher.anim = "standing"
	# Vale and Bell idly working the tactical consoles either side of the window.
	for e in [["vale", 1.0, 0.35], ["torque", 7.0, -0.45]]:
		var to_wall := RoomDressing.wall_out(e[1])
		var tech := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Cast.look_of(e[0]), false)
		tech.pose = "console"
		tech.position = to_wall * (R - 1.12) + RoomDressing.wall_along(e[1]) * float(e[2])
		add_child(tech)
		tech.look_at(tech.position + to_wall, Vector3.UP, true)
		_crew[e[0]] = tech
		if e[0] == "torque":
			_bell_hub = tech.transform   # his console, aboard the Bastion
	# Cider and Marker, in the medbay at the end of the corridor: Cider between
	# the beds, reading his patients' notes (a medic, so no rifle), and Marker
	# sitting on the first bed's edge, now and then turning to yap at him.
	# Without a medbay: by the supply corner, Marker on a crate beside him.
	var med: Dictionary = _dressing.get("med_spots", {})
	var o3 := RoomDressing.wall_out(3)
	var l3 := RoomDressing.wall_along(3)
	var sully_at: Vector3 = med.sully.at if not med.is_empty() else o3 * (R - 2.35) + l3 * -0.55
	var pike_at: Vector3 = med.pike.at if not med.is_empty() else o3 * (R - 2.15) + l3 * 0.45
	var medic := _hub_rig("pike", pike_at, sully_at)
	medic.anim_set = "hub"
	medic.anim = "walk/reading"
	var sully := _hub_rig("sully", sully_at, med.sully.face if not med.is_empty() else pike_at)
	sully.anim_set = "hub"
	sully.anim_cycle = MARKER_CHATTY.duplicate(true)
	var to_pike := sully.transform.basis.inverse() * (pike_at - sully_at)
	sully.talk_turn = clampf(rad_to_deg(atan2(to_pike.x, to_pike.z)), -70.0, 70.0) * 0.75
	if med.is_empty():
		_crate(sully.transform)
	else:
		_annex_layer.call_deferred(medic)
		_annex_layer.call_deferred(sully)
	# Hunker at the window: just standing, now and then bored for a moment, with
	# the stars in front of him.
	var o0 := RoomDressing.wall_out(0)
	var hunker_at := o0 * (R - 1.05) + RoomDressing.wall_along(0) * 1.7
	var pilot := _hub_rig("hunker", hunker_at, hunker_at + o0 * 3.0 + RoomDressing.wall_along(0) * 0.8)
	pilot.anim_set = "hub"
	pilot.anim_cycle = [["unarmed_idle", 24.0, 45.0], ["gest/weight_shift", 9.0, 18.0], ["bored", 10.5, 10.7]]
	# Once you're aboard the Mixoo-1 he lives in the cockpit (the lift is
	# locked aboard the Bastion, so he waits at the window then).
	var ck: Dictionary = _decks.cockpit
	var seat_at: Vector3 = (ck.root as Node3D).position + ShipDecks.PILOT
	_hunker_spots = {"hub": [hunker_at, hunker_at + o0 * 3.0 + RoomDressing.wall_along(0) * 0.8],
		"cockpit": [seat_at, seat_at + Vector3(0.6, 0, 1.6) - ShipDecks.PILOT + Vector3(0, 0, 0)]}
	# Rook leans with his back to the right-hand wall, one boot up on it, in
	# the gap beside the console (the clip puts his back just in front of
	# where he stands).
	var out6 := RoomDressing.wall_out(6)
	var rook_at := out6 * (R - 0.17) + RoomDressing.wall_along(6) * RoomDressing.LEAN_AT
	var rook_face := rook_at - out6
	# With a locker room he leans on the lockers there instead (the crew are
	# spread round the ship so you meet them one at a time).
	var lock: Dictionary = _dressing.get("lock_spots", {})
	if not lock.is_empty():
		rook_at = lock.rook.at
		rook_face = lock.rook.face
	var arc := _hub_rig("rook", rook_at, rook_face)
	arc.anim_set = "hub"
	arc.anim = "leaning"
	if not lock.is_empty():
		_annex_layer.call_deferred(arc)
	# Soi's on watch by the weapons rack, with his rifle (he needs somewhere
	# to leave it).
	var peg: Dictionary = _dressing.get("watch_peg", {})
	var soi_at: Vector3 = peg.get("post", RoomDressing.wall_out(5) * (R - 1.7))
	var tessek := _hub_rig("tessek", soi_at, soi_at + (peg.get("way", -soi_at) as Vector3).normalized() * 4.0, true)
	tessek.anim_set = "hub"
	tessek.anim = CrewRifle.WATCH
	# High Command isn't in the hub: Cross and Tallis call in by holo-call, and
	# the High Command button opens the channel.
	for id in _crew:
		(_crew[id] as Node3D).set_meta("look", Cast.look_of(String(id)))
	Game.changed.connect(_refresh_crew)
	_refresh_crew()

	_camera = Camera3D.new()
	_camera.fov = TABLE_FOV
	_camera.near = 0.02
	add_child(_camera)
	# What the walker bumps into: the room, the table and the crew.
	_walk.walls = _dressing.walls
	_walk.boxes = _dressing.boxes.duplicate()
	_walk.floor_at = RoomDressing.floor_at
	_set_deck("hub")
	# The room's lights stay out of the bunk room and corridor behind the
	# side door: no shadows here, so they'd shine through its walls.
	var annexes := _annexes()
	for l in find_children("*", "Light3D", true, false):
		if not annexes.any(func(a: Node3D) -> bool: return a.is_ancestor_of(l)):
			(l as Light3D).light_cull_mask &= ~(1 << (RoomDressing.ANNEX_LAYER - 1))
	_build_bunkers()
	add_child(_roam)
	_roam.setup(self)
	add_child(_droid)
	_droid.setup(self)
	add_child(_chat)
	_chat.setup(self, _roam)
	alarm = ShipAlert.new(self)
	_dinner = PlayerMeal.new(self)
	_drink = PlayerDrink.new(self)
	_cards = PlayerCards.new(self)
	_range = PlayerRange.new(self)
	_copilot = PlayerCopilot.new(self)
	_brig = BrigDesk.new(self)
	_hall = MemorialDesk.new(self)
	_board = TrophyDesk.new(self)
	_works = WorksDesk.new(self)
	_works.refresh(true)
	_walk_obstacles()
	_walk.pos = _dressing.spawn
	_walk.yaw = _dressing.spawn_yaw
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
	_works.refresh()
	_hall.refresh()
	_board.refresh()
	holo.refresh()
	_refresh_hud()
	_wrap_buttons(_army_list)
	craft_check()


## What the pilot says when you right-click these buttons (by label start).
const HELP := {
	"PASS THROUGH": "Continue through this system\nHostile space: slow, risk of customs search",
	"SCOUT": "Gathers intel every turn\nRisk of detection: grows each turn\nNeeds: small ship",
	"SIEGE": "Stage 1: space battle\nStage 2: land troops\nStage 3: hold against counter-attack",
	"OPEN SHIP": "Repairs, crew, fighters, fittings",
	"FORM FLEET": "Combines all ships here into one fleet",
	"LEAVE FLEET": "Takes this ship out of its fleet",
	"⚔ BATTLE": "Lands a detachment. Starts the ground battle.",
	"⚔ SPACE BATTLE": "Opens the space battle. Runs on its own when closed.",
	"◈ DEFENCE PLAN": "Ship positions, formation, orbital battery targets",
	"OPEN PLANET": "Buildings, slots, upkeep, reputation",
	"RESEARCH": "Ship upgrades and fleet bonuses. 1 project at a time.",
	"GALAXY": "Zoom out: galaxy",
	"FOCUS": "Zoom in: home world",
	"GHOST CLOAK": "Invisible to all scanners for 1 hour\nLimit: once a day",
	"STOP SCOUTING": "Pulls the scout out",
	"TAKE BOUNTY": "Reward: credits, trader standing",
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
		if c.text.to_upper().begins_with(k):
			c.set_meta("help", HELP[k])
			return


func _can_move() -> bool:
	return Game.phase == "campaign" and not selected_army.is_empty() \
		and selected_army.faction == Game.REPUBLIC and selected_army.planet != "" \
		and selected_army in Game.armies


func _process(delta: float) -> void:
	_time += delta
	_sound.hear(_ears(), delta)
	_outside.tick(delta, visible, walking)
	if not visible:
		return
	# Picked a new look in the Armoury? The hub catches up within a second.
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 1.0
		_refresh_crew()
		if waits_on != "":
			_refresh_mission()        # it counts the turns down
	holo.position.y = HOLO_Y + sin(_time * 1.3) * 0.004
	alarm.tick(delta, staged != null or (away.is_valid() and away.call()), covered.is_valid() and covered.call())
	if staged != null:
		_droid.away()
		RoomDressing.animate(_dressing if _deck == "hub" else _decks[_deck], _time)
		return
	_sync_panes()
	if _table_ui.visible:
		_lead.queue_redraw()
		_turn_hint.point(waits_on, _clock_ui.next_rect(), not _side.visible, delta)
	_side_t -= delta
	if _side_t <= 0.0:
		_side_t = 0.4
		_side_attention()
	_hover_hub()
	_update_clock()
	if _core_panel and _core_panel.visible and not _core_hover:
		_core_out += delta
		if _core_out > 0.25:
			_core_out = 0.0
			_core_panel.fold_in()
	else:
		_core_out = 0.0
	# Ships waiting for orders: their side-panel tags flash gold and blue too.
	if not _flashers.is_empty():
		var fc: Color = HoloMap.ORDERS_A.lerp(HoloMap.ORDERS_B, 0.5 + 0.5 * sin(holo._time * 2.6))
		for l in _flashers:
			if is_instance_valid(l):
				l.add_theme_color_override("font_color", fc.lightened(0.15))
	RoomDressing.animate(_dressing, _time)
	if _deck == "cockpit" or _lifting:
		RoomDressing.animate(_decks.cockpit, _time)
	if _deck == "hangar":
		RoomDressing.animate(_decks.hangar, _time)
	if _toast_time > 0:
		_toast_time -= delta
		_toast_box.modulate.a = clamp(_toast_time, 0.0, 1.0)
	if _ui_busy():
		_busy_frame = Engine.get_process_frames()
	elif Engine.get_process_frames() - _busy_frame > 20:
		_roam.release()   # (whoever you were talking to goes on his way)
		_chat.let_go()
	_mind_talker()
	if _men_wait > 0.0:
		_men_wait -= delta
		if _men_wait <= 0.0:
			_refresh_men()
	_roam.tick(delta)
	_droid.tick(delta)
	if _med_stand_in != null and (_dressing.med as Node3D).visible:
		_roam.shade_under(_med_stand_in, "med")
	_chat.tick(delta)
	if walking or _moving_view:
		_walk_process(delta)
		return
	# At the holotable the clones still come and go through the doors.
	_side_door(delta)
	_show_rooms(false)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _intro_playing or get_viewport().gui_get_focus_owner() is LineEdit or (_orders and _orders.visible):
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
	var at := target + dir * _distance
	_table_xf = Transform3D(Basis.looking_at(target - at, Vector3.UP), at)
	_apply_view()


## Where you are: Mixoo-1 in deep space, or your home world once you have one.
func home_focus() -> Vector3:
	if Game.phase == "campaign" and Game.planets.has(Game.HOME):
		return holo.planet_pos(Game.HOME)
	var m := Game.mixoo_ship()
	if not m.is_empty():
		return holo.ship_target(m)
	return Vector3.ZERO


func focus_on(to: Vector3, dist: float = 0.9) -> void:
	enter_table()   # (from on foot: walk up to the table first)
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

## Back in the war room: you're on foot by the blast door, and the holo-map
## flickers on over the table. The map waits zoomed in on where you are for
## when you walk up to it.
func play_intro() -> void:
	var home := home_focus()
	_focus = Vector3(home.x, 0, home.z)
	_set_view(0.0, 58.0, 0.9)
	walk_from_door()
	holo.scale = Vector3(1, 0.02, 1)
	create_tween().tween_property(holo, "scale", Vector3.ONE, 0.7).set_delay(0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Mixoo-1 flies from deep space to Anaxes with the camera following,
## then calls done.
func play_travel(done: Callable) -> void:
	visible = true
	make_camera_current()
	_table_now()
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


## A call from High Command. The story's [holocall ...] stands these people on
## the holotable as Clone Wars blue holograms, each on a beam of light from the
## emitter, and the camera stands at the table's edge looking up at them. The
## map and the hub's screens step aside until end_holocall().
const HOLOCALL_HEIGHT := 0.92      # metres tall on the table
const HOLOCALL_GAP := 0.62         # metres between two callers
const HOLOCALL_YAW := -0.5         # which side of the table you stand at: the leaner and Minks off to the sides
var _holocall: Node3D


func show_holocall(ids: Array) -> void:
	end_holocall()
	visible = true
	make_camera_current()
	_table_now()
	_intro_playing = true
	_layer.visible = false
	holo.visible = false
	_holocall = Node3D.new()
	_holocall.rotation.y = HOLOCALL_YAW
	add_child(_holocall)
	var holo_mat := ShaderMaterial.new()
	holo_mat.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
	holo_mat.set_shader_parameter("strength", 1.05)
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
	beam_mat.set_shader_parameter("strength", 0.42)
	beam_mat.set_shader_parameter("rings", 0.6)
	var top := 1.05      # the table's glass
	for i in ids.size():
		var x := (float(i) - (ids.size() - 1) / 2.0) * HOLOCALL_GAP
		var rig := TrooperRig.create(HOLOCALL_HEIGHT, Color.WHITE, Cast.look_of(String(ids[i])), false)
		rig.stage(String(ids[i]))
		rig.position = Vector3(x, top + 0.04, 0)
		_holocall.add_child(rig)
		# Facing you (rigs face +Z), turned a touch towards the middle.
		rig.rotation.y = -x * 0.35
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.extra_cull_margin = 2.0
			if g.mesh != null:
				for k in g.mesh.get_surface_count():
					g.set_surface_override_material(k, holo_mat)
		# The beam: a soft cone of light from the glass to his boots.
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.2
		cyl.bottom_radius = 0.07
		cyl.height = 0.05
		cyl.cap_top = false
		cyl.cap_bottom = false
		beam.mesh = cyl
		beam.position = Vector3(x, top + 0.025, 0)
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_holocall.add_child(beam)
		var disc := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 0.24
		dm.bottom_radius = 0.24
		dm.height = 0.004
		disc.mesh = dm
		disc.position = Vector3(x, top + 0.002, 0)
		disc.material_override = _glow(HOLO_BLUE, 0.35)
		_holocall.add_child(disc)
	# The camera: standing at the table's edge, eyes a little above theirs.
	var eye := Vector3(0, 1.74, 2.45).rotated(Vector3.UP, HOLOCALL_YAW)
	var look := Vector3(0, top + HOLOCALL_HEIGHT * 0.62, 0)
	_table_xf = Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)
	_apply_view()
	Sfx.play("radio_static", -10.0)
	Sfx.play("holo_on", -3.0)


## The call is over: the holograms go and the hub is the hub again.
func end_holocall() -> void:
	if _holocall == null:
		return
	_holocall.queue_free()
	_holocall = null
	Sfx.play("holo_off")
	holo.visible = true
	_intro_playing = false
	_layer.visible = visible
	_update_camera()


func _set_view(yaw: float, pitch: float, distance: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_distance = distance
	_update_camera()


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _intro_playing or staged != null:
		return
	if walking or _moving_view:
		_walk_input(event)
		return
	# Esc at the table: step back from it and walk again (not the Esc that
	# just closed a panel).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _pause_panel.visible:
			_pause_panel.visible = false
		elif not _ui_busy() and Engine.get_process_frames() - _busy_frame > 1:
			leave_table()
		get_viewport().set_input_as_handled()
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
			_zoom(max(ZOOM_MIN, _distance * 0.9))
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(min(ZOOM_MAX, _distance / 0.9))
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click and _time - _ordered_at < 0.6:
				get_viewport().set_input_as_handled()
				return         # (the other half of a double click on an order)
			var pid := holo.planet_at(_camera, event.position)
			var army_id := holo.army_at(_camera, event.position)
			if army_id != -1 and not _means_world(pid, army_id, event):
				click_army(army_id)
			elif pid != "" and event.double_click and _can_open(pid):
				planet_requested.emit(pid)
			elif pid != "":
				click_planet(pid)
			elif _hover_crew != "":
				cast_talk_requested.emit(_hover_crew)
			else:
				deselect()   # clicked empty space
				return
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_drag_moved += event.relative.length()
		_yaw -= event.relative.x * 0.006
		_pitch = clamp(_pitch + event.relative.y * 0.15, 20.0, 88.0)
		_update_camera()
	elif event is InputEventMouseMotion and _panning:
		_pan(-event.relative * 0.0012 * _distance)
		_update_camera()


## One notch of the wheel over the table.
func _zoom(to: float) -> void:
	if not is_equal_approx(to, _distance):
		Sfx.play("map_zoom")
	_distance = to
	_update_camera()


## A hub clone standing at a spot, facing a point (on the floor plane).
## Set anim_set / anim on it before the first frame.
func _hub_rig(id: String, at: Vector3, face: Vector3, with_gun := false) -> TrooperRig:
	var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Guns.plain(Cast.look_of(id)), with_gun)
	rig.position = at
	add_child(rig)
	rig.look_at(Vector3(face.x, at.y, face.z), Vector3.UP, true)
	_crew[id] = rig
	return rig


## Sully's seat: an ammunition crate, as high as the sitting clip wants (0.42 m).
func _crate(at: Transform3D) -> void:
	var crate := Node3D.new()
	crate.transform = at
	add_child(crate)
	if ShipKit.prop(crate, "ammo", "Ammo", Vector3(0, 0, -0.04), PI / 2.0, Color(0.6, 0.62, 0.66), 1.02) == null:
		RoomDressing._box(crate, Vector3(0.58, 0.42, 0.5), Vector3(0, 0.21, -0.04), Models.mat(Color("3a4250"), 0.55, 0.5))


## Story clones killed in battle are gone from the hub.
func _refresh_crew() -> void:
	Aboard.forget()
	_refresh_looks()
	_outside.again()
	_build_bunkers()
	_place_hunker()
	_place_bell()
	_place_cook()
	_place_finds()
	_refresh_medbay()
	_refresh_men()
	EmptyBeds.refresh(self)
	dress_channels()
	for id in _crew:
		# (Chime isn't in the hub while he's off on a requisition trip.)
		var here: bool = not Cast.gone(String(id)) and not Cast.away(String(id))
		if not here or not _roam.has(String(id)):
			(_crew[id] as Node3D).visible = here and not Aboard.is_man(String(id))
	_apply_moods()
	_refresh_hc()


## The men without a name in the story (Aboard): a body for each who's here,
## stood where he has his place, and CrewWalk does the rest. Only while they
## roam. One who comes aboard isn't there all at once before your eyes: his
## place is in a room you aren't in, or he waits till you've gone.
var _lodge := {}                  # id -> which of Aboard.lodgings is his
var _men_wait := 0.0              # seconds till somebody who waits is tried again

func _refresh_men() -> void:
	var here := Aboard.men(_med_stand_in_uid) if _roam != null and _roam.on else []
	for id in _lodge.keys():
		if not id in here:
			_lodge.erase(id)
			if _crew.has(id):
				(_crew[id] as Node3D).queue_free()
				_crew.erase(id)
	_men_wait = 0.0
	if here.is_empty():
		return
	var spots := Aboard.lodgings(_decks)
	var you := CrewLife.room_at(_walk.pos) if walking and visible else ""
	# On duty in the brig his place is in there, the first of them never before its
	# door; and off duty he has another.
	var fits := func(id: String, i: int) -> bool:
		var n := Aboard.duty(id)
		return not _roam.closed(String(spots[i].room)) and (spots[i] as Dictionary).has("guard") == (n >= 0) and (n < 0 or n > Brig.LEAST or spots[i].room == "brig")
	# (whoever comes on duty has the first place, although the one before him hasn't left it yet)
	var used := _lodge.keys().filter(func(id): return fits.call(id, _lodge[id])).map(func(id): return _lodge[id])
	for id in here:
		if _lodge.has(id) and fits.call(id, _lodge[id]):
			continue
		var k := -1
		for i in spots.size():
			if not i in used and fits.call(id, i) and (you == "" or _crew.has(id) or CrewLife.room_at(spots[i].at) != you):
				k = i
				break
		if k < 0:
			_men_wait = 4.0
			continue
		_lodge[id] = k
		used.append(k)
		if _crew.has(id):
			_roam.repost(id, spots[k])
			continue
		var look := Cast.look_of(id, true)
		var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Guns.plain(look), CrewGuard.carries(Aboard.trooper(id)))
		rig.set_meta("look", look)
		rig.anim_set = "hub"
		rig.anim = "unarmed_idle"
		rig.visible = false
		rig.position = spots[k].at
		add_child(rig)
		var face: Vector3 = spots[k].face
		rig.look_at(Vector3(face.x, rig.position.y, face.z), Vector3.UP, true)
		_crew[id] = rig
		if you != "":
			_men_wait = 0.3      # (one at a time while you walk about: a body takes a moment to make)
			return


## Marker with Cider about: talking his ear off. With Cider dead: quiet.
const MARKER_CHATTY := [["sitting_talking", 12.0, 20.0], ["sitting_idle", 5.0, 9.0]]
const MARKER_QUIET := [["sitting_idle", 30.0, 50.0], ["sitting_talking", 3.0, 5.0]]
var _med_stand_in: TrooperRig      # a medic of yours in Cider's place once he's gone
var _med_stand_in_uid := -1


## If Cider has fallen, one of your medics takes his place in the medbay, and
## Marker goes quiet.
func _refresh_medbay() -> void:
	var med: Dictionary = _dressing.get("med_spots", {})
	if med.is_empty() or not _crew.has("sully"):
		return
	var gone := Game.cast_dead("pike")
	var sully: TrooperRig = _crew["sully"]
	var want: Array = MARKER_QUIET if gone else MARKER_CHATTY
	if sully.anim_cycle != want and not _roam.is_out("sully") and _roam.sitting("sully") != 0 and not _roam.in_talk("sully") and _talker != sully:
		sully.play_cycle(want, 0.8)
	var t := _medbay_medic() if gone else {}
	var uid := int(t.get("uid", -1))
	if uid == _med_stand_in_uid:
		return
	_med_stand_in_uid = uid
	if _med_stand_in:
		_med_stand_in.queue_free()
		_med_stand_in = null
	if t.is_empty():
		return
	var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, TrooperRig.look_for(t), false)
	rig.position = med.pike.at
	rig.anim_set = "hub"
	rig.anim = "gest/idle_neutral"
	add_child(rig)
	var face: Vector3 = med.sully.at
	rig.look_at(Vector3(face.x, rig.position.y, face.z), Vector3.UP, true)
	rig.set_meta("trooper", t)
	_annex_layer.call_deferred(rig)
	_med_stand_in = rig


## The medic who runs the medbay after Cider: one of your living medics, the
## longest-serving first.
func _medbay_medic() -> Dictionary:
	var best := {}
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not Aboard.with_you(a):
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if String(t.get("cast", "")) != "" or not "medic" in String(t.get("role", "")).to_lower():
					continue
				if best.is_empty() or int(t.get("uid", 0)) < int(best.get("uid", 0)):
					best = t
	return best


## The crew who stand on their own (the rest lean on a wall, sit on a crate or
## work a console, so their clip stays).
const MOOD_FREE := ["minks", "pike", "hunker", "tessek"]
var _base_moves := {}   # id -> [clip, cycle] before any mood


## How he stands today: a wounded clone favours his side, everyone is low
## while the company mourns a brother, and Minks takes the Bastion hard until
## the call home goes through.
func _mood_clip(id: String) -> String:
	if Game.cast_wounded(id):
		return CrewLife.hurt_stand(id)
	if Game.mourning() != "":
		return "gest/idle_sad"
	if id == "minks" and Prologue.step() in ["outpost", "foothold"]:
		return "gest/idle_sad"
	return ""


func _apply_moods() -> void:
	var rigs := []
	for id in MOOD_FREE:
		if _crew.has(id) and not bool((_crew[id] as Node3D).get_meta("seated", false)):
			rigs.append([id, _crew[id]])
	for b in _bunkers:
		if not String(b.spot.anim).begins_with("sitting"):
			rigs.append([String(b.id), b.rig])
	for e in rigs:
		var id: String = e[0]
		var rig: TrooperRig = e[1]
		if _roam.has(id):
			continue   # (CrewWalk stands him the way he feels)
		if String(rig.get_meta("mood", "")) == "":
			_base_moves[id] = [rig.anim, rig.anim_cycle.duplicate(true)]
		var want := _mood_clip(id)
		if want == String(rig.get_meta("mood", "")):
			continue
		rig.set_meta("mood", want)
		var base: Array = _base_moves.get(id, [rig.anim, []])
		if want != "":
			rig.play_anim(want)
		elif not (base[1] as Array).is_empty():
			rig.play_cycle(base[1])
		else:
			rig.play_anim(String(base[0]))


## The High Command key at the table: there while either officer has a
## directive waiting (amber) or running.
func _refresh_hc() -> void:
	if _hc_btn == null:
		return
	var waiting := 0
	var running := 0
	for id in Directives.OFFICERS:
		match String(Directives.of(id).state):
			"offer": waiting += 1
			"active": running += 1
	_hc_btn.visible = Game.phase == "campaign" and waiting + running > 0
	UITheme.call_to(_hc_btn, waiting > 0)


## Open the channel (HighCommandView): whoever has something speaks first.
func _open_hc() -> void:
	high_command_requested.emit("")


## The story clones wear what you picked for them in the Armoury: when one's
## look changes (bodygroups, kit, a promotion, or the save loading after the
## room was built), his hub model is swapped for a new one in the same spot
## and pose.
func _refresh_looks() -> void:
	for id in _crew.keys():
		var old: TrooperRig = _crew[id]
		var look := Cast.look_of(String(id), true)   # (helmet off to eat: that's the walker's doing)
		# (Soi's on watch; one of the Military Police has his rifle about him.)
		var gun: bool = id == "tessek" or CrewGuard.carries(aboard_as(id))
		if String(old.get_meta("look", "")) == look and old.armed == gun:
			continue
		var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Guns.plain(look), gun)
		rig.copy_setup(old)
		rig.transform = old.transform
		rig.visible = old.visible
		rig.set_meta("look", look)
		rig.set_meta("mood", old.get_meta("mood", ""))
		add_child(rig)
		_crew[id] = rig
		old.queue_free()


## Hovering a story clone in the hub: their name tag and message icon.
func _hover_hub() -> void:
	if _tag == null or _camera == null:
		return
	if walking or _moving_view:
		_walk_look()
		return
	_tag.mouse_filter = Control.MOUSE_FILTER_STOP
	var mouse := get_viewport().get_mouse_position()
	var best := ""
	var bd := 40.0
	var head := Vector2.ZERO
	var over := get_viewport().gui_get_hovered_control()
	# (A world or a ship on the map comes before the man behind it.)
	var on_map := holo.visible and (holo.planet_at(_camera, mouse) != "" or holo.army_at(_camera, mouse) != -1)
	if _crew_talkable() and not on_map and (over == null or over == _tag):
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
	_tag.show_for(best, Game.has_new_talk(best), "click to talk")
	_tag.reset_size()
	_tag.position = head - Vector2(_tag.size.x * 0.5, _tag.size.y + 10)


# ================================================================ on foot

## What the walker bumps into besides the room: the holotable and the crew
## (Marker's crate sits under his circle). Rebuilt every frame: the crew
## come and go.
func _walk_obstacles() -> void:
	var c := [[Vector2.ZERO, 1.12]] if _deck == "hub" else []
	if catwalk.up:
		_walk.circles = c         # (nobody else is up there)
		return
	var floor_y := _deck_y()
	var high := 3.0
	if _deck == "hangar" and BrigRoom.tall and BrigRoom.has(_walk.pos):
		floor_y = _walk.pos.y        # (those who are on your floor of it)
		high = BrigUpper.HALFWAY
	for id in _crew:
		var rig: Node3D = _crew[id]
		if rig.visible and absf(rig.position.y - floor_y) < high:
			c.append([Vector2(rig.position.x, rig.position.z), 0.3])
	for b in _bunkers:
		if absf((b.rig as Node3D).position.y - floor_y) < 3.0:
			c.append([Vector2(b.rig.position.x, b.rig.position.z), 0.3])
	if _deck == "hangar" and _brig != null:
		for at in _brig.bodies():
			c.append([at, 0.3])
	if _med_stand_in and _deck == "hub":
		c.append([Vector2(_med_stand_in.position.x, _med_stand_in.position.z), 0.3])
	for id in _finds:
		if absf((_finds[id] as Node3D).global_position.y - floor_y) < 3.0:
			c.append([Vector2(_finds[id].global_position.x, _finds[id].global_position.z), 0.12])
	if _deck == "hub":
		c.append_array(_droid.body())
	_walk.circles = c


## Anything on screen that needs the mouse: a panel, a prompt, the pause
## box, the orders menu.
func _ui_busy() -> bool:
	if _intro_playing or staged != null:
		return true
	if covered.is_valid() and covered.call():
		return true
	if needs_cursor.is_valid() and needs_cursor.call():
		return true
	return mustering or (_brig != null and _brig.busy()) or (_works != null and _works.busy()) or (_comlink != null and _comlink.visible) or (_desk != null and _desk.visible) or (_pause_panel != null and _pause_panel.visible) or (_orders != null and _orders.visible)


## One frame on foot (or gliding to or from the table).
func _walk_process(delta: float) -> void:
	_tremor += delta
	var busy := _ui_busy()
	var want := Input.MOUSE_MODE_CAPTURED
	if busy or _free_cursor or _moving_view or not walking or _cards.points() or not get_window().has_focus():
		want = Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want
	var input := Vector2.ZERO
	if walking and not busy and not _moving_view and not (get_viewport().gui_get_focus_owner() is LineEdit):
		input.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		input.y = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	catwalk.tick(delta)
	if _cards.tick(delta):
		pass   # (nor at the card table: PlayerCards)
	elif _range.tick(delta):
		pass   # (nor in a lane of the firing range: PlayerRange)
	elif _copilot.tick(delta, input):
		pass   # (nor in the seat beside Hunker: PlayerCopilot)
	elif _dinner.tick(delta, input):
		pass   # (you're sat at a table with your stew: PlayerMeal moves you)
	elif walking and not _lifting:
		_walk_obstacles()
		if _facing != "":
			input = _talk_view.back_off(_walk.yaw, _walk.pos, _facing_at())
		elif input != Vector2.ZERO:
			_walk.yaw += _talk_view.yours()
		if _walk.step(input, delta):
			Sfx.play("step_deck", 0.0, 0.05)
	_glide(delta)
	_face_talk(delta)
	_drink.tick(delta)
	_brig.tick(delta)
	_works.tick(delta)
	_hall.tick(delta)
	_board.tick(delta)
	_side_door(delta)
	_show_rooms(walking or _moving_view)
	_wave_hello()
	_hunker_hail()
	# Off out in the corridor or the bunk room (nobody's looking at it), up
	# in the cockpit, and while the intel is closed to you.
	var out := (walking and (_walk.pos.dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL)) > RoomDressing.RADIUS + 0.8 \
			or _walk.pos.dot(RoomDressing.wall_out(RoomDressing.MESS_WALL)) > RoomDressing.RADIUS + 0.8)) \
		or (_intel_closed() and _holocall == null) or _deck != "hub"
	if holo.visible == out:
		holo.visible = not out
	_feet.tick(delta)
	_apply_view()
	_update_walk_ui(delta)


const TREMOR := 2.4             # seconds the ship shudders (tremor)
var _tremor := INF              # how long ago that began


## Something far below in the hull lets go: a low rumble, and the view shivers
## with the deck and settles.
func tremor() -> void:
	_tremor = 0.0
	Sfx.play("hull_quake", -13.0)
	_roam.startle()


## How far the view is off its place right now: quick to come, slow to die
## away, and no two swings the same.
func _shudder() -> Transform3D:
	var k := smoothstep(0.0, 0.18, _tremor) * pow(1.0 - _tremor / TREMOR, 2.0)
	var t := _tremor * TAU
	return Transform3D(Basis.from_euler(Vector3(sin(t * 5.3) + 0.6 * sin(t * 8.7 + 1.0), 0.5 * sin(t * 4.1 + 2.0), 0.8 * sin(t * 6.1 + 0.5)) * 0.0042 * k),
		Vector3(0.4 * sin(t * 4.7), sin(t * 6.9 + 0.7), 0.0) * 0.006 * k)


var _keys: BaseMaterial3D       # the lit keys round the holotable's rim

## Where the camera is: your eyes, the holotable view, or a glide between.
func _apply_view() -> void:
	if _camera == null:
		return
	if staged != null:
		_dress_view(true)
		return
	var to_xf := eyes() if walking else _table_xf
	var to_fov := WALK_FOV if walking else TABLE_FOV
	if walking and _cards != null and _cards.sits():
		to_fov = _cards.wide(WALK_FOV)
	elif walking and _range != null and _range.shoots():
		to_fov = _range.wide(WALK_FOV)
	if _moving_view:
		var k := _view_p
		var q := _from_xf.basis.get_rotation_quaternion().slerp(to_xf.basis.get_rotation_quaternion(), k)
		_camera.transform = Transform3D(Basis(q), _from_xf.origin.lerp(to_xf.origin, k))
		_camera.fov = lerpf(_from_fov, to_fov, k)
	else:
		_camera.transform = to_xf if _tremor >= TREMOR else to_xf * _shudder()
		_camera.fov = to_fov
		if _desk_k > 0.0 and _deck == "hangar":
			# At the deck console: the view stands back so the ship, the bay and
			# the panes round them all fit.
			# (With the attack shuttle in: from the mouth's side, all of her with
			# her nose and the ramp in front, since from the console there is
			# only her stern to see.)
			var base: Vector3 = (_decks.hangar.root as Node3D).position
			var eye := base + (SHUTTLE_EYE if _desk_shuttle else HangarDesk.EYE)
			var look := base + (SHUTTLE_LOOK if _desk_shuttle else HangarDesk.LOOK)
			if mustering:
				# (the squad pick is a list down the left: she stands to the right of it)
				look = base + (SHUTTLE_PICK if _desk_shuttle else GUNSHIP_PICK)
			var k := _desk_k * _desk_k * (3.0 - 2.0 * _desk_k)
			var there := Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)
			_camera.transform = to_xf.interpolate_with(there, k)
			_camera.fov = lerpf(to_fov, HangarDesk.FOV, k)
			var door := ShipDecks.SHUTTLE_AT + SHUTTLE_DOOR if _desk_shuttle else ShipDecks.LAAT_AT + Vector3(1.6, 1.5, 0.4)
			gunship_door = _camera.unproject_position(base + door) if k > 0.98 else Vector2.INF
			_desk.set_door(gunship_door)
		if _fighter_k > 0.0 and _deck == "hangar":
			var off: Vector3 = (_decks.hangar.root as Node3D).position
			var k := _fighter_k * _fighter_k * (3.0 - 2.0 * _fighter_k)
			var there := Transform3D(Basis.looking_at(FIGHTER_LOOK - FIGHTER_EYE, Vector3.UP), off + FIGHTER_EYE)
			_camera.transform = _camera.transform.interpolate_with(there, k)
			_camera.fov = lerpf(_camera.fov, 50.0, k)
	if _range != null:
		_range.follow(_camera.global_transform)
	_dress_view(walking or _moving_view)


func _dress_view(on_foot: bool) -> void:
	# The beams and the projector housing only while you're on your feet:
	# from the table they'd hang between you and the map. The same goes for
	# the starfield dome, the corridor and the bunk room; the table keeps its
	# old flat star screen behind the window.
	_camera.set_cull_mask_value(RoomDressing.OVERHEAD_LAYER, on_foot)
	_camera.set_cull_mask_value(RoomDressing.ANNEX_LAYER, on_foot)
	_camera.set_cull_mask_value(RoomDressing.TABLE_LAYER, not on_foot)
	if holo != null and holo.names != null:
		holo.names.at_table = not on_foot
	if _keys != null:
		# (seen through the map, a bright key looks like a world)
		var over := (_view_p if _moving_view else 1.0) if not walking and staged == null else ((1.0 - _view_p) if _moving_view else 0.0)
		_keys.emission_energy_multiplier = lerpf(RoomDressing.KEYS_LIT, RoomDressing.KEYS_LOW, over)
	# The sky and what hangs in it go where you go.
	_outside.stand(_deck, _camera.global_position)
	_show_rooms(on_foot)


## Glide the camera from where it is now to where the mode wants it. It starts
## from where the camera is BEFORE the table view is worked out, and it runs on
## the frame clock with long frames cut short, so a hitch can't skip it.
func _start_glide() -> void:
	_from_xf = _camera.transform
	_from_fov = _camera.fov
	_moving_view = true
	_view_t = 0.0
	_view_p = 0.0
	if _view_tw and _view_tw.is_valid():
		_view_tw.kill()
	_set_mode_ui()


## Move the glide on by one frame.
func _glide(delta: float) -> void:
	if not _moving_view:
		return
	_view_t += minf(delta, 0.05)
	var k := clampf(_view_t / MOVE_TIME, 0.0, 1.0)
	_view_p = 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) / 2.0
	if k >= 1.0:
		_moving_view = false
		_view_p = 1.0
		_set_mode_ui()


## Walk up to the holotable: the view glides from your eyes into the map
## view, from the side of the table you're standing at.
## Aboard the Bastion the intel is closed to you (command told Minks to keep
## you in the dark for now, just in case, because of the chip).
## (And aboard the Mixoo-1 until the outpost is taken: she is down in a canyon
## with a fight to get to, and the gunship waits in the hangar.)
func _intel_closed() -> bool:
	return Prologue.step() == "setup" or Muster.waiting() == "outpost"


func at_table() -> bool:
	return _table_ui.visible


## Are you sat at the card table in the mess (PlayerCards)?
func at_cards() -> bool:
	return _cards != null and _cards.points()


## Or in a lane of the firing range (PlayerRange)?
func at_range() -> bool:
	return _range != null and _range.shoots()


## Up from it at once, the game off (another campaign is loaded), and out of
## the lane.
func leave_cards() -> void:
	if _cards != null:
		_cards.clear()
		_range.clear()
		_drink.clear()
		_copilot.clear()
		_brig.clear()
		_hall.clear()
		_works.clear()


func enter_table() -> void:
	if not walking:
		return
	if _intel_closed():
		if Muster.waiting() == "outpost":
			toast("First: the outpost. Gunship: hangar.")
		else:
			Game.speak.emit("minks", "Not yet, sir. Command's orders: the intel stays closed to you for now.", "")
		return
	walking = false
	_free_cursor = false
	holo.visible = true
	var p := Vector2(_walk.pos.x, _walk.pos.z)
	if p.length() > 0.2:
		_yaw = atan2(p.x, p.y)
	_pitch = clampf(_pitch, 40.0, 70.0)
	_start_glide()
	_update_camera()
	Sfx.play("holo_on")


## Step back from the table and walk again, on the side you were looking from.
func leave_table() -> void:
	if walking:
		return
	_set_deck("hub")
	walking = true
	_free_cursor = false
	_walk_obstacles()
	var side := Vector3(sin(_yaw), 0, cos(_yaw))
	var p := _walk.resolve(Vector2(side.x, side.z) * 2.15)
	_walk.pos = Vector3(p.x, RoomDressing.floor_at(p), p.y)
	_walk.yaw = atan2(side.x, side.z)
	_walk.pitch = -0.3
	_walk.vel = Vector3.ZERO
	_tag.hide()
	_start_glide()


## On foot just inside the blast door, looking at the table.
func walk_from_door() -> void:
	if _dinner != null:
		_dinner.clear()
		leave_cards()
	if _view_tw and _view_tw.is_valid():
		_view_tw.kill()
	walking = true
	_moving_view = false
	_free_cursor = false
	_set_deck("hub")
	_walk.pos = _dressing.spawn
	_walk.yaw = _dressing.spawn_yaw
	_walk.pitch = -0.06
	_walk.vel = Vector3.ZERO
	_look_ahead()
	_apply_view()
	_set_mode_ui()


## The side doors slide open as you walk up to them and shut behind you: the
## corridor's, the medbay's, the mess hall's, and down in the hangar the
## reactor room's and the firing range's behind it, the brig's and the memorial
## hall's.
func _side_door(delta: float) -> void:
	for key in ["side_door", "med_door", "mess_door", "engine_door", "range_door", "brig_door", "memorial_door"]:
		var on := "hangar" if key in ["engine_door", "range_door", "brig_door", "memorial_door"] else "hub"
		var sd: Dictionary = (_dressing if on == "hub" else _decks.get("hangar", {}) as Dictionary).get(key, {})
		if sd.is_empty():
			continue
		var at: Vector3 = sd.at
		var near: bool = not bool(sd.get("sealed", false)) and ((Vector2(_walk.pos.x - at.x, _walk.pos.z - at.z).length() < 2.3 and absf(_walk.pos.y - at.y) < 2.0 and walking and _deck == on and not bool(sd.get("shut", false))) or _roam.at_door(at) or _droid.at_door(at))
		var was := float(sd.get("k", 0.0))
		var now := move_toward(was, 1.0 if near else 0.0, delta / 0.6)
		sd.k = now
		if key == "side_door":
			_door_open = now
		if (was == 0.0 and now > 0.0) or (was == 1.0 and now < 1.0):
			# (a clone going through one across the room is quieter)
			var far := _camera.global_position.distance_to(at) if _camera != null else 0.0
			if far < 14.0:
				Sfx.play("door_open" if now > was else "door_close", -maxf(0.0, far - 2.5) * 1.6, 0.04)
		var k := now * now * (3.0 - 2.0 * now)
		for l in sd.leaves:
			(l[0] as Node3D).position.x = lerpf(float(l[1]), float(l[2]), k)


# ================================================================ the lift and the decks

## Aboard the Bastion (the setup) the lift stays locked: the cockpit is the
## Mixoo-1's.
func lift_locked() -> bool:
	return Prologue.step() in ["rescue", "setup", "sabotage"]


func _lift_of(deck: String) -> Dictionary:
	if deck == "hub":
		return _dressing.get("lift", {})
	return (_decks.get(deck, {}) as Dictionary).get("lift", {})


func _deck_y() -> float:
	return 0.0 if _deck == "hub" else float((_decks[_deck] as Dictionary).y)


func _lift_label(to: String) -> String:
	match to:
		"cockpit":
			return "Up: cockpit"
		"hangar":
			return "Down: hangar"
		_:
			return "Up: war room" if _deck_y() < 0.0 else "Down: war room"


## Tab: the comlink. (Here, before the buttons get the key.)
func _input(event: InputEvent) -> void:
	if staged != null or not visible or not (event is InputEventKey) or not event.pressed or event.echo or event.keycode not in [KEY_TAB, KEY_ESCAPE]:
		return
	if _comlink != null and _comlink.visible:
		_comlink.close()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_TAB and not (get_viewport().gui_get_focus_owner() is LineEdit) and not _ui_busy() and not _moving_view:
		open_comlink()
		get_viewport().set_input_as_handled()


## Put the walker on a deck: its floor plan and floor height.
func _set_deck(deck: String) -> void:
	var came := _deck != deck
	_deck = deck
	catwalk.up = false
	if catwalk.going != 0:
		_lifting = false           # (taken off the ladder half way up)
	catwalk.going = 0
	catwalk.own.stop()
	craft_check(came)
	if deck == "hub":
		_walk.walls = _dressing.walls
		_walk.boxes = _dressing.boxes.duplicate()
		_walk.floor_at = RoomDressing.floor_at
	else:
		var d: Dictionary = _decks[deck]
		var y := float(d.y)
		_walk.walls = d.walls
		_walk.boxes = d.boxes
		_walk.floor_at = hangar_floor if deck == "hangar" else func(_p: Vector2) -> float: return y
	for k in _decks:
		((_decks[k] as Dictionary).root as Node3D).visible = k == deck or _lifting
	if deck == "hangar":
		dress_fighters()
		catwalk.own.ready()
		dress_team_pad()
		if _brig != null:
			_brig.refresh()
			_works.refresh()
			_hall.refresh(true)
			_board.refresh(true)
		ShipDecks.shuttle_of(_decks.hangar)     # (made now, and not when you press the terminal's key)
	_walk_obstacles()


## How high the hangar's deck is at (x, z), from where you stand: in the brig it
## goes up (BrigRoom.floor_at).
func hangar_floor(p: Vector2) -> float:
	var y := float(_decks.hangar.y)
	return y + BrigRoom.floor_at(p, _walk.pos.y - y)


## Your fighter and your wing pilot's stand on their cradles once Hunker has
## given them to you, in the paint you picked.
func dress_fighters() -> void:
	if staged != null or not _decks.has("hangar"):
		return
	FlightDeck.dress(_decks.hangar)


## On your feet in the hangar all at once: "hangar" by the lift, "catwalk" up
## by your fighter (home from a flight).
func stand_on_deck(where: String) -> void:
	if _dinner != null:
		_dinner.clear()
	leave_cards()
	if _view_tw and _view_tw.is_valid():
		_view_tw.kill()
	walking = true
	_moving_view = false
	_view_p = 1.0
	_free_cursor = false
	_lifting = false
	look_at_fighter(false, true)
	_stand_in("hangar", "")
	if where == "catwalk":
		catwalk.put()
	_apply_view()
	_set_mode_ui()


## The pages about your fighter are a list down the left (FlightPlan, WingShop):
## the view stands behind the terminal, with her to the right of it.
const FIGHTER_EYE := Vector3(16.6, 7.6, -4.5)
const FIGHTER_LOOK := Vector3(14.6, 4.0, 5.2)
var _fighter_k := 0.0
var _fighter_tw: Tween

func look_at_fighter(on: bool, now := false) -> void:
	if on and (_deck != "hangar" or not walking):
		return
	if _fighter_tw != null and _fighter_tw.is_valid():
		_fighter_tw.kill()
	if now:
		_fighter_k = 0.0
		return
	_fighter_tw = create_tween()
	_fighter_tw.tween_property(self, "_fighter_k", 1.0 if on else 0.0, 0.6)


## The little holograms on the detachment terminal: the men of your first
## detachment, their leader in front, standing still.
func dress_team_pad(team := {}) -> void:
	var pad: Node3D = (_decks.get("hangar", {}) as Dictionary).get("team_pad")
	if pad == null:
		return
	if team.is_empty():
		var ship := Game.mixoo_ship()
		for sq in ship.get("squads", []):
			if team.is_empty() and not sq.troopers.is_empty():
				team = sq
	var men: Array = team.get("troopers", []).duplicate()
	men.sort_custom(TeamSize.before)
	men = men.slice(0, 5)
	var key := str(men.map(TrooperRig.look_for))
	if String(pad.get_meta("key", "")) == key:
		return
	pad.set_meta("key", key)
	for c in pad.get_children():
		c.queue_free()
	var mat := ShaderMaterial.new()
	mat.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
	mat.set_shader_parameter("strength", 1.1)
	const SMALL := 0.27
	var spots := TeamStage.formation(men.size(), true)
	for i in men.size():
		var rig := TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(men[i]), true)
		rig.anim_set = "loco"
		rig.scale = Vector3.ONE * SMALL
		var at: Vector3 = spots[i] * Vector3(SMALL * 0.78, 0, SMALL * 0.8)
		rig.position = Vector3(-at.x, 0, 0.12 - at.z)       # (they face you, out into the bay)
		rig.rotation.y = PI
		pad.add_child(rig)
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = 11.0
			if g.mesh != null:
				for k in g.mesh.get_surface_count():
					g.set_surface_override_material(k, mat)
	# (one pose is enough: they cost nothing once they stand)
	get_tree().create_timer(0.6).timeout.connect(func():
		for c in pad.get_children():
			c.process_mode = Node.PROCESS_MODE_DISABLED)


## Take the lift: the doors open, you step in and turn round, they shut, a
## short ride (a dip to black), and you step out on the other deck.
func ride_lift(to: String) -> void:
	if _lifting or not walking:
		return
	if lift_locked():
		Sfx.play("ui_refused")
		toast("Lift locked: system check")
		return
	if not _decks.has(to) and to != "hub":
		Sfx.play("ui_refused")
		toast("Hangar deck: locked")
		return
	var from: Dictionary = _lift_of(_deck)
	var dest: Dictionary = _lift_of(to)
	if from.is_empty() or dest.is_empty():
		return
	if not _roam.give_lift(_deck, to):
		Sfx.play("ui_refused")
		toast("Lift in use: %s" % Cast.short_of(_roam.lift_rider()))
		return
	_lifting = true
	_tag.hide()
	for k in _decks:
		((_decks[k] as Dictionary).root as Node3D).visible = true
	_make_fade()
	Sfx.play("ui_confirm", 2.0)
	var p0 := _walk.pos
	var yaw0 := _walk.yaw
	var pitch0 := _walk.pitch
	var car: Vector3 = from.car
	car.y = p0.y
	var tw := create_tween()
	tw.tween_callback(func(): Sfx.play("lift_doors", 0.0, 0.03))
	tw.tween_method(func(k: float): ShipDecks.set_doors(from, k), 0.0, 1.0, 0.7)
	tw.tween_method(func(k: float):
		var e := k * k * (3.0 - 2.0 * k)
		_walk.pos = p0.lerp(car, e)
		_walk.yaw = lerp_angle(yaw0, float(from.out_yaw), e)
		_walk.pitch = lerpf(pitch0, -0.04, e), 0.0, 1.0, 1.5)
	tw.tween_callback(func(): Sfx.play("lift_doors", 0.0, 0.03))
	tw.tween_method(func(k: float): ShipDecks.set_doors(from, 1.0 - k), 0.0, 1.0, 0.7)
	var ride := []
	tw.tween_callback(func(): ride.append(Sfx.play("lift_ride")))
	tw.tween_method(func(k: float): _fade.modulate.a = k, 0.0, 1.0, 0.6)
	tw.tween_callback(func():
		_set_deck(to)
		var c2: Vector3 = dest.car
		c2.y = _deck_y()
		_walk.pos = c2
		_walk.yaw = float(dest.out_yaw)
		_walk.pitch = -0.04
		Sfx.play("ui_confirm", -2.0))
	tw.tween_interval(0.5)
	tw.tween_method(func(k: float): _fade.modulate.a = 1.0 - k, 0.0, 1.0, 0.6)
	tw.tween_callback(func():
		Sfx.fade_out(ride[0], 0.5)
		Sfx.play("lift_doors", 0.0, 0.03))
	tw.tween_method(func(k: float): ShipDecks.set_doors(dest, k), 0.0, 1.0, 0.7)
	var c3: Vector3 = dest.car
	var out: Vector3 = dest.step
	tw.tween_method(func(k: float):
		var e := k * k * (3.0 - 2.0 * k)
		var y := _deck_y()
		_walk.pos = Vector3(c3.x, y, c3.z).lerp(Vector3(out.x, y, out.z), e), 0.0, 1.0, 1.1)
	tw.tween_callback(func():
		_lifting = false
		_fade.hide()
		_set_deck(to)
		if to == "cockpit":
			Game.flags["cockpit_seen"] = true
		Sfx.play("lift_doors", 0.0, 0.03))
	tw.tween_method(func(k: float): ShipDecks.set_doors(dest, 1.0 - k), 0.0, 1.0, 0.7)


## Hunker: at the war room's window aboard the Bastion, in the Mixoo-1's
## pilot seat after.
func _place_hunker() -> void:
	if not _crew.has("hunker") or _hunker_spots.is_empty():
		return
	var rig: TrooperRig = _crew["hunker"]
	var up := not lift_locked()
	if bool(rig.get_meta("seated", false)) == up and rig.has_meta("placed"):
		return
	rig.set_meta("placed", true)
	rig.set_meta("seated", up)
	var spot: Array = _hunker_spots["cockpit" if up else "hub"]
	var at: Vector3 = spot[0]
	var face: Vector3 = spot[1]
	rig.position = at
	rig.look_at(Vector3(face.x, at.y, face.z), Vector3.UP, true)
	if up:
		rig.play_cycle([["sitting_idle", 14.0, 26.0], ["sitting_talking", 8.0, 14.0]], 0.2)
		rig.talk_turn = 15.0
	else:
		rig.play_cycle([["unarmed_idle", 24.0, 45.0], ["gest/weight_shift", 9.0, 18.0], ["bored", 10.5, 10.7]], 0.2)
		rig.talk_turn = 0.0
	_base_moves.erase("hunker")
	_roam.moved("hunker")
	if _copilot != null and up:
		_copilot.pilot.placed(rig)


# ================================================================ the locker room

## Crowe, Finch and Looker change in the locker room with their helmets off,
## each with hair of his own. They're built with the bunk room's clones
## (_build_bunkers, spots with "bare"); each one's helmet lies where he put it.
var _talking_trooper: TrooperRig = null   # who say_trooper's lines belong to (the medbay medic)


## Pte. Bell (hub id torque): at his console in the war room aboard the
## Bastion, then down in the hangar keeping the gunship ready (the crew are
## spread over the ship so you meet them one at a time).
var _bell_hub := Transform3D.IDENTITY

func _place_bell() -> void:
	if not _crew.has("torque") or not _decks.has("hangar"):
		return
	var rig: TrooperRig = _crew["torque"]
	var down := not lift_locked()
	if bool(rig.get_meta("hangar", false)) == down and rig.has_meta("placed"):
		return
	rig.set_meta("placed", true)
	rig.set_meta("hangar", down)
	if down:
		var sp: Dictionary = (_decks.hangar as Dictionary).bell
		var at: Vector3 = sp.at
		var face: Vector3 = sp.face
		rig.pose = ""
		rig.position = at
		rig.look_at(Vector3(face.x, at.y, face.z), Vector3.UP, true)
		rig.anim_set = "hub"
		rig.play_cycle([["standing", 12.0, 20.0], ["unarmed_idle", 8.0, 14.0], ["gest/weight_shift", 8.0, 14.0]], 0.2)
	else:
		rig.anim_cycle = []
		rig.pose = "console"
		rig.transform = _bell_hub
	_roam.moved("torque")


## Once you're aboard the Mixoo-1, Hunker calls down from the cockpit (once)
## and the crew point you up there until you've been: he shows you the ropes
## for space battles.
func _hunker_hail() -> void:
	if lift_locked() or bool(Game.flags.get("cockpit_hail", false)) or not walking or _deck != "hub":
		return
	if Muster.waiting() == "outpost":
		return      # (first the outpost: the gunship is waiting in the hangar)
	Game.flags["cockpit_hail"] = true
	Sfx.play("call_in")
	Game.speak.emit("hunker", "I'm up in the cockpit, sir! Come up and say hi. Lift's at the back of the war room.", "on the comm")


# ================================================================ the bunk room

## Some of your clones resting in the bunk room behind the side door: clones
## from your armies, not the story crew, the ones at home first, wounded
## ones on the bunks. Rebuilt only when who's there changes.
func _build_bunkers() -> void:
	var spots: Array = _dressing.get("bunk_spots", []).duplicate()
	if spots.is_empty():
		return
	if _roam.closed("mess"):
		spots = spots.map(func(sp): return CrewLife.no_table(sp) if CrewLife.room_at(sp.at) == "mess" else sp)
	# Aboard the Mixoo-1 Plasma is on reactor duty (there is no engineer). On
	# the Bastion the lift is locked, so he rests in the bunk room like the
	# others.
	var duty: Dictionary = (_decks.get("hangar", {}) as Dictionary).get("duty", {})
	Cast.posted.clear()
	if not duty.is_empty() and not lift_locked() and not Cast.gone(String(duty.who)):
		spots = spots.filter(func(sp): return String(sp.get("who", "")) != String(duty.who))
		spots.append(duty)
		Cast.posted[String(duty.who)] = String(duty.room)
	# The locker room's three have their helmets off: their looks and
	# portraits show it.
	Cast.bare.clear()
	for sp in spots:
		if bool(sp.get("bare", false)) and not _roam.is_out(String(sp.who)):
			Cast.bare[String(sp.who)] = true
	for id in _roam.eating_bare():
		Cast.bare[id] = true
	var here := []   # [id, his trooper or {}, spot]
	for sp in spots:
		var id := String(sp.get("who", ""))
		var ci := Cast.info(id)
		if ci.is_empty() or Cast.gone(id) or Cast.away(id):
			continue
		var t := aboard_as(id)
		if ci.has("joins") and t.is_empty():
			continue   # not here yet, or fallen
		here.append([id, t, sp])
	var key := ",".join(here.map(func(e): return "%s:%d:%s:%s" % [e[0], int(e[1].get("uid", -1)), Cast.look_of(e[0], true), String(e[2].get("room", "")) + ("+" if CrewGuard.carries(e[1]) else "")]))
	if key == _bunk_key:
		return
	_bunk_key = key
	for e in here:
		var was: Dictionary = _bunker(e[0])
		if not was.is_empty() and (was.spot.at as Vector3).distance_to(e[2].at) > 0.1:
			_roam.moved(e[0])
	for b in _bunkers:
		(b.rig as Node3D).queue_free()
		if b.get("helmet") != null and is_instance_valid(b.helmet):
			(b.helmet as Node3D).queue_free()
	_bunkers = []
	for e in here:
		var id: String = e[0]
		var sp: Dictionary = e[2]
		var rig := TrooperRig.create(TROOPER_HEIGHT, Color.WHITE, Guns.plain(Cast.look_of(id, true)), CrewGuard.carries(e[1]))
		rig.position = sp.at
		rig.anim_set = "hub"
		rig.anim = String(sp.anim)
		add_child(rig)
		var face: Vector3 = sp.face
		rig.look_at(Vector3(face.x, rig.position.y, face.z), Vector3.UP, true)
		_annex_layer.call_deferred(rig, int(sp.get("layer", RoomDressing.ANNEX_LAYER)))
		# His helmet where he put it down: on the bench, on the floor.
		var hm: Node3D = null
		if bool(sp.get("bare", false)):
			for h in _dressing.get("lock_spots", {}).get("helmets", []):
				if String(h[0]) == id:
					hm = rig.take_off("helmet")
					if hm:
						add_child(hm)
						hm.position = h[1]
						hm.rotation.y = float(h[2])
						_annex_layer.call_deferred(hm)
		var off_out: bool = bool(sp.get("bare", false)) and _roam.is_out(id)
		if hm != null:
			hm.visible = not off_out
		if bool(sp.get("bare", false)) and not off_out:
			rig.wear(false)
		_bunkers.append({"id": id, "uid": int(e[1].get("uid", -1)), "rig": rig, "spot": sp, "t": e[1], "helmet": hm, "out": off_out})


## Does he have his helmet off at his post in the locker room?
func bare_headed(id: String) -> bool:
	return bool((_bunker(id).get("spot", {}) as Dictionary).get("bare", false))


## A locker room clone puts his helmet on to go out, and off again when he's
## back. The one on the bench is gone while he wears it.
func helmet_on(id: String, yes: bool) -> void:
	var b := _bunker(id)
	if b.is_empty() or not bare_headed(id) or bool(b.get("out", false)) == yes:
		return
	b.out = yes
	if yes:
		Cast.bare.erase(id)
	else:
		Cast.bare[id] = true
	(b.rig as TrooperRig).wear(yes)
	if b.get("helmet") != null and is_instance_valid(b.helmet):
		(b.helmet as Node3D).visible = not yes


## The trooper he is in one of your armies, with his class and his wounds, or
## {}: by his number if he came as a joiner (Halves is Vulpes, CT-4417).
func aboard_as(id: String) -> Dictionary:
	var num := String(Cast.info(id).get("joins", ""))
	if num == "":
		return Game.cast_trooper(id)
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if String(t.get("num", "")) == num and t.has("uid"):
					return t
	return {}


## The rooms off the war room, each with its own lights: the corridor's and
## the mess hall.
func _annexes() -> Array:
	return [_dressing.get("annex"), _dressing.get("med"), _dressing.get("mess")].filter(func(n) -> bool: return n != null)


## Only the rooms you're in, or can see into through an open door, are drawn:
## the rest are behind shut doors and would only cost frames.
func _show_rooms(on_foot: bool) -> void:
	var p := _walk.pos
	var out3 := p.dot(RoomDressing.wall_out(3))
	var hub := on_foot and _deck == "hub"
	var in_med := hub and out3 > RoomDressing.HALL_END
	var in_hall := hub and out3 > RoomDressing.RADIUS and not in_med
	var in_mess := hub and p.dot(RoomDressing.wall_out(RoomDressing.MESS_WALL)) > RoomDressing.RADIUS
	var ajar := func(info: Dictionary, key: String) -> bool:
		return float((info.get(key, {}) as Dictionary).get("k", 0.0)) > 0.0
	var side: bool = ajar.call(_dressing, "side_door")
	var med: bool = ajar.call(_dressing, "med_door")
	var hangar: Dictionary = _decks.get("hangar", {})
	var in_brig := _deck == "hangar" and BrigRoom.has(p)
	var cell_door: bool = ajar.call(hangar, "brig_door")
	var in_memorial := _deck == "hangar" and MemorialRoom.has(p)
	var hall_door: bool = ajar.call(hangar, "memorial_door")
	var in_range := _deck == "hangar" and p.z > RangeRoom.BACK + 0.2 and not in_brig and not in_memorial
	var gun_door: bool = ajar.call(hangar, "range_door")
	for e in [[_dressing.get("annex"), in_hall or side or med], [_dressing.get("med"), in_med or med],
			[_dressing.get("mess"), in_mess or ajar.call(_dressing, "mess_door")],
			[hangar.get("reactor"), _deck == "hangar" and ((p.z > ShipDecks.HG_BACK and not in_range and not in_brig and not in_memorial) or ajar.call(hangar, "engine_door") or gun_door)],
			[hangar.get("range"), _deck == "hangar" and (in_range or gun_door)], [hangar.get("brig"), _deck == "hangar" and (in_brig or cell_door)],
			# (and while it's dark anyway, so that the graphics card has met it)
			[hangar.get("memorial"), _deck == "hangar" and (in_memorial or hall_door or _lifting) and _hall != null and _hall.open()]]:
		if e[0] != null and (e[0] as Node3D).visible != bool(e[1]):
			(e[0] as Node3D).visible = bool(e[1])
	# In one of those with the door shut the bay behind it isn't drawn at all.
	if _camera != null:
		for layer in [1, ShipDecks.DECK_LAYER, ShipDecks.CRAFT_LAYER]:
			_camera.set_cull_mask_value(layer, not (on_foot and (in_range and not gun_door or in_brig and not cell_door or in_memorial and not hall_door)))
	# (and whoever is in them)
	if _cook != null:
		_cook.visible = (_dressing.mess as Node3D).visible and not lift_locked() and not WorksSite.shut(_dressing, "mess")
	for b in _bunkers:
		if String(b.spot.get("room", "")) == "reactor" and not _roam.has(String(b.id)):
			(b.rig as Node3D).visible = (hangar.reactor as Node3D).visible


var _warm_torch: Node3D

## Every room at once, for RoomWarm to look into; off puts them away again.
## Nothing moves meanwhile.
func warm(on: bool) -> void:
	if on:
		visible = true
	set_process(not on)
	if _range != null:
		_range.warm(on)
	if _brig != null:
		_brig.warm(on)
	if _cards != null:
		_cards.warm(on)
	_outside.warm(on)
	_droid.warm(on)
	if _works != null:
		_works.warm(on)
		_hall.warm(on)
		_board.warm(on)
	for r in [_dressing.get("annex"), _dressing.get("med"), _dressing.get("mess"), (_decks.get("hangar", {}) as Dictionary).get("reactor"), (_decks.get("hangar", {}) as Dictionary).get("range"), (_decks.get("hangar", {}) as Dictionary).get("brig"), (_decks.get("hangar", {}) as Dictionary).get("memorial") if _hall != null and _hall.open() else null]:
		if r != null:
			(r as Node3D).visible = on
	for k in _decks:
		((_decks[k] as Dictionary).root as Node3D).visible = on or k == _deck
	if on and _decks.has("hangar"):
		_warm_torch = CrewTools.warm((_decks.hangar as Dictionary).root, Vector3(5.2, 1.7, 10.5))
	elif _warm_torch != null:
		_warm_torch.queue_free()
		_warm_torch = null
	if not on:
		_camera.make_current()
		_apply_view()


## Where RoomWarm stands: [room's name, eye, what it looks at] in the world.
func warm_spots() -> Array:
	var out := []
	for k in 4:
		out.append(["War room", Vector3(0, 2.1, 0), Vector3(0, 1.5, -5).rotated(Vector3.UP, k * PI / 2.0)])
	out.append(["Holotable", Vector3(0, 2.6, 2.4), Vector3(0, HOLO_Y, 0)])
	var annex := func(x: float, y: float, z: float) -> Vector3:
		return RoomDressing.wall_along(RoomDressing.SIDE_WALL) * x + RoomDressing.wall_out(RoomDressing.SIDE_WALL) * z + Vector3(0, y, 0)
	var mess := func(x: float, y: float, z: float) -> Vector3:
		return RoomDressing.wall_along(RoomDressing.MESS_WALL) * x + RoomDressing.wall_out(RoomDressing.MESS_WALL) * z + Vector3(0, y, 0)
	for e in [["Corridor", 1.95, 9.0, 1.95, 15.0], ["Corridor", 1.95, 14.8, 1.95, 9.0], ["Bunks", 0.4, 12.5, -7.0, 12.8], ["Bunks", -7.0, 12.6, 0.4, 12.8],
			["Armoury", 3.7, 12.2, 6.6, 13.6], ["Armoury", 5.2, 14.2, 4.6, 9.9], ["Medbay", 1.95, 16.3, 2.2, 20.8], ["Medbay", 2.2, 20.4, 1.9, 16.0]]:
		out.append([e[0], annex.call(e[1], 1.6, e[2]), annex.call(e[3], 1.2, e[4])])
	for e in [["Mess hall", 2.1, 9.3, -1.6, 15.6], ["Mess hall", -1.6, 16.6, 2.6, 11.0]]:
		out.append([e[0], mess.call(e[1], 1.6, e[2]), mess.call(e[3], 1.2, e[4])])
	for e in [["Cockpit", "cockpit", Vector3(0, 1.6, 2.6), Vector3(0, 1.1, -2.6)], ["Cockpit", "cockpit", Vector3(0, 1.6, -0.9), Vector3(0, 1.3, 3.2)],
			["Hangar", "hangar", Vector3(6.4, 1.8, 13.0), Vector3(-3.0, 2.4, -6.0)], ["Hangar", "hangar", Vector3(-7.5, 1.8, -28.0), Vector3(-1.0, 3.2, 4.0)],
			["Reactor room", "hangar", Vector3(-6.0, 1.7, ReactorRoom.Z.x + 0.6), Vector3(-5.5, 2.4, ReactorRoom.CORE.z)], ["Reactor room", "hangar", Vector3(-0.6, 1.7, ReactorRoom.Z.x + 10.2), Vector3(-6.4, 2.0, ReactorRoom.Z.x + 3.6)],
			["Firing range", "hangar", Vector3(RangeRoom.DOOR_X, 1.6, RangeRoom.Z0 + 0.4), Vector3(RangeRoom.DOOR_X, 1.2, RangeRoom.END)],
			["Firing range", "hangar", Vector3(RangeRoom.DOOR_X, 1.6, RangeRoom.STAND), Vector3(RangeRoom.DOOR_X, 1.4, RangeRoom.BACK)],
			["Brig", "hangar", Vector3(BrigRoom.DOOR_X, 1.6, BrigRoom.Z0 + 0.4), BrigRoom.MID + Vector3(0, 1.2, 0)],
			["Brig", "hangar", BrigRoom.MID + Vector3(0, 2.0, -3.4), BrigRoom.MID + Vector3(0, 1.2, 3.0)], ["Brig", "hangar", BrigRoom.MID + Vector3(0, 2.0, 0.5), BrigRoom.MID + Vector3(0, 1.2, -5.0)]] + ([
			["Memorial hall", "hangar", Vector3(MemorialRoom.DOOR_X, 1.6, MemorialRoom.Z0 + 0.4), MemorialRoom.CROSS + Vector3(0, 1.4, 0)],
			["Memorial hall", "hangar", MemorialRoom.CROSS + Vector3(0.9, 1.6, 0.6), Vector3(MemorialRoom.DOOR_X, 1.2, MemorialRoom.Z0)]] if _hall.open() else []):
		if _decks.has(e[1]):
			var base := Vector3(0, float((_decks[e[1]] as Dictionary).y), 0)
			out.append([e[0], base + e[2], base + e[3]])
	return out


## The bunk room's clones are lit by its own lights only.
func _annex_layer(n: Node, layer := RoomDressing.ANNEX_LAYER) -> void:
	if not is_instance_valid(n):
		return
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 1 << (layer - 1)
	for c in n.get_children():
		_annex_layer(c, layer)


## The secrets you haven't found yet (Finds), each in its own room and put
## away with it. Aboard the Mixoo-1 only.
var _finds := {}               # id -> FindProp

func _place_finds() -> void:
	for id in _finds.keys():
		if Finds.found(id) or lift_locked():
			(_finds[id] as Node3D).queue_free()
			_finds.erase(id)
	if lift_locked():
		return
	for id in Finds.hidden():
		var info: Dictionary = Finds.LIST[id]
		var deck: Dictionary = _dressing if info.deck == "hub" else _decks.get(String(info.deck), {})
		if _finds.has(id) or not deck.get(String(info.room)) is Node3D:
			continue
		var p := FindProp.make(id)
		p.position = info.at
		p.rotation.y = float(info.yaw)
		(deck[String(info.room)] as Node3D).add_child(p)
		_finds[id] = p
		_annex_layer.call_deferred(p, int(info.get("layer", 1)))


## Every hiding spot shown (the developer menu, Finds.marked): a beam on it
## that no wall covers and a tag with its name, its room and how far. One on
## another deck has its tag at the lift that goes there.
var _spot_beams := {}          # id -> its beam

func _mark_spots(out: Array) -> void:
	var on := Finds.marked and not lift_locked()
	for id in Finds.LIST:
		var info: Dictionary = Finds.LIST[id]
		var deck: Dictionary = _dressing if info.deck == "hub" else _decks.get(String(info.deck), {})
		var root := deck.get(String(info.room)) as Node3D
		var here := on and root != null and String(info.deck) == _deck
		if here and not _spot_beams.has(id):
			var b := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.05
			cm.height = 1.6
			cm.radial_segments = 12
			b.mesh = cm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.no_depth_test = true
			m.render_priority = 100
			m.albedo_color = Color(Color(String(info.tint)), 0.75)
			b.material_override = m
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
			_spot_beams[id] = b
		if _spot_beams.has(id):
			(_spot_beams[id] as Node3D).visible = here
		if not on or root == null or _look_at == "find:" + id:
			continue
		var at: Vector3 = root.global_transform * (info.at as Vector3)
		var got := ". Found" if Finds.found(id) else ""
		if here:
			(_spot_beams[id] as Node3D).global_position = at + Vector3(0, 0.8, 0)
			out.append({"id": "spot_" + id, "at": at + Vector3(0, 0.1, 0), "lift": 90.0, "title": String(info.name), "amber": true,
				"sub": "%s, %d m%s" % [Finds.room_of(id), roundi(at.distance_to(_camera.global_position)), got]})
			continue
		for pn in _lift_of(_deck).get("panels", []):
			if String(pn.to) == String(info.deck):
				out.append({"id": "spot_" + id, "at": pn.at, "lift": 110.0, "title": String(info.name), "amber": true,
					"sub": "%s, %s%s" % [_lift_label(String(info.deck)), Finds.room_of(id).to_lower(), got]})


## The one you're standing over and looking at ("" = none). You have to be
## right there: no tag gives it away from across the room.
func _find_under(o: Vector3, d: Vector3) -> String:
	for id in _finds:
		var p: Node3D = _finds[id]
		if p.is_visible_in_tree() and HubWalk.ray_cylinder(o, d, p.global_position - Vector3(0, 0.05, 0), 0.17, 0.36) >= 0.0 \
				and Vector2(o.x - p.global_position.x, o.z - p.global_position.z).length() < float(Finds.LIST[id].get("reach", Finds.REACH)) \
				and _room_at(o) == _room_at(p.global_position):
			return id
	return ""


## Stew behind the mess hall's hatch, aboard the Mixoo-1 only.
var _cook: MessCook

func _place_cook() -> void:
	var sp: Dictionary = _dressing.get("cook", {})
	if _cook != null or sp.is_empty() or lift_locked():
		return
	var at: Vector3 = sp.at
	var face: Vector3 = sp.face
	var pose := Transform3D(Basis.IDENTITY, at).looking_at(Vector3(face.x, at.y, face.z), Vector3.UP, true)
	_cook = MessCook.create(pose.affine_inverse() * (sp.pot as Vector3))
	_cook.transform = pose
	add_child(_cook)
	_annex_layer.call_deferred(_cook)


## The bunk room clone you're looking at, or {}.
func _bunker(id: String) -> Dictionary:
	for b in _bunkers:
		if b.id == id:
			return b
	return {}


## Something a clone in the bunk room says when you walk up to him; the
## ones sitting on a bunk can also say the resting lines.


## Straight to the table view, no glide (the journey to Anaxes on the map).
func _table_now() -> void:
	if _brig != null:
		_brig.panels_shut()
		_works.panels_shut()
		_hall.clear()
	if _view_tw and _view_tw.is_valid():
		_view_tw.kill()
	walking = false
	_moving_view = false
	_free_cursor = false
	if _deck != "hub":
		_set_deck("hub")
	holo.visible = true
	_update_camera()
	_set_mode_ui()


func is_walking() -> bool:
	return walking


## The map's panes at the table, the tags on foot, and neither while a menu
## covers the room (they'd show through its glass).
func _sync_panes() -> void:
	var clear: bool = not (covered.is_valid() and covered.call()) and not (_comlink != null and _comlink.visible)
	_table_ui.visible = clear and not walking and not _moving_view
	var on_foot: bool = clear and walking and not _moving_view and not _desk.visible and not mustering and not (_brig != null and (_brig.busy() or _works.busy() or _hall.busy()))
	if _walk_ui.visible and not on_foot:
		_raise_toast(0.0)
	_walk_ui.visible = on_foot
	_toast_box.visible = clear and not (_hall != null and _hall.busy())


func _raise_toast(up: float) -> void:
	_toast_box.offset_top = -84.0 - up
	_toast_box.offset_bottom = -84.0 - up


## Show what belongs to the mode: the map's panes at the table; the tags,
## the objective and the comlink on foot.
func _set_mode_ui() -> void:
	if _walk_ui == null:
		return
	_sync_panes()
	_tag.hide()
	if not walking:
		_hud.tags.clear()
		for id in _spot_beams:
			(_spot_beams[id] as Node3D).visible = false
		_fit_soon()


func _walk_input(event: InputEvent) -> void:
	if not walking or _moving_view:
		return
	var busy := _ui_busy()
	if not busy and (_cards.input(event) or _range.input(event) or _hall.input(event) or _copilot.input(event)):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_walk.yaw += _talk_view.yours()
			_walk.look(event.relative)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if busy:
			return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# A right click frees the mouse for the buttons, and another locks it
			# again.
			_free_cursor = not _free_cursor
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and not _free_cursor:
			_interact()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and not busy:
		match event.keycode:
			KEY_E:
				_interact()
			KEY_F:
				_use_desk()
			KEY_ESCAPE:
				# (not the Esc that just closed a panel)
				if Engine.get_process_frames() - _busy_frame > 1:
					_hud.lesson.did("menu")
					menu_requested.emit()
			_:
				return
		get_viewport().set_input_as_handled()


var speaking := Callable()        # is whoever you talk to still saying his line? (main: the dialogue panel)
var text_box := Callable()        # and where on the screen the box with his words is, Rect2() when there's none
var _talker: TrooperRig           # who that is
var _talker_id := ""
var _talk_with := ""              # and whose talk it is: the others only chime in
var _watching := {}               # id -> rig: those who look round at you without a body to do it (CrewFlow.alone)


## His head goes with his words, and stops when he does. The two who don't
## stand on their own feet for it (Chime over his map, the medic who took over
## from Cider) look round at you as well.
func _mind_talker() -> void:
	if _talker == null and _watching.is_empty() and _came == "":
		return
	var here := _ui_busy()
	if not here:
		_hush_talker()
		_came = ""
	elif _came != "":
		_roam.came(_came)      # (once he's there he turns to you)
	elif _talker != null:
		if is_instance_valid(_talker) and _talker.flow != null:
			_talker.flow.talking = speaking.is_valid() and speaking.call()
		else:
			_talker = null
	for id in _watching.keys():
		var rig = _watching[id]
		var goes_on: bool = here and (id == _talker_id or id == _talk_with)
		if is_instance_valid(rig) and rig.flow != null:
			rig.flow.watch = _walk.pos + Vector3(0, HubWalk.EYE, 0) if goes_on and walking else null
		if not goes_on:
			_watching.erase(id)


## Your view turns to whoever you talk to, so that the text box doesn't hide his
## hands, and back when you're done (TalkView).
func _face_talk(delta: float) -> void:
	var box: Rect2 = text_box.call() if text_box.is_valid() else Rect2()
	if box.size == Vector2.ZERO or not walking or _moving_view or _lifting:
		_facing = ""
	var him := _facing_at() if _facing != "" else []
	_talk_view.tick(delta, Vector2(_walk.yaw, _walk.pitch), _walk.pos + Vector3(0, _walk.tall, 0), him, box, get_viewport().get_visible_rect().size, WALK_FOV)


## Do you stand before the man you talk to?
func faces_him() -> bool:
	return _facing != ""


## Your eyes, where they look right now (in a talk that isn't quite where you
## look yourself).
func eyes() -> Transform3D:
	return _talk_view.over(_walk.eye(), Vector2(_walk.yaw, _walk.pitch))


## Which way your body faces with them, and how much further down they look for
## the talk's sake.
func eyes_yaw() -> float:
	return _walk.yaw + _talk_view.off.x


func eyes_down() -> float:
	return -_talk_view.off.y


## You're somewhere else all at once: nothing is left of the last talk.
func _look_ahead() -> void:
	_facing = ""
	_talk_view = TalkView.new()


## The top of his head, and how low his hands come when he only stands or
## sits there: what you want to see of him.
func _facing_at() -> Array:
	if _facing == "stew" and _cook != null:
		return [_cook.global_position + Vector3(0, 1.95, 0), _cook.global_position + Vector3(0, 0.95, 0)]
	var rig: TrooperRig = _med_stand_in if _facing == "medic" else crew_rig(_facing)
	if rig == null or not is_instance_valid(rig) or not rig.visible:
		return []
	var bed := _roam.abed(_facing)
	if bed != null:
		return [bed.head() + Vector3(0, 0.25, 0), bed.middle()]
	var sk := rig.skeleton()
	if sk == null:
		return []
	var w := sk.global_transform
	var head := w * sk.get_bone_global_pose(sk.find_bone("ValveBiped.Bip01_Head1")).origin
	var hips := w * sk.get_bone_global_pose(sk.find_bone("ValveBiped.Bip01_Pelvis")).origin
	var mid := (head + hips) * 0.5
	var stands := smoothstep(0.62, 0.85, hips.y - rig.global_position.y)
	return [Vector3(mid.x, head.y + 0.22, mid.z), Vector3(mid.x, lerpf(hips.y - 0.14, rig.global_position.y + 0.74, stands), mid.z)]


## Somebody else has the word, or the talk is over.
func _hush_talker() -> void:
	if _talker != null and is_instance_valid(_talker) and _talker.flow != null:
		_talker.flow.talking = false
	if _talker_id != "":
		_roam.hushed(_talker_id)
	_talker = null
	_talker_id = ""


## The clone you're talking to says a line: he talks with his hands.
func crew_says(who: String, text: String) -> void:
	if not visible:
		return
	if who != _talker_id:
		_hush_talker()
	if _came != "" and who in [_came, _talk_with]:
		_facing = who      # (you look round at the one who came running, and back)
	if who == "stew" and _cook != null:
		_cook.gesture(["nod", "shake", "dismissing"].pick_random())
		return
	var rig := crew_rig(who)
	if rig == null:
		return
	if CrewFlow.of(rig) == null:
		if not _roam.nods(who) and can_gesture(rig):
			rig.gesture(GesturePick.for_line(text), 0.35)
		return
	# (whatever his hands are at: CrewFlow knows if it's only his head's)
	_talker = rig
	_talker_id = who
	if rig.flow.alone and walking:
		_watching[who] = rig
	_roam.speaks(who)
	if not rig.has_meta("job"):
		rig.gesture(GesturePick.for_line(text))


var _came := ""                   # who came running to join in the talk


## He isn't here, and he has something to say to this: he comes over at a run
## (CrewWalk.run_over). False if he can't. only_ask: would he?
func call_over(id: String, only_ask := false) -> bool:
	var at := _facing_at()
	if at.is_empty() or not _roam.run_over(id, at[0], only_ask):
		return false
	if not only_ask:
		_came = id
	return true


## Only a clone on his own two feet gestures: not one sitting (a seat, a crate,
## a bunk), leaning on a wall or with his hands on the table (the gestures are
## all standing ones and would pull him off his prop), and not one with his
## rifle in both hands (CrewRifle).
static func can_gesture(rig: TrooperRig) -> bool:
	if rig.armed and rig.both_hands and not rig.gun_away:
		return false
	if not rig.hand_targets.is_empty() or rig.pose != "" or rig.has_meta("job"):
		return false
	var clips: Array = [rig.anim]
	for e in rig.anim_cycle:
		clips.append(e[0])
	for c in clips:
		var n := String(c)
		if n.begins_with("sitting") or n.begins_with("leaning") or n == "laying" or n.ends_with("/laying"):
			return false
	return true


## A clone standing in the hub or the bunk room, or null.
func crew_rig(id: String) -> TrooperRig:
	if id == "" and _talking_trooper:
		return _talking_trooper   # the medbay medic or a locker room clone (say_trooper)
	if _crew.has(id) and _crew[id] is TrooperRig:
		return _crew[id]
	for b in _bunkers:
		if String(b.id) == id:
			return b.rig
	return null


## Which room somebody is in now ("mess", "war"...), or "" if he isn't aboard.
func where_is(id: String) -> String:
	var who: Node3D = _chat.body(id) if _chat != null else null
	return CrewLife.room_at(who.position) if who != null and not Cast.gone(id) and not Cast.away(id) else ""


## The first time you come close to someone you haven't met, he gives you a
## wave.
var _waved := {}


func _wave_hello() -> void:
	if not walking:
		return
	for id in Greetings.HELLO:
		if _waved.has(id) or not Greetings.pending(String(id)):
			continue
		var rig := crew_rig(String(id))
		if rig == null or not rig.visible:
			continue
		var to := rig.global_position - _walk.pos
		if absf(to.y) > 3.0:
			continue
		to.y = 0.0
		if to.length() < 3.2 and to.normalized().dot(_walk.forward()) > 0.5 and can_gesture(rig):
			_waved[id] = true
			rig.gesture("gest/happy_hand" if randf() < 0.5 else "gest/acknowledging", 0.4)


## Can you talk to the crew standing in the room? Always, the opening
## included (aboard the Bastion you walk up to Minks to begin, and he may have
## walked off from the table).
func _crew_talkable() -> bool:
	return Game.phase in ["campaign", "travel", "tutorial"]


## E or a left click: use what you're looking at.
func _interact() -> void:
	if _look_at != "":
		_hud.lesson.did("use")
	match _look_at:
		"":
			return
		"table":
			enter_table()
		"lockers":
			armoury_requested.emit()
		"regiments":
			regiments_requested.emit("")
		"hangar_console":
			open_desk()
		"engine_desk":
			hangar_requested.emit()
		"teams":
			army_requested.emit()
		"records":
			story_requested.emit("")
		"craft":
			swap_craft()
		"cat:ladder", "cat:fighter", "cat:shop":
			catwalk.use(_look_at)
		"gunship":
			# A mission that waits on you here: who goes (Muster). Else your teams.
			if not Muster.craft_ready():
				Sfx.play("ui_refused")
			elif Muster.waiting() != "":
				muster_requested.emit()
			else:
				army_requested.emit()
		"medic":
			_talking_trooper = _med_stand_in
			_facing = "medic"
			# The medic who took over from Cider: his own box.
			medic_talk_requested.emit(_med_stand_in.get_meta("trooper", {}))
		_:
			if _look_at.begins_with("lift:"):
				ride_lift(_look_at.substr(5))
			elif _brig.guides(_look_at.trim_prefix("bunk:")):
				_brig.go_on()
			elif _look_at.begins_with("bunk:"):
				# A real talk with the bunk room's clones too.
				var b := _bunker(_look_at.substr(5))
				if not b.is_empty():
					_talk_to(String(b.id))
			elif _look_at.begins_with("meal:"):
				_dinner.use(_look_at)
			elif _look_at == "drink:get":
				_drink.use()
			elif _look_at == "cards":
				_cards.use()
			elif _look_at == "copilot":
				_copilot.use()
			elif _look_at.begins_with("range_"):
				_range.use(_look_at)
			elif _look_at.begins_with("brig_"):
				_brig.use(_look_at)
			elif _look_at.begins_with("works:"):
				_works.use(_look_at)
			elif _look_at.begins_with("memorial_"):
				_hall.use(_look_at)
			elif _look_at.begins_with("trophy:"):
				pass      # (you only look)
			elif _look_at.begins_with("find:"):
				item_found.emit(_look_at.substr(5))
			else:
				_talk_to(_look_at)


## The brig's guard shows you round (BrigTour): can he, and off he goes.
func shows_round(id: String) -> bool:
	return _brig != null and walking and _brig.shows_round(id)


func lead_round(id: String) -> void:
	_brig.lead_round(id)


## The regiment channels work once the war has begun.
func _channels_on() -> bool:
	return Game.phase == "campaign" and not Prologue.active() and not (_dressing.get("channels", []) as Array).is_empty()


## The commanders whose channel is open, knee high on the projectors of the
## crew bank. The fifth is the 83rd's, who have nobody to call yet.
func dress_channels() -> void:
	var pads: Array = _dressing.get("channel_pads", [])
	for i in pads.size():
		var reg: String = Contacts.ORDER[i]
		var pad: Node3D = pads[i]
		var there := _channels_on() and Contacts.open(reg) and not Contacts.silent(reg)
		if pad.has_meta("man") == there:
			continue
		if not there:
			(pad.get_meta("man") as Node3D).queue_free()
			pad.remove_meta("man")
			continue
		var man := RoomScreens.holo_man(Cast.look_of(Contacts.who(reg)), 0.17)
		man.position.y = 0.035
		pad.add_child(man)
		pad.set_meta("man", man)


## He stops what he's doing and turns to you. In the middle of a chat, it's
## the chat you've walked in on.
func _talk_to(id: String) -> void:
	var bed := _roam.abed(id)
	if bed != null and bed.asleep() and not Game.has_new_talk(id):
		_chat.mumble(id)
		return   # (let him sleep: he's on the next shift)
	_roam.hold(id)
	_talk_with = id
	_facing = id
	if Aboard.is_man(id):
		_talking_trooper = crew_rig(id)
	_chat.face_you(id)
	var said := _chat.cut_in(id)
	if said.is_empty():
		_chat.quiet()
		said = _copilot.topic() if id == "hunker" else {}
	if said.is_empty():
		cast_talk_requested.emit(id)
	else:
		for who in CrewTalk.speakers({"say": said.nodes.start.say}):
			_roam.hold(who)
		overheard.emit(id, said)


## The deck console in the hangar: the view stands back and the panes open.
func open_desk() -> void:
	if _deck != "hangar" or _desk.visible:
		return
	_desk.open()
	_desk_view(true)


## The detachments have changed: the console and the little men on their
## terminal show it.
func refresh_teams() -> void:
	if _deck == "hangar":
		dress_team_pad()
	if _desk != null and _desk.visible:
		_desk.refresh()


## Is the ship down in the canyon on Anaxes (the opening)? Else she is in space.
func in_canyon() -> bool:
	return Prologue.step() in ["outpost", "foothold", "runner", "skies"]


## The squad pick at the gunship (main's MusterPanel): the view stands back
## as it does for the console.
func muster_view(on: bool) -> void:
	if on and (_deck != "hangar" or _desk.visible):
		return
	if on == mustering:
		return
	mustering = on
	_desk_view(on)


func _desk_view(on: bool) -> void:
	if on:
		_desk_shuttle = _shuttle_in
	create_tween().tween_property(self, "_desk_k", 1.0 if on else 0.0, 0.5)
	if not on:
		_set_mode_ui()


## Some of the crew run a desk: F opens it without the small talk. "" = he
## has none (right now).
func _desk_of(id: String) -> String:
	match id:
		"vale":
			return "Research"
		"chime":
			return "Holonet office" if not Prologue.active() else ""
		"torque":
			return "Supplies"
		"rook":
			return "Armoury"
		"hunker":
			return "Space battle" if not Game.battles.is_empty() else ""
		"stew":
			return "Eat" if _dinner.phase == PlayerMeal.NONE else ""
	return ""


## F: the desk of whoever you're looking at.
func _use_desk() -> void:
	if _look_at == "meal:eat":
		_dinner.drink()
		return
	var id := _look_at.trim_prefix("bunk:")
	if _brig.guides(id):
		_brig.go_on(true)
		return
	if _desk_of(id) == "":
		_drink.drink()
		return
	match id:
		"vale":
			research_requested.emit()
		"chime":
			holonet_requested.emit("")
		"torque":
			logistics_requested.emit()
		"rook":
			armoury_requested.emit()
		"stew":
			_dinner.use("meal:take")
		"hunker":
			space_requested.emit(String(Game.battles.keys()[0]))


## What's in the middle of your view and close enough to use: the holotable,
## a door, a console or one of the crew (no dot on screen, just the tag on the
## thing itself).
func _walk_look() -> void:
	_look_at = ""
	_tag.hide()
	if not walking or _moving_view or _ui_busy() or _lifting or _cards.sits() or _range.shoots() or _copilot.moving():
		_hud.tags.show_tags([], _camera, get_process_delta_time())
		return
	var o := _camera.global_position
	var d := -_camera.global_transform.basis.z
	var best := HubWalk.REACH
	var t := HubWalk.ray_cylinder(o, d, Vector3.ZERO, 1.12, 1.62)
	if t >= 0.0 and t < best and _deck == "hub":
		best = t
		_look_at = "table"
	for pn in ([] if _copilot.sits() else _lift_of(_deck).get("panels", [])):
		var tp := HubWalk.ray_cylinder(o, d, pn.at, 0.3, 0.7)
		if tp >= 0.0 and tp < best:
			best = tp
			_look_at = "lift:" + String(pn.to)
	if _deck == "hangar":
		# The deck officer's console (your ships) and the gunship herself.
		var hg: Dictionary = _decks.hangar
		var tc := HubWalk.ray_cylinder(o, d, hg.console - Vector3(0, 1.0, 0), 0.8, 2.6)
		if tc >= 0.0 and tc < best:
			best = tc
			_look_at = "hangar_console"
		var tt := HubWalk.ray_cylinder(o, d, hg.teams - Vector3(0, 1.0, 0), 0.85, 2.5)
		if tt >= 0.0 and tt < best:
			best = tt
			_look_at = "teams"
		var ts := HubWalk.ray_cylinder(o, d, hg.craft_desk - Vector3(0, 1.0, 0), 0.8, 2.2)
		if ts >= 0.0 and ts < best:
			best = ts
			_look_at = "craft"
		var te := HubWalk.ray_cylinder(o, d, (hg.engine_desk as Vector3) - Vector3(0, 1.0, 0), 1.3, 2.0) if hg.has("engine_desk") else -1.0
		if te >= 0.0 and te < best:
			best = te
			_look_at = "engine_desk"
		var tg := HubWalk.ray_cylinder(o, d, _gunship_at(), 3.0 if _shuttle_in else 2.4, 4.5)
		if tg >= 0.0 and tg < best + 0.6 and _look_at == "" and _swap == null:
			best = tg
			_look_at = "gunship"
	if _deck == "hangar":
		var cat := catwalk.aim(o, d, best)
		if not cat.is_empty():
			best = cat[1]
			_look_at = cat[0]
	if _crew_talkable():
		for id in _crew:
			var rig: Node3D = _crew[id]
			if not rig.visible or (_swap != null and _roam.hurries(String(id))):
				continue
			var tc := _ray_on(String(id), rig, _crew_height(String(id)), o, d)
			if tc >= 0.0 and tc < best:
				best = tc
				_look_at = String(id)
	for b in _bunkers:
		if not (b.rig as Node3D).visible:
			continue
		var tb := _ray_on(String(b.id), b.rig, _bunker_height(b), o, d)
		if tb >= 0.0 and tb < best:
			best = tb
			_look_at = "bunk:%s" % b.id
	if _cook != null and _cook.visible and _crew_talkable():
		var tk := HubWalk.ray_cylinder(o, d, _cook.global_position, 0.36, 1.95)
		if tk >= 0.0 and tk < best:
			best = tk
			_look_at = "stew"
	if _deck == "hub" and not _dressing.get("lock_spots", {}).is_empty():
		var ls: Dictionary = _dressing.lock_spots
		var tl := HubWalk.ray_cylinder(o, d, ls.lockers, 0.9, 2.1)
		if tl >= 0.0 and tl < best and _look_at == "":
			best = tl
			_look_at = "lockers"
	if _deck == "hub" and _channels_on():
		for at in _dressing.get("channels", []):
			var tr := HubWalk.ray_cylinder(o, d, at, 0.72, 2.1)
			if tr >= 0.0 and tr < best:
				best = tr
				_look_at = "regiments"
	if _deck == "hub" and _dressing.has("records_at"):
		var tr := HubWalk.ray_cylinder(o, d, (_dressing.records_at as Vector3) - Vector3(0, 0.75, 0), 0.5, 1.5)
		if tr >= 0.0 and tr < best and _look_at == "":
			best = tr
			_look_at = "records"
	if _med_stand_in and _deck == "hub" and _crew_talkable():
		var tm := HubWalk.ray_cylinder(o, d, _med_stand_in.global_position, 0.34, 1.85)
		if tm >= 0.0 and tm < best:
			best = tm
			_look_at = "medic"
	var mine := _dinner.aim(o, d, best, _look_at)
	if not mine.is_empty():
		_look_at = mine[0]
	elif _drink.aim(o, d, best) != "":
		_look_at = "drink:get"
	elif not _cards.aim(o, d, best, _look_at).is_empty():
		_look_at = "cards"
	else:
		var lane := _range.aim(o, d, best, _look_at)
		if lane == "":
			lane = _brig.aim(o, d, best, _look_at)
		if lane == "":
			lane = _works.aim(o, d, best, _look_at)
		if lane == "":
			lane = _hall.aim(o, d, best, _look_at)
		if lane == "":
			lane = _copilot.aim(o, d, best, _look_at)
		if lane == "":
			lane = _board.aim(o, d, best, _look_at)
		if lane != "":
			_look_at = lane
	var secret := _find_under(o, d)
	if secret != "":
		_look_at = "find:" + secret
	if _dressing.has("records_board"):
		(_dressing.records_board as RecordsBoard).looked = _look_at == "records"
	_hud.tags.keep_off = _chat.on_screen(_camera)
	_hud.tags.cards = _hud.cards()
	var tags := _make_tags()
	_hud.tags.show_tags(tags, _camera, get_process_delta_time())
	for pn in _lift_of(_deck).get("panels", []):
		RoomDressing.light_arrow(pn.pips, tags.any(func(t): return t.id == "lift:" + String(pn.to) and bool(t.get("amber", false))), Time.get_ticks_msec() * 0.001)


## How far along your view a clone is: on his feet, sitting, or in his bed.
func _ray_on(id: String, rig: Node3D, high: float, o: Vector3, d: Vector3) -> float:
	var bed := _roam.abed(id)
	if bed != null:
		return HubWalk.ray_cylinder(o, d, bed.middle() - Vector3(0, 0.15, 0), 0.65, 0.65)
	return HubWalk.ray_cylinder(o, d, rig.global_position, 0.34, high)


## Where his tag hangs.
func _tag_at(id: String, rig: Node3D, high: float) -> Vector3:
	var bed := _roam.abed(id)
	return bed.head() + Vector3(0, 0.22, 0) if bed != null else rig.global_position + Vector3(0, high + 0.08, 0)


## The craft in the hangar that you walk up to: the gunship's door, or the
## attack shuttle's nose over her ramp.
func _gunship_at() -> Vector3:
	if _shuttle_in:
		return (_decks.hangar.root as Node3D).position + ShipDecks.SHUTTLE_AT + Vector3(0, 0, -10.2)
	return (_decks.hangar.root as Node3D).position + ShipDecks.LAAT_AT + Vector3(0, 0, 1.5)


## Which craft stands in the hangar is yours to pick, the gunship or the Nu
## class shuttle: Game keeps it, and the terminal aft of the pad changes it
## (swap_craft). A boarding party goes by attack shuttle and a landing by
## gunship, so the terminal says which one is needed while a mission waits
## (Muster.craft).
const SHUTTLE_EYE := Vector3(11.0, 1.8, -18.5)
const SHUTTLE_LOOK := Vector3(-0.6, 4.4, -7.0)
const SHUTTLE_PICK := Vector3(3.6, 3.6, -5.0)    ## ... and where it looks for the squad pick
const GUNSHIP_PICK := Vector3(-7.7, 3.0, -0.7)
const SHUTTLE_DOOR := Vector3(0.5, 1.2, -11.2)   ## the top of her ramp, in her own space

var _swap: CraftSwap            # one craft fading into the other, right now
var _ring_box: Array = []       # the ring as something you can't walk into meanwhile


## The craft on the pad as Game has it, at once: where you can't see it
## happen (on another deck, or `unseen`: a cutscene is over the room, or you
## have this moment come down in the lift).
func craft_check(unseen := false) -> void:
	if not _decks.has("hangar") or not (unseen or _deck != "hangar" or not visible):
		return
	if _swap != null:
		_swap.finish()
	var want := Game.pad_craft == "shuttle"
	if want == _shuttle_in:
		return
	_shuttle_in = want
	var h: Dictionary = _decks.hangar
	ShipDecks.craft_in(h, want)
	_roam.clear_hangar(want)
	if _deck == "hangar" and want and ShipDecks.in_her_way(h, _walk.pos, HubWalk.BODY):
		# (you were stood where she is now: back by the lift)
		_walk.pos = h.spawn
		_walk.yaw = h.spawn_yaw
		_walk.vel = Vector3.ZERO
	_walk_obstacles()


## Why the terminal won't swap them right now, or "".
func swap_block() -> String:
	if lift_locked() or (in_canyon() and Muster.craft_ready()):
		return "Locked"             # (the opening has one flight in it, and it's the gunship's)
	if _swap != null:
		return "Swap in progress"
	if _deck == "hangar" and ShipDecks.in_ring(_walk.pos):
		return "Stand clear of the pad"
	return ""


## The terminal's one job: the other craft, in front of you.
func swap_craft() -> void:
	if swap_block() != "":
		Sfx.play("ui_refused")
		return
	var h: Dictionary = _decks.hangar
	var want := not _shuttle_in
	Game.pad_craft = "shuttle" if want else "gunship"
	Game.queue_save()
	Sfx.play("ui_confirm")
	_ring_box = ShipDecks.ring_box()
	(h.boxes as Array).append(_ring_box)
	h["ring_boxes"] = [_ring_box]
	_roam.make_way(want)
	_swap = CraftSwap.begin(h, want, _roam.pile.bind(1))
	_swap.clear = _roam.pad_clear.bind(want)
	_swap.road = _roam.road_taken
	_swap.kept = _roam.kept.bind(want)
	_swap.clears_in = _roam.pad_clears_in.bind(want)
	_swap.gone.connect(func():
		_shuttle_in = want
		ShipDecks.craft_boxes(h, want)
		_roam.clear_hangar(want, true))
	_swap.drawn.connect(_roam.sweep.bind(want))
	_swap.done.connect(func():
		(h.boxes as Array).erase(_ring_box)
		_swap = null
		_walk_obstacles())
	_walk_obstacles()


## The tags floating in the room: what you're looking at with its keys, and
## whatever in this room (or behind its doors) wants you, in amber.
func _make_tags() -> Array:
	var out := []
	var here := _room_here()
	var by_who := {}
	var table_why := ""
	for a in _alerts:
		if a.room == here and a.who != "" and not by_who.has(a.who):
			by_who[a.who] = a
		elif a.room == "war" and a.who == "" and a.id != "regiment" and table_why == "":
			table_why = a.text
	if here == "war" and _deck == "hub":
		var hot := _look_at == "table"
		var shut := _intel_closed()
		var tag := {"id": "table", "at": Vector3(0, 1.5, 0), "lift": 74.0, "title": "Holotable", "sub": "Locked" if shut else table_why, "amber": table_why != "" and not shut}
		if hot and not shut:
			tag["keys"] = [["E", "Use"]]
		out.append(tag)
		_door_tags(out)
		var ring := _first_alert("regiment")
		if _channels_on() and (ring != "" or _look_at == "regiments"):
			var ch := {"id": "regiments", "at": (_dressing.channels[1] as Vector3) + Vector3(0, 1.45, 0), "lift": 30.0, "title": "Regiment channels",
				"sub": ring if ring != "" else "Commanders, work, relations", "amber": ring != ""}
			if _look_at == "regiments":
				ch["keys"] = [["E", "Use"]]
			out.append(ch)
	else:
		_way_out_tags(out, here)
	for id in _crew:
		var rig: Node3D = _crew[id]
		if not rig.visible or _room_at(rig.global_position) != here:
			continue
		var hot := _look_at == String(id)
		if not hot and (not by_who.has(id) or _chat.speaking(String(id))):
			continue
		out.append(_crew_tag(String(id), _tag_at(String(id), rig, _crew_height(String(id))), hot, by_who.get(id, {})))
	if _look_at.begins_with("bunk:"):
		var b := _bunker(_look_at.substr(5))
		out.append(_crew_tag(String(b.id), _tag_at(String(b.id), b.rig, _bunker_height(b)), true, by_who.get(b.id, {})))
	elif _look_at.begins_with("meal:"):
		var tag := _dinner.tag(_look_at)
		if not tag.is_empty():
			out.append(tag)
	elif _look_at == "drink:get":
		out.append(_drink.tag())
	elif _look_at == "cards":
		out.append(_cards.tag())
	elif _look_at == "copilot":
		out.append(_copilot.tag())
	elif _look_at.begins_with("range_"):
		out.append(_range.tag(_look_at))
	elif _look_at.begins_with("brig_"):
		out.append(_brig.tag(_look_at))
	elif _look_at.begins_with("works:"):
		out.append(_works.tag(_look_at))
	elif _look_at.begins_with("memorial_"):
		out.append(_hall.tag(_look_at))
	elif _look_at.begins_with("trophy:"):
		out.append(_board.tag(_look_at))
	elif _look_at.begins_with("find:"):
		var p: Node3D = _finds[_look_at.substr(5)]
		out.append({"id": "find", "at": p.global_position + Vector3(0, FindProp.TALL + 0.03, 0), "lift": 34.0, "title": String(Finds.LIST[_look_at.substr(5)].tag),
			"keys": [["E", "Pick up"]]})
	elif _look_at == "stew":
		out.append(_crew_tag("stew", _cook.global_position + Vector3(0, 2.05, 0), true, {}))
	elif _look_at == "medic":
		var mt: Dictionary = _med_stand_in.get_meta("trooper", {})
		out.append({"id": "medic", "at": _med_stand_in.global_position + Vector3(0, 1.93, 0), "lift": 26.0,
			"title": Ranks.called(mt) if mt.has("name") else "Medic", "sub": "Medic", "keys": [["E", "Talk"]]})
	elif _look_at == "lockers":
		out.append({"id": "lockers", "at": (_dressing.lock_spots.lockers as Vector3) + Vector3(0, 1.95, 0), "lift": 30.0, "title": "Lockers",
			"sub": _first_alert("perks"), "amber": _first_alert("perks") != "", "keys": [["E", "Open the Armoury"]]})
	elif _look_at == "hangar_console":
		out.append({"id": "console", "at": (_decks.hangar.console as Vector3) + Vector3(0, 0.45, 0), "lift": 60.0, "title": "Deck console",
			"sub": "Ships, dock, supplies", "keys": [["E", "Use"]]})
	elif _look_at == "teams":
		out.append({"id": "teams", "at": (_decks.hangar.teams as Vector3) + Vector3(0, 0.75, 0), "lift": 6.0, "title": "Manage your detachments",
			"sub": _first_alert("officer"), "amber": _first_alert("officer") != "", "keys": [["E", "Use"]]})
	elif _look_at == "engine_desk":
		out.append({"id": "engine", "at": (_decks.hangar.engine_desk as Vector3) + Vector3(0, 0.45, 0), "lift": 50.0, "title": "Reactor desk",
			"sub": "Ships and fittings", "keys": [["E", "Use"]]})
	elif _look_at == "records":
		out.append({"id": "records", "at": (_dressing.records_at as Vector3) + Vector3(0, 0.5, 0), "lift": 16.0, "title": "Crew records",
			"sub": "Story: %d%%" % int(CrewFile.total() * 100.0), "keys": [["E", "Open"]]})
	elif _look_at == "gunship" or (_look_at == "" and here == "hangar" and _deck == "hangar" and Muster.waiting() != "" and _swap == null):
		# (Amber from anywhere in the bay for as long as somebody has to go.)
		var due := Muster.waiting() != ""
		var tag := {"id": "gunship", "at": _gunship_at() + Vector3(0, 2.2, 0), "lift": 40.0, "title": Muster.craft_name(Game.pad_craft),
			"sub": Muster.where() if due else "Detachments", "amber": due, "keys": [["E", ("Pick 2 men" if Muster.waiting() == "rescue" else "Pick a detachment") if due else "Load a detachment"]] if _look_at == "gunship" else []}
		if not Muster.craft_ready():
			# (the other craft takes them: the terminal has the amber tag)
			tag.merge({"sub": "Needed: %s" % Muster.craft_name(Muster.craft()), "amber": false, "keys": []}, true)
		out.append(tag)
	elif _look_at.begins_with("lift:"):
		var to := _look_at.substr(5)
		for pn in _lift_of(_deck).get("panels", []):
			if String(pn.to) == to:
				var tag := _lift_tag(pn, "")
				var same := out.filter(func(o): return o.id == tag.id)
				if same.is_empty():
					out.append(tag)
				else:
					tag = same[0]      # (somebody up there wants you: the same tag, with its key)
					tag.title = "Lift"
				if lift_locked():
					tag["sub"] = "Locked"
				else:
					tag["keys"] = [["E", _lift_label(to)]]
	if _deck == "hangar" and here == "hangar":
		_craft_tag(out)
		if _look_at.begins_with("cat:"):
			out.append(catwalk.tag(_look_at))
	_mark_spots(out)
	var mine := _drink.own_tag() if _look_at == "" else {}
	if not mine.is_empty():
		out.append(mine)
	return out


## The craft terminal's: while you look at it, or in amber for as long as a
## mission waits for the craft that isn't on the pad.
func _craft_tag(out: Array) -> void:
	var hot := _look_at == "craft"
	var needed := not Muster.craft_ready()
	if not (hot or needed or _swap != null):
		return
	var other := "gunship" if _shuttle_in else "shuttle"
	var why := swap_block()
	var tag := {"id": "craft", "at": (_decks.hangar.craft_desk as Vector3) + Vector3(0, 1.15, 0), "lift": 34.0, "title": "Craft terminal", "amber": needed,
		"sub": "Needed: %s" % Muster.craft_name(Muster.craft()) if needed else "On the pad: %s" % Muster.craft_name(Game.pad_craft)}
	if _swap != null:
		tag["sub"] = "Incoming: %s" % Muster.craft_name(Game.pad_craft)
		tag["amber"] = false
	elif why != "":
		if hot:
			tag["sub"] = why
	elif hot:
		tag["keys"] = [["E", "Swap to %s" % Muster.craft_name(other).to_lower()]]
	out.append(tag)


func _first_alert(id: String) -> String:
	for a in _alerts:
		if a.id == id:
			return String(a.text)
	return ""


## Somebody (or something) wants you behind the corridor door or up the lift:
## the door says so, or the lift button that takes you there (the cockpit's
## for Hunker, not just the first button).
func _door_tags(out: Array) -> void:
	var hall := ""
	var mess := ""
	var decks := {}
	for a in _alerts:
		if a.room in ["lockers", "medbay", "bunks"] and hall == "":
			hall = a.text
		elif a.room in LIFT_ROOMS and not lift_locked() and not decks.has(_deck_of(a.room)):
			decks[_deck_of(a.room)] = a.text
		elif a.room == "mess" and mess == "":
			mess = a.text
	if hall != "" and not _dressing.get("side_door", {}).is_empty():
		out.append({"id": "door", "at": (_dressing.side_door.at as Vector3) + Vector3(0, 2.3, 0), "lift": 24.0, "title": "Corridor", "sub": hall, "amber": true})
	if mess != "" and not _dressing.get("mess_door", {}).is_empty():
		out.append({"id": "mess", "at": (_dressing.mess_door.at as Vector3) + Vector3(0, 2.3, 0), "lift": 24.0, "title": "Mess hall", "sub": mess, "amber": true})
	for pn in _lift_of("hub").get("panels", []):
		if decks.has(String(pn.to)):
			out.append(_lift_tag(pn, decks[String(pn.to)]))


## Every other room only points the way to what the story waits for: on the
## lift's button if it's on another deck, else on the door back to the war room.
func _way_out_tags(out: Array, here: String) -> void:
	if lift_locked() and _deck != "hub" or here == "memorial":
		return
	for a in _alerts:
		if not HubAlerts.leads(a) or a.room == here:
			continue
		if _deck != "hub":
			if _deck_of(a.room) == _deck:
				continue
			for pn in _lift_of(_deck).get("panels", []):
				out.append(_lift_tag(pn, "%s (%s)" % [a.text, _room_name(a.room)] if a.room != "war" else String(a.text)))
			return
		if here != "mess" and a.room in ["lockers", "medbay", "bunks", "hall"]:
			continue       # (through the same corridor: his own tag, or the door you see)
		var door: Dictionary = _dressing.get("mess_door" if here == "mess" else "side_door", {})
		if not door.is_empty():
			out.append({"id": "back", "at": (door.at as Vector3) + Vector3(0, 2.3, 0), "lift": 24.0, "title": "War room",
				"sub": "%s (%s)" % [a.text, _room_name(a.room)] if a.room != "war" else String(a.text), "amber": true})
		return


## Over the lift button at panel `pn`: why you'd press it.
func _lift_tag(pn: Dictionary, why: String) -> Dictionary:
	return {"id": "lift:" + String(pn.to), "at": (pn.at as Vector3) + Vector3(0, 0.5, 0), "lift": 40.0,
		"title": "Lift %s" % _lift_label(String(pn.to)).to_lower() if why != "" else "Lift", "sub": why, "amber": why != ""}


## The deck a room is on, as the lift's buttons call it.
static func _deck_of(room: String) -> String:
	return "hangar" if room in ["reactor", "range", "brig", "memorial"] else (room if room in LIFT_ROOMS else "hub")


func _room_name(room: String) -> String:
	return String(Comlink.NAMES.get(room, room)).to_lower()


## A clone's tag: his name, his job (or why he wants you), and the keys while
## you look at him.
func _crew_tag(id: String, at: Vector3, hot: bool, why: Dictionary) -> Dictionary:
	var info := Cast.info(id)
	var role := "Wounded" if Game.cast_wounded(id) else String(info.get("role", ""))
	var tag := {"id": "crew:" + id, "at": at, "lift": 30.0, "title": Cast.short_of(id), "sub": role if Cast.known(id) else "", "amber": false}
	if not why.is_empty():
		tag.sub = {"research": "No project running", "book": "Handbook to hand in", "tour": "Guided tour", "plans": "Plans: second floor"}.get(why.id, HubAlerts.topic(id))
		tag.amber = true
	elif hot and HubAlerts.topic(id) != "":
		tag.sub = HubAlerts.topic(id)
		tag.amber = true
	elif not Cast.known(id):
		tag.sub = "Name: unknown"       # (his hello moves nothing on: no gold)
	var bed := _roam.abed(id)
	if hot and bed != null and bed.asleep() and not tag.amber:
		tag.sub = "Asleep"
		tag["keys"] = [["E", "Wake up"]]
	elif hot:
		tag["keys"] = [["E", "Talk"]]
		var desk := _desk_of(id)
		if desk != "":
			tag.keys.append(["F", desk])
	if _brig.guides(id):
		tag.sub = "Guided tour"
		tag.amber = false
		if hot:
			tag["keys"] = _brig.tour.keys()
	if _chat.speaking(id):
		# (his words are over his head: the tag goes on his chest, down to why
		# you'd talk to him and the key)
		tag.at = at - Vector3(0, 1.0 if bed == null else 0.3, 0)
		tag.lift = 0.0
		tag.title = ""
		if not tag.amber:
			tag.sub = ""
	return tag


## How tall a hub clone stands (Marker sits on his crate).
func _crew_height(id: String) -> float:
	var sits := _roam.sitting(id)
	if sits >= 0:
		return 1.35 if sits == 1 else 1.85
	if id == "hunker" and bool((_crew[id] as Node3D).get_meta("seated", false)):
		return 1.35
	return 1.35 if id == "sully" else 1.85


func _bunker_height(b: Dictionary) -> float:
	var sits := _roam.sitting(String(b.id))
	return 1.35 if sits == 1 or (sits < 0 and String(b.spot.anim).begins_with("sitting")) else 1.85


func _update_walk_ui(delta: float) -> void:
	if _walk_ui == null or not _walk_ui.visible:
		return
	_hud.set_room(String(Comlink.NAMES.get(_room_here(), "")))
	_hud.tick(_free_cursor)
	_hud.lesson.step(delta, _walk.vel.length() * delta, _free_cursor, _ui_busy() or Prologue.scene_due())
	_raise_toast(_hud.lesson.size.y + 8.0 if _hud.lesson.visible else 0.0)     # (clear of Minks's box)


## Clicking one of your ships shows who's aboard.
func click_army(id: int) -> void:
	selected_army = Game.army_by_id(id)
	selected_planet = selected_army.planet if not Game.in_transit(selected_army) else ""
	Sfx.play("map_ship")
	refresh()
	# Waiting at a hostile world's edge: decide first.
	if Game.phase == "campaign" and Game.needs_orders(selected_army):
		open_orders(selected_army)


## The orders menu: Pass through / Scout / Siege / Wait.
func open_orders(a: Dictionary) -> void:
	if _orders and Game.awaiting_orders(a):
		_orders.open(a)


func orders_open() -> bool:
	return _orders != null and _orders.visible


## An order from the menu. Wait keeps the ship selected, so a click on a world
## sends it on; the rest carry it out and show the world.
func _on_order(a: Dictionary, order: String) -> void:
	_ordered_at = _time
	if order == "relief":
		relief_requested.emit(int(a.id))
		return
	if order == "wait":
		Game.hold_position(a)
		selected_army = a
		selected_planet = a.planet
		refresh()
		return
	if order == "home":
		_send(a, Game.HOME)
		return
	var msg := Game.set_stance(a, order)
	if msg != "":
		toast(msg)
	selected_army = {}
	selected_planet = a.planet
	refresh()


## Fly the camera to a world and select it (clicked transmissions).
func fly_to(pid: String) -> void:
	if not Game.planets.has(pid) or _intro_playing:
		return
	enter_table()
	selected_army = {}
	selected_planet = pid
	refresh()
	focus_on(holo.planet_pos(pid), minf(_distance, 0.9))


## With a ship selected, clicking a world sets its course.
func click_planet(pid: String) -> void:
	if _sends_to(pid) and _send(selected_army, pid):
		return
	Sfx.play("map_world")
	selected_planet = pid
	selected_army = {}
	refresh()


## Would a click on this world send the selected ship there?
func _sends_to(pid: String) -> bool:
	return _can_move() and (pid != selected_army.planet or Game.in_transit(selected_army))


## Sets a ship's course and lets go of it: the next click on a world just
## selects that world. false = it can't go (Game says why).
func _send(a: Dictionary, pid: String) -> bool:
	if not Game.move_army(a, pid):
		Sfx.play("ui_refused")
		return false
	Sfx.play("fleet_course")
	if not a.has("recall"):      # (in a battle: Game has said how long it takes to get out)
		toast("%s: course to %s. ETA: %s." % [a.name, Game.planets[pid].name, Game.eta_text(a)])
	selected_army = {}
	selected_planet = pid
	refresh()
	return true


## Ships circle their world so closely that a click on the world mostly hits one
## of them. The world is meant when the selected ship can fly there, and by a
## double click that opens it. A ship that waits for orders always gets its click.
func _means_world(pid: String, army_id: int, event: InputEventMouseButton) -> bool:
	if pid == "" or Game.needs_orders(Game.army_by_id(army_id)):
		return false
	if not (_sends_to(pid) and Game.can_fly(selected_army, pid)) and not (event.double_click and _can_open(pid)):
		return false
	return not holo.ship_apart(_camera, event.position, pid, army_id, army_id == selected_army.get("id", -1))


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
	_thumbs = ShipThumbs.new()
	add_child(_thumbs)
	_thumbs.rendered.connect(func(_k): _refresh_hud())

	# Everything that belongs to the holotable. On foot none of it shows:
	# there each menu lives in its own room.
	_table_ui = Control.new()
	UITheme.fill(_table_ui)
	_table_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_table_ui)
	_build_strip(root)
	_build_ships_pane()
	_build_planet_pane()
	_build_table_keys()

	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.visible = false
	root.add_child(_pause_panel)

	# A message at the bottom: a small pane as wide as its words.
	_toast_box = PanelContainer.new()
	var smoke := UITheme.box(Color(UITheme.PANEL, 0.86), Color(UITheme.BLUE, 0.5), 0, 8)
	smoke.content_margin_left = 16
	smoke.content_margin_right = 16
	_toast_box.add_theme_stylebox_override("panel", smoke)
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.modulate.a = 0
	root.add_child(_toast_box)
	_toast = UITheme.label("", 18, Color.WHITE)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_child(_toast)
	_raise_toast(0.0)
	_place_side(false)
	_build_walk_ui(root)

	# Transmissions from your team, top of the screen.
	_transmit = TransmissionPanel.new()
	_transmit.can_show = _zoomed_in
	_transmit.can_force = _on_screen
	_transmit.waits = func() -> bool: return _brig != null and _brig.tour != null or _works != null and _works.in_the_dark() or Kamino.landing()
	_transmit.clicked.connect(fly_to)
	# Cross or Tallis calling with a directive: click the call to answer.
	_transmit.speaker_clicked.connect(func(who: String):
		if Directives.is_officer(who) and String(Directives.of(who).state) in ["offer", "active"]:
			high_command_requested.emit(who)
		elif String(_transmit.current().get("chan", "")) != "":
			regiments_requested.emit(String(_transmit.current().chan))
		elif who in Contacts.PEOPLE.values():
			regiments_requested.emit(String(Contacts.PEOPLE.find_key(who)))
		elif who == Holonet.WHO:
			holonet_requested.emit("requisitions" if Envoy.there() else "")
		# Hunker on the radio while a call of his waits: click to answer it.
		elif who == "hunker" and CallPanel.waiting_key() != "":
			call_requested.emit())
	root.add_child(_transmit)

	_core_panel = CoreWorldsPanel.new()
	root.add_child(_core_panel)
	_core_panel.focus_requested.connect(func(pid: String):
		_core_panel.fold_in()
		selected_army = {}
		selected_planet = pid
		refresh()
		focus_on(holo.planet_pos(pid), 0.9))
	# The big orders menu for ships at a hostile world's edge.
	_orders = OrdersMenu.new()
	_orders.chosen.connect(_on_order)
	root.add_child(_orders)
	_core_badge.mouse_entered.connect(func():
		_core_hover = true
		_core_panel.fold_out()
		_core_panel.position = Vector2(_core_badge.get_global_rect().end.x - _core_panel.size.x, 84))
	_core_badge.mouse_exited.connect(func(): _core_hover = false)
	_core_panel.mouse_entered.connect(func(): _core_hover = true)
	_core_panel.mouse_exited.connect(func(): _core_hover = false)

	_desk = HangarDesk.new(_thumbs)
	root.add_child(_desk)
	_desk.closed.connect(func(): _desk_view(false))
	Sfx.screen(_desk)
	_desk.ships_requested.connect(func(): hangar_requested.emit())
	_desk.ship_requested.connect(func(id: int): ship_requested.emit(id))
	_desk.teams_requested.connect(func(): army_requested.emit())
	_desk.supplies_requested.connect(func(): logistics_requested.emit())
	_desk.sync_requested.connect(func(): import_requested.emit())
	_desk.kamino_requested.connect(func(): holonet_requested.emit("kamino"))
	_comlink = Comlink.new()
	_comlink.ship = _ship_plan
	_comlink.people = _aboard_now
	_comlink.again = _refresh_alerts
	_comlink.covered = func() -> bool: return covered.is_valid() and covered.call()
	root.add_child(_comlink)
	_comlink.visibility_changed.connect(_sync_panes)     # (its glass is clear: no tags behind it)
	_comlink.map.where = _spot_of
	_comlink.map.you = func() -> Array: return [_room_here(), _walk.pos, _walk.yaw] if walking else []
	_comlink.go.connect(func(id: String, who: String):
		if id == "":
			id = _room_with(who)
		if id != "":
			go_to_room(id, who))
	_comlink.records.connect(func(page: String):
		_comlink.close()
		story_requested.emit(page))
	_comlink.answer.connect(func(id: String):
		_comlink.close()
		answer_alert(id))


## The slim strip over the map: money, who's winning, and the war's clock.
func _build_strip(root: Control) -> void:
	var box := CenterContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_right = 1
	box.offset_top = 12
	box.offset_bottom = 74
	_table_ui.add_child(box)
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.88), UITheme.LINE, 9))
	box.add_child(_strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_strip.add_child(row)
	# Credits and supplies. Hover either for the next 24 hours.
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 7)
	money.mouse_filter = Control.MOUSE_FILTER_STOP
	money.set_meta("help", "Credits and supplies. Hover: income and costs, next 24 hours. Supply desk: hangar.")
	row.add_child(money)
	money.add_child(UITheme.line_icon("credit", 24, UITheme.LINE))
	_credits_label = UITheme.title("", 20)
	money.add_child(_credits_label)
	_income_label = UITheme.label("", 15, UITheme.MUTED)
	money.add_child(_income_label)
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	money.add_child(gap)
	money.add_child(UITheme.line_icon("crate", 24, UITheme.LINE))
	_supplies_label = UITheme.title("", 20)
	money.add_child(_supplies_label)
	_forecast = ResourceForecast.new()
	root.add_child(_forecast)
	money.mouse_entered.connect(func():
		_forecast_hover = true
		_forecast.position = Vector2(money.get_global_rect().position.x - 6, 80)
		_forecast.fold_out())
	money.mouse_exited.connect(func(): _forecast_hover = false)
	_forecast.mouse_entered.connect(func(): _forecast_hover = true)
	_forecast.mouse_exited.connect(func(): _forecast_hover = false)
	for c in money.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Senate support: shows from the council on.
	_senate_chip = _SenateChip.new()
	_senate_chip.pressed.connect(func(): holonet_requested.emit("senate"))
	_senate_chip.visible = false
	row.add_child(_senate_chip)
	# Who's winning, and the Separatist core worlds left: hover the hexagon
	# for the list.
	_progress = ProgressStrip.new()
	_progress.custom_minimum_size = Vector2(270, 34)
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress.tooltip_text = " "
	_progress.set_meta("help", "Share of the galaxy. Hover a colour: numbers.")
	row.add_child(_progress)
	var cb := HBoxContainer.new()
	cb.add_theme_constant_override("separation", 4)
	cb.mouse_filter = Control.MOUSE_FILTER_STOP
	cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cb.set_meta("help", "Separatist core worlds left. Hover: list and effects.")
	row.add_child(cb)
	var ci := CoreWorldsPanel.CoreIcon.new()
	ci.col = Game.FACTION_COLOR[Game.CIS].lightened(0.3)
	ci.custom_minimum_size = Vector2(18, 18)
	ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb.add_child(ci)
	_core_count = UITheme.title("", 17, Game.FACTION_COLOR[Game.CIS].lightened(0.4))
	_core_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb.add_child(_core_count)
	_core_badge = cb
	_clock_ui = TimeControls.new()
	_clock_ui.plain = true
	row.add_child(_clock_ui)
	_turn_hint = TurnHint.new()
	_table_ui.add_child(_turn_hint)
	# Calls with a clock running sit right under the strip, in amber.
	_calls_box = HBoxContainer.new()
	_calls_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_calls_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calls_box.add_theme_constant_override("separation", 10)
	_calls_box.anchor_right = 1
	_calls_box.offset_top = 84
	_calls_box.offset_bottom = 122
	_table_ui.add_child(_calls_box)


## The left side of the map: what to do next, and your ships.
func _build_ships_pane() -> void:
	_left = VBoxContainer.new()
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.anchor_bottom = 1
	_left.offset_left = 26
	_left.offset_right = 26 + 292
	_left.offset_top = 92
	_left.offset_bottom = -124
	_left.add_theme_constant_override("separation", 12)
	_table_ui.add_child(_left)
	# The story's checklist (Prologue, ChipStory): what's still open.
	_mission = PanelContainer.new()
	_mission.visible = false
	_left.add_child(_mission)
	_mission_box = VBoxContainer.new()
	_mission_box.add_theme_constant_override("separation", 7)
	_mission.add_child(_mission_box)
	_ships_pane = GlassPane.new(0.05)
	_left.add_child(_ships_pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_ships_pane.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.title("Your ships", 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_ships_n = UITheme.label("", 16, UITheme.MUTED)
	head.add_child(_ships_n)
	_ships_scroll = ScrollContainer.new()
	_ships_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_ships_scroll)
	_ships_list = VBoxContainer.new()
	_ships_list.add_theme_constant_override("separation", 7)
	_ships_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.scroll_into(_ships_scroll, _ships_list, true)


## The right side of the map: the world you picked. Nothing picked, no pane.
func _build_planet_pane() -> void:
	_lead = Control.new()
	UITheme.fill(_lead)
	_lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead.draw.connect(_draw_lead)
	_table_ui.add_child(_lead)
	var side := GlassPane.new(-0.05)
	side.anchor_left = 1
	side.anchor_right = 1
	side.offset_top = 92
	side.offset_bottom = 300
	_table_ui.add_child(side)
	_side = side
	# The whole panel folds away to the right with a little arrow tab on its
	# edge, and comes back the same way. Remembered between sessions.
	_side_tab = _SideTab.new()
	_side_tab.anchor_left = 1
	_side_tab.anchor_right = 1
	_side_tab.offset_top = 116
	_side_tab.offset_bottom = 164
	_side_tab.set_meta("help", "Hide or show the panel")
	_side_tab.pressed.connect(func(): set_side_open(not _side_open))
	_table_ui.add_child(_side_tab)
	var prefs := ConfigFile.new()
	if prefs.load(SIDE_PREFS) == OK:
		_side_open = bool(prefs.get_value("hub", "side_open", true))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	side.add_child(col)
	_panel_title = UITheme.title("", 26)
	col.add_child(_panel_title)
	_panel_body = RichTextLabel.new()
	_panel_body.bbcode_enabled = true
	_panel_body.fit_content = true
	_panel_body.scroll_active = false
	_panel_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_panel_body)
	_side_scroll = ScrollContainer.new()
	_side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_side_scroll)
	_army_list = VBoxContainer.new()
	_army_list.add_theme_constant_override("separation", 7)
	_army_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.scroll_into(_side_scroll, _army_list)
	_into = _army_list
	_hint = UITheme.label("", 14, UITheme.MUTED, true)
	col.add_child(_hint)
	_open_btn = UITheme.icon_button("planet", "Open planet", func(): planet_requested.emit(selected_planet))
	_open_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_open_btn)


## Along the bottom: step back and the comlink on the left; the whole galaxy,
## home, High Command, the comms log and the help on the right.
func _build_table_keys() -> void:
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 12)
	lrow.anchor_top = 1
	lrow.anchor_bottom = 1
	lrow.offset_left = 26
	lrow.offset_top = -70
	lrow.offset_bottom = -26
	_table_ui.add_child(lrow)
	_back_btn = UITheme.key_button("Esc", "Step back", leave_table)
	_back_btn.set_meta("help", "Leave the holotable (Esc). Back: E at the table.")
	lrow.add_child(_back_btn)
	_link_btn = UITheme.key_button("Tab", "Comlink", open_comlink)
	_link_btn.set_meta("help", "Deck plan (Tab). Click a room: go there.")
	lrow.add_child(_link_btn)
	var rrow := HBoxContainer.new()
	rrow.alignment = BoxContainer.ALIGNMENT_END
	rrow.add_theme_constant_override("separation", 8)
	rrow.anchor_left = 1
	rrow.anchor_right = 1
	rrow.anchor_top = 1
	rrow.anchor_bottom = 1
	rrow.offset_left = -330
	rrow.offset_right = -26
	rrow.offset_top = -70
	rrow.offset_bottom = -26
	_table_ui.add_child(rrow)
	# High Command calls in by holo-call (they're not in the hub).
	_hc_btn = _small_key(rrow, "comm", "Republic High Command. Amber: new directive.", _open_hc)
	_hc_btn.visible = false
	_small_key(rrow, "map", "Zoom out: galaxy", show_galaxy)
	_small_key(rrow, "planet", "Zoom in: home world", focus_home)
	_log_btn = _small_key(rrow, "book", "Comms log: all reports", func(): show_log(not _console.visible))
	_small_key(rrow, "", "Help library", func(): help_requested.emit()).text = "?"
	# The intel feed: folded away until you open it.
	_console = IntelConsole.new()
	_console.anchor_left = 1
	_console.anchor_right = 1
	_console.anchor_top = 1
	_console.anchor_bottom = 1
	_console.offset_left = -26 - 300 - 18 - 410
	_console.offset_right = -26 - 300 - 18
	_console.offset_top = -26 - 190
	_console.offset_bottom = -26
	_console.visible = false
	_table_ui.add_child(_console)


func _small_key(row: HBoxContainer, icon: String, help: String, on: Callable) -> Button:
	var b := UITheme.icon_button(icon, "", on, 24)
	b.custom_minimum_size = Vector2(48, 44)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 20)
	b.set_meta("help", help)
	b.tooltip_text = help
	row.add_child(b)
	return b


func show_log(on: bool) -> void:
	_console.visible = on
	UITheme.call_to(_log_btn, on)
	_raise_toast(148.0 if on else 0.0)
	if on:
		_console.refresh()


## A thin line from the pane to the world it's about.
func _draw_lead() -> void:
	if not _side.visible or selected_planet == "" or holo == null or _camera == null:
		return
	var at := holo.global_transform * holo.planet_pos(selected_planet)
	if _camera.is_position_behind(at):
		return
	var p := _camera.unproject_position(at)
	var from := Vector2(_side.position.x + 2.0, _side.position.y + 74.0)
	if p.x > from.x - 30.0 or p.y < 0.0 or p.y > _lead.size.y:
		return
	var d := (from - p).normalized()
	_lead.draw_line(from, p + d * 26.0, Color(UITheme.GOLD, 0.9), 1.6, true)
	_lead.draw_circle(p + d * 26.0, 3.2, UITheme.GOLD)


## On foot: the room's name, one objective, the comlink, and tags on the
## things themselves (HubHud).
func _build_walk_ui(root: Control) -> void:
	_hud = HubHud.new()
	_walk_ui = _hud
	_walk_ui.visible = false
	root.add_child(_walk_ui)
	root.move_child(_walk_ui, _tag.get_index())   # under the name tag
	_set_mode_ui()


## The clock in the top bar: next credits, or how long the pause has left.
func _update_capture() -> void:
	if _capture_lbl == null or not is_instance_valid(_capture_lbl) or selected_planet == "":
		return
	var left := Game.capture_seconds_left(selected_planet)
	if left < 0.0:
		_capture_lbl.text = ""
	elif not Game.enemies_at(selected_planet).is_empty():
		_capture_lbl.text = "⚔ Ground battle in progress. Capture clock: paused."
	else:
		_capture_lbl.text = "⚑ Captured in %s" % GS.clock_text(left)
		if Game.is_paused():
			_capture_lbl.text += " (paused)"


## When the next credits land, while the forecast is out.
func _update_clock() -> void:
	_sec_tick += get_process_delta_time()
	if _sec_tick >= 1.0:
		_sec_tick = 0.0
		_update_capture()
		if holo != null and Game.phase == "campaign":
			holo.update_sieges()
	if _forecast and _forecast.visible and not _forecast_hover:
		_forecast_out += get_process_delta_time()
		if _forecast_out > 0.25:
			_forecast_out = 0.0
			_forecast.fold_in()
	else:
		_forecast_out = 0.0


func toast(text: String) -> void:
	if _toast == null:
		return
	# (The same words again once they've faded are a new message.)
	if _toast_time <= 0.0:
		_toast.text = ""
	var wide := _toast.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_toast.custom_minimum_size.x = minf(ceilf(wide) + 2.0, TOAST_W)
	_toast_box.modulate.a = 1.0 if text != "" else 0.0
	_toast_time = 3.5 + Speech.caption(_toast, text)


func _refresh_hud() -> void:
	if _credits_label == null:
		return
	var campaign := Game.phase == "campaign"
	_update_clock()
	_progress.queue_redraw()
	_credits_label.text = str(int(Game.credits[Game.REPUBLIC]))
	_income_label.text = "+%d" % Game.income_of(Game.REPUBLIC)
	var debt: int = Game.econ.debt()
	_supplies_label.text = str(int(Game.econ.supplies())) + (" (%d owed)" % debt if debt > 0 else "")
	_supplies_label.add_theme_color_override("font_color", UITheme.ACCENT if int(Game.eco.get("arrears", 0)) > 0 or debt > 0 else UITheme.TEXT)
	_senate_chip.visible = campaign and Envoy.unlocked()
	_senate_chip.text = "%d" % Senate.support()
	_senate_chip.set_meta("help", Senate.summary())
	_refresh_mission()
	_clock_ui.visible = campaign
	_update_core_badge()
	_console.refresh()
	_refresh_alerts()
	_flashers.clear()
	_ships_overview()
	_planet_panel()
	if _desk.visible:
		_desk.refresh()
	_fit_soon()


## Every ship you have. The one you picked folds out: its orders, its crew,
## Open ship.
func _ships_overview() -> void:
	for c in _ships_list.get_children():
		_ships_list.remove_child(c)
		c.queue_free()
	var ships := Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") != "")
	_ships_pane.visible = not ships.is_empty()
	_ships_n.text = str(ships.size())
	_into = _ships_list
	for a in ships:
		_force_row(a, true, true)
		if Wings.yours() and a == Game.mixoo_ship():
			_fighter_row()
	_into = _army_list
	_wrap_buttons(_ships_list)


## Under the ship she stands in: your own fighter. A click opens the page
## before a flight.
func _fighter_row() -> void:
	var b := _Row.new()
	b.pressed.connect(func(): flight_requested.emit("table"))
	_into.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	b.add_child(row)
	row.add_child(_thumbs.row_pic("v19", Vector2(72, 42)))
	var txt := VBoxContainer.new()
	txt.add_theme_constant_override("separation", 1)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(txt)
	var no := Wings.problem()
	var why := Wings.wants()
	txt.add_child(UITheme.title("Your fighter", 17))
	txt.add_child(UITheme.label(no if no != "" else (why if why != "" else "Ready to fly"), 14, UITheme.GOLD if no != "" or why != "" else UITheme.MUTED))
	for c: Label in txt.get_children():
		c.clip_text = true
		c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for c: Control in row.find_children("*", "Control", true, false) + [row]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


## The world you picked: who holds it, the facts, what you can do there.
func _planet_panel() -> void:
	for c in _army_list.get_children():
		_army_list.remove_child(c)
		c.queue_free()
	_open_btn.visible = false
	_hint.text = ""
	_capture_lbl = null
	_place_side(false)
	if selected_planet == "":
		return
	var p: Dictionary = Game.planets[selected_planet]
	_panel_title.text = p.name
	if Game.is_station(selected_planet):
		_station_panel(selected_planet)
		return
	# Who holds it first, then the facts in neat rows.
	var opening: bool = Prologue.active()
	var owner_col: Color = (Game.FACTION_COLOR[p.owner] as Color).lightened(0.25)
	var status := "[color=#%s]%s[/color]" % [owner_col.to_html(false), String(STATUS.get(p.owner, "Unclaimed"))]
	if p.owner == Game.REPUBLIC:
		status = "[color=#%s]Yours[/color]" % UITheme.GOLD.to_html(false)
	if opening and selected_planet == Game.HOME:
		# The first mission: an outpost behind their lines, not a world yet.
		var sky := "orbit: ours" if Prologue.step() in ["board", "noticed", "dig_in", "free"] else "droid fleet returning" if Prologue.step() == "defend" else "orbit: droids"
		status = "[color=#%s]A foothold[/color], %s" % [UITheme.GOLD.to_html(false), sky]
	_panel_body.text = status
	_planet_facts(selected_planet)
	if Game.enemy_siege_seconds_left(selected_planet) >= 0.0:
		if Game.battles.has(selected_planet):
			_army_list.add_child(UITheme.label("Siege paused: space battle first", 15, UITheme.GOLD, true))
		else:
			_army_list.add_child(UITheme.label("Under siege. Falls in: %s" % GS.clock_text(Game.enemy_siege_seconds_left(selected_planet)), 15, UITheme.ACCENT, true))

	if Game.battles.has(selected_planet):
		var bt: Dictionary = Game.battles[selected_planet]
		_army_list.add_child(UITheme.call_to(_act_button("fighter", "Space battle, %s" % Game.space.left_text(bt).to_lower(), func(): space_requested.emit(selected_planet))))
	elif p.owner == Game.REPUBLIC and Game.phase == "campaign" and (not opening or Prologue.step() in ["dig_in", "defend"]):
		_army_list.add_child(_act_button("shield", "Defence plan", func(): defence_requested.emit(selected_planet),
			"Ship positions, formation, fire orders"))
	# Winning worlds over is Chime's job: his holonet office.
	if opening:
		pass   # Chime's holonet work starts once Anaxes is free
	elif p.owner == Game.REPUBLIC and Game.phase == "campaign" and p.get("kind", "") != "station":
		if Game.patrol_of(selected_planet).is_empty():
			_army_list.add_child(UITheme.call_to(_act_button("patrol", "Send patrol", func(): patrol_requested.emit(selected_planet),
				"Patrol: keeps order, fights first in a droid landing. Limit: 1 detachment per world.")))
		_army_list.add_child(_act_button("comm", "Improve reputation", func(): talk_requested.emit(selected_planet),
			"Chime's holonet office: campaigns, visits, local voice"))
	elif p.owner == Game.NEUTRAL and Game.phase == "campaign" and p.get("kind", "") != "station":
		_army_list.add_child(_act_button("comm", "Send broadcast", func(): talk_requested.emit(selected_planet),
			"Chime's holonet office. Sympathetic worlds: half the claim time."))
	if not p.get("captives", []).is_empty():
		var n := 0
		for sq in p.captives:
			n += sq.troopers.size()
		_army_list.add_child(UITheme.label("Captured troopers here: %d" % n, 15, UITheme.ACCENT, true))
	if Game.capture_seconds_left(selected_planet) >= 0.0:
		_capture_lbl = UITheme.label("", 18, UITheme.GOLD, true)
		_army_list.add_child(_capture_lbl)
		_update_capture()
	var theirs := Game.enemies_at(selected_planet)
	var ground := Game.armies_at(selected_planet, Game.REPUBLIC).filter(func(a): return a.get("ship", "") == "")
	if not ground.is_empty():
		_section("On the ground")
		for a in ground:
			_force_row(a, true)
	if GS.hostile(p.owner) and not Game.is_station(selected_planet):
		_enemy_forces(selected_planet, theirs)
	elif not theirs.is_empty():
		_section("Enemy forces")
		for a in theirs:
			var what := "guards" if a.faction == Game.HUTT else "droids"
			_army_list.add_child(UITheme.label("%s, %d %s" % [a.name, Game.army_size(a), what], 15, Game.FACTION_COLOR[a.faction].lightened(0.3)))
	_open_btn.visible = _can_open(selected_planet)
	if _can_move():
		_hint.text = "Pick a destination for %s" % selected_army.name
	_hint.visible = _hint.text != ""


func _act_button(icon: String, text: String, on: Callable, help := "") -> Button:
	var b := UITheme.icon_button(icon, text, on)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if help != "":
		b.tooltip_text = help
		b.set_meta("help", help)
	return b


## (Once the new rows know how tall they are.)
func _fit_soon() -> void:
	_fit_panes.call_deferred()
	if is_inside_tree():
		await get_tree().process_frame
		_fit_panes()


## Both panes are only as tall as what's in them, up to the bottom row.
func _fit_panes() -> void:
	if _ships_list == null or not is_inside_tree():
		return
	var high := _table_ui.size.y - 124.0        # the pane's own bottom edge at most: its disc goes under it
	# (With a long list of goals "Coming up" gets one line, or none: the ships
	# need the room more.)
	for most in [0, 1, 2]:
		for i in _soon.size():
			(_soon[i] as Control).visible = i == most
		_fit(_ships_pane, _ships_scroll, _ships_list, high - _ships_top())
		if _soon.is_empty() or not _ships_pane.visible or _ships_top() + _ships_pane.get_combined_minimum_size().y <= high + 18.0:
			break
	_fit(_side, _side_scroll, _army_list, high - _side.offset_top)
	_side.offset_bottom = _side.offset_top + _side.get_combined_minimum_size().y


func _ships_top() -> float:
	return _left.position.y + (_mission.get_combined_minimum_size().y + 12.0 if _mission.visible else 0.0)


func _fit(pane: Control, scroll: ScrollContainer, list: Control, room: float) -> void:
	scroll.custom_minimum_size.y = 0.0
	var rest := pane.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = clampf(list.get_combined_minimum_size().y, 0.0, maxf(room - rest, 90.0))


## The story's checklist (Prologue.objectives, then the chip story's), at the
## table: what's still open, each with its button. On foot only the first.
func _refresh_mission() -> void:
	var chip := not Prologue.active()
	var list: Array = [] if not visible else (ChipStory.objectives() if chip else Prologue.objectives())
	if visible and chip:
		list = list + SideStories.objectives()   # Hunker's and Soi's side stories
	var open := list.filter(func(o): return not o.done)
	# (Only its heading while a ship is picked: her orders need the room.)
	var brief := not selected_army.is_empty()
	var soon := StoryLog.coming() if visible and chip and not brief else []
	_mission.visible = not open.is_empty() or not soon.is_empty()
	var sig := str(list) + str(brief) + str(soon)
	if sig == _mission_sig:
		return
	_mission_sig = sig
	_soon = []
	_hud.set_goals(list)
	waits_on = String(open[0].text) if not open.is_empty() and open[0].has("wait") else ""
	for c in _mission_box.get_children():
		_mission_box.remove_child(c)
		c.queue_free()
	if not open.is_empty():
		_mission_rows(list, open, chip, brief)
	if not soon.is_empty():
		_mission_soon(soon)
	Sfx.wire_buttons(_mission_box)
	_fit_soon()


## What opens next in the side stories, and the way to all of them.
func _mission_soon(soon: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_mission_box.add_child(row)
	var line := UITheme.label("Coming up: " + String(soon[0]).replace(":", ","), 14, UITheme.MUTED)
	_mission_box.add_child(line)
	_soon = [row, line]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	for text in ["Coming up"] + soon:
		col.add_child(UITheme.label(text, 14, UITheme.MUTED))
	(col.get_child(0) as Label).add_theme_font_override("font", UITheme.font(600))
	var b := UITheme.button("Stories", func(): story_requested.emit(CrewRecords.LOG))
	b.name = "Stories"
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)


func _mission_rows(list: Array, open: Array, chip: bool, brief: bool) -> void:
	var head := HBoxContainer.new()
	_mission_box.add_child(head)
	var name := ChipStory.title() if chip else Prologue.title()
	var t := UITheme.title(name.substr(0, 1) + name.substr(1).to_lower().replace("anaxes", "Anaxes").replace("bastion", "Bastion"), 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.label("%d of %d" % [list.size() - open.size(), list.size()], 15, UITheme.MUTED))
	var bar := UITheme.bar("gold", 6)
	bar.max_value = list.size()
	bar.value = list.size() - open.size()
	_mission_box.add_child(bar)
	for o in ([] if brief else open):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_mission_box.add_child(row)
		var l := UITheme.label(String(o.text).get_slice(" (", 0) if String(o.text).length() > 52 else String(o.text), 15, UITheme.TEXT, true)
		l.add_theme_constant_override("line_spacing", -4)      # (a regiment's full name takes two)
		l.tooltip_text = String(o.text)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		var act := String(o.act)
		if act == "":
			continue
		var what: String = "Talk" if act.begins_with("talk_") else {"open_home": "Open", "open_orbit": "Open", "open_build": "Open", "watch": "Watch", "platform": "Watch" if Game.battles.has(Game.HOME) else "Attack", "prizes": "Prizes", "defence_plan": "Plan",
			"patrol_home": "Patrol", "office": "Office", "ember_relay": "Land", "ember_yards": "Search", "soi_answer": "Answer", "soi_discs": "Land", "next_turn": "Next turn"}.get(act, "Show" if act.begins_with("world_") else ("Land" if act.begins_with("regiment_") or act.begins_with("relieve_") else "Go"))
		var b := UITheme.call_to(UITheme.button(what, func(): _mission_act(act)))
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)


## What a button on a checklist does: here, and on the crew records.
func do_act(act: String) -> void:
	_mission_act(act)


func _mission_act(act: String) -> void:
	if act.begins_with("talk_"):
		_go_talk(act.trim_prefix("talk_"))
		return
	if act.begins_with("world_"):
		fly_to(act.trim_prefix("world_"))
		return
	if act.begins_with("relieve_"):
		var there := Beside.ship_there(act.trim_prefix("relieve_"))
		if not there.is_empty():
			relief_requested.emit(int(there.id))
		return
	if act.begins_with("regiment_"):
		regiments_requested.emit(act.trim_prefix("regiment_"))
		return
	match act:
		"open_home":
			planet_requested.emit(Game.HOME)
		"open_orbit":
			build_requested.emit(Game.HOME, "orbit")
		"open_build":
			var at := ChipStory.build_spot()
			build_requested.emit(String(at[0]), String(at[1]))
		"next_turn":
			Game.next_turn()
		"vet_run":
			chapter_requested.emit()
		"cold_pick", "cold_run", "cold_brig":
			cold_requested.emit(act)
		"watch":
			space_requested.emit(Game.HOME)
		"platform":
			if Prologue.start_platform() != "":
				space_requested.emit(Game.HOME)
		"prizes":
			prize_requested.emit()
		"hangar":
			go_to_room("hangar")
		"defence_plan":
			defence_requested.emit(Game.HOME)
		"patrol_home":
			patrol_requested.emit(Game.HOME)
		"office":
			holonet_requested.emit("")
		"lockers", "mess", "range", "brig", "memorial":
			go_to_room(act)
		"teams":
			army_requested.emit()
		"wings":
			flight_requested.emit("table")
		"wings_gift":
			wings_requested.emit()
		"research":
			research_requested.emit()
		"ember_relay":
			var there := Emberwake.ship_there()
			if not there.is_empty():
				relief_requested.emit(int(there.id))
		"ember_yards":
			search_yards()
		"rescue":
			Muster.last = "rescue"
			to_gunship()
		"soi_answer":
			soi_answered.emit()
		"soi_discs":
			var over := Soi.ship_there()
			if not over.is_empty():
				relief_requested.emit(int(over.id))


## Hunker's Emberwake, over Kuat (Emberwake.search).
func search_yards() -> void:
	var no := Emberwake.search()
	if no != "":
		toast(no)


## Talk to someone from the checklist: right away if he's in the room with
## you, else you're walked to where he is.
func _go_talk(id: String) -> void:
	var there := _room_with(id)
	if there == "" or there == (_room_here() if walking else "war") or (lift_locked() and there in LIFT_ROOMS):
		cast_talk_requested.emit(id)
	else:
		go_to_room(there, id)


## Fold the side panel away (false) or bring it back (true).
func set_side_open(open: bool, animate := true) -> void:
	if open == _side_open:
		return
	_side_open = open
	var prefs := ConfigFile.new()
	prefs.load(SIDE_PREFS)
	prefs.set_value("hub", "side_open", open)
	prefs.save(SIDE_PREFS)
	_place_side(animate)


func side_open() -> bool:
	return _side_open


## Slide the panel (and its tab) to where it belongs; folded = just off the
## right edge of the screen, with the tab left on the edge. Nothing picked:
## no panel at all.
func _place_side(animate: bool) -> void:
	if _side == null or _toast == null:
		return
	var some := selected_planet != ""
	var wide := 300.0
	var out := _side_open and some
	var lo := -26.0 - wide + (0.0 if out else wide + 60.0)
	var tab_right := (lo - 6.0) if out else -8.0
	_side_tab.open = _side_open
	_side_tab.visible = some
	_side_tab.queue_redraw()
	if out:
		_side.visible = true
	if _side_tw and _side_tw.is_valid():
		_side_tw.kill()
	if not animate:
		_side.offset_left = lo
		_side.offset_right = lo + wide
		_side_tab.offset_left = tab_right - 28.0
		_side_tab.offset_right = tab_right
		_side.visible = out
		return
	_side_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_side_tw.tween_property(_side, "offset_left", lo, 0.28)
	_side_tw.tween_property(_side, "offset_right", lo + wide, 0.28)
	_side_tw.tween_property(_side_tab, "offset_left", tab_right - 28.0, 0.28)
	_side_tw.tween_property(_side_tab, "offset_right", tab_right, 0.28)
	if not out:
		_side_tw.chain().tween_callback(func(): _side.visible = false)


## Folded away while you pick something on the map: the tab glows. Everything
## else that wants you shows as an amber call or on the comlink.
func _side_attention() -> void:
	if _side_tab == null:
		return
	if _side_open:
		_side_seen = selected_planet
	_side_tab.set_glow("Selected. Details: panel." if not _side_open and selected_planet not in ["", _side_seen] else "")
	_refresh_alerts()


## What wants you, for the comlink, the amber line on foot and the calls
## under the strip.
func _refresh_alerts() -> void:
	if _hud == null or not visible:
		return
	_alerts = HubAlerts.list(_room_with)
	if _alerts.is_empty() and not lift_locked() and Game.phase == "campaign" and not bool(Game.flags.get("cockpit_seen", false)):
		_alerts.append({"id": "talk:hunker", "room": "cockpit", "text": "Hunker: cockpit", "clock": "", "direct": false, "who": "hunker"})
	_hud.set_alerts(_alerts, _room_here() if walking else "")
	if _comlink.visible:
		_comlink.refresh(_room_list(), _alerts, lift_locked())
	_refresh_hc()
	(_link_btn.get_child(0).get_child(1) as Label).text = "Comlink" if _alerts.is_empty() else "Comlink  %d" % _alerts.size()
	UITheme.key_fit(_link_btn)
	UITheme.call_to(_link_btn, _alerts.any(func(a): return (not a.direct or a.id in ["muster", "ground"]) and a.id not in ["orders", "battle"]))
	var sig := ""
	for a in _alerts:
		if a.direct:
			sig += String(a.id) + String(a.text)
	if sig != _calls_sig:
		_calls_sig = sig
		for c in _calls_box.get_children():
			c.queue_free()
		for a in _alerts:
			if a.direct:
				var b := UITheme.call_to(UITheme.icon_button("comm", "", answer_alert.bind(String(a.id))))
				b.set_meta("alert", a.id)
				_calls_box.add_child(b)
	for b in _calls_box.get_children():
		for a in _alerts:
			if a.id == b.get_meta("alert"):
				b.text = String(a.text) + ("  " + String(a.clock) if a.clock != "" else "")


## A call you can take from anywhere aboard.
func answer_alert(id: String) -> void:
	match id:
		"call":
			call_requested.emit()
		"prize":
			prize_requested.emit()
		"muster", "ground":
			brief_requested.emit()
		"hc":
			_open_hc()
		"brig":
			brig_requested.emit("")


## (The same for the crew records: the comlink's names.)
func room_with(id: String) -> String:
	return _room_with(id)


## Which room a crew member is in, "" if he isn't aboard.
func _room_with(id: String) -> String:
	var rig := crew_rig(id)
	if rig == null or not rig.is_inside_tree():
		return ""
	# A man who walks about (_roam) is hidden while you couldn't see him
	# anyway, on another deck or behind a door: he is still where he is.
	if not rig.visible and (not _roam.has(id) or Cast.gone(id) or Cast.away(id)):
		return ""
	return _room_at(rig.global_position)


func _room_here() -> String:
	return _room_at(_walk.pos)



## What hums, bubbles and ticks where it stands (RoomSound). In a room that is
## put away it is quiet by itself.
var _pot_sound: AudioStreamPlayer3D

func _room_noises() -> void:
	RoomSound.spot("holo_hum", holo, Vector3.ZERO, 1.5, 9.0)
	for wall in [1.0, 7.0]:
		RoomSound.spot("console_work", _sound, RoomDressing.wall_out(wall) * (RoomDressing.RADIUS - 0.6) + Vector3(0, 1.1, 0), 1.2, 6.5)
	if _dressing.has("tank"):
		RoomSound.spot("bacta_tank", _dressing.med, (_dressing.med as Node3D).to_local(_dressing.tank), 1.2, 9.0)
		RoomSound.spot("med_monitor", _dressing.med, (_dressing.med as Node3D).to_local(_dressing.tank), 1.5, 10.0)
	if _dressing.has("cook"):
		_pot_sound = RoomSound.spot("pot_boil", _dressing.mess, (_dressing.mess as Node3D).to_local(_dressing.cook.pot), 1.2, 8.0)
	var hangar: Dictionary = _decks.get("hangar", {})
	if hangar.has("engine_desk"):
		RoomSound.spot("console_work", hangar.reactor, (hangar.reactor as Node3D).to_local(hangar.engine_desk), 1.2, 6.5)


## The room whose background you hear.
func _ears() -> String:
	var here := _room_here() if walking or _moving_view else "war"
	return "hall" if here == "mess" and Works.closed("mess") else here


## Which room a spot is in: the cockpit and the hangar by their height, the
## rest by the floor plan (RoomDressing's annex, in its own frame).
func _room_at(p: Vector3) -> String:
	if p.y > 20.0:
		return "cockpit"
	if p.y < -20.0:
		if BrigRoom.has(p):
			return "brig"
		if MemorialRoom.has(p):
			return "memorial"
		if p.z > RangeRoom.BACK + 0.2:
			return "range"
		return "reactor" if p.z > ShipDecks.HG_BACK and p.x < ReactorRoom.X.y + 0.3 else "hangar"
	if _dressing.get("mess") != null and p.dot(RoomDressing.wall_out(RoomDressing.MESS_WALL)) > RoomDressing.RADIUS + 0.3:
		return "mess"
	var annex: Node3D = _dressing.get("annex")
	if annex == null or p.dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL)) < RoomDressing.RADIUS + 0.3:
		return "war"
	var l := annex.global_transform.affine_inverse() * p
	if l.z > RoomDressing.MED_Z.x - 0.1:
		return "medbay"
	if l.x > RoomDressing.HALL_X.y + 0.1:
		return "lockers"
	if l.x < RoomDressing.HALL_X.x - 0.1:
		return "bunks"
	return "hall"


## Every room for the comlink: what's in it, whether you can go there.
func _room_list() -> Dictionary:
	var here := _room_here() if walking else "war"
	var shut := lift_locked()
	var out := {}
	var hurt := []
	for id in Cast.CAST:
		if Game.cast_wounded(id) and Cast.known(id):
			hurt.append(Cast.short_of(id).get_slice(" ", Cast.short_of(id).get_slice_count(" ") - 1))
	for id in Aboard.men():      # (your own men on the beds, red on the map)
		if _room_with(id) == "medbay" and Comlink.face(id).get("wounded", false):
			hurt.append(Cast.short_of(id).get_slice(" ", Cast.short_of(id).get_slice_count(" ") - 1))
	var about := {
		"war": "Holotable, research, holonet", "cockpit": "Flight deck", "hangar": "Ships, dock, gunship",
		"lockers": "Armoury", "bunks": "Beds", "mess": "Meals", "reactor": "Ships and fittings", "range": "Blasters, three lanes",
		"brig": "Prisoners: %d" % Brig.held().size() if Brig.working() or not Brig.held().is_empty() else "Military Police: %d/%d" % [Brig.watch(), Brig.LEAST],
		"memorial": "Fallen: %s" % (str(Game.fallen.size()) if not Game.fallen.is_empty() else "none"),
		"medbay": "Wounded: none" if hurt.is_empty() else ("Wounded: %s" % hurt[0] if hurt.size() == 1 else "Wounded: %d" % hurt.size()),
	}
	for id in Works.JOBS:
		if Works.closed(id):
			about[id] = Works.sub(id)
	for id in Comlink.PLACES:
		var open: bool = about.has(id) and not (shut and id in LIFT_ROOMS)
		var waiting := _alerts.filter(func(a): return a.room == id)
		var sub := String(about.get(id, "Sealed")) if open else ("Lift locked" if about.has(id) else "Sealed")
		if id == here:
			sub = "You are here"
		out[id] = {"sub": sub, "open": open, "here": id == here, "count": waiting.size() if open else 0}
	return out


## The comlink (Tab): the ship as a hologram.
func open_comlink() -> void:
	if _lifting or _ui_busy() or _intro_playing:
		return
	_refresh_alerts()
	_comlink.open(_room_list(), _alerts, lift_locked())


## The decks for the comlink's hologram (DeckMap.build): where the rooms are,
## what stands in them, which craft is on the pad.
func _ship_plan() -> Dictionary:
	var h: Dictionary = _decks.hangar
	var craft := "" if _swap != null else ("shuttle" if _shuttle_in else "gunship")
	var hull: Array = h.gunship_boxes.slice(0, 3) + h.shuttle_boxes.slice(0, ShipDecks.SHUTTLE_SOLID.size()) + h.get("ring_boxes", [])
	var lifts := {}
	for deck in ["hub", "cockpit", "hangar"]:
		lifts[deck] = _lift_of(deck).get("step", Vector3.ZERO)
	return {"annex": (_dressing.annex as Node3D).global_transform, "mess": (_dressing.mess as Node3D).global_transform, "lifts": lifts, "craft": craft,
		"boxes": {"hub": _dressing.boxes, "cockpit": _decks.cockpit.boxes, "hangar": (h.boxes as Array).filter(func(b): return not b in hull)}}


## Everybody aboard, for the comlink's hologram: the crew, and the men of yours
## who have no story of their own (crew: false).
func _aboard_now() -> Array:
	var out := []
	for id in Cast.CAST.keys() + Cast.BUNK.keys() + Aboard.men():
		if _room_with(id) == "":
			continue
		var man := Aboard.is_man(id)
		var story := HubAlerts.story_of(id) if not man else ""
		var look := Comlink.face(id)
		out.append({"id": id, "name": Cast.short_of(id), "known": Cast.known(id), "rank": Cast.info(id).get("rank", "private"), "role": String(Cast.info(id).get("role", "")), "look": look,
			"crew": not man or Cast.id_in(look) != "", "wants": _alerts.any(func(a): return a.who == id and HubAlerts.leads(a)),
			"star": story == "Personal story", "topic": HubAlerts.topic(id) if not man else "",
			"hurt": look.get("wounded", false) if man else Game.cast_wounded(id)})
	return out


## Where somebody is: [room, spot], [] = not aboard.
func _spot_of(id: String) -> Array:
	var room := _room_with(id)
	return [room, crew_rig(id).global_position] if room != "" else []


## Walk there: a short dip to black and you're standing in the room, in
## front of whoever wants you. From the holotable too.
func go_to_room(id: String, who := "") -> void:
	_comlink.close()
	if _lifting or (lift_locked() and id in LIFT_ROOMS):
		return
	# (What waits at the gunship goes before anybody there who wants a word.)
	if who == "" and not (id == "hangar" and Muster.waiting() != ""):
		for a in _alerts:
			if a.room == id and a.who != "" and not a.id in ["tour", "plans"] and crew_rig(a.who) != null:
				who = a.who
				break
	_lifting = true
	if _brig != null:
		_brig.panels_shut()
		_works.panels_shut()
	_hud.tags.clear()
	_make_fade()
	Sfx.play("door_open", 0.0, 0.04)
	var tw := create_tween()
	tw.tween_method(func(k: float): _fade.modulate.a = k, 0.0, 1.0, 0.22)
	tw.tween_callback(func():
		if not walking:
			walking = true
			_moving_view = false
			_view_p = 1.0
		_free_cursor = false
		_stand_in(id, who)
		if id == "cockpit":
			Game.flags["cockpit_seen"] = true
		_apply_view()
		_set_mode_ui())
	tw.tween_interval(0.12)
	tw.tween_method(func(k: float): _fade.modulate.a = 1.0 - k, 0.0, 1.0, 0.3)
	tw.tween_callback(func():
		_lifting = false
		_fade.hide()
		_set_deck(_deck))


## To the gunship, where something waits for you (Muster): down to the hangar
## from wherever you are, or a word about it when you're there already.
func to_gunship() -> void:
	if walking and _room_here() == "hangar":
		toast(Muster.where())
		return
	go_to_room("hangar")


## To the seat beside Hunker (the developer menu).
func to_copilot() -> void:
	if walking and _deck == "cockpit":
		leave_cards()
	go_to_room("cockpit")
	await get_tree().create_timer(0.3).timeout
	_walk.pos = (_decks.cockpit.root as Node3D).global_transform * Vector3(0.05, 0, -0.45)
	_walk.yaw = -0.6
	_walk.pitch = -0.35


## To your seat at the card table (the developer menu).
func to_cards() -> void:
	if not _dressing.has("card_seats"):
		return
	go_to_room("mess")
	await get_tree().create_timer(0.3).timeout
	var s: Array = _dressing.card_seats[0]
	var back: Vector3 = (((s[0] - s[1]) as Vector3) * Vector3(1, 0, 1)).normalized()
	var p := _walk.resolve(Vector2(s[0].x + back.x * 0.75, s[0].z + back.z * 0.75))
	_walk.pos = Vector3(p.x, float(_walk.floor_at.call(p)), p.y)
	_walk.yaw = atan2(back.x, back.z)
	_walk.pitch = -0.35


## To the firing range (the developer menu).
func to_range() -> void:
	go_to_room("range")


## Rooms you need the lift for.
const LIFT_ROOMS := ["cockpit", "hangar", "reactor", "range", "brig", "memorial"]


## Put the walker in a room, looking at what matters there.
func _stand_in(id: String, who: String) -> void:
	_set_deck(_deck_of(id))
	var at: Vector3
	var look: Vector3
	if id in ["cockpit", "hangar"]:
		at = _lift_of(id).step
		look = (_gunship_at() if Muster.waiting() != "" else _decks.hangar.console) if id == "hangar" else at + Vector3(0, 0, -3)
	elif id == "reactor":
		var deck: Node3D = _decks.hangar.root
		at = deck.position + Vector3(ReactorRoom.DOOR_X, 0, ReactorRoom.Z.x + 1.0)
		look = deck.position + ReactorRoom.CORE
	elif id == "range" and Works.closed(id):
		var deck: Node3D = _decks.hangar.root
		at = deck.position + Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 2.1)
		look = deck.position + Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK)
	elif id == "range":
		var deck: Node3D = _decks.hangar.root
		at = deck.position + Vector3(RangeRoom.DOOR_X, 0, RangeRoom.Z0 + 0.75)
		look = deck.position + Vector3(RangeRoom.DOOR_X, 0, RangeRoom.END)
	elif id == "brig":
		# (without a guard before its door, by the board that gives it one)
		var deck: Node3D = _decks.hangar.root
		if Brig.working():
			at = deck.position + Vector3(BrigRoom.MID.x, 0, BrigRoom.MID.z - BrigRoom.R + 0.7)
			look = deck.position + BrigRoom.MID
			if Brig.only_cores():
				look = (_decks.hangar.brig_cores[0] as Node3D).global_position
				at = Vector3(look.x - 1.9, deck.position.y, look.z)
		else:
			at = deck.position + Vector3(BrigRoom.DOOR_X - 1.2, 0, ShipDecks.HG_BACK - 2.6)
			look = deck.position + Vector3(BrigRoom.DOOR_X - (1.76 if Brig.built() else 0.0), 0, ShipDecks.HG_BACK)
	elif id == "memorial":
		var base: Vector3 = (_decks.hangar.root as Node3D).position
		at = base + Vector3(MemorialRoom.DOOR_X, 0, MemorialRoom.Z0 + 0.9 if _hall.open() else ShipDecks.HG_BACK - 2.8)
		look = base + (MemorialRoom.CROSS if _hall.open() else Vector3(MemorialRoom.DOOR_X, 0, ShipDecks.HG_BACK))
	elif id == "mess" and _dressing.get("mess") != null:
		var mx: Transform3D = (_dressing.mess as Node3D).global_transform
		at = mx * Vector3(RoomDressing.MESS_AT, 0, MessHall.Z.x + 0.9)
		look = mx * Vector3((MessHall.X.x + MessHall.X.y) * 0.5, 0, MessHall.Z.y)
	elif id == "war" or _dressing.get("annex") == null:
		at = _dressing.spawn
		look = Vector3.ZERO
	else:
		var xf: Transform3D = (_dressing.annex as Node3D).global_transform
		var hall := (RoomDressing.HALL_X.x + RoomDressing.HALL_X.y) * 0.5
		var spots := {
			"medbay": [Vector3(hall, 0, RoomDressing.MED_Z.x + 0.9), Vector3((RoomDressing.MED_X.x + hall) * 0.5, 0, RoomDressing.MED_Z.y)],
			"lockers": [Vector3(RoomDressing.LOCK_X.x + 0.8, 0, (RoomDressing.LOCK_DOOR.x + RoomDressing.LOCK_DOOR.y) * 0.5), Vector3(RoomDressing.LOCK_X.y, 0, RoomDressing.LOCK_Z.y - 1.6)],
			"bunks": [Vector3(RoomDressing.BUNK_X.y - 0.8, 0, (RoomDressing.BUNK_Z.x + RoomDressing.BUNK_Z.y) * 0.5), Vector3(RoomDressing.BUNK_X.x, 0, (RoomDressing.BUNK_Z.x + RoomDressing.BUNK_Z.y) * 0.5)],
		}
		var sp: Array = spots.get(id, [Vector3(hall, 0, 9.0), Vector3(hall, 0, 15.0)])
		at = xf * (sp[0] as Vector3)
		look = xf * (sp[1] as Vector3)
	var rig := crew_rig(who) if who != "" else null
	if rig != null and _room_with(who) == id:
		look = rig.global_position
		_walk.pos = look
		_walk_obstacles()
		# In front of him, or the nearest side of him with room to stand, on his floor.
		# (Hunker sits facing the dash: stay by the lift and look at him.)
		for turn in ([] if id == "cockpit" else [0.0, 0.9, -0.9, 1.4, -1.4, 1.8, -1.8, 2.6]):
			var want := rig.global_position + rig.global_basis.z.normalized().rotated(Vector3.UP, turn) * 1.5
			var free := _walk.resolve(Vector2(want.x, want.z))
			if free.distance_to(Vector2(want.x, want.z)) < 0.12 and _room_at(Vector3(free.x, look.y, free.y)) == id \
					and (id != "brig" or absf(float(_walk.floor_at.call(free)) - look.y) < 0.6):
				at = Vector3(free.x, look.y, free.y)
				break
	_walk.pos = at
	_walk_obstacles()
	var p := _walk.resolve(Vector2(at.x, at.z))
	_walk.pos = Vector3(p.x, float(_walk.floor_at.call(p)), p.y)
	var to := Vector2(look.x - p.x, look.z - p.y)
	_walk.yaw = atan2(-to.x, -to.y) if to.length() > 0.05 else _walk.yaw
	_walk.pitch = -0.06
	_walk.vel = Vector3.ZERO
	_look_ahead()


func _make_fade() -> void:
	if _fade == null:
		_fade = ColorRect.new()
		_fade.color = Color.BLACK
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_walk_ui.get_parent().add_child(_fade)
	_fade.modulate.a = 0.0
	_fade.show()


## The little arrow tab on the side panel's edge: points right to fold the
## panel away, left to bring it back. Glows gold while folded and something
## needs you.
class _SideTab extends Button:
	var open := true
	var glow := false
	var _base_help := ""

	func set_glow(why: String) -> void:
		if _base_help == "":
			_base_help = String(get_meta("help", ""))
		var on := why != ""
		set_meta("help", (_base_help + " Glowing: " + why) if on else _base_help)
		if on != glow:
			glow = on
			set_process(on)
			queue_redraw()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var hot := is_hovered()
		var r := Rect2(Vector2.ZERO, size)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006) if glow else 0.0
		if glow:
			for k in 3:
				draw_rect(r.grow(float(3 - k) * 3.0), Color(UITheme.GOLD, (0.08 + 0.12 * pulse) * float(k + 1) / 3.0), false, 3.0)
		var sb := UITheme.hot_box() if glow else (UITheme.hover_box() if hot else UITheme.btn_box())
		draw_style_box(sb, r)
		var c := size * 0.5
		var d := 1.0 if open else -1.0
		var pts := PackedVector2Array([c + Vector2(-4.0 * d, -8.0), c + Vector2(4.0 * d, 0.0), c + Vector2(-4.0 * d, 8.0)])
		draw_polyline(pts, UITheme.GOLD if hot else (UITheme.GOLD.lightened(0.3 * pulse) if glow else UITheme.TEXT), 2.5, true)


## Senate support on the top bar: a small drawn Senate dome and the number.
## Click: Chime's office, Senate page.
class _SenateChip extends Button:
	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_font_size_override("font_size", 16)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			add_theme_color_override(k, UITheme.ORANGE if k == "font_hover_color" else UITheme.GOLD)
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			var sb := StyleBoxEmpty.new()
			sb.content_margin_left = 30
			sb.content_margin_right = 4
			add_theme_stylebox_override(st, sb)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var col: Color = UITheme.ORANGE if is_hovered() else UITheme.GOLD
		var c := Vector2(13, size.y * 0.5 + 1)
		draw_arc(c + Vector2(0, -3), 8.0, PI, TAU, 18, col, 2.0, true)
		draw_line(c + Vector2(-10, -3), c + Vector2(10, -3), col, 2.0)
		for x in [-6.0, 0.0, 6.0]:
			draw_line(c + Vector2(x, -1), c + Vector2(x, 6), col, 2.0)
		draw_line(c + Vector2(-11, 8), c + Vector2(11, 8), col, 2.0)
		draw_line(c + Vector2(0, -11), c + Vector2(0, -15), col, 1.5)


## A small heading in the side panel.
func _section(text: String) -> void:
	_army_list.add_child(UITheme.title(text.substr(0, 1) + text.substr(1).to_lower(), 16, UITheme.LINE))


## The world's facts as label / value rows.
func _planet_facts(pid: String) -> void:
	var p: Dictionary = Game.planets[pid]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	_army_list.add_child(grid)
	var row := func(key: String, value: String, col: Color, help := "") -> void:
		var k := UITheme.label(key.substr(0, 1) + key.substr(1).to_lower(), 14, UITheme.MUTED)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(k)
		var v := UITheme.label(value, 15, col, true)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if help != "":
			v.set_meta("help", help)
			v.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(v)
	row.call("Region", String(p.get("region", "")), UITheme.TEXT)
	row.call("Income", "+%d credits every 3 turns" % Game.income_of_world(p), UITheme.GOLD,
		"World income, every 3 turns" if p.owner != Game.REPUBLIC else "Your income here, every 3 turns. Rises with reputation.")
	if p.owner == Game.REPUBLIC:
		row.call("Supplies", "+%d/day  ·  upkeep: %d/day" % [Game.econ.supply_of(p) * LogisticsView.STEPS, Game.econ.upkeep_of(p)], Color("6fd18b"))
		var rv: int = Game.econ.rep(p)
		row.call("People", "%s (%+d)" % [Game.econ.rep_name(p), rv], LogisticsView._rep_col(rv))
		if not Game.is_station(pid) and not Prologue.active():
			var pat := Game.patrol_of(pid)
			row.call("Patrol", String(pat.squad.name) if not pat.is_empty() else "none", UITheme.TEXT if not pat.is_empty() else UITheme.MUTED,
				"Patrol: keeps order, fights first in a droid landing. Limit: 1 detachment. Set in: Open planet > Patrol.")
	if int(p.get("defence", 0)) > 0:
		row.call("Defence", str(p.defence), Color("7fd4ff"))
	# Part 4: what the space around the world is like (the charts are no secret),
	# and what you have built in its orbit.
	var terr: Array = SpaceTerrain.for_world(pid)
	if not terr.is_empty() and not Game.is_station(pid):
		var tips := []
		var seen := {}
		for z in terr:
			if not seen.has(z.kind):
				seen[z.kind] = true
				tips.append("%s: %s Protected by: %s." % [SpaceTerrain.KINDS[z.kind].name, SpaceTerrain.KINDS[z.kind].about, String(Galaxy.MODULES[SpaceTerrain.KINDS[z.kind].counter].name).to_lower()])
		row.call("Space", SpaceTerrain.describe(terr), Color(SpaceTerrain.KINDS[terr[0].kind].col).lightened(0.15), "\n".join(tips))
	if p.owner == Game.REPUBLIC:
		var orb: Array = Game.orbitals(pid)
		var built := Orbitals.describe(orb, {})
		if built != "":
			row.call("Orbit", built.substr(0, 1).to_upper() + built.substr(1), Color("7fd4ff"),
				"Fight in every space battle over this world. Build: Orbit tab.")
	var core := Galaxy.core_info(pid)
	if not core.is_empty():
		var cis: bool = pid in Galaxy.cis_core_ids()
		row.call("Core world", "%s · %s" % ["Separatist" if cis else "Republic", core.role],
			Color("8fb8ff") if cis else Color("ff8a80"),
			String(core.about) + (("  Capture effect: " + String(core.effect)) if cis else ""))
	elif pid in Galaxy.STRONGHOLDS and p.owner == Game.CIS:
		row.call("Defences", "Fortified: large garrison, flagship in orbit", Color("ff9a7a"))


## A ship (or garrison) row: a picture of the ship, its name and what it's
## doing. Click it to select it and fold out its drop-down: a spinning 3D
## model, the highest rank aboard, Open ship, and its orders.
func _force_row(a: Dictionary, foldable: bool, overview := false) -> void:
	var is_ship: bool = a.get("ship", "") != ""
	var open: bool = a == selected_army
	# A panel that grows with its text, so the status line never spills out
	# of the frame; it still clicks like a button.
	var b := _Row.new()
	b.hot = open
	b.pressed.connect(func():
		if overview:
			click_army(a.id)
			focus_on(holo.ship_target(a), 0.9)
			return
		if Game.phase == "campaign" and Game.needs_orders(a):
			selected_army = a
			refresh()
			open_orders(a)
			return
		if not foldable:
			return
		selected_army = {} if a == selected_army else a
		refresh())
	_into.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	if is_ship and _thumbs.holo(a.ship) != null:
		row.add_child(_thumbs.row_pic(a.ship, Vector2(72, 42)))
	else:
		var g := _Glyph.new()
		g.id = SpaceIcons.ship_glyph(a.ship) if is_ship else "troop_bay"
		g.custom_minimum_size = Vector2(64, 36)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
	var txt := VBoxContainer.new()
	txt.add_theme_constant_override("separation", 1)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(txt)
	var nm := UITheme.title(String(a.name), 17, UITheme.AMBER_TEXT if open else UITheme.TEXT)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.add_child(nm)
	var state := _force_state(a, overview)
	if state == "":
		state = "%d clones" % Game.army_size(a)
	var calls: bool = Game.needs_orders(a) or a.get("interdicted", false)
	var sl := UITheme.label(state, 14, UITheme.GOLD if calls else UITheme.MUTED)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.add_child(sl)
	if calls:
		_flashers.append(sl)
	if is_ship and a.has("hull"):
		var hull := UITheme.bar("red" if float(a.hull) < 0.35 * SpaceStats.max_hull(a) else "blue", 5)
		hull.max_value = SpaceStats.max_hull(a)
		hull.value = float(a.hull)
		hull.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt.add_child(hull)
	if open or not foldable:
		_force_dropdown(a)


## One short line on what a ship is up to.
func _force_state(a: Dictionary, overview: bool) -> String:
	if a.get("interdicted", false):
		return "Pulled out of hyperspace"
	if Game.needs_orders(a):
		return "Waiting for orders"
	if Game.awaiting_orders(a):
		return "Waiting at %s" % Game.planets[a.planet].name
	if Game.in_transit(a):
		return "To %s, %s" % [Game.planets[a.path[-1]].name, Game.eta_text(a)]
	if a.get("stance", "") == "scout":
		return "Scouting, intel %d%%" % Game.intel_level(a.planet)
	if Game.battles.has(a.get("planet", "")) or Game.battles.has("deep_%d" % a.id):
		return "In battle"
	if overview:
		return "Over %s" % Game.planets[a.planet].name if Game.planets.has(a.get("planet", "")) else "Deep space"
	return ""


## The drop-down under a selected ship: spinning model, highest rank aboard,
## Open ship, its orders, and the crew list on request.
func _force_dropdown(a: Dictionary) -> void:
	var is_ship: bool = a.get("ship", "") != ""
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(0.0, 0.05, 0.1, 0.45), Color(UITheme.BLUE, 0.6), 0, 9))
	_into.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	# Waiting at a hostile world: the pass / scout / siege choice comes first.
	var orders_first: bool = is_ship and a.faction == Game.REPUBLIC and Game.awaiting_orders(a)
	if orders_first:
		var urgent := VBoxContainer.new()
		urgent.add_theme_constant_override("separation", 6)
		col.add_child(urgent)
		_ship_controls(a, urgent)
	if is_ship:
		var view := ShipThumbs.spinning(a, Vector2i(236, 112))      # (any wider and the pane grows when a ship is picked)
		view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(view)
	var top := _highest_rank(a)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 8)
	col.add_child(hr)
	var hk := UITheme.label("Highest rank", 14, UITheme.MUTED)
	hk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(hk)
	if top.is_empty():
		hr.add_child(UITheme.label("Crew: none", 14, UITheme.MUTED))
	else:
		var r := Game.rank_info(String(top.get("rank", "private")))
		if Ranks.icon(String(top.get("rank", "private"))) != null:
			hr.add_child(Ranks.badge(String(top.get("rank", "private")), 20))
		hr.add_child(UITheme.label(String(r.n), 14, Color(r.c)))
		var nm := String(top.get("name", "?"))
		if top.get("hero", false):
			nm = "You"
		var who := UITheme.label(nm, 14, UITheme.TEXT)
		who.clip_text = true
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(who)
	if is_ship and a.faction == Game.REPUBLIC:
		# Open ship: a drawn ship icon.
		var ob := Button.new()
		ob.focus_mode = Control.FOCUS_NONE
		ob.custom_minimum_size = Vector2(0, 38)
		ob.pressed.connect(func(): ship_requested.emit(a.id))
		ob.set_meta("help", "Repairs, crew, fighters, fittings")
		col.add_child(ob)
		var orow := HBoxContainer.new()
		orow.alignment = BoxContainer.ALIGNMENT_CENTER
		orow.add_theme_constant_override("separation", 8)
		orow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.fill(orow)
		ob.add_child(orow)
		var og := _Glyph.new()
		og.id = "ship_open"
		og.boxed = false
		og.col = UITheme.LINE
		og.custom_minimum_size = Vector2(30, 22)
		og.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		orow.add_child(og)
		var ol := UITheme.label("Open ship", 16, UITheme.TEXT)
		ol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		orow.add_child(ol)
	if Game.in_transit(a) and selected_planet != "":
		col.add_child(UITheme.label("To %s, %s" % [Game.planets[a.path[-1]].name, Game.eta_text(a)], 13, UITheme.GOLD))
	if is_ship and a.faction == Game.REPUBLIC and not orders_first:
		var orders := VBoxContainer.new()
		orders.add_theme_constant_override("separation", 6)
		col.add_child(orders)
		_ship_controls(a, orders)
	# The full crew list folds out on request.
	var n := Game.army_size(a)
	var cb := Button.new()
	cb.flat = true
	cb.focus_mode = Control.FOCUS_NONE
	cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	cb.text = ("Crew (%d) ▴" if _crew_open.has(a.id) else "Crew (%d) ▾") % n
	cb.add_theme_font_size_override("font_size", 13)
	cb.add_theme_color_override("font_color", UITheme.BLUE)
	cb.pressed.connect(func():
		if _crew_open.has(a.id):
			_crew_open.erase(a.id)
		else:
			_crew_open[a.id] = true
		refresh())
	col.add_child(cb)
	if _crew_open.has(a.id):
		var info := RichTextLabel.new()
		info.bbcode_enabled = true
		info.fit_content = true
		info.add_theme_font_size_override("normal_font_size", 13)
		info.text = _army_text(a)
		col.add_child(info)


## The highest-ranked clone in a ship or garrison ({} if empty).
func _highest_rank(a: Dictionary) -> Dictionary:
	var best := {}
	var best_o := 999
	for sq in a.get("squads", []):
		for t in sq.troopers:
			var o := Game.rank_order(String(t.get("rank", "private")))
			if o < best_o:
				best_o = o
				best = t
	return best


## A clickable side-panel row that sizes itself to what's in it.
class _Row extends PanelContainer:
	signal pressed
	var hot := false
	var _over := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(0, 48)
		mouse_entered.connect(func():
			_over = true
			Sfx.play("ui_hover")
			_style())
		mouse_exited.connect(func():
			_over = false
			_style())
		_style()

	func _style() -> void:
		var st: StyleBoxFlat
		if hot:
			st = UITheme.hot_box(Color(UITheme.ORANGE, 0.08), 6)
		elif _over:
			st = UITheme.hover_box(6)
		else:
			st = UITheme.btn_box(6)
			st.bg_color = Color(UITheme.BLUE_DEEP, 0.4)
			st.set_border_width_all(1)
		st.content_margin_top = 5
		st.content_margin_bottom = 6
		add_theme_stylebox_override("panel", st)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			Sfx.play("ui_click")
			pressed.emit()


## Intel on a world as a bar with marks at 25 / 50 / 75 / 100.
class _IntelBar extends Control:
	var value := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 10)
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_meta("help", "Intel. 25%: ground forces. 50%: warships. 75%: commander. 100%: weak spots (+15% damage in space).")

	func _draw() -> void:
		var r := Rect2(Vector2(0, 2), Vector2(size.x, 6))
		draw_rect(r, Color(0.02, 0.05, 0.1, 0.9))
		draw_rect(Rect2(r.position, Vector2(r.size.x * value / 100.0, r.size.y)), Color("7fd4ff"))
		for k in [25, 50, 75]:
			var x: float = r.size.x * k / 100.0
			draw_line(Vector2(x, 0), Vector2(x, 10), Color(UITheme.LINE, 0.9), 1.0)
		draw_rect(r, Color(UITheme.LINE, 0.7), false, 1.0)


## A SpaceIcons glyph in a little box (ship pictures before they're rendered).
class _Glyph extends Control:
	var id := "frigate"
	var boxed := true
	var col := Color(UITheme.LINE, 1.0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if boxed:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.1, 0.8))
		var s := minf(size.x, size.y)
		SpaceIcons.draw(self, id, Rect2(Vector2((size.x - s) * 0.5, 0), Vector2(s, s)), col, 1.6)


## The core-world counter in the war strip.
func _update_core_badge() -> void:
	if _core_count:
		_core_count.text = str(Game.core_left())


## Your team radios in. Only while you're zoomed in on the map; otherwise it
## waits a little, and the plain message shows as a toast meanwhile.
func _on_radio(kind: String, info: Dictionary) -> void:
	var who := String(info.get("who", ""))   # a story clone speaking for himself
	if who == "" or Cast.gone(who):
		who = Transmissions.speaker(kind, Cast.gone)
	var text := Transmissions.line(kind, who, info) if who != "" else String(info.get("text", ""))
	# Answers to your own orders play even zoomed out.
	var force := kind == "wait" or kind == "intel_bought"
	_transmit.push(who, text, String(info.get("pid", "")), force, false, String(info.get("chan", "")), kind)
	if not force and not _zoomed_in():
		toast(String(info.get("text", text)))
	# Droids on their way to one of your worlds: their march comes in.
	if kind in ["launch", "counter"]:
		var there := String(info.get("target", info.get("planet", "")))
		if Game.planets.values().any(func(p): return String(p.name) == there and p.owner == Game.REPUBLIC):
			Sfx.attack_music()


## One of yours wants you at the holotable: over the comm, after whoever is
## talking and before anybody who is waiting.
func call_you(who: String, text: String) -> void:
	_transmit.push(who if not Game.cast_dead(who) else "minks" if not Game.cast_dead("minks") else "", text, "", true, true)


## Is one of the team on the comm right now? (mid_line: only while the words
## are still coming, not while they stand there to be read.)
func on_the_comm(mid_line := false) -> bool:
	return not _transmit.current().is_empty() and (not mid_line or _transmit.talking())


## Back from being away: the team catches you up over the radio.
## These wait until the map is on screen, however long that takes.
func play_catch_up() -> int:
	var lines := Transmissions.catch_up(Game.take_missed_radio(), Cast.gone)
	for l in lines:
		_transmit.push(l[0], l[1], l[2], true, true)
	return lines.size()


## The holotable is on screen with nothing covering it.
func _on_screen() -> bool:
	if not visible or _intro_playing or _layer == null or not _layer.visible:
		return false
	if _orders and _orders.visible:
		return false
	return not (covered.is_valid() and covered.call())


## Close enough to the map for the team to talk (only when zoomed in).
## On foot in the room you hear them too.
func _zoomed_in() -> bool:
	return _on_screen() and not mustering and (walking or _moving_view or _distance <= ZOOM_TALK)


## An enemy world's forces: only what you've found out.
## Ground troops at 25% intel, warships at 50%, their commander at 75% and
## weak spots at 100%. Scout it with a small ship or buy intel from Bothans.
func _enemy_forces(pid: String, theirs: Array) -> void:
	var p: Dictionary = Game.planets[pid]
	var known := Game.intel_level(pid)
	_section("Enemy forces")
	var ib := HBoxContainer.new()
	ib.add_theme_constant_override("separation", 8)
	_army_list.add_child(ib)
	ib.add_child(UITheme.label("Intel %d%%" % known, 12, Color("7fd4ff")))
	var bar := _IntelBar.new()
	bar.value = known
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ib.add_child(bar)
	var col: Color = Game.FACTION_COLOR[p.owner].lightened(0.3)
	var what := "guards" if p.owner == Game.HUTT else "droids"
	var ground := theirs.filter(func(a): return a.get("ship", "") == "" and not Game.in_transit(a))
	if Mission.LANDS.has(pid):
		var land := UITheme.label("◆ " + String(Mission.LANDS[pid][0]), 14, UITheme.MUTED)
		land.set_meta("help", String(Mission.LANDS[pid][1]))
		land.mouse_filter = Control.MOUSE_FILTER_PASS
		_army_list.add_child(land)
	if Game.knows_ground(pid):
		if ground.is_empty():
			_army_list.add_child(UITheme.label("◆ No ground forces", 14, UITheme.MUTED))
		for a in ground:
			_army_list.add_child(UITheme.label("◆ %s  ·  %d %s" % [a.name, Game.army_size(a), what], 15, col))
		# A mission for several detachments: say so before you fly there with one.
		var op := Operation.offer(pid)
		if op != "":
			var ol := UITheme.label("◆ " + String(Operation.OPS[op].panel), 14, col)
			ol.set_meta("help", String(Operation.OPS[op].help))
			ol.mouse_filter = Control.MOUSE_FILTER_PASS
			_army_list.add_child(ol)
	else:
		_army_list.add_child(_unknown_line("Ground forces", 25))
	if Game.knows_ships(pid):
		var ships := {}
		for e in Game.enemy_ships_at(pid):
			var nm: String = Game.space.stats(e.kind).name
			ships[nm] = ships.get(nm, 0) + 1
		if ships.is_empty():
			_army_list.add_child(UITheme.label("◆ Warships in orbit: none", 14, UITheme.MUTED))
		for k in ships:
			_army_list.add_child(UITheme.label("◆ %d× %s" % [ships[k], k], 15, col))
		# How well the world is defended, and why.
		var tier := Game.defence_tier(pid)
		if tier != "" and p.owner == Game.CIS:
			var ti: Dictionary = DefenceTiers.info(tier)
			var tl := UITheme.label("▲ %s, a fight of %s" % [ti.name, ti.length], 14, ti.col)
			tl.set_meta("help", "%s\n%s" % [ti.about, Game.tier_reason(pid)])
			tl.mouse_filter = Control.MOUSE_FILTER_PASS
			_army_list.add_child(tl)
			var why := Game.tier_reason(pid)
			if why != "":
				_army_list.add_child(UITheme.label(why, 11, UITheme.MUTED, true))
			# What they have built in orbit.
			var orb := Orbitals.describe(Game.orbitals(pid), {})
			var ol := UITheme.label("⬢ In orbit: %s" % orb if orb != "" else "⬢ No orbital defences", 13, col if orb != "" else UITheme.MUTED, true)
			ol.set_meta("help", "Mines: front line. Satellites: anti-fighter. Gun platforms: ring around the orbit zone. Fire-control relay: boosts all of them. Ion cannon: disables your biggest ship for 1 minute, every 4 minutes (counter: Ion-hardened circuits). Destroyed defences stay down until rebuilt.")
			ol.mouse_filter = Control.MOUSE_FILTER_PASS
			_army_list.add_child(ol)
	else:
		_army_list.add_child(_unknown_line("Warships", 50))
		if p.owner == Game.CIS:
			_army_list.add_child(_unknown_line("Defence level", 50))
	if known >= 75:
		var boss := ""
		for a in theirs:
			for sq in a.get("squads", []):
				for t in sq.troopers:
					if t.get("boss", false):
						boss = t.name
		_army_list.add_child(UITheme.label("★ Commander: %s" % (boss if boss != "" else "no general"), 14, UITheme.GOLD))
	else:
		_army_list.add_child(_unknown_line("Commander", 75))
	var tag: bool = Brig.tagged().has(pid)
	if known >= 75 or tag:
		# The admiral on a heavy world's flagship, and what they're known for.
		var adm: Dictionary = Game.admiral_at(pid)
		if not adm.is_empty():
			var tr: Dictionary = Admirals.TRAITS[adm.trait]
			var al := UITheme.label("★ Fleet: %s" % adm.name, 14, UITheme.GOLD)
			al.set_meta("help", "%s (%s). %s: %s" % [adm.name, adm.who, tr.name, tr.about])
			al.mouse_filter = Control.MOUSE_FILTER_PASS
			_army_list.add_child(al)
			_army_list.add_child(UITheme.label("%s  ·  %s: %s" % [adm.who, tr.name, tr.about], 11, UITheme.MUTED, true))
			var gr: Dictionary = Game.admiral_grudge.get(adm.id, {})
			if not gr.is_empty():
				var cn: Dictionary = Admirals.COUNTERS.get(gr.get("how", "guns"), Admirals.COUNTERS.guns)
				_army_list.add_child(UITheme.label("Fought before: %s. %s: %s" % [gr.get("at", "?"), cn.name, cn.about], 11, UITheme.ACCENT, true))
			if tag:
				_army_list.add_child(UITheme.label("Tracking tag", 11, UITheme.LINE))
	if known >= 100:
		_army_list.add_child(UITheme.label("✦ Weak spots: +15% damage in space", 14, Color("6fd18b")))
	if known < 100 and Game.phase == "campaign":
		var cost := Game.intel_cost(pid)
		var buy := UITheme.button("Buy intel, %d credits (+%d%%)" % [cost, Game.INTEL_STEP], func():
			toast(Game.deal(func(): return Game.buy_intel(pid)))
			refresh())
		buy.disabled = Game.credits[Game.REPUBLIC] < cost
		buy.set_meta("help", "Bothan spies: +%d%% intel now. Or: scout with a small ship." % Game.INTEL_STEP)
		_army_list.add_child(buy)


func _unknown_line(what: String, at: int) -> Label:
	var l := UITheme.label("◇ %s: unknown  ·  %d%% intel" % [what, at], 14, UITheme.MUTED)
	l.set_meta("help", "Unknown. Needs: %d%% intel. Scout with a small ship or buy intel." % at)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


## A space station: who's docked and what's for sale.
func _station_panel(pid: String) -> void:
	var big: bool = Game.big_docks(pid)
	_panel_body.text = "[color=#7fd4ff]%s[/color]  ·  %s\n[color=#8796ab]%s[/color]" % [
		"Large trade outpost" if big else "Space station", Game.planets[pid].get("region", ""),
		"Docking: all ships. Hull repairs: credits. Trade: small ships." if big else "Docking: small ships only. Trade, hull repairs."]
	_station_repairs(pid, big)
	var ship := Game.docked_ship(pid)
	if ship.is_empty():
		_army_list.add_child(UITheme.label("Docked: none", 14, UITheme.MUTED, true))
		return
	_army_list.add_child(UITheme.label("Docked: %s.  Standing: %s" % [ship.name, Game.standing_name()], 15, UITheme.GOLD))
	# Bounty board: clear a nearby world, earn credits and the traders' trust.
	var bounty := Game.bounty_at(pid)
	if not bounty.is_empty():
		var tgt: String = Game.planets[bounty.target].name
		if bounty.taken:
			_army_list.add_child(UITheme.label("Bounty: clear %s. Reward: %d credits" % [tgt, bounty.reward], 14, UITheme.ORANGE, true))
		else:
			var bb := UITheme.button("Take bounty: %s · %d" % [tgt, bounty.reward], func():
				toast(Game.take_bounty(pid))
				refresh())
			bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_army_list.add_child(bb)
			_army_list.add_child(UITheme.label("Target: %s. Reward: credits, standing." % tgt, 12, UITheme.MUTED, true))
	for it in Galaxy.SHOP:
		var need := int(it.get("standing", 0))
		var locked := Game.standing < need
		var b := UITheme.button(("🔒 %s  ·  %s" % [it.name, Game.STANDING_NAMES[need]]) if locked else "%s  ·  %d" % [it.name, it.cost], func():
			toast(Game.deal(func(): return Game.buy(pid, it.id)))
			refresh())
		b.disabled = locked or Game.credits[Game.REPUBLIC] < it.cost
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_army_list.add_child(b)
		_army_list.add_child(UITheme.label(it.about, 12, UITheme.MUTED, true))
	_station_modules(pid)


## Plans on the trader's shelves: each set opens a better ship fitting for
## every ship. The dark markets have the illegal ones too.
func _station_modules(pid: String) -> void:
	var dark: bool = pid in Galaxy.DARK_MARKETS
	var stock: Array = Game.lab.station_stock(pid)
	_army_list.add_child(UITheme.label("Ship plans (dark market)" if dark else "Ship plans, today", 16, UITheme.BLUE))
	if stock.is_empty():
		_army_list.add_child(UITheme.label("Nothing new today", 12, UITheme.MUTED, true))
	for it in stock:
		var m: Dictionary = Galaxy.MODULES[it.plans]
		var b := UITheme.button("%s  ·  %d" % [m.name, int(it.price)], func():
			toast(Game.lab.buy_from_station(pid, it))
			refresh())
		b.disabled = Game.credits[Game.REPUBLIC] < int(it.price)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.set_meta("help", "Plans unlock the fitting for all your ships. Research: not needed.")
		_army_list.add_child(b)
		_army_list.add_child(UITheme.label("%s. %s" % [Galaxy.SLOT_NAMES[m.slot], m.about], 12, UITheme.MUTED, true))
	_army_list.add_child(UITheme.label("Stock changes daily", 11, UITheme.MUTED, true))


## The yard at an outpost: paid repairs for any ship of yours docked here
## (at small outposts too).
func _station_repairs(pid: String, big: bool) -> void:
	var here: Array = Game.armies_at(pid, Game.REPUBLIC).filter(func(a): return a.has("ship"))
	if big:
		_army_list.add_child(UITheme.label("Shipyard", 16, UITheme.BLUE))
	var any := false
	for a in here:
		if a.has("repair"):
			any = true
			_army_list.add_child(UITheme.label("In the yard: %s%s. Ready in %s." % [a.name, " (rush job)" if a.repair.get("rush", false) else "", GS.duration_text(maxf(0.0, float(a.repair.until) - GS._now()))], 14, UITheme.GOLD, true))
		elif Game.hull_missing(a) >= 0.005:
			any = true
			var q: Dictionary = Game.repair_quote(a)
			var b := UITheme.button("Repair %s  ·  %d credits" % [a.name, int(q.cost)], func():
				toast(Game.deal(func(): return Game.buy_repair(a)))
				refresh())
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.disabled = Game.credits[Game.REPUBLIC] < int(q.cost)
			b.set_meta("help", "Full hull repair. Ship stays docked. Free at your own Republic Docks and Ship Factories.")
			_army_list.add_child(b)
			_army_list.add_child(UITheme.label("Hull: %d%%  ·  Time: %s  ·  Stays docked%s" % [int(round(100.0 * (1.0 - Game.hull_missing(a)))), GS.duration_text(float(q.seconds)),
				"  ·  Discount: %d%% (standing)" % int(Game.standing * Game.REPAIR_STANDING * 100.0) if Game.standing > 0 else ""], 12, UITheme.MUTED, true))
			# A rush job: every crew in the yard on her.
			var qr: Dictionary = Game.repair_quote(a, true)
			var rb := UITheme.button("Rush job  ·  %d credits  ·  %s" % [int(qr.cost), GS.duration_text(float(qr.seconds))], func():
				toast(Game.deal(func(): return Game.buy_repair(a, true)))
				refresh())
			rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			rb.disabled = Game.credits[Game.REPUBLIC] < int(qr.cost)
			rb.set_meta("help", "Price: x2. Time: half.")
			_army_list.add_child(rb)
	if big and not any:
		_army_list.add_child(UITheme.label("Damaged ships docked: none", 12, UITheme.MUTED, true))


## Orders for one of your ships: what to do at a hostile world, fleets, cloak.
func _ship_controls(a: Dictionary, into: Container) -> void:
	var hull := ""
	if a.has("hull"):
		hull = "  ·  Hull %d%%" % int(100.0 * a.hull / SpaceStats.max_hull(a))
	into.add_child(UITheme.label("Reputation: %s%s" % [Game.ship_rep_name(a), hull], 13, UITheme.MUTED))
	var fix: String = Game.repair_line(a)
	if fix != "":
		into.add_child(UITheme.label("⚒ " + fix, 12, UITheme.GOLD if a.has("repair") or Game.has_dry_dock(a.planet) else UITheme.MUTED, true))
	if a.has("fleet"):
		into.add_child(UITheme.label("In %s (%d ships)" % [Game.fleet_name(a), Game.fleet_members(a).size()], 13, UITheme.GOLD))
	if a.get("interdicted", false):
		into.add_child(UITheme.label("⚠ Pulled out of hyperspace: pirates", 14, UITheme.ACCENT, true))
	if a.has("recall"):
		var left := maxf(0.0, float(a.recall.at) - GS._now())
		into.add_child(UITheme.label("Regrouping. Jump to %s in %s. Still in the battle." % [Game.planets[a.recall.to].name, GS.duration_text(left)], 14, UITheme.GOLD, true))
		var stay := UITheme.button("Stay and fight", func():
			Game.cancel_move(a)
			refresh())
		stay.set_meta("help", "Cancel the jump. Ship stays in the battle.")
		into.add_child(stay)
	if Game.awaiting_orders(a):
		# The choice itself is in the big orders menu.
		var waiting: bool = a.get("waiting", false)
		into.add_child(UITheme.label("Holding at %s" % Game.planets[a.planet].name if waiting
			else "Arriving at %s. Orders?" % Game.planets[a.planet].name, 14, UITheme.BLUE if waiting else UITheme.ORANGE, true))
		var go := UITheme.call_to(UITheme.button("Give orders", func(): open_orders(a)))
		go.set_meta("help", "Pass through or return, scout, siege, wait")
		into.add_child(go)
	elif not Game.in_transit(a) and not Game.battles.has(a.get("planet", "")) and not Muster.relief_row(a).is_empty():
		# (A world of your own never asks for orders: men of yours can be down
		# there all the same, with the droids that were left.)
		var f := Muster.relief_row(a)
		into.add_child(UITheme.label(String(f.title), 14, UITheme.ORANGE, true))
		var land := UITheme.call_to(UITheme.button("Relieve" if Beside.here(a) != "" else ("Land" if f.has("ember") or f.has("discs") else "Assist"), func(): relief_requested.emit(int(a.id))))
		land.set_meta("help", "A detachment lands. Pick it at the gunship.")
		into.add_child(land)
	elif Emberwake.step() == "kuat" and Emberwake.warships().any(func(w): return is_same(w, a)):
		# Hunker's Venator is somewhere among these: you say when.
		into.add_child(UITheme.label("Emberwake: " + ("holding at Kuat" if Emberwake.state().get("seen", false) else "somewhere in the queue"), 14, UITheme.ORANGE, true))
		var seek := UITheme.call_to(UITheme.button("Attack" if Emberwake.state().get("seen", false) else "Search the yards", search_yards))
		seek.set_meta("help", "Every warship of yours at Kuat fights. Then a boarding party.")
		into.add_child(seek)
	match a.get("stance", ""):
		"scout":
			into.add_child(UITheme.label("🔭 Scouting %s: intel %d%%" % [Game.planets[a.planet].name, Game.intel_level(a.planet)], 14, UITheme.GOLD, true))
			into.add_child(UITheme.button("Stop scouting", func():
				a.stance = ""
				refresh()))
		"siege":
			if not Game.battles.has(a.planet):
				into.add_child(UITheme.label("⚔ Besieging %s" % Game.planets[a.planet].name, 14, UITheme.GOLD))
				var other := UITheme.button("New orders", func():
					a.stance = ""
					refresh()
					open_orders(a))
				other.set_meta("help", "Siege stops unless you pick it again")
				into.add_child(other)
	if Game.ship_has(a, "ghost"):
		var cloak_ok := float(a.get("cloak_ready", 0.0)) <= GS._now()
		var cb := UITheme.button("Ghost cloak (1 hour)" if not Game.cloaked(a) else "Cloaked: %s left" % GS.duration_text(float(a.cloak_until) - GS._now()), func():
			a.cloak_until = GS._now() + 3600.0
			a.cloak_ready = GS._now() + 86400.0
			toast("%s cloaked for 1 hour" % a.name)
			refresh())
		cb.disabled = not cloak_ok or Game.cloaked(a)
		into.add_child(cb)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	into.add_child(row2)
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
	if row2.get_child_count() == 0:
		row2.queue_free()


func _army_text(a: Dictionary) -> String:
	var lines := []
	for s in a.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short]
			var role := " [color=#8796ab](%s)[/color]" % Classes.trade(t) if t.get("role", "") != "" else (" [color=#8796ab](unassigned)[/color]" if RankRules.unassigned(t) else "")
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
