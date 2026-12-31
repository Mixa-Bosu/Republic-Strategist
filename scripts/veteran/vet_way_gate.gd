class_name VetWayGate
extends RefCounted
## The two at the gate of the port and what they do there: one goes through a
## docker's papers, turns them the right way up and gives them back, the other
## one looks on; the bar goes up for the docker, and down again behind him.
## You see it from behind the cargo.
##
##   var g := VetWayGate.new(place, town)      (place.men has droid1, droid2 and docker from then on)
##   g.start("permits")   g.start("gate")      place.done says when they're through
##   g.tick(delta)
##
## Both have a blaster. The one who reads swings his onto his back for it.

const PERMITS := 11.4            # seconds
const LIFT := 2.6
const OPEN := 7.5                # how long the bar stays up
const SLING := 0.9               # seconds before he takes the papers

var place: LivePlace
var town: VetPortTown
var docker: VetFieldsMan
var one: DroidRig
var _stack: Node3D
var _gun: Node3D
var _run := {}
var _on_back := 0.0
var _circle := [Vector2.ZERO, 0.28]
var _gone := false


func _init(to: LivePlace, on: VetPortTown) -> void:
	place = to
	town = on
	for i in 2:
		var d := DroidRig.create(false)
		place.add_child(d)
		d.transform = place.marks["droid%d" % (i + 1)]
		place.men["droid%d" % (i + 1)] = d
		place.circles.append([Vector2(d.position.x, d.position.z), 0.34])
	one = place.men.droid1
	_gun = one._e5()
	place.add_child(_gun)
	_gun.visible = false
	VetPortAfter.on(one, _reads)
	var at: Transform3D = place.marks["docker"]
	var r := VetFolk.kind(place, at.origin, rad_to_deg(at.basis.get_euler().y), "docker", 1)
	docker = VetFieldsMan.new(r, town.floor_at)
	docker.gait = "heavy"
	docker.pace = 1.12
	docker.play("gest/idle_neutral", 0.0)
	docker.look(one.position + Vector3(0, 1.6, 0))
	_circle[0] = Vector2(r.position.x, r.position.z)
	place.movers.append(_circle)
	_papers()


func start(what: String) -> void:
	_run[what] = 0.0
	if what == "gate":
		Sfx.play_at("servo_turn", town.arm, 0.0, 0.0, 0.8)


func tick(delta: float) -> void:
	for k: String in _run.keys():
		_run[k] += delta
		if k == "permits":
			_go_permits(_run[k])
		else:
			_go_gate(_run[k], delta)
	if _gone:
		return
	docker.tick(delta)
	_circle[0] = Vector2(docker.at().x, docker.at().z)
	if docker.at().z < -95.0 and not docker.busy() and not _seen():
		# (home, or wherever dockers go)
		_gone = true
		_circle[1] = 0.0
		var life: VetPortLife = place.get("life")
		if life != null:
			life.others.erase(docker.rig)         # (nobody steps aside for him any more)
		docker.rig.queue_free()


## Would you see him go?
func _seen() -> bool:
	var c := place.get_viewport().get_camera_3d() if place.is_inside_tree() else null
	var at := docker.rig.global_position + Vector3(0, 1.0, 0)
	return c != null and c.global_position.distance_to(at) < 75.0 and c.is_position_in_frustum(at)


func _papers() -> void:
	_stack = Node3D.new()
	_stack.name = "Permits"
	place.add_child(_stack)
	var s := VetPortPile.new()
	var blue := VetPortKit.paint("8fb4cc", 0.7)
	for i in 3:
		var y := -0.0022 * i
		s.box(Vector3(0.15, 0.215, 0.0016), Vector3(0.004 * i, 0.003 * i, y), VetPortKit.PAPER if i else VetPortKit.paint("e9e2cd", 0.8), Vector3(0, 0, i * 1.6), 0.0)
	# (the back is what you see of them: a crest, a bar, a line that says which way is up)
	s.box(Vector3(0.13, 0.024, 0.0006), Vector3(0, 0.084, -0.0058), VetPortKit.paint("2f5f86", 0.7), Vector3.ZERO, 0.0)
	s.box(Vector3(0.05, 0.062, 0.0006), Vector3(-0.036, 0.022, 0.0012), blue, Vector3.ZERO, 0.0)
	for i in 5:
		s.box(Vector3(0.056 if i % 2 else 0.044, 0.004, 0.0006), Vector3(0.035, 0.044 - i * 0.011, 0.0012), VetPortKit.DARK, Vector3.ZERO, 0.0)
	s.box(Vector3(0.13, 0.02, 0.0006), Vector3(0, 0.084, 0.0012), VetPortKit.paint("2f5f86", 0.7), Vector3.ZERO, 0.0)
	s.commit(_stack, VetPortKit.own(0.05), true, "Papers")
	VetKit.words(_stack, "PERMIT", Vector3(0, 0.02, -0.0062), 180, 0.00055, Color("26475f"), 48, 0.8)
	VetKit.words(_stack, "3", Vector3(0, -0.055, -0.0062), 180, 0.0009, Color("a83a28"), 48, 0.8)
	_stack.visible = false


