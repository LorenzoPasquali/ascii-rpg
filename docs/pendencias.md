# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

1. Quer criar a conta no itch.io agora (Fase 0, Tarefa 5) ou mais tarde?

## Para testar no navegador

Para abrir o jogo: `tools/export_web.sh`, `tools/serve_web.sh` e
**http://localhost:8000** (recarregar com **Ctrl+Shift+R**). O laboratório das
fases anteriores abre com **F4**, ou em http://localhost:8000/?lab, e tem um
progresso só dele.

**Controles**: **WASD** anda; **Shift** segurado corre; **Shift** tocado
esquiva; **Espaço** pula; o personagem olha para o **cursor do mouse**.
**H** liga e desliga a segunda mão; **J**, o pulo; **K** troca o que está
na mão esquerda, no laboratório. **Esc** (ou **Start**) abre o inventário;
**F2**, a tela de controles.

### Fase 9a: baú e inventário (aprovada; ajustes finos quando quiser)

1. Andando, as letras das lajotas e das paredes ficam paradas no lugar? Ainda
   dá tontura?
2. A espada enferrujada parece velha e quebrada?
3. Aldeia de baixo, casa sem telhado à esquerda do caminho: o baú chama a
   atenção? Há mais dois: moeda (casa à direita) e escudo (no alto).
4. Inventário: trocar a espada é claro no teclado, no mouse e no controle?
5. A espada encontrada é forte demais ou de menos?

Decisões do Claude, para confirmar: a espada encontrada dá 50% a mais no golpe
leve; o jogo não pausa com o inventário aberto, e apanhar o fecha; sem peso,
sem desgaste e sem atributo mínimo; quem já tinha progresso também recomeça com
a enferrujada e acha a outra no baú. FPS durante luta não foi medido. A revisão
do código foi feita pelo próprio Claude.

### Fase 7: HUB e caminho principal (aprovada; ajustes finos quando quiser)

Começa no prólogo, com uma mão só. **F8** duas vezes apaga tudo e recomeça.

1. Prólogo: dá para entender o caminho sem explicação? Os três inimigos são
   fáceis demais ou de menos para quem está começando?
2. Arena: pegar o braço do demônio (**E**) abre a grade do fundo.
3. HUB: entregar o braço no altar certo (o único que responde). O momento de
   recuperar o braço tem força?
4. HUB: a donzela, os altares e as mãos de pedra passam a ideia do lugar?
5. Aldeia: dá para se achar? Algum ponto em que o personagem some, prende, ou
   cai do mapa? Escadas boas de subir?
6. Atalho: no alto da aldeia, a grade à esquerda abre por dentro e leva ao HUB.
7. O portão da muralha fica fechado: é o lugar do próximo demônio (Fase 8).
8. Exercício do guia do editor: `docs/guias/como-montar-mapas.md`.

Medido no Chrome, 1080p, sem limite de quadros, com o personagem parado: de 73
a 81 FPS nas três áreas. Não foi medido no meio de uma luta na aldeia. Cada
área abre em cerca de 0,1 s no computador (no navegador não foi medido).

Decisões do Claude, para confirmar:

- **Cenário da primeira área**: opção A, a aldeia abandonada. A pessoa pediu
  para continuar sem escolher entre A, B e C.
- A arena do primeiro demônio está vazia, só com o pedaço no chão: a luta é
  da Fase 8.
- Os altares devolvem a mão (primeiro demônio) e o pulo (segundo). Quem já
  tinha progresso guarda moeda e níveis, mas recomeça no prólogo, sem o braço.
- Chegar ao HUB já o torna o lugar de volta ao morrer.
- Inimigo morto continua morto ao trocar de área; volta ao descansar ou morrer.
- A revisão do código foi feita pelo próprio Claude, sem um segundo revisor.

### Polimento do boneco (aprovado; ajustes finos quando quiser)

1. Parado e andando: o braço e o pulso da espada parecem naturais?
2. Correndo: a espada fica firme à frente e o corpo reto? Ele ainda se arrasta?
3. **K**: garra, escudo e espada na mão esquerda parecem mesmo segurados?
4. Escudo erguido e frasco na boca: algo atravessa ou dobra errado?
5. Correr com o mouse apontado para outro lado: agora o corpo vira para onde
   vai (decisão do Claude). Atrapalha em alguma situação?

6. Golpe carregado, segurando o botão e no gatilho do controle: a espada sobe
   direto? O golpe leve, num toque, continua igual?

