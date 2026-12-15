# Fase 5 — Ciclo souls: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** matar dá moeda, morrer a derruba, descansar recompõe tudo, e fechar
a aba não perde o progresso.

**Architecture:** todo o progresso mora numa classe pura, `Progress`, que vira
dicionário e volta. `SaveFile` a grava em disco; nada mais toca no arquivo.
Usar item e descansar são estados novos do `Fighter`, para não brigarem com
golpe e esquiva. O que se usa com E (descanso, moeda caída) entra no grupo
`interactable`, e um `Interactor` escolhe o mais próximo.

**Tech Stack:** Godot 4.8, GDScript, `user://` (na web, o banco de dados do
próprio navegador, IndexedDB), GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 4, 6, 7.1 a 7.3, 8, 9 e 10). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p lutando com três inimigos.
- Nomes no código em inglês; comentários e documentos em português.
- **Nome da moeda e do ponto de descanso: [a definir].** No código, `money` e
  `rest_point`. Na tela, a moeda é um símbolo com um número, sem nome.
- Na tela só entram verbos simples ("descansar", "recuperar"), nunca história.
- **Laranja só no fogo** do descanso. Moeda e frasco em osso claro e azul frio.
  Nada de vermelho: a vida recuperada não brilha em vermelho.
- Toda entrada passa pelo `InputMap`: `interact` (E), `use_slot_1` (C) e
  `use_slot_2` (V) já existem.
- Os testes gravam em `user://test_save.json`, **nunca** no progresso da pessoa.
- Modelos nossos, gerados por `game/dev/build_models.gd`; cada peça e cada pose
  fotografadas no Chrome e comparadas com `examples/ExampleMAster.mp4`.
- **Um commit só, no fim da fase**, direto na `master`. Por isso as tarefas não
  têm passo de commit.

## Review Focus

- **Fechar a aba logo depois de morrer**: a moeda já está no chão no arquivo, e
  não de volta no bolso (Tasks 3 e 6).
- **Arquivo estragado, ou navegador que não deixa gravar** (aba anônima): o
  jogo abre do zero e avisa, sem travar (Task 1).
- **Morrer no lago, numa queda ou encostado na parede**: a moeda cai num lugar
  onde dá para chegar (Task 3).
- **Apanhar no meio do gole**: o gole é interrompido e a dose não se perde
  (Task 2).
- **Apertar E com inimigo em cima, no ar, morto ou com a tela escura**: nada
  quebra e nada acontece duas vezes (Tasks 4 e 5).

## Regras e números

| Regra | Valor |
|---|---|
| Moeda por inimigo | arrastado 30, ligeiro 25, pesado 90 |
| Frasco de cura | 3 doses; cada uma devolve 45 de vida |
| Duração do gole | 1,0 s; a cura chega aos 0,6 s |
| Andando enquanto bebe | 35% da velocidade; sem correr, atacar nem esquivar |
| Poção de fôlego (espaço V) | stamina volta 2 vezes mais rápido por 20 s; 2 unidades |
| Alcance do E | 1,8 m |

São valores iniciais, em arquivos `.tres`. A pessoa julga no fim.

- **Frasco (C)**: reabastece ao descansar e ao morrer. **Poção (V)**: acaba
  quando usada e não volta. Está aqui para provar que os dois espaços
  funcionam; as outras poções e a escolha no menu são da Fase 9.
- **Descansar**: vida, stamina e frasco cheios; inimigos comuns de volta;
  progresso gravado; este passa a ser o lugar da volta.
- **Morrer**: toda a moeda cai no último chão firme. Morrer outra vez sem
  recuperar apaga a que estava no chão, mesmo que o bolso esteja vazio.
- **Inimigos comuns não renascem mais sozinhos** depois de 4 s: só quando o
  personagem descansa ou morre.
- **Recarregar a página**: volta no último descanso, com a moeda, a vida, as
  doses e a moeda caída como estavam.
