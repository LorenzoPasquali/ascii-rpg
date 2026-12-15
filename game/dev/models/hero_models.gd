extends RefCounted
## Partes do personagem. Cada uma nasce com a origem na sua junta, de frente
## para +Z, com a esquerda do personagem em +X.

const OUT := "res://player/rig/parts/meshes/"
const S := preload("res://dev/sdf_mesher.gd")

const CLOTH := Color("#8d97a5")
const CLOTH_DARK := Color("#4a525e")
const CLOAK := Color("#5c6674")
const LEATHER := Color("#6e6257")
const IRON := Color("#a9b4c2")
const STEEL := Color("#dfe7f2")
const WOOD := Color("#9c8f7d")
const SKIN := Color("#b3a89c")
const VOID := Color("#05060a")
const RED := Color("#a01010")
const DEMON := Color("#343a48")
const CLAW := Color("#e9edf2")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save("hood", _hood, AABB(Vector3(-0.32, -0.16, -0.4), Vector3(0.64, 0.72, 0.66)), 0.02, _paint_hood)
	_save("torso", _torso, AABB(Vector3(-0.5, -0.5, -0.36), Vector3(1.0, 1.26, 0.76)), 0.026, _paint_torso)
	_save("cloak", _cloak, AABB(Vector3(-0.6, -1.36, -0.62), Vector3(1.2, 1.5, 0.78)), 0.028, _cloth(CLOAK, 1.15))
	_save("scarf", _scarf, AABB(Vector3(-0.34, -0.85, -0.5), Vector3(0.68, 1.02, 0.78)), 0.018, _cloth(RED, 0.72))
	_save("sash", _sash, AABB(Vector3(-0.3, -0.5, -0.28), Vector3(0.62, 0.66, 0.6)), 0.018, _flat(RED))
	_save("arm", _arm, AABB(Vector3(-0.18, -0.74, -0.18), Vector3(0.36, 0.9, 0.42)), 0.016, _paint_arm)
	_save("arm_stump", _arm_stump, AABB(Vector3(-0.18, -0.46, -0.18), Vector3(0.36, 0.62, 0.36)), 0.016, _paint_stump)
	_save("arm_demon", _arm_demon, AABB(Vector3(-0.22, -1.06, -0.36), Vector3(0.46, 1.24, 0.7)), 0.016, _paint_demon)
	_save("thigh", _thigh, AABB(Vector3(-0.2, -0.54, -0.2), Vector3(0.4, 0.68, 0.4)), 0.018, _paint_thigh)
	_save("shin", _shin, AABB(Vector3(-0.16, -0.5, -0.2), Vector3(0.32, 0.64, 0.46)), 0.016, _paint_shin)
	_save("leg_prosthetic", _prosthetic, AABB(Vector3(-0.2, -0.9, -0.2), Vector3(0.4, 1.04, 0.42)), 0.018, _paint_prosthetic)
	_save("blade", _blade, AABB(Vector3(-0.2, -0.08, -0.34), Vector3(0.4, 0.16, 1.66)), 0.012, _paint_blade)


func _save(name: String, sdf: Callable, bounds: AABB, cell: float, paint: Callable) -> void:
	var mesh := S.build(sdf, bounds, cell, paint)
	ResourceSaver.save(mesh, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.surface_get_array_index_len(0) / 3, " triângulos")


