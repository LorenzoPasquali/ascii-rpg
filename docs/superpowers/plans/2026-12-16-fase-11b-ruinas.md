# Fase 11b — As Ruínas: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a segunda região opcional, um templo caído, com sentinelas de pedra
que parecem estátuas e um cavaleiro enorme sem cabeça, com um sino no lugar
dela, que devolve os **ouvidos**: aviso de golpe pelas costas e aparo com
janela maior.

**Architecture:** reaproveita tudo da Fase 11a: área com o kit, `BossArena`,
habilidade devolvida pelo altar. O sentinela é um inimigo "enterrado" que não
afunda (fica de pé, como estátua). O cavaleiro é um chefe de duas pernas
(`BipedBossAnimator`) com golpes de espada que **podem ser aparados**
(`AttackData.parryable`) e uma badalada que é um golpe em volta. O aviso dos
ouvidos é uma peça da tela (`ThreatMarks`) que olha quem está em aviso perto
do jogador, fora do que ele vê.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 8 e 10). Ler também o guia de estilo e o guia de mapas.

## Global Constraints

- Mesmas da Fase 11a (GDScript, Compatibility, web single-threaded, 60 FPS,
  nomes no código em inglês, textos em português, nada de lore inventada,
  laranja só em fogo e luz, vermelho só na faixa e nas barras de vida).
- **Decisões da pessoa (2026-12-16):** o terceiro lugar são **ruínas**; o
  chefe é **um cavaleiro sem cabeça com um sino no lugar**; os ouvidos dão
  **aviso de golpe pelas costas e janela de aparo maior** (visual agora, com
  som quando vier a Fase 14). "Toca ficha": sem pausa para revisar o plano.
- Nomes provisórios: "Ruínas", "sentinela", barra "CAVALEIRO DO SINO",
  `BossRuinas`.
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Estátua de enfeite e sentinela iguais**: a de enfeite nunca se mexe nem
  trava a mira (Task 3).
- **Aparar o cavaleiro no meio de uma combinação**: a combinação para, ele
  cambaleia, e o próximo golpe dele não sai no mesmo instante (Task 4).
- **Aviso dos ouvidos com muitos inimigos**: no máximo 3 marcas, e nunca em
  cima das barras (Task 1).
- **Badalada perto da parede**: o empurrão para na parede (Task 4).
- **Arquivo antigo**: sem ouvidos, aparo de 0,18 s como antes (Task 1).

---

## Números **[proposta]**

| | |
|---|---|
| Aparo com os ouvidos | 0,25 s (era 0,18 s) |
| Marca de ameaça | inimigo em aviso a até 8 m, atrás (além de 100°) ou fora da tela |
| Sentinela | vida 110, golpes 24 e 30, só cambaleia com pesado, acorda a 4 m |
| Chefe | vida 1500, moeda 1800, anda 2,2 m/s, segunda parte na metade |

Golpes do chefe (✦ = dá para aparar):

| Golpe | Aviso | Dano | Como escapar |
|---|---|---|---|
| ✦ Dois cortes | 0,55 s, depois 0,4 s | 22 e 26 | Esquivar, defender ou aparar |
| ✦ Estocada com avanço | 0,6 s | 28 | Sair da linha |
| Golpe de cima | 0,9 s | 42 | Esquivar para o lado |
| Badalada | 1,3 s: o sino balança | 20 e joga 4 m | Sair do círculo de 6 m ou pular |

Segunda parte: três cortes em vez de dois, e a badalada solta uma segunda
onda 0,6 s depois.

---

### Task 1: Os ouvidos

**Files:** Create `game/ui/threat_marks.gd/.tscn`; Modify `player_abilities.gd` (`ears`), `world.gd`, `combat/fighter.gd`, `ui/hud.tscn`; Test `test_threat_marks.gd`, `test_fighter.gd`.

**Interfaces:** Produces `PlayerAbilities.ears`; `Fighter.parry_s`; `ThreatMarks.threats(player, camera, enemies) -> Array[Vector2]` (puro).

- [ ] Testes: `test_only_threats_out_of_sight_are_marked`, `test_at_most_three_marks`,
  `test_no_ears_no_marks`, `test_the_parry_window_grows_with_ears`.
- [ ] Rodar (falham), implementar, rodar (passam).

### Task 2: Peças das ruínas

**Files:** Create `game/dev/models/ruin_models.gd`, `game/world/ruins/` (arco grande quebrado, estátua, monte de entulho, sino caído, altar de pedra); Test `test_ruin_kit.gd`.

- [ ] Testes de cor, colisão e peso; rodar; modelar; fotografar; rodar.

### Task 3: O sentinela

**Files:** Create `game/enemies/types/sentinel.tres/.tscn`; Modify `enemy_data.gd` (`bury_m`), `enemy.gd`, `enemy_spot.gd`; Test `test_sentinel.gd`.

- [ ] Testes: `test_stands_like_a_statue_until_close`, `test_it_does_not_sink`,
  `test_light_hits_do_not_stagger_it`, `test_decor_statues_are_never_targets`.
- [ ] Rodar, modelar (reaproveita o pesado em pedra, com elmo e escudo rachado), rodar.

### Task 4: O cavaleiro do sino

**Files:** Create `game/bosses/types/bell_knight.tres/.tscn`, modelos em `ruin_models.gd`, poses em `enemy_poses.gd`; Modify `attack_data.gd` (`parryable`), `boss.gd`, `boss_brain.gd` (`parried()`), `boss_move.gd` (`WAVE`), `biped_boss_animator.gd` (sino); Test `test_bell_knight.gd`, `test_boss_brain.gd`.

- [ ] Testes: `test_a_parry_stops_the_combo_and_opens_it`,
  `test_the_toll_hits_the_whole_circle_once`, `test_jumping_avoids_the_toll`,
  `test_phase_two_has_a_third_cut_and_a_second_wave`, `test_the_toll_stops_at_walls`.
- [ ] Rodar, modelar (armadura antiga, espadão, sino rachado sobre o pescoço), fotografar, rodar.

### Task 5: A área

**Files:** Create `game/world/areas/ruins.tscn`; Modify `world.gd`, `hub.tscn` (portão `hub_optional_3`); Test `test_areas.gd`.

- [ ] Testes: portão do HUB, travessia até o chefe, atalho, pedaço alcançável,
  ouvidos voltam no altar; rodar; montar; rodar.

### Task 6: Equilíbrio, medição e entrega

- [ ] Simular (meta 40% a 65% com 70% de esquiva), medir no Chrome, revisar,
  documentos (`pendencias`, `o-que-testar`, estilo, mapas, roteiro), suíte,
  exportação, commit `feat: as Ruínas`, push.

## Fora desta fase

Som do sino (Fase 14); Catacumbas, voz e magia (11c); nomes definitivos.
