extends RefCounted

## Local take-home earnings and best score per order size. No online economy.
const Rules = preload("res://game/round_rules.gd")
const PATH: String = "user://duckees_match_records.cfg"


static func summary(mode: int, path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {"best": 0, "wallet": 0, "matches": 0}
	return {
		"best": maxi(0, int(cfg.get_value("scores", str(Rules.valid_mode(mode)), 0))),
		"wallet": maxi(0, int(cfg.get_value("profile", "wallet", 0))),
		"matches": maxi(0, int(cfg.get_value("profile", "matches", 0)))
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
