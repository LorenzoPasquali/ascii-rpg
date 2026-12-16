extends RefCounted
## As armaduras: cada peça troca a malha de uma parte do boneco (ver
## `GearData.looks`). A roupa inicial é o boneco de sempre, feito em
## `hero_models.gd`. Malha: anéis miúdos onde havia pano. Placas: aço escuro e
## batido por cima de tudo. O braço demoníaco e a perna de pau ficam à mostra.

const OUT := "res://player/rig/parts/meshes/armor/"
const S := preload("res://dev/sdf_mesher.gd")
const HERO := preload("res://dev/models/hero_models.gd")

const CHAIN := Color("#8a929c")
const CHAIN_DARK := Color("#4c535d")
const STEEL := Color("#68727e")
const STEEL_EDGE := Color("#a3adb8")
const STEEL_DEEP := Color("#3e454f")
const RIVET := Color("#c6ced6")

var _hero := HERO.new()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# Malha.
	_save("mail_hood", _mail_hood(), _box(-0.3, -0.14, -0.36, 0.3, 0.46, 0.3), 0.014, 0.25, 0.5)
	_save("mail_torso", _chained(_hero._torso(), [0]) + [_mail_skirt()], _box(-0.46, -0.24, -0.27, 0.42, 0.72, 0.3), 0.0125, 0.4, 0.5)
	_save("mail_forearm", _chained(_hero._forearm(), [0]), _box(-0.14, -0.4, -0.16, 0.14, 0.1, 0.16), 0.0115, 0.45)
	_save("mail_thigh", _chained(_hero._thigh(), [0]) + [_chausse(0.45)], _box(-0.17, -0.54, -0.17, 0.17, 0.12, 0.18), 0.0145, 0.35)
	_save("mail_shin", _chained(_hero._shin(), [0]), _box(-0.15, -0.48, -0.16, 0.15, 0.14, 0.19), 0.0125, 0.45)
	_save("mail_prosthetic", _chained(_hero._prosthetic(), [0]) + [_chausse(0.3)], _box(-0.18, -0.56, -0.18, 0.18, 0.12, 0.2), 0.0125, 0.4)
	# Placas.
	_save("plate_helm", _helm(), _box(-0.3, -0.14, -0.36, 0.3, 0.5, 0.3), 0.012, 0.5, 0.35)
	_save("plate_torso", _plate_torso(), _box(-0.46, -0.26, -0.28, 0.46, 0.76, 0.32), 0.0125, 0.5, 0.4)
	_save("plate_forearm", _vambrace(), _box(-0.15, -0.4, -0.17, 0.15, 0.1, 0.16), 0.0115, 0.5)
	_save("plate_fist", _gauntlet(), _box(-0.13, -0.09, -0.09, 0.09, 0.08, 0.1), 0.0065, 0.45)
	_save("plate_thigh", _cuisse(_hero._thigh(), 0.45), _box(-0.18, -0.55, -0.18, 0.18, 0.13, 0.19), 0.0135, 0.5, 0.4)
	_save("plate_shin", _greave(), _box(-0.16, -0.48, -0.17, 0.16, 0.15, 0.2), 0.0125, 0.5)
	_save("plate_foot", _sabaton(), _box(-0.13, -0.13, -0.15, 0.13, 0.11, 0.3), 0.0115, 0.45)
	_save("plate_prosthetic", _cuisse(_hero._prosthetic(), 0.3), _box(-0.19, -0.56, -0.19, 0.19, 0.13, 0.2), 0.0125, 0.5, 0.4)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


## `keep`: parte dos triângulos que fica; cada peça não pesa mais que a que substitui.
func _save(name: String, layers: Array, bounds: AABB, cell: float, wear: float, keep := 1.0) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = STEEL
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, wear)
	if keep < 1.0:
		mesh = S.simplified(mesh, keep)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


# --- Malha ---

## Anéis miúdos: fileiras desencontradas que pegam a luz em pontos.
func _chain(p: Vector3, n: Vector3) -> Color:
	var row := floorf(p.y / 0.012)
	var ring := sin(atan2(p.x, p.z) * 40.0 + row * 1.7) * sin(p.y / 0.012 * PI)
	return CHAIN_DARK.lerp(CHAIN, 0.45 + 0.4 * ring).lightened(maxf(n.y, 0.0) * 0.15)


## O que era pano vira malha, um pouco mais grossa e com anéis em relevo.
func _chained(layers: Array, which: Array) -> Array:
	var made := layers.duplicate()
	for i: int in which:
		var shape: Callable = layers[i][0]
		made[i] = [func(p: Vector3) -> float: return shape.call(p) - 0.006 - 0.002 * absf(sin(p.y * 260.0)), _chain]
	return made


## A saia de malha que desce abaixo dos cintos.
func _mail_skirt() -> Array:
	return [func(p: Vector3) -> float:
		var hem := -0.2 + 0.012 * sin(atan2(p.x, p.z) * 9.0)
		return S.between(S.shell(_hero._tube(p, 0.198 + (-0.02 - p.y) * 0.22, 1.22), 0.01), p.y, hem, -0.02) * 0.85, _chain]


