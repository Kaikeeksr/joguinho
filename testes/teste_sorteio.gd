extends Caso
## 200 partidas simuladas, reabastecimento e ordem das alternativas.


func teste_200_partidas() -> void:
	var banco := banco_sintetico()
	var gerador := rng(42)
	var perfil := perfil_novo(banco, gerador)
	# Por nível: ids já vistos no ciclo atual.
	var ciclo := {}
	for nivel in Banco.NIVEIS:
		ciclo[nivel] = {}
	var repeticoes := 0
	var temas_repetidos := 0

	for partida_n in 200:
		var p := Partida.new(perfil, banco, gerador, 45)
		var ids_vistos := {}
		var assuntos_vistos := {}
		var tema_anterior := ""
		# Cada exibição acrescenta um id a p.ids; contar por aí detecta também
		# uma pergunta repetida, que o id sozinho não distinguiria.
		var exibidas := 0
		p.comecar()
		while true:
			if p.estado == Partida.PERGUNTANDO and p.ids.size() > exibidas:
				exibidas = p.ids.size()
				var pergunta := p.pergunta()
				var nivel := p.nivel()
				checar(not ids_vistos.has(p.pergunta_id), "pergunta repetida na partida")
				checar(not assuntos_vistos.has(pergunta["assunto"]),
					"assunto repetido na partida %d: %s" % [partida_n, pergunta["assunto"]])
				if pergunta["tema"] == tema_anterior:
					temas_repetidos += 1
					checar(p.regra_sorteio >= 3,
						"tema igual ao anterior sem necessidade na partida %d" % partida_n)
				if ciclo[nivel].has(p.pergunta_id):
					# Só pode repetir se todas as não vistas do nível estão bloqueadas
					# por assunto nesta partida, ou seja, o nível se esgotou.
					repeticoes += 1
					for id: String in banco.ids_do_nivel(nivel):
						if not ciclo[nivel].has(id):
							checar(assuntos_vistos.has(banco.pergunta(id)["assunto"]),
								"repetiu %s com %s ainda livre" % [p.pergunta_id, id])
					ciclo[nivel] = {}
				ciclo[nivel][p.pergunta_id] = true
				ids_vistos[p.pergunta_id] = true
				assuntos_vistos[pergunta["assunto"]] = true
				tema_anterior = pergunta["tema"]
				checar(perfil.vistas[nivel].back() == p.pergunta_id,
					"pergunta mostrada já está nas vistas")
				checar(perfil.partida_em_andamento.get("pergunta_id", "") == p.pergunta_id,
					"pergunta salva antes de aparecer")

			match p.estado:
				Partida.PERGUNTANDO:
					var sorteio := gerador.randf()
					if sorteio < 0.12 and p.pode_usar("pular"):
						p.pular()
					elif sorteio < 0.95:
						p.escolher(p.indice_certa())
						p.confirmar()
					else:
						p.escolher(letra_errada(p))
						p.confirmar()
				Partida.SUSPENSE:
					p.revelar()
				Partida.ACERTOU:
					p.proxima()
				Partida.FIM:
					break
		igual(perfil.partidas.size(), partida_n + 1, "partida registrada")
		checar(perfil.assuntos_recentes.size() <= 10, "no máximo 10 partidas de assuntos")
	checar(repeticoes > 0, "a simulação deveria esgotar algum nível")
	checar(temas_repetidos < 20, "tema repetido demais: %d" % temas_repetidos)


func teste_ordem_ao_reabastecer() -> void:
	var perfil := Perfil.new()
	var vistas: Array = []
	for i in 45:
		vistas.append("V%02d" % i)
	perfil.filas["facil"] = ["F1", "F2"]
	perfil.vistas["facil"] = vistas.duplicate()
	Sorteio.reabastecer(perfil, "facil", rng(3))
	var fila: Array = perfil.filas["facil"]
	igual(fila.size(), 47, "tamanho da fila")
	igual(fila.slice(0, 2), ["F1", "F2"], "não vistas continuam na frente")
	var blocos: Array = [vistas.slice(0, 20), vistas.slice(20, 40), vistas.slice(40, 45)]
	var inicio := 2
	for bloco: Array in blocos:
		var parte := fila.slice(inicio, inicio + bloco.size())
		var a := parte.duplicate()
		var b := bloco.duplicate()
		a.sort()
		b.sort()
		igual(a, b, "bloco de 20 na ordem do mais antigo")
		inicio += bloco.size()
	checar(fila.slice(2, 22) != vistas.slice(0, 20), "bloco embaralhado")
	igual(perfil.vistas["facil"], [], "vistas esvaziadas")


