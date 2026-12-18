#!/usr/bin/env python3
"""Valida dados/perguntas.json. Só biblioteca padrão.

Uso: python3 ferramentas/validar_banco.py [caminho]
Sai com código 1 se houver algum erro. No fim, mostra a contagem por nível e tema.
"""
import json
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from itertools import combinations
from pathlib import Path

NIVEIS = {"facil": "FAC", "medio": "MED", "dificil": "DIF", "milhao": "MIL"}
TEMAS = {
    "esporte": "ESP", "geografia": "GEO", "historia": "HIS", "musica": "MUS",
    "gerais": "GER", "ciencia": "CIE", "cinema": "CIN", "lingua": "LIN",
}
CAMPOS = ("id", "nivel", "tema", "assunto", "pergunta", "certa", "erradas", "explicacao", "fonte")
LIMITE_PERGUNTA = 110
LIMITE_ALTERNATIVA = 32
LIMITE_EXPLICACAO = 110
SEMELHANCA_MAXIMA = 0.6

# As 616 perguntas originais vieram sem fonte. Por prefixo, o maior número entre elas;
# a partir daí, toda pergunta é nova e precisa de fonte.
ANTIGAS = {
    "FAC-ESP": 36, "FAC-GEO": 37, "FAC-GER": 37, "FAC-HIS": 37, "FAC-MUS": 37,
    "MED-ESP": 37, "MED-GEO": 37, "MED-GER": 37, "MED-HIS": 37, "MED-MUS": 37,
    "DIF-ESP": 31, "DIF-GEO": 32, "DIF-GER": 31, "DIF-HIS": 31, "DIF-MUS": 31,
    "MIL-ESP": 18, "MIL-GEO": 18, "MIL-GER": 19, "MIL-HIS": 18, "MIL-MUS": 18,
}

# Palavras que não contam na comparação de semelhança.
VAZIAS = set("""
a o as os um uma uns umas e ou de do da dos das em no na nos nas num numa
ao aos à às pelo pela pelos pelas por para com sem sob sobre entre ate apos
que qual quais quem quanto quanta quantos quantas como onde quando cujo
e foi era sao ser seu sua seus suas se lhe isso esse essa este esta
mais menos muito ja tambem nao so
""".split())

RE_ID = re.compile(r"^(FAC|MED|DIF|MIL)-(ESP|GEO|HIS|MUS|GER|CIE|CIN|LIN)-(\d{3})$")
RE_ASSUNTO = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
# Fim de frase seguido de outra frase (maiúscula ou número). Iniciais como “J. M.” não contam.
RE_DUAS_FRASES = re.compile(r"(?<!\b[A-Z])[.!?…]\s+[A-ZÀ-Ý0-9“\"]")


def sem_acentos(texto: str) -> str:
    decomposto = unicodedata.normalize("NFKD", texto)
    return "".join(c for c in decomposto if not unicodedata.combining(c))


def chave_alternativa(texto: str) -> str:
    """Compara alternativas sem acentos, maiúsculas e pontuação nas pontas ("-10" e "10" continuam diferentes)."""
    return " ".join(sem_acentos(texto).lower().split()).rstrip(".!?…,;:").strip()


def normalizar(texto: str) -> str:
    """Minúsculas, sem acentos e sem pontuação."""
    texto = sem_acentos(texto).lower()
    texto = re.sub(r"[^a-z0-9]+", " ", texto)
    return " ".join(texto.split())


def palavras(texto: str) -> frozenset:
    return frozenset(p for p in normalizar(texto).split() if p not in VAZIAS)


