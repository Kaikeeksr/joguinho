# Tudo ou Metade

Jogo de perguntas para Windows, feito em Godot. São 20 perguntas, uma escada até R$ 1 milhão e quatro ajudas. Quem erra leva metade do que juntou: daí o nome.

Uso entre amigos, offline, em português do Brasil. Android e iOS podem vir depois, então nada deve depender só do Windows sem necessidade.

## Como trabalhar neste projeto

- Siga as fases do fim deste arquivo, uma por vez. Ao terminar cada uma, mostre o resultado e espere o ok.
- Antes da fase 1, leia tudo e pergunte o que estiver ambíguo. Não programe antes disso.
- Se precisar mudar algo definido aqui, pergunte antes e depois atualize este arquivo.
- Não adicione telas, textos, ajudas ou recursos que não estejam aqui.
- Código, comentários, commits e interface em português.
- Só diga que algo funciona depois de rodar. O que não deu para testar, diga que não testou.

## Decisões fechadas

| Assunto | Decisão |
|---|---|
| Engine | Godot 4 estável, sem .NET. Fixar a versão exata no README |
| Linguagem | GDScript com tipos estáticos |
| Entrega | Um `.exe` único, 64 bits, com o PCK embutido |
| Internet | Nenhuma. Sem backend, conta ou telemetria |
| Nome, visual e sons | Próprios. Não usar nome, logo, áudio, vinhetas, bordões ou imagens de programas de TV |
| Tempo esgotado | Conta como erro |
| Tempo padrão | 45 s por pergunta |
| Jogadores | Perfis, cada um com histórico, fila de perguntas e partida salva |
| Banco | 1.000 perguntas na primeira versão, 2.000 depois |
| Versão da Godot | 4.8-stable |
| Repositório | `Kaikeeksr/joguinho`, privado, com commits por fase |
| Partida abandonada por Nova partida | Não entra no histórico nem nas estatísticas. As perguntas continuam vistas e os assuntos entram nos recentes. Se o resultado já tinha sido gravado (suspense), continua valendo |
| Menu do Esc no jogo | Continuar, Opções e Voltar ao início. A partida fica salva |
| Escada | Aparece também antes da pergunta 1. Depois da 20 vai direto ao resultado |
| Tema anterior no sorteio | O da última pergunta que apareceu, mesmo se foi pulada |
| Parar | Bloqueado na pergunta 1 |
| Placas | Porcentagens inteiras que somam 100 |
| Temas novos no JSON | `ciencia`, `cinema`, `lingua`. Os atuais são `esporte`, `geografia`, `historia`, `musica`, `gerais` |
| Tempo esgotado no histórico por tema | Conta como respondida e errada |

## Regras do jogo

### Escada

| Nº | Prêmio (R$) | Nível | | Nº | Prêmio (R$) | Nível |
|---|---|---|---|---|---|---|
| 1 | 1.000 | fácil | | 11 | 100.000 | médio |
| 2 | 2.000 | fácil | | 12 | 150.000 | médio |
| 3 | 3.000 | fácil | | 13 | 200.000 | médio |
| 4 | 4.000 | fácil | | 14 | 250.000 | difícil |
| 5 | 5.000 | fácil | | 15 | 300.000 | difícil |
| 6 | 10.000 | fácil | | 16 | 400.000 | difícil |
| 7 | 20.000 | médio | | 17 | 500.000 | difícil |
| 8 | 30.000 | médio | | 18 | 600.000 | difícil |
| 9 | 40.000 | médio | | 19 | 800.000 | difícil |
| 10 | 50.000 | médio | | 20 | 1.000.000 | milhão |

### Resultado de cada pergunta

`acumulado` é o prêmio da última pergunta certa, ou 0 na primeira.