Padrões escolhidos pela pessoa: grama no nível 1, chuva ligada e letras no
segundo tamanho (5x8 no cenário, 3x4 no boneco).

Medido no Chrome, sem limite de quadros e com chuva: 64 FPS parado e 68 com
três inimigos.

**Controle (8BitDo)**: adaptação feita com o Gemini a pedido da pessoa, em
`game/controls/`, aprovada no teste dela. O Claude rodou os testes, mas não
revisou esse código a fundo. A regra "teclado e mouse" do `CLAUDE.md` e a
seção 6 do design ainda não citam o controle.

### Fase 6: níveis e atributos (aprovada; ajustes finos quando quiser)

A tela abre sozinha ao descansar nas mãos de pedra. **W** e **S** escolhem o
atributo, **A** e **D** tiram e põem pontos, **E** confirma (ou levanta, se
nada foi escolhido) e **Esc** levanta. O mouse também funciona. **M** dá 500
moedas, só no laboratório.

1. A tela se entende sem explicação? Falta ou sobra alguma informação?
2. Pôr 2 pontos em Força e lutar com o pesado: dá para sentir que ele cai
   antes (2 golpes carregados, e não 3)?
3. Pôr 8 pontos em Destreza e lutar com o arrastado: ele cai em 2 golpes leves
   emendados, e não 3. Se o segundo demorar a sair, o primeiro golpe da
   sequência se repete e falta um pouquinho.
4. O preço (100, e 12% mais caro a cada nível) parece caro ou barato para o
   que os inimigos pagam (30, 25 e 90)?
5. Abrir a tela em todo descanso incomoda quem só quer descansar?
6. Subir um nível, recarregar a página: tudo volta igual?

Medido no Chrome, sem limite de quadros, com a tela aberta e três inimigos:
69 FPS normal, 69 com chuva, 70 na masmorra. A revisão do código foi feita pelo
próprio Claude, sem um segundo revisor.

Decisões do Claude: quem descansa não é perseguido; trocar de janela fecha a
tela sem cobrar; não dá para desfazer um ponto já pago.

### Fase 5: ciclo souls (aprovada; ajustes finos quando quiser)

**E** usa o que está perto (descansar, recuperar a moeda); **C** bebe o frasco
de cura; **V**, a poção de fôlego; **P** apaga o progresso e começa de novo.

1. Descansar nas **mãos de pedra**: o gesto de ajoelhar e a tela escurecendo
   estão no ritmo certo? Andar ou E levanta.
2. Matar um inimigo: as letras voando até o personagem e o número subindo
   (embaixo, à direita) dão gosto?
3. Morrer com moeda e voltar para buscar: o monte de letras se acha fácil?
   Morrer outra vez antes de pegar apaga o primeiro monte.
4. Beber no meio da luta: 1 segundo parado demais, ou no ponto? Três doses
   são muitas ou poucas?
5. **Fechar a aba e abrir de novo**: tudo volta como estava, no último
   descanso.
6. O preço de cada inimigo (30, 25 e 90) só vai fazer sentido na Fase 6,
   quando a moeda puder ser gasta.

Medido no Chrome, sem limite de quadros, com três inimigos, o descanso aceso e
a moeda no chão: 71 FPS normal, 70 com chuva, 70 na masmorra.

Números e decisões do Claude, fáceis de mudar: os inimigos do laboratório
ficam a mais de 5 m do descanso, para não renascerem em cima de quem descansa;
enquanto se ajoelha, nada machuca. Com um arquivo de uma versão mais nova do
jogo, ele avisa e não grava por cima.

### Fase 4: inimigos comuns (aprovada; ajustes finos quando quiser)

**N** troca os inimigos: nenhum, arrastado, ligeiro, pesado, os três. Com eles
na tela, os bonecos de treino somem. Eles voltam quando o
personagem descansa ou morre.

1. Lutar com cada um sozinho: dá para ver o golpe vindo e esquivar a tempo?
2. O **pesado** só cambaleia com golpe pesado. Isso se percebe, ou parece que
   o golpe leve não pegou?
3. O **ligeiro** recua depois de bater: é divertido ou irrita?
4. Lutar com os três juntos: difícil mas justo, ou fácil ou difícil demais?
5. Chegar por trás sem correr: eles demoram a perceber, como esperado?
6. Andar longe até desistirem: voltam ao posto com a vida cheia.
7. O visual dos três, o jeito de andar e a morte combinam com o clima?

### Fase 3: combate (aprovada; falta testar com calma)

