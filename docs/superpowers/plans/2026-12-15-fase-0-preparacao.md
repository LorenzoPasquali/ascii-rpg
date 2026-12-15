# Fase 0 — Preparação: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** deixar o computador da pessoa responsável pelo projeto pronto
para fazer o jogo: Godot instalada, projeto criado em `game/`, testes
automáticos rodando pela linha de comando, e uma cena simples (cubo +
contador de FPS) abrindo no navegador, servida localmente e no itch.io.

**Architecture:** projeto Godot 4 em `game/` (separado de `docs/`),
renderizador Compatibility, ferramenta de testes GUT em `game/addons/gut`,
testes em `game/tests/`. Três scripts bash em `tools/` (testar, exportar,
servir) encapsulam os comandos da Godot; o caminho do executável fica
num arquivo local fora do git. O contador de FPS é uma cena carregada
automaticamente (autoload), para aparecer em todas as cenas futuras.

**Tech Stack:** Godot 4 (estável mais recente, edição padrão, sem .NET),
GDScript, GUT 9.x (versão casada com a da Godot), bash (no Windows, o
Git Bash que o Claude Code usa), Python 3 só para servir arquivos.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 4, 12 e 13). Roteiro: [`2026-12-15-00-roteiro.md`](2026-12-15-00-roteiro.md).

## Global Constraints

