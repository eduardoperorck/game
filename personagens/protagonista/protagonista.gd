class_name Protagonista
extends CharacterBody3D
## O protagonista. Anda num plano (X e Y), como num jogo 2D, num mundo 3D.
##
## Os números ficam no Inspetor, agrupados. Ajuste jogando: a sensação do
## controle é o que mais pesa num jogo de plataforma.

signal pulou
signal pousou
signal dash_comecou

@export_group("Andar")
@export var velocidade := 7.0
@export var aceleracao_chao := 70.0
@export var aceleracao_ar := 40.0
@export var frenagem_chao := 90.0

@export_group("Pulo")
## Altura máxima, em metros, segurando o botão.
@export var altura_pulo := 3.2
## Segundos até o topo do pulo.
@export var tempo_ate_o_topo := 0.38
## Na queda a gravidade aumenta: o pulo fica firme, não flutuante.
@export var gravidade_na_queda := 1.6
## Soltar o botão cedo corta a subida (pulo curto).
@export_range(0.0, 1.0) var corte_do_pulo := 0.4
@export var queda_maxima := 22.0
## Ainda dá para pular logo depois de sair da beirada.
@export var tempo_coiote := 0.1
## Apertar pular um pouco antes de tocar o chão também vale.
@export var tempo_buffer := 0.12

@export_group("Dash")
@export var velocidade_dash := 20.0
@export var duracao_dash := 0.16
@export var recarga_dash := 0.45
## Durante o dash (e um pouco depois) nada machuca: serve de esquiva.
@export var invulneravel_depois := 0.05

## 1 olhando para a direita, -1 para a esquerda.
var olhando := 1.0
var invulneravel := false
var em_dash := false
## 0 lápis, 0,5 tinta, 1 cor.
var traco := 0.0

var _gravidade: float
var _velocidade_pulo: float
var _timer_coiote := 0.0
var _timer_buffer := 0.0
var _timer_dash := 0.0
var _timer_recarga := 0.0
var _timer_invulneravel := 0.0
var _segurando_pulo := false
var _dash_no_ar := true
var _estava_no_chao := false
var _materiais: Array[ShaderMaterial] = []
var _tween_traco: Tween

@onready var _visual: Node3D = $Visual
@onready var _pose: Node3D = $Visual/Pose


func _ready() -> void:
	_calcular_pulo()
	_preparar_materiais()
	definir_traco(0.0, false)
	Roteiro.traco_mudou.connect(definir_traco)


## Gravidade e força do pulo saem da altura e do tempo até o topo.
func _calcular_pulo() -> void:
	_gravidade = 2.0 * altura_pulo / (tempo_ate_o_topo * tempo_ate_o_topo)
	_velocidade_pulo = _gravidade * tempo_ate_o_topo


func _physics_process(delta: float) -> void:
	var no_chao := is_on_floor()
	if no_chao:
		_timer_coiote = tempo_coiote
		_dash_no_ar = true
		if not _estava_no_chao:
			_ao_pousar()
	else:
		_timer_coiote -= delta
	_estava_no_chao = no_chao

	_timer_buffer -= delta
	_timer_recarga -= delta
	if Input.is_action_just_pressed(&"pular"):
		_timer_buffer = tempo_buffer

	if em_dash:
		_continuar_dash(delta)
	else:
		_andar(delta, no_chao)
		_cair(delta, no_chao)
		_tentar_pular()
		if Input.is_action_just_pressed(&"dash"):
			_tentar_dash(no_chao)

	_atualizar_invulnerabilidade(delta)
	velocity.z = 0.0
	move_and_slide()


func _process(delta: float) -> void:
	# O visual volta ao tamanho normal depois de esticar ou amassar.
	_visual.scale = _visual.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))


# ---------- Movimento ----------

