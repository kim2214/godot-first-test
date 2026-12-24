extends Control

@onready var label: Label = $CenterContainer/Label


func _ready() -> void:
	var message := "Hello, Godot! 테스트 출력입니다."
	print(message)
	print("엔진 버전: ", Engine.get_version_info().string)
	label.text = message
