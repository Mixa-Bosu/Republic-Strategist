class_name FlightPart
extends Node3D
## One sortie in your fighter: the keys, the engine's sound, the calls on the
## radio, being shot down, and the way home. Hunker's lesson and the patrols
## are made of it; FlightRun puts it up, calls begin(), go() and takes it down
## when it says it is over.
##
## result: how "won", "home" (you went back early) or "down" (shot down), and
## kills, mate_kills, and whatever the sortie has to tell.

signal over(result: Dictionary)

const LAND := 26.0                   ## how close to the bay you can put her down
const EDGE := 420.0                  ## further out than this you are called back
const WALL := 560.0                  ## ... and here she turns round by herself

var w: FlightWorld
var hud: FlightHud
var args := {}
var ended := false
var up := false                      ## the picture runs
var live := false                    ## the pilot has the stick
var t := 0.0
var bay := Vector3.ZERO              ## where you land
var may_land := false
var reach := LAND                    ## ... how close you have to be right now
var no_end := false                  ## (the lesson) nobody is shot down
var hand := Callable()               ## tests: somebody else flies. hand(part, dt)
var keys := {}                       ## what the hand holds: gas, slide, boost, fire, seek, roll, next, view, land
var mate_voice := "pilot"
var mate_name := "Pilot"
var eject: FlightEject
var help: FlightHelp                 ## your wing pilot in trouble (null: you fly alone)
var _look := Vector2.ZERO
var _engine: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _sought := false
var _call_t := 4.0
var _tail_t := 0.0
var _said := {}
var _last := {}
var _asked := 0.0
var _far := false
var _down_t := -1.0
var _over_t := -1.0
var _end := {}


# ================================================================ putting it up

## args: world (its id), look (yours), stats (Wings.stats()), mate {look, voice,
## name, face, coat} or none, level (0 up).
func begin(what := {}) -> void:
	args = what
	hud = FlightHud.new()
	add_child(hud)
	hud.black()
	w = FlightWorld.new()
	add_child(w)
	w.build(String(args.get("world", "naboo")), float(args.get("turn", 2.0)))
	w.home = w.rig("mixoo", "republic", Vector3.ZERO, 180.0)
	w.home.engines(true, 0.35)
	w.friend(w.home, "Mixoo-1", Vector3.ZERO, 1000.0)["shown"] = false
	bay = w.home.to_world(Vector3(0.0, w.home.box.position.y - 1.1, 0.6))
	w.bay = bay
	w.you(String(args.get("look", "")), args.get("stats", {}))
	hud.w = w
	var m: Dictionary = args.get("mate", {})
	hud.knows = not m.is_empty()
	if not m.is_empty():
		w.wing(String(m.look), m.get("coat")).tag = String(m.name)
		mate_voice = String(m.get("voice", "pilot"))
		mate_name = String(m.name)
		if m.has("face"):
			hud.faces[mate_voice] = m.face
		help = FlightHelp.new(self)
	w.you_hit.connect(_on_hit)
	w.you_down.connect(_on_down)
	w.mate_down.connect(func():
		say(mate_voice, mate_name, help.lost() if help.called else ["I'm hit! I can't stay, sir. Going home.", "She's coming apart, sir. I'm heading back."].pick_random(), true)
		hud.knows = false)
	w.killed.connect(_on_kill)
	eject = FlightEject.new()
	w.add_child(eject)
	eject.set_up(self, String(args.get("look", "")))
	build()
	_leave()


## What the sortie puts there itself.
func build() -> void:
	pass


## Just out of the bay, side by side.
func _leave() -> void:
	var way := Vector3(0, -0.10, -1).normalized()
	w.ship.stand(bay + way * 9.0, way, 26.0)
	if w.mate != null:
		w.mate.pos = w.ship.position + Vector3(4.6, 0.6, 2.4)
		w.mate.fwd = way
		w.mate.speed = 26.0
		w.mate.vel = way * 26.0
	w.cam.snap()
	w.frame(0.0001)


## What it only makes in the middle of play, for ShaderWarm.
func later() -> Array:
	return []


func warm_up() -> void:
	var was := process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	var s := ShaderWarm.new()
	add_child(s)
	s.set_up(self)
	await s.run(self, w.cam, later())
	process_mode = was


## The picture is on the screen: off she goes.
func go() -> void:
	up = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_engine = Sfx.loop("engine_deep", self, -12.0)
	_wind = Sfx.loop("room_cockpit", self, -18.0)
	Sfx.play("fighter_pass", -8.0, 0.04)
	hud.fade_in(0.9)
	start()


func start() -> void:
	live = true


## Every frame, once it runs.
func step(_dt: float) -> void:
	pass


## ... and when you are no longer in it: what goes on moving by itself.
func drift(_dt: float) -> void:
	pass


