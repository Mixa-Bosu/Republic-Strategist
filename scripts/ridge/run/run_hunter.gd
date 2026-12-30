class_name RunHunter
extends RunDroid
## A commando droid with a blade, in the dark of the mine. It goes its rounds
## until it sees or hears something. It sees a lamp from across the room, and
## a man in the dark only when it is nearly on top of him; it hears whoever
## runs, wades or fires. It comes to have a look, and once it has you it comes
## fast, from side to side. Its eyes say how much it knows: dim while it looks
## about, bright when it has seen you.
## A sly one that has seen your lamp from afar does something else: it clicks
## once, puts its eyes out, goes round by the side ways and waits next to the
## way you're going until you're beside it.
## Somebody with no rifle it fights at arm's length (RunDuel).
##
##   var d := part.put(squad, "blade", at, deg) as RunHunter
##   d.rounds = [Vector2i(34, -7), Vector2i(28, -7)]         tiles (or places); there and back

signal cuts(d: RunHunter)         ## its edge is there
signal spots(d: RunHunter)        ## it has seen you
signal runs_at                    ## and it is right before you (goes_by)

enum {ROUNDS = 20, LISTENS, COMES, HUNTS, CUTS, STILL, HELD, SLINKS, LURKS, DUELS, BY}

const LAMP_FAR := 17.0            ## metres: it sees a lamp
const DARK := 2.3                 ## a man in the dark who walks
const LOW_DARK := 1.25            ## ... who is down, or stands still
const KEEPS := 7.5                ## once it has you it sees you that far in the dark
const CARE := 1.25                ## metres a second, on its rounds
const REACH := 1.36
const GAP := 0.98
const TOUCHES := 1.62
const CUT_PACE := 1.12
const SOFT := 3.0                 ## how far off its own steps can be heard
const GLOW_FAR := 9.0             ## metres from a wall your lamp is on: it sees that, too
const SLINK := 2.6                ## how fast it goes round
const SPRINGS := 2.5              ## metres: so near it comes out
const FORGETS := 4.0              ## seconds without a light or a sound, and it has lost you
const WAITS := 24.0               ## ... and so long it stands there at the most

var rounds: Array = []            ## tiles it goes to and fro between
var sleeps := false               ## it stands with its eyes off until something wakes it
var sly := false                  ## it may lie in wait for you
var last := Vector3.INF           ## where it thinks you are
var warned := false
var gone_by := 0                  ## how often it has cut at you
var duel: RunDuel                 ## how it fights a man with his bare hands
var t_all := 0.0
var _flies := false
var _i := 0
var _dir := 1
var _eyes: Array[StandardMaterial3D] = []
var _halo: StandardMaterial3D
var _head: BoneAttachment3D
var _bright := 0.0
var _bright_to := 0.3
var _sees := false
var _lost := 0.0                  # seconds since it last saw or heard you
var _cut: Array = []
var _cut_at := false
var _weave := 0.0
var _weave_t := 0.0
var _peer := 0.0
var _flare := 0.0                 # its eyes light up: get out of the way of this one
var _blind := false               # one of them is out
var _click_t := 0.0
var _trail: MeshInstance3D
var _been: Array = []
var _trail_t := -1.0
var _nook := {}                   # where it lies in wait: {at, by}
var _told := false                # it has made a sound there
var _stoop: RunStoop
var _down := 0.0                  # how much lower than it stands


func setup(part: Node3D, of: RunSquad, what: String, at: Vector3, deg: float, r: DroidRig = null) -> RunDroid:
	super(part, of, what, at, deg, r)
	_look_out()
	if _shape != null:
		_shape.set_shader_parameter("most", 0.16)
	_click_t = _rng.randf_range(1.0, 5.0)
	if land is RunMine:
		_stoop = RunStoop.on(rig)
		_stoop.down = 0.0
	mode = ROUNDS
	rig.drive("idle", 1.0, 0.0)
	return self


func awake() -> bool:
	return mode != OFF


## It hasn't noticed anything: one can come up behind it.
func unaware() -> bool:
	return mode in [ROUNDS, STILL, LISTENS] and _notices < 0.6 or mode in [SLINKS, LURKS]


