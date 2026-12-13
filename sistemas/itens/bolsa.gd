class_name Bolsa
extends Node
## Os três itens do herói. Fica como filho do Heroi: aplica os números
## (vida, velocidade, dashes, recarga da magia), ouve os acertos para os
## efeitos passivos e usa os itens mágicos nas teclas 1, 2 e 3.

signal mudou
signal usou(espaco: int, item: Item)

const ESPACOS := 3
const ACOES: Array[StringName] = [&"item_1", &"item_2", &"item_3"]
const CENA_REFLEXO := preload("res://personagens/heroi/modelo/heroi_3d.glb")

var itens: Array[Item] = [null, null, null]
var _recargas: Array[float] = [0.0, 0.0, 0.0]
var _cargas: Array[int] = [0, 0, 0]
var _volta_carga: Array[float] = [0.0, 0.0, 0.0]
var _proximo_a_trocar := 0

var heroi: Heroi
var _vida_base := 6
var _velocidade_base := 7.5
var _acertos := 0
var _calma := 0.0
var _timer_cura := 0.0
var _eco_armado := false
var _vida_antes := 0


func _ready() -> void:
	heroi = get_parent() as Heroi
	_vida_base = heroi.vida_maxima
	_velocidade_base = heroi.velocidade
	heroi.acertou.connect(_ao_acertar)
	heroi.magia_usada.connect(_ao_usar_magia)
	heroi.vida_mudou.connect(_ao_mudar_vida)
	_vida_antes = heroi.vida


func tem(id: StringName) -> bool:
	return espaco_de(id) >= 0


func espaco_de(id: StringName) -> int:
	for i in ESPACOS:
		if itens[i] and itens[i].id == id:
			return i
	return -1


## Põe o item no primeiro espaço livre; cheio, troca o mais antigo.
## Devolve o espaço usado.
func pegar(item: Item) -> int:
	var ja := espaco_de(item.id)
	if ja >= 0:
		return ja
	var espaco := itens.find(null)
	if espaco < 0:
		espaco = _proximo_a_trocar
		_proximo_a_trocar = (_proximo_a_trocar + 1) % ESPACOS
	itens[espaco] = item
	_recargas[espaco] = 0.0
	_cargas[espaco] = item.cargas
	_volta_carga[espaco] = 0.0
	_aplicar()
	return espaco


func largar(espaco: int) -> void:
	itens[espaco] = null
	_aplicar()


## Quanto falta para o item do espaço voltar, de 0 (pronto) a 1.
func recarga(espaco: int) -> float:
	var item := itens[espaco]
	if item == null or item.recarga <= 0.0:
		return 0.0
	if item.cargas > 0:
		return 0.0 if _cargas[espaco] > 0 else 1.0 - _volta_carga_progresso(espaco)
	return clampf(_recargas[espaco] / item.recarga, 0.0, 1.0)


func cargas(espaco: int) -> int:
	return _cargas[espaco]


## As características do herói, para o painel.
func ficha() -> Dictionary:
	return {
		"vida": heroi.vida_maxima,
		"velocidade": heroi.velocidade,
		"dashes": heroi.dashes_seguidos,
		"magia": heroi.mult_recarga_magia,
	}


func _aplicar() -> void:
	var vida_extra := 0
	var mult_vel := 1.0
	var dashes := 1
	var mult_magia := 1.0
	for item in itens:
		if item == null:
			continue
		vida_extra += item.vida_extra
		mult_vel *= item.mult_velocidade
		dashes += item.dashes_extra
		mult_magia *= item.mult_recarga_magia
	var antes := heroi.vida_maxima
	heroi.vida_maxima = _vida_base + vida_extra
	if heroi.vida_maxima > antes:
		heroi.curar(heroi.vida_maxima - antes)
	elif heroi.vida > heroi.vida_maxima:
		heroi.vida = heroi.vida_maxima
		heroi.vida_mudou.emit(heroi.vida)
	heroi.velocidade = _velocidade_base * mult_vel
	heroi.dashes_seguidos = dashes
	heroi.mult_recarga_magia = mult_magia
	mudou.emit()


func _physics_process(delta: float) -> void:
	for i in ESPACOS:
		_recargas[i] = maxf(_recargas[i] - delta, 0.0)
		var item := itens[i]
		if item and item.cargas > 0 and _cargas[i] < item.cargas:
			_volta_carga[i] += delta
			if _volta_carga[i] >= 25.0:
				_volta_carga[i] = 0.0
				_cargas[i] += 1
		if Input.is_action_just_pressed(ACOES[i]):
			usar(i)
	# Coração de ferro: fora da luta, recupera aos poucos.
	_calma += delta
	if tem(&"coracao") and _calma > 4.0 and heroi.vida < heroi.vida_maxima and heroi.vida > 0:
		_timer_cura += delta
		if _timer_cura >= 6.0:
			_timer_cura = 0.0
			heroi.curar(1)
	else:
		_timer_cura = 0.0


