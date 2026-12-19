extends Node2D

## ScreenManager da demonstração, usado para simular morte, retorno ao checkpoint e reinício dos lasers.
@onready var manager: ScreenManager = $ScreenManager
## Screen que contém os nove painéis e permite testar saída e retorno à tela.
@onready var screen: Screen = $ScreenManager/screen_0
## Astronauta de teste: os controles físicos normais são desativados e ele percorre os botões automaticamente.
@onready var player: Player = $Probe
## Grupo do painel de botões, controlado pelos contatos do astronauta e pelos botões inferiores da interface.
@onready var controlled_group: LaserGroup = $ScreenManager/screen_0/Buttons/Group
## Botão físico de iniciar no painel 9.
@onready var start_button: LaserButton = $ScreenManager/screen_0/Buttons/StartButton
## Botão físico de parar no painel 9.
@onready var stop_button: LaserButton = $ScreenManager/screen_0/Buttons/StopButton

## Tempo em segundos da demonstração, usado para mover os obstáculos, o laser diagonal e o astronauta.
var demo_time: float = 0.0
## Habilita o percurso automático do astronauta. O controle manual do grupo desativa esse percurso até reiniciar ou entrar na tela.
var automatic_probe: bool = true
## Última volta automática já iniciada; evita reiniciar os botões e o grupo a cada quadro dentro da mesma volta de 9 segundos.
var _probe_round: int = -1

func _ready() -> void:
	# The astronaut is an automatic contact probe, not a playable level.
	_freeze_player(player)
	player.get_node("CanvasLayer").visible = false
	player.get_node("ProgressBar").visible = false
	player.get_node("texture").visible = false
	player.animations.play("walk")
	process_physics_priority = -10

## node: Nó atual da busca ou da desativação recursiva.
func _freeze_player(node: Node) -> void:
	node.set_physics_process(false)
	# Filho que terá sua atualização física normal desativada junto com o astronauta.
	for child in node.get_children():
		_freeze_player(child)

## delta: Tempo em segundos desde o último passo de física.
func _physics_process(delta: float) -> void:
	if not screen.active:
		return
	demo_time += delta
	$ScreenManager/screen_0/MovingPlatform/Platform.position.y = 76.0 + sin(demo_time * 1.7) * 26.0
	# Laser do painel 8, cuja posição e rotação variam para demonstrar movimento e diagonal.
	var moving: LaserBeam = $ScreenManager/screen_0/Diagonal/Laser
	moving.position.x = 132.0 + sin(demo_time) * 22.0
	moving.rotation = sin(demo_time * 0.8) * 0.5
	if not automatic_probe:
		return
	# Número da volta automática atual, calculado a partir de períodos de 9 segundos.
	var round_index := int(demo_time / 9.0)
	if round_index != _probe_round:
		_probe_round = round_index
		start_button.reset_button()
		stop_button.reset_button()
		controlled_group.reset_cycle()
	# Progresso de 0 a 1 dentro da volta de 9 segundos; determina a posição horizontal do astronauta.
	var progress := fposmod(demo_time, 9.0) / 9.0
	player.global_position = $ScreenManager/screen_0/Buttons.global_position + Vector2(12.0 + progress * 240.0, 115.0)

## _delta: Tempo desde o último quadro; não é utilizado nesta função.
func _process(_delta: float) -> void:
	# Painel da demonstração que está tendo seu indicador de estado atualizado.
	for panel in screen.get_children():
		if not panel.has_node("Status"):
			continue
		# Textos OFF, AVISO ou ON reunidos para mostrar a fase de cada laser do painel.
		var labels: Array[String] = []
		# Descendente em análise na procura dos lasers que compõem o indicador do painel.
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