func teste_regras_do_mais_rigido_ao_mais_solto() -> void:
	var lista: Array = []
	var dados := [
		["FAC-ESP-001", "esporte", "x"],
		["FAC-ESP-002", "esporte", "y"],
		["FAC-GEO-001", "geografia", "r"],
		["FAC-GEO-002", "geografia", "z"],
	]
	for d: Array in dados:
		lista.append({"id": d[0], "nivel": "facil", "tema": d[1], "assunto": d[2],
			"pergunta": d[0], "certa": "a", "erradas": ["b", "c", "d"]})
	var banco := Banco.de_lista(lista)
	var perfil := Perfil.new()
	perfil.filas["facil"] = ["FAC-ESP-001", "FAC-GEO-001", "FAC-ESP-002", "FAC-GEO-002"]
	perfil.vistas["facil"] = []
	perfil.assuntos_recentes = [["r"]]
	var info := {}
	var contexto := {"ids": [], "assuntos": ["x"], "tema_anterior": "esporte"}
	# Regra 1: tema diferente e assunto fora da partida e das recentes -> FAC-GEO-002
	igual(Sorteio.sortear(perfil, banco, "facil", contexto, rng(1), info), "FAC-GEO-002", "regra 1")
	igual(info["regra"], 1, "usou a regra 1")
	# Regra 2: sobra GEO-001, que é de assunto recente
	igual(Sorteio.sortear(perfil, banco, "facil", contexto, rng(1), info), "FAC-GEO-001", "regra 2")
	igual(info["regra"], 2, "usou a regra 2")
	# Regra 3: só sobra esporte com assunto livre
	igual(Sorteio.sortear(perfil, banco, "facil", contexto, rng(1), info), "FAC-ESP-002", "regra 3")
	igual(info["regra"], 3, "usou a regra 3")
	# Fila só com ESP-001 (assunto na partida): reabastece e tenta de novo
	var escolhido := Sorteio.sortear(perfil, banco, "facil", contexto, rng(1), info)
	checar(info["reabasteceu"], "reabasteceu")
	checar(escolhido != "FAC-ESP-001", "não pega assunto da partida se há outra")


func teste_ultimo_recurso() -> void:
	var lista: Array = []
	for i in 2:
		lista.append({"id": "FAC-ESP-00%d" % (i + 1), "nivel": "facil", "tema": "esporte",
			"assunto": "mesmo", "pergunta": "p%d" % i, "certa": "a",
			"erradas": ["b", "c", "d"]})
	var banco := Banco.de_lista(lista)
	var perfil := Perfil.new()
	perfil.filas["facil"] = ["FAC-ESP-002"]
	perfil.vistas["facil"] = ["FAC-ESP-001"]
	var info := {}
	var contexto := {"ids": ["FAC-ESP-001"], "assuntos": ["mesmo"], "tema_anterior": "esporte"}
	igual(Sorteio.sortear(perfil, banco, "facil", contexto, rng(1), info), "FAC-ESP-002",
		"pega a primeira que não apareceu nesta partida")
	igual(info["regra"], 4, "último recurso")


func teste_letra_da_certa() -> void:
	var gerador := rng(11)
	var historico: Array = []
	var sequencia: Array = []
	var contagem := [0, 0, 0, 0]
	for _i in 20000:
		var ordem := Sorteio.ordenar_alternativas(gerador, historico)
		var ordenada := ordem.duplicate()
		ordenada.sort()
		igual(ordenada, [0, 1, 2, 3], "ordem é uma permutação")
		var letra := ordem.find(0)
		contagem[letra] += 1
		sequencia.append(letra)
		historico.append(letra)
		if historico.size() > 2:
			historico.pop_front()
	for i in range(2, sequencia.size()):
		checar(not (sequencia[i] == sequencia[i - 1] and sequencia[i] == sequencia[i - 2]),
			"certa três vezes na mesma letra em %d" % i)
	for letra in 4:
		checar(contagem[letra] > 4500, "letra %d pouco usada: %d" % [letra, contagem[letra]])


func teste_mesma_semente_mesmo_resultado() -> void:
	var banco := banco_sintetico()
	var a := partida_ate(10, banco, rng(77))
	var b := partida_ate(10, banco, rng(77))
	igual(a.ids, b.ids, "mesma semente, mesmas perguntas")


## Com assunto vazio (as 616 atuais), o assunto não impede repetir. Depois de
## reabastecer, as perguntas desta partida voltam para a fila e não podem ser sorteadas.
func teste_assunto_vazio_nao_repete_na_partida() -> void:
	var lista: Array = []
	for i in 2:
		lista.append({"id": "FAC-ESP-00%d" % (i + 1), "nivel": "facil", "tema": "esporte",
			"assunto": "", "pergunta": "p%d" % i, "certa": "a", "erradas": ["b", "c", "d"]})
	var banco := Banco.de_lista(lista)
	for semente in 50:
		var perfil := Perfil.new()
		perfil.filas["facil"] = []
		perfil.vistas["facil"] = ["FAC-ESP-001", "FAC-ESP-002"]
		var contexto := {"ids": ["FAC-ESP-002"], "assuntos": [""], "tema_anterior": "esporte"}
		igual(Sorteio.sortear(perfil, banco, "facil", contexto, rng(semente)), "FAC-ESP-001",
			"não repete pergunta desta partida (semente %d)" % semente)
