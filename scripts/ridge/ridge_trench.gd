class_name RidgeTrench
extends VetPart
## The trench: they have gone past the listening holes, and now they come over
## the back wall. You are Private Rook, behind his shoulder (VetRunCam, as in
## VetMain), with the sergeant and three others, for four waves of them. Behind
## you stands the set, and Hole Three's lamp is lit. He can run back to it and
## try them whenever he likes. Nobody answers: Mutter's key is down.
##
##   begin({"at": wave})             0 to 3
##   reached({"at": wave})           a wave is done
##   over({"how": "won", "tries": n})   how often he tried the set
##
## WASD: run, the way the camera looks. Mouse: look, left: fire, right: aim.
## Space or Ctrl: down behind the lip, and up again (he comes up by himself to
## fire). E at the set. What hits him wears off; too much at once and he goes
## down, and it is that wave again.

const MUSIC := "hunted"          ## what plays under it ("" = nothing)
const MUSIC_DB := -11.0

const RATE := 0.17               # seconds between two bolts
const HEAT := 0.07               # what a bolt puts on it: fourteen or so in one go
const COOL_AFTER := 0.35
const COOL := 0.6                # per second
const VENT := 1.5                # too hot: this long it does nothing
const HURT := 0.3                # a bolt; at 1 he is down
const SLASH := 0.36              # a blade
const HEAL_AFTER := 2.8
const HEAL := 0.3                # per second
const FAR := 40.0
const BLUE := Color("5ab4ff")
const OURS := Color("3a92ff")    # a bolt of ours: on this mist a paler one can't be seen
const THICK := 1.65              # ... nor one as thin as theirs
const RED := Color("ff4a2a")
const MOON := 3.0                # so much more of it than in the other scenes: here you
const SKY := 3.0                 # run about, and past the lanterns the walls were black
const LIP := 0.0                 # in a list of places: up at the lip itself

## What comes. Each wave in stages: `left` is how many of those before may still
## be up when it begins, `after` at the latest so many seconds into the wave.
##   ["blade", late, x, z, where it comes over the lip (z)]
##   ["gun", late, x, z, [where it stops to fire: x (LIP: up at it), z], ..]
const WAVES := [
	[
		{"who": [["blade", 0.0, -34.6, 2.9, 2.3], ["blade", 1.3, -41.0, -4.6, -1.9]]},
	],
	[
		{"who": [["gun", 0.0, -47.0, -7.0, [-41.4, -5.6], [-36.4, -2.4], [LIP, -3.4]], ["gun", 0.7, -47.5, 1.0, [-42.0, 0.4], [-36.6, 1.2], [LIP, 1.7]], ["gun", 1.5, -46.5, 7.6, [-41.2, 6.8], [-36.0, 7.4], [LIP, 5.9]]]},
		{"left": 1, "after": 20.0, "who": [["gun", 0.3, -47.0, -2.0, [-40.6, -2.2], [-35.6, -0.6], [LIP, -0.4]], ["gun", 1.4, -47.0, 8.0, [-40.2, 4.4], [LIP, 3.9]]]},
		{"left": 0, "after": 34.0, "who": [["gun", 1.2, -47.0, 4.0, [-41.6, 3.0], [-36.2, 2.2], [LIP, 2.6]], ["gun", 1.9, -47.0, -6.0, [-41.0, -4.0], [LIP, -2.0]]]},
	],
	[
		{"who": [["blade", 0.0, -46.0, -8.0, -5.2], ["gun", 0.6, -47.0, 3.0, [-37.4, 3.4], [LIP, 1.2]], ["blade", 1.7, -46.0, 5.0, 4.9]]},
		{"left": 1, "after": 14.0, "who": [["blade", 0.2, -46.0, 11.0, 10.3], ["gun", 0.5, -47.0, -4.0, [-37.0, -5.4], [LIP, -2.8]], ["gun", 1.6, -46.0, 9.0, [-38.8, 7.8], [LIP, 6.8]]]},
		{"left": 1, "after": 30.0, "who": [["blade", 0.8, -46.0, -3.0, -0.9], ["gun", 0.2, -47.0, 1.0, [-39.0, 0.6], [LIP, 2.4]], ["blade", 2.6, -46.0, 6.0, 3.4]]},
	],
	[
		{"who": [["gun", 0.0, -47.0, -7.0, [-40.2, -5.4], [-36.0, -2.0], [LIP, -4.4]], ["gun", 0.4, -47.0, 0.0, [-41.4, -0.4], [LIP, 0.6]], ["gun", 0.9, -46.5, 8.0, [-40.0, 6.2], [-35.8, 7.6], [LIP, 5.6]], ["blade", 4.0, -46.0, 2.0, 2.8]]},
		{"left": 2, "after": 16.0, "who": [["blade", 0.0, -46.0, -7.0, -6.0], ["blade", 0.8, -46.0, 6.0, 5.2], ["gun", 1.5, -47.0, 3.0, [-37.0, 3.6], [LIP, 1.6]], ["blade", 3.4, -45.0, -3.0, -1.4]]},
		{"left": 2, "after": 32.0, "who": [["gun", 0.0, -47.0, -5.0, [-36.8, -1.6], [LIP, -2.6]], ["blade", 0.6, -46.0, 11.0, 9.9], ["gun", 1.0, -46.0, 8.0, [LIP, 6.4]], ["blade", 2.0, -46.0, 1.0, 0.8]]},
	],
]
## How long it is quiet after each of them.
const BREATH := [6.0, 6.5, 13.0, 0.0]
## Who is with you, and where along the wall he has his place.
const MATES := {"sgt": Vector2(-30.04, -3.3), "a": Vector2(-30.04, 4.0), "b": Vector2(-30.04, 7.0), "c": Vector2(-30.02, -6.5)}
const START := Vector2(-29.45, 0.45)

## What is said: [seconds into it, who, what], over the wave and in the quiet after it.
const SAID := [
	[[0.05, "sgt", "Behind us! Behind us!"], [3.4, "a", "They're in the trench!"]],
	[[1.2, "a", "Eyes! In the trees!"], [3.8, "sgt", "Shoot at the eyes."]],
	[[0.6, "b", "More of them!"], [4.2, "sgt", "Get them off the wall!"]],
	[[0.2, "sgt", "Here they come!"], [3.0, "b", "How many?"], [4.6, "sgt", "All of them."]],
]
const AFTER := [
	[[1.6, "b", "Where did they come from?"], [3.2, "sgt", "Watch the back wall."]],
	[[1.4, "a", "He's hit bad, Sergeant."], [3.0, "sgt", "They're not done yet."]],
	[[2.0, "sgt", "See to him."], [7.4, "a", "He's breathing."], [9.4, "b", "I can hear them."], [11.2, "sgt", "So can I."]],
	[],
]
const DOWN := [["a", "Rook's down!"], ["sgt", "Rook! Get up!"], ["b", "Rook's hit!"]]
## He tries the set.
const TRIES := ["Three.", "Three. Mutter.", "Four?", "Anybody."]
const VOICES := {"rook": "rook", "sgt": "sgt", "a": "clone1", "b": "clone4", "c": "clone5"}
const NAMES := {"rook": "Rook", "sgt": "Sergeant", "a": "Trooper", "b": "Trooper", "c": "Trooper"}