# ================================================================ the hand

func _unhandled_input(event: InputEvent) -> void:
	if not up or hand.is_valid():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look += (event as InputEventMouseMotion).relative
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: keys.roll = -1.0
			KEY_E: keys.press_e = true
			KEY_F: keys.next = true
			KEY_C: keys.view = true


func _read_hand(dt: float) -> void:
	if hand.is_valid():
		hand.call(self, dt)
		return
	var s := HubWalk.SENS * 0.62 * (0.8 if w.cam.inside else 1.0)
	w.ship.steer(-_look.x * s, -_look.y * s)
	_look = Vector2.ZERO
	keys.gas = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	keys.slide = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	keys.boost = Input.is_physical_key_pressed(KEY_SHIFT)
	var caught := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	keys.fire = caught and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	keys.seek = caught and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


func _hands(dt: float) -> void:
	var s := w.ship
	if not live or s.dead:
		s.gas = 0.0
		s.slide = 0.0
		s.boost = false
		_look = Vector2.ZERO
		keys.clear()
		return
	_read_hand(dt)
	s.gas = lerpf(s.gas, float(keys.get("gas", 0.0)), 1.0 - exp(-dt * 7.0))
	s.slide = lerpf(s.slide, float(keys.get("slide", 0.0)), 1.0 - exp(-dt * 6.0))
	var was := s.boosting()
	s.boost = bool(keys.get("boost", false)) and may("boost")
	if s.boosting() and not was:
		Sfx.play("own_roll", -9.0, 0.05, 1.25)
		w.cam.shake = maxf(w.cam.shake, 0.6)
	if keys.get("press_e", false):
		keys.press_e = false
		if near_bay():
			land()
		else:
			keys.roll = 1.0
	var r := float(keys.get("roll", 0.0))
	if r != 0.0:
		keys.roll = 0.0
		if may("roll") and s.roll(r):
			Sfx.play("own_roll", -11.0, 0.06, 1.5)
	if keys.get("next", false):
		keys.next = false
		w.next_target()
	if keys.get("view", false):
		keys.view = false
		w.cam.go_inside(not w.cam.inside)
		Sfx.play("ui_tab", -12.0)
	if keys.get("fire", false) and may("guns"):
		w.fire(dt)
	else:
		w._gun_t = maxf(0.0, w._gun_t - dt)
	if keys.get("seek", false) and may("torpedo"):
		w.seek(dt)
		_sought = true
	elif _sought:
		_sought = false
		if not w.let_go() and w.torpedoes <= 0:
			Sfx.play("ui_refused", -8.0)


## (the lesson hands her keys out one by one)
func may(_what: String) -> bool:
	return true


# ================================================================ a frame

func _process(delta: float) -> void:
	if not up or w == null:
		return
	var dt := minf(delta, 0.05)
	t += dt
	_hands(dt)
	_leash(dt)
	w.frame(dt)
	if _engine:
		_engine.pitch_scale = clampf(0.9 + (w.ship.speed - 24.0) * 0.022, 0.6, 1.9)
		_engine.volume_db = (-13.0 if not w.cam.inside else -9.0) + clampf((w.ship.speed - 24.0) * 0.15, -3.0, 5.0)
	if _down_t >= 0.0 or ended:
		drift(dt)
	if _down_t >= 0.0:
		_falling(dt)
	elif not ended:
		step(dt)
		_calls(dt)
		_door()
		if help != null and w.mate_up() and not ended:
			help.frame(dt)
	if _over_t >= 0.0:
		_over_t -= dt
		if _over_t < 0.0:
			over.emit(_end)


## Not out of the picture: called back, then turned round.
func _leash(_dt: float) -> void:
	var at := w.ship.position
	var d := at.length()
	if d > WALL and live and at.normalized().dot(w.ship.aim()) > -0.3:
		var a := FlightShip.angles_of(-at.normalized())
		w.ship.steer(clampf(angle_difference(w.ship.aim_yaw, a.x), -0.04, 0.04), clampf(a.y - w.ship.aim_pitch, -0.03, 0.03))
	var out := d > EDGE
	if out and not _far:
		say("minks", "Cmdr. Minks", "You're a long way out, sir. Come back.", true)
	_far = out


# ================================================================ the way home

func near_bay() -> bool:
	return may_land and live and t > 3.0 and w.ship.position.distance_to(bay) < reach


func _door() -> void:
	if near_bay():
		hud.prompt("E", "Land")
		_asked = 1.0
	elif _asked > 0.0:
		_asked = 0.0
		hud.prompt()


## Home is open: the mark on the bay, and the key when you are there.
func open_bay(called := "Hangar") -> void:
	may_land = true
	reach = LAND
	hud.ways = [{"at": bay, "text": called}]


