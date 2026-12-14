class_name CharacterData
extends RefCounted
## Karakterin tüm verisi. Üç grup ayrı düşünülür:
##  - kalıcı:   id, ad, doğum zamanı, görünüş
##  - gelişen:  kişilik, alışkanlıklar, ilişkiler, hafıza, günlük
##  - anlık:    ihtiyaçlar, duygular, istekler, şu anki aktivite
## Kişilik değerleri -1..+1 eksenlerdir (örn. extraversion: -1 içe dönük, +1 dışa dönük).
## İlişkiler: other_id -> Relationship sözlüğü. Oyuncuyla bağ da bir ilişkidir (PLAYER_ID).
##
## Sürüm geçmişi: v1 = tek "player_bond" sözlüğü; v2 = "relationships" koleksiyonu;
## v3 = mod seçenekleri ve yaşlanmayı durdurma alanları (eksikse varsayılanla dolar);
## v4 = oyuncu cüzdanı, envanter, gardırop, dekor, günlük hediye, yaşam evresi takibi
##      (eski kayıtlar başlangıç cüzdanı ve eşyalarıyla tamamlanır);
## v5 = evcil hayvanlar, sokak hayvanı, ilerleme sayaçları, başarımlar, koleksiyonlar,
##      mini oyun skorları, beceriler (eski kayıtlarda boş başlar, mevcut veri korunur);
## v6 = sağlık durumu (hastalıklar, geçmiş, doğuştan yatkınlıklar), rüyalar, kişilik izi,
##      yaşamın sonu ve hayvan anıları (eski kayıtlarda boş başlar);
## v7 = mahalle (NPC'ler) ve sosyal durum: mesajlar, haberler, misafir, ev arkadaşı
##      (eski kayıtlarda mahalle ilk açılışta oluşturulur).

const DATA_VERSION := 7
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
var mode_options: Dictionary = {}     # ör. {"origin": "adopted"}
var aging_paused: bool = false        # yalnızca Zamansız Yaşam
var paused_since: float = 0.0
var paused_total: float = 0.0         # yaşlanmanın durdurulduğu toplam süre (sn)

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
var age_cache: float = 0.0            # son hesaplanan yaş (uygunluk kontrolleri için)

# --- ekonomi ve eşyalar ---
var player_wallet: Dictionary = {}    # OYUNCUNUN parası: silver/gold/diamond
var money: int = 0                    # karakterin kendi birikimi (iş/harçlık; ayrı ekonomi)
var inventory: Dictionary = {}        # eşya → adet
var wardrobe: Array = []              # sahip olunan kıyafet/aksesuarlar
var decor: Dictionary = {}            # oda → {yuva: eşya}
var last_gift_day: String = ""
var last_stage: String = ""

# --- evcil hayvanlar, ilerleme, mini oyunlar
var pets: Array = []                  # PetSim sözlükleri
var stray: Dictionary = {}            # bahçeye gelen sahipsiz hayvan (güven kazanılıyor)
var stats: Dictionary = {}            # ilerleme sayaçları (Progress)
var achievements: Dictionary = {}     # başarım → açıldığı zaman
var collection: Dictionary = {}       # koleksiyon grubu → kimlikler
var minigames: Dictionary = {}        # oyun → {best, plays, last_day}
var skills: Dictionary = {}           # beceri → 0..1 (mini oyunlar; ileride okul ve iş)

# --- sağlık, rüyalar, yaşamın sonu
var health_state: Dictionary = {}     # HealthSystem: conditions, history, traits, sayaçlar
var dreams: Array = []                # rüya günlüğü
var personality_log: Dictionary = {}  # öz değerlendirme için kişilik anlık görüntüsü ve tarihi
var life_end: Dictionary = {}         # LifeEnd: son dönem ve veda
var pet_memorial: Array = []          # aramızdan ayrılan hayvanlar