- **Acertar:** o acumulado passa a ser o prêmio da pergunta.
- **Errar ou esgotar o tempo:** a partida acaba e o jogador leva `acumulado / 2`, arredondado para baixo.
- **Errar ou esgotar o tempo na pergunta 20:** leva 0.
- **Parar:** leva o acumulado inteiro. Pede confirmação. Não vale na pergunta 1. Pode parar também na pergunta 20.
- **Acertar a 20:** leva R$ 1 milhão.

Responder exige dois passos: escolher a alternativa e confirmar. Até confirmar, dá para trocar.

### Ajudas

Nenhuma vale na pergunta 20.

| Ajuda | Usos | Efeito |
|---|---|---|
| Pular | 3 | Troca por outra pergunta do mesmo nível e reinicia o tempo |
| Cartas | 1 | O jogador vira uma de quatro cartas embaralhadas: Rei, Ás, 2 e 3. Elas eliminam 0, 1, 2 e 3 alternativas erradas |
| Placas | 1 | A plateia vota, em porcentagem, entre as alternativas restantes |
| Universitários | 1 | Três palpites independentes entre as alternativas restantes |

- **Placas, votos na certa:** 70% no fácil, 52% no médio, 36% no difícil, com variação sorteada de até 8 pontos para mais ou para menos. O resto se divide ao acaso entre as erradas restantes. A soma é sempre 100.
- **Universitários, chance de cada um acertar:** 90% no fácil, 72% no médio, 50% no difícil. Quem erra escolhe ao acaso entre as erradas restantes.
- Se só restar a certa, as duas ajudas apontam para ela.
- Se a alternativa escolhida for eliminada pelas cartas, a escolha é desfeita.

### Tempo

- Opções: desligado, 30, 45 ou 60 segundos.
- Começa quando as alternativas terminam de aparecer.
- Pausa durante Cartas, Placas e Universitários. Não pausa na confirmação de Parar.
- Para ao confirmar a resposta.
- Nos 10 segundos finais o número cresce e toca um tique por segundo.
- A pausa do menu esconde a pergunta, para não render tempo extra de leitura.

## Banco de perguntas

Arquivo `dados/perguntas.json`. Já existem 616 perguntas no `perguntas.json` que acompanha este documento.

```json
{"id": "FAC-ESP-001", "nivel": "facil", "tema": "esporte", "assunto": "volei-regras",
 "pergunta": "...", "certa": "6", "erradas": ["5", "7", "4"],
 "explicacao": "...", "fonte": ""}
```

- `id`: `NÍVEL-TEMA-NNN`. Nunca muda e nunca é reaproveitado, porque o histórico depende dele.
- `nivel`: `facil` (FAC), `medio` (MED), `dificil` (DIF), `milhao` (MIL).
- `tema`: os oito da tabela abaixo, escritos `esporte`, `geografia`, `historia`, `musica`, `gerais`, `ciencia`, `cinema` e `lingua`.
- `assunto`: do que a pergunta trata, em minúsculas e com hífen. Perguntas que um jogador sentiria como "a mesma de novo" têm o mesmo assunto, mesmo em níveis diferentes. Exemplo: todas as de finais de Copa do Mundo usam `copa-finais`. **Nas 616 atuais está vazio e precisa ser preenchido.**
- `fonte`: URL usada na conferência. Obrigatória nas novas.

### Temas e metas

| Tema | Prefixo | Situação |
|---|---|---|
| Esporte | ESP | já existe |
| Geografia | GEO | já existe |
| História | HIS | já existe |
| Música | MUS | já existe |
| Conhecimentos gerais | GER | já existe |
| Ciência e natureza | CIE | criar |
| Cinema e TV | CIN | criar |
| Língua e literatura | LIN | criar |

| Nível | Hoje | Primeira versão | Depois |
|---|---|---|---|
| Fácil | 184 | 325 | 650 |
| Médio | 185 | 325 | 650 |
| Difícil | 156 | 250 | 500 |
| Milhão | 91 | 100 | 200 |
| **Total** | **616** | **1.000** | **2.000** |

