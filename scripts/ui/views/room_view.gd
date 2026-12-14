class_name RoomView
extends Control
## Yaşam alanı sunumunun ortak arayüzü. 2D, 2.5D ve 3D görünümler bundan türer.
## Görünüm simülasyonu yalnızca OKUR (set_state); simülasyon görünümden habersizdir.
## Böylece aynı yaşam farklı görsel stillerle gösterilir ve ileride her ekran
## (oda, şehir haritası, mini oyun) kendi stilini seçebilir.

var activity_id: String = "idle"
var emotion: String = "calm"
var hour: float = 12.0
var skin_color: Color = Color("f1c7a5")
var hair_color: Color = Color("3b2a20")
var char_name: String = ""
var room_id: String = "living"

## Aktivite -> odadaki yer. x: soldan sağa 0..1, y: arkadan öne (derinlik) 0..1.
## Bütün görünümler aynı yerleşimi kullanır; yalnızca çizim biçimi farklıdır.
const SPOTS: Dictionary = {
	"sleep": Vector2(0.28, 0.20),
	"nap": Vector2(0.28, 0.20),
	"relax_sofa": Vector2(0.28, 0.20),
	"watch_tv": Vector2(0.58, 0.63),
	"play_game": Vector2(0.58, 0.63),
	"read_book": Vector2(0.80, 0.50),
	"eat_meal": Vector2(0.50, 0.78),
	"eat_snack": Vector2(0.50, 0.78),
	"chat_phone": Vector2(0.20, 0.63),
	"freshen_up": Vector2(0.12, 0.45),
}


func view_mode() -> String:
	return "none"


func set_room(p_room: String) -> void:
	room_id = p_room


## Karakterin görünür olup olmadığı (başka odadaysa gizlenir). Alt sınıflar canlandırabilir.
func set_character_present(_present: bool, _animate: bool = true) -> void:
	pass


func set_state(p_activity: String, p_emotion: String, p_hour: float) -> void:
	activity_id = p_activity if p_activity != "" else "idle"
	emotion = p_emotion
	hour = p_hour


static func spot_for(activity: String, t: float) -> Vector2:
	if SPOTS.has(activity):
		return SPOTS[activity]
	return Vector2(0.5 + 0.12 * sin(t * 0.4), 0.63)


static func is_sleeping(activity: String) -> bool:
	return activity == "sleep" or activity == "nap"


static func is_on_sofa(activity: String) -> bool:
	return activity == "relax_sofa"


static func tv_on(activity: String) -> bool:
	return activity == "watch_tv" or activity == "play_game"


## 0 = gece, 1 = öğle. Gerçek yerel saatten gelir.
static func day_amount(h: float) -> float:
	return clampf(1.0 - absf(h - 13.0) / 8.0, 0.0, 1.0)


## 0 = gündüz, 1 = gece yarısı civarı.
static func night_amount(h: float) -> float:
	return clampf((absf(h - 13.0) - 6.0) / 4.0, 0.0, 1.0)
