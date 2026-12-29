class_name ColdRun
extends Node
## Plays the hunt for General Renn on Umbara, one part after another: the ride
## down, Bulwark and his tanks, the alarm posts, the way in, the prison, the cells, the office,
## the yard, the chase, who goes with Rook, the boarding, the bridge, the wall.
## The scenes are story/cold/*.txt over main.gd's story player, the fights
## battle.start_cold (ColdFight), the flights Cinematic. Modelled on SoiRun.
##
## Where you are is Cold.state().part, saved as each part begins: closing the
## game anywhere brings you back to the beginning of that part.
##
## main.gd makes one, puts it in the tree and calls start(). `over` with the
## card for the report when it's done.

signal over(card: Dictionary)

## [its name, what it is, which fight, what the pause menu calls it, an autosave here]
const PARTS := [
	["ride", "cine", "", "The way down", true],
	["line", "story", "", "Men with legs", false],
	["two", "pick", "", "Two of your best", false],
	["alarms", "fight", "alarms", "The alarm posts", true],
	["easy", "story", "", "Too easy", true],
	["in", "story", "", "The loading door", false],
	["prison", "fight", "prison", "Cold Store Nine", true],
	["cells", "story", "", "The cells", true],
	["office", "story", "", "The office", false],
	["yard", "story", "", "The yard", false],
	["chase", "story", "", "Let me take this one", true],
	["who", "pick", "", "Who goes", false],
	["across", "cine", "", "Boarding party", false],
	["ship", "fight", "ship", "His ship", true],
	["bridge", "story", "", "One item, awake", true],
	["wall", "story", "", "Four minutes", true],
	["one", "story", "", "That's one", false],
]

var main: Node
var at := ""
var _layer: CanvasLayer
var _sheet: ColorRect
var _up: Tween                 # ... and it goes away again
var _again: BattleReport
var _page: ColdPick
var _ended := false
var _flying := false           # the way down is on, up to the gunship's own ride
var _flown := 0.0              # ... for so many seconds
var _skipped := false          # ... and you have had enough of it
var _fought: Array = []        # who went into the fight that is on
var _rise: ColdRise            # the first fight, built already: the scene before it goes up into it
var _two_are_picked := false   # in the camp already


static func row(called: String) -> Array:
	for r in PARTS:
		if r[0] == called:
			return r
	return PARTS[0]


## What comes after it.
static func after(called: String) -> String:
	for i in PARTS.size():
		if PARTS[i][0] == called:
			return String(PARTS[i + 1][0]) if i + 1 < PARTS.size() else ""
	return ""


func _init() -> void:
	name = "ColdRun"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 9            # (under the story's words and the menus, over every 3D picture)
	add_child(_layer)
	_sheet = ColorRect.new()
	_sheet.color = Color.BLACK
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_sheet)
	_layer.add_child(_sheet)


## From where the campaign stands.
func start(m: Node) -> void:
	main = m
	main.vn.live.cue.connect(_asked_for)
	main.room.visible = false
	Sfx.music("", -10.0, 1.5)
	var from := String(Cold.state().get("part", ""))
	_play(from if from != "" else String(PARTS[0][0]))


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	if main.vn.live.cue.is_connected(_asked_for):
		main.vn.live.cue.disconnect(_asked_for)
	if _rise != null and is_instance_valid(_rise):
		_rise.stop()
	_rise = null
	main.vn.live.names = {}
	_drop_page()
	ColdLand.let_go()
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	at = called
	if _rise != null and called != "prison":
		_rise.stop()
		_rise = null
	if called == "two" and _two_are_picked:
		_play(after(called))        # (in the camp, from Commander Bulwark)
		return
	if called == "line":
		_two_are_picked = false
	if called == "":
		_ended = true
		main.vn.live.cue.disconnect(_asked_for)
		main.vn.live.names = {}
		over.emit(Cold.finish())
		return
	if _rise == null:               # (else the scene has gone up into it: ColdRise)
		_black()
	var r := row(called)
	Cold.state().part = called
	Cold.set_flags()
	Game.queue_save()
	if r[4]:
		Saves.autosave("Umbara: %s" % r[3])
	match String(r[1]):
		"story":
			_story(called)
		"pick":
			_pick("two" if called == "two" else "board")
		"cine":
			_ride() if called == "ride" else _across()
		"fight":
			_fight(String(r[2]))
	# (The big places outside are unpacked while the scene before them plays.)
	if after(called) in ["line", "easy", "yard", "wall"]:
		ColdLand.ahead(after(called))


func _next() -> void:
	_play(after(at))


