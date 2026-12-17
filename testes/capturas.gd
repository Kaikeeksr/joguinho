extends SceneTree
## Joga uma partida por script e salva capturas das telas.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://testes/capturas.gd -- <pasta> [LxA]

var pasta := "/tmp/capturas"
var principal: Principal


func _initialize() -> void:
	OS.low_processor_usage_mode = false  # as capturas precisam de quadros contínuos
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		var t := args[1].split("x")
		root.size = Vector2i(int(t[0]), int(t[1]))
		DisplayServer.window_set_size(root.size)
	DirAccess.make_dir_recursive_absolute(pasta)
	_rodar.call_deferred()


func _foto(nome: String, espera: float = 0.9) -> void:
	await create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("captura ", nome)


func _tela() -> Node:
	return principal.get_child(principal.get_child_count() - 1)


func _rodar() -> void:
	# Começa do zero: sem perfis e sem opções.
	for p: Perfil in Perfil.listar():
		Perfil.apagar(p.id)
	Arquivo.apagar(Opcoes.CAMINHO_PADRAO)

	principal = (load("res://telas/principal.tscn") as PackedScene).instantiate()
	root.add_child(principal)
	await _foto("01-perfis")

	var perfil := Perfil.criar("Kaike", principal.banco, principal.rng, Perfil.PASTA_PADRAO, 5)
	principal.usar_perfil(perfil)
	principal.ir_inicio()
	await _foto("02-inicio")

	principal.nova_partida(Partida.DIFICIL)
	await _foto("03-escada-antes-da-1")
	principal.sair_da_escada(1)
	_trocar_pela_mais_longa()
	await _foto("04-jogo-facil")

	var jogo: TelaJogo = _tela()
	jogo._escolher(principal.partida.indice_certa())
	await _foto("05-escolhida", 0.3)
	jogo._usar_ajuda("placas")
	await _foto("06-placas", 1.2)
	jogo._voltar_da_ajuda()
	jogo._usar_ajuda("cartas")
	await _foto("07-cartas", 0.5)
	(_tela() as TelaJogo)._virar_carta(1, Button.new())
	await _foto("08-carta-virada", 0.8)
	jogo._voltar_da_ajuda()
	jogo._usar_ajuda("universitarios")
	await _foto("09-universitarios", 1.8)
	jogo._voltar_da_ajuda()
	jogo._escolher(principal.partida.indice_certa())
	jogo._confirmar_resposta()
	await _foto("10-suspense", 0.4)
	await _foto("11-acertou", 1.4)
	jogo._avancar_tela()
	await _foto("12-escada-subindo", 1.0)

	# Avança direto até os outros níveis.
	for alvo: int in [7, 14, 20]:
		var p := principal.partida
		while p.numero < alvo:
			if p.estado != Partida.ACERTOU:
				p.escolher(p.indice_certa())
				p.confirmar()
				p.revelar()
			p.proxima()
		principal.ir_jogo()
		await _foto("13-jogo-%s" % p.nivel())

	var p20 := principal.partida
	(_tela() as TelaJogo)._escolher((p20.indice_certa() + 1) % 4)
	(_tela() as TelaJogo)._confirmar_resposta()
	await _foto("14-erro-no-milhao", 5.0)
	(_tela() as TelaJogo)._avancar_tela()
	await _foto("15-resultado")

	# Modo normal: Parar.
	principal.nova_partida(Partida.NORMAL)
	principal.sair_da_escada(1)
	var pn := principal.partida
	pn.escolher(pn.indice_certa())
	pn.confirmar()
	pn.revelar()
	pn.proxima()
	principal.ir_jogo()
	await _foto("16-normal", 3.0)
	(_tela() as TelaJogo)._abrir_menu()
	await _foto("16b-pausa", 0.3)
	(_tela() as TelaJogo)._fechar_menu()
	(_tela() as TelaJogo)._mostrar_parar_info(true)
	await _foto("17-parar-info", 0.2)
	(_tela() as TelaJogo)._pedir_parada()
	await _foto("18-parar-confirmar", 0.5)
	(_tela() as TelaJogo)._confirmar_parada()
	await _foto("19-resultado-parou")

	principal.nova_partida(Partida.NORMAL)
	principal.sair_da_escada(1)
	var pg := principal.partida
	while not pg.ultima():
		pg.escolher(pg.indice_certa())
		pg.confirmar()
		pg.revelar()
		pg.proxima()
	pg.escolher(pg.indice_certa())
	pg.confirmar()
	pg.revelar()
	principal.ir_resultado()
	await _foto("20-ganhou", 1.2)

	principal.ir_historico()
	await _foto("21-historico")
	principal.ir_opcoes()
	await _foto("22-opcoes")
	principal.ir_inicio()
	await _foto("23-inicio-com-historico")
	principal.ir_perfis()
	await _foto("24-perfis-lista")
	(_tela() as TelaPerfis)._formulario(null)
	await _foto("25-novo-perfil")
	await _fluxos()
	quit()


