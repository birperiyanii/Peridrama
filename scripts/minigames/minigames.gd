class_name MiniGames
extends RefCounted
## Mini oyun kuralları (data/configurations/minigames.json): ödül, en iyi skor, beceri gelişimi,
## yaşa ve mevsime göre tema. Oyunların kendisi scripts/ui/minigames altında; bu sınıf
## sahneye bağımlı değildir.
##
## İlkeler: kolay öğrenilir, ceza yoktur (0 puan da en az ödülü verir), günlük oyun zorunlu değildir.

const PATH := "res://data/configurations/minigames.json"


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func games() -> Array:
	return cfg().get("games", [])


static func game_def(id: String) -> Dictionary:
	for g in games():
		if str(g["id"]) == id:
			return g
	return {}


static func category_info(cat: String) -> Dictionary:
	return cfg().get("categories", {}).get(cat, {})


static func best(c: CharacterData, id: String) -> int:
	return int(c.minigames.get(id, {}).get("best", 0))


static func plays(c: CharacterData, id: String) -> int:
	return int(c.minigames.get(id, {}).get("plays", 0))


## Oyunun yaşa ve mevsime göre düşen eşyaları (simge kimlikleri).
static func theme_items(game_id: String, stage: String, season: String) -> Array:
	if game_id == "season_fest":
		return cfg().get("seasons", {}).get(season, ["mg_flower"])
	return cfg().get("themes", {}).get(stage, cfg().get("themes", {}).get("childhood", ["item_apple"]))


static func icon_path(item: String) -> String:
	if item.begins_with("mg_"):
		return "res://assets/minigames/%s.svg" % item
	return "res://assets/items/%s.svg" % item


## Puana göre ödül. 0 puan bile en az ödülü verir; günün ilk oyunu (her oyun için) +1 Altın.
static func reward_for(c: CharacterData, game_id: String, score: int, now_unix: float) -> Dictionary:
	var r: Dictionary = PConfig.load_json("res://data/configurations/economy.json").get("rewards", {}).get("minigame", {})
	var bonus: float = float(game_def(game_id).get("bonus", 1.0))
	var silver: int = int(clampf(
		float(r.get("min_silver", 3)) + float(score) * float(r.get("silver_per_point", 0.5)) * bonus,
		float(r.get("min_silver", 3)), float(r.get("max_silver", 40)) * bonus))
	var out: Dictionary = {"silver": silver}
	var key: String = LifeClock.local_date_key(now_unix)
	if str(c.minigames.get(game_id, {}).get("last_day", "")) != key:
		out["gold"] = int(r.get("daily_first_gold", 1))
	return out


## Sonucu kaydeder: en iyi skor, oynama sayısı, beceri, sayaçlar. Ödülü döndürür (cüzdana eklemez).
static func record(c: CharacterData, game_id: String, score: int, now_unix: float) -> Dictionary:
	var reward: Dictionary = reward_for(c, game_id, score, now_unix)
	var entry: Dictionary = c.minigames.get(game_id, {"best": 0, "plays": 0, "last_day": ""})
	var new_best: bool = score > int(entry.get("best", 0))
	entry["best"] = maxi(int(entry.get("best", 0)), score)
	entry["plays"] = int(entry.get("plays", 0)) + 1
	entry["last_day"] = LifeClock.local_date_key(now_unix)
	c.minigames[game_id] = entry
	Progress.bump(c, "mg_plays")
	Progress.set_max(c, "mg_%s_best" % game_id, score)
	var skill: String = str(game_def(game_id).get("skill", ""))
	# Beceri yavaş gelişir; iyi oyun biraz daha fazla katkı verir.
	Progress.add_skill(c, skill, float(cfg().get("skill_per_game", 0.03)) * (0.6 + minf(1.0, float(score) / 40.0) * 0.8))
	reward["new_best"] = new_best
	return reward


## Birlikte oyun teklifine karakterin cevabı: "accepted" | "sleeping" | "tired" | "refused" | "postponed" | "undecided".
## Karar, öneri sisteminin aynısıyla verilir (play_together etkinliği).
static func ask_character(c: CharacterData, sim: SimEngine, now_unix: float) -> String:
	if RoomActivity.is_sleeping(c.current_activity):
		return "sleeping"
	if float(c.needs.get("energy", 100.0)) < 15.0:
		return "tired"
	return sim.suggest("play_together", now_unix)


## Oyun bitince karakterin ihtiyaçları, duygusu, oyuncuyla bağı ve anısı.
static func apply_to_character(c: CharacterData, game_id: String, score: int, together: bool, now_unix: float) -> Dictionary:
	var joy: float = clampf(0.3 + float(score) / 60.0, 0.3, 1.0)
	NeedsSystem.apply_effects(c, {"fun": 25.0 * joy, "social": (15.0 if together else 5.0) * joy, "energy": -4.0})
	EmotionSystem.impulse(c, "happiness", 0.12 * joy)
	EmotionSystem.impulse(c, "boredom", -0.25)
	if together:
		var rel: Dictionary = c.player_relationship()
		Relationship.add(rel, "affection", 0.02 * joy)
		Relationship.add(rel, "familiarity", 0.01)
		Relationship.add(rel, "closeness", 0.015 * joy)
	if c.current_activity == "play_together":
		c.activity_remaining = 0.0
	return MemorySystem.add(c, "minigame", game_id, 0.2 + 0.5 * joy, 0.4 + 0.3 * joy, now_unix)
