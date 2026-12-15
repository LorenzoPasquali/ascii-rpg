# Fase 4 — Inimigos comuns: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** três tipos de inimigo que patrulham, percebem, perseguem, avisam e
batem, e que em grupo são difíceis, mas justos.

**Architecture:** como no jogador, as regras ficam em classes puras.
`EnemyBrain` decide o que fazer, a partir do que `EnemySenses` percebe;
`Enemy` é o corpo que anda e bate. Vida, golpe, `Hurtbox` e `SwingArea` são os
da Fase 3. `AttackTurns` distribui a vez de atacar, para o grupo não bater todo
junto. Cada tipo é um arquivo `EnemyData` com números, mais uma cena com as
peças do corpo.

**Tech Stack:** Godot 4.8, GDScript, física 3D da Godot, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 5.2, 7.2, 7.3, 9, 10 e 13). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**. **60 FPS** a 1080p num notebook comum, lutando com três.
- Nomes no código em inglês; comentários e documentos em português.
- **Inimigos comuns são pessoas que se perderam quando o mundo escureceu**
  **[usuário]**. Parecem monstros, mas a silhueta ainda lembra gente.
- Nomes provisórios: `Lost1`, `Lost2`, `Lost3`. Nenhum nome, fala ou texto de
  história no jogo.
- **Sem nome flutuante**; a barrinha de vida só aparece depois do primeiro dano.
- **Todo golpe avisa antes**, com pose e luz fria. Nenhum aviso menor que 0,45 s.
- **Mundo morto**: pele, osso, trapo e ferro velho em cinza. Nada de vermelho
  nem laranja neles; nada de sangue vermelho.
- Modelos nossos, gerados por `game/dev/build_models.gd`.
- **Visual polido**: cada inimigo e cada pose são fotografados no Chrome e
  comparados com `examples/ExampleMAster.mp4`.
- **Um commit só, no fim da fase**, direto na `master`. Por isso as tarefas
  não têm passo de commit.

## Review Focus

- **Três inimigos em cima do jogador ao mesmo tempo**: só um bate por vez e
  eles não se empilham no mesmo ponto (Tasks 4 e 5).
- **Jogador atrás de parede ou pedra**: o inimigo não enxerga nem acerta
  através dela, e não fica andando contra ela para sempre (Tasks 2 e 4).
- **Jogador morre no meio da luta**: eles param de bater no corpo caído e
  voltam para o posto (Task 5).
- **Inimigo morre no meio do golpe, travado ou congelado**: o golpe some, a
  trava solta e a vez de atacar volta para o grupo (Tasks 5 e 6).
- **Puxar o inimigo para longe**: ele desiste, volta e recupera a vida, sem
  poder apanhar de graça no caminho (Tasks 1 e 5).

## Os três tipos

| | `Lost1`, o arrastado | `Lost2`, o ligeiro | `Lost3`, o pesado |
|---|---|---|---|
| Ideia | corpo curvado em trapos, com um pedaço de madeira na mão | magro, quase de quatro, dedos compridos | largo, com restos de armadura e uma marreta |
| O que ensina | ler o aviso e esquivar | não gastar toda a stamina | esperar a abertura; não trocar golpes |
| Vida | 60 | 36 | 130 |
| Andar / perseguir | 1,2 / 2,6 m/s | 1,6 / 5,0 m/s | 1,0 / 2,2 m/s |
| Golpe A (aviso, dano) | pancada de lado: 0,65 s, 18 | dois arranhões: 0,45 s, 11 cada | marretada: 0,95 s, 38 |
| Golpe B (aviso, dano) | investida de 2 m: 0,80 s, 24 | bote de 3 m: 0,60 s, 16 | varrida larga: 0,75 s, 26 |
| Volta do golpe | 0,70 s | 0,55 s, e recua 2 m | 1,10 s |
| Cambaleia com | qualquer golpe | qualquer golpe | só golpe pesado |

