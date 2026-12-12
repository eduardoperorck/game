class_name Protagonista
extends CharacterBody3D
## O protagonista. Anda num plano (X e Y), como num jogo 2D, num mundo 3D.
##
## Os números ficam no Inspetor, agrupados. Ajuste jogando: a sensação do
## controle é o que mais pesa num jogo de plataforma.

signal pulou
signal pousou
signal dash_comecou
signal atacou
## Um golpe acertou alguém (o alvo é quem levou).
signal acertou(alvo: Node3D)
signal vida_mudou(vida: int)
signal morreu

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

@export_group("Combate")
@export var vida_maxima := 5
@export var dano_do_golpe := 1
## Quanto o golpe alcança à frente, em metros.
@export var alcance_golpe := 1.7
## Tempo até o golpe começar a valer (o braço indo).
@export var inicio_golpe := 0.05
## Até quando o golpe vale, desde o aperto.
@export var fim_golpe := 0.14
## Tempo até poder golpear de novo.
@export var recarga_golpe := 0.32
## Acertar recua um pouco o protagonista (no ar, dá um pulinho).
@export var recuo_ao_acertar := 3.0
## Quadros de pausa no impacto: o golpe "pesa".
@export var quadros_de_pausa := 3
## Ao levar dano: empurrão para trás e para cima.
@export var empurrao := Vector2(8.0, 6.0)
## Tempo sem controle depois do empurrão.
@export var tempo_empurrado := 0.2
## Tempo piscando, sem levar outro dano.
@export var invulneravel_dano := 1.0

## 1 olhando para a direita, -1 para a esquerda.
var olhando := 1.0
var invulneravel := false
var em_dash := false
## 0 lápis, 0,5 tinta, 1 cor.
var traco := 0.0
var vida := 5
var atacando := false

var _timer_golpe := 0.0
var _timer_recarga_golpe := 0.0
var _atingidos: Array[Node3D] = []
var _timer_empurrado := 0.0
var _timer_dano := 0.0
var _quadros_pausa := 0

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
@onready var _golpe: MeshInstance3D = $Visual/Pose/Golpe


func _ready() -> void:
	add_to_group(&"protagonista")
	vida = vida_maxima
	_golpe.visible = false
	_golpe.mesh = _desenhar_meia_lua()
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
	_timer_recarga_golpe -= delta
	if Input.is_action_just_pressed(&"pular"):
		_timer_buffer = tempo_buffer

	if em_dash:
		_continuar_dash(delta)
	elif _timer_empurrado > 0.0:
		_timer_empurrado -= delta
		_cair(delta, no_chao)
	else:
		_andar(delta, no_chao)
		_cair(delta, no_chao)
		_tentar_pular()
		if Input.is_action_just_pressed(&"dash"):
			_tentar_dash(no_chao)
		elif Input.is_action_just_pressed(&"atacar"):
			_tentar_golpear()

	if atacando:
		_continuar_golpe(delta)
	_atualizar_invulnerabilidade(delta)
	velocity.z = 0.0
	move_and_slide()


func _process(delta: float) -> void:
	# O visual volta ao tamanho normal depois de esticar ou amassar.
	_visual.scale = _visual.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
	# Piscando enquanto não pode levar dano.
	_visual.visible = _timer_dano <= 0.0 or fmod(_timer_dano, 0.12) > 0.05
	if _quadros_pausa > 0:
		_quadros_pausa -= 1
		if _quadros_pausa == 0:
			Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------- Movimento ----------

func _andar(delta: float, no_chao: bool) -> void:
	var direcao := Input.get_axis(&"mover_esquerda", &"mover_direita")
	# Durante o golpe a direção fica presa: o golpe sai para onde começou.
	if direcao != 0.0 and not atacando:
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
	_parar_golpe()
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
	_timer_dano -= delta
	if not em_dash:
		_timer_invulneravel -= delta
	invulneravel = em_dash or _timer_invulneravel > 0.0 or _timer_dano > 0.0


# ---------- Combate ----------

