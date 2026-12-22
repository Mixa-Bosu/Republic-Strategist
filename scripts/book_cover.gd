class_name BookCover
extends Control
## One of the crew's handbooks, drawn: cover, spine, pages, and whatever its
## owner did to it. Before you have it only its outline shows.

## cover colour, ink colour, line icon, and what's been done to it
const LOOK := {
	"pilot": ["2f5d8c", "f2e6c4", "fighter", "tape"],
	"medic": ["8f2f35", "f4ead8", "med", "scorch"],
	"spotter": ["3f6b45", "eef0d8", "eye", "tabs1"],
	"sniper": ["4a4f58", "e6e8ec", "", "plain"],
	"signaller": ["8a6a1f", "fff0c2", "comm", "stain"],
	"mp": ["274a86", "e8eefc", "book", "tabs"],
	"recon": ["6d5a3c", "f3e7cc", "map", "string"],
	"riot": ["c9c2ae", "39404c", "person", "leaflet"],
	"ordnance": ["a34f1d", "ffe6cf", "bomb", "torn"],
	"barc": ["7d3f2a", "ffe9d6", "star", "photo"],
	"arc": ["6b2126", "f0dcd2", "rifle", "straps"],
	"commando": ["15181d", "3a4049", "", "plain"],
}

var id := ""
var have := true
var _icon: Texture2D   ## (kept: a texture nobody holds is gone before it's drawn)


static func make(book: String, got: bool, px: Vector2) -> BookCover:
	var c := BookCover.new()
	c.id = book
	c.have = got
	c.custom_minimum_size = px
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c._icon = UITheme.line_tex(String(LOOK.get(book, LOOK.pilot)[2]) if got else "lock")
	return c


