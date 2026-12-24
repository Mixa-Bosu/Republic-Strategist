class_name DeckChart
extends Control
## The deck of a ship you could board as a hologram, on the boarding card
## (Casper, Dec 24: "a small deck plan on the boarding card. yeah draft that up
## and show me"). The first draft was drawn as flat boxes on a dark plate:
## "looks very blocky and AI like", "like a png slapped in there, doesnt really
## blend in with the UI of the option". So it is the real deck now (DeckStage:
## the one you fight on, roof off), as light on the card itself: amber when the
## card is picked, blue when it isn't. Hangar on the left, bridge on the right.
## Droids, crates, barricades and strongboxes stay off it: those you find out
## aboard. names: the big one, with every room's name.

const RUN_IN := 1.1            # seconds for the light to run from the hangar to the bridge
const HOLO := "
shader_type canvas_item;
render_mode blend_add;
uniform float warm = 0.0;      // 0 the blue of a pane, 1 the amber of what is picked
uniform float power = 1.0;
uniform float gain = 1.0;
uniform float head = 2.0;      // how far across the light has come
float lum(vec4 c) { return min(dot(c.rgb, vec3(0.35, 0.5, 0.15)) * gain, 1.0) * c.a; }
void fragment() {
	vec2 px = vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y)));
	vec4 c = texture(TEXTURE, UV);
	vec4 l = texture(TEXTURE, UV - vec2(px.x, 0.0));
	vec4 r = texture(TEXTURE, UV + vec2(px.x, 0.0));
	vec4 u = texture(TEXTURE, UV - vec2(0.0, px.y));
	vec4 d = texture(TEXTURE, UV + vec2(0.0, px.y));
	float light = lum(c);
	float edge = length(vec2(lum(r) - lum(l), lum(d) - lum(u)));
	float rim = min(abs(r.a - l.a) + abs(d.a - u.a), 1.0);
	float v = smoothstep(0.02, 0.5, light) * 0.55 + smoothstep(0.012, 0.24, edge) * 0.6 + rim * 0.5 + c.a * 0.07;
	v *= 0.9 + 0.1 * sin(UV.y / px.y * 1.6 - TIME * 3.0);
	float come = 1.0 - smoothstep(head - 0.1, head, UV.x);
	v = v * come + rim * come * smoothstep(head - 0.3, head - 0.1, UV.x) * 0.5;
	vec3 dark = mix(vec3(0.03, 0.2, 0.4), vec3(0.3, 0.19, 0.03), warm);
	vec3 bright = mix(vec3(0.72, 0.94, 1.0), vec3(1.0, 0.87, 0.62), warm);
	COLOR = vec4((dark * min(v * 2.0, 1.0) * (1.0 - smoothstep(0.3, 1.0, v)) + bright * smoothstep(0.15, 1.0, v)) * power, 1.0);
}
"
const NAME_PX := 14

var names := false
var warm := 0.0                        ## set by the card: 1 = it is picked
var power := 1.0
var _shot := {}
var _pic := TextureRect.new()
var _over := Control.new()             ## the names and the light that runs to the bridge
var _path := PackedVector2Array()      ## the way there, in tiles
var _long := 0.0
var _t := 0.0
var _hue := 0.0
var _tags := []                        ## the names: {rows, line, box}


func _init(with_names := false) -> void:
	names = with_names
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = HOLO
	_pic.material = m
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	resized.connect(_fit)


## Shows a ship from DeckStage.shoot(); {} = nothing yet.
func put(shot: Dictionary) -> void:
	if shot == _shot and not shot.is_empty():
		return
	_shot = shot
	_pic.texture = shot.get("tex")
	_path = _route() if not shot.is_empty() else PackedVector2Array()
	_long = 0.0
	for i in _path.size() - 1:
		_long += _path[i].distance_to(_path[i + 1])
	(_pic.material as ShaderMaterial).set_shader_parameter("gain", shot.get("gain", 1.0))
	again()
	_fit()


