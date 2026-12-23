class_name FieldLights
extends Node3D
## The lights of a night fight, and lightning in a storm (v0.105; FieldAir has
## the rules): lamps on the field, hand flares burning on the ground, and the
## lamp every clone wears on his helmet, which is only for show.

const LAMP := Color(1.0, 0.88, 0.68)
const BURN := Color(1.0, 0.56, 0.32)
const TORCH := Color(0.80, 0.90, 1.0)
const BRIGHT := 5.5
const HEAD := 2.95             # how high a lamp's heads are (metres)
const TORCHES := 8             # a mesh takes eight spotlights at most

static var _parts := {}

var view: BattleView
var _lamps: Array = []         # [{"rec" (FieldAir's), "node", "light", "glow": [material], "halo": [mesh], "t"}]
var _burning: Array = []       # [{"rec", "node", "light", "t", "gone"}]
var _torches := {}             # uid -> {"light", "u"}
var _air: FieldAir


func setup(of: BattleView, air: FieldAir) -> void:
	view = of
	_air = air
	name = "FieldLights"


# ================================================================ lamps

## A generator with a light mast on it, standing where a crate would.
func lamp(rec: Dictionary, turn: float) -> Node3D:
	var n := Node3D.new()
	n.rotation.y = turn
	n.set_meta("kind", "lamp")
	var shell := _mat("6d6047", 0.25, 0.62)
	var dark := _mat("2f2e2b", 0.35, 0.6)
	var steel := _mat("85837c", 0.5, 0.42)
	var mark := _mat("8f3a26", 0.15, 0.65)
	# The generator: a body on skids, its engine end, grilles, a tank on top.
	for z in [-0.34, 0.34]:
		_put(n, "skid", func(): return RadioPack.block(Vector3(1.34, 0.09, 0.12), 0.02), dark, Vector3(0, 0.07, z))
	_put(n, "body", func(): return RadioPack.block(Vector3(0.80, 0.70, 0.78), 0.045), shell, Vector3(-0.21, 0.47, 0))
	_put(n, "engine", func(): return RadioPack.block(Vector3(0.40, 0.56, 0.66), 0.05), dark, Vector3(0.40, 0.40, 0))
	_put(n, "lid", func(): return RadioPack.block(Vector3(0.86, 0.06, 0.84), 0.015), dark, Vector3(-0.21, 0.845, 0))
	_put(n, "band", func(): return RadioPack.block(Vector3(0.09, 0.705, 0.79), 0.012), mark, Vector3(-0.46, 0.47, 0))
	_put(n, "tank", func(): return RadioPack.tube(0.13, 0.54, 16), shell, Vector3(0.40, 0.78, 0), Vector3(90, 0, 0))
	for z in [-0.396, 0.396]:
		for i in 5:
			_put(n, "vent", func(): return RadioPack.block(Vector3(0.40, 0.025, 0.02), 0.004), steel, Vector3(-0.10, 0.26 + i * 0.075, z))
	_put(n, "panel", func(): return RadioPack.block(Vector3(0.26, 0.16, 0.02), 0.006), dark, Vector3(-0.10, 0.70, 0.398))
	var small := Models.glow(LAMP, 1.0)
	for i in 3:
		_put(n, "dial", func(): return RadioPack.tube(0.014, 0.012, 8), small, Vector3(-0.17 + i * 0.07, 0.72, 0.412), Vector3(90, 0, 0))
	# The mast, in three lengths, with a cable up it, and the bar of heads.
	var foot := Vector3(-0.42, 0.85, -0.24)
	var tall := HEAD - foot.y
	_put(n, "mast_a", func(): return RadioPack.tube(0.045, tall * 0.5, 12), steel, foot + Vector3(0, tall * 0.25, 0))
	_put(n, "mast_b", func(): return RadioPack.tube(0.032, tall * 0.56, 12), dark, foot + Vector3(0, tall * 0.72, 0))
	_put(n, "collar", func(): return RadioPack.tube(0.062, 0.07, 12), dark, foot + Vector3(0, tall * 0.5, 0))
	_put(n, "collar", func(): return RadioPack.tube(0.062, 0.07, 12), dark, foot + Vector3(0, 0.03, 0))
	_put(n, "bar", func(): return RadioPack.block(Vector3(0.96, 0.05, 0.05), 0.01), steel, foot + Vector3(0, tall, 0))
	var glow := Models.glow(LAMP, 1.0)
	var beam := BattleFx.paint("dot", Color(LAMP, 0.55), true)
	var haze := BattleFx.paint("dot", Color(LAMP, 0.10), true)
	var halos := []
	for s in [-1.0, 1.0]:
		var head := Node3D.new()
		n.add_child(head)
		head.position = foot + Vector3(s * 0.34, tall + 0.02, 0)
		head.rotation_degrees = Vector3(32, s * 62.0, 0)
		_put(head, "case", func(): return RadioPack.block(Vector3(0.36, 0.24, 0.13), 0.02), dark, Vector3(0, 0, -0.03))
		_put(head, "hood", func(): return RadioPack.block(Vector3(0.38, 0.02, 0.14), 0.005), dark, Vector3(0, 0.13, 0.05))
		for x in [-0.085, 0.085]:
			_put(head, "glass", func(): return RadioPack.block(Vector3(0.145, 0.19, 0.02), 0.006), glow, Vector3(x, 0, 0.04))
		var h := _card(0.95, beam)
		head.add_child(h)
		h.position = Vector3(0, 0, 0.10)
		halos.append(h)
	var big := _card(5.2, haze)
	n.add_child(big)
	big.position = foot + Vector3(0, tall - 0.25, 0)
	halos.append(big)
	var l := OmniLight3D.new()
	l.light_color = LAMP
	l.light_energy = BRIGHT
	l.omni_range = (FieldAir.LAMP_REACH + 1.6) * BattleView.CELL
	l.omni_attenuation = 0.85
	l.light_specular = 0.35
	l.shadow_enabled = false
	n.add_child(l)
	l.position = foot + Vector3(0.42, tall - 0.12, 0.24)
	_lamps.append({"rec": rec, "node": n, "light": l, "glow": [glow, small], "halo": halos, "t": randf() * 9.0, "on": true})
	return n


