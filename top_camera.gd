extends Node3D
## 위에서 비스듬히 내려다보는 카메라.
## 이 노드(리그)가 바닥 위를 움직이고, 자식 카메라는 리그에서 뒤로 물러나 리그를 바라본다.

# 카메라가 아래를 내려다보는 각도.
const PITCH := deg_to_rad(-60.0)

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

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	# 타워를 클릭해서 놓아야 하므로 커서는 항상 보이게 둔다.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_apply_zoom()


func _process(delta: float) -> void:
	var input := _read_move_input()
	position.x = clampf(position.x + input.x * pan_speed * delta, -pan_limit, pan_limit)
	position.z = clampf(position.z + input.y * pan_speed * delta, -pan_limit, pan_limit)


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
