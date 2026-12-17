#!/usr/bin/env python3
"""Sintetiza as trilhas e os efeitos do jogo (tudo original) em audio/*.wav.

Timbres de teclado elétrico e metais de TV dos anos 2000, feitos por soma de
harmônicos. Uso: python3 ferramentas/gerar_audio.py  (precisa de numpy)
"""
import os
import wave

import numpy as np

TAXA = 22050
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)


def nota(nome):
    """'C4', 'F#3', 'Bb2' -> frequência em Hz."""
    semis = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    n = semis[nome[0]]
    resto = nome[1:]
    if resto[0] == "#":
        n += 1
        resto = resto[1:]
    elif resto[0] == "b":
        n -= 1
        resto = resto[1:]
    midi = n + 12 * (int(resto) + 1)
    return 440.0 * 2 ** ((midi - 69) / 12)


def tempo(dur):
    return np.arange(int(dur * TAXA)) / TAXA


def envelope(n, ataque, soltura):
    e = np.ones(n)
    a = min(n, max(1, int(ataque * TAXA)))
    s = min(n - a, max(1, int(soltura * TAXA)))
    e[:a] = np.linspace(0, 1, a)
    if s > 0:
        e[n - s:] *= np.linspace(1, 0, s)
    return e


# --- Instrumentos ----------------------------------------------------------

def teclado(f, dur, vol=1.0):
    t = tempo(dur)
    corpo = (np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * 2 * f * t)
             + 0.12 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t * 18))
    trem = 1 + 0.06 * np.sin(2 * np.pi * 5.5 * t)
    return vol * corpo * trem * np.exp(-t * 3.2) * envelope(len(t), 0.004, 0.03)


def metal(f, dur, vol=1.0, brilho=8):
    t = tempo(dur)
    s = np.zeros(len(t))
    for h in range(1, brilho + 1):
        s += np.sin(2 * np.pi * f * h * t * (1 + 0.0008 * h)) / h ** 1.15
    # o brilho abre no ataque, como num naipe de metais
    abre = 0.55 + 0.45 * np.exp(-t * 6)
    return vol * 0.5 * s * abre * envelope(len(t), 0.03, min(0.12, dur / 3))


def baixo(f, dur, vol=1.0):
    t = tempo(dur)
    s = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t)
    return vol * s * np.exp(-t * 4) * envelope(len(t), 0.005, 0.03)


def bumbo(vol=1.0):
    t = tempo(0.25)
    f = 50 + 90 * np.exp(-t * 30)
    return vol * np.sin(2 * np.pi * np.cumsum(f) / TAXA) * np.exp(-t * 14)


def chimbal(vol=1.0, dur=0.06):
    t = tempo(dur)
    r = rng.standard_normal(len(t))
    r = np.diff(r, prepend=0)  # tira o grave
    return vol * 0.25 * r * np.exp(-t * 60)


def caixa(vol=1.0):
    t = tempo(0.18)
    return vol * (0.5 * rng.standard_normal(len(t)) * np.exp(-t * 22)
                  + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30))


def sino(f, dur, vol=1.0):
    t = tempo(dur)
    s = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 8)
    return vol * s * np.exp(-t * 6) * envelope(len(t), 0.002, 0.02)


def colocar(destino, som, inicio, enrolar=False):
    i = int(inicio * TAXA)
    n = len(som)
    if enrolar:  # a cauda que passa do fim volta no começo: loop sem emenda
        idx = (np.arange(n) + i) % len(destino)
        np.add.at(destino, idx, som)
    else:
        fim = min(len(destino), i + n)
        destino[i:fim] += som[:fim - i]


def acorde(nomes):
    return [nota(x) for x in nomes.split()]


# --- Trilhas ---------------------------------------------------------------

def trilha(bpm, acordes, baixos, melodia, metais=0.0, tensao=0.0, compassos_por_acorde=1):
    batida = 60.0 / bpm
    compasso = 4 * batida
    total = len(acordes) * compassos_por_acorde * compasso
    m = np.zeros(int(round(total * TAXA)))
    for i, (ac, bx) in enumerate(zip(acordes, baixos)):
        for c in range(compassos_por_acorde):
            t0 = (i * compassos_por_acorde + c) * compasso
            # teclado em colcheias sincopadas
            for b in (0, 1.5, 2, 3.5):
                for f in acorde(ac):
                    colocar(m, teclado(f, batida * 1.4, 0.16), t0 + b * batida, True)
            # baixo
            for b, oit in ((0, 1), (1.5, 1), (2, 2), (3, 1)):
                colocar(m, baixo(nota(bx) * oit / 1, batida * 0.9, 0.55), t0 + b * batida, True)
            # bateria
            for b in range(4):
                colocar(m, bumbo(0.55 if b % 2 == 0 else 0.35), t0 + b * batida, True)
                if b % 2 == 1:
                    colocar(m, caixa(0.3), t0 + b * batida, True)
            for k in range(8):
                colocar(m, chimbal(0.5 if k % 2 else 0.3), t0 + k * batida / 2, True)
            if metais > 0:
                for f in acorde(ac)[:3]:
                    colocar(m, metal(f / 2, batida * 0.45, metais), t0 + 3.5 * batida, True)
            if tensao > 0:  # pulso grave de suspense nas semicolcheias
                for k in range(16):
                    colocar(m, metal(nota(bx) / 2, batida * 0.2, tensao * (0.6 + 0.4 * (k % 4 == 0)), 4),
                            t0 + k * batida / 4, True)
    for (b, nome, dur) in melodia:
        colocar(m, metal(nota(nome), dur * batida, 0.22, 6), b * batida, True)
    return m


