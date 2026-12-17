class_name Sorteio
extends RefCounted
## Escolha de perguntas sem repetição, por perfil e por nível.
## O gerador aleatório sempre vem de fora, para os testes usarem semente fixa.

const TAMANHO_BLOCO := 20
const PARTIDAS_RECENTES := 10


## Fisher-Yates com o gerador recebido.
static func embaralhar(lista: Array, rng: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp


## Ajusta filas e vistas do perfil ao banco atual.
## IDs novos entram em posições sorteadas da fila; IDs que saíram são removidos.
static func sincronizar(perfil: Perfil, banco: Banco, rng: RandomNumberGenerator) -> void:
	for nivel in Banco.NIVEIS:
		var ids: Array = banco.ids_do_nivel(nivel)
		var no_banco := {}
		for id: String in ids:
			no_banco[id] = true

		var fila: Array = perfil.filas.get(nivel, [])
		var vistas: Array = perfil.vistas.get(nivel, [])
		fila = fila.filter(func(id: String) -> bool: return no_banco.has(id))
		vistas = vistas.filter(func(id: String) -> bool: return no_banco.has(id))

		var conhecidos := {}
		for id: String in fila:
			conhecidos[id] = true
		for id: String in vistas:
			conhecidos[id] = true

		var novos: Array = []
		for id: String in ids:
			if not conhecidos.has(id):
				novos.append(id)
		embaralhar(novos, rng)
		for id: String in novos:
			fila.insert(rng.randi_range(0, fila.size()), id)

		perfil.filas[nivel] = fila
		perfil.vistas[nivel] = vistas


## Devolve as vistas para o fim da fila, das mais antigas para as mais recentes,
## embaralhadas em blocos de 20.
static func reabastecer(perfil: Perfil, nivel: String, rng: RandomNumberGenerator) -> void:
	var fila: Array = perfil.filas.get(nivel, [])
	var vistas: Array = perfil.vistas.get(nivel, [])
	var i := 0
	while i < vistas.size():
		var bloco: Array = vistas.slice(i, i + TAMANHO_BLOCO)
		embaralhar(bloco, rng)
		fila.append_array(bloco)
		i += TAMANHO_BLOCO
	perfil.filas[nivel] = fila
	perfil.vistas[nivel] = []


## Escolhe a próxima pergunta do nível e já a marca como vista no perfil.
## `contexto`: ids (desta partida), assuntos (desta partida), tema_anterior.
## Quem chama deve salvar o perfil no disco antes de mostrar a pergunta.
## Se `info` for passado, recebe "reabasteceu" (bool) e "regra" (1 a 4).
static func sortear(
		perfil: Perfil, banco: Banco, nivel: String, contexto: Dictionary,
		rng: RandomNumberGenerator, info: Dictionary = {}) -> String:
	var ids_partida: Array = contexto.get("ids", [])
	var assuntos_partida: Array = contexto.get("assuntos", [])
	var tema_anterior: String = contexto.get("tema_anterior", "")

	var recentes := {}
	for partida: Array in perfil.assuntos_recentes:
		for a: String in partida:
			if a != "":
				recentes[a] = true
	var ids_na_partida := {}
	for id: String in ids_partida:
		ids_na_partida[id] = true
	var na_partida := {}
	for a: String in assuntos_partida:
		if a != "":
			na_partida[a] = true

	info["reabasteceu"] = false
	var escolhido := _procurar(
		perfil, banco, nivel, tema_anterior, ids_na_partida, na_partida, recentes, info)
	if escolhido == "":
		reabastecer(perfil, nivel, rng)
		info["reabasteceu"] = true
		escolhido = _procurar(
			perfil, banco, nivel, tema_anterior, ids_na_partida, na_partida, recentes, info)
	if escolhido == "":
		for id: String in perfil.filas.get(nivel, []):
			if not ids_partida.has(id):
				escolhido = id
				info["regra"] = 4
				break
	if escolhido == "":
		push_error("Nenhuma pergunta disponível no nível %s" % nivel)
		return ""

	(perfil.filas[nivel] as Array).erase(escolhido)
	if not perfil.vistas.has(nivel):
		perfil.vistas[nivel] = []
	(perfil.vistas[nivel] as Array).append(escolhido)
	return escolhido


static func _procurar(
		perfil: Perfil, banco: Banco, nivel: String, tema_anterior: String,
		ids_na_partida: Dictionary, na_partida: Dictionary, recentes: Dictionary,
		info: Dictionary) -> String:
	# Uma só passada pela fila: guarda a primeira que serve à regra 2 e à regra 3
	# e para na primeira que serve à regra 1. Dá o mesmo resultado que testar
	# as regras uma de cada vez, sem varrer a fila três vezes.
	var fila: Array = perfil.filas.get(nivel, [])
	var pela_regra_2 := ""
	var pela_regra_3 := ""
	for id: String in fila:
		# Depois de reabastecer, as desta partida também estão na fila. Com assunto
		# vazio, só o id impede que voltem na mesma partida.
		if ids_na_partida.has(id):
			continue
		var p := banco.pergunta(id)
		if p.is_empty():
			continue
		var assunto: String = p["assunto"]
		# Assunto vazio nunca conflita: as 616 atuais ainda não têm assunto.
		if assunto != "" and na_partida.has(assunto):
			continue
		if pela_regra_3 == "":
			pela_regra_3 = id
		if tema_anterior != "" and p["tema"] == tema_anterior:
			continue
		if assunto != "" and recentes.has(assunto):
			if pela_regra_2 == "":
				pela_regra_2 = id
			continue
		info["regra"] = 1
		return id
	if pela_regra_2 != "":
		info["regra"] = 2
		return pela_regra_2
	if pela_regra_3 != "":
		info["regra"] = 3
	return pela_regra_3


## Ordem de exibição das alternativas: lista de 4 índices, onde 0 é a certa.
## A certa não cai na mesma letra três vezes seguidas.
## `letras_certa`: letras (0 a 3) em que a certa caiu nas exibições anteriores.
static func ordenar_alternativas(rng: RandomNumberGenerator, letras_certa: Array) -> Array:
	var ordem: Array = [0, 1, 2, 3]
	embaralhar(ordem, rng)
	var n := letras_certa.size()
	if n >= 2 and int(letras_certa[n - 1]) == int(letras_certa[n - 2]):
		var proibida := int(letras_certa[n - 1])
		if ordem.find(0) == proibida:
			var outra := rng.randi_range(0, 2)
			if outra >= proibida:
				outra += 1
			ordem[proibida] = ordem[outra]
			ordem[outra] = 0
	return ordem
