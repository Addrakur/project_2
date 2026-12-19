@tool
class_name LaserBeam
extends LaserCycle

signal player_hit(player: Player)

@export_group("Beam")
## Marcador do primeiro emissor. Se vazio, usa o filho Start desta instância.
@export var origin_a: Marker2D
## Marcador do segundo emissor. Se vazio, usa o filho End desta instância.
@export var origin_b: Marker2D
## Espessura do feixe ligado e da consulta de dano, em pixels do mundo. O aviso cresce até essa largura.
@export_range(0.25, 32.0, 0.25) var beam_width: float = 2.0
## Camadas de corpos sólidos que interrompem os feixes. Valor 4 seleciona a camada 3, usada pelo chão e pelas plataformas.
@export_flags_2d_physics var obstacle_mask: int = 4
## Camadas pesquisadas nas consultas de dano. Valor 1 seleciona a camada 1; apenas objetos Player encontrados recebem o efeito.
@export_flags_2d_physics var player_mask: int = 1
@export_group("Synchronization")
## Grupo que fornece o relógio, o modo e os tempos compartilhados. Se vazio, procura o LaserGroup pai; sem grupo, funciona independentemente.
@export var group: LaserGroup
## Atraso individual em segundos. Soma-se ao atraso do padrão do grupo; enquanto o início está pendente, o feixe fica desligado.
@export_range(0.0, 120.0, 0.05, "or_greater") var phase_offset: float = 0.0

## Etapa efetiva atual: OFF (desligado), WARNING (aviso sem dano) ou ON (ligado e letal).
var phase: Phase = Phase.OFF
## Comprimentos locais atuais dos dois feixes após o bloqueio: x para o lado A e y para o lado B.
var beam_lengths: Vector2 = Vector2.ZERO
## Referências internas aos dois Line2D usados para desenhar os lados A e B.
var _lines: Array[Line2D] = []
## Referências internas às duas formas retangulares que definem a geometria das consultas de dano.
var _shapes: Array[CollisionShape2D] = []
## Textura do feixe ligado, carregada uma vez e reutilizada na renderização.
var _on_texture: Texture2D = preload("res://assets/16x16/componentes/lab/laser_beam.png")
## Textura usada durante o aviso não letal, carregada uma vez e reutilizada.
var _warning_texture: Texture2D = preload("res://assets/16x16/componentes/lab/laser_beam_off.png")

func _ready() -> void:
	if origin_a == null:
		origin_a = get_node("Start")
	if origin_b == null:
		origin_b = get_node("End")
	_lines = [$BeamA, $BeamB]
	_shapes = [$HitArea/ShapeA, $HitArea/ShapeB]
	# Forma de colisão atual; recebe um retângulo próprio e a posição, rotação e tamanho do respectivo feixe.
	for shape in _shapes:
		shape.shape = RectangleShape2D.new()
	if group == null:
		# Nó pai em análise na procura do grupo mais próximo, sem ultrapassar a Screen.
		var ancestor := get_parent()
		while ancestor != null and not ancestor is Screen:
			if ancestor is LaserGroup:
				group = ancestor
				break
			ancestor = ancestor.get_parent()
	super._ready()
	if is_instance_valid(group) and not group.cycle_changed.is_connected(_update_beams):
		group.cycle_changed.connect(_update_beams)
	_update_beams()

## _delta: Tempo desde o último quadro; não é utilizado nesta função.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and not _lines.is_empty():
		_update_beams()

## delta: Tempo em segundos desde o último passo de física.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not is_instance_valid(group):
		super._physics_process(delta)
	_update_beams()
	if phase == Phase.ON:
		_damage_players()

