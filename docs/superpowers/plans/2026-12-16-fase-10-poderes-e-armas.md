# Fase 10 — Poderes e armas especiais: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** as partes demoníacas recuperadas dão um poder de luta cada (o braço
agarra e bate no chão; o joelho salta e esmaga), e duas armas especiais
achadas pelo mundo (lança e montante) mudam o jeito de lutar.

**Architecture:** um poder é um `PowerData` (números e pose) que o `Fighter`
executa como um golpe a mais, com estados próprios (`POWER_WINDUP`,
`POWER_ACTIVE`, `POWER_RECOVER`), pago em fôlego. Qual poder está ativo fica no
`Progress` (`power`), escolhido no inventário; quais existem vem das partes
entregues nos altares. O agarrão leva o inimigo comum para um estado novo do
`EnemyBrain` (`GRABBED`, depois caído em `DOWN`). As armas especiais são
`WeaponData` novas com golpes e poses próprias, achadas como `GroundItem` ou
em baú.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 6, 7 e 8). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p.
- Nomes no código em inglês; comentários, documentos e textos na tela em
  português do Brasil.
- **Decisões da pessoa (2026-12-16):** poderes vêm das **partes demoníacas**
  e **gastam fôlego**; armas especiais **achadas pelo mundo**; o **ferreiro**
  do HUB e a **magia** (que volta com a voz) ficam para depois.
- Nada de lore inventada: nomes descritivos e provisórios ("agarrão",
  "salto esmagador", "lança", "montante").
- Cores: vermelho só na faixa e nas barras de vida; laranja só em fogo e luz.
- Todo golpe novo tem aviso visível e uma volta em que se pode apanhar.
- Tudo funciona no teclado, no mouse e no controle; entrada pelo `InputMap`
  e pelo `ControlProfile`.
- Os testes gravam em `user://test_save.json`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Usar o poder sem fôlego, no ar, caído, bebendo ou no meio de um golpe**:
  não sai, e o fôlego não é gasto (Task 2).
- **Agarrar um inimigo que morre, ou é atingido por outro, no meio do
  agarrão**: o agarrão acaba sem travar ninguém no ar e sem dano dobrado
  (Task 3).
- **Salto esmagador perto de uma beirada ou parede**: para na parede, não
  atravessa e nunca leva para fora do mapa (Task 4).
- **Arquivo antigo, sem `power`**: abre com o poder da primeira parte que
  tiver, ou nenhum (Task 1).
- **Arma pesada demais**: o montante com placas pode passar do limite de
  carga; a esquiva some e a tela avisa (Task 6).

---

## Números **[proposta]**

### Poderes

| Poder | Parte | Fôlego | Aviso | Alcance | Dano | Efeito |
|---|---|---|---|---|---|---|
| agarrão | braço (`boss_0`) | 40 | 0,40 s | 2,5 m à frente, estreito | 60 no chão | inimigo comum: levanta, bate no chão, fica caído 1,2 s; chefe: vira garrada de 40 |
| salto esmagador | joelho (`boss_1`) | 45 | 0,35 s | salta 4 m, esmaga 2,6 m em volta | 45 | inimigos comuns jogados 3 m; chefe só leva o dano |

- Volta: 0,8 s no agarrão, 0,9 s no salto. Os dois crescem 5% por ponto de
  Força acima de 10.
- Botão: `F` no teclado; LB e RB juntos no controle (`use_power`).
- Sem a parte, não há poder. Com as duas, escolhe-se no inventário (linha
  "poder" na coluna do corpo).

### Armas

| Arma | Peso | Leve | Pesado | Alcance |
|---|---|---|---|---|
| lança | 4,5 | estocadas 26 e 28, rápidas, arco de 30° | investida de 3 m, 60 a 80 | 3,0 m |
| montante | 9,0 | varridas 42 e 46, lentas, arco de 160° | de cima para baixo, 95 a 130, treme o chão | 2,6 m |

- Escalam com Força (montante, 0,07) e Destreza (lança, 0,07).
- Lança: num lugar escondido da aldeia, atrás de uma casa. Montante: na
  arena do dragão, junto à ponte partida, no lado de lá (precisa do pulo).

