class_name Interacao
extends Area3D
## Área onde o protagonista aperta "interagir" (E) para conversar.
##
## Enquanto o diálogo em Ink não está ligado ao Godot, as falas e as tags do
## roteiro ficam aqui, no Inspetor. Depois, isto vai chamar uma cena do Ink.

signal interagiu(indice: int)

@export var aviso := "F · conversar"
## Uma fala por vez, a cada interação. A última fica repetindo.
@export var falas: PackedStringArray = []
## Tags do roteiro executadas quando a última fala aparece,
## por exemplo "memoria: lembrar escada_relogio".
@export var tags_no_fim: PackedStringArray = []
## Volta à primeira fala quando o protagonista se afasta (a menina esquece),
## até a última fala acontecer.
@export var esquece_ao_sair := false
@export var balao: Label3D
@export var rotulo_aviso: Label3D

var perto := false
var indice := -1
var _tags_feitas := false


func _ready() -> void:
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	if balao:
		balao.visible = false
	_atualizar_aviso()


func _process(_delta: float) -> void:
	if perto and Input.is_action_just_pressed(&"interagir"):
		interagir()


func interagir() -> void:
	if falas.is_empty():
		return
	indice = mini(indice + 1, falas.size() - 1)
	if balao:
		balao.text = falas[indice]
		balao.visible = true
	if indice == falas.size() - 1 and not _tags_feitas:
		_tags_feitas = true
		Roteiro.executar(Array(tags_no_fim))
	interagiu.emit(indice)
	_atualizar_aviso()


func _ao_entrar(corpo: Node3D) -> void:
	if corpo is Protagonista:
		perto = true
		_atualizar_aviso()


func _ao_sair(corpo: Node3D) -> void:
	if corpo is Protagonista:
		perto = false
		if balao:
			balao.visible = false
		if esquece_ao_sair and not _tags_feitas:
			indice = -1
		_atualizar_aviso()


func _atualizar_aviso() -> void:
	if rotulo_aviso:
		rotulo_aviso.text = aviso
		rotulo_aviso.visible = perto and not (balao and balao.visible and indice == falas.size() - 1)
