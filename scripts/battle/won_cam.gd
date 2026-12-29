class_name WonCam
extends Control
## The end of a won fight: the camera comes down in front of the men who are
## left, they turn to it and cheer, and what they have won stands under them.
## A click or a key goes on. Which fights have it: battle.gd, _seen_out.

signal over

const DOWN := 1.15             # seconds: the way there
const HOLDS := 2.9             # ... and before the black
const BLACK := 0.4
const FOV := 40.0
const TOGETHER := 4.6          # metres: who stands with whom
const MOST := 5
## What each of them does, one after the other, and when the next one follows
## (seconds: before his arms are down). Then he has his rifle in both hands again.
const CHEERS := [["life/cheer", "life/thumbs_up"], ["life/thumbs_up", "life/cheer"], ["melee/battlecry", "life/cheer"], ["life/cheer"], ["life/thumbs_up", "life/cheer"]]
const NEXT := {"life/cheer": 1.2, "melee/battlecry": 1.6, "life/thumbs_up": 1.5}
const FAR := [4.0, 4.7, 5.6, 6.6]      # metres from the middle of them
const WIDE := [7.5, 9.0, 11.0, 13.5]   # ... where few of them stand together: half of them are to be in the picture
const ASKED := 16              # so many places with room for a camera are looked at more closely, the best ones first
const HIGHER := 0.3            # metres up for each metre further off than FAR
const FRAME := Rect2(0.04, 0.1, 0.92, 0.82)      # of the picture: what the bars leave of it
const LOOKS := 0.8             # metres over the ground
const DRIFT := 0.45
const LOW := 6.0               # metres over the ground
const HELD := [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK, KEY_PRINT]     # no key to go on with

var view: BattleView
var playing := false
var _from := {}                # {pos, look, fov}
var _to := {}
var _bend := Vector3.ZERO
var _side := Vector3.ZERO
var _t := 0.0
var _out := -1.0               # when it began to go black
var _cut := false
var _bars: Array[ColorRect] = []
var _black: ColorRect
var _words: HBoxContainer
var _fight := 0                # which one this is the end of


func _init(v: BattleView) -> void:
	view = v
	process_priority = 21      # (after everything that moves the men or the camera)
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			skip())


func _input(e: InputEvent) -> void:
	if playing and e is InputEventKey and e.pressed and not e.echo and not e.keycode in HELD:
		skip()
		get_viewport().set_input_as_handled()


## False if there is nobody to look at or no room for a camera: the fight ends
## as seen from above.
func begin(units: Array, title: String, place: String) -> bool:
	var all := units.filter(func(u): return u.side == Game.REPUBLIC and u.hp > 0 and view._units.has(u.t.uid) \
		and view._units[u.t.uid].rig is TrooperRig and (view._units[u.t.uid].node as Node3D).visible)
	if all.is_empty():
		return false
	view.aim._grid = view._grid
	var spot := _spot(all)
	if spot.is_empty():
		return false
	var men: Array = spot.men
	_fight = view.rules._fight
	var cam := view.camera
	var fwd := -cam.global_transform.basis.z
	var deep := clampf((cam.global_position.y - spot.look.y) / maxf(-fwd.y, 0.05), 2.0, 60.0)
	_from = {"pos": cam.global_position, "look": cam.global_position + fwd * deep, "fov": cam.fov}
	_to = {"pos": spot.pos, "look": spot.look, "fov": FOV}
	_side = ((spot.look - spot.pos) as Vector3).cross(Vector3.UP).normalized()
	if view.aim.blocked(spot.pos + _side * DRIFT, AimCam.LENS) or view.aim.blocked(spot.pos + _side * DRIFT * 0.5, AimCam.LENS):
		_side = Vector3.ZERO
	_bend = (_from.pos as Vector3).lerp(spot.pos, 0.55) + Vector3.UP * (_from.pos as Vector3).distance_to(spot.pos) * 0.1
	# (From down by the last droid it is a cut, the camera doesn't climb first.)
	var low := cam.global_position.y - view.ground_height(cam.global_position.x, cam.global_position.z) < LOW
	_cut = low or not _way_clear()
	_t = DOWN - 0.5 if low else 0.0
	view.aim.lend()
	playing = true
	_dress(title, place)
	for i in men.size():
		_cheers(men[i], spot.pos, i)
	# (The others can be in the picture too.)
	for u in all:
		if not men.any(func(m): return is_same(m, u)):
			_cheers(u, spot.pos, randi() % 5)
	return true


