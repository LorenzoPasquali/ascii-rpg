# Fase 3 — Combate base: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** bater, defender, levar dano e morrer: ataque leve e pesado em cada
mão, escudo, vida, travar no alvo e dois bonecos de treino no laboratório.

**Architecture:** as regras ficam em classes puras, como na Fase 2. `Fighter`
decide em que momento do golpe ele está; `PlayerMotor` continua dono da
velocidade e pergunta ao `Fighter` quanto pode andar. O acerto é um leque que
se abre junto com a lâmina (`SwingArea`), e não a malha da espada. Quem apanha
tem um `Hurtbox` com uma `Health`: jogador, boneco de treino e, na Fase 4, os
inimigos usam a mesma peça.

**Tech Stack:** Godot 4.8, GDScript, física 3D da Godot, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 6, 7.2, 7.3, 9, 10 e 13). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**. **60 FPS** a 1080p num notebook comum.
- Toda entrada passa pelo `InputMap`. As ações desta fase **já existem**:
  `attack_left`, `attack_right`, `lock_target` (Q), `switch_target` (Tab).
- Nomes no código em inglês; comentários e documentos em português.
- Clique **esquerdo** = mão esquerda; clique **direito** = mão direita.
  Segurar = pesado; com escudo, segurar = bloquear.
- Sem alvo travado ele encara o cursor; com alvo travado, encara o alvo, não
  importa onde esteja o mouse.
- No jogo ele começa com **uma mão só e sem pulo**. No laboratório, H e J
  ligam os dois.
- **Mundo morto**: faíscas e poeira em osso e cinza. Vermelho só na faixa da
  cintura do jogador; laranja só em fogo e luz. Nada de sangue vermelho.
- Nada de lore, nome ou texto novo. A tela de morte só escurece: o texto dela
  é **[a definir]**.
- Modelos nossos, gerados por `game/dev/build_models.gd`.
- **Visual polido**: toda pose nova é fotografada no Chrome e comparada com
  `examples/ExampleMAster.mp4`.
- Um commit por tarefa; nunca commitar `build/`, `game/.godot/` nem
  `tools/godot-path.local`.

## Review Focus

- **Clique muito rápido ou jogo engasgado**: o golpe sai mesmo assim, e um
  clique dado no fim de um golpe vale para o próximo (Tasks 1 e 3).
- **Soltar o botão fora da janela ou dar Alt+Tab segurando o clique**: ao
  voltar, ele não fica carregando nem bloqueando sozinho (Tasks 3 e 7).
- **Um golpe atravessando parede, ou acertando o mesmo alvo duas vezes**: não
  pode (Task 4).
- **Alvo travado que morre, some ou fica longe**: a trava solta sozinha e ele
  volta a olhar para o cursor (Task 9).
- **Levar dano durante esquiva, pulo, golpe carregado ou já morto**: cada caso
  tem uma resposta só, sem ficar preso num estado (Tasks 3 e 8).

## Números iniciais

Chutes para começar, todos em arquivos `.tres`. A pessoa julga no fim.

| Golpe | Preparo | Acerta | Volta | Dano | Stamina | Alcance | Arco | Passo |
|---|---|---|---|---|---|---|---|---|
| Espada leve 1 | 0,20 s | 0,12 s | 0,30 s | 20 | 18 | 2,0 m | 130° | 0,5 m |
| Espada leve 2 | 0,16 s | 0,12 s | 0,36 s | 22 | 18 | 2,0 m | 130° | 0,5 m |
| Espada pesado | 0,20 s + carga de 0,35 a 0,90 s | 0,14 s | 0,55 s | 45 a 60 | 32 | 2,2 m | 70° | 0,9 m |
| Garra leve 1 e 2 | 0,13 s | 0,10 s | 0,24 s | 14 | 13 | 1,4 m | 110° | 0,4 m |
| Garra pesado | 0,16 s + carga de 0,30 a 0,80 s | 0,12 s | 0,45 s | 34 a 46 | 26 | 1,6 m | 90° | 1,1 m |

