class_name CineHelmet
## A clone puts his helmet on, seen through his own eyes.
##
## It comes up in front of him with its back to us, his hands flat on its sides.
## At the top it tips, its crown away from him, until we look into it, and then
## it comes on over the camera and the picture goes dark. `off` plays the same
## backwards: out of the dark, the helmet goes away from his face and down.
##
## It is his own helmet, in his paint, with whatever he has on it, in his own
## hands: opts.party[0] or opts.who is the trooper (left out: a plain one).
## opts.back: the colour behind it (left out: grey, BACKDROP).
## opts.free: the shot leaves the camera alone (to look at him from outside).
## In a story: `[cine helmet_on]`, `[cine helmet_off]`.

const BACKDROP := Color(0.275, 0.315, 0.375)
const FOV := 58.0
## His eyes from his head bone, in his own frame (x his left, y up, z his
## front), for a man of size 1.
const EYE := Vector3(0.0, 0.085, 0.085)
## The helmet's way: [second, its middle from his eyes (his own frame),
## degrees it is tipped with its crown away from him].
const WAY := [
	[0.00, Vector3(0.0, -0.46, 0.24), 0.0],
	[0.25, Vector3(0.0, -0.27, 0.24), 0.0],
	[0.50, Vector3(0.0, -0.105, 0.24), 0.0],
	[0.625, Vector3(0.0, -0.065, 0.29), 5.0],
	[0.75, Vector3(0.0, -0.02, 0.315), 22.0],
	[0.875, Vector3(0.0, -0.01, 0.335), 42.0],
	[1.00, Vector3(0.0, -0.003, 0.365), 60.0],
	[1.125, Vector3(0.0, -0.003, 0.36), 80.0],
	[1.25, Vector3(0.0, 0.018, 0.33), 90.0],
	[1.375, Vector3(0.0, 0.012, 0.275), 90.0],
	[1.50, Vector3(0.0, 0.03, 0.205), 70.0],
	[1.66, Vector3(0.0, 0.04, 0.07), 50.0],
]
const DARK := Vector2(1.38, 1.62)      # the picture goes dark between these seconds
const LENGTH := 1.75
const SEALS := 1.5                    # the second its sound begins
## His palms on its sides, in the helmet's own frame from its middle, as parts
## of its size: [where the middle of the palm lies, the way the fingers lie
## while it is upright]. As it tips his hands tip HANDS_TIP as much: it turns
## in his palms.
const PALM := [Vector3(0.5, -0.17, 0.02), Vector3(0.0, 0.99, 0.12)]
const HANDS_TIP := 0.8
## His elbows: low and out to his sides while he holds it up (ELBOW, a way in
## his own frame, mirrored for his right), and further out and up as it comes
## on over his head (ELBOW_ON, between the seconds ELBOWS_OUT). Out to the
## sides is where the recording has them, and it keeps his wrists bent back
## and not sideways, which the forearm plates of our model cannot take.
const ELBOW := Vector3(0.7, -0.7, -0.1)
const ELBOW_ON := Vector3(0.92, -0.4, -0.1)
const ELBOWS_OUT := Vector2(1.15, 1.5)
## His fingers lie on it one by one. The helmet's outside is read off its
## model once into a map, looking at it from the side in squares of WALL_CELL:
## how far from its middle its wall stands at each place (the most of it in
## a square and the squares round it: a ridge between two squares counts). His palm lies
## PALM_OFF off the highest of it under his hand, and every finger lies down
## on it joint by joint from the knuckle: each joint bent as a hand at rest
## (FINGER_REST, the thumb THUMB_REST) or as little as keeps the finger past
## it SKIN off the wall, down to held out flat (FINGER_FLAT). A joint lifts at
## once and settles again at FINGER_SETTLES a second.
const WALL_CELL := 0.004
const PALM_OFF := 0.004
const PALM_UNDER := 0.03              # so far round the middle of his palm counts as under it
const FINGER_REST := 0.25
const THUMB_REST := 0.35
const FINGER_FLAT := -0.4
const FINGER_SETTLES := 1.6
const SKIN := 0.002
## What is inside it. The model has only a shallow hollow for his head there,
## in the shell's own paint (`HOLLOW`: from so far up it to so far, within so
## far of its middle line, which lies so far ahead of the helmet's middle).
## That is taken out, all but its back wall (behind HOLLOW_BACK), which is what
## shows through the vents in the back of the shell. A lining stands in the
## shell: a dark cup, with rings round it and ribs between them as in the
## recording, and the pad in its crown.
const HOLLOW := [0.03, 0.175, 0.098, -0.02]
const HOLLOW_BACK := -0.086
const RIM := [0.03, -0.05, 0.06]      # a trooper's: metres up it, looked for that far behind its middle, where it's that wide on both sides (`low`)
## The cup: [metres up it from its rim, half its width there] (it begins with
## a flat brim out to the shell, so that nothing shows past it), turned round a
## line CUP_MID ahead of the helmet's middle, CUP_DEEP times as deep (front to
## back) as wide.
const CUP := [[0.052, 0.108], [0.053, 0.08], [0.1, 0.081], [0.14, 0.079], [0.18, 0.071], [0.21, 0.06], [0.235, 0.045], [0.255, 0.026], [0.265, 0.0]]
const CUP_MID := -0.004
const CUP_DEEP := 1.12
## The lining never comes nearer the shell than LINING_GAP: the room in the
## shell is read off its model, round the cup's middle line (in steps of
## ROOM_STEP up it and ROOM_ROUND ways round), and the cup, its rings and its
## ribs are drawn in wherever they would come through.
const LINING_GAP := 0.005
const LINING_EASE := Vector2(0.012, 0.02)    # the squeeze changes by so much of the cup's width a step round, a step up
const ROOM_STEP := 0.006
const ROOM_ROUND := 72
const CUP_COLOUR := Color(0.07, 0.078, 0.095)
## The rings: [up it, how thick, colour]; they lie on the cup there.
const RINGS := [
	[0.075, 0.005, Color(0.17, 0.185, 0.215)],
	[0.15, 0.004, Color(0.15, 0.165, 0.195)],
	[0.205, 0.0045, Color(0.115, 0.127, 0.15)],
]
const RIBS := 18                      # ... and so many ribs between the first ring and the second
const RIB_COLOUR := Color(0.13, 0.143, 0.168)
const PAD := [0.25, 0.028, Color(0.04, 0.045, 0.055)]    # the pad in its crown: up it, half its width


static func on(opts := {}) -> CineShot:
	return _shot(opts, false)


static func off(opts := {}) -> CineShot:
	return _shot(opts, true)


