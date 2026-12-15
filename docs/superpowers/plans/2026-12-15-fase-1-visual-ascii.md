# Fase 1 — Protótipo do visual ASCII: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** provar no navegador o visual da seção 5 do design numa cena de
laboratório (pedra, árvore, ruína, grama, lago, fogueira, chuva e um
boneco andando sozinho), comparar as técnicas ASCII (a) e (b) — e a (c)
se for preciso —, escolher uma com números de FPS medidos no computador
da pessoa, e escrever o guia de estilo.

**Architecture:** o conteúdo da cena (`lab_content.tscn`) usa só
materiais comuns da Godot (`StandardMaterial3D` com cor). Cada técnica
ASCII é um nó `AsciiTechnique` que "veste" esse conteúdo quando ligado e
desfaz tudo quando desligado; a cena `lab.tscn` troca de técnica pelas
teclas 0/1/2/3. Grama, água, chuva e brilho são efeitos próprios, fora do
ASCII, marcados por grupo. Valores de estilo (células, paleta) ficam num
único recurso `AsciiStyle`; o atlas de glifos é um PNG gerado por um
script a partir de uma fonte OFL.

**Tech Stack:** Godot 4 (versão da Fase 0), GDScript, shaders Godot
(`spatial` e `canvas_item`), uniformes globais de shader, `MultiMesh`,
`GPUParticles3D`, `SubViewport`, GUT.

**Spec:** [`docs/superpowers/specs/2026-12-15-ascii-souls-design.md`](../specs/2026-12-15-ascii-souls-design.md)
(seções 3, 4, 5, 13 e 14). Depende da
[Fase 0](2026-12-15-fase-0-preparacao.md) concluída.

## Global Constraints

