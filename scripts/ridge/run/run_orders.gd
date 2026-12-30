class_name RunOrders
extends Control
## What Rook can tell Epsilon to do. Look at him and five short lines stand over
## his helmet; the mouse wheel goes through them, E (or the wheel's button) gives
## the one that's lit. Told to take a position, a mark lies on the ground where
## you look, behind whatever stands there, and E sends him to it.
##
## RunPart asks takes_e() before anything else has the key.

const REACH := 14.0              ## metres off him that you can still tell him something
const ASKED := 2.5               ## seconds it stays, in a fight, once the wheel has turned
const MOST := 24.0               ## metres to the mark
const LOST := 40.0               ## metres you can go without him before he says so
const NEAR := 16.0               ## droids nearer than this that know nothing: not a word
const WIDE := 186.0              # of the pane inside, and one line of it
const HIGH := 27.0
const EDGE := 18.0
const OVER := 0.30               # metres over the middle of his head

enum {COME, WAIT, PLACE, HOLD, AFTER_ME}
const LINES := ["Follow me", "Wait here", "Take position", "Hold fire", "Fire when I fire"]
const FREELY := "Fire freely"
## Order -> what Rook says, what Epsilon may answer, and the sign for it (RunHands).
const SAYS := {
	"come": ["On me.", ["Coming.", "Right behind you."]],
	"stay": ["Wait here.", ["I'm not going far.", "Alright."]],
	"there": ["Over there.", ["On my way."]],
	"hold": ["Hold your fire.", ["Holding."]],
	"go": ["Fire when you like.", ["About time."]],
	"after me": ["When I fire.", ["After you."]],
}

var part: RunPart
var land: RunLand
var pick := COME                 ## the line that's lit
var placing := false             ## the mark is out
var spot := {}                   ## where it lies: {hide, out, low, yaw, ok}
var _w := 0.0                    # how much of the pane is there
var _on := false                 # you look at him
var _on_t := 0.0
var _off_t := 9.0
var _asked := 0.0
var _saw := 0.0
var _pane: PanelContainer
var _rows: _Rows
var _mark: _Mark
var _last := {}                  # who -> what he said last
var _said := -9.0                # when one was given last (RunPart.clock)
var _was_out := false
var _rmb := false                # that press of the right mouse was for the mark
var _find := 0.0
var _far := false
var _help := -1.0                # how far you have him up, or -1
var _drew := -1.0


static func on(p: RunPart) -> RunOrders:
	var o := RunOrders.new()
	o.part = p
	o.land = p.place as RunLand
	p.hud.add_child(o)
	p.hud.move_child(o, 0)
	o._made()
	return o


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _made() -> void:
	theme = UITheme.build()
	_pane = PanelContainer.new()
	_pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.88), UITheme.LINE, 8))
	_pane.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_pane)
	_rows = _Rows.new()
	_pane.add_child(_rows)
	_pane.visible = false
	_mark = _Mark.new()
	_mark.land = land
	land.add_child(_mark)


## Its materials, to be drawn once before they are needed.
func later() -> Array:
	return _mark.looks()


func reset() -> void:
	placing = false
	spot = {}
	_w = 0.0
	_on = false
	_asked = 0.0
	_last = {}
	_said = -9.0
	_far = false
	_pane.visible = false
	_mark.gone(true)
	queue_redraw()


# ================================================================ a frame

## h: what your hand does. The right mouse and the wheel are taken out of it
## while they are for this.
func tick(h: Dictionary, dt: float) -> void:
	_asked = maxf(0.0, _asked - dt)
	var m := part.mate
	var may := m != null and m.here() and m.armed and m.listens and m.visible and not m.rising() and not part.busy() and not part.walk.held
	if not may:
		placing = false
		_on = false
	if not bool(h.get("aim", false)):
		_rmb = false
	if may:
		_too_far(m)
		if placing:
			_places(h, dt)
		_looks_at(m, dt)
	if _rmb:
		h.aim = false
	var steps := int(h.get("scroll", 0))
	if may and steps != 0 and (_on or placing):
		placing = false
		_asked = ASKED
		if _w > 0.3 or _calm():
			pick = posmod(pick + steps, LINES.size())
		_on_t = 1.0
		Sfx.play("ui_hover", -13.0, 0.05, 1.15)
	if may and shown() and bool(h.get("pick", false)) and not bool(part._was.get("pick", false)):
		gives()
	var want := may and _on and not placing and _on_t > 0.16 and (_calm() or _asked > 0.0)
	_off_t = 0.0 if want else _off_t + dt
	if want and _w <= 0.0:
		pick = _likely(m)
	_w = move_toward(_w, 1.0 if want else 0.0, dt / (0.16 if want else 0.24))
	if placing != _was_out:
		_was_out = placing
		if not placing:
			_mark.gone()
	_mark.tick(dt)
	if m != null and _w > 0.0:
		_rows.shows(m, pick, dt, takes_e(part._near))
	_pane.visible = _w > 0.0
	_pane.modulate.a = TrooperRig.ease(_w)
	_help = m.helped / RunMate.HELP if m != null and m.helped >= 0.0 and m.mode != RunMate.LAID else -1.0
	if _w > 0.0 or _help != _drew:
		_drew = _help
		queue_redraw()


