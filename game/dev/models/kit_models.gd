extends "res://dev/models/prop_models.gd"
## Peças do kit de mapas. Encaixam numa grade de 2 m, e cada andar tem 3 m.
## A origem fica no chão, no meio da peça; a frente é +Z.

const KIT_OUT := "res://world/kit/meshes/"
const FLOOR_M := 3.0
const WOOD := Color("#b8a78f")
const WOOD_DARK := Color("#7d7062")
const PLASTER := Color("#c6c6bf")
const IRON := Color("#7d8794")
const CHEST_WOOD := Color("#c9a77c")
const CHEST_SIDE := Color("#a1835f")
const CHEST_IRON := Color("#dbe4f0")


func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KIT_OUT))
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 3
	_noise.frequency = 1.0
	_paving()
	_wall_tall()
	_parapet()
	_stairs()
	for look: String in ["plain", "door", "window", "ruined"]:
		_house_wall(look)
	_rafters()
	_gate_bars()
	_bridge()
	_fence()
	_well()
	_cart()
	_barrel()
	_crates()
	_chest()
	_brazier()
	_cloister()
	_altar()


func _save(name: String, mesh: ArrayMesh) -> void:
	ResourceSaver.save(mesh, KIT_OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, ": ", mesh.get_faces().size() / 3, " triângulos")


func _at(x: float, y: float, z: float, euler := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(euler), Vector3(x, y, z))


func _jitter(amount: float) -> float:
	return _rng.randf_range(-amount, amount)


## Lajes gastas de 4 x 4 m, rentes ao chão; algumas faltam.
func _paving() -> void:
	_begin_blocks(601)
	for row in 5:
		var z := -2.0 + (row + 0.5) * 0.8
		var x := -2.0
		while x < 1.95:
			var width := minf(_rng.randf_range(0.6, 1.1), 2.0 - x)
			if 2.0 - x - width < 0.35:
				width = 2.0 - x
			if _rng.randf() > 0.13:
				_block(_at(x + width * 0.5, 0.015 + _jitter(0.012), z, Vector3(_jitter(0.015), 0, _jitter(0.015))),
						Vector3(width - 0.05, 0.09, 0.75), STONE.darkened(0.25))
			x += width
	# Rentes ao chão elas sairiam quase pretas: devolve a luz.
	for i in _colors.size():
		_colors[i] = _tint(_colors[i], 2.3)
	_end_blocks("paving")


## Muro de 4 m por um andar exato, sem ameias: casa, encosta ou muralha.
func _wall_tall() -> void:
	_begin_blocks(611)
	_courses(-2.0, 2.0, 2.8, 0.8, func(_c: Vector3) -> bool: return true)
	_courses_at(2.8, 0.2, -2.0, 2.0, 0.96)
	_block(_at(0, 1.4, 0), Vector3(3.96, 2.78, 0.66), MORTAR)
	_end_blocks("wall_tall")


func _parapet() -> void:
	_begin_blocks(617)
	_courses(-1.0, 1.0, 0.8, 0.5, func(_c: Vector3) -> bool: return true)
	_courses_at(0.8, 0.16, -1.0, 1.0, 0.66)
	_block(_at(0, 0.4, 0), Vector3(1.94, 0.78, 0.38), MORTAR)
	_end_blocks("parapet")


## Escada de 4 m de largura: sobe um andar em 4 m, para -Z.
func _stairs() -> void:
	_begin_blocks(623)
	var count := 12
	var rise := FLOOR_M / count
	var run := 4.0 / count
	for step in count:
		var z := 2.0 - (step + 0.5) * run
		var x := -1.7
		while x < 1.65:
			var width := minf(_rng.randf_range(0.7, 1.2), 1.7 - x)
			if 1.7 - x - width < 0.3:
				width = 1.7 - x
			_block(_at(x + width * 0.5, (step + 1) * rise - 0.14 + _jitter(0.01), z), Vector3(width - 0.025, 0.28, run + 0.1), STONE)
			x += width
	# Muretas dos lados, que acompanham a subida.
	for side: float in [-1.85, 1.85]:
		for i in 5:
			var z := 1.6 - i * 0.8
			var top := (i + 1) * FLOOR_M / 5.0 + 0.3
			for layer in ceili(top / 0.45):
				var y := minf((layer + 0.5) * 0.45, top - 0.2)
				_block(_at(side, y, z), Vector3(0.3, 0.43, 0.78))
	_end_blocks("stairs")