As 384 novas da primeira versão vão quase todas para os três temas novos, que começam do zero. Isso já deixa os oito temas equilibrados.

### Como escrever perguntas

- Texto original. Não copiar de outros jogos, livros ou sites.
- Só uma alternativa certa, sem ambiguidade. As erradas são plausíveis e do mesmo tipo da certa.
- Só fatos estáveis. Nada de campeão atual, recorde em aberto, cargo, população ou ranking que muda.
- Não citar trechos de letras de música, poemas ou livros.
- Pergunta com até 110 caracteres, alternativa com até 32, explicação com até 110 e uma frase só.
- A alternativa certa não pode se destacar pelo tamanho ou pelo nível de detalhe.
- O nível reflete o que um brasileiro adulto sabe, não o quanto a pergunta é longa.
- Trabalhar em lotes de até 50. Conferir cada resposta em fonte confiável e descartar o que não der para confirmar.

### Validador

`ferramentas/validar_banco.py`, só com a biblioteca padrão do Python. Falha quando houver:

- ID repetido, campo faltando, nível ou tema desconhecido, texto acima do limite;
- menos de 4 alternativas distintas;
- `assunto` vazio;
- pergunta nova sem `fonte`;
- duas perguntas iguais depois de tirar acentos, pontuação e maiúsculas;
- duas perguntas com 60% ou mais de palavras em comum e assuntos diferentes. Nesse caso, reescrever uma ou igualar o assunto.

No fim, mostra a contagem por nível e tema.

## Algoritmo para não repetir perguntas

Estado por perfil e por nível:

- `fila`: IDs ainda não vistos, já embaralhados;
- `vistas`: IDs já mostrados, do mais antigo para o mais recente.

Por perfil: `assuntos_recentes`, a lista de assuntos das últimas 10 partidas.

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

- **Conta como vista quando aparece na tela**, mesmo se foi pulada, se o tempo acabou ou se o jogo foi fechado.
- **Reabastecer:** as vistas entram no fim da fila, das mais antigas para as mais recentes, embaralhadas em blocos de 20. O que foi visto há mais tempo volta primeiro.
- **Banco atualizado:** ao abrir, IDs novos entram em posições sorteadas da fila, e IDs que saíram do banco são removidos. O resto do histórico fica.
- **Alternativas:** embaralhadas a cada exibição. A certa não pode cair na mesma letra três vezes seguidas.
- O gerador aleatório é recebido de fora, para os testes usarem semente fixa.

## Dados salvos

JSON em `user://`. Gravar em arquivo temporário e depois renomear, mantendo um `.bak`. Se o principal estiver corrompido, usar o `.bak`. Todo arquivo tem um campo `versao`.

- `opcoes.json`, por computador: volumes de trilha e efeitos, tempo por pergunta, imagem de tubo, tela cheia, último perfil.
- `perfis/<id>.json`: nome, filas, vistas, assuntos recentes, partidas e partida em andamento.

**Histórico:** por partida, guardar data, pergunta alcançada, valor levado e motivo do fim (errou, tempo, parou, ganhou). Por tema, respondidas e certas. Perguntas puladas não contam no acerto.

**Continuar partida:** volta na mesma pergunta, com a mesma ordem de alternativas, eliminadas, ajudas usadas e tempo restante. Salvar a cada mudança de estado, a cada 5 s com o tempo correndo e ao fechar a janela. Depois que a resposta é confirmada, o resultado já está salvo: fechar o jogo no suspense não desfaz o erro.

## Telas

1. **Início:** nome do jogo, perfil atual, Continuar (só se houver partida salva), Nova partida, Histórico, Opções, Sair. Nova partida com outra em andamento pede confirmação.
2. **Perfis:** escolher, criar, renomear, apagar com confirmação. Aparece sozinha na primeira vez.
3. **Jogo**
4. **Escada:** aparece entre uma pergunta e outra, com a subida animada. Avança com clique ou tecla.
5. **Resultado:** valor levado em destaque, o que aconteceu, a resposta certa com a explicação, Jogar de novo e Início.
6. **Histórico:** melhor prêmio, número de partidas, acerto por tema e as 10 últimas.
7. **Opções:** volumes, tempo, imagem de tubo, tela cheia.