static func _shot(opts: Dictionary, backwards: bool) -> CineShot:
	var s := CineShot.new()
	s.length = LENGTH
	s.holds = false
	s.env.background_color = Color(String(opts.back)) if opts.has("back") else BACKDROP
	s.env.ambient_light_color = Color(0.82, 0.86, 0.95)
	s.env.ambient_light_energy = 0.5
	s.env.glow_enabled = false
	# (A soft light from over his right shoulder, and less from below.)
	s.sun.rotation_degrees = Vector3(-34.0, 158.0, 0.0)
	s.sun.light_energy = 1.2
	s.sun.shadow_enabled = false
	s.fill.rotation_degrees = Vector3(30.0, 205.0, 0.0)
	s.fill.light_color = Color(0.75, 0.82, 1.0)
	s.fill.light_energy = 0.35
	s.cam.fov = FOV
	s.cam.near = 0.02
	s.cam.far = 200.0
	var who: Dictionary = {"name": "CT-5000", "rank": "private", "role": "", "uid": 900}
	if opts.get("who") is Dictionary:
		who = opts.who
	elif opts.get("party") is Array and not (opts.party as Array).is_empty():
		who = opts.party[0]
	var rig := _body(who)
	s.add_child(rig)
	var hold := Hold.new()
	hold.rig = rig
	hold.cam = null if opts.get("free", false) else s.cam      # (free: somebody else has the camera, to look at him from outside)
	s.add_child(hold)
	# (The click and hiss of it as it seals. Coming off, the same as it lets go.)
	s.sounds.append([0.05 if backwards else SEALS, "helmet_on", -5.0])
	s.step(func(t: float, _dt: float):
		hold.u = clampf(LENGTH - t if backwards else t, 0.0, LENGTH)
		s.dark = smoothstep(DARK.x, DARK.y, hold.u))
	return s


## ---- His helmet off his head, hung at his belt ----

## It hangs behind his left hip on a short strap: a clip on his belt, the
## strap over the helmet's back rim, the helmet crown down with its back
## against him. It swings from the clip as he moves, his thigh nudges it out
## as his leg goes back, and it settles when he stands.
## Where the clip is: from his pelvis bone, as he stands in the stance the
## model was made in (his left, up, ahead; metres).
const HIP_CLIP := Vector3(0.099, 0.153, -0.094)
## The way out from his body there: so far round from straight behind him
## towards his left, degrees.
const HIP_OUT := 24.0
## The strap from the clip to the rim: its length, how far the rim hangs out
## from under the clip, how wide and thick it is.
const HIP_STRAP := 0.082
const HIP_RIM_OUT := 0.006
const HIP_STRAP_WIDE := 0.024
const HIP_STRAP_THICK := 0.004
const HIP_STRAP_COLOUR := Color(0.13, 0.125, 0.115)
## Where the strap goes over the helmet's back rim, and how thick that rim is
## (the helmet's own frame: its bottom middle is 0, its face is +z; shares of
## nothing, metres on our helmet).
const HIP_RIM := Vector3(0.0, 0.042, -0.105)
const HIP_RIM_THICK := 0.042
## How far its crown leans in under him, against the back of his thigh, degrees.
const HIP_TILT := 8.5
## The swing, each as (out from him, along him) where there are two: how
## long the pendulum is (clip to the helmet's weight), how soon it comes to
## rest, how far it may go (radians), how much of his hip's jolts reach it,
## the hardest jolt that counts (m/s2: a scene may turn him faster than a man
## turns), and how fast it may swing (radians a second).
const HIP_LONG := 0.2
const HIP_REST := Vector2(0.34, 0.4)
const HIP_FAR := Vector2(0.5, 0.3)
const HIP_JOLT := Vector2(1.2, 0.7)
const HIP_JOLT_MOST := 7.0
const HIP_FAST := 2.4
## His thigh: how thick it is behind the bone, and how much room it leaves.
const HIP_THIGH := 0.078
const HIP_ROOM := 0.004


## Lined loose helmets, kept to copy (see lined): "meshes and paint" -> the helmet.
static var _hung := {}


## Takes his helmet off his head and hangs it at his belt. What this gives is
## for `back_on`. null: he has no helmet that comes off.
static func at_hip(rig: TrooperRig) -> Node3D:
	if rig == null or rig._sk == null or not rig._bone.has("pelvis"):
		return null
	var hat := rig.take_off("helmet")
	if hat == null:
		return null
	rig.wear(false)
	var hip := Hip.new()
	hip.rig = rig
	hip.hat = hat
	rig.add_child(hip)
	return hip


## His helmet on his head again (`hip`: what at_hip gave).
static func back_on(rig: TrooperRig, hip: Node3D) -> void:
	if hip != null and is_instance_valid(hip):
		hip.queue_free()
	if rig != null and is_instance_valid(rig):
		rig.wear(true)


## A loose helmet (TrooperRig.take_off, already in the tree) with its lining in
## it: this one, or a copy in its place.
## (Lining a helmet takes a twentieth of a second, and a story may hang the same
## one again when it gives him his rifle: a lined one is kept to copy, by its
## meshes and paint.)
static func lined(hat: Node3D) -> Node3D:
	var key := ""
	for mi in hat.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		key += (m.mesh.resource_path if m.mesh.resource_path != "" else str(m.mesh.get_instance_id())) + ":"
		for sf in m.mesh.get_surface_count():
			# (each rig has materials of its own over shared pictures)
			var mat := m.get_active_material(sf)
			var skin := mat as BaseMaterial3D
			if skin != null and skin.albedo_texture != null:
				var paint := skin.albedo_texture
				key += (paint.resource_path if paint.resource_path != "" else str(paint.get_instance_id())) + skin.albedo_color.to_html() + ","
			else:
				key += "%d," % (mat.get_instance_id() if mat != null else 0)
	var kept: Node3D = _hung.get(key)
	if kept != null and is_instance_valid(kept):
		var under := hat.get_parent()
		hat.free()
		hat = kept.duplicate()
		under.add_child(hat)
		return hat
	_line(hat)
	if _hung.size() >= 4:
		for old in _hung.values():
			if is_instance_valid(old):
				(old as Node).free()
		_hung.clear()
	_hung[key] = hat.duplicate()
	return hat


