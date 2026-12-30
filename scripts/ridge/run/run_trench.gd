class_name RunTrench
extends RunPart
## The trench behind the ridge: Rook comes upon it in the fog and nobody
## answers him. He finds the dead at its front wall and what they were there
## for, droids that pick over it, and no way across to command. The map in the
## command dugout has one that goes underneath.
##
## Private Epsilon is under a beam in one of the dugouts (RunRescue).

## Where he starts again: the tile, which way he looks, and how much of it is behind him.
const STOPS := {
	"": [Vector2i(48, -6), 90.0],
	"in": [Vector2i(45, -6), 180.0],
	"order": [Vector2i(47, 30), 180.0],
	"pile": [Vector2i(39, 36), 90.0],
	"cook": [Vector2i(31, 37), 180.0],
	"long": [Vector2i(30, 20), 0.0],
	"narrow": [Vector2i(39, 11), 0.0],
	"ladders": [Vector2i(42, 7), 90.0],
	"plain": [Vector2i(31, 4), -90.0],
}
## The men he can feel for a pulse, by their place in RunRuin.DEAD, and what he says.
const FEELS := [[0, "Trooper?"], [4, "...In the back."], [11, ""], [16, ""]]
const MUSIC := "hunted"          ## while there's a fight
const MUSIC_DB := -13.0
const PIT := Vector2i(31, 4)     ## behind the back wall: the way to the command dugout
const AFTER := 5.0               ## seconds it goes on when the last of them is down
const CLOSE := 5.5               ## metres: so near the marching droids see who stands there
const ANGRY := 6.0               ## seconds they fire after a shot of his

var ruin: RunRuin
var army: RunArmy
var flare: RidgeFlare
var rescue: RunRescue
var carries := false             ## ladder four is in his hands
var crossed := false             ## he has seen the plain
var _shouted := false
var _leaned := false
var _in := false
var _way_out := {}               # the ladder, once it leans on the back wall
var _bowl := {}                  # the pit's own
var _barred := true
var _angry := -INF               # until then they fire at him
var _lamps_at := INF
var _hat: Node3D
var _heard := {}
var _flyer: RunFlyer
var _fights := false             # that music is up
var _over := 0.0                 # seconds since anybody fired at him


func set_up(called := "run_ruin", w := []) -> void:
	super(called, w)


func _lay() -> void:
	ruin = place as RunRuin
	_order = STOPS.keys()
	keep("b1", 4)
	keep("gun", 1)
	keep("blade", 1)
	var up: Dictionary = ruin.ladder[0]
	_bowl = ruin.climbable(up.tile, 0)
	rescue = RunRescue.new(self)
	_flyer = RunFlyer.new(self)


func _task_now() -> String:
	if not past("ladders"):
		return "Search the trench"
	if not crossed:
		return "Cross to command" if not _way_out.is_empty() else "Move ladder four"
	return "Reach the mine" if RunStory.get_of("map", false) else "Find a map"


func _enters(at: String) -> void:
	var e: Array = STOPS.get(at, STOPS[""])
	rifle = "dc15s"
	walk.pos = place.mid(e[0])
	if at == "":
		walk.pos = Vector3(walk.pos.x + 2.0, place.top(walk.pos.x + 2.0, walk.pos.z), walk.pos.z)
	walk.yaw = deg_to_rad(e[1])
	walk.pitch = -0.04
	_shouted = at != ""
	_in = at != ""
	carries = false
	crossed = past("plain")
	_barred = not past("narrow")
	ruin.barrier_stands(_barred)
	_ladder_four(0 if not past("plain") else 1)
	if army != null:
		army.queue_free()
		army = null
	if flare != null:
		flare.burns_out()
	flare = null
	_lamps_at = INF
	if not RunStory.get_of("map", false):
		_lays_army()
		if crossed:
			army.wakes(0.0)
			army.music = true
			_lamps_at = 0.0
	_pages()
	_men()
	_doors()
	_flyer.leaves()
	if _fights:
		_fights = false
		Sfx.music("", MUSIC_DB, 1.0)
	if not past("pile"):
		_pile()
	if not past("cook"):
		_cookhouse()
	if not past("long"):
		_long_stretch()
	if not past("narrow"):
		_narrow()
	rescue.enters()
	if at == "":
		goal("Reach command")
		after(1.6, func() -> void: say("rook", "This wasn't here when we came up."))
	elif not past("ladders"):
		goal("Search the trench" if not past("order") else "Cross to command")
	else:
		goal(_task_now())
		if RunStory.get_of("map", false):
			after(3.0, _last_ones)
	if past("ladders") and not crossed:
		_offers_ladder()
	use((ruin.ladder[0].at as Transform3D) * Vector3(0, 1.3, 0), "Climb up", func() -> void: walk.climb(_bowl), _in_the_pit, 1.7)


