@tool
extends LaserBeam

# Compatibility for existing level instances. New levels can use laser.tscn.
## Referência antiga ao primeiro marcador; é transferida para origin_a para manter as fases existentes compatíveis.
@export var laser_origin_a: Marker2D
## Referência antiga ao segundo marcador; é transferida para origin_b para manter as fases existentes compatíveis.
@export var laser_origin_b: Marker2D
## Tempo ligado do sistema antigo, em segundos. Converte-se em on_time, com mínimo efetivo de 0,1 segundo.
@export var laser_time_on: float = 2.0
## Intervalo desligado do sistema antigo, em segundos. Converte-se em off_time, com mínimo efetivo de 0,1 segundo.
@export var laser_cooldown: float = 2.0
## Espera inicial antiga, em segundos. Converte-se em initial_delay, com mínimo efetivo de 0,1 segundo.
@export var laser_start_delay: float = 0.0
## Polígono externo do sistema antigo. É desativado durante o jogo porque o novo laser calcula sua própria colisão.
@export var laser_collision: CollisionPolygon2D
## Multiplicador antigo da velocidade do aviso. A duração convertida é 2 dividido por este valor; valores não positivos usam 1.
@export var turning_on_speed: float = 1.0

func _ready() -> void:
	if is_instance_valid(laser_origin_a):
		origin_a = laser_origin_a
	if is_instance_valid(laser_origin_b):
		origin_b = laser_origin_b
	on_time = maxf(laser_time_on, 0.1)
	off_time = maxf(laser_cooldown, 0.1)
	warning_time = 2.0 / (turning_on_speed if turning_on_speed > 0.0 else 1.0)
	initial_delay = maxf(laser_start_delay, 0.1)
	# The old cycle started with its warning, before its first cooldown.
	super._ready()
	if not Engine.is_editor_hint() and is_instance_valid(laser_collision):
		laser_collision.set_deferred("disabled", true)
	if is_instance_valid(laser_origin_a) and is_instance_valid(laser_origin_b):
		$EmitterA.hide()
		$EmitterB.hide()

## time: Instante efetivo em segundos usado para consultar o ciclo.
func sample_phase(time: float) -> Phase:
	if time < initial_delay:
		return super.sample_phase(time)
	return super.sample_phase(time + off_time)

## time: Instante efetivo em segundos usado para consultar o ciclo.
func sample_warning(time: float) -> float:
	return super.sample_warning(time + off_time)