## Malha da coxa, inteira, por cima do pano.
func _chausse(length: float) -> Array:
	return [func(p: Vector3) -> float:
		return S.between(S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), 0.104, 0.078), p.y, -length + 0.03, -0.02) - 0.002 * absf(sin(p.y * 260.0)), _chain]


func _mail_hood() -> Array:
	var made := _hero._hood()
	# Coifa de malha que aparece em volta do rosto, dentro do capuz.
	made.append([func(p: Vector3) -> float:
		var d := S.shell(S.ball(p, Vector3(0, 0.15, 0.0), Vector3(0.122, 0.158, 0.14)), 0.009)
		return maxf(d, S.ball(p, Vector3(0, 0.15, 0.17), Vector3(0.112, 0.152, 0.2)) - 0.006), _chain])
	# Gola de malha que cai sobre os ombros, por baixo do pano.
	made.append([func(p: Vector3) -> float:
		return S.between(S.shell(_hero._tube(p, lerpf(0.23, 0.12, smoothstep(-0.1, 0.06, p.y)), 1.12), 0.012), p.y, -0.12 - 0.02 * absf(cos(atan2(p.x, p.z))), 0.0) * 0.8, _chain])
	return made


# --- Placas ---

func _steel(p: Vector3, n: Vector3) -> Color:
	# Riscos de golpes antigos e o gume mais claro onde a luz bate.
	var scratch := 0.12 * pow(absf(sin(p.x * 61.0 + p.y * 37.0 + sin(p.z * 23.0))), 12.0)
	return STEEL.lerp(STEEL_DEEP, clampf(0.25 - n.y * 0.35, 0.0, 0.5)).lightened(scratch + maxf(n.y, 0.0) * 0.1)


## Elmo fechado: copa redonda com quilha, viseira com fenda e a gola do
## capuz por baixo.
func _helm() -> Array:
	var bowl := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.18, 0.0), Vector3(0.145, 0.175, 0.16))
		d = S.blend(d, S.limb(p, Vector3(0, 0.08, 0.03), Vector3(0, -0.04, 0.05), 0.125, 0.1), 0.05)
		# Quilha do alto, da testa à nuca.
		d -= 0.016 * maxf(1.0 - absf(p.x) / 0.014, 0.0) * smoothstep(0.18, 0.3, p.y)
		return maxf(d, -0.08 - p.y)
	var slit := func(p: Vector3) -> float:
		return S.box(p, Vector3(0, 0.155, 0.15), Vector3(0.09, 0.012, 0.08), 0.006)
	var hood := _hero._hood()
	return [
		[func(p: Vector3) -> float: return S.carve(S.shell(bowl.call(p), 0.014), slit.call(p)), _steel],
		# Fenda dos olhos: escuro lá dentro.
		[func(p: Vector3) -> float: return maxf(S.ball(p, Vector3(0, 0.155, 0.0), Vector3(0.12, 0.016, 0.14)), -p.z + 0.04), HERO.VOID],
		# Viseira com respiros e a borda de baixo dobrada.
		[func(p: Vector3) -> float:
			var face := S.between(S.shell(bowl.call(p) + 0.012, 0.012), p.y, -0.06, 0.14)
			return maxf(face, 0.04 - p.z), func(p: Vector3, n: Vector3) -> Color:
				var vents := absf(fposmod(p.y + 0.01, 0.028) - 0.014) < 0.004 and p.y < 0.1 and p.y > 0.0 and absf(p.x) > 0.03 and absf(p.x) < 0.08
				return HERO.VOID if vents else _steel(p, n)],
		[func(p: Vector3) -> float:
			var rim := S.between(S.shell(bowl.call(p), 0.02), p.y, -0.08, -0.06)
			var brow := S.between(S.shell(bowl.call(p), 0.018), p.y, 0.172, 0.19)
			return minf(rim, maxf(brow, 0.06 - p.z)) * 0.9, STEEL_EDGE],
		[func(p: Vector3) -> float:
			var q := Vector3(absf(p.x), p.y, p.z)
			return minf(S.ball(q, Vector3(0.142, 0.155, 0.0), Vector3(0.016, 0.016, 0.016)), S.ball(q, Vector3(0.118, 0.02, 0.07), Vector3(0.012, 0.012, 0.012))), RIVET],
		# O pano do capuz continua sobre os ombros (é o mesmo capuz por baixo).
		[func(p: Vector3) -> float: return maxf(hood[0][0].call(p), p.y - 0.0), HERO.HOOD],
	]