func _in_the_pit() -> bool:
	return not walk.held and place.down_in(walk.pos)


# ================================================================ what lies about

func _pages() -> void:
	papers.lay("order", _on_ladder(1))
	papers.lay("scrap", _on_ladder(4))
	papers.lay("first", ruin.spots.watch, {"bare": true})
	papers.lay("last", ruin.spots.log, {"bare": true})
	papers.lay("list", ruin.spots.list)
	papers.lay("map", ruin.spots.map, {"bare": true})
	papers.lay("door", ruin.spots.door, {"open": -80.0})
	if not papers.read.is_connected(_has_read):
		papers.read.connect(_has_read)
		papers.shut.connect(_put_away)


## A nail in one of the rungs of a ladder that leans there.
func _on_ladder(n: int) -> Transform3D:
	var at: Transform3D = ruin.ladder[n].at
	return at * Transform3D(Basis.IDENTITY, Vector3(0, 1.38, 0.032))


func _has_read(key: String) -> void:
	match key:
		"order":
			if at_mark == "in":
				mark("order")
		"map":
			goal("Reach the mine")


func _put_away(key: String) -> void:
	if key == "map" and once("map_last"):
		after(2.0, _last_ones)


func _men() -> void:
	for f: Array in FEELS:
		var i: int = f[0]
		var r := ruin.dead[i]
		var gone := {}
		var u := use(RunDead.pulse(r, r.global_position).at, "Check him", _feels.bind(i, String(f[1]), gone), func() -> bool: return gone.is_empty() and not _heard.has(i), 1.7)
		u["who"] = i


## Two fingers under the edge of the helmet.
func _feels(i: int, words: String, gone: Dictionary) -> void:
	gone["yes"] = true
	work.feels_for(ruin.dead[i], func() -> void:
		_heard[i] = true
		if words != "":
			say("rook", words),
		func() -> void: gone.clear())


func _doors() -> void:
	use(ruin.barrier.position + Vector3.UP * 0.8, "Pull it aside", _clears, func() -> bool: return _barred and walk.pos.x < ruin.barrier.position.x, 1.9)


func _clears() -> void:
	_barred = false
	var at := ruin.barrier.position
	ruin.solids.drop("barrier")
	Sfx.play_from("wood_creak", place, at, 0.0, 0.08)
	work.at_it({"at": at + Vector3.UP * 0.55, "secs": 1.5, "sure": true,
		"hands": func(side: String, k: float) -> Array:
			var s := 1.0 if side == "r" else -1.0
			var x := ruin.barrier_at(TrooperRig.ease(k))
			var e := walk.eye()
			var p := x * Vector3(0, 0.62, 0)
			return [e.origin + e.basis * Vector3(0.19 * s, 0, 0) + (p - e.origin).normalized() * 0.52, -e.basis.z, Vector3.DOWN, 0.85],
		"each": func(k: float) -> void: ruin.barrier.transform = ruin.barrier_at(TrooperRig.ease(k)),
		"then": func() -> void: ruin.barrier_stands(false)})


# ================================================================ who is in it