- **Quando grava**: ao descansar, morrer, ganhar ou recuperar moeda, usar item e
  esconder a aba.

## Estrutura de arquivos

```
game/progress/
  progress.gd            moeda, doses, descanso, habilidades: o que se guarda
  save_file.gd           lê e grava o arquivo
game/items/
  item_data.gd           um utilizável em números (Resource)
  belt.gd                os dois espaços, C e V, e as quantidades
  types/heal_flask.tres, stamina_potion.tres
game/world/interact/
  interactor.gd          escolhe com quem o E fala
  rest_point.gd/.tscn
  dropped_money.gd/.tscn
game/world/fx/money_letters.gd/.tscn   letras que voam do morto até o jogador
game/ui/slot_box.gd, money_label.gd, prompt_label.gd
game/dev/models/rest_models.gd
```

---

### Task 1: Progresso e arquivo

**Files:**
- Create: `game/progress/progress.gd`, `game/progress/save_file.gd`
- Test: `game/tests/unit/test_progress.gd`, `test_save_file.gd`

**Interfaces:**
- Produces: `Progress extends RefCounted` com `signal changed`,
  `money: int`, `rest_id: StringName`, `life: float`, `counts: Dictionary`
  (id do item → quantidade), `second_hand: bool`, `jump: bool`,
  `dropped_money: int`, `dropped_at: Vector3`, `dropped_area: StringName`;
  `func earn(amount: int)`, `func drop(area: StringName, at: Vector3)`,
  `func recover() -> int`, `func to_dict() -> Dictionary`,
  `static func from_dict(data: Dictionary) -> Progress`.
- Produces: `SaveFile.new(path: String)` com `func write(progress: Progress) -> bool`,
  `func read() -> Progress` (nunca `null`), `func erase()`,
  `func is_safe() -> bool` (falso se o navegador não guarda).

- [ ] **Step 1: Escrever os testes**: `test_everything_survives_the_round_trip`
  (todos os campos iguais depois de `to_dict`, texto JSON e `from_dict`),
  `test_drop_moves_all_the_money_to_the_ground`,
  `test_a_second_death_replaces_the_dropped_money`,
  `test_dying_with_empty_pockets_still_erases_the_old_drop`,
  `test_recover_gives_it_back_once`; no arquivo,
  `test_no_file_is_a_new_game`, `test_a_broken_file_is_a_new_game_and_is_kept_aside`
  (o estragado vira `.bad`), `test_unknown_version_is_not_overwritten`,
  `test_negative_or_missing_numbers_become_safe_values`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha, classes não existem.
- [ ] **Step 3: Implementar.** JSON com `version = 1`. Grava num arquivo
  temporário e renomeia, para uma queda no meio não estragar o anterior.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 2: Frasco, poção e os espaços C e V

**Files:**
- Create: `game/items/item_data.gd`, `belt.gd`, `types/*.tres`
- Modify: `game/combat/fighter.gd`, `game/combat/health.gd`,
  `game/player/stamina.gd`, `player_input.gd`, `player.gd`
- Test: `game/tests/unit/test_belt.gd`, `test_fighter.gd`, `test_player.gd`

**Interfaces:**
- Consumes: `Progress.counts`.
- Produces: `ItemData extends Resource` com `id`, `glyph: String`,
  `start_count: int`, `refills_at_rest: bool`, `use_s`, `effect_at_s`,
  `heal: float`, `stamina_boost: float`, `boost_s: float`.
- Produces: `Belt` com `func item(slot: int) -> ItemData`,
  `func count(slot: int) -> int`, `func spend(slot: int) -> bool`,
  `func refill()`, `signal changed`.
- Produces: `Fighter.State.USE`, `func use(item: ItemData) -> bool`,
  `signal item_taken(item: ItemData)` no instante do efeito;
  `Health.heal(amount: float)`.