## The helmet at his belt. This node is the clip: it goes with his pelvis,
## after his clip has posed him. Under it `swing` hangs, with the strap and
## the helmet.
class Hip extends Node3D:
	var rig: TrooperRig
	var hat: Node3D
	var swing: Node3D
	var out := 0.0             ## how far it has swung out from him, radians
	var along := 0.0           ## and along him (towards his front is +)
	var _v := Vector2.ZERO     ## how fast, (out, along)
	var _was := Vector3.ZERO   ## where the clip was, in the world
	var _went := Vector3.ZERO  ## how fast it went
	var _jolt := Vector3.ZERO  ## its jolts, evened out
	var _set := false
	var _age := 0              ## frames since it was hung: it takes a few to find how he stands
	var _n := Vector3.ZERO     ## the way out from him, in this node's frame
	var _t := Vector3.ZERO     ## and along him, towards his front
	var gap := 0.0             ## the room between his thigh and the helmet as it would hang at rest, metres (under 0: his thigh holds it out)

	func _init() -> void:
		process_priority = 9

	func _build() -> void:
		var k := rig.size()
		var a := deg_to_rad(HIP_OUT)
		_n = Vector3(sin(a), 0.0, -cos(a))
		_t = Vector3(cos(a), 0.0, sin(a))
		swing = Node3D.new()
		add_child(swing)
		# The helmet: crown down, its back to him, hung by its back rim.
		var crown := Vector3.DOWN.rotated(_t, -deg_to_rad(HIP_TILT))
		var face := _n.rotated(_t, -deg_to_rad(HIP_TILT))
		var turn := Basis(crown.cross(face), crown, face)
		var rim := (Vector3.DOWN * HIP_STRAP + _n * HIP_RIM_OUT) * k
		swing.add_child(hat)
		hat = CineHelmet.lined(hat)
		hat.transform = Transform3D(turn, rim - turn * (HIP_RIM as Vector3))
		# The strap: from the clip to the rim, over it, and a little way down inside.
		var cloth := CineHelmet._dull(HIP_STRAP_COLOUR)
		cloth.roughness = 0.95
		var over := rim + turn * Vector3(0.0, -HIP_STRAP_THICK * 0.5, HIP_RIM_THICK * 0.5)
		var back := rim + turn * Vector3(0.0, -HIP_STRAP_THICK * 0.5, -HIP_RIM_THICK * 0.5)
		var runs := [[Vector3.ZERO, back], [back, over], [over, over + turn * Vector3(0.0, 0.04, 0.0)], [back, back + turn * Vector3(0.0, 0.03, 0.0)]]
		for run: Array in runs:
			var from: Vector3 = run[0]
			var to: Vector3 = run[1]
			var band := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(HIP_STRAP_WIDE * k, (to - from).length() + HIP_STRAP_THICK * k, HIP_STRAP_THICK * k)
			band.mesh = box
			band.material_override = cloth
			var up := (to - from).normalized()
			var side := _t if absf(up.dot(_t)) < 0.9 else _n
			var flat := side.cross(up).normalized()
			band.transform = Transform3D(Basis(up.cross(flat), up, flat), (from + to) * 0.5)
			swing.add_child(band)
		# The clip on his belt: a ring the strap goes through, and the tab that holds it.
		var steel := CineHelmet._dull(Color(0.3, 0.31, 0.33))
		steel.metallic = 0.7
		steel.roughness = 0.45
		var ring := MeshInstance3D.new()
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.011 * k
		hoop.outer_radius = 0.016 * k
		hoop.rings = 16
		hoop.ring_segments = 8
		ring.mesh = hoop
		ring.material_override = steel
		ring.transform = Transform3D(Basis(_t, _n, _t.cross(_n)), Vector3.UP * 0.004 * k)
		add_child(ring)
		var tab := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.03, 0.034, 0.006) * k
		tab.mesh = plate
		tab.material_override = cloth
		tab.transform = Transform3D(Basis(_t, Vector3.UP, _t.cross(Vector3.UP)), Vector3.UP * 0.026 * k - _n * 0.004 * k)
		add_child(tab)

	func _process(delta: float) -> void:
		if rig == null or rig._sk == null or not rig.is_inside_tree() or hat == null:
			return
		var sk := rig._sk
		var i: int = rig._bone["pelvis"]
		# (in his own frame, in metres: the skeleton has a scale of its own)
		var to_rig: Transform3D = rig.global_transform.affine_inverse() * sk.global_transform
		var b := to_rig.basis.orthonormalized()
		var now: Transform3D = to_rig * sk.get_bone_global_pose(i)
		# How his pelvis is turned from the stance the model was made in.
		var turned := b * sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * b.inverse()
		var up := (rig.global_transform.basis.inverse() * Vector3.UP).normalized()
		var ahead := turned * Vector3.BACK
		ahead = (ahead - up * ahead.dot(up)).normalized()
		transform = Transform3D(Basis(up.cross(ahead), up, ahead), now.origin + turned * ((HIP_CLIP as Vector3) * rig.size()))
		if not _set:
			_set = true
			_build()
			_was = global_position
		# The clip's jolts.
		var dt := clampf(delta, 1.0 / 120.0, 1.0 / 20.0)
		var went := (global_position - _was) / dt
		if went.length() > 12.0:      # (he was put somewhere else: no jolt from that)
			went = Vector3.ZERO
			_went = Vector3.ZERO
		_jolt = _jolt.lerp(((went - _went) / dt).limit_length(HIP_JOLT_MOST), 0.45)
		_went = went
		_was = global_position
		var n_world := (global_transform.basis * _n).normalized()
		var t_world := (global_transform.basis * _t).normalized()
		# It hangs: back towards rest, slowed by his body, pushed the other way by each jolt.
		var w := sqrt(9.8 / HIP_LONG)
		var push := Vector2(-_jolt.dot(n_world), -_jolt.dot(t_world)) * (HIP_JOLT as Vector2) / HIP_LONG
		_v.x += (-w * w * out - 2.0 * HIP_REST.x * w * _v.x + push.x) * dt
		_v.y += (-w * w * along - 2.0 * HIP_REST.y * w * _v.y + push.y) * dt
		out += _v.x * dt
		along = clampf(along + _v.y * dt, -HIP_FAR.y, HIP_FAR.y)
		# He is in the way: his seat where it hangs, and his thigh when his leg goes back.
		var least := _thigh(to_rig)
		_age += 1
		if _age < 6:
			# (just hung: it is where it rests, however he stands)
			out = least
			along = 0.0
			_v = Vector2.ZERO
			_jolt = Vector3.ZERO
		elif out < least:
			_v.x = maxf(_v.x, minf((least - out) / dt * 0.5, HIP_FAST * 0.6)) if least > 0.0 else maxf(_v.x * -0.15, 0.0)
			out = least
		_v = _v.clamp(Vector2(-HIP_FAST, -HIP_FAST), Vector2(HIP_FAST, HIP_FAST))
		if out > HIP_FAR.x:
			out = HIP_FAR.x
			_v.x = minf(_v.x, 0.0)
		swing.basis = Basis(_t, out) * Basis(_n, -along)

	## How far out his left thigh holds it, radians: 0 as he stands.
	func _thigh(to_rig: Transform3D) -> float:
		if not rig._bone.has("l_thigh") or not rig._bone.has("l_calf"):
			return 0.0
		var k := rig.size()
		var inv := transform.affine_inverse()
		var top: Vector3 = inv * (to_rig * rig._sk.get_bone_global_pose(rig._bone["l_thigh"])).origin
		var knee: Vector3 = inv * (to_rig * rig._sk.get_bone_global_pose(rig._bone["l_calf"])).origin
		var least := 0.0
		gap = 1.0
		for deep: float in [0.14, 0.22, 0.3]:
			var d := deep * k
			if top.y - knee.y < 0.05 or -d > top.y or -d < knee.y:
				continue
			var on := top.lerp(knee, (top.y + d) / (top.y - knee.y))
			# (his thigh's back there, and the helmet's back as it hangs at rest)
			var his := on.dot(_n) + (HIP_THIGH + HIP_ROOM) * k
			var its := (HIP_RIM_OUT - HIP_RIM_THICK * 0.5) * k - (d - HIP_STRAP * k) * tan(deg_to_rad(HIP_TILT))
			gap = minf(gap, its - his)
			least = maxf(least, atan((his - its) / d))
		return least


## The man whose eyes we look through: his arms and his helmet are all we see of him.
static func _body(who: Dictionary) -> TrooperRig:
	var rig := TrooperRig.create(CineLaat.CLONE, Color.WHITE, TrooperRig.look_for(who), false)
	rig.anim_set = "hub"
	rig.anim = "unarmed_idle"
	rig.head_free = 0.0
	rig.hinged = {"l": true, "r": true}
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 2.0
	return rig


## ---- The move cut into another scene ----

## Anaxes, the camp before the first fight: Corporal Soi stands bare-headed in
## the briefing, his helmet at his belt, and puts it on as the gunship loads,
## seen through his eyes. false: he keeps it on throughout, and the loading
## scene has no such moment.
const AT_CAMP := true
## The picture stays dark so long after it has sealed, and the scene comes up
## out of the dark again in so long.
const CUT_DARK := 0.22
const CUT_UP := 0.4
## Through his eyes he looks this far to his left of where he faces in the
## scene, degrees: by a gunship's door it keeps the dark of her open door
## out of the picture's edge.
const CUT_TURN := 7.0


