extends Node3D
## 사거리 안에 들어온 적을 자동으로 쏘는 타워.
## 사거리 감지는 Range(Area3D)가 맡는다. Range는 2번 충돌 레이어(적의 Hitbox)만 살핀다.

## 타워의 종류는 인스펙터 값으로 정한다. tower.tscn이 기본 타워이고,
## tower_splash.tscn / tower_slow.tscn은 이 씬을 상속해서 값만 바꾼 것이다.

# 쏜 자국(광선과 폭발 표시)이 화면에 남아 있는 시간(초).
const BEAM_TIME := 0.1
const RANGE_HEIGHT := 4.0
# 업그레이드로 올릴 수 있는 최고 단계.
const MAX_LEVEL := 3
# 한 단계 오를 때마다 늘어나는 사거리(미터).
const RANGE_PER_LEVEL := 0.5
# 감속 타워가 한 단계 오를 때마다 줄어드는 속도 배율. (0.5 -> 0.4 -> 0.3)
const SLOW_PER_LEVEL := 0.1
# 한 단계 오를 때마다 포탑이 커지는 정도.
const TURRET_SCALE_PER_LEVEL := 0.25

## 화면에 보여 줄 이름.
@export var tower_name := "기본"
## 설치에 드는 골드.
@export var cost := 50
## 사거리(미터).
@export var attack_range := 5.0
## 한 발의 피해량.
@export var damage := 1
## 쏘는 간격(초).
@export var fire_interval := 0.5
## 맞은 적에게서 이 거리 안에 있는 적도 함께 맞는다. 0이면 겨눈 적 하나만 맞는다.
@export var splash_radius := 0.0
## 맞은 적의 속도에 곱하는 값. 1이면 느려지지 않고, 0.5면 절반 속도가 된다.
@export var slow_factor := 1.0
## 느려진 상태가 이어지는 시간(초).
@export var slow_time := 2.0
## 쏠 때 나는 소리.
@export var shot_sound: AudioStream
## 쏘는 소리의 크기(데시벨). 여러 타워가 한꺼번에 쏘므로 작게 둔다.
@export var shot_volume_db := -16.0
## 포탑의 색.
@export var turret_color := Color(0.2, 0.35, 0.75)
## 광선과 폭발 표시의 색.
@export var shot_color := Color(1.0, 0.9, 0.3)

## 지금 단계. 1에서 시작한다.
var level := 1
## 이 타워에 지금까지 쓴 골드(설치 + 업그레이드). 판매 값을 정할 때 쓴다.
var total_spent := 0
# 1단계일 때의 피해량. 단계가 오르면 이 값의 배수가 된다.
var base_damage := 0
var cooldown := 0.0
var beam_left := 0.0

@onready var turret: Node3D = $Turret
@onready var muzzle: Marker3D = $Turret/Muzzle
@onready var head: MeshInstance3D = $Turret/Head
@onready var barrel: MeshInstance3D = $Turret/Barrel
@onready var beam: MeshInstance3D = $Beam
@onready var blast: MeshInstance3D = $Blast
@onready var shot_player: AudioStreamPlayer = $ShotSound
@onready var range_area: Area3D = $Range
@onready var range_shape: CollisionShape3D = $Range/CollisionShape3D
@onready var range_disc: MeshInstance3D = $RangeDisc


func _ready() -> void:
	total_spent = cost
	base_damage = damage
	shot_player.stream = shot_sound
	shot_player.volume_db = shot_volume_db

	# 감지 범위와 바닥의 사거리 표시를 만들고, 사거리 값에 맞춘다.
	var shape := CylinderShape3D.new()
	shape.height = RANGE_HEIGHT
	range_shape.shape = shape
	var disc := CylinderMesh.new()
	disc.height = 0.02
	range_disc.mesh = disc
	_apply_range()
	# 사거리 표시는 평소에는 숨기고, 마우스를 올렸을 때만 보여 준다.
	range_disc.hide()

	# 종류마다 색이 다르므로 재질을 타워마다 따로 만든다.
	var turret_material := StandardMaterial3D.new()
	turret_material.albedo_color = turret_color
	head.material_override = turret_material
	barrel.material_override = turret_material

	var beam_material := StandardMaterial3D.new()
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.albedo_color = shot_color
	beam.material_override = beam_material
	beam.hide()

	# 폭발 범위를 보여 주는 반투명 원판.
	var blast_material := StandardMaterial3D.new()
	blast_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blast_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blast_material.albedo_color = Color(shot_color, 0.4)
	var blast_mesh := CylinderMesh.new()
	blast_mesh.top_radius = splash_radius
	blast_mesh.bottom_radius = splash_radius
	blast_mesh.height = 0.05
	blast_mesh.material = blast_material
	blast.mesh = blast_mesh
	blast.hide()


