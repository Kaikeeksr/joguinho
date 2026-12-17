class_name Banco
extends RefCounted
## Banco de perguntas carregado de dados/perguntas.json.

const NIVEIS: Array[String] = ["facil", "medio", "dificil", "milhao"]
const TEMAS: Array[String] = [
	"esporte", "geografia", "historia", "musica", "gerais", "ciencia", "cinema", "lingua",
]
const CAMINHO_PADRAO := "res://dados/perguntas.json"

## id -> pergunta (Dictionary com os campos do JSON)
var perguntas: Dictionary = {}
## nível -> lista de ids, na ordem do arquivo
var por_nivel: Dictionary = {}


static func carregar(caminho: String = CAMINHO_PADRAO) -> Banco:
	var texto := FileAccess.get_file_as_string(caminho)
	if texto.is_empty():
		push_error("Banco não encontrado: %s" % caminho)
		return null
	var dados: Variant = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY or not (dados as Dictionary).has("perguntas"):
		push_error("Banco inválido: %s" % caminho)
		return null
	return de_lista(dados["perguntas"])


static func de_lista(lista: Array) -> Banco:
	var banco := Banco.new()
	for nivel in NIVEIS:
		banco.por_nivel[nivel] = []
	for item: Variant in lista:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = item
		if not _valida(p) or banco.perguntas.has(p["id"]):
			push_warning("Pergunta ignorada: %s" % str(p.get("id", "?")))
			continue
		banco.perguntas[p["id"]] = p
		(banco.por_nivel[p["nivel"]] as Array).append(p["id"])
	return banco


func pergunta(id: String) -> Dictionary:
	return perguntas.get(id, {})


func tem(id: String) -> bool:
	return perguntas.has(id)


func ids_do_nivel(nivel: String) -> Array:
	return por_nivel.get(nivel, [])


func total() -> int:
	return perguntas.size()


## As quatro alternativas da pergunta. A posição 0 é sempre a certa.
func alternativas(id: String) -> Array:
	var p := pergunta(id)
	if p.is_empty():
		return []
	var lista: Array = [p["certa"]]
	lista.append_array(p["erradas"])
	return lista


static func _valida(p: Dictionary) -> bool:
	for campo in ["id", "nivel", "tema", "pergunta", "certa", "erradas"]:
		if not p.has(campo):
			return false
	if not NIVEIS.has(p["nivel"]) or not TEMAS.has(p["tema"]):
		return false
	if typeof(p["erradas"]) != TYPE_ARRAY or (p["erradas"] as Array).size() != 3:
		return false
	if not p.has("assunto"):
		p["assunto"] = ""
	return true
