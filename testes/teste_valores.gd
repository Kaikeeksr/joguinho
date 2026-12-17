extends Caso
## Valor levado ao errar, parar, esgotar o tempo e ganhar, em cada uma das 20 perguntas.

# Escada copiada do CLAUDE.md, separada da tabela do núcleo de propósito.
const ESCADA: Array[int] = [
	1000, 2000, 3000, 4000, 5000, 10000, 20000, 30000, 40000, 50000,
	100000, 150000, 200000, 250000, 300000, 400000, 500000, 600000, 800000, 1000000,
]
const NIVEIS: Array[String] = [
	"facil", "facil", "facil", "facil", "facil", "facil",
	"medio", "medio", "medio", "medio", "medio", "medio", "medio",
	"dificil", "dificil", "dificil", "dificil", "dificil", "dificil",
	"milhao",
]


func _acumulado_antes(n: int) -> int:
	return 0 if n == 1 else ESCADA[n - 2]


func teste_escada_e_niveis() -> void:
	for n in range(1, 21):
		igual(Partida.premio(n), ESCADA[n - 1], "prêmio da %d" % n)
		igual(Partida.nivel_da(n), NIVEIS[n - 1], "nível da %d" % n)


func teste_errar_em_cada_pergunta() -> void:
	var banco := banco_sintetico()
	for n in range(1, 21):
		var p := partida_ate(n, banco, rng(n))
		igual(p.acumulado, _acumulado_antes(n), "acumulado antes da %d" % n)
		var esperado := 0 if n == 20 else _acumulado_antes(n) / 2
		igual(p.valor_errando(), esperado, "valor mostrado ao errar na %d" % n)
		p.escolher(letra_errada(p))
		checar(p.confirmar(), "confirmar na %d" % n)
		igual(p.estado, Partida.SUSPENSE, "suspense na %d" % n)
		igual(p.valor_final, esperado, "valor ao errar na %d" % n)
		igual(p.motivo, "errou", "motivo ao errar na %d" % n)
		p.revelar()
		igual(p.estado, Partida.FIM, "fim ao errar na %d" % n)
		var ultima: Dictionary = p.perfil.partidas.back()
		igual(ultima["valor"], esperado, "histórico ao errar na %d" % n)
		igual(ultima["pergunta"], n, "pergunta no histórico na %d" % n)


func teste_esgotar_tempo_em_cada_pergunta() -> void:
	var banco := banco_sintetico()
	for n in range(1, 21):
		var p := partida_ate(n, banco, rng(100 + n))
		p.escolher(letra_errada(p))  # escolher sem confirmar não salva do tempo
		p.avancar_tempo(10.0)
		igual(p.estado, Partida.PERGUNTANDO, "tempo só corre depois de iniciar, na %d" % n)
		p.iniciar_tempo()
		p.avancar_tempo(44.9)
		igual(p.estado, Partida.PERGUNTANDO, "ainda há tempo na %d" % n)
		p.avancar_tempo(0.2)
		var esperado := 0 if n == 20 else _acumulado_antes(n) / 2
		igual(p.estado, Partida.FIM, "fim por tempo na %d" % n)
		igual(p.motivo, "tempo", "motivo tempo na %d" % n)
		igual(p.valor_final, esperado, "valor ao esgotar na %d" % n)


func teste_parar_em_cada_pergunta() -> void:
	var banco := banco_sintetico()
	for n in range(1, 11):
		var p := partida_ate(n, banco, rng(200 + n), 45, Partida.NORMAL)
		if n == 1:
			checar(not p.pode_parar(), "não pode parar na 1")
			checar(not p.pedir_parada(), "pedir parada recusado na 1")
			continue
		igual(p.valor_parando(), Partida.premio(n - 1, Partida.NORMAL), "valor mostrado ao parar na %d" % n)
		checar(p.pedir_parada(), "pedir parada na %d" % n)
		igual(p.estado, Partida.CONFIRMANDO_PARADA, "confirmação de parada na %d" % n)
		checar(p.cancelar_parada(), "cancelar parada na %d" % n)
		igual(p.estado, Partida.PERGUNTANDO, "voltou a perguntar na %d" % n)
		p.pedir_parada()
		checar(p.confirmar_parada(), "confirmar parada na %d" % n)
		igual(p.motivo, "parou", "motivo parou na %d" % n)
		igual(p.valor_final, Partida.premio(n - 1, Partida.NORMAL), "valor ao parar na %d" % n)


