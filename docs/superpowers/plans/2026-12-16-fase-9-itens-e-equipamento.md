# Fase 9 — Itens e equipamento: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** trocar de equipamento muda a aparência e o jeito de lutar:
armaduras que aparecem no corpo e pesam, duas armas por mão com troca
rápida, aparo com escudo, itens no chão com nome e uma tela de inventário
estruturada (corpo, itens em quadradinhos com abas, detalhes com
comparação).

**Architecture:** um `Equipment` (sem cena) guarda o que está em cada espaço
do corpo e nas duas mãos, lê e grava no `Progress` e responde a carga e a
defesa. As regras de carga ficam em `LoadRules`, como as de nível ficam em
`LevelRules`. O `PlayerMotor` lê a faixa de carga para a esquiva; o
`Fighter` lê a defesa e cuida do aparo. As armaduras são partes do
`PlayerRig`, trocadas como o braço demoníaco já é. A tela nova substitui a
`InventoryPanel` da Fase 9a.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 7.3, 7.5 e 9). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p, também com a tela de inventário
  aberta.
- Nomes no código em inglês; comentários, documentos e textos na tela em
  português do Brasil.
- **Decisões da pessoa (2026-12-16):** peso **como no Dark Souls**; **nada
  se gasta** (sem durabilidade); **duas armas por mão** com troca rápida.
- Armaduras **modeladas do zero**, por código, em `game/dev/models/`. A
  armadura do Firelink em `examples/` é só estudo de camadas e proporção.
- Nada de lore inventada: nomes de itens são descritivos ("cota de malha",
  "elmo de placas"), sem lugar, pessoa ou história.
- Cores: vermelho só na faixa do personagem e nas barras de vida; laranja
  só em fogo e luz; dourado pálido só no cabelo da donzela.
- A cada parte coberta, alguma marca do corpo continua visível (prótese da
  perna, braço demoníaco) (design, seção 9).
- Tudo funciona no teclado, no mouse e no controle. Toda entrada passa pelo
  `InputMap` e pelo `ControlProfile`.
- Os testes gravam em `user://test_save.json`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Arquivo antigo** (Fase 9a, com `in_right`/`in_left` e sem armadura):
  abre com as mesmas armas nas mãos e a roupa inicial vestida (Task 2).
- **Trocar ou vestir no meio de um golpe, de uma defesa, de um tombo ou
  bebendo**: a troca rápida espera o golpe acabar ou é recusada, nunca corta
  a animação no meio nem deixa a mão vazia (Task 3).
- **Passar da carga máxima** vestindo algo pesado: não corre nem esquiva,
  anda devagar, e a tela avisa em palavras (Tasks 1 e 7).
- **Aparo contra chefe ou contra o fogo**: vira defesa comum, sem
  contragolpe (Task 5).
- **Pegar um item do chão e morrer** antes de gravar, ou fechar a aba: o
  item fica com quem pegou e não volta para o chão (Task 6).

---

## Números **[proposta]**

### Carga

- Carga máxima: **40 + 1,5 por ponto de Fôlego** acima de 10 (40 no começo).
- Faixas, pela carga vestida (as duas armas de cada mão contam):

| Faixa | Até | Esquiva | Corre |
|---|---|---|---|
| leve | 30% | 4,6 m em 0,40 s, segura de 0,04 a 0,32 s | sim |
| média | 70% | 4,0 m em 0,45 s (a de hoje) | sim |
| pesada | 100% | 2,8 m em 0,55 s, segura de 0,08 a 0,30 s | sim |
| demais | acima | nenhuma | não; anda a 70% |

### Peças

| Peça | Espaço | Peso | Defesa |
|---|---|---|---|
| capuz (inicial) | cabeça | 0,5 | 1 |
| gibão gasto (inicial) | peito | 1,5 | 3 |
| luvas de couro (inicial) | mãos | 0,5 | 1 |
| calça remendada (inicial) | pernas | 1,0 | 2 |
| coifa de malha | cabeça | 2,0 | 3 |
| cota de malha | peito | 5,0 | 8 |
| manoplas de malha | mãos | 1,5 | 2 |
| perneiras de malha | pernas | 3,0 | 5 |
| elmo de placas | cabeça | 5,0 | 6 |
| peitoral de placas | peito | 11,0 | 15 |
| manoplas de placas | mãos | 3,0 | 4 |
| grevas de placas | pernas | 7,0 | 9 |
| espada enferrujada | mão | 2,5 | — |
| espada | mão | 3,5 | — |
| escudo | mão esquerda | 5,0 | — |
| garra (o braço) | mão esquerda | 0 | — |