## Is the pane there, so that one can pick from it?
func shown() -> bool:
	return _w > 0.45 and _on


## Is E his just now, with that beside it to press it at?
func takes_e(beside: Dictionary) -> bool:
	if placing:
		return true
	return shown() and (beside.is_empty() or _asked > 0.0)


## The words for E while the mark is out.
func prompt() -> Array:
	if not placing or spot.is_empty():
		return []
	return ["E", "Send him"] if spot.ok else ["", "No way there"]


## What you'd most likely want from him next.
func _likely(m: RunMate) -> int:
	return WAIT if m.mode == RunMate.FOLLOWS else COME


## Neither side is firing at the other, and you aren't about to.
func _calm() -> bool:
	return not part.walk.aims and not part._fire and part._whistled > 2.0 and part.you.since > 2.0 and part._gap <= 0.0 and part._throw < 0.0


## Is he what you look at: near the middle, and nothing between you?
func _looks_at(m: RunMate, dt: float) -> void:
	_saw -= dt
	if _saw <= 0.0:
		_saw = 0.07
		var e := part.walk.eye()
		var way := -e.basis.z
		var top := m.head() + Vector3.UP * 0.12
		var far := e.origin.distance_to(m.chest())
		var yes := false
		if far < REACH and (m.chest() - e.origin).dot(way) > 0.0:
			var p := Geometry3D.get_closest_points_between_segments(e.origin, e.origin + way * (far + 0.5), top, m.pos + Vector3.UP * 0.5)
			yes = p[0].distance_to(p[1]) < (0.30 if not _on else 0.46) + far * 0.022 and (land.sees(e.origin, m.head()) or land.sees(e.origin, m.chest()))
		_on = yes
	_on_t = _on_t + dt if _on else 0.0


func _too_far(m: RunMate) -> void:
	if m.ordered == "":
		_far = false
	elif not _far and m.mode == RunMate.STAYS and m.pos.distance_to(part.you.pos) > LOST:
		_far = true
		part.say("epsilon", "Still here.")


# ================================================================ giving one

func gives() -> void:
	if placing:
		_sends()
		return
	var m := part.mate
	match pick:
		COME:
			if m.mode == RunMate.FOLLOWS and m.ordered == "":
				_again()
				return
			m.follow()
			_tells("come")
		WAIT:
			if m.ordered == "wait":
				_again()
				return
			m.waits_here()
			_tells("stay")
		PLACE:
			placing = true
			_find = 0.0
			_finds()
			_mark.lies(spot, true)
			Sfx.play("ui_tab", -13.0, 0.04)
			return
		HOLD:
			m.fires = RunMate.FREE if m.fires == RunMate.HOLDS else RunMate.HOLDS
			_tells("hold" if m.fires == RunMate.HOLDS else "go")
		AFTER_ME:
			if m.fires == RunMate.WITH_YOU:
				_again()
				return
			m.fires = RunMate.WITH_YOU
			_tells("after me")
	Sfx.play("ui_tab", -12.0, 0.04)
	_asked = 0.0


## He's at it already.
func _again() -> void:
	Sfx.play("ui_hover", -13.0, 0.05, 0.8)


func _sends() -> void:
	if not bool(spot.get("ok", false)):
		Sfx.play("ui_refused", -14.0, 0.04)
		return
	placing = false
	_mark.sent()
	var m := part.mate
	var there: Vector3 = spot.hide
	m.takes(spot, func() -> void:
		if m.pos.distance_to(there) < 1.0:
			_says("epsilon", "I'm there."))
	m.ordered = "position"
	_tells("there")