func teste_tempo_corre_na_confirmacao_de_parar() -> void:
	var p := partida_ate(3, banco_sintetico(), rng(7), 45, Partida.NORMAL)
	p.iniciar_tempo()
	p.pedir_parada()
	p.avancar_tempo(46.0)
	igual(p.motivo, "tempo", "tempo esgota durante a confirmação de parar")


func teste_tempo_desligado() -> void:
	var p := partida_ate(2, banco_sintetico(), rng(8), 0)
	p.iniciar_tempo()
	p.avancar_tempo(1000.0)
	igual(p.estado, Partida.PERGUNTANDO, "sem tempo, nada acaba")


func teste_ganhar() -> void:
	var p := partida_ate(20, banco_sintetico(), rng(9))
	igual(p.nivel(), "milhao", "a 20 é do nível milhão")
	p.escolher(p.indice_certa())
	p.confirmar()
	igual(p.motivo, "ganhou", "motivo ganhou")
	igual(p.valor_final, 1000000, "leva 1 milhão")
	p.revelar()
	igual(p.estado, Partida.FIM, "acertar a 20 encerra")


func teste_trocar_antes_de_confirmar() -> void:
	var p := partida_ate(1, banco_sintetico(), rng(10))
	checar(not p.confirmar(), "não confirma sem escolher")
	p.escolher(letra_errada(p))
	p.escolher(p.indice_certa())
	p.confirmar()
	checar(p.resposta_certa, "vale a última escolha")
	p.revelar()
	igual(p.estado, Partida.ACERTOU, "acertou")
	igual(p.acumulado, 1000, "acumulado após a 1")


func teste_modo_normal_escada() -> void:
	var esperados := [1000, 3000, 5000, 10000, 30000, 50000, 100000, 250000, 500000, 1000000]
	var niveis := ["facil", "facil", "facil", "facil", "medio", "medio", "medio",
		"dificil", "dificil", "milhao"]
	igual(Partida.total_de(Partida.NORMAL), 10, "normal tem 10 perguntas")
	for n in range(1, 11):
		igual(Partida.premio(n, Partida.NORMAL), esperados[n - 1], "prêmio normal %d" % n)
		igual(Partida.nivel_da(n, Partida.NORMAL), niveis[n - 1], "nível normal %d" % n)


func teste_modo_normal_errar_e_ganhar() -> void:
	for n in range(1, 11):
		var p := partida_ate(n, banco_sintetico(), rng(30 + n), 45, Partida.NORMAL)
		igual(p.nivel(), Partida.nivel_da(n, Partida.NORMAL), "nível da partida normal %d" % n)
		var acc := 0 if n == 1 else Partida.premio(n - 1, Partida.NORMAL)
		p.escolher(letra_errada(p))
		p.confirmar()
		var esperado := 0 if n == 10 else acc / 2
		igual(p.valor_final, esperado, "normal: errar na %d" % n)
	var g := partida_ate(10, banco_sintetico(), rng(77), 45, Partida.NORMAL)
	checar(g.ultima(), "a 10 é a última no normal")
	g.escolher(g.indice_certa())
	g.confirmar()
	igual(g.valor_final, 1000000, "normal: acertar a 10 leva 1 milhão")
	g.revelar()
	igual(g.estado, Partida.FIM, "normal: acertar a 10 encerra")
	igual(g.perfil.partidas[-1].get("modo", ""), Partida.NORMAL, "histórico guarda o modo")


func teste_dificil_nao_tem_parar() -> void:
	for n in [1, 2, 10, 20]:
		var p := partida_ate(n, banco_sintetico(), rng(400 + n))
		checar(not p.pode_parar(), "difícil: não pode parar na %d" % n)
		checar(not p.pedir_parada(), "difícil: pedir parada recusado na %d" % n)
		igual(p.estado, Partida.PERGUNTANDO, "difícil: segue perguntando na %d" % n)
