extends Node
## Registro da memória: o que é lembrado existe.
##
## Carregado sozinho (autoload) com o nome Memoria. Qualquer script fala com
## ele assim: Memoria.lembrar(&"escada_relogio"), Memoria.existe(&"menina_da_fila").
##
## Cada memória tem uma força. Ela existe quando a força chega ao limite.
## Os ids, as forças iniciais e os limites vêm de dados/memorias.csv.

## Avisa que a força de uma memória mudou. Quem depende dela (uma escada, um
## personagem) escuta este sinal e se atualiza.
signal memoria_mudou(id: StringName, forca: int, existe: bool)

## Avisa que o protagonista achou uma lembrança (ainda sem lembrar dela).
signal memoria_encontrada(id: StringName)

const CAMINHO_DADOS := "res://dados/memorias.csv"
const CAMINHO_SAVE := "user://memoria.json"

## id -> {nome, descricao, forca_inicial, limite, camada}
var _dados: Dictionary[StringName, Dictionary] = {}
## id -> força atual
var _forca: Dictionary[StringName, int] = {}
## lembranças achadas, ainda não lembradas
var _encontradas: Dictionary[StringName, bool] = {}


func _ready() -> void:
	carregar_dados()


## Lê o CSV e volta todas as forças ao valor inicial.
func carregar_dados(caminho: String = CAMINHO_DADOS) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("Memoria: não consegui abrir %s" % caminho)
		return false
	_dados.clear()
	var cabecalho := arquivo.get_csv_line()
	var colunas := {}
	for i in cabecalho.size():
		colunas[cabecalho[i].strip_edges()] = i
	for coluna in ["id", "nome", "descricao", "forca_inicial", "limite_para_existir", "camada"]:
		if not colunas.has(coluna):
			push_error("Memoria: falta a coluna '%s' em %s" % [coluna, caminho])
			return false
	while not arquivo.eof_reached():
		var linha := arquivo.get_csv_line()
		if linha.size() < colunas.size() or linha[0].strip_edges().is_empty():
			continue
		var id := StringName(linha[colunas["id"]].strip_edges())
		_dados[id] = {
			"nome": linha[colunas["nome"]],
			"descricao": linha[colunas["descricao"]],
			"forca_inicial": int(linha[colunas["forca_inicial"]]),
			"limite": int(linha[colunas["limite_para_existir"]]),
			"camada": StringName(linha[colunas["camada"]].strip_edges()),
		}
	reiniciar()
	return true


## Volta tudo ao começo do jogo.
func reiniciar() -> void:
	_forca.clear()
	_encontradas.clear()
	for id in _dados:
		_forca[id] = _dados[id]["forca_inicial"]


# ---------- Perguntas ----------

func conhece(id: StringName) -> bool:
	return _dados.has(id)


func existe(id: StringName) -> bool:
	if not _conferir(id):
		return false
	return _forca[id] >= _dados[id]["limite"]


func forca(id: StringName) -> int:
	if not _conferir(id):
		return 0
	return _forca[id]


func foi_encontrada(id: StringName) -> bool:
	return _encontradas.has(id)


func nome(id: StringName) -> String:
	if not _conferir(id):
		return ""
	return _dados[id]["nome"]


func ids() -> Array[StringName]:
	var lista: Array[StringName] = []
	lista.assign(_dados.keys())
	return lista


# ---------- Ações (as mesmas da tag "memoria:" do roteiro) ----------

## Achou a lembrança, mas ainda não lembrou dela. Não muda a força.
func encontrar(id: StringName) -> void:
	if not _conferir(id) or _encontradas.has(id):
		return
	_encontradas[id] = true
	memoria_encontrada.emit(id)


## Alguém lembrou: a força sobe.
func lembrar(id: StringName, quanto: int = 1) -> void:
	if not _conferir(id):
		return
	_encontradas.erase(id)
	_mudar_forca(id, _forca[id] + quanto)


## Alguém esqueceu ou o Arquivo apagou: a força desce, até zero.
func apagar(id: StringName, quanto: int = 1) -> void:
	if not _conferir(id):
		return
	_mudar_forca(id, maxi(0, _forca[id] - quanto))


# ---------- Save ----------

func estado() -> Dictionary:
	var forcas := {}
	for id in _forca:
		forcas[String(id)] = _forca[id]
	var encontradas: Array[String] = []
	for id in _encontradas:
		encontradas.append(String(id))
	return {"forca": forcas, "encontradas": encontradas}


func restaurar(salvo: Dictionary) -> void:
	reiniciar()
	var forcas: Dictionary = salvo.get("forca", {})
	for chave in forcas:
		var id := StringName(chave)
		if conhece(id):
			_mudar_forca(id, int(forcas[chave]))
	for chave in salvo.get("encontradas", []):
		var id := StringName(chave)
		if conhece(id):
			_encontradas[id] = true


func salvar(caminho: String = CAMINHO_SAVE) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		push_error("Memoria: não consegui salvar em %s" % caminho)
		return false
	arquivo.store_string(JSON.stringify(estado(), "\t"))
	return true


func carregar_save(caminho: String = CAMINHO_SAVE) -> bool:
	if not FileAccess.file_exists(caminho):
		return false
	var salvo: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not salvo is Dictionary:
		push_error("Memoria: save inválido em %s" % caminho)
		return false
	restaurar(salvo)
	return true


# ---------- Interno ----------

func _mudar_forca(id: StringName, nova: int) -> void:
	if _forca[id] == nova:
		return
	_forca[id] = nova
	memoria_mudou.emit(id, nova, existe(id))


func _conferir(id: StringName) -> bool:
	if _dados.has(id):
		return true
	push_error("Memoria: id desconhecido '%s'. Ele precisa estar em %s." % [id, CAMINHO_DADOS])
	return false
