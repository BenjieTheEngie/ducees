extends RefCounted

## Shared local race configuration. Multiplayer will use a separate authority.
const MODE_META: StringName = &"duckees_mode_index"
const PRACTICE_META: StringName = &"duckees_practice"
const DEFAULT_MODE: int = 1
const MODE_NAMES: Array[String] = ["Quick shop", "Standard shop", "Marathon shop"]
const ITEM_COUNTS: Array[int] = [3, 5, 8]


static func valid_mode(value: int) -> int:
	return value if value >= 0 and value < ITEM_COUNTS.size() else DEFAULT_MODE


static func item_count(mode: int) -> int:
	return ITEM_COUNTS[valid_mode(mode)]


static func mode_name(mode: int) -> String:
	return MODE_NAMES[valid_mode(mode)]


static func format_time(elapsed_ms: int) -> String:
	var ms: int = maxi(0, elapsed_ms)
	var minutes: int = floori(float(ms) / 60000.0)
	var seconds: int = floori(float(ms % 60000) / 1000.0)
	var tenths: int = floori(float(ms % 1000) / 100.0)
	return "%02d:%02d.%d" % [minutes, seconds, tenths]
