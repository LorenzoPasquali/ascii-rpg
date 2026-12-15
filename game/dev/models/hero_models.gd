extends RefCounted
## Partes do personagem. Cada uma nasce com a origem na sua junta, de frente
## para +Z, com a esquerda do personagem em +X.
##
## Cada parte é uma lista de camadas [forma, cor]: a forma diz a distância
## até a superfície, e a cor de um ponto é a da camada mais próxima dele.

const OUT := "res://player/rig/parts/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

const PLATE := Color("#b4bfcd")
const PLATE_DARK := Color("#7b8696")
const STEEL := Color("#d3dce8")
const CLOTH := Color("#666c76")
const CLOTH_DARK := Color("#3d4552")
const HOOD := Color("#5b6068")
const CLOAK := Color("#4b4f57")
const TRIM := Color("#7d828b")
const LEATHER := Color("#6f5f50")
const LEATHER_DARK := Color("#4a4038")
const WOOD := Color("#9c8f7d")
const SKIN := Color("#b3a89c")
const VOID := Color("#05060a")
## Cachecol: carvão, um tom acima do manto para as pontas aparecerem.
const SCARF := Color("#767b84")
## Sangue seco: só a faixa da cintura.
const RED := Color("#7a1414")
const DEMON := Color("#343a48")
const CLAW := Color("#e9edf2")

