class_name EnemyPath
extends Path3D
## 적이 지나갈 길.
## 길의 모양은 에디터에서 이 노드를 선택하고 Curve의 점을 옮기거나 추가해서 바꾼다.
## 게임을 실행하면 점과 점 사이에 길 모양의 판을 자동으로 깔아 준다.

const ROAD_HEIGHT := 0.1
const MARKER_RADIUS := 1.3
const MARKER_HEIGHT := 0.4

## 길의 폭.
@export var road_width := 2.0
@export var road_color := Color(0.78, 0.68, 0.48)
## 적이 나오는 곳 표시 색.
@export var start_color := Color(0.85, 0.25, 0.25)
## 지켜야 하는 곳 표시 색.
@export var goal_color := Color(0.25, 0.45, 0.9)


func _ready() -> void:
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = road_color

	for i in curve.point_count - 1:
		_add_road(curve.get_point_position(i), curve.get_point_position(i + 1), road_material)

	_add_marker(start_point(), start_color)
	_add_marker(goal_point(), goal_color)


## 적이 출발하는 지점(길의 첫 점).
func start_point() -> Vector3:
	return curve.get_point_position(0)


## 적이 도착하면 안 되는 지점(길의 마지막 점).
func goal_point() -> Vector3:
	return curve.get_point_position(curve.point_count - 1)


## 이 지점이 길 위이거나 길 가장자리에서 margin 이내인지 알려 준다. (타워 설치를 막을 때 쓴다)
func is_near_road(point: Vector3, margin: float) -> bool:
	var local := to_local(point)
	var closest := curve.get_closest_point(local)
	return closest.distance_to(local) < road_width / 2.0 + margin


# 두 점 사이에 납작한 상자를 놓아 길 한 구간을 만든다.
func _add_road(from: Vector3, to: Vector3, material: Material) -> void:
	var direction := to - from
	var mesh := BoxMesh.new()
	# 모서리에서 구간끼리 빈틈이 생기지 않도록 길이를 폭만큼 더 늘린다.
	mesh.size = Vector3(road_width, ROAD_HEIGHT, direction.length() + road_width)
	mesh.material = material

	var road := MeshInstance3D.new()
	road.mesh = mesh
	road.position = (from + to) / 2.0 + Vector3.UP * ROAD_HEIGHT / 2.0
	# 상자의 긴 쪽(Z축)이 진행 방향을 향하도록 돌린다.
	road.rotation.y = atan2(direction.x, direction.z)
	add_child(road)


func _add_marker(at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color

	var mesh := CylinderMesh.new()
	mesh.top_radius = MARKER_RADIUS
	mesh.bottom_radius = MARKER_RADIUS
	mesh.height = MARKER_HEIGHT
	mesh.material = material

	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.position = at + Vector3.UP * MARKER_HEIGHT / 2.0
	add_child(marker)
