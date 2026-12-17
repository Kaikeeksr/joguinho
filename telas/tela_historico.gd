class_name TelaHistorico
extends Control
## Histórico do perfil: melhor prêmio, partidas, acerto por tema e as 10 últimas.

const NOMES_TEMAS := {
	"esporte": "Esporte", "geografia": "Geografia", "historia": "História", "musica": "Música",
	"gerais": "Conhecimentos gerais", "ciencia": "Ciência e natureza", "cinema": "Cinema e TV",
	"lingua": "Língua e literatura",
}
const MOTIVOS := {"errou": "errou", "tempo": "tempo acabou", "parou": "parou", "ganhou": "ganhou"}

var principal: Principal


func _init(p_principal: Principal) -> void:
	principal = p_principal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var perfil := principal.perfil
	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = Tema.MARGEM
	caixa.offset_right = -Tema.MARGEM
	caixa.offset_top = 48
	caixa.offset_bottom = -48
	caixa.add_theme_constant_override("separation", 18)
	add_child(caixa)

	var titulo := Tema.rotulo("Histórico de " + perfil.nome, 44, Tema.BRANCO, true)
	Tema.sombra_texto(titulo, 5)
	caixa.add_child(titulo)

	var resumo := HBoxContainer.new()
	resumo.add_theme_constant_override("separation", 48)
	caixa.add_child(resumo)
	resumo.add_child(_numero("Melhor prêmio", Tema.dinheiro(perfil.melhor_premio())))
	resumo.add_child(_numero("Partidas", str(perfil.partidas.size())))

	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 48)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(colunas)

	var temas := VBoxContainer.new()
	temas.add_theme_constant_override("separation", 6)
	temas.custom_minimum_size = Vector2(440, 0)
	temas.add_child(Tema.rotulo("Acerto por tema", Tema.TAM_ALTERNATIVA, Tema.AMARELO))
	var algum := false
	for tema: String in Banco.TEMAS:
		var e: Dictionary = perfil.temas.get(tema, {})
		var respondidas := int(e.get("respondidas", 0))
		if respondidas == 0:
			continue
		algum = true
		var pct := roundi(100.0 * int(e.get("certas", 0)) / respondidas)
		temas.add_child(Tema.rotulo("%s: %d%% (%d de %d)" % [NOMES_TEMAS.get(tema, tema), pct,
			int(e.get("certas", 0)), respondidas], Tema.TAM_TEXTO, Tema.BRANCO, false, true))
	if not algum:
		temas.add_child(Tema.rotulo("Nenhuma pergunta respondida ainda.", Tema.TAM_TEXTO, Tema.BRANCO, false, true))
	colunas.add_child(temas)

	var ultimas := VBoxContainer.new()
	ultimas.add_theme_constant_override("separation", 6)
	ultimas.add_child(Tema.rotulo("Últimas partidas", Tema.TAM_ALTERNATIVA, Tema.AMARELO))
	var lista := perfil.ultimas_partidas(10)
	lista.reverse()
	for p: Dictionary in lista:
		var data := str(p.get("data", "")).substr(0, 10).split("-")
		var quando := "%s/%s" % [data[2], data[1]] if data.size() == 3 else ""
		var modo := "normal" if p.get("modo", "") == Partida.NORMAL else "difícil"
		ultimas.add_child(Tema.rotulo("%s  %s, pergunta %d, %s: %s" % [quando, modo, int(p["pergunta"]),
			MOTIVOS.get(p["motivo"], ""), Tema.dinheiro(int(p["valor"]))], Tema.TAM_PEQUENO, Tema.BRANCO, false, true))
	if lista.is_empty():
		ultimas.add_child(Tema.rotulo("Nenhuma partida ainda.", Tema.TAM_TEXTO, Tema.BRANCO, false, true))
	colunas.add_child(ultimas)

	var voltar := Tema.botao("Voltar", "branco", Tema.TAM_ALTERNATIVA)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	voltar.pressed.connect(principal.ir_inicio)
	caixa.add_child(voltar)
	voltar.call_deferred("grab_focus")


func _numero(rotulo: String, valor: String) -> Control:
	var v := VBoxContainer.new()
	v.add_child(Tema.rotulo(rotulo, Tema.TAM_TEXTO, Tema.BRANCO, false, true))
	var l := Tema.rotulo(valor, 40, Tema.AMARELO, true)
	Tema.sombra_texto(l, 4)
	v.add_child(l)
	return v


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_pressed() and not evento.is_echo() and evento.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		principal.ir_inicio()
