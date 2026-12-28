class_name Picture
extends RefCounted
## How finely the game is drawn, set in the pause menu (kept in user://ui.cfg):
## High has smooth edges everywhere and soft shadows where things meet, Medium
## smooth edges in the story, the cutscenes and space only, Low is for a PC
## that can't keep up.

const PREFS := "user://ui.cfg"
const LEVELS := ["Low", "Medium", "High"]
const ABOUT := ["Rough edges", "Smooth edges in scenes", "Smooth edges, soft shadows"]
const GROUP := &"soft_shadow"
const VIEWS := &"fine_view"     # the story's and the cutscenes' own pictures

static var _level := -1
static var _flat := false      # a battle in space: nothing there stands on anything


static func level() -> int:
	if _level < 0:
		var cfg := ConfigFile.new()
		_level = clampi(int(cfg.get_value("picture", "level", 1)), 0, 2) if cfg.load(PREFS) == OK else 1
	return _level


static func set_level(n: int, tree: SceneTree) -> void:
	_level = clampi(n, 0, 2)
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("picture", "level", _level)
	cfg.save(PREFS)
	apply(tree)


## The screen itself (the ship, the battles), and every soft shadow there is.
static func apply(tree: SceneTree) -> void:
	tree.root.msaa_3d = edges(_flat)      # (thin hulls against black: space counts as a scene)
	CineStage.msaa = edges(true)
	for v: SubViewport in tree.get_nodes_in_group(VIEWS):
		v.msaa_3d = CineStage.msaa
	for s in tree.get_nodes_in_group(GROUP):
		s.visible = level() == 2 and not _flat


## How smooth edges are: `scene` = a story scene, a cutscene or space.
static func edges(scene: bool) -> Viewport.MSAA:
	match level():
		0:
			return Viewport.MSAA_DISABLED
		1:
			return Viewport.MSAA_4X if scene else Viewport.MSAA_DISABLED
	return Viewport.MSAA_4X


## A place that can have soft shadows. The pass goes in as the place is built,
## hidden or not, so it's warmed with the rest behind the black.
static func soften(place: Node) -> void:
	var a := AoPass.new()
	a.add_to_group(GROUP)
	a.visible = level() == 2 and not _flat
	place.add_child(a)


## In space, and back.
static func in_space(yes: bool, tree: SceneTree) -> void:
	_flat = yes
	apply(tree)
