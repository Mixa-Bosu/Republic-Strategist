class_name RidgeSoup
extends RidgeWalk
## Last light. Private Rook takes a can of soup out along the wire: Hole Three,
## Four, Five, two men in each. It's the only time one sees their faces, and he
## (you) learns the way he goes again that night in the dark.
##
## begin({"at": n}): from hole n on (0: from the trench).

const HOLES := ["three", "four", "five"]
const MEN := {"three": ["mutter", "dibs"], "four": ["bump", "snag"], "five": ["lobe", "fives"]}
const STANDS := 1.46             ## metres west of the middle of a hole that he kneels
const RESTS := 1.10              ## ... and the can stands
const IDLES := {"mutter": "walk/one_hip", "dibs": "bored", "bump": "unarmed_idle", "snag": "walk/belt", "lobe": "walk/at_ease_front", "fives": "unarmed_idle"}
## Where one sees them from: [from, at (both from the middle of the hole, at the
## height of the can's foot), degrees]. It changes only between two lines.
const SHOTS := {
	"behind": [Vector3(-2.55, 1.30, 2.35), Vector3(-0.42, 0.42, 0.02), 37.0],     # past his shoulder: their faces, and the last of the light on them
	"second": [Vector3(-0.44, 0.88, -0.78), Vector3(0.12, 0.62, 0.62), 40.0],     # the one on the right, from beside Rook's knee
	"bags": [Vector3(-0.55, 0.32, 2.50), Vector3(-0.42, 0.62, -0.10), 40.0],      # low along the bags
	"inside": [Vector3(1.35, 0.80, 0.10), Vector3(-1.20, 0.66, -0.06), 46.0],     # up at Rook, over their shoulders
	"front": [Vector3(2.30, 0.62, 0.35), Vector3(-0.50, 0.60, -0.10), 40.0],      # from out where they look, Rook between the two
	"mugs": [Vector3(-1.95, 0.98, 1.55), Vector3(-0.52, 0.35, 0.42), 34.0],       # over the boards at what they have in their hands
}
const FIRST := {"three": "behind", "four": "bags", "five": "inside"}
const HELD_OUT := 1.72           ## seconds till a mug goes back from the can
const COMES := [Vector3(-0.44, 0, 0.14), Vector3(-0.44, 0, 0.42)]    ## where they stand to get their soup (from the middle of the hole)
const SPLASH := 40               ## drops out of a mug that's knocked over
const ELBOW := 0.10              ## metres from the joint of an elbow to a mug it knocks against
const NEAR := 2.3
const PACES := 7.6               ## metres, as far as a helmet's comms go in this

var at := 0                      ## which hole is next
var men := {}                    ## who: RidgeHoleMan
var sgt: TrooperRig
var sgt_body: CrewBody
var bump: VetFieldsMan           ## he's out for a walk when you come
var _met_bump := 0               # 0 not yet, 1 walking, 2 he's walked into you, 3 back in his hole
var _said := {}
var _fx: BattleFx
var _near := false
var _stop := 0.0
var _bump_hands := CrewHands.new()
var _hole := ""                  # where the soup is just now
var _eyes := ""                  # and whom Rook looks at there
var _drop := {}
var _knock := -1.0               # seconds since Bump turned round with his elbow out, -1: it's over
var _spilt: Array = []           # drops of soup on their way down: [MeshInstance3D, metres a second, radius, seconds till it's out of the mug]


func set_up(called := "ridge", w := ["dusk"]) -> void:
	super(called, w)


func begin(what := {}) -> void:
	super(what)
	if place == null:
		set_up()
	at = clampi(int(what.get("at", 0)), 0, 2)
	_fx = BattleFx.new()
	place.add_child(_fx)
	var way: PackedVector2Array = place.ways["three"]
	var from: Vector2 = way[0] + Vector2(0.15, 1.15)
	var to := way[1]
	if at > 0:
		var h: Vector3 = place.holes[HOLES[at - 1]]
		from = Vector2(h.x - 1.6, h.z + 2.6)
		to = (place.ways[HOLES[at]] as PackedVector2Array)[0]
	var d := (to - from).normalized()
	_enter(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(from.x, 0, from.y)), {"mud": 0.7})
	you.takes_can(RidgeKit.can(place, place))
	for k: String in HOLES:
		for i in 2:
			if k == "four" and i == 0 and at <= 1:
				continue
			_in_hole(k, i)
	if at <= 1:
		_bump_out()
	_sergeant()
	settle()
	hud.goal(["Follow the wire", "Find Hole Four", "Find Hole Five"][at])
	hud.fade_in(1.6)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if at == 0:
		_sends_off()
	else:
		busy = false