## O peitoral inicial, mais fechado: ombreira também no braço do demônio,
## placa da barriga, gola mais alta e quatro lâminas na cintura.
func _plate_torso() -> Array:
	var made := _hero._torso()
	made[0] = [made[0][0], _chain]
	var chest := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.3, 0.02), Vector3(0.212, 0.248, 0.168))
		return d - 0.03 * maxf(1.0 - absf(p.x) / 0.09, 0.0) * smoothstep(0.0, 0.08, p.z)
	made.append([func(p: Vector3) -> float: return S.between(S.shell(chest.call(p), 0.016), p.y, 0.1, 0.48), _steel])
	# Placa da barriga, por cima da de cima.
	made.append([func(p: Vector3) -> float:
		var belly := S.ball(p, Vector3(0, 0.16, 0.02), Vector3(0.205, 0.17, 0.17))
		var top := 0.22 - 0.06 * absf(p.x) / 0.2
		return maxf(S.between(S.shell(belly, 0.014), p.y, 0.02, top), -p.z - 0.04), _steel])
	made.append([func(p: Vector3) -> float: return _hero._lames(p, 0.04, 4, 0.05, 0.17, 0.008, 1.22), _steel])
	made.append([func(p: Vector3) -> float: return S.between(S.shell(_hero._tube(p, 0.12 + (0.62 - p.y) * 0.4, 1.05), 0.014), p.y, 0.47, 0.64), STEEL_EDGE])
	# Ombreira do lado do demônio: menor, para o braço ficar à mostra.
	made.append([func(p: Vector3) -> float:
		var q := p - Vector3(0.25, 0.45, 0)
		var d := S.between(S.ball(q, Vector3.ZERO, Vector3(0.11, 0.11, 0.125)), q.y, 0.0, 0.2)
		return S.shell(d, 0.012) - 0.01 * maxf(1.0 - absf(q.z) / 0.025, 0.0), _steel])
	# Rebites pelas bordas.
	made.append([func(p: Vector3) -> float:
		var a := (roundf(atan2(p.x, p.z) / TAU * 14.0) / 14.0) * TAU
		var at := Vector3(sin(a) * 0.2, 0.125, cos(a) * 0.17)
		return maxf(S.ball(p, at, Vector3(0.011, 0.011, 0.011)), -p.z - 0.05), RIVET])
	return made


func _vambrace() -> Array:
	var made := _hero._forearm()
	made[0] = [made[0][0], _chain]
	made.append([func(p: Vector3) -> float:
		var d := S.shell(S.limb(p, Vector3(0, -0.04, 0), Vector3(0, -0.23, 0.01), 0.074, 0.058), 0.012)
		d -= 0.01 * maxf(1.0 - absf(p.x) / 0.018, 0.0) * smoothstep(0.0, 0.03, p.z)
		return S.between(d, p.y, -0.235, -0.04), _steel])
	made.append([func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.0, -0.016), Vector3(0.09, 0.082, 0.094))
		d = minf(d, maxf(absf(p.y + p.x * 0.2) - 0.015, Vector2((p.x + 0.08) * 1.05, p.z).length() - 0.085))
		return d, STEEL_EDGE])
	return made


## Manopla: a luva de sempre coberta de lâminas nos dedos e no dorso.
func _gauntlet() -> Array:
	var made := _hero._fist(1.0)
	made.append([func(p: Vector3) -> float:
		var d := INF
		for finger in 4:
			var z := (finger - 1.5) * 0.0255
			d = minf(d, S.between(S.shell(S.limb(p, Vector3(0.0, -0.045, z), Vector3(0.05, -0.01, z), 0.018, 0.016), 0.004), p.y, -0.07, -0.0))
		return d, _steel])
	made.append([func(p: Vector3) -> float:
		var d := S.shell(S.ball(p, Vector3(-0.03, -0.03, 0), Vector3(0.07, 0.04, 0.062)), 0.007)
		return maxf(d, p.y + 0.035), _steel])
	return made


## Coxote: placa de frente e de trás por cima da coxa.
func _cuisse(base: Array, length: float) -> Array:
	var made := base.duplicate()
	made.append([func(p: Vector3) -> float:
		var d := S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -length, 0), 0.122, 0.094), 0.013)
		d -= 0.012 * maxf(1.0 - absf(p.x) / 0.02, 0.0) * smoothstep(0.0, 0.04, p.z)
		return S.between(d, p.y, -length + 0.04, -0.03), _steel])
	made.append([func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, -0.06, 0), 0.118, 0.012), S.ring(p, Vector3(0, -length + 0.06, 0), 0.098, 0.012)), STEEL_EDGE])
	return made


func _greave() -> Array:
	var made := _hero._shin()
	made.append([func(p: Vector3) -> float:
		var calf := S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.082, 0.06)
		calf = S.blend(calf, S.ball(p, Vector3(0, -0.13, -0.025), Vector3(0.078, 0.13, 0.078)), 0.04)
		var d := S.shell(calf, 0.012) - 0.014 * maxf(1.0 - absf(p.x) / 0.022, 0.0) * smoothstep(0.0, 0.04, p.z)
		return S.between(d, p.y, -0.4, -0.05), _steel])
	return made


func _sabaton() -> Array:
	var made := _hero._foot()
	made.append([func(p: Vector3) -> float:
		var d := INF
		for i in 4:
			var z := 0.02 + i * 0.045
			d = minf(d, S.between(S.shell(S.ball(p, Vector3(0, -0.035, 0.07), Vector3(0.066, 0.066, 0.158)), 0.009), p.z, z, z + 0.05))
		return maxf(d, -0.03 - p.y), _steel])
	return made
