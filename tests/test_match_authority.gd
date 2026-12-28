extends SceneTree

const Authority = preload("res://game/match_authority.gd")
const Order = preload("res://game/delivery_order.gd")
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _run() -> void:
	var catalog: Array[StringName] = [&"Milk", &"Eggs", &"Bread", &"Bananas"]
	var ids: Array[int] = [1, 2, 3, 4]
	var invalid_ids: Array[int] = [1, 2, 3, 4, 5]
	var duplicate_ids: Array[int] = [1, 1]
	var host = Authority.new()
	check(not host.begin(invalid_ids, catalog, 3, 300000, 42, 1000), "reject more than four racers")
	check(not host.begin(duplicate_ids, catalog, 3, 300000, 42, 1000), "reject duplicate racer IDs")
	check(host.begin(ids, catalog, 3, 300000, 42, 1000), "host starts four-player match")
	check(host.remaining_ms(2000) == 299000, "one shared host clock")
	var snap: Dictionary = host.snapshot(1000)
	check(snap["players"][1]["required"] == snap["players"][2]["required"], "equal initial order for all racers")
	var pickups: Dictionary = {&"Milk": Vector3(0, 1, 0), &"Eggs": Vector3(3, 1, 0), &"Bread": Vector3(6, 1, 0), &"Bananas": Vector3(9, 1, 0)}
	var checkouts: Array[Vector3] = [Vector3(0, 1, 5)]
	var delivery: Vector3 = Vector3(0, 1, 10)
	var dropoff: Vector3 = Vector3(0, 1, 20)
	check(not host.evaluate_position(999, Vector3.ZERO, pickups, checkouts, delivery, dropoff, 2000), "unknown peer rejected")
	check(not host.evaluate_position(2, delivery, pickups, checkouts, delivery, dropoff, 2000), "delivery requires checkout")
	check(not host.evaluate_position(2, checkouts[0], pickups, checkouts, delivery, dropoff, 2000), "checkout requires collection")
	for item in snap["players"][2]["required"]:
		check(host.evaluate_position(2, pickups[item], pickups, checkouts, delivery, dropoff, 2000), "host validates pickup position")
		check(not host.evaluate_position(2, pickups[item], pickups, checkouts, delivery, dropoff, 2000), "repeat position cannot duplicate item")
	check(host.evaluate_position(2, checkouts[0], pickups, checkouts, delivery, dropoff, 2000), "host validates checkout")
	check(host.snapshot(2000)["players"][2]["earnings"] == 0, "checkout awards no cash")
	check(host.evaluate_position(2, delivery, pickups, checkouts, delivery, dropoff, 2000), "host validates loading")
	check(host.snapshot(2000)["players"][2]["earnings"] == 0, "loading earns nothing")
	check(host.evaluate_position(2, dropoff, pickups, checkouts, delivery, dropoff, 2000), "host validates delivery")
	check(not host.evaluate_position(2, delivery, pickups, checkouts, delivery, dropoff, 2000), "double payout rejected")
	snap = host.snapshot(2000)
	check(snap["players"][2]["earnings"] == 45 and snap["players"][1]["earnings"] == 0, "independent scores")
	check(snap["players"][2]["collected"].is_empty(), "delivery resets only that racer")
	var rows: Array[Dictionary] = host.standings()
	check(rows[0]["peer_id"] == 2 and rows[0]["place"] == 1 and rows[1]["place"] == 2 and rows[3]["place"] == 2, "rank by earnings with shared ties")
	var first: StringName = host.orders[4].required[0]
	var pickup: Vector3 = pickups[first]
	var approach: Vector3 = pickup + Vector3(0,0,1.8)
	check(not host.evaluate_position(4,approach,pickups,checkouts,delivery,dropoff,2100), "out-of-range shopper cannot collect alone")
	check(not host.evaluate_position(4,approach,pickups,checkouts,delivery,dropoff,2100,pickup), "unreachable basket cannot collect")
	check(host.evaluate_position(4,approach,pickups,checkouts,delivery,dropoff,2100,approach + Vector3.FORWARD * 1.19), "nearby attached basket can collect")
	check(host.orders[4].collected.has(first), "basket collects only the nearby grocery")
	host.remove_player(4)
	check(host.snapshot(2000)["players"].size() == 3, "disconnected racer removed")
	check(host.tick(301000) and not host.active, "host deadline ends match")
	check(not host.evaluate_position(1, pickups[&"Milk"], pickups, checkouts, delivery, dropoff, 301000), "expired match rejects actions")
	check(host.snapshot(301000)["players"][2]["phase"] == Order.Phase.FINISHED, "all orders finish")
	print("Duckees authority: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)
