class_name RidgeHoleMan
extends RefCounted
## One of the six, in his listening hole: he stands on its floor with his chest
## at the lip, looks out into the fog or at whoever comes, holds his mug out for
## soup and drinks it.

const STEPS := 4.4               ## how quickly he gets to another place on the floor (a spring's pull)
const JOLT := 0.20               ## seconds till a knock has him over as far as he goes
const SPILT := 1.95              ## radians his mug is turned over then, to his left
const FOREARM := Vector3(0.30, 0.12, 0.95)     ## what it turns about with his fist round it: the way his forearm comes
const SOUP := [0.014, 0.076]     ## metres over its foot the soup stands: none of it, and a mug full

var id := ""
var rig: TrooperRig
var body: CrewBody
var hands := CrewHands.new()
var home := Transform3D.IDENTITY
var gaze: Variant = null         ## Vector3, a man (his head) or null: out into the fog
var stares: Node3D               ## ... but he has only eyes for this
var elbow_out := false           ## his other hand is at the mug too, the elbow stuck out
var mug: Node3D
var mug_to := "none"             ## "none", "chest", "out" (held out to be filled), "lips", "spilt" (knocked over)
var full := 0.0                  ## how much soup there is in it, 0 to 1
var out_at := Vector3.ZERO       ## where he holds it out to (world)
var faces := 0.0                 ## which way he stands (radians)
var idle := "gest/idle_neutral"
var _yaw := 0.0
var _yaw_v := 0.0
var _t := randf() * 20.0
var _soup: Node3D
var _held := ""                  # what mug_to was a frame ago
var _rolled := 0.0               # radians his mug is turned over, and how much it was as he began to turn it
var _rolled_from := 0.0
var _warms := INF                ## when his other hand goes to the mug as well
var _both := 0.0                 # 1: both are round it
var leans := 0.0                 ## degrees he's bent towards whoever he looks at
var stands := Vector3.ZERO       ## his place on the floor: he steps over to it
var _v := Vector3.ZERO
var _jolt := 9.0                 # seconds since he was knocked against
var _tells := 0.0                # till when his left hand goes along with what he says
var _shifts := randf_range(2.0, 7.0)    # seconds till he takes his weight onto his other leg


func _init(place: LiveSet, who: String, at: Vector3, yaw: float, opts := {}) -> void:
	id = who
	var o := {"helmet": false, "set": "hub", "mud": 0.75}
	o.merge(opts, true)
	rig = RidgeMen.make(place, who, o)
	rig.position = at
	stands = at
	home = Transform3D(Basis(Vector3.UP, yaw), at)
	faces = yaw
	_yaw = yaw
	rig.rotation.y = yaw
	idle = String(opts.get("idle", idle))
	rig.play_anim(idle, 0.0, randf() * 2.0)
	body = CrewBody.on_rig(rig)
	body.upright = true
	body.loose = true
	body.after = _posed
	rig.set_meta("man", self)


func gets_mug() -> void:
	mug = MessHall.mug()
	rig.get_parent().add_child(mug)
	_soup = mug.get_child(1)
	full = 0.0
	mug_to = "chest"
	_warms = _t + 1.0


func speaks(secs: float) -> void:
	if mug_to == "none":
		body.has_word(secs)
	elif randf() < 0.6:
		body.nod()


## His left hand comes off the mug and goes along with what he says.
func tells(secs: float) -> void:
	_tells = _t + secs


## The man on his right has knocked against him and the mug in his hand: it
## pushes him over a little (`to`: metres a second), and the soup's gone.
func jolted(to: Vector3) -> void:
	_v += to
	_yaw_v += 0.9
	_jolt = 0.0
	mug_to = "spilt"
	full = 0.0
	stares = mug


## How far over he is from that, 0 to 1.
func _pushed() -> float:
	return _jolt / JOLT * exp(1.0 - _jolt / JOLT)


func tick(dt: float) -> void:
	_t += dt
	_shifts -= dt
	if _shifts <= 0.0:
		_shifts = randf_range(4.5, 10.0)
		if absf(_yaw_v) < 0.3 and _v.length() < 0.05:
			body.shift()
	body.bow = move_toward(body.bow, leans, dt * 16.0)
	_jolt += dt
	var j := _pushed()
	body.dip = 0.10 * j
	body.swing = 0.08 * j
	_v += ((stands - rig.position) * STEPS * STEPS - _v * 2.0 * STEPS) * dt
	_v = Vector3(_v.x, 0, _v.z).limit_length(0.75)
	rig.position += _v * dt
	var off := angle_difference(_yaw, faces)
	_yaw_v += (off * 20.0 - _yaw_v * 8.5) * dt
	_yaw_v = clampf(_yaw_v, -2.4, 2.4)
	_yaw += _yaw_v * dt
	rig.rotation.y = _yaw
	if stares != null:
		body.gaze = stares.global_position
	elif gaze is Vector3:
		body.gaze = gaze
	elif gaze is TrooperRig:
		body.gaze = (gaze as TrooperRig).bone_pos("head")
	else:
		body.gaze = rig.global_position + Vector3(9.0, 1.5 + 0.2 * sin(_t * 0.31), 3.5 * sin(_t * 0.17))


