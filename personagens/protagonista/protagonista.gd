class_name Protagonista
extends CharacterBody3D
## O protagonista. O controle é de jogo 2D (esquerda, direita, pulo), num mundo 3D.
##
## Sem trilho na sala, ele anda no eixo X. Com um Trilho, "direita" é andar para a
## frente no caminho, que faz curvas em profundidade, e ele pode trocar de faixa.
## Em todo o código, velocity.x é a velocidade ao longo do caminho.
##
## Os números ficam no Inspetor, agrupados. Ajuste jogando.

const RASTRO_DASH := preload("res://visual/efeitos/rastro_dash.png")
const RISCO := preload("res://visual/efeitos/risco_golpe.png")
const IMPACTOS := [
	preload("res://visual/efeitos/impacto_1.png"),
	preload("res://visual/efeitos/impacto_2.png"),
	preload("res://visual/efeitos/impacto_3.png"),
]
## Gira o modelo da arma (que aponta para +X) para a mão: no osso mao_d, +Y
## segue os dedos. A arma continua a linha do braço: pende parada, estica no golpe.
const GIRO_NA_MAO := Basis(Vector3.BACK, PI / 2)

signal pulou
signal pousou
signal dash_comecou
signal atacou
## Um golpe acertou alguém (o alvo é quem levou).
signal acertou(alvo: Node3D)
## Um golpe com nome acertou (para o HUD e os hábitos).
signal golpe_acertou(nome: String, tipo: StringName)
signal vida_mudou(vida: int)
signal morreu
signal arma_mudou(arma: Arma)
signal reliquias_mudaram(reliquias: Array[Reliquia])
## No combo, esperou o bastante: o próximo golpe sai como final pausado.
signal final_pronto
signal faixa_mudou(faixa: int)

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

@export_group("Parede")
## Velocidade máxima de queda encostado na parede.
@export var deslize_parede := 2.5
## Empurrão para longe da parede no pulo de parede (em relação à velocidade).
@export var impulso_parede := 1.1
## Tempo em que o pulo de parede manda no movimento.
@export var tempo_salto_parede := 0.16

@export_group("Dash")
@export var velocidade_dash := 20.0
@export var duracao_dash := 0.16
@export var recarga_dash := 0.45
## Durante o dash (e um pouco depois) nada machuca: serve de esquiva.
@export var invulneravel_depois := 0.05

@export_group("Deslizar")
## Baixo + dash no chão: passa por baixo de coisas, com o corpo pela metade.
@export var velocidade_deslize := 11.0
@export var duracao_deslize := 0.5

@export_group("Combate")
@export var vida_maxima := 5
## Valores sem arma (de mãos vazias). Uma arma troca estes números.
@export var dano_do_golpe := 1
@export var alcance_golpe := 1.7
@export var inicio_golpe := 0.05
@export var fim_golpe := 0.14
@export var recarga_golpe := 0.32
## Tempo, depois de um golpe, para emendar o próximo do combo.
@export var janela_combo := 0.7
## Esperar pelo menos isto antes do terceiro golpe troca o final (o ritmo).
@export var pausa_do_final := 0.25
## Força com que o golpe para cima joga o inimigo no ar.
@export var forca_lancamento := 9.0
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
## Mostrar o quadro de HQ no golpe final com pausa.
@export var quadro_no_final := true

@export_group("Equipamento")
@export var arma: Arma
@export var espacos_reliquia := 3

## 1 olhando para a frente no caminho, -1 para trás.
var olhando := 1.0
var invulneravel := false
var em_dash := false
var deslizando := false
var na_parede := false
## 0 lápis, 0,5 tinta, 1 cor.
var traco := 0.0
var vida := 5
var atacando := false
## O golpe em curso: golpe_1, golpe_2, final_rapido, final_pausado, cima, baixo.
var tipo_golpe: StringName = &""
var reliquias: Array[Reliquia] = []
## O trilho da sala, se houver. Sem trilho, o caminho é o eixo X.
var trilho: Trilho
## Distância percorrida no trilho.
var s := 0.0
## -1 fundo, 0 meio, 1 frente.
var faixa := 0

var _timer_golpe := 0.0
var _timer_recarga_golpe := 0.0
var _passo_combo := 0
var _timer_combo := 0.0
## J apertado no meio de um golpe: sai assim que o golpe acabar.
var _timer_golpe_guardado := 0.0
var _avisou_final := false
var _disparou := false
## W ou S apertado no chão: vira troca de faixa se nada mais vier junto.
var _faixa_pendente := 0
var _timer_faixa := 0.0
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
var _timer_deslize := 0.0
var _timer_salto_parede := 0.0
var _timer_coiote_parede := 0.0
var _lado_parede := 0.0
var _timer_descer := 0.0
var _segurando_pulo := false
var _dash_no_ar := 1
var _estava_no_chao := false
var _faixa_visual := 0.0
var _materiais: Array[ShaderMaterial] = []
var _tween_traco: Tween
var _excecoes: Dictionary = {}
var _base := {}
var _anim: AnimationPlayer
var _anim_travada := 0.0
var _arma_visual: Node3D

