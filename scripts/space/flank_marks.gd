class_name FlankMarks
extends RefCounted
## What a space battle shows of flanking (Flanks has the rules): the arcs round
## a big enemy you point at or shoot at, faint at her bow, red at her stern; the
## way round behind her for a ship that was told to; and the red arc on one of
## yours that is being hit from there. SpaceView draws, and lends its helpers.

const SC := preload("res://scripts/space_combat.gd")
const GAP := 0.07              ## radians left open between the arcs
const FAINT := Color("9fe0ff")
const WARM := Color("ff8d7a")
const HOT := Color("ff5a4a")

var view   ## the SpaceView
var _t := 0.0


func _init(v) -> void:
	view = v


func draw(b: Dictionary, delta: float) -> void:
	_t += delta
	var shown := {}
	for id in view._sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not _seen(u) or not Flanks.turns(u):
			continue
		var t: Dictionary = Game.space.unit_by_id(b, int(u.get("target", -1)))
		if _seen(t) and u.order.type in ["focus", "attack", "hold"]:
			shown[t.id] = t
			if u.order.get("flank", false):
				_way(u, t)
	var over: Dictionary = Game.space.unit_by_id(b, view._hover_uid)
	if _seen(over) and over.side != Game.REPUBLIC:
		shown[over.id] = over
	for t in shown.values():
		if Flanks.weak(t):
			_foe(t)
	for u in Game.space.alive(b, Game.REPUBLIC):
		var part := Flanks.hit_part(b, u)
		if part != Flanks.BOW and _seen(u):
			_ours(b, u, part)


func _seen(u: Dictionary) -> bool:
	return not u.is_empty() and u.hull > 0.0 and not u.gone and view._units.has(u.id) and not view._units[u.id].out


## Her front, sides and stern, and what a hit there is worth.
func _foe(t: Dictionary) -> void:
	var r := _r(t)
	_arc(t, r, -Flanks.BOW_ARC, Flanks.BOW_ARC, Color(FAINT, 0.35), 1.5)
	for s in [1.0, -1.0]:
		_arc(t, r, s * Flanks.BOW_ARC, s * Flanks.STERN_ARC, Color(WARM, 0.65), 2.0)
		_word(t, r, s * (Flanks.BOW_ARC + Flanks.STERN_ARC) * 0.5, Flanks.SIDE, WARM)
	_arc(t, r, Flanks.STERN_ARC, TAU - Flanks.STERN_ARC, Color(HOT, 0.95), 3.5)
	_word(t, r, PI, Flanks.STERN, HOT)


## One of yours, hit where it hurts: that arc pulses, on the side it comes from.
func _ours(b: Dictionary, u: Dictionary, part: int) -> void:
	var by: Dictionary = Game.space.unit_by_id(b, int(u.flanked.by))
	var col := Color(HOT, 0.6 + 0.3 * sin(_t * 5.0))
	if part == Flanks.ASTERN:
		_arc(u, _r(u), Flanks.STERN_ARC, TAU - Flanks.STERN_ARC, col, 3.0)
	else:
		var s := 1.0
		if not by.is_empty():
			s = signf(angle_difference(float(u.face), (by.pos - u.pos).angle()))
		_arc(u, _r(u), s * Flanks.BOW_ARC, s * Flanks.STERN_ARC, col, 3.0)


## The way she'll fly round behind t, dashed, with an arrow at the end.
func _way(u: Dictionary, t: Dictionary) -> void:
	var reach: float = Game.space.reach(u)
	var at: Vector2 = u.pos
	var low: float = view._units[u.id].node.position.y
	var high: float = view._units[t.id].node.position.y
	var pts := PackedVector2Array()
	for i in 90:
		if i > 0:
			at = at.move_toward(Flanks.way_round(at, t, reach), reach * 0.06)
		var w: Vector3 = view.to_world(at) + Vector3.UP * lerpf(low, high, minf(1.0, i / 30.0))
		if view._cam.is_position_behind(w):
			return
		pts.append(view._cam.unproject_position(w))
		if Flanks.behind(at, t, reach):
			break
	if pts.size() < 4:
		return          # (she is there)
	for i in range(0, pts.size() - 2, 2):
		view._overlay.draw_line(pts[i], pts[i + 1], Color(WARM, 0.85), 2.0, true)
	var tip := pts[-1]
	var way := (tip - pts[-3]).normalized() * 11.0
	view._overlay.draw_colored_polygon(PackedVector2Array([tip + way, tip - way * 0.4 + way.orthogonal() * 0.6, tip - way * 0.4 - way.orthogonal() * 0.6]), Color(WARM, 0.95))


func _r(u: Dictionary) -> float:
	return float(view._units[u.id].size) * 0.72


## A point round a ship on the screen, `a` radians off her bow.
func _at(u: Dictionary, r: float, a: float):
	var v: Dictionary = view._units[u.id]
	var yaw := float(v.yaw) - a       # (the map turns the other way round)
	var w: Vector3 = v.node.position + Vector3(sin(yaw), 0, cos(yaw)) * r
	return null if view._cam.is_position_behind(w) else view._cam.unproject_position(w)


func _arc(u: Dictionary, r: float, from: float, to: float, col: Color, wide: float) -> void:
	var gap := GAP * signf(to - from)
	var pts := PackedVector2Array()
	var n := maxi(4, int(absf(to - from) * 9.0))
	for i in n + 1:
		var p = _at(u, r, lerpf(from + gap, to - gap, float(i) / n))
		if p == null:
			return
		pts.append(p)
	view._overlay.draw_polyline(pts, col, wide, true)


func _word(u: Dictionary, r: float, a: float, worth: float, col: Color) -> void:
	var p = _at(u, r * 1.16, a)
	if p == null or view._radius(u) < 26.0:
		return      # (too far off to read)
	var f := UITheme.font(600)
	var text := "+%d%%" % roundi((worth - 1.0) * 100.0)
	var q: Vector2 = p + Vector2(-30, 5)
	view._overlay.draw_string_outline(f, q, text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 4, Color(0, 0.03, 0.06, 0.7))
	view._overlay.draw_string(f, q, text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, col)
