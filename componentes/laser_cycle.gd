@tool
class_name LaserCycle
extends Node2D

signal cycle_changed

enum Mode { CYCLING, ALWAYS_ON }
enum Phase { OFF, WARNING, ON }

@export_group("Cycle")
## Modo configurado: CYCLING alterna desligado, aviso e ligado; ALWAYS_ON mantém o feixe ligado após o delay.
@export var mode: Mode = Mode.CYCLING
## Se verdadeiro, inicia automaticamente ao entrar na tela ou reiniciar. Se falso, aguarda um botão de iniciar.
@export var start_enabled: bool = true
## Duração em segundos da etapa desligada de cada ciclo. Zero pula essa etapa.
@export_range(0.0, 120.0, 0.05, "or_greater") var off_time: float = 2.0
## Duração em segundos do aviso visual sem dano. Zero pula o aviso.
@export_range(0.0, 120.0, 0.05, "or_greater") var warning_time: float = 1.0
## Duração em segundos da etapa ligada e letal. Zero pula essa etapa.
@export_range(0.0, 120.0, 0.05, "or_greater") var on_time: float = 2.0
@export_group("Initial delay")
## Espera inicial em segundos, aplicada antes do modo escolhido e repetida a cada reinício.
@export_range(0.0, 120.0, 0.05, "or_greater") var initial_delay: float = 0.0
## Define se o feixe fica ligado e letal durante a espera inicial; caso contrário, fica desligado.
@export var delay_starts_on: bool = false

## Tempo acumulado, em segundos, desde o último início ou reinício. Só avança com a tela ativa e o ciclo habilitado.
var elapsed: float = 0.0
## Estado atual de execução. Parar o ciclo desativa esta variável e força o laser a ficar desligado.
var cycle_enabled: bool = true
## Modo em uso nesta tentativa, que pode ser escolhido por um botão sem alterar o modo original salvo no Inspector.
var runtime_mode: int = Mode.CYCLING
## Indica se a tela correspondente está ativa. Fora dela o relógio não avança e o feixe não fica letal.
var screen_active: bool = true

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# Nó pai em análise na busca pela Screen à qual este ciclo pertence.
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is Screen:
			screen_active = ancestor.active
			break
		ancestor = ancestor.get_parent()
	reset_cycle()

## delta: Tempo em segundos desde o último passo de física.
func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint() and screen_active and cycle_enabled:
		elapsed += delta

func reset_cycle() -> void:
	elapsed = 0.0
	cycle_enabled = start_enabled
	runtime_mode = mode
	cycle_changed.emit()

## value: Novo estado de ativação da tela.
## restart: Se verdadeiro, restaura a configuração inicial ao alterar o estado da tela.
func set_screen_active(value: bool, restart: bool = true) -> void:
	screen_active = value
	if restart:
		reset_cycle()
	else:
		cycle_changed.emit()

## mode_override: Modo temporário opcional; -1 usa o modo configurado no Inspector.
func start_cycle(mode_override: int = -1) -> void:
	elapsed = 0.0
	cycle_enabled = true
	runtime_mode = mode if mode_override < 0 else mode_override
	cycle_changed.emit()

func stop_cycle() -> void:
	cycle_enabled = false
	cycle_changed.emit()

## time: Instante efetivo em segundos usado para consultar o ciclo.
func sample_phase(time: float) -> Phase:
	if not screen_active or not cycle_enabled or time < 0.0:
		return Phase.OFF
	if time < initial_delay:
		return Phase.ON if delay_starts_on else Phase.OFF
	if runtime_mode == Mode.ALWAYS_ON:
		return Phase.ON
	# Duração total de um ciclo, em segundos: desligado + aviso + ligado.
	var total := off_time + warning_time + on_time
	if total <= 0.0:
		return Phase.OFF
	# Posição em segundos dentro do ciclo atual, descontando a espera inicial e as voltas completas.
	var point := fposmod(time - initial_delay, total)
	if point < off_time:
		return Phase.OFF
	if point < off_time + warning_time:
		return Phase.WARNING
	return Phase.ON

## time: Instante efetivo em segundos usado para consultar o ciclo.
func sample_warning(time: float) -> float:
	if warning_time <= 0.0:
		return 1.0
	# Duração total de um ciclo, em segundos: desligado + aviso + ligado.
	var total := off_time + warning_time + on_time
	if total <= 0.0:
		return 0.0
	return clampf((fposmod(time - initial_delay, total) - off_time) / warning_time, 0.0, 1.0)
