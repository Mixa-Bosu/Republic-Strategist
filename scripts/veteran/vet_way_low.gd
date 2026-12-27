class_name VetWayLow
extends LiveBody
## Your own body when you go down low (C, `[sneak on]`): it goes down with you,
## on its heels where you stop and bent over where you walk, and not upright
## through your view.
##
##   VetWayLow.of(stage)      from here on yours does that (once is enough)

const REST := "melee/haunches"
const COVERS := 2.13

var low := false
var _nod := 0.0               # how far his head is ahead of his heels
var _yaw := INF


static func of(stage: LiveStage) -> void:
	var b := stage.own
	if b == null or b is VetWayLow or not is_instance_valid(b.rig):
		return
	VetWayMan.learn(b.rig)
	var n := VetWayLow.new(b.rig, b.crew if is_instance_valid(b.crew) else null)
	n.on = b.on
	n._off.active = b.on
	n._turn = b._turn
	stage.own = n


func walks(delta: float, you: HubWalk) -> void:
	var was := low
	low = you.tall < HubWalk.EYE - (0.14 if low else 0.22)
	if not low or not on:
		if was:
			clip = ""
		_nod = 0.0
		super(delta, you)
		return
	var speed := Vector2(you.vel.x, you.vel.z).length()
	var ahead := Vector2(-sin(you.yaw), -cos(you.yaw))
	var back := speed > 0.15 and Vector2(you.vel.x, you.vel.z).normalized().dot(ahead) < -0.25
	var going := speed > (0.12 if rig.anim == "walk/low" else 0.25)
	var want := "walk/low" if going else REST
	if rig.anim != want:
		rig.play_anim(want, 0.35 if was else 0.28, 0.0 if going else -1.0)
	clip = "low"
	var c := crew if is_instance_valid(crew) else null
	if c != null:
		c.walking = going
		c.in_step = going
	if going:
		var v := speed / COVERS
		var stride := clampf(0.42 + 0.42 * v, 0.45, 0.85)
		if c != null:
			c.stride = stride
		rig.clip_speed(clampf(v / stride, 0.35, 1.7) * (-1.0 if back else 1.0))
	else:
		rig.clip_speed(1.0)
	# (down on his heels he turns when you've looked round far enough, not with every glance)
	var yaw := you.yaw + PI
	if _yaw == INF or going:
		_yaw = yaw
	var off := angle_difference(_yaw, yaw)
	if absf(off) > 0.6:
		_yaw = yaw - signf(off) * 0.6
	_turn = lerp_angle(_turn, 0.0, 1.0 - exp(-7.0 * delta))
	var face := lerp_angle(rig.rotation.y, _yaw, 1.0 - exp(-12.0 * delta))
	rig.rotation = Vector3(0, face, 0)
	# his neck stays a hand's breadth behind your eyes, however far he bends
	var at := rig.bone_at("head")
	if at != Vector3.INF:
		var n := (rig.global_transform.affine_inverse() * at).z * rig.global_basis.get_scale().z
		_nod = lerpf(_nod, n, 1.0 - exp(-14.0 * delta)) if _nod != 0.0 else n
	rig.position = you.pos - Vector3(sin(yaw), 0, cos(yaw)) * (BEHIND + BENDS * smoothstep(0.2, 1.1, -you.pitch)) - Vector3(sin(face), 0, cos(face)) * _nod
