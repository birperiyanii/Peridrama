class_name CalendarPanel
extends OverlayPanel
## Takvim: bugünün tarihi, mevsim, hava ve karakterin yaşam yolculuğu (5 evre, şu anki yer).

const STAGE_COLORS := {"infancy": "#ffd6e0", "childhood": "#ffe9a8", "teen": "#c9f0d8", "adult": "#cfe3ff", "elder": "#e6dcff"}


func _init() -> void:
	title_text = "Takvim"
	title_icon = "res://assets/ui/app_calendar.svg"
	card_color = Color("fff2f2")
	card_height_ratio = 0.78


func _build() -> void:
	var c: CharacterData = GameState.character
	var now: float = GameState.now()
	var d: Dictionary = LifeClock.local_datetime(now)
	var months := ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
	var today := UiStyle.label("%d %s %d" % [int(d["day"]), months[int(d["month"]) - 1], int(d["year"])], 38)
	today.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(today)
	var w: Dictionary = GameState.weather
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(Weather.icon(str(w.get("kind", "sunny"))))
	ic.custom_minimum_size = Vector2(72, 72)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	row.add_child(UiStyle.label("%s · %s · %d°" % [str(w.get("season", "")), str(w.get("label", "")), int(w.get("temp", 0))], 28))
	content.add_child(UiStyle.label("%s yaşam yolculuğu" % UiStyle.genitive(c.display_name), 28))
	var stage: String = c.stage(now)
	var cfg: Dictionary = PConfig.simulation()["life"]
	var scale_factor: float = c.life_total_days / float(cfg["standard_total_days"])
	for st in LifeClock.STAGES:
		var p := PanelContainer.new()
		var current: bool = st == stage
		var sb := UiStyle.box(Color(str(STAGE_COLORS[st])), 22, 6 if current else 3, 3)
		if current:
			sb.border_color = UiStyle.ORANGE
		p.add_theme_stylebox_override("panel", sb)
		var r := HBoxContainer.new()
		p.add_child(r)
		var name_l := UiStyle.label(LifeClock.stage_label(st) + ("  ← şimdi" if current else ""), 25)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(name_l)
		var days: float = float(cfg["stage_days"][st]) * scale_factor
		r.add_child(UiStyle.label("%s gün" % _num(days), 23, UiStyle.MUTED))
		content.add_child(p)
	var note_text: String = "Yaş: %d · Toplam yaşam süresi %s gün. Bu bir ölüm tarihi değildir." % [int(c.age_years(now)), _num(c.life_total_days)]
	if c.aging_paused:
		note_text += " Yaşlanma şu an durduruldu."
	var note := UiStyle.label(note_text, 20, UiStyle.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(note)


func _num(v: float) -> String:
	return str(int(v)) if absf(v - round(v)) < 0.05 else "%.1f" % v
