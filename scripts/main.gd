extends Node

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## Runs the show: title -> opening story -> tutorial fight -> journey to Anaxes
## -> the campaign at the holotable, with battles and story scenes along the way.

const INTRO := "res://story/intro.txt"
const TUTORIAL_END := "res://story/tutorial_end.txt"
const ARRIVAL := "res://story/arrival.txt"
const VICTORY := "res://story/victory.txt"
const DEFEAT := "res://story/defeat.txt"
# The opening (Prologue in scripts/prologue.gd), the chip story: the rescue,
# High Command's call and the Bastion's loss.
const OPENING := "res://story/chip/opening.txt"
const SABOTAGE := "res://story/chip/sabotage.txt"
# Anaxes: the call, the supply shuttle, the retaliation, Anaxes free.
const OUTPOST_END := "res://story/chip/outpost_end.txt"
const COMMS := "res://story/chip/comms.txt"
const RUNNER := "res://story/chip/runner.txt"
const NOTICED := "res://story/chip/noticed.txt"
const ANAXES_FREE := "res://story/chip/anaxes_free.txt"

var room: Node3D
var vn: Control
var loader: LaatLoader      ## the gunship ride before a ground battle
var cinematic: Cinematic    ## the cutscene a space battle opens with
var title_card: ChapterCard ## "Chapter 3" and its name, or the line a side story opens on
var muster: MusterPanel     ## the squad pick at the gunship, for a mission that waits there (Muster)
var battle: Control
var planet_view: Control
var army_screen: Control
var _pick_waits := false           # the pick at the gunship waits behind the detachment screen
var space_view: Node
var ship_view: Control
var armoury: Control
var research: Control
var logistics: Control
var channels: RegimentOffice # the other regiments' commanders
var high_command: HighCommandView
var office: HolonetOffice   # Chime's holonet office (worlds, Senate, requisitions)
var dialogue: DialoguePanel
var story_view: CrewRecords       ## the crew records
var difficulty_view: Control
var dev_menu: DevMenu
var help_library: HelpLibrary
var _help: PanelContainer
var _help_text: RichTextLabel
var hail: Control
var brig: Control
var calls: Control           # Hunker's call
var threats: ThreatCall      # a droid admiral's threat before a space battle
var prizes: Control          # ships adrift: board, dice or strip
var report: BattleReport      # the short report after a fight
var promotion: PromotionView  # and whoever moved up a rank in it
var thanks: ThanksScreen      # the end of the story as far as it is written
var reveal: UnlockReveal      # something you found, turning in the middle of the screen (Finds)
var plan: OpPlan              # who does which job in a mission with several detachments
var _prize_fresh := false    # a ship was left adrift while you watched the space battle
var _alert: PanelContainer
var _landing_pick: OptionButton
var system_menu: SystemMenu   # save, load, exit
var credits_view: CreditsView # who made what, from the title screen
var _ui: Control
var _title: TitleScreen
var _title_note: Label
var _prompt: PanelContainer
var _prompt_text: Label      # the mission's name
var _prompt_place: Label
var _prompt_facts: VBoxContainer
var _prompt_plan: Button     # back to the plan, where there is one
var _prompt_go: Button       # to the hangar, or straight to the fight (Muster.lands)
var _prompt_later: Button    # "Not yet", on a landing's call you read again
var _file_dialog: FileDialog
var _battle_queue: Array = []
var _after_vn := Callable()
var _no_tracker: Control   # "Play without a tracker?" on the title screen
var vet_pick: VetPick       # which two come along to Christophsis
var vet_run: VetRun         # ... and the way there and back while it plays
var fly := FlightHub.new()  # your own fighter: its pages, and the flight that is on
var soi_run: SoiRun         # Corporal Soi's story on Mygeeto, while it plays
var cold_pick: ColdPick     # who comes down to Umbara
var cold_run: ColdRun       # ... and the hunt for General Renn while it plays
var ridge_run: RidgeRun     # ... and what Lt. Rook tells you about Mimban
var _warm: RoomWarm        # the note while the ship is got ready


func _ready() -> void:
	UITheme.watch(get_tree())
	PlanetGlobe.warm(self)
	Picture.soften(self)
	Picture.apply(get_tree())
	# Kenney sci-fi pointer (CC0, kenney.nl).
	if ResourceLoader.exists(UITheme.KENNEY + "cursor.png"):
		Input.set_custom_mouse_cursor(load(UITheme.KENNEY + "cursor.png"))
	room = preload("res://scripts/command_room.gd").new()
	room.visible = false
	add_child(room)
	room.army_requested.connect(_open_army)
	# A clone in the war room's bunk room: his record in the Armoury.
	room.trooper_requested.connect(func(uid: int): armoury.open_trooper(uid))
	Game.contact.connect(_on_contact)
	Game.space_battle.connect(_on_space_battle)
	Game.encounter.connect(_on_encounter)
	Game.arrived_hostile.connect(_on_arrived_hostile)
	room.space_requested.connect(_open_space)
	room.defence_requested.connect(_open_defence)
	room.ship_requested.connect(_open_ship)
	room.import_requested.connect(_open_import)
	room.planet_requested.connect(_open_planet)
	room.patrol_requested.connect(_open_planet.bind("patrol"))
	room.build_requested.connect(_open_planet)
	room.relief_requested.connect(_call_relief)
	# Transmissions wait while a full-screen panel covers the map.
	room.covered = func() -> bool:
		for c in [army_screen, armoury, research, logistics, office, channels, high_command, story_view, dialogue, ship_view, planet_view, hail, help_library, battle, dev_menu, system_menu, brig, calls, prizes, report, promotion, reveal, thanks, plan, muster, vet_pick, cold_pick, _warm]:
			if c != null and is_instance_valid(c) and c.visible:
				return true
		return _story_run() != null or fly.covers() or title_card != null and title_card.covers()

	room.away = func() -> bool:
		return (_title != null and _title.visible) or (vn != null and vn.visible) or (loader != null and loader.visible) \
			or (cinematic != null and cinematic.visible) or (title_card != null and title_card.covers()) or _story_run() != null or fly.covers()

	# On foot in the war room, the walker lets go of the mouse for these too.
	room.needs_cursor = func() -> bool:
		return (_prompt != null and _prompt.visible) or (_alert != null and _alert.visible) or (_no_tracker != null and _no_tracker.visible) \
			or (_title != null and _title.visible) or (vn != null and vn.visible) or (difficulty_view != null and difficulty_view.visible) \
			or (loader != null and loader.visible) or (cinematic != null and cinematic.visible) or (muster != null and muster.visible) \
			or (vet_pick != null and vet_pick.visible) or (cold_pick != null and cold_pick.visible) or fly.pages()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = Control.new()
	UITheme.fill(_ui)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UITheme.build()
	Sfx.wire_buttons(_ui)
	get_tree().node_added.connect(Sfx.any_button)
	layer.add_child(_ui)

	var battle_view := BattleView.new()
	battle_view.hide()
	add_child(battle_view)
	battle = preload("res://scripts/battle/battle.gd").new()
	battle.view = battle_view
	battle.hide()
	battle.finished.connect(_on_battle_finished)
	battle.test_finished.connect(_on_test_finished)
	_ui.add_child(battle)

	planet_view = preload("res://scripts/planet_view.gd").new()
	planet_view.hide()
	planet_view.closed.connect(_close_planet)
	planet_view.import_requested.connect(_open_import)
	_ui.add_child(planet_view)

	space_view = preload("res://scripts/space/space_view.gd").new()
	space_view.closed.connect(_close_space)
	# Hunker's "go and see the crew": back in the war room, on your feet.
	space_view.leave_requested.connect(func():
		space_view.close()
		room.leave_table())
	add_child(space_view)

	ship_view = preload("res://scripts/ship_view.gd").new()
	ship_view.hide()
	_ui.add_child(ship_view)

	hail = preload("res://scripts/hail_panel.gd").new()
	hail.hide()
	hail.fight_aboard.connect(_board_fight)
	hail.fight_space.connect(_open_space)
	_ui.add_child(hail)

	army_screen = preload("res://scripts/army_screen.gd").new()
	army_screen.hide()
	_ui.add_child(army_screen)
	army_screen.closed.connect(_teams_done)

	armoury = preload("res://scripts/armoury_view.gd").new()
	armoury.hide()
	_ui.add_child(armoury)
	armoury.ship_requested.connect(_open_ship)
	# Pte Vale's research desk.
	research = preload("res://scripts/research_view.gd").new()
	research.hide()
	_ui.add_child(research)
	room.research_requested.connect(func(): research.open())
	research.talk_requested.connect(func(id): talk_to(id, "research"))
	ship_view.research_requested.connect(func(project: String):
		ship_view.hide()
		research.open(project))
	room.armoury_requested.connect(_open_armoury)
	room.dev_requested.connect(toggle_dev_menu)
	room.help_requested.connect(func():
		if help_library == null:
			help_library = HelpLibrary.new()
			help_library.process_mode = Node.PROCESS_MODE_ALWAYS      # (it opens over a paused fight too)
			help_library.hide()
			help_library.visibility_changed.connect(_scene_waits)
			_ui.add_child(help_library)
			Sfx.screen(help_library)
		help_library.open("Ground battles" if battle.visible else ""))

	logistics = preload("res://scripts/logistics_view.gd").new()
	logistics.hide()
	_ui.add_child(logistics)
	room.logistics_requested.connect(func(): logistics.open())
	# The brig: a captured admiral waits for your decision.
	brig = preload("res://scripts/brig_panel.gd").new()
	brig.hide()
	_ui.add_child(brig)
	room.brig_requested.connect(func(id: String): brig.open(id))
	Game.prisoner_taken.connect(func(id: String):
		# Only pop up over the command room; otherwise he waits in his cell.
		if room.visible and not room.covered.call():
			brig.open(id))
	# Chime's holonet office: all the world reputation and propaganda is his job,
	# not Minks's.
	office = HolonetOffice.new()
	office.hide()
	_ui.add_child(office)
	room.talk_requested.connect(func(pid): office.open_world(pid))
	room.holonet_requested.connect(func(page): office.open(page))
	logistics.holonet_requested.connect(func(pid):
		logistics.hide()
		office.open_world(pid))
	office.focus_requested.connect(func(pid):
		office.close()
		room.fly_to(pid))
	# The regiments' commanders, on the terminal behind Chime.
	channels = RegimentOffice.new()
	channels.hide()
	_ui.add_child(channels)
	room.regiments_requested.connect(func(reg): channels.open(reg))
	channels.focus_requested.connect(func(pid):
		channels.close()
		room.fly_to(pid))
	channels.land_requested.connect(func(id):
		channels.close()
		_call_relief(id))
	channels.hangar_requested.connect(func():
		channels.close()
		Muster.last = "rescue"
		_to_gunship())
	# General Cross and Commodore Tallis, and the orders they have for you.
	high_command = HighCommandView.new()
	high_command.hide()
	_ui.add_child(high_command)
	room.high_command_requested.connect(func(id): high_command.open(id))
	high_command.focus_requested.connect(func(pid):
		high_command.close()
		room.fly_to(pid))
	# Hunker's calls: a decision in a space battle, as a transmission.
	calls = preload("res://scripts/space/call_panel.gd").new()
	calls.hide()
	_ui.add_child(calls)
	room.call_requested.connect(func(): calls.open())
	space_view.call_requested.connect(func(k: String): calls.open(k))
	# A droid admiral's threat on an open channel, before the shooting.
	threats = ThreatCall.new()
	threats.map = space_view
	_ui.add_child(threats)
	# Prizes: crippled ships adrift, as a transmission from Hunker.
	prizes = preload("res://scripts/space/prize_panel.gd").new()
	prizes.hide()
	_ui.add_child(prizes)
	room.prize_requested.connect(func(): prizes.open())
	prizes.board_requested.connect(_board_prize)
	prizes.settled.connect(func(card): _show_report(card, _more_prizes))
	Game.prize_adrift.connect(func(_pid: String):
		Game.auto_pause("ship adrift, ready to board")
		# Pops up over the command room, or as soon as you leave the space
		# battle you were watching; otherwise the Prizes button waits.
		# On foot, it's part of what Hunker calls you back to the table for.
		if room.visible and not room.covered.call() and not space_view.is_open() and not room.is_walking():
			prizes.open()
		else:
			_prize_fresh = true)
	# The orbit over a landing is lost: a ground fight on screen is broken off.
	Game.relief_lost.connect(func(pid: String):
		if battle != null and battle.visible and battle.planet_id == pid:
			battle.pull_out())
	Game.hunker_call.connect(func(k: String):
		Game.auto_pause("decision needed (Sgt. Hunker)")
		# Pops up if you're watching that battle; otherwise the Hunker
		# button in the top bar (and his radio call) waits for you.
		if space_view.is_open() and space_view.key == k:
			calls.open(k))

	# The short report after a fight (one you weren't watching waits until the
	# hub is free).
	report = BattleReport.new()
	_ui.add_child(report)
	promotion = PromotionView.new()
	_ui.add_child(promotion)
	reveal = UnlockReveal.new()
	_ui.add_child(reveal)
	thanks = ThanksScreen.new()
	_ui.add_child(thanks)
	thanks.closed.connect(func(): _enter_room(false))
	thanks.to_title.connect(func():
		Game.save_game()
		exit_to_title())
	room.item_found.connect(func(id: String):
		Finds.take(id)
		_find_next())
	plan = OpPlan.new()
	_ui.add_child(plan)
	plan.go.connect(_start_op)
	plan.closed.connect(func(): room.muster_view(false))
	plan.alone.connect(func():
		if Operation.offer(plan.pid) == "prison" and Mission.for_world(plan.pid) != "rescue":
			Mission.make(plan.pid, "rescue")   # (one detachment, one prisoner)
		if Muster.waiting() == "ground":
			Game.ground_call.alone = true      # (at the gunship: who goes)
			_open_muster()
			return
		_next_battle_text(plan.pid)
		_prompt.show())
	Game.space_ended.connect(func(k: String):
		if not (space_view.is_open() and space_view.key == k):
			_reports.append(Game.space_results[k].report)
			Game.reports_waiting = _reports.size())

	story_view = CrewRecords.new()
	story_view.hide()
	_ui.add_child(story_view)
	story_view.where_is = room.room_with
	story_view.blocked = func() -> bool: return dialogue.visible or (_help != null and _help.visible)
	room.story_requested.connect(func(page: String): story_view.open(page))
	story_view.go_requested.connect(func(where: String, id: String):
		story_view.close()
		room.go_to_room(where, id))
	story_view.act_requested.connect(func(act: String):
		story_view.close()
		if act == "research":
			research.open()
		else:
			room.do_act(act))
	dialogue = DialoguePanel.new()
	dialogue.before_you = func() -> bool: return room.visible and room.faces_him()
	_ui.add_child(dialogue)
	room.cast_talk_requested.connect(talk_to)
	room.overheard.connect(func(id: String, talk: Dictionary): dialogue.walk_in(id, talk))
	room.hangar_requested.connect(func(): armoury.open("ships"))
	room.medic_talk_requested.connect(func(t: Dictionary):
		var lines: Array = Talks.MEDIC_LINES[randi() % Talks.MEDIC_LINES.size()]
		dialogue.say_trooper(t, lines, "medbay"))
	office.talk_requested.connect(func(id): talk_to(id))
	dialogue.office_requested.connect(func(): office.open())
	dialogue.channels_requested.connect(func():
		# (Asked from his office or the crew's records: a fight or the map can
		# come out of this, so nothing may stay open on top of it.)
		office.close()
		story_view.close()
		channels.open())
	dialogue.ship_requested.connect(func(id: int):
		story_view.close()
		_open_ship(id))
	dialogue.planet_requested.connect(func(pid: String):
		story_view.close()
		_open_planet(pid))
	dialogue.book_taken.connect(func(id):
		Sfx.play("ui_confirm")
		room.toast("Handbook received: %s. Next: research table." % Cast.short_of(Handbooks.BOOKS[id].who)))
	dialogue.line_said.connect(room.crew_says)
	room.speaking = dialogue.speaking
	room.text_box = dialogue.covers
	dialogue.tremor.connect(room.tremor)
	dialogue.where_is = room.where_is
	dialogue.call_over = room.call_over
	dialogue.shows_round = room.shows_round
	dialogue.tour_requested.connect(room.lead_round)
	story_view.talk_requested.connect(talk_to)
	armoury.talk_requested.connect(func(id): talk_to(id, "hangar" if id == "hunker" else "armoury"))
	dialogue.closed.connect(func():
		if story_view.visible:
			story_view.open()   # refresh bars after a talk
		room.refresh())

	vn = preload("res://scripts/vn/vn_player.gd").new()
	vn.hide()
	vn.finished.connect(_on_vn_finished)
	vn.holocall.connect(_on_holocall)
	vn.film.connect(_on_film)
	vn.menu_wanted.connect(func(): system_menu.open())
	_ui.add_child(vn)

	_build_title()
	_build_prompt()
	# The game menu: save, load, exit. Esc on foot, the title's Load tile.
	vet_pick = VetPick.new()
	_ui.add_child(vet_pick)
	vet_pick.picked.connect(func(a: Dictionary, b: Dictionary): Veteran.take(a, b))
	vet_pick.closed.connect(func(): room.refresh())
	room.chapter_requested.connect(_run_chapter)
	room.soi_answered.connect(answer_soi)
	cold_pick = ColdPick.new()
	_ui.add_child(cold_pick)
	cold_pick.chosen_men.connect(Cold.take)
	cold_pick.closed.connect(func(): room.refresh())
	room.cold_requested.connect(_cold_act)
	system_menu = SystemMenu.new()
	_ui.add_child(system_menu)
	system_menu.visibility_changed.connect(_scene_waits)
	system_menu.load_requested.connect(load_slot)
	system_menu.exit_requested.connect(exit_to_title)
	room.menu_requested.connect(func(): system_menu.open())
	battle.pause_requested.connect(func():
		if not system_menu.visible and not (_alert != null and _alert.visible):
			system_menu.open("main", true, _story_run() if _story_run() != null else battle))
	system_menu.help_requested.connect(func(): room.help_requested.emit())
	system_menu.sync_requested.connect(func(): room.import_requested.emit())
	system_menu.dev_requested.connect(func(): room.dev_requested.emit())
	# The war's clock only runs while the map or a space battle is on screen
	# with nothing over it.
	Game.screen_blocked = _clock_blocked
	Game.fight_blocked = _fight_blocked
	# The crew's lines go in a dialogue box, when the hub is free.
	Game.speak.connect(func(who: String, text: String, title: String):
		var e := [who, text, title]
		if _speak_q.has(e) or (dialogue.visible and dialogue._id == who and dialogue._talk.get("id", "") == "chat"):
			return   # the same line twice (a second click on a locked jump)
		_speak_q.append(e)
		_speak_next())
	# The squad pick at the gunship, when a mission waits there.
	muster = MusterPanel.new()
	_ui.add_child(muster)
	muster.door_from = func() -> Vector2: return room.gunship_door
	muster.closed.connect(func(): room.muster_view(false))
	muster.launched.connect(_muster_go)
	muster.dice.connect(_muster_dice)
	muster.picked.connect(_start_rescue)
	muster.jobs_requested.connect(func():
		Game.ground_call.alone = false
		_open_muster())
	if muster.has_signal("teams_requested"):
		muster.connect("teams_requested", _open_army)
	room.muster_requested.connect(_open_muster)
	room.brief_requested.connect(_ground_brief)
	add_child(fly)
	fly.set_up(self)
	# The gunship ride before a ground battle, over everything else.
	loader = LaatLoader.new()
	loader.hide()
	_ui.add_child(loader)
	# ... and the cutscene a space battle opens with.
	cinematic = Cinematic.new()
	cinematic.hide()
	_ui.add_child(cinematic)
	title_card = ChapterCard.new()
	_ui.add_child(title_card)
	# The opening on Anaxes moves on when nothing covers the hub (Prologue).
	var pt := Timer.new()
	pt.wait_time = 1.0
	pt.autostart = true
	pt.timeout.connect(_prologue_poll)
	pt.timeout.connect(_arrivals_poll)
	pt.timeout.connect(_landing_poll)
	add_child(pt)
	# You hear a screen open and shut, and a call come in and end.
	for c in [planet_view, ship_view, army_screen, armoury, research, logistics, office, channels, high_command, story_view, plan, muster, system_menu, credits_view]:
		Sfx.screen(c)
	for c in [brig, calls, prizes, hail]:
		Sfx.screen(c, "call_in", "call_out")
	Sfx.screen(_prompt)
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.json ; Clone army tracker export"])
	_file_dialog.title = "Pick your clone army tracker export"
	_file_dialog.use_native_dialog = true
	_file_dialog.file_selected.connect(_link_tracker)
	add_child(_file_dialog)
	get_window().files_dropped.connect(func(files: PackedStringArray):
		if files.size() > 0:
			_link_tracker(files[0]))
	# The title's music from the moment the game opens, not only after "Exit to
	# title screen".
	if _title != null and _title.visible:
		Sfx.scene_music("title", "music_menu")


