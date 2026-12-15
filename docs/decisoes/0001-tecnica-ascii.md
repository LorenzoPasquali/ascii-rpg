# 0001 — Técnica ASCII (rascunho)

> **Situação: aguardando a pessoa responsável pelo projeto.** A decisão sai
> na Tarefa 9 da Fase 1, depois que ela olhar no navegador.

## Contexto

O mundo 3D precisa virar caracteres. O design (seção 5.3) pede para testar
as técnicas num protótipo antes de escolher. As duas estão prontas no
laboratório: tecla **1** = (a), tecla **2** = (b).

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

Nas duas, sobra folga sobre os 60 FPS nesta máquina. A medição que vale é
a da Tarefa 9, feita pela pessoa no navegador dela.

**Recomendação do Claude: (b)**, porque os erros da (a) com grama e água
aparecem o tempo todo num jogo com grama em toda parte.

Também testado: o brilho automático da Godot (`glow`) quase não mudou a
imagem; ficou o halo próprio da fogueira, que é mais barato.

## Perguntas do ponto de controle 1

Estão em [`docs/pendencias.md`](../pendencias.md).

## Decisão

_A preencher com a pessoa._