## Cuts the move into shot `s` at its second `at`. Until then `real` (the man
## of that scene who puts it on; `who` is his trooper) is bare-headed, his
## helmet at his belt. Then the scene stands still while we look through his
## eyes from where he stands, and when it goes on, everything in it that much
## later, he has it on. `unseen`: func(bool), the scene's way of not drawing
## him meanwhile (nor anybody who would stand frozen in his sight). Call it
## last, when the scene has all its steps and sounds.
static func cut_in(s: CineShot, who: Dictionary, at: float, real: TrooperRig, unseen: Callable) -> void:
	var takes := LENGTH + CUT_DARK
	var own: Array[Callable] = s.steps.duplicate()
	s.steps.clear()
	for snd: Array in s.sounds:
		if float(snd[0]) >= at:
			snd[0] = float(snd[0]) + takes
	for bed: Array in s.beds:
		if float(bed[0]) > 0.0 and float(bed[0]) >= at:
			bed[0] = float(bed[0]) + takes
		if float(bed[1]) >= at:
			bed[1] = float(bed[1]) + takes
	for mark: Array in s.music:
		if float(mark[0]) >= at:
			mark[0] = float(mark[0]) + takes
	s.sounds.append([at + SEALS, "helmet_on", -5.0])
	s.length += takes
	if at < 0.9:
		s.words_wait += takes      # (the title in the corner hadn't come up yet: it waits for the scene)
	var rig := _body(who)
	rig.visible = false
	s.add_child(rig)
	var hold := Hold.new()
	hold.rig = rig
	hold.live = false
	hold.visible = false
	hold.stands_in = real
	hold.turned = deg_to_rad(CUT_TURN)
	hold.process_priority = 10      # (after the scene has put its man where he stands)
	s.add_child(hold)
	var state := {"was": -1, "hip": null, "near": 0.1, "fov": 60.0}
	s.step(func(t: float, dt: float):
		var part := 0 if t < at else (1 if t < at + takes else 2)
		for f in own:
			f.call(t if part == 0 else (at if part == 1 else t - takes), 0.0 if part == 1 else dt)
		if part != int(state.was):
			if part == 0:
				state.hip = at_hip(real)
			elif part == 1:
				unseen.call(true)
				rig.visible = true
				hold.visible = true
				hold.live = true
				hold.cam = s.cam
				state.near = s.cam.near
				state.fov = s.cam.fov
				s.cam.near = 0.02
			else:
				back_on(real, state.hip)
				state.hip = null
				unseen.call(false)
				hold.live = false
				hold.cam = null
				hold.visible = false
				rig.visible = false
				s.cam.near = float(state.near)
				s.cam.fov = float(state.fov)
			state.was = part
		if part == 1:
			hold.u = minf(t - at, LENGTH)
			s.dark = smoothstep(DARK.x, DARK.y, hold.u)
		elif part == 2 and t - at - takes < CUT_UP + 0.2:
			s.dark = 1.0 - smoothstep(0.0, CUT_UP, t - at - takes))


## The helmet in his hands (this is its middle), and his eyes. It goes after
## his own clip has posed him, every frame: his hands are laid on it there.
class Hold extends Node3D:
	var rig: TrooperRig
	var cam: Camera3D
	var u := 0.0               ## the second of the move
	var hat: Node3D
	var size := Vector3.ZERO
	var eye := Vector3.ZERO    ## in his own frame
	var walls := {}            ## the map of its outside (CineHelmet._walls)
	var palm_x := 0.0          ## how far from its middle his palms lie
	var _curl := {}            ## "l4" (side, finger * 3 + joint) -> how far that joint is bent
	var _out := {}             ## "l"/"r" -> how far his palm stands off for the ball of his thumb
	var live := true           ## false: it makes itself ready and waits (CineHelmet.cut_in)
	var stands_in: Node3D      ## he stands where this man of a scene stands (CineHelmet.cut_in)
	var turned := 0.0          ## and looks this far to his left of where that man faces, radians
	var _set := false

	func _init() -> void:
		process_priority = 9      # after his clip

	func _process(delta: float) -> void:
		if rig == null or not rig.is_inside_tree():
			return
		if not _set:
			_set = true
			hat = rig.take_off("helmet")
			if hat != null:
				rig.wear(false)
				size = hat.get_meta("size")
				hat.position = Vector3(0.0, -size.y * 0.5, 0.0)
				add_child(hat)
				walls = CineHelmet._walls(hat)
				CineHelmet._line(hat)
				var p: Vector3 = PALM[0]
				palm_x = p.x * size.x
				if not walls.is_empty():
					var most := 0.0
					for dy in [-1.0, 0.0, 1.0]:
						for dz in [-1.0, 0.0, 1.0]:
							most = maxf(most, CineHelmet._wall(walls, "l", (p.y + 0.5) * size.y + dy * PALM_UNDER, p.z * size.z + dz * PALM_UNDER))
					if most > 0.0:
						palm_x = most + PALM_OFF
			rig.hold_still()
			CineHelmet._mend_cuffs(rig)
			# (His eyes stay where they are at the start: the picture doesn't
			# breathe with him.)
			eye = rig.global_transform.affine_inverse() * rig.bone_pos("head") + EYE * rig.size()
		if not live:
			return
		if stands_in != null and is_instance_valid(stands_in):
			rig.global_transform = Transform3D(stands_in.global_transform.basis.orthonormalized().rotated(Vector3.UP, turned), stands_in.global_position)
		# His own face is not in his own way.
		rig.head_size(0.02)
		var X := rig.global_transform
		var B := X.basis.orthonormalized()
		var at := CineHelmet._along(u)
		global_transform = Transform3D(B * Basis(Vector3.RIGHT, deg_to_rad(float(at[1]))), X * eye + B * (at[0] as Vector3) * rig.size())
		if cam != null:
			cam.global_transform = Transform3D(B * Basis(Vector3.UP, PI), X * eye)
			cam.fov = FOV
		if hat == null:
			return
		# His hands on its sides.
		var H := global_transform
		var back := Basis(Vector3.RIGHT, -deg_to_rad(float(at[1])) * (1.0 - HANDS_TIP))
		var elbow := ELBOW.lerp(ELBOW_ON, smoothstep(ELBOWS_OUT.x, ELBOWS_OUT.y, u))
		for side in ["l", "r"]:
			var k := 1.0 if side == "l" else -1.0
			var p: Vector3 = PALM[0]
			var f: Vector3 = back * (PALM[1] as Vector3)
			var inv := H.affine_inverse()
			var out := float(_out.get(side, 0.0))
			for pass_i in 2:
				var point := H * Vector3((palm_x + out) * k, p.y * size.y, p.z * size.z)
				rig.lay_hand(side, point, (H.basis * Vector3(f.x * k, f.y, f.z)).normalized(), H.basis * Vector3(-k, 0.0, 0.0), B * Vector3(elbow.x * k, elbow.y, elbow.z), 0.0)
				if walls.is_empty():
					break
				# (The ball of his thumb is the thickest of his hand, and it
				# lies on the helmet too: his palm stands off by what that takes.)
				rig.curl_finger(side, 0, FINGER_FLAT)
				var was := out
				out = maxf(0.0, out - _off(side, 0, 0, k, inv))
				if absf(out - was) < 0.0005:
					break
			_out[side] = out
			if walls.is_empty():
				continue
			# Its fingers, each on the wall under it: joint by joint from the
			# knuckle, as a hand lies down on something round.
			for finger in 5:
				var rest := THUMB_REST if finger == 0 else FINGER_REST
				rig.curl_finger(side, finger, FINGER_FLAT)
				for joint in 3:
					var fits := _fits(side, finger, joint, k, inv, rest)
					var key: String = side + str(finger * 3 + joint)
					if _curl.has(key) and fits > float(_curl[key]):
						fits = minf(fits, float(_curl[key]) + FINGER_SETTLES * delta)
					_curl[key] = fits
					rig.curl_finger(side, finger, fits, joint)

	## The most one joint of a finger can be bent (up to `rest`) with the rest
	## of the finger, held out flat past it, off the helmet's wall: the joints
	## after it then bend it down onto the wall in their turn.
	func _fits(side: String, finger: int, joint: int, k: float, inv: Transform3D, rest: float) -> float:
		var hi := rest
		rig.curl_finger(side, finger, hi, joint)
		if _off_wall(side, finger, joint, k, inv) >= 0.0:
			return hi
		var lo := FINGER_FLAT
		rig.curl_finger(side, finger, lo, joint)
		if _off_wall(side, finger, joint, k, inv) < 0.0:
			return lo
		for i in 6:
			var mid := (lo + hi) * 0.5
			rig.curl_finger(side, finger, mid, joint)
			if _off_wall(side, finger, joint, k, inv) >= 0.0:
				lo = mid
			else:
				hi = mid
		return lo

	## How far a finger past one of its joints is off the wall (below 0: in it).
	func _off_wall(side: String, finger: int, joint: int, k: float, inv: Transform3D) -> float:
		var least := 9.0
		for j in range(joint, 3):
			least = minf(least, _off(side, finger, j, k, inv))
		return least

	## How far the skin of a finger is off the wall where the part past one
	## joint of it ends.
	func _off(side: String, finger: int, joint: int, k: float, inv: Transform3D) -> float:
		var skin := rig.finger_skin(side, finger, joint)
		if skin.is_empty():
			return 9.0
		var q := inv * (skin[0] as Vector3)
		return q.x * k - CineHelmet._wall(walls, side, q.y + size.y * 0.5, q.z) - float(skin[1]) - SKIN