## They have made a heap of the rifles and stand round it. Nobody's on watch.
func _pile() -> void:
	var s := squad("pile", [place.zone(Vector2i(37, 34), Vector2i(43, 36))], 2)
	for e: Array in [[Vector2i(38, 35), Vector2(0.1, 0.1), 60.0], [Vector2i(40, 34), Vector2(-0.1, 0.2), -80.0], [Vector2i(39, 36), Vector2(0.0, -0.2), 190.0], [Vector2i(38, 34), Vector2(0.4, 0.0), 20.0]]:
		var m: Vector3 = place.mid(e[0])
		put(s, "b1", m + Vector3(e[1].x, 0, e[1].y), e[2])
	s.done.connect(func() -> void:
		mark("pile"))


## In the cookhouse, trying on what the men have left there.
func _cookhouse() -> void:
	var s := squad("cook", [place.zone(Vector2i(33, 36), Vector2i(36, 38))], 2)
	var d := put(s, "b1", place.mid(Vector2i(34, 38)) + Vector3(0.2, 0, -0.5), 170.0)
	put(s, "b1", place.mid(Vector2i(35, 38)) + Vector3(0.1, 0, -0.5), 205.0)
	put(s, "b1", place.mid(Vector2i(36, 37)) + Vector3(0.0, 0, 0.0), 250.0)
	_hat = _helmet_on(d)
	s.done.connect(func() -> void:
		mark("cook"))


## A clone's helmet on a droid's head: it doesn't fit.
func _helmet_on(d: RunDroid) -> Node3D:
	var h := ruin.helmet(Transform3D.IDENTITY, 0.6)
	if h == null:
		return null
	h.get_parent().remove_child(h)
	var b := BoneAttachment3D.new()
	b.bone_name = "ValveBiped.Bip01_Head1"
	d.rig._sk.add_child(b)
	b.add_child(h)
	var up_ := b.global_basis.orthonormalized()
	h.global_transform = Transform3D(d.rig.global_basis.orthonormalized() * Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.12), b.global_position + Vector3.UP * 0.02)
	d.fell.connect(func(_d: RunDroid) -> void:
		b.queue_free())
	return b if up_ != Basis.IDENTITY else b


## Five before you. Two gone, and the rest go back round the corner, and three
## more come in where you came from.
func _long_stretch() -> void:
	var s := squad("long", [place.zone(Vector2i(30, 22), Vector2i(33, 30)), place.zone(Vector2i(30, 18), Vector2i(35, 23))], 3, [3])
	for e: Array in [[Vector2i(30, 28), 0.0], [Vector2i(33, 28), 20.0], [Vector2i(33, 26), 0.0], [Vector2i(33, 23), 10.0], [Vector2i(31, 22), 90.0]]:
		put(s, "b1", place.mid(e[0]) + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2)), e[1])
	s.fell_back.connect(func(_to: int) -> void:
		after(1.4, _from_behind))
	s.done.connect(func() -> void:
		_from_behind()
		_long_done())


func _from_behind() -> void:
	if not squads.has("long") or squads.has("behind"):
		return
	# (not before he has come up into it)
	if walk.pos.z > place.mid(Vector2i(30, 31)).z + 0.9:
		after(1.0, _from_behind)
		return
	var s := squad("behind", [place.zone(Vector2i(30, 28), Vector2i(38, 33))], 2)
	for i in 3:
		put(s, "b1", place.mid(Vector2i(38, 32 + i)), 180.0)
	s.presses = 3.0
	s.wake()
	s.saw(you.head())
	s.done.connect(_long_done)


func _long_done() -> void:
	if ["long", "behind"].all(func(n: String) -> bool: return squads.has(n) and (squads[n] as RunSquad).left() == 0):
		mark("long")


## One big one that fills the trench, and two more. There's a way round behind it.
func _narrow() -> void:
	var s := squad("narrow", [place.zone(Vector2i(35, 13), Vector2i(39, 18))], 2)
	put(s, "b2", place.mid(Vector2i(35, 15)), 0.0)
	put(s, "b1", place.mid(Vector2i(37, 13)), -90.0)
	put(s, "b1", place.mid(Vector2i(35, 13)), 0.0)
	s.done.connect(func() -> void:
		mark("narrow"))