- Godot 4, **versão estável mais recente** no dia da instalação
  (conferir em https://godotengine.org/download); edição **padrão**, não
  a ".NET".
- **GDScript apenas**: nada de C# nem GDExtension.
- Renderizador: `rendering/renderer/rendering_method="gl_compatibility"`.
- Exportação web **single-threaded**: `variant/thread_support=false`.
- Desempenho alvo: **60 FPS** num notebook comum, navegador desktop, 1080p.
- Teclado e mouse; um jogador; sem online.
- Todo asset ou ferramenta de terceiros com licença registrada em
  `CREDITS.md`.
- Toda comunicação com a pessoa em **português do Brasil, linguagem
  simples**: é o primeiro jogo dela.
- Nomes no código (arquivos `.gd`, classes, funções, ações do `InputMap`)
  em inglês; comentários e documentos em português.

## Review Focus

- **Abrir o `index.html` direto pelo explorador de arquivos (`file://`)**:
  a página não carrega. A pessoa espera que "abrir o arquivo" funcione;
  o pedido de teste precisa dizer para usar o endereço
  `http://localhost:8000` (Tarefa 4).
- **Modelos de exportação de versão diferente da Godot**: a exportação
  falha com erro confuso. Conferir que a pasta dos modelos tem o mesmo
  número de versão que `--version` (Tarefa 1).
- **Projeto salvo com o renderizador errado** (Forward+ é o padrão ao
  criar projeto pelo editor): o jogo roda no editor e quebra ou muda de
  cara na web. Teste de guarda `test_project_config.gd` (Tarefa 2).
- **Caminho da Godot com espaços** (comum no Windows e no macOS): os
  scripts quebram se o caminho não estiver entre aspas. Os scripts leem o
  caminho de um arquivo e sempre usam `"$GODOT"` (Tarefa 2).
- **Exportação com threads ligadas ou levando os testes junto**: exige
  cabeçalhos especiais no servidor ou incha o download. Teste de guarda
  `test_export_presets.gd` (Tarefa 4).

---

## Estrutura de arquivos ao fim da fase

```
.gitignore                      ignora .godot/, build/, tools/godot-path.local
.gitattributes                  fins de linha LF
CLAUDE.md                       (já existe) — seção "Ambiente local" preenchida
CREDITS.md                      Godot (MIT) e GUT (MIT)
tools/godot-path.local          caminho do executável da Godot (fora do git)
tools/test.sh                   importa o projeto e roda os testes GUT
tools/export_web.sh             exporta para build/web/index.html
tools/serve_web.sh              serve build/web em http://localhost:8000
game/project.godot              projeto, renderizador Compatibility, autoload, ação toggle_fps
game/export_presets.cfg         predefinição "Web"
game/addons/gut/                GUT (copiado do pacote oficial)
game/debug/fps_counter.gd       class_name FpsCounter
game/debug/fps_counter.tscn     CanvasLayer + Label, autoload "FpsOverlay"
game/main/main.tscn             cubo, luz, câmera alta na diagonal
game/tests/unit/test_project_config.gd
game/tests/unit/test_fps_counter.gd
game/tests/unit/test_export_presets.gd
build/                          saída da exportação (fora do git)
```

---

### Task 1: Instalar a Godot e registrar o ambiente

Tarefa feita **junto com a pessoa**: ela baixa e instala; o Claude guia,
confere e registra. Não há código nem teste automático aqui.

**Files:**
- Create: `tools/godot-path.local` (uma linha: o caminho do executável)
- Create: `.gitignore`
- Modify: `CLAUDE.md` (seção "Ambiente local")

**Interfaces:**
- Produces: `tools/godot-path.local` — uma linha, caminho absoluto do
  executável de linha de comando da Godot, no formato que o bash
  entende. Todos os scripts de `tools/` leem esse arquivo.

- [x] **Step 1: Perguntar o sistema operacional e o navegador**

Perguntar (uma pergunta por vez): Windows, macOS ou Linux? Qual
navegador usa no dia a dia? Explicar em uma frase por que importa (o
download da Godot muda; o navegador é onde o jogo vai ser testado).

- [x] **Step 2: Guiar o download da Godot**

Mandar a pessoa a https://godotengine.org/download, edição **padrão**
(não ".NET"), versão estável mais recente. Explicar que a Godot não
precisa de instalador: é um arquivo que se descompacta e roda.
- Windows: descompactar numa pasta sem acentos (ex.:
  `C:\Godot\`). O executável para linha de comando é o que termina em
  `_console.exe` (ele mostra as mensagens no terminal).
- macOS: arrastar para Aplicativos; o executável fica em
  `/Applications/Godot.app/Contents/MacOS/Godot`.
- Linux: descompactar e dar permissão de execução (`chmod +x`).

- [x] **Step 3: Registrar o caminho e conferir a versão**

Escrever o caminho em `tools/godot-path.local` (no Windows, no formato
do Git Bash: `/c/Godot/Godot_v4.X-stable_win64_console.exe`). Criar o
`.gitignore` com:

```
# Godot
.godot/
# saída da exportação
build/
# caminho da Godot nesta máquina
tools/godot-path.local
```

Run: `"$(cat tools/godot-path.local)" --version`
Expected: uma linha como `4.X.Y.stable.official.<hash>` (anotar `4.X.Y`).

Run: `git check-ignore tools/godot-path.local`
Expected: imprime `tools/godot-path.local` (fica fora do git).

- [x] **Step 4: Instalar os modelos de exportação (export templates)**

Guiar pelo editor: abrir a Godot, no gerenciador de projetos ir em
**Editor → Gerenciar modelos de exportação → Baixar e instalar**. Avisar
que o download é grande (centenas de MB). Conferir que existem os
arquivos da web sem threads na pasta da versão certa:

| Sistema | Pasta dos modelos |
|---|---|
| Windows | `%APPDATA%\Godot\export_templates\4.X.Y.stable\` |
| macOS | `~/Library/Application Support/Godot/export_templates/4.X.Y.stable/` |
| Linux | `~/.local/share/godot/export_templates/4.X.Y.stable/` |

Expected: a pasta tem `web_nothreads_release.zip` e
`web_nothreads_debug.zip`, e o `4.X.Y` do nome da pasta é igual ao da
saída de `--version`.

- [x] **Step 5: Conferir o Python (para servir o jogo localmente)**

Run: `python3 --version || python --version || py --version`
Expected: `Python 3.x`. Se nenhum existir, guiar a instalação (no
Windows, python.org, marcando "Add python.exe to PATH") ou anotar que a
Tarefa 4 vai usar o botão "Executar no navegador" do editor no lugar do
`tools/serve_web.sh`.

- [x] **Step 6: Registrar o ambiente no `CLAUDE.md`**

Preencher a seção "Ambiente local": sistema operacional, versão da Godot
(`4.X.Y`), navegador, comando do Python que funcionou.

- [x] **Step 7: Commit**

```bash
git add .gitignore CLAUDE.md
git commit -m "chore: registrar ambiente local e ignorar arquivos da Godot"
```

---

### Task 2: Projeto Godot, GUT e testes de guarda da configuração

**Files:**
- Create: `.gitattributes`, `CREDITS.md`
- Create: `game/project.godot`
- Create: `game/addons/gut/` (cópia do pacote oficial)
- Create: `tools/test.sh`
- Test: `game/tests/unit/test_project_config.gd`

**Interfaces:**
- Consumes: `tools/godot-path.local` (Tarefa 1).
- Produces: `tools/test.sh` — sem argumentos; sai com código 0 se todos
  os testes passam e 1 se algum falha. Todas as fases seguintes rodam os
  testes por ele.

- [x] **Step 1: Escrever o teste de guarda (vai falhar: o projeto ainda não existe)**

`game/tests/unit/test_project_config.gd` (`extends GutTest`):

```gdscript
func test_renderer_is_compatibility():
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")
```

- [x] **Step 2: Criar `tools/test.sh`**

Lê o caminho de `tools/godot-path.local` (erro claro em português se o
arquivo não existir), roda a importação e depois o GUT, sempre com o
caminho entre aspas:

```bash
"$GODOT" --headless --path game --import
"$GODOT" --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

O código de saída do script é o do segundo comando (o GUT devolve 0 se
tudo passa, 1 se algo falha).

- [x] **Step 3: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — a Godot reclama que não há `project.godot` em `game/`.

- [x] **Step 4: Criar o projeto e instalar o GUT**

- `game/project.godot` à mão (é texto): `config/name="ascii-rpg"`,
  `config/features` com a versão `4.X` e `"GL Compatibility"`,
  `rendering/renderer/rendering_method="gl_compatibility"` e
  `rendering/renderer/rendering_method.mobile="gl_compatibility"`. A
  cena principal entra na Tarefa 3.
- GUT: na tabela "Version Links" do README de
  https://github.com/bitwes/Gut, pegar a versão cuja coluna "Valid Godot
  Version" bate com a Godot instalada; copiar só a pasta `addons/gut`
  para `game/addons/gut`; habilitar o plugin em `project.godot`
  (`[editor_plugins] enabled=PackedStringArray("res://addons/gut/plugin.cfg")`).
- `.gitattributes`: `* text=auto eol=lf`.
- `CREDITS.md`: tabela "o quê / autor / licença / origem" com Godot
  Engine (MIT) e GUT (MIT, versão usada).

- [x] **Step 5: Rodar os testes**

Run: `tools/test.sh`
Expected: PASS em `test_renderer_is_compatibility`, sem erro de
carregamento do GUT.

- [x] **Step 6: Mostrar para a pessoa**

Pedir que abra a Godot, importe a pasta `game/` no gerenciador de
projetos e confirme que o projeto abre. Explicar em duas frases o que
são "cena" e "nó" (vão aparecer em toda fase).

- [x] **Step 7: Commit**

```bash
git add .gitattributes CREDITS.md game/project.godot game/addons/gut game/tests tools/test.sh
git commit -m "feat: criar projeto Godot com GUT e testes de configuração"
```

---

### Task 3: Cena principal com cubo e contador de FPS

**Files:**
- Create: `game/debug/fps_counter.gd`, `game/debug/fps_counter.tscn`
- Create: `game/main/main.tscn`
- Modify: `game/project.godot` (cena principal, autoload, ação `toggle_fps`)
- Test: `game/tests/unit/test_fps_counter.gd`
- Modify: `game/tests/unit/test_project_config.gd`

**Interfaces:**
- Produces:
  - `class_name FpsCounter extends Label` em `game/debug/fps_counter.gd`
    - `static func format_text(fps: float, frame_ms: float) -> String`
    - `static func format_info(rendering_method: String, version: String) -> String`
  - Autoload **`FpsOverlay`** = `res://debug/fps_counter.tscn`
    (`CanvasLayer` com o `FpsCounter` no canto superior direito, para não
    brigar com a barra de vida que fica em cima à esquerda).
  - Ação do `InputMap` **`toggle_fps`** = tecla **F3**: mostra/esconde o
    contador. Começa visível.

- [x] **Step 1: Escrever o teste que falha**

`game/tests/unit/test_fps_counter.gd`:

```gdscript
func test_format_text_rounds_fps_and_shows_ms():
	assert_eq(FpsCounter.format_text(59.6, 16.78), "60 FPS  16.8 ms")

func test_format_text_low_fps():
	assert_eq(FpsCounter.format_text(9.4, 106.0), "9 FPS  106.0 ms")

func test_format_info():
	assert_eq(FpsCounter.format_info("gl_compatibility", "4.6.2"), "gl_compatibility  Godot 4.6.2")
```

E em `test_project_config.gd`:

```gdscript
func test_main_scene_exists():
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	assert_ne(path, "")
	assert_true(ResourceLoader.exists(path))
```

- [x] **Step 2: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — `FpsCounter` não existe e não há cena principal.

- [x] **Step 3: Implementar `FpsCounter`**

Duas linhas de texto: `format_text` com `Engine.get_frames_per_second()`
e o tempo do último quadro em ms; `format_info` com
`RenderingServer.get_current_rendering_method()` e a versão de
`Engine.get_version_info()` (`"%d.%d.%d"`). Atualiza 4 vezes por segundo,
não a cada quadro. Fonte monoespaçada padrão da Godot por enquanto.
Registrar o autoload e a ação `toggle_fps` (F3) no `project.godot`.

- [x] **Step 4: Criar `game/main/main.tscn`**

Fundo quase preto azulado, um cubo cinza girando devagar, uma
`DirectionalLight3D` fria (luar), câmera **alta na diagonal** (olhando
de cima a ~55° com o cubo no centro). Definir como cena principal.

- [x] **Step 5: Rodar os testes**

Run: `tools/test.sh`
Expected: PASS em todos.

- [x] **Step 6: Commit**

```bash
git add game/debug game/main game/project.godot game/tests/unit
git commit -m "feat: cena inicial com cubo e contador de FPS (F3)"
```

---

### Task 4: Exportar para a web e abrir no navegador

**Files:**
- Create: `game/export_presets.cfg`
- Create: `tools/export_web.sh`, `tools/serve_web.sh`
- Test: `game/tests/unit/test_export_presets.gd`

**Interfaces:**
- Consumes: `tools/godot-path.local`, `tools/test.sh`.
- Produces:
  - Predefinição de exportação chamada exatamente **`Web`**.
  - `tools/export_web.sh` — sem argumentos; gera `build/web/index.html`
    (e os `.wasm`/`.pck` ao lado); sai com erro se a exportação falhar.
  - `tools/serve_web.sh` — sem argumentos; serve `build/web` em
    `http://localhost:8000` até ser interrompido (Ctrl+C).

- [x] **Step 1: Escrever o teste que falha**

`game/tests/unit/test_export_presets.gd` lê `res://export_presets.cfg`
com `ConfigFile`, acha a seção `preset.N` cujo `name` é `"Web"` e afirma:

```gdscript
assert_eq(cfg.get_value(section, "platform"), "Web")
assert_eq(cfg.get_value(section, "export_path"), "../build/web/index.html")
assert_eq(cfg.get_value(section + ".options", "variant/thread_support", null), false)
var exclude: String = cfg.get_value(section, "exclude_filter")
assert_string_contains(exclude, "tests/*")
assert_string_contains(exclude, "addons/gut/*")
```

Mais um teste que falha com mensagem clara se nenhuma predefinição
`Web` existir.

- [x] **Step 2: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — `export_presets.cfg` não existe.

- [x] **Step 3: Criar a predefinição e os scripts**

- `game/export_presets.cfg`: uma predefinição `Web`, plataforma `Web`,
  `runnable=true`, `export_path="../build/web/index.html"` (caminho
  **relativo à pasta do projeto**, não ao terminal),
  `exclude_filter="tests/*, addons/gut/*"`,
  `variant/thread_support=false`, `html/focus_canvas_on_start=true`.
  Se for mais seguro, criar pelo editor (Projeto → Exportar → Adicionar
  → Web) e ajustar o texto depois.
- `tools/export_web.sh`: cria `build/web/` e roda
  `"$GODOT" --headless --path game --export-release "Web" ../build/web/index.html`.
- `tools/serve_web.sh`: usa o primeiro Python que existir (`python3`,
  `python`, `py`) com `-m http.server 8000 --directory build/web`, e
  imprime em português: "Abra http://localhost:8000 no navegador. Para
  parar, Ctrl+C."

- [x] **Step 4: Rodar os testes e exportar**

Run: `tools/test.sh`
Expected: PASS em todos.

Run: `tools/export_web.sh && ls build/web`
Expected: existem `index.html`, `index.wasm`, `index.pck`, `index.js`.

- [x] **Step 5: Teste no navegador — feito pela pessoa**

Rodar `tools/serve_web.sh` em segundo plano e pedir, em português
simples:
1. Abrir **http://localhost:8000** (não abrir o arquivo direto pela
   pasta: não funciona).
2. Ver o cubo girando e o contador no canto superior direito.
3. Apertar **F3**: o contador some e volta.
4. Dizer o número de FPS e o que aparece na segunda linha (deve ser
   `gl_compatibility`).

Expected: a pessoa confirma as quatro coisas. Se a página ficar preta
ou com erro, abrir o console do navegador (F12) e pedir o texto do erro.

- [x] **Step 6: Commit**

```bash
git add game/export_presets.cfg game/tests/unit/test_export_presets.gd tools/export_web.sh tools/serve_web.sh
git commit -m "feat: exportação web single-threaded e scripts de exportar/servir"
```

---

### Task 5: Publicar no itch.io e fechar a fase

Tarefa guiada; a pessoa cria a conta e faz o envio. Se ela preferir
deixar para depois, pular os Steps 1–3, anotar no roteiro e fechar a
fase do mesmo jeito.

**Files:**
- Modify: `CLAUDE.md` (link do itch.io), `docs/superpowers/plans/2026-12-15-00-roteiro.md`

- [ ] **Step 1: Empacotar**

Run: `tools/export_web.sh` e compactar **o conteúdo** de `build/web` (não
a pasta) em `build/ascii-rpg-web.zip`, com `index.html` na raiz do zip.

- [ ] **Step 2: Guiar o envio**

Em https://itch.io: criar conta → "Upload new project" → "Kind of
project: HTML" → enviar o zip → marcar "This file will be played in the
browser" → visibilidade **rascunho ou restrita** (ainda não é público) →
tamanho da janela 1280×720 com opção de tela cheia. A opção
"SharedArrayBuffer support" fica **desmarcada** (a exportação é
single-threaded).

- [ ] **Step 3: Conferir com a pessoa**

Expected: a pessoa abre a página do itch.io e vê o mesmo cubo e
contador. Anotar o link no `CLAUDE.md`.

- [ ] **Step 4: Fechar a fase**

Marcar a Fase 0 como concluída no roteiro, com uma linha de notas
(versão da Godot, FPS informado, link). Contar à pessoa, em linguagem
simples, o que foi feito e o que vem na Fase 1.

- [ ] **Step 5: Commit**

```bash
git add CLAUDE.md docs/superpowers/plans/2026-12-15-00-roteiro.md
git commit -m "docs: concluir Fase 0"
```
