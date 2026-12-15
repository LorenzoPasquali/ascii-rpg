# Fase 6 — Níveis e atributos: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** gastar a moeda no descanso para subir de nível e sentir a diferença
na vida, na stamina e no dano.

**Architecture:** as contas moram em `LevelRules`, sem cena. Os pontos ficam no
`Progress`, que já é gravado. `LevelDraft` guarda a escolha ainda não paga, e a
tela `LevelPanel` só a desenha. O `Player` aplica os atributos na vida, na
stamina e no `Fighter`.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 7.1, 7.4 e 9). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p com três inimigos.
- Nomes no código em inglês; comentários e documentos em português.
- Nome da moeda e do descanso: **[a definir]**. Na tela, só o símbolo `◈`.
- Os textos nunca dizem se o personagem é homem ou mulher.
- Vermelho só na faixa do personagem e nas barras de vida; laranja só no fogo.
- Progresso gravado na Fase 5 **continua valendo**: quem não tem atributos no
  arquivo começa com 10 em cada.
- Os testes gravam em `user://test_save.json`, nunca no progresso da pessoa.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Arquivo antigo, sem atributos, ou com atributo absurdo** (negativo, mil):
  abre com valores válidos (Task 1).
- **Sair da tela sem confirmar**: nenhuma moeda sai, nenhum ponto entra (Task 3).
- **Confirmar duas vezes seguidas, ou sem moeda que chegue**: cobra uma vez só
  e nunca deixa a moeda negativa (Tasks 1 e 3).
- **Inimigo por perto enquanto a tela está aberta**: ninguém cerca quem
  descansa (Task 4).
- **A janela perde o foco, ou P é apertado, com a tela aberta**: ela fecha e o
  jogo segue (Task 4).

## Regras e números

| Atributo | O que faz | Por ponto |
|---|---|---|
| **Vigor** | vida | +8 |
| **Fôlego** | stamina | +4 |
| **Força** | dano do golpe pesado | +5% |
| **Destreza** | dano do golpe leve | +6% |

- Todos começam em **10**, com os números de hoje: 100 de vida, 100 de stamina
  e o dano atual. Depois do 30, cada ponto vale a metade. Máximo: 50.
- Cada ponto é um nível. O nível começa em 1.
- **Custo** do nível `n` para o seguinte: `100 × 1,12^(n−1)`, arredondado para
  inteiro. São 100, 112, 125, 140… Matar os três inimigos paga 145.
- A garra pende para a Destreza também no pesado: metade Força, metade
  Destreza. Assim armas diferentes pedem atributos diferentes, e a Fase 9 só
  precisa mudar números.
- **O que se sente**: com Força 12, o pesado carregado derruba o inimigo pesado
  em 2 golpes, e não 3. Com Destreza 18, o arrastado cai em 2 leves, e não 3.
- As barras de vida e stamina **crescem de comprimento** junto com o atributo.

## A tela

Abre sozinha depois que o personagem se ajoelha e a tela clareia. O mundo
continua visível ao lado.

```
╭─ nível 3 ───────────── ◈ 210 ─╮
│                               │
│ ▸ Vigor      11 → 12          │
│   Fôlego     10               │
│   Força      11               │
│   Destreza   10               │
│                               │
│   vida       108 → 116        │
│   stamina    100              │
│   leve       20               │
│   pesado     63               │
│                               │
│   custo      ◈ 125            │
│                               │
│ [W S] escolher  [A D] pontos  │
│ [E] confirmar   [Esc] levantar│
╰───────────────────────────────╯
```

O mouse também funciona: clicar numa linha escolhe, e há `−` e `+` ao lado do
número. Ao confirmar, a chama do descanso sobe por um instante e letras saem do
personagem para o fogo.

## O que mudou durante a execução

- As barras crescem um bloco a cada 10 pontos acima de 100, e não um a cada 5:
  assim elas continuam crescendo até o atributo 50, sem parar no 25.
- **E** sem nenhum ponto escolhido levanta, em vez de não fazer nada.
- `LevelPanel.leveled` leva o preço pago; `Player.leave_menu()` fecha e levanta.
- Destreza 18 derruba o arrastado em 2 leves **emendados** (29,6 + 32,6).

## Estrutura de arquivos

```
game/progress/
  level_rules.gd     custo, vida, stamina e dano de cada atributo
  level_draft.gd     pontos escolhidos e ainda não pagos
game/ui/level_panel.gd/.tscn
```

---

### Task 1: As contas e os pontos guardados

**Files:**
- Create: `game/progress/level_rules.gd`, `level_draft.gd`
- Modify: `game/progress/progress.gd`
- Test: `game/tests/unit/test_level_rules.gd`, `test_level_draft.gd`, `test_progress.gd`

**Interfaces:**
- Produces: `LevelRules` com `const ATTRIBUTES: Array[StringName] = [&"vigor", &"endurance", &"strength", &"dexterity"]`,
  `START := 10`, `MAX := 50`, `SOFT := 30`; funções estáticas
  `cost(level: int) -> int`, `level(attributes: Dictionary) -> int`,
  `life(vigor: int) -> float`, `stamina(endurance: int) -> float`,
  `effective(value: int) -> float` (pontos acima de 10, com a metade depois do 30).
- Produces: `Progress.attributes: Dictionary` (nome → int) e
  `func spend(amount: int) -> bool`.