Defesa somada é porcentagem tirada do dano: com a roupa inicial, 7%; com
malha, 18%; com placas, 34%. O fogo também é reduzido.

Exemplos: começo, 6/40 (leve); espada, escudo e malha, 20/40 (média);
espada, escudo e placas, 34,5/40 (pesada).

### Aparo e contragolpe

- Levantar o escudo abre uma janela de **0,18 s** de aparo, se o escudo
  estava baixado havia pelo menos 0,5 s (não dá para ficar piscando).
- Golpe de inimigo comum aparado: ele cambaleia **1,6 s**, sem gastar fôlego
  de quem aparou. O próximo golpe nele nesse tempo é um **contragolpe**: 3×
  o dano, com congelamento de 0,15 s.
- Chefes, o fogo e o rabo não se aparam: viram defesa comum.

### Troca rápida

- Teclado: `1` troca a mão direita, `2` a esquerda. Controle: direcional ↑
  a direita, ← a esquerda (↓ e → já são do utilizável V e de trocar alvo).
- Leva **0,35 s**, com o gesto de guardar e sacar; dá para andar, não para
  correr. Só sai com o personagem livre ou defendendo.
- Mão sem segunda arma: a troca não faz nada. A mão direita nunca fica
  vazia; a esquerda pode ficar só com o braço (garra ou toco).

### Itens no chão e consumíveis

- Peça de mapa `ground_item`: um item (equipamento ou consumível) e a
  quantidade, com o nome em letras por cima quando o personagem chega a 3 m;
  E pega; fica pego para sempre (`Progress.opened`).
- Inimigos comuns deixam cair, às vezes, um consumível (8%; o pesado, 20%).
  Esses somem ao descansar se ninguém pegou.
- Consumível novo: **poção de força**, +25% de dano por 30 s.

### Onde ficam

- Malha: coifa e manoplas no chão na aldeia; cota num baú novo numa casa;
  perneiras com o inimigo pesado da praça (sempre caem dele, uma vez).
- Placas: o peitoral no baú do outro lado da ponte partida (fica com a
  moeda); elmo, manoplas e grevas em lugares da aldeia que só se alcançam
  com o pulo (motivo para voltar).
- Poções de força: duas no chão na aldeia, uma no prólogo.

## Estrutura de arquivos

```
game/items/load_rules.gd           carga, faixas e defesa (contas)
game/items/equipment.gd            o que está vestido e nas mãos
game/items/gear_data.gd            + slot, weight, defense, part
game/items/gear/*.tres             peças novas
game/items/types/strength_potion.tres
game/world/kit/ground_item.gd/.tscn
game/dev/models/armor_models.gd    as armaduras
game/ui/inventory_panel.*          a tela nova (substitui a da 9a)
```

---

### Task 1: Carga e defesa

**Files:**
- Create: `game/items/load_rules.gd`
- Modify: `game/items/gear_data.gd`, `game/combat/fighter.gd`, `game/player/player_motor.gd`, `game/player/player_tuning.gd`
- Test: `game/tests/unit/test_load_rules.gd`, `test_fighter.gd`, `test_player.gd`

**Interfaces:**
- Produces: `GearData.slot: StringName` (`&"head"`, `&"chest"`, `&"hands"`, `&"legs"`, `&"hand"`), `weight: float`, `defense: float`, `part: PackedScene`;
  `LoadRules.capacity(endurance: int) -> float`, `LoadRules.band(load: float, capacity: float) -> LoadRules.Band` (`LIGHT, MEDIUM, HEAVY, OVER`), `LoadRules.absorbed(damage: float, defense: float) -> float`;
  `Fighter.defense: float`; `PlayerMotor.band: LoadRules.Band`.

- [ ] **Step 1: Testes**: `test_capacity_grows_with_endurance` (10 → 40, 20 → 55),
  `test_bands_cut_at_30_70_100`, `test_defense_takes_its_share` (30 com 34 → 19,8),
  `test_fire_is_reduced_too`, `test_light_dodge_goes_further`,
  `test_heavy_dodge_is_short_and_safe_less_long`, `test_overloaded_cannot_dodge_nor_run`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `LoadRules`.
- [ ] **Step 3: Implementar** com os números acima. A esquiva de cada faixa vira
  um bloco de `PlayerTuning`; a média é a de hoje.
- [ ] **Step 4: Rodar.** Expected: passa, e os testes antigos de esquiva também.

### Task 2: Equipamento e progresso

**Files:**
- Create: `game/items/equipment.gd`, `game/items/gear/` (12 peças de armadura)
- Modify: `game/progress/progress.gd`, `game/progress/save_file.gd`, `game/items/gear_catalog.gd`, `game/player/player.gd`
- Test: `game/tests/unit/test_equipment.gd`, `test_save_file.gd`

