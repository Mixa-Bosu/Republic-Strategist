class_name ResourceForecast
extends PanelContainer
## The fold-out under "Resources in 15:51" (Casper, round 18): everything
## coming in and going out over the next 24 hours, with a timer for each.

const GS := preload("res://scripts/game_state.gd")

var _col: VBoxContainer
var _tick := 0.0
var _tween: Tween


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.97), UITheme.BLUE, 12))
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = 430
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 4)
	add_child(_col)
	visible = false


func fold_out() -> void:
	if visible:
		return
	_build()
	visible = true
	reset_size()
	pivot_offset = Vector2(size.x * 0.5, 0)
	scale = Vector2(1, 0.02)
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale:y", 1.0, 0.26)
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)


func fold_in() -> void:
	if not visible:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "scale:y", 0.02, 0.16)
	_tween.tween_property(self, "modulate:a", 0.0, 0.16)
	_tween.chain().tween_callback(func(): visible = false)


func _process(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_build()


static func _in(secs: float) -> String:
	if secs <= 0.0:
		return "now"
	if secs < 3600.0:
		return "%02d:%02d" % [floori(secs / 60.0), int(secs) % 60]
	return GS.duration_text(secs)


func _build() -> void:
	for c in _col.get_children():
		c.queue_free()
	var now := GS._now()
	var t := UITheme.label("NEXT 24 HOURS", 16, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.kfont())
	_col.add_child(t)
	if Game.phase != "campaign":
		_col.add_child(UITheme.label("Start a campaign first.", 14, UITheme.MUTED))
		return
	if Game.is_paused():
		_col.add_child(UITheme.label("The war is paused for %s. Nothing comes in or goes out until then." % GS.duration_text(Game.pause_until - now), 13, UITheme.GOLD, true))
	var net_c := 0
	var net_s := 0
	var next_pay := Game.seconds_to_income()
	var cr: int = Game.income_of(Game.REPUBLIC)
	var sup: int = Game.econ.supply_income()

	_head("INCOME")
	_row("Credits from your worlds", "+%d" % cr, "every 30 min · next in %s" % _in(next_pay), UITheme.GOLD)
	_row("Supplies from your worlds", "+%d" % sup, "every 30 min · next in %s" % _in(next_pay), Color("6fd18b"))
	net_c += cr * 48
	net_s += sup * 48
	# Daily supply drop: at local midnight (or ready now).
	var streak := mini(Game.drop_streak + 1, 7)
	var td := Time.get_time_dict_from_system()
	var to_midnight: float = 86400.0 - (td.hour * 3600 + td.minute * 60 + td.second)
	_row("Daily supply drop", "+%d cr, +%d sup" % [100 + 50 * streak, 10 + 5 * streak], "in %s" % _in(to_midnight), UITheme.GOLD)
	net_c += 100 + 50 * streak
	net_s += 10 + 5 * streak

	_head("EXPENSES")
	var up: int = Game.econ.daily_upkeep()
	var up_at := float(Game.eco.get("next_upkeep_at", 0.0))
	if up > 0:
		_row("Building upkeep", "−%d sup" % up, "in %s" % _in(up_at - now) if up_at > 0.0 else "daily", UITheme.ACCENT)
		net_s -= up
	for l in Game.eco.get("loans", []):
		var due := float(l.due) - now
		var late := due <= 0.0
		_row("Hutt loan", "−%d cr" % int(l.owed), "OVERDUE: +5%% every 6 h" if late else "due in %s" % _in(due), UITheme.ACCENT)
		if due < 86400.0:
			net_c -= int(l.owed)
	if up == 0 and Game.eco.get("loans", []).is_empty():
		_col.add_child(UITheme.label("Nothing due.", 13, UITheme.MUTED))

	# Arrivals: not money, but they're timers too.
	var arr := []
	for pid in Game.planets:
		if Game.planets[pid].owner != Game.REPUBLIC:
			continue
		for s in Game.planets[pid].get("slots", []):
			if s.kind == "dock" and s.has("current"):
				arr.append([float(s.ready_at), "%s at the %s Dock" % [s.current.get("name", "A clone"), Game.planets[pid].name]])
			elif s.kind == "infirmary":
				for pt in Game.infirmary_patients(s):
					var tr := Game.trooper_by_uid(pt.uid)
					arr.append([float(pt.ready_at), "%s leaves the infirmary" % tr.get("name", "A clone")])
	if not arr.is_empty():
		_head("ARRIVALS")
		arr.sort_custom(func(x, y): return x[0] < y[0])
		for a in arr.slice(0, 5):
			_row(a[1], "", "in %s" % _in(a[0] - now), UITheme.TEXT)
		if Game.arrivals.size() > 0:
			_col.add_child(UITheme.label("%d more clones waiting for a dock." % Game.arrivals.size(), 12, UITheme.MUTED))

	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.6)
	rule.custom_minimum_size.y = 1
	_col.add_child(rule)
	_row("Over 24 hours", "%+d cr  ·  %+d sup" % [net_c, net_s], "about", UITheme.ORANGE)


func _head(text: String) -> void:
	var l := UITheme.label(text, 12, UITheme.BLUE)
	_col.add_child(l)


func _row(what: String, amount: String, when: String, col: Color) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	_col.add_child(r)
	var n := UITheme.label(what, 14, UITheme.TEXT)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.clip_text = true
	r.add_child(n)
	r.add_child(UITheme.label(amount, 14, col))
	var w := UITheme.label(when, 12, UITheme.MUTED)
	w.custom_minimum_size.x = 150
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(w)
