extends Node3D

const ENEMY_SCENE := preload("res://enemy.tscn")
const TITLE_SCENE := "res://title.tscn"
const START_LIVES := 20

var lives := START_LIVES

@onready var enemy_path: Path3D = $EnemyPath
@onready var spawn_timer: Timer = $SpawnTimer
@onready var life_label: Label = $HUD/LifeLabel
@onready var hit_sound: AudioStreamPlayer = $HitSound
@onready var kill_sound: AudioStreamPlayer = $KillSound


func _ready() -> void:
	# 타이머가 울릴 때마다 적을 한 마리씩 내보낸다. 간격은 SpawnTimer의 Wait Time으로 바꾼다.
	spawn_timer.timeout.connect(_spawn_enemy)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_T:
			get_tree().change_scene_to_file(TITLE_SCENE)


func _spawn_enemy() -> void:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.reached_goal.connect(_on_enemy_reached_goal)
	enemy.died.connect(_on_enemy_died)
	# 길의 자식으로 넣으면 길의 시작점에서부터 걷기 시작한다.
	enemy_path.add_child(enemy)


func _on_enemy_reached_goal() -> void:
	lives = maxi(lives - 1, 0)
	hit_sound.play()
	_update_hud()


func _on_enemy_died() -> void:
	kill_sound.play()


func _update_hud() -> void:
	life_label.text = "생명: %d" % lives