def trilhas():
    # Início: maior, animada
    yield "trilha_inicio", trilha(
        116,
        ["C4 E4 G4", "A3 C4 E4", "F3 A3 C4", "G3 B3 D4"] * 2,
        ["C2", "A1", "F2", "G2"] * 2,
        [(0, "G4", 1), (1.5, "E5", 1), (3, "D5", 1), (4, "C5", 2), (6.5, "A4", 1.5),
         (8, "A4", 1), (9.5, "C5", 1), (11, "F5", 1), (12, "D5", 3),
         (16, "G4", 1), (17.5, "E5", 1), (19, "G5", 1), (20, "E5", 2), (22.5, "C5", 1.5),
         (24, "F5", 1), (25.5, "E5", 1), (27, "D5", 1), (28, "C5", 3)],
        metais=0.18)
    # Perguntas: uma por nível, mais baixas que a do menu; a tensão sobe até o milhão.
    yield "trilha_facil", jogo(
        96, ["C4 E4 G4", "A3 C4 E4", "F3 A3 C4", "G3 B3 D4"] * 2, ["C2", "A1", "F2", "G2"] * 2,
        bumbo_vol=0.35, chimbal_vol=0.35)
    yield "trilha_medio", jogo(
        104, ["D4 F4 A4", "Bb3 D4 F4", "G3 Bb3 D4", "A3 C#4 E4"] * 2, ["D2", "Bb1", "G1", "A1"] * 2,
        bumbo_vol=0.45, chimbal_vol=0.4, caixa_vol=0.22, pulso=0.04)
    yield "trilha_dificil", jogo(
        116, ["E4 G4 B4", "C4 E4 G4", "A3 C4 E4", "B3 D#4 F#4"] * 2, ["E2", "C2", "A1", "B1"] * 2,
        bumbo_vol=0.55, chimbal_vol=0.45, caixa_vol=0.3, pulso=0.08, semicolcheias=True,
        estocadas=0.12, ostinato=["E5", "F5"])
    yield "trilha_milhao", jogo(
        124, ["A3 C4 E4", "Bb3 D4 F4", "A3 C4 E4", "G#3 B3 E4"] * 2, ["A1", "Bb1", "A1", "E1"] * 2,
        bumbo_vol=0.7, chimbal_vol=0.5, caixa_vol=0.35, pulso=0.12, semicolcheias=True,
        estocadas=0.18, ostinato=["A5", "Bb5"], coracao=0.6, rufar=0.25)


def jogo(bpm, acordes, baixos, bumbo_vol=0.4, chimbal_vol=0.3, caixa_vol=0.0, pulso=0.0,
         semicolcheias=False, estocadas=0.0, ostinato=None, coracao=0.0, rufar=0.0):
    """Fundo das perguntas. Cada nível liga mais camadas: pulso grave, metais,
    ostinato de semitom, batida de coração e rufar no fim do ciclo."""
    batida = 60.0 / bpm
    compasso = 4 * batida
    total = len(acordes) * compasso
    m = np.zeros(int(round(total * TAXA)))
    for i, (ac, bx) in enumerate(zip(acordes, baixos)):
        t0 = i * compasso
        for b in (0, 1.5, 2.5):
            for f in acorde(ac):
                colocar(m, teclado(f, batida * 1.6, 0.1), t0 + b * batida, True)
        for b in (0, 2, 3.5):
            colocar(m, baixo(nota(bx), batida * 0.9, 0.5), t0 + b * batida, True)
        for b in (0, 2):
            colocar(m, bumbo(bumbo_vol), t0 + b * batida, True)
        if caixa_vol > 0:
            for b in (1, 3):
                colocar(m, caixa(caixa_vol), t0 + b * batida, True)
        passos = 16 if semicolcheias else 8
        for k in range(passos):
            colocar(m, chimbal(chimbal_vol * (1.0 if k % 2 else 0.6)), t0 + k * compasso / passos, True)
        if pulso > 0:
            for k in range(passos):
                colocar(m, metal(nota(bx), batida * 0.2, pulso, 3), t0 + k * compasso / passos, True)
        if estocadas > 0:
            for b in (0, 2.5):
                for f in acorde(ac):
                    colocar(m, metal(f, batida * 0.35, estocadas, 8), t0 + b * batida, True)
        if ostinato:
            for k in range(8):
                colocar(m, teclado(nota(ostinato[k % 2]), batida * 0.45, 0.09), t0 + k * batida / 2, True)
        if coracao > 0:
            colocar(m, bumbo(coracao), t0, True)
            colocar(m, bumbo(coracao * 0.7), t0 + 0.26, True)
        if rufar > 0 and i == len(acordes) - 1:
            for k in range(16):
                colocar(m, caixa(rufar * (0.4 + 0.6 * k / 15)), t0 + 2 * batida + k * batida / 8, True)
    return m


