class_name GearShop
extends RefCounted
## Attachments cost credits (Casper, Dec 23): "I want it so the attachments on
## troopers, you have to buy them now, with credits, you have to buy them per
## trooper." And on the parts that come with a rank or a class: "Those should
## cost too."
##
## An attachment is a part of his kit that goes on or comes off: sun visor,
## antenna, pauldron, backpack... Armour, helmet, paint, hair and beard are not
## (FREE_KEYS). You buy one for one man, once: from then on he puts it on and
## takes it off as he likes, on any armour that takes it.
##
## A promotion, a new class or another set of armour brings no attachments:
## what his class and rank usually wear (Bodygroups.defaults_for) is a button
## in the lockers that tries it all on (rank_kit). Only a story clone's own
## look and a found skin's own parts are free (own). A man who joins you keeps
## what he arrives in. If he's killed, what's his is gone with him. The LEGO
## tracker's clones pay for nothing: they are your real figures, and wear what
## those wear (the same men RankRules leaves alone).
##
## On the man himself: locker = [items] that are his. He has none until
## something about him changes (a rank, a class, the lockers): up to then he
## stands there as he arrived, and issue() writes it down. From then on body =
## what he has on. Bodygroups.of() asks strip(), so nobody is ever seen in a
## piece he hasn't got. The buying is in the lockers (TrooperPanel, GearCard).

## Item -> credits. An item is a Bodygroups key, or for his back "back_<what>".
const PRICES := {
	"pads": 10, "kilt": 10, "pouch": 10,
	"plate": 15, "holster": 15, "clip": 15, "cross": 15,
	"visor": 20, "binos": 20, "range": 20, "antenna": 20, "straps": 20,
	"comms": 25, "comms2": 25, "back_pack": 25,
	"kama": 30, "shoulder": 30, "chest": 30, "back_arc": 30,
	"gear": 40, "poncho": 40, "back_radio": 40, "back_rocket": 50, "back_jet": 60, "back_cody": 60,
	"gun_dc15a": 80,
}
const OTHER := 20            # a part that isn't in the list yet
const NAMES := {"back_pack": "Backpack", "back_arc": "ARC backpack", "back_jet": "Jetpack", "back_cody": "Jump pack",
	"back_rocket": "RPS-6 launcher", "back_radio": "Radio backpack", "gun_dc15a": "DC-15A rifle"}
## A piece that comes with a rank. Casper (Dec 25): "Why can i buy a pauldron
## for any trooper below SGT, please fix". The ammo pouch hangs off the pauldron.
const BY_RANK := {"shoulder": "sergeant", "pouch": "sergeant"}
const FREE_KEYS := ["armour", "helmet", "marks", "hair", "face", "cloth"]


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
	if key == "gun":
		return "gun_%s" % value if PRICES.has("gun_%s" % value) else ""   # (the others come with his class)
	return "back_%s" % value if key == "back" else key


## The key an item belongs to.
static func key_of(id: String) -> String:
	return "back" if id.begins_with("back_") else ("gun" if id.begins_with("gun_") else id)


## The attachments in a look, or in what was picked for a man. With a kit: only
## those its model has (the rest don't show).
static func items(b: Dictionary, kit := "") -> Array:
	var have := Bodygroups.parts(kit) if kit != "" else {}
	var out := []
	for k in b:
		var id := item(k, b[k])
		if id == "" or (kit != "" and k != "gun" and (not have.has(k) or (have[k] is Array and not b[k] in have[k]))):
			continue
		out.append(id)
	return out


# ================================================================ whose it is

## Does he pay at all? Not in a LEGO campaign.
static func pays(t: Dictionary) -> bool:
	return RankRules.limited(t)