**Interfaces:**
- Consumes: `LoadRules`, `GearData`.
- Produces: `Equipment.new(progress: Progress)`; `wear(id: StringName) -> bool`,
  `take_off(slot: StringName) -> bool`, `hold(hand: Fighter.Hand, index: int, id: StringName) -> bool`,
  `active(hand) -> GearData`, `spare(hand) -> GearData`, `swap(hand) -> bool`,
  `load() -> float`, `defense() -> float`, `in_slot(slot) -> GearData`; sinal `changed`.
  `Progress.worn: Dictionary` (espaço → id), `hands: Dictionary` (mão → `[id, id]`), `active_hand: Dictionary` (mão → 0 ou 1).

- [ ] **Step 1: Testes**: `test_starts_with_the_old_clothes`,
  `test_wearing_replaces_what_was_there`, `test_a_piece_only_goes_in_its_slot`,
  `test_the_same_sword_cannot_be_in_two_places`, `test_right_hand_is_never_empty`,
  `test_old_files_keep_their_hands` (arquivo com `in_right`/`in_left` abre igual),
  `test_it_survives_saving`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `Equipment`.
- [ ] **Step 3: Implementar.** `Progress` lê o formato antigo e grava só o novo.
- [ ] **Step 4: Rodar.** Expected: passa, e a suíte inteira continua verde.

### Task 3: Troca rápida

**Files:**
- Modify: `game/project.godot` (`swap_right`, `swap_left`), `game/controls/control_profile.gd`, `game/player/player.gd`, `game/combat/fighter.gd` (estado `SWAP`), `game/player/rig/rig_animator.gd`, `game/ui/hand_box.gd`
- Test: `test_player.gd`, `test_fighter.gd`, `test_control_profile.gd`

**Interfaces:**
- Consumes: `Equipment.swap(hand)`.
- Produces: `Fighter.State.SWAP`; `Fighter.SWAP_S := 0.35`.

- [ ] **Step 1: Testes**: `test_one_swaps_the_right_hand`, `test_swap_waits_for_the_blow`,
  `test_swap_is_refused_while_down_or_drinking`, `test_nothing_happens_without_a_spare`,
  `test_the_pad_uses_up_and_left`, `test_the_hand_box_shows_the_spare`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** A arma troca no meio do gesto (0,17 s); a caixa da mão
  no canto mostra a arma de reserva apagada embaixo.
- [ ] **Step 4: Rodar e fotografar** o gesto em três momentos. Expected: passa.

### Task 4: Armaduras visíveis

**Files:**
- Create: `game/dev/models/armor_models.gd`, partes em `game/player/rig/parts/` (roupa inicial + malha + placas, 12 partes)
- Modify: `game/dev/build_models.gd` (conjunto `armaduras`), `game/player/rig/player_rig.gd`, `game/player/player.gd`
- Test: `game/tests/unit/test_player_rig.gd`

**Interfaces:**
- Consumes: `GearData.part`, `Equipment.changed`.
- Produces: espaços do rig `head`, `chest`, `hands`, `legs`.

- [ ] **Step 1: Testes**: `test_wearing_changes_the_part`,
  `test_the_marks_stay_visible` (com placas, o braço demoníaco e a ponta da prótese
  continuam aparecendo), `test_every_piece_has_its_part`,
  `test_armor_is_light_enough` (até 9 mil triângulos no corpo vestido).
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Modelar.** Malha: anéis miúdos, cinza fosco, com couro por baixo.
  Placas: aço escuro e gasto, rebites, bordas batidas. A capa e a faixa vermelha
  ficam por cima das duas. Comparar com o vídeo master.
- [ ] **Step 4: Fotografar** parado, correndo, esquivando e golpeando, com cada
  conjunto, de quatro ângulos, em letras. Corrigir até ler bem. Expected: passa.

### Task 5: Aparo e contragolpe

**Files:**
- Modify: `game/combat/fighter.gd`, `game/combat/hit.gd` (`parryable`), `game/enemies/enemy.gd`, `game/enemies/enemy_brain.gd` (estado `PARRIED`), `game/player/player.gd`
- Test: `test_fighter.gd`, `test_enemy.gd`

**Interfaces:**
- Produces: `Fighter.PARRY_S := 0.18`, `PARRY_REST_S := 0.5`; sinal `Fighter.parried(hit)`;
  `Hit.parryable := true` (falso no chefe, fogo e rabo); `EnemyBrain.State.PARRIED`, `RIPOSTE := 3.0`.