func _put(to: Node3D, what: String, make: Callable, m: Material, at: Vector3, turn := Vector3.ZERO) -> void:
	if not _parts.has(what):
		_parts[what] = make.call()
	RadioPack._add(to, _parts[what], m, at, turn)


static func _mat(col: String, metal: float, rough: float) -> StandardMaterial3D:
	return Models.mat(Color(col), metal, rough)


func _card(side: float, m: Material) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * side
	c.mesh = q
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


## A lamp goes out: shot by u, or ({}) switched off or cut. Returns how long
## it takes to show.
func out(rec: Dictionary, u: Dictionary) -> float:
	var i := _lamps.find_custom(func(o): return is_same(o.rec, rec))
	if i < 0 or not is_instance_valid(_lamps[i].node):
		return 0.0
	var l: Dictionary = _lamps[i]
	if u.is_empty():
		view.after(0.35, func():
			_dead(l)
			if is_instance_valid(l.light):
				Sfx.play_at("power_down", l.node, -9.0, 0.0, 1.5))
		return 0.6
	# He puts one shot into the heads.
	var at: Vector3 = (l.light as Node3D).global_position + Vector3(0, 0.15, 0)
	var f := view.fighter(u)
	var fake := {"t": {"uid": -7000 - i, "name": "Lamp"}, "cell": rec.cell, "hp": 1, "side": Game.CIS, "thing": true, "at": at}
	var lead := 0.35
	view.focus(rec.cell)
	if f != null:
		lead = f.aim(fake) + 0.3
	view.after(lead, func():
		var v: Dictionary = view._units[u.t.uid]
		if not is_instance_valid(v.rig):
			return
		if v.rig.has_method("recoil"):
			v.rig.recoil()
		var gun := view.gun_sound(u)
		Sfx.play_at(gun[0], v.node, gun[1])
		var from: Vector3 = v.rig.muzzle() if v.rig.has_method("muzzle") else v.node.position + Vector3(0, 1.2, 0)
		var way := (at - from).normalized()
		view.fx.muzzle(from, way, Color("4fc3ff"), 1.0)
		var fly: float = view.fx.bolt(from, at, Color("4fc3ff"), "armour", 1.0)
		view.after(maxf(fly, from.distance_to(at) / BattleFx.SPEED), func():
			if is_instance_valid(l.node):
				view.fx.sparks(at, (Vector3.UP - way).normalized(), 22, LAMP, 1.2)
				view.fx.crackle(at, 5, 0.5, Color(1.0, 0.85, 0.6))
				Sfx.play_at("lamp_break", l.node, 0.0, 0.05)
			_dead(l)))
	view.after(lead + 0.7, func():
		if f != null:
			f.stand_down()
			f.fired())
	return lead + 1.0


