class_name FolhaEfeito
extends RefCounted
## Toca uma folha de quadros desenhada à mão (A14: 512 px por quadro, 24 q/s)
## como um Sprite3D. Três jeitos de pôr no mundo:
## - FRENTE: sempre virado para a câmera (a sombra do dash, o sopro, o pouso);
## - EM_PE: gira só em volta do eixo vertical (fica em pé, como um cartaz);
## - CHAO: deitado no chão, com o comprimento na direção `rumo`.

enum { FRENTE, EM_PE, CHAO }

const PASTA := "res://visual/efeitos/a14/"
const QPS := 24.0

static var _texturas := {}


static func textura(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		# Um nome curto é da pasta do A14; um caminho res:// (sem .png) vale de qualquer pasta.
		_texturas[nome] = load((nome if nome.begins_with("res://") else PASTA + nome) + ".png")
	return _texturas[nome]


## Quantos quadros a folha tem (a altura é o lado de um quadro).
static func quadros(nome: String) -> int:
	var t := textura(nome)
	return maxi(1, t.get_width() / maxi(t.get_height(), 1)) if t else 1


## Cria o sprite e toca uma vez (ou em laço, se `laco`); some sozinho no fim.
## `tamanho` é a largura de um quadro em metros. `ancora` sobe ou desce o desenho
## em relação ao ponto (0,5 = centro; 0 = base no ponto; 1 = topo no ponto).
static func tocar(onde: Node, nome: String, pos: Vector3, tamanho: float, jeito := FRENTE,
		rumo := Vector3.FORWARD, laco := false, virar := false, ancora := 0.5, qps := QPS) -> Sprite3D:
	var t := textura(nome)
	if t == null or onde == null:
		return null
	var s := Sprite3D.new()
	s.texture = t
	var n := quadros(nome)
	s.hframes = n
	s.pixel_size = tamanho / float(t.get_height())
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.flip_h = virar
	s.offset = Vector2(0, (0.5 - ancora) * t.get_height())
	match jeito:
		FRENTE:
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		EM_PE:
			s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	onde.add_child(s)
	s.global_position = pos
	if jeito == CHAO:
		var r := Vector3(rumo.x, 0, rumo.z)
		r = r.normalized() if r.length() > 0.01 else Vector3.FORWARD
		# Deitado: a largura do desenho vai em `rumo` e a face olha para cima.
		s.global_basis = Basis(r, Vector3.UP.cross(r), Vector3.UP)
	var tw := s.create_tween()
	if laco:
		tw.set_loops()
	for q in range(1, n):
		tw.tween_interval(1.0 / qps)
		tw.tween_callback(func() -> void: s.frame = q)
	tw.tween_interval(1.0 / qps)
	if laco:
		tw.tween_callback(func() -> void: s.frame = 0)
	else:
		tw.tween_callback(s.queue_free)
	return s


## Duração de uma passada pela folha, em segundos.
static func duracao(nome: String, qps := QPS) -> float:
	return quadros(nome) / qps
