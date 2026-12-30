class_name RidgeHurt
extends RefCounted
## The sergeant with a blade's cut in his thigh. He goes back to the wall, down
## along it, and there he stays: his good knee up, the other leg out in front of
## him with a hand pressed on it, and his rifle in his right one. What comes to
## the lip he still fires at, from down there.
##
##   var h := RidgeHurt.new(rig)
##   h.falls(spot)              from where he stands; h.down once he sits
##   h.sits(spot)               he sits there already
##   h.props(spot, left, right) up again, on his good leg, holding on to what is
##                              in front of him
##   h.aim(point); h.rest()     h.ready(): it's up, and on it
##   h.tick(dt)                 every frame
##
## spot: on the boards at the foot of the wall, right in front of his back, +z
## the way he looks. His left leg is the one.

const HIPS := Vector3(0, 0.125, -0.10)       ## sitting (his own space)
const CUT := 0.60                ## how far down his thigh it is
const LAID := Vector3(-0.20, 0.10, 0.97)      ## his rifle over his knee, and nobody to fire at (his own space)
const UP_IN := 0.42              ## seconds till he has it up

var rig: TrooperRig
var man: VetLiftMan
var spot := Transform3D.IDENTITY
var down := false                ## he sits
var look_at := Callable()        ## what he looks at while he has nothing to fire at
var _aim := Vector3.ZERO
var _aims := false
var _up := 0.0
var _kick := 0.0
var _clock := 0.0
var _due: Array = []             # [when, what]


func _init(r: TrooperRig) -> void:
	rig = r
	man = VetLiftMan.on_rig(r)
	man.gives = 0.25
	man.after.append(_rifle)


## The blade has had him: bent over it, two steps back, and down.
func falls(to: Transform3D) -> void:
	spot = to
	var yaw := rad_to_deg(to.basis.get_euler().y)
	rig.end_gesture()
	man.take(0.12)
	man.idle = false
	man.breathe(1.5, 34.0, 0.3)
	man.base("loco/idle", 0.25)
	_on_the_cut(0.34)
	_holds_rifle(0.30)
	man.turn("spine", Vector3(15, 0, 4), 0.28)
	man.turn("chest", Vector3(20, 0, 5), 0.30)
	man.turn("head", Vector3(-10, 0, 0), 0.30)
	man.sink(Vector3(0.03, -0.11, -0.02), 0.30)
	man.look(_wound, 0.22)
	var back := spot.origin - spot.basis.z * 0.02
	_then(0.16, func() -> void: man.walk(back, yaw, 0.95))
	_then(1.02, func() -> void:
		# His back has found the wall: down along it.
		var me := spot
		man.shift(spot.origin, yaw, 0.3)
		man.foot("r", me * Vector3(-0.17, 0, 0.37), yaw - 11.0, 0.36, 0.04)
		man.seat(Vector3(0, 0.68, -0.08), 0.40)
		man.sink(Vector3.ZERO, 0.4)
		man.turn("spine", Vector3(10, 0, 0), 0.5)
		man.turn("chest", Vector3(12, 0, 0), 0.5)
		Sfx.play_from("hit_armour", rig, me.origin + Vector3.UP * 1.1, -8.0, 0.08, 0.8))
	_then(1.34, func() -> void:
		man.seat(HIPS, 0.85)
		man.base("life/on_floor", 0.8, 0.0, 0.0)
		man.foot("l", spot * Vector3(0.21, 0, 0.76), yaw + 14.0, 0.75, 0.03, -30.0))
	_then(2.0, func() -> void:
		Sfx.play_from("body_fall", rig, rig.global_position, -9.0, 0.0, 1.1)
		Sfx.play_from("armour_move", rig, rig.global_position, -6.0)
		_settled(0.7))
	_then(2.6, func() -> void:
		down = true
		man.idle = true)


## He has been there for a while.
func sits(to: Transform3D) -> void:
	spot = to
	var yaw := rad_to_deg(to.basis.get_euler().y)
	rig.position = to.origin
	rig.rotation = Vector3(0, to.basis.get_euler().y, 0)
	rig.end_gesture()
	man.take(0.01)
	man.base("life/on_floor", 0.0, 0.0, 0.0)
	man.breathe(1.1, 22.0, 0.1)
	man.seat(HIPS, 0.01)
	man.foot("r", to * Vector3(-0.17, 0, 0.37), yaw - 11.0, 0.02, 0.0)
	man.foot("l", to * Vector3(0.21, 0, 0.76), yaw + 14.0, 0.02, 0.0, -30.0)
	_on_the_cut(0.05)
	_holds_rifle(0.05)
	_settled(0.02)
	down = true