**Clique direito** ataca com a mão direita e **esquerdo**, com a esquerda.
Clique curto = leve; segurar = pesado, ou bloquear, com o escudo. **Q** trava
no alvo, **Tab** troca.

1. Dar dois cliques direitos seguidos num espantalho: os golpes emendam? O
   acerto tem peso, ou a parada é curta ou longa demais?
2. Segurar o clique direito até soltar sozinho: o pesado parece mais forte?
3. Apertar K, travar um boneco com Q e andar em volta dele com o mouse longe:
   ele continua encarando o alvo?
4. Chegar perto do **poste giratório**: dá para ver o aviso antes do golpe?
   Testar a esquiva, e o escudo (K até "escudo", segurar o clique esquerdo).
5. Deixar o poste matar o personagem: a queda e a volta ao começo estão boas?
6. A câmera treme demais, de menos ou no ponto?

No **Ubuntu com touchpad**, o sistema trava o cursor enquanto se digita, e
WASD conta como digitar. Desligar em Configurações, Mouse e touchpad, ou:
`gsettings set org.gnome.desktop.peripherals.touchpad disable-while-typing false`

No **Windows**, tocar Shift cinco vezes seguidas abre a janela das "Teclas
de Aderência". Quem jogar lá precisa desligar esse atalho; se incomodar, a
esquiva ganha uma segunda tecla.

Teclas: 0 (com/sem letras), G (grama), R (chuva), L (masmorra), `-` e `=`
(tamanho das letras), roda do mouse (zoom), F3 (FPS).

## Falhas pequenas conhecidas (revisão da Fase 2)

Nenhuma atrapalha o teste; ficam para quando a pessoa quiser.

- Com o cursor nos pés ou no capuz do personagem, ele ainda vira.
- Shift no mesmo instante em que a janela perde o foco ainda esquiva.
- Dá para subir nas mãos do descanso pulando.
- A luz da masmorra pode tremer de leve em telas acima de 60 Hz.
- O padrão de `ascii_style.gd` ainda diz 6 x 9 (o valor usado é 3 x 4).

## Limites conhecidos da Fase 4

- Os inimigos andam em linha reta e desviam do que está perto. Atrás de um
  muro comprido, desistem e voltam. O mapa de caminhos vem na Fase 7.
- Enquanto volta ao posto, o inimigo não perde vida, mas as faíscas do golpe
  ainda aparecem.

## Fase 8: chefes (aprovada; perguntas abertas)

- **Nomes**: na barra estão `DEMÔNIO` e `DRAGÃO`, provisórios. Quais nomes?
- **Dificuldade**: numa simulação, quem esquiva de 7 em cada 10 golpes vence
  o dragão perto de metade das vezes, em 1,5 a 2 minutos. O demônio é bem
  mais fácil (é o primeiro). Diga se ficou fácil ou difícil demais.
- **Do outro lado da ponte partida** há um baú com 400 de moeda: o prêmio de
  quem volta com o pulo. A Região 2 ainda não existe.

## Fase 9: equipamento (aprovada)

- **Roupa inicial**: o boneco de sempre (já com placas claras) virou a roupa
  inicial, com nomes que combinam com ele: capuz, peitoral gasto,
  braçadeiras gastas, perneiras gastas. Malha e placas aparecem por cima.
- **Ninguém passa do limite de carga ainda**: com tudo o que existe, o
  máximo é 37 de 40 (pesada). A faixa "pesada demais" fica pronta para armas
  futuras.
- **Dragão**: simulado, quem esquiva 7 de 10 golpes vence 56% com a roupa
  inicial, 75% com malha e 64% com placas (placas pesam na esquiva).

## Fase 10: poderes e armas (marcada; teste pendente)

- **Dano das armas novas**: subi para lança 30/32 e montante 60/65 (pesado
  110 a 150). Com os números do plano, a simulação do dragão dava 38% e 26%
  de vitória; agora as duas dão 65% (a espada, 56%).
- **O montante ainda é segurado com uma mão**: as duas mãos ficam para o
  polimento.
- **Ferreiro do HUB**: nome e jeito ainda por decidir (fase futura).

## Fase 11a: o Pântano (esperando teste)

- **Nomes provisórios**: "Pântano", "afogado", "DEMÔNIO DA LAMA".
- **Chefe mais forte que no plano**: danos 34/40/8 (plano: 24/28/5) e
  esperas menores; a simulação dava 85% de vitória, agora 41% (vida 124) a
  66% (com malha). Os avisos não mudaram.
