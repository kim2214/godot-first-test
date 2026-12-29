extends RefCounted
## 최고 기록을 파일에 저장하고 불러온다.
## 맵마다 따로 기록하며, 어느 맵의 기록인지는 section(maps.gd의 record 값)으로 구분한다.
## user:// 는 Godot이 게임마다 마련해 주는 저장 전용 폴더다.

const SAVE_PATH := "user://records.cfg"


## 저장된 최고 기록을 {"waves": 막아 낸 웨이브 수, "lives": 남은 생명}으로 돌려준다.
## 기록이 없으면 빈 Dictionary.
static func load_best(section: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or not config.has_section_key(section, "waves"):
		return {}
	return {
		"waves": int(config.get_value(section, "waves")),
		"lives": int(config.get_value(section, "lives", 0)),
	}


## 이번 기록이 최고 기록이면 저장하고 true를 돌려준다.
## 웨이브를 더 많이 막았거나, 같은 웨이브에서 생명이 더 많이 남았으면 더 좋은 기록이다.
static func submit(section: String, waves: int, lives: int) -> bool:
	# 한 웨이브도 못 막았으면 기록으로 치지 않는다.
	if waves <= 0:
		return false
	var best := load_best(section)
	if not best.is_empty():
		var best_waves: int = best["waves"]
		var best_lives: int = best["lives"]
		if waves < best_waves or (waves == best_waves and lives <= best_lives):
			return false

	# 파일에 있던 다른 내용은 그대로 두고 이 섹션만 바꾼다.
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(section, "waves", waves)
	config.set_value(section, "lives", lives)
	config.save(SAVE_PATH)
	return true


## 무한 모드에서 가장 멀리 막아 낸 웨이브. 기록이 없으면 0.
static func load_endless(section: String) -> int:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return 0
	return int(config.get_value(section, "endless", 0))


## 무한 모드 기록이 더 좋아졌으면 저장하고 true를 돌려준다.
static func submit_endless(section: String, waves: int) -> bool:
	if waves <= load_endless(section):
		return false
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(section, "endless", waves)
	config.save(SAVE_PATH)
	return true
