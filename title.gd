extends Control

const Records := preload("res://records.gd")
const Maps := preload("res://maps.gd")

@onready var map_buttons: HBoxContainer = $CenterContainer/VBoxContainer/MapButtons
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton


func _ready() -> void:
	# 게임에서 돌아왔을 때 숨겨져 있던 커서를 다시 보이게 한다.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	for map_id in Maps.MAPS:
		_add_map_button(Maps.MAPS[map_id])
	quit_button.pressed.connect(_on_quit_pressed)
	# 웹 브라우저에서는 게임이 스스로 창을 닫을 수 없으므로 종료 버튼을 숨긴다.
	quit_button.visible = not OS.has_feature("web")
	# 포커스를 주면 화살표로 맵을 옮겨 고르고 Enter나 Space로 바로 시작할 수 있다.
	map_buttons.get_child(0).grab_focus()


# 맵 하나를 고르는 버튼. 이름, 난이도, 그 맵의 최고 기록을 보여 준다.
func _add_map_button(map: Dictionary) -> void:
	var record_text := "기록 없음"
	var best := Records.load_best(map["record"])
	if not best.is_empty():
		record_text = "최고: 웨이브 %d (생명 %d)" % [best["waves"], best["lives"]]

	# 무한 모드 기록은 있을 때만 한 줄 더 보여 준다.
	var endless := Records.load_endless(map["record"])
	if endless > 0:
		record_text += "\n무한: 웨이브 %d" % endless

	var button := Button.new()
	button.text = "%s\n%s\n%s" % [map["name"], map["level"], record_text]
	button.custom_minimum_size = Vector2(280, 160)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(_on_map_pressed.bind(map["scene"]))
	map_buttons.add_child(button)


func _on_map_pressed(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


func _on_quit_pressed() -> void:
	get_tree().quit()
