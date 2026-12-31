class_name RidgeMedic
extends RidgeWalk
## Back in the trench with Fives-Two: they lay him down by the set, the
## sergeant has a look at him, and the line to command is dead. Somebody has to
## go for a medic. You are Private Rook: you try the line, take your rifle,
## cover him up, and climb out over the back wall.
##
## begin({"at": n, "sgt": "hurt", "kit": [..]}): 0 as he carries him in, 1 he has
## been looked at, 2 the line is dead, 3 he has his kit. sgt: how the sergeant
## came out of the fight, else it's what the story knows (RunStory). kit: which
## of "rifle" and "blanket" are done.
##
## A sergeant with a cut leg sits by the wall and holds the lantern; then it's
## Rook who feels for the wound.

const GOALS := ["", "Call command", "Get your kit", "Climb out"]
const BRIGHT := 1.5              ## so much more light down here than out on the wire
const LIES := Vector2(-29.34, 0.90)       ## his hips on the boards, his head to the south
const BOARD := Vector2(-29.44, 0.90)      ## and the board they lie on
const POST := Vector2(-28.90, -1.61)      ## the line to command hangs here
const BACK := Vector2(-30.47, 5.05)       ## the ladder on the back wall
const CRATE := Vector2(-29.19, 3.55)
const RIFLE := Vector2(-28.40, -0.62)
const LONG_ONE := Vector2(-30.24, -0.12)   ## and the one he had with him out there
const PEG := Vector3(-28.42, 1.44, 1.60)  ## where the blanket hangs (y over the floor)
const CASE := Vector2(-29.17, 5.10)       ## the box of detonators, on its three crates
const STANDS := Vector2(-30.22, 0.24)     ## his own rifle, while he kneels by Fives-Two
const NEAR := 1.35
const MEETS := Vector2(-29.82, 4.58)      ## you, when he gives you what he has
## How he holds things (his own space, his right hand): [palm, fingers, palm way, shut, elbow].
const KEEPS := [Vector3(-0.27, 1.07, 0.38), Vector3(0.20, 0.12, 0.97), Vector3(0.75, 0.62, -0.25), 0.40, Vector3(-0.8, -0.6, -0.15)]
const GIVES := [Vector3(-0.17, 1.14, 0.52), Vector3(0.06, 0.05, 0.99), Vector3(-0.40, 0.90, -0.10), 0.40, Vector3(-0.8, -0.6, -0.1)]
const OFFERS := [Vector3(-0.17, 1.13, 0.49), Vector3(0.10, 0.06, 0.99), Vector3(-0.16, 0.98, -0.06), 0.42, Vector3(-0.8, -0.6, -0.1)]
const CALLS := Vector2(-29.50, -1.55)     ## where you stand to use the handset
const BY_BACK := Vector2(-29.82, 5.54)    ## and the sergeant, by the back ladder

const LANTERN := 0.27            ## how high it is that he holds the lantern by

signal ticked(dt: float)

var at := 0
var hurt := false                ## one of them got to the sergeant in the trench
var kit: Array = []
var dress: RidgeTrenchDress
var sgt: TrooperRig
var sman: VetLiftMan             ## the sergeant's hands, his boots, where he looks
var sgt_hurt: RidgeHurt
var fives: TrooperRig
var lying: RidgeLying
var acts: VetFieldsMan           ## Rook where he uses his hands (held)
var kneels: VetLiftMan           ## ... and by Fives-Two with the blanket (held)
var carry: VetFieldsCarry
var line: RidgeMedicKit.Line     ## the handset on the post
var lantern := {}                ## the one he carries about
var cover: RidgeCover            ## the army blanket
var rifle: Node3D
var long_one: Node3D            ## the rifle he came back with, once he has put it down
var glove: RidgeBlood            ## on whoever looks at him
var writer: RidgeWriter
var paper: Node3D                ## what he has written, folded
var bombs := {}                  ## the last two: "l", "r", by the hand that takes it
var sgt_looks := Callable()      ## what a sergeant with a cut leg looks at
var _lamp_in := ""               # which of the sergeant's hands has it, "" none
var _said := {}


func set_up(called := "ridge", w := ["late"]) -> void:
	super(called, w)
	place.env.ambient_light_energy *= BRIGHT
	for l: DirectionalLight3D in place.find_children("*", "DirectionalLight3D", true, false):
		l.light_energy *= BRIGHT
	(place.lantern.light as OmniLight3D).shadow_opacity = 0.86
	_furnish()


func begin(what := {}) -> void:
	super(what)
	if place == null:
		set_up()
	at = clampi(int(what.get("at", 0)), 0, 3)
	hurt = String(what.get("sgt", "hurt" if RunStory.sergeant_hurt() else "fine")) == "hurt"
	kit = (what.get("kit", []) as Array).duplicate() if at == 2 else (["rifle", "blanket"] if at > 2 else [])
	_enter(_start(), {"gun": "dc15s", "mud": 1.0})
	RidgeMedicKit.two_places(you.rig)
	you.rig.slung_up = 0.15        # (off his belt)
	you.rig.gun_away = not "rifle" in kit
	you.empty = not "rifle" in kit
	you.pace = 0.86
	you.catches = 0.72
	eye.setup(cam, dress.for_the_eye())
	rifle.visible = not "rifle" in kit
	long_one.visible = at > 0
	_people()
	settle()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	busy = true
	match at:
		0:
			_carried_in()
		1:
			_by_the_post()
		2:
			_gets_ready()
		3:
			_gets_ready()


func _mark() -> void:
	reached.emit({"at": at, "sgt": "hurt" if hurt else "fine", "kit": kit.duplicate()})


## The blood on them, and the paper he writes on, are not there from the start.
func later() -> Array:
	return super() + [CineKit.shader_mat(RidgeBlood.SHADER, {}), RidgeMedicKit.paint()]


# ================================================================ the trench

func floor_y(p: Vector2) -> float:
	return place.floor_at.call(p)


func _on(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, floor_y(p) + up, p.y)


func _furnish() -> void:
	dress = RidgeTrenchDress.new().setup(place)
	# (Three's lamp is out: he has let go of the key for him)
	var three: RidgeKit.Lamp = place.radio.lamps[0]
	three.power = 0.0
	for m: Node in three.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh is QuadMesh:
			(m as MeshInstance3D).visible = false
	_lays_a_board()
	var back := _on(BACK)
	RidgeKit.ladder(place, place, back, Vector3(1, 0, 0), SoiKit.RUNG * 3.0)
	place.clear(back + Vector3(-0.1, 0, 0), 1.0)
	RidgeMedicKit.seat(place, _on(CRATE))
	place.boxes.append([Transform2D(0.0, CRATE), Vector2(0.27 + 0.2, 0.53 + 0.2)])
	bombs = RidgeMedicKit.case_of_two(place, _on(CASE))
	place.boxes.append([Transform2D(0.0, CASE), Vector2(0.22 + 0.2, 0.54 + 0.1)])
	line = RidgeMedicKit.Line.new()
	add_child(line)
	line.on_post(place, _on(POST, RidgeMedicKit.Line.HIGH), Vector3(-1, 0, 0))
	rifle = RidgeMedicKit.leans(place, "dc15s", _on(RIFLE), Vector3(0.30, 1.0, 0.06), Vector3(0.2, 0, 1))
	long_one = RidgeMedicKit.leans(place, "dc15a", _on(LONG_ONE), Vector3(-0.20, 1.0, -0.05), Vector3(-0.2, 0, 1))
	lantern = RidgeKit.lantern(place, place, 1.5, 5.5, true)
	cover = RidgeCover.make(place)
	RidgeMedicKit.peg(place, _peg())
	cover.hangs(_peg())


