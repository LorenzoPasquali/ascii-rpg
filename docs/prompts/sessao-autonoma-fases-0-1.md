# Sessão autônoma: Fase 0 inteira e Fase 1 até a decisão

> Instruções para uma sessão do Claude Code no computador da pessoa
> responsável pelo projeto. Ela quer que você trabalhe **sozinho por
> bastante tempo**, sem esperar respostas, instalando o que for preciso
> e construindo a base do jogo. Se a sessão for interrompida, a próxima
> lê este arquivo de novo e retoma pelas caixinhas `[x]` dos planos.

## Antes de começar

1. Leia `CLAUDE.md`, o design, o roteiro e os planos das Fases 0 e 1
   (`docs/superpowers/plans/`). As regras do `CLAUDE.md` continuam
   valendo, com os ajustes abaixo.
2. Descubra o sistema operacional sozinho (`uname -a`, variáveis de
   ambiente, etc.). Não pergunte.
3. Crie (ou continue) `docs/pendencias.md` com três seções:
   - **Perguntas para a pessoa**
   - **Para testar no navegador** (passo a passo, em linguagem simples)
   - **Decisões que tomei sozinho** (cada uma reversível, com o porquê)
4. Execute os planos com a skill `superpowers:executing-plans` (se as
   skills `superpowers` não existirem, siga o mesmo processo à mão).

## O que fazer nesta sessão

- **Fase 0**: Tarefas 1 a 4. A Tarefa 5 (itch.io) fica para depois:
  precisa de conta; anote em pendências.
- **Fase 1**: Tarefas 1, 2, 3, 4, 6, 7 e 8, construindo as **duas**
  técnicas, (a) e (b). Grama, água, chuva, fogo e masmorra precisam
  funcionar com as duas; onde uma não conseguir, anote em pendências o
  que acontece (isso é informação útil para a decisão).
- **Não faça** a Tarefa 5 da Fase 1 (técnica c) nem a Tarefa 9
  (medição e decisão): as duas dependem da pessoa. Pare antes delas.

## Ajustes nos planos (só para trabalhar sem a pessoa)

1. **Fase 0, Tarefa 1**: instale você mesmo, sem pedir.
   - Godot: a versão **estável** mais recente (releases de
     `godotengine/godot` no GitHub, tag terminando em `-stable`),
     edição **padrão** (não "mono"/.NET), descompactada numa pasta do
     usuário (ex.: `~/godot/<versão>/`). No Windows, use o executável
     `_console.exe` nos scripts.
   - Modelos de exportação: baixe o `.tpz` **da mesma versão**,
     extraia, e coloque o conteúdo na pasta de modelos do sistema (tabela
     do plano), com o nome `<versão>.stable`. Confira
     `web_nothreads_release.zip`.
   - Python: se não existir, tente instalar **só para o usuário, sem
     senha de administrador** (ex.: `winget install ... --scope user` no
     Windows). Se não der, anote em pendências e siga: testes e
     exportação não dependem dele.
   - GUT: a versão que combina com a Godot instalada (tabela do README).
2. **Passos que pedem algo à pessoa** (abrir o editor, olhar o
   navegador, dizer o FPS, pontos de controle): não espere. Escreva o
   pedido em "Para testar no navegador" ou "Perguntas para a pessoa" e
   siga em frente.
3. **Ponto de controle 1 da Fase 1** (Tarefa 4, Step 5): registre as
   perguntas em pendências e no rascunho de
   `docs/decisoes/0001-tecnica-ascii.md`, e continue com as duas
   técnicas.

## Como trabalhar sozinho

- **Não pare para perguntar.** Se faltar algo que só a pessoa decide,
  escolha a opção mais simples e fácil de desfazer, anote em "Decisões
  que tomei sozinho" e continue. Nunca invente lore nem nomes
  definitivos.
- Marque `[x]` em cada passo dos planos ao concluir.
- `tools/test.sh` passando antes de cada commit. Um commit por tarefa,
  e `git push` logo depois (cópia de segurança). Se o push falhar,
  continue e anote.
- Se travar num problema (três tentativas diferentes sem sucesso), use
  a skill `superpowers:systematic-debugging`. Se ainda assim não
  resolver, anote em pendências o que tentou e passe para a próxima
  tarefa que não dependa dessa.
- A janela que pisca ao gerar o atlas de glifos (Fase 1, Tarefa 1) é
  esperada: esse script precisa de janela.

## Limites (não ultrapasse)

- Nada de `sudo`, senha de administrador ou instalação para o sistema
  todo.
- Só mexa no repositório, na pasta da Godot e na pasta de modelos de
  exportação. Não apague nada fora do repositório.
- Não crie contas, não publique nada, não gaste dinheiro, não envie
  dados da pessoa para serviços externos.
- Não mude as regras do `CLAUDE.md` nem decisões **[usuário]** do design.

## Ao terminar

1. Rode `tools/test.sh` e `tools/export_web.sh`.
2. Preencha a seção "Ambiente local" do `CLAUDE.md` e atualize as notas
   das fases no roteiro (Fase 0 concluída, exceto o itch.io; Fase 1 em
   andamento, esperando a pessoa).
3. Commit e push.
4. Escreva para a pessoa, em português simples: o que ficou pronto, como
   abrir o jogo (`tools/serve_web.sh` e http://localhost:8000, e quais
   teclas apertar), o que ela precisa testar e responder (de
   `docs/pendencias.md`), e o próximo passo (Tarefa 9 da Fase 1, junto
   com ela).
