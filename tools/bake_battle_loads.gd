extends Node
## The raw material of data/battle_loads.json (BattleLoads: the files a
## ground battle reads, read ahead during the gunship ride). Starts a test
## battle on one world, cuts the ride short so nothing has been read ahead,
## lets BattleLoads listen to what is read while the battle is built and
## landed, and leaves the list in user://battle_loads/<world>.json. A second
## run on the same world adds what that battle's mission read.
##
##   godot --headless --path . res://tools/bake_battle_loads.tscn      (env WORLD=<planet id>, or TUT=1 for the first mission;
##                                                                      MISSION=trench: that kind of fight, not just any)
##
## for every world, then tools/battle_loads_merge.py <user data folder>
## writes data/battle_loads.json. For a clean list, delete that file and
## user://battle_loads first.
var main: Node
var ld: LaatLoader
var on := false
var _rode := false
var _after := 0

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.new_campaign(false)
	main._title.hide()
	if OS.get_environment("TUT") != "":
		Prologue.setup()
		Game.prologue.step = "outpost"      # (the first mission: the drop on the Anaxes outpost)
		Game.phase = "tutorial"
		main.start_tutorial()
	else:
		Game.phase = "campaign"
		main.toggle_dev_menu()
		var dm = main.dev_menu
		var rep: Array = dm._test_clones()
		var cis := []
		var k := rep.size() + 100
		for sq in Game.make_droid_army(2).squads:
			for t in sq.troopers:
				k += 1
				t.uid = -1000 - k
				cis.append({"t": t, "army": -1})
		dm.hide()
		var pid := OS.get_environment("WORLD").to_lower()
		if not Game.planets.has(pid):
			push_error("no such world: " + pid)
			get_tree().quit(1)
			return
		Mission.force = OS.get_environment("MISSION")
		if Mission.force != "":
			Mission.force_side = String(Mission.KINDS[Mission.force].on[0])
		main._start_test_battle(pid, rep, cis, "")
	ld = main.loader
	on = true


func _process(_d: float) -> void:
	if not on:
		return
	if ld._state == "ride" and ld._t >= LaatLoader.SKIP_AFTER:
		_rode = true
		ld._state = "leave"
		ld._t = 0.0
	if not _rode:
		return
	if ld._state == "out":
		Engine.time_scale = 3.0
	var view: BattleView = main.battle.view if main.battle != null else null
	if ld._state == "" and (view == null or not view.landing()):
		_after += 1
		if _after > 150:
			on = false
			BattleLoads.learn()
			print("battle loads: ", BattleLoads._world, " ", BattleLoads.listed(BattleLoads._world).size(), " files")
			get_tree().quit()