func knows_traps() -> bool:
	return mode in [ROUNDS, LISTENS, STILL, SLINKS, LURKS]


func ways() -> RunWays:
	return (land as RunMine).tall_ways if land is RunMine else land.ways


func tall() -> float:
	return float(how.tall) - _down


func wake(_after := 0.0) -> void:
	pass


func whistled() -> void:
	hears(foe.pos, 26.0)


func _landed() -> void:
	_has_you()


# ================================================================ its eyes

func _look_out() -> void:
	if _head != null:
		return
	if rig.has_meta("eyes"):
		var e: Array = rig.get_meta("eyes")
		_head = e[0]
		_eyes = e[1]
		_halo = e[2]
		_head.visible = true
		return
	_head = BoneAttachment3D.new()
	_head.bone_name = "ValveBiped.Bip01_Head1"
	rig._sk.add_child(_head)
	var at := RidgeTrenchDroid.EYE
	for s: float in [1.0, -1.0]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.13
		m.mesh = q
		m.position = Vector3(at.x, at.y - 0.02, at.z * s)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := RidgeTrenchDroid.glare(Color(0.92, 0.96, 1.0))
		m.material_override = mat
		_eyes.append(mat)
		_head.add_child(m)
	var h := MeshInstance3D.new()
	var big := QuadMesh.new()
	big.size = Vector2.ONE * 0.5
	h.mesh = big
	h.position = Vector3(at.x, at.y - 0.03, 0.0)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo = RidgeTrenchDroid.glare(Color(0.55, 0.72, 1.0))
	h.material_override = _halo
	_head.add_child(h)
	rig.set_meta("eyes", [_head, _eyes, _halo])


func _shine(dt: float) -> void:
	_bright_to = 0.0 if sleeps or mode in [OFF, SLINKS, LURKS] else 1.0 if mode in [HUNTS, CUTS, HELD, REELS, DUELS] or mode == BY and _by_at > 1 else 0.62 if mode in [COMES, LISTENS] else 0.30
	_bright = lerpf(_bright, _bright_to, 1.0 - exp(-9.0 * dt))
	if not rig.is_inside_tree():
		return
	var c := rig.get_viewport().get_camera_3d()
	if c == null:
		return
	var to := c.global_position - _head.global_position
	var d := to.length()
	var face := (-_head.global_basis.y).normalized().dot(to / maxf(d, 0.01))
	var k := smoothstep(0.05, 0.5, face) * _bright
	_flare = maxf(0.0, _flare - dt * 1.7)
	for i in _eyes.size():
		_eyes[i].albedo_color = Color(0.92, 0.96, 1.0).lerp(Color(1.0, 0.30, 0.12), minf(_flare * 1.6, 1.0))
		_eyes[i].albedo_color.a = k * maxf(0.35 + 0.65 * smoothstep(1.5, 5.0, d), minf(_flare * 1.6, 1.0)) * (0.0 if _blind and i == 0 else 1.0)
	_halo.albedo_color = Color(0.55, 0.72, 1.0).lerp(Color(1.0, 0.25, 0.10), minf(_flare * 1.6, 1.0))
	_halo.albedo_color.a = maxf(k * k * 0.5 * smoothstep(1.5, 7.0, d), 0.45 * minf(_flare, 1.0) * k)


# ================================================================ a frame

func tick(dt: float) -> void:
	if mode == OFF:
		_edge(dt)
		return
	t += dt
	t_all += dt
	_wait -= dt
	_looked -= dt
	_way_t -= dt
	if not _over.is_empty():
		_vaults(dt)
		_shine(dt)
		return
	_lost += dt
	if _looked <= 0.0:
		_looked = 0.10
		_minds(0.10)
	match mode:
		ROUNDS:
			_rounds(dt)
		STILL:
			_stands(dt)
		LISTENS:
			_listens(dt)
		COMES:
			_comes(dt)
		HUNTS:
			_hunts(dt)
		CUTS:
			_cutting(dt)
		REELS:
			_reels(dt)
		HELD:
			vel = Vector3.ZERO
		SLINKS:
			_slinks(dt)
		LURKS:
			_lurks(dt)
		DUELS:
			duel.tick(dt)
		BY:
			_by(dt)
	_place()
	if land is RunMine:
		_fits(dt)
	_steps(dt)
	_dims(dt)
	_shine(dt)
	_edge(dt)
	_clicks(dt)