func _go_permits(t: float) -> void:
	if t < 0.05:
		# the docker holds them out, and has them back at the end
		docker.hand("r", _holds_out, 0.7)
	if t > SLING + 1.15 and t < SLING + 1.2:
		docker.let_go("r", 0.8)
	if t > SLING + 7.4 and t < SLING + 7.45:
		docker.hand("r", _holds_out, 0.7)
	if t > SLING + 8.75 and t < SLING + 8.8:
		docker.let_go("r", 0.7)
	if t > PERMITS:
		_stack.visible = false
		_run.erase("permits")
		place.done.emit("permits")


## Where the docker's hand is when he gives them, or gets them back.
func _yours() -> Transform3D:
	var g := docker.rig.global_transform
	return Transform3D(g.basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-62)), g * (Vector3(-0.10, 1.17, 0.44) * docker.rig.size()))


func _holds_out() -> Array:
	var x := _yours()
	var b := docker.rig.global_basis.orthonormalized()
	return [x.origin - b * Vector3(0.02, 0.025, 0.085), b * Vector3(0.12, 0.1, 1.0).normalized(), b * Vector3(0.1, 1.0, -0.12).normalized(), Vector3(-0.5, -0.8, -0.2), 0.42]


## The papers in the droid's hand, and the hand under them. He gets them from
## the docker, reads them upside down, turns them round, reads them again and
## gives them back.
func _reads(delta: float) -> void:
	var d := one
	if d._sk == null:
		return
	var t := float(_run.get("permits", -1.0))
	var A := VetPortAfter
	_on_back = A.ease_(t, 0.1, 0.85) * (1.0 - A.ease_(t, PERMITS - 1.2, PERMITS - 0.35)) if t >= 0.0 else 0.0
	var to_rig := d.global_transform.affine_inverse() * d._sk.global_transform
	if _on_back <= 0.001:
		_gun.visible = false
		d._gun.visible = true
		return
	# His blaster, from his hands to his back. (His clip has him stand sideways
	# for it: without it he stands straight.)
	var spine := d._sk.find_bone("ValveBiped.Bip01_Spine")
	if spine != -1:
		var across := to_rig.basis * (d._sk.get_bone_global_pose(d._arm_l[0]).origin - d._sk.get_bone_global_pose(d._arm_r[0]).origin)
		var off := atan2(-across.z, across.x)
		var b := d._sk.get_bone_global_pose(spine).basis.orthonormalized()
		var up_ := (to_rig.basis.inverse() * Vector3.UP).normalized()
		BodyLayer._set_global(d._sk, spine, (Basis(up_, -off * 0.85 * _on_back) * b).get_rotation_quaternion())
	var held_at: Transform3D = d._gun.transform
	var back := Transform3D(Basis(Vector3(0.95, 0.30, 0), Vector3(0, 0, -1), Vector3(-0.30, 0.95, 0)).orthonormalized(), Vector3(0.0, 1.27, -0.20))
	var mid := held_at.origin.lerp(back.origin, _on_back) + Vector3(-0.34, 0.10, 0.05) * sin(PI * _on_back)
	var lies := Transform3D(Basis(held_at.basis.orthonormalized().get_rotation_quaternion().slerp(back.basis.orthonormalized().get_rotation_quaternion(), _on_back)), mid)
	_gun.visible = true
	d._gun.visible = false
	_gun.global_transform = d.global_transform * Transform3D(lies.basis.scaled(held_at.basis.get_scale()), lies.origin)
	var g_w := 1.0 - smoothstep(0.55, 0.95, _on_back)
	t -= SLING
	var inv := d.global_transform.affine_inverse()
	var y := inv * _yours()
	var give := y.origin
	var read := Vector3(-0.035, 1.30, 0.37)
	var got := A.ease_(t, 0.35, 0.95)
	var up := A.ease_(t, 1.0, 1.8) * (1.0 - A.ease_(t, 7.0, 7.7))
	var gone := A.ease_(t, 8.0, 8.55)
	var reach := Vector3(clampf(give.x * 0.6, -0.22, 0.22), 1.16, 0.52)
	var at := reach.lerp(read, up)
	at.y += 0.006 * sin(t * 2.3) * up
	var tip := lerpf(-52.0, -14.0, up)
	var spin := 180.0 * (1.0 - A.ease_(t, 3.7, 5.2))        # upside down until then
	var lean := 5.0 * sin(t * 1.3) * up
	var face := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(tip))
	var card := Transform3D(face * Basis(Vector3.BACK, deg_to_rad(spin + lean)), at)
	var held := card
	if got < 1.0 or gone > 0.0:
		var k := (1.0 - got) if got < 1.0 else gone
		card = Transform3D(card.basis.orthonormalized().slerp(y.basis.orthonormalized(), k), card.origin.lerp(give, k))
	var out := A.ease_(t, -0.95, -0.25)                      # (out of the docker's coat, and into it again)
	var away := A.ease_(t, 8.7, 9.4)
	_stack.visible = t > -0.9 and t < 9.35
	var g := d.global_transform * card
	if out < 1.0 or away > 0.0:
		var k := minf(out, 1.0 - away)
		var coat := docker.rig.global_transform * Vector3(-0.12, 1.0, 0.16)
		g.origin = coat.lerp(g.origin, k)
	_stack.global_transform = g
	# His right hand holds the edge that is down when he gets them, and goes
	# round with it; his left one takes over at the bottom.
	var w := A.ease_(t, 0.0, 0.7) * (1.0 - A.ease_(t, 8.3, 8.9))
	var a := deg_to_rad(180.0 - spin)
	var rim := face * Vector3(sin(a) * -0.085, -cos(a) * 0.112, 0.0)
	var n := face * Vector3(0, 0, -1)                       # towards the docker
	var grip := inv * _gun.global_transform * DroidRig.E5_GRIP
	var free_r := Vector3(-0.24, 1.0, 0.2).lerp(grip, g_w)
	var r_at := free_r.lerp(held.origin + rim, w)
	_hand(d, to_rig, "R", r_at, (n * 0.25 - rim.normalized() * 0.9 + Vector3(0.25, 0, 0)).normalized(), n, maxf(w, maxf(g_w, 0.75)))
	var l_w := A.ease_(t, 4.5, 5.3) * (1.0 - A.ease_(t, 8.1, 8.8))
	var l_near := A.ease_(t, 2.9, 3.6) * (1.0 - A.ease_(t, 8.1, 8.8))
	var l_edge := face * Vector3(0.082, -0.03 - 0.075 * l_w, 0.0)
	var free_l := Vector3(0.24, 0.98, 0.16)
	_hand(d, to_rig, "L", free_l.lerp(held.origin + l_edge, l_near), (n * 0.25 + Vector3(-0.6, 0.55, 0)).normalized(), n, _on_back)
	# He looks from the one line to the next, puts his head on one side, and
	# shows it to the other one.
	var head := d._sk.find_bone("ValveBiped.Bip01_Head1")
	if head != -1:
		var nod := 14.0 * up + 4.0 * sin(t * 1.9) * up
		var side := 13.0 * A.hump(t, 2.6, 3.2, 4.4, 5.0) - 9.0 * A.hump(t, 5.6, 6.1, 6.6, 7.0)
		var q := Quaternion(Vector3.RIGHT, deg_to_rad(nod)) * Quaternion(Vector3.BACK, deg_to_rad(side))
		var h := to_rig * d._sk.get_bone_global_pose(head)
		BodyLayer._set_global(d._sk, head, (to_rig.basis.orthonormalized().inverse() * Basis(q) * h.basis.orthonormalized()).get_rotation_quaternion())