## Estrutura de arquivos

```
game/combat/power_data.gd          números de um poder
game/combat/powers/*.tres          agarrão e salto esmagador
game/combat/fighter.gd             estados do poder
game/enemies/enemy_brain.gd        GRABBED e DOWN
game/player/player.gd              botão, agarrar, saltar
game/player/rig/attack_poses.gd    poses dos poderes, da lança e do montante
game/combat/weapons/spear.tres, greatsword.tres
game/items/gear/spear.tres, greatsword.tres
game/dev/models/hero_models.gd     lâminas novas (ou weapon_models.gd)
game/ui/inventory_panel.gd         linha "poder"
```

---

### Task 1: Dados e escolha do poder

**Files:**
- Create: `game/combat/power_data.gd`, `game/combat/powers/grab.tres`, `game/combat/powers/leap.tres`, `game/combat/power_catalog.gd`
- Modify: `game/progress/progress.gd`, `game/project.godot` (`use_power`), `game/controls/control_profile.gd`
- Test: `game/tests/unit/test_power_data.gd`, `test_progress.gd`, `test_control_profile.gd`

**Interfaces:**
- Produces: `PowerData` (`id`, `title`, `text`, `part: StringName`, `stamina_cost`, `windup_s`, `active_s`, `recover_s`, `damage`, `reach_m`, `arc_deg`, `travel_m`, `radius_m`, `launch_m`, `strength_scale`, `pose: StringName`);
  `PowerCatalog.IDS`, `find(id)`, `unlocked(altars: Array[StringName]) -> Array[StringName]`;
  `Progress.power: StringName` (salvo); `ControlProfile` com `use_power` (combinação LB+RB).

- [ ] **Step 1: Testes**: `test_powers_come_from_the_altars` (só braço → só agarrão),
  `test_old_files_get_the_first_power`, `test_strange_power_in_file_falls_back`,
  `test_keyboard_f_and_pad_lb_rb`, `test_damage_grows_with_strength`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `PowerData`.
- [ ] **Step 3: Implementar.** A combinação no controle: os dois ombros
  apertados com menos de 0,12 s de diferença; nesse caso nenhum dos dois
  golpes sai.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 2: O poder no lutador

**Files:**
- Modify: `game/combat/fighter.gd`, `game/player/player.gd`, `game/player/rig/rig_animator.gd`, `game/player/rig/attack_poses.gd`
- Test: `test_fighter.gd`, `test_player.gd`

**Interfaces:**
- Consumes: `PowerData`, `Progress.power`.
- Produces: `Fighter.State.POWER_WINDUP/POWER_ACTIVE/POWER_RECOVER`; `Fighter.use_power(power: PowerData) -> bool`; sinal `Fighter.power_struck(power)` no começo da parte ativa; `Fighter.power: PowerData`.

- [ ] **Step 1: Testes**: `test_power_costs_its_stamina_once`,
  `test_no_power_without_stamina_air_down_or_drinking`,
  `test_power_has_windup_and_a_slow_recovery`, `test_a_hit_in_the_windup_cancels_it`
  (cancela e devolve o fôlego), `test_f_uses_the_chosen_power`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar** e as poses: agarrão (braço demoníaco vai à frente,
  aberto; fecha; ergue; bate) e salto (agacha, sobe, cai de joelho). Brilho frio
  no aviso, como nos inimigos.
- [ ] **Step 4: Rodar e fotografar** cada poder em quatro momentos. Expected: passa.

### Task 3: Agarrão

**Files:**
- Modify: `game/player/player.gd`, `game/enemies/enemy.gd`, `game/enemies/enemy_brain.gd`, `game/enemies/enemy_animator.gd`, `game/bosses/boss.gd`
- Test: `test_enemy_brain.gd`, `test_enemy.gd`, `test_player.gd`

**Interfaces:**
- Produces: `EnemyBrain.State.GRABBED`, `State.DOWN`; `EnemyBrain.grabbed()`, `slammed(damage: float)`; `Enemy.grab_point() -> Vector3`.