func _floor(k: String) -> float:
	var h: Vector3 = place.holes[k]
	return place.lie(h.x, h.z)


## In his hole, looking out into the fog.
func _in_hole(k: String, i: int) -> RidgeHoleMan:
	var h: Vector3 = place.holes[k]
	var who: String = MEN[k][i]
	var m := RidgeHoleMan.new(place, who, Vector3(h.x + 0.12, _floor(k), h.z + (-0.72 if i == 0 else 0.72)), PI * 0.5 + (0.25 if i == 0 else -0.25), {"idle": IDLES[who]})
	men[who] = m
	rigs[who] = m.rig
	return m


func _sergeant() -> void:
	sgt = RidgeMen.make(place, "sgt", {"helmet": false})
	var c: Vector3 = place.at(place.OUT)
	sgt.position = Vector3(c.x + 0.1, place.lie(c.x + 0.1, c.z + 0.4), c.z + 0.4)
	sgt.rotation.y = atan2(you.pos.x - sgt.position.x, you.pos.z - sgt.position.z)
	sgt.play_anim("walk/folded", 0.0, 1.0)
	sgt_body = CrewBody.on_rig(sgt)
	sgt_body.upright = true
	rigs["sgt"] = sgt


func _sends_off() -> void:
	busy = true
	var p := you.pos
	you.turn_to = sgt.position
	you.yaw = atan2(sgt.position.x - p.x, sgt.position.z - p.z)
	you.look = sgt.position + Vector3.UP * 1.65
	settle(4)
	# (over the sergeant's shoulder, up at him with his can)
	var to := ((p - sgt.position) * Vector3(1, 0, 1)).normalized()
	look_from(sgt.position - to * 1.15 + Vector3(to.z, 0, -to.x) * 0.52 + Vector3.UP * 1.78, p + Vector3(0, 1.0, 0) + Vector3(to.z, 0, -to.x) * 0.35, 40.0, 0.01)
	talk([0.9, ["sgt", "Three holes. Six men. One can."], ["rook", "Which way?"], ["sgt", "Follow the wire. It's the only thing out there that goes anywhere."], 0.2], func() -> void:
		you.turn_to = null
		eye.yaw = deg_to_rad(-78.0)
		back(1.2)
		busy = false)


# ================================================================ every frame

func _part(dt: float) -> void:
	for m: RidgeHoleMan in men.values():
		m.tick(dt)
	if sgt_body != null:
		sgt_body.gaze = you.head_at()
	_bump(dt)
	_knocking(dt)
	_drops(dt)
	var near := false
	if at < 3 and not busy:
		var h: Vector3 = place.holes[HOLES[at]]
		var d := Vector2(you.pos.x - h.x, you.pos.z - h.z).length()
		near = d < NEAR + 0.6 and (at != 1 or men.has("bump"))
		_on_the_way(d)
	if near:
		hud.prompt("E", "Hand out the soup")
		if _use:
			_use = false
			hud.prompt()
			_hands_out(HOLES[at])
	elif not busy and clock < 24.0 and at == 0 and not _said.has("ran"):
		hud.prompt("Shift", "Hurry")
		if you.sprint:
			_said["ran"] = true
	else:
		hud.prompt()


func _once(k: String) -> bool:
	if _said.has(k):
		return false
	_said[k] = true
	return true