# ================================================================ flow

## Talk to one of the story clones (hub, Armoury, Story menu).
func talk_to(id: String, where := "") -> void:
	if _help:
		_help.hide()
	if Directives.is_officer(id):
		high_command.open(id)       # (they have a screen of their own)
		return
	if Aboard.is_man(id):
		where = String(Comlink.NAMES.get(room.room_with(id), "")).to_lower()
	dialogue.open(id, where)


## New campaign: without a linked tracker, say what that means first, then
## pick a difficulty.
func new_game() -> void:
	if Game.tracker_path == "" or not FileAccess.file_exists(Game.tracker_path):
		_ask_no_tracker()
		return
	_pick_difficulty()


func _pick_difficulty() -> void:
	if _no_tracker:
		_no_tracker.hide()
	if difficulty_view == null:
		difficulty_view = preload("res://scripts/talk/difficulty_view.gd").new()
		difficulty_view.hide()
		_ui.add_child(difficulty_view)
		Sfx.screen(difficulty_view)
		difficulty_view.chosen.connect(func(id):
			Game.difficulty = id
			_start_new_game())
		difficulty_view.cancelled.connect(func(): _title.show())
	_title.hide()
	difficulty_view.open()


func _start_new_game() -> void:
	_title.hide()
	var keep_path := Game.tracker_path
	# Linked to a readable tracker export = a JSON-led campaign: your army is your real clones.
	var json_led := keep_path != "" and FileAccess.file_exists(keep_path)
	Game.new_campaign(json_led)
	Game.tracker_path = keep_path
	Prologue.setup()
	Game.flags.cards = {"v": ChapterCard.COUNT}      # (none shown yet)
	Game.phase = "tutorial"
	Game.queue_save()
	_ready_ship(func(): _chapter(func(): _play_story(OPENING, _after_opening)))


## The first time you go aboard after starting the game, every room is looked
## into once behind the title picture (RoomWarm), so none of them stutters
## when you open its door. After that it goes straight on.
func _ready_ship(then: Callable) -> void:
	if RoomWarm.done or DisplayServer.get_name() == "headless":
		then.call()
		return
	if _warm == null:
		_warm = RoomWarm.new()
		add_child(_warm)
	if not _warm.busy:
		_warm.run(room, then)


## The opening, picked up where it was (a new campaign, or a load before the
## outpost is taken): the story, the Bastion's hangar, the sabotage or the
## outpost fight.
func resume_opening() -> void:
	match Prologue.step():
		"rescue":
			_chapter(func(): _play_story(OPENING, _after_opening))
		"setup":
			_enter_room(true)
		"sabotage":
			_play_sabotage()
		"outpost":
			if bool(Prologue.state().get("won", false)):
				_outpost_is_ours()      # (left during the scene after the fight)
			else:
				_aboard_for_outpost()
		_:
			start_tutorial()


## The outpost is taken: the scene in its yard, the first night on Anaxes, and
## the hub opens on the first mission.
func _outpost_is_ours() -> void:
	_play_story(OUTPOST_END, func():
		Prologue.outpost_won()
		Game.queue_save()
		_play_night())


## The first night on Anaxes: Minks's book of names, and seven of them in
## pencil. Then the hub opens.
func _play_night() -> void:
	if not Pods.night_due():
		_enter_room(true)
		return
	_play_story(Pods.story_path("night"), func():
		Pods.after_story("night")
		Game.queue_save()
		_enter_room(true))


## High Command has spoken: the hub opens aboard the Bastion, and you get set
## up with the crew until you tell Minks to begin.
func _after_opening() -> void:
	Prologue.state().step = "setup"
	Game.queue_save()
	_enter_room(true)


## The Bastion is lost, and the Mixoo-1 comes down on Anaxes: the outpost.
## The first mission leaves from the camp (_camp_go); without the cutscenes the
## hub opens aboard her, the lift is free, and the gunship waits in the hangar.
func _play_sabotage() -> void:
	Prologue.state().due = ""
	_play_story(SABOTAGE, func():
		Prologue.state().step = "outpost"
		Pods.lose()      # (Capt. Uro, Marker, Plasma, Finch, Looker, Crowe and Starrs)
		Game.queue_save()
		_chapter(_camp_go))


## The first mission leaves from the camp itself: the gunship stands on the
## sand by the camp, the rescue team runs aboard, she lifts out of the canyon,
## and the ride and the fight follow as they do out of the hangar. Without the
## cutscenes it is the hub and the pick at the gunship (a lost fight and a save
## from here come back that way too).
func _camp_go() -> void:
	var teams: Array = Muster.teams()
	var party: Array = []
	if not teams.is_empty():
		battle.first_team = String(teams[0].sq.name)
		party = battle.tutorial_party()
	if party.is_empty() or cinematic == null or CineLaat.style() != "full":
		_aboard_for_outpost()
		return
	room.visible = false
	_embark(party, battle.first_team, [], CineWeather.look(CineWeather.look_for("anaxes")).veil, func(): start_tutorial(true), "ground", "canyon")


## Aboard the Mixoo-1 in the canyon, on your feet by the war room's door: the
## gunship waits in the hangar.
func _aboard_for_outpost() -> void:
	_enter_room(false)
	room.walk_from_door()


## The squad pick at the gunship (the hub asks, when a mission waits there).
func _open_muster() -> void:
	if Muster.waiting() == "" or muster.visible or plan.visible:
		return
	room.muster_view(true)
	if Muster.jobs() != "":
		# A landing with several jobs: which detachment does which (OpPlan).
		plan.open(String(Game.ground_call.pid), Muster.jobs(), [], false, true)
		return
	muster.open(Muster.teams(), Muster.where())


