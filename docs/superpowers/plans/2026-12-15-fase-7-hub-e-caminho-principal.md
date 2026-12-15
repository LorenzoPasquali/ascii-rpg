# Fase 7 — HUB e caminho principal: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** sair do laboratório e jogar de verdade: um prólogo curto, o HUB com os
altares e a primeira área do caminho principal, com um atalho que volta ao HUB.

**Architecture:** o que hoje mora em `lab.gd` (progresso, morte, descanso, HUD)
passa para `World`, que fica sempre aberto e troca só a área. Cada área é uma
cena feita de peças de um kit, e as peças sabem se apresentar (saída, porta,
posto de inimigo). O laboratório vira mais uma área, com as teclas de teste.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 7.1, 7.2, 8, 8.1 e 10). Ler também
[`docs/estilo/guia-de-estilo.md`](../../estilo/guia-de-estilo.md).

## Global Constraints

- Godot 4 estável, **só GDScript**; renderizador **Compatibility**; web
  **single-threaded**; **60 FPS** a 1080p com três inimigos e chuva. Hoje são 64
  a 68 no laboratório: a folga é pequena, e toda área nova é medida.
- Nomes no código em inglês; comentários e documentos em português.
- **Não inventar lore**: áreas se chamam `prologue`, `hub` e `main_1`; nada
  disso aparece na tela. Demônios: `Boss0`, `Boss1`…
- Os textos nunca dizem se o personagem é homem ou mulher.
- Vermelho só na faixa do personagem e nas barras de vida; laranja só em fogo e
  luz; **dourado pálido só no cabelo da donzela**.
- Tudo funciona no teclado e mouse **e no controle**.
- **Dá para terminar a fase sem pular**: o pulo só volta no `Boss1` (Fase 8).
- O progresso já gravado continua valendo (moeda, níveis, atributos).
- Os testes gravam em `user://test_save.json`, nunca no progresso da pessoa.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Morrer numa área e o último descanso ser em outra**: volta para a área certa,
  e a moeda continua caída onde estava (Task 2).
- **Apertar usar, ou atravessar a saída, duas vezes durante a tela escura**: troca
  de área uma vez só (Task 2).
- **Fechar a aba no meio da troca**: reabre numa área e num lugar válidos (Task 2).
- **Parede alta entre a câmera e o personagem**, ainda mais com a câmera girada no
  controle: o personagem nunca some da vista (Task 4).
- **Peça movida no editor para um lugar ruim** (dentro da parede, sem id, com id
  repetido): o jogo avisa qual peça é, em português, e não quebra (Tasks 3 e 8).

## O que vai existir

```
 [prólogo] ──► [ HUB ] ──► [ primeira área ] ──► portão fechado
 2 a 3 min    descanso,     8 a 10 min           (Boss1, Fase 8)
              altares,          │
              donzela ◄─────────┘ atalho: abre só por dentro
```

- **Prólogo**: um corredor de ruínas que ensina andar, golpear e esquivar, com
  três inimigos fracos, um de cada vez. Termina na arena do `Boss0`, que nesta
  fase está **vazia**: no centro fica o pedaço do demônio, para pegar. A luta
  entra na Fase 8.
- **HUB** **[proposta]**: pátio de um claustro em ruínas, sem teto, com grama. No
  meio, as mãos de pedra do descanso; em volta, seis altares em meia-lua, cinco
  apagados; ao fundo, a donzela adormecida sobre uma laje. Entregar o pedaço no
  primeiro altar devolve o braço (a mão esquerda passa a existir). Os outros
  caminhos aparecem fechados por grades. Ninguém ataca no HUB.
- **Primeira área** **[proposta, esperando a escolha da pessoa]**: ver abaixo. Um
  descanso no meio, nove a doze inimigos em grupos de um a três, dois níveis de
  altura com escadas, e o atalho perto do fim.

### Cenário da primeira área (a pessoa escolhe)

| | Como é | Por quê |
|---|---|---|
| **A (recomendada)** | Aldeia abandonada que sobe até uma muralha: casas sem telhado, becos, poço, carroças, escadaria | Os inimigos são pessoas que se perderam; becos e escadas dão emboscada e atalho naturais |
| B | Floresta morta com ponte de pedra e ruínas | Mais aberta e mais leve, aproveita as peças atuais; menos caminhos e surpresas |
| C | Muralha e torre de uma fortaleza: ameias, corredores, portões | A mais parecida com Dark Souls 1; muito corredor fechado para uma câmera alta |

## Decisões técnicas

- **Kit em grade de 2 m**, com altura de andar de 3 m. Peças novas: piso, escada,
  rampa, muro alto, parede com porta, grade, portão de atalho, ponte, tocha, e as
  do cenário escolhido. Paredes seguem o estilo atual (`prop_models.gd`).
- **Inimigos por peça**: `EnemySpot` (tipo, e pontos de ronda como filhos). Os
  postos perto uns dos outros dividem a vez de atacar pelo nome do grupo.
