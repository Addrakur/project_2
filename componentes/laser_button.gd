class_name LaserButton
extends InteractableItem

enum Action { START, STOP }
enum StartMode { TARGET_CONFIGURATION, CYCLING, ALWAYS_ON }

## Lasers ou grupos controlados por este botão. Um único contato pode iniciar ou parar vários alvos.
@export var targets: Array[LaserCycle]
## Ação do contato: START inicia a contagem; STOP interrompe o ciclo e desliga os feixes.
@export var action: Action = Action.START
## Modo escolhido ao iniciar: TARGET_CONFIGURATION usa o modo salvo no alvo; CYCLING força o ciclo; ALWAYS_ON força funcionamento contínuo após o delay.
@export var start_mode: StartMode = StartMode.TARGET_CONFIGURATION

## body: Corpo que entrou no botão; somente Player pode ativá-lo.
func _on_body_entered(body: Node2D) -> void:
	if not body is Player or interacted:
		return
	interacted = true
	animation.play("interacted")
	# Laser ou grupo que está recebendo a ação deste botão.
	for target in targets:
		if not is_instance_valid(target):
			continue
		if action == Action.STOP:
			target.stop_cycle()
		else:
			# Modo temporário enviado ao alvo; -1 mantém a configuração original do próprio alvo.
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
