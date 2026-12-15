extends GutTest


func test_rings_on_entry_every_half_meter_and_on_landing():
	var steps: WaterSteps = autofree(WaterSteps.new())
	watch_signals(steps)
	steps.advance(Vector3.ZERO, true)
	assert_signal_emit_count(steps, "stepped", 0)
	steps.in_water = true
	steps.advance(Vector3.ZERO, true)
	assert_signal_emit_count(steps, "stepped", 1)
	for i in 11:
		steps.advance(Vector3(0.1 * (i + 1), 0, 0), true)
	assert_signal_emit_count(steps, "stepped", 3)
	steps.advance(Vector3(3, 1, 0), false)
	assert_signal_emit_count(steps, "stepped", 3)
	steps.advance(Vector3(3, 0, 0), true)
	assert_signal_emit_count(steps, "stepped", 4)