## Over the sandbags with their blades, and the rifles from both ends.
func _commandos() -> void:
	if squads.has("ladders"):
		return
	_note("commandos")
	var s := squad("ladders", [place.zone(Vector2i(41, 5), Vector2i(45, 12))], 2)
	s.asleep = false
	s.presses = 5.0
	for e: Array in [[Vector2i(43, 6), 0.0], [Vector2i(43, 9), 1.1]]:
		var to: Vector3 = place.mid(e[0]) + Vector3(-0.5, 0, 0)
		var d := put(s, "blade", to, -90.0)
		d.comes_over(to + Vector3(7.5, 0, 0.6), to, 0.5 + float(e[1]))
	for e: Array in [[Vector2i(45, 3), 0.0], [Vector2i(45, 11), 0.0], [Vector2i(46, 13), 180.0]]:
		put(s, "gun", place.mid(e[0]), e[1])
	after(1.6, func() -> void:
		for d in s.droids:
			if not d is RunHunter:
				d.wake(_rng.randf() * 0.4)
		s.saw(you.head()))
	s.done.connect(func() -> void:
		mark("ladders")
		_offers_ladder()
		after(2.5, func() -> void:
			say("rook", "They'll have the front covered. I need a way out the back.")
			say("rook", "One of these ladders will do.")
			goal(_task_now())))


## Six over the back of the trench, once he has seen the map.
func _last_ones() -> void:
	if squads.has("last"):
		return
	_note("the last ones")
	var s := squad("last", [], 2, [], true)
	s.asleep = false
	s.reach = 18.0
	for i in 6:
		var at := Vector3(21.5 + 1.1 * (i % 3), 0, -25.5 - i * 1.7)
		at.y = place.top(at.x, at.z)
		var d := put(s, "b1", at, -100.0)
		d.comes_over(at + Vector3(6.0, 0, 0.0), at + Vector3(-1.0, 0, 0), 3.0 + i * 1.7)
	s.saw(you.head())


# ================================================================ ladder four

func _offers_ladder() -> void:
	var l: Dictionary = ruin.ladder[4]
	use((l.node as Node3D).global_transform * Vector3(0, 1.25, 0), "Take ladder four", _takes, func() -> bool: return past("ladders") and not carries and _way_out.is_empty(), 1.8)
	var there := ruin.on_wall(Vector2i(41, 7), 0, 1.25)
	use(there.origin, "Lean it there", _leans_it, func() -> bool: return carries, 2.1)


## 0: at the front wall, as they left it. 1: at the back wall.
func _ladder_four(how: int) -> void:
	var l: Dictionary = ruin.ladder[4]
	var n: Node3D = l.node
	_way_out = {}
	if how == 0:
		n.global_transform = ruin.global_transform * (l.at as Transform3D)
		return
	n.global_transform = _at_the_back()
	_way_out = ruin.climbable(Vector2i(41, 7), 0)
	use(n.global_transform * Vector3(0, 1.3, 0), "Climb up", _climbs_out, func() -> bool: return not walk.held, 1.7)


func _at_the_back() -> Transform3D:
	return ruin.on_wall(Vector2i(41, 7), 0, -0.05, 0.0, 0.05 + sin(RunRuin.LEANS) * RunRuin.LONG * 0.86) * Transform3D(Basis(Vector3.RIGHT, -RunRuin.LEANS), Vector3.ZERO)


func _takes() -> void:
	var n: Node3D = ruin.ladder[4].node
	var at := n.global_transform * Vector3(0, 1.25, 0)
	if mate != null and mate.here():
		mate.says("That's mine.")
		after(4.2, func() -> void:
			if mate != null and mate.here():
				mate.says("I told everybody."))
	work.at_it({"at": at, "secs": 0.35, "hands": _on_rails.bind(n),
		"then": func() -> void:
			carries = true
			laden = true
			after(6.5 if mate != null and mate.here() else 0.6, func() -> void:
				if carries and once("back wall"):
					say("rook", "Now the back wall."))
			_carry_k = 0.0
			_carry_from = n.global_transform
			work.lends(_on_rails.bind(n))
			Sfx.play_from("wood_creak", place, at, -2.0, 0.08)})


