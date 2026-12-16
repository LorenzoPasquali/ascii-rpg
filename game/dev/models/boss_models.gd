extends RefCounted
## Chefes. Cada parte nasce com a origem na sua junta, de frente para +Z.
##
## arm_demon, o do prólogo: um corpo seco e curvado que carrega um braço só,
## enorme. É o braço que o personagem vai recuperar, com o mesmo desenho.

const OUT := "res://bosses/meshes/"
const S := preload("res://dev/sdf_mesher.gd")
const HERO := preload("res://dev/models/hero_models.gd")
const LOST := preload("res://dev/models/enemy_models.gd")

const SKIN := Color("#a9a8a6")
const SKIN_DARK := Color("#74777e")
const DEMON := Color("#343a48")
const SINEW := Color("#7f8a9e")
const BONE := Color("#cfcec6")
const ROPE := Color("#4a463f")
const IRON_DARK := Color("#555f6d")
const VOID := Color("#05060a")
const PALE := Color("#e6eef6")

## O braço dele é o do personagem, deste tamanho.
const ARM_SCALE := 2.6

var _hero := HERO.new()
var _lost := LOST.new()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("arm_demon_torso", _bearer_torso(), _box(-0.72, -0.2, -0.8, 0.95, 1.5, 0.55), 0.036, 0.24)
	_save("arm_demon_head", _bearer_head(), _box(-0.42, -0.25, -0.4, 0.42, 0.95, 0.42), 0.024, 0.4)
	_save("arm_demon_rags", _lost._rags(0.33, 0.85), _box(-0.62, -0.98, -0.58, 0.62, 0.1, 0.58), 0.03, 0.12)
	_save("arm_demon_thigh", _lost._thigh(0.6, 0.15, Color("#646b75")), _box(-0.24, -0.72, -0.24, 0.24, 0.2, 0.24), 0.03, 0.3)
	_save("arm_demon_shin", _big_shin(), _box(-0.24, -0.76, -0.26, 0.24, 0.2, 0.46), 0.026, 0.35)
	_save("arm_demon_stump", _stump(), _box(-0.24, -0.56, -0.24, 0.24, 0.24, 0.24), 0.026, 0.3)
	_save("arm_demon_arm", _scaled(_hero._demon_upper(), ARM_SCALE), _big(-0.16, -0.42, -0.26, 0.28, 0.28, 0.18), 0.026, 0.2)
	_save("arm_demon_forearm", _scaled(_hero._demon_forearm(), ARM_SCALE), _big(-0.14, -0.36, -0.26, 0.18, 0.22, 0.14), 0.023, 0.2)
	_save("arm_demon_hand", _scaled(_hero._demon_hand(), ARM_SCALE), _big(-0.12, -0.28, -0.11, 0.07, 0.13, 0.16), 0.022, 0.4)


func _box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _big(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0) * ARM_SCALE, Vector3(x1 - x0, y1 - y0, z1 - z0) * ARM_SCALE)


## `keep`: parte dos triângulos que fica depois de simplificar.
func _save(name: String, layers: Array, bounds: AABB, cell: float, keep: float) -> void:
	var sdf := func(p: Vector3) -> float:
		var d := INF
		for layer: Array in layers:
			d = minf(d, layer[0].call(p))
		return d
	var paint := func(p: Vector3, n: Vector3) -> Color:
		var nearest := INF
		var color: Variant = SKIN
		for layer: Array in layers:
			var d: float = layer[0].call(p)
			if d < nearest:
				nearest = d
				color = layer[1]
		return color.call(p, n) if color is Callable else color
	var mesh := S.build(sdf, bounds, cell, paint, 0.45)
	mesh = S.simplified(mesh, keep)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## O mesmo desenho, `size` vezes maior.
func _scaled(layers: Array, size: float) -> Array:
	var made := []
	for layer: Array in layers:
		var shape: Callable = layer[0]
		var color: Variant = layer[1]
		made.append([func(p: Vector3) -> float: return shape.call(p / size) * size,
			(func(p: Vector3, n: Vector3) -> Color: return color.call(p / size, n)) if color is Callable else color])
	return made


