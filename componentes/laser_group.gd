@tool
class_name LaserGroup
extends LaserCycle

enum Pattern { MANUAL, SIMULTANEOUS, ALTERNATING, SEQUENCE }

@export_group("Pattern")
## Padrão compartilhado: MANUAL usa os atrasos individuais; SIMULTANEOUS não acrescenta atraso; ALTERNATING separa pares e ímpares por meio ciclo; SEQUENCE segue a ordem da árvore.
@export var pattern: Pattern = Pattern.MANUAL
## Intervalo em segundos entre o início de integrantes consecutivos no padrão SEQUENCE.
@export_range(0.0, 120.0, 0.05, "or_greater") var sequence_step: float = 1.0

func _ready() -> void:
	# Advance the shared clock before its lasers read it.
	process_physics_priority = -20
	super._ready()

## member: Laser ou ciclo cujo atraso no grupo será consultado.
func member_offset(member: Node) -> float:
	if pattern == Pattern.MANUAL or pattern == Pattern.SIMULTANEOUS:
		return 0.0
	# Lista temporária dos ciclos descendentes deste grupo, na ordem da árvore e sem entrar em grupos aninhados.
	var members: Array[Node] = []
	_collect_members(self, members)
	# Posição do integrante nessa lista; define o atraso de alternância ou sequência. Valor -1 indica que ele não está na lista.
	var index := members.find(member)
	if index < 0:
		return 0.0
	if pattern == Pattern.ALTERNATING:
		return (index % 2) * (off_time + warning_time + on_time) * 0.5
	return index * sequence_step

## node: Nó atual da busca ou da desativação recursiva.
## result: Lista de integrantes que é preenchida durante a busca recursiva.
func _collect_members(node: Node, result: Array[Node]) -> void:
	# Filho atual na busca dos integrantes; grupos aninhados são ignorados para manter seus relógios independentes.
	for child in node.get_children():
		if child is LaserGroup:
			continue
		if child is LaserCycle:
			result.append(child)
		else:
			_collect_members(child, result)
