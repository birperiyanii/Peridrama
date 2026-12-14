class_name RoomView3D
extends RoomView
## Aynı 3D sahne iki görünümde kullanılır:
##  - "2.5d": sabit ortografik (izometrik) kamera, gölge yok — orta donanım
##  - "3d":   perspektif kamera, hafif kamera hareketi ve karakteri takip, gölgeler — güçlü cihazlar
## Geçici görseller: Godot'nun hazır şekilleri (kutu, kapsül, küre). Nihai sanatta aynı 3D
## modeller hem 2.5D hem 3D'de kullanılacak. Ayarlar: data/configurations/graphics.json

const ROOM_W := 6.0
const ROOM_D := 5.0
const WALL_H := 3.0
const SOFA_SLEEP_POS := Vector3(-2.0, 0.69, -1.5)
const SOFA_SIT_POS := Vector3(-1.3, 0.2, -1.45)

var mode: String = "2.5d"

var _cfg: Dictionary = {}
var _shadows: bool = false
var _camera: Camera3D
var _sun: DirectionalLight3D
var _lamp: OmniLight3D
var _env: Environment
var _char_root: Node3D
var _body: Node3D
var _head: Node3D
var _mouth: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _name_label: Label3D
var _zzz: Label3D
var _tv_mat: StandardMaterial3D
var _window_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _cam_base: Vector3
var _look_base: Vector3
var _look_current: Vector3
var _pos: Vector3 = Vector3.ZERO
var _pos_ready: bool = false
var _t: float = 0.0


func _init(p_mode: String = "2.5d") -> void:
	mode = p_mode if p_mode == "3d" else "2.5d"


func view_mode() -> String:
	return mode


func set_character_present(present: bool, _animate: bool = true) -> void:
	if _char_root != null:
		_char_root.visible = present


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cfg = PConfig.graphics().get("modes", {}).get(mode, {})
	_shadows = bool(_cfg.get("shadows", false))

	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = maxi(1, int(_cfg.get("render_shrink", 1)))
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X if bool(_cfg.get("msaa", false)) else Viewport.MSAA_DISABLED
	container.add_child(viewport)

	var world := Node3D.new()
	viewport.add_child(world)
	_build_environment(world)
	_build_room(world)
	_build_character(world)
	_build_camera(world)


# ------------------------------------------------------------------ kurulum

func _build_environment(world: Node3D) -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("2a2522")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("fff3e6")
	_env.ambient_light_energy = 0.5
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	world.add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	_sun.shadow_enabled = _shadows
	world.add_child(_sun)

	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(-2.6, 1.95, -0.9)
	_lamp.omni_range = 6.0
	_lamp.light_color = Color("ffcf8a")
	_lamp.light_energy = 0.0
	world.add_child(_lamp)


