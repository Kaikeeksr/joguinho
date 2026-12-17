class_name Partida
extends RefCounted
## Máquina de estados de uma partida. Não conhece telas: as telas leem o estado
## e reagem ao sinal `mudou`. Toda mudança de estado é salva no perfil antes do sinal.

signal mudou

const VERSAO := 1

const PERGUNTANDO := "perguntando"
const AJUDA := "ajuda"
const CONFIRMANDO_PARADA := "confirmando_parada"
const SUSPENSE := "suspense"
const ACERTOU := "acertou"
const FIM := "fim"
const ESTADOS: Array[String] = [PERGUNTANDO, AJUDA, CONFIRMANDO_PARADA, SUSPENSE, ACERTOU, FIM]

const NORMAL := "normal"
const DIFICIL := "dificil"
const MODOS: Array[String] = [NORMAL, DIFICIL]
## Escada de cada modo: prêmio e nível de cada pergunta.
const ESCADAS := {
	NORMAL: {
		"premios": [1000, 3000, 5000, 10000, 30000, 50000, 100000, 250000, 500000, 1000000],
		"niveis": ["facil", "facil", "facil", "facil", "medio", "medio", "medio",
			"dificil", "dificil", "milhao"],
	},
	DIFICIL: {
		"premios": [
			1000, 2000, 3000, 4000, 5000, 10000,
			20000, 30000, 40000, 50000, 100000, 150000, 200000,
			250000, 300000, 400000, 500000, 600000, 800000,
			1000000,
		],
		"niveis": [
			"facil", "facil", "facil", "facil", "facil", "facil",
			"medio", "medio", "medio", "medio", "medio", "medio", "medio",
			"dificil", "dificil", "dificil", "dificil", "dificil", "dificil",
			"milhao",
		],
	},
}
const INTERVALO_SALVAR := 5.0

var perfil: Perfil
var banco: Banco
var rng: RandomNumberGenerator
## Chamado sempre que o perfil precisa ir para o disco.
var ao_salvar: Callable

var modo: String = DIFICIL
var estado: String = PERGUNTANDO
var numero: int = 1
var acumulado: int = 0
var pergunta_id: String = ""
## Ordem de exibição: ordem[letra] = índice da alternativa no banco (0 é a certa).
var ordem: Array = [0, 1, 2, 3]
var eliminadas: Array = []
var escolhida: int = -1

var ajudas: Dictionary = Ajudas.USOS.duplicate()
var ajuda_atual: String = ""
var cartas: Array = []
var carta_virada: int = -1
var placas: Array = []
var universitarios: Array = []

var tempo_total: int = 45
var tempo_restante: float = 45.0
var tempo_rodando: bool = false
var _desde_salvo: float = 0.0

## Perguntas que já apareceram nesta partida, inclusive puladas.
var ids: Array = []
var assuntos: Array = []
var temas: Array = []
## Letras em que a certa caiu nas últimas exibições.
var letras_certa: Array = []
## tema -> {respondidas, certas} desta partida.
var estatisticas: Dictionary = {}

var data: String = ""
var resposta_certa: bool = false
## true quando o resultado final já foi gravado no histórico.
var registrada: bool = false
var valor_final: int = 0
var motivo: String = ""
## Regra que o último sorteio usou (1 a 4). Só para diagnóstico; não é salva.
var regra_sorteio: int = 0


func _init(p_perfil: Perfil, p_banco: Banco, p_rng: RandomNumberGenerator,
		p_tempo_total: int = 45, p_modo: String = DIFICIL) -> void:
	modo = p_modo if MODOS.has(p_modo) else DIFICIL
	perfil = p_perfil
	banco = p_banco
	rng = p_rng
	tempo_total = p_tempo_total
	tempo_restante = float(p_tempo_total)


# --- Escada ---------------------------------------------------------------

static func total_de(p_modo: String) -> int:
	return (ESCADAS[p_modo]["premios"] as Array).size()


static func nivel_da(n: int, p_modo: String = DIFICIL) -> String:
	return ESCADAS[p_modo]["niveis"][clampi(n, 1, total_de(p_modo)) - 1]


