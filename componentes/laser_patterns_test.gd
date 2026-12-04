extends Node2D

@onready var manager: ScreenManager = $ScreenManager
@onready var screen: Screen = $ScreenManager/screen_0
@onready var player: Player = $Probe
@onready var controlled_group: LaserGroup = $ScreenManager/screen_0/Buttons/Group
@onready var start_button: LaserButton = $ScreenManager/screen_0/Buttons/StartButton
@onready var stop_button: LaserButton = $ScreenManager/screen_0/Buttons/StopButton

var demo_time: float = 0.0
var automatic_probe: bool = true
var _probe_round: int = -1

func _ready() -> void:
	# The astronaut is an automatic contact probe, not a playable level.
	_freeze_player(player)
	player.get_node("CanvasLayer").visible = false
	player.get_node("ProgressBar").visible = false
	player.get_node("texture").visible = false
	player.animations.play("walk")
	process_physics_priority = -10

func _freeze_player(node: Node) -> void:
	node.set_physics_process(false)
	for child in node.get_children():
		_freeze_player(child)

func _physics_process(delta: float) -> void:
	if not screen.active:
		return
	demo_time += delta
	$ScreenManager/screen_0/MovingPlatform/Platform.position.y = 76.0 + sin(demo_time * 1.7) * 26.0
	var moving: LaserBeam = $ScreenManager/screen_0/Diagonal/Laser
	moving.position.x = 132.0 + sin(demo_time) * 22.0
	moving.rotation = sin(demo_time * 0.8) * 0.5
	if not automatic_probe:
		return
	var round_index := int(demo_time / 9.0)
	if round_index != _probe_round:
		_probe_round = round_index
		start_button.reset_button()
		stop_button.reset_button()
		controlled_group.reset_cycle()
	var progress := fposmod(demo_time, 9.0) / 9.0
	player.global_position = $ScreenManager/screen_0/Buttons.global_position + Vector2(12.0 + progress * 240.0, 115.0)

func _process(_delta: float) -> void:
	for panel in screen.get_children():
		if not panel.has_node("Status"):
			continue
		var labels: Array[String] = []
		for node in panel.find_children("*", "", true, false):
			if node is LaserBeam:
				labels.append(["OFF", "AVISO", "ON"][node.phase])
		panel.get_node("Status").text = " | ".join(labels)
	$HUD/State.text = "TELA ATIVA" if screen.active else "FORA DA TELA — PAUSADO"
	$HUD/Hint.text = "O astronauta testa os botões automaticamente." if automatic_probe else "Grupo em controle manual. Reinicie para testar contato."

func restart_demo() -> void:
	demo_time = 0.0
	_probe_round = -1
	automatic_probe = true
	manager.player_die()

func leave_screen() -> void:
	screen.deactivate()

func enter_screen() -> void:
	demo_time = 0.0
	_probe_round = -1
	automatic_probe = true
	screen.activate()

func start_group() -> void:
	_hold_probe()
	controlled_group.start_cycle()

func stop_group() -> void:
	_hold_probe()
	controlled_group.stop_cycle()

func _hold_probe() -> void:
	automatic_probe = false
	player.global_position = $ScreenManager/screen_0/Buttons.global_position + Vector2(132.0, 115.0)
