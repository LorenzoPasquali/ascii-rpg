# Design: jogo souls-like em ASCII 3D (nome provisório: ascii-rpg)

> Documento de design escrito a partir da conversa de brainstorming
> (2026-12-15). **Status: aprovado pela pessoa responsável pelo projeto em 2026-12-15.**
> Serve de base para o plano de implementação em fases e para qualquer
> sessão futura do Claude neste repositório. Marcações usadas:
> **[usuário]** = decisão da pessoa responsável pelo projeto; **[proposta]** = escolha do
> Claude, aceita na conversa mas aberta a mudança; **[a definir]** = ainda
> em aberto, não inventar sem perguntar.

---

## 1. Intenção e porquê

- É o **primeiro jogo** de quem idealizou o projeto, sem experiência
  anterior com desenvolvimento de jogos; o Claude vai escrever a maior
  parte do código e explicar o que está fazendo. **[usuário]**
- A ideia é fazer um jogo que essa pessoa adoraria jogar: ação **souls-like** na vibe
  de **Dark Souls 1**, **dark fantasy**, com o mundo 3D desenhado em
  **caracteres ASCII**. **[usuário]**
- Precisa rodar **no navegador**, para qualquer pessoa jogar mandando um
  link. **[usuário]**
- Sucesso, por enquanto: ter um trecho jogável e divertido no navegador
  que dê para mandar o link para qualquer pessoa, construído em fases
  pequenas, aprendendo junto. **[proposta, não contestada]**

## 2. O jogo em uma frase

Um souls-like **single-player, modo história**, visto de uma câmera alta
na diagonal, num mundo 3D escuro desenhado com caracteres, em que você
parte de um HUB, escolhe caminhos, mata monstros para juntar a moeda
que vira nível, e derruba bosses para liberar o resto do mundo.

## 3. Objetivos, não-objetivos e anti-objetivos

**Objetivos**
- Visual ASCII 3D escuro no espírito dos vídeos de referência (seção 5).
- Combate souls: vida, stamina, esquiva, travar no alvo, uma arma em cada
  mão, bosses com padrões de ataque. **[usuário]**
- Estrutura de mundo com HUB e caminhos (seção 7). **[usuário]**
- Rodar liso no navegador de um PC comum, com teclado e mouse. **[usuário]**
- Cada fase do plano termina com algo jogável no navegador. **[proposta]**

**Não-objetivos (por enquanto)**
- **Online / MMO**: o jogo é só modo história, um jogador. **[usuário]**
- **Celular e toque**: fora por agora. **[usuário]**
- **Controle (gamepad)**: fora por agora. **[proposta]** (o
  sistema de entrada deve permitir adicionar depois sem reescrever.)
- História e mundo detalhados: ficam para uma fase própria. **[usuário]**

**Anti-objetivos (o que faria o projeto fracassar mesmo "funcionando")**
- **Ser uma cópia do jogo de referência.** Os vídeos são de um MMORPG
  ASCII de outra pessoa (canal "Senje"), com página na Steam a caminho.
  Usamos o mesmo **estilo e técnica** (ASCII 3D escuro, grama viva, água
  com reflexo, clima) e o mesmo **tipo** de conteúdo de fantasia sombria
  (floresta, ruínas, esqueletos, pântano), mas **personagens, mapas,
  interface, nomes e textos são nossos**. Não reproduzir layouts,
  personagens ou telas específicas dos vídeos.
- Ficar travado meses em tecnologia sem nada divertido para jogar.
- Visual bonito que não roda no navegador.
- Combate impreciso ou "flutuante": num souls, o combate é o jogo.

## 4. Restrições

- **Engine gratuita**: **Godot 4**, versão estável mais recente
  (conferir a versão atual ao começar). **[usuário, após comparação]**
- **Linguagem: GDScript.** Na exportação para web, C# ainda não é
  suportado de forma confiável na Godot 4. Não usar C# nem extensões
  nativas (GDExtension) que quebrem a exportação web.
- **Renderizador: Compatibility** (WebGL 2), o único usado pela Godot na
  web. Todo shader e efeito precisa funcionar nele. Recursos que exigem
  Forward+/Mobile (ex.: `CompositorEffect`) estão fora.
- **Alvo de desempenho**: 60 FPS num notebook comum (GPU integrada) em
  navegador desktop, tela 1080p. **[proposta]**
