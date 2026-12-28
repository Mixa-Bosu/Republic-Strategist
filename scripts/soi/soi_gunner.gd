class_name SoiGunner
extends VetPart
## The last of it (Soi's story, Casper: "they can then fire on the command hub
## where Team A was, and destroy the remaining droids there"): at one of the
## cannons they took back, over the valley from the droids' fortress
## (places/soi_ridge). You lay the gun, Drift watches where they fall and tells
## you: up a mark, right half a one. Three shells for the hub, then whatever
## comes running out of the gate.
##
## A shell takes its time and drops on the way: the marks under the cross in the
## sight are for that. Nobody can lose here; what you don't hit gets away.
##
## args: {"gunner": soldier, "men": [Piton, Drift, Ash, and who else is there]}
## result: {"how": "won", "got": how many of the five, "shells": fired}

const FAST := 200.0              ## metres a second the shell leaves with
const FALL := 9.8
const THICK := [0.75, 2.4]       ## metres its bolt is drawn thick: near, and as far as they shoot
const MARK := 0.6                ## degrees from one mark in the sight to the next
const EYE := Vector3(1.12, 2.02, 0.55)       ## from the gun's middle, the gun pointing north
const AIMED_AT := 330.0          ## how far off the barrel and the sight meet
const LOAD := 1.9                ## seconds until the next one is in
const TURNS := 26.0              ## degrees a second the gun can follow you
const WIDE := 27.0               ## degrees to either side
const UP := [-15.0, 6.0]
const FOV := [58.0, 13.0]
const BLAST := 10.0
## Who comes out of the gate once the hub is down: [seconds after, what, how many]
const OUT := [[4.0, "men", 6], [13.0, "tank", 1], [25.0, "men", 6], [35.0, "tank", 1], [46.0, "men", 5]]
const RUN_V := 3.6
const TANK_V := 4.4

var men: Array = []              ## [SoiMan]
var drift: Dictionary = {}
var gunner: Dictionary = {}
var fx: BattleFx
var clock := 0.0
var stage := "hub"               ## hub, run, end
var want := Vector2(4.0, -7.0)   ## where you point it: degrees round (right +) and up
var aim := Vector2(4.0, -7.0)    ## and where it points by now
var pad := Callable()            ## a test plays: () -> {"aim": Vector2, "zoom": bool, "fire": bool}
var groups: Array = []           ## [{"kind", "at" metres along the road, "who": [rigs], "dead", "gone"}]
var got := 0
var shells := 0
var log_: Array = []
var _zoom := false
var _z := 0.0
var _loaded := 0.0
var _kick := 0.0
var _flying: Array = []          # {"node", "p", "v", "t", "red"}
var _since := 0.0                # since the stage began
var _said := {}
var _late: Array = []            # [seconds left, what]
var _long := 0.0                 # the road
var _sight: _Marks
var _next_red := 9.0
var _reds := 0
var _him: TrooperRig             # you, for the last picture
var _busy := true
var _leaving := false