func skip() -> void:
	if playing and _out < 0.0:
		_out = _t


# ================================================================ who, and from where

## The most of them that stand near each other.
func _together(men: Array) -> Array:
	var best: Array = []
	for m in men:
		var at: Vector3 = _at(m)
		var near := men.filter(func(o): return _at(o).distance_to(at) < TOGETHER)
		near.sort_custom(func(a, b): return _at(a).distance_squared_to(at) < _at(b).distance_squared_to(at))
		if near.size() > best.size():
			best = near.slice(0, MOST)
	return best


## Half of them, those who stand nearest to each other.
func _half(men: Array) -> Array:
	var best: Array = []
	var least := INF
	for m in men:
		var at: Vector3 = _at(m)
		var near := men.duplicate()
		near.sort_custom(func(a, b): return _at(a).distance_squared_to(at) < _at(b).distance_squared_to(at))
		near.resize(ceili(men.size() * 0.5))
		var wide: float = _at(near[-1]).distance_to(at)
		if wide < least:
			least = wide
			best = near
	return best


func _at(u: Dictionary) -> Vector3:
	return (view._units[u.t.uid].node as Node3D).global_position


## The best view of them there is: {pos, look, men}, or {}.
func _spot(all: Array) -> Dictionary:
	var men := _together(all)
	var tries := _views(men, all, FAR, 24)
	if men.size() * 2 < all.size():
		tries.append_array(_views(_half(all), all, WIDE, 16))
	tries.sort_custom(func(a, b): return a.worth > b.worth)
	var best := {}
	var most := -INF
	var asked := 0
	for t: Dictionary in tries:
		if t.worth <= most or asked >= ASKED:
			break
		if not view.aim._spot_ok(t.pos, t.look, t.pos + (t.look - t.pos).normalized() * 1.6, {}):
			continue
		asked += 1
		var worth: float = t.worth
		for m in t.men:
			for h: float in [0.5, 1.4]:
				worth -= 0.0 if view.aim._sees(t.pos, _at(m) + Vector3(0, h, 0), true) else 0.55
		if worth > most:
			most = worth
			best = t
	return best


## Places from which all of `men` are in the picture, nobody before anybody else,
## as near as that goes. Nobody of `all` cut off by the edge of it.
func _views(men: Array, all: Array, fars: Array, steps: int) -> Array:
	var mid := Vector3.ZERO
	for m in men:
		mid += _at(m) / men.size()
	var look := mid + Vector3(0, LOOKS, 0)
	var size := view.get_viewport().get_visible_rect().size
	var tries := []
	for far: float in fars:
		for i in steps:
			var out := Vector3.BACK.rotated(Vector3.UP, TAU * i / steps)
			var pos := mid + out * far
			pos.y = maxf(view.ground_height(pos.x, pos.z), mid.y - 0.6) + (1.15 if far < 5.0 else 1.45) + maxf(0.0, far - 6.6) * HIGHER
			var lens := view.aim._lens(pos, look, FOV, Vector2(0.5, 0.5), size.x / maxf(size.y, 1.0))
			var worth := 0.0
			var whole := 0
			var boxes := []
			for m in men:
				var b := AimCam._box_at(lens, _at(m), BattleView.UNIT_HEIGHT, 0.4)
				if b.has_area() and FRAME.encloses(b):
					whole += 1
					worth += 1.0 + b.size.y * 0.8
				for o: Rect2 in boxes:
					worth -= AimCam._share(o, b) * 1.2
				boxes.append(b)
			for m in all:
				var b := AimCam._box_at(lens, _at(m), BattleView.UNIT_HEIGHT, 0.4)
				if b.size.y > 0.3 and FRAME.intersects(b) and not FRAME.encloses(b):
					worth -= 0.6
			if whole > 0:
				tries.append({"pos": pos, "look": look, "worth": worth, "men": men})
	return tries


