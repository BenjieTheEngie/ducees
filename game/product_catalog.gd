extends RefCounted

## The original-asset store catalog. Product meshes are visual-only, while
## pickup triggers and round state are owned by the gameplay scene.
const MODELS: Dictionary = {
	&"Cereal": "res://assets/products/cereal.tscn",
	&"Oats": "res://assets/products/oats.tscn",
	&"Pasta": "res://assets/products/pasta.tscn",
	&"Rice": "res://assets/products/rice.tscn",
	&"Soup": "res://assets/products/soup.tscn",
	&"Beans": "res://assets/products/beans.tscn",
	&"Soda": "res://assets/products/soda.tscn",
	&"Juice": "res://assets/products/juice.tscn",
	&"Cookies": "res://assets/products/cookies.tscn",
	&"Crackers": "res://assets/products/crackers.tscn",
	&"Chips": "res://assets/products/chips.tscn",
	&"Popcorn": "res://assets/products/popcorn.tscn",
	&"Flour": "res://assets/products/flour.tscn",
	&"Sugar": "res://assets/products/sugar.tscn",
	&"Coffee": "res://assets/products/coffee.tscn",
	&"Tea": "res://assets/products/tea.tscn",
	&"Milk": "res://assets/products/milk.tscn",
	&"Eggs": "res://assets/products/eggs.tscn",
	&"Butter": "res://assets/products/butter.tscn",
	&"Yogurt": "res://assets/products/yogurt.tscn",
	&"Bread": "res://assets/products/bread.tscn",
	&"Apples": "res://assets/products/apples.tscn",
	&"Bananas": "res://assets/products/bananas.tscn",
	&"Cheese": "res://assets/products/cheese.tscn"
}
const LOCATIONS: Dictionary = {
	&"Cereal": "A1",
	&"Oats": "A1",
	&"Pasta": "A2",
	&"Rice": "A2",
	&"Soup": "A3",
	&"Beans": "A3",
	&"Soda": "A4",
	&"Juice": "A4",
	&"Cookies": "B1",
	&"Crackers": "B1",
	&"Chips": "B2",
	&"Popcorn": "B2",
	&"Flour": "B3",
	&"Sugar": "B3",
	&"Coffee": "B4",
	&"Tea": "B4",
	&"Milk": "Fridge / freezer",
	&"Eggs": "Fridge / freezer",
	&"Butter": "Fridge / freezer",
	&"Yogurt": "Fridge / freezer",
	&"Bread": "Bakery",
	&"Apples": "Produce",
	&"Bananas": "Produce",
	&"Cheese": "Deli"
}


static func model_path(item_id: StringName) -> String:
	return str(MODELS.get(item_id, ""))


static func location_hint(item_id: StringName) -> String:
	return str(LOCATIONS.get(item_id, ""))


static func product_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id in MODELS:
		ids.append(StringName(item_id))
	return ids
