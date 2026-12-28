extends Control

const Records := preload("res://records.gd")
const GAME_SCENE := "res://game.tscn"

@onready var best_label: Label = $CenterContainer/VBoxContainer/BestLabel
@onready var start_button: Button = $CenterContainer/VBoxContainer/StartButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton


func _ready() -> void:
	# 게임에서 돌아왔을 때 숨겨져 있던 커서를 다시 보이게 한다.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var best := Records.load_best()
	if best.is_empty():
		best_label.text = "최고 기록: 아직 없음"
	else:
		best_label.text = "최고 기록: 웨이브 %d 클리어 (남은 생명 %d)" % [best["waves"], best["lives"]]

	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	# 포커스를 주면 Enter나 Space로도 바로 시작할 수 있다.
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
