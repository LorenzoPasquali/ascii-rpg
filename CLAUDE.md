# ascii-rpg — contexto para o Claude

Jogo de ação **souls-like single-player** (vibe Dark Souls 1, dark fantasy),
com o mundo 3D desenhado em **caracteres ASCII**, visto de uma câmera alta
na diagonal, feito na **Godot 4** para rodar **no navegador**. É o
**primeiro jogo** de quem idealizou o projeto: o Claude escreve a maior
parte do código e explica o que está fazendo.

## Leia antes de qualquer trabalho

1. **Design aprovado** (o quê e por quê):
   [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](docs/superpowers/specs/2026-12-15-ascii-souls-design.md)
2. **Roteiro de fases** (qual fase está em andamento, o que é "pronto"):
   [`docs/superpowers/plans/2026-12-15-00-roteiro.md`](docs/superpowers/plans/2026-12-15-00-roteiro.md)
3. **Plano detalhado da fase atual**, na mesma pasta.
4. A partir da Fase 1: decisões em `docs/decisoes/` e o guia de estilo em
   `docs/estilo/guia-de-estilo.md`.
5. `docs/pendencias.md`, se existir: perguntas e testes que estão
   esperando a pessoa, e decisões tomadas sem ela.

Marcações do design: **[usuário]** = decidido pela pessoa responsável pelo
projeto; **[proposta]** = sugestão do Claude aceita, pode mudar;
**[a definir]** = em aberto: **perguntar, nunca inventar**.

## Como falar com a pessoa responsável pelo projeto

- Sempre em **português do Brasil**, linguagem simples. Explicar cada
  termo técnico na primeira vez que aparecer (cena, nó, shader,
  exportar, uniforme…).
- Passos pequenos. Uma pergunta por vez, de preferência com opções.
- O Claude **não vê o jogo rodando** nem mede FPS de verdade. Toda fase
  termina com um pedido claro do que testar no navegador e do que
  observar; quem julga visual e "sensação" é a pessoa.
- Ao fim de cada tarefa visível: o que mudou, em duas ou três frases.

## Regras do projeto

- **Godot 4** estável, **GDScript** apenas (nada de C# nem GDExtension:
  quebram a exportação web).
- Renderizador **Compatibility** (WebGL 2). Todo efeito é conferido **no
  navegador**, não só no editor.
- Exportação web **single-threaded** (`variant/thread_support=false`).
- **Teclado e mouse**, um jogador, sem online. Controles na seção 6 do
  design; toda entrada passa pelo `InputMap` com nomes em inglês
  (`attack_left`, `attack_right`, `dodge`, `jump`, `use_slot_1`…).
- Alvo: **60 FPS** num notebook comum, navegador desktop, 1080p.
- **Não copiar o jogo de referência** (vídeos do canal Senje): mesmo
  estilo e técnica, mas personagens, mapas, interface, nomes e textos
  nossos.
- **Não inventar lore**, nomes de lugares, de bosses ou da moeda: usar
  provisórios claros (`Boss1`, `Opcional3`, `moeda`) até a pessoa decidir.
- Asset de terceiros (modelo, animação, fonte, som) só com licença livre
  (CC0, OFL, MIT…), registrado em `CREDITS.md`.
- Cores: vermelho-sangue só no jogador; laranja só em fogo e luz.
- Código: nomes em inglês; comentários e documentos em português.

## Como trabalhar uma fase

1. Ler o design, o roteiro e o que já existe em `docs/decisoes/` e
   `docs/estilo/`.
2. Se a fase tem pontos **[a definir]** que mudam o que vai ser feito,
   perguntar antes (skill `superpowers:brainstorming`).
3. **Fases 0 e 1** já têm plano pronto. Da **Fase 2 em diante**, escrever
   o plano detalhado no começo da fase (skill `superpowers:writing-plans`),
   salvar como `docs/superpowers/plans/AAAA-MM-DD-fase-N-<nome>.md` e
   pedir para a pessoa revisar antes de começar.
4. Executar tarefa por tarefa, com testes antes do código onde houver
   lógica (skill `superpowers:executing-plans` ou
   `superpowers:subagent-driven-development`).
5. Terminar com exportação web, pedido de teste no navegador e, com o
   "ok" da pessoa, marcar a fase no roteiro.

Se as skills `superpowers` não estiverem instaladas nesta máquina,
seguir o mesmo processo à mão (ou instalar o plugin "superpowers" no
Claude Code).

## Estrutura do repositório

```
CLAUDE.md, CREDITS.md
docs/superpowers/specs/   design aprovado
docs/superpowers/plans/   roteiro e planos de cada fase
docs/decisoes/            registros de decisão (a partir da Fase 1)
docs/estilo/              guia de estilo visual (a partir da Fase 1)
game/                     projeto Godot (project.godot, cenas, scripts, testes em game/tests/)
tools/                    scripts: testar, exportar, servir
build/                    saída da exportação (fora do git)
```

## Comandos (existem depois da Fase 0)

| Para quê | Comando |
|---|---|
| Rodar os testes automáticos | `tools/test.sh` |
| Exportar para a web | `tools/export_web.sh` → `build/web/index.html` |
| Servir para jogar no navegador | `tools/serve_web.sh` → abrir http://localhost:8000 (laboratório: `/?lab` ou F4) |
| Montar mapas no editor | `docs/guias/como-montar-mapas.md` |

O caminho do executável da Godot fica em `tools/godot-path.local` (uma
linha, fora do git). No Windows, os scripts rodam no Git Bash que o
Claude Code usa.

## Ambiente local (preenchido na Fase 0)

- Sistema operacional: Linux (Ubuntu 24.04, x86_64), placa Intel integrada + NVIDIA
- Versão da Godot: 4.8 (`4.8.stable`, edição padrão), em `~/godot/4.8/`
- Versão do GUT: 9.7.1 (feita para a 4.7; funciona na 4.8)
- Python para servir: `python3` (3.12)
- Navegador dos testes: Google Chrome (suposto: é o instalado; confirmar com a pessoa)
- Página no itch.io: ainda não criada (precisa da conta da pessoa)
- Técnica ASCII escolhida (Fase 1): (b) material por objeto; ver `docs/decisoes/0001-tecnica-ascii.md` e `docs/estilo/guia-de-estilo.md`

## Git

- Um commit por tarefa do plano, com mensagem curta no padrão do
  histórico (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- Nunca commitar `build/`, `game/.godot/` nem `tools/godot-path.local`.