## He has pulled himself up, to see over the edge: all of him on his right leg,
## the other one's toes on the floor. left, right: where his palms lie, each
## [palm, fingers, palm way, shut] (world).
func props(to: Transform3D, left: Array, right: Array) -> void:
	spot = to
	var yaw := rad_to_deg(to.basis.get_euler().y)
	rig.position = to.origin
	rig.rotation = Vector3(0, to.basis.get_euler().y, 0)
	rig.end_gesture()
	rig.one_hand_w = 0.0
	rig.slung = 1.0
	man.take(0.01)
	man.base("loco/idle", 0.0)
	man.seat(null, 0.01)
	man.breathe(1.0, 22.0, 0.1)
	man.sink(Vector3(-0.055, -0.035, 0.03), 0.01)
	man.foot("r", to * Vector3(-0.10, 0, 0.02), yaw - 12.0, 0.02, 0.0)
	man.foot("l", to * Vector3(0.17, 0.015, -0.06), yaw + 12.0, 0.02, 0.0, 34.0)
	man.turn("pelvis", Vector3(7, 0, 5), 0.01)
	man.turn("spine", Vector3(6, 0, -4), 0.01)
	man.turn("chest", Vector3(5, 0, -4), 0.01)
	man.turn("head", Vector3(-6, 0, 2), 0.01)
	man.hand("l", func() -> Array: return left, 0.01)
	man.hand("r", func() -> Array: return right, 0.01)
	man.look(_sees, 0.05)
	down = false


func _settled(secs: float) -> void:
	man.turn("pelvis", Vector3(-6, 0, 0), secs)
	man.turn("spine", Vector3(-7, 0, 0), secs)
	man.turn("chest", Vector3(-2, 0, 0), secs)
	man.turn("head", Vector3(3, 0, 0), secs)
	man.look(_sees, maxf(secs, 0.05))
	man.breathe(1.1, 24.0, 2.0)


func _then(secs: float, what: Callable) -> void:
	_due.append([_clock + secs, what])


func tick(dt: float) -> void:
	_clock += dt
	while not _due.is_empty() and float(_due[0][0]) <= _clock:
		(_due.pop_front()[1] as Callable).call()
	_up = move_toward(_up, 1.0 if _aims and down else 0.0, dt / UP_IN)
	_kick = move_toward(_kick, 0.0, dt / 0.16)
	man.tick(dt)


# ================================================================ his rifle, in one hand

func aim(at: Vector3) -> void:
	_aim = at if _up < 0.05 or not _aims else _aim.lerp(at, 0.25)
	_aims = true


func rest() -> void:
	_aims = false


func ready() -> bool:
	return down and _aims and _up > 0.95


func shot() -> void:
	_kick = 1.0


## Which way it points now (his own space): over his knee, or at whoever it is.
func _points() -> Vector3:
	var way := LAID.normalized()
	if _up > 0.0:
		var from := rig.global_transform * _grip(1.0)
		var to := (rig.global_basis.orthonormalized().inverse() * (_aim - from)).normalized()
		# (no further round than an arm goes that has it under it)
		var round := clampf(atan2(to.x, to.z), -1.15, 0.75)
		var high := clampf(asin(clampf(to.y, -1.0, 1.0)), -0.25, 0.85)
		to = Vector3(sin(round) * cos(high), sin(high), cos(round) * cos(high))
		way = way.slerp(to, TrooperRig.ease(_up)).normalized()
	return way.rotated(Vector3.RIGHT, -0.10 * _kick * _kick)


## Where its grip is, laid down or up under his arm (his own space).
func _grip(up: float) -> Vector3:
	return Vector3(-0.235, 0.335, 0.115).lerp(Vector3(-0.255, 0.50, 0.215), TrooperRig.ease(up)) - Vector3(0, 0, 0.035) * _kick


func _holds_rifle(secs: float) -> void:
	man.hand("r", func() -> Array:
		var b := rig.global_basis.orthonormalized()
		var way := _points()
		var left := Vector3.UP.cross(way).normalized()
		var up := way.cross(left)
		if not down and man._seat_w.at.x < 0.5:
			# (standing: it hangs in his hand)
			return [rig.global_transform * Vector3(-0.27, 0.80, 0.16), b * Vector3(0.10, -0.62, 0.62), b * Vector3(1, 0, 0), 0.85, Vector3(-0.8, -0.1, -0.7)]
		return [rig.global_transform * _grip(_up), b * (way * 0.93 - up * 0.36).normalized(), b * left, 0.85, Vector3(-0.72, -0.35, -0.72)], secs)


## (After his arms are where they go: it is wherever his hand has it.)
func _rifle() -> void:
	if not rig.armed or rig.slung > 0.0 or rig.gun_node() == null:
		return
	var standing := 1.0 - clampf(man._seat_w.at.x, 0.0, 1.0)
	rig.one_hand = _points().slerp(Vector3(0.12, -0.80, 0.58).normalized(), standing)
	rig.one_hand_w = man._w.at.x
	rig.gun_follow()


# ================================================================ his leg