## One more duckboard where there was none, right in front of the set.
func _lays_a_board() -> void:
	var y := floor_y(BOARD)
	var b := TrenchView.one("duck_a")
	place.add_child(b)
	b.position = Vector3(BOARD.x, y - 0.072, BOARD.y)
	b.rotation.y = PI * 0.5
	var half := Vector2(0.42, 0.85)
	var was: Callable = place.floor_at
	place.floor_at = func(p: Vector2) -> float:
		var off := (p - BOARD).abs() - half
		var out := Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length()
		return maxf(float(was.call(p)), lerpf(float(was.call(p)), y + RidgeTrenchDress.TOP - 0.072, 1.0 - smoothstep(0.0, 0.10, out)))


## Down here there's no wire to follow, and nowhere to stray.
func _shuts() -> void:
	you.walk.walls = place.walls
	you.walk.boxes = place.boxes
	_keeps_off()


## Round the one who lies there, and round the other wherever he is by now.
func _keeps_off() -> void:
	var round_them := [[LIES, 0.34], [LIES + Vector2(0, 0.55), 0.30], [LIES - Vector2(0, 0.55), 0.28]]
	if sgt != null:
		for b: Array in [["pelvis", 0.26], ["l_foot", 0.14], ["r_foot", 0.14]]:
			var p := sgt.bone_pos(b[0])
			round_them.append([Vector2(p.x, p.z), b[1]])
	you.walk.circles = round_them


func _on_leash(w: Vector3, _dt: float) -> Vector3:
	return w


func _beside_it(w: Vector3) -> Vector3:
	return w


## He stays on his feet: there's nobody to hide from.
func _hand() -> Vector2:
	var h := super()
	you.crouched = false
	return h


func _start() -> Transform3D:
	var p: Vector2 = [Vector2(-29.75, -2.4), Vector2(-29.95, -0.5), Vector2(-29.7, -1.35), Vector2(-29.9, 0.6)][at]
	var yaw: float = [0.0, 0.6, 0.4, 0.0][at]
	return Transform3D(Basis(Vector3.UP, yaw), _on(p))


## In here the camera stays over the ground.
func _camera(dt: float) -> void:
	var c := cam.position
	var up := 0.85
	if not place.dug.has(place.dug.tile(c.x, c.z)):
		var off: float = place.dug.out_of(c.x, c.z)
		up = lerpf(0.25, 0.74 if c.x > you.pos.x else 0.52, smoothstep(0.0, 0.3, off)) if off < 9.0 else 0.4
	cam.position.y = maxf(c.y, place.bare(c.x, c.z) - (Trenches.DEEP if place.dug.has(place.dug.tile(c.x, c.z)) else 0.0) + up)
	super(dt)
	dress.looks_from(cam.position, you.pos)


# ================================================================ who is here

func _people() -> void:
	sgt = RidgeMen.make(place, "sgt", {"set": "loco" if hurt else "hub", "gun": "dc15s" if hurt else "", "mud": 0.9})
	rigs["sgt"] = sgt
	if hurt:
		RidgeHurt.dressing(sgt)
		sgt_hurt = RidgeHurt.new(sgt)
		sman = sgt_hurt.man
	else:
		sman = VetLiftMan.on_rig(sgt)
		sman.gives = 0.6
	sman.after.append(_lantern_goes)
	fives = RidgeMen.make(place, "fives", {"set": "hub", "mud": 1.0})
	rigs["fives"] = fives
	lying = RidgeLying.new(fives, _ground)


func _ground(p: Vector2) -> float:
	return floor_y(p)


## Rook as the scenes have him: `gun` on his back.
func _double(p: Vector3, yaw: float, gun: String) -> TrooperRig:
	var r := RidgeMen.make(place, "rook", {"set": "hub", "gun": gun, "mud": 1.0})
	RidgeMedicKit.two_places(r)
	r.position = p
	r.rotation.y = yaw
	r.on_back = true
	r.across = 1.0
	r.slung = 1.0
	r.play_anim("gest/idle_neutral", 0.0, 0.0)
	return r


## The lantern hangs from his fist, whatever that does.
func _lantern_goes() -> void:
	if _lamp_in == "":
		return
	(lantern.node as Node3D).global_transform = Transform3D(Basis(Vector3.UP, sgt.rotation.y), sman.palm(_lamp_in) + Vector3.DOWN * 0.034)


## Where a hand of his goes that holds the lantern out: its hoop at `p`.
func _by_the_hoop(s: String, p: Vector3) -> Callable:
	return func() -> Array:
		var b := sgt.global_basis.orthonormalized()
		var k := 1.0 if s == "l" else -1.0
		return [p + Vector3.UP * 0.030 + Vector3(0.004 * sin(clock * 0.7), 0.006 * sin(clock * 1.1), 0.004 * sin(clock * 0.9)), b * Vector3(-k * 0.25, -0.12, 0.95), b * Vector3(-k * 0.25, -0.95, -0.1), 0.92, Vector3(k * 0.75, -0.75, -0.1)]


# ================================================================ every frame

func step(dt: float) -> void:
	super(dt)
	if held:
		you.rig.visible = false
	ticked.emit(dt)


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


func _says_it() -> void:
	while talking():
		await ticked


func _part(dt: float) -> void:
	_they_go_on(dt)
	_keeps_off()
	if held or busy or talking():
		return
	_about()


func _they_go_on(dt: float) -> void:
	if acts != null:
		acts.tick(dt)
	if kneels != null:
		kneels.tick(dt)
	if carry != null:
		carry.tick(dt)
	if sgt_hurt != null:
		sgt_hurt.tick(dt)
	else:
		sman.tick(dt)
	if writer != null:
		writer.tick(dt)
	lying.tick(dt)
	line.tick(dt)


## From one picture to the next it's this one at once, with everybody in it as
## he should be by now: not where he was, for one frame.
func look_from(from: Vector3, to: Vector3, fov := 45.0, secs := 1.1) -> void:
	super(from, to, fov, secs)
	if secs > 0.01:
		return
	for i in 2:
		_they_go_on(1.0 / 60.0)
	_shot_k = 1.0
	_camera(0.0)


func _far(p: Vector2) -> float:
	return Vector2(you.pos.x - p.x, you.pos.z - p.y).length()


## What there is to do where he stands.
func _about() -> void:
	match at:
		1:
			if _far(POST) < NEAR:
				hud.prompt("E", "Take the handset")
				if _use:
					_use = false
					_calls()
				return
		2:
			var by_rifle := _far(RIFLE) if not "rifle" in kit else INF
			var by_him := minf(_far(LIES), _far(Vector2(PEG.x, PEG.z))) if not "blanket" in kit else INF
			if minf(by_rifle, by_him) < NEAR:
				hud.prompt("E", "Take the rifle" if by_rifle < by_him else "Cover him up")
				if _use:
					_use = false
					if by_rifle < by_him:
						_takes_rifle()
					else:
						_covers()
				return
		3:
			if _said.has("ready"):
				if _far(BACK) < 1.7:
					hud.prompt("E", "Climb out")
					if _use:
						_use = false
						_climbs()
					return
			elif _far(BACK) < 1.9:
				_at_the_ladder()
				return
	hud.prompt()


# ================================================================ a scene: Rook's hands

func _stands(p: Vector3, yaw: float) -> void:
	acts.rig.position = Vector3(p.x, floor_y(Vector2(p.x, p.z)), p.z)
	acts.rig.rotation = Vector3(0, yaw, 0)
	acts.yaw = yaw
	acts.speed = 0.0
	acts.doing = VetFieldsMan.STAY
	acts._last = acts.rig.transform
	acts.own()


func _no_double() -> void:
	if acts != null:
		acts.rig.visible = false
		acts.rig.queue_free()
		acts = null
	if kneels != null:
		kneels.rig.visible = false
		kneels.rig.queue_free()
		kneels = null


## He's yours again, there.
func _yours_again(x: Transform3D, face := NAN) -> void:
	_no_double()
	held = false
	rigs["rook"] = you.rig
	_shot = {}
	_shot_k = 0.0
	hud._goal.modulate.a = 1.0
	you.rig.visible = true
	you.goal = null
	you.turn_to = null
	you.pos = x.origin
	you.vel = Vector3.ZERO
	you.yaw = atan2(x.basis.z.x, x.basis.z.z)
	eye.yaw = (you.yaw if is_nan(face) else face) + PI
	eye.pitch = -0.16
	settle(6)
	_camera(0.0)
	busy = false