## Under a low roof it bends down, and what is behind the rock isn't drawn.
func _fits(dt: float) -> void:
	var mine := land as RunMine
	var ahead := pos + Vector3(sin(yaw), 0, cos(yaw)) * 0.55
	var roof := minf(mine.head_room(pos), mine.head_room(ahead)) if mine.space(Vector2(ahead.x, ahead.z)) > 0.1 else mine.head_room(pos)
	var want := clampf(float(how.tall) + 0.07 - roof, 0.0, RunStoop.MOST)
	want = maxf(want, 0.34 if mode == LURKS else 0.22 if mode == SLINKS else 0.0)
	_down = lerpf(_down, want, 1.0 - exp(-9.0 * dt))
	_stoop.down = _down
	rig.visible = mine.shows(pos)


# ================================================================ what it sees and hears

## How well it can see you just now: 0 not at all, 1 plainly.
func _makes_out() -> float:
	var who: RunYou = foe
	if who.out:
		return 0.0
	var d := far()
	var ang := absf(angle_difference(yaw, _to_foe()))
	if d < 0.95:
		return 1.0
	var on: bool = up.lamp.k > 0.4
	if on and land is RunMine:
		return _sees_lamp(d, ang)
	var most := KEEPS if mode in [HUNTS, CUTS, DUELS] else (LOW_DARK if who.walk.low or who.walk.going < 0.3 else DARK)
	if on:
		most = LAMP_FAR
	elif land is RunMine:
		most = maxf(most, 11.0 * float((land as RunMine).lit(who.pos)))
	if d > most or ang > (1.9 if on or mode == HUNTS else 1.25):
		return 0.0
	if not land.sees(pos + Vector3.UP * 1.7, who.head()):
		return 0.0
	return lerpf(1.0, 0.3, d / most)


## Down there a lamp shows from any distance, and so does the wall it is on.
func _sees_lamp(d: float, ang: float) -> float:
	var eyes := pos + Vector3.UP * (1.7 - _down)
	if ang < 1.9 and land.sees(eyes, foe.head()):
		return lerpf(1.0, 0.35, clampf(d / 40.0, 0.0, 1.0))
	var spot := (land as RunMine).spot_lit
	if spot == Vector3.INF:
		return 0.0
	var to := spot - pos
	var far_ := Vector2(to.x, to.z).length()
	if far_ > GLOW_FAR or absf(angle_difference(yaw, atan2(to.x, to.z))) > 1.7 or not land.sees(eyes, spot):
		return 0.0
	return lerpf(0.6, 0.25, far_ / GLOW_FAR)


func _minds(dt: float) -> void:
	if mode in [BY, HELD, REELS]:
		return
	if sleeps:
		if far() < 1.7 or foe.noise > far() * 2.0:
			_wakes_up()
		return
	var k := _makes_out()
	_sees = k > 0.0
	if mode in [SLINKS, LURKS]:
		if up.lamp.k > 0.4 or foe.noise > far():
			last = foe.pos
			_lost = 0.0
		return
	if _sees:
		_notices = minf(1.0, _notices + dt * (1.1 + 3.6 * k))
		if mode in [HUNTS, CUTS, DUELS]:
			last = foe.pos
			_lost = 0.0
		elif _notices >= 1.0:
			_has_you()
		elif _notices > 0.35 and mode in [ROUNDS, STILL]:
			# (was that something?)
			last = foe.pos
			_go(LISTENS)
			_peer = 1.6
			_click(1.0)
	elif mode not in [HUNTS, CUTS, DUELS]:
		_notices = maxf(0.0, _notices - dt * 0.5)
	if foe.noise > far():
		hears(foe.pos, foe.noise)


## Something made a noise there.
func hears(at: Vector3, loud: float) -> void:
	if mode in [OFF, CUTS, HELD, REELS, SLINKS, LURKS, DUELS, BY] or _carries(at, loud) > loud:
		return
	if sleeps:
		_wakes_up()
	if mode == HUNTS:
		if not _sees:
			last = at
			_lost = 0.0
		return
	var d := pos.distance_to(at)
	last = at + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5)) * minf(d * 0.2, 1.6)
	if mode != COMES:
		_go(COMES)
		_wait = _rng.randf_range(0.15, 0.5)
		_click(1.0)
	_peer = 0.0


