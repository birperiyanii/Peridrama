class_name MiniGame
extends Control
## Mini oyunların ortak tabanı. Oyun durumu: hazır → oynanıyor → bitti.
## Bütün hareket ve zamanlayıcılar delta ile hesaplanır (kare hızından bağımsız).
## Sık oluşan nesneler (düşen eşyalar, baloncuklar) havuzdan yeniden kullanılır.

signal score_changed(score: int)
signal time_changed(seconds_left: float)
signal finished(score: int)
signal cheer(kind: String)        # karakterin sevinmesi/üzülmesi için ("good", "great", "miss")

var def: Dictionary = {}
var items: Array = []            # tema eşyaları (simge kimlikleri)
var score: int = 0
var time_left: float = 0.0
var running: bool = false


func setup(p_def: Dictionary, p_items: Array) -> void:
	def = p_def
	items = p_items if not p_items.is_empty() else ["item_apple"]


func start() -> void:
	score = 0
	time_left = float(def.get("duration", 40.0))
	running = true
	_reset()
	score_changed.emit(score)
	time_changed.emit(time_left)


## Oyunu erken bitirir (çıkışta da puan korunur, ceza yok).
func stop() -> void:
	if not running:
		return
	running = false
	finished.emit(score)


func add_score(n: int) -> void:
	score = maxi(0, score + n)
	score_changed.emit(score)


## Alt sınıflar: oyun alanını sıfırlar.
func _reset() -> void:
	pass


## 0..1: oyunun ne kadarı geçti (zorluk eğrisi için).
func progress() -> float:
	var total: float = maxf(1.0, float(def.get("duration", 40.0)))
	return clampf(1.0 - time_left / total, 0.0, 1.0)


func tick_timer(delta: float) -> void:
	if not running or not def.has("duration"):
		return
	time_left = maxf(0.0, time_left - delta)
	time_changed.emit(time_left)
	if time_left <= 0.0:
		stop()
