extends SceneTree

const Stock = preload("res://store/StoreStock.tscn")
const Variation = preload("res://store/store_variation.gd")
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)


func _run() -> void:
	var stock: Node3D = Stock.instantiate()
	root.add_child(stock)
	var variant: Node3D = Variation.new()
	root.add_child(variant)
	variant.call("configure", stock)
	var signatures: Dictionary = {}
	for seed_value in range(30):
		variant.call("apply", seed_value)
		var signature: Dictionary = variant.call("signature")
		signatures[str(signature)] = true
		check(signature["cartons"].size() == 4 and variant.get_child_count() == 4, "four obstacles")
		var ids: Dictionary = {}
		for pickup in stock.get_node("Pickups").get_children():
			ids[pickup.get("item_id")] = true
			var hint: String = pickup.get("location_hint")
			var i: int = Variation.AISLES.find(hint)
			if i >= 0:
				check(absf(absf(pickup.position.x - Variation.X_CENTERS[i]) - 1.12) < 0.01, "trigger follows correct shelf row")
			for obstacle in variant.get_children():
				check(Vector2(pickup.position.x - obstacle.position.x, pickup.position.z - obstacle.position.z).length() > 1.7, "carton cannot obstruct a grocery trigger")
		check(ids.size() == 24, "unique products preserved")
		variant.call("apply", seed_value)
		check(signature == variant.call("signature"), "seed reproducible")
	check(signatures.size() > 8, "multiple meaningful variants")
	variant.call("reset")
	check(variant.get_child_count() == 0, "reset removes obstacles")
	check(stock.get_node("Pickups/Pickup_cereal").get("location_hint") == "A1", "reset restores original hint")
	print("Duckees variants: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)
