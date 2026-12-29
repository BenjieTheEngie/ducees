extends RefCounted

## Stable IDs are used for saves and party presentation. Never load a resource
## path, accept an item price, or spend wallet funds from an RPC.
const Records = preload("res://game/match_records.gd")
const DEFAULT_HAT := "bill"
const DEFAULT_OUTFIT := "duckees"
const DEFAULT_SKIN := "pond"
# Name, cost, description, shell, trim and duck colors. Gameplay is shared.
const SKINS := {
	"pond": ["Pond Pop", 0, "The original Quack Blaster. Every finish fires the same shot.", "087d80","ff9838","ffda44"],
	"cherry": ["Cherry Cola", 1100, "Cherry red with a cream stripe and a fizzy little copilot.", "bd2439","ffe6bf","ff9254"],
	"ice": ["Slush Rush", 1850, "Blue raspberry on ice, straight from the fountain.", "2762cb","52f3ff","f0faff"],
	"kiwi": ["Kiwi Split", 2750, "A fresh cut of lime with a watermelon-pink bill.", "399452","ff5773","d4fa64"],
	"cosmic": ["Cosmic Berry", 3600, "A midnight shell with electric berry bands.", "6527ae","fc5eb8","73fff3"],
	"tide": ["High Tide", 4900, "A deep Atlantic blue with rescue-orange rings.", "153968","ff8239","faf7d0"],
	"mint": ["Mint Chip", 6200, "Chocolate trim, mint glaze and a scoop of vanilla.", "58e4bc","59334a","fff0b3"],
	"gilt": ["Golden Goose", 9500, "Polished gold and black enamel for the top of the food chain.", "ffba32","242437","fff2ae"]
}
const HATS := {
	"bill": ["Duck Bill", 0, "The house cap. One size fits mall."],
	"duck": ["Pond Patrol", 0, "A rubber lookout with a very serious job."],
	"boat": ["Deli Captain", 650, "Folded fresh at the sandwich counter."],
	"coffee": ["Double Shift", 1450, "A giant to-go cup with a straw and a hand-stitched sleeve."],
	"western": ["Exit 38", 2200, "A road-trip hat with a sunset band and brass buckle."],
	"bread": ["Breadwinner", 2900, "Three golden loaves in a tiny baker’s basket."],
	"burger": ["Stack Attack", 4450, "Two patties. Extra pickles. Questionable balance."],
	"beacon": ["Night Watch", 9000, "A little harbor light with a pair of orbiting gulls."],
	"lobster": ["Claw Boss", 6350, "Cape traffic is no match for these pincers."],
	"sundae": ["Soft Serve", 5250, "Three scoops, one cherry, zero drip protection."],
	"pot": ["Soup Duty", 1650, "A stainless stockpot with the lid still on."],
	"melon": ["Melon Dome", 2450, "A striped watermelon helmet with a crisp pink edge."],
	"royal": ["Price Regent", 12000, "A gilt crown surrounded by spinning price tags."],
	"traffic": ["Lot Marshal", 1100, "High visibility for the cart return crew."],
	"winter": ["Deep Freeze", 800, "Striped wool and a pom-pom for the freezer aisle."],
	"bare": ["Off Duty", 0, "Leave your hat in the break room."]
}
# Display name, price, short description, shirt, accent, trim, pants, cut.
const OUTFITS := {
	"duckees": ["Duckees", 0, "Teal store apron, sunny piping and a duck patch.", "fff1ca", "057a78", "ffb52d", "263b51", "apron"],
	"summit": ["Blue Summit", 1250, "A cobalt grocery vest over a crisp white polo.", "eff7ff", "2357b1", "69d7ff", "243555", "vest"],
	"orchard": ["Orchard Row", 1500, "A plum produce smock with leaf-green pockets.", "65a944", "703f89", "d1eb66", "382e54", "smock"],
	"spur": ["Sunspur", 2450, "A scarlet travel-stop shirt with a golden western yoke.", "c82d30", "ffbc2e", "fff0ba", "354566", "western"],
	"daybreak": ["Daybreak", 2200, "A jade night-shift jacket with tangerine racing stripes.", "117362", "f47435", "ffe9ba", "233744", "zip"],
	"harbor": ["Harbor Catch", 3550, "Nautical stripes and storm-yellow seafood bibs.", "275f86", "efad23", "fffae4", "274259", "bib"],
	"cranberry": ["Cranberry Co.", 3900, "A cranberry flannel shirt with canvas work straps.", "9c304b", "472739", "edb55e", "634834", "plaid"],
	"midnight": ["Night Freight", 6000, "Reflective lime tape, a utility belt and cargo pockets.", "30315d", "565283", "c4f961", "212345", "cargo"]
}


static func valid_look(hat: String, outfit: String) -> bool:
	return HATS.has(hat) and OUTFITS.has(outfit)


static func safe_look(value: Variant) -> Dictionary:
	if value is Dictionary:
		var hat: Variant = value.get("hat")
		var outfit: Variant = value.get("outfit")
		if hat is String and outfit is String and valid_look(hat, outfit):
			var clean := {"hat": hat, "outfit": outfit}
			if is_same(value.get("female"), true):
				clean["female"] = true
			var skin: Variant = value.get("skin")
			if skin is String and SKINS.has(skin) and skin != DEFAULT_SKIN:
				clean["skin"] = skin
			return clean
	return {"hat": DEFAULT_HAT, "outfit": DEFAULT_OUTFIT}