## Where the helmet is at second u: [its middle from his eyes, degrees tipped].
## Between the marks it goes on a curve through them, never corner to corner.
static func _along(u: float) -> Array:
	var n := WAY.size()
	var i := 0
	while i < n - 2 and u > float(WAY[i + 1][0]):
		i += 1
	var a: Array = WAY[maxi(i - 1, 0)]
	var b: Array = WAY[i]
	var c: Array = WAY[i + 1]
	var d: Array = WAY[mini(i + 2, n - 1)]
	var k := clampf((u - float(b[0])) / maxf(float(c[0]) - float(b[0]), 0.001), 0.0, 1.0)
	var pos := (b[1] as Vector3).cubic_interpolate_in_time(c[1] as Vector3, a[1] as Vector3, d[1] as Vector3, k,
		float(c[0]) - float(b[0]), float(a[0]) - float(b[0]) if i > 0 else -0.2, float(d[0]) - float(b[0]) if i + 2 < n else float(c[0]) - float(b[0]) + 0.2)
	var tip := cubic_interpolate_in_time(float(b[2]), float(c[2]), float(a[2]), float(d[2]), k,
		float(c[0]) - float(b[0]), float(a[0]) - float(b[0]) if i > 0 else -0.2, float(d[0]) - float(b[0]) if i + 2 < n else float(c[0]) - float(b[0]) + 0.2)
	return [pos, clampf(tip, 0.0, 90.0)]


## His wrists bend further here than anywhere else in the game, and on our
## model the base of the left glove then comes out through the rim of the
## forearm plate in teeth: it hangs wholly on his hand, and the plate, which
## reaches down over it, wholly on his forearm. So, for this man only, his
## hands' skin is shared between hand and forearm across the wrist: all the
## forearm's from CUFF behind the joint, all the hand's from CUFF ahead of it.
const CUFF := 0.03

static func _mend_cuffs(rig: TrooperRig) -> void:
	var sk: Skeleton3D = rig._sk
	if sk == null:
		return
	# (in the model's own measure: its skeleton is not built in metres)
	var cuff := CUFF / maxf(sk.global_transform.basis.get_scale().y, 0.000001)
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.skin == null:
			continue
		# [the hand's bind, the forearm's bind, the hand's bind pose, the way the hand runs in its own space]
		var sides := []
		for side in ["l", "r"]:
			if not rig._bone.has(side + "_hand") or not rig._bone.has(side + "_fore"):
				continue
			var hand := -1
			var fore := -1
			for b in m.skin.get_bind_count():
				var bone := m.skin.get_bind_bone(b)
				if bone == -1:
					bone = sk.find_bone(m.skin.get_bind_name(b))
				if bone == int(rig._bone[side + "_hand"]):
					hand = b
				elif bone == int(rig._bone[side + "_fore"]):
					fore = b
			var mid: Array = (rig._finger_chains.get(side, {}) as Dictionary).get(2, [])
			if hand == -1 or fore == -1 or mid.is_empty():
				continue
			sides.append([hand, fore, m.skin.get_bind_pose(hand), sk.get_bone_rest(mid[0]).origin.normalized()])
		if sides.is_empty():
			continue
		var mended := ArrayMesh.new()
		var changed := 0
		for sfc in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(sfc)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] != null and arr[Mesh.ARRAY_WEIGHTS] != null and not vs.is_empty():
				var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var per: int = bones.size() / vs.size()
				for v in vs.size():
					for k in per:
						var w := ws[v * per + k]
						if w <= 0.0:
							continue
						for sd: Array in sides:
							if bones[v * per + k] != int(sd[0]):
								continue
							var along := ((sd[2] as Transform3D) * vs[v]).dot(sd[3] as Vector3)
							if along >= cuff:
								continue
							var over := w * (1.0 - smoothstep(-cuff, cuff, along))
							# (to the forearm's place among this vertex's bones, or an empty one, or this one)
							var to := -1
							for j in per:
								if bones[v * per + j] == int(sd[1]) and ws[v * per + j] > 0.0:
									to = j
							if to == -1:
								for j in per:
									if ws[v * per + j] <= 0.0:
										to = j
							if to == -1:
								if over > w * 0.5:
									bones[v * per + k] = int(sd[1])
									changed += 1
								continue
							bones[v * per + to] = int(sd[1])
							ws[v * per + to] += over
							ws[v * per + k] = w - over
							changed += 1
				arr[Mesh.ARRAY_BONES] = bones
				arr[Mesh.ARRAY_WEIGHTS] = ws
			mended.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.mesh.surface_get_format(sfc) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			mended.surface_set_material(sfc, m.mesh.surface_get_material(sfc))
		if changed > 0:
			m.mesh = mended


## The outside of a loose helmet (TrooperRig.take_off, in the tree) as a map,
## looking at it from the side: {"l", "r": how far from its middle plane its
## wall stands in each square, on his left and on his right; "y", "z": where
## the first square is (the helmet's own frame: its middle at the bottom is
## 0); "ny", "nz": how many}. Read once for each helmet model.
static var _wall_maps := {}

