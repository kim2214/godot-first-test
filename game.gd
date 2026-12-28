extends Node3D

const TITLE_SCENE := "res://title.tscn"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_T:
			get_tree().change_scene_to_file(TITLE_SCENE)
