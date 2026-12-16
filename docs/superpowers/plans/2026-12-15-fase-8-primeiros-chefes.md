# Fase 8 — Primeiros chefes: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** lutar com um demônio menor no prólogo e com um **dragão** atrás do
portão da aldeia, que cospe fogo, bate com as patas e gira o rabo.

**Architecture:** um chefe é um `Boss` (corpo) guiado por um `BossBrain` (decide,
sem cena) com os números de um `BossData`. Os golpes reaproveitam `AttackData` e
`SwingArea`; o fogo é uma peça própria. Uma `BossArena` fecha a porta, mostra a
barra e entrega o prêmio. O tombo longo é um estado novo do `Fighter`.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 7, 8, 9 e 10). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p **durante a luta**, com o fogo aceso.
- Nomes no código em inglês; comentários e documentos em português.
- **Dragão nosso, modelado do zero.** O modelo em `examples/` é de um jogo
  comercial: só estudo de proporção e movimento. Nenhuma malha, textura, osso ou
  animação dele entra no repositório.
- Laranja só no fogo. Vermelho só na faixa do personagem e nas barras de vida.
- Nada de nome inventado: os nomes dos chefes são provisórios (ver decisões).
- Nada até vencer o dragão exige pulo.
- Tudo funciona no teclado, no mouse e no controle.
- Os testes gravam em `user://test_save.json`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Os dois morrem no mesmo instante**: o chefe conta como vencido, e o
  personagem volta ao descanso normalmente (Task 4).
- **Fechar a aba depois de vencer e antes de pegar o pedaço**: ao voltar, o chefe
  segue morto e o pedaço está no chão (Task 4).
- **Ser jogado contra a parede ou para a beira**: ele para na parede e nunca sai
  do mapa (Task 1).
- **Apanhar de novo caído no chão**: não apanha, e levanta a salvo (Task 1).
- **Ficar atrás ou embaixo do dragão**: não é lugar seguro; o rabo responde
  (Task 2).

## A luta com o dragão

**Onde:** uma arena nova, depois do portão no alto da aldeia: pátio de pedra
redondo, de 34 m, muralha quebrada em volta e braseiros. No fundo, uma ponte
partida mostra a próxima região: só se atravessa com o pulo, e a Região 2 ainda
não existe. O atalho do HUB deixa perto para tentar de novo.

**O corpo:** uns 9 m do focinho à ponta do rabo e 3 m de altura nas costas.
Quatro patas, asas rasgadas, escamas escuras de ardósia, barriga e chifres cor de
osso, espinhos nas costas e no rabo. A perna traseira direita tem o **joelho do
personagem**, pálido, que não combina com o resto.

### Os golpes

| Golpe | Aviso | Alcance | Dano | Como escapar |
|---|---|---|---|---|
| **Patada** | 0,60 s: ergue a pata | 3,2 m, à frente, um lado | 24 | Esquivar para o lado da outra pata |
| **Duas patadas** | 0,60 s, depois 0,35 s | 3,2 m | 20 e 26 | Esquivar duas vezes, ou recuar |
| **Mordida** | 0,50 s: recolhe o pescoço | 3,8 m, estreita | 28 | Sair da frente |
| **Fogo** | 1,10 s: puxa o ar e a garganta acende | 9 m, leque de 50° que varre de um lado ao outro em 2,2 s | 9 a cada 0,25 s | Correr para o flanco, no sentido contrário |
| **Rabo carregado** | 1,30 s: enrola o corpo e o rabo raspa o chão | volta inteira, 5,5 m | 35, e **joga 7 m longe** | Esquivar na hora em que ele solta, ou já estar longe |

Cada golpe deixa uma abertura: 0,8 s depois das patadas, 1,6 s depois do fogo e
1,8 s depois do rabo. A cabeça fica baixa depois do fogo e leva 30% a mais.

**Segunda parte, na metade da vida:** ele abre as asas e urra por 1,5 s, sem
levar dano. Dali em diante espera menos entre os golpes e emenda fogo depois do
rabo. Nenhum aviso fica mais curto que 0,45 s.

**Quem fica atrás** por mais de 2 s recebe o rabo. Ele não repete o mesmo golpe
três vezes, e nunca usa rabo e fogo em seguida na primeira parte.

### Ser jogado longe

O personagem voa baixo, cai, fica 0,5 s no chão e se levanta em 0,6 s. Do voo até
ficar de pé nada o acerta. **Escudo:** segura o dano do rabo, mas gasta muito
fôlego e ele ainda é empurrado 2,5 m. Fogo passa pelo escudo pela metade.