# --- sosyal hayat
var npcs: Array = []                  # Social: mahalledeki NPC'ler (kendi bakışları "view" içinde)
var social: Dictionary = {}           # mesajlar, mahalle haberleri, misafir, ev arkadaşı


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
	c.apply_economy_defaults()
	for key in ["hair_style", "shirt", "pattern", "accessory"]:
		if not c.appearance.has(key):
			c.appearance[key] = {"hair_style": "short", "shirt": "shirt_coral", "pattern": "", "accessory": ""}[key]
	c.last_day_key = LifeClock.local_date_key(now_unix)
	HealthSystem.assign_traits(c)
	c.health_state["last_brush"] = now_unix
	return c


## Yaş hesabında kullanılan saat: yaşlanmanın durdurulduğu süreler çıkarılır.
func age_clock(now_unix: float) -> float:
	var paused_now: float = (now_unix - paused_since) if aging_paused else 0.0
	return now_unix - paused_total - paused_now


func age_years(now_unix: float) -> float:
	age_cache = LifeClock.age_years(birth_unix, age_clock(now_unix), life_total_days)
	return age_cache


## Başlangıç cüzdanı, eşyalar ve gardırop (yeni karakter ya da eski kayıt geçişi).
func apply_economy_defaults() -> void:
	var econ: Dictionary = PConfig.load_json("res://data/configurations/economy.json")
	if player_wallet.is_empty():
		player_wallet = econ.get("start_wallet", {"silver": 0, "gold": 0, "diamond": 0}).duplicate()
		var items: Dictionary = econ.get("start_items", {})
		for item_id in items.keys():
			inventory[item_id] = int(inventory.get(item_id, 0)) + int(items[item_id])
	for item_id in econ.get("start_wardrobe", []):
		if not wardrobe.has(item_id):
			wardrobe.append(item_id)


## Modun başlangıç koşullarını uygular. Bütün modlar aynı karakter verisini kullanır;
## yalnızca başlangıç koşulu ve izinler değişir.
## options: life_days (30/60/90/…), origin ("biological"/"adopted"), start_age (Zamansız Yaşam).
func setup_mode(p_mode: String, options: Dictionary, now_unix: float) -> void:
	mode = p_mode
	mode_options = options.duplicate(true)
	life_total_days = maxf(1.0, float(options.get("life_days", 30.0)))
	var start_age: float = 0.0
	if mode == "dream_child" and str(options.get("origin", "biological")) == "adopted":
		start_age = float(options.get("start_age", 5.0))
		# Evlat edinilen çocuk oyuncuya hemen güvenmez; bağ zamanla kurulur.
		var dims: Dictionary = bond()
		dims["trust"] = 0.15
		dims["attachment"] = 0.03
		dims["affection"] = 0.15
		MemorySystem.add(self, "activity", "adopted", 0.1, 0.8, now_unix)
	elif mode == "timeless":
		start_age = clampf(float(options.get("start_age", 0.0)), 0.0, 79.0)
	elif mode == "together":
		# Birlikte Yaşam yetişkinlikte başlar (romantik ilişki yalnızca iki yetişkin arasında).
		start_age = clampf(float(options.get("start_age", 24.0)), 18.0, 50.0)
	start_at_age(start_age, now_unix)
	last_stage = stage(now_unix)


## Doğum zamanını, karakter şu anda verilen yaşta olacak şekilde ayarlar.
func start_at_age(age: float, now_unix: float) -> void:
	birth_unix = age_clock(now_unix) - LifeClock.seconds_for_age(age, life_total_days)


func can_change_life_length() -> bool:
	return mode == "timeless"


## Zamansız Yaşam: yaşam süresi değişir, karakterin şimdiki yaşı ve geçmişi korunur;
## evreler yeni süreye göre yeniden hesaplanır.
func change_life_length(days: float, now_unix: float) -> bool:
	if not can_change_life_length():
		return false
	var current_age: float = age_years(now_unix)
	life_total_days = maxf(1.0, days)
	start_at_age(current_age, now_unix)
	return true


## Zamansız Yaşam: yaşlanmayı durdurur ya da yeniden başlatır.
func set_aging_paused(paused: bool, now_unix: float) -> bool:
	if mode != "timeless" or paused == aging_paused:
		return false
	if paused:
		paused_since = now_unix
	else:
		paused_total += now_unix - paused_since
	aging_paused = paused
	return true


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
		"mode_options": mode_options,
		"aging_paused": aging_paused,
		"paused_since": paused_since,
		"paused_total": paused_total,
		"personality": personality,
		"habits": habits,
		"relationships": relationships,
		"player_wallet": player_wallet,
		"money": money,
		"inventory": inventory,
		"wardrobe": wardrobe,
		"decor": decor,
		"last_gift_day": last_gift_day,
		"last_stage": last_stage,
		"pets": pets,
		"stray": stray,
		"stats": stats,
		"achievements": achievements,
		"collection": collection,
		"minigames": minigames,
		"skills": skills,
		"health_state": health_state,
		"dreams": dreams,
		"personality_log": personality_log,
		"life_end": life_end,
		"pet_memorial": pet_memorial,
		"npcs": npcs,
		"social": social,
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
	var opts: Variant = d.get("mode_options", {})
	c.mode_options = opts if opts is Dictionary else {}
	c.aging_paused = bool(d.get("aging_paused", false))
	c.paused_since = float(d.get("paused_since", 0.0))
	c.paused_total = float(d.get("paused_total", 0.0))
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
	var w: Variant = d.get("player_wallet", {})
	c.player_wallet = w if w is Dictionary else {}
	c.money = int(d.get("money", 0))
	var inv: Variant = d.get("inventory", {})
	c.inventory = inv if inv is Dictionary else {}
	for item_id in c.inventory.keys():
		c.inventory[item_id] = int(c.inventory[item_id])
	var wr: Variant = d.get("wardrobe", [])
	c.wardrobe = wr if wr is Array else []
	var dc: Variant = d.get("decor", {})
	c.decor = dc if dc is Dictionary else {}
	c.last_gift_day = str(d.get("last_gift_day", ""))
	c.last_stage = str(d.get("last_stage", ""))
	c.pets = _arr(d, "pets")
	for p in c.pets:
		if not (p is Dictionary) or not p.has("needs"):
			continue
		if not p.has("stats"):
			p["stats"] = {"plays": 0, "feeds": 0, "touches": 0}
	c.stray = _dict(d, "stray")
	c.stats = _dict(d, "stats")
	c.achievements = _dict(d, "achievements")
	c.collection = _dict(d, "collection")
	c.minigames = _dict(d, "minigames")
	c.skills = _dict(d, "skills")
	c.health_state = _dict(d, "health_state")
	c.dreams = _arr(d, "dreams")
	c.personality_log = _dict(d, "personality_log")
	c.life_end = _dict(d, "life_end")
	c.pet_memorial = _arr(d, "pet_memorial")
	c.npcs = _arr(d, "npcs")
	c.social = _dict(d, "social")
	c.apply_economy_defaults()
	HealthSystem.assign_traits(c)
	for key in ["hair_style", "shirt", "pattern", "accessory"]:
		if not c.appearance.has(key):
			c.appearance[key] = {"hair_style": "short", "shirt": "shirt_coral", "pattern": "", "accessory": ""}[key]
	c.age_years(c.last_saved_unix if c.last_saved_unix > 0.0 else c.birth_unix)
	return c


static func _dict(d: Dictionary, key: String) -> Dictionary:
	var v: Variant = d.get(key, {})
	return v if v is Dictionary else {}


static func _arr(d: Dictionary, key: String) -> Array:
	var v: Variant = d.get(key, [])
	return v if v is Array else []
