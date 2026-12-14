class_name Shop
extends RefCounted
## Satın alma. Sonuç: "ok" | "no_money" | "owned" | "unknown".


static func buy(c: CharacterData, id: String) -> String:
	if not ItemDB.exists(id):
		return "unknown"
	var cat: String = ItemDB.category(id)
	var is_clothing: bool = cat == "clothing" or cat == "accessory"
	if is_clothing and c.wardrobe.has(id):
		return "owned"
	if cat == "decor" and Inventory.count(c, id) > 0:
		return "owned"
	if not Wallet.spend(c, ItemDB.price(id)):
		return "no_money"
	if is_clothing:
		c.wardrobe.append(id)
	else:
		Inventory.add(c, id, 1)
	if cat == "decor":
		Progress.collect(c, "decor", id)
	Progress.bump(c, "bought")
	return "ok"
