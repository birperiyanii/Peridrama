class_name FinalDaysPanel
extends OverlayPanel
## "Son günler" haberi: karakter çok yaşlandı ve son dönemine girdi. Ani bir son olmasın diye
## oyuncuya önceden söylenir; haber görülmeden yaşam sona ermez.


func _init() -> void:
	title_text = "Son günler"
	title_icon = "res://assets/ui/need_health.svg"
	card_color = Color("fff3e6")
	card_height_ratio = 0.62


func _build() -> void:
	var c: CharacterData = GameState.character
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 230)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(holder)
	var ch := CartoonCharacter.new()
	ch.interactive = false
	holder.add_child(ch)
	ch.setup(c.appearance)
	ch.set_stage(c.stage(GameState.now()))
	ch.set_state("relax_sofa", "calm")
	ch.scale = Vector2(0.44, 0.44)
	holder.resized.connect(func() -> void:
		ch.position = Vector2(holder.size.x / 2.0, holder.size.y) - ch.pivot_offset)
	var t := UiStyle.label("%s artık çok yaşlı ve çabuk yoruluyor. Son günlerini yaşıyor." % c.display_name, 28)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(t)
	var t2 := UiStyle.label("Onunla vakit geçir, birlikte oyna, anılarına bak. İyi bakım bu dönemi uzatabilir; zaman yine de geldiğinde hayatı Yaşam Arşivi'nde korunacak.", 22, UiStyle.MUTED)
	t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(t2)
	var ok := UiStyle.pill_button("Yanındayım", UiStyle.GREEN, "res://assets/ui/fx_heart.svg", 32, 92)
	ok.pressed.connect(close)
	content.add_child(ok)


func close() -> void:
	GameState.mark_final_notice_seen()
	super.close()