const ELBOW := Vector3(0, -0.28, 0)
const DEMON_ELBOW := Vector3(0.02, -0.34, -0.03)
const CLOAK_M := 1.14
const CLOAK_BONES := 5
const TAILS_M := 0.8
const TAILS_BONES := 4


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("hood", _hood(), _box(-0.3, -0.14, -0.36, 0.3, 0.46, 0.3), 0.014, 0.25)
	_save("torso", _torso(), _box(-0.46, -0.16, -0.27, 0.42, 0.72, 0.3), 0.0125, 0.45)
	for panel: Array in [["front", 0.0, 0.62, 0.6], ["back", PI, 0.95, 0.5], ["left", PI / 2, 0.95, 0.46], ["right", -PI / 2, 0.95, 0.46]]:
		_save("skirt_" + panel[0], _skirt(panel[1], panel[2], panel[3]), _box(-0.42, -0.72, -0.4, 0.42, 0.06, 0.42), 0.0135, 0.2)
	_save("cloak", _cloak(), _box(-0.56, -1.3, -0.6, 0.56, 0.16, 0.26), 0.018, 0.2, CLOAK_BONES, CLOAK_M)
	_save("scarf", _scarf(), _box(-0.26, -0.18, -0.26, 0.26, 0.16, 0.28), 0.014, 0.3)
	_save("scarf_tails", _scarf_tails(), _box(-0.2, -0.9, -0.16, 0.26, 0.06, 0.1), 0.013, 0.3, TAILS_BONES, TAILS_M)
	_save("sash", _sash(), _box(-0.26, -0.5, -0.24, 0.28, 0.12, 0.36), 0.0135, 0.2)
	_save("arm", _upper_arm(), _box(-0.16, -0.36, -0.16, 0.16, 0.12, 0.16), 0.0125, 0.4)
	_save("forearm", _forearm(), _box(-0.14, -0.4, -0.16, 0.14, 0.1, 0.16), 0.0115, 0.5)
	_save("arm_stump", _arm_stump(), _box(-0.17, -0.42, -0.17, 0.17, 0.14, 0.17), 0.013, 0.25)
	_save("arm_demon", _demon_upper(), _box(-0.18, -0.46, -0.24, 0.2, 0.16, 0.18), 0.0135, 0.5)
	_save("forearm_demon", _demon_forearm(), _box(-0.2, -0.74, -0.3, 0.2, 0.12, 0.3), 0.0125, 0.5)
	_save("thigh", _thigh(), _box(-0.17, -0.54, -0.17, 0.17, 0.12, 0.18), 0.0145, 0.35)
	_save("shin", _shin(), _box(-0.15, -0.48, -0.16, 0.15, 0.14, 0.19), 0.0125, 0.5)
	_save("foot", _foot(), _box(-0.12, -0.12, -0.14, 0.12, 0.1, 0.28), 0.0115, 0.45)
	_save("leg_prosthetic", _prosthetic(), _box(-0.18, -0.94, -0.18, 0.18, 0.12, 0.2), 0.0135, 0.45)
	_save("shield", _shield(), _box(-0.33, -0.33, -0.08, 0.33, 0.33, 0.12), 0.0135, 0.5)
	_save("blade", _blade(), _box(-0.2, -0.08, -0.34, 0.2, 0.08, 1.34), 0.012, 0.2)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _save(name: String, layers: Array, bounds: AABB, cell: float, wear: float, bones := 0, length := 1.0) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = PLATE
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, wear, bones, length)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Pano preso em cima e solto embaixo, com a barra de outra cor.
func _cloth(color: Color, hem: Color, length: float, loose: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var down := clampf(-p.y / length, 0.0, 1.0)
		var tone := hem if down > 0.84 and down < 0.92 else color.darkened(0.3 * smoothstep(0.5, 1.0, down))
		return Color(tone, 1.0 - loose * smoothstep(0.1, 1.0, down))


## Ondulação barata para tecido e couro.
func _folds(p: Vector3, amount: float) -> float:
	return (sin(p.y * 31.0 + sin(p.x * 17.0) * 2.0) + sin(p.x * 27.0 + p.z * 23.0)) * 0.5 * amount


## Distância até um tubo de pé, oval, de raio `r`.
func _tube(p: Vector3, r: float, squash := 1.0) -> float:
	return Vector2(p.x, p.z * squash).length() - r


## Pilha de lâminas que abrem para baixo, uma por cima da outra.
func _lames(p: Vector3, top: float, count: int, height: float, radius: float, grow: float, squash: float) -> float:
	var d := INF
	for i in count:
		var high := top - i * height
		var flare := radius + i * grow + (high - p.y) * 0.32
		d = minf(d, S.between(S.shell(_tube(p, flare, squash), 0.011), p.y, high - height * 1.12, high) * 0.85)
	return d


# --- Cabeça ---

func _hood() -> Array:
	var opening := func(p: Vector3) -> float:
		return S.ball(p, Vector3(0, 0.15, 0.17), Vector3(0.1, 0.14, 0.2))
	var outside := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.17, -0.015), Vector3(0.145, 0.185, 0.165))
		# Bico caído para trás e aba puxada para a frente, em cima do rosto.
		d = S.blend(d, S.limb(p, Vector3(0, 0.27, -0.08), Vector3(0, 0.21, -0.23), 0.09, 0.02), 0.09)
		d = S.blend(d, S.limb(p, Vector3(0, 0.27, 0.02), Vector3(0, 0.245, 0.1), 0.085, 0.06), 0.06)
		# Costura no alto e dobras que descem dela.
		d -= 0.01 * maxf(1.0 - absf(p.x) / 0.016, 0.0) * smoothstep(0.1, 0.3, p.y)
		return d + 0.006 * sin(atan2(p.x, p.z) * 9.0 + p.y * 8.0)
	var mantle := func(p: Vector3) -> float:
		# Pano que cai do capuz sobre os ombros, em bico na frente e atrás.
		var hem := -0.09 - 0.03 * absf(cos(atan2(p.x, p.z))) + 0.012 * sin(atan2(p.x, p.z) * 11.0)
		var flare := lerpf(0.25, 0.11, smoothstep(-0.1, 0.1, p.y))
		return S.between(S.shell(_tube(p, flare + 0.008 * sin(atan2(p.x, p.z) * 8.0), 1.15), 0.02), p.y, hem, 0.11) * 0.75
	return [
		[func(p: Vector3) -> float: return S.carve(minf(outside.call(p), mantle.call(p)), opening.call(p)),
			func(p: Vector3, n: Vector3) -> Color:
				if opening.call(p) < 0.012 and Vector2(p.x, p.y - 0.15).length() < 0.125:
					return VOID
				return HOOD.lerp(CLOTH_DARK, clampf(0.35 - n.y * 0.6, 0.0, 0.7))],
		# Debrum grosso em volta do rosto.
		[func(p: Vector3) -> float: return maxf(S.shell(opening.call(p), 0.014), S.shell(outside.call(p), 0.016)), TRIM],
		# O vazio lá dentro.
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0.15, -0.02), Vector3(0.09, 0.12, 0.08)), VOID],
	]


# --- Tronco ---

