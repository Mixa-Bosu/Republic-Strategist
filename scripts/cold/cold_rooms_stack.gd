class_name ColdStack
extends RefCounted
## The way in at the loading door, as a film sees it: your men and you stacked
## up on both sides of it in the dark bay (ColdBay), the lamps on your blasters
## on. The view draws in on them, low and slow. Then m1 has the door open, they
## go in one after another, and the view goes in behind them and becomes your
## own eyes.
##
##   [do stack]           from here the view is this one's. Everybody has been put
##                        at his place and given his pose by the story
##   [do go]              the card goes out, m1 presses, the door opens, they go in.
##                        It may come at any moment
##   [wait_cue in]        the view is yours (or the corner camera's: V)
##
## Everything runs on the place's own clock, so a story that is clicked through
## or skipped ends the same: over() puts right what is still to come.

const OFF := 0
const STACK := 1
const GO := 2
const DONE := 3

const FOV := 44.0                ## how the camera sees while they stand there, degrees
const FROM := Vector3(-0.42, 1.12, -12.9)
const TO := Vector3(0.10, 1.32, -7.35)
const DRAWS := 9.4               ## seconds from the one to the other
const EYES_AT := Vector3(0.06, 1.57, 3.5)       ## where the view becomes yours
const LEVEL := -3.6              ## so far on it draws level with you, by the door
const FAST := 2.35               ## metres a second it goes in behind them
const DARK := 0.05               ## how much light of their own the men get out here (LivePlace.rim): shapes, no faces
const NIGHT := 0.24              ## and what there is from all sides: the hall has more
const RED := Color(1.0, 0.10, 0.06)

## Where each one's lamp lies while he stands there: a point on the floor or on
## the foot of the door, and how far it wanders (metres).
const LIGHTS := {
	"you": [Vector3(-0.50, 0.0, -1.15), 0.09],
	"m1": [Vector3(0.95, 0.0, -1.95), 0.13],
	"m2": [Vector3(-1.85, 0.0, -2.35), 0.18],
	"m3": [Vector3(2.35, 0.0, -2.70), 0.16],
	"m4": [Vector3(-2.75, 0.0, -3.10), 0.15],
	"m5": [Vector3(2.75, 0.0, -3.05), 0.16],
	"m6": [Vector3(0.80, 0.20, 0.35), 0.14],
	"m7": [Vector3(-0.60, 0.0, -2.95), 0.17],
	"m8": [Vector3(0.05, 0.0, -6.45), 0.22],
}
## The order they go in: who, seconds after the one before him, and past which marks.
const ORDER := [
	["m2", 0.0, ["round", "step_l", "sill_l", "lead"], true],
	["m1", 0.62, ["step_r", "sill_r", "side2"], true],
	["m4", 0.58, ["round", "step_l", "sill_l", "cover"], true],
	["m5", 0.62, ["step_r", "sill_r", "feel"], true],
	["m8", 0.70, ["step_l", "sill_l", "side3"], true],
	["m7", 0.56, ["step_r", "sill_r", "side1"], true],
	["m3", 0.72, ["step_r", "sill_r", "read"], false],
	["m6", 2.7, ["step_l", "sill_l", "back"], false],
]

var h                             # the hall (ColdHall)
var p                             # the place (cold_store.gd)
var bay: ColdBay
var card: ColdCard
var phase := OFF
var _t := 0.0                    # seconds since [do stack]
var _g := -1.0                   # and since [do go]
var _acts: Array = []            # [second, what]: small things they do while they wait
var _at := Vector3.ZERO          # the camera, how fast it goes in, how it looks
var _v := 0.0
var _see := Vector3.ZERO
var _from := [FROM, Vector3.ZERO]   # where it was, and looked, when it set off after them
var _fov := FOV
var _goes := INF                 # when (in _g) it sets off after them
var _last := 0.0                 # when the last of them sets off
var _yours := false              # the view is your eyes'
var _in := [0.0, 0.0]            # the same two in the hall
var _dots: Array = []            # the small red marks on their blasters
var _own: SpotLight3D            # the lamp on your blaster, for your own eyes: it follows where you look
var _own_k := 0.0
var _ends := false               # the fight takes over: yours goes out
var _sent := {}
var _ph := {}


