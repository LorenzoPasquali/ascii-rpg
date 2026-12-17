# Guia de estilo visual

Valores escolhidos na Fase 1. Os números moram em
`game/ascii/ascii_style.tres` (letras e paleta, com os padrões em
`ascii_style.gd`); este guia explica como usá-los.

## Como fazer uma peça nova ficar certa

Monte a peça com formas 3D e dê a ela um `StandardMaterial3D` (o material
comum da Godot) com uma cor. Só isso: ao carregar, o jogo troca o material
pelo que desenha letras. Peças claras viram letras cheias, peças escuras
viram pontinhos. Se a peça faz parte de um personagem, ponha o nó principal
no grupo `ascii_character`, e as letras ficam menores.

## Letras

| | Pixels a 1080p |
|---|---|
| Cenário | 5 x 8 |
| Personagens | 3 x 4 |

Esses tamanhos são multiplicados pela escala da tela (125%, 150%…) e pela
aproximação da câmera. No navegador, `DisplayServer.screen_get_scale()`
devolve a escala certa.

- **Fonte**: JetBrains Mono Bold, licença OFL-1.1.
- **Rampa**, do mais ralo ao mais cheio (começa com espaço):

```
 `.-',:_;~!^<>=+*?r|/\)(vcxzuyi][nesoa3hkw#5pqmbd%GH08&DRQMNB$W@
```

- **Mistura**: cada célula sorteia uma letra entre as vizinhas de mesmo
  peso (`ascii_varied_index`), para nenhuma faixa virar a mesma letra
  repetida. O quase-escuro fica quase vazio.
- **Letras coladas no mundo**: no cenário, cada letra tem um lugar fixo na
  peça, que só depende de para onde a câmera olha, nunca de onde ela está.
  Andando, nenhuma letra escorrega nem troca; o que está longe tem letras
  menores. Só girar a câmera ou dar zoom as rearruma. O personagem e os
  inimigos continuam com a grade da tela.
- **Gerar de novo** (abre uma janela por um instante):
  `"$(cat tools/godot-path.local)" --path game -s res://dev/build_glyph_atlas.gd`
  e depois `tools/test.sh`.

## Modelos

As peças são modeladas por código, somando volumes, e pintadas nos
vértices: `game/dev/models/hero_models.gd` (boneco) e `prop_models.gd`
(cenário). Para gerar de novo, trocando `boneco` por `cenario` se for o caso:

```
"$(cat tools/godot-path.local)" --headless --path game -s res://dev/build_models.gd -- boneco
```

No boneco, cada parte é uma lista de camadas (forma e cor): pano por baixo,
placa por cima, correias e frisos por último. O que faz ele ser lido de longe
é o contraste entre camadas vizinhas (metal claro, pano escuro), não o
detalhe miúdo. O manto e as pontas do cachecol têm ossos (`ClothChain`), e a saia
é de quatro painéis que as coxas empurram. A passada é conta, em `gait.gd`.

- Material das peças pintadas: `game/materials/painted.tres`.
- Pano ou chapa fina precisa de pelo menos duas vezes o tamanho da grade
  (`cell`) de espessura, senão a malha sai furada.
- Peça de cenário: até 12 mil triângulos.
- A transparência da cor do vértice guarda o **vento**: 1 = firme, 0 =
  balança inteiro. Usada na barra do manto, no cachecol e nas folhas.
- **Poeira** (`game/player/player_dust.tscn`): letras `%=~-`, da cheia à
  rala. Não usar `*` nem `o`, que são das flores.

### Corpo e armas

- **Mão é peça separada** (`fist`, `fist_demon`, `hand_demon`): fecha no cabo e
  gira com a arma. A lâmina sai do **antebraço**, erguida de 44° a 50° pelo
  pulso; nunca prender a arma no espaço, senão o pulso quebra ao balançar.
- Mão e pulso têm **alvo** (`_reach`): diga onde a mão fica e o ombro e o
  cotovelo se dobram sozinhos. O cotovelo fica perto das costelas.
- **Escudo** vai na correia do antebraço, com a mão na alça. Na guarda, a
  espada recua e abre para fora, sem atravessar as tábuas.
