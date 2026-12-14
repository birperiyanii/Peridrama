class_name AlbumPanel
extends OverlayPanel
## Anılar albümü: her anı bir polaroid kart (eşya simgesi, renkli fon, tarih, kısa açıklama).

const LIFE_EVENTS: Dictionary = {
	"adopted": ["Yeni evine geldi", "res://assets/ui/mode_dream_child.svg"],
	"stage_childhood": ["Çocukluğa adım attı", "res://assets/items/item_blocks.svg"],
	"stage_teen": ["Gençliğe adım attı", "res://assets/items/item_gamepad.svg"],
	"stage_adult": ["Yetişkin oldu", "res://assets/ui/mode_classic.svg"],
	"stage_elder": ["Yaşlılığa adım attı", "res://assets/items/decor_teddy.svg"],
	"pet_adopted": ["Yeni bir dost edindi", "res://assets/ui/btn_pets.svg"],
	"pet_lost": ["Can dostuna veda etti", "res://assets/ui/grave.svg"],
	"final_days": ["Son günlerine girdi", "res://assets/ui/need_health.svg"],
	"became_partner": ["Sevgili oldular", "res://assets/ui/fx_heart.svg"],
	"moved_in": ["Birlikte yaşamaya başladılar", "res://assets/ui/app_shelter.svg"],
}
const TYPE_TEXT: Dictionary = {
	"player_accepted": "Önerini kabul etti",
	"player_refused": "Önerini reddetti",
	"player_postponed": "Önerini erteledi",
	"player_undecided": "Kararsız kaldı",
	"player_touch": "Seninle güldü",
	"player_annoyed": "Biraz bunaldı",
	"away": "Sen yokken yaşadı",
	"minigame": "Birlikte oyun oynadık",
	"health": "Hastalandı",
	"health_recovered": "İyileşti",
	"social_confess_no": "Teklifi şimdilik geri çevrildi",
	"social_move_in_no": "Birlikte yaşama teklifi ertelendi",
	"social_apologize_no": "Barışmak için zamana ihtiyaç var",
}


func _init() -> void:
	title_text = "Anılar"
	title_icon = "res://assets/ui/btn_album.svg"
	card_color = Color("e3f2ff")


func _build() -> void:
	var c: CharacterData = GameState.character
	var mems: Array = c.memories.duplicate() if c != null else []
	mems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) > float(b["t"]))
	if mems.is_empty():
		var empty := UiStyle.label("Henüz anı yok.\nBirlikte vakit geçirdikçe albüm dolacak.", 30)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(empty)
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for i in mini(mems.size(), 40):
		grid.add_child(_card_for(mems[i], i))


func _card_for(m: Dictionary, i: int) -> Control:
	var card := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 14, 5, 5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.rotation = deg_to_rad(-2.0 if i % 2 == 0 else 2.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var photo := PanelContainer.new()
	var valence: float = float(m.get("valence", 0.0))
	var bg: Color = Color("ffe9a8") if valence > 0.1 else (Color("d6e4f5") if valence < -0.1 else Color("e9f5e1"))
	var psb := UiStyle.box(bg, 8, 4, 0)
	photo.add_theme_stylebox_override("panel", psb)
	photo.custom_minimum_size = Vector2(0, 150)
	col.add_child(photo)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 120)
	var info: Array = _describe(m)
	pic.texture = UiStyle.tex(str(info[1]))
	photo.add_child(pic)
	var d: Dictionary = LifeClock.local_datetime(float(m["t"]))
	var cap := UiStyle.label(str(info[0]), 22)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	var date := UiStyle.label("%02d.%02d  %02d:%02d" % [int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])], 18, UiStyle.MUTED)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(date)
	return card


## [açıklama, simge yolu]
func _describe(m: Dictionary) -> Array:
	var act: String = str(m.get("activity", ""))
	var type: String = str(m.get("type", ""))
	if LIFE_EVENTS.has(act):
		return LIFE_EVENTS[act]
	var icon: String = ""
	var prop: String = RoomActivity.prop_for(act)
	if prop != "":
		icon = "res://assets/items/%s.svg" % prop
	elif RoomActivity.is_sleeping(act):
		icon = "res://assets/ui/need_energy.svg"
	if type == "activity":
		return [ActivityDB.label(act), icon if icon != "" else "res://assets/ui/need_fun.svg"]
	if type == "player_touch":
		return [str(TYPE_TEXT[type]), "res://assets/ui/fx_heart.svg"]
	if type == "away":
		return [str(TYPE_TEXT[type]), "res://assets/ui/icon_clock.svg"]
	if type == "health" or type == "health_recovered":
		var hd: Dictionary = HealthSystem.def(act)
		return ["%s: %s" % [str(TYPE_TEXT[type]), str(hd.get("label", "")).to_lower()], str(hd.get("icon", "res://assets/ui/need_health.svg"))]
	if type == "social":
		var parts: PackedStringArray = act.split(":")
		var who: Dictionary = Social.find(GameState.character, parts[1] if parts.size() > 1 else "")
		var what: String = {"call": "Telefonda konuştu", "invite": "Eve misafir geldi", "meet": "Arkadaşıyla buluştu",
			"date": "Randevuya çıktı", "argument": "Tartıştılar", "makeup": "Barıştılar"}.get(parts[0], "Arkadaşıyla vakit geçirdi")
		return ["%s%s" % [what, (": " + str(who.get("name", ""))) if not who.is_empty() else ""], "res://assets/ui/app_contacts.svg"]
	if type == "minigame":
		var g: Dictionary = MiniGames.game_def(act)
		return ["%s: %s" % [str(TYPE_TEXT[type]), str(g.get("label", ""))], str(g.get("icon", "res://assets/ui/app_games.svg"))]
	var text: String = str(TYPE_TEXT.get(type, type))
	if act != "":
		text += ": " + str(ActivityDB.get_def(act).get("suggest_label", act)).to_lower()
	return [text, icon if icon != "" else "res://assets/ui/need_social.svg"]
