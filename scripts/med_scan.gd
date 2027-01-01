class_name MedScan
extends Node3D
## The screen over the medbay's operating table: the X-ray of whoever was hurt
## last, a mark where he was hit, and how he is now. Nobody was hurt yet: an
## empty table.
## Like the crew records' board it is drawn off screen and only when something
## on it changed (looked at once a second, while the medbay can be seen).

const SIZE := Vector2(1.604, 0.515)
const PX := Vector2i(1536, 494)
const BODY := Rect2(18, 62, 1000, 383)        # where the X-ray lies on the sheet
const BACK := Color("04101e")

## The model hangs askew in its own space; this turns it square to the wall.
const SQUARE := -0.4532
## The middle of its glass in the model's space, once it's square.
const GLASS := Vector3(0.0105, 0.8125, -0.0955)

## Where a man gets hit: what it's called, and where on the X-ray (0 to 1).
const HITS := [["Left shoulder", Vector2(0.235, 0.255)], ["Right shoulder", Vector2(0.235, 0.745)],
	["Left arm", Vector2(0.325, 0.215)], ["Right arm", Vector2(0.325, 0.785)],
	["Left forearm", Vector2(0.47, 0.145)], ["Right forearm", Vector2(0.47, 0.855)],
	["Ribs, left", Vector2(0.335, 0.325)], ["Ribs, right", Vector2(0.335, 0.675)],
	["Left thigh", Vector2(0.62, 0.325)], ["Right thigh", Vector2(0.62, 0.675)],
	["Left shin", Vector2(0.83, 0.345)], ["Right shin", Vector2(0.83, 0.655)]]
const KINDS := ["Blaster burn", "Blaster burn", "Shrapnel", "Fracture"]

const SHADER := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec4 room : source_color = vec4(1.0);
uniform float rows = 124.0;
void fragment() {
	vec3 c = texture(picture, UV).rgb;
	// A slow line of light that reads him from head to foot.
	float at = fract(TIME * 0.09) * 1.5 - 0.1;
	float behind = (at * 0.66 - UV.x) * 9.0;
	c *= 1.0 + 0.55 * exp(-abs(behind) * 9.0) * step(UV.x, 0.66) + 0.16 * exp(-max(behind, 0.0) * 1.6) * step(0.0, behind) * step(UV.x, 0.66);
	float wide = fwidth(UV.y * rows);
	c *= 1.0 - 0.10 * (0.5 + 0.5 * cos(UV.y * rows * TAU)) * smoothstep(0.55, 0.2, wide);
	// Darker towards the rim, like any tube.
	vec2 q = abs(UV - 0.5) * 2.0;
	c *= 1.0 - 0.45 * pow(max(q.x, q.y), 9.0);
	ALBEDO = c * 1.12 * room.rgb;
}
"

var _face: ShaderMaterial
var _sig := "-"
var _wait := 0.0
var _busy := false


## Hangs the screen on a wall that faces +z before `yaw`. `at`: on the wall, as
## high as the model's foot.
static func place(parent: Node3D, at: Vector3, yaw: float) -> MedScan:
	var s := MedScan.new()
	s.name = "MedScan"
	parent.add_child(s)
	s.position = at
	s.rotation.y = yaw
	ShipKit.prop(s, "scan", "Scan", Vector3.ZERO, SQUARE)
	var m := MeshInstance3D.new()
	m.name = "Glass"
	var qm := QuadMesh.new()
	qm.size = SIZE
	m.mesh = qm
	m.position = GLASS + Vector3(0, 0, 0.006)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._face = CineKit.shader_mat(SHADER, {})
	LampKit.know(s._face, true, false, false)
	m.material_override = s._face
	s.add_child(m)
	return s


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _busy or not is_visible_in_tree():
		return
	_wait = 1.0
	var who := patient()
	var sig := str(who)
	if sig != _sig:
		_sig = sig
		_draw_it(who)


## Whoever lies hurt aboard, else the last one who did (kept with the story).
static func patient() -> Dictionary:
	var last: Dictionary = Game.story.get("scan", {})
	var hurt := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not Aboard.with_you(a):
			continue
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("wounded", false) and not t.get("droid", false):
					hurt.append(t)
	if not hurt.is_empty():
		var same := hurt.filter(func(t): return _key(t) == String(last.get("key", "")))
		var t: Dictionary = same[0] if not same.is_empty() else hurt[0]
		if same.is_empty():
			var h := absi(hash(_key(t) + str(int(last.get("n", 0)))))
			last = {"key": _key(t), "n": int(last.get("n", 0)) + 1, "hit": h % HITS.size(), "kind": (h / 97) % KINDS.size()}
			Game.story.scan = last
		return last.merged({"name": Ranks.called(t), "now": "In bed"})
	if last.is_empty():
		return {}
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.get("squads", []):
				for t in sq.troopers:
					if _key(t) == String(last.key):
						return last.merged({"name": Ranks.called(t), "now": "Back on duty"})
	return {}


