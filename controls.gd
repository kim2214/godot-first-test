extends HBoxContainer
## 일시정지와 2배속 버튼, 그리고 다시 시작·타이틀 단축키.
## 게임이 멈춰 있는 동안에도 눌려야 하므로 이 노드는 Process Mode를 Always로 둔다.
## (다른 노드는 기본값인 Inherit이라 get_tree().paused가 true인 동안 멈춘다.)

const TITLE_SCENE := "res://title.tscn"
# 빠르게 돌릴 때의 배속.
const FAST_SCALE := 2.0

## 멈춰 있는 동안 화면 가운데에 보여 줄 글자.
@export var pause_label: Label

@onready var pause_button: Button = $PauseButton
@onready var speed_button: Button = $SpeedButton


func _ready() -> void:
	pause_button.pressed.connect(toggle_pause)
	speed_button.pressed.connect(toggle_speed)
	_refresh()


func _exit_tree() -> void:
	# 다시 시작하거나 타이틀로 나갈 때 멈춤과 배속이 다음 화면까지 따라가지 않게 되돌린다.
	Engine.time_scale = 1.0
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_P:
				toggle_pause()
			KEY_F:
				toggle_speed()
			KEY_R:
				get_tree().reload_current_scene()
			KEY_T:
				get_tree().change_scene_to_file(TITLE_SCENE)


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	_refresh()


## Engine.time_scale을 바꾸면 게임 전체의 시간이 그만큼 빠르게 흐른다.
func toggle_speed() -> void:
	Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else FAST_SCALE
	_refresh()


func _refresh() -> void:
	var paused := get_tree().paused
	pause_button.text = "계속 (P)" if paused else "일시정지 (P)"
	speed_button.text = "속도 ×%d (F)" % roundi(Engine.time_scale)
	pause_label.visible = paused
