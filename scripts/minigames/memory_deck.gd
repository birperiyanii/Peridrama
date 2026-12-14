class_name MemoryDeck
extends RefCounted
## Hafıza Kartları oyununun mantığı (görünümden bağımsız, testlenebilir).
## flip(i): "first" (ilk kart açıldı) | "match" (eş bulundu) | "miss" (eş değil; iki kart
## kapanmalı) | "ignored" (geçersiz: açık kart, eşleşmiş kart ya da kapanması beklenen çift).

var cards: Array = []        # her kartın simge kimliği
var matched: Array = []      # bool
var open: Array = []         # şu an açık (eşleşmemiş) kartların indeksleri
var moves: int = 0
var pairs: int = 0


func _init(icons: Array, p_pairs: int, rng: RandomNumberGenerator) -> void:
	pairs = mini(p_pairs, icons.size())
	var pool: Array = icons.duplicate()
	# Simgeleri karıştırıp ilk "pairs" tanesini al, her birinden iki kart.
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	for k in pairs:
		cards.append(pool[k])
		cards.append(pool[k])
	for i in range(cards.size() - 1, 0, -1):
		var j2: int = rng.randi_range(0, i)
		var t2: Variant = cards[i]
		cards[i] = cards[j2]
		cards[j2] = t2
	for i in cards.size():
		matched.append(false)


func flip(i: int) -> String:
	if i < 0 or i >= cards.size() or matched[i] or open.has(i) or open.size() >= 2:
		return "ignored"
	open.append(i)
	if open.size() == 1:
		return "first"
	moves += 1
	var a: int = int(open[0])
	var b: int = int(open[1])
	if cards[a] == cards[b]:
		matched[a] = true
		matched[b] = true
		open.clear()
		return "match"
	return "miss"


## Eşleşmeyen iki kart kapanır.
func hide_open() -> void:
	open.clear()


func matched_pairs() -> int:
	var n: int = 0
	for m in matched:
		if m:
			n += 1
	return n / 2


func is_complete() -> bool:
	return matched_pairs() == pairs


## Puan: az hamle ve kısa süre daha çok puan. En az 10 puan (başarısızlık cezalandırılmaz).
func score(seconds: float) -> int:
	var extra: int = maxi(0, moves - pairs)
	var time_bonus: int = maxi(0, 20 - int(seconds / 4.0))
	return clampi(100 - 5 * extra + time_bonus, 10, 120)