func _draw() -> void:
	var look: Array = LOOK.get(id, LOOK.pilot)
	var w := size.x
	var h := size.y
	var u := w / 66.0
	var body := Rect2(0, 0, w - 4 * u, h - 3 * u)
	if not have:
		var o := StyleBoxFlat.new()
		o.bg_color = Color(UITheme.BLUE_DEEP, 0.25)
		o.border_color = Color(UITheme.BLUE, 0.4)
		o.set_border_width_all(1)
		o.set_corner_radius_all(int(3 * u))
		draw_style_box(o, body)
		draw_line(Vector2(9 * u, 2 * u), Vector2(9 * u, body.size.y - 2 * u), Color(UITheme.BLUE, 0.3), 1.0)
		var px := 22 * u
		draw_texture_rect(_icon, Rect2(Vector2(4.5 * u + body.size.x * 0.5 - px * 0.5, (body.size.y - px) * 0.5), Vector2(px, px)), false, Color(UITheme.BLUE, 0.55))
		return
	var base := Color(look[0])
	var ink := Color(look[1])
	var mark := String(look[3])
	# the pages, under the cover
	if mark == "torn":
		draw_colored_polygon(_torn(Rect2(3 * u, 3 * u, w - 4 * u, h - 4 * u), u), Color("d9ceb2"))
	elif mark != "leaflet":
		draw_rect(Rect2(3 * u, 3 * u, w - 4 * u, h - 4 * u), Color("d9ceb2"))
		for i in 3:
			draw_line(Vector2(w - (3.2 - i) * u, 4 * u), Vector2(w - (3.2 - i) * u, h - 2 * u), Color("a89b7c"), 0.6 * u)
	if mark in ["tabs", "tabs1"]:
		for i in (9 if mark == "tabs" else 3):
			draw_rect(Rect2(w - 4 * u, (7 + i * 9.0) * u, 4 * u, 5 * u), Color(["d94f4f", "e9b824", "5fb36a", "4f9ae8"][i % 4]))
	# the cover, a little lighter at the top
	if mark == "torn":
		draw_colored_polygon(_torn(body, u), base)
	else:
		var cs := StyleBoxFlat.new()
		cs.bg_color = base
		cs.set_corner_radius_all(int(2.5 * u))
		draw_style_box(cs, body)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(body.size.x, 0), Vector2(body.size.x, body.size.y), Vector2(0, body.size.y)]),
		PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.05), Color(0, 0, 0, 0.2), Color(0, 0, 0, 0.12)]))
	if mark != "leaflet":
		draw_rect(Rect2(0, 0, 7 * u, body.size.y), Color(0, 0, 0, 0.24))
		draw_line(Vector2(7.6 * u, 0), Vector2(7.6 * u, body.size.y), Color(1, 1, 1, 0.12), 0.8 * u)
	else:
		draw_line(Vector2(body.size.x * 0.5, 0), Vector2(body.size.x * 0.5, body.size.y), Color(0, 0, 0, 0.18), 1.2 * u)
		draw_line(Vector2(0, body.size.y * 0.5), Vector2(body.size.x, body.size.y * 0.5), Color(0, 0, 0, 0.12), 1.0 * u)
	# title and picture
	var left := 11 * u
	var wide := body.size.x - left - 4 * u
	if id != "commando":
		_title(String(Handbooks.BOOKS[id].title), left, 13 * u if mark != "photo" else 11 * u, wide, u, ink)
	if _icon != null and mark != "photo":
		var px := 21 * u
		draw_texture_rect(_icon, Rect2(Vector2(left + (wide - px) * 0.5, body.size.y - px - 12 * u), Vector2(px, px)), false, Color(ink, 0.9))
	match mark:
		"tape":
			_strip(Vector2(-1, 47) * u, Vector2(w / u - 3, 41) * u, 7 * u, Color(0.72, 0.74, 0.76, 0.92))
			_strip(Vector2(44, -1) * u, Vector2(63, 17) * u, 6 * u, Color(0.72, 0.74, 0.76, 0.92))
		"scorch":
			for y in [0.0, body.size.y]:
				var way := 1.0 if y == 0.0 else -1.0
				for i in 4:
					# (a quarter of a circle, so the burn stays on the cover)
					var r := (17 - i * 3.6) * u
					var pts := PackedVector2Array([Vector2(body.size.x, y)])
					for k in 9:
						var a := PI * 0.5 * k / 8.0
						pts.append(Vector2(body.size.x - cos(a) * r * (0.92 + 0.12 * (k % 2)), y + way * sin(a) * r * (0.92 + 0.12 * (k % 2))))
					draw_colored_polygon(pts, Color(0.05, 0.03, 0.02, 0.32))
		"stain":
			draw_arc(Vector2(47, 50) * u, 11 * u, 0.3, TAU + 0.1, 30, Color(0.24, 0.13, 0.03, 0.45), 2.2 * u, true)
			draw_circle(Vector2(20, 82) * u, 2.4 * u, Color(0.24, 0.13, 0.03, 0.45))
			draw_circle(Vector2(56, 34) * u, 1.6 * u, Color(0.24, 0.13, 0.03, 0.45))
		"string":
			for x in [22.0, 40.0]:
				draw_line(Vector2(x * u, 0), Vector2(x * u, body.size.y), Color("e4d3a6", 0.8), 1.1 * u, true)
			draw_line(Vector2(0, 62 * u), Vector2(body.size.x, 62 * u), Color("e4d3a6", 0.8), 1.1 * u, true)
		"photo":
			var r := Rect2(left + 5 * u, 44 * u, wide - 10 * u, 38 * u)
			draw_rect(r.grow(2 * u), Color("f2ead9"))
			draw_rect(r, Color("7fb2cf"))
			var head := r.position + Vector2(r.size.x * 0.5, 15 * u)
			draw_colored_polygon(PackedVector2Array([r.position + Vector2(5 * u, r.size.y), r.position + Vector2(9 * u, 26 * u), r.position + Vector2(r.size.x - 9 * u, 26 * u), r.position + Vector2(r.size.x - 5 * u, r.size.y)]), Color("e8ecef"))
			draw_circle(head, 8.5 * u, Color("c79a77"))
			draw_arc(head - Vector2(0, 1.5 * u), 8.0 * u, PI * 1.02, TAU * 0.99, 16, Color("2b1c14"), 5.0 * u, true)   # (the hair)
		"straps":
			for y in [30.0, 82.0]:
				_strip(Vector2(-1, y) * u, Vector2(w / u - 3, y) * u, 8 * u, Color("e6e3da"))
				draw_circle(Vector2(w - 11 * u, y * u), 1.6 * u, Color("6b6b68"))


## A page with its bottom corner blown off.
func _torn(r: Rect2, u: float) -> PackedVector2Array:
	var e := r.end
	var pts := PackedVector2Array([r.position, Vector2(e.x, r.position.y), Vector2(e.x, e.y - 24 * u)])
	for i in 5:
		pts.append(Vector2(e.x - (4.0 + i * 5.0) * u, e.y - (22.0 - i * 4.4 + (0.0 if i % 2 == 0 else -3.5)) * u))
	pts.append(Vector2(e.x - 29 * u, e.y))
	pts.append(Vector2(r.position.x, e.y))
	return pts


## The title, broken over as many lines as it needs, in the owner's letters.
func _title(text: String, x: float, y: float, wide: float, u: float, ink: Color) -> void:
	var f := UITheme.font(700)
	var fs := maxi(6, int(8.5 * u))
	var line := ""
	for word in text.split(" "):
		var next := word if line == "" else line + " " + word
		if line != "" and f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide:
			draw_string(f, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, ink)
			y += fs * 1.12
			next = word
		line = next
	draw_string(f, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, ink)


func _strip(a: Vector2, b: Vector2, thick: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal() * thick * 0.5
	draw_colored_polygon(PackedVector2Array([a - n, b - n, b + n, a + n]), col)
	draw_line(a - n, b - n, Color(1, 1, 1, 0.25), 0.8, true)
