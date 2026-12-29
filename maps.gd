extends RefCounted
## 고를 수 있는 맵의 목록. 타이틀 화면이 이 순서대로 버튼을 만든다.
## 맵은 game.tscn을 상속해서 길(EnemyPath의 Curve)과 색만 바꾼 씬이다.
## 맵을 추가하려면: game.tscn을 상속한 씬을 만들어 길을 고치고, map_id를 정한 뒤, 여기에 한 줄 추가한다.

# scene: 맵 씬의 경로
# record: 최고 기록을 저장할 섹션 이름. 첫 맵은 맵이 하나뿐이던 때의 기록을 이어서 쓴다.
const MAPS := {
	"zigzag": {"name": "꼬불길", "level": "보통", "scene": "res://game.tscn", "record": "tower_defense"},
	"spiral": {"name": "소용돌이", "level": "쉬움", "scene": "res://map_spiral.tscn", "record": "tower_defense_spiral"},
	"shortcut": {"name": "지름길", "level": "어려움", "scene": "res://map_shortcut.tscn", "record": "tower_defense_shortcut"},
}