func _andar(delta: float, no_chao: bool) -> void:
	var direcao := Input.get_axis(&"mover_esquerda", &"mover_direita")
	if direcao != 0.0:
		_virar(signf(direcao))
	var alvo := direcao * velocidade
	var taxa: float
	if not no_chao:
		taxa = aceleracao_ar
	elif direcao == 0.0:
		taxa = frenagem_chao
	else:
		taxa = aceleracao_chao
	velocity.x = move_toward(velocity.x, alvo, taxa * delta)


func _cair(delta: float, no_chao: bool) -> void:
	if no_chao and velocity.y <= 0.0:
		return
	if _segurando_pulo and not Input.is_action_pressed(&"pular"):
		_segurando_pulo = false
		if velocity.y > 0.0:
			velocity.y *= corte_do_pulo
	var g := _gravidade
	if velocity.y <= 0.0:
		_segurando_pulo = false
		g *= gravidade_na_queda
	velocity.y = maxf(velocity.y - g * delta, -queda_maxima)


func _tentar_pular() -> void:
	if _timer_buffer <= 0.0 or _timer_coiote <= 0.0:
		return
	_timer_buffer = 0.0
	_timer_coiote = 0.0
	_segurando_pulo = true
	velocity.y = _velocidade_pulo
	_esticar(Vector3(0.8, 1.2, 0.8))
	pulou.emit()


func _tentar_dash(no_chao: bool) -> void:
	if _timer_recarga > 0.0 or (not no_chao and not _dash_no_ar):
		return
	if not no_chao:
		_dash_no_ar = false
	em_dash = true
	invulneravel = true
	_timer_dash = duracao_dash
	_timer_recarga = recarga_dash
	_segurando_pulo = false
	velocity = Vector3(olhando * velocidade_dash, 0.0, 0.0)
	_esticar(Vector3(1.3, 0.75, 1.0))
	dash_comecou.emit()


func _continuar_dash(delta: float) -> void:
	_timer_dash -= delta
	velocity = Vector3(olhando * velocidade_dash, 0.0, 0.0)
	if _timer_dash <= 0.0:
		em_dash = false
		_timer_invulneravel = invulneravel_depois
		velocity.x = olhando * velocidade


func _atualizar_invulnerabilidade(delta: float) -> void:
	if em_dash:
		return
	_timer_invulneravel -= delta
	invulneravel = _timer_invulneravel > 0.0


func _ao_pousar() -> void:
	_esticar(Vector3(1.25, 0.8, 1.25))
	pousou.emit()


func _virar(lado: float) -> void:
	if lado == olhando:
		return
	olhando = lado
	# Espelha o desenho, como numa animação 2D.
	_pose.scale.x = lado


func _esticar(escala: Vector3) -> void:
	_visual.scale = escala


## Leva o protagonista a um ponto, parado (para checkpoints e testes).
func teleportar(ponto: Vector3) -> void:
	global_position = Vector3(ponto.x, ponto.y, 0.0)
	velocity = Vector3.ZERO
	em_dash = false
	_segurando_pulo = false


# ---------- Traço (lápis, tinta, cor) ----------

func definir_traco(valor: float, animar: bool = true) -> void:
	traco = valor
	if _tween_traco:
		_tween_traco.kill()
	if not animar:
		_aplicar_traco(valor)
		return
	_tween_traco = create_tween()
	_tween_traco.tween_method(_aplicar_traco, _ler_traco(), valor, 1.2)


func _aplicar_traco(valor: float) -> void:
	for material in _materiais:
		material.set_shader_parameter(&"lembrado", valor)


func _ler_traco() -> float:
	if _materiais.is_empty():
		return traco
	var valor: Variant = _materiais[0].get_shader_parameter(&"lembrado")
	return valor if valor is float else 0.0


func _preparar_materiais() -> void:
	for no in _visual.find_children("*", "GeometryInstance3D"):
		var geo := no as GeometryInstance3D
		if geo.material_override is ShaderMaterial:
			var copia: ShaderMaterial = geo.material_override.duplicate()
			geo.material_override = copia
			_materiais.append(copia)
			if copia.next_pass is ShaderMaterial:
				copia.next_pass = copia.next_pass.duplicate()
				_materiais.append(copia.next_pass)