- **Caminhos**: malha de navegação calculada ao abrir a área, com a tela escura, a
  partir das colisões. Assim, quem move uma parede no editor não precisa lembrar
  de mais nada. Os inimigos seguem o caminho, e `Steering` continua desviando dos
  colegas. Meta: menos de 0,5 s no navegador; acima disso, a malha é gravada.
- **Parede na frente**: o material ASCII apaga as letras numa janela redonda em
  volta do personagem, só no que está entre ele e a câmera.
- **Chuva, lua e luz** são da área. As teclas de teste só existem no laboratório,
  aberto por **F4** ou pelo endereço `http://localhost:8000/?lab`.
- Progresso novo: área atual, atalhos e grades abertos, pedaços no bolso e
  altares acesos. Arquivo sem área começa no prólogo, com a moeda e os níveis de
  antes. O laboratório passa a gravar em arquivo próprio.

## Estrutura de arquivos

```
game/world/world.gd/.tscn       o jogo aberto: jogador, câmera, HUD, progresso
game/world/areas/area.gd        raiz de toda área: entradas, clima, conferência
game/world/areas/prologue.tscn, hub.tscn, main_1.tscn
game/world/kit/                 peças prontas para arrastar
  area_exit, entrance, shortcut_gate, enemy_spot, demon_piece, altar…
game/world/area_paths.gd        malha de navegação
game/dev/models/kit_models.gd, hub_models.gd
docs/guias/como-montar-mapas.md passo a passo para a pessoa
```

---

### Task 1: O progresso conhece o mundo

**Files:**
- Modify: `game/progress/progress.gd`
- Test: `game/tests/unit/test_progress.gd`

**Interfaces:**
- Produces: `Progress.area: StringName`, `Progress.opened: Array[StringName]`,
  `Progress.pieces: Array[StringName]`, `Progress.altars: Array[StringName]`;
  `open(id: StringName)`, `is_opened(id) -> bool`, `take_piece(id)`,
  `offer(id) -> bool` (tira do bolso, acende o altar; falso se não tinha).

- [ ] **Step 1: Escrever os testes**: `test_old_files_keep_money_and_start_without_area`,
  `test_opening_twice_counts_once`, `test_offering_moves_the_piece_to_the_altar`,
  `test_offering_without_the_piece_changes_nothing`, `test_strange_lists_become_empty`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** O altar `boss_0` aceso liga `second_hand`.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 2: O mundo que troca de área

**Files:**
- Create: `game/world/world.gd`, `world.tscn`, `game/world/areas/area.gd`,
  `game/world/kit/area_exit.gd/.tscn`, `entrance.gd/.tscn`
