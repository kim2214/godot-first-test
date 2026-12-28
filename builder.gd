extends Node3D
## 마우스로 타워를 설치한다.
## 바닥을 2m짜리 칸으로 나누고, 마우스가 가리키는 칸에 설치 미리보기를 보여 준다.
## 골드는 game.gd가 관리한다. 여기서는 affordable 값만 보고 설치 가능 여부를 정한다.

## 타워를 하나 세웠을 때 알린다. game.gd가 이 신호를 받고 골드를 깎는다.
signal tower_built(cost: int)

const TOWER_SCENE := preload("res://tower.tscn")
const TOWER_COST := 50
const CELL_SIZE := 2.0
# 맵 중심에서 가장 바깥 칸까지의 칸 수. (바닥이 30m이므로 가운데 칸 + 양쪽 7칸)
const MAX_CELL := 7
# 길 가장자리에서 이만큼은 떨어져야 설치할 수 있다.
const ROAD_MARGIN := 0.8
const MARKER_HEIGHT := 0.04
const COLOR_OK := Color(0.3, 0.9, 0.4, 0.55)
const COLOR_BLOCKED := Color(0.95, 0.3, 0.3, 0.55)

## 타워를 세울 수 없는 길.
@export var enemy_path: EnemyPath

## 골드가 타워 값 이상 있는지. game.gd가 골드가 바뀔 때마다 갱신한다.
var affordable := true
# 칸(Vector2i) -> 그 칸에 세워진 타워.
var towers := {}
# 지금 마우스가 가리키는 칸. 맵 밖이면 has_cell이 false다.
var has_cell := false
var hovered_cell := Vector2i.ZERO
# 사거리를 보여 주고 있는 기존 타워.
var hovered_tower: Node3D = null

var ghost: Node3D
var marker: MeshInstance3D
var marker_material := StandardMaterial3D.new()


func _ready() -> void:
	# 미리보기용 타워: 모양과 사거리만 보여 주고, 적을 쏘지는 않는다.
	ghost = TOWER_SCENE.instantiate()
	add_child(ghost)
	ghost.process_mode = Node.PROCESS_MODE_DISABLED
	ghost.set_range_visible(true)
	ghost.hide()

	# 칸 표시: 설치할 수 있으면 초록, 없으면 빨강.
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := BoxMesh.new()
	mesh.size = Vector3(CELL_SIZE, MARKER_HEIGHT, CELL_SIZE)
	mesh.material = marker_material
	marker = MeshInstance3D.new()
	marker.mesh = mesh
	add_child(marker)
	marker.hide()


func _process(_delta: float) -> void:
	var ground: Variant = _mouse_on_ground()
	has_cell = false
	if ground != null:
		hovered_cell = Vector2i(roundi(ground.x / CELL_SIZE), roundi(ground.z / CELL_SIZE))
		has_cell = absi(hovered_cell.x) <= MAX_CELL and absi(hovered_cell.y) <= MAX_CELL

	var existing: Node3D = towers.get(hovered_cell) if has_cell else null
	_set_hovered_tower(existing)

	# 맵 밖이거나 이미 타워가 있는 칸에서는 미리보기를 숨긴다.
	if not has_cell or existing != null:
		ghost.hide()
		marker.hide()
		return

	var center := _cell_center(hovered_cell)
	ghost.position = center
	ghost.show()
	marker.position = center + Vector3.UP * 0.14
	marker_material.albedo_color = COLOR_OK if _can_build(hovered_cell) else COLOR_BLOCKED
	marker.show()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if has_cell and _can_build(hovered_cell):
			_build(hovered_cell)


## 설치 기능을 켜거나 끈다. 게임이 끝나면 game.gd가 꺼 준다.
func set_enabled(enabled: bool) -> void:
	set_process(enabled)
	set_process_unhandled_input(enabled)
	if not enabled:
		has_cell = false
		ghost.hide()
		marker.hide()
		_set_hovered_tower(null)


func _can_build(cell: Vector2i) -> bool:
	if not affordable or towers.has(cell):
		return false
	return not enemy_path.is_near_road(_cell_center(cell), ROAD_MARGIN)


func _build(cell: Vector2i) -> void:
	var tower: Node3D = TOWER_SCENE.instantiate()
	tower.position = _cell_center(cell)
	add_child(tower)
	towers[cell] = tower
	tower_built.emit(TOWER_COST)


func _cell_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_SIZE, 0.0, cell.y * CELL_SIZE)


# 마우스가 가리키는 바닥(y = 0) 위의 지점. 바닥을 가리키지 않으면 null.
func _mouse_on_ground() -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	# 카메라에서 마우스 방향으로 뻗는 직선이 바닥 평면과 만나는 곳을 구한다.
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)


# 마우스를 올린 기존 타워만 사거리를 보여 준다.
func _set_hovered_tower(tower: Node3D) -> void:
	if tower == hovered_tower:
		return
	if hovered_tower != null:
		hovered_tower.set_range_visible(false)
	hovered_tower = tower
	if hovered_tower != null:
		hovered_tower.set_range_visible(true)
