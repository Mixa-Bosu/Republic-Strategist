class_name FleetOrders
extends RefCounted
## Orders for several ships at once in a space battle (v0.68): routes with
## more than one stop, "fight on the way", and groups on the number keys.
## SpaceView owns the mouse and the keys and calls in here; what the orders
## do is in space_combat.gd (_act, _next_order).
##
## Shift + right-click   a stop at the end of the route
## Ctrl + right-click    head there, but stop to fight ("sweep")
## Ctrl + 1 to 9         the selected ships are that group now
## Shift + 1 to 9        pick a group; again: the camera goes there
## Ctrl + A              every ship that can fly

const SC := preload("res://scripts/space_combat.gd")
const STOPS := 8            ## the longest route a ship keeps in mind
const FRIEND := Color("5fe08a")   # the same as SpaceView's
const FOE := Color("ff5a4a")
const OURS := Color("9fe0ff")
const THEIRS := Color("ff8d7a")

var view   ## the SpaceView


func _init(v) -> void:
	view = v


## The selected ships to a spot on the map, keeping the group's shape: each
## one goes the same way from where she is (or where her route ends).
func send(p: Vector2, add := false, sweep := false) -> void:
	var b: Dictionary = view._data()
	p = p.clamp(Vector2.ZERO, SC.MAP)
	var movers: Array = []
	var mid := Vector2.ZERO
	for id in view._sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			movers.append(u)
			mid += _route_end(b, u) if add else u.pos
	if movers.is_empty():
		return
	mid /= movers.size()
	for u in movers:
		var off: Vector2 = ((_route_end(b, u) if add else u.pos) - mid).limit_length(420.0)
		give(u, {"type": "sweep" if sweep else "move", "point": (p + off).clamp(Vector2.ZERO, SC.MAP)}, add)
	view._markers.append({"pos": view.to_world(p), "t": 0.0, "col": FOE if sweep else FRIEND, "kind": "move"})
	Sfx.play("ui_confirm")


## One order to one ship. It stands even with AUTO on. Added to a route she is
## still flying it waits its turn; otherwise she does it now.
func give(u: Dictionary, order: Dictionary, add := false) -> void:
	order.player = true
	if add and u.order.get("player", false) and String(u.order.type) in ["move", "sweep", "focus"]:
		var then: Array = u.order.get_or_add("then", [])
		if then.size() < STOPS - 1:
			then.append(order)
		return
	u.order = order


## Every leg of a ship's route: the order she is on, then the stops after it.
func route(u: Dictionary) -> Array:
	return [u.order] + u.order.get("then", [])


## Where a leg takes her on the map (or null: she has no place to go to).
func _leg_end(b: Dictionary, leg: Dictionary):
	if leg.get("type", "") in ["move", "sweep"]:
		return leg.point
	if leg.get("type", "") == "focus":
		var t: Dictionary = Game.space.unit_by_id(b, int(leg.get("target", -1)))
		if not t.is_empty() and t.hull > 0.0 and not t.gone:
			return t.pos
	return null


func _route_end(b: Dictionary, u: Dictionary) -> Vector2:
	var at: Vector2 = u.pos
	if u.order.get("player", false):
		for leg in route(u):
			var p = _leg_end(b, leg)
			if p != null:
				at = p
	return at


# ---- drawing

## The routes of the ships you picked: a dashed line from stop to stop, red
## where they fight their way or go for somebody, with the stops numbered when
## there are several. Ships sent off together share one line; the small rings
## at the end are where each of them stops.
func draw_routes(b: Dictionary, ships: Array) -> void:
	var packs := {}
	for u in ships:
		packs.get_or_add(route(u).map(func(leg): return [leg.type, leg.get("target", -1)]), []).append(u)
	for pack in packs.values():
		var from := Vector3.ZERO
		for u in pack:
			var at: Vector3 = view._units[u.id].node.position
			from += Vector3(at.x, 0, at.z) / pack.size()
		var legs := route(pack[0])
		for i in legs.size():
			var to := Vector3.ZERO
			var n := 0
			for u in pack:
				var p = _leg_end(b, route(u)[i])
				if p != null:
					to += view.to_world(p)
					n += 1
			if n == 0:
				continue
			to /= n
			var col := OURS if legs[i].type == "move" else THEIRS
			view._line3d(from, to, Color(col, 0.75 if i == 0 else 0.55), true)
			view._ring(to, 0.35, Color(col, 0.8), 1.5, false)
			if legs.size() > 1 and not view._cam.is_position_behind(to):
				view._overlay.draw_string(UITheme.font(), view._cam.unproject_position(to) + Vector2(10, -8), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col, 0.95))
			from = to
		if pack.size() > 1 and legs[-1].type != "focus":
			for u in pack:
				view._ring(view.to_world(route(u)[-1].point), 0.2, Color(OURS if legs[-1].type == "move" else THEIRS, 0.55), 1.0, false)


