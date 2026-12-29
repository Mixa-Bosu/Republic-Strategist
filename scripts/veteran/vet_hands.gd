class_name VetHands
extends RangeHands
## Your own hands with the pistol in them, for the scenes in Odom's flat. They
## hang on the camera of the scene; `follow` moves them, once a frame, after the
## camera. A pistol thrown to you: `reach`, and `caught` once it is there.

const GUN := "dc17"
## Where the two hands meet it in the air, from the eyes: its grip, and how it
## lies then (degrees, as RangeHands.GUNS).
const CATCH_AT := Vector3(0.075, -0.105, -0.44)
const CATCH_TURN := Vector3(30.0, 22.0, 24.0)
const OPEN := 0.30               ## how far his fingers are closed before he has it
const CLOSES := 0.09             # seconds

var _reaches_for := false
var _shut := 1.0                 # his right hand: 0 open, 1 round the grip
var _was := Vector3.INF          # how the camera was turned the frame before


static func on(cam: Node3D) -> VetHands:
	var h := VetHands.new()
	h.name = "Hands"
	cam.add_child(h)
	h._arms()
	# (it would keep his boots where they stand and drag his arms back as the camera walks on)
	h._rig.body.active = false
	h._lamps()
	if h.has_method("_light_up"):      # (a flash at the muzzle: RangeHands counts on its nodes)
		h.call("_light_up")
	h._gun(GUN)
	h.clear()
	return h


## Warm from the flat's lamps on one side, grey day on the other.
func _lamps() -> void:
	for e in [[Vector3(-0.9, 1.3, -1.0), Color("ffdcb4"), 1.5, 4.0, 0.45], [Vector3(1.2, 0.8, 0.4), Color("b4c2d2"), 0.8, 3.0, 0.2]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.light_specular = e[4]
		l.light_cull_mask = 1 << (LAYER - 1)
		l.layers = 1 << (LAYER - 1)
		add_child(l)


## In his hands and up already.
func have() -> void:
	show_gun(GUN)
	_up = 1.0
	_at.x = GUNS[GUN].at
	_turn.x = GUNS[GUN].turn
	_was = Vector3.INF


## Up they come, empty.
func reach() -> void:
	show_gun(GUN)
	_reaches_for = true
	_shut = 0.0
	_on = 0.0
	_hand.x = CATCH_AT + Vector3(-0.17, -0.20, 0.10)
	_hand.v = Vector3.ZERO
	_hand_q = _lying(Vector3(0.35, 0.45, -0.82), Vector3(0.80, 0.45, 0.35))
	(_guns[GUN].node as Node3D).visible = false
	_was = Vector3.INF


## Where the pistol has to come to, in the world.
func wants() -> Transform3D:
	return global_transform * _gun_x


func caught() -> void:
	_reaches_for = false
	(_guns[GUN].node as Node3D).visible = true
	_at.v += Vector3(0.02, -0.55, 0.45)
	_kick.v += Vector3(0.0, -70.0, 55.0)


## `off`: what a step or a jolt does to them, metres before the eyes.
func follow(dt: float, off := Vector3.ZERO) -> void:
	position = off
	var is_ := global_basis.get_euler()
	if _was != Vector3.INF and dt > 0.0:
		var now := Vector2(angle_difference(_was.y, is_.y), angle_difference(_was.x, is_.x)) / dt
		turn = turn.lerp(now, 1.0 - exp(-18.0 * dt))
	_was = is_
	tick(dt)


func _loads(delta: float) -> Array:
	if not _reaches_for:
		_shut = minf(1.0, _shut + delta / CLOSES)
		return super(delta)
	var g: Dictionary = GUNS[key]
	_reaches(CATCH_AT + Vector3(-0.075, -0.075, 0.05), _hand_q, delta)
	return [CATCH_AT - (g.at as Vector3), CATCH_TURN - (g.turn as Vector3)]


func _pose() -> void:
	super()
	if _shut >= 1.0 or not visible or key == "":
		return
	# (the same hold, not closed yet)
	var r: Dictionary = GUNS[key].r
	var x := global_transform * _gun_x
	var b := x.basis.orthonormalized()
	var elbow := _rig.global_basis.orthonormalized().inverse() * global_basis * (r.elbow as Vector3)
	_rig.lay_hand("r", x * grip_of(key) + b * Vector3(0, 0, 0.012), b * (r.fingers as Vector3), b * (r.palm as Vector3), elbow, lerpf(OPEN, r.curl, smoothstep(0.0, 1.0, _shut)))