# ================================================================ they put him down

func _carried_in() -> void:
	held = true
	hud.goal("")
	acts = VetFieldsMan.new(_double(_on(Vector2(-29.70, -3.6)), 0.0, "dc15a"), _ground)
	acts.careful = true
	rigs["rook"] = acts.rig
	carry = VetFieldsCarry.new(acts, fives, _ground)
	lying.carry = carry
	if hurt:
		_sits_with_lantern()
	else:
		_goes_ahead()
	for i in 4:
		await get_tree().process_frame
	carry.learn()
	carry.hold()
	acts.gait = "heavy"
	acts.pace = 1.05
	acts.go([Vector2(-29.70, -1.6), Vector2(-29.74, 0.0)])
	if hurt:
		look_from(Vector3(-29.86, _on(LIES).y + 1.06, 3.62), Vector3(-29.55, _on(LIES).y + 1.02, 0.4), 46.0, 0.01)
	else:
		look_from(Vector3(-29.40, _on(LIES).y + 1.42, 2.35), Vector3(-29.66, _on(LIES).y + 1.22, -1.8), 46.0, 0.01)
	hud.fade_in(1.4)
	await _secs(3.6)
	# He stands over the place, his back to the wall, and goes down with him.
	var where := _where_he_lies()
	var s := carry.stand(where)
	_stands(s.origin, atan2(s.basis.z.x, s.basis.z.z))
	carry._at = {}
	acts.play(acts.stand, 0.0, 0.0)
	if not hurt:
		_kneels_by_him()
	_look_down()
	carry.stays = hurt
	carry.lay(where)
	await _secs(5.7)
	talk([["sgt", "The others?"], 0.5, ["rook", "It's just him."], 0.3])
	await _says_it()
	# (whoever is quick with the words waits till he has let go of him)
	while carry.has:
		await ticked
	await _looks_at_him()


## Where he lies: his hips there, his head at +z.
func _where_he_lies() -> Transform3D:
	return Transform3D(Basis.IDENTITY, _on(LIES))


func _look_down() -> void:
	var y := _on(LIES).y
	if hurt:
		look_from(Vector3(-29.34, y + 1.38, -1.25), Vector3(-29.50, y + 0.52, 1.25), 46.0, 0.01)
	else:
		look_from(Vector3(-29.55, y + 1.25, -1.45), Vector3(-29.40, y + 0.51, 1.15), 50.0, 0.01)


## The sergeant goes before them with the lantern, and into the nook.
func _goes_ahead() -> void:
	_lamp_in = "l"
	sgt.position = _on(Vector2(-29.55, -1.55))
	sgt.rotation.y = 0.1
	sgt.play_anim("gest/idle_neutral", 0.0, 0.0)
	sman.take(0.01)
	sman.hand("l", func() -> Array: return _by_the_hoop("l", sgt.global_transform * Vector3(0.30, 1.22, 0.38)).call(), 0.01)
	sman.look(func() -> Vector3: return fives.bone_pos("head"), 0.01)
	sman.walk(_on(Vector2(-29.05, 0.55)), 24.0, 3.0)


## Down on one knee on the other side of him, the lantern over him in his left hand.
func _kneels_by_him() -> void:
	sman.leave(0.01)
	sman.done_with()
	sgt.position = _on(Vector2(-28.66, 1.10))
	sgt.rotation.y = -PI * 0.5
	sman.take(0.01)
	sman.base("life/kneel", 0.0, 2.2, 0.0)
	sman.foot_free("r", 0.01)
	# (his front boot short of the arm that lies there)
	sman.foot("l", _on(Vector2(-28.74, 1.22)), -82.0, 0.01, 0.0)
	_lamp_in = "l"
	sman.hand("l", _by_the_hoop("l", _on(LIES) + Vector3(0.32, 0.72, 0.66)), 0.01)
	_rests_it(0.01)
	sman.look(func() -> Vector3: return fives.bone_pos("chest"), 0.01)


## His back to the front wall, one leg out, and the lantern in his right hand.
func _sits_with_lantern() -> void:
	sgt.gun_away = true
	sgt.slung = 1.0
	var p := _on(Vector2(-29.38, 2.42))
	sgt_hurt.sits(Transform3D(Basis(Vector3.UP, -PI * 0.5), p))
	sgt_looks = func() -> Vector3: return fives.bone_pos("head")
	sgt_hurt.look_at = func() -> Vector3: return sgt_looks.call()
	_lamp_in = "r"
	sman.hand("r", _by_the_hoop("r", _on(LIES) + Vector3(0.02, 0.70, 0.98)), 0.05)


# ================================================================ he feels for the wound

## A palm on him, or on whoever it is: [palm, fingers, palm way, how far shut, elbow (his own space)],
## given in the space of that part of him as he stands at rest.
func _on_part(r: TrooperRig, part: String, p: Vector3, fingers: Vector3, way: Vector3, shut: float, elbow: Vector3) -> Array:
	var x := r.bone_moved(part)
	return [x * p, (x.basis * fingers).normalized(), (x.basis * way).normalized(), shut, elbow]


## The hand that looks: the sergeant's right one, or Rook's left.
func _feels(to: Callable, secs: float, arc := Vector3.ZERO) -> void:
	if not hurt:
		sman.hand("r", to, secs, arc)
		return
	acts.hand("l", func() -> Array:
		var h: Array = to.call()
		return [h[0], h[1], h[2], h[4], h[3]], secs, arc)


## In between his side and the edge of the plate, from above and round behind him.
func _under(deep: Callable) -> Callable:
	return func() -> Array:
		var d: float = deep.call()
		var k := 1.0 if hurt else -1.0
		return _on_part(fives, "spine", Vector3(k * (0.205 - 0.012 * d), 1.075, 0.12 - 0.10 * d), Vector3(-k * 0.28, 0.30, -0.90), Vector3(-k, 0.0, -0.25), 0.10 + 0.12 * d, Vector3(k * 0.8, 0.1, -0.5))


## His glove goes in under the edge of the plate and comes out red. He wipes
## it, and has another look.
func _looks_at_him() -> void:
	var who := acts.rig if hurt else sgt
	var k := 1.0 if hurt else -1.0
	var s := "l" if hurt else "r"
	if hurt:
		# (he is down by him still, one hand on his chest)
		acts.bow(0.0, 0.9)
		acts.hand("r", _on_his_shoulder, 0.7, Vector3(0, 0.04, 0))
		_bends(1.0, 0.9)
	glove = RidgeBlood.on_glove(who, s)
	var plate := RidgeBlood.along(fives, Vector3(k * 0.170, 1.075, 0.10), Vector3(k * 0.175, 0.99, 0.02), Vector3(0.030, 0.055, 0.022))
	var smear := RidgeBlood.along(who, Vector3(k * 0.105, 0.80, 0.17), Vector3(k * 0.120, 0.67, 0.17), Vector3(0.034, 0.024, 0.030))
	smear.wiped = 1.0
	_look_close()
	await _secs(0.5)
	await _feels_for_it(plate, 0.8)
	_look_at_glove()
	await _secs(0.9)
	talk([["fives", "That's Lobe's."], 0.5, ["sgt", "Some of it is."]])
	await _says_it()
	# (off on his own leg)
	var down_ := [0.0]
	_feels(func() -> Array:
		var u: float = down_[0]
		return _on_part(who, s + "_thigh", Vector3(k * lerpf(0.100, 0.125, u), lerpf(0.80, 0.66, u), 0.185), Vector3(-k * 0.50, -0.85, 0.0), Vector3(0.0, 0.0, -1.0), 0.10, Vector3(k * 0.9, 0.0, -0.4)), 0.55, Vector3(0, 0.05, 0))
	await _secs(0.6)
	Sfx.play_from("job_cloth", who, who.bone_pos(s + "_hand"), -16.0, 0.1, 0.8)
	await _during(0.45, func(u: float) -> void:
		down_[0] = TrooperRig.ease(u)
		glove.wiped = u
		smear.wet = 0.9 * u)
	_look_close()
	await _feels_for_it(plate, 1.0)
	_look_at_glove()
	await _secs(1.1)
	talk([["sgt", "It went through Lobe."], 0.9])
	await _says_it()
	_rests_it()
	_look_over_him()
	if not hurt:
		sman.look(func() -> Vector3: return (rigs["rook"] as TrooperRig).bone_pos("head"), 0.6)
	await _secs(0.5)
	talk([["sgt", "He needs a medic. I've got two bandages."], 0.4])
	await _says_it()
	at = 1
	_mark()
	long_one.visible = true
	if hurt:
		_red_glove()
	_yours_again(Transform3D(Basis(Vector3.UP, 2.75), _on(Vector2(-30.02, 0.55))))
	hud.goal(GOALS[1])


