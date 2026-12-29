class_name RidgeHoleMan
extends RefCounted
## One of the six, in his listening hole: he stands on its floor with his chest
## at the lip, looks out into the fog or at whoever comes, holds his mug out for
## soup and drinks it.

var id := ""
var rig: TrooperRig
var body: CrewBody
var hands := CrewHands.new()
var home := Transform3D.IDENTITY
var gaze: Variant = null         ## Vector3, a Node3D (his head) or null: out into the fog
var mug: Node3D
var mug_to := "none"             ## "none", "chest", "out" (held out to be filled), "lips"
var out_at := Vector3.ZERO       ## where he holds it out to (world)
var faces := 0.0                 ## which way he stands (radians)
var idle := "gest/idle_neutral"
var _yaw := 0.0
var _yaw_v := 0.0
var _t := randf() * 20.0
var _own := {}
var _warms := INF                ## when his other hand goes to the mug as well


func _init(place: LiveSet, who: String, at: Vector3, yaw: float, opts := {}) -> void:
	id = who
	var o := {"helmet": false, "set": "hub", "mud": 0.75}
	o.merge(opts, true)
	rig = RidgeMen.make(place, who, o)
	rig.position = at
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
	mug_to = "chest"
	_warms = _t + 1.0


func speaks(secs: float) -> void:
	if mug_to == "none":
		body.has_word(secs)


func clip(called: String, blend := 0.4) -> void:
	rig.play_anim(called, blend, 0.0)
	_own = {"clip": called, "left": rig._player.get_animation(called).length - 0.45}


func tick(dt: float) -> void:
	_t += dt
	if not _own.is_empty():
		_own.left -= dt
		if _own.left <= 0.0:
			_own = {}
			rig.play_anim(idle, 0.5, 0.0)
	var off := angle_difference(_yaw, faces)
	_yaw_v += (off * 20.0 - _yaw_v * 8.5) * dt
	_yaw_v = clampf(_yaw_v, -2.4, 2.4)
	_yaw += _yaw_v * dt
	rig.rotation.y = _yaw
	if gaze is Vector3:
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
	if mug_to == "chest" and _t > _warms:
		# (both hands round it: it's the only warm thing out here)
		at += chest.basis * Vector3(0.045, 0, 0)
		hands.on("l", "chest", [chest * Vector3(0.018, 1.196, 0.302), Vector3(-0.72, 0.12, 0.68).normalized(), Vector3(-0.68, 0.0, -0.73).normalized(), 0.5], 0.8)
	else:
		hands.free_up(["l"])
		if mug_to != "chest":
			_warms = _t + 1.0
	hands.on("r", mug_to, [at, f.normalized(), p.normalized(), 0.55], secs)
	hands.apply(rig, dt, {"out": Vector3(0.7, -0.9, -0.3), "chest": Vector3(0.75, -0.85, -0.3), "lips": Vector3(0.8, -0.75, -0.1)})
	# (it's in his fist: upright, but for when he drinks)
	var palm := rig.palm_point("r")
	var now: Array = (hands._hands["r"] as CrewHands.Hand).now
	var way := (me.basis.orthonormalized() * (now[2] as Vector3)).normalized() if not now.is_empty() else -me.basis.x
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var tip := 0.0
	if mug_to == "lips":
		tip = 0.65 * smoothstep(0.7, 1.0, (hands._hands["r"] as CrewHands.Hand).k)
	var b := Basis(Vector3.UP, me.basis.get_euler().y)
	b = Basis(b.x, -tip) * b
	mug.global_transform = Transform3D(b, palm + flat * 0.030 - b.y * 0.045)