## Launch: the detachment runs aboard, the gunship leaves the hangar, and the
## mission that was waiting begins.
func _muster_go(army_id: int, squad_name: String) -> void:
	room.muster_view(false)
	match Muster.waiting():
		"outpost":
			battle.first_team = squad_name
			var party: Array = battle.tutorial_party()
			var look := CineWeather.look_for("anaxes")
			_embark(party, squad_name, [], CineWeather.look(look).veil, func(): start_tutorial(true))
		"prize":
			# The boarding party takes its carbines off the rack and runs
			# aboard the attack shuttle; she crosses to the prize and sets
			# them down in its hangar.
			var job: Dictionary = Muster.prize
			var d: Dictionary = Game.derelict_by_id(int(job.id))
			var men: Array = []
			for sq in Game.army_by_id(army_id).get("squads", []):
				if String(sq.name) == squad_name:
					men = Muster.riders(sq)
			Muster.prize = {}
			_shuttle_out(men, squad_name, d, func(): _board_prize(int(job.id), army_id, squad_name, true))
		"ground":
			var pid := _landing_goes(army_id, squad_name)
			DroidKinds.told(_droids_at(pid))
			_fly_down(battle.drop_party(pid), squad_name, pid, func(): battle.start(pid))
		"relief":
			var ship := int(Muster.relief.army)
			Muster.relief = {}
			_start_relief(ship, army_id, squad_name)


## The pick's "Auto-resolve": the dice, with that detachment.
func _muster_dice(army_id: int, squad_name: String) -> void:
	room.muster_view(false)
	if Muster.waiting() == "ground":
		var pid := _landing_goes(army_id, squad_name)
		DroidKinds.told(_droids_at(pid))
		_auto_fight(pid)


## The landing that waited goes down, with that detachment ("" = whoever was
## picked for its jobs). Returns the world.
func _landing_goes(army_id := -1, squad_name := "") -> String:
	var pid := String(Game.ground_call.pid)
	if squad_name != "":
		Game.landing_choice[pid] = {"army": army_id, "squad": squad_name}
	if army_id >= 0:
		room.alarm.answered("ground:" + pid)
	var ran := bool(Game.ground_call.get("ran", false))
	Game.ground_call = {}
	if ran:
		Game.set_paused(false)      # (the war went on by itself when it was called: it does again, once this is over)
	return pid


## A detachment goes down to `pid` out of the ship's own hangar: it runs aboard
## the gunship, she leaves (_embark), the ride (LaatLoader), and `begin` builds
## the fight behind the white at its end.
func _fly_down(party: Array, team: String, pid: String, begin: Callable) -> void:
	_embark(party, team, [], CineWeather.look(CineWeather.look_for(pid)).veil, func():
		_drop_in(party, String(Game.planets[pid].name), begin, pid, CineLaat.style() == "full"))


## The loading scene: the detachment's commander waves the troopers aboard the
## LAAT and she takes off out of the ship. `party` in the ship's own hangar,
## then `more` shots, then `then` behind the last frame. veil: the colour the
## last shot is lost in (the ride's cloud), or null for black.
func _embark(party: Array, team: String, more: Array, veil, then: Callable, scene := "ground", on_ground := "") -> void:
	if party.is_empty() or cinematic == null or CineLaat.style() != "full":
		then.call()
		return
	Sfx.battle_music(true, scene)
	var seq: Array = [{"shot": "embark", "opts": {"party": party, "outside": "canyon" if room.in_canyon() else "space"}}]
	if on_ground != "":
		# (she stands out of doors: "canyon" is the camp on Anaxes, see CineHangar.field.
		# There Soi was bare-headed in the briefing and puts his helmet on first,
		# through his own eyes: CineHelmet.AT_CAMP.)
		var seals: bool = on_ground == "canyon" and CineHelmet.AT_CAMP and String(party[0].get("name", "")) == "Soi"
		seq = [{"shot": "ground_embark", "opts": {"party": party, "outside": on_ground, "helmet": seals}}]
	seq.append_array(more)
	if veil != null:
		seq[-1]["veil"] = veil
	cinematic.play(seq, team, "%d aboard" % mini(party.size(), CineLaat.SPOTS.size()), then)


## A boarding party's loading scene: the alarm goes, they take their weapons off
## the wall and their leader rushes them aboard the Nu shuttle, then she is seen
## from the side as she flies through space. The fight's files are read behind
## these first two scenes (the crossing stays for as long as that takes), she
## sets them down in the prize's hangar, and `begin` puts the fight on behind the
## last frame of that.
func _shuttle_out(party: Array, team: String, d: Dictionary, begin: Callable) -> void:
	if party.is_empty() or cinematic == null or CineLaat.style() != "full":
		begin.call()
		room.craft_check(true)
		return
	# (The gunship ride's music. The deck fight puts its own on when it begins,
	# so the ride's goes down as they leave the shuttle: `music_sinks`.)
	Sfx.battle_music(true, "ground")
	var look := _prize_look(d)
	var landing := look.duplicate()
	landing["party"] = party
	landing["music_sinks"] = true
	BattleLoads.ahead("prize")
	var reads := func() -> bool:
		BattleLoads.tick()
		return BattleLoads.left() > 0
	var seq: Array = [
		{"shot": "shuttle_embark", "opts": {"party": party, "outside": "canyon" if room.in_canyon() else "space"}, "tick": reads},
		{"shot": "shuttle_transit", "opts": look, "hold": reads, "title": Game.prize_title(d), "sub": "Boarding party inbound"},
		{"shot": "shuttle_land", "opts": landing, "dip": true}]
	cinematic.play(seq, team, "%d aboard" % mini(party.size(), CineShuttle.MOST), func():
		BattleLoads.stop()
		BattleLoads.listen()
		begin.call()
		BattleLoads.drop()
		get_tree().create_timer(LaatLoader.LISTEN).timeout.connect(BattleLoads.learn))
	room.craft_check(true)


## The Nu shuttle leaves with nobody running for her: `men` stand in her bay
## already, you come up her ramp to them and shut the hatch, `pilot_look` takes
## her out of the hangar. No alarm, no battle music. `then` behind black when
## she is gone (or it was skipped).
func _shuttle_leaves(men: Array, pilot_look: String, where: String, then: Callable) -> void:
	if cinematic == null or CineLaat.style() != "full":
		then.call()
		return
	var party: Array = [{"name": "General", "rank": "general", "look": LiveLooks.you(), "hero": true}]
	party.append_array(men)
	cinematic.play([{"shot": "shuttle_embark", "opts": {"party": party, "aboard": true, "alarm": false, "pilot": pilot_look,
		"outside": "canyon" if room.in_canyon() else "space"}}], where, "%d aboard" % party.size(), then)


func continue_game() -> void:
	var newest := Saves.newest()
	if newest.is_empty():
		_title_note.text = "No save yet. Start a new campaign?"
		return
	load_slot(String(newest.slot))


## Load a save slot (title screen, the menu, F9) and pick the game up there.
func load_slot(slot: String) -> void:
	var data = Saves.read(slot)
	var why := GS.save_problem(data)
	if why != "":
		if _title.visible:
			_title_note.text = why
		else:
			room.toast(why)
		return
	_close_all()
	_nothing_waits()
	Game.load_data(data)
	ChapterCard.catch_up()
	_title.hide()
	_resync_tracker()
	_ready_ship(_go_aboard.bind(slot))


## Reports, calls and radio lines that wait for you: none of them is about the
## campaign that comes next.
func _nothing_waits() -> void:
	_speak_q.clear()
	_reports.clear()
	Game.reports_waiting = 0
	_called = ""
	_prize_fresh = false
	Game.take_missed_radio()
	room._transmit.clear()
	room.alarm.forget()


## Pick a loaded campaign up where it was.
func _go_aboard(slot: String) -> void:
	match Game.phase:
		"tutorial":
			resume_opening()
		"travel":
			_travel()
		_ when Veteran.step() == "run":
			_run_chapter()       # (on the way to Christophsis: from the beginning of that part)
		_ when Cold.step() == "run":
			_run_cold()          # (the same on Umbara)
		_ when Ridge.on():
			_run_ridge()         # (and on Rook's ridge)
		_:
			_enter_room(true)
			room.toast(("Loaded: %s. War paused. Space: play." if Game.ground_call.is_empty() else "Loaded: %s. Ground mission: hangar.") % Saves.read_meta(slot).get("name", "save"))


## Everything that can be open over the map closes (before a load or an exit).
func _close_all() -> void:
	if space_view.is_open():
		space_view.close()
	promotion.drop()
	report.drop()
	_pick_waits = false
	for c in [army_screen, armoury, research, logistics, office, channels, high_command, story_view, dialogue, ship_view, planet_view, hail,
			help_library, dev_menu, brig, calls, threats, prizes, reveal, thanks, plan, vet_pick, cold_pick, _alert, _prompt, system_menu, difficulty_view, _no_tracker]:
		if c != null and is_instance_valid(c) and c.visible:
			c.hide()
	if vet_run != null:
		vet_run.stop()
		vet_run = null
	fly.stop()
	if soi_run != null:
		soi_run.stop()
		soi_run = null
	if cold_run != null:
		cold_run.stop()
		cold_run = null
	if ridge_run != null:
		ridge_run.stop()
		ridge_run = null
	battle.drop()
	Operation.live = {}
	if muster != null and muster.visible:
		muster.close()
	Muster.prize = {}
	Muster.relief = {}
	Muster.last = ""
	if vn.visible:
		vn.hide()
		_after_vn = Callable()
	if room != null:
		room.end_holocall()   # (a game loaded in the middle of one: its screens stayed shut)
		room.leave_cards()
		room.muster_view(false)      # (or you couldn't walk any more)
		room.look_at_fighter(false, true)
	if cinematic != null and cinematic.visible:
		cinematic.cancel()
	if title_card.visible:
		title_card.cancel()
	_battle_queue.clear()


## The menu's "Exit to title screen": saved already (last played).
func exit_to_title() -> void:
	_close_all()
	Game.phase = "new"
	Game.hold = false
	Game.ground_call = {}
	_show_title()


## The war's clock waits while anything but the map or a space battle is on
## screen (a story, a ground battle, a conversation, a full-screen panel).
func _clock_blocked() -> bool:
	if _title.visible or vn.visible or battle.visible:
		return true
	if (loader != null and loader.visible) or (cinematic != null and cinematic.visible) or (_warm != null and _warm.busy) or title_card.covers():
		return true
	if (system_menu != null and system_menu.visible) or (_alert != null and _alert.visible) or (_prompt != null and _prompt.visible):
		return true
	if space_view.is_open():
		for c in [calls, prizes, hail, dialogue, dev_menu, threats]:
			if c != null and c.visible:
				return true
		return false
	if room.visible:
		return room.covered.call()
	return true


## Space battles wait for less than the war does: they carry on behind a
## conversation or a screen of the ship (Hunker's "talk to the guys, or check
## out some stuff on the ship").
func _fight_blocked() -> bool:
	if not _clock_blocked():
		return false
	if _title.visible or vn.visible or battle.visible or space_view.is_open():
		return true
	for c in [loader, cinematic, system_menu, _alert, _prompt, calls, prizes, hail, report, promotion, reveal, thanks, plan, muster, dev_menu]:
		if c != null and is_instance_valid(c) and c.visible:
			return true
	if _warm != null and _warm.busy or title_card.covers():
		return true
	for c in [room, army_screen, armoury, research, logistics, office, channels, high_command, story_view, dialogue, ship_view, planet_view, help_library, brig]:
		if c != null and is_instance_valid(c) and c.visible:
			return false
	return true


## whited: the screen is lost in white already (the loading scene ended in it).
func start_tutorial(whited := false) -> void:
	if Prologue.step() == "outpost":
		# The outpost on Anaxes is a drop from the air: the gunship ride first.
		_drop_in(battle.tutorial_party(), "Anaxes", func(): battle.start_tutorial(), "anaxes", whited)
		return
	room.visible = false
	Sfx.battle_music()
	battle.start_tutorial()


## A ground battle opens with the gunship ride down: the screen goes to white
## cloud, the LAAT flies out of it with `party` hanging on in her bay, she sinks
## back into the cloud, and `begin` builds the battle behind the white.
## planet_id picks the weather she flies through (CineWeather).
func _drop_in(party: Array, where: String, begin: Callable, planet_id := "", whited := false) -> void:
	room.visible = false
	# The company's theme fades in over the ride; the battle takes it down once
	# the gunship has set them down (Sfx.mission_music).
	var ride := not party.is_empty() and loader != null
	Sfx.battle_music(ride, "ground", planet_id)
	if not ride:
		begin.call()
		return
	loader.play(party, where, begin, CineWeather.look_for(planet_id), planet_id, whited)


func _travel() -> void:
	Game.start_travel()
	_enter_room(false)
	room.play_travel(func():
		Game.arrive_home()
		_resync_tracker()
		_play_story(ARRIVAL, func(): _enter_room(false)))


func _enter_room(intro: bool) -> void:
	Sfx.music("music_hub")
	room.selected_planet = Game.HOME if Game.phase == "campaign" else ""
	room.selected_army = {}
	room.visible = true
	room.make_camera_current()
	room.refresh()
	if intro:
		room.play_intro()


func _play_story(path: String, then: Callable, stand_in := {}) -> void:
	_after_vn = then
	room.visible = false
	vn.play(path, stand_in)


## Between two scenes of the main story: the card of a chapter you have just
## got to, and then `then`. Without a new chapter, `then` at once.
func _chapter(then: Callable) -> void:
	var n := ChapterCard.take_chapter()
	if n == 0:
		then.call()
		return
	room.visible = false     # (first: it shows the mouse as it goes)
	title_card.chapter(n, then)


