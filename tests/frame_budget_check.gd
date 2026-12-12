extends SceneTree
const Budget = preload("res://scripts/performance/frame_budget.gd")
func _initialize() -> void:
	for invalid in [null,0,101,"70",44]:
		assert(Budget.resolution(invalid)==100)
	for percent in [100,85,70,50]:
		assert(Budget.resolution(percent)==percent)
	var monitor := Budget.new()
	var now := 1
	assert(not monitor.should_suggest(now))
	for interval in [8333,16667,20000,20000,20000,25000,25000,16667,25000,25000]:
		for frame in range(ceili(1000000.0/interval)):
			now += interval
			assert(not monitor.should_suggest(now))
	now += 2000000
	assert(not monitor.should_suggest(now))
	for frame in range(80):
		now += 25000
		assert(not monitor.should_suggest(now))
	monitor.reset_samples()
	assert(not monitor.should_suggest(now))
	for frame in range(120):
		now += 25000
		assert(monitor.should_suggest(now)==(frame==119))
	monitor.reset_samples()
	for frame in range(180):
		now += 25000
		assert(not monitor.should_suggest(now))
	var good: Array[float] = [];good.assign([16.6,16.7,16.5,16.6,16.7,16.6,16.7,17.0])
	assert(Budget.tier_for(good,60)==0)
	assert(Budget.tier_for(good,120)==2)
	print("FRAME_BUDGET_PASS: resolution preferences, sustained drops, recovery, background gaps and one-time hint")
	quit()