func _torso() -> Array:
	var chest := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, 0.3, 0.015), Vector3(0.2, 0.235, 0.155))
		# Aresta no meio do peito, como a quilha de um barco.
		return d - 0.026 * maxf(1.0 - absf(p.x) / 0.09, 0.0) * smoothstep(0.0, 0.08, p.z)
	return [
		# Gambeson por baixo: acolchoado em gomos.
		[func(p: Vector3) -> float:
			var d := S.limb(Vector3(p.x, p.y, p.z * 1.3), Vector3(0, -0.04, 0), Vector3(0, 0.4, 0), 0.15, 0.185) * 0.8
			d = S.blend(d, S.limb(p, Vector3(-0.2, 0.46, 0), Vector3(0.2, 0.46, 0), 0.075, 0.075), 0.07)
			return d - 0.006 * absf(sin(atan2(p.x, p.z) * 8.0)), CLOTH_DARK],
		[func(p: Vector3) -> float: return S.between(chest.call(p), p.y, 0.13, 0.47), PLATE],
		# Frisos do peitoral: borda de cima e de baixo.
		[func(p: Vector3) -> float: return minf(
			S.between(chest.call(p) - 0.014, p.y, 0.128, 0.156),
			S.between(chest.call(p) - 0.012, p.y, 0.43, 0.455)), STEEL],
		# Gola de ferro em dois andares.
		[func(p: Vector3) -> float: return minf(
			S.between(S.shell(_tube(p, 0.112 + (0.56 - p.y) * 0.35, 1.05), 0.012), p.y, 0.47, 0.575),
			S.ring(p, Vector3(0, 0.575, 0), 0.11, 0.016)), PLATE_DARK],
		# Lâminas da cintura, por baixo do peitoral.
		[func(p: Vector3) -> float: return _lames(p, 0.145, 3, 0.052, 0.162, 0.006, 1.22), PLATE_DARK],
		# Ombreira grande do braço da espada: cúpula, crista alta e lâminas.
		[func(p: Vector3) -> float:
			var q := p - Vector3(-0.26, 0.45, 0)
			var d := S.between(S.ball(q, Vector3.ZERO, Vector3(0.135, 0.135, 0.15)), q.y, -0.015, 0.2)
			# Vinco no meio da cúpula.
			d -= 0.014 * maxf(1.0 - absf(q.z) / 0.03, 0.0)
			return d, PLATE],
		[func(p: Vector3) -> float:
			var q := p - Vector3(-0.27, 0.45, 0)
			var d := INF
			for i in 3:
				var center := Vector3(-0.012 * i, -0.02 - 0.05 * i, 0)
				var lame := S.ball(q, center, Vector3(0.132 - i * 0.008, 0.075, 0.148 - i * 0.01))
				d = minf(d, S.between(lame, q.y, center.y - 0.05, center.y + 0.01))
			return maxf(d, p.x + 0.19), PLATE_DARK],
		[func(p: Vector3) -> float:
			var q := p - Vector3(-0.2, 0.52, -0.005)
			var fin := absf(q.x + q.y * 0.35) - 0.013
			return maxf(fin, Vector2(q.z * 0.8, q.y).length() - 0.12) * 0.9, STEEL],
		# Lado do toco: capa de couro simples com rebites.
		[func(p: Vector3) -> float:
			var q := p - Vector3(0.25, 0.46, 0)
			var d := S.between(S.ball(q, Vector3.ZERO, Vector3(0.11, 0.1, 0.125)), q.y, -0.05, 0.2)
			return minf(d, S.between(S.ball(q, Vector3(0.012, -0.05, 0), Vector3(0.118, 0.07, 0.13)), q.y, -0.1, -0.035)), LEATHER],
		# Correia que cruza o peito e segura a ombreira.
		[func(p: Vector3) -> float: return maxf(chest.call(p) - 0.02, maxf(absf(p.x * 0.75 + (p.y - 0.3) * -0.66) - 0.022, 0.12 - p.y)) * 0.9, LEATHER_DARK],
		[func(p: Vector3) -> float: return S.box(p, Vector3(0.02, 0.3, 0.2), Vector3(0.032, 0.03, 0.022), 0.006), STEEL],
		# Dois cintos, um deles torto, com fivela e bolsa.
		[func(p: Vector3) -> float: return minf(
			S.between(_tube(p, 0.2, 1.22), p.y, -0.045, 0.002),
			S.between(S.shell(_tube(p, 0.206, 1.2), 0.014), p.y + p.x * 0.28, -0.1, -0.062)) * 0.9, LEATHER],
		[func(p: Vector3) -> float: return S.box(p, Vector3(-0.02, -0.022, 0.172), Vector3(0.036, 0.032, 0.02), 0.006), STEEL],
		[func(p: Vector3) -> float: return S.box(p, Vector3(0.17, -0.075, 0.1), Vector3(0.05, 0.055, 0.04), 0.025), LEATHER_DARK],
	]