static func _walls(hat: Node3D) -> Dictionary:
	var meshes := hat.find_children("*", "MeshInstance3D", true, false)
	var key := ""
	for n in meshes:
		var mesh := (n as MeshInstance3D).mesh
		if mesh != null:
			key += "%d/" % mesh.get_instance_id()
	if _wall_maps.has(key):
		return _wall_maps[key]
	var size: Vector3 = hat.get_meta("size", Vector3.ZERO)
	if size == Vector3.ZERO or meshes.is_empty():
		return {}
	var y0 := -0.04
	var z0 := -size.z - 0.04
	var ny := int(ceil((size.y + 0.1) / WALL_CELL)) + 1
	var nz := int(ceil((size.z * 2.0 + 0.08) / WALL_CELL)) + 1
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(ny * nz)
	right.resize(ny * nz)
	var inv := hat.global_transform.affine_inverse()
	for n in meshes:
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := inv * mi.global_transform
		for sfc in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(sfc)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var pts := PackedVector3Array()
			pts.resize(vs.size())
			for i in vs.size():
				pts[i] = xf * vs[i]
			var idx := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			else:
				idx.resize(vs.size())
				for i in vs.size():
					idx[i] = i
			for i in range(0, idx.size() - 2, 3):
				var a := pts[idx[i]]
				var b := pts[idx[i + 1]]
				var c := pts[idx[i + 2]]
				var y_lo := maxi(int(ceil((minf(a.y, minf(b.y, c.y)) - y0) / WALL_CELL)), 0)
				var y_hi := mini(int(floor((maxf(a.y, maxf(b.y, c.y)) - y0) / WALL_CELL)), ny - 1)
				if y_hi < y_lo:
					continue
				var z_lo := maxi(int(ceil((minf(a.z, minf(b.z, c.z)) - z0) / WALL_CELL)), 0)
				var z_hi := mini(int(floor((maxf(a.z, maxf(b.z, c.z)) - z0) / WALL_CELL)), nz - 1)
				if z_hi < z_lo:
					continue
				var d := (b.y - a.y) * (c.z - a.z) - (c.y - a.y) * (b.z - a.z)
				if absf(d) < 1e-12:
					continue
				for yi in range(y_lo, y_hi + 1):
					var py := y0 + yi * WALL_CELL - a.y
					for zi in range(z_lo, z_hi + 1):
						var pz := z0 + zi * WALL_CELL - a.z
						var u := (py * (c.z - a.z) - (c.y - a.y) * pz) / d
						var v := ((b.y - a.y) * pz - py * (b.z - a.z)) / d
						if u < -0.001 or v < -0.001 or u + v > 1.001:
							continue
						var x := a.x + (b.x - a.x) * u + (c.x - a.x) * v
						var at := yi * nz + zi
						if x > left[at]:
							left[at] = x
						if -x > right[at]:
							right[at] = -x
	# (Every square takes the most of itself and the eight round it: no ridge
	# falls between two of them.)
	for map in [left, right]:
		var was: PackedFloat32Array = (map as PackedFloat32Array).duplicate()
		for yi in ny:
			for zi in nz:
				var most := 0.0
				for dy in range(maxi(yi - 1, 0), mini(yi + 2, ny)):
					for dz in range(maxi(zi - 1, 0), mini(zi + 2, nz)):
						most = maxf(most, was[dy * nz + dz])
				map[yi * nz + zi] = most
	var got := {"l": left, "r": right, "y": y0, "z": z0, "ny": ny, "nz": nz}
	_wall_maps[key] = got
	return got


## How far from the helmet's middle plane its wall stands at a place on a
## side of it ("l", "r"), from the map: 0 where there is no helmet there.
static func _wall(walls: Dictionary, side: String, y: float, z: float) -> float:
	var ny: int = walls.ny
	var nz: int = walls.nz
	var fy := (y - float(walls.y)) / WALL_CELL
	var fz := (z - float(walls.z)) / WALL_CELL
	if fy < 0.0 or fz < 0.0 or fy > float(ny - 1) or fz > float(nz - 1):
		return 0.0
	var map: PackedFloat32Array = walls[side]
	var yi := mini(int(fy), ny - 2)
	var zi := mini(int(fz), nz - 2)
	var ty := fy - yi
	var tz := fz - zi
	var a := map[yi * nz + zi]
	var b := map[yi * nz + zi + 1]
	var c := map[(yi + 1) * nz + zi]
	var d := map[(yi + 1) * nz + zi + 1]
	# (At its edge the squares with nothing in them don't pull it down.)
	var most := maxf(maxf(a, b), maxf(c, d))
	if most <= 0.0:
		return 0.0
	if a <= 0.0: a = most
	if b <= 0.0: b = most
	if c <= 0.0: c = most
	if d <= 0.0: d = most
	return lerpf(lerpf(a, b, tz), lerpf(c, d, tz), ty)


## How much further up a loose helmet its rim is than a trooper's: what a
## pilot's mask has on it, hoses and their box, hangs below that.
static func low(hat: Node3D) -> float:
	var walls := _walls(hat)
	if walls.is_empty():
		return 0.0
	var y := 0.0
	while y < 0.25 and minf(_wall(walls, "l", y, RIM[1]), _wall(walls, "r", y, RIM[1])) < float(RIM[2]):
		y += 0.005
	return y - float(RIM[0]) if y > float(RIM[0]) + 0.015 and y < 0.25 else 0.0


