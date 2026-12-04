@tool
extends LaserBeam

# Compatibility for existing level instances. New levels can use laser.tscn.
@export var laser_origin_a: Marker2D
@export var laser_origin_b: Marker2D
@export var laser_time_on: float = 2.0
@export var laser_cooldown: float = 2.0
@export var laser_start_delay: float = 0.0
@export var laser_collision: CollisionPolygon2D
@export var turning_on_speed: float = 1.0

func _ready() -> void:
	if is_instance_valid(laser_origin_a):
		origin_a = laser_origin_a
	if is_instance_valid(laser_origin_b):
		origin_b = laser_origin_b
	on_time = maxf(laser_time_on, 0.1)
	off_time = maxf(laser_cooldown, 0.1)
	warning_time = 2.0 / (turning_on_speed if turning_on_speed > 0.0 else 1.0)
	initial_delay = maxf(laser_start_delay, 0.1)
	# The old cycle started with its warning, before its first cooldown.
	super._ready()
	if not Engine.is_editor_hint() and is_instance_valid(laser_collision):
		laser_collision.set_deferred("disabled", true)
	if is_instance_valid(laser_origin_a) and is_instance_valid(laser_origin_b):
		$EmitterA.hide()
		$EmitterB.hide()

func sample_phase(time: float) -> Phase:
	if time < initial_delay:
		return super.sample_phase(time)
	return super.sample_phase(time + off_time)

func sample_warning(time: float) -> float:
	return super.sample_warning(time + off_time)