## Rook says it, shows it with his left hand, and Epsilon answers.
func _tells(what: String) -> void:
	var h := part.hands
	if not h.busy() and not part.walk.aims and not (part.walk.fast > 1.2 and part.walk.going > 3.0) and part._throw < 0.0 and not part.fists.busy():
		h.tells(what)
	# (told something else before he has answered: that's what counts now)
	var ours := part.clock - _said < 4.0
	if part.hud.talking() and not ours:
		return
	_said = part.clock
	var e: Array = SAYS[what]
	_says("rook", e[0], ours)
	var may: Array = (e[1] as Array).filter(func(x: String) -> bool: return x != _last.get("epsilon", ""))
	if not may.is_empty():
		_says("epsilon", may[part._rng.randi() % may.size()])


## Nobody says the same twice running, or anything while droids are near that
## haven't noticed.
func _says(who: String, text: String, now := false) -> void:
	if _last.get(who, "") == text or part.mate == null:
		return
	for d in part.droids:
		if d.alive() and not RunMate.knows(d) and minf(d.pos.distance_to(part.you.pos), d.pos.distance_to(part.mate.pos)) < NEAR:
			return
	_last[who] = text
	part.say(who, text, now, -7.0 if land is RunMine else 0.0)


# ================================================================ the mark

func _places(h: Dictionary, dt: float) -> void:
	if bool(h.get("aim", false)) and not _rmb or bool(h.get("fire", false)):
		placing = false
		_rmb = bool(h.get("aim", false))
		Sfx.play("ui_hover", -14.0, 0.05, 0.8)
		return
	_find -= dt
	if _find <= 0.0:
		_find = 0.10
		_finds()
		_mark.lies(spot)


## The place for him where you look: behind something low, at the edge of a
## corner, along a wall, or plainly there. He watches the way you look.
func _finds() -> void:
	var e := part.walk.eye()
	var way := -e.basis.z
	var m: Dictionary = land.meets(e.origin, way, MOST)
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	var at: Vector3 = m.at
	if m.what != "ground" and m.what != "":
		at += (m.out as Vector3).slide(Vector3.UP) * 0.34
	at.y = land.under(at)
	var free := land.keep_out(Vector2(at.x, at.z), RunMate.WIDE, at.y)
	at = Vector3(free.x, land.stands(free.x, free.y, at.y), free.y)
	var best := _behind(at, flat)
	if best.is_empty():
		best = _corner(at, flat)
	if best.is_empty():
		best = {"hide": at, "out": at, "low": false}
	best.yaw = atan2(flat.x, flat.z)
	best.ok = m.what != "" and absf((best.hide as Vector3).y - at.y) < 0.9 and part.mate.gets_to(best.hide)
	spot = best


## Down behind something that comes up to a man's chest.
func _behind(at: Vector3, flat: Vector3) -> Dictionary:
	var from := at + flat * 7.0 + Vector3.UP * 1.45
	var best := {}
	var least := 1.45
	for b: VetDashSolids.Box in land.solid_near(Vector2(at.x, at.z)):
		if not b.walk:
			continue
		var tall := b.xf.origin.y + b.half.y - land.lie(b.xf.origin.x, b.xf.origin.z)
		if tall < 0.55 or tall > 1.32 or maxf(b.half.x, b.half.z) < 0.28:
			continue
		var foot := Vector3(b.xf.origin.x, at.y, b.xf.origin.z)
		var c := VetDashCover.new().setup("", "", foot, b.half * 2.0, rad_to_deg(b.xf.basis.get_euler().y), 1, true)
		var s := c.slot(at, from, 0.42, true)
		if s.is_empty() or float(s.far) > least:
			continue
		var p := _stands(s.pos)
		if p == Vector3.INF:
			continue
		least = float(s.far)
		best = {"hide": p, "out": p, "low": true}
	return best


