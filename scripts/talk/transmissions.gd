class_name Transmissions
extends RefCounted
## What your team says over the radio, XCOM 2 style.
## Game.radio(kind, info) picks a speaker and one of their lines here, so
## the same event sounds a bit different each time. {ship}, {planet},
## {staging}, {target}, {eta}, {role}, {left}, {general}, {rep}, {hull}, {n}
## are filled in from info.
##
## Speakers: the first one alive in the list talks. If they've all fallen,
## plain fleet comms reads the message out instead.

const SPEAKERS := {
	"arrived": ["minks", "tessek", "rook"],
	"captured": ["minks", "rook", "tessek"],
	"captured_core": ["minks", "rook", "tessek"],
	"lost": ["minks", "rook", "tessek"],
	"freed": ["minks", "pike", "tessek"],
	"hostile": ["minks", "rook", "tessek"],
	"massing": ["rook", "tessek", "minks"],
	"launch": ["rook", "tessek", "minks"],
	"counter": ["rook", "minks", "tessek"],
	"ambush": ["rook", "minks", "tessek"],
	"general": ["rook", "minks", "tessek"],
	"battle": ["hunker", "minks", "rook"],
	"joined": ["hunker", "minks", "rook"],
	"space_won": ["hunker", "minks", "rook"],
	"space_held": ["hunker", "minks", "rook"],
	"space_lost": ["hunker", "minks", "rook"],
	"ship_rep": ["hunker", "minks"],
	"new_ship": ["hunker", "minks"],
	"scouted": ["tessek", "rook", "minks"],
	"spotted": ["tessek", "rook", "minks"],
	"runaway": ["rook", "tessek", "minks"],   # a commander who got away turns up again (operation.gd)
	"wait": ["minks", "tessek", "rook"],
	"delivered": ["vale", "chime", "minks"],
	"built": ["torque", "minks", "vale"],
	"room_ready": ["torque", "minks"],        # a room of the ship is finished, and none of those who built it can say so (Works)
	"fighters": ["hunker", "minks"],
	"healed": ["pike", "minks"],
	"broke": ["torque", "minks", "vale"],
	"intel_bought": ["vale", "tessek", "minks"],
	"welcome": ["minks", "rook", "tessek"],
	# space battles
	"loose_found": ["tessek", "rook", "minks"],
	"flagship_down": ["hunker", "rook", "minks"],
	"orbit_held": ["hunker", "minks", "rook"],
	"shield_down": ["hunker", "rook", "minks"],
	# squadrons and admirals
	"ship_award": ["hunker", "minks", "rook"],
	"admiral_down": ["rook", "hunker", "minks"],
	"admiral_taken": ["rook", "minks", "hunker"],
	"admiral_fled": ["rook", "hunker", "minks"],
	"wing_rank": ["hunker", "minks"],
	"wing_callsign": ["hunker", "minks"],
	"ship_repaired": ["hunker", "minks"],
	"research_done": ["vale", "minks"],
	"schematic_found": ["vale", "tessek"],
	"prisoner_intel": ["rook", "tessek", "minks"],
	"prisoner_ransom": ["rook", "minks"],
	# orbital defences
	"orbital_ready": ["torque", "hunker", "minks"],
	"orbital_lost": ["hunker", "rook", "minks"],
	# Hunker's calls, orbital support, relief fleets
	"hunker_call": ["hunker", "minks"],
	"hunker_auto": ["hunker", "minks"],
	"relief": ["rook", "hunker", "minks"],
	"relief_lost": ["minks", "rook", "hunker"],
	"shield_cut": ["hunker", "minks"],
	# boarding crippled ships
	"prize_adrift": ["hunker", "minks"],
	"prize_first": ["hunker", "minks"],
	"prize_taken": ["hunker", "rook", "minks"],
	"prize_failed": ["rook", "hunker", "minks"],
	"prize_lost": ["hunker", "minks"],
	"prize_stripped": ["hunker", "minks"],
	# Hunker's Emberwake
	"ember_blink": ["hunker"],
	"ember_down": ["hunker"],
	"ember_lost": ["hunker"],
	"ember_mended": ["hunker"],
	# Kamino reinforcements (kamino.gd)
	"kamino_offer": ["chime", "minks"],
	"kamino_online": ["chime", "vale", "minks"],
	"kamino_ready": ["chime", "minks"],
	"kamino_aboard": ["minks", "hunker"],
	"officer_post": ["minks", "rook"],   # enough soldiers for another officer (officers.gd)
	# regiment kits: a promotion changed his armour ("kit_self" = the story clone himself)
	"kit": ["rook", "minks"],
	"regimented": ["minks", "rook", "hunker"],   # new men who have their names (RankRules.welcome)
	"kit_self": ["minks"],
	"class_open": ["vale", "minks"],   # a class unlocked at the research table (handbooks.gd)
	"class_back": ["minks", "rook"],   # one you remembered yourself (memories.gd)
	"class_more": ["vale", "minks"],   # a second book, or memory, of a class you had
	"class_more_back": ["pike", "minks"],
	"book_left": ["minks", "rook"],
	"trained": ["minks", "rook"],   # a man has learned his class, told by whoever taught him (training.gd)
	"found": ["minks", "chime"],        # men from an escape pod are home (pods.gd)
	"team_ready": ["looker", "minks"],   # the second team can go on missions (prologue.gd)
	"uro_ready": ["uro", "minks"],   # and so can the captain (beside.gd)
	"reg_open": ["chime", "minks"],     # the regiments' commanders (contacts.gd): Chime puts them on
	"reg_command": ["chime", "minks"],
	"reg_board": ["chime", "minks"],
	"reg_trap": ["chime", "minks"],
	"reg_transfer": ["chime", "minks"],
	"reg_trouble": ["chime", "minks"],
	"reg_joint": ["chime", "minks"],
	"reg_silent": ["chime", "minks"],
	"reg_still": ["chime", "minks"],
	"armour_open": ["rook", "minks"],   # a regiment's armour is in the lockers (regiments.gd)
}

