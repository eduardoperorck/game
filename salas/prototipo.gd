extends Node3D
## Sala de protótipo: um pedaço da sala 6 (a escada) em blocos cinza.
##
## Serve para testar o movimento, a câmera, o visual de HQ e a regra do mundo:
## a escada só existe depois que a menina lembra dela.

## Abaixo desta altura o protagonista caiu no vão e volta ao último checkpoint.
@export var altura_de_queda := -12.0

var _retorno: Marker3D

@onready var protagonista: Protagonista = $Protagonista
@onready var _estado: Label = %Estado
@onready var _mensagem: Label = %Mensagem
@onready var _chegada: Area3D = $Chegada
@onready var _vida: HBoxContainer = %Vida


func _ready() -> void:
	Memoria.reiniciar()
	_retorno = $Checkpoints/Inicio
	protagonista.teleportar(_retorno.global_position)
	Memoria.memoria_mudou.connect(_ao_mudar_memoria)
	_chegada.body_entered.connect(_ao_chegar)
	protagonista.vida_mudou.connect(_atualizar_vida)
	protagonista.morreu.connect(_ao_morrer)
	for inimigo in $Inimigos.get_children():
		if inimigo is Corretor and inimigo.ia:
			inimigo.arquivado.connect(_mostrar.bind("O Corretor foi arquivado."))
	_mensagem.visible = false
	_atualizar_estado()
	_atualizar_vida(protagonista.vida)


func _physics_process(_delta: float) -> void:
	for ponto: Marker3D in $Checkpoints.get_children():
		if protagonista.global_position.x > ponto.global_position.x and ponto.global_position.x > _retorno.global_position.x:
			_retorno = ponto
	if protagonista.global_position.y < altura_de_queda:
		protagonista.teleportar(_retorno.global_position)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"reiniciar"):
		get_tree().reload_current_scene()


func _ao_mudar_memoria(id: StringName, _forca: int, existe: bool) -> void:
	_atualizar_estado()
	if id == &"escada_relogio" and existe:
		_mostrar("A menina lembrou da escada. Agora ela existe.")


## Sem vida: volta ao último checkpoint, inteiro. (Por enquanto sem perder nada.)
func _ao_morrer() -> void:
	protagonista.teleportar(_retorno.global_position)
	protagonista.restaurar_vida()
	_mostrar("Você caiu. De volta ao checkpoint.")


## Uma marca de tinta por ponto de vida; vazia quando perdeu.
func _atualizar_vida(vida: int) -> void:
	while _vida.get_child_count() < protagonista.vida_maxima:
		var marca := ColorRect.new()
		marca.custom_minimum_size = Vector2(28, 28)
		_vida.add_child(marca)
	for i in _vida.get_child_count():
		var marca := _vida.get_child(i) as ColorRect
		marca.color = Color(0.07, 0.06, 0.08) if i < vida else Color(0.07, 0.06, 0.08, 0.18)


func _ao_chegar(corpo: Node3D) -> void:
	if corpo is Protagonista:
		_mostrar("Fim do protótipo. R recomeça.")


func _mostrar(texto: String) -> void:
	_mensagem.text = texto
	_mensagem.visible = true


func _atualizar_estado() -> void:
	var linhas: PackedStringArray = []
	for id in [&"escada_relogio", &"menina_da_fila", &"protagonista"]:
		var situacao := "existe" if Memoria.existe(id) else "esquecida"
		linhas.append("%s: força %d (%s)" % [Memoria.nome(id), Memoria.forca(id), situacao])
	_estado.text = "\n".join(linhas)