func _hand(d: DroidRig, to_rig: Transform3D, s: String, at: Vector3, fingers: Vector3, back: Vector3, w: float) -> void:
	if w <= 0.001:
		return
	var arm: Array = d._arm_r if s == "R" else d._arm_l
	var hand := d._hand_r if s == "R" else d._hand_l
	var keep := {}
	for i in [arm[0], arm[1], hand]:
		keep[i] = d._sk.get_bone_pose_rotation(i)
	d._grasp(to_rig, arm, hand, at, Basis(fingers, back, Vector3.ZERO), s, [[30.0, 70.0, 95.0], [34.0, 76.0, 100.0]])
	if w < 0.999:
		for i in keep:
			d._sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(d._sk.get_bone_pose_rotation(i), w))


func _go_gate(t: float, delta: float) -> void:
	var u := VetPortAfter.ease_(t, 0.15, LIFT - 0.25) * (1.0 - VetPortAfter.ease_(t, OPEN, OPEN + LIFT))
	# (it bounces once on its stop)
	var k := u + 0.012 * sin((t - LIFT + 0.3) * 16.0) * exp(-(t - LIFT + 0.3) * 6.0) * float(t > LIFT - 0.3 and t < LIFT + 1.0)
	town.raise_arm(k)
	if t >= 1.7 and t - delta < 1.7:
		docker.look(Vector3.INF)
		docker.go([Vector3(0.7, 0, -36.6), Vector3(0.9, 0, -39.5), Vector3(1.0, 0, -47.0), Vector3(3.9, 0, -49.6), Vector3(4.28, 0, -52.0), Vector3(4.3, 0, -56.4), Vector3(3.8, 0, -59.4), Vector3(4.3, 0, -63.0), Vector3(4.24, 0, -71.6), Vector3(4.28, 0, -97.6)], PI / 2.0)
	if t >= OPEN and t - delta < OPEN:
		Sfx.play_at("servo_turn", town.arm, -3.0, 0.0, 0.74)
	if t >= LIFT + 0.5 and t - delta < LIFT + 0.5:
		place.done.emit("gate")
	if t > OPEN + LIFT + 0.5:
		town.raise_arm(0.0)
		_run.erase("gate")