## Lines by kind, then by speaker ("*" = anyone).
const LINES := {
	"arrived": {
		"minks": [
			"Sir, we've arrived at {planet}.",
			"Sir, {ship} has made it to {planet}.",
			"{ship} is in orbit over {planet}, sir. All quiet.",
			"Sir, {ship} just dropped out of hyperspace at {planet}. Everyone's in one piece.",
			"We're at {planet}, sir. The men are stretching their legs.",
			"Sir, {ship} reports in from {planet}. Standing by for orders.",
			"{planet}, sir. {ship} has arrived safe and sound.",
			"Sir, {ship} has made orbit at {planet}. Smooth jump.",
		],
		"*": [
			"{ship} has arrived at {planet}, sir.",
			"We're in orbit over {planet}.",
		],
	},
	"captured": {
		"minks": [
			"{planet} is ours, sir. Good work. The company did you proud.",
			"Sir, {planet} is under our command now. I'll get the locals settled.",
			"That's {planet} secured, sir. Another world back for the Republic.",
		],
		"*": ["{planet} is ours, sir."],
	},
	"captured_core": {
		"minks": [
			"Sir... we've taken {planet}. That's their {role} gone. {left} core worlds left, and the droids will feel this one.",
			"{planet} has fallen to us, sir. Without their {role} the Separatists are bleeding. {left} to go.",
		],
		"rook": ["{planet}'s ours. That's their {role} gone. {left} left. Let's finish it."],
		"*": ["{planet} is ours. {left} Separatist core worlds left."],
	},
	"lost": {
		"minks": [
			"Sir... we've lost {planet}. I'm sorry. We'll get it back.",
			"{planet} has fallen, sir. The droids have it. Let's regroup.",
		],
		"*": ["We've lost {planet}."],
	},
	"freed": {
		"minks": ["We got them back, sir. {n} of our men freed on {planet}. Thank you.", "Sir, {n} captured brothers are free on {planet}. Good to have them home."],
		"pike": ["{n} of ours freed on {planet}. I'll look them over, sir."],
		"*": ["{n} captured troopers freed on {planet}."],
	},
	"hostile": {
		"minks": [
			"Sir, {ship} is holding at the edge of {planet}. Hostile space. Pass through, scout or siege?",
			"{ship} has stopped short of {planet}, sir. Droids everywhere. What are your orders?",
			"Sir, we're at the edge of {planet}. Waiting on your call.",
		],
		"rook": ["{ship}'s at the edge of {planet}. Clankers all over it. Say the word and we hit them."],
		"*": ["{ship} is holding at the edge of {planet}. Awaiting orders."],
	},
	"massing": {
		"rook": [
			"Droids are massing at {staging}. My gut says they hit {target} next.",
			"Clankers piling up at {staging}, sir. {target} looks like the target. Be ready.",
			"Movement at {staging}. They're eyeing {target}. Let's not give it to them.",
		],
		"*": ["Droids are massing at {staging}. They look to be eyeing {target}."],
	},
	"launch": {
		"rook": [
			"Their fleet's moving. {staging} to {target}, ETA {eta}.",
			"Here they come. Separatist fleet out of {staging}, heading for {target}. {eta}.",
		],
		"*": ["Separatist fleet launched from {staging} towards {target}. ETA {eta}."],
	},
	"counter": {
		"rook": ["Droids from {staging} are coming for {planet}. We hold it.", "Counter-attack on {planet} out of {staging}. Dig in."],
		"*": ["Droids from {staging} are counter-attacking {planet}!"],
	},
	"ambush": {
		"rook": ["Holdouts on {planet}! Clankers in the rubble. Keep your heads down.", "Ambush on {planet}. Should've known they'd leave a few behind."],
		"*": ["Droid holdouts ambush our troops on {planet}!"],
	},
	"general": {
		"rook": ["{general} is down. Good riddance.", "That's {general} finished. One less clanker in charge."],
		"*": ["{general} has fallen!"],
	},
	"battle": {
		"hunker": [
			"Contact over {planet}! Droid ships, lots of 'em. {ship}'s guns are hot!",
			"Here we go! Space battle at {planet}, Commander. Try not to scratch the paint.",
			"Bandits over {planet}! Wish I was in a cockpit right now.",
		],
		"*": ["Space battle over {planet}!"],
	},
	"joined": {
		"hunker": ["{ship} just jumped into the fight over {planet}! Love an entrance.", "{ship}'s in the furball over {planet}, sir!"],
		"*": ["{ship} jumped into the battle over {planet}."],
	},
	"space_won": {
		"hunker": ["Skies over {planet} are ours! Time to send the boys down.", "Woo! {planet}'s orbit is clear. Load up the gunships!"],
		"*": ["Space over {planet} is ours. Land the troops."],
	},
	"space_held": {
		"hunker": ["We held {planet}! Not a scratch. Well, a few scratches.", "Droids are running from {planet}. That's how you do it."],
		"*": ["We held the skies over {planet}."],
	},
	"space_lost": {
		"hunker": ["We lost the fight over {planet}... sorry, sir. They had the numbers.", "{planet}'s skies are theirs. We'll be back with more guns."],
		"*": ["We lost the space battle over {planet}."],
	},
	"ship_rep": {
		"hunker": ["Word's out: {ship} is {rep} now. I'd frame that.", "{ship} is {rep} across the sector, sir! Pirates are gonna think twice."],
		"*": ["{ship} is now {rep}."],
	},
	"new_ship": {
		"hunker": ["Oh, she's a beauty! {ship}, fresh off the slipway at {planet}.", "New {hull} at {planet}: {ship}. Can I fly her? Please?"],
		"*": ["{ship} has left the slipway at {planet}."],
	},
	"scouted": {
		"tessek": ["Scouting of {planet}'s done, sir. I've marked their weak spots.", "Got everything we need on {planet}. Their weak spots are logged."],
		"*": ["Scouting of {planet} complete."],
	},
	"spotted": {
		"tessek": ["They spotted {ship} over {planet}! Pulling back!", "We've been made at {planet}, sir. {ship} is exposed!"],
		"*": ["{ship} was spotted scouting {planet}!"],
	},
	"runaway": {
		"rook": ["Sir, remember {name}? He got away from us on {from}. He's running the droid base on {planet} now.", "We've found {name}, sir. He's dug in on {planet}. This time we take the docks first."],
		"tessek": ["{name}'s signal just came up on {planet}, sir. The one who ran from {from}."],
		"minks": ["{name}'s back, sir. He has the droid base on {planet}. Half the company has a bone to pick with him."],
		"*": ["{name}, who got away on {from}, has taken over the droid base on {planet}."],
	},
	"wait": {
		"minks": [
			"Roger, Commander. {ship} will wait for further instructions.",
			"Understood, sir. {ship} is holding position at the edge of {planet}.",
			"Copy that. {ship} will sit tight out here until you say otherwise.",
			"Roger. We'll keep our heads down at {planet}, sir. Call when you need us.",
		],
		"*": ["Roger, Commander. {ship} will wait for further instructions."],
	},
	"delivered": {
		"vale": ["Sir, {name} has arrived at the {planet} dock. Logged and assigned to {ship}.", "New arrival at {planet}, sir: {name}. Paperwork's done. All of it."],
		"chime": ["New face at the {planet} dock, sir: {name}. Lucky him, he gets to go out there.", "{name} just landed at {planet}. Bet he doesn't get stuck on a console."],
		"*": ["{name} has arrived at the {planet} dock."],
	},
	"built": {
		"torque": ["The {building} on {planet} is up. Built it right, too.", "{building}'s finished on {planet}, sir. Not a bolt out of place."],
		"minks": ["Sir, the new {building} on {planet} is up and running."],
		"*": ["{building} built on {planet}."],
	},
	"room_ready": {
		"torque": ["That's the {room} done, sir. I've been round every bolt twice.", "The {room}'s finished, sir. Nothing's fallen off it yet."],
		"minks": ["The {room} is ready, sir. Good work from {men}."],
		"*": ["The {room}'s done, sir. Come and have a look.", "That was the last of it, sir. The {room}'s ready."],
	},
	"fighters": {
		"hunker": ["Fresh ARC-170s just rolled out at {planet}! Ooh, that new-ship smell.", "Another squadron of ARC-170s at {planet}, sir. Can I take one for a spin?"],
		"*": ["A new ARC-170 squadron rolled out at {planet}."],
	},
	"healed": {
		"pike": ["{name}'s back on his feet, sir. Patched up and grumbling about it.", "Discharged {name}. Good as new. Well, nearly."],
		"*": ["{name} is back on his feet."],
	},
	"broke": {
		"torque": ["The {building} on {planet} just gave up, sir. No supplies, no upkeep. Told you.", "{building} on {planet} is dead in the water. Get me supplies and I'll fix it."],
		"*": ["The {building} on {planet} broke down."],
	},
	"loose_found": {
		"tessek": [
			"Sir, {planet}'s defences are thin. {why} Now's the time to hit it.",
			"Got eyes on {planet}, sir. Barely a fleet up there. {why}",
			"{planet} is soft, sir. {why} I'd move before they dig in.",
		],
		"rook": ["{planet} is wide open. {why} Let's take it before they wake up."],
		"*": ["Intel: {planet} is loosely defended. {why}"],
	},
	"flagship_down": {
		"hunker": [
			"Their flagship's going down over {planet}! Look at 'em scatter, sir!",
			"Bridge hit on their flagship! The clankers are running, sir!",
			"Ha! Flagship's finished. Droids don't know what to do without a brain, sir.",
		],
		"rook": ["Their flagship's done. The rest are running. Good."],
		"*": ["Their flagship is down over {planet}. The enemy fleet is breaking."],
	},
	"orbit_held": {
		"hunker": [
			"We own the sky over {planet}, sir! Orbit's ours.",
			"Orbit's locked down over {planet}. Nothing's getting past us now, sir.",
		],
		"minks": ["Sir, we hold orbit over {planet}. Ready to send the gunships down when you are."],
		"*": ["We hold orbit over {planet}."],
	},
	"shield_down": {
		"hunker": [
			"Planetary shield's down over {planet}! The door's open, sir!",
			"There goes their shield generator. Big bang, sir. {planet}'s open for a landing.",
		],
		"rook": ["Shield's down on {planet}. Get the gunships ready."],
		"*": ["The planetary shield over {planet} is down."],
	},
	"ship_award": {
		"hunker": [
			"Ship of the battle over {planet}: {ship}! Told you she had it in her, sir.",
			"{ship} did the heavy lifting over {planet}, sir. I'm painting a kill mark on her myself.",
			"The crews voted, sir. {ship} takes ship of the battle. Drinks are on her captain.",
		],
		"minks": ["{ship} carried the day over {planet}, sir. I've put her crew in for a commendation."],
		"*": ["Ship of the battle over {planet}: {ship}."],
	},
	"admiral_down": {
		"rook": [
			"{admiral} went down with the flagship over {planet}. One less of them. Good.",
			"Confirmed: {admiral} is gone. No pod, no signal. That's how it should be.",
		],
		"hunker": ["{admiral}'s flagship just came apart over {planet}, sir! Nobody walks away from that. Well. Maybe me."],
		"*": ["{admiral} went down with the flagship over {planet}."],
	},
	"admiral_taken": {
		"rook": [
			"We pulled {admiral} off the wreck over {planet}. Alive. Intelligence can have what's left when I'm done asking questions.",
			"{admiral} is in our brig, sir. Didn't even make it to a pod.",
		],
		"minks": ["Sir, {admiral} was taken alive from the flagship over {planet}. That's a real prize."],
		"*": ["{admiral} was captured over {planet}."],
	},
	"admiral_fled": {
		"rook": [
			"{admiral} got out of {planet}. Ran while the droids covered it. We'll meet again.",
			"{admiral} slipped away from {planet}, sir. I don't forget names.",
		],
		"hunker": ["{admiral} jumped out of {planet} before we could pin the flagship, sir. Slippery one."],
		"*": ["{admiral} escaped from {planet}."],
	},
	"wing_rank": {
		"hunker": [
			"{squadron} just made {rank}, sir! Best pilots on {ship}. After me, obviously.",
			"Mark it down: {squadron} is {rank} now. I taught them everything they ignore.",
		],
		"minks": ["{squadron}, flying from {ship}, has earned the rank of {rank}, sir. Good pilots, all of them."],
		"*": ["{squadron} has earned the rank of {rank}."],
	},
	"wing_callsign": {
		"hunker": [
			"It's official, sir: {squadron} are aces, and the whole fleet's calling them the {callsign}. I didn't pick it. I wanted 'Hunker's Heroes'.",
			"{squadron} just made Ace! They've got a callsign now: {callsign}. Paint's still wet on the helmets.",
		],
		"minks": ["{squadron} have made Ace, sir. The fleet has started calling them the {callsign}. They've earned it."],
		"*": ["{squadron} have earned the callsign {callsign}."],
	},
	"ship_repaired": {
		"hunker": [
			"{ship} is out of the yard at {planet}, sir. Hull's whole again. They even buffed out the scorch marks. I liked the scorch marks.",
			"Good news from {planet}: {ship} is fixed up and ready to fly. Try to bring this one back in one piece, eh?",
		],
		"minks": ["{ship} has finished repairs at {planet}, sir. She's ready when you are."],
		"*": ["{ship} has finished repairs at {planet}."],
	},
	"research_done": {
		"vale": [
			"Sir, Private Vale. {project} is complete and filed. {what}",
			"Research report, sir: {project}, finished on schedule. {what} The paperwork is on your desk.",
		],
		"minks": ["Vale's team has finished {project}, sir. {what}"],
		"*": ["Research complete: {project}. {what}"],
	},
	"schematic_found": {
		"vale": ["Sir, salvage from {planet}: my team recovered plans for {module}. Any ship of ours can fit it now. Strictly speaking it's Separatist property. I've filed that under 'spoils'."],
		"tessek": ["Spotted something in the wreckage over {planet}, sir: plans for {module}. Vale's already got them on his desk."],
		"*": ["Salvage teams recovered plans over {planet}: {module}."],
	},
	"prisoner_intel": {
		"rook": [
			"Intelligence is done with {admiral}. We got what we needed: {worlds}.",
			"{admiral} talked. They all do. New intel: {worlds}.",
		],
		"tessek": ["Report's in from Intelligence, sir. {admiral} gave us {worlds}."],
		"*": ["Republic Intelligence questioned {admiral}. Intel: {worlds}."],
	},
	"orbital_ready": {
		"torque": [
			"Orbital crews reporting from {planet}, sir: {what}, assembled, tested and switched on. Anything that drops out of hyperspace there gets a warm welcome.",
			"{planet}'s new {what}: in service. Bolted it down myself. Well, supervised.",
		],
		"hunker": ["New toys in orbit at {planet}, sir: {what}, all lit up. Nobody's sneaking past that."],
		"minks": ["Sir, {planet} reports its new {what} in service."],
		"*": ["In service over {planet}: {what}."],
	},
	"orbital_lost": {
		"hunker": [
			"We lost hardware over {planet}, sir: {what}. Gave a good account of itself first.",
			"Bad news from {planet}: {what}, gone. We'll need to put new ones up.",
		],
		"rook": ["The clankers shot down our {what} over {planet}. Rebuild it. They'll be back."],
		"minks": ["Sir, the attack on {planet} cost us orbital defences: {what}."],
		"*": ["Orbital defences lost over {planet}: {what}."],
	},
	"hunker_call": {
		"hunker": [
			"Commander, I need a call from you over {planet}: {title}. The Hunker button's lit. Ten minutes, then I pick, and you know how I pick.",
			"Decision for you over {planet}, sir: {title}. Clock's running. Hit the Hunker button.",
			"Sir, {planet}. Something's come up: {title}. I'd rather you chose than me.",
		],
		"minks": ["Sir, the fleet over {planet} needs your decision: {title}. Ten minutes."],
		"*": ["The fleet over {planet} needs a decision: {title}."],
	},
	"ember_blink": {
		"hunker": ["There! Port side's out! That's the fault, sir! Hit her now, before they come back!",
			"She blinked! Port shields down! Everything you've got, sir, right now!"],
		"*": ["Emberwake: port shields down."],
	},
	"ember_down": {
		"hunker": ["She's dead in space! Cease fire! All of you, cease fire, that's my ship!",
			"That's it, sir, she's adrift! Everybody stop shooting! I have to fix all of that!"],
		"*": ["The Emberwake is disabled over {planet}. Cease fire."],
	},
	"ember_lost": {
		"hunker": ["We left her on her own, sir, and the droids got her going again. She's still at Kuat. She'll still be there tomorrow. The queue's four days long."],
		"*": ["The Emberwake is under way again, at Kuat."],
	},
	"ember_mended": {
		"hunker": ["They hold, sir. Port side, starboard side, all of it. I had Vale throw a wrench at them. Come up and see me when you've got a minute."],
		"*": ["{ship}: shields repaired."],
	},
	"hunker_auto": {
		"hunker": [
			"Couldn't raise you, sir, so I made the call over {planet}. {pick} Safe and boring. You'd have done better.",
			"No word from you over {planet}, so I went with the safe one. {pick}",
		],
		"minks": ["Sir, the fleet over {planet} couldn't reach you and took the safe option. {pick}"],
		"*": ["No answer from command over {planet}. The fleet took the safe option. {pick}"],
	},
	"relief": {
		"rook": [
			"Clanker relief fleet inbound to {planet} from {staging}, sir. {eta} out. They want their rock back while our boys are still on it.",
			"They're sending ships to {planet} from {staging}. ETA {eta}. Finish it on the ground or get the fleet ready.",
		],
		"hunker": ["Company's coming to {planet}, sir, from {staging}. {eta}. I'll put the kettle on and warm up the turbolasers."],
		"minks": ["Sir, a Separatist relief fleet has left {staging} for {planet}. ETA {eta}. Our men are still on the surface."],
		"*": ["A Separatist relief fleet has left {staging} for {planet}. ETA {eta}."],
	},
	"relief_lost": {
		"minks": [
			"Sir, we lost the orbit over {planet}. I pulled the landing force out under fire. {n} wounded. They held the pads until the last LAAT was up.",
			"We're off {planet}, sir. The fleet couldn't hold the sky and I wasn't leaving men down there. {n} wounded on the way out.",
		],
		"rook": ["We lost the sky over {planet}. Landing force is out. {n} wounded. We go back for that rock."],
		"hunker": ["Lost the orbit over {planet}, sir. Got the lads off the ground, {n} of them hurt. I'm sorry. That one's on the fleet."],
		"*": ["The orbit over {planet} is lost. The landing force was pulled out under fire: {n} wounded."],
	},
	"shield_cut": {
		"hunker": [
			"That's their planetary shield over {planet} cut open, sir. Tell the lads downstairs the fleet can reach them now.",
			"Shield's down over {planet}. Took a while. The guns are pointing at the dirt whenever you want them.",
		],
		"minks": ["Sir, the fleet has cut through the planetary shield over {planet}. We have fire support for the landing."],
		"*": ["The planetary shield over {planet} is down. Fire support is available."],
	},
	"prize_first": {
		"hunker": ["The {ship} is dead in space over {planet}, sir, droids still aboard. First prize of the war, so we do this one properly: pick a team and I'll fly them in."],
		"minks": ["Sir, the {ship} is adrift over {planet} with her droids still aboard. A boarding party is ready when you are."],
		"*": ["The {ship} is adrift over {planet}. She has to be boarded."],
	},
	"prize_adrift": {
		"hunker": [
			"The {ship} is dead in space over {planet}, sir, droids still aboard. Four hours before they get her moving. The Prizes button's lit: board her, or I strip her.",
			"Left one in one piece for you over {planet}: the {ship}. Somebody's still on her bridge. Send the lads across before they find a pod.",
			"Prize for the taking over {planet}, sir: the {ship}. Say the word and there's a shuttle in her hangar.",
		],
		"minks": ["Sir, the {ship} is adrift over {planet} with her crew still aboard. She can be boarded for the next four hours."],
		"*": ["The {ship} is adrift over {planet}. She can be boarded for the next four hours."],
	},
	"kamino_offer": {
		"chime": ["Sir! I've scrounged enough salvage for that long-range array. Come and find me in the hub when you've a minute.",
			"Sir, about the long-range array: I've got nearly everything. Come and see me in the hub."],
		"minks": ["Chime's been hoarding salvage, sir. Says he can build that long-range array now. Worth a word."],
		"*": ["Pte. Chime can build the long-range array now."],
	},
	"kamino_online": {
		"chime": ["The long-range array is up, sir! Kamino's listening. Clone orders are on the new Kamino page in my office.",
			"Array's online, sir. I can hear Kamino. Well, I can hear Kamino's hold music. Orders are in my office."],
		"vale": ["The long-range array passed every test, sir. I checked them. Chime's Kamino page is open."],
		"*": ["The long-range array is online. Clones can be ordered from Kamino."],
	},
	"kamino_ready": {
		"chime": ["{Men} {are} waiting for us on Kamino, sir. Send any ship to pick {them} up.",
			"Kamino says {men} {are} kitted out and waiting, sir. Any ship will do for the lift."],
		"minks": ["{Men} {are} ready on Kamino, sir. Send a ship for {them}."],
		"*": ["{Men} {are} ready on Kamino. Send a ship to pick {them} up."],
	},
	"kamino_aboard": {
		"minks": ["{Men} from Kamino {are} aboard the {ship}, sir. Plain white, and not a name yet. That has to be earned.",
			"The {ship} has {men} from Kamino aboard, sir. Not a scratch on {them}. Not a drop of paint either."],
		"hunker": ["{Men} aboard the {ship}, sir! Shiny as a spoon, and asking if the food's always like this. I haven't told {them}."],
		"*": ["The {ship} picked up {men} at Kamino."],
	},
	"officer_post": {
		"minks": ["{n} men under you now, sir. High Command says that's too many without another officer. Three names are at the Squad management terminal.",
			"High Command has an officer for us, sir. Three to pick from, at the Squad management terminal in the hangar."],
		"rook": ["We're {n} strong. We get another officer. Three names at the Squad management terminal, sir. Pick one who listens."],
		"*": ["{n} soldiers: High Command has an officer for you. Pick one at the Squad management terminal."],
	},
	"prize_taken": {
		"hunker": [
			"She's ours, sir! The {ship}, over {planet}. {squad} walked her deck end to end. Prize crew's towing her home and the Admiralty's already asking the price.",
			"{squad} took the {ship} over {planet}. I have always wanted to say this, sir: we have a prize.",
		],
		"rook": ["{squad} took the {ship} over {planet}. Deck by deck. That's how it's done."],
		"minks": ["Sir, {squad} have taken the {ship} over {planet}. She's under tow for the Republic."],
		"*": ["{squad} boarded and took the {ship} over {planet}."],
	},
	"prize_failed": {
		"rook": [
			"The boarding of the {ship} over {planet} went wrong, sir. {squad} are back on the shuttle. She's still theirs.",
			"We didn't take the {ship}. {squad} got chewed up in her corridors. She's still drifting. We can go again.",
		],
		"hunker": ["No joy on the {ship} over {planet}, sir. {squad} are off her. She's still drifting if you want another go."],
		"minks": ["Sir, the boarding of the {ship} over {planet} failed. {squad} have been recovered."],
		"*": ["The boarding of the {ship} over {planet} failed."],
	},
	"prize_lost": {
		"hunker": [
			"We've lost the {ship} over {planet}, sir. The clankers have her back. Whoever was aboard went with her.",
			"The {ship} is gone from {planet}. Nobody left watching her. That one stings.",
		],
		"minks": ["Sir, the {ship} adrift over {planet} is back in Separatist hands."],
		"*": ["The {ship} adrift over {planet} is back in Separatist hands."],
	},
	"prize_stripped": {
		"hunker": [
			"Time was up on the {ship} over {planet}, sir, so the salvage crews stripped her. {credits} credits. Her bridge was empty when they cut in.",
			"Stripped the {ship} over {planet}: {credits} credits. Safe and boring. Whoever was aboard is long gone.",
		],
		"minks": ["Sir, salvage crews have stripped the {ship} over {planet}: {credits} credits."],
		"*": ["Salvage crews stripped the {ship} over {planet}: {credits} credits."],
	},
	"prisoner_ransom": {
		"rook": [
			"The Hutts paid {credits} for {admiral}. I'd have kept the prisoner. We'll be shooting at that one again.",
			"{credits} credits, and {admiral} walks. Your call, sir. I'll remember the face.",
		],
		"minks": ["The Hutts' payment for {admiral} came through, sir: {credits} credits. Let's hope it was worth it."],
		"*": ["The Hutts paid {credits} credits for {admiral}."],
	},
	"intel_bought": {
		"vale": ["The Bothans came through, sir. {planet}'s file is updated: {pct}% now.", "Intel on {planet} just came in, sir. {pct}%. Worth every credit."],
		"tessek": ["Got the Bothans' report on {planet}. {pct}%. I'd still rather see it myself."],
		"*": ["Intel on {planet} is now {pct}%."],
	},
	"reg_open": {
		"chime": ["{name} of the {reg} left us his channel, sir. The terminal behind me, whenever you like.", "New channel, sir! {reg}. {name} takes the calls himself."],
		"*": ["{name}'s channel is open, sir. Terminal behind Chime's post."],
	},
	"reg_command": {
		"chime": ["{name} on the regiment channel, sir. He'd like you to lead something on {planet}.", "The {reg}, sir. A mission on {planet}. He asked for you by name. Well, by rank."],
		"*": ["{name} asks if you'd command a mission on {planet}, sir."],
	},
	"reg_board": {
		"chime": ["{name} has some small jobs going, sir. A few of our men could go along and see something. They're on the terminal behind me.",
			"The {reg} could use a hand here and there, sir. Small jobs. I've put the list on the terminal behind me."],
		"*": ["{name} has some small jobs for a few of our men, sir. They're on the terminal behind Chime."],
	},
	"reg_trap": {
		"chime": ["Our men on {planet} are still holding out, sir. I can hear the blasters on their channel. They don't have long.", "{name} on the channel, sir. They're still pinned down on {planet}, and it's nearly too late to go."],
		"*": ["Our men are still pinned down on {planet}, sir. They can't hold much longer."],
	},
	"reg_transfer": {
		"chime": ["{name} has a corporal who wants to come to us, sir. That doesn't happen every day.", "Transfer request from the {reg}, sir. A corporal. He's called {man}."],
		"*": ["A corporal of the {reg} asks for a transfer to us, sir."],
	},
	"reg_trouble": {
		"chime": ["Sir. I overheard the {reg} on {planet}. They're in trouble, and they haven't asked. I thought you'd want to know.", "I wasn't listening in on the {reg}, sir. But if I had been, they need help on {planet}."],
		"*": ["The {reg} are in trouble on {planet}, sir. They haven't asked us."],
	},
	"reg_joint": {
		"chime": ["{name} again, sir. The big one, on {planet}. He asked for you by name. Well, by rank.", "It's the {reg}, sir. {planet}. He said \"bring everybody\". I've written it down."],
		"*": ["The {reg} want to take {planet} together with you, sir."],
	},
	"reg_silent": {
		"chime": ["The {reg} have gone quiet, sir. They still answer. They're just very busy, every time.", "{name} is out of the office, sir. I didn't know they had one."],
		"*": ["The {reg} don't call any more, sir."],
	},
	"reg_still": {
		"chime": ["The {reg} are still stuck on {planet}, sir. They haven't asked us back. I think they'd like to.", "Nothing's changed on {planet}, sir. The {reg} are holding on. They still say they're busy."],
		"*": ["The {reg} are still in trouble on {planet}, sir."],
	},
	"reg_call": {"*": ["{say}"]},
	"welcome": {
		"minks": ["Welcome back, Commander. Here's what happened while you were away.", "Good to have you back, sir. A few things came in while you were gone."],
		"*": ["Welcome back, Commander. Here's what you missed."],
	},
}

