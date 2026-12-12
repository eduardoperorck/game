class_name Espinhos
extends Area3D
## Pregos de arquivo no chão. Machucam e devolvem o protagonista a um ponto seguro.

@export var dano := 1
## Para onde ele volta depois de cair nos pregos.
@export var retorno := Vector3.ZERO


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	body_entered.connect(_ao_entrar)


func _ao_entrar(corpo: Node3D) -> void:
	var p := corpo as Protagonista
	if p == null:
		return
	p.invulneravel = false
	p.tomar_dano(dano, global_position.x)
	if p.vida > 0:
		p.teleportar.call_deferred(retorno)
