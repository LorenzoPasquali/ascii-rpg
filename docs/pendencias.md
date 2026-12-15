# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

1. Quer criar a conta no itch.io agora (Fase 0, Tarefa 5) ou mais tarde?

## Para testar no navegador

Para abrir o laboratório: `tools/export_web.sh`, `tools/serve_web.sh` e
**http://localhost:8000** (recarregar com **Ctrl+Shift+R**).

**Controles**: **WASD** anda; **Shift** segurado corre; **Shift** tocado
esquiva; **Espaço** pula; o personagem olha para o **cursor do mouse**.
**H** liga e desliga a segunda mão; **J**, o pulo; **K** troca o que está
na mão esquerda (garra, escudo, espada).

### Fase 4: inimigos comuns (aprovada; ajustes finos quando quiser)

**N** troca os inimigos: nenhum, arrastado, ligeiro, pesado, os três. Com eles
na tela, os bonecos de treino somem. Eles voltam 4 s depois de morrer o
último, e também quando o personagem morre.

1. Lutar com cada um sozinho: dá para ver o golpe vindo e esquivar a tempo?
2. O **pesado** só cambaleia com golpe pesado. Isso se percebe, ou parece que
   o golpe leve não pegou?
3. O **ligeiro** recua depois de bater: é divertido ou irrita?
4. Lutar com os três juntos: difícil mas justo, ou fácil ou difícil demais?
5. Chegar por trás sem correr: eles demoram a perceber, como esperado?
6. Andar longe até desistirem: voltam ao posto com a vida cheia.
7. O visual dos três, o jeito de andar e a morte combinam com o clima?

### Fase 3: combate (aprovada; falta testar com calma)

**Clique direito** ataca com a mão direita e **esquerdo**, com a esquerda.
Clique curto = leve; segurar = pesado, ou bloquear, com o escudo. **Q** trava
no alvo, **Tab** troca.

1. Dar dois cliques direitos seguidos num espantalho: os golpes emendam? O
   acerto tem peso, ou a parada é curta ou longa demais?
2. Segurar o clique direito até soltar sozinho: o pesado parece mais forte?
3. Apertar K, travar um boneco com Q e andar em volta dele com o mouse longe:
   ele continua encarando o alvo?
4. Chegar perto do **poste giratório**: dá para ver o aviso antes do golpe?
   Testar a esquiva, e o escudo (K até "escudo", segurar o clique esquerdo).
5. Deixar o poste matar o personagem: a queda e a volta ao começo estão boas?
6. A câmera treme demais, de menos ou no ponto?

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

## Limites conhecidos da Fase 4

- Os inimigos andam em linha reta e desviam do que está perto. Atrás de um
  muro comprido, desistem e voltam. O mapa de caminhos vem na Fase 7.
- Enquanto volta ao posto, o inimigo não perde vida, mas as faíscas do golpe
  ainda aparecem.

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
- **Com uma mão só, os dois botões do mouse atacam com ela**: o clique
  esquerdo não fazia nada e parecia defeito. Com a segunda mão, cada botão
  volta a ser de uma mão.
- **Bonecos de treino somem quando há inimigos**: a trava de alvo pegava
  neles no meio da luta.
- **Grama em quase todo o chão** (quatro campos): fica mais perto do clima
  pedido e testa melhor a velocidade.
