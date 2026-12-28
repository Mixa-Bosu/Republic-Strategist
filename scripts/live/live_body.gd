class_name LiveBody
extends RefCounted
## Your own body, for your own eyes (Casper, Dec 25: "Id also like to be able to
## see my own legs in person"): look down and there are your chest, your belt,
## your legs and your boots, and they walk as you walk.
##
## It is the figure everybody else would see (LiveLooks.you), stood under the
## camera with its head taken off, a hand's breadth behind your eyes.
## It walks in the clips the crew walks in, as fast as you go; backwards the
## clip runs backwards, sideways the hips turn that way.
##
##   var b := LiveBody.new(rig, crew)     a TrooperRig of you and its CrewBody
##   b.show(true)                         in your own eyes from now on
##   b.walks(delta, walk)                 every frame on your feet (HubWalk)
##   b.sits(eye)                          every frame in a seat: his eyes are there
##   b.show(false)                        and a whole man again

const BEHIND := 0.15          # metres your neck is behind your eyes, looking straight ahead ...
const BENDS := 0.05           # ... and that much more, looking at your boots
const GAIT := "easy"

var rig: TrooperRig
var crew: CrewBody
var on := false
var clip := ""
var _off: Headless
var _cloak: Array = []
var _pieces := -1
var _shade: MeshInstance3D
var _turn := 0.0              # radians the hips are turned from where you look


func _init(r: TrooperRig, b: CrewBody = null) -> void:
	rig = r
	crew = b if b != null else CrewBody.on_rig(r)
	for c in rig.skeleton().get_children():
		if c is Headless:
			_off = c
	if _off == null:
		_off = Headless.new()
		_off.name = "Headless"
		rig.skeleton().add_child(_off)
	_off.active = false
	# (your shadow keeps its head)
	_shade = MeshInstance3D.new()
	_shade.name = "HeadShade"
	var ball := SphereMesh.new()
	ball.radius = 0.135
	ball.height = 0.33
	ball.radial_segments = 12
	ball.rings = 6
	_shade.mesh = ball
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shade.visible = false
	rig.add_child(_shade)


func show(yes: bool) -> void:
	if on == yes:
		return
	on = yes
	_off.active = yes
	_shade.visible = yes
	rig.visible = yes
	clip = ""
	tidy()
	if not yes:
		rig.skeleton().set_bone_pose_scale(rig._bone.head, Vector3.ONE)
		rig.clip_speed(1.0)


## The cloak hangs over all you'd see of yourself. (Again whenever he has been
## dressed anew: lying down his helmet comes off.)
func tidy() -> void:
	if rig.get_child_count() != _pieces or _cloak.any(func(m: Variant) -> bool: return not is_instance_valid(m)):
		_pieces = rig.get_child_count()
		_cloak = rig.find_children("poncho*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in _cloak:
		m.visible = not on


## On your feet: they go where you go.
func walks(delta: float, you: HubWalk) -> void:
	if not on:
		return
	var flat := Vector2(you.vel.x, you.vel.z)
	var speed := flat.length()
	var ahead := Vector2(-sin(you.yaw), -cos(you.yaw))
	var way := speed if speed > 0.02 else 0.0
	var side := 0.0
	if speed > 0.15:
		var f := flat.normalized().dot(ahead)
		var r := flat.normalized().dot(Vector2(cos(you.yaw), -sin(you.yaw)))
		if f < -0.25:
			way = -speed
			side = r
		else:
			side = -r
		side = clampf(side, -1.0, 1.0) * 0.95
	_turn = lerp_angle(_turn, side, 1.0 - exp(-7.0 * delta))
	_go(way, you.fast > 1.25)
	var yaw := you.yaw + PI
	var back := BEHIND + BENDS * smoothstep(0.2, 1.1, -you.pitch)
	rig.rotation = Vector3(0, yaw + _turn, 0)
	rig.position = you.pos - Vector3(sin(yaw), 0, cos(yaw)) * back
	var at := rig.bone_at("head")
	if at != Vector3.INF:
		_shade.global_position = at + Vector3(0, 0.13, 0)


func _go(speed: float, runs: bool) -> void:
	var g: Array = CrewLife.GAITS[GAIT]
	var going := absf(speed) > (0.12 if clip.begins_with("walk/") else 0.25)
	var want := "walk/" + GAIT if going else "unarmed_idle"
	if want != clip:
		clip = want
		rig.play_anim(want, 0.3, 0.0 if going else -1.0)
		if not going:
			rig.clip_speed(1.0)
	var c := crew if is_instance_valid(crew) else null       # (his helper is made anew when he changes his kit)
	if c != null:
		c.walking = going
		c.in_step = going
	if going:
		var k := absf(speed) / float(g[0])
		var stride := clampf(sqrt(k), 0.4, 1.25)
		if c != null:
			c.stride = stride
		rig.clip_speed(clampf(k / stride, 0.5, 2.2) * signf(speed))


## In a seat: whatever he's doing there, his eyes are where yours are.
func sits(eye: Transform3D) -> void:
	if not on:
		return
	var at := rig.bone_at("head")
	if at == Vector3.INF:
		return
	var f := -eye.basis.z
	var flat := Vector3(f.x, 0, f.z).normalized()
	var want := eye.origin - Vector3(0, 0.10, 0) - flat * BEHIND
	var to := rig.get_parent_node_3d()
	var off := (to.global_transform * want if to != null else want) - at
	if off.length() > 0.004:
		rig.global_position += off


## Takes his head off, as the last thing that happens to him.
class Headless extends SkeletonModifier3D:
	func _process_modification() -> void:
		var sk := get_skeleton()
		var r := sk.get_parent()
		while r != null and not r is TrooperRig:
			r = r.get_parent()
		if r != null and (r as TrooperRig)._bone.has("head"):
			sk.set_bone_pose_scale((r as TrooperRig)._bone.head, Vector3.ONE * 0.001)
