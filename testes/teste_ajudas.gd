extends Caso
## Limites de uso, bloqueio na 20, soma das placas e certa nunca eliminada.


func teste_limites_de_uso() -> void:
	var p := partida_ate(2, banco_sintetico(), rng(1))
	for i in 3:
		var anterior := p.pergunta_id
		checar(p.pular(), "pular %d" % (i + 1))
		checar(p.pergunta_id != anterior, "pular troca a pergunta")
		igual(p.nivel(), "facil", "pular mantém o nível")
		igual(p.numero, 2, "pular mantém a posição na escada")
	checar(not p.pular(), "quarto pulo recusado")

	checar(p.abrir_cartas(), "cartas")
	p.virar_carta(0)
	p.fechar_ajuda()
	checar(not p.abrir_cartas(), "segunda vez cartas recusada")
	checar(p.abrir_placas(), "placas")
	p.fechar_ajuda()
	checar(not p.abrir_placas(), "segunda vez placas recusada")
	checar(p.abrir_universitarios(), "universitários")
	p.fechar_ajuda()
	checar(not p.abrir_universitarios(), "segunda vez universitários recusada")


func teste_pular_reinicia_tempo() -> void:
	var p := partida_ate(1, banco_sintetico(), rng(2))
	p.iniciar_tempo()
	p.avancar_tempo(30.0)
	p.pular()
	igual(p.tempo_restante, 45.0, "tempo volta ao total")
	checar(not p.tempo_rodando, "tempo espera as alternativas aparecerem")


func teste_bloqueio_na_20() -> void:
	var p := partida_ate(20, banco_sintetico(), rng(3))
	for ajuda: String in Ajudas.USOS:
		checar(not p.pode_usar(ajuda), "%s bloqueada na 20" % ajuda)
	checar(not p.pular(), "pular recusado na 20")
	checar(not p.abrir_cartas(), "cartas recusadas na 20")
	checar(not p.abrir_placas(), "placas recusadas na 20")
	checar(not p.abrir_universitarios(), "universitários recusados na 20")


func teste_ajudas_so_durante_a_pergunta() -> void:
	var p := partida_ate(3, banco_sintetico(), rng(4), 45, Partida.NORMAL)
	p.pedir_parada()
	checar(not p.abrir_placas(), "sem ajuda durante a confirmação de parar")
	p.cancelar_parada()
	p.abrir_placas()
	checar(not p.abrir_universitarios(), "uma ajuda por vez")


func teste_soma_das_placas() -> void:
	var gerador := rng(5)
	var conjuntos: Array = [[], [1], [2, 3], [1, 2], [1, 2, 3]]
	for nivel: String in ["facil", "medio", "dificil"]:
		var base: int = Ajudas.PLACAS_CERTA[nivel]
		for certa in 4:
			for c: Array in conjuntos:
				var eliminadas: Array = []
				for x: int in c:
					eliminadas.append((certa + x) % 4)
				for _i in 300:
					var votos := Ajudas.placas(gerador, nivel, certa, eliminadas)
					var soma := 0
					for letra in 4:
						if eliminadas.has(letra):
							igual(votos[letra], -1, "eliminada sem voto")
						else:
							checar(votos[letra] >= 0, "voto negativo")
							soma += votos[letra]
					igual(soma, 100, "soma das placas")
					if eliminadas.size() == 3:
						igual(votos[certa], 100, "só a certa restou")
					else:
						checar(absi(votos[certa] - base) <= Ajudas.PLACAS_VARIACAO,
							"votos na certa fora da faixa: %d" % votos[certa])


func teste_cartas_nunca_eliminam_a_certa() -> void:
	var gerador := rng(6)
	for _i in 2000:
		var cartas := Ajudas.embaralhar_cartas(gerador)
		igual(cartas.size(), 4, "quatro cartas")
		for nome: String in Ajudas.CARTAS:
			checar(cartas.has(nome), "carta %s presente" % nome)
		var certa := gerador.randi_range(0, 3)
		var pos := gerador.randi_range(0, 3)
		var elim := Ajudas.eliminar(gerador, Ajudas.ELIMINA[cartas[pos]], certa, [])
		igual(elim.size(), int(Ajudas.ELIMINA[cartas[pos]]), "quantidade eliminada")
		checar(not elim.has(certa), "certa eliminada")


func teste_cartas_na_partida() -> void:
	var banco := banco_sintetico()
	for semente in 200:
		var p := partida_ate(1, banco, rng(1000 + semente))
		p.iniciar_tempo()
		p.escolher(letra_errada(p))
		var escolhida := p.escolhida
		p.abrir_cartas()
		checar(not p.fechar_ajuda(), "não fecha as cartas sem virar uma")
		var antes := p.tempo_restante
		p.avancar_tempo(10.0)
		igual(p.tempo_restante, antes, "tempo pausado nas cartas")
		var pos := semente % 4
		var elim := p.virar_carta(pos)
		igual(elim.size(), int(Ajudas.ELIMINA[p.cartas[pos]]), "eliminadas pela carta")
		checar(not p.eliminadas.has(p.indice_certa()), "certa nunca eliminada")
		if elim.has(escolhida):
			igual(p.escolhida, -1, "escolha eliminada é desfeita")
		else:
			igual(p.escolhida, escolhida, "escolha mantida")
		checar(p.virar_carta((pos + 1) % 4).is_empty(), "só vira uma carta")
		checar(p.fechar_ajuda(), "fecha depois de virar")
		for letra: int in p.eliminadas:
			checar(not p.escolher(letra), "eliminada não pode ser escolhida")


func teste_universitarios() -> void:
	var gerador := rng(7)
	for nivel: String in ["facil", "medio", "dificil"]:
		var acertos := 0
		var total := 0
		for _i in 3000:
			var certa := gerador.randi_range(0, 3)
			var eliminadas: Array = [(certa + 1) % 4]
			var palpites := Ajudas.universitarios(gerador, nivel, certa, eliminadas)
			igual(palpites.size(), 3, "três palpites")
			for palpite: int in palpites:
				checar(not eliminadas.has(palpite), "palpite em eliminada")
				total += 1
				if palpite == certa:
					acertos += 1
		var taxa := float(acertos) / total
		var esperado: float = Ajudas.UNIVERSITARIOS_CERTA[nivel]
		checar(absf(taxa - esperado) < 0.03, "taxa de acerto %s: %.3f" % [nivel, taxa])
	var so_certa := Ajudas.universitarios(gerador, "dificil", 2, [0, 1, 3])
	igual(so_certa, [2, 2, 2], "só a certa restou")


func teste_tempo_pausa_nas_ajudas() -> void:
	var p := partida_ate(2, banco_sintetico(), rng(8))
	p.iniciar_tempo()
	p.avancar_tempo(5.0)
	p.abrir_placas()
	p.avancar_tempo(20.0)
	igual(p.tempo_restante, 40.0, "placas pausam o tempo")
	p.fechar_ajuda()
	p.avancar_tempo(5.0)
	igual(p.tempo_restante, 35.0, "volta a correr depois")
	p.abrir_universitarios()
	p.avancar_tempo(20.0)
	igual(p.tempo_restante, 35.0, "universitários pausam o tempo")
