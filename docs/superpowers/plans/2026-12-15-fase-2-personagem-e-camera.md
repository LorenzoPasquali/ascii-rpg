# Fase 2 — Personagem e câmera: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** controlar o personagem na cena do laboratório: andar, correr,
esquivar, pular, com stamina, colisões, câmera que segue e boneco de
partes trocáveis virado para o cursor do mouse.

**Architecture:** as regras do movimento ficam em classes puras, sem cena
(`Stamina`, `TapOrHold`, `PlayerMotor`), testadas sozinhas. O nó `Player`
(`CharacterBody3D`) lê o `InputMap`, pergunta ao motor a velocidade, move o
corpo e anima o boneco (`PlayerRig`). O `Player` entra em
`lab_content.tscn` no lugar do boneco que andava sozinho, e a câmera do
laboratório vira a câmera do jogo.

**Tech Stack:** Godot 4.8, GDScript, física 3D da Godot, interpolação de
física, uniformes globais de shader, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 6, 7.3, 7.5, 9, 10 e 13). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded** (`variant/thread_support=false`).
- **60 FPS** num notebook comum, navegador desktop, 1080p.
- Toda entrada passa pelo `InputMap`, com nomes em inglês.
- Nomes no código em inglês; comentários e documentos em português.
- **Vermelho-sangue só no jogador**; **laranja só em fogo e luz**.
- O personagem **sempre encara o cursor do mouse** (seção 6), também ao
  correr e esquivar.
- O jogador **não gira nem afasta a câmera**. A roda do mouse aproxima só no
  laboratório.
- No jogo, o personagem começa com **uma mão só e sem pulo** (seção 10). Os
  dois são construídos aqui e ligados por `PlayerAbilities`.
- Os textos nunca dizem se o personagem é homem ou mulher. Nada de lore ou
  nomes novos.
- **Visual polido** (pedido da pessoa ao aprovar o plano): a régua é
  `examples/ExampleMAster.mp4`. Toda peça nova é fotografada no Chrome e
  comparada com quadros do vídeo. Mesmo estilo; personagem e mapa nossos.
- Sem modelos de terceiros nesta fase: os modelos são nossos, gerados por
  `game/dev/build_models.gd`.
- Um commit por tarefa; nunca commitar `build/`, `game/.godot/` nem
  `tools/godot-path.local`.

## Review Focus

- **Trocar de aba ou dar Alt+Tab segurando W ou Shift**: ao voltar, o
  personagem está parado e não esquiva sozinho (Tasks 1 e 6).
- **Toque de Shift mais curto que um quadro, ou jogo engasgado**: a esquiva
  sai mesmo assim (Task 1).
- **Segurar Shift até zerar a stamina**: ele passa a andar e só volta a
  correr com 20 de stamina, sem alternar entre correr e andar (Task 3).
- **Cursor em cima do personagem**: ele mantém a direção, sem girar feito
  pião (Task 5).
- **Cair para fora do mundo**: volta ao último chão firme, parado (Task 6).

## Números iniciais

São chutes para começar, todos em `PlayerTuning`. A pessoa julga no fim.

| O quê | Valor |
|---|---|
| Andar / correr | 4,0 / 6,5 m/s |
| Acelerar / frear / acelerar no ar | 40 / 50 / 12 m/s² |
| Esquiva | 4,0 m em 0,45 s |
| Invencível na esquiva | de 0,05 s a 0,30 s |
| Pulo | 1,2 m de altura, gravidade 22 m/s² |
| Tolerâncias | 0,10 s para pular depois da beirada; 0,12 s de ação adiantada |
| Toque ou segurar | abaixo de 0,20 s é esquiva; a partir daí é correr |
| Stamina | 100; esquiva 25, pulo 15, correr 12 por segundo |
| Recuperação | 30 por segundo, 0,8 s depois do último gasto |

## Estrutura de arquivos

```
game/player/
  tap_or_hold.gd        toque ou segurar (Shift)
  stamina.gd            gasto e recuperação
  player_tuning.gd/.tres     os números acima
  player_abilities.gd   o que já foi recuperado: segunda mão, pulo
  player_input.gd       o pedido do jogador num quadro
  player_motor.gd       regras do movimento, sem cena
  aim.gd                cursor do mouse -> direção
  player.gd/.tscn       junta tudo no CharacterBody3D
  water_steps.gd        passos na água -> anéis
  ground_shadow.gd      marca no chão
  rig/player_rig.gd/.tscn    boneco: juntas e encaixes
  rig/rig_animator.gd   passada, esquiva, pulo
  rig/parts/*.tscn      partes trocáveis
game/camera/game_camera.gd   sai de lab/lab_camera.gd
game/world/solid_collision.gd  colisão a partir das peças 3D
game/ascii/player_shadow.gdshaderinc
game/ui/hud.tscn, stamina_bar.gd
```

Somem: `game/lab/lab_walker.gd`, `game/lab/lab_camera.gd` e seus testes.

---

### Task 1: Ações de entrada e o Shift de duas funções

**Files:**
- Create: `game/player/tap_or_hold.gd`
- Modify: `game/project.godot` (seção `[input]`)
- Test: `game/tests/unit/test_tap_or_hold.gd`, `game/tests/unit/test_input_map.gd`

**Interfaces:**
- Produces: `class_name TapOrHold extends RefCounted` com
  `const HOLD_S := 0.2`, `var tapped: bool` (verdadeiro só no `update` em que
  soltou), `var holding: bool`,
  `func update(just_pressed: bool, just_released: bool, delta: float) -> void`,
  `func reset() -> void`.
- Produces: as ações da tabela abaixo.

- [x] **Step 1: Escrever os testes**