@onready var _visual: Node3D = $Visual
@onready var _pose: Node3D = $Visual/Pose
@onready var _golpe: MeshInstance3D = $Visual/Pose/Golpe
@onready var _forma: CollisionShape3D = $Forma


func _ready() -> void:
	add_to_group(&"protagonista")
	_base = {
		"vida_maxima": vida_maxima, "recarga_dash": recarga_dash,
		"janela_combo": janela_combo, "forca_lancamento": forca_lancamento,
		"invulneravel_depois": invulneravel_depois,
	}
	_forma.shape = _forma.shape.duplicate()
	vida = vida_maxima
	_golpe.visible = false
	_golpe.mesh = _malha_do_risco()
	_golpe.material_override = null
	_calcular_pulo()
	_preparar_modelo()
	_preparar_materiais()
	definir_traco(0.0, false)
	Roteiro.traco_mudou.connect(definir_traco)
	trilho = get_tree().get_first_node_in_group(&"trilho") as Trilho
	axis_lock_linear_z = trilho == null
	if arma:
		equipar_arma(arma)


## Gravidade e força do pulo saem da altura e do tempo até o topo.
func _calcular_pulo() -> void:
	_gravidade = 2.0 * altura_pulo / (tempo_ate_o_topo * tempo_ate_o_topo)
	_velocidade_pulo = _gravidade * tempo_ate_o_topo


func _physics_process(delta: float) -> void:
	var no_chao := is_on_floor()
	if no_chao:
		_timer_coiote = tempo_coiote
		_dash_no_ar = _dashes_no_ar()
		if not _estava_no_chao:
			_ao_pousar()
	else:
		_timer_coiote -= delta
	_estava_no_chao = no_chao

	_timer_buffer -= delta
	_timer_recarga -= delta
	_timer_recarga_golpe -= delta
	_timer_salto_parede -= delta
	_timer_coiote_parede -= delta
	_timer_descer -= delta
	_timer_combo -= delta
	_timer_golpe_guardado -= delta
	_avisar_final()
	if Input.is_action_just_pressed(&"pular"):
		_timer_buffer = tempo_buffer

	if em_dash:
		_continuar_dash(delta)
	elif deslizando:
		_continuar_deslize(delta)
	elif _timer_empurrado > 0.0:
		_timer_empurrado -= delta
		_cair(delta, no_chao)
	else:
		_andar(delta, no_chao)
		_cair(delta, no_chao)
		_na_parede(no_chao)
		_tentar_pular(no_chao)
		_trocar_de_faixa(no_chao)
		if Input.is_action_just_pressed(&"dash"):
			if no_chao and Input.is_action_pressed(&"baixo"):
				_tentar_deslizar()
			else:
				_tentar_dash(no_chao)
		elif Input.is_action_just_pressed(&"atacar") and not atacando:
			_tentar_golpear(no_chao)
		elif Input.is_action_just_pressed(&"atacar"):
			_timer_golpe_guardado = 0.3
		elif _timer_golpe_guardado > 0.0 and not atacando:
			_timer_golpe_guardado = 0.0
			_tentar_golpear(no_chao)

	if atacando:
		_continuar_golpe(delta)
	_atualizar_invulnerabilidade(delta)
	_atualizar_plataformas_finas()
	_mover(delta)


func _process(delta: float) -> void:
	# O visual volta ao tamanho normal depois de esticar ou amassar.
	_visual.scale = _visual.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
	# Piscando enquanto não pode levar dano.
	_visual.visible = _timer_dano <= 0.0 or fmod(_timer_dano, 0.12) > 0.05
	if _quadros_pausa > 0:
		_quadros_pausa -= 1
		if _quadros_pausa == 0:
			Engine.time_scale = 1.0
	_atualizar_animacao(delta)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------- O caminho (eixo X ou trilho) ----------

## Move de verdade. velocity.x é a velocidade ao longo do caminho.
func _mover(delta: float) -> void:
	if trilho == null:
		velocity.z = 0.0
		move_and_slide()
		return
	_faixa_visual = move_toward(_faixa_visual, float(faixa), 6.0 * delta)
	var t := trilho.tangente(s)
	var n := trilho.normal(s)
	var ao_longo := velocity.x
	var alvo := trilho.ponto(s, _faixa_visual)
	var lateral := (alvo - global_position).dot(n)
	var plano := t * ao_longo + n * (lateral / maxf(delta, 0.001))
	velocity = Vector3(plano.x, velocity.y, plano.z)
	move_and_slide()
	var depois := Vector3(velocity.x, 0.0, velocity.z)
	velocity = Vector3(depois.dot(t), velocity.y, 0.0)
	s = trilho.offset_de(global_position)
	_visual.rotation.y = atan2(-t.z, t.x)