## Parede de casa, 4 m por um andar: base de pedra, vigas e reboco caindo.
func _house_wall(look: String) -> void:
	_begin_blocks({"plain": 701, "door": 709, "window": 719, "ruined": 727}[look])
	var ruined := look == "ruined"
	var top := func(x: float) -> float:
		return lerpf(2.9, 0.9, smoothstep(-1.4, 1.5, x)) + _grain(Vector3(x, 3, 0), 1.4) * 0.6 if ruined else 2.84
	var hole := func(x: float, y: float) -> bool:
		if look == "door":
			return absf(x) < 0.75 and y < 2.2
		return look == "window" and absf(x) < 0.5 and y > 1.15 and y < 2.05
	_courses(-2.0, 2.0, 0.8, 0.46, func(c: Vector3) -> bool: return c.y < top.call(c.x) and not hole.call(c.x, c.y))
	# Reboco em placas; onde caiu, aparecem ripas.
	for column in 10:
		for row in 5:
			var x := -1.8 + column * 0.4
			var y := 1.0 + row * 0.4
			if y + 0.15 > top.call(x) or hole.call(x, y):
				continue
			if _grain(Vector3(x, y, 5), 0.9) > 0.16:
				for lath in 3:
					_block(_at(x, y - 0.13 + lath * 0.13, 0, Vector3(0, 0, _jitter(0.06))), Vector3(0.42, 0.05, 0.1), WOOD_DARK)
			else:
				_block(_at(x, y, _jitter(0.012)), Vector3(0.405, 0.405, 0.26), PLASTER)
	# Vigas: em pé, deitadas e uma escora.
	for x: float in [-1.9, -0.95, 0.95, 1.9]:
		var height: float = minf(top.call(x) + 0.1, FLOOR_M) - 0.8
		if height > 0.2:
			_block(_at(x, 0.8 + height * 0.5, 0, Vector3(0, 0, _jitter(0.012))), Vector3(0.2, height, 0.36), WOOD)
	if ruined:
		_block(_at(-1.2, 2.78, 0, Vector3(0, 0, -0.1)), Vector3(1.9, 0.2, 0.36), WOOD)
		_block(_at(0.7, 0.75, 0.75, Vector3(0.5, 0.5, 1.05)), Vector3(0.18, 2.2, 0.2), WOOD)
		_rubble(8, Vector3(1.0, 0, 0.3), Vector3(0.9, 0, 0.6))
	else:
		_block(_at(0, 2.9, 0), Vector3(4.0, 0.2, 0.38), WOOD)
		if look != "door":
			_block(_at(0, 0.87, 0), Vector3(4.0, 0.16, 0.36), WOOD)
		if look == "plain":
			_block(_at(-1.42, 1.85, 0, Vector3(0, 0, 0.46)), Vector3(0.16, 2.0, 0.33), WOOD)
			_block(_at(1.42, 1.85, 0, Vector3(0, 0, -0.46)), Vector3(0.16, 2.0, 0.33), WOOD)
		elif look == "window":
			for y: float in [1.1, 2.12]:
				_block(_at(0, y, 0), Vector3(1.25, 0.13, 0.42), WOOD)
			_block(_at(-0.16, 1.6, 0.1, Vector3(0, 0, 0.35)), Vector3(0.16, 1.3, 0.05), WOOD_DARK)
			_block(_at(0.2, 1.62, 0.12, Vector3(0, 0, -0.2)), Vector3(0.18, 1.25, 0.05), WOOD_DARK)
		else:
			for x: float in [-0.84, 0.84]:
				_block(_at(x, 1.15, 0), Vector3(0.18, 2.3, 0.42), WOOD)
			_block(_at(0, 2.3, 0), Vector3(1.86, 0.2, 0.44), WOOD)
	_end_blocks("house_wall_" + look)


## O que sobrou de um telhado, para pôr em cima de uma casa de 4 x 4 m.
func _rafters() -> void:
	_begin_blocks(733)
	_block(_at(0, 4.3, -0.1, Vector3(0.03, 0, 0)), Vector3(0.2, 0.22, 4.3), WOOD)
	for i in 5:
		var z := -1.9 + i * 0.95
		for side: float in [-1.0, 1.0]:
			if (i == 3 and side > 0.0) or (i == 1 and side < 0.0):
				continue
			_block(_at(side * 1.05, 3.62, z, Vector3(_jitter(0.04), 0, side * 0.96)), Vector3(0.14, 2.5, 0.16), WOOD_DARK if i % 2 else WOOD)
	for lath: Array in [[-1.5, 3.3, -1.3, 1.5], [-1.0, 3.75, -1.1, 1.9], [1.45, 3.33, -1.2, 1.6], [0.6, 4.0, -0.9, 2.2]]:
		_block(_at(lath[0], lath[1], lath[2], Vector3(0, _jitter(0.08), -signf(lath[0]) * 0.62)), Vector3(0.6, 0.06, lath[3]), WOOD_DARK)
	_end_blocks("rafters")


