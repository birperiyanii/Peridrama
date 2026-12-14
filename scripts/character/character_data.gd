class_name CharacterData
extends RefCounted
## Karakterin tüm verisi. Üç grup ayrı düşünülür:
##  - kalıcı:   id, ad, doğum zamanı, görünüş
##  - gelişen:  kişilik, alışkanlıklar, ilişkiler, hafıza, günlük
##  - anlık:    ihtiyaçlar, duygular, istekler, şu anki aktivite
## Kişilik değerleri -1..+1 eksenlerdir (örn. extraversion: -1 içe dönük, +1 dışa dönük).
## İlişkiler: other_id -> Relationship sözlüğü. Oyuncuyla bağ da bir ilişkidir (PLAYER_ID).
##
## Sürüm geçmişi: v1 = tek "player_bond" sözlüğü; v2 = "relationships" koleksiyonu.

const DATA_VERSION := 2
const PLAYER_ID := "player:local"

const PERSONALITY_AXES: Array[String] = [
	"extraversion", "sensitivity", "patience", "spontaneity", "warmth", "curiosity",
	"decisiveness", "courage", "orderliness", "thrift", "talkativeness", "independence",
]

# --- kalıcı ---
var id: String = ""
var display_name: String = ""
var mode: String = "classic"
var birth_unix: float = 0.0
var life_total_days: float = 30.0
var appearance: Dictionary = {}

# --- gelişen ---
var personality: Dictionary = {}
var habits: Dictionary = {}
var relationships: Dictionary = {}
var memories: Array = []
var journal: Array = []
var next_memory_id: int = 1
var last_journal_unix: float = 0.0
var last_day_key: String = ""

# --- anlık ---
var needs: Dictionary = {}
var emotions: Dictionary = {}
var desires: Array = []
var current_activity: String = ""
var activity_remaining: float = 0.0
var activity_total: float = 0.0
var last_activity: String = ""
var last_saved_unix: float = 0.0


static func create_new(
	p_name: String,
	p_appearance: Dictionary,
	tendencies: Dictionary,
	now_unix: float,
	seed_value: int
) -> CharacterData:
	var c := CharacterData.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	c.id = "char_%d_%08x" % [int(now_unix), rng.randi()]
	c.display_name = p_name.strip_edges()
	if c.display_name == "":
		c.display_name = "Adsız"
	c.birth_unix = now_unix
	c.appearance = p_appearance.duplicate(true)
	for axis in PERSONALITY_AXES:
		var base: float = clampf(rng.randfn(0.0, 0.35), -1.0, 1.0)
		if tendencies.has(axis):
			# Oyuncunun seçtiği eğilim başlangıcı etkiler ama kaderi belirlemez.
			base = clampf(0.6 * float(tendencies[axis]) + 0.4 * base, -1.0, 1.0)
		c.personality[axis] = base
	c.needs = NeedsSystem.initial_needs()
	c.emotions = EmotionSystem.initial_emotions()
	c.relationships[PLAYER_ID] = Relationship.create(
		PLAYER_ID, Relationship.KIND_PLAYER, now_unix,
		{"trust": 0.3, "affection": 0.3, "attachment": 0.1})
	c.last_saved_unix = now_unix
	c.last_journal_unix = now_unix
	c.last_day_key = LifeClock.local_date_key(now_unix)
	return c


func age_years(now_unix: float) -> float:
	return LifeClock.age_years(birth_unix, now_unix, life_total_days)


func stage(now_unix: float) -> String:
	return LifeClock.stage_for_age(age_years(now_unix))


## Karşı tarafla ilişkiyi döndürür; yoksa oluşturur. Mevcut ilişkilere dokunmaz.
func relationship_with(other_id: String, kind: String, now_unix: float) -> Dictionary:
	if not relationships.has(other_id):
		relationships[other_id] = Relationship.create(other_id, kind, now_unix)
	return relationships[other_id]


## Yerel oyuncuyla ilişki.
func player_relationship() -> Dictionary:
	return relationship_with(PLAYER_ID, Relationship.KIND_PLAYER, birth_unix)


## Yerel oyuncuyla ilişkinin boyutları (trust, affection, annoyance...). Referans döner.
func bond() -> Dictionary:
	return player_relationship()["dims"]


func relationships_of_kind(kind: String) -> Array:
	var out: Array = []
	for other_id in relationships.keys():
		if str(relationships[other_id].get("kind", "")) == kind:
			out.append(relationships[other_id])
	return out


func to_dict() -> Dictionary:
	return {
		"data_version": DATA_VERSION,
		"id": id,
		"display_name": display_name,
		"mode": mode,
		"birth_unix": birth_unix,
		"life_total_days": life_total_days,
		"appearance": appearance,
		"personality": personality,
		"habits": habits,
		"relationships": relationships,
		"memories": memories,
		"journal": journal,
		"next_memory_id": next_memory_id,
		"last_journal_unix": last_journal_unix,
		"last_day_key": last_day_key,
		"needs": needs,
		"emotions": emotions,
		"desires": desires,
		"current_activity": current_activity,
		"activity_remaining": activity_remaining,
		"activity_total": activity_total,
		"last_activity": last_activity,
		"last_saved_unix": last_saved_unix,
	}


static func from_dict(d: Dictionary) -> CharacterData:
	var c := CharacterData.new()
	c.id = str(d.get("id", ""))
	c.display_name = str(d.get("display_name", "Adsız"))
	c.mode = str(d.get("mode", "classic"))
	c.birth_unix = float(d.get("birth_unix", 0.0))
	c.life_total_days = float(d.get("life_total_days", 30.0))
	c.appearance = d.get("appearance", {})
	c.personality = d.get("personality", {})
	for axis in PERSONALITY_AXES:
		if not c.personality.has(axis):
			c.personality[axis] = 0.0
	c.habits = d.get("habits", {})
	var rels: Variant = d.get("relationships", {})
	c.relationships = rels if rels is Dictionary else {}
	# v1 -> v2 geçişi: eski tek "player_bond" oyuncu ilişkisine dönüştürülür.
	if not c.relationships.has(PLAYER_ID) and d.get("player_bond", null) is Dictionary:
		c.relationships[PLAYER_ID] = Relationship.create(
			PLAYER_ID, Relationship.KIND_PLAYER, c.birth_unix, d["player_bond"])
	for other_id in c.relationships.keys():
		Relationship.normalize(c.relationships[other_id], str(other_id))
	c.player_relationship()
	c.memories = d.get("memories", [])
	c.journal = d.get("journal", [])
	c.next_memory_id = int(d.get("next_memory_id", c.memories.size() + 1))
	c.last_journal_unix = float(d.get("last_journal_unix", 0.0))
	c.last_day_key = str(d.get("last_day_key", ""))
	c.needs = d.get("needs", NeedsSystem.initial_needs())
	for need_id in NeedsSystem.need_ids():
		if not c.needs.has(need_id):
			c.needs[need_id] = 85.0
	c.emotions = d.get("emotions", EmotionSystem.initial_emotions())
	for emotion_key in EmotionSystem.KEYS:
		if not c.emotions.has(emotion_key):
			c.emotions[emotion_key] = 0.1
	c.desires = d.get("desires", [])
	c.current_activity = str(d.get("current_activity", ""))
	c.activity_remaining = float(d.get("activity_remaining", 0.0))
	c.activity_total = float(d.get("activity_total", 0.0))
	c.last_activity = str(d.get("last_activity", ""))
	c.last_saved_unix = float(d.get("last_saved_unix", 0.0))
	return c
