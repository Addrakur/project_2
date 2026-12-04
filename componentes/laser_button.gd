class_name LaserButton
extends InteractableItem

enum Action { START, STOP }
enum StartMode { TARGET_CONFIGURATION, CYCLING, ALWAYS_ON }

@export var targets: Array[LaserCycle]
@export var action: Action = Action.START
@export var start_mode: StartMode = StartMode.TARGET_CONFIGURATION

func _on_body_entered(body: Node2D) -> void:
	if not body is Player or interacted:
		return
	interacted = true
	animation.play("interacted")
	for target in targets:
		if not is_instance_valid(target):
			continue
		if action == Action.STOP:
			target.stop_cycle()
		else:
			var override_mode := -1
			if start_mode == StartMode.CYCLING:
				override_mode = LaserCycle.Mode.CYCLING
			elif start_mode == StartMode.ALWAYS_ON:
				override_mode = LaserCycle.Mode.ALWAYS_ON
			target.start_cycle(override_mode)

func reset_button() -> void:
	interacted = false
	animation.play("RESET")
	animation.advance(0.0)
	set_reset_color()
