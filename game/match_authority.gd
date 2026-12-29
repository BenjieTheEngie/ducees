extends RefCounted

## Host-owned race state. All rewards and orders are derived from positions
## observed by the host, never from scores or inventory supplied by a client.
const Order = preload("res://game/delivery_order.gd")
const MAX_PLAYERS: int = 4
const PICKUP_RADIUS: float = 1.05
const CHECKOUT_RADIUS: float = 1.48
const DELIVERY_RADIUS: float = 1.85

var orders: Dictionary = {}
var active: bool = false
var deadline_ms: int = 0
var seed_value: int = 0


func begin(peer_ids: Array[int], catalog: Array[StringName], count: int, duration_ms: int, seed_number: int, now: int) -> bool:
	if active or peer_ids.is_empty() or peer_ids.size() > MAX_PLAYERS or catalog.is_empty() or duration_ms <= 0:
		return false
	var unique: Dictionary = {}
	for peer_id in peer_ids:
		if peer_id <= 0 or unique.has(peer_id):
			return false
		unique[peer_id] = true
	orders.clear()
	seed_value = seed_number
	for peer_id in peer_ids:
		var order = Order.new()
		# Equal order sequences reduce luck differences between players.
		order.begin(catalog, count, seed_value)
		orders[peer_id] = order
	deadline_ms = now + duration_ms
	active = true
	return true


func remaining_ms(now: int) -> int:
	return maxi(0, deadline_ms - now) if active else 0


func tick(now: int) -> bool:
	if active and now >= deadline_ms:
		active = false
		for peer_id in orders:
			orders[peer_id].finish()
		return true
	return false


func remove_player(peer_id: int) -> void:
	orders.erase(peer_id)


func evaluate_position(peer_id: int, position: Vector3, pickups: Dictionary, checkouts: Array[Vector3], loading: Vector3, dropoff: Vector3, now: int, basket: Vector3 = Vector3.INF, reverse: Dictionary = {}) -> bool:
	tick(now)
	if not active or not orders.has(peer_id) or not position.is_finite():
		return false
	var order = orders[peer_id]
	var changed: bool = false
	if order.phase == Order.Phase.DELIVERY:
		return order.load_vehicle() if _near(position, loading, DELIVERY_RADIUS) else false
	if order.phase == Order.Phase.DRIVING:
		return order.deliver() > 0 if _near(position, dropoff, DELIVERY_RADIUS) else false

	# Only the host supplies this position, from the attached collision shape.
	# Basket contact can collect groceries but never bypass a payment stage.
	var basket_in_reach := basket.is_finite() and position.distance_squared_to(basket) <= 1.25 * 1.25
	for item in order.required:
		if order.collected.has(item) or not pickups.has(item):
			continue
		for face in [pickups, reverse]:
			if not face.has(item):
				continue
			var target: Vector3 = face[item]
			if _near(position, target, PICKUP_RADIUS) or (basket_in_reach and _near(basket, target, PICKUP_RADIUS)):
				changed = order.collect(item) or changed
				break

	for target in checkouts:
		if _near(position, target, CHECKOUT_RADIUS):
			changed = order.checkout() or changed
			break
	return changed


func snapshot(now: int) -> Dictionary:
	var players: Dictionary = {}
	for peer_id in orders:
		var order = orders[peer_id]
		players[peer_id] = {
			"required": order.required.duplicate(),
			"collected": order.collected.keys(),
			"phase": int(order.phase),
			"earnings": order.earnings,
			"completed_orders": order.completed_orders,
			"delivered_items": order.delivered_items
		}
	return {"active": active, "remaining_ms": remaining_ms(now), "players": players}


func standings() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for peer_id in orders:
		var order = orders[peer_id]
		rows.append({"peer_id": int(peer_id), "earnings": order.earnings, "orders": order.completed_orders})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["earnings"]) == int(b["earnings"]):
			return int(a["peer_id"]) < int(b["peer_id"])
		return int(a["earnings"]) > int(b["earnings"])
	)
	# Equal earnings are a shared place, not an arbitrary peer-ID tiebreaker.
	var last_score: int = -1
	var place: int = 0
	for i in range(rows.size()):
		if int(rows[i]["earnings"]) != last_score:
			place = i + 1
			last_score = int(rows[i]["earnings"])
		rows[i]["place"] = place
	return rows


static func _near(a: Vector3, b: Vector3, radius: float) -> bool:
	if absf(a.y - b.y) > 1.35:
		return false
	return Vector2(a.x - b.x, a.z - b.z).length_squared() <= radius * radius
