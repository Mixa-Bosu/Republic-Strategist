class_name ClipMix
extends RefCounted
## One clip out of two (v0.173): he stands, kneels or leans as `lower` has him
## and does with his back, arms and head what `upper` does. A man with his back
## to a wall can look his rifle over there, without turning to the wall for it.

const BACK := ["Spine", "Neck", "Head", "Clavicle", "UpperArm", "Forearm", "Hand", "Finger", "Trapezius", "Ulna", "Pectoral", "Shoulder", "Bicep", "Elbow", "Wrist"]
const HEAD := ["Spine2", "Spine4", "Neck", "Head"]

static var _lib: AnimationLibrary
static var _made := {}


## The name of that clip for this player ("" = he has no such clips).
## `upper` may be a clip he doesn't have (a droid's nod is the cook's).
static func clip(p: AnimationPlayer, lower: String, upper: Variant, parts: Array = BACK) -> String:
	if p == null or not p.has_animation(lower) or upper is String and not p.has_animation(upper):
		return ""
	var a := p.get_animation(lower)
	var b: Animation = p.get_animation(upper) if upper is String else upper
	if b == null:
		return ""
	var key := [a.get_instance_id(), b.get_instance_id(), parts.size()]
	if _lib == null:
		_lib = AnimationLibrary.new()
	if not _made.has(key):
		var name := "%s_on_%s_%d" % [String(upper if upper is String else b.resource_name).get_file(), lower.get_file(), _made.size()]
		_lib.add_animation(name, _mix(a, b, parts))
		_made[key] = name
	if not p.has_animation_library("mix"):
		p.add_animation_library("mix", _lib)
	return "mix/" + String(_made[key])


static func _mix(a: Animation, b: Animation, parts: Array) -> Animation:
	var out := Animation.new()
	out.length = b.length
	out.loop_mode = b.loop_mode
	for i in b.get_track_count():
		if _is_in(b.track_get_path(i), parts):
			b.copy_track(i, out)
	var rounds := ceili(b.length / maxf(a.length, 0.05))
	for i in a.get_track_count():
		var path := a.track_get_path(i)
		if _is_in(path, parts) and b.find_track(path, a.track_get_type(i)) != -1:
			continue
		var t := out.add_track(a.track_get_type(i))
		out.track_set_path(t, path)
		out.track_set_interpolation_type(t, a.track_get_interpolation_type(i))
		for r in rounds:
			for k in a.track_get_key_count(i):
				var at := a.track_get_key_time(i, k) + a.length * r
				if at <= b.length:
					out.track_insert_key(t, at, a.track_get_key_value(i, k))
	return out


static func _is_in(path: NodePath, parts: Array) -> bool:
	var bone := String(path).get_slice(":", 1).trim_prefix("ValveBiped.Bip01_").trim_prefix("L_").trim_prefix("R_")
	for p: String in parts:
		if bone.begins_with(p):
			return true
	return false
