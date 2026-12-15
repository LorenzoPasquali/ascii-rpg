# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

1. Quer criar a conta no itch.io agora (Fase 0, Tarefa 5) ou mais tarde?
2. Brainstorming da história, em andamento: o personagem começa sem
   alguns golpes e os recupera, ou começa completo e as partes somam poderes?

## Para testar no navegador

Nada esperando. Para abrir o laboratório: `tools/serve_web.sh` e
**http://localhost:8000** (recarregar com **Ctrl+Shift+R**).

Teclas: 0 (com/sem letras), G (grama), R (chuva), L (masmorra), `-` e `=`
(tamanho das letras), roda do mouse (zoom), F3 (FPS).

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
- **Teclas `-` e `=` além de `[` e `]`**: no teclado brasileiro os
  colchetes ficam em outro lugar.
- **A fogueira continua acesa na masmorra**: é uma fonte de luz, como uma
  tocha seria.
- **Luz do fogo mais amarelada que a cor `fire`**: com o laranja puro as
  pedras ficavam vermelhas, e vermelho é só do jogador.
- **Grama em quase todo o chão** (quatro campos): fica mais perto do clima
  pedido e testa melhor a velocidade.
