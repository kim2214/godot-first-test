extends Node3D
## 사거리 안에 들어온 적을 자동으로 쏘는 타워.
## 사거리 감지는 Range(Area3D)가 맡는다. Range는 2번 충돌 레이어(적의 Hitbox)만 살핀다.

# 쏜 자국(광선)이 화면에 남아 있는 시간(초).
const BEAM_TIME := 0.08
const RANGE_HEIGHT := 4.0

## 사거리(미터).
@export var attack_range := 5.0
## 한 발의 피해량.
@export var damage := 1
## 쏘는 간격(초).
@export var fire_interval := 0.5

var cooldown := 0.0
var beam_left := 0.0

@onready var turret: Node3D = $Turret
@onready var muzzle: Marker3D = $Turret/Muzzle
@onready var beam: MeshInstance3D = $Beam
@onready var range_area: Area3D = $Range
@onready var range_shape: CollisionShape3D = $Range/CollisionShape3D
@onready var range_disc: MeshInstance3D = $RangeDisc


func _ready() -> void:
	# 사거리 값에 맞춰 감지 범위와 바닥의 사거리 표시를 만든다.
	var shape := CylinderShape3D.new()
	shape.radius = attack_range
	shape.height = RANGE_HEIGHT
	range_shape.shape = shape

	var disc := CylinderMesh.new()
	disc.top_radius = attack_range
	disc.bottom_radius = attack_range
	disc.height = 0.02
	range_disc.mesh = disc
	# 사거리 표시는 평소에는 숨기고, 마우스를 올렸을 때만 보여 준다.
	range_disc.hide()

	beam.hide()


func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

	# 광선은 쏜 프레임에는 반드시 보이고, BEAM_TIME이 지나면 사라진다.
	if beam.visible:
		beam_left -= delta
		if beam_left <= 0.0:
			beam.hide()

	var target := _pick_target()
	if target == null:
		return

	# 포탑은 좌우로만 돌도록, 겨누는 지점의 높이를 포탑 높이에 맞춘다.
	var aim := target.global_position
	aim.y = turret.global_position.y
	if not aim.is_equal_approx(turret.global_position):
		turret.look_at(aim)

	if cooldown <= 0.0:
		_fire(target)
		cooldown = fire_interval


## 바닥의 사거리 표시를 켜거나 끈다.
func set_range_visible(shown: bool) -> void:
	range_disc.visible = shown


# 사거리 안의 적 가운데 길을 가장 많이 걸어온(도착점에 가장 가까운) 적을 고른다.
func _pick_target() -> Enemy:
	var best: Enemy = null
	for area in range_area.get_overlapping_areas():
		var enemy := area.get_parent() as Enemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		if best == null or enemy.progress > best.progress:
			best = enemy
	return best


func _fire(target: Enemy) -> void:
	# 총구에서 적까지 가느다란 상자를 늘여서 광선처럼 보여 준다.
	var from := muzzle.global_position
	var to := target.hit_point()
	beam.global_position = (from + to) / 2.0
	beam.look_at(to)
	beam.scale = Vector3(1.0, 1.0, from.distance_to(to))
	beam.show()
	beam_left = BEAM_TIME

	target.take_damage(damage)
