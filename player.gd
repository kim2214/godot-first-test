extends CharacterBody3D

const SPEED := 6.0
const JUMP_VELOCITY := 6.0
const TURN_SPEED := 12.0

@onready var pivot: Node3D = $Pivot


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_VELOCITY

	# 카메라가 -Z 방향을 바라보므로 입력의 위쪽이 곧 -Z(앞)이다.
	var input := _read_move_input()
	var direction := Vector3(input.x, 0.0, input.y)

	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED

	if direction.length() > 0.1:
		var target_angle := atan2(-direction.x, -direction.z)
		pivot.rotation.y = lerp_angle(pivot.rotation.y, target_angle, TURN_SPEED * delta)

	move_and_slide()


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
