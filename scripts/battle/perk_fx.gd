class_name PerkFx
extends RefCounted
## What the class buttons look like on the field (BattlePerks has the rules).
## Every function gives back how long it takes, and does nothing at all when
## nobody is watching (auto-resolve, a battle without pictures).

const BLUE := Color("6fd0ff")
const GREEN := Color("7dffb0")
const AMBER := Color("ffb347")
const ZAP := Color("b8e4ff")
const CELL := BattleView.CELL
const SWING_AT := 0.42             # when a baton lands, seconds into the swing
const STAB_CLIP := "melee/chop"    # a commando's blade: when it lands in the clip, where that starts, how fast, where it ends
const STAB := [0.8, 0.3, 1.35, 1.6]
const STAB_GAP := 0.95
const STAB_STAY := 1.2
const KNIFE := 0.34                # how far the blade comes out of the gauntlet
const SHELLS := 6                  # in a fire mission
const ROCKET_PACE := 26.0
const TAKES_AIM := 0.45          # seconds he holds still over a launcher's sight

var b                              # battle.gd
var _smoke := []                   # clouds on the field; each keeps its smoke in .node
var _laid := []                    # and mines the same
var _lights := []                  # flares burning


func _init(battle) -> void:
	b = battle


func _on() -> bool:
	return b.animate and b.view != null


var _v: BattleView:
	get:
		return b.view


# ================================================================ small things

func word(u: Dictionary, text: String, delay := 0.0) -> void:
	if _on():
		_v.call_out(u, text, delay)


## Overwatch of a special kind.
func call_self(u: Dictionary, text: String, dir: float) -> float:
	if not _on():
		return 0.0
	_v.set_overwatch(u, true, dir)
	word(u, text)
	_v.grunt(u, "ready")
	return 0.5


func go(u: Dictionary, text: String) -> float:
	if not _on():
		return 0.0
	word(u, text)
	_v.grunt(u, "go")
	_v.gesture(u, "gest/hard_nod", 1.6)
	return 0.3


## "Move!": an arm swung forward, and everyone hears it.
func shout(u: Dictionary) -> float:
	if not _on():
		return 0.0
	_v.grunt(u, "cheer")
	var f := _v.fighter(u)
	if f == null:
		return 0.3
	return f.point(_ahead(u), true)


func shield_up(u: Dictionary) -> float:
	if not _on():
		return 0.0
	word(u, "Phalanx")
	_v.grunt(u, "heave")
	_v.gesture(u, "melee/block", 1.3)
	Sfx.play_at("shield_raise", _v.v_of(u))
	return 0.5


## Bacta over a distance: he sends it across, and it does its work there.
func spray(u: Dictionary, target: Dictionary, n: int) -> float:
	if not _on():
		return 0.0
	var lead := _v.point_out(u, target) * 0.5
	var ball := _ball(Color("d8f5e4"), GREEN, 0.045)
	_v.after(lead, func():
		_fly(ball, _hand(u, "l"), _v.hit_place(target), 0.4, 0.5, func(): _patched(target, n)))
	return lead + 1.1


## A slicer works on something from where he is.
func remote(u: Dictionary, at: Vector2i) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var to := _v.cell_pos(at) + Vector3(0, 1.0, 0)
	var t := f.point(to) if f != null else 0.4
	_v.after(t * 0.4, func():
		Sfx.play_at("hack_work", _v.v_of(u))
		_v.fx.crackle(to, 5, 0.5))
	return t + 0.3


# ================================================================ shooting

## A long burst into whatever he hides behind, all round him.
func pin(u: Dictionary, what: Dictionary) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var lead := 0.3
	if f != null:
		lead = f.aim_time(what)
		f.aim(what)
	else:
		_v.face(u, what.cell)
	var tf := _v.fighter(what)
	const SHOTS := 11
	const GAP := 0.085
	_v.after(lead + 0.05, func(): _v.grunt(u, "order" if u.t.get("droid", false) else "go", -3.0))
	for i in SHOTS:
		_v.after(lead + 0.1 + i * GAP, func():
			var rig: Node3D = _v._units[u.t.uid].rig
			var on: Node3D = _v._units[what.t.uid].node
			if not is_instance_valid(rig) or not is_instance_valid(on) or not rig.has_method("muzzle"):
				return
			rig.recoil()
			_v.gun_heard(u, i, false, -4.0 if i % 3 else -1.0, 0.12)
			var from: Vector3 = rig.muzzle()
			var side := (on.position - from).cross(Vector3.UP).normalized()
			var to: Vector3 = on.position + side * randf_range(-0.95, 0.95) + Vector3(0, randf_range(0.05, 1.7), 0)
			var way := (to - from).normalized()
			var low := to.y < on.position.y + 0.7
			if low:
				to.y = _v.ground_height(to.x, to.z)
			else:
				to += way * 5.0
			var ends := "ground" if low else "air"
			if _v.behind_lip(what, u):
				# (All along the lip he keeps his head down behind.)
				to = on.position + side * randf_range(-0.95, 0.95) + Vector3(0, randf_range(1.1, 1.75), 0) + way * 4.0
				var earth := _v.solid.between(from, to)
				ends = "air" if earth.is_empty() else "cover"
				to = to if earth.is_empty() else earth.position
			if _v.goals != null and _v.goals.stops(from, to):
				to = _v.goals.skin(from, to)
				ends = "shield"
				_v.after(from.distance_to(to) / BattleFx.SPEED, _v.goals.shield_hit.bind(to))
			_v.fx.muzzle(from, way, Color("4fc3ff"), 0.9)
			_v.fx.bolt(from, to, Color("4fc3ff"), ends, 0.9))
	var end := lead + 0.1 + SHOTS * GAP
	if tf != null:
		_v.after(lead + 0.25, func(): tf.rock((_v.v_of(what).position - _v.v_of(u).position).normalized(), 1.0))
	_v.after(end + 0.2, func():
		_v._rest(u)
		if not (u.ow as Dictionary).is_empty():
			_v.set_overwatch(u, true, float(u.ow.dir)))
	return end + 0.45


