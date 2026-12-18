# Tudo ou Metade

Jogo de perguntas para Windows, em Godot: modo normal (10 perguntas) ou difícil (20), escada até R$ 1 milhão, quatro ajudas. Quem erra leva metade do que juntou (daí o nome). Uso entre amigos, offline, em português do Brasil. Android e iOS podem vir depois: nada deve depender só do Windows sem necessidade.

## Como trabalhar

- Siga as fases (fim do arquivo), uma por vez. Ao terminar cada uma, mostre o resultado e espere o ok.
- Antes da fase 1, leia tudo e pergunte o que estiver ambíguo. Não programe antes disso.
- Para mudar algo definido aqui, pergunte antes e depois atualize este arquivo.
- Não adicione telas, textos, ajudas ou recursos que não estejam aqui.
- Código, comentários, commits e interface em português.
- Só diga que algo funciona depois de rodar. O que não deu para testar, diga que não testou.
- Em cada fase, três agentes separados: um revisa bugs, um revisa otimização e um de documentação compacta e organiza os `.md`.
- Antes de implementar qualquer tela, mostre ao usuário artes (mockups) com opções para ele escolher.

## Decisões técnicas

- Godot 4.8-stable, sem .NET (versão fixada no README). GDScript com tipos estáticos.
- Renderizador `gl_compatibility` e `low_processor_mode` ligado (`project.godot`).
- Entrega: um `.exe` único, 64 bits, com o PCK embutido. `export_presets.cfg`: preset "Windows" (→ `exportar/TudoOuMetade.exe`) e "Linux (conferência)". Comandos no README.
- Sem internet: nada de backend, conta ou telemetria.
- Nome, visual e sons próprios. Não usar nome, logo, áudio, vinhetas, bordões ou imagens de programas de TV.
- Repositório `Kaikeeksr/joguinho`, privado, com commits por fase.

## Regras do jogo

### Modos e escadas

| Modo | Perguntas | Prêmios (R$ mil) | Níveis |
|---|---|---|---|
| normal | 10 | 1, 3, 5, 10, 30, 50, 100, 250, 500, 1.000 | fácil 1–4, médio 5–7, difícil 8–9, milhão 10 |
| difícil | 20 | tabela abaixo | tabela abaixo |

Ajudas iguais nos dois modos. Parar só existe no normal. Abaixo, "pergunta 20" e "a 20" querem dizer a última do modo (10 no normal).

### Escada e parâmetros por nível (modo difícil)

| Nível | Nº | Prêmios (R$ mil) | Suspense | Placas: % na certa | Universitário acerta |
|---|---|---|---|---|---|
| fácil | 1–6 | 1, 2, 3, 4, 5, 10 | 1,2 s | 70 | 90% |
| médio | 7–13 | 20, 30, 40, 50, 100, 150, 200 | 1,8 s | 52 | 72% |
| difícil | 14–19 | 250, 300, 400, 500, 600, 800 | 2,5 s | 36 | 50% |
| milhão | 20 | 1.000 | 4 s | — | — |

### Resultado

`acumulado` = prêmio da última pergunta certa, ou 0 na primeira.

- **Acertar:** acumulado passa a ser o prêmio da pergunta. Acertar a 20: leva R$ 1 milhão.
- **Errar ou esgotar o tempo** (tempo esgotado conta como erro): fim; leva `acumulado / 2`, arredondado para baixo. Na pergunta 20, leva 0.
- **Parar:** só no modo normal (o difícil não tem Parar). Leva o acumulado inteiro. Pede confirmação. Bloqueado na pergunta 1; vale na 10.
- Responder tem dois passos: escolher e confirmar. Até confirmar, dá para trocar.

### Ajudas

Nenhuma vale na pergunta 20.

| Ajuda | Usos | Efeito |
|---|---|---|
| Pular | 3 | Troca por outra pergunta do mesmo nível e reinicia o tempo |
| Cartas | 1 | O jogador vira uma de quatro cartas embaralhadas: Rei, Ás, 2 e 3, que eliminam 0, 1, 2 e 3 erradas |
| Placas | 1 | A plateia vota, em porcentagem, entre as alternativas restantes |
| Universitários | 1 | Três palpites independentes entre as alternativas restantes |

- **Placas:** % na certa conforme a tabela de níveis, com variação sorteada de até ±8 pontos; o resto se divide ao acaso entre as erradas restantes. Porcentagens inteiras, soma sempre 100.
- **Universitários:** cada um acerta com a chance da tabela de níveis; quem erra escolhe ao acaso entre as erradas restantes.
- Se só restar a certa, Placas e Universitários apontam para ela.
- Se as cartas eliminarem a alternativa escolhida, a escolha é desfeita.