## How far a noise from there has to go to get here: round the corners, not
## through the rock.
func _carries(at: Vector3, most: float) -> float:
	var straight := Vector2(at.x - pos.x, at.z - pos.z).length()
	if straight > most or straight < 3.0 or land.sees(pos + Vector3.UP * 1.6, at + Vector3.UP * 0.4):
		return straight
	var long := 0.0
	var from := Vector2(pos.x, pos.z)
	for p: Vector2 in ways().path(from, Vector2(at.x, at.z)):
		long += from.distance_to(p)
		from = p
	return maxf(straight, long)


func _wakes_up() -> void:
	sleeps = false
	_notices = 0.7
	last = foe.pos
	_go(LISTENS)
	_peer = 0.5
	_click(1.2)


func _has_you() -> void:
	last = foe.pos
	_lost = 0.0
	if sly and up.lamp.k > 0.4 and far() > 4.5 and not _he_sees() and _rng.randf() < 0.85 and _slips_off():
		return
	_weave_t = 0.0
	_go(HUNTS)
	_click(1.35)
	spots.emit(self)
	squad.wake(self)
	# (the others hear it click)
	for o in up.droids:
		if o != self and o.alive():
			o.hears(last, 9.0)


# ================================================================ it lies in wait

## Have you got your eyes on it?
func _he_sees() -> bool:
	var e: Transform3D = up.walk.eye()
	var to := middle() - e.origin
	return to.length() < 14.0 and to.normalized().dot(-e.basis.z) > 0.80 and land.sees(e.origin, middle())


## Is there a place beside the way you're going that it gets to before you?
func _slips_off() -> bool:
	_nook = (land as RunMine).nooks.ahead(foe.pos, foe.walk.vel, pos)
	if _nook.is_empty():
		return false
	_told = false
	_click(0.8)
	_go(SLINKS)
	up._note("%s slips off" % kind)
	return true


func _slinks(dt: float) -> void:
	_eyes_on(null)
	var there := _heads(_nook.at, SLINK, dt)
	_walks(SLINK, dt)
	if _too_near() or t > 1.0 and _he_sees() and far() < 7.0:
		_springs()
	elif there or Vector2(_nook.at.x - pos.x, _nook.at.z - pos.z).length() < 0.3:
		_go(LURKS)
	elif _stuck > 1.2 or _lost > FORGETS:
		_gives_up()


func _lurks(dt: float) -> void:
	vel = Vector3.ZERO
	var by: Vector3 = _nook.by
	_swing(atan2(by.x - pos.x, by.z - pos.z), 8.0, 4.0, dt)
	_eyes_on(by + Vector3.UP * 1.4)
	rig.drive("idle", 0.7, 0.35)
	var d := Vector2(foe.pos.x - by.x, foe.pos.z - by.z).length()
	if d < 6.5 and not _told:
		# (a claw on the stone, and what it brushes off the roof)
		_told = true
		Sfx.play_from("claw", land, pos + Vector3.UP, -9.0, 0.1, 0.8)
		(land as RunMine).trickle(by + Vector3.UP * (land.head_room(by) - 0.1), 0.8)
	if d < 1.5 or _too_near() or up.lamp.shows(middle()) and _he_sees() and far() < 8.0:
		_springs()
	elif t > WAITS or _lost > FORGETS or d > 24.0:
		_gives_up()


func _too_near() -> bool:
	return far() < SPRINGS and land.sees(pos + Vector3.UP * 1.2, foe.chest())


func _springs() -> void:
	_notices = 1.0
	last = foe.pos
	_lost = 0.0
	_go(HUNTS)
	_wait = 0.32
	_click(1.35)
	spots.emit(self)
	up._note("%s springs at %.1f m" % [kind, far()])


## It has lost you: its eyes come on again, and it goes to look where your
## light was last.
func _gives_up() -> void:
	_stuck = 0.0
	_notices = 0.2
	_click(1.0)
	_go(COMES)
	_wait = 0.4


# ================================================================ it crosses his way

