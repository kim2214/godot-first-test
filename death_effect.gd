extends Node3D
## 적이 쓰러진 자리에 잠깐 나타나는 효과.
## 몸이 납작하게 찌그러지면서 파편이 튄다. 다 끝나면 스스로 사라진다.
## 적은 쓰러지는 즉시 맵에서 지워지므로, 효과는 적과 별개의 씬으로 둔다.

# 몸이 찌그러져 사라지는 시간(초).
const SQUASH_TIME := 0.18
# 크기가 1일 때 몸통 가운데의 높이.
const BODY_HEIGHT := 0.7

@onready var body: MeshInstance3D = $Body
@onready var burst: CPUParticles3D = $Burst


## 씬 트리에 넣고 위치를 정한 다음에 부른다. 쓰러진 적의 색과 크기를 넘긴다.
func play(color: Color, size: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	body.material_override = material
	burst.material_override = material

	# 큰 적일수록 파편이 많고, 크고, 멀리 튄다.
	burst.amount = roundi(12 * size)
	burst.scale_amount_min *= size
	burst.scale_amount_max *= size
	burst.initial_velocity_min *= sqrt(size)
	burst.initial_velocity_max *= sqrt(size)
	burst.position.y *= size
	burst.emitting = true

	body.scale = Vector3.ONE * size
	body.position.y = BODY_HEIGHT * size

	# 트윈은 값을 정해진 시간 동안 부드럽게 바꿔 준다. set_parallel을 켜면 모두 동시에 진행된다.
	var tween := create_tween().set_parallel()
	tween.tween_property(body, "scale", Vector3(1.6, 0.05, 1.6) * size, SQUASH_TIME)
	tween.tween_property(body, "position:y", 0.05, SQUASH_TIME)
	tween.tween_callback(body.hide).set_delay(SQUASH_TIME)
	# chain 뒤의 동작은 위의 것이 모두 끝난 다음에 실행된다.
	# 파편이 다 사라질 때까지 기다렸다가 지운다.
	tween.chain().tween_interval(burst.lifetime)
	tween.chain().tween_callback(queue_free)