enum {FIGHT, REST, QUIET, LAST}

var pad := Callable()            ## a test plays: () -> {"move", "turn", "down", "fire", "aim", "use"}
var quick := DisplayServer.get_name() == "headless"      ## no time lost over what nobody sees
var man: RidgeTrenchMan
var mates: Array = []            ## the floor plan's circles: where the others stand
var with: Array[RidgeTrenchMate] = []
var droids: Array[RidgeTrenchDroid] = []
var lying: Array[RidgeTrenchDroid] = []      ## what is left of the waves before
var fx: BattleFx
var bits: VetDashFx
var dress: RidgeTrenchDress
var sight: VetMainSight
var eye := VetRunCam.new()
var trees: Array = []            ## [Vector2, how thick]
var chain := PackedVector2Array()            ## the trench, tile by tile, from end to end
var state := FIGHT
var wave := 0
var wave_t := 0.0
var clock := 0.0
var tries := 0
var hurt := 0.0
var hits := 0
var shots := 0
var downed := 0
var theirs := 0                  ## ... of those, how many the others got
var restarts := 0
var log_: Array = []
var _stage := 0
var _busy := true
var _low := false                # he keeps down
var _low_key := false
var _was_low := false
var _was_fire := false
var _use := false
var _was_use := false
var _fire := false
var _aim := false
var _up_for := 0.0
var _cool := 0.0
var heat := 0.0
var vent := 0.0
var _bloom := 0.0
var _quiet := 9.0
var _steam := 0.0
var _since := 9.0
var _whistled := 9.0
var _soon: Array = []            # [clock, Callable]
var _on: RidgeTrenchDroid
var _goal := ""
var _fired := false
var _ducked := false
var _down := -1.0
var _from_there := Vector3.ZERO  # ... and that is where the camera was
var _fading := false
var _downs := 0
var _set_t := -1.0               # seconds since he reached for the handset
var _set_said := false
var _set_open := false
var _hiss: AudioStreamPlayer3D
var _hiss_to := -60.0
var _hit_c := false              # the one who goes down has gone down
var _behind := false
var _said := 0
var _ground: PackedFloat32Array
var _clod: SphereMesh
var _pool := {"blade": [], "gun": []}
var _pool_t := 0.0
var _around: Array = []          # whom he walks round: the others, and what is down here with him
var _flare: Node3D
var _flare_t := -1.0
var _flared := false
var _flare_spot := {}
var _sun := []
var _last_t := 0.0
var _breaths: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func set_up(called := "ridge", w := ["night"]) -> void:
	super(called, w)
	_rng.seed = 38
	place.env.ambient_light_energy *= SKY
	for l: DirectionalLight3D in place.find_children("*", "DirectionalLight3D", true, false):
		l.light_energy *= MOON
	dress = RidgeTrenchDress.new().setup(place)
	_survey()
	(place.radio.lamps[0] as RidgeKit.Lamp).want = 1.0
	(place.radio.lamps[0] as RidgeKit.Lamp).k = 1.0
	fx = BattleFx.new()
	fx.dust = Color("3a332b")
	place.add_child(fx)
	bits = VetDashFx.new().setup(place, cam)
	place.add_child(bits)
	var r := RidgeMen.make(place, "rook", {"gun": "dc15s", "set": "loco"})
	man = RidgeTrenchMan.new()
	man.setup(r, place, place.solids, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(START.x, 0, START.y)))
	man.walk.circles = _around
	man.on_step = _step
	for k: String in MATES:
		with.append(RidgeTrenchMate.new().setup(self, k, MATES[k]))
	sight = VetMainSight.new()
	hud.add_child(sight)
	hud.move_child(sight, 0)
	eye.setup(cam, dress.for_the_eye())
	eye.yaw = PI * 0.5
	for k: String in _pool:
		for i in 3:
			_keeps_one(k)
		DroidWreck.cut(_pool[k][0])
	_hiss = Sfx.loop_at("radio_static", place.radio.table, 0.0, 2.2, 16.0)
	if _hiss != null:
		_hiss.volume_db = -60.0
	_breaths = AudioStreamPlayer.new()
	_breaths.stream = breathing()
	_breaths.volume_db = -60.0
	add_child(_breaths)


func begin(what := {}) -> void:
	super(what)
	wave = clampi(int(what.get("at", 0)), 0, WAVES.size() - 1)
	if wave >= 2:
		_lies_already()
	_starts()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_say_goal("Hold the trench")
	if MUSIC != "":
		Sfx.music(MUSIC, MUSIC_DB, 0.6)
	hud.fade_in(0.35 if wave == 0 else 0.8)


## Straight to the end of it.
func skip() -> void:
	_end()


func _end() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish({"how": "won", "tries": tries})