## What happens between one hole and the next.
func _on_the_way(d: float) -> void:
	match at:
		0:
			if Vector2(you.pos.x - sgt.position.x, you.pos.z - sgt.position.z).length() > PACES and _once("comms"):
				Sfx.play("radio_open", -10.0, 0.05)
				talk([["sgt", "And Rook. Comms only go ten paces in this, so whatever you do, don't—", {"radio": true, "stay": 0.0}], func() -> void: Sfx.play("radio_static", -14.0, 0.0, 1.0),
					["", "...", {"radio": true, "stay": 0.5, "voice": ""}], ["rook", "Don't what?"], 1.2, ["rook", "...Sergeant?"]])
			elif d < 11.0:
				_looks("mutter", false)
		1:
			if d < 17.0 and not talking() and _once("shots"):
				_snag_fires()
		2:
			if d < 17.0 and not talking() and _once("hears"):
				rigs["lobe_far"] = rigs["lobe"]
				talk([["lobe", "Soup."], ["fives", "Where?"], ["lobe", "Third stake. He's got the brown one."]])


func _looks(who: String, at_you := true) -> void:
	if men.has(who):
		(men[who] as RidgeHoleMan).gaze = you.rig if at_you else null


## Two shots over your head. Nobody looks up any more, and Rook doesn't either.
func _snag_fires() -> void:
	var m: RidgeHoleMan = men["snag"]
	var a := m.rig.global_position + Vector3(-0.5, 1.45, 0.1)
	var b := you.pos + Vector3(-9.0, 3.3, 1.4)
	for i in 2:
		var tw := create_tween()
		tw.tween_interval(0.05 + i * 0.34)
		tw.tween_callback(func() -> void:
			var to := b + Vector3(0, 0.25 * i, 0.9 * i)
			Sfx.play_from("blaster_clone", place, a, 0.0, 0.06)
			SoiKit.bolt(place, a, to, Color("4aa8ff"))
			place.mist.flash(a, 0.5, 0.25, Color(0.45, 0.65, 1.0)))
	talk([1.1, ["rook", "It's the soup, Snag."], 0.3, ["snag", "Thought I saw something."]])


# ================================================================ at a hole

func _hands_out(k: String) -> void:
	busy = true
	_hole = k
	_eyes = MEN[k][0]
	var h: Vector3 = place.holes[k]
	var on := Vector3(h.x - RESTS, 0, h.z + 0.24)
	on.y = place.lie(on.x, on.z)
	var stand := Vector3(h.x - STANDS, 0, h.z + 0.02)
	you.sprint = false
	you.want = Vector3.ZERO
	you.work({"at": stand, "face": h, "point": _rook_sees.bind(on + Vector3.UP * 0.35), "secs": 9999.0, "kneel": true, "lean": 0.0})
	for who: String in MEN[k]:
		var m: RidgeHoleMan = men[who]
		m.faces = atan2(-1.0, 0.18 if who == MEN[k][0] else -0.18)
		m.gaze = you.rig
	_from(FIRST[k], 1.5 if FIRST[k] == "behind" else 0.01).call()
	var tw := create_tween()
	tw.tween_interval(1.25)
	tw.tween_callback(func() -> void: you.puts_can(Transform3D(Basis(Vector3.UP, 0.35), on)))
	call("_at_" + k, on)


## (For talk().)
func _from(shot: String, secs := 0.01) -> Callable:
	return func() -> void:
		var h: Vector3 = place.holes[_hole]
		var o := Vector3(h.x, place.lie(h.x - RESTS, h.z + 0.05), h.z)
		look_from(o + (SHOTS[shot][0] as Vector3), o + (SHOTS[shot][1] as Vector3), SHOTS[shot][2], secs)
		closes_in(0.08)


## Everybody there looks at the one who has the word, and he at whoever he says
## it to: the "to" of a line, else at Rook.
func _says(e: Array) -> void:
	super(e)
	if _hole == "" or not (_who == "rook" or men.has(_who)):
		return
	var to := String((e[2] as Dictionary).get("to", "rook")) if e.size() > 2 else "rook"
	if _who != "rook":
		_eyes = _who
	elif men.has(to):
		_eyes = to
	for who: String in MEN[_hole]:
		var m: RidgeHoleMan = men[who]
		m.gaze = rigs[to if who == _who else _who]
		if who != _who and randf() < 0.5:
			m.body.listens()