## The same before a side story, the first time (ChapterCard.QUOTES).
func _quote(key: String, then: Callable) -> void:
	if not ChapterCard.take_quote(key):
		then.call()
		return
	room.visible = false     # (first: it shows the mouse as it goes)
	title_card.quote(key, then)


## A story's [film ...]: over the story, like the cutscene a battle opens with.
## (Where those are turned off, and in a test without a screen, it is left out.)
func _on_film(seq: Array, then: Callable) -> void:
	if cinematic == null or CineLaat.style() != "full" or DisplayServer.get_name() == "headless":
		then.call()
		return
	cinematic.play(seq, "", "", then)


## A story's [holocall ...]: the command room shows through the story with
## the callers on the holotable; an empty list hangs up.
func _on_holocall(ids: Array) -> void:
	if ids.is_empty():
		room.end_holocall()
		room.visible = false
	else:
		room.show_holocall(ids)


func _on_vn_finished() -> void:
	var next := _after_vn
	_after_vn = Callable()
	if next.is_valid():
		next.call()
	# Every story beat is an autosave, once the scene's results are in.
	_autosave_soon("Story")


func _autosave_soon(why: String) -> void:
	await get_tree().process_frame
	if Game.phase == "campaign" and Game.can_save():
		Saves.autosave(why)


## The clock found your troops face to face with the enemy.
func _on_contact(pids: Array) -> void:
	for pid in pids:
		if not _battle_queue.has(pid):
			_battle_queue.append(pid)
	if not _prompt.visible and not battle.visible and not plan.visible and Operation.live.is_empty():
		_next_battle()


func _next_battle() -> void:
	if Game.game_over != "":
		_battle_queue.clear()
		Game.hold = false
		_play_story(VICTORY if Game.game_over == Game.REPUBLIC else DEFEAT, _show_title)
		return
	# Skip fights that already sorted themselves out.
	while not _battle_queue.is_empty() and not Game.contested_planets().has(_battle_queue[0]):
		_battle_queue.pop_front()
	if _battle_queue.is_empty():
		room.refresh()
		Game.release_hold()
		return
	var pid: String = _battle_queue.pop_front()
	_prompt.set_meta("planet", pid)
	# A mission with several jobs (one detachment can do them all).
	if _op_here(pid) and not _by_gunship(pid):
		plan.open(pid, Operation.offer(pid))
		return
	_next_battle_text(pid)
	_prompt.show()


## Can they fight pid as a mission with several jobs?
func _op_here(pid: String) -> bool:
	return Muster.jobs_at(pid) != ""


## Does this fight start in the hangar? Every landing does: the call at the
## holotable says what is waiting down there, and who goes is picked at the
## gunship.
func _by_gunship(pid: String) -> bool:
	return Muster.lands(pid) and not room.lift_locked()


## "To the hangar": the landing waits at the gunship from now on, and the war
## with it.
func _to_hangar(pid: String) -> void:
	_prompt.hide()
	if Game.ground_call.is_empty():
		Game.ground_call = {"pid": pid, "ran": not Game.is_paused()}
		Game.set_paused(true)
	Muster.last = "ground"
	_to_gunship()


## Down to the gunship, wherever you are: something waits there (Muster).
func _to_gunship() -> void:
	if space_view.is_open():
		space_view.close()
	room.refresh()
	room.to_gunship()


## The landing's call again, from the holotable or the comlink.
func _ground_brief() -> void:
	if Game.ground_call.is_empty() or _prompt.visible or battle.visible:
		return
	var pid := String(Game.ground_call.pid)
	_prompt.set_meta("planet", pid)
	_next_battle_text(pid)
	_prompt.show()


## The landing that waited isn't there any more (the ships were sent away, the
## siege was called off): on to whatever is next.
func _landing_poll() -> void:
	if Game.ground_call.is_empty() or Game.phase != "campaign" or battle.visible:
		return
	var pid := String(Game.ground_call.pid)
	var still: bool = Game.ground_contest(pid)
	# (Nobody left up here who could go, but a garrison down there: its call.)
	if still and (Muster.waiting() != "ground" or Muster.lands(pid) or not Muster.teams().is_empty()):
		return
	_landing_goes()
	_prompt.hide()
	if plan.visible and not plan.test:
		plan.close()
	if muster.visible:
		muster.close()
	if still:
		_battle_queue.push_front(pid)
	_next_battle()


func _next_battle_text(pid: String) -> void:
	var down := _by_gunship(pid)
	_prompt_go.text = "To the hangar" if down else "Fight"
	_prompt_go.icon = UITheme.line_tex("ship" if down else "target")
	_prompt_later.visible = not Game.ground_call.is_empty()
	if down and _op_here(pid) and not bool(Game.ground_call.get("alone", false)):
		_op_text(pid)
		return
	var field := Game.field_squad(pid)
	var rep: int = mini(Game.landing_team(field).size(), Muster.seats(pid, [Mission.for_world(pid)]))
	var foes := 0
	var hutts := false
	DroidKinds.call_up(pid)
	for a in Game.enemies_at(pid):
		foes += Game.army_size(a)
		hutts = hutts or a.faction == Game.HUTT
	foes = TeamSize.droids(foes)      # (as many as one detachment is up against)
	var boss := ""
	for a in Game.enemies_at(pid):
		for sq in a.squads:
			for t in sq.troopers:
				if t.get("boss", false):
					boss = t.name
	var guns := Game.ground_guns(pid)
	var sky: Dictionary = Game.orbit_state(pid)
	_fill_landing(pid)
	# What this fight is about, known before anyone goes down.
	var job: Dictionary = Mission.KINDS[Mission.for_world(pid)]
	var lines: Array = Array(Mission.brief(job, "\n").split("\n"))
	lines.append("Squad size: %d" % rep)
	lines.append("Hostiles: %s%s" % [str(foes) if Game.knows_ground(pid) else "Unknown", " (Hutt enforcers)" if hutts else ""])
	if guns > 0:
		lines.append("Planet guns: %d" % guns)
	for l in TeamStats.care(Game.landing_team(field).slice(0, rep)):
		lines.append("%s: %s" % [l[0], l[1]])
	_prompt_plan.visible = _op_here(pid) and not down
	# Do they know?
	var known := Mission.expected(pid)
	if known != "":
		lines.append("Droids: alerted (%s)" % known)
	elif GS.hostile(Game.planets[pid].owner):
		lines.append("Droids: not alerted")
	# Another regiment standing by (Contacts), night or a storm down there, and
	# who holds the sky: that decides who gets fire support.
	for more in [Contacts.help_text(pid, [Mission.for_world(pid)]), FieldAir.told(pid), String(sky.line)]:
		if more != "":
			lines.append(more)
	if boss != "":
		lines.append("Enemy commander: %s" % boss)
	# What else is down there, and what to know about a kind you haven't met.
	var them := _droids_at(pid)
	var sighted := DroidKinds.sighted(them, Game.knows_ground(pid) and foes == them.size())      # (how many of each only when all of them are in the fight)
	if sighted != "":
		lines.append("Sighted: %s" % sighted)
	if DroidRadio.at(pid):
		lines.append("Long-range radio: 1 droid can call for help")
	var tip := DroidKinds.tip_for(them)
	if tip != "":
		lines.append(tip)
	# (Who goes is picked at the gunship, unless the garrison down there could
	# take it instead.)
	_landing_pick.visible = _landing_pick.visible and (not down or Game.planets[pid].owner == Game.REPUBLIC \
		and Game.armies_at(pid, Game.REPUBLIC).any(func(a): return not a.has("ship") and Game.fit_count(a) > 0))
	# The world's patrol answers first.
	var pat := Game.patrol_of(pid)
	if not pat.is_empty() and not field.is_empty() and field.squad == pat.squad:
		lines.append("First in: %s (patrol)" % pat.squad.name)
	_fill_call(String(job.title), pid, lines)


## The call for a landing with several jobs: what it is about, and how much is
## known. Who does which job is the plan's (OpPlan, at the gunship).
func _op_text(pid: String) -> void:
	var kind := Operation.offer(pid)
	var op: Dictionary = Operation.OPS[kind]
	DroidKinds.call_up(pid)
	var known := Operation.expected(pid)
	var lines := ["Jobs: %s" % ", ".join(op.jobs.map(func(id): return String(Operation.JOBS[id].name))),
		"Detachments: %d" % Operation.teams(pid).size(),
		"Droids: alerted (%s)" % known if known != "" else "Droids: not alerted"]
	for more in [Contacts.help_text(pid, op.jobs.map(func(id): return Operation.JOBS[id].kind)), FieldAir.told(pid), String(Game.orbit_state(pid).line)]:
		if more != "":
			lines.append(more)
	_prompt_plan.visible = false
	_landing_pick.visible = false
	_fill_call(String(op.title), pid, lines)


## The mission's name, its world, and one row for each "Label: value".
func _fill_call(title: String, pid: String, lines: Array) -> void:
	_prompt_text.text = title
	_prompt_place.text = Game.planets[pid].name
	_prompt_facts.add_theme_constant_override("separation", 5 if lines.size() <= 11 else (0 if lines.size() <= 14 else -3))      # (all of it has to fit)
	for c in _prompt_facts.get_children():
		_prompt_facts.remove_child(c)
		c.queue_free()
	for line: String in lines:
		var at := line.find(": ")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_prompt_facts.add_child(row)
		var what := UITheme.label(line.left(at), 16, UITheme.MUTED)
		what.custom_minimum_size.x = 148
		what.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(what)
		var said := line.substr(at + 2)
		var much := UITheme.label(said.left(1).to_upper() + said.substr(1), 16, UITheme.ACCENT if line.begins_with("Droids: alerted") else UITheme.TEXT, true)
		much.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(much)


## Everyone they have on the ground there.
func _droids_at(pid: String) -> Array:
	var them := []
	for a in Game.enemies_at(pid):
		for sq in a.squads:
			them.append_array(sq.troopers)
	return them


## Which detachment goes down in the LAAT: one at a time.
func _fill_landing(pid: String) -> void:
	_landing_pick.clear()
	var field := Game.field_squad(pid)
	for a in Game.armies_at(pid, Game.REPUBLIC):
		for sq in a.squads:
			var fit := 0
			for t in sq.troopers:
				if Works.fit(t):
					fit += 1
			if fit == 0 or Brig.guards(sq):
				continue
			_landing_pick.add_item("Send %s (%s) from %s" % [sq.name, TeamStats.soldiers(sq, Muster.seats(pid, [Mission.for_world(pid)])), a.name])
			_landing_pick.set_item_metadata(_landing_pick.item_count - 1, {"army": a.id, "squad": sq.name})
			if not field.is_empty() and field.squad == sq:
				_landing_pick.select(_landing_pick.item_count - 1)
	_landing_pick.visible = _landing_pick.item_count > 1


## The call's "Auto-resolve". A landing with several jobs goes by the plan that
## makes sense (the plan at the gunship opens on the same one).
func _prompt_dice() -> void:
	var pid: String = _prompt.get_meta("planet")
	if not _by_gunship(pid) or not _op_here(pid) or bool(Game.ground_call.get("alone", false)):
		_fight(true)
		return
	var kind := Operation.offer(pid)
	var who := Operation.suggest(kind, Operation.teams(pid))
	if Operation.problem(kind, who) != "":
		room.toast(Operation.problem(kind, who))
		return
	_prompt.hide()
	if not Game.ground_call.is_empty():
		_landing_goes()
	plan.pid = pid
	plan.kind = kind
	plan.test = false
	_start_op(who, true)


func _fight(auto: bool) -> void:
	_prompt.hide()
	var pid: String = _prompt.get_meta("planet")
	room.alarm.answered("ground:" + pid)
	if not Game.ground_call.is_empty() and String(Game.ground_call.pid) == pid:
		_landing_goes()
	DroidKinds.told(_droids_at(pid))
	var field := Game.field_squad(pid)
	if auto:
		_auto_fight(pid)
	elif not field.is_empty() and not field.army.has("ship"):
		# (The garrison: nobody has to be flown down to it.)
		room.visible = false
		Sfx.battle_music(false, "ground", pid, Game.planets[pid].owner == Game.REPUBLIC)
		battle.start(pid)
		battle.view.skip_landing()
	else:
		_drop_in(battle.drop_party(pid), String(Game.planets[pid].name), func(): battle.start(pid), pid)


## A detachment goes aboard a crippled ship: the fight on her deck. First it
## musters in the hangar: the card's detachment is the one the pick at the
## gunship opens on. mustered: that is done (or pass true to go straight in).
func _board_prize(id: int, army_id: int, squad_name: String, mustered := false) -> void:
	var d: Dictionary = Game.derelict_by_id(id)
	var a := Game.army_by_id(army_id)
	if d.is_empty() or a.is_empty() or Game.prize_problem(d) != "":
		return
	if not mustered and cinematic != null and CineLaat.style() == "full":
		_call_boarders(d, army_id, squad_name)
		return
	for sq in a.get("squads", []):
		if String(sq.name) == squad_name:
			room.visible = false
			# (Whatever played on the way over goes slowly as the deck's own comes up.)
			Sfx.let_go(Sfx.THEME_DOWN)
			Sfx.battle_music(false, "boarding")
			battle.start_prize(d, a, sq)
			return


