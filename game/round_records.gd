extends RefCounted

## Local personal bests, deliberately not a global leaderboard.
## Each layout/mode has a separate record. Tests may provide a separate path.
const Rules = preload("res://game/round_rules.gd")
const RECORDS_PATH: String = "user://duckees_records.cfg"
const SECTION: String = "store_v2"


static func best_time(mode: int, path: String = RECORDS_PATH) -> int:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return 0
	return maxi(0, int(config.get_value(SECTION, _best_key(mode), 0)))


static func record_run(mode: int, elapsed_ms: int, collected: int, required: int, path: String = RECORDS_PATH) -> Dictionary:
	var result: Dictionary = {"saved": false, "best_ms": 0, "new_best": false, "runs": 0}
	if mode != Rules.valid_mode(mode) or required != Rules.item_count(mode) or collected != required or elapsed_ms <= 0:
		return result

	var config := ConfigFile.new()
	var load_error: Error = config.load(path)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_warning("Duckees records could not be read; existing file left untouched.")
		return result

	var key: String = _best_key(mode)
	var runs_key: String = "runs_%d" % mode
	var old_best: int = maxi(0, int(config.get_value(SECTION, key, 0)))
	var runs: int = maxi(0, int(config.get_value(SECTION, runs_key, 0))) + 1
	var new_best: bool = old_best == 0 or elapsed_ms < old_best
	var best: int = elapsed_ms if new_best else old_best
	config.set_value(SECTION, key, best)
	config.set_value(SECTION, runs_key, runs)

	if config.save(path) != OK:
		push_warning("Duckees personal best could not be saved.")
		return {"saved": false, "best_ms": old_best, "new_best": false, "runs": runs - 1}

	return {"saved": true, "best_ms": best, "new_best": new_best, "runs": runs}


static func _best_key(mode: int) -> String:
	return "best_ms_%d" % Rules.valid_mode(mode)