## The look his class and rank go by, without the attachments: only what a
## story clone is known by (Cast "body") and what a found skin is worn with
## stay on.
static func plain(t: Dictionary, look: Dictionary) -> Dictionary:
	var keep: Dictionary = Cast.info(String(t.get("cast", ""))).get("body", {})
	var kit := String(look.armour)
	var skin: Dictionary = Bodygroups.REGS.get(Bodygroups.reg_of(kit), {}).get("painted", {}).get(Bodygroups.base_kit(kit), {})
	for k in Bodygroups.DEFAULT:
		if not k in FREE_KEYS and not keep.has(k) and not skin.has(k):
			look[k] = Bodygroups.DEFAULT[k]
	return look


## The rank he still has to get for this piece ("" = nothing to wait for). What a
## story clone or a found skin is known by is his at any rank, and the LEGO
## tracker's clones wear what your figures wear. One he had before he lost the
## rank, or from before this rule, waits in his locker.
static func rank_for(t: Dictionary, id: String) -> String:
	var need := String(BY_RANK.get(id, ""))
	if need == "" or not pays(t) or Ranks.order(String(t.get("rank", "private"))) <= Ranks.order(need):
		return ""
	return "" if id in own(t, Bodygroups.kit_of(t)) else need


## The pieces nobody pays for: his own, if he's a story clone, or his skin's.
static func own(t: Dictionary, kit: String) -> Array:
	return items(plain(t, Bodygroups.defaults_for(t, kit)), kit)


## What's his for good: all he arrived in, and what you bought him.
static func owned(t: Dictionary) -> Array:
	if not t.has("locker"):
		t = t.duplicate()
		issue(t)
	return t.get("locker", [])


## Older saves: backpack yes or no is "back" now.
static func tidy(body: Dictionary) -> Dictionary:
	if not body.has("pack"):
		return body
	var out := body.duplicate()
	out.erase("pack")
	if not out.has("back"):
		out.back = "pack" if body.pack else "none"
	return out


## From here on he only has what you buy him, and what he stands in now. Has
## to be called before his rank or his class changes; whoever hands you a man
## with a look of his own can call it once he has it on.
static func issue(t: Dictionary) -> void:
	if t.has("locker") or not pays(t):
		return
	var kit := Bodygroups.kit_of(t)
	var usual := Bodygroups.defaults_for(t, kit)
	var look := _stands_in(t, usual)
	var his := []
	for id in t.get("owned", items(tidy(Bodygroups.picked(t)))) + items(usual, kit) + items(look, kit):
		if not id in his:
			his.append(id)
	var body := tidy(Bodygroups.picked(t)).duplicate()
	var bare := plain(t, usual)
	var fits := Bodygroups.parts(kit)
	for k in Bodygroups.DEFAULT:
		if not k in FREE_KEYS and fits.has(k):
			if look[k] == bare[k]:
				body.erase(k)
			else:
				body[k] = look[k]
	t.locker = his
	t.body = body
	t.erase("owned")
	t.erase("kit")


## What he had on before he had a locker: his class's and rank's parts with
## your picks on top. (Saves of v0.122 to v0.130 have t.owned, what was bought
## for him beside those.)
static func _stands_in(t: Dictionary, usual: Dictionary) -> Dictionary:
	var kit := String(usual.armour)
	var look := Bodygroups.raw(t)
	if t.has("owned"):
		var his: Array = t.owned + items(usual, kit)
		for id in items(look, kit):
			if not id in his:
				look[key_of(id)] = usual[key_of(id)]
	return Bodygroups.fit_rules(t, look)


## The same for everybody you have.
static func issue_all() -> void:
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				for t in sq.troopers:
					issue(t)


## The man to look at: a save of v0.122 to v0.130 is read as issue() would
## write it.
static func settled(t: Dictionary) -> Dictionary:
	if t.has("locker") or not t.has("owned"):
		return t
	var now := t.duplicate()
	issue(now)
	return now


## What he'd still have to pay for in this look (a whole one: look_in).
static func missing(t: Dictionary, look: Dictionary) -> Array:
	if not pays(t):
		return []
	var kit := String(look.armour)
	var his := owned(t) + own(t, kit)
	return items(look, kit).filter(func(id): return not id in his)