func _feels_for_it(plate: RidgeBlood, much: float) -> void:
	var deep := [0.0]
	_bends(1.0, 0.9)
	_holds_lantern(false)
	_feels(_under(func() -> float: return deep[0]), 0.8, Vector3(0, 0.10, 0))
	await _secs(0.9)
	Sfx.play_from("armour_move", fives, fives.bone_pos("chest"), -14.0, 0.1, 0.9)
	var had := plate.wet
	await _during(0.8, func(u: float) -> void:
		deep[0] = TrooperRig.ease(u)
		plate.wet = lerpf(had, much, u))
	glove.wet = 1.0
	glove.wiped = 0.0
	await _secs(0.4)
	await _during(0.4, func(u: float) -> void: deep[0] = 1.0 - TrooperRig.ease(u))
	_bends(-0.7 if hurt else 0.3, 0.8)
	_holds_lantern(true)
	_feels(_shows_it, 0.7, Vector3(0, 0.05, 0))
	await _secs(0.35)


## The hand up in the light, before his eyes.
func _shows_it() -> Array:
	var r := acts.rig if hurt else sgt
	var k := 1.0 if hurt else -1.0
	var b := r.global_basis.orthonormalized()
	if hurt:
		# (turned to the sergeant and his lantern)
		return [r.global_transform * Vector3(0.10, 0.80, 0.64), b * Vector3(0.10, 0.72, 0.68), b * Vector3(-0.78, 0.50, 0.30), 0.16, Vector3(0.8, -0.7, -0.1)]
	return [r.global_transform * Vector3(-0.06, 0.76, 0.46), b * Vector3(-k * 0.55, 0.30, 0.78), b * Vector3(-k * 0.20, 0.92, -0.32), 0.16, Vector3(k * 0.8, -0.7, 0.1)]


## Rook's other hand, on his shoulder.
func _on_his_shoulder() -> Array:
	var h := _on_part(fives, "chest", Vector3(0.200, 1.375, 0.115), Vector3(-0.55, -0.80, 0.1), Vector3(-0.25, -0.2, -0.95), 0.25, Vector3(-0.7, -0.5, -0.2))
	return [h[0], h[1], h[2], h[4], h[3]]


## The sergeant's hand goes to his own knee, Rook's back on Fives-Two's chest.
func _rests_it(secs := 0.8) -> void:
	if hurt:
		_bends(0.4, secs + 0.1)
		acts.hand("l", carry.on_chest, secs, Vector3(0, 0.06, 0))
		return
	_bends(0.0, secs + 0.1)
	_feels(func() -> Array: return _on_part(sgt, "r_thigh", Vector3(-0.115, 0.70, 0.180), Vector3(0.35, -0.94, 0.0), Vector3(0.0, 0.0, -1.0), 0.25, Vector3(-0.9, 0.0, -0.4)), secs)


## The sergeant's lantern over him, or over the hand that has been there.
func _holds_lantern(by_the_hand: bool) -> void:
	var p := Vector3(0.36, 1.10, 0.50) if by_the_hand else Vector3(0.32, 0.72, 0.66)
	if hurt:
		p = Vector3(-0.06, 0.98, 0.72) if by_the_hand else Vector3(0.02, 0.74, 0.90)
	var s := "r" if hurt else "l"
	sman.hand(s, _by_the_hoop(s, _on(LIES) + p), 0.8)


## Down over him, that far.
func _bends(k: float, secs: float) -> void:
	if hurt:
		acts.turn_bone("spine", Vector3(10, 0, 0) * k, secs)
		acts.turn_bone("chest", Vector3(12, 0, 0) * k, secs)
		return
	sman.turn("pelvis", Vector3(9, 0, 0) * k, secs)
	sman.turn("spine", Vector3(20, 0, 0) * k, secs)
	sman.turn("chest", Vector3(20, 0, 0) * k, secs)


func _look_close() -> void:
	var y := _on(LIES).y
	if hurt:
		look_from(Vector3(-28.48, y + 1.24, 0.16), Vector3(-29.64, y + 0.64, 1.10), 50.0, 0.01)
	else:
		look_from(Vector3(-29.62, y + 1.22, -0.36), Vector3(-29.00, y + 0.64, 1.12), 50.0, 0.01)


func _look_at_glove() -> void:
	var y := _on(LIES).y
	if hurt:
		look_from(Vector3(-28.56, y + 1.28, 1.36), Vector3(-29.60, y + 0.84, 0.97), 52.0, 0.01)
	else:
		look_from(Vector3(-28.86, y + 1.42, 0.78), Vector3(-29.22, y + 0.60, 1.14), 50.0, 0.01)
	closes_in(0.10)


## From over Rook's shoulder at the sergeant, or the other way about.
func _look_over_him() -> void:
	var y := _on(LIES).y
	if hurt:
		look_from(Vector3(-29.31, y + 1.24, -0.46), Vector3(-29.68, y + 0.70, 2.00), 43.0, 0.01)
	else:
		look_from(Vector3(-29.98, y + 1.38, 0.28), Vector3(-28.85, y + 0.98, 1.14), 44.0, 0.01)


func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(minf(t / secs, 1.0))


## He lies there, and whoever looked at him is down by him.
func _lies_there() -> void:
	acts = VetFieldsMan.new(_double(_on(Vector2(-30.1, 0.0)), 0.0, ""), _ground)
	lying.lies(_where_he_lies(), acts)
	carry = lying.carry
	_no_double()


## Whoever looked at him has it on his glove from then on.
func _red_glove(on: TrooperRig = null) -> void:
	glove = RidgeBlood.on_glove(on if on != null else (you.rig if hurt else sgt), "l" if hurt else "r")
	glove.wet = 1.0
	glove.wiped = 0.6


func _by_the_post() -> void:
	_lies_there()
	_red_glove()
	if hurt:
		_sits_with_lantern()
	else:
		_kneels_by_him()
	hud.goal(GOALS[1])
	hud.fade_in(0.8)
	busy = false


# ================================================================ nobody on the line

## You: over there by yourself, and turned to it.
func _goes_to(p: Vector2, to: Vector3, most := 2.6) -> void:
	busy = true
	hud.prompt()
	you.goal = _on(p)
	you.turn_to = to
	you.look = to
	while most > 0.0 and _far(p) > 0.10:
		most -= await ticked
	you.goal = null
	you.want = Vector3.ZERO