- **FPS da luta com a névoa** não foi medido no navegador (só a área: 89 a
  124 FPS).

## Fase 11b: as Ruínas (esperando teste)

- **Nomes provisórios**: "Ruínas", "sentinela", "CAVALEIRO DO SINO".
- **Cavaleiro mais fraco que no plano**: vida 1100 (era 1500), danos de 13 a
  30 (eram 20 a 42) e esperas maiores. Com os números do plano a simulação
  dava 0% de vitória; agora 34% com a roupa inicial e 70% com malha. Ela não
  conta o aparo, que nele funciona e facilita a luta.
- **FPS da luta com o cavaleiro** não foi medido no navegador (área e luta
  com sentinela: 88 a 154 FPS).

## Decisões que tomei sozinho

Todas dão para desfazer.

- **Godot 4.8** (lançada em 2026-12-10): é a estável mais recente, como o
  plano pede. Para trocar: baixar outra versão e mudar o caminho em
  `tools/godot-path.local`.
- **GUT 9.7.1** (ferramenta de testes): ainda não há versão oficial para a
  Godot 4.8; esta é a da 4.7, e os testes rodam sem erro.
- **Vídeos de referência fora do git** (`examples/` no `.gitignore`): são
  conteúdo de outra pessoa, e o design (seção 5.1) diz para não guardá-los
  no repositório. Continuam na pasta do computador.
- **Teclas `-` e `=` além de `[` e `]`**: no teclado brasileiro os
  colchetes ficam em outro lugar.
- **A fogueira continua acesa na masmorra**: é uma fonte de luz, como uma
  tocha seria.
- **Luz do fogo mais amarelada que a cor `fire`**: com o laranja puro as
  pedras ficavam vermelhas, e vermelho é só do jogador.
- **Letras do personagem em 4 x 6** (eram 6 x 9): no vídeo master elas têm
  metade do tamanho das do cenário, e em 6 x 9 o boneco não se lia.
- **Modelos feitos por código** (`game/dev/models/`): sem programa de
  modelagem e sem asset de terceiros.
- **Com uma mão só, os dois botões do mouse atacam com ela**: o clique
  esquerdo não fazia nada e parecia defeito. Com a segunda mão, cada botão
  volta a ser de uma mão.
- **Bonecos de treino somem quando há inimigos**: a trava de alvo pegava
  neles no meio da luta.
- **Grama em quase todo o chão** (quatro campos): fica mais perto do clima
  pedido e testa melhor a velocidade.
- **Dragão mais leve de bater que no plano**: os danos ficaram uns 20%
  menores e as esperas entre golpes, maiores. Com os números do plano, a
  simulação dava 6% de vitória. Os avisos não ficaram mais curtos.
- **Dragão com ~34 mil triângulos** (o plano dizia 14 mil): abaixo disso as
  placas e o rosto se desfaziam. No Chrome a luta fica em 63 a 67 FPS.
- **O fogo não faz cambalear**: senão o primeiro toque prendia a pessoa no
  jato até o fim.
- **Primeira vez que o fogo aparece** pode dar um tranco curto (um quadro
  de 0,1 s): é o navegador preparando o efeito. Some nas vezes seguintes.
- **Terraços de pedra na aldeia** (três, de 0,9 m): as peças de placas ficam
  em cima, e só se sobe pulando.
- **Aparo sem botão novo**: levantar o escudo na hora certa apara.
- **Poder pede o fôlego inteiro** (golpes comuns saem com pouco): senão o
  poder sairia de graça.
- **Atalho do Pântano** é uma grade no muro velho do meio, que abre do lado do
  descanso e encurta a volta à entrada (não leva direto ao HUB).
- **O cavaleiro é o único chefe que se apara** (cortes e estocada): é um
  duelo de espada e devolve justo os ouvidos, que aumentam o aparo.
- **Cantor mais fraco que no plano**: vida 1100 (era 1300) e golpes uns 10%
  mais leves. Com os números do plano, a simulação dava 9% de vitória para
  quem esquiva 7 de 10 golpes; agora dá 35% com a roupa inicial e 73% com a
  malha. A simulação não conta a lentidão do silêncio.
- **Magia no `R`** (LT e RT juntos no controle), e a chuva do laboratório
  passou para o `B`.
- **Voz escondida na tela de nível** até o altar das Catacumbas ser aceso:
  antes disso seria ponto jogado fora.
- **Nomes provisórios das Catacumbas**: "esqueleto", "foice de osso", "CANTOR
  SEM BOCA", "grito", "lamento", "silêncio".