## Para onde é "frente" agora, no chão.
func direcao_do_caminho() -> Vector3:
	return trilho.tangente(s) if trilho else Vector3.RIGHT


## Onde está um ponto em relação ao protagonista: x à frente (no sentido
## em que ele olha), y acima, z para o lado (fora da faixa).
func relativo(ponto: Vector3) -> Vector3:
	var d := ponto - global_position
	var t := direcao_do_caminho()
	var lado := t.cross(Vector3.UP)
	return Vector3(d.dot(t) * olhando, d.y, d.dot(lado))


# ---------- Movimento ----------

func _andar(delta: float, no_chao: bool) -> void:
	var direcao := Input.get_axis(&"mover_esquerda", &"mover_direita")
	# Logo depois do pulo de parede, quem manda é o impulso.
	if _timer_salto_parede > 0.0:
		return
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
	var limite := deslize_parede if na_parede else queda_maxima
	velocity.y = maxf(velocity.y - g * delta, -limite)


## Encostado numa parede no ar, empurrando contra ela: escorrega devagar.
func _na_parede(no_chao: bool) -> void:
	var lado := _lado_da_parede()
	var empurrando := Input.get_axis(&"mover_esquerda", &"mover_direita")
	na_parede = not no_chao and lado != 0.0 and signf(empurrando) == lado and velocity.y <= 0.0
	if na_parede:
		_lado_parede = lado
		_timer_coiote_parede = tempo_coiote
		_dash_no_ar = _dashes_no_ar()


## 1 se há parede à frente no caminho, -1 atrás, 0 nenhuma.
func _lado_da_parede() -> float:
	if not is_on_wall():
		return 0.0
	var ao_longo := get_wall_normal().dot(direcao_do_caminho())
	if absf(ao_longo) < 0.5:
		return 0.0
	return -signf(ao_longo)


func _tentar_pular(no_chao: bool) -> void:
	if _timer_buffer <= 0.0:
		return
	# Baixo + pulo numa plataforma fina: desce por ela.
	if no_chao and Input.is_action_pressed(&"baixo") and _em_plataforma_fina():
		_timer_buffer = 0.0
		_timer_descer = 0.25
		return
	if _timer_coiote > 0.0:
		_timer_buffer = 0.0
		_timer_coiote = 0.0
		_segurando_pulo = true
		velocity.y = _velocidade_pulo
		_esticar(Vector3(0.8, 1.2, 0.8))
		pulou.emit()
	elif _timer_coiote_parede > 0.0:
		_timer_buffer = 0.0
		_timer_coiote_parede = 0.0
		na_parede = false
		_segurando_pulo = true
		velocity.y = _velocidade_pulo * 0.95
		velocity.x = -_lado_parede * velocidade * impulso_parede
		_virar(-_lado_parede)
		_timer_salto_parede = tempo_salto_parede
		_esticar(Vector3(0.8, 1.2, 0.8))
		pulou.emit()


func _tentar_dash(no_chao: bool) -> void:
	if _timer_recarga > 0.0 or (not no_chao and _dash_no_ar <= 0):
		return
	# O dash corta o golpe no meio: é assim que se cancela.
	_parar_golpe()
	if not no_chao:
		_dash_no_ar -= 1
	em_dash = true
	invulneravel = true
	_timer_dash = duracao_dash
	_timer_recarga = recarga_dash
	_segurando_pulo = false
	velocity = Vector3(olhando * velocidade_dash, 0.0, 0.0)
	_esticar(Vector3(1.3, 0.75, 1.0))
	# A pose do dash fica um pouco depois do fim, para dar para ver.
	_tocar(&"dash", duracao_dash + 0.12)
	_rastro_dash()
	dash_comecou.emit()


func _continuar_dash(delta: float) -> void:
	_timer_dash -= delta
	velocity = Vector3(olhando * velocidade_dash, 0.0, 0.0)
	if _timer_dash <= 0.0:
		em_dash = false
		_timer_invulneravel = invulneravel_depois
		velocity.x = olhando * velocidade


func _tentar_deslizar() -> void:
	if _timer_recarga > 0.0:
		return
	_parar_golpe()
	deslizando = true
	_timer_deslize = duracao_deslize
	_timer_recarga = recarga_dash
	_mudar_altura(0.9)
	velocity.x = olhando * velocidade_deslize
	_tocar(&"deslizar", duracao_deslize)


func _continuar_deslize(delta: float) -> void:
	_timer_deslize -= delta
	velocity.x = move_toward(velocity.x, olhando * velocidade * 0.6, 8.0 * delta)
	velocity.y -= _gravidade * delta
	# Só levanta se couber: debaixo de algo, continua deslizando.
	if _timer_deslize <= 0.0 and not _teto_baixo():
		deslizando = false
		_mudar_altura(1.8)
		_anim_travada = 0.0


