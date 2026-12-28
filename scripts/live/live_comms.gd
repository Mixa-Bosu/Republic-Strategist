class_name LiveComms
extends RefCounted
## A man of a live scene on his comms. (Casper, Dec 24: "If they're long
## distance like starrs make sure they're using the comms in their helmet like
## the commanding officer does leaving the Nu shuttle cutscene, and if changing
## channels or cutting comms is necessary, then the pressing buttons on wrist
## animation from the LAAT".)
##   talk(true)   two fingers of his left hand to the grey square on the side of
##                his helmet, for as long as he talks (shuttle/comm_press); with
##                no helmet on he has the set on his right forearm up before his
##                mouth instead
##   tap()        that forearm across his chest with the set lit, his other
##                hand comes over and one finger presses a button: another
##                channel, or the end of it (CineLaat's close-up)
## Laid over whatever the rest of him is doing: he can sit, run or stand.

## The grey square on his helmet from his head bone, his own way round (x to
## his left, y up, z ahead), and how the two fingers lie: tools/bake_moves.gd,
## _to_comlink.
## (Those are for the bridge of the shuttle, seen from behind. From in front the
## same hand came straight at his visor and seemed to poke it: here it lies
## along his cheek, further back, and the fingers point up to his ear.)
const EAR := Vector3(0.115, 0.100, -0.088)
const ALONG := Vector3(-0.22, 0.66, -0.72)
const PALM := Vector3(-0.90, -0.05, -0.42)
const ELBOW := Vector3(0.75, -0.55, 0.45)
const BACK := Vector3(0.45, -0.3, -0.85)     # (as his arm hangs, his elbow points behind him)
const BY := Vector3(0.30, 1.24, 0.36)        # his hand comes up past here
const UP := 0.66                             # seconds to it, and off it again
const DOWN := 0.7
## The set on his right forearm: how his upper arm and his forearm lie (x is
## out from his side), and which way the set faces: pressing it.
const MOUTH := Vector3(0.015, -0.175, 0.19)  # talking: his wrist, from the root of his head ...
const RIBS := Vector3(-0.6, -1.0, 0.25)      # ... which way his elbow is ...
const TO_HIM := Vector3(0.0, 0.8, -0.6)      # ... which way the set faces ...
const LOOSE_HAND := [0.3, 0.42, 0.5, 0.56, 0.6]   # ... how far each finger is shut, his thumb first ...
const TILT := Vector2(0.22, 0.05)            # ... and how far his head bends to it, down and to that side
const TAP := [Vector3(0.35, -0.8, 0.45), Vector3(-0.85, 0.42, 0.32), Vector3(-0.1, 0.9, 0.05)]
const BENT := Vector3(0.85, -0.6, 0.2)       # the elbow of the hand that comes over: out from his side, low
const TAP_AT := 0.95                         # into tap(): the button goes down ...
const TAP_ALL := 2.15                        # ... and his arms are his own again

var m: LiveMan
var u := 0.0                  # how far his fingers are on their way to his helmet
var arm := 0.0                # ... and his forearm to his mouth
var talks := false
var listens := false          # he keeps them there while somebody else talks to him ([comms id hold])
var stays := 0.0              # he keeps it there a moment, in case he goes on
var press := 9.0              # seconds since his fingers got there
var t := 99.0                 # into tap()
var clock := 0.0
var since := 0.0              # seconds since that arm set off
var _bends := 1.0             # how much of the bend his head has: all of it while he looks at the set
var _kit: CineLaat.Kit
var _was := {}                # each joint's two ends as they were a frame ago, and when


func _init(who: LiveMan) -> void:
	m = who


func talk(yes: bool) -> void:
	if yes:
		talks = true
		stays = 0.55
	elif talks:
		talks = false


func tap() -> void:
	talks = false
	listens = false
	stays = 0.0
	t = 0.0
	if _kit == null and m.man != null:
		_kit = CineLaat.Kit.new()
		_kit.wrist_rig = m.man
		m.rig.add_child(_kit)
		_kit.wrist.top_level = true
		_kit.set_process(false)      # (it would look before his arm is where we put it)
		LiveStage.show_up(_kit)


func busy() -> bool:
	return talks or stays > 0.0 or u > 0.001 or arm > 0.001 or t < TAP_ALL