- [ ] **Step 1: Testes**: `test_raising_the_shield_in_time_parries`,
  `test_holding_the_shield_does_not_parry`, `test_no_parry_twice_in_a_row`,
  `test_a_parried_enemy_takes_a_riposte`, `test_bosses_cannot_be_parried`,
  `test_the_claw_does_not_parry`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** Faísca fria e congelamento no aparo; o inimigo
  cambaleia para trás com a guarda aberta.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 6: Itens no chão e poção de força

**Files:**
- Create: `game/world/kit/ground_item.gd`, `.tscn`, `game/items/types/strength_potion.tres`
- Modify: `game/world/areas/game_area.gd`, `game/enemies/enemy.gd` (o que cai), `game/items/belt.gd`, `game/player/player.gd`, `game/ui/gain_notice.gd`
- Test: `game/tests/unit/test_ground_item.gd`

**Interfaces:**
- Produces: `GroundItem` (`id`, `gear: StringName`, `item: StringName`, `count`); `ItemData.damage_boost`;
  `EnemyData.drops: Array[StringName]`, `drop_chance`.

- [ ] **Step 1: Testes**: `test_the_name_shows_when_close`, `test_picking_keeps_it_forever`,
  `test_dropped_potions_vanish_at_rest`, `test_strength_lasts_30_seconds`,
  `test_the_heavy_one_always_drops_the_greaves_once`, `test_picked_before_saving_stays_picked`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** Nome em letras claras, como o resto da tela; um
  brilho frio no chão marca o item.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 7: A tela de inventário

**Files:**
- Modify: `game/ui/inventory_panel.gd`, `.tscn` (refeita)
- Test: `game/tests/unit/test_inventory_panel.gd`

**Interfaces:**
- Consumes: `Equipment`, `Belt`, `LoadRules`.

A tela, em letras, com o jogo andando por trás (não pausa):

```
╔ CORPO ═══════════════╗╔ ARMAS · escudos · armaduras · utilizáveis ╗╔ DETALHES ═════════════╗
║ cabeça   coifa       ║║  /    /    ]    ¤                         ║║ cota de malha          ║
║ peito    gibão gasto ║║  [    [    {                              ║║ peito                  ║
║ mãos     luvas       ║║                                           ║║ defesa   8   (+5)      ║
║ pernas   calça       ║║                                           ║║ peso     5,0 (+3,5)    ║
║ direita  espada / -  ║║                                           ║║                        ║
║ esquerda escudo / ψ  ║║                                           ║║ Anéis miúdos sobre     ║
║ C frasco  V poção    ║║                                           ║║ couro.                 ║
║ carga 20,0/40  média ║║                                           ║║ [vestir]               ║
╚══════════════════════╝╚═══════════════════════════════════════════╝╚════════════════════════╝
```

- [ ] **Step 1: Testes**: `test_tabs_filter_the_grid`, `test_details_compare_with_what_is_worn`,
  `test_wearing_from_the_grid`, `test_the_load_line_warns_when_over`,
  `test_works_with_mouse_keys_and_pad` (setas/WASD, Enter/E/clique/A; abas com Q/R,
  LB/RB e clique), `test_closing_keeps_the_choice`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** A comparação mostra só o que muda, em claro o que
  melhora e apagado o que piora (sem verde nem vermelho). Ícones são letras.
- [ ] **Step 4: Rodar e fotografar** cada aba. Expected: passa e cabe a 1080p e
  a 1366×768.

### Task 8: Espalhar, medir e entregar

- [ ] **Step 1: Pôr** peças, poções e baús nos mapas (ver "Onde ficam"), com teste
  de que cada um se alcança (os do pulo, só com o pulo).
- [ ] **Step 2: Simular** o dragão com malha e com placas (Fase 8): a vitória não pode
  passar de 70% com placas nem cair abaixo de 35% com a roupa inicial.
- [ ] **Step 3: Medir** no Chrome a 1080p: andando com placas, na luta e com a tela
  aberta. Expected: 60 FPS ou mais.
- [ ] **Step 4: Revisar** contra o Review Focus, com teste antes de cada correção.
- [ ] **Step 5: Atualizar** `docs/pendencias.md`, guia de estilo, guia de mapas e
  roteiro; `tools/test.sh` e `tools/export_web.sh`.
- [ ] **Step 6: Commit único** (`feat: equipamento, armaduras e inventário`), push, e
  pedir à pessoa que teste.

## Fora desta fase

Poderes e armas especiais (Fase 10); armas novas além das que existem; lojas e
vendedores; melhorar armas com material; nomes definitivos e descrições com
história.