## What they say doesn't hang in front of his head, in the places one sees them from here.
func _hang(dt: float) -> void:
	words.off = Rect2()
	var head := you.part("head") + Vector3.UP * 0.08 + you.fore() * 0.06
	if _hole != "" and _shot_k > 0.5 and not cam.is_position_behind(head):
		var k := maxf(hud.scale.x, 0.01)
		var p := cam.unproject_position(head) / k
		var r := cam.unproject_position(head + cam.global_basis.x * 0.17).distance_to(cam.unproject_position(head)) / k
		words.off = Rect2(p - Vector2(r, r * 1.15), Vector2(r, r * 1.15) * 2.0)
	super(dt)


## Rook's eyes: on what he's doing with the soup, else on whoever it is. (Bent
## over the can as he is, to look right down at it would break his neck.)
func _rook_sees(on_can: Vector3) -> Vector3:
	if not you._serves.is_empty() or not rigs.has(_eyes):
		return on_can + Vector3(0.52, 0.20, -0.08)
	return (rigs[_eyes] as TrooperRig).bone_pos("head")


## (For talk().) His left hand goes along with it, and he leans that way.
func _tells(who: String, secs: float, leans := 0.0) -> Callable:
	return func() -> void:
		var m: RidgeHoleMan = men[who]
		m.tells(secs)
		m.leans = leans


## His mug goes to the can and comes back full.
func _filled(who: String, on: Vector3) -> Callable:
	return func() -> void:
		var m: RidgeHoleMan = men[who]
		var i: int = MEN[_hole].find(who)
		m.gets_mug()
		m.out_at = on + Vector3(0.18, 0.33, [-0.12, -0.06][i])
		m.mug_to = "out"
		m.stands = _at_can(i)
		# (he who has his makes room)
		var other: RidgeHoleMan = men[MEN[_hole][1 - i]]
		if other.stands != other.home.origin:
			other.stands = _at_can(1 - i) + Vector3(0, 0, 0.28 if i == 0 else -0.28)
		var tw := create_tween()
		tw.tween_interval(maxf(you.till_free(), 0.01))
		tw.tween_callback(you.ladles.bind(m.mug))
		tw.tween_interval(RidgeWalker.LADLES[1] + 0.04)
		tw.tween_property(m, "full", 1.0, 0.32)
		tw.tween_interval(HELD_OUT - RidgeWalker.LADLES[1] - 0.36)
		tw.tween_callback(func() -> void: m.mug_to = "chest")
		if _hole != "four":        # (Bump and Snag are still at it as he turns round)
			tw.tween_interval(0.25)
			tw.tween_callback(func() -> void: m.stands = m.home.origin)


## (For talk().) It doesn't go on before everybody has his soup who has held his
## mug out: one can click the lines away faster than Rook ladles.
func _served() -> void:
	if not you._serves.is_empty() or MEN[_hole].any(func(who: String) -> bool: return men[who].mug_to == "out"):
		_lines.push_front(_served)
		_lines.push_front(0.05)


func _at_can(i: int) -> Vector3:
	var h: Vector3 = place.holes[_hole]
	return Vector3(h.x, men[MEN[_hole][i]].home.origin.y, h.z) + (COMES[i] as Vector3)


func _drinks(who: String) -> Callable:
	return func() -> void:
		var m: RidgeHoleMan = men[who]
		m.mug_to = "lips"
		var tw := create_tween()
		tw.tween_interval(2.4)
		tw.tween_callback(func() -> void: m.mug_to = "chest")


func _chuckles(who: String) -> Callable:
	return func() -> void:
		(men[who] as RidgeHoleMan).body.chuckle()
		Voice.grunt(RidgeSet.voice(who), "chuckle", {"at": rigs[who]})


const MUMBLE := "[i](He says something. Nobody gets it.)[/i]"

func _at_three(on: Vector3) -> void:
	talk([1.3, ["rook", "Soup."], _filled("mutter", on), 0.3, ["mutter", MUMBLE, {"voice": ""}], ["rook", "What?"], ["mutter", MUMBLE, {"voice": ""}], _served, _filled("dibs", on), ["rook", "Speak up, Mutter."],
		["dibs", "He says is it hot."], ["rook", "No.", {"to": "mutter"}], _served, _from("second"), _drinks("mutter"), _chuckles("dibs"), 0.5, _tells("dibs", 2.2, 5.0), ["dibs", "I've got one about cold soup."], _chuckles("dibs"), 0.7, _tells("dibs", 2.6, 7.0), ["dibs", "No, wait. You'll like this one."],
		_chuckles("dibs"), 1.3, _from("behind"), _tells("dibs", 0.0), ["rook", "Tell me on the way back, Dibs.", {"to": "dibs"}], _drinks("dibs")], _goes_on)


