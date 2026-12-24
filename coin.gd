extends Area3D

signal collected

const SPIN_SPEED := 3.0

@onready var collect_sound: AudioStreamPlayer = $CollectSound


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(SPIN_SPEED * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		# 다시 닿아도 중복으로 세지 않도록 감지를 끄고, 모습만 먼저 숨긴다.
		set_deferred("monitoring", false)
		hide()
		collected.emit()
		# 바로 삭제하면 소리도 끊기므로 재생이 끝난 뒤에 삭제한다.
		collect_sound.play()
		await collect_sound.finished
		queue_free()