## Tem algo logo acima da cabeça de quem está deslizando?
func _teto_baixo() -> bool:
	var de := global_position + Vector3.UP * 0.5
	var consulta := PhysicsRayQueryParameters3D.create(de, de + Vector3.UP * 1.4, 1)
	consulta.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _mudar_altura(altura: float) -> void:
	var capsula := _forma.shape as CapsuleShape3D
	capsula.radius = minf(0.35, altura * 0.5)
	capsula.height = altura
	_forma.position.y = altura * 0.5


func _atualizar_invulnerabilidade(delta: float) -> void:
	_timer_dano -= delta
	if not em_dash:
		_timer_invulneravel -= delta
	invulneravel = em_dash or _timer_invulneravel > 0.0 or _timer_dano > 0.0


## Cima e baixo trocam de faixa, mas só nas marcas de troca no chão.
## W ou S no chão troca de faixa em qualquer lugar. A troca espera um instante:
## se vier junto o golpe (W + J), o pulo, o dash ou o deslize, não troca.
func _trocar_de_faixa(no_chao: bool) -> void:
	if trilho == null:
		return
	if no_chao and not atacando:
		if Input.is_action_just_pressed(&"cima"):
			_faixa_pendente = -1
			_timer_faixa = 0.1
		elif Input.is_action_just_pressed(&"baixo"):
			_faixa_pendente = 1
			_timer_faixa = 0.1
	if _faixa_pendente == 0:
		return
	if not no_chao or atacando or Input.is_action_just_pressed(&"atacar") \
			or Input.is_action_just_pressed(&"dash") or Input.is_action_just_pressed(&"pular"):
		_faixa_pendente = 0
		return
	_timer_faixa -= get_physics_process_delta_time()
	if _timer_faixa > 0.0:
		return
	var nova := clampi(faixa + _faixa_pendente, -1, 1)
	_faixa_pendente = 0
	if nova != faixa and pode_trocar_de_faixa(nova):
		faixa = nova
		_esticar(Vector3(0.9, 1.1, 0.9))
		faixa_mudou.emit(faixa)


## A faixa nova está livre? (Uma parede ou caixa no caminho impede.)
func pode_trocar_de_faixa(nova: int) -> bool:
	if trilho == null or nova < -1 or nova > 1:
		return false
	var destino := trilho.ponto(s, nova)
	var passo := Vector3(destino.x - global_position.x, 0.05, destino.z - global_position.z)
	return not test_move(global_transform, passo)


## Plataformas finas: atravessa subindo, e pisa nelas só caindo de cima.
func _atualizar_plataformas_finas() -> void:
	for no in get_tree().get_nodes_in_group(&"plataforma_fina"):
		var plataforma := no as CollisionObject3D
		if plataforma == null:
			continue
		var topo: float = plataforma.get_meta(&"topo", plataforma.global_position.y)
		var atravessa := velocity.y > 0.05 or global_position.y < topo - 0.15 or _timer_descer > 0.0
		if _excecoes.get(plataforma, false) == atravessa:
			continue
		_excecoes[plataforma] = atravessa
		if atravessa:
			add_collision_exception_with(plataforma)
		else:
			remove_collision_exception_with(plataforma)


func _em_plataforma_fina() -> bool:
	for i in get_slide_collision_count():
		var colisao := get_slide_collision(i)
		var corpo := colisao.get_collider() as Node
		if corpo and corpo.is_in_group(&"plataforma_fina") and colisao.get_normal().y > 0.7:
			return true
	return false


# ---------- Combate ----------

func _tentar_golpear(no_chao: bool) -> void:
	if _timer_recarga_golpe > 0.0:
		return
	if Input.is_action_pressed(&"cima"):
		_comecar_golpe(&"cima")
	elif Input.is_action_pressed(&"baixo") and not no_chao:
		_comecar_golpe(&"baixo")
	elif _passo_combo == 1 and _timer_combo > 0.0:
		_comecar_golpe(&"golpe_2")
	elif _passo_combo == 2 and _timer_combo > 0.0:
		var esperou := janela_combo - _timer_combo
		_comecar_golpe(&"final_pausado" if esperou >= pausa_do_final else &"final_rapido")
	else:
		_comecar_golpe(&"golpe_1")


