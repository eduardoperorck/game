extends Node
## Executa as tags do roteiro em Ink. Carregado sozinho (autoload) com o nome Roteiro.
##
## As falas do Ink terminam com tags no formato "chave: valor". Este script é o
## lado do jogo desse contrato, descrito em docs/fatia-vertical.md. O teste em
## ferramentas/ink confere o mesmo contrato do lado do roteiro, e o teste
## teste_tags_do_roteiro_seguem_o_contrato confere aqui todas as tags de verdade.
##
## Enquanto o Ink não está ligado ao Godot, qualquer coisa do jogo pode chamar
## Roteiro.executar(["memoria: lembrar escada_relogio", "traco: tinta"]) para
## fazer o que o roteiro faria.

## O traço do protagonista mudou: 0 lápis, 0,5 tinta, 1 cor.
signal traco_mudou(lembrado: float)

## Toda tag válida, depois de executada. Cada sistema escuta e trata a sua
## chave (som, fala, flash, abrir, combate...).
signal tag_recebida(chave: StringName, valor: String)

const TRACOS := {"lapis": 0.0, "tinta": 0.5, "cor": 1.0}
const ACOES_DE_MEMORIA := ["encontrar", "lembrar", "apagar"]
const ABRIR := ["retrato_falado", "campo_nome"]
const ANGUSTIA := ["inicio", "forte", "fim"]
const CHAVES_COM_ID := [&"cena", &"som", &"flash", &"combate", &"transicao"]


## Separa "memoria: lembrar escada_relogio" em ["memoria", "lembrar escada_relogio"].
static func separar(tag: String) -> PackedStringArray:
	var i := tag.find(":")
	if i < 0:
		return PackedStringArray([tag.strip_edges(), ""])
	return PackedStringArray([tag.left(i).strip_edges(), tag.substr(i + 1).strip_edges()])


static func _e_id(texto: String) -> bool:
	if texto.is_empty():
		return false
	for c in texto:
		if not (c == "_" or (c >= "a" and c <= "z") or (c >= "0" and c <= "9")):
			return false
	return true


## Confere se a tag segue o contrato, sem executar nada.
func validar_tag(tag: String) -> bool:
	var partes := separar(tag)
	var chave := StringName(partes[0])
	var valor := partes[1]
	if chave in CHAVES_COM_ID:
		return _e_id(valor)
	match chave:
		&"fala":
			return not valor.is_empty()
		&"abrir":
			return valor in ABRIR
		&"traco":
			return TRACOS.has(valor)
		&"angustia":
			return valor in ANGUSTIA
		&"titulo":
			return valor.is_empty()
		&"memoria":
			var acao_id := valor.split(" ", false)
			return acao_id.size() == 2 and acao_id[0] in ACOES_DE_MEMORIA and Memoria.conhece(StringName(acao_id[1]))
	return false


func executar(tags: Array) -> void:
	for tag in tags:
		executar_tag(tag)


## Executa uma tag. Devolve false (e não faz nada) quando ela não segue o contrato.
func executar_tag(tag: String) -> bool:
	if not validar_tag(tag):
		push_warning("Roteiro: tag fora do contrato '%s'" % tag)
		return false
	var partes := separar(tag)
	var chave := StringName(partes[0])
	var valor := partes[1]
	match chave:
		&"memoria":
			var acao_id := valor.split(" ", false)
			var id := StringName(acao_id[1])
			match acao_id[0]:
				"encontrar":
					Memoria.encontrar(id)
				"lembrar":
					Memoria.lembrar(id)
				"apagar":
					Memoria.apagar(id)
		&"traco":
			traco_mudou.emit(TRACOS[valor])
	tag_recebida.emit(chave, valor)
	return true