- Produces: `LevelDraft.new(progress: Progress)` com `func add(attribute: StringName) -> bool`,
  `func remove(attribute: StringName) -> bool`, `func value(attribute: StringName) -> int`,
  `func total_cost() -> int`, `func confirm() -> bool`, `signal changed`.

- [x] **Step 1: Escrever os testes**: `test_costs` (100, 112, 125, 140),
  `test_start_values_keep_todays_numbers` (100 de vida e 100 de stamina),
  `test_points_after_30_are_worth_half`, `test_add_stops_when_the_money_ends`,
  `test_add_stops_at_50`, `test_remove_never_goes_below_what_is_owned`,
  `test_confirm_pays_once`, `test_dropping_the_draft_changes_nothing`,
  `test_old_files_start_at_10`, `test_strange_attributes_are_limited`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha, classes não existem.
- [x] **Step 3: Implementar.**
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 2: O corpo sente

**Files:**
- Modify: `game/combat/attack_data.gd`, `weapons/*.tres`, `fighter.gd`, `health.gd`,
  `game/player/stamina.gd`, `player.gd`, `game/ui/text_bar.gd`
- Test: `test_fighter.gd`, `test_health.gd`, `test_stamina.gd`, `test_player.gd`, `test_text_bar.gd`

**Interfaces:**
- Consumes: `LevelRules`, `Progress.attributes`.
- Produces: `AttackData.strength_scale` e `dexterity_scale: float`;
  `Fighter.attributes: Dictionary`; `Fighter.damage()` já com os atributos;
  `Health.set_maximum(value: float)` e `Stamina.set_maximum(value: float)`, que
  mantêm a proporção; `Player.apply_attributes()`;
  `TextBar.UNITS_PER_BLOCK := 5.0`, com no máximo 44 blocos.

- [x] **Step 1: Escrever os testes**: `test_strength_12_kills_the_heavy_in_two_full_heavies`
  (130 de vida), `test_dexterity_18_kills_the_dragger_in_two_lights` (60 de vida),
  `test_attributes_at_10_change_nothing`, `test_a_new_maximum_keeps_the_ratio`,
  `test_the_saved_life_respects_the_vigor`, `test_the_bar_grows_with_the_maximum`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.** Em `load_progress`, o máximo vem antes da vida
  guardada, senão ela seria cortada em 100.
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 3: A tela de subir de nível

**Files:**
- Create: `game/ui/level_panel.gd`, `level_panel.tscn`
- Modify: `game/ui/hud.tscn`
- Test: `game/tests/unit/test_level_panel.gd`

**Interfaces:**
- Consumes: `LevelDraft`, `LevelRules`.
- Produces: `LevelPanel` com `func open(player: Player)`, `func close()`,
  `func is_open() -> bool`, `signal leveled`, `signal closed`.

- [x] **Step 1: Escrever os testes**: `test_keys_move_and_add`,
  `test_the_preview_shows_before_and_after`, `test_closing_spends_nothing`,
  `test_confirm_twice_pays_once`, `test_without_money_the_plus_is_off`,
  `test_clicking_plus_adds`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar** com a fonte e as cores do HUD.
- [x] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 4: Ligar ao descanso

**Files:**
- Modify: `game/player/player.gd`, `game/enemies/enemy.gd`,
  `game/world/interact/rest_point.gd`, `game/world/fx/fire.gd`, `money_letters.gd`,
  `game/lab/lab.gd`, `game/project.godot` (`lab_money`, tecla M, +500 para testar)
- Test: `test_lab_scene.gd`, `test_rest_point.gd`, `test_enemy.gd`, `test_input_map.gd`

**Interfaces:**
- Consumes: tudo acima.
- Produces: `Player.in_menu: bool` (as teclas vão para a tela, e não para o
  corpo); `Fire.flare()`; `MoneyLetters.burst(at, amount, to: Node3D = target)`.

- [x] **Step 1: Escrever os testes**: `test_the_panel_opens_after_resting`,
  `test_walking_keys_do_not_stand_up_with_the_panel_open`,
  `test_closing_stands_up`, `test_leveling_is_saved`,
  `test_enemies_forget_who_is_resting`, `test_losing_focus_closes_the_panel`,
  `test_erasing_closes_the_panel_and_resets_the_attributes`.
- [x] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [x] **Step 3: Implementar.**
- [x] **Step 4: Rodar `tools/test.sh` e fotografar no Chrome.** Expected:
  passa; a tela se lê bem e não cobre o personagem nem o fogo.

### Task 5: Revisão, medição e entrega

**Files:**
- Modify: `docs/estilo/guia-de-estilo.md`, `docs/pendencias.md`,
  `docs/superpowers/plans/2026-12-15-00-roteiro.md`

- [x] **Step 1: Medir FPS no Chrome** com a tela aberta e três inimigos, nos
  três modos. Expected: acima de 60 em todos.
- [x] **Step 2: Conferir no Chrome**: subir um nível, recarregar a página.
  Expected: nível, moeda e tamanho das barras iguais.
- [x] **Step 3: Revisar** contra o Review Focus e corrigir, com teste antes.
- [x] **Step 4: Atualizar os documentos** e a lista do que a pessoa testa.
- [x] **Step 5: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: passa.
- [x] **Step 6: Commit único da fase** (`feat: níveis e atributos`), push, e
  pedir à pessoa que jogue.

## Fora desta fase

Requisitos de arma e armas novas (Fase 9); atributos de magia (Fase 10);
redistribuir pontos já gastos; moeda de boss (Fase 8).
