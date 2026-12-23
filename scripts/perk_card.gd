class_name PerkCard
extends PanelContainer
## The words of one perk: its icon, name, what it does, and the amber button
## that takes it. Used after a promotion; the Class tab has its own (ClassTab).

signal taken(id: String)

var perk := {}
var trooper := {}
var big := false                # after a promotion: a tall card, icon on top

var _go: Button
var _hex: PerkHex


static func make(id: String, t: Dictionary, tall := false) -> PerkCard:
	var c := PerkCard.new()
	c.perk = Perks.info(id)
	c.trooper = t
	c.big = tall
	return c


func _ready() -> void:
	var st := Perks.state(trooper, String(perk.id))
	add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.94), UITheme.GOLD if st == "open" else UITheme.LINE, 16))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var hex := PerkHex.new()
	hex.perk = perk
	hex.state = "plain" if st == "open" else st
	hex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hex = hex
	var px := 104.0 if big else 58.0
	hex.custom_minimum_size = Vector2(px, px)
	var head: BoxContainer = VBoxContainer.new() if big else HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	hex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	head.add_child(hex)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var nm := UITheme.title(String(perk.name), 26 if big else 20)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(nm)
	var kind := UITheme.label("Battle ability" if perk.has("gives") else ("%s mastery, always on" % Classes.info(String(perk.cls)).name if int(perk.tier) == 3 else "Always on"), 14, UITheme.MUTED)
	words.add_child(kind)
	if big:
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d := UITheme.label(String(perk.desc), 17 if big else 15, UITheme.TEXT, true)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if big:
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(d)
	match st:
		"open":
			_go = UITheme.call_to(UITheme.button("Choose", func(): taken.emit(String(perk.id))))
			_go.focus_mode = Control.FOCUS_NONE
			_go.custom_minimum_size.y = 46
			col.add_child(_go)
		"owned":
			col.add_child(UITheme.label("Current perk", 15, UITheme.GREEN))
		"rank":
			col.add_child(UITheme.label("Unlocks at: %s" % String(Ranks.info(Perks.rank_for(trooper, int(perk.tier))).n).to_lower(), 15, UITheme.MUTED))


## What a swap to the other perk of the pair does to him (Casper, Dec 22:
## credits, and he goes down a rank).
static func swap_words(t: Dictionary, id: String) -> String:
	var down := RankRules.below(t)
	var stays := down == String(t.rank)      # (a second lieutenant: he only loses his XP)
	var now := String(Ranks.info(String(t.rank)).n).to_lower()
	var words := "Rank after: %s" % String(Ranks.info(down).n).to_lower() if not stays else "XP after: 0"
	var names := Perks.swap_loses(t).map(func(x): return String(Perks.info(String(x)).name))
	var mine := String(Perks.info(Perks.taken(t, int(Perks.info(id).tier))).name)
	if not mine in names:
		names.push_front(mine)
	words += "\nLoses: %s" % ", ".join(names)
	if names.size() > 1 or not Perks.swap_loses(t).is_empty():
		words += "\nPicks again at: %s" % now
	return words


## It's his now: the button goes and the hexagon fills, with a small pop.
func settle() -> void:
	_hex.state = "owned"
	_hex.pivot_offset = _hex.size * 0.5
	_hex.queue_redraw()
	_go.disabled = true
	_go.text = "Learned"
	_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hex.modulate = Color(2.0, 2.0, 2.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_hex, "modulate", Color.WHITE, 0.5)
	tw.tween_property(_hex, "scale", Vector2.ONE, 0.45).from(Vector2(1.35, 1.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
