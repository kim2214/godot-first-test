extends Node3D
## 마우스로 타워를 설치하고, 이미 세운 타워를 업그레이드하거나 판다.
## 빈 칸 좌클릭: 설치 / 타워 좌클릭: 업그레이드 / 타워 우클릭: 판매
## 바닥을 2m짜리 칸으로 나누고, 마우스가 가리키는 칸에 설치 미리보기를 보여 준다.
## 숫자 키 1, 2, 3으로 세울 타워의 종류를 고른다.
## 골드는 game.gd가 관리한다. 여기서는 gold 값만 보고 설치 가능 여부를 정한다.

## 타워를 하나 세웠을 때 알린다. at은 그 칸의 가운데다. game.gd가 이 신호를 받고 골드를 깎는다.
signal tower_built(cost: int, at: Vector3)
## 타워를 한 단계 올렸을 때 알린다. game.gd가 골드를 깎는다.
signal tower_upgraded(cost: int, at: Vector3)
## 타워를 팔았을 때 알린다. game.gd가 골드를 돌려준다.
signal tower_sold(refund: int, at: Vector3)
## 마우스를 올린 타워가 바뀌었거나 그 타워의 상태가 바뀌었을 때 알린다.
signal hover_changed
## 고른 타워 종류가 바뀌었을 때 알린다.
signal selection_changed

# 세울 수 있는 타워 종류. 순서대로 숫자 키 1, 2, 3에 대응한다.
const TOWER_SCENES: Array[PackedScene] = [
	preload("res://tower.tscn"),
	preload("res://tower_splash.tscn"),
	preload("res://tower_slow.tscn"),
]
const CELL_SIZE := 2.0
# 맵 중심에서 가장 바깥 칸까지의 칸 수. (바닥이 30m이므로 가운데 칸 + 양쪽 7칸)
const MAX_CELL := 7
# 길 가장자리에서 이만큼은 떨어져야 설치할 수 있다.
const ROAD_MARGIN := 0.8
const MARKER_HEIGHT := 0.04
# 칸 표시를 띄우는 높이. 미리보기 타워의 받침에 가리지 않게 그보다 조금 높게 둔다.
const MARKER_Y := 0.27
# 바닥에 그리는 칸 선의 굵기와 색.
const GRID_LINE_WIDTH := 0.06
const GRID_COLOR := Color(0.0, 0.0, 0.0, 0.24)
const COLOR_OK := Color(0.3, 0.9, 0.4, 0.55)
const COLOR_BLOCKED := Color(0.95, 0.3, 0.3, 0.55)

## 타워를 세울 수 없는 길.
@export var enemy_path: EnemyPath

## 지금 가진 골드. game.gd가 골드가 바뀔 때마다 갱신한다.
var gold := 0
## 지금 고른 타워 종류(TOWER_SCENES에서의 순서).
var selected := 0
# 칸(Vector2i) -> 그 칸에 세워진 타워.
var towers := {}
# 지금 마우스가 가리키는 칸. 맵 밖이면 has_cell이 false다.
var has_cell := false
var hovered_cell := Vector2i.ZERO
# 사거리를 보여 주고 있는 기존 타워.
var hovered_tower: Node3D = null

# 종류별 미리보기 타워. 이름과 값도 여기서 읽는다.
var ghosts: Array[Node3D] = []
var marker: MeshInstance3D
var marker_material := StandardMaterial3D.new()


func _ready() -> void:
	_create_grid()
	# 미리보기용 타워: 모양과 사거리만 보여 주고, 적을 쏘지는 않는다.
	for scene in TOWER_SCENES:
		var ghost: Node3D = scene.instantiate()
		add_child(ghost)
		ghost.process_mode = Node.PROCESS_MODE_DISABLED
		ghost.set_range_visible(true)
		ghost.hide()
		ghosts.append(ghost)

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


# 몇 칸인지 셀 수 있도록 바닥에 칸의 경계선을 그린다. 길보다 낮아서 길 위에는 보이지 않는다.
func _create_grid() -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GRID_COLOR
	var edge := (MAX_CELL + 0.5) * CELL_SIZE
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(GRID_LINE_WIDTH, edge * 2.0)
	mesh.material = material

	# 칸이 n개면 경계선은 n + 1개다. 세로줄을 놓고, 같은 것을 90도 돌려 가로줄로 쓴다.
	for i in MAX_CELL * 2 + 2:
		var offset := -edge + i * CELL_SIZE
		for vertical in [true, false]:
			var line := MeshInstance3D.new()
			line.mesh = mesh
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			line.position = Vector3(offset, 0.02, 0.0) if vertical else Vector3(0.0, 0.02, offset)
			line.rotation.y = 0.0 if vertical else PI / 2.0
			add_child(line)