## Where a wall ends: he keeps behind it, and a step to the side sees past.
func _corner(at: Vector3, flat: Vector3) -> Dictionary:
	var side := flat.cross(Vector3.UP).normalized()
	var best := {}
	var least := 1.35
	for r: float in [0.0, 0.35, 0.7, 1.05]:
		for k in (1 if r == 0.0 else 8):
			var a := TAU * k / 8.0
			var p := _stands(at + (side * cos(a) + flat * sin(a)) * r)
			if p == Vector3.INF or p.distance_to(at) > least:
				continue
			var up := p + Vector3.UP * 1.4
			var here := float(land.meets(up, flat, 6.0).far)
			if here > 0.95:
				continue
			for s: float in [-1.0, 1.0]:
				var q := _stands(p + side * s * 0.5)
				if q == Vector3.INF or q.distance_to(p) < 0.3 or not land.sees(up, q + Vector3.UP * 1.4) or not land.sees(p + Vector3.UP * 0.7, q + Vector3.UP * 0.7):
					continue
				if float(land.meets(q + Vector3.UP * 1.4, flat, 6.0).far) > here + 2.4:
					least = p.distance_to(at)
					best = {"hide": p, "out": q, "low": false}
		if not best.is_empty():
			break
	return best


## A place to stand on, near enough to that, or INF.
func _stands(p: Vector3) -> Vector3:
	var q := land.keep_out(Vector2(p.x, p.z), RunMate.WIDE, p.y)
	var y := land.lie(q.x, q.y)
	if q.distance_to(Vector2(p.x, p.z)) > 0.4 or absf(y - p.y) > 0.5:       # (not up on the edge)
		return Vector3.INF
	return Vector3(q.x, y, q.y)


# ================================================================ on the glass

## The pane over his helmet, as big near as far, and never off the screen.
func _draw() -> void:
	if _help >= 0.0:
		_ring()
	var m := part.mate
	if m == null or _w <= 0.0:
		return
	var p: Vector3 = land.global_transform * m.head_at() + Vector3.UP * OVER
	if part.cam.is_position_behind(p):
		_pane.visible = false
		return
	var at := get_global_transform_with_canvas().affine_inverse() * part.cam.unproject_position(p)
	at.y -= 6.0 * (1.0 - _w)
	var s := _pane.size
	var top := Vector2(clampf(at.x - s.x * 0.5, EDGE, size.x - s.x - EDGE), clampf(at.y - s.y - 10.0, EDGE, size.y - s.y - EDGE))
	_pane.position = top.round()
	# (a point that hangs down to him, as long as he's right under it)
	var x := clampf(at.x, top.x + 26.0, top.x + s.x - 26.0)
	if at.y > top.y + s.y - 2.0:
		var y := top.y + s.y - 1.0
		var k := TrooperRig.ease(_w)
		var tip := Vector2(x, y + 9.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9.0, y), Vector2(x + 9.0, y), tip]), Color(UITheme.PANEL, 0.88 * k))
		draw_polyline(PackedVector2Array([Vector2(x - 9.0, y), tip, Vector2(x + 9.0, y)]), Color(UITheme.LINE, k), 2.0, true)


## E, held, and how much of it is done. (To the right of the two hands.)
func _ring() -> void:
	var c := Vector2(size.x * 0.5 + 124.0, size.y - 165.0)
	draw_circle(c, 21.0, Color(0.01, 0.07, 0.13, 0.62), true, -1.0, true)
	draw_arc(c, 17.0, 0.0, TAU, 48, Color(UITheme.LINE, 0.28), 3.0, true)
	draw_arc(c, 17.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_help, 0.0, 1.0), 48, UITheme.LINE, 3.4, true)
	var f := UITheme.font(700)
	var w := f.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(f, c + Vector2(-w * 0.5, 6.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.TEXT)


## The five lines: the lit one on amber, a mark before each that holds.
class _Rows extends Control:
	var words: Array = LINES.duplicate()
	var holds := [false, false, false, false, false]
	var lit := 0.0                   # where the amber is, in lines: it slides
	var at := 0
	var key := 0.0
	var _box: StyleBoxFlat
	var _cap: StyleBoxFlat

	func _init() -> void:
		custom_minimum_size = Vector2(WIDE, HIGH * LINES.size())
		mouse_filter = MOUSE_FILTER_IGNORE
		_box = UITheme.box(UITheme.AMBER_DEEP, Color(UITheme.GOLD, 0.9), 8, 0)
		_box.set_border_width_all(1)
		_cap = StyleBoxFlat.new()
		_cap.bg_color = Color("d8f3ff")
		_cap.set_corner_radius_all(4)

	func shows(m: RunMate, pick: int, dt: float, e: bool) -> void:
		at = pick
		lit = lerpf(lit, pick, 1.0 - exp(-20.0 * dt)) if absf(lit - pick) < 3.5 else float(pick)
		key = move_toward(key, 1.0 if e else 0.0, dt / 0.12)
		words[HOLD] = FREELY if m.fires == RunMate.HOLDS else LINES[HOLD]
		holds = [m.mode == RunMate.FOLLOWS, m.ordered == "wait", m.ordered == "position", false, m.fires == RunMate.WITH_YOU]
		queue_redraw()

	func _draw() -> void:
		draw_style_box(_box, Rect2(0.0, lit * HIGH + 1.0, WIDE, HIGH - 2.0))
		for i in words.size():
			var y := i * HIGH
			var k := clampf(1.0 - absf(lit - i), 0.0, 1.0)
			var f := UITheme.font(700 if i == at else 500)
			var col := UITheme.TEXT.lerp(UITheme.AMBER_TEXT, k)
			draw_string(f, Vector2(27.0, y + 19.5), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(col, lerpf(0.86, 1.0, k)))
			if holds[i]:
				var c := Vector2(14.0, y + HIGH * 0.5)
				draw_circle(c, 6.0, Color(UITheme.LINE, 0.22), true, -1.0, true)
				draw_circle(c, 3.4, UITheme.LINE.lerp(UITheme.GOLD, k), true, -1.0, true)
		if key > 0.0:
			var r := Rect2(WIDE - 29.0, lit * HIGH + 4.5, 21.0, HIGH - 9.0)
			_cap.bg_color.a = key
			draw_style_box(_cap, r)
			var f := UITheme.font(700)
			var w := f.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(f, Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + 14.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Color("06263c"), key))


