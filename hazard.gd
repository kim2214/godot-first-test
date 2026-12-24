extends Area3D

## 플레이어가 닿았을 때 알린다. 실제 처리(리스폰 등)는 game.gd가 한다.
signal player_hit

const SPIN_SPEED := 4.0

## 시작 위치에서 얼마나 떨어진 곳까지 왕복할지.
@export var move_offset := Vector3(6, 0, 0)
## 한쪽 끝에서 반대쪽 끝까지 가는 데 걸리는 시간(초).
@export var duration := 3.0

@onready var visual: Node3D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)

	var start := position
	var tween := create_tween().set_loops()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", start + move_offset, duration)
	tween.tween_property(self, "position", start, duration)


func _process(delta: float) -> void:
	visual.rotate_y(SPIN_SPEED * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		player_hit.emit()