func begin(what := {}) -> void:
	super(what)
	set_up("soi_ridge")
	gunner = what.get("gunner", {"id": "you", "name": "Soi", "cast": "tessek", "rank": "corporal"})
	var three: Array = what.get("men", Beside.men("496"))
	for t in three:
		if String(t.get("id", "")) == "drift":
			drift = t
	if drift.is_empty():
		drift = three[0]
	fx = BattleFx.new()
	fx.dust = Color("c8d0dc")
	place.add_child(fx)
	HeavyBolt.warm(cam)
	_stand_them(three)
	for i in range(1, place.route.size()):
		_long += place.route[i].distance_to(place.route[i - 1])
	_sight = _Marks.new()
	_sight.who = self
	_sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud._root.add_child(_sight)
	hud._root.move_child(_sight, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_goals()
	_look(0.0)
	hud.fade_in(1.4)
	_busy = false
	_say_in(1.2, "piton", "She's ours again. Loaded, too. They left us a present.")
	_say_in(3.4, "drift", "Hub's the big one, left of what used to be the tower. Put it on the fourth mark and send it.")


## Where each of them is, and at what. Two next to each other never do the same.
func _stand_them(three: Array) -> void:
	var at := {"drift": ["spotter", true, place.FAR + place.HUB], "piton": ["left", false, null], "ash": ["back2", false, null]}
	var others := [["right", true, place.FAR + Vector3(30, 0, 38)], ["back", false, null], ["path2", false, null]]
	for t in three:
		if String(t.get("id", "")) == String(gunner.get("id", "?")) and t.get("uid") == gunner.get("uid"):
			continue
		var e: Array = at.get(String(t.get("id", "")), [])
		if e.is_empty():
			if others.is_empty():
				continue
			e = others.pop_front()
		var r := SoiMan.rig_of(t)
		place.add_child(r)
		var m := SoiMan.new()
		m.setup(r, place, place.solids, place.marks[e[0]])
		m.runs_as(String(t.get("cast", "")), str(t.get("id", t.get("uid", 0))))
		m.crouched = e[1]
		m.foe = e[2]
		m.set_meta("id", String(t.get("id", "")))
		men.append(m)
	for i in 30:
		for m in men:
			m.tick(1.0 / 30.0)


func skip() -> void:
	_end()


func _end() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish({"how": "won", "got": got, "of": OUT.size(), "shells": shells})


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := cam.fov / 58.0 * 0.075
		want.x = clampf(want.x + e.relative.x * k, -WIDE, WIDE)
		want.y = clampf(want.y - e.relative.y * k, UP[0], UP[1])
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		fire()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		_zoom = e.pressed


## (one of each that comes down that road, out of sight for as long as it takes)
func later() -> Array:
	var them := Node3D.new()
	them.visible = false
	place.add_child(them)
	for e in [[true, "b1", ""], [false, "b1", "snow"], [false, "b2", "snow"]]:
		them.add_child(DroidRig.create(e[0], false, false, e[1], e[2]))
	them.add_child(CityView.TankRig.create(false, {"rect": Rect2i(0, 0, 1, 1), "mid": Vector2i.ZERO, "way": Vector2i(0, 1)}))
	return super() + HeavyBolt.looks() + [them]


func _process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if place == null or ended:
		return
	clock += dt
	_since += dt
	if pad.is_valid():
		var o: Dictionary = pad.call()
		want = o.get("aim", want)
		_zoom = o.get("zoom", _zoom)
		if o.get("fire", false):
			fire()
	_lay(dt)
	_fly(dt)
	_talk(dt)
	match stage:
		"hub":
			if _since > 26.0 and place.hub_left == 3 and shells < 2:
				_say("hint", "drift", "Hold it on the hub, then lift it four marks. It drops on the way.")
		"run":
			_come_out(dt)
	for m in men:
		m.tick(dt)
	if place.has_method("tick"):
		place.tick(dt)
	if stage != "end":
		_look(dt)
	else:
		_last_look(dt)
	_screen()


# ================================================================ the gun

func _lay(dt: float) -> void:
	var fast := TURNS * dt * (0.45 if _zoom else 1.0)
	var off := want - aim
	aim += off.limit_length(minf(fast, off.length() * minf(1.0, dt * 9.0)))
	_loaded = maxf(0.0, _loaded - dt)
	_kick = maxf(0.0, _kick - dt * (6.0 if _kick > 0.55 else 1.1))
	place.turn.rotation.y = deg_to_rad(-aim.x)
	place.barrel.rotation.x = place.level_ - deg_to_rad(aim.y)
	place.barrel.position = place.home - place.barrel.basis * place.tip.normalized() * 0.34 * smoothstep(0.0, 1.0, _kick)


func ahead() -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(aim.y), deg_to_rad(-aim.x), 0.0)) * Vector3.FORWARD


func eye() -> Vector3:
	return place.GUN + Basis(Vector3.UP, deg_to_rad(-aim.x)) * EYE