## Painel da saia: pano preso na cintura, voltado para `angle`, com `half`
## de abertura para cada lado. Os painéis se sobrepõem e giram sozinhos.
func _skirt(angle: float, half: float, length: float) -> Array:
	var outer := 0.016 if absf(sin(angle)) < 0.5 else 0.0
	var around := func(p: Vector3) -> float: return wrapf(atan2(p.x, p.z) - angle, -PI, PI)
	var cloth := func(p: Vector3) -> float:
		var a: float = around.call(p)
		var down := clampf(-p.y / length, 0.0, 1.0)
		var radius := lerpf(0.176, 0.285, pow(down, 0.8)) + outer + 0.016 * down * sin(a * 9.0 + angle)
		var hem := -length + 0.035 * sin(a * 7.0 + angle * 2.0) + 0.05 * pow(absf(sin(a * 4.0 + 1.0)), 6.0)
		var d := maxf(S.shell(_tube(p, radius, 1.12), 0.0135), (absf(a) - half) * 0.2)
		return S.between(d, p.y, hem, 0.0) * 0.8
	var layers := [[cloth, _cloth(CLOTH if outer > 0.0 else CLOTH_DARK.lightened(0.08), TRIM, length, 0.6)]]
	if outer == 0.0:
		# Placa da coxa por cima do pano, em duas lâminas.
		layers.append([func(p: Vector3) -> float:
			var a: float = around.call(p)
			var d := INF
			for i in 2:
				var high := -0.02 - i * 0.115
				var plate := S.shell(_tube(p, 0.204 + i * 0.012 + (high - p.y) * 0.3, 1.12), 0.0125)
				d = minf(d, S.between(plate, p.y, high - 0.135 + 0.05 * a * a, high))
			return maxf(d, (absf(a) - 0.62) * 0.2) * 0.85, PLATE])
	return layers


## Manto nas costas: casca com dobras fundas e barra rasgada. A origem fica
## na altura dos ombros, de onde os ossos o balançam.
func _cloak() -> Array:
	var angle := func(p: Vector3) -> float: return atan2(p.x, -p.z)
	var cloth := func(p: Vector3) -> float:
		var a: float = angle.call(p)
		var down := clampf(-p.y / CLOAK_M, 0.0, 1.0)
		var fold := sin(a * 7.0) + 0.45 * sin(a * 13.0 + p.y * 3.0)
		var radius := lerpf(0.205, 0.37, pow(down, 0.75)) + (0.006 + 0.026 * down) * fold
		var opening := absf(a) - lerpf(1.75, 1.2, down)
		# Rasgos que sobem da barra.
		var tear := 0.16 * pow(absf(sin(a * 3.7 + 0.8)), 9.0) + 0.05 * absf(sin(a * 8.0))
		var d := maxf(S.shell(Vector2(p.x * 0.9, p.z).length() - radius, 0.0175), opening * 0.2)
		return S.between(d, p.y, -CLOAK_M + tear, 0.03) * 0.7
	var collar := func(p: Vector3) -> float:
		# Rolo de pano em volta dos ombros.
		var d := S.ring(Vector3(p.x * 0.86, p.y - 0.03 * cos(angle.call(p)), p.z), Vector3(0, 0.02, 0), 0.195, 0.036 + 0.006 * sin(float(angle.call(p)) * 12.0))
		return maxf(d, (absf(angle.call(p)) - 2.0) * 0.18) * 0.85
	var base := _cloth(CLOAK, TRIM, CLOAK_M, 0.5)
	var paint := func(p: Vector3, n: Vector3) -> Color:
		# Crista da dobra clara e fundo escuro: sem isso, de costas o manto
		# vira uma mancha só.
		var ridge := sin(float(angle.call(p)) * 7.0)
		var color: Color = base.call(p, n)
		return Color(color.lightened(0.35 * ridge) if ridge > 0.0 else color.darkened(-0.6 * ridge), color.a)
	return [[cloth, paint], [collar, TRIM]]


