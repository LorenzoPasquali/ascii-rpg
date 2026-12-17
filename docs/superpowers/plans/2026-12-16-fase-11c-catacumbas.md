# Fase 11c — As Catacumbas e a voz: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a região opcional mais difícil, corredores escuros de ossos, com
esqueletos que se remontam e um cantor sem boca, alto e magro, com gargantas
no peito, que devolve a **voz**: três magias, as mesmas que ele usa.

**Architecture:** magia é um `PowerData` marcado como `spell`, que usa os
estados de poder do `Fighter` (fôlego, aviso e volta) com outro botão e o
atributo novo **Voz**. O grito, o lamento (projétil que persegue) e o
silêncio (círculo que atrasa) são peças de mundo usadas pelos dois lados. O
mapa nasce de uma grade de células de 4 m.

**Tech Stack:** Godot 4.8, GDScript, GUT 9.7.1.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 7.4, 8 e 10). Ler também o guia de estilo e o guia de mapas.

## Global Constraints

- Mesmas das Fases 11a e 11b.
- **Decisões da pessoa (2026-12-16):** o demônio é **o cantor sem boca, com
  gargantas no peito**, que usa as magias que a voz dá; "vai no recomendado".
- Magia gasta **fôlego**, como os poderes (escolha da pessoa na Fase 10).
- Nomes provisórios: "Catacumbas", "esqueleto", barra "CANTOR SEM BOCA",
  "grito", "lamento", "silêncio", "foice de osso".
- **Um commit só, no fim da fase**, direto na `master`, com push.

## Review Focus

- **Sem a voz**: o botão não faz nada e o atributo Voz não aparece para
  gastar pontos (Tasks 1 e 2).
- **Lamento sem alvo, contra parede, ou com o alvo morto no caminho**: segue
  reto, some na parede, nunca dá erro (Task 2).
- **Silêncio do chefe**: ao sair do círculo ou morrer dentro dele, o
  jogador volta ao normal (Task 4).
- **Esqueleto que cai e não é terminado**: volta uma vez só; cair não paga
  moeda duas vezes (Task 3).
- **Arquivo antigo**: ganha Voz 10 sem mudar o nível (Task 1).

---

## Números **[proposta]**

| Magia | Fôlego | Aviso | Efeito |
|---|---|---|---|
| grito | 30 | 0,35 s | cone de 5 m e 90°: 30 de dano, joga inimigos comuns 3 m |
| lamento | 35 | 0,5 s | projétil que persegue, 14 m: 45 de dano |
| silêncio | 40 | 0,5 s | círculo de 4 m por 5 s: inimigos dentro na metade da velocidade (chefes, 80%) |

- Botão: `R` no teclado, LT e RT juntos no controle. A chuva do laboratório
  passa de `R` para `B`.
- Voz: +5% de dano de magia por ponto acima de 10.
- Esqueleto: vida 80, golpe 24 e 30. Golpe leve que o mata só o desmonta: em
  3 s ele volta com metade da vida, uma vez. Golpe pesado, ou qualquer golpe
  nos ossos caídos, acaba com ele.
- Foice de osso: varre 190°, alcance 2,8 m, 38 e 42, pesado 80 a 110, peso 6.
- Chefe: vida 1300, moeda 2500. Garra, grito, lamento (três na segunda
  parte) e silêncio, que o atrasa e cala os seus poderes e magias.

### Task 1: Voz e magias em números
`PowerData.spell`, `PowerData.scales_with`, `PowerCatalog.spells(altars)`,
`Progress.spell`, atributo `voice`, `use_spell`, tela de nível. Teste
`test_spells.gd`.
### Task 2: As magias no mundo
`world/magic/voice_burst`, `lament`, `hush_zone`; `PlayerPowers`; linha
"magia" no inventário. Teste `test_magic.gd`.
### Task 3: Esqueleto e foice
`EnemyBrain.State.COLLAPSED`, `EnemyData.revives`; modelos em
`bone_models.gd`. Teste `test_skeleton.gd`.
### Task 4: O cantor sem boca
`bosses/singer.gd`, cena e modelo. Teste `test_singer.gd`.
### Task 5: A área
`world/areas/catacombs.tscn` e o portão do HUB. Teste `test_areas.gd`.
### Task 6: Equilíbrio, medição, documentos, commit `feat: as Catacumbas e a voz`.

## Fora desta fase

Som (Fase 14); mais magias; nomes definitivos; Região 2 e o chefe final.