func empty() -> bool:
	return _shot.is_empty()


## The light runs in once more.
func again() -> void:
	_t = 0.0
	_light()


func _fit() -> void:
	if _shot.is_empty():
		_over.queue_redraw()
		return
	var room := size - (Vector2(0, 44) if names else Vector2.ZERO)      # (names stand above and below)
	var w := minf(room.x, room.y * float(_shot.aspect))
	_pic.size = Vector2(w, w / float(_shot.aspect))
	_pic.position = (size - _pic.size) * 0.5
	_over.size = size
	_tags = _place_names() if names else []
	_over.queue_redraw()


func _light() -> void:
	var u := clampf(_t / RUN_IN, 0.0, 1.0)
	var m := _pic.material as ShaderMaterial
	m.set_shader_parameter("head", lerpf(0.0, 1.45, u * u * (3.0 - 2.0 * u)))
	m.set_shader_parameter("warm", _hue)
	# (The big one has no lit card behind it. And the colour of the shader knows
	# nothing of modulate, so its fading goes in here.)
	m.set_shader_parameter("power", power * (1.2 if names else 1.0) * modulate.a)


func _process(delta: float) -> void:
	if _shot.is_empty() or not is_visible_in_tree():
		return
	_t += delta
	_hue = lerpf(_hue, warm, 1.0 - exp(-delta * 14.0))
	_light()
	_over.queue_redraw()


## The projector's disc under it, on the card.
static func floor_disc(ci: Control, how_warm: float) -> void:
	var at := Vector2(ci.size.x * 0.5, ci.size.y - 44.0)
	var tone := UITheme.LINE.lerp(UITheme.GOLD, how_warm)
	for ring in [[0.5, 0.35, 1.4], [0.34, 0.2, 1.0]]:
		var pts := PackedVector2Array()
		for i in 65:
			var a := TAU * i / 64.0
			pts.append(at + Vector2(cos(a), sin(a) * 0.2) * ci.size.x * float(ring[0]))
		if ring[0] == 0.5:
			ci.draw_colored_polygon(pts.slice(0, 64), Color(tone, 0.05))
		ci.draw_polyline(pts, Color(tone, float(ring[1])), float(ring[2]), true)


# ================================================================ names, and the way to the bridge

func _at(tile: Vector2, up := 0.0) -> Vector2:
	return _pic.position + DeckStage.spot(_shot, tile, up) * _pic.size


func _draw_over() -> void:
	if _shot.is_empty():
		return
	var tone := Color("d8f3ff").lerp(UITheme.AMBER_TEXT, _hue)
	_draw_runner(tone)
	var f := UITheme.font(500)
	var seen := clampf((_t - RUN_IN * 0.7) / 0.35, 0.0, 1.0)
	for t in _tags:
		if not t.line.is_empty():
			_over.draw_polyline(PackedVector2Array(t.line), Color(UITheme.LINE, 0.75 * seen), 1.0, true)
			_over.draw_circle(t.line[0], 2.2, Color(UITheme.TEXT, seen), true, -1.0, true)
		for l in t.rows:
			_over.draw_string_outline(f, l[1], l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX, 6, Color(UITheme.BG, 0.85 * seen))
		for l in t.rows:
			_over.draw_string(f, l[1], l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX, Color(UITheme.TEXT, seen))


## A light runs from the shuttle to the bridge every few seconds, with a tail.
func _draw_runner(tone: Color) -> void:
	if _path.size() < 2:
		return
	var tail := 9.0
	var secs := (_long + tail) / 13.0
	var s := fposmod(_t - RUN_IN * 0.8, secs + 1.6) * 13.0
	if _t < RUN_IN * 0.8 or s >= _long + tail:
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var glow := PackedColorArray()
	for i in 25:
		var at := s - tail * (1.0 - i / 24.0)
		if at < 0.0 or at > _long:
			continue
		var fade := pow(i / 24.0, 1.6) * clampf(minf(at, _long - at) / 1.5, 0.0, 1.0)
		pts.append(_at(_along(at), 0.1))
		cols.append(Color(tone, fade))
		glow.append(Color(tone, fade * 0.22))
	if pts.size() < 2:
		return
	var k := _pic.size.x / 640.0
	_over.draw_polyline_colors(pts, glow, maxf(4.0, 9.0 * k), true)
	_over.draw_polyline_colors(pts, cols, maxf(1.6, 2.6 * k), true)


