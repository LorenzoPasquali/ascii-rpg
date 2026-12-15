# 0001 — Técnica ASCII

> **Situação: decidida em 2026-12-15: técnica (b), material por objeto.**

## Contexto

O mundo 3D precisa virar caracteres. O design (seção 5.3) pede para testar
as técnicas num protótipo antes de escolher. As duas foram
construídas e comparadas no laboratório.

- **(a) Pós-processamento**: a cena é desenhada numa imagem minúscula (um
  pixel por caractere) e cada pixel vira um caractere na tela.
- **(b) Material por objeto**: cada objeto já se desenha com caracteres.

## O que já se sabe (observado pelo Claude em capturas do Chrome)

| | (a) pós-processamento | (b) material por objeto |
|---|---|---|
| Tamanho da letra | um só para tudo | personagem com letras menores |
| Boneco na grama | **errado**: a grama de trás aparece na frente dele, e na frente de pedras e muros | certo |
| Boneco dentro do lago | **errado**: a água cobre o que deveria estar na frente dela | certo |
| Contorno dos objetos | letras inteiras, borda "em degraus" | borda reta, que às vezes corta letras |
| Sombras no chão | tem (as da Godot) | **não tem** ainda; dá para acrescentar uma simples |
| Chuva, fogo, masmorra | funcionam; podem aparecer na frente de sólidos | funcionam |
| Peça nova no editor | funciona sozinha | funciona sozinha, se usar o material comum da Godot (`StandardMaterial3D`) |

Velocidade, com o limite de 60 desligado (Chrome automático sem janela,
Intel integrada, 1920x1080, uma medida de 5 s enquanto o boneco anda; os
números variam com o trecho do caminho, então servem só de ordem de grandeza):

| Situação | (a) | (b) |
|---|---|---|
| Normal (grama 2, sem chuva) | 133 | 96 |
| Pesada (grama 3, chuva) | 92 | 83 |
| Masmorra | 100 | 198 |

Nas duas, sobra folga sobre os 60 FPS nesta máquina.

**Recomendação do Claude: (b)**, porque os erros da (a) com grama e água
aparecem o tempo todo num jogo com grama em toda parte.

Também testado: o brilho automático da Godot (`glow`) quase não mudou a
imagem; ficou o halo próprio da fogueira, que é mais barato.

## O que a pessoa respondeu

- A técnica 2 (b) ficou "absurdamente melhor".
- Grama: escolheu o nível 3 e depois voltou para o **2** ("a terceira fica
  demais").
- Chuva: boa com e sem.
- Masmorra: pediu um pouco mais de iluminação; ajustada e aprovada.
- Encaixe da câmera (K): não.
- Tamanho das letras: "nível 4", ou seja, 4 toques acima do menor: 8x12
  pixels no cenário (leitura do Claude).

## Decisão

**Técnica (b), material por objeto.** A (a) e o encaixe da câmera foram
apagados (estão no histórico do git, commit `239472b`). A (c), híbrida, não
foi construída: a (b) já atendeu.

## Velocidade com os valores escolhidos

Mesmo método da tabela acima, no computador da pessoa (Intel integrada,
1920x1080, limite de 60 desligado, teste automático, duas medidas):

| Normal | Com chuva | Masmorra |
|---|---|---|
| 88 a 93 | 79 a 86 | 93 a 97 |

Com a grama no nível 3 era mais apertado (67 a 81). Ainda não há inimigos
nem combate; se faltar velocidade, a primeira coisa a baixar é a grama.

## Consequências

- Toda peça usa o material comum da Godot (`StandardMaterial3D`), com cor e,
  se quiser, textura. O `AsciiMaterializer` converte ao carregar.
- As luzes chegam aos shaders pelo nó `AsciiLighting`: no máximo 4 luzes de
  ponto ao mesmo tempo, as mais próximas da câmera.
- Não há sombras projetadas. A sombra embaixo do personagem, necessária para
  ler o pulo, é feita na Fase 2.
- Materiais transparentes não são suportados: viram sólidos.
