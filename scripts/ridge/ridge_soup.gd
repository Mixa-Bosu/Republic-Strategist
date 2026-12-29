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
const RESTS := 0.99              ## ... and the can stands
const IDLES := {"mutter": "walk/one_hip", "dibs": "bored", "bump": "unarmed_idle", "snag": "walk/belt", "lobe": "walk/at_ease_front", "fives": "unarmed_idle"}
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
var _drop := {}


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
	var h: Vector3 = place.holes[k]
	var on := Vector3(h.x - RESTS, 0, h.z + 0.05)
	on.y = place.lie(on.x, on.z)
	var stand := Vector3(h.x - STANDS, 0, h.z + 0.02)
	you.sprint = false
	you.want = Vector3.ZERO
	you.work({"at": stand, "face": h, "point": on + Vector3.UP * 0.35, "secs": 9999.0, "kneel": true, "lean": 0.05})
	for who: String in MEN[k]:
		var m: RidgeHoleMan = men[who]
		m.faces = atan2(-1.0, 0.18 if who == MEN[k][0] else -0.18)
		m.gaze = you.rig
	# (from behind his shoulder, down there with him: their faces, and the last of the light on them)
	look_from(Vector3(h.x - 2.55, on.y + 1.30, h.z + 2.35), Vector3(h.x - 0.42, on.y + 0.42, h.z + 0.02), 37.0, 1.5)
	var tw := create_tween()
	tw.tween_interval(1.25)
	tw.tween_callback(func() -> void: you.puts_can(Transform3D(Basis(Vector3.UP, 0.7), on)))
	call("_at_" + k, on)


## His mug goes to the can and comes back full.
func _filled(who: String, on: Vector3) -> Callable:
	return func() -> void:
		var m: RidgeHoleMan = men[who]
		m.gets_mug()
		m.out_at = on + Vector3(0.13, 0.33, 0.10 * signf(m.rig.position.z - on.z))
		m.mug_to = "out"
		var tw := create_tween()
		tw.tween_interval(1.15)
		tw.tween_callback(func() -> void: m.mug_to = "chest")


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
	talk([1.3, ["rook", "Soup."], _filled("mutter", on), 0.3, ["mutter", MUMBLE, {"voice": ""}], ["rook", "What?"], ["mutter", MUMBLE, {"voice": ""}], _filled("dibs", on), ["rook", "Speak up, Mutter."],
		["dibs", "He says is it hot."], ["rook", "No."], _drinks("mutter"), _chuckles("dibs"), 0.5, ["dibs", "I've got one about cold soup."], _chuckles("dibs"), 0.7, ["dibs", "No, wait. You'll like this one."],
		_chuckles("dibs"), 1.3, ["rook", "Tell me on the way back, Dibs."], _drinks("dibs")], _goes_on)


func _at_four(on: Vector3) -> void:
	talk([1.3, _filled("snag", on), ["snag", "I knew it was you."], ["rook", "You fired twice."], ["snag", "The second time I knew."], _filled("bump", on), 0.9, _knocks, ["bump", "Sorry."], ["snag", "That was my soup."], ["bump", "Sorry."],
		_drinks("snag"), 0.5, ["rook", "Is it always like this?"], ["snag", "It's worse in the dark."], 0.2, ["bump", "...Sorry."]], _goes_on)


## Bump's elbow, Snag's mug.
func _knocks() -> void:
	var s: RidgeHoleMan = men["snag"]
	var b: RidgeHoleMan = men["bump"]
	b.faces += 0.55
	s.clip("melee/react_left", 0.12)
	Sfx.play_at("armour_move_1", s.rig, -4.0)
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void: b.faces -= 0.55)


func _at_five(on: Vector3) -> void:
	talk([1.3, ["lobe", "You're late."], _filled("lobe", on), ["rook", "You heard me coming."], ["lobe", "I heard you put the lid on."], _filled("fives", on), 0.3, ["rook", "Who's this?"], ["lobe", "New man. Came up on Tuesday."],
		["fives", "Fives-Two."], ["rook", "That's a call sign."], ["fives", "It's all I've got so far."], _drinks("lobe"), 0.3, ["lobe", "Mind the water there. He's been in it twice."], 0.5, ["fives", "Does anything ever happen out here?"],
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
	you.reach("l", you._free_arm, 0.4)


# ================================================================ Bump, out for a walk

## Where he is until you come: past the fourth stake, looking at something that
## isn't there.
func _bump_out() -> void:
	var way: PackedVector2Array = place.ways["four"]
	var r := RidgeMen.make(place, "bump", {"helmet": false, "mud": 0.8})
	r.position = Vector3(way[3].x + 0.7, place.lie(way[3].x + 0.7, way[3].y + 0.4), way[3].y + 0.4)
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
			bump.go([way[4] + Vector2(0.5, -0.6), Vector2(h.x - 1.30, h.z - 0.9)], PI * 0.5)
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