## The lining of a loose helmet (TrooperRig.take_off), put into it. The
## helmet has to be in the tree.
static func _line(hat: Node3D) -> void:
	var hangs := low(hat)
	var from_rim := Transform3D(Basis.IDENTITY, Vector3.DOWN * hangs) * hat.global_transform.affine_inverse()
	var dark := _dull(Color(0.05, 0.055, 0.065))
	dark.cull_mode = BaseMaterial3D.CULL_FRONT
	dark.roughness = 0.9
	var left := PackedVector3Array()      # the shell's faces, three corners each, in the helmet's own frame
	for n in hat.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		# (As near the eye as this, Godot is quick to leave a thing out.)
		mi.extra_cull_margin = 1.0
		# Out with the hollow: the shell is left.
		var to_hat := from_rim * mi.global_transform
		var shell := ArrayMesh.new()
		for sfc in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(sfc)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_NORMAL] != null and arr[Mesh.ARRAY_INDEX] != null:
				var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var keep := PackedInt32Array()
				for i in range(0, idx.size() - 2, 3):
					var c := [to_hat * vs[idx[i]], to_hat * vs[idx[i + 1]], to_hat * vs[idx[i + 2]]]
					var faces: Vector3 = (to_hat.basis * (ns[idx[i]] + ns[idx[i + 1]] + ns[idx[i + 2]])).normalized()
					if not _hollow(c, faces):
						keep.append(idx[i])
						keep.append(idx[i + 1])
						keep.append(idx[i + 2])
						left.append_array(PackedVector3Array(c))
				arr[Mesh.ARRAY_INDEX] = keep
			shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			shell.surface_set_material(sfc, mi.mesh.surface_get_material(sfc))
		mi.mesh = shell
		# The shell from within, behind the cup, so that nothing shows through it.
		var inner := MeshInstance3D.new()
		inner.mesh = shell
		inner.material_override = dark
		inner.extra_cull_margin = 1.0
		mi.add_child(inner)
	var size: Vector3 = hat.get_meta("size", Vector3(0.23, 0.28, 0.26))
	var room := _room(left, size.y - hangs)
	var inside := Node3D.new()
	inside.position.y = hangs
	hat.add_child(inside)
	# The cup, turned round its middle line: its brim out to the shell, then
	# a row every few millimetres up to its crown.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round_ := ROOM_ROUND
	var top := float(CUP[CUP.size() - 1][0])
	var cup_rows := []
	var brim := []
	for k in round_ + 1:
		brim.append(_brim(room, TAU * k / round_))
	cup_rows.append(brim)
	var up := float(CUP[1][0])
	while up < top + ROOM_STEP * 0.5:
		var row := []
		for k in round_ + 1:
			row.append(_lined(room, minf(up, top), TAU * k / round_))
		cup_rows.append(row)
		up += ROOM_STEP * 0.5
	for i in cup_rows.size() - 1:
		for k in round_:
			var q := [cup_rows[i][k], cup_rows[i][k + 1], cup_rows[i + 1][k + 1], cup_rows[i + 1][k]]
			for j in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = q[j]
				st.set_normal(-Vector3(p.x, 0.0, (p.z - CUP_MID) / (CUP_DEEP * CUP_DEEP)).normalized() if Vector2(p.x, p.z - CUP_MID).length() > 0.001 else Vector3.DOWN)
				st.add_vertex(p)
	var cup := MeshInstance3D.new()
	cup.mesh = st.commit()
	var cm := _dull(CUP_COLOUR)
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.roughness = 0.75
	cup.material_override = cm
	cup.extra_cull_margin = 1.0
	inside.add_child(cup)
	# The rings: each a tube round the cup at its height.
	for r: Array in RINGS:
		var thick := float(r[1])
		var rt := SurfaceTool.new()
		rt.begin(Mesh.PRIMITIVE_TRIANGLES)
		var along := 64
		var about := 8
		var rows := []
		for k in along + 1:
			var a := TAU * k / along
			var out := Vector3(sin(a), 0.0, cos(a))
			var mid := _lined(room, float(r[0]), a) - out * thick * 0.6
			var row := []
			for j in about:
				var b := TAU * j / about
				var off := out * cos(b) + Vector3.UP * sin(b)
				row.append([mid + off * thick, off])
			rows.append(row)
		for k in along:
			for j in about:
				var j1 := (j + 1) % about
				for c: Array in [rows[k][j], rows[k + 1][j1], rows[k + 1][j], rows[k][j], rows[k][j1], rows[k + 1][j1]]:
					rt.set_normal(c[1])
					rt.add_vertex(c[0])
		var ring := MeshInstance3D.new()
		ring.mesh = rt.commit()
		var rm := _dull(r[2])
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring.material_override = rm
		ring.extra_cull_margin = 1.0
		inside.add_child(ring)
	# Ribs up the cup from the first ring to the second.
	var rib_m := _dull(RIB_COLOUR)
	var y0 := float(RINGS[0][0])
	var y1 := float(RINGS[1][0])
	for i in RIBS:
		var a := TAU * (i + 0.5) / RIBS
		var last := Vector3.ZERO
		for j in 9:
			var y := lerpf(y0, y1, j / 8.0)
			var p := _lined(room, y, a) - Vector3(sin(a), 0.0, cos(a)) * 0.002
			if j > 0:
				var rib := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.0035, last.distance_to(p), 0.0035)
				rib.mesh = bm
				rib.material_override = rib_m
				rib.transform = Transform3D(Basis(Quaternion(Vector3.UP, (p - last).normalized())), (p + last) * 0.5)
				rib.extra_cull_margin = 1.0
				inside.add_child(rib)
			last = p
	var pad := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = float(PAD[1])
	sm.height = float(PAD[1]) * 0.6
	pad.mesh = sm
	pad.material_override = _dull(PAD[2])
	pad.position = Vector3(0.0, float(PAD[0]), CUP_MID)
	pad.scale = Vector3(1.0, 1.0, CUP_DEEP)
	pad.extra_cull_margin = 1.0
	inside.add_child(pad)


## The cup's brim, the way `a` round it (0 = the helmet's front, a quarter
## turn = his left): out to the shell wherever the shell is there.
static func _brim(room: Dictionary, a: float) -> Vector3:
	var y := float(CUP[0][0])
	var has := _room_at(room, y, a)
	var r := has - 0.001 if has < 9.0 else _cup_round(float(CUP[0][1]), a)
	return Vector3(sin(a) * r, y, cos(a) * r + CUP_MID)


## A place on the lining: `y` up the helmet, the way `a` round the cup's
## middle line. As far out as the cup goes there, or as far as the shell
## leaves room (room.fit, from _fit_lining).
static func _lined(room: Dictionary, y: float, a: float) -> Vector3:
	var r := _cup_round(_cup_wide(y), a) * _map_at(room.fit, int(room.ny), y, a)
	return Vector3(sin(a) * r, y, cos(a) * r + CUP_MID)


## How far out the cup goes the way `a` round, where it is `wide` across its half.
static func _cup_round(wide: float, a: float) -> float:
	return wide * CUP_DEEP / sqrt(CUP_DEEP * CUP_DEEP * sin(a) * sin(a) + cos(a) * cos(a))


## How much of its own width the cup keeps at every height and way round of
## the room's map (room.fit; 1: all of it), so that it stands LINING_GAP
## inside the shell everywhere. Where the shell squeezes it, the squeeze
## comes on and goes again gently round it and up it (LINING_EASE): no kink
## in a ring, no bend in a rib.
static func _fit_lining(room: Dictionary) -> void:
	var ny: int = room.ny
	var na := ROOM_ROUND
	var map: PackedFloat32Array = room.r
	var first := int(ceil(float(CUP[1][0]) / ROOM_STEP))       # (below that there is the neck, not the cup)
	var q := PackedFloat32Array()
	q.resize(ny * na)
	q.fill(1.0)
	for yi in range(first, ny):
		var wide := _cup_wide(yi * ROOM_STEP)
		for ai in na:
			var want := _cup_round(wide, TAU * ai / na)
			var has := map[yi * na + ai]
			if has < 9.0 and want > 0.0005:
				q[yi * na + ai] = clampf((has - LINING_GAP) / want, 0.0, 1.0)
	for go in 2:
		for yi in range(first, ny):
			for k in na * 2:
				var ai := k % na
				q[yi * na + ai] = minf(q[yi * na + ai], q[yi * na + posmod(ai - 1, na)] + LINING_EASE.x)
			for k in na * 2:
				var ai := (na * 2 - 1 - k) % na
				q[yi * na + ai] = minf(q[yi * na + ai], q[yi * na + (ai + 1) % na] + LINING_EASE.x)
		for ai in na:
			for yi in range(first + 1, ny):
				q[yi * na + ai] = minf(q[yi * na + ai], q[(yi - 1) * na + ai] + LINING_EASE.y)
			for yi in range(ny - 2, first - 1, -1):
				q[yi * na + ai] = minf(q[yi * na + ai], q[(yi + 1) * na + ai] + LINING_EASE.y)
	# (And its corners rounded.)
	var was := q.duplicate()
	for yi in range(first, ny):
		var lo := maxi(yi - 1, first)
		var hi := mini(yi + 1, ny - 1)
		for ai in na:
			var l := posmod(ai - 1, na)
			var r := (ai + 1) % na
			q[yi * na + ai] = (was[yi * na + ai] * 4.0 + (was[yi * na + l] + was[yi * na + r] + was[lo * na + ai] + was[hi * na + ai]) * 2.0 \
					+ was[lo * na + l] + was[lo * na + r] + was[hi * na + l] + was[hi * na + r]) / 16.0
	for yi in first:
		for ai in na:
			q[yi * na + ai] = q[first * na + ai]
	room["fit"] = q