func later() -> Array:
	var out := super() + [VetDashFx.looks(), RidgeTrenchDroid.glare(Color.WHITE), RidgeTrenchDroid.ribbon()]
	var streak := BattleFx.paint("streak", Color.WHITE, true, false)
	var core := Models.glow(Color.WHITE, 1.0)
	core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m: BaseMaterial3D in [streak, core]:
		m.disable_fog = true
		out.append(m)
	for e: Array in BattleFx.looks().filter(func(x: Variant) -> bool: return x is Array and (x[0] as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
		(e[0] as BaseMaterial3D).disable_fog = true
		out.append(e)
	for k in ["blade", "commando"]:
		out.append(RidgeTrenchDroid.made(k))
	return out


# ================================================================ the lie of the land

const GRID := 0.5
const FROM := Vector2(-60.0, -26.0)
const WIDE := Vector2i(94, 105)

func _survey() -> void:
	# (asked for many times a frame: the open ground once, the trench by its tiles)
	_ground.resize(WIDE.x * WIDE.y)
	for j in WIDE.y:
		for i in WIDE.x:
			_ground[j * WIDE.x + i] = place.bare(FROM.x + i * GRID, FROM.y + j * GRID)
	for n: Node in place.get_children():
		if n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				var x := mm.get_instance_transform(i)
				if x.origin.x < -30.0 and x.origin.x > -56.0 and absf(x.origin.z) < 24.0:
					trees.append([Vector2(x.origin.x, x.origin.z), 0.30 * x.basis.get_scale().x])
	for b: VetDashSolids.Box in place.solids.list:
		if b.tag == "trunk" and b.xf.origin.x < -30.0:
			trees.append([Vector2(b.xf.origin.x, b.xf.origin.z), 0.32])
	for row in range(5, 21):
		var cells := []
		for x in range(2, 7):
			if place.dug.has(Vector2i(x, row)) and not Vector2i(x, row) in place.NOOK:
				cells.append(x)
		for x: int in cells:
			chain.append(place.dug.mid(Vector2i(x, row)))


## How high one stands there: the ground, or the boards down in the trench.
func lie(x: float, z: float) -> float:
	return place.floor_at.call(Vector2(x, z))


func _high(x: float, z: float) -> float:
	var u := clampf((x - FROM.x) / GRID, 0.0, WIDE.x - 1.001)
	var v := clampf((z - FROM.y) / GRID, 0.0, WIDE.y - 1.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(_ground[j * WIDE.x + i], _ground[j * WIDE.x + i + 1], u - i)
	var b := lerpf(_ground[(j + 1) * WIDE.x + i], _ground[(j + 1) * WIDE.x + i + 1], u - i)
	return lerpf(a, b, v - j) - (Trenches.DEEP if place.dug.has(place.dug.tile(x, z)) else 0.0)


## How far along a ray it meets the ground (metres), or `most`.
func _earth(from: Vector3, way: Vector3, most: float) -> float:
	if way.y > 0.25:
		return most
	var t := 0.0
	while t < most:
		var to := minf(t + 0.7, most)
		var p := from + way * to
		if p.y < _high(p.x, p.z):
			for i in 5:
				var mid := (t + to) * 0.5
				p = from + way * mid
				if p.y < _high(p.x, p.z):
					to = mid
				else:
					t = mid
			return to
		t = to
	return most


## Where the trench is, at that z: its middle, and the lip at the back of it.
func mid_x(z: float) -> float:
	var row := int(floor(z / Trenches.CELL + place.dug.rows * 0.5))
	for x in range(2, 7):
		if place.dug.has(Vector2i(x, row)):
			return place.dug.mid(Vector2i(x, row)).x
	return -29.75


func lip_x(z: float) -> float:
	return mid_x(z) - Trenches.CELL * 0.5


## Two who are down here: is there nothing between them?
func clear(a: Vector3, b: Vector3) -> bool:
	return place.solids.ray(a + Vector3.UP * 0.6, b + Vector3.UP * 0.6, 0.12).is_empty()


## Where to go next on the way from a to b along the trench.
func along(a: Vector3, b: Vector3) -> Vector2:
	var i := _tile_of(a)
	var j := _tile_of(b)
	if i == j:
		return Vector2(b.x, b.z)
	var way := signi(j - i)
	var best := chain[i]
	for k in range(1, absi(j - i) + 1):
		var p := chain[i + way * k]
		if k > 1 and not clear(a, Vector3(p.x, a.y, p.y)):
			break
		best = p
	return best


func _tile_of(p: Vector3) -> int:
	var best := 0
	var least := INF
	for i in chain.size():
		var d := chain[i].distance_to(Vector2(p.x, p.z))
		if d < least:
			least = d
			best = i
	return best


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		eye.turn((e as InputEventMouseMotion).relative * (0.62 if _aim else 1.0))
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _hand() -> Vector2:
	if pad.is_valid():
		var h: Dictionary = pad.call()
		eye.turn(h.get("turn", Vector2.ZERO))
		_low_key = h.get("down", false)
		_fire = h.get("fire", false)
		_aim = h.get("aim", false)
		_use = h.get("use", false)
		return h.get("move", Vector2.ZERO)
	var mine := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_low_key = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_CTRL)
	_fire = mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_aim = mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	_use = Input.is_physical_key_pressed(KEY_E)
	return VetDash.keys()


# ================================================================ a frame

func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	var h := _hand() if not _busy or _down >= 0.0 else Vector2.ZERO
	var ducks := _low_key and not _was_low
	var fires := _fire and not _was_fire
	var uses := _use and not _was_use
	_was_fire = _fire
	_was_low = _low_key
	_was_use = _use
	_cool -= dt
	_since += dt
	_whistled += dt
	_bloom = move_toward(_bloom, 0.0, dt * 2.6)
	_cools(dt)
	if not _busy:
		man.want = eye.flat(h)
		if ducks:
			_low = not _low
			_ducked = true
		_up_for = 0.45 if _fire else _up_for - dt
		man.aiming = (_aim or _up_for > 0.0) and vent <= 0.0
		man.down = _low
		_point()
		man.look = man.aim_to
		man.turn_to = man.pos + eye.level() * 5.0 if _set_t < 0.0 else place.radio.table.global_position
		_at_the_set(uses, dt)
		if _fire and vent > 0.0 and vent < VENT - 0.5 and _cool <= 0.0:
			_cool = 0.4
			Sfx.play_from("switches", place, man.rig.muzzle(), -10.0, 0.05, 1.5)
		elif _fire and _cool <= 0.0 and vent <= 0.0 and man.ready():
			_shoot()
	elif state != LAST:
		man.want = Vector3.ZERO
		man.aiming = false
	_rounds()
	man.tick(dt)
	if _down >= 0.0:
		_lies(dt, ducks or fires)
	for e: Array in _soon.duplicate():
		if clock >= float(e[0]):
			_soon.erase(e)
			(e[1] as Callable).call()
	for d in droids:
		if d.alive():
			_keeps_foe(d)
			d.tick(dt)
	_they_parry()
	for m in with:
		m.tick(dt)
	_goes_on(dt)
	_heal(dt)
	_flares(dt)
	place.tick(dt)
	dress.phone.tick(dt)
	bits.tick(dt)
	_pool_t -= dt
	if _pool_t <= 0.0:
		_pool_t = 0.3
		for k: String in _pool:
			if (_pool[k] as Array).size() < 3:
				_keeps_one(k)
				break
	if _hiss != null:
		_hiss.volume_db = lerpf(_hiss.volume_db, _hiss_to, 1.0 - exp(-9.0 * dt))
	_screen()
	if state == LAST:
		return
	eye.shake = bits.jolt(clock)
	if _down >= 0.0:
		_sees_him_lie(dt)
		return
	eye.tick(man, dt)
	_over_ground()
	# (right behind one of the others: not through his helmet)
	for m in with:
		m.man.rig.visible = cam.position.distance_to(m.man.pos + Vector3.UP * 1.45) > 0.62 or not m.alive()
	# (he leans into it a little when he takes aim)
	if man.aiming:
		cam.fov = lerpf(cam.fov, cam.fov - (13.0 if _aim else 3.0), smoothstep(0.0, 1.0, man.rig.body.aim_w))


## He's down: it stays where it was, comes up a little and looks at him. (By the
## set he goes down behind it, and what one sees is Three's lamp.)
func _sees_him_lie(dt: float) -> void:
	var to := man.pos + Vector3.UP * 0.55
	var c := cam.position.lerp(Vector3(_from_there.x, minf(_from_there.y + 0.16, maxf(_from_there.y, 0.62)), _from_there.z), 1.0 - exp(-1.6 * dt))
	var way := (to + (cam.basis.x * 0.12) - c).normalized()
	cam.transform = Transform3D(cam.basis.orthonormalized().slerp(Basis.looking_at(way), 1.0 - exp(-3.4 * dt)), c) * bits.jolt(clock)
	man.rig.visible = true


## The camera is above the ground wherever it goes, and over the bags along the
## lip (they are higher towards the droids' lines).
func _over_ground() -> void:
	var c := cam.position
	var up := 0.85
	if not place.dug.has(place.dug.tile(c.x, c.z)):
		var off: float = place.dug.out_of(c.x, c.z)
		up = lerpf(0.25, 0.74 if c.x > man.pos.x else 0.52, smoothstep(0.0, 0.3, off)) if off < 9.0 else 0.4
	# (down in it: over the table, not under it)
	cam.position.y = maxf(c.y, _high(c.x, c.z) + up)
	dress.looks_from(cam.position, man.pos)


func _step(at: Vector3, speed: float) -> void:
	Sfx.play_from("step_ground", place, at, -13.0 + minf(speed, 5.0) * 1.2, 0.1)
	if randf() < 0.4:
		Sfx.play_from("armour_move", place, at, -20.0, 0.15, 1.1)


## Who stands where, for whoever walks round him.
func _rounds() -> void:
	mates.clear()
	_around.clear()
	for m in with:
		if m.alive():
			var c := [Vector2(m.man.pos.x, m.man.pos.z), 0.18]
			mates.append(c)
			_around.append(c)
	for d in droids:
		if d.about() and d.inside:
			# (nobody runs through one; but one that lands close doesn't throw him aside)
			var at := Vector2(d.pos.x, d.pos.z)
			_around.append([at, clampf(at.distance_to(Vector2(man.pos.x, man.pos.z)) - 0.3, 0.14, 0.36)])


# ================================================================ the waves

func _keeps_one(k: String) -> void:
	var r := RidgeTrenchDroid.made(k)
	r.visible = false
	r.process_mode = Node.PROCESS_MODE_DISABLED
	place.add_child(r)
	_pool[k].append(r)


func up_now() -> int:
	return droids.filter(func(d: RidgeTrenchDroid) -> bool: return d.alive()).size()


## Clear of the trees.
func _open(p: Vector2) -> Vector2:
	for i in 3:
		for e: Array in trees:
			var d: Vector2 = p - e[0]
			var r := float(e[1]) + 0.75
			if d.length() < r:
				p = (e[0] as Vector2) + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * r
	return p


func _sends(e: Array) -> void:
	var what: String = e[0]
	var d := RidgeTrenchDroid.new()
	var more := {"late": e[1]}
	if not (_pool[what] as Array).is_empty():
		more["rig"] = _pool[what].pop_front()
	if what == "blade":
		more["over"] = e[4]
	else:
		var stands := []
		for p: Array in e.slice(4):
			var at := Vector2(p[0], p[1]) if float(p[0]) != LIP else Vector2(lip_x(p[1]) - _rng.randf_range(0.8, 1.15), p[1])
			stands.append(_open(at) if float(p[0]) != LIP else at)
		more["stands"] = stands
	d.setup(self, what, _open(Vector2(e[2], e[3])), more)
	d.may = _may
	d.fired.connect(_incoming)
	d.cuts.connect(_cut_lands)
	d.lands.connect(_lands)
	d.fell.connect(_fell)
	droids.append(d)


func _next_stage() -> void:
	for e: Array in WAVES[wave][_stage].who:
		_sends(e)
	_note("wave %d stage %d" % [wave, _stage])
	_stage += 1
	_tidy()


## Where everybody is at the start of a wave.
func _starts() -> void:
	state = FIGHT
	_stage = 0
	wave_t = 0.0
	_said = 0
	_behind = false
	hurt = 0.0
	heat = 0.0
	vent = 0.0
	_since = 9.0
	_whistled = 9.0
	_low = false
	_flared = false
	_set_t = -1.0
	_soon.clear()
	man.put(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(START.x, 0, START.y)))
	man.aim_to = man.pos + Vector3(-12, 1.5, 0)
	eye.yaw = PI * 0.5 + (0.30 if wave == 0 else 0.0)
	eye.pitch = -0.05
	eye.snap(man)
	for m in with:
		if m.who == "c" and _hit_c and wave >= 2:
			continue
		if m.who == "c":
			_hit_c = false
		m.again()
	_busy = false


func _goes_on(dt: float) -> void:
	wave_t += dt
	match state:
		FIGHT:
			var stages: Array = WAVES[wave]
			if _stage < stages.size():
				var s: Dictionary = stages[_stage]
				if _stage == 0 or up_now() <= int(s.get("left", 0)) or wave_t > float(s.get("after", 99.0)):
					_next_stage()
			_talk(SAID[wave])
			_watch_out()
			if wave == 3 and not _flared and wave_t > 1.4:
				_goes_up()
			# (while he lies there it isn't over: that wave comes again)
			if _stage >= stages.size() and up_now() == 0 and _down < 0.0:
				_wave_over()
		REST:
			_talk(AFTER[wave])
			if wave == 2 and wave_t > 2.4:
				_sees_to_him()
			if wave == 2:
				# (all one hears for a moment is the set)
				_hiss_to = -7.0 if wave_t > 2.0 and wave_t < 8.6 else -26.0
			if wave_t > float(BREATH[wave]):
				wave += 1
				_moves_on()
		QUIET:
			_breaths.volume_db = lerpf(_breaths.volume_db, -9.0, 1.0 - exp(-1.2 * dt))
			man.sway.breath = 1.0
			if wave_t > 6.0 and _set_t < 0.0:
				_last_look()
		LAST:
			_breaths.volume_db = lerpf(_breaths.volume_db, -12.0, 1.0 - exp(-1.2 * dt))
			_looks_at_it(dt)


## On to the next one, wherever he is.
func _moves_on() -> void:
	state = FIGHT
	_downs = 0
	_stage = 0
	wave_t = 0.0
	_said = 0
	lying.append_array(droids)
	droids.clear()
	if _set_t < 0.0:
		_hiss_to = -60.0


func _wave_over() -> void:
	_note("wave %d over, %d hits, hurt %.2f, theirs %d of %d" % [wave, hits, hurt, theirs, downed])
	wave_t = 0.0
	_said = 0
	if wave + 1 < WAVES.size():
		state = REST
		reached.emit({"at": wave + 1})
		return
	state = QUIET
	hud.goal("")
	_goal = ""
	if MUSIC != "":
		Sfx.music("", MUSIC_DB, 3.0)
	_breaths.play()


## What lies about: no more of it than one can see, and never gone before your eyes.
func _tidy() -> void:
	var dead: Array = lying + droids.filter(func(d: RidgeTrenchDroid) -> bool: return not d.alive())
	var over_ := dead.size() - 10
	for d: RidgeTrenchDroid in dead:
		if over_ <= 0:
			return
		var at: Vector3 = d.wrecked.body().global_position if is_instance_valid(d.wrecked) and d.wrecked.body() != null else d.pos
		if cam.is_position_in_frustum(at) and at.distance_to(cam.global_position) < 12.0:
			continue
		d.away()
		lying.erase(d)
		droids.erase(d)
		over_ -= 1


# ================================================================ who is at whom

## Everybody who comes picks somebody: most of them you.
func _keeps_foe(d: RidgeTrenchDroid) -> void:
	if d.foe != null and (d.foe.mode != VetDashMan.DEAD) and (d.kind == "blade" or not d.firing() or d.shots % 3 != 0):
		return
	if d.foe != null and d.kind == "gun" and d.has_meta("chose") and int(d.get_meta("chose")) == d.shots:
		return
	d.set_meta("chose", d.shots)
	var all := []
	for m in with:
		if m.alive() and not m.man.busy():
			all.append(m.man)
	if d.kind == "blade":
		# (never more than two of them for you, and one at first)
		var at_him := droids.filter(func(o: RidgeTrenchDroid) -> bool: return o != d and o.alive() and o.kind == "blade" and o.foe == man).size()
		var z := d.over
		all.sort_custom(func(a: RidgeTrenchMan, b: RidgeTrenchMan) -> bool: return absf(a.pos.z - z) < absf(b.pos.z - z))
		d.foe = man if at_him < (1 if wave == 0 else 2) and not _busy and (_rng.randf() < 0.72 or all.is_empty()) or all.is_empty() else all[0]
		if wave == 0:
			d.foe = man if d.over > 0.0 or with[0].man == null else with[0].man
		return
	d.foe = man if not _busy and (_rng.randf() < 0.62 or all.is_empty()) or all.is_empty() else all[_rng.randi() % all.size()]


## No more than so many of them fire at a time.
func _may(d: RidgeTrenchDroid) -> bool:
	if _busy:
		return false
	var n := 0
	for o in droids:
		if o != d and o.firing():
			n += 1
	return n < (3 if wave == 3 else 2)


## For one of the others: which of them he takes on.
func sees(m: RidgeTrenchMate) -> RidgeTrenchDroid:
	var best: RidgeTrenchDroid = null
	var least := INF
	for d in droids:
		if not d.about():
			continue
		var far := d.pos.distance_to(m.man.pos)
		var cost := far + _rng.randf() * 1.5
		if d.inside:
			if far > 11.0 or not clear(m.man.pos, d.pos):
				continue
			cost -= 6.0 if d.foe != m.man else 14.0
		elif far > 14.0 or d.mode == RidgeTrenchDroid.RUNS and far > 9.0:
			continue
		for o in with:
			if o != m and o.target == d:
				cost += 2.5
		if cost < least:
			least = cost
			best = d
	return best


## Nobody of ours in the way.
func free_for(m: RidgeTrenchMate, d: RidgeTrenchDroid) -> bool:
	var from := m.man.rig.muzzle()
	var to := d.middle() - from
	var far := to.length()
	for o: RidgeTrenchMan in [man] + with.map(func(x: RidgeTrenchMate) -> RidgeTrenchMan: return x.man):
		if o != m.man:
			var s := o.struck(from, to / far, 0.12)
			if s > 0.0 and s < far:
				return false
	return true


## They hit something now and then: you do most of it.
func mate_fires(m: RidgeTrenchMate, d: RidgeTrenchDroid) -> void:
	var from := m.man.rig.muzzle()
	var p := 0.34 if d.inside else lerpf(0.24, 0.12, clampf(d.pos.distance_to(m.man.pos) / 14.0, 0.0, 1.0))
	if theirs * 10 > downed * 4:
		p *= 0.3
	if d.foe == man and d.kind == "blade" and d.far() < 3.0:
		p *= 0.5
	if wave_t > 48.0:
		p *= 2.0
	p *= 1.0 + 0.35 * _downs
	var on := _rng.randf() < p
	var to := d.middle()
	var way := (to - from).normalized()
	if not on:
		var side := way.cross(Vector3.UP).normalized()
		to += side * _rng.randf_range(0.35, 0.8) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.3, 0.5)
		way = (to - from).normalized()
	m.man.shot()
	_muzzle(from, way, BLUE, 0.8)
	_glows(from, BLUE, 0.30)
	Sfx.play_from("blaster_clone", place, from, -3.5, 0.06)
	if on:
		var h: Dictionary = place.solids.ray(from, to)
		if h.is_empty():
			var secs := _bolt(from, to, BLUE, "air")
			_soon.append([clock + secs, func() -> void:
				_strikes(to, way)
				if d.about() and d.hit(to, way):
					theirs += 1])
			return
	_flies(from, way, BLUE, 26.0)