func _comecar_golpe(tipo: StringName) -> void:
	tipo_golpe = tipo
	atacando = true
	_avisou_final = false
	_disparou = false
	_timer_golpe = 0.0
	_timer_combo = 0.0
	_atingidos.clear()
	match tipo:
		&"golpe_1": _passo_combo = 1
		&"golpe_2": _passo_combo = 2
		_: _passo_combo = 0
	match tipo:
		&"cima":
			_golpe.rotation.z = deg_to_rad(80.0)
			_golpe.position = Vector3(0.9, 0.2, 0.35)
		&"baixo":
			_golpe.rotation.z = deg_to_rad(-80.0)
			_golpe.position = Vector3(-0.9, 1.2, 0.35)
		_:
			_golpe.rotation.z = 0.0
			_golpe.position = Vector3(0.0, 0.0, 0.35)
	var largura := _alcance() / 1.7
	_golpe.scale = Vector3(largura, 1.25 if _e_final() else 1.0, 1.0)
	_tocar(&"atacar", 0.3)
	atacou.emit()


func _continuar_golpe(delta: float) -> void:
	_timer_golpe += delta
	var valendo := _timer_golpe >= _inicio() and _timer_golpe <= _fim()
	if arma and arma.projetil:
		if valendo and not _disparou:
			_disparou = true
			_disparar()
	else:
		_golpe.visible = valendo
		if valendo:
			_procurar_alvos()
	if _timer_golpe > _fim():
		_acabar_golpe()


## O golpe terminou sozinho: abre a janela do próximo golpe do combo.
func _acabar_golpe() -> void:
	var era := tipo_golpe
	_parar_golpe()
	if era == &"golpe_1" or era == &"golpe_2":
		_timer_combo = janela_combo
	else:
		_passo_combo = 0
		_timer_recarga_golpe = _recarga() if _e_final_tipo(era) else 0.12


## O passo do combo agora: 0 nada, 1 depois do golpe 1, 2 depois do golpe 2.
func passo_do_combo() -> int:
	if atacando:
		match tipo_golpe:
			&"golpe_1": return 1
			&"golpe_2": return 2
		return 3 if _e_final() else 0
	return _passo_combo if _timer_combo > 0.0 else 0


## Já esperou o bastante: o próximo J sai como final pausado.
func final_pausado_pronto() -> bool:
	return _passo_combo == 2 and _timer_combo > 0.0 and janela_combo - _timer_combo >= pausa_do_final


func _avisar_final() -> void:
	if _avisou_final or not final_pausado_pronto():
		return
	_avisou_final = true
	_esticar(Vector3(1.15, 0.9, 1.15))
	final_pronto.emit()


## O rastro de grafite do dash (arte do GPT, A2): 4 quadros, do denso ao que some.
## Fica parado onde o dash começou, e o corpo sai da ponta densa dele.
func _rastro_dash() -> void:
	var rastro := Sprite3D.new()
	rastro.texture = RASTRO_DASH
	rastro.vframes = 4
	rastro.pixel_size = 0.0055
	rastro.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rastro.shaded = false
	rastro.flip_h = olhando < 0.0
	rastro.modulate = Color(0.85, 0.84, 0.8, 0.9)
	get_parent().add_child(rastro)
	var distancia := velocidade_dash * duracao_dash
	var frente := direcao_do_caminho() * olhando
	# A ponta densa fica a 0,33 da largura à direita do centro.
	rastro.global_position = global_position + Vector3.UP * 1.0 + frente * (distancia - 720.0 * 0.0055 * 0.33)
	var tempo := rastro.create_tween()
	tempo.tween_interval(duracao_dash)
	for quadro in [1, 2, 3]:
		tempo.tween_callback(func() -> void: rastro.frame = quadro)
		tempo.tween_interval(0.08)
	tempo.tween_property(rastro, "modulate:a", 0.0, 0.1)
	tempo.tween_callback(rastro.queue_free)


## Arma de longe: o golpe solta um projétil em vez de bater na frente.
func _disparar() -> void:
	var tiro := Projetil.new()
	tiro.dono = self
	tiro.tipo = tipo_golpe
	tiro.direcao = olhando
	tiro.alcance = _alcance()
	tiro.velocidade = arma.velocidade_projetil
	tiro.cor = arma.cor
	get_parent().add_child(tiro)
	tiro.comecar(global_position + Vector3.UP * 1.2)
	velocity.x -= olhando * 1.5


## Um projétil acertou: conta como o golpe que o soltou.
func acertar_de_longe(alvo: Node3D, tipo: StringName) -> void:
	var antes := tipo_golpe
	tipo_golpe = tipo
	_acertar(alvo)
	tipo_golpe = antes


func _parar_golpe() -> void:
	atacando = false
	_golpe.visible = false


func _e_final() -> bool:
	return _e_final_tipo(tipo_golpe)


func _e_final_tipo(tipo: StringName) -> bool:
	return tipo == &"final_rapido" or tipo == &"final_pausado"


## Quem está ao alcance deste golpe, e ainda não levou.
func _procurar_alvos() -> void:
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _atingidos or not alvo.is_inside_tree():
			continue
		if not _golpe_pega(alvo.global_position):
			continue
		_atingidos.append(alvo)
		_acertar(alvo)


