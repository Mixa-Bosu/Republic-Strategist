class_name TeamSize
## How many soldiers a detachment has room for (Casper, Dec 23: "Only let
## detachments of up to 4 form to begin with, base difficulty around this, and
## make it so you can research or unlock some way to upgrade ... the first
## upgrade allows you to then bring 6 and then the second upgrade to 8").
##
## The number does three things:
##   * nobody can be added to a full detachment (Game.move_man)
##   * that many land in a fight (battle.gd). A bigger detachment out of an
##     older save stays together: its leader and the most senior men go, the
##     others wait aboard.
##   * there are as many droids as that many clones can handle: the fights
##     were made for eight, a smaller detachment meets a part of them (share()).
##     That happens as a fight starts, never on the map: a world's garrison is
##     what it is, and the detachments grow
##
## The upgrades are two of Pte. Vale's projects (Research, "ground"). A LEGO
## campaign has no limit but the field's: its detachments are your figures.

const START := 4
const MOST := 8                # what a battlefield has room for (Battle.MAX_DEPLOY)
const UPGRADES := [["team_6", 6], ["team_8", 8]]      # [the project's perk, soldiers]
## How much of a fight made for eight clones there is for fewer. (Less than
## their share would be easier than it was with eight, a bit more keeps the
## upgrades worth having. Measured: CHANGELOG, "Detachments of 4".)
const SHARE := {4: 0.6, 6: 0.85, 8: 1.0}
const LEAST := 3               # droids in any fight


## Soldiers in a detachment, as things stand.
static func limit() -> int:
	if Game.json_led:
		return MOST
	var n := START
	for u in UPGRADES:
		if Game.lab != null and Game.lab.has_perk(u[0]):
			n = maxi(n, int(u[1]))
	return n


## The next step up: {men, project (its id)}, {} = there is none.
static func next() -> Dictionary:
	for u in UPGRADES:
		if int(u[1]) > limit():
			return {"men": int(u[1]), "project": Research.perk_node(u[0])}
	return {}


## Places left in a detachment (the reserves have no end).
static func room(sq: Dictionary) -> int:
	return 999 if sq.get("spare", false) else maxi(0, limit() - (sq.get("troopers", []) as Array).size())


## Soldiers too many: a detachment from before there was a limit.
static func over(sq: Dictionary) -> int:
	return 0 if sq.get("spare", false) else maxi(0, (sq.get("troopers", []) as Array).size() - limit())


## The order they go in: the leader you picked, then by rank, then whoever has
## been with you longest. (Every list of who lands is sorted with this: the
## ride, the landing and the field have to agree on the same men.)
static func before(x: Dictionary, y: Dictionary) -> bool:
	var a := Game.seniority(x)
	var b := Game.seniority(y)
	return a < b if a != b else int(x.get("uid", 0)) < int(y.get("uid", 0))


## Who of these goes down.
static func landing(men: Array) -> Array:
	var out := men.duplicate()
	out.sort_custom(before)
	return out.slice(0, limit())


## These men as detachments no bigger than allowed: [[men], [men], ...].
static func split(men: Array) -> Array:
	var out := []
	for i in range(0, men.size(), limit()):
		out.append(men.slice(i, i + limit()))
	return out


# ================================================================ how many droids

## heads: how many clones a fight has room for, whoever comes along included.
static func share(heads: int) -> float:
	var h := clampi(heads, START, MOST)
	return SHARE[h] if SHARE.has(h) else (float(SHARE[h - 1]) + float(SHARE[h + 1])) / 2.0


## Out of n droids on a world: how many this fight is against.
static func droids(n: int, heads := limit()) -> int:
	return clampi(roundi(n * share(heads)), mini(n, LEAST), n)


## The same for a small number: reinforcements, guards, shells from orbit.
static func few(n: int, heads := limit(), least := 1) -> int:
	return 0 if n <= 0 else maxi(least, roundi(n * share(heads)))


## Which of them those are ([t, army] entries): their leaders always, and of
## the others as many of every kind as it happens to be. [[in it], [not]]
static func pick(pool: Array, heads := limit()) -> Array:
	var boss: Array = pool.filter(func(p): return p.t.get("boss", false))
	var men: Array = pool.filter(func(p): return not p.t.get("boss", false))
	men.shuffle()
	var n := maxi(0, droids(pool.size(), heads) - boss.size())
	return [boss + men.slice(0, n), men.slice(n)]