func _calls() -> void:
	var on_it := line.node.global_position
	var y := _on(LIES).y
	look_from(Vector3(-29.92, y + 1.58, -2.75), Vector3(-29.38, y + 1.34, -0.9), 48.0, 0.9)
	await _goes_to(CALLS, on_it)
	line.take(you)
	await _secs(RidgeTrenchDress.Phone.TAKES)
	Sfx.play_from("ui_click", line, on_it, -10.0, 0.05, 0.7)
	# (his head up, past the post: it's at his ear)
	you.look = Vector3(on_it.x, you.head_at().y, on_it.z) + you.fore() * 2.0 + you.right() * 0.7
	await _secs(RidgeTrenchDress.Phone.LIFTS + 0.1)
	look_from(Vector3(-28.42, y + 1.62, -1.02), Vector3(-29.46, y + 1.57, -1.54), 44.0, 0.01)
	closes_in(0.06)
	await _secs(1.4)
	talk([["rook", "Nothing."], 0.2, func() -> void: line.put_back()])
	await _says_it()
	await _secs(0.3)
	you.look = on_it
	await _secs(0.5)
	you.look = _on(LIES, 1.2)
	you.turn_to = _on(LIES, 1.2)
	_to_sgt()
	await _secs(0.3)
	talk([["sgt", "It's been dead since before they came."], 0.5, _to_rook, ["rook", "I'll carry him."], _to_sgt, ["sgt", "Not that far. It'd kill him."], 0.7,
		_to_rook, 0.3, ["rook", "How long has he got?"], 0.4, _to_sgt, 0.8, ["sgt", "Noon, maybe."], 1.0])
	await _says_it()
	if hurt:
		await _gets_as_far_as_the_ladder()
	else:
		await _gets_up()
	await hud.fade_out(0.4)
	at = 2
	_mark()
	_shot = {}
	_shot_k = 0.0
	_gets_ready()


func _to_rook() -> void:
	var y := _on(LIES).y
	lying.looks = you.head_at
	look_from(Vector3(-29.18, y + 1.45, 0.05), Vector3(-29.55, y + 1.54, -1.75), 38.0, 0.01)


func _to_sgt() -> void:
	var y := _on(LIES).y
	sgt_looks = you.head_at
	if hurt:
		look_from(Vector3(-30.18, y + 1.10, 0.98), Vector3(-29.32, y + 0.76, 2.34), 42.0, 0.01)
	else:
		sman.look(you.head_at, 0.4)
		look_from(Vector3(-29.88, y + 1.32, -0.10), Vector3(-28.85, y + 1.00, 1.14), 41.0, 0.01)


## He gets off his knee, with the lantern.
func _gets_up() -> void:
	var y := _on(LIES).y
	sman.foot_free("l", 0.3)
	sman.let_go("r", 0.7)
	sman.hand("l", func() -> Array: return _by_the_hoop("l", sgt.global_transform * Vector3(0.27, 1.12, 0.36)).call(), 1.3)
	sgt.play_part("life/kneel", 0.05, 2.35, 0.35, -1.35)
	look_from(Vector3(-30.18, y + 1.56, 2.25), Vector3(-29.05, y + 1.27, 0.10), 47.0, 0.01)
	await _secs(0.8)
	talk([["sgt", "We're not waiting for light. You sit with him. I'll go."]])
	await _secs(0.9)
	sman.base("gest/idle_neutral", 0.6)
	# (round to Rook, so that he hasn't got to look over his shoulder)
	sman.walk(sgt.position + Vector3(0.02, 0, 0.02), 178.0, 1.3)
	await _says_it()
	_to_rook()
	talk([0.4, ["rook", "No, Sergeant."], 0.3, _two_of_them, ["sgt", "He can't be left."], 0.4, ["rook", "I know. I need to do this."], 0.8,
		func() -> void: sman.look((place.radio.table as Node3D).global_position + Vector3.UP * 0.15, 0.7), 1.7,
		func() -> void: sman.look(you.head_at, 0.8), 1.2,
		_tells_the_way, ["sgt", "...Follow the wire back. It comes out at command."], 0.5, ["sgt", "They've got a lamp up on a mast. You'll see it when you're close."], 0.7])
	await _says_it()


func _two_of_them() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-30.18, y + 1.56, 2.25), Vector3(-29.05, y + 1.27, 0.10), 47.0, 0.01)
	closes_in(0.12)


func _tells_the_way() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-29.72, y + 1.62, -0.55), Vector3(-28.72, y + 1.44, 1.12), 34.0, 0.01)
	closes_in(0.08)


## He pulls himself up along the wall, and that's as far as he gets.
func _gets_as_far_as_the_ladder() -> void:
	var y := _on(LIES).y
	talk([["sgt", "We're not waiting for light. You sit with him. I'll go."]])
	await _says_it()
	await _pulls_himself_up()
	_to_rook()
	you.look = _on(BACK, 1.3)
	for i in 2:
		await _secs(0.55)
		Sfx.play_from("step_ground", sgt, _on(CRATE if i == 0 else BACK), -12.0, 0.1, 0.8)
	await _secs(0.35)
	_holds_on()
	you.pos = _on(Vector2(-30.08, 2.95))
	you.yaw = 0.05
	you.turn_to = sgt.global_position
	you.look = sgt.global_position + Vector3.UP * 1.5
	settle(4)
	look_from(Vector3(-29.34, y + 1.58, 1.62), Vector3(-30.28, y + 1.22, 5.0), 39.0, 0.01)
	talk([1.2, ["rook", "You can't climb that."], 0.4, ["sgt", "I can climb it slowly."], 0.7, _up_at_rook, 0.3, ["rook", "I need to do this, Sergeant."], 1.0,
		func() -> void: sgt_looks = func() -> Vector3: return _on(LIES, 0.2), 0.3, _by_the_ladder, 1.3,
		func() -> void: sgt_looks = you.head_at, 0.9,
		["sgt", "...Follow the wire back. It comes out at command."], 0.5, ["sgt", "They've got a lamp up on a mast. You'll see it when you're close."], 0.7])
	await _says_it()


## His good boot in under him, a hand on the crate, and his back up along the wall.
func _pulls_himself_up() -> void:
	var x := sgt_hurt.spot
	var yaw := rad_to_deg(x.basis.get_euler().y)
	var y := _on(LIES).y
	look_from(Vector3(-30.26, y + 1.34, 0.62), Vector3(-29.28, y + 0.98, 2.50), 50.0, 0.01)
	sman.breathe(1.6, 30.0, 0.3)
	sman.foot("r", x * Vector3(-0.13, 0, 0.17), yaw - 8.0, 0.40, 0.04)
	sman.hand("l", func() -> Array: return [_on(Vector2(-29.20, 3.10), RidgeMedicKit.seat_high() + 0.02), Vector3(-0.35, -0.10, 0.93), Vector3.DOWN, 0.15, Vector3(0.7, 0.3, -0.7)], 0.45, Vector3(0, 0.08, 0))
	sman.hand("r", _in_his_hand.bind(0.46), 0.6)
	sman.turn("pelvis", Vector3(10, 0, 0), 0.5)
	sman.turn("spine", Vector3(18, 0, 6), 0.5)
	sman.turn("chest", Vector3(16, 0, 4), 0.5)
	await _secs(0.45)
	Voice.grunt(RidgeSet.voice("sgt"), "effort", {"at": sgt, "db": -2.0})
	Sfx.play_from("armour_move", sgt, sgt.global_position, -8.0, 0.1, 0.9)
	sman.base("loco/idle", 0.9)
	sman.seat(Vector3(0.02, 0.62, -0.02), 0.75)
	sman.foot("l", x * Vector3(0.18, 0, 0.46), yaw + 12.0, 0.9, 0.0, 10.0)
	await _secs(0.65)
	sman.hand("r", _in_his_hand.bind(0.80), 0.7)
	sman.seat(Vector3(-0.04, 0.90, 0.02), 0.65)
	sman.foot("l", x * Vector3(0.17, 0.015, 0.14), yaw + 12.0, 0.7, 0.0, 30.0)
	sman.turn("pelvis", Vector3(6, 0, 4), 0.7)
	sman.turn("spine", Vector3(9, 0, -2), 0.7)
	sman.turn("chest", Vector3(8, 0, -3), 0.7)
	await _secs(0.75)


## The lantern by his side, that high.
func _in_his_hand(high: float) -> Array:
	var x := sgt.global_transform.orthonormalized()
	return [x * Vector3(-0.36, high, 0.16), x.basis * Vector3(0.0, -0.95, 0.25), x.basis * Vector3(0.95, -0.2, 0.0), 0.92]


func _up_at_rook() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-29.72, y + 1.46, 4.62), Vector3(-30.02, y + 1.47, 2.95), 40.0, 0.01)


