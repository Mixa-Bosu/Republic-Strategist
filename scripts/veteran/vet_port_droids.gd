class_name VetPortDroids
extends RefCounted
## The droids that go about in the town: a gonk that waddles along behind
## nobody in particular, astromechs that roll, stop and look, a mouse droid that
## keeps to the foot of the wall, and those that stand by a shop and wait. They
## stop for whoever is in their way, and nobody can walk through them.
##
##   var d := VetPortDroids.new(life)
##   d.add("gonk", [[at, seconds he stops there], ...])      # there and back, for ever
##   d.wait("pit_droid", at, yaw)                            # stands, and turns a little now and then
##   d.tick(delta, eye)                                      # (VetPortLife does)

const HOW := {"gonk": {"fast": 0.42, "turns": 1.3, "r": 0.34}, "astromech": {"fast": 0.85, "turns": 2.2, "r": 0.32}, "astromech_b": {"fast": 0.8, "turns": 2.0, "r": 0.32},
	"mouse_droid": {"fast": 1.7, "turns": 5.0, "r": 0.2}, "pit_droid": {"fast": 0.6, "turns": 2.0, "r": 0.28}}

class One:
	var node: Node3D             # where it is
	var body: Node3D             # and what sways on it
	var head: Node3D             # an astromech's dome
	var legs: Array = []         # a gonk's two
	var look := 0.0
	var kind := ""
	var way: Array = []          # [[place, seconds], ...]
	var next := 1
	var back := false
	var rest := 0.0
	var speed := 0.0
	var yaw := 0.0
	var step := 0.0
	var circle: Array = []
	var home := 0.0
	var turn := 0.0
	var turn_in := 3.0

var life: VetPortLife
var all: Array[One] = []
var _rng := RandomNumberGenerator.new()


func _init(of: VetPortLife) -> void:
	life = of
	_rng.seed = 5


func _new(kind: String, at: Vector3, yaw: float) -> One:
	var o := One.new()
	o.kind = kind
	o.node = Node3D.new()
	o.node.name = "Droid_" + kind
	o.node.set_meta("kind", kind)
	life.place.add_child(o.node)
	if kind == "gonk":
		o.body = VetProps.put(o.node, "gonk_body", Vector3.ZERO)
		o.legs = [VetProps.put(o.node, "gonk_leg_l", Vector3.ZERO), VetProps.put(o.node, "gonk_leg_r", Vector3.ZERO)]
	elif kind == "astromech":
		o.body = VetProps.put(o.node, "astromech_body", Vector3.ZERO)
		o.head = VetProps.put(o.body, "astromech_head", Vector3.ZERO)
	else:
		o.body = VetProps.put(o.node, kind, Vector3.ZERO)
	for g: GeometryInstance3D in o.node.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 40.0
		if kind == "astromech_b":        # (it came out of the box yesterday: ten years of this street on it)
			for m: MeshInstance3D in [g] if g is MeshInstance3D else []:
				for k in m.mesh.get_surface_count():
					var paint_ := m.get_active_material(k)
					if paint_ is BaseMaterial3D:
						var worn := paint_.duplicate() as BaseMaterial3D
						worn.albedo_color = worn.albedo_color * Color(0.74, 0.7, 0.64)
						m.set_surface_override_material(k, worn)
						if m.material_override != null:
							m.material_override = worn
	o.yaw = yaw
	o.home = yaw
	o.node.position = Vector3(at.x, life.ground(at), at.z)
	o.node.rotation.y = yaw
	o.circle = [Vector2(at.x, at.z), float(HOW[kind].r)]
	(life.place as LivePlace).movers.append(o.circle)
	all.append(o)
	return o


func add(kind: String, way: Array) -> Node3D:
	var a: Vector3 = way[0][0]
	var b: Vector3 = way[1][0]
	var o := _new(kind, a, atan2(b.x - a.x, b.z - a.z))
	o.way = way
	return o.node


func wait(kind: String, at: Vector3, yaw: float) -> Node3D:
	return _new(kind, at, deg_to_rad(yaw)).node


