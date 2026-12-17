class_name Principal
extends Control
## Raiz do jogo: guarda banco, opções e perfil atual, e troca as telas.

var banco: Banco
var opcoes: Opcoes
var perfil: Perfil
var partida: Partida
var rng := RandomNumberGenerator.new()

var fundo: Fundo
var _tela: Control
var _sobreposta: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.tema_base()
	get_tree().set_auto_accept_quit(false)
	rng.randomize()
	fundo = Fundo.new()
	add_child(fundo)
	banco = Banco.carregar()
	opcoes = Opcoes.carregar()
	Som.definir_volumes(opcoes.volume_trilha, opcoes.volume_efeitos)
	_aplicar_tela_cheia()
	if opcoes.ultimo_perfil != "":
		var p := Perfil.carregar(opcoes.ultimo_perfil)
		if p != null:
			usar_perfil(p, false)
	if perfil == null:
		ir_perfis()
	else:
		ir_inicio()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		sair()


func _input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo \
			and (evento as InputEventKey).keycode == KEY_F11:
		opcoes.tela_cheia = not opcoes.tela_cheia
		_aplicar_tela_cheia()
		opcoes.salvar()
		get_viewport().set_input_as_handled()


func _aplicar_tela_cheia() -> void:
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if opcoes.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)


func definir_tela_cheia(ligada: bool) -> void:
	opcoes.tela_cheia = ligada
	_aplicar_tela_cheia()
	opcoes.salvar()


# --- Perfil ---------------------------------------------------------------

func usar_perfil(p: Perfil, salvar_opcoes: bool = true) -> void:
	perfil = p
	Sorteio.sincronizar(perfil, banco, rng)
	perfil.salvar()
	opcoes.ultimo_perfil = perfil.id
	if salvar_opcoes:
		opcoes.salvar()
	partida = null


## A partida salva do perfil, pronta para continuar, ou null.
func partida_salva() -> Partida:
	if perfil == null or not perfil.tem_partida_salva():
		return null
	var p := Partida.de_dict(perfil.partida_em_andamento, perfil, banco, rng)
	if p == null:
		# Não dá para continuar (pergunta saiu do banco): conta como abandonada.
		perfil.abandonar_partida()
		perfil.salvar()
	return p


func salvar_perfil() -> void:
	if perfil == null:
		return
	# O tempo restante só vai para o perfil a cada 5 s; ao pausar, sair ou fechar,
	# grava o valor de agora. Partida ainda não começada (escada da 1) ou já
	# terminada não mexe na salva.
	if partida != null and partida.perfil == perfil and not partida.ids.is_empty() \
			and not partida.terminou():
		perfil.partida_em_andamento = partida.para_dict()
	perfil.salvar()


# --- Navegação ------------------------------------------------------------

func _trocar(nova: Control) -> void:
	fechar_sobreposta()
	if _tela != null:
		_tela.queue_free()
	_tela = nova
	add_child(nova)


func ir_inicio() -> void:
	Som.trilha("inicio")
	fundo.mudar(Tema.FACIL)
	_trocar(TelaInicio.new(self))


func ir_perfis() -> void:
	Som.trilha("inicio")
	fundo.mudar(Tema.FACIL)
	_trocar(TelaPerfis.new(self))


func ir_historico() -> void:
	fundo.mudar(Tema.FACIL)
	_trocar(TelaHistorico.new(self))


func ir_opcoes() -> void:
	fundo.mudar(Tema.FACIL)
	_trocar(TelaOpcoes.new(self, ir_inicio))


func abrir_opcoes_sobre(ao_voltar: Callable) -> void:
	fechar_sobreposta()
	_sobreposta = TelaOpcoes.new(self, func() -> void:
		fechar_sobreposta()
		ao_voltar.call())
	add_child(_sobreposta)


func fechar_sobreposta() -> void:
	if _sobreposta != null:
		_sobreposta.queue_free()
		_sobreposta = null


func nova_partida(modo: String) -> void:
	partida = Partida.new(perfil, banco, rng, opcoes.tempo, modo)
	partida.ao_salvar = salvar_perfil
	# A escada aparece antes da pergunta 1; a partida começa ao sair dela.
	ir_escada(1)


func continuar_partida() -> void:
	partida = partida_salva()
	if partida == null:
		ir_inicio()
		return
	partida.ao_salvar = salvar_perfil
	ir_jogo()


## Escada antes da pergunta `numero`.
func ir_escada(numero: int) -> void:
	var nivel := Partida.nivel_da(numero, partida.modo)
	Som.trilha(TelaJogo.trilha_do_nivel(nivel))
	if numero > 1:
		Som.efeito("mudar_nivel" if nivel != Partida.nivel_da(numero - 1, partida.modo) else "subir_escada")
	fundo.mudar(Tema.cor_nivel(Partida.nivel_da(numero, partida.modo)))
	_trocar(TelaEscada.new(self, numero))


## Sai da escada: começa a partida ou passa para a próxima pergunta.
func sair_da_escada(numero: int) -> void:
	if numero == 1 and partida.ids.is_empty():
		partida.comecar()
	elif partida.estado == Partida.ACERTOU:
		partida.proxima()
	ir_jogo()


func ir_jogo() -> void:
	fundo.mudar(Tema.cor_nivel(partida.nivel()))
	_trocar(TelaJogo.new(self))


func ir_resultado() -> void:
	Som.trilha("")
	if partida.motivo == "ganhou":
		Som.efeito("premio_maximo")
	fundo.mudar(Tema.MILHAO if partida.motivo == "ganhou" else Tema.cor_nivel(partida.nivel()))
	_trocar(TelaResultado.new(self))


func sair() -> void:
	salvar_perfil()
	opcoes.salvar()
	get_tree().quit()
