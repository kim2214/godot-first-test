class_name Enemy
extends PathFollow3D
## 길(Path3D)을 따라 걷는 적.
## PathFollow3D는 부모 Path3D의 곡선 위에서만 움직이므로, 반드시 Path3D의 자식으로 넣어야 한다.

## 길 끝(지켜야 하는 곳)에 도착했을 때 알린다. 생명을 깎는 처리는 game.gd가 한다.
signal reached_goal
## 체력이 다 떨어져 쓰러졌을 때 알린다.
signal died

## 걷는 속도(초당 미터).
@export var speed := 3.0
## 최대 체력.
@export var max_health := 5

var health := 0

@onready var health_bar: MeshInstance3D = $HealthBar
@onready var hitbox: Area3D = $Hitbox


func _ready() -> void:
	health = max_health
	# 체력 막대는 한 번이라도 맞은 뒤에만 보여 준다.
	health_bar.hide()


func _process(delta: float) -> void:
	# progress는 길의 시작점에서부터 걸어온 거리다.
	progress += speed * delta
	# 적이 모퉁이를 돌아도 체력 막대는 항상 화면과 나란히 있도록 회전을 되돌린다.
	health_bar.global_rotation = Vector3.ZERO
	# progress_ratio는 0(시작)~1(끝) 사이의 값이다.
	if progress_ratio >= 1.0:
		reached_goal.emit()
		queue_free()


## 타워가 겨눌 지점(몸통 가운데).
func hit_point() -> Vector3:
	return hitbox.global_position


## 타워가 공격할 때 부른다.
func take_damage(amount: int) -> void:
	# 같은 순간에 여러 타워에게 맞아도 한 번만 쓰러지게 한다.
	if health <= 0:
		return
	health -= amount
	health_bar.show()
	health_bar.scale.x = maxf(float(health) / max_health, 0.0)
	if health <= 0:
		died.emit()
		queue_free()