## What a cutscene needs to know about a prize: her model, our biggest ship
## there, the world below and its sky.
func _prize_look(d: Dictionary) -> Dictionary:
	var pid := String(d.get("pid", ""))
	return {"kind": String(d.get("kind", "munificent")), "ship": String(CineShots.fleet_kinds(pid)[0]), "planet": pid, "sky": SpaceSkies.pick(pid)}


## Board, on a prize's card: we see her adrift and burning, the cockpit says
## how a shuttle gets in, and the boarding party is wanted in the hangar
## (Muster: the pick at the craft in the hangar goes on from there).
func _call_boarders(d: Dictionary, army_id: int, squad_name: String) -> void:
	var again := not Muster.prize.is_empty() and int(Muster.prize.id) == int(d.id)
	Muster.prize = {"id": int(d.id), "army": army_id, "squad": squad_name}
	Muster.last = "prize"
	prizes.close()
	room.refresh()
	if again:
		room.toast(Muster.alert())
		return
	var told := func():
		if not room.is_walking():
			room.walk_from_door()
		room.refresh()
		var who := Debrief.flier()
		if who != "":
			Game.speak.emit(who, Muster.BOARD_CALL, "on the comm")
		else:
			room.toast(Muster.alert())
	Sfx.battle_music(true, "boarding")
	cinematic.play([{"shot": "adrift", "opts": _prize_look(d)}], Game.prize_title(d), "Adrift over %s" % String(Game.planets[String(d.pid)].name), func():
		Sfx.music("music_hub")
		told.call())
	room.craft_check(true)


## Any more of them adrift? Straight on to the next.
func _more_prizes() -> void:
	if room.visible and not Game.derelicts().is_empty():
		prizes.open()


## The boarding is over: the ground rule for the men who went down, then
## Hunker's report.
func _prize_finished(survivors: Dictionary) -> void:
	var d: Dictionary = battle.prize
	var res: Dictionary = battle.prize_result()
	var a := Game.army_by_id(int(battle.prize_party.get("army", -1)))
	if not a.is_empty() and not Game.derelict_by_id(int(d.get("id", -1))).is_empty():
		var standing := {}
		for t in survivors.get(a.id, []):
			standing[t.uid] = true
		for sq in a.get("squads", []):
			if String(sq.name) == String(battle.prize_party.get("squad", "")):
				var lines: Array = Game.finish_prize(d, a, sq, standing, res)
				RankRules.home(battle.report)
				var card := BattleReport.prize(battle.report if battle.report.has("men") else {"men": []}, d, bool(res.get("taken", false)), String(battle.prize_party.squad), lines)
				Sfx.music("music_hub")
				room.visible = true
				room.make_camera_current()
				room.refresh()
				_show_report(card, _more_prizes)
				return
	Sfx.music("music_hub")
	room.visible = true
	room.make_camera_current()
	room.refresh()


# ---------------------------------------------------------------- several detachments (Operation)

func _start_op(who: Dictionary, dice: bool) -> void:
	# (Planned at the gunship: the first of them goes from there.)
	var aboard := not plan.test and Muster.waiting() == "ground" and String(Game.ground_call.pid) == plan.pid
	if aboard:
		_landing_goes()
	room.muster_view(false)
	var how := {"test": true, "sky": _op_sky} if plan.test else {}
	Operation.begin(plan.pid, plan.kind, who, how)
	if not plan.test:
		room.alarm.answered("ground:" + plan.pid)
		DroidKinds.told(_droids_at(plan.pid))
	if dice:
		while Operation.coming() >= 0:
			Operation.dice()
			_men_home()
		_op_over()
		return
	if CineBrief.wanted(Operation.live) and cinematic != null and CineLaat.style() == "full":
		_brief(Operation.live, _next_job.bind(false, true))
		return
	_next_job(aboard)


## Three detachments go: Minks and you brief them in the hangar and they leave
## in their gunships (CineBrief). It ends in the dark, then `then`.
func _brief(live: Dictionary, then: Callable) -> void:
	Sfx.music(Sfx.story_song_for("briefing"), CineBrief.MUSIC, 1.0)
	if CineBrief.STORY.has(live.kind):
		cinematic.play([{"shot": "brief", "opts": {"kind": live.kind, "world": live.pid}, "warm": CineBrief.WARM}], "", "", then)
		return
	cinematic.play([{"shot": "brief", "opts": {"kind": live.get("brief", {}).get("map", live.kind), "lines": BriefLines.of(live), "world": live.pid, "cast": CineBrief.cast_of(live)}, "warm": CineBrief.WARM}],
		String(Operation.OPS[live.kind].title), "%d detachments" % (live.teams as Array).size(), then)


## The next detachment goes down. After the first one the ride starts as its
## leader shuts his commlink: he has heard how the last job went.
## aboard: they run aboard in the hangar first (the first of a landing).
## flown: they have just left in a cutscene, so the ride starts in the cloud.
func _next_job(aboard := false, flown := false) -> void:
	var job := Operation.next()
	if job.is_empty():
		_op_over()
		return
	if loader != null and "handover" in loader:
		loader.set("handover", Operation.handover())
	var party: Array = battle.party_of(job.men.filter(func(p): return int(p.army) != -3))
	if aboard:
		_fly_down(party, String(Operation.live.jobs[Operation.live.at].sq.name), String(job.pid), func(): battle.start_job(job))
		return
	_drop_in(party, String(Game.planets[job.pid].name), func(): battle.start_job(job), String(job.pid), flown)


## One job is over: who's hurt, and what is waiting for the next team.
func _job_over(winner: String) -> void:
	Operation.job_done(battle, winner)
	_men_home()
	room.visible = true
	room.make_camera_current()
	room.refresh()
	if Operation.coming() < 0:
		_op_over()
		return
	var card := Operation.between()
	card.stop = [Operation.stop_word(), func():
		Operation.call_off()
		_op_over()]
	Sfx.music("music_hub")
	report.open(card, Operation.go_word(), _next_job)


func _op_over() -> void:
	var was_test: bool = Operation.live.test
	var place := String(Operation.live.pid)
	var men: Array = Operation.live.men.duplicate()
	var card := Operation.finish()
	room.visible = true
	room.make_camera_current()
	if was_test:
		_show_report(card, func():
			if dev_menu:
				dev_menu.toggle())
		return
	if card.won:
		_ground_won(place, men)
	_autosave_soon("After %s" % Game.place_name(place))
	_show_report(card, _next_battle)


## The dead and wounded of a job are settled: promotions may open or close.
func _men_home() -> void:
	if not Operation.live.test:
		RankRules.home(Operation.live.jobs[Operation.live.at].report)


var _op_sky := ""

## The dev menu's test raid: made-up detachments, nothing is kept.
func _start_op_test(pid: String, op: String, who: Array, sky: String) -> void:
	_op_sky = sky
	plan.open(pid, op, who, true)


func _on_battle_finished(pid: String, survivors: Dictionary, winner: String) -> void:
	if not Operation.live.is_empty():
		_job_over(winner)
		return
	if pid == "prize":
		_prize_finished(survivors)
		return
	if pid == VetLanding.PID:
		if vet_run != null:
			vet_run.fought(winner == Game.REPUBLIC)
		return
	if pid == SoiFight.PID:
		if soi_run != null:
			soi_run.fought(winner == Game.REPUBLIC)
		return
	if pid == ColdFight.PID:
		if cold_run != null:
			cold_run.fought(winner == Game.REPUBLIC)
		return
	if pid == RidgeFight.PID:
		if ridge_run != null:
			ridge_run.fought(winner == Game.REPUBLIC)
		return
	if pid == "relief":
		# Beside another regiment: what comes of it for the story.
		var reg := String(battle.relief.get("reg", "496"))
		var job: Dictionary = battle.relief.get("job", {})
		battle.relief = {}
		var more := []
		if job.is_empty():
			Beside.over(reg, winner == Game.REPUBLIC, battle.pod_unhurt())
			battle.report.title = "Relieved: %s" % Regiments.title(reg) if winner == Game.REPUBLIC else "Relief force back aboard"
		elif job.has("ember"):
			var loud: bool = battle.mission != null and battle.mission.loud
			Emberwake.relay_over(winner == Game.REPUBLIC, loud)
			battle.report.title = String(job.own.won if winner == Game.REPUBLIC else job.own.lost)
			if winner == Game.REPUBLIC:
				more = [["comm", "The Emberwake: %s" % ("warned by the relay" if loud else "not warned")]]
		elif job.has("search"):
			var look := battle.mission as SearchRescue
			battle.report.title = look.last_word(winner)
			more = Ambush.over(look.fates())
		elif job.has("discs"):
			more = Soi.discs_over(winner == Game.REPUBLIC, battle.mission != null and battle.mission.loud, survivors.values().filter(func(v): return v is Array).reduce(func(all, v): return all + v, []))
			battle.report.title = SoiDiscs.ROW.title if winner == Game.REPUBLIC else String(SoiDiscs.ROW.lost)
		else:
			# What their commander asked for (Contacts): what he makes of it.
			var tank: Dictionary = battle.mission.armour if battle.mission != null else {}
			more = Contacts.over(reg, winner == Game.REPUBLIC, not tank.is_empty() and int(tank.hp) <= 0)
			battle.report.title = String(job.own.won if winner == Game.REPUBLIC else job.own.lost)
		if winner == Game.REPUBLIC and not battle.report.get("freed", []).is_empty():
			Directives.on_event("rescued", {"planet": String(Game.planets[job.world].name) if not job.is_empty() else Beside.world_name(reg)})
		room.visible = true
		room.make_camera_current()
		_autosave_soon("After %s" % String(battle.report.place))
		RankRules.home(battle.report)
		battle.report.lines.append_array(more)
		_show_report(BattleReport.ground(battle.report))
		return
	if pid == "boarding":
		var e: Dictionary = battle.boarding
		Game.finish_boarding(e, winner == Game.REPUBLIC)
		battle.boarding = {}
		room.visible = true
		room.make_camera_current()
		RankRules.home(battle.report)
		battle.report.kind = "boarding"
		battle.report.title = "Boarders repelled" if winner == Game.REPUBLIC else "Ship overrun"
		_show_report(BattleReport.ground(battle.report))
		return
	if pid == "tutorial":
		if winner == Game.REPUBLIC and Prologue.step() == "outpost":
			Prologue.state().won = true
			Game.queue_save()
			_outpost_is_ours()
		elif winner == Game.REPUBLIC:
			_play_story(TUTORIAL_END, _travel)   # saves from before v0.40
		else:
			# Nobody stays down in the tutorial: try again. (With anybody else
			# you could take, from the pick at the gunship.)
			if Prologue.step() == "outpost" and Muster.choice():
				_aboard_for_outpost()
			else:
				start_tutorial()
		return
	Game.apply_battle(pid, survivors, winner)
	RankRules.home(battle.report)
	if winner == Game.REPUBLIC:
		_ground_won(pid, battle.report.men)
	room.visible = true
	room.make_camera_current()
	_autosave_soon("After %s" % Game.place_name(pid))
	_show_report(BattleReport.ground(battle.report), _next_battle)


## The report after a ground fight. The victory tune plays on until it's shut.
func _show_report(card: Dictionary, done := Callable()) -> void:
	if not card.won:
		Sfx.music("music_hub")
	report.open(card, "Carry on", func():
		if card.won:
			Sfx.music("music_hub")
		room.refresh()
		promotion.open(PromotionView.from_report(card), done))


## Auto-resolve: the dice decide, and the report says what came of it.
func _auto_fight(pid: String) -> void:
	var foes := func() -> int: return Game.enemies_at(pid).reduce(func(n, a): return n + Game.army_size(a), 0)
	var men := []
	var field := Game.field_squad(pid)
	for t in Game.landing_team(field).slice(0, Muster.seats(pid, [Mission.for_world(pid)])):
		men.append({"t": t, "army": int(field.army.id), "kills": 0, "rank": RankRules.step(t)})
	# (The droids the fight was about, as on the landing screen.)
	var all: int = foes.call()
	var before := TeamSize.droids(all)
	var droids: bool = Game.enemies_at(pid).all(func(a): return a.faction != Game.HUTT)
	var won: bool = Game.auto_resolve(pid) == Game.REPUBLIC
	for m in men:
		m.kills = int(m.t.battles[-1].kills)
	Mission.done_at(pid)
	var left: int = 0 if won else maxi(0, foes.call() - (all - before))
	var r := {"won": won, "place": Game.planets[pid].name, "foes": before - left, "foes_left": left, "droids": droids, "men": men}
	RankRules.home(r)
	if won:
		_ground_won(pid, men)
	_show_report(BattleReport.ground(r), _next_battle)


# ================================================================ space, ships, pirates

func _on_space_battle(key: String) -> void:
	var b: Dictionary = Game.battles.get(key, {})
	if b.is_empty():
		return
	_show_alert("Space battle", "Location: %s. Captains fight on their own unless you take command." % b.label,
		[["Take command", func(): _open_space(key)], ["Let it run", func(): room.alarm.answered("space:" + key)]])


func _on_arrived_hostile(id: int) -> void:
	var a := Game.army_by_id(id)
	if a.is_empty():
		return
	# A ship waits for orders at a hostile world: the war stops for you.
	Game.auto_pause("%s at %s: waiting for orders" % [a.name, Game.place_name(a.planet)])
	if not room.visible:
		return
	room.selected_army = a
	room.selected_planet = a.planet
	room.refresh()
	# (The heads-up itself comes over the radio now: see Transmissions.)


func _on_encounter(e: Dictionary) -> void:
	hail.open(e)