var _carry_k := 0.0
var _carry_from := Transform3D.IDENTITY

func _on_rails(side: String, _k: float, n: Node3D) -> Array:
	var s := 1.0 if side == "r" else -1.0
	var x := n.global_transform
	var e := walk.eye()
	# (the rail on his right hand's side, whichever way round it stands)
	var right := 1.0 if x.basis.x.dot(e.basis.x) > 0.0 else -1.0
	var y := clampf((x.affine_inverse() * (e.origin + Vector3.DOWN * (0.34 if side == "r" else 0.16))).y, 0.2, 2.3)
	return [x * Vector3(0.205 * s * right, y, 0.0), (-e.basis.z + Vector3.UP * 0.3).normalized(), -e.basis.x * s, 0.95]


## Upright before him, its feet clear of the boards.
func _carried(dt: float) -> void:
	var n: Node3D = ruin.ladder[4].node
	var e := walk.eye()
	_carry_k = minf(1.0, _carry_k + dt / 0.5)
	var f := walk.forward()
	var way := Vector3(f.x, 0, f.z).normalized()
	var sway := sin(walk._bob) * 0.02
	var b := Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.RIGHT, -0.13) * Basis(Vector3.BACK, 0.05 + sway)
	var at := walk.pos + way * 0.56 + Vector3.UP * (0.16 + absf(sin(walk._bob)) * 0.02)
	n.global_transform = _carry_from.interpolate_with(Transform3D(b, at), TrooperRig.ease(_carry_k))
	hands.away = false


func _leans_it() -> void:
	carries = false
	laden = false
	var n: Node3D = ruin.ladder[4].node
	var from := n.global_transform
	var to := _at_the_back()
	var stand := to.origin + Vector3(0.75, 0, 0)
	work.at_it({"at": to * Vector3(0, 1.25, 0), "stand": stand, "secs": 0.8, "sure": true, "hands": _on_rails.bind(n),
		"each": func(k: float) -> void: n.global_transform = from.interpolate_with(to, TrooperRig.ease(k)),
		"then": func() -> void:
			n.global_transform = to
			Sfx.play_from("boots_land", place, to.origin, -4.0, 0.1, 0.7)
			_ladder_four(1)
			goal(_task_now())})


func _climbs_out() -> void:
	walk.climb(_way_out)
	if mate != null and mate.here() and once("holds it"):
		mate.says("Go on. I'll hold it.")


# ================================================================ the plain

## What stands and walks out there, put down while the part is loading.
func _lays_army() -> void:
	var o := Vector3(RunRuin.HOLE.x, 0, RunRuin.HOLE.y)
	army = RunArmy.new(ruin)
	army.visible = false
	# (they go north, to command: some come right by)
	army.column(o + Vector3(-4.4, 0, 44), o + Vector3(-5.5, 0, -44), 2, 6, {"real": true, "start": 34.0, "holes": 0.0})
	# folded, in ranks beside the road
	army.sleeping(o + Vector3(-8.4, 0, 3.4), o + Vector3(-10.4, 0, -44), 2, 4, {"real": true})
	army.sleeping(o + Vector3(-12.8, 0, 3.4), o + Vector3(-14.8, 0, -44), 6, 4, {"shadow": true})
	army.sleeping(o + Vector3(-10.8, 0, 13.6), o + Vector3(-13.3, 0, -44), 8, 4)
	# the road, with their tanks, and another one behind it
	army.road(o + Vector3(-22.0, 0, 44), o + Vector3(-24.0, 0, -44), {"lamps": true})
	army.road(o + Vector3(-36.5, 0, 44), o + Vector3(-38.0, 0, -44), {"lamps": true})
	army.tanks_wait(o + Vector3(-30.5, 0, 26), o + Vector3(-31.5, 0, -26), 7, Vector3(0.25, 0, -1), {"lamps": true})
	# and some that are in a hurry
	army.runners(o + Vector3(-6.1, 0, 44), o + Vector3(-7.4, 0, -44), 7, {"real": true, "start": 2.0, "wide": 1.5})
	army.runners(o + Vector3(-16.2, 0, 44), o + Vector3(-18.0, 0, -44), 8, {"start": 26.0, "wide": 2.4, "again": 16.0})
	army.lamps(0.0)