static func premio(n: int, p_modo: String = DIFICIL) -> int:
	return ESCADAS[p_modo]["premios"][clampi(n, 1, total_de(p_modo)) - 1]


## Quanto se leva ao errar ou esgotar o tempo na pergunta `n`.
static func valor_ao_errar(n: int, valor_acumulado: int, p_modo: String = DIFICIL) -> int:
	if n >= total_de(p_modo):
		return 0
	return floori(valor_acumulado / 2.0)


# --- Consultas ------------------------------------------------------------

func total() -> int:
	return total_de(modo)


func ultima() -> bool:
	return numero >= total()


func nivel() -> String:
	return nivel_da(numero, modo)


func valendo() -> int:
	return premio(numero, modo)


func valor_parando() -> int:
	return acumulado


func valor_errando() -> int:
	return valor_ao_errar(numero, acumulado, modo)


func pergunta() -> Dictionary:
	return banco.pergunta(pergunta_id)


## Letra (0 a 3) em que está a certa.
func indice_certa() -> int:
	return ordem.find(0)


## Textos das alternativas na ordem em que aparecem (A, B, C, D).
func textos() -> Array:
	var todas := banco.alternativas(pergunta_id)
	var lista: Array = []
	for i: int in ordem:
		lista.append(todas[i])
	return lista


func pode_parar() -> bool:
	return modo == NORMAL and estado == PERGUNTANDO and numero >= 2


func pode_usar(ajuda: String) -> bool:
	return estado == PERGUNTANDO and not ultima() and int(ajudas.get(ajuda, 0)) > 0


func terminou() -> bool:
	return estado == FIM


# --- Ações ----------------------------------------------------------------

func comecar() -> void:
	# Começar por cima de outra conta como abandoná-la: os assuntos dela entram nos
	# recentes antes do primeiro sorteio, em vez de sumirem ao sobrescrever a salva.
	perfil.abandonar_partida()
	data = Time.get_datetime_string_from_system(false, true)
	_nova_pergunta()


func escolher(letra: int) -> bool:
	if estado != PERGUNTANDO or letra < 0 or letra > 3 or eliminadas.has(letra):
		return false
	escolhida = letra
	_salvar()
	return true


## Confirma a resposta. O resultado é gravado antes do suspense,
## então fechar o jogo nessa hora não desfaz um erro.
func confirmar() -> bool:
	if estado != PERGUNTANDO or escolhida < 0:
		return false
	tempo_rodando = false
	resposta_certa = escolhida == indice_certa()
	_contar_resposta(resposta_certa)
	if resposta_certa:
		acumulado = premio(numero, modo)
		if ultima():
			_registrar("ganhou", acumulado)
	else:
		_registrar("errou", valor_ao_errar(numero, acumulado, modo))
	estado = SUSPENSE
	_salvar()
	return true


## Fim do suspense: mostra se acertou.
func revelar() -> bool:
	if estado != SUSPENSE:
		return false
	estado = ACERTOU if resposta_certa and not ultima() else FIM
	_salvar()
	return true


func proxima() -> bool:
	if estado != ACERTOU:
		return false
	numero += 1
	_nova_pergunta()
	return true


func pedir_parada() -> bool:
	if not pode_parar():
		return false
	estado = CONFIRMANDO_PARADA
	_salvar()
	return true


func cancelar_parada() -> bool:
	if estado != CONFIRMANDO_PARADA:
		return false
	estado = PERGUNTANDO
	_salvar()
	return true


func confirmar_parada() -> bool:
	if estado != CONFIRMANDO_PARADA:
		return false
	tempo_rodando = false
	_registrar("parou", acumulado)
	estado = FIM
	_salvar()
	return true


# --- Ajudas ---------------------------------------------------------------

func pular() -> bool:
	if not pode_usar("pular"):
		return false
	ajudas["pular"] -= 1
	_nova_pergunta()
	return true


func abrir_cartas() -> bool:
	if not pode_usar("cartas"):
		return false
	ajudas["cartas"] -= 1
	cartas = Ajudas.embaralhar_cartas(rng)
	carta_virada = -1
	_abrir_ajuda("cartas")
	return true


