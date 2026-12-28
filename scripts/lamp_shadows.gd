class_name LampShadows
extends RefCounted
## A lamp too far off to throw a shadow says so itself.
##
## The engine (4.8, Compatibility) draws a thing once for its first lamp with a
## shadow, and everything else that lights it goes along with that one drawing:
## the room's own light, every lamp without a shadow. A lamp further off than
## its shadows go (distance_fade_shadow) still counts as one with a shadow, but
## it may have lost its place among the shadow maps, and then that drawing is
## left out: whoever it reaches goes black, or the colour of one lamp, for as
## long as it lasts. So its shadow is switched off out there, where nobody sees
## it, and on again as you come back.

const GROUP := "lamp_shadows"
const OFF := "too_far"        # (we switched it off, and not the room it's in)
static var _runs := false


static func mind(l: Light3D) -> void:
	l.add_to_group(GROUP)
	if not _runs:
		_runs = true
		RenderingServer.frame_pre_draw.connect(_look)


## The room's own wish: whether this lamp throws a shadow while you're near it.
static func want(l: Light3D, yes: bool) -> void:
	if yes and l.has_meta(OFF):
		return                  # (too far off just now: it comes back by itself)
	l.shadow_enabled = yes
	if l.has_meta(OFF):
		l.remove_meta(OFF)


## Whether it throws a shadow when you're near.
static func throws(l: Light3D) -> bool:
	return l.shadow_enabled or l.has_meta(OFF)


## Just before every picture, so a camera that has jumped counts as well.
static func _look() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var eyes := {}
	for l: Light3D in tree.get_nodes_in_group(GROUP):
		var off := l.has_meta(OFF)
		if not l.shadow_enabled and not off:
			continue
		var vp := l.get_viewport()
		if not eyes.has(vp):
			eyes[vp] = vp.get_camera_3d()
		var cam: Camera3D = eyes[vp]
		if cam == null:
			continue
		var far := l.distance_fade_enabled and cam.global_position.distance_to(l.global_position) > l.distance_fade_shadow + l.distance_fade_length - 0.1
		if far == off and l.shadow_enabled != far:
			continue
		l.shadow_enabled = not far
		if far:
			l.set_meta(OFF, true)
		elif off:
			l.remove_meta(OFF)