# ================================================================ a scene

func _story(called: String) -> void:
	if called == "in":
		# (The way in goes up into the fight in one shot, so that one is built before
		# it begins, in the black there is anyway.)
		await get_tree().process_frame
		if _ended or at != called:
			return
		_rise = ColdRise.new(main)
		add_child(_rise)
		await _rise.build(_who("prison"))
		if _ended or at != called:
			return
	main.vn.live.names = Cold.cast_for(called)
	main._play_story(Cold.story_path(called), _next)
	# (The scene comes up out of its own black, and not before the place is there:
	# until then the story player shows an empty box for words.)
	for i in 240:
		if at != called or _ended or not main.vn.visible or main.vn.live.on():
			break
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	if at == called and not _ended:
		_sheet.hide()


# ================================================================ down, and across

## The Mixoo-1 comes out of hyperspace over Umbara, your men run aboard the
## gunship, she drops out of the hangar and goes down through the cloud. One key
## and you are down; without the cutscenes you simply are.
func _ride() -> void:
	var cin: Cinematic = main.cinematic
	if cin == null or main.loader == null or CineLaat.style() != "full":
		_next()
		return
	var with: Array = [{"name": "General", "rank": "general", "look": LiveLooks.you(), "hero": true}] + Cold.men()
	Sfx.battle_music(true, "ground", Cold.WORLD)
	_flying = true
	_flown = 0.0
	_skipped = false
	var clock := func(): _flown += minf(get_process_delta_time(), 0.1)
	cin.play([{"shot": "renn_over", "tick": clock, "opts": {"planet": Cold.WORLD, "sky": "webs"}},
		{"shot": "embark", "tick": clock, "dip": true, "veil": CineWeather.look(CineWeather.look_for(Cold.WORLD)).veil,
			"opts": {"party": with, "outside": "canyon" if main.room.in_canyon() else "space"}}],
		"Umbara", "%d aboard" % with.size(), func():
		_flying = false
		if _skipped:
			_down()
		else:
			main._drop_in(with, "Umbara", _down, Cold.WORLD, true))


## Your boots are in the mud: the music sinks under the voices.
func _down() -> void:
	Sfx.mission_music()
	_next()


## The key that takes you out of the hangar takes you all the way down. (Noted
## here on its way to the cutscene, which is the one that answers it.)
func _input(event: InputEvent) -> void:
	# (Its first half second takes no key, and so neither does this.)
	if not _flying or _flown <= 0.5:
		return
	if (event is InputEventKey and not event.echo) or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_pressed():
			_skipped = true


## Rook, Vale, Chime and the rest go across to the ship that floats there.
func _across() -> void:
	var cin: Node = main.cinematic
	var party := Cold.three() + Cold.board()
	if cin == null or CineLaat.style() != "full":
		_next()
		return
	Sfx.battle_music(true, "ground")
	cin.play([{"shot": "shuttle_embark", "opts": {"party": party, "outside": "space"}},
		{"shot": "renn_board", "opts": {"planet": Cold.WORLD, "sky": "webs"}}], "Boarding party", "%d aboard" % party.size(), _next)


# ================================================================ who goes

func _pick(what: String) -> void:
	_open_page(what)
	_page.chosen_men.connect(func(who: Array):
		_drop_page()
		if what == "two":
			Cold.pick_two(who)
		else:
			Cold.pick_board(who)
		_next(), CONNECT_ONE_SHOT)