## A flare over the plain, and he sees all of them.
func _all_of_them() -> void:
	crossed = true
	_note("flare")
	var hole := Vector3(RunRuin.HOLE.x, 0, RunRuin.HOLE.y)
	flare = RidgeFlare.new(ruin, hole + Vector3(-28, 17, -10), hole)
	flare.goes_up()
	Sfx.play_from("flare_up", place, hole + Vector3(-28, 10, -10), 0.0)
	if army != null:
		army.music = true
		army.wakes(0.9)
	_lamps_at = clock + 1.6
	after(3.4, func() -> void: say("rook", "They're going for command."))
	after(6.0, func() -> void:
		say("rook", "I need another way round. Somebody here had a map.")
		goal(_task_now())
		_note("another way"))


func _on_the_plain(dt: float) -> void:
	var p := walk.pos
	var hole := RunRuin.HOLE
	var far := Vector2(p.x, p.z).distance_to(hole)
	var pit: Vector3 = place.mid(PIT)
	if _in and not crossed and (p.x < hole.x + 3.2 and absf(p.z - hole.y) < 14.0 or Vector2(p.x - pit.x, p.z - pit.z).length() < 3.0):
		_all_of_them()
	if flare != null:
		flare.tick(dt)
	if army != null:
		# (it's dark again by the time he has the map, and they are past)
		if RunStory.get_of("map", false) and far > 24.0:
			army.queue_free()
			army = null
			return
		army.visible = far < 34.0
		if army.visible:
			army.tick(dt, you.head())
			army.lamps(smoothstep(_lamps_at, _lamps_at + 1.2, clock) if crossed else 0.0)
		# They march on, whoever watches them, till he fires or stands right beside them.
		# (with the map in his pocket he has others to fire at, and they are past)
		if you.noise > 20.0 and not RunStory.get_of("map", false):
			_angry = clock + ANGRY
		var by := army.nearest(p)
		if (clock < _angry or not _in_a_hole() and by != Vector3.INF and by.distance_to(p) < CLOSE) and not busy():
			_seen_t += dt
			if _seen_t > 0.9:
				_seen_t = 0.35
				_shot_at()
		else:
			_seen_t = maxf(0.0, _seen_t - dt)
			if _seen_t == 0.0:
				_wide = 2


func _in_a_hole() -> bool:
	var p := walk.pos
	return place.down_in(p) or p.y < place.bare(p.x, p.z) - 0.45


var _seen_t := 0.0
var _wide := 2                   # so many of their shots go past him first: time to get down

func _shot_at() -> void:
	var from := army.nearest(walk.pos) if army != null else Vector3.INF
	if from == Vector3.INF:
		return
	from += Vector3.UP * 1.35
	var to := you.chest()
	if not place.sees(from, to):
		to = you.head()
		if not place.sees(from, to):
			return
	var goes_by := _wide > 0
	if goes_by:
		_wide -= 1
		var way := (to - from).normalized()
		to += way.cross(Vector3.UP).normalized() * (0.8 if _wide else -0.6) + Vector3.UP * 0.35 + way * 14.0
	_muzzle(from, (to - from).normalized(), RED)
	Sfx.play_from("blaster_light", place, from, 0.0, 0.05)
	var secs := _bolt(from, to, RED, "air")
	if goes_by:
		return
	_soon.append([clock + secs, func() -> void:
		if not busy():
			_hit((to - from).normalized(), HURT)])


# ================================================================ a frame

