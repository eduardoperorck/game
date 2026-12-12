class_name Arquivista
extends Corretor
## O Corretor arquivista: mantém distância e lança formulários em arco.
##
## Ensina o dash: o formulário atravessa quem está no dash. Um golpe no
## formulário também o rasga no ar.

const FORMULARIO := preload("res://inimigos/corretor/formulario.tscn")

## Distância que ele tenta manter do protagonista.
@export var distancia_preferida := 5.0
## Mais longe que isso, ele se aproxima antes de lançar.
@export var alcance_arremesso := 9.0
## Tempo de voo do formulário, em segundos: mais tempo, arco mais alto.
@export var tempo_voo := 0.9
## Parado depois de lançar, antes de mirar de novo.
@export var recarga_arremesso := 1.4


func _perseguir(alvo: Protagonista) -> void:
	if alvo == null or absf(alvo.global_position.x - global_position.x) > alcance_visao * 1.5:
		estado = Estado.PATRULHA
		return
	var dx := alvo.global_position.x - global_position.x
	if dx != 0.0:
		_virar(signf(dx))
	var distancia := absf(dx)
	if distancia < distancia_preferida - 1.0:
		# Recua, de frente para o protagonista, sem cair da beirada.
		velocity.x = 0.0 if _beirada_a_frente(-olhando) else -olhando * velocidade_perseguir * 0.7
		if distancia < alcance_ataque:
			_erguer_carimbo()
	elif distancia > alcance_arremesso and not _beirada_a_frente():
		velocity.x = olhando * velocidade_patrulha
	else:
		# Ao alcance, ou sem como chegar mais perto: lança daqui mesmo.
		_erguer_carimbo()


func _bater(alvo: Protagonista) -> void:
	_aviso.visible = false
	_carimbo.rotation.z = -0.4
	create_tween().tween_property(_carimbo, "rotation:z", 0.0, 0.3)
	estado = Estado.RECUPERAR
	_timer = recarga_arremesso
	golpeou.emit()
	if alvo:
		lancar_em(alvo.global_position + Vector3(0, 0.9, 0))


## Lança um formulário que cai no ponto dado depois de "tempo_voo" segundos.
func lancar_em(ponto: Vector3) -> Formulario:
	var papel: Formulario = FORMULARIO.instantiate()
	get_parent().add_child(papel)
	var saida := global_position + Vector3(olhando * 0.5, 1.6, 0.0)
	papel.global_position = saida
	var d := ponto - saida
	papel.velocidade = Vector3(d.x / tempo_voo, (d.y + 0.5 * papel.gravidade * tempo_voo * tempo_voo) / tempo_voo, 0.0)
	papel.dano = dano
	return papel
