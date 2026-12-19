class_name InteractableItem
extends Area2D

## Gerenciador de porta usado pelos botões comuns. O LaserButton herda o campo, mas usa targets e não consulta este gerenciador.
@export var manager: DoorManager
## Cor aplicada ao botão. Também é usada pelo LaserButton herdado para diferenciar visualmente os controles.
@export var color: Color
## AnimationPlayer interno que exibe os estados normal e acionado do botão.
@onready var animation: AnimationPlayer = $animation
## Sprite2D interno que recebe a cor e a textura visual do botão.
@onready var texture: Sprite2D = $texture
## Indica se o botão já foi tocado nesta tentativa. Impede novas ativações até ser reiniciado.
var interacted: bool = false

## body: Corpo que entrou no botão; somente Player pode ativá-lo.
func _on_body_entered(body: Node2D) -> void:
	if body is Player and not interacted:
		animation.play("interacted")
		interacted = true
		manager.check_interactables()

func set_reset_color():
	texture.modulate = color
