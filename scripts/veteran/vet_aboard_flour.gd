class_name VetAboardFlour
extends Node3D
## Three days of dumplings (story/veteran/flour.txt): a sack of Stew's flour on
## a crate, and Chime, who throws it by the handful over the two you take along.
## They come out of it white, and it hangs in the air for a good while.

signal over

const DUSTY := 0.52            # how white they stay: as on Christophsis (VetMen), a little fresher
const MOUTH := 0.47            # from the sack's foot to where a hand goes in

var acts: ShipActs
var sack: Node3D
var haze: VetHaze
var white := {}                # man's id -> [materials, how white now, wanted]
var _clouds: Array = []        # [the puffs, seconds]
var _floor: MeshInstance3D
var _floor_k := 0.0
var _floor_to := 0.0
var _hang := 0.0


## `at`: where the sack stands (on something); `mid`: the middle of where they do.
static func make(up: Node3D, a: ShipActs, at: Transform3D, mid: Vector3) -> VetAboardFlour:
	var f := VetAboardFlour.new()
	f.name = "FlourOverThem"
	f.acts = a
	up.add_child(f)
	f.sack = VetAboardThings.sack()
	f.add_child(f.sack)
	f.sack.transform = at
	f.haze = VetHaze.make(f, AABB(mid + Vector3(-2.3, 0.0, -2.0), Vector3(4.6, 2.7, 4.0)), 60, 1.5, Color("c4bfb4"), 0.10)
	f.haze.flow = Vector3(0.05, -0.02, 0.03)
	f.haze.edge = Vector3(1.1, 0.8, 1.1)
	f.haze.level = 0.0
	f.haze.visible = false
	f._floor = VetAboardThings.on_floor(f, mid, Vector2(3.8, 3.2))
	return f


func tick(delta: float) -> void:
	for c in _clouds.duplicate():
		c[1] = float(c[1]) + delta
		(c[0].material_override as ShaderMaterial).set_shader_parameter("t", c[1])
		if float(c[1]) > 9.0:
			_clouds.erase(c)
			(c[0] as Node).queue_free()
	for id in white:
		var w: Array = white[id]
		if w[1] != w[2]:
			w[1] = move_toward(w[1], w[2], delta * 0.55)
			for m: ShaderMaterial in w[0]:
				m.set_shader_parameter("k", w[1])
	if _floor_k != _floor_to:
		_floor_k = move_toward(_floor_k, _floor_to, delta * 0.35)
		(_floor.material_override as ShaderMaterial).set_shader_parameter("k", _floor_k)
	if haze.visible:
		haze.level = lerpf(haze.level, _hang, 1.0 - exp(-0.8 * delta))
		_hang = maxf(0.34, _hang - delta * 0.035)
		haze.tick(delta)


## He gets white, as far as `to`.
func dust(id: String, to: float) -> void:
	var m := acts.man(id)
	if m == null or m.man == null:
		return
	if not white.has(id):
		VetMen.flour(m.rig, 0.001)
		var mats := []
		for x: MeshInstance3D in m.rig.find_children("*", "MeshInstance3D", true, false):
			if x.mesh == null:
				continue
			for i in x.mesh.get_surface_count():
				var o := x.get_surface_override_material(i)
				if o != null and o.next_pass is ShaderMaterial and (o.next_pass as ShaderMaterial).get_shader_parameter("sc") != null:
					mats.append(o.next_pass)
		white[id] = [mats, 0.0, 0.0]
	white[id][2] = maxf(white[id][2], to)


## All of it, as if it had been done (the scene is over before it began).
func done_already(ids: Array) -> void:
	for id in ids:
		dust(id, DUSTY)
	_floor_to = 0.8


