extends Sala
## Sala 3, a fuga: corredor dos escritórios do Arquivo com três lutas em ordem.
## 1. Um Corretor sozinho (ensina o golpe). 2. Um arquivista (ensina o dash).
## 3. Dois Corretores juntos.

const AVISOS := {
	&"corretor_sozinho": "Espere o carimbo bater. Aí é a sua vez.",
	&"arquivista": "Formulário vindo! O dash atravessa. O golpe rasga.",
	&"dupla": "Dois de uma vez.",
}


func _ready() -> void:
	super._ready()
	for encontro: Encontro in $Encontros.get_children():
		encontro.comecou.connect(_mostrar.bind(AVISOS.get(encontro.id, ""), 3.5))
		encontro.terminou.connect(_mostrar.bind("Arquivados. A porta abriu.", 2.5))
	$Saida.body_entered.connect(_ao_sair)


func _ao_sair(corpo: Node3D) -> void:
	if corpo is Protagonista:
		_mostrar("O chão cede sobre a calha de descarte... (a sala 4 vem na etapa 4). R recomeça.")
