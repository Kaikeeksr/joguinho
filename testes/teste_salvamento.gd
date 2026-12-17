extends Caso
## Salvar e continuar em cada estado, arquivo corrompido e perfis.


func _recarregar(p: Partida, pasta: String) -> Array:
	checar(p.perfil.salvar(pasta), "salvou o perfil")
	var perfil := Perfil.carregar(p.perfil.id, pasta)
	checar(perfil != null, "carregou o perfil")
	if perfil == null:
		return [null, null]
	var q := Partida.de_dict(perfil.partida_em_andamento, perfil, p.banco, rng(999))
	return [perfil, q]


func _mesma_partida(a: Partida, b: Partida, contexto: String) -> void:
	checar(b != null, "%s: partida restaurada" % contexto)
	if b == null:
		return
	igual(JSON.stringify(b.para_dict(), "", true), JSON.stringify(a.para_dict(), "", true),
		"%s: estado igual" % contexto)
	igual(b.textos(), a.textos(), "%s: mesma ordem de alternativas" % contexto)


func teste_continuar_em_cada_estado() -> void:
	var banco := banco_sintetico()
	var pasta := pasta("continuar")

	# perguntando, com escolha, ajuda usada, eliminadas e tempo corrido
	var p := partida_ate(4, banco, rng(1))
	p.iniciar_tempo()
	p.avancar_tempo(12.5)
	p.abrir_cartas()
	p.virar_carta(3)
	p.fechar_ajuda()
	p.pular()
	p.abrir_cartas()  # já usada: recusada
	p.iniciar_tempo()
	p.avancar_tempo(7.25)
	p.escolher(p.indice_certa())
	var r := _recarregar(p, pasta)
	_mesma_partida(p, r[1], "perguntando")
	igual(r[1].tempo_restante, 37.75, "tempo restante")
	checar(not r[1].tempo_rodando, "tempo espera as alternativas ao continuar")

	# ajuda aberta: cartas ainda não viradas
	p = partida_ate(2, banco, rng(2))
	p.abrir_cartas()
	r = _recarregar(p, pasta)
	_mesma_partida(p, r[1], "cartas abertas")
	igual(r[1].virar_carta(1).size(), int(Ajudas.ELIMINA[p.cartas[1]]), "vira depois de continuar")

	# ajuda aberta: placas
	p = partida_ate(3, banco, rng(3))
	p.abrir_placas()
	r = _recarregar(p, pasta)
	_mesma_partida(p, r[1], "placas")

	# confirmando parada
	p = partida_ate(5, banco, rng(4), 45, Partida.NORMAL)
	p.pedir_parada()
	r = _recarregar(p, pasta)
	_mesma_partida(p, r[1], "confirmando parada")

	# acertou
	p = partida_ate(6, banco, rng(5))
	p.escolher(p.indice_certa())
	p.confirmar()
	p.revelar()
	r = _recarregar(p, pasta)
	_mesma_partida(p, r[1], "acertou")
	checar(r[1].proxima(), "segue para a próxima")
	igual(r[1].numero, 7, "pergunta 7")

	# fim: nada para continuar
	p = partida_ate(3, banco, rng(6), 45, Partida.NORMAL)
	p.pedir_parada()
	p.confirmar_parada()
	r = _recarregar(p, pasta)
	checar(not r[0].tem_partida_salva(), "partida encerrada não fica salva")
	igual(r[0].partidas.size(), 1, "partida no histórico")


func teste_fechar_no_suspense_nao_desfaz_erro() -> void:
	var banco := banco_sintetico()
	var pasta := pasta("suspense")
	var p := partida_ate(8, banco, rng(7))
	p.escolher(letra_errada(p))
	p.confirmar()
	# fecha o jogo aqui, sem revelar
	var r := _recarregar(p, pasta)
	var perfil: Perfil = r[0]
	igual(perfil.partidas.size(), 1, "erro já está no histórico")
	igual(perfil.partidas[0]["motivo"], "errou", "motivo errou")
	igual(perfil.partidas[0]["valor"], 10000, "leva metade de 20 mil")
	_mesma_partida(p, r[1], "suspense com erro")
	var q: Partida = r[1]
	checar(q.revelar(), "ao continuar, revela")
	igual(q.estado, Partida.FIM, "e acaba")
	igual(perfil.partidas.size(), 1, "não registra duas vezes")
	checar(not perfil.tem_partida_salva(), "nada mais a continuar")

	# começar outra por cima de um suspense com erro também não desfaz
	p = partida_ate(3, banco, rng(8))
	p.escolher(letra_errada(p))
	p.confirmar()
	p.perfil.abandonar_partida()
	igual(p.perfil.partidas.size(), 1, "erro continua no histórico")
	igual(p.perfil.assuntos_recentes.size(), 1, "assuntos contados uma vez só")


