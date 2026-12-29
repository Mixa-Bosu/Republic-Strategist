extends LiveSet
## The bridge of General Renn's own ship (story/cold/bridge, scene 27), dead,
## with its engines gone: red emergency lamps, sparks out of one board, Umbara
## going slowly round in the window behind him, and everything that wasn't tied
## down in the air. He sits in the only chair. You aren't here: it's all seen
## through cameras.
##
##   marks   rook chime vale (before him), vale_by (beside him with the form), b1..b5, door, up (where he stands when he gets up)
##   cams    wide renn close rook two sky up sign paper back
##
##   [do lamps ID ID...]      the lamps on their blasters, on
##   [do shrug ID]            he shrugs: shoulders, one open hand, his head to one side      [wait_cue shrug]
##   [do mouth on|off]        Renn's mouth opens to say something else. (off: and then he doesn't)
##   [do rise]                Renn gets up                                                   [wait_cue rise]
##   [do board vale]          his board with the form on it hangs in his left hand, the pen is in his right
##   [do form vale]           he holds both of them out to Renn                             [wait_cue form]
##   [do sign vale]           he takes the pen, signs, and gives it back                     [wait_cue sign]

var ship: ColdRennShip
var loose: ColdRennLoose
var acts: ColdRennActs
var _vp: Viewport
var _was := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4


func build(_args: Array) -> void:
	rng.seed = 27
	env.background_color = Color("020306")
	env.ambient_light_color = Color("4a5f86")
	env.ambient_light_energy = 0.75
	env.tonemap_exposure = 1.5
	env.fog_enabled = false
	rim = 0.85
	rim_col = Color("a9c2ff")
	sound = "room_reactor"
	sound_db = -24.0
	ship = ColdRennShip.new(self)
	loose = ColdRennLoose.new(self, ship.steel)
	_where()
	acts = ColdRennActs.new(self)


func _where() -> void:
	mark("door", Vector3(0, 0, 4.6), 180)
	mark("rook_in", Vector3(-0.05, 0, 2.30), 180)
	mark("rook", Vector3(-0.34, 0, 0.86), 164)
	mark("chime", Vector3(-1.12, 0, 1.30), 150)
	mark("vale", Vector3(0.92, 0, 1.55), 200)
	mark("vale_by", Vector3(0.42, 0, 0.38), 211)
	mark("up", Vector3(0.0, 0, -0.34), 0)
	mark("b1", Vector3(1.02, 0, 2.55), 196)
	mark("b2", Vector3(-1.42, 0, -0.42), 262)
	mark("b3", Vector3(1.40, 0, -0.38), 102)
	mark("b4", Vector3(-0.30, 0, 4.3), 8)
	mark("b5", Vector3(-1.38, 0, 2.38), 160)
	marks["him"] = Transform3D(Basis.IDENTITY, ColdRennShip.CHAIR)
	marks["window"] = Transform3D(Basis.IDENTITY, Vector3(-1.5, 1.3, -6.0))
	marks["board"] = Transform3D(Basis.IDENTITY, Vector3(0.22, 1.10, 0.02))
	start = "door"
	camera("wide", Vector3(0.05, 2.16, 2.98), Vector3(0.0, 0.92, -1.0), 64)
	camera("renn", Vector3(0.42, 1.24, 0.72), Vector3(-0.02, 1.16, -0.62), 40)
	camera("close", Vector3(0.24, 1.23, 0.16), Vector3(0.0, 1.21, -0.62), 34)
	camera("rook", Vector3(0.66, 1.40, -1.42), Vector3(-0.28, 1.45, 0.92), 44)
	camera("two", Vector3(-0.92, 1.50, -0.62), Vector3(-0.70, 1.33, 1.1), 48)
	camera("sky", Vector3(0.50, 1.62, 1.90), Vector3(-0.36, 1.44, -2.6), 46)
	camera("back", Vector3(-0.72, 1.54, -0.62), Vector3(-0.93, 1.38, 1.35), 40)      # from beside the chair: Chime, and who stands behind him
	camera("up", Vector3(1.05, 1.18, 0.62), Vector3(-0.08, 1.24, -0.45), 58)
	camera("vale", Vector3(0.52, 1.50, -0.75), Vector3(0.66, 1.42, 1.5), 44)
	camera("sign", Vector3(-0.98, 1.62, 0.40), Vector3(0.20, 1.45, -0.02), 54)
	camera("paper", Vector3(0.31, 1.58, -0.38), Vector3(0.20, 1.13, 0.06), 37)      # over his shoulder: you read it the way he does


## The one lamp in here with a shadow, the sun in the window, gets four times as
## much room for it: the edge of his chair lay in steps on the back of his head.
func _enter_tree() -> void:
	_vp = get_viewport()
	_was = _vp.get_positional_shadow_atlas_quadrant_subdiv(0)
	_vp.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)


func _exit_tree() -> void:
	if _vp != null and is_instance_valid(_vp):
		_vp.set_positional_shadow_atlas_quadrant_subdiv(0, _was)


func tick(dt: float) -> void:
	t += dt
	ship.tick(dt)
	loose.tick(dt)
	acts.tick(dt)


func cue(what: String, args := []) -> bool:
	if what == "lamps":
		for id in args:
			if stage != null and not stage.out(String(id)) and stage.has_man(String(id)):
				GunLamp.on(stage.men[stage.key(String(id))].man, {"power": 0.8, "reach": 9.0, "beam": 2.8, "star": 0.36})
		return true
	if what == "settled":
		ColdRooms.settled(stage)
		return true
	return acts.cue(what, args)