## Those of them who have a blade over them: a rifle across it.
func _they_parry() -> void:
	for d in droids:
		if d.mode == RidgeTrenchDroid.CUTS and not d.warned and d.foe != man and d.lands_in() < CloseFx.PARRY / 1.3:
			d.warned = true
			for m in with:
				if m.man == d.foe and m.alive():
					m.parries(d)


# ================================================================ what they do to you

## A bolt that hits nobody: into the trees, the lip or the mud.
func _flies(from: Vector3, way: Vector3, col: Color, reach: float) -> Vector3:
	var h: Dictionary = place.solids.ray(from, from + way * reach)
	var most := reach * float(h.t) if not h.is_empty() else reach
	var g := _earth(from, way, most)
	var to := from + way * minf(g, most)
	var secs := _bolt(from, to, col, "ground" if g < most else ("cover" if not h.is_empty() else "air"))
	if g < most or not h.is_empty() and h.tag != "table":
		_soon.append([clock + secs, func() -> void: mud(to, 16, 0.7)])
	return to


## A bolt, and what comes out of the barrel: the fog lies over everything here,
## but not over those, or one wouldn't know where one is fired at from.
func _bolt(from: Vector3, to: Vector3, col: Color, what: String) -> float:
	var n := fx.get_child_count()
	var ours := col == BLUE
	var secs := fx.bolt(from, to, OURS if ours else col, what, 0.95)
	through_fog(n)
	if secs > 0.0:
		var b := fx.get_child(n) as Node3D
		if ours:
			b.scale = Vector3(THICK, THICK, 1.2)
		# (the mist is laid over what is solid: not over what one sees through)
		((b.get_child(0) as MeshInstance3D).material_override as BaseMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return secs


## A bolt of ours has got one of them.
func _strikes(at: Vector3, way: Vector3) -> void:
	var n := fx.get_child_count()
	fx.impact(at, way, "armour", OURS, 1.15)
	through_fog(n)


func _muzzle(at: Vector3, way: Vector3, col: Color, size := 1.0) -> void:
	var n := fx.get_child_count()
	fx.muzzle(at, way, col, size)
	through_fog(n)


func through_fog(from: int) -> void:
	for i in range(from, fx.get_child_count()):
		var c := fx.get_child(i)
		for m: Node in [c] + c.get_children():
			if m is GeometryInstance3D and (m as GeometryInstance3D).material_override is BaseMaterial3D:
				((m as GeometryInstance3D).material_override as BaseMaterial3D).disable_fog = true


## Mud thrown up: clods. (BattleFx's are made for a battlefield one sees from
## further off; here they fly past his helmet.)
func mud(at: Vector3, n: int, power: float) -> void:
	fx.dirt(at, n, power)
	if _clod == null:
		_clod = SphereMesh.new()
		_clod.radius = 0.016
		_clod.height = 0.024
		_clod.radial_segments = 6
		_clod.rings = 3
	(fx.get_child(fx.get_child_count() - 1) as CPUParticles3D).mesh = _clod


## The fog takes the colour of what is fired in it.
func _glows(at: Vector3, col: Color, power: float, secs := 0.16) -> void:
	if place.mist._spots.size() < 5:
		place.mist.flash(at, power, secs, col)


func _incoming(d: RidgeTrenchDroid, from: Vector3) -> void:
	var m := d.foe
	if m == null:
		return
	if wave == 1 and not _hit_c and wave_t > 6.5 and not _busy:
		_hits_c(d, from)
		return
	var chest := m.chest() + Vector3.UP * 0.1
	var way := (chest - from).normalized()
	_muzzle(from, way, RED, 1.05)
	_glows(from, RED, 0.55)
	Sfx.play_from("blaster_light", place, from, 0.0, 0.05)
	var far := from.distance_to(chest)
	var on_him := false
	if m == man:
		var p := lerpf(0.5, 0.2, clampf((far - 2.0) / 12.0, 0.0, 1.0))
		if man.speed > 2.6:
			p *= 0.55
		if man.hidden():
			p *= 0.8 if far < 4.0 else 0.0
		if _since < 0.8 or wave_t < 2.5:
			p = 0.0
		# (the third time they aren't as good as they were the first)
		p *= pow(0.78, _downs)
		on_him = _rng.randf() < p
	if not on_him:
		var side := way.cross(Vector3.UP).normalized()
		var to := chest + side * _rng.randf_range(0.42, 1.1) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.6, 0.5)
		way = (to - from).normalized()
		var end := _flies(from, way, RED, far + 14.0)
		if m == man:
			_past(from, end)
		return
	var h: Dictionary = place.solids.ray(from, chest)
	if not h.is_empty():
		_past(from, _flies(from, way, RED, far))
		return
	var secs := _bolt(from, chest, RED, "air")
	_soon.append([clock + secs, func() -> void:
		# (he may have got out of its way)
		if (man.chest() + Vector3.UP * 0.1).distance_to(chest) < 0.55 and not _busy:
			_hit(way, HURT)
			fx.impact(man.chest(), way, "body", RED, 0.9)])