func teste_suspense_com_acerto() -> void:
	var p := partida_ate(13, banco_sintetico(), rng(9))
	p.escolher(p.indice_certa())
	p.confirmar()
	var r := _recarregar(p, pasta("suspense_acerto"))
	_mesma_partida(p, r[1], "suspense com acerto")
	r[1].revelar()
	igual(r[1].estado, Partida.ACERTOU, "acertou depois de continuar")
	igual(r[1].acumulado, 200000, "acumulado da 13")


func teste_abandonar_partida() -> void:
	var p := partida_ate(5, banco_sintetico(), rng(10))
	var perfil := p.perfil
	var vistas: int = perfil.vistas["facil"].size()
	perfil.abandonar_partida()
	igual(perfil.partidas.size(), 0, "abandonada não entra no histórico")
	igual(perfil.temas, {}, "nem nas estatísticas")
	igual(perfil.vistas["facil"].size(), vistas, "perguntas continuam vistas")
	igual(perfil.assuntos_recentes.size(), 1, "assuntos entram nos recentes")
	igual(perfil.assuntos_recentes[0].size(), 5, "cinco assuntos")
	checar(not perfil.tem_partida_salva(), "sem partida salva")


func teste_estatisticas_por_tema() -> void:
	var p := partida_ate(1, banco_sintetico(), rng(11))
	p.pular()
	p.escolher(p.indice_certa())
	p.confirmar()
	p.revelar()
	p.proxima()
	p.escolher(letra_errada(p))
	p.confirmar()
	var respondidas := 0
	var certas := 0
	for tema: String in p.perfil.temas:
		respondidas += p.perfil.temas[tema]["respondidas"]
		certas += p.perfil.temas[tema]["certas"]
	igual(respondidas, 2, "pulada não conta")
	igual(certas, 1, "uma certa")


func teste_salva_a_cada_5_segundos() -> void:
	var p := partida_ate(1, banco_sintetico(), rng(12))
	var vezes := [0]
	p.ao_salvar = func() -> void: vezes[0] += 1
	p.iniciar_tempo()
	for _i in 60:
		p.avancar_tempo(0.25)
	igual(vezes[0], 3, "15 s de tempo, 3 salvamentos")


func teste_arquivo_corrompido_usa_bak() -> void:
	var pasta := pasta("corrompido")
	var caminho := pasta.path_join("x.json")
	checar(Arquivo.salvar_json(caminho, {"versao": 1, "valor": "primeiro"}), "salvar 1")
	checar(Arquivo.salvar_json(caminho, {"versao": 1, "valor": "segundo"}), "salvar 2")
	igual(Arquivo.carregar_json(caminho).get("valor"), "segundo", "lê o principal")
	checar(FileAccess.file_exists(caminho + ".bak"), "mantém o .bak")
	checar(not FileAccess.file_exists(caminho + ".tmp"), "não sobra temporário")

	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string("{\"versao\": 1, \"valor\": \"seg")
	f.close()
	igual(Arquivo.carregar_json(caminho).get("valor"), "primeiro", "corrompido: usa o .bak")

	f = FileAccess.open(caminho, FileAccess.WRITE)
	f.close()
	igual(Arquivo.carregar_json(caminho).get("valor"), "primeiro", "vazio: usa o .bak")

	DirAccess.remove_absolute(caminho)
	igual(Arquivo.carregar_json(caminho).get("valor"), "primeiro", "sumiu: usa o .bak")

	checar(not Arquivo.salvar_json(caminho, {"valor": 1}), "recusa arquivo sem versao")

	# Salvar por cima de um principal corrompido mantém o .bak bom.
	f = FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string("lixo")
	f.close()
	checar(Arquivo.salvar_json(caminho, {"versao": 1, "valor": "terceiro"}), "salvar 3")
	igual(Arquivo.carregar_json(caminho + ".bak").get("valor"), "primeiro", ".bak bom preservado")