### Tempo

- Opções: desligado, 30, 45 (padrão) ou 60 s por pergunta.
- Começa quando as alternativas terminam de aparecer. Para ao confirmar a resposta.
- Pausa durante Cartas, Placas e Universitários. Não pausa na confirmação de Parar.
- Nos 10 s finais o número cresce e toca um tique por segundo.
- A pausa do menu esconde a pergunta (sem tempo extra de leitura).

## Banco de perguntas

`dados/perguntas.json`: 2.000 perguntas, 250 por tema.

```json
{"id": "FAC-ESP-001", "nivel": "facil", "tema": "esporte", "assunto": "volei-regras",
 "pergunta": "...", "certa": "6", "erradas": ["5", "7", "4"],
 "explicacao": "...", "fonte": ""}
```

- `id`: `NÍVEL-TEMA-NNN`. Nunca muda nem é reaproveitado (o histórico depende dele).
- `nivel`: `facil` (FAC), `medio` (MED), `dificil` (DIF), `milhao` (MIL).
- `tema` (prefixo): `esporte` (ESP), `geografia` (GEO), `historia` (HIS), `musica` (MUS), `gerais` (GER, Conhecimentos gerais), `ciencia` (CIE, Ciência e natureza), `cinema` (CIN, Cinema e TV), `lingua` (LIN, Língua e literatura).
- `assunto`: do que trata, minúsculas com hífen. Perguntas que o jogador sentiria como "a mesma de novo" têm o mesmo assunto, mesmo em níveis diferentes (ex.: todas de finais de Copa do Mundo usam `copa-finais`).
- `fonte`: URL `https://` usada na conferência. Obrigatória nas novas (as 616 originais vieram sem).

| Nível | Perguntas |
|---|---|
| Fácil | 650 |
| Médio | 650 |
| Difícil | 500 |
| Milhão | 200 |
| **Total** | **2.000** |

Ao crescer, manter os oito temas equilibrados.

### Como escrever

- Texto original. Não copiar de outros jogos, livros ou sites.
- Uma só alternativa certa, sem ambiguidade. Erradas plausíveis e do mesmo tipo da certa.
- Só fatos estáveis: nada de campeão atual, recorde em aberto, cargo, população ou ranking que muda.
- Não citar trechos de letras de música, poemas ou livros.
- Limites: pergunta 110 caracteres, alternativa 32, explicação 110 e uma frase só.
- A certa não pode se destacar pelo tamanho ou nível de detalhe.
- O nível reflete o que um brasileiro adulto sabe, não o tamanho da pergunta.
- Lotes de até 50. Conferir cada resposta em fonte confiável; descartar o que não der para confirmar.

### Validador

`python3 ferramentas/validar_banco.py [caminho]` (padrão `dados/perguntas.json`), só biblioteca padrão. Sai com código 1 se houver erro:

- ID repetido ou fora do formato, prefixo que não bate com nível e tema, campo faltando, nível ou tema desconhecido, texto acima do limite, explicação com mais de uma frase;
- menos de 4 alternativas distintas;
- `assunto` vazio ou fora do formato;
- pergunta nova sem `fonte` (nova = número do ID acima do maior original daquele prefixo);
- duas perguntas iguais sem acentos, pontuação e maiúsculas;
- duas perguntas com ≥ 60% de palavras em comum e assuntos diferentes (reescrever uma ou igualar o assunto). Conta palavras distintas (em comum / total das duas), ignorando palavras vazias: artigos, preposições, "qual", "quem" etc.

No fim, mostra a contagem por nível e tema.

## Sorteio sem repetição

Estado por perfil e nível: `fila` (IDs não vistos, já embaralhados) e `vistas` (IDs mostrados, do mais antigo ao mais recente). Por perfil: `assuntos_recentes` (assuntos das últimas 10 partidas).

```text
sortear(nivel, partida):
    para cada conjunto de regras, do mais rígido ao mais solto:
        1. tema diferente do anterior, assunto fora da partida e fora das últimas 10 partidas
        2. tema diferente do anterior, assunto fora da partida
        3. assunto fora da partida
      pegar a primeira da fila que obedece ao conjunto; se achou, parar

    se não achou: reabastecer a fila com as vistas e tentar de novo
    se ainda assim não achou: pegar a primeira da fila que não apareceu nesta partida

    tirar da fila, pôr no fim de vistas, SALVAR NO DISCO e só então mostrar
```