func _by_the_ladder() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-29.28, y + 1.50, 3.62), Vector3(-29.98, y + 1.34, 5.4), 38.0, 0.01)
	closes_in(0.08)


## On his good leg at the back ladder, one hand on it and the lantern in the other.
func _holds_on(lamp := true) -> void:
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(188.0)), _on(BY_BACK))
	var rail := _on(BACK, 1.17) + Vector3(0.055, 0, 0.19)
	var hangs := x * Vector3(-0.34, 0.78, 0.06)
	sgt_hurt.props(x, [rail, Vector3(-0.55, 0.75, -0.35), Vector3(-0.60, -0.30, -0.70), 0.85],
		[hangs + Vector3.UP * 0.03, x.basis * Vector3(0.0, -0.95, 0.25), x.basis * Vector3(0.95, -0.2, 0.0), 0.92])
	sgt_hurt.look_at = func() -> Vector3: return sgt_looks.call()
	_lamp_in = "r" if lamp else ""


# ================================================================ your kit

func _gets_ready() -> void:
	if carry == null:
		_lies_there()
	if glove == null:
		_red_glove()
	if "blanket" in kit:
		cover.lies(_where_he_lies())
	_lamp_in = ""
	if hurt:
		sgt_hurt._due.clear()
	var here := _start()
	you.pos = here.origin
	you.yaw = here.basis.get_euler().y
	eye.yaw = you.yaw + PI
	eye.pitch = -0.16
	you.look = null
	you.turn_to = null
	settle(8)
	if at == 2:
		_sits_and_writes()
	else:
		_waits_by_the_ladder()
	hud._goal.modulate.a = 1.0
	hud.goal(GOALS[at])
	hud.fade_in(0.8)
	busy = false
	if at == 2 and not "rifle" in kit:
		talk([1.0, ["sgt", "Leave the long one here, Rook."], 0.3, ["rook", "It shoots further."], 0.4, ["sgt", "You won't see that far. Take the DC-15S. It's made for close quarters."]])


## On the crate, the lantern next to him, and a sheet of paper on his knee.
func _sits_and_writes() -> void:
	writer = RidgeWriter.new(place, sman)
	writer.leg_out = hurt
	writer.looks_up = you.head_at
	sgt.gun_away = true
	writer.sits(Transform3D(Basis(Vector3.UP, -PI * 0.5), _on(CRATE + Vector2(-0.14, -0.22), RidgeMedicKit.seat_high())))
	_stands_there(_on(CRATE + Vector2(-0.04, 0.33), RidgeMedicKit.seat_high()))


func _stands_there(p: Vector3) -> void:
	_lamp_in = ""
	(lantern.node as Node3D).global_transform = Transform3D(Basis(Vector3.UP, 0.7), p + Vector3.UP * LANTERN)


## At the back ladder, the paper folded in his hand.
func _waits_by_the_ladder() -> void:
	if writer != null:
		writer.gets_up()
		writer = null
	sgt.gun_away = true
	sgt_looks = you.head_at
	_stands_there(_on(CRATE + Vector2(-0.04, 0.33), RidgeMedicKit.seat_high()))
	if hurt:
		_holds_on(false)
	else:
		sgt.position = _on(BY_BACK)
		sgt.rotation = Vector3(0, deg_to_rad(176.0), 0)
		sman.take(0.01)
		# (they were by the crate)
		for s in ["l", "r"]:
			sman.foot_free(s, 0.01)
		sman.base("gest/idle_neutral", 0.0)
		sman.look(you.head_at, 0.05)
	# (what goes from hand to hand needs them to be where they are already: made
	# on the spot, they'd be out by an arm's length for a moment)
	for rig: TrooperRig in [sgt, you.rig]:
		for s in ["l", "r"]:
			RidgeMedicKit.palm(rig, s)
		RidgeMedicKit.on_bone(rig, "pelvis")
	paper = RidgeMedicKit.folded(RidgeMedicKit.palm(sgt, "r"))
	paper.transform = RidgeMedicKit.HELD
	_hand_of_his("r", KEEPS, 0.01)


## A hand of the sergeant's: where, and how it lies (his own space).
func _hand_of_his(s: String, how: Array, secs: float, arc := Vector3.ZERO) -> void:
	sman.hand(s, func() -> Array:
		var x := sgt.global_transform.orthonormalized()
		# (hurt, he hangs on the rail: his arm has to stay below his belt plates)
		var at: Vector3 = (how[0] as Vector3) + (Vector3(0.0, -0.17, 0.03) if hurt else Vector3.ZERO)
		return [x * at, x.basis * (how[1] as Vector3), x.basis * (how[2] as Vector3), how[3], how[4]], secs, arc)


## A thing from one of them to the other, or to his belt: it's there in `secs`.
func _passes(thing: Node3D, to: Node3D, lies: Transform3D, secs: float) -> void:
	thing.reparent(to)
	var from := thing.transform
	await _during(secs, func(u: float) -> void: thing.transform = from.interpolate_with(lies, TrooperRig.ease(u)))


## The folded sheet looks the same whichever way round it is: it keeps the way
## it has, and doesn't turn over between two hands.
func _paper_goes(to: Node3D, lies: Transform3D, secs: float) -> void:
	var has := (to.global_transform.affine_inverse() * paper.global_transform).basis.get_rotation_quaternion()
	var best := lies
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		var other := Transform3D(lies.basis * Basis(axis, PI), lies.origin)
		if has.angle_to(other.basis.get_rotation_quaternion()) < has.angle_to(best.basis.get_rotation_quaternion()):
			best = other
	await _passes(paper, to, best, secs)


# ---------------------------------------------------------------- his rifle

func _takes_rifle() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-30.08, y + 1.72, 0.92), Vector3(-28.62, y + 1.03, -0.66), 48.0, 0.7)
	var pole := rifle.global_transform * Vector3(0, 0.0, -0.12)
	await _goes_to(Vector2(-28.86, -0.66), pole)
	var t := VetLiftKit.Thing.new(rifle)
	t.put(rifle.global_transform)
	you.reach("r", func() -> Array:
		var x := rifle.global_transform.orthonormalized()
		var side := you.right()
		return [x * Vector3(0, -0.01, -0.10) + side * 0.022, (you.fore() * 0.8 + Vector3.UP * 0.35 - side * 0.3).normalized(), -side, 0.8, (Vector3.DOWN * 0.8 + side * 0.6).normalized()], 0.45)
	await _secs(0.5)
	Sfx.play_from("rack_grab", rifle, pole, -12.0, 0.0, 0.95)
	t.go(func() -> Transform3D: return you.rig.global_transform * you.rig.gun_held(), 0.6, Vector3(0, 0.05, 0))
	var left := 0.6
	while left > 0.0:
		var dt: float = await ticked
		left -= dt
		t.step(dt)
		if left < 0.25:
			you.let_hand("r", 0.3)
	rifle.visible = false
	you.rig.gun_away = false
	you.empty = false
	Sfx.play_from("rifle_check", you.rig, you.head_at(), -14.0)
	you.look = null
	you.turn_to = null
	await _secs(0.4)
	_has("rifle")
	back(0.8)
	busy = false


## One of the two is done.
func _has(what: String) -> void:
	kit.append(what)
	if kit.size() >= 2:
		at = 3
		hud.goal(GOALS[at])
		_waits_by_the_ladder()
	_mark()


# ---------------------------------------------------------------- the blanket

