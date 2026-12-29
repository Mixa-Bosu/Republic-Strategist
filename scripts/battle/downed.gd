class_name Downed
## What becomes of a clone of yours who goes down in a ground fight. The same
## in every one of them:
##   the first time ever  he bleeds, for battle.BLEED_TURNS turns. Stabilised
##                        in time (or the fight ends first): wounded. Else dead
##   from then on         he is killed where he falls, unless a medic is on the
##                        team: then he bleeds as he did the first time
## Where there is no field to help him on (auto-resolve, a boarding or a job
## left to the dice) nobody bleeds: wounded, or killed, by the same two lines.
## The mark for "has been down before" is t.scarred. It never clears, and any
## other wound leaves it too.

## Turns: how long he bleeds. battle.bleed_turns() adds perks and officers.
const TURNS := 5


## Has he been down or wounded before, in any fight?
static func before(t: Dictionary) -> bool:
	return t.get("scarred", false)


## The story's own men ([C]), the commander and other regiments' men are only
## knocked out, whatever happens.
static func can_die(t: Dictionary) -> bool:
	return not (t.get("hero", false) or t.get("ally", false) or Cast.safe(t))


## Is one of these a medic who is fit to go?
static func medic_in(men: Array) -> bool:
	return men.any(func(t): return Classes.of(t) == "medic" and not t.get("wounded", false))


## Is there a medic with them in this fight (battle.gd)? He counts while he is
## down himself, but not once he is dead or flown out. (Or an aid post.)
static func medic(b) -> bool:
	return b.mission != null and b.mission.aid_post() or b.units.any(func(u): return b._bleeds(u) and Classes.of(u.t) == "medic" and not String(u.get("down", {}).get("out", "")) in ["dead", "lifted"])


## Does it kill him to go down now? again: he was down earlier in this fight.
static func kills(t: Dictionary, with_medic: bool, again := false) -> bool:
	return can_die(t) and not with_medic and (before(t) or again)


## Who of these men would be killed if he went down: nobody with a medic along.
static func at_risk(men: Array) -> Array:
	var go := men.filter(func(t): return not t.get("wounded", false))
	return [] if medic_in(go) else go.filter(func(t): return kills(t, false))


# ================================================================ after a fight

## How a unit of battle.gd's comes out of it: "fine" (never went down), "up"
## (down, but on his feet again or flown out), "wounded" or "dead".
static func fate(u: Dictionary) -> String:
	var out := String(u.get("down", {}).get("out", ""))
	if out == "dead":
		return "dead"
	if out == "lifted" or int(u.hp) > 0:
		return "up" if u.get("fell", false) else "fine"
	return "wounded"


## Puts that in his file. where: the world's id, or "ship:" and a name
## (Game.place_name). Another regiment's man has no file here.
static func book(t: Dictionary, what: String, where: String) -> void:
	if what == "fine" or t.get("ally", false):
		return
	if what == "dead" and can_die(t):
		Game.bled_out(t, where)
		return
	t.scarred = true
	if what != "up":
		t.wounded = true


## A fight nobody played out: everybody in `men` who isn't in `up` (and wasn't
## wounded already) went down. Returns {"hurt": [men], "dead": [men]}.
static func toll(men: Array, up: Array, with_medic: bool, where: String) -> Dictionary:
	var got := {"hurt": [], "dead": []}
	var keep := {}
	for t in up:
		keep[t.uid] = true
	for t in men.duplicate():
		if t.get("wounded", false) or keep.has(t.uid):
			continue
		var what := "dead" if kills(t, with_medic) else "wounded"
		book(t, what, where)
		if what == "dead" and t.has("fell"):
			t.fell.how = "again"
		(got.dead if what == "dead" else got.hurt).append(t)
	return got