```gdscript
# test_tap_or_hold.gd
func test_short_press_is_a_tap_on_release():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	assert_false(key.tapped)
	key.update(false, true, 0.1)
	assert_true(key.tapped)
	key.update(false, false, 0.016)
	assert_false(key.tapped)

func test_long_press_holds_and_is_not_a_tap():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	key.update(false, false, 0.2)
	assert_true(key.holding)
	key.update(false, true, 0.016)
	assert_false(key.holding)
	assert_false(key.tapped)

func test_press_and_release_in_the_same_frame_is_a_tap():
	var key := TapOrHold.new()
	key.update(true, true, 0.016)
	assert_true(key.tapped)

func test_reset_forgets_the_press():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	key.reset()
	key.update(false, true, 0.016)
	assert_false(key.tapped)

# test_input_map.gd
const KEYS := {
	"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"dodge": KEY_SHIFT, "jump": KEY_SPACE, "use_slot_1": KEY_C, "use_slot_2": KEY_V,
	"lock_target": KEY_Q, "switch_target": KEY_TAB, "interact": KEY_E, "menu": KEY_ESCAPE,
	"lab_second_hand": KEY_H, "lab_jump": KEY_J,
}
func test_each_key_triggers_only_its_action():
	for action in KEYS:
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		event.pressed = true
		assert_true(InputMap.event_is_action(event, action), action)
		for other in KEYS:
			if other != action:
				assert_false(InputMap.event_is_action(event, other), other)

func test_walking_works_with_shift_held():
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.shift_pressed = true
	event.pressed = true
	assert_true(InputMap.event_is_action(event, "move_forward"))

func test_mouse_buttons_attack():
	for pair in [["attack_left", MOUSE_BUTTON_LEFT], ["attack_right", MOUSE_BUTTON_RIGHT]]:
		var event := InputEventMouseButton.new()
		event.button_index = pair[1]
		event.pressed = true
		assert_true(InputMap.event_is_action(event, pair[0]))
```

- [x] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, porque `TapOrHold`
  e as ações não existem.
- [x] **Step 3: Implementar `TapOrHold`** e acrescentar as ações ao
  `project.godot`, com `physical_keycode` (a posição da tecla, para valer em
  qualquer teclado). Ataques, utilizáveis, alvo, interagir e menu ficam
  registrados e sem efeito até as próximas fases.
- [x] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [x] **Step 5: Commit** `feat: ações de entrada e toque ou segurar no Shift`

---

### Task 2: Stamina

**Files:**
- Create: `game/player/stamina.gd`
- Test: `game/tests/unit/test_stamina.gd`

**Interfaces:**
- Produces: `class_name Stamina extends RefCounted`;
  `signal changed(current: float, maximum: float)`;
  `func _init(maximum: float, regen_per_s: float, regen_delay_s: float)`;
  `var current: float`, `var maximum: float`;
  `func try_spend(cost: float) -> bool`; `func drain(amount: float) -> void`;
  `func tick(delta: float) -> void`; `func ratio() -> float`.

Regra dos souls: com qualquer stamina acima de zero a ação sai, e o que
faltar é perdoado (para em zero). Com zero, não sai.

- [x] **Step 1: Escrever os testes**

```gdscript
var stamina: Stamina
func before_each():
	stamina = Stamina.new(100.0, 30.0, 0.8)

func test_action_goes_through_with_any_stamina_left():
	stamina.drain(90.0)
	assert_true(stamina.try_spend(25.0))
	assert_eq(stamina.current, 0.0)
	assert_false(stamina.try_spend(25.0))

func test_recovers_only_after_the_delay():
	stamina.try_spend(50.0)
	stamina.tick(0.7)
	assert_eq(stamina.current, 50.0)
	stamina.tick(0.1)
	stamina.tick(1.0)
	assert_almost_eq(stamina.current, 80.0, 0.01)

func test_spending_restarts_the_delay():
	stamina.try_spend(50.0)
	stamina.tick(0.7)
	stamina.drain(1.0)
	stamina.tick(0.7)
	assert_eq(stamina.current, 49.0)

func test_never_passes_the_maximum():
	stamina.try_spend(5.0)
	stamina.tick(0.8)
	stamina.tick(10.0)
	assert_eq(stamina.current, 100.0)

func test_changed_fires_only_on_change():
	watch_signals(stamina)
	stamina.tick(1.0)
	assert_signal_emit_count(stamina, "changed", 0)
	stamina.try_spend(10.0)
	assert_signal_emit_count(stamina, "changed", 1)
```

- [x] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, `Stamina` não existe.
- [x] **Step 3: Implementar.** O `tick` que completa a espera não recupera
  nada; a recuperação começa no seguinte.
- [x] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [x] **Step 5: Commit** `feat: stamina com espera para recuperar`

---

### Task 3: Motor de movimento

**Files:**
- Create: `game/player/player_tuning.gd`, `player_tuning.tres`,
  `player_abilities.gd`, `player_input.gd`, `player_motor.gd`
- Test: `game/tests/unit/test_player_motor.gd`

**Interfaces:**
- Consumes: `Stamina` (Task 2).
- Produces: `class_name PlayerTuning extends Resource`, com os valores da
  tabela "Números iniciais": `walk_mps`, `run_mps`, `accel`, `brake`,
  `air_accel`, `dodge_m`, `dodge_s`, `dodge_safe_from_s`, `dodge_safe_to_s`,
  `jump_m`, `gravity`, `coyote_s`, `buffer_s`, `stamina_max`, `dodge_cost`,
  `jump_cost`, `run_cost_per_s`, `regen_per_s`, `regen_delay_s` e
  `run_again_at := 20.0`.
- Produces: `class_name PlayerAbilities extends Resource`, com
  `signal changed_ability(ability: StringName)`, `@export var second_hand := false`
  e `@export var jump := false`; os setters emitem o sinal só se o valor mudou.
- Produces: `class_name PlayerInput extends RefCounted`, com
  `move: Vector3` (no mundo, comprimento até 1), `facing: Vector3`,
  `run: bool`, `dodge: bool`, `jump: bool`.
