extends RefCounted

## Stable IDs are used for saves and party presentation. Never load a resource
## path, accept an item price, or spend wallet funds from an RPC.
const Records = preload("res://game/match_records.gd")
const DEFAULT_HAT := "bill"
const DEFAULT_OUTFIT := "duckees"
const HATS := {
	"bill": ["Duck Bill", 0, "The house cap. One size fits mall."],
	"duck": ["Pond Patrol", 0, "A rubber lookout with a very serious job."],
	"boat": ["Deli Captain", 45, "Folded fresh at the sandwich counter."],
	"coffee": ["Double Shift", 65, "A giant to-go cup with a straw and a hand-stitched sleeve."],
	"western": ["Exit 38", 90, "A road-trip hat with a sunset band and brass buckle."],
	"bread": ["Breadwinner", 110, "Three golden loaves in a tiny baker’s basket."],
	"burger": ["Stack Attack", 135, "Two patties. Extra pickles. Questionable balance."],
	"beacon": ["Night Watch", 225, "A little harbor light with a pair of orbiting gulls."],
	"lobster": ["Claw Boss", 160, "Cape traffic is no match for these pincers."],
	"sundae": ["Soft Serve", 140, "Three scoops, one cherry, zero drip protection."],
	"pot": ["Soup Duty", 75, "A stainless stockpot with the lid still on."],
	"melon": ["Melon Dome", 95, "A striped watermelon helmet with a crisp pink edge."],
	"royal": ["Price Regent", 245, "A gilt crown surrounded by spinning price tags."],
	"traffic": ["Lot Marshal", 55, "High visibility for the cart return crew."],
	"winter": ["Deep Freeze", 45, "Striped wool and a pom-pom for the freezer aisle."],
	"bare": ["Off Duty", 0, "Leave your hat in the break room."]
}
# Display name, price, short description, shirt, accent, trim, pants, cut.
const OUTFITS := {
	"duckees": ["Duckees", 0, "Teal store apron, sunny piping and a duck patch.", "fff1ca", "057a78", "ffb52d", "263b51", "apron"],
	"summit": ["Blue Summit", 90, "A cobalt grocery vest over a crisp white polo.", "eff7ff", "2357b1", "69d7ff", "243555", "vest"],
	"orchard": ["Orchard Row", 90, "A plum produce smock with leaf-green pockets.", "65a944", "703f89", "d1eb66", "382e54", "smock"],
	"spur": ["Sunspur", 110, "A scarlet travel-stop shirt with a golden western yoke.", "c82d30", "ffbc2e", "fff0ba", "354566", "western"],
	"daybreak": ["Daybreak", 110, "A jade night-shift jacket with tangerine racing stripes.", "117362", "f47435", "ffe9ba", "233744", "zip"],
	"harbor": ["Harbor Catch", 135, "Nautical stripes and storm-yellow seafood bibs.", "275f86", "efad23", "fffae4", "274259", "bib"],
	"cranberry": ["Cranberry Co.", 135, "A cranberry flannel shirt with canvas work straps.", "9c304b", "472739", "edb55e", "634834", "plaid"],
	"midnight": ["Night Freight", 160, "Reflective lime tape, a utility belt and cargo pockets.", "30315d", "565283", "c4f961", "212345", "cargo"]
}


static func valid_look(hat: String, outfit: String) -> bool:
	return HATS.has(hat) and OUTFITS.has(outfit)


static func safe_look(value: Variant) -> Dictionary:
	if value is Dictionary:
		var hat: Variant = value.get("hat")
		var outfit: Variant = value.get("outfit")
		if hat is String and outfit is String and valid_look(hat, outfit):
			return {"hat": hat, "outfit": outfit}
	return {"hat": DEFAULT_HAT, "outfit": DEFAULT_OUTFIT}


static func _read(cfg: ConfigFile) -> Dictionary:
	var owned: Array[String] = []
	for catalog in [HATS, OUTFITS]:
		for id in catalog:
			if catalog[id][1] == 0 or is_same(cfg.get_value("closet", id, false), true):
				owned.append(id)
	var hat: String = str(cfg.get_value("wearing", "hat", DEFAULT_HAT))
	var outfit: String = str(cfg.get_value("wearing", "outfit", DEFAULT_OUTFIT))
	var look := {
		"hat": hat if HATS.has(hat) and owned.has(hat) else DEFAULT_HAT,
		"outfit": outfit if OUTFITS.has(outfit) and owned.has(outfit) else DEFAULT_OUTFIT
	}
	var balance: Variant = cfg.get_value("profile", "wallet", 0)
	return {"owned": owned, "look": look, "wallet": maxi(0, balance) if balance is int else 0,
		"readable": balance is int and balance >= 0}


static func profile(path: String = Records.PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status == OK or status == ERR_FILE_NOT_FOUND:
		return _read(cfg)
	var fallback := _read(ConfigFile.new())
	fallback["readable"] = false
	return fallback


static func price(hat: String, outfit: String, owned: Array) -> int:
	if not valid_look(hat, outfit):
		return -1
	var cost: int = 0 if owned.has(hat) else int(HATS[hat][1])
	return cost if owned.has(outfit) else cost + int(OUTFITS[outfit][1])


## Re-read before committing. A preview or stale confirmation can never
## create an unquoted charge. Both pieces and wallet share one save.
static func apply(hat: String, outfit: String, confirmed_cost: int, path: String = Records.PATH) -> Dictionary:
	if not valid_look(hat, outfit):
		return {"ok": false, "message": "Unknown item."}
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		return {"ok": false, "message": "Could not read your save."}
	var current := _read(cfg)
	if not current.readable:
		return {"ok": false, "message": "Check your wallet save."}
	var cost := price(hat, outfit, current.owned)
	if cost != confirmed_cost:
		return {"ok": false, "message": "Your closet changed. Review the price."}
	if cost > current.wallet:
		return {"ok": false, "message": "You need more delivery money."}
	for id in [hat, outfit]:
		cfg.set_value("closet", id, true)
	cfg.set_value("wearing", "hat", hat)
	cfg.set_value("wearing", "outfit", outfit)
	cfg.set_value("profile", "wallet", current.wallet - cost)
	# Write beside the real profile, then replace it in one operation.
	var temp := path + ".wardrobe-" + str(OS.get_process_id()) + ".tmp"
	var temp_abs := ProjectSettings.globalize_path(temp)
	if cfg.save(temp) != OK or DirAccess.rename_absolute(temp_abs, ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(temp_abs)
		return {"ok": false, "message": "Could not save. No purchase made."}
	return {"ok": true, "spent": cost, "wallet": current.wallet - cost}