static func _read(cfg: ConfigFile) -> Dictionary:
	var owned: Array[String] = []
	for catalog in [HATS, OUTFITS, SKINS]:
		for id in catalog:
			if catalog[id][1] == 0 or is_same(cfg.get_value("closet", id, false), true):
				owned.append(id)
	var hat: String = str(cfg.get_value("wearing", "hat", DEFAULT_HAT))
	var outfit: String = str(cfg.get_value("wearing", "outfit", DEFAULT_OUTFIT))
	var look := {
		"hat": hat if HATS.has(hat) and owned.has(hat) else DEFAULT_HAT,
		"outfit": outfit if OUTFITS.has(outfit) and owned.has(outfit) else DEFAULT_OUTFIT
	}
	if is_same(cfg.get_value("wearing", "female", false), true):
		look["female"] = true
	var skin := str(cfg.get_value("wearing", "skin", DEFAULT_SKIN))
	if skin != DEFAULT_SKIN and SKINS.has(skin) and owned.has(skin):
		look["skin"] = skin
	var goal: Variant = cfg.get_value("closet_goal", "item", "")
	if not goal is String or owned.has(goal) or (not HATS.has(goal) and not OUTFITS.has(goal) and not SKINS.has(goal)):
		goal = ""
	var balance: Variant = cfg.get_value("profile", "wallet", 0)
	return {"owned": owned, "goal": goal, "look": look, "wallet": maxi(0, balance) if balance is int else 0,
		"readable": balance is int and balance >= 0}


static func profile(path: String = Records.PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status == OK or status == ERR_FILE_NOT_FOUND:
		return _read(cfg)
	var fallback := _read(ConfigFile.new())
	fallback["readable"] = false
	return fallback


static func price(hat: String, outfit: String, owned: Array, skin := DEFAULT_SKIN) -> int:
	if not valid_look(hat, outfit) or not SKINS.has(skin):
		return -1
	var cost: int = 0 if owned.has(hat) else int(HATS[hat][1])
	if not owned.has(skin):
		cost += int(SKINS[skin][1])
	return cost if owned.has(outfit) else cost + int(OUTFITS[outfit][1])


static func cash(amount: int) -> String:
	var number := str(maxi(0, amount))
	var offset := number.length() - 3
	while offset > 0:
		number = number.insert(offset, ",")
		offset -= 3
	return "$" + number


static func goal_status(state: Dictionary) -> String:
	var key: String = state.goal
	if key.is_empty():
		return ""
	var item: Array = HATS[key] if HATS.has(key) else (SKINS[key] if SKINS.has(key) else OUTFITS[key])
	var needed: int = int(item[1]) - int(state.wallet)
	return "%s   /   %s" % [item[0], cash(needed) + " to go" if needed > 0 else "Ready to buy!"]


static func pin(id: String, path: String = Records.PATH) -> bool:
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		return false
	var current := _read(cfg)
	if not current.readable or (not id.is_empty() and (current.owned.has(id) or not (HATS.has(id) or OUTFITS.has(id) or SKINS.has(id)))):
		return false
	cfg.set_value("closet_goal", "item", id)
	return _save(cfg, path)


## Re-read before committing. A preview or stale confirmation can never
## create an unquoted charge. All pieces and wallet share one save.
static func apply(hat: String, outfit: String, confirmed_cost: int, path: String = Records.PATH, female: Variant = null, skin := DEFAULT_SKIN) -> Dictionary:
	if not valid_look(hat, outfit) or not SKINS.has(skin):
		return {"ok": false, "message": "Unknown item."}
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		return {"ok": false, "message": "Could not read your save."}
	var current := _read(cfg)
	if not current.readable:
		return {"ok": false, "message": "Check your wallet save."}
	var cost := price(hat, outfit, current.owned, skin)
	if cost != confirmed_cost:
		return {"ok": false, "message": "Your closet changed. Review the price."}
	if cost > current.wallet:
		return {"ok": false, "message": "You need more delivery money."}
	for id in [hat, outfit, skin]:
		cfg.set_value("closet", id, true)
	if female is bool:
		cfg.set_value("wearing", "female", female)
	cfg.set_value("wearing", "hat", hat)
	cfg.set_value("wearing", "skin", skin)
	cfg.set_value("wearing", "outfit", outfit)
	cfg.set_value("profile", "wallet", current.wallet - cost)
	if current.goal == hat or current.goal == outfit or current.goal == skin:
		cfg.set_value("closet_goal", "item", "")
	if not _save(cfg, path):
		return {"ok": false, "message": "Could not save. No purchase made."}
	return {"ok": true, "spent": cost, "wallet": current.wallet - cost}


static func _save(cfg: ConfigFile, path: String) -> bool:
	# Write beside the real profile, then replace it in one operation.
	var temp := path + ".wardrobe-" + str(OS.get_process_id()) + ".tmp"
	var temp_abs := ProjectSettings.globalize_path(temp)
	if cfg.save(temp) != OK or DirAccess.rename_absolute(temp_abs, ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(temp_abs)
		return false
	return true
