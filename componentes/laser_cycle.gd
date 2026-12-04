@tool
class_name LaserCycle
extends Node2D

signal cycle_changed

enum Mode { CYCLING, ALWAYS_ON }
enum Phase { OFF, WARNING, ON }

@export_group("Cycle")
@export var mode: Mode = Mode.CYCLING
@export var start_enabled: bool = true
@export_range(0.0, 120.0, 0.05, "or_greater") var off_time: float = 2.0
@export_range(0.0, 120.0, 0.05, "or_greater") var warning_time: float = 1.0
@export_range(0.0, 120.0, 0.05, "or_greater") var on_time: float = 2.0
@export_group("Initial delay")
@export_range(0.0, 120.0, 0.05, "or_greater") var initial_delay: float = 0.0
@export var delay_starts_on: bool = false

var elapsed: float = 0.0
var cycle_enabled: bool = true
var runtime_mode: int = Mode.CYCLING
var screen_active: bool = true

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is Screen:
			screen_active = ancestor.active
			break
		ancestor = ancestor.get_parent()
	reset_cycle()

func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint() and screen_active and cycle_enabled:
		elapsed += delta

func reset_cycle() -> void:
	elapsed = 0.0
	cycle_enabled = start_enabled
	runtime_mode = mode
	cycle_changed.emit()

func set_screen_active(value: bool, restart: bool = true) -> void:
	screen_active = value
	if restart:
		reset_cycle()
	else:
		cycle_changed.emit()

func start_cycle(mode_override: int = -1) -> void:
	elapsed = 0.0
	cycle_enabled = true
	runtime_mode = mode if mode_override < 0 else mode_override
	cycle_changed.emit()

func stop_cycle() -> void:
	cycle_enabled = false
	cycle_changed.emit()

func sample_phase(time: float) -> Phase:
	if not screen_active or not cycle_enabled or time < 0.0:
		return Phase.OFF
	if time < initial_delay:
		return Phase.ON if delay_starts_on else Phase.OFF
	if runtime_mode == Mode.ALWAYS_ON:
		return Phase.ON
	var total := off_time + warning_time + on_time
	if total <= 0.0:
		return Phase.OFF
	var point := fposmod(time - initial_delay, total)
	if point < off_time:
		return Phase.OFF
	if point < off_time + warning_time:
		return Phase.WARNING
	return Phase.ON

func sample_warning(time: float) -> float:
	if warning_time <= 0.0:
		return 1.0
	var total := off_time + warning_time + on_time
	if total <= 0.0:
		return 0.0
	return clampf((fposmod(time - initial_delay, total) - off_time) / warning_time, 0.0, 1.0)