- **Pano sobre pano** (pontas do cachecol em cima do manto) usa os mesmos ossos
  do de baixo e `ClothChain.drape`: só se descola para fora.
- A perna de pau tem dobradiça no joelho e sai do chão a cada passo.
- Correndo, o corpo aponta para onde vai, mesmo com o mouse em outro lado.

## Cores

| Nome | Cor | Uso |
|---|---|---|
| `background` | `#05070b` | fundo e vazio entre as letras |
| `moon` | `#8fa3b8` | luar |
| `ambient` | `#10161c` | luz geral, bem fraca |
| `player` | `#8a0b0b` | sangue seco, **só no jogador**, e só na faixa da cintura |
| `fire` | `#ff7a1a` | laranja, **só em fogo e fontes de luz** |
| `highlight` | `#e8f0ff` | brilhos |
| `water` | `#1c3550` | água |
| `grass` | `#434a3a` | grama, quase sem verde |
| `stamina` | `#7f9a6b` | barra de stamina |

- A luz que o fogo joga nas coisas é mais amarelada (1; 0,62; 0,3): com o
  laranja puro, as pedras ficavam vermelhas.
- **Mundo morto** (pedido da pessoa, 2026-12-15): grama, folhas e musgo em
  cinza-oliva, metade das árvores sem folha. O fogo é a única cor viva.
- **Roupa do jogador**: manto, capuz e cachecol em preto e cinza-carvão. O
  que o separa do fundo é o contorno de luar do material de personagem.
- Brilho médio da tela: perto de 10 a 15%.

## Grama, chuva e masmorra

- **Grama**: nível 2 (60 fiapos por metro quadrado). O nível 3 (150) ficou
  demais. O nível 1 (20) é a reserva se faltar velocidade. Fiapos são
  riscos retos; no meio deles, flores de letra (`*`, `o` e `o*o`).
- **Chuva**: boa com e sem; varia conforme a área ou o momento.
- **Masmorra**: sem luar nem luz ambiente. O jogador carrega uma luz de 9 m,
  energia 2,8, cor `#ffdcb0`; tochas e fogueiras continuam acesas.
- **Câmera**: 40° de inclinação, a 12 m, a pedido da pessoa (era 55° a
  14 m, "muito de cima"). Anda solta, sem encaixar nas letras.
- **Buraco na frente do jogador**: peças com mais de 1,3 m que ficam entre
  a câmera e ele somem em volta dele (`ascii_object_peek.gdshader`).

## Combate

| Efeito | Letras | Cor |
|---|---|---|
| Rastro da arma | `- / \| \`, no rumo do corte; some em 0,2 s | osso claro |
| Faíscas do acerto e do bloqueio | `* + ' .`, na direção do golpe | osso claro |
| Anel do alvo travado | `- = ~` no chão, girando devagar | osso claro |
| Barras de vida (jogador e inimigos) | blocos; o que se perdeu fica apagado por 0,5 s | vermelho `#c7211f` [usuário, 2026-12-15] |

- Nada de vermelho nem laranja nos efeitos de golpe. As barras de vida são a
  única exceção ao vermelho só no jogador.
- No acerto, só quem bate e quem apanha congelam (0,04 a 0,10 s); o mundo
  continua. A câmera treme e volta sozinha, sem mexer na mira.
- Todo golpe tem pose armada e pose passada, em `attack_poses.gd`. O preparo
  precisa se ler parado, só pela silhueta.
- Quem bate no jogador avisa antes, com movimento e luz fria.

## Inimigos

- Cada tipo se reconhece pela silhueta, de longe: o arrastado é um gancho que
  puxa uma viga, o ligeiro é baixo e comprido, o pesado é um bloco.
- Rosto sempre coberto ou apagado. Sem vermelho nem laranja no corpo.
- Panos e pele claros no modelo: com a luz da lua, cor escura some na grama.
- Até 15 mil triângulos por inimigo. `enemy_models.gd` modela com detalhe e
  simplifica a malha no fim.
- O aviso do golpe é pose armada mais um brilho frio que cresce até o golpe.
  Nunca menos de 0,45 s.
- Morto, cai para onde foi empurrado e se desfaz em letras cinzentas.
- A barrinha de vida só aparece depois do primeiro dano e some em 4 s.

## Chefes

