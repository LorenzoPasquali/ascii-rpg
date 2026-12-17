# Como montar mapas

> Para quem nunca abriu a Godot. Cada área do jogo é um arquivo de **cena**
> (uma coleção de peças arrumadas no espaço). Mudar um mapa é mudar a posição
> das peças: não precisa escrever código.

## 1. Abrir

No terminal, na pasta do projeto:

```
~/godot/4.8/Godot_v4.8-stable_linux.x86_64 -e --path game
```

Ao abrir, aparecem quatro partes:

| Parte | Onde fica | Para que serve |
|---|---|---|
| **Scene** | à esquerda, em cima | a lista das peças da área aberta |
| **FileSystem** | à esquerda, embaixo | as pastas do projeto |
| Vista 3D | no meio | o mapa, para olhar e arrastar |
| **Inspector** | à direita | os ajustes da peça escolhida |

Em **FileSystem**, abra `world/areas/` e dê dois cliques num destes:

| Arquivo | O que é |
|---|---|
| `prologue.tscn` | o começo: ruínas e a arena do primeiro demônio |
| `hub.tscn` | o pátio dos altares |
| `main_1.tscn` | a aldeia que sobe até a muralha |

Se a vista do meio não mostrar o mapa, clique em **3D**, no alto da janela.

## 2. Olhar em volta

- **Botão do meio do mouse** segurado: gira.
- **Shift + botão do meio**: anda para os lados.
- **Rodinha**: aproxima e afasta.
- Clique numa peça e aperte **F**: a vista vai até ela.

O mapa aparece sem as letras: elas só entram com o jogo rodando.

## 3. Mover, girar, copiar, apagar

1. Clique na peça. Na vista, aparecem três setas: vermelha (X), verde (Y, a
   altura) e azul (Z).
2. **W** é a ferramenta de mover: arraste uma seta.
3. **E** é a de girar: arraste um dos arcos.
4. **Ctrl+D** faz uma cópia no mesmo lugar; arraste a cópia.
5. **Delete** apaga. **Ctrl+Z** desfaz.
6. **Ctrl+S** grava.

As paredes se encaixam numa grade de 2 metros. Para a peça andar de 2 em 2: no
menu **Transform**, em cima da vista, abra **Configure Snap...**, ponha `2` em
**Translate Snap** e ligue o ímã com a tecla **Y**. Desligue para as peças
soltas (barris, pedras).

## 4. Pôr uma peça nova

Arraste o arquivo da peça, do **FileSystem** para a vista. Na lista **Scene**,
deixe-a dentro do grupo que combina com ela (só organização).

**Cenário**, em `world/kit/` e `world/props/`:

| Peça | O que é |
|---|---|
| `ground` | chão. Tamanho em **Size M**; para um andar de cima, altura 3 e **Depth M** 3 |
| `paving` | lajes de 4 x 4 m. A grama se afasta sozinha |
| `wall_tall`, `parapet` | muro de um andar e mureta |
| `stairs` | escada: 4 m de comprimento, sobe 3 m |
| `house_wall_plain`, `_door`, `_window`, `_ruined` | paredes de casa, de 4 m |
| `rafters` | resto de telhado, para uma casa de 4 x 4 m |
| `bridge`, `fence`, `well`, `cart`, `barrel`, `crates` | ponte, cerca, poço, carroça, barril, caixotes |
| `brazier` | fogo num pedestal: ilumina |
| `cloister` | arcos do pátio |
| `wall_straight`, `wall_broken`, `gate_arch`, `tower`, `column` | ruínas |
| `tree_a`, `tree_dead`, `stump`, `rock_a`… `bush_a`… | natureza |
| `limit` | parede invisível, para ninguém sair do mapa |

**Peças que fazem algo**, em `world/kit/`:

