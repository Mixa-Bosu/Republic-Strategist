class_name RidgeWalk
extends VetPart
## Out along the wire to the three listening holes: what the walk with the soup
## (RidgeSoup) and the one in the dark (RidgeWire) have in common. You are
## Private Rook, seen from behind; the stakes with their rags show the way; and
## whoever says something has his words over his head.
##
##   talk([["dibs", "I've got one."], 0.6, ["rook", "No."], func(): ...], then)
##   look_from(at, look, fov)      the camera stands there instead, back() it's yours again
##   closes_in(0.07)               and goes in slowly, by that much of the fov in the end

const LEASH := 6.5               ## metres off the wire he goes, no further
const BY_IT := 0.62              ## ... and no nearer than this while he follows it: it hangs at his knees

var _shut_at := 26.35            # how far west he may go (minus x): the trench is behind it

var you: RidgeWalker
var eye := VetRunCam.new()
var pad := Callable()            ## a test plays: () -> {"move": Vector2, "yaw": float, "low": bool, "run": bool, "use": bool, "skip": bool}
var words: RidgeWords
var rigs := {}                   ## who: the rig his words hang over
var voices := {}
var clock := 0.0
var busy := true                 ## he isn't yours just now
var held := false                ## another rig has his part (rigs.rook): yours stands still and isn't seen
var _use := false
var _use_was := false
var _skip := false
var _low_was := false
var _run := false
var _lines: Array = []
var _then := Callable()
var _pause := 0.0
var _stay := 0.0
var _who := ""
var _shot := {}                  # {at, look, fov}
var _shot_k := 0.0
var _shot_secs := 0.9
var _paths: Array[PackedVector2Array] = []       # what he keeps to: the wire, and whatever else there is to follow
var _noises: RidgeNoises
var _strayed := 0.0
var _side := 1.0                 # which side of the wire he is on: 1 his right as one goes out
var _own_words: Array = []


func set_up(called := "ridge", w := []) -> void:
	super(called, w)
	words = RidgeWords.new()
	hud.add_child(words)


## Rook, standing at `at_`. opts as RidgeMen.make.
func _enter(at_: Transform3D, opts: Dictionary) -> void:
	var o := {"set": "loco"}
	o.merge(opts, true)
	var r := RidgeMen.make(place, "rook", o)
	you = RidgeWalker.new()
	you.setup(r, place, place.solids, at_)
	you.on_step = _step
	rigs["rook"] = r
	eye.setup(cam, place.solids)
	eye.yaw = atan2(-at_.basis.z.x, -at_.basis.z.z)
	eye.pitch = -0.10
	var wire := PackedVector2Array()
	for k in ["three", "four", "five"]:
		wire.append_array(place.ways[k])
	_paths = [wire]
	_noises = RidgeNoises.new(place, place.hour != "dusk")
	_shuts()


## Where nobody walks: back over the trench, and into a hole.
func _shuts() -> void:
	for k: String in place.holes:
		var h: Vector3 = place.holes[k]
		place.boxes.append([Transform2D(0.0, Vector2(h.x, h.z)), Vector2(0.85 + 0.30, 1.70 + 0.30)])
	place.walls.append([Vector2(-1, 0), _shut_at])
	you.walk.walls = place.walls
	you.walk.boxes = place.boxes


func settle(ticks := 20) -> void:
	for i in ticks:
		you.tick(1.0 / 30.0)
	eye.snap(you)


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		eye.turn((e as InputEventMouseMotion).relative * (0.35 if _shot_k > 0.5 else 1.0))
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _hand() -> Vector2:
	var use := false
	var move := Vector2.ZERO
	if pad.is_valid():
		var h: Dictionary = pad.call()
		if h.has("yaw"):
			eye.yaw = float(h.yaw)
		if you.can == null:
			you.crouched = bool(h.get("low", you.crouched))
		_run = bool(h.get("run", false))
		use = bool(h.get("use", false))
		move = h.get("move", Vector2.ZERO)
	else:
		var low := Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
		if low and not _low_was and you.can == null:
			you.crouched = not you.crouched
		_low_was = low
		_run = Input.is_key_pressed(KEY_SHIFT)
		use = Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		move = VetDash.keys()
	_use = use and not _use_was
	_use_was = use
	return move