## After everything else that poses him.
func apply(delta: float) -> void:
	if m.man == null or m.man.skeleton() == null:
		return
	clock += delta
	if not talks:
		stays -= delta
	var on := talks or stays > 0.0
	var was := u
	u = move_toward(u, 1.0 if on and m.hat else 0.0, delta / (UP if on else DOWN))
	if u >= 1.0 and was < 1.0:
		press = 0.0
	press += delta
	arm = move_toward(arm, 1.0 if on and not m.hat else 0.0, delta / (UP if on else DOWN))
	since = since + delta if arm > 0.0 else 0.0
	# (his elbows turned the way his arms bend)
	var hinged: Dictionary = m.man.hinged
	m.man.hinged = {"l": true, "r": true}
	if u > 0.0:
		_ear(TrooperRig.ease(u))
	if arm > 0.0:
		_talk(TrooperRig.ease(arm), delta)
	if t < TAP_ALL:
		t += delta
		_tap()
	m.man.hinged = hinged
	if _kit != null:
		var lit := maxf(arm, TrooperRig.ease(t, 0.1, 0.45) * (1.0 - TrooperRig.ease(t, TAP_AT, TAP_AT + 0.14)) if t < TAP_ALL else 0.0)
		_kit.wrist.visible = lit > 0.01
		_kit.state(lit, _push(), clock)
		if _kit.wrist.visible:
			_kit.light.global_transform = _kit.place(CineLaat.Kit.LIGHT_AT, 0.0007)
			_kit.button.global_transform = _kit.place(CineLaat.Kit.BUTTON_AT, 0.0007)
			_kit.wrist_lamp.global_position = _kit.place(CineLaat.Kit.LIGHT_AT, 0.035).origin


func _push() -> float:
	return TrooperRig.ease(t, TAP_AT - 0.12, TAP_AT) * (1.0 - TrooperRig.ease(t, TAP_AT + 0.1, TAP_AT + 0.3)) if t < TAP_ALL else 0.0


## A direction his head has, the world's way.
func _head(v: Vector3) -> Vector3:
	var sk := m.man.skeleton()
	var i: int = m.man._bone.head
	var turn := sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	var b := sk.global_transform.basis.orthonormalized()
	return b * (turn * (b.inverse() * (m.rig.global_transform.basis.orthonormalized() * v)))


func _ear(w: float) -> void:
	var rig := m.man
	var b := rig.global_transform.basis.orthonormalized()
	var k := rig.size()
	var low := rig.palm_point("l")
	var keep := rig._arm_as_is("l")
	var in_ := TrooperRig.ease(press, 0.0, 0.08) * (1.0 - TrooperRig.ease(press, 0.1, 0.2))
	var at := rig.bone_pos("head") + _head(EAR) * k + _head(Vector3.RIGHT) * (TrooperRig.FINGER_R - 0.005 * in_)
	var along := _head(ALONG).normalized()
	# (his fingertip is what has to be on it: laid there, measured, put right)
	var to := at - along * 0.105
	for i in 4:
		rig._reach("l", to, along, ELBOW, 0.0, b * PALM)
		_two()
		to += at - rig.finger_tip("l")
	if w < 0.999:
		var there := to
		var by := rig.global_transform * BY
		to = low.lerp(by, w).lerp(by.lerp(there, w), w)
		var hangs := (b * Vector3(0.0, -1.0, 0.15)).normalized()
		var lies := hangs.slerp((b * Vector3(-0.2, 0.2, 0.95)).normalized(), minf(w * 2.0, 1.0)).slerp(along, smoothstep(0.45, 1.0, w))
		rig._reach("l", to, lies, BACK.lerp(ELBOW, smoothstep(0.1, 0.9, w)), 0.0, b * Vector3(-0.9, 0.0, -0.1).lerp(PALM, w))
		var ease_ := smoothstep(0.0, 0.3, w)
		var sk := rig.skeleton()
		for i in keep:
			_part_way("ear", i, keep[i], ease_)


## A joint `w` of the way from how it was to how it is now. There are two ways
## round from one to the other: it sets out on the short one and stays on it,
## and only picks again when it's all the way there.
func _part_way(what: String, i: int, from: Quaternion, w: float) -> void:
	var sk := m.man.skeleton()
	var to := sk.get_bone_pose_rotation(i)
	var k := what + str(i)
	var last: Array = _was.get(k, [])
	if last.is_empty() or clock - float(last[2]) > 0.12 or w > 0.995:
		if from.dot(to) < 0.0:
			to = -to
	else:
		if from.dot(last[0]) < 0.0:
			from = -from
		if to.dot(last[1]) < 0.0:
			to = -to
	_was[k] = [from, to, clock]
	sk.set_bone_pose_rotation(i, from.slerpni(to, w).normalized())


## The first two fingers of his left hand out, the others in his palm.
func _two() -> void:
	var rig := m.man
	rig._grip("l", 0.95, 1.0)
	var sk := rig.skeleton()
	for key in ["l_mid1", "l_mid2", "l_mid3"]:
		if rig._fingers.has(key):
			var i: int = rig._fingers[key]
			if rig._fist_open.l.has(i):
				sk.set_bone_pose_rotation(i, (rig._fist_open.l[i] as Quaternion).slerp(rig._fist_shut.l[i], 0.08))