func tick(delta: float, eye: Vector3) -> void:
	for o in all:
		if o.node.position.distance_to(eye) > 44.0 and o.way.is_empty():
			continue
		if o.head != null:           # (it looks about while it stands, and ahead while it rolls)
			o.turn_in -= delta
			if o.turn_in < 0.0:
				o.turn_in = _rng.randf_range(1.2, 4.0)
				o.look = _rng.randf_range(-1.5, 1.5) if o.speed < 0.1 else 0.0
			o.head.rotation.y = rotate_toward(o.head.rotation.y, o.look, delta * 2.6)
		if o.way.is_empty():
			# (it looks one way, and after a while another)
			o.turn_in -= delta
			if o.turn_in < 0.0:
				o.turn_in = _rng.randf_range(3.0, 9.0)
				o.turn = _rng.randf_range(-0.5, 0.5)
			o.yaw = rotate_toward(o.yaw, o.home + o.turn, delta * 0.9)
			o.node.rotation.y = o.yaw
			continue
		_go(o, delta, eye)


func _go(o: One, delta: float, eye: Vector3) -> void:
	var how: Dictionary = HOW[o.kind]
	var to: Vector3 = o.way[o.next][0]
	var d := (to - o.node.position) * Vector3(1, 0, 1)
	var want := 0.0
	if o.rest > 0.0:
		o.rest -= delta
	elif d.length() < 0.08:
		o.rest = float(o.way[o.next][1])
		if o.next + 1 >= o.way.size():
			o.back = true
		elif o.next == 0:
			o.back = false
		o.next += -1 if o.back else 1
	else:
		var aim := atan2(d.x, d.z)
		var off := absf(angle_difference(o.yaw, aim))
		o.yaw = rotate_toward(o.yaw, aim, delta * float(how.turns))
		# (on the spot first, then off)
		want = 0.0 if off > 0.5 else minf(float(how.fast), 0.12 + d.length() * 1.6)
		if _somebody(o, eye):
			want = 0.0
	o.speed = move_toward(o.speed, want, delta * (2.4 if want < o.speed else 1.0) * float(how.fast) * 1.6)
	var ahead := Vector3(sin(o.yaw), 0, cos(o.yaw))
	var p := o.node.position + ahead * minf(o.speed * delta, d.length())
	p.y = lerpf(o.node.position.y, life.ground(p), 1.0 - exp(-10.0 * delta))
	o.node.position = p
	o.node.rotation.y = o.yaw
	o.circle[0] = Vector2(p.x, p.z)
	match o.kind:
		"gonk":
			# from one box foot to the other
			# (a step is a fifth of a metre; the leg that stands goes back under it as fast as it gets on)
			o.step = fposmod(o.step + o.speed * delta / 0.4, 1.0)
			var u := sin(o.step * TAU)
			var k := clampf(o.speed / 0.25, 0.0, 1.0)
			o.body.rotation = Vector3(0.0, 0.05 * u * k, 0.075 * u * k)
			o.body.position = Vector3(-0.012 * u * k, 0.014 * absf(u) * k, 0)
			for i in 2:
				var v := fposmod(o.step + 0.5 * i, 1.0)
				var ahead_ := lerpf(0.1, -0.1, v / 0.5) if v < 0.5 else lerpf(-0.1, 0.1, smoothstep(0.0, 1.0, (v - 0.5) / 0.5))
				(o.legs[i] as Node3D).position = Vector3(0, 0.05 * sin(PI * (v - 0.5) / 0.5) * k if v > 0.5 else 0.0, ahead_ * k)
		"mouse_droid":
			o.body.position.y = 0.004 * sin(o.node.position.x * 30.0 + o.node.position.z * 34.0) * clampf(o.speed, 0.0, 1.0)
		_:
			# it leans into its start and its stop, and feels every joint in the paving
			o.body.rotation.x = lerpf(o.body.rotation.x, clampf((want - o.speed) * 0.10, -0.07, 0.07), 1.0 - exp(-5.0 * delta))
			o.body.position.y = 0.003 * sin((o.node.position.x + o.node.position.z) * 21.0) * clampf(o.speed, 0.0, 1.0)


## Is anybody right in front of it?
func _somebody(o: One, eye: Vector3) -> bool:
	var ahead := Vector3(sin(o.yaw), 0, cos(o.yaw))
	var near: Array = [[eye, 0.3]]
	for r: Node3D in life.others:
		near.append([r.position, 0.26])
	for m in life.men:
		near.append([m.rig.position, m.wide])
	for q in all:
		if q != o:
			near.append([q.node.position, float(q.circle[1])])
	for e: Array in near:
		var d := ((e[0] as Vector3) - o.node.position) * Vector3(1, 0, 1)
		var f := d.dot(ahead)
		if f > 0.0 and f < float(o.circle[1]) + float(e[1]) + 0.35 and absf(d.cross(ahead).y) < float(o.circle[1]) + float(e[1]) + 0.05 and absf((e[0] as Vector3).y - o.node.position.y) < 3.0:
			return true
	return false
