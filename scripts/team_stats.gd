class_name TeamStats
## A detachment in figures: who commands it and how many of them can fight.
## Every screen that says something about a detachment takes its words here.


## "Corporal Soi": who commands a detachment, by his rank and name ("" if
## nobody does).
static func commander(sq: Dictionary) -> String:
	var t := Game.leader_of(sq)
	return "" if t.is_empty() or sq.get("spare", false) else "%s %s" % [Ranks.info(String(t.rank)).n, t.name]


## "5/6": how many of them can fight, out of how many there are.
static func strength(sq: Dictionary) -> String:
	var men: Array = sq.get("troopers", [])
	return "%d/%d" % [men.filter(func(t): return not t.get("wounded", false)).size(), men.size()]


static func soldiers(sq: Dictionary) -> String:
	return "%s %s" % [strength(sq), "soldier" if sq.get("troopers", []).size() == 1 else "soldiers"]


## What a detachment is, as stats (Casper, Dec 22: "less like a sentence and
## more like stats: Detachment Commander: Corporal Soi / Squad Size: 6/6
## soldiers"). Pairs of [name, value, is it bad news].
static func lines(sq: Dictionary) -> Array:
	var out := []
	if commander(sq) != "":
		out.append(["Detachment Commander", commander(sq), Game.leader_of(sq).get("wounded", false)])
	var n: int = sq.get("troopers", []).size()
	var hurt: int = sq.get("troopers", []).filter(func(t): return t.get("wounded", false)).size()
	out.append(["Fit For Duty" if sq.get("spare", false) else "Squad Size", soldiers(sq), hurt > 0])
	if hurt > 0:
		out.append(["Wounded", str(hurt), true])
	elif n > 8 and not sq.get("spare", false):
		out.append(["Ground Fights", "8 at a time", false])
	return out


## What the commander's rank does for them in a fight, and a corporal too many.
static func command(sq: Dictionary) -> Array:
	var t := Game.leader_of(sq)
	if t.is_empty() or sq.get("spare", false):
		return []
	var out := [["Command Bonus", RankRules.gives(t), false]]
	if RankRules.crowded(sq) > 0:
		out.append(["Corporals", "%d, room for %d" % [RankRules.CORPORALS_IN_TEAM + RankRules.crowded(sq), RankRules.CORPORALS_IN_TEAM], true])
	return out


## Those stats as lines on a screen (`full` = with the commander's bonus).
static func block(sq: Dictionary, px := 16, centred := false, full := false) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -3)
	for e in lines(sq) + (command(sq) if full else []):
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		if centred:
			row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(UITheme.label("%s:" % e[0], px, UITheme.MUTED))
		row.add_child(UITheme.label(String(e[1]), px, UITheme.ACCENT if e[2] else UITheme.TEXT))
		col.add_child(row)
	return col