- Produces: `class_name PlayerMotor extends RefCounted`, com
  `enum State { GROUND, AIR, DODGE }`, `signal dodged`, `signal jumped`,
  `signal landed`, `var state`, `var velocity: Vector3`, `var running: bool`,
  `var dodge_direction: Vector3`, `var dodge_progress: float` (0 a 1; 0 fora
  da esquiva),
  `func _init(tuning: PlayerTuning, abilities: PlayerAbilities, stamina: Stamina)`,
  `func step(input: PlayerInput, on_floor: bool, delta: float) -> Vector3`,
  `func is_invulnerable() -> bool`, `func stop() -> void`.

Decisões: a esquiva vai na direção das teclas ou, sem tecla, para onde ele
olha. Não há esquiva no ar, nem pulo durante a esquiva; um pedido feito até
`buffer_s` antes do fim é guardado. A velocidade da esquiva cai em linha reta
de `v0` a `0.3 * v0`, com `v0 = dodge_m / (0.65 * dodge_s)`. O `step` chama
`stamina.tick`. Parado, segurar Shift não gasta stamina.

- [x] **Step 1: Escrever os testes**

```gdscript
const DT := 1.0 / 60.0
var tuning: PlayerTuning
var abilities: PlayerAbilities
var stamina: Stamina
var motor: PlayerMotor
var input: PlayerInput

func before_each():
	tuning = PlayerTuning.new()
	abilities = PlayerAbilities.new()
	abilities.jump = true
	stamina = Stamina.new(100.0, 30.0, 0.8)
	motor = PlayerMotor.new(tuning, abilities, stamina)
	input = PlayerInput.new()
	input.facing = Vector3.BACK

## Anda `seconds` no chão e devolve o deslocamento.
func _run(seconds: float, on_floor := true) -> Vector3:
	var moved := Vector3.ZERO
	for i in roundi(seconds / DT):
		moved += motor.step(input, on_floor, DT) * DT
		input.dodge = false
		input.jump = false
	return moved

func test_walks_and_runs_at_the_tuned_speed():
	input.move = Vector3.RIGHT
	_run(0.5)
	assert_almost_eq(motor.velocity.x, 4.0, 0.01)
	input.run = true
	_run(0.5)
	assert_almost_eq(motor.velocity.x, 6.5, 0.01)

func test_stops_quickly_without_input():
	input.move = Vector3.RIGHT
	_run(0.5)
	input.move = Vector3.ZERO
	_run(0.15)
	assert_eq(motor.velocity.x, 0.0)

func test_running_out_of_stamina_walks_until_20():
	input.move = Vector3.RIGHT
	input.run = true
	stamina.drain(99.0)
	_run(0.5)
	assert_false(motor.running)
	var switches := 0
	var before := motor.running
	while stamina.current < 19.0:
		_run(DT)
		switches += int(motor.running != before)
		before = motor.running
	assert_eq(switches, 0)
	_run(0.2)
	assert_true(motor.running)

func test_standing_still_with_shift_spends_nothing():
	input.run = true
	_run(1.0)
	assert_eq(stamina.current, 100.0)

func test_dodge_distance_cost_and_direction():
	input.move = Vector3.LEFT
	input.dodge = true
	var moved := _run(tuning.dodge_s)
	assert_almost_eq(moved.x, -4.0, 0.2)
	assert_eq(stamina.current, 75.0)

func test_dodge_without_keys_goes_where_it_looks():
	input.dodge = true
	assert_almost_eq(_run(tuning.dodge_s).z, 4.0, 0.2)

func test_invulnerable_only_in_the_window():
	input.dodge = true
	_run(0.033)
	assert_false(motor.is_invulnerable())
	_run(0.1)
	assert_true(motor.is_invulnerable())
	_run(0.25)
	assert_false(motor.is_invulnerable())

func test_no_dodge_in_the_air_or_without_stamina():
	_run(0.2, false)
	input.dodge = true
	_run(DT, false)
	assert_eq(motor.state, PlayerMotor.State.AIR)
	stamina.drain(100.0)
	_run(DT)
	input.dodge = true
	_run(DT)
	assert_eq(motor.state, PlayerMotor.State.GROUND)

func test_jump_reaches_the_tuned_height():
	input.jump = true
	var height := motor.step(input, true, DT).y * DT
	input.jump = false
	var peak := height
	while motor.velocity.y > 0.0:
		height += motor.step(input, false, DT).y * DT
		peak = maxf(peak, height)
	assert_almost_eq(peak, 1.2, 0.1)
	assert_eq(stamina.current, 85.0)

func test_jump_needs_the_ability():
	abilities.jump = false
	input.jump = true
	_run(DT)
	assert_eq(motor.state, PlayerMotor.State.GROUND)
	assert_eq(stamina.current, 100.0)

func test_jump_just_after_the_edge_and_just_before_landing():
	_run(0.1)
	_run(0.08, false)
	input.jump = true
	watch_signals(motor)
	_run(DT, false)
	assert_signal_emit_count(motor, "jumped", 1)
	_run(0.6, false)
	input.jump = true
	_run(0.05, false)
	_run(DT)
	assert_signal_emit_count(motor, "jumped", 2)

func test_stop_clears_everything():
	input.dodge = true
	_run(0.1)
	motor.stop()
	assert_eq(motor.velocity, Vector3.ZERO)
	assert_eq(motor.state, PlayerMotor.State.GROUND)
	assert_eq(motor.dodge_progress, 0.0)
```

- [x] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, as classes não existem.
- [x] **Step 3: Implementar.**
- [x] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [x] **Step 5: Commit** `feat: regras de andar, correr, esquivar e pular`

---

### Task 4: Colisões do laboratório

**Files:**
- Create: `game/world/solid_collision.gd`
- Modify: `game/lab/lab_content.tscn`, `game/lab/lab.gd`,
  `game/project.godot` (`[layer_names]`, `[global_group]`)
- Test: `game/tests/unit/test_solid_collision.gd`

