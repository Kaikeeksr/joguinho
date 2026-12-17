class_name Tema
## Cores, fontes, tamanhos e estilos do jogo. Nada disso fica solto nas telas.

const FACIL := Color("#00705F")
const MEDIO := Color("#B4380F")
const DIFICIL := Color("#4B1A7A")
const MILHAO := Color("#FFD23F")
const AMARELO := Color("#FFD23F")
const TINTA := Color("#1C1320")
const BRANCO := Color("#FFFFFF")
const SOMBRA := Color(0, 0, 0, 0.45)
const VERDE := Color("#1FA64A")  # acerto (pisca a alternativa)
const VERMELHO := Color("#D7263D")  # erro (pisca a alternativa) e naipes vermelhos
const SOMBRA_DESLOCAMENTO := Vector2(6, 6)
const VARREDURA := Color(0, 0, 0, 0.10)
const VARREDURA_ALTURA := 3
const VARREDURA_PASSO := 7

const LARGURA := 1280
const ALTURA := 720
const MARGEM := 64

const TAM_TITULO := 96
const TAM_PERGUNTA := 40
const TAM_PERGUNTA_MIN := 32
const TAM_ALTERNATIVA := 26
const TAM_TEXTO := 20
const TAM_PEQUENO := 18
const TAM_VALOR := 30
const TAM_CRONOMETRO := 34

const FAIXA_LARGURA := 740
const FAIXA_ALTURA := 60
const FAIXA_ESPACO := 12
const PAINEL_LARGURA := 340

## Suspense por nível, em segundos.
const SUSPENSE := {"facil": 1.2, "medio": 1.8, "dificil": 2.5, "milhao": 4.0}

const AVATAR_CAMINHO := "res://avatares/avatar_%02d.svg"

static var _titulo: Font
static var _texto: Font
static var _texto_normal: Font
static var _tema: Theme


static func fonte_titulo() -> Font:
	if _titulo == null:
		_titulo = load("res://fontes/BowlbyOne-Regular.ttf")
	return _titulo


## Archivo em peso 700 (perguntas, alternativas, botões).
static func fonte_texto() -> Font:
	if _texto == null:
		_texto = _archivo(700)
	return _texto


## Archivo em peso 500 (textos corridos).
static func fonte_normal() -> Font:
	if _texto_normal == null:
		_texto_normal = _archivo(500)
	return _texto_normal


static func _archivo(peso: int) -> Font:
	var base: FontFile = load("res://fontes/Archivo.ttf")
	var f := FontVariation.new()
	f.base_font = base
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	return f


static func cor_nivel(nivel: String) -> Color:
	match nivel:
		"medio":
			return MEDIO
		"dificil":
			return DIFICIL
		"milhao":
			return MILHAO
	return FACIL


static func cor_texto_nivel(nivel: String) -> Color:
	return TINTA if nivel == "milhao" else BRANCO


static func avatar(indice: int) -> Texture2D:
	return load(AVATAR_CAMINHO % (clampi(indice, 0, Perfil.AVATARES - 1) + 1))


## "R$ 1 mil", "R$ 2,5 mil", "R$ 1 milhão", "R$ 500", "R$ 0".
static func dinheiro(valor: int) -> String:
	if valor >= 1000000:
		var m := valor / 1000000.0
		var t := _numero(m)
		return "R$ %s %s" % [t, "milhão" if m < 2.0 else "milhões"]
	if valor >= 1000:
		return "R$ %s mil" % _numero(valor / 1000.0)
	return "R$ %d" % valor


