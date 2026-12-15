# Pendências

> O que está esperando a pessoa responsável pelo projeto, e o que o Claude
> decidiu sozinho enquanto trabalhava sem ela.

## Perguntas para a pessoa

## Para testar no navegador

## Decisões que tomei sozinho

- **Godot 4.8** (lançada em 2026-12-10): é a estável mais recente, como o
  plano pede. Como desfazer: baixar outra versão e trocar o caminho em
  `tools/godot-path.local`.
- **Vídeos de referência fora do git** (`examples/` no `.gitignore`): são
  conteúdo de outra pessoa, e o design (seção 5.1) diz para não guardá-los
  no repositório. Eles continuam na pasta do seu computador.
- **GUT 9.7.1** (ferramenta de testes): ainda não há versão oficial para a
  Godot 4.8; esta é a da 4.7 e os testes rodam sem erro.