| Outros números | Valor |
|---|---|
| Visão | 9 m, num cone de 120° |
| Audição | 2,5 m com ele andando; 6 m correndo ou golpeando |
| Tempo até esquecer sem ver | 4 s |
| Desiste ao se afastar do posto | 16 m |
| Espera entre golpes do mesmo inimigo | 0,8 a 1,8 s, sorteada |
| Atacando ao mesmo tempo | 1; os outros rodeiam a 3 m |
| Pausa do grupo entre dois golpes | 0,5 s |
| Cambaleio / sem cambalear de novo | 0,40 s / 0,50 s |
| Barrinha de vida | some 4 s depois do último dano |
| Corpo no chão | 2,5 s, depois se desfaz em letras |

São valores iniciais, em arquivos `.tres`. A pessoa julga no fim.

**Caminho até o jogador:** eles andam em linha reta e desviam do que estiver à
frente com três raios curtos. Basta para campo aberto com pedras. Mapa de
caminhos (navegação) entra na Fase 7, com os mapas de verdade; até lá, um
inimigo pode desistir atrás de um muro comprido.

## Estrutura de arquivos

```
game/enemies/
  enemy_data.gd          números de um tipo (Resource)
  enemy_senses.gd        viu, ouviu, esqueceu
  enemy_brain.gd         patrulhar, perseguir, rodear, atacar, voltar
  attack_turns.gd        de quem é a vez de atacar
  steering.gd            rumo com desvio de obstáculos e dos colegas
  enemy.gd               o corpo na cena
  enemy_animator.gd      passada, golpes, tombo e queda
  enemy_poses.gd         poses dos golpes, em números
  enemy_life_bar.gd/.tscn
  types/lost_1.tres/.tscn, lost_2.tres/.tscn, lost_3.tres/.tscn
game/dev/models/enemy_models.gd
game/world/fx/dissolve_letters.gd/.tscn
```

---

### Task 1: O cérebro

**Files:**
- Create: `game/enemies/enemy_data.gd`, `enemy_brain.gd`, `types/*.tres`
- Test: `game/tests/unit/test_enemy_brain.gd`, `test_enemy_data.gd`

**Interfaces:**
- Consumes: `AttackData`, `Health`, `Hit`.
- Produces: `EnemyData` (`life`, `walk_mps`, `chase_mps`,
  `attacks: Array[AttackData]`, `attack_ranges_m: Array[float]`, `back_off_m`,
  `needs_heavy_to_stagger: bool`, `sight_m`, `sight_deg`, `forget_s`,
  `leash_m`, `wait_min_s`, `wait_max_s`).
- Produces: `EnemyBrain` com
  `enum State { PATROL, ALERT, CHASE, CIRCLE, WINDUP, ACTIVE, RECOVER, STAGGER, RETURN, DEAD }`,
  `state`, `progress: float`, `attack: AttackData`, `signal attack_started`,
  `signal swung`, `signal died`,
  `_init(data: EnemyData, health: Health, rng: RandomNumberGenerator)`,
  `step(sees: bool, distance_m: float, from_home_m: float, may_attack: bool, delta: float) -> void`,
  `receive(hit: Hit) -> bool`, `can_turn() -> bool`, `speed() -> float`,
  `forget() -> void`.

- [x] **Step 1: Escrever os testes**: `test_patrols_until_it_sees`,
  `test_the_alert_lasts_before_the_chase` (0,35 s parado ao perceber),
  `test_attacks_only_in_range_and_on_its_turn`,
  `test_waits_between_attacks` (entre 0,8 e 1,8 s),
  `test_turns_only_until_the_last_fifth_of_the_windup`,
  `test_a_light_hit_staggers_lost_1_but_not_lost_3`,
  `test_a_heavy_hit_staggers_lost_3`, `test_stagger_has_a_pause`,
  `test_forgets_after_four_seconds`, `test_too_far_from_home_returns_and_heals`,
  `test_it_ignores_hits_while_returning`, `test_dies_once_from_any_state`;
  em `test_enemy_data.gd`, `test_every_attack_warns_for_at_least_045_s` e
  `test_types_match_the_plan` (vida 60, 36 e 130).
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha, `EnemyBrain` não existe.
- [x] **Step 3: Implementar** as duas classes e os três `.tres`.
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 2: Ver e ouvir

**Files:**
- Create: `game/enemies/enemy_senses.gd`
- Modify: `game/player/player.gd`
- Test: `game/tests/unit/test_enemy_senses.gd`