static func _numero(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return ("%.1f" % v).replace(".", ",")


# --- Estilos --------------------------------------------------------------

## Caixa chapada com sombra dura deslocada.
static func caixa(cor: Color, sombra: bool = true, borda: Color = Color.TRANSPARENT,
		largura_borda: int = 0, margem_h: float = 20, margem_v: float = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.anti_aliasing = false
	s.content_margin_left = margem_h
	s.content_margin_right = margem_h
	s.content_margin_top = margem_v
	s.content_margin_bottom = margem_v
	if sombra:
		s.shadow_color = SOMBRA
		s.shadow_size = 1
		s.shadow_offset = SOMBRA_DESLOCAMENTO
	if largura_borda > 0:
		s.border_color = borda
		s.set_border_width_all(largura_borda)
	return s


## Contorno de foco do teclado: sempre visível, em amarelo.
static func foco() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.anti_aliasing = false
	s.border_color = AMARELO
	s.set_border_width_all(4)
	s.set_expand_margin_all(6)
	return s


## Botão nos três tipos: "tinta" (padrão), "branco" e "amarelo".
static func estilizar_botao(b: Button, tipo: String = "tinta", tamanho: int = TAM_TEXTO) -> void:
	var fundo := TINTA
	var texto := BRANCO
	if tipo == "branco":
		fundo = BRANCO
		texto = TINTA
	elif tipo == "amarelo":
		fundo = AMARELO
		texto = TINTA
	var normal := caixa(fundo, true, Color.TRANSPARENT, 0, 20, 12)
	var hover := caixa(fundo.lerp(BRANCO, 0.12) if tipo == "tinta" else fundo.darkened(0.06), true,
		Color.TRANSPARENT, 0, 20, 12)
	var apertado := caixa(fundo, false, Color.TRANSPARENT, 0, 20, 12)
	var desligado := caixa(Color(fundo, 0.35), false, Color.TRANSPARENT, 0, 20, 12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", apertado)
	b.add_theme_stylebox_override("hover_pressed", apertado)
	b.add_theme_stylebox_override("disabled", desligado)
	b.add_theme_stylebox_override("focus", foco())
	for nome in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color"]:
		b.add_theme_color_override(nome, texto)
	b.add_theme_color_override("font_disabled_color", Color(texto, 0.5))
	for nome in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color",
			"icon_hover_pressed_color"]:
		b.add_theme_color_override(nome, texto)
	b.add_theme_color_override("icon_disabled_color", Color(texto, 0.5))
	b.add_theme_font_override("font", fonte_texto())
	b.add_theme_font_size_override("font_size", tamanho)
	b.add_theme_constant_override("h_separation", 12)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func botao(texto: String, tipo: String = "tinta", tamanho: int = TAM_TEXTO) -> Button:
	var b := Button.new()
	b.text = texto
	estilizar_botao(b, tipo, tamanho)
	return b


static func rotulo(texto: String, tamanho: int = TAM_TEXTO, cor: Color = BRANCO,
		titulo: bool = false, normal: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	var f := fonte_titulo() if titulo else (fonte_normal() if normal else fonte_texto())
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


## Sombra dura de texto (nome do jogo, valores).
static func sombra_texto(l: Label, deslocamento: int = 5, cor: Color = TINTA) -> void:
	l.add_theme_color_override("font_shadow_color", cor)
	l.add_theme_constant_override("shadow_offset_x", deslocamento)
	l.add_theme_constant_override("shadow_offset_y", deslocamento)
	l.add_theme_constant_override("shadow_outline_size", 0)


## Tema base aplicado na raiz: fonte, cores e foco.
static func tema_base() -> Theme:
	if _tema != null:
		return _tema
	_tema = Theme.new()
	_tema.default_font = fonte_texto()
	_tema.default_font_size = TAM_TEXTO
	_tema.set_color("font_color", "Label", BRANCO)
	var linha := caixa(TINTA, false, BRANCO, 3, 14, 10)
	_tema.set_stylebox("normal", "LineEdit", linha)
	_tema.set_stylebox("focus", "LineEdit", foco())
	_tema.set_color("font_color", "LineEdit", BRANCO)
	_tema.set_color("caret_color", "LineEdit", AMARELO)
	_tema.set_font_size("font_size", "LineEdit", 26)
	var trilho := caixa(Color(TINTA, 0.6), false, Color.TRANSPARENT, 0, 0, 0)
	_tema.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	_tema.set_stylebox("scroll", "VScrollBar", trilho)
	var garra := caixa(BRANCO, false, Color.TRANSPARENT, 0, 6, 6)
	_tema.set_stylebox("grabber", "VScrollBar", garra)
	_tema.set_stylebox("grabber_highlight", "VScrollBar", garra)
	_tema.set_stylebox("grabber_pressed", "VScrollBar", caixa(AMARELO, false, Color.TRANSPARENT, 0, 6, 6))
	# Slider de volume: trilho tinta com contorno branco, preenchido em amarelo, puxador quadrado.
	_tema.set_stylebox("slider", "HSlider", caixa(TINTA, false, BRANCO, 2, 0, 8))
	_tema.set_stylebox("grabber_area", "HSlider", caixa(AMARELO, false, Color.TRANSPARENT, 0, 0, 8))
	_tema.set_stylebox("grabber_area_highlight", "HSlider", caixa(AMARELO, false, Color.TRANSPARENT, 0, 0, 8))
	_tema.set_stylebox("focus", "HSlider", foco())
	var puxador := _quadrado(28, BRANCO, TINTA)
	_tema.set_icon("grabber", "HSlider", puxador)
	_tema.set_icon("grabber_highlight", "HSlider", _quadrado(28, AMARELO, TINTA))
	_tema.set_icon("grabber_disabled", "HSlider", puxador)
	return _tema


static func _quadrado(lado: int, cor: Color, borda: Color) -> Texture2D:
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	img.fill(borda)
	img.fill_rect(Rect2i(3, 3, lado - 6, lado - 6), cor)
	return ImageTexture.create_from_image(img)