## The look without what isn't his.
static func strip(t: Dictionary, look: Dictionary) -> Dictionary:
	if look.get("shoulder", "none") != "none" and rank_for(t, "shoulder") != "":
		look.shoulder = "none"
		look.pouch = false
	if not t.has("locker"):
		return look
	for id in missing(t, look):
		look[key_of(id)] = Bodygroups.DEFAULT[key_of(id)] if key_of(id) != "gun" else Guns.standard(t)
	return look


# ================================================================ dressing him

## What he has on and what else was picked for him, as long as it's his.
static func picks(t: Dictionary) -> Dictionary:
	var body := tidy(Bodygroups.picked(t))
	if not t.has("locker"):
		return body.duplicate()
	var his := owned(t) + own(t, Bodygroups.kit_of(t))
	var out := {}
	for k in body:
		var id := item(k, body[k])
		if (id == "" or id in his) and rank_for(t, id) == "":
			out[k] = body[k]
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
	if rank_for(t, item(key, value)) != "":
		return out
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
		"poncho":
			if on:                      # it goes over his plain armour, under the radio backpack
				for k in Bodygroups.UNDER_PONCHO:
					if str(look.get(k)) != str(Bodygroups.DEFAULT[k]):
						out[k] = Bodygroups.DEFAULT[k]
				if not look.back in Bodygroups.OVER_PONCHO:
					out.back = "none"
		"hair", "face":
			if not Bodygroups.helmet_locked(t):
				out.helmet = false      # take it off so you can see the haircut
	if on and look.get("poncho", false) and not Bodygroups.poncho_locked(t) and (key in Bodygroups.UNDER_PONCHO or (key == "back" and not value in Bodygroups.OVER_PONCHO)):
		out.poncho = false              # nothing of that fits under it
	return out


## Put these picks on him, if there's nothing in them to pay for.
static func wear(t: Dictionary, body: Dictionary) -> bool:
	var look := look_in(t, body)
	if not missing(t, look).is_empty():
		return false
	var bare := plain(t, Bodygroups.defaults_for(t, String(look.armour)))
	var keep := {}
	for k in body:
		if not pays(t) or k in FREE_KEYS or not bare.has(k) or body[k] != bare[k]:
			keep[k] = body[k]
	t.body = keep
	t.erase("kit")
	Game.queue_save()
	return true


## Other armour is never something to pay for: it comes without attachments,
## and he puts on what he has.
static func change_armour(t: Dictionary, kit: String) -> void:
	issue(t)
	wear(t, change(t, picks(t), "armour", kit))


## What his class and rank usually wear: his armour and paint go back to that,
## and so do the parts he has. Gives the rest back, to try on. The haircut
## stays, and so does everything in his locker.
static func rank_kit(t: Dictionary) -> Dictionary:
	issue(t)
	var body := {}
	for k in ["hair", "face", "gun"]:
		if t.get("body", {}).has(k):
			body[k] = t.body[k]
	t.body = body
	t.erase("kit")
	Game.queue_save()
	if not pays(t):
		return {}
	var kit := Bodygroups.kit_of(t)
	var usual := Bodygroups.defaults_for(t, kit)
	var bare := plain(t, usual.duplicate())
	var lacks := {}
	for k in usual:
		if k in FREE_KEYS or usual[k] == bare[k]:
			continue
		if item(k, usual[k]) in t.locker:
			t.body[k] = usual[k]
		else:
			lacks[k] = usual[k]
	return lacks


## Why these pieces can't be bought ("" = they can).
static func problem(list: Array) -> String:
	var have := int(Game.credits[Game.REPUBLIC])
	return "" if have >= total(list) else "You have %d" % have


## Buy what these picks lack, and put them on him.
static func buy(t: Dictionary, body: Dictionary) -> bool:
	issue(t)
	var need := missing(t, look_in(t, body))
	if need.any(func(id): return rank_for(t, id) != ""):
		return false
	if need.is_empty() or t.has("fell") or problem(need) != "" or not Game.econ.spend(total(need), 0):
		return false
	t.locker.append_array(need)
	return wear(t, body)
