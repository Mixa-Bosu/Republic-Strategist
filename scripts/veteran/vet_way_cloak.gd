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
	_arms_down(r)
	# (the cloth is on him once he is in the scene)
	if r.is_node_ready():
		_lay(r)
	else:
		r.ready.connect(_lay.bind(r), CONNECT_ONE_SHOT)
	return r

const PLATES := 0.032

## How his cloth lies.
static func _lay(r: TrooperRig) -> void:
	for c in r.find_children("*", "", true, false):
		if c is PonchoCloth:
			# with his arms down beside him the plates on his shoulders tip up: the cloth
			# lies a little further off them than it does on a man with a rifle in his hands
			for j in [0, 3]:
				(c as PonchoCloth)._rod_wide[j * 2] += PLATES * (c as PonchoCloth)._k
			# (no white plates shining through it like lamps)
			(c as PonchoCloth)._mat.set_shader_parameter("holes", false)
			# (those plates tip on the haunches and in a run: it is lifted off them up to the neck)
			(c as PonchoCloth)._mat.set_shader_parameter("lifts", 1.0)
			(c as PonchoCloth)._mat.set_shader_parameter("slack", 0.010)


## The front of it hangs between his arms, so an arm he brings before his chest
## (folded, or a hand he talks with) comes out through the cloth, and the sheet
## gapes under it. In this thing you keep your arms down: whatever his clip wants
## before him, that hand stays beside his hip, just out at the edge of the cloth.
static func _arms_down(r: TrooperRig) -> void:
	var held := {"l": -1.0, "r": -1.0}          # (below 0: he has only just been put there)
	var down := func(dt: float) -> void:
		if r.skeleton() == null:
			return
		var g := r.global_transform
		var inv := g.affine_inverse()
		var b := g.basis.orthonormalized()
		var k := r.size()
		var chest := r._chest_turn(inv * r.skeleton().global_transform)
		var hip := inv * r.bone_pos("pelvis")
		var top := inv * r.bone_pos("chest")
		for s: String in ["l", "r"]:
			var out := 1.0 if s == "l" else -1.0
			var palm := chest.inverse() * (inv * r.palm_point(s) - top) / k
			# (how far it is up before him, and in towards his middle)
			var up := smoothstep(-0.42, -0.26, palm.y)
			var before := smoothstep(0.10, 0.22, palm.z) * smoothstep(0.34, 0.24, palm.x * out)
			var want := maxf(up, before)
			# (a clip just put on him is laid out once before its time: that one doesn't count)
			held[s] = want if float(held[s]) < 0.0 else move_toward(float(held[s]), want, dt / 0.35)
			var w := TrooperRig.ease(float(held[s]))
			if w <= 0.001:
				continue
			var at := Vector3(hip.x + out * 0.285 * k, hip.y - 0.045 * k, hip.z + 0.015 * k)
			r.lay_hand(s, g * at, b * Vector3(-out * 0.10, -0.97, 0.16).normalized(), b * Vector3(-out * 0.95, -0.12, -0.10).normalized(), Vector3(out * 0.55, -0.2, -0.75), 0.42, -1.0, w)
	VetPortAfter.on(r, down)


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
