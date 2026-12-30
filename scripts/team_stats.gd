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


## How many of them could go: not wounded, not at work on a room.
static func fit(sq: Dictionary) -> int:
	return (sq.get("troopers", []) as Array).filter(func(t): return Works.fit(t)).size()


static func _room(room: int) -> int:
	return room if room > 0 else TeamSize.limit()


## How many of them can fight but have to wait aboard: a detachment from
## before there was a limit, a unit out of the tracker, or more reserves than
## can go.
static func waiting(sq: Dictionary, room := 0) -> int:
	return 0 if sq.get("spare", false) and room <= 0 else maxi(0, fit(sq) - _room(room))


## Does it go down short of men because some are wounded or at work?
static func short(sq: Dictionary, room := 0) -> bool:
	return fit(sq) < (sq.get("troopers", []) as Array).size() and (sq.get("spare", false) and room <= 0 or fit(sq) < _room(room))


## What a detachment is, as stats, not a sentence: "Detachment Commander:
## Corporal Soi", "Squad Size: 6/6 soldiers". Pairs of [name, value, is it bad
## news].
static func lines(sq: Dictionary, room := 0) -> Array:
	var out := []
	if commander(sq) != "":
		out.append(["Detachment Commander", commander(sq), Game.leader_of(sq).get("wounded", false)])
	var hurt := (sq.get("troopers", []) as Array).filter(func(t): return t.get("wounded", false)).size()
	var work := (sq.get("troopers", []) as Array).size() - fit(sq) - hurt
	out.append(["Fit For Duty" if sq.get("spare", false) and room <= 0 else "Squad Size", soldiers(sq, room), short(sq, room)])
	if not sq.get("spare", false) or room > 0:
		out.append_array(care(going(sq, room)))
	if waiting(sq, room) > 0:
		out.append(["Waiting Aboard", str(waiting(sq, room)), false])
	if hurt > 0:
		out.append(["Wounded", str(hurt), true])
	if work > 0:
		out.append(["At Work", str(work), true])
	return out


## The ones who would go down now: fit, and as many as there's room for.
static func going(sq: Dictionary, room := 0) -> Array:
	var men := (sq.get("troopers", []) as Array).filter(func(t): return Works.fit(t))
	men.sort_custom(TeamSize.before)
	return men.slice(0, _room(room))


## Is there a medic with them, and who would be killed if he went down, because
## there isn't (Downed)? Lines like lines().
static func care(men: Array) -> Array:
	if men.is_empty():
		return []
	var medics := men.filter(func(t): return Classes.of(t) == "medic").map(func(t): return String(t.name))
	var risk := Downed.at_risk(men).map(func(t): return String(t.name))
	var out := [["Medic", ", ".join(medics) if not medics.is_empty() else "None", not risk.is_empty()]]
	if not risk.is_empty():
		out.append(["Killed If Down", ", ".join(risk.slice(0, 3)) + (", +%d" % (risk.size() - 3) if risk.size() > 3 else ""), true])
	return out


## The same in one line, where there is no room for two: [words, bad news].
static func care_line(men: Array) -> Array:
	var all := care(men)
	if all.size() > 1:
		return ["No medic, killed if down: %s" % all[1][1], true]
	return ["%s: %s" % [all[0][0], all[0][1]], false] if not all.is_empty() else ["", false]


## The rule behind it, for a right click.
const CARE := "First time down: %d turns to stabilise\nDown again: killed. With a medic on the team: %d turns, every time" % [Downed.TURNS, Downed.TURNS]


## The mark of a man who has been wounded before, for a list. null: he hasn't.
static func scar(t: Dictionary, px := 15) -> Control:
	if not Downed.before(t) or t.has("fell"):
		return null
	var pic := UITheme.line_icon("scar", px, UITheme.GOLD)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## That mark on the corner of a picture (a PanelContainer).
static func scar_on(seat: PanelContainer, t: Dictionary) -> void:
	var pic := scar(t, 14)
	if pic == null:
		return
	var disc := PanelContainer.new()
	disc.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.1, 0.18, 0.94), Color.TRANSPARENT, 9, 2))
	disc.size_flags_horizontal = Control.SIZE_SHRINK_END
	disc.size_flags_vertical = Control.SIZE_SHRINK_END
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.add_child(pic)
	seat.add_child(disc)


## The same with words, for his own page: "Wounded before: Geonosis".
static func scar_words(t: Dictionary) -> String:
	if not Downed.before(t):
		return ""
	var where := []
	for f in t.get("battles", []):
		if f.get("hurt", false) and not f.get("kia", false) and not String(f.p) in where:
			where.append(String(f.p))
	return "Wounded before" + (": " + ", ".join(where.slice(-2)) if not where.is_empty() else "")


static func scar_help(t: Dictionary) -> String:
	return "Down again: killed. With a medic on the team: %d turns to stabilise" % Downed.TURNS if Downed.can_die(t) else "Down again: knocked out. Can't be killed"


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
		if String(e[0]) in ["Medic", "Killed If Down"]:
			for l: Label in row.get_children():
				l.mouse_filter = Control.MOUSE_FILTER_STOP
				l.set_meta("help", CARE)
		col.add_child(row)
	return col