func _process(_delta: float) -> void:
	var ground: Variant = _mouse_on_ground()
	# 마우스가 버튼 위에 있을 때는 그 뒤의 바닥을 가리키는 것으로 치지 않는다.
	if get_viewport().gui_get_hovered_control() != null:
		ground = null
	has_cell = false
	if ground != null:
		hovered_cell = Vector2i(roundi(ground.x / CELL_SIZE), roundi(ground.z / CELL_SIZE))
		has_cell = absi(hovered_cell.x) <= MAX_CELL and absi(hovered_cell.y) <= MAX_CELL

	var existing: Node3D = towers.get(hovered_cell) if has_cell else null
	_set_hovered_tower(existing)

	# 맵 밖이거나 이미 타워가 있는 칸에서는 미리보기를 숨긴다.
	_hide_ghosts()
	if not has_cell or existing != null:
		marker.hide()
		return

	var center := _cell_center(hovered_cell)
	ghosts[selected].position = center
	ghosts[selected].show()
	marker.position = center + Vector3.UP * MARKER_Y
	marker_material.albedo_color = COLOR_OK if _can_build(hovered_cell) else COLOR_BLOCKED
	marker.show()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and has_cell:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if towers.has(hovered_cell):
				_upgrade(hovered_cell)
			elif _can_build(hovered_cell):
				_build(hovered_cell)
		elif event.button_index == MOUSE_BUTTON_RIGHT and towers.has(hovered_cell):
			_sell(hovered_cell)
	elif event is InputEventKey and event.pressed and not event.echo:
		# KEY_1, KEY_2, KEY_3 ... 은 숫자가 연속이라 빼기로 순서를 구할 수 있다.
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < TOWER_SCENES.size():
			select(index)


## 세울 타워 종류를 고른다.
func select(index: int) -> void:
	selected = index
	selection_changed.emit()


func tower_count() -> int:
	return ghosts.size()


func tower_name(index: int) -> String:
	return ghosts[index].tower_name


func tower_cost(index: int) -> int:
	return ghosts[index].cost


## 설치 기능을 켜거나 끈다. 게임이 끝나면 game.gd가 꺼 준다.
func set_enabled(enabled: bool) -> void:
	set_process(enabled)
	set_process_unhandled_input(enabled)
	if not enabled:
		has_cell = false
		_hide_ghosts()
		marker.hide()
		_set_hovered_tower(null)


func _can_build(cell: Vector2i) -> bool:
	if gold < tower_cost(selected) or towers.has(cell):
		return false
	return not enemy_path.is_near_road(_cell_center(cell), ROAD_MARGIN)


func _build(cell: Vector2i) -> void:
	var tower: Node3D = TOWER_SCENES[selected].instantiate()
	tower.position = _cell_center(cell)
	add_child(tower)
	towers[cell] = tower
	tower_built.emit(tower.cost, tower.position)


# 그 칸의 타워를 한 단계 올린다. 최고 단계이거나 골드가 모자라면 아무 일도 없다.
func _upgrade(cell: Vector2i) -> void:
	var tower: Node3D = towers[cell]
	if not tower.can_upgrade() or gold < tower.upgrade_cost():
		return
	var upgrade_cost: int = tower.upgrade_cost()
	tower.upgrade()
	tower_upgraded.emit(upgrade_cost, tower.position)
	hover_changed.emit()


# 그 칸의 타워를 팔아서 칸을 비운다.
func _sell(cell: Vector2i) -> void:
	var tower: Node3D = towers[cell]
	var refund: int = tower.sell_value()
	towers.erase(cell)
	if tower == hovered_tower:
		hovered_tower = null
	tower.queue_free()
	tower_sold.emit(refund, tower.position)
	hover_changed.emit()


## 마우스를 올린 타워의 설명. 올린 타워가 없으면 빈 문자열.
func hover_text() -> String:
	if hovered_tower == null:
		return ""
	return hovered_tower.describe()


func _hide_ghosts() -> void:
	for ghost in ghosts:
		ghost.hide()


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
	hover_changed.emit()
