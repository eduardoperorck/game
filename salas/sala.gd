class_name Sala
extends Node3D
## O que toda sala tem: checkpoints, queda no vão, vida no HUD, voltar ao
## checkpoint sem vida e recomeçar com R.
##
## A cena precisa de: "Protagonista", "Checkpoints" (Marker3D, o primeiro é o
## início) e, no HUD, os nós únicos %Vida (HBoxContainer) e %Mensagem (Label).

## Abaixo desta altura o protagonista caiu no vão e volta ao último checkpoint.
@export var altura_de_queda := -12.0

var _retorno: Marker3D
var _tween_mensagem: Tween

@onready var protagonista: Protagonista = $Protagonista
@onready var _mensagem: Label = %Mensagem
@onready var _vida: HBoxContainer = %Vida


func _ready() -> void:
	_retorno = $Checkpoints.get_child(0)
	protagonista.teleportar(_retorno.global_position)
	protagonista.vida_mudou.connect(_atualizar_vida)
	protagonista.morreu.connect(_ao_morrer)
	_mensagem.visible = false
	_atualizar_vida(protagonista.vida)


func _physics_process(_delta: float) -> void:
	var onde := _progresso(protagonista.global_position)
	for ponto: Marker3D in $Checkpoints.get_children():
		var marca := _progresso(ponto.global_position)
		if onde > marca and marca > _progresso(_retorno.global_position):
			_retorno = ponto
	if protagonista.global_position.y < altura_de_queda:
		protagonista.teleportar(_retorno.global_position)


## Quanto já se andou na sala: o X, ou a distância no trilho, se houver.
func _progresso(posicao: Vector3) -> float:
	if protagonista.trilho:
		return protagonista.trilho.offset_de(posicao)
	return posicao.x


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"reiniciar"):
		get_tree().reload_current_scene()


## Sem vida: volta ao último checkpoint, inteiro, e as lutas em andamento recomeçam.
func _ao_morrer() -> void:
	protagonista.teleportar(_retorno.global_position)
	protagonista.restaurar_vida()
	get_tree().call_group(&"encontros", &"reiniciar")
	_mostrar("Você caiu. De volta ao checkpoint.", 3.0)


## Uma marca clara por ponto de vida; apagada quando perdeu.
func _atualizar_vida(vida: int) -> void:
	while _vida.get_child_count() < protagonista.vida_maxima:
		var marca := ColorRect.new()
		marca.custom_minimum_size = Vector2(28, 28)
		_vida.add_child(marca)
	for i in _vida.get_child_count():
		var marca := _vida.get_child(i) as ColorRect
		marca.color = Color(0.79, 0.78, 0.75) if i < vida else Color(0.79, 0.78, 0.75, 0.15)


## Mostra uma mensagem no alto da tela. Com segundos > 0, ela some sozinha.
func _mostrar(texto: String, segundos: float = 0.0) -> void:
	_mensagem.text = texto
	_mensagem.visible = true
	if _tween_mensagem:
		_tween_mensagem.kill()
	if segundos > 0.0:
		_tween_mensagem = create_tween()
		_tween_mensagem.tween_interval(segundos)
		_tween_mensagem.tween_callback(func() -> void: _mensagem.visible = false)
