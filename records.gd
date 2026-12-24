extends RefCounted
## 최고 기록을 파일에 저장하고 불러온다.
## user:// 는 Godot이 게임마다 마련해 주는 저장 전용 폴더다.

const SAVE_PATH := "user://records.cfg"
const SECTION := "best"


## 저장된 최고 기록을 {"time": 초, "fails": 횟수}로 돌려준다. 기록이 없으면 빈 Dictionary.
static func load_best() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or not config.has_section_key(SECTION, "time"):
		return {}
	return {
		"time": float(config.get_value(SECTION, "time")),
		"fails": int(config.get_value(SECTION, "fails", 0)),
	}


## 이번 기록이 최고 기록(더 짧은 시간)이면 저장하고 true를 돌려준다.
static func submit(time: float, fails: int) -> bool:
	var best := load_best()
	if not best.is_empty() and time >= float(best["time"]):
		return false
	var config := ConfigFile.new()
	config.set_value(SECTION, "time", time)
	config.set_value(SECTION, "fails", fails)
	config.save(SAVE_PATH)
	return true
