extends Node3D

const Blaster = preload("res://game/blaster.gd")
var _fire := false
const Branch = preload("res://store/branch.gd")
var branch := Branch.new()
const Crew = preload("res://store/stock_crew.gd")
const RaceHud = preload("res://ui/race_hud.gd")
var race_hud := RaceHud.new()
const Rules = preload("res://game/round_rules.gd")
const InventoryVisual = preload("res://store/cart_inventory_visual.gd")
const StoreVariation = preload("res://store/store_variation.gd")

## Reuse the existing level/player without changing the legacy prototype's spawn.
@onready var player: CharacterBody3D = $Level/tmpPlayer
@onready var spawn_point: Marker3D = $PlayerSpawn
@onready var round_manager: Node = $RoundManager
var _vehicle_active: bool = false


func _ready() -> void:
	# Root _ready runs before the round manager's deferred list selection.
	var mode: int = Rules.valid_mode(int(get_tree().get_meta(Rules.MODE_META, Rules.DEFAULT_MODE)))
	round_manager.set("number_of_items", Rules.item_count(mode))
	round_manager.set("record_mode", mode)
	var timed: bool = not bool(get_tree().get_meta(Rules.PRACTICE_META, false))
	round_manager.set("timed_match", timed)
	round_manager.rally = bool(get_tree().get_meta("van_rally",false))
	if round_manager.rally:
		round_manager.record_mode = -1
	if timed:
		Crew.install($Shoppers)
		var variation: Node3D = StoreVariation.new()
		variation.name = "StoreVariation"
		add_child(variation)
		variation.call("configure", $StoreStock)
		variation.call("apply", Time.get_ticks_usec())
	branch.name = "Branch"
	add_child(branch)
	branch.build($DuckeesStoreLayout, $StoreStock, int(get_tree().get_meta("branch", 0)), timed)
	var pickups := {}
	for spot in $StoreStock/Pickups.get_children():
		pickups[spot.get("item_id")] = spot
	race_hud.name = "RaceHud"
	$HUD.add_child(race_hud)
	race_hud.bind_level(self, player, pickups, not timed)
	round_manager.connect("hud_updated", race_hud.refresh)
	round_manager.connect("shopping_list_changed", _queue_vehicle_sync)
	player.global_transform = spawn_point.global_transform
	player.velocity = Vector3.ZERO
	var cart: Node = player.get_node_or_null("CarriageArm/CarriageBody")
	if cart != null and cart.has_method("reset_to_player"):
		cart.reset_to_player()
		var display: Node3D = InventoryVisual.new()
		display.name = "InventoryDisplay"
		cart.add_child(display)
		display.call("bind_round", round_manager)


func _queue_vehicle_sync() -> void:
	call_deferred("_sync_vehicle")


func _sync_vehicle() -> void:
	var active: bool = bool(round_manager.get("driving_delivery"))
	if active and _vehicle_active and round_manager.rally and $DeliveryBay.active_stop != round_manager.completed_orders:
		race_hud.finish_drive(not $DeliveryBay.rival_done)
		$DeliveryBay.end_run()
		_vehicle_active = false
	if active == _vehicle_active:
		return
	_vehicle_active = active
	if active:
		$DeliveryBay.begin_run(round_manager.completed_orders, player)
		player.global_position = $DeliveryBay/Delivery.global_position + Vector3(0, 0, 1.1)
		player.rotation.y = PI
		player.velocity = Vector3.ZERO
	else:
		race_hud.finish_drive(not $DeliveryBay.rival_done)
		$DeliveryBay.end_run()
		player.global_transform = spawn_point.global_transform
	player.call("set_delivery_driving", active)


func _unhandled_input(event: InputEvent) -> void:
	if Blaster.pressed(event) and not _vehicle_active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_fire = true
		get_viewport().set_input_as_handled()
	elif _vehicle_active and event.is_action_pressed("use_item") and not event.is_echo():
		$DeliveryBay.drop(player)
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if not _fire:
		return
	_fire = false
	var gun: Blaster = player.shopper_view.blaster
	if round_manager.driving_delivery or round_manager.finished or gun.remaining > 0:
		return
	var shot := gun.trace(player,$Shoppers)
	var message := "Miss"
	if shot.worker >= 0:
		var npc := $Shoppers.get_child(shot.worker)
		message = "Lane clear!" if npc.quack(Blaster.STAFF_SECONDS) else "Protected"
	gun.play_shot(shot.point,message)