# ================================================================ a frame

func _process(delta: float) -> void:
	if place == null or ended or you == null:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	var h := _hand()
	if busy or you.busy():
		h = Vector2.ZERO
	var w := eye.flat(h)
	if h != Vector2.ZERO:
		w = _beside_it(_on_leash(w, dt))
	if not (busy and you.goal != null):
		you.want = w
	you.sprint = _run and w.length() > 0.1
	if you.sprint and you.crouched:
		you.crouched = false
	if not held:
		if not you.busy() and not busy:
			you.look = you.pos + Vector3.UP * 1.4 + eye.ahead() * 8.0
		you.tick(dt)
	_part(dt)
	if not busy and not held:
		_noises.tick(dt, you.pos)
	place.tick(dt)
	eye.tick(you, dt)
	_camera(dt)
	_talk(dt)


## What the part does every frame.
func _part(_dt: float) -> void:
	pass


## He doesn't lose the wire: out here nobody finds it again.
func _on_leash(w: Vector3, dt: float) -> Vector3:
	var p := Vector2(you.pos.x, you.pos.z)
	var near := p
	var least := INF
	for path in _paths:
		for i in path.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])
			if q.distance_to(p) < least:
				least = q.distance_to(p)
				near = q
	_strayed = maxf(0.0, _strayed - dt)
	if least < LEASH:
		return w
	var home := (near - p).normalized()
	var out := -(w.x * home.x + w.z * home.y)
	if out > 0.0:
		w += Vector3(home.x, 0, home.y) * out * smoothstep(LEASH, LEASH + 1.5, least)
		if least > LEASH + 0.6 and _strayed <= 0.0 and not talking():
			_strayed = 14.0
			_astray()
	return w


## Following the wire he keeps a step to the side of it. (Straight across it he
## goes as he likes.)
func _beside_it(w: Vector3) -> Vector3:
	var p := Vector2(you.pos.x, you.pos.z)
	var least := BY_IT
	var out := Vector2.ZERO
	for k in ["three", "four", "five"]:
		var way: PackedVector2Array = place.ways[k]
		for i in way.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])
			var d := q.distance_to(p)
			if d < least:
				least = d
				var on := (way[i + 1] - way[i]).normalized()
				var right := Vector2(-on.y, on.x)
				if d > 0.05:
					_side = 1.0 if (p - q).dot(right) >= 0.0 else -1.0
				out = (p - q) / d if d > 0.05 else right * _side
	if out == Vector2.ZERO:
		return w
	var to := Vector2(w.x, w.z)
	var along := 1.0 - absf(to.normalized().dot(out))
	to += out * smoothstep(0.0, 1.0, (BY_IT - least) / BY_IT * 2.0) * smoothstep(0.1, 0.6, along) * to.length()
	to = to.limit_length(w.length())
	return Vector3(to.x, w.y, to.y)


func _astray() -> void:
	talk([["rook", "Where's the wire?"]])


func _step(at: Vector3, speed: float) -> void:
	Sfx.play_from("step_ground", place, at, (-22.0 if you.is_low() else -12.0) + minf(speed, 5.0), 0.12, 0.84)
	if randf() < 0.25:
		Sfx.play_from("armour_move", place, at, -25.0, 0.15, 1.1)


# ================================================================ what they say

## Lines, one after another: [who, words, (opts: radio, stay, cps)], a number
## (seconds of nothing) or something to do. then: when they're all said.
func talk(lines: Array, then := Callable()) -> void:
	words.away()
	_lines = lines.duplicate()
	_then = then
	_pause = 0.0
	_who = ""


func talking() -> bool:
	return not _lines.is_empty() or words.line != null or _pause > 0.0 or _then.is_valid()


func _talk(dt: float) -> void:
	if words.line != null:
		words.go(dt)
		if _use and words.clock > 0.25:
			# (read it already)
			if words.said():
				_stay = 0.0
			else:
				words.clock = words.line.total
				words.go(0.0)
			_use = false
		if words.said():
			_stay -= dt
			if _stay <= 0.0:
				words.hush()
				_pause = 0.10
				if _lines.is_empty() or not _lines[0] is Array or _lines[0][0] != _who:
					words.away()
	elif _pause > 0.0:
		_pause -= dt
	else:
		while not _lines.is_empty():
			var e: Variant = _lines.pop_front()
			if e is Callable:
				(e as Callable).call()
				continue
			if e is float or e is int:
				_pause = float(e)
				break
			_says(e)
			break
		if _lines.is_empty() and words.line == null and _pause <= 0.0 and _then.is_valid():
			var f := _then
			_then = Callable()
			f.call()
	_hang(dt)