## One of the three goes down.
func _hits_c(d: RidgeTrenchDroid, from: Vector3) -> void:
	var c := _mate("c")
	_hit_c = true
	c.man.down = false
	var to := c.man.pos + Vector3.UP * 1.3
	var way := (to - from).normalized()
	_muzzle(from, way, RED, 1.05)
	_glows(from, RED, 0.55)
	Sfx.play_from("blaster_light", place, from, 0.0, 0.05)
	var secs := _bolt(from, to, RED, "body")
	_soon.append([clock + secs, func() -> void:
		Voice.grunt(VOICES.c, "hurt", {"at": c.man.rig, "db": 3.0})
		c.man.stop_it()
		c.man.dies(Vector3(way.x, 0, way.z).normalized() * 2.0 + Vector3.UP * 0.4)
		_say("b", "Man down!")
		_say("sgt", "Keep shooting!")])


func _mate(who: String) -> RidgeTrenchMate:
	for m in with:
		if m.who == who:
			return m
	return null


## He went down before this one began.
func _lies_already() -> void:
	_hit_c = true
	var c := _mate("c")
	c.man.dies(Vector3(0.9, 0.2, 0.2))


## Somebody has a moment for him now.
func _sees_to_him() -> void:
	var a := _mate("a")
	if a.has_meta("went") or a.man.busy():
		return
	a.set_meta("went", true)
	a.tends = _mate("c").man


