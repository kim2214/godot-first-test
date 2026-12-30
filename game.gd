extends Node3D

const Records := preload("res://records.gd")
const Maps := preload("res://maps.gd")
const GOLD_POPUP := preload("res://gold_popup.tscn")
const DEATH_EFFECT := preload("res://death_effect.tscn")
# 적의 종류. 웨이브 목록에서는 여기의 이름("normal" 등)으로 가리킨다.
const ENEMY_SCENES := {
	"normal": preload("res://enemy.tscn"),
	"fast": preload("res://enemy_fast.tscn"),
	"tank": preload("res://enemy_tank.tscn"),
	"boss": preload("res://enemy_boss.tscn"),
}
# 화면에 보여 줄 종류 이름.
const ENEMY_NAMES := {"normal": "기본", "fast": "빠름", "tank": "단단함", "boss": "보스"}
const START_LIVES := 20
# 고른 타워 버튼의 글자색.
const SELECTED_COLOR := Color(1.0, 0.85, 0.2)
const START_GOLD := 100
# 첫 웨이브가 시작되기 전에 타워를 놓을 시간(초).
const FIRST_WAVE_DELAY := 10.0
# 웨이브와 웨이브 사이에 쉬는 시간(초).
const WAVE_BREAK := 6.0
# 생명이 깎일 때 화면이 붉어지는 정도(0~1)와, 다시 맑아지는 데 걸리는 시간(초).
const HURT_ALPHA := 0.25
const HURT_TIME := 0.4
# 화면이 흔들리는 폭(미터). 보스가 쓰러지거나 도착하면 크게 흔든다.
const SHAKE_SMALL := 0.25
const SHAKE_BIG := 0.6

# 웨이브 목록. 줄을 추가하면 웨이브가 늘어난다.
# interval: 적이 나오는 간격(초)
# health_scale: 적의 체력에 곱하는 배율. 뒤로 갈수록 키운다.
# spawns: [종류, 수]를 나오는 순서대로 적는다.
const WAVES: Array[Dictionary] = [
	{"interval": 1.5, "health_scale": 1.0, "spawns": [["normal", 8]]},
	{"interval": 1.2, "health_scale": 1.2, "spawns": [["normal", 8], ["fast", 5]]},
	{"interval": 1.1, "health_scale": 1.5, "spawns": [["normal", 10], ["tank", 3]]},
	{"interval": 0.9, "health_scale": 1.8, "spawns": [["fast", 12], ["normal", 8]]},
	{"interval": 0.9, "health_scale": 2.2, "spawns": [["tank", 6], ["normal", 12]]},
	{"interval": 0.8, "health_scale": 2.6, "spawns": [["fast", 10], ["tank", 6], ["normal", 10]]},
	{"interval": 0.7, "health_scale": 3.0, "spawns": [["normal", 14], ["tank", 8], ["fast", 10]]},
	{"interval": 0.8, "health_scale": 3.4, "spawns": [["normal", 15], ["tank", 5], ["boss", 1]]},
]

# 무한 모드(마지막 웨이브를 깬 뒤 이어지는 웨이브)의 적 체력. 웨이브마다 이 값을 거듭 곱한다.
const ENDLESS_HEALTH_GROWTH := 1.2
# 무한 모드에서 적이 나오는 간격이 웨이브마다 줄어드는 정도와, 더는 줄지 않는 값(초).
const ENDLESS_INTERVAL_STEP := 0.03
const ENDLESS_INTERVAL_MIN := 0.4

# 웹에서 쓰는 호환 렌더러는 같은 조명도 훨씬 밝게 그린다. 데스크톱과 색이 비슷해지도록 낮춘 값.
const COMPAT_SUN_ENERGY := 0.6
const COMPAT_SKY_ENERGY := 0.4

# 골드 글자가 뜨기 시작하는 높이(미터).
const POPUP_HEIGHT := 1.6

## 이 씬이 어느 맵인지. maps.gd에 적은 이름과 같아야 한다.
@export var map_id := "zigzag"

var lives := START_LIVES
var gold := START_GOLD
# 지금 진행 중인(또는 방금 끝난) 웨이브의 번호. 0부터 세고, 시작 전에는 -1이다.
var wave_index := -1
# 이번 웨이브에서 아직 나오지 않은 적의 종류를 나올 순서대로 담아 둔다.
var spawn_queue: Array[String] = []
# 지금 맵 위에 살아 있는 적의 수.
var enemies_alive := 0
# 다음 웨이브까지 남은 시간. 0 이하면 웨이브가 진행 중이라는 뜻이다.
var countdown_left := FIRST_WAVE_DELAY
# 게임 오버나 클리어로 끝났는지.
var finished := false
# 무한 모드로 이어서 하는 중인지, 그리고 그동안 무한 모드 기록을 새로 세웠는지.
var endless := false
var endless_record_broken := false
# 붉은 화면을 맑게 되돌리는 트윈.
var hurt_tween: Tween