**Interfaces:**
- Produces: `class_name SolidCollision extends RefCounted`, com
  `const GROUP := "solid"` e `static func build(root: Node3D) -> int`
  (quantas peças ganharam corpo).
- Produces: camadas de física 1 `world`, 2 `player`, 3 `enemies`, 4 `water`.

Cada `MeshInstance3D` no grupo `solid`, ou filha de um nó do grupo, ganha uma
forma convexa. A física não aceita escala desigual: os pontos da malha são
transformados para o espaço de `root`, e os corpos ficam em `root`, num nó
`SolidBodies`, sem escala. `root` não pode ter escala.

- [x] **Step 1: Escrever os testes**

```gdscript
func _stretched_box(in_group: bool) -> Node3D:
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.scale = Vector3(4, 1, 1)
	mesh.position = Vector3(10, 0, 0)
	if in_group:
		mesh.add_to_group("solid")
	root.add_child(mesh)
	add_child_autofree(root)
	return root

func test_body_has_the_stretched_size_and_no_scale():
	var root := _stretched_box(true)
	assert_eq(SolidCollision.build(root), 1)
	var shape: CollisionShape3D = root.find_children("*", "CollisionShape3D", true, false)[0]
	assert_almost_eq(shape.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)
	await wait_physics_frames(2)
	var space := root.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 0, 0), Vector3(20, 0, 0))
	assert_almost_eq(space.intersect_ray(ray).position.x, 8.0, 0.1)

func test_ignores_what_is_not_solid():
	assert_eq(SolidCollision.build(_stretched_box(false)), 0)

func test_building_twice_does_not_duplicate():
	var root := _stretched_box(true)
	SolidCollision.build(root)
	SolidCollision.build(root)
	assert_eq(root.find_children("*", "CollisionShape3D", true, false).size(), 1)
```

- [x] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, `SolidCollision` não existe.
- [x] **Step 3: Implementar** e, no laboratório: pôr no grupo `solid` os nós
  `Rocks`, `Ruins` e os dois `Trunk`; não pôr raízes, galhos, folhas nem
  lenha, que são baixos ou altos demais. Acrescentar a `lab_content.tscn` um
  chão (`StaticBody3D`, caixa de 40 x 1 x 40 m com o topo em y = 0), quatro
  paredes invisíveis a 19 m do centro com 6 m de altura, e um cilindro de
  0,6 m de raio e 1 m de altura na fogueira. `lab.gd` chama
  `SolidCollision.build(content)` no `_ready`.
- [x] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [x] **Step 5: Commit** `feat: colisões de pedras, troncos e ruínas`

---

### Task 5: Câmera do jogo e mira pelo cursor

**Files:**
- Create: `game/camera/game_camera.gd`, `game/player/aim.gd`
- Delete: `game/lab/lab_camera.gd`, `game/tests/unit/test_lab_camera.gd`
- Modify: `game/lab/lab.gd`, `game/lab/lab.tscn`, `game/project.godot`
- Test: `game/tests/unit/test_game_camera.gd`, `game/tests/unit/test_aim.gd`

**Interfaces:**
- Produces: `class_name GameCamera extends Camera3D`: as constantes, o `zoom`
  e o sinal `zoom_changed` de `LabCamera`, e mais
  `const FOLLOW_PER_S := 10.0`, `func snap_to_target() -> void` e
  `static func follow(from: Vector3, to: Vector3, delta: float) -> Vector3`.
  O alvo é `@export var target: Node3D`. Se o alvo tiver
  `func camera_point() -> Vector3`, ela segue esse ponto; senão, segue a
  posição interpolada do alvo.
- Produces: `class_name Aim extends RefCounted`, com
  `const DEAD_ZONE_M := 0.35`,
  `static func world_move(keys: Vector2, camera_yaw: float) -> Vector3` e
  `static func facing(ray_from: Vector3, ray_dir: Vector3, center: Vector3, previous: Vector3) -> Vector3`.

A roda do mouse sai da câmera e passa para `lab.gd`. `follow` usa
`1 - exp(-FOLLOW_PER_S * delta)`, para dar o mesmo resultado em 30 e 144 FPS.

- [ ] **Step 1: Escrever os testes**

```gdscript
# test_game_camera.gd: os dois testes de zoom de test_lab_camera.gd, com GameCamera, e:
func test_follow_is_the_same_at_any_frame_rate():
	var slow := GameCamera.follow(Vector3.ZERO, Vector3.RIGHT, 0.1)
	var fast := Vector3.ZERO
	for i in 10:
		fast = GameCamera.follow(fast, Vector3.RIGHT, 0.01)
	assert_almost_eq(slow.x, fast.x, 0.001)

# test_aim.gd
func test_w_goes_up_the_screen():
	var move := Aim.world_move(Vector2(0, -1), deg_to_rad(45.0))
	assert_almost_eq(move, Vector3(-0.7071, 0, -0.7071), Vector3.ONE * 0.001)

func test_faces_the_cursor_on_the_player_height():
	var facing := Aim.facing(Vector3(5, 11, 0), Vector3.DOWN, Vector3(0, 1, 0), Vector3.BACK)
	assert_almost_eq(facing, Vector3.RIGHT, Vector3.ONE * 0.001)

func test_cursor_over_the_player_keeps_the_direction():
	assert_eq(Aim.facing(Vector3(0.2, 10, 0), Vector3.DOWN, Vector3.ZERO, Vector3.BACK), Vector3.BACK)

func test_ray_that_never_reaches_the_ground_keeps_the_direction():
	assert_eq(Aim.facing(Vector3(0, 10, 0), Vector3.RIGHT, Vector3.ZERO, Vector3.BACK), Vector3.BACK)
	assert_eq(Aim.facing(Vector3(0, 10, 0), Vector3.UP, Vector3.ZERO, Vector3.BACK), Vector3.BACK)
```