## While you hold Shift: where the next stop would join on.
func draw_next_stop(b: Dictionary) -> void:
	if view._turning or view._dragging or view._sel.is_empty() or not Input.is_key_pressed(KEY_SHIFT):
		return
	var hit = view._ground(view.get_viewport().get_mouse_position())
	if hit == null:
		return
	var mid := Vector2.ZERO
	var n := 0
	for id in view._sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.speed > 0.0:
			mid += _route_end(b, u)
			n += 1
	if n > 0:
		var col := THEIRS if Input.is_key_pressed(KEY_CTRL) or (view._pick_move and view._pick_sweep) else OURS
		view._line3d(view.to_world(mid / n), hit, Color(col, 0.35), true)
		view._ring(hit, 0.35, Color(col, 0.5), 1.5, true)


# ---- groups
# u.group is a ship's number; 0 = none (you took her out of hers). They start
# out sorted for you: the capital ships, their escorts, the squadrons.

func sort_groups(b: Dictionary) -> void:
	var mine: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return SC.stats(u.kind).speed > 0.0)
	for u in mine:
		if u.has("group"):
			continue
		var kin := _kin(u)
		var by: Dictionary = b.get_or_add("group_kin", {})
		if not by.has(kin):
			var n := 1
			while n < 9 and (by.values().has(n) or mine.any(func(x): return int(x.get("group", 0)) == n)):
				n += 1
			by[kin] = n
		u.group = by[kin]


func _kin(u: Dictionary) -> String:
	return "wings" if SC.stats(u.kind).get("fighter", false) else ("capital" if SC.cls_of(u.kind) == "capital" else "escort")


func group(b: Dictionary, n: int) -> Array:
	return Game.space.alive(b, Game.REPUBLIC).filter(func(u): return int(u.get("group", 0)) == n)


func make_group(n: int) -> void:
	var b: Dictionary = view._data()
	if b.is_empty():
		return
	var picked: Array = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return view._sel.has(u.id) and u.has("group"))
	if picked.is_empty():
		view._toast("Select the ships first, then Ctrl+%d makes them group %d." % [n, n])
		return
	for u in group(b, n):
		u.group = 0
	for u in picked:
		u.group = n
	view._toast("Group %d: %s." % [n, picked[0].name if picked.size() == 1 else "%d ships" % picked.size()])
	Sfx.play("ui_confirm")


## Selects a group. The same number again takes the camera to it.
func pick_group(n: int) -> void:
	var b: Dictionary = view._data()
	if b.is_empty():
		return
	var list := group(b, n)
	if list.is_empty():
		view._toast("Nobody is in group %d. Select ships and press Ctrl+%d." % [n, n])
		return
	var same: bool = list.size() == view._sel.size() and list.all(func(u): return view._sel.has(u.id))
	view._hud.wheel.close()
	view._sel.clear()
	var mid := Vector2.ZERO
	for u in list:
		view._sel[u.id] = true
		mid += u.pos
	if same:
		view._end_film()
		view._follow = -1
		view._cam.go(view.to_world(mid / list.size()))
	Sfx.play("ui_click")


## Every ship you have that can fly (the squadrons keep to their own work).
func select_all() -> void:
	var b: Dictionary = view._data()
	if b.is_empty():
		return
	view._hud.wheel.close()
	view._sel.clear()
	for u in Game.space.alive(b, Game.REPUBLIC):
		if SC.stats(u.kind).speed > 0.0 and not SC.stats(u.kind).get("fighter", false):
			view._sel[u.id] = true
	Sfx.play("ui_click")
