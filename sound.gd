extends Node
## 배경음악을 틀고, 음량 설정을 적용하고 저장한다.
## 프로젝트 설정의 자동 로드(Autoload)에 Sound라는 이름으로 등록되어 있다.
## 자동 로드 노드는 씬이 바뀌어도 사라지지 않아서, 음악이 타이틀과 게임 사이에서 끊기지 않는다.
## 소리는 default_bus_layout.tres의 버스로 나뉜다: 음악은 Music, 효과음은 SFX, 둘이 Master로 모인다.

## 음량이나 음소거가 바뀌었을 때 알린다. 소리 설정 창이 받아서 표시를 맞춘다.
signal changed

# 끝나면 처음부터 반복하는 것은 music.ogg의 가져오기(Import) 설정에서 Loop를 켜 두었기 때문이다.
const MUSIC_PATH := "res://music.ogg"
const SAVE_PATH := "user://settings.cfg"
const SECTION := "sound"
# 음량을 100%로 했을 때의 음악 크기(데시벨). 효과음을 가리지 않게 작게 둔다.
const MUSIC_VOLUME_DB := -10.0

## 음량. 0(무음)~1(최대).
var music_volume := 0.7
var sfx_volume := 1.0
var muted := false


func _ready() -> void:
	# 일시정지 중에도 음악이 이어지고 M 키가 듣도록 한다.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_apply()

	var player := AudioStreamPlayer.new()
	player.stream = load(MUSIC_PATH)
	player.volume_db = MUSIC_VOLUME_DB
	player.bus = &"Music"
	add_child(player)
	player.play()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M:
			set_muted(not muted)


func set_music_volume(value: float) -> void:
	music_volume = value
	_update()


func set_sfx_volume(value: float) -> void:
	sfx_volume = value
	_update()


func set_muted(value: bool) -> void:
	muted = value
	_update()


func _update() -> void:
	_apply()
	_save()
	changed.emit()


# 귀에 들리는 크기는 데시벨 단위라서, 0~1 값을 linear_to_db로 바꿔서 버스에 준다.
func _apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), linear_to_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"), linear_to_db(sfx_volume))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), muted)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	music_volume = clampf(config.get_value(SECTION, "music", music_volume), 0.0, 1.0)
	sfx_volume = clampf(config.get_value(SECTION, "sfx", sfx_volume), 0.0, 1.0)
	muted = config.get_value(SECTION, "muted", muted)


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "music", music_volume)
	config.set_value(SECTION, "sfx", sfx_volume)
	config.set_value(SECTION, "muted", muted)
	config.save(SAVE_PATH)
