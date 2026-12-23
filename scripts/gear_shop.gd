class_name GearShop
extends RefCounted
## Attachments cost credits (Casper, Dec 23): "I want it so the attachments on
## troopers, you have to buy them now, with credits, you have to buy them per
## trooper."
##
## An attachment is a part of his kit that goes on or comes off: sun visor,
## antenna, pauldron, backpack... Armour, helmet, paint, hair and beard are not
## (FREE_KEYS). You buy one for one man, once: from then on he puts it on and
## takes it off as he likes, on any armour that takes it.
##
## What comes with his rank, class or armour set (Bodygroups.defaults_for) he
## has for as long as he holds it, and pays nothing: a new sergeant's pauldron,
## a signaller's visor, the holsters of a set of ARC armour, a story clone's
## own look. If he's killed, what you bought him is gone with him. The LEGO
## tracker's clones pay for nothing: they are your real figures, and wear what
## those wear (the same men RankRules leaves alone).
##
## On the man himself: owned = [items]. He has none until you first change
## something on him; whatever was picked for him up to then (an older save, or
## a man who joins with a look of his own) is his: see owned().
## Bodygroups.of() asks strip(), so nobody is ever seen in a piece he hasn't
## got. The buying is in the lockers (TrooperPanel, GearCard).

## Item -> credits. An item is a Bodygroups key, or for his back "back_<what>".
const PRICES := {
	"pads": 10, "kilt": 10, "pouch": 10,
	"plate": 15, "holster": 15, "clip": 15,
	"visor": 20, "binos": 20, "range": 20, "antenna": 20, "straps": 20, "sash": 20,
	"comms": 25, "comms2": 25, "back_pack": 25,
	"kama": 30, "shoulder": 30, "chest": 30, "back_arc": 30,
	"gear": 40, "back_rocket": 50, "back_jet": 60, "back_cody": 60,
}
const OTHER := 20            # a part that isn't in the list yet
const NAMES := {"back_pack": "Backpack", "back_arc": "ARC backpack", "back_jet": "Jetpack", "back_cody": "Jump pack",
	"back_rocket": "Rocket launcher"}
const FREE_KEYS := ["armour", "helmet", "marks", "hair", "face"]


# ================================================================ what there is

static func price(item: String) -> int:
	return int(PRICES.get(item, OTHER))


static func total(items: Array) -> int:
	var n := 0
	for i in items:
		n += price(i)
	return n


static func label(item: String) -> String:
	return String(NAMES.get(item, Bodygroups.LABELS.get(item, item.capitalize())))


## The item behind one choice ("" = nothing to buy: "none", off, or a free key).
## Up or down, his binoculars are the same pair.
static func item(key: String, value) -> String:
	if key in FREE_KEYS or not Bodygroups.DEFAULT.has(key) or str(value) == str(Bodygroups.DEFAULT[key]):
		return ""
	return "back_%s" % value if key == "back" else key


## The key an item belongs to.
static func key_of(id: String) -> String:
	return "back" if id.begins_with("back_") else id


## The attachments in a look, or in what was picked for a man. With a kit: only
## those its model has (the rest don't show).
static func items(b: Dictionary, kit := "") -> Array:
	var have := Bodygroups.parts(kit) if kit != "" else {}
	var out := []
	for k in b:
		var id := item(k, b[k])
		if id == "" or (kit != "" and (not have.has(k) or (have[k] is Array and not b[k] in have[k]))):
			continue
		out.append(id)
	return out


# ================================================================ whose it is

## Does he pay at all? Not in a LEGO campaign.
static func pays(t: Dictionary) -> bool:
	return RankRules.limited(t)


## What he got with his rank, class and the armour he has on.
static func issued(t: Dictionary, kit: String) -> Array:
	return items(Bodygroups.defaults_for(t, kit))


## What's his for good. Before anything was bought for him: all that had been
## picked for him by then.
static func owned(t: Dictionary) -> Array:
	return t.owned if t.has("owned") else items(tidy(Bodygroups.picked(t)))


## Older saves: backpack yes or no is "back" now.
static func tidy(body: Dictionary) -> Dictionary:
	if not body.has("pack"):
		return body
	var out := body.duplicate()
	out.erase("pack")
	if not out.has("back"):
		out.back = "pack" if body.pack else "none"
	return out


## From here on he only has what you buy him. Whoever hands you a man with a
## look of his own can call this once he has it on; the lockers do it the first
## time you change anything on him.
static func issue(t: Dictionary) -> void:
	if pays(t) and not t.has("owned"):
		t.owned = owned(t)
		t.body = tidy(Bodygroups.picked(t))
		t.erase("kit")


## What he'd still have to pay for in this look (a whole one: look_in).
static func missing(t: Dictionary, look: Dictionary) -> Array:
	if not pays(t):
		return []
	var kit := String(look.armour)
	var his := owned(t) + issued(t, kit)
	return items(look, kit).filter(func(id): return not id in his)


