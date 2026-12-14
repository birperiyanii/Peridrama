class_name Wallet
extends RefCounted
## OYUNCUNUN cüzdanı: Gümüş, Altın, Elmas. Karakterin kendi parası ayrıdır (character.money).
## Elmas gerçek parayla satılmaz; yalnızca oyun içinde (yaşam dönümleri, başarımlar) kazanılır.

const CURRENCIES: Array[String] = ["silver", "gold", "diamond"]
const ICONS: Dictionary = {
	"silver": "res://assets/ui/coin_silver.svg",
	"gold": "res://assets/ui/coin_gold.svg",
	"diamond": "res://assets/ui/coin_diamond.svg",
}
const NAMES: Dictionary = {"silver": "Gümüş", "gold": "Altın", "diamond": "Elmas"}


static func balance(c: CharacterData, currency: String) -> int:
	return int(c.player_wallet.get(currency, 0))


static func add(c: CharacterData, amounts: Dictionary) -> void:
	for cur in amounts.keys():
		if CURRENCIES.has(cur):
			c.player_wallet[cur] = maxi(0, balance(c, cur) + int(amounts[cur]))


static func can_afford(c: CharacterData, price: Dictionary) -> bool:
	for cur in price.keys():
		if balance(c, cur) < int(price[cur]):
			return false
	return true


static func spend(c: CharacterData, price: Dictionary) -> bool:
	if not can_afford(c, price):
		return false
	for cur in price.keys():
		c.player_wallet[cur] = balance(c, cur) - int(price[cur])
	return true


## Gümüş → Altın, Altın → Elmas dönüştürme (oranlar economy.json'da).
static func exchange(c: CharacterData, from: String, count: int = 1) -> bool:
	var ex: Dictionary = PConfig.load_json("res://data/configurations/economy.json").get("exchange", {})
	if from == "silver":
		var need: int = int(ex.get("silver_per_gold", 100)) * count
		if balance(c, "silver") < need:
			return false
		add(c, {"silver": -need, "gold": count})
		return true
	if from == "gold":
		var need2: int = int(ex.get("gold_per_diamond", 100)) * count
		if balance(c, "gold") < need2:
			return false
		add(c, {"gold": -need2, "diamond": count})
		return true
	return false


static func price_text(price: Dictionary) -> String:
	var parts := PackedStringArray()
	for cur in CURRENCIES:
		if int(price.get(cur, 0)) > 0:
			parts.append("%d %s" % [int(price[cur]), str(NAMES[cur])])
	return ", ".join(parts) if not parts.is_empty() else "Ücretsiz"