- Tudo da [Fase 0](2026-12-15-fase-0-preparacao.md#global-constraints)
  continua valendo (GDScript, Compatibility, web single-threaded, 60 FPS
  num notebook comum a 1080p, licenças em `CREDITS.md`, português simples
  com a pessoa).
- No Compatibility **não existem**: `CompositorEffect`, buffer de
  normais/rugosidade, SSR, FXAA/TAA, rastro de partículas. **Existem**:
  textura de tela, textura de profundidade, glow do `Environment`,
  `GPUParticles3D`, uniformes globais.
- **Só vale o que se vê no navegador.** O editor pode mostrar diferente;
  todo ponto de controle é feito na exportação web.
- Câmera **alta na diagonal**, seguindo o personagem; a roda do mouse
  aproxima e afasta **só no laboratório**, e os glifos crescem junto com
  a aproximação (como nos vídeos).
- Cena **muito escura** (brilho médio perto de 13%), fundo quase preto
  azulado, tons frios de luar.
- Glifos densos `@ # W M & $ Q` nas partes claras e ralos `. , - ~ '` nas
  escuras; personagens com **células menores** que o cenário.
- Cores: **vermelho-sangue só no jogador**; **laranja só em fogo e
  fontes de luz**; branco para brilhos.
- **Não copiar** o jogo de referência: mesma técnica e o mesmo tipo de
  cenário, mas cena, formas, interface e nomes nossos. Nada de capa
  vermelha idêntica, layouts ou telas dos vídeos.
- Masmorra: só um círculo de luz em volta do personagem.

## Review Focus

- **Tela com escala de 125%/150%/200%** (comum em notebooks): glifos
  ficam minúsculos ou borrados. A célula é definida em pixels lógicos e
  multiplicada pela escala da tela: testes de `AsciiStyle.cell_px_for`
  (Tarefa 2) e pergunta explícita no ponto de controle.
- **Janela redimensionada, tela cheia (F11) ligada/desligada, zoom do
  navegador (Ctrl +/−)**: a grade de células tem que se refazer sem
  esticar. Teste de `AsciiPostTechnique.cell_grid_size` (Tarefa 3) e
  passo manual nos pontos de controle.
- **Personagem atrás da árvore, dentro da grama e dentro da água**: a
  ordem de profundidade entre o ASCII e os efeitos fora do ASCII é onde
  as técnicas mais quebram. O caminho do boneco passa pelos três de
  propósito (Tarefa 2) e o ponto de controle pergunta cada um.
- **Câmera andando**: glifos "nadando" ou piscando. Experimento de
  "encaixar a câmera na grade" (tecla K) nas Tarefas 3 e 4 e pergunta no
  ponto de controle.
- **Computador mais fraco que o da pessoa**: tudo pesado tem nível
  ajustável (densidade da grama, chuva liga/desliga) e o FPS é medido em
  cada nível (Tarefa 9).

---

## Estrutura de arquivos

```
game/ascii/fonts/JetBrainsMono-Bold.ttf, OFL.txt   fonte (OFL-1.1)
game/ascii/glyphs/glyph_atlas.png                    atlas gerado (uma linha de glifos)
game/ascii/glyphs/glyph_ramp.tres                    GlyphRamp: ordem dos glifos e cobertura
game/ascii/glyphs/splash.png                         textura do respingo "(o)"
game/ascii/glyph_ramp.gd                             class_name GlyphRamp
game/ascii/ascii_style.gd, ascii_style.tres          class_name AsciiStyle: células e paleta
game/ascii/ascii_technique.gd                        class_name AsciiTechnique (base)
game/ascii/post/                                     técnica (a): pós-processamento
game/ascii/object/                                   técnica (b): material por objeto
game/ascii/hybrid/                                   técnica (c): só se o ponto de controle pedir
game/dev/build_glyph_atlas.gd                        gera atlas, rampa e respingo (roda com janela)
game/lab/lab.tscn, lab.gd                            laboratório: troca de técnica e legenda
game/lab/lab_content.tscn                            o mundo de teste
game/lab/lab_walker.gd                               class_name LabWalker: boneco no caminho
game/lab/lab_camera.gd                               class_name LabCamera: câmera alta + zoom
game/world/grass/                                    grama: grass_field.gd, grass.gdshader, brilhos
game/world/water/                                    água: water.gd, water.gdshader, water_reflection.gd, ripple_sources.gd
game/world/weather/rain.tscn                         chuva e respingos
game/world/fx/fire.tscn                              fogueira: luz, halo, brasas
game/tests/unit/test_glyph_ramp.gd, test_ascii_style.gd, test_ascii_post.gd,
  test_ascii_materializer.gd, test_ascii_lighting.gd, test_grass_field.gd,
  test_ripple_sources.gd, test_water_reflection.gd
docs/decisoes/0001-tecnica-ascii.md                  registro da decisão
docs/estilo/guia-de-estilo.md                        guia de estilo
```

**Convenções que todas as tarefas usam** (registrar em `project.godot`):

| Tipo | Nome | Uso |
|---|---|---|
| Camada de render 1 | `solids` | tudo que vira ASCII |
| Camada de render 2 | `fx` | grama, água, partículas, halos (fora do ASCII) |
| Camada de render 3 | `reflection_only` | coisas que só o reflexo da água vê (ex.: lua) |
| Grupo | `ascii_character` | personagens (célula menor); vale para os filhos |
| Grupo | `ascii_skip` | nunca converter para ASCII; vale para os filhos |
| Grupo | `ascii_light` | `OmniLight3D` que a técnica (b) considera |
| Grupo | `ascii_moon` | a `DirectionalLight3D` do luar |
| Uniforme global | `player_position` (vec3) | grama abre caminho, anéis na água |
| Uniformes globais | `ascii_glyph_atlas` (sampler2D), `ascii_glyph_count` (float) | atlas para todos os shaders |
| Ações (`lab_` = só laboratório) | `lab_raw` (0), `lab_technique_a` (1), `lab_technique_b` (2), `lab_technique_c` (3), `lab_grass_density` (G), `lab_rain` (R), `lab_dungeon` (L), `lab_snap` (K), `lab_cell_smaller` ([), `lab_cell_bigger` (]), `lab_zoom_in`/`lab_zoom_out` (roda do mouse) | |

---

### Task 1: Atlas de glifos a partir de uma fonte livre

**Files:**
- Create: `game/ascii/fonts/JetBrainsMono-Bold.ttf`, `game/ascii/fonts/OFL.txt`
- Create: `game/ascii/glyph_ramp.gd`
- Create: `game/dev/build_glyph_atlas.gd`
- Create (gerados): `game/ascii/glyphs/glyph_atlas.png`, `glyph_ramp.tres`, `splash.png`
- Modify: `game/export_presets.cfg` (`exclude_filter` ganha `dev/*`), `game/tests/unit/test_export_presets.gd`, `CREDITS.md`
- Test: `game/tests/unit/test_glyph_ramp.gd`

**Interfaces:**
- Produces:
  - `class_name GlyphRamp extends Resource` com `@export var glyphs: String`
    (do mais ralo ao mais denso, começa com espaço),
    `@export var coverage: PackedFloat32Array` (fração de pixels
    pintados de cada glifo, mesma ordem), `@export var cell_px: Vector2i`
    (tamanho de cada glifo no atlas), `@export var atlas: Texture2D`;
    `func glyph_count() -> int`; `func index_of(ch: String) -> int`
    (−1 se não existe).
  - Atlas: uma única linha, `glyph_count() * cell_px.x` de largura e
    `cell_px.y` de altura, glifo branco sobre transparente.
    `cell_px = Vector2i(32, 48)`.

- [x] **Step 1: Baixar a fonte**

JetBrains Mono **Bold** (OFL-1.1) do repositório oficial
`JetBrains/JetBrainsMono` (pasta `fonts/ttf/`), com o `OFL.txt`.
Registrar em `CREDITS.md`.

- [x] **Step 2: Escrever o teste que falha**

`game/tests/unit/test_glyph_ramp.gd` carrega
`res://ascii/glyphs/glyph_ramp.tres` em `var ramp: GlyphRamp` no
`before_all()`:

```gdscript
func test_starts_with_empty_space():
	assert_eq(ramp.glyphs[0], " ")
	assert_eq(ramp.coverage[0], 0.0)

func test_sorted_from_sparse_to_dense():
	for i in range(1, ramp.coverage.size()):
		assert_true(ramp.coverage[i] >= ramp.coverage[i - 1], "glifo %d fora de ordem" % i)

func test_has_the_reference_glyphs():
	for ch in "@#WM&$Q.,-~'/\\()=":
		assert_true(ramp.index_of(ch) >= 0, "falta o glifo " + ch)
	assert_eq(ramp.index_of("Z"), -1)

func test_atlas_size_matches_cells():
	assert_eq(ramp.glyphs.length(), ramp.coverage.size())
	assert_eq(ramp.atlas.get_width(), ramp.glyph_count() * ramp.cell_px.x)
	assert_eq(ramp.atlas.get_height(), ramp.cell_px.y)
```

E em `test_export_presets.gd`: `assert_string_contains(exclude, "dev/*")`.

- [x] **Step 3: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — o `.tres` não existe e o filtro não tem `dev/*`.

- [x] **Step 4: Implementar `GlyphRamp` e o gerador**

`game/dev/build_glyph_atlas.gd` (`extends SceneTree`) desenha cada
glifo do conjunto candidato
`" .,'-~:;=+*!/\\|()<>oxQ&$#WM@%"` numa `SubViewport` transparente
com a fonte, espera um quadro, mede a cobertura (média do alfa), ordena
do menor para o maior, grava `glyph_atlas.png` e `glyph_ramp.tres`, e
grava `splash.png` com o texto `(o)`. Depois sai. Precisa de janela
(não usar `--headless`, que não desenha nada):

Run: `"$(cat tools/godot-path.local)" --path game -s res://dev/build_glyph_atlas.gd`
Expected: uma janela pisca e fecha; os três arquivos aparecem em
`game/ascii/glyphs/`.

Acrescentar `dev/*` ao `exclude_filter` da predefinição `Web`.

- [x] **Step 5: Rodar os testes**

Run: `tools/test.sh`
Expected: PASS em todos.

- [x] **Step 6: Commit**

```bash
git add CREDITS.md game/ascii game/dev game/export_presets.cfg game/tests/unit
git commit -m "feat: atlas de glifos gerado a partir de fonte OFL"
```

---

### Task 2: Cena de laboratório (conteúdo, boneco, câmera, estilo)

**Files:**
- Create: `game/ascii/ascii_style.gd`, `game/ascii/ascii_style.tres`
- Create: `game/ascii/ascii_technique.gd`
- Create: `game/lab/lab.tscn`, `lab.gd`, `lab_content.tscn`, `lab_walker.gd`, `lab_camera.gd`
- Modify: `game/project.godot` (camadas, uniformes globais, ações `lab_*`, cena principal = `res://lab/lab.tscn`)
- Test: `game/tests/unit/test_ascii_style.gd`

**Interfaces:**
- Consumes: `GlyphRamp` (Tarefa 1).
- Produces:
  - `class_name AsciiStyle extends Resource`:
    - `@export var scenery_cell_px := Vector2(8, 12)`,
      `@export var character_cell_px := Vector2(6, 9)` (pixels lógicos a
      1080p; valores iniciais, o final vai para o guia de estilo);
    - paleta inicial: `background #05070b`, `moon #8fa3b8`,
      `ambient #10161c`, `player #8a0b0b`, `fire #ff7a1a`,
      `highlight #e8f0ff`, `water #1c3550`, `grass #2f5d34`
      (`@export var` do tipo `Color`, um por cor);
    - `@export var glyph_ramp: GlyphRamp`;
    - `static func cell_px_for(base: Vector2, screen_scale: float, zoom: float) -> Vector2`
      — `base * screen_scale * zoom`, arredondado, nunca menor que 2 px
      em cada eixo.
  - `class_name AsciiTechnique extends Node` (base; as técnicas herdam):
    - `func activate(content: Node3D, camera: Camera3D, style: AsciiStyle) -> void`
    - `func deactivate() -> void` — desfaz tudo o que `activate` fez
    - `func update_cells(scenery_px: Vector2, character_px: Vector2) -> void`
  - `class_name LabWalker extends PathFollow3D`: anda sozinho no
    `Path3D` (`@export var speed_mps := 2.0`); escreve
    `player_position` a cada quadro; `var in_water: bool` (ligado por
    uma `Area3D` do lago); sinal `stepped_in_water(position: Vector3)` a
    cada 0,5 m andados dentro da água.
  - `class_name LabCamera extends Camera3D`: segue um alvo com
    inclinação de 55°, giro de 45°, distância 14 m, FOV 40°;
    `var zoom := 1.0` entre 0,75 e 2,0 (roda do mouse; maior = mais
    perto); sinal `zoom_changed(zoom: float)`; `var snap_to_cells := false`.

- [x] **Step 1: Escrever o teste que falha**

`game/tests/unit/test_ascii_style.gd`:

```gdscript
func test_cell_at_1080p_no_zoom():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.0, 1.0), Vector2(8, 12))

func test_cell_scales_with_hidpi():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 2.0, 1.0), Vector2(16, 24))
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.5, 1.0), Vector2(12, 18))

func test_cell_grows_with_zoom():
	assert_eq(AsciiStyle.cell_px_for(Vector2(8, 12), 1.0, 2.0), Vector2(16, 24))

func test_cell_never_below_two_pixels():
	assert_eq(AsciiStyle.cell_px_for(Vector2(1, 1), 1.0, 0.75), Vector2(2, 2))
```

- [x] **Step 2: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — `AsciiStyle` não existe.

- [x] **Step 3: Implementar estilo, base de técnica, boneco e câmera**

Como nas Interfaces. A escala de tela vem de
`DisplayServer.screen_get_scale()`; conferir no navegador se ela reflete
o `devicePixelRatio` (se não refletir, usar
`get_window().content_scale_factor` e anotar no guia de estilo).

- [x] **Step 4: Montar `lab_content.tscn` (só formas simples e `StandardMaterial3D` com cor)**

Chão 40×40 m escuro; 6 pedras; 2 árvores (tronco + copas); 3 pedaços
de muro em ruína; um lago de ~8 m de diâmetro (por enquanto um plano
azul-escuro em `ascii_skip`, camada `fx`); uma fogueira (por enquanto
uma `OmniLight3D` laranja em `ascii_light`); a `DirectionalLight3D` do
luar fria e fraca em `ascii_moon`; um `WorldEnvironment` com fundo
`background` e ambiente baixo. Um `Path3D` em laço de ~30 m que passa
**por trás de uma árvore** (vista da câmera), **pela área onde vai ficar
a grama** e **pela beira do lago**. O boneco: cápsula cinza-escura +
uma faixa vermelho-sangue (`player`) nas costas, em `ascii_character`.
Formas próprias, não copiadas dos vídeos.

- [x] **Step 5: Montar `lab.tscn`**

Instancia o conteúdo, a câmera seguindo o boneco e as técnicas como
filhos (por enquanto nenhuma; a tecla 0 é "3D puro"). Legenda pequena
no canto inferior direito: técnica atual, densidade da grama, chuva,
masmorra, células em px. `[`/`]` mudam `scenery_cell_px` em 1 px (e a
célula de personagem na mesma proporção) e chamam `update_cells` da
técnica ativa; o mesmo acontece quando muda o zoom ou a escala da tela.
Registrar em `project.godot` as camadas, os grupos e os uniformes
globais da tabela de convenções; ao iniciar, o laboratório preenche
`ascii_glyph_atlas` e `ascii_glyph_count` com a rampa do `AsciiStyle`.
Definir `res://lab/lab.tscn` como cena principal.

- [x] **Step 6: Rodar os testes e exportar**

Run: `tools/test.sh && tools/export_web.sh`
Expected: PASS; exportação sem erro.

- [x] **Step 7: Commit**

```bash
git add game/ascii game/lab game/project.godot game/tests/unit
git commit -m "feat: cena de laboratório com boneco, câmera alta e estilo"
```

---

### Task 3: Técnica (a) — pós-processamento em tela

**Files:**
- Create: `game/ascii/post/ascii_post_technique.gd`, `ascii_post.gdshader`
- Modify: `game/lab/lab.tscn` (tecla 1)
- Test: `game/tests/unit/test_ascii_post.gd`

**Interfaces:**
- Consumes: `AsciiTechnique`, `AsciiStyle`, `GlyphRamp`, camadas `solids`/`fx`.
- Produces: `class_name AsciiPostTechnique extends AsciiTechnique`;
  `static func cell_grid_size(window_px: Vector2i, cell_px: Vector2) -> Vector2i`
  (quantas células cabem, arredondando para cima).

- [x] **Step 1: Escrever o teste que falha**

```gdscript
func test_grid_at_1080p():
	assert_eq(AsciiPostTechnique.cell_grid_size(Vector2i(1920, 1080), Vector2(8, 12)), Vector2i(240, 90))

func test_grid_rounds_up_partial_cells():
	assert_eq(AsciiPostTechnique.cell_grid_size(Vector2i(1366, 768), Vector2(8, 12)), Vector2i(171, 64))
```

- [x] **Step 2: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — `AsciiPostTechnique` não existe.

- [x] **Step 3: Implementar**

Ao ativar: uma `SubViewport` do tamanho da **grade de células** (um
pixel por célula, o que também deixa o 3D barato), com uma câmera que
copia a câmera principal a cada quadro e só vê a camada `solids`; a
câmera principal passa a ver só a camada `fx`. Um `TextureRect` em tela
cheia com `ascii_post.gdshader` lê, para cada célula, a cor da
`SubViewport`, converte brilho em índice da rampa, desenha o glifo do
atlas tingido com a cor da célula sobre o fundo `background`. Refazer a
grade quando a janela mudar de tamanho. Ao desativar: devolver as
máscaras de câmera e apagar o que foi criado.
Limitações esperadas, para observar (não resolver à força): um só
tamanho de célula (personagem igual ao cenário) e efeitos `fx` sem
saber o que está na frente deles.

- [x] **Step 4: Experimento de encaixe (tecla K)**

Com `LabCamera.snap_to_cells` ligado, a posição da câmera anda em passos
de uma célula no plano da tela. Só para comparar no ponto de controle.

- [x] **Step 5: Rodar os testes, exportar e olhar**

Run: `tools/test.sh && tools/export_web.sh`
Expected: PASS; exportação sem erro.

- [x] **Step 6: Commit**

```bash
git add game/ascii/post game/lab game/tests/unit/test_ascii_post.gd
git commit -m "feat: técnica ASCII (a) por pós-processamento"
```

---

### Task 4: Técnica (b) — material ASCII por objeto, e ponto de controle 1

**Files:**
- Create: `game/ascii/object/ascii_object_technique.gd`, `ascii_object.gdshader`, `ascii_materializer.gd`, `ascii_lighting.gd`
- Modify: `game/lab/lab.tscn` (tecla 2), `game/project.godot` (uniformes globais de luz)
- Test: `game/tests/unit/test_ascii_materializer.gd`, `game/tests/unit/test_ascii_lighting.gd`

**Interfaces:**
- Consumes: `AsciiTechnique`, `AsciiStyle`, `GlyphRamp`, grupos.
- Produces:
  - `class_name AsciiMaterializer extends RefCounted`:
    - `const SHADER := preload("res://ascii/object/ascii_object.gdshader")`
    - `static func apply(root: Node, scenery_cell_px: Vector2, character_cell_px: Vector2) -> int`
      — troca cada material comum de `root` e descendentes por um
      `ShaderMaterial` com `SHADER`, copiando `albedo` (cor) e
      `albedo_texture` (se houver), com `cell_px` do cenário ou do
      personagem; guarda o original no metadado
      `ascii_original_material`; pula `ascii_skip`; devolve quantos
      trocou. Cobre `material_override` e materiais de superfície
      (`set_surface_override_material`).
    - `static func revert(root: Node) -> void` — devolve os originais.
  - `class_name AsciiLighting extends Node`: a cada quadro escreve
    `ascii_moon_dir`, `ascii_moon_color`, `ascii_ambient`, e para até 4
    luzes de `ascii_light` mais próximas da câmera
    `ascii_light_0..3` (vec4: posição + alcance) e
    `ascii_light_color_0..3` (vec4: cor + energia; energia 0 = desligada).
    `const MAX_LIGHTS := 4`;
    `static func pick_nearest(positions: PackedVector3Array, origin: Vector3, max_count: int) -> PackedInt32Array`.
  - `class_name AsciiObjectTechnique extends AsciiTechnique` — liga
    `AsciiMaterializer` + `AsciiLighting`; ao desativar, `revert`.

- [x] **Step 1: Escrever os testes que falham**

`test_ascii_materializer.gd` (monta nós na mão, sem renderizar; usar
`autofree()` do GUT; `_mesh_with_color(c)` = `MeshInstance3D` com
`BoxMesh` e `material_override` = `StandardMaterial3D` de cor `c`):

```gdscript
func test_converts_plain_material_keeping_color():
	var mesh := _mesh_with_color(Color(0.5, 0.4, 0.3))
	assert_eq(AsciiMaterializer.apply(mesh, Vector2(8, 12), Vector2(6, 9)), 1)
	var mat: ShaderMaterial = mesh.material_override
	assert_eq(mat.shader, AsciiMaterializer.SHADER)
	assert_eq(mat.get_shader_parameter("albedo"), Color(0.5, 0.4, 0.3))
	assert_eq(mat.get_shader_parameter("cell_px"), Vector2(8, 12))

func test_character_children_get_small_cells():
	var hero := Node3D.new(); hero.add_to_group("ascii_character")
	var body := _mesh_with_color(Color.GRAY); hero.add_child(body)
	AsciiMaterializer.apply(hero, Vector2(8, 12), Vector2(6, 9))
	assert_eq(body.material_override.get_shader_parameter("cell_px"), Vector2(6, 9))

func test_skip_group_is_left_alone():
	var water := _mesh_with_color(Color.BLUE); water.add_to_group("ascii_skip")
	var original = water.material_override
	assert_eq(AsciiMaterializer.apply(water, Vector2(8, 12), Vector2(6, 9)), 0)
	assert_eq(water.material_override, original)

func test_surface_materials_are_converted_too():
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.GREEN
	box.material = mat
	mesh.mesh = box
	assert_eq(AsciiMaterializer.apply(mesh, Vector2(8, 12), Vector2(6, 9)), 1)
	assert_true(mesh.get_surface_override_material(0) is ShaderMaterial)
	assert_eq(box.material, mat)  # o recurso da malha não é alterado

func test_revert_restores_original():
	var mesh := _mesh_with_color(Color.RED)
	var original = mesh.material_override
	AsciiMaterializer.apply(mesh, Vector2(8, 12), Vector2(6, 9))
	AsciiMaterializer.revert(mesh)
	assert_eq(mesh.material_override, original)
```

`test_ascii_lighting.gd`:

```gdscript
func test_pick_nearest_sorted_and_capped():
	var p := PackedVector3Array([Vector3(10,0,0), Vector3(1,0,0), Vector3(5,0,0), Vector3(20,0,0), Vector3(2,0,0)])
	assert_eq(AsciiLighting.pick_nearest(p, Vector3.ZERO, 4), PackedInt32Array([1, 4, 2, 0]))

func test_pick_nearest_with_fewer_lights():
	assert_eq(AsciiLighting.pick_nearest(PackedVector3Array([Vector3(3,0,0)]), Vector3.ZERO, 4), PackedInt32Array([0]))
```

- [x] **Step 2: Rodar e ver falhar**

Run: `tools/test.sh`
Expected: FAIL — as classes não existem.

(Se no modo headless a `BoxMesh` aparecer sem superfícies, montar esse
teste com uma `ArrayMesh` de uma superfície feita por `SurfaceTool`.)

- [x] **Step 3: Implementar**

`ascii_object.gdshader` (`spatial`, `unshaded`): ilumina no próprio
shader (luar + ambiente + até 4 luzes dos uniformes globais), converte o
brilho em índice da rampa, e escolhe o glifo pela posição na tela
quantizada em células de `cell_px` (`FRAGCOORD`); a cor do glifo é a
cor iluminada; fora do traço do glifo, `background`. Experimento de
encaixe (K) também aqui.

- [x] **Step 4: Rodar os testes e exportar**

Run: `tools/test.sh && tools/export_web.sh`
Expected: PASS; exportação sem erro.

- [x] **Step 5: Ponto de controle 1 — a pessoa compara (a) e (b) no navegador**

Servir (`tools/serve_web.sh`) e pedir, em português simples, com a
janela em tela cheia (F11):
1. Tecla **1**, depois tecla **2**: qual parece mais com os vídeos?
2. O boneco some direito atrás da árvore nas duas?
3. Quando a câmera anda, os caracteres "nadam" ou piscam? E com **K**?
4. A letra (fonte) combina? Os caracteres estão grandes ou pequenos
   demais? (testar `[` e `]`)
5. Qual o FPS em cada uma?
6. A escala da tela do computador é 100%, 125%, 150%…?
7. Aperte **F11** de novo (sai da tela cheia): a imagem se ajusta sem
   esticar?

Registrar as respostas (rascunho de `docs/decisoes/0001-tecnica-ascii.md`).
Decidir com a pessoa: seguir só com uma técnica, com as duas, ou
construir a (c) (Tarefa 5). **As Tarefas 6–8 são feitas só para as
técnicas que sobreviverem.**

- [x] **Step 6: Commit**

```bash
git add game/ascii/object game/lab game/project.godot game/tests/unit docs/decisoes
git commit -m "feat: técnica ASCII (b) por material e primeiras impressões"
```

---

### Task 5: Técnica (c) — híbrido (só se o ponto de controle 1 pedir)

**Pulada em 2026-12-15: a técnica (b) atendeu.**

Pular se uma técnica já atendeu. Fazer se, por exemplo, (a) ganhou no
visual do cenário mas falhou nos personagens (célula única).

**Files:**
- Create: `game/ascii/hybrid/ascii_hybrid_technique.gd`
- Modify: `game/lab/lab.tscn` (tecla 3)

**Interfaces:**
- Consumes: `AsciiPostTechnique`, `AsciiMaterializer`.
- Produces: `class_name AsciiHybridTechnique extends AsciiTechnique` —
  cenário pela (a); nós de `ascii_character` pela (b), com célula menor
  e escondidos corretamente atrás do cenário.

- [ ] **Step 1: Implementar** reaproveitando as duas classes, sem
  duplicar shader.
- [ ] **Step 2: Rodar os testes e exportar** — `tools/test.sh && tools/export_web.sh`, Expected: PASS.
- [ ] **Step 3: Mostrar à pessoa** as mesmas perguntas do ponto de controle 1, com a tecla 3.
- [ ] **Step 4: Commit** — `git commit -m "feat: técnica ASCII (c) híbrida"`.

---

### Task 6: Grama de fiapos com vento e brilhos

**Files:**
- Create: `game/world/grass/grass_field.gd`, `grass.gdshader`, `grass_field.tscn`
- Modify: `game/lab/lab_content.tscn` (área de grama no caminho), `game/lab/lab.gd` (tecla G)
- Test: `game/tests/unit/test_grass_field.gd`

**Interfaces:**
- Consumes: `player_position` (global), camada `fx`, grupo `ascii_skip`.
- Produces: `class_name GrassField extends MultiMeshInstance3D`:
  - `const DENSITY_PER_M2 := [0, 20, 60, 150]` (nível 0 = desligada)
  - `@export var size_m := Vector2(16, 16)`, `var level := 2`
  - `static func blade_count(area_m2: float, level: int) -> int`
    (nível fora de 0–3 é limitado a 0–3)
  - `func set_level(level: int) -> void` (refaz as instâncias)

- [x] **Step 1: Escrever o teste que falha**

```gdscript
func test_blade_count_per_level():
	assert_eq(GrassField.blade_count(100.0, 0), 0)
	assert_eq(GrassField.blade_count(100.0, 2), 6000)
	assert_eq(GrassField.blade_count(100.0, 3), 15000)

func test_level_is_clamped():
	assert_eq(GrassField.blade_count(100.0, 9), 15000)
	assert_eq(GrassField.blade_count(100.0, -1), 0)
```

- [x] **Step 2: Rodar e ver falhar** — `tools/test.sh`, Expected: FAIL (`GrassField` não existe).

- [x] **Step 3: Implementar**

Cada fiapo é uma malha de **linhas** (2–3 segmentos, ~0,4 m, verde
`grass` com variação); se ficar fino demais em tela com escala alta,
trocar por um triângulo bem fino e anotar. Shader: balanço de vento
(tempo + ruído pela posição) e o fiapo se dobra para longe de
`player_position` num raio de ~1 m. Pontinhos brancos brilhando no meio
(`GPUParticles3D` pequenas e esparsas; se não aparecerem no navegador,
converter para `CPUParticles3D` pelo menu do editor). Tudo em
`ascii_skip`, camada `fx`. Tecla G percorre os níveis 0→1→2→3→0.

- [x] **Step 4: Rodar os testes e exportar** — `tools/test.sh && tools/export_web.sh`, Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add game/world/grass game/lab game/tests/unit/test_grass_field.gd
git commit -m "feat: grama de fiapos com vento, reação ao boneco e brilhos"
```

---

### Task 7: Água com glifos de ondulação, reflexo e anéis

**Files:**
- Create: `game/world/water/water.gd`, `water.gdshader`, `water_reflection.gd`, `ripple_sources.gd`, `water.tscn`
- Modify: `game/lab/lab_content.tscn` (troca o plano do lago por `water.tscn`; uma "lua" na camada `reflection_only`)
- Test: `game/tests/unit/test_ripple_sources.gd`, `game/tests/unit/test_water_reflection.gd`

**Interfaces:**
- Consumes: `LabWalker.stepped_in_water`, `GlyphRamp.index_of`, uniformes globais do atlas.
- Produces:
  - `class_name RippleSources extends RefCounted`:
    `const MAX_RIPPLES := 8`; `func add(position_xz: Vector2, start_time: float) -> void`
    (quando cheio, substitui o mais antigo);
    `func to_uniform() -> PackedVector3Array` — sempre 8 itens
    `(x, z, start_time)`; vaga nunca usada = `(0, 0, -1000)`.
  - `class_name WaterReflection extends Node3D`: `SubViewport` com 1/4 da
    resolução da janela e uma câmera espelhada que não vê a camada `fx`;
    `static func mirror_transform(camera_xform: Transform3D, plane_y: float) -> Transform3D`.
  - `water.gd`: atualiza `ripple_time` (segundos desde o início, mesmo
    relógio do `add`), `ripples` e `reflection_texture` do material.

- [x] **Step 1: Escrever os testes que falham**

```gdscript
# test_ripple_sources.gd
func test_unused_slots_are_far_in_the_past():
	var r := RippleSources.new()
	r.add(Vector2(1, 2), 5.0)
	var u := r.to_uniform()
	assert_eq(u.size(), 8)
	assert_eq(u[0], Vector3(1, 2, 5.0))
	assert_eq(u[7], Vector3(0, 0, -1000.0))

func test_oldest_is_replaced_when_full():
	var r := RippleSources.new()
	for i in 10:
		r.add(Vector2(i, 0), float(i))
	var times := []
	for v in r.to_uniform():
		times.append(v.z)
	times.sort()
	assert_eq(times, [2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0])

# test_water_reflection.gd
func test_mirror_flips_height_and_keeps_rotation_valid():
	var cam := Transform3D.IDENTITY.translated(Vector3(0, 10, 5)).looking_at(Vector3.ZERO)
	var m := WaterReflection.mirror_transform(cam, 0.0)
	assert_almost_eq(m.origin, Vector3(0, -10, 5), Vector3.ONE * 0.001)
	var f := -cam.basis.z
	assert_almost_eq(-m.basis.z, Vector3(f.x, -f.y, f.z), Vector3.ONE * 0.001)
	assert_almost_eq(m.basis.determinant(), 1.0, 0.001)
```

- [x] **Step 2: Rodar e ver falhar** — `tools/test.sh`, Expected: FAIL (classes não existem).

- [x] **Step 3: Implementar**

`water.gdshader` (`spatial`, `unshaded`, em `ascii_skip`, camada `fx`):
fundo azul `water`; por célula do cenário, um glifo de ondulação entre
`~ / \ ( ) = -` (índices vindos de `GlyphRamp.index_of`) escolhido por
uma onda que anda com o tempo; reflexo lido de `reflection_texture`
pela posição na tela, espelhado e levemente torto pela onda; anéis
concêntricos em volta de cada item de `ripples` que crescem e somem em
~2 s.

- [x] **Step 4: Rodar os testes e exportar** — `tools/test.sh && tools/export_web.sh`, Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add game/world/water game/lab game/tests/unit
git commit -m "feat: água com ondulação em glifos, reflexo e anéis"
```

---

### Task 8: Chuva, fogueira com brilho e modo masmorra

**Files:**
- Create: `game/world/weather/rain.tscn`, `game/world/fx/fire.tscn`
- Modify: `game/lab/lab_content.tscn`, `game/lab/lab.gd` (teclas R e L)

**Interfaces:**
- Consumes: `splash.png` (Tarefa 1), grupos e camadas.
- Produces: `rain.tscn` (raiz com `func set_enabled(on: bool) -> void`),
  `fire.tscn` (luz laranja que tremula em `ascii_light`, halo aditivo e
  brasas em `ascii_skip`/`fx`).

Só efeitos visuais, sem lógica para testar automaticamente; a prova é o
navegador.

- [x] **Step 1: Chuva** — riscos finos na diagonal (`GPUParticles3D` que
  acompanha a câmera) e respingos `(o)` no chão com `splash.png`. Tecla
  R liga/desliga. (Relâmpago e raio ficam para a Fase 12.)
- [x] **Step 2: Fogueira** — `OmniLight3D` laranja `fire` tremulando,
  halo aditivo (billboard sem sombreamento) e brasas laranja subindo.
  Testar também o glow do `WorldEnvironment` e deixar o que ficar melhor
  no navegador.
- [x] **Step 3: Masmorra** — tecla L apaga luar e ambiente e liga uma
  `OmniLight3D` de ~6 m presa ao boneco (`ascii_light`): só um círculo
  de luz em volta dele.
- [x] **Step 4: Rodar os testes e exportar** — `tools/test.sh && tools/export_web.sh`, Expected: PASS.
- [x] **Step 5: Commit**

```bash
git add game/world game/lab
git commit -m "feat: chuva, fogueira com brilho e modo masmorra"
```

---

### Task 9: Ponto de controle 2 — medir, decidir e escrever o guia de estilo

**Files:**
- Create: `docs/decisoes/0001-tecnica-ascii.md`, `docs/estilo/guia-de-estilo.md`
- Modify: `game/ascii/ascii_style.tres` (valores finais), `CLAUDE.md`,
  `docs/superpowers/plans/2026-12-15-00-roteiro.md`
- Delete: as pastas das técnicas que perderam (ficam no histórico do git)

- [x] **Step 1: Medição com a pessoa no navegador**

Exportar, servir, tela cheia, 1080p. Para cada técnica que sobreviveu,
esperar 10 s parado em cada situação e anotar o FPS:

| Situação | Como |
|---|---|
| Normal | grama nível 2, chuva desligada |
| Pesada | grama nível 3, chuva ligada |
| Masmorra | tecla L |

Perguntar também: processador/placa de vídeo do computador (ou modelo
do notebook) e navegador. Rever as perguntas do ponto de controle 1 e
mais: a grama parece grama? a água parece água, com reflexo e anéis? a
chuva e o fogo ficaram bons? o brilho geral está escuro como nos
vídeos?

- [x] **Step 2: Escrever `docs/decisoes/0001-tecnica-ascii.md`**

Contexto (seção 5.3 do design), opções testadas, tabela de FPS,
respostas da pessoa, **decisão**, e consequências para o resto do
projeto (ex.: "toda peça usa `StandardMaterial3D` com cor; o
`AsciiMaterializer` converte ao carregar a área").

- [x] **Step 3: Escrever `docs/estilo/guia-de-estilo.md`**

Paleta final (hex de cada cor), rampa de glifos (a string), tamanhos de
célula (cenário e personagem, em px lógicos a 1080p), fonte e licença,
camadas, grupos e uniformes globais, como gerar o atlas de novo, regras
de cor (vermelho só jogador, laranja só fogo/luz, branco para brilho), o
nível de grama padrão, e um parágrafo simples de **"como fazer uma peça
nova ficar certa"** (para a montagem de mapas da Fase 7).

- [x] **Step 4: Limpar**

Apagar o código das técnicas descartadas e suas teclas no laboratório.
O laboratório fica como "vitrine" do visual, útil para conferir que nada
quebrou nas próximas fases.

Run: `tools/test.sh && tools/export_web.sh`
Expected: PASS; exportação sem erro; o laboratório abre na técnica
escolhida.

- [x] **Step 5: Fechar a fase**

Atualizar `CLAUDE.md` (técnica escolhida em uma linha + link para o guia
de estilo) e marcar a Fase 1 como concluída no roteiro, com os números
de FPS. Contar à pessoa o que foi decidido e o que vem na Fase 2.

- [x] **Step 6: Commit**

```bash
git add -A docs game CLAUDE.md
git commit -m "docs: decisão da técnica ASCII e guia de estilo; conclui Fase 1"
```