func fire() -> bool:
	if _busy or stage == "end" or _loaded > 0.0:
		return false
	_loaded = LOAD
	_kick = 1.0
	shells += 1
	var from: Vector3 = place.barrel.to_global(place.tip)
	var way := (eye() + ahead() * AIMED_AT - from).normalized()
	HeavyBolt.muzzle(fx, from, way, false, THICK[0])
	fx.puff(from, 7, Color(0.8, 0.84, 0.9, 0.5), 1.6, 1.0, 1.4)
	Sfx.play("tank_cannon", 1.0, 0.05)
	_shell(from, way * FAST, false)
	return true


func _shell(from: Vector3, v: Vector3, red: bool) -> void:
	var n := HeavyBolt.make(red)
	place.add_child(n)
	_flying.append({"node": n, "p": from, "v": v, "t": 0.0, "red": red})
	_put(_flying[-1])


func _put(s: Dictionary) -> void:
	var n: HeavyBolt = s.node
	var d := (s.p as Vector3).distance_to(eye())
	# (thicker the further off it is: a spark at 300 metres is no spark at all)
	# You look right along its way, where the longest bolt is only a ball: so it
	# is drawn a bit across it, its tail to where it came from.
	var b := cam.global_basis
	var across := (b.x * 0.45 + b.y * 0.6) if not s.red else -b.y * 0.6
	var way := (s.v as Vector3).normalized() + across * 0.95 * clampf((d - 6.0) / 30.0, 0.0, 1.0)
	n.put(s.p, way, lerpf(THICK[0], THICK[1] * lerpf(1.6, 1.0, _z), clampf((d - 30.0) / 260.0, 0.0, 1.0)))
	# It lights the snow while it is near enough to see that.
	if d < 70.0:
		n.carry_light(fx, 14.0, 5.0)
	else:
		n.drop_light()


func _fly(dt: float) -> void:
	for s in _flying.duplicate():
		s.t += dt
		var parts := 4
		for i in parts:
			var h := dt / parts
			s.v += Vector3.DOWN * FALL * h
			s.p += s.v * h
			var where := _hits(s.p, s.red)
			if where != "":
				_lands(s, where)
				break
		if _flying.has(s):
			if float(s.t) > 8.0:
				_flying.erase(s)
				s.node.queue_free()
			else:
				_put(s)


func _hits(p: Vector3, red: bool) -> String:
	if p.y <= place.land(p.x, p.z):
		return "ground"
	if not red:
		for i in place.blocks.size():
			if (place.blocks[i] as AABB).has_point(p):
				return "hub" if i == place.blocks.size() - 1 else "wall"
	return ""


func _lands(s: Dictionary, where: String) -> void:
	_flying.erase(s)
	s.node.drop_light()
	s.node.queue_free()
	var p: Vector3 = s.p
	if s.red:
		_near_miss(p, s.v)
		return
	var d := p.distance_to(eye())
	HeavyBolt.burst(fx, p, (s.v as Vector3).normalized(), "ground" if where == "ground" else "cover", false, 4.5 if d > 120.0 else 2.0, false)
	fx.shake = 1.2 if d < 90.0 else 0.0
	_late.append([d / 420.0, func(): Sfx.play("boom_big", lerpf(-1.0, -5.0, clampf(d / 350.0, 0.0, 1.0)), 0.06)])
	if where == "hub" and place.hub_left > 0:
		_on_the_hub(p)
		return
	var hit := false
	for g in groups:
		if not g.dead and not g.gone and _spot(g).distance_to(p) < BLAST + (3.0 if g.kind == "tank" else 2.0):
			_group_hit(g, p)
			hit = true
	if not hit:
		_correct(p, where)


func _on_the_hub(p: Vector3) -> void:
	var left: int = place.hub_hit(p)
	log_.append(["hub", snappedf(clock, 0.1), left])
	match left:
		2:
			_say("h1", "drift", "Hit! Right on it. Same again.")
		1:
			_say("h2", "drift", "Roof's coming in! One more!")
		0:
			Sfx.play("bridge_fall", -3.0)
			_say("h3", "drift", "Hub's down! That's their command hub, gone!")
			_say_in(2.2, "piton", "That's for Aurek Company.")
			stage = "run"
			_since = 0.0
	_goals()


