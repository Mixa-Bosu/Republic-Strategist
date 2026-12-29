extends ColdLand
## [place cold_line line]   the 38th's tanks in the mud, every gun on the black
##                          wall, the gunship that brought you behind you
## [place cold_line yard]   the yard inside the wall, minutes after the fight
## [place cold_line after]  the tanks again: the crews come home, and then
##                          "Four minutes, Commander."

const NEARER := 22.0
const SHIP := Vector3(1.6, 0.0, 18.2)

var word := "line"
var wall: ColdLandWall
var guns: ColdLandGuns
var camp: ColdLandCamp
var acts: ColdLandActs
var lit: ColdLandLamps
var fall: ColdLandFall
var people: ColdLandHome
var free: ColdLandFree
var yard: ColdLandYard


func build(args: Array) -> void:
	word = String(args[0]) if not args.is_empty() else "line"
	# (you are in every one of these, whatever the list of names says)
	if stage != null and stage.names.has("you") and stage.names["you"] == null:
		stage.names.erase("you")
	rim = 0.95
	rim_col = Color("a9d2ff")
	acts = ColdLandActs.new(self)
	free = ColdLandFree.new(self, acts)
	ahead(word)
	if word == "yard":
		yard = ColdLandYard.new(self, acts)
		yard.build()
	else:
		_bank()
	let_go()


## The bank with the tanks on it.
func _bank() -> void:
	sound = "wind_light"
	sound_db = -13.0
	var after := word == "after"
	var r := RandomNumberGenerator.new()
	r.seed = 24
	night()
	field()
	# (the evening after, everything about it is a little nearer: it has to be seen)
	wall = ColdLandWall.make(self, after, true, NEARER if after else 0.0)
	guns = ColdLandGuns.make(self, after)
	wild(r, func(p: Vector2) -> bool: return absf(p.x) > 21.0 and p.y > -16.0 and absf(p.y - 18.0) > 7.0 or p.y < -17.0)
	mist(AABB(Vector3(-110, LOW - 0.3, -112), Vector3(220, 4.5, 84)), 260, 13.0, Color("4a4470"), 0.10)
	mist(AABB(Vector3(-150, LOW, -150), Vector3(300, 26, 26)), 120, 34.0, Color("4c4a72"), 0.10)
	camp = ColdLandCamp.new(self)
	camp.build(after)
	lit = ColdLandLamps.new(self)
	# (the evening after there are two more, where the men come in)
	lit.camp(camp.props, [[-3.30, -8.60, 2.6, 2.7, 9.0], [3.25, -8.75, 2.6, 2.5, 8.5]] if after else [])
	lit.tanks(guns, [2, 3, 4, 5])
	lit.bulbs()
	VetKit.weld(camp.props)
	# (last of all what takes longest to come off the disk)
	var ship := CineLaat.gunship([], false)
	ship.position = on(SHIP.x, SHIP.z, 2.04)
	ship.rotation_degrees.y = 90.0
	add_child(ship)
	CineLaat.set_lamp(ship, 1.0)
	if after:
		fall = ColdLandFall.new()
		add_child(fall)
		fall.make(self, wall, guns)
		fall.lands.connect(func(hard: float) -> void: people.flinch(hard))
		fall.rolls.connect(func() -> void: people.duck())
		fall.flat.connect(func() -> void: done.emit("flat"))
	camp.men(after)
	if not after:
		free.things()
	_marks()
	if after:
		people = ColdLandHome.new(self, acts)
		people.build()