func _open_page(what: String, over_camp := false) -> void:
	# (Among main.gd's own pages: over the story, and under the pause menu and
	# the developer menu, which come to the front as they open.)
	_page = ColdPick.new()
	main._ui.add_child(_page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_page.open_for(what, over_camp)


## [do pick two] in the camp: the page over it. The story waits for "picked" and
## finds in c_two whether you have your two.
func _asked_for(what: String, _words: Array) -> void:
	if what != "pick" or _page != null:
		return
	var live: LiveStage = main.vn.live
	live.page_over = true      # (or the scene takes the mouse back every frame)
	_open_page("two", true)
	var over_ := func(who: Array) -> void:
		_drop_page()
		live.page_over = false
		if not who.is_empty():
			Cold.pick_two(who)
			_two_are_picked = true
		Game.flags.c_two = "yes" if not who.is_empty() else "no"
		if live.on():
			live.place.done.emit("picked")
	_page.chosen_men.connect(over_, CONNECT_ONE_SHOT)
	_page.closed.connect(over_.bind([]), CONNECT_ONE_SHOT)


func _drop_page() -> void:
	if _page != null and is_instance_valid(_page):
		_page.hide()
		_page.queue_free()
	_page = null


# ================================================================ a fight

func _who(which: String) -> Dictionary:
	var with := {"men": Cold.squad(), "hurt": Cold.state().get("hurt", {})}
	match which:
		"ship":
			with.merge({"men": Cold.three() + Cold.board(), "hurt": {}}, true)
		"alarms":
			var mark: Dictionary = Cold.state().get("mark", {})
			with.merge({"men": Cold.two(), "hurt": mark.get("hurt", {}), "mark": mark}, true)
	return with


func _fight(which: String) -> void:
	var with := _who(which)
	_fought = with.men
	if _rise != null:
		var skipped := _rise.playing      # (else it's up there already)
		if skipped:
			_black()
		_rise.at_once()
		_rise.queue_free()
		_rise = null
		main.vn.modulate.a = 1.0          # (put away by now: for the next scene)
		if skipped:
			_comes_up()
		else:
			_sheet.hide()
		return
	await get_tree().process_frame
	if _ended:
		return
	main.battle.start_cold(which, with)
	await get_tree().process_frame
	await get_tree().process_frame
	if not _ended:
		_comes_up()


func _black() -> void:
	if _up != null:
		_up.kill()
		_up = null
	_sheet.modulate.a = 1.0
	_sheet.show()


## A fight comes up out of the black, it isn't just there.
func _comes_up() -> void:
	_up = _sheet.create_tween()
	_up.tween_interval(0.05)
	_up.tween_property(_sheet, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_up.tween_callback(_sheet.hide)


## battle.finished said ColdFight.PID (main.gd hands it on).
func fought(won: bool) -> void:
	main.battle.hide()
	if not won:
		if at == "alarms":
			Cold.state().mark = ColdFight.out.get("mark", {})      # (on from the last post that is off)
			Game.queue_save()
		_once_more()
		return
	_black()
	Cold.book(ColdFight.out, _fought)
	_next()


## Nothing of a lost fight counts in here: that one again, or a break. (The report
## of every other fight, over the last picture of this one.)
func _once_more() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.battle.view.show()
	_again = BattleReport.new()
	_again.theme = main._ui.theme
	_layer.add_child(_again)
	_again.open(_lost_card(), "Try again", func():
		_away()
		_play(at))


func _away() -> void:
	main.battle.view.hide()
	_again.queue_free()
	_again = null


func _lost_card() -> Dictionary:
	var o := ColdFight.out
	var r: Dictionary = ColdFight.ROWS[String(row(at)[2])]
	var men := _fought.map(func(t): return [t, (o.get("down", []) as Array).has(t.uid)])
	if o.has("you"):
		men.push_front([o.you.t, bool(o.you.down)])
	var down := men.filter(func(m): return m[1]).size()
	var stats := [[int(o.get("foes", 0)), "Droids destroyed", UITheme.TEXT], [down, "Down", UITheme.ACCENT if down > 0 else UITheme.MUTED]]
	if o.has("open"):
		stats.push_front(["%d/%d" % [(o.open as Array).size(), ColdMaps.BLOCKS.size()], "Cell blocks open", UITheme.TEXT])
	if o.has("off"):
		stats.push_front(["%d/%d" % [(o.off as Array).size(), ColdMaps.ALARMS.size()], "Alarms off", UITheme.TEXT])
	return {"won": false, "title": String(o.get("why", r.lost)), "sub": "%s, %s" % [r.title, BattleReport._rounds(int(o.get("rounds", 1)))], "stats": stats,
		"rows": men.map(func(m): return {"t": m[0], "name": String(m[0].name), "kills": int((o.get("kills", {}) as Dictionary).get(m[0].get("uid", 0), 0)),
			"status": "Down" if m[1] else "Fit", "tone": UITheme.ACCENT if m[1] else UITheme.GREEN, "note": "", "best": false}),
		"gains": [], "stop": ["Title screen", func():
			_away()
			main.exit_to_title()]}


# ================================================================ Esc

## (In a scene and in a fight the pause menu is theirs to open.)
func _unhandled_input(event: InputEvent) -> void:
	if _page == null or main.vn.live.page_over or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if (event as InputEventKey).keycode == KEY_ESCAPE and not main.system_menu.visible:
		get_viewport().set_input_as_handled()
		main.system_menu.open("main", true, self)


## The pause menu's page (SystemMenu): where you are, and what is saved.
func standing() -> Dictionary:
	return {"title": String(row(at)[3]), "place": "Umbara", "chapter": true}
