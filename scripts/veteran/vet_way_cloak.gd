class_name VetWayCloak
extends RefCounted
## The cloaks they go to town in: the 83rd's ponchos, over a trooper's armour,
## with his rifle on his back under the cloth.
##
##   var r := VetWayCloak.man(place, "first", "door")     one of the chapter's men in his cloak, on a mark (into place.men)
##   VetWayCloak.look("first")                            only the words for his look
##
## A poncho goes on when the rig is made ("poncho=1" in its look, and nothing
## under it that sticks out: pauldrons, a kama, holsters). It can't be put on
## later. The cloth itself is PonchoCloth's.

## How he looks with it on: his own paint, his helmet, nothing on his back.
static func look(role: String) -> String:
	var l := VetMen.look(role)
	if not l.begins_with("clone_unassigned:"):
		return l
	var b: Dictionary = Bodygroups.decode(l.trim_prefix("clone_unassigned:"))
	b.helmet = true
	b.back = "none"
	b.poncho = true
	b = Bodygroups.comms_rule(b)
	return "clone_unassigned:" + Bodygroups.encode(b)


## One of them, standing on that mark. opts: flour (0.42) · gun (true: under the cloth).
static func man(place: LivePlace, role: String, on := "", opts := {}) -> TrooperRig:
	var armed: bool = opts.get("gun", true)
	var r := TrooperRig.create(VetMen.TALL, Color.WHITE, look(role), armed)
	r.anim_set = "hub"
	r.anim = "gest/idle_neutral"
	place.add_child(r)
	if place.marks.has(on):
		r.transform = place.marks[on]
	place.men[role] = r
	if armed:
		r.slung = 1.0
		_under(r)
	return r


## His rifle lies along his back, muzzle down, between the plates and the cloth:
## what you see of it is what sticks out under the hem.
static func _under(r: TrooperRig) -> void:
	var lies := func(_dt: float) -> void:
		if r.slung < 0.6 or r.skeleton() == null:
			r.gun_rest = null
			return
		var inv := r.global_transform.affine_inverse()
		var k := r.size()
		var top := inv * r.bone_pos("chest")
		var low := inv * r.bone_pos("pelvis")
		var down := (low - top).normalized()
		var chest := r._chest_turn(inv * r.skeleton().global_transform)
		var back := chest * Vector3.FORWARD
		back = (back - down * back.dot(down)).normalized()
		var b := Basis.looking_at(down, -back)
		var side := down.cross(back)
		r.gun_rest = Transform3D(b, top + back * 0.055 * k - side * 0.055 * k + down * 0.10 * k - b * r._grip_at)
	VetPortAfter.on(r, lies)
