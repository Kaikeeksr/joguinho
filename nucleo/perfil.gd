class_name Perfil
extends RefCounted
## Um jogador: nome, filas, vistas, assuntos recentes, histórico e partida em andamento.
## Salvo em <pasta>/<id>.json.

const VERSAO := 1
const PASTA_PADRAO := "user://perfis"
const MOTIVOS: Array[String] = ["errou", "tempo", "parou", "ganhou"]
const AVATARES := 12

var id: String = ""
var nome: String = ""
## 0 a AVATARES - 1
var avatar: int = 0
## nível -> ids ainda não vistos, já embaralhados
var filas: Dictionary = {}
## nível -> ids já mostrados, do mais antigo para o mais recente
var vistas: Dictionary = {}
## assuntos de cada uma das últimas 10 partidas (lista de listas)
var assuntos_recentes: Array = []
## {data, pergunta, valor, motivo}, da mais antiga para a mais recente
var partidas: Array = []
## tema -> {respondidas, certas}
var temas: Dictionary = {}
## partida salva (Partida.para_dict) ou vazio
var partida_em_andamento: Dictionary = {}


func para_dict() -> Dictionary:
	return {
		"versao": VERSAO,
		"id": id,
		"nome": nome,
		"avatar": avatar,
		"filas": filas,
		"vistas": vistas,
		"assuntos_recentes": assuntos_recentes,
		"partidas": partidas,
		"temas": temas,
		"partida_em_andamento": partida_em_andamento,
	}


static func de_dict(d: Dictionary) -> Perfil:
	var p := Perfil.new()
	p.id = str(d.get("id", ""))
	p.nome = str(d.get("nome", ""))
	p.avatar = clampi(int(d.get("avatar", 0)), 0, AVATARES - 1)
	p.filas = d.get("filas", {})
	p.vistas = d.get("vistas", {})
	p.assuntos_recentes = d.get("assuntos_recentes", [])
	p.temas = {}
	var temas_lidos: Dictionary = d.get("temas", {})
	for tema: String in temas_lidos:
		p.temas[tema] = {
			"respondidas": int(temas_lidos[tema].get("respondidas", 0)),
			"certas": int(temas_lidos[tema].get("certas", 0)),
		}
	p.partidas = []
	for item: Dictionary in d.get("partidas", []):
		p.partidas.append({
			"data": str(item.get("data", "")),
			"modo": str(item.get("modo", "dificil")),
			"pergunta": int(item.get("pergunta", 0)),
			"valor": int(item.get("valor", 0)),
			"motivo": str(item.get("motivo", "")),
		})
	p.partida_em_andamento = d.get("partida_em_andamento", {})
	return p


func tem_partida_salva() -> bool:
	return not partida_em_andamento.is_empty()


## Grava o fim de uma partida no histórico.
## `estatisticas`: tema -> {respondidas, certas} desta partida.
func registrar_partida(
		data: String, pergunta: int, valor: int, motivo: String,
		assuntos: Array, estatisticas: Dictionary, modo: String = "dificil") -> void:
	partidas.append({"data": data, "modo": modo, "pergunta": pergunta, "valor": valor, "motivo": motivo})
	for tema: String in estatisticas:
		if not temas.has(tema):
			temas[tema] = {"respondidas": 0, "certas": 0}
		temas[tema]["respondidas"] += int(estatisticas[tema]["respondidas"])
		temas[tema]["certas"] += int(estatisticas[tema]["certas"])
	_guardar_assuntos(assuntos)
	partida_em_andamento = {}


## Partida largada para começar outra: não entra no histórico nem nas estatísticas,
## mas os assuntos dela contam como recentes (as perguntas já estão nas vistas).
func abandonar_partida() -> void:
	if partida_em_andamento.is_empty():
		return
	if not partida_em_andamento.get("registrada", false):
		_guardar_assuntos(partida_em_andamento.get("assuntos", []))
	partida_em_andamento = {}


func melhor_premio() -> int:
	var melhor := 0
	for p: Dictionary in partidas:
		melhor = maxi(melhor, int(p["valor"]))
	return melhor


func ultimas_partidas(quantidade: int = 10) -> Array:
	return partidas.slice(maxi(0, partidas.size() - quantidade))


func _guardar_assuntos(assuntos: Array) -> void:
	var lista: Array = []
	for a: String in assuntos:
		if a != "" and not lista.has(a):
			lista.append(a)
	assuntos_recentes.append(lista)
	while assuntos_recentes.size() > Sorteio.PARTIDAS_RECENTES:
		assuntos_recentes.pop_front()


# --- Arquivos -------------------------------------------------------------

static func caminho(pasta: String, id_perfil: String) -> String:
	return pasta.path_join(id_perfil + ".json")


func salvar(pasta: String = PASTA_PADRAO) -> bool:
	return Arquivo.salvar_json(caminho(pasta, id), para_dict())


static func carregar(id_perfil: String, pasta: String = PASTA_PADRAO) -> Perfil:
	var d := Arquivo.carregar_json(caminho(pasta, id_perfil))
	if d.is_empty():
		return null
	return de_dict(d)


static func criar(
		nome_perfil: String, banco: Banco, rng: RandomNumberGenerator,
		pasta: String = PASTA_PADRAO, p_avatar: int = 0) -> Perfil:
	var p := Perfil.new()
	p.id = "%d%04x" % [int(Time.get_unix_time_from_system()), rng.randi() & 0xffff]
	while FileAccess.file_exists(caminho(pasta, p.id)):
		p.id = "%d%04x" % [int(Time.get_unix_time_from_system()), rng.randi() & 0xffff]
	p.nome = nome_perfil.strip_edges()
	p.avatar = clampi(p_avatar, 0, AVATARES - 1)
	Sorteio.sincronizar(p, banco, rng)
	p.salvar(pasta)
	return p


static func apagar(id_perfil: String, pasta: String = PASTA_PADRAO) -> void:
	Arquivo.apagar(caminho(pasta, id_perfil))


## Todos os perfis da pasta, em ordem de nome.
static func listar(pasta: String = PASTA_PADRAO) -> Array:
	var lista: Array = []
	var dir := DirAccess.open(pasta)
	if dir == null:
		return lista
	var ids := {}
	for arquivo in dir.get_files():
		# O .bak também conta: se o principal se perdeu, o perfil continua.
		if arquivo.ends_with(".json"):
			ids[arquivo.trim_suffix(".json")] = true
		elif arquivo.ends_with(".json.bak"):
			ids[arquivo.trim_suffix(".json.bak")] = true
	for id_perfil: String in ids:
		var p := carregar(id_perfil, pasta)
		if p != null:
			lista.append(p)
	lista.sort_custom(func(a: Perfil, b: Perfil) -> bool:
		return a.nome.naturalnocasecmp_to(b.nome) < 0)
	return lista