## New rank, new kit. {name}, {rank}, {gear}.
const KIT_LINES := {
	"kit": {
		"rook": ["{name} made {rank}. There's {gear} waiting on his bench in the Armoury. He'll earn it.",
			"Promotion for {name}. I've laid out {gear} for him. Don't let it go to his head.",
			"{name}'s a {rank} now. Armoury issued {gear}. Looks the part, at least."],
		"minks": ["{name} has made {rank}, sir. He's been issued {gear}. Proud of him."],
		"*": ["{name} was issued {gear} with his promotion to {rank}."],
	},
	"regimented": {
		"minks": ["I've put it in the book, sir. {men}, 77th Expeditionary Fleet.",
			"{men} {have} earned it, sir. I'll see that everybody aboard knows what to call {them}."],
		"rook": ["{men}. That I can remember, sir. The numbers I never could."],
		"hunker": ["{men}? And nobody asked me, sir? I had a list. Most of it was food."],
		"*": ["{men}: now with the 77th."],
	},
	"class_open": {
		"vale": ["Sir, I have read \"{book}\" twice. Class unlocked: {cls}. {what}",
			"\"{book}\" is read, indexed and filed, sir. We can train clones as {cls} now. {what}"],
		"minks": ["Vale's finished with \"{book}\", sir. Class unlocked: {cls}. {what}"],
		"*": ["Class unlocked: {cls}. {what}"],
	},
	"class_back": {
		"minks": ["Cider told me, sir. The Coruscant Guard. Whatever you remember, the men can learn. Class unlocked: {cls}. {what}"],
		"*": ["Class unlocked: {cls}. {what}"],
	},
	"class_more": {
		"vale": ["\"{book}\" is read as well, sir. It goes on the shelf next to the other one. {cls}: {what}"],
		"minks": ["Vale has read \"{book}\" too, sir. {cls}: {what}"],
		"*": ["Second handbook read. {cls}: {what}"],
	},
	"class_more_back": {
		"pike": ["Whatever that current shook loose, sir, write it down. The men will want it. {cls}: {what}"],
		"minks": ["Cider says there's more of the Guard in there, sir. {cls}: {what}"],
		"*": ["{cls}: {what}"],
	},
	"trained": {
		"hunker": ["{men} can fly, sir! Landing was included. Training done: {cls}."],
		"pike": ["{men} {have} finished with me, sir. Steady hands. Training done: {cls}."],
		"sully": ["{men}. Good at waiting. Training done: {cls}."],
		"starrs": ["{men} {are} on the net, sir, loud and clear. Training done: {cls}."],
		"torque": ["All ten fingers still there, sir. Training done: {men}, {cls}."],
		"tessek": ["{men} went out and came back, sir. That's a pass. Training done: {cls}."],
		"rook": ["{men}. Training done: {cls}. My squad would have approved."],
		"*": ["Training done, sir. {men}: {cls}."],
	},
	"book_left": {
		"minks": ["We cleared out {name}'s locker, sir. His handbook was in it: \"{book}\". I think he'd want the research table to have it."],
		"rook": ["{name} left a book in his locker. \"{book}\". Use it, sir. That's what it's for."],
		"*": ["{name} left a handbook in his locker: \"{book}\"."],
	},
	"found": {
		"minks": ["{men}. Back in the book, sir. I'd left the lines open for them.",
			"{men}, sir. All fed, all complaining. I've never enjoyed a complaint so much."],
		"chime": ["{men}, sir! I got to read them their own names off the list. They answered and everything!"],
		"*": ["{men}: back aboard, sir."],
	},
	"team_ready": {
		"looker": ["Commander. My lot are ready for missions. Starrs, Finch, Plasma, Crowe and me. Do try to bring us back pretty."],
		"minks": ["Lieutenant Looker's team is ready for missions, sir. Bring them home."],
		"*": ["Lt. Looker's team is ready for missions, sir."],
	},
	"uro_ready": {
		"uro": ["That's all of them introduced, sir. So I've run out of reasons to stay aboard. I'm coming down with the men from now on."],
		"minks": ["Captain Uro wants to go down with the men from now on, sir. I couldn't talk him out of it. Bring him back."],
		"*": ["Captain Uro goes down with the men from now on, sir."],
	},
	"armour_open": {
		"rook": ["The {reg} sent a crate over. Their armour. It's in the lockers if you want men in it."],
		"minks": ["The {reg} have sent us some of their armour, sir. It's in the lockers."],
		"*": ["The {reg}'s armour is in the lockers, sir."],
	},
	"kit_self": {
		"tessek": ["Made {rank}, sir. They handed me {gear}. Still got my macrobinoculars, don't worry.",
			"{rank} Soi, reporting. New kit: {gear}. I'll try not to scratch it."],
		"pike": ["{rank} Cider, sir. They gave me {gear}. Doesn't change how I stitch you lot up.",
			"New rank, new kit: {gear}. Still the one carrying the bacta, though."],
		"vale": ["{rank} Vale, sir. I checked the issue form twice: {gear}. All regulation.",
			"Promotion processed, sir: {gear}, as per standing orders."],
		"chime": ["I got {gear}! Now they HAVE to send me to the field, right sir?",
			"{rank} Chime! Look at me, {gear}. Bet Vale's jealous."],
		"sully": ["Got {gear} with the new rank, sir. Feels heavier than it looks.",
			"{rank} Marker. Thanks, sir. They gave me {gear}. I'll wear it well."],
		"torque": ["Got {gear} with the rank. Already adjusted the straps. They were wrong.",
			"{rank} Bell. New kit's fine: {gear}. I'd have built it better."],
		"*": ["{name} here, sir: made {rank}. They issued me {gear}."],
	},
}