**Interfaces:**
- Produces: `EnemySenses` com
  `static func notices(eye: Vector3, facing: Vector3, target: Vector3, noise_m: float, data: EnemyData) -> bool`
  e `func sees(space: PhysicsDirectSpaceState3D, eye: Vector3, facing: Vector3, target: Vector3, noise_m: float, data: EnemyData) -> bool`
  (o mesmo, mais o raio contra a camada `world`).
- Produces: `Player.noise_m() -> float` (0 parado, 2,5 andando, 6 correndo ou
  golpeando).

- [x] **Step 1: Escrever os testes**: `test_sees_in_front`,
  `test_does_not_see_behind_or_beyond_nine_meters`,
  `test_hears_running_behind_but_not_standing`, `test_walls_block_the_sight`,
  `test_the_player_makes_noise_when_running_and_swinging`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.** O raio roda 5 vezes por segundo em cada inimigo,
  em quadros alternados.
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 3: Os três corpos

**Files:**
- Create: `game/dev/models/enemy_models.gd`, `types/*.tscn`
- Modify: `game/dev/build_models.gd` (grupo `inimigos`)
- Test: `game/tests/unit/test_enemy_models.gd`

**Interfaces:**
- Produces: em cada cena, as juntas `Body/Hips`, `Body/Hips/LegLeft|LegRight/Shin`,
  `Body/Torso`, `Body/Torso/Head`, `Body/Torso/ArmLeft|ArmRight/Forearm`.

Silhuetas bem diferentes a 12 m: o arrastado é um gancho, o ligeiro é baixo e
comprido, o pesado é um bloco. Rosto coberto ou apagado em todos. Cerca de
12 mil triângulos por inimigo.

- [x] **Step 1: Escrever os testes**: `test_every_type_has_all_the_joints`,
  `test_no_body_is_too_heavy` (até 15 mil triângulos),
  `test_no_red_or_orange_in_the_bodies`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Modelar** e revisar em quatro vistas.
- [x] **Step 4: Exportar, fotografar e medir FPS no Chrome com os três
  parados.** Expected: acima de 60. Abaixo disso, reduzir a malha antes de seguir.

### Task 4: Andar até ele

**Files:**
- Create: `game/enemies/steering.gd`, `game/enemies/enemy.gd`
- Test: `game/tests/unit/test_steering.gd`, `test_enemy.gd`

**Interfaces:**
- Consumes: `EnemyBrain`, `EnemySenses`.
- Produces: `Steering.direction(wanted: Vector3, blocked_left: bool, blocked_center: bool, blocked_right: bool, neighbours: PackedVector3Array) -> Vector3`
  (estática; `neighbours` são vetores até os colegas próximos).
- Produces: `Enemy extends CharacterBody3D` com `@export var data: EnemyData`,
  `@export var patrol_points: PackedVector3Array`, `brain`, `health`,
  `hurtbox`, grupo `lock_target`, `lock_point()`, `can_be_locked()`.

- [x] **Step 1: Escrever os testes**: `test_goes_straight_when_free`,
  `test_turns_to_the_free_side`, `test_pushes_away_from_neighbours`; com
  física, `test_walks_around_a_rock_to_reach_the_player`,
  `test_gives_up_when_stuck` (3 s sem avançar: volta ao posto),
  `test_patrols_between_points`, `test_two_enemies_do_not_overlap`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.**
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 5: Atacar em grupo

**Files:**
- Create: `game/enemies/attack_turns.gd`
- Modify: `game/enemies/enemy.gd`
- Test: `game/tests/unit/test_attack_turns.gd`, `test_enemy.gd`

**Interfaces:**
- Consumes: `SwingArea.sweep`, `Hurtbox.strike`, `Player.health`.
- Produces: `AttackTurns` com `const AT_ONCE := 1`, `const GAP_S := 0.5`,
  `func ask(who: Object) -> bool`, `func release(who: Object) -> void`,
  `func tick(delta: float) -> void`. Um para a cena toda.

