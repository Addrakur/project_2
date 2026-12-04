@tool
class_name LaserGroup
extends LaserCycle

enum Pattern { MANUAL, SIMULTANEOUS, ALTERNATING, SEQUENCE }

@export_group("Pattern")
@export var pattern: Pattern = Pattern.MANUAL
@export_range(0.0, 120.0, 0.05, "or_greater") var sequence_step: float = 1.0

func _ready() -> void:
	# Advance the shared clock before its lasers read it.
	process_physics_priority = -20
	super._ready()

func member_offset(member: Node) -> float:
	if pattern == Pattern.MANUAL or pattern == Pattern.SIMULTANEOUS:
		return 0.0
	var members: Array[Node] = []
	_collect_members(self, members)
	var index := members.find(member)
	if index < 0:
		return 0.0
	if pattern == Pattern.ALTERNATING:
		return (index % 2) * (off_time + warning_time + on_time) * 0.5
	return index * sequence_step

func _collect_members(node: Node, result: Array[Node]) -> void:
	for child in node.get_children():
		if child is LaserGroup:
			continue
		if child is LaserCycle:
			result.append(child)
		else:
			_collect_members(child, result)