## Catch-up after you've been away: the order things are told in, and what's said
## when the same thing happened more than once.
const CATCHUP_ORDER := ["lost", "captured_core", "captured", "space_lost", "space_won", "space_held", "admiral_taken", "admiral_down", "admiral_fled", "ship_award", "general",
	"freed", "launch", "massing", "counter", "ambush", "hostile", "battle", "runaway", "spotted", "scouted", "new_ship",
	"hunker_auto", "relief", "relief_lost", "shield_cut",
	"prize_taken", "prize_first", "prize_adrift", "prize_failed", "prize_lost", "prize_stripped",
	"kamino_aboard", "kamino_ready", "kamino_online", "kamino_offer", "officer_post",
	"fighters", "broke", "orbital_lost", "arrived", "delivered", "healed", "built", "room_ready", "orbital_ready", "ship_rep", "joined", "class_open", "class_back", "class_more", "class_more_back", "trained", "book_left", "regimented", "kit_self", "kit", "directive_failed", "directive_commend", "directive_done", "directive_offer",
	"council", "council_hurt", "envoy_ready", "envoy_there", "envoy_home", "envoy_off", "broadcast", "campaign_done"]
const CATCHUP_MAX := 6
const MANY := {
	"hunker_auto": "I made {n} calls for you in the space battles while you were away, sir. Safe ones. They're all in the log.",
	"prize_adrift": "{n} disabled ships were left adrift while you were away, sir. Check the Prizes button for any still waiting.",
	"prize_stripped": "The salvage crews stripped {n} drifting ships while you were away, sir. It's in the log.",
	"delivered": "{n} new clones came in through the docks while you were away, sir. All logged.",
	"arrived": "{n} of our ships reached their destinations while you were away, sir.",
	"healed": "{n} of our wounded got patched up while you were gone. Back on their feet.",
	"trained": "{n} lots of training finished while you were away, sir. They're in the lockers.",
	"massing": "The droids massed for an attack {n} times while you were gone. It's all in the intel log.",
	"captured": "We took {n} worlds while you were away, sir. Good work all round.",
	"lost": "We lost {n} worlds while you were away, sir. I'm sorry.",
	"battle": "{n} space battles kicked off while you were gone. Check the log!",
	"fighters": "{n} new ARC-170 squadrons rolled out while you were away.",
	"launch": "Their fleets launched {n} times while you were gone.",
	"counter": "{n} counter-attacks while you were away. We held what we could.",
	"ambush": "Droid holdouts hit us {n} times while you were away.",
	"regimented": "The new men answer to names now, sir. All of them 77th.",
	"kit": "{n} of the men were promoted while you were away, sir. Their new kit is waiting in the Armoury.",
}

