class_name Ajudas
extends RefCounted
## Regras puras das ajudas. Índices de alternativa vão de 0 a 3 (letras A a D).

const USOS := {"pular": 3, "cartas": 1, "placas": 1, "universitarios": 1}
const CARTAS: Array[String] = ["Rei", "Ás", "2", "3"]
const ELIMINA := {"Rei": 0, "Ás": 1, "2": 2, "3": 3}
const PLACAS_CERTA := {"facil": 70, "medio": 52, "dificil": 36}
const PLACAS_VARIACAO := 8
const UNIVERSITARIOS_CERTA := {"facil": 0.90, "medio": 0.72, "dificil": 0.50}
const UNIVERSITARIOS := 3


static func embaralhar_cartas(rng: RandomNumberGenerator) -> Array:
	var cartas: Array = CARTAS.duplicate()
	Sorteio.embaralhar(cartas, rng)
	return cartas


## Sorteia `quantidade` alternativas erradas ainda não eliminadas.
## Devolve os índices a eliminar. Nunca inclui a certa.
static func eliminar(
		rng: RandomNumberGenerator, quantidade: int, indice_certa: int,
		eliminadas: Array) -> Array:
	var candidatas := _erradas_restantes(indice_certa, eliminadas)
	Sorteio.embaralhar(candidatas, rng)
	return candidatas.slice(0, mini(quantidade, candidatas.size()))


## Porcentagens da plateia: lista de 4 inteiros, -1 nas eliminadas. Soma 100.
static func placas(
		rng: RandomNumberGenerator, nivel: String, indice_certa: int,
		eliminadas: Array) -> Array:
	var votos: Array = [-1, -1, -1, -1]
	var erradas := _erradas_restantes(indice_certa, eliminadas)
	if erradas.is_empty():
		votos[indice_certa] = 100
		return votos

	var base: int = PLACAS_CERTA.get(nivel, PLACAS_CERTA["dificil"])
	var certa := clampi(base + rng.randi_range(-PLACAS_VARIACAO, PLACAS_VARIACAO), 0, 100)
	votos[indice_certa] = certa

	# O resto se divide ao acaso entre as erradas, em inteiros que somam o resto.
	var resto := 100 - certa
	var pesos: Array = []
	var soma_pesos := 0.0
	for _i in erradas:
		var peso := rng.randf() + 0.05
		pesos.append(peso)
		soma_pesos += peso
	var partes: Array = []
	var fracoes: Array = []
	var distribuido := 0
	for k in erradas.size():
		var exato: float = resto * float(pesos[k]) / soma_pesos
		var inteiro := floori(exato)
		partes.append(inteiro)
		fracoes.append([exato - inteiro, k])
		distribuido += inteiro
	fracoes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for k in resto - distribuido:
		partes[fracoes[k][1]] += 1
	for k in erradas.size():
		votos[erradas[k]] = partes[k]
	return votos


## Três palpites independentes entre as restantes.
static func universitarios(
		rng: RandomNumberGenerator, nivel: String, indice_certa: int,
		eliminadas: Array) -> Array:
	var chance: float = UNIVERSITARIOS_CERTA.get(nivel, UNIVERSITARIOS_CERTA["dificil"])
	var erradas := _erradas_restantes(indice_certa, eliminadas)
	var palpites: Array = []
	for _i in UNIVERSITARIOS:
		if erradas.is_empty() or rng.randf() < chance:
			palpites.append(indice_certa)
		else:
			palpites.append(erradas[rng.randi_range(0, erradas.size() - 1)])
	return palpites


static func _erradas_restantes(indice_certa: int, eliminadas: Array) -> Array:
	var lista: Array = []
	for i in 4:
		if i != indice_certa and not eliminadas.has(i):
			lista.append(i)
	return lista