## Grade para o vão de 2 m do `gate_arch`.
func _gate_bars() -> void:
	_begin_blocks(739)
	for i in 7:
		var x := -0.87 + i * 0.29
		_block(_at(x, 1.35, 0), Vector3(0.07, 2.7, 0.07), IRON)
		_block(_at(x, 0.04, 0, Vector3(0, PI * 0.25, 0)), Vector3(0.05, 0.16, 0.05), IRON)
	for y: float in [0.45, 1.2, 1.95, 2.6]:
		_block(_at(0, y, 0), Vector3(1.96, 0.09, 0.1), IRON)
	_end_blocks("gate_bars")


## Ponte de tábuas, 2 m de largura por 4 m no rumo de Z.
func _bridge() -> void:
	_begin_blocks(743)
	for i in 13:
		if i == 8:
			continue
		_block(_at(_jitter(0.05), -0.04, -1.86 + i * 0.31, Vector3(0, _jitter(0.05), _jitter(0.02))), Vector3(2.0, 0.08, 0.27), WOOD)
	for x: float in [-0.85, 0.85]:
		_block(_at(x, -0.2, 0), Vector3(0.18, 0.24, 4.0), WOOD_DARK)
		for z: float in [-1.8, 0.0, 1.8]:
			_block(_at(x * 1.12, 0.42, z, Vector3(_jitter(0.06), 0, _jitter(0.06))), Vector3(0.12, 1.0, 0.12), WOOD)
		_block(_at(x * 1.12, 0.82, 0, Vector3(0.02, 0, 0)), Vector3(0.07, 0.09, 3.8), WOOD)
	for i in _colors.size():
		_colors[i] = _tint(_colors[i], 1.6)
	_end_blocks("bridge")


func _fence() -> void:
	_begin_blocks(751)
	for i in 6:
		var height := _rng.randf_range(0.75, 1.15)
		_block(_at(-0.85 + i * 0.34, height * 0.5, 0, Vector3(_jitter(0.05), 0, _jitter(0.09))), Vector3(0.15, height, 0.06), WOOD)
	for y: float in [0.35, 0.75]:
		_block(_at(0, y, -0.05, Vector3(0, 0, _jitter(0.04))), Vector3(2.0, 0.09, 0.06), WOOD_DARK)
	_end_blocks("fence")


func _ring_of_blocks(radius: float, y: float, size: Vector3, count: int, shift := 0.0, color := STONE) -> void:
	for i in count:
		var a := TAU * (i + shift) / count
		_block(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * radius, y, cos(a) * radius)), size, color)


func _well() -> void:
	_begin_blocks(757)
	for row in 3:
		_ring_of_blocks(0.82, 0.16 + row * 0.31, Vector3(0.5, 0.29, 0.34), 10, 0.5 * (row % 2))
	_ring_of_blocks(0.84, 0.99, Vector3(0.52, 0.12, 0.44), 10, 0.25)
	_block(_at(0, 0.35, 0), Vector3(1.1, 0.06, 1.1), MORTAR)
	for side: float in [-1.0, 1.0]:
		_block(_at(side * 0.86, 1.5, 0, Vector3(0, 0, side * 0.03)), Vector3(0.16, 1.6, 0.16), WOOD)
	_block(_at(0, 1.95, 0, Vector3(0, 0, 0.02)), Vector3(1.9, 0.15, 0.15), WOOD)
	_block(_at(0, 1.95, 0, Vector3(0.6, 0, 0.02)), Vector3(0.7, 0.24, 0.24), WOOD_DARK)
	_block(_at(0.1, 1.45, 0), Vector3(0.03, 0.8, 0.03), WOOD_DARK)
	_end_blocks("well")