## A rocket off his shoulder. straight: the anti-armour round, which goes for
## one droid and not for the ground.
func rocket(u: Dictionary, cell: Vector2i, hits: Array, straight := false) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var mark: Dictionary = hits[0].u if straight and not hits.is_empty() else {}
	var to: Vector3 = _v.hit_place(mark, u) if not mark.is_empty() else _v.cell_pos(cell) + Vector3(0, 0.15, 0)
	var lead := 0.35
	# The launcher off his back and onto his shoulder, if he has one there (v0.150).
	var tube: bool = f != null and f.clone and (f.rig as TrooperRig).has_tube()
	if tube:
		# (He takes aim before he fires. Casper: "needs a split second of
		# aiming before he fires".)
		lead = f.tube(to, mark) + TAKES_AIM
	elif f != null and not mark.is_empty():
		lead = f.aim_time(mark)
		f.aim(mark)
	else:
		_v.face(u, cell)
	var from0: Vector3 = _v.hit_place(u) + Vector3(0, 0.3, 0)
	var fly := maxf(0.18, from0.distance_to(to) / ROCKET_PACE)
	if tube:
		# (The camera comes in on him for it: AimCam.launch.)
		_v.aim.launch(u, to, f._plan, lead + 0.15, lead + 0.15 + fly)
	_v.after(lead + 0.15, func():
		var rig: Node3D = _v._units[u.t.uid].rig
		var from: Vector3 = rig.muzzle() if rig.has_method("muzzle") else from0
		var way := (to - from).normalized()
		rig.recoil()
		Sfx.play_at("rocket_launch", _v.v_of(u), 0.0, 0.05)
		_v.fx.muzzle(from, way, AMBER, 1.6)
		# What comes out of the back of it.
		var rear := from - way * (1.25 if tube else 0.7)
		_v.fx.puff(rear, 7, Color(0.75, 0.73, 0.7, 0.6), 0.7, 1.4, 1.0)
		if tube:
			_v.fx.muzzle(rear, -way, AMBER, 1.1)
			_v.fx.puff(rear - way * 0.7, 6, Color(0.7, 0.68, 0.64, 0.5), 1.0, 0.6, 1.3)
		var r := _shell()
		_v._fx.add_child(r)
		r.look_at_from_position(from, to, Vector3.UP)
		var tw := _v._tw()
		tw.bind_node(r)
		var last := [0.0]
		tw.tween_method(func(k: float):
			r.position = from.lerp(to, k)
			if (k - float(last[0])) * from.distance_to(to) > 0.7:
				last[0] = k
				_v.fx.puff(r.position, 1, Color(0.8, 0.78, 0.76, 0.5), 0.45, 0.2, 0.9), 0.0, 1.0, fly)
		tw.tween_callback(func():
			r.queue_free()
			_v._blast(to, AMBER, 1.0)
			_v._blown(to, hits)))
	_v.after(lead + maxf(fly + 0.7, 0.9), func():
		if tube:
			f.tube_down()
		_v._rest(u))
	return lead + fly + 1.35


# ================================================================ hand to hand

func baton(u: Dictionary, what: Dictionary, h: Dictionary) -> float:
	if not _on():
		return 0.0
	var at := _v.v_of(what)
	var lead := _step_up(u, what, 0.95, 1.5)
	var tr := _v._units[u.t.uid].rig as TrooperRig
	if tr != null:
		_v.after(lead * 0.6, func():
			if not is_instance_valid(tr):
				return
			tr.swap_hands(true)
			var stick := tr.hand_prop(_stick(), "r")
			tr.gesture("melee/swing", 0.12, 1.5)
			_v.after(1.15, func():
				if is_instance_valid(stick):
					stick.get_parent().queue_free()
				if is_instance_valid(tr):
					tr.swap_hands(false)))
	_v.grunt(u, "heave", 0.0, lead)
	_v.after(lead + SWING_AT, func():
		Sfx.play_at("hit", at, 0.0, 0.05, 0.8)
		Sfx.play_at("zap_stun", at, -2.0, 0.05)
		_v.fx.sparks(_v.hit_place(what), Vector3.UP, 14, ZAP, 1.1)
		_v.fx.crackle(_v.hit_place(what), 9, 0.8)
		_struck(u, what, h, 1.6))
	if not h.killed:
		word(what, "Stunned", lead + SWING_AT + 0.35)
	return lead + SWING_AT + 0.9