- [ ] **Step 1: Testes**: `test_the_grab_lifts_and_slams_a_common_enemy`
  (60 de dano, caído 1,2 s, sem atacar), `test_the_grab_misses_and_recovers`,
  `test_a_boss_takes_a_claw_instead`, `test_dying_mid_grab_lets_go`,
  `test_a_grabbed_enemy_is_not_hit_twice`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** O inimigo segue a mão demoníaca durante o
  agarrão (posição, não física) e cai no chão à frente.
- [ ] **Step 4: Rodar e fotografar.** Expected: passa.

### Task 4: Salto esmagador

**Files:**
- Modify: `game/player/player.gd`, `game/player/player_motor.gd`, `game/world/world.gd` (tremor), `game/world/fx/` (poeira de letras na queda)
- Test: `test_player.gd`, `test_player_motor.gd`

**Interfaces:**
- Produces: `PlayerMotor.leap(direction: Vector3, distance_m: float, seconds: float)`; sinal `PlayerMotor.leap_landed`.

- [ ] **Step 1: Testes**: `test_the_leap_travels_four_metres`,
  `test_the_leap_stops_at_a_wall`, `test_the_landing_hurts_everyone_around_once`,
  `test_common_enemies_are_thrown_bosses_are_not`, `test_no_leap_off_the_map`
  (beirada: ele para na beira, como na queda que volta ao chão seguro).
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Implementar.** Invulnerável só no alto do salto (0,1 s a 0,3 s).
- [ ] **Step 4: Rodar e fotografar.** Expected: passa.

### Task 5: Lança e montante

**Files:**
- Create: `game/combat/weapons/spear.tres`, `greatsword.tres`, `game/items/gear/spear.tres`, `greatsword.tres`, partes em `game/player/rig/parts/`
- Modify: `game/dev/models/hero_models.gd` (ou um `weapon_models.gd` novo), `game/player/rig/attack_poses.gd`, `game/items/gear_catalog.gd`
- Test: `test_fighter.gd`, `test_gear.gd`, `test_swing_area.gd`

- [ ] **Step 1: Testes**: `test_the_spear_reaches_three_metres_narrow`,
  `test_the_greatsword_sweeps_wide_and_slow`, `test_heavy_spear_lunges`,
  `test_greatsword_heavy_shakes_the_ground`, `test_new_weapons_scale`.
- [ ] **Step 2: Rodar.** Expected: falham.
- [ ] **Step 3: Modelar** as duas (lança: haste de madeira escura, ponta de
  folha com anel; montante: lâmina larga, gasta, guarda reta e cabo longo)
  e as poses próprias, com as duas mãos no montante quando a esquerda estiver
  livre. Comparar com o vídeo master.
- [ ] **Step 4: Fotografar** cada golpe no aviso, no meio e na volta, em letras.
  Expected: passa.

### Task 6: Inventário, mapas e entrega

- [ ] **Step 1:** linha "poder" na coluna do corpo do inventário, com os
  detalhes (fôlego, dano, efeito); a tela continua cabendo a 1366 px.
  Teste: `test_choosing_a_power`.
- [ ] **Step 2:** pôr a lança (aldeia, atrás de uma casa, `ground_item`) e o
  montante (arena do dragão, além da ponte). Teste em `test_areas.gd` de que
  se alcançam (o montante só com o pulo).
- [ ] **Step 3: Simular** o dragão com cada arma e com os poderes: a vitória com
  70% de esquiva fica entre 45% e 80%.
- [ ] **Step 4: Medir** no Chrome a 1080p, lutando com poderes. Expected: 60 FPS
  ou mais.
- [ ] **Step 5: Revisar** contra o Review Focus, com teste antes de cada correção.
- [ ] **Step 6: Atualizar** `docs/pendencias.md`, guia de estilo, roteiro;
  `tools/test.sh` e `tools/export_web.sh`.
- [ ] **Step 7: Commit único** (`feat: poderes das partes e armas especiais`),
  push, e pedir à pessoa que teste.

## Fora desta fase

Magia (volta com a voz, quando houver as Catacumbas); o ferreiro do HUB e as
armas feitas de restos de chefe; mais poderes (olhos, ouvidos, coração: vêm
com os chefes opcionais e o final).