func _dead(l: Dictionary) -> void:
	if not l.on or not is_instance_valid(l.node):
		return
	l.on = false
	for m in l.glow:
		(m as StandardMaterial3D).albedo_color = Color(0.05, 0.05, 0.05)
	for h in l.halo:
		(h as Node3D).visible = false
	var tw := (l.light as OmniLight3D).create_tween()
	tw.tween_property(l.light, "light_energy", 0.0, 0.22)
	tw.tween_callback(func(): l.light.visible = false)


# ================================================================ hand flares

## He strikes it and throws it: it burns on the ground.
func flare(u: Dictionary, rec: Dictionary) -> float:
	var c: Vector2i = rec.cell
	# (Beside whatever stands on that tile, not inside it.)
	if not view.rules.passable(c):
		var free: Array = (rec.cells as Array).filter(func(x): return view.rules.passable(x))
		free.sort_custom(func(p, q): return Vector2(p).distance_to(Vector2(c)) < Vector2(q).distance_to(Vector2(c)))
		c = free[0] if not free.is_empty() else c
	var to := view.cell_pos(c)
	to.y = view.ground_height(to.x, to.z) + 0.05
	var stick := _stick()
	var fly := clampf(0.5 + view.v_of(u).position.distance_to(to) * 0.05, 0.55, 1.05)
	var f := view.fighter(u)
	var let_go := func(from: Vector3):
		view.grunt(u, "heave")
		Sfx.play_at("flare_burn", view.v_of(u), 0.0, 0.05)
		add_child(stick)
		stick.position = from
		var axis := Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)).normalized()
		var tw := view._tw()
		tw.bind_node(stick)
		tw.tween_method(func(k: float):
			var p := from.lerp(to, k)
			p.y += sin(k * PI) * (0.7 + from.distance_to(to) * 0.15)
			stick.position = p
			stick.rotate(axis, 0.22), 0.0, 1.0, fly)
		tw.tween_callback(func():
			stick.rotation = Vector3(PI * 0.5, randf() * TAU, 0.0)
			Sfx.play_at("grenade_bounce", stick, -3.0, 0.08, 1.25)
			_burn(stick, rec))
	var lead := 0.0
	if f != null and f.moves:
		lead = f.throw(to, let_go)
	else:
		let_go.call(view.v_of(u).position + Vector3(0, 1.6, 0))
	return lead + fly + 0.35


func _stick() -> Node3D:
	var n := Node3D.new()
	_put(n, "stick", func(): return RadioPack.tube(0.024, 0.24, 10), _mat("7c2f24", 0.1, 0.6), Vector3.ZERO)
	_put(n, "cap", func(): return RadioPack.tube(0.027, 0.045, 10), _mat("c9c4b6", 0.2, 0.5), Vector3(0, -0.11, 0))
	_put(n, "tip", func(): return RadioPack.tube(0.022, 0.03, 10), Models.glow(Color(1.0, 0.86, 0.7), 1.0), Vector3(0, 0.135, 0))
	var g := _card(0.55, BattleFx.paint("flare", Color(BURN.lerp(Color.WHITE, 0.35), 1.0), true))
	n.add_child(g)
	g.position.y = 0.16
	var l := OmniLight3D.new()
	l.light_color = BURN
	l.light_energy = 2.4
	l.omni_range = 5.0
	l.omni_attenuation = 0.9
	l.light_specular = 0.3
	n.add_child(l)
	l.position.y = 0.3
	n.set_meta("light", l)
	n.set_meta("glow", g)
	return n


func _burn(stick: Node3D, rec: Dictionary) -> void:
	var l: OmniLight3D = stick.get_meta("light")
	l.top_level = true
	l.global_position = stick.global_position + Vector3(0, 0.95, 0)
	l.omni_range = 4.0 * BattleView.CELL
	var smoke := view.fx.puff(stick.position + Vector3(0, 0.2, 0), 26, Color(0.80, 0.62, 0.54, 0.20), 0.9, 1.5, 3.2)
	smoke.one_shot = false
	smoke.explosiveness = 0.0
	smoke.emitting = true
	var haze := _card(4.4, BattleFx.paint("dot", Color(BURN, 0.13), true))
	add_child(haze)
	haze.position = stick.position + Vector3(0, 0.8, 0)
	_burning.append({"rec": rec, "node": stick, "light": l, "smoke": smoke, "haze": haze, "t": 0.0, "k": 0.0, "gone": false})


