# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

1. Quer criar a conta no itch.io agora (Fase 0, Tarefa 5) ou mais tarde?

## Para testar no navegador

Para abrir o laboratório: `tools/export_web.sh`, `tools/serve_web.sh` e
**http://localhost:8000** (recarregar com **Ctrl+Shift+R**).

**Fase 2, personagem e câmera.** Controles: **WASD** anda; **Shift**
segurado corre; **Shift** tocado esquiva; **Espaço** pula; o personagem olha
para o **cursor do mouse**. **H** liga e desliga a segunda mão; **J**, o pulo.

1. Andar e correr: rápido demais, lento demais ou bom?
2. A esquiva sai na hora certa e vai longe o bastante?
3. No pulo, dá para saber onde ele vai cair? (Há uma sombra e um anel.)
4. Andar de costas olhando para o cursor fica bom? E correr assim?
5. A câmera acompanha bem ou enjoa?
6. A árvore e o muro agora abrem um buraco para ele aparecer. Ficou bom?
7. Ao pousar, o corpo amortece e sobe poeira. Dá peso, ou é demais?
8. O visual novo (boneco, ruínas, grama reta, flores, letras misturadas)
   está perto do vídeo master? O que ainda falta?

No **Ubuntu com touchpad**, o sistema trava o cursor enquanto se digita, e
WASD conta como digitar. Desligar em Configurações, Mouse e touchpad, ou:
`gsettings set org.gnome.desktop.peripherals.touchpad disable-while-typing false`

No **Windows**, tocar Shift cinco vezes seguidas abre a janela das "Teclas
de Aderência". Quem jogar lá precisa desligar esse atalho; se incomodar, a
esquiva ganha uma segunda tecla.

Teclas: 0 (com/sem letras), G (grama), R (chuva), L (masmorra), `-` e `=`
(tamanho das letras), roda do mouse (zoom), F3 (FPS).

## Falhas pequenas conhecidas (revisão da Fase 2)

Nenhuma atrapalha o teste; ficam para quando a pessoa quiser.

- Com o cursor nos pés ou no capuz do personagem, ele ainda vira.
- Shift no mesmo instante em que a janela perde o foco ainda esquiva.
- `second_hand` ligada antes de a cena começar mostra o coto (vai importar
  no salvamento, Fase 5).
- Dá para subir na fogueira pulando.
- A luz da masmorra pode tremer de leve em telas acima de 60 Hz.
- O padrão de `ascii_style.gd` ainda diz 6 x 9 (o valor usado é 4 x 6).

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
- **Letras do personagem em 4 x 6** (eram 6 x 9): no vídeo master elas têm
  metade do tamanho das do cenário, e em 6 x 9 o boneco não se lia.
- **Modelos feitos por código** (`game/dev/models/`): sem programa de
  modelagem e sem asset de terceiros.
- **Grama em quase todo o chão** (quatro campos): fica mais perto do clima
  pedido e testa melhor a velocidade.