- [ ] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, as classes não existem.
- [ ] **Step 3: Implementar.** Ligar `physics/common/physics_interpolation`
  no `project.godot`, para o movimento ficar liso em monitores acima de
  60 Hz, e desligar a interpolação na própria câmera
  (`physics_interpolation_mode = OFF`), que anda no `_process`.
- [ ] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [ ] **Step 5: Commit** `feat: câmera do jogo e mira pelo cursor`

---

### Task 6: O personagem na cena

**Files:**
- Create: `game/player/player.gd`, `player.tscn`, `water_steps.gd`,
  `game/player/rig/player_rig.gd`, `player_rig.tscn`,
  `game/player/rig/parts/` (tabela abaixo)
- Delete: `game/lab/lab_walker.gd`, `game/tests/unit/test_lab_walker.gd`
- Modify: `game/lab/lab_content.tscn`, `lab.tscn`, `lab.gd`,
  `game/ascii/object/ascii_object_technique.gd`
- Test: `game/tests/unit/test_player.gd`, `test_player_rig.gd`,
  `test_water_steps.gd`

**Interfaces:**
- Consumes: `TapOrHold`, `PlayerMotor` e companhia, `Aim`, `GameCamera`.
- Produces: `class_name Player extends CharacterBody3D`, com
  `signal stepped_in_water(position: Vector3)`, `@export var tuning`,
  `@export var abilities`, `@export var rig: PlayerRig`,
  `@export var lantern: OmniLight3D`, `var motor: PlayerMotor`,
  `var stamina: Stamina`, `var facing: Vector3`,
  `func camera_point() -> Vector3` e `func respawn() -> void`.
- Produces: `class_name PlayerRig extends Node3D`, com
  `const SLOTS: Array[StringName]`, `signal part_changed(part: Node3D)`,
  `func set_part(slot: StringName, scene: PackedScene) -> void`
  (`null` esvazia) e `func get_part(slot: StringName) -> Node3D`.
- Produces: `class_name WaterSteps extends Node`, com
  `signal stepped(position: Vector3)`, `const STEP_M := 0.5`,
  `var in_water: bool`, `func advance(position: Vector3, on_floor: bool) -> void`.
- Produces: `AsciiObjectTechnique.convert(part: Node3D) -> void`: veste uma
  peça que entrou depois, no tamanho de célula atual; não faz nada com o
  ASCII desligado.

**Juntas do boneco.** A frente do modelo é +Z; a esquerda dele é +X.

| Junta | Pai | Posição |
|---|---|---|
| `Hips` | raiz | (0; 0,85; 0) |
| `LegLeft` / `LegRight` | `Hips` | (±0,14; 0; 0) |
| `Torso` | raiz | (0; 0,85; 0) |
| `Head` | `Torso` | (0; 0,95; 0) |
| `ArmLeft` / `ArmRight` | `Torso` | (±0,36; 0,62; 0) |
| `HandLeft` / `HandRight` | o braço do lado | (0; -0,62; 0,05) |

**Encaixes e partes iniciais.** A raiz de cada parte está no grupo
`ascii_character`.

| Encaixe | Parte | Aparência |
|---|---|---|
| `head` | `head_hood` | capuz escuro, sem rosto |
| `chest` | `chest_base` | tronco e ombros, com a faixa e o cinto vermelhos |
| `arm_right` | `arm_right` | braço comum |
| `arm_left` | `arm_left_stump` | manga curta e vazia |
| `leg_left` | `leg_left` | perna comum |
| `leg_right` | `leg_right_prosthetic` | madeira e anéis de ferro, joelho sem dobra |
| `hand_right` | `blade_test` | lâmina provisória, a do boneco antigo |
| `hand_left` | vazio | |

Com `abilities.second_hand` ligado, `arm_left` passa a `arm_left_demon`:
mais longo, quase preto, com garras claras. Desligado, volta ao
`arm_left_stump`. As malhas das partes saem de `game/dev/build_models.gd`, que funde volumes
arredondados numa superfície só (`game/dev/sdf_mesher.gd`): capuz com ponta,
manto rasgado nas costas, ombreiras, botas. Os materiais `hero_*` e `steel`
saem de `lab_content.tscn` junto com o `Path`.

- [ ] **Step 1: Escrever os testes**

```gdscript
# test_player_rig.gd
func test_every_slot_accepts_and_releases_a_part():
	var rig: PlayerRig = add_child_autofree(preload("res://player/rig/player_rig.tscn").instantiate())
	watch_signals(rig)
	for slot in PlayerRig.SLOTS:
		rig.set_part(slot, preload("res://player/rig/parts/blade_test.tscn"))
		assert_not_null(rig.get_part(slot), slot)
		rig.set_part(slot, null)
		assert_null(rig.get_part(slot), slot)
	assert_signal_emit_count(rig, "part_changed", PlayerRig.SLOTS.size())

# test_water_steps.gd
func test_rings_on_entry_every_half_meter_and_on_landing():
	var steps: WaterSteps = autofree(WaterSteps.new())
	watch_signals(steps)
	steps.advance(Vector3.ZERO, true)
	assert_signal_emit_count(steps, "stepped", 0)
	steps.in_water = true
	steps.advance(Vector3.ZERO, true)
	assert_signal_emit_count(steps, "stepped", 1)
	for i in 11:
		steps.advance(Vector3(0.1 * (i + 1), 0, 0), true)
	assert_signal_emit_count(steps, "stepped", 3)
	steps.advance(Vector3(3, 1, 0), false)
	assert_signal_emit_count(steps, "stepped", 3)
	steps.advance(Vector3(3, 0, 0), true)
	assert_signal_emit_count(steps, "stepped", 4)

# test_player.gd: chão e parede de StaticBody3D, parede a 2 m em +X
func test_stands_on_the_floor():
	await wait_physics_frames(30)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)

func test_wall_stops_the_player():
	Input.action_press("move_right")
	Input.action_press("move_forward")
	await wait_physics_frames(90)
	assert_lt(player.global_position.x, 2.0)

func test_falling_returns_to_the_last_safe_ground():
	await wait_physics_frames(30)
	player.global_position = Vector3(500, -30, 0)
	await wait_physics_frames(3)
	assert_lt(player.global_position.length(), 1.0)
	assert_eq(player.motor.velocity.x, 0.0)

func test_losing_focus_forgets_keys_and_shift():
	Input.action_press("dodge")
	await wait_physics_frames(2)
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(3)
	assert_eq(player.motor.state, PlayerMotor.State.GROUND)
	assert_false(Input.is_action_pressed("dodge"))

func test_second_hand_swaps_the_arm():
	var before := player.rig.get_part(&"arm_left").scene_file_path
	player.abilities.second_hand = true
	assert_ne(player.rig.get_part(&"arm_left").scene_file_path, before)
```

  O `after_each` de `test_player.gd` solta todas as ações usadas. O teste da
  parede usa uma câmera com yaw 0 e move só em `move_right`, se a direção
  diagonal impedir o contato.
