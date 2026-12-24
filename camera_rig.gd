extends Node3D

const PITCH_MIN := deg_to_rad(-75.0)
const PITCH_MAX := deg_to_rad(-5.0)

## 카메라가 따라다닐 대상.
@export var target: Node3D
## 대상의 발끝에서 얼마나 위를 바라볼지.
@export var height := 1.2
## 마우스를 1픽셀 움직였을 때 회전하는 각도(라디안).
@export var mouse_sensitivity := 0.003
## 대상을 따라가는 속도. 클수록 바짝 붙는다.
@export var follow_speed := 10.0

@onready var spring_arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
	if target:
		global_position = _focus_point()
		# 카메라 팔이 대상 자신에게 걸려 줄어들지 않도록 제외한다.
		var body := target as CollisionObject3D
		if body:
			spring_arm.add_excluded_object(body.get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if target == null:
		return
	var weight := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(_focus_point(), weight)


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		rotate_view(event.screen_relative)
	elif event.is_action_pressed("ui_cancel"):
		# Esc: 커서를 풀어 준다.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not captured:
		# 화면을 클릭하면 다시 시점 조작으로 돌아온다.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## 좌우(yaw)는 리그 전체를, 위아래(pitch)는 카메라 팔만 돌린다.
func rotate_view(mouse_delta: Vector2) -> void:
	rotation.y -= mouse_delta.x * mouse_sensitivity
	var pitch := spring_arm.rotation.x - mouse_delta.y * mouse_sensitivity
	spring_arm.rotation.x = clampf(pitch, PITCH_MIN, PITCH_MAX)


func _focus_point() -> Vector3:
	return target.global_position + Vector3.UP * height
