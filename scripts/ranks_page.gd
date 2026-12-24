class_name RanksPage
extends GlassPane
## Every rank and who holds it (Casper, Dec 22: the rank system). One row a
## rank: officers' posts, then the seats of the warrant officers, sergeants
## and corporals, each with the man in it or an empty frame. Under a full rank
## the men who have earned it and wait. A page of the Squad management
## terminal (army_screen.gd); the rules are in RankRules and Officers.

signal picked(t: Dictionary)          ## show me his detachment
signal recruit()                      ## a post is open: who are the candidates?

const WIDE := 1024.0
const TILE := 50.0
const SHOWN := 14                     ## men of one rank; the rest are a number
const WORDS := {"officer": "Officers", "warrant": "Warrant officers", "sergeant": "Sergeants", "corporal": "Corporals"}
## What they do for the men they lead in a fight (command.gd).
const DOES := {"officer": "Order: once per battle", "warrant": "Order: squad back up", "sergeant": "Order: +1 action, 1 soldier", "corporal": "+5 aim, 4 tiles"}

var _col: VBoxContainer


func _init() -> void:
	super(0.0, true, 18)


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -WIDE * 0.5
	offset_right = WIDE * 0.5
	offset_top = 44
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 12)
	add_child(_col)


func refresh() -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	var top := HBoxContainer.new()
	_col.add_child(top)
	var h := UITheme.title("Ranks", 28)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(h)
	var n := Officers.soldiers()
	var sum := UITheme.label("%d %s" % [n, "soldier" if n == 1 else "soldiers"], 18, UITheme.MUTED)
	sum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(sum)
	_officers()
	for rank in RankRules.SEATS:
		_rank(rank)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 28)
	_col.add_child(foot)
	var stats := [["Promoted by", "battles, wins, kills"], ["No free seat", "waiting line"], ["No limit", "privates, lance corporals"]]
	var new_men: int = (RankRules.men() + RankRules.away()).filter(RankRules.unassigned).size()
	if new_men > 0:
		stats.append(["Unassigned", "%d (%d or %d battles: private)" % [new_men, RankRules.BATTLES, RankRules.BATTLES_QUIET]])
	for e in stats:
		var stat := HBoxContainer.new()
		stat.add_theme_constant_override("separation", 6)
		foot.add_child(stat)
		stat.add_child(UITheme.label("%s:" % e[0], 15, UITheme.MUTED))
		stat.add_child(UITheme.label(e[1], 15, UITheme.TEXT))
	_shrink()


## As tall as what's in it (the wrapped lines know their height a frame later).
func _shrink() -> void:
	size.y = 0
	await get_tree().process_frame
	size.y = 0


## The officers: those you recruited on your posts, the posts still open, and
## the ones who came to you some other way.
func _officers() -> void:
	var mine := Officers.recruited()
	var others := (RankRules.men() + RankRules.away()).filter(func(t): return RankRules.limited(t) and RankRules.is_officer(t) and not t.get("officer", false))
	others.sort_custom(func(x, y): return Game.seniority(x) < Game.seniority(y))
	mine.sort_custom(func(x, y): return Game.seniority(x) < Game.seniority(y))
	var open := Officers.open_posts()
	var row := _row("officer", "", "%d of %d" % [mine.size(), maxi(Officers.posts(), mine.size())] if Officers.posts() > 0 or not mine.is_empty() else "No post yet", RankRules.OFFICER_LEADS)
	for t in mine:
		row.add_child(_seat(t))
	for i in mini(open, SHOWN):
		row.add_child(_seat({}, true))
	if not others.is_empty():
		if not mine.is_empty() or open > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 14
			row.add_child(gap)
		for t in others.slice(0, 5):
			row.add_child(_seat(t))
		if others.size() > 5:
			row.add_child(UITheme.label("+%d" % (others.size() - 5), 16, UITheme.MUTED))
	var pad := Control.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pad)
	if open > 0:
		var b := UITheme.call_to(UITheme.icon_button("plus", "Recruit an officer", func(): recruit.emit()))
		b.name = "Recruit"
		b.custom_minimum_size.y = 42
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	else:
		var need := Officers.short_of_next()
		var l := UITheme.label("1 per %d soldiers\nNext: %d more soldiers" % [RankRules.MEN_PER_OFFICER, need], 15, UITheme.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)


