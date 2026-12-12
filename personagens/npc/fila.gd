extends Node3D
## A fila do Purgatório: cada pessoa diz uma frase quando o protagonista aperta E perto dela.
##
## As áreas de conversa são criadas aqui, uma por pessoa, para a cena não
## precisar repetir os mesmos nós catorze vezes.

## Uma frase por pessoa, na ordem da fila. Use "|" para mais de uma fala.
@export var falas: PackedStringArray = [
	"Não fura a fila.",
	"Faz tempo que eu tô aqui. Não lembro desde quando.",
	"Senha? Que senha?",
	"Eu tinha um nome. Tenho quase certeza.",
	"Shh. Se fizer barulho, o Corretor vem.",
	"Cuidado com o carimbo dele.|Espera ele bater. Aí você bate.",
	"O guichê nunca abre.",
	"Você também não sabe por que tá aqui?",
	"Dizem que a menina lá do outro lado do buraco ainda lembra das coisas.",
	"Pulou o buraco? Eu nunca tive coragem.",
	"Eu? Eu tô bem. Acho.",
	"A menina de vermelho, logo ali. Fala com ela.",
]
## Pessoas sem fala (as que ficam coladas na menina, para não disputar o E com ela).
@export var calados: PackedStringArray = ["Pessoa13", "Pessoa14"]
@export var largura := 1.0


func _ready() -> void:
	var indice := 0
	for pessoa in get_children():
		if not pessoa is MeshInstance3D or String(pessoa.name) in calados:
			continue
		_dar_voz(pessoa, falas[indice % falas.size()].split("|"))
		indice += 1


func _dar_voz(pessoa: Node3D, linhas: PackedStringArray) -> void:
	var x := pessoa.position.x
	var conversa := Interacao.new()
	conversa.name = "Conversa" + String(pessoa.name)
	conversa.collision_layer = 0
	conversa.collision_mask = 2
	conversa.monitorable = false
	conversa.aviso = "E · falar"
	conversa.falas = linhas
	conversa.esquece_ao_sair = true
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(largura, 3.0, 4.0)
	forma.shape = caixa
	forma.position = Vector3(0, 1.5, 0)
	conversa.add_child(forma)
	conversa.position = Vector3(x, 0, 0)
	conversa.balao = _rotulo("Balao", Vector3(x, 2.7, 0), 46, 20)
	conversa.balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conversa.balao.width = 520.0
	conversa.rotulo_aviso = _rotulo("Aviso", Vector3(x, 2.1, 0), 32, 14)
	add_child(conversa)


func _rotulo(nome: String, onde: Vector3, tamanho: int, contorno: int) -> Label3D:
	var rotulo := Label3D.new()
	rotulo.name = nome
	rotulo.position = onde
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.modulate = Color(0.07, 0.06, 0.08)
	rotulo.outline_modulate = Color(0.98, 0.96, 0.9)
	rotulo.font_size = tamanho
	rotulo.outline_size = contorno
	add_child(rotulo)
	return rotulo