## His right forearm to where `how` has it, w of the way there, the set on it
## turned the way it says.
func _wrist(how: Array, w: float) -> void:
	var rig := m.man
	var b := rig.global_transform.basis.orthonormalized()
	var keep := rig._arm_as_is("r")
	var out := func(v: Vector3) -> Vector3: return Vector3(-v.x, v.y, v.z)
	var a := rig.bone_pos("r_upper")
	var e := rig.bone_pos("r_fore")
	var h := rig.bone_pos("r_hand")
	var up: Vector3 = b * (out.call(how[0]) as Vector3).normalized()
	var fore: Vector3 = b * (out.call(how[1]) as Vector3).normalized()
	rig._reach("r", a + up * a.distance_to(e) + fore * e.distance_to(h), fore, out.call(how[0]), 0.0)
	_roll(b * (out.call(how[2]) as Vector3))
	rig._grip("r", 0.45)
	if w < 0.999:
		for j in keep:
			_part_way("wrist", j, keep[j], w)


## The set up before his mouth, w of the way there: his forearm across his
## chest, his hand loose, his elbow by his ribs, and his head bent to it a
## little, more while he looks at it than when he looks up in between.
func _talk(w: float, delta: float) -> void:
	var rig := m.man
	var sk := rig.skeleton()
	var b := rig.global_transform.basis.orthonormalized()
	var keep := rig._arm_as_is("r")
	rig._reach("r", rig.bone_pos("head") + b * MOUTH * rig.size(), Vector3.UP, RIBS, 1.0)
	_roll(b * TO_HIM)
	for i in LOOSE_HAND.size():
		rig.curl_finger("r", i, LOOSE_HAND[i])
	if w < 0.999:
		for j in keep:
			_part_way("wrist", j, keep[j], w)
	_bends = lerpf(_bends, 1.0 if _down() else 0.45, 1.0 - exp(-4.0 * delta))
	var to_sk := sk.global_transform.basis.orthonormalized().inverse() * b
	BodyLayer._turn(sk, rig._bone.head, Quaternion((to_sk * Vector3.BACK).normalized(), TILT.y * w) * Quaternion((to_sk * Vector3.RIGHT).normalized(), TILT.x * _bends * w))


## Is he looking at the set just now? As he starts, and now and then after that.
func _down() -> bool:
	return since < 1.3 or fposmod(since - 1.3 + float(absi(hash(m.id)) % 10) * 0.1, 5.6) > 4.2


## His right forearm rolled about itself until the set on it faces that way (the world's).
func _roll(faces: Vector3) -> void:
	var rig := m.man
	var sk := rig.skeleton()
	var i: int = rig._bone.r_fore
	var g := sk.get_bone_global_pose(i)
	var axis := (sk.get_bone_global_pose(rig._bone.r_hand).origin - g.origin).normalized()
	var has := -g.basis.orthonormalized().z
	var want := sk.global_transform.basis.orthonormalized().inverse() * faces
	has -= axis * has.dot(axis)
	want -= axis * want.dot(axis)
	var rolled := Basis(axis, has.normalized().signed_angle_to(want.normalized(), axis)) * g.basis
	sk.set_bone_pose_rotation(i, (sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.inverse() * rolled).get_rotation_quaternion())


func _tap() -> void:
	var rig := m.man
	var sk := rig.skeleton()
	# (his other hand goes to where the set is going to be, not after it: from
	# his mouth the set passes right before his shoulder, and an elbow has to
	# fold flat to reach that)
	var mine := rig._arm_as_is("r")
	_wrist(TAP, 1.0)
	var pad := _kit.place(CineLaat.Kit.BUTTON_AT)
	var tip := _kit.button_point(0.03 * (1.0 - _push()))
	for i in mine:
		sk.set_bone_pose_rotation(i, mine[i])
	_wrist(TAP, TrooperRig.ease(t, 0.0, 0.5) * (1.0 - TrooperRig.ease(t, 1.5, TAP_ALL)))
	var over := TrooperRig.ease(t, 0.14, TAP_AT - 0.12)
	var away := TrooperRig.ease(t, TAP_AT + 0.2, TAP_ALL - 0.15)
	var w := over * (1.0 - away)
	if w <= 0.001:
		return
	var out := TrooperRig.ease(t, 0.25, TAP_AT - 0.2) * (1.0 - TrooperRig.ease(t, TAP_AT + 0.3, 1.7))
	var slide := (-pad.basis.x * 0.85 - pad.basis.z * 0.5).normalized()
	var finger := (slide * cos(CineLaat.TAP_SLANT) - pad.basis.y * sin(CineLaat.TAP_SLANT)).normalized()
	var keep := rig._arm_as_is("l")
	var to := tip - finger * 0.105
	# (his hand goes on along his forearm for the most part: his wrist stays nearly straight)
	for i in 6:
		rig._reach("l", to, finger, BENT, 0.6, -pad.basis.y)
		rig._grip("l", lerpf(0.4, 0.95, out), out)
		to += tip - rig.finger_tip("l")
	for i in keep:
		_part_way("tap", i, keep[i], w)


## Where his eyes go while he does it.
func look_at() -> Variant:
	if t < TAP_AT + 0.45 and m.man != null:
		return m.man.bone_pos("r_hand")
	if arm > 0.25 and talks and _down() and m.man != null:
		return m.man.bone_pos("r_hand")
	return null
