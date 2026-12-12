class_name Falas
## Lê as falas soltas de um nó do roteiro em Ink (por exemplo, "falas_corretores").
##
## Enquanto o Ink não roda dentro do Godot (etapa 3), o jogo pega o texto entre
## aspas do nó direto do arquivo .ink. Assim a fonte das falas continua sendo o roteiro.

const ROTEIRO := "res://narrativa/abertura.ink"


static func ler(no: String, arquivo: String = ROTEIRO) -> PackedStringArray:
	var falas: PackedStringArray = []
	var texto := FileAccess.get_file_as_string(arquivo)
	var inicio := texto.find("=== %s ===" % no)
	if inicio < 0:
		push_error("Falas: o nó '%s' não está em %s" % [no, arquivo])
		return falas
	var fim := texto.find("\n===", inicio + 4)
	var trecho := texto.substr(inicio, fim - inicio if fim > 0 else -1)
	var aspas := RegEx.create_from_string("\"([^\"]+)\"")
	for achado in aspas.search_all(trecho):
		falas.append(achado.get_string(1))
	return falas
