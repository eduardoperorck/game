extends Node
## Os golpes viram hábito com o uso (autoload "Habitos").
##
## Cada golpe com nome conta seus acertos. Gesto (lápis), costume (tinta) e
## hábito (cor). Cada nível dá +1 de dano naquele golpe. Mais tarde, o hábito
## também mexe no corpo do herói e nos eixos invisíveis.

signal nivel_subiu(golpe: String, nivel: int)

const NOMES_DOS_NIVEIS := ["Gesto", "Costume", "Hábito"]
## Acertos para chegar a costume e a hábito.
const LIMIARES := [0, 50, 200]

var _acertos: Dictionary = {}


func registrar(golpe: String, quantos: int = 1) -> void:
	var antes := nivel(golpe)
	_acertos[golpe] = acertos(golpe) + quantos
	var depois := nivel(golpe)
	if depois > antes:
		nivel_subiu.emit(golpe, depois)


func acertos(golpe: String) -> int:
	return _acertos.get(golpe, 0)


## 0 gesto, 1 costume, 2 hábito.
func nivel(golpe: String) -> int:
	var n := 0
	for i in LIMIARES.size():
		if acertos(golpe) >= LIMIARES[i]:
			n = i
	return n


func nome_do_nivel(golpe: String) -> String:
	return NOMES_DOS_NIVEIS[nivel(golpe)]


func dano_extra(golpe: String) -> int:
	return nivel(golpe)


func reiniciar() -> void:
	_acertos.clear()