## The mug in his right hand.
func _posed(dt: float) -> void:
	if mug == null:
		hands.apply(rig, dt)
		return
	var me := rig.global_transform
	var inv := me.affine_inverse()
	var chest := inv * body.back
	var at := chest * Vector3(-0.135, 1.215, 0.285)
	var f := Vector3(0.62, 0.10, 0.75)
	var p := Vector3(0.78, 0.0, -0.62)
	var secs := 0.7
	match mug_to:
		"none":
			hands.free_up(["r"])
			hands.apply(rig, dt)
			return
		"out":
			at = inv * out_at
			f = Vector3(0.30, 0.05, 0.95)
			p = Vector3(0.94, 0.0, -0.30)
		"lips":
			var h := inv * body.head
			at = h * Vector3(-0.055, 1.515, 0.200)
			f = h.basis * Vector3(0.62, 0.42, 0.66)
			p = h.basis * Vector3(0.76, 0.05, -0.62)
			secs = 0.8
		"spilt":
			# (out in front of him, his fist turned over with it)
			at = chest * Vector3(-0.030, 1.365, 0.370)
			var over := Basis(FOREARM.normalized(), -SPILT)
			f = over * f
			p = over * p
			secs = 0.24
	if elbow_out and mug_to != "lips":
		hands.on("l", "elbow", [chest * Vector3(0.105, 1.225, 0.235), (chest.basis * Vector3(-0.82, 0.02, 0.57)).normalized(), (chest.basis * Vector3(-0.50, -0.25, -0.83)).normalized(), 0.5], 0.3)
		_warms = _t + 0.6
	elif mug_to in ["chest", "spilt"] and _t < _tells:
		var w := 0.6 * sin(_t * 5.1) + 0.4 * sin(_t * 8.3 + 1.0)
		hands.on("l", "tells", [chest * (Vector3(0.200, 1.215, 0.330) + Vector3(0.022 * sin(_t * 3.3), 0.020 * w, 0.012 * sin(_t * 4.1))), (chest.basis * Vector3(-0.12, 0.10 + 0.10 * w, 0.98)).normalized(), (chest.basis * Vector3(-0.45, 0.85, 0.0)).normalized(), 0.22], 0.55)
		_warms = _t + 0.25
	elif mug_to == "chest" and _t > _warms:
		# (both hands round it: it's the only warm thing out here)
		hands.on("l", "chest", [chest * Vector3(0.018, 1.196, 0.302), Vector3(-0.72, 0.12, 0.68).normalized(), Vector3(-0.68, 0.0, -0.73).normalized(), 0.5], 0.8)
	else:
		hands.free_up(["l"])
		if mug_to != "chest":
			_warms = _t + 1.0
	_both = move_toward(_both, 1.0 if hands.holds("l") == "chest" else 0.0, dt / 0.6)
	at += chest.basis * Vector3(0.045, 0, 0) * smoothstep(0.0, 1.0, _both)
	var j := _pushed()
	at += chest.basis * Vector3(0.03, 0.05, 0.06) * j
	hands.on("r", mug_to, [at, f.normalized(), p.normalized(), 0.55], secs)
	hands.apply(rig, dt, {"out": Vector3(0.7, -0.9, -0.3), "chest": Vector3(0.75, -0.85, -0.3), "lips": Vector3(0.8, -0.75, -0.1), "tells": Vector3(0.45, -0.95, -0.25), "spilt": Vector3(0.9, -0.40, -0.25), "elbow": Vector3(1.0, 0.10, -0.10)})
	# (it's in his fist: upright, but for when he drinks, or somebody has knocked it over)
	var palm := rig.palm_point("r")
	var hand: CrewHands.Hand = hands._hands["r"]
	if _held != mug_to:
		_held = mug_to
		_rolled_from = _rolled
	_rolled = lerpf(_rolled_from, SPILT if mug_to == "spilt" else 0.0, TrooperRig.ease(hand.k))
	var roll := Basis((me.basis.orthonormalized() * FOREARM).normalized(), -_rolled)
	var way := (me.basis.orthonormalized() * (hand.now[2] as Vector3)).normalized() if not hand.now.is_empty() else -me.basis.x
	var flat := roll * ((roll.inverse() * way) * Vector3(1, 0, 1)).normalized()
	var tip := 0.0
	if mug_to == "lips":
		tip = 0.65 * smoothstep(0.7, 1.0, hand.k)
	var b := Basis(Vector3.UP, me.basis.get_euler().y)
	b = roll * Basis(b.x, -tip) * b
	mug.global_transform = Transform3D(b, palm + flat * 0.030 - b.y * 0.045)
	_soup.visible = full > 0.0
	_soup.position.y = lerpf(SOUP[0], SOUP[1], full)