- [ ] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, as cenas não existem.
- [ ] **Step 3: Implementar.** Cápsula de 0,32 m de raio e 1,8 m de altura,
  origem nos pés, camada 2, máscara 1. `Player` faz tudo no
  `_physics_process`: entrada, `motor.step`, `move_and_slide`, devolve a
  velocidade real ao motor (para parar na parede) e gira o boneco até
  `atan2(facing.x, facing.z)`. O `_process` só escreve o uniforme
  `player_position` com a posição interpolada. O último chão firme é gravado
  a cada 0,5 s no chão; abaixo de y = -10, `respawn()` leva até lá, chama
  `motor.stop()` e `reset_physics_interpolation()`. `camera_point()` usa a
  altura do último chão, não a do pulo: assim o pulo se vê na tela. Na
  perda de foco: soltar as ações do jogo, `TapOrHold.reset()` e nenhuma
  esquiva guardada. Cada `Player` usa uma cópia de `abilities`.
- [ ] **Step 4: Ligar no laboratório.** `Player` em (0; 0; 3) em
  `lab_content.tscn`, no grupo `ascii_character`, com a `Lantern` dentro
  dele; `Rain.target` e a câmera apontam para ele; `part_changed` chama
  `ascii.convert`. Teclas **H** (segunda mão) e **J** (pulo) alternam as
  habilidades. O laboratório abre com o pulo **ligado** e a segunda mão
  desligada; os padrões de `PlayerAbilities` continuam desligados. Legenda:
  `[H] segunda mão: não   [J] pulo: sim`.
- [ ] **Step 5: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [ ] **Step 6: Exportar e conferir no Chrome**: andar em 8 direções, bater
  numa pedra, entrar no lago, trocar o braço com H (as letras aparecem no
  braço novo), console sem erros.
- [ ] **Step 7: Commit** `feat: personagem jogável com partes trocáveis`

---

### Task 7: Animação do boneco

**Files:**
- Create: `game/player/rig/rig_animator.gd`
- Modify: `game/player/player.gd`, `game/player/rig/player_rig.tscn`
- Test: `game/tests/unit/test_rig_animator.gd`

**Interfaces:**
- Consumes: `PlayerMotor` (`state`, `velocity`, `dodge_progress`,
  `dodge_direction`) e as juntas do `PlayerRig`.
- Produces: `class_name RigAnimator extends Node`, com
  `const STRIDE_M := 1.7` (metros por passada completa),
  `const MAX_LEG_TWIST := deg_to_rad(100.0)`, `var phase: float` (0 a 1),
  `func advance(motor: PlayerMotor, facing: Vector3, delta: float) -> void`,
  `static func legs_yaw(facing: Vector3, move: Vector3) -> float` e
  `static func is_backward(facing: Vector3, move: Vector3) -> bool`.

O tronco encara o cursor; o quadril gira para onde ele anda. Acima de 100
graus de diferença, o quadril aponta para o lado oposto e a passada roda ao
contrário (andar de costas). A fase avança com a distância, não com o tempo,
para o pé não escorregar.

| Estado | Pose |
|---|---|
| Parado | respiração leve no tronco, 0,25 ciclo por segundo |
| Andar | pernas ±28°, braço no sentido oposto ±18° |
| Correr | pernas ±42°, tronco 14° para a frente do movimento |
| Esquiva | cambalhota de 360° em torno do eixo deitado perpendicular a `dodge_direction`, com o centro em 0,6 m |
| Ar | pernas abertas 20°, braços erguidos 35° |

O joelho da prótese não dobra. A cambalhota é no nó do boneco, sem mudar o
`facing`.

- [ ] **Step 1: Escrever os testes**

```gdscript
func test_legs_follow_the_movement():
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.BACK), 0.0, 0.001)
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.RIGHT), PI / 2, 0.001)
	assert_false(RigAnimator.is_backward(Vector3.BACK, Vector3.RIGHT))

func test_walking_away_from_the_cursor_steps_backward():
	assert_true(RigAnimator.is_backward(Vector3.BACK, Vector3.FORWARD))
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.FORWARD), 0.0, 0.001)

func test_no_movement_keeps_the_legs_straight():
	assert_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.ZERO), 0.0)
```

  E, com o `PlayerRig` na cena e um motor de verdade:
  `test_phase_advances_with_distance` (1,7 m andados somam 1,0 de fase,
  ±0,02), `test_phase_is_still_when_blocked_by_a_wall` (velocidade zero, fase
  igual) e `test_roll_ends_upright` (no fim da esquiva o boneco volta à
  rotação e à altura de antes, ±0,001).
- [ ] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, `RigAnimator` não existe.
- [ ] **Step 3: Implementar.** `Player` chama `advance` no fim do
  `_physics_process`. Mudanças de pose passam por suavização de 12 por
  segundo, menos a cambalhota.
- [ ] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [ ] **Step 5: Commit** `feat: animação de andar, correr, esquivar e pular`

---

### Task 8: Marca no chão