func _along(s: float) -> Vector2:
	for i in _path.size() - 1:
		var l := _path[i].distance_to(_path[i + 1])
		if s <= l and l > 0.0:
			return _path[i].lerp(_path[i + 1], s / l)
		s -= l
	return _path[-1]


## Where the names go. A small room's stands behind it (across from its door)
## if nothing is there, or else as near as there is a free place, with a line to
## it. A big room's is on its floor, and so is that of one with no place near.
func _place_names() -> Array:
	var f := UITheme.font(500)
	var out := []
	var never := []                # rooms, corridors and other names
	for r in _shot.plan.rooms:
		never.append(_box_of(r.cells))
	for p in _shot.plan.pieces:
		if p.has("ways"):
			var o := Vector2i(p.mi, p.mj) * ShipDeck.MOD
			never.append(_box_of([o, o + Vector2i(2, 2)]))
	var hits := func(box: Rect2, all: Array) -> bool: return all.any(func(o): return box.intersects(o))
	for r in _shot.plan.rooms:
		var shapes := [_shape(f, [String(r.name)])]
		if String(r.name).contains(" "):
			shapes.append(_shape(f, Array(String(r.name).split(" "))))
		var pick: Dictionary = shapes[0]
		var room := _box_of(r.cells)
		var mid := room.get_center()
		var at := mid
		var line := false
		if r.kind in ["hangar", "bridge", "ops", "hold"]:
			at.y += room.size.y * 0.3
		else:
			var gap := (Vector2(r.door) - _mid_of(r.cells))
			var back := Vector2(-signf(gap.x), 0) if absf(gap.x) > absf(gap.y) and r.cells.size() < 12 or _beside(r) else Vector2(0, -signf(gap.y))
			var least := INF
			for shape in shapes:
				for k in 24:
					var way := back.rotated(TAU * k / 24.0)
					var half: Vector2 = (room.size + shape.box) * 0.5 + Vector2.ONE * 2.0
					var touch := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
					for n in 14:
						var cost := n * 9.0 + (0.0 if k == 0 else (6.0 if k % 6 == 0 else 14.0)) + (0.0 if shape == shapes[0] else 5.0)
						if cost >= least:
							break
						var there := mid + way * (touch + n * 9.0)
						var rect := Rect2(there - shape.box * 0.5, shape.box)
						if not Rect2(Vector2.ZERO, size).encloses(rect) or hits.call(rect, never):
							continue
						least = cost
						at = there
						pick = shape
						line = n > 0
			if least > 22.0:           # (shut in on all sides: on the room itself)
				at = mid + Vector2(0, room.size.y * 0.1)
				pick = shapes[-1]
				line = false
		var tag := Rect2(at - pick.box * 0.5, pick.box)
		never.append(tag)
		var ends := []
		if line:
			var from := at.clamp(room.position + Vector2.ONE * 3.0, room.end - Vector2.ONE * 3.0)
			ends = [from, from.clamp(tag.position, tag.end)]
		var rows := []
		for i in pick.rows.size():
			rows.append([pick.rows[i], (tag.position + Vector2((tag.size.x - float(pick.wide[i])) * 0.5, (i + 1) * (NAME_PX + 1.0) - 2.0)).round()])
		out.append({"rows": rows, "line": ends, "box": tag})
	return out


static func _shape(f: Font, rows: Array) -> Dictionary:
	var wide := rows.map(func(t): return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX).x)
	return {"rows": rows, "wide": wide, "box": Vector2(float(wide.max()) + 4.0, rows.size() * (NAME_PX + 1.0) + 2.0)}