- [ ] **Step 1: Escrever os testes**: `test_the_flask_heals_45_at_06_s`,
  `test_a_hit_before_that_keeps_the_dose`,
  `test_an_empty_flask_does_nothing`, `test_cannot_attack_or_dodge_while_drinking`,
  `test_heal_stops_at_the_maximum`, `test_the_dead_do_not_heal`,
  `test_the_potion_doubles_stamina_recovery_for_20_s`,
  `test_rest_refills_the_flask_but_not_the_potion`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** A dose só sai no instante do efeito.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 3: Moeda que se ganha e se perde

**Files:**
- Create: `game/world/interact/dropped_money.gd/.tscn`,
  `game/world/fx/money_letters.gd/.tscn`
- Modify: `game/enemies/enemy_data.gd` (`money: int`), `types/*.tres`,
  `enemy.gd`, `enemy_group.gd`, `game/player/player.gd`
- Test: `game/tests/unit/test_dropped_money.gd`, `test_enemy_group.gd`, `test_enemy_data.gd`

**Interfaces:**
- Consumes: `Progress.earn/drop/recover`, `Player` (último chão firme).
- Produces: `EnemyGroup.signal killed(enemy: Enemy)`, emitido na hora da morte;
  `Player.safe_position() -> Vector3`; `DroppedMoney.place(amount: int, at: Vector3)`.

O valor entra no bolso no instante da morte; as letras voando são só enfeite,
e perdê-las de vista não perde moeda. A moeda caída é um monte de letras claras
que sobem devagar, com luz fria, visível a 12 m no meio da grama.

- [ ] **Step 1: Escrever os testes**: `test_each_type_pays_its_value`,
  `test_a_kill_pays_once`, `test_money_falls_on_the_last_firm_ground`,
  `test_recovering_gives_everything_and_removes_the_pile`,
  `test_the_group_no_longer_comes_back_alone`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** Tirar de `EnemyGroup` o retorno em 4 s.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 4: Interagir com E

**Files:**
- Create: `game/world/interact/interactor.gd`, `game/ui/prompt_label.gd`
- Modify: `game/player/player.gd`, `player.tscn`, `game/ui/hud.tscn`
- Test: `game/tests/unit/test_interactor.gd`

**Interfaces:**
- Produces: grupo `interactable`; quem está nele tem `func prompt() -> String`,
  `func can_interact() -> bool` e `func interact(player: Player) -> void`.
- Produces: `Interactor.refresh(center: Vector3, options: Array[Node3D])`,
  `target: Node3D`, `signal changed(target: Node3D)`; `const REACH_M := 1.8`.

- [ ] **Step 1: Escrever os testes**: `test_picks_the_nearest_in_reach`,
  `test_nothing_in_reach_shows_nothing`,
  `test_only_works_when_free_and_on_the_ground`,
  `test_a_removed_option_is_forgotten`, `test_one_press_interacts_once`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** Aviso "[E] descansar" embaixo, no centro.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 5: Ponto de descanso

**Files:**
- Create: `game/world/interact/rest_point.gd/.tscn`, `game/dev/models/rest_models.gd`
- Modify: `game/dev/build_models.gd` (grupo `descanso`), `game/combat/fighter.gd`,
  `game/player/rig/rig_animator.gd`, `game/lab/lab_content.tscn`
- Test: `game/tests/unit/test_rest_point.gd`, `test_rig_animator.gd`

**Interfaces:**
- Consumes: `Interactor`, `Belt.refill`, `EnemyGroup.reset`, `Fade.cross`.
- Produces: `RestPoint` com `@export var id: StringName`,
  `signal rested(point: RestPoint)`, `func seat() -> Vector3` (onde o jogador
  fica, sempre em chão livre); `Fighter.State.REST`, `func rest()`, `func rise()`.

**A forma do descanso espera a escolha da pessoa.** A recomendada: duas mãos de
pedra saindo do chão, em concha, segurando a chama. Combina com a premissa das
partes do corpo e não lembra a fogueira de outro jogo. Fica no lugar da
fogueira do laboratório. Nunca usado: brasa fraca. Já usado: chama alta.