## Off its peg, and up over him.
func _covers() -> void:
	busy = true
	hud.prompt()
	var y := _on(LIES).y
	var peg := _peg().origin
	var him := _kneels_with_it()
	_hands_free("rifle" in kit)
	look_from(Vector3(-27.50, y + 1.47, 1.00), Vector3(-28.72, y + 1.28, 1.32), 54.0, 0.01)
	you.pos = _on(Vector2(-29.02, 0.55))
	you.yaw = 0.35
	settle(3)
	_goes_to(Vector2(-28.80, 1.16), peg, 1.6)
	await _secs(0.35)
	you.reach("l", func() -> Array:
		var r := you.right()
		return [peg + Vector3(0, -0.10, -0.150), (you.fore() * 0.5 + Vector3.UP * 0.75 + r * 0.3).normalized(), you.fore(), 0.75, (r * -0.7 + Vector3.DOWN * 0.8).normalized()], 0.55)
	await _secs(0.85)
	Sfx.play_from("job_cloth", cover, peg, -9.0, 0.05, 0.85)
	await _secs(0.12)
	you.let_hand("l", 0.02)
	you.goal = null
	# He kneels by him, and has it over his legs already.
	held = true
	him.visible = true
	rigs["rook"] = him
	if "rifle" in kit:
		RidgeMedicKit.lean(rifle, _on(STANDS), Vector3(-0.22, 1.0, -0.04), Vector3(-0.2, 0, 1))
		rifle.visible = true
	cover.lies(_where_he_lies(), 0.0)
	lying.looks = func() -> Vector3: return him.bone_pos("head") if is_instance_valid(him) else you.head_at()
	look_from(Vector3(-28.86, y + 1.20, -0.46), Vector3(-29.62, y + 0.58, 1.02), 49.0, 0.01)
	await _secs(0.25)
	kneels.turn("spine", Vector3(18, -10, 0), 1.6)
	kneels.turn("chest", Vector3(18, -10, 0), 1.6)
	Sfx.play_from("job_cloth", cover, _on(LIES), -12.0, 0.05, 0.7)
	var let := false
	while cover.at < cover.takes():
		cover.at += await ticked
		if cover.at >= RidgeCover.LETS_GO and not let:
			let = true
			kneels.hand("l", _on_his_knee.bind(kneels), 0.8, Vector3(0, 0.06, -0.04))
			kneels.hand("r", _on_his_chest, 0.7, Vector3(0, 0.05, 0))
			kneels.turn("spine", Vector3(10, -4, 0), 0.9)
			kneels.turn("chest", Vector3(12, -4, 0), 0.9)
			kneels.look(func() -> Vector3: return fives.bone_pos("head"), 0.6)
	look_from(Vector3(-29.90, y + 0.98, 2.84), Vector3(-29.84, y + 0.48, 1.35), 44.0, 0.01)
	closes_in(0.08)
	talk([0.3, ["fives", "Is that a thin blanket?"], 0.7, ["rook", "It's the only one."], 0.9])
	await _says_it()
	lying.looks = you.head_at
	rifle.visible = not "rifle" in kit
	_has("blanket")
	_yours_again(Transform3D(Basis(Vector3.UP, 0.3), _on(Vector2(-30.02, 1.05))))


## Rook down by him, his hands where the blanket's edge will be.
func _kneels_with_it() -> TrooperRig:
	var r := _double(_on(Vector2(-30.16, 1.00)), PI * 0.5, "")
	r.visible = false
	if hurt:
		_red_glove(r)
	kneels = VetLiftMan.on_rig(r)
	kneels.take(0.01)
	kneels.base("life/kneel", 0.0, 2.2, 0.0)
	kneels.foot_free("r", 0.01)
	kneels.foot("l", _on(Vector2(-30.02, 0.66)), 74.0, 0.01, 0.0)
	kneels.turn("spine", Vector3(16, 14, 0), 0.01)
	kneels.turn("chest", Vector3(16, 14, 0), 0.01)
	kneels.look(func() -> Vector3: return _edge_at("r") + Vector3(0.1, -0.1, 0.1), 0.01)
	for s in ["l", "r"]:
		kneels.hand(s, _on_edge.bind(s), 0.01)
	return r


func _edge_at(s: String) -> Vector3:
	return _where_he_lies() * cover.edge(s)


func _peg() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), _on(Vector2(PEG.x, PEG.z), PEG.y))