## Carroça tombada de lado, com uma roda no ar.
func _cart() -> void:
	_begin_blocks(761)
	var tip := Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0, 0.62, 0))
	for i in 5:
		_block(tip * _at(-0.5 + i * 0.25, 0, 0), Vector3(0.23, 0.07, 2.2), WOOD)
	for side: float in [-1.0, 1.0]:
		for k in 2:
			_block(tip * _at(side * 0.66, 0.16 + k * 0.24, 0), Vector3(0.07, 0.2, 2.2), WOOD_DARK if k else WOOD)
		_block(tip * _at(side * 0.4, -0.05, 1.9, Vector3(-0.1, 0, 0)), Vector3(0.1, 0.1, 1.8), WOOD)
		var hub := tip * _at(side * 0.84, -0.12, -0.3)
		for k in 12:
			var a := TAU * k / 12.0
			_block(hub * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a), sin(a)) * 0.5), Vector3(0.09, 0.1, 0.28), WOOD)
		for k in 4:
			_block(hub * Transform3D(Basis(Vector3.RIGHT, PI * k / 4.0), Vector3.ZERO), Vector3(0.06, 0.96, 0.06), WOOD_DARK)
	_block(tip * _at(0, 0.1, -1.08), Vector3(1.3, 0.3, 0.07), WOOD)
	_end_blocks("cart")


func _barrel() -> void:
	_begin_blocks(769)
	for i in 11:
		var a := TAU * i / 11.0
		var out := Vector3(sin(a), 0, cos(a))
		for half: Array in [[0.24, 0.12], [0.7, -0.12]]:
			_block(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, half[1]), out * 0.33 + Vector3.UP * half[0]), Vector3(0.21, 0.48, 0.05), WOOD)
	for y: float in [0.16, 0.47, 0.78]:
		_ring_of_blocks(0.36 if y == 0.47 else 0.335, y, Vector3(0.22, 0.05, 0.05), 11, 0.0, IRON)
	_block(_at(0, 0.84, 0), Vector3(0.46, 0.04, 0.46), WOOD_DARK)
	_end_blocks("barrel")


func _crate(place: Transform3D, size: float) -> void:
	_block(place, Vector3.ONE * size * 0.92, WOOD_DARK)
	for face in 4:
		var turn := Basis(Vector3.UP, face * PI * 0.5)
		for k in 3:
			_block(place * Transform3D(turn, turn * Vector3(0, (k - 1) * size * 0.32, size * 0.47)), Vector3(size, size * 0.28, 0.05), WOOD)
	for k in 3:
		_block(place * _at(0, size * 0.48, (k - 1) * size * 0.32), Vector3(size, 0.05, size * 0.28), WOOD)


func _crates() -> void:
	_begin_blocks(773)
	_crate(_at(-0.35, 0.4, 0, Vector3(0, 0.15, 0)), 0.78)
	_crate(_at(0.55, 0.3, 0.15, Vector3(0, -0.4, 0)), 0.58)
	_crate(_at(-0.25, 1.06, 0.02, Vector3(0, 0.6, 0)), 0.52)
	_end_blocks("crates")


## Um bloco que guarda a cor pedida, só com o grão da peça: sem musgo e sem o
## escuro do chão, o baú se destaca do resto da casa.
func _chest_block(place: Transform3D, size: Vector3, color: Color) -> void:
	var first := _colors.size()
	_block(place, size, color)
	for i in range(first, _colors.size()):
		_colors[i] = _tint(color, clampf(_colors[i].get_luminance() / color.get_luminance() * 1.7, 0.6, 1.1))


## Baú de tábuas com cintas de ferro. A tampa é outra malha, com a origem na
## dobradiça, atrás, para girar na cena.
func _chest() -> void:
	_begin_blocks(787)
	for y: float in [0.13, 0.32]:
		for side: float in [-1.0, 1.0]:
			_chest_block(_at(0, y, side * 0.29), Vector3(1.0, 0.18, 0.06), CHEST_WOOD)
			_chest_block(_at(side * 0.49, y, 0), Vector3(0.06, 0.18, 0.56), CHEST_SIDE)
	_chest_block(_at(0, 0.05, 0), Vector3(0.98, 0.06, 0.56), CHEST_SIDE)
	for x: float in [-0.36, 0.36]:
		for side: float in [-1.0, 1.0]:
			_chest_block(_at(x, 0.22, side * 0.325), Vector3(0.09, 0.44, 0.03), CHEST_IRON)
	for x: float in [-0.5, 0.5]:
		for side: float in [-1.0, 1.0]:
			_chest_block(_at(x, 0.22, side * 0.3), Vector3(0.08, 0.46, 0.08), CHEST_IRON)
	_chest_block(_at(0, 0.36, 0.34), Vector3(0.15, 0.15, 0.04), CHEST_IRON)
	_end_blocks("chest")
	_begin_blocks(797)
	# Meio cilindro de tábuas, de trás para a frente.
	for i in 6:
		var a := PI * (i + 0.5) / 6.0
		var out := Vector3(0, sin(a) * 0.23, 0.31 - cos(a) * 0.31)
		var lean := Basis(Vector3.RIGHT, a - PI * 0.5)
		_chest_block(Transform3D(lean, out), Vector3(1.02, 0.05, 0.17), CHEST_WOOD)
		for x: float in [-0.36, 0.36]:
			_chest_block(Transform3D(lean, out + lean.y * 0.025), Vector3(0.09, 0.04, 0.18), CHEST_IRON)
	for x: float in [-0.49, 0.49]:
		_chest_block(_at(x, 0.08, 0.31), Vector3(0.05, 0.16, 0.54), CHEST_SIDE)
	_chest_block(_at(0, 0.0, 0.64), Vector3(0.11, 0.14, 0.04), CHEST_IRON)
	_end_blocks("chest_lid")


