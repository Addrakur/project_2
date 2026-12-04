@tool
class_name LaserBeam
extends LaserCycle

signal player_hit(player: Player)

@export_group("Beam")
@export var origin_a: Marker2D
@export var origin_b: Marker2D
@export_range(0.25, 32.0, 0.25) var beam_width: float = 2.0
@export_flags_2d_physics var obstacle_mask: int = 4
@export_flags_2d_physics var player_mask: int = 1
@export_group("Synchronization")
## Leave empty to use the nearest parent LaserGroup, or work independently.
@export var group: LaserGroup
@export_range(0.0, 120.0, 0.05, "or_greater") var phase_offset: float = 0.0

var phase: Phase = Phase.OFF
var beam_lengths: Vector2 = Vector2.ZERO
var _lines: Array[Line2D] = []
var _shapes: Array[CollisionShape2D] = []
var _on_texture: Texture2D = preload("res://assets/16x16/componentes/lab/laser_beam.png")
var _warning_texture: Texture2D = preload("res://assets/16x16/componentes/lab/laser_beam_off.png")

func _ready() -> void:
	if origin_a == null:
		origin_a = get_node("Start")
	if origin_b == null:
		origin_b = get_node("End")
	_lines = [$BeamA, $BeamB]
	_shapes = [$HitArea/ShapeA, $HitArea/ShapeB]
	for shape in _shapes:
		shape.shape = RectangleShape2D.new()
	if group == null:
		var ancestor := get_parent()
		while ancestor != null and not ancestor is Screen:
			if ancestor is LaserGroup:
				group = ancestor
				break
			ancestor = ancestor.get_parent()
	super._ready()
	if is_instance_valid(group) and not group.cycle_changed.is_connected(_update_beams):
		group.cycle_changed.connect(_update_beams)
	_update_beams()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and not _lines.is_empty():
		_update_beams()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not is_instance_valid(group):
		super._physics_process(delta)
	_update_beams()
	if phase == Phase.ON:
		_damage_players()

func _update_beams() -> void:
	if not is_instance_valid(origin_a) or not is_instance_valid(origin_b):
		return
	var clock: LaserCycle = group if is_instance_valid(group) else self
	var offset := phase_offset
	if is_instance_valid(group):
		offset += group.member_offset(self)
	var time := clock.elapsed - offset
	phase = clock.sample_phase(time) if screen_active and cycle_enabled else Phase.OFF
	var preview := Engine.is_editor_hint()
	var visible_beam := preview or phase != Phase.OFF
	var a := origin_a.global_position
	var b := origin_b.global_position
	var ends := [b, a]
	var starts := [a, b]
	for index in range(2):
		var start: Vector2 = starts[index]
		var end: Vector2 = ends[index]
		if not preview and start.distance_squared_to(end) > 0.0001:
			var ray := PhysicsRayQueryParameters2D.create(start, end, obstacle_mask)
			ray.hit_from_inside = true
			var hit := get_world_2d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				end = hit.position
		var local_start := to_local(start)
		var local_end := to_local(end)
		var length := local_start.distance_to(local_end)
		beam_lengths[index] = length
		var line := _lines[index]
		line.points = PackedVector2Array([local_start, local_end])
		line.visible = visible_beam and length > 0.001
		line.texture = _on_texture if phase == Phase.ON or preview else _warning_texture
		line.width = beam_width if phase != Phase.WARNING else lerpf(0.15, beam_width, clock.sample_warning(time))
		var shape := _shapes[index]
		shape.position = (local_start + local_end) * 0.5
		shape.rotation = (local_end - local_start).angle()
		(shape.shape as RectangleShape2D).size = Vector2(maxf(length, 0.001), beam_width)
		# The Area is a geometry container; exact physics queries below avoid stale
		# overlap lists when an obstacle moves or the laser switches on around a player.
		shape.visible = visible_beam
	$EmitterA.global_position = a
	$EmitterA.rotation = (to_local(b) - to_local(a)).angle() - PI / 2.0
	$EmitterB.global_position = b
	$EmitterB.rotation = (to_local(a) - to_local(b)).angle() - PI / 2.0

func _damage_players() -> void:
	var damaged: Dictionary = {}
	for index in range(2):
		if beam_lengths[index] <= 0.001:
			continue
		var shape := _shapes[index]
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape.shape
		query.transform = shape.global_transform
		query.collision_mask = player_mask
		for hit in get_world_2d().direct_space_state.intersect_shape(query, 64):
			var player = hit.collider
			if player is Player and not damaged.has(player.get_instance_id()):
				damaged[player.get_instance_id()] = true
				player_hit.emit(player)
				if is_instance_valid(player.screen_manager):
					player.screen_manager.player_die()
				# Respawning can reset this clock during this same physics step.
				if not cycle_enabled or phase != Phase.ON:
					return

func stop_cycle() -> void:
	super.stop_cycle()
	if is_node_ready():
		_update_beams()

func reset_cycle() -> void:
	super.reset_cycle()
	if is_node_ready() and not _lines.is_empty():
		_update_beams()

func set_screen_active(value: bool, restart: bool = true) -> void:
	super.set_screen_active(value, restart)
	if is_node_ready():
		_update_beams()