static func _key(t: Dictionary) -> String:
	return String(t.get("cast", "")) + "/" + str(int(t.get("uid", 0)))


func _draw_it(who: Dictionary) -> void:
	_busy = true
	var vp := SubViewport.new()
	vp.size = PX
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var sheet := Sheet.new()
	sheet.who = who
	sheet.size = Vector2(PX)
	sheet.theme = UITheme.build()
	vp.add_child(sheet)
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_busy = false
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	_face.set_shader_parameter("picture", ImageTexture.create_from_image(img))


## What's on the glass.
class Sheet extends Control:
	const FAINT := Color(0.36, 0.68, 0.92, 0.20)
	const LINE := Color(0.50, 0.82, 1.0, 0.75)
	const TEXT := Color(0.84, 0.95, 1.0)
	const HURT := Color(1.0, 0.60, 0.34)
	const WELL := Color(0.55, 0.95, 0.78)
	var who := {}
	var xray: Texture2D = load("res://assets/ship/med_scan.png")      # (held here: let go of right after _draw it would come out white)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), MedScan.BACK)
		# A ruler along the table, and lines across every 20 cm of him.
		for k in 11:
			var x := MedScan.BODY.position.x + MedScan.BODY.size.x * k / 10.0
			draw_line(Vector2(x, 40), Vector2(x, 456), FAINT, 1.5)
			for j in 5:
				if k < 10:
					var q := x + MedScan.BODY.size.x * j / 50.0
					draw_line(Vector2(q, 456), Vector2(q, 470 if j == 0 else 463), LINE, 2.0)
		draw_line(Vector2(18, 253), Vector2(1018, 253), FAINT, 1.5)
		draw_line(Vector2(18, 456), Vector2(1018, 456), LINE, 2.0)
		var big := UITheme.font(600)
		var small := UITheme.font(500)
		var x0 := 1068.0
		draw_line(Vector2(1042, 40), Vector2(1042, 470), FAINT, 2.0)
		if who.is_empty():
			draw_string(big, Vector2(x0, 104), "No patient", HORIZONTAL_ALIGNMENT_LEFT, 440, 62, TEXT)
			_trace(Rect2(x0, 250, 430, 150), false)
			return
		draw_texture_rect(xray, MedScan.BODY, false)
		var well := String(who.now) != "In bed"
		var hit: Array = MedScan.HITS[int(who.hit)]
		var at := MedScan.BODY.position + MedScan.BODY.size * (hit[1] as Vector2)
		var col := WELL if well else HURT
		# The mark: four corners round the place, a line to its name.
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var c: Vector2 = at + s * 40.0
			draw_line(c, c - Vector2(s.x * 20.0, 0), col, 4.0)
			draw_line(c, c - Vector2(0, s.y * 20.0), col, 4.0)
		draw_string(big, Vector2(x0, 104), String(who.name), HORIZONTAL_ALIGNMENT_LEFT, 450, 62, TEXT)
		draw_string(small, Vector2(x0, 160), String(hit[0]), HORIZONTAL_ALIGNMENT_LEFT, 440, 42, col)
		draw_string(small, Vector2(x0, 208), String(MedScan.KINDS[int(who.kind)]), HORIZONTAL_ALIGNMENT_LEFT, 440, 42, col)
		_trace(Rect2(x0, 236, 430, 150), true)
		draw_string(small, Vector2(x0, 448), String(who.now), HORIZONTAL_ALIGNMENT_LEFT, 440, 42, TEXT)

	## His heart, as the machine writes it down.
	func _trace(r: Rect2, beats: bool) -> void:
		for k in 9:
			var x := r.position.x + r.size.x * k / 8.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), FAINT, 1.0)
		for k in 4:
			var y := r.position.y + r.size.y * k / 3.0
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), FAINT, 1.0)
		var pts := PackedVector2Array()
		for i in 431:
			var u := i / 430.0 * 4.0
			var t := fposmod(u + 0.35, 1.0)
			var v := 0.0
			if beats:
				v += 0.13 * exp(-pow((t - 0.20) / 0.030, 2.0))            # P
				v -= 0.12 * exp(-pow((t - 0.335) / 0.010, 2.0))           # Q
				v += 1.00 * exp(-pow((t - 0.360) / 0.012, 2.0))           # R
				v -= 0.26 * exp(-pow((t - 0.388) / 0.012, 2.0))           # S
				v += 0.24 * exp(-pow((t - 0.60) / 0.050, 2.0))            # T
			pts.append(Vector2(r.position.x + i * r.size.x / 430.0, r.end.y - r.size.y * (0.24 + 0.66 * v)))
		draw_polyline(pts, WELL, 3.5, true)