## Pano preso em cima e solto embaixo, com `length` de comprimento.
func _cloth(color: Color, length: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		return Color(color, 1.0 - smoothstep(0.1, 1.0, -p.y / length))


func _flat(color: Color) -> Callable:
	return func(_p: Vector3, _n: Vector3) -> Color: return color


## Ondulação barata para tecido e couro.
func _folds(p: Vector3, amount: float) -> float:
	return (sin(p.y * 31.0 + sin(p.x * 17.0) * 2.0) + sin(p.x * 27.0 + p.z * 23.0)) * 0.5 * amount


# --- Cabeça ---

func _hood(p: Vector3) -> float:
	var d := S.ball(p, Vector3(0, 0.16, -0.02), Vector3(0.165, 0.2, 0.185))
	d = S.blend(d, S.limb(p, Vector3(0, 0.25, -0.09), Vector3(0, 0.27, -0.27), 0.1, 0.03), 0.08)
	# Gola larga que cai nos ombros.
	d = S.blend(d, S.ball(p, Vector3(0, -0.02, -0.02), Vector3(0.22, 0.09, 0.19)), 0.07)
	d += _folds(p, 0.006)
	# Aba marcada e a cavidade onde estaria o rosto.
	var opening := S.ball(p, Vector3(0, 0.13, 0.16), Vector3(0.115, 0.15, 0.2))
	d = minf(d, maxf(absf(opening) - 0.014, d - 0.018))
	return S.carve(d, opening)


func _paint_hood(p: Vector3, n: Vector3) -> Color:
	if S.ball(p, Vector3(0, 0.13, 0.16), Vector3(0.115, 0.15, 0.2)) < 0.006 and p.z < 0.15:
		return VOID
	return CLOTH.lerp(CLOTH_DARK, clampf(0.5 - n.y * 0.6, 0.0, 0.8))


# --- Tronco ---

func _torso(p: Vector3) -> float:
	var q := Vector3(p.x, p.y, p.z * 1.35)
	var d := S.limb(q, Vector3(0, 0.02, 0), Vector3(0, 0.44, 0), 0.165, 0.235) * 0.8
	# Saiote que abre e termina em farrapos.
	var angle := atan2(p.x, p.z)
	var hem := -0.4 + 0.05 * sin(angle * 5.0) + 0.03 * sin(angle * 11.0 + 1.0)
	var skirt := Vector2(p.x, p.z * 1.15).length() - lerpf(0.16, 0.29, clampf(-p.y / 0.42, 0.0, 1.0)) - 0.014 * sin(angle * 9.0)
	skirt = maxf(absf(skirt) - 0.026, maxf(p.y - 0.06, hem - p.y)) * 0.8
	d = S.blend(d, skirt, 0.04)
	# Ombreiras em duas lâminas, uma maior que a outra.
	for side: float in [-1.0, 1.0]:
		var size := 1.15 if side < 0.0 else 0.9
		for plate in 2:
			var center := Vector3(side * (0.25 + plate * 0.055), 0.56 - plate * 0.07, 0.0)
			var shell := S.ball(p, center, Vector3(0.13, 0.085, 0.145) * size)
			d = minf(d, shell)
	# Peitoral com aresta no meio.
	var plate_d := S.ball(p, Vector3(0, 0.36, 0.06), Vector3(0.2, 0.2, 0.14)) - 0.012 * (1.0 - minf(absf(p.x) / 0.05, 1.0))
	d = minf(d, plate_d)
	# Cinto.
	d = minf(d, S.ring(Vector3(p.x, p.y, p.z * 1.2), Vector3(0, 0.02, 0), 0.165, 0.032))
	return d


func _paint_torso(p: Vector3, _n: Vector3) -> Color:
	if absf(p.x) > 0.17 and p.y > 0.38:
		return IRON
	if S.ball(p, Vector3(0, 0.36, 0.06), Vector3(0.2, 0.2, 0.14)) < 0.02 and p.z > 0.0:
		return IRON.lerp(CLOTH, 0.25)
	if absf(p.y - 0.02) < 0.035:
		return LEATHER
	return CLOTH_DARK if p.y < 0.0 else CLOTH


## Manto nas costas: casca fina, com dobras fundas e barra rasgada. A
## origem fica na altura dos ombros, para balançar dali.
func _cloak(p: Vector3) -> float:
	var down := clampf(-p.y / 1.15, 0.0, 1.0)
	var angle := atan2(p.x, -p.z)
	var radius := lerpf(0.22, 0.42, down) + 0.03 * down * sin(angle * 8.0) + 0.012 * sin(angle * 17.0 + p.y * 4.0)
	var shell := absf(Vector2(p.x * 0.92, p.z).length() - radius) - 0.034
	var opening := absf(angle) - lerpf(2.0, 1.25, down)
	var hem := -1.16 + 0.09 * sin(angle * 4.0 + 0.6) + 0.06 * absf(sin(angle * 9.0))
	var d := maxf(shell, maxf(opening * 0.2, maxf(p.y - 0.06, hem - p.y)))
	return d * 0.7


## Cachecol vermelho: volta no pescoço e duas pontas soltas nas costas.
func _scarf(p: Vector3) -> float:
	var d := S.ring(Vector3(p.x, p.y - p.z * 0.25, p.z), Vector3(0, 0.02, 0.0), 0.165, 0.05)
	d = S.blend(d, S.ball(p, Vector3(0.06, -0.03, 0.16), Vector3(0.08, 0.06, 0.05)), 0.04)
	for tail in 2:
		var side := 0.1 if tail == 0 else -0.04
		var length := 0.72 if tail == 0 else 0.5
		var t := clampf(-p.y / length, 0.0, 1.0)
		var center := Vector3(side + 0.05 * sin(t * 5.0 + tail), p.y, -0.2 - 0.2 * t)
		var strip := Vector2((p.x - center.x) / lerpf(1.0, 1.7, t), p.z - center.z - 0.02 * sin(p.x * 30.0))
		var flat := maxf(absf(strip.x) - 0.05, absf(strip.y) - 0.024)
		d = minf(d, maxf(flat, maxf(p.y, -length - p.y + 0.05 * sin(p.x * 40.0))) * 0.7)
	return d + _folds(p, 0.006)


## Faixa vermelha na cintura, com a ponta caída ao lado.
func _sash(p: Vector3) -> float:
	var q := Vector3(p.x, p.y, p.z * 1.2)
	var d := S.ring(q, Vector3(0, 0.07, 0), 0.172, 0.034)
	var strip := S.box(p, Vector3(0.14, -0.16, 0.19 + maxf(-p.y, 0.0) * 0.16), Vector3(0.055, 0.22 + 0.03 * sin(p.x * 45.0), 0.014), 0.01)
	return S.blend(d, strip, 0.03) * 0.8


# --- Braços ---

func _arm(p: Vector3) -> float:
	var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.28, -0.02), 0.088, 0.066)
	d = S.blend(d, S.limb(p, Vector3(0, -0.28, -0.02), Vector3(0, -0.52, 0.04), 0.066, 0.05), 0.04)
	d += _folds(p, 0.005)
	# Braçadeira e punho fechado.
	d = minf(d, S.limb(p, Vector3(0, -0.36, 0.0), Vector3(0, -0.48, 0.03), 0.078, 0.062))
	d = S.blend(d, S.ball(p, Vector3(0, -0.58, 0.055), Vector3(0.055, 0.065, 0.06)), 0.02)
	return d