func _tentar_golpear() -> void:
	if _timer_recarga_golpe > 0.0:
		return
	atacando = true
	_timer_golpe = 0.0
	_timer_recarga_golpe = recarga_golpe
	_atingidos.clear()
	atacou.emit()


func _continuar_golpe(delta: float) -> void:
	_timer_golpe += delta
	var valendo := _timer_golpe >= inicio_golpe and _timer_golpe <= fim_golpe
	_golpe.visible = valendo
	if valendo:
		_procurar_alvos()
	if _timer_golpe > fim_golpe:
		_parar_golpe()


func _parar_golpe() -> void:
	atacando = false
	_golpe.visible = false


## Quem está na frente, ao alcance, e ainda não levou este golpe.
func _procurar_alvos() -> void:
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _atingidos:
			continue
		if not no_alcance(alvo.global_position, alcance_golpe):
			continue
		_atingidos.append(alvo)
		alvo.call(&"receber_golpe", dano_do_golpe, global_position.x)
		velocity.x = -olhando * recuo_ao_acertar
		_pausar_no_impacto()
		acertou.emit(alvo)


## Um ponto (os pés de alguém) está à frente, ao alcance, mais ou menos na altura do corpo?
func no_alcance(ponto: Vector3, alcance: float) -> bool:
	var frente := (ponto.x - global_position.x) * olhando
	var altura := ponto.y - global_position.y
	return frente > -0.3 and frente < alcance and altura > -1.4 and altura < 1.4


## O risco do golpe: uma meia-lua clara à frente, grossa no meio e fina nas pontas.
func _desenhar_meia_lua() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var centro := Vector3(0.1, 1.0, 0.0)
	var raio := 1.35
	var passos := 16
	var anterior: Array[Vector3] = []
	for i in passos + 1:
		var t := float(i) / passos
		var angulo := lerpf(deg_to_rad(-65.0), deg_to_rad(75.0), t)
		var grossura := 0.32 * sin(t * PI) + 0.02
		var dir := Vector3(cos(angulo), sin(angulo), 0.0)
		var fora := centro + dir * raio
		var dentro := centro + dir * (raio - grossura)
		if not anterior.is_empty():
			for v: Vector3 in [anterior[0], anterior[1], fora, anterior[1], dentro, fora]:
				st.add_vertex(v)
		anterior = [fora, dentro]
	return st.commit()


func _pausar_no_impacto() -> void:
	if quadros_de_pausa <= 0:
		return
	Engine.time_scale = 0.05
	_quadros_pausa = quadros_de_pausa


## Leva dano vindo de um ponto. Devolve false se não pegou (dash, piscando, já caído).
func tomar_dano(quanto: int, origem_x: float) -> bool:
	if invulneravel or vida <= 0:
		return false
	vida = maxi(vida - quanto, 0)
	vida_mudou.emit(vida)
	_parar_golpe()
	em_dash = false
	var lado := signf(global_position.x - origem_x)
	if lado == 0.0:
		lado = -olhando
	velocity = Vector3(lado * empurrao.x, empurrao.y, 0.0)
	_timer_empurrado = tempo_empurrado
	_timer_dano = invulneravel_dano
	invulneravel = true
	_esticar(Vector3(0.8, 1.15, 0.8))
	if vida == 0:
		morreu.emit()
	return true


## Vida cheia e nada piscando (ao voltar do checkpoint).
func restaurar_vida() -> void:
	vida = vida_maxima
	_timer_dano = 0.0
	_timer_empurrado = 0.0
	invulneravel = false
	vida_mudou.emit(vida)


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
	_timer_empurrado = 0.0
	_parar_golpe()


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
		# O risco do golpe não muda com o traço: é sempre claro, para ler no escuro.
		if geo == _golpe:
			continue
		if geo.material_override is ShaderMaterial:
			var copia: ShaderMaterial = geo.material_override.duplicate()
			geo.material_override = copia
			_materiais.append(copia)
			if copia.next_pass is ShaderMaterial:
				copia.next_pass = copia.next_pass.duplicate()
				_materiais.append(copia.next_pass)
