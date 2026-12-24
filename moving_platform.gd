extends AnimatableBody3D

## 시작 위치에서 얼마나 떨어진 곳까지 이동할지.
@export var move_offset := Vector3(0, 0, 4)
## 한쪽 끝에서 반대쪽 끝까지 가는 데 걸리는 시간(초).
@export var duration := 4.0
## 양쪽 끝에서 멈춰 있는 시간(초).
@export var wait_time := 1.5


func _ready() -> void:
	var start := position
	var tween := create_tween().set_loops()
	# 물리 프레임에 맞춰 움직여야 위에 탄 캐릭터가 함께 실려 간다.
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(wait_time)
	tween.tween_property(self, "position", start + move_offset, duration)
	tween.tween_interval(wait_time)
	tween.tween_property(self, "position", start, duration)