func _paint_arm(p: Vector3, _n: Vector3) -> Color:
	if p.y < -0.52:
		return SKIN
	return LEATHER if p.y < -0.34 else CLOTH


## Manga rasgada e vazia.
func _arm_stump(p: Vector3) -> float:
	var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.15, 0), 0.088, 0.078)
	var angle := atan2(p.x, p.z)
	var tube := absf(Vector2(p.x, p.z * 1.4).length() - 0.072 - 0.012 * sin(angle * 6.0)) - 0.014
	var sleeve := maxf(tube, maxf(p.y, -0.32 + 0.06 * sin(angle * 3.0) - p.y))
	return minf(d, sleeve * 0.7) + _folds(p, 0.004)


func _paint_stump(p: Vector3, _n: Vector3) -> Color:
	return CLOTH if p.y > -0.16 else CLOTH_DARK


func _arm_demon(p: Vector3) -> float:
	var elbow := Vector3(0.03, -0.36, -0.06)
	var wrist := Vector3(0.0, -0.72, 0.08)
	var d := S.limb(p, Vector3.ZERO, elbow, 0.105, 0.066)
	d = S.blend(d, S.limb(p, elbow, wrist, 0.08, 0.052), 0.05)
	# Músculo torcido: nervuras que sobem em espiral.
	d -= 0.009 * maxf(sin(atan2(p.x, p.z) * 4.0 + p.y * 26.0), 0.0)
	d = S.blend(d, S.ball(p, Vector3(0, -0.79, 0.11), Vector3(0.07, 0.075, 0.05)), 0.03)
	for spike in 3:
		var at := Vector3(0.02, -0.3 - spike * 0.08, -0.08)
		d = minf(d, S.limb(p, at, at + Vector3(0.03, 0.06, -0.15 + spike * 0.03), 0.032, 0.006))
	for finger in 4:
		var x := (finger - 1.5) * 0.038
		var knuckle := Vector3(x, -0.83, 0.12)
		var middle := Vector3(x * 1.4, -0.91, 0.17)
		d = minf(d, S.limb(p, knuckle, middle, 0.022, 0.017))
		d = minf(d, S.limb(p, middle, Vector3(x * 1.5, -1.01, 0.14), 0.017, 0.005))
	return d


func _paint_demon(p: Vector3, n: Vector3) -> Color:
	if p.y < -0.91 or (p.z < -0.13 and p.y < -0.18):
		return CLAW
	var vein := maxf(sin(atan2(p.x, p.z) * 4.0 + p.y * 26.0), 0.0)
	return DEMON.lerp(Color("#7a8498"), vein * 0.6 + maxf(n.y, 0.0) * 0.2)


