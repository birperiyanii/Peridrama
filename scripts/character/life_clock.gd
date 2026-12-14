class_name LifeClock
extends RefCounted
## Üç zaman kavramı ayrı tutulur:
##  1) gerçek yerel saat  -> local_hour / local_date_key
##  2) günlük yaşam döngüsü (gün-gece) -> gerçek yerel saatten türetilir
##  3) yaşam yaşı ve evreleri -> age_years / stage_for_age (yaşam takvimi)
## Yaşam süresi otomatik ölüm tarihi DEĞİLDİR: yaş yalnızca üst sınırda sabitlenir.

const STAGES: Array[String] = ["infancy", "childhood", "teen", "adult", "elder"]


static func age_years(birth_unix: float, now_unix: float, total_days: float) -> float:
	var cfg: Dictionary = PConfig.simulation()["life"]
	var std_total: float = float(cfg["standard_total_days"])
	var scale_factor: float = total_days / std_total
	var elapsed_days: float = maxf(0.0, (now_unix - birth_unix) / 86400.0)
	var std_days: float = elapsed_days / scale_factor
	var acc: float = 0.0
	for stage in STAGES:
		var length: float = float(cfg["stage_days"][stage])
		var age_range: Array = cfg["stage_age_range"][stage]
		if std_days < acc + length:
			return lerpf(float(age_range[0]), float(age_range[1]), (std_days - acc) / length)
		acc += length
	var elder_range: Array = cfg["stage_age_range"]["elder"]
	return float(elder_range[1])


## age_years'ın tersi: belirtilen yaşa ulaşmak için doğumdan bu yana geçmesi gereken süre (sn).
static func seconds_for_age(age: float, total_days: float) -> float:
	var cfg: Dictionary = PConfig.simulation()["life"]
	var scale_factor: float = total_days / float(cfg["standard_total_days"])
	var acc: float = 0.0
	for stage in STAGES:
		var length: float = float(cfg["stage_days"][stage])
		var r: Array = cfg["stage_age_range"][stage]
		var a0: float = float(r[0])
		var a1: float = float(r[1])
		if age < a1 or stage == "elder":
			var f: float = clampf((age - a0) / (a1 - a0), 0.0, 1.0)
			return (acc + f * length) * scale_factor * 86400.0
		acc += length
	return acc * scale_factor * 86400.0


static func stage_for_age(age: float) -> String:
	var ranges: Dictionary = PConfig.simulation()["life"]["stage_age_range"]
	for stage in STAGES:
		var r: Array = ranges[stage]
		if age < float(r[1]):
			return stage
	return "elder"


static func stage_label(stage: String) -> String:
	match stage:
		"infancy": return "Bebeklik"
		"childhood": return "Çocukluk"
		"teen": return "Gençlik"
		"adult": return "Yetişkinlik"
		_: return "Yaşlılık"


## Yerel saat (0..24). Saat dilimi farkı sistemden alınır.
static func local_hour(unix: float) -> float:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix) + _bias_seconds())
	return float(d["hour"]) + float(d["minute"]) / 60.0


static func local_date_key(unix: float) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix) + _bias_seconds())
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


static func local_datetime(unix: float) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(int(unix) + _bias_seconds())


static func season_label(unix: float) -> String:
	var month: int = int(local_datetime(unix)["month"])
	if month == 12 or month <= 2:
		return "Kış"
	if month <= 5:
		return "İlkbahar"
	if month <= 8:
		return "Yaz"
	return "Sonbahar"


static func _bias_seconds() -> int:
	var tz: Dictionary = Time.get_time_zone_from_system()
	return int(tz.get("bias", 0)) * 60
