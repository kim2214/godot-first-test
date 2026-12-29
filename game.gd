extends Node3D

const Records := preload("res://records.gd")
const ENEMY_SCENE := preload("res://enemy.tscn")
const TITLE_SCENE := "res://title.tscn"
const START_LIVES := 20
const START_GOLD := 100
# 적 한 마리를 잡았을 때 받는 골드.
const KILL_REWARD := 5
# 첫 웨이브가 시작되기 전에 타워를 놓을 시간(초).
const FIRST_WAVE_DELAY := 10.0
# 웨이브와 웨이브 사이에 쉬는 시간(초).
const WAVE_BREAK := 6.0

# 웨이브 목록. 줄을 추가하면 웨이브가 늘어난다.
# count: 적의 수, interval: 나오는 간격(초), health: 적의 체력, speed: 걷는 속도
const WAVES: Array[Dictionary] = [
	{"count": 8, "interval": 1.5, "health": 5, "speed": 3.0},
	{"count": 12, "interval": 1.2, "health": 6, "speed": 3.0},
	{"count": 15, "interval": 1.0, "health": 8, "speed": 3.0},
	{"count": 18, "interval": 0.9, "health": 10, "speed": 3.5},
	{"count": 22, "interval": 0.8, "health": 13, "speed": 3.5},
	{"count": 30, "interval": 0.7, "health": 16, "speed": 4.0},
]

var lives := START_LIVES
var gold := START_GOLD
# 지금 진행 중인(또는 방금 끝난) 웨이브의 번호. 0부터 세고, 시작 전에는 -1이다.
var wave_index := -1
# 이번 웨이브에서 아직 나오지 않은 적의 수.
var to_spawn := 0
# 지금 맵 위에 살아 있는 적의 수.
var enemies_alive := 0
# 다음 웨이브까지 남은 시간. 0 이하면 웨이브가 진행 중이라는 뜻이다.
var countdown_left := FIRST_WAVE_DELAY
# 게임 오버나 클리어로 끝났는지.
var finished := false

@onready var enemy_path: Path3D = $EnemyPath
@onready var builder: Node3D = $Builder
@onready var spawn_timer: Timer = $SpawnTimer
@onready var life_label: Label = $HUD/LifeLabel
@onready var gold_label: Label = $HUD/GoldLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var status_label: Label = $HUD/StatusLabel
@onready var tower_label: Label = $HUD/TowerLabel
@onready var hover_label: Label = $HUD/HoverLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var hit_sound: AudioStreamPlayer = $HitSound
@onready var kill_sound: AudioStreamPlayer = $KillSound


func _ready() -> void:
	# 웨이브가 진행되는 동안 타이머가 울릴 때마다 적을 한 마리씩 내보낸다.
	spawn_timer.timeout.connect(_spawn_enemy)
	builder.tower_built.connect(_on_gold_spent)
	builder.tower_upgraded.connect(_on_gold_spent)
	builder.tower_sold.connect(_on_gold_refunded)
	builder.hover_changed.connect(_on_hover_changed)
	hover_label.text = ""
	builder.selection_changed.connect(_update_hud)
	message_label.hide()
	_update_hud()


func _process(delta: float) -> void:
	if finished or countdown_left <= 0.0:
		return
	countdown_left -= delta
	if countdown_left <= 0.0:
		_start_wave()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_T:
			get_tree().change_scene_to_file(TITLE_SCENE)
		elif event.physical_keycode == KEY_SPACE and not finished and countdown_left > 0.0:
			# 기다리지 않고 다음 웨이브를 바로 부른다.
			_start_wave()


func _start_wave() -> void:
	countdown_left = 0.0
	wave_index += 1
	var wave := WAVES[wave_index]
	to_spawn = wave["count"]
	spawn_timer.wait_time = wave["interval"]
	spawn_timer.start()
	_spawn_enemy()


func _spawn_enemy() -> void:
	var wave := WAVES[wave_index]
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.max_health = wave["health"]
	enemy.speed = wave["speed"]
	enemy.reached_goal.connect(_on_enemy_reached_goal)
	enemy.died.connect(_on_enemy_died)
	# 길의 자식으로 넣으면 길의 시작점에서부터 걷기 시작한다.
	enemy_path.add_child(enemy)

	enemies_alive += 1
	to_spawn -= 1
	if to_spawn <= 0:
		spawn_timer.stop()
	_update_hud()


func _on_enemy_reached_goal() -> void:
	lives = maxi(lives - 1, 0)
	hit_sound.play()
	if lives <= 0:
		_finish(false)
	_on_enemy_gone()


func _on_enemy_died() -> void:
	kill_sound.play()
	gold += KILL_REWARD
	_on_enemy_gone()


# 적이 쓰러졌거나 도착해서 맵에서 사라졌을 때: 웨이브가 끝났는지 살핀다.
func _on_enemy_gone() -> void:
	enemies_alive -= 1
	if not finished and to_spawn <= 0 and enemies_alive <= 0:
		if wave_index >= WAVES.size() - 1:
			_finish(true)
		else:
			countdown_left = WAVE_BREAK
	_update_hud()


# 타워를 세우거나 업그레이드했을 때.
func _on_gold_spent(cost: int) -> void:
	gold -= cost
	_update_hud()


# 타워를 팔았을 때.
func _on_gold_refunded(refund: int) -> void:
	gold += refund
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

	# 끝까지 막아 낸 웨이브 수. 게임 오버라면 진행 중이던 웨이브는 세지 않는다.
	var waves_cleared := WAVES.size() if won else wave_index
	var best_line := "최고 기록 갱신!"
	if not Records.submit(waves_cleared, lives):
		var best := Records.load_best()
		if best.is_empty():
			best_line = "최고 기록: 아직 없음"
		else:
			best_line = "최고 기록: 웨이브 %d 클리어 (남은 생명 %d)" % [best["waves"], best["lives"]]

	var result_line := "클리어!  남은 생명: %d" % lives
	if not won:
		result_line = "게임 오버\n웨이브 %d에서 무너졌습니다" % (wave_index + 1)
	message_label.text = "%s\n%s\nR: 다시 시작    T: 타이틀로" % [result_line, best_line]
	message_label.show()


func _update_hud() -> void:
	life_label.text = "생명: %d" % lives
	gold_label.text = "골드: %d" % gold
	wave_label.text = "웨이브: %d / %d" % [maxi(wave_index + 1, 0), WAVES.size()]
	# 골드가 모자라면 설치 미리보기가 빨갛게 바뀌도록 알려 준다.
	builder.gold = gold

	# 타워 종류 목록. 지금 고른 종류 앞에 ▶를 붙인다.
	var parts: Array[String] = []
	for i in builder.tower_count():
		var mark := "▶" if i == builder.selected else "  "
		parts.append("%s%d %s (%d골드)" % [mark, i + 1, builder.tower_name(i), builder.tower_cost(i)])
	tower_label.text = "      ".join(parts)

	if finished:
		status_label.text = ""
	elif countdown_left > 0.0:
		status_label.text = "다음 웨이브까지 %d초  (Space: 바로 시작)" % ceili(countdown_left)
	else:
		status_label.text = "남은 적: %d" % (to_spawn + enemies_alive)