func _way_clear() -> bool:
	for i in range(1, 40):
		if view.aim.blocked(_way(i / 40.0), AimCam.LENS * 0.7):
			return false
	return true


func _way(e: float) -> Vector3:
	return (_from.pos as Vector3).lerp(_bend, e).lerp(_bend.lerp(_to.pos, e), e)


# ================================================================ the men

## He gets up, turns most of the way to the camera and lets it out.
func _cheers(u: Dictionary, cam: Vector3, i: int) -> void:
	var f := view.fighter(u)
	var to := cam - _at(u)
	var yaw: float = atan2(to.x, to.z) + [0.25, -0.3, 0.1, -0.15, 0.35][i % 5]
	if f != null:
		f.stands_easy(yaw)
	var at: float = (0.75 if not _cut else 0.45) + [0.0, 0.22, 0.12, 0.38, 0.3][i % 5]
	_after(at, func(): view.grunt(u, "cheer"))
	for clip: String in CHEERS[i % CHEERS.size()]:
		_after(at, func():
			var v: Dictionary = view._units.get(u.t.uid, {})
			if not v.is_empty() and is_instance_valid(v.rig):
				(v.rig as TrooperRig).gesture(clip, 0.3))
		at += float(NEXT[clip])


## (A tween of this node: nothing of it goes on once the film is over.)
func _after(delay: float, f: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func(): if playing: f.call())


# ================================================================ the picture

func _dress(title: String, place: String) -> void:
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = bar.anchor_top
		add_child(bar)
		_bars.append(bar)
	# In the lower bar: over the picture they would lie on somebody's boots.
	_words = HBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.anchor_right = 1.0
	_words.anchor_top = 1.0 - Cinematic.BAR
	_words.anchor_bottom = 1.0
	_words.add_theme_constant_override("separation", 16)
	add_child(_words)
	for l: Array in [[place, 22, 500, UITheme.LINE], [title.trim_suffix("."), 44, 600, UITheme.TEXT]]:
		if String(l[0]) == "":
			continue
		var w := Label.new()
		w.text = l[0]
		w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		w.size_flags_vertical = Control.SIZE_FILL
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_theme_font_override("font", UITheme.font(l[2]))
		w.add_theme_font_size_override("font_size", l[1])
		w.add_theme_color_override("font_color", l[3])
		_words.add_child(w)
	_words.modulate.a = 0.0
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_black)
	add_child(_black)


func _process(delta: float) -> void:
	if not playing:
		return
	if view.rules._left(_fight):           # (a save loaded)
		playing = false
		over.emit()
		return
	_t += minf(delta, 0.1)
	var e := TrooperRig.ease(_t, 0.0, DOWN) if not _cut else (0.0 if _t < 0.25 else 1.0)
	var pos := _way(e)
	var look: Vector3 = (_from.look as Vector3).lerp(_to.look, e)
	var goes := smoothstep(DOWN * 0.7, DOWN + HOLDS + BLACK, _t)
	pos += _side * DRIFT * goes
	view.camera.fov = lerpf(_from.fov, _to.fov, e)
	view.camera.look_at_from_position(pos, look, Vector3.UP)
	var bar := Cinematic.BAR * TrooperRig.ease(_t, 0.0, 0.6)
	_bars[0].anchor_bottom = bar
	_bars[1].anchor_top = 1.0 - bar
	_words.modulate.a = TrooperRig.ease(_t, DOWN * 0.8, DOWN * 0.8 + 0.4)
	if _out < 0.0 and _t >= DOWN + HOLDS:
		_out = _t
	if _out >= 0.0:
		_black.color.a = clampf((_t - _out) / BLACK, 0.0, 1.0)
		if _t >= _out + BLACK + 0.05:
			playing = false
			over.emit()
