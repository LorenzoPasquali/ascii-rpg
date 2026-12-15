# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

Ponto de controle 1 da Fase 1 (responder depois do teste abaixo):

1. Qual parece mais com o que você quer: tecla **1** ou tecla **2**?
2. O boneco some direito atrás da árvore nas duas?
3. Quando a câmera anda, as letras "nadam" ou piscam? Melhora com **K**?
4. A letra combina? Está grande ou pequena demais (teclas `-` e `=`)?
5. A cena está escura demais, clara demais ou no ponto?
6. A grama, a água, a chuva e o fogo convencem? O que mudaria primeiro?
7. Qual navegador você usa, e a escala da tela é 100%, 125%, 150%?
8. Quer criar a conta no itch.io agora (Fase 0, Tarefa 5) ou mais tarde?

## Para testar no navegador

1. No terminal, na pasta do projeto: `tools/serve_web.sh`
2. Abrir **http://localhost:8000** no Chrome. Abrir o arquivo direto pela
   pasta não funciona.
3. Apertar **F11** (tela cheia) e clicar uma vez na imagem.
4. O boneco anda sozinho: uma volta leva uns 16 segundos e passa atrás da
   árvore, pela grama, perto da fogueira e dentro do lago.

| Tecla | O que faz |
|---|---|
| 1 / 2 | técnica (a) / técnica (b) |
| 0 | 3D puro, sem letras, para comparar |
| G | quantidade de grama (4 níveis) |
| R | chuva |
| L | masmorra (só a luz do boneco e a fogueira) |
| K | câmera anda "encaixada" nas letras |
| `-` e `=` (ou `[` e `]`) | letras menores / maiores |
| roda do mouse | aproximar / afastar (só no laboratório) |
| F3 | mostra / esconde o contador de FPS |

5. Anotar o FPS (canto de cima à direita) depois de 10 segundos em cada
   caso, com a tecla 1 e com a tecla 2: normal; pesado (grama nível 3 +
   chuva); masmorra.
6. Sair da tela cheia e mudar o tamanho da janela: a imagem deve se
   ajustar sem esticar.

Na primeira vez que a chuva liga pode haver um engasgo curto: o navegador
está preparando o efeito.

Opcional: abrir a Godot, importar a pasta `game/` e conferir que o projeto
abre (o programa está em `~/godot/4.8/`).

## Decisões que tomei sozinho

Todas dão para desfazer.

- **Godot 4.8** (lançada em 2026-12-10): é a estável mais recente, como o
  plano pede. Para trocar: baixar outra versão e mudar o caminho em
  `tools/godot-path.local`.
- **GUT 9.7.1** (ferramenta de testes): ainda não há versão oficial para a
  Godot 4.8; esta é a da 4.7, e os testes rodam sem erro.
- **Vídeos de referência fora do git** (`examples/` no `.gitignore`): são
  conteúdo de outra pessoa, e o design (seção 5.1) diz para não guardá-los
  no repositório. Continuam na pasta do computador.
- **O laboratório abre na técnica (b)**: é a minha recomendação; ver
  [`decisoes/0001-tecnica-ascii.md`](decisoes/0001-tecnica-ascii.md).
- **Teclas `-` e `=` além de `[` e `]`**: no teclado brasileiro os
  colchetes ficam em outro lugar.
- **A fogueira continua acesa na masmorra**: é uma fonte de luz, como uma
  tocha seria.
- **Luz do fogo mais amarelada que a cor `fire`**: com o laranja puro as
  pedras ficavam vermelhas, e vermelho é só do jogador.
- **Grama em quase todo o chão** (quatro campos): fica mais perto do clima
  pedido e testa melhor a velocidade.