func land() -> void:
	if ended:
		return
	hud.prompt()
	finish({"how": outcome()})


## How it stands when you come home.
func outcome() -> String:
	return "home"


func finish(res := {"how": "won"}, wait := 0.7) -> void:
	if ended:
		return
	ended = true
	live = false
	_end = {"kills": w.kills, "mate_kills": w.mate_kills, "hull": w.ship.hull / float(w.ship.stats.hull), "mate_home": w.mate != null and w.mate.state == FlightFlyer.AWAY, "saved": help.saved if help != null else 0}
	_end.merge(res, true)
	hud.fade_out(wait)
	for p in [_engine, _wind]:
		if p:
			Sfx.fade_out(p, wait)
	_engine = null
	_wind = null
	_over_t = wait + 0.1


## The dev menu and tests.
func skip() -> void:
	finish({"how": "won"}, 0.2)


# ================================================================ the radio

func say(voice: String, who: String, text: String, now := false) -> void:
	hud.radio(voice, who, text, now)


func mate_says(text: String, now := false) -> void:
	if w.mate_up():
		say(mate_voice, mate_name, text, now)
		_call_t = 5.5


## The wing pilot's own calls: only what is worth knowing. Nobody makes them
## when you fly alone.
func _calls(dt: float) -> void:
	_call_t -= dt
	if not w.mate_up() or w.still or help.called:
		return
	_tail_t = _tail_t + dt if w.behind_you != null else 0.0
	if _call_t > 0.0 or hud.talking():
		return
	if _tail_t > 0.7:
		_tail_t = -2.0
		mate_says(_fresh("tail", ["One behind you, sir. Roll!", "On your tail! Break off!", "Behind you, sir!", "He's lining you up. Roll!"]))
	elif w.ship.shield <= 0.0 and _once("shield", 14.0):
		mate_says(_fresh("shield", ["Your shields are gone, sir. Get clear.", "No shields, sir. Stay out of it a moment."]))
	elif w.ship.hot and _once("hot", 20.0):
		mate_says(_fresh("hot", ["Guns are cooking, sir. Shorter bursts.", "Let the guns cool, sir."]))


func _fresh(kind: String, lines: Array) -> String:
	var can := lines.filter(func(l): return l != _last.get(kind, ""))
	_last[kind] = can.pick_random() if not can.is_empty() else lines[0]
	return _last[kind]


## True once in so many seconds.
func _once(kind: String, secs: float) -> bool:
	if t < float(_said.get(kind, -999.0)):
		return false
	_said[kind] = t + secs
	return true


## Where something is, the way he would say it.
func side_of(at: Vector3) -> String:
	var l := Basis.from_euler(Vector3(w.ship.pitch, w.ship.yaw, 0)).inverse() * (at - w.ship.position).normalized()
	if l.y > 0.6: return "above you"
	if l.y < -0.6: return "below you"
	if l.z < -0.75: return "dead ahead"
	if l.z > 0.75: return "behind you"
	return "on your right" if l.x > 0.0 else "on your left"


func _on_kill(_f: FlightFlyer, by_you: bool) -> void:
	if not w.mate_up() or help.called or hud.talking() or _call_t > 0.0:
		return
	if by_you and _once("good", 16.0):
		mate_says(_fresh("good", ["Good hit, sir.", "That's one.", "Got him, sir."]))
	elif not by_you and _once("mine", 16.0):
		mate_says(_fresh("mine", ["Got one.", "One down.", "That one's mine."]))


func _on_hit(through: float) -> void:
	hud.hit(0.75 if through > 0.0 else 0.3)
	if no_end and w.ship.hull < 25.0:
		w.ship.hull = 25.0
		w.ship.dead = false


# ================================================================ shot down

func _on_down() -> void:
	if no_end or ended:
		w.ship.dead = false
		w.ship.hull = 25.0
		return
	live = false
	_down_t = 0.0
	hud.hush()
	hud.prompt()
	hud.goal("")
	hud.ways = []
	hud.sights = false
	hud.bars = false
	w.cam.go_inside(false)
	w.cam.held = true
	Sfx.play("klaxon", -8.0)
	Sfx.fade_out(_wind, 1.0)
	Sfx.fade_out(_engine, FlightEject.BLOWS)
	_engine = null
	_wind = null


## She is lost: the canopy goes, you go up on the seat's rockets, she blows
## up under you.
func _falling(dt: float) -> void:
	var was := _down_t
	_down_t += dt
	eject.frame(was, _down_t, dt)
	if was < 4.3 and _down_t >= 4.3:
		say("minks", "Cmdr. Minks", "I see you, sir. Gunship's on its way. Don't go anywhere.")
	if was < FlightEject.LONG and _down_t >= FlightEject.LONG:
		finish({"how": "down"}, 0.9)