func _golpe_pega(ponto: Vector3) -> bool:
	var r := relativo(ponto)
	if absf(r.z) > 1.0:
		return false
	var alcance := _alcance()
	match tipo_golpe:
		&"cima":
			# Gancho: pega quem está no chão à frente e quem está no ar.
			return r.x > -0.3 and r.x < alcance and r.y > -1.0 and r.y < 3.0
		&"baixo":
			return absf(r.x) < 1.4 and r.y > -3.0 and r.y < 0.8
	return r.x > -0.3 and r.x < alcance and r.y > -1.4 and r.y < 1.4


## Um ponto (os pés de alguém) está à frente, ao alcance, mais ou menos na altura do corpo?
func no_alcance(ponto: Vector3, alcance: float) -> bool:
	var r := relativo(ponto)
	return r.x > -0.3 and r.x < alcance and r.y > -1.4 and r.y < 1.4 and absf(r.z) <= 1.0


func _acertar(alvo: Node3D) -> void:
	var nome := nome_do_golpe(tipo_golpe)
	var dano := dano_do_golpe_atual()
	# O carimbo: um golpe marca "pendente", o seguinte cobra +1 e limpa a marca.
	if _cobrar_pendente(alvo):
		dano += 1
	elif arma and arma.marca_pendente:
		_marcar_pendente(alvo)
	var origem := global_position.x
	if arma and arma.atraso > 0.0:
		_golpe_atrasado(alvo, dano, origem)
	else:
		_entregar(alvo, dano, origem, tipo_golpe)
	var de_longe := arma != null and arma.projetil
	if tipo_golpe == &"baixo" and not de_longe:
		# Pogo: quica no que acertou embaixo e ganha o dash do ar de volta.
		velocity.y = _velocidade_pulo * 0.85
		_dash_no_ar = _dashes_no_ar()
	elif tipo_golpe != &"cima" and not de_longe:
		velocity.x = -olhando * recuo_ao_acertar
	_pausar_no_impacto()
	_estrela_de_impacto(alvo)
	Habitos.registrar(nome)
	acertou.emit(alvo)
	golpe_acertou.emit(nome, tipo_golpe)
	if tipo_golpe == &"final_pausado" and quadro_no_final:
		var nivel := Habitos.nome_do_nivel(nome)
		# Sinergia da Honra: cumprir o final com pausa cura um ponto de vida.
		if "A Honra" in sinergias() and vida < vida_maxima:
			vida += 1
			vida_mudou.emit(vida)
		var desenho: Texture2D = QuadroHQ.POW
		if arma:
			desenho = arma.onomatopeia_imagem
		QuadroHQ.mostrar(get_tree(), arma.onomatopeia if arma else "POW!", "%s · %s" % [nome, nivel], desenho)


func _entregar(alvo: Node3D, dano: int, origem_x: float, tipo: StringName) -> void:
	if not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return
	alvo.call(&"receber_golpe", dano, origem_x)
	if tipo == &"cima" and alvo.has_method(&"lancar"):
		alvo.call(&"lancar", forca_lancamento)
	elif arma and alvo is CharacterBody3D and tipo != &"baixo":
		var corpo := alvo as CharacterBody3D
		var lado := signf(alvo.global_position.x - origem_x)
		corpo.velocity.x = (lado if lado != 0.0 else olhando) * arma.empurrao


## Uma estrela de HQ (pedido A6) no ponto do acerto: aparece grande e some.
func _estrela_de_impacto(alvo: Node3D) -> void:
	var estrela := Sprite3D.new()
	estrela.texture = IMPACTOS[randi() % IMPACTOS.size()]
	estrela.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	estrela.shaded = false
	estrela.no_depth_test = true
	estrela.pixel_size = 0.006
	estrela.rotation.z = randf_range(-0.5, 0.5)
	get_parent().add_child(estrela)
	var no_corpo := alvo.global_position + Vector3.UP * (0.0 if alvo is Pogavel else 1.0)
	estrela.global_position = no_corpo.lerp(global_position + Vector3.UP * 1.0, 0.25)
	estrela.scale = Vector3.ONE * 0.5
	var t := estrela.create_tween()
	t.tween_property(estrela, "scale", Vector3.ONE * 1.1, 0.06)
	t.tween_property(estrela, "modulate:a", 0.0, 0.16)
	t.tween_callback(estrela.queue_free)


## O relógio parado: o golpe encosta agora e o dano chega depois.
func _golpe_atrasado(alvo: Node3D, dano: int, origem_x: float) -> void:
	var marca := Label3D.new()
	marca.text = "tic"
	marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marca.modulate = Color(0.88, 0.69, 0.29)
	marca.outline_modulate = Color(0.05, 0.05, 0.07)
	marca.font_size = 48
	marca.position = Vector3(0, 2.4, 0)
	alvo.add_child(marca)
	var tipo := tipo_golpe
	get_tree().create_timer(arma.atraso, false, true).timeout.connect(func() -> void:
		if is_instance_valid(marca):
			marca.queue_free()
		_entregar(alvo, dano, origem_x, tipo))