| Outros | Valor |
|---|---|
| Vida do jogador / do boneco | 100 / 120 |
| Andando no preparo e na volta / bloqueando | 25% / 45% da velocidade |
| Clique adiantado | vale por 0,20 s |
| Esquiva cancela a volta do golpe | a partir da metade dela |
| Congelada no acerto (leve / pesado) | 0,05 s / 0,10 s |
| Escudo | segura 100% do dano num arco de 140° à frente; cada golpe custa 1,2 de stamina por ponto de dano |
| Guarda quebrada (stamina zerou bloqueando) | 0,9 s sem reagir |
| Cambaleio ao levar dano | 0,35 s; depois, 0,30 s sem cambalear de novo |
| Boneco que bate | golpe de 25 a cada 2,5 s, com 0,6 s de aviso |
| Travar no alvo | até 14 m; solta além de 18 m |
| Morte | 1,2 s caído, 0,6 s escurecendo, volta ao começo com vida cheia |

**Leve ou pesado, sem atraso:** o preparo começa no instante do clique. Se no
fim do preparo o botão já foi solto, sai o leve; se continua apertado, o mesmo
gesto segue carregando e vira o pesado.

## Estrutura de arquivos

```
game/combat/
  health.gd             vida: perder, encher, morrer
  hit.gd                um golpe que chegou: dano, direção, peso
  attack_data.gd        tempos e números de um golpe (Resource)
  weapon_data.gd        uma arma: golpes, escudo ou não, cena da peça (Resource)
  fighter.gd            em que momento do golpe, bloqueio ou tombo ele está
  swing_area.gd         quem o leque da lâmina já alcançou
  hurtbox.gd            Area3D de quem pode apanhar
  lock_on.gd            escolher, trocar e soltar o alvo
  weapons/sword.tres, claw.tres, shield.tres, sword_left.tres
game/player/rig/attack_poses.gd     poses dos golpes, em números
game/world/training/dummy.gd/.tscn, striking_dummy.gd/.tscn
game/world/fx/hit_sparks.gd/.tscn, blade_trail.gd/.tscn, lock_ring.tscn
game/ui/text_bar.gd (sai de stamina_bar.gd), fade.gd
```

Física: a camada 3 (`enemies`) recebe os `Hurtbox` dos alvos; a 2 (`player`),
o do jogador; paredes continuam na 1.

---

### Task 1: O pedido de ataque

**Files:**
- Modify: `game/player/player_input.gd`, `game/player/player.gd`
- Create: `game/combat/attack_button.gd`
- Test: `game/tests/unit/test_attack_button.gd`

**Interfaces:**
- Produces: `class_name AttackButton extends RefCounted` com
  `const BUFFER_S := 0.2`, `var held: bool`,
  `func update(just_pressed: bool, pressed: bool, delta: float) -> void`,
  `func wants() -> bool`, `func consume() -> void`, `func reset() -> void`.
- Produces: em `PlayerInput`, `var left: AttackButton` e
  `var right: AttackButton`.

- [ ] **Step 1: Escrever os testes**

```gdscript
func test_a_click_shorter_than_a_frame_still_counts():
	button.update(true, false, DT)
	assert_true(button.wants())
	assert_false(button.held)

func test_an_early_click_expires():
	button.update(true, false, DT)
	for i in 13:
		button.update(false, false, DT)
	assert_false(button.wants())

func test_consuming_forgets_the_click_but_not_the_finger():
	button.update(true, true, DT)
	button.consume()
	assert_false(button.wants())
	assert_true(button.held)

func test_reset_releases_everything():
	button.update(true, true, DT)
	button.reset()
	assert_false(button.wants() or button.held)
```

- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha, `AttackButton` não existe.
- [ ] **Step 3: Implementar `AttackButton`** e preenchê-lo em
  `Player._read_input`; `_forget_input` chama `reset()` nos dois.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: tudo passa.
- [ ] **Step 5: Commit** `feat: clique de ataque com tolerância`

### Task 2: Vida, golpe e dados das armas

**Files:**
- Create: `game/combat/health.gd`, `hit.gd`, `attack_data.gd`,
  `weapon_data.gd`, `weapons/*.tres`
- Test: `game/tests/unit/test_health.gd`, `test_weapons.gd`

**Interfaces:**
- Produces: `Health` (`signal changed(current: float, maximum: float)`,
  `signal died`, `maximum`, `current`, `_init(maximum: float)`,
  `take(amount: float) -> void`, `refill() -> void`, `is_dead() -> bool`,
  `ratio() -> float`).
- Produces: `Hit` (`damage: float`, `direction: Vector3` de quem bate para quem
  apanha, `heavy: bool`, `source: Node3D`).