func _volta_carga_progresso(espaco: int) -> float:
	return clampf(_volta_carga[espaco] / 25.0, 0.0, 1.0)


# ---------- Itens mágicos ----------

func usar(espaco: int) -> bool:
	var item := itens[espaco]
	if item == null or not item.ativo or heroi.vida <= 0:
		return false
	if item.cargas > 0:
		if _cargas[espaco] <= 0:
			return false
	elif _recargas[espaco] > 0.0:
		return false
	var feito := false
	match item.id:
		&"ampulheta":
			feito = heroi.virar_estatua(2.0)
		&"espelho":
			feito = _soltar_reflexo()
		&"frasco":
			if heroi.vida < heroi.vida_maxima:
				heroi.curar(3)
				var no_corpo := heroi.global_position + Vector3.UP
				Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.1, item.cor, 1.4, Vector3.UP, 0.4)
				Efeitos3D.papeis(heroi.get_parent(), no_corpo, 7)
				feito = true
	if not feito:
		return false
	if item.cargas > 0:
		_cargas[espaco] -= 1
	else:
		_recargas[espaco] = item.recarga
	usou.emit(espaco, item)
	return true


## O espelho: um reflexo do herói à frente dele, que os inimigos atacam.
func _soltar_reflexo() -> bool:
	var reflexo := Reflexo.new()
	reflexo.modelo = CENA_REFLEXO
	heroi.get_parent().add_child(reflexo)
	var lugar := heroi.global_position + heroi.olhar * 1.5
	reflexo.global_position = lugar
	reflexo.rotation.y = atan2(-heroi.olhar.x, -heroi.olhar.z)
	return true


# ---------- Passivos ----------

func _ao_acertar(alvo: Node3D) -> void:
	_calma = 0.0
	_acertos += 1
	if tem(&"dente") and _acertos % 4 == 0:
		heroi.curar(1)
		Efeitos3D.faiscas(heroi.get_parent(), alvo.global_position + Vector3.UP, heroi.global_position - alvo.global_position,
			Color(0.8, 0.25, 0.3), 6, 4.0, 0.0, 0.3)
	if tem(&"pedra_trovao") and _acertos % 4 == 0:
		_raio_em_cadeia(alvo)
	if _eco_armado and heroi.bonus_proximo_golpe == 0:
		_eco_armado = false
		_onda_de_eco(alvo)


func _ao_usar_magia(_magia: Magia) -> void:
	if tem(&"lamina_eco"):
		heroi.bonus_proximo_golpe = 3
		_eco_armado = true


func _ao_mudar_vida(vida: int) -> void:
	# Levar dano conta como luta; curar, não.
	if vida < _vida_antes:
		_calma = 0.0
	_vida_antes = vida


## Pedra-trovão: o raio pula do alvo para até três inimigos perto.
func _raio_em_cadeia(primeiro: Node3D) -> void:
	var atual := primeiro
	var ja: Array[Node3D] = [primeiro]
	for i in 3:
		var proximo: Node3D = null
		var menor := 7.0
		for no in get_tree().get_nodes_in_group(&"atingivel"):
			var outro := no as Node3D
			if outro == null or outro in ja or not outro.is_inside_tree():
				continue
			var d := outro.global_position.distance_to(atual.global_position)
			if d < menor:
				menor = d
				proximo = outro
		if proximo == null:
			break
		Efeitos3D.raio_entre(heroi.get_parent(), atual.global_position + Vector3.UP, proximo.global_position + Vector3.UP)
		Efeitos3D.impacto(heroi.get_parent(), &"raio", proximo.global_position + Vector3.UP, Vector3.UP, Efeitos3D.OURO)
		ja.append(proximo)
		atual = proximo
		proximo.call(&"receber_golpe", 1, heroi.global_position)
		if not is_instance_valid(atual) or not atual.is_inside_tree():
			break


## Lâmina-eco: o golpe forte depois da magia solta uma onda em volta do alvo.
func _onda_de_eco(alvo: Node3D) -> void:
	var centro := alvo.global_position
	Efeitos3D.anel(heroi.get_parent(), centro + Vector3.UP * 0.2, Color(0.6, 0.7, 0.85), 2.6, Vector3.UP, 0.35)
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var outro := no as Node3D
		if outro == null or outro == alvo or not outro.is_inside_tree():
			continue
		var lado := outro.global_position - centro
		lado.y = 0.0
		if lado.length() < 2.6:
			outro.call(&"receber_golpe", 1, centro)
			if is_instance_valid(outro) and outro.has_method(&"empurrar"):
				outro.call(&"empurrar", lado.normalized() * 8.0)