### Tela do jogo

```text
 Valendo R$ 50 mil                                         32

 Qual é a pergunta que aparece
 aqui, grande, alinhada à esquerda?

 [ A  Alternativa            ]   [ B  Alternativa            ]
 [ C  Alternativa            ]   [ D  Alternativa            ]

 Pular 3   Cartas   Placas   Universitários              Parar
```

- Só isso na tela. Não mostrar tema, contador de perguntas do banco nem a escada completa.
- Ao passar o mouse ou focar em Parar, mostrar quanto se leva parando e errando.
- Depois de escolher uma alternativa, aparece o botão Confirmar.
- Depois de acertar, a explicação aparece no lugar das ajudas, com o botão Próxima pergunta.
- Painéis das ajudas ocupam o espaço das ajudas ou abrem sobre a tela, sem empurrar a pergunta.

### Controles

Mouse e teclado em tudo. `1` a `4` ou `A` a `D` escolhem, `Enter` confirma e avança, `Esc` abre o menu ou volta, `F11` alterna tela cheia. O foco do teclado é sempre visível.

## Visual

Referência: programa de auditório brasileiro dos anos 2000. Cor chapada, letra grossa, transição rápida. Deve parecer vinheta de TV, não aplicativo.

**A ideia central:** uma cor toma a tela inteira, e ela muda quando o jogador sobe de nível. É o único elemento chamativo. Todo o resto fica quieto.

| Momento | Fundo | Texto |
|---|---|---|
| Início, menus e nível fácil | `#0A7A4C` verde | `#FFFFFF` |
| Médio | `#BF4408` laranja queimado | `#FFFFFF` |
| Difícil | `#A50F3B` carmim | `#FFFFFF` |
| Milhão | `#FFC914` amarelo | `#1C1320` |

Cores de apoio: tinta `#1C1320` e branco. O amarelo `#FFC914` só aparece na escolha do jogador, em dinheiro e no nível milhão.

**Alternativas**

| Estado | Aparência |
|---|---|
| Normal | Bloco tinta, texto branco |
| Escolhida | Bloco amarelo, texto tinta. No nível milhão, bloco branco |
| Certa | Bloco branco, texto tinta, sinal de visto desenhado |
| Errada escolhida | Mantém a cor da escolha, texto riscado e um X desenhado |
| Eliminada | Só o contorno, texto com 40% de opacidade, sem clique |

Certo e errado nunca dependem só da cor.

**Tipografia:** Bowlby One para o nome do jogo, valores e cronômetro. Archivo para todo o resto, peso 700 nas perguntas e alternativas. As duas são livres (licença OFL), estão no repositório `google/fonts` e têm os acentos do português. Incluir os arquivos de licença.

Base de 1280 x 720, com escala proporcional. Referências: pergunta 40 px, alternativas 26, textos 20, nada abaixo de 18. A pergunta pode reduzir até 32 para caber em três linhas.

### O que evitar

- Emoji, em qualquer lugar.
- Preencher espaço vazio. Margem externa mínima de 64 px e espaço generoso entre blocos. Se sobrou espaço, ele fica.
- Gradientes, brilhos, vidro fosco, sombras suaves e partículas de enfeite.
- Cartões arredondados em tudo. Cantos retos ou quase.
- Frases de efeito, textos motivacionais e rótulos em letras maiúsculas espaçadas.
- Ícones de biblioteca ao lado de cada botão. O texto basta.
- Animação em tudo ao mesmo tempo.

Textos curtos e diretos: "Nova partida", "Você leva R$ 25 mil", "O tempo acabou".

### Animações