## One handful: into the sack, back by his hip, and up and out at him. The way
## his hand goes is one line, so nothing in it stops.
func _throw(by: String, at: Vector3, hard := 1.0) -> void:
	var m := acts.man(by)
	var h := ShipHands.of(m)
	var start := acts.t
	var into := sack.global_transform * Vector3(0, MOUTH, 0)
	var way := func() -> Vector3:
		var to := m.rig.global_transform.affine_inverse() * at
		return Vector3(clampf(to.x, -0.6, 0.6), 0.0, maxf(to.z, 0.4)).normalized()
	# [seconds, where his palm is, which way his fingers point, which way his palm faces, how shut]
	var line := func(t: float) -> Array:
		var s := m.rig.global_transform.affine_inverse() * into
		var w: Vector3 = way.call()
		var keys := [
			[0.0, s + Vector3(0, 0.16, 0), Vector3(0.05, -0.75, 0.6), Vector3(0.95, 0.0, 0.1), 0.2],
			[0.48, s + Vector3(0, -0.04, 0), Vector3(0.05, -0.90, 0.42), Vector3(0.7, 0.2, 0.55), 0.35],
			[0.76, s + Vector3(-0.02, 0.16, -0.06), Vector3(0.0, -0.75, 0.55), Vector3(0.75, 0.35, 0.45), 0.7],
			[1.14, Vector3(-0.38, 0.95, -0.10), Vector3(0.0, -0.95, -0.25), Vector3(0.7, -0.15, 0.6), 0.7],
			[1.44, w * 0.50 + Vector3(-0.17, 1.26, 0.02), w + Vector3(0, 0.45, 0), Vector3(0.6, 0.7, -0.3), 0.3],
			[1.68, w * 0.50 + Vector3(-0.10, 1.48, 0.0), w * 0.8 + Vector3(0.05, 0.75, 0), Vector3(0.75, 0.4, -0.4), 0.05],
			[2.24, w * 0.32 + Vector3(-0.15, 1.05, 0.04), w + Vector3(0.1, -0.35, 0), Vector3(0.95, 0.05, 0.0), 0.2]]
		var i := 0
		while i < keys.size() - 2 and t > float(keys[i + 1][0]):
			i += 1
		var u := clampf((t - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0])), 0.0, 1.0)
		var out := []
		for k in [1, 2, 3]:
			var p1: Vector3 = keys[i][k]
			var p2: Vector3 = keys[i + 1][k]
			var p0: Vector3 = keys[maxi(i - 1, 0)][k]
			var p3: Vector3 = keys[mini(i + 2, keys.size() - 1)][k]
			var v := p1.cubic_interpolate_in_time(p2, p0, p3, u, float(keys[i + 1][0]) - float(keys[i][0]),
				float(keys[maxi(i - 1, 0)][0]) - float(keys[i][0]) - (0.2 if i == 0 else 0.0), float(keys[mini(i + 2, keys.size() - 1)][0]) - float(keys[i][0]) + (0.2 if i + 2 >= keys.size() else 0.0))
			out.append(v if k == 1 else v.normalized())
		out.append(lerpf(keys[i][4], keys[i + 1][4], u))
		return out
	h.to("r", "throw%d" % int(start * 10.0), func(): return line.call(acts.t - start), 0.36, Vector3(0.45, -0.55, -0.9))
	var low := clampf(1.18 - (into.y - m.rig.global_position.y), 0.0, 0.5)
	h.lean = 8.0 + 68.0 * low
	h.sink = 0.22 * low
	h.turn = 4.0
	m.look = into
	await acts.wait(0.60)
	h.lean = 9.0
	h.sink = 0.0
	h.turn = -16.0
	m.look = at
	await acts.wait(0.51)
	h.lean = -2.0
	h.turn = 11.0
	await acts.wait(0.33)
	var from := (h.seen.get("r", h.palm("r")) as Transform3D).origin
	var to := at - from
	_clouds.append([VetAboardThings.thrown(self, from, to.normalized() + Vector3(0, 0.10, 0), 2.6 + 1.5 * to.length() * hard, 96, 0.72), 0.0])
	Sfx.play_at("job_cloth", sack, -6.0)
	await acts.wait(0.5)
	h.lean = 0.0
	h.turn = 0.0


## What bursts on him: slower and wider, all round.
func _burst(at: Vector3, many := 84) -> void:
	_clouds.append([VetAboardThings.thrown(self, at, Vector3(0.1, 0.35, 0.2), 1.15, many, 0.60, 8.5), 0.0])


func throw(by: String, first: String, second: String) -> void:
	var a := acts.man(first)
	var b := acts.man(second)
	var who := acts.man(by)
	if who == null or (a == null and b == null):
		over.emit()
		return
	haze.visible = true
	# (his arms down for it: one that stays folded has nothing to lie on)
	var stood := who.pose
	who.holds("unarmed_idle")
	var n := 0
	for e in [[a, first], [b, second], [a, first], [b, second]]:
		var m: LiveMan = e[0]
		if m == null:
			continue
		var at := m.rig.global_position + Vector3(0, [1.45, 1.35, 1.6, 1.62][n], 0)
		_throw(by, at)
		await acts.wait(1.44 + 0.16)
		_burst(at + (who.rig.global_position - m.rig.global_position).normalized() * 0.28)
		dust(e[1], [0.34, 0.34, DUSTY, DUSTY][n])
		_floor_to = [0.25, 0.5, 0.65, 0.85][n]
		_hang = [0.35, 0.6, 0.8, 0.95][n]
		# (it isn't every day somebody does that to you)
		if n == 0:
			m.once("gest/look_away", 1.15)
		elif n == 1:
			m.once("gest/annoyed_shake")
		elif n == 2:
			m.once("gest/hands_forward", 1.1)
		n += 1
		await acts.wait(0.72)
	await acts.wait(0.5)
	ShipHands.of(who).free_up("r")
	who.look = null
	if who.pose == "unarmed_idle":
		who.holds(stood)
	over.emit()