## A commando's blade: it snaps out of the back of his gauntlet, goes in, and
## is gone again.
func blade(u: Dictionary, what: Dictionary, h: Dictionary) -> float:
	if not _on():
		return 0.0
	var at := _v.v_of(what)
	var lead := _step_up(u, what, STAB_GAP, STAB_STAY)
	var land := lead * 0.6 + (STAB[0] - STAB[1]) / STAB[2]
	var tr := _v._units[u.t.uid].rig as TrooperRig
	if tr != null:
		_v.after(maxf(0.0, lead * 0.6 - 0.12), func():
			if not is_instance_valid(tr):
				return
			tr.swap_hands(true)
			var knife := tr.hand_prop(_knife(), "r", 0.0)
			Sfx.play_at("blade_clash", _v.v_of(u), -14.0, 0.05, 1.7)
			if knife == null:
				return
			var tw := knife.create_tween()
			tw.tween_method(func(k: float): (knife.get_child(0) as Node3D).position.z = lerpf(-KNIFE, 0.0, k), 0.0, 1.0, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			tw.tween_interval((STAB[3] - STAB[1]) / STAB[2] - 0.1)
			tw.tween_method(func(k: float): (knife.get_child(0) as Node3D).position.z = lerpf(-KNIFE, 0.0, k), 1.0, 0.0, 0.14)
			tw.tween_callback(func():
				knife.get_parent().queue_free()
				if is_instance_valid(tr):
					tr.swap_hands(false)))
		_v.after(lead * 0.6, func():
			if is_instance_valid(tr):
				tr.gesture(STAB_CLIP, 0.14, STAB[2], STAB[1], STAB[3]))
	_v.grunt(u, "heave", 0.0, maxf(0.0, land - 0.2))
	_v.after(maxf(0.0, land - 0.18), func(): Sfx.play_at("blade_swing", _v.v_of(u), 0.0, 0.06, 1.2))
	_v.after(land, func():
		Sfx.play_at("blade_hit", at, 1.0, 0.06)
		var way := (at.position - _v.v_of(u).position).normalized()
		_v.fx.sparks(_v.hit_place(what), way + Vector3.UP * 0.7, 26, AMBER, 1.6)
		_v.fx.flash(_v.hit_place(what), AMBER, 2.5, 3.5, 0.14)
		_struck(u, what, h, 1.9))
	if h.killed:
		word(u, "+1 action", land + 0.5)
	return land + 0.95


## The shield goes into it, and it goes flying.
func bash(u: Dictionary, f: Dictionary, path: Array, h: Dictionary) -> float:
	if not _on():
		return 0.0
	var lead := _step_up(u, f, 0.85, 1.1)
	_v.grunt(u, "heave", 0.0, maxf(0.0, lead - 0.15))
	_v.after(maxf(0.0, lead - 0.2), func(): _v.gesture(u, "melee/block", 1.8))
	_v.after(lead, func():
		Sfx.play_at("hit", _v.v_of(f), 1.0, 0.05, 0.65)
		_v.fx.sparks(_v.hit_place(f), _v.v_of(f).position - _v.v_of(u).position, 12, AMBER, 1.0)
		var mine := _v.fighter(u)
		if mine != null:
			mine.rock((_v.v_of(u).position - _v.v_of(f).position).normalized(), 0.8))
	var slide := 0.0
	if not path.is_empty():
		slide = 0.16 + 0.12 * path.size()
		_haul(f, path, slide, lead, Tween.EASE_OUT)
	_v.after(lead + slide, func():
		if h.dmg > 2:
			_v.fx.puff(_v.v_of(f).position + Vector3(0, 0.4, 0), 6, Color(_v.fx.dust, 0.6), 0.9, 1.2)
			Sfx.play_at("hit", _v.v_of(f), 0.0, 0.05, 0.5)
		_struck(u, f, h, 2.6))
	return lead + slide + 0.7


## A hook on a line, and back it comes.
func cable(u: Dictionary, what: Dictionary, path: Array) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var lead := 0.25
	if f != null:
		lead = minf(0.45, f.point(_v.hit_place(what)) * 0.45)
	var from := _hand(u, "l")
	var out := clampf(from.distance_to(_v.hit_place(what)) / 30.0, 0.12, 0.4)
	var pull := 0.3 + 0.16 * path.size()
	_v.after(lead, func():
		Sfx.play_at("tow_cable", _v.v_of(u), 0.0, 0.03)
		var line := _line(0.014)
		var tw := _v._tw()
		tw.bind_node(line)
		tw.tween_method(func(k: float):
			var a := _hand(u, "l")
			_rope(line, a, a.lerp(_v.hit_place(what), k)), 0.0, 1.0, out)
		tw.tween_callback(func():
			Sfx.play_at("hit", _v.v_of(what), -3.0, 0.05, 1.3)
			_v.fx.sparks(_v.hit_place(what), Vector3.UP, 8, AMBER, 0.8)
			_v.grunt(what, "panic"))
		tw.tween_method(func(_k: float): _rope(line, _hand(u, "l"), _v.hit_place(what)), 0.0, 1.0, pull + 0.1)
		tw.tween_callback(line.queue_free))
	_haul(what, path, pull, lead + out, Tween.EASE_IN)
	_v.grunt(u, "heave", 0.0, lead + out)
	return lead + out + pull + 0.35


# ================================================================ things he throws

## Every one of these droids locks up.
func popper(u: Dictionary, cell: Vector2i, zapped: Array) -> float:
	if not _on():
		return 0.0
	var at := _v.cell_pos(cell) + Vector3(0, 0.12, 0)
	return _lob(u, at, _ball(Color("9fb4c8"), Color("7fd0ff"), 0.07), func():
		_ear("zap_stun", at, 2.0)
		_v.fx.flash(at + Vector3(0, 0.8, 0), Color("9fdcff"), 6.0, 8.0, 0.45)
		_ring(at, Color("8fd8ff"), CELL * 3.4, 0.45)
		for i in 5:
			_v.fx.crackle(at + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 1.0), randf_range(-1.6, 1.6)), 5, 0.9)
		for f in zapped:
			_v.fx.crackle(_v.hit_place(f), 10, 0.9)
			_v.grunt(f, "zap")
			word(f, "Stunned", 0.2)) + 0.9


func bacta(u: Dictionary, cell: Vector2i, helped: Array) -> float:
	if not _on():
		return 0.0
	var at := _v.cell_pos(cell) + Vector3(0, 0.12, 0)
	return _lob(u, at, _ball(Color("e8f2ee"), GREEN, 0.075), func():
		_ear("gas_burst", at, 0.0, 1.15)
		_ring(at, GREEN, CELL * 3.2, 0.6)
		for i in 7:
			var a := TAU * i / 7.0
			_v.fx.puff(at + Vector3(cos(a) * 1.3, 0.35, sin(a) * 1.3), 3, Color(0.55, 1.0, 0.75, 0.35), 1.2, 0.8, 1.5)
		for h in helped:
			_patched(h[0], int(h[1]))) + 0.9


func smoke(u: Dictionary, cell: Vector2i, cloud: Dictionary) -> float:
	if not _on():
		return 0.0
	var at := _v.cell_pos(cell) + Vector3(0, 0.12, 0)
	return _lob(u, at, _ball(Color("70767c"), Color("dfe8f0"), 0.07), func():
		_ear("gas_burst", at, 0.0, 0.9)
		_v.fx.puff(at + Vector3(0, 0.4, 0), 10, Color(0.82, 0.84, 0.87, 0.8), 1.7, 3.0, 1.4)
		cloud.node = _cloud(cloud.cells)
		_smoke.append(cloud)) + 0.7


