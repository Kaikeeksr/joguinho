class_name Caso
extends RefCounted
## Base dos testes: cada método que começa com "teste_" é um caso.

const PASTA_TESTES := "user://testes"

var falhas: Array[String] = []


func checar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas.append(mensagem)


func igual(obtido: Variant, esperado: Variant, mensagem: String) -> void:
	if typeof(obtido) != typeof(esperado) or obtido != esperado:
		falhas.append("%s: esperado %s, obtido %s" % [mensagem, str(esperado), str(obtido)])


static func rng(semente: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	return r


## Pasta limpa para um teste.
static func pasta(nome: String) -> String:
	var caminho := PASTA_TESTES.path_join(nome)
	if DirAccess.dir_exists_absolute(caminho):
		var dir := DirAccess.open(caminho)
		for f in dir.get_files():
			dir.remove(f)
	else:
		DirAccess.make_dir_recursive_absolute(caminho)
	return caminho


## Banco artificial com assuntos preenchidos, temas alternados e
## assuntos que se repetem entre níveis.
static func banco_sintetico(por_nivel: Dictionary = {}) -> Banco:
	var tamanhos := {"facil": 80, "medio": 80, "dificil": 60, "milhao": 20}
	tamanhos.merge(por_nivel, true)
	var prefixos := {"facil": "FAC", "medio": "MED", "dificil": "DIF", "milhao": "MIL"}
	var lista: Array = []
	var k := 0
	for nivel: String in Banco.NIVEIS:
		for i in int(tamanhos[nivel]):
			var tema: String = Banco.TEMAS[k % Banco.TEMAS.size()]
			lista.append({
				"id": "%s-%s-%03d" % [prefixos[nivel], tema.substr(0, 3).to_upper(), i + 1],
				"nivel": nivel,
				"tema": tema,
				"assunto": "assunto-%d" % (k % 70),
				"pergunta": "Pergunta %d" % k,
				"certa": "certa %d" % k,
				"erradas": ["errada a %d" % k, "errada b %d" % k, "errada c %d" % k],
				"explicacao": "",
				"fonte": "",
			})
			k += 1
	return Banco.de_lista(lista)


static func perfil_novo(banco: Banco, gerador: RandomNumberGenerator) -> Perfil:
	var p := Perfil.new()
	p.id = "teste"
	p.nome = "Teste"
	Sorteio.sincronizar(p, banco, gerador)
	return p


## Avança uma partida nova até a pergunta `n`, acertando todas antes dela.
static func partida_ate(n: int, banco: Banco, gerador: RandomNumberGenerator,
		tempo: int = 45, modo: String = Partida.DIFICIL) -> Partida:
	var partida := Partida.new(perfil_novo(banco, gerador), banco, gerador, tempo, modo)
	partida.comecar()
	while partida.numero < n:
		partida.escolher(partida.indice_certa())
		partida.confirmar()
		partida.revelar()
		partida.proxima()
	return partida


static func letra_errada(partida: Partida) -> int:
	for i in 4:
		if i != partida.indice_certa() and not partida.eliminadas.has(i):
			return i
	return -1
