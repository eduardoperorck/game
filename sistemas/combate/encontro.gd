class_name Encontro
extends Node3D
## Um encontro de combate: ao entrar na arena, as portas fecham e a câmera trava
## até o último Corretor ser arquivado.
##
## Filhos esperados: "Gatilho" (Area3D na entrada), "Inimigos" (os Corretores) e
## "Portas" (CSGBox3D que aparecem e bloqueiam enquanto a luta dura).
## Também começa pela tag do roteiro "combate: <id>".

signal comecou
signal terminou

@export var id := &""
@export var camera: CameraLateral
## Onde o centro da câmera fica preso durante a luta.
@export var camera_esquerda := 0.0
@export var camera_direita := 0.0
## Segundos entre uma fala e outra dos Corretores (mínimo e máximo).
@export var intervalo_falas := Vector2(3.0, 5.5)

var ativo := false
var vencido := false

var _moldes: Array[Dictionary] = []
var _limites_antes := Vector2.ZERO
var _timer_fala := 0.0
var _falas: PackedStringArray = []

@onready var _inimigos: Node3D = $Inimigos
@onready var _portas: Node3D = $Portas
@onready var _gatilho: Area3D = $Gatilho


func _ready() -> void:
	add_to_group(&"encontros")
	_falas = Falas.ler("falas_corretores")
	for inimigo in _inimigos.get_children():
		_moldes.append({"cena": inimigo.scene_file_path, "transform": inimigo.transform, "nome": inimigo.name})
	_adormecer()
	_portas_fechadas(false)
	_gatilho.body_entered.connect(_ao_entrar)
	Roteiro.tag_recebida.connect(_ao_receber_tag)


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	if vivos().is_empty():
		_terminar()
		return
	_timer_fala -= delta
	if _timer_fala <= 0.0:
		falar()


func comecar() -> void:
	if ativo or vencido:
		return
	ativo = true
	_portas_fechadas(true)
	if camera:
		_limites_antes = Vector2(camera.limite_esquerda, camera.limite_direita)
		camera.limite_esquerda = camera_esquerda
		camera.limite_direita = camera_direita
	for inimigo in _inimigos.get_children():
		inimigo.process_mode = Node.PROCESS_MODE_INHERIT
	_timer_fala = 1.2
	comecou.emit()


## O protagonista caiu: tudo volta como antes da luta.
func reiniciar() -> void:
	if vencido:
		return
	if ativo:
		_soltar_camera()
	ativo = false
	for inimigo in _inimigos.get_children():
		_inimigos.remove_child(inimigo)
		inimigo.queue_free()
	for molde in _moldes:
		var novo: Node3D = load(molde["cena"]).instantiate()
		novo.name = molde["nome"]
		novo.transform = molde["transform"]
		_inimigos.add_child(novo)
	_adormecer()
	_portas_fechadas(false)


## Os inimigos que ainda não foram arquivados.
func vivos() -> Array[Node]:
	return _inimigos.get_children().filter(
		func(n: Node) -> bool: return n is Corretor and n.vida > 0 and not n.is_queued_for_deletion())


## Um Corretor qualquer diz uma fala do roteiro.
func falar() -> void:
	_timer_fala = randf_range(intervalo_falas.x, intervalo_falas.y)
	var quem := vivos()
	if quem.is_empty() or _falas.is_empty():
		return
	(quem.pick_random() as Corretor).falar(_falas[randi() % _falas.size()])


func _terminar() -> void:
	ativo = false
	vencido = true
	_portas_fechadas(false)
	_soltar_camera()
	terminou.emit()


func _soltar_camera() -> void:
	if camera:
		camera.limite_esquerda = _limites_antes.x
		camera.limite_direita = _limites_antes.y


func _adormecer() -> void:
	for inimigo in _inimigos.get_children():
		inimigo.process_mode = Node.PROCESS_MODE_DISABLED


func _portas_fechadas(fechadas: bool) -> void:
	for porta in _portas.get_children():
		porta.visible = fechadas
		if porta is CSGShape3D:
			porta.use_collision = fechadas


func _ao_entrar(corpo: Node3D) -> void:
	if corpo is Protagonista:
		comecar()


func _ao_receber_tag(chave: StringName, valor: String) -> void:
	if chave == &"combate" and StringName(valor) == id:
		comecar()