func _at_four(on: Vector3) -> void:
	talk([1.3, _filled("snag", on), ["snag", "I knew it was you."], ["rook", "You fired twice.", {"to": "snag"}], _served, _filled("bump", on), ["snag", "The second time I knew."], _served, _from("mugs"), 0.45, _knocks, _knocked, 0.6, ["bump", "Sorry.", {"to": "snag"}], _tells("snag", 1.6), ["snag", "That was my soup.", {"to": "bump"}], ["bump", "Sorry.", {"to": "snag"}],
		_rights, _from("behind"), _drinks("bump"), 0.5, ["rook", "Is it always like this?", {"to": "snag"}], ["snag", "It's worse in the dark."], 0.2, ["bump", "...Sorry."]], _goes_on)


## Bump has his soup and turns round to go, with his eyes on it and his elbow
## out: into the mug that Snag is just about to drink from.
func _knocks() -> void:
	var s: RidgeHoleMan = men["snag"]
	var b: RidgeHoleMan = men["bump"]
	s.mug_to = "lips"
	s.gaze = you.rig
	b.elbow_out = true
	b.stares = b.mug
	b.faces -= 1.0
	_knock = 0.0


func _knocking(dt: float) -> void:
	if _knock < 0.0:
		return
	_knock += dt
	var s: RidgeHoleMan = men["snag"]
	var b: RidgeHoleMan = men["bump"]
	if b.rig.bone_pos("l_fore").distance_to(s.mug.global_transform * Vector3(0, 0.045, 0)) > ELBOW and _knock < 0.7:
		return
	_knock = -1.0
	_spills(s.mug.global_transform * Vector3(0, 0.08, 0), s.rig.global_basis.orthonormalized())
	s.jolted(Vector3(0.08, 0, 0.55))
	s.stands += Vector3(0.04, 0, 0.10)
	Sfx.play_at("spoon_bowl", s.rig, -4.0, 0.05, 0.62)
	Sfx.play_at("armour_move_1", s.rig, -4.0)
	Sfx.play_at("water_splash", s.rig, -10.0, 0.05, 1.3)
	b.stands = b.home.origin
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		# (he looks round for what that was)
		b.elbow_out = false
		b.stares = null
		b.faces += 1.5)
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void: s.stares = null)


## (For talk().) It goes on once he has.
func _knocked() -> void:
	if _knock >= 0.0:
		_lines.push_front(_knocked)
		_lines.push_front(0.01)


## (For talk().) His mug's the right way up again, with nothing in it.
func _rights() -> void:
	men["snag"].mug_to = "chest"


## A mug of soup, out of it at `at_`. `his`: the way he stands who had it.
func _spills(at_: Vector3, his: Basis) -> void:
	var soup := ((you.can.get_meta("ladle") as Node3D).get_meta("soup") as MeshInstance3D).material_override
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	for i in SPLASH:
		var n := MeshInstance3D.new()
		n.mesh = ball
		n.material_override = soup
		n.visible = false
		n.position = at_ + his * Vector3(randf_range(-0.02, 0.02), 0, randf_range(-0.02, 0.02))
		place.add_child(n)
		# (most of it in one go, the rest after it and not so far)
		var u := i / float(SPLASH)
		var v := his * Vector3(0.75, 0.85, 1.05) * lerpf(1.15, 0.45, u) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.25, 0.35), randf_range(-0.3, 0.3)) * (0.5 + 0.6 * u)
		_spilt.append([n, v, lerpf(0.012, 0.0035, sqrt(u)) * randf_range(0.8, 1.2), 0.13 * u * u + 0.01])


