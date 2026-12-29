class_name VetPart
extends Node3D
## One playable part of the Christophsis chapter: the floor under the sniper,
## the pilot's run, the flight out. main.gd puts it up over the hidden hub,
## calls begin() and takes it down when it says it is over. It has a place, a
## camera with that place's sky, and a HUD.
##
## A part never saves and never touches the story's state: it says how it went.
## result keys: how "won" or "lost", and whatever else that part has to tell.

signal over(result: Dictionary)
## He got somewhere: what begin() wants to be told as "at" to go on from there
## (VetRun keeps it, so closing the game doesn't cost him the way).
signal reached(at: Dictionary)

var place: LivePlace
var cam: Camera3D
var hud: VetHud
var args := {}
var ended := false
var _read_ahead: Array = []    # (what warm_up read)


## Has it smooth edges on Medium too (Picture)? They cost most where there is
## fog: a part that can afford them says true.
func smooth_edges() -> bool:
	return false


func _enter_tree() -> void:
	if smooth_edges():
		Picture.in_part(true, get_tree())


func _exit_tree() -> void:
	if smooth_edges():
		Picture.in_part(false, get_tree())


## Load a place and stand a camera in it. words: what [place] would give it.
func set_up(called: String, words := []) -> void:
	hud = VetHud.new()
	add_child(hud)
	hud.black()
	place = (load("res://scripts/live/places/%s.gd" % called) as GDScript).new()
	add_child(place)
	place.build(words)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.environment = place.env
	add_child(cam)
	cam.make_current()


## Start. what: for each part, see its own file.
func begin(what := {}) -> void:
	args = what


## What it only makes in the middle of play, for ShaderWarm: materials,
## [material, in many small copies, throws a shadow], or whole nodes (it looks
## through them and lets them go).
func later() -> Array:
	return BattleFx.looks()


## Everything that would hold the picture up the first time it's needed, done
## in the black before the part starts: the files it reads later on
## (data/battle_loads.json, "part_" and the name of its script) and what the
## graphics card has to work out. It stands still meanwhile.
func warm_up() -> void:
	var was := process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	var w := ShaderWarm.new()
	add_child(w)
	w.set_up(self)
	w.blind(true)
	_read_ahead = await BattleLoads.whole(BattleLoads.PART + (get_script() as Script).resource_path.get_file().get_basename(), get_tree())
	if not is_inside_tree():
		return
	w.blind(false)
	await w.run(self, cam, later())
	process_mode = was


func finish(result := {"how": "won"}) -> void:
	if ended:
		return
	ended = true
	over.emit(result)


## Tests and the dev menu: straight to the end, as if it was done well.
func skip() -> void:
	finish({"how": "won"})