func _runs(dt: float) -> void:
	var c: Vector2i = place.dug.tile(walk.pos.x, walk.pos.z)
	var in_it: bool = place.down_in(walk.pos)
	if not _in and in_it:
		_in = true
		goal("Search the trench")
		mark("in")
	if carries:
		_carried(dt)
	_overheard(c)
	rescue.tick(dt)
	_flyer.tick(dt)
	_music(dt)
	if at_mark == "in" and in_it and c.y >= 7 and c.y <= 12 and once("gunship"):
		_flies_over()
	if past("narrow") and not past("ladders") and in_it and c.x >= 41 and c.x <= 43 and c.y >= 5 and c.y <= 10 and once("over"):
		_commandos()
	if past("ladders") or crossed:
		_on_the_plain(dt)
	if crossed and at_mark == "ladders" and in_it and c == PIT:
		mark("plain")
	if in_it and c.x == 30 and c.y <= -7:
		if crossed and RunStory.get_of("map", false):
			if once("mine"):
				_goes_down()
		elif clock > _stops_at:
			_stops_at = clock + 12.0
			say("rook", "Not without knowing where it goes.")
			if crossed:
				goal(_task_now())
				after(4.0, func() -> void: say("rook", "They'd have a map in the command dugout."))


var _stops_at := 0.0

## Their gunship crosses the trench while there's nobody in it but the dead.
func _flies_over() -> void:
	var p := Vector2(walk.pos.x, walk.pos.z)
	_flyer.comes([p + Vector2(-22, 72), p + Vector2(-9, 17), p + Vector2(4, -10), p + Vector2(16, -74)])


func _music(dt: float) -> void:
	var on := squads.values().any(func(s: RunSquad) -> bool: return not s.asleep and s.left() > 0)
	_over = 0.0 if on else _over + dt
	if on and army != null and army.music:
		army.music = false
		army.hush()
	if on and not _fights:
		_fights = true
		Sfx.music(MUSIC, MUSIC_DB, 0.8)
	elif _fights and _over > AFTER:
		_fights = false
		Sfx.let_go(6.0)
		Sfx.music("")


## What they say when they think they're alone.
func _overheard(c: Vector2i) -> void:
	var talk := func(who: String, near: Vector3, far: float) -> bool:
		return squads.has(who) and (squads[who] as RunSquad).asleep and walk.pos.distance_to(near) < far
	if talk.call("pile", place.mid(Vector2i(40, 35)), 9.5) and once("heard pile"):
		for l: String in ["Somebody shouted.", "They are all dead.", "Then it was not them."]:
			say("b1", l)
	if talk.call("cook", place.mid(Vector2i(34, 37)), 7.5) and past("pile") and once("heard cook"):
		for l: String in ["Do I look like a clone?", "No.", "What if I wave?", "Try it."]:
			say("b1", l)
	for n in ["pile", "cook"]:
		if _said.has("heard " + n) and squads.has(n) and not (squads[n] as RunSquad).asleep and once("cut off " + n):
			hud.hush()


func _shouts() -> void:
	_shouted = true
	say("rook", "Friendly! One man, coming in!", true)
	noise_at(walk.pos, 3.0)
	after(5.5, func() -> void:
		if not _in:
			goal("Search the trench"))


func _hints() -> void:
	if not _in and not _shouted and walk.pos.x < 41.5 and clock > 4.0:
		hud.prompt("E", "Shout")
	elif crossed and army != null and not walk.low and place.stands(walk.pos.x, walk.pos.z, walk.pos.y) > -1.2 and at_mark == "ladders":
		hud.prompt("Space", "Get down")
	elif not _leaned and _said.has("heard pile") and squads.has("pile") and (squads.pile as RunSquad).asleep:
		_leaned = absf(walk.lean) > 0.4
		hud.prompt("Q / E", "Lean")
	else:
		super()


func _presses(now: bool, down := false, dt := 0.0) -> void:
	super(now, down, dt)
	if now and not _pressed and not _in and not _shouted and walk.pos.x < 41.5:
		_shouts()
		_pressed = true


func _goes_down() -> void:
	_busy = true
	hud.hush()
	await hud.fade_out(1.1)
	if not ended:
		finish(takes_along())