## Cachecol: duas voltas no pescoço e o nó.
func _scarf() -> Array:
	return [[func(p: Vector3) -> float:
		var d := S.ring(Vector3(p.x, p.y - p.z * 0.2, p.z), Vector3(0, 0.0, 0.0), 0.145, 0.042)
		d = minf(d, S.ring(Vector3(p.x, p.y + p.x * 0.22, p.z), Vector3(0, 0.05, 0.005), 0.135, 0.034))
		d = S.blend(d, S.ball(p, Vector3(0.07, -0.03, 0.15), Vector3(0.05, 0.045, 0.04)), 0.025)
		return d + 0.005 * sin(atan2(p.x, p.z) * 7.0 + p.y * 45.0), SCARF]]


## As duas pontas soltas nas costas, que balançam com ossos.
func _scarf_tails() -> Array:
	return [[func(p: Vector3) -> float:
		var d := INF
		for tail in 2:
			var side := 0.1 if tail == 0 else -0.02
			var length := TAILS_M if tail == 0 else 0.56
			var t := clampf(-p.y / length, 0.0, 1.0)
			var x := p.x - side - 0.03 * sin(t * 5.0 + tail)
			var z := p.z + 0.02 * tail - 0.014 * sin(p.x * 46.0)
			var strip := maxf(absf(x) - lerpf(0.04, 0.075, t), absf(z) - 0.014)
			d = minf(d, S.between(strip, p.y, -length + 0.07 * absf(sin(p.x * 34.0)), 0.04) * 0.75)
		return d, func(p: Vector3, _n: Vector3) -> Color: return Color(SCARF, 1.0 - 0.6 * clampf(-p.y / TAILS_M, 0.0, 1.0))]]


## Faixa vermelha na cintura, com a ponta caída ao lado.
func _sash() -> Array:
	return [[func(p: Vector3) -> float:
		var d := S.between(S.shell(_tube(p, 0.2 + 0.004 * sin(p.y * 160.0), 1.2), 0.016), p.y - p.x * 0.12, 0.004, 0.058)
		d = minf(d, S.ball(p, Vector3(0.11, 0.03, 0.165), Vector3(0.035, 0.035, 0.03)))
		for end in 2:
			var length := 0.4 if end == 0 else 0.27
			var x := p.x - 0.12 - end * 0.05 + p.y * 0.05
			var z := p.z - 0.185 + p.y * 0.26
			var strip := maxf(absf(x) - lerpf(0.022, 0.04, -p.y / length), absf(z) - 0.0135)
			d = minf(d, S.between(strip, p.y, -length + 0.04 * absf(sin(p.x * 50.0)), 0.04) * 0.85)
		return d, func(p: Vector3, _n: Vector3) -> Color: return Color(RED, 1.0 - 0.4 * clampf(-p.y / 0.4, 0.0, 1.0))]]


# --- Braços ---

## Ombro até o cotovelo: manga de malha com um avambraço de placa em cima.
func _upper_arm() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, ELBOW, 0.082, 0.062) + _folds(p, 0.006), CLOTH_DARK],
		[func(p: Vector3) -> float: return S.between(S.shell(S.limb(p, Vector3.ZERO, ELBOW, 0.092, 0.074), 0.011), p.y, -0.22, -0.1), PLATE_DARK],
		[func(p: Vector3) -> float: return S.ring(p, Vector3(0, -0.215, 0), 0.078, 0.013), LEATHER],
	]


