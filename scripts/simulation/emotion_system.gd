class_name EmotionSystem
extends RefCounted
## Duygu sistemi. Duygular tek puana indirgenmez; aynı anda birden fazlası bulunabilir.
## Değerler 0..1. Her duygu kendi hedefine ihtiyaçlar, kişilik ve olaylardan gelen
## itkilerle (impulse) yaklaşır.

const KEYS: Array[String] = [
	"happiness", "calm", "excitement", "sadness",
	"anger", "anxiety", "loneliness", "boredom",
]

const LABELS: Dictionary = {
	"happiness": "mutlu", "calm": "huzurlu", "excitement": "heyecanlı",
	"sadness": "üzgün", "anger": "gergin", "anxiety": "kaygılı",
	"loneliness": "yalnız", "boredom": "canı sıkkın",
}


static func initial_emotions() -> Dictionary:
	var out: Dictionary = {}
	for k in KEYS:
		out[k] = 0.1
	out["happiness"] = 0.5
	out["calm"] = 0.4
	return out


static func targets(c: CharacterData) -> Dictionary:
	var p: Dictionary = c.personality
	var avg: float = NeedsSystem.average(c) / 100.0
	var max_u: float = NeedsSystem.max_urgency(c)
	var u_social: float = NeedsSystem.urgency(float(c.needs.get("social", 100.0)))
	var u_fun: float = NeedsSystem.urgency(float(c.needs.get("fun", 100.0)))
	var health: float = float(c.needs.get("health", 100.0)) / 100.0
	var sens: float = 0.5 + 0.5 * float(p.get("sensitivity", 0.0))
	var patience: float = float(p.get("patience", 0.0))
	var extra: float = float(p.get("extraversion", 0.0))
	var curiosity: float = float(p.get("curiosity", 0.0))

	var t: Dictionary = {}
	t["happiness"] = clampf(avg * 0.85 - u_social * 0.2, 0.0, 1.0)
	t["calm"] = clampf(0.25 + 0.5 * (1.0 - max_u) + 0.15 * patience, 0.0, 1.0)
	t["excitement"] = clampf(0.1 + 0.2 * curiosity + 0.1 * (1.0 - u_fun), 0.0, 1.0)
	t["sadness"] = clampf((1.0 - avg) * 0.5 * sens, 0.0, 1.0)
	t["anger"] = clampf(max_u * 0.45 * (0.6 - 0.4 * patience), 0.0, 1.0)
	t["anxiety"] = clampf((1.0 - health) * 0.7 + 0.1 * sens + max_u * 0.1, 0.0, 1.0)
	t["loneliness"] = clampf(u_social * (0.6 + 0.4 * extra) , 0.0, 1.0)
	t["boredom"] = clampf(u_fun * 0.9, 0.0, 1.0)
	return t


static func update(c: CharacterData, dt_sec: float) -> void:
	var tau: float = float(PConfig.simulation()["emotion"]["tau_sec"])
	var blend: float = 1.0 - exp(-dt_sec / tau)
	var t: Dictionary = targets(c)
	for k in KEYS:
		var current: float = float(c.emotions.get(k, 0.0))
		c.emotions[k] = clampf(current + (float(t[k]) - current) * blend, 0.0, 1.0)


static func impulse(c: CharacterData, emotion: String, amount: float) -> void:
	if not c.emotions.has(emotion):
		return
	c.emotions[emotion] = clampf(float(c.emotions[emotion]) + amount, 0.0, 1.0)


static func apply_impulses(c: CharacterData, impulses: Dictionary, factor: float = 1.0) -> void:
	for k in impulses.keys():
		impulse(c, k, float(impulses[k]) * factor)


static func dominant(c: CharacterData) -> String:
	var best_key: String = "calm"
	var best: float = -1.0
	for k in KEYS:
		var v: float = float(c.emotions.get(k, 0.0))
		if v > best:
			best = v
			best_key = k
	return best_key


static func mood_score(c: CharacterData) -> float:
	var e: Dictionary = c.emotions
	return (
		float(e.get("happiness", 0.0)) + float(e.get("calm", 0.0)) + float(e.get("excitement", 0.0)) * 0.5
		- float(e.get("sadness", 0.0)) - float(e.get("anger", 0.0))
		- float(e.get("anxiety", 0.0)) - float(e.get("loneliness", 0.0)) * 0.7
		- float(e.get("boredom", 0.0)) * 0.5
	)


static func label(emotion: String) -> String:
	return str(LABELS.get(emotion, emotion))