func _wound() -> Vector3:
	return man.on_him("pelvis", Vector3(0.12, 0.55, 0.12)) if not man.seen.has("l_knee") else (man.seen.l_hip as Vector3).lerp(man.seen.l_knee, CUT)


func _on_the_cut(secs: float) -> void:
	man.hand("l", func() -> Array:
		var knee: Vector3 = man.seen.get("l_knee", rig.global_position + Vector3(0, 0.5, 0))
		var hip: Vector3 = man.seen.get("l_hip", rig.global_position + Vector3(0, 0.95, 0))
		var b := rig.global_basis.orthonormalized()
		var way := (knee - hip).normalized()
		# (out of his thigh: the front of it, as it lies)
		var out := (b * Vector3(0.15, 0.55, 0.80)).slide(way).normalized()
		return [hip.lerp(knee, CUT) + out * 0.092, (way * 0.55 - b.x * 0.80).normalized(), -out, 0.42, Vector3(0.95, -0.25, -0.30)], secs, Vector3(0.05, 0.02, 0.05))


func _sees() -> Vector3:
	if _aims:
		return _aim
	return look_at.call() if look_at.is_valid() else rig.global_transform * Vector3(-0.4, 1.25, 4.0)


## A field dressing round that thigh, over the plate, wound tight by the man
## himself: once the fight is over.
static func dressing(r: TrooperRig) -> void:
	const TURNS := 5.4
	const SEGS := 36
	const LONG := 0.150                       # up and down his thigh
	# across the strip: where, how far off, which way it looks, how dark
	const ACROSS := [[-0.5, 0.001, -0.7, 0.45], [-0.38, 0.003, -0.3, 0.85], [0.0, 0.005, 0.0, 1.0], [0.4, 0.008, 0.3, 0.95], [0.5, 0.007, 0.9, 0.62]]
	var sk := r.skeleton()
	var thigh: int = r._bone["l_thigh"]
	var to_rig := r.global_transform.affine_inverse() * sk.global_transform
	var hip := to_rig * sk.get_bone_global_rest(thigh).origin
	var knee := to_rig * sk.get_bone_global_rest(r._bone["l_calf"]).origin
	var down_ := (knee - hip).normalized()
	var x := down_.cross(Vector3.BACK).normalized()
	var z := x.cross(down_)
	# How thick he is there, all the way round: what he wears on it and all.
	var mid := hip.lerp(knee, CUT + 0.03)
	var round := PackedFloat32Array()
	round.resize(SEGS)
	for p in WornRoom.of_him(r, ["L_Thigh"]):
		var o := p - mid
		if absf(o.dot(down_)) < LONG * 0.55:
			var k := posmod(roundi(atan2(o.dot(z), o.dot(x)) / TAU * SEGS), SEGS)
			round[k] = maxf(round[k], Vector2(o.dot(x), o.dot(z)).length())
	# (a strip lies from one high spot to the next, not down in between)
	for pass_i in SEGS:
		for k in SEGS:
			var a := Vector2.from_angle(TAU * (k - 1) / SEGS) * round[posmod(k - 1, SEGS)]
			var b := Vector2.from_angle(TAU * (k + 1) / SEGS) * round[(k + 1) % SEGS]
			round[k] = maxf(round[k], ((a + b) * 0.5).length())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(TURNS * SEGS)
	var wide := LONG / TURNS * 1.9
	var row := ACROSS.size()
	for i in n + 1:
		var ang := TAU * i / SEGS
		var dir := x * cos(ang) + z * sin(ang)
		var at := lerpf(-0.5, 0.5, float(i) / n) * (LONG - wide) + 0.005 * sin(ang * 0.41 + 1.0) + 0.004 * sin(ang + 0.7)
		var far := round[i % SEGS] + 0.004 + 0.004 * sin(PI * i / n)
		for e: Array in ACROSS:
			st.set_color(Color.WHITE * float(e[3]))
			st.set_uv(Vector2(ang * 0.55, float(e[0]) * 0.22))
			st.set_normal((dir + down_ * float(e[2])).normalized())
			st.add_vertex(mid + dir * (far + float(e[1])) + down_ * (at + wide * float(e[0])))
	for i in n:
		for j in row - 1:
			for v: int in [0, row, 1, 1, row, row + 1]:
				st.add_index(i * row + j + v)
	st.generate_tangents()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("8f8674")
	cloth.vertex_color_use_as_albedo = true
	cloth.normal_enabled = true
	cloth.normal_texture = load("res://assets/ship/bed_linen_n.jpg")
	cloth.normal_scale = 0.8
	cloth.roughness = 1.0
	cloth.metallic_specular = 0.1
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := MeshInstance3D.new()
	strip.mesh = st.commit()
	strip.material_override = cloth
	var on := BoneAttachment3D.new()
	on.bone_idx = thigh
	sk.add_child(on)
	on.add_child(strip)
	strip.transform = sk.get_bone_global_rest(thigh).affine_inverse() * to_rig.affine_inverse()
