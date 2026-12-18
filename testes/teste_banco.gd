extends Caso
## Banco real e banco atualizado sem perder histórico.


func teste_banco_real_carrega() -> void:
	var banco := Banco.carregar()
	checar(banco != null, "banco carregou")
	if banco == null:
		return
	# As contagens exatas ficam com ferramentas/validar_banco.py; aqui, só coerência.
	checar(banco.total() >= 616, "pelo menos as 616 originais")
	var soma := 0
	for nivel in Banco.NIVEIS:
		var n := banco.ids_do_nivel(nivel).size()
		checar(n >= 20, "nível %s com perguntas para uma partida" % nivel)
		soma += n
	igual(soma, banco.total(), "todas as perguntas em algum nível")
	for id: String in banco.perguntas:
		checar(banco.pergunta(id)["assunto"] != "", "assunto preenchido: %s" % id)


func teste_partidas_com_banco_real() -> void:
	var banco := Banco.carregar()
	var gerador := rng(5)
	var perfil := perfil_novo(banco, gerador)
	for _n in 30:
		var p := Partida.new(perfil, banco, gerador)
		p.comecar()
		while p.numero < 20 or p.estado != Partida.FIM:
			if p.estado == Partida.FIM:
				break
			if p.estado == Partida.PERGUNTANDO:
				igual(p.textos().size(), 4, "quatro alternativas")
				p.escolher(p.indice_certa())
				p.confirmar()
			elif p.estado == Partida.SUSPENSE:
				p.revelar()
			elif p.estado == Partida.ACERTOU:
				p.proxima()
		igual(p.valor_final, 1000000, "chegou ao milhão")
		var unicos := {}
		for id: String in p.ids:
			unicos[id] = true
		igual(unicos.size(), p.ids.size(), "sem repetir na partida")


func teste_banco_atualizado_sem_perder_historico() -> void:
	var antigo := banco_sintetico({"facil": 40})
	var gerador := rng(21)
	var perfil := perfil_novo(antigo, gerador)
	for _n in 3:
		var p := Partida.new(perfil, antigo, gerador)
		p.comecar()
		for _i in 4:
			p.escolher(p.indice_certa())
			p.confirmar()
			p.revelar()
			p.proxima()
		p.escolher(letra_errada(p))
		p.confirmar()
	var historico := perfil.partidas.duplicate(true)
	var vistas_antes: Array = perfil.vistas["facil"].duplicate()
	var fila_antes: Array = perfil.filas["facil"].duplicate()

	# Novo banco: tira uma vista e uma da fila, e acrescenta 10 novas.
	var removida_vista: String = vistas_antes[1]
	var removida_fila: String = fila_antes[0]
	var lista: Array = []
	for id: String in antigo.perguntas:
		if id != removida_vista and id != removida_fila:
			lista.append(antigo.perguntas[id])
	var novos: Array = []
	for i in 10:
		var id := "FAC-CIE-%03d" % (900 + i)
		novos.append(id)
		lista.append({"id": id, "nivel": "facil", "tema": "ciencia", "assunto": "novo-%d" % i,
			"pergunta": "nova %d" % i, "certa": "a", "erradas": ["b", "c", "d"]})
	var novo := Banco.de_lista(lista)
	Sorteio.sincronizar(perfil, novo, gerador)

	var fila: Array = perfil.filas["facil"]
	var vistas: Array = perfil.vistas["facil"]
	checar(not fila.has(removida_fila) and not vistas.has(removida_vista), "removidas saíram")
	for id: String in novos:
		checar(fila.has(id), "nova %s entrou na fila" % id)
		checar(not vistas.has(id), "nova não está nas vistas")
	var esperado_vistas := vistas_antes.filter(func(x: String) -> bool: return x != removida_vista)
	igual(vistas, esperado_vistas, "vistas mantidas, na mesma ordem")
	var antigas_na_fila := fila.filter(func(x: String) -> bool: return not novos.has(x))
	var esperado_fila := fila_antes.filter(func(x: String) -> bool: return x != removida_fila)
	igual(antigas_na_fila, esperado_fila, "fila antiga mantém a ordem")
	igual(perfil.partidas, historico, "histórico intacto")
	var posicoes: Array = []
	for id: String in novos:
		posicoes.append(fila.find(id))
	posicoes.sort()
	checar(posicoes.back() - posicoes.front() > 10, "novas espalhadas pela fila")
	var total := fila.size() + vistas.size()
	igual(total, novo.ids_do_nivel("facil").size(), "nada sobra nem falta")


func teste_banco_ignora_invalidas() -> void:
	var banco := Banco.de_lista([
		{"id": "FAC-ESP-001", "nivel": "facil", "tema": "esporte", "pergunta": "a",
			"certa": "1", "erradas": ["2", "3", "4"]},
		{"id": "FAC-ESP-001", "nivel": "facil", "tema": "esporte", "pergunta": "b",
			"certa": "1", "erradas": ["2", "3", "4"]},
		{"id": "FAC-XXX-001", "nivel": "facil", "tema": "outro", "pergunta": "c",
			"certa": "1", "erradas": ["2", "3", "4"]},
		{"id": "FAC-ESP-002", "nivel": "facil", "tema": "esporte", "pergunta": "d",
			"certa": "1", "erradas": ["2", "3"]},
	])
	igual(banco.total(), 1, "só a válida entra")
