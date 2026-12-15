class_name PlayerInput
extends RefCounted
## O que o jogador pede num quadro, já traduzido para o mundo.

## Direção pedida no plano do chão, com comprimento até 1.
var move := Vector3.ZERO
## Para onde o personagem olha (comprimento 1).
var facing := Vector3.BACK
var run := false
var dodge := false
var jump := false
## Botões do mouse: um para cada mão.
var left := AttackButton.new()
var right := AttackButton.new()