func _init(hall) -> void:
	h = hall
	p = hall.p
	bay = hall.bay


func _man(id: String) -> LiveMan:
	var s: LiveStage = p.stage
	if s == null or s.out(id) or not s.has_man(id):
		return null
	return s.men[s.key(id)]


func on() -> bool:
	return phase == STACK or phase == GO


func begin() -> void:
	_ends = false
	var s: LiveStage = p.stage
	if s == null:
		return
	phase = STACK
	_t = 0.0
	_in = [p.rim, p.env.ambient_light_energy]
	p.rim = DARK
	p.env.ambient_light_energy = NIGHT
	for id: String in LIGHTS:
		_marked(_man(id))
	_at = FROM
	_v = 0.0
	_see = Vector3(0.0, 2.05, 0.0)
	card = ColdCard.make(p, Vector3(0.0, 0.0, -2.35), ["Cold Store Nine, Umbara", ["Objective", "free the crews"], ["Held by", "General Renn"]], ColdBay.LAYER)
	p.post(Vector3(0, 0, -2.35), 0.16)
	var i := 0
	for id: String in LIGHTS:
		_ph[id] = i * 1.7
		i += 1
	_acts = [
		[1.5, func(): card.show_it(true)],
		[2.3, func(): _looks("m2", Vector3(-1.5, 1.5, -14.0))],
		[3.3, func(): _pats()],
		[3.9, func(): _looks("m2", Vector3(0, 1.3, 0.3))],
		[4.6, func(): _nods("m1")],
		[4.9, func(): _checks("m5")],
		[1.8, func(): _looks("m7", Vector3(3.6, 1.5, -13.0))],
		[4.2, func(): _looks("m7", Vector3(0, 1.4, 0.4))],
		[5.5, func(): _signs("m7", -0.44)],
		[5.9, func(): _looks("m4", Vector3(-1.0, 1.4, -13.0))],
		[7.3, func(): _signs("you", 0.0)],
		[7.6, func(): _looks("m4", Vector3(0, 1.3, 0.3))],
		[8.2, func(): _looks("m1", bay.panel_at)],
	]
	_place()


## The door, now. (Whatever they were still going to do while they waited is off.)
func go() -> void:
	if phase != STACK:
		return
	phase = GO
	_g = 0.0
	_acts.clear()
	card.show_it(false)
	var s: LiveStage = p.stage
	for id in LIGHTS:
		var hands: ShipHands = p.hands_of(id)
		if hands != null and id != "you":
			hands.free_up()
	s.run("look", ["m1", "%.2f,%.2f" % [bay.panel_at.x, bay.panel_at.z]])
	p.later(0.10, func(): _presses())
	var at := 3.35
	for e in ORDER:
		if _man(e[0]) == null:
			continue
		if e[0] == "m6":
			# (he has their backs: he comes when the view is through, and stays by the door)
			_last = at
		at += float(e[1])
		_sent[e[0]] = at
	if _man("m6") == null:
		_last = at
	# (it goes in with the last ones: nobody runs into the lens from behind)
	_goes = clampf(_last - 1.5, 3.8, 7.2)
	_sent["you"] = INF


# ================================================================ a frame

func tick(dt: float) -> void:
	if phase == OFF:
		return
	_t += dt
	card.tick(dt)
	if phase == STACK:
		for a in _acts.duplicate():
			if _t >= float(a[0]):
				_acts.erase(a)
				(a[1] as Callable).call()
	elif phase == GO:
		_going(dt)
	# (the hall's own light finds them on the way in)
	if phase != STACK and (_g >= _goes or phase == DONE):
		p.rim = move_toward(p.rim, _in[0], dt * 0.22)
		p.env.ambient_light_energy = move_toward(p.env.ambient_light_energy, _in[1], dt * 0.10)
	_aims(dt)
	var lamps := []
	for id: String in LIGHTS:
		var m := _man(id)
		if m != null and m.man != null and m.man.gun_node() != null:
			for c in m.man.gun_node().get_children():
				if c is GunLamp:
					lamps.append(c)
	bay.lit_by(lamps)
	_yours_lit(dt)
	if on():
		_moves(dt)
		_place()


