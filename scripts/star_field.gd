class_name StarField
extends Control
## A slowly twinkling star background for menus.

var _stars: Array = []
var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1138
	for i in 320:
		_stars.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.5, 1.8), rng.randf_range(0.15, 0.8), rng.randf() * TAU])


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("04060b"))
	# Faint nebula glow
	draw_circle(size * Vector2(0.8, 0.25), size.x * 0.35, Color(0.94, 0.54, 0.14, 0.035))
	draw_circle(size * Vector2(0.15, 0.85), size.x * 0.3, Color(0.24, 0.51, 0.86, 0.04))
	for s in _stars:
		var a: float = s[2] * (0.7 + 0.3 * sin(_t * 1.3 + s[3]))
		draw_circle(s[0] * size, s[1], Color(1, 1, 1, a))