### Números

| | Demônio do prólogo | Dragão |
|---|---|---|
| Vida | 360 | 1000 |
| Golpes leves para vencer | 18, com a espada enferrujada | 34, com a espada do baú |
| Duração esperada | 1 a 2 min | 2 a 4 min |
| Moeda | 300 | 1200 |

## O demônio do prólogo (proposta)

Simples, para ensinar a ler avisos, para quem tem uma mão só. Figura curvada de
2,8 m, parecida com uma pessoa, com **um único braço, enorme e demoníaco**: o
braço que o personagem vai recuperar. Do outro lado, um toco.

| Golpe | Aviso | Dano |
|---|---|---|
| Pancada de cima para baixo | 0,90 s | 30 |
| Varrida com o braço | 0,75 s | 22 |
| Investida curta | 0,80 s | 18 |

Não tem segunda parte nem joga longe: isso fica como surpresa do dragão.

## A tela

Embaixo, no centro, só durante a luta. Ela é vermelha, e o que acabou de ser
tirado demora um instante para sumir, como na vida do personagem.

```
                 DRAGÃO
 ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░░░░░░
```

A câmera se afasta um pouco (zoom 0,8) e enquadra os dois.

## Decisões **[proposta]**, para a pessoa confirmar

- Nomes na barra, até ela escolher: `DEMÔNIO` e `DRAGÃO`.
- A porta se fecha atrás de quem entra. Morrer devolve ao último descanso, e o
  chefe volta com a vida cheia.
- Vencido, o chefe nunca mais volta. A moeda que caiu na arena pode ser pega.
- O dragão não voa nesta fase.
- Vencer não cura nem enche os frascos.

## Estrutura de arquivos

```
game/bosses/boss_data.gd, boss_brain.gd, boss.gd   números, decisão e corpo
game/bosses/boss_arena.gd                          porta, barra, prêmio
game/bosses/fire_breath.gd, .tscn                  o fogo
game/bosses/types/arm_demon.*, dragon.*            os dois chefes
game/bosses/dragon_animator.gd, dragon_poses.gd    movimento do dragão
game/dev/models/boss_models.gd                     modelos dos dois
game/ui/boss_bar.gd                                barra de baixo
game/world/areas/main_1_boss.tscn                  arena do dragão
```

---

### Task 1: O tombo

**Files:**
- Modify: `game/combat/hit.gd`, `fighter.gd`, `attack_data.gd`, `game/player/player.gd`, `game/player/rig/rig_animator.gd`
- Test: `test_fighter.gd`, `test_player.gd`, `test_rig_animator.gd`

**Interfaces:**
- Produces: `Hit.launch_m: float` (0 = não joga), `Hit.pierces: float` (parte do dano que passa pelo escudo), `AttackData.launch_m: float`; `Fighter.State.DOWN` com `is_untouchable() -> bool`; constantes `FLY_S` 0,45, `LIE_S` 0,5, `GET_UP_S` 0,6, `SHIELD_PUSH_M` 2,5.

- [ ] **Step 1: Escrever os testes**: `test_a_launching_hit_throws_him_that_far`
  (7 m, tolerância de 0,5), `test_nothing_hits_him_while_he_is_down`,
  `test_he_gets_up_free`, `test_a_wall_stops_the_flight`,
  `test_the_shield_turns_a_launch_into_a_push`, `test_piercing_damage_goes_through_the_shield`,
  `test_a_killing_launch_still_kills`, `test_losing_focus_while_down_still_gets_up`.
- [ ] **Step 2: Rodar.** `tools/test.sh`. Expected: falham por falta de `launch_m`.
- [ ] **Step 3: Implementar** o estado e a animação: voa de costas, bate, rola e
  se apoia no joelho. Menus abertos se fecham, como em qualquer pancada.
- [ ] **Step 4: Rodar** e fotografar o voo em cinco momentos. Expected: passa.

### Task 2: O cérebro

**Files:**
- Create: `game/bosses/boss_data.gd`, `boss_brain.gd`
- Test: `game/tests/unit/test_boss_brain.gd`