func _going(dt: float) -> void:
	var was := _g
	_g += dt
	bay.unlock((_g - 1.55) / 1.25)
	if was < 1.55 and _g >= 1.55:
		Sfx.play_from("lamp_green", p, bay.panel_at, -8.0, 0.0, 0.8, -4.0)
	if was < 2.25 and _g >= 2.25:
		Sfx.play_from("ramp_thud_1", p, Vector3(0, 2.4, 0), -4.0, 0.03, 1.15, -3.0)
	if was < 2.45 and _g >= 2.45:
		h.cue("open", [])
	# (you after it: you set off as it draws level, and the next thing is what you see)
	if _sent.has("you") and _at.z > LEVEL:
		_sent["you"] = _g
	for id: String in _sent.keys():
		if _g >= float(_sent[id]):
			_sent.erase(id)
			_enters(id)


func _enters(id: String) -> void:
	var s: LiveStage = p.stage
	var m := _man(id)
	if m == null:
		return
	var marks: Array = ["step_l", "sill_l", "mid"]
	var runs := false
	for e in ORDER:
		if e[0] == id:
			marks = e[2]
			runs = e[3]
	var hands: ShipHands = p.hands_of(id)
	if hands != null:
		hands.free_up()
		hands.lean = 0.0
		hands.turn = 0.0
	m.pace = 0.0 if runs else 1.72
	s.run("pose", [id, "off"])
	s.run("run" if runs else "walk", [id] + marks)


# ================================================================ the camera

func _moves(dt: float) -> void:
	if phase == STACK or _g < _goes:
		# in on them, at an even pace that eases in and dies away
		var u := clampf(_t / DRAWS, 0.0, 1.4)
		var k := u if u < 0.80 else 0.80 + 0.20 * (1.0 - exp(-(u - 0.80) / 0.20))
		var z := _at.z
		_at = FROM.lerp(TO, k)
		_see = Vector3(lerpf(0.10, 0.0, k), lerpf(2.18, 2.02, k), 0.0)
		_v = maxf(0.0, (_at.z - z) / maxf(dt, 0.001))
		_from = [_at, _see]
		return
	# in behind them: over the sill it looks up, for that is where the hall goes
	var left := EYES_AT.z - _at.z
	var want := minf(FAST, sqrt(2.0 * 1.1 * maxf(left, 0.0)) + 0.35)
	_v = move_toward(_v, want, (1.15 if want > _v else 2.6) * dt)
	_at.z = minf(EYES_AT.z, _at.z + _v * dt)
	# (from wherever the door's opening found it: a click makes it early)
	var a: Vector3 = _from[0]
	var b: Vector3 = _from[1]
	var u := clampf((_at.z - a.z) / (EYES_AT.z - a.z), 0.0, 1.0)
	_at.x = lerpf(a.x, EYES_AT.x, smoothstep(0.0, 1.0, u))
	_at.y = lerpf(a.y, EYES_AT.y, smoothstep(0.1, 0.9, u))
	var w := clampf((_at.z - TO.z) / (EYES_AT.z - TO.z), 0.0, 1.0)
	var up := smoothstep(0.35, 0.72, w) * (1.0 - smoothstep(0.80, 1.0, w))
	_see = Vector3(lerpf(b.x, 0.0, u), lerpf(b.y, 1.72, smoothstep(0.0, 1.0, u)) + 3.6 * up, lerpf(0.0, 15.0, smoothstep(0.0, 0.8, w)))
	_fov = lerpf(FOV, LiveStage.FOV_EYES, smoothstep(0.05, 0.95, w))
	if left < 0.05 and not _yours:
		_becomes_you()