## A bolt that goes by his ear.
func _past(from: Vector3, to: Vector3) -> void:
	var c := man.chest() + Vector3.UP * 0.3
	var p := Geometry3D.get_closest_point_to_segment(c, from, to)
	if p.distance_to(c) < 1.7:
		_soon.append([clock + from.distance_to(p) / BattleFx.SPEED, func() -> void:
			_whistled = 0.0
			Sfx.play_from("bolt_past", place, p, -6.0, 0.12)])


## Its edge is there: him, or a rifle, or nothing.
func _cut_lands(d: RidgeTrenchDroid) -> void:
	var m := d.foe
	if m == null or m.mode == VetDashMan.DEAD or not d.reaches(m.pos) or not clear(d.pos, m.pos):
		return
	var way := ((m.pos - d.pos) * Vector3(1, 0, 1)).normalized()
	var spot := (m.pos + Vector3.UP * 1.25 + (d.rig as BladeRig).tip()) * 0.5
	if m != man:
		Sfx.play_from("blade_clash", place, spot, 1.0, 0.05)
		fx.sparks(spot, -way + Vector3.UP * 0.6, 22, CloseFx.PALE, 1.5)
		fx.flash(spot, CloseFx.PALE, 3.0, 4.0, 0.16)
		_glows(spot, CloseFx.PALE, 0.3)
		m.rig.body.rock(way, 1.2)
		d.thrown(-way, 2.2, 0.75)
		return
	if _busy:
		return
	Sfx.play_from("blade_hit", place, spot, 2.0, 0.05)
	fx.sparks(spot - way * 0.15, Vector3.UP * 0.7 - way * 0.4, 14, CloseFx.HOT, 1.2)
	fx.flash(spot, CloseFx.PALE, 2.0, 3.0, 0.12)
	_hit(way, SLASH)


func _lands(d: RidgeTrenchDroid) -> void:
	var far := d.pos.distance_to(man.pos)
	Sfx.play_from("boots_land", place, d.pos, 1.0, 0.08, 0.9)
	Sfx.play_from("water_splash", place, d.pos, -9.0, 0.1, 1.2)
	mud(d.pos + Vector3.UP * 0.05, 28, 0.95)
	bits.shake = maxf(bits.shake, 0.55 * clampf(1.0 - far / 6.0, 0.0, 1.0))
	_note("lands %s %.1f m" % [d.kind, far])


func _fell(d: RidgeTrenchDroid) -> void:
	downed += 1
	_glows(d.pos + Vector3.UP, Color(1.0, 0.6, 0.25), 0.3, 0.3)
	_note("down %d (%s, %.0f m)" % [downed, d.kind, d.pos.distance_to(man.pos)])


func _hit(way: Vector3, much: float) -> void:
	hits += 1
	hurt += much
	_since = 0.0
	_note("hit %d hurt %.2f" % [hits, hurt])
	hud.hit(0.9)
	bits.shake = 0.8
	if _set_t >= 0.0:
		_lets_it_go()
	if hurt >= 1.0:
		_falls(way)
		return
	Voice.grunt("rook", "hurt", {"at": man.rig, "db": 1.0})
	if man.rig.body != null:
		man.rig.body.rock(Vector3(way.x, 0, way.z), 0.9)
	man.shove = Vector3(way.x, 0, way.z) * 1.6
	man.sway.breath = 1.0


func _heal(dt: float) -> void:
	if _since > HEAL_AFTER and not _busy:
		hurt = move_toward(hurt, 0.0, HEAL * dt)


## Down. They shout for him, and it's that wave again.
func _falls(way: Vector3) -> void:
	_busy = true
	restarts += 1
	_downs += 1
	_note("down in wave %d" % wave)
	hud.hush()
	hud.prompt()
	hud.dark(0.0)
	vent = 0.0
	heat = 0.0
	sight.show_to = 0.0
	man.aiming = false
	man.dies(Vector3(way.x, 0.0, way.z).normalized() * 2.2 + Vector3.UP * 0.4)
	if quick:
		_reset()
		return
	Sfx.play_from("hit_armour", place, man.pos + Vector3.UP, 3.0, 0.06, 0.85)
	_from_there = cam.position
	_down = 0.0


## `pressed`: whoever has seen it doesn't have to wait.
func _lies(dt: float, pressed: bool) -> void:
	if _fading:
		return
	var was := _down
	_down += dt
	if was < 0.5 and _down >= 0.5:
		var l: Array = DOWN[(restarts - 1) % DOWN.size()]
		_say(l[0], l[1], true)
	if _down > 2.2 or _down > 0.8 and pressed:
		_fading = true
		await hud.fade_out(0.4)
		if ended:
			return
		hud.hush()
		_down = -1.0
		_fading = false
		_reset()
		hud.fade_in(0.5)


## That wave from its start.
func _reset() -> void:
	fx.clear()
	bits.clear()
	for d in droids:
		d.away()
	droids.clear()
	_burns_out()
	dress.phone.node.transform = dress.phone.rest
	dress.phone.man = null
	_hiss_to = -60.0
	_starts()