- Produces: `AttackData` (`windup_s`, `active_s`, `recover_s`, `damage`,
  `stamina_cost`, `reach_m`, `arc_deg`, `step_m`, `freeze_s`, `pose: StringName`;
  no pesado também `charge_min_s`, `charge_max_s`, `damage_full`).
- Produces: `WeaponData` (`part: PackedScene`, `light: Array[AttackData]`,
  `heavy: AttackData`, `blocks: bool`, `block_arc_deg`, `block_cost_per_damage`).

- [ ] **Step 1: Escrever os testes**: `test_damage_never_goes_below_zero`,
  `test_dies_only_once` (dois `take(999)`, um `died`),
  `test_the_dead_take_no_damage`, `test_refill_revives`; em `test_weapons.gd`,
  `test_every_weapon_file_is_complete` (toda arma que não bloqueia tem dois
  leves e um pesado; todo tempo, dano e alcance é maior que zero) e
  `test_the_sword_matches_the_plan` (dano 20, 22 e 45; alcance 2,0 e 2,2).
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar** as quatro classes e os `.tres` com a tabela acima.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.
- [ ] **Step 5: Commit** `feat: vida, golpes e armas em dados`

### Task 3: `Fighter`, o relógio do combate

**Files:**
- Create: `game/combat/fighter.gd`
- Modify: `game/player/player_motor.gd`
- Test: `game/tests/unit/test_fighter.gd`, `test_player_motor.gd`

**Interfaces:**
- Consumes: `AttackButton`, `WeaponData`, `AttackData`, `Stamina`, `Hit`.
- Produces: `Fighter` com `enum State { FREE, WINDUP, CHARGE, ACTIVE, RECOVER, BLOCK, STAGGER, DEAD }`,
  `enum Hand { LEFT, RIGHT }`, `state`, `hand`, `attack: AttackData`,
  `progress: float` (0 a 1 dentro do estado), `charge: float` (0 a 1);
  `signal attack_started`, `signal swung`, `signal blocked(hit: Hit)`,
  `signal hurt(hit: Hit)`, `signal guard_broken`;
  `_init(stamina: Stamina, health: Health)`,
  `set_weapon(hand: Hand, weapon: WeaponData) -> void`,
  `step(input: PlayerInput, grounded: bool, delta: float) -> void`,
  `receive(hit: Hit, facing: Vector3, invulnerable: bool) -> bool`
  (verdadeiro se o golpe contou), `damage() -> float`, `move_scale() -> float`,
  `can_turn() -> bool`, `can_dodge() -> bool`, `can_jump() -> bool`,
  `cancel() -> void`, `revive() -> void`.
- Produces: em `PlayerMotor`, `var fighter: Fighter` opcional. Sem ele, o motor
  se comporta como hoje e os testes da Fase 2 não mudam.

Regras que os testes fixam:

- Só uma mão age por vez. Mão vazia, ou a esquerda sem `second_hand`, não faz
  nada. Não se ataca no ar nem na esquiva.
- Os leves alternam 1, 2, 1…; a sequência volta ao 1 depois de 0,6 s livre.
- A carga solta sozinha ao chegar em `charge_max_s`. Solta antes de
  `charge_min_s`, espera até ele. O dano vai de `damage` a `damage_full`.
- Ele gira no preparo e na carga; não gira em `ACTIVE` nem em `RECOVER`.
- A stamina é gasta quando o golpe sai, e não no clique.
- Esquiva: permitida em `FREE`, `BLOCK`, e em `RECOVER` com `progress >= 0.5`.
- Cambalear cancela preparo e carga, mas não `ACTIVE`.