**Interfaces:**
- Produces: `BossMove` (Resource: `id`, `attack: AttackData`, `kind` de `SWING`, `SPIN`, `FIRE`, `range_min_m`, `range_max_m`, `front_deg`, `weight`, `phase`, `follow: StringName`); `BossData` (`title`, `life`, `money`, `walk_mps`, `turn_deg_per_s`, `moves`, `phase_2_at`, `wait_min_s`, `wait_max_s`, `head_bonus`).
- Produces: `BossBrain.step(distance_m: float, angle_deg: float, delta: float)`, `receive(hit: Hit, on_head: bool) -> bool`, sinais `move_started(move)`, `swung`, `phase_changed`, `died`; estados `SLEEP, WALK, WINDUP, ACTIVE, RECOVER, ROAR, DEAD`.

- [ ] **Step 1: Escrever os testes**: `test_moves_respect_distance_and_side`,
  `test_never_the_same_move_three_times`, `test_staying_behind_brings_the_tail`,
  `test_no_fire_right_after_the_tail_in_the_first_phase`,
  `test_half_life_roars_once_and_takes_no_damage_meanwhile`,
  `test_one_huge_hit_still_passes_through_the_roar`, `test_windups_never_get_too_short`,
  `test_the_head_takes_more`, `test_every_move_leaves_an_opening`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `BossBrain`.
- [ ] **Step 3: Implementar.** O sorteio vem de um `RandomNumberGenerator` recebido.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 3: O corpo e o demônio do prólogo

**Files:**
- Create: `game/bosses/boss.gd`, `game/bosses/types/arm_demon.tres`, `arm_demon.tscn`, `game/dev/models/boss_models.gd`
- Modify: `game/dev/build_models.gd`, `game/combat/hurtbox.gd`, `game/combat/swing_area.gd`
- Test: `game/tests/unit/test_boss.gd`, `test_swing_area.gd`

**Interfaces:**
- Consumes: Tasks 1 e 2, `EnemyAnimator` (o demônio é bípede e o reaproveita).
- Produces: `Boss.begin(player: Player)`, `sleep()`, sinal `slain(boss: Boss)`; grupos `lock_target` e `enemy`; `Hurtbox.body: Node3D` (várias partes, um dono: um golpe conta uma vez por dono) e `Hurtbox.part: StringName`.

- [ ] **Step 1: Escrever os testes**: `test_one_swing_hits_a_boss_once`,
  `test_the_boss_hits_the_player_in_reach`, `test_the_boss_can_be_locked`,
  `test_a_sleeping_boss_does_nothing`, `test_the_boss_stays_inside_the_arena`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `Boss`.
- [ ] **Step 3: Implementar** o corpo; modelar e animar o demônio. O braço usa o
  mesmo desenho do braço demoníaco do personagem, três vezes maior.
- [ ] **Step 4: Fotografar** parado, andando e cada golpe. Comparar com o vídeo
  master. Expected: o aviso se lê de longe.

### Task 4: A arena

**Files:**
- Create: `game/bosses/boss_arena.gd`, `game/ui/boss_bar.gd`
- Modify: `game/world/areas/game_area.gd`, `prologue.tscn`, `game/world/world.gd`, `game/world/kit/demon_piece.gd`, `game/ui/hud.tscn`, `game/camera/game_camera.gd`
- Test: `game/tests/unit/test_boss_arena.gd`, `test_world.gd`, `test_areas.gd`

**Interfaces:**
- Consumes: `Boss`, `Progress.open`, `is_opened`, `DemonPiece`, `Gate`.
- Produces: `BossArena` (`demon: StringName`, `boss: Boss`, `piece: DemonPiece`, `door: Gate`, `size_m: Vector3`; sinais `started(boss)`, `won(boss)`; `reset()`); `BossBar.watch(boss: Boss)`, `BossBar.leave()`. A vitória é gravada como `slain_<demon>` em `Progress.opened`.

- [ ] **Step 1: Escrever os testes**: `test_entering_closes_the_door_and_shows_the_bar`,
  `test_dying_opens_the_door_and_heals_the_boss`, `test_winning_is_saved_before_the_piece_is_taken`,
  `test_a_slain_boss_never_returns`, `test_dying_together_counts_as_a_win`,
  `test_the_piece_only_shows_after_the_win`, `test_old_files_that_have_the_piece_count_as_won`,
  `test_area_names_the_arena_without_boss_or_piece`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `BossArena`.
- [ ] **Step 3: Implementar** e montar no prólogo, onde hoje há só o pedaço.
- [ ] **Step 4: Rodar.** Expected: passa, e o prólogo ainda se atravessa.

### Task 5: O dragão

