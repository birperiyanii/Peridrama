class_name RoomViewFactory
extends RefCounted
## Görünüm moduna göre doğru oda görünümünü üretir. Yeni bir mod eklemek için
## RoomView'dan türeyen bir sınıf yazıp buraya eklemek yeterlidir.


static func create(mode: String, p_char_name: String, skin: Color, hair: Color) -> RoomView:
	var view: RoomView
	match mode:
		"3d", "2.5d":
			view = RoomView3D.new(mode)
		_:
			view = RoomView2D.new()
	view.char_name = p_char_name
	view.skin_color = skin
	view.hair_color = hair
	return view
