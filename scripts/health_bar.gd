class_name HealthBar
extends Control
## Health in the glass UI: a run of slanted light cells in a dark track, one
## for every hit he can take. Hologram blue while he's fit, red when he's in
## a bad way. The Armoury shows it as a control; the ground battle paints the
## same cells straight onto its panes and over the men's heads.

const FIT := Color("7fd8ff")
const LOW := UITheme.ACCENT

var now := 0
var most := 1


static func make(hp: int, of: int, tall := 16.0) -> HealthBar:
	var b := HealthBar.new()
	b.now = hp
	b.most = maxi(1, of)
	b.custom_minimum_size = Vector2(90, tall)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), now, most, tone(now, most))


static func tone(hp: int, of: int) -> Color:
	return LOW if hp * 5 <= of * 2 else FIT


## One slanted cell.
static func _cell(r: Rect2, lean: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(lean, 0), Vector2(r.end.x + lean, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


static func paint(on: CanvasItem, r: Rect2, hp: int, of: int, col: Color) -> void:
	var lean := r.size.y * 0.38
	var pad := 3.0 if r.size.y >= 12.0 else 1.5
	# The track: dark glass with a thin lit edge.
	var track := _cell(Rect2(r.position, Vector2(r.size.x - lean, r.size.y)), lean)
	on.draw_colored_polygon(track, Color(0.01, 0.07, 0.13, 0.82))
	var inner := Rect2(r.position + Vector2(pad + 1.0, pad), Vector2(r.size.x - lean - pad * 2.0 - 2.0, r.size.y - pad * 2.0))
	var gap := 2.5 if r.size.y >= 12.0 else 1.5
	# Something with a lot of health (the relay): fewer cells, each worth more.
	while of > 1 and (inner.size.x + gap) / of - gap < 2.0:
		hp = ceili(hp / 2.0)
		of = ceili(of / 2.0)
	var w := (inner.size.x + gap) / of - gap
	var slant := inner.size.y * 0.38
	for i in of:
		var c := _cell(Rect2(inner.position + Vector2(i * (w + gap), 0), Vector2(w, inner.size.y)), slant)
		if i < hp:
			var top := col.lightened(0.35)
			var low := col.darkened(0.28)
			on.draw_polygon(c, PackedColorArray([top, top, low, low]))
		else:
			on.draw_colored_polygon(c, Color(col, 0.13))
	track.append(track[0])
	on.draw_polyline(track, Color(col, 0.75), 1.2, true)
