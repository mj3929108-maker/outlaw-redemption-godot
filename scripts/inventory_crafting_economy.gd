extends Node
## Inventory Bags, Resource Gathering, Crafting Recipes & Economy Shop (خلاص الخارجين عن القانون)

signal inventory_changed(items: Dictionary)
signal currency_changed(balance: int)
signal item_crafted(recipe_id: String, output_item: String)

@export var max_slots: int = 24
@export var currency: int = 50

var items: Dictionary = {
	"water_bottle": 3,
	"medkit": 2,
	"seeds_wheat": 10,
	"wood": 8,
	"scrap_metal": 6,
}

var recipes: Array[Dictionary] = [
	{ "id": "bandage", "output": "medkit", "cost": { "wood": 1, "water_bottle": 1 }, "label_ar": "ضمادة طبية" },
	{ "id": "crate_tool", "output": "repair_kit", "cost": { "wood": 2, "scrap_metal": 2 }, "label_ar": "عدة إصلاح" },
	{ "id": "crop_bundle", "output": "food_pack", "cost": { "seeds_wheat": 3, "water_bottle": 1 }, "label_ar": "حزمة غذاء" },
]

func add_item(item_id: String, amount: int = 1) -> bool:
	if not items.has(item_id) and items.size() >= max_slots:
		return false
	items[item_id] = int(items.get(item_id, 0)) + maxi(1, amount)
	inventory_changed.emit(items)
	return true

func remove_item(item_id: String, amount: int = 1) -> bool:
	var cur := int(items.get(item_id, 0))
	if cur < amount:
		return false
	var next := cur - amount
	if next <= 0:
		items.erase(item_id)
	else:
		items[item_id] = next
	inventory_changed.emit(items)
	return true

func craft_recipe(recipe_id: String) -> bool:
	for r in recipes:
		if str(r.get("id", "")) != recipe_id:
			continue
		var cost: Dictionary = r.get("cost", {})
		for k in cost.keys():
			if int(items.get(k, 0)) < int(cost[k]):
				return false
		for k in cost.keys():
			remove_item(str(k), int(cost[k]))
		var out_id := str(r.get("output", "item"))
		add_item(out_id, 1)
		item_crafted.emit(recipe_id, out_id)
		return true
	return false

func buy_item(item_id: String, price: int, qty: int = 1) -> bool:
	var total := maxi(0, price * qty)
	if currency < total:
		return false
	currency -= total
	add_item(item_id, qty)
	currency_changed.emit(currency)
	return true

func sell_item(item_id: String, unit_price: int, qty: int = 1) -> bool:
	if not remove_item(item_id, qty):
		return false
	currency += maxi(0, unit_price * qty)
	currency_changed.emit(currency)
	return true