func _marcar_pendente(alvo: Node3D) -> void:
	if alvo.has_node(^"Pendente"):
		return
	var selo := Label3D.new()
	selo.name = "Pendente"
	selo.text = "PENDENTE"
	selo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	selo.modulate = Color(0.56, 0.48, 0.72)
	selo.outline_modulate = Color(0.05, 0.05, 0.07)
	selo.font_size = 40
	selo.position = Vector3(0, 2.6, 0)
	alvo.add_child(selo)


func _cobrar_pendente(alvo: Node3D) -> bool:
	var selo := alvo.get_node_or_null(^"Pendente")
	if selo == null:
		return false
	alvo.remove_child(selo)
	selo.queue_free()
	return true


## O dano do golpe em curso, sem contar marcas no alvo.
func dano_do_golpe_atual() -> int:
	var dano := arma.dano if arma else dano_do_golpe
	dano += Habitos.dano_extra(nome_do_golpe(tipo_golpe))
	if tipo_golpe == &"final_pausado":
		dano += 1
	if _e_final():
		for r in reliquias:
			dano += r.dano_final_extra
	return dano


func nome_do_golpe(tipo: StringName) -> String:
	if arma:
		return arma.nome_do_golpe(tipo)
	match tipo:
		&"golpe_1": return "Empurrão"
		&"golpe_2": return "Tapa"
		&"final_rapido": return "Sacudida"
		&"final_pausado": return "Soco seco"
		&"cima": return "Gancho"
		&"baixo": return "Pisão"
	return "Golpe"


func _alcance() -> float:
	var base := arma.alcance if arma else alcance_golpe
	# O final avança um passo: o recuo dos golpes anteriores não quebra o combo.
	return base + (0.8 if _e_final() else 0.0)


func _inicio() -> float:
	return arma.inicio if arma else inicio_golpe


func _fim() -> float:
	return arma.fim if arma else fim_golpe


func _recarga() -> float:
	return arma.recarga if arma else recarga_golpe


## O risco do golpe: uma meia-lua clara à frente, grossa no meio e fina nas pontas.
## O risco do golpe (pedido A6): o arco de pincel do GPT num quadro, virado
## para a frente, no lugar da meia-lua. O desenho é um ∩; girado, vira um ")".
func _malha_do_risco() -> ArrayMesh:
	# Ocupa o mesmo lugar da meia-lua antiga: da altura do quadril até acima da cabeça.
	var x0 := 0.1
	var x1 := 1.5
	var y0 := -0.4
	var y1 := 2.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	# Desenho girado 90° no sentido do relógio: o alto da imagem vai para a frente.
	var cantos := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for c: Vector2 in cantos:
		st.set_uv(Vector2(1.0 - c.y, 1.0 - c.x))
		st.add_vertex(Vector3(lerpf(x0, x1, c.x), lerpf(y0, y1, c.y), 0.0))
	var malha := st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_texture = RISCO
	material.albedo_color = Color(0.92, 0.9, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, material)
	return malha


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
	_passo_combo = 0
	em_dash = false
	if deslizando:
		deslizando = false
		_mudar_altura(1.8)
	var lado := signf(global_position.x - origem_x)
	if lado == 0.0:
		lado = -olhando
	velocity = Vector3(lado * empurrao.x, empurrao.y, 0.0)
	_timer_empurrado = tempo_empurrado
	_timer_dano = invulneravel_dano
	invulneravel = true
	_esticar(Vector3(0.8, 1.15, 0.8))
	_tocar(&"dano", 0.25)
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
	if not atacando and not em_dash:
		_tocar(&"pousar", 0.15)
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
	if trilho:
		s = trilho.offset_de(ponto)
		var no_trilho := trilho.ponto(s, faixa)
		global_position = Vector3(no_trilho.x, ponto.y, no_trilho.z)
		_faixa_visual = float(faixa)
	else:
		global_position = Vector3(ponto.x, ponto.y, 0.0)
	velocity = Vector3.ZERO
	em_dash = false
	_segurando_pulo = false
	_timer_empurrado = 0.0
	_passo_combo = 0
	if deslizando:
		deslizando = false
		_mudar_altura(1.8)
	_parar_golpe()


# ---------- Armas e relíquias ----------

func equipar_arma(nova: Arma) -> void:
	arma = nova
	_passo_combo = 0
	_montar_arma_visual()
	arma_mudou.emit(arma)


func tem_reliquia(id: StringName) -> bool:
	for r in reliquias:
		if r.id == id:
			return true
	return false