**Files:**
- Create: `game/bosses/types/dragon.tres`, `dragon.tscn`, `game/bosses/dragon_animator.gd`, `dragon_poses.gd`
- Modify: `game/dev/models/boss_models.gd`
- Test: `game/tests/unit/test_dragon.gd`

**Interfaces:**
- Consumes: `Boss`, `BossBrain`.
- Produces: `DragonAnimator.advance(brain: BossBrain, velocity: Vector3, facing: Vector3, delta: float)`, `mouth() -> Transform3D`, `tail_tip() -> Vector3`.

- [ ] **Step 1: Escrever os testes**: `test_the_feet_stay_on_the_ground`,
  `test_the_tail_never_goes_under_the_ground`, `test_the_mouth_points_at_the_fire`,
  `test_every_move_has_its_pose`, `test_the_dragon_is_light_enough` (até 14 mil
  triângulos).
- [ ] **Step 2: Rodar.** Expected: falham por falta de `DragonAnimator`.
- [ ] **Step 3: Modelar** em partes com juntas: tronco, pescoço de 4 elos, cabeça e
  mandíbula, rabo de 8 elos, asas e patas. Passo de quadrúpede com os pés presos
  ao chão; pescoço e rabo seguem com atraso, para o corpo ter peso.
- [ ] **Step 4: Fotografar** cada golpe no aviso, no acerto e na volta, de quatro
  ângulos, em letras. Corrigir até a silhueta se ler. Expected: passa.

### Task 6: O fogo

**Files:**
- Create: `game/bosses/fire_breath.gd`, `fire_breath.tscn`
- Modify: `game/bosses/boss.gd`
- Test: `game/tests/unit/test_fire_breath.gd`

**Interfaces:**
- Consumes: `DragonAnimator.mouth()`, `Hit.pierces`.
- Produces: `FireBreath.start(attack: AttackData, from_right: bool)`, `stop()`, `covers(point: Vector3) -> bool`.

- [ ] **Step 1: Escrever os testes**: `test_the_fire_sweeps_from_side_to_side`,
  `test_it_burns_at_a_steady_rate` (9 a cada 0,25 s, igual a 30 e a 144 FPS),
  `test_walls_and_columns_stop_it`, `test_the_flank_is_safe`,
  `test_dodging_through_it_works`, `test_killing_the_dragon_puts_it_out`.
- [ ] **Step 2: Rodar.** Expected: falham por falta de `FireBreath`.
- [ ] **Step 3: Implementar.** Letras em chama com `GPUParticles3D`, uma luz laranja
  que ilumina a arena e brasas no chão que se apagam em 1 s, sem dano.
- [ ] **Step 4: Rodar** e fotografar. Expected: passa; o alcance desenhado é o que
  queima.

### Task 7: A arena do dragão

**Files:**
- Create: `game/world/areas/main_1_boss.tscn`
- Modify: `main_1.tscn` (o portão abre), `game/world/world.gd`, `docs/guias/como-montar-mapas.md`
- Test: `test_areas.gd`

- [ ] **Step 1: Escrever os testes**: `test_the_village_gate_leads_to_the_dragon`,
  `test_the_arena_is_wide_enough` (12 m livres em volta do centro),
  `test_the_way_back_opens_after_the_win`, `test_the_broken_bridge_needs_the_jump`,
  `test_the_knee_goes_to_the_altar_and_returns_the_jump`.
- [ ] **Step 2: Rodar.** Expected: falham por falta da área.
- [ ] **Step 3: Montar** com as peças do kit.
- [ ] **Step 4: Rodar.** Expected: passa.

### Task 8: Equilíbrio, medição e entrega

- [ ] **Step 1: Simular** 200 lutas com um jogador automático que esquiva de 70%
  dos golpes. Expected: vence entre 35% e 65%, em 2 a 4 minutos. Ajustar números,
  e nunca encurtar avisos.
- [ ] **Step 2: Medir** no Chrome a 1080p, no meio da luta e com o fogo aceso.
  Expected: 60 FPS ou mais.
- [ ] **Step 3: Revisar** contra o Review Focus e corrigir, com teste antes.
- [ ] **Step 4: Atualizar** `docs/pendencias.md`, guia de estilo e roteiro.
- [ ] **Step 5: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: passa.
- [ ] **Step 6: Commit único** (`feat: demônio do prólogo e dragão`), push, e pedir
  à pessoa que teste.

## Fora desta fase

A tela de inventário nova e as armaduras (Fase 9); a Região 2 (fase ainda a marcar no roteiro); sons e
música da luta (Fase 14); voo do dragão; nomes definitivos e falas.
