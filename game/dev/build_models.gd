extends SceneTree
## Gera as malhas do jogo. Rodar depois de mudar uma forma:
##   "$(cat tools/godot-path.local)" --headless --path game -s res://dev/build_models.gd
## Com `-- boneco`, `-- cenario`, `-- treino`, `-- inimigos`, `-- descanso`, `-- kit`, `-- hub`, `-- chefes` ou `-- dragao`, refaz só aquele grupo.

const SETS := {
	"boneco": "res://dev/models/hero_models.gd",
	"cenario": "res://dev/models/prop_models.gd",
	"treino": "res://dev/models/training_models.gd",
	"inimigos": "res://dev/models/enemy_models.gd",
	"descanso": "res://dev/models/rest_models.gd",
	"kit": "res://dev/models/kit_models.gd",
	"hub": "res://dev/models/hub_models.gd",
	"chefes": "res://dev/models/boss_models.gd",
	"dragao": "res://dev/models/dragon_models.gd",
	"armaduras": "res://dev/models/armor_models.gd",
	"armas": "res://dev/models/weapon_models.gd",
	"pantano": "res://dev/models/swamp_models.gd",
	"ruinas": "res://dev/models/ruin_models.gd",
	"ossos": "res://dev/models/bone_models.gd",
}


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	for key: String in SETS:
		if (wanted.is_empty() or key in wanted) and ResourceLoader.exists(SETS[key]):
			load(SETS[key]).new().build()
	quit()