## Vira a carta da posição `posicao` e elimina as erradas. Devolve as letras eliminadas.
func virar_carta(posicao: int) -> Array:
	if estado != AJUDA or ajuda_atual != "cartas" or carta_virada >= 0:
		return []
	if posicao < 0 or posicao >= cartas.size():
		return []
	carta_virada = posicao
	var quantidade: int = Ajudas.ELIMINA[cartas[posicao]]
	var novas := Ajudas.eliminar(rng, quantidade, indice_certa(), eliminadas)
	eliminadas.append_array(novas)
	if eliminadas.has(escolhida):
		escolhida = -1
	_salvar()
	return novas


func abrir_placas() -> bool:
	if not pode_usar("placas"):
		return false
	ajudas["placas"] -= 1
	placas = Ajudas.placas(rng, nivel(), indice_certa(), eliminadas)
	_abrir_ajuda("placas")
	return true


func abrir_universitarios() -> bool:
	if not pode_usar("universitarios"):
		return false
	ajudas["universitarios"] -= 1
	universitarios = Ajudas.universitarios(rng, nivel(), indice_certa(), eliminadas)
	_abrir_ajuda("universitarios")
	return true


func fechar_ajuda() -> bool:
	if estado != AJUDA:
		return false
	if ajuda_atual == "cartas" and carta_virada < 0:
		return false
	ajuda_atual = ""
	estado = PERGUNTANDO
	_salvar()
	return true


# --- Tempo ----------------------------------------------------------------

## Chamado pela tela quando as alternativas terminam de aparecer.
func iniciar_tempo() -> void:
	if tempo_total > 0 and estado in [PERGUNTANDO, AJUDA, CONFIRMANDO_PARADA]:
		tempo_rodando = true


## Corre durante a pergunta e a confirmação de Parar; pausa nas ajudas.
func avancar_tempo(delta: float) -> void:
	if tempo_total <= 0 or not tempo_rodando:
		return
	if estado != PERGUNTANDO and estado != CONFIRMANDO_PARADA:
		return
	tempo_restante = maxf(0.0, tempo_restante - delta)
	if tempo_restante <= 0.0:
		_esgotar()
		return
	_desde_salvo += delta
	if _desde_salvo >= INTERVALO_SALVAR:
		_salvar()


func _esgotar() -> void:
	tempo_rodando = false
	resposta_certa = false
	escolhida = -1
	_contar_resposta(false)
	_registrar("tempo", valor_ao_errar(numero, acumulado, modo))
	estado = FIM
	_salvar()


# --- Interno --------------------------------------------------------------

func _nova_pergunta() -> void:
	var contexto := {
		"ids": ids,
		"assuntos": assuntos,
		"tema_anterior": temas.back() if not temas.is_empty() else "",
	}
	var info := {}
	pergunta_id = Sorteio.sortear(perfil, banco, nivel(), contexto, rng, info)
	regra_sorteio = int(info.get("regra", 0))
	var p := pergunta()
	ids.append(pergunta_id)
	assuntos.append(p.get("assunto", ""))
	temas.append(p.get("tema", ""))

	ordem = Sorteio.ordenar_alternativas(rng, letras_certa)
	letras_certa.append(indice_certa())
	while letras_certa.size() > 2:
		letras_certa.pop_front()

	eliminadas = []
	escolhida = -1
	ajuda_atual = ""
	cartas = []
	carta_virada = -1
	placas = []
	universitarios = []
	resposta_certa = false
	tempo_restante = float(tempo_total)
	tempo_rodando = false
	estado = PERGUNTANDO
	# Conta como vista a partir daqui: salva antes de mostrar.
	_salvar()


func _abrir_ajuda(nome: String) -> void:
	ajuda_atual = nome
	estado = AJUDA
	_salvar()


func _contar_resposta(certa: bool) -> void:
	var tema: String = pergunta().get("tema", "")
	if not estatisticas.has(tema):
		estatisticas[tema] = {"respondidas": 0, "certas": 0}
	estatisticas[tema]["respondidas"] += 1
	if certa:
		estatisticas[tema]["certas"] += 1