## Pedestal de ferro com um prato: a chama entra por cima, na cena.
func _brazier() -> void:
	_begin_blocks(787)
	for i in 3:
		var a := TAU * i / 3.0
		_block(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.24), Vector3(sin(a), 0, cos(a)) * 0.2 + Vector3.UP * 0.5), Vector3(0.07, 1.05, 0.07), IRON)
	_ring_of_blocks(0.2, 0.45, Vector3(0.24, 0.06, 0.05), 6, 0.0, IRON)
	_ring_of_blocks(0.3, 1.06, Vector3(0.22, 0.2, 0.05), 9, 0.0, IRON)
	_ring_of_blocks(0.13, 0.98, Vector3(0.22, 0.05, 0.24), 6, 0.0, IRON)
	_block(_at(0, 1.06, 0), Vector3(0.34, 0.08, 0.34), Color("#2a2828"))
	_end_blocks("brazier")


## Arcada de claustro: dois arcos sobre colunas finas, 4 m.
func _cloister() -> void:
	_begin_blocks(797)
	_courses(-2.0, 2.0, 0.8, 0.6, func(c: Vector3) -> bool: return absf(c.y - 0.2) < 0.25)
	for x: float in [-1.85, 0.0, 1.85]:
		for k in 4:
			_block(_at(x, 0.6 + k * 0.4, 0, Vector3(0, k * 0.4, 0)), Vector3(0.3, 0.39, 0.3))
		_block(_at(x, 0.44, 0), Vector3(0.48, 0.12, 0.5))
		_block(_at(x, 2.06, 0), Vector3(0.5, 0.16, 0.52))
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var a := PI * (i + 0.5) / 7.0
			_block(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(side * 0.925, 2.1, 0) + Vector3(cos(a), sin(a), 0) * 0.8), Vector3(0.37, 0.3, 0.5))
	_courses_at(2.98, 0.3, -2.0, 2.0, 0.56)
	_courses_at(3.28, 0.16, -2.0, 2.0, 0.74)
	_end_blocks("cloister")


## Altar: dois degraus, um fuste rachado e uma bacia, com garras nos cantos.
func _altar() -> void:
	_begin_blocks(809)
	_block(_at(0, 0.1, 0, Vector3(0, 0.02, 0)), Vector3(1.5, 0.22, 1.3))
	_block(_at(0, 0.3, 0), Vector3(1.16, 0.22, 0.98))
	for k in 3:
		_block(_at(_jitter(0.015), 0.53 + k * 0.23, 0, Vector3(0, _jitter(0.05), 0)), Vector3(0.74 - 0.05 * (k % 2), 0.22, 0.62))
	_block(_at(0, 1.2, 0), Vector3(1.08, 0.14, 0.92))
	_ring_of_blocks(0.36, 1.32, Vector3(0.3, 0.12, 0.12), 8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for k in 3:
				var bend := k * 0.35
				_block(_at(x * (0.52 - k * 0.045), 1.34 + k * 0.15, z * (0.44 - k * 0.04), Vector3(-z * bend * 0.6, 0, x * bend * 0.6)),
						Vector3(0.12 - k * 0.03, 0.17, 0.12 - k * 0.03), Color("#8b909c"))
	# Na sombra do HUB ele sumiria no meio da grama.
	for i in _colors.size():
		_colors[i] = _tint(_colors[i], 1.5)
	_end_blocks("altar")
