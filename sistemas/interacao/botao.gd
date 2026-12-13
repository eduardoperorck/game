class_name Botao
extends Area3D
## Uma área onde o protagonista aperta E para fazer algo: pegar uma arma,
## pôr uma relíquia, chamar um inimigo. Quem cria liga o sinal "apertado".

signal apertado
## O protagonista chegou perto (true) ou saiu (false).
signal perto_mudou(dentro: bool)

@export var aviso := "F · usar":
	set(valor):
		aviso = valor
		if _rotulo:
			_rotulo.text = valor

var perto := false
var _rotulo: Label3D


func _ready() -> void:
	add_to_group(&"botao")
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	_rotulo = Label3D.new()
	_rotulo.text = aviso
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.font_size = 36
	_rotulo.outline_size = 10
	_rotulo.modulate = Color(0.79, 0.78, 0.75)
	_rotulo.outline_modulate = Color(0.05, 0.05, 0.07)
	_rotulo.position = Vector3(0, 2.7, 0)
	_rotulo.visible = false
	add_child(_rotulo)
	body_entered.connect(func(corpo: Node3D) -> void: _ao_mudar(corpo, true))
	body_exited.connect(func(corpo: Node3D) -> void: _ao_mudar(corpo, false))


func _process(_delta: float) -> void:
	if perto and Input.is_action_just_pressed(&"interagir"):
		apertado.emit()


func _ao_mudar(corpo: Node3D, dentro: bool) -> void:
	if corpo is Protagonista or corpo.is_in_group(&"heroi"):
		perto = dentro
		_rotulo.visible = dentro
		perto_mudou.emit(dentro)