# ================================================================ Drift tells you

## Whatever you are shooting at now: the hub, or the nearest of those still running.
func target() -> Vector3:
	if place.hub_left > 0:
		return place.hub_at()
	var best := Vector3.ZERO
	var near := INF
	for g in groups:
		if not g.dead and not g.gone:
			var d := _spot(g).distance_to(eye() + ahead() * _spot(g).distance_to(eye()))
			if d < near:
				near = d
				best = _spot(g)
	return best


## Up or down, right or left, in marks of the sight.
func off_by(p: Vector3, t: Vector3) -> Vector2:
	var a := p - eye()
	var b := t - eye()
	return Vector2(rad_to_deg(angle_difference(atan2(a.x, -a.z), atan2(b.x, -b.z))), rad_to_deg(atan2(b.y, Vector2(b.x, b.z).length()) - atan2(a.y, Vector2(a.x, a.z).length()))) / MARK


func _correct(p: Vector3, where: String) -> void:
	var t := target()
	if t == Vector3.ZERO:
		return
	var o := off_by(p, t)
	log_.append(["miss", snappedf(clock, 0.1), o.snappedf(0.1), where])
	var parts := []
	if absf(o.y) >= 0.4:
		parts.append(("Up " if o.y > 0.0 else "Down ") + _marks(absf(o.y)))
	if absf(o.x) >= 0.6:
		parts.append(("right " if o.x > 0.0 else "left ") + _marks(absf(o.x)))
	var first := ""
	if absf(o.y) >= 0.4 and absf(o.y) >= absf(o.x):
		first = ["Short. ", "Under it. "][shells % 2] if o.y > 0.0 else ["Over. ", "Long. "][shells % 2]
	elif absf(o.x) >= 0.6:
		first = "Left of it. " if o.x > 0.0 else "Right of it. "
	if parts.is_empty():
		_say_now("drift", "Close! Same again." if stage == "hub" else "Close! Lead them a bit more.")
		return
	var line: String = ", ".join(parts)
	_say_now("drift", first + line[0].to_upper() + line.substr(1) + ".")


static func _marks(x: float) -> String:
	var n := maxf(0.5, roundf(x * 2.0) * 0.5)
	var words := {0.5: "half a mark", 1.0: "one mark", 1.5: "one and a half", 2.0: "two marks", 2.5: "two and a half", 3.0: "three marks", 3.5: "three and a half", 4.0: "four marks", 5.0: "five marks"}
	return words.get(n, "%d marks" % roundi(n)) if n < 9.0 else "a lot"


# ================================================================ whoever runs for it

func _come_out(dt: float) -> void:
	while groups.size() < OUT.size() and _since >= float(OUT[groups.size()][0]):
		_group(groups.size())
	for g in groups:
		if g.dead or g.gone:
			continue
		g.at += (TANK_V if g.kind == "tank" else RUN_V) * dt
		if g.at > _long - 14.0:
			g.gone = true
			for n in g.who:
				n.visible = false
			_say("gone%d" % groups.find(g), "drift", "Lost that lot. They're under the ridge.")
			_goals()
			continue
		for i in g.who.size():
			_walk(g, i, dt)
	# Their tanks answer.
	_next_red -= dt
	if _next_red <= 0.0:
		var up := groups.filter(func(g): return g.kind == "tank" and not g.dead and not g.gone and g.at > 12.0)
		_next_red = 5.4
		if not up.is_empty():
			_red(up[0])
	if groups.size() == OUT.size() and groups.all(func(g): return g.dead or g.gone) and _flying.is_empty():
		_over()