var _by_to := Vector3.ZERO
var _by_waits := 0.0
var _by_at := 0                   # 0: it walks, 1: stands and looks about, 2: has seen him, 3: runs


## It walks there, stops, looks about, sees him and comes running.
func goes_by(to: Vector3, waits: float) -> void:
	_by_to = to
	_by_waits = waits
	_by_at = 0
	_go(BY)


func _by(dt: float) -> void:
	match _by_at:
		0:
			_eyes_on(null)
			var there := _heads(_by_to, CARE, dt)
			_walks(CARE, dt)
			if there or t > 9.0:
				_by_at = 1
				t = 0.0
				_look = pos + (_by_to - foe.pos).normalized() * 4.0 + Vector3.UP * 1.4
				_click(0.9)
		1:
			# (away from him first, then over its shoulder)
			vel = vel.move_toward(Vector3.ZERO, 6.0 * dt)
			rig.drive("idle", 0.8, 0.35)
			_eyes_on(_look if t < _by_waits * 0.6 else foe.head() + Vector3(1.2, 0.6, 0.0) * smoothstep(_by_waits, _by_waits * 0.6, t))
			_swing(yaw, 6.0, 2.0, dt)
			if t > _by_waits:
				_by_at = 2
				t = 0.0
				_notices = 1.0
				last = foe.pos
				_click(1.35)
				spots.emit(self)
		2:
			vel = Vector3.ZERO
			_eyes_on(foe.head())
			_swing(_to_foe(), 9.0, 6.0, dt)
			rig.drive("idle", 1.0, 0.2)
			if t > 0.75:
				_by_at = 3
				t = 0.0
		3:
			_eyes_on(foe.head())
			_heads(foe.pos, float(how.run) * 1.12, dt)
			if vel.length() > 0.4:
				_swing(atan2(vel.x, vel.z), 12.0, 9.0, dt)
			rig.drive("run_forward", clampf(vel.length() / float(how.clip), 0.5, 1.3), 0.18)
			if far() < RunStruggle.OFF + RunStruggle.COMES - 0.1 or t > 8.0:
				runs_at.emit()


# ================================================================ before it knows

func _rounds(dt: float) -> void:
	_eyes_on(_look if _wait > 0.0 else null)
	if rounds.is_empty():
		_stands(dt)
		return
	if _wait > 0.0:
		vel = Vector3.ZERO
		rig.drive("idle", 1.0, 0.35)
		return
	var c: Variant = rounds[_i]
	if _heads(c if c is Vector3 else land.mid(c), CARE, dt) or _stuck > 1.5:
		_stuck = 0.0
		if rounds.size() > 1:
			if _i + _dir < 0 or _i + _dir >= rounds.size():
				_dir = -_dir
			_i += _dir
		_wait = _rng.randf_range(1.2, 2.8)
		var a := yaw + _rng.randf_range(-1.2, 1.2)
		_look = pos + Vector3(sin(a) * 5.0, 1.5, cos(a) * 5.0)
	_walks(CARE, dt)


func _walks(top: float, dt: float) -> void:
	var real := vel.length()
	if real > 0.2:
		_swing(atan2(vel.x, vel.z), 7.0, 4.0, dt)
	rig.drive("walk_forward", clampf(real / 1.25, 0.6, 1.5) if top < 2.5 else 1.0, 0.3)


func _stands(dt: float) -> void:
	vel = Vector3.ZERO
	rig.drive("idle", 0.8, 0.35)
	if sleeps:
		_eyes_on(null)
		return
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.6, 4.0)
		var a := yaw + _rng.randf_range(-1.1, 1.1)
		_look = pos + Vector3(sin(a) * 5.0, 1.5, cos(a) * 5.0)
	_eyes_on(_look)
	_swing(yaw, 6.0, 2.0, dt)


## It stops and turns to it.
func _listens(dt: float) -> void:
	vel = vel.move_toward(Vector3.ZERO, 9.0 * dt)
	_peer -= dt
	var at := last + Vector3.UP * 1.3
	_eyes_on(at + Vector3(sin(t * 1.9) * 1.2, 0.0, cos(t * 1.4) * 1.2) * smoothstep(1.0, 2.0, t))
	_swing(atan2(last.x - pos.x, last.z - pos.z), 6.0, 3.0, dt)
	rig.drive("idle", 1.0, 0.3)
	if _peer <= 0.0:
		if _notices > 0.3 and _lost < 4.0:
			_go(COMES)
			return
		_notices = 0.0
		_go(ROUNDS)
		_wait = 0.4