func _skin(p: Vector3, n: Vector3) -> Color:
	var stain := sin(p.x * 13.0 + sin(p.y * 9.0) * 2.0) * sin(p.y * 8.0 + p.z * 12.0)
	return SKIN.darkened(0.16 + 0.16 * stain - 0.12 * n.y)


# --- arm_demon ---

## Costelas à mostra e um ombro que o braço tomou: a carne escura sobe pelo
## pescoço e desce pelas costelas, como raiz.
func _bearer_torso() -> Array:
	var body := func(p: Vector3) -> float:
		var d := S.limb(p, Vector3(0, -0.04, 0), Vector3(0, 0.45, -0.06), 0.23, 0.2)
		d = S.blend(d, S.ball(p, Vector3(0, 0.78, -0.06), Vector3(0.4, 0.4, 0.3)), 0.12)
		d = S.blend(d, S.limb(p, Vector3(-0.4, 1.0, -0.02), Vector3(0.45, 1.04, -0.02), 0.13, 0.17), 0.12)
		return S.blend(d, S.ball(p, Vector3(0.06, 1.02, -0.24), Vector3(0.34, 0.26, 0.24)), 0.14)
	var ribs := func(p: Vector3) -> float:
		var inside := smoothstep(0.42, 0.5, p.y) * smoothstep(0.98, 0.9, p.y)
		return 0.03 * inside * maxf(sin((p.y + absf(p.x) * 0.5) * 48.0), 0.0)
	var taken := func(p: Vector3) -> float:
		var d := S.ball(p, Vector3(0.5, 1.02, -0.02), Vector3(0.32, 0.3, 0.32))
		for i in 5:
			var down := Vector3(0.22 - i * 0.02, 0.72 - i * 0.07, 0.24 - i * 0.14)
			d = S.blend(d, S.limb(p, Vector3(0.44, 0.98, 0.12 - i * 0.07), down, 0.085, 0.022), 0.05)
		d = S.blend(d, S.limb(p, Vector3(0.42, 1.12, 0.02), Vector3(0.06, 1.2, 0.06), 0.1, 0.05), 0.07)
		return d - 0.012 * sin(p.y * 26.0 + p.x * 19.0 + p.z * 11.0)
	var layers := [
		[func(p: Vector3) -> float: return body.call(p) - ribs.call(p), _skin],
		[taken, func(p: Vector3, n: Vector3) -> Color:
			return DEMON.lerp(SINEW, 0.35 + 0.35 * sin(p.y * 26.0 + p.x * 19.0 + p.z * 11.0)).lightened(maxf(n.y, 0.0) * 0.1)],
		# Corda que já foi uma veste, cruzada no peito.
		[func(p: Vector3) -> float:
			var band := minf(absf(p.x * 0.7 + p.y * 0.71 - 0.5), absf(p.y - 0.28 - p.x * 0.12)) - 0.028
			return maxf(band, absf(body.call(p) - 0.02) - 0.028) * 0.8, ROPE],
	]
	# Espinha que rompeu a pele, maior perto do braço.
	for i in 7:
		var at := Vector3(0.015 * i, 0.22 + i * 0.145, -0.24 - 0.2 * sin(minf(i * 0.42, 2.2)))
		var long := 0.12 + 0.045 * i
		layers.append([func(p: Vector3) -> float:
			return _hero._horn(p, at, at + Vector3(0.02, long * 0.5, -long * 0.8), at + Vector3(0.03, long * 1.3, -long * 1.0), 0.036 + i * 0.005),
			_hero._bone(at, long * 1.3)])
	# Coroa de espinhos no ombro tomado.
	for i in 4:
		var a := -0.9 + i * 0.62
		var root := Vector3(0.6 + 0.08 * cos(a), 1.22, -0.04 + 0.22 * sin(a))
		var long := 0.34 - 0.05 * absf(i - 1.2)
		layers.append([func(p: Vector3) -> float:
			return _hero._horn(p, root, root + Vector3(0.12, long * 0.7, 0.1 * sin(a)), root + Vector3(0.1, long * 1.35, 0.26 * sin(a)), 0.06),
			_hero._bone(root, long)])
	return layers