## The drops: drawn out the way they fly, and flat where they land.
func _drops(dt: float) -> void:
	for e: Array in _spilt:
		var n: MeshInstance3D = e[0]
		e[3] = float(e[3]) - dt
		if float(e[3]) > 0.0:
			continue
		var v: Vector3 = e[1]
		var r: float = e[2]
		v.y -= 9.8 * dt
		e[1] = v
		n.visible = true
		var to := n.position + v * dt
		var on: float = place.lie(to.x, to.z)
		if to.y < on + 0.005:
			n.transform = Transform3D(Basis.from_scale(Vector3(r * 2.2, 0.004, r * 2.2)), Vector3(to.x, on + 0.004, to.z))
			e[3] = INF
			continue
		var z := v.normalized()
		var x := Vector3.UP.cross(z).normalized() if absf(z.y) < 0.98 else Vector3.RIGHT
		n.transform = Transform3D(Basis(x * r, z.cross(x) * r, z * r * (1.0 + 0.9 * v.length())), to)
	if not _spilt.is_empty() and _spilt.all(func(e: Array) -> bool: return is_inf(e[3])):
		_spilt.clear()


func _at_five(on: Vector3) -> void:
	talk([1.3, ["lobe", "You're late."], _filled("lobe", on), ["rook", "You heard me coming."], ["lobe", "I heard you put the lid on."], _served, _filled("fives", on), 0.3, ["rook", "Who's this?", {"to": "lobe"}], _tells("lobe", 1.8), ["lobe", "New man. Came up two rotations ago."],
		_served, _from("second"), ["fives", "Fives-Two."], ["rook", "That's a call sign.", {"to": "fives"}], _tells("fives", 1.6), ["fives", "It's all I've got so far."], _drinks("lobe"), 0.3, _from("behind"), ["lobe", "Mind the water there. He's been in it twice."], 0.5, _from("front"), ["fives", "Does anything ever happen out here?", {"to": "lobe"}],
		_look_out, 1.9, ["lobe", "Soup."], 0.9], func() -> void:
			hud.fade_out(1.3)
			talk([1.5], func() -> void: _end({"how": "won"})))


func _look_out() -> void:
	for who in ["lobe", "fives"]:
		(men[who] as RidgeHoleMan).gaze = null
	(men["lobe"] as RidgeHoleMan).faces = PI * 0.5 - 0.7
	(men["fives"] as RidgeHoleMan).faces = -PI * 0.5 + 0.9


## Up, the can in his hand again, and on.
func _goes_on() -> void:
	for who: String in MEN[_hole]:
		men[who].gaze = you.rig
		men[who].leans = 0.0
		men[who].stands = men[who].home.origin
	_hole = ""
	you.lifts_can()
	at += 1
	reached.emit({"at": at})
	you.job["secs"] = 0.01
	_after_work()
	back(1.3)
	hud.goal(["Follow the wire", "Find Hole Four", "Find Hole Five"][mini(at, 2)])
	var way: PackedVector2Array = place.ways[HOLES[mini(at, 2)]]
	var to := way[1] - Vector2(you.pos.x, you.pos.z)
	eye.yaw = atan2(-to.x, -to.y)
	var had := at
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		busy = false
		if had == 1:
			_chuckles("dibs").call()
			for who in ["mutter", "dibs"]:
				men[who].gaze = null
				men[who].faces = PI * 0.5)


## (SoiMan gives both his hands back when he's done with something. One of them has the can.)
func _after_work() -> void:
	while you.busy():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	you.reach("r", you._on_handle, 0.02)
	you.let_hand("l")


# ================================================================ Bump, out for a walk

## Where he is until you come: at the third stake from his hole, looking at something that
## isn't there.
func _bump_out() -> void:
	var way: PackedVector2Array = place.ways["four"]
	var r := RidgeMen.make(place, "bump", {"helmet": false, "mud": 0.8})
	r.position = Vector3(way[-3].x + 0.7, place.lie(way[-3].x + 0.7, way[-3].y + 0.4), way[-3].y + 0.4)
	r.rotation.y = PI * 0.5
	rigs["bump"] = r
	bump = VetFieldsMan.new(r, func(p: Vector2) -> float: return place.lie(p.x, p.y))
	bump.gait = "stroll"
	bump.play("walk/hips", 0.0)
	_met_bump = 0