| Peça | O que ajustar no Inspector |
|---|---|
| `enemy_spot` | **Type**: Arrastado, Ligeiro ou Pesado. **Group**: quem tem o mesmo nome ataca um de cada vez. Olha para a seta azul |
| `entrance` | **Id**: o nome do lugar onde se chega |
| `area_exit` | **Target Area**: a área de destino. **Target Entrance**: a entrada de lá |
| `gate` | **Id** e **Opens**: por dentro (quem está do lado da seta azul), com um pedaço, nunca, ou da arena (começa aberta e a luta a fecha) |
| `bosses/boss_arena` | **Demon**, **Boss Scene** (o chefe, de `bosses/types/`), **Piece** (o `demon_piece` que ele deixa) e **Door** (uma grade do tipo "da arena"). O chefe nasce no centro, virado para a seta azul; a caixa vermelha é onde a luta começa. Deixe folga entre ela e a porta |
| `chest` | **Id**: um nome que nenhum outro tenha. **Money**: quanto de moeda. **Gear**: `sword` ou `shield` (pode ficar vazio). A frente é a seta azul. Ponha um `paving` embaixo, para o capim não o esconder |
| `altar`, `demon_piece` | **Demon**: de qual demônio é |
| `world/swamp/swamp_water` | **Size M**: tamanho da água rasa e barrenta; deixa o passo mais lento |
| `world/swamp/boardwalk`, `hut`, `reeds`, `swamp_tree` | peças do Pântano (passarela, cabana afundada, juncos, árvore torta) |
| `world/ruins/arch_broken`, `rubble`, `bell_fallen`, `altar_stone`, `statue` | peças das Ruínas. A `statue` é só enfeite, igual ao inimigo **Sentinela** parado: misture as duas |
| `world/catacombs/bone_pile`, `sarcophagus`, `skull_wall` | peças das Catacumbas: monte de ossos, túmulo e painel de caveiras (encoste na parede; a frente é a seta azul). Corredor de 4 m não cabe painel de um lado e ossos do outro |
| `ground` (lama) | marque **Mud** para lama escura |
| `ground_item` | **Id**: um nome que nenhum outro tenha. **Gear** (equipamento, como `mail_head`) ou **Item** (utilizável, como `strength_potion`) e **Count**. O nome aparece em letras quando o personagem chega a 3 m |
| `enemy_spot` (presente) | **Gift** e **Gift Id**: equipamento que cai na primeira morte desse inimigo, uma vez só |

**Área escura** (como o Pântano): na raiz da área, em **Clima**, marque **Dark** e ajuste **View M** (até onde se vê sem os olhos). O `enemy_spot` do tipo **Afogado** fica enterrado até o personagem chegar perto. O tipo **Esqueleto** volta uma vez se cair com golpe leve.

**Lugar que só se alcança pulando**: um `ground` de 5 × 5 m com **Depth** 0,9, subido 0,9 m, com um `paving` em cima e a peça no meio. Da beira a mão não alcança; o pulo (1,2 m) sobe.

O ponto de descanso fica em `world/interact/rest_point.tscn` e precisa de um
**Id** que nenhum outro tenha.

**Ronda de um inimigo**: clique no posto com o botão direito na lista
**Scene**, acrescente um filho do tipo `Marker3D` e arraste-o até onde o
inimigo deve ir. Cada filho é mais uma parada. Sem filhos, ele fica parado.

## 5. Testar

1. **Ctrl+S**.
2. **F5** roda o jogo. Ele abre onde você parou da última vez. O jogo aberto
   pelo editor tem um progresso separado do do navegador.
3. Se algo estiver mal montado (um nome repetido, uma saída sem destino), um
   aviso começando com **mapa:** diz qual é a peça.
4. Para ver no navegador: `tools/export_web.sh`, depois `tools/serve_web.sh`.

Não é preciso refazer mais nada: colisão, luz, letras e o caminho dos inimigos
são calculados quando a área abre.

## 6. Cuidados

- A câmera olha da frente direita para o fundo esquerdo. Muro alto fica melhor
  no fundo (lados do **-X** e do **-Z**); na frente, prefira muretas.
- Até **quatro** fogos aparecem acesos de uma vez, os mais perto da câmera.
- Deixe pelo menos 1,5 m de passagem entre duas peças.
- Deixe os inimigos a mais de 12 m do descanso.
- Nada pode exigir pulo por enquanto: ele volta só depois do segundo demônio.

## 7. Exercício (10 minutos)

Na aldeia (`main_1.tscn`):

1. Ache a carroça perto da entrada e mude-a de lugar.
2. Ponha dois barris ao lado de uma casa.
3. Ponha um `enemy_spot` do tipo Ligeiro atrás dessa casa.
4. Grave, aperte F5 e vá até lá.

Se quiser desfazer tudo depois, é só pedir.
