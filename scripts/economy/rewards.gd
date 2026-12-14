class_name Rewards
extends RefCounted
## Oyuncunun kazanç kuralları (economy.json → rewards). Hiçbiri zorunlu değildir; kaçırılan ödül cezası yok.


static func cfg() -> Dictionary:
	return PConfig.load_json("res://data/configurations/economy.json").get("rewards", {})


static func amounts(key: String) -> Dictionary:
	var r: Dictionary = cfg().get(key, {}).duplicate()
	r.erase("cooldown_sec")
	return r


## Günlük hediye: o gün henüz alınmadıysa verir ve verdiğini döndürür.
static func daily_gift(c: CharacterData, now_unix: float) -> Dictionary:
	var key: String = LifeClock.local_date_key(now_unix)
	if c.last_gift_day == key:
		return {}
	c.last_gift_day = key
	var r: Dictionary = amounts("daily_gift")
	Wallet.add(c, r)
	return r