- Modify: `game/lab/lab.gd` (vira área com teclas de teste), `game/project.godot`
- Test: `test_world.gd`, `test_lab_scene.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces: `World.go_to(area: StringName, entrance: StringName) -> bool` (falso
  se já está trocando), `World.area: Area`, `signal area_changed`.
- Produces: `Area` com `id`, `rain`, `moonlight`, `grass_level`,
  `entrance(id) -> Entrance`, `rest_point(id) -> RestPoint`, `problems() -> PackedStringArray`.
- Produces: `AreaExit` com `target_area`, `target_entrance`.

- [ ] **Step 1: Escrever os testes**: `test_dying_returns_to_the_rest_in_another_area`,
  `test_dropped_money_waits_in_its_area`, `test_two_exits_at_once_change_once`,
  `test_unknown_area_goes_to_the_prologue`, `test_player_keeps_life_and_belt_between_areas`,
  `test_resting_brings_enemies_back_everywhere`, `test_lab_uses_its_own_file`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** Mover de `lab.gd` para `world.gd` sem mudar o
  comportamento; os testes atuais do ciclo souls têm de continuar passando.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 3: O kit de peças

**Files:**
- Create: `game/dev/models/kit_models.gd`, `game/world/kit/*.tscn`,
  `enemy_spot.gd`, `shortcut_gate.gd`
- Modify: `game/dev/build_models.gd`, `game/enemies/enemy_group.gd`
- Test: `test_kit.gd`, `test_enemy_group.gd`, `test_shortcut_gate.gd`

**Interfaces:**
- Consumes: `Progress.open/is_opened`, `Area`.
- Produces: `EnemySpot` (`type: EnemyType`, `group: StringName`, filhos `Marker3D`
  são a ronda); `ShortcutGate` (`id`, abre só do lado de `+Z`, com `prompt()`).

- [ ] **Step 1: Escrever os testes**: `test_every_piece_fits_the_2_m_grid`,
  `test_every_piece_is_solid_and_becomes_letters`, `test_stairs_can_be_climbed_without_jumping`,
  `test_the_gate_opens_only_from_inside`, `test_an_open_gate_stays_open`,
  `test_spots_spawn_their_enemy_and_patrol`, `test_area_names_the_broken_piece`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar** e fotografar cada peça, comparando com o vídeo master.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 4: Ver o personagem atrás da parede

**Files:**
- Modify: shader e `game/ascii/object/ascii_object_technique.gd`, `game/camera/game_camera.gd`
- Test: `test_ascii_materializer.gd`, `test_game_camera.gd`

**Interfaces:**
- Produces: uniforme global `ascii_see_through` (posição do peito e raio);
  `GameCamera.is_covered() -> bool`.

- [ ] **Step 1: Escrever os testes**: `test_covered_behind_a_wall`,
  `test_not_covered_in_the_open`, `test_the_player_is_never_erased`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar**, com a janela abrindo e fechando aos poucos.
- [ ] **Step 4: Fotografar no Chrome** atrás de um muro, em quatro ângulos da
  câmera. Expected: o personagem aparece em todos, sem piscar.

### Task 5: Inimigos que acham o caminho

**Files:**
- Create: `game/world/area_paths.gd`
- Modify: `game/enemies/enemy.gd`
- Test: `test_area_paths.gd`, `test_enemy.gd`

**Interfaces:**
- Produces: `AreaPaths.build(area: Area)`, `AreaPaths.next_step(from: Vector3, to: Vector3) -> Vector3`.

- [ ] **Step 1: Escrever os testes**: `test_goes_around_a_long_wall`,
  `test_climbs_the_stairs`, `test_gives_up_when_there_is_no_way`,
  `test_an_opened_gate_becomes_a_way`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar** e medir o tempo da malha no Chrome. Expected: < 0,5 s.
- [ ] **Step 4: Rodar `tools/test.sh`.** Expected: passa.

### Task 6: O prólogo e o HUB

**Files:**
- Create: `game/dev/models/hub_models.gd`, `game/world/areas/prologue.tscn`,
  `hub.tscn`, `game/world/kit/altar.gd/.tscn`, `demon_piece.gd/.tscn`, `maiden.tscn`
- Test: `test_altar.gd`, `test_areas.gd`

**Interfaces:**
- Consumes: Tasks 1 a 5.
- Produces: `Altar` (`demon: StringName`, `signal offered`), `DemonPiece` (`demon`).

- [ ] **Step 1: Escrever os testes**: `test_the_piece_lights_the_altar_and_returns_the_arm`,
  `test_the_altar_without_a_piece_only_shows_itself`, `test_a_taken_piece_does_not_come_back`,
  `test_prologue_leads_to_the_hub`, `test_no_enemies_in_the_hub`,
  `test_every_area_has_no_problems`.
- [ ] **Step 2: Rodar `tools/test.sh`.** Expected: falha.
- [ ] **Step 3: Implementar.** O braço cresce na cena: letras saem do altar para o
  ombro, e a parte troca no clarão.
- [ ] **Step 4: Rodar `tools/test.sh` e jogar no Chrome** do começo até o braço
  voltar. Expected: passa; sem erro no console.

### Task 7: A primeira área

**Files:**
- Create: `game/world/areas/main_1.tscn`, peças do cenário escolhido
- Test: `test_areas.gd`

- [ ] **Step 1: Escrever os testes**: `test_main_1_can_be_crossed_without_jumping`
  (há caminho da entrada ao portão do fim), `test_the_shortcut_joins_the_hub`,
  `test_enemy_groups_have_at_most_three`.
- [ ] **Step 2: Montar a área** com as peças do kit e fotografar cada trecho.
- [ ] **Step 3: Rodar `tools/test.sh` e atravessar a área no Chrome**, abrindo o
  atalho. Expected: passa; acima de 60 FPS no trecho mais cheio, com chuva.

### Task 8: O passo a passo do editor

**Files:**
- Create: `docs/guias/como-montar-mapas.md`
- Modify: `game/world/areas/area.gd` (avisos também no editor)

- [ ] **Step 1: Escrever o guia** para quem nunca abriu a Godot: abrir o projeto,
  abrir uma área, andar pela vista 3D, arrastar uma peça, encaixar na grade,
  girar, copiar, pôr um inimigo, testar com uma tecla, salvar e desfazer. Termina
  com um exercício: mover uma pedra e pôr um inimigo no laboratório.
- [ ] **Step 2: Conferir cada passo** pelos nomes reais dos menus da Godot 4.8.
- [ ] **Step 3: Testar os avisos**: saída sem destino e id repetido aparecem em
  português, com o nome da peça.

### Task 9: Revisão, medição e entrega

**Files:**
- Modify: `docs/estilo/guia-de-estilo.md`, `docs/pendencias.md`, roteiro, `CLAUDE.md` (comandos)

- [ ] **Step 1: Medir FPS no Chrome** em cada área, parado e lutando. Expected: acima de 60.
- [ ] **Step 2: Conferir no Chrome**: recarregar em cada área, morrer longe do
  descanso e buscar a moeda, abrir o atalho e recarregar.
- [ ] **Step 3: Revisar** contra o Review Focus e corrigir, com teste antes.
- [ ] **Step 4: Atualizar os documentos** e a lista do que a pessoa testa.
- [ ] **Step 5: Rodar `tools/test.sh` e `tools/export_web.sh`.** Expected: passa.
- [ ] **Step 6: Commit único da fase** (`feat: hub e caminho principal`), push, e
  pedir à pessoa que jogue e faça o exercício do guia.

## Fora desta fase

Lutas com `Boss0` e `Boss1` (Fase 8); itens no chão e baús (Fase 9); regiões
opcionais (Fase 11); falas, nomes e textos de história (Fase 13); som (Fase 14).
