class_name ActivityDB
extends RefCounted
## Aktivite tanımlarına (data/configurations/activities.json) erişim.


static func all() -> Dictionary:
	return PConfig.activities().get("activities", {})


static func ids() -> Array:
	return all().keys()


static func get_def(id: String) -> Dictionary:
	return all().get(id, {})


static func label(id: String) -> String:
	return str(get_def(id).get("label", id))


## Yalnızca oyuncunun başlatabildiği etkinlik mi? (ör. birlikte mini oyun) Karakter kendi seçmez.
static func player_only(id: String) -> bool:
	return bool(get_def(id).get("player_only", false))


## Oyuncunun önerebileceği aktiviteler.
static func suggestable() -> Array:
	var out: Array = []
	for id in ids():
		if bool(get_def(id).get("suggestable", true)):
			out.append(id)
	return out


## Kişilik eksenlerinin aktiviteye yakınlığı (toplam ağırlıklı değer).
static func affinity(c: CharacterData, id: String) -> float:
	var weights: Dictionary = get_def(id).get("affinity", {})
	var total: float = 0.0
	for axis in weights.keys():
		total += float(c.personality.get(axis, 0.0)) * float(weights[axis])
	return total


## Aktivitenin giderdiği ihtiyaçların en yüksek ağırlıklı aciliyeti (0..~1.2).
static func driver_urgency(c: CharacterData, id: String) -> float:
	var drivers: Dictionary = get_def(id).get("drivers", {})
	var best: float = 0.0
	for need_id in drivers.keys():
		var u: float = NeedsSystem.urgency(float(c.needs.get(need_id, 100.0))) * float(drivers[need_id])
		best = maxf(best, u)
	return best


## Yaş uygun mu? (ör. bebek telefonla konuşmaz, kitap okumaz)
static func age_ok(id: String, age: float) -> bool:
	var d: Dictionary = get_def(id)
	if d.has("min_age") and age < float(d["min_age"]):
		return false
	if d.has("max_age") and age >= float(d["max_age"]):
		return false
	return true


## Aktivite şu an yapılabilir mi? (örn. yorgun değilken uyumak, yaşa uygunluk)
static func is_eligible(c: CharacterData, id: String) -> bool:
	if not age_ok(id, c.age_cache):
		return false
	var def: Dictionary = get_def(id)
	if def.has("requires_pet") and not PetSim.matches(c, def["requires_pet"]):
		return false
	if bool(def.get("only_if_sick", false)) and not HealthSystem.is_sick(c):
		return false
	if def.has("requires_social") and not Social.matches(c, def["requires_social"]):
		return false
	if HealthSystem.blocks(c, id):
		return false
	var limits: Dictionary = def.get("only_if_below", {})
	for need_id in limits.keys():
		if float(c.needs.get(need_id, 100.0)) > float(limits[need_id]):
			return false
	return true