func _bump(dt: float) -> void:
	if bump == null:
		return
	var r := bump.rig
	if not _drop.is_empty():
		_into_hole(dt)
		return
	bump.tick(dt)
	var d := Vector2(r.position.x - you.pos.x, r.position.z - you.pos.z)
	match _met_bump:
		0:
			bump.look(r.position + Vector3(6, 2.2, 5))
			if at == 1 and d.length() < 6.5 and _said.has("shots") and not talking():
				_met_bump = 1
		1:
			# (to where you are, his head still turned the other way)
			var to := Vector2(you.pos.x, you.pos.z) + Vector2(you.vel.x, you.vel.z) * 0.3
			if bump.doing == VetFieldsMan.STAY or bump.way.is_empty() or bump.way[-1].distance_to(to) > 0.5 and bump.doing == VetFieldsMan.WALK:
				bump.way = PackedVector2Array([Vector2(r.position.x, r.position.z), to])
				bump.total = bump.way[0].distance_to(to)
				bump.gone = 0.0
				bump._face = NAN
				bump.doing = VetFieldsMan.WALK
			bump.look(r.position + Vector3(6, 2.0, 5))
			if d.length() < 0.62:
				_met_bump = 2
				_collide(d)
		2:
			pass


func _collide(d: Vector2) -> void:
	busy = true
	you.shove = Vector3(-d.x, 0, -d.y).normalized() * 1.1
	Sfx.play_from("armour_move_1", place, you.chest(), -2.0, 0.1)
	bump.speed = 0.0
	bump.doing = VetFieldsMan.STAY
	bump.play("gest/idle_neutral", 0.25)
	# (they give each other a step's room)
	var off := bump.rig.position + Vector3(d.x, 0, d.y).normalized() * 0.42
	off.y = place.lie(off.x, off.z)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(bump.rig, "position", off, 0.42)
	bump.bow(9.0, 0.3)
	bump.look(you.head_at())
	you.look = bump.rig.position + Vector3.UP * 1.7
	you.turn_to = bump.rig.position
	var mid := (you.pos + bump.rig.position) * 0.5
	var side := Vector3(-d.y, 0, d.x).normalized()
	side = side if side.dot(cam.global_position - mid) > 0.0 else -side
	look_from(mid + side * 2.7 + Vector3.UP * 1.62, mid + Vector3.UP * 1.38, 42.0, 0.55)
	talk([0.35, ["bump", "Sorry."], func() -> void:
		bump.bow(0.0, 0.5)
		bump.face_at(you.pos), 0.3, ["rook", "It's this way, Bump."], ["bump", "I was just coming back."], 0.1], func() -> void:
			you.turn_to = null
			busy = false
			back(0.9)
			var h: Vector3 = place.holes["four"]
			bump.pace = 1.9
			bump.look(Vector3.INF)
			var way: PackedVector2Array = place.ways["four"]
			bump.go([way[-2] + Vector2(0.5, -0.6), Vector2(h.x - 1.30, h.z - 0.9)], PI * 0.5)
			_met_bump = 3
			_wait_for_drop())


func _wait_for_drop() -> void:
	while is_inside_tree() and bump != null and bump.busy():
		await get_tree().process_frame
	if not is_inside_tree() or bump == null:
		return
	var h: Vector3 = place.holes["four"]
	_drop = {"t": 0.0, "from": bump.rig.position, "to": Vector3(h.x + 0.12, _floor("four"), h.z - 0.72)}
	bump.body.afloor = true
	bump.rig.play_part("rescue/kneel_by", 0.25, 1.35, 0.25, 1.4)


## Off the lip into his hole: a hand down, and he's in.
func _into_hole(dt: float) -> void:
	_drop.t += dt
	var u := clampf(float(_drop.t) / 0.85, 0.0, 1.0)
	var a: Vector3 = _drop.from
	var b: Vector3 = _drop.to
	var p := a.lerp(b, smoothstep(0.1, 0.95, u))
	p.y = lerpf(a.y, b.y, pow(smoothstep(0.28, 0.95, u), 1.4))
	bump.rig.position = p
	if u < 1.0:
		return
	_drop = {}
	Sfx.play_from("hit_ground_2", place, b, -14.0)
	bump.rig.queue_free()
	bump = null
	var m := _in_hole("four", 0)
	if at == 1:
		m.gaze = null
	if not talking():
		talk([0.2, ["bump", "Sorry."], ["snag", "That was my foot."]])


func later() -> Array:
	return super() + [CineKit.shader_mat(LiveSet.PANE, {})]
