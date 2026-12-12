class_name Estante
extends Node3D
## Uma estante de arquivo que dá para derrubar com um golpe. Ela cai para o
## lado oposto ao golpe e prende quem estiver ali. Depois de um tempo, levanta.

signal caiu

## Até onde, depois de cair, ela pega inimigos.
@export var alcance_queda := 3.4
@export var dano_da_queda := 2
@export var tempo_caida := 5.0

var caida := false
var _pivo: Node3D


func _ready() -> void:
	add_to_group(&"atingivel")
	_pivo = get_node_or_null(^"Pivo")


func receber_golpe(_quanto: int, origem_x: float) -> void:
	if caida:
		return
	caida = true
	var lado := signf(global_position.x - origem_x)
	if lado == 0.0:
		lado = 1.0
	var alvo_rot := -lado * PI * 0.5
	if _pivo:
		_pivo.position.x = lado * 0.4
		var t := create_tween()
		t.tween_property(_pivo, "rotation:z", alvo_rot, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(_esmagar.bind(lado))
		t.tween_interval(tempo_caida)
		t.tween_property(_pivo, "rotation:z", 0.0, 0.6)
		t.tween_callback(func() -> void: caida = false)
	else:
		_esmagar(lado)
	caiu.emit()


## Pega quem está no chão do lado em que ela caiu.
func _esmagar(lado: float) -> void:
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		if no == self or not (no is Node3D) or no is Estante:
			continue
		var alvo := no as Node3D
		var d := alvo.global_position - global_position
		var frente := d.x * lado
		if frente > 0.0 and frente < alcance_queda and absf(d.y) < 1.5 and absf(d.z) < 1.2:
			alvo.call(&"receber_golpe", dano_da_queda, global_position.x)