func _board_fight(e: Dictionary) -> void:
	var a := Game.army_by_id(e.army_id)
	if a.is_empty():
		return
	room.visible = false
	Sfx.battle_music(false, "boarding")
	battle.start_boarding(a, e)


## Battle stations, once for every battle: as you take command of it.
var _rang := ""


func _ring(key: String) -> void:
	if _rang != key:
		_rang = key
		Sfx.play("space_alert")


func _open_space(key: String) -> void:
	if not Game.battles.has(key):
		room.toast("That battle is over")
		return
	room.alarm.answered("space:" + key)
	room.visible = false
	if _alert:
		_alert.hide()
	if Game.battles[key].planet:
		WorldSights.fetch(String(Game.battles[key].get("pid", "")))
	# The fleet pulls up: the first time you take command of a battle, a short
	# cutscene made from the ships really in it. The company's theme fades in
	# over it and sinks when you take command.
	if _space_scenes(key, func():
			_ring(key)
			threats.open(key)
			space_view.open(key)):
		return
	Sfx.battle_music(false, "space")
	_ring(key)
	threats.open(key)
	space_view.open(key)


## Plays the cutscenes a space battle still owes you: its opening, with every
## ship of the fleet that started it, and one for each ship or fleet that came
## on its own. `then` runs behind black when they are over.
## False when there was nothing to play.
func _space_scenes(key: String, then: Callable) -> bool:
	if cinematic == null or not Game.battles.has(key):
		return false
	var b: Dictionary = Game.battles[key]
	var waves := CineShots.unseen_waves(b)
	if waves.is_empty():
		return false
	var seq: Array = []
	for w in waves:
		seq.append_array(CineShots.wave_scenes(b, int(w)))
	CineShots.mark_seen(b, waves)
	if seq.is_empty():
		return false
	Sfx.battle_music(true, "space")
	cinematic.play(seq, "", "", func():
		Sfx.mission_music()
		if then.is_valid():
			then.call())
	return true


## A ship of yours has just dropped into the battle you are watching: her
## cutscene plays over the map, and the fight goes on under it.
func _arrivals_poll() -> void:
	if cinematic == null or cinematic.visible or not space_view.is_open():
		return
	if (calls != null and calls.visible) or (threats != null and threats.visible) or (_alert != null and _alert.visible):
		return
	_space_scenes(space_view.key, Callable())


func _open_defence(pid: String) -> void:
	if pid == Prologue.HOME:
		Prologue.saw_plan()   # the defence lesson's checklist
	room.visible = false
	if _alert:
		_alert.hide()
	space_view.open_defence(pid)


func _close_space() -> void:
	if calls and calls.visible:
		calls.close()
	Sfx.music("music_hub")
	room.visible = true
	room.make_camera_current()
	if space_view.mode == "battle" and Prologue.step() != "setup":
		room._table_now()   # "Esc  Holotable" means the holotable, wherever you took the battle from
	room.refresh()
	if _prize_fresh and _reports.is_empty():
		_prize_fresh = false
		prizes.open()


func _open_ship(id: int) -> void:
	if _alert:
		_alert.hide()
	ship_view.open(id)
	ship_view.move_to_front()