- [ ] **Step 1: Escrever os testes**: `test_a_tap_is_a_light_attack`,
  `test_holding_becomes_a_heavy_without_restarting`,
  `test_full_charge_hits_harder_and_releases_alone`,
  `test_early_click_chains_the_second_light`,
  `test_the_combo_resets_after_a_pause`,
  `test_no_attack_without_stamina`, `test_empty_hand_does_nothing`,
  `test_left_hand_needs_the_second_hand`,
  `test_dodge_cancels_only_the_late_recovery`,
  `test_block_stops_frontal_damage_and_costs_stamina` (25 de dano custam 30),
  `test_block_does_not_cover_the_back`,
  `test_running_out_of_stamina_breaks_the_guard`,
  `test_dodging_ignores_the_hit` (`receive` devolve falso),
  `test_stagger_interrupts_the_charge_but_not_the_swing`,
  `test_repeated_hits_do_not_lock_him_forever`,
  `test_the_dead_do_nothing_until_revived`; em `test_player_motor.gd`,
  `test_attacking_slows_the_walk`, `test_the_swing_steps_forward` (a soma do
  avanço em `ACTIVE` dá `step_m`, com erro de 5%) e
  `test_shift_held_does_not_run_while_blocking`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar** `Fighter` e a ligação no motor.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa, inclusive a Fase 2.
- [ ] **Step 5: Commit** `feat: regras do combate`

### Task 4: O leque que acerta

**Files:**
- Create: `game/combat/hurtbox.gd`, `game/combat/swing_area.gd`
- Test: `game/tests/unit/test_swing_area.gd`

**Interfaces:**
- Produces: `Hurtbox extends Area3D` com `signal struck(hit: Hit)`,
  `@export var radius_m := 0.4`, `func strike(hit: Hit) -> void`.
- Produces: `SwingArea` com `static func covers(origin: Vector3, facing: Vector3, target: Vector3, target_radius: float, attack: AttackData, progress: float, from_right: bool) -> bool`,
  `func begin() -> void` (esquece quem já apanhou) e
  `func sweep(space: PhysicsDirectSpaceState3D, origin: Vector3, facing: Vector3, attack: AttackData, progress: float, from_right: bool, mask: int) -> Array[Hurtbox]`
  (só os novos).

O leque vai do lado em que a lâmina começa até `progress * arc_deg`, para o
acerto acontecer quando a lâmina passa. A altura aceita é de 1,2 m para cima
ou para baixo. Entre o peito de quem bate e o alvo, um raio na camada `world`
não pode bater em nada.

- [ ] **Step 1: Escrever os testes**: `test_hits_in_front_within_reach`,
  `test_misses_behind_and_beyond_reach`,
  `test_the_far_side_is_hit_only_at_the_end_of_the_swing`,
  `test_the_target_radius_counts`, `test_each_target_is_hit_once_per_swing`,
  `test_two_targets_are_both_hit`, `test_walls_stop_the_blade`,
  `test_a_target_on_a_high_ledge_is_safe`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** Busca com `intersect_shape` de uma esfera de
  raio `reach_m + 0.5`, e `covers` para o resto.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.
- [ ] **Step 5: Commit** `feat: acerto em leque, com paredes`

### Task 5: Boneco de treino

**Files:**
- Create: `game/dev/models/training_models.gd`, `game/world/training/dummy.gd/.tscn`
- Modify: `game/dev/build_models.gd` (grupo `treino`), `game/lab/lab_content.tscn`
- Test: `game/tests/unit/test_dummy.gd`

**Interfaces:**
- Consumes: `Hurtbox`, `Health`, `Hit`.
- Produces: `TrainingDummy extends Node3D` com `health: Health`,
  `signal hurt(hit: Hit)`, grupo `lock_target`, `func lock_point() -> Vector3`.

Espantalho de treino: poste torto, saco de palha amarrado com corda, elmo
velho amassado e travessa no lugar dos braços. Material de personagem, para as
letras serem pequenas. Ao apanhar, balança como mola na direção do golpe (mais
no pesado); com vida zero, tomba e levanta inteiro depois de 3 s.

- [ ] **Step 1: Escrever os testes**: `test_a_hit_removes_life_and_tilts_away`,
  `test_it_returns_upright`, `test_it_falls_and_comes_back_full`,
  `test_it_is_not_a_target_while_down`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Modelar e implementar**; dois bonecos perto da fogueira.
- [ ] **Step 4: Rodar `tools/test.sh`, exportar e fotografar no Chrome.**
  Expected: passa; o boneco se lê como espantalho com elmo a 12 m.
- [ ] **Step 5: Commit** `feat: boneco de treino`

### Task 6: Os golpes no corpo

**Files:**
- Create: `game/player/rig/attack_poses.gd`
- Modify: `game/player/rig/rig_animator.gd`, `game/player/player.gd`
- Test: `game/tests/unit/test_attack_poses.gd`, `test_rig_animator.gd`, `test_player.gd`