func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

	# 광선은 쏜 프레임에는 반드시 보이고, BEAM_TIME이 지나면 사라진다.
	if beam.visible:
		beam_left -= delta
		if beam_left <= 0.0:
			beam.hide()
			blast.hide()

	var target := _pick_target()
	if target == null:
		return

	# 포탑은 좌우로만 돌도록, 겨누는 지점의 높이를 포탑 높이에 맞춘다.
	var aim := target.global_position
	aim.y = turret.global_position.y
	if not aim.is_equal_approx(turret.global_position):
		turret.look_at(aim)
		# look_at은 크기를 1로 되돌리므로, 단계에 맞는 크기를 다시 준다.
		turret.scale = Vector3.ONE * _turret_scale()

	if cooldown <= 0.0:
		_fire(target)
		cooldown = fire_interval


func can_upgrade() -> bool:
	return level < MAX_LEVEL


## 다음 단계로 올리는 데 드는 골드. (1->2단계: 설치 값과 같음, 2->3단계: 설치 값의 1.25배)
func upgrade_cost() -> int:
	return int(cost * (0.75 + 0.25 * level))


## 팔았을 때 돌려받는 골드. 지금까지 쓴 골드의 절반이다.
func sell_value() -> int:
	return total_spent / 2


## 한 단계 올린다. 피해량이 늘고 사거리가 넓어지며, 감속 타워는 더 많이 느리게 만든다.
func upgrade() -> void:
	total_spent += upgrade_cost()
	level += 1
	damage = base_damage * level
	attack_range += RANGE_PER_LEVEL
	if slow_factor < 1.0:
		slow_factor = maxf(slow_factor - SLOW_PER_LEVEL, 0.1)
	_apply_range()
	turret.scale = Vector3.ONE * _turret_scale()


## 화면에 보여 줄 한 줄 설명.
func describe() -> String:
	var upgrade_text := "업그레이드: 최고 단계"
	if can_upgrade():
		upgrade_text = "업그레이드: 좌클릭 (%d골드)" % upgrade_cost()
	return "%s %d단계    %s    판매: 우클릭 (+%d골드)" % [tower_name, level, upgrade_text, sell_value()]


## 바닥의 사거리 표시를 켜거나 끈다.
func set_range_visible(shown: bool) -> void:
	range_disc.visible = shown


# 지금의 attack_range 값을 감지 범위와 사거리 표시에 반영한다.
func _apply_range() -> void:
	var shape := range_shape.shape as CylinderShape3D
	shape.radius = attack_range
	var disc := range_disc.mesh as CylinderMesh
	disc.top_radius = attack_range
	disc.bottom_radius = attack_range


func _turret_scale() -> float:
	return 1.0 + TURRET_SCALE_PER_LEVEL * (level - 1)


# 사거리 안의 적 가운데 길을 가장 많이 걸어온(도착점에 가장 가까운) 적을 고른다.
# 감속 타워는 아직 느려지지 않은 적을 먼저 고른다.
func _pick_target() -> Enemy:
	var best: Enemy = null
	for area in range_area.get_overlapping_areas():
		var enemy := area.get_parent() as Enemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		if best == null or _is_better_target(enemy, best):
			best = enemy
	return best


func _is_better_target(enemy: Enemy, best: Enemy) -> bool:
	if slow_factor < 1.0 and enemy.is_slowed() != best.is_slowed():
		return not enemy.is_slowed()
	return enemy.progress > best.progress


func _fire(target: Enemy) -> void:
	# 총구에서 적까지 가느다란 상자를 늘여서 광선처럼 보여 준다.
	var from := muzzle.global_position
	var to := target.hit_point()
	beam.global_position = (from + to) / 2.0
	beam.look_at(to)
	beam.scale = Vector3(1.0, 1.0, from.distance_to(to))
	beam.show()
	beam_left = BEAM_TIME

	# 같은 소리가 기계처럼 반복되지 않도록 높낮이를 조금씩 바꿔서 낸다.
	shot_player.pitch_scale = randf_range(0.92, 1.08)
	shot_player.play()

	# 이번 한 발에 맞는 적들. 폭발 범위가 있으면 겨눈 적 주변의 적도 포함한다.
	var victims: Array[Enemy] = [target]
	if splash_radius > 0.0:
		victims.clear()
		var center := target.global_position
		for node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as Enemy
			if enemy == null or enemy.is_queued_for_deletion():
				continue
			if enemy.global_position.distance_to(center) <= splash_radius:
				victims.append(enemy)
		blast.global_position = center + Vector3.UP * 0.2
		blast.show()

	for enemy in victims:
		if slow_factor < 1.0:
			enemy.apply_slow(slow_factor, slow_time)
		if damage > 0:
			enemy.take_damage(damage)