## Cotoveleira com asa, braçadeira e luva fechada; a origem é o cotovelo.
func _forearm() -> Array:
	var fist := Vector3(0, -0.3, 0.015)
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.25, 0.01), 0.058, 0.045), CLOTH_DARK],
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0, -0.012), Vector3(0.076, 0.07, 0.08))
			# Asa de fora, para desviar lâminas.
			return minf(d, maxf(absf(p.y + p.x * 0.2) - 0.013, Vector2((p.x + 0.07) * 1.1, p.z).length() - 0.068)), PLATE],
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3(0, -0.07, 0), Vector3(0, -0.22, 0.01), 0.07, 0.052)
			return S.between(d - 0.01 * maxf(1.0 - absf(p.x) / 0.02, 0.0), p.y, -0.225, -0.07), PLATE_DARK],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, -0.11, 0.003), 0.066, 0.011), S.ring(p, Vector3(0, -0.18, 0.007), 0.06, 0.011)), LEATHER],
		# Punho largo da luva e os dedos fechados em volta do cabo.
		[func(p: Vector3) -> float: return S.between(S.shell(_tube(p - Vector3(0, 0, 0.012), 0.052 + (p.y + 0.26) * 0.35), 0.012), p.y, -0.262, -0.205) * 0.9, PLATE],
		[func(p: Vector3) -> float:
			var d := S.ball(p, fist, Vector3(0.046, 0.05, 0.052))
			for finger in 4:
				var z := fist.z + (finger - 1.5) * 0.024
				d = S.blend(d, S.limb(p, Vector3(-0.04, -0.3, z), Vector3(0.03, -0.335, z), 0.015, 0.014), 0.006)
			return d, LEATHER],
	]


## Manga rasgada e vazia, amarrada com uma tira.
func _arm_stump() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.13, 0), 0.082, 0.07) + _folds(p, 0.005), CLOTH],
		[func(p: Vector3) -> float: return S.ring(p, Vector3(0, -0.15, 0), 0.07, 0.015), LEATHER],
		[func(p: Vector3) -> float:
			var a := atan2(p.x, p.z)
			var tube := S.shell(Vector2(p.x, p.z * 1.5).length() - 0.064 - 0.014 * sin(a * 5.0), 0.0135)
			return S.between(tube, p.y, -0.33 + 0.08 * absf(sin(a * 2.0 + 0.5)), -0.14) * 0.7,
			func(p: Vector3, _n: Vector3) -> Color: return Color(CLOTH_DARK, 1.0 - 0.6 * smoothstep(0.16, 0.34, -p.y))],
	]


func _vein(p: Vector3) -> float:
	return maxf(sin(atan2(p.x, p.z) * 4.0 + p.y * 26.0), 0.0)


func _demon_skin(p: Vector3, n: Vector3) -> Color:
	return DEMON.lerp(Color("#7a8498"), _vein(p) * 0.6 + maxf(n.y, 0.0) * 0.2)


func _demon_upper() -> Array:
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, DEMON_ELBOW, 0.1, 0.066)
			d = S.blend(d, S.ball(p, Vector3(0.03, -0.1, 0.02), Vector3(0.085, 0.12, 0.085)), 0.05)
			return d - 0.011 * _vein(p), _demon_skin],
		# Espinhos que furam o ombro.
		[func(p: Vector3) -> float:
			var d := INF
			for spike in 3:
				var at := Vector3(0.05, 0.02 - spike * 0.09, -0.05)
				d = minf(d, S.limb(p, at, at + Vector3(0.05, 0.07, -0.11 + spike * 0.02), 0.03, 0.007))
			return d, CLAW],
	]


func _demon_forearm() -> Array:
	var wrist := Vector3(-0.01, -0.36, 0.02)
	return [
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3.ZERO, wrist, 0.074, 0.05)
			d = S.blend(d, S.ball(p, Vector3(0, -0.12, -0.01), Vector3(0.085, 0.13, 0.08)), 0.04)
			d -= 0.011 * _vein(p)
			d = S.blend(d, S.ball(p, Vector3(0, -0.43, 0.03), Vector3(0.068, 0.07, 0.045)), 0.03)
			for finger in 4:
				var x := (finger - 1.5) * 0.038
				d = S.blend(d, S.limb(p, Vector3(x, -0.47, 0.04), Vector3(x * 1.5, -0.55, 0.09), 0.022, 0.017), 0.01)
			return S.blend(d, S.limb(p, Vector3(-0.05, -0.42, 0.04), Vector3(-0.1, -0.48, 0.1), 0.022, 0.017), 0.01), _demon_skin],
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3(-0.1, -0.48, 0.1), Vector3(-0.1, -0.55, 0.14), 0.018, 0.006)
			for finger in 4:
				var x := (finger - 1.5) * 0.057
				d = minf(d, S.limb(p, Vector3(x, -0.55, 0.09), Vector3(x * 1.1, -0.66, 0.08), 0.018, 0.006))
			# Lâmina de osso que sai do cotovelo.
			return minf(d, S.limb(p, Vector3(0.01, -0.02, -0.05), Vector3(0.02, 0.06, -0.24), 0.036, 0.007)), CLAW],
	]