- [x] **Step 1: Escrever os testes**: `test_only_one_attacks_at_a_time`,
  `test_the_gap_between_turns`, `test_a_freed_enemy_gives_the_turn_back`; em
  `test_enemy.gd`, `test_its_blow_hurts_the_player_once`,
  `test_a_dodge_goes_through_it`, `test_the_shield_stops_it`,
  `test_dying_cancels_its_blow_and_frees_the_turn`,
  `test_it_leaves_a_dead_player_alone`, `test_enemies_do_not_hit_each_other`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.** Sem a vez, o inimigo rodeia a 3 m, de frente.
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 6: Movimento, golpes e morte no corpo

**Files:**
- Create: `game/enemies/enemy_animator.gd`, `enemy_poses.gd`,
  `game/world/fx/dissolve_letters.gd/.tscn`
- Test: `game/tests/unit/test_enemy_animator.gd`

**Interfaces:**
- Consumes: `EnemyBrain.state`, `progress`, `attack.pose`; `Gait`.
- Produces: `EnemyAnimator.advance(brain: EnemyBrain, velocity: Vector3, facing: Vector3, delta: float) -> void`
  e `EnemyPoses.at(pose: StringName, state: EnemyBrain.State, progress: float) -> Dictionary`.

Cada tipo anda de um jeito: um arrasta a perna, outro corre baixo com as mãos
quase no chão, o terceiro balança de um lado para o outro. No aviso, a arma ou
a mão recebe um brilho frio que cresce até o golpe. Ao morrer, os joelhos
cedem, o corpo cai para onde foi empurrado e se desfaz em letras que sobem.

- [x] **Step 1: Escrever os testes**: `test_feet_touch_the_ground`,
  `test_poses_join_without_a_jump` (menos de 0,05 rad),
  `test_the_warning_glow_grows_until_the_blow`,
  `test_the_body_disappears_after_dissolving`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar** e revisar cada golpe em tira de quadros.
- [x] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected:
  passa; o aviso de cada golpe se lê parado, a 12 m.

### Task 7: Barrinha de vida e laboratório

**Files:**
- Create: `game/enemies/enemy_life_bar.gd/.tscn`
- Modify: `game/lab/lab.gd`, `lab_content.tscn`, `game/project.godot`
  (`lab_enemies`, tecla N)
- Test: `game/tests/unit/test_enemy_life_bar.gd`, `test_input_map.gd`, `test_lab_scene.gd`

**Interfaces:**
- Consumes: `TextBar.format_bar`, `Health.changed`.
- Produces: `EnemyLifeBar.watch(health: Health) -> void`.

No laboratório, N alterna: nenhum, um `Lost1`, um `Lost2`, um `Lost3`, os três
juntos. O grupo renasce 4 s depois de morrer o último, e também quando o
jogador morre.

- [x] **Step 1: Escrever os testes**: `test_hidden_until_the_first_damage`,
  `test_hides_after_four_seconds`, `test_disappears_with_the_dead`,
  `test_the_key_cycles_the_groups`, `test_player_death_resets_the_group`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.**
- [x] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected: passa;
  a barrinha fica sobre a cabeça e some sozinha.

### Task 8: Revisão, medição e entrega

**Files:**
- Modify: `docs/estilo/guia-de-estilo.md`, `docs/pendencias.md`,
  `docs/superpowers/plans/2026-12-15-00-roteiro.md`

- [x] **Step 1: Medir FPS no Chrome** lutando com os três, nos três modos
  (normal, chuva, masmorra). Expected: acima de 60 em todos.
- [x] **Step 2: Revisar a fase inteira** contra o Review Focus e corrigir, com
  teste antes, o que for importante.
- [x] **Step 3: Atualizar os documentos**: guia de estilo, lista de teste em
  português simples, números medidos.
- [x] **Step 4: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: tudo
  passa e `build/web/index.html` existe.
- [x] **Step 5: Commit único da fase** (`feat: inimigos comuns`), push, e pedir
  à pessoa que jogue. A fase só vira "concluída" com o "ok" dela.

## Fora desta fase

Moeda e volta ao descansar (Fase 5); mapa de caminhos (Fase 7); inimigos que
atiram, e os raros que também fizeram pactos, ainda não confirmados pela
pessoa; aparência própria de cada região (Fases 7 e 11); sons (Fase 14).