- **Tema anterior:** o da última pergunta que apareceu, mesmo se foi pulada.
- **Vista** quando aparece na tela, mesmo se pulada, com tempo esgotado ou com o jogo fechado.
- **Reabastecer:** as vistas vão para o fim da fila, das mais antigas às mais recentes, embaralhadas em blocos de 20. O visto há mais tempo volta primeiro.
- **Banco atualizado:** ao abrir, IDs novos entram em posições sorteadas da fila; IDs que saíram do banco são removidos. O resto do histórico fica.
- **Alternativas:** embaralhadas a cada exibição; a certa não cai na mesma letra três vezes seguidas.
- O gerador aleatório vem de fora (testes usam semente fixa).

## Dados salvos

JSON em `user://`. Gravar em arquivo temporário e renomear, mantendo um `.bak`; se o principal estiver corrompido, usar o `.bak`. Todo arquivo tem campo `versao`.

- `opcoes.json` (por computador): volumes de trilha e efeitos, tempo por pergunta, imagem de tubo, tela cheia, último perfil.
- `perfis/<id>.json` (cada jogador é um perfil): nome, avatar (0–95), filas, vistas, assuntos recentes, partidas (histórico) e partida em andamento.

**Histórico:** por partida, data, pergunta alcançada, valor levado e motivo do fim (errou, tempo, parou, ganhou) e modo. Por tema, respondidas e certas; puladas não contam no acerto; tempo esgotado conta como respondida e errada.

**Partida abandonada por Nova partida:** não entra no histórico nem nas estatísticas. As perguntas continuam vistas e os assuntos entram nos recentes. Se o resultado já estava gravado (suspense), continua valendo.

**Continuar partida:** volta na mesma pergunta, com a mesma ordem de alternativas, eliminadas, ajudas usadas e tempo restante. Salvar a cada mudança de estado, a cada 5 s com o tempo correndo e ao fechar a janela. Confirmada a resposta, o resultado já está salvo: fechar no suspense não desfaz o erro.

## Telas

1. **Início:** nome do jogo, perfil atual (avatar e nome), Continuar (só com partida salva), Nova partida (escolhe o modo: Normal ou Difícil), Histórico, Opções, Sair. Nova partida com outra em andamento pede confirmação.
2. **Perfis:** escolher, criar (com nome e avatar, numa grade com rolagem), renomear, trocar avatar, apagar com confirmação. Aparece sozinha na primeira vez.
3. **Jogo** (abaixo).
4. **Escada:** entre uma pergunta e outra e também antes da pergunta 1, com subida animada. Avança com clique ou tecla. Depois da 20 vai direto ao resultado.
5. **Resultado:** valor levado em destaque, o que aconteceu, resposta certa com explicação, Jogar de novo e Início.
6. **Histórico:** melhor prêmio, número de partidas, acerto por tema e as 10 últimas.
7. **Opções:** volumes, tempo, imagem de tubo, tela cheia.

### Tela do jogo

```text
 Valendo R$ 50 mil                                        [32]
 ▬▬▬▬▬▬▬▬▬▬■▬▬▬▬▬▬▬▬▬
 R$ 1 mil            Pergunta 10 de 20            R$ 1 milhão

 Qual é a pergunta que aparece
 aqui, grande, alinhada à esquerda?

 [A] Alternativa
 [B] Alternativa
 [C] Alternativa
 [D] Alternativa                        [Confirmar]

 [>> Pular 3] [Cartas] [Placas] [Universitários]          [Parar]
```

- Só isso. Sem tema nem contador de perguntas do banco.
- **Escadinha:** barra fina de 20 blocos sob o valor. Passadas em branco, atual em amarelo e mais alta, futuras em tinta com filete da cor do nível. Embaixo: "R$ 1 mil", "Pergunta N de 20", "R$ 1 milhão".
- **Alternativas:** quatro faixas empilhadas, largura ~740, altura 60, letra num quadrado (branco com letra tinta; na escolhida, tinta com letra amarela).
- **Confirmar:** aparece após escolher, com a altura das faixas, alinhado à última.
- **Ajudas:** botões tinta com ícone (`icones/`: Pular e Placas desenhados por nós; Cartas e Universitários do Game-icons.net) e texto. Parar em botão branco à direita (só no modo normal; no difícil o botão não aparece).
- Mouse ou foco em Parar: mostra quanto leva parando e errando.
- Após acerto, a explicação aparece no lugar das ajudas, com o botão Próxima pergunta.
- **Painéis das ajudas:** coluna tinta à direita (~340 px), sobre a tela, sem cobrir nem empurrar pergunta e alternativas; botão Voltar. Cartas: quatro cartas de baralho viradas (verso listrado próprio), a escolhida gira e mostra a frente: K de copas (Rei), A de espadas (Ás), 2 de paus, 3 de ouros. Placas: barras que sobem juntas, com %. Universitários: três palpites que entram um de cada vez.

