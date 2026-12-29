extends PanelContainer
## 음악·효과음 음량과 음소거를 바꾸는 창. 타이틀과 게임 화면에서 같이 쓴다.
## 실제 음량은 자동 로드인 Sound(sound.gd)가 관리하고, 여기서는 값을 보여 주고 바꾸기만 한다.

## 이 창을 열고 닫는 버튼. 비워 두면 창이 항상 열려 있다.
@export var toggle_button: Button

@onready var music_slider: HSlider = $Rows/MusicRow/Slider
@onready var music_value: Label = $Rows/MusicRow/Value
@onready var sfx_slider: HSlider = $Rows/SfxRow/Slider
@onready var sfx_value: Label = $Rows/SfxRow/Value
@onready var mute_check: CheckBox = $Rows/MuteCheck
@onready var test_sound: AudioStreamPlayer = $TestSound


func _ready() -> void:
	_refresh()
	Sound.changed.connect(_refresh)
	music_slider.value_changed.connect(Sound.set_music_volume)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	mute_check.toggled.connect(Sound.set_muted)
	if toggle_button != null:
		hide()
		toggle_button.pressed.connect(_on_toggle_pressed)


func _on_sfx_changed(value: float) -> void:
	Sound.set_sfx_volume(value)
	# 얼마나 큰지 바로 알 수 있게 소리를 한 번 들려준다.
	test_sound.play()


func _on_toggle_pressed() -> void:
	visible = not visible


# 표시를 지금 설정에 맞춘다. no_signal을 쓰면 값을 맞추는 동안 바뀜 신호가 다시 나가지 않는다.
func _refresh() -> void:
	music_slider.set_value_no_signal(Sound.music_volume)
	sfx_slider.set_value_no_signal(Sound.sfx_volume)
	mute_check.set_pressed_no_signal(Sound.muted)
	music_value.text = "%d%%" % roundi(Sound.music_volume * 100.0)
	sfx_value.text = "%d%%" % roundi(Sound.sfx_volume * 100.0)
	if toggle_button != null:
		toggle_button.text = "소리: 꺼짐" if Sound.muted else "소리 설정"
