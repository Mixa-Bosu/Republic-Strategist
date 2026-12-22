class_name PerkCard
extends PanelContainer
## The words of one perk: its icon, name, what it does, and the amber button
## that takes it. Used beside a clone's perk tree and after a promotion.

signal taken(id: String)
signal swapped(id: String)

var perk := {}
var trooper := {}
var big := false                # after a promotion: a tall card, icon on top

var _go: Button
var _hex: PerkTree.PerkHex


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
	var hex := PerkTree.PerkHex.new()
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
	var kind := UITheme.label("New button on his action bar" if perk.has("gives") else ("%s mastery, always on" % Classes.info(String(perk.cls)).name if int(perk.tier) == 3 else "Always on"), 14, UITheme.MUTED)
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
			_go = UITheme.call_to(UITheme.button("Take it", func(): taken.emit(String(perk.id))))
			_go.focus_mode = Control.FOCUS_NONE
			_go.custom_minimum_size.y = 46
			col.add_child(_go)
		"owned":
			col.add_child(UITheme.label("He has this one", 15, UITheme.GREEN))
		"passed":
			col.add_child(UITheme.label("He took %s instead" % String(Perks.info(Perks.taken(trooper, int(perk.tier))).name), 15, UITheme.MUTED, true))
			if not trooper.has("fell"):
				_offer_swap(col)
		"rank":
			col.add_child(UITheme.label("Opens at %s" % String(Ranks.info(Perks.rank_for(trooper, int(perk.tier))).n).to_lower(), 15, UITheme.MUTED))


## The way back: the other one of the pair, for credits and a rank (Casper,
## Dec 22). It says what he loses, and the button wants a second click.
func _offer_swap(col: VBoxContainer) -> void:
	var down := RankRules.below(trooper)
	var stays := down == String(trooper.rank)      # (a second lieutenant: he only loses his XP)
	var now := String(Ranks.info(String(trooper.rank)).n).to_lower()
	var words := "Swapping makes him a %s again." % String(Ranks.info(down).n).to_lower() if not stays else "Swapping costs him all his XP."
	var gone := Perks.swap_loses(trooper)
	var mine := Perks.taken(trooper, int(perk.tier))
	if mine in gone:
		words += " He picks again when he's back at %s." % now
	else:
		var names := gone.map(func(id): return String(Perks.info(String(id)).name))
		if not names.is_empty():
			words += " He loses %s, and picks again when he's back at %s." % [" and ".join(names), now]
	col.add_child(UITheme.label(words, 14, UITheme.TEXT, true))
	var why := Perks.swap_shut(trooper, String(perk.id))
	if why != "":
		col.add_child(UITheme.label(why, 14, UITheme.ACCENT, true))
		return
	var ask := "%s, %d credits" % ["Give up %s" % String(Perks.info(mine).name) if mine in gone else "Swap", Perks.swap_cost(trooper)]
	var b := Button.new()
	b.text = ask
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 42
	b.pressed.connect(func():
		if not b.has_meta("sure"):
			b.set_meta("sure", true)
			b.text = "Sure? He goes down to %s" % String(Ranks.info(down).n).to_lower() if not stays else "Sure? He starts his XP over"
			UITheme.call_to(b)
			Sfx.play("ui_click")
			return
		swapped.emit(String(perk.id)))
	col.add_child(b)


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