func _build_room(world: Node3D) -> void:
	var back_z: float = -ROOM_D / 2.0
	# Zemin, duvarlar, halı (ön ve sağ duvar yok: "oyuncak ev" görünümü)
	_box(world, Vector3(ROOM_W, 0.1, ROOM_D), Vector3(0, -0.05, 0), Color("b98f68"))
	_box(world, Vector3(ROOM_W, WALL_H, 0.1), Vector3(0, WALL_H / 2.0, back_z - 0.05), Color("e8dcc8"))
	_box(world, Vector3(0.1, WALL_H, ROOM_D), Vector3(-ROOM_W / 2.0 - 0.05, WALL_H / 2.0, 0), Color("ddd0ba"))
	_box(world, Vector3(2.6, 0.02, 1.8), Vector3(0.2, 0.01, 0.4), Color("c26d5a"))

	# Pencere: rengi saate göre değişir
	_window_mat = _mat(Color("9ed4ff"), true)
	_box(world, Vector3(1.4, 1.1, 0.06), Vector3(-1.6, 1.75, back_z + 0.01), Color("7a5c3e"))
	_box_mat(world, Vector3(1.24, 0.94, 0.04), Vector3(-1.6, 1.75, back_z + 0.05), _window_mat)

	# Koltuk
	_box(world, Vector3(2.2, 0.45, 0.9), Vector3(-1.3, 0.225, -1.55), Color("5b7fa6"))
	_box(world, Vector3(2.2, 0.6, 0.25), Vector3(-1.3, 0.75, -1.98), Color("4a6a8c"))
	_box(world, Vector3(0.25, 0.65, 0.9), Vector3(-2.3, 0.33, -1.55), Color("4a6a8c"))
	_box(world, Vector3(0.25, 0.65, 0.9), Vector3(-0.3, 0.33, -1.55), Color("4a6a8c"))

	# Televizyon
	_box(world, Vector3(1.6, 0.5, 0.45), Vector3(1.0, 0.25, -2.2), Color("6b4a2e"))
	_box(world, Vector3(1.5, 0.85, 0.08), Vector3(1.0, 1.0, -2.35), Color("222222"))
	_tv_mat = _mat(Color("333a44"))
	_tv_mat.emission_enabled = true
	_tv_mat.emission = Color("6ec1ff")
	_tv_mat.emission_energy_multiplier = 0.0
	_box_mat(world, Vector3(1.38, 0.74, 0.02), Vector3(1.0, 1.0, -2.3), _tv_mat)

	# Kitaplık
	_box(world, Vector3(0.9, 2.0, 0.4), Vector3(2.35, 1.0, -2.25), Color("6b4a2e"))
	for i in 4:
		_box(world, Vector3(0.78, 0.3, 0.3), Vector3(2.35, 0.3 + 0.45 * i, -2.17), Color("c9a36b"))

	# Masa
	_box(world, Vector3(1.1, 0.06, 0.7), Vector3(0.0, 0.72, 2.05), Color("7a5c3e"))
	_box(world, Vector3(0.12, 0.7, 0.12), Vector3(0.0, 0.35, 2.05), Color("5e4630"))

	# Ayaklı lamba (gece yanar)
	_box(world, Vector3(0.06, 1.8, 0.06), Vector3(-2.6, 0.9, -0.9), Color("333333"))
	_lamp_mat = _mat(Color("f3e3c3"))
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color("ffcf8a")
	_lamp_mat.emission_energy_multiplier = 0.0
	_box_mat(world, Vector3(0.4, 0.3, 0.4), Vector3(-2.6, 1.95, -0.9), _lamp_mat)


func _build_character(world: Node3D) -> void:
	_char_root = Node3D.new()
	world.add_child(_char_root)
	_body = Node3D.new()   # pivot ayak hizasında; yatınca Z ekseninde döner
	_char_root.add_child(_body)

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.24
	body_mesh.height = 0.9
	_mesh(_body, body_mesh, Vector3(0, 0.45, 0), _mat(Color("e0a96d")))

	_head = Node3D.new()
	_head.position = Vector3(0, 0.9, 0)
	_body.add_child(_head)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.27
	head_mesh.height = 0.54
	_mesh(_head, head_mesh, Vector3(0, 0.25, 0), _mat(skin_color))
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.28
	hair_mesh.height = 0.56
	_mesh(_head, hair_mesh, Vector3(0, 0.31, -0.05), _mat(hair_color))

	var eye_mat := _mat(Color("222222"))
	for side in [-1.0, 1.0]:
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.035
		eye_mesh.height = 0.07
		_eyes.append(_mesh(_head, eye_mesh, Vector3(0.09 * side, 0.28, 0.245), eye_mat))
	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.12, 0.025, 0.02)
	_mouth = _mesh(_head, mouth_mesh, Vector3(0, 0.15, 0.26), _mat(Color("7a2e2e")))

	_name_label = _label3d(char_name, 56, Color("33322e"))
	_name_label.position = Vector3(0, 1.75, 0)
	_char_root.add_child(_name_label)
	_zzz = _label3d("Zzz", 64, Color("ffffff"))
	_zzz.position = Vector3(1.3, 0.7, 0)
	_zzz.visible = false
	_char_root.add_child(_zzz)


func _build_camera(world: Node3D) -> void:
	_camera = Camera3D.new()
	world.add_child(_camera)
	_cam_base = _vec3(_cfg.get("camera_pos", null), Vector3(7.0, 7.0, 7.5))
	_look_base = _vec3(_cfg.get("look_at", null), Vector3(0.0, 0.7, -0.4))
	_look_current = _look_base
	if mode == "2.5d":
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = float(_cfg.get("ortho_size", 6.6))
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = float(_cfg.get("fov", 45.0))
	# Dikey ekranda genişliği sabitle: oda yanlardan kesilmesin.
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.current = true
	_camera.look_at_from_position(_cam_base, _look_base, Vector3.UP)


# ------------------------------------------------------------------ her kare

