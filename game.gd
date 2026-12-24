extends Node3D

const Records := preload("res://records.gd")
const COIN_SCENE := preload("res://coin.tscn")
const TITLE_SCENE := "res://title.tscn"
const FALL_LIMIT_Y := -10.0
# 리스폰 직후 장애물에 맞지 않는 시간(초).
const INVINCIBLE_TIME := 1.5
const BLINK_INTERVAL := 0.1

# 코인이 놓일 위치. 줄을 추가하면 코인이 늘어난다.
const COIN_POSITIONS: Array[Vector3] = [
	Vector3(-6, 1, -6),
	Vector3(-8, 1, 4),
	Vector3(0, 1, 8),
	Vector3(7, 1, 6),
	Vector3(-3, 1, -10),
	Vector3(6, 2, -4),
	Vector3(11, 3, -4),
	Vector3(11, 4, -9),
	Vector3(1, 5, -3),
]

var collected := 0
var fails := 0
var invincible_left := 0.0
var elapsed := 0.0
var cleared := false
var spawn_point := Vector3.ZERO

@onready var player: CharacterBody3D = $Player
@onready var coins: Node3D = $Coins
@onready var coin_label: Label = $HUD/CoinLabel
@onready var time_label: Label = $HUD/TimeLabel
@onready var fail_label: Label = $HUD/FailLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var hit_sound: AudioStreamPlayer = $HitSound


func _ready() -> void:
	spawn_point = player.global_position

	for coin_position in COIN_POSITIONS:
		var coin: Area3D = COIN_SCENE.instantiate()
		coin.position = coin_position
		coin.collected.connect(_on_coin_collected)
		coins.add_child(coin)

	# 씬 어디에 놓였든 "hazards" 그룹에 속한 장애물을 모두 연결한다.
	for hazard in get_tree().get_nodes_in_group("hazards"):
		hazard.player_hit.connect(_on_hazard_hit)

	message_label.hide()
	_update_hud()


func _process(delta: float) -> void:
	if not cleared:
		elapsed += delta
		time_label.text = "시간: %.1f초" % elapsed

	if invincible_left > 0.0:
		invincible_left -= delta
		# 무적인 동안 캐릭터를 깜빡여서 알려 준다.
		var blink_off := fmod(invincible_left, BLINK_INTERVAL * 2.0) > BLINK_INTERVAL
		player.visible = invincible_left <= 0.0 or not blink_off

	if player.global_position.y < FALL_LIMIT_Y:
		_on_player_failed()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_T:
			get_tree().change_scene_to_file(TITLE_SCENE)


func _on_coin_collected() -> void:
	collected += 1
	_update_hud()
	if collected >= COIN_POSITIONS.size():
		cleared = true
		var best_line := "최고 기록 갱신!"
		if not Records.submit(elapsed, fails):
			best_line = "최고 기록: %.1f초" % Records.load_best()["time"]
		message_label.text = "클리어! 기록: %.1f초 (실패 %d회)\n%s\nR: 다시 시작    T: 타이틀로" % [elapsed, fails, best_line]
		message_label.show()


func _on_hazard_hit() -> void:
	# 무적 시간에는 장애물을 무시한다. (낙하는 무적과 상관없이 항상 리스폰)
	if invincible_left > 0.0:
		return
	_on_player_failed()


# 장애물에 닿았거나 맵 밖으로 떨어졌을 때: 시작 지점으로 되돌린다.
func _on_player_failed() -> void:
	if not cleared:
		fails += 1
		_update_hud()
	hit_sound.play()
	player.global_position = spawn_point
	player.velocity = Vector3.ZERO
	invincible_left = INVINCIBLE_TIME


func _update_hud() -> void:
	coin_label.text = "코인: %d / %d" % [collected, COIN_POSITIONS.size()]
	fail_label.text = "실패: %d회" % fails