# --- Efeitos ---------------------------------------------------------------

def junta(partes, dur):
    s = np.zeros(int(dur * TAXA))
    for som, inicio in partes:
        colocar(s, som, inicio)
    return s


def efeitos():
    yield "escolher", teclado(nota("A5"), 0.12, 0.8)
    yield "confirmar", junta([(metal(nota("G4"), 0.35), 0), (metal(nota("C5"), 0.35), 0)], 0.4)
    yield "acerto", junta([(metal(nota(n), 0.5 - i * 0.05, 0.9, 10), i * 0.07)
                           for i, n in enumerate(["C5", "E5", "G5", "C6"])], 0.7)
    t = tempo(0.8)
    queda = metal(nota("Eb4"), 0.8, 0.8, 6) * (1 - 0.3 * t)
    yield "erro", junta([(metal(nota("E4"), 0.25, 0.8, 6), 0), (queda, 0.18),
                         (metal(nota("A3"), 0.8, 0.8, 6), 0.18)], 1.0)
    yield "virar_carta", junta([(chimbal(2.5, 0.12), 0), (teclado(nota("E6"), 0.08, 0.5), 0.07)], 0.2)
    yield "votacao", junta([(teclado(nota(n), 0.12, 0.6), i * 0.07)
                            for i, n in enumerate(["C5", "D5", "E5", "G5", "A5", "C6"])], 0.55)
    yield "tique", sino(nota("E6"), 0.06, 0.6)
    t = tempo(0.9)
    serra = sum(np.sin(2 * np.pi * 110 * h * t) / h for h in range(1, 14))
    yield "tempo_esgotado", 0.5 * serra * envelope(len(t), 0.01, 0.1)
    yield "subir_escada", junta([(teclado(nota(n), 0.2, 0.7), i * 0.09)
                                 for i, n in enumerate(["G4", "C5", "E5"])], 0.45)
    yield "mudar_nivel", junta([(metal(f, 1.0, 0.6, 10), 0) for f in acorde("C4 F4 A4 C5")]
                               + [(metal(f, 0.9, 0.6, 10), 0.25) for f in acorde("D4 G4 B4 D5")], 1.2)
    yield "parar", junta([(sino(nota("C6"), 0.5), 0), (sino(nota("G6"), 0.6), 0.12)], 0.8)
    yield "premio_maximo", junta(
        [(metal(f, 0.45, 0.5, 10), 0) for f in acorde("C4 E4 G4")]
        + [(metal(f, 0.45, 0.5, 10), 0.45) for f in acorde("F4 A4 C5")]
        + [(metal(f, 0.45, 0.5, 10), 0.9) for f in acorde("G4 B4 D5")]
        + [(metal(f, 1.6, 0.6, 12), 1.35) for f in acorde("C4 E4 G4 C5 E5")]
        + [(bumbo(1.0), x) for x in (0, 0.45, 0.9, 1.35)], 3.2)


# --- Saída -----------------------------------------------------------------

def gravar(nome, s, rms_alvo):
    s = s - np.mean(s)
    rms = np.sqrt(np.mean(s ** 2)) or 1.0
    s = s * (rms_alvo / rms)
    pico = np.max(np.abs(s))
    if pico > 0.89:  # nunca satura: limita o pico a -1 dB
        s = s * (0.89 / pico)
    dados = (np.clip(s, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(PASTA, nome + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(dados)
    print(f"{nome}.wav  {len(s) / TAXA:5.2f} s  pico {20 * np.log10(np.max(np.abs(s)) + 1e-9):5.1f} dB")


def main():
    os.makedirs(PASTA, exist_ok=True)
    for nome, s in trilhas():
        volumes = {"trilha_inicio": 0.16, "trilha_facil": 0.08, "trilha_medio": 0.09,
                   "trilha_dificil": 0.1, "trilha_milhao": 0.11}
        gravar(nome, s, volumes[nome])
    for nome, s in efeitos():
        # efeitos curtos com o mesmo volume percebido (RMS), sem pico estourado
        gravar(nome, s, 0.2 if nome != "tique" else 0.12)


if __name__ == "__main__":
    main()
