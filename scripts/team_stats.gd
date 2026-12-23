class_name TeamStats
## A detachment in figures: who commands it and how many of them can fight.
## Every screen that says something about a detachment takes its words here.


## "Corporal Soi": who commands a detachment, by his rank and name ("" if
## nobody does).
static func commander(sq: Dictionary) -> String:
	var t := Game.leader_of(sq)
	return "" if t.is_empty() or sq.get("spare", false) else "%s %s" % [Ranks.info(String(t.rank)).n, t.name]


## "3/4": how many of them go down, out of how many a detachment has room for
## (TeamSize). In the reserves: how many can fight, out of how many there are.
## room: they're about to go, and this many of them can (a boarding party can
## be bigger than a detachment, Game.prize_room, and the reserves go as one).
static func strength(sq: Dictionary, room := 0) -> String:
	if sq.get("spare", false) and room <= 0:
		return "%d/%d" % [fit(sq), (sq.get("troopers", []) as Array).size()]
	return "%d/%d" % [mini(fit(sq), _room(room)), _room(room)]


static func soldiers(sq: Dictionary, room := 0) -> String:
	return "%s %s" % [strength(sq, room), "soldier" if sq.get("spare", false) and room <= 0 and sq.get("troopers", []).size() == 1 else "soldiers"]


## How many of them aren't wounded.
static func fit(sq: Dictionary) -> int:
	return (sq.get("troopers", []) as Array).filter(func(t): return not t.get("wounded", false)).size()


static func _room(room: int) -> int:
	return room if room > 0 else TeamSize.limit()


## How many of them can fight but have to wait aboard: a detachment from
## before there was a limit, a unit out of the tracker, or more reserves than
## can go.
static func waiting(sq: Dictionary, room := 0) -> int:
	return 0 if sq.get("spare", false) and room <= 0 else maxi(0, fit(sq) - _room(room))


## Does it go down short of men because some are wounded?
static func short(sq: Dictionary, room := 0) -> bool:
	return fit(sq) < (sq.get("troopers", []) as Array).size() and (sq.get("spare", false) and room <= 0 or fit(sq) < _room(room))


## What a detachment is, as stats (Casper, Dec 22: "less like a sentence and
## more like stats: Detachment Commander: Corporal Soi / Squad Size: 6/6
## soldiers"). Pairs of [name, value, is it bad news].
static func lines(sq: Dictionary, room := 0) -> Array:
	var out := []
	if commander(sq) != "":
		out.append(["Detachment Commander", commander(sq), Game.leader_of(sq).get("wounded", false)])
	var hurt: int = (sq.get("troopers", []) as Array).size() - fit(sq)
	out.append(["Fit For Duty" if sq.get("spare", false) and room <= 0 else "Squad Size", soldiers(sq, room), short(sq, room)])
	if waiting(sq, room) > 0:
		out.append(["Waiting Aboard", str(waiting(sq, room)), false])
	if hurt > 0:
		out.append(["Wounded", str(hurt), true])
	return out


## How big a detachment can be, and the way to more, for the screen where you
## build them.
static func limits() -> Array:
	var out := ["Limit: %d soldiers" % TeamSize.limit()]
	var next := TeamSize.next()
	if not next.is_empty():
		var a: Dictionary = Game.lab.active()
		out.append("Next: %d, %s" % [next.men, "researching" if String(a.get("id", "")) == next.project else "research (Vale)"])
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