# ================================================================ your rifle

## What the middle of the screen is on.
func _point() -> void:
	var o := cam.global_position
	var way := eye.ahead()
	# (from him on: not what is between the camera and his back)
	var skip_ := maxf(0.0, (man.pos + Vector3.UP * 1.3 - o).dot(way))
	var from := o + way * skip_
	var most := FAR
	var h: Dictionary = place.solids.ray(from, from + way * FAR)
	if not h.is_empty():
		most = float(h.t) * FAR
	most = _earth(from, way, most)
	_on = null
	for d in droids:
		var s := d.struck(from, way, 0.05 + clampf(d.pos.distance_to(man.pos) * 0.012, 0.0, 0.14))
		if s > 0.0 and s < most:
			most = s
			_on = d
	var to := from + way * maxf(most, 2.0)
	man.aim_to = to if man.aim_w() > 0.5 else man.aim_to.lerp(to, 0.5)
	# (whoever of the others is in the way gets his head down)
	if man.aiming:
		var a := man.pos + Vector3.UP * 1.4
		var w := (to - a).normalized()
		for m in with:
			if m.alive():
				var s := HubWalk.ray_cylinder(a, w, m.man.pos, 0.34, 1.8)
				if s > 0.0 and s < a.distance_to(to):
					m.ducks = 0.7


func _shoot() -> void:
	_cool = RATE
	_quiet = 0.0
	shots += 1
	_fired = true
	var from := man.rig.muzzle()
	var to := man.aim_to
	var wild := 0.004 + 0.012 * _bloom + 0.012 * clampf(man.speed / RidgeTrenchMan.AIM_RUN, 0.0, 1.0) * (0.5 if _aim else 1.0)
	if _on == null:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * wild * from.distance_to(to)
		var w := (to - from).normalized()
		var x := w.cross(Vector3.UP).normalized()
		to += (x * cos(a) + x.cross(w) * sin(a)) * r
	_bloom = minf(1.0, _bloom + 0.22)
	heat += HEAT
	man.shot()
	var way := (to - from).normalized()
	_muzzle(from, way, BLUE, 1.0)
	_glows(from + way * 0.5, BLUE, 0.34)
	Sfx.play_from("blaster_clone", place, from, 1.0, 0.04)
	if heat >= 1.0:
		_too_hot()
	bits.shake = maxf(bits.shake, 0.2)
	eye.pitch = minf(VetRunCam.UP, eye.pitch + 0.003)
	var d := _on
	# What stands in its way after all, from where he holds it.
	var h: Dictionary = place.solids.ray(from, to)
	if d == null or not h.is_empty() and float(h.t) < 0.97:
		_flies(from, way, BLUE, FAR)
		return
	var secs := from.distance_to(to) / BattleFx.SPEED
	if d.mode in [RidgeTrenchDroid.RUNS, RidgeTrenchDroid.HUNTS]:
		to += d.vel * secs
	_bolt(from, to, BLUE, "air")
	_soon.append([clock + secs, func() -> void:
		_strikes(to, way)
		if d.about():
			d.hit(to, way)
			sight.hit()])


## It shuts itself off: he holds it away from him, and the steam goes.
func _too_hot() -> void:
	heat = 1.0
	vent = VENT
	_steam = 0.0
	Sfx.play_from("gun_vent", place, man.rig.muzzle(), 0.0, 0.04)


func _cools(dt: float) -> void:
	_quiet += dt
	if vent > 0.0:
		vent -= dt
		heat = clampf(vent / VENT, 0.0, 1.0)
		if vent <= 0.0:
			vent = 0.0
			heat = 0.0
			Sfx.play_from("rifle_check", place, man.rig.muzzle(), -8.0, 0.05, 1.2)
	elif _quiet > COOL_AFTER:
		heat = move_toward(heat, 0.0, COOL * dt)
	_steam -= dt
	if _steam <= 0.0 and man.mode != VetDashMan.DEAD and (vent > 0.35 or heat > 0.62):
		_steam = 0.07 if vent > 0.0 else 0.16
		var k := clampf(vent / VENT, 0.0, 1.0) if vent > 0.0 else 0.25
		fx.puff(man.rig.muzzle() + Vector3.UP * 0.02, 3 if vent > 0.0 else 1, Color(0.62, 0.68, 0.76, 0.12 + 0.26 * k), 0.12 + 0.16 * k, 0.6 + 0.7 * k, 0.7)


# ================================================================ the set

func by_the_set() -> bool:
	var p: Vector3 = place.at_set.origin
	return Vector2(man.pos.x - p.x, man.pos.z - p.z).length() < 0.66


## Three's lamp is lit. He takes the handset, says who he wants, and listens.
func _at_the_set(uses: bool, dt: float) -> void:
	if _set_t < 0.0:
		if uses and by_the_set() and man.mode == VetDashMan.FREE:
			_set_t = 0.0
			_set_said = false
			_set_open = false
			_low = false
			dress.phone.take(man)
		return
	_set_t += dt
	man.aiming = false
	_up_for = 0.0
	# (somebody wants something of him: he lets it fall)
	if man.want.length() > 0.3 or _fire or _aim:
		if _set_t > 0.25:
			_lets_it_go()
			return
	man.want = Vector3.ZERO
	man.look = place.radio.lamps[0].global_position
	if _set_t > 0.92 and not _set_said:
		_set_said = true
		Sfx.play("ui_click", -7.0, 0.05, 0.7)
		_say("rook", TRIES[tries % TRIES.size()], true)
		tries += 1
		_note("tries the set %d" % tries)
	if _set_t > 1.75 and not _set_open:
		# (he lets go of the key: nobody. The line only hums)
		_set_open = true
		Sfx.play("radio_open", -10.0, 0.05, 0.8)
		_hiss_to = -3.0
	if _set_t > 3.5 and dress.phone.held() and dress.phone.off < 0.0:
		_hiss_to = -60.0
		dress.phone.put_back()
	if _set_t > 4.05:
		_set_t = -1.0


func _lets_it_go() -> void:
	_set_t = -1.0
	_hiss_to = -60.0
	dress.phone.put_back(true)


# ================================================================ the last of it

## It's quiet. The set as one saw it before, and the lamp.
func _last_look() -> void:
	state = LAST
	_last_t = 0.0
	_busy = true
	hud.prompt()
	sight.show_to = 0.0
	if not quick:
		await hud.fade_out(0.35)
		if ended:
			return
	var c: Dictionary = place.cams["set"]
	cam.transform = Transform3D(Basis.IDENTITY, c.at).looking_at(c.look)
	dress.looks_from(c.at, c.at)
	cam.fov = c.fov
	man.rig.visible = true
	man.goal = null
	man.want = Vector3.ZERO
	man.down = false
	man.put(Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.25), Vector3(-29.95, 0, 0.62)))
	man.turn_to = man.pos + Vector3(-5, 0, 1.0)
	man.look = man.pos + Vector3(-6, 1.3, 1.5)
	_last_t = 0.0
	hud.fade_in(0.6)
	_last_t = 0.001