# --- Pernas ---

func _thigh(p: Vector3) -> float:
	return S.limb(p, Vector3.ZERO, Vector3(0, -0.4, 0.01), 0.108, 0.082) + _folds(p, 0.007)


func _paint_thigh(_p: Vector3, n: Vector3) -> Color:
	return CLOTH_DARK.lerp(CLOTH, clampf(n.y * 0.5 + 0.3, 0.0, 1.0))


## Canela e bota; a origem é o joelho.
func _shin(p: Vector3) -> float:
	var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.36, -0.015), 0.08, 0.058)
	d = minf(d, S.ball(p, Vector3(0, -0.01, 0.045), Vector3(0.072, 0.085, 0.06)))
	d = S.blend(d, S.ball(p, Vector3(0, -0.405, 0.05), Vector3(0.068, 0.05, 0.14)), 0.04)
	d = minf(d, S.ring(p, Vector3(0, -0.14, 0.0), 0.066, 0.022))
	return maxf(d, -0.445 - p.y)


func _paint_shin(p: Vector3, _n: Vector3) -> Color:
	if p.y > -0.1 and p.z > 0.03:
		return IRON
	return LEATHER


## Da coxa para baixo é madeira torneada com anéis de ferro, sem joelho.
func _prosthetic(p: Vector3) -> float:
	var d := S.limb(p, Vector3.ZERO, Vector3(0, -0.26, 0.0), 0.108, 0.098) + _folds(p, 0.006)
	var wood := S.limb(p, Vector3(0, -0.26, 0), Vector3(0, -0.8, 0.0), 0.078, 0.036)
	wood -= 0.02 * exp(-pow((p.y + 0.52) * 12.0, 2.0))
	d = minf(d, wood)
	for band: Vector2 in [Vector2(-0.29, 0.092), Vector2(-0.42, 0.066), Vector2(-0.66, 0.048)]:
		d = minf(d, S.ring(p, Vector3(0, band.x, 0), band.y, 0.018))
	# Tirante de ferro na frente e a ponteira.
	d = minf(d, S.limb(p, Vector3(0, -0.28, 0.1), Vector3(0, -0.66, 0.055), 0.016, 0.014))
	d = minf(d, S.limb(p, Vector3(0, -0.76, 0), Vector3(0, -0.84, 0), 0.044, 0.058))
	return maxf(d, -0.855 - p.y)


func _paint_prosthetic(p: Vector3, _n: Vector3) -> Color:
	if p.y > -0.265:
		return CLOTH_DARK
	var round_part := Vector2(p.x, p.z).length()
	var wood_radius := lerpf(0.078, 0.036, clampf((-p.y - 0.26) / 0.54, 0.0, 1.0)) + 0.02 * exp(-pow((p.y + 0.52) * 12.0, 2.0))
	if round_part > wood_radius + 0.006 or p.y < -0.75:
		return IRON
	return WOOD


# --- Arma provisória: espada longa; o punho fica na origem ---

func _blade(p: Vector3) -> float:
	var along := clampf((p.z - 0.12) / 1.12, 0.0, 1.0)
	var half_width := lerpf(0.05, 0.034, along) * (1.0 - smoothstep(0.88, 1.0, along) * 0.9)
	# Losango: fio dos dois lados e sulco no meio.
	var edge := absf(p.x) / half_width + absf(p.y) / 0.02 - 1.0
	var blade := maxf(edge * 0.016, maxf(0.1 - p.z, p.z - 1.27))
	blade = maxf(blade, -S.box(p, Vector3(0, 0.022, 0.5), Vector3(0.008, 0.01, 0.3), 0.004))
	var d := minf(blade, S.limb(p, Vector3(0, 0, -0.16), Vector3(0, 0, 0.1), 0.02, 0.024))
	# Guarda caída para a frente e o pomo.
	d = minf(d, S.limb(p, Vector3(0, 0, 0.1), Vector3(0.16, 0, 0.14), 0.026, 0.016))
	d = minf(d, S.limb(p, Vector3(0, 0, 0.1), Vector3(-0.16, 0, 0.14), 0.026, 0.016))
	return minf(d, S.ball(p, Vector3(0, 0, -0.2), Vector3(0.036, 0.036, 0.036)))


func _paint_blade(p: Vector3, _n: Vector3) -> Color:
	if p.z > 0.14:
		return STEEL
	return IRON if p.z > 0.07 or p.z < -0.165 else LEATHER