## Caveira comprida, sem queixo, com um chifre inteiro e outro partido.
func _bearer_head() -> Array:
	var skull := func(p: Vector3) -> float:
		var d := S.blend(S.ball(p, Vector3(0, 0.2, -0.03), Vector3(0.17, 0.2, 0.2)), S.ball(p, Vector3(0, 0.05, 0.13), Vector3(0.1, 0.16, 0.14)), 0.08)
		d = S.blend(d, S.limb(p, Vector3(-0.1, 0.2, 0.13), Vector3(0.1, 0.2, 0.13), 0.05, 0.05), 0.03)
		for side: float in [-1.0, 1.0]:
			d = S.carve(d, S.ball(p, Vector3(side * 0.075, 0.13, 0.19), Vector3(0.048, 0.045, 0.08)))
		return S.carve(d, S.ball(p, Vector3(0, 0.02, 0.27), Vector3(0.022, 0.05, 0.05)))
	return [
		[skull, func(p: Vector3, n: Vector3) -> Color:
			for side: float in [-1.0, 1.0]:
				if p.distance_to(Vector3(side * 0.075, 0.13, 0.17)) < 0.068 and p.z > 0.1:
					return VOID
			var crack := absf(sin(p.x * 34.0 + sin(p.y * 27.0) * 1.6))
			return BONE.darkened(0.1 + (0.35 if crack < 0.09 else 0.0) + 0.12 * maxf(-n.y, 0.0))],
		# Um ponto de luz fria no fundo de cada olho.
		[func(p: Vector3) -> float:
			return minf(S.ball(p, Vector3(-0.072, 0.13, 0.155), Vector3.ONE * 0.026), S.ball(p, Vector3(0.072, 0.13, 0.155), Vector3.ONE * 0.026)), PALE],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 7:
				var x := (i - 3) * 0.026
				d = minf(d, S.limb(p, Vector3(x, -0.06, 0.2 - absf(x) * 0.7), Vector3(x * 1.1, -0.14 - 0.02 * (i % 2), 0.2 - absf(x) * 0.7), 0.015, 0.006))
			return d, BONE],
		[func(p: Vector3) -> float: return _hero._horn(p, Vector3(-0.13, 0.28, 0.0), Vector3(-0.4, 0.4, 0.02), Vector3(-0.3, 0.86, 0.12), 0.062), _hero._bone(Vector3(-0.13, 0.28, 0.0), 0.5)],
		[func(p: Vector3) -> float:
			var d := S.limb(p, Vector3(0.13, 0.28, 0.0), Vector3(0.28, 0.38, 0.02), 0.062, 0.05)
			return maxf(d, (p.x - 0.27) + 0.03 * sin(p.y * 70.0)), _hero._bone(Vector3(0.1, 0.24, 0.0), 0.3)],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, -0.2, -0.1), Vector3(0, 0.1, -0.06), 0.1, 0.09), _skin],
	]


## Canela seca com o grilhão que ele arrancou.
func _big_shin() -> Array:
	var layers: Array = _scaled(_lost._shin(0.38, 0.06, true), 1.5)
	layers.append([func(p: Vector3) -> float: return S.ring(p, Vector3(0, -0.5, 0), 0.085, 0.034), IRON_DARK])
	for i in 2:
		layers.append([func(p: Vector3) -> float:
			var q := p - Vector3(0.08 + i * 0.055, -0.56 - i * 0.05, 0.05)
			return Vector2(Vector2(q.x, q.y).length() - 0.035, q.z).length() - 0.013, IRON_DARK])
	return layers


func _stump() -> Array:
	return [
		[func(p: Vector3) -> float: return S.limb(p, Vector3.ZERO, Vector3(0, -0.36, 0), 0.13, 0.085), _skin],
		[func(p: Vector3) -> float:
			var d := INF
			for i in 3:
				d = minf(d, S.ring(Vector3(p.x, p.y + p.x * 0.3, p.z), Vector3(0, -0.24 - i * 0.055, 0), 0.1 - i * 0.006, 0.03))
			return d, func(p: Vector3, _n: Vector3) -> Color: return Color("#b3b1a6").darkened(0.15 + 0.2 * absf(sin(p.y * 50.0)))],
		[func(p: Vector3) -> float: return S.limb(p, Vector3(0, -0.4, 0), Vector3(0.02, -0.5, 0.02), 0.03, 0.012), BONE],
	]