func _looks_at_it(dt: float) -> void:
	if _last_t <= 0.0:
		return
	_last_t += dt
	man.sway.breath = 1.0
	if _last_t > 1.9:
		# (he turns round to it)
		man.turn_to = Vector3(place.radio.table.global_position.x, 0, 0.1)
		man.look = place.radio.lamps[0].global_position
	var c: Dictionary = place.cams["set"]
	var k := smoothstep(0.0, 7.0, _last_t)
	cam.transform = Transform3D(Basis.IDENTITY, (c.at as Vector3) + Vector3(-0.05 * k, -0.03 * k, 0)).looking_at(c.look)
	cam.fov = lerpf(c.fov, float(c.fov) * 0.92, k)
	if _last_t > (1.0 if quick else 5.6) and not _fading:
		_fading = true
		if not quick:
			await hud.fade_out(1.0)
		_end()


## One man in a helmet, out of breath.
static var _air: AudioStreamWAV
static func breathing() -> AudioStreamWAV:
	if _air != null:
		return _air
	const HZ := 22050
	const LONG := 2.3
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var n := int(HZ * LONG)
	var data := PackedByteArray()
	data.resize(n * 2)
	var a := 0.0
	var b := 0.0
	var c := 0.0
	for i in n:
		var t := float(i) / HZ
		# in, quick and thin; out, longer and lower
		var in_ := smoothstep(0.05, 0.40, t) * (1.0 - smoothstep(0.62, 0.86, t))
		var out_ := smoothstep(1.02, 1.18, t) * (1.0 - smoothstep(1.35, 2.15, t))
		var x := r.randf_range(-1.0, 1.0)
		var f := 0.34 * in_ + 0.17 * out_ + 0.05
		a += (x - a) * f
		b += (a - b) * f
		c += (b - c) * 0.035
		var s := (b - c) * (0.75 * in_ + 1.25 * out_)
		data.encode_s16(i * 2, int(clampf(s * 1.5, -1.0, 1.0) * 24000.0))
	_air = AudioStreamWAV.new()
	_air.format = AudioStreamWAV.FORMAT_16_BITS
	_air.mix_rate = HZ
	_air.data = data
	_air.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_air.loop_end = n
	return _air


# ================================================================ a flare

const FLARE := 30.0              ## seconds it burns
const FLARE_AT := Vector3(-47.0, 13.0, -5.0)

## Somebody down the line has sent one up: it hangs in the fog behind them, and
## all of them are dark against it.
func _goes_up() -> void:
	_flared = true
	_flare_t = 0.0
	Sfx.play_from("boom_grenade", place, Vector3(-30, 1, -22), -16.0, 0.05, 1.7)
	if _flare == null:
		_flare = Node3D.new()
		place.add_child(_flare)
		for e: Array in [[1.1, 0.95], [6.5, 0.30]]:
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * float(e[0])
			m.mesh = q
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.material_override = RidgeTrenchDroid.glare(Color(0.92, 0.96, 1.0))
			m.set_meta("k", e[1])
			_flare.add_child(m)
		var p := Sfx.loop_at("flare_burn", _flare, -6.0, 14.0, 90.0)
		if p != null:
			p.name = "Burns"
		_sun = [place.sun.light_energy, place.sun.light_color, place.sun.transform]
	_flare_spot = {"at": FLARE_AT, "age": 0.0, "long": 9999.0, "power": 0.0, "col": Color(0.80, 0.90, 1.0)}


func _flares(dt: float) -> void:
	if _flare_t < 0.0:
		return
	_flare_t += dt
	var k := smoothstep(0.3, 1.3, _flare_t) * (1.0 - smoothstep(FLARE - 4.0, FLARE, _flare_t))
	k *= 0.90 + 0.07 * sin(_flare_t * 23.0) + 0.05 * sin(_flare_t * 41.0 + 1.0)
	var at := FLARE_AT + Vector3(1.0 * sin(_flare_t * 0.5), 2.0 * smoothstep(0.0, 1.0, _flare_t) - 0.22 * _flare_t, _flare_t * 0.12 + 0.8 * sin(_flare_t * 0.37))
	_flare.position = at
	for m: MeshInstance3D in _flare.find_children("*", "MeshInstance3D", false, false):
		(m.material_override as StandardMaterial3D).albedo_color.a = k * float(m.get_meta("k"))
	place.sun.light_energy = lerpf(_sun[0], 0.85, k)
	place.sun.light_color = (_sun[1] as Color).lerp(Color(0.74, 0.85, 1.0), k)
	# (the light comes from it, while it burns)
	if _flare_t < 0.35:
		place.sun.look_at_from_position(at, Vector3(-29.0, 0.0, 0.0))
	_flare_spot.at = at + Vector3(0, -6.0, 0)
	_flare_spot.power = 0.85 * k
	if not place.mist._spots.has(_flare_spot):
		place.mist._spots.append(_flare_spot)
	if _flare_t > FLARE:
		_burns_out()


func _burns_out() -> void:
	if _flare_t < 0.0:
		return
	_flare_t = -1.0
	place.mist._spots.erase(_flare_spot)
	place.sun.light_energy = _sun[0]
	place.sun.light_color = _sun[1]
	place.sun.transform = _sun[2]
	for m: MeshInstance3D in _flare.find_children("*", "MeshInstance3D", false, false):
		(m.material_override as StandardMaterial3D).albedo_color.a = 0.0


# ================================================================ what is on the glass, and what is said

func _say_goal(text: String) -> void:
	if text != _goal:
		_goal = text
		hud.goal(text)


func _screen() -> void:
	sight.show_to = 0.0 if _busy or _set_t >= 0.0 or state == QUIET else (1.0 if man.aiming else 0.55)
	sight.on = _on != null and not _busy
	sight.heat = heat
	sight.hot = vent > 0.0
	sight.spread = clampf(_bloom * 0.6 + 0.5 * clampf(man.speed / RidgeTrenchMan.AIM_RUN, 0.0, 1.0), 0.0, 1.0) * (0.55 if _aim else 1.0)
	if _busy:
		return
	hud.dark(clampf(hurt, 0.0, 1.0) * 0.75)
	if _set_t >= 0.0:
		hud.prompt()
	elif by_the_set() and not man.aiming and (state != FIGHT or wave_t > 3.0 or wave > 0):
		hud.prompt("E", "Try Hole Three")
	elif not _fired and wave_t > 0.5:
		hud.prompt("Click", "Fire")
	elif wave == 1 and state == FIGHT and not _ducked and wave_t > 2.0 and wave_t < 12.0:
		hud.prompt("SPACE", "Get down")
	else:
		hud.prompt()


func _say(who: String, text: String, now := false) -> void:
	hud.radio(VOICES[who], NAMES[who], text, now)


func _talk(lines: Array) -> void:
	if _said < lines.size() and wave_t >= float(lines[_said][0]):
		_say(lines[_said][1], lines[_said][2], wave_t < 0.5)
		_said += 1


## One of them has come down behind his back.
func _watch_out() -> void:
	if _behind or _busy:
		return
	for d in droids:
		if d.inside and d.about() and d.foe == man and d.far() > 2.0 and d.far() < 7.0 and d.t > 0.15:
			var to := ((d.pos - cam.global_position) * Vector3(1, 0, 1)).normalized()
			if to.dot(eye.level()) < -0.2:
				_behind = true
				if not hud.talking():
					_say("sgt" if d.over < 1.0 else "a", "Behind you, Rook!", true)


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])