## The look without what isn't his: a part that came with a rank or a class he
## no longer has.
static func strip(t: Dictionary, look: Dictionary) -> Dictionary:
	if not t.has("owned"):
		return look
	var gone := missing(t, look)
	if gone.is_empty():
		return look
	var plain := Bodygroups.defaults_for(t, String(look.armour))
	for id in gone:
		look[key_of(id)] = plain[key_of(id)]
	return look


## The rank on his way up that brings this piece anyway ("" = none does).
static func comes_with(t: Dictionary, id: String, kit: String) -> String:
	var up := RankRules.ladder(t)
	for r in up.slice(up.find(String(t.get("rank", "private"))) + 1):
		var then := t.duplicate()
		then.rank = r
		if id in issued(then, kit):
			return r
	return ""


# ================================================================ dressing him

## What was picked for him, without what a rank or class he no longer has let
## him wear.
static func picks(t: Dictionary) -> Dictionary:
	var out := tidy(Bodygroups.picked(t)).duplicate()
	if t.has("owned"):
		for id in missing(t, Bodygroups.raw(t)):
			out.erase(key_of(id))
	return out


## How he'd look with these picks (nothing taken off that isn't his).
static func look_in(t: Dictionary, body: Dictionary) -> Dictionary:
	var then := t.duplicate()
	then.body = body
	return Bodygroups.fit_rules(then, Bodygroups.raw(then))


## These picks with one thing changed, and what has to change with it.
static func change(t: Dictionary, body: Dictionary, key: String, value) -> Dictionary:
	var look := look_in(t, body)
	var out := body.duplicate()
	if key == "armour" and String(value) == "":
		out.erase("armour")
	else:
		out[key] = value
	var on := item(key, value) != ""
	if on and key in ["binos", "range", "comms", "comms2", "visor", "pads"]:
		out.helmet = true       # these sit on the helmet
	match key:
		"comms", "comms2":
			if on:
				out.visor = true        # they hang off the sun visor (Casper)
				if look.range != "none":
					out.range = "none"
				var other := "comms2" if key == "comms" else "comms"
				if look.get(other, false):
					out[other] = false
		"visor":
			if on and look.range != "none":
				out.range = "none"      # the visor or the antenna, never both (Casper)
			for k in ["comms", "comms2"]:
				if not on and look.get(k, false):
					out[k] = false      # no visor, no comms
		"range":
			if on and look.visor:
				out.visor = false
				for k in ["comms", "comms2"]:
					if look.get(k, false):
						out[k] = false
		"pouch":
			var fits: Array = Bodygroups.parts(String(look.armour)).get("shoulder", [])
			if on and look.shoulder == "none" and fits.size() > 1:
				out.shoulder = fits[1]  # the ammo pouch hangs off the pauldron (Casper)
		"shoulder":
			if not on and look.pouch:
				out.pouch = false
		"hair", "face":
			if not Bodygroups.helmet_locked(t):
				out.helmet = false      # take it off so you can see the haircut
	return out


## Put these picks on him, if there's nothing in them to pay for. A part he
## has from his rank, class or armour isn't kept as a pick: it goes on
## following them.
static func wear(t: Dictionary, body: Dictionary) -> bool:
	var look := look_in(t, body)
	if not missing(t, look).is_empty():
		return false
	var plain := Bodygroups.defaults_for(t, String(look.armour))
	var his: Array = t.get("owned", [])
	var keep := {}
	for k in body:
		if not pays(t) or k in FREE_KEYS or not plain.has(k) or body[k] != plain[k] or item(k, body[k]) in his:
			keep[k] = body[k]
	t.body = keep
	t.erase("kit")
	Game.queue_save()
	return true


## Other armour is never something to pay for: what came with the last set and
## isn't his stays behind.
static func change_armour(t: Dictionary, kit: String) -> void:
	issue(t)
	var body := change(t, picks(t), "armour", kit)
	for id in missing(t, look_in(t, body)):
		body.erase(key_of(id))
	wear(t, body)


## Back to what his rank, class and armour give him. The haircut stays, and so
## does everything he owns: it's in his locker.
static func reset(t: Dictionary) -> void:
	issue(t)
	var keep := {}
	for k in ["hair", "face"]:
		if t.get("body", {}).has(k):
			keep[k] = t.body[k]
	t.body = keep
	t.erase("kit")
	Game.queue_save()


## Why these pieces can't be bought ("" = they can).
static func problem(list: Array) -> String:
	var have := int(Game.credits[Game.REPUBLIC])
	return "" if have >= total(list) else "You have %d" % have


## Buy what these picks lack, and put them on him.
static func buy(t: Dictionary, body: Dictionary) -> bool:
	issue(t)
	var need := missing(t, look_in(t, body))
	if need.is_empty() or t.has("fell") or problem(need) != "" or not Game.econ.spend(total(need), 0):
		return false
	t.owned.append_array(need)
	return wear(t, body)