**Files:**
- Create: `game/player/ground_shadow.gd`, `game/ascii/player_shadow.gdshaderinc`
- Modify: `game/project.godot` (`[shader_globals]`), `game/player/player.tscn`,
  `game/ascii/object/ascii_object.gdshader`,
  `game/world/grass/grass.gdshader`, `game/world/water/water.gdshader`,
  `docs/estilo/guia-de-estilo.md`
- Test: `game/tests/unit/test_ground_shadow.gd`

**Interfaces:**
- Produces: uniformes globais `player_shadow: vec4` (x, altura do chão, z,
  raio; raio 0 = sem marca) e `player_shadow_ring: float` (0 a 1).
- Produces: `class_name GroundShadow extends RayCast3D`, com
  `static func radius_for(height: float) -> float` e
  `static func ring_for(height: float) -> float`.
- Produces: `vec3 apply_player_shadow(vec3 light, vec3 pos)` no include.

A técnica (b) não tem sombras projetadas. A marca escurece a **luz** que
chega ao chão, e as letras ali ficam ralas sozinhas. Na cena escura isso pode
não bastar, então no ar aparece também um anel fino e claro em volta.

- [ ] **Step 1: Escrever os testes**

```gdscript
func test_shadow_shrinks_with_height():
	assert_almost_eq(GroundShadow.radius_for(0.0), 0.5, 0.001)
	assert_almost_eq(GroundShadow.radius_for(2.0), 0.3, 0.001)
	assert_almost_eq(GroundShadow.radius_for(9.0), 0.3, 0.001)

func test_ring_only_in_the_air():
	assert_eq(GroundShadow.ring_for(0.0), 0.0)
	assert_eq(GroundShadow.ring_for(0.05), 0.0)
	assert_eq(GroundShadow.ring_for(0.4), 1.0)
```

- [ ] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, `GroundShadow` não existe.
- [ ] **Step 3: Implementar.** Raio de 20 m para baixo, máscara 1; sem chão
  embaixo, raio 0. O include:

```glsl
global uniform vec4 player_shadow;
global uniform float player_shadow_ring;

vec3 apply_player_shadow(vec3 light, vec3 pos) {
	// Só o chão: nada acima de 15 cm dele recebe a marca.
	if (player_shadow.w <= 0.0 || abs(pos.y - player_shadow.y) > 0.15) {
		return light;
	}
	float dist = length(pos.xz - player_shadow.xz);
	float inside = 1.0 - smoothstep(player_shadow.w * 0.7, player_shadow.w, dist);
	float ring = 1.0 - smoothstep(0.03, 0.09, abs(dist - player_shadow.w - 0.08));
	return light * (1.0 - 0.8 * inside) + vec3(0.45, 0.52, 0.6) * ring * player_shadow_ring;
}
```

  Aplicar sobre o resultado de `ascii_light_at`: em `pos` nos objetos e na
  água, em `root` na grama. Não aplicar no reflexo. Na grama, a abertura em
  volta do jogador some com a altura dele:
  `push *= 1.0 - smoothstep(0.1, 0.8, player_position.y - root.y)`.
- [ ] **Step 4: Rodar** `tools/test.sh`, exportar e fotografar no Chrome um
  pulo parado sobre grama, sobre o chão da fogueira, na água e na masmorra.
  Esperado: testes passam; a marca aparece nos quatro lugares e o console não
  tem erro de shader.
- [ ] **Step 5:** Acrescentar os uniformes, as camadas de física e o grupo
  `solid` ao guia de estilo.
- [ ] **Step 6: Commit** `feat: marca no chão para ler o pulo`

---

### Task 9: Barra de stamina

**Files:**
- Create: `game/ui/hud.tscn`, `game/ui/stamina_bar.gd`
- Modify: `game/lab/lab.tscn`, `game/lab/lab.gd`, `game/ascii/ascii_style.gd`
- Test: `game/tests/unit/test_stamina_bar.gd`

**Interfaces:**
- Consumes: `Player.stamina` (`changed`, `ratio()`).
- Produces: `class_name StaminaBar extends Label`, com `const WIDTH := 20`,
  `func watch(stamina: Stamina) -> void` e
  `static func format_bar(ratio: float, width: int) -> String`.

Canto superior esquerdo, fonte do jogo, 18 px, uma linha, só a barra. O lugar
de cima fica livre para a vida (Fase 3). Cor nova na paleta:
`stamina := Color("#7f9a6b")`, verde apagado.

- [ ] **Step 1: Escrever os testes**

```gdscript
func test_bar_text():
	assert_eq(StaminaBar.format_bar(1.0, 4), "▓▓▓▓")
	assert_eq(StaminaBar.format_bar(0.5, 4), "▓▓░░")
	assert_eq(StaminaBar.format_bar(0.0, 4), "░░░░")

func test_any_stamina_left_shows_at_least_one_block():
	assert_eq(StaminaBar.format_bar(0.01, 4), "▓░░░")

func test_follows_the_stamina():
	var bar: StaminaBar = add_child_autofree(StaminaBar.new())
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	bar.watch(stamina)
	assert_eq(bar.text, "▓".repeat(20))
	stamina.try_spend(50.0)
	assert_eq(bar.text, "▓".repeat(10) + "░".repeat(10))
```

- [ ] **Step 2: Rodar** `tools/test.sh`. Esperado: falha, `StaminaBar` não existe.
- [ ] **Step 3: Implementar** e ligar no laboratório.
- [ ] **Step 4: Rodar** `tools/test.sh`. Esperado: tudo passa.
- [ ] **Step 5: Commit** `feat: barra de stamina`

---

### Task 10: Letras variadas

**Files:**
- Modify: `game/dev/build_glyph_atlas.gd`, `game/ascii/ascii_common.gdshaderinc`,
  `game/ascii/object/ascii_object.gdshader`, `game/ascii/glyphs/*`
- Test: `game/tests/unit/test_glyph_ramp.gd`

