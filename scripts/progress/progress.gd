class_name Progress
extends RefCounted
## İlerleme sayaçları ve koleksiyonlar. İlerleme yalnızca seviye puanı değildir: yaşanan
## etkinlikler, keşifler, beceriler, koleksiyonlar ve anılar birlikte sayılır.
## Ham sayaçlar c.stats içinde, koleksiyon kayıtları c.collection içinde tutulur.
## Türetilmiş değerler (ör. gardırop sayısı) stat() içinde hesaplanır; ayrıca saklanmaz.


static func bump(c: CharacterData, key: String, amount: int = 1) -> void:
	c.stats[key] = int(c.stats.get(key, 0)) + amount


static func set_max(c: CharacterData, key: String, value: int) -> void:
	if value > int(c.stats.get(key, 0)):
		c.stats[key] = value


static func collect(c: CharacterData, group: String, id: String) -> bool:
	var list: Array = c.collection.get(group, [])
	if list.has(id):
		return false
	list.append(id)
	c.collection[group] = list
	return true


static func collected(c: CharacterData, group: String) -> Array:
	return c.collection.get(group, [])


## Başarım koşullarında kullanılan değer (ham sayaç ya da türetilmiş).
static func stat(c: CharacterData, key: String) -> int:
	match key:
		"wardrobe_count":
			return c.wardrobe.size()
		"weather_count":
			var n: int = 0
			for w in collected(c, "weather"):
				if str(w) != "rainbow":
					n += 1
			return n
		"foods_count":
			return collected(c, "foods").size()
		"rooms_count":
			return collected(c, "rooms").size()
		"journal_pages":
			return maxi(int(c.stats.get("journal_pages", 0)), c.journal.size())
		"bond_trust_pct":
			return int(round(100.0 * float(c.bond().get("trust", 0.0))))
		"skill_max_pct":
			var best: float = 0.0
			for s in c.skills.keys():
				best = maxf(best, float(c.skills[s]))
			return int(round(100.0 * best))
		"pets":
			return maxi(int(c.stats.get("pets", 0)), c.pets.size())
	return int(c.stats.get(key, 0))


static func add_skill(c: CharacterData, skill: String, amount: float) -> void:
	if skill == "":
		return
	c.skills[skill] = clampf(float(c.skills.get(skill, 0.0)) + amount, 0.0, 1.0)