- Feitos por código, como o resto: `dev/models/boss_models.gd` (demônio do
  prólogo) e `dev/models/dragon_models.gd` (dragão). Gerar de novo com
  `-- chefes` ou `-- dragao` em `dev/build_models.gd`.
- Dragão: ardósia escura, barriga e chifres cor de osso, asas de couro
  cinza-arroxeado; olhos frios, sem cor. O joelho roubado é pálido, de pele
  de gente, amarrado com corda: tem de destoar.
- O fogo é o único laranja da luta: chama, letras `& * + .` e a luz que ele
  joga no chão. O aviso dos golpes é o brilho frio de sempre.
- Barra do chefe: embaixo, no centro, vermelha, 40 blocos, nome provisório
  em maiúsculas.

## Armaduras

- Feitas por código em `dev/models/armor_models.gd` (`-- armaduras` em
  `dev/build_models.gd`). Cada peça troca a malha de uma parte do boneco
  (`GearData.looks`, "encaixe/nó" → malha); o boneco de sempre é a roupa
  inicial.
- **Malha**: anéis miúdos cinza-foscos onde havia pano; coifa no rosto,
  dentro do capuz.
- **Placas**: aço escuro e batido, rebites claros, elmo fechado com fenda.
  Mais escuro que as placas claras da roupa inicial: lê como "outro nível".
- Sempre à mostra: o braço demoníaco, a perna de pau e a faixa vermelha.
- Ícones na tela são letras: `^` cabeça, `#` peito, `%` mãos, `=` pernas,
  `/` `†` armas, `◊` escudo, `ψ` garra, `!` poção de força.

## Poderes e armas especiais

- Poderes das partes demoníacas: aviso com o brilho frio de sempre, golpe
  curto e volta lenta. Ícones: `&` agarrão, `*` salto esmagador.
- Lança (`↑`): haste de madeira clara o bastante para aparecer nas letras
  (fina some), ponta em folha. Montante (`‡`): lâmina larga e gasta, guarda
  reta; o pesado treme a câmera.
- Modelos em `dev/models/weapon_models.gd` (`-- armas`).

## O Pântano

- Escuro e com névoa: sem os olhos, 8 m de vista; com eles, 20 m. A luz em
  volta do personagem é a única fora dos braseiros.
- Lama escura, água barrenta sem reflexo, juncos, árvores tortas com musgo
  pendurado, passarelas podres, cabanas afundadas.
- Afogado: corpo inchado, pele lavada, algas no cabelo. Enterrado, os olhos
  o mostram como `( ~ ~ )` em azul-pálido.
- Demônio da lama: monte de carne e lama com dobras, olhos saltados que
  seguem o jogador (metade só abre na segunda parte), boca de dentes tortos,
  braços de tendão. Névoa em letras escuras `@ % : .`.

## As Ruínas

- Templo caído sob luar forte, sem chuva: pedra clara com veios, rachaduras
  e musgo em cima. Modelos em `dev/models/ruin_models.gd` (`-- ruinas`).
- Sentinela e estátua de enfeite usam as mesmas malhas, a mesma pose e as
  mesmas letras: não pode dar para distinguir parado.
- Cavaleiro do sino: placas antigas, tabardo rasgado, sino de bronze
  esverdeado no lugar da cabeça, que balança com o corpo. A badalada é um
  anel de letras `O o ° .` claras e frias.
- Aviso dos ouvidos: `»` azul-pálido em volta do meio da tela, longe das
  barras, no máximo três.

## As Catacumbas

- Escuro total com vista de 8 m, como no Pântano, mas em corredores de pedra.
  Os braseiros marcam encruzilhadas, o descanso e a porta da arena.
- Ossos em marfim sujo (`#cfccbf`), nunca branco puro. Caveiras em painéis
  nas paredes, em fileiras: de longe viram textura.
- A voz é azul muito claro, feita de letras soltas: leque no grito (`AOo.`),
  rastro no lamento (`S~-.`) e anel baixo no silêncio (`·.°-`). As mesmas
  formas servem ao jogador e ao chefe.
- Cantor: alto, pálido, rosto liso de olhos fechados e sem boca; gargantas
  com dentes em ziguezague no peito; túnica cinza até o chão.
- Modelos em `dev/models/bone_models.gd` (`-- ossos`).