## It comes to have a look where that was.
func _comes(dt: float) -> void:
	_eyes_on(last + Vector3.UP * 1.3)
	if _wait > 0.0:
		vel = Vector3.ZERO
		_swing(atan2(last.x - pos.x, last.z - pos.z), 8.0, 5.0, dt)
		rig.drive("idle", 1.0, 0.25)
		return
	var there := _heads(last, 2.7, dt)
	_walks(2.7, dt)
	if there or _stuck > 1.0 or Vector2(last.x - pos.x, last.z - pos.z).length() < 0.8:
		_stuck = 0.0
		_go(LISTENS)
		_peer = _rng.randf_range(2.4, 3.6)
		_notices = minf(_notices, 0.25)


# ================================================================ it has you

func _hunts(dt: float) -> void:
	var d := far()
	var free := land.sees(pos + Vector3.UP * 1.0, foe.pos + Vector3.UP * 0.9)
	_eyes_on(foe.chest() if _sees else last + Vector3.UP * 1.3)
	if d < 3.2 and free and foe == up.you and up.fists.up:
		if duel == null:
			duel = RunDuel.new(self)
		_go(DUELS)
		duel.begins()
		return
	if d < REACH and free:
		_swing(_to_foe(), 12.0, 9.0, dt)
		vel = vel.move_toward(Vector3.ZERO, 20.0 * dt)
		if _wait <= 0.0 and absf(angle_difference(yaw, _to_foe())) < 0.5 and up.may_cut(self):
			_cuts_at()
		else:
			rig.drive("idle", 1.0, 0.25)
		return
	if d < 3.2 and not up.may_cut(self):
		# (another one is at him: it waits its turn)
		vel = vel.move_toward(Vector3.ZERO, 14.0 * dt)
		_swing(_to_foe(), 9.0, 6.0, dt)
		rig.drive("idle", 1.0, 0.3)
		return
	if _lost > 4.0 and not _sees:
		_go(COMES)
		_notices = 0.5
		return
	var to := foe.pos as Vector3 if _sees or d < 2.5 else last
	# From side to side, so that a lamp has trouble staying on it.
	_weave_t -= dt
	if _weave_t <= 0.0:
		_weave_t = _rng.randf_range(0.45, 0.95)
		_weave = -signf(_weave if _weave != 0.0 else _side) * _rng.randf_range(0.7, 1.5)
	if d > 3.0:
		var x := Vector3(to.z - pos.z, 0, pos.x - to.x).normalized() * _weave
		var by := to.lerp(pos, clampf(1.0 - 2.6 / d, 0.0, 1.0)) + x
		if land.in_trench(by.x, by.z) and _free(Vector2(pos.x, pos.z), Vector2(by.x, by.z)):
			to = by
	_heads(to, float(how.run) * (0.85 if d < 3.0 else 1.0), dt)
	var real := vel.length()
	if real > 0.4:
		_swing(atan2(vel.x, vel.z), 12.0, 9.0, dt)
	rig.drive("run_forward", clampf(real / float(how.clip), 0.5, 1.25), 0.18)


func _cuts_at() -> void:
	_go(CUTS)
	_cut_at = false
	warned = false
	gone_by += 1
	var clip := "swing" if _rng.randf() < 0.5 else "chop"
	_cut = CloseFx.CUTS[clip]
	(rig as BladeRig).gesture(clip, 0.12, CUT_PACE, _cut[1], _cut[2])
	_trail_t = -((float(_cut[0]) - float(_cut[1])) / CUT_PACE - 0.2)


## Seconds until its edge is there.
func lands_in() -> float:
	if mode == CUTS and duels():
		return duel.lands_in()
	return (float(_cut[0]) - float(_cut[1])) / CUT_PACE - t if mode == CUTS else 9.0


## Is this cut one of RunDuel's?
func duels() -> bool:
	return duel != null and not duel.move.is_empty()