func _says(e: Array) -> void:
	var o: Dictionary = e[2] if e.size() > 2 else {}
	_who = e[0]
	words.say(_who, String(o.get("voice", RidgeSet.voice(_who))), e[1], bool(o.get("radio", false)), float(o.get("cps", 0.0)))
	_stay = float(o.get("stay", 0.55 + String(e[1]).length() * 0.020))
	var r: Variant = rigs.get(_who)
	if r is TrooperRig and (r as TrooperRig).has_meta("man"):
		((r as TrooperRig).get_meta("man") as RidgeHoleMan).speaks(words.line.total)


## The words hang over whoever says them; over the edge of the picture if he
## isn't in it.
func _hang(dt: float) -> void:
	var k := maxf(hud.scale.x, 0.01)
	var size := get_viewport().get_visible_rect().size
	var p := Vector2(size.x * 0.5, size.y * 0.74)
	words.side = 0
	var r: Variant = rigs.get(_who)
	if _who == "rook":
		p = Vector2(size.x * 0.5, size.y * 0.30)
		var top := you.head_at()
		if held and r is TrooperRig:
			top = (r as TrooperRig).bone_pos("head")
		if _shot_k < 0.5 or not cam.is_position_behind(top):
			p = cam.unproject_position(top + Vector3.UP * 0.30)
	elif r is Node3D or r is Vector3:
		var at: Vector3 = _over_him(r)
		if not cam.is_position_behind(at):
			p = cam.unproject_position(at)
			if p.x < -80.0 or p.x > size.x + 80.0:
				p.y = size.y * 0.4
	words.at(p / k, dt)


func _over_him(r: Variant) -> Vector3:
	if r is Vector3:
		return r
	if r is TrooperRig and (r as TrooperRig).is_inside_tree():
		return (r as TrooperRig).bone_pos("head") + Vector3.UP * 0.34
	return (r as Node3D).global_position + Vector3.UP * 1.95


# ================================================================ the camera

func look_from(at: Vector3, look: Vector3, fov := 45.0, secs := 1.1) -> void:
	_shot = {"at": at, "look": look, "fov": fov}
	_shot_secs = secs


func closes_in(by: float) -> void:
	_shot["in"] = by
	_shot["t"] = 0.0


func back(secs := 0.9) -> void:
	_shot_secs = secs
	_shot.erase("on")
	_shot["off"] = true


func _camera(dt: float) -> void:
	if _shot.is_empty():
		return
	_shot_k = move_toward(_shot_k, 0.0 if _shot.has("off") else 1.0, dt / maxf(_shot_secs, 0.01))
	# (what there is to do goes with the walking, not with a picture)
	hud._goal.modulate.a = 1.0 - smoothstep(0.0, 0.5, _shot_k)
	if _shot_k <= 0.0 and _shot.has("off"):
		_shot = {}
		you.rig.visible = not held
		return
	var e := TrooperRig.ease(_shot_k)
	var to := Transform3D(Basis.IDENTITY, _shot.at).looking_at(_shot.look)
	# (somebody holds it)
	to = to.rotated_local(Vector3.UP, 0.005 * sin(clock * 0.6)).rotated_local(Vector3.RIGHT, 0.004 * sin(clock * 0.83 + 1.0))
	cam.global_transform = Transform3D(Basis(cam.global_basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e)), cam.global_position.lerp(to.origin, e))
	var fov := float(_shot.fov)
	if _shot.has("in"):
		_shot["t"] = float(_shot.t) + dt
		fov *= 1.0 - float(_shot["in"]) * (1.0 - exp(-float(_shot.t) / 7.0))
	cam.fov = lerpf(cam.fov, fov, e)
	you.rig.visible = not held and cam.global_position.distance_to(you.head_at()) > 0.45


func skip() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish({"how": "won"})


func _end(res := {"how": "won"}) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish(res)
