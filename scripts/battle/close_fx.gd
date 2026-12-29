class_name CloseFx
extends RefCounted
## Close combat, as it looks (v0.99): the vibrosword's cuts and how a man
## takes them, ducks them or stops them with his rifle, and the boot he puts
## into a droid before he shoots it from the next tile. DeckDroids and
## battle.gd have the rules. Every function gives back how long it takes.

const PACE := 1.25                 # a cut, against its clip
## [when the edge is there, where the clip is picked up, where it is let go]
const CUTS := {"swing": [0.78, 0.15, 1.65], "chop": [0.8, 0.2, 1.75], "leap": [1.72, 0.6, 2.75]}
const GAP := 1.12                  # between the two of them when it lands
const DUCK := {"rescue/dodge_back": 0.3, "rescue/dodge_left": 0.27, "rescue/dodge_right": 0.27}
const PARRY := 0.42                # his rifle is across him, seconds into the block
const KICK := "melee/kick2"
const KICK_AT := 0.7
const KICK_PACE := 1.3
const PALE := Color("bfe9ff")
const HOT := Color("ffc27a")

var _v: BattleView


func _init(view: BattleView) -> void:
	_v = view


## Right up to somebody. Returns when he is there. He stays until let_go().
func _up_to(u: Dictionary, to: Vector3, gap: float) -> float:
	var f := _v.fighter(u)
	if f == null:
		return 0.2
	var node := _v.v_of(u)
	var way := (to - node.position) * Vector3(1, 0, 1)
	var yaw := atan2(way.x, way.z)
	var far := way.length() - gap
	var spot := node.position + way.normalized() * far
	spot.y = _v.ground_height(spot.x, spot.z)
	spot = _v.step_to(node.position, spot)
	f.held = true
	f.target = {}
	f.stance = {"kind": Fighter.OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": spot, "yaw": yaw, "wall": false}
	return f._shift(spot, yaw, 0.18 + absf(far) * 0.2, false)


func _let_go(u: Dictionary) -> void:
	var f := _v.fighter(u)
	if f != null and not f.done:
		f.held = false
		f.settle()


# ================================================================ the sword

## what: {hit, dmg, blocked, killed}
func cut(u: Dictionary, who: Dictionary, what: Dictionary) -> float:
	var rig := _v._units[u.t.uid].rig as BladeRig
	var node := _v.v_of(who)
	var me := _v.v_of(u)
	var tf := _v.fighter(who)
	var tr := _v._units[who.t.uid].rig as TrooperRig
	var clip: String = "leap" if what.killed else ["swing", "chop"].pick_random()
	var beats: Array = CUTS[clip]
	var land := (float(beats[0]) - float(beats[1])) / PACE
	# He hears it coming and turns to it, out of whatever cover he had.
	var back := (me.position - node.position) * Vector3(1, 0, 1)
	if tf != null:
		tf.held = true
		tf.target = {}
		var stand := node.position
		if tf.stance.kind != Fighter.OPEN:
			stand = _v.fit(_v.cell_pos(who.cell), _v.cell_pos(who.cell))
		var yaw := atan2(back.x, back.z)
		tf.stance = {"kind": Fighter.OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": stand, "yaw": yaw, "wall": false}
		tf._shift(stand, yaw, 0.3, false)
	var lead := maxf(0.12, _up_to(u, _v.cell_pos(who.cell), GAP))
	var at := lead + land                      # when it lands
	_v.after(lead, func():
		if rig != null:
			rig.gesture(clip, 0.1, PACE, float(beats[1]), float(beats[2])))
	_v.after(maxf(0.0, at - 0.2), func():
		Sfx.play_at("blade_swing", me, 0.0, 0.06)
		_trail(rig, 0.34))
	if what.killed or what.hit:
		_v.after(at, func(): _bites(u, who, what))
	elif what.blocked or tr == null or not tr.armed or tr.sidearm or randf() < 0.4:
		# Steel on steel: his shield, or his rifle held across him.
		if tr != null:
			_v.after(maxf(0.0, at - PARRY / 1.3), func(): tr.gesture("melee/block", 0.1, 1.3))
		_v.after(at, func():
			var spot := (_v.hit_place(who) + (rig.tip() if rig != null else _v.hit_place(u))) * 0.5
			Sfx.play_at("blade_clash", node, 1.0, 0.05)
			_v.fx.sparks(spot, back.normalized() + Vector3.UP * 0.6, 22, PALE, 1.5)
			_v.fx.flash(spot, PALE, 3.0, 4.0, 0.16)
			if tf != null:
				tf.rock(-back.normalized(), 1.5)
			_v.grunt(who, "heave")
			_word(who, "Blocked" if what.blocked else "Miss"))
	else:
		var duck: String = DUCK.keys().pick_random()
		_v.after(maxf(0.0, at - float(DUCK[duck])), func():
			tr.gesture(duck, 0.08)
			_v.grunt(who, "heave", -3.0))
		_v.after(at, func(): _word(who, "Miss"))
	var end := at + (float(beats[2]) - float(beats[0])) / PACE
	var stand_at := _v.cell_pos(who.cell) + back.normalized() * GAP
	var over := maxf(end, at + 1.55) if what.killed else end      # (until he has fallen)
	_v.aim.duel(u, who, stand_at, at, over, what.killed)
	_v.after(end, func():
		_let_go(u)
		if who.hp > 0:
			_let_go(who))
	return over + 0.25


## A word over him, low enough for the camera that is in close.
func _word(who: Dictionary, what: String) -> void:
	_v._float_text(_v.v_of(who).position + Vector3(0, 1.9, 0), what, PALE)


## The edge goes home.
func _bites(u: Dictionary, who: Dictionary, what: Dictionary) -> void:
	var node := _v.v_of(who)
	var me := _v.v_of(u)
	var push := ((node.position - me.position) * Vector3(1, 0, 1)).normalized()
	var spot := _v.hit_place(who)
	Sfx.play_at("blade_hit", node, 1.0, 0.05)
	_v.fx.sparks(spot - push * 0.15, Vector3.UP * 0.7 - push * 0.4, 14, HOT, 1.2)
	_v.fx.flash(spot, PALE, 2.0, 3.0, 0.12)
	if int(what.dmg) > 0:
		_v._float_text(node.position + Vector3(0, 1.9, 0), "-%d" % int(what.dmg), Color("ff8080"))
	if what.killed:
		_v.die(who, push * 2.2 + Vector3(0, 0.6, 0))
		# He folds over it at once, then goes down on his knees and his side.
		var gone := _v._units[who.t.uid].rig as TrooperRig
		if gone != null:
			gone.play_death("death_front", 0.22, 1.25)
		return
	var f := _v.fighter(who)
	if f != null:
		f.rock(push, 1.8)
	var tr := _v._units[who.t.uid].rig as TrooperRig
	if tr != null:
		tr.gesture(["melee/react_gut", "melee/react_left"].pick_random(), 0.08, 1.15)
	_v.grunt(who, "hurt")


## The light the edge leaves in the air: a ribbon between the middle of the
## blade and its tip, for as long as it is moving.
func _trail(rig: BladeRig, time: float) -> void:
	if rig == null:
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	_v._fx.add_child(mi)
	var been := []                 # [tip, middle, when]
	var home := _v._fx.global_transform.affine_inverse()
	const FADE := 0.16
	var tw := _v._tw()
	tw.bind_node(mi)
	tw.tween_method(func(t: float):
		if is_instance_valid(rig) and rig.is_inside_tree() and t < time:
			been.append([home * rig.tip(), home * rig.middle(), t])
		while not been.is_empty() and t - float(been[0][2]) > FADE:
			been.pop_front()
		im.clear_surfaces()
		if been.size() < 2:
			return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for b in been:
			var k := 1.0 - (t - float(b[2])) / FADE
			im.surface_set_color(Color(PALE, 0.55 * k))
			im.surface_add_vertex(b[0])
			im.surface_set_color(Color(PALE, 0.0))
			im.surface_add_vertex(b[1])
		im.surface_end(), 0.0, time + FADE, time + FADE)
	tw.tween_callback(mi.queue_free)


# ================================================================ your men

## Does he put his boot into it first? Only a droid that this shot kills, from
## the next tile, on your turn, aboard a ship. (Asked more than once for the
## same shot: it has to say the same every time.)
func boots(u: Dictionary, target: Dictionary) -> bool:
	var r = _v.rules
	if r == null or r.deck.is_empty() or not r.player_turn or u.side != Game.REPUBLIC or target.hp > 0:
		return false
	if maxi(absi(u.cell.x - target.cell.x), absi(u.cell.y - target.cell.y)) > 1 or not target.t.get("droid", false):
		return false
	if target.get("turret", false) or target.has("bubble_max") or String(u.get("weapon", "")) == "sniper":
		return false
	var f := _v.fighter(u)
	return f != null and f.free and not f.done and (f.rig as TrooperRig).armed and (f.rig as TrooperRig).has_clip(KICK)


## How long before he has it in his sights after that.
func boot_time(u: Dictionary, target: Dictionary) -> float:
	var far := ((_v.v_of(target).position - _v.v_of(u).position) * Vector3(1, 0, 1)).length() - 1.0
	return 0.18 + absf(far) * 0.2 + KICK_AT / KICK_PACE + 0.32


func boot(u: Dictionary, target: Dictionary) -> void:
	var node := _v.v_of(target)
	var lead := _up_to(u, node.position, 1.0)
	var tr := _v._units[u.t.uid].rig as TrooperRig
	_v.after(lead, func():
		tr.gesture(KICK, 0.1, KICK_PACE)
		_v.grunt(u, "heave", 0.0, 0.2))
	_v.after(lead + KICK_AT / KICK_PACE, func():
		var push := ((node.position - _v.v_of(u).position) * Vector3(1, 0, 1)).normalized()
		Sfx.play_at("hit", node, 1.0, 0.05, 0.7)
		_v.fx.sparks(_v.hit_place(target), push + Vector3.UP * 0.4, 10, HOT, 0.9)
		var tf := _v.fighter(target)
		if tf != null:
			tf.held = true
			tf.rock(push, 3.0)
		var to := node.position
		for i in 3:
			if _v.open_ground(to + push * 0.3):
				to += push * 0.16
		to = _v.step_to(node.position, to)
		var tw := _v._tw().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.bind_node(node)
		tw.tween_property(node, "position", Vector3(to.x, _v.ground_height(to.x, to.z), to.z), 0.24))
	_v.after(boot_time(u, target) - 0.06, func():
		tr.end_gesture()
		var f := _v.fighter(u)
		if f != null:
			f.held = false)