**Interfaces:**
- Consumes: `Fighter`, `SwingArea`.
- Produces: `AttackPoses.at(pose: StringName, state: Fighter.State, progress: float, charge: float) -> Dictionary`
  com `torso: Vector3`, `shoulder: Vector3`, `elbow: float`,
  `blade: Vector2` (subida e giro no espaço do corpo), `crouch_m: float`.
- Produces: `RigAnimator.fighter: Fighter`; `Player.fighter`, `Player.health`,
  `Player.hurtbox`, `signal Player.hit_landed(target: Hurtbox, hit: Hit)`.

Poses: `slash_right` (da direita para a esquerda), `slash_left` (a volta),
`overhead` (pesado: lâmina acima do ombro, carga tremendo, queda à frente),
`claw_right`, `claw_left` e `claw_lunge`. O quadril começa o giro, o tronco
segue e o braço chega por último; a volta passa um pouco do ponto e assenta.
Os pés continuam com a passada da Fase 2, e o passo à frente planta o pé bom.
A garra vale para o braço de demônio sem arma na mão.

- [ ] **Step 1: Escrever os testes**:
  `test_the_blade_crosses_the_front_during_active` (o giro da lâmina troca de
  sinal dentro de `ACTIVE`, para cada `slash`), `test_poses_join_without_a_jump`
  (entre o fim de um estado e o começo do próximo, menos de 0,05 rad),
  `test_the_tip_stays_above_the_ground`,
  `test_the_player_hits_the_dummy_in_front` (cena com física: clique direito,
  e o boneco perde 20) e `test_the_player_does_not_hit_behind`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar** e revisar cada golpe em tira de quadros.
- [ ] **Step 4: Rodar `tools/test.sh`, exportar e fotografar no Chrome.**
  Expected: passa; preparo, corte e volta se distinguem parados.
- [ ] **Step 5: Commit** `feat: golpes com corpo inteiro`

### Task 7: Peso no acerto

**Files:**
- Create: `game/world/fx/hit_sparks.gd/.tscn`, `blade_trail.gd/.tscn`
- Modify: `game/player/player.gd`, `game/camera/game_camera.gd`,
  `game/player/rig/rig_animator.gd`
- Test: `game/tests/unit/test_hit_feel.gd`, `test_game_camera.gd`

**Interfaces:**
- Produces: `Player.freeze(seconds: float) -> void`,
  `GameCamera.shake(amount: float) -> void` e `GameCamera.shake_scale := 1.0`.

A congelada para só quem bate e quem apanha: o mundo, a grama e a água
continuam. O tremor da câmera é por "trauma" (some sozinho) e não entra na
mira. O rastro da lâmina é um arco de letras `/-\` claras que some em 0,15 s;
as faíscas são letras `*+'` cor de osso, na direção do golpe.

- [ ] **Step 1: Escrever os testes**: `test_freeze_pauses_the_swing_and_resumes`,
  `test_two_hits_at_once_freeze_only_once`,
  `test_a_click_during_the_freeze_is_kept`, `test_shake_fades_to_zero`,
  `test_shake_does_not_move_the_aim`, `test_shake_can_be_turned_off`,
  `test_losing_focus_releases_charge_and_block`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected:
  passa; rastro e faísca aparecem sobre a grama.
- [ ] **Step 5: Commit** `feat: congelada, faíscas e rastro da lâmina`

### Task 8: Escudo, dano e morte

**Files:**
- Create: `game/player/rig/parts/shield_test.tscn` (e a malha),
  `game/world/training/striking_dummy.gd/.tscn`, `game/ui/text_bar.gd`, `game/ui/fade.gd`
- Modify: `game/player/player.gd`, `rig_animator.gd`, `game/ui/hud.tscn`,
  `game/lab/lab.gd`, `lab_content.tscn`, `project.godot` (`lab_left_hand`, tecla K)
- Test: `game/tests/unit/test_striking_dummy.gd`, `test_text_bar.gd`,
  `test_player.gd`, `test_rig_animator.gd`, `test_input_map.gd`

**Interfaces:**
- Consumes: `Fighter.receive`, `Hurtbox`.
- Produces: `TextBar` com `static func format_bar(ratio: float, width: int) -> String`
  e `func show_value(current: float, maximum: float) -> void`, no lugar de
  `StaminaBar`; `Player.died`, `Player.revive() -> void`;
  `StrikingDummy extends TrainingDummy`, com `signal struck_out`.