- **Exportação web single-threaded** (sem exigir cabeçalhos especiais de
  servidor), para hospedar em lugares simples como itch.io ou GitHub
  Pages. **[proposta]**
- **Salvamento local no navegador** (o `user://` da Godot vira IndexedDB
  na web). Salva sozinho. **[proposta]**
- **Teclado e mouse** (controles na seção 6). **[usuário]**
- **Licenças**: todo asset de terceiros (modelos, animações, fontes,
  sons) precisa ter licença que permita uso em jogo (ex.: CC0, OFL).
  Registrar origem e licença de cada asset num arquivo `CREDITS.md`.

## 5. Visual (direção de arte)

### 5.1 O que os vídeos de referência mostram

Análise quadro a quadro de três vídeos curtos do canal
[Senje (@Ansenje)](https://www.youtube.com/@Ansenje), ~2 minutos no
total. Os vídeos e quadros não são guardados no repositório (conteúdo
de outra pessoa); assista pelos links:

- ["Fixing visual"](https://www.youtube.com/shorts/ZBZ-LdcRZZM): floresta,
  esqueletos, combate, item caído, zoom.
- ["Water reflection test"](https://www.youtube.com/shorts/9aY_LANwN3Y):
  ruínas, lago com reflexo e anéis na água.
- ["Destruction testing"](https://www.youtube.com/shorts/enczz4sBy-s):
  chuva, relâmpago, árvores caindo e pegando fogo.

O que eles mostram:

- **Câmera** alta, olhando na diagonal (3/4 de cima), seguindo o
  personagem. Às vezes aproxima (zoom) e os caracteres crescem junto.
- **Muito escuro**: o brilho médio da tela fica em torno de 13%. Fundo
  quase preto azulado, tons frios (verde, azul-acinzentado) de noite de
  lua.
- **Sólidos são caracteres**: pedra, muralhas, troncos, arbustos e
  personagens são desenhados com glifos de fonte monoespaçada. Partes
  claras usam glifos "cheios" (`@ # W M & $ Q`), partes escuras usam
  glifos ralos (`. , - ~ '`). O brilho vira **densidade** do caractere.
- **Personagens usam caracteres menores** que o cenário, e por isso
  continuam legíveis no meio do ambiente.
- **Grama não é caractere**: são fiapos verdes finos de verdade (linhas),
  muito densos, que balançam com o vento e abrem quando alguém passa, com
  pontinhos brancos brilhando no meio.
- **Água**: superfície com glifos de ondulação (`~ / \ ( ) = -`) em azul
  escuro, reflexo de personagens e da lua, e anéis concêntricos em volta
  de quem entra na água.
- **Clima**: chuva em riscos diagonais finos, respingos `(o)` no chão,
  relâmpago que clareia toda a cena por um instante, raio que derruba
  árvore, e a árvore caída pega fogo com brasas laranja brilhando.
- **Cor com parcimônia**: branco para brilhos e luz; **laranja só para
  fogo e fontes de luz**; uma cor de destaque exclusiva do personagem
  do jogador (no vídeo, a capa vermelha), que nunca se perde na tela.
- **Masmorras**: só um círculo de luz em volta do jogador; o resto preto.

### 5.2 Nossa direção (o que fazemos igual e o que é nosso)

- Seguimos todos os princípios de 5.1: câmera alta, escuridão, glifos por
  brilho, personagens com glifos menores, grama de fiapos, água com
  ondulação e reflexo, chuva, fogo com brilho, luz limitada em masmorras.
- **Cor do jogador**: manto, capuz e cachecol em preto e cinza, num mundo
  mais morto e sem cor viva além do fogo. **[usuário, 2026-12-15]** Só a
  faixa da cintura guarda um vermelho de sangue seco, exclusivo dele.
  **[proposta]**
- **Fonte e conjunto de glifos próprios** (fonte monoespaçada de licença
  aberta, escolhida pelo construtor). **[proposta]**
- **Interface no estilo souls**, não no estilo MMO do vídeo (seção 9).
- **Inimigos comuns sem nome flutuante**: barra de vida aparece em cima
  do inimigo só depois que ele leva dano (como nos souls); nome só para
  bosses. **[proposta]**
- O "guia de estilo" final (paleta exata, rampa de glifos, tamanhos de
  célula) sai da Fase 1 e vira um documento próprio.

### 5.3 Como esse visual é feito (técnica) — decidir no protótipo

O visual é uma **mistura** de técnicas, não um filtro único:

1. Caracteres para os objetos sólidos (com tamanho de célula diferente
   para personagens e cenário).
2. Grama como geometria fina de verdade (muitas instâncias, com vento e
   reação ao jogador).
3. Água com glifos de ondulação + reflexo.
4. Partículas sem ASCII: chuva, respingos, brilhos, brasas.
5. Brilho (glow) em fogo e luzes.

Para o item 1 há três caminhos possíveis, que a **Fase 1** deve testar
e comparar antes de qualquer outra coisa:

- **(a) Pós-processamento em tela**: renderiza o 3D numa `SubViewport` e
  um shader de tela troca cada bloco de pixels por um glifo de um atlas
  conforme o brilho (e a direção das bordas). Simples e bem documentado
  (há shaders ASCII prontos para Godot como ponto de partida). Riscos:
  um único tamanho de célula para tudo, glifos "nadando" quando a
  câmera anda, e separar grama/partículas do efeito exige camadas, com
  cuidado para a ordem de profundidade.
- **(b) Material ASCII por objeto**: cada material 3D escolhe seu glifo
  pela posição na tela, quantizada em células, e pelo próprio brilho
  (com iluminação feita no próprio shader). Profundidade fica correta
  automaticamente e cada objeto pode ter seu tamanho de célula
  (personagem menor), como no vídeo. Riscos: todo material precisa usar
  esse shader, e a iluminação precisa ser controlada à mão.
- **(c) Híbrido**: (a) para o cenário e (b) para personagens.

**Critérios para escolher**: parecer com 5.1/5.2; 60 FPS no navegador
(seção 4); oclusão correta (personagem atrás de árvore some atrás dela);
ser simples o bastante para o resto do projeto conviver com a técnica;
e **funcionar sozinho em qualquer peça ou modelo** que a pessoa
responsável pelo projeto arrastar no editor, sem configuração especial (ver 8.1).
**[proposta: decidir por protótipo, não por opinião]**

## 6. Câmera e controles

- **Câmera alta na diagonal**, seguindo o jogador. **[usuário]** O
  jogador não gira nem afasta a câmera. Aproximação (zoom) fica
  reservada para momentos especiais, como a entrada de um boss.
  **[proposta]**
- **Teclado e mouse.** **[usuário]**

| Entrada | Ação | Origem |
|---|---|---|
| W A S D | mover | **[usuário]** |
| Clique esquerdo | ataque da **mão esquerda** | **[usuário]** |
| Clique direito | ataque da **mão direita** | **[usuário]** |
| Segurar o clique | **ataque pesado**: demora mais, dá mais dano | **[usuário]** |
| Espaço | **pular** | **[usuário]** |
| Shift (tocar) | **rolamento rápido / dash** (gasta stamina, instante de invencibilidade) | **[usuário]** |
| Shift (segurar) | correr (gasta stamina) | **[proposta]** |
| C | usar o utilizável do espaço 1 | **[usuário]** |
| V | usar o utilizável do espaço 2 | **[usuário]** |
| Q | travar / soltar o alvo | **[proposta]** |
| Tab | trocar de alvo travado | **[proposta]** |
| E | interagir / pegar item / descansar | **[proposta]** |
| Esc | menu (inventário, equipamento, escolher utilizáveis, opções) | **[proposta]** |

- **Escudo na mão**: se a mão tem escudo em vez de arma, segurar o
  clique daquela mão **bloqueia** (enquanto segura), em vez de ataque
  pesado. **[proposta]**
- **Para onde o ataque vai** **[usuário: opção "os dois"]**: o
  personagem sempre vira para o **cursor do mouse** e ataca naquela
  direção, enquanto anda livremente com WASD. Com um **alvo travado (Q)**,
  ele fica virado para o alvo, não importa onde esteja o mouse.
- Todas as ações passam pelo `InputMap` da Godot, com nomes de ação
  (`attack_left`, `attack_right`, `dodge`, `jump`, `use_slot_1`…), para
  dar para remapear e adicionar controle/celular no futuro sem mexer na
  lógica do jogo.

## 7. Jogabilidade

### 7.1 Ciclo principal
1. Partir do HUB e explorar uma área. **[usuário]**
2. Matar mobs e juntar a **moeda** (almas, sangue ou outro nome:
   **[a definir]**). **[usuário]**
3. Achar um **ponto de descanso** (equivalente à fogueira; nome
   **[a definir]**). Descansar recupera a vida, reabastece o frasco de
   cura e faz os inimigos comuns voltarem. É lá que se sobe de nível.
   **[proposta]**
4. Gastar a moeda para subir de nível e aumentar atributos. **[usuário]**
5. Derrotar o boss do caminho principal para liberar a próxima região.
   **[usuário]**

### 7.2 Morte **[proposta, estilo DS1]**
- Ao morrer, o jogador volta no último ponto de descanso usado.
- Toda a moeda que ele carregava fica caída onde ele morreu, marcada no
  mundo. Voltando lá, recupera tudo.
- Se morrer de novo antes de recuperar, a moeda caída some para sempre.
- Bosses derrotados não voltam; inimigos comuns voltam ao descansar.

### 7.3 Combate

> Mudança de 2026-12-15 (seção 10): o jogador começa com **uma mão só e sem
> pulo**. A segunda mão volta depois do prólogo, e o pulo depois do `Boss1`.

- **Vida e stamina** **[usuário]**. Atacar, rolar, pular, bloquear e
  correr gastam stamina; ela recupera sozinha quando você para.
  **[proposta]**
- **Uma arma em cada mão** **[usuário]**: clique esquerdo usa a mão
  esquerda, clique direito usa a mão direita; clicar = ataque normal,
  segurar = ataque pesado (mais lento, mais dano). **[usuário]** Com
  escudo, segurar bloqueia. **[proposta]** Aparo (parry) fica para a
  fase de itens, como habilidade de certos escudos. **[proposta]**
- **Rolamento rápido / dash** no Shift, com um instante de
  invencibilidade. **[usuário + proposta]**
- **Pulo** no Espaço. **[usuário]** Visto de cima, a altura do pulo é
  difícil de ler: o personagem precisa de uma **sombra/marca no chão**
  embaixo dele. O pulo abre espaço para buracos, plataformas e quedas
  nos mapas. **[proposta]**
- **Mira e travar no alvo** **[usuário]**: sem alvo travado, o
  personagem encara o cursor do mouse; com alvo travado (Q), encara o
  inimigo travado e um círculo marca o alvo no chão.
- **Utilizáveis (C e V)** **[usuário]**: dois espaços rápidos. O
  jogador escolhe no menu qual item vai em cada espaço. Exemplos dados
  na conversa: poção de vida, poção de aumento de dano, poção
  de recuperação de stamina mais rápida, etc.
- **Frasco de cura**: um item de cura que **reabastece ao descansar**
  (como o Estus), com poucas doses; ocupa um espaço de utilizável como
  qualquer outro item. As outras poções são achadas no mapa e acabam
  quando usadas. **[proposta]**
- Ataques de inimigos e bosses sempre têm um **aviso visual** antes do
  golpe (pose, brilho), para dar para reagir: o jogo é difícil, mas
  justo. **[proposta]**

### 7.4 Níveis e atributos
- Nível sobe gastando a moeda no ponto de descanso; o custo cresce a cada
  nível. Moeda vem de mobs e bosses. **[usuário]**
- Atributos iniciais **[proposta]**: **Vigor** (vida), **Fôlego**
  (stamina), **Força** e **Destreza** (dano e requisitos de armas).
  Atributos de magia (ex.: Fé, Intelecto) entram quando a magia voltar.
- **Poderes** **[usuário, 2026-12-16]**: cada parte demoníaca recuperada
  traz um poder de luta, pago em fôlego (o braço agarra; o joelho salta e
  esmaga). Armas especiais são achadas pelo mundo; um ferreiro no HUB, que
  faz armas de restos de chefe, vem depois.

### 7.5 Itens e equipamento
- Armas (por mão), escudos e peças de armadura (cabeça, peito, mãos,
  pernas). **[proposta]**
- Itens caídos aparecem no chão com o nome; pegar com E. **[proposta]**
- **Consumíveis** coletáveis no mapa (poções de vida, de aumento de dano,
  de recuperação de stamina, etc.), usados pelos espaços C e V.
  **[usuário]**
- Armas escalam com atributos. **[usuário]** (2026-12-16): **peso como no
  Dark Souls** (a carga vestida muda a esquiva; o Fôlego aumenta o
  limite), **sem durabilidade** (nada se gasta) e **duas armas por mão**,
  com troca rápida por tecla.
- **Equipamento muda a aparência do personagem.** **[usuário]** Armas e
  escudos aparecem nas mãos; armaduras aparecem no corpo. O visual de
  cada armadura é desenhado na fase de itens, mas o **boneco do
  personagem já nasce na Fase 2 montado em partes trocáveis** (corpo
  base + cabeça, peito, mãos, pernas, e pontos de encaixe nas mãos),
  para não precisar refazer modelo, esqueleto e animações depois.
  (Leitura do Claude da resposta "inicialmente visível, em outra fase
  fazer o design de itens que devem mudar a aparência".)

## 8. Mundo e estrutura

- **Prólogo**: área curta antes do HUB, que termina no `Boss0`. **[usuário]**
- **HUB** central com ponto de descanso, os altares e a donzela adormecida
  (seção 10), de onde saem os caminhos.
  **[usuário]**
- Caminhos abertos logo de cara **[usuário]**:
  - **Caminho principal (oficial)** → leva ao **primeiro boss**, que
    libera a próxima região da história. Tem itens bons, porém mais
    fracos e mais fáceis de conseguir.
  - **Pântano** → opcional.
  - **Ruínas** → opcional; o demônio é um cavaleiro sem cabeça com um
    sino no lugar. **[usuário, 2026-12-16]**
  - **Catacumbas** → opcional, o caminho **mais difícil**, com os
    **melhores itens**.
- **Atalhos** que voltam para o HUB, como no DS1 (abrir uma porta ou
  descer um elevador que conecta a área de volta). **[proposta]**
- Regiões depois do primeiro boss: **[a definir]**.
- **Áreas separadas** **[usuário]**: cada área é uma cena própria. Ao
  passar de uma área para outra, a tela escurece por ~1 segundo e a
  próxima carrega. A sensação de mundo conectado vem dos atalhos e de
  vistas de longe (ex.: ver o HUB lá embaixo). O salvamento guarda em
  que área o jogador está e o estado de cada área (portas e atalhos
  abertos, itens pegos, bosses mortos). Descansar faz os inimigos
  comuns voltarem em todas as áreas.

### 8.1 Quem monta os mapas **[usuário: "os dois"]**

- O **Claude monta** as áreas (cenas da Godot, que são arquivos de texto).
- A **pessoa responsável pelo projeto também pode montar e ajustar** no
  editor da Godot,
  arrastando **peças prontas** de um kit (chão, paredes, escadas, pedras,
  árvores, portas, ponto de descanso, inimigos, itens).
- Por isso: as peças do kit precisam ser fáceis de encaixar, e o efeito
  ASCII precisa funcionar sozinho em tudo que for colocado (ver 5.3).
- Foi pedido para **entender bem como vai funcionar na hora**: quando a
  montagem de mapas começar (Fase 7), a fase inclui um passo a passo
  guiado, em linguagem simples, de como abrir uma área no editor, colocar
  e mover peças, testar e salvar.

```
                    [ Região 2 ]  ← liberada pelo Boss 1
                         ▲
                     ☠ BOSS 1
                         │ caminho principal (itens bons, fáceis)
 [ Opcional 3 ] ──── ◊ HUB ◊ ──── [ Pântano ]
   (a definir)      (descanso)     (opcional)
                         │
                  [ Catacumbas ]  (mais difícil, melhores itens)
          ···· atalhos voltam para o HUB ····
```

## 9. Interface (HUD) — estilo souls **[usuário: "bem parecido de souls like"]**

- **Canto superior esquerdo**: barra de vida e barra de stamina.
- **Canto inferior esquerdo**: equipamento atual (mão esquerda, mão
  direita) e os dois utilizáveis (C e V) com a quantidade; depois, magia.
- **Canto inferior direito**: quantidade de moeda.
- **Embaixo, no centro**: barra grande do boss com o nome, só durante a
  luta.
- Inimigos comuns: barrinha de vida em cima depois de levarem dano.
- Fonte monoespaçada e barras com cara de ASCII, combinando com o mundo.
  **[proposta]**

```
┌──────────────────────────────────────────────┐
│ ▓▓▓▓▓▓▓▓▓▓▓▓░░░░  vida                         │
│ ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░  stamina                      │
│                                              │
│            ////|||\\\     @@##WM             │
│                  ▬▬▬                         │
│                ( ◎ )   ← alvo travado        │
│                                              │
│ ┌─┐                                          │
│ │⚔│ ┌─┐ ┌─┐         NOME DO BOSS             │
│ └─┘ │▣│ │✚│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░      ☼ 4298│
└──────────────────────────────────────────────┘
```

## 10. História e mundo (em construção)

- A base abaixo foi definida no brainstorming de 2026-12-15 e aprovada pela
  pessoa no mesmo dia. No que falta,
  **não inventar lore, nomes de lugares,
  personagens ou textos definitivos** sem perguntar à pessoa responsável pelo projeto;
  usar nomes provisórios claramente marcados (ex.: `Boss1`, `Opcional3`).
- Tom: dark fantasy, melancólico, mundo decadente (DS1 como referência
  de clima, não de conteúdo).
- **Sentimento no fim do jogo**: esperança (uma luz pequena num mundo
  acabado), com um pouco de vitória amarga (venceu, mas custou caro).
  **[usuário, 2026-12-15; "talvez", pode mudar no brainstorming]**
- **Premissa**: faltam partes do corpo do personagem, que estão com
  demônios. Matando-os ele recupera partes importantes, que passam a servir na batalha.
  Inspiração de clima: o anime *Dororo*, misturado com dark fantasy e
  souls. **[usuário, 2026-12-15]** Só a ideia geral serve de inspiração:
  personagens, trama e demônios são nossos.
- **Como ele começa** **[usuário]**: a esquiva funciona desde o início, com
  próteses, mas ele tem **uma mão só**. Pulo, visão no escuro, percepção e
  magia são recuperados ao longo do jogo. Isto muda as seções 6 e 7.3: a
  segunda mão e o pulo deixam de existir desde o primeiro minuto.
- **Prólogo** **[usuário]**: uma área inicial curta, antes do HUB, que
  termina no primeiro demônio (`Boss0`). Vencê-lo devolve o outro braço, e
  só então o jogador chega ao HUB. A estrutura lembra a abertura de Dark
  Souls 1; área, demônio e cena são nossos.
- **Altares no HUB** **[usuário]**: há um altar para cada demônio. O jogador
  entrega ali o pedaço que tirou do demônio e recupera uma parte do corpo.
  - O braço volta no primeiro altar, logo na chegada ao HUB.
    **[proposta]**
  - Os altares ainda apagados mostram quantos demônios faltam.
    **[proposta]**
- **O preço: a humanidade** **[usuário]**: o pedaço entregue no altar é do
  demônio, então a parte que volta não é bem dele. A cada altar ele fica
  mais forte e mais parecido com o que caça, e isso aparece no corpo.
  - Cada parte do boneco (seção 7.5) precisa de duas versões: prótese e
    demoníaca. A armadura cobre a parte, mas alguma marca continua visível.
    **[proposta]**
- **A origem** **[usuário]**: ele mesmo entregou as partes do corpo, num
  pacto para salvar algo. Deu errado e o mundo escureceu. O jogo é ele
  consertando o próprio erro, e o jogador descobre isso aos poucos.
  - Contado por pistas em itens e falas, sem cenas longas. **[proposta]**
- **Por quem** **[usuário]**: ele fez o pacto para salvar um grande amor,
  que estava morrendo. Funcionou pela metade: essa pessoa está no HUB,
  viva, mas presa ou adormecida. A cada altar ela melhora um pouco, enquanto
  ele fica menos humano.
- **Final com escolha** **[usuário]**: a pessoa acorda e o jogador decide:
  **ficar**, arriscando que o mundo escureça de novo, ou **partir** e deixar
  a luz. São dois finais.
- **Qual parte cada demônio guarda** **[proposta do Claude, aceita; o joelho
  é do usuário]**. Nomes provisórios:

  | Demônio | Onde | Parte | O que devolve |
  |---|---|---|---|
  | `Boss0` | Prólogo | Braço | a segunda mão |
  | `Boss1` | Caminho principal | Joelho | pulo, que dá passagem para a próxima região |
  | `BossPantano` | Pântano (opcional) | Olhos | enxergar longe no escuro |
  | `BossOpcional3` | Terceiro lugar (opcional) | Ouvidos | perceber golpes antes |
  | `BossCatacumbas` | Catacumbas (opcional) | Voz | magia |
  | `BossFinal` | Última região | Coração | leva à escolha final |

  Quem pula os opcionais chega ao fim mais fraco, porém mais humano.
- **Protagonista** **[usuário]**: sem rosto e sem gênero dito. Capuz e
  próteses; um boneco só. Os textos do jogo nunca dizem se é homem ou
  mulher (o "ele" deste documento se refere a "o personagem").
- **O grande amor** **[usuário, fixo]**: uma donzela de cabelos loiros.
  - O cabelo é um dourado pálido, cor exclusiva dela, bem diferente do
    laranja do fogo. **[proposta]**
- **Inimigos comuns** **[usuário]**: pessoas que se perderam quando o mundo
  escureceu, ou seja, que pagaram pelo pacto. Cada área as transformou de um
  jeito próprio (ex.: afogados no Pântano, ossos nas Catacumbas). No começo
  parecem só monstros; as pistas mostram quem foram.
  - Inimigos raros e mais fortes: outros que também fizeram pactos, com
    golpes parecidos com os do jogador. **[proposta, ainda não confirmada]**
- **Em aberto [a definir]**: nomes (lugares, demônios, a donzela, a moeda, o
  ponto de descanso), como é o terceiro lugar opcional e a última região.
- A história vira uma fase própria do plano.

## 11. Abordagens consideradas

| Decisão | Opções | Escolha | Por quê |
|---|---|---|---|
| Engine | Godot 4, Unity, Unreal 5, código web puro (Three.js) | **Godot 4** **[usuário]** | Gratuita de verdade, leve, roda na web, mais fácil para iniciante, e cenas/scripts/shaders são texto simples que o Claude lê e edita. Unreal não exporta para web e mira realismo (que o ASCII descarta). Unity funciona mas não ganha em nada relevante e é mais pesada. Web puro seria o mais leve, mas sem editor visual de mapas. |
| Online | MMO real, online leve (mensagens/fantasmas), solo | **Solo, modo história** **[usuário]** | MMO exigiria servidor 24h, contas, banco de dados e combate decidido pelo servidor (ruim para timing souls). |
| Câmera | Alta na diagonal, atrás do ombro | **Alta na diagonal** **[usuário]** | ASCII fica legível, é o visual da referência, bem mais simples e cabe num primeiro jogo. Perde a escala de "olhar para cima" para bosses gigantes. |
| Técnica ASCII | Pós-processo, material por objeto, híbrido | **Decidir no protótipo da Fase 1** **[proposta]** | Ver 5.3. |
| Mundo | Contínuo (sem carregamento), áreas separadas | **Áreas separadas** **[usuário]** | Contínuo causa travadas na web (exportação single-threaded) e é bem mais difícil. Atalhos e vistas mantêm a sensação de mundo conectado. |
| Quem monta os mapas | Só o Claude, só a pessoa responsável, os dois | **Os dois** **[usuário]** | Claude monta; a pessoa responsável ajusta e cria com peças prontas no editor (8.1). |
| Aparência do equipamento | Só números, visível | **Visível** **[usuário]** | Boneco em partes trocáveis desde a Fase 2; visuais desenhados na fase de itens. |
| Plataforma | Navegador desktop, celular, download | **Navegador desktop, teclado e mouse** **[usuário]** | Plano B se a web não aguentar: exportar para download (Windows/Linux/Mac) sem trocar de engine. |

## 12. Fases (visão geral)

O plano detalhado fica no documento de plano. A ordem de alto nível
abaixo respeita o que foi pedido: núcleo do jogo, depois **design de
boss**, depois **itens**, depois **poderes/armas**. **[usuário + proposta]**

0. **Preparação**: Godot instalada, projeto criado, cena vazia exportada
   e aberta no navegador, publicação simples funcionando.
1. **Protótipo do visual ASCII** (decisivo): cena de teste com pedra,
   árvore, grama, água, chuva e um boneco andando; escolher a técnica
   (5.3), medir FPS no navegador, escrever o guia de estilo.
2. **Personagem e câmera**: andar, correr, pular (com sombra no chão),
   rolamento/dash, stamina, câmera alta,
   colisões; boneco montado em partes trocáveis (7.5).
3. **Combate base**: clique esquerdo/direito para cada mão, segurar
   para ataque pesado, uma arma em cada mão (armas fixas de teste),
   bloqueio com escudo, dano, vida, morte, travar no alvo, boneco
   de treino.
4. **Inimigos comuns**: IA simples (patrulhar, perseguir, atacar com
   aviso), 2–3 tipos.
5. **Ciclo souls**: ponto de descanso, frasco de cura, espaços de
   utilizáveis C e V, moeda dos mobs,
   moeda caída na morte, inimigos voltando, salvar no navegador.
6. **Níveis e atributos**: subir de nível no descanso, Vigor, Fôlego,
   Força, Destreza.
7. **HUB e caminho principal** (fatia jogável): kit de peças para montar
   mapas, troca de área com tela escurecendo, o HUB e a primeira área do
   caminho principal, com atalho; passo a passo guiado de como montar e
   ajustar mapas no editor (8.1).
8. **Design do primeiro boss**: arena, padrões de ataque com fases,
   barra de boss, recompensa, liberar a próxima região.
9. **Itens e equipamento**: armas, escudos, armaduras (com visual
   próprio no personagem), poções e outros consumíveis, aparo em
   escudos, itens no chão, inventário, escala com atributos, itens
   espalhados pelos caminhos.
10. **Poderes e armas especiais**: magias/habilidades e seus atributos.
11. **Regiões opcionais**: Pântano, terceiro lugar e Catacumbas.
12. **Clima e destruição**: relâmpago, árvore que cai e queima (a chuva
    básica já entra na Fase 1).
13. **História e mundo**: lore, textos de itens, NPCs.
14. **Som e música**.
15. **Polimento e lançamento** na web.

Depois (fora do escopo atual): controle (gamepad), celular.

Cada fase termina com algo **jogável no navegador** e com o que mudou
explicado em linguagem simples para a pessoa responsável pelo projeto.

## 13. Como cada fase é testada **[proposta]**

- A pessoa responsável pelo projeto **instala a Godot no próprio
  computador**: é lá que a sessão do Claude roda o jogo, os testes e a
  exportação web (pela linha de comando da Godot), e é lá que se joga. A Fase 0 começa
  perguntando o sistema operacional e guiando a instalação.
- **Quem julga** se o visual "está certo" e se o combate "está bom" é a
  pessoa responsável pelo projeto, jogando a exportação web no navegador do próprio
  computador (servida localmente). O Claude não consegue ver o jogo
  rodando nem medir FPS real; por isso, toda fase termina com um pedido
  claro do que deve ser testado e observado.
- Versões de teste mostram um **contador de FPS** na tela, para o número
  poder ser informado.
- A **lógica** (stamina, dano, custo de nível, salvar/carregar) tem
  testes automatizados que o Claude roda sozinho.
- **Link público** para compartilhar: itch.io por padrão (funciona mesmo
  com o repositório privado); GitHub Pages só se o repositório for
  público.

## 14. Riscos técnicos

1. **Desempenho na web** (o maior): grama densa + efeito ASCII + brilho
   em WebGL 2. Mitigação: a Fase 1 mede antes de tudo; o próprio ASCII
   permite renderizar o 3D em baixa resolução; densidade de grama
   ajustável.
2. **Limites do renderizador Compatibility**: alguns efeitos podem não
   existir ou funcionar diferente. Mitigação: testar cada efeito no
   navegador logo que ele nasce, não só no editor.
3. **Combate com teclado e mouse**: mira, travar no alvo, pulo e dash
   precisam ser bons vistos de cima. Mitigação: testar o "sentir" cedo
   (Fase 2–3).
4. **Escopo**: um souls inteiro é grande. Mitigação: fases pequenas,
   cada uma jogável; regiões e conteúdo depois do núcleo.

## 15. O que fica a critério de quem constrói

- Estrutura de pastas e arquitetura dos scripts (sugestão: projeto Godot
  numa pasta `game/`, separado de `docs/`).
- Escolha da técnica ASCII dentro dos critérios de 5.3.
- Fonte monoespaçada (licença aberta) e rampa de glifos.
- Origem dos modelos 3D e animações (pacotes CC0, formas simples, ou
  Blender), desde que com licença registrada em `CREDITS.md` e que o
  boneco do jogador permita trocar partes (7.5).
- Números de balanceamento (dano, custos de stamina, curva de nível).
- Ferramenta de testes automatizados para a lógica (ex.: GUT ou
  gdUnit4) e como rodar a Godot pela linha de comando para testes e
  exportação.
- Onde hospedar a versão web (itch.io ou GitHub Pages).
