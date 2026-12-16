# Fase 9a — Baú e inventário: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** abrir baús nas casas da aldeia, achar uma espada rara e escolher, numa
tela de inventário, o que vai em cada mão.

**Architecture:** cada equipamento é um `GearData` (nome, texto, mãos, arma),
listado num `GearCatalog`. O `Progress` guarda o que a pessoa tem e o que está
em cada mão. O `Player` só obedece ao `Progress`. `Chest` é mais uma peça do kit
de mapas, e `InventoryPanel` só desenha e lê teclas.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 6, 7.3, 7.5 e 9). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

**Por que antes da Fase 8:** pedido da pessoa em 2026-12-15 (opção A): o
inventário é necessário, e o primeiro chefe fica melhor com escolha de arma.

> **Mudança pedida pela pessoa em 2026-12-15, depois de ler o plano**: em vez
> de uma espada rara nova, o jogo **começa com uma espada enferrujada e partida
> no meio** (`rusty_sword`, com o dano de antes), e a **espada que já existia**
> (`sword`) é o prêmio de um baú fácil de ver, mais forte: leve 30 e 32, pesado
> até 85, alcance 2,2 m. Isto substitui a seção "A espada rara" e a Task 5. A
> pessoa também pediu **letras fixas no chão e nas paredes** ao andar, feito
> junto (ver o guia de estilo). O baú da espada ficou na aldeia de baixo.

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p.
- Nomes no código em inglês; comentários e documentos em português.
- Nada de nome inventado: na tela, `espada`, `espada rara`, `escudo`, `garra`.
- Os textos nunca dizem se o personagem é homem ou mulher.
- Vermelho só na faixa do personagem e nas barras de vida; laranja só no fogo.
- Tudo funciona no **teclado, no mouse e no controle**.
- Progresso das fases anteriores **continua valendo**: quem não tem inventário
  no arquivo começa com a espada na direita e a garra na esquerda.
- Os testes gravam em `user://test_save.json`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Arquivo antigo, ou com item que não existe mais**: abre com a espada na
  mão, sem quebrar (Task 1).
- **A mesma espada nas duas mãos**: só há uma, então ela troca de mão (Task 1).
- **Abrir o baú e fechar a aba logo em seguida**: o item está guardado, e o baú
  não dá o prêmio duas vezes (Task 3).
- **Apanhar ou morrer com a tela aberta**: ela fecha e o jogo segue (Task 4).
- **Trocar de arma no meio de um golpe, ou bebendo**: não acontece, e nenhuma
  arma some da mão (Task 2).

## O que vai existir

### Os baús

Três, sempre dentro de casas, para premiar quem entra:

| Onde | O que tem |
|---|---|
| Aldeia de baixo, casa do canto leste | 150 de moeda |
| Andar do meio, casa isolada a leste | **a espada rara** |
| Alto, casa perto do atalho | o **escudo**, que hoje só existe no laboratório |

Perto do baú aparece `[E] abrir`. A tampa sobe, letras claras voam até o
personagem e um aviso mostra o que ele ganhou. Aberto, fica aberto para sempre.
Baú é de madeira e ferro, sem brilho de ouro.

### A espada rara (a pessoa escolhe)

| | Como é | Como luta |
|---|---|---|
| **A (recomendada)** | Espadão largo e gasto, quase da altura do personagem | Lento e pesado: menos golpes, cada um vale mais, alcança longe. Cresce com **Força** |
| B | Lâmina fina e curva | Rápida e curta: três golpes emendados, gasta pouco fôlego. Cresce com **Destreza** |
| C | Espada partida, com a ponta quebrada | Alcance curto, golpe pesado devastador. Arriscada |

Recomendo a **A** porque é a mais diferente da espada atual: a troca se vê e se
sente na hora. Números da A, ao lado da espada de hoje:

| | Espada | Espada rara |
|---|---|---|
| Golpe leve | 20 e 22 de dano, 18 de stamina | 34 e 38 de dano, 28 de stamina |
| Preparo do leve | 0,20 s | 0,34 s |
| Pesado, carga cheia | 60 de dano, 32 de stamina | 95 de dano, 44 de stamina |
| Alcance | 2,0 m | 2,6 m |
| Cresce com | leve: Destreza; pesado: Força | os dois com Força |

Efeito: o arrastado (60 de vida) cai em 2 golpes leves, e não em 3; o pesado
(130) cai em 2 cargas cheias, e não em 3. Em troca, errar um golpe custa caro.

### A tela

**Esc** (ou **Start** no controle) abre o inventário. Hoje essa tecla abre a tela
de controles, que passa a ser uma linha daqui; **F2** continua abrindo direto.

```
╭─ inventário ──────────── ◈ 210 ─╮
│                                 │
│   mão esquerda   garra          │
│ ▸ mão direita    espada         │
│                                 │
│ ─────────────────────────────── │
│   espada         direita        │
│   espada rara                   │
│   escudo                        │
│ ─────────────────────────────── │
│ Larga e gasta. Lenta, mas pesa. │
│ dano 34 → 95     cresce: Força  │
│                                 │
│   controles                     │
│ [E] escolher        [Esc] fechar│
╰─────────────────────────────────╯
```