Vida em cima, stamina embaixo, no canto superior esquerdo. A barra de vida é
cor de osso; o que acabou de ser perdido fica cinza por 0,5 s antes de sumir.
O escudo é pequeno, de madeira com aro de ferro. O boneco que bate é um poste
giratório com um braço de madeira: recua e brilha por 0,6 s antes do golpe. No
laboratório, K alterna a mão esquerda entre garra, escudo e espada.

- [ ] **Step 1: Escrever os testes**: `test_the_warning_comes_before_the_blow`
  (0,6 s), `test_it_hits_only_who_is_in_reach`, `test_a_dodge_goes_through_it`,
  `test_the_shield_in_front_saves_the_life`,
  `test_death_falls_fades_and_returns_to_the_start` (vida e stamina cheias, no
  ponto inicial, estado `FREE`), `test_he_cannot_act_while_dead`,
  `test_raising_the_shield_covers_the_front` (o centro do escudo fica à frente
  do peito), e os de `StaminaBar` passados para `TextBar`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected:
  passa; aviso, bloqueio, cambaleio e queda se distinguem.
- [ ] **Step 5: Commit** `feat: escudo, dano e morte`

### Task 9: Travar no alvo

**Files:**
- Create: `game/combat/lock_on.gd`, `game/world/fx/lock_ring.tscn`
- Modify: `game/player/player.gd`, `game/camera/game_camera.gd`, `game/lab/lab.gd`
- Test: `game/tests/unit/test_lock_on.gd`, `test_player.gd`, `test_game_camera.gd`

**Interfaces:**
- Consumes: grupo `lock_target`, `lock_point()`.
- Produces: `LockOn` com `const REACH_M := 14.0`, `const LOSE_M := 18.0`,
  `var target: Node3D`, `signal changed(target: Node3D)`,
  `func toggle(center: Vector3, facing: Vector3, targets: Array[Node3D]) -> void`,
  `func next(center: Vector3, targets: Array[Node3D]) -> void`,
  `func refresh(center: Vector3) -> void`, `func release() -> void`.

Q escolhe quem está mais perto da direção do olhar, e a distância desempata; Q
de novo solta. Tab vai para o próximo no sentido do relógio em volta dele. Um
anel de letras claras marca o alvo no chão. A câmera passa a mirar um ponto a
30% do caminho até o alvo, para os dois caberem na tela.

- [ ] **Step 1: Escrever os testes**: `test_picks_the_one_he_is_looking_at`,
  `test_ignores_targets_out_of_reach`, `test_next_goes_around_and_returns`,
  `test_a_dead_or_freed_target_is_released`, `test_distance_releases_it`,
  `test_he_faces_the_target_wherever_the_mouse_is`,
  `test_without_targets_nothing_happens`,
  `test_the_camera_shows_both`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Rodar `tools/test.sh`; no Chrome, conferir que Tab não tira o
  foco do jogo e que o botão direito não abre o menu do navegador.**
  Expected: passa; o anel aparece e nenhum menu abre.
- [ ] **Step 5: Commit** `feat: travar e trocar de alvo`

### Task 10: Revisão, medição e entrega

**Files:**
- Modify: `docs/estilo/guia-de-estilo.md`, `docs/pendencias.md`,
  `docs/superpowers/plans/2026-12-15-00-roteiro.md`, legenda em `game/lab/lab.gd`

- [ ] **Step 1: Medir FPS no Chrome** nos três modos, lutando com os dois
  bonecos. Expected: acima de 60 em todos.
- [ ] **Step 2: Revisar a fase inteira** contra o Review Focus e corrigir, com
  teste antes, o que for importante.
- [ ] **Step 3: Atualizar os documentos**: cores e letras dos efeitos, lista de
  teste em português simples, números medidos.
- [ ] **Step 4: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: tudo
  passa e `build/web/index.html` existe.
- [ ] **Step 5: Commit** `docs: fase 3 pronta para teste` e pedir à pessoa que
  jogue. A fase só vira "concluída" com o "ok" dela.

## Fora desta fase

Inimigos que andam (Fase 4); frasco de cura, moeda e ponto de descanso (Fase
5); aparo, troca de armas pelo menu e armas novas (Fase 9); sons (Fase 14).