## Põe ou tira uma relíquia. Devolve false se não coube.
func alternar_reliquia(reliquia: Reliquia) -> bool:
	for r in reliquias:
		if r.id == reliquia.id:
			reliquias.erase(r)
			_aplicar_reliquias()
			return true
	if reliquias.size() >= espacos_reliquia:
		return false
	reliquias.append(reliquia)
	_aplicar_reliquias()
	return true


## Deuses com duas relíquias equipadas: a sinergia vale.
func sinergias() -> Array[String]:
	var contagem := {}
	for r in reliquias:
		if r.deus != "":
			contagem[r.deus] = contagem.get(r.deus, 0) + 1
	var ativas: Array[String] = []
	for deus: String in contagem:
		if contagem[deus] >= 2:
			ativas.append(deus)
	return ativas


func _aplicar_reliquias() -> void:
	var vida_antes := vida_maxima
	vida_maxima = _base["vida_maxima"]
	recarga_dash = _base["recarga_dash"]
	janela_combo = _base["janela_combo"]
	forca_lancamento = _base["forca_lancamento"]
	invulneravel_depois = _base["invulneravel_depois"]
	for r in reliquias:
		vida_maxima += r.vida_extra
		recarga_dash *= r.recarga_dash
		janela_combo += r.janela_combo_extra
		forca_lancamento *= r.lancamento
		invulneravel_depois += r.invulneravel_dash_extra
	if vida_maxima != vida_antes:
		vida = clampi(vida + vida_maxima - vida_antes, 1, vida_maxima)
		vida_mudou.emit(vida)
	reliquias_mudaram.emit(reliquias)


## Sinergia do Destino: dois dashes no ar.
func _dashes_no_ar() -> int:
	return 2 if "O Destino" in sinergias() else 1


func _montar_arma_visual() -> void:
	if _arma_visual:
		_arma_visual.queue_free()
		_arma_visual = null
	if arma == null:
		return
	var esqueleto := _pose.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		return
	var mao := BoneAttachment3D.new()
	mao.bone_name = "mao_d"
	esqueleto.add_child(mao)
	_arma_visual = mao
	if arma.modelo:
		var modelo := ModeloHQ.instanciar(arma.modelo)
		modelo.basis = GIRO_NA_MAO
		mao.add_child(modelo)
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = arma.cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for parte in Arma.formas(arma.id):
		var malha := MeshInstance3D.new()
		malha.mesh = parte[0]
		malha.transform = parte[1]
		malha.material_override = material
		mao.add_child(malha)


# ---------- Animação ----------

func _preparar_modelo() -> void:
	_anim = _pose.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		for nome in [&"parado", &"andar"]:
			if _anim.has_animation(nome):
				_anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	# O jogo desenha tudo com o shader de HQ: cada parte do modelo ganha um
	# material dele, com a cor base que veio do modelo.
	var base := load("res://visual/materiais/protagonista.tres") as ShaderMaterial
	for no in _pose.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha == _golpe or malha.mesh == null:
			continue
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i)
			var cor := Color(0.21, 0.27, 0.31)
			if original is BaseMaterial3D:
				cor = (original as BaseMaterial3D).albedo_color
			var material := base.duplicate() as ShaderMaterial
			material.set_shader_parameter(&"cor", cor)
			material.set_shader_parameter(&"cor_sombra", cor.darkened(0.55))
			malha.set_surface_override_material(i, material)


## Toca uma animação e a segura por um tempo (golpe, dash, dano...).
func _tocar(nome: StringName, segurar: float) -> void:
	if _anim == null or not _anim.has_animation(nome):
		return
	_anim.play(nome)
	_anim.seek(0.0, true)
	_anim_travada = segurar


func _atualizar_animacao(delta: float) -> void:
	if _anim == null:
		return
	_anim_travada -= delta
	if _anim_travada > 0.0 or deslizando:
		return
	var nome: StringName
	if not is_on_floor():
		if velocity.y > 1.5:
			nome = &"pulo_subindo"
		elif velocity.y > -1.5:
			nome = &"pulo_topo"
		else:
			nome = &"pulo_caindo"
	elif absf(velocity.x) > 0.5:
		nome = &"andar"
	else:
		nome = &"parado"
	_anim.speed_scale = clampf(absf(velocity.x) / 4.0, 0.8, 1.8) if nome == &"andar" else 1.0
	if _anim.current_animation != nome:
		_anim.play(nome, 0.0)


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
		var lista: Array[Material] = []
		if geo.material_override:
			lista.append(geo.material_override)
		if geo is MeshInstance3D:
			var malha := geo as MeshInstance3D
			for i in malha.get_surface_override_material_count():
				var m := malha.get_surface_override_material(i)
				if m:
					lista.append(m)
		for m in lista:
			if m is ShaderMaterial:
				var shader := m as ShaderMaterial
				_materiais.append(shader)
				if shader.next_pass is ShaderMaterial:
					shader.next_pass = shader.next_pass.duplicate()
					_materiais.append(shader.next_pass)
