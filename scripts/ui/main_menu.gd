extends Control
## Ana menü: kayıt yuvası seçimi, devam etme, yeni yaşam oluşturma.
## Dolu bir yuvada yeni yaşam başlatılamaz (kullanıcı verisi asla sessizce ezilmez).

const HAIR_COLORS: Dictionary = {
	"Siyah": "#1f1a17", "Kahverengi": "#4a3123", "Sarı": "#d9b45a", "Kızıl": "#a3472a",
}
const SKIN_COLORS: Dictionary = {
	"Açık": "#f6d5b8", "Buğday": "#e0aa7e", "Koyu": "#8d5a3b",
}

var _slot_option: OptionButton
var _slot_info: Label
var _btn_continue: Button
var _btn_new: Button
var _message: Label
var _home_box: VBoxContainer
var _create_box: VBoxContainer
var _name_edit: LineEdit
var _hair_option: OptionButton
var _skin_option: OptionButton
var _sliders: Dictionary = {}


func _ready() -> void:
	_build_ui()
	_refresh_slot()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	add_child(margin)
	var center := CenterContainer.new()
	margin.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(560, 0)
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)

	var title := _label("Peridrama", 72)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var tag := _label("Bir hayatı yönetmiyorsun.\nBir hayatın büyümesine tanıklık ediyorsun.", 24)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tag)

	_home_box = VBoxContainer.new()
	_home_box.add_theme_constant_override("separation", 14)
	column.add_child(_home_box)

	_slot_option = OptionButton.new()
	_slot_option.add_theme_font_size_override("font_size", 28)
	_slot_option.custom_minimum_size = Vector2(0, 80)
	for i in range(1, SaveManager.MAX_SLOTS + 1):
		_slot_option.add_item("Kayıt yuvası %d" % i, i)
	_slot_option.item_selected.connect(func(_i: int) -> void: _refresh_slot())
	_home_box.add_child(_slot_option)
	_slot_info = _label("", 24)
	_home_box.add_child(_slot_info)
	_btn_continue = _button("Devam et", _on_continue)
	_home_box.add_child(_btn_continue)
	_btn_new = _button("Yeni yaşam", _on_new_pressed)
	_home_box.add_child(_btn_new)
	if not OS.has_feature("mobile"):
		_home_box.add_child(_button("Çık", func() -> void: get_tree().quit()))
	_message = _label("", 24)
	_home_box.add_child(_message)

	_create_box = VBoxContainer.new()
	_create_box.visible = false
	_create_box.add_theme_constant_override("separation", 12)
	column.add_child(_create_box)
	_create_box.add_child(_label("Karakterin adı", 26))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Bir ad yaz"
	_name_edit.add_theme_font_size_override("font_size", 30)
	_name_edit.custom_minimum_size = Vector2(0, 80)
	_create_box.add_child(_name_edit)
	_hair_option = _option_from(HAIR_COLORS, "Saç rengi")
	_skin_option = _option_from(SKIN_COLORS, "Ten rengi")
	_add_slider("extraversion", "Başlangıç eğilimi: içe dönük  ↔  dışa dönük")
	_add_slider("curiosity", "Başlangıç eğilimi: temkinli  ↔  meraklı")
	_add_slider("courage", "Başlangıç eğilimi: tedbirli  ↔  cesur")
	_create_box.add_child(_label("Bunlar yalnızca başlangıç eğilimidir; karakter kendi yolunu çizer.", 22))
	_create_box.add_child(_button("Yaşamı başlat", _on_create_confirmed))
	_create_box.add_child(_button("Geri", _on_create_back))


func _refresh_slot() -> void:
	var slot: int = _slot_option.get_selected_id()
	var info: Dictionary = SaveManager.slot_info(slot)
	if bool(info.get("valid", false)):
		_slot_info.text = "%s  •  %s" % [str(info["name"]), str(info["stage"])]
		_btn_continue.disabled = false
		_btn_new.disabled = true
	elif bool(info.get("exists", false)):
		_slot_info.text = "Bu yuvadaki kayıt okunamadı (dosya korunuyor)."
		_btn_continue.disabled = true
		_btn_new.disabled = true
	else:
		_slot_info.text = "Boş yuva"
		_btn_continue.disabled = true
		_btn_new.disabled = false
	_message.text = ""


func _on_continue() -> void:
	if GameState.continue_game(_slot_option.get_selected_id()):
		get_tree().change_scene_to_file("res://scenes/rooms/living_room.tscn")
	else:
		_message.text = "Kayıt yüklenemedi."


func _on_new_pressed() -> void:
	_home_box.visible = false
	_create_box.visible = true


func _on_create_back() -> void:
	_create_box.visible = false
	_home_box.visible = true


func _on_create_confirmed() -> void:
	var look: Dictionary = {
		"hair_color": HAIR_COLORS[_hair_option.get_item_text(_hair_option.selected)],
		"skin_color": SKIN_COLORS[_skin_option.get_item_text(_skin_option.selected)],
	}
	var tendencies: Dictionary = {}
	for axis in _sliders.keys():
		tendencies[axis] = (_sliders[axis] as HSlider).value
	if GameState.new_game(_slot_option.get_selected_id(), _name_edit.text, look, tendencies):
		get_tree().change_scene_to_file("res://scenes/rooms/living_room.tscn")
	else:
		_on_create_back()
		_message.text = "Yeni yaşam başlatılamadı (yuva dolu ya da kayıt yazılamadı)."


func _add_slider(axis: String, caption: String) -> void:
	_create_box.add_child(_label(caption, 22))
	var s := HSlider.new()
	s.min_value = -1.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = 0.0
	s.custom_minimum_size = Vector2(0, 48)
	_create_box.add_child(s)
	_sliders[axis] = s


func _option_from(items: Dictionary, caption: String) -> OptionButton:
	_create_box.add_child(_label(caption, 22))
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 28)
	o.custom_minimum_size = Vector2(0, 72)
	for key in items.keys():
		o.add_item(str(key))
	_create_box.add_child(o)
	return o


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 96)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(handler)
	return b
