extends Label3D
## 골드가 늘거나 준 자리에서 떠오르는 글자. 예: "+5G", "-50G". 다 떠오르면 스스로 사라진다.

# 떠오르는 시간(초)과 높이(미터).
const POPUP_TIME := 0.8
const POPUP_RISE := 1.6
const COLOR_GAIN := Color(1.0, 0.85, 0.2)
const COLOR_SPEND := Color(1.0, 0.4, 0.35)


## 씬 트리에 넣고 위치를 정한 다음에 부른다. amount가 음수면 쓴 골드다.
func play(amount: int) -> void:
	# %+d는 양수에도 + 기호를 붙인다.
	text = "%+dG" % amount
	modulate = COLOR_GAIN if amount >= 0 else COLOR_SPEND

	# 트윈은 값을 정해진 시간 동안 부드럽게 바꿔 준다. set_parallel을 켜면 모두 동시에 진행된다.
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + POPUP_RISE, POPUP_TIME) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	# 절반쯤 떠오른 뒤부터 흐려진다.
	var fade_time := POPUP_TIME / 2.0
	tween.tween_property(self, "modulate:a", 0.0, fade_time).set_delay(fade_time)
	tween.tween_property(self, "outline_modulate:a", 0.0, fade_time).set_delay(fade_time)
	# chain 뒤의 동작은 위의 것이 모두 끝난 다음에 실행된다.
	tween.chain().tween_callback(queue_free)
