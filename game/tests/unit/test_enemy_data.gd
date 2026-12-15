extends GutTest

const TYPES := {"lost_1": 60.0, "lost_2": 36.0, "lost_3": 130.0}


func _data(type: String) -> EnemyData:
	return load("res://enemies/types/%s.tres" % type)


func test_types_match_the_plan():
	for type: String in TYPES:
		assert_eq(_data(type).life, TYPES[type], type)
	assert_eq(_data("lost_1").attacks.map(func(a: AttackData) -> float: return a.damage), [18.0, 24.0])
	assert_eq(_data("lost_2").attacks.map(func(a: AttackData) -> float: return a.damage), [11.0, 16.0])
	assert_eq(_data("lost_3").attacks.map(func(a: AttackData) -> float: return a.damage), [38.0, 26.0])
	assert_true(_data("lost_3").needs_heavy_to_stagger)


func test_every_attack_warns_for_at_least_045_s():
	for type: String in TYPES:
		for attack in _data(type).attacks:
			assert_gte(attack.windup_s, 0.45, "%s %s" % [type, attack.pose])


func test_every_attack_reaches_from_its_range():
	for type: String in TYPES:
		var data := _data(type)
		assert_eq(data.attack_ranges_m.size(), data.attacks.size())
		for i in data.attacks.size():
			assert_gte(data.attacks[i].reach_m + data.attacks[i].step_m, data.attack_ranges_m[i] - 0.2)
