class_name DoctorPanel
extends OverlayPanel
## Doktor: karakterin şu anki rahatsızlıkları (belirti, şiddet, tahmini süre), işe yarayan ilaçlar,
## muayene (ücretli) ve sağlık ocağı (ücretsiz, günde bir kez), doğuştan yatkınlıklar ve geçmiş.
## Para yetmese bile bakım tamamen kilitlenmez: sağlık ocağı ücretsizdir ve dinlenmek de iyi gelir.

signal open_app(app: String)

var _status: Label


func _init() -> void:
	title_text = "Doktor"
	title_icon = "res://assets/ui/app_doctor.svg"
	card_color = Color("fff0f0")
	card_height_ratio = 0.86


func _build() -> void:
	var c: CharacterData = GameState.character
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	var health: int = int(c.needs.get("health", 100.0))
	col.add_child(UiStyle.label("%s sağlığı: %%%d" % [UiStyle.genitive(c.display_name), health], 28))
	var info: Array = HealthSystem.summary(c)
	if info.is_empty():
		var ok := UiStyle.label("Şu an hasta değil. Düzenli uyku, temizlik, dengeli beslenme ve diş fırçalamak iyi gelir.", 22, UiStyle.MUTED)
		ok.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(ok)
	for cond in info:
		col.add_child(_condition_card(cond))
	if not info.is_empty():
		col.add_child(UiStyle.label("Elindeki ilaçlar", 26))
		var meds := HFlowContainer.new()
		meds.add_theme_constant_override("h_separation", 10)
		meds.add_theme_constant_override("v_separation", 10)
		col.add_child(meds)
		var any: bool = false
		for id in ItemDB.in_category("medicine"):
			if Inventory.count(c, id) <= 0:
				continue
			any = true
			var good: bool = HealthSystem.helps(c, id)
			var b := UiStyle.pill_button("%s ×%d%s" % [ItemDB.name_of(id), Inventory.count(c, id), "  · iyi gelir" if good else ""],
				Color("d9f5dc") if good else UiStyle.WHITE, ItemDB.icon_of(id), 20, 64)
			var item: String = id
			b.pressed.connect(func() -> void: _give(item))
			meds.add_child(b)
		if not any:
			col.add_child(UiStyle.label("Hiç ilacın yok. Eczaneden alabilirsin.", 21, UiStyle.MUTED))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var cost: Dictionary = HealthSystem.cfg().get("outside_cost", {}).get("doctor", {"silver": 40})
		var paid := UiStyle.pill_button("Muayene (%s)" % Wallet.price_text(cost), UiStyle.YELLOW, "res://assets/items/item_stethoscope.svg", 22, 72)
		paid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paid.pressed.connect(func() -> void: _visit(true))
		row.add_child(paid)
		var free := UiStyle.pill_button("Sağlık ocağı (ücretsiz)", Color("d9f5dc"), "res://assets/ui/app_doctor.svg", 22, 72)
		free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		free.pressed.connect(func() -> void: _visit(false))
		row.add_child(free)
	var shop := UiStyle.pill_button("Eczaneye git", Color("ffc9c9"), "res://assets/ui/app_pharmacy.svg", 24, 70)
	shop.pressed.connect(func() -> void:
		open_app.emit("pharmacy")
		close())
	col.add_child(shop)
	_status = UiStyle.label("", 23, Color("3d8a5f"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)
	var traits: Array = HealthSystem.state(c).get("traits", [])
	if not traits.is_empty():
		var names: Array = []
		for t in traits:
			names.append(str(HealthSystem.cfg().get("genetic", {}).get(t, {}).get("label", t)))
		var tl := UiStyle.label("Doğuştan: %s. Ara sıra nöbet olabilir; nefes açıcı yanında olsun." % ", ".join(names), 20, UiStyle.MUTED)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(tl)
	var hist: Array = HealthSystem.state(c).get("history", [])
	if not hist.is_empty():
		col.add_child(UiStyle.label("Geçmiş", 24))
		for i in range(hist.size() - 1, maxi(-1, hist.size() - 6), -1):
			var h: Dictionary = hist[i]
			var d: Dictionary = LifeClock.local_datetime(float(h["started"]))
			var done: String = "iyileşti" if float(h.get("ended", 0.0)) > 0.0 else "sürüyor"
			col.add_child(UiStyle.label("%02d.%02d  %s · %s" % [int(d["day"]), int(d["month"]), HealthSystem.label(str(h["id"])), done], 20, UiStyle.MUTED))


func _condition_card(cond: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 26, 4, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(str(cond["icon"]))
	ic.custom_minimum_size = Vector2(70, 70)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var sev: String = ["", "hafif", "orta", "güçlü"][clampi(int(cond["severity"]), 1, 3)]
	info.add_child(UiStyle.label("%s (%s)" % [str(cond["label"]), sev], 26))
	var hours: float = float(cond["hours_left"])
	var when: String = "birkaç saat içinde" if hours < 6.0 else ("yaklaşık %d saat" % int(ceil(hours)) if hours < 48.0 else "birkaç gün")
	var lines: Array = cond.get("lines", [])
	var text: String = "Geçmesi: %s." % when
	if not lines.is_empty():
		text = "“%s” — %s" % [str(lines[0]), text]
	if str(cond.get("note", "")) != "":
		text += " " + str(cond["note"])
	var l := UiStyle.label(text, 20, UiStyle.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(l)
	return p


func _give(item: String) -> void:
	var c: CharacterData = GameState.character
	var r: String = GameState.give_medicine(item)
	_status.text = {
		"accepted": "%s ilacını içti. Daha çabuk iyileşecek." % c.display_name,
		"refused": "%s şu an istemiyor. Biraz sonra tekrar dene." % c.display_name,
		"refused_taste": "“Çok acı, istemem!” Küçükler acı ilacı sevmez; şurup daha kolay.",
		"postponed": "“Birazdan içerim.”",
		"undecided": "%s kararsız kaldı." % c.display_name,
		"not_sick": "Hasta değil, ilaca gerek yok.",
		"not_for_age": "Bu ilaç bu yaş için uygun değil.",
		"no_effect": "Bu ilaç şu anki rahatsızlığa iyi gelmez.",
		"empty": "Bu ilaç kalmamış.",
	}.get(r, "")
	UiStyle.pop(_status, 0.08)


func _visit(paid: bool) -> void:
	var c: CharacterData = GameState.character
	var r: String = GameState.visit_doctor(paid)
	match r:
		"ok":
			close()
		"healthy":
			_status.text = "Kontrol edildi: sağlığı yerinde!"
		"busy":
			_status.text = "%s şu an evde değil." % c.display_name
		"no_money":
			_status.text = "Yeterli paran yok. Sağlık ocağı ücretsiz."
		"clinic_used":
			_status.text = "Sağlık ocağına bugün zaten gittiniz. Yarın yine gelebilirsiniz."
	UiStyle.pop(_status, 0.08)
