class_name SpaceIcons
extends RefCounted
## Little line-art pictures for ability, order, module and ship buttons.
## Drawn in code (no image files), so they stay crisp at any size and take
## the colour of the button they sit on.


static func draw(ci: CanvasItem, id: String, r: Rect2, col: Color, w: float = 2.0) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.5
	var P := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match id:
		"launch", "fighter":
			for k in ([[-0.35, 0.2], [0.35, -0.2]] if id == "launch" else [[0.0, 0.0]]):
				var o := Vector2(k[0], k[1])
				var pts := PackedVector2Array([P.call(o.x, o.y - 0.45), P.call(o.x + 0.3, o.y + 0.3), P.call(o.x, o.y + 0.12), P.call(o.x - 0.3, o.y + 0.3)])
				ci.draw_colored_polygon(pts, col)
			if id == "launch":
				for k in 3:
					ci.draw_line(P.call(-0.8 + k * 0.2, 0.75), P.call(-0.8 + k * 0.2, 0.5), Color(col, 0.6), w * 0.7)
		"shields":
			var pts := PackedVector2Array([P.call(0, -0.8), P.call(0.65, -0.5), P.call(0.55, 0.2), P.call(0, 0.8), P.call(-0.55, 0.2), P.call(-0.65, -0.5), P.call(0, -0.8)])
			ci.draw_polyline(pts, col, w, true)
			ci.draw_polyline(PackedVector2Array([P.call(-0.3, -0.05), P.call(0, 0.25), P.call(0.3, -0.05)]), col, w, true)
		"broadside":
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.75, 0.1), P.call(0.35, -0.15), P.call(0.75, 0.1), P.call(0.35, 0.35)]), Color(col, 0.85))
			for k in 3:
				var x := -0.45 + k * 0.35
				ci.draw_line(P.call(x, -0.1), P.call(x + 0.15, -0.8), col, w)
		"ion":
			ci.draw_arc(c, s * 0.8, 0, TAU, 28, Color(col, 0.5), w * 0.8)
			ci.draw_polyline(PackedVector2Array([P.call(0.15, -0.65), P.call(-0.25, 0.05), P.call(0.15, 0.0), P.call(-0.15, 0.65)]), col, w * 1.3, true)
		"rally":
			for k in 3:
				var y := 0.45 - k * 0.38
				ci.draw_polyline(PackedVector2Array([P.call(-0.5, y + 0.25), P.call(0, y - 0.1), P.call(0.5, y + 0.25)]), Color(col, 1.0 - k * 0.2), w * 1.2, true)
		"coordinate":
			var pts := [P.call(0, -0.6), P.call(0.6, 0.45), P.call(-0.6, 0.45)]
			ci.draw_polyline(PackedVector2Array(pts + [pts[0]]), Color(col, 0.55), w * 0.8, true)
			for p in pts:
				ci.draw_circle(p, s * 0.16, col)
			ci.draw_circle(c, s * 0.12, col)
		"jam":
			for k in 3:
				ci.draw_arc(P.call(-0.5, 0.5), s * (0.4 + k * 0.35), -PI * 0.5, 0, 12, Color(col, 0.9 - k * 0.2), w)
			ci.draw_line(P.call(0.15, -0.75), P.call(0.75, -0.15), col, w * 1.2)
			ci.draw_line(P.call(0.75, -0.75), P.call(0.15, -0.15), col, w * 1.2)
		"scan", "spot", "attack":
			ci.draw_arc(c, s * 0.62, 0, TAU, 28, col, w)
			ci.draw_circle(c, s * 0.12, col)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				ci.draw_line(c + d * s * 0.4, c + d * s * 0.9, col, w)
			if id == "scan":
				ci.draw_line(c, P.call(0.45, -0.45), Color(col, 0.7), w)
			if id == "spot":
				ci.draw_arc(c, s * 0.3, 0, TAU, 16, Color(col, 0.6), w * 0.7)
		"repairs", "repair":
			# A wrench.
			ci.draw_line(P.call(-0.55, 0.55), P.call(0.25, -0.25), col, w * 2.2)
			ci.draw_arc(P.call(0.38, -0.38), s * 0.28, PI * 0.9, PI * 2.6, 14, col, w * 1.6)
			if id == "repairs":
				ci.draw_line(P.call(0.35, 0.35), P.call(0.35, 0.85), col, w * 1.3)
				ci.draw_line(P.call(0.1, 0.6), P.call(0.6, 0.6), col, w * 1.3)
		"evade":
			ci.draw_polyline(PackedVector2Array([P.call(-0.7, 0.6), P.call(-0.25, 0.1), P.call(0.05, 0.4), P.call(0.55, -0.45)]), col, w * 1.3, true)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.7, -0.7), P.call(0.65, -0.2), P.call(0.25, -0.6)]), col)
		"flak":
			for k in 8:
				var a := TAU * k / 8.0
				var d := Vector2(cos(a), sin(a))
				ci.draw_line(c + d * s * 0.25, c + d * s * (0.55 + 0.25 * (k % 2)), col, w)
			ci.draw_circle(c, s * 0.15, col)
		"ghost":
			ci.draw_arc(c, s * 0.6, PI * 1.1, PI * 1.9, 14, col, w)
			ci.draw_arc(c + Vector2(0, -s * 0.15), s * 0.6, PI * 0.1, PI * 0.9, 14, col, w)
			ci.draw_circle(c + Vector2(0, -s * 0.05), s * 0.15, col)
			ci.draw_line(P.call(-0.75, 0.6), P.call(0.75, -0.6), col, w * 1.2)
		"tractor":
			ci.draw_arc(P.call(0, -0.1), s * 0.5, 0, PI, 16, col, w * 1.8)
			ci.draw_line(P.call(-0.5, -0.1), P.call(-0.5, -0.6), col, w * 1.8)
			ci.draw_line(P.call(0.5, -0.1), P.call(0.5, -0.6), col, w * 1.8)
			ci.draw_circle(P.call(0, 0.0), s * 0.13, col)
		"hold", "guard":
			ci.draw_rect(Rect2(P.call(-0.45, -0.55), Vector2(0.3, 1.1) * s), col)
			ci.draw_rect(Rect2(P.call(0.15, -0.55), Vector2(0.3, 1.1) * s), col)
		"move":
			ci.draw_line(P.call(-0.6, 0.6), P.call(0.35, -0.35), col, w * 1.4)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.65, -0.65), P.call(0.55, 0.0), P.call(0.0, -0.55)]), col)
		"sweep":   # move, with something to shoot at on the way
			ci.draw_line(P.call(-0.8, 0.8), P.call(-0.42, 0.42), col, w * 1.4)
			ci.draw_line(P.call(0.2, -0.2), P.call(0.5, -0.5), col, w * 1.4)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.85, -0.85), P.call(0.75, -0.25), P.call(0.25, -0.75)]), col)
			ci.draw_arc(P.call(-0.12, 0.12), s * 0.32, 0, TAU, 20, col, w)
			ci.draw_circle(P.call(-0.12, 0.12), s * 0.09, col)
		"flank":   # round behind a ship
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.62), P.call(0.24, 0.1), P.call(0, -0.02), P.call(-0.24, 0.1)]), Color(col, 0.75))
			ci.draw_arc(c + Vector2(0, -s * 0.12), s * 0.74, -PI * 0.28, PI * 0.42, 18, col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.12, 0.66), P.call(0.3, 0.32), P.call(0.36, 0.86)]), col)
		"pods":
			ci.draw_arc(c + Vector2(0, s * 0.1), s * 0.38, 0, TAU, 20, col, w * 1.3)
			ci.draw_circle(c + Vector2(0, s * 0.1), s * 0.14, col)
			ci.draw_line(P.call(0, -0.3), P.call(0, -0.85), col, w)
			ci.draw_line(P.call(-0.2, -0.65), P.call(0, -0.85), col, w)
			ci.draw_line(P.call(0.2, -0.65), P.call(0, -0.85), col, w)
		"retreat":
			for k in 4:
				var y := -0.6 + k * 0.4
				ci.draw_line(P.call(-0.2 + (k % 2) * 0.2, y), P.call(0.8, y), Color(col, 0.5 + 0.12 * k), w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.8, 0), P.call(-0.3, -0.35), P.call(-0.3, 0.35)]), col)
		"threat":
			ci.draw_polyline(PackedVector2Array([P.call(0, -0.75), P.call(0.75, 0.6), P.call(-0.75, 0.6), P.call(0, -0.75)]), col, w, true)
			ci.draw_line(P.call(0, -0.25), P.call(0, 0.2), col, w * 1.4)
			ci.draw_circle(P.call(0, 0.4), s * 0.07, col)
		"weak":
			ci.draw_arc(c, s * 0.6, 0, TAU, 24, col, w)
			ci.draw_polyline(PackedVector2Array([P.call(0.05, -0.6), P.call(-0.15, -0.15), P.call(0.15, 0.1), P.call(-0.05, 0.6)]), col, w, true)
		"core":
			# A core world: hexagon with a hexagonal heart and six spokes.
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for k in 7:
				var a := TAU * k / 6.0 + PI / 6.0
				outer.append(c + Vector2(cos(a), sin(a)) * s * 0.85)
				inner.append(c + Vector2(cos(a), sin(a)) * s * 0.36)
			ci.draw_polyline(outer, col, w, true)
			ci.draw_colored_polygon(inner.slice(0, 6), col)
			for k in 6:
				var a := TAU * k / 6.0 + PI / 6.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.46, c + Vector2(cos(a), sin(a)) * s * 0.72, Color(col, 0.7), w * 0.7)
		"ship_open":
			# The "open ship" button (replaces the cog): a hull in a frame.
			ci.draw_rect(Rect2(P.call(-0.85, -0.6), Vector2(1.7, 1.2) * s), Color(col, 0.6), false, w * 0.7)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.6, 0.0), P.call(0.45, -0.32), P.call(0.65, 0.0), P.call(0.45, 0.32)]), col)
			ci.draw_line(P.call(-0.2, -0.12), P.call(-0.05, -0.34), col, w)
		"order_pass":
			# Pass through: a ship arrow slipping past a planet's edge.
			ci.draw_arc(P.call(-0.35, 0.35), s * 0.42, -PI * 0.5, PI, 20, Color(col, 0.55), w)
			for k in 3:
				var x: float = -0.55 + k * 0.28
				ci.draw_line(P.call(x, -0.42), P.call(x + 0.14, -0.42), Color(col, 0.35 + k * 0.2), w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.85, -0.42), P.call(0.35, -0.68), P.call(0.48, -0.42), P.call(0.35, -0.16)]), col)
		"order_home":
			# Return to Anaxes: a ship arrow coming round to a planet.
			ci.draw_circle(P.call(-0.42, 0.34), s * 0.3, Color(col, 0.55))
			ci.draw_arc(P.call(-0.42, 0.34), s * 0.3, 0, TAU, 24, col, w)
			ci.draw_arc(P.call(0.2, -0.1), s * 0.5, -PI * 0.95, PI * 0.42, 24, Color(col, 0.55), w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.02, 0.38), P.call(0.42, 0.14), P.call(0.34, 0.38), P.call(0.42, 0.62)]), col)
		"order_scout":
			# Scout: macrobinoculars, two barrels and a bridge.
			for x in [-0.42, 0.42]:
				ci.draw_rect(Rect2(P.call(x - 0.28, -0.42), Vector2(0.56, 0.84) * s), Color(col, 0.18))
				ci.draw_rect(Rect2(P.call(x - 0.28, -0.42), Vector2(0.56, 0.84) * s), col, false, w)
				ci.draw_circle(P.call(x, 0.62), s * 0.2, col)
				ci.draw_circle(P.call(x, 0.62), s * 0.09, Color(0, 0, 0, 0.6))
			ci.draw_rect(Rect2(P.call(-0.14, -0.18), Vector2(0.28, 0.3) * s), col)
			ci.draw_line(P.call(-0.56, -0.62), P.call(-0.28, -0.62), col, w)
			ci.draw_line(P.call(0.28, -0.62), P.call(0.56, -0.62), col, w)
		"order_siege":
			# Siege: a planet with landing arrows coming down on it.
			ci.draw_arc(P.call(0, 0.95), s * 0.85, PI * 1.12, PI * 1.88, 24, col, w * 1.4)
			ci.draw_line(P.call(-0.62, 0.62), P.call(0.62, 0.62), Color(col, 0.4), w * 0.7)
			for x in [-0.48, 0.0, 0.48]:
				var top: float = -0.8 if x == 0.0 else -0.6
				ci.draw_line(P.call(x, top), P.call(x, -0.08), col, w)
				ci.draw_colored_polygon(PackedVector2Array([P.call(x - 0.15, -0.14), P.call(x + 0.15, -0.14), P.call(x, 0.08)]), col)
		"order_relief":
			# Relieve: one arrow down onto a ridge with a flag on it.
			ci.draw_polyline(PackedVector2Array([P.call(-0.85, 0.7), P.call(-0.3, 0.05), P.call(0.05, 0.35), P.call(0.45, -0.05), P.call(0.85, 0.7)]), col, w * 1.2)
			ci.draw_line(P.call(0.45, -0.05), P.call(0.45, -0.62), col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.45, -0.62), P.call(0.8, -0.5), P.call(0.45, -0.38)]), col)
			ci.draw_line(P.call(-0.3, -0.85), P.call(-0.3, -0.3), col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.47, -0.36), P.call(-0.13, -0.36), P.call(-0.3, -0.12)]), col)
		"order_wait":
			# Wait: an hourglass.
			ci.draw_line(P.call(-0.5, -0.78), P.call(0.5, -0.78), col, w * 1.4)
			ci.draw_line(P.call(-0.5, 0.78), P.call(0.5, 0.78), col, w * 1.4)
			ci.draw_polyline(PackedVector2Array([P.call(-0.4, -0.78), P.call(0, 0), P.call(-0.4, 0.78)]), col, w)
			ci.draw_polyline(PackedVector2Array([P.call(0.4, -0.78), P.call(0, 0), P.call(0.4, 0.78)]), col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.22, -0.48), P.call(0.22, -0.48), P.call(0, -0.12)]), Color(col, 0.6))
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.3, 0.7), P.call(0.3, 0.7), P.call(0, 0.38)]), col)
		"capital":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.8), P.call(0.5, 0.7), P.call(0, 0.5), P.call(-0.5, 0.7)]), col)
		"frigate":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.6), P.call(0.32, 0.55), P.call(-0.32, 0.55)]), col)
			ci.draw_line(P.call(-0.55, 0.15), P.call(0.55, 0.15), col, w)
		"carrier":
			ci.draw_rect(Rect2(P.call(-0.3, -0.75), Vector2(0.6, 1.5) * s), col)
			ci.draw_rect(Rect2(P.call(-0.12, -0.3), Vector2(0.24, 0.6) * s), Color(0, 0, 0, 0.6))
		"station", "battery":
			ci.draw_arc(c, s * 0.55, 0, TAU, 20, col, w * 1.4)
			ci.draw_circle(c, s * 0.2, col)
			ci.draw_line(P.call(-0.85, 0), P.call(0.85, 0), col, w)
		"formation":
			for k in [[0, -0.5], [-0.5, 0.35], [0.5, 0.35]]:
				var o := Vector2(k[0], k[1])
				ci.draw_colored_polygon(PackedVector2Array([P.call(o.x, o.y - 0.25), P.call(o.x + 0.2, o.y + 0.2), P.call(o.x - 0.2, o.y + 0.2)]), col)
		"auto":
			ci.draw_arc(c, s * 0.42, 0, TAU, 20, col, w * 1.6)
			for k in 8:
				var a := TAU * k / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.5, c + Vector2(cos(a), sin(a)) * s * 0.8, col, w * 1.8)
			ci.draw_circle(c, s * 0.15, col)
		"select":
			ci.draw_rect(Rect2(P.call(-0.7, -0.7), Vector2(1.4, 1.4) * s), col, false, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.2, -0.3), P.call(0.45, 0.15), P.call(0.1, 0.2), P.call(0.25, 0.55), P.call(0.1, 0.6), P.call(-0.05, 0.25), P.call(-0.25, 0.4)]), col)
		# ---- modules
		"medbay":
			ci.draw_rect(Rect2(P.call(-0.2, -0.65), Vector2(0.4, 1.3) * s), col)
			ci.draw_rect(Rect2(P.call(-0.65, -0.2), Vector2(1.3, 0.4) * s), col)
		"troop_bay":
			for k in 3:
				var x := -0.55 + k * 0.55
				ci.draw_arc(P.call(x, -0.1), s * 0.22, PI, TAU, 10, col, w * 1.3)
				ci.draw_line(P.call(x - 0.22, -0.1), P.call(x - 0.22, 0.25), col, w)
				ci.draw_line(P.call(x + 0.22, -0.1), P.call(x + 0.22, 0.25), col, w)
				ci.draw_line(P.call(x - 0.12, 0.05), P.call(x + 0.12, 0.05), col, w)
		"torpedo":
			# A warhead in flight, with its trail.
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.8, -0.55), P.call(0.55, -0.05), P.call(0.05, 0.45), P.call(-0.2, 0.2), P.call(0.3, -0.3)]), col)
			ci.draw_line(P.call(-0.25, 0.45), P.call(-0.75, 0.8), Color(col, 0.75), w * 1.3)
			ci.draw_line(P.call(-0.45, 0.2), P.call(-0.85, 0.45), Color(col, 0.45), w)
			ci.draw_line(P.call(0.0, 0.65), P.call(-0.35, 0.9), Color(col, 0.45), w)
		"regen":
			# A shield with a recharge arrow round it.
			ci.draw_polyline(PackedVector2Array([P.call(0, -0.45), P.call(0.38, -0.28), P.call(0.32, 0.12), P.call(0, 0.48), P.call(-0.32, 0.12), P.call(-0.38, -0.28), P.call(0, -0.45)]), col, w, true)
			ci.draw_arc(c, s * 0.82, -PI * 0.35, PI * 0.9, 20, Color(col, 0.8), w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.3, -0.95), P.call(0.72, -0.62), P.call(0.28, -0.5)]), col)
		"pd":
			# A small turret throwing a fan of shots.
			ci.draw_arc(P.call(0, 0.55), s * 0.32, PI, TAU, 10, col, w * 1.4)
			ci.draw_line(P.call(-0.45, 0.55), P.call(0.45, 0.55), col, w * 1.4)
			for k in 5:
				var ang := -PI * 0.5 + (k - 2) * 0.42
				var d := Vector2(cos(ang), sin(ang))
				ci.draw_line(P.call(d.x * 0.45, 0.4 + d.y * 0.45), P.call(d.x * 0.72, 0.4 + d.y * 0.72), Color(col, 0.9), w)
				ci.draw_circle(P.call(d.x * 0.98, 0.4 + d.y * 0.98), s * 0.06, col)
		"guns":
			ci.draw_rect(Rect2(P.call(-0.45, 0.05), Vector2(0.9, 0.5) * s), col)
			ci.draw_line(P.call(-0.15, 0.05), P.call(-0.15, -0.75), col, w * 1.5)
			ci.draw_line(P.call(0.15, 0.05), P.call(0.15, -0.75), col, w * 1.5)
		"plating":
			for k in 3:
				var y := -0.55 + k * 0.4
				ci.draw_rect(Rect2(P.call(-0.65 + k * 0.1, y), Vector2(1.1, 0.28) * s), Color(col, 1.0 - k * 0.2))
		"sensors":
			ci.draw_arc(P.call(0, -0.1), s * 0.55, PI * 0.15, PI * 0.85, 14, col, w * 1.4)
			ci.draw_line(P.call(0, -0.1), P.call(0, 0.7), col, w)
			ci.draw_line(P.call(-0.3, 0.7), P.call(0.3, 0.7), col, w * 1.4)
			ci.draw_arc(P.call(0, -0.1), s * 0.8, -PI * 0.75, -PI * 0.25, 12, Color(col, 0.6), w)
		"recovery":
			ci.draw_arc(c + Vector2(0, s * 0.25), s * 0.32, 0, TAU, 18, col, w * 1.3)
			ci.draw_line(P.call(0, -0.85), P.call(0, -0.1), col, w)
			ci.draw_arc(P.call(0, -0.25), s * 0.18, 0, PI, 8, col, w)
		"baffles":
			for k in 3:
				var y := -0.45 + k * 0.45
				ci.draw_polyline(PackedVector2Array([P.call(-0.7, y), P.call(-0.35, y - 0.15), P.call(0, y), P.call(0.35, y - 0.15), P.call(0.7, y)]), Color(col, 0.85), w, true)
			ci.draw_line(P.call(-0.75, 0.75), P.call(0.75, -0.75), col, w * 1.2)
		"smuggler_hold":
			ci.draw_rect(Rect2(P.call(-0.6, -0.4), Vector2(1.2, 0.95) * s), col, false, w * 1.3)
			ci.draw_line(P.call(-0.6, -0.4), P.call(0.6, 0.55), col, w)
			ci.draw_line(P.call(0.6, -0.4), P.call(-0.6, 0.55), col, w)
		"hyperdrive":
			for k in 3:
				ci.draw_line(P.call(-0.75, -0.45 + k * 0.45), P.call(0.25, -0.45 + k * 0.45), Color(col, 0.5 + k * 0.2), w)
			ci.draw_polyline(PackedVector2Array([P.call(0.2, -0.7), P.call(0.75, 0), P.call(0.2, 0.7)]), col, w * 1.4, true)
		"supplies":
			ci.draw_rect(Rect2(P.call(-0.7, -0.35), Vector2(1.4, 1.0) * s), col, false, w * 1.3)
			ci.draw_line(P.call(-0.7, -0.35), P.call(-0.45, -0.7), col, w)
			ci.draw_line(P.call(0.7, -0.35), P.call(0.45, -0.7), col, w)
			ci.draw_line(P.call(-0.45, -0.7), P.call(0.45, -0.7), col, w)
			ci.draw_line(P.call(0, -0.35), P.call(0, 0.65), Color(col, 0.7), w)
		"empty":
			ci.draw_line(P.call(0, -0.5), P.call(0, 0.5), Color(col, 0.6), w)
			ci.draw_line(P.call(-0.5, 0), P.call(0.5, 0), Color(col, 0.6), w)
		"lock":
			ci.draw_arc(P.call(0, -0.2), s * 0.3, PI, TAU, 10, col, w * 1.4)
			ci.draw_rect(Rect2(P.call(-0.42, -0.2), Vector2(0.84, 0.7) * s), col)
		# ---- hardpoints and battle goals
		"hp_shield":
			# A shield generator dome on its base.
			ci.draw_arc(P.call(0, 0.25), s * 0.55, PI, TAU, 16, col, w * 1.3)
			ci.draw_line(P.call(-0.75, 0.25), P.call(0.75, 0.25), col, w * 1.3)
			ci.draw_rect(Rect2(P.call(-0.45, 0.35), Vector2(0.9, 0.3) * s), col)
			ci.draw_arc(P.call(0, 0.25), s * 0.85, PI * 1.15, PI * 1.85, 12, Color(col, 0.5), w * 0.8)
		"hp_hangar":
			# An open hangar mouth with a fighter inside.
			ci.draw_polyline(PackedVector2Array([P.call(-0.8, 0.55), P.call(-0.55, -0.45), P.call(0.55, -0.45), P.call(0.8, 0.55)]), col, w * 1.2, true)
			ci.draw_line(P.call(-0.85, 0.55), P.call(0.85, 0.55), col, w * 1.2)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.2), P.call(0.25, 0.35), P.call(0, 0.22), P.call(-0.25, 0.35)]), col)
		"hp_guns":
			# A twin turbolaser turret.
			ci.draw_arc(P.call(0, 0.35), s * 0.42, PI, TAU, 12, col, w * 1.2)
			ci.draw_line(P.call(-0.6, 0.35), P.call(0.6, 0.35), col, w * 1.3)
			ci.draw_line(P.call(-0.14, 0.0), P.call(-0.42, -0.75), col, w * 1.3)
			ci.draw_line(P.call(0.14, 0.0), P.call(-0.14, -0.75), col, w * 1.3)
		"hp_engines":
			# Three thruster nozzles with exhaust.
			for x in [-0.5, 0.0, 0.5]:
				ci.draw_rect(Rect2(P.call(x - 0.17, -0.7), Vector2(0.34, 0.6) * s), col)
				ci.draw_colored_polygon(PackedVector2Array([P.call(x - 0.15, -0.02), P.call(x + 0.15, -0.02), P.call(x, 0.75)]), Color(col, 0.55))
		"hp_bridge":
			# A command tower: two sensor globes on a stalk.
			ci.draw_rect(Rect2(P.call(-0.55, 0.2), Vector2(1.1, 0.5) * s), col)
			ci.draw_rect(Rect2(P.call(-0.12, -0.35), Vector2(0.24, 0.6) * s), col)
			ci.draw_line(P.call(-0.5, -0.4), P.call(0.5, -0.4), col, w * 1.3)
			ci.draw_circle(P.call(-0.5, -0.55), s * 0.14, col)
			ci.draw_circle(P.call(0.5, -0.55), s * 0.14, col)
		"follow":
			# A camera eye locked on a ship.
			ci.draw_arc(c, s * 0.7, 0, TAU, 24, Color(col, 0.6), w)
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				ci.draw_line(c + d * s * 0.55, c + d * s * 0.9, col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.32), P.call(0.24, 0.28), P.call(0, 0.15), P.call(-0.24, 0.28)]), col)
		"film":
			# A clapperboard's frame with a play mark.
			ci.draw_rect(Rect2(P.call(-0.8, -0.6), Vector2(1.6, 1.2) * s), col, false, w)
			for k in [-0.8, 0.8]:
				for y in [-0.3, 0.0, 0.3]:
					ci.draw_line(P.call(k - signf(k) * 0.05, y), P.call(k - signf(k) * 0.22, y), col, w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-0.22, -0.32), P.call(0.36, 0.0), P.call(-0.22, 0.32)]), col)
		"overview":
			# Your line of ships, seen from behind.
			for q in [Vector2(0, -0.15), Vector2(-0.6, 0.35), Vector2(0.6, 0.35)]:
				ci.draw_colored_polygon(PackedVector2Array([P.call(q.x, q.y - 0.32), P.call(q.x + 0.24, q.y + 0.28), P.call(q.x, q.y + 0.14), P.call(q.x - 0.24, q.y + 0.28)]), col)
			ci.draw_arc(P.call(0, 0.2), s * 0.95, PI * 1.18, PI * 1.82, 18, Color(col, 0.6), w, true)
		"flagship":
			# A ship under a command star.
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.1), P.call(0.45, 0.75), P.call(0, 0.55), P.call(-0.45, 0.75)]), col)
			var star := PackedVector2Array()
			for k in 10:
				var a := -PI / 2 + TAU * k / 10.0
				var rr := 0.42 if k % 2 == 0 else 0.18
				star.append(P.call(cos(a) * rr, -0.48 + sin(a) * rr))
			ci.draw_colored_polygon(star, col)
		"orbit":
			# A planet's limb with the orbit zone marked over it.
			ci.draw_arc(P.call(0, 1.25), s * 0.9, PI * 1.2, PI * 1.8, 18, col, w * 1.3)
			ci.draw_arc(P.call(0, 0.05), s * 0.55, 0, TAU, 24, Color(col, 0.8), w)
			for k in 4:
				var a := TAU * k / 4.0 + PI / 4.0
				ci.draw_line(P.call(cos(a) * 0.4, 0.05 + sin(a) * 0.4), P.call(cos(a) * 0.7, 0.05 + sin(a) * 0.7), col, w)
		"planet_shield":
			# The planet under a shield bubble.
			ci.draw_arc(P.call(0, 0.85), s * 0.6, PI, TAU, 16, col, w * 1.3)
			ci.draw_line(P.call(-0.9, 0.85), P.call(0.9, 0.85), Color(col, 0.6), w)
			ci.draw_arc(P.call(0, 0.85), s * 1.05, PI * 1.08, PI * 1.92, 20, Color(col, 0.75), w)
			ci.draw_arc(P.call(0, 0.85), s * 1.4, PI * 1.18, PI * 1.82, 20, Color(col, 0.4), w * 0.8)
		"dock":
			# Return to hangar: a fighter heading down into an open bay.
			ci.draw_polyline(PackedVector2Array([P.call(-0.8, 0.15), P.call(-0.8, 0.8), P.call(0.8, 0.8), P.call(0.8, 0.15)]), col, w * 1.2, true)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, 0.45), P.call(0.28, -0.2), P.call(0, -0.05), P.call(-0.28, -0.2)]), col)
			ci.draw_line(P.call(0, -0.85), P.call(0, -0.3), Color(col, 0.6), w)
		"escort":
			# Escort: a big ship with two fighters on its shoulders.
			ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.55), P.call(0.3, 0.6), P.call(0, 0.45), P.call(-0.3, 0.6)]), col)
			for x in [-0.65, 0.65]:
				ci.draw_colored_polygon(PackedVector2Array([P.call(x, -0.35), P.call(x + 0.16, 0.1), P.call(x - 0.16, 0.1)]), Color(col, 0.8))
		"bomber_bay":
			# Ordnance bay: a torpedo on its rack.
			ci.draw_line(P.call(-0.7, -0.55), P.call(0.7, -0.55), col, w * 1.3)
			ci.draw_line(P.call(-0.35, -0.55), P.call(-0.35, -0.2), col, w)
			ci.draw_line(P.call(0.35, -0.55), P.call(0.35, -0.2), col, w)
			ci.draw_rect(Rect2(P.call(-0.55, -0.2), Vector2(0.9, 0.45) * s), col)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.35, -0.2), P.call(0.8, 0.02), P.call(0.35, 0.25)]), col)
			ci.draw_line(P.call(-0.55, 0.5), P.call(-0.2, 0.5), Color(col, 0.6), w)
			ci.draw_line(P.call(-0.75, 0.72), P.call(-0.1, 0.72), Color(col, 0.4), w)
		"flight_deck":
			# Expanded flight deck: a runway with centre marks and a fighter.
			ci.draw_polyline(PackedVector2Array([P.call(-0.45, 0.85), P.call(-0.25, -0.85), P.call(0.25, -0.85), P.call(0.45, 0.85)]), col, w * 1.2, true)
			for k in 3:
				ci.draw_line(P.call(0, 0.7 - k * 0.45), P.call(0, 0.45 - k * 0.45), Color(col, 0.6), w)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.72, -0.35), P.call(0.9, 0.2), P.call(0.72, 0.08), P.call(0.54, 0.2)]), col)
		"wipe":
			# Destroy everything: a burst.
			for k in 8:
				var a := TAU * k / 8.0
				var r0 := 0.25
				var r1 := 0.85 if k % 2 == 0 else 0.6
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * r0, c + Vector2(cos(a), sin(a)) * s * r1, col, w * 1.2)
			ci.draw_circle(c, s * 0.16, col)
		"asteroids", "deflectors":
			# Rocks (with a deflector arc in front of them for the module).
			for k in [[-0.45, 0.25, 0.34], [0.35, 0.45, 0.24], [0.2, -0.35, 0.28], [-0.5, -0.5, 0.14]]:
				var o: Vector2 = P.call(k[0], k[1])
				var rr: float = s * float(k[2])
				var pts := PackedVector2Array()
				for j in 7:
					var a := TAU * j / 7.0 + float(k[0]) * 3.0
					pts.append(o + Vector2(cos(a), sin(a)) * rr * (0.78 + 0.22 * sin(j * 2.3 + float(k[1]) * 5.0)))
				if id == "asteroids":
					ci.draw_colored_polygon(pts, col)
				else:
					ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col, 0.7), w * 0.8, true)
			if id == "deflectors":
				ci.draw_arc(P.call(0.0, 1.5), s * 1.75, PI * 1.25, PI * 1.75, 20, col, w * 1.4)
		"nebula", "nebsensors":
			# A gas cloud (with a sensor sweep through it for the module).
			for k in [[-0.4, 0.1, 0.42], [0.2, -0.2, 0.5], [0.5, 0.25, 0.34], [-0.05, 0.4, 0.36]]:
				ci.draw_arc(P.call(k[0], k[1]), s * float(k[2]), 0, TAU, 18, Color(col, 0.75 if id == "nebula" else 0.5), w * 0.9)
			if id == "nebsensors":
				ci.draw_arc(P.call(0, 0.05), s * 0.2, 0, TAU, 12, col, w * 1.2)
				for k in 4:
					var a := TAU * k / 4.0
					ci.draw_line(P.call(cos(a) * 0.32, 0.05 + sin(a) * 0.32), P.call(cos(a) * 0.9, 0.05 + sin(a) * 0.9), col, w * 1.2)
		"hardening", "ionmines", "ioncannon":
			# An ion bolt: caged (hardened circuits), on a mine, or out of a gun.
			var bolt := PackedVector2Array([P.call(0.12, -0.6), P.call(-0.25, 0.05), P.call(0.05, 0.05), P.call(-0.12, 0.6), P.call(0.28, -0.1), P.call(-0.02, -0.1)])
			if id == "hardening":
				ci.draw_colored_polygon(bolt, col)
				ci.draw_polyline(PackedVector2Array([P.call(-0.8, -0.8), P.call(0.8, -0.8), P.call(0.8, 0.8), P.call(-0.8, 0.8), P.call(-0.8, -0.8)]), Color(col, 0.8), w * 1.2, true)
				for x in [-0.8, 0.8]:
					ci.draw_line(P.call(x, -0.35), P.call(x * 1.25, -0.35), Color(col, 0.8), w)
					ci.draw_line(P.call(x, 0.35), P.call(x * 1.25, 0.35), Color(col, 0.8), w)
			elif id == "ionmines":
				ci.draw_arc(c, s * 0.62, 0, TAU, 20, Color(col, 0.8), w * 1.1)
				for k in 6:
					var a := TAU * k / 6.0
					ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.62, c + Vector2(cos(a), sin(a)) * s * 0.9, col, w)
				ci.draw_colored_polygon(PackedVector2Array([P.call(0.08, -0.4), P.call(-0.2, 0.04), P.call(0.03, 0.04), P.call(-0.08, 0.4), P.call(0.2, -0.06), P.call(-0.02, -0.06)]), col)
			else:
				ci.draw_arc(P.call(0, 0.95), s * 0.6, PI, TAU, 14, col, w * 1.3)
				ci.draw_line(P.call(-0.9, 0.95), P.call(0.9, 0.95), Color(col, 0.6), w)
				ci.draw_line(P.call(-0.12, 0.4), P.call(-0.12, -0.25), col, w * 1.2)
				ci.draw_line(P.call(0.12, 0.4), P.call(0.12, -0.25), col, w * 1.2)
				ci.draw_colored_polygon(PackedVector2Array([P.call(0, -0.95), P.call(0.2, -0.5), P.call(-0.2, -0.5)]), col)
		"mines":
			# A cannon mine: a spiked ball.
			ci.draw_circle(c, s * 0.34, col)
			for k in 8:
				var a := TAU * k / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.34, c + Vector2(cos(a), sin(a)) * s * 0.85, col, w * 1.1)
		"sat":
			# Laser satellites: a body with two solar wings, one behind it.
			ci.draw_rect(Rect2(P.call(-0.2, -0.3), Vector2(0.4, 0.6) * s), col)
			ci.draw_rect(Rect2(P.call(-0.9, -0.2), Vector2(0.55, 0.4) * s), Color(col, 0.75))
			ci.draw_rect(Rect2(P.call(0.35, -0.2), Vector2(0.55, 0.4) * s), Color(col, 0.75))
			ci.draw_line(P.call(0, 0.3), P.call(0, 0.8), col, w * 1.2)
			ci.draw_circle(P.call(0.62, -0.68), s * 0.12, Color(col, 0.6))
		"platform":
			# A gun platform: a deck with two towers.
			ci.draw_rect(Rect2(P.call(-0.85, 0.2), Vector2(1.7, 0.3) * s), col)
			for x in [-0.55, 0.55]:
				ci.draw_rect(Rect2(P.call(x - 0.16, -0.3), Vector2(0.32, 0.5) * s), col)
				ci.draw_line(P.call(x, -0.3), P.call(x + (0.3 if x > 0 else -0.3), -0.8), col, w * 1.3)
			ci.draw_line(P.call(-0.5, 0.5), P.call(0, 0.85), Color(col, 0.6), w)
			ci.draw_line(P.call(0.5, 0.5), P.call(0, 0.85), Color(col, 0.6), w)
		"comsat":
			# A relay: a dish and the waves it sends.
			ci.draw_arc(P.call(-0.25, 0.25), s * 0.5, PI * 0.75, PI * 1.75, 14, col, w * 1.4)
			ci.draw_line(P.call(-0.25, 0.25), P.call(0.1, -0.1), col, w)
			ci.draw_circle(P.call(0.1, -0.1), s * 0.1, col)
			for k in 2:
				ci.draw_arc(P.call(0.1, -0.1), s * (0.42 + 0.3 * k), -PI * 0.5, 0.0, 10, Color(col, 0.75 - 0.25 * k), w)
		_:
			ci.draw_arc(c, s * 0.5, 0, TAU, 20, col, w)


## Which glyph a ship class gets on its badge.
static func ship_glyph(kind: String) -> String:
	match kind:
		"venator", "command", "lucrehulk", "providence", "hutt_cruiser", "subjugator":
			return "carrier" if kind == "providence" or kind == "lucrehulk" else "capital"
		"arc170", "vulture", "trifighter", "hyena", "ywing", "vwing", "v19":
			return "fighter"
		"battery":
			return "battery"
		"platform", "sat", "mines", "ionmines", "comsat", "ioncannon":
			return kind
		"shieldgen":
			return "planet_shield"
	return "frigate"