## Up it goes, and hangs there till your next turn.
func flare(u: Dictionary, cell: Vector2i) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var ground := _v.cell_pos(cell)
	var over := ground + Vector3(0, 5.2, 0)
	var lead := f.point(over) * 0.45 if f != null else 0.2
	_v.after(lead, func():
		var from := _hand(u, "l")
		Sfx.play_at("rocket_launch", _v.v_of(u), -5.0, 0.05, 1.4)
		_v.fx.muzzle(from, (over - from).normalized(), AMBER, 0.8)
		var star := Node3D.new()
		_v._fx.add_child(star)
		star.position = from
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 1.0
		glow.mesh = q
		glow.material_override = BattleFx.paint("flare", Color(1.0, 0.86, 0.6, 1.0), true)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.add_child(glow)
		var tw := _v._tw()
		tw.bind_node(star)
		tw.tween_property(star, "position", over, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			_lights.append(star)
			Sfx.play_at("flare_burn", star, 0.0, 0.03)
			glow.scale = Vector3.ONE * 2.2
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.52)
			l.light_energy = 0.0
			l.omni_range = 10.0
			l.omni_attenuation = 0.7
			l.shadow_enabled = false
			star.add_child(l)
			l.create_tween().tween_property(l, "light_energy", 7.0, 0.25)
			# The pool of light on the ground: what stands in it has no cover.
			var pool := MeshInstance3D.new()
			var pq := QuadMesh.new()
			pq.size = Vector2.ONE * CELL * 4.6
			pool.mesh = pq
			pool.material_override = BattleFx.paint("dot", Color(1.0, 0.72, 0.36, 0.6), true, false)
			pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pool.rotation.x = -PI / 2
			_v._fx.add_child(pool)
			pool.position = ground + Vector3(0, 0.12, 0)
			star.tree_exiting.connect(pool.queue_free)
			# It gutters a little and sinks on its parachute.
			var burn := star.create_tween().set_loops()
			burn.tween_property(glow, "scale", Vector3.ONE * 1.9, 0.11)
			burn.tween_property(glow, "scale", Vector3.ONE * 2.4, 0.16)
			star.create_tween().tween_property(star, "position:y", over.y - 1.4, 26.0)))
	return lead + 1.3


## Marks what it finds.
func dart(u: Dictionary, cell: Vector2i, found: Array) -> float:
	if not _on():
		return 0.0
	var f := _v.fighter(u)
	var at := _v.cell_pos(cell) + Vector3(0, 0.1, 0)
	var lead := f.point(at + Vector3(0, 1.0, 0)) * 0.45 if f != null else 0.2
	_v.after(lead, func():
		Sfx.play_at("blaster_light", _v.v_of(u), -6.0, 0.05, 1.7)
		_fly(_ball(Color("30363c"), BLUE, 0.04), _hand(u, "l"), at, 0.32, 0.9, func():
			_ear("target_ping", at, 0.0)
			_ring(at, BLUE, CELL * 5.0, 0.8)
			_v.after(0.3, func(): _ring(at, BLUE, CELL * 5.0, 0.8))
			for i in found.size():
				word(found[i], "Marked", 0.15 + 0.1 * i)))
	return lead + 1.4


## A little scout droid goes and looks.
func probe(u: Dictionary, found: Array) -> float:
	if not _on() or found.is_empty():
		return 0.0
	var ball := _ball(Color("23282e"), Color("6fd0ff"), 0.13)
	_v._fx.add_child(ball)
	ball.position = _hand(u, "l")
	Sfx.play_at("power_up", _v.v_of(u), -8.0, 0.0, 1.4)
	_v.gesture(u, "gest/hands_forward", 1.4)
	var tw := _v._tw()
	tw.bind_node(ball)
	tw.tween_property(ball, "position", ball.position + Vector3(0, 2.4, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var t := 0.4
	var at := ball.position
	for f in found:
		var over: Vector3 = _v.cell_pos(f.cell) + Vector3(0, 3.0, 0)
		var fly := clampf(at.distance_to(over) / 26.0, 0.18, 0.6)
		tw.tween_property(ball, "position", over, fly).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func():
			_ear("target_ping", over, -2.0)
			_ring(over - Vector3(0, 2.9, 0), BLUE, CELL * 1.6, 0.5)
			word(f, "Marked"))
		tw.tween_interval(0.12)
		t += fly + 0.12
		at = over
	tw.tween_property(ball, "position", at + Vector3(0, 14.0, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(ball.queue_free)
	return t + 0.5


# ================================================================ things that wait

func lay_mine(u: Dictionary, mine: Dictionary) -> float:
	if not _on():
		return 0.0
	var at := _v.cell_pos(mine.cell)
	var disc := _disc()
	return _lob(u, at + Vector3(0, 0.05, 0), disc, func():
		Sfx.play_from("charge_set", _v._fx, at)
		_put_mine(mine)) + 0.3


func _put_mine(mine: Dictionary) -> void:
	var n := _disc()
	_v._fx.add_child(n)
	n.position = _v.cell_pos(mine.cell) + Vector3(0, 0.03, 0)
	mine.node = n
	_laid.append(mine)


func mine_blows(m: Dictionary, hits: Array, delay: float) -> float:
	if not _on():
		return 0.0
	_v.after(delay, func():
		_drop(m)
		var at := _v.cell_pos(m.cell)
		_v._blast(at, AMBER, 0.75)
		_v._blown(at, hits))
	return 0.9


func stick(u: Dictionary, charge: Dictionary) -> float:
	if not _on():
		return 0.0
	var on: Dictionary = charge.on
	var lead := _step_up(u, on, 0.9, 1.0)
	_v.after(maxf(0.0, lead - 0.15), func(): _v.gesture(u, "gest/hands_forward", 1.8))
	_v.after(lead + 0.2, func():
		Sfx.play_at("charge_set", _v.v_of(on), 0.0, 0.03)
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.12, 0.07)
		box.mesh = bm
		box.material_override = Models.mat(Color("3b3f45"), 0.6, 0.4)
		_blink(box, Vector3(0, 0, 0.045), 0.022, Color("ff3a2a"), 0.28)
		var node := _v.v_of(on)
		node.add_child(box)
		var side: Vector3 = node.global_transform.basis.orthonormalized().inverse() * (_v.v_of(u).position - node.position).normalized()
		side.y = 0.0
		side = side.normalized() if side.length() > 0.05 else Vector3.BACK
		box.position = side * 0.24 + Vector3(0, 1.1, 0)
		box.look_at_from_position(box.position, box.position - side, Vector3.UP)
		charge.node = box)
	word(on, "Charge set", lead + 0.25)
	return lead + 0.7


func charge_blows(c: Dictionary, hits: Array, delay: float) -> float:
	if not _on():
		return 0.0
	_v.after(delay, func():
		_drop(c)
		var at: Vector3 = _v.v_of(c.on).position
		_v._blast(at, AMBER, 0.9)
		_v._blown(at + Vector3(0.05, 0, 0), hits))
	return 1.0


## Your turn begins: the flares are out and the old smoke is gone.
func clear_field(clouds: Array, mines: Array) -> void:
	if not _on():
		return
	for star in _lights:
		if is_instance_valid(star):
			var tw: Tween = star.create_tween()
			tw.tween_property(star, "scale", Vector3.ONE * 0.02, 0.5)
			tw.tween_callback(star.queue_free)
	_lights.clear()
	for c in _smoke:
		if not clouds.any(func(o): return is_same(o, c)) and is_instance_valid(c.node):
			for p in c.node.get_children():
				(p as CPUParticles3D).emitting = false
			_v.after(3.5, c.node.queue_free)
	_smoke = _smoke.filter(func(c): return clouds.any(func(o): return is_same(o, c)))
	for m in _laid:
		if not mines.any(func(o): return is_same(o, m)):
			_drop(m)
	_laid = _laid.filter(func(m): return is_instance_valid(m.get("node")))


# ================================================================ out of the sky

## Artillery: you hear them first.
func shells(u: Dictionary, cell: Vector2i, cells: Array, hits: Array) -> float:
	if not _on():
		return 0.0
	word(u, "Fire mission")
	_v.grunt(u, "go")
	var f := _v.fighter(u)
	if f != null:
		f.point(_v.cell_pos(cell) + Vector3(0, 1.0, 0))
	var order := cells.filter(func(c): return c != cell)
	order.shuffle()
	order = order.slice(0, SHELLS - 1)
	order.append(cell)
	var t := 1.0
	_v.after(t - 0.55, func(): Sfx.play_from("shell_in", _v._fx, _v.cell_pos(cell)))
	for c in order:
		var last: bool = c == cell
		var to: Vector3 = _v.cell_pos(c) + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3))
		_v.after(t, func():
			var s := _shell(1.5)
			_v._fx.add_child(s)
			var from := to + Vector3(-7.0, 26.0, -4.0)
			s.look_at_from_position(from, to, Vector3.UP)
			var tw := _v._tw()
			tw.bind_node(s)
			tw.tween_property(s, "position", to, 0.34)
			tw.tween_callback(func():
				s.queue_free()
				_v._blast(to, AMBER, 1.0 if last else 0.6)
				_v.scar(to, 3.4 if last else 2.4, "crater")))
		t += 0.15 if not last else 0.0
	_v.after(t + 0.38, func(): _v._blown(_v.cell_pos(cell), hits))
	return t + 1.4


