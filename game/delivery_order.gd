extends RefCounted

## Rules for one racer's repeatable order. No scene references, clock or UI:
## the match controller (and eventually the multiplayer host) owns time.
enum Phase { SHOPPING, DELIVERY, FINISHED, DRIVING }
const BASE_PAY: int = 15
const ITEM_PAY: int = 10

var phase: Phase = Phase.SHOPPING
var required: Array[StringName] = []
var collected: Dictionary = {}
var earnings: int = 0
var completed_orders: int = 0
var delivered_items: int = 0
var _catalog: Array[StringName] = []
var _count: int = 5
var _random := RandomNumberGenerator.new()


func begin(catalog: Array[StringName], count: int, seed_value: int) -> void:
	_catalog.clear()
	for item in catalog:
		if item != &"" and not _catalog.has(item):
			_catalog.append(item)
	_count = clampi(count, 1, maxi(1, _catalog.size()))
	_random.seed = seed_value
	earnings = 0
	completed_orders = 0
	delivered_items = 0
	required.clear()
	_new_order()


func _new_order() -> void:
	var previous: Array[StringName] = required.duplicate()
	var shuffled: Array[StringName] = _catalog.duplicate()
	# Explicit Fisher-Yates uses this racer's RNG, not the global RNG.
	for i in range(shuffled.size() - 1, 0, -1):
		var j: int = _random.randi_range(0, i)
		var saved: StringName = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = saved
	required.clear()
	for i in range(mini(_count, shuffled.size())):
		required.append(shuffled[i])
	# When possible ensure the next order actually differs.
	if shuffled.size() > required.size() and previous.size() == required.size():
		var identical: bool = true
		for item in required:
			if not previous.has(item):
				identical = false
				break
		if identical and not required.is_empty():
			required[required.size() - 1] = shuffled[required.size()]
	collected.clear()
	phase = Phase.SHOPPING


func collect(item: StringName) -> bool:
	if phase != Phase.SHOPPING or not required.has(item) or collected.has(item):
		return false
	collected[item] = true
	return true


func checkout() -> bool:
	if phase != Phase.SHOPPING or required.is_empty() or collected.size() != required.size():
		return false
	phase = Phase.DELIVERY
	return true


func load_vehicle() -> bool:
	if phase != Phase.DELIVERY:
		return false
	phase = Phase.DRIVING
	return true


func deliver() -> int:
	if phase != Phase.DRIVING:
		return 0
	var pay: int = BASE_PAY + ITEM_PAY * required.size()
	earnings += pay
	completed_orders += 1
	delivered_items += required.size()
	_new_order()
	return pay


func finish() -> void:
	phase = Phase.FINISHED