@onready var enemy_path: Path3D = $EnemyPath
@onready var builder: Node3D = $Builder
@onready var spawn_timer: Timer = $SpawnTimer
@onready var camera_rig: Node3D = $CameraRig
@onready var hurt_flash: ColorRect = $HUD/HurtFlash
@onready var life_label: Label = $HUD/LifeLabel
@onready var gold_label: Label = $HUD/GoldLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var map_label: Label = $HUD/MapLabel
@onready var status_label: Label = $HUD/StatusLabel
@onready var tower_buttons: HBoxContainer = $HUD/TowerButtons
@onready var hover_label: Label = $HUD/HoverLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var endless_button: Button = $HUD/EndlessButton
@onready var hit_sound: AudioStreamPlayer = $HitSound
@onready var kill_sound: AudioStreamPlayer = $KillSound
@onready var build_sound: AudioStreamPlayer = $BuildSound
@onready var upgrade_sound: AudioStreamPlayer = $UpgradeSound
@onready var sell_sound: AudioStreamPlayer = $SellSound
@onready var wave_sound: AudioStreamPlayer = $WaveSound
@onready var win_sound: AudioStreamPlayer = $WinSound
@onready var lose_sound: AudioStreamPlayer = $LoseSound


func _ready() -> void:
	# 웨이브가 진행되는 동안 타이머가 울릴 때마다 적을 한 마리씩 내보낸다.
	spawn_timer.timeout.connect(_spawn_enemy)
	builder.tower_built.connect(_on_tower_built)
	builder.tower_upgraded.connect(_on_tower_upgraded)
	builder.tower_sold.connect(_on_tower_sold)
	builder.hover_changed.connect(_on_hover_changed)
	hover_label.text = ""
	map_label.text = "맵: %s" % Maps.MAPS[map_id]["name"]
	_create_tower_buttons()
	builder.selection_changed.connect(_update_hud)
	_adjust_light()
	message_label.hide()
	endless_button.hide()
	endless_button.pressed.connect(_continue_endless)
	_update_hud()


# 호환 렌더러(웹)에서만 조명을 낮춘다.
func _adjust_light() -> void:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	$DirectionalLight3D.light_energy = COMPAT_SUN_ENERGY
	var environment: Environment = $WorldEnvironment.environment
	environment.ambient_light_energy = COMPAT_SKY_ENERGY
	environment.background_energy_multiplier = COMPAT_SKY_ENERGY