## Fluxos que já deram bug: confere o estado e falha com mensagem clara.
func _fluxos() -> void:
	principal.usar_perfil(Perfil.listar()[0])
	principal.nova_partida(Partida.DIFICIL)
	principal.sair_da_escada(1)
	await create_timer(1.0).timeout
	var jogo: TelaJogo = _tela()
	# Pular não pode deixar as outras ajudas desligadas depois da entrada.
	jogo._usar_ajuda("pular")
	await create_timer(1.0).timeout
	_conferir(not jogo._botoes_ajuda["cartas"].disabled, "ajudas ligadas depois de Pular")
	# Escolha sem confirmar: o tempo gravado ao sair é o de agora e o Confirmar volta.
	jogo._escolher(1)
	await create_timer(1.5).timeout
	jogo._abrir_menu()
	_conferir(not jogo._pergunta.visible and not jogo._faixas[0].visible, "pausa esconde a pergunta")
	_conferir(is_equal_approx(float(principal.perfil.partida_em_andamento["tempo_restante"]),
		principal.partida.tempo_restante), "pausa grava o tempo de agora")
	principal.ir_inicio()
	await create_timer(0.2).timeout
	principal.continuar_partida()
	await create_timer(1.2).timeout
	jogo = _tela()
	_conferir(jogo._confirmar.visible, "Confirmar visível ao continuar com escolha")
	# Cartas ainda não viradas: Esc abre o menu; fechar volta o foco ao painel.
	jogo._usar_ajuda("cartas")
	await create_timer(0.4).timeout
	jogo._esc()
	_conferir(jogo._menu != null, "Esc nas cartas fechadas abre o menu")
	await _foto("26-pausa-nas-cartas", 0.3)
	jogo._esc()
	await create_timer(0.1).timeout
	_conferir(jogo._menu == null and jogo._painel.visible, "fechar o menu volta às cartas")
	_conferir(jogo._painel.is_ancestor_of(root.gui_get_focus_owner()), "foco no painel das cartas")
	# Voltar da ajuda durante o giro da carta não reabre o painel.
	jogo._virar_carta(0, Button.new())
	jogo._voltar_da_ajuda()
	await create_timer(0.5).timeout
	_conferir(not jogo._painel.visible and principal.partida.estado == Partida.PERGUNTANDO,
		"painel fechado depois do giro")
	# Apagar o perfil atual não deixa partida solta.
	var id := principal.perfil.id
	principal.ir_perfis()
	await create_timer(0.1).timeout
	var tela_perfis: TelaPerfis = _tela()
	tela_perfis._confirmar_apagar(principal.perfil)
	for b: Button in tela_perfis.find_children("*", "Button", true, false):
		if b.text == "Apagar":
			b.pressed.emit()
	principal.salvar_perfil()
	_conferir(principal.partida == null and Perfil.carregar(id) == null,
		"perfil atual apagado continua apagado")


func _conferir(ok: bool, o_que: String) -> void:
	print(("ok    " if ok else "FALHOU ") + o_que)


## Troca a pergunta atual pela mais longa do nível (para conferir o encaixe).
func _trocar_pela_mais_longa() -> void:
	var p := principal.partida
	var maior := ""
	var maior_alt := 0
	for id: String in principal.banco.ids_do_nivel(p.nivel()):
		var q := principal.banco.pergunta(id)
		var tam := str(q["pergunta"]).length()
		if tam > maior_alt:
			maior_alt = tam
			maior = id
	p.pergunta_id = maior
	principal.ir_jogo()