func _cutting(dt: float) -> void:
	if duels():
		duel.cutting(dt)
		return
	var land_at := (float(_cut[0]) - float(_cut[1])) / CUT_PACE
	_eyes_on(foe.chest())
	if t < land_at - 0.12:
		_swing(_to_foe(), 9.0, 5.0, dt)
		if far() > GAP:
			vel = ((foe.pos as Vector3) - pos) * Vector3(1, 0, 1)
			vel = vel.normalized() * 0.9
			_moves(dt)
	else:
		vel = Vector3.ZERO
	if t >= land_at and not _cut_at:
		_cut_at = true
		cuts.emit(self)
	if t >= (float(_cut[2]) - float(_cut[1])) / CUT_PACE:
		_go(HUNTS)
		_wait = _rng.randf_range(0.3, 0.7)


## Would its edge get to somebody there?
func reaches(p: Vector3) -> bool:
	if duels():
		return duel.reaches(p)
	var d := (p - pos) * Vector3(1, 0, 1)
	return d.length() < TOUCHES and absf(angle_difference(yaw, atan2(d.x, d.z))) < 0.95


# ================================================================ hit

func hit(at: Vector3, way: Vector3, much := 1.0) -> bool:
	if mode == OFF:
		return false
	lives -= ceili(much)
	last = foe.pos
	_lost = 0.0
	_notices = 1.0
	sleeps = false
	if lives <= 0:
		_head.visible = false
		_trail_t = -1.0
		_falls_apart(at, way)
		return true
	_glow(Color(RidgeTrenchDroid.STRUCK, 0.35))
	thrown(Vector3(way.x, 0, way.z).normalized(), 2.6, 0.5)
	return false


func blown(way: Vector3) -> void:
	if mode == OFF:
		return
	_head.visible = false
	super(way)


## Back a step or two, for so long.
func thrown(way: Vector3, k := 2.4, secs := 0.5) -> void:
	if mode == OFF:
		return
	_push = way * k
	_wait = secs
	_trail_t = -1.0
	_go(REELS)
	if rig.body != null:
		rig.body.rock(way, 2.2)
	(rig as BladeRig).gesture("react_left" if _rng.randf() < 0.5 else "react_right", 0.08, 1.35, 0.05, 0.80)


func _reels(dt: float) -> void:
	vel = _push
	var real := _moves(dt)
	if _flies and t > 0.04 and _push.length() > 1.6 and real < _push.length() * 0.5:
		_slams()
		return
	_push *= exp((-5.0 if not _flies else -2.6) * dt)
	if _wait <= 0.0:
		vel = Vector3.ZERO
		_flies = false
		_go(DUELS if duel != null and up.fists.up else HUNTS)
		_wait = 0.1


# ---------------------------------------------------------------- with bare hands

## A blow of his gets there ("jab", "heavy", ..). What it came to: RunDuel.takes().
func struck_by(what: String, at: Vector3, way: Vector3) -> String:
	if mode == OFF:
		return "down"
	if duel == null:
		duel = RunDuel.new(self)
	var came := duel.takes(what, at, way)
	if came != "down" and mode not in [HUNTS, CUTS, DUELS, REELS, HELD]:
		_has_you()
	return came


func done_for(at: Vector3, way: Vector3) -> void:
	_head.visible = false
	_trail_t = -1.0
	_falls_apart(at, way)


## Its eyes light up before a blow nobody can catch.
func flares() -> void:
	_flare = 1.0


func half_blind() -> void:
	_blind = true


## He has it by the arm, or by the head.
func held() -> void:
	vel = Vector3.ZERO
	_trail_t = -1.0
	_go(HELD)
	if rig.body != null:
		rig.body.look_at = null


func stays_at(p: Vector3, deg: float, dt: float) -> void:
	var k := 1.0 - exp(-13.0 * dt)
	var q := land.keep_out(Vector2(lerpf(pos.x, p.x, k), lerpf(pos.z, p.z, k)), WIDE, pos.y)
	pos.x = q.x
	pos.z = q.y
	yaw = lerp_angle(yaw, deg, k)
	rig.drive("idle", 1.0, 0.2)


## Thrown aside: what it flies into does the rest.
func flung(way: Vector3) -> void:
	thrown(way, 6.2, 0.75)
	_flies = true
	if duel != null:
		duel.shaken(0.7)