func teste_perfil_corrompido_recuperado() -> void:
	var banco := banco_sintetico()
	var pasta := pasta("perfil_corrompido")
	var perfil := Perfil.criar("Ana", banco, rng(13), pasta)
	var p := Partida.new(perfil, banco, rng(14))
	p.ao_salvar = func() -> void: perfil.salvar(pasta)
	p.comecar()
	p.escolher(p.indice_certa())
	var f := FileAccess.open(Perfil.caminho(pasta, perfil.id), FileAccess.WRITE)
	f.store_string("lixo")
	f.close()
	var lido := Perfil.carregar(perfil.id, pasta)
	checar(lido != null, "perfil recuperado do .bak")
	igual(lido.nome, "Ana", "nome")
	igual(lido.partida_em_andamento.get("pergunta_id"), p.pergunta_id, "partida recuperada")


func teste_perfis() -> void:
	var banco := banco_sintetico()
	var pasta := pasta("perfis")
	var gerador := rng(15)
	var bia := Perfil.criar("Bia", banco, gerador, pasta)
	var ana := Perfil.criar("ana", banco, gerador, pasta, 7)
	checar(bia.id != ana.id, "ids diferentes")
	var lista := Perfil.listar(pasta)
	igual(lista.size(), 2, "dois perfis")
	igual(lista[0].nome, "ana", "ordem por nome")
	ana.nome = "Carla"
	ana.salvar(pasta)
	igual(Perfil.carregar(ana.id, pasta).nome, "Carla", "renomear")
	igual(Perfil.carregar(ana.id, pasta).avatar, 7, "avatar salvo")
	Perfil.apagar(bia.id, pasta)
	lista = Perfil.listar(pasta)
	igual(lista.size(), 1, "apagar")
	checar(not FileAccess.file_exists(Perfil.caminho(pasta, bia.id) + ".bak"), "apaga o .bak")
	var total := 0
	for nivel in Banco.NIVEIS:
		total += ana.filas[nivel].size()
	igual(total, banco.total(), "perfil novo com todas as perguntas na fila")


func teste_opcoes() -> void:
	var caminho := pasta("opcoes").path_join("opcoes.json")
	var o := Opcoes.carregar(caminho)
	igual(o.tempo, 45, "tempo padrão")
	checar(o.tubo, "tubo ligado por padrão")
	o.tempo = 30
	o.volume_trilha = 0.25
	o.ultimo_perfil = "abc"
	o.salvar(caminho)
	var lido := Opcoes.carregar(caminho)
	igual(lido.tempo, 30, "tempo salvo")
	igual(lido.volume_trilha, 0.25, "volume salvo")
	igual(lido.ultimo_perfil, "abc", "último perfil")


func teste_nova_partida_por_cima_conta_como_abandonada() -> void:
	var banco := banco_sintetico()
	var p := partida_ate(4, banco, rng(16))
	var perfil := p.perfil
	var assuntos: Array = p.assuntos.duplicate()
	var q := Partida.new(perfil, banco, rng(17))
	q.comecar()
	igual(perfil.partidas.size(), 0, "abandonada não entra no histórico")
	igual(perfil.assuntos_recentes.size(), 1, "assuntos da abandonada entram nos recentes")
	igual(perfil.assuntos_recentes[0], assuntos, "os assuntos certos")
	checar(not assuntos.has(q.pergunta().get("assunto")), "primeiro sorteio já evita esses assuntos")
	igual(perfil.partida_em_andamento.get("pergunta_id"), q.pergunta_id, "salva a nova")


func teste_continuar_modo_normal() -> void:
	var p := partida_ate(6, banco_sintetico(), rng(55), 45, Partida.NORMAL)
	var q: Partida = _recarregar(p, pasta("normal"))[1]
	igual(q.modo, Partida.NORMAL, "modo volta como normal")
	igual(q.total(), 10, "continua com 10 perguntas")
	igual(q.valendo(), 50000, "pergunta 6 do normal vale 50 mil")