# --- Pernas ---

func _thigh() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.45, 0.0), 0.1, 0.07) + _folds(p, 0.008), CLOTH_DARK],
		[func(p: Vector3) -> float:
			var d := S.shell(S.limb(p, Vector3.ZERO, Vector3(0, -0.45, 0), 0.112, 0.084), 0.012)
			d = maxf(d, 0.01 - p.z) - 0.01 * maxf(1.0 - absf(p.x) / 0.02, 0.0)
			return S.between(d, p.y, -0.38, -0.12), PLATE_DARK],
		[func(p: Vector3) -> float: return S.ring(p, Vector3(0, -0.3, 0), 0.09, 0.013), LEATHER],
	]


## Joelheira, caneleira com aresta e panturrilha de couro; a origem é o joelho.
func _shin() -> Array:
	var calf := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0), 0.068, 0.046)
		return S.blend(d, S.ball(p, Vector3(0, -0.13, -0.025), Vector3(0.062, 0.12, 0.062)), 0.04)
	return [
		[calf, LEATHER],
		[func(p: Vector3) -> float:
			var d := S.shell(calf.call(p) - 0.014, 0.012)
			d = maxf(d, 0.0 - p.z) - 0.018 * maxf(1.0 - absf(p.x) / 0.028, 0.0) * smoothstep(0.0, 0.04, p.z)
			return S.between(d, p.y, -0.39, -0.06), PLATE],
		[func(p: Vector3) -> float:
			var d := S.ball(p, Vector3(0, 0.005, 0.03), Vector3(0.078, 0.085, 0.072))
			# Bico da joelheira e a asa do lado de fora.
			d = S.blend(d, S.limb(p, Vector3(0, 0.0, 0.08), Vector3(0, 0.012, 0.118), 0.028, 0.008), 0.02)
			return minf(d, maxf(absf(p.y) - 0.013, Vector2(p.x - 0.07, (p.z - 0.01) * 0.9).length() - 0.056)), STEEL],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, -0.15, -0.012), 0.076, 0.012), S.ring(p, Vector3(0, -0.28, -0.004), 0.064, 0.012)), LEATHER_DARK],
	]


## Bota com lâminas no peito do pé; a origem é o tornozelo e a sola fica
## 7 cm abaixo.
func _foot() -> Array:
	var boot := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0, -0.035, 0.07), Vector3(0.056, 0.055, 0.145))
		d = S.blend(d, S.limb(p, Vector3(0, 0.03, -0.005), Vector3(0, -0.03, -0.02), 0.052, 0.052), 0.04)
		return maxf(d, -0.062 - p.y)
	return [
		[boot, LEATHER],
		[func(p: Vector3) -> float:
			var step := 0.008 * (1.0 - fposmod((p.z - 0.02) / 0.042, 1.0))
			return maxf(boot.call(p) - 0.006 - step, maxf(0.025 - p.z, -0.035 - p.y)) * 0.85, PLATE_DARK],
		[func(p: Vector3) -> float: return maxf(S.ball(p, Vector3(0, -0.05, 0.065), Vector3(0.064, 0.05, 0.155)), maxf(-0.074 - p.y, p.y + 0.05)), LEATHER_DARK],
		[func(p: Vector3) -> float: return S.box(p, Vector3(0, -0.055, -0.05), Vector3(0.04, 0.02, 0.03), 0.006), LEATHER_DARK],
	]