## Their comms go dead: static, and a jolt through every droid one after the other.
func blackout(u: Dictionary, list: Array) -> float:
	if not _on():
		return 0.0
	word(u, "Blackout")
	_v.gesture(u, "gest/hard_nod", 1.6)
	Sfx.play("radio_static", -5.0)
	_ring(_v.v_of(u).position, BLUE, 34.0, 1.2)
	var last := 0.0
	for f in list:
		_v.set_overwatch(f, false)
		var at := 0.2 + 0.05 * Vector2(f.cell).distance_to(Vector2(u.cell))      # (as the ring gets to it)
		last = maxf(last, at)
		_v.after(at, func():
			_v.fx.crackle(_v.hit_place(f), 5, 0.7, BLUE)
			if randf() < 0.4:
				_v.grunt(f, "zap"))
	return last + 0.6


## A crate off a gunship's ramp.
func supply(u: Dictionary, cell: Vector2i) -> float:
	if not _on():
		return 0.0
	word(u, "Supply drop")
	var at := _v.cell_pos(cell)
	var crate := FieldProps.model("half_supply_cases", "", Color.WHITE) if FieldProps.has("geonosis") else null
	if crate == null:
		crate = Node3D.new()
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 0.8, 0.8)
		m.mesh = bm
		m.position.y = 0.4
		m.material_override = Models.mat(Color("6d7680"), 0.4, 0.5)
		crate.add_child(m)
	crate.set_meta("kind", "cases")
	_v._stand(crate, [cell], false)
	_v._gaps.clear()
	var rest := crate.position
	crate.visible = false
	var laat: Node3D = _v._air_model(_v.LAAT_MODELS, 12.0, _v.LAAT_TURN)
	var way := Vector3(1, 0, 0.25).normalized()
	const RUN := 2.6
	if laat != null:
		_v._fx.add_child(laat)
		laat.position = at - way * 48.0 + Vector3(0, 11.0, 0)
		laat.look_at(at + way * 48.0 + Vector3(0, 12.0, 0), Vector3.UP, true)
		Sfx.play("laat_pass", -4.0)
		var tw := _v._tw()
		tw.tween_property(laat, "position", at + way * 48.0 + Vector3(0, 13.0, 0), RUN)
		tw.tween_callback(laat.queue_free)
	_v.after(RUN * 0.48, func():
		crate.visible = true
		crate.position = rest + Vector3(-1.2, 9.5, 0)
		var tw := _v._tw()
		tw.bind_node(crate)
		tw.tween_property(crate, "position", rest, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			Sfx.play_at("crate_land", crate, 0.0, 0.03)
			_v.fx.puff(at + Vector3(0, 0.15, 0), 9, Color(_v.fx.dust.lightened(0.1), 0.7), 1.3, 1.6, 1.2)
			_v.fx.shake = maxf(_v.fx.shake, 0.25)
			_v.solid.add(crate)
			for m in b.alive(Game.REPUBLIC):
				if b._cheb(m.cell, cell) <= 1:
					_v.fx.glow_up(_v.hit_place(m), GREEN)))
	return RUN * 0.48 + 1.4


## The officer calls on his comlink, a gunship goes over low, and the men it
## set down behind the lines run in. got: [[unit, the tile he comes from]].
func reserves(u: Dictionary, got: Array) -> float:
	if not _on():
		return 0.0
	word(u, "Reserves")
	var lead := shout(u)
	if got.is_empty():
		return lead
	var at := _v.cell_pos(got[0][0].cell)
	if b.deck.is_empty():
		var laat: Node3D = _v._air_model(_v.LAAT_MODELS, 12.0, _v.LAAT_TURN)
		var way := Vector3(0.35, 0, 1).normalized()
		if laat != null:
			_v._fx.add_child(laat)
			laat.position = at - way * 46.0 + Vector3(0, 9.0, 0)
			laat.look_at(at + way * 46.0 + Vector3(0, 13.0, 0), Vector3.UP, true)
			Sfx.play("laat_pass", -4.0)
			var tw := _v._tw()
			tw.tween_property(laat, "position", at + way * 46.0 + Vector3(0, 14.0, 0), 2.6)
			tw.tween_callback(laat.queue_free)
	var last := 0.0
	for i in got.size():
		last = maxf(last, _v.arrive(got[i][0], got[i][1], lead + 0.25 + i * 0.4))
	_v.look_at_place(at, 19.0, 44.0)
	_v.after(last, func(): _v.grunt(got[0][0], "ready"))
	return last + 0.3