# 타워 종류마다 버튼을 하나씩 만든다. 누르면 숫자 키를 누른 것과 똑같이 그 종류를 고른다.
func _create_tower_buttons() -> void:
	for i in builder.tower_count():
		var button := Button.new()
		button.text = "%d  %s\n%d골드" % [i + 1, builder.tower_name(i), builder.tower_cost(i)]
		button.custom_minimum_size = Vector2(130, 64)
		button.add_theme_font_size_override("font_size", 20)
		button.toggle_mode = true
		# 고른 종류는 글자를 노랗게 해서 눈에 띄게 한다.
		for color_name in ["font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(color_name, SELECTED_COLOR)
		# 버튼이 키보드 포커스를 가져가면 Space가 버튼을 눌러 버리므로 막아 둔다.
		button.focus_mode = Control.FOCUS_NONE
		# bind(i)는 "이 버튼은 i번"이라는 값을 함께 넘기게 해 준다.
		button.pressed.connect(builder.select.bind(i))
		tower_buttons.add_child(button)


func _process(delta: float) -> void:
	if finished or countdown_left <= 0.0:
		return
	countdown_left -= delta
	if countdown_left <= 0.0:
		_start_wave()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE and not finished and countdown_left > 0.0:
			# 기다리지 않고 다음 웨이브를 바로 부른다.
			_start_wave()
		elif event.physical_keycode == KEY_E and endless_button.visible:
			_continue_endless()


# 클리어한 뒤 타워, 골드, 생명을 그대로 둔 채 무한 모드로 이어 간다.
func _continue_endless() -> void:
	endless = true
	finished = false
	message_label.hide()
	endless_button.hide()
	builder.set_enabled(true)
	countdown_left = WAVE_BREAK
	_update_hud()


# index번 웨이브의 내용. 목록에 없는 뒤쪽 웨이브는 규칙에 따라 만든다.
# 무작위를 쓰지 않으므로 같은 번호의 웨이브는 언제나 같고, 기록을 공평하게 견줄 수 있다.
func _get_wave(index: int) -> Dictionary:
	if index < WAVES.size():
		return WAVES[index]
	# 무한 모드의 몇 번째 웨이브인지. 1부터 센다.
	var n := index - WAVES.size() + 1
	var last := WAVES[WAVES.size() - 1]
	# 빠른 적 -> 단단한 적 -> 보스 순서로 되풀이하고, 갈수록 수가 늘어난다.
	var spawns := []
	match n % 3:
		1:
			spawns = [["fast", 14 + n * 2], ["normal", 8 + n]]
		2:
			spawns = [["tank", 8 + n], ["normal", 10 + n]]
		0:
			spawns = [["normal", 12 + n], ["tank", 4 + n], ["boss", n / 3]]
	return {
		"interval": maxf(last["interval"] - ENDLESS_INTERVAL_STEP * n, ENDLESS_INTERVAL_MIN),
		"health_scale": last["health_scale"] * pow(ENDLESS_HEALTH_GROWTH, n),
		"spawns": spawns,
	}


func _start_wave() -> void:
	countdown_left = 0.0
	wave_index += 1
	var wave := _get_wave(wave_index)
	# [종류, 수] 목록을 한 마리씩 풀어서 줄을 세운다.
	spawn_queue.clear()
	for spawn in wave["spawns"]:
		for i in spawn[1]:
			spawn_queue.append(spawn[0])
	spawn_timer.wait_time = wave["interval"]
	spawn_timer.start()
	wave_sound.play()
	_spawn_enemy()


func _spawn_enemy() -> void:
	var wave := _get_wave(wave_index)
	var type: String = spawn_queue.pop_front()
	var enemy: Enemy = ENEMY_SCENES[type].instantiate()
	enemy.max_health = roundi(enemy.max_health * wave["health_scale"])
	enemy.reached_goal.connect(_on_enemy_reached_goal)
	# bind(enemy)로 누가 쓰러졌는지도 함께 넘겨서, 그 자리에 효과를 만들 수 있게 한다.
	enemy.died.connect(_on_enemy_died.bind(enemy))
	# 길의 자식으로 넣으면 길의 시작점에서부터 걷기 시작한다.
	enemy_path.add_child(enemy)

	enemies_alive += 1
	if spawn_queue.is_empty():
		spawn_timer.stop()
	_update_hud()


func _on_enemy_reached_goal(lives_cost: int) -> void:
	lives = maxi(lives - lives_cost, 0)
	hit_sound.play()
	_play_hurt_effect(lives_cost)
	if lives <= 0:
		_finish(false)
	_on_enemy_gone()


# 생명이 깎였다는 것을 화면 전체로 알린다: 잠깐 붉어지고 흔들린다.
func _play_hurt_effect(lives_cost: int) -> void:
	camera_rig.shake(SHAKE_BIG if lives_cost > 1 else SHAKE_SMALL)
	# 연달아 깎이면 앞의 트윈을 멈추고 처음부터 다시 붉어지게 한다.
	if hurt_tween != null:
		hurt_tween.kill()
	hurt_flash.color.a = HURT_ALPHA
	hurt_tween = create_tween()
	hurt_tween.tween_property(hurt_flash, "color:a", 0.0, HURT_TIME)


func _on_enemy_died(reward: int, enemy: Enemy) -> void:
	kill_sound.play()
	var effect := DEATH_EFFECT.instantiate()
	add_child(effect)
	effect.global_position = enemy.global_position
	effect.play(enemy.body_color, enemy.body_scale)
	_show_gold(reward, enemy.global_position + Vector3.UP * POPUP_HEIGHT * enemy.body_scale)
	# 생명을 여럿 깎는 적(보스)을 쓰러뜨리면 화면도 흔든다.
	if enemy.lives_cost > 1:
		camera_rig.shake(SHAKE_BIG)
	gold += reward
	_on_enemy_gone()


# 적이 쓰러졌거나 도착해서 맵에서 사라졌을 때: 웨이브가 끝났는지 살핀다.
func _on_enemy_gone() -> void:
	enemies_alive -= 1
	if not finished and spawn_queue.is_empty() and enemies_alive <= 0:
		if endless:
			# 도중에 그만두어도 기록이 남도록 웨이브를 막을 때마다 저장한다.
			if Records.submit_endless(_record_section(), wave_index + 1):
				endless_record_broken = true
		if wave_index == WAVES.size() - 1:
			_finish(true)
		else:
			countdown_left = WAVE_BREAK
	_update_hud()


# 골드가 늘거나(양수) 준(음수) 만큼을 그 자리에 글자로 띄운다.
func _show_gold(amount: int, at: Vector3) -> void:
	var popup := GOLD_POPUP.instantiate()
	add_child(popup)
	popup.global_position = at
	popup.play(amount)


func _on_tower_built(cost: int, at: Vector3) -> void:
	build_sound.play()
	gold -= cost
	_show_gold(-cost, at + Vector3.UP * POPUP_HEIGHT)
	_update_hud()


func _on_tower_upgraded(cost: int, at: Vector3) -> void:
	upgrade_sound.play()
	gold -= cost
	_show_gold(-cost, at + Vector3.UP * POPUP_HEIGHT)
	_update_hud()


func _on_tower_sold(refund: int, at: Vector3) -> void:
	sell_sound.play()
	gold += refund
	_show_gold(refund, at + Vector3.UP * POPUP_HEIGHT)
	_update_hud()


# 마우스를 올린 타워의 단계, 업그레이드 값, 판매 값을 보여 준다.
func _on_hover_changed() -> void:
	hover_label.text = builder.hover_text()


# 게임을 끝낸다. won이 true면 클리어, false면 게임 오버.
func _finish(won: bool) -> void:
	finished = true
	spawn_timer.stop()
	builder.set_enabled(false)
	# 남아 있는 적을 모두 치운다.
	get_tree().call_group("enemies", "queue_free")

	if endless:
		_show_endless_result()
		return

	# 끝까지 막아 낸 웨이브 수. 게임 오버라면 진행 중이던 웨이브는 세지 않는다.
	var waves_cleared := WAVES.size() if won else wave_index
	var best_line := "최고 기록 갱신!"
	if not Records.submit(_record_section(), waves_cleared, lives):
		var best := Records.load_best(_record_section())
		if best.is_empty():
			best_line = "최고 기록: 아직 없음"
		else:
			best_line = "최고 기록: 웨이브 %d 클리어 (남은 생명 %d)" % [best["waves"], best["lives"]]

	var result_line := "클리어!  남은 생명: %d" % lives
	if not won:
		result_line = "게임 오버\n웨이브 %d에서 무너졌습니다" % (wave_index + 1)
	message_label.text = "%s\n%s\nR: 다시 시작    T: 타이틀로" % [result_line, best_line]
	message_label.show()
	if won:
		win_sound.play()
		endless_button.show()
	else:
		lose_sound.play()


# 무한 모드가 끝났을 때(게임 오버)의 결과를 보여 준다. 기록은 웨이브를 막을 때마다 이미 저장했다.
func _show_endless_result() -> void:
	var best_line := "무한 모드 최고 기록 갱신!"
	if not endless_record_broken:
		var best := Records.load_endless(_record_section())
		best_line = "무한 모드 최고 기록: %s" % ("웨이브 %d" % best if best > 0 else "아직 없음")
	message_label.text = "무한 모드 종료\n웨이브 %d까지 막았습니다\n%s\nR: 다시 시작    T: 타이틀로" % [wave_index, best_line]
	message_label.show()
	lose_sound.play()


# 이 맵의 기록을 저장하는 섹션 이름.
func _record_section() -> String:
	return Maps.MAPS[map_id]["record"]


func _update_hud() -> void:
	life_label.text = "생명: %d" % lives
	gold_label.text = "골드: %d" % gold
	if endless:
		wave_label.text = "웨이브: %d (무한)" % (wave_index + 1)
	else:
		wave_label.text = "웨이브: %d / %d" % [wave_index + 1, WAVES.size()]
	# 골드가 모자라면 설치 미리보기가 빨갛게 바뀌도록 알려 준다.
	builder.gold = gold

	# 타워 버튼: 지금 고른 종류는 눌린 모양으로, 골드가 모자란 종류는 흐리게 보여 준다.
	for i in tower_buttons.get_child_count():
		var button: Button = tower_buttons.get_child(i)
		button.set_pressed_no_signal(i == builder.selected)
		button.modulate.a = 1.0 if gold >= builder.tower_cost(i) else 0.45

	if finished:
		status_label.text = ""
	elif countdown_left > 0.0:
		status_label.text = "다음 웨이브까지 %d초  (Space: 바로 시작)\n%s" % [ceili(countdown_left), _describe_wave(wave_index + 1)]
	else:
		status_label.text = "남은 적: %d" % (spawn_queue.size() + enemies_alive)


# 그 웨이브에 어떤 적이 몇 마리 나오는지 한 줄로 알려 준다. 예: "기본 8 · 빠름 5"
func _describe_wave(index: int) -> String:
	var parts: Array[String] = []
	for spawn in _get_wave(index)["spawns"]:
		parts.append("%s %d" % [ENEMY_NAMES[spawn[0]], spawn[1]])
	return " · ".join(parts)