func _show_alert(title: String, text: String, buttons: Array) -> void:
	if _alert == null:
		_alert = PanelContainer.new()
		_alert.anchor_left = 0.5
		_alert.anchor_right = 0.5
		_alert.offset_left = -260
		_alert.offset_right = 260
		_alert.offset_top = 110
		_alert.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.92), UITheme.LINE, 18))
		_ui.add_child(_alert)
	for c in _alert.get_children():
		_alert.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_alert.add_child(col)
	col.add_child(UITheme.title(title, 22))
	col.add_child(UITheme.label(text, 16, UITheme.TEXT, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for bt in buttons:
		var cb: Callable = bt[1]
		var b := UITheme.button(bt[0], func():
			_alert.hide()
			cb.call())
		row.add_child(UITheme.call_to(b, is_same(bt, buttons[0]) and buttons.size() > 1))
	_alert.show()


## The detachments: from their terminal in the hangar, the deck console, the
## gunship, or the pick at her door.
func _open_army() -> void:
	_pick_waits = muster.visible
	muster.hide()             # (without its "closed": the view stays by the gunship)
	army_screen.open()


## Back from the detachment screen. If the pick at the gunship sent you there
## it comes back, with the detachments as they are now.
func _teams_done(army_id: int, squad_name: String) -> void:
	room.refresh_teams()
	if not _pick_waits:
		return
	_pick_waits = false
	Muster.picked(army_id, squad_name)
	if Muster.waiting() == "":
		room.muster_view(false)
	else:
		muster.open(Muster.teams(), Muster.where())


func _open_armoury() -> void:
	army_screen.hide()
	armoury.open("troops")


# ================================================================ right-click help

## Right-click any button or panel that has something to say: the Armoury's
## pilot explains it (in his dialogue box when the Armoury is open, otherwise
## in a small box by the mouse). Uses the control's "help" meta, else its tooltip.
## A story scene that plays in real time stands still behind the game menu, and
## behind Help and the developer menu that open from it.
func _scene_waits() -> void:
	vn.paused = system_menu.visible or help_library != null and help_library.visible or dev_menu != null and dev_menu.visible


## Developer menu: F10 or the DEV MENU button.
func toggle_dev_menu() -> void:
	if dev_menu == null:
		dev_menu = DevMenu.new()
		dev_menu.hide()
		dev_menu.visibility_changed.connect(_scene_waits)
		_ui.add_child(dev_menu)
		dev_menu.test_requested.connect(_start_test_battle)
		dev_menu.prize_test_requested.connect(_start_prize_test)
		dev_menu.op_test_requested.connect(_start_op_test)
		dev_menu.brief_requested.connect(func(live: Dictionary):
			_brief(live, func():
				Sfx.music("music_hub")
				dev_menu.toggle()))
		dev_menu.catch_up_requested.connect(func(): room.play_catch_up())
		dev_menu.joke_requested.connect(func(told: Array): told.append(room._chat.try_joke()))
		dev_menu.cards_requested.connect(func():
			_dev_out()
			room.to_cards())
		dev_menu.copilot_requested.connect(func():
			_dev_out()
			room.to_copilot())
		dev_menu.range_requested.connect(func():
			_dev_out()
			room.to_range())
		dev_menu.moves_requested.connect(func(which: String):
			_dev_out()
			_title.hide()
			_play_story("res://story/dev/%s.txt" % which, _enter_room.bind(false) if Game.phase == "campaign" else _show_title))
		dev_menu.promotion_requested.connect(func(men: Array):
			dev_menu.toggle()
			promotion.open(men))
		dev_menu.relief_requested.connect(_start_relief)
		dev_menu.soi_requested.connect(func():
			_dev_out()
			_run_soi())
		dev_menu.ridge_requested.connect(func():
			_dev_out()
			_run_ridge())
		dev_menu.cold_requested.connect(func(what: String):
			var out := _dev_out()
			if what == "":
				_run_cold()
			elif what == "thanks":
				_thank()
			elif what == "pick":
				if out:
					_enter_room(false)
				_cold_poll()
			else:
				_play_story(Cold.story_path(what), _thank if what == "brig" else _enter_room.bind(false)))
		dev_menu.chapter_requested.connect(func(what: String):
			_dev_out()
			if what == "":
				_run_chapter()
				return
			Veteran.set_flags()
			_name_them()
			_play_story(Veteran.story_path(what), _enter_room.bind(false), Veteran.stand_in()))
		dev_menu.title_card_requested.connect(func(what: Variant):
			dev_menu.hide()
			if what is int:
				title_card.chapter(what, dev_menu.toggle)
			else:
				title_card.quote(what, dev_menu.toggle))
		dev_menu.space_test_requested.connect(func(): _open_space("test"))
		dev_menu.free_roam_requested.connect(func(told: Array): told.append(_start_free_roam()))
		dev_menu.own_campaign_requested.connect(func(told: Array): told.append(_back_from_free_roam()))
		dev_menu.free_mission_requested.connect(func(kind: String, told: Array): told.append(_free_mission(kind)))
	dev_menu.toggle()


## A test campaign behind the whole story (FreeRoam). Yours is saved first: in
## the middle of a scene or a fight, its last save stands. "" = done, else why not.
func _start_free_roam() -> String:
	if _loading():
		return "Still loading"
	if not Game.test_campaign() and Game.can_save() and not Saves.write(Saves.RESUME, Game.save_data()):
		return "Not started. Your campaign could not be saved."
	exit_to_title()
	# (No screen follows it while it is half made. And no await in between: until
	# begin() has marked it, a save would go to the slot of a real campaign.)
	Game.set_block_signals(true)
	FreeRoam.begin()
	Game.set_block_signals(false)
	if not Saves.write(Saves.TEST, Game.save_data()):
		Game.phase = "new"
		return "Not started. The save could not be written."
	load_slot(Saves.TEST)
	return ""


func _back_from_free_roam() -> String:
	if _loading():
		return "Still loading"
	if Game.phase != "new" and not Game.test_campaign():
		return "This is your own campaign."
	var mine := Saves.newest()
	if mine.is_empty():
		return "Your own campaign: no save yet"
	if Game.can_save():
		Game.save_game()
	load_slot(String(mine.slot))
	return ""


## Straight to one kind of mission: the call for it comes in now.
func _free_mission(kind: String) -> String:
	if not Game.test_campaign() or _title.visible:
		return "Free roam only"
	if Game.game_over != "":
		return "The war is over. Start again: Skip to free roam."
	if _loading():
		return "Still loading"
	var why := FreeRoam.send(kind)
	if why != "":
		return why
	_close_all()
	_prompt.hide()
	Game.hold = true
	if not Game.ground_call.is_empty():
		_landing_goes()
	_enter_room(false)
	Game.contact.emit([FreeRoam.world_of(kind)])
	return ""


func _loading() -> bool:
	return (loader != null and loader.visible) or (_warm != null and _warm.busy)


## F10 in the middle of a chapter, or of a scene or a fight, and on to another
## part of the story: out of this one first. (Else the button did nothing, or two
## of them ran at once.) true = there was something to leave.
func _dev_out() -> bool:
	if _story_run() == null and not vn.visible and not battle.visible:
		return false
	_close_all()
	return true


func _start_test_battle(pid: String, rep: Array, cis: Array, sky: String = "") -> void:
	_drop_in(battle.party_of(rep), String(Game.planets[pid].name), func(): battle.start_test(pid, rep, cis, sky), pid)


func _start_prize_test(ship: String, rep: Array, organic: bool, habit := "", first := false) -> void:
	room.visible = false
	Sfx.battle_music(false, "boarding")
	battle.start_prize_test(ship, rep, organic, 1.0, first, habit, first)


func _on_test_finished(winner: String) -> void:
	if not Operation.live.is_empty():
		_job_over(winner)
		return
	room.visible = true
	room.make_camera_current()
	var after := func():
		if dev_menu:
			dev_menu.toggle()
	if battle.report.is_empty():
		after.call()
	else:
		_show_report(BattleReport.ground(battle.report), after)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		toggle_dev_menu()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and _time_keys(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _prompt.visible and _prompt_later.visible:
		_prompt.hide()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		if _help and _help.visible and event.button_index != MOUSE_BUTTON_RIGHT:
			_help.hide()
		if event.button_index != MOUSE_BUTTON_RIGHT:
			return
		# Walking with the mouse locked: right click frees it (the war room's).
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return
		var c := get_viewport().gui_get_hovered_control()
		var text := ""
		while c != null:
			if c.has_meta("help"):
				text = str(c.get_meta("help"))
				break
			if c is BaseButton and c.tooltip_text != "":
				text = c.tooltip_text
				break
			c = c.get_parent() as Control
		if text == "":
			return
		get_viewport().set_input_as_handled()
		if research.visible and not ship_view.visible:
			research.say(text)
		elif armoury.visible:
			armoury.say(text)
		else:
			_show_help(text, event.position)


## The war's clock and saves from the keyboard: Space pauses, + and - change
## speed, N goes to the next turn (at the table, or anywhere aboard while the
## story waits on time), F5 quicksaves, F9 quickloads. Only over the map or a space
## battle, never while a panel that uses those keys is up or you're typing.
func _time_keys(event: InputEventKey) -> bool:
	if Game.phase != "campaign" or _title.visible or vn.visible:   # (nor in a story's scene: a holocall plays over the hub)
		return false
	var map_up: bool = (room.visible and not room.covered.call()) or space_view.is_open()
	var typing := get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
	if typing:
		return false
	if event.keycode in [KEY_SPACE, KEY_N] and room.visible and (room.at_cards() or room.at_range()):
		return false   # (they're for the cards then)
	match event.keycode:
		KEY_SPACE:
			if not map_up or _clock_blocked():
				return false
			Game.toggle_pause()
			_clock_note()
			return true
		KEY_N:
			if not room.visible or space_view.is_open() or not (room.at_table() or room.waits_on != "") or _clock_blocked() or not Game.can_next_turn():
				return false
			Game.next_turn()
			_note("Next turn")
			return true
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			if not map_up:
				return false
			Game.nudge_speed(1)
			Sfx.play("ui_tab")
			_clock_note()
			return true
		KEY_MINUS, KEY_KP_SUBTRACT:
			if not map_up:
				return false
			Game.nudge_speed(-1)
			Sfx.play("ui_tab")
			_clock_note()
			return true
		KEY_F5:
			if not map_up or not Game.can_save():
				return false
			Saves.write(Saves.QUICK, Game.save_data())
			_note("Quicksaved.")
			Sfx.play("game_saved")
			return true
		KEY_F9:
			var quick := Saves.slot_for(Saves.QUICK, Game.test_campaign())
			if not map_up or not Saves.exists(quick):
				return false
			load_slot(quick)
			return true
	return false


func _clock_note() -> void:
	if Game.is_paused() and not Game.ground_call.is_empty():
		return               # (a landing waits: Game has just said why time stands still)
	_note("War clock: %s" % Game.speed_name().to_lower())


func _note(text: String) -> void:
	if space_view.is_open():
		space_view._toast(text)
	else:
		room.toast(text)


func _show_help(text: String, at: Vector2) -> void:
	if _help == null:
		_help = PanelContainer.new()
		_help.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 12))
		_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_help.z_index = 100
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_help.add_child(col)
		var who := UITheme.label("Sgt. Hunker · pilot", 13, UITheme.ORANGE)
		col.add_child(who)
		_help_text = RichTextLabel.new()
		_help_text.bbcode_enabled = true
		_help_text.fit_content = true
		_help_text.scroll_active = false
		_help_text.custom_minimum_size.x = 300
		_help_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(_help_text)
		_ui.add_child(_help)
	_help_text.text = text
	_help.size = Vector2.ZERO
	_help.show()
	_help.move_to_front()
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	_help.position = Vector2(clampf(at.x + 14, 8, vp.x - _help.size.x - 8), clampf(at.y + 14, 8, vp.y - _help.size.y - 8))
	Sfx.play("text_blip")


## The opening on Anaxes: plays the scene that is due, once the hub is clear.
var _speak_q := []   # [who, text, title] waiting for the hub to be free


var _reports := []   # reports of space battles you weren't watching, waiting for the hub


## Show the next of them, if the hub is free. True if it did.
func _report_next() -> bool:
	if _reports.is_empty() or not room.visible or room.covered.call() or vn.visible or _title.visible:
		return false
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open():
		return false
	if room.is_walking():
		var card: Dictionary = _reports[0]
		_call_to_table("report", "That's that, sir! Sky's ours. Come back to the holotable and I'll show you how it went." if card.won
			else "It's over, sir, and not how I'd have liked. Come back to the holotable and I'll show you.")
		return false
	if room.on_the_comm(true):
		return false   # (he finishes his sentence first)
	_called = ""
	Game.auto_pause()
	report.open(_reports.pop_front())
	Game.reports_waiting = _reports.size()
	return true


## Hunker on the comm, once: something is waiting for you at the holotable.
## It's on the objective line too until you go (HubAlerts).
var _called := ""


func _call_to_table(why: String, line: String) -> void:
	if _called == why:
		return
	_called = why
	room.call_you("hunker", line)
	room.refresh()


## New men have come up from Kamino: their shuttle sets them down in the
## hangar (CineDeboard) before anybody tells you they are aboard (the comm
## waits for Kamino.landing()). Everybody who came since the last time is in
## the one scene. True if it plays.
func _kamino_poll() -> bool:
	# (its scene has faded out, or went some other way: the comm is free again)
	if Kamino.showing() and not (cinematic and cinematic.is_playing()):
		Kamino.seen()
	if not Kamino.landed() or Game.phase != "campaign" or Game.game_over != "":
		return false
	if not room.visible or room.covered.call() or vn.visible or _title.visible or dialogue.visible:
		return false
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open() or room.on_the_comm(true):
		return false
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible:
		return false
	var men := []
	var ship := ""
	for e in Kamino.take_landed():
		men.append_array(e.men)
		if ship == "":
			ship = String(e.ship)
	if CineLaat.style() != "full":
		Kamino.seen()
		return false
	Game.auto_pause()
	cinematic.play([{"shot": "shuttle_deboard", "opts": {"men": men}}], ship, "New troopers: %d" % men.size(), Callable())
	return true


## Show the next crew line waiting, if the hub is free. True if it did.
func _speak_next() -> bool:
	if _speak_q.is_empty() or dialogue.visible:
		return false
	if not room.visible or room.covered.call() or vn.visible or _title.visible:
		return false
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open():
		return false
	if room.on_the_comm():
		return false   # somebody is still talking to you over the comm
	var e: Array = _speak_q.pop_front()
	dialogue.say_lines(String(e[0]), Array(String(e[1]).split("\n")), String(e[2]))
	return true


## Something you've found and not been shown yet: right after you pick it up,
## or once a class you unlock opens another skin of it (Finds). True if it did.
func _find_next() -> bool:
	if Game.finds.is_empty() or not room.visible or room.covered.call() or vn.visible or _title.visible:
		return false
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open():
		return false
	var list := Finds.waiting()
	if list.is_empty():
		return false
	reveal.open(list)
	return true


## Whoever has joined the regiment gets his name and his armour, wherever he
## earned it: a fighter, a boarding the dice decided, a save from before you
## named him. After a ground fight the report has seen to it. True if it did.
func _name_next() -> bool:
	if not _reports.is_empty() or not room.visible or room.covered.call() or vn.visible or _title.visible:
		return false
	if (loader and loader.visible) or (cinematic and cinematic.visible) or battle.visible or not Operation.live.is_empty():
		return false
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open() or room.is_walking() or room.on_the_comm(true):
		return false
	var men := RankRules.newcomers()
	if men.is_empty():
		return false
	Game.auto_pause()
	promotion.open(men.map(func(t): return [t, Ranks.UNASSIGNED]))
	return true


func _prologue_poll() -> void:
	if _report_next() or _kamino_poll() or _speak_next() or _name_next() or _find_next():
		return
	if not room.visible or room.covered.call() or vn.visible or _title.visible:
		return
	if (_alert and _alert.visible) or _prompt.visible or space_view.is_open():
		return
	if not _reports.is_empty():
		return   # the story waits till you've heard how the battle went
	if _prize_fresh:
		_prize_fresh = false
		prizes.open()
		return
	if String(Prologue.state().get("due", "")) == "attack" and room.is_walking():
		_call_to_table("attack", "They're here, sir! The whole fleet. Get back to the holotable!")
		return
	if not Prologue.active():
		_chip_poll()
		_pods_poll()
		_vet_poll()
		_soi_poll()
		_cold_poll()
		_ridge_poll()
		_side_poll()
		return
	if Pods.night_due():
		_play_night()      # (the game was closed in the middle of it)
		return
	if Prologue.step() in Prologue.MOVES:
		Prologue.tick()
	match Prologue.take_due():
		"sabotage":
			_play_sabotage()
		"comms":
			_play_story(COMMS, func():
				Prologue.call_made()
				Game.queue_save()
				_enter_room(false))
		"runner":
			_play_story(RUNNER, func():
				Prologue.arrivals()
				Game.queue_save()
				_chapter(_enter_room.bind(false)))
		"noticed":
			_chapter(func(): _play_story(NOTICED, func():
				Prologue.dig_in()
				Game.queue_save()
				_enter_room(false)))
		"attack":
			_called = ""
			var key := Prologue.start_defence()
			if key != "":
				_open_space(key)
		"skies":
			_open_space(Prologue.start_space())
		"free":
			_play_story(ANAXES_FREE, func():
				Prologue.begin_war()
				Game.queue_save()
				_chapter(_enter_room.bind(false)))


## The chip story after Anaxes: the scan, the results, the patrols, the lead.
## Same rules as the opening's scenes.
func _chip_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or not ChipStory.active():
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible:
		return
	if ChipStory.step() == "hunt":
		ChipStory.tick()   # (its last goal may be done while the clock is paused)
	var what := ChipStory.take_due()
	var path := ChipStory.story_path(what)
	if path == "":
		return
	if what == "lead_scene":
		Veteran.retake()
		Game.flags["lead_world"] = ChipStory.pick_lead_world()
	_play_story(path, func():
		ChipStory.after_story(what)
		Game.queue_save()
		if what == "scan_result" and Memories.due() != "":
			_chip_poll()   # (your first memory, without a stop in the hub)
		elif what.begins_with("memory_"):
			_enter_room(false)   # (it may come at any time: no place for a chapter to begin)
		else:
			_chapter(_enter_room.bind(false)), ChipStory.stand_in(what))


## The scenes in which the crew grows again: Vale's duty roster, the call to
## Kamino, the two men in plain white. Same rules.
func _pods_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or vn.visible:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible:
		return
	var what := Pods.take_due()
	var path := Pods.story_path(what)
	if path == "":
		return
	Pods.set_flags()
	_play_story(path, func():
		Pods.after_story(what)
		Game.queue_save()
		_enter_room(false), Pods.stand_in())


## The veteran on Christophsis (Veteran): the scenes aboard before and after,
## the pick of the two who come along, and the way there itself (VetRun).
func _vet_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or vn.visible or _story_run() != null or vet_pick.visible or cold_pick.visible:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible:
		return
	if Veteran.take_pick():
		vet_pick.open()
		return
	if Veteran.step() == "run":
		_chapter(_set_off)
		return
	var what := Veteran.take_due()
	if what == "":
		return
	Veteran.set_flags()
	_name_them()
	_play_story(Veteran.story_path(what), func():
		Veteran.after_story(what)
		Game.queue_save()
		if Veteran.step() == "run":
			_chapter(_set_off)  # (from the hangar straight into the blockade)
		else:
			_chapter(_enter_room.bind(false)), Veteran.stand_in())


## Who "First", "Second" and "Pilot" are, for the scene player.
func _name_them() -> void:
	if vn.get("live") != null:
		vn.live.names = Veteran.names()


func _run_chapter() -> void:
	if vet_run != null or Veteran.step() != "run":
		return
	Game.auto_pause()
	vet_run = VetRun.new()
	add_child(vet_run)
	vet_run.over.connect(func():
		vet_run.queue_free()
		vet_run = null
		_autosave_soon("Christophsis")
		_chapter(_enter_room.bind(false)))
	vet_run.start(self)


## Off to Christophsis. The first time, straight from the hangar, you go up
## her ramp after your two men and shut the hatch (_shuttle_leaves); a save
## that comes back in the middle of the way there doesn't see it again. The
## way itself is only made behind the cutscene's last frame: VetRun's black
## sheet lies over everything.
func _set_off() -> void:
	if vet_run != null or Veteran.step() != "run":
		return
	if String(Veteran.state().get("part", "")) != "" or cinematic == null or cinematic.visible:
		_run_chapter()
		return
	Game.auto_pause()
	room.visible = false
	_shuttle_leaves([Veteran.man("first"), Veteran.man("second")], VetMen.look("pilot"), "Christophsis", _run_chapter)


## A ground mission is won there: who's still on his feet (Corporal Soi's story
## begins with the men who have just taken Mygeeto).
func _ground_won(pid: String, men: Array) -> void:
	Soi.landed(pid, men.filter(func(m): return not m.get("down", false) and not m.t.get("wounded", false)).map(func(m): return m.t))


## Corporal Soi's story on Mygeeto (Soi): the call the three of the 496th send,
## which you can answer now or from the checklist, and SoiRun once you have.
func _soi_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or vn.visible or _story_run() != null or vet_pick.visible or cold_pick.visible:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible or not Game.ground_call.is_empty():
		return
	if Soi.step() == "run":
		_run_soi()
	elif Soi.step() == "call" and Soi.state().get("ring", false):
		Soi.state().erase("ring")
		Game.auto_pause()
		Sfx.play("call_in")
		var no := Soi.problem()
		_show_alert("Incoming call: Mygeeto", "Sender: unknown. Code: 212th Attack Battalion, out of use." + ("" if no == "" else "\n%s." % no),
			[["Answer", answer_soi], ["Later", room.refresh]] if no == "" else [["Later", room.refresh]])


func answer_soi() -> void:
	if _story_run() != null or Soi.step() != "call":
		return
	var no := Soi.problem()
	if no != "":
		room.toast(no)
		return
	Soi.answer()
	_quote("soi_ask", _run_soi)      # (he may not have told you anything yet)


func _run_soi() -> void:
	if soi_run != null:
		return
	Game.auto_pause()
	soi_run = SoiRun.new()
	add_child(soi_run)
	soi_run.over.connect(func(card: Dictionary):
		soi_run.queue_free()
		soi_run = null
		RankRules.home(card)
		_autosave_soon("Mygeeto")
		_enter_room(false)
		_show_report(BattleReport.ground(card)))
	soi_run.start(self)


## The chapter that plays now (VetRun, SoiRun, ColdRun or RidgeRun), or null.
func _story_run() -> Node:
	for r in [fly.run, vet_run, soi_run, cold_run, ridge_run]:
		if r != null:
			return r
	return null


## General Renn (Cold): the pick of who comes down, the hunt itself (ColdRun),
## and the talk in the brig a turn after it.
func _cold_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or vn.visible or _story_run() != null or vet_pick.visible or cold_pick.visible:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible or not Game.ground_call.is_empty():
		return
	if Cold.take_pick():
		cold_pick.open_for("down")
		return
	if Cold.step() == "run":
		_run_cold()
		return
	var what := Cold.take_due()
	if what == "":
		return
	Cold.set_flags()
	_chapter(func(): _play_story(Cold.story_path(what), func():
		Cold.after_story(what)
		Game.queue_save()
		if Cold.step() == "done":
			_thank()
		else:
			_enter_room(false)))


## The story is over as far as it is written: thank you, and on with the game.
func _thank() -> void:
	Game.auto_pause()
	room.visible = false
	thanks.open()


func _cold_act(what: String) -> void:
	if what == "cold_run":
		_run_cold()
		return
	Cold.act(what)
	_cold_poll()


func _run_cold() -> void:
	if cold_run != null or Cold.step() != "run":
		return
	Game.auto_pause()
	cold_run = ColdRun.new()
	add_child(cold_run)
	cold_run.over.connect(func(card: Dictionary):
		cold_run.queue_free()
		cold_run = null
		RankRules.home(card)
		_autosave_soon("Umbara")
		_enter_room(false)
		_show_report(BattleReport.ground(card)))
	cold_run.start(self)


## Lieutenant Rook's story (Ridge), once you've said you have time for it. The
## scenes before and after it are side stories like the others (_side_poll).
func _ridge_poll() -> void:
	if not Ridge.on() or Game.phase != "campaign" or Game.game_over != "" or vn.visible or fly.covers() or _story_run() != null:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible or not Game.ground_call.is_empty():
		return
	if (_alert and _alert.visible) or vet_pick.visible or cold_pick.visible:
		return               # (one of the others has just opened)
	if Ridge.step() == "run":
		_quote("ridge", _run_ridge)
	else:
		_run_ridge()


func _run_ridge() -> void:
	if ridge_run != null or not Ridge.on():
		return
	Game.auto_pause()
	ridge_run = RidgeRun.new()
	add_child(ridge_run)
	ridge_run.over.connect(func(card: Dictionary):
		ridge_run.queue_free()
		ridge_run = null
		if not card.is_empty():
			RankRules.home(card)
		_autosave_soon("Mimban")
		_enter_room(false)
		if not card.is_empty():
			_show_report(BattleReport.ground(card)))
	ridge_run.start(self)


## The side stories' scenes (Hunker's, Soi's, Rook's and the calls for help), same rules.
func _side_poll() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or vn.visible or fly.covers() or _story_run() != null:
		return
	if (loader and loader.visible) or (cinematic and cinematic.visible) or title_card.covers() or battle.visible:
		return
	var what := SideStories.take_due()
	var path := SideStories.story_path(what)
	if path == "":
		return
	var stand_in := Beside.stand_in(what)
	if path.contains("/veteran/"):
		Veteran.set_flags()
	elif path.contains("/pods/"):
		Pods.set_flags()
	elif path.contains("/soi/"):
		vn.live.names = Soi.names()
		stand_in = {}
	elif path.contains("/ridge/"):
		vn.live.names = Ridge.names()
		stand_in = {}
	_quote(what, func(): _play_story(path, func():
		vn.live.names = {}
		SideStories.after_story(what)
		Game.queue_save()
		_enter_room(false), stand_in))


## The order to land beside another regiment, or their commander's word to go:
## it waits at the gunship like every landing, and there you pick who goes.
func _call_relief(army_id: int) -> void:
	var a := Game.army_by_id(army_id)
	if a.is_empty() or Muster.relief_row(a).is_empty():
		return
	var no: String = Beside.problem(a) if Beside.here(a) != "" else (Emberwake.problem(a) if Emberwake.here(a) else Contacts.problem(a))
	if no != "":
		room.toast(no)
		return
	Muster.relief = {"army": army_id}
	Muster.last = "relief"
	_to_gunship()


## RELIEVE (beside.gd): a detachment lands beside a regiment that called for
## help. No space battle; the world stays theirs either way.
## from, squad_name: the detachment picked there, else the best one aboard.
func _start_relief(army_id: int, from := -1, squad_name := "") -> void:
	var a := Game.army_by_id(army_id)
	var reg := Beside.here(a) if not a.is_empty() else ""
	var job := {}                      # a fight their commander asked you to lead (Contacts)
	if reg == "" and not a.is_empty():
		reg = Contacts.here(a)
		job = Contacts.row(reg) if reg != "" else {}
	if reg == "" and not a.is_empty() and Emberwake.here(a):
		reg = "77"                     # (only your own men: Hunker's droid relay)
		job = Emberwake.row()
	if reg == "" and not a.is_empty() and Soi.here(a):
		reg = "496"                    # (Soi, and the three who walked back with him)
		job = Soi.row()
	if reg == "":
		return
	var party := Beside.party(a)
	for e in Muster.relief_teams(a):
		if int(e.army.id) == from and String(e.sq.name) == squad_name:
			party = {"army": e.army, "squad": e.sq}
	if party.is_empty():
		room.toast(Beside.problem(a))
		return
	if not job.is_empty() and Contacts.problem(a) != "":
		room.toast(Contacts.problem(a))
		return
	var f: Dictionary = Beside.row(reg) if job.is_empty() else job
	var mine: Array = battle.relief_pool(reg, party.army, party.squad, job).filter(func(p): return int(p.army) != -3 or Cast.stays(p.t))   # (theirs are down there already)
	var sky := FieldAir.force
	if f.get("storm", false):
		FieldAir.force = "storm"         # (the ride down sees it too: until the fight has read it)
	var begin := func():
		battle.start_relief(reg, party.army, party.squad, job)
		FieldAir.force = sky
	if squad_name != "":
		_fly_down(battle.party_of(mine), squad_name, String(f.world), begin)
	else:
		_drop_in(battle.party_of(mine), String(Game.planets[f.world].name), begin, String(f.world))


## The gunship that goes to look for an expedition's men (Ambush): the two who
## were picked, and the man their regiment sends.
func _start_rescue(picked: Array) -> void:
	room.muster_view(false)
	var g := Ambush.live()
	if g.is_empty() or picked.is_empty():
		return
	Muster.last = ""
	var job := Ambush.row(g, picked)
	var reg := String(g.reg)
	var team := "Search team"
	var nobody := {"id": -1}
	var men: Array = battle.party_of(battle.relief_pool(reg, nobody, {}, job))
	_fly_down(men, team, String(job.world), func(): battle.start_relief(reg, nobody, {"name": team}, job))


## Title screen: New campaign with no tracker linked. Asks if you're sure you
## want to play like this and says what is different.
func _ask_no_tracker() -> void:
	if _no_tracker == null:
		# The room blurs behind it, as behind the pause menu.
		_no_tracker = ColorRect.new()
		_no_tracker.material = CineKit.shader_mat(SystemMenu.BLUR)
		UITheme.fill(_no_tracker)
		_no_tracker.mouse_filter = Control.MOUSE_FILTER_STOP
		_title.add_child(_no_tracker)
		var box := GlassPane.new(0.03, true, 26)
		box.anchor_left = 0.5
		box.anchor_right = 0.5
		box.anchor_top = 0.5
		box.anchor_bottom = 0.5
		box.offset_left = -360
		box.offset_right = 360
		box.offset_top = -10
		box.offset_bottom = -10
		box.grow_vertical = Control.GROW_DIRECTION_BOTH
		_no_tracker.add_child(box)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 14)
		box.add_child(col)
		col.add_child(UITheme.title("Play without a tracker?", 30))
		for line in [
			["person", "No tracker file linked. Your clones won't match your LEGO figures."],
			["helmet", "New clones: from [b]Kamino[/b]. Needs: Pte. Chime's long-range array. Cost: supplies. Pickup: any ship. Class: infantry."],
			["lock", "Not available: Docks, tracker sync. Can't be linked later in the same campaign."],
			["book", "Story and war: the same."],
			["star", "With a tracker: your clones are your real figures. New figures arrive through the Docks."],
		]:
			var item := HBoxContainer.new()
			item.add_theme_constant_override("separation", 14)
			col.add_child(item)
			var pic := UITheme.line_icon(line[0], 22, UITheme.LINE)
			pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			item.add_child(pic)
			var l := RichTextLabel.new()
			l.bbcode_enabled = true
			l.fit_content = true
			l.scroll_active = false
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_theme_font_size_override("normal_font_size", 17)
			l.add_theme_font_size_override("bold_font_size", 17)
			l.text = line[1]
			item.add_child(l)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_END
		col.add_child(row)
		for b in [["left", "Back", func(): _no_tracker.hide()],
				["person", "Link tracker", func():
					_no_tracker.hide()
					_open_import()],
				["play", "Play without it", _pick_difficulty]]:
			var button := UITheme.icon_button(b[0], b[1], b[2])
			button.custom_minimum_size.y = 42
			row.add_child(button)
		UITheme.call_to(row.get_child(-1))
		Sfx.wire_buttons(row)
	_no_tracker.show()