func _process(delta: float) -> void:
	if _char_root == null:
		return
	_t += delta
	var sleeping: bool = RoomView.is_sleeping(activity_id)
	var target: Vector3 = _target_position()
	if not _pos_ready:
		_pos = target
		_pos_ready = true
	_pos = _pos.lerp(target, clampf(delta * 2.0, 0.0, 1.0))
	var bob: float = 0.0 if sleeping else absf(sin(_t * 2.2)) * 0.03
	_char_root.position = _pos + Vector3(0, bob, 0)
	var k: float = clampf(delta * 3.0, 0.0, 1.0)
	_char_root.rotation.y = lerp_angle(_char_root.rotation.y, _target_yaw(), k)
	_body.rotation.z = lerpf(_body.rotation.z, -PI / 2.0 if sleeping else 0.0, k)
	_apply_expression(sleeping, k)
	_zzz.visible = sleeping
	_zzz.position.y = 0.7 + sin(_t * 1.5) * 0.06
	_name_label.position.y = 1.0 if sleeping else 1.75
	_apply_lighting()
	if mode == "3d":
		_update_camera(delta)


func _target_position() -> Vector3:
	if RoomView.is_sleeping(activity_id):
		return SOFA_SLEEP_POS
	if RoomView.is_on_sofa(activity_id):
		return SOFA_SIT_POS
	var spot: Vector2 = RoomView.spot_for(activity_id, _t)
	return Vector3((spot.x - 0.5) * ROOM_W * 0.9, 0.0, -ROOM_D / 2.0 + spot.y * ROOM_D)


## Karakterin baktığı yön (0 = kameraya doğru).
func _target_yaw() -> float:
	if RoomView.tv_on(activity_id):
		return PI * 0.9
	if activity_id == "read_book":
		return PI * 0.75
	return 0.0


func _apply_expression(sleeping: bool, k: float) -> void:
	var mouth_scale := Vector3.ONE
	var mouth_y: float = 0.15
	var tilt: float = 0.0
	match emotion:
		"happiness", "excitement":
			mouth_scale = Vector3(1.5, 1.8, 1.0)
			mouth_y = 0.16
		"sadness", "loneliness", "anxiety":
			mouth_scale = Vector3(0.8, 1.0, 1.0)
			mouth_y = 0.13
			tilt = 0.25
		"anger":
			mouth_scale = Vector3(1.3, 0.6, 1.0)
		"boredom":
			mouth_scale = Vector3(0.9, 0.8, 1.0)
			tilt = 0.1
	_mouth.scale = mouth_scale
	_mouth.position.y = mouth_y
	_head.rotation.x = lerpf(_head.rotation.x, tilt, k)
	var eye_h: float = 0.15 if sleeping else 1.0
	for eye in _eyes:
		eye.scale = Vector3(1.0, eye_h, 1.0)


func _apply_lighting() -> void:
	var day: float = RoomView.day_amount(hour)
	var night: float = RoomView.night_amount(hour)
	_sun.light_energy = lerpf(0.15, 1.1, day)
	_sun.light_color = Color("8fa3d9").lerp(Color("fff1d6"), day)
	_env.ambient_light_energy = lerpf(0.25, 0.6, day)
	_lamp.light_energy = lerpf(0.0, 1.6, night)
	_lamp_mat.emission_energy_multiplier = lerpf(0.0, 1.5, night)
	_window_mat.albedo_color = Color("1b2540").lerp(Color("9ed4ff"), day)
	var on: bool = RoomView.tv_on(activity_id)
	_tv_mat.albedo_color = Color("6ec1ff") if on else Color("333a44")
	_tv_mat.emission_energy_multiplier = 1.0 if on else 0.0


## 3D modda kamera hafifçe salınır ve karaktere doğru kayar.
func _update_camera(delta: float) -> void:
	var sway: float = float(_cfg.get("sway", 0.35))
	var follow: float = float(_cfg.get("follow", 0.25))
	var cam_pos: Vector3 = _cam_base + Vector3(sin(_t * 0.15) * sway, sin(_t * 0.11) * sway * 0.3, 0.0)
	var desired_look: Vector3 = _look_base.lerp(_char_root.position + Vector3(0, 0.9, 0), follow)
	_look_current = _look_current.lerp(desired_look, clampf(delta * 1.5, 0.0, 1.0))
	_camera.look_at_from_position(cam_pos, _look_current, Vector3.UP)


# ------------------------------------------------------------------ yardımcılar

func _mat(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(parent: Node3D, box_size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return _box_mat(parent, box_size, pos, _mat(color))


func _box_mat(parent: Node3D, box_size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	return _mesh(parent, mesh, pos, material)


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	if not _shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _label3d(text: String, font_size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.35) if color.v > 0.5 else Color(1, 1, 1, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	return l


static func _vec3(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and (value as Array).size() == 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback
