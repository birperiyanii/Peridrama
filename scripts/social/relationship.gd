class_name Relationship
extends RefCounted
## Bir ilişkinin TEK yönü: sahibinin karşı tarafa bakışı. İlişkiler iki taraflıdır;
## karşı taraf kendi kaydında kendi bakışını ayrıca tutar (biri sever, diğeri güvenmeyebilir).
##
## NPC, yerel oyuncu ve çevrimiçi ikinci oyuncunun karakteri AYNI yapıyı kullanır.
## Bir karakterin aynı anda birden fazla ilişkisi olabilir. Karar (2026-12-14):
## Birlikte Yaşam'da ikinci oyuncu katıldığında mevcut NPC ilişkileri korunur, ikinci oyuncu
## ayrı bir ilişki olarak eklenir; hiçbiri diğerinin yerini almaz. NPC bu duruma kendi
## kişiliğine göre (ör. kıskançlık boyutu) tepki verir.
##
## Boyutlar 0..1 aralığındadır ve tek bir "ilişki puanına" indirgenmez.

const KIND_PLAYER := "player"          # karakteri izleyen yerel oyuncu
const KIND_NPC := "npc"                # bilgisayarın yönettiği karakter
const KIND_REMOTE := "remote_player"   # çevrimiçi ikinci oyuncunun karakteri
const KIND_PET := "pet"                # evcil hayvan (karakterin ona bakışı)

const DIMENSIONS: Array[String] = [
	"trust",                # güven
	"affection",            # sevgi
	"attachment",           # bağlılık
	"closeness",            # yakınlık
	"longing",              # özlem
	"jealousy",             # kıskançlık
	"respect",              # saygı
	"admiration",           # hayranlık
	"resentment",           # kırgınlık
	"romantic_attraction",  # romantik çekim
	"familiarity",          # alışkanlık / tanışıklık
	"annoyance",            # kısa süreli rahatsızlık (ör. ısrar)
]


static func create(other_id: String, kind: String, now_unix: float, initial: Dictionary = {}) -> Dictionary:
	var dims: Dictionary = {}
	for d in DIMENSIONS:
		dims[d] = clampf(float(initial.get(d, 0.0)), 0.0, 1.0)
	return {
		"other_id": other_id,
		"kind": kind,
		"roles": [],          # ör. "friend", "partner", "roommate" — birden fazla olabilir
		"since": now_unix,
		"dims": dims,
	}


## Eksik alanları tamamlar (eski kayıtlar ve yeni eklenen boyutlar için).
static func normalize(rel: Dictionary, other_id: String) -> Dictionary:
	if not rel.has("other_id"):
		rel["other_id"] = other_id
	if not rel.has("kind"):
		rel["kind"] = KIND_NPC
	if not rel.has("roles"):
		rel["roles"] = []
	if not rel.has("since"):
		rel["since"] = 0.0
	if not rel.has("dims") or not (rel["dims"] is Dictionary):
		rel["dims"] = {}
	for d in DIMENSIONS:
		if not rel["dims"].has(d):
			rel["dims"][d] = 0.0
	return rel


static func get_dim(rel: Dictionary, dim: String) -> float:
	return float(rel.get("dims", {}).get(dim, 0.0))


static func add(rel: Dictionary, dim: String, amount: float) -> void:
	var dims: Dictionary = rel["dims"]
	dims[dim] = clampf(float(dims.get(dim, 0.0)) + amount, 0.0, 1.0)


static func set_dim(rel: Dictionary, dim: String, value: float) -> void:
	rel["dims"][dim] = clampf(value, 0.0, 1.0)


static func has_role(rel: Dictionary, role: String) -> bool:
	return (rel.get("roles", []) as Array).has(role)


static func add_role(rel: Dictionary, role: String) -> void:
	if not has_role(rel, role):
		(rel["roles"] as Array).append(role)