func _group(k: int) -> void:
	var row: Array = OUT[k]
	var g := {"kind": row[1], "at": 0.0, "who": [], "off": [], "dead": false, "gone": false}
	groups.append(g)
	for i in int(row[2]):
		if row[1] == "tank":
			var t := CityView.TankRig.create(false, {"rect": Rect2i(0, 0, 1, 1), "mid": Vector2i.ZERO, "way": Vector2i(0, 1)})
			place.add_child(t)
			g.who.append(t)
			g.off.append(Vector2.ZERO)
		else:
			var r := DroidRig.create(i == 0 and k == 0, false, false, "b2" if i == 3 else "b1", "" if i == 0 and k == 0 else "snow")
			place.add_child(r)
			r.state = DroidRig.RUN
			r.drive("run_forward", randf_range(0.92, 1.1), 0.0)
			g.who.append(r)
			g.off.append(Vector2(-1.4 if i % 2 == 0 else 1.3, -1.9 * i - randf() * 0.7))
		_walk(g, i, 0.0)
	match k:
		0:
			_say("run", "drift", "They're running for it! Column on the road, out of the gate.")
			_say_in(2.6, "drift", "Aim ahead of them. Third mark or so.")
		1:
			_say("tank", "drift", "Tank coming out! It'll shoot back.")
		4:
			_say("last", "drift", "That's the last of them. Nothing left behind it.")
	_goals()


func _on_road(s: float) -> Array:
	var on := 0.0
	var r: PackedVector3Array = place.route
	s = maxf(s, 0.0)
	for i in range(1, r.size()):
		var d := r[i].distance_to(r[i - 1])
		if on + d >= s or i == r.size() - 1:
			return [r[i - 1].lerp(r[i], clampf((s - on) / d, 0.0, 1.0)), (r[i] - r[i - 1]).normalized()]
		on += d
	return [r[0], Vector3.BACK]


func _walk(g: Dictionary, i: int, dt: float) -> void:
	var off: Vector2 = g.off[i]
	var e := _on_road(g.at + off.y)
	var way: Vector3 = e[1]
	var side := Vector3(-way.z, 0, way.x).normalized()
	var p: Vector3 = e[0] + side * off.x
	p.y = place.land(p.x, p.z)
	var n: Node3D = g.who[i]
	n.position = p
	var yaw := atan2(way.x, way.z)
	n.rotation.y = lerp_angle(n.rotation.y, yaw, 1.0 if dt == 0.0 else 1.0 - exp(-dt * 4.0))
	n.visible = g.at + off.y > 1.0


func _spot(g: Dictionary) -> Vector3:
	return _on_road(g.at - (0.0 if g.kind == "tank" else 4.5))[0] + Vector3.UP