func _show_title() -> void:
	_nothing_waits()
	report.drop()
	promotion.drop()
	Sfx.scene_music("title", "music_menu")
	room.visible = false
	_title.show()
	_title.refresh()


func _open_planet(pid: String, tab := "surface") -> void:
	room.visible = false
	planet_view.open(pid, tab)


func _close_planet() -> void:
	_enter_room(false)


# ================================================================ tracker link

func _open_import() -> void:
	_file_dialog.popup_centered_ratio(0.6)


func _link_tracker(path: String) -> void:
	var result := Game.sync_tracker(path)
	var text: String
	if not result.ok:
		text = result.error
	elif Game.phase != "campaign":
		text = "Tracker linked: %d troopers. Arrival: docks, once you take command." % result.total
	else:
		text = "Tracker synced: %d new troopers on the way to your docks" % result.added
		if Game.dock_count() == 0:
			text += ". Needs: a Republic Dock."
	if room.visible:
		room.toast(text)
	if planet_view.visible:
		planet_view.refresh()
	if _title_note:
		_title.refresh()
		_title_note.text = text


## Re-read the linked tracker export on every launch so new figures queue up.
func _resync_tracker() -> void:
	if Game.test_campaign():
		return
	if Game.tracker_path != "" and FileAccess.file_exists(Game.tracker_path):
		var r := Game.sync_tracker(Game.tracker_path)
		if r.ok and r.added > 0:
			Game.message.emit("New troopers from the tracker: %d. Arrival: docks." % r.added)


# ================================================================ screens

func _build_title() -> void:
	_title = TitleScreen.new()
	_ui.add_child(_title)
	_title_note = _title.note
	_title.continue_picked.connect(continue_game)
	_title.new_picked.connect(new_game)
	_title.load_picked.connect(func(): system_menu.open("load", false))
	_title.link_picked.connect(_open_import)
	_title.quit_picked.connect(func(): get_tree().quit())
	_title.back_picked.connect(func():
		if _no_tracker != null:
			_no_tracker.hide())
	# Everybody whose work is in the game.
	credits_view = CreditsView.new()
	_title.add_child(credits_view)
	_title.credits_picked.connect(func(): credits_view.open())
	_title.hidden.connect(credits_view.hide)      # not standing open when the title comes back
	_title.busy = func() -> bool:
		return [credits_view, system_menu, dev_menu, _no_tracker].any(func(c): return c != null and is_instance_valid(c) and c.is_visible_in_tree())


func _build_prompt() -> void:
	_prompt = GlassPane.new(0.0, false, 22)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -290
	_prompt.offset_right = 290
	_prompt.grow_vertical = Control.GROW_DIRECTION_BOTH      # (long orders stay in the middle of the screen)
	_prompt.resized.connect(_clear_of_bar)
	_prompt.hide()
	_ui.add_child(_prompt)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_prompt.add_child(col)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	col.add_child(head)
	head.add_child(UITheme.label("Mission", 15, UITheme.MUTED))
	_prompt_text = UITheme.title("", 28)
	_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_prompt_text)
	var place := HBoxContainer.new()
	place.add_theme_constant_override("separation", 8)
	head.add_child(place)
	place.add_child(UITheme.line_icon("planet", 18, UITheme.LINE))
	_prompt_place = UITheme.label("", 18)
	place.add_child(_prompt_place)
	col.add_child(UITheme.rule())
	_prompt_facts = VBoxContainer.new()
	_prompt_facts.add_theme_constant_override("separation", 5)
	col.add_child(_prompt_facts)
	_landing_pick = OptionButton.new()
	_landing_pick.focus_mode = Control.FOCUS_NONE
	_landing_pick.item_selected.connect(func(i: int):
		var pid: String = _prompt.get_meta("planet", "")
		var m: Dictionary = _landing_pick.get_item_metadata(i)
		Game.landing_choice[pid] = m
		_next_battle_text(pid))
	col.add_child(_landing_pick)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	# (Only when you read it again while the landing waits: the first time it
	# wants an answer.)
	_prompt_later = UITheme.key_button("Esc", "Not yet", func(): _prompt.hide())
	_prompt_later.hide()
	row.add_child(_prompt_later)
	_prompt_plan = UITheme.icon_button("person", "Plan jobs", func():
		_prompt.hide()
		plan.open(_prompt.get_meta("planet"), Operation.offer(_prompt.get_meta("planet"))))
	row.add_child(_prompt_plan)
	row.add_child(UITheme.icon_button("ff", "Auto-resolve", func(): _prompt_dice()))
	_prompt_go = UITheme.call_to(UITheme.icon_button("target", "Fight", func():
		var pid: String = _prompt.get_meta("planet")
		if _by_gunship(pid):
			_to_hangar(pid)
		else:
			_fight(false)))
	row.add_child(_prompt_go)
	for b: Button in row.get_children():
		b.custom_minimum_size.y = 44


## The mission call stays in the middle of the screen, but under the bar at its
## top while there's room for that.
func _clear_of_bar() -> void:
	var spare := (get_viewport().get_visible_rect().size.y - _prompt.size.y) * 0.5
	var down := clampf(94.0 - spare, 0.0, maxf(spare - 8.0, 0.0))
	_prompt.offset_top = down
	_prompt.offset_bottom = down
