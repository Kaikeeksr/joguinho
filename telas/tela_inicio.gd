class_name TelaInicio
extends Control
## Início: tela cortada na diagonal. Nome do jogo no lado colorido, menu no lado tinta.

const CORTE_TOPO := 0.56
const CORTE_BASE := 0.44
const TAM_MENU := 30

var principal: Principal
var _menu: VBoxContainer


func _init(p_principal: Principal) -> void:
	principal = p_principal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

	var nome := VBoxContainer.new()
	nome.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	nome.offset_left = Tema.MARGEM + 16
	nome.offset_right = 600
	nome.alignment = BoxContainer.ALIGNMENT_CENTER
	nome.add_theme_constant_override("separation", -34)
	add_child(nome)
	for item: Array in [["Tudo", Tema.BRANCO], ["ou", Tema.AMARELO], ["Metade", Tema.BRANCO]]:
		var l := Tema.rotulo(item[0], Tema.TAM_TITULO, item[1], true)
		Tema.sombra_texto(l, 7)
		nome.add_child(l)

	# Perfil no canto superior esquerdo.
	var perfil := HBoxContainer.new()
	perfil.position = Vector2(Tema.MARGEM, 40)
	perfil.add_theme_constant_override("separation", 16)
	add_child(perfil)
	var av := Avatar.new(principal.perfil.avatar, 56)
	perfil.add_child(av)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 2)
	textos.add_child(Tema.rotulo(principal.perfil.nome, Tema.TAM_ALTERNATIVA))
	var trocar := Tema.botao("Trocar perfil", "tinta", Tema.TAM_PEQUENO)
	trocar.add_theme_stylebox_override("normal", Tema.caixa(Tema.TINTA, true, Color.TRANSPARENT, 0, 10, 4))
	trocar.add_theme_stylebox_override("hover", Tema.caixa(Tema.TINTA.lerp(Tema.BRANCO, 0.12), true, Color.TRANSPARENT, 0, 10, 4))
	trocar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	trocar.pressed.connect(principal.ir_perfis)
	textos.add_child(trocar)
	perfil.add_child(textos)

	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_menu.offset_left = -470
	_menu.offset_right = -Tema.MARGEM
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 14)
	add_child(_menu)
	_menu_principal()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * CORTE_TOPO, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * CORTE_BASE, h)]), Tema.TINTA)
	var sombra := PackedVector2Array([
		Vector2(w * CORTE_TOPO - 10, 0), Vector2(w * CORTE_TOPO, 0),
		Vector2(w * CORTE_BASE, h), Vector2(w * CORTE_BASE - 10, h)])
	draw_colored_polygon(sombra, Tema.SOMBRA)


func _limpar() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()


func _item(texto: String, acao: Callable, destaque: bool = false) -> Button:
	var b := Tema.botao(texto, "amarelo" if destaque else "tinta", TAM_MENU)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not destaque:
		b.add_theme_stylebox_override("normal", Tema.caixa(Tema.TINTA, false, Color.TRANSPARENT, 0, 20, 12))
		b.add_theme_stylebox_override("hover", Tema.caixa(Tema.TINTA.lerp(Tema.BRANCO, 0.14), false, Color.TRANSPARENT, 0, 20, 12))
	b.pressed.connect(acao)
	_menu.add_child(b)
	return b


func _texto(texto: String) -> void:
	var l := Tema.rotulo(texto, Tema.TAM_TEXTO, Tema.BRANCO, false, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	_menu.add_child(l)


func _menu_principal() -> void:
	_limpar()
	var primeiro: Button = null
	if principal.perfil.tem_partida_salva():
		primeiro = _item("Continuar", principal.continuar_partida, true)
	var nova := _item("Nova partida", _pedir_nova)
	if primeiro == null:
		primeiro = nova
	_item("Histórico", principal.ir_historico)
	_item("Opções", principal.ir_opcoes)
	_item("Sair", principal.sair)
	primeiro.call_deferred("grab_focus")


func _pedir_nova() -> void:
	if principal.perfil.tem_partida_salva():
		_limpar()
		_texto("Começar outra partida? A que está salva será perdida.")
		var sim := _item("Começar outra", _escolher_modo, true)
		_item("Voltar", _menu_principal)
		sim.call_deferred("grab_focus")
	else:
		_escolher_modo()


func _escolher_modo() -> void:
	_limpar()
	_texto("Escolha o modo.")
	var normal := _item("Normal: 10 perguntas", func() -> void: principal.nova_partida(Partida.NORMAL), true)
	_item("Difícil: 20 perguntas", func() -> void: principal.nova_partida(Partida.DIFICIL), true)
	_item("Voltar", _menu_principal)
	normal.call_deferred("grab_focus")


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_pressed() and not evento.is_echo() and evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_menu_principal()
