class_name TelaPerfis
extends Control
## Perfis: escolher, criar, renomear, trocar avatar e apagar com confirmação.

const COLUNAS_AVATAR := 8
const LADO_AVATAR := 76

var principal: Principal
var _caixa: VBoxContainer


func _init(p_principal: Principal) -> void:
	principal = p_principal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caixa = VBoxContainer.new()
	_caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caixa.offset_left = Tema.MARGEM
	_caixa.offset_right = -Tema.MARGEM
	_caixa.offset_top = 48
	_caixa.offset_bottom = -48
	_caixa.add_theme_constant_override("separation", 18)
	add_child(_caixa)
	var perfis := Perfil.listar()
	if perfis.is_empty():
		_formulario(null)
	else:
		_lista(perfis)


func _limpar(titulo: String) -> void:
	for c in _caixa.get_children():
		_caixa.remove_child(c)
		c.queue_free()
	var t := Tema.rotulo(titulo, 44, Tema.BRANCO, true)
	Tema.sombra_texto(t, 5)
	_caixa.add_child(t)


func _lista(perfis: Array) -> void:
	_limpar("Quem vai jogar?")
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_caixa.add_child(rolagem)
	var linhas := VBoxContainer.new()
	linhas.add_theme_constant_override("separation", 16)
	linhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(linhas)
	var primeiro: Button = null
	for p: Perfil in perfis:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 16)
		var av := Avatar.new(p.avatar, 60)
		linha.add_child(av)
		var nome := Tema.botao(p.nome, "tinta", Tema.TAM_ALTERNATIVA)
		nome.custom_minimum_size = Vector2(460, 60)
		nome.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nome.pressed.connect(_escolher.bind(p))
		linha.add_child(nome)
		var editar := Tema.botao("Editar", "branco")
		editar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		editar.pressed.connect(_formulario.bind(p))
		linha.add_child(editar)
		var apagar := Tema.botao("Apagar", "branco")
		apagar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		apagar.pressed.connect(_confirmar_apagar.bind(p))
		linha.add_child(apagar)
		linhas.add_child(linha)
		if primeiro == null:
			primeiro = nome
	var novo := Tema.botao("Novo perfil", "amarelo", Tema.TAM_ALTERNATIVA)
	novo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	novo.pressed.connect(_formulario.bind(null))
	_caixa.add_child(novo)
	if primeiro != null:
		primeiro.call_deferred("grab_focus")


func _escolher(p: Perfil) -> void:
	principal.usar_perfil(p)
	principal.ir_inicio()


func _confirmar_apagar(p: Perfil) -> void:
	_limpar("Apagar %s?" % p.nome)
	var t := Tema.rotulo("O histórico e a partida salva deste perfil serão perdidos.", Tema.TAM_TEXTO, Tema.BRANCO, false, true)
	_caixa.add_child(t)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 20)
	_caixa.add_child(botoes)
	var sim := Tema.botao("Apagar", "branco", Tema.TAM_ALTERNATIVA)
	sim.pressed.connect(func() -> void:
		Perfil.apagar(p.id)
		if principal.perfil != null and principal.perfil.id == p.id:
			principal.perfil = null
			principal.partida = null
			principal.opcoes.ultimo_perfil = ""
			principal.opcoes.salvar()
		_voltar_lista())
	botoes.add_child(sim)
	var nao := Tema.botao("Voltar", "tinta", Tema.TAM_ALTERNATIVA)
	nao.pressed.connect(_voltar_lista)
	botoes.add_child(nao)
	nao.call_deferred("grab_focus")


func _voltar_lista() -> void:
	var perfis := Perfil.listar()
	if perfis.is_empty():
		_formulario(null)
	else:
		_lista(perfis)


## Criar (p == null) ou editar nome e avatar.
func _formulario(p: Perfil) -> void:
	_limpar("Novo perfil" if p == null else "Editar perfil")
	var escolhido := [p.avatar if p != null else principal.rng.randi_range(0, Perfil.AVATARES - 1)]
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 20)
	_caixa.add_child(topo)
	var previa := Avatar.new(escolhido[0], 76)
	topo.add_child(previa)
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome"
	nome.max_length = 20
	nome.text = p.nome if p != null else ""
	nome.custom_minimum_size = Vector2(420, 60)
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nome.add_theme_font_override("font", Tema.fonte_texto())
	topo.add_child(nome)
	var salvar := Tema.botao("Salvar" if p != null else "Criar", "amarelo", Tema.TAM_ALTERNATIVA)
	salvar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(salvar)
	if p != null or not Perfil.listar().is_empty():
		var voltar := Tema.botao("Voltar", "branco", Tema.TAM_ALTERNATIVA)
		voltar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		voltar.pressed.connect(_voltar_lista)
		topo.add_child(voltar)

	_caixa.add_child(Tema.rotulo("Escolha o avatar", Tema.TAM_TEXTO))
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_caixa.add_child(rolagem)
	var grade := GridContainer.new()
	grade.columns = 12
	grade.add_theme_constant_override("h_separation", 14)
	grade.add_theme_constant_override("v_separation", 14)
	rolagem.add_child(grade)
	for i in Perfil.AVATARES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(LADO_AVATAR, LADO_AVATAR)
		b.icon = Tema.avatar(i)
		b.expand_icon = true
		b.tooltip_text = "Avatar %d" % (i + 1)
		var vazio := StyleBoxEmpty.new()
		var marcado := Tema.caixa(Tema.AMARELO, false, Color.TRANSPARENT, 0, 5, 5)
		b.add_theme_stylebox_override("normal", vazio)
		b.add_theme_stylebox_override("hover", Tema.caixa(Tema.BRANCO, false, Color.TRANSPARENT, 0, 5, 5))
		b.add_theme_stylebox_override("pressed", marcado)
		b.add_theme_stylebox_override("hover_pressed", marcado)
		b.add_theme_stylebox_override("focus", Tema.foco())
		b.toggle_mode = true
		b.button_pressed = i == escolhido[0]
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void:
			escolhido[0] = i
			previa.indice = i
			for outro: Button in grade.get_children():
				outro.set_pressed_no_signal(outro == b))
		grade.add_child(b)

	var criar := func() -> void:
		var texto := nome.text.strip_edges()
		if texto == "":
			nome.grab_focus()
			return
		if p == null:
			var novo := Perfil.criar(texto, principal.banco, principal.rng, Perfil.PASTA_PADRAO, escolhido[0])
			principal.usar_perfil(novo)
			principal.ir_inicio()
		else:
			p.nome = texto
			p.avatar = escolhido[0]
			p.salvar()
			if principal.perfil != null and principal.perfil.id == p.id:
				principal.perfil.nome = texto
				principal.perfil.avatar = escolhido[0]
			_voltar_lista()
	salvar.pressed.connect(criar)
	nome.text_submitted.connect(func(_t: String) -> void: criar.call())
	nome.call_deferred("grab_focus")


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_pressed() and not evento.is_echo() and evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		if principal.perfil != null:
			principal.ir_inicio()
		else:
			_voltar_lista()