# ================================================================ on the ground

## Where he is to go: a ring that lies on the ground as it is, a point in it for
## the way he'll watch, and a veil of light as high as he'll be there.
class _Mark extends Node3D:
	const WIDE := 0.44
	const RINGS := 7
	const SEGS := 32
	const DISC := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.62, 0.88, 1.0, 1.0);
uniform float k = 0.0;
uniform float sent = 0.0;
varying vec2 p;
void vertex() { p = UV; }
float line(float d, float w) { float s = fwidth(d) + 0.004; return 1.0 - smoothstep(w - s, w + s, abs(d)); }
void fragment() {
	float r = length(p);
	float beat = 0.5 + 0.5 * sin(TIME * 4.0);
	float ring = line(r - 0.86, 0.045);
	float a = atan(p.x, p.y);
	float ticks = line(r - 0.70 - 0.02 * beat, 0.022) * step(0.55, abs(fract(a / 6.28318 * 4.0 + 0.5) - 0.5) * 2.0);
	vec2 q = p - vec2(0.0, 0.26);
	float s = fwidth(q.y) + 0.01;
	float arm = q.y + abs(q.x) * 0.95;
	float chev = smoothstep(-s, s, arm + 0.17) * smoothstep(-s, s, 0.0 - arm + 0.03) * step(abs(q.x), 0.36);
	vec2 q2 = p - vec2(0.0, -0.06);
	float arm2 = q2.y + abs(q2.x) * 0.95;
	float chev2 = smoothstep(-s, s, arm2 + 0.13) * smoothstep(-s, s, 0.0 - arm2 + 0.03) * step(abs(q2.x), 0.36) * 0.5;
	float fill = (1.0 - smoothstep(0.82, 0.88, r)) * (0.10 + 0.10 * r * r);
	float wave = line(r - fract(sent) * 0.86, 0.05) * step(0.001, sent);
	float lit = max(max(ring, ticks * 0.8), max(max(chev, chev2), wave));
	ALBEDO = col.rgb * mix(0.55, 1.25, lit);
	ALPHA = clamp(max(lit * 0.95, fill), 0.0, 1.0) * k * col.a;
}"
	const VEIL := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.62, 0.88, 1.0, 1.0);