No master, letras de mesmo peso se misturam (`pqdbx`, `@#WM`) e o escuro é
quase vazio. A nossa rampa repete uma letra só por faixa de brilho.

**Interfaces:**
- Produces: rampa com pelo menos 55 glifos e
  `float ascii_varied_index(float brightness, vec2 cell_id)` no include, que
  sorteia entre vizinhos da rampa, com sorteio preso à célula da tela.

- [ ] **Step 1: Teste** `test_has_enough_letters_to_mix`: `glyph_count() >= 55`,
  e todas as letras de `"pqdbxzcsuvnaeowmk08QDBNH"` existem. O uniforme
  `ascii_glyph_count` do projeto é igual a `glyph_count()`.
- [ ] **Step 2: Rodar.** Esperado: falha.
- [ ] **Step 3: Gerar o atlas e aplicar nos objetos.**
- [ ] **Step 4: Rodar e fotografar.** Esperado: testes passam; nenhuma faixa
  com a mesma letra repetida numa pedra lisa.
- [ ] **Step 5: Commit** `feat: letras variadas por faixa de brilho`

---

### Task 11: Modelos do cenário

**Files:**
- Create: `game/dev/build_models.gd` (se a Task 6 ainda não criou),
  `game/world/props/*.tscn`, `game/world/props/meshes/*.res`
- Modify: `game/lab/lab_content.tscn`, `game/ascii/object/ascii_object.gdshader`,
  `game/ascii/object/ascii_materializer.gd`
- Test: `game/tests/unit/test_props.gd`, `test_ascii_materializer.gd`

**Interfaces:**
- Produces: cenas prontas para arrastar: `rock_a/b/c`, `bush_a/b`, `tree_a`,
  `stump`, `wall_straight`, `wall_broken`, `tower`, `gate_arch`, `column`,
  `column_broken`. As sólidas já estão no grupo `solid`.
- Produces: o material ASCII respeita `vertex_color_use_as_albedo`.

Muralha feita de blocos soltos (tamanho, recuo e tom variados, junta escura),
com ameias e partes caídas. Pedras e copas deformadas por ruído. Base e
frestas escurecidas na cor dos vértices.

- [ ] **Step 1: Testes**: cada cena abre, tem malha com normais e cores, e
  fica abaixo de 12 mil triângulos; `test_vertex_color_is_kept` confere o
  parâmetro `use_vertex_color` no material convertido.
- [ ] **Step 2: Rodar.** Esperado: falha.
- [ ] **Step 3: Gerar e montar o laboratório de novo com as peças**, num mapa
  nosso: lago, fogueira e o ponto de partida ficam onde estão.
- [ ] **Step 4: Rodar, fotografar e comparar com o master.**
- [ ] **Step 5: Commit** `feat: muralha, torre, pedras, árvores e arbustos`

---

### Task 12: Grama reta e flores

**Files:**
- Modify: `game/world/grass/grass.gdshader`, `grass_field.gd`, `grass_field.tscn`
- Create: `game/world/grass/flowers.gdshader`
- Test: `game/tests/unit/test_grass_field.gd`

**Interfaces:**
- Produces: `GrassField.flower_positions() -> PackedVector3Array`: fora das
  clareiras, `FLOWERS_PER_M2 := 1.2`, zero com a grama desligada.

Fiapos retos, inclinados cada um para um lado, mais claros na base. Flores em
glifo (`*`, `o` e trios `o*o`) no lugar dos pontos quadrados. A densidade
continua no nível 2, escolhido pela pessoa.

- [ ] **Step 1: Testes** `test_flowers_avoid_clearings` e
  `test_no_flowers_without_grass`.
- [ ] **Step 2: Rodar.** Esperado: falha.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Rodar, fotografar e comparar com o master.**
- [ ] **Step 5: Commit** `feat: grama reta e flores em glifo`

---

### Task 13: Conferir no navegador e entregar

**Files:**
- Modify: `docs/pendencias.md`, `docs/superpowers/plans/2026-12-15-00-roteiro.md`,
  `CLAUDE.md` (tabela de comandos, só se algo mudou)

- [ ] **Step 1: Exportar** com `tools/export_web.sh`. Esperado: termina com
  `Pronto: build/web/index.html`.
- [ ] **Step 2: Conferir no Chrome a 1920x1080**, com fotos: andar, correr,
  esquivar, pular, lago, masmorra, barra vazia. Repetir a mira com escala de
  tela de 150%: o personagem encara o cursor nos quatro cantos da tela.
  Esperado: nenhum erro no console.
- [ ] **Step 3: Medir** o FPS sem o limite de 60, duas vezes, andando em
  círculos: normal, com chuva e masmorra. Antes desta fase: 88 a 93, 79 a 86
  e 93 a 97. Esperado: todos acima de 60. Se a chuva ficar abaixo de 66,
  achar a causa antes de entregar.
- [ ] **Step 4: Atualizar** as pendências com o roteiro de teste abaixo e o
  roteiro de fases com os números. A fase só vira "concluída" com o "ok" da
  pessoa.
- [ ] **Step 5: Commit** `docs: roteiro de teste da Fase 2`

**O que pedir à pessoa** (uma pergunta por vez, na conversa):

1. Andar e correr: rápido demais, lento demais ou bom?
2. A esquiva sai na hora certa e vai longe o bastante?
3. No pulo, dá para saber onde ele vai cair?
4. Andar de costas enquanto olha para o cursor fica bom? E correr assim?
5. A câmera acompanha bem ou enjoa?
6. Quando ele passa atrás de uma árvore e some, atrapalha?

Avisar: no **Windows**, tocar Shift cinco vezes seguidas abre a janela das
"Teclas de Aderência". Quem jogar lá precisa desligar esse atalho; se
incomodar, a esquiva ganha uma segunda tecla.

## Fora desta fase

Ataques, vida, morte, travar no alvo e o uso da invencibilidade (Fase 3);
partes definitivas do boneco (Fase 9); ver no escuro, percepção e magia.