func view() -> Transform3D:
	var t := _t
	# (somebody holds it, but he holds it well)
	var at := _at + Vector3(sin(t * 0.83) * 0.012 + sin(t * 1.9 + 1.0) * 0.004, sin(t * 1.13 + 2.0) * 0.009, 0.0)
	var b := Basis.looking_at(_see - at, Vector3.UP)
	b = b * Basis.from_euler(Vector3(sin(t * 0.71 + 0.4) * 0.0022, sin(t * 0.57) * 0.0026, sin(t * 0.43 + 1.2) * 0.0030))
	return Transform3D(b, at)


func _place() -> void:
	var s: LiveStage = p.stage
	if s == null:
		return
	var at := view()
	if not s.motion and not _yours:
		# (no camera moves for whoever has them off: it stands and sees them all go
		# in, and cuts to your eyes at the moment it would have got there)
		var stands := FROM.lerp(TO, 0.55)
		at = Transform3D(Basis.looking_at(Vector3(0, 2.1, 0) - stands, Vector3.UP), stands)
		_fov = FOV
	if _yours:
		return
	if float(s._shake[1]) > 0.0:
		# (LiveStage leaves a flown camera alone)
		s._shake[1] = float(s._shake[1]) - p.get_process_delta_time()
		var a := pow(clampf(float(s._shake[1]) / float(s._shake[2]), 0.0, 1.0), 1.4) * float(s._shake[0]) / 14.0
		var t := _t * TAU
		at *= Transform3D(Basis.from_euler(Vector3(sin(t * 6.3) + 0.6 * sin(t * 9.7 + 1.0), 0.6 * sin(t * 5.1 + 2.0), 0.9 * sin(t * 7.1 + 0.5)) * 0.006 * a), Vector3.ZERO)
	s.flown = {"at": at, "fov": _fov}


## It has got to where your eyes are to be: they are yours now, from the same
## place, the same way. Whoever watches from the corner sees himself come in.
func _becomes_you() -> void:
	var s: LiveStage = p.stage
	_yours = true
	var was := view()
	s.set_view("eyes")
	phase = DONE
	s.flown = {}
	if s.view == "eyes" and s.me != null:
		var f := -was.basis.z
		var here := Vector3(was.origin.x, 0.0, was.origin.z)
		s.me.put(Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), here))
		s.you.pos = here
		s.you.yaw = atan2(-f.x, -f.z)
		s.you.pitch = asin(clampf(f.y, -1.0, 1.0))
		s.you.vel = f.slide(Vector3.UP).normalized() * _v
	p.done.emit("in")


## In your own eyes you have no blaster in your hands (LiveBody), so the lamp on
## it hangs beside your eyes and swings after them. From the corner you carry it.
func _yours_lit(dt: float) -> void:
	var s: LiveStage = p.stage
	if phase != DONE or s == null or s.me == null or s.me.man == null:
		return
	var eyes := s.view != "room"
	s.me.man.gun_away = eyes
	if _own == null:
		_own = SpotLight3D.new()
		_own.light_color = GunLamp.WHITE
		_own.spot_range = 26.0
		_own.spot_angle = 14.0
		_own.spot_angle_attenuation = 2.2
		_own.spot_attenuation = 0.35
		_own.light_specular = 0.4
		_own.light_cull_mask &= ~ColdBay.LAYER
		p.add_child(_own)
		_own.global_basis = s.cam.global_basis
	_own_k = move_toward(_own_k, 1.0 if eyes and not _ends else 0.0, dt * 1.8)
	_own.visible = _own_k > 0.0
	_own.light_energy = 8.0 * _own_k
	var at := s.cam.global_transform.orthonormalized()
	var held := at.basis * Basis.from_euler(Vector3(-0.09 + sin(_t * 0.9) * 0.012, 0.015 + sin(_t * 0.67 + 1.0) * 0.014, 0.0))
	_own.global_basis = Basis(_own.global_basis.get_rotation_quaternion().slerp(held.get_rotation_quaternion(), 1.0 - exp(-8.0 * dt)))
	_own.global_position = at * Vector3(0.17, -0.30, -0.12)