uniform float k = 0.0;
void fragment() {
	float foot = clamp(UV.y * 2.0, 0.0, 1.0);
	float fall = foot * foot;
	float scan = 0.82 + 0.18 * sin(UV.y * 70.0 + TIME * 4.0);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	ALBEDO = col.rgb * fall * scan * (0.10 + 0.62 * rim) * k;
}"

	var land: RunLand
	var _at := Vector3.INF
	var _to := Vector3.ZERO
	var _yaw := 0.0
	var _yaw_to := 0.0
	var _tall := 1.0
	var _tall_to := 1.0
	var _k := 0.0
	var _out := false
	var _ok := 1.0
	var _ok_to := 1.0
	var _sent := 0.0
	var _drawn := Vector3.INF
	var _disc: MeshInstance3D
	var _veil: MeshInstance3D

	func _init() -> void:
		_disc = MeshInstance3D.new()
		_disc.material_override = CineKit.shader_mat(DISC)
		_veil = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = WIDE * 0.86
		c.bottom_radius = WIDE * 0.86
		c.height = 1.0
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 40
		c.rings = 1
		_veil.mesh = c
		_veil.material_override = CineKit.shader_mat(VEIL)
		for m: MeshInstance3D in [_disc, _veil]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(m.material_override as ShaderMaterial).render_priority = 3
			add_child(m)
		visible = false

	func looks() -> Array:
		return [_disc.material_override, _veil.material_override]

	func lies(s: Dictionary, at_once := false) -> void:
		if s.is_empty():
			return
		_out = true
		_sent = 0.0
		_to = s.hide
		_yaw_to = float(s.yaw)
		_tall_to = 0.95 if s.low else 1.55
		_ok_to = 1.0 if s.ok else 0.0
		if at_once or _at == Vector3.INF or _at.distance_to(_to) > 5.0:
			_at = _to
			_yaw = _yaw_to
			_tall = _tall_to
			_ok = _ok_to
		visible = true

	func sent() -> void:
		_out = false
		_sent = 0.001

	func gone(now := false) -> void:
		_out = false
		if now:
			_k = 0.0
			visible = false

	func tick(dt: float) -> void:
		if not visible:
			return
		if _sent > 0.0:
			_sent = minf(0.999, _sent + dt / 0.5)
		_k = move_toward(_k, 1.0 if _out or _sent > 0.0 and _sent < 0.9 else 0.0, dt / 0.16)
		if _k <= 0.0 and not _out:
			visible = false
			_sent = 0.0
			return
		var soft := 1.0 - exp(-16.0 * dt)
		_at = _at.lerp(_to, soft)
		_yaw = lerp_angle(_yaw, _yaw_to, soft)
		_tall = lerpf(_tall, _tall_to, soft)
		_ok = move_toward(_ok, _ok_to, dt / 0.12)
		position = _at
		rotation.y = _yaw
		if _drawn.distance_to(_at) > 0.012 or absf(angle_difference(_drawn_yaw, _yaw)) > 0.02:
			_drawn = _at
			_drawn_yaw = _yaw
			_lay()
		_veil.scale.y = _tall
		_veil.position.y = _tall * 0.5
		var col := UITheme.ACCENT.lerp(UITheme.LINE, _ok)
		for m: MeshInstance3D in [_disc, _veil]:
			var s := m.material_override as ShaderMaterial
			s.set_shader_parameter("k", TrooperRig.ease(_k))
			s.set_shader_parameter("col", col)
		(_disc.material_override as ShaderMaterial).set_shader_parameter("sent", _sent)

	var _drawn_yaw := 0.0
	var _v := PackedVector3Array()
	var _uv := PackedVector2Array()
	var _ix := PackedInt32Array()
	var _mesh := ArrayMesh.new()

	## Its disc, laid over the ground as that is there.
	func _lay() -> void:
		if _uv.is_empty():
			_grid()
		var x := Basis(Vector3.UP, _yaw)
		for i in _uv.size():
			var o := Vector3(_uv[i].x, 0.0, _uv[i].y) * WIDE
			var w := _at + x * o
			_v[i] = Vector3(o.x, clampf(land.lie(w.x, w.z) - _at.y, -0.35, 0.35) + 0.028, o.z)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_INDEX] = _ix
		_mesh.clear_surfaces()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_disc.mesh = _mesh

	func _grid() -> void:
		_uv.append(Vector2.ZERO)
		for r in range(1, RINGS + 1):
			for s in SEGS:
				_uv.append(Vector2.from_angle(TAU * s / SEGS) * (float(r) / RINGS))
		_v.resize(_uv.size())
		for s in SEGS:
			_ix.append_array([0, 1 + s, 1 + (s + 1) % SEGS])
		for r in RINGS - 1:
			for s in SEGS:
				var a := 1 + r * SEGS + s
				var b := 1 + r * SEGS + (s + 1) % SEGS
				_ix.append_array([a, a + SEGS, b, b, a + SEGS, b + SEGS])
