class_name RoomViewFactory
extends RefCounted
## Görünüm moduna ve odaya göre doğru oda görünümünü üretir.
## 2D (Tom/Pou tarzı çizgi görünüm) bütün odalarda vardır. 2.5D ve 3D şimdilik deneyseldir ve
## yalnızca oturma odasında bulunur; diğer odalarda 2D görünüm kullanılır.


static func create(mode: String, p_room: String, p_char_name: String, appearance: Dictionary) -> RoomView:
	var view: RoomView
	if (mode == "3d" or mode == "2.5d") and p_room == "living":
		view = RoomView3D.new(mode)
	else:
		view = CartoonRoomView.new()
	view.room_id = p_room
	view.char_name = p_char_name
	view.skin_color = Color(str(appearance.get("skin_color", "#f6d5b8")))
	view.hair_color = Color(str(appearance.get("hair_color", "#4a3123")))
	if view is CartoonRoomView:
		(view as CartoonRoomView).appearance = appearance
	return view


static func has_3d(p_room: String) -> bool:
	return p_room == "living"