## Ciclo souls

| Efeito | Letras | Cor |
|---|---|---|
| Moeda voando e moeda caída | `& 8 * .` | azul muito claro, luz fria |
| Espaços C e V | caixa `╭ ─ ╮`, tecla em cima e quantidade embaixo | azul claro |
| Moeda que se carrega | `◈` e o número, sem nome | azul claro |

- Descanso: duas mãos de pedra em concha, com a chama entre elas, abertas para
  a câmera. Nunca usado, só uma brasa; usado, chama alta.
- Nada de `$`: lembra dinheiro de hoje.
- Beber e descansar têm pose própria: a espada vai para a cintura no gole, e
  ele se ajoelha no joelho bom, com a perna de pau esticada.
- A tela só escurece depois que o gesto de ajoelhar já se viu.

## Telas

- Moldura de letras (`╭ ─ ╮ │`), texto azul claro sobre fundo quase preto e
  meio transparente. O que está escolhido ou vai mudar fica mais claro; o que
  não dá para fazer fica apagado. Nunca vermelho.
- À esquerda, sem cobrir o personagem nem o fogo. O jogo continua atrás.
- Tudo que o teclado faz, o mouse também faz.
- A posição fica no `hud.tscn`, e não na raiz da cena da tela: a exportação
  web descarta a da raiz.
- As barras de vida e de stamina ganham um bloco a cada 10 pontos acima de 100.
- Ao subir de nível, a moeda voa do personagem para o fogo, que sobe um pouco.

## Mapas

- Grade de 2 m; andar de 3 m; escada de 4 m de comprimento. O terreno sobe para
  o fundo da câmera (-X e -Z).
- Madeira e reboco são pintados bem mais claros do que parecem no jogo: em
  letras, o escuro engole a forma.
- Lajes afastam a grama (grupo `covers_grass`); nas frestas sobra um fiapo.
- O que fica entre a câmera e o personagem abre um buraco de letras: peças com
  mais de 1,3 m, o chão dos andares de cima, a grama, e as do grupo `ascii_peek`.
- Dourado pálido: só no cabelo da donzela.
- Nomes de área (`prologue`, `hub`, `main_1`) nunca aparecem na tela.
- Como montar: `docs/guias/como-montar-mapas.md`.

## Camadas e grupos

| Tipo | Nome | Uso |
|---|---|---|
| Camada 1 | `solids` | tudo que vira letra |
| Camada 2 | `fx` | grama, água, partículas, halos |
| Camada 3 | `reflection_only` | só o reflexo da água vê (a lua) |
| Grupo | `ascii_character` | personagens: letras menores |
| Grupo | `ascii_skip` | nunca converter |
| Grupo | `ascii_peek` | peça baixa que também abre o buraco |
| Grupo | `covers_grass` | laje de 4 x 4 m: a grama não nasce |
| Grupo | `ascii_light` | `OmniLight3D` que ilumina o mundo (até 4 por vez) |
| Grupo | `ascii_moon` | a luz do luar |
| Grupo | `water_area` | área de água |
| Grupo | `player` | o jogador |
| Grupo | `lock_target` | quem pode ser travado como alvo |
| Grupo | `enemy` | inimigos vivos na cena |
| Grupo | `interactable` | o que o E usa: tem `prompt`, `can_interact`, `interact` |
| Grupo | `rest_point` | pontos de descanso, com `id` único |
| Grupo | `solid` | peças que ganham colisão sozinhas |
| Física 1 | `world` | chão, paredes e peças sólidas |
| Física 2 | `player` | o jogador |
| Física 3 | `enemies` | inimigos |
| Física 4 | `water` | áreas de água |

A câmera do jogo **não pode** enxergar a camada 3 (`cull_mask = 0b011`): é
por ela que o material sabe que está sendo desenhado num reflexo.

## Uniformes globais

Valores que todos os shaders leem: `player_position`, `ascii_glyph_atlas`,
`ascii_glyph_count`, `ascii_background`, `ascii_moon_dir`,
`ascii_moon_color`, `ascii_ambient`, `ascii_light_0..3` e
`ascii_light_color_0..3`,
`player_shadow` (x, altura do chão, z, raio) e `player_shadow_ring`.