Escolhe-se a mão, depois o que vai nela. O boneco aparece ao lado e troca de
arma na hora. Na parte de baixo da tela do jogo, dois quadrinhos novos mostram o
que está em cada mão, ao lado dos de C e V.

## Decisões **[proposta]**, para a pessoa confirmar

- **O jogo não pausa** com a tela aberta, como em Dark Souls. Apanhar a fecha.
- **Sem peso e sem durabilidade**: a arma não cansa nem quebra.
- **Sem atributo mínimo** para usar a espada rara: quem a achou já pode usar.
- **Troca só pela tela**, sem tecla de troca rápida no meio da luta.
- A **garra** é o próprio braço: só existe na mão esquerda. Antes de o altar
  devolver o braço, a linha da mão esquerda aparece vazia e não se escolhe.
- As outras armas e o escudo servem nas duas mãos.

## Estrutura de arquivos

```
game/items/gear_data.gd, gear_catalog.gd   o que existe
game/items/gear/*.tres                     espada, espada rara, escudo, garra
game/combat/weapons/great_sword.tres       golpes da espada rara
game/player/rig/parts/great_sword.tscn     modelo na mão
game/world/kit/chest.gd, chest.tscn        o baú
game/ui/inventory_panel.gd, .tscn          a tela
game/ui/hand_box.gd                        quadrinho de cada mão
game/ui/gain_notice.gd                     aviso do que se ganhou
```

---

### Task 1: O que a pessoa tem

**Files:**
- Create: `game/items/gear_data.gd`, `game/items/gear_catalog.gd`, `game/items/gear/sword.tres`, `shield.tres`, `claw.tres`
- Modify: `game/progress/progress.gd`
- Test: `game/tests/unit/test_gear.gd`, `test_progress.gd`

**Interfaces:**
- Produces: `GearData` (`id: StringName`, `title: String`, `text: String`, `glyph: String`, `weapon: WeaponData`, `left_only: bool`); `GearCatalog.find(id: StringName) -> GearData` (`null` se não existe).
- Produces no `Progress`: `gear: Array[StringName]`, `in_right: StringName`, `in_left: StringName`, `gain(id: StringName) -> bool` (falso se já tinha), `equip(hand: Fighter.Hand, id: StringName) -> bool`.

- [ ] **Step 1: Escrever os testes**: `test_a_new_game_has_the_sword_and_the_claw`,
  `test_old_files_get_the_starting_gear`, `test_gear_that_no_longer_exists_is_dropped`,
  `test_the_same_sword_changes_hands` (a outra mão recebe o que estava nesta; se
  for a garra, fica vazia), `test_the_claw_only_fits_the_left`,
  `test_equipping_what_is_not_owned_changes_nothing`, `test_gaining_twice_counts_once`.
- [ ] **Step 2: Rodar.** `tools/test.sh`. Expected: falham por falta de `GearCatalog`.
- [ ] **Step 3: Implementar**, com leitura segura em `from_dict` (a mão direita
  nunca fica sem arma ao abrir o jogo).
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 2: As mãos obedecem ao inventário