## Do It Again: he points at the man and tells him.
func again(u: Dictionary, what: Dictionary) -> float:
	if not _on():
		return 0.0
	var t := _v.point_out(u, what, true)
	_v.grunt(u, "go")
	word(what, "All ready", 0.35)
	_v.grunt(what, "ready", 0.0, 0.6)
	_v.after(0.35, func(): _ring(_v.v_of(what).position, GREEN, 0.9, 0.5))
	return t


## A gunship comes down for the wounded man, and he is gone with it.
func dustoff(u: Dictionary, what: Dictionary) -> float:
	if not _on():
		return 0.0
	word(u, "Dust-off")
	var at: Vector3 = _v.v_of(what).position
	var far: float = _v._cam_dist
	var steep: float = _v._cam_pitch
	_v.look_at_place(at + Vector3(0, 0, -3.4), 27.0, 38.0)      # (low enough to see the gunship too)
	var laat: Node3D = _v._air_model(_v.LAAT_MODELS, 10.5, _v.LAAT_TURN)
	var lift := func():
		_v._units[what.t.uid].gone = true
		_v.v_of(what).visible = false
		_v._float_text(at + Vector3(0, 1.6, 0), "Lifted out", GREEN)
	if laat == null:
		lift.call()
		return 0.6
	_v._fx.add_child(laat)
	var side := -1.0 if at.x < 0.0 else 1.0
	var hover := at + Vector3(0, 4.6, -4.6)   # (behind him, so the wing never hides him)
	laat.position = hover + Vector3(side * 44.0, 20.0, -18.0)
	laat.look_at(Vector3(hover.x, laat.position.y - 4.0, hover.z), Vector3.UP, true)
	Sfx.play("laat_pass", -4.0)
	var way := laat.rotation.y
	var tw := laat.create_tween()
	tw.tween_property(laat, "position", hover + Vector3(0, 4.0, 0), 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(laat, "rotation:x", deg_to_rad(-9.0), 1.4)
	tw.tween_property(laat, "position", hover, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(laat, "rotation", Vector3(0, way, 0), 0.8)
	tw.tween_callback(func(): _winch(what, laat))
	tw.tween_interval(WINCH + 0.1)
	tw.tween_callback(lift)
	tw.tween_property(laat, "position", hover + Vector3(0, 4.0, 0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(laat, "position", hover + Vector3(-side * 36.0, 26.0, -24.0), 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(laat.queue_free)
	for k in 7:
		_v.after(1.4 + k * 0.26, func():
			var a := randf() * TAU
			_v.fx.puff(at + Vector3(cos(a) * 2.2, 0.15, sin(a) * 2.2), 3, Color(_v.fx.dust.lightened(0.15), 0.45), 1.5, 0.5, 1.2))
	_v.after(2.9 + WINCH, func(): _v.look_from(far, steep))
	return 3.6 + WINCH


const WINCH := 1.1        # seconds on the rope


## A rope comes down out of the gunship's door and takes him up.
func _winch(what: Dictionary, laat: Node3D) -> void:
	var man: Node3D = _v.v_of(what)
	var door := func() -> Vector3: return laat.position + Vector3(0, -0.5, 0)
	_v.at_rest(_v._units[what.t.uid])
	var hold := func() -> Vector3: return man.position + Vector3(0, 0.32, 0)
	var line := _line(0.03)
	Sfx.play_at("tow_cable", man, 0.0, 0.03)
	var from := man.position
	var tw := _v._tw()
	tw.bind_node(line)
	tw.tween_method(func(k: float): _rope(line, door.call(), door.call().lerp(hold.call(), k)), 0.02, 1.0, WINCH * 0.35)
	tw.tween_method(func(k: float):
		man.position = from.lerp(door.call() - Vector3(0, 0.6, 0), k * k)
		_rope(line, door.call(), hold.call()), 0.0, 1.0, WINCH * 0.65)
	tw.tween_callback(line.queue_free)


# ================================================================ men and droids

## On his feet again: somebody hauls him up.
func revive(u: Dictionary, what: Dictionary) -> float:
	if not _on():
		return 0.0
	var t := _v.tend(u, what)
	_v.after(t, _stand.bind(u, what))
	return t + 2.4


## Everybody Up: he gets to his own feet.
func back_up(u: Dictionary, what: Dictionary, delay: float) -> float:
	if not _on():
		return 0.0
	_v.after(delay, _stand.bind(u, what))
	return delay + 2.4


func _stand(u: Dictionary, what: Dictionary) -> void:
	var old: Dictionary = _v._units[what.t.uid]
	var at: Vector3 = old.node.position
	var yaw: float = atan2(_v.v_of(u).position.x - at.x, _v.v_of(u).position.z - at.z)
	var lie := _v.lies(what)
	var lay := (old.rig as TrooperRig).body.lies_as() if old.rig is TrooperRig and (old.rig as TrooperRig).body != null else {}
	if is_instance_valid(old.get("rag")):
		(old.rag as Ragdoll).clear_up()       # (he has his rifle again)
	old.ring.hide()
	old.label.hide()
	_v._add_unit(what)
	_swap(old.node, _v._units[what.t.uid].rig)
	var node := _v.v_of(what)
	node.position = at
	node.rotation.y = yaw
	var f := _v.fighter(what)
	if f != null:
		# He gets up from where he lies, and then goes back to his place.
		f.place()
		if f.get_up(lie) == 0.0:
			f.perform("rescue/pulled_up", 1.25)
		elif not lay.is_empty():
			(_v._units[what.t.uid].rig as TrooperRig).body.comes_from(lay, 0.8)     # (out of how he lay, not out of how the move begins)
	_v._float_text(node.position + Vector3(0, 2.4, 0), "Back up", GREEN)
	_v.grunt(what, "relief", 0.0, 0.3)


## The one who lies there makes room for the same man getting up once that one is
## in his first pose. (He stood there for a frame, arms at his sides.)
func _swap(gone: Node3D, rig: Node3D) -> void:
	rig.hide()
	for i in 2:
		await _v.get_tree().process_frame
	if is_instance_valid(rig):
		rig.show()
	if is_instance_valid(gone):
		gone.queue_free()


## Somebody else is in its head for a moment.
func sliced(u: Dictionary, what: Dictionary) -> float:
	if not _on():
		return 0.0
	var t := _v.point_out(u, what)
	_v.after(t * 0.45, func():
		Sfx.play_at("hack_work", _v.v_of(u))
		Sfx.play_at("zap_stun", _v.v_of(what), -3.0)
		_v.fx.crackle(_v.hit_place(what), 9, 0.8, BLUE)
		_v.grunt(what, "zap"))
	word(what, "Sliced", t * 0.45 + 0.1)
	return t + 0.35


# ================================================================ helpers

func _ahead(u: Dictionary) -> Vector3:
	var node := _v.v_of(u)
	return node.position + node.global_transform.basis.z.normalized() * 8.0 + Vector3(0, 1.4, 0)


func _hand(u: Dictionary, s: String) -> Vector3:
	var f := _v.fighter(u)
	return f.hand(s) if f != null else _v.v_of(u).position + Vector3(0, 1.2, 0)


## "+3" and a glow on somebody.
func _patched(m: Dictionary, n: int) -> void:
	_v.fx.glow_up(_v.hit_place(m), GREEN)
	_v._float_text(_v.v_of(m).position + Vector3(0, 2.2, 0), "+%d" % n, Color("6fd36f"))
	_v.grunt(m, "relief", 0.0, 0.2)


## The number, and what the blow does to him.
func _struck(u: Dictionary, v: Dictionary, h: Dictionary, power: float) -> void:
	var node := _v.v_of(v)
	var push: Vector3 = ((node.position - _v.v_of(u).position) * Vector3(1, 0, 1)).normalized()
	if int(h.dmg) > 0:
		_v._float_text(node.position + Vector3(0, 1.9, 0), "-%d" % int(h.dmg), AMBER)
	if h.killed:
		_v.die(v, push * (1.6 + power) + Vector3(0, 1.0, 0))
	elif _v.fighter(v) != null:
		_v.fighter(v).rock(push, power)
		_v.grunt(v, "hurt")


## He goes right up to somebody, and back to his place after `stay`. Returns
## when he is there.
func _step_up(u: Dictionary, to: Dictionary, gap: float, stay: float) -> float:
	var f := _v.fighter(u)
	if f == null:
		_v.face(u, to.cell)
		return 0.2
	var node := _v.v_of(u)
	var way := (_v.v_of(to).position - node.position) * Vector3(1, 0, 1)
	var yaw := atan2(way.x, way.z)
	var far := way.length() - gap
	var spot := node.position + way.normalized() * far
	spot.y = _v.ground_height(spot.x, spot.z)
	spot = _v.step_to(node.position, spot)
	var lead := f._shift(spot, yaw, 0.22 + absf(far) * 0.22, false)
	f.stance = {"kind": Fighter.OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	f.held = true
	_v.after(lead + stay, func():
		if not f.done:
			f.held = false
			f.settle())
	return lead


## Somebody goes along `path` whether he likes it or not.
func _haul(who: Dictionary, path: Array, time: float, delay: float, how: Tween.EaseType) -> void:
	var node := _v.v_of(who)
	var f := _v.fighter(who)
	if path.is_empty() or f == null:
		return
	f.held = true
	_v.after(delay, func():
		if not is_instance_valid(node):
			return
		var way := Curve3D.new()
		way.add_point(node.position)
		for c in path:
			way.add_point(_v.cell_pos(c))
		var tw := _v._tw()
		tw.bind_node(node)
		tw.tween_method(func(k: float):
			var s := way.get_baked_length() * k
			var p := way.sample_baked(s)
			p.y = _v.eased(p, (way.sample_baked(s + 0.1) - way.sample_baked(maxf(0.0, s - 0.1))).normalized())
			node.position = p, 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(how)
		tw.tween_callback(func():
			_v.fx.puff(node.position + Vector3(0, 0.1, 0), 4, Color(_v.fx.dust.lightened(0.1), 0.5), 0.8, 0.7)
			if not f.done:
				f.place()
				f.held = false
				f.settle()))


## Something out of his hand to `to`, with a bounce. Returns how long until
## `land` is called.
func _lob(u: Dictionary, to: Vector3, ball: Node3D, land: Callable) -> float:
	var f := _v.fighter(u)
	var far := _v.v_of(u).position.distance_to(to)
	var fly := clampf(0.45 + far * 0.045, 0.5, 0.95) * sqrt(_v.over_lip(_v.v_of(u).position + Vector3(0, 1.6, 0), to, 0.7 + far * 0.17) / (0.7 + far * 0.17))
	var let_go := func(from: Vector3):
		_v.grunt(u, "heave")
		_fly(ball, from, to, fly, _v.over_lip(from, to, 0.7 + from.distance_to(to) * 0.17), land)
	var lead := 0.0
	if f != null and f.moves:
		lead = f.throw(to, let_go)
	else:
		let_go.call(_v.v_of(u).position + Vector3(0, 1.6, 0))
	return lead + fly


func _fly(ball: Node3D, from: Vector3, to: Vector3, time: float, high: float, land: Callable) -> void:
	_v._fx.add_child(ball)
	ball.position = from
	var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.4).normalized()
	var tw := _v._tw()
	tw.bind_node(ball)
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y += sin(k * PI) * high
		ball.position = p
		ball.rotate(spin, 0.35), 0.0, 1.0, time)
	tw.tween_callback(func():
		ball.queue_free()
		land.call())


## Keep a thin cylinder between two places.
func _line(r: float) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 1.0
	cyl.radial_segments = 6
	line.mesh = cyl
	line.material_override = Models.mat(Color("2c3036"), 0.6, 0.4)
	_v._fx.add_child(line)
	return line


func _rope(line: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	if way.length() < 0.05:
		return
	var y := way.normalized()
	var x := y.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	line.transform = Transform3D(Basis(x, way, x.cross(y)), from.lerp(to, 0.5))


## A ring that runs out over the ground and is gone.
func _ring(at: Vector3, col: Color, wide: float, time: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	m.mesh = q
	var mat := BattleFx.paint("ring", Color(col, 0.95), true, false)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v._fx.add_child(m)
	m.position = at + Vector3(0, 0.14, 0)
	m.rotation.x = -PI / 2
	m.scale = Vector3.ONE * 0.4
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * wide, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## A noise from a place where nobody stands.
func _ear(name: String, at: Vector3, db: float, pitch := 1.0) -> void:
	var n := Node3D.new()
	_v._fx.add_child(n)
	n.position = at
	Sfx.play_at(name, n, db, 0.05, pitch)
	n.create_tween().tween_callback(n.queue_free).set_delay(4.0)


## Smoke that keeps coming off these tiles.
func _cloud(cells: Array) -> Node3D:
	var root := Node3D.new()
	_v._fx.add_child(root)
	for c in cells:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 2.1
		p.mesh = q
		var mat := BattleFx.paint(["smoke_a", "smoke_b", "smoke_c"].pick_random(), Color(1.55, 1.58, 1.64, 1.0), false)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		p.material_override = mat
		p.amount = 13
		p.lifetime = 3.6
		p.preprocess = 1.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(CELL * 0.42, 0.35, CELL * 0.42)
		p.direction = Vector3.UP
		p.spread = 50.0
		p.gravity = Vector3(0.05, 0.06, 0.0)
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.3
		p.angle_max = 360.0
		p.angular_velocity_min = -14.0
		p.angular_velocity_max = 14.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.3
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.0))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		fade.add_point(0.2, Color(1, 1, 1, 0.62))
		fade.add_point(0.75, Color(1, 1, 1, 0.46))
		p.color_ramp = fade
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(p)
		p.position = _v.cell_pos(c) + Vector3(0, 0.55, 0)
	return root


## A mine or a charge is gone from the field.
func _drop(thing: Dictionary) -> void:
	if is_instance_valid(thing.get("node")):
		thing.node.queue_free()
	thing.erase("node")


## A small ball with a lit band round it.
func _ball(col: Color, lamp: Color, r: float) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = 16
	sp.rings = 8
	m.mesh = sp
	m.material_override = Models.mat(col, 0.6, 0.35)
	n.add_child(m)
	var band := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r * 1.04
	cy.bottom_radius = r * 1.04
	cy.height = r * 0.35
	cy.radial_segments = 16
	band.mesh = cy
	band.material_override = Models.glow(lamp, 1.0)
	n.add_child(band)
	return n


## A mine: a flat puck with a light on it.
func _disc() -> Node3D:
	var n := Node3D.new()
	for part in [[0.17, 0.045, Color("3a3f45"), 0.0], [0.1, 0.05, Color("565d64"), 0.03]]:
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = float(part[0]) * 0.9
		cy.bottom_radius = part[0]
		cy.height = part[1]
		cy.radial_segments = 18
		m.mesh = cy
		m.position.y = part[3]
		m.material_override = Models.mat(part[2], 0.6, 0.4)
		n.add_child(m)
	_blink(n, Vector3(0, 0.065, 0), 0.028, AMBER, 0.6)
	return n


## A light that goes on and off on something.
func _blink(on: Node3D, at: Vector3, r: float, col: Color, beat: float) -> void:
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = 10
	sp.rings = 5
	m.mesh = sp
	m.position = at
	m.material_override = Models.glow(col, 1.0)
	on.add_child(m)
	m.ready.connect(func():
		var tw := m.create_tween().set_loops()
		tw.tween_callback(m.hide).set_delay(beat)
		tw.tween_callback(m.show).set_delay(beat * 0.5))


## A rocket or a shell: a dark dart with a fire behind it.
func _shell(big := 1.0) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.045 * big
	cap.height = 0.42 * big
	m.mesh = cap
	m.rotation.x = PI / 2
	m.material_override = Models.mat(Color("5a5f66"), 0.6, 0.4)
	n.add_child(m)
	var fire := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.55 * big
	fire.mesh = q
	fire.position.z = 0.26 * big
	fire.material_override = BattleFx.paint("flare", Color(1.0, 0.75, 0.4, 1.0), true)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(fire)
	return n


## A shock baton, held in the fist: across the palm.
func _stick() -> Node3D:
	var n := Node3D.new()
	for part in [[0.019, 0.24, Color("22262b"), 0.0, false], [0.014, 0.42, Color("8fd8ff"), 0.32, true]]:
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = part[0]
		cy.bottom_radius = part[0]
		cy.height = part[1]
		cy.radial_segments = 10
		m.mesh = cy
		m.rotation.z = PI / 2
		m.position.x = -float(part[3])
		m.material_override = Models.glow(part[2], 1.0) if part[4] else Models.mat(part[2], 0.5, 0.5)
		n.add_child(m)
	return n


## The blade on the back of a gauntlet: a short flat thing, dark spine, edge
## that hums (BladeRig), in the frame of TrooperRig.hand_prop (z along his
## fingers, y out of his palm). Its own child slides in and out along z.
func _knife() -> Node3D:
	var n := Node3D.new()
	var slide := Node3D.new()
	n.add_child(slide)
	slide.position.z = -KNIFE
	var back := -0.062                 # (over his knuckles)
	var steel := SurfaceTool.new()
	var edge := SurfaceTool.new()
	for t in [steel, edge]:
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [z, left edge, left bevel, right bevel, right edge, half its thickness]
	var cut := [[-0.05, -0.019, -0.013, 0.013, 0.019, 0.0035], [KNIFE - 0.13, -0.017, -0.011, 0.011, 0.017, 0.003], [KNIFE - 0.05, -0.0005, 0.0, 0.0, 0.0005, 0.0006]]
	for i in cut.size() - 1:
		var a: Array = cut[i]
		var c: Array = cut[i + 1]
		for s: float in [1.0, -1.0]:
			var quad := func(tool: SurfaceTool, x0: int, x1: int, y0: float, y1: float):
				var p := [Vector3(a[x0], back + s * y0 * a[5], a[0]), Vector3(a[x1], back + s * y1 * a[5], a[0]),
					Vector3(c[x1], back + s * y1 * c[5], c[0]), Vector3(c[x0], back + s * y0 * c[5], c[0])]
				for v in ([0, 1, 2, 0, 2, 3] if s < 0.0 else [0, 2, 1, 0, 3, 2]):
					tool.add_vertex(p[v])
			quad.call(steel, 2, 3, 1.0, 1.0)
			quad.call(edge, 1, 2, 0.0, 1.0)
			quad.call(edge, 3, 4, 1.0, 0.0)
	var am := ArrayMesh.new()
	for t in [[steel, Models.mat(Color("5b626c"), 0.75, 0.32)], [edge, BladeRig._hum()]]:
		(t[0] as SurfaceTool).generate_normals()
		(t[0] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, t[1])
	var m := MeshInstance3D.new()
	m.mesh = am
	slide.add_child(m)
	return n
