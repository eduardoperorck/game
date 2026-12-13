class_name CorpoVivo
extends SkeletonModifier3D
## Movimento secundário por cima das animações do herói, para ele não andar duro:
## o tronco torce contra as pernas, os braços balançam, o corpo inclina na corrida,
## a cabeça segura o olhar, o cachecol vai atrás com mola e o corpo respira parado.
## O modelo olha para +X no espaço do esqueleto: X é a frente, Z a direita, Y cima.

const FRENTE := Vector3.RIGHT
const DIREITA := Vector3.BACK
const CIMA := Vector3.UP

var heroi: CharacterBody3D
## 0 a 1: quanto o corpo vivo mexe nos braços e no tronco (zero nos golpes).
var livre := 1.0
var _corrida := 0.0
var _tempo := 0.0
var _passo := 0.0
var _cachecol := Vector2.ZERO
var _cachecol_vel := Vector2.ZERO
var _vel_antes := Vector3.ZERO
var _tranco := 0.0
var _tranco_vel := 0.0
var _ossos := {}
var _saque := 0.0
var _saque_vel := 0.0


func _ready() -> void:
	var s := get_skeleton()
	if s == null:
		return
	for nome in ["quadril", "tronco", "cabeca", "cachecol", "ponta_cachecol", "braco_e", "braco_d",
			"antebraco_e", "antebraco_d", "pe_e", "pe_d"]:
		_ossos[nome] = s.find_bone(nome)


## Troca de arma: o braço da arma vai às costas e volta, como quem saca.
func sacar() -> void:
	_saque_vel += 14.0


## Um tranco para a frente (pouso, freada): o tronco dobra e volta com mola.
func tranco(forca: float) -> void:
	_tranco_vel += forca


func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	if s == null or heroi == null or _ossos.is_empty() or delta <= 0.0:
		return
	_tempo += delta
	var vel := heroi.velocity
	var plano := Vector3(vel.x, 0, vel.z)
	var no_chao := heroi.is_on_floor()
	var rapido := clampf(plano.length() / 8.0, 0.0, 1.0) if no_chao else 0.0
	_corrida = lerpf(_corrida, rapido, 1.0 - exp(-8.0 * delta))
	var parado := (1.0 - clampf(plano.length() / 1.5, 0.0, 1.0)) if no_chao else 0.0

	# O passo vem dos pés da própria animação: +1 com o pé esquerdo na frente.
	var pe_e := s.get_bone_global_pose(_ossos["pe_e"]).origin
	var pe_d := s.get_bone_global_pose(_ossos["pe_d"]).origin
	_passo = lerpf(_passo, clampf((pe_e.x - pe_d.x) / 0.7, -1.0, 1.0), 1.0 - exp(-20.0 * delta))
	var w := _corrida * livre

	# Tranco com mola (pouso).
	_tranco_vel += (-_tranco * 120.0 - _tranco_vel * 14.0) * delta
	_tranco += _tranco_vel * delta
	_saque_vel += (-_saque * 160.0 - _saque_vel * 13.0) * delta
	_saque += _saque_vel * delta

	# Arrancada inclina para a frente; freada joga para trás.
	var acel := (plano - _vel_antes) / delta
	_vel_antes = plano
	var frente_heroi := plano.normalized() if plano.length() > 0.5 else Vector3.ZERO
	var arranque := clampf(acel.dot(frente_heroi) * 0.004, -0.08, 0.08) if no_chao else 0.0

	var respira := sin(_tempo * 2.1) * 0.03 * parado
	var inclina := 0.11 * w + arranque + _tranco + respira

	_girar(s, "quadril", CIMA, -_passo * 0.14 * w)
	_girar(s, "quadril", FRENTE, _passo * 0.05 * w)
	_girar(s, "tronco", CIMA, _passo * 0.32 * w + sin(_tempo * 0.7) * 0.03 * parado)
	_girar(s, "tronco", DIREITA, -inclina)
	_girar(s, "cabeca", CIMA, -_passo * 0.22 * w + sin(_tempo * 0.45) * 0.12 * parado)
	_girar(s, "cabeca", DIREITA, inclina * 0.55 - respira * 0.5)
	# Braços: o do lado do pé de trás vai para a frente. O da arma mexe menos.
	_girar(s, "braco_e", DIREITA, -_passo * 0.65 * w + sin(_tempo * 2.1 + 0.6) * 0.04 * parado)
	_girar(s, "braco_d", DIREITA, _passo * 0.3 * w + sin(_tempo * 2.1) * 0.03 * parado)
	_girar(s, "antebraco_e", DIREITA, (0.25 + maxf(-_passo, 0.0) * 0.4) * w)
	_girar(s, "antebraco_d", DIREITA, (0.15 + maxf(_passo, 0.0) * 0.3) * w)
	if absf(_saque) > 0.001:
		_girar(s, "braco_d", DIREITA, -_saque * 1.6)
		_girar(s, "braco_d", FRENTE, -_saque * 0.6)
		_girar(s, "tronco", CIMA, -_saque * 0.4)
	# No ar os braços abrem um pouco, para equilibrar.
	if not no_chao:
		var abre := clampf(absf(vel.y) / 10.0, 0.0, 1.0) * 0.5 * livre
		_girar(s, "braco_e", FRENTE, abre)
		_girar(s, "braco_d", FRENTE, -abre)

	# Cachecol: mola que vai para trás com a velocidade e para cima na queda, e tremula.
	var olhar: Vector3 = heroi.get(&"olhar") if heroi.get(&"olhar") != null else Vector3.FORWARD
	var frente := olhar.dot(vel)
	var lado := olhar.cross(Vector3.UP).dot(vel)
	var alvo := Vector2(clampf(frente * 0.09, -0.4, 1.3) + clampf(-vel.y * 0.05, -0.3, 0.6),
		clampf(-lado * 0.06, -0.6, 0.6))
	alvo.x += sin(_tempo * 13.0) * 0.12 * _corrida + sin(_tempo * 1.7) * 0.05
	alvo.y += sin(_tempo * 9.0 + 1.0) * 0.08 * _corrida
	_cachecol_vel += ((alvo - _cachecol) * 90.0 - _cachecol_vel * 9.0) * delta
	_cachecol += _cachecol_vel * delta
	_girar(s, "cachecol", DIREITA, _cachecol.x * 0.6)
	_girar(s, "cachecol", FRENTE, _cachecol.y * 0.6)
	_girar(s, "ponta_cachecol", DIREITA, _cachecol.x * 0.5)


## Gira o osso em volta de um eixo do espaço do esqueleto, por cima da pose atual.
func _girar(s: Skeleton3D, nome: String, eixo: Vector3, angulo: float) -> void:
	if absf(angulo) < 0.0001:
		return
	var i: int = _ossos.get(nome, -1)
	if i < 0:
		return
	var pai := s.get_bone_parent(i)
	var b_pai := s.get_bone_global_pose(pai).basis.orthonormalized() if pai >= 0 else Basis()
	var b_local := Basis(s.get_bone_pose_rotation(i))
	var novo := b_pai.inverse() * Basis(eixo, angulo) * b_pai * b_local
	s.set_bone_pose_rotation(i, novo.get_rotation_quaternion())