**Files:**
- Modify: `game/player/player.gd`, `player.tscn`, `game/combat/fighter.gd`, `game/combat/weapon_data.gd`, `game/lab/lab.gd`
- Delete: `game/combat/weapons/sword_left.tres`
- Test: `test_player.gd`, `test_weapons.gd`, `test_lab_scene.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces: `Player.wear(hand: Fighter.Hand, id: StringName) -> bool` (falso fora
  de `Fighter.is_free()` ou descansando); `WeaponData.for_hand(hand) -> WeaponData`
  (espelha `from_right` na esquerda, em cópia guardada); sinal `Player.gear_changed`.

- [ ] **Step 1: Escrever os testes**: `test_wearing_changes_the_model_and_the_blows`,
  `test_no_change_in_the_middle_of_a_blow_or_a_drink`,
  `test_the_left_hand_mirrors_the_blade_side`, `test_without_the_arm_the_left_stays_empty`,
  `test_the_arm_returns_with_the_claw`, `test_the_flask_gives_back_the_new_weapon`,
  `test_the_shield_works_in_either_hand`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `wear`.
- [ ] **Step 3: Implementar.** `left_options` e `cycle_left_weapon` saem; a tecla K
  do laboratório passa a usar `wear`, e o laboratório começa com todos os itens.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 3: O baú

**Files:**
- Create: `game/world/kit/chest.gd`, `chest.tscn`, `game/ui/gain_notice.gd`
- Modify: `game/dev/models/kit_models.gd`, `game/world/areas/game_area.gd`, `main_1.tscn`, `game/world/world.gd`, `game/ui/hud.tscn`, `docs/guias/como-montar-mapas.md`
- Test: `game/tests/unit/test_chest.gd`, `test_areas.gd`

**Interfaces:**
- Consumes: `Progress.open`, `is_opened`, `earn`, `gain`.
- Produces: `Chest` (`id`, `money: int`, `gear: StringName`, sinal
  `looted(chest: Chest)`, com `begin`, `prompt`, `can_interact`, `interact` como as
  outras peças); `GainNotice.show_gain(text: String)`, some em 3 s.

- [ ] **Step 1: Escrever os testes**: `test_the_chest_pays_once`,
  `test_an_opened_chest_stays_open_and_empty`, `test_the_prize_is_saved_at_once`,
  `test_a_chest_with_owned_gear_still_opens`, `test_area_names_the_chest_without_id_or_prize`,
  `test_the_three_chests_can_be_reached`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `Chest`.
- [ ] **Step 3: Implementar.** Tampa em malha separada, girando 105° em 0,7 s;
  prêmio gravado antes da animação; letras de `MoneyLetters`.
- [ ] **Step 4: Rodar** e fotografar o baú fechado e aberto. Expected: passa.

### Task 4: A tela de inventário

**Files:**
- Create: `game/ui/inventory_panel.gd`, `inventory_panel.tscn`, `game/ui/hand_box.gd`
- Modify: `game/controls/controls.gd`, `control_profile.gd`, `game/world/world.gd`, `game/ui/hud.tscn`
- Test: `game/tests/unit/test_inventory_panel.gd`, `test_controls_panel.gd`, `test_world.gd`

**Interfaces:**
- Consumes: `Player.wear`, `Player.gear_changed`, `Progress.gear`, `Controls.open_panel`.
- Produces: `InventoryPanel.open(player: Player)`, `close()`, `is_open() -> bool`,
  sinal `closed`; `HandBox.watch(player: Player, hand: Fighter.Hand)`.

- [ ] **Step 1: Escrever os testes**: `test_choosing_a_hand_then_gear_wears_it`,
  `test_the_empty_left_hand_cannot_be_chosen`, `test_mouse_and_gamepad_do_the_same`,
  `test_being_hit_closes_it`, `test_dying_with_it_open_still_revives`,
  `test_it_does_not_open_over_the_level_panel_or_a_change_of_area`,
  `test_the_controls_line_opens_the_controls`, `test_f2_still_opens_the_controls`,
  `test_hand_boxes_show_what_is_worn`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `InventoryPanel`.
- [ ] **Step 3: Implementar**, no desenho e nas cores de `LevelPanel`. Usa
  `player.in_menu`; ao fechar sem estar descansando, só devolve o controle.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 5: A espada rara

**Files:**
- Create: `game/combat/weapons/great_sword.tres`, `game/player/rig/parts/great_sword.tscn`, `game/items/gear/rare_sword.tres`
- Modify: `game/dev/models/hero_models.gd`, `game/player/rig/attack_poses.gd`, `player_rig.tscn` se a espada não couber na cintura
- Test: `test_weapons.gd`, `test_attack_poses.gd`, `test_player_rig.gd`

**Interfaces:**
- Consumes: `WeaponData`, `AttackData`, `AttackPoses.POSES`.
- Produces: poses `great_in`, `great_out`, `great_slam`; `GearCatalog.find(&"rare_sword")`.

- [ ] **Step 1: Escrever os testes**: `test_the_rare_sword_is_slower_and_hits_harder`,
  `test_it_grows_with_strength`, `test_great_poses_reach_every_phase`,
  `test_the_blade_never_goes_under_the_ground`.
- [ ] **Step 2: Rodar.** Expected: falham por falta do item.
- [ ] **Step 3: Modelar** a lâmina larga, com o fio lascado e o cabo longo, no
  nível de detalhe da espada atual, e criar as três poses.
- [ ] **Step 4: Fotografar** parado, andando, correndo, cada golpe, nas duas mãos
  e bebendo, e corrigir até ficar firme na mão. Comparar com o vídeo master.
- [ ] **Step 5: Rodar.** Expected: passa.

### Task 6: Revisão, medição e entrega

- [ ] **Step 1: Medir** no Chrome a 1080p com a tela aberta e numa luta na aldeia.
  Expected: 60 FPS ou mais.
- [ ] **Step 2: Revisar** contra o Review Focus e corrigir, com teste antes.
- [ ] **Step 3: Atualizar** `docs/pendencias.md`, o guia de estilo e o roteiro.
- [ ] **Step 4: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: passa.
- [ ] **Step 5: Commit único** (`feat: baú, inventário e espada rara`), push, e
  pedir à pessoa que teste.

## Fora desta fase

Armaduras e aparo; itens soltos no chão; poções achadas no mapa e a escolha do
que vai em C e V; peças de mais armas (tudo na Fase 9, depois do chefe); poderes
de arma (Fase 10); nomes definitivos e textos de história (Fase 13).
