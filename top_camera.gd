extends Node3D
## 위에서 비스듬히 내려다보는 카메라.
## 이 노드(리그)가 바닥 위를 움직이고, 자식 카메라는 리그에서 뒤로 물러나 리그를 바라본다.

# 카메라가 아래를 내려다보는 각도.
const PITCH := deg_to_rad(-60.0)
# 흔들림이 잦아드는 빠르기(초당 미터).
const SHAKE_FADE := 1.2

## 화면을 옮기는 속도(초당 미터).
@export var pan_speed := 15.0
## 맵 중심에서 얼마나 멀리까지 옮길 수 있는지.
@export var pan_limit := 12.0
## 가장 가까이 당겼을 때의 거리.
@export var zoom_min := 12.0
## 가장 멀리 밀었을 때의 거리.
@export var zoom_max := 40.0
## 휠 한 칸에 바뀌는 거리.
@export var zoom_step := 2.0
## 시작할 때의 거리.
@export var distance := 30.0

# 지금 화면이 흔들리는 폭(미터). 0이면 흔들리지 않는다.
var shake_amount := 0.0

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	# 타워를 클릭해서 놓아야 하므로 커서는 항상 보이게 둔다.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_apply_zoom()


func _process(delta: float) -> void:
	var input := _read_move_input()
	position.x = clampf(position.x + input.x * pan_speed * delta, -pan_limit, pan_limit)
	position.z = clampf(position.z + input.y * pan_speed * delta, -pan_limit, pan_limit)

	# 카메라의 위치는 그대로 두고 화면만 아무 방향으로 조금씩 밀어서 흔든다.
	shake_amount = maxf(shake_amount - SHAKE_FADE * delta, 0.0)
	camera.h_offset = randf_range(-shake_amount, shake_amount)
	camera.v_offset = randf_range(-shake_amount, shake_amount)


## 화면을 흔든다. amount는 흔들리는 폭(미터)이고, 저절로 잦아든다.
func shake(amount: float) -> void:
	shake_amount = maxf(shake_amount, amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance -= zoom_step
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance += zoom_step
		else:
			return
		distance = clampf(distance, zoom_min, zoom_max)
		_apply_zoom()


# 카메라를 내려다보는 각도로 돌리고, 바라보는 방향의 반대쪽으로 distance만큼 물린다.
func _apply_zoom() -> void:
	camera.rotation.x = PITCH
	camera.position = Vector3(0.0, -sin(PITCH), cos(PITCH)) * distance


func _read_move_input() -> Vector2:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		input.y += 1.0
	return input.limit_length(1.0)