### Controles

Mouse e teclado em tudo. `1`–`4` ou `A`–`D` escolhem, `Enter` confirma e avança, `Esc` abre o menu ou volta, `F11` alterna tela cheia. Foco do teclado sempre visível. Menu do `Esc` no jogo: Continuar, Opções e Voltar ao início (a partida fica salva).

## Visual

Referência: programa de auditório brasileiro dos anos 2000. Cor chapada, letra grossa, transição rápida. Parecer vinheta de TV, não aplicativo.

**Ideia central:** uma cor toma a tela inteira e muda quando o jogador sobe de nível. É o único elemento chamativo; o resto fica quieto. Paleta "Fliperama", escolhida na fase 2:

| Momento | Fundo | Texto |
|---|---|---|
| Início, menus e fácil | `#00705F` verde-água | `#FFFFFF` |
| Médio | `#B4380F` laranja | `#FFFFFF` |
| Difícil | `#4B1A7A` roxo | `#FFFFFF` |
| Milhão | `#FFD23F` amarelo | `#1C1320` |

Apoio: tinta `#1C1320` e branco. O amarelo `#FFD23F` só aparece na escolha do jogador, em dinheiro e no nível milhão.

**Textura:** linhas de varredura horizontais sobre o fundo (3 px de preto a 10%, a cada 7 px), chapadas, sem degradê.

**Recorte:** blocos, botões e cronômetro têm sombra dura deslocada (6 px, 6 px, preto a 45%, sem desfoque). Nada de sombra suave.

**Início:** tela cortada na diagonal: lado esquerdo na cor do nível com o nome do jogo empilhado ("Tudo" / "ou" em amarelo / "Metade", Bowlby One, sombra dura tinta); lado direito tinta com o menu em lista. Perfil (avatar e nome) e "Trocar perfil" no canto superior esquerdo.

**Avatares:** 96 do Open Peeps (CC0), em `avatares/` (48 cabelos x 2 variações), sobre quadrado nas cores da paleta, com sombra dura. Na tela de Perfis, escolhidos numa grade com rolagem.

| Alternativa | Aparência |
|---|---|
| Normal | Bloco tinta, texto branco |
| Escolhida | Bloco amarelo, texto tinta (no milhão, bloco branco) |
| Certa | Bloco branco, texto tinta, sinal de visto desenhado |
| Errada escolhida | Mantém a cor da escolha, texto riscado e X desenhado |
| Eliminada | Só contorno, texto com 40% de opacidade, sem clique |

Ao revelar, a alternativa pisca verde (`#1FA64A`) no acerto e vermelho (`#D7263D`) no erro: 3 vezes, 2,5 por segundo. Certo e errado nunca dependem só da cor.

**Tipografia:** Bowlby One no nome do jogo, valores e cronômetro; Archivo no resto, peso 700 em perguntas e alternativas. Ambas OFL, do repositório `google/fonts`, com acentos do português. Incluir os arquivos de licença.

**Tamanhos:** base 1280 x 720 com escala proporcional. Pergunta 40 px (pode reduzir até 32 para caber em três linhas), alternativas 26, textos 20, nada abaixo de 18.

**Evitar:**

- Emoji, em qualquer lugar.
- Preencher espaço vazio. Margem externa mínima de 64 px, espaço generoso entre blocos; sobrou espaço, ele fica.
- Gradientes, brilhos, vidro fosco, sombras suaves, partículas de enfeite (a textura de varredura e a sombra dura são as únicas exceções de superfície).
- Cartões arredondados em tudo: cantos retos ou quase.
- Frases de efeito, textos motivacionais, rótulos em maiúsculas espaçadas.
- Ícones fora das ajudas. Formas simples podemos desenhar; ícones e ilustrações complexos vêm de bancos livres (CC0, CC BY, MIT, OFL), com crédito em `CREDITOS.md`.
- Animação em tudo ao mesmo tempo.

Textos curtos e diretos: "Nova partida", "Você leva R$ 25 mil", "O tempo acabou".

### Animações