## The story is past it: whatever hasn't happened yet has now.
func over() -> void:
	_ends = true
	if phase == OFF or phase == DONE:
		return
	if h._opens < 0.0:
		h.cue("wide", [])
	bay.unlock(1.0)
	card.show_it(false)
	# (who hasn't gone in stands where he was going)
	for id: String in _sent.keys():
		_enters(id)
		var ends := "mid"
		for e in ORDER:
			if e[0] == id:
				ends = e[2][-1]
		if _man(id) != null:
			_man(id).put(p.stage.spot(ends))
	_sent.clear()
	_at = EYES_AT
	_see = Vector3(0, 1.72, 15.0)
	if not _yours:
		_becomes_you()


# ================================================================ their lamps

## A blaster points where his chest does: so his chest goes round and down by
## what the light is off by, a little at a time.
func _aims(dt: float) -> void:
	for id: String in LIGHTS:
		var m := _man(id)
		if m == null or m.man == null or m.man.gun_node() == null or not m.man.is_inside_tree() or m.man.is_gesturing():
			continue
		var hands: ShipHands = p.hands_of(id)
		if hands == null:
			continue
		if phase == DONE or m.doing != LiveMan.STAND or phase == GO and not _sent.has(id) and id != "you":
			continue
		var e: Array = LIGHTS[id]
		var t := _t + float(_ph[id])
		var goal: Vector3 = e[0] + Vector3(sin(t * 0.71) + 0.5 * sin(t * 1.63 + 1.0), 0.35 * sin(t * 0.9 + 0.5) if (e[0] as Vector3).y > 0.0 else 0.0, sin(t * 0.53 + 2.0) + 0.4 * sin(t * 1.31)) * float(e[1])
		var way := -m.man.gun_node().global_basis.z
		var to: Vector3 = goal - m.man.muzzle()
		var round_ := rad_to_deg(angle_difference(atan2(way.x, way.z), atan2(to.x, to.z)))
		var down := rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()) - atan2(to.y, Vector2(to.x, to.z).length()))
		var k := (6.0 if _t < 0.8 else 1.5) * dt
		hands.turn = clampf(hands.turn + clampf(round_, -40.0, 40.0) * k, -34.0, 34.0)
		hands.lean = clampf(hands.lean + clampf(down, -30.0, 30.0) * k, -14.0, 29.0)


# ================================================================ what they do while they wait

func _looks(id: String, at: Vector3) -> void:
	var m := _man(id)
	if m != null:
		m.look = at


## Three red marks down each side of his blaster, as big as a finger nail: you
## see them when you see nothing else of him.
func _marked(m: LiveMan) -> void:
	if m == null or m.man == null or m.man.gun_node() == null or not m.man.gun_node().is_inside_tree():
		return
	var gun := m.man.gun_node()
	var ahead := gun.to_local(m.man.muzzle())
	var lit := ColdRooms.pane(RED, 2.2)
	var glow := BattleFx.paint("flare", RED, true)
	var n := Node3D.new()
	gun.add_child(n)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			ColdRooms.quiet(VetKit.box(n, Vector3(0.004, 0.010, 0.020), Vector3(ahead.x + s * 0.026, ahead.y + 0.012, ahead.z * (0.42 - 0.12 * i)), lit))
		var g := MeshInstance3D.new()
		g.mesh = CineKit.quad()
		g.material_override = glow
		g.scale = Vector3.ONE * 0.13
		g.position = Vector3(ahead.x + s * 0.034, ahead.y + 0.012, ahead.z * 0.30)
		n.add_child(ColdRooms.quiet(g))
	_dots.append(n)


