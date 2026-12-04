class_name Screen
extends Node2D

@export var camera: PhantomCamera2D
@export var default_checkpoint: Marker2D
@export var moving_objs_animation: Array[AnimationPlayer]
@export var doors: Array[DoorManager]
@export var start_on_touch_plats: Array[MovingPlat]

var active: bool = false
var number: float

func _ready() -> void:
	number = float(name.erase(0,7))

func activate():
	var screen_manager: ScreenManager = get_parent()
	active = true
	camera.priority = 1
	_update_lasers(true)
	screen_manager.current_screen = number
	for item in moving_objs_animation:
		item.play("1")
	print(number)

func deactivate():
	active = false
	camera.priority = 0
	_update_lasers(false)
	for item in moving_objs_animation:
		item.stop()

func reset_lasers() -> void:
	_update_lasers(active)

func _update_lasers(enabled: bool) -> void:
	for child in find_children("*", "", true, false):
		if child is LaserCycle:
			child.set_screen_active(enabled, true)
		elif child is LaserButton:
			child.reset_button()