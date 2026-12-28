extends PathFollow3D
## 길(Path3D)을 따라 걷는 적.
## PathFollow3D는 부모 Path3D의 곡선 위에서만 움직이므로, 반드시 Path3D의 자식으로 넣어야 한다.

## 길 끝(지켜야 하는 곳)에 도착했을 때 알린다. 생명을 깎는 처리는 game.gd가 한다.
signal reached_goal

## 걷는 속도(초당 미터).
@export var speed := 3.0


func _process(delta: float) -> void:
	# progress는 길의 시작점에서부터 걸어온 거리다.
	progress += speed * delta
	# progress_ratio는 0(시작)~1(끝) 사이의 값이다.
	if progress_ratio >= 1.0:
		reached_goal.emit()
		queue_free()