static func _mid_of(cells: Array) -> Vector2:
	var m := Vector2.ZERO
	for c in cells:
		m += Vector2(c)
	return m / cells.size()


## Is a long room's door in one of its short sides' direction (left or right)?
static func _beside(r: Dictionary) -> bool:
	var xs: Array = r.cells.map(func(c): return c.x)
	return r.door.x < xs.min() or r.door.x > xs.max()


func _box_of(cells: Array) -> Rect2:
	var lo := Vector2(cells[0])
	var hi := lo
	for c in cells:
		lo = lo.min(Vector2(c))
		hi = hi.max(Vector2(c))
	lo -= Vector2(0.75, 0.75)
	hi += Vector2(0.75, 0.75)
	var box := Rect2(_at(lo, ShipDeck.CUT), Vector2.ZERO)
	for c in [Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]:
		box = box.expand(_at(c, 0.0))
	return box


## From the shuttle's nose to the middle of the bridge, module by module.
func _route() -> PackedVector2Array:
	var plan: Dictionary = _shot.plan
	var m := ShipDeck.MOD
	var walk := {}                 # the modules anybody can walk through
	var goal := Vector2i.ZERO
	var start := Vector2i.ZERO
	var table := Vector2(-99, -99)
	for p in plan.pieces:
		if p.has("ways"):
			walk[Vector2i(p.mi, p.mj)] = "hall"
	for r in plan.rooms:
		if not r.kind in ["hangar", "bridge", "ops", "hold"]:
			continue
		var at := Vector2i(_mid_of(r.cells).round()) / m
		for x in range(-1, 2):
			for y in range(-1, 2):
				walk[at + Vector2i(x, y)] = r.kind
		match String(r.kind):
			"bridge": goal = at
			"hangar": start = at
			"ops": table = Vector2(at * m) + Vector2.ONE
	var from := {start: start}
	var queue := [start]
	while not queue.is_empty() and not from.has(goal):
		var c: Vector2i = queue.pop_front()
		for w in [ShipDeck.EAST, ShipDeck.NORTH, ShipDeck.SOUTH, ShipDeck.WEST]:
			var n: Vector2i = c + w
			if not walk.has(n) or from.has(n):
				continue
			var door := ShipDeck._between(c, w)
			var big: bool = walk[c] == walk[n] and walk[c] != "hall"
			if not big and plan.grid[door.x][door.y] == ShipDeck.WALL:
				continue
			from[n] = c
			queue.append(n)
	if not from.has(goal):
		return PackedVector2Array()
	var pts := []
	var c := goal
	while c != start:
		# (Out of a cargo hold along its last column: the containers never reach that.)
		var last: bool = walk[c] == "hold" and String(walk.get(c + ShipDeck.EAST, "")) != "hold"
		pts.push_front(Vector2(c * m) + Vector2(2.0 if last else 1.0, 1.0))
		c = from[c]
	pts.push_front(Vector2(start * m) + Vector2(1.4, 1.0))
	pts[-1] = Vector2(pts[-1].x - 1.6, pts[-1].y)      # (as far as the table in the middle)
	var out := PackedVector2Array()
	for i in pts.size():
		var p: Vector2 = pts[i]
		if p.distance_to(table) < 0.1:
			for k in 9:        # round the operations table
				out.append(table + Vector2.from_angle(PI + PI * k / 8.0) * 2.6)
			continue
		if i == 0 or i == pts.size() - 1:
			out.append(p)
			continue
		var a: Vector2 = (pts[i - 1] - p).normalized()
		var b: Vector2 = (pts[i + 1] - p).normalized()
		if a.dot(b) < -0.99:
			out.append(p)
			continue
		for k in 6:                # round a corner, not on the spot
			var u := k / 5.0
			out.append((p + a * 1.4).lerp(p, u).lerp(p.lerp(p + b * 1.4, u), u))
	return out