O personagem se ajoelha, a tela escurece um instante e, no escuro, os inimigos
voltam. Andar ou apertar E de novo levanta. É nesta pose que a Fase 6 vai abrir
a tela de subir de nível.

- [ ] **Step 1: Escrever os testes**: `test_rest_fills_life_stamina_and_flask`,
  `test_enemies_come_back_at_their_posts`, `test_nothing_hurts_while_resting`,
  `test_moving_stands_up`, `test_pressing_twice_rests_once`,
  `test_the_kneeling_pose_joins_without_a_jump`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Modelar, implementar e revisar** em quatro vistas e em tira de quadros.
- [ ] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected: passa;
  o descanso se destaca de longe e o laranja fica só no fogo.

### Task 6: Juntar tudo no laboratório

**Files:**
- Create: `game/ui/slot_box.gd`, `game/ui/money_label.gd`
- Modify: `game/ui/hud.tscn`, `game/lab/lab.gd`, `lab.tscn`, `game/player/player.gd`,
  `game/player/rig/rig_animator.gd` (gesto de beber), `game/project.godot`
  (`lab_erase_progress`, tecla P)
- Test: `game/tests/unit/test_lab_scene.gd`, `test_money_label.gd`, `test_input_map.gd`

**Interfaces:**
- Consumes: tudo acima.
- Produces: `SlotBox.watch(belt: Belt, slot: int)`, `MoneyLabel.watch(progress: Progress)`;
  `Player.revive(at: Vector3)`; `lab.save_path: String`, trocável nos testes.

HUD conforme a seção 9: espaços C e V embaixo à esquerda, moeda embaixo à
direita, com o número subindo aos poucos. A legenda do laboratório sobe para o
canto de cima, abaixo do FPS. Com uma mão só, a espada vai para a cintura
durante o gole; com as duas, a esquerda bebe.

- [ ] **Step 1: Escrever os testes**: `test_death_returns_to_the_last_rest_point`,
  `test_without_rest_it_returns_to_the_start`,
  `test_the_money_is_on_the_ground_in_the_file_right_after_death`,
  `test_reopening_the_lab_restores_everything`,
  `test_second_hand_saved_on_shows_the_arm_from_the_start` (corrige a falha
  conhecida da Fase 2), `test_hiding_the_tab_saves`,
  `test_the_erase_key_starts_over`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** Se `SaveFile.is_safe()` for falso, uma linha na
  tela: "este navegador não guarda o progresso".
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.
- [ ] **Step 5: Conferir no Chrome**: ganhar moeda, recarregar a página, morrer,
  recarregar, recuperar. Expected: os números batem em cada volta.

### Task 7: Revisão, medição e entrega

**Files:**
- Modify: `docs/estilo/guia-de-estilo.md`, `docs/pendencias.md`,
  `docs/superpowers/plans/2026-12-15-00-roteiro.md`

- [ ] **Step 1: Medir FPS no Chrome** com três inimigos, o descanso e a moeda
  caída na tela, nos três modos. Expected: acima de 60 em todos.
- [ ] **Step 2: Revisar a fase inteira** contra o Review Focus e corrigir, com
  teste antes, o que for importante.
- [ ] **Step 3: Atualizar os documentos**: guia de estilo, lista de teste em
  português simples, números medidos.
- [ ] **Step 4: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: tudo
  passa e `build/web/index.html` existe.
- [ ] **Step 5: Commit único da fase** (`feat: ciclo souls`), push, e pedir à
  pessoa que jogue. A fase só vira "concluída" com o "ok" dela.

## Fora desta fase

Subir de nível e gastar a moeda (Fase 6); várias áreas, HUB e atalhos (Fase 7);
moeda de boss (Fase 8); itens no chão, inventário e escolha dos espaços no menu
(Fase 9); sons (Fase 14); texto da tela de morte [a definir].