# ================================================================ helmet lamps

func _torch(u: Dictionary) -> Dictionary:
	var l := SpotLight3D.new()
	l.light_color = TORCH
	l.light_energy = 0.0
	l.spot_range = 9.5
	l.spot_angle = 27.0
	l.spot_angle_attenuation = 1.3
	l.spot_attenuation = 0.8
	l.light_specular = 0.25
	l.shadow_enabled = false
	add_child(l)
	var g := _card(0.17, BattleFx.paint("flare", Color(TORCH, 0.9), true))
	add_child(g)
	return {"light": l, "glow": g, "u": u, "way": Vector3.ZERO}


func _wear(delta: float) -> void:
	for u in view.rules.units:
		if u.side != Game.REPUBLIC or u.get("thing", false) or u.get("turret", false) or u.get("unarmed", false) or not view._units.has(u.t.uid):
			continue
		var v: Dictionary = view._units[u.t.uid]
		var rig := v.rig as TrooperRig
		if rig == null:
			continue
		if not _torches.has(u.t.uid):
			if _torches.size() >= TORCHES:
				continue
			_torches[u.t.uid] = _torch(u)
		var t: Dictionary = _torches[u.t.uid]
		var on: bool = u.hp > 0 and rig.is_visible_in_tree()
		(t.light as SpotLight3D).light_energy = move_toward((t.light as SpotLight3D).light_energy, 2.2 if on else 0.0, delta * 5.0)
		(t.glow as Node3D).visible = on
		(t.light as Node3D).visible = on or (t.light as SpotLight3D).light_energy > 0.01
		var head := rig.bone_at("head")
		if head == Vector3.INF:
			head = v.node.global_position + Vector3(0, 1.5, 0)
		var ahead := rig.chest_faces()
		if rig.body != null and rig.body.aim_at != null and rig.body.aim_w > 0.5:
			ahead = ((rig.body.aim_at as Vector3) - head).normalized()
		ahead.y = clampf(ahead.y, -0.35, 0.2) - 0.20
		ahead = ahead.normalized()
		t.way = ahead if t.way == Vector3.ZERO else (t.way as Vector3).lerp(ahead, 1.0 - exp(-9.0 * delta)).normalized()
		var side := (t.way as Vector3).cross(Vector3.UP).normalized()
		var at: Vector3 = head + Vector3(0, 0.13, 0) + side * -0.11 + (t.way as Vector3) * 0.12
		(t.light as Node3D).look_at_from_position(at, at + t.way, Vector3.UP)
		(t.glow as Node3D).position = at


# ================================================================ every frame

func _process(delta: float) -> void:
	if view == null or not view.visible or view.rules == null or not _air.night():
		return
	_wear(delta)
	for l in _lamps:
		# A generator never runs quite even.
		if l.on and is_instance_valid(l.light):
			l.t += delta
			(l.light as OmniLight3D).light_energy = BRIGHT * (1.0 + 0.03 * sin(l.t * 23.0) * sin(l.t * 1.7))
	for f in _burning.duplicate():
		f.t += delta
		if not f.gone and not _air.flares.any(func(r): return is_same(r, f.rec)):
			f.gone = true
			if is_instance_valid(f.smoke):
				(f.smoke as CPUParticles3D).emitting = false
		f.k = move_toward(f.k, 0.0 if f.gone else 1.0, delta * (0.9 if f.gone else 3.0))
		var wild: float = 0.88 + 0.07 * sin(f.t * 31.0) + 0.05 * sin(f.t * 17.3 + 1.0)
		(f.light as OmniLight3D).light_energy = 6.5 * f.k * wild * (1.0 + 1.6 * exp(-f.t * 5.0))
		((f.node as Node3D).get_meta("glow") as Node3D).scale = Vector3.ONE * maxf(0.01, f.k * wild * 2.0)
		((f.haze as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.22 * f.k * wild
		if fmod(f.t, 0.16) < delta and f.k > 0.5:
			view.fx.sparks((f.node as Node3D).global_position + Vector3(0, 0.06, 0), Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)), 2, BURN.lerp(Color.WHITE, 0.4), 0.5)
		if f.gone and f.k <= 0.0:
			_burning.erase(f)
			f.node.queue_free()
			f.haze.queue_free()
			view.after(3.5, func():
				if is_instance_valid(f.smoke):
					f.smoke.queue_free())
