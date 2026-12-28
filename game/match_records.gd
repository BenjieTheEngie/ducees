extends RefCounted

## Local take-home earnings and best score per order size. No online economy.
const Rules = preload("res://game/round_rules.gd")
const PATH: String = "user://duckees_match_records.cfg"


static func summary(mode: int, path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {"best": 0, "party_best": 0, "wallet": 0, "matches": 0, "party_matches": 0}
	return {
		"best": maxi(0, int(cfg.get_value("scores", str(Rules.valid_mode(mode)), 0))),
		"wallet": maxi(0, int(cfg.get_value("profile", "wallet", 0))),
		"matches": maxi(0, int(cfg.get_value("profile", "matches", 0))),
		"party_best": maxi(0, int(cfg.get_value("party_scores", str(Rules.valid_mode(mode)), 0))),
		"party_matches": maxi(0, int(cfg.get_value("profile", "party_matches", 0)))
	}


static func record_match(mode: int, earnings: int, path: String = PATH) -> Dictionary:
	if mode != Rules.valid_mode(mode) or earnings < 0:
		return {"saved": false}
	var cfg := ConfigFile.new()
	var error: Error = cfg.load(path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		return {"saved": false}
	var key: String = str(mode)
	var old_best: int = maxi(0, int(cfg.get_value("scores", key, 0)))
	var wallet: int = maxi(0, int(cfg.get_value("profile", "wallet", 0))) + earnings
	var matches: int = maxi(0, int(cfg.get_value("profile", "matches", 0))) + 1
	var best: int = maxi(old_best, earnings)
	cfg.set_value("scores", key, best)
	cfg.set_value("profile", "wallet", wallet)
	cfg.set_value("profile", "matches", matches)
	if cfg.save(path) != OK:
		return {"saved": false}
	return {"saved": true, "best": best, "wallet": wallet, "matches": matches, "new_best": earnings > old_best}


## A completed private party result credits the local wallet exactly once.
## This is local game progress, not a trusted online economy.
static func record_party_match(mode: int, earnings: int, match_id: String, path: String = PATH) -> Dictionary:
	if mode != Rules.valid_mode(mode) or earnings < 0 or not valid_match_id(match_id):
		return {"saved": false}
	var cfg := ConfigFile.new()
	var error: Error = cfg.load(path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		return {"saved": false}
	var key: String = str(mode)
	var old_best: int = maxi(0, int(cfg.get_value("party_scores", key, 0)))
	var wallet: int = maxi(0, int(cfg.get_value("profile", "wallet", 0)))
	var matches: int = maxi(0, int(cfg.get_value("profile", "party_matches", 0)))
	if cfg.has_section_key("completed_parties", match_id):
		return {"saved": true, "duplicate": true, "best": old_best, "wallet": wallet, "matches": matches, "new_best": false}
	var best: int = maxi(old_best, earnings)
	wallet += earnings
	matches += 1
	cfg.set_value("party_scores", key, best)
	cfg.set_value("profile", "wallet", wallet)
	cfg.set_value("profile", "party_matches", matches)
	cfg.set_value("completed_parties", match_id, earnings)
	if cfg.save(path) != OK:
		return {"saved": false}
	return {"saved": true, "duplicate": false, "best": best, "wallet": wallet, "matches": matches, "new_best": earnings > old_best}


static func valid_match_id(value: String) -> bool:
	if value.length() != 32:
		return false
	for character in value:
		if not "0123456789abcdef".contains(character):
			return false
	return true