## A map's worth (ny heights, ROOM_ROUND ways round) at `y` up the helmet and the way `a` round.
static func _map_at(map: PackedFloat32Array, ny: int, y: float, a: float) -> float:
	var na := ROOM_ROUND
	var fy := clampf(y / ROOM_STEP, 0.0, float(ny - 1))
	var fa := fposmod(a, TAU) / TAU * na
	var yi := mini(int(fy), ny - 2)
	var ai := int(fa) % na
	var a1 := (ai + 1) % na
	var ty := fy - yi
	var ta := fa - int(fa)
	return lerpf(lerpf(map[yi * na + ai], map[yi * na + a1], ta), lerpf(map[(yi + 1) * na + ai], map[(yi + 1) * na + a1], ta), ty)


## The room in a shell (its faces, three corners each, in the helmet's own
## frame; `tall`: the helmet's height) round the cup's middle line: {"r": how
## far from that line the nearest of the shell is at each height and way
## round (9 and more: nothing there), "ny": how many heights, "fit": see
## _fit_lining}.
static func _room(faces: PackedVector3Array, tall: float) -> Dictionary:
	var ny := int(ceil(tall / ROOM_STEP)) + 1
	var na := ROOM_ROUND
	var r := PackedFloat32Array()
	r.resize(ny * na)
	r.fill(99.0)
	for i in range(0, faces.size() - 2, 3):
		var ys := [faces[i].y, faces[i + 1].y, faces[i + 2].y]
		var rs := []
		var angs := []
		var near := false
		for j in 3:
			var p := faces[i + j]
			var flat := Vector2(p.x, p.z - CUP_MID)
			rs.append(flat.length())
			angs.append(atan2(flat.x, flat.y))
			near = near or flat.length() < 0.02
		if near:
			continue                  # (at the crown, over the pad: the cup has closed by then)
		if maxf(angs[0], maxf(angs[1], angs[2])) - minf(angs[0], minf(angs[1], angs[2])) > PI:
			for j in 3:
				if angs[j] < 0.0:
					angs[j] += TAU
		var y_lo := maxi(int(ceil(minf(ys[0], minf(ys[1], ys[2])) / ROOM_STEP)), 0)
		var y_hi := mini(int(floor(maxf(ys[0], maxf(ys[1], ys[2])) / ROOM_STEP)), ny - 1)
		if y_hi < y_lo:
			continue
		var a_lo := int(ceil(minf(angs[0], minf(angs[1], angs[2])) / TAU * na))
		var a_hi := int(floor(maxf(angs[0], maxf(angs[1], angs[2])) / TAU * na))
		if a_hi < a_lo:
			continue
		var d: float = (angs[1] - angs[0]) * (ys[2] - ys[0]) - (angs[2] - angs[0]) * (ys[1] - ys[0])
		if absf(d) < 1e-12:
			continue
		for yi in range(y_lo, y_hi + 1):
			var py: float = yi * ROOM_STEP - ys[0]
			for ai in range(a_lo, a_hi + 1):
				var pa: float = ai * TAU / na - angs[0]
				var u: float = (pa * (ys[2] - ys[0]) - (angs[2] - angs[0]) * py) / d
				var v: float = ((angs[1] - angs[0]) * py - pa * (ys[1] - ys[0])) / d
				if u < -0.001 or v < -0.001 or u + v > 1.001:
					continue
				var at := yi * na + posmod(ai, na)
				r[at] = minf(r[at], rs[0] + (rs[1] - rs[0]) * u + (rs[2] - rs[0]) * v)
	# Every place takes the least of itself and the places round it (one up
	# and down, two to each side), so that nothing of the shell falls between
	# two of them. Then it is evened out over the same places: the lining
	# follows the shell's shape, not every ridge in it, and still never
	# comes nearer than the nearest of them.
	var was := r.duplicate()
	for yi in ny:
		for ai in na:
			var least := 99.0
			for dy in range(maxi(yi - 1, 0), mini(yi + 2, ny)):
				for da in range(-2, 3):
					least = minf(least, was[dy * na + posmod(ai + da, na)])
			r[yi * na + ai] = least
	was = r.duplicate()
	for yi in ny:
		for ai in na:
			var sum := 0.0
			var n := 0
			for dy in range(maxi(yi - 1, 0), mini(yi + 2, ny)):
				for da in range(-2, 3):
					var v := was[dy * na + posmod(ai + da, na)]
					if v < 9.0:
						sum += v
						n += 1
			if n > 0 and was[yi * na + ai] < 9.0:
				r[yi * na + ai] = sum / n
	var room := {"r": r, "ny": ny}
	_fit_lining(room)
	return room


## How far the shell is from the cup's middle line, `y` up the helmet and the
## way `a` round (9 and more: no shell there).
static func _room_at(room: Dictionary, y: float, a: float) -> float:
	var ny: int = room.ny
	var na := ROOM_ROUND
	var map: PackedFloat32Array = room.r
	var fy := clampf(y / ROOM_STEP, 0.0, float(ny - 1))
	var fa := fposmod(a, TAU) / TAU * na
	var yi := mini(int(fy), ny - 2)
	var ai := int(fa) % na
	var ty := fy - yi
	var ta := fa - int(fa)
	var a1 := (ai + 1) % na
	var c := [map[yi * na + ai], map[yi * na + a1], map[(yi + 1) * na + ai], map[(yi + 1) * na + a1]]
	var least := minf(minf(c[0], c[1]), minf(c[2], c[3]))
	if least > 9.0:
		return 99.0
	# (Beside a gap in the shell, the shell counts.)
	for j in 4:
		if c[j] > 9.0:
			c[j] = least
	return lerpf(lerpf(c[0], c[1], ta), lerpf(c[2], c[3], ta), ty)


## Is a face of the model (its three corners, the way it faces) part of the
## hollow for his head? Its edges count by the corner nearest to them, not by
## its middle: so the hollow ends along a seam of the model, not in teeth.
static func _hollow(c: Array, faces: Vector3) -> bool:
	var at: Vector3 = (c[0] + c[1] + c[2]) / 3.0
	var low := minf(c[0].y, minf(c[1].y, c[2].y))
	var back := minf(c[0].z, minf(c[1].z, c[2].z))
	if low < float(HOLLOW[0]) or at.y > float(HOLLOW[1]) or back < HOLLOW_BACK:
		return false
	var out := Vector3(at.x, 0.0, at.z - float(HOLLOW[3]))
	if out.length() > float(HOLLOW[2]):
		return false
	return faces.dot(out.normalized()) < -0.2 or (faces.y < -0.5 and at.y > 0.12)


## Half the cup's width so far up it.
static func _cup_wide(y: float) -> float:
	for i in CUP.size() - 1:
		if y <= float(CUP[i + 1][0]):
			return lerpf(float(CUP[i][1]), float(CUP[i + 1][1]), clampf((y - float(CUP[i][0])) / (float(CUP[i + 1][0]) - float(CUP[i][0])), 0.0, 1.0))
	return 0.0


static func _dull(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	m.metallic = 0.0
	return m
