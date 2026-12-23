class_name GearCard
extends PanelContainer
## What a clone is trying on that isn't his yet, piece by piece with its
## price, and the amber button that buys it (GearShop). It sits under the pane
## in the lockers for as long as he has something on that you haven't paid for.

signal bought
signal dropped

var trooper := {}
var pieces := []        # GearShop items


static func make(t: Dictionary, need: Array) -> GearCard:
	var c := GearCard.new()
	c.trooper = t
	c.pieces = need
	return c


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.94), UITheme.GOLD, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var on := UITheme.label("Trying on", 14, UITheme.MUTED)
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(on)
	var why := GearShop.problem(pieces)
	if why != "":
		head.add_child(UITheme.label(why, 14, UITheme.ACCENT))
	# Two in a row: the kit list above needs the height.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 0)
	col.add_child(grid)
	var kit := Bodygroups.kit_of(trooper)
	var soon := {}      # rank -> what it brings for free
	for id in pieces:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)
		var nm := UITheme.title(GearShop.label(id), 16)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		row.add_child(cost(GearShop.price(id), 16))
		var free := GearShop.comes_with(trooper, id, kit)
		if free != "":
			soon[free] = soon.get(free, []) + [GearShop.label(id).to_lower()]
	for r in soon:
		col.add_child(UITheme.label("Free at %s: %s" % [String(Ranks.info(r).n).to_lower(), ", ".join(soon[r])], 14, UITheme.MUTED, true))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	col.add_child(foot)
	var go := UITheme.button("Buy: %d credits" % GearShop.total(pieces), func(): bought.emit())
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size.y = 38
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = why != ""
	if not go.disabled:
		UITheme.call_to(go)
	go.set_meta("help", "For %s only. On and off: free" % String(trooper.name))
	foot.add_child(go)
	var off := UITheme.button("Take off", func(): dropped.emit())
	off.focus_mode = Control.FOCUS_NONE
	foot.add_child(off)


## A price: the number and the credit sign.
static func cost(n: int, size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(UITheme.title(str(n), size, UITheme.GOLD))
	row.add_child(UITheme.line_icon("credit", size, UITheme.GOLD))
	return row