## Rook's hand on the blanket's edge: over it, his thumb under.
func _on_edge(s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	return [_edge_at(s) + Vector3(0, 0.022, -0.012), Vector3(0.62, -0.30, -0.10 - 0.25 * k).normalized(), Vector3(-0.25, -0.80, -0.45).normalized(), 0.82, Vector3(k * 0.75, -0.5, -0.4)]


func _on_his_chest() -> Array:
	return _on_part(fives, "chest", Vector3(0.085, 1.245, 0.262), Vector3(-0.80, 0.55, 0.0), Vector3(0.0, -0.05, -1.0), 0.12, Vector3(-0.7, -0.5, -0.2))


func _on_his_knee(man: VetLiftMan) -> Array:
	var b := man.rig.global_basis.orthonormalized()
	return [(man.seen.l_knee as Vector3) + b * Vector3(0.0, 0.080, -0.03), b * Vector3(-0.35, -0.20, 0.92), b * Vector3(0.0, -1.0, -0.1), 0.3, Vector3(0.8, -0.3, -0.5)]


# ================================================================ the back ladder

func _at_the_ladder() -> void:
	busy = true
	hud.prompt()
	you.goal = _on(MEETS)
	you.turn_to = sgt.global_position
	you.look = sgt.global_position + Vector3.UP * 1.62
	_hands_free(true)
	_between_them()
	var most := 2.2
	while most > 0.0 and _far(MEETS) > 0.10:
		most -= await ticked
	you.goal = null
	you.want = Vector3.ZERO
	# The paper: he has it in his belt before he has looked at it.
	_hand_of_his("r", GIVES, 0.6)
	await _secs(0.35)
	talk([["sgt", "Give them that."]])
	you.reach("r", func() -> Array: return _takes(RidgeMedicKit.palm(sgt, "r").global_transform * Vector3(0.0, 0.017, 0.150)), 0.6)
	await _secs(0.8)
	Sfx.play_from("cart_paper", paper, paper.global_position, -12.0, 0.1, 1.0)
	_paper_goes(RidgeMedicKit.palm(you.rig, "r"), RidgeMedicKit.HELD, 0.5)
	you.reach("r", _on_your_belt, 0.8)
	await _secs(0.15)
	_hand_of_his("r", KEEPS, 0.6)
	await _secs(0.6)
	await _paper_goes(RidgeMedicKit.on_bone(you.rig, "pelvis"), RidgeMedicKit.TUCKED, 0.25)
	you.let_hand("r", 0.5)
	await _says_it()
	await _secs(0.4)
	await _the_last_two()
	talk([["rook", "That's the last of them, Sergeant."], 0.4, _at_his_face, ["sgt", "I can count."], 1.0, ["sgt", "Rook. Don't stop for anybody."], 0.6])
	await _says_it()
	_said["ready"] = true
	you.look = null
	you.turn_to = null
	back(1.0)
	busy = false


## His rifle, if he has it, goes round behind him.
func _hands_free(rifle_too: bool) -> void:
	you.empty = true
	if rifle_too:
		you._slung_to = 1.0


## He takes them out of their box, and they go on the back of your belt, one
## after the other.
func _the_last_two() -> void:
	sgt_looks = func() -> Vector3: return (bombs.node as Node3D).global_position
	if not hurt:
		sman.look(func() -> Vector3: return sgt_looks.call(), 0.4)
	talk([["sgt", "There's two left in the box."]])
	_at_the_box()
	await _out_of_the_box("l")
	talk([["sgt", "Thumb on the switch, then throw."], 0.2, ["rook", "I know, Sergeant."]])
	await _hands_over("l")
	_at_your_back()
	await _on_your_back("l", _out_of_the_box.bind("r"))
	await _hands_over("r")
	await _on_your_back("r", _his_hand_down)
	await _says_it()
	_between_them()
	await _secs(0.4)


## His hand in the box, round one of them, and out again with it.
func _out_of_the_box(s: String) -> void:
	var it: Node3D = bombs[s]
	var k := 1.0 if s == "l" else -1.0
	sgt_looks = func() -> Vector3: return it.global_position
	sman.hand("r", _over_it.bind(it.global_position, 0.0), 0.75, Vector3(0, 0.12, 0))
	await _secs(0.80)
	sman.hand("r", _over_it.bind(it.global_position, 1.0), 0.15)
	await _secs(0.18)
	Sfx.play_from("tray", it, it.global_position, -22.0, 0.1, 1.4)
	await _passes(it, RidgeMedicKit.palm(sgt, "r"), RidgeMedicKit.in_palm(k), 0.10)
	_hand_of_his("r", OFFERS, 0.85, Vector3(0, 0.16, 0.02))
	await _secs(0.35)
	sgt_looks = you.head_at
	await _secs(0.30)


## His palm comes in from the side and turns down over it.
func _over_it(p: Vector3, shut: float) -> Array:
	var hand: Vector3 = sman.seen.get("r_palm", p)
	var k := 1.0 - smoothstep(0.06, 0.34, Vector2(hand.x - p.x, hand.z - p.z).length())
	var f := Vector3(0.55, 0.0, -0.83).lerp(Vector3(0.93, -0.16, -0.32), k).normalized()
	var way := Vector3(-0.83, 0.0, -0.55).lerp(Vector3(-0.10, -0.98, 0.0), k)
	return [p + Vector3.UP * lerpf(RunTube.R + 0.030, RunTube.R + 0.006, shut) - f * 0.028, f, way, lerpf(0.10, 0.62, shut), Vector3(-0.7, 0.2, -0.5)]


## Out of his hand and into yours.
func _hands_over(s: String) -> void:
	var it: Node3D = bombs[s]
	var k := 1.0 if s == "l" else -1.0
	you.look = it.global_position
	you.reach(s, func() -> Array: return _takes_it(it.global_position, s, 0.0), 0.55)
	await _secs(0.60)
	you.look = it.global_position
	you.reach(s, func() -> Array: return _takes_it(it.global_position, s, 1.0), 0.14)
	await _secs(0.18)
	Sfx.play_from("ui_click", it, it.global_position, -20.0, 0.08, 0.5)
	var from := it.global_position
	_opens_his_hand()
	you.reach(s, func() -> Array: return _takes_it(from + Vector3.UP * 0.09 - you.fore() * 0.12, s, 1.0), 0.30)
	await _passes(it, RidgeMedicKit.palm(you.rig, s), RidgeMedicKit.in_palm(k), 0.12)
	await _secs(0.14)


func _opens_his_hand() -> void:
	var flat := OFFERS.duplicate()
	flat[3] = 0.12
	_hand_of_his("r", flat, 0.18)


func _his_hand_down() -> void:
	await _secs(0.1)
	if hurt:
		sman.hand("r", _in_his_hand.bind(0.80), 0.9)
	else:
		sman.let_go("r", 0.9)


## Round behind you with it, and into its clamps. meanwhile: what he does.
func _on_your_back(s: String, meanwhile: Callable) -> void:
	var it: Node3D = bombs[s]
	var side := 1.0 if s == "l" else -1.0
	you.look = sgt.global_position + Vector3.UP * 1.62
	you.reach(s, _behind_you.bind(s, 0.10), 0.62, Vector3(0.16 * side, 0.0, -0.10))
	await _secs(0.30)
	meanwhile.call()
	await _secs(0.36)
	you.reach(s, _behind_you.bind(s, 0.0), 0.16)
	await _passes(it, RidgeMedicKit.on_bone(you.rig, "pelvis"), RidgeMedicKit.on_belt(side), 0.16)
	Sfx.play_from("ui_click", you.rig, you.pos + Vector3.UP, -12.0, 0.08, 0.55)
	await _secs(0.16)
	you.let_hand(s, 0.55)
	await _secs(0.35)


## Your hand on the paper he holds out,
func _takes(p: Vector3) -> Array:
	var r := you.right()
	var f := you.fore()
	return [p + Vector3.UP * 0.018 - f * 0.045, (f * 0.97 - r * 0.15).normalized(), (Vector3.DOWN * 0.92 + r * 0.35).normalized(), 0.35, (r * 0.7 + Vector3.DOWN * 0.8).normalized()]


## ... round what lies in his,
func _takes_it(p: Vector3, s: String, shut: float) -> Array:
	var r := you.right() * (1.0 if s == "r" else -1.0)
	var f := you.fore()
	var way := (f * 0.98 - r * 0.10 + Vector3.DOWN * 0.10).normalized()
	return [p + Vector3.UP * lerpf(RunTube.R + 0.035, RunTube.R + 0.007, shut) - way * 0.028, way, (Vector3.DOWN * 0.98 + f * 0.10).normalized(), lerpf(0.12, 0.60, shut), (r * 0.8 + Vector3.DOWN * 0.6).normalized()]


## ... on your belt with the paper,
func _on_your_belt() -> Array:
	var h := _on_part(you.rig, "pelvis", RidgeMedicKit.TUCKED * Vector3(0, -0.017, -0.060), Vector3(0.80, -0.60, 0.0), Vector3(0.0, 0.0, -1.0), 0.3, Vector3.ZERO)
	h[4] = (you.right() * 0.8 + Vector3.DOWN * 0.45 - you.fore() * 0.4).normalized()
	return h


## ... and on the back of it, so far off the clamps.
func _behind_you(s: String, off: float) -> Array:
	var side := 1.0 if s == "l" else -1.0
	var at := RidgeMedicKit.on_belt(side)
	var out := at.basis.z
	var h := _on_part(you.rig, "pelvis", at.origin + out * (RunTube.R + 0.005 + off) + Vector3.UP * 0.028, Vector3(-0.10 * side, -0.99, 0.0), -out, 0.60 if off > 0.0 else 0.45, Vector3.ZERO)
	h[4] = (you.right() * -0.72 * side + Vector3.UP * 0.10 - you.fore() * 0.70).normalized()
	return h


func _between_them() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-28.00, y + 2.10, 5.10), Vector3(-29.90, y + 1.24, 5.04), 41.0, 0.8)


## Past your shoulder, on the box and on him.
func _at_the_box() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-29.40, y + 1.74, 3.96), Vector3(-29.47, y + 1.27, 5.20), 50.0, 0.01)
	closes_in(0.08)


## From close behind you, on your belt.
func _at_your_back() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-29.48, y + 1.44, 3.78), Vector3(-29.82, y + 1.13, 4.55), 42.0, 0.01)
	closes_in(0.06)


func _at_his_face() -> void:
	var y := _on(LIES).y
	look_from(Vector3(-28.78, y + 1.74, 4.32), Vector3(-29.76, y + 1.44, 5.52), 36.0, 0.01)
	closes_in(0.08)


## The sergeant steps back from the ladder; with a cut leg he is there already,
## his hand on the top of the wall.
func _makes_room() -> void:
	var p := _on(BY_BACK + Vector2(0.06, 0.44))
	sgt_looks = you.head_at
	if not hurt:
		sman.walk(p, -150.0, 1.2)
		return
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(198.0)), p)
	sgt_hurt.props(x, [_on(Vector2(BACK.x - 0.12, p.z - 0.20), 1.17), Vector3(-0.90, -0.10, -0.40), Vector3.DOWN, 0.35, Vector3(0.6, -0.6, -0.4)],
		[x * Vector3(-0.31, 0.79, 0.12), x.basis * Vector3(0.0, -0.95, 0.25), x.basis * Vector3(0.95, -0.2, 0.0), 0.35, Vector3(-0.25, -0.2, -0.95)])
	sgt_hurt.look_at = func() -> Vector3: return sgt_looks.call()


## Up, and out into the dark.
func _climbs() -> void:
	busy = true
	_said.erase("ready")
	hud.prompt()
	hud.goal("")
	var foot := _on(BACK)
	_makes_room()
	look_from(foot + Vector3(1.42, 1.72, -1.35), foot + Vector3(0.05, 1.30, 0.06), 46.0, 0.01 if hurt else 0.9)
	you.rise = 1.0
	you.climb({"at": foot, "out": Vector3(1, 0, 0), "top": 3})
	# (one still sees him push himself up, and get his chest over the edge)
	while you.climbed() < 0.45:
		await ticked
	await hud.fade_out(0.7)
	_end()
