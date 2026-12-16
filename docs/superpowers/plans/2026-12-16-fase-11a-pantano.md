# Fase 11a — O Pântano: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a primeira região opcional: o Pântano, escuro e com névoa, com
afogados enterrados na lama e um demônio afundado num poço, cheio de olhos,
que devolve os **olhos** (ver longe no escuro e enxergar os afogados
escondidos).

**Architecture:** a área nova (`swamp`) é montada com o kit, como a aldeia,
mais peças novas de pântano. A escuridão vira um clima da `GameArea`
(`dark`, `view_m`), aplicado pelo `World` como na masmorra do laboratório
(sem luar, luz em volta do personagem) e mais uma névoa nas letras que apaga
o que está além do alcance da vista. O afogado é um tipo novo de inimigo com
um estado `BURIED`. O demônio é um `Boss` com cérebro de sempre e um corpo
que mergulha e sobe; os golpes que saem do chão usam um aviso no lugar. Os
olhos são uma habilidade nova (`eyes`) devolvida pelo altar `boss_swamp`.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 5.1, 8 e 10). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md) e
[`docs/guias/como-montar-mapas.md`](../../guias/como-montar-mapas.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p, também na luta com a névoa.
- Nomes no código em inglês; comentários, documentos e textos na tela em
  português do Brasil.
- **Decisões da pessoa (2026-12-16):** começar pelo **Pântano**; o demônio é
  **a coisa afundada na lama, cheia de olhos**; os olhos dão **as duas
  coisas**: ver longe no escuro e ver os afogados escondidos.
- Nomes provisórios: área "Pântano", inimigo "afogado", barra "DEMÔNIO DA
  LAMA", `BossPantano`. Nada de lore inventada.
- Cores: laranja só em fogo e luz; vermelho só na faixa e nas barras de
  vida; o contorno dos afogados é frio (azul-pálido).
- Tudo modelado do zero, por código; comparar com o vídeo master.
- Nada nesta região exige poderes; o pulo ajuda em atalhos, não é obrigatório.
- Os testes gravam em `user://test_save.json`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Morrer dentro da névoa do chefe**: a vista volta ao normal ao renascer
  (Task 5).
- **Afogado enterrado quando se descansa**: volta enterrado, no mesmo lugar,
  e não ataca quem chega descansando (Task 3).
- **Sair do Pântano com a vista curta**: no HUB e na aldeia a vista é a de
  sempre (Task 1).
- **O chefe mergulhar no instante em que morre**: morre à vista, e o pedaço
  aparece no poço, alcançável (Task 5).
- **Arquivo antigo**: os olhos começam desligados; o portão do HUB abre por
  dentro como os outros (Task 6).

---

## Números **[proposta]**

| | |
|---|---|
| Vista sem os olhos | 8 m (névoa apaga o resto) |
| Vista com os olhos | 20 m |
| Contorno dos afogados | a 12 m, só com os olhos |
| Água rasa | anda a 75% |
| Afogado | vida 70, sobe da lama quando o jogador chega a 3 m (aviso de 0,6 s), golpe 20 |
| Inimigos na área | 10 a 12, metade afogados |
| Chefe | vida 1300, moeda 1500, segunda parte na metade |

Golpes do chefe:

| Golpe | Aviso | Dano | Como escapar |
|---|---|---|---|
| Braço do chão | 0,9 s: ondas onde vai sair | 28 | Sair das ondas |
| Varrida de dois braços | 0,7 s | 24 | Esquivar para dentro ou pular |
| Névoa | 1,0 s: incha e cospe | 5 por segundo por 4 s, vista de 3 m | Sair da nuvem |
| Mergulho | 0,8 s: lama borbulha | — | Ele some 1,5 s e sobe em outro ponto do poço |

Segunda parte: dois braços do chão ao mesmo tempo, mergulha mais.

## Estrutura de arquivos

```
game/world/areas/swamp.tscn           a área
game/world/kit/water_shallow.*        água rasa que deixa lento
game/world/kit/boardwalk.tscn, hut_*.tscn, reeds.tscn
game/dev/models/swamp_models.gd       peças do pântano, afogado e chefe
game/enemies/types/drowned.*          o afogado
game/bosses/types/mud_demon.*         o chefe
game/bosses/mud_demon_animator.gd     corpo, olhos e braços
game/bosses/ground_strike.gd/.tscn    aviso no chão e golpe que sai de baixo
game/bosses/mist_cloud.gd/.tscn       a névoa do chefe
game/ascii/ascii_lighting.gdshaderinc + `ascii_view` (névoa das letras)
```

---

### Task 1: Escuro e névoa por área

**Files:**
- Modify: `game/world/areas/game_area.gd` (`dark`, `view_m`), `game/world/world.gd`, `game/ascii/ascii_lighting.gdshaderinc`, `game/ascii/ascii_lighting.gd`, `game/player/player.gd` (lanterna)
- Test: `game/tests/unit/test_darkness.gd`

**Interfaces:**
- Produces: `GameArea.dark: bool`, `GameArea.view_m: float`; uniformes globais `ascii_view_center`, `ascii_view_m`; `World.view_m() -> float` (com os olhos, 20).

- [ ] **Step 1: Testes**: `test_dark_area_turns_off_the_moon_and_lights_the_player`,
  `test_leaving_restores_the_sky`, `test_view_reaches_eight_then_twenty_with_eyes`,
  `test_the_lab_dungeon_still_works`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** A névoa escurece as letras a partir de `view_m`
  até apagar 3 m depois, em volta do personagem.
- [ ] **Step 4: Fotografar** com e sem olhos. Expected: passa.

### Task 2: Peças do pântano

**Files:**
- Create: `game/world/kit/water_shallow.gd/.tscn`, `boardwalk.tscn`, `hut_wall.tscn`, `hut_roof_broken.tscn`, `reeds.tscn`, `swamp_tree.tscn`, `game/dev/models/swamp_models.gd`
- Test: `test_swamp_kit.gd`

- [ ] **Step 1: Testes**: `test_shallow_water_slows_to_75`,
  `test_every_piece_has_collision_and_letters`, `test_boardwalk_is_walkable`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Modelar**: lama escura e brilhante, água rasa reaproveitando a
  água da aldeia, juncos, árvores tortas de raiz exposta, passarela de tábuas
  podres, cabana afundada. Fotografar em letras e comparar com o vídeo master.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 3: O afogado

**Files:**
- Create: `game/enemies/types/drowned.tres/.tscn`, modelos em `swamp_models.gd`
- Modify: `game/enemies/enemy_brain.gd` (`BURIED`), `game/enemies/enemy.gd`, `game/enemies/enemy_animator.gd`
- Test: `test_enemy_brain.gd`, `test_drowned.gd`

**Interfaces:**
- Produces: `EnemyBrain.State.BURIED`, `EnemyData.buried: bool`, `rise_m`, `RISE_S := 0.6`; `Enemy.outline(on: bool)`.

- [ ] **Step 1: Testes**: `test_buried_until_close`, `test_rising_gives_a_warning`,
  `test_buried_cannot_be_locked_or_hit`, `test_rest_buries_it_again`,
  `test_eyes_show_the_outline_at_12_m`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Modelar e animar**: corpo inchado e escorrendo, cabeça baixa;
  sobe da lama em 0,6 s, com bolhas e letras de lama.
- [ ] **Step 4: Rodar e fotografar.** Expected: passa.

### Task 4: Corpo e golpes do chefe

**Files:**
- Create: `game/bosses/types/mud_demon.tres/.tscn`, `game/bosses/mud_demon_animator.gd`, `game/bosses/ground_strike.gd/.tscn`, `game/bosses/mist_cloud.gd/.tscn`, modelos em `swamp_models.gd`
- Modify: `game/bosses/boss.gd` (mergulho: some e reaparece), `game/bosses/boss_move.gd` (tipos `GROUND`, `MIST`, `DIVE`)
- Test: `test_mud_demon.gd`, `test_ground_strike.gd`, `test_mist_cloud.gd`

- [ ] **Step 1: Testes**: `test_the_arm_rises_where_the_ripples_were`,
  `test_the_dive_moves_it_inside_the_pool`, `test_mist_blinds_and_hurts_inside_only`,
  `test_it_never_leaves_the_pool`, `test_phase_two_uses_two_arms`,
  `test_it_is_light_enough`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Modelar**: massa de lama e carne, dezenas de olhos de tamanhos
  diferentes que piscam e seguem o jogador, braços compridos de dedos finos.
- [ ] **Step 4: Fotografar** cada golpe no aviso, no meio e na volta. Expected: passa.

### Task 5: A área e a arena

**Files:**
- Create: `game/world/areas/swamp.tscn`
- Modify: `game/world/world.gd` (`AREAS`), `game/world/areas/hub.tscn` (portão do leste abre por dentro e leva ao Pântano)
- Test: `test_areas.gd`, `test_boss_arena.gd`

- [ ] **Step 1: Testes**: `test_the_hub_gate_leads_to_the_swamp`,
  `test_the_swamp_can_be_crossed_to_the_boss`, `test_the_shortcut_joins_the_hub`,
  `test_the_eyes_go_to_the_altar_and_return_the_sight`,
  `test_dying_in_the_mist_restores_the_view`, `test_the_piece_lies_inside_the_pool`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Montar**: entrada pela passarela, cabanas afundadas, descanso no
  meio, atalho por uma porta que só abre de dentro, poço do chefe no fundo.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 6: Equilíbrio, medição e entrega

- [ ] **Step 1: Simular** o chefe (como o dragão): 70% de esquiva vence entre
  40% e 65%.
- [ ] **Step 2: Medir** no Chrome a 1080p: andando no Pântano, na luta, com a
  névoa. Expected: 60 FPS ou mais.
- [ ] **Step 3: Revisar** contra o Review Focus, com teste antes de cada correção.
- [ ] **Step 4: Atualizar** `docs/pendencias.md`, `docs/guias/o-que-testar.md`,
  guia de estilo, guia de mapas e roteiro; `tools/test.sh` e
  `tools/export_web.sh`.
- [ ] **Step 5: Commit único** (`feat: o Pântano`), push.

## Fora desta fase

O terceiro lugar e as Catacumbas (Fase 11b e 11c); a voz e a magia; nomes
definitivos.