func _group_hit(g: Dictionary, p: Vector3) -> void:
	g.dead = true
	got += 1
	log_.append([g.kind, snappedf(clock, 0.1), snappedf(g.at, 1.0)])
	for n: Node3D in g.who:
		if g.kind == "tank":
			(n as CityView.TankRig).wreck()
			place.burning(n.position + Vector3.UP * 1.5, 0.8)
			fx.explosion(n.position + Vector3.UP, 4.0, Color(1.0, 0.66, 0.3), false)
			continue
		# They go over away from it.
		var out := n.position - p
		out.y = 0.0
		var far := clampf(1.0 - out.length() / 16.0, 0.15, 1.0)
		out = out.normalized() if out.length() > 0.1 else Vector3.RIGHT
		var to := n.position + out * 5.0 * far
		to.y = place.land(to.x, to.z) + 0.12
		(n as DroidRig).drive("", 1.0, 0.1)
		(n as DroidRig).play_death()
		var tw := n.create_tween()
		tw.tween_property(n, "position", n.position.lerp(to, 0.5) + Vector3.UP * 3.0 * far, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position", to, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var lines := ["Column's down!", "Tank's finished! Nice shot.", "Got them! All of them!", "Second tank's burning!", "That's the lot."]
	_say_now("drift", lines[groups.find(g)])
	_goals()


# ================================================================ and what comes back

func _red(g: Dictionary) -> void:
	_reds += 1
	var t: CityView.TankRig = g.who[0]
	var from := t.position + Vector3(0, 2.4, 0)
	var miss := maxf(8.5, 26.0 - 4.5 * _reds)
	var a := randf_range(-0.9, 0.9)
	var to: Vector3 = place.GUN + Vector3(sin(a) * miss, 0.0, -cos(a) * miss * 0.8 - 1.0)
	to.y = place.land(to.x, to.z)
	t.recoil()
	HeavyBolt.muzzle(fx, from, (to - from).normalized(), true, 1.1)
	var secs := from.distance_to(to) / 150.0
	var v := (to - from) / secs + Vector3.UP * FALL * secs * 0.5
	_shell(from, v, true)
	_say("in", "ash", "Incoming! Get down!")
	for m in men:
		if m.get_meta("id") != "drift":
			m.crouched = true
			_late.append([secs + 1.6 + randf(), _gets_up.bind(m)])


func _gets_up(m: SoiMan) -> void:
	m.crouched = m.foe != null


func _near_miss(p: Vector3, v: Vector3) -> void:
	var d := p.distance_to(eye())
	HeavyBolt.burst(fx, p + Vector3.UP * 0.2, v.normalized(), "ground", true, 1.9)
	fx.shake = clampf(1.5 - d * 0.045, 0.3, 1.1)
	Sfx.play("boom_grenade", lerpf(0.0, -9.0, clampf(d / 50.0, 0.0, 1.0)))
	if d < 13.0:
		hud.hit(0.35)


# ================================================================ the end of it

func _over() -> void:
	if stage == "end":
		return
	stage = "end"
	_since = 0.0
	_busy = true
	_zoom = false
	_sight.hide()
	hud.prompt()
	hud.goals([])
	log_.append(["over", snappedf(clock, 0.1), got])
	# You, as the others see you, at the gun.
	_him = SoiMan.rig_of(gunner)
	place.add_child(_him)
	_him.global_transform = place.marks.gun
	_him.state = TrooperRig.IDLE
	_say_in(1.0, "ash", "Listen to that. Nothing's shooting at us." if got >= 3 else "Quiet. When did it last go quiet up here?")
	_say_in(4.6, "piton", "Three of us held this city. Remember that when they ask how many.")


## From behind them, over the valley, while it burns.
func _last_look(dt: float) -> void:
	var k := _since
	cam.fov = 48.0
	var from := Vector3(-8.6 + 0.16 * k, 3.7 + 0.05 * k, 10.4 - 0.12 * k)
	cam.look_at_from_position(from, Vector3(2.4, -6.0, -46.0))
	if k > 9.0 and not hud.talking() and not _leaving:
		_leaving = true
		if DisplayServer.get_name() != "headless":
			await hud.fade_out(1.2)
		_end()


func _look(dt: float) -> void:
	_z = move_toward(_z, 1.0 if _zoom else 0.0, dt * 5.0)
	var k := smoothstep(0.0, 1.0, _z)
	cam.fov = lerpf(FOV[0], FOV[1], k)
	var b := Basis.from_euler(Vector3(deg_to_rad(aim.y), deg_to_rad(-aim.x), 0.0))
	var knock := _kick * _kick * 0.012 * lerpf(1.0, 0.25, k)
	var sway := Vector3(sin(clock * 21.0), sin(clock * 17.0 + 1.0), 0.0) * fx.shake * 0.012 * lerpf(1.0, 0.3, k)
	cam.global_transform = Transform3D(b * Basis.from_euler(Vector3(knock, 0, 0) + sway), eye() + b * Vector3(0, 0, _kick * 0.05))


func _screen() -> void:
	if stage == "end":
		return
	_sight.k = _z
	_sight.load_ = 1.0 - _loaded / LOAD
	_sight.queue_redraw()
	if not _zoom and _since > 6.0 and shells == 0 and stage == "hub":
		hud.prompt("Right mouse", "Use sight")
	else:
		hud.prompt()


func _goals() -> void:
	var rows := [["Destroy command hub: %d/3" % (3 - place.hub_left), place.hub_left == 0]]
	if place.hub_left == 0:
		var tanks := groups.filter(func(g): return g.kind == "tank")
		rows.append(["Destroy droid columns: %d/3" % groups.filter(func(g): return g.kind == "men" and g.dead).size(), groups.filter(func(g): return g.kind == "men" and g.dead).size() == 3])
		rows.append(["Destroy tanks: %d/2" % tanks.filter(func(g): return g.dead).size(), tanks.filter(func(g): return g.dead).size() == 2])
	hud.goals(rows)


# ================================================================ what they say

func _man(id: String) -> Dictionary:
	if id == "drift":
		return drift
	for t in args.get("men", Beside.men("496")):
		if String(t.get("id", "")) == id:
			return t
	return drift


func _say(key: String, id: String, text: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	_say_now(id, text)


func _say_now(id: String, text: String) -> void:
	var t := _man(id)
	hud.radio(Voice.of(t), Ranks.called(t), text, id == "drift" and stage != "end")


func _say_in(secs: float, id: String, text: String) -> void:
	_late.append([secs, func():
		var t := _man(id)
		hud.radio(Voice.of(t), Ranks.called(t), text)])


func _talk(dt: float) -> void:
	for e in _late.duplicate():
		e[0] -= dt
		if e[0] <= 0.0:
			_late.erase(e)
			(e[1] as Callable).call()


# ================================================================ the sight

## The cross and the marks under it, in the glass blue: small while you look over
## the barrel, a round glass with everything on it when you look through.
class _Marks extends Control:
	var who: SoiGunner
	var k := 0.0
	var load_ := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if who == null or who.cam == null:
			return
		var c := size * 0.5
		var px := size.y * 0.5 / tan(deg_to_rad(who.cam.fov * 0.5))
		var line := Color(UITheme.LINE, 0.95)
		var ink := Color(0.9, 0.97, 1.0, 0.95)
		var full := load_ >= 1.0
		if k > 0.02:
			# Dark round the glass, and its rim.
			var r := size.y * 0.47
			var ring := PackedVector2Array()
			var n := 72
			for i in n + 1:
				var a := TAU * i / n
				ring.append(c + Vector2(cos(a), sin(a)) * r)
			var far := size.length()
			for i in n:
				var a0 := (ring[i] - c).normalized()
				var a1 := (ring[i + 1] - c).normalized()
				draw_colored_polygon(PackedVector2Array([ring[i], ring[i + 1], c + a1 * far, c + a0 * far]), Color(0.01, 0.03, 0.06, 0.93 * k))
			draw_arc(c, r, 0, TAU, 96, Color(line, 0.9 * k), 3.0, true)
			draw_arc(c, r - 9.0, 0, TAU, 96, Color(line, 0.3 * k), 1.0, true)
		# The next shell: a ring that fills.
		var rr := lerpf(15.0, 26.0, k)
		draw_arc(c, rr, -PI * 0.5, -PI * 0.5 + TAU * clampf(load_, 0.0, 1.0), 48, Color(UITheme.GOLD if not full else line, 0.95), 2.5, true)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			draw_line(c + d * 5.0, c + d * (rr - 4.0), ink, 1.6, true)
			draw_line(c + d * (rr + 4.0), c + d * (rr + 14.0), line, 1.6, true)
		draw_circle(c, 1.6, ink)
		# The marks: so far under the cross each metre of the way costs it.
		var last := 5
		for i in range(1, last + 1):
			var y := tan(deg_to_rad(SoiGunner.MARK * i)) * px
			if y < rr + 3.0 and i < 4:
				continue
			var w := lerpf(5.0, 13.0, k) * (1.6 if i % 2 == 0 else 1.0)
			draw_line(c + Vector2(-w, y), c + Vector2(w, y), ink, 1.8, true)
			if k > 0.4:
				draw_string(UITheme.font(600), c + Vector2(w + 8.0, y + 5.0), str(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(ink, k))
		if k > 0.4:
			var bottom := tan(deg_to_rad(SoiGunner.MARK * last)) * px
			draw_line(c + Vector2(0, rr + 4.0), c + Vector2(0, bottom), Color(line, 0.6 * k), 1.2, true)
			for i in range(1, 7):
				for s in [-1.0, 1.0]:
					var x: float = tan(deg_to_rad(SoiGunner.MARK * i)) * px * s
					if absf(x) > rr + 6.0:
						draw_line(c + Vector2(x, -6.0), c + Vector2(x, 6.0), Color(line, 0.8 * k), 1.4, true)