## How the plain fleet-comms speaker shows when nobody on the team is left.
const COMMS := {"name": "Fleet comms", "col": "7fd4ff"}


## Catch-up transmissions from what happened while you were away.
## missed: [{kind, info}] oldest first. Returns [[who, text, pid]] to play.
static func catch_up(missed: Array, dead: Callable) -> Array:
	var by_kind := {}
	for m in missed:
		if not by_kind.has(m.kind):
			by_kind[m.kind] = []
		by_kind[m.kind].append(m.info)
	var out := []
	for kind in CATCHUP_ORDER:
		if not by_kind.has(kind) or out.size() >= CATCHUP_MAX:
			continue
		var list: Array = by_kind[kind]
		var last: Dictionary = list[-1]
		var who := String(last.get("who", ""))   # a story clone speaking for himself
		if who == "" or dead.call(who):
			who = speaker(kind, dead)
		var text := ""
		if list.size() > 1 and MANY.has(kind):
			text = String(MANY[kind]).replace("{n}", str(list.size()))
		else:
			text = line(kind, who, last) if who != "" else String(last.get("text", ""))
			if list.size() > 1:
				text += " (%d of those in all.)" % list.size()
		out.append([who, text, String(last.get("pid", "")) if list.size() == 1 else ""])
	if out.is_empty():
		return out
	var host := speaker("welcome", dead)
	out.push_front([host, line("welcome", host, {}) if host != "" else "Welcome back, Commander. Here's what you missed.", ""])
	return out


## Who talks for this kind of message, or "" for plain fleet comms.
## dead: Callable(id) -> bool, so this works without the Game autoload.
static func speaker(kind: String, dead: Callable) -> String:
	for id in SPEAKERS.get(kind, ["minks"]):
		if not dead.call(id):
			return id
	return ""


## One line for this speaker, filled in from info. Falls back to info.text.
static func line(kind: String, who: String, info: Dictionary) -> String:
	var pool: Dictionary = LINES.get(kind, KIT_LINES.get(kind, Directives.line_pool(kind)))
	if pool.is_empty():
		pool = Envoy.line_pool(kind)   # the council, Chime's trips and broadcasts
	var opts: Array = pool.get(who, pool.get("*", []))
	if not Brig.built() and opts.any(func(l): return not l.contains("brig")):
		opts = opts.filter(func(l): return not l.contains("brig"))
	if opts.is_empty():
		return String(info.get("text", ""))
	var out: String = opts[randi() % opts.size()]
	for k in info:
		out = out.replace("{%s}" % k, str(info[k]))
	# Something missing from info: say the plain message instead of "{name}".
	if out.contains("{") and info.has("text"):
		return String(info.text)
	return out