func _update_beams() -> void:
	if not is_instance_valid(origin_a) or not is_instance_valid(origin_b):
		return
	# Fonte dos tempos e do estado: o grupo associado ou o próprio laser independente.
	var clock: LaserCycle = group if is_instance_valid(group) else self
	# Atraso efetivo deste laser: deslocamento individual somado ao deslocamento calculado pelo grupo.
	var offset := phase_offset
	if is_instance_valid(group):
		offset += group.member_offset(self)
	# Tempo efetivo usado para consultar a fase, já descontado o atraso deste laser.
	var time := clock.elapsed - offset
	phase = clock.sample_phase(time) if screen_active and cycle_enabled else Phase.OFF
	# Verdadeiro no editor; permite mostrar o feixe completo mesmo sem o jogo estar rodando.
	var preview := Engine.is_editor_hint()
	# Determina se o desenho deve aparecer, seja na prévia do editor ou nas etapas de aviso e ligado.
	var visible_beam := preview or phase != Phase.OFF
	# Posição global do primeiro emissor.
	var a := origin_a.global_position
	# Posição global do segundo emissor.
	var b := origin_b.global_position
	# Destinos iniciais das duas consultas: B para o feixe que sai de A e A para o que sai de B.
	var ends := [b, a]
	# Origens das duas consultas: primeiro A, depois B.
	var starts := [a, b]
	# Índice do lado processado: 0 corresponde ao feixe A e 1 ao feixe B.
	for index in range(2):
		# Origem global do feixe que está sendo calculado.
		var start: Vector2 = starts[index]
		# Destino global do feixe, encurtado até o primeiro obstáculo encontrado.
		var end: Vector2 = ends[index]
		if not preview and start.distance_squared_to(end) > 0.0001:
			# Consulta física do segmento entre os emissores, limitada às camadas de obstáculos.
			var ray := PhysicsRayQueryParameters2D.create(start, end, obstacle_mask)
			ray.hit_from_inside = true
			# Resultado da consulta física atual; informa o obstáculo e a posição atingida, ou fica vazio quando não há colisão.
			var hit := get_world_2d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				end = hit.position
		# Origem do feixe convertida para as coordenadas locais do laser.
		var local_start := to_local(start)
		# Fim do feixe convertido para as coordenadas locais do laser.
		var local_end := to_local(end)
		# Comprimento local do segmento que permanece livre até o obstáculo.
		var length := local_start.distance_to(local_end)
		beam_lengths[index] = length
		# Line2D correspondente ao lado atual; recebe os pontos, a textura, a visibilidade e a largura.
		var line := _lines[index]
		line.points = PackedVector2Array([local_start, local_end])
		line.visible = visible_beam and length > 0.001
		line.texture = _on_texture if phase == Phase.ON or preview else _warning_texture
		line.width = beam_width if phase != Phase.WARNING else lerpf(0.15, beam_width, clock.sample_warning(time))
		# Forma de colisão atual; recebe um retângulo próprio e a posição, rotação e tamanho do respectivo feixe.
		var shape := _shapes[index]
		shape.position = (local_start + local_end) * 0.5
		shape.rotation = (local_end - local_start).angle()
		(shape.shape as RectangleShape2D).size = Vector2(maxf(length, 0.001), beam_width)
		# The Area is a geometry container; exact physics queries below avoid stale
		# overlap lists when an obstacle moves or the laser switches on around a player.
		shape.visible = visible_beam
	$EmitterA.global_position = a
	$EmitterA.rotation = (to_local(b) - to_local(a)).angle() - PI / 2.0
	$EmitterB.global_position = b
	$EmitterB.rotation = (to_local(a) - to_local(b)).angle() - PI / 2.0

func _damage_players() -> void:
	# Conjunto de identificadores dos jogadores já atingidos nesta verificação, evitando dano duplicado pelos dois feixes.
	var damaged: Dictionary = {}
	# Índice do lado processado: 0 corresponde ao feixe A e 1 ao feixe B.
	for index in range(2):
		if beam_lengths[index] <= 0.001:
			continue
		# Forma de colisão atual; recebe um retângulo próprio e a posição, rotação e tamanho do respectivo feixe.
		var shape := _shapes[index]
		# Consulta retangular de dano, usando a forma e a transformação atualizadas do feixe.
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape.shape
		query.transform = shape.global_transform
		query.collision_mask = player_mask
		# Resultado da consulta física atual; informa o obstáculo e a posição atingida, ou fica vazio quando não há colisão.
		for hit in get_world_2d().direct_space_state.intersect_shape(query, 64):
			# Corpo encontrado na área do feixe; só aciona o efeito quando é uma instância de Player.
			var player = hit.collider
			if player is Player and not damaged.has(player.get_instance_id()):
				damaged[player.get_instance_id()] = true
				player_hit.emit(player)
				if is_instance_valid(player.screen_manager):
					player.screen_manager.player_die()
				# Respawning can reset this clock during this same physics step.
				if not cycle_enabled or phase != Phase.ON:
					return

func stop_cycle() -> void:
	super.stop_cycle()
	if is_node_ready():
		_update_beams()

func reset_cycle() -> void:
	super.reset_cycle()
	if is_node_ready() and not _lines.is_empty():
		_update_beams()

## value: Novo estado de ativação da tela.
## restart: Se verdadeiro, restaura a configuração inicial ao alterar o estado da tela.
func set_screen_active(value: bool, restart: bool = true) -> void:
	super.set_screen_active(value, restart)
	if is_node_ready():
		_update_beams()