func _rank(rank: String) -> void:
	var men := RankRules.held(rank)
	men.sort_custom(func(x, y): return Game.seniority(x) < Game.seniority(y))
	var seats: int = RankRules.SEATS[rank]
	var row := _row(rank, rank, "%d of %d" % [men.size(), seats], int(RankRules.LEADS[rank]))
	for t in men.slice(0, SHOWN):
		row.add_child(_seat(t))
	if men.size() > SHOWN:
		row.add_child(UITheme.label("+%d" % (men.size() - SHOWN), 16, UITheme.MUTED))
	for i in seats - men.size():
		row.add_child(_seat({}))
	var wait := RankRules.line(rank)
	if RankRules.room(rank) <= 0 and not wait.is_empty():
		var l := HBoxContainer.new()
		l.name = "Wait_" + rank
		l.add_theme_constant_override("separation", 6)
		(row.get_parent() as Node).add_child(l)
		if wait[0].get("star", false):
			l.add_child(UITheme.line_icon("star", 15, UITheme.TEXT))
		var t := UITheme.label("Next up: %s" % String(wait[0].name) + (", then %s" % ", ".join(wait.slice(1, 4).map(func(m): return String(m.name))) if wait.size() > 1 else "") \
			+ (" and %d more" % (wait.size() - 4) if wait.size() > 4 else ""), 15, UITheme.TEXT)
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(t)
	elif RankRules.room(rank) <= 0:
		row.tooltip_text = "Seats: full"


## The frame of a row: badge, name, how many, what they can lead. Returns the
## box its men go in.
func _row(key: String, badge: String, count: String, leads: int) -> HBoxContainer:
	var line := ColorRect.new()
	line.color = Color(UITheme.LINE, 0.22)
	line.custom_minimum_size.y = 1
	_col.add_child(line)
	var row := HBoxContainer.new()
	row.name = "Rank_" + key
	row.add_theme_constant_override("separation", 14)
	_col.add_child(row)
	var left := HBoxContainer.new()
	left.custom_minimum_size.x = 206
	left.add_theme_constant_override("separation", 9)
	row.add_child(left)
	left.add_child(Ranks.badge(badge if badge != "" else String(RankRules.OFFICERS[1]), 30))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -4)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(words)
	words.add_child(UITheme.title(String(WORDS[key]), 19))
	var n := UITheme.label(count, 16, UITheme.TEXT)
	n.name = "Count"
	words.add_child(n)
	words.add_child(UITheme.label("Lead %d detachment%s" % [leads, "" if leads == 1 else "s"], 14, UITheme.MUTED))
	words.add_child(UITheme.label(String(DOES[key]), 14, UITheme.MUTED))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_theme_constant_override("separation", 4)
	row.add_child(right)
	var men := HBoxContainer.new()
	men.name = "Men"
	men.add_theme_constant_override("separation", 5)
	right.add_child(men)
	Sfx.wire_buttons(men)
	return men


## One seat: the man in it (a click shows his detachment), or nobody.
func _seat(t: Dictionary, open := false) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(TILE, TILE + 17)
	if t.is_empty():
		b.disabled = not open
		var sb := UITheme.box(Color(UITheme.BLUE_DEEP, 0.12), Color(UITheme.GOLD if open else UITheme.BLUE, 0.9 if open else 0.3), 8, 2)
		for st in ["normal", "disabled", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		if open:
			b.tooltip_text = "Recruit an officer"
			b.pressed.connect(func(): recruit.emit())
			var hold := CenterContainer.new()
			hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UITheme.fill(hold)
			hold.add_child(UITheme.line_icon("plus", 22, UITheme.GOLD))
			b.add_child(hold)
		return b
	b.set_meta("uid", int(t.get("uid", 0)))
	var plain := UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.BLUE, 0.7), 8, 2)
	b.add_theme_stylebox_override("normal", plain)
	var had := RankRules.seat_of(t) != String(t.rank)
	var what := "%s %s" % [Ranks.info(String(t.rank)).n, t.name]
	if had:
		what += " (seat kept)"
	elif RankRules.is_officer(t):
		what += "\n%s officer\n%s" % [Officers.info(Officers.style(t)).name, Officers.ship_words(t)]
	var gone := not RankRules.men().any(func(m): return is_same(m, t))
	b.tooltip_text = "%s\n%s" % [what, "Status: away, seat kept" if gone else "Click: show detachment"]
	b.pressed.connect(func(): picked.emit(t))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -3)
	UITheme.fill(col)
	b.add_child(col)
	var pic := HoloHeads.bust(t, int(TILE) - 4, HoloHeads.HURT if t.get("wounded", false) else HoloHeads.BLUE)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if had or gone:
		pic.modulate.a = 0.45
	col.add_child(pic)
	var nm := UITheme.label(String(t.name), 13, UITheme.ACCENT if t.get("wounded", false) else UITheme.TEXT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	return b