func _marks() -> void:
	start = "start"
	mark("start", on(0.2, 6.2), 180.0)
	mark("talk", on(0.2, 3.75), 0.0)
	mark("gap", on(0.55, -5.2), 180.0)
	# Where your men stand: down both sides, open to the north.
	var at := [[-1.80, 4.80, 84.0], [2.26, 4.70, -78.0], [-1.66, 3.88, 70.0], [2.04, 3.66, -84.0], [-1.42, 2.80, 58.0], [1.72, 2.56, -60.0], [-1.00, 1.92, 40.0], [1.30, 1.72, -36.0]]
	# And later, at the tank he has polished: round you, and none of them in front of her or of the gate.
	var by_her := [[0.42, -5.05, 112.0], [3.75, -3.75, 165.0], [-0.38, -4.62, 104.0], [4.75, -3.20, 172.0], [-0.55, -5.85, 100.0], [-0.95, -0.90, 138.0], [-1.45, -5.05, 96.0], [2.55, -1.35, 160.0]]
	mark("tank", on(1.80, -3.34), 158.0)
	# (and on their way there: past the ones who stand already, not through them)
	mark("v3", on(-1.02, 5.00), 180.0)
	mark("v4", on(1.45, 5.00), 180.0)
	mark("v6", on(1.16, 3.60), 180.0)
	var from := [[-1.1, 11.2], [1.5, 10.4], [-0.30, 13.0], [1.48, 12.6], [-1.9, 13.6], [2.5, 12.9], [-1.35, 14.6], [2.40, 14.8]]
	for i in 8:
		mark("a%d" % (i + 1), on(at[i][0], at[i][1]), at[i][2])
		mark("g%d" % (i + 1), on(by_her[i][0], by_her[i][1]), by_her[i][2])
		mark("s%d" % (i + 1), on(from[i][0], from[i][1]), 180.0)
	# The V key: over your shoulder while he goes round, at the tank he has polished, and at the step.
	camera("wide", Vector3(4.6, 2.7, 11.0), Vector3(-0.4, 1.0, 0.0), 58.0)
	camera("near", Vector3(2.45, 2.30, 8.45), Vector3(0.0, 1.10, 3.3), 50.0)
	camera("tank", Vector3(-1.50, 2.35, -1.90), Vector3(4.5, 0.95, -6.5), 52.0, AABB(Vector3(-9, -1, -9), Vector3(18, 5, 8)))
	camera("plan", Vector3(0.72, 2.12, -2.15), Vector3(2.05, 1.25, -6.6), 52.0)
	camera("step", Vector3(-7.1, 1.65, -1.9), Vector3(-1.9, 0.75, -4.1), 50.0)
	camera("back", Vector3(3.55, 2.25, -1.55), Vector3(-2.2, 1.05, -3.9), 50.0)
	if word == "after":
		# The line of men, him and his tank, the wall over everybody's heads, and his face at the end.
		camera("home", Vector3(1.05, 2.85, -4.05), Vector3(-1.0, 1.05, -12.2), 54.0)
		camera("hers", Vector3(-0.75, 1.95, -7.35), Vector3(2.55, 1.15, -9.8), 46.0)
		camera("fall", Vector3(-0.35, 3.05, -3.35), Vector3(0.0, 3.2, -44.0), 50.0)
		camera("end", Vector3(-0.72, 2.00, -6.55), Vector3(-0.18, 1.32, -10.6), 46.0)


func cue(what: String, args := []) -> bool:
	var a0 := String(args[0]) if args.size() > 0 else ""
	match what:
		"come":
			acts.greet()
		"sling":
			# (their rifles on their backs: they've come to say hello)
			for id in acts.yours():
				var r: TrooperRig = acts.man(id).man
				if r.can_sling():
					# (flat across his back on its strap, there already: loose at his
					# shoulder it hangs clear of him as soon as he folds his arms)
					r.on_back = true
					r.across = 1.0
				r.slung = 1.0
		"hurry":
			acts.quick = true
		"there":
			acts.there(float(a0) if a0 != "" else 1.9)
		"rang":
			acts.hatch_rang()
		"hush":
			acts.hush()
		"plan":
			acts.plan()
		"posts":
			acts.posts()
		"free":
			free.begin()
		"met":
			free.met(a0)
		"tells":
			free.tells(a0, String(args[1]))
		"turns":
			free.turns()
		"goals":
			free.over()
		"back":
			free.back(int(Game.flags.get("c_back", "2")), Cold.fate(int(Cold.trooper().uid)) == "")
		"step":
			acts.step_(true)
		"leave":
			acts.step_(false)
		"leaves":
			yard.leaves()
		"home":
			people.home()
		"asks":
			people.asks()
		"polished":
			people.polished()
		"wall":
			people.look_at_it()
		"word":
			people.word()
		"after":
			people.after_it()
		"fall":
			fall.begin()
		"shot":
			guns.fire(int(a0), Vector3(float(ColdLandGuns.AT[int(a0)]), 4.0, wall.position.z + ColdLandWall.Z))
		_:
			return false
	return true


func tick(dt: float) -> void:
	super(dt)
	acts.tick(dt)
	if yard != null:
		yard.tick(dt)
		return
	guns.tick(dt)
	camp.tick(dt)
	free.tick(dt)
	lit.tick(dt)
	if fall != null:
		fall.tick(dt)
		people.tick(dt)


func land(x: float, z: float) -> float:
	return 0.0 if word == "yard" else super(x, z)
