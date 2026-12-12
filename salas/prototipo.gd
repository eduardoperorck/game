extends Sala
## Sala de protótipo: um pedaço da sala 6 (a escada) em blocos cinza.
##
## Serve para testar o movimento, a câmera, o visual de HQ e a regra do mundo:
## a escada só existe depois que a menina lembra dela. A saída leva ao corredor
## da sala 3, com as lutas.

const PROXIMA := "res://salas/sala3_fuga.tscn"

@onready var _estado: Label = %Estado
@onready var _chegada: Area3D = $Chegada


func _ready() -> void:
	Memoria.reiniciar()
	super._ready()
	Memoria.memoria_mudou.connect(_ao_mudar_memoria)
	_chegada.body_entered.connect(_ao_chegar)
	for inimigo in $Inimigos.get_children():
		if inimigo is Corretor and inimigo.ia:
			inimigo.arquivado.connect(_mostrar.bind("O Corretor foi arquivado.", 3.0))
	_atualizar_estado()


func _ao_mudar_memoria(id: StringName, _forca: int, existe: bool) -> void:
	_atualizar_estado()
	if id == &"escada_relogio" and existe:
		_mostrar("A menina lembrou da escada. Agora ela existe.")


func _ao_chegar(corpo: Node3D) -> void:
	if not corpo is Protagonista:
		return
	_mostrar("Pela saída, os escritórios do Arquivo...")
	# Só troca de cena quando esta é a cena do jogo (nos testes ela não é).
	if get_tree().current_scene == self:
		await get_tree().create_timer(1.5).timeout
		get_tree().change_scene_to_file(PROXIMA)


func _atualizar_estado() -> void:
	var linhas: PackedStringArray = []
	for id in [&"escada_relogio", &"menina_da_fila", &"protagonista"]:
		var situacao := "existe" if Memoria.existe(id) else "esquecida"
		linhas.append("%s: força %d (%s)" % [Memoria.nome(id), Memoria.forca(id), situacao])
	_estado.text = "\n".join(linhas)
