class_name Enemy
extends PathFollow3D
## 길(Path3D)을 따라 걷는 적.
## PathFollow3D는 부모 Path3D의 곡선 위에서만 움직이므로, 반드시 Path3D의 자식으로 넣어야 한다.
## 적의 종류는 인스펙터 값으로 정한다. enemy.tscn이 기본 적이고,
## enemy_fast.tscn / enemy_tank.tscn / enemy_boss.tscn은 이 씬을 상속해서 값만 바꾼 것이다.

## 길 끝(지켜야 하는 곳)에 도착했을 때 알린다. lives_cost만큼 생명을 깎는 처리는 game.gd가 한다.
signal reached_goal(lives_cost: int)
## 체력이 다 떨어져 쓰러졌을 때 알린다. reward만큼 골드를 주는 처리는 game.gd가 한다.
signal died(reward: int)

# 느려진 동안 몸에 씌우는 파란 재질. 모든 적이 하나를 같이 쓴다.
const SLOW_MATERIAL := preload("res://enemy_slow_material.tres")
# 크기가 1일 때 체력 막대가 떠 있는 높이.
const HEALTH_BAR_HEIGHT := 1.7
# 맞았을 때 하얗게 번쩍이는 시간(초)과, 그 순간 몸이 부푸는 정도.
const FLASH_TIME := 0.08
const FLASH_SCALE := 0.15

## 걷는 속도(초당 미터).
@export var speed := 3.0
## 최대 체력. 웨이브가 뒤로 갈수록 game.gd가 이 값에 배율을 곱한다.
@export var max_health := 5
## 쓰러뜨렸을 때 주는 골드.
@export var reward := 5
## 도착점에 닿았을 때 깎는 생명.
@export var lives_cost := 1
## 몸의 색.
@export var body_color := Color(0.8, 0.3, 0.3)
## 몸의 크기 배율.
@export var body_scale := 1.0

var health := 0
# 느려진 상태가 끝나기까지 남은 시간(초)과, 그동안 속도에 곱하는 값.
var slow_left := 0.0
var slow_factor := 1.0
# 번쩍임이 끝나기까지 남은 시간(초).
var flash_left := 0.0
# 평소에 몸에 씌우는, 종류별 색의 재질.
var normal_material := StandardMaterial3D.new()
# 맞은 순간에 씌우는, 하얗게 밝힌 재질.
var flash_material := StandardMaterial3D.new()

@onready var visual: Node3D = $Visual
@onready var body: MeshInstance3D = $Visual/Body
@onready var health_bar: MeshInstance3D = $HealthBar
@onready var hitbox: Area3D = $Hitbox


func _ready() -> void:
	health = max_health
	# 폭발 타워가 주변의 적을 찾을 수 있도록 그룹에 넣는다.
	add_to_group("enemies")

	# 종류에 맞는 색과 크기를 입힌다.
	normal_material.albedo_color = body_color
	flash_material.albedo_color = body_color.lerp(Color.WHITE, 0.75)
	_update_look()
	health_bar.position.y = HEALTH_BAR_HEIGHT * body_scale

	# 체력 막대는 한 번이라도 맞은 뒤에만 보여 준다.
	health_bar.hide()


func _process(delta: float) -> void:
	var current_speed := speed
	if slow_left > 0.0:
		slow_left -= delta
		current_speed *= slow_factor
		if slow_left <= 0.0:
			# 느려진 상태가 끝나면 원래 색으로 돌아온다.
			_update_look()
	if flash_left > 0.0:
		flash_left -= delta
		_update_look()

	# progress는 길의 시작점에서부터 걸어온 거리다.
	progress += current_speed * delta
	# 적이 모퉁이를 돌아도 체력 막대는 항상 화면과 나란히 있도록 회전을 되돌린다.
	health_bar.global_rotation = Vector3.ZERO
	# progress_ratio는 0(시작)~1(끝) 사이의 값이다.
	if progress_ratio >= 1.0:
		reached_goal.emit(lives_cost)
		queue_free()


## 타워가 겨눌 지점(몸통 가운데).
func hit_point() -> Vector3:
	return hitbox.global_position


## 감속 타워가 맞혔을 때 부른다. duration초 동안 속도가 factor배가 된다.
func apply_slow(factor: float, duration: float) -> void:
	slow_factor = factor
	slow_left = duration
	_update_look()


func is_slowed() -> bool:
	return slow_left > 0.0


## 타워가 공격할 때 부른다.
func take_damage(amount: int) -> void:
	# 같은 순간에 여러 타워에게 맞아도 한 번만 쓰러지게 한다.
	if health <= 0:
		return
	health -= amount
	health_bar.show()
	health_bar.scale.x = maxf(float(health) / max_health, 0.0)
	if health <= 0:
		died.emit(reward)
		queue_free()
		return
	flash_left = FLASH_TIME
	_update_look()


# 지금 상태에 맞는 색과 크기를 몸에 입힌다. 번쩍임이 감속의 파란색보다 먼저다.
func _update_look() -> void:
	var flash := maxf(flash_left / FLASH_TIME, 0.0)
	visual.scale = Vector3.ONE * body_scale * (1.0 + FLASH_SCALE * flash)
	if flash > 0.0:
		body.material_override = flash_material
	elif is_slowed():
		body.material_override = SLOW_MATERIAL
	else:
		body.material_override = normal_material