func _slams() -> void:
	_flies = false
	var at := middle()
	Sfx.play_from("hit_metal", land, at, 3.0, 0.08, 0.6)
	Sfx.play_from("cover_smash", land, at, -5.0, 0.1, 1.2)
	up.noise_at(at, 6.0)
	if land is RunMine:
		(land as RunMine).trickle(pos + Vector3.UP * (land as RunMine).tall_at(pos.x, pos.z), 0.6)
	struck_by("slam", at, _push.normalized())


## Its head comes off, without much noise.
func twisted_off(way: Vector3) -> void:
	_head.visible = false
	lives = 0
	_falls_apart(pos + Vector3.UP * 1.62, way)


func head() -> Vector3:
	return (rig.global_transform * (rig._sk.transform * rig._sk.get_bone_global_pose(_head.bone_idx).origin) if _head.bone_idx >= 0 else pos + Vector3.UP * 1.66) + Vector3.DOWN * _down


## The wrist of the arm with the blade.
func sword_arm() -> Vector3:
	var b := rig as BladeRig
	return b._sword.global_position if b._sword != null and b._sword.is_inside_tree() else pos + Vector3.UP * 1.3


## Its blade goes its own way.
func _drops(push: Vector3) -> void:
	var b := rig as BladeRig
	_dropped = b._sword
	b.drop(land, push, land.stands(pos.x, pos.z, pos.y))


func away() -> void:
	super()
	if is_instance_valid(_trail):
		_trail.queue_free()


# ================================================================ what one hears and sees of it

func _steps(dt: float) -> void:
	var v := vel.length()
	if v < 0.5 or mode in [CUTS, REELS]:
		return
	_foot_t += dt * (1.0 + v * 0.75)
	if _foot_t >= 1.0:
		_foot_t = 0.0
		Sfx.play_from("step_b1", land, pos, -14.0 if v < 1.6 else -17.0 if mode == SLINKS else -5.0, 0.12, 0.9)

var _foot_t := 0.0


## They don't talk. They click to each other.
func _click(pitch := 1.0) -> void:
	for i in _rng.randi_range(2, 4):
		up.after(i * _rng.randf_range(0.06, 0.11), func() -> void:
			if alive():
				Sfx.play_from("knuckles", land, pos + Vector3.UP * 1.7, 2.0, 0.08, 1.5 * pitch))
	_click_t = _rng.randf_range(5.0, 11.0)


func _clicks(dt: float) -> void:
	_click_t -= dt
	if _click_t <= 0.0 and mode in [ROUNDS, LISTENS, COMES] and not sleeps:
		_click(_rng.randf_range(0.85, 1.05))


## The light its edge leaves in the air.
func _edge(dt: float) -> void:
	const FADE := 0.16
	const LONG := 0.34
	if mode == CUTS:
		var was := _trail_t
		_trail_t += dt
		if was < 0.0 and _trail_t >= 0.0:
			Sfx.play_from("blade_swing", land, pos + Vector3.UP * 1.3, 1.0, 0.06)
			if _trail == null:
				_trail = MeshInstance3D.new()
				_trail.mesh = ImmediateMesh.new()
				_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_trail.material_override = RidgeTrenchDroid.ribbon()
				land.add_child(_trail)
			_been.clear()
	elif _trail_t >= 0.0:
		_trail_t += dt
	if _trail == null:
		return
	var im := _trail.mesh as ImmediateMesh
	if _trail_t < 0.0:
		if not _been.is_empty():
			_been.clear()
			im.clear_surfaces()
		return
	var r := rig as BladeRig
	if _trail_t < LONG and mode == CUTS:
		_been.append([r.tip(), r.middle(), _trail_t])
	while not _been.is_empty() and _trail_t - float(_been[0][2]) > FADE:
		_been.pop_front()
	im.clear_surfaces()
	if _been.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for e: Array in _been:
		var k := 1.0 - (_trail_t - float(e[2])) / FADE
		im.surface_set_color(Color(CloseFx.PALE, 0.55 * k))
		im.surface_add_vertex(e[0])
		im.surface_set_color(Color(CloseFx.PALE, 0.0))
		im.surface_add_vertex(e[1])
	im.surface_end()