func _registrar(p_motivo: String, valor: int) -> void:
	motivo = p_motivo
	valor_final = valor
	registrada = true
	perfil.registrar_partida(data, numero, valor, motivo, assuntos, estatisticas, modo)


func _salvar() -> void:
	_desde_salvo = 0.0
	perfil.partida_em_andamento = {} if estado == FIM else para_dict()
	if ao_salvar.is_valid():
		ao_salvar.call()
	mudou.emit()


# --- Salvar e continuar ---------------------------------------------------

func para_dict() -> Dictionary:
	return {
		"versao": VERSAO,
		"modo": modo,
		"estado": estado,
		"numero": numero,
		"acumulado": acumulado,
		"pergunta_id": pergunta_id,
		"ordem": ordem.duplicate(),
		"eliminadas": eliminadas.duplicate(),
		"escolhida": escolhida,
		"ajudas": ajudas.duplicate(),
		"ajuda_atual": ajuda_atual,
		"cartas": cartas.duplicate(),
		"carta_virada": carta_virada,
		"placas": placas.duplicate(),
		"universitarios": universitarios.duplicate(),
		"tempo_total": tempo_total,
		"tempo_restante": tempo_restante,
		"ids": ids.duplicate(),
		"assuntos": assuntos.duplicate(),
		"temas": temas.duplicate(),
		"letras_certa": letras_certa.duplicate(),
		"estatisticas": estatisticas.duplicate(true),
		"data": data,
		"resposta_certa": resposta_certa,
		"registrada": registrada,
		"valor_final": valor_final,
		"motivo": motivo,
	}


## Reconstrói uma partida salva. Devolve null se ela não puder continuar
## (por exemplo, se a pergunta saiu do banco).
static func de_dict(d: Dictionary, p_perfil: Perfil, p_banco: Banco,
		p_rng: RandomNumberGenerator) -> Partida:
	if d.is_empty() or not ESTADOS.has(str(d.get("estado", ""))):
		return null
	if not p_banco.tem(str(d.get("pergunta_id", ""))):
		return null
	var p := Partida.new(p_perfil, p_banco, p_rng, int(d.get("tempo_total", 45)),
		str(d.get("modo", DIFICIL)))
	p.estado = d["estado"]
	p.numero = clampi(int(d.get("numero", 1)), 1, total_de(p.modo))
	p.acumulado = int(d.get("acumulado", 0))
	p.pergunta_id = d["pergunta_id"]
	p.ordem = _inteiros(d.get("ordem", [0, 1, 2, 3]))
	p.eliminadas = _inteiros(d.get("eliminadas", []))
	p.escolhida = int(d.get("escolhida", -1))
	p.ajudas = {}
	for nome: String in Ajudas.USOS:
		p.ajudas[nome] = int(d.get("ajudas", {}).get(nome, Ajudas.USOS[nome]))
	p.ajuda_atual = str(d.get("ajuda_atual", ""))
	p.cartas = d.get("cartas", []).duplicate()
	p.carta_virada = int(d.get("carta_virada", -1))
	p.placas = _inteiros(d.get("placas", []))
	p.universitarios = _inteiros(d.get("universitarios", []))
	p.tempo_restante = float(d.get("tempo_restante", p.tempo_total))
	p.tempo_rodando = false
	p.ids = d.get("ids", []).duplicate()
	p.assuntos = d.get("assuntos", []).duplicate()
	p.temas = d.get("temas", []).duplicate()
	p.letras_certa = _inteiros(d.get("letras_certa", []))
	p.estatisticas = {}
	var est: Dictionary = d.get("estatisticas", {})
	for tema: String in est:
		p.estatisticas[tema] = {
			"respondidas": int(est[tema].get("respondidas", 0)),
			"certas": int(est[tema].get("certas", 0)),
		}
	p.data = str(d.get("data", ""))
	p.resposta_certa = bool(d.get("resposta_certa", false))
	p.registrada = bool(d.get("registrada", false))
	p.valor_final = int(d.get("valor_final", 0))
	p.motivo = str(d.get("motivo", ""))
	return p


static func _inteiros(lista: Array) -> Array:
	var r: Array = []
	for v: Variant in lista:
		r.append(int(v))
	return r