| Momento | Movimento |
|---|---|
| Nova pergunta | Pergunta entra, depois as alternativas em sequência rápida. Total até 0,7 s |
| Confirmar | Tudo para. Suspense conforme a tabela de níveis |
| Acerto | Corte seco para o bloco branco, valor sobe |
| Erro | Corte seco, trilha interrompida, a certa aparece meio segundo depois |
| Mudança de nível | A cor nova varre a tela na diagonal |
| Ajudas | Painel entra deslizando (0,25 s); carta gira ao virar; barras das placas sobem juntas; palpites entram um a um |
| R$ 1 milhão | Única comemoração grande: confete em blocos de cor chapada |

Clique ou `Enter` acelera qualquer animação, menos o suspense. Nada pisca mais de três vezes por segundo.

### Imagem de tubo

Shader próprio sobre a tela toda: linhas de varredura leves, curvatura discreta, leve separação de cor nas bordas, cantos escurecidos. Ligado por padrão, com opção de desligar. Texto confortável de ler: na dúvida, menos efeito. O clique acerta o alvo mesmo com a curvatura.

## Som

Tudo original, sintetizado por `ferramentas/gerar_audio.py`, timbre de teclado e metais de TV dos anos 2000. Não imitar melodias de programas existentes.

- **Trilhas em loop, sem emenda audível:** início (animada, só nos menus), fácil, médio, difícil, milhão. As das perguntas são mais baixas que a do menu; cada nível liga mais camadas (pulso grave, metais, ostinato, batida de coração) e a tensão cresce até o milhão.
- **Efeitos:** escolher, confirmar, acerto, erro, virar carta, votação, tique do tempo, tempo esgotado, subir na escada, mudar de nível, parar, prêmio máximo.
- Dois volumes, em sliders nas Opções: Música e Efeitos. A trilha abaixa durante o suspense e as ajudas.
- Nenhum efeito satura nem toca muito mais alto que os outros.

## Organização

```text
dados/perguntas.json
fontes/  audio/  shaders/
nucleo/        regras puras, sem nós de cena
  partida.gd  ajudas.gd  sorteio.gd  banco.gd  perfil.gd  arquivo.gd  opcoes.gd
telas/         principal.tscn (cena principal; principal.gd troca as telas)
               e um script por tela (tela_*.gd), que monta a tela em código
componentes/   fundo, alternativa, escadinha, avatar
avatares/  icones/   gerados por ferramentas/gerar_recursos.js (npm run recursos)
tema/tema.gd   cores, fontes e estilos em um lugar só
testes/        rodar_testes.gd, teste_*.gd, capturas.gd
ferramentas/   gerar_recursos.js; a criar: validar_banco.py, gerar_audio.py
exportar/      saída da exportação
```

- `nucleo/` não conhece telas. As telas leem o estado e reagem a sinais.
- A partida é máquina de estados explícita: `perguntando`, `ajuda`, `confirmando_parada`, `suspense`, `acertou`, `fim`.
- Cores e tamanhos só em `tema/`; nada solto nas telas.

## Testes

Por linha de comando, com `godot --headless`. Cobrir no mínimo:

- valor levado ao errar, parar, esgotar o tempo e ganhar, em cada uma das 20 perguntas;
- cada ajuda: limites de uso, bloqueio na 20, soma das placas, certa nunca eliminada;
- 200 partidas simuladas sem repetir pergunta antes de o nível esgotar, sem dois assuntos iguais na mesma partida e com a ordem certa ao reabastecer;
- salvar e continuar em cada estado, inclusive fechando no suspense;
- arquivo corrompido recuperado pelo `.bak`;
- banco atualizado sem perder histórico.

Conferir também por captura de tela, com a pergunta e as alternativas mais longas do banco, em 1280 x 720, 1920 x 1080 e 1366 x 768. `testes/capturas.gd` joga uma partida por script e salva PNGs (comando no README).

## Fases

1. **Base:** projeto, `nucleo/`, salvamento e testes passando. Sem visual.
2. **Visual parado:** tela do jogo nos quatro níveis e tela de início, com capturas para aprovação. Aqui se decide a cara do jogo.
3. **Jogo completo:** todas as telas, ajudas, teclado, animações e imagem de tubo.
4. **Som.**
5. **Banco:** `assunto` em todas, validador e 1.000 perguntas (depois ampliado para 2.000).
6. **Entrega:** gerar o `.exe`, testar em Windows de verdade e escrever README curto, com a versão da Godot e como gerar de novo. O `.exe` não terá assinatura digital: explicar no README que o Windows pode mostrar o aviso do SmartScreen na primeira vez.

## Estado atual

Demo jogável com todas as telas. Ainda falta:

- imagem de tubo (shader);
- clique ou `Enter` acelerando as animações;
- imagem de tubo na tela de Opções.