| Momento | Movimento |
|---|---|
| Nova pergunta | Pergunta entra, depois as alternativas em sequência rápida. Total até 0,7 s |
| Confirmar | Tudo para. Suspense de 1,2 s no fácil, 1,8 no médio, 2,5 no difícil e 4 no milhão |
| Acerto | Corte seco para o bloco branco, valor sobe |
| Erro | Corte seco, trilha interrompida, a certa aparece meio segundo depois |
| Mudança de nível | A cor nova varre a tela, na diagonal |
| R$ 1 milhão | Única comemoração grande: confete em blocos de cor chapada |

Clique ou `Enter` acelera qualquer animação, menos o suspense. Nada pisca mais de três vezes por segundo.

### Imagem de tubo

Shader próprio sobre a tela toda: linhas de varredura leves, curvatura discreta, leve separação de cor nas bordas e cantos escurecidos. Ligado por padrão, com opção de desligar. O texto precisa continuar confortável de ler: na dúvida, menos efeito. O clique tem de acertar o alvo mesmo com a curvatura.

## Som

Tudo original, sintetizado por `ferramentas/gerar_audio.py`, com timbre de teclado e metais de TV dos anos 2000. Não imitar melodias de programas existentes.

- **Trilhas em loop, sem emenda audível:** início, fácil e médio, difícil, milhão. A tensão cresce de uma para outra.
- **Efeitos:** escolher, confirmar, acerto, erro, virar carta, votação, tique do tempo, tempo esgotado, subir na escada, mudar de nível, parar, prêmio máximo.
- Dois canais de volume: Trilha e Efeitos. A trilha abaixa durante o suspense e as ajudas.
- Nenhum efeito satura nem toca muito mais alto que os outros.

## Organização

```text
dados/perguntas.json
fontes/  audio/  shaders/
nucleo/        regras puras, sem nós de cena
  partida.gd  ajudas.gd  sorteio.gd  banco.gd  perfil.gd  arquivo.gd  opcoes.gd
telas/         uma cena e um script por tela
componentes/   alternativa, botao, cronometro, escada
tema/          cores, fontes e estilos em um lugar só
testes/
ferramentas/   validar_banco.py  gerar_audio.py
```

- `nucleo/` não conhece telas. As telas leem o estado e reagem a sinais.
- A partida é uma máquina de estados explícita: `perguntando`, `ajuda`, `confirmando_parada`, `suspense`, `acertou`, `fim`.
- Cores e tamanhos só em `tema/`. Nada solto nas telas.

## Testes

Rodam por linha de comando, com `godot --headless`. Cobrir no mínimo:

- valor levado ao errar, parar, esgotar o tempo e ganhar, em cada uma das 20 perguntas;
- cada ajuda: limites de uso, bloqueio na 20, soma das placas, certa nunca eliminada;
- 200 partidas simuladas sem repetir pergunta antes de o nível esgotar, sem dois assuntos iguais na mesma partida e com a ordem certa ao reabastecer;
- salvar e continuar em cada estado, inclusive fechando no suspense;
- arquivo corrompido recuperado pelo `.bak`;
- banco atualizado sem perder histórico.

Conferir também por captura de tela, com a pergunta e as alternativas mais longas do banco, em 1280 x 720, 1920 x 1080 e 1366 x 768.

## Fases

1. **Base:** projeto, `nucleo/`, salvamento e testes passando. Sem visual.
2. **Visual parado:** tela do jogo nos quatro níveis e tela de início, com capturas para aprovação. É aqui que a cara do jogo se decide.
3. **Jogo completo:** todas as telas, ajudas, teclado, animações e imagem de tubo.
4. **Som.**
5. **Banco:** preencher `assunto` nas 616, criar o validador e chegar a 1.000 em lotes.
6. **Entrega:** gerar o `.exe`, testar em Windows de verdade e escrever um README curto, com a versão da Godot e como gerar de novo.

O `.exe` não terá assinatura digital, então o Windows pode mostrar o aviso do SmartScreen na primeira vez. Explicar isso no README.