## Da coxa para baixo é madeira torneada com ferragens, sem joelho.
func _prosthetic() -> Array:
	var wood := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3(0, -0.3, 0), Vector3(0, -0.82, 0), 0.066, 0.034)
		# Anéis do torno.
		return d - 0.018 * exp(-pow((p.y + 0.56) * 14.0, 2.0)) - 0.01 * exp(-pow((p.y + 0.66) * 26.0, 2.0))
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.28, 0), 0.1, 0.086) + _folds(p, 0.007), CLOTH_DARK],
		# Copo de couro que recebe o toco, com correias.
		[func(p: Vector3) -> float: return S.between(S.limb(p, Vector3(0, -0.2, 0), Vector3(0, -0.36, 0), 0.104, 0.08), p.y, -0.4, -0.22), LEATHER],
		[func(p: Vector3) -> float: return minf(S.ring(p, Vector3(0, -0.23, 0), 0.1, 0.015), S.ring(p, Vector3(0, -0.36, 0), 0.084, 0.015)), PLATE],
		[wood, func(p: Vector3, _n: Vector3) -> Color: return WOOD.darkened(0.18 * (0.5 + 0.5 * sin(p.y * 24.0 + sin(atan2(p.x, p.z) * 5.0) * 2.0)))],
		# Dois tirantes de ferro e a ponteira.
		[func(p: Vector3) -> float: return minf(
			S.limb(Vector3(absf(p.x), p.y, p.z), Vector3(0.082, -0.3, 0.01), Vector3(0.046, -0.7, 0.0), 0.014, 0.0125),
			S.ring(p, Vector3(0, -0.7, 0), 0.044, 0.015)), PLATE_DARK],
		[func(p: Vector3) -> float: return maxf(S.limb(p, Vector3(0, -0.8, 0), Vector3(0, -0.87, 0), 0.04, 0.054), -0.885 - p.y), STEEL],
	]


# --- Arma provisória: espada longa; o punho fica na origem ---

func _blade() -> Array:
	return [
		[func(p: Vector3) -> float:
			var along := clampf((p.z - 0.12) / 1.12, 0.0, 1.0)
			var half_width := lerpf(0.05, 0.034, along) * (1.0 - smoothstep(0.88, 1.0, along) * 0.9)
			# Losango: fio dos dois lados e sulco no meio.
			var edge := absf(p.x) / half_width + absf(p.y) / 0.02 - 1.0
			var d := maxf(edge * 0.016, maxf(0.1 - p.z, p.z - 1.27))
			return maxf(d, -S.box(p, Vector3(0, 0.022, 0.5), Vector3(0.008, 0.01, 0.3), 0.004)), STEEL],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, 0, -0.16), Vector3(0, 0, 0.1), 0.02, 0.024), LEATHER_DARK],
		# Guarda caída para a frente e o pomo.
		[func(p: Vector3) -> float:
			var q := Vector3(absf(p.x), p.y, p.z)
			var d := S.limb(q, Vector3(0, 0, 0.1), Vector3(0.16, 0, 0.14), 0.026, 0.016)
			return minf(d, S.ball(p, Vector3(0, 0, -0.2), Vector3(0.036, 0.036, 0.036))), PLATE],
	]


## Escudo provisório: tábuas, aro de ferro e umbigo. A mão fica na origem,
## atrás dele, e a frente é +Z.
func _shield() -> Array:
	# Levemente curvo, como uma tampa.
	var front := func(p: Vector3) -> float: return p.z - 0.055 + Vector2(p.x, p.y).length_squared() * 0.45
	return [
		[func(p: Vector3) -> float:
			var plank := 0.005 * smoothstep(0.012, 0.0, absf(fposmod(p.x + 0.05, 0.1) - 0.05))
			return maxf(Vector2(p.x, p.y).length() - 0.275, absf(front.call(p)) - 0.016 + plank) * 0.9,
			func(p: Vector3, _n: Vector3) -> Color: return WOOD.darkened(0.25 + 0.2 * sin(floorf((p.x + 0.05) / 0.1) * 2.4) + 0.08 * sin(p.y * 40.0 + p.x * 9.0))],
		[func(p: Vector3) -> float: return Vector2(Vector2(p.x, p.y).length() - 0.28, front.call(p)).length() - 0.022, PLATE],
		[func(p: Vector3) -> float: return S.ball(p, Vector3(0, 0, 0.055), Vector3(0.075, 0.075, 0.05)), STEEL],
		[func(p: Vector3) -> float: return maxf(absf(p.y) - 0.022, maxf(Vector2(p.x, p.y).length() - 0.27, absf(front.call(p)) - 0.026)), PLATE_DARK],
	]