def validar(perguntas: list) -> list:
    erros = []
    vistos = set()
    validas = []

    for i, p in enumerate(perguntas):
        if not isinstance(p, dict):
            erros.append(f"item {i}: não é um objeto")
            continue
        ident = p.get("id", f"item {i}")
        faltando = [c for c in CAMPOS if c not in p]
        if faltando:
            erros.append(f"{ident}: campo faltando: {', '.join(faltando)}")
            continue
        texto_ok = all(isinstance(p[c], str) for c in CAMPOS if c != "erradas")
        erradas_ok = isinstance(p["erradas"], list) and all(isinstance(e, str) for e in p["erradas"])
        if not texto_ok or not erradas_ok:
            erros.append(f"{ident}: campo com tipo errado")
            continue
        vazios = [c for c in ("pergunta", "certa", "explicacao") if not p[c].strip()]
        if vazios:
            erros.append(f"{ident}: campo vazio: {', '.join(vazios)}")

        if ident in vistos:
            erros.append(f"{ident}: ID repetido")
        vistos.add(ident)

        nivel_ok = p["nivel"] in NIVEIS
        tema_ok = p["tema"] in TEMAS
        if not nivel_ok:
            erros.append(f"{ident}: nível desconhecido: {p['nivel']}")
        if not tema_ok:
            erros.append(f"{ident}: tema desconhecido: {p['tema']}")
        m = RE_ID.match(ident)
        if not m:
            erros.append(f"{ident}: ID fora do formato NÍVEL-TEMA-NNN")
        elif nivel_ok and tema_ok and (m[1], m[2]) != (NIVEIS[p["nivel"]], TEMAS[p["tema"]]):
            erros.append(f"{ident}: prefixo do ID não bate com nível e tema")

        if not p["assunto"]:
            erros.append(f"{ident}: assunto vazio")
        elif not RE_ASSUNTO.match(p["assunto"]):
            erros.append(f"{ident}: assunto fora do formato (minúsculas com hífen): {p['assunto']}")

        if len(p["pergunta"]) > LIMITE_PERGUNTA:
            erros.append(f"{ident}: pergunta com {len(p['pergunta'])} caracteres (máx. {LIMITE_PERGUNTA})")
        alternativas = [p["certa"], *p["erradas"]]
        for alt in alternativas:
            if len(alt) > LIMITE_ALTERNATIVA:
                erros.append(f"{ident}: alternativa “{alt}” com {len(alt)} caracteres (máx. {LIMITE_ALTERNATIVA})")
        if len(p["explicacao"]) > LIMITE_EXPLICACAO:
            erros.append(f"{ident}: explicação com {len(p['explicacao'])} caracteres (máx. {LIMITE_EXPLICACAO})")
        if RE_DUAS_FRASES.search(p["explicacao"]):
            erros.append(f"{ident}: explicação com mais de uma frase")

        if len(alternativas) != 4 or len({chave_alternativa(a) for a in alternativas}) != 4 or not all(a.strip() for a in alternativas):
            erros.append(f"{ident}: precisa de 4 alternativas distintas")

        if m and int(m[3]) > ANTIGAS.get(ident[:7], 0) and not p["fonte"].startswith("https://"):
            erros.append(f"{ident}: pergunta nova sem fonte (URL https://)")

        validas.append(p)

    erros += comparar(validas)
    return erros


def comparar(perguntas: list) -> list:
    erros = []
    iguais = {}
    for p in perguntas:
        chave = normalizar(p["pergunta"])
        if chave in iguais:
            erros.append(f"{p['id']}: pergunta igual à {iguais[chave]}")
        else:
            iguais[chave] = p["id"]

    # Índice invertido: só compara pares que têm alguma palavra em comum.
    conjuntos = [palavras(p["pergunta"]) for p in perguntas]
    indice = defaultdict(list)
    for i, conj in enumerate(conjuntos):
        for w in conj:
            indice[w].append(i)
    candidatos = set()
    for lista in indice.values():
        candidatos.update(combinations(lista, 2))
    for i, j in sorted(candidatos):
        a, b = perguntas[i], perguntas[j]
        if a["assunto"] == b["assunto"]:
            continue
        ca, cb = conjuntos[i], conjuntos[j]
        semelhanca = len(ca & cb) / len(ca | cb)
        if semelhanca >= SEMELHANCA_MAXIMA:
            erros.append(
                f"{a['id']} e {b['id']}: {semelhanca:.0%} de palavras em comum com assuntos "
                f"diferentes ({a['assunto'] or '—'} / {b['assunto'] or '—'})"
            )
    return erros


def contagem(perguntas: list) -> str:
    cont = Counter((p.get("nivel"), p.get("tema")) for p in perguntas if isinstance(p, dict))
    temas = list(TEMAS)
    linhas = ["nível".ljust(9) + "".join(t[:9].rjust(10) for t in temas) + "total".rjust(8)]
    for nivel in NIVEIS:
        valores = [cont[(nivel, t)] for t in temas]
        linhas.append(nivel.ljust(9) + "".join(str(v).rjust(10) for v in valores) + str(sum(valores)).rjust(8))
    totais = [sum(cont[(n, t)] for n in NIVEIS) for t in temas]
    linhas.append("total".ljust(9) + "".join(str(v).rjust(10) for v in totais) + str(sum(totais)).rjust(8))
    return "\n".join(linhas)


def main() -> int:
    raiz = Path(__file__).resolve().parent.parent
    caminho = Path(sys.argv[1]) if len(sys.argv) > 1 else raiz / "dados" / "perguntas.json"
    try:
        dados = json.loads(caminho.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as erro:
        print(f"Não foi possível ler {caminho}: {erro}")
        return 1
    if not isinstance(dados, dict) or not isinstance(dados.get("perguntas"), list):
        print("Formato inválido: esperado {\"versao\": ..., \"perguntas\": [...]}")
        return 1

    perguntas = dados["perguntas"]
    erros = []
    if "versao" not in dados:
        erros.append("arquivo sem campo versao")
    erros += validar(perguntas)

    for erro in erros:
        print(erro)
    print()
    print(contagem(perguntas))
    print()
    if erros:
        print(f"{len(erros)} erro(s).")
        return 1
    print(f"OK: {len(perguntas)} perguntas.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