func _nods(id: String) -> void:
	var m := _man(id)
	if m != null and m.body != null:
		m.body.nod()


func _checks(id: String) -> void:
	var m := _man(id)
	if m != null and m.man.gun == "":
		m.once("shuttle/check_rifle", 1.0)


## m3's hand on the shoulder in front of him: here, behind you. Twice.
func _pats() -> void:
	var a := _man("m3")
	var b := _man("m1")
	var hands: ShipHands = p.hands_of("m3") if a != null else null
	if hands == null or b == null:
		return
	# (a bone asked for its place gives his clip's: the shoulder as he leans is where this hangs)
	var sk := b.man.skeleton()
	var sh := BoneAttachment3D.new()
	sh.bone_name = sk.get_bone_name(b.man._bone["r_upper"])
	sk.add_child(sh)
	var began := _t
	hands.to("l", "pat", func() -> Array:
		var u := _t - began - 0.55
		var on := 0.05 * maxf(0.0, sin(clampf(u / 0.34, 0.0, 2.0) * PI)) if u > 0.0 and u < 0.68 else 0.0
		if not is_instance_valid(sh):
			return p.his_way(hands.rig, hands.rig.global_position + Vector3(0, 1.1, 0), Vector3.DOWN, Vector3.LEFT, 0.3)
		var back: Vector3 = b.rig.global_basis.z.normalized() * -(0.125 + on)
		return p.his_way(hands.rig, sh.global_position + back + Vector3(0, 0.045 + on * 0.6, 0), Vector3(-0.62, 0.78, 0.0), Vector3(-0.78, -0.62, 0.0), 0.16), 0.5, Vector3(0.6, -0.8, -0.1))
	p.later(1.55, func(): hands.free_up("l"))
	p.later(1.8, sh.queue_free)


## A flat hand up, and down towards the door. `low`: how much lower his
## shoulders are than those of a man who stands, metres.
func _signs(id: String, low: float) -> void:
	var a := _man(id)
	var hands: ShipHands = p.hands_of(id) if a != null else null
	if hands == null:
		return
	var began := _t
	hands.to("l", "sign", func() -> Array:
		var u := smoothstep(0.75, 1.02, _t - began)
		var at := Vector3(0.26, 1.60 + low, 0.27).lerp(Vector3(0.13, 1.32 + low, 0.52), u)
		var fingers := Vector3(0.05, 0.98, 0.15).lerp(Vector3(-0.05, 0.16, 0.98), u).normalized()
		return [at, fingers, Vector3(-0.55, 0.0, 0.83).lerp(Vector3(-1.0, 0.0, 0.0), u).normalized(), 0.04], 0.55, Vector3(0.75, -0.65, -0.1))
	p.later(1.75, func(): hands.free_up("l"))


## Three keys, and his hand comes back to his blaster.
func _presses() -> void:
	var hands: ShipHands = p.hands_of("m1")
	if hands == null:
		return
	var began := _t
	var c: Vector3 = bay.panel_at
	const AT := [Vector2(-0.05, 0.05), Vector2(0.05, 0.01), Vector2(0.0, -0.03)]
	hands.to("l", "keys", func() -> Array:
		var u := maxf(0.0, (_t - began - 0.52) / 0.29)
		var i := clampi(floori(u), 0, 2)
		var f := u - i
		var over_: Vector2 = (AT[maxi(i - 1, 0)] as Vector2).lerp(AT[i], TrooperRig.ease(clampf(f / 0.5, 0.0, 1.0)))
		var on := smoothstep(0.45, 0.65, f) * (1.0 - smoothstep(0.80, 1.05, f)) if u > 0.0 else 0.0
		return p.his_way(hands.rig, c + Vector3(over_.x, over_.y + 0.005, 0.0 - 0.035 + 0.045 * on), Vector3(-0.45, 0.80, 0.40), Vector3(-0.1, -0.35, 1.0), 0.32), 0.5, Vector3(0.75, -0.7, -0.1))
	p.later(1.55, func(): hands.free_up("l"))
